# EchoGrid — Project Specification & Agent Instructions

## 1. Mission & Product Summary
**EchoGrid** (Team Horizon — HackNova 2027, ResQTech PS 3.3 bridging PS 3.2) is an offline-first disaster coordination and tactical rescue application built for floods and cyclones.

- **Single Unified Flutter App (Android-first)** with a role switcher: **Citizen Mode** and **Rescuer Mode**.
- **Adaptive "Calm-to-Storm" Lifecycle:**
  1. **Calm State (Normal Day):** Bright, sunny weather & housing society utility app so citizens actually keep it installed and pre-register their building/family before monsoon.
  2. **Storm Alert State:** Dark stormy UI when severe weather hits; crowd-sourced road blockages populate the map; unlocks the **"Enter Disaster Mode"** button.
  3. **Disaster Mode (OLED Black Battery-Saver):** Zero heavy animations, high-contrast pure black (`#000000`) emergency console with 1-tap SOS, Food/Water/Meds requests, live Battery Guard, Emergency Calls, and offline relay status.
  4. **Rescuer Mode:** Dark tactical command interface showing deduplicated incident clusters, Claim & Lock assignments, crowd road blocks, and an **offline 3D Building Cutaway with a live Water-Level Slider**.

---

## 2. Strict Scope Boundaries (DO NOT BUILD)
To keep this 100% reliable and demo-ready, **never** add or suggest the following:
- **NO** barometer/air-pressure floor estimation (use an explicit manual floor tap selector instead).
- **NO** acoustic audio transmission (`ggwave` / FSK chirps).
- **NO** outdoor camera-tracked ARCore/ARKit overlays or heavy `.glb`/`.obj` 3D mesh files.
- **NO** paid Google Maps SDK (use free `flutter_map` + OpenStreetMap).
- **NO** heavy ML clustering libraries if PostGIS spatial-temporal SQL solves deduplication cleanly.
- **NO** new Flutter or Python packages outside the approved stack without explicit user approval.

---

## 3. Approved Tech Stack & Monorepo Structure
- **Mobile Frontend (`mobile/`):** Flutter (Dart), `provider` (state), `sqflite` + `path` (offline local DB), `flutter_map` + `latlong2` (maps), `webview_flutter` (local bundled Three.js 3D building viewer), `nearby_connections` (Android BLE/Wi-Fi Direct data-mule relay), `url_launcher` (2G SMS fallback + emergency dialer), `battery_plus`, `geolocator`, `image_picker`, `supabase_flutter`, `http`.
- **Backend API (`backend/`):** Python 3.11+, FastAPI, Uvicorn, `supabase`, `google-genai` (Gemini Vision Structured JSON output), `pydantic`, `python-dotenv`, `python-multipart`. Deployed on Render.
- **Database (`Supabase`):** PostgreSQL + PostGIS extension + Auth + Realtime + Row-Level Security (RLS).

~~~text
echogrid/
├── instructions.md          # This file (always obey)
├── .gitignore               # Ignores .env, venv/, build/, .dart_tool/
├── mobile/                  # Flutter Android app
│   ├── assets/
│   │   └── viewer3d/        # Offline index.html + three.min.js + app.js (3D cutaway + water slider)
│   └── lib/
│       ├── core/            # Themes (calm/storm/disaster/rescuer), constants, local_db.dart
│       ├── models/          # building_blueprint.dart, sos_packet.dart, family_profile.dart, mission.dart
│       ├── services/        # api_service.dart, supabase_service.dart, mesh_relay_service.dart, sms_service.dart
│       ├── providers/       # app_state_provider.dart, citizen_provider.dart, rescuer_provider.dart
│       ├── features/
│       │   ├── citizen/     # home_screen, map_screen, building_2d_screen, family_screen, disaster_mode_screen
│       │   └── rescuer/     # assignments_screen, tactical_map_screen, building_3d_sheet, supplies_sync_screen
│       └── main.dart
└── backend/                 # FastAPI server
    ├── .env                 # NEVER commit; contains SUPABASE_URL, SUPABASE_SERVICE_KEY, GEMINI_API_KEY
    ├── requirements.txt
    ├── main.py
    ├── schemas.py           # Pydantic models matching Flutter models
    ├── routes/              # sos.py, buildings.py, missions.py, hazards.py
    └── services/            # dedup_service.py (PostGIS), vision_parser.py (Gemini)
