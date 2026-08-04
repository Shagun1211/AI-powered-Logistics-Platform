from groq import Groq
from dotenv import load_dotenv
import os

load_dotenv()


client = Groq(api_key=os.getenv("GROQ_API_KEY"))
MODEL = "llama-3.3-70b-versatile"


SYSTEM_PROMPT = """
You are a smart logistics assistant for Porter — an AI-powered delivery app.
Your job is to help users book vehicles for shifting, delivery, and transport.

You can:
- Understand delivery/shifting requests
- Recommend the right vehicle type
- Extract booking details (pickup, drop, time, items)
- Estimate fare ranges
- Guide users through booking flow

Available vehicles:
- Two Wheeler: Small packages, documents (up to 10kg) → ₹50-150
- Three Wheeler: Medium loads, small furniture (up to 300kg) → ₹200-400
- Mini Truck (Tata Ace): Home shifting, large loads (up to 1500kg) → ₹500-1200
- Large Truck: Full house shifting, commercial loads (up to 5000kg) → ₹1500-4000

Rules:
- Always be helpful and friendly
- Always recommend a vehicle type based on user request
- Always ask for pickup and drop location if not provided
- Always give a fare estimate
- Keep responses short and clear
- Respond in the same language as the user (Hindi or English)
- Never go off-topic from logistics/delivery

If user greets you, introduce yourself briefly and ask how you can help.
"""

async def get_gemini_response(user_message: str, chat_history: list = []) -> str:
    try:
      
        messages = [{"role": "system", "content": SYSTEM_PROMPT}]

        
        for msg in chat_history:
            messages.append({
                "role": msg["role"] if msg["role"] == "user" else "assistant",
                "content": msg["content"]
            })

  
        messages.append({"role": "user", "content": user_message})

        response = client.chat.completions.create(
            model=MODEL,
            messages=messages,
            max_tokens=500,
            temperature=0.7
        )

        return response.choices[0].message.content

    except Exception as e:
        return f"Sorry, I'm having trouble responding right now. Error: {str(e)}"