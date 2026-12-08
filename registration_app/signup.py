
from fastapi import FastAPI, HTTPException

app = FastAPI()

# Temporary user storage
users = {
    "bhk@gmail.com": {
        "password": "bhk123"
    }
}

# Registration API
@app.get("/registration")       # Define a GET endpoint to check if the registration API is working
def registration():
    return {"status": "Registration API working"}


# Signup API
@app.post("/signup")            # Define a POST endpoint for user signup
def sign_up(email: str, password: str):

    if email in users:
        raise HTTPException(
            status_code=400,
            detail="Email already registered"
        )

    users[email] = {"password": password}

    return {"status": "Signup successful"}


# Signin API

from fastapi import APIRouter, HTTPException

router = APIRouter()

# Temporary storage
users = {}

@router.post("/signup")
def signup(name: str, email: str, password: str):

    if email in users:
        raise HTTPException(
            status_code=400,
            detail="User already registered"
        )

    users[email] = {
        "name": name,
        "password": password
    }

    return {
        "message": "Registration successful",
        "name": name,
        "email": email
    }
