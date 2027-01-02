# Perception's targets, run from this checkout's root by the root Makefile with BIN, the released compiler at
# scripts/osprey-version [REPO-SPLIT-DISTRIBUTION]: make -f scripts/make/perception.mk BIN=<osprey> <goal>.
BIN ?= $(shell scripts/osprey-compiler.sh)
# [SYNTH-ARRANGEMENT-FILE] As song_files.ospml declares it.
PROJECT_EXTENSION := $(shell bash scripts/project-extension.sh)
UNAME_S := $(shell uname -s)
# Every platform builds the renderer under ARC [DAW-PERF].
DAW_MEMORY := arc
DAW_MAKE = $(MAKE) -f scripts/make/perception.mk BIN="$(BIN)"

.PHONY: synth-proofs perception-ci perception-lint perception-hunt canary perception-test synth synth-headless synth-vst daw-models studio daw-render daw-play \
	daw-playback-rate perception-website

## canary: Perception's major end-to-end checks, which ospreylang runs on every CI build
##         [REPO-SPLIT-CANARY]: the OSC package's doctests and journeys, the synth package journeys, Perception Studio's host-free journeys, Light Orchestra's journeys, the offline song renderer
##         compiled under ARC, and on macOS the daw replaying smoke.jsonl in osprey-native's released FerroUI host [DAW-HOST-FERROUI].
##         PERCEPTION_COVERAGE=<file> writes the journeys' line coverage there for scripts/coverage.mjs.
# CI draws the goldens and runs the macOS smoke in its live playback job, on the exact installed .dmg build [STUDIO-GOLDENS]:
# CANARY_GOLDENS= and CANARY_SMOKE= leave them to it while keeping standalone `make test` complete.
PERCEPTION_COVERAGE ?=
CANARY_GOLDENS ?= $(filter Darwin,$(UNAME_S))
CANARY_SMOKE ?= $(filter Darwin,$(UNAME_S))
canary:
	$(if $(PERCEPTION_COVERAGE),mkdir -p $(dir $(PERCEPTION_COVERAGE)))
	mkdir -p target/daw
	$(DAW_MAKE) -j3 _canary-studio _canary-synth _daw-renderer
	$(DAW_MAKE) _canary-daw
	$(if $(CANARY_SMOKE),OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --smoke)
	$(if $(CANARY_GOLDENS),$(MAKE) -f $(firstword $(MAKEFILE_LIST)) studio-goldens)

# The canary's independent parts, built and tested side by side: one after another they fill a Mac runner's half hour.
# `_canary-daw` waits for them: its checks time live playback, and a busy machine would fail them.
.PHONY: _canary-studio _canary-synth _canary-daw
_canary-studio:
	$(BIN) test src/studio/test$(if $(PERCEPTION_COVERAGE), --coverage-json $(PERCEPTION_COVERAGE))

_canary-synth:
	$(BIN) src/osc --doctests
	$(BIN) test src/osc/tests$(if $(PERCEPTION_COVERAGE), --coverage-json $(basename $(PERCEPTION_COVERAGE))-osc.json)
	$(BIN) test src/synth/tests$(if $(PERCEPTION_COVERAGE), --coverage-json $(basename $(PERCEPTION_COVERAGE))-synth.json)
	$(BIN) test src/osprey/examples/pocket_orchestra/test
	$(BIN) test src/studio/record/test
	$(if $(filter Darwin,$(UNAME_S)),$(BIN) src/macos --doctests)

_canary-daw: _daw-renderer
	$(if $(filter Windows_NT,$(OS)),,set -e; \
	  node scripts/make/daw-loop-switch.mjs target/daw/daw src/studio/tracks/elise-motif.$(PROJECT_EXTENSION) 0 2 & p1=$$!; \
	  bash scripts/make/render-clock.sh target/daw/daw & p2=$$!; \
	  node scripts/make/debounce.mjs target/daw/daw src/studio/tracks/rust-choir.$(PROJECT_EXTENSION) & p3=$$!; \
	  python3 src/toolchain/models/midi/test_notes.py & p4=$$!; \
	  python3 scripts/make/child-talks.py & p5=$$!; \
	  wait $$p1; wait $$p2; wait $$p3; wait $$p4; wait $$p5; \
	  node scripts/make/daw-history-playback.mjs target/daw/daw src/studio/tracks/elise-motif.$(PROJECT_EXTENSION) 4 untimed; \
	  node scripts/make/live-models.mjs target/daw/daw)

