from fastapi import APIRouter, Depends, HTTPException, UploadFile, File
from sqlalchemy.orm import Session, joinedload
from pydantic import BaseModel
from typing import Optional, List
import shutil, os, uuid
from app.database import get_db
from app.models.models import (
    Course, Chapter, Material, User, Enrollment, Standard, Subject,
    ChapterProgress, VideoProgress
)
from app.auth import get_current_user, require_admin, require_teacher

router = APIRouter()

class CourseSchema(BaseModel):
    title       : str
    description : Optional[str] = None
    standard_id : Optional[int] = None
    subject_id  : Optional[int] = None

# ── Public browse endpoints (NO auth — teacher + student screens need these) ───

@router.get("/boards")
def get_boards():
    """Public: list of available boards."""
    return ["GSEB", "CBSE", "ICSE"]

@router.get("/browse/standards")
def browse_standards(board: str, db: Session = Depends(get_db)):
    """Public: get standards for a board. Used by teacher create-course & student browse."""
    stds = db.query(Standard).filter(Standard.board == board).order_by(Standard.number).all()
    return [{"id": s.id, "name": s.name, "number": s.number, "board": s.board} for s in stds]

@router.get("/browse/subjects")
def browse_subjects(standard_id: int, db: Session = Depends(get_db)):
    """Public: get subjects for a standard. Used by teacher create-course & student browse."""
    subjects = db.query(Subject).filter(Subject.standard_id == standard_id).all()
    return [
        {"id": s.id, "name": s.name, "icon": s.icon, "color": s.color, "standard_id": s.standard_id}
        for s in subjects
    ]

# ── Course listing (public — browsing available courses) ──────────────────────

@router.get("/")
def get_courses(
    standard_id: Optional[int] = None,
    subject_id : Optional[int] = None,
    board      : Optional[str] = None,
    search     : Optional[str] = None,
    db: Session = Depends(get_db),
):
    q = db.query(Course).filter(Course.is_published == True)
    if standard_id: q = q.filter(Course.standard_id == standard_id)
    if subject_id:  q = q.filter(Course.subject_id  == subject_id)
    if search:      q = q.filter(Course.title.ilike(f"%{search}%"))
    if board:
        stds = db.query(Standard.id).filter(Standard.board == board).subquery()
        q = q.filter(Course.standard_id.in_(stds))
    courses = q.options(joinedload(Course.chapters).joinedload(Chapter.materials)).all()
    return [_c(c) for c in courses]

@router.get("/{course_id}")
def get_course(
    course_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    course = db.query(Course).options(
        joinedload(Course.chapters).joinedload(Chapter.materials),
        joinedload(Course.chapters).joinedload(Chapter.quiz),
        joinedload(Course.standard),
    ).filter(Course.id == course_id).first()
    if not course: raise HTTPException(404, "Course not found")

    chapters_data = []
    for i, ch in enumerate(course.chapters):
        unlocked = True
        if i > 0:
            prev = course.chapters[i - 1]
            cp = db.query(ChapterProgress).filter(
                ChapterProgress.user_id    == current_user.id,
                ChapterProgress.chapter_id == prev.id,
            ).first()
            unlocked = bool(cp and cp.quiz_passed)

        mats = []
        for j, m in enumerate(ch.materials):
            vp = db.query(VideoProgress).filter(
                VideoProgress.user_id     == current_user.id,
                VideoProgress.material_id == m.id,
            ).first()
            vid_unlocked = unlocked and (j == 0 or _prev_video_done(ch.materials, j, current_user.id, db))
            mats.append({
                "id": m.id, "title": m.title, "material_type": m.material_type,
                "url": m.url, "duration": m.duration, "order": m.order,
                "is_free": m.is_free, "is_unlocked": vid_unlocked,
                "is_completed": bool(vp and vp.is_completed),
                "watched_secs": vp.watched_secs if vp else 0,
            })

        cp = db.query(ChapterProgress).filter(
            ChapterProgress.user_id    == current_user.id,
            ChapterProgress.chapter_id == ch.id,
        ).first()
        all_done = all(m["is_completed"] for m in mats) if mats else False

        chapters_data.append({
            "id": ch.id, "title": ch.title, "order": ch.order,
            "is_unlocked": unlocked,
            "all_videos_done": all_done,
            "quiz_passed": bool(cp and cp.quiz_passed),
            "quiz_id": ch.quiz_id,
            "materials": mats,
        })

    std = course.standard
    return {
        "id": course.id, "title": course.title, "description": course.description,
        "thumbnail": course.thumbnail,
        "standard_id": course.standard_id,
        "standard_name": std.name if std else None,
        "board": std.board if std else None,
        "subject_id": course.subject_id,
        "teacher_id": course.teacher_id,
        "is_published": course.is_published,
        "total_videos": course.total_videos,
        "total_rating": course.total_rating,
        "chapters": chapters_data,
    }

def _prev_video_done(materials, idx, user_id, db):
    prev = materials[idx - 1]
    vp = db.query(VideoProgress).filter(
        VideoProgress.user_id     == user_id,
        VideoProgress.material_id == prev.id,
    ).first()
    return bool(vp and vp.is_completed)

# ── Teacher / Admin mutations ─────────────────────────────────────────────────

@router.post("/", status_code=201)
def create_course(
    data: CourseSchema,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_teacher),
):
    course = Course(**data.dict(), teacher_id=current_user.id)
    db.add(course); db.commit(); db.refresh(course)
    return _c(course)

