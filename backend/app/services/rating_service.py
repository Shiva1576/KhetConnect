# File: backend/app/services/rating_service.py
import uuid
from decimal import Decimal

from fastapi import HTTPException
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.models.booking import Booking
from app.models.rating import Rating
from app.models.resource import Resource
from app.models.user import User
from app.schemas.rating import RatingCreate, RatingOut
from app.schemas.user import UserPublic

_UNIQUE_VIOLATION = "23505"


def _to_out(db: Session, rating: Rating) -> RatingOut:
    rater = db.get(User, rating.rated_by)
    return RatingOut(
        id=rating.id,
        booking_id=rating.booking_id,
        rated_by=UserPublic.model_validate(rater),
        rated_user_id=rating.rated_user,
        score=rating.score,
        comment=rating.comment,
        created_at=rating.created_at,
    )


def create_rating(db: Session, rater: User, booking_id: uuid.UUID, data: RatingCreate) -> RatingOut:
    """Booking must be completed (409); rater must be requester or resource owner (403);
    rated_user = the other party; one rating per rater per booking (409, enforced by the
    UNIQUE(booking_id, rated_by) constraint, which is race-free)."""
    booking = db.get(Booking, booking_id)
    if booking is None:
        raise HTTPException(404, "Booking not found")
    resource = db.get(Resource, booking.resource_id)

    if rater.id == booking.requester_id:
        rated_id = resource.owner_id
    elif rater.id == resource.owner_id:
        rated_id = booking.requester_id
    else:
        raise HTTPException(403, "You are not a party to this booking")

    if booking.status != "completed":  # 'completed' is terminal, so no lock needed for this check
        raise HTTPException(409, "You can only rate a completed booking")

    rating = Rating(
        booking_id=booking.id,
        rated_by=rater.id,
        rated_user=rated_id,
        score=data.score,
        comment=(data.comment or "").strip() or None,
    )
    db.add(rating)
    try:
        db.flush()
    except IntegrityError as exc:
        db.rollback()
        if getattr(exc.orig, "pgcode", None) == _UNIQUE_VIOLATION:
            raise HTTPException(409, "You have already rated this booking") from None
        raise

    recalc_trust_score(db, rated_id)  # same transaction as the insert
    db.commit()
    db.refresh(rating)
    return _to_out(db, rating)


def recalc_trust_score(db: Session, user_id: uuid.UUID) -> None:
    """Running average: trust_score = AVG(score) over ALL ratings the user has received.
    Does not commit; the caller commits.

    Why lock the user row? Two people may rate the same user at the same moment. Each would
    compute an average that misses the other's rating, and the last write would silently lose one.
    We lock the user's row (FOR NO KEY UPDATE), THEN compute the average from the ratings table.
    The second request waits, and when it gets the lock it sees the first rating (already
    committed), so the final number always reflects every rating.

    NO KEY UPDATE rather than FOR UPDATE: inserting a rating takes a lightweight foreign-key lock
    on both users. Plain FOR UPDATE would conflict with it, and two people rating each other at the
    same time would deadlock. NO KEY UPDATE still makes writers queue but does not conflict.
    """
    user = db.execute(
        select(User)
        .where(User.id == user_id)
        .with_for_update(key_share=True)
        .execution_options(populate_existing=True)
    ).scalar_one()
    avg, count = db.execute(
        select(func.avg(Rating.score), func.count()).where(Rating.rated_user == user_id)
    ).one()
    user.rating_count = count
    user.trust_score = (
        Decimal(str(avg)).quantize(Decimal("0.01")) if count else Decimal("0")
    )


def list_user_ratings(
    db: Session, user_id: uuid.UUID, limit: int, offset: int
) -> tuple[list[RatingOut], int]:
    if db.get(User, user_id) is None:
        raise HTTPException(404, "User not found")
    rows = db.scalars(
        select(Rating)
        .where(Rating.rated_user == user_id)
        .order_by(Rating.created_at.desc(), Rating.id)
        .limit(limit)
        .offset(offset)
    ).all()
    total = db.execute(
        select(func.count()).select_from(Rating).where(Rating.rated_user == user_id)
    ).scalar_one()
    return [_to_out(db, r) for r in rows], total