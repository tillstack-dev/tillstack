.DEFAULT_GOAL := help
.PHONY: help bootstrap up down status cost lint

help: ## Show these commands
	@grep -hE "^[a-z]+:.*##" $(MAKEFILE_LIST) | sed -E "s/:.*## /\t/"

bootstrap: ## Create the storage for Terraform state (safe to repeat)
	@./scripts/bootstrap-state.sh

up: ## Build the platform, then the workload
	@./scripts/up.sh

down: ## Remove the workload, then the platform
	@./scripts/down.sh

status: ## Show what is running in Azure
	@./scripts/status.sh

cost: ## Show this month's cost so far
	@./scripts/cost.sh

lint: ## Run every check on every file
	@pre-commit run --all-files
