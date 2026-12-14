"""Email report.txt as the message body with every CSV attached.

Reads its settings from environment variables (loaded from config.env).
With DRY_RUN=1 it only prints what it WOULD send - safe for testing.
"""
import os
import smtplib
import sys
from email.message import EmailMessage
from pathlib import Path

out_dir = Path(sys.argv[1])
report_file = out_dir / "report.txt"
if not report_file.exists():
    sys.exit("[ERROR] report.txt not found (run ./toolkit.sh analyze first)")

msg = EmailMessage()
msg["From"] = os.environ["EMAIL_FROM"]
msg["To"] = os.environ["EMAIL_TO"]
msg["Subject"] = os.environ.get("EMAIL_SUBJECT", "Report")
msg.set_content(report_file.read_text())

attachments = sorted(out_dir.glob("*.csv"))
for csv_file in attachments:
    msg.add_attachment(csv_file.read_bytes(), maintype="text",
                       subtype="csv", filename=csv_file.name)

if os.environ.get("DRY_RUN", "0") == "1":
    print("[DRY RUN] Not sending. Would send:")
    print(f"  To: {msg['To']}  Subject: {msg['Subject']}")
    print(f"  Attachments: {', '.join(f.name for f in attachments)}")
    print("  Set DRY_RUN=0 in config.env to send for real.")
    sys.exit(0)

try:
    with smtplib.SMTP(os.environ["SMTP_HOST"], int(os.environ["SMTP_PORT"]), timeout=30) as server:
        server.starttls()  # encrypt the connection
        server.login(os.environ["SMTP_USER"], os.environ["SMTP_PASSWORD"])
        server.send_message(msg)
except smtplib.SMTPAuthenticationError:
    sys.exit("[ERROR] Login failed. For Gmail, use an App Password, not your normal password.")
except (OSError, smtplib.SMTPException) as err:
    sys.exit(f"[ERROR] Could not send email: {err}")

print(f"[OK] Email sent to {msg['To']} with {len(attachments)} attachment(s)")
