"""Generic SMTP email sending — works with Gmail (app password), SendGrid or
Mailgun's SMTP relay, or any other SMTP provider via the SMTP_* env vars.
smtplib is blocking; callers should run send_email in a thread
(anyio.to_thread.run_sync) rather than call it directly from async code."""

import smtplib
from email.message import EmailMessage

from app.core.config import get_settings

settings = get_settings()


class EmailNotConfiguredError(Exception):
    """Raised when SMTP settings are missing; the endpoint layer maps this
    to an HTTP 500 rather than silently pretending the email was sent."""


def send_email(to: str, subject: str, body: str, html: str | None = None) -> None:
    if not settings.smtp_host or not settings.smtp_username or not settings.smtp_password:
        raise EmailNotConfiguredError(
            "Email is not configured — set SMTP_HOST/SMTP_USERNAME/SMTP_PASSWORD in .env"
        )

    message = EmailMessage()
    message["Subject"] = subject
    message["From"] = settings.smtp_from_email
    message["To"] = to
    message.set_content(body)
    if html:
        message.add_alternative(html, subtype="html")

    with smtplib.SMTP(settings.smtp_host, settings.smtp_port) as server:
        if settings.smtp_use_tls:
            server.starttls()
        server.login(settings.smtp_username, settings.smtp_password)
        server.send_message(message)
