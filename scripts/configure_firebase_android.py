#!/usr/bin/env python3
"""Wire the existing google-services.json into generated Android Gradle files."""
from pathlib import Path

if not Path("google-services.json").exists():
    print("No Firebase config at repository root; leaving Gradle unchanged.")
    raise SystemExit(0)

settings_kts = Path("android/settings.gradle.kts")
app_kts = Path("android/app/build.gradle.kts")
settings_groovy = Path("android/settings.gradle")
app_groovy = Path("android/app/build.gradle")

if settings_kts.exists() and app_kts.exists():
    settings = settings_kts.read_text()
    if 'com.google.gms.google-services' not in settings:
        settings = settings.replace(
            'plugins {',
            'plugins {\n    id("com.google.gms.google-services") version "4.4.2" apply false',
            1,
        )
        settings_kts.write_text(settings)
    app = app_kts.read_text()
    if 'com.google.gms.google-services' not in app:
        app = app.replace(
            'plugins {',
            'plugins {\n    id("com.google.gms.google-services")',
            1,
        )
        app_kts.write_text(app)
elif settings_groovy.exists() and app_groovy.exists():
    settings = settings_groovy.read_text()
    if 'com.google.gms.google-services' not in settings:
        settings = settings.replace(
            'plugins {',
            "plugins {\n    id 'com.google.gms.google-services' version '4.4.2' apply false",
            1,
        )
        settings_groovy.write_text(settings)
    app = app_groovy.read_text()
    if 'com.google.gms.google-services' not in app:
        app = app.replace(
            'plugins {',
            "plugins {\n    id 'com.google.gms.google-services'",
            1,
        )
        app_groovy.write_text(app)
else:
    raise SystemExit("Could not locate generated Android Gradle settings/app files")
print("Configured Google Services Gradle plugin for the existing Firebase app.")
