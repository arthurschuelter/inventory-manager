SHELL := bash
GODOT ?= godot
GODOT_FLAGS := --headless --path .
TEST_LOG := .test-output.log

.PHONY: test import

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
