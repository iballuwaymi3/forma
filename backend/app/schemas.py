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
    protein_g: int = Field(default=0, ge=0, le=1000)
    carbs_g: int = Field(default=0, ge=0, le=2000)
    fat_g: int = Field(default=0, ge=0, le=1000)
    calories: int = Field(default=0, ge=0, le=15000)
    water_ml: int = Field(default=0, ge=0, le=10000)


class ProgramItemIn(BaseModel):
    exercise_id: UUID
    sets: int = Field(ge=1, le=20)
    reps: str = Field(min_length=1, max_length=20)
    weight_kg: float | None = Field(default=None, ge=0, le=1000)
    day_index: int = Field(default=0, ge=0, le=6)


class InBodyIn(BaseModel):
    scanned_on: date
    weight_kg: float | None = Field(default=None, gt=0, lt=400)
    muscle_mass_kg: float | None = Field(default=None, gt=0, lt=200)
    body_fat_pct: float | None = Field(default=None, ge=0, le=80)


class AssistantIn(BaseModel):
    question: str = Field(min_length=1, max_length=1000)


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
