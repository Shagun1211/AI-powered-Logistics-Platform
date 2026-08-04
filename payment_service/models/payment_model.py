from pydantic import BaseModel
from typing import Optional
from datetime import datetime

class CreateOrderModel(BaseModel):
    user_id: str
    booking_id: str
    amount: float 
    currency: str = "INR"

class VerifyPaymentModel(BaseModel):
    razorpay_order_id: str
    razorpay_payment_id: str
    razorpay_signature: str
    booking_id: str
    user_id: str
    driver_id: str
    amount: float

class DriverEarningModel(BaseModel):
    driver_id: str
    booking_id: str
    total_amount: float
    platform_fee: float
    driver_earning: float
    status: str = "pending"  

class InvoiceModel(BaseModel):
    user_id: str
    booking_id: str
    driver_id: str
    amount: float
    payment_id: str
    status: str = "paid"