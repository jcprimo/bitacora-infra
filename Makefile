ENV         ?= environments/phase1
BOOTSTRAP   := bootstrap

.DEFAULT_GOAL := help

.PHONY: help plan apply teardown

help: ## List available targets
	@printf '\nUsage: make <target>\n\nTargets:\n'
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-15s %s\n", $$1, $$2}'
	@printf '\nEnvironment variables:\n'
	@printf '  ENV         Terraform environment directory (default: $(ENV))\n'
	@printf '  BOOTSTRAP   Bootstrap module directory     (default: $(BOOTSTRAP))\n\n'

plan: ## Run terraform plan for the phase1 environment
	cd $(ENV) && terraform init -input=false && terraform plan

apply: ## Run terraform apply for the phase1 environment
	cd $(ENV) && terraform init -input=false && terraform apply

teardown: ## Destroy all Phase 1 AWS resources (step-by-step, ~10 min)
	@printf '\n\033[33mWARNING: This will destroy all Phase 1 AWS resources.\033[0m\n'
	@printf 'Estimated time: under 10 minutes.\n'
	@printf '\nStep 1/3 — Phase 1 environment...\n'
	cd $(ENV) && terraform destroy
	@printf '\nStep 2/3 — Bootstrap resources (IAM, state bucket, billing alarms)...\n'
	cd $(BOOTSTRAP) && terraform destroy
	@printf '\nStep 3/3 — Done. Verify in the AWS Console that no resources remain.\n'
	@printf 'NOTE: IAM user "primo" and root MFA must be cleaned up manually.\n'
	@printf '      See bootstrap/MANUAL-STEPS.md — "Manual teardown" section.\n\n'
