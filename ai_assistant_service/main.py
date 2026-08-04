from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from routes.assistant import router as assistant_router

app = FastAPI(
    title="AI Logistics Assistant",
    description="Gemini powered AI Assistant for Porter Logistics App",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(assistant_router, prefix="/assistant", tags=["AI Assistant"])

@app.get("/")
async def root():
    return {
        "message": "🤖 AI Logistics Assistant is Running!",
        "docs": "Visit /docs to test all APIs"
    }