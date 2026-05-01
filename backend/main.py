from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager
from database import init_db
from routers import auth, vehicle, battery, stations, routing

@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    yield

app = FastAPI(title="Smart EV API", version="2.0.0", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"])

app.include_router(auth.router,     prefix="/auth",     tags=["Auth"])
app.include_router(vehicle.router,  prefix="/vehicle",  tags=["Vehicle"])
app.include_router(battery.router,  prefix="/battery",  tags=["Battery"])
app.include_router(stations.router, prefix="/stations", tags=["Stations"])
app.include_router(routing.router,  prefix="/routing",  tags=["Routing"])

@app.get("/")
def root(): return {"message": "Smart EV API v2.0", "status": "running"}
@app.get("/health")
def health(): return {"status": "healthy"}
