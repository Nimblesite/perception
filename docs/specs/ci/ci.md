# Continuous integration [CI]

## Lint [CI-LINT]

Every Perception project (`src/osc`, `src/osc/tests`, `src/synth`, `src/synth/tests`, `src/studio`, `src/studio/render`, `src/studio/test`, `src/proofs/guarantees`, `src/proofs/ir/drive`, `scripts/proof/spectral`, Light Orchestra and each hunt driver) is checked with `osprey --check --warnings-as-errors`. One warning fails `make lint`, `make ci` and the CI build phase. A warning is fixed in the source. It is never silenced: no `--no-warnings`, no `[lints]` level lowered to `allow` or `info`, except where a specification sets that level ([DOC-EXPORT-EXAMPLE-REQUIRED]: applications allow `unexampled-export`; the synth package denies it).

Every Osprey source under `src/osc`, `src/synth`, `src/studio` and `src/osprey/examples/pocket_orchestra` is formatted: `osprey fmt --check` with the compiler at `scripts/osprey-version` fails on any file it would change. `make fmt` is not a target; run `osprey fmt src/osc src/synth src/studio src/osprey/examples/pocket_orchestra`.

`scripts/make/perception.mk` stands alone (it no longer includes ospreylang's `Makefile` [REPO-SPLIT-DISTRIBUTION]). Every project's `osprey.toml` is verified against `LINT_PROJECTS` so no project silently escapes `--warnings-as-errors`; the only manifests left out are `scripts/packages`, which only pins the registry lock, and `src/studio`, checked as the project osprey-pkg writes from it. A project whose sources are fetched, such as the guarantees judge, has them laid first by `make packages` and `perception-lint`: a missing source root fails lint.

`scripts/lint.sh` checks the rest of the checkout at pinned tool versions (through `uvx`), so a laptop and CI agree:

| Check | Tool |
|---|---|
| Every Osprey project is in `LINT_PROJECTS`, so `perception-lint` checks it with warnings as errors | `git ls-files`, `make` |
| No build reads ospreylang's tree (its workspace, compiler sources or FerroUI's Cargo source) [REPO-SPLIT-DISTRIBUTION] | `git grep` |
| Every workflow `uses:` resolves to a published tag or branch (`astral-sh/setup-uv@v10` never existed and failed CI before any step ran) | `git ls-remote` |
| Shell scripts | shellcheck 0.11.0 |
| Python lint and format | ruff 0.15.17 |
| C, C++ and Objective-C++ format (`.clang-format`) | clang-format 23.1.5 |
| JavaScript parses | `node --check` |
| Duplication at or under `.deslop.toml`'s ceiling, which only goes down | deslop |

`make lint` runs both halves; `make ci` and the CI build phase run them before any test.

## Hunt [CI-HUNT]

