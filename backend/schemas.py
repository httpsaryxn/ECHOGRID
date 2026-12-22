"""Shared Pydantic schemas matching Flutter models in mobile/lib/models/.

Single source of truth per Section 4 & Section 5 of instructions.md.
"""

from __future__ import annotations

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field


# ---------------------------------------------------------------------------
# A. Building Blueprint Schema (<= 3 KB JSON)
# ---------------------------------------------------------------------------


class Footprint(BaseModel):
    width_ft: float = Field(..., gt=0)
    depth_ft: float = Field(..., gt=0)


class Entrance(BaseModel):
    id: str
    label: str
    side: Literal["front", "back", "left", "right"]
    floor: int = Field(..., ge=0)
    elevation_ft: float = Field(..., ge=0)
    type: str = "door"
    status: Literal["open", "jammed", "boat_clear"] = "open"


class StairPosition(BaseModel):
    x_norm: float = Field(..., ge=0, le=1)
    y_norm: float = Field(..., ge=0, le=1)


class BuildingHazard(BaseModel):
    label: str
    floor: int = Field(..., ge=0)
    side: Literal["front", "back", "left", "right"]


class VulnerableUnit(BaseModel):
    unit: str
    floor: int = Field(..., ge=0)
    side: Literal["front", "back", "left", "right"]
    needs: list[str] = Field(default_factory=list)
    count: int = Field(..., ge=1)


class BuildingBlueprint(BaseModel):
    building_id: str
    name: str
    lat: float = Field(..., ge=-90, le=90)
    lng: float = Field(..., ge=-180, le=180)
    floors: int = Field(..., ge=1)
    floor_height_ft: float = Field(default=10.0, gt=0)
    footprint: Footprint
    entrances: list[Entrance] = Field(default_factory=list)
    stairs: list[StairPosition] = Field(default_factory=list)
    hazards: list[BuildingHazard] = Field(default_factory=list)
    vulnerable_units: list[VulnerableUnit] = Field(default_factory=list)


# ---------------------------------------------------------------------------
# B. Compact SOS Packet Schema (Offline Mesh + API)
# ---------------------------------------------------------------------------


RequestType = Literal["evacuation", "medical", "supplies"]
SosSource = Literal["app", "mesh_relay", "sms", "whatsapp_paste"]
ClusterStatus = Literal["open", "claimed", "partial", "resolved"]
HazardType = Literal["flooded_road", "dead_end", "fallen_tree", "live_wire"]
HazardSeverity = Literal["knee_deep", "impassable"]


class SosPacket(BaseModel):
    sos_id: UUID
    building_id: str | None = None
    lat: float = Field(..., ge=-90, le=90)
    lng: float = Field(..., ge=-180, le=180)
    floor: int = Field(default=0, ge=0)
    headcount: int = Field(default=1, ge=1)
    request_type: RequestType = "evacuation"
    supplies: list[str] = Field(default_factory=list)
    vulnerabilities: list[str] = Field(default_factory=list)
    battery_pct: int = Field(default=100, ge=0, le=100)
    is_last_gasp: bool = False
    hop_count: int = Field(default=0, ge=0)
    source: SosSource = "app"
    raw_text: str | None = None
    created_at: datetime


class SosIngestResponse(BaseModel):
    cluster_id: UUID
    status: ClusterStatus
    report_count: int
    assigned_team: str | None = None


# ---------------------------------------------------------------------------
# C. Family Profile Schema (On-device SQLite mirror)
# ---------------------------------------------------------------------------


class FamilyProfile(BaseModel):
    building_id: str = "KHG-SEC3-B14"
    unit: str = ""
    headcount: int = Field(default=1, ge=1)
    floor: int = Field(default=0, ge=0)
    blood_group: str = ""
    critical_meds: str = ""
    vulnerabilities: list[str] = Field(default_factory=list)
    updated_at: datetime | None = None


# ---------------------------------------------------------------------------
# D. Incident Cluster Schema (PostGIS Deduplicated Mission)
# ---------------------------------------------------------------------------


class IncidentCluster(BaseModel):
    id: UUID
    building_id: str | None = None
    building_name: str | None = None
    lat: float = Field(..., ge=-90, le=90)
    lng: float = Field(..., ge=-180, le=180)
    floor: int = Field(default=0, ge=0)
    request_type: RequestType
    total_headcount: int = Field(default=1, ge=1)
    remaining_headcount: int = Field(default=1, ge=0)
    vulnerabilities: list[str] = Field(default_factory=list)
    supplies_needed: list[str] = Field(default_factory=list)
    report_count: int = Field(default=1, ge=1)
    priority_score: int = Field(default=50, ge=0, le=100)
    status: ClusterStatus = "open"
    claimed_by_team: str | None = None
    created_at: datetime
    updated_at: datetime


# ---------------------------------------------------------------------------
# E. Road Hazard Schema
# ---------------------------------------------------------------------------


class RoadHazard(BaseModel):
    id: UUID | None = None
    lat: float = Field(..., ge=-90, le=90)
    lng: float = Field(..., ge=-180, le=180)
    hazard_type: HazardType
    severity: HazardSeverity = "impassable"
    reported_at: datetime | None = None

