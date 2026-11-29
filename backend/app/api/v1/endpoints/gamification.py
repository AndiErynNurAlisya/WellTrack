from fastapi import APIRouter

from app.core.dependencies import CurrentUser, DbSession, RequestTimezone
from app.crud import gamification as crud
from app.schemas.gamification import BadgeResponse, GamificationSummary

router = APIRouter(prefix="/gamification", tags=["Gamification"])


@router.get("/summary", response_model=GamificationSummary)
def get_summary(db: DbSession, current_user: CurrentUser, tz_name: RequestTimezone = None):
    res = crud.get_summary(db, current_user, tz_name=tz_name)
    db.commit()
    return res


@router.get("/badges", response_model=list[BadgeResponse])
def list_badges(db: DbSession, current_user: CurrentUser, earned: bool | None = None):
    return crud.list_badges(db, current_user, earned)