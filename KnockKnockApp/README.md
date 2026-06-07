# CozyHome 🌙

A smart-home occupancy tracker with a Rosé Pine-inspired iOS app, FastAPI backend, and MQTT bridge.

---

## Architecture Overview

```
ESP32 sensors  ──MQTT──▶  Python Server  ──REST──▶  iPhone App
 (4 zones)                (FastAPI + SQLite)         (SwiftUI iOS 17+)
```

---

## Backend Setup

### 1. Install dependencies

```bash
cd backend
pip install -r requirements.txt
```

### 2. Configure MQTT broker

Edit `server.py` and update the top section:

```python
MQTT_BROKER_HOST = "192.168.1.100"   # ← your broker's LAN IP
MQTT_BROKER_PORT = 1883
MQTT_USERNAME    = ""                  # leave empty if no auth
MQTT_PASSWORD    = ""
```

### 3. Run the server

```bash
python server.py
```

The API will be available at `http://0.0.0.0:8000`. On the same Wi-Fi, your iPhone
can reach it at `http://<server-lan-ip>:8000`.

### ESP32 MQTT topics expected

| Zone  | Topic                  | Payloads              |
|-------|------------------------|-----------------------|
| Bed 1 | `home/bed1/occupancy`  | `"Occupied"` / `"Empty"`  |
| Bed 2 | `home/bed2/occupancy`  | `"Occupied"` / `"Empty"`  |
| Desk  | `home/desk/occupancy`  | `"Occupied"` / `"Empty"`  |
| Door  | `home/door/state`      | `"Open"` / `"Closed"`     |

### REST API

`GET /api/status` returns:

```json
{
  "current": {
    "bed1": { "state": "Occupied", "last_updated": "2025-06-01T10:30:00+00:00" },
    "bed2": { "state": "Empty",    "last_updated": "2025-06-01T08:00:00+00:00" },
    "desk": { "state": "Occupied", "last_updated": "2025-06-01T10:28:00+00:00" },
    "door": { "state": "Closed",   "last_updated": "2025-06-01T10:00:00+00:00" }
  },
  "history_48h": {
    "bed1": [
      { "state": "Occupied", "timestamp": "2025-05-30T22:00:00+00:00" },
      { "state": "Empty",    "timestamp": "2025-05-31T06:30:00+00:00" }
    ],
    ...
  },
  "server_time": "2025-06-01T12:00:00+00:00"
}
```

---

## iOS App Setup

### 1. Create the Xcode project

1. Open Xcode → **File → New → Project → App**
2. Product Name: `CozyHome`, Interface: `SwiftUI`, Language: `Swift`
3. Set minimum deployment to **iOS 17.0**

### 2. Add source files

Copy all `.swift` files from `ios-app/CozyHome/` into the Xcode project,
replacing the default `ContentView.swift`.

### 3. Point the app at your server

Open `HomeViewModel.swift` and set:

```swift
static let serverBaseURL = "http://192.168.1.100:8000"
//                                  ↑ your server's LAN IP
```

### 4. Allow local network HTTP (App Transport Security)

Add this to `Info.plist`:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>
```

Or for a specific IP:

```xml
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSExceptionDomains</key>
  <dict>
    <key>192.168.1.100</key>
    <dict>
      <key>NSExceptionAllowsInsecureHTTPLoads</key>
      <true/>
    </dict>
  </dict>
</dict>
```

### 5. Build & run

Select your iPhone as target and run. The app polls the server every 10 seconds.

---

## File Structure

```
cozy-home/
├── backend/
│   ├── server.py           ← FastAPI + MQTT + SQLite server
│   └── requirements.txt
└── ios-app/
    └── CozyHome/
        ├── ContentView.swift       ← Root TabView (@main app entry)
        ├── Models.swift            ← Codable structs + Zone enum
        ├── HomeViewModel.swift     ← ObservableObject, fetch, intervals
        ├── DesignSystem.swift      ← Colors, fonts, modifiers
        ├── ZoneCard.swift          ← Animated zone tile with glow
        ├── GlanceableStatusCard.swift  ← Frosted-glass floating card
        ├── DashboardView.swift     ← Main dashboard + room map
        └── HistoryView.swift       ← 48-hour Gantt timeline
```

---

## Design Tokens (Rosé Pine palette)

| Token          | Hex       | Used for                  |
|----------------|-----------|---------------------------|
| `bg`           | `#191724` | App background            |
| `bgSurface`    | `#1f1d2e` | Card backgrounds          |
| `bgOverlay`    | `#26233a` | Elevated elements         |
| `rose`         | `#ebbcba` | Primary accent / headers  |
| `love`         | `#eb6f92` | Active state / live dot   |
| `gold`         | `#f6c177` | Desk zone accent          |
| `iris`         | `#c4a7e7` | Bed 1 zone accent         |
| `foam`         | `#9ccfd8` | Door zone accent          |
| `textBase`     | `#e0def4` | Primary text              |
| `textSubtle`   | `#908caa` | Secondary text            |
| `textMuted`    | `#6e6a86` | Hints / timestamps        |
