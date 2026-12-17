# File: backend/tests/test_bookings.py
"""Stage 3 tests: booking state machine, ratings, and the double-booking race condition.

Needs the real PostgreSQL from docker-compose (SQLite has no row locks or partial unique
indexes, so it could not prove anything). Skips automatically if Postgres is down.

All test accounts use phone numbers starting +9199999; they and their data are deleted before
and after every test. Do not run against a database with real data under that prefix.

THE CONCURRENCY TESTS. We start N real threads. A threading.Barrier holds them all at the
starting line, then releases them at the same instant, so N HTTP requests hit the server
simultaneously. The server runs each sync endpoint in its own thread with its own DB connection,
so this is a genuine race, not a simulation.

How the race is prevented (full explanation at the top of services/booking_service.py):
  1. The accept code locks the slot row (SELECT ... FOR NO KEY UPDATE), so simultaneous accepts
     queue up one at a time. The loser re-reads the slot, sees is_booked = true, and gets 409.
  2. Even if the lock were removed, PostgreSQL's partial unique index would reject a second
     'accepted' booking for the same slot. test_db_unique_index_is_the_safety_net proves that
     layer on its own, without our application code.
"""
import itertools
import threading
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace

import jwt
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.config import settings
from app.db import SessionLocal, engine
from app.main import app
from app.models.availability_slot import AvailabilitySlot
from app.models.booking import Booking
from app.models.resource import Resource
from app.models.user import User
from app.services.geo_service import make_point
from app.services.resource_service import _today_ist


def _db_up() -> bool:
    try:
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
        return True
    except Exception:  # noqa: BLE001
        return False


pytestmark = pytest.mark.skipif(not _db_up(), reason="PostgreSQL is not running")

API = "/api/v1"
_PREFIX = "+9199999%"
_phone_counter = itertools.count(1)
client = TestClient(app)


# ------------------------------------------------------------------ setup / cleanup

def _cleanup() -> None:
    users = "SELECT id FROM users WHERE phone_number LIKE :p"
    with engine.begin() as conn:
        conn.execute(
            text(
                f"DELETE FROM bookings WHERE requester_id IN ({users}) "
                f"OR resource_id IN (SELECT id FROM resources WHERE owner_id IN ({users}))"
            ),
            {"p": _PREFIX},
        )
        conn.execute(
            text(f"DELETE FROM resources WHERE owner_id IN ({users})"), {"p": _PREFIX}
        )
        conn.execute(text("DELETE FROM users WHERE phone_number LIKE :p"), {"p": _PREFIX})


@pytest.fixture(autouse=True)
def _clean():
    _cleanup()
    yield
    _cleanup()


def make_user(role: str = "farmer", complete: bool = True) -> SimpleNamespace:
    phone = f"+9199999{next(_phone_counter):05d}"
    with SessionLocal() as db:
        user = User(
            phone_number=phone,
            name="Tester" if complete else None,
            district="Medchal" if complete else None,
            role=role,
            location=make_point(17.385, 78.4867) if complete else None,
        )
        db.add(user)
        db.commit()
        db.refresh(user)
        uid = user.id
    now = datetime.now(timezone.utc)
    token = jwt.encode(
        {"sub": str(uid), "iat": now, "exp": now + timedelta(days=1)},
        settings.JWT_SECRET,
        algorithm=settings.JWT_ALGORITHM,
    )
    return SimpleNamespace(id=uid, phone=phone, token=token)


def add_listing(owner, start_offset: int = 0, days: int = 2) -> SimpleNamespace:
    """A new resource with one free slot starting today + start_offset (inserted directly, so
    the 'start in the past' API rule does not matter)."""
    start = _today_ist() + timedelta(days=start_offset)
    with SessionLocal() as db:
        res = Resource(
            owner_id=owner.id,
            type="equipment",
            subtype="tractor",
            daily_rate=1000,
            location=make_point(17.39, 78.49),
        )
        db.add(res)
        db.flush()
        slot = AvailabilitySlot(
            resource_id=res.id, start_date=start, end_date=start + timedelta(days=days - 1)
        )
        db.add(slot)
        db.commit()
        return SimpleNamespace(resource_id=res.id, slot_id=slot.id)


def call(user, method: str, path: str, json=None, c: TestClient | None = None):
    return (c or client).request(
        method, API + path, headers={"Authorization": f"Bearer {user.token}"}, json=json
    )


def book(user, listing, task: str = "Ploughing"):
    return call(
        user,
        "POST",
        "/bookings",
        {"resource_id": str(listing.resource_id), "slot_id": str(listing.slot_id), "task_description": task},
    )


def accept(owner, booking_id):
    return call(owner, "PATCH", f"/bookings/{booking_id}/respond", {"action": "accept"})


