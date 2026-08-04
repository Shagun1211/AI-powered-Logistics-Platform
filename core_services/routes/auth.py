from fastapi import APIRouter, HTTPException, Depends
from datetime import datetime, timedelta
import uuid

from database import users_collection, otps_collection
from models.user_model import RegisterModel, SendOtpModel, VerifyOtpModel
from utils.security import create_access_token, generate_otp, get_current_user, DEV_MODE

router = APIRouter()

OTP_EXPIRE_MINUTES = 5


@router.post("/register")
async def register(data: RegisterModel):
    """
    Create a user record if one doesn't exist for this phone number.
    Safe to call again for an existing phone - it just returns the existing user.
    """
    existing = users_collection.find_one({"phone": data.phone})
    if existing:
       
        users_collection.update_one(
            {"phone": data.phone},
            {"$set": {"role": data.role, "name": data.name}}
        )
        return {
            "success": True,
            "message": "User already registered",
            "user_id": existing["user_id"]
        }

    user_id = f"user_{uuid.uuid4().hex[:12]}"
    users_collection.insert_one({
        "user_id": user_id,
        "name": data.name,
        "phone": data.phone,
        "role": data.role,
        "rating": 5.0,
        "created_at": datetime.utcnow()
    })

    return {
        "success": True,
        "message": "User registered successfully",
        "user_id": user_id
    }


@router.post("/send-otp")
async def send_otp(data: SendOtpModel):
    """
    Generates and 'sends' an OTP. There's no SMS gateway wired up yet, so in
    DEV_MODE the OTP is returned directly in the response so the app can be
    tested end-to-end. This MUST be turned off (DEV_MODE=false in .env)
    before this is ever used with a real SMS provider - otherwise anyone
    can read OTPs straight from the API response.
    """
    otp = generate_otp()
    expires_at = datetime.utcnow() + timedelta(minutes=OTP_EXPIRE_MINUTES)

    otps_collection.update_one(
        {"phone": data.phone},
        {"$set": {
            "phone": data.phone,
            "otp": otp,
            "expires_at": expires_at,
            "verified": False
        }},
        upsert=True
    )

    

    response = {
        "success": True,
        "message": f"OTP sent to {data.phone}",
        "expires_in_minutes": OTP_EXPIRE_MINUTES
    }

    if DEV_MODE:
        response["dev_otp"] = otp 

    return response


@router.post("/verify-otp")
async def verify_otp(data: VerifyOtpModel):
    record = otps_collection.find_one({"phone": data.phone})

    if not record:
        raise HTTPException(status_code=400, detail="No OTP was requested for this number")

    if datetime.utcnow() > record["expires_at"]:
        raise HTTPException(status_code=400, detail="OTP has expired, please request a new one")

    if record["otp"] != data.otp:
        raise HTTPException(status_code=400, detail="Incorrect OTP")

    otps_collection.update_one({"phone": data.phone}, {"$set": {"verified": True}})

    user = users_collection.find_one({"phone": data.phone})
    if not user:
       
        user_id = f"user_{uuid.uuid4().hex[:12]}"
        users_collection.insert_one({
            "user_id": user_id,
            "name": "New User",
            "phone": data.phone,
            "role": "driver",
            "rating": 5.0,
            "created_at": datetime.utcnow()
        })
        user = users_collection.find_one({"phone": data.phone})

    token = create_access_token(
        user_id=user["user_id"],
        phone=user["phone"],
        role=user["role"]
    )

    return {
        "success": True,
        "message": "OTP verified successfully",
        "access_token": token,
        "token_type": "bearer",
        "user": {
            "user_id": user["user_id"],
            "name": user["name"],
            "phone": user["phone"],
            "role": user["role"],
            "rating": user.get("rating", 5.0)
        }
    }


@router.get("/me")
async def get_me(current_user: dict = Depends(get_current_user)):
    user = users_collection.find_one({"user_id": current_user["user_id"]}, {"_id": 0})
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return {"success": True, "user": user}