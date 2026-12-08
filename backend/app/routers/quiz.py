from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import List, Optional
from app.database import get_db
from app.models.models import (
    Quiz, Question, QuizResult, User, Chapter,
    ChapterProgress, Certificate, Enrollment, Course
)
from app.auth import get_current_user, require_teacher
from datetime import datetime

router = APIRouter()


class QuestionSchema(BaseModel):
    text: str
    option_a: str
    option_b: str
    option_c: Optional[str] = None
    option_d: Optional[str] = None
    answer: str
    explanation: Optional[str] = None


class QuizSchema(BaseModel):
    title: str
    pass_percent: int = 50
    questions: List[QuestionSchema]


class SubmitSchema(BaseModel):
    answers: dict       # {question_id: "A"/"B"/"C"/"D"}
    chapter_id: Optional[int] = None


# ── Shared helper ─────────────────────────────────────────────────────────────
def _check_all_chapters_passed(course_id: int, user_id: int, db: Session) -> bool:
    """True only if every chapter that has a quiz has quiz_passed=True."""
    chapters = db.query(Chapter).filter(Chapter.course_id == course_id).all()
    if not chapters:
        return False
    chapters_with_quiz = [ch for ch in chapters if ch.quiz_id is not None]
    if not chapters_with_quiz:
        return True   # no quizzes in course → eligible
    for ch in chapters_with_quiz:
        cp = db.query(ChapterProgress).filter(
            ChapterProgress.user_id == user_id,
            ChapterProgress.chapter_id == ch.id,
        ).first()
        if not cp or not cp.quiz_passed:
            return False
    return True


@router.post("/", status_code=201)
def create_quiz(data: QuizSchema, db: Session = Depends(get_db),
                current_user=Depends(require_teacher)):
    quiz = Quiz(title=data.title, pass_percent=data.pass_percent)
    db.add(quiz)
    db.flush()
    for q in data.questions:
        db.add(Question(quiz_id=quiz.id, **q.dict()))
    db.commit()
    db.refresh(quiz)
    return _q(quiz)


@router.get("/my-results")
def my_quiz_results(db: Session = Depends(get_db),
                    current_user: User = Depends(get_current_user)):
    results = (
        db.query(QuizResult)
        .filter(QuizResult.user_id == current_user.id)
        .order_by(QuizResult.created_at.desc())
        .all()
    )
    out = []
    for r in results:
        ch = db.query(Chapter).filter(Chapter.id == r.chapter_id).first() if r.chapter_id else None
        quiz = r.quiz
        course_title = None
        if ch and ch.course:
            course_title = ch.course.title
        out.append({
            "id": r.id,
            "quiz_id": r.quiz_id,
            "quiz_title": quiz.title if quiz else None,
            "chapter_id": r.chapter_id,
            "chapter_title": ch.title if ch else None,
            "course_title": course_title,
            "score": r.score,
            "total": r.total,
            "passed": r.passed,
            "percentage": round((r.score / r.total * 100), 1) if r.total else 0,
            "attempted_at": str(r.created_at),
            "created_at": str(r.created_at),
        })
    return out


@router.get("/student/{student_id}/results")
def student_quiz_results(student_id: int, db: Session = Depends(get_db),
                         current_user: User = Depends(get_current_user)):
    results = (
        db.query(QuizResult)
        .filter(QuizResult.user_id == student_id)
        .order_by(QuizResult.created_at.desc())
        .all()
    )
    out = []
    for r in results:
        ch = db.query(Chapter).filter(Chapter.id == r.chapter_id).first() if r.chapter_id else None
        quiz = r.quiz
        course_title = None
        if ch and ch.course:
            course_title = ch.course.title
        out.append({
            "id": r.id,
            "quiz_id": r.quiz_id,
            "quiz_title": quiz.title if quiz else None,
            "chapter_id": r.chapter_id,
            "chapter_title": ch.title if ch else None,
            "course_title": course_title,
            "score": r.score,
            "total": r.total,
            "passed": r.passed,
            "percentage": round((r.score / r.total * 100), 1) if r.total else 0,
            "attempted_at": str(r.created_at),
            "created_at": str(r.created_at),
        })
    return out


