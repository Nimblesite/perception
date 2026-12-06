# Perception's targets [REPO-SPLIT]. They run from the root of an Osprey workspace: an ospreylang
# checkout with this repository's files laid over it, which `make workspace` at this repository's root
# builds and ospreylang's `make downstream` lays down. Run from the workspace root: make -f scripts/make/perception.mk <goal>.
include Makefile
DAW_MAKE = $(MAKE) -f scripts/make/perception.mk

.PHONY: compiler synth-proofs perception-ci perception-lint perception-hunt canary perception-test synth synth-headless synth-vst daw-models studio daw-render daw-play \
	daw-events-headless daw-playback-rate daw-profile daw-video perception-website

## canary: Perception's major end-to-end checks, which ospreylang runs on every CI build
##         [REPO-SPLIT-CANARY]: the OSC package's doctests and journeys, the synth package journeys, Perception Studio's host-free journeys, Light Orchestra's journeys, the offline song renderer
##         compiled under ARC, and on macOS the daw replaying smoke.jsonl in osprey-native's released FerroUI host [DAW-HOST-FERROUI].
##         PERCEPTION_COVERAGE=<file> writes the journeys' line coverage there for scripts/coverage.mjs.
PERCEPTION_COVERAGE ?=
canary: $(if $(filter Darwin,$(UNAME_S)),_runtime_macos_arc)
	$(if $(PERCEPTION_COVERAGE),mkdir -p $(dir $(PERCEPTION_COVERAGE)))
	$(BIN) src/osc --doctests
	$(BIN) test src/osc/tests$(if $(PERCEPTION_COVERAGE), --coverage-json $(basename $(PERCEPTION_COVERAGE))-osc.json)
	$(BIN) test src/synth/tests$(if $(PERCEPTION_COVERAGE), --coverage-json $(basename $(PERCEPTION_COVERAGE))-synth.json)
	$(BIN) test src/studio/test$(if $(PERCEPTION_COVERAGE), --coverage-json $(PERCEPTION_COVERAGE))
	$(BIN) test src/osprey/examples/pocket_orchestra/test
	mkdir -p target/daw
	$(BIN) build src/studio/render --memory=arc --quiet -o target/daw/daw
	$(if $(filter Darwin,$(UNAME_S)),OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --smoke)

## perception-lint: Every Perception project checked with warnings as errors (one check per core at once), and every Osprey source formatted: one
##                  warning, one unformatted file or one target sharing an ospreylang target's name (this file
##                  includes ospreylang's Makefile, where make only warns and silently swaps the recipe) fails the
##                  build [CI-LINT]. scripts/lint.sh checks everything else.
HUNT_DRIVERS := src/synth/hunt/wave:24 src/synth/hunt/worker:16 src/studio/hunt/project:3 src/studio/hunt/plugin:8 src/osc/hunt/packet:16 src/studio/hunt/osc:12
# Heaviest first, so the longest checks start at once and the slowest bounds the step, not the last one queued.
LINT_PROJECTS := src/studio/test src/studio/.osprey/build $(foreach driver,$(HUNT_DRIVERS),$(firstword $(subst :, ,$(driver)))) src/studio/render src/synth/tests src/synth src/osc/tests src/osc src/osprey/examples/pocket_orchestra/test src/osprey/examples/pocket_orchestra/kernel
perception-lint: _studio-app
	@! $(DAW_MAKE) -n -q compiler 2>&1 >/dev/null | grep "warning: overriding" || { echo "a Perception target shares an ospreylang target's name: rename it [CI-LINT]"; false; }
	printf '%s\n' $(LINT_PROJECTS) | xargs -P $$(getconf _NPROCESSORS_ONLN) -I{} nice $(BIN) --check --warnings-as-errors {}
	$(BIN) fmt --check src/osc src/synth $(STUDIO_SOURCES) src/osprey/examples/pocket_orchestra

