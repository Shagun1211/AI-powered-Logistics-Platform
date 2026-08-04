from utils.agent import run_agent
from fastapi import APIRouter, HTTPException, Header
from datetime import datetime
from utils.gemini import get_gemini_response
from models.assistant_model import (
    ChatRequestModel,
    BookingDetailsModel,
    VehicleRecommendationModel
)
from database import conversations_collection
import json

router = APIRouter()

@router.post("/chat")
async def chat(data: ChatRequestModel):
    try:
      
        response = await get_gemini_response(
            data.message,
            [msg.dict() for msg in data.chat_history]
        )

        conversations_collection.insert_one({
            "user_id": data.user_id,
            "user_message": data.message,
            "assistant_response": response,
            "timestamp": datetime.utcnow()
        })

        return {
            "success": True,
            "response": response,
            "user_id": data.user_id
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/extract-booking-details")
async def extract_booking_details(data: BookingDetailsModel):
    try:
        prompt = f"""
        Extract booking details from this message and return ONLY a JSON object.
        Message: "{data.message}"
        
        Return this exact JSON format:
        {{
            "vehicle_type": "two_wheeler/three_wheeler/mini_truck/large_truck/unknown",
            "pickup_location": "location or null",
            "drop_location": "location or null",
            "time": "time mentioned or null",
            "items": "items mentioned or null",
            "estimated_fare": "fare range or null"
        }}
        
        Return ONLY the JSON, no extra text.
        """

        response = await get_gemini_response(prompt)

        clean = response.strip().replace("```json", "").replace("```", "").strip()
        booking_details = json.loads(clean)

        return {
            "success": True,
            "user_id": data.user_id,
            "original_message": data.message,
            "booking_details": booking_details
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/recommend-vehicle")
async def recommend_vehicle(data: VehicleRecommendationModel):
    try:
        prompt = f"""
        A user wants to transport: "{data.items_description}"
        Distance: {data.distance_km if data.distance_km else "not specified"} km
        
        Recommend the best vehicle and return ONLY a JSON object:
        {{
            "recommended_vehicle": "two_wheeler/three_wheeler/mini_truck/large_truck",
            "reason": "brief reason",
            "estimated_fare": "fare range in rupees",
            "capacity": "weight capacity",
            "alternative_vehicle": "alternative option or null"
        }}
        
        Return ONLY the JSON, no extra text.
        """

        response = await get_gemini_response(prompt)

        clean = response.strip().replace("```json", "").replace("```", "").strip()
        recommendation = json.loads(clean)

        return {
            "success": True,
            "user_id": data.user_id,
            "items": data.items_description,
            "recommendation": recommendation
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/history/{user_id}")
async def get_chat_history(user_id: str):
    try:
        history = list(conversations_collection.find(
            {"user_id": user_id},
            {"_id": 0}
        ).sort("timestamp", -1).limit(20))

        return {
            "success": True,
            "user_id": user_id,
            "history": history
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
    

@router.post("/agent-chat")
async def agent_chat(data: ChatRequestModel, authorization: str = Header(None)):
    try:
        
        auth_token = None
        if authorization and authorization.startswith("Bearer "):
            auth_token = authorization.split(" ", 1)[1]

        agent_response = await run_agent(
            user_message=data.message,
            chat_history=[msg.dict() for msg in data.chat_history],
            user_id=data.user_id,
            auth_token=auth_token
        )

        conversations_collection.insert_one({
            "user_id": data.user_id,
            "user_message": data.message,
            "assistant_response": agent_response.get("message"),
            "action": agent_response.get("action"),
            "booking_details": agent_response.get("booking_details"),
            "ready_to_book": agent_response.get("ready_to_book"),
            "timestamp": datetime.utcnow()
        })

        return {
            "success": True,
            "user_id": data.user_id,
            "action": agent_response.get("action"),
            "message": agent_response.get("message"),
            "booking_details": agent_response.get("booking_details"),
            "booking": agent_response.get("booking"),
            "payment_order_id": agent_response.get("payment_order_id"),
            "ready_to_book": agent_response.get("ready_to_book")
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))