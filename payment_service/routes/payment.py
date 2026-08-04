from fastapi.responses import FileResponse
from utils.pdf_generator import generate_invoice_pdf

from fastapi import APIRouter, HTTPException
from datetime import datetime
import razorpay
import hmac
import hashlib
import os
from dotenv import load_dotenv
from database import (
    payments_collection,
    transactions_collection,
    driver_earnings_collection,
    invoices_collection
)
from models.payment_model import (
    CreateOrderModel,
    VerifyPaymentModel,
    DriverEarningModel,
    InvoiceModel
)

load_dotenv()

router = APIRouter()

razorpay_client = razorpay.Client(
    auth=(
        os.getenv("RAZORPAY_KEY_ID"),
        os.getenv("RAZORPAY_KEY_SECRET")
    )
)

@router.post("/create-order")
async def create_order(data: CreateOrderModel):
    try:
        
        amount_in_paise = int(data.amount * 100)

        
        order = razorpay_client.order.create({
            "amount": amount_in_paise,
            "currency": data.currency,
            "receipt": data.booking_id,
            "payment_capture": 1
        })

       
        payments_collection.insert_one({
            "user_id": data.user_id,
            "booking_id": data.booking_id,
            "razorpay_order_id": order["id"],
            "amount": data.amount,
            "currency": data.currency,
            "status": "created",
            "created_at": datetime.utcnow()
        })

        return {
            "success": True,
            "order_id": order["id"],
            "amount": data.amount,
            "currency": data.currency,
            "message": "Order created successfully"
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/verify-payment")
async def verify_payment(data: VerifyPaymentModel):
    try:

        
        TESTING = os.getenv("PAYMENT_TESTING", "false").lower() == "true"

        if not TESTING:
            generated_signature = hmac.new(
                os.getenv("RAZORPAY_KEY_SECRET").encode(),
                f"{data.razorpay_order_id}|{data.razorpay_payment_id}".encode(),
                hashlib.sha256
            ).hexdigest()

            if generated_signature != data.razorpay_signature:
                raise HTTPException(status_code=400, detail="Invalid payment signature")

        payments_collection.update_one(
            {"razorpay_order_id": data.razorpay_order_id},
            {"$set": {
                "status": "paid",
                "payment_id": data.razorpay_payment_id,
                "paid_at": datetime.utcnow()
            }}
        )

        transactions_collection.insert_one({
            "user_id": data.user_id,
            "booking_id": data.booking_id,
            "payment_id": data.razorpay_payment_id,
            "amount": data.amount,
            "type": "debit",
            "status": "success",
            "created_at": datetime.utcnow()
        })

        platform_fee = round(data.amount * 0.15, 2)
        driver_earning = round(data.amount - platform_fee, 2)

        driver_earnings_collection.insert_one({
            "driver_id": data.driver_id,
            "booking_id": data.booking_id,
            "total_amount": data.amount,
            "platform_fee": platform_fee,
            "driver_earning": driver_earning,
            "status": "pending",
            "created_at": datetime.utcnow()
        })

        invoices_collection.insert_one({
            "user_id": data.user_id,
            "booking_id": data.booking_id,
            "driver_id": data.driver_id,
            "payment_id": data.razorpay_payment_id,
            "amount": data.amount,
            "status": "paid",
            "created_at": datetime.utcnow()
        })

        return {
            "success": True,
            "message": "Payment verified successfully",
            "payment_id": data.razorpay_payment_id,
            "driver_earning": driver_earning,
            "platform_fee": platform_fee
        }

    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/transactions/{user_id}")
async def get_transactions(user_id: str):
    try:
        transactions = list(transactions_collection.find(
            {"user_id": user_id},
            {"_id": 0}
        ).sort("created_at", -1))

        return {
            "success": True,
            "transactions": transactions
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/driver-earnings/{driver_id}")
async def get_driver_earnings(driver_id: str):
    try:
        earnings = list(driver_earnings_collection.find(
            {"driver_id": driver_id},
            {"_id": 0}
        ).sort("created_at", -1))

        total = sum(e["driver_earning"] for e in earnings)
        pending = sum(e["driver_earning"] for e in earnings if e["status"] == "pending")

        return {
            "success": True,
            "total_earned": round(total, 2),
            "pending_payout": round(pending, 2),
            "earnings": earnings
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/invoice/{booking_id}")
async def get_invoice(booking_id: str):
    try:
        invoice = invoices_collection.find_one(
            {"booking_id": booking_id},
            {"_id": 0}
        )

        if not invoice:
            raise HTTPException(status_code=404, detail="Invoice not found")

        return {
            "success": True,
            "invoice": invoice
        }

    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
    
@router.get("/invoice/download/{booking_id}")
async def download_invoice(booking_id: str):
    try:
        invoice = invoices_collection.find_one(
            {"booking_id": booking_id},
            {"_id": 0}
        )

        if not invoice:
            raise HTTPException(status_code=404, detail="Invoice not found")

        pdf_path = generate_invoice_pdf(invoice)

        return FileResponse(
            path=pdf_path,
            media_type="application/pdf",
            filename=f"invoice_{booking_id}.pdf"
        )

    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))