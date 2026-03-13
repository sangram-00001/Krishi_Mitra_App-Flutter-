# 🌾 KrishiMitra AI — Smart Agriculture Assistant

An AI-powered mobile application for farmers featuring **crop recommendation**, **leaf disease detection**, **weather monitoring**, and an **AI agriculture chatbot**.

---

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│              Flutter Android App (Mobile Frontend)          │
│  Landing → Login/Register → Farmer Dashboard               │
│  ├── Crop Recommendation                                    │
│  ├── Leaf Disease Detection                                  │
│  ├── Weather Information                                    │
│  └── AI Agriculture Chatbot                                 │
└─────────────────────┬───────────────────────────────────────┘
                      │ HTTP REST API (JSON)
┌─────────────────────▼───────────────────────────────────────┐
│              Flask Python Backend (Server)                  │
│  /api/auth    — Register, Login                             │
│  /api/crop    — Crop Prediction                             │
│  /api/disease — Disease Detection                           │
│  /api/weather — Weather Data                                │
│  /api/chatbot — AI Chatbot                                  │
│  /api/admin   — Admin Dashboard                             │
└───────────┬───────────────────┬─────────────────────────────┘
            │                   │
┌───────────▼──────┐   ┌────────▼──────────────────────────┐
│   MySQL Database │   │    Machine Learning Models        │
│  - users         │   │  - crop_model.pkl (RandomForest)  │
│  - crop_preds    │   │  - disease_model.h5 (MobileNetV2) │
│  - disease_scans │   │                                   │
│  - chat_logs     │   └────────────────────────────────────┘
│  - disease_sols  │
└──────────────────┘
```

---

## 📁 Project Structure

```
krishimitra/
├── flutter_app/                    # Flutter Android Application
│   ├── lib/
│   │   ├── main.dart               # App entry point
│   │   ├── screens/
│   │   │   ├── landing_screen.dart
│   │   │   ├── login_screen.dart
│   │   │   ├── register_screen.dart
│   │   │   ├── farmer_dashboard_screen.dart
│   │   │   ├── admin_dashboard_screen.dart
│   │   │   ├── crop_recommendation_screen.dart
│   │   │   ├── disease_detection_screen.dart
│   │   │   ├── weather_screen.dart
│   │   │   └── chatbot_screen.dart
│   │   ├── services/
│   │   │   ├── auth_service.dart
│   │   │   ├── crop_service.dart
│   │   │   ├── disease_service.dart
│   │   │   ├── weather_service.dart
│   │   │   └── chatbot_service.dart
│   │   ├── models/
│   │   │   └── user_model.dart
│   │   └── utils/
│   │       ├── app_theme.dart
│   │       └── api_constants.dart
│   ├── android/
│   │   └── app/src/main/AndroidManifest.xml
│   └── pubspec.yaml
│
└── backend/                        # Flask Python Backend
    ├── app.py                      # Main Flask application
    ├── requirements.txt
    ├── .env.example                # Environment variables template
    ├── database_setup.sql          # Database schema + seed data
    ├── train_crop_model.py         # Train crop ML model
    ├── train_disease_model.py      # Train disease DL model
    ├── routes/
    │   ├── auth_routes.py
    │   ├── crop_routes.py
    │   ├── disease_routes.py
    │   ├── weather_routes.py
    │   ├── chatbot_routes.py
    │   └── admin_routes.py
    ├── utils/
    │   ├── database.py
    │   └── ml_loader.py
    └── ml_models/                  # Store trained models here
        ├── crop_model.pkl
        ├── crop_scaler.pkl
        ├── crop_label_encoder.pkl
        ├── disease_model.h5
        └── disease_classes.pkl
```

---

## ⚙️ Backend Setup

### Prerequisites
- Python 3.9+
- MySQL 8.0+
- pip

### Step 1: Install Dependencies
```bash
cd backend
pip install -r requirements.txt
```

### Step 2: Configure Environment
```bash
cp .env.example .env
# Edit .env with your database credentials and API keys
```

### Step 3: Set Up Database
```bash
# Option A: Auto-initialize (runs when you start the server)
python app.py

