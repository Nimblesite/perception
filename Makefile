# Perception builds inside an Osprey workspace [REPO-SPLIT]: ospreylang at scripts/osprey-version with
# this repository laid over it (scripts/workspace.sh) in ~/.cache/perception/workspace, outside the checkout so editors and language servers never index ospreylang. Every goal lays the workspace
# down again, so it holds this checkout's files, then runs its recipe from scripts/make/perception.mk there.
# Everyday targets have plain names; the rest start with `_`.
WORKSPACE ?= $(HOME)/.cache/perception/workspace
# The released compiler at scripts/osprey-version; nothing is built from ospreylang source [REPO-SPLIT-DISTRIBUTION]. It
# unpacks under the workspace's target/osprey so BIN is relative there: ospreylang's proof recipes run `./$(BIN)`.
RUN = $(MAKE) -C "$(WORKSPACE)" -f scripts/make/perception.mk OSPREY_PREBUILT=1 BIN="$(shell cd "$(WORKSPACE)" && "$(CURDIR)/scripts/osprey-compiler.sh" target/osprey)"
RARE := compiler studio-bundle synth-proofs perception-hunt perception-test synth synth-headless synth-vst synth-vst-ui synth-vst-ui-headless synth-vst-spectrum synth-vst-editors daw-models daw-render daw-play daw-events-headless daw-playback-rate daw-profile daw-video

.PHONY: help packages studio lint test ci website _workspace $(addprefix _,$(RARE))

## help: List the targets.
help:
	@grep -h -E '^## ' Makefile | sed 's/^## //'

## studio: Install Perception Studio.app in /Applications. SONG=<project.json> opens that project after installing.
studio: _workspace
	$(RUN) studio

## lint: Every check but the tests: warnings as errors, formatting of every language, paths, duplication.
lint: _workspace
	$(RUN) perception-lint
	scripts/lint.sh

## test: The canary: synth package and Studio journeys, the song renderer, and the macOS host smoke.
test: _workspace
	$(RUN) canary

## ci: The released compiler at scripts/osprey-version, lint, the canary, then the website.
ci: _workspace
	scripts/lint.sh
	$(RUN) perception-ci

## website: Build the website into src/studio/website/_site.
website: _workspace
	$(RUN) perception-website

## _workspace: Lay ospreylang, then this repository, into ~/.cache/perception/workspace.
_workspace: packages
	scripts/workspace.sh "$(WORKSPACE)"

## packages: Lay the Osprey packages scripts/packages/osprey.lock pins into src/osprey/packages (gitignored) from the registry with osprey-pkg, so the editor resolves them.
packages:
	scripts/osprey-packages.sh

## _<recipe>: Run any other recipe in scripts/make/perception.mk, e.g. `make _synth-vst`, `make _perception-hunt` or `make _daw-profile`.
$(addprefix _,$(RARE)): _workspace
	$(RUN) $(@:_%=%)
