#!/usr/bin/env python3
"""Configures the android/ folder that `flutter create` generates:
permissions, notification receivers, app id, icons, splash colour, the
alert sound, release signing and core library desugaring.

Safe to run more than once:  python3 tool/patch_platforms.py
"""
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP_ID = "com.gacharya.wheredidipark"
LABEL = "Where Did I Park?"

PERMISSIONS = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_LOCATION",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.VIBRATE",
    "android.permission.WAKE_LOCK",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.SCHEDULE_EXACT_ALARM",
]

RECEIVERS = """
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>"""

SIGNING = """
    signingConfigs {
        create("release") {
            val ks = System.getenv("WDIP_KEYSTORE")
            if (ks != null && file(ks).exists()) {
                storeFile = file(ks)
                storePassword = System.getenv("WDIP_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("WDIP_KEY_ALIAS")
                keyPassword = System.getenv("WDIP_KEYSTORE_PASSWORD")
            }
        }
    }
"""

RELEASE_SIGNING = (
    'signingConfig = if (System.getenv("WDIP_KEYSTORE") != null) '
    'signingConfigs.getByName("release") else signingConfigs.getByName("debug")'
)


def read(p):
    return p.read_text(encoding="utf-8")


def write(p, s):
    p.write_text(s, encoding="utf-8")
    print(f"  patched {p.relative_to(ROOT)}")


def manifest():
    m = ROOT / "android/app/src/main/AndroidManifest.xml"
    s = read(m)
    add = "".join(f'    <uses-permission android:name="{p}"/>\n' for p in PERMISSIONS if f'"{p}"' not in s)
    if add:
        s = s.replace("<application", add + "    <application", 1)
    s = re.sub(r'android:label="[^"]*"', f'android:label="{LABEL}"', s, count=1)
    if "ScheduledNotificationReceiver" not in s:
        s = s.replace("</application>", RECEIVERS + "\n    </application>", 1)
    write(m, s)


def gradle():
    g = ROOT / "android/app/build.gradle.kts"
    if not g.exists():
        sys.exit("Expected android/app/build.gradle.kts (Kotlin DSL) from a current `flutter create`.")
    s = read(g)
    s = re.sub(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{APP_ID}"', s)
    s = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", s)
    if "isCoreLibraryDesugaringEnabled" not in s:
        s = re.sub(r"compileOptions\s*\{", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", s, count=1)
    if 'create("release")' not in s:
        s = re.sub(r"\n([ \t]*)buildTypes\s*\{", "\n" + SIGNING.rstrip("\n") + r"\n\n\1buildTypes {", s, count=1)
    s = s.replace('signingConfig = signingConfigs.getByName("debug")', RELEASE_SIGNING)
    if "checkReleaseBuilds" not in s:
        s = re.sub(r"\n([ \t]*)buildTypes\s*\{", r"\n\1lint {\n\1    checkReleaseBuilds = false\n\1}\n\n\1buildTypes {", s, count=1)
    if "desugar_jdk_libs" not in s:
        s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    write(g, s)

    root = ROOT / "android/build.gradle.kts"
    s = read(root)
    if "lintVital" not in s:
        s += (
            "\n// Release lint runs on every plugin module and can crash on some of them;"
            "\n// it adds nothing to the APK itself.\n"
            'subprojects {\n    tasks.matching { it.name.startsWith("lintVital") }.configureEach { enabled = false }\n}\n'
        )
        write(root, s)


def resources():
    src = ROOT / "tool/android-res"
    dst = ROOT / "android/app/src/main/res"
    for f in src.rglob("*"):
        if f.is_file():
            target = dst / f.relative_to(src)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(f, target)
    print("  copied icons, splash colours and sound into android/app/src/main/res")


def web():
    """Name, colours and icons for the browser version (installable as a web app)."""
    import json

    src = ROOT / "tool/web-res"
    for f in src.rglob("*"):
        if f.is_file():
            target = ROOT / "web" / f.relative_to(src)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(f, target)
    m = ROOT / "web/manifest.json"
    data = json.loads(read(m))
    data.update({
        "name": LABEL,
        "short_name": LABEL,
        "description": "Save exactly where I parked and find my way back to it.",
        "background_color": "#F4F3EF",
        "theme_color": "#F4F3EF",
        "orientation": "portrait",
    })
    write(m, json.dumps(data, indent=2) + "\n")
    html = ROOT / "web/index.html"
    s = read(html)
    s = re.sub(r"<title>.*?</title>", f"<title>{LABEL}</title>", s, flags=re.S)
    s = re.sub(r'<meta name="description" content="[^"]*">',
               '<meta name="description" content="Save exactly where I parked and find my way back to it.">', s)
    s = re.sub(r'<meta name="apple-mobile-web-app-title" content="[^"]*">',
               f'<meta name="apple-mobile-web-app-title" content="{LABEL}">', s)
    if 'name="theme-color"' not in s:
        s = s.replace("</head>", '  <meta name="theme-color" content="#F4F3EF">\n</head>', 1)
    write(html, s)


if __name__ == "__main__":
    if (ROOT / "android").exists():
        manifest()
        gradle()
        resources()
    if (ROOT / "web").exists():
        web()
    if not (ROOT / "android").exists() and not (ROOT / "web").exists():
        sys.exit("Run `flutter create --platforms=android,web --org com.gacharya --project-name where_did_i_park .` first.")
    print("Done.")
