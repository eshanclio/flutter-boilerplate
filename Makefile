# Project commands. Run `make` or `make help` to list targets.
# These mirror the commands documented in AGENTS.md and run in CI.

FLUTTER ?= flutter
DART    ?= dart

INTEGRATION_TARGET ?= integration_test/todo_flow_test.dart
CHROMEDRIVER_PORT  ?= 4444

.DEFAULT_GOAL := help

.PHONY: help install upgrade run gen gen-watch l10n codegen \
        test golden golden-update integration \
        analyze arch format format-check lint-probe \
        check build clean

help: ## List available targets
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z0-9_-]+:.*##/ {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

## --- Dependencies ---------------------------------------------------------

install: ## Install dependencies (flutter pub get)
	$(FLUTTER) pub get

upgrade: ## Upgrade packages to latest versions, then regenerate code
	$(FLUTTER) pub upgrade --major-versions
	$(FLUTTER) pub outdated
	$(MAKE) codegen

## --- Running --------------------------------------------------------------

run: ## Run the app in Chrome
	$(FLUTTER) run -d chrome

build: ## Build for web
	$(FLUTTER) build web

## --- Code generation ------------------------------------------------------

gen: ## Regenerate freezed/riverpod code
	$(DART) run build_runner build --delete-conflicting-outputs

gen-watch: ## Watch and regenerate code during development
	$(DART) run build_runner watch -d

l10n: ## Regenerate localizations
	$(FLUTTER) gen-l10n

codegen: l10n gen ## Regenerate localizations and code

## --- Quality --------------------------------------------------------------

analyze: ## Analyze (includes riverpod_lint)
	$(DART) analyze

lint-probe: ## Verify riverpod_lint is loaded and reporting
	@cp tool/lint_probe/probe.dart tool/lint_probe_active.dart; \
	trap 'rm -f tool/lint_probe_active.dart' EXIT; \
	if $(DART) analyze tool/lint_probe_active.dart 2>&1 | grep -q 'missing_provider_scope'; then \
		echo "riverpod_lint is active."; \
	else \
		echo "riverpod_lint reported nothing: the plugin is not loading."; exit 1; \
	fi

arch: ## Check architecture boundaries
	$(DART) run tool/check_architecture.dart

# Generated files are excluded: build_runner emits at a fixed width and
# dart format has no exclude mechanism.
FORMAT_FILES = $(shell git ls-files '*.dart' | grep -vE '\.(g|freezed)\.dart$$' | grep -v '^lib/l10n/generated/')

format: ## Format source files (skips generated code)
	$(DART) format $(FORMAT_FILES)

format-check: ## Fail if any source file is unformatted
	$(DART) format --output=none --set-exit-if-changed $(FORMAT_FILES)

## --- Tests ----------------------------------------------------------------

test: ## Run all tests except goldens
	$(FLUTTER) test --exclude-tags golden

golden: ## Run golden tests
	$(FLUTTER) test --tags golden

golden-update: ## Update goldens after an intentional visual change
	$(FLUTTER) test --update-goldens --tags golden

integration: ## Run web integration tests (needs chromedriver on CHROMEDRIVER_PORT)
	@curl -sf http://localhost:$(CHROMEDRIVER_PORT)/status >/dev/null || { \
		echo "chromedriver is not running on port $(CHROMEDRIVER_PORT). Start it with:"; \
		echo "  npx --yes @puppeteer/browsers install chromedriver@stable"; \
		echo "  chromedriver --port=$(CHROMEDRIVER_PORT) &"; \
		exit 1; }
	$(FLUTTER) drive \
		--driver=test_driver/integration_test.dart \
		--target=$(INTEGRATION_TARGET) \
		-d web-server

## --- Aggregate ------------------------------------------------------------

check: arch analyze test format-check ## Definition of done: arch, analyze, test, format

clean: ## Remove build artifacts and reinstall dependencies
	$(FLUTTER) clean
	$(FLUTTER) pub get
