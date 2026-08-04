from fastapi import FastAPI
from routes.payment import router as payment_router


app = FastAPI(
    title="Logistics Payment Service",
    description="Payment API for AI-powered Logistics App",
    version="1.0.0"
)


app.include_router(payment_router, prefix="/payment", tags=["Payment"])



@app.get("/")
async def root():
    return {
        "message": "🚀 Logistics Payment Service is Running!",
        "docs": "Visit /docs to test all APIs"
    }