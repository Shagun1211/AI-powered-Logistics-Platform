from pymongo import MongoClient
from dotenv import load_dotenv
import os

load_dotenv()

MONGO_URI = os.getenv("MONGO_URI", "mongodb://localhost:27017")

client = MongoClient(MONGO_URI)

db = client["logistics_db"]


payments_collection = db["payments"]
transactions_collection = db["transactions"]
driver_earnings_collection = db["driver_earnings"]
invoices_collection = db["invoices"]

print("✅ MongoDB Connected Successfully")