
from fastapi import FastAPI
from signup import router as signup_router, users
from login import router as login_router

app = FastAPI()

app.include_router(signup_router)       # because we have defined signup_router in signup.py and we are importing it here
app.include_router(login_router)


@app.get("/")                           # Define a GET endpoint for the home page
def home():
    return {"message": "Welcome to Registration App"}


@app.get("/users")                      # Define a GET endpoint to retrieve all registered users
def get_all_users():

    registered_users = []

    for email, details in users.items():
        registered_users.append({
            "name": details["name"],
            "email": email
        })

    return {
        "total_users": len(registered_users),           # Return the total number of registered users
        "users": registered_users
    }
