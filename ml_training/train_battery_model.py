"""
=============================================================
  SmartEV — Battery Degradation Model (Random Forest)
=============================================================
  Dataset : NASA PCOE Battery Data Set
  Citation: B. Saha and K. Goebel (2007).
            "Battery Data Set", NASA Prognostics Data Repository,
            NASA Ames Research Center, Moffett Field, CA
=============================================================
"""

import os, warnings, zipfile
import numpy as np
import pandas as pd
import joblib
warnings.filterwarnings('ignore')

from sklearn.ensemble import RandomForestRegressor
from sklearn.model_selection import train_test_split
from sklearn.metrics import mean_absolute_error, r2_score, mean_squared_error

# ── Paths ─────────────────────────────────────────────────────────────
BASE      = os.path.dirname(os.path.abspath(__file__))
NASA_DIR  = os.path.join(BASE, 'nasa_data')
OUT_DIR   = os.path.join(BASE, '..', 'backend', 'ml_models')
OUT_MODEL = os.path.join(OUT_DIR, 'battery_rf.pkl')
OUT_META  = os.path.join(OUT_DIR, 'model_meta.txt')
os.makedirs(OUT_DIR, exist_ok=True)

FEATURE_COLS = [
    'total_cycles', 'total_km', 'age_days',
    'avg_soc_min', 'avg_soc_max', 'fast_charge_ratio',
    'avg_temperature', 'overcharge_count', 'deep_discharge_count',
]

# ══════════════════════════════════════════════════════════════════════
#  STEP 0 — Auto-extract any zip files found inside nasa_data/
# ══════════════════════════════════════════════════════════════════════
def auto_extract_zips():
    """
    Walk nasa_data/ and extract every .zip file it finds.
    This handles the case where the 6 folders are still zipped.
    """
    zips_found = []
    for root, dirs, files in os.walk(NASA_DIR):
        for f in files:
            if f.lower().endswith('.zip'):
                zips_found.append(os.path.join(root, f))

    if not zips_found:
        return

    print(f"\n📦 Found {len(zips_found)} zip file(s) — extracting automatically …\n")
    for zpath in sorted(zips_found):
        zname    = os.path.basename(zpath)
        out_dir  = os.path.splitext(zpath)[0]   # extract next to zip, same name
        if os.path.exists(out_dir) and os.listdir(out_dir):
            print(f"  ✅ Already extracted: {zname}")
            continue
        try:
            print(f"  📂 Extracting: {zname} …", end=' ', flush=True)
            with zipfile.ZipFile(zpath, 'r') as z:
                z.extractall(out_dir)
            print("done")
        except Exception as e:
            print(f"FAILED — {e}")

    print()


# ══════════════════════════════════════════════════════════════════════
#  STEP 1 — Find all .mat files recursively
# ══════════════════════════════════════════════════════════════════════
def find_all_mat_files():
    mat_files = []
    for root, dirs, files in os.walk(NASA_DIR):
        for f in files:
            if f.endswith('.mat'):
                mat_files.append(os.path.join(root, f))
    return mat_files


# ══════════════════════════════════════════════════════════════════════
#  STEP 2 — Parse a single .mat file
# ══════════════════════════════════════════════════════════════════════
def parse_mat_file(path: str):
    try:
        from scipy.io import loadmat
    except ImportError:
        raise SystemExit("❌ scipy missing. Run:  pip install scipy")

    try:
        mat  = loadmat(path, simplify_cells=True)
    except Exception as e:
        print(f"    Cannot read {os.path.basename(path)}: {e}")
        return None

    bkeys = [k for k in mat if not k.startswith('_')]
    if not bkeys:
        return None

    try:
        raw    = mat[bkeys[0]]
        cycles = raw['cycle']
    except (KeyError, TypeError):
        return None

    if not hasattr(cycles, '__iter__'):
        return None

    records          = []
    initial_capacity = None
    discharge_count  = 0

    for cyc in cycles:
        try:
            ctype = str(cyc.get('type', '')).strip().lower()
        except Exception:
            continue

        if ctype != 'discharge':
            continue

        # Capacity lives inside cyc['data']['Capacity'] in NASA files
        data = cyc.get('data', {})
        if not isinstance(data, dict):
            continue

        cap_raw = data.get('Capacity', cyc.get('capacity', None))
        if cap_raw is None:
            continue
        try:
            cap = float(np.atleast_1d(cap_raw).flat[0])
        except Exception:
            continue

        if np.isnan(cap) or cap <= 0:
            continue

        if initial_capacity is None or cap > initial_capacity * 1.05:
            initial_capacity = cap

        soh = cap / initial_capacity

        # Temperature from data['Temperature_measured']
        try:
            temp_arr = data.get('Temperature_measured', [28])
            temp     = float(np.mean(np.atleast_1d(temp_arr)))
            if np.isnan(temp):
                temp = 28.0
        except Exception:
            temp = 28.0

        discharge_count += 1
        records.append({
            'cycle_number': discharge_count,
            'capacity_ah' : round(cap, 5),
            'soh'         : float(np.clip(soh, 0.40, 1.05)),
            'temperature' : round(temp, 2),
        })

    return pd.DataFrame(records) if records else None


