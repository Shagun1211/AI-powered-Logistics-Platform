from pymongo import MongoClient
from dotenv import load_dotenv
import os

load_dotenv()

MONGO_URI = os.getenv("MONGO_URI", "mongodb://localhost:27017")

client = MongoClient(MONGO_URI)

db = client["logistics_core_db"]

users_collection = db["users"]
otps_collection = db["otps"]
bookings_collection = db["bookings"]

try:
    users_collection.create_index("phone", unique=True)
    otps_collection.create_index("phone")
    bookings_collection.create_index("booking_id", unique=True)
    bookings_collection.create_index("user_id")
    bookings_collection.create_index("driver_id")
    bookings_collection.create_index("status")
    print("✅ Core Service: MongoDB Connected Successfully")
except Exception as e:
    print(f"⚠️  Core Service: Could not confirm MongoDB connection at startup ({e}). "
          f"Service will still start, but check MONGO_URI in .env if requests start failing.")