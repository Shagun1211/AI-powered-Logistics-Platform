import jwt
import os
import random
from datetime import datetime, timedelta
from dotenv import load_dotenv
from fastapi import Header, HTTPException

load_dotenv()

JWT_SECRET = os.getenv("JWT_SECRET", "dev_only_secret_change_me")
JWT_ALGORITHM = "HS256"
JWT_EXPIRE_HOURS = 24 * 7 

DEV_MODE = os.getenv("DEV_MODE", "true").lower() == "true"


def create_access_token(user_id: str, phone: str, role: str) -> str:
    payload = {
        "user_id": user_id,
        "phone": phone,
        "role": role,
        "exp": datetime.utcnow() + timedelta(hours=JWT_EXPIRE_HOURS),
        "iat": datetime.utcnow()
    }
    return jwt.encode(payload, JWT_SECRET, algorithm=JWT_ALGORITHM)


def decode_access_token(token: str) -> dict:
    try:
        return jwt.decode(token, JWT_SECRET, algorithms=[JWT_ALGORITHM])
    except jwt.ExpiredSignatureError:
        raise HTTPException(status_code=401, detail="Token expired, please login again")
    except jwt.InvalidTokenError:
        raise HTTPException(status_code=401, detail="Invalid authentication token")


async def get_current_user(authorization: str = Header(None)) -> dict:
    """
    FastAPI dependency. Use like:
        @router.get("/protected")
        async def route(current_user: dict = Depends(get_current_user)):
            ...
    Expects header: Authorization: Bearer <token>
    """
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(
            status_code=401,
            detail="Missing or invalid Authorization header. Expected: Bearer <token>"
        )
    token = authorization.split(" ", 1)[1]
    return decode_access_token(token)


def generate_otp() -> str:
    """4-digit OTP to match the Flutter otp_screen.dart (4 input boxes)."""
    return str(random.randint(1000, 9999))