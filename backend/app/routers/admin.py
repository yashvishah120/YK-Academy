from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload
from sqlalchemy import func
from pydantic import BaseModel, EmailStr
from app.database import get_db
from app.models.models import User, Standard, Subscription, Enrollment, Course, Subject, QuizResult, VideoProgress, Material, Chapter
from app.auth import require_admin, get_current_user, hash_password
from typing import Optional

router = APIRouter()

# ── Schemas ──────────────────────────────────────────────────────────────────

class StandardSchema(BaseModel):
    name  : str
    number: int
    board : str

class SubjectSchema(BaseModel):
    name       : str
    standard_id: int
    icon       : Optional[str] = None
    color      : Optional[str] = None

class CreateUserSchema(BaseModel):
    firstname               : str
    lastname                : str
    email                   : str
    password                : str
    role                    : str
    phone                   : Optional[str] = ""
    standard                : Optional[int] = None
    board                   : Optional[str] = None
    salary                  : Optional[float] = None
    parent_id               : Optional[int] = None
    subject_specialization  : Optional[str] = None

class UpdateUserSchema(BaseModel):
    firstname               : Optional[str] = None
    lastname                : Optional[str] = None
    email                   : Optional[str] = None
    phone                   : Optional[str] = None
    role                    : Optional[str] = None
    standard                : Optional[int] = None
    board                   : Optional[str] = None
    salary                  : Optional[float] = None
    parent_id               : Optional[int] = None
    subject_specialization  : Optional[str] = None
    password                : Optional[str] = None

# ── Helper ───────────────────────────────────────────────────────────────────

def _user_dict(u: User) -> dict:
    return {
        "id": u.id, "firstname": u.firstname, "lastname": u.lastname,
        "email": u.email, "role": u.role, "phone": getattr(u, "phone", None),
        "is_active": u.is_active, "board": u.board, "standard": u.standard,
        "salary": getattr(u, "salary", None),
        "parent_id": getattr(u, "parent_id", None),
        "subject_specialization": getattr(u, "subject_specialization", None),
        "created_at": str(u.created_at) if u.created_at else None,
    }

# ── Dashboard ────────────────────────────────────────────────────────────────

@router.get("/dashboard")
def dashboard(db: Session = Depends(get_db), admin=Depends(require_admin)):
    teachers = db.query(User).filter(User.role == "teacher").all()
    total_salary = sum((t.salary or 0) for t in teachers)
    return {
        "total_students"      : db.query(User).filter(User.role == "student").count(),
        "total_teachers"      : db.query(User).filter(User.role == "teacher").count(),
        "total_parents"       : db.query(User).filter(User.role == "parent").count(),
        "total_courses"       : db.query(Course).count(),
        "total_enrollments"   : db.query(Enrollment).count(),
        "active_subscriptions": db.query(Subscription).filter(Subscription.status == "active").count(),
        "total_salary_expense": total_salary,
    }

# ── Standards ────────────────────────────────────────────────────────────────

@router.get("/standards")
def get_standards(board: Optional[str] = None, db: Session = Depends(get_db), admin=Depends(require_admin)):
    q = db.query(Standard)
    if board: q = q.filter(Standard.board == board)
    stds = q.order_by(Standard.board, Standard.number).all()
    return [{"id": s.id, "name": s.name, "number": s.number, "board": s.board} for s in stds]

@router.post("/standards", status_code=201)
def create_standard(data: StandardSchema, db: Session = Depends(get_db), admin=Depends(require_admin)):
    std = Standard(**data.dict())
    db.add(std); db.commit(); db.refresh(std)
    return {"id": std.id, "name": std.name, "number": std.number, "board": std.board}

# ── Subjects ─────────────────────────────────────────────────────────────────

@router.get("/subjects")
def get_subjects(standard_id: Optional[int] = None, db: Session = Depends(get_db), admin=Depends(require_admin)):
    q = db.query(Subject)
    if standard_id: q = q.filter(Subject.standard_id == standard_id)
    return [{"id": s.id, "name": s.name, "icon": s.icon, "color": s.color, "standard_id": s.standard_id} for s in q.all()]

@router.post("/subjects", status_code=201)
def create_subject(data: SubjectSchema, db: Session = Depends(get_db), admin=Depends(require_admin)):
    s = Subject(**data.dict())
    db.add(s); db.commit(); db.refresh(s)
    return {"id": s.id, "name": s.name, "icon": s.icon, "color": s.color}