## studio-record: [STUDIO-RECORD] Film the Studio on screen while it plays its marked section. OUT=<file.mp4> picks the file.
.PHONY: studio-record
studio-record:
	@mkdir -p target/daw
	@$(BIN) build src/studio/record -o target/daw/record --quiet
	@target/daw/record $(if $(OUT),"$(OUT)")

## studio-goldens: Every Studio screen drawn headless in the FerroUI host and compared with src/studio/goldens/ferroui [STUDIO-GOLDENS].
.PHONY: studio-goldens
studio-goldens:
	OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --goldens

## perception-lint: Every Perception project checked with warnings as errors, and every Osprey source
##                  formatted: one warning or one unformatted file fails the build [CI-LINT]. scripts/lint.sh checks everything else.
HUNT_DRIVERS := src/synth/hunt/wave:24 src/synth/hunt/worker:16 src/studio/hunt/project:3 src/studio/hunt/plugin:8 src/osc/hunt/packet:16 src/studio/hunt/osc:12
# Heaviest first, so the longest checks start at once and the slowest bounds the step, not the last one queued.
LINT_JOBS ?= $(if $(GITHUB_ACTIONS),$(shell getconf _NPROCESSORS_ONLN),1)
LINT_PROJECTS := src/studio/test src/studio/agent src/studio/.osprey/build $(foreach driver,$(HUNT_DRIVERS),$(firstword $(subst :, ,$(driver)))) src/studio/render src/studio/plugin src/synth/tests src/synth src/osc/tests src/osc src/macos src/studio/record src/studio/record/test src/osprey/examples/pocket_orchestra/test src/osprey/examples/pocket_orchestra/kernel scripts/proof/spectral src/proofs/ir/drive src/proofs/guarantees
perception-lint: _studio-app
	bash scripts/proof/guarantees.sh --lay
	printf '%s\n' $(LINT_PROJECTS) | xargs -P $(LINT_JOBS) -I{} nice $(BIN) --check --warnings-as-errors {}
	$(BIN) fmt --check src/macos src/osc src/synth $(STUDIO_SOURCES) src/osprey/examples/pocket_orchestra

# Perception Studio is a registry project [REPO-SPLIT-DISTRIBUTION]: its packages are src/studio/osprey.toml's
# [dependencies], pinned by osprey.local.lock, with Perception's own synth and osc overridden to this checkout
# (osprey.local.toml). The released osprey-pkg fetches them and writes src/studio/.osprey/build, the project the
# compiler checks; plain osprey reads no [dependencies]. Every source in src/studio but the hidden fetched packages is formatted.
STUDIO_SOURCES = $(wildcard src/studio/*.ospml) $(filter %/,$(wildcard src/studio/*/))
OSPREY_PKG = $(shell bash scripts/osprey-pkg.sh)
.PHONY: _studio-app
_studio-app:
	@# osprey-pkg build has no --no-compile mode yet (osprey-packages#279): osprey-once.sh writes .osprey/build/osprey.toml without compiling an unused binary.
	cd src/studio && export OSPREY_REAL="$(abspath $(BIN))" PATH="$(dir $(abspath $(BIN))):$$PATH" && $(OSPREY_PKG) fetch && nice $(OSPREY_PKG) build --compiler "$(CURDIR)/scripts/osprey-once.sh"
	@# The editor reads only osprey.lock, and refuses a package with two fetched releases that nothing there pins.
	cp src/studio/osprey.local.lock src/studio/osprey.lock

