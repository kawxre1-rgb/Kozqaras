"""
`flutter create .` командасынан кейін бір рет іске қосыңыз:
    python setup_platforms.py

Android және iOS баптауларына камера, микрофон, орын, интернет рұқсаттарын
және SOS үшін SMS / қоңырау / WhatsApp сілтемелерін қосады. Қайта іске қоссаңыз да зиян жоқ.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).parent

ANDROID_PERMS = [
    "android.permission.INTERNET",
    "android.permission.CAMERA",
    "android.permission.RECORD_AUDIO",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
]

ANDROID_QUERIES = """        <intent>
            <action android:name="android.intent.action.SENDTO" />
            <data android:scheme="sms" />
        </intent>
        <intent>
            <action android:name="android.intent.action.DIAL" />
            <data android:scheme="tel" />
        </intent>
        <intent>
            <action android:name="android.intent.action.VIEW" />
            <data android:scheme="https" />
        </intent>
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
"""

IOS_KEYS = {
    "NSCameraUsageDescription": "Камера айналаңызды сипаттау үшін керек.",
    "NSMicrophoneUsageDescription": "Микрофон дауыспен басқару үшін керек.",
    "NSLocationWhenInUseUsageDescription": "SOS хабарламасына орныңызды қосу үшін керек.",
    "NSPhotoLibraryUsageDescription": "Галереядан сурет таңдау үшін керек.",
    "NSLocalNetworkUsageDescription": "Компьютердегі серверге қосылу үшін керек.",
}


def patch_android():
    manifest = ROOT / "android/app/src/main/AndroidManifest.xml"
    if not manifest.exists():
        print("⚠️  Android табылмады. Алдымен: flutter create . --platforms=android,ios")
        return False
    s = manifest.read_text(encoding="utf-8")
    for perm in ANDROID_PERMS:
        if perm not in s:
            s = s.replace("<application", f'<uses-permission android:name="{perm}" />\n    <application', 1)
    if "usesCleartextTraffic" not in s:  # компьютердегі http:// серверге қосылу үшін
        s = s.replace("<application", '<application\n        android:usesCleartextTraffic="true"', 1)
    if 'android:scheme="sms"' not in s:
        if "<queries>" in s:
            s = s.replace("<queries>", "<queries>\n" + ANDROID_QUERIES, 1)
        else:
            s = s.replace("</manifest>", "    <queries>\n" + ANDROID_QUERIES + "    </queries>\n</manifest>")
    manifest.write_text(s, encoding="utf-8")
    print("✅ AndroidManifest.xml жаңартылды")

    # Кейбір пакеттерге Android 7.0 (API 24) және одан жоғары керек
    for name in ("build.gradle.kts", "build.gradle"):
        g = ROOT / "android/app" / name
        if g.exists():
            t = g.read_text(encoding="utf-8")
            t2 = re.sub(r"minSdk(Version)?\s*=?\s*flutter\.minSdkVersion",
                        lambda m: "minSdk = 24" if name.endswith("kts") else "minSdkVersion 24", t)
            if t2 != t:
                g.write_text(t2, encoding="utf-8")
                print(f"✅ {name}: minSdk = 24")
    return True


def patch_ios():
    plist = ROOT / "ios/Runner/Info.plist"
    if not plist.exists():
        print("⚠️  iOS табылмады (iPhone үшін Mac + Xcode керек).")
        return False
    s = plist.read_text(encoding="utf-8")
    add = ""
    for k, v in IOS_KEYS.items():
        if f"<key>{k}</key>" not in s:
            add += f"\t<key>{k}</key>\n\t<string>{v}</string>\n"
    if "<key>LSApplicationQueriesSchemes</key>" not in s:
        add += ("\t<key>LSApplicationQueriesSchemes</key>\n\t<array>\n\t\t<string>sms</string>\n"
                "\t\t<string>tel</string>\n\t\t<string>whatsapp</string>\n\t\t<string>https</string>\n\t</array>\n")
    if "<key>NSAppTransportSecurity</key>" not in s:  # http:// сервер үшін
        add += "\t<key>NSAppTransportSecurity</key>\n\t<dict>\n\t\t<key>NSAllowsArbitraryLoads</key>\n\t\t<true/>\n\t</dict>\n"
    if add:
        i = s.rfind("</dict>")
        s = s[:i] + add + s[i:]
        plist.write_text(s, encoding="utf-8")
    print("✅ Info.plist жаңартылды")

    podfile = ROOT / "ios/Podfile"
    if podfile.exists():
        p = podfile.read_text(encoding="utf-8")
        p2 = re.sub(r"^#\s*platform :ios, '[\d.]+'", "platform :ios, '14.0'", p, flags=re.M)
        if p2 != p:
            podfile.write_text(p2, encoding="utf-8")
            print("✅ Podfile: iOS 14.0")
    return True


if __name__ == "__main__":
    ok = patch_android() | patch_ios()
    sys.exit(0 if ok else 1)
