from sqlalchemy import Column, Integer, String, Boolean, Float, DateTime, ForeignKey, Text, Enum
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from app.database import Base
import enum

# ===============================
# ENUMS
# ===============================

class UserRole(str, enum.Enum):
    student = "student"
    parent  = "parent"
    teacher = "teacher"
    admin   = "admin"

class Board(str, enum.Enum):
    gseb = "GSEB"
    cbse = "CBSE"
    icse = "ICSE"

class Language(str, enum.Enum):
    english  = "English"
    hindi    = "Hindi"
    gujarati = "Gujarati"

class SubscriptionType(str, enum.Enum):
    monthly = "monthly"
    yearly  = "yearly"

class SubscriptionStatus(str, enum.Enum):
    active  = "active"
    expired = "expired"
    pending = "pending"

class MaterialType(str, enum.Enum):
    video = "video"
    slide = "slide"

# ===============================
# MODELS
# ===============================

class User(Base):
    __tablename__ = "users"
    id           = Column(Integer, primary_key=True, index=True)
    firstname    = Column(String(100), nullable=False)
    lastname     = Column(String(100), nullable=False)
    email        = Column(String(200), unique=True, index=True, nullable=False)
    phone        = Column(String(15), nullable=True)
    password     = Column(String(255), nullable=False)
    role         = Column(Enum(UserRole), default=UserRole.student)
    avatar       = Column(String(300), nullable=True)
    standard     = Column(Integer, ForeignKey("standards.id"), nullable=True)
    board        = Column(Enum(Board), nullable=True)
    language     = Column(Enum(Language), default=Language.english)
    is_active    = Column(Boolean, default=True)
    created_at   = Column(DateTime(timezone=True), server_default=func.now())
    parent_id    = Column(Integer, ForeignKey("users.id"), nullable=True)
    salary                  = Column(Float, nullable=True, default=0.0)
    subject_specialization  = Column(String(100), nullable=True)
    children     = relationship("User", backref="parent", remote_side="[User.id]")

    enrollments      = relationship("Enrollment",    back_populates="student")
    subscriptions    = relationship("Subscription",  back_populates="user")
    progress         = relationship("VideoProgress", back_populates="user")
    quiz_results     = relationship("QuizResult",    back_populates="user")
    chapter_progress = relationship("ChapterProgress", back_populates="user")

class Standard(Base):
    __tablename__ = "standards"
    id       = Column(Integer, primary_key=True)
    name     = Column(String(20), nullable=False)
    number   = Column(Integer, nullable=False)
    board    = Column(Enum(Board), nullable=False)
    subjects = relationship("Subject", back_populates="standard")
    courses  = relationship("Course", back_populates="standard")
    subscriptions = relationship("Subscription", back_populates="standard")

class Subject(Base):
    __tablename__ = "subjects"
    id          = Column(Integer, primary_key=True)
    name        = Column(String(100), nullable=False)
    icon        = Column(String(300), nullable=True)
    color       = Column(String(20), nullable=True)
    standard_id = Column(Integer, ForeignKey("standards.id"))
    standard    = relationship("Standard", back_populates="subjects")
    courses     = relationship("Course", back_populates="subject")

class Course(Base):
    __tablename__ = "courses"
    id           = Column(Integer, primary_key=True)
    title        = Column(String(200), nullable=False)
    description  = Column(Text, nullable=True)
    thumbnail    = Column(String(300), nullable=True)
    standard_id  = Column(Integer, ForeignKey("standards.id"), nullable=True)
    subject_id   = Column(Integer, ForeignKey("subjects.id"), nullable=True)
    teacher_id   = Column(Integer, ForeignKey("users.id"), nullable=True)
    is_published = Column(Boolean, default=False)
    total_videos = Column(Integer, default=0)
    total_rating = Column(Float, default=0.0)
    created_at   = Column(DateTime(timezone=True), server_default=func.now())

    standard    = relationship("Standard", back_populates="courses")
    subject     = relationship("Subject", back_populates="courses")
    teacher     = relationship("User", foreign_keys=[teacher_id])
    chapters    = relationship("Chapter", back_populates="course", order_by="Chapter.order")
    enrollments = relationship("Enrollment", back_populates="course")

class Chapter(Base):
    __tablename__ = "chapters"
    id        = Column(Integer, primary_key=True)
    title     = Column(String(200), nullable=False)
    order     = Column(Integer, default=0)
    course_id = Column(Integer, ForeignKey("courses.id"))
    quiz_id   = Column(Integer, ForeignKey("quizzes.id"), nullable=True)

    course            = relationship("Course", back_populates="chapters")
    materials         = relationship("Material", back_populates="chapter", order_by="Material.order")
    quiz              = relationship("Quiz")
    chapter_progress  = relationship("ChapterProgress", back_populates="chapter")

