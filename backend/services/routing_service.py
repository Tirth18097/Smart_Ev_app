import math, heapq
from typing import List, Dict

class RoutingService:
    def haversine(self, lat1, lng1, lat2, lng2):
        R = 6371
        dlat = math.radians(lat2 - lat1)
        dlng = math.radians(lng2 - lng1)
        a = (math.sin(dlat/2)**2
             + math.cos(math.radians(lat1))
             * math.cos(math.radians(lat2))
             * math.sin(dlng/2)**2)
        return R * 2 * math.asin(math.sqrt(a))

    def score_station(self, dist_km: float, station: Dict, soc: float, vehicle: Dict) -> Dict:
        avail       = station.get('available_slots', 0)
        total       = max(station.get('total_slots', 4), 1)
        congestion  = station.get('congestion_score', 0.5)
        price       = station.get('price_per_kwh', 12.0)
        green       = station.get('green_score', 70.0)

        # Wait time estimate (minutes)
        wait_ratio  = 0 if avail == total else (1 if avail == 0 else 1 - (avail / total))
        wait_min    = int(wait_ratio * 25)

        # Normalise inputs 0-1
        dist_norm   = min(dist_km / 50.0, 1.0)
        price_norm  = (price - 7.0) / 8.0          # ₹7-15 range
        green_norm  = 1 - (green / 100.0)           # lower green score = worse

        # Dijkstra-inspired weighted score (lower = better)
        score = (0.35 * dist_norm
                 + 0.28 * congestion
                 + 0.20 * wait_ratio
                 + 0.12 * price_norm
                 + 0.05 * green_norm)

        remaining_range = (soc / 100) * vehicle.get('rated_range_km', 300)
        reachable       = dist_km < remaining_range * 0.85   # 15% safety buffer
        travel_min      = int((dist_km / 35) * 60)           # 35 km/h avg city speed

        return {
            'score'          : round(score, 4),
            'reachable'      : reachable,
            'distance_km'    : round(dist_km, 2),
            'travel_minutes' : travel_min,
            'wait_minutes'   : wait_min,
            'total_minutes'  : travel_min + wait_min,
            'price_per_kwh'  : price,
            'available_slots': avail,
            'green_score'    : green,
            'congestion_score': round(congestion, 2),
        }

    def find_best_stations(self, lat: float, lng: float,
                           soc: float, vehicle: Dict,
                           stations: List[Dict]) -> Dict:
        heap = []
        for s in stations:
            dist = self.haversine(lat, lng, s['latitude'], s['longitude'])
            metrics = self.score_station(dist, s, soc, vehicle)
            heapq.heappush(heap, (metrics['score'], s['id'], s, metrics))

        ranked = []
        while heap:
            _, _, s, m = heapq.heappop(heap)
            ranked.append({**s, **m})

        reachable  = [s for s in ranked if s['reachable']]
        pool       = reachable if reachable else ranked

        best    = pool[0]
        fastest = min(pool, key=lambda x: x['total_minutes'])
        cheapest= min(pool, key=lambda x: x['price_per_kwh'])
        greenest= max(pool, key=lambda x: x['green_score'])

        return {
            'remaining_range_km': round((soc / 100) * vehicle.get('rated_range_km', 300), 1),
            'current_soc'       : soc,
            'total_stations'    : len(stations),
            'reachable_count'   : len(reachable),
            'best_overall'      : best,
            'fastest'           : fastest,
            'cheapest'          : cheapest,
            'greenest'          : greenest,
            'all_stations'      : ranked[:12],
        }
