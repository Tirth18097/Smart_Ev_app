from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from database import get_connection
from auth_utils import get_current_user_id
from services.battery_service import BatteryService

router = APIRouter()
svc = BatteryService()

class ChargeLog(BaseModel):
    soc_before: float; soc_after: float; charger_type: str
    location_lat: float = 19.0760; location_lng: float = 72.8777

@router.post("/log")
def log_charge(req: ChargeLog, uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT id,battery_kwh FROM vehicles WHERE user_id=? ORDER BY id DESC LIMIT 1", (uid,))
    v = c.fetchone()
    if not v: conn.close(); raise HTTPException(404, "No vehicle")
    energy = round((req.soc_after - req.soc_before) / 100 * v["battery_kwh"], 3)
    c.execute("""INSERT INTO charge_sessions
        (user_id,vehicle_id,soc_before,soc_after,charger_type,energy_added_kwh,location_lat,location_lng)
        VALUES (?,?,?,?,?,?,?,?)""",
        (uid, v["id"], req.soc_before, req.soc_after, req.charger_type,
         energy, req.location_lat, req.location_lng))
    c.execute("UPDATE vehicles SET last_known_soc=? WHERE id=?", (req.soc_after, v["id"]))
    conn.commit(); conn.close()
    return {"message": "Charge session logged", "energy_added_kwh": energy,
            "cycle_added": round((req.soc_after - req.soc_before) / 100, 3)}

@router.get("/health")
def battery_health(uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM vehicles WHERE user_id=? ORDER BY id DESC LIMIT 1", (uid,))
    v = c.fetchone()
    if not v: conn.close(); raise HTTPException(404, "No vehicle found")
    c.execute("SELECT * FROM trips WHERE user_id=? ORDER BY id DESC", (uid,))
    trips = [dict(r) for r in c.fetchall()]
    c.execute("SELECT * FROM charge_sessions WHERE user_id=? ORDER BY id DESC", (uid,))
    charges = [dict(r) for r in c.fetchall()]
    conn.close()
    return svc.calculate_health(dict(v), trips, charges)

@router.get("/sessions")
def sessions(uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM charge_sessions WHERE user_id=? ORDER BY id DESC LIMIT 20", (uid,))
    rows = [dict(r) for r in c.fetchall()]; conn.close()
    return {"sessions": rows, "count": len(rows)}

@router.get("/tips")
def tips(uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM vehicles WHERE user_id=? ORDER BY id DESC LIMIT 1", (uid,))
    v = c.fetchone()
    c.execute("SELECT * FROM trips WHERE user_id=? ORDER BY id DESC", (uid,))
    trips = [dict(r) for r in c.fetchall()]
    c.execute("SELECT * FROM charge_sessions WHERE user_id=? ORDER BY id DESC", (uid,))
    charges = [dict(r) for r in c.fetchall()]
    conn.close()
    if not v: return {"tips": ["Set up your vehicle to get personalized tips."]}
    health = svc.calculate_health(dict(v), trips, charges)
    tips_list = []
    if health["fast_charge_ratio"] > 30:
        tips_list.append("⚡ Reduce DC fast charging. Use AC slow charging when possible to extend battery life.")
    if health["overcharge_count"] > 2:
        tips_list.append("🔋 Avoid charging above 80% regularly. This reduces long-term capacity loss.")
    if health["deep_discharge_count"] > 1:
        tips_list.append("⚠️ Don't let battery drop below 20%. Deep discharges accelerate degradation.")
    if health["avg_driving_score"] < 70:
        tips_list.append("🚗 Smoother acceleration and braking improves battery life and range.")
    if health["soh_percent"] < 80:
        tips_list.append("🔧 Battery health below 80%. Consider a professional battery diagnostic.")
    if not tips_list:
        tips_list.append("✅ Great battery habits! Keep charging between 20-80% for best longevity.")
    return {"tips": tips_list, "soh": health["soh_percent"]}
