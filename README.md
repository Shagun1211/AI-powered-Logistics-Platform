###AI-Powered Logistics Platform

A full-stack, microservices-based logistics platform inspired by Porter — supporting vehicle booking, live GPS tracking, an AI conversational booking assistant, and online payments, built as a final year B.Tech project.

Customers can book a delivery either through a traditional form or by chatting naturally with an AI assistant that understands their request, recommends a vehicle, estimates a fare, and creates the booking autonomously. Drivers can accept orders, share live GPS location, and get rated after each delivery.

Table of Contents
Features
Architecture
Tech Stack
Project Structure
Getting Started
Environment Variables
Running the Full System
API Overview
Testing on a Physical Device
Known Limitations
Roadmap

Features
Feature	Status
Phone + OTP authentication with JWT	✅
Driver & Customer roles	✅
AI conversational booking assistant (Groq LLM)	✅
Traditional manual booking form	✅
Live GPS tracking (driver → customer, real device location)	✅
Heuristic ETA prediction	✅
Route rendering via OSRM	✅
Online payment (Razorpay)	✅ (test mode)
Cash on Delivery	✅
Driver earnings ledger & invoice generation	✅
Order history	✅
Driver rating & review	✅
Blockchain escrow (Solidity smart contract)	⚠️ Built, disabled — proof of concept
Admin analytics dashboard	❌ Not built
In-app push notifications	⚠️ Backend events exist, not surfaced in UI
Architecture

The system is composed of four independent backend services and one Flutter mobile app, communicating exclusively over REST APIs and WebSockets. No service reaches directly into another service's database — the Core Service's booking record is the single source of truth that every other service references by booking_id.


                    ┌───────────────────────┐
                    │   Flutter App          │
                    │  (Driver + Customer)   │
                    └───────────┬────────────┘
                                │ HTTP + WebSocket
        ┌───────────────────────┼───────────────────────┐
        │                       │                       │
┌───────▼────────┐   ┌──────────▼─────────┐   ┌─────────▼──────────┐
│  Core Service    │   │  Payment Service    │   │  AI Assistant Svc   │
│  :8001           │   │  :8000              │   │  :8002              │
│  Auth + Bookings │   │  Razorpay + Escrow  │   │  Groq LLM Agent     │
└──────────────────┘   └─────────────────────┘   └──────────────────────┘
        │                                                    │
        └───────────────── same booking_id ──────────────────┘
                                │
                    ┌───────────▼────────────┐
                    │   Tracking Service       │
                    │   :3000                  │
                    │   Live GPS + ETA          │
                    └───────────────────────────┘



Tech Stack
Layer	Technology
Mobile App	Flutter (Dart), Material Design
Maps	flutter_map + OpenStreetMap (no API key required)
Realtime	socket_io_client (Flutter) ↔ Socket.io (Node)
Backend (Core / Payment / AI)	FastAPI (Python), Pydantic, PyJWT
Database	MongoDB (one database per service)
Backend (Tracking)	Node.js, Express, Socket.io, SQLite
AI	Groq API (llama-3.3-70b-versatile)
Payments	Razorpay
Routing	OSRM (public routing API)
Blockchain (POC)	Solidity, Hardhat, Web3.py
PDF Generation	ReportLab

Project Structure
Major Project/
├── core_services/            # Auth + Booking system (FastAPI, port 8001)
│   ├── models/
│   ├── routes/
│   ├── utils/
│   ├── database.py
│   └── main.py
├── payment_service/          # Payments + Escrow (FastAPI, port 8000)
│   ├── blockchain/           # Hardhat/Solidity smart contract project
│   ├── models/
│   ├── routes/
│   ├── utils/
│   ├── invoices/             # Generated PDF invoices (gitignored)
│   └── main.py
├── ai_assistant_service/     # Conversational booking agent (FastAPI, port 8002)
│   ├── models/
│   ├── routes/
│   ├── utils/
│   └── main.py
├── FYP/                      # Live GPS tracking service (Node.js, port 3000)
│   ├── server/
│   ├── public/                # Standalone web dashboard for testing
│   ├── scripts/
│   │   └── simulate-driver.js
│   └── data/                  # SQLite database (gitignored)
├── flutter_application_1/    # Mobile app (driver + customer)
│   └── lib/
│       ├── services/          # API clients (auth, booking, ai, payment, tracking)
│       ├── *_screen.dart      # UI screens
│       └── main.dart
└── .gitignore


