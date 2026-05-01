from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from typing import Optional
from database import get_connection
from auth_utils import get_current_user_id

router = APIRouter()

EV_MODELS = {
    "Tata Nexon EV (40.5 kWh)":  {"battery_kwh": 40.5, "range_km": 312},
    "Tata Nexon EV Max (60 kWh)":{"battery_kwh": 60.0, "range_km": 437},
    "Tata Tiago EV (24 kWh)":    {"battery_kwh": 24.0, "range_km": 315},
    "MG ZS EV (50.3 kWh)":       {"battery_kwh": 50.3, "range_km": 461},
    "Ather 450X":                 {"battery_kwh": 3.7,  "range_km": 146},
    "Ola S1 Pro":                 {"battery_kwh": 4.0,  "range_km": 181},
    "Hyundai IONIQ 5":            {"battery_kwh": 72.6, "range_km": 631},
    "BYD Atto 3":                 {"battery_kwh": 60.5, "range_km": 521},
}

class VehicleCreate(BaseModel):
    brand: str; model: str; battery_kwh: float; rated_range_km: float
    purchase_date: str; start_odometer: float
    initial_soc: float = 80.0; car_bluetooth_name: Optional[str] = None

class TripLog(BaseModel):
    distance_km: float; avg_speed_kmh: float; driving_score: float
    avg_temperature: float; soc_start: float; soc_end: float

@router.get("/models")
def get_models(): return {"models": EV_MODELS}

@router.post("/setup")
def setup(v: VehicleCreate, uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("""INSERT INTO vehicles
        (user_id,brand,model,battery_kwh,rated_range_km,purchase_date,
         start_odometer,current_odometer,initial_soc,last_known_soc,car_bluetooth_name)
        VALUES (?,?,?,?,?,?,?,?,?,?,?)""",
        (uid, v.brand, v.model, v.battery_kwh, v.rated_range_km,
         v.purchase_date, v.start_odometer, v.start_odometer,
         v.initial_soc, v.initial_soc, v.car_bluetooth_name))
    conn.commit(); vid = c.lastrowid; conn.close()
    return {"message": "Vehicle setup complete", "vehicle_id": vid}

@router.get("/my")
def my_vehicle(uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM vehicles WHERE user_id=? ORDER BY id DESC LIMIT 1", (uid,))
    v = c.fetchone(); conn.close()
    if not v: raise HTTPException(404, "No vehicle found. Please set up your vehicle.")
    return dict(v)

@router.post("/trip/log")
def log_trip(t: TripLog, uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT id,battery_kwh,rated_range_km FROM vehicles WHERE user_id=? ORDER BY id DESC LIMIT 1", (uid,))
    v = c.fetchone()
    if not v: conn.close(); raise HTTPException(404, "No vehicle")
    kwh_used = round((t.soc_start - t.soc_end) / 100 * v["battery_kwh"], 3)
    c.execute("""INSERT INTO trips
        (user_id,vehicle_id,start_time,end_time,distance_km,avg_speed_kmh,
         driving_score,avg_temperature,soc_start,soc_end,energy_consumed_kwh)
        VALUES (datetime('now'),datetime('now'),?,?,?,?,?,?,?,?,?)""",
        (uid, v["id"], t.distance_km, t.avg_speed_kmh, t.driving_score,
         t.avg_temperature, t.soc_start, t.soc_end, kwh_used))
    c.execute("UPDATE vehicles SET current_odometer=current_odometer+?, last_known_soc=? WHERE id=?",
              (t.distance_km, t.soc_end, v["id"]))
    conn.commit(); conn.close()
    return {"message": "Trip logged", "energy_kwh": kwh_used}

@router.get("/trips")
def trips(uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM trips WHERE user_id=? ORDER BY id DESC LIMIT 30", (uid,))
    rows = [dict(r) for r in c.fetchall()]; conn.close()
    return {"trips": rows, "count": len(rows)}
