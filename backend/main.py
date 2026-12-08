import os
from dotenv import load_dotenv
from fastapi.staticfiles import StaticFiles


# Load .env FIRST so DATABASE_URL is set before engine is created
load_dotenv()

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from app.database import engine, Base
from app.routers import (auth, users, courses, subjects, chapters, videos, quiz, enrollment, subscription, faq, admin, teacher, certificates)

# Create uploads directories
for folder in ["uploads", "uploads/thumbnails", "uploads/avatars", "uploads/videos"]:
    os.makedirs(folder, exist_ok=True)

# Create all tables in MySQL automatically
Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="YK Academy API",
    version="1.0.0",
    description="Backend for YK Academy Flutter App"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")
app.mount("/videos", StaticFiles(directory="uploads/videos"), name="videos")

app.include_router(auth.router,         prefix="/api/auth",         tags=["Auth"])
app.include_router(users.router,        prefix="/api/users",        tags=["Users"])
app.include_router(courses.router,      prefix="/api/courses",      tags=["Courses"])
app.include_router(subjects.router,     prefix="/api/subjects",     tags=["Subjects"])
app.include_router(chapters.router,     prefix="/api/chapters",     tags=["Chapters"])
app.include_router(videos.router,       prefix="/api/videos",       tags=["Videos"])
app.include_router(quiz.router,         prefix="/api/quiz",         tags=["Quiz"])
app.include_router(enrollment.router,   prefix="/api/enrollment",   tags=["Enrollment"])
app.include_router(subscription.router, prefix="/api/subscription", tags=["Subscription"])
app.include_router(faq.router,          prefix="/api/faq",          tags=["FAQ"])
app.include_router(admin.router,        prefix="/api/admin",        tags=["Admin"])
app.include_router(teacher.router,      prefix="/api/teacher",      tags=["Teacher"])
app.include_router(certificates.router, prefix="/api/certificates", tags=["Certificates"])


@app.get("/")
def root():
    return {"message": "YK Academy API Running ✅", "docs": "/docs"}
