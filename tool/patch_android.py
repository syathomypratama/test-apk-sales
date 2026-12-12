#!/usr/bin/env python3
"""Patch folder android/ hasil `flutter create` supaya siap build:
- tambah permission di AndroidManifest.xml
- tambah <queries> untuk membuka link peta (url_launcher)
- set nama aplikasi
- set minSdk 24 (dibutuhkan plugin record/geolocator)

Aman dijalankan berulang kali.
Pakai:  python3 tool/patch_android.py
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MANIFEST = ROOT / "android/app/src/main/AndroidManifest.xml"
APP_LABEL = "Sales Field Test"

PERMISSIONS = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.CAMERA",
    "android.permission.RECORD_AUDIO",
]

QUERIES = """    <queries>
        <intent>
            <action android:name="android.intent.action.VIEW" />
            <data android:scheme="https" />
        </intent>
        <intent>
            <action android:name="android.media.action.IMAGE_CAPTURE" />
        </intent>
    </queries>
"""


def patch_manifest():
    if not MANIFEST.exists():
        sys.exit("android/ belum ada. Jalankan dulu: flutter create --platforms=android .")
    s = MANIFEST.read_text()

    missing = [p for p in PERMISSIONS if f'android:name="{p}"' not in s]
    if missing:
        block = "".join(f'    <uses-permission android:name="{p}" />\n' for p in missing)
        s = re.sub(r"(<manifest[^>]*>\s*\n)", lambda m: m.group(1) + block, s, count=1)

    if "android.media.action.IMAGE_CAPTURE" not in s:
        s = s.replace("</manifest>", QUERIES + "</manifest>")

    s = re.sub(r'android:label="[^"]*"', f'android:label="{APP_LABEL}"', s, count=1)
    MANIFEST.write_text(s)
    print("✓ AndroidManifest.xml dipatch")


def patch_gradle():
    for name in ("build.gradle.kts", "build.gradle"):
        f = ROOT / "android/app" / name
        if not f.exists():
            continue
        s = f.read_text()
        s2 = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 24", s)
        s2 = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 24", s2)
        s2 = re.sub(r"minSdk\s*=\s*(1\d|2[0-3])\b", "minSdk = 24", s2)
        s2 = re.sub(r"minSdkVersion\s+(1\d|2[0-3])\b", "minSdkVersion 24", s2)
        f.write_text(s2)
        print(f"✓ {name}: minSdk 24")
        return
    print("! build.gradle tidak ditemukan, minSdk tidak diubah")


if __name__ == "__main__":
    patch_manifest()
    patch_gradle()
