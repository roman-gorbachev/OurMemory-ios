"""Inspect an unsigned iPhoneOS Release product offline. Never print configuration values."""
import plistlib
import sys
from pathlib import Path


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def read(path):
    with path.open("rb") as stream:
        return plistlib.load(stream)


if len(sys.argv) != 2:
    raise SystemExit("Usage: python3 agents/ios-release-check.py /path/to/OurMemory.app")
app = Path(sys.argv[1])
info = read(app / "Info.plist")
require(info["CFBundleIdentifier"] == "com.gorman.ourmemory", "Wrong app identifier")
require(info["CFBundleSupportedPlatforms"] == ["iPhoneOS"], "Device build required")
require(not any(app.rglob("*.xctest")), "Test bundle in release")
require((app / info["CFBundleExecutable"]).is_file(), "Executable missing")
require(info.get("MapKitApiKey") and "$(" not in info["MapKitApiKey"], "Missing MapKit key")
config = read(app / "GoogleService-Info.plist")
require(config["BUNDLE_ID"] == info["CFBundleIdentifier"], "Firebase bundle mismatch")
require(config["PROJECT_ID"] == "chatroom-85fb8", "Unexpected Firebase project")
require(any(config["REVERSED_CLIENT_ID"] in item["CFBundleURLSchemes"]
            for item in info["CFBundleURLTypes"]), "Missing Google callback")
manifest = read(app / "PrivacyInfo.xcprivacy")
require(any(entry["NSPrivacyAccessedAPIType"] == "NSPrivacyAccessedAPICategoryUserDefaults"
            and "CA92.1" in entry["NSPrivacyAccessedAPITypeReasons"]
            for entry in manifest["NSPrivacyAccessedAPITypes"]), "UserDefaults reason missing")
for locale in ("ru", "be", "en", "zh-Hans"):
    require((app / (locale + ".lproj") / "Localizable.strings").is_file(), "Missing " + locale)
entitlements = read(Path(__file__).resolve().parents[1] / "Config/Release.entitlements")
require(entitlements["com.apple.developer.devicecheck.appattest-environment"] == "production",
        "App Attest source configuration mismatch")
require("applinks:chatroom-85fb8.web.app" in entitlements["com.apple.developer.associated-domains"],
        "Associated domains source configuration mismatch")
print("Release package and source entitlements verified offline. Signature and services not checked.")
