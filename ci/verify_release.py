"""Verify the iPhone archive and exported IPA before upload. Require a single WidgetKit extension and a shared timeline group."""
import argparse
import datetime as dt
import hashlib
import os
from pathlib import Path
import plistlib
import subprocess
import tempfile

BUNDLE_ID = "com.rookiei1.pomodoro"
WIDGET_ID = BUNDLE_ID + ".widgets"


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def command(*args):
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False)
    require(result.returncode == 0, f"Package verification command failed: {args[0]}\n{result.stderr.decode(errors='replace')}")
    return result.stdout


def read_plist(data):
    xml_start = data.find(b"<?xml")
    if xml_start >= 0:
        data = data[xml_start:]
    return plistlib.loads(data)


def read_signed_entitlements(app):
    data = command("/usr/bin/codesign", "--display", "--entitlements", "-", "--xml", str(app))
    try:
        entitlements = read_plist(data)
    except (plistlib.InvalidFileException, ValueError) as error:
        raise RuntimeError("codesign did not return a valid XML entitlements plist; refusing upload") from error
    require(isinstance(entitlements, dict), "Signed entitlements must be a plist dictionary")
    return entitlements


def verify_package(app, team_id, version, build_number, label):
    extension = app / "PlugIns" / "PomodoroWidgets.appex"
    require(list(app.rglob("*.appex")) == [extension] and extension.is_dir(), f"{label}: expected only PomodoroWidgets.appex")
    require(not list(app.rglob("*.app")), f"{label}: unexpected embedded app")
    signer = verify_app(app, team_id, version, build_number, label)
    widget_signer = verify_app(extension, team_id, version, build_number, label + " widget", widget=True)
    require(signer == widget_signer, f"{label}: widget signed by a different certificate")
    return signer


