import math, datetime, os, joblib
import numpy as np
from typing import List, Dict

MODEL_PATH = os.path.join(os.path.dirname(__file__), '..', 'ml_models', 'battery_rf.pkl')
_rf_model = None

def _load_model():
    global _rf_model
    if _rf_model is None and os.path.exists(MODEL_PATH):
        _rf_model = joblib.load(MODEL_PATH)
    return _rf_model

class BatteryService:
    def calculate_health(self, vehicle: Dict, trips: List[Dict], charges: List[Dict]) -> Dict:
        # ── Aggregate trip stats ──────────────────────────────────────
        trip_km      = sum(t.get('distance_km', 0) for t in trips)
        total_km     = trip_km + vehicle.get('start_odometer', 0)
        avg_temp     = sum(t.get('avg_temperature', 28) for t in trips) / max(len(trips), 1)
        avg_driving  = sum(t.get('driving_score', 85) for t in trips) / max(len(trips), 1)

        # ── Battery age ───────────────────────────────────────────────
        try:
            purchase_date = datetime.datetime.strptime(vehicle['purchase_date'], '%Y-%m-%d')
            age_days = (datetime.datetime.now() - purchase_date).days
        except Exception:
            age_days = 365

        # ── Charge session stats ──────────────────────────────────────
        total_cycles = fast_charge_count = overcharge_count = deep_discharge_count = 0.0
        avg_soc_min_sum = avg_soc_max_sum = 0.0
        for c in charges:
            delta = c.get('soc_after', 0) - c.get('soc_before', 0)
            if delta > 0:
                total_cycles += delta / 100.0
            ctype = (c.get('charger_type') or '').upper()
            if 'DC' in ctype or 'FAST' in ctype:
                fast_charge_count += 1
            if c.get('soc_after', 0) >= 95:
                overcharge_count += 1
            if c.get('soc_before', 100) <= 10:
                deep_discharge_count += 1
            avg_soc_min_sum += c.get('soc_before', 20)
            avg_soc_max_sum += c.get('soc_after',  80)

        total_charges    = max(len(charges), 1)
        fast_ratio       = fast_charge_count / total_charges
        avg_soc_min      = avg_soc_min_sum / total_charges
        avg_soc_max      = avg_soc_max_sum / total_charges
        max_cycles       = 1500

        # ── RF model prediction ───────────────────────────────────────
        model = _load_model()
        if model is not None:
            features = np.array([[
                total_cycles, total_km, age_days,
                avg_soc_min, avg_soc_max, fast_ratio,
                avg_temp, overcharge_count, deep_discharge_count
            ]])
            soh = float(np.clip(model.predict(features)[0], 0.50, 1.00))
        else:
            # Fallback formula if model not yet trained
            soh = 1.0
            soh -= (total_cycles / max_cycles) * 0.20
            soh -= (age_days / 365) * 0.025
            soh -= fast_ratio * 0.04
            soh -= (overcharge_count / total_charges) * 0.03
            soh -= (deep_discharge_count / total_charges) * 0.025
            if avg_temp > 35: soh -= (avg_temp - 35) * 0.001
            soh -= ((100 - avg_driving) / 100) * 0.02
            soh -= (total_km / 200000) * 0.05
            soh = max(0.50, min(1.0, soh))

        soh_pct = round(soh * 100, 1)

        # ── Derived values ────────────────────────────────────────────
        rated         = vehicle.get('rated_range_km', 300)
        current_range = round(rated * soh, 1)
        range_lost    = round(rated - current_range, 1)

        health_status = ('Excellent' if soh_pct >= 85 else
                         'Good'      if soh_pct >= 70 else
                         'Fair'      if soh_pct >= 55 else 'Poor')
        health_color  = ('#00E676' if soh_pct >= 85 else
                         '#FFD600' if soh_pct >= 70 else
                         '#FF6D00' if soh_pct >= 55 else '#FF1744')

        habit = (100
                 - fast_ratio * 25
                 - (overcharge_count / total_charges) * 20
                 - (deep_discharge_count / total_charges) * 30)
        habit_label = ('Excellent 🟢' if habit >= 75 else
                       'Good 🟡'      if habit >= 50 else
                       'Fair 🟠'      if habit >= 30 else 'Poor 🔴')

        monthly_deg = (1.0 - soh) / max(age_days / 30, 1)
        if monthly_deg > 0:
            years_left = round((soh - 0.70) / monthly_deg / 12, 1)
        else:
            years_left = 10.0
        years_left = max(0.0, years_left)

        # ── Degradation factor breakdown ──────────────────────────────
        deg_cycle    = round((total_cycles / max_cycles) * 0.20 * 100, 2)
        deg_calendar = round((age_days / 365) * 0.025 * 100, 2)
        deg_fast     = round(fast_ratio * 0.04 * 100, 2)
        deg_temp     = round(max(0, (avg_temp - 35) * 0.001) * 100, 2)
        deg_drive    = round(((100 - avg_driving) / 100) * 0.02 * 100, 2)

        return {
            'soh_percent'          : soh_pct,
            'health_status'        : health_status,
            'health_color'         : health_color,
            'model_used'           : 'Random Forest' if model else 'Formula',
            'total_cycles'         : int(total_cycles),
            'max_cycles'           : max_cycles,
            'cycles_remaining'     : int(max(0, max_cycles - total_cycles)),
            'cycle_percent_used'   : round((total_cycles / max_cycles) * 100, 1),
            'total_km'             : round(total_km, 1),
            'current_range_km'     : current_range,
            'original_range_km'    : rated,
            'range_lost_km'        : range_lost,
            'battery_age_days'     : age_days,
            'avg_temperature'      : round(avg_temp, 1),
            'fast_charge_ratio'    : round(fast_ratio * 100, 1),
            'overcharge_count'     : int(overcharge_count),
            'deep_discharge_count' : int(deep_discharge_count),
            'avg_driving_score'    : round(avg_driving, 1),
            'habit_score'          : round(max(0, habit), 1),
            'habit_label'          : habit_label,
            'years_remaining'      : years_left,
            'total_charges'        : total_charges,
            'degradation_factors'  : {
                'cycle_aging'       : deg_cycle,
                'calendar_aging'    : deg_calendar,
                'fast_charging'     : deg_fast,
                'temperature_stress': deg_temp,
                'driving_style'     : deg_drive,
            },
        }
