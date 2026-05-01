from fastapi import APIRouter, Depends, Query, HTTPException
from database import get_connection
from auth_utils import get_current_user_id
from services.routing_service import RoutingService

router = APIRouter()
svc = RoutingService()

@router.get("/best-stations")
def best_stations(
    lat: float = Query(...), lng: float = Query(...),
    soc: float = Query(..., description="Current battery % 0-100"),
    uid: int = Depends(get_current_user_id)
):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM vehicles WHERE user_id=? ORDER BY id DESC LIMIT 1", (uid,))
    v = c.fetchone()
    if not v: conn.close(); raise HTTPException(404, "No vehicle. Please complete setup.")
    c.execute("SELECT * FROM stations WHERE is_operational=1")
    stations_raw = c.fetchall(); conn.close()
    stations = []
    for s in stations_raw:
        sd = dict(s)
        sd["latitude"] = sd["lat"]; sd["longitude"] = sd["lng"]
        sd["congestion_score"] = round(1-(sd["available_slots"]/max(sd["total_slots"],1)),2)
        stations.append(sd)
    result = svc.find_best_stations(lat, lng, soc, dict(v), stations)
    return result

@router.get("/route-to-station")
def route_to_station(
    from_lat: float = Query(...), from_lng: float = Query(...),
    to_lat: float = Query(...), to_lng: float = Query(...),
    soc: float = Query(...), uid: int = Depends(get_current_user_id)
):
    conn = get_connection(); c = conn.cursor()
    c.execute("SELECT * FROM vehicles WHERE user_id=? ORDER BY id DESC LIMIT 1",(uid,))
    v = c.fetchone(); conn.close()
    if not v: raise HTTPException(404, "No vehicle")
    dist = svc.haversine(from_lat, from_lng, to_lat, to_lng)
    rated = v["rated_range_km"]; kwh = v["battery_kwh"]
    energy_needed = (dist / rated) * kwh
    soc_needed = (dist / rated) * 100 * 1.15  # 15% buffer
    soc_on_arrival = max(0, soc - soc_needed)
    can_reach = soc >= soc_needed
    return {
        "distance_km": round(dist, 2),
        "travel_minutes": int((dist/35)*60),
        "energy_needed_kwh": round(energy_needed, 2),
        "soc_needed_percent": round(soc_needed, 1),
        "soc_on_arrival": round(soc_on_arrival, 1),
        "can_reach": can_reach,
        "range_remaining_km": round((soc/100)*rated, 1),
        "warning": None if can_reach else f"Insufficient charge. Need {round(soc_needed,1)}% but have {soc}%"
    }
