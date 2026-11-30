#!/usr/bin/env python3
"""Apply the approved Holy World [NGN] Android launcher label and icon reference."""
from pathlib import Path
import re

manifest = Path("android/app/src/main/AndroidManifest.xml")
icon = Path("assets/branding/ngn_app_icon-3.png")

if not manifest.is_file():
    raise SystemExit(f"Android manifest not found: {manifest}")
if not icon.is_file() or icon.stat().st_size == 0:
    raise SystemExit(f"Approved launcher icon asset not found or empty: {icon}")

source = manifest.read_text(encoding="utf-8")
match = re.search(r"<application\b[^>]*>", source, flags=re.DOTALL)
if match is None:
    raise SystemExit("Could not find the Android application element.")

tag = match.group(0)
tag, label_count = re.subn(r'android:label="[^"]*"', 'android:label="Holy World [NGN]"', tag, count=1)
if label_count == 0:
    tag = tag[:-1] + ' android:label="Holy World [NGN]">'

tag, icon_count = re.subn(r'android:icon="[^"]*"', 'android:icon="@mipmap/ic_launcher"', tag, count=1)
if icon_count == 0:
    tag = tag[:-1] + ' android:icon="@mipmap/ic_launcher">'

updated = source[:match.start()] + tag + source[match.end():]
manifest.write_text(updated, encoding="utf-8")
print("Android launcher label and generated launcher icon reference set.")
