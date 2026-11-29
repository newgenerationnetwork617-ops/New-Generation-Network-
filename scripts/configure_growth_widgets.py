#!/usr/bin/env python3
"""Add reading-progress and prayer-prompt Android home-screen widgets."""
from pathlib import Path
import re

manifest = Path("android/app/src/main/AndroidManifest.xml")
main_activity = next(Path("android/app/src/main/kotlin").rglob("MainActivity.kt"), None)
if main_activity is None or not manifest.exists():
    raise SystemExit("Android scaffold is missing")
match = re.search(r"^package\s+([A-Za-z0-9_.]+)", main_activity.read_text(), re.M)
if not match:
    raise SystemExit("Could not determine Android package")
package = match.group(1)
kotlin = Path("android/app/src/main/kotlin") / Path(*package.split(".")) / "NgnHomeWidgetProviders.kt"
source = kotlin.read_text()
extra = r'''

class BibleProgressWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val data = HomeWidgetPlugin.getData(context)
        ids.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.ngn_bible_progress_widget)
            views.setTextViewText(R.id.ngn_progress_value, data.getString("ngn_reading_progress", "Start reading"))
            views.setTextViewText(R.id.ngn_progress_detail, data.getString("ngn_reading_progress_detail", "Track the chapters you have read"))
            launchHolyWord(context, id)?.let { views.setOnClickPendingIntent(R.id.ngn_progress_root, it) }
            manager.updateAppWidget(id, views)
        }
    }
}

class PrayerPromptWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val data = HomeWidgetPlugin.getData(context)
        ids.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.ngn_prayer_prompt_widget)
            views.setTextViewText(R.id.ngn_prayer_prompt_text, data.getString("ngn_prayer_reminder", "Pause and spend a moment in prayer."))
            launchHolyWord(context, id)?.let { views.setOnClickPendingIntent(R.id.ngn_prayer_prompt_root, it) }
            manager.updateAppWidget(id, views)
        }
    }
}
'''
if "class BibleProgressWidgetProvider" not in source:
    kotlin.write_text(source + extra)

res = Path("android/app/src/main/res")
(res / "layout").mkdir(parents=True, exist_ok=True)
(res / "xml").mkdir(parents=True, exist_ok=True)

def layout(name, root_id, title, title_id, title_text, body_id, body_text):
    return f'''<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/{root_id}" android:layout_width="match_parent"
    android:layout_height="match_parent" android:orientation="vertical"
    android:padding="16dp" android:gravity="center_vertical"
    android:background="@drawable/ngn_widget_background">
    <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
        android:text="{title}" android:textColor="#8A6410" android:textStyle="bold" android:textSize="11sp"/>
    <TextView android:id="@+id/{title_id}" android:layout_width="match_parent"
        android:layout_height="wrap_content" android:layout_marginTop="8dp"
        android:text="{title_text}" android:textColor="#171717" android:textStyle="bold" android:textSize="19sp"/>
    <TextView android:id="@+id/{body_id}" android:layout_width="match_parent"
        android:layout_height="wrap_content" android:layout_marginTop="6dp"
        android:text="{body_text}" android:textColor="#292929" android:textSize="13sp"
        android:maxLines="3" android:ellipsize="end"/>
</LinearLayout>
'''

(res / "layout/ngn_bible_progress_widget.xml").write_text(layout(
    "ngn_bible_progress_widget", "ngn_progress_root", "HOLY WORD • READING PROGRESS",
    "ngn_progress_value", "0 chapters read", "ngn_progress_detail", "Your reading journey"
))
(res / "layout/ngn_prayer_prompt_widget.xml").write_text(layout(
    "ngn_prayer_prompt_widget", "ngn_prayer_prompt_root", "HOLY WORD • PRAYER REMINDER",
    "ngn_prayer_prompt_text", "Take a moment to pray", "ngn_prayer_prompt_hint", "Tap to open your private prayer journal"
))
(res / "xml/ngn_bible_progress_widget_info.xml").write_text('''<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:minWidth="160dp" android:minHeight="100dp"
    android:initialLayout="@layout/ngn_bible_progress_widget"
    android:resizeMode="horizontal|vertical" android:widgetCategory="home_screen" />
''')
(res / "xml/ngn_prayer_prompt_widget_info.xml").write_text('''<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:minWidth="160dp" android:minHeight="100dp"
    android:initialLayout="@layout/ngn_prayer_prompt_widget"
    android:resizeMode="horizontal|vertical" android:widgetCategory="home_screen" />
''')

manifest_text = manifest.read_text()
receivers = f'''
        <receiver android:name="{package}.BibleProgressWidgetProvider" android:exported="true" android:label="Bible Reading Progress">
            <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE" /></intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/ngn_bible_progress_widget_info" />
        </receiver>
        <receiver android:name="{package}.PrayerPromptWidgetProvider" android:exported="true" android:label="Prayer Reminder">
            <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE" /></intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/ngn_prayer_prompt_widget_info" />
        </receiver>
'''
if "BibleProgressWidgetProvider" not in manifest_text:
    manifest_text = manifest_text.replace("</application>", receivers + "\n    </application>")
manifest.write_text(manifest_text)
print("Configured Bible Reading Progress and Prayer Reminder widgets")