def fire(calls: list[tuple]) -> list:
    """Run (user, method, path, json) calls at the same instant, one thread each."""
    barrier = threading.Barrier(len(calls), timeout=15)

    def worker(item):
        user, method, path, body = item
        c = TestClient(app)  # own client per thread
        barrier.wait()  # everybody released together
        return call(user, method, path, body, c=c)

    with ThreadPoolExecutor(max_workers=len(calls)) as pool:
        return list(pool.map(worker, calls))


def db_scalar(sql: str, **params):
    with engine.connect() as conn:
        return conn.execute(text(sql), params).scalar()


def completed_booking(owner, requester, listing) -> str:
    bid = book(requester, listing).json()["id"]
    assert accept(owner, bid).status_code == 200
    assert call(owner, "PATCH", f"/bookings/{bid}/complete").status_code == 200
    return bid


# ------------------------------------------------------------------ happy path & rules

def test_create_booking_happy_path():
    owner, farmer = make_user("provider"), make_user()
    r = book(farmer, add_listing(owner))
    assert r.status_code == 201
    body = r.json()
    assert body["status"] == "pending"
    assert body["counterparty_phone"] is None
    assert body["requester"]["id"] == str(farmer.id)


def test_cannot_book_own_resource():
    owner = make_user("provider")
    assert book(owner, add_listing(owner)).status_code == 403


def test_incomplete_profile_cannot_book():
    owner, newbie = make_user("provider"), make_user(complete=False)
    assert book(newbie, add_listing(owner)).status_code == 403


def test_slot_must_belong_to_resource():
    owner, farmer = make_user("provider"), make_user()
    a, b = add_listing(owner), add_listing(owner)
    r = call(
        farmer,
        "POST",
        "/bookings",
        {"resource_id": str(a.resource_id), "slot_id": str(b.slot_id)},
    )
    assert r.status_code == 404


def test_only_owner_can_respond_and_phone_is_revealed_after_accept():
    owner, farmer, stranger = make_user("provider"), make_user(), make_user()
    bid = book(farmer, add_listing(owner)).json()["id"]

    assert call(farmer, "PATCH", f"/bookings/{bid}/respond", {"action": "accept"}).status_code == 403
    assert call(stranger, "PATCH", f"/bookings/{bid}/respond", {"action": "accept"}).status_code == 403

    r = accept(owner, bid)
    assert r.status_code == 200
    assert r.json()["status"] == "accepted"
    assert r.json()["counterparty_phone"] == farmer.phone  # owner sees the farmer's number
    assert call(farmer, "GET", f"/bookings/{bid}").json()["counterparty_phone"] == owner.phone
    assert call(stranger, "GET", f"/bookings/{bid}").status_code == 403


def test_accept_auto_rejects_others_and_blocks_new_requests():
    owner, f1, f2, f3 = make_user("provider"), make_user(), make_user(), make_user()
    listing = add_listing(owner)
    b1 = book(f1, listing).json()["id"]
    b2 = book(f2, listing).json()["id"]  # several pending requests are allowed

    assert accept(owner, b1).status_code == 200
    assert call(f2, "GET", f"/bookings/{b2}").json()["status"] == "rejected"
    assert book(f3, listing).status_code == 409  # slot is now booked


def test_respond_reject_and_double_respond():
    owner, farmer = make_user("provider"), make_user()
    bid = book(farmer, add_listing(owner)).json()["id"]
    r = call(owner, "PATCH", f"/bookings/{bid}/respond", {"action": "reject"})
    assert r.status_code == 200 and r.json()["status"] == "rejected"
    assert accept(owner, bid).status_code == 409


def test_respond_rejects_unknown_action():
    owner, farmer = make_user("provider"), make_user()
    bid = book(farmer, add_listing(owner)).json()["id"]
    assert call(owner, "PATCH", f"/bookings/{bid}/respond", {"action": "explode"}).status_code == 422


def test_duplicate_request_by_same_farmer_is_409():
    owner, farmer = make_user("provider"), make_user()
    listing = add_listing(owner)
    assert book(farmer, listing).status_code == 201
    assert book(farmer, listing).status_code == 409


def test_cancel_rules_and_slot_is_freed():
    owner, f1, f2 = make_user("provider"), make_user(), make_user()
    listing = add_listing(owner)
    bid = book(f1, listing).json()["id"]

    # owner cannot cancel a pending request (must reject)
    assert call(owner, "PATCH", f"/bookings/{bid}/cancel").status_code == 409
    assert accept(owner, bid).status_code == 200
    assert book(f2, listing).status_code == 409

    # owner may cancel an accepted booking -> slot freed
    r = call(owner, "PATCH", f"/bookings/{bid}/cancel")
    assert r.status_code == 200 and r.json()["status"] == "cancelled"
    assert db_scalar("SELECT is_booked FROM availability_slots WHERE id=:s", s=listing.slot_id) is False
    assert book(f2, listing).status_code == 201
    assert call(owner, "PATCH", f"/bookings/{bid}/cancel").status_code == 409  # already cancelled


