# 🚚 AI-Powered Logistics Platform

A full-stack, AI-powered logistics platform inspired by **Porter**, developed as a Final Year B.Tech project. The platform enables customers to book deliveries through both a traditional booking system and an intelligent conversational AI assistant. It also provides live GPS tracking, online payments, driver management, and real-time delivery updates using a microservices architecture.

---

# ✨ Features

## Customer Features

- Phone Number + OTP Authentication
- JWT-based Secure Login
- AI Conversational Booking Assistant
- Traditional Booking Form
- Vehicle Recommendation
- Fare Estimation
- Live GPS Tracking
- Route Visualization
- Order History
- Online Payment (Razorpay)
- Cash on Delivery
- Driver Rating & Reviews

## Driver Features

- Accept Delivery Requests
- Live GPS Location Sharing
- Delivery Status Updates
- Driver Earnings Management
- Invoice Generation

## AI Features

- Conversational Booking using Groq Llama 3.3
- Automatic Booking Creation
- Intelligent Vehicle Recommendation
- Fare Estimation
- Context-aware Natural Language Processing

## Payment Features

- Razorpay Payment Gateway
- Payment Verification
- Driver Earnings Calculation
- Invoice PDF Generation
- Blockchain Escrow (Proof of Concept)

---

# 🛠️ Tech Stack

| Category | Technology |
|-----------|------------|
| Mobile | Flutter (Dart) |
| Backend | FastAPI, Node.js |
| Database | MongoDB, SQLite |
| Authentication | JWT, OTP |
| AI | Groq API (Llama 3.3 70B) |
| Payments | Razorpay |
| Maps | OpenStreetMap |
| Realtime | Socket.io |
| Blockchain | Solidity, Hardhat |
| PDF Generation | ReportLab |

---

# 📖 Project Overview

The application follows a microservices architecture consisting of four independent backend services and one Flutter mobile application.

### Core Service

Responsible for user authentication, OTP verification, JWT token generation, booking management, driver assignment, and order status updates.

### Payment Service

Handles Razorpay payment processing, payment verification, driver earnings management, invoice generation, and the blockchain escrow proof-of-concept.

### AI Assistant Service

Provides an AI-powered conversational booking experience using the Groq Llama 3.3 language model. It extracts booking details from natural language, recommends vehicles, estimates fares, and creates bookings automatically.

### Tracking Service

Built using Node.js and Socket.io, this service manages real-time GPS tracking, ETA calculation, and live location updates between drivers and customers.

### Flutter Mobile Application

Provides separate interfaces for customers and drivers while communicating with backend services through REST APIs and WebSockets.

---

# 🤖 AI Booking Workflow

The conversational booking assistant simplifies the booking process by allowing customers to describe their delivery requirements in natural language.

The workflow includes:

1. Customer enters a booking request through chat.
2. Groq Llama 3.3 processes the request.
3. Booking details are extracted automatically.
4. The most suitable vehicle is recommended.
5. Fare estimation is generated.
6. Booking is created through the Core Service.
7. Confirmation is returned to the customer.

---

# 📂 Project Structure

The repository is organized into multiple independent services.

- **core_services/** – Authentication, OTP verification, JWT, booking management, and driver assignment.
- **payment_service/** – Razorpay integration, payment verification, invoice generation, driver earnings, and blockchain escrow implementation.
- **ai_assistant_service/** – AI conversational booking assistant and vehicle recommendation service.
- **FYP/** – Real-time GPS tracking server built using Node.js and Socket.io.
- **flutter_application_1/** – Flutter mobile application for customers and drivers.

---

# 🚀 Getting Started

## Prerequisites

Before running the project, ensure the following software is installed:

- Python 3.11 or above
- Node.js 18 or above
- Flutter SDK (Stable Channel)
- Android Studio
- MongoDB
- Git

---

## Clone Repository

```bash
git clone https://github.com/Shagun1211/AI-powered-Logistics-Platform.git

cd AI-powered-Logistics-Platform
```

---

## Install Dependencies

### Core Service

```bash
cd core_services
pip install -r requirements.txt
```

### Payment Service

```bash
cd payment_service
pip install -r requirements.txt
```

### AI Assistant Service

```bash
cd ai_assistant_service
pip install -r requirements.txt
```

### Tracking Service

```bash
cd FYP
npm install
```

### Flutter Application

```bash
cd flutter_application_1
flutter pub get
```

---

# ⚙️ Environment Variables

Each backend service requires its own `.env` configuration file.

## Core Service

```env
MONGO_URI=
JWT_SECRET=
DEV_MODE=
```

## Payment Service

```env
MONGO_URI=
RAZORPAY_KEY_ID=
RAZORPAY_KEY_SECRET=
PAYMENT_TESTING=
```

## AI Assistant Service

```env
MONGO_URI=
GROQ_API_KEY=
```

## Tracking Service

```env
PORT=
DEVIATION_THRESHOLD_METERS=
NOTIFICATION_COOLDOWN_MS=
```

---

# ▶️ Running the Project

Start each service in a separate terminal.

## Core Service

```bash
cd core_services
python -m uvicorn main:app --port 8001
```

## Payment Service

```bash
cd payment_service
python -m uvicorn main:app --port 8000
```

## AI Assistant Service

```bash
cd ai_assistant_service
python -m uvicorn main:app --port 8002
```

## Tracking Service

```bash
cd FYP
node server/index.js
```

## Flutter Application

```bash
cd flutter_application_1
flutter run
```

---

# 📡 API Overview

## Core Service

- User Registration
- OTP Authentication
- JWT Login
- Booking Management
- Driver Assignment
- Order Status Updates
- Driver Ratings

## Payment Service

- Create Razorpay Order
- Verify Payment
- Driver Earnings
- Download Invoice

## AI Assistant Service

- Conversational Booking
- Vehicle Recommendation
- Fare Estimation

## Tracking Service

- Live GPS Updates
- ETA Prediction
- Booking Tracking
- Real-time WebSocket Communication

---

# 📍 Live Tracking

The tracking service continuously receives GPS coordinates from the driver's mobile application and broadcasts live updates to the customer using WebSockets. ETA is calculated using the remaining route distance and recent vehicle speed, providing near real-time delivery progress.

---

# 🔒 Security Features

- OTP-based User Authentication
- JWT Authorization
- Protected REST APIs
- Razorpay Payment Verification
- Secure Driver-Customer Communication

---

# ⚠️ Known Limitations

- Blockchain escrow is implemented as a proof of concept and is disabled by default.
- ETA prediction currently uses heuristic calculations instead of a machine learning model.
- Address geocoding has not been fully implemented.
- Admin analytics dashboard is not available.
- Driver delivery status updates are currently managed through APIs.

---

# 🚀 Future Enhancements

- AI-based ETA Prediction
- Dynamic Pricing
- Address Geocoding
- Push Notifications
- Driver Availability Prediction
- Admin Dashboard
- Delivery Analytics
- Full Blockchain Payment Integration

---

# 👨‍💻 Contributors

- Final Year B.Tech Project Team
-  Shagun Peddulwar
-  Saloni Gaidhane
-  Subodh Wasade
-  Ayush Turale
-  Krushna Gadge