@router.get("/{quiz_id}")
def get_quiz(quiz_id: int, db: Session = Depends(get_db),
             current_user: User = Depends(get_current_user)):
    quiz = db.query(Quiz).filter(Quiz.id == quiz_id).first()
    if not quiz:
        raise HTTPException(404, "Quiz not found")

    # FIX: Only block if cp row EXISTS and videos are NOT done.
    # If no cp row yet (first time), allow access.
    ch = db.query(Chapter).filter(Chapter.quiz_id == quiz_id).first()
    if ch:
        cp = db.query(ChapterProgress).filter(
            ChapterProgress.user_id == current_user.id,
            ChapterProgress.chapter_id == ch.id,
        ).first()
        if cp and not cp.all_videos_done:
            raise HTTPException(403, "Complete all videos in this chapter first")

    return _q(quiz)


@router.post("/{quiz_id}/submit")
def submit_quiz(quiz_id: int, data: SubmitSchema, db: Session = Depends(get_db),
                current_user: User = Depends(get_current_user)):
    quiz = db.query(Quiz).filter(Quiz.id == quiz_id).first()
    if not quiz:
        raise HTTPException(404, "Quiz not found")

    # ── Grade ─────────────────────────────────────────────────────────────────
    score = 0
    results = []
    for question in quiz.questions:
        user_ans = data.answers.get(str(question.id), "").upper()
        correct = user_ans == question.answer.upper()
        if correct:
            score += 1
        results.append({
            "question_id": question.id,
            "question": question.text,
            "your_answer": user_ans,
            "correct_ans": question.answer,
            "is_correct": correct,
            "explanation": question.explanation,
        })

    total = len(quiz.questions)
    pct = round((score / total) * 100, 1) if total else 0
    passed = pct >= quiz.pass_percent

    # ── Save result ───────────────────────────────────────────────────────────
    result = QuizResult(
        user_id=current_user.id, quiz_id=quiz_id,
        score=score, total=total, passed=passed,
        chapter_id=data.chapter_id,
    )
    db.add(result)
    db.commit()

    # ── Mark chapter quiz_passed if passed ────────────────────────────────────
    if passed and data.chapter_id:
        cp = db.query(ChapterProgress).filter(
            ChapterProgress.user_id == current_user.id,
            ChapterProgress.chapter_id == data.chapter_id,
        ).first()
        if not cp:
            cp = ChapterProgress(user_id=current_user.id, chapter_id=data.chapter_id)
            db.add(cp)
        cp.quiz_passed = True
        cp.completed_at = datetime.utcnow()
        db.commit()

    # ── Certificate check (always runs, not only on current pass) ─────────────
    certificate_issued = False
    course_id = None

    if data.chapter_id:
        chapter = db.query(Chapter).filter(Chapter.id == data.chapter_id).first()
        if chapter:
            course_id = chapter.course_id

            if _check_all_chapters_passed(course_id, current_user.id, db):
                enrollment = db.query(Enrollment).filter(
                    Enrollment.student_id == current_user.id,
                    Enrollment.course_id == course_id,
                ).first()

                if enrollment:
                    existing_cert = db.query(Certificate).filter(
                        Certificate.student_id == current_user.id,
                        Certificate.course_id == course_id,
                    ).first()

                    if not existing_cert:
                        new_cert = Certificate(
                            student_id=current_user.id,
                            course_id=course_id,
                            issued_at=datetime.utcnow(),
                        )
                        db.add(new_cert)
                        db.commit()

                    certificate_issued = True

    return {
        "score": score,
        "total": total,
        "percentage": pct,
        "passed": passed,
        "pass_percent": quiz.pass_percent,
        "results": results,
        "certificate_issued": certificate_issued,   # ✅ FIXED: was always missing
        "course_id": course_id,                     # ✅ FIXED: was always missing
    }


@router.put("/{quiz_id}")
def update_quiz(quiz_id: int, data: QuizSchema, db: Session = Depends(get_db),
                current_user=Depends(require_teacher)):
    quiz = db.query(Quiz).filter(Quiz.id == quiz_id).first()
    if not quiz:
        raise HTTPException(404, "Not found")
    quiz.title = data.title
    quiz.pass_percent = data.pass_percent
    for q in quiz.questions:
        db.delete(q)
    db.flush()
    for q in data.questions:
        db.add(Question(quiz_id=quiz_id, **q.dict()))
    db.commit()
    db.refresh(quiz)
    return _q(quiz)


def _q(quiz: Quiz):
    return {
        "id": quiz.id,
        "title": quiz.title,
        "pass_percent": quiz.pass_percent,
        "questions": [
            {
                "id": q.id, "text": q.text,
                "option_a": q.option_a, "option_b": q.option_b,
                "option_c": q.option_c, "option_d": q.option_d,
            }
            for q in quiz.questions
        ],
    }