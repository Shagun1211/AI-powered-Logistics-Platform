from pydantic import BaseModel
from typing import List, Optional

class MessageModel(BaseModel):
    role: str 
    content: str

class ChatRequestModel(BaseModel):
    user_id: str
    message: str
    chat_history: Optional[List[MessageModel]] = []

class BookingDetailsModel(BaseModel):
    user_id: str
    message: str

class VehicleRecommendationModel(BaseModel):
    user_id: str
    items_description: str
    distance_km: Optional[float] = None