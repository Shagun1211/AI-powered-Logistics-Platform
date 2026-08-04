# 🚚 AI-Powered Logistics Platform

> A full-stack AI-enabled logistics platform inspired by Porter that allows customers to book deliveries through either a traditional booking flow or an intelligent conversational AI assistant.

Built as a Final Year B.Tech Project using Flutter, FastAPI, Node.js, MongoDB, Groq LLM, Razorpay, and WebSockets.

---

## 📱 Demo

(Add screenshots/GIFs here)

Customer App
Driver App
AI Chat Booking
Live Tracking
Payment


⭐ Features
Customer Features
OTP Authentication
JWT-based Login
AI Conversational Booking Assistant
Manual Booking
Vehicle Recommendation
Fare Estimation
Live Delivery Tracking
Route Visualization
Order History
Online Payment
Cash on Delivery
Driver Ratings & Reviews


Driver Features
Accept Delivery Requests
Live GPS Sharing
Earnings Dashboard
Invoice Generation
Delivery Status Updates


AI Features
Natural Language Booking
Vehicle Recommendation
Automatic Booking Creation
Fare Estimation using LLM
Context-aware Conversations powered by Groq Llama 3.3


Payment Features
Razorpay Integration
Driver Earnings Calculation
Invoice PDF Generation
Blockchain Escrow (Proof of Concept)



🏗️ System Architecture

 '           ## 🏗️ System Architecture

'
                        Flutter Mobile App
                  (Customer + Driver Interface)
                             │
               REST APIs + WebSocket Communication
                             │
 ┌───────────────────────────┼────────────────────────────┐
 │                           │                            │
 ▼                           ▼                            ▼

┌─────────────────┐   ┌─────────────────┐    ┌────────────────────┐
│  Core Service   │   │ Payment Service │    │ AI Assistant Service│
├─────────────────┤   ├─────────────────┤    ├────────────────────┤
│ Authentication  │   │ Razorpay        │    │ Groq LLM           │
│ Booking Mgmt    │   │ Driver Earnings │    │ Booking Agent      │
│ JWT Security    │   │ Invoice PDF     │    │ Vehicle Recommender│
└─────────────────┘   └─────────────────┘    └────────────────────┘
             │                    │                      │
             └──────────────┬─────┴──────────────────────┘
                            │
                            ▼
                 ┌────────────────────┐
                 │ Tracking Service   │
                 ├────────────────────┤
                 │ Live GPS           │
                 │ ETA Prediction     │
                 │ Socket.io          │
                 └────────────────────┘
                            │
                            ▼
                     MongoDB Databases
```


# 🧠 AI Workflow

## 🧠 AI Workflow

```text
User Message
      │
      ▼
 Groq LLM
      │
      ▼
Extract Booking Details
      │
      ▼
Vehicle Recommendation
      │
      ▼
Fare Estimation
      │
      ▼
Booking Creation
      │
      ▼
Confirmation Response
```





🛠️ Tech Stack

| Category       | Technologies             |
| -------------- | ------------------------ |
| Mobile         | Flutter                  |
| Backend        | FastAPI, Node.js         |
| Database       | MongoDB, SQLite          |
| Authentication | JWT                      |
| AI             | Groq API (Llama 3.3 70B) |
| Payments       | Razorpay                 |
| Maps           | OpenStreetMap            |
| Realtime       | Socket.io                |
| Blockchain     | Solidity, Hardhat        |
| PDF            | ReportLab                |


📂 Project Structure

AI-Powered-Logistics-Platform/
│
├── core_services/
├── payment_service/
├── ai_assistant_service/
├── FYP/
├── flutter_application_1/
└── README.md


🚀 Getting Started
Clone Repository
git clone https://github.com/Shagun1211/AI-powered-Logistics-Platform.git
Install Dependencies
Core Service
cd core_services
pip install -r requirements.txt
Payment Service
cd payment_service
pip install -r requirements.txt
AI Service
cd ai_assistant_service
pip install -r requirements.txt
Tracking Service
cd FYP
npm install
Flutter
cd flutter_application_1
flutter pub get
⚙️ Environment Variables

Create separate .env files for each backend service.

Core Service
MONGO_URI=
JWT_SECRET=
DEV_MODE=
Payment Service
RAZORPAY_KEY_ID=
RAZORPAY_KEY_SECRET=
PAYMENT_TESTING=
AI Service
GROQ_API_KEY=
Tracking Service
PORT=
DEVIATION_THRESHOLD_METERS=
▶️ Running the Project

Start all services:

Core Service      → Port 8001

Payment Service   → Port 8000

AI Service        → Port 8002

Tracking Service  → Port 3000

Flutter App
