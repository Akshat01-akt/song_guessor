import functools
import html
import secrets
import uuid
from datetime import datetime, timezone

import anyio
import jwt
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.redis_client import redis_client
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_password,
    verify_password,
)
from app.models.user import User
from app.schemas.auth import TokenPair
from app.schemas.user import UserCreate
from app.services import email_service

OTP_TTL_SECONDS = 10 * 60
OTP_MAX_ATTEMPTS = 5


class AuthError(Exception):
    """Raised for auth failures; the endpoint layer maps this to an HTTP error."""


async def register_user(db: AsyncSession, data: UserCreate) -> User:
    existing = await db.execute(
        select(User).where((User.email == data.email) | (User.username == data.username))
    )
    if existing.scalar_one_or_none() is not None:
        raise AuthError("Username or email is already taken")

    user = User(
        username=data.username,
        email=data.email,
        hashed_password=hash_password(data.password),
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)
    return user


async def authenticate_user(db: AsyncSession, email: str, password: str) -> User:
    result = await db.execute(select(User).where(User.email == email))
    user = result.scalar_one_or_none()
    if user is None or not verify_password(password, user.hashed_password):
        raise AuthError("Invalid email or password")
    return user


def issue_token_pair(user_id: uuid.UUID) -> TokenPair:
    subject = str(user_id)
    return TokenPair(
        access_token=create_access_token(subject),
        refresh_token=create_refresh_token(subject),
    )


def _blacklist_key(jti: str) -> str:
    return f"revoked_refresh:{jti}"


async def _blacklist(jti: str, exp: int) -> None:
    ttl = max(int(exp - datetime.now(timezone.utc).timestamp()), 1)
    await redis_client.set(_blacklist_key(jti), "1", ex=ttl)


async def _is_blacklisted(jti: str) -> bool:
    return await redis_client.exists(_blacklist_key(jti)) == 1


async def logout(refresh_token: str) -> None:
    try:
        payload = decode_token(refresh_token)
    except jwt.PyJWTError:
        return  # already invalid/expired — nothing to revoke

    jti = payload.get("jti")
    exp = payload.get("exp")
    if jti and exp:
        await _blacklist(jti, exp)


async def rotate_refresh_token(db: AsyncSession, refresh_token: str) -> TokenPair:
    try:
        payload = decode_token(refresh_token)
    except jwt.PyJWTError as exc:
        raise AuthError("Invalid or expired refresh token") from exc

    if payload.get("type") != "refresh":
        raise AuthError("Invalid refresh token")

    jti = payload.get("jti")
    if jti and await _is_blacklisted(jti):
        raise AuthError("Refresh token has been revoked")

    try:
        user_id = uuid.UUID(payload["sub"])
    except (KeyError, ValueError) as exc:
        raise AuthError("Invalid refresh token") from exc

    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    if user is None:
        raise AuthError("User no longer exists")

    if jti and payload.get("exp"):
        await _blacklist(jti, payload["exp"])  # rotation: old refresh token can't be reused

    return issue_token_pair(user.id)


def _otp_key(email: str) -> str:
    return f"password_reset_otp:{email.lower()}"


def _otp_attempts_key(email: str) -> str:
    return f"password_reset_attempts:{email.lower()}"


async def request_password_reset(db: AsyncSession, email: str) -> None:
    """Always succeeds from the caller's perspective, whether or not the
    email is registered — revealing that would let anyone enumerate
    registered accounts through this endpoint."""
    result = await db.execute(select(User).where(User.email == email))
    user = result.scalar_one_or_none()
    if user is None:
        return

    otp = f"{secrets.randbelow(1_000_000):06d}"
    await redis_client.set(_otp_key(email), otp, ex=OTP_TTL_SECONDS)
    await redis_client.delete(_otp_attempts_key(email))

    body, html_body = _password_reset_email(user.username, otp, OTP_TTL_SECONDS // 60)
    await anyio.to_thread.run_sync(
        functools.partial(
            email_service.send_email, email, "Your Songzy password reset OTP", body, html=html_body
        )
    )


def _password_reset_email(username: str, otp: str, expiry_minutes: int) -> tuple[str, str]:
    """Returns the (plain text, HTML) versions of the password-reset email."""
    text = f"""Hi {username},

We received a request to reset the password for your Songzy account.

Your password reset OTP is:

{otp}

This OTP is valid for {expiry_minutes} minutes.

For your security:

* Do not share this OTP with anyone.
* If you did not request a password reset, you can safely ignore this email.

If you need help, please contact Songzy Support.

Happy Guessing! 🎵

Songzy Team
"""
    html_body = f"""<p>Hi {html.escape(username)},</p>
<p>We received a request to reset the password for your Songzy account.</p>
<p>Your password reset OTP is:</p>
<p style="font-size: 24px; letter-spacing: 4px;"><strong>{otp}</strong></p>
<p>This OTP is valid for <strong>{expiry_minutes} minutes</strong>.</p>
<p>For your security:</p>
<ul>
  <li>Do not share this OTP with anyone.</li>
  <li>If you did not request a password reset, you can safely ignore this email.</li>
</ul>
<p>If you need help, please contact Songzy Support.</p>
<p>Happy Guessing! 🎵</p>
<p><strong>Songzy Team</strong></p>
"""
    return text, html_body


async def reset_password(db: AsyncSession, email: str, otp: str, new_password: str) -> None:
    stored_otp = await redis_client.get(_otp_key(email))
    if stored_otp is None:
        raise AuthError("This code has expired or is invalid. Request a new one.")

    attempts = await redis_client.incr(_otp_attempts_key(email))
    await redis_client.expire(_otp_attempts_key(email), OTP_TTL_SECONDS)
    if attempts > OTP_MAX_ATTEMPTS:
        await redis_client.delete(_otp_key(email))
        raise AuthError("Too many incorrect attempts. Request a new code.")

    if not secrets.compare_digest(stored_otp, otp):
        raise AuthError("Incorrect code.")

    result = await db.execute(select(User).where(User.email == email))
    user = result.scalar_one_or_none()
    if user is None:
        # the account was deleted after the code was requested
        raise AuthError("Incorrect code.")

    user.hashed_password = hash_password(new_password)
    await db.commit()

    await redis_client.delete(_otp_key(email))
    await redis_client.delete(_otp_attempts_key(email))