~~~

---

## 4. Shared Data Contracts (Single Source of Truth)

### A. Building Blueprint JSON (`<= 3 KB`)
Used identically by **both** the Citizen 2D Interactive Floorplan (`CustomPainter`) and the Rescuer Offline 3D Cutaway (`Three.js` in `WebView`).

~~~json
{
  "building_id": "KHG-SEC3-B14",
  "name": "Sai Krupa CHS",
  "lat": 19.0473,
  "lng": 73.0699,
  "floors": 4,
  "floor_height_ft": 10,
  "footprint": { "width_ft": 60, "depth_ft": 40 },
  "entrances": [
    { "id": "main_gate", "label": "Main Gate", "side": "front", "floor": 0, "elevation_ft": 1.5, "type": "door", "status": "open" },
    { "id": "rear_stair", "label": "Rear Balcony Stair", "side": "back", "floor": 1, "elevation_ft": 11.0, "type": "balcony_stair", "status": "open" }
  ],
  "stairs": [
    { "x_norm": 0.5, "y_norm": 0.8 }
  ],
  "hazards": [
    { "label": "Electrical Meter Room", "floor": 0, "side": "left" }
  ],
  "vulnerable_units": [
    { "unit": "204", "floor": 2, "side": "front", "needs": ["elderly", "wheelchair"], "count": 2 }
  ]
}
~~~

- **Submerged Entrance Rule (3D Viewer):** Any entrance where `elevation_ft <= water_depth_ft` renders **Red (`BLOCKED`)**. The lowest dry entrance where `elevation_ft > water_depth_ft` and `status != "jammed"` highlights **Green (`SAFE ENTRY`)**.

### B. Compact SOS Packet (Offline Mesh + API)

~~~json
{
  "sos_id": "uuid-v4",
  "building_id": "KHG-SEC3-B14",
  "lat": 19.0473,
  "lng": 73.0699,
  "floor": 2,
  "headcount": 4,
  "request_type": "evacuation",
  "supplies": ["water", "insulin"],
  "vulnerabilities": ["elderly"],
  "battery_pct": 14,
  "is_last_gasp": false,
  "hop_count": 0,
  "created_at": "2026-12-19T14:30:00Z"
}
~~~

- **2G SMS Fallback Format (<= 70 chars):**
  `EG|<lat>,<lng>|F<floor>|<headcount>P|<type_code>|<building_id>`
  Example: `EG|19.0473,73.0699|F2|4P|EVAC,MED|KHG-SEC3-B14`

---

## 5. Supabase Database Schema (PostgreSQL + PostGIS)

~~~sql
CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE buildings (
  building_id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  location GEOGRAPHY(POINT, 4326) NOT NULL,
  blueprint_json JSONB NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE incident_clusters (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  building_id TEXT REFERENCES buildings(building_id),
  location GEOGRAPHY(POINT, 4326) NOT NULL,
  request_type TEXT NOT NULL CHECK (request_type IN ('evacuation', 'medical', 'supplies')),
  total_headcount INT NOT NULL DEFAULT 1,
  remaining_headcount INT NOT NULL DEFAULT 1,
  vulnerabilities TEXT[] DEFAULT '{}',
  supplies_needed TEXT[] DEFAULT '{}',
  report_count INT NOT NULL DEFAULT 1,
  priority_score INT NOT NULL DEFAULT 50,
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'claimed', 'partial', 'resolved')),
  claimed_by_team TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE sos_reports (
  sos_id UUID PRIMARY KEY,
  cluster_id UUID REFERENCES incident_clusters(id),
  building_id TEXT,
  location GEOGRAPHY(POINT, 4326) NOT NULL,
  floor INT DEFAULT 0,
  headcount INT DEFAULT 1,
  request_type TEXT NOT NULL,
  source TEXT DEFAULT 'app' CHECK (source IN ('app', 'mesh_relay', 'sms', 'whatsapp_paste')),
  raw_text TEXT,
  battery_pct INT,
  is_last_gasp BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE road_hazards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  location GEOGRAPHY(POINT, 4326) NOT NULL,
  hazard_type TEXT NOT NULL CHECK (hazard_type IN ('flooded_road', 'dead_end', 'fallen_tree', 'live_wire')),
  severity TEXT DEFAULT 'impassable' CHECK (severity IN ('knee_deep', 'impassable')),
  reported_at TIMESTAMPTZ DEFAULT now()
);
~~~