# ── Users CRUD ───────────────────────────────────────────────────────────────

@router.get("/users")
def get_users(role: Optional[str] = None, db: Session = Depends(get_db), admin=Depends(require_admin)):
    q = db.query(User)
    if role: q = q.filter(User.role == role)
    return [_user_dict(u) for u in q.order_by(User.created_at.desc()).all()]

@router.post("/users", status_code=201)
def create_user(data: CreateUserSchema, db: Session = Depends(get_db), admin=Depends(require_admin)):
    if db.query(User).filter(User.email == data.email).first():
        raise HTTPException(400, "Email already exists")
    user = User(
        firstname=data.firstname, lastname=data.lastname, email=data.email,
        password=hash_password(data.password), role=data.role,
        phone=data.phone or "", standard=data.standard, board=data.board,
    )
    if data.salary is not None:
        user.salary = data.salary
    if data.parent_id is not None:
        user.parent_id = data.parent_id
    if data.subject_specialization:
        user.subject_specialization = data.subject_specialization
    db.add(user); db.commit(); db.refresh(user)
    return _user_dict(user)

@router.put("/users/{user_id}")
def update_user(user_id: int, data: UpdateUserSchema, db: Session = Depends(get_db), admin=Depends(require_admin)):
    user = db.query(User).filter(User.id == user_id).first()
    if not user: raise HTTPException(404, "User not found")
    if data.firstname is not None: user.firstname = data.firstname
    if data.lastname  is not None: user.lastname  = data.lastname
    if data.email     is not None:
        existing = db.query(User).filter(User.email == data.email, User.id != user_id).first()
        if existing: raise HTTPException(400, "Email already used by another account")
        user.email = data.email
    if data.phone     is not None: user.phone    = data.phone
    if data.role      is not None: user.role     = data.role
    if data.standard  is not None: user.standard = data.standard
    if data.board     is not None: user.board    = data.board
    if data.salary    is not None: user.salary   = data.salary
    if data.parent_id is not None: user.parent_id = data.parent_id
    if data.subject_specialization is not None:
        user.subject_specialization = data.subject_specialization
    if data.password:
        user.password = hash_password(data.password)
    db.commit(); db.refresh(user)
    return _user_dict(user)

@router.delete("/users/{user_id}", status_code=204)
def delete_user(user_id: int, db: Session = Depends(get_db), admin=Depends(require_admin)):
    user = db.query(User).filter(User.id == user_id).first()
    if not user: raise HTTPException(404, "User not found")
    if user.role == "admin":
        admin_count = db.query(User).filter(User.role == "admin").count()
        if admin_count <= 1: raise HTTPException(400, "Cannot delete the only admin")
    db.delete(user); db.commit()

@router.put("/users/{user_id}/toggle-active")
def toggle_user(user_id: int, db: Session = Depends(get_db), admin=Depends(require_admin)):
    user = db.query(User).filter(User.id == user_id).first()
    if not user: raise HTTPException(404, "Not found")
    user.is_active = not user.is_active; db.commit()
    return {"id": user.id, "is_active": user.is_active}

@router.put("/users/{user_id}/salary")
def update_teacher_salary(user_id: int, data: dict, db: Session = Depends(get_db), admin=Depends(require_admin)):
    user = db.query(User).filter(User.id == user_id, User.role == "teacher").first()
    if not user: raise HTTPException(404, "Teacher not found")
    user.salary = data.get("salary", 0)
    db.commit()
    return {"id": user.id, "salary": user.salary}

# Legacy route kept for backward compat
@router.post("/create-user", status_code=201)
def create_user_legacy(data: CreateUserSchema, db: Session = Depends(get_db), admin=Depends(require_admin)):
    return create_user(data, db, admin)

# ── Subscriptions ─────────────────────────────────────────────────────────────

@router.get("/subscriptions")
def all_subscriptions(db: Session = Depends(get_db), admin=Depends(require_admin)):
    subs = db.query(Subscription).options(joinedload(Subscription.standard)).all()
    return [{
        "id": s.id, "user_id": s.user_id, "type": s.type, "status": s.status,
        "price": s.price, "start_date": str(s.start_date), "end_date": str(s.end_date),
        "board": s.board, "standard_id": s.standard_id,
        "standard_name": s.standard.name if s.standard else None,
    } for s in subs]

