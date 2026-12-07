# omnipowers — developer Makefile
#
# Installs this repo's skills into Claude Code, Codex, and Antigravity by SYMLINK,
# so edits auto-apply without reinstalling. Run `make help` for targets.

SHELL := /bin/bash
INSTALLER := scripts/install-skills.sh
PY := $(if $(OMNIPOWERS_PY),$(OMNIPOWERS_PY),python3)
OPTIMIZE := $(PY) scripts/optimize.py

FORCE ?=
LOCALE ?=
SKILL ?=
SKILLS ?=
BACKEND ?=
MODEL ?=
JUDGE_MODEL ?=
DRY ?=
PROGRESS ?=
EVAL_ROOT ?=
EVALSET ?=
PHASE ?=
MAXTASKS ?=
LOOKBACK ?=
SOURCE ?=
POOL ?=
SCENARIOS ?=
BASELINE ?=
RUNS ?=
JOBS ?=
WORKERS ?=
TEST_ARGS ?=

TARGET ?=
TARGETS ?=
_TARGETS = $(if $(TARGETS),$(TARGETS),$(TARGET))
_SKILLS = $(if $(SKILLS),$(SKILLS),$(SKILL))

.DEFAULT_GOAL := help
.PHONY: help dev status uninstall test optimize optimize-pool optimize-status optimize-adopt optimize-list \
        fitness-triggers fitness-validate fitness-round fitness-compliance

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
	  | awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

dev: ## Symlink skills into target hosts (TARGETS="claude codex antigravity|agy", LOCALE=en|zh-CN, FORCE=1)
	@FORCE='$(FORCE)' $(if $(_TARGETS),OMNIPOWERS_TARGETS='$(_TARGETS)',) bash $(INSTALLER) dev $(if $(LOCALE),--locale '$(LOCALE)',)

status: ## Show host install state and linked locales (TARGETS="...", LOCALE=en|zh-CN)
	@$(if $(_TARGETS),OMNIPOWERS_TARGETS='$(_TARGETS)',) bash $(INSTALLER) status $(if $(LOCALE),--locale '$(LOCALE)',)

uninstall: ## Remove omnipowers skill symlinks (TARGETS="codex agy" for chosen hosts; default: configured targets)
	@$(if $(_TARGETS),OMNIPOWERS_TARGETS='$(_TARGETS)',) bash $(INSTALLER) uninstall $(if $(LOCALE),--locale '$(LOCALE)',)

test: ## Run skill tests (free content checks; TEST_ARGS="--integration" also runs agent tests, costs API)
	@bash tests/run-skill-tests.sh $(TEST_ARGS)

optimize: ## SkillOpt: optimize skills → staged proposals. SKILL=a,b,c|all [SKILLS=] BACKEND=claude|codex [LOCALE=] [MODEL=] [DRY=1] [PROGRESS=1]
	@$(OPTIMIZE) run $(if $(LOCALE),--locale '$(LOCALE)',) $(if $(_SKILLS),--skill '$(_SKILLS)',) $(if $(BACKEND),--backend '$(BACKEND)',) $(if $(MODEL),--model '$(MODEL)',) $(if $(DRY),--dry,) $(if $(PROGRESS),--progress,) $(if $(EVAL_ROOT),--eval-root '$(EVAL_ROOT)',) $(if $(MAXTASKS),--max-tasks '$(MAXTASKS)',) $(if $(LOOKBACK),--lookback-hours '$(LOOKBACK)',) $(if $(SOURCE),--source '$(SOURCE)',) $(if $(JOBS),--jobs '$(JOBS)',) $(if $(POOL),--pool '$(POOL)',)

optimize-pool: ## Harvest+mine the shared task pool ONCE and persist it (e.g. BACKEND=claude MODEL=haiku JOBS=8) [LOCALE=][MAXTASKS=][LOOKBACK=][SOURCE=][POOL=out]
	@$(OPTIMIZE) pool $(if $(LOCALE),--locale '$(LOCALE)',) $(if $(BACKEND),--backend '$(BACKEND)',) $(if $(MODEL),--model '$(MODEL)',) $(if $(MAXTASKS),--max-tasks '$(MAXTASKS)',) $(if $(LOOKBACK),--lookback-hours '$(LOOKBACK)',) $(if $(SOURCE),--source '$(SOURCE)',) $(if $(JOBS),--jobs '$(JOBS)',) $(if $(POOL),--out '$(POOL)',) $(if $(PROGRESS),--progress,)

optimize-status: ## Show staged optimization proposals — SKILL=a,b,c (empty=all staged) [LOCALE=]
	@$(OPTIMIZE) status $(if $(LOCALE),--locale '$(LOCALE)',) $(if $(_SKILLS),--skill '$(_SKILLS)',)

optimize-adopt: ## Apply one skill's staged proposal, with backup — SKILL=name [LOCALE=]
	@$(OPTIMIZE) adopt $(if $(LOCALE),--locale '$(LOCALE)',) --skill '$(SKILL)'

optimize-list: ## List skills + whether each has an eval set / config / staged proposal [LOCALE=]
	@$(OPTIMIZE) list $(if $(LOCALE),--locale '$(LOCALE)',) $(if $(EVAL_ROOT),--eval-root '$(EVAL_ROOT)',)

fitness-triggers: ## Trigger precision/recall for one skill — SKILL= EVALSET= [RUNS=] [WORKERS=] [MODEL=] [LOCALE=]
	@$(PY) scripts/fitness.py triggers $(if $(LOCALE),--locale '$(LOCALE)',) --skill '$(SKILL)' $(if $(EVALSET),--eval-set '$(EVALSET)',) $(if $(RUNS),--runs '$(RUNS)',) $(if $(WORKERS),--workers '$(WORKERS)',) $(if $(MODEL),--model '$(MODEL)',)

fitness-validate: ## Structural validation of every skill via the skill-creator harness [LOCALE=]
	@$(PY) scripts/fitness.py validate $(if $(LOCALE),--locale '$(LOCALE)',)

fitness-round: ## A whole fitness review — preflight + triggers + A/B over every skill [SKILLS=|SKILL=] [PHASE=] [RUNS=] [WORKERS=]
	@$(PY) scripts/fitness.py round $(if $(LOCALE),--locale '$(LOCALE)',) $(if $(_SKILLS),--skills '$(_SKILLS)',) $(if $(PHASE),--phase '$(PHASE)',) $(if $(RUNS),--runs '$(RUNS)',) $(if $(WORKERS),--workers '$(WORKERS)',) $(if $(MODEL),--model '$(MODEL)',)

fitness-compliance: ## Behavioral A/B (skill vs no-skill control) for one skill — SKILL= [SCENARIOS=] [BASELINE=] [RUNS=] [WORKERS=]
	@$(PY) scripts/compliance.py run $(if $(LOCALE),--locale '$(LOCALE)',) --skill '$(SKILL)' $(if $(SCENARIOS),--scenarios '$(SCENARIOS)',) $(if $(BASELINE),--baseline '$(BASELINE)',) $(if $(RUNS),--runs '$(RUNS)',) $(if $(WORKERS),--workers '$(WORKERS)',) $(if $(MODEL),--model '$(MODEL)',) $(if $(JUDGE_MODEL),--judge-model '$(JUDGE_MODEL)',)
