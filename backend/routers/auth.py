from fastapi import APIRouter, HTTPException, Depends
from pydantic import BaseModel
from database import get_connection
from auth_utils import hash_password, verify_password, create_token, get_current_user_id

router = APIRouter()

class RegisterReq(BaseModel):
    name: str
    email: str
    password: str

class LoginReq(BaseModel):
    email: str
    password: str

@router.post("/register")
def register(req: RegisterReq):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT id FROM users WHERE email=?", (req.email,))
    if c.fetchone(): conn.close(); raise HTTPException(400, "Email already registered")
    c.execute("INSERT INTO users (name,email,password_hash) VALUES (?,?,?)",
              (req.name, req.email, hash_password(req.password)))
    conn.commit(); uid = c.lastrowid; conn.close()
    return {"access_token": create_token({"user_id": uid}), "token_type": "bearer",
            "user": {"id": uid, "name": req.name, "email": req.email}}

@router.post("/login")
def login(req: LoginReq):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM users WHERE email=?", (req.email,))
    user = c.fetchone(); conn.close()
    if not user or not verify_password(req.password, user["password_hash"]):
        raise HTTPException(401, "Invalid credentials")
    return {"access_token": create_token({"user_id": user["id"]}), "token_type": "bearer",
            "user": {"id": user["id"], "name": user["name"], "email": user["email"]}}

@router.get("/me")
def me(uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT id,name,email,created_at FROM users WHERE id=?", (uid,))
    u = c.fetchone(); conn.close()
    if not u: raise HTTPException(404, "Not found")
    return dict(u)