`make _perception-hunt` runs [`osprey hunt`](https://www.ospreylang.dev/docs/hunt/) (KLEE symbolic execution) on every driver in `HUNT_DRIVERS` (`scripts/make/perception.mk`). A driver is a small program under `src/osc/hunt/`, `src/synth/hunt/` or `src/studio/hunt/` that reads standard input (each byte one above the value it stands for, so a zero byte, which ends standard input, is reachable) and hands it to code that reads untrusted bytes, both whole and spliced into an input that is otherwise valid so the search starts past the first check:

| Driver | Reads | Through |
|---|---|---|
| `src/synth/hunt/wave` | A WAV file: raw, behind a RIFF header, and as format fields plus samples | `WaveImport::decode` |
| `src/synth/hunt/worker` | A VST3 worker reply: PCM words and a clip behind a valid handshake | `PcmWords`, `HostResponses::clip` |
| `src/studio/hunt/project` | A song project: the whole file, and its tempo, meter, decay and pitch | `SongFiles::decode` |
| `src/studio/hunt/plugin` | The worker's class inventory, folder inventory and descriptor | `PluginDocuments` |
| `src/osc/hunt/packet` | An OSC datagram: raw, behind an address, behind the tags `,ifsb`, and as a bundle's elements | `Osc::decode`, `Osc::encode` |
| `src/studio/hunt/osc` | An OSC datagram routed to OSC in modules: raw, as a note's pitch and velocity, and as a control's number and value | `OscRoutes::received` |

The gate fails on a finding of any verdict (reproduced, KLEE-only or unmodelled), on a driver that fails to build and on a driver that completes no path within `HUNT_TIME`. Paths cut at the budget do not fail it: an empty report is not a proof, and what must hold for every input is proved ([SYNTH-DSP-PROOFS]). KLEE concretises floats, so numeric code keeps its oracle tests. Code that parses bytes from a file, a worker or the network lands with a driver. A finding is fixed test-first: the input becomes a journey assertion before the fix (the first run found that a bare JSON number opened as an untitled project at 0 bpm; `emptyProjectJourney`). Drivers are linted like every other project ([CI-LINT]).

## Jobs [CI-JOBS]

A fast change-detection job (`scripts/ci-changes.mjs`, fail-safe to all suites on `main` pushes, manual dispatches, core toolchain edits or unrecognized paths) skips unaffected heavy suites on pull requests without weakening any check: docs, plans and website-only changes run only the relevant checks instead of rebuilding every binary. Build (lint everything but Osprey, Deslop duplication gate, and website build when touched — whose site-local CSS/JS URLs carry content hashes [WEBSITE-ASSET-VERSIONS]) runs beside Lint Osprey (every project with warnings as errors, heaviest first, on Linux and macOS, whose compilers have not always reported the same warnings, using `scripts/osprey-once.sh` so `_studio-app` writes `.osprey/build/osprey.toml` without compiling an unused binary) → in parallel: the canary on Linux (with line coverage) and macOS (`make test` / `perception.mk canary` [REPO-SPLIT-CANARY], also run by ospreylang on every build, whose timed playback checks run after the test suites so load cannot fail them), the synthesis and generated proofs (batched kernel replay across `gc`, `arc` and `wasm32` in parallel, with parallel Lean formula checks and parallel source-mutation checks), the VST3 worker on macOS ([SYNTH-HOST-VST]), Perception Studio on macOS (built once via `make _studio-bundle` in the released FerroUI host, packed into `Perception-Studio-macos-arm64.dmg` by `scripts/installers/macos.sh`, installed out of that `.dmg`, verified by `codesign` and `src/studio/bundle-check.sh` [DAW-HOST-FERROUI], and then exercised directly from that exact installed `.dmg` app for smoke, nine-bar live Master playback, real-time playback rate and all parallel Studio goldens [STUDIO-GOLDENS] with zero repeated builds), the Windows and Linux installers (`installers.yml`, compiling app and renderer in parallel), and Light Orchestra on macOS (its audio ring raced under the address and undefined-behaviour sanitizers, then the native server driven by Chromium and WebKit phone browsers with the PCM captured; its three journeys run in the canary) → the coverage gate. `CI` is the one required check and passes only when every selected job succeeds and unselected jobs were skipped solely because their inputs did not change. Every job uses the released compiler at `scripts/osprey-version` and the registry packages in `scripts/packages/osprey.lock` [REPO-SPLIT-DISTRIBUTION]. The hunt is out of CI at the user's direction and runs locally ([CI-HUNT]).

## Release [RELEASE-INSTALLERS]

**A release is Perception Studio's installers: one for Mac, one for Windows and one for Linux.** It is what a musician downloads, installs and opens. It is never source code: no source archive is uploaded to a release, and a release with any installer missing is not published.

**It also includes the VST3 installers:** Perception Modular, the VST3 version of Perception that other DAWs load ([STUDIO-VST](../studio/vst3-instrument.md)). v0.10.0 alone shipped without them. Every later release includes them, and the workflow publishes exactly these five files.

| Installer | What it does | Built and proven by |
|---|---|---|
| `Perception-Studio-macos-arm64.dmg` | A disk image: drag Perception Studio to Applications. Apple silicon, macOS 12 or later [DAW-MACOS-INSTALL] | `scripts/installers/macos.sh` copies the app out of the image and runs `src/studio/bundle-check.sh` on it |
| `Perception-Studio-windows-x64-setup.exe` | A setup program for the person who runs it, with a Start menu entry and an uninstaller. 64-bit Windows [DAW-WINDOWS-INSTALL] | `scripts/installers/windows.sh`, then `windows-check.ps1` installs it, opens it, renders a song and uninstalls it |
| `Perception-Studio-linux-x64.deb` | A Debian/Ubuntu package with a desktop entry, application icon and `perception-studio` command. 64-bit x86_64 Linux [DAW-LINUX-INSTALL] | `scripts/installers/linux.sh`, then `linux-check.sh` installs it, opens it headless, renders a song and uninstalls it |
| `Perception-Modular-macos-arm64.pkg` | Puts the VST3 in `/Library/Audio/Plug-Ins/VST3`, where every DAW looks. Apple silicon [STUDIO-VST] | `scripts/installers/vst3-macos.sh` takes the plug-in out of the package, and in CI installs it, and each time plays it in a VST3 host against Studio's own samples |
| `Perception-Modular-windows-x64-setup.exe` | Puts the VST3 in `%CommonProgramFiles%\VST3`, with an uninstaller. 64-bit Windows, administrator password needed [STUDIO-VST] | `scripts/installers/vst3-windows.sh`, then `vst3-windows-check.ps1` installs it, loads it and uninstalls it |

`.github/workflows/installers.yml` builds them for every pull request in CI and again for a release; the VST3 worker's job in CI builds the Mac VST3 installer. The names carry no version, so the website's links to the latest release never change; the installers themselves say their version. GitHub adds its own "Source code" links to the page of every release of a repository and offers no way to remove them. They are not part of the release, and nothing we publish links to them.

**The website is released with it.** The release's last step publishes [perceptionsynth.studio](https://perceptionsynth.studio/) from `main` (`pages.yml`), whose [download page](https://perceptionsynth.studio/download/) gives them all.

### Signing [RELEASE-SIGNING]

Installers are signed with Nimblesite's developer certificates and notarized wherever possible, so they open without a warning.

- **Mac.** The app, its disk image and the VST3 are signed with Nimblesite Pty Ltd's *Developer ID Application* certificate (team `M8F8L5N745`), and the VST3's package with its *Developer ID Installer* certificate. Apple then notarizes both installers and the tickets are stapled. `macos.sh` and `vst3-macos.sh` do this whenever the keychain holds the certificates and a notary login. App Store and development certificates do not work outside the App Store. Only the Apple account's Account Holder can create a Developer ID certificate.
- **Windows.** Signed with a Nimblesite code-signing certificate once there is one.
- **In a release** the Mac job gets both from the repository's secrets: `keychain.sh` puts them in a keychain of its own and removes it after. With none of the secrets the image is unsigned and the run warns; with only some of them it fails. Pull requests never get them.
- **While an installer is unsigned** (Windows, for now) the release notes and the download page say how to open it. The Developer ID certificates expire on January 31, 2028.

| Secret | What it is |
|---|---|
| `APPLE_SIGNING_CERTIFICATES_P12` | The *Developer ID Application* and *Developer ID Installer* certificates and their private keys, exported together as one `.p12` and base64-encoded |
| `APPLE_SIGNING_CERTIFICATES_PASSWORD` | The password of that `.p12` |
| `APP_STORE_CONNECT_PRIVATE_KEY` | The text of a team key's `.p8` file, with the Admin role. The notary and TestFlight both use it |
| `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID` | That key's two identifiers |

### TestFlight [RELEASE-TESTFLIGHT]

After the release is published, `testflight.sh` sends the app inside the released Mac disk image to TestFlight, as `com.nimblesite.PerceptionStudio`. It signs a copy with the App Sandbox (`store.entitlements.plist`, and `store-tool.entitlements.plist` for the programs Studio starts), and `xcodebuild` signs that for the App Store and uploads it. It needs the App Store Connect key above and the app record, "Perception Studio DAW" in App Store Connect ("Perception Studio" was taken). Each build goes by itself to the internal group Nimblesite. Without the key it warns and sends nothing.

**Anyone can test it.** `testflight-public.py` then waits for Apple to process the build, says what to test, adds it to the external group Public Beta, which has the public link, and submits it for Beta App Review. The link installs a build only once Apple has approved it. The contact details Apple asks for are kept in App Store Connect, never here.

The copy declares that it uses no encryption, so Apple doesn't hold a build back to ask. A program that adds any, TLS included, must change that answer in `store-app.sh`.

The App Store refuses an app whose main program is a script, as the disk image's is. `store-app.sh` makes TestFlight's copy start by its native host, with the arguments and environment that script gives it. `macos.sh` opens such a copy in the sandbox on every build.

The sandbox takes some things away. macOS's own `git` refuses to run in it, so a song's history waits unsaved. Songs picked outside the app's own folder, other makers' VST3 plug-ins and the Python-based AI models are not yet proven there.

### Starting one [RELEASE-DISPATCH]

Pushing a tag `vX.Y.Z` starts `.github/workflows/release.yml`. A machine that may not push tags starts it by hand on `main` with a new tag, and the workflow makes the tag once its checks pass and every installer is built. Both ways it refuses:

- a tag that is not a whole version, such as `v1.2.3-rc.1`
- a commit that is not on `main`
- a commit CI has not passed on, itself or as the head of the pull request it was merged from. An answer from GitHub that cannot be read is not a pass
- anything but exactly the five installers

A start by hand also refuses a tag that exists and any branch but `main`. A release that failed after its tag was made is started by hand with that tag as its ref. `scripts/release.test.mjs` runs these checks in lint.

## Sign-off [RELEASE-SIGN-OFF]

Nothing is merged for a release or tagged until every agent working on the repository, and never fewer than two reviewers, has signed off on that exact commit. The [release skill](../../../.agents/skills/release/SKILL.md) holds the procedure.
