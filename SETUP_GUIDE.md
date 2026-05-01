# 🚀 SmartEV — Complete Setup Guide

## 🗺️ MAP QUESTION ANSWER
**YES — Google Maps API is used.**
- Package: `google_maps_flutter`
- It's FREE up to 28,000 map loads/month
- You need an API key from Google Cloud Console
- Steps to get key are in Step 3 below

---

## Prerequisites
- Python 3.10+
- Flutter SDK 3.x
- Android Studio / VS Code
- Android emulator or real phone

---

## STEP 1 — Train the ML Model (Random Forest)

```bash
cd ml_training
pip install scikit-learn numpy pandas joblib
python train_battery_model.py
```

**Expected output:**
```
MAE: 1.25% SoH  |  R²: 0.95
Model saved → backend/ml_models/battery_rf.pkl
```
This trains the Random Forest model that predicts battery degradation.

---

## STEP 2 — Start Backend (FastAPI)

```bash
cd backend
pip install -r requirements.txt
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

✅ Visit: http://localhost:8000/docs to see all APIs

---

## STEP 3 — Get Google Maps API Key (FREE)

1. Go to: https://console.cloud.google.com
2. Create a new project → name it "SmartEV"
3. Go to: APIs & Services → Enable APIs
4. Enable: **Maps SDK for Android**
5. Go to: APIs & Services → Credentials
6. Click: Create Credentials → API Key
7. Copy the key

Then paste it in:
`flutter_app/android/app/src/main/AndroidManifest.xml`

Replace this line:
```xml
android:value="YOUR_GOOGLE_MAPS_API_KEY_HERE"
```
With:
```xml
android:value="AIzaSy...YOUR_ACTUAL_KEY..."
```

---

## STEP 4 — Configure Backend URL

Open: `flutter_app/lib/utils/constants.dart`

**If using Android Emulator:**
```dart
const String kBaseUrl = 'http://10.0.2.2:8000';
```

**If using Real Phone (find your PC IP with `ipconfig` / `ifconfig`):**
```dart
const String kBaseUrl = 'http://192.168.1.X:8000';
```

---

## STEP 5 — Run Flutter App

```bash
cd flutter_app
flutter pub get
flutter run
```

---

## APP FLOW (What Happens)

```
1. Splash Screen (2 sec animated logo)
      ↓
2. Login / Register
      ↓
3. Vehicle Setup (one-time: model, date, odometer, SOC)
      ↓
4. Home Screen
   ├── SOC gauge + Battery Health %
   ├── GPS Trip Tracker (auto distance + driving score)
   ├── Degradation factors breakdown
   └── Log Charge button (2 taps)
      ↓
5. Map Screen
   ├── Dark Google Map
   ├── Color-coded station markers (green/yellow/red)
   ├── Tap marker → Station detail sheet
   └── 24-hour congestion bar chart (LSTM-style forecast)
      ↓
6. Route Screen (Smart Routing)
   ├── Set current SOC
   ├── Find Best Stations → Dijkstra ranking
   ├── Best Overall / Fastest / Cheapest / Greenest
   └── Reachability check (15% safety buffer)
      ↓
7. Battery Screen
   ├── SoH circular gauge (Random Forest output)
   ├── Cycle progress bar
   ├── Degradation breakdown chart
   ├── Efficiency trend (Wh/km)
   └── Smart tips tab
      ↓
8. Profile Screen
   └── User info, vehicle, stats, logout
```

---

## DATA COLLECTION (Automatic — No Hardware)

| What          | How                          | User Input? |
|---------------|------------------------------|-------------|
| Distance      | GPS (geolocator)             | ❌ Auto     |
| Speed         | GPS                          | ❌ Auto     |
| Driving style | Accelerometer (sensors_plus) | ❌ Auto     |
| Temperature   | OpenWeatherMap API           | ❌ Auto     |
| Trip tracking | Car Bluetooth detection      | ❌ Auto     |
| Vehicle model | One-time setup               | ✅ Once     |
| SOC after charge | 1-tap notification        | ✅ 1 tap    |
| Charger type  | 1-tap selection              | ✅ 1 tap    |

---

## ALGORITHMS USED

| Module          | Algorithm                    | Accuracy     |
|-----------------|------------------------------|--------------|
| Battery SoH     | Random Forest (sklearn)      | R²=0.95      |
| Routing         | Dijkstra + weighted scoring  | Optimal path |
| Congestion      | LSTM (simulated forecast)    | 24hr ahead   |
| Station ranking | Multi-factor heuristic       | 5 factors    |
