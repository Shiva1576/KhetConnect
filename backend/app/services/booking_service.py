# File: backend/app/services/booking_service.py
"""Booking logic: request, accept/reject, cancel, complete.

=====================  HOW DOUBLE-BOOKING IS PREVENTED (plain language, for the viva)  =====================

THE PROBLEM (a "check-then-act" race)
    Two requests arrive at the same instant to accept two different bookings for the SAME slot.
    Each one reads the slot: "is_booked = false, fine". Each then writes: "accepted".
    Result: two accepted bookings for one slot. An `if slot.is_booked:` check in Python cannot stop
    this, because both requests ran the check BEFORE either one wrote anything.

THE FIX HAS TWO LAYERS
    Layer 1 - a row lock (SELECT ... FOR NO KEY UPDATE, i.e. SQLAlchemy `with_for_update(key_share=True)`).
        Before touching a booking, we lock that slot's row in the database. Think of it as a single key
        to a room: whoever holds the key goes in, everyone else waits at the door. The first request
        takes the key, sets is_booked = true, marks its booking accepted, commits and hands the key
        back. The second request now gets the key and RE-READS the slot (we use `populate_existing`
        so Python does not reuse the stale copy it read earlier). It sees is_booked = true and answers
        409 Conflict. The check and the write are now one indivisible step.

    Layer 2 - a database constraint (the safety net).
        001_init.sql has a partial unique index, uq_bookings_one_accepted_per_slot: PostgreSQL itself
        refuses a second row with status 'accepted' or 'completed' for the same slot_id. Even if a
        future code change forgot the lock, the database would reject the second write (error 23505)
        and we turn that into a 409. The tests prove this layer on its own, too.

WHY LOCK THE SLOT AND NOT THE BOOKING?
    The competing requests are about DIFFERENT bookings (two farmers) that share ONE slot. Locking a
    booking row would not make them queue. The slot is the shared thing, so the slot is what we lock.

OTHER DETAILS
    * Lock order is always slot first, then booking, in every transition. Always taking locks in the same
      order is what prevents deadlocks.
    * FOR NO KEY UPDATE (not plain FOR UPDATE) is enough to make writers queue, but it does not
      conflict with the foreign-key checks Postgres does when other rows point at this row. Plain FOR
      UPDATE could deadlock with those checks.
    * Creating a booking also locks the slot, so the "you already requested this slot" check
      cannot be fooled by two quick taps of the same button.
    * Several PENDING requests on one slot are allowed on purpose: farmers ask, the provider chooses.
      Only accepting is exclusive, and accepting auto-rejects the other pending requests.
===========================================================================================================
"""
import uuid

from fastapi import HTTPException
from sqlalchemy import exists, func, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.models.availability_slot import AvailabilitySlot
from app.models.booking import Booking
from app.models.resource import Resource
from app.models.user import User
from app.schemas.booking import BookingCreate, BookingOut
from app.schemas.slot import SlotOut
from app.schemas.user import UserPublic
from app.services.resource_service import _to_out as _resource_out
from app.services.resource_service import _today_ist

# Allowed transitions:
#   pending   -> accepted   (owner)           slot.is_booked = true, other pending bookings auto-rejected
#   pending   -> rejected   (owner)
#   pending   -> cancelled  (requester)
#   accepted  -> cancelled  (requester or owner)  frees the slot (is_booked = false)
#   accepted  -> completed  (requester or owner, on/after slot.start_date)

_UNIQUE_VIOLATION = "23505"


# ------------------------------------------------------------------ locking helpers

def _lock_slot(db: Session, slot_id: uuid.UUID) -> AvailabilitySlot | None:
    """SELECT ... FOR NO KEY UPDATE on the slot row. Blocks until any other transaction
    holding the lock commits/rolls back. populate_existing forces a fresh read of the row's
    columns, so we never act on a copy that was loaded before we got the lock."""
    return db.execute(
        select(AvailabilitySlot)
        .where(AvailabilitySlot.id == slot_id)
        .with_for_update(key_share=True)
        .execution_options(populate_existing=True)
    ).scalar_one_or_none()


def _lock_booking(db: Session, booking_id: uuid.UUID) -> Booking:
    return db.execute(
        select(Booking)
        .where(Booking.id == booking_id)
        .with_for_update(key_share=True)
        .execution_options(populate_existing=True)
    ).scalar_one()


# ------------------------------------------------------------------ create

def create_booking(db: Session, requester: User, data: BookingCreate) -> BookingOut:
    """Resource active (404); slot belongs to resource (404) and is not booked (409);
    requester != owner (403); requester profile complete (403, enforced by the router dependency)."""
    resource = db.get(Resource, data.resource_id)
    if resource is None or not resource.is_active:
        raise HTTPException(404, "Resource not found")
    if resource.owner_id == requester.id:
        raise HTTPException(403, "You cannot book your own resource")

    slot = _lock_slot(db, data.slot_id)  # everything below runs while we hold the slot lock
    if slot is None or slot.resource_id != resource.id:
        db.rollback()
        raise HTTPException(404, "Slot not found for this resource")
    if slot.is_booked:
        db.rollback()
        raise HTTPException(409, "Slot is already booked")
    if slot.end_date < _today_ist():
        db.rollback()
        raise HTTPException(422, "This slot is in the past")

    duplicate = db.execute(
        select(
            exists().where(
                Booking.slot_id == slot.id,
                Booking.requester_id == requester.id,
                Booking.status.in_(("pending", "accepted")),
            )
        )
    ).scalar()
    if duplicate:
        db.rollback()
        raise HTTPException(409, "You already have an active request for this slot")

    booking = Booking(
        requester_id=requester.id,
        resource_id=resource.id,
        slot_id=slot.id,
        status="pending",
        task_description=(data.task_description or "").strip() or None,
    )
    db.add(booking)
    db.commit()  # releases the slot lock
    db.refresh(booking)
    return to_booking_out(db, booking, requester)


