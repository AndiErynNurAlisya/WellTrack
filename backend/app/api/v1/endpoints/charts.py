from fastapi import APIRouter

from app.core.dependencies import CurrentUser, DbSession, RequestTimezone
from app.crud import chart as crud
from app.schemas.dashboard import ChartPeriod, ChartResponse

router = APIRouter(prefix="/charts", tags=["Charts"])


@router.get("", response_model=ChartResponse)
def read_chart(
    db: DbSession,
    current_user: CurrentUser,
    period: ChartPeriod = "mingguan",
    metric: crud.ChartMetric | None = None,
    tz_name: RequestTimezone = None,
):
    return crud.get_chart(db, current_user, period, metric, tz_name=tz_name)