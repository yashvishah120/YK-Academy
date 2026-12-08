from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload
from pydantic import BaseModel
from typing import Optional
from datetime import datetime, timedelta
from app.database import get_db
from app.models.models import Subscription, SubscriptionType, SubscriptionStatus, User, Standard
from app.auth import get_current_user, require_admin

router = APIRouter()

PRICES = {
    "monthly": 299.0,
    "yearly" : 2499.0,
}

class SubscribeSchema(BaseModel):
    type        : str            # "monthly" or "yearly"
    board       : str            # "GSEB" / "CBSE" / "ICSE"
    standard_id : int            # required — the standard being subscribed to


@router.get("/plans")
def get_plans():
    return {
        "plans": [
            {"type": "monthly", "price": PRICES["monthly"], "duration": "30 days",  "label": "Monthly Plan"},
            {"type": "yearly",  "price": PRICES["yearly"],  "duration": "365 days", "label": "Yearly Plan", "savings": "Save 30%"},
        ]
    }


@router.get("/boards")
def get_boards():
    """Public — no auth needed. Returns available boards."""
    return ["GSEB", "CBSE", "ICSE"]


@router.get("/standards")
def get_standards_for_board(board: str, db: Session = Depends(get_db)):
    """Public — no auth needed. Returns standards for a board (for subscription screen)."""
    stds = db.query(Standard).filter(Standard.board == board).order_by(Standard.number).all()
    return [{"id": s.id, "name": s.name, "number": s.number, "board": s.board} for s in stds]


@router.post("/subscribe", status_code=201)
def subscribe(
    data: SubscribeSchema,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    # Validate board
    valid_boards = ["GSEB", "CBSE", "ICSE"]
    if data.board not in valid_boards:
        raise HTTPException(400, f"Invalid board. Must be one of {valid_boards}")

    # Validate standard belongs to board
    std = db.query(Standard).filter(
        Standard.id == data.standard_id,
        Standard.board == data.board
    ).first()
    if not std:
        raise HTTPException(400, "Standard not found for the selected board")

    # Check if user already has an active subscription for this board+standard
    existing = db.query(Subscription).filter(
        Subscription.user_id    == current_user.id,
        Subscription.status     == SubscriptionStatus.active,
        Subscription.end_date   >= datetime.utcnow(),
        Subscription.board      == data.board,
        Subscription.standard_id == data.standard_id,
    ).first()
    if existing:
        raise HTTPException(400, f"You already have an active subscription for {data.board} {std.name}")

    days = 30 if data.type == "monthly" else 365
    sub = Subscription(
        user_id     = current_user.id,
        type        = data.type,
        status      = SubscriptionStatus.active,
        price       = PRICES.get(data.type, 299.0),
        start_date  = datetime.utcnow(),
        end_date    = datetime.utcnow() + timedelta(days=days),
        standard_id = data.standard_id,
        board       = data.board,
    )
    db.add(sub)
    db.commit()
    db.refresh(sub)
    return _s(sub)


@router.get("/my")
def my_subscriptions(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    subs = db.query(Subscription).options(
        joinedload(Subscription.standard)
    ).filter(Subscription.user_id == current_user.id).order_by(Subscription.created_at.desc()).all()
    return [_s(s) for s in subs]


@router.get("/active")
def active_subscriptions(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Returns all currently active subscriptions for the user (multiple boards/standards)."""
    now = datetime.utcnow()
    subs = db.query(Subscription).options(
        joinedload(Subscription.standard)
    ).filter(
        Subscription.user_id == current_user.id,
        Subscription.status  == SubscriptionStatus.active,
        Subscription.end_date >= now,
    ).all()
    return {
        "is_active": len(subs) > 0,
        "subscriptions": [_s(s) for s in subs],
    }


@router.get("/status")
def subscription_status(
    board: Optional[str] = None,
    standard_id: Optional[int] = None,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Check subscription status.
    - No params: returns all active subscriptions summary.
    - With board+standard_id: checks specific subscription.
    """
    now = datetime.utcnow()
    q = db.query(Subscription).filter(
        Subscription.user_id == current_user.id,
        Subscription.status  == SubscriptionStatus.active,
        Subscription.end_date >= now,
    )
    if board:
        q = q.filter(Subscription.board == board)
    if standard_id:
        q = q.filter(Subscription.standard_id == standard_id)

    subs = q.all()
    if subs:
        active = subs[0]
        days_left = (active.end_date - now).days
        return {
            "is_active": True,
            "days_left": days_left,
            "plan": active.type,
            "end_date": str(active.end_date),
            "board": active.board,
            "standard_id": active.standard_id,
            "count": len(subs),
        }
    return {"is_active": False, "days_left": 0}


@router.get("/check")
def check_subscription_for_course(
    course_standard_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Check if user has an active subscription that covers the given standard_id."""
    now = datetime.utcnow()
    sub = db.query(Subscription).filter(
        Subscription.user_id     == current_user.id,
        Subscription.status      == SubscriptionStatus.active,
        Subscription.end_date    >= now,
        Subscription.standard_id == course_standard_id,
    ).first()
    if sub:
        return {"has_access": True, "subscription_id": sub.id, "board": sub.board}
    return {"has_access": False}


@router.put("/{sub_id}/activate")
def activate_subscription(
    sub_id: int,
    db: Session = Depends(get_db),
    admin=Depends(require_admin),
):
    sub = db.query(Subscription).filter(Subscription.id == sub_id).first()
    if not sub: raise HTTPException(404, "Not found")
    sub.status = SubscriptionStatus.active
    db.commit()
    return _s(sub)


@router.get("/admin/all")
def admin_all_subscriptions(
    db: Session = Depends(get_db),
    admin=Depends(require_admin),
):
    subs = db.query(Subscription).options(joinedload(Subscription.standard)).all()
    return [_s_admin(s) for s in subs]


def _s(sub: Subscription):
    std_name = sub.standard.name if sub.standard else None
    return {
        "id"          : sub.id,
        "type"        : sub.type,
        "status"      : sub.status,
        "price"       : sub.price,
        "start_date"  : str(sub.start_date),
        "end_date"    : str(sub.end_date),
        "standard_id" : sub.standard_id,
        "standard_name": std_name,
        "board"       : sub.board,
    }

def _s_admin(sub: Subscription):
    d = _s(sub)
    d["user_id"] = sub.user_id
    return d