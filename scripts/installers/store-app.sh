#!/usr/bin/env bash
# [RELEASE-TESTFLIGHT] Makes a copied "Perception Studio.app" start as the App Store wants: by its native host, not by the disk image's
# launcher script. What that script gives the host is asked of the script itself: its arguments go to osprey-arguments.json, where
# ${RESOURCES} is the host's own folder, and its environment to Info.plist. TestFlight installs in /Applications, so a path in the
# environment can be a fixed one.
# Usage: scripts/installers/store-app.sh <app>
set -euo pipefail
app=$(cd "$1" && pwd)
info="$app/Contents/Info.plist"
macos="$app/Contents/MacOS"
launcher="$macos/$(plutil -extract CFBundleExecutable raw "$info")"
host=ferroui-osprey-native
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mv "$macos/$host" "$work/$host"
printf '#!/bin/bash\nprintf "%%s\\0" "$@" > "%s"\nenv -0 > "%s"\n' "$work/arguments" "$work/environment" > "$macos/$host"
chmod +x "$macos/$host"
env -i HOME="$HOME" PATH="$PATH" "$launcher"
mv "$work/$host" "$macos/$host"
rm "$launcher"
python3 - "$work" "$app" "$host" <<'START'
import json, os, plistlib, sys
work, app, host = sys.argv[1:]
told = lambda name: open(f"{work}/{name}").read().split("\0")[:-1]
arguments = [a.replace(app + "/Contents/", "${RESOURCES}/../", 1) for a in told("arguments")]
if "--timeline" not in arguments or any(a.startswith("/") for a in arguments):
    sys.exit(f"store-app.sh: the launcher gives arguments the store's app can't use: {arguments}")
json.dump(arguments, open(app + "/Contents/Resources/osprey-arguments.json", "w"))
# codesign takes a file in MacOS for a program, so the host finds a link there.
os.symlink("../Resources/osprey-arguments.json", app + "/Contents/MacOS/osprey-arguments.json")
with open(app + "/Contents/Info.plist", "rb") as source: info = plistlib.load(source)
info |= {"CFBundleExecutable": host, "CFBundleIdentifier": "com.nimblesite.PerceptionStudio",
         "LSApplicationCategoryType": "public.app-category.music",
         # No program in the app holds or links any encryption. Unsaid, Apple keeps each build from its testers until someone answers.
         "ITSAppUsesNonExemptEncryption": False,
         "LSEnvironment": {k: v.replace(app, "/Applications/Perception Studio.app")
                           for k, v in (e.split("=", 1) for e in told("environment")) if k.startswith(("OSPREY_", "PERCEPTION_"))}}
with open(app + "/Contents/Info.plist", "wb") as target: plistlib.dump(info, target)
START
