from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session, joinedload
from app.database import get_db
from app.models.models import Course, Enrollment, User, QuizResult, VideoProgress, Material, Chapter
from app.auth import require_teacher

router = APIRouter()

@router.get("/my-courses")
def my_courses(db: Session = Depends(get_db), current_user: User = Depends(require_teacher)):
    courses = db.query(Course).filter(Course.teacher_id == current_user.id).all()
    return [{
        "id": c.id, "title": c.title, "thumbnail": c.thumbnail,
        "is_published": c.is_published, "total_videos": c.total_videos,
        "total_rating": c.total_rating,
        "total_enrolled": db.query(Enrollment).filter(Enrollment.course_id == c.id).count()
    } for c in courses]

@router.get("/dashboard")
def teacher_dashboard(db: Session = Depends(get_db), current_user: User = Depends(require_teacher)):
    courses = db.query(Course).filter(Course.teacher_id == current_user.id).all()
    course_ids = [c.id for c in courses]
    total_enrolled = db.query(Enrollment).filter(Enrollment.course_id.in_(course_ids)).count() if course_ids else 0
    return {
        "total_courses" : len(courses),
        "published"     : sum(1 for c in courses if c.is_published),
        "total_enrolled": total_enrolled,
        "teacher_id"    : current_user.id,
        "teacher_name"  : f"{current_user.firstname} {current_user.lastname}",
    }

@router.get("/courses/{course_id}/students")
def course_students(course_id: int, db: Session = Depends(get_db), current_user: User = Depends(require_teacher)):
    """Teacher sees all enrolled students with their progress and quiz scores."""
    # Eagerly load chapters so course.chapters is never empty
    course = db.query(Course).options(
        joinedload(Course.chapters)
    ).filter(Course.id == course_id).first()

    chapter_ids = [ch.id for ch in course.chapters] if course else []

    enrollments = db.query(Enrollment).filter(Enrollment.course_id == course_id).all()
    result = []
    for e in enrollments:
        student = db.query(User).filter(User.id == e.student_id).first()
        if not student:
            continue

        quiz_results = []
        if chapter_ids:
            # Also include results where chapter_id IS NULL (submitted without chapter context)
            # by fetching ALL quiz results for this student and filtering by quiz linked to our chapters
            from sqlalchemy import or_
            qr_list = db.query(QuizResult).filter(
                QuizResult.user_id == e.student_id,
                or_(
                    QuizResult.chapter_id.in_(chapter_ids),
                    QuizResult.chapter_id.is_(None)
                )
            ).all()
            # For null chapter_id results, verify quiz belongs to this course via Chapter.quiz_id
            from app.models.models import Quiz
            course_quiz_ids = {ch.quiz_id for ch in (course.chapters if course else []) if ch.quiz_id}
            filtered = [
                qr for qr in qr_list
                if qr.chapter_id in chapter_ids
                or (qr.chapter_id is None and qr.quiz_id in course_quiz_ids)
            ]
            quiz_results = [{
                "quiz_id": qr.quiz_id,
                "chapter_id": qr.chapter_id,
                "score": qr.score,
                "total": qr.total,
                "passed": qr.passed,
                "percentage": round((qr.score / qr.total * 100), 1) if qr.total else 0,
                "attempted_at": str(qr.created_at),
            } for qr in filtered]

        result.append({
            "student_id": student.id,
            "name": f"{student.firstname} {student.lastname}",
            "email": student.email,
            "board": student.board,
            "standard": student.standard,
            "progress": e.progress,
            "enrolled_at": str(e.enrolled_at),
            "quiz_results": quiz_results,
            "quizzes_passed": sum(1 for q in quiz_results if q["passed"]),
            "total_quizzes": len(quiz_results),
        })
    return result
