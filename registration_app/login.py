
from fastapi import APIRouter, HTTPException
from signup import users

router = APIRouter()

@router.post("/login")
def login(email: str, password: str):

    if email not in users:
        raise HTTPException(
            status_code=404,
            detail="User not registered"
        )

    if users[email]["password"] != password:
        raise HTTPException(
            status_code=401,
            detail="Invalid password"
        )

    return {
        "message": "Login successful",
        "name": users[email]["name"]
    }
