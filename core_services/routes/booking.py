from models.booking_model import CreateBookingModel, AssignDriverModel, UpdateStatusModel, BookingStatus, RateBookingModel
from fastapi import APIRouter, HTTPException, Depends, Query
from datetime import datetime
from typing import Optional
import uuid

from database import bookings_collection, users_collection
from models.booking_model import CreateBookingModel, AssignDriverModel, UpdateStatusModel, BookingStatus
from utils.security import get_current_user

router = APIRouter()


@router.post("")
async def create_booking(data: CreateBookingModel, current_user: dict = Depends(get_current_user)):
   
    booking_id = f"booking_{uuid.uuid4().hex[:12]}"

    booking = {
        "booking_id": booking_id,
        "user_id": current_user["user_id"],
        "driver_id": None,
        "vehicle_type": data.vehicle_type,
        "pickup_location": data.pickup_location,
        "drop_location": data.drop_location,
        "pickup_lat": data.pickup_lat,
        "pickup_lng": data.pickup_lng,
        "drop_lat": data.drop_lat,
        "drop_lng": data.drop_lng,
        "estimated_fare": data.estimated_fare,
        "time": data.time,
        "source": data.source,
        "payment_method": data.payment_method,  
        "status": BookingStatus.pending,
        "payment_status": "unpaid" if data.payment_method == "online" else "cod",
        "created_at": datetime.utcnow(),
        "updated_at": datetime.utcnow(),
        "status_history": [
            {"status": BookingStatus.pending, "at": datetime.utcnow().isoformat()}
        ]
    }

    bookings_collection.insert_one(booking)
    booking.pop("_id", None)

    return {"success": True, "booking": booking}


@router.get("/{booking_id}")
async def get_booking(booking_id: str):
    booking = bookings_collection.find_one({"booking_id": booking_id}, {"_id": 0})
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")
    return {"success": True, "booking": booking}


@router.get("")
async def list_bookings(
    status: Optional[BookingStatus] = Query(None),
    user_id: Optional[str] = Query(None),
    driver_id: Optional[str] = Query(None),
    limit: int = Query(50, le=200)
):
   
    query = {}
    if status:
        query["status"] = status
    if user_id:
        query["user_id"] = user_id
    if driver_id:
        query["driver_id"] = driver_id

    bookings = list(
        bookings_collection.find(query, {"_id": 0}).sort("created_at", -1).limit(limit)
    )
    return {"success": True, "count": len(bookings), "bookings": bookings}


@router.post("/{booking_id}/assign-driver")
async def assign_driver(booking_id: str, data: AssignDriverModel, current_user: dict = Depends(get_current_user)):
    booking = bookings_collection.find_one({"booking_id": booking_id})
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    if booking["status"] != BookingStatus.pending and booking["status"] != BookingStatus.confirmed:
        raise HTTPException(status_code=400, detail=f"Cannot assign driver, booking is already {booking['status']}")

    driver = users_collection.find_one({"user_id": data.driver_id, "role": "driver"})
    if not driver:
        raise HTTPException(status_code=404, detail="Driver not found")

    bookings_collection.update_one(
        {"booking_id": booking_id},
        {
            "$set": {
                "driver_id": data.driver_id,
                "status": BookingStatus.driver_assigned,
                "updated_at": datetime.utcnow()
            },
            "$push": {
                "status_history": {"status": BookingStatus.driver_assigned, "at": datetime.utcnow().isoformat()}
            }
        }
    )

    updated = bookings_collection.find_one({"booking_id": booking_id}, {"_id": 0})
    return {"success": True, "booking": updated}


@router.patch("/{booking_id}/status")
async def update_status(booking_id: str, data: UpdateStatusModel):
    booking = bookings_collection.find_one({"booking_id": booking_id})
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    bookings_collection.update_one(
        {"booking_id": booking_id},
        {
            "$set": {"status": data.status, "updated_at": datetime.utcnow()},
            "$push": {"status_history": {"status": data.status, "at": datetime.utcnow().isoformat()}}
        }
    )

    updated = bookings_collection.find_one({"booking_id": booking_id}, {"_id": 0})
    return {"success": True, "booking": updated}


@router.patch("/{booking_id}/payment-status")
async def update_payment_status(booking_id: str, payment_status: str = Query(..., pattern="^(unpaid|paid|refunded)$")):
    
    booking = bookings_collection.find_one({"booking_id": booking_id})
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    bookings_collection.update_one(
        {"booking_id": booking_id},
        {"$set": {"payment_status": payment_status, "updated_at": datetime.utcnow()}}
    )

    updated = bookings_collection.find_one({"booking_id": booking_id}, {"_id": 0})
    return {"success": True, "booking": updated}

@router.post("/{booking_id}/rate")
async def rate_booking(booking_id: str, data: RateBookingModel, current_user: dict = Depends(get_current_user)):
    booking = bookings_collection.find_one({"booking_id": booking_id})
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    if booking["user_id"] != current_user["user_id"]:
        raise HTTPException(status_code=403, detail="You can only rate your own bookings")

    if booking["status"] not in ["delivered", "completed"]:
        raise HTTPException(status_code=400, detail="You can only rate a completed booking")

    if booking.get("rating") is not None:
        raise HTTPException(status_code=400, detail="This booking has already been rated")

    if not booking.get("driver_id"):
        raise HTTPException(status_code=400, detail="This booking has no driver assigned")

    if data.rating < 1 or data.rating > 5:
        raise HTTPException(status_code=400, detail="Rating must be between 1 and 5")

    bookings_collection.update_one(
        {"booking_id": booking_id},
        {"$set": {
            "rating": data.rating,
            "review": data.review,
            "rated_at": datetime.utcnow()
        }}
    )

    driver_id = booking["driver_id"]
    driver = users_collection.find_one({"user_id": driver_id})
    if driver:
        old_avg = driver.get("rating", 5.0)
        old_count = driver.get("rating_count", 0)
        new_count = old_count + 1
        new_avg = ((old_avg * old_count) + data.rating) / new_count
        users_collection.update_one(
            {"user_id": driver_id},
            {"$set": {"rating": round(new_avg, 2), "rating_count": new_count}}
        )

    updated = bookings_collection.find_one({"booking_id": booking_id}, {"_id": 0})
    return {"success": True, "booking": updated}