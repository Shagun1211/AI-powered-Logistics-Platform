import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from routes.auth import router as auth_router
from routes.booking import router as booking_router

app = FastAPI(
    title="Core Service",
    description="Auth + Booking system - the single source of truth for users and orders across the Porter-style app",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth_router, prefix="/auth", tags=["Auth"])
app.include_router(booking_router, prefix="/bookings", tags=["Bookings"])


@app.get("/")
async def root():
    return {
        "message": "🧩 Core Service is Running! (Auth + Bookings)",
        "docs": "Visit /docs to test all APIs"
    }