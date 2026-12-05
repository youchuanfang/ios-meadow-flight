"""Pick an installed simulator and share its exact Xcode path and UDID with later steps."""
import json
import os
from pathlib import Path
import re
import subprocess


def version(text):
    return tuple(int(number) for number in re.findall(r"\d+", text))


def run(env, *args):
    return subprocess.check_output(args, env=env, text=True).strip()


def select():
    preferred = Path("/Applications/Xcode_16.4.app/Contents/Developer")
    default = Path(subprocess.check_output(["xcode-select", "-p"], text=True).strip())
    others = sorted(Path("/Applications").glob("Xcode_*.app"), key=lambda p: version(p.name), reverse=True)
    candidates = [preferred, default, *(path / "Contents/Developer" for path in others)]
    for developer in dict.fromkeys(path.resolve() for path in candidates if path.exists()):
        env = {**os.environ, "DEVELOPER_DIR": str(developer)}
        try:
            sdk = version(run(env, "xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"))
            runtimes = json.loads(run(env, "xcrun", "simctl", "list", "runtimes", "-j"))["runtimes"]
            devices = json.loads(run(env, "xcrun", "simctl", "list", "devices", "available", "-j"))["devices"]
        except subprocess.CalledProcessError:
            continue
        runtimes.sort(key=lambda row: (row["version"] == "18.5", version(row["version"])), reverse=True)
        for runtime in runtimes:
            number = version(runtime["version"])
            if not runtime["isAvailable"] or ".iOS-" not in runtime["identifier"] or number[0] != sdk[0] or number > sdk:
                continue
            iphones = [row for row in devices.get(runtime["identifier"], [])
                       if row.get("isAvailable") and row["name"].startswith("iPhone")]
            if iphones:
                device = max(iphones, key=lambda row: (row["name"] == "iPhone 16",
                             bool(re.fullmatch(r"iPhone \d+", row["name"])), version(row["name"])))
                print(f'{run(env, "xcodebuild", "-version")} / {runtime["name"]} / {device["name"]} / {device["udid"]}')
                return developer, device["udid"]
    raise SystemExit("No installed Xcode with a matching iOS runtime and iPhone simulator")


if __name__ == "__main__":
    developer, udid = select()
    with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as output:
        output.write(f"DEVELOPER_DIR={developer}\nSIMULATOR_UDID={udid}\n")