@router.put("/{course_id}")
def update_course(
    course_id: int,
    data: CourseSchema,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_teacher),
):
    course = db.query(Course).filter(Course.id == course_id).first()
    if not course: raise HTTPException(404, "Course not found")
    for k, v in data.dict().items():
        setattr(course, k, v)
    db.commit()
    return _c(course)

@router.put("/{course_id}/publish")
def publish_course(
    course_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_teacher),
):
    course = db.query(Course).filter(Course.id == course_id).first()
    if not course: raise HTTPException(404, "Not found")
    course.is_published = True
    db.commit()
    return {"message": "Published"}

@router.delete("/{course_id}")
def delete_course(
    course_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_admin),
):
    course = db.query(Course).filter(Course.id == course_id).first()
    if not course: raise HTTPException(404, "Not found")
    db.delete(course); db.commit()
    return {"message": "Deleted"}

@router.post("/{course_id}/thumbnail")
def upload_thumbnail(
    course_id: int,
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    current_user: User = Depends(require_teacher),
):
    course = db.query(Course).filter(Course.id == course_id).first()
    if not course: raise HTTPException(404, "Not found")
    ext = file.filename.split(".")[-1]
    filename = f"{uuid.uuid4()}.{ext}"
    path = f"uploads/thumbnails/{filename}"
    with open(path, "wb") as f:
        shutil.copyfileobj(file.file, f)
    course.thumbnail = f"/uploads/thumbnails/{filename}"
    db.commit()
    return {"thumbnail": course.thumbnail}

# ── Teacher: list own courses ─────────────────────────────────────────────────

@router.get("/teacher/my")
def my_courses(
    db: Session = Depends(get_db),
    current_user: User = Depends(require_teacher),
):
    courses = db.query(Course).filter(Course.teacher_id == current_user.id).all()
    return [_c(c) for c in courses]

# ── Serializers ────────────────────────────────────────────────────────────────

def _c(course: Course):
    return {
        "id"          : course.id,
        "title"       : course.title,
        "description" : course.description,
        "thumbnail"   : course.thumbnail,
        "standard_id" : course.standard_id,
        "subject_id"  : course.subject_id,
        "teacher_id"  : course.teacher_id,
        "is_published": course.is_published,
        "total_videos": course.total_videos,
        "total_rating": course.total_rating,
        "chapters"    : [_ch(ch) for ch in (course.chapters or [])],
    }

def _ch(chapter: Chapter):
    return {
        "id": chapter.id, "title": chapter.title, "order": chapter.order,
        "quiz_id": chapter.quiz_id,
        "materials": [_m(m) for m in (chapter.materials or [])],
    }

def _m(m: Material):
    return {
        "id": m.id, "title": m.title, "material_type": m.material_type,
        "url": m.url, "duration": m.duration, "order": m.order, "is_free": m.is_free,
    }

@router.put("/{course_id}/unpublish")
def unpublish_course(
    course_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_teacher),
):
    course = db.query(Course).filter(Course.id == course_id).first()
    if not course: raise HTTPException(404, "Not found")
    course.is_published = False
    db.commit()
    return {"message": "Unpublished"}
