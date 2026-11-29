# Common Pharo project tasks (macOS / Linux).

PHARO_DIR     = pharo-local
PHARO         = ./pharo --headless Pharo.image
TEST_PATTERN  = MetacelloPin.*
PHARO_VERSION = 140
DIR          ?= ../src

.PHONY: help setup load test lint ui check pin lock outdated update screenshots

help:   ## Show available targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  make %-11s %s\n", $$1, $$2}'

setup:  ## Download Pharo (PHARO_VERSION=120|130|140|150) into PHARO_DIR
	mkdir -p $(PHARO_DIR)
	cd $(PHARO_DIR) && curl -fsSL https://get.pharo.org/64/$(PHARO_VERSION)+vm | bash

load:   ## Load (or reload) the project into the Pharo image
	cd $(PHARO_DIR) && $(PHARO) eval --save "$$(cat ../scripts/load-project.st)"

test:   ## Run tests headless
	cd $(PHARO_DIR) && $(PHARO) test --junit-xml-output --fail-on-failure '$(TEST_PATTERN)'

lint:   ## Run Pharo lint rules on the loaded project (exit 1 on a finding)
	cd $(PHARO_DIR) && $(PHARO) st --quit ../scripts/lint.st

ui:     ## Open the Pharo GUI (World menu > Library > Metacello Pin)
	cd $(PHARO_DIR) && ./pharo-ui Pharo.image

check:  ## Report unpinned dependencies under DIR (exit 1 if any)
	cd $(PHARO_DIR) && $(PHARO) metacello-pin check $(DIR)

pin:    ## Replace GitHub refs in BaselineOf* under DIR with commit SHAs
	cd $(PHARO_DIR) && $(PHARO) metacello-pin pin $(DIR)

lock:   ## Write metacello.lock.st for the transitive dependency tree under DIR
	cd $(PHARO_DIR) && $(PHARO) metacello-pin lock $(DIR) --output ../metacello.lock.st

outdated: ## List newer versions of the pinned refs under DIR (exit 1 if any)
	cd $(PHARO_DIR) && $(PHARO) metacello-pin outdated $(DIR)

update: ## Move the pinned refs under DIR to their newest version (PACKAGE=Name[@ref] for one)
	cd $(PHARO_DIR) && $(PHARO) metacello-pin update $(DIR) $(if $(PACKAGE),--package $(PACKAGE))

screenshots: ## Retake the GUI screenshots in docs/images/ (calls the GitHub API)
	cd $(PHARO_DIR) && $(PHARO) st --quit ../scripts/screenshots.st
