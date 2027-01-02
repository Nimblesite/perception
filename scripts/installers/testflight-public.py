"""[RELEASE-TESTFLIGHT] Gives the public testers the build `testflight.sh` has just uploaded.

Waits until Apple has processed it, says what to test, adds it to the group with the public link and submits it for
Beta App Review. Apple lets the link install it once approved. Safe to run again: what is done already stays done.
Usage: python3 scripts/installers/testflight-public.py <version>
  APP_STORE_CONNECT_PRIVATE_KEY, APP_STORE_CONNECT_KEY_ID, APP_STORE_CONNECT_ISSUER_ID   the key
"""

import base64
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

APP = "com.nimblesite.PerceptionStudio"
GROUP = "Public Beta"
LOCALE = "en-US"
URL = os.environ.get("APP_STORE_CONNECT_URL", "https://api.appstoreconnect.apple.com")
WAITS, PAUSE = 80, float(os.environ.get("APP_STORE_CONNECT_PAUSE", "30"))
WHAT_TO_TEST = """What changed: https://github.com/Nimblesite/perception/releases/tag/v{version}

Open a song, play it, change a patch and save. Tell us about anything that sounds wrong, stutters or is lost.

Not working yet, or not tested, in the TestFlight copy: song history, songs kept outside the app's own folder, other makers' VST3 \
plug-ins and the AI models. The copy from https://perceptionsynth.studio/download/ is not limited this way."""


def encoded(data: bytes) -> str:
    """Base64 as a JSON Web Token writes it."""
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def raw(der: bytes) -> bytes:
    """Openssl's signature, two DER integers, as the 64 bytes a token holds."""
    numbers, at = b"", 2
    for _ in range(2):
        end = at + 2 + der[at + 1]
        numbers += int.from_bytes(der[at + 2 : end]).to_bytes(32)
        at = end
    return numbers


def token() -> str:
    """Make a login for the next few minutes, signed with the key."""
    now = int(time.time())
    header = {
        "alg": "ES256",
        "kid": os.environ["APP_STORE_CONNECT_KEY_ID"],
        "typ": "JWT",
    }
    claims = {
        "iss": os.environ["APP_STORE_CONNECT_ISSUER_ID"],
        "iat": now,
        "exp": now + 600,
    }
    claims["aud"] = "appstoreconnect-v1"
    said = ".".join(encoded(json.dumps(part).encode()) for part in (header, claims))
    with tempfile.TemporaryDirectory() as held:  # only this user can open it
        key = pathlib.Path(held, "key.p8")
        key.write_text(os.environ["APP_STORE_CONNECT_PRIVATE_KEY"] + "\n")
        sign = ["openssl", "dgst", "-sha256", "-sign", str(key)]
        der = subprocess.run(
            sign, input=said.encode(), capture_output=True, check=True
        ).stdout
    return f"{said}.{encoded(raw(der))}"


def ask(method: str, path: str, body: dict | None = None, **query: str) -> dict:
    """Send one request to App Store Connect; a refusal ends the run with Apple's own words."""
    address = f"{URL}/v1/{path}" + (
        f"?{urllib.parse.urlencode(query)}" if query else ""
    )
    headers = {"Authorization": f"Bearer {token()}", "Content-Type": "application/json"}
    sent = json.dumps({"data": body}).encode() if body is not None else None
    request = urllib.request.Request(address, sent, headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=60) as reply:
            return json.loads(reply.read() or b"{}")
    except urllib.error.HTTPError as refused:
        sys.exit(
            f"::error::{method} {path}: {refused.code} {refused.read().decode(errors='replace')}"
        )


def one(path: str, what: str, **query: str) -> dict:
    """Find the only thing that matches."""
    found = ask("GET", path, **query)["data"]
    if len(found) != 1:
        sys.exit(f"::error::App Store Connect has {len(found)} of {what}, not 1")
    return found[0]


def processed(app: str, version: str) -> str:
    """Wait for Apple to process the build; its identifier."""
    query = {
        "filter[app]": app,
        "filter[version]": version,
        "filter[preReleaseVersion.version]": version,
    }
    for turn in range(WAITS):
        if turn:
            time.sleep(PAUSE)
        for build in ask("GET", "builds", **query)["data"]:
            state = build["attributes"]["processingState"]
            if state == "VALID":
                return build["id"]
            if state != "PROCESSING":
                sys.exit(f"::error::Apple refused build {version}: {state}")
    sys.exit(
        f"::error::Apple has not processed build {version} yet; run this job again later"
    )


def linked(kind: str, identifier: str) -> dict:
    """Name another record."""
    return {"data": {"type": kind, "id": identifier}}


def describe(build: str, version: str) -> None:
    """Say what to test, over what is there."""
    text = {"whatsNew": WHAT_TO_TEST.format(version=version)}
    kind = "betaBuildLocalizations"
    for held in ask("GET", f"builds/{build}/{kind}")["data"]:
        if held["attributes"]["locale"] == LOCALE:
            ask(
                "PATCH",
                f"{kind}/{held['id']}",
                {"type": kind, "id": held["id"], "attributes": text},
            )
            return
    relation = {"build": linked("builds", build)}
    ask(
        "POST",
        kind,
        {
            "type": kind,
            "attributes": {"locale": LOCALE, **text},
            "relationships": relation,
        },
    )


def main(version: str) -> None:
    """Give the public testers this version."""
    app = one("apps", f"the app {APP}", **{"filter[bundleId]": APP})["id"]
    group = one(
        "betaGroups",
        f"the group {GROUP}",
        **{"filter[app]": app, "filter[name]": GROUP},
    )["id"]
    build = processed(app, version)
    describe(build, version)
    members = [{"type": "builds", "id": build}]
    ask("POST", f"betaGroups/{group}/relationships/builds", members)
    kind = "betaAppReviewSubmissions"
    review = ask("GET", kind, **{"filter[build]": build})["data"]
    if not review:
        review = [
            ask(
                "POST",
                kind,
                {"type": kind, "relationships": {"build": linked("builds", build)}},
            )["data"]
        ]
    print(
        f"testflight-public.py: {version} is in {GROUP}; review: {review[0]['attributes']['betaReviewState']}"
    )


if __name__ == "__main__":
    main(sys.argv[1])
