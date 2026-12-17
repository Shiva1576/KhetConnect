# File: backend/app/routers/bookings.py
import uuid

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.db import get_db
from app.deps import get_current_user, require_complete_profile
from app.models.user import User
from app.schemas.booking import (
    BookingCreate,
    BookingListResponse,
    BookingOut,
    BookingRespond,
)
from app.schemas.enums import BookingStatus
from app.services import booking_service

router = APIRouter(prefix="/bookings", tags=["bookings"])


@router.post("", response_model=BookingOut, status_code=201)
def create_booking(
    body: BookingCreate,
    user: User = Depends(require_complete_profile),
    db: Session = Depends(get_db),
):
    return booking_service.create_booking(db, user, body)


# Literal paths (/incoming, /outgoing) are declared before /{booking_id}.
@router.get("/incoming", response_model=BookingListResponse)
def list_incoming(
    status_filter: BookingStatus | None = Query(None, alias="status"),
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Provider view: requests made on MY resources."""
    items, total = booking_service.list_bookings(db, user, "incoming", status_filter, limit, offset)
    return BookingListResponse(items=items, total=total, limit=limit, offset=offset)


@router.get("/outgoing", response_model=BookingListResponse)
def list_outgoing(
    status_filter: BookingStatus | None = Query(None, alias="status"),
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Farmer/requester view: bookings I made."""
    items, total = booking_service.list_bookings(db, user, "outgoing", status_filter, limit, offset)
    return BookingListResponse(items=items, total=total, limit=limit, offset=offset)


@router.get("/{booking_id}", response_model=BookingOut)
def get_booking(
    booking_id: uuid.UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return booking_service.get_booking(db, user, booking_id)


@router.patch("/{booking_id}/respond", response_model=BookingOut)
def respond_to_booking(
    booking_id: uuid.UUID,
    body: BookingRespond,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Owner accepts or rejects a pending booking."""
    return booking_service.transition_booking(db, user, booking_id, body.action)


@router.patch("/{booking_id}/complete", response_model=BookingOut)
def complete_booking(
    booking_id: uuid.UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return booking_service.transition_booking(db, user, booking_id, "complete")


@router.patch("/{booking_id}/cancel", response_model=BookingOut)
def cancel_booking(
    booking_id: uuid.UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return booking_service.transition_booking(db, user, booking_id, "cancel")