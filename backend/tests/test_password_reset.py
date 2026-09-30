from app.core.redis_client import redis_client
from app.db.session import AsyncSessionLocal
from app.models.user import User
from app.services import email_service


async def _make_user(username: str, email: str) -> None:
    async with AsyncSessionLocal() as db:
        db.add(User(username=username, email=email, hashed_password="x"))
        await db.commit()


def test_forgot_password_sends_templated_otp_email(client, run, db_clean, monkeypatch):
    sent = []
    monkeypatch.setattr(email_service, "send_email", lambda *args, **kwargs: sent.append((args, kwargs)))
    run(_make_user, "dj<b>", "dj@example.com")

    response = client.post("/api/v1/auth/forgot-password", json={"email": "dj@example.com"})

    assert response.status_code == 204
    (to, subject, body), kwargs = sent[0]
    html = kwargs["html"]
    otp = run(redis_client.get, "password_reset_otp:dj@example.com")
    assert to == "dj@example.com"
    assert "Songzy" in subject
    assert "Hi dj<b>," in body
    assert otp in body
    assert "10 minutes" in body
    assert "Hi dj&lt;b&gt;," in html
    assert f"<strong>{otp}</strong>" in html
    assert "10 minutes" in html
