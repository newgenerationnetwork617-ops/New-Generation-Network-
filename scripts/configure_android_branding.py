#!/usr/bin/env python3
"""Apply the approved Holy World [NGN] Android launcher label before packaging."""
from pathlib import Path
import re

manifest = Path("android/app/src/main/AndroidManifest.xml")
icon = Path("assets/branding/ngn_app_icon-3.png")

if not manifest.is_file():
    raise SystemExit(f"Android manifest not found: {manifest}")
if not icon.is_file():
    raise SystemExit(f"Approved launcher icon asset not found: {icon}")

source = manifest.read_text(encoding="utf-8")
pattern = r'(<application\\b[^>]*\\bandroid:label=")[^"]*(")'
updated, count = re.subn(pattern, r'\\1Holy World [NGN]\\2', source, count=1)
if count != 1:
    raise SystemExit("Could not find android:label on the application element.")
manifest.write_text(updated, encoding="utf-8")
print("Android launcher label set to Holy World [NGN].")
