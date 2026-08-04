from pydantic import BaseModel
from typing import Optional
from enum import Enum


class VehicleType(str, Enum):
    two_wheeler = "two_wheeler"
    three_wheeler = "three_wheeler"
    mini_truck = "mini_truck"
    large_truck = "large_truck"

class RateBookingModel(BaseModel):
    rating: int  # 1-5
    review: Optional[str] = None
    
class BookingStatus(str, Enum):
    pending = "pending"               
    confirmed = "confirmed"       
    driver_assigned = "driver_assigned"
    picked_up = "picked_up"
    in_transit = "in_transit"
    delivered = "delivered"
    completed = "completed"           
    cancelled = "cancelled"

class PaymentMethod(str, Enum):
    online = "online"
    cod = "cod"


class CreateBookingModel(BaseModel):
    vehicle_type: VehicleType
    pickup_location: str
    drop_location: str
    pickup_lat: Optional[float] = None
    pickup_lng: Optional[float] = None
    drop_lat: Optional[float] = None
    drop_lng: Optional[float] = None
    estimated_fare: Optional[float] = None
    time: Optional[str] = None
    source: str = "app"  
    payment_method: str = "online"


class AssignDriverModel(BaseModel):
    driver_id: str


class UpdateStatusModel(BaseModel):
    status: BookingStatus