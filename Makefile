# Perception builds from this checkout alone [REPO-SPLIT-DISTRIBUTION]: the released compiler at scripts/osprey-version
# (scripts/osprey-compiler.sh), registry packages laid into src/osprey/packages (scripts/osprey-packages.sh) and
# osprey-native's hosts from brew or scoop. Recipes live in scripts/make/perception.mk.
# Everyday targets have plain names; the rest start with `_`.
RUN = $(MAKE) -f scripts/make/perception.mk BIN="$(shell scripts/osprey-compiler.sh)"
RARE := studio-bundle guarantees synth-proofs generated-proofs proof-mutants ir-lean-proofs spectral-judge perception-hunt perception-test synth synth-headless synth-vst synth-vst-ui synth-vst-ui-headless synth-vst-spectrum synth-vst-editors daw-models daw-render daw-play daw-playback-rate daw-master-test note-models pocket-orchestra pocket-orchestra-headless

.PHONY: help packages studio record lint test ci website _issue-graph $(addprefix _,$(RARE))

## help: List the targets.
help:
	@grep -h -E '^## ' Makefile | sed 's/^## //'

## studio: Install Perception Studio.app in /Applications. SONG=<project> opens that project after installing.
studio: packages
	$(RUN) studio

## record: Film the Perception Studio on screen playing its marked section into ~/Movies/Perception, every window and its sound, no microphone. OUT=<file.mp4> picks the file.
record:
	$(RUN) studio-record

## lint: Every check but the tests: warnings as errors, formatting of every language, duplication.
lint: packages
	$(RUN) perception-lint
	scripts/lint.sh

## test: The canary: synth package and Studio journeys, the song renderer, and the macOS host smoke.
test: packages
	$(RUN) canary

## ci: The released compiler at scripts/osprey-version, lint, the canary, then the website.
ci: packages
	scripts/lint.sh
	$(RUN) perception-ci

## website: Build the website and run it at http://localhost:8080 with live reload, until Ctrl-C. PORT=<n> picks another port.
website:
	$(MAKE) -C src/studio/website dev

## _issue-graph: Draw the open GitHub issues into target/issue-graph with Osprey's generator and check docs/plans/README.md against them (needs `gh auth login`).
_issue-graph:
	scripts/issue-graph.sh

## packages: Lay the Osprey packages scripts/packages/osprey.lock pins into src/osprey/packages (gitignored) from the registry with osprey-pkg, so the editor resolves them.
packages:
	scripts/osprey-packages.sh

## _<recipe>: Run any other recipe in scripts/make/perception.mk, e.g. `make _synth-vst` or `make _perception-hunt`.
$(addprefix _,$(RARE)): packages
	$(RUN) $(@:_%=%)
