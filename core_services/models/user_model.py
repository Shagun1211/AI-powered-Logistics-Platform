from pydantic import BaseModel, Field
from typing import Optional


class RegisterModel(BaseModel):
    name: str
    phone: str = Field(..., min_length=10, max_length=15)
    role: str = "driver"  


class SendOtpModel(BaseModel):
    phone: str = Field(..., min_length=10, max_length=15)


class VerifyOtpModel(BaseModel):
    phone: str
    otp: str = Field(..., min_length=4, max_length=4)