def verify_app(app, team_id, version, build_number, label, widget=False):
    identifier = WIDGET_ID if widget else BUNDLE_ID
    group = f"{team_id}.{BUNDLE_ID}.timeline"
    info = plistlib.loads((app / "Info.plist").read_bytes())
    expected = {
        "CFBundleIdentifier": identifier,
        "CFBundlePackageType": "XPC!" if widget else "APPL",
        "TimelineAccessGroup": group,
        "DTPlatformName": "iphoneos",
        "CFBundleShortVersionString": version,
        "CFBundleVersion": build_number,
    }
    for key, value in expected.items():
        require(info.get(key) == value, f"{label}: {key} must be {value!r}; got {info.get(key)!r}")
    require("iPhoneOS" in info.get("CFBundleSupportedPlatforms", []), f"{label}: iPhoneOS platform is missing")
    executable = info.get("CFBundleExecutable", "")
    require(executable and Path(executable).name == executable and (app / executable).is_file(), f"{label}: app executable is missing")
    if widget:
        require(info.get("NSExtension", {}).get("NSExtensionPointIdentifier") == "com.apple.widgetkit-extension",
                f"{label}: WidgetKit extension point missing")
    else:
        require(info.get("NSSupportsLiveActivities") is True, f"{label}: Live Activities disabled")
    command("/usr/bin/codesign", "--verify", "--deep", "--strict", "--verbose=2", str(app))

    profile_path = app / "embedded.mobileprovision"
    require(profile_path.is_file(), f"{label}: embedded App Store profile is missing")
    profile = read_plist(command("/usr/bin/security", "cms", "-D", "-i", str(profile_path)))
    require(team_id in profile.get("TeamIdentifier", []), f"{label}: provisioning profile Team does not match")
    require("iOS" in profile.get("Platform", []), f"{label}: provisioning profile is not for iOS")
    require(not profile.get("ProvisionsAllDevices", False) and "ProvisionedDevices" not in profile, f"{label}: profile must be App Store distribution")
    expiry = profile.get("ExpirationDate")
    require(isinstance(expiry, dt.datetime), f"{label}: profile expiration is missing")
    require(expiry.replace(tzinfo=dt.timezone.utc) > dt.datetime.now(dt.timezone.utc), f"{label}: provisioning profile has expired")

    profile_entitlements = profile.get("Entitlements", {})
    signed_entitlements = read_signed_entitlements(app)
    prefixes = profile.get("ApplicationIdentifierPrefix", [])
    expected_app_ids = {f"{prefix}.{identifier}" for prefix in prefixes}
    require(profile_entitlements.get("application-identifier") in expected_app_ids, f"{label}: profile Bundle ID is incorrect or wildcard")
    require(signed_entitlements.get("application-identifier") == profile_entitlements.get("application-identifier"), f"{label}: signed application identifier does not match the profile")
    require(profile_entitlements.get("com.apple.developer.team-identifier") == team_id, f"{label}: profile entitlement Team is incorrect")
    require(signed_entitlements.get("com.apple.developer.team-identifier") == team_id, f"{label}: signed entitlement Team is incorrect")
    require(profile_entitlements.get("get-task-allow") is False and signed_entitlements.get("get-task-allow") is False, f"{label}: debugging must be disabled")
    permitted = {
        "application-identifier",
        "com.apple.developer.team-identifier",
        "get-task-allow",
        "beta-reports-active",
        "keychain-access-groups",
    }
    require(set(signed_entitlements) <= permitted, f"{label}: unexpected signed capability; review its App ID and profile")
    require(signed_entitlements.get("keychain-access-groups") == [group],
            f"{label}: missing or unexpected shared keychain group")
    allowed_groups = profile_entitlements.get("keychain-access-groups", [])
    require(group in allowed_groups or f"{team_id}.*" in allowed_groups,
            f"{label}: provisioning profile does not allow the shared timeline group")
    if "beta-reports-active" in signed_entitlements:
        require(
            signed_entitlements["beta-reports-active"] == profile_entitlements.get("beta-reports-active"),
            f"{label}: beta entitlement is not allowed by the profile",
        )

    with tempfile.TemporaryDirectory(prefix="pomodoro-certificate-") as directory:
        prefix = str(Path(directory) / "signer")
        command("/usr/bin/codesign", "--display", f"--extract-certificates={prefix}", str(app))
        leaf = Path(prefix + "0")
        require(leaf.is_file(), f"{label}: signing certificate is missing")
        digest = hashlib.sha256(leaf.read_bytes()).digest()
        allowed = {hashlib.sha256(cert).digest() for cert in profile.get("DeveloperCertificates", [])}
        require(digest in allowed, f"{label}: signing certificate is not included in the provisioning profile")
    print(f"{label}: signature, profile, Team and {version} ({build_number}) passed.")
    return digest


def verify(archive, ipa, team_id, version, build_number):
    apps = list((archive / "Products" / "Applications").glob("*.app"))
    require(len(apps) == 1, "Archive must contain exactly one iPhone app")
    archive_signer = verify_package(apps[0], team_id, version, build_number, "Archive")
    require(ipa.is_file(), "Exported IPA does not exist")
    with tempfile.TemporaryDirectory(prefix="pomodoro-ipa-") as directory:
        command("/usr/bin/ditto", "-x", "-k", str(ipa), directory)
        exported = list((Path(directory) / "Payload").glob("*.app"))
        require(len(exported) == 1, "Exported IPA Payload must contain exactly one iPhone app")
        exported_signer = verify_package(exported[0], team_id, version, build_number, "Exported IPA")
        require(archive_signer == exported_signer, "Archive and exported IPA have different signing certificates")
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as handle:
            handle.write(
                f"### Signed package verification passed\nArchive and exported IPA match `{BUNDLE_ID}` and `{WIDGET_ID}`, Team `{team_id}`, version `{version}` build `{build_number}`.\n"
            )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", required=True, type=Path)
    parser.add_argument("--ipa", required=True, type=Path)
    parser.add_argument("--team-id", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--build-number", required=True)
    arguments = parser.parse_args()
    verify(arguments.archive, arguments.ipa, arguments.team_id, arguments.version, arguments.build_number)