## perception-hunt: [CI-HUNT] KLEE symbolic execution (`osprey hunt`) of every driver in HUNT_DRIVERS (<project>:<symbolic
##                  input bytes>): untrusted WAV files, VST3 worker replies, song projects, plug-in documents and OSC packets. A
##                  finding of any verdict, or a driver that completes no path, fails; reports land in
##                  target/hunt/<driver>. HUNT_TIME is each driver's budget in seconds, its compile included.
##                  Needs KLEE (brew install klee).
HUNT_TIME ?= 180
perception-hunt:
	@command -v klee >/dev/null || { echo "perception-hunt: KLEE is not installed (brew install klee) [CI-HUNT]"; false; }
	@mkdir -p target/hunt
	@set -e; for driver in $(HUNT_DRIVERS); do project=$${driver%:*}; \
	  report=$$(nice $(BIN) hunt $$project --max-time $(HUNT_TIME) --input-bytes $${driver#*:} --quiet --out target/hunt/$$(echo $$project | tr / -) 2>&1) || { echo "$$report"; echo "perception-hunt: $$project failed [CI-HUNT]"; exit 1; }; \
	  echo "$$report"; \
	  echo "$$report" | grep -q '^findings: none$$' || { echo "perception-hunt: $$project has findings [CI-HUNT]"; exit 1; }; \
	  ! echo "$$report" | grep -q '(0 complete)' || { echo "perception-hunt: $$project completed no path; raise HUNT_TIME [CI-HUNT]"; exit 1; }; \
	done

## perception-ci: Every Perception check this host can run: the canary, then the website build.
perception-ci: perception-lint canary perception-website

## perception-test: Perception Studio, driven by accessible label, with no host. [UI-MACHINE-TEST]
perception-test:
	$(BIN) test src/studio/test

## perception-website: Build Perception's website (Eleventy) into src/studio/website/_site.
perception-website:
	$(MAKE) -C src/studio/website build

## daw-models: Generate the project and editor types and project JSON field codec from daw.td using TYPEDIAGRAM_DIST.
daw-models:
	node scripts/make/osprey-schema.mjs "$(TYPEDIAGRAM_DIST)" src/studio/daw.td src/studio/src/daw_model.ospml daw
	node scripts/make/osprey-schema.mjs "$(TYPEDIAGRAM_DIST)" src/studio/daw.td src/studio/src/editor_model.ospml synth
	node scripts/make/osprey-schema.mjs "$(TYPEDIAGRAM_DIST)" src/studio/daw.td src/studio/src/project_codec.ospml daw Arrangement
	node scripts/make/osprey-schema.mjs "$(TYPEDIAGRAM_DIST)" src/studio/models.td src/studio/src/model_contract.ospml daw

## note-models: Install the models the AI notes module plays: a Python runtime and MIDI-LLM's weights (1 GB). [LIVE-NOTES-MODELS]
note-models:
	sh src/toolchain/models/midi/setup.sh

## synth-vst: Verify isolated VST3 scanning and real instrument/effect processing headlessly.
synth-vst: _vst_worker_test

## synth: Add, drag and connect module nodes, then close/reopen the keyboard in a native window.
synth:
	$(DAW_MAKE) _studio_ui_test HOST_WINDOW=

## synth-headless: The same module and dock journey through the native host without a window.
synth-headless:
	$(DAW_MAKE) _studio_ui_test HOST_WINDOW=--headless

## _vst_worker_build: Build the worker that hosts other makers' VST3s, with the pinned SDK in ~/.cache/perception [SYNTH-HOST-VST].
.PHONY: _vst_worker_build _vst_worker_test _vst_worker_live_latency
_vst_worker_build:
	python3 src/toolchain/hosts/synth_vst/build.py

## _vst_worker_test: Scan and process real SDK instruments/effects without a window or audio device.
_vst_worker_test:
	python3 src/toolchain/hosts/synth_vst/build.py --test

## _vst_worker_live_latency: The 20 ms live-latency journey alone; deferred work, so not in CI [DAW-TRANSPORT-LIVE-LATENCY].
_vst_worker_live_latency:
	python3 src/toolchain/hosts/synth_vst/build.py --live-latency

## synth-proofs: [SYNTH-DSP-PROOFS] The EXPLANATORY ONLY models, then every production FFT, spectral-frame and
##               waveshaper theorem derived from src/synth and src/studio, replays in the Osprey kernel built
##               for gc, arc and wasm32 with no axioms; each source mutation is rejected. Needs Lean (elan), cargo and node.
## guarantees: [SYNTH-GUARANTEES] Every `// @bound p in lo..hi` promise in src/synth/src holds for every call the
##             checker can bound, inside a module and between modules; promises and proved calls only rise. Needs jq.
.PHONY: guarantees
guarantees:
	bash scripts/proof/guarantees.sh

## ir-lean-proofs: [IR-LEAN] [SYNTH-RENDER-BLOCK] Theorems about the LLVM IR the released compiler emits for
##                  Renderer::sooner, through Osprey's IR to Lean, replayed in Osprey's proof kernel (gc, arc, wasm,
##                  no axioms); a mutated binary must lose its theorem. Needs Lean (elan), LLVM's MLIR tools and node.
.PHONY: ir-lean-proofs
ir-lean-proofs:
	OSPREY_BIN="$(abspath $(BIN))" bash scripts/proof/ir-lean.sh

## spectral-judge: [SYNTH-RENDER-BLOCK] Render every oscillator waveform through the per-sample and the block renderer
##                  and judge both against the exact signal (40-digit phase, same polyBLEP shapes): error RMS, SNR,
##                  error spectrum and spurious floor. A golden is an oracle only once proven; this says which output is right.
.PHONY: spectral-judge
spectral-judge:
	mkdir -p target/spectral
	$(BIN) build scripts/proof/spectral -o target/spectral/judge
	nice target/spectral/judge > target/spectral/renders.txt
	uv run -q --no-project --with numpy==2.5.5 --with mpmath==1.4.1 python -I scripts/proof/spectral/analyse.py target/spectral/renders.txt

## generated-proofs: [SYNTH-DSP-PROOFS-GENERATED] Theorems about the formula files (src/synth/src/*.lean) the compiler
##                    generates the shipped Osprey from, replayed in Osprey's kernel (gc, arc, wasm, no axioms). Needs Lean, cargo and node.
.PHONY: generated-proofs
generated-proofs:
	OSPREY_BIN="$(abspath $(BIN))" bash scripts/proof/generated.sh
	OSPREY_BIN="$(abspath $(BIN))" bash scripts/proof/osprey.sh

## proof-mutants: [SYNTH-DSP-PROOFS-FAKES] [SYNTH-DSP-PROOFS-MUTANTS] Mutant Kit refuses every generated-formula theorem
##                 that stays true for useless code, then breaks the formulas. FORMULA=<stem> picks files. Needs Lean and mutantkit.
.PHONY: proof-mutants
proof-mutants:
	bash scripts/proof/mutants.sh $(FORMULA)
	$(if $(FORMULA),,OSPREY_BIN="$(abspath $(BIN))" bash scripts/proof/osprey.sh --mutants)

.PHONY: synth-proofs
synth-proofs:
	OSPREY_BIN="$(abspath $(BIN))" bash scripts/proof/production-fft.sh

# The released FerroUI host every app runs in: osprey-native's FerroUI kit, through src/studio/ferroui.sh [DAW-HOST-FERROUI] [REPO-SPLIT].
FERROUI_HOST ?= $(CURDIR)/src/studio/ferroui.sh
export FERROUI_HOST

# Perception Studio's editable graph, module insertion and bottom dock in the real native host.
.PHONY: _studio_ui_test
_studio_ui_test:
	OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --bundle
	OSPREY_NATIVE_TITLE="Perception Studio" OSPREY_NATIVE_WINDOW=1152x756 OSPREY_NATIVE_APPEARANCE=dark OSPREY_NATIVE_CHROME=bare python3 src/toolchain/hosts/synth_vst/build.py --design-test "$(FERROUI_HOST)" $(HOST_WINDOW)

## _modular_ui_test: Drive Perception Modular's menu against real SDK modules and worker processes.
.PHONY: _modular_ui_test
_modular_ui_test:
	python3 src/toolchain/hosts/synth_vst/build.py --test
	OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --bundle
	python3 src/toolchain/hosts/synth_vst/build.py --studio-test "$(FERROUI_HOST)" $(STUDIO_TEST_MODE)

## studio: Install Perception Studio.app in /Applications so it opens from Spotlight. Set SONG to open a project after installing.
##        [DAW-PROJECT] [STUDIO-ROUTING-TIMELINE]
STUDIO_APP = src/studio/build/Perception Studio.app

## studio-bundle: Build "Perception Studio.app" in src/studio/build with the released FerroUI kit and prove it whole
##                (src/studio/bundle-check.sh): its name, launcher, Dock logo, VST worker and arguments. CI's Studio job runs this [DAW-HOST-FERROUI].
# The renderer and the app are separate programs, so they compile at the same time.
studio-bundle:
	$(DAW_MAKE) -j2 _daw-renderer _studio-host-app
	set -o pipefail; app=$$(OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --bundle | tail -1) && \
	  test "$$app" = "$(CURDIR)/$(STUDIO_APP)" || { echo "studio-bundle: no bundle built (got '$$app')" >&2; exit 1; }
	bash src/studio/bundle-check.sh "$(STUDIO_APP)"

studio: SONG =
studio: studio-bundle
	ditto "$(STUDIO_APP)" "/Applications/Perception Studio.app"
	@signer=$$(bash scripts/installers/sign.sh "/Applications/Perception Studio.app" "Apple Development: .*" --timestamp=none) && \
	  { test -n "$$signer" || echo "No Apple Development certificate in this keychain: macOS will forget the app's access to Documents and the microphone at every rebuild."; }
	@! pgrep -qf '/Applications/Perception Studio.app/Contents/MacOS/ferroui' || echo "An older Perception Studio is still open. Save your song there and quit it: the window opening now is the new build."
	open -n "/Applications/Perception Studio.app"$(if $(SONG), --args --song "$(abspath $(SONG))")


## daw-render: Render a song project with the daw to target/daw/<project>/song.wav via native binary WAV
##               output (faster than real time; no ffmpeg or xxd). SONG picks the project. [SYNTH-ARRANGEMENT-PLAYER]
SONG ?= src/studio/tracks/phosphor-drift.$(PROJECT_EXTENSION)
SONG_DIR = target/daw/$(basename $(notdir $(SONG)))
SONG_WAV = $(SONG_DIR)/song.wav
daw-render: _daw-renderer
	target/daw/daw "$(SONG)" "$(SONG_DIR)"

# macOS ships the memory mode exercised by the real-device Play gate.
.PHONY: _daw-renderer
_daw-renderer:
	mkdir -p target/daw
	scripts/unless-unchanged.sh renderer target/daw/daw "$(BIN) $(DAW_MEMORY)" src/studio/render/osprey.toml -- \
	  $(BIN) build src/studio/render --memory=$(DAW_MEMORY) -o target/daw/daw

## modular-vst3: Perception Modular, TRACK's patch from SONG as a VST3 for other DAWs, in target/modular [STUDIO-VST]. macOS, or Windows in MSYS2.
TRACK ?= Comet choir
MODULAR_SONG ?= src/studio/tracks/feral-circuits.$(PROJECT_EXTENSION)
MODULAR = target/modular/Perception Modular.vst3
.PHONY: modular-vst3
modular-vst3:
	python3 scripts/installers/vst3.py "$(BIN)" "$(MODULAR_SONG)" "$(TRACK)" "$(MODULAR)"

## modular-vst3-test: That VST3 played in a real VST3 host gives the samples Studio renders, at every block size [STUDIO-VST-SOUND].
.PHONY: modular-vst3-test
modular-vst3-test: modular-vst3 _vst_worker_build _daw-renderer
	node scripts/make/vst3-plugin.mjs "$(MODULAR)" target/vst-worker/osprey-vst-worker target/daw/daw

# Perception Studio compiled into its host, with nothing beside it yet.
.PHONY: _studio-host-app
_studio-host-app:
	OSPREY_BIN="$(abspath $(BIN))" bash src/studio/run.sh --app

## daw-play: Play SONG's rendered WAV with afplay; it never renders (run daw-render first).
daw-play:
	@test -f "$(SONG_WAV)" || { echo "daw-play: $(SONG_WAV) is missing; run make _daw-render"; exit 1; }
	timeout 3600 afplay "$(SONG_WAV)"

## daw-master-test: Press Play in Studio and verify nine bars on both Master channels through the macOS device.
.PHONY: daw-master-test
daw-master-test: studio-bundle
	FERROUI_HOST="$(CURDIR)/$(STUDIO_APP)/Contents/MacOS/ferroui-osprey-native" node src/toolchain/hosts/synth_vst/spectrum.mjs . song

## daw-playback-rate: [DAW-TRANSPORT-LIVE-SPEED] [DAW-PERF-RENDER] Stream the first DAW_RATE_BARS bars (0 = whole
##                    song) of every project live and render to WAV: sound on both Master channels, zero late
##                    packets, bit-exact live-vs-WAV parity, and offline WAV export faster than real time.
DAW_RATE_RENDERER ?= target/daw/daw
DAW_RATE_SONGS ?= $(sort $(wildcard src/studio/tracks/*.$(PROJECT_EXTENSION)) $(wildcard src/studio/tracks/chatmusician/*.$(PROJECT_EXTENSION)))
DAW_RATE_BARS ?= 8
.PHONY: daw-playback-rate
daw-playback-rate: $(if $(filter target/daw/daw,$(DAW_RATE_RENDERER)),_daw-renderer)
	node scripts/make/daw-playback-rate.mjs "$(DAW_RATE_RENDERER)" "$(DAW_RATE_BARS)" $(DAW_RATE_SONGS)

## daw-history-playback: [DAW-STORE-GIT-PLAYBACK] Play DAW_HISTORY_SECONDS of DAW_HISTORY_SONG in real time, alone and while
##                       it is edited with a slowed git and a busy disk: the same samples and no missed block.
DAW_HISTORY_SONG ?= src/studio/tracks/codex-version2.$(PROJECT_EXTENSION)
DAW_HISTORY_SECONDS ?= 20
.PHONY: daw-history-playback
daw-history-playback: _daw-renderer
	node scripts/make/daw-history-playback.mjs target/daw/daw "$(DAW_HISTORY_SONG)" "$(DAW_HISTORY_SECONDS)"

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
pocket-orchestra-headless: _pocket-orchestra-ring
	OSPREY_BIN="$(abspath $(BIN))" bash src/toolchain/hosts/swift/orchestra/build.sh
	node src/toolchain/targets/macos/tests/pocket-orchestra.mjs

## pocket-orchestra: The same controller journeys with the native window, visible browsers and the Mac's audio device.
pocket-orchestra: _pocket-orchestra-ring
	OSPREY_BIN="$(abspath $(BIN))" bash src/toolchain/hosts/swift/orchestra/build.sh
	ORCHESTRA_DEVICE_TEST=1 node src/toolchain/targets/macos/tests/pocket-orchestra.mjs

## _pocket-orchestra-ring: Race Light Orchestra's audio producer and callback under the address and undefined-behaviour sanitizers.
_pocket-orchestra-ring:
	@mkdir -p target/orchestra
	clang -std=c11 -Wall -Wextra -Werror -fsanitize=address,undefined -g src/toolchain/targets/macos/tests/orchestra-ring.c src/toolchain/hosts/swift/orchestra/audio_ring.c -o target/orchestra/ring-test
	python3 -c 'import subprocess; subprocess.run(["target/orchestra/ring-test"], check=True, timeout=20)'

## _pocket-orchestra-open: Build and open Light Orchestra: this Mac plays audio, phones join by QR code and WebSocket.
.PHONY: _pocket-orchestra-open _pocket-orchestra-models
_pocket-orchestra-open:
	OSPREY_BIN="$(abspath $(BIN))" bash src/toolchain/hosts/swift/orchestra/build.sh
	open "$(CURDIR)/target/orchestra/Light Orchestra.app"

## _pocket-orchestra-models: Generate Light Orchestra's native audio models from audio.td; set TYPEDIAGRAM_DIST.
_pocket-orchestra-models:
	node scripts/make/osprey-schema.mjs "$(TYPEDIAGRAM_DIST)" src/toolchain/hosts/swift/orchestra/audio.td src/toolchain/hosts/swift/orchestra/AudioModels.swift orchestra