# Perception Studio is a registry project [REPO-SPLIT-DISTRIBUTION]: its packages are src/studio/osprey.toml's
# [dependencies], pinned by osprey.local.lock, with Perception's own synth and osc overridden to this checkout
# (osprey.local.toml). The released osprey-pkg fetches them and writes src/studio/.osprey/build, the project the
# compiler checks; plain osprey reads no [dependencies]. Every source in src/studio but the hidden fetched packages is formatted.
STUDIO_SOURCES = $(wildcard src/studio/*.ospml) $(filter %/,$(wildcard src/studio/*/))
OSPREY_PKG = $(shell bash scripts/osprey-pkg.sh)
.PHONY: _studio-app
_studio-app:
	cd src/studio && export PATH="$(dir $(abspath $(BIN))):$$PATH" && $(OSPREY_PKG) fetch && nice $(OSPREY_PKG) build

## perception-hunt: [CI-HUNT] KLEE symbolic execution (`osprey hunt`) of every driver in HUNT_DRIVERS (<project>:<symbolic
##                  input bytes>): untrusted WAV files, VST3 worker replies, song projects, plug-in documents and OSC packets. A
##                  finding of any verdict, or a driver that completes no path, fails; reports land in
##                  target/hunt/<driver>. HUNT_TIME is each driver's budget in seconds, its compile included.
##                  Needs KLEE (brew install klee).
HUNT_TIME ?= 180
perception-hunt: _runtime_klee
	@test -n "$(KLEE_PREFIX)" || { echo "perception-hunt: KLEE is not installed (brew install klee) [CI-HUNT]"; false; }
	@mkdir -p target/hunt
	@set -e; for driver in $(HUNT_DRIVERS); do project=$${driver%:*}; \
	  report=$$(nice $(BIN) hunt $$project --max-time $(HUNT_TIME) --input-bytes $${driver#*:} --quiet --out target/hunt/$$(echo $$project | tr / -) 2>&1) || { echo "$$report"; echo "perception-hunt: $$project failed [CI-HUNT]"; exit 1; }; \
	  echo "$$report"; \
	  echo "$$report" | grep -q '^findings: none$$' || { echo "perception-hunt: $$project has findings [CI-HUNT]"; exit 1; }; \
	  ! echo "$$report" | grep -q '(0 complete)' || { echo "perception-hunt: $$project completed no path; raise HUNT_TIME [CI-HUNT]"; exit 1; }; \
	done

## compiler: The C runtime archives and the release osprey binary this product builds with.
compiler: _runtime
	$(COMPILER_BUILD)

## perception-ci: Every Perception check this host can run: the canary, then the website build.
perception-ci: compiler perception-lint canary perception-website

## perception-test: Perception Studio, driven by accessible label, with no host. [UI-MACHINE-TEST]
perception-test:
	$(MAKE) _app-suite SUITES=src/studio/test APP_SUITE_PREBUILT=1

## perception-website: Build Perception's website (Eleventy) into src/studio/website/_site.
perception-website:
	$(MAKE) -C src/studio/website build

## daw-models: Generate the project and editor types and project JSON field codec from daw.td using TYPEDIAGRAM_DIST.
daw-models:
	node scripts/make/osprey-schema.mjs "$(TYPEDIAGRAM_DIST)" src/studio/daw.td src/studio/src/daw_model.ospml daw
	node scripts/make/osprey-schema.mjs "$(TYPEDIAGRAM_DIST)" src/studio/daw.td src/studio/src/editor_model.ospml synth
	node scripts/make/osprey-schema.mjs "$(TYPEDIAGRAM_DIST)" src/studio/daw.td src/studio/src/project_codec.ospml daw Arrangement

## synth-vst: Verify isolated VST3 scanning and real instrument/effect processing headlessly.
synth-vst: _vst_worker_test

## synth: Add, drag and connect module nodes, then close/reopen the keyboard in a native window.
synth:
	$(DAW_MAKE) _studio_ui_test HOST_WINDOW=

## synth-headless: The same module and dock journey through the native host without a window.
synth-headless:
	$(DAW_MAKE) _studio_ui_test HOST_WINDOW=--headless

## _vst_worker_build: Build Perception Modular from the pinned official SDK.
.PHONY: _vst_worker_build _vst_worker_test _vst_worker_live_latency
_vst_worker_build:
	python3 src/toolchain/hosts/synth_vst/build.py

## _vst_worker_test: Scan and process real SDK instruments/effects without a window or audio device.
_vst_worker_test:
	python3 src/toolchain/hosts/synth_vst/build.py --test

## _vst_worker_live_latency: The 20 ms live-latency journey alone; deferred work, so not in CI [DAW-TRANSPORT-LIVE-LATENCY].
_vst_worker_live_latency:
	python3 src/toolchain/hosts/synth_vst/build.py --live-latency

## synth-proofs: [SYNTH-DSP-PROOFS] Every Synthesis theorem, then every production FFT, spectral-frame and
##               waveshaper theorem derived from src/synth and src/studio, replays in the Osprey kernel built
##               for gc, arc and wasm32 with no axioms; each source mutation is rejected. Needs Lean (elan).
SYNTHESIS_THEOREMS := weightedOverlapAdd travelingWavePropagation additivePeriod overlapNormalizationNecessary interpolatorFactor interpolatorEndpoints interpolatorConstant zeroPulseIndices hannEndpoints
SYNTHESIS_THEOREMS += allpassMagnitude allpassRecurrence antiderivativeAverage antiderivativeOffset antiderivativeConstantCurve hannQuarterEnergy hannEighthEnergy
SYNTHESIS_THEOREMS += radixTwoSplit radixTwoUpper realBinConjugate binAdditive binHomogeneous
.PHONY: synth-proofs
synth-proofs: export SYNTHESIS_THEOREMS := $(SYNTHESIS_THEOREMS)
synth-proofs: $(PROOF_BATCH_TARGETS)
	bash scripts/proof/production-fft.sh

# The released FerroUI host every app runs in: osprey-native's FerroUI kit, through src/studio/ferroui.sh [DAW-HOST-FERROUI] [REPO-SPLIT].
FERROUI_HOST ?= $(CURDIR)/src/studio/ferroui.sh
export FERROUI_HOST

# Perception Studio's editable graph, module insertion and bottom dock in the real native host.
.PHONY: _studio_ui_test
_studio_ui_test: _runtime_macos_arc
	OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --bundle
	OSPREY_FERROUI_APP_NAME=synth OSPREY_FERROUI_TITLE="Perception Studio" OSPREY_FERROUI_WINDOW=1152x756 OSPREY_FERROUI_CHROME=bare python3 src/toolchain/hosts/synth_vst/build.py --design-test "$(FERROUI_HOST)" $(HOST_WINDOW)

## _modular_ui_test: Drive Perception Modular's menu against real SDK modules and worker processes.
.PHONY: _modular_ui_test
_modular_ui_test: _runtime_macos_arc
	$(COMPILER_BUILD)
	python3 src/toolchain/hosts/synth_vst/build.py --test
	OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --bundle
	python3 src/toolchain/hosts/synth_vst/build.py --studio-test "$(FERROUI_HOST)" $(STUDIO_TEST_MODE)

## studio: Install Perception Studio.app in /Applications so it opens from Spotlight. Set SONG to open a project after installing.
##        [DAW-PROJECT] [STUDIO-ROUTING-TIMELINE]
STUDIO_APP = src/studio/build/Perception Studio.app

## studio-bundle: Build "Perception Studio.app" in src/studio/build with the released FerroUI kit and prove it whole
##                (src/studio/bundle-check.sh): its name, launcher, Dock logo, VST worker and arguments. CI's Studio job runs this [DAW-HOST-FERROUI].
studio-bundle: _daw-renderer
	set -o pipefail; app=$$(OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --bundle | tail -1) && \
	  test "$$app" = "$(CURDIR)/$(STUDIO_APP)" || { echo "studio-bundle: no bundle built (got '$$app')" >&2; exit 1; }
	bash src/studio/bundle-check.sh "$(STUDIO_APP)"

studio: SONG =
studio: studio-bundle
	ditto "$(STUDIO_APP)" "/Applications/Perception Studio.app"
	open "/Applications/Perception Studio.app"$(if $(SONG), --args --song "$(abspath $(SONG))")


## daw-render: Render a song project with the daw (a JSON piano roll, its intro recording named inside) with
##               @osprey/synth to target/daw/<project>/song.wav. SONG picks the project. Needs ffmpeg
##               and xxd; rendering is offline and slow. [SYNTH-ARRANGEMENT-PLAYER]
SONG ?= src/studio/tracks/phosphor-drift.json
SONG_DIR = target/daw/$(basename $(notdir $(SONG)))
SONG_WAV = $(SONG_DIR)/song.wav
daw-render: _daw-renderer
	target/daw/daw "$(SONG)" "$(SONG_DIR)"

# Shared song renderer for the interactive DAW and the offline bounce; ARC, as GC scans of the held mix tripled render time.
.PHONY: _daw-renderer
_daw-renderer:
	$(COMPILER_BUILD)
	mkdir -p target/daw
	$(BIN) build src/studio/render --memory=arc -o target/daw/daw

## daw-play: Play SONG's rendered WAV with afplay; it never renders (run daw-render first).
daw-play:
	@test -f "$(SONG_WAV)" || { echo "daw-play: $(SONG_WAV) is missing; run make -C src/studio daw-render"; exit 1; }
	timeout 3600 afplay "$(SONG_WAV)"

## daw-events-headless: The daw's event budget on the FerroUI host, with no window: dragging a Perception Studio module
##                      and tapping Timeline lanes each answer within one 60 Hz display frame.
.PHONY: daw-events-headless
daw-events-headless: studio-bundle _runtime_macos
	$(COMPILER_BUILD)
	mkdir -p target/perception-studio-app
	nice -n 10 $(BIN) src/studio --compile --target=macos -o target/perception-studio-app/libOspreyApp.a
	OSPREY_NATIVE_APP_DIR="$(CURDIR)/target/perception-studio-app" OSPREY_RUNTIME_DIR="$(CURDIR)/src/toolchain/compiler/lib" \
	OSPREY_NATIVE_ABI="$(CURDIR)/src/toolchain/compiler/runtime/native_abi.h" \
	nice -n 10 cargo test --manifest-path src/osprey/packages/ferroui/Cargo.toml --release --features desktop \
	    --test studio_events --test daw_events -- --nocapture

## daw-playback-rate: Verify cold live rendering at 1.5× real time and report start time and longest block gap.
DAW_RATE_RENDERER ?= target/daw-profile/rate-renderer
DAW_RATE_SONG ?= src/studio/tracks/codex-version.json
DAW_RATE_FROM ?= 0
DAW_RATE_BEATS ?= 2
.PHONY: daw-playback-rate
daw-playback-rate: _runtime_macos
	$(COMPILER_BUILD)
	mkdir -p target/daw-profile
	nice -n 10 $(BIN) build src/studio/render --memory=arc -o "$(DAW_RATE_RENDERER)"
	node scripts/make/daw-playback-rate.mjs "$(DAW_RATE_RENDERER)" "$(DAW_RATE_SONG)" "$(DAW_RATE_FROM)" "$(DAW_RATE_BEATS)"

## daw-profile: Measure the daw and say where the time goes ([DAW-PERF]): milliseconds per kind of user action on
##              every page, then a 1 ms sample of the Timeline, Mix and Patch pages and of the song renderer, each
##              attributed to Osprey functions and the runtime calls they make. Reports in target/daw-profile.
.PHONY: daw-profile
daw-profile: _runtime_macos
	$(COMPILER_BUILD)
	bash scripts/make/daw-profile.sh

## daw-video: The daw in a real window, clicked and dragged like a user: a note's velocity and a Space send on the
##            Timeline, a Delay added and wired into a patch and auditioned, a send, bus and reverb on Mix, then
##            Play renders the edited bars. Each step must change the screen and Play must render audio. Writes target/daw-video/perception-studio-journey.mp4 (with the bars as
##            its soundtrack) and the step screenshots. Needs screen recording and accessibility access. [DAW-VIDEO]
.PHONY: daw-video
daw-video: _runtime_macos
	$(DAW_MAKE) _daw-renderer
	bash scripts/make/daw-video.sh target/daw-video

.PHONY: synth-vst-ui synth-vst-ui-headless
## synth-vst-ui: Perception Modular's real discovery, parameter and routing journey in a native window.
synth-vst-ui:
	$(DAW_MAKE) _modular_ui_test

## synth-vst-ui-headless: The same Perception Modular journey without a window, using real worker processes.
synth-vst-ui-headless:
	$(DAW_MAKE) _modular_ui_test STUDIO_TEST_MODE=--headless

## synth-vst-spectrum: Measure the real Dragonfly or TAL output in the built Perception Studio host.
.PHONY: synth-vst-spectrum
synth-vst-spectrum:
	node src/toolchain/hosts/synth_vst/spectrum.mjs "$(VST3_FOLDER)" "$(or $(VST3_CASE),dragonfly)" "$(or $(VST3_UI),headless)"

## synth-vst-editors: Edit installed VST3 parameters and open, focus, close and reopen each native editor.
.PHONY: synth-vst-editors
synth-vst-editors:
	node src/toolchain/hosts/synth_vst/editors.mjs "$(VST3_FOLDER)"

## pocket-orchestra-headless: [ORCHESTRA-PLAN-ENSEMBLE] Light Orchestra's real native server and phone browser journeys,
##                            capturing PCM without an audio device, after the sanitizer ring race (macOS).
.PHONY: pocket-orchestra-headless pocket-orchestra _pocket-orchestra-ring
pocket-orchestra-headless: _pocket-orchestra-ring _runtime_macos_arc
	OSPREY_BIN="$(abspath $(BIN))" bash src/toolchain/hosts/swift/orchestra/build.sh
	node src/toolchain/targets/macos/tests/pocket-orchestra.mjs

## pocket-orchestra: The same controller journeys with the native window, visible browsers and the Mac's audio device.
pocket-orchestra: _pocket-orchestra-ring _runtime_macos_arc
	OSPREY_BIN="$(abspath $(BIN))" bash src/toolchain/hosts/swift/orchestra/build.sh
	ORCHESTRA_DEVICE_TEST=1 node src/toolchain/targets/macos/tests/pocket-orchestra.mjs

## _pocket-orchestra-ring: Race Light Orchestra's audio producer and callback under the address and undefined-behaviour sanitizers.
_pocket-orchestra-ring:
	@mkdir -p target/orchestra
	clang -std=c11 -Wall -Wextra -Werror -fsanitize=address,undefined -g src/toolchain/targets/macos/tests/orchestra-ring.c src/toolchain/hosts/swift/orchestra/audio_ring.c -o target/orchestra/ring-test
	python3 -c 'import subprocess; subprocess.run(["target/orchestra/ring-test"], check=True, timeout=20)'

## _pocket-orchestra-open: Build and open Light Orchestra: this Mac plays audio, phones join by QR code and WebSocket.
.PHONY: _pocket-orchestra-open _pocket-orchestra-models
_pocket-orchestra-open: _runtime_macos_arc
	OSPREY_BIN="$(abspath $(BIN))" bash src/toolchain/hosts/swift/orchestra/build.sh
	open "$(CURDIR)/target/orchestra/Light Orchestra.app"

## _pocket-orchestra-models: Generate Light Orchestra's native audio models from audio.td; set TYPEDIAGRAM_DIST.
_pocket-orchestra-models:
	node scripts/make/osprey-schema.mjs "$(TYPEDIAGRAM_DIST)" src/toolchain/hosts/swift/orchestra/audio.td src/toolchain/hosts/swift/orchestra/AudioModels.swift orchestra