def test_requester_can_cancel_pending():
    owner, farmer = make_user("provider"), make_user()
    bid = book(farmer, add_listing(owner)).json()["id"]
    r = call(farmer, "PATCH", f"/bookings/{bid}/cancel")
    assert r.status_code == 200 and r.json()["status"] == "cancelled"


def test_complete_rules():
    owner, farmer = make_user("provider"), make_user()

    future = add_listing(owner, start_offset=5)
    b_future = book(farmer, future).json()["id"]
    assert call(owner, "PATCH", f"/bookings/{b_future}/complete").status_code == 409  # still pending
    accept(owner, b_future)
    assert call(owner, "PATCH", f"/bookings/{b_future}/complete").status_code == 409  # before start date

    today = add_listing(owner, start_offset=0)
    b_today = book(farmer, today).json()["id"]
    accept(owner, b_today)
    r = call(farmer, "PATCH", f"/bookings/{b_today}/complete")  # requester may complete too
    assert r.status_code == 200 and r.json()["status"] == "completed"
    assert call(owner, "PATCH", f"/bookings/{b_today}/complete").status_code == 409


def test_incoming_and_outgoing_lists():
    owner, farmer = make_user("provider"), make_user()
    book(farmer, add_listing(owner))
    book(farmer, add_listing(owner))

    inc = call(owner, "GET", "/bookings/incoming").json()
    out = call(farmer, "GET", "/bookings/outgoing").json()
    assert inc["total"] == 2 and len(inc["items"]) == 2
    assert out["total"] == 2
    assert call(farmer, "GET", "/bookings/incoming").json()["total"] == 0
    assert call(owner, "GET", "/bookings/outgoing").json()["total"] == 0
    assert call(owner, "GET", "/bookings/incoming?status=accepted").json()["total"] == 0
    assert call(owner, "GET", "/bookings/incoming?limit=1").json()["total"] == 2


# ------------------------------------------------------------------ ratings

def test_rating_rules_and_trust_score_average():
    owner, r1, r2, stranger = make_user("provider"), make_user(), make_user(), make_user()
    l1, l2 = add_listing(owner), add_listing(owner)

    pending = book(r1, l1).json()["id"]
    assert call(r1, "POST", f"/bookings/{pending}/rating", {"score": 5}).status_code == 409  # not completed

    accept(owner, pending)
    call(owner, "PATCH", f"/bookings/{pending}/complete")
    assert call(stranger, "POST", f"/bookings/{pending}/rating", {"score": 5}).status_code == 403
    assert call(r1, "POST", f"/bookings/{pending}/rating", {"score": 6}).status_code == 422

    r = call(r1, "POST", f"/bookings/{pending}/rating", {"score": 5, "comment": "On time"})
    assert r.status_code == 201
    assert r.json()["rated_user_id"] == str(owner.id)  # automatically the other party
    assert call(r1, "POST", f"/bookings/{pending}/rating", {"score": 4}).status_code == 409  # duplicate

    b2 = completed_booking(owner, r2, l2)
    assert call(r2, "POST", f"/bookings/{b2}/rating", {"score": 3}).status_code == 201

    profile = call(r1, "GET", f"/users/{owner.id}").json()
    assert profile["trust_score"] == 4.0 and profile["rating_count"] == 2

    listing = call(r1, "GET", f"/users/{owner.id}/ratings").json()
    assert listing["total"] == 2 and listing["items"][0]["score"] == 3  # newest first


def test_both_parties_can_rate_each_other():
    owner, farmer = make_user("provider"), make_user()
    bid = completed_booking(owner, farmer, add_listing(owner))
    assert call(owner, "POST", f"/bookings/{bid}/rating", {"score": 4}).status_code == 201
    assert call(farmer, "GET", f"/users/{farmer.id}").json()["trust_score"] == 4.0


# ------------------------------------------------------------------ CONCURRENCY (the viva tests)