Getting Started
Prerequisites
Python 3.11+
Node.js 18+
Flutter SDK (stable channel) + Android Studio (for the Android SDK/emulator)
MongoDB running locally (mongodb://localhost:27017) or a MongoDB Atlas connection string
A Groq API key (console.groq.com)
A Razorpay test account and API keys (dashboard.razorpay.com)
1. Clone the repository
bash
git clone https://github.com/Shagun1211/AI-powered-Logistics-Platform.git
cd AI-powered-Logistics-Platform
2. Set up each Python service

Repeat for core_services/, payment_service/, and ai_assistant_service/:

bash
cd core_services
pip install -r requirements.txt
cp .env.example .env   # then fill in real values, see below
cd ..
3. Set up the tracking service
bash
cd FYP
npm install
cp .env.example .env
cd ..
4. Set up the Flutter app
bash
cd flutter_application_1
flutter pub get
Environment Variables

Each service needs its own .env file (never committed — see .gitignore). Create these based on the .env.example templates:

core_services/.env

MONGO_URI=mongodb://localhost:27017
JWT_SECRET=<generate a long random string>
DEV_MODE=true

DEV_MODE=true returns the OTP directly in the API response since no SMS gateway is integrated. Set to false once a real SMS provider is wired up.

payment_service/.env

MONGO_URI=mongodb://localhost:27017
RAZORPAY_KEY_ID=<your Razorpay test key id>
RAZORPAY_KEY_SECRET=<your Razorpay test key secret>
PAYMENT_TESTING=false

PAYMENT_TESTING=true bypasses Razorpay signature verification for local development without a working checkout flow. Must be false for any real security to apply — never leave this true in a deployed or demoed build.

ai_assistant_service/.env

MONGO_URI=mongodb://localhost:27017
GROQ_API_KEY=<your Groq API key>

FYP/.env

PORT=3000
DEVIATION_THRESHOLD_METERS=120
NOTIFICATION_COOLDOWN_MS=60000
STALE_DATA_TIMEOUT_MS=30000
POSITIONSTACK_API_KEY=<optional, for reverse geocoding>

flutter_application_1/lib/services/api_config.dart Update base URLs based on how you're testing (emulator, physical device via adb reverse, or a deployed backend):

dart
class ApiConfig {
  static const String coreServiceBaseUrl = "http://127.0.0.1:8001";
  static const String paymentServiceBaseUrl = "http://127.0.0.1:8000";
  static const String aiServiceBaseUrl = "http://127.0.0.1:8002";
  static const String trackingServiceBaseUrl = "http://127.0.0.1:3000";
}
Running the Full System

Five components need to run simultaneously:

bash
# Terminal 1 — Core Service
cd core_services && python -m uvicorn main:app --port 8001

# Terminal 2 — Payment Service
cd payment_service && python -m uvicorn main:app --port 8000

# Terminal 3 — AI Assistant Service
cd ai_assistant_service && python -m uvicorn main:app --port 8002

# Terminal 4 — Tracking Service
cd FYP && node server/index.js

# Terminal 5 — Flutter app
cd flutter_application_1 && flutter run

Verify each backend is up by visiting /docs in a browser:

http://127.0.0.1:8001/docs — Core Service (Swagger UI)
http://127.0.0.1:8000/docs — Payment Service
http://127.0.0.1:8002/docs — AI Assistant Service
http://127.0.0.1:3000/api/config — Tracking Service (returns JSON)
API Overview
Core Service (:8001)
Method	Endpoint	Description
POST	/auth/register	Register/update a user
POST	/auth/send-otp	Request an OTP
POST	/auth/verify-otp	Verify OTP, receive JWT
POST	/bookings	Create a booking
GET	/bookings	List bookings (filter by status/user/driver)
POST	/bookings/{id}/assign-driver	Driver accepts an order
PATCH	/bookings/{id}/status	Update booking status
POST	/bookings/{id}/rate	Rate a completed delivery
Payment Service (:8000)
Method	Endpoint	Description
POST	/payment/create-order	Create a Razorpay order
POST	/payment/verify-payment	Verify payment, split earnings
GET	/payment/driver-earnings/{id}	Driver earnings summary
GET	/payment/invoice/download/{id}	Download invoice PDF
AI Assistant Service (:8002)
Method	Endpoint	Description
POST	/assistant/agent-chat	Conversational booking agent
POST	/assistant/recommend-vehicle	Vehicle recommendation
Tracking Service (:3000)
Method	Endpoint	Description
POST	/api/drivers/:driverId/locations	Submit a GPS location update
GET	/api/tracking/:bookingId	Latest location for a booking
WebSocket subscribe:booking	Join a per-booking room for live updates	

Full interactive documentation for the three Python services is available at their respective /docs endpoints once running.

Testing on a Physical Device

Mobile hotspots block device-to-device traffic by design, so shared WiFi between phone and laptop is unreliable for local testing. This project was developed and tested using adb reverse over a USB connection instead:

bash
adb reverse tcp:8000 tcp:8000
adb reverse tcp:8001 tcp:8001
adb reverse tcp:8002 tcp:8002
adb reverse tcp:3000 tcp:3000

With these mappings active and api_config.dart pointing to 127.0.0.1, the phone can reach all four backend services as if they were running locally on the device — no shared network required. This is also the recommended approach for live demos at venues with restrictive or isolated WiFi.

Known Limitations
Blockchain escrow is implemented (Solidity contract + Web3.py routes) but disabled by default — it requires a local Hardhat node, only operates against local test accounts, and has no bridge to the real Razorpay payment flow. Treated as a standalone proof-of-concept.
ETA prediction is a heuristic (weighted recent-speed average over remaining route distance), not a machine-learning model.
Address geocoding is not implemented — bookings store pickup/drop as free text rather than coordinates, so route-line rendering and precise ETA are only available once a location feed (real GPS or the simulator) is actively running for that booking.
Driver status progression (picked_up → in_transit → delivered) has no dedicated UI button yet; currently updated via the Core Service API directly.
No admin analytics dashboard.
PAYMENT_TESTING should be confirmed false before any real demonstration involving actual payment security claims.
Roadmap
Driver-side "Mark as Picked Up / Delivered" UI
In-app notifications for booking status changes
Wire Profile and Earnings screens to live data
Resolve Razorpay checkout blocker, switch to razorpay_flutter SDK
Address geocoding for full route/ETA support
Admin analytics dashboard (if required by evaluation scope)


FINAL YEAR PROJECT - 7th SEMESTER
Contributors:
1. Shagun Peddulwar
2. Saloni Gaidhane
3. Subodh Wasade
4. Ayush Turale
5. Krushna Gadge
