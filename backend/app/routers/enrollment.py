from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload
from pydantic import BaseModel
from app.database import get_db
from app.models.models import (
    Enrollment, Course, User, VideoProgress, Material, Chapter,
    Subscription, SubscriptionStatus, ChapterProgress, Standard
)
from app.auth import get_current_user
from datetime import datetime

router = APIRouter()

class EnrollSchema(BaseModel):
    course_id: int


@router.post("/", status_code=201)
def enroll(
    data: EnrollSchema,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    # 1. Fetch the course
    course = db.query(Course).filter(Course.id == data.course_id).first()
    if not course:
        raise HTTPException(404, "Course not found")

    # 2. Check for active subscription that matches course's standard_id
    now = datetime.utcnow()
    q = db.query(Subscription).filter(
        Subscription.user_id == current_user.id,
        Subscription.status  == SubscriptionStatus.active,
        Subscription.end_date >= now,
    )

    if course.standard_id:
        # Subscription must cover this standard
        sub = q.filter(Subscription.standard_id == course.standard_id).first()
        if not sub:
            # Get the standard info to give a helpful error
            std = db.query(Standard).filter(Standard.id == course.standard_id).first()
            std_info = f"{std.board} {std.name}" if std else f"standard_id={course.standard_id}"
            raise HTTPException(
                403,
                f"You need an active subscription for {std_info} to enroll in this course. "
                f"Please subscribe first."
            )
    else:
        # Course has no standard — just need any active subscription
        sub = q.first()
        if not sub:
            raise HTTPException(403, "Active subscription required to enroll")

    # 3. Prevent duplicate enrollment
    existing = db.query(Enrollment).filter(
        Enrollment.student_id == current_user.id,
        Enrollment.course_id  == data.course_id,
    ).first()
    if existing:
        raise HTTPException(400, "Already enrolled in this course")

    e = Enrollment(student_id=current_user.id, course_id=data.course_id)
    db.add(e)
    db.commit()
    db.refresh(e)
    return {"message": "Enrolled successfully", "enrollment_id": e.id}


@router.get("/my")
def my_enrollments(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    enrollments = db.query(Enrollment).options(
        joinedload(Enrollment.course)
    ).filter(Enrollment.student_id == current_user.id).all()
    return [_e(e) for e in enrollments]


@router.get("/student/{student_id}")
def student_enrollments(
    student_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    enrollments = db.query(Enrollment).options(
        joinedload(Enrollment.course)
    ).filter(Enrollment.student_id == student_id).all()
    return [_e(e) for e in enrollments]


def _e(e: Enrollment):
    return {
        "id"       : e.id,
        "course_id": e.course_id,
        "progress" : e.progress,
        "rating"   : e.rating,
        "review"   : e.review,
        "course"   : {
            "id"        : e.course.id,
            "title"     : e.course.title,
            "thumbnail" : e.course.thumbnail,
            "standard_id": e.course.standard_id,
            "subject_id": e.course.subject_id,
        } if e.course else None,
    }