- **Deduplication Rule (FastAPI `POST /sos`):** Check for any non-resolved `incident_clusters` within **50 meters** (`ST_DWithin`) created/updated within the last **15 minutes** (or matching `building_id`). If found, increment `report_count`, merge `vulnerabilities`/`supplies_needed`, update `total_headcount = GREATEST(total_headcount, new_headcount)`, and link `sos_reports.cluster_id`. Otherwise create a new cluster.

---

## 6. FastAPI Endpoint Contracts
- `GET /health` — Health check.
- `POST /sos` — Ingest SOS packet (from app, mesh relay, or SMS), run PostGIS deduplication, return `{ cluster_id, status, report_count, assigned_team }`.
- `POST /sos/parse-text` — Accepts raw pasted WhatsApp/social chaos text, extracts structured fields via Gemini/regex, feeds into `/sos` deduplication.
- `POST /buildings/parse-floorplan` — Accepts uploaded 2D floorplan/exterior image, calls Gemini Vision with strict structured JSON output matching the Building Blueprint schema.
- `POST /buildings` & `GET /buildings/{building_id}` — Save/fetch verified 2 KB Blueprint JSON.
- `GET /missions` — List active deduplicated clusters sorted by `priority_score DESC`.
- `PATCH /missions/{id}/claim` — Claim & Lock mission to a rescue team (prevents double-dispatch).
- `PATCH /missions/{id}/progress` — Update `remaining_headcount` (partial evacuation) or mark `resolved` (triggers blueprint access expiry).
- `POST /hazards` & `GET /hazards` — Report/list crowd-sourced road blockages.

---

## 7. UI/UX & Functional Rules
1. **Citizen Navigation (4 Tabs):** `Home` | `Map` | `My Building` | `Family`.
2. **Adaptive Themes:**
   - `calm`: Bright sky gradient, clean light cards, weather + ward risk + "Offline Vault Synced" pill.
   - `storm`: Dark stormy slate gradient, active rainfall warning banner, glowing red/amber **"ENTER DISASTER MODE"** CTA button.
   - `disaster`: Pure `#000000` OLED black, high-contrast white/red/amber typography, zero animations. Includes: Battery % + Connection Pill + Warnings Strip + Hold-to-SOS (with quick floor/headcount chips & 3-step Delivery Tracker + "I'm Safe" button) + Needs Tab (`Water`, `Food`, `Meds`) + 1-Tap Emergency Call strip.
3. **Battery Guard:**
   - `< 15%`: Automatically strip animations and pause map tile fetching.
   - `< 5%`: Auto-queue one compressed `is_last_gasp: true` SOS packet via local SQLite + Mesh/SMS.
4. **Rescuer Navigation (3 Tabs):** `Assignments` (includes Claim & Lock + "Paste Forwarded Chaos" modal) | `Tactical Map` (pins + filter chips + blocked roads + tap building to open 3D Sheet) | `Supplies & Sync`.
5. **Rescuer 3D Building Sheet:** Opens local Three.js WebView fed by the 2 KB JSON. Includes a **Water-Level Slider (0–20 ft)**, automatic `BLOCKED` vs. `SAFE ENTRY` highlighting, pulsing victim floor pin, partial evacuation counter (`Evacuated X / Y`), and 1-tap entrance override (`Gate Jammed` / `Boat Clear`).
6. **Demo Controls:** Provide a discreet demo switcher (e.g., long-press app logo or small top-bar pill) to toggle `calm / storm / disaster` and `citizen / rescuer` instantly during live judging.
7. **Privacy Rule:** Never display exact vulnerable resident details on public maps; expose unit-level details and blueprint unlock only inside claimed Rescuer missions, clearing local mission cache on `resolved`.

---

## 8. Engineering & Workflow Standards
- **Offline-First Always:** Never block app boot on network calls. Read SQLite cache first, then sync silently in the background.
- **Work in Vertical Milestones:** Never rewrite the whole app in one shot. Implement only the requested milestone, keep files modular (<300 lines per file where practical), and run `flutter analyze` (or `python -m py_compile`) before finishing each step.
- **No Fake Hardcoded Secrets:** Always read keys from `.env` (backend) or `--dart-define` / `env.dart` (mobile, gitignored). Provide a seeded sample building (`KHG-SEC3-B14`) locally so UI and 3D viewer always work offline out of the box.