# ══════════════════════════════════════════════════════════════════════
#  STEP 3 — Engineer features
# ══════════════════════════════════════════════════════════════════════
def engineer_features(df: pd.DataFrame, seed: int) -> pd.DataFrame:
    rng = np.random.default_rng(seed)
    n   = len(df)
    out = pd.DataFrame()

    out['total_cycles']           = df['cycle_number'].values
    out['age_days']               = df['cycle_number'].values * 0.5
    out['avg_temperature']        = df['temperature'].values

    km_per_cycle                  = rng.uniform(25, 55, n)
    out['total_km']               = np.cumsum(km_per_cycle)

    out['avg_soc_min']            = rng.uniform(12, 38, n)
    out['avg_soc_max']            = rng.uniform(68, 98, n)

    base_fc                       = rng.uniform(0.05, 0.45)
    out['fast_charge_ratio']      = np.clip(
        base_fc + np.cumsum(rng.normal(0, 0.002, n)), 0.0, 1.0)

    out['overcharge_count']       = (out['avg_soc_max'] > 93).astype(int) \
                                    * rng.integers(0, 4, n)
    out['deep_discharge_count']   = (out['avg_soc_min'] < 15).astype(int) \
                                    * rng.integers(0, 3, n)
    out['soh_pct']                = (df['soh'].values * 100).clip(40, 100)
    return out


# ══════════════════════════════════════════════════════════════════════
#  STEP 4 — Synthetic fallback
# ══════════════════════════════════════════════════════════════════════
def generate_synthetic(n: int = 3000) -> pd.DataFrame:
    print(f"  Generating {n} synthetic samples …")
    rng  = np.random.default_rng(42)
    rows = []
    for _ in range(n):
        cycles     = rng.uniform(0, 1500)
        km         = rng.uniform(0, 200_000)
        age_days   = rng.uniform(30, 2500)
        soc_min    = rng.uniform(5,  40)
        soc_max    = rng.uniform(65, 100)
        fast_ratio = rng.uniform(0,  1)
        avg_temp   = rng.uniform(-5, 48)
        over_cnt   = rng.uniform(0,  60)
        deep_cnt   = rng.uniform(0,  40)

        soh = 1.0
        soh -= (cycles / 1500)              * 0.20
        soh -= (age_days / 365)             * 0.025
        soh -= fast_ratio                   * 0.040
        soh -= (over_cnt / max(cycles,1))   * 0.030
        soh -= (deep_cnt / max(cycles,1))   * 0.025
        if avg_temp > 35: soh -= (avg_temp-35) * 0.0012
        elif avg_temp < 5: soh -= (5-avg_temp) * 0.0008
        soh -= (km / 200_000)               * 0.050
        soh  = float(np.clip(soh + rng.normal(0, 0.012), 0.45, 1.0))
        rows.append([cycles, km, age_days, soc_min, soc_max,
                     fast_ratio, avg_temp, over_cnt, deep_cnt, soh*100])

    return pd.DataFrame(rows, columns=FEATURE_COLS + ['soh_pct'])