# ------------------------------------------------------------------ transitions

def transition_booking(db: Session, actor: User, booking_id: uuid.UUID, action: str) -> BookingOut:
    """action in {accept, reject, cancel, complete}. Wrong actor -> 403, invalid transition -> 409."""
    peek = db.get(Booking, booking_id)  # unlocked read, only to learn which slot to lock
    if peek is None:
        raise HTTPException(404, "Booking not found")

    # LOCK ORDER: slot first, then booking (same order everywhere, so no deadlocks).
    slot = _lock_slot(db, peek.slot_id)
    booking = _lock_booking(db, booking_id)  # fresh values, status may have changed while we waited
    resource = db.get(Resource, booking.resource_id)

    is_owner = actor.id == resource.owner_id
    is_requester = actor.id == booking.requester_id
    if not (is_owner or is_requester):
        db.rollback()
        raise HTTPException(403, "You are not a party to this booking")

    try:
        _apply(db, action, booking, slot, is_owner, is_requester)
    except HTTPException:
        db.rollback()
        raise

    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        if getattr(exc.orig, "pgcode", None) == _UNIQUE_VIOLATION:
            # Layer 2 fired: the DB itself refused a second accepted booking for this slot.
            raise HTTPException(409, "Slot is already booked") from None
        raise
    return to_booking_out(db, booking, actor)


def _apply(db, action, booking, slot, is_owner, is_requester) -> None:
    status = booking.status

    if action in ("accept", "reject"):
        if not is_owner:
            raise HTTPException(403, "Only the resource owner can accept or reject")
        if status != "pending":
            raise HTTPException(409, f"Cannot {action} a booking that is {status}")
        if action == "reject":
            booking.status = "rejected"
            return
        if slot.is_booked:  # someone else's booking was accepted while we waited for the lock
            raise HTTPException(409, "Slot is already booked")
        booking.status = "accepted"
        slot.is_booked = True
        db.execute(
            update(Booking)
            .where(
                Booking.slot_id == slot.id,
                Booking.status == "pending",
                Booking.id != booking.id,
            )
            .values(status="rejected")
            .execution_options(synchronize_session=False)
        )
        return

    if action == "cancel":
        if status == "pending":
            if not is_requester:
                raise HTTPException(409, "Owners cannot cancel a pending request; reject it instead")
        elif status == "accepted":
            slot.is_booked = False  # frees the slot for other farmers
        else:
            raise HTTPException(409, f"Cannot cancel a booking that is {status}")
        booking.status = "cancelled"
        return

    if action == "complete":
        if status != "accepted":
            raise HTTPException(409, f"Cannot complete a booking that is {status}")
        if _today_ist() < slot.start_date:
            raise HTTPException(409, "Cannot complete a booking before the slot start date")
        booking.status = "completed"  # slot stays is_booked = true
        return

    raise HTTPException(422, "Unknown action")


# ------------------------------------------------------------------ reads

def get_booking(db: Session, viewer: User, booking_id: uuid.UUID) -> BookingOut:
    booking = db.get(Booking, booking_id)
    if booking is None:
        raise HTTPException(404, "Booking not found")
    resource = db.get(Resource, booking.resource_id)
    if viewer.id not in (booking.requester_id, resource.owner_id):
        raise HTTPException(403, "You are not a party to this booking")
    return to_booking_out(db, booking, viewer)


def list_bookings(
    db: Session, user: User, role: str, status, limit: int, offset: int
) -> tuple[list[BookingOut], int]:
    """role='incoming': requests on MY resources. role='outgoing': requests I made. Newest first."""
    if role == "incoming":
        conds = [Resource.owner_id == user.id]
    else:
        conds = [Booking.requester_id == user.id]
    if status is not None:
        conds.append(Booking.status == getattr(status, "value", status))

    rows = db.scalars(
        select(Booking)
        .join(Resource, Resource.id == Booking.resource_id)
        .where(*conds)
        .order_by(Booking.requested_at.desc(), Booking.id)
        .limit(limit)
        .offset(offset)
    ).all()
    total = db.execute(
        select(func.count())
        .select_from(Booking)
        .join(Resource, Resource.id == Booking.resource_id)
        .where(*conds)
    ).scalar_one()
    return [to_booking_out(db, b, user) for b in rows], total


def to_booking_out(db: Session, booking: Booking, viewer: User) -> BookingOut:
    """Sets counterparty_phone (the OTHER party's number) only when status is accepted/completed."""
    resource = db.get(Resource, booking.resource_id)
    owner = db.get(User, resource.owner_id)
    requester = db.get(User, booking.requester_id)
    slot = db.get(AvailabilitySlot, booking.slot_id)

    phone = None
    if booking.status in ("accepted", "completed"):
        phone = owner.phone_number if viewer.id == requester.id else requester.phone_number

    return BookingOut(
        id=booking.id,
        status=booking.status,
        requested_at=booking.requested_at,
        task_description=booking.task_description,
        resource=_resource_out(resource, owner),
        slot=SlotOut.model_validate(slot),
        requester=UserPublic.model_validate(requester),
        counterparty_phone=phone,
    )