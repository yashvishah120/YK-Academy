from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import Optional
from datetime import datetime
from fastapi import File, UploadFile
from app.database import get_db
from sqlalchemy.orm import joinedload
from app.models.models import Material, VideoProgress, Chapter, ChapterProgress, User, Enrollment, Course
from app.auth import get_current_user, require_teacher

router = APIRouter()

# ── SCHEMA ──────────────────────────────────────────────────────────────
class MaterialSchema(BaseModel):
    title: str
    material_type: str = "video"
    url: Optional[str] = None
    duration: int = 0
    order: int = 0
    is_free: bool = False
    chapter_id: int

# ── ADD MATERIAL ─────────────────────────────────────────────────────────
@router.post("/", status_code=201)
def add_material(
    data: MaterialSchema,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_teacher)
):
    ch = db.query(Chapter).filter(Chapter.id == data.chapter_id).first()
    if not ch:
        raise HTTPException(status_code=404, detail="Chapter not found")

    mat = Material(**data.dict())
    db.add(mat)

    # Update total videos in course
    if ch.course:
        ch.course.total_videos += 1

    db.commit()
    db.refresh(mat)
    return _material_response(mat)

# ── CAN WATCH ────────────────────────────────────────────────────────────
@router.get("/{material_id}/can-watch")
def can_watch(
    material_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    mat = db.query(Material).options(
        joinedload(Material.chapter).joinedload(Chapter.course).joinedload(Course.teacher)
    ).filter(Material.id == material_id).first()
    if not mat:
        raise HTTPException(status_code=404, detail="Material not found")

    # Free preview
    if mat.is_free:
        return {"allowed": True, "reason": "free_preview"}

    # Check enrollment
    ch = db.query(Chapter).filter(Chapter.id == mat.chapter_id).first()
    if not ch:
        raise HTTPException(status_code=404, detail="Chapter not found")

    enroll = db.query(Enrollment).filter(
        Enrollment.student_id == current_user.id,
        Enrollment.course_id == ch.course_id
    ).first()
    if not enroll:
        return {"allowed": False, "reason": "not_enrolled"}

    # Previous chapter quiz check
    chapters = sorted(ch.course.chapters, key=lambda c: c.order)
    idx = next((i for i, c in enumerate(chapters) if c.id == ch.id), 0)
    if idx > 0:
        prev_ch = chapters[idx - 1]
        cp = db.query(ChapterProgress).filter(
            ChapterProgress.user_id == current_user.id,
            ChapterProgress.chapter_id == prev_ch.id
        ).first()
        if not cp or not cp.quiz_passed:
            return {
                "allowed": False,
                "reason": "previous_chapter_not_completed",
                "blocked_by": prev_ch.title
            }

    # Sequential video lock
    mats = sorted(ch.materials, key=lambda m: m.order)
    vid_idx = next((i for i, m in enumerate(mats) if m.id == material_id), 0)
    if vid_idx > 0:
        prev_vid = mats[vid_idx - 1]
        vp = db.query(VideoProgress).filter(
            VideoProgress.user_id == current_user.id,
            VideoProgress.material_id == prev_vid.id
        ).first()
        if not vp or not vp.is_completed:
            return {
                "allowed": False,
                "reason": "complete_previous_video",
                "blocked_by": prev_vid.title
            }

    return {"allowed": True, "reason": "ok"}

# ── UPDATE VIDEO PROGRESS ────────────────────────────────────────────────
@router.post("/{material_id}/progress")
def update_progress(
    material_id: int,
    watched_secs: int = Query(0, ge=0),
    is_completed: bool = False,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    vp = db.query(VideoProgress).filter(
        VideoProgress.user_id == current_user.id,
        VideoProgress.material_id == material_id
    ).first()

    if not vp:
        vp = VideoProgress(
            user_id=current_user.id,
            material_id=material_id,
            watched_secs=watched_secs,
            is_completed=is_completed
        )
        db.add(vp)
    else:
        vp.watched_secs = max(vp.watched_secs, watched_secs)
        if is_completed:
            vp.is_completed = True

    db.commit()

    # Update chapter progress if all videos completed
    mat = db.query(Material).options(
        joinedload(Material.chapter).joinedload(Chapter.course).joinedload(Course.teacher)
    ).filter(Material.id == material_id).first()
    if mat and vp.is_completed:
        _update_chapter_progress(current_user.id, mat.chapter_id, db)

    _update_enrollment_progress(current_user.id, mat.chapter_id if mat else None, db)

    return {"message": "Progress updated"}

# ── HELPERS ─────────────────────────────────────────────────────────────
def _update_chapter_progress(user_id: int, chapter_id: int, db: Session):
    ch = db.query(Chapter).filter(Chapter.id == chapter_id).first()
    if not ch:
        return
    mats = ch.materials
    if not mats:
        return
    completed_ids = {
        vp.material_id for vp in db.query(VideoProgress).filter(
            VideoProgress.user_id == user_id,
            VideoProgress.material_id.in_([m.id for m in mats]),
            VideoProgress.is_completed == True
        ).all()
    }
    all_done = all(m.id in completed_ids for m in mats)

    cp = db.query(ChapterProgress).filter(
        ChapterProgress.user_id == user_id,
        ChapterProgress.chapter_id == chapter_id
    ).first()
    if not cp:
        cp = ChapterProgress(user_id=user_id, chapter_id=chapter_id)
        db.add(cp)
    cp.all_videos_done = all_done
    db.commit()

def _update_enrollment_progress(user_id: int, chapter_id: Optional[int], db: Session):
    if chapter_id is None:
        return
    ch = db.query(Chapter).filter(Chapter.id == chapter_id).first()
    if not ch:
        return
    course_id = ch.course_id
    enrollment = db.query(Enrollment).filter(
        Enrollment.student_id == user_id,
        Enrollment.course_id == course_id
    ).first()
    if not enrollment:
        return
    all_mats = db.query(Material).join(Chapter).filter(Chapter.course_id == course_id).all()
    if not all_mats:
        return
    completed_count = db.query(VideoProgress).filter(
        VideoProgress.user_id == user_id,
        VideoProgress.is_completed == True,
        VideoProgress.material_id.in_([m.id for m in all_mats])
    ).count()
    enrollment.progress = round((completed_count / len(all_mats)) * 100, 2)
    db.commit()

def _material_response(mat: Material):
    teacher_name = None
    teacher_id = None
    if mat.chapter and mat.chapter.course and mat.chapter.course.teacher:
        t = mat.chapter.course.teacher
        teacher_name = f"{t.firstname} {t.lastname}"
        teacher_id = t.id
    return {
        "id": mat.id,
        "title": mat.title,
        "material_type": mat.material_type,
        "url": mat.url,
        "duration": mat.duration,
        "order": mat.order,
        "is_free": mat.is_free,
        "chapter_id": mat.chapter_id,
        "teacher_name": teacher_name,
        "teacher_id": teacher_id,
    }

# ── GET single material (includes watched_secs for resume) ───────────────────
@router.get("/{material_id}")
def get_material(
    material_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    mat = db.query(Material).options(
        joinedload(Material.chapter).joinedload(Chapter.course).joinedload(Course.teacher)
    ).filter(Material.id == material_id).first()
    if not mat:
        raise HTTPException(status_code=404, detail="Material not found")
    vp = db.query(VideoProgress).filter(
        VideoProgress.user_id == current_user.id,
        VideoProgress.material_id == material_id
    ).first()
    return {
        **_material_response(mat),
        "watched_secs": vp.watched_secs if vp else 0,
        "is_completed": vp.is_completed if vp else False,
    }


# ── Upload video file ─────────────────────────────────────────────────────────
@router.post("/upload/")
async def upload_video_file(
    file: UploadFile = File(...),
    current_user: User = Depends(require_teacher)
):
    import shutil as _shutil, os as _os, uuid as _uuid
    _os.makedirs("uploads/videos", exist_ok=True)
    ext = file.filename.rsplit(".", 1)[-1] if "." in (file.filename or "") else "mp4"
    filename = f"{_uuid.uuid4()}.{ext}"
    path = f"uploads/videos/{filename}"
    with open(path, "wb") as f:
        _shutil.copyfileobj(file.file, f)
    return {"url": f"/videos/{filename}", "filename": filename}

# ── DELETE MATERIAL ──────────────────────────────────────────────────────────
@router.delete("/{material_id}")
def delete_material(
    material_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    mat = db.query(Material).filter(Material.id == material_id).first()
    if not mat:
        raise HTTPException(status_code=404, detail="Material not found")
    db.delete(mat)
    db.commit()
    return {"message": "Video deleted"}
