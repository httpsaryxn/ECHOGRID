"""Building blueprint routes (implemented in later milestones)."""

from fastapi import APIRouter

router = APIRouter(prefix="/buildings", tags=["buildings"])

