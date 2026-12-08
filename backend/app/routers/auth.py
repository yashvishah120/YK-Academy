from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from pydantic import BaseModel, EmailStr
from typing import Optional
from app.database import get_db
from app.models.models import User, UserRole
from app.auth import hash_password, verify_password, create_access_token, get_current_user
import random

router = APIRouter()
otp_store = {}

class RegisterSchema(BaseModel):
    firstname : str
    lastname  : str
    email     : EmailStr
    phone     : str = ""
    password  : str
    role      : str = "student"
    standard  : Optional[int] = None
    board     : Optional[str] = None
    language  : str = "English"
    parent_id               : Optional[int]   = None   # student links to parent account
    salary                  : Optional[float] = None   # teacher daily salary
    subject_specialization  : Optional[str]   = None   # teacher subject

class LoginSchema(BaseModel):
    email    : EmailStr
    password : str

class ChangePasswordSchema(BaseModel):
    current_password : str
    new_password     : str

class ForgotPasswordSchema(BaseModel):
    email: EmailStr
    new_password: str
    confirm_password: str
    
class ResetPasswordSchema(BaseModel):
    email: EmailStr
    new_password: str
    confirm_password: str

@router.post("/register", status_code=201)
def register(data: RegisterSchema, db: Session = Depends(get_db)):
    if db.query(User).filter(User.email == data.email).first():
        raise HTTPException(400, "Email already registered")
    user = User(
        firstname=data.firstname, lastname=data.lastname, email=data.email,
        phone=data.phone, password=hash_password(data.password),
        role=data.role, standard=data.standard, board=data.board,
        language=data.language, parent_id=data.parent_id,
    )
    if data.salary is not None:
        user.salary = data.salary
    if data.subject_specialization:
        user.subject_specialization = data.subject_specialization
    db.add(user); db.commit(); db.refresh(user)
    token = create_access_token({"sub": str(user.id), "role": user.role})
    return {"token": token, "user": _u(user)}

@router.post("/login")
def login(data: LoginSchema, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == data.email).first()
    if not user or not verify_password(data.password, user.password):
        raise HTTPException(401, "Invalid email or password")
    if not user.is_active:
        raise HTTPException(403, "Account disabled")
    token = create_access_token({"sub": str(user.id), "role": user.role})
    return {"token": token, "user": _u(user)}

@router.post("/forgot-password")
def forgot_password(data: ForgotPasswordSchema, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == data.email).first()

    if not user:
        raise HTTPException(status_code=404, detail="Email not registered")

    # ✅ check password match
    if data.new_password != data.confirm_password:
        raise HTTPException(status_code=400, detail="Passwords do not match")

    # ✅ update password
    user.password = hash_password(data.new_password)
    db.commit()

    return {"message": "Password updated successfully"} 
    
@router.post("/reset-password")
def reset_password(data: ResetPasswordSchema, db: Session = Depends(get_db)): 
    stored_otp = otp_store.get(data.email) 
    if not stored_otp or stored_otp != data.otp: 
        raise HTTPException(400, "Invalid OTP") 
    user = db.query(User).filter(User.email == data.email).first() 
    
    if not user: 
        raise HTTPException(404, "User not found") 
    user.password = hash_password(data.new_password) 
    db.commit() 
    otp_store.pop(data.email) 
    return {"success": True, "message": "Password updated successfully"}

@router.get("/me")
def get_me(current_user: User = Depends(get_current_user)):
    return _u(current_user)

@router.put("/change-password")
def change_password(data: ChangePasswordSchema, current_user: User = Depends(get_current_user),
                    db: Session = Depends(get_db)):
    if not verify_password(data.current_password, current_user.password):
        raise HTTPException(400, "Current password is wrong")
    current_user.password = hash_password(data.new_password)
    db.commit()
    return {"message": "Password changed"}

def _u(user: User):
    return {"id": user.id, "firstname": user.firstname, "lastname": user.lastname,
            "email": user.email, "phone": user.phone, "role": user.role,
            "avatar": user.avatar, "standard": user.standard, "board": user.board,
            "language": user.language, "is_active": user.is_active, "parent_id": user.parent_id,
            "salary": getattr(user, "salary", None),
            "subject_specialization": getattr(user, "subject_specialization", None),
            "created_at": str(user.created_at)}