# Option B: Manual SQL setup
mysql -u root -p < database_setup.sql
```

### Step 4: Train ML Models
```bash
# Download Crop Recommendation Dataset from Kaggle
# Place CSV in: data/Crop_recommendation.csv
python train_crop_model.py

# Download PlantVillage dataset from Kaggle
# Extract to: data/PlantVillage/
python train_disease_model.py
```

> **Note:** If ML models are not found, the server runs in **demo mode** with rule-based fallbacks. This lets you test the app without ML models.

### Step 5: Start Server
```bash
python app.py
# Server runs on http://0.0.0.0:5000
```

---

## 📱 Flutter App Setup

### Prerequisites
- Flutter 3.0+ with Dart 3.0+
- Android Studio or VS Code
- Android device or emulator (API 21+)

### Step 1: Install Dependencies
```bash
cd flutter_app
flutter pub get
```

### Step 2: Configure API URL
Edit `lib/utils/api_constants.dart`:
```dart
static const String baseUrl = 'http://YOUR_SERVER_IP:5000/api';
```

> **Important:** Use your machine's actual IP address, not `localhost`, when testing on a physical Android device.

### Step 3: Build & Run
```bash
# Debug mode
flutter run

# Release APK
flutter build apk --release
# APK located at: build/app/outputs/flutter-apk/app-release.apk
```

---

## 🔑 Default Admin Credentials

```
Email:    admin@krishimitra.com
Password: admin123
```

⚠️ **Change this password in production!**

---

## 🌐 API Endpoints

| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| POST | `/api/auth/register` | Farmer registration | ❌ |
| POST | `/api/auth/login` | User login | ❌ |
| GET | `/api/auth/profile` | Get user profile | ✅ |
| POST | `/api/crop/predict` | Crop recommendation | ✅ |
| GET | `/api/crop/history` | Prediction history | ✅ |
| POST | `/api/disease/detect` | Disease detection | ✅ |
| GET | `/api/weather?lat=&lon=` | Weather data | ✅ |
| POST | `/api/chatbot/message` | Chat message | ✅ |
| GET | `/api/admin/stats` | Admin statistics | ✅ Admin |
| GET | `/api/admin/users` | All users list | ✅ Admin |

---

## 🤖 ML Models

### Crop Recommendation Model
- **Algorithm:** Random Forest Classifier
- **Features:** N, P, K, pH, Temperature, Humidity, Rainfall
- **Dataset:** Crop Recommendation Dataset (Kaggle)
- **Accuracy:** ~99% on test set

### Disease Detection Model
- **Architecture:** MobileNetV2 (Transfer Learning)
- **Input:** 224×224 RGB leaf image
- **Dataset:** PlantVillage (38 classes, 87K images)
- **Accuracy:** ~95%+ on validation set

---

## 🌦️ Weather API

Uses **OpenWeatherMap API** (free tier available):
1. Register at https://openweathermap.org/api
2. Get your API key
3. Add to `backend/.env`: `OPENWEATHER_API_KEY=your_key`
4. Add to `flutter_app/lib/utils/api_constants.dart`: `weatherApiKey = 'your_key'`

---

## 💬 Chatbot

The chatbot uses a **hybrid approach**:
1. **LLM (if configured):** Set `OPENAI_API_KEY` in `.env` for GPT-3.5 powered responses
2. **Rule-based fallback:** Built-in agricultural knowledge base covering irrigation, fertilizers, pests, diseases, soil, weather, and crop selection

---

## 📦 Build APK

```bash
cd flutter_app
flutter build apk --release

# The APK will be at:
# build/app/outputs/flutter-apk/app-release.apk
```

---

## 🚀 Deployment (Production)

### Backend with Gunicorn
```bash
gunicorn -w 4 -b 0.0.0.0:5000 app:app
```

### Nginx Reverse Proxy (recommended)
```nginx
server {
    listen 80;
    server_name your-domain.com;
    
    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

---

## 📜 License

KrishiMitra AI — Built for farmers, powered by AI.