class Material(Base):
    __tablename__ = "materials"
    id            = Column(Integer, primary_key=True)
    title         = Column(String(200), nullable=False)
    material_type = Column(Enum(MaterialType), default=MaterialType.video)
    url           = Column(String(500), nullable=True)
    duration      = Column(Integer, default=0)
    order         = Column(Integer, default=0)
    is_free       = Column(Boolean, default=False)
    chapter_id    = Column(Integer, ForeignKey("chapters.id"))

    chapter  = relationship("Chapter", back_populates="materials")
    progress = relationship("VideoProgress", back_populates="material")

class Quiz(Base):
    __tablename__ = "quizzes"
    id           = Column(Integer, primary_key=True)
    title        = Column(String(200), nullable=False)
    pass_percent = Column(Integer, default=50)

    questions    = relationship("Question", back_populates="quiz")
    results      = relationship("QuizResult", back_populates="quiz")

class Question(Base):
    __tablename__ = "questions"
    id          = Column(Integer, primary_key=True)
    text        = Column(Text, nullable=False)
    option_a    = Column(String(300), nullable=False)
    option_b    = Column(String(300), nullable=False)
    option_c    = Column(String(300), nullable=True)
    option_d    = Column(String(300), nullable=True)
    answer      = Column(String(1), nullable=False)
    explanation = Column(Text, nullable=True)
    quiz_id     = Column(Integer, ForeignKey("quizzes.id"))

    quiz = relationship("Quiz", back_populates="questions")

class QuizResult(Base):
    __tablename__ = "quiz_results"
    id         = Column(Integer, primary_key=True)
    score      = Column(Integer, default=0)
    total      = Column(Integer, default=0)
    passed     = Column(Boolean, default=False)
    user_id    = Column(Integer, ForeignKey("users.id"))
    quiz_id    = Column(Integer, ForeignKey("quizzes.id"))
    chapter_id = Column(Integer, ForeignKey("chapters.id"), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    user = relationship("User", back_populates="quiz_results")
    quiz = relationship("Quiz", back_populates="results")

class VideoProgress(Base):
    __tablename__ = "video_progress"
    id           = Column(Integer, primary_key=True)
    is_completed = Column(Boolean, default=False)
    watched_secs = Column(Integer, default=0)
    user_id      = Column(Integer, ForeignKey("users.id"))
    material_id  = Column(Integer, ForeignKey("materials.id"))
    updated_at   = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())

    user     = relationship("User", back_populates="progress")
    material = relationship("Material", back_populates="progress")

class ChapterProgress(Base):
    __tablename__ = "chapter_progress"
    id              = Column(Integer, primary_key=True)
    user_id         = Column(Integer, ForeignKey("users.id"))
    chapter_id      = Column(Integer, ForeignKey("chapters.id"))
    all_videos_done = Column(Boolean, default=False)
    quiz_passed     = Column(Boolean, default=False)
    completed_at    = Column(DateTime(timezone=True), nullable=True)

    user    = relationship("User", back_populates="chapter_progress")
    chapter = relationship("Chapter", back_populates="chapter_progress")

class Enrollment(Base):
    __tablename__ = "enrollments"
    id          = Column(Integer, primary_key=True)
    progress    = Column(Float, default=0.0)
    rating      = Column(Float, nullable=True)
    review      = Column(Text, nullable=True)
    enrolled_at = Column(DateTime(timezone=True), server_default=func.now())
    student_id  = Column(Integer, ForeignKey("users.id"))
    course_id   = Column(Integer, ForeignKey("courses.id"))

    student = relationship("User", back_populates="enrollments")
    course  = relationship("Course", back_populates="enrollments")

class Subscription(Base):
    __tablename__ = "subscriptions"
    id          = Column(Integer, primary_key=True)
    type        = Column(Enum(SubscriptionType), nullable=False)
    status      = Column(Enum(SubscriptionStatus), default=SubscriptionStatus.pending)
    price       = Column(Float, nullable=False)
    start_date  = Column(DateTime(timezone=True), nullable=True)
    end_date    = Column(DateTime(timezone=True), nullable=True)
    user_id     = Column(Integer, ForeignKey("users.id"), nullable=False)
    standard_id = Column(Integer, ForeignKey("standards.id"), nullable=True)
    board       = Column(Enum(Board), nullable=False)
    created_at  = Column(DateTime(timezone=True), server_default=func.now())

    user     = relationship("User", back_populates="subscriptions")
    standard = relationship("Standard", back_populates="subscriptions")

class FAQ(Base):
    __tablename__ = "faqs"
    id       = Column(Integer, primary_key=True)
    question = Column(Text, nullable=False)
    answer   = Column(Text, nullable=False)
    order    = Column(Integer, default=0)

class Certificate(Base):
    __tablename__ = "certificates"
    id              = Column(Integer, primary_key=True)
    certificate_url = Column(String(300), nullable=True)
    issued_at       = Column(DateTime(timezone=True), server_default=func.now())
    student_id      = Column(Integer, ForeignKey("users.id"))
    course_id       = Column(Integer, ForeignKey("courses.id"))

    student = relationship("User")
    course  = relationship("Course")