from groq import Groq
from dotenv import load_dotenv
from datetime import datetime
import os
import json
import httpx

load_dotenv()

client = Groq(api_key=os.getenv("GROQ_API_KEY"))
MODEL = "llama-3.3-70b-versatile"

PAYMENT_SERVICE_URL = "http://127.0.0.1:8000"
CORE_SERVICE_URL = "http://127.0.0.1:8001"


AGENT_SYSTEM_PROMPT = """
You are an agentic AI logistics assistant for Porter app.
You help users book vehicles for shifting and delivery.

You have access to these actions:
1. EXTRACT_DETAILS - Extract booking details from user message
2. CONFIRM_BOOKING - When you have all details, confirm with user
3. CREATE_BOOKING - Create the actual booking
4. ASK_INFO - Ask user for missing information

Available vehicles:
- two_wheeler: Small packages (up to 10kg) → ₹50-150
- three_wheeler: Medium loads (up to 300kg) → ₹200-400
- mini_truck: Home shifting (up to 1500kg) → ₹500-1200
- large_truck: Full house shifting (up to 5000kg) → ₹1500-4000

For every user message, respond ONLY with a JSON object:
{
    "action": "EXTRACT_DETAILS/CONFIRM_BOOKING/CREATE_BOOKING/ASK_INFO/CHAT",
    "message": "your friendly response to user",
    "booking_details": {
        "vehicle_type": "mini_truck/two_wheeler/three_wheeler/large_truck or null",
        "pickup_location": "location or null",
        "drop_location": "location or null",
        "time": "time or null",
        "estimated_fare": "fare range or null"
    },
    "ready_to_book": true/false
}

Rules:
- If user wants to book → extract all details
- If pickup, drop, vehicle all available → set ready_to_book: true
- If missing info → set action to ASK_INFO and ask in message
- Always be friendly and helpful
- Keep message short and clear
- Respond in same language as user
"""

async def run_agent(user_message: str, chat_history: list, user_id: str, auth_token: str = None) -> dict:
    try:

        messages = [{"role": "system", "content": AGENT_SYSTEM_PROMPT}]

        for msg in chat_history[-6:]:
            messages.append({
                "role": msg["role"] if msg["role"] == "user" else "assistant",
                "content": msg["content"]
            })

        messages.append({"role": "user", "content": user_message})

        response = client.chat.completions.create(
            model=MODEL,
            messages=messages,
            max_tokens=600,
            temperature=0.3
        )

        raw = response.choices[0].message.content
        clean = raw.strip().replace("```json", "").replace("```", "").strip()
        agent_response = json.loads(clean)

        if agent_response.get("ready_to_book") and agent_response.get("booking_details"):
            details = agent_response["booking_details"]

            
            fare_amount = 800
            if details.get("estimated_fare"):
                try:
                    fare_str = str(details["estimated_fare"])
                    fare_amount = int(fare_str.replace("₹", "").split("-")[0].strip())
                except (ValueError, IndexError):
                    pass  

            booking = None
            booking_id = None

           
            if auth_token:
                try:
                    async with httpx.AsyncClient() as http_client:
                        booking_response = await http_client.post(
                            f"{CORE_SERVICE_URL}/bookings",
                            json={
                                "vehicle_type": details.get("vehicle_type"),
                                "pickup_location": details.get("pickup_location"),
                                "drop_location": details.get("drop_location"),
                                "time": details.get("time"),
                                "estimated_fare": fare_amount,
                                "source": "ai_assistant",
                                "payment_method": "online"
                            },
                            headers={"Authorization": f"Bearer {auth_token}"},
                            timeout=10.0
                        )
                        if booking_response.status_code == 200:
                            booking = booking_response.json()["booking"]
                            booking_id = booking["booking_id"]
                        else:
                            agent_response["message"] = (
                                "I've got all your details, but I couldn't create the "
                                "booking right now. Please try again in a moment."
                            )
                            agent_response["ready_to_book"] = False
                            agent_response["error"] = booking_response.text
                            return agent_response
                except Exception as e:
                    agent_response["message"] = (
                        "I've got all your details, but our booking system is "
                        "unreachable right now. Please try again shortly."
                    )
                    agent_response["ready_to_book"] = False
                    agent_response["error"] = str(e)
                    return agent_response
            else:
                agent_response["message"] = (
                    "I've got everything I need, but you'll need to be logged in "
                    "to complete the booking."
                )
                agent_response["ready_to_book"] = False
                return agent_response

            
            try:
                async with httpx.AsyncClient() as http_client:
                    payment_response = await http_client.post(
                        f"{PAYMENT_SERVICE_URL}/payment/create-order",
                        json={
                            "user_id": user_id,
                            "booking_id": booking_id,
                            "amount": fare_amount,
                            "currency": "INR"
                        },
                        timeout=10.0
                    )
                    payment_data = payment_response.json()
                    order_id = payment_data.get("order_id", "N/A")
            except Exception:
                order_id = "N/A"

            agent_response["message"] = f"""✅ Booking Confirmed!

📦 Booking ID: {booking_id}
🚛 Vehicle: {details.get('vehicle_type', 'N/A').replace('_', ' ').title()}
📍 Pickup: {details.get('pickup_location', 'N/A')}
📍 Drop: {details.get('drop_location', 'N/A')}
⏰ Time: {details.get('time', 'N/A')}
💰 Estimated Fare: ₹{fare_amount}
🔑 Payment Order: {order_id}

Your booking is confirmed! Driver will be assigned shortly. 🙂"""

            agent_response["booking"] = booking
            agent_response["payment_order_id"] = order_id

        return agent_response

    except json.JSONDecodeError:
        return {
            "action": "CHAT",
            "message": raw if 'raw' in locals() else "I'm here to help you book a vehicle! What do you need?",
            "ready_to_book": False
        }
    except Exception as e:
        return {
            "action": "CHAT",
            "message": "Sorry, I encountered an error. Please try again!",
            "ready_to_book": False,
            "error": str(e)
        }