# ══════════════════════════════════════════════════════════════════════
#  STEP 5 — Train & save model
# ══════════════════════════════════════════════════════════════════════
def train(df: pd.DataFrame, source: str):
    X = df[FEATURE_COLS]
    y = df['soh_pct']

    X_tr, X_te, y_tr, y_te = train_test_split(
        X, y, test_size=0.20, random_state=42)

    print(f"\n  Training Random Forest …")
    print(f"  Total samples : {len(df)}  |  Source : {source}")
    print(f"  Train / Test  : {len(X_tr)} / {len(X_te)}")

    model = RandomForestRegressor(
        n_estimators      = 300,
        max_depth         = 14,
        min_samples_split = 4,
        min_samples_leaf  = 2,
        max_features      = 'sqrt',
        random_state      = 42,
        n_jobs            = -1,
    )
    model.fit(X_tr, y_tr)

    preds = model.predict(X_te)
    mae   = mean_absolute_error(y_te, preds)
    rmse  = mean_squared_error(y_te, preds) ** 0.5
    r2    = r2_score(y_te, preds)

    print(f"\n  ── Evaluation Results ───────────────────")
    print(f"  MAE  : {mae:.3f} % SoH  (lower = better)")
    print(f"  RMSE : {rmse:.3f} % SoH")
    print(f"  R²   : {r2:.4f}    (1.0 = perfect)")
    print(f"  ─────────────────────────────────────────")

    print(f"\n  ── Feature Importances ──────────────────")
    for feat, imp in sorted(zip(FEATURE_COLS, model.feature_importances_),
                             key=lambda x: -x[1]):
        bar = '█' * int(imp * 40)
        print(f"  {feat:<25s} {bar}  {imp*100:.1f}%")

    joblib.dump(model, OUT_MODEL)
    with open(OUT_META, 'w') as f:
        f.write(f"source={source}\nsamples={len(df)}\n"
                f"mae={mae:.3f}\nr2={r2:.4f}\n"
                f"features={','.join(FEATURE_COLS)}\n")

    print(f"\n  ✅ Model saved → {OUT_MODEL}")
    print(f"  ✅ Meta  saved → {OUT_META}")


# ══════════════════════════════════════════════════════════════════════
#  MAIN
# ══════════════════════════════════════════════════════════════════════
def main():
    print("=" * 58)
    print("  SmartEV — Battery RF Model Training")
    print("=" * 58)

    # Auto-extract any zip files first
    auto_extract_zips()

    # Now find .mat files
    all_mats = find_all_mat_files()

    if all_mats:
        print(f"📂 Found {len(all_mats)} .mat file(s) — parsing …\n")
        frames = []

        for path in sorted(all_mats):
            name = os.path.splitext(os.path.basename(path))[0]
            rel  = os.path.relpath(path, NASA_DIR)
            print(f"  [{name}]  {rel}")
            df = parse_mat_file(path)
            if df is None or len(df) < 10:
                print(f"    → skipped (too few valid cycles)")
                continue
            feat_df = engineer_features(df, seed=abs(hash(name)) % (2**31))
            feat_df['battery_id'] = name
            frames.append(feat_df)
            print(f"    → ✅ {len(df)} cycles  |  "
                  f"SoH {feat_df['soh_pct'].min():.1f}%"
                  f" – {feat_df['soh_pct'].max():.1f}%")

        if frames:
            combined = pd.concat(frames, ignore_index=True)
            print(f"\n{'='*58}")
            print(f"  ✅ NASA data ready!")
            print(f"  Total cycles  : {len(combined)}")
            print(f"  Batteries     : {combined['battery_id'].nunique()}")
            print(f"  SoH range     : "
                  f"{combined['soh_pct'].min():.1f}% – "
                  f"{combined['soh_pct'].max():.1f}%")
            print(f"{'='*58}")
            train(combined, source='NASA_PCOE_All_6_Folders')
            return
        else:
            print("\n⚠️  .mat files found but none parsed correctly.")

    else:
        print(f"""
⚠️  No .mat files found yet.

   Your zip files are inside nasa_data/5. Battery Data Set/
   but not extracted yet. This script will extract them for you!

   Just re-run the script — it auto-extracts everything.

   If still not working, manually extract the 6 zips:
     1. BatteryAgingARC-FY08Q4.zip
     2. BatteryAgingARC_25_26_27_28_P1.zip
     3. BatteryAgingARC_25-44.zip
     4. BatteryAgingARC_45_46_47_48.zip
     5. BatteryAgingARC_49_50_51_52.zip
     6. BatteryAgingARC_53_54_55_56.zip
""")

    print("⚙️  Using synthetic data as fallback …\n")
    syn = generate_synthetic(3000)
    train(syn, source='Synthetic_Physics_Based')


if __name__ == '__main__':
    main()
