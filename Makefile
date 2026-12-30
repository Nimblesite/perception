# Perception builds from this checkout alone [REPO-SPLIT-DISTRIBUTION]: the released compiler at scripts/osprey-version
# (scripts/osprey-compiler.sh), registry packages laid into src/osprey/packages (scripts/osprey-packages.sh) and
# osprey-native's hosts from brew or scoop. Recipes live in scripts/make/perception.mk.
# Everyday targets have plain names; the rest start with `_`.
RUN = $(MAKE) -f scripts/make/perception.mk BIN="$(shell scripts/osprey-compiler.sh)"
RARE := studio-bundle guarantees synth-proofs ir-lean-proofs spectral-judge perception-hunt perception-test synth synth-headless synth-vst synth-vst-ui synth-vst-ui-headless synth-vst-spectrum synth-vst-editors daw-models daw-render daw-play daw-playback-rate daw-master-test note-models pocket-orchestra pocket-orchestra-headless

.PHONY: help packages studio lint test ci website $(addprefix _,$(RARE))

## help: List the targets.
help:
	@grep -h -E '^## ' Makefile | sed 's/^## //'

## studio: Install Perception Studio.app in /Applications. SONG=<project.json> opens that project after installing.
studio: packages
	$(RUN) studio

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

## website: Build the website into src/studio/website/_site.
website:
	$(RUN) perception-website

## packages: Lay the Osprey packages scripts/packages/osprey.lock pins into src/osprey/packages (gitignored) from the registry with osprey-pkg, and the guarantees checker beside them, so the editor resolves them.
packages:
	scripts/osprey-packages.sh
	scripts/proof/guarantees.sh --lay

## _<recipe>: Run any other recipe in scripts/make/perception.mk, e.g. `make _synth-vst` or `make _perception-hunt`.
$(addprefix _,$(RARE)): packages
	$(RUN) $(@:_%=%)
