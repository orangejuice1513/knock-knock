"""
CozyHome Backend Server
========================
FastAPI server that bridges MQTT sensor data → SQLite → REST API.

Dependencies:
    pip install fastapi uvicorn paho-mqtt aiosqlite

MQTT Topics (published by ESP32s):
    home/bed1/occupancy     → "Occupied" | "Empty"
    home/bed2/occupancy     → "Occupied" | "Empty"
    home/desk/occupancy     → "Occupied" | "Empty"
    home/door/state         → "Open"     | "Closed"

Run:
    python server.py

The REST API will be available at http://<your-server-ip>:8000
"""

import asyncio
import json
import logging
import os
import sqlite3
import threading
from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone
from typing import Optional

import paho.mqtt.client as mqtt
import aiosqlite
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

# ─────────────────────────────────────────────
# Configuration — edit these for your network
# ─────────────────────────────────────────────
MQTT_BROKER_HOST = "127.0.0.1"  # ← Your MQTT broker IP 
MQTT_BROKER_PORT = 1883
MQTT_USERNAME    = ""                 # Leave empty if no auth
MQTT_PASSWORD    = ""
DB_PATH          = "cozyhome.db"

# Map MQTT topics → sensor zone IDs used throughout the app
TOPIC_MAP = {
    "home/bed1/occupancy": "bed1",
    "home/bed2/occupancy": "bed2",
    "home/desk/occupancy": "desk",
    "home/door/state":     "door",
}

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
log = logging.getLogger("cozyhome")

# ─────────────────────────────────────────────
# Database helpers (sync, called from MQTT thread)
# ─────────────────────────────────────────────

def db_init():
    """Create tables if they don't exist."""
    with sqlite3.connect(DB_PATH) as conn:
        conn.execute("""
            CREATE TABLE IF NOT EXISTS sensor_events (
                id         INTEGER PRIMARY KEY AUTOINCREMENT,
                zone       TEXT    NOT NULL,
                state      TEXT    NOT NULL,
                timestamp  TEXT    NOT NULL   -- ISO-8601 UTC
            )
        """)
        conn.execute("""
            CREATE INDEX IF NOT EXISTS idx_zone_ts
            ON sensor_events (zone, timestamp DESC)
        """)
        conn.commit()
    log.info("Database initialised at %s", DB_PATH)


def db_insert_event(zone: str, state: str):
    """Insert a new sensor event (called from the MQTT thread)."""
    ts = datetime.now(timezone.utc).isoformat()
    with sqlite3.connect(DB_PATH) as conn:
        conn.execute(
            "INSERT INTO sensor_events (zone, state, timestamp) VALUES (?, ?, ?)",
            (zone, state, ts)
        )
        conn.commit()
    log.info("Event saved → zone=%s state=%s ts=%s", zone, state, ts)


def db_get_current_states() -> dict:
    """Return the latest state for every known zone."""
    zones = list(set(TOPIC_MAP.values()))
    states = {}
    with sqlite3.connect(DB_PATH) as conn:
        for zone in zones:
            row = conn.execute(
                "SELECT state, timestamp FROM sensor_events "
                "WHERE zone = ? ORDER BY timestamp DESC LIMIT 1",
                (zone,)
            ).fetchone()
            if row:
                states[zone] = {"state": row[0], "last_updated": row[1]}
            else:
                # Default: nothing recorded yet
                default = "Empty" if zone != "door" else "Closed"
                states[zone] = {"state": default, "last_updated": None}
    return states


def db_get_history_48h() -> dict:
    """
    Return all events for each zone in the last 48 hours.
    Each event has {state, timestamp} so the iOS app can build intervals.
    """
    cutoff = (datetime.now(timezone.utc) - timedelta(hours=48)).isoformat()
    zones = list(set(TOPIC_MAP.values()))
    history = {}
    with sqlite3.connect(DB_PATH) as conn:
        for zone in zones:
            rows = conn.execute(
                "SELECT state, timestamp FROM sensor_events "
                "WHERE zone = ? AND timestamp >= ? ORDER BY timestamp ASC",
                (zone, cutoff)
            ).fetchall()
            history[zone] = [{"state": r[0], "timestamp": r[1]} for r in rows]
    return history

# ─────────────────────────────────────────────
# MQTT Client (runs in a background thread)
# ─────────────────────────────────────────────

def on_connect(client, userdata, flags, rc):
    if rc == 0:
        log.info("MQTT connected to %s:%d", MQTT_BROKER_HOST, MQTT_BROKER_PORT)
        for topic in TOPIC_MAP:
            client.subscribe(topic)
            log.info("Subscribed to %s", topic)
    else:
        log.error("MQTT connection failed, rc=%d", rc)


def on_message(client, userdata, msg):
    topic   = msg.topic
    payload = msg.payload.decode("utf-8").strip()
    zone    = TOPIC_MAP.get(topic)
    if zone is None:
        log.warning("Received message on unknown topic: %s", topic)
        return
    db_insert_event(zone, payload)


def start_mqtt_client():
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION1, client_id="cozyhome-server")
    if MQTT_USERNAME:
        client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD)
    client.on_connect = on_connect
    client.on_message = on_message
    try:
        client.connect(MQTT_BROKER_HOST, MQTT_BROKER_PORT, keepalive=60)
        client.loop_forever()   # Blocking — runs in its own thread
    except Exception as e:
        log.error("MQTT thread error: %s", e)

# ─────────────────────────────────────────────
# FastAPI Application
# ─────────────────────────────────────────────

@asynccontextmanager
async def lifespan(app: FastAPI):
    """Startup: init DB, start MQTT thread. Shutdown: nothing extra needed."""
    db_init()
    mqtt_thread = threading.Thread(target=start_mqtt_client, daemon=True, name="mqtt")
    mqtt_thread.start()
    log.info("MQTT background thread started.")
    yield
    log.info("Server shutting down.")


app = FastAPI(title="CozyHome API", version="1.0.0", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],   # Lock this down in production
    allow_methods=["GET"],
    allow_headers=["*"],
)


@app.get("/api/status")
def get_status():
    """
    Primary endpoint consumed by the iOS app.

    Returns:
        {
          "current": {
            "bed1": {"state": "Occupied", "last_updated": "2025-06-01T10:30:00+00:00"},
            "bed2": {...},
            "desk": {...},
            "door": {...}
          },
          "history_48h": {
            "bed1": [{"state": "Occupied", "timestamp": "..."}, ...],
            ...
          },
          "server_time": "2025-06-01T12:00:00+00:00"
        }
    """
    try:
        return {
            "current":     db_get_current_states(),
            "history_48h": db_get_history_48h(),
            "server_time": datetime.now(timezone.utc).isoformat(),
        }
    except Exception as e:
        log.error("Error in /api/status: %s", e)
        raise HTTPException(status_code=500, detail="Internal server error")


@app.get("/health")
def health():
    return {"status": "ok"}


# ─────────────────────────────────────────────
# Entry point
# ─────────────────────────────────────────────
if __name__ == "__main__":
    import uvicorn
    # 0.0.0.0 makes the server reachable from your iPhone on the same Wi-Fi
    uvicorn.run("server:app", host="0.0.0.0", port=8000, reload=False, log_level="info")
