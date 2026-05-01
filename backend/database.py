import sqlite3, os

DB_PATH = os.path.join(os.path.dirname(__file__), "ev_smart.db")

def get_connection():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn

def init_db():
    conn = get_connection()
    c = conn.cursor()
    c.execute("""CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL, email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        created_at TEXT DEFAULT (datetime('now')))""")
    c.execute("""CREATE TABLE IF NOT EXISTS vehicles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL, brand TEXT NOT NULL, model TEXT NOT NULL,
        battery_kwh REAL NOT NULL, rated_range_km REAL NOT NULL,
        purchase_date TEXT NOT NULL, start_odometer REAL NOT NULL,
        current_odometer REAL NOT NULL, initial_soc REAL DEFAULT 80.0,
        last_known_soc REAL DEFAULT 80.0,
        car_bluetooth_name TEXT,
        FOREIGN KEY (user_id) REFERENCES users(id))""")
    c.execute("""CREATE TABLE IF NOT EXISTS trips (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL, vehicle_id INTEGER NOT NULL,
        start_time TEXT, end_time TEXT,
        distance_km REAL DEFAULT 0, avg_speed_kmh REAL DEFAULT 0,
        driving_score REAL DEFAULT 100, avg_temperature REAL DEFAULT 28,
        soc_start REAL, soc_end REAL, energy_consumed_kwh REAL DEFAULT 0,
        FOREIGN KEY (user_id) REFERENCES users(id))""")
    c.execute("""CREATE TABLE IF NOT EXISTS charge_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL, vehicle_id INTEGER NOT NULL,
        date TEXT DEFAULT (datetime('now')),
        soc_before REAL NOT NULL, soc_after REAL NOT NULL,
        charger_type TEXT NOT NULL, energy_added_kwh REAL,
        location_lat REAL, location_lng REAL,
        FOREIGN KEY (user_id) REFERENCES users(id))""")
    c.execute("""CREATE TABLE IF NOT EXISTS stations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL, address TEXT,
        lat REAL NOT NULL, lng REAL NOT NULL,
        total_slots INTEGER DEFAULT 4, available_slots INTEGER DEFAULT 4,
        charger_types TEXT DEFAULT 'AC_slow,AC_fast',
        price_per_kwh REAL DEFAULT 12.0,
        green_score REAL DEFAULT 70.0,
        rating REAL DEFAULT 4.0, is_operational INTEGER DEFAULT 1)""")
    conn.commit()
    _seed_stations(c, conn)
    conn.close()
    print("DB initialized")

def _seed_stations(c, conn):
    c.execute("SELECT COUNT(*) FROM stations")
    if c.fetchone()[0] > 0: return
    stations = [
        ("Tata Power EV Hub - Bandra","Linking Rd, Bandra West",19.0596,72.8295,6,4,"AC_slow,AC_fast,DC_fast",14.0,85.0,4.5),
        ("EESL Station - Andheri","Andheri West, Mumbai",19.1197,72.8464,8,6,"AC_slow,AC_fast",12.0,72.0,4.2),
        ("Ather Grid - Powai","Hiranandani, Powai",19.1176,72.9060,4,2,"AC_fast,DC_fast",15.0,90.0,4.7),
        ("ChargeZone - BKC","Bandra Kurla Complex",19.0659,72.8684,10,7,"AC_slow,AC_fast,DC_fast",13.5,78.0,4.3),
        ("MG Motors Charging - Thane","Thane West",19.2183,72.9781,5,3,"AC_fast,DC_fast",13.0,80.0,4.1),
        ("Nexon EV Station - Navi Mumbai","Vashi, Navi Mumbai",19.0754,73.0055,6,5,"AC_slow,AC_fast",11.5,75.0,4.0),
        ("Fortum Charge - Lower Parel","Lower Parel, Mumbai",18.9974,72.8319,8,3,"AC_fast,DC_fast",14.5,88.0,4.6),
        ("Magenta ChargeGrid - Kurla","LBS Marg, Kurla",19.0728,72.8826,4,4,"AC_slow,AC_fast",12.5,70.0,3.9),
    ]
    c.executemany("INSERT INTO stations (name,address,lat,lng,total_slots,available_slots,charger_types,price_per_kwh,green_score,rating) VALUES (?,?,?,?,?,?,?,?,?,?)", stations)
    conn.commit()
