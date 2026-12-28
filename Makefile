SHELL := bash
GODOT ?= godot
GODOT_FLAGS := --headless --path .
TEST_LOG := .test-output.log

WEB_DIR := build/web
WEB_ZIP := build/inventory-manager-web.zip

.PHONY: test import web

## Run the headless test suite. Fails on test failures or GDScript errors.
test: import
	@set -o pipefail; \
	$(GODOT) $(GODOT_FLAGS) --script res://tests/test_runner.gd 2>&1 | tee $(TEST_LOG); \
	status=$$?; \
	if grep -q "SCRIPT ERROR" $(TEST_LOG); then \
		printf '\nScript errors detected during tests.\n'; status=1; \
	fi; \
	rm -f $(TEST_LOG); \
	exit $$status

## Import project assets (needed before tests on a fresh checkout).
import:
	@$(GODOT) $(GODOT_FLAGS) --import >/dev/null 2>&1

## Export the Web build and zip it for itch.io (needs the "Web" export preset).
web: import
	@rm -rf $(WEB_DIR) $(WEB_ZIP)
	@mkdir -p $(WEB_DIR)
	$(GODOT) $(GODOT_FLAGS) --export-release "Web" $(WEB_DIR)/index.html >/dev/null
	@cd $(WEB_DIR) && zip -qr ../$(notdir $(WEB_ZIP)) .
	@echo "Upload $(WEB_ZIP) to itch.io"
