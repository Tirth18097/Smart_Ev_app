from fastapi import APIRouter, Depends, Query
from database import get_connection
from auth_utils import get_current_user_id
import math, random

router = APIRouter()

def haversine(lat1,lng1,lat2,lng2):
    R=6371; dlat=math.radians(lat2-lat1); dlng=math.radians(lng2-lng1)
    a=math.sin(dlat/2)**2+math.cos(math.radians(lat1))*math.cos(math.radians(lat2))*math.sin(dlng/2)**2
    return R*2*math.asin(math.sqrt(a))

@router.get("/all")
def all_stations(uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM stations WHERE is_operational=1")
    rows = [dict(r) for r in c.fetchall()]; conn.close()
    for s in rows:
        s["charger_types_list"] = s["charger_types"].split(",")
        s["congestion"] = round(1 - (s["available_slots"] / max(s["total_slots"],1)), 2)
    return {"stations": rows, "count": len(rows)}

@router.get("/nearby")
def nearby(lat: float=Query(...), lng: float=Query(...),
           radius_km: float=Query(25), uid: int=Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM stations WHERE is_operational=1")
    rows = [dict(r) for r in c.fetchall()]; conn.close()
    result = []
    for s in rows:
        d = haversine(lat, lng, s["lat"], s["lng"])
        if d <= radius_km:
            s["distance_km"] = round(d, 2)
            s["charger_types_list"] = s["charger_types"].split(",")
            s["congestion"] = round(1 - (s["available_slots"]/max(s["total_slots"],1)), 2)
            s["travel_minutes"] = int((d/35)*60)
            result.append(s)
    result.sort(key=lambda x: x["distance_km"])
    return {"stations": result, "count": len(result)}

@router.get("/{station_id}")
def station_detail(station_id: int, uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM stations WHERE id=?", (station_id,))
    s = c.fetchone(); conn.close()
    if not s: return {"error": "Not found"}
    sd = dict(s)
    sd["charger_types_list"] = sd["charger_types"].split(",")
    sd["congestion"] = round(1-(sd["available_slots"]/max(sd["total_slots"],1)),2)
    # Simulate 24hr congestion forecast
    hours = []
    for h in range(24):
        base = 0.2
        if 7<=h<=9 or 17<=h<=20: base=0.85
        elif 10<=h<=16: base=0.55
        elif 22<=h or h<=5: base=0.10
        hours.append(round(base + random.uniform(-0.05,0.05), 2))
    sd["hourly_congestion"] = hours
    return sd

@router.post("/{station_id}/refresh")
def refresh_slots(station_id: int, uid: int = Depends(get_current_user_id)):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT total_slots FROM stations WHERE id=?", (station_id,))
    s = c.fetchone()
    if not s: conn.close(); return {"error": "Not found"}
    avail = random.randint(0, s["total_slots"])
    c.execute("UPDATE stations SET available_slots=? WHERE id=?", (avail, station_id))
    conn.commit(); conn.close()
    return {"available_slots": avail, "message": "Slots refreshed"}
