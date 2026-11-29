#!/usr/bin/env python3
"""Enable Java API desugaring required by flutter_local_notifications."""
from pathlib import Path
import re

kts = Path("android/app/build.gradle.kts")
groovy = Path("android/app/build.gradle")

if kts.exists():
    content = kts.read_text()
    if "isCoreLibraryDesugaringEnabled" not in content:
        pattern = r"(compileOptions\s*\{)"
        if not re.search(pattern, content):
            raise SystemExit("Could not locate Android compileOptions block in build.gradle.kts")
        content = re.sub(pattern, r"\1\n        isCoreLibraryDesugaringEnabled = true", content, count=1)
    if "desugar_jdk_libs" not in content:
        content += '\n\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    kts.write_text(content)
elif groovy.exists():
    content = groovy.read_text()
    if "isCoreLibraryDesugaringEnabled" not in content:
        pattern = r"(compileOptions\s*\{)"
        if not re.search(pattern, content):
            raise SystemExit("Could not locate Android compileOptions block in build.gradle")
        content = re.sub(pattern, r"\1\n        coreLibraryDesugaringEnabled true", content, count=1)
    if "desugar_jdk_libs" not in content:
        content += "\n\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
    groovy.write_text(content)
else:
    raise SystemExit("Android app Gradle file was not generated")
print("Enabled Android core library desugaring.")
