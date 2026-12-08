from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload
from app.database import get_db
from app.models.models import (
    Certificate, Enrollment, Course, User,
    Chapter, ChapterProgress
)
from app.auth import get_current_user

router = APIRouter()


def _is_course_fully_completed(course_id: int, user_id: int, db: Session) -> bool:
    """
    Returns True when every chapter in the course has:
      1. All videos watched (all_videos_done = True)
      2. Quiz passed (quiz_passed = True)
    Chapters without a quiz only require all videos done.
    """
    course = db.query(Course).options(
        joinedload(Course.chapters)
    ).filter(Course.id == course_id).first()

    if not course or not course.chapters:
        return False

    for chapter in course.chapters:
        cp = db.query(ChapterProgress).filter(
            ChapterProgress.user_id == user_id,
            ChapterProgress.chapter_id == chapter.id,
        ).first()

        # All videos must be done
        if not cp or not cp.all_videos_done:
            return False

        # If chapter has a quiz, it must be passed
        if chapter.quiz_id and (not cp or not cp.quiz_passed):
            return False

    return True


def _cert_out(cert: Certificate):
    return {
        "id": cert.id,
        "course_id": cert.course_id,
        "course_title": cert.course.title if cert.course else None,
        "student_id": cert.student_id,
        "student_name": (
            f"{cert.student.firstname} {cert.student.lastname}"
            if cert.student else None
        ),
        "issued_at": cert.issued_at.isoformat() if cert.issued_at else None,
        "certificate_url": cert.certificate_url,
    }


# ── Issue certificate ────────────────────────────────────────────────────────

@router.post("/issue/{course_id}", status_code=201)
def issue_certificate(
    course_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    # 1. Must be enrolled
    enrollment = db.query(Enrollment).filter(
        Enrollment.student_id == current_user.id,
        Enrollment.course_id == course_id,
    ).first()
    if not enrollment:
        raise HTTPException(403, "You are not enrolled in this course")

    # 2. Must have completed all videos
    if not _is_course_fully_completed(course_id, current_user.id, db):
        raise HTTPException(
            400,
            "You must complete all chapter videos and pass all quizzes before receiving a certificate"
        )

    # 3. Avoid duplicates
    existing = db.query(Certificate).filter(
        Certificate.student_id == current_user.id,
        Certificate.course_id == course_id,
    ).first()
    if existing:
        return _cert_out(
            db.query(Certificate).options(
                joinedload(Certificate.student),
                joinedload(Certificate.course),
            ).filter(Certificate.id == existing.id).first()
        )

    # 4. Issue new certificate
    cert = Certificate(student_id=current_user.id, course_id=course_id)
    db.add(cert)
    db.commit()
    db.refresh(cert)

    # Reload with relationships
    cert = db.query(Certificate).options(
        joinedload(Certificate.student),
        joinedload(Certificate.course),
    ).filter(Certificate.id == cert.id).first()

    return _cert_out(cert)


# ── My certificates ──────────────────────────────────────────────────────────

@router.get("/my")
def my_certificates(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    certs = db.query(Certificate).options(
        joinedload(Certificate.student),
        joinedload(Certificate.course),
    ).filter(Certificate.student_id == current_user.id).all()
    return [_cert_out(c) for c in certs]


# ── Check if certificate exists for a course ────────────────────────────────

@router.get("/check/{course_id}")
def check_certificate(
    course_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    cert = db.query(Certificate).options(
        joinedload(Certificate.student),
        joinedload(Certificate.course),
    ).filter(
        Certificate.student_id == current_user.id,
        Certificate.course_id == course_id,
    ).first()

    is_completed = _is_course_fully_completed(course_id, current_user.id, db)

    return {
        "has_certificate": cert is not None,
        "is_course_completed": is_completed,
        "certificate": _cert_out(cert) if cert else None,
    }