def test_concurrent_accepts_for_same_slot_only_one_wins():
    """6 farmers have pending requests on ONE slot. The owner's accept for every one of them
    arrives at the same instant (think: double-tapping, two devices, a retry storm)."""
    n = 6
    owner = make_user("provider")
    farmers = [make_user() for _ in range(n)]
    listing = add_listing(owner)
    ids = [book(f, listing).json()["id"] for f in farmers]

    responses = fire([(owner, "PATCH", f"/bookings/{b}/respond", {"action": "accept"}) for b in ids])

    codes = sorted(r.status_code for r in responses)
    assert codes == [200] + [409] * (n - 1), codes  # exactly one winner, nobody got a 500
    assert db_scalar(
        "SELECT count(*) FROM bookings WHERE slot_id=:s AND status='accepted'", s=listing.slot_id
    ) == 1
    assert db_scalar("SELECT is_booked FROM availability_slots WHERE id=:s", s=listing.slot_id) is True


def test_concurrent_double_accept_of_same_booking():
    owner, farmer = make_user("provider"), make_user()
    listing = add_listing(owner)
    bid = book(farmer, listing).json()["id"]

    responses = fire([(owner, "PATCH", f"/bookings/{bid}/respond", {"action": "accept"})] * 2)

    assert sorted(r.status_code for r in responses) == [200, 409]
    assert db_scalar("SELECT status FROM bookings WHERE id=:b", b=bid) == "accepted"


def test_concurrent_duplicate_requests_from_same_farmer():
    """Double-tap on the 'Request booking' button: exactly one request is created."""
    owner, farmer = make_user("provider"), make_user()
    listing = add_listing(owner)
    body = {"resource_id": str(listing.resource_id), "slot_id": str(listing.slot_id)}

    responses = fire([(farmer, "POST", "/bookings", body)] * 3)

    assert sorted(r.status_code for r in responses) == [201, 409, 409]
    assert db_scalar("SELECT count(*) FROM bookings WHERE slot_id=:s", s=listing.slot_id) == 1


def test_concurrent_accept_and_cancel_ends_in_consistent_state():
    """Owner accepts while the farmer cancels the same pending request."""
    owner, farmer = make_user("provider"), make_user()
    listing = add_listing(owner)
    bid = book(farmer, listing).json()["id"]

    fire(
        [
            (owner, "PATCH", f"/bookings/{bid}/respond", {"action": "accept"}),
            (farmer, "PATCH", f"/bookings/{bid}/cancel", None),
        ]
    )

    status = db_scalar("SELECT status FROM bookings WHERE id=:b", b=bid)
    is_booked = db_scalar("SELECT is_booked FROM availability_slots WHERE id=:s", s=listing.slot_id)
    # Either order is legal, but the slot flag must always agree with the booking status.
    assert (status, is_booked) in {("accepted", True), ("cancelled", False)}


def test_db_unique_index_is_the_safety_net():
    """Layer 2 on its own: bypass ALL application code and ask PostgreSQL directly to accept two
    bookings for one slot. The partial unique index must refuse the second one."""
    owner, f1, f2 = make_user("provider"), make_user(), make_user()
    listing = add_listing(owner)
    with SessionLocal() as db:
        b1 = Booking(requester_id=f1.id, resource_id=listing.resource_id, slot_id=listing.slot_id)
        b2 = Booking(requester_id=f2.id, resource_id=listing.resource_id, slot_id=listing.slot_id)
        db.add_all([b1, b2])
        db.commit()
        b1.status = "accepted"
        db.commit()
        b2.status = "accepted"
        with pytest.raises(IntegrityError) as exc:
            db.commit()
        assert exc.value.orig.pgcode == "23505"  # unique_violation
        db.rollback()


def test_concurrent_ratings_of_same_user_do_not_lose_updates():
    owner, r1, r2 = make_user("provider"), make_user(), make_user()
    b1 = completed_booking(owner, r1, add_listing(owner))
    b2 = completed_booking(owner, r2, add_listing(owner))

    responses = fire(
        [
            (r1, "POST", f"/bookings/{b1}/rating", {"score": 5}),
            (r2, "POST", f"/bookings/{b2}/rating", {"score": 4}),
        ]
    )

    assert [r.status_code for r in responses] == [201, 201]
    assert float(db_scalar("SELECT trust_score FROM users WHERE id=:u", u=owner.id)) == 4.5
    assert db_scalar("SELECT rating_count FROM users WHERE id=:u", u=owner.id) == 2


def test_two_people_rating_each_other_at_once_does_not_deadlock():
    owner, farmer = make_user("provider"), make_user()
    bid = completed_booking(owner, farmer, add_listing(owner))

    responses = fire(
        [
            (owner, "POST", f"/bookings/{bid}/rating", {"score": 5}),
            (farmer, "POST", f"/bookings/{bid}/rating", {"score": 3}),
        ]
    )

    assert [r.status_code for r in responses] == [201, 201]
    assert db_scalar("SELECT rating_count FROM users WHERE id=:u", u=owner.id) == 1
    assert db_scalar("SELECT rating_count FROM users WHERE id=:u", u=farmer.id) == 1