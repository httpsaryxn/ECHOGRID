-- EchoGrid — Supabase PostgreSQL + PostGIS Schema
-- Paste this script into the Supabase SQL Editor and run once.
-- Matches Section 5 & Section 4A of instructions.md.

CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE IF NOT EXISTS buildings (
  building_id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  location GEOGRAPHY(POINT, 4326) NOT NULL,
  blueprint_json JSONB NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS incident_clusters (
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

CREATE TABLE IF NOT EXISTS sos_reports (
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

CREATE TABLE IF NOT EXISTS road_hazards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  location GEOGRAPHY(POINT, 4326) NOT NULL,
  hazard_type TEXT NOT NULL CHECK (hazard_type IN ('flooded_road', 'dead_end', 'fallen_tree', 'live_wire')),
  severity TEXT DEFAULT 'impassable' CHECK (severity IN ('knee_deep', 'impassable')),
  reported_at TIMESTAMPTZ DEFAULT now()
);

-- Spatial & query indexes for fast deduplication and mission listing
CREATE INDEX IF NOT EXISTS idx_buildings_location
  ON buildings USING GIST (location);

CREATE INDEX IF NOT EXISTS idx_incident_clusters_location
  ON incident_clusters USING GIST (location);

CREATE INDEX IF NOT EXISTS idx_incident_clusters_status_priority
  ON incident_clusters (status, priority_score DESC);

CREATE INDEX IF NOT EXISTS idx_road_hazards_location
  ON road_hazards USING GIST (location);

-- Seeded Building: KHG-SEC3-B14 (Sai Krupa CHS, Kharghar Sector 3, Navi Mumbai)
INSERT INTO buildings (building_id, name, location, blueprint_json)
VALUES (
  'KHG-SEC3-B14',
  'Sai Krupa CHS',
  ST_SetSRID(ST_MakePoint(73.0699, 19.0473), 4326)::geography,
  '{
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
  }'::jsonb
)
ON CONFLICT (building_id) DO UPDATE
SET
  name = EXCLUDED.name,
  location = EXCLUDED.location,
  blueprint_json = EXCLUDED.blueprint_json,
  updated_at = now();

