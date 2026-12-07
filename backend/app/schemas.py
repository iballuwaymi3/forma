from datetime import date
from decimal import Decimal
from uuid import UUID

from pydantic import BaseModel, Field


class LoginIn(BaseModel):
    login: str          # phone or email
    password: str


class TokenOut(BaseModel):
    access_token: str
    role: str


class TraineeCard(BaseModel):
    id: UUID
    full_name: str
    readiness: int | None
    band: str | None                # green / amber / red
    sessions_used: int
    sessions_total: int
    nutrition_week_pct: int         # التزام التغذية آخر 7 أيام
    has_active_injury: bool


class CoachDashboard(BaseModel):
    active_trainees: int
    estimated_invoice_sar: Decimal
    trainees: list[TraineeCard]


class MuscleOut(BaseModel):
    muscle: str
    direct: float
    indirect: float
    effective: float
    status: str
    overlap_warning: bool
    messages_ar: list[str]


class DeloadChangeOut(BaseModel):
    item_id: str
    sets_before: int
    sets_after: int
    weight_before: float | None
    weight_after: float | None
    reason: str


class ReadinessIn(BaseModel):
    log_date: date
    score: int = Field(ge=0, le=100)
    sleep_hours: float | None = Field(default=None, ge=0, le=24)
    hrv_ms: float | None = Field(default=None, ge=0)
    source: str = Field(pattern="^(watch|questionnaire|manual)$")


class NutritionIn(BaseModel):
    log_date: date
    protein_ok: bool = False
    calories_ok: bool = False
    water_ok: bool = False


class InvoicePreview(BaseModel):
    active_trainees: int
    amount_sar: Decimal
    vat_sar: Decimal
    total_sar: Decimal


class CommissionOut(BaseModel):
    qualified_count: int
    rate_pct: Decimal
    base_sar: Decimal
    amount_sar: Decimal
    locked_25: bool


class CallTokenOut(BaseModel):
    url: str
    token: str
    room: str