# ── Reports ───────────────────────────────────────────────────────────────────

@router.get("/reports/teachers")
def teacher_report(db: Session = Depends(get_db), admin=Depends(require_admin)):
    teachers = db.query(User).filter(User.role == "teacher").all()
    result = []
    for t in teachers:
        courses = db.query(Course).filter(Course.teacher_id == t.id).all()
        course_ids = [c.id for c in courses]
        total_enrolled = db.query(Enrollment).filter(Enrollment.course_id.in_(course_ids)).count() if course_ids else 0
        published = sum(1 for c in courses if c.is_published)
        result.append({
            "id": t.id, "name": f"{t.firstname} {t.lastname}",
            "email": t.email, "is_active": t.is_active,
            "salary": getattr(t, "salary", 0) or 0,
            "subject_specialization": getattr(t, "subject_specialization", None),
            "total_courses": len(courses), "published_courses": published,
            "total_enrolled_students": total_enrolled,
            "created_at": str(t.created_at),
        })
    return result

@router.get("/reports/salary")
def salary_report(db: Session = Depends(get_db), admin=Depends(require_admin)):
    teachers = db.query(User).filter(User.role == "teacher").all()
    data = []; total = 0.0
    for t in teachers:
        sal = getattr(t, "salary", 0) or 0
        total += sal
        data.append({
            "id": t.id, "name": f"{t.firstname} {t.lastname}",
            "email": t.email, "salary": sal,
            "subject_specialization": getattr(t, "subject_specialization", None),
            "monthly_estimate": sal * 26,
            "is_active": t.is_active,
        })
    return {"teachers": data, "total_salary": total, "teacher_count": len(data)}

@router.get("/reports/students")
def student_report(db: Session = Depends(get_db), admin=Depends(require_admin)):
    students = db.query(User).filter(User.role == "student").all()
    result = []
    for s in students:
        enrollments  = db.query(Enrollment).filter(Enrollment.student_id == s.id).all()
        quiz_results = db.query(QuizResult).filter(QuizResult.user_id == s.id).all()
        avg_progress = sum(e.progress for e in enrollments) / len(enrollments) if enrollments else 0
        quizzes_passed = sum(1 for q in quiz_results if q.passed)
        result.append({
            "id": s.id, "name": f"{s.firstname} {s.lastname}",
            "email": s.email, "board": s.board, "standard": s.standard,
            "parent_id": getattr(s, "parent_id", None),
            "total_courses": len(enrollments), "avg_progress": round(avg_progress, 1),
            "total_quizzes": len(quiz_results), "quizzes_passed": quizzes_passed,
        })
    return result

@router.get("/courses")
def get_all_courses(db: Session = Depends(get_db), admin=Depends(require_admin)):
    courses = db.query(Course).all()
    return [{
        "id": c.id, "title": c.title, "description": c.description,
        "thumbnail": c.thumbnail, "standard_id": c.standard_id,
        "subject_id": c.subject_id, "teacher_id": c.teacher_id,
        "is_published": c.is_published, "total_videos": c.total_videos,
        "total_rating": c.total_rating, "chapters": [],
    } for c in courses]

@router.post("/seed")
def seed(db: Session = Depends(get_db)):
    if db.query(User).filter(User.email == "admin@ykacademy.com").first():
        return {"message": "Already seeded"}
    admin = User(
        firstname="YK", lastname="Admin", email="admin@ykacademy.com",
        password=hash_password("admin@123"), role="admin", phone="0000000000"
    )
    db.add(admin)
    SUBJECTS = [
        ("Mathematics",    "📐", "#FF6B35"),
        ("Science",        "🔬", "#22C55E"),
        ("English",        "📖", "#3B82F6"),
        ("Social Science", "🌍", "#F59E0B"),
        ("Hindi",          "🅗",  "#8B5CF6"),
        ("Computer",       "💻", "#06B6D4"),
        ("Sanskrit",       "📜", "#EC4899"),
    ]
    for board in ["GSEB", "CBSE", "ICSE"]:
        for num in range(5, 13):
            std = Standard(name=f"Class {num}", number=num, board=board)
            db.add(std); db.flush()
            for sname, icon, color in SUBJECTS:
                db.add(Subject(name=sname, icon=icon, color=color, standard_id=std.id))
    db.commit()
    return {"message": "Seeded ✅", "email": "admin@ykacademy.com", "password": "admin@123"}