import json
import logging
import uuid
from datetime import time

from pywebpush import WebPushException, webpush
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.timeutils import convert_time_from_app_tz, convert_time_to_app_tz
from app.models.push_subscription import PushSubscription
from app.models.reminder import Reminder
from app.models.user import User
from app.schemas.reminder import (
    PushSubscriptionCreate,
    ReminderCreate,
    ReminderResponse,
    ReminderUpdate,
)

logger = logging.getLogger("welltrack.webpush")

MAX_REMINDERS_PER_USER = 20


class ReminderError(Exception):
    def __init__(self, message: str):
        super().__init__(message)
        self.message = message


class DuplicateReminder(ReminderError):
    pass


class ReminderLimitReached(ReminderError):
    pass


def normalize_time(t: time) -> time:
    """Pengingat bekerja per menit: detik dan mikrodetik dibuang."""
    return t.replace(second=0, microsecond=0, tzinfo=None)


def _has_duplicate(
    db: Session,
    user_id: uuid.UUID,
    reminder_type: str,
    reminder_time: time,
    exclude_id: uuid.UUID | None = None,
) -> bool:
    stmt = (
        select(func.count())
        .select_from(Reminder)
        .where(
            Reminder.user_id == user_id,
            Reminder.reminder_type == reminder_type,
            Reminder.reminder_time == reminder_time,
        )
    )
    if exclude_id is not None:
        stmt = stmt.where(Reminder.id != exclude_id)
    return (db.scalar(stmt) or 0) > 0


def to_response(reminder: Reminder, tz_name: str | None = None) -> ReminderResponse:
    """Membentuk respons pengingat dengan jam yang dikonversi ke zona waktu user."""
    return ReminderResponse(
        id=reminder.id,
        reminder_type=reminder.reminder_type,
        reminder_time=convert_time_from_app_tz(reminder.reminder_time, tz_name),
        frequency=reminder.frequency,
        is_active=reminder.is_active,
        created_at=reminder.created_at,
        updated_at=reminder.updated_at,
    )


def create_reminder(
    db: Session, user: User, data: ReminderCreate, tz_name: str | None = None
) -> Reminder:
    count = db.scalar(
        select(func.count()).select_from(Reminder).where(Reminder.user_id == user.id)
    ) or 0
    if count >= MAX_REMINDERS_PER_USER:
        raise ReminderLimitReached(
            f"Jumlah pengingat maksimal {MAX_REMINDERS_PER_USER} per pengguna."
        )

    rtime = convert_time_to_app_tz(normalize_time(data.reminder_time), tz_name)
    if _has_duplicate(db, user.id, data.reminder_type, rtime):
        raise DuplicateReminder("Pengingat dengan jenis dan jam yang sama sudah ada.")

    reminder = Reminder(
        user_id=user.id,
        reminder_type=data.reminder_type,
        reminder_time=rtime,
        frequency=data.frequency,
        is_active=data.is_active,
    )
    db.add(reminder)
    db.commit()
    db.refresh(reminder)
    return reminder


def get_reminder(
    db: Session, user_id: uuid.UUID, reminder_id: uuid.UUID
) -> Reminder | None:
    return db.scalars(
        select(Reminder).where(Reminder.id == reminder_id, Reminder.user_id == user_id)
    ).first()


def list_reminders(
    db: Session,
    user_id: uuid.UUID,
    is_active: bool | None,
    reminder_type: str | None,
) -> list[Reminder]:
    stmt = select(Reminder).where(Reminder.user_id == user_id)
    if is_active is not None:
        stmt = stmt.where(Reminder.is_active == is_active)
    if reminder_type:
        stmt = stmt.where(Reminder.reminder_type == reminder_type)
    stmt = stmt.order_by(Reminder.reminder_time, Reminder.reminder_type)
    return list(db.scalars(stmt))


def update_reminder(
    db: Session, reminder: Reminder, data: ReminderUpdate, tz_name: str | None = None
) -> Reminder:
    changes = {k: v for k, v in data.model_dump(exclude_unset=True).items() if v is not None}
    if "reminder_time" in changes:
        changes["reminder_time"] = convert_time_to_app_tz(
            normalize_time(changes["reminder_time"]), tz_name
        )

    new_type = changes.get("reminder_type", reminder.reminder_type)
    new_time = changes.get("reminder_time", reminder.reminder_time)
    if _has_duplicate(db, reminder.user_id, new_type, new_time, exclude_id=reminder.id):
        raise DuplicateReminder("Pengingat dengan jenis dan jam yang sama sudah ada.")

    for field, value in changes.items():
        setattr(reminder, field, value)
    db.commit()
    db.refresh(reminder)
    return reminder


def toggle_reminder(db: Session, reminder: Reminder) -> Reminder:
    reminder.is_active = not reminder.is_active
    db.commit()
    db.refresh(reminder)
    return reminder


def delete_reminder(db: Session, reminder: Reminder) -> None:
    db.delete(reminder)
    db.commit()


def save_push_subscription(
    db: Session, user_id: uuid.UUID, data: PushSubscriptionCreate
) -> PushSubscription:
    sub = db.scalars(
        select(PushSubscription).where(PushSubscription.endpoint == data.endpoint)
    ).first()
    if sub:
        sub.user_id = user_id
        sub.p256dh = data.keys.p256dh
        sub.auth = data.keys.auth
    else:
        sub = PushSubscription(
            user_id=user_id,
            endpoint=data.endpoint,
            p256dh=data.keys.p256dh,
            auth=data.keys.auth,
        )
        db.add(sub)
    db.commit()
    db.refresh(sub)
    return sub


def delete_push_subscription_by_endpoint(
    db: Session, user_id: uuid.UUID, endpoint: str
) -> bool:
    sub = db.scalars(
        select(PushSubscription).where(
            PushSubscription.user_id == user_id,
            PushSubscription.endpoint == endpoint,
        )
    ).first()
    if sub:
        db.delete(sub)
        db.commit()
        return True
    return False


def get_user_push_subscriptions(
    db: Session, user_id: uuid.UUID
) -> list[PushSubscription]:
    return list(
        db.scalars(
            select(PushSubscription).where(PushSubscription.user_id == user_id)
        )
    )


def send_push_to_subscription(
    db: Session, subscription: PushSubscription, payload: dict
) -> bool:
    if not settings.VAPID_PRIVATE_KEY or not settings.VAPID_PUBLIC_KEY:
        logger.warning("VAPID keys not configured. Skipping push notification.")
        return False
    try:
        sub_info = {
            "endpoint": subscription.endpoint,
            "keys": {
                "p256dh": subscription.p256dh,
                "auth": subscription.auth,
            },
        }
        webpush(
            subscription_info=sub_info,
            data=json.dumps(payload),
            vapid_private_key=settings.VAPID_PRIVATE_KEY,
            vapid_claims={"sub": settings.VAPID_CLAIMS_EMAIL},
        )
        return True
    except WebPushException as ex:
        logger.warning("WebPush failed: %s", ex)
        if ex.response is not None and ex.response.status_code in (404, 410):
            logger.info("Subscription is expired or gone. Deleting: %s", subscription.endpoint)
            try:
                db.delete(subscription)
                db.commit()
            except Exception:
                db.rollback()
        return False
    except Exception as e:
        logger.exception("Unexpected error sending webpush: %s", e)
        return False
