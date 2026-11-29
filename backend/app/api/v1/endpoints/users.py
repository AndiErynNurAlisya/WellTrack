from datetime import timedelta
from fastapi import APIRouter

from app.core.dependencies import CurrentUser, DbSession, RequestTimezone
from app.core.timeutils import today_local
from app.crud import user as user_crud
from app.schemas.user import UserResponse, UserUpdate

router = APIRouter(prefix="/users", tags=["Users"])


@router.get("/me", response_model=UserResponse)
def read_me(current_user: CurrentUser, db: DbSession, tz_name: RequestTimezone = None):
    today = today_local(tz_name)
    if current_user.last_log_date and current_user.last_log_date < today - timedelta(days=1):
        if current_user.current_streak != 0:
            current_user.current_streak = 0
            db.commit()
    return current_user


@router.patch("/me", response_model=UserResponse)
def update_me(payload: UserUpdate, db: DbSession, current_user: CurrentUser):
    return user_crud.update_profile(db, current_user, payload)