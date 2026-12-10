# Dev Makefile for wayback_prices_audit (place in repo root)
# https://github.com/robikkkDVV/wayback_prices_audit.git
# Usage: make help

SERVICE ?= apiserver
TAG     ?= latest
PORT    ?= 8000
COMPOSE ?= docker compose

export TAG

.DEFAULT_GOAL := help

.PHONY: help setup dev up r rebuild fresh down restart update status ps logs \
        shell exec health clean config

## ---------- Setup ----------

setup: ## First-time setup: create logs dir, build, start
	@mkdir -p logs
	$(COMPOSE) up -d --build $(SERVICE)
	@echo "Running -> http://localhost:$(PORT)"

## ---------- Dev loop ----------

dev: ## Build, start and follow logs (Ctrl+C stops following only)
	@mkdir -p logs
	$(COMPOSE) up -d --build $(SERVICE)
	$(COMPOSE) logs -f --tail=50 $(SERVICE)

r: ## Quick rebuild after code changes (cached) and restart
	$(COMPOSE) up -d --build $(SERVICE)

rebuild: ## Full rebuild without cache and restart
	$(COMPOSE) build --no-cache --pull $(SERVICE)
	$(COMPOSE) up -d --force-recreate $(SERVICE)

fresh: ## Wipe container + image, then build and start from scratch
	$(COMPOSE) down --rmi local --remove-orphans
	@mkdir -p logs
	$(COMPOSE) build --no-cache $(SERVICE)
	$(COMPOSE) up -d $(SERVICE)

update: ## git pull, then quick rebuild and restart
	git pull --ff-only
	$(COMPOSE) up -d --build --remove-orphans $(SERVICE)
	@docker image prune -f >/dev/null

## ---------- Manage ----------

up: ## Start the service (no rebuild)
	@mkdir -p logs
	$(COMPOSE) up -d $(SERVICE)

down: ## Stop and remove containers and network
	$(COMPOSE) down

restart: ## Restart the container (no rebuild)
	$(COMPOSE) restart $(SERVICE)

status ps: ## Show container status
	$(COMPOSE) ps

logs: ## Follow service logs
	$(COMPOSE) logs -f --tail=100 $(SERVICE)

shell: ## Open a shell inside the running container
	$(COMPOSE) exec $(SERVICE) /bin/bash || $(COMPOSE) exec $(SERVICE) /bin/sh

exec: ## Run a command in the container: make exec CMD="python --version"
	@test -n "$(CMD)" || { echo 'Usage: make exec CMD="your command"'; exit 1; }
	$(COMPOSE) exec $(SERVICE) $(CMD)

health: ## Check that the service responds on the host port
	@curl -fsS -o /dev/null -w "HTTP %{http_code}\n" http://localhost:$(PORT)/ \
		|| echo "Service not responding on port $(PORT)"

config: ## Validate and print the resolved compose config
	$(COMPOSE) config

## ---------- Cleanup ----------

clean: ## Remove containers and the built image (keeps ./logs)
	$(COMPOSE) down --rmi local --remove-orphans

## ---------- Help ----------

help: ## Show this help
	@echo "Usage: make <target> [TAG=x] [PORT=8000]"
	@echo
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z_ -]+:.*## / {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)
