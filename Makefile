# Resolve the GitHub token from a per-identity env var derived from the
# local git identity (e.g. "alexander-gesinn" -> GH_TOKEN_ALEXANDER_GESINN),
# falling back to GH_API_TOKEN for contributors who haven't migrated yet.
GH_USER := $(shell git config user.name)
GH_TOKEN_VAR := GH_TOKEN_$(shell echo $(GH_USER) | tr '[:lower:]-' '[:upper:]_')
GH_TOKEN := $(or $($(GH_TOKEN_VAR)),$(GH_API_TOKEN))

show-current-target = @echo; echo "======= $@ ========"

.PHONY: all
all:

compose = docker compose $(COMPOSE_ARGS)
compose-run = $(compose) run --rm
compose-exec = $(compose) exec -T
compose-cp = docker compose cp
wiki-exec = $(compose-exec) wiki

# ======== Lint ========

# Pinned so that new linter rules arrive as a reviewable update, not by surprise.
HADOLINT_IMAGE := hadolint/hadolint:v2.15.1
# renovate: datasource=docker depName=koalaman/shellcheck-alpine
SHELLCHECK_IMAGE := koalaman/shellcheck-alpine:v0.12.0

.PHONY: lint
lint: lint-dockerfile lint-sh lint-compose

.PHONY: lint-dockerfile
lint-dockerfile:
	$(show-current-target)
	docker run --rm -i $(HADOLINT_IMAGE) < context/Dockerfile

.PHONY: lint-sh
lint-sh:
	$(show-current-target)
	docker run --rm -v $(PWD):/mnt:ro $(SHELLCHECK_IMAGE) shellcheck \
	  /mnt/dev-helpers/outdated.sh \
	  /mnt/context/tools/startup-container.sh \
	  /mnt/tests/security/check.sh

.PHONY: lint-compose
lint-compose:
	$(show-current-target)
	docker compose -f docker-compose.yml config --quiet

# ======== Dependencies ========

# Lists pinned dependencies (extensions, composer packages, images) of
# context/Dockerfile and docker-compose.yml that have a newer upstream version.
# Options via OUTDATED_ARGS, e.g. make outdated OUTDATED_ARGS="--all".
OUTDATED_ARGS ?=
.PHONY: outdated
outdated: require-GH_TOKEN
	@GH_TOKEN="$(GH_TOKEN)" ./dev-helpers/outdated.sh $(OUTDATED_ARGS)

.PHONY: require-GH_TOKEN
require-GH_TOKEN:
ifndef GH_TOKEN
	$(error No GitHub token found. Set $(GH_TOKEN_VAR) (derived from git config user.name "$(GH_USER)") or GH_API_TOKEN as a fallback.)
endif

# ======== Security Test ========

.PHONY: security-test
security-test:
	$(show-current-target)
	$(wiki-exec) bash /security-test/check.sh

# ======== Build ========

.PHONY: build
build:
	docker build \
	  --tag ghcr.io/gesinn-it-pub/openresearch-stack:dev \
	  ./context

# ======== Run ========

.PHONY: up
up:
	$(show-current-target)
	$(compose) up -d

.PHONY: wait-for-wiki
wait-for-wiki:
	$(show-current-target)
	$(compose-run) wait-for-wiki

.PHONY: show-status
show-status:
	$(show-current-target)
	$(compose) ps

.PHONY: show-logs
show-logs:
	docker compose logs -f || exit 0

.PHONY: show-jobs
show-jobs:
	$(show-current-target)
	$(wiki-exec) php maintenance/showJobs.php --list

.PHONY: show-jobs-count
show-jobs-count:
	$(show-current-target)
	$(wiki-exec) php maintenance/showJobs.php

.PHONY: stop
stop:
	$(show-current-target)
	$(compose) stop

.PHONY: down
down:
	$(show-current-target)
	$(compose) down

.PHONY: destroy
destroy:
	$(show-current-target)
	$(compose) down --volumes --remove-orphans

# ======== Develop ========
.PHONY: bash
bash:
	$(show-current-target)
	$(compose) exec wiki bash

# ======== CI ========

.PHONY: ci
ci: lint down build
	$(show-current-target)
	$(MAKE) with-ci destroy up wait-for-wiki security-test || { $(MAKE) ci-cleanup; exit 1; }
	$(MAKE) with-ci destroy
	$(eval COMPOSE_ARGS = )

.PHONY: ci-cleanup
ci-cleanup:
	$(show-current-target)
	$(MAKE) with-ci destroy

.PHONY: with-ci
with-ci:
	$(show-current-target)
	# ...ignoring docker-compose.override.yml and .env
	$(eval COMPOSE_ARGS = -p docker-openresearch-stack-ci -f docker-compose.yml --env-file .env.ci)
	@echo Using docker-compose CI args: $(COMPOSE_ARGS)
