# Control the homelab from the desktop. Run `make` for an overview.
# Everything goes over SSH; nothing here runs on the server directly.

-include .homelab.env

HOST   ?= $(or $(HOMELAB_HOST),homelab)
REMOTE ?= /opt/homelab
STACKS := $(notdir $(wildcard stacks/*))
STACK  ?=
# Game servers share the RAM, so only one of them runs at a time (make play).
GAMES  := minecraft valheim
GAME   ?=
# Where `make fetch-backups` stores the copies on the desktop
BACKUP_DIR ?= $(HOME)/homelab-backups

# $(call compose,<args>[,<stack>]) runs `docker compose <args>` in a stack's directory on the server
compose = ssh $(HOST) 'cd $(REMOTE)/stacks/$(or $(2),$(STACK)) && docker compose $(1)'

.DEFAULT_GOAL := help
.PHONY: help wake shutdown stay-awake allow-sleep status ssh provision deploy \
        up down restart logs pull update ps mc play phase-start phase-end backup fetch-backups \
        mc-list mc-add mc-remove mc-backup mc-snapshots check-name gateway tunnel lint check-stack

help: ## Show this help
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z_-]+:.*## / {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo ""
	@echo "  Stacks: $(STACKS)"
	@echo "  Games:  $(GAMES)"
	@echo "  Example: make wake && make play GAME=minecraft"

# --- Power -------------------------------------------------------------------

wake: ## Wake the server (Wake-on-LAN) and wait for SSH
	@./scripts/wake.sh $(HOST)

shutdown: ## Power the server off now
	ssh $(HOST) 'sudo systemctl poweroff' || true

stay-awake: ## Disable idle shutdown until the next reboot
	ssh $(HOST) 'touch /run/homelab/keep-awake'

allow-sleep: ## Re-enable idle shutdown
	ssh $(HOST) 'rm -f /run/homelab/keep-awake'

phase-start: ## Play phase: server stays on (also across reboots) until phase-end
	ssh $(HOST) 'touch /var/lib/homelab/play-phase'

phase-end: ## End the play phase, idle shutdown applies again
	ssh $(HOST) 'rm -f /var/lib/homelab/play-phase'

status: ## Uptime, running containers and idle-check verdict
	@ssh $(HOST) 'uptime; echo; docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"; echo; sudo homelab-idle-check --dry-run'

ssh: ## Open a shell on the server
	ssh $(HOST)

# --- Provisioning and deployment ---------------------------------------------

provision: ## Configure the server with Ansible (asks for the sudo password)
	cd ansible && ansible-playbook site.yml

deploy: ## Sync stacks/ (incl. your local .env files) to the server
	rsync -az --delete stacks/ $(HOST):$(REMOTE)/stacks/

# --- Stacks (need STACK=<name>) ----------------------------------------------

check-stack:
	@if [ -z "$(STACK)" ] || [ ! -f "stacks/$(STACK)/compose.yaml" ]; then \
		echo "Usage: make $(firstword $(MAKECMDGOALS)) STACK=<$(shell echo $(STACKS) | tr ' ' '|')>"; exit 1; fi
	@if [ ! -f "stacks/$(STACK)/.env" ]; then \
		echo "Missing stacks/$(STACK)/.env, create it: cp stacks/$(STACK)/.env.example stacks/$(STACK)/.env"; exit 1; fi

up: check-stack deploy ## Start a stack (make up STACK=minecraft)
	$(call compose,up -d)

down: check-stack ## Stop a stack
	$(call compose,down)

restart: check-stack deploy ## Recreate a stack with the current config
	$(call compose,up -d --force-recreate)

logs: check-stack ## Follow a stack's logs
	ssh -t $(HOST) 'cd $(REMOTE)/stacks/$(STACK) && docker compose logs -f --tail=100'

pull: check-stack deploy ## Download newer images for a stack
	$(call compose,pull)

update: pull ## Pull and restart a stack with new images
	$(call compose,up -d)

ps: ## List all containers on the server
	@ssh $(HOST) 'docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"'

play: ## Switch game server, stops the other one (make play GAME=valheim)
	@if [ -z "$(GAME)" ] || ! echo " $(GAMES) " | grep -q " $(GAME) "; then \
		echo "Usage: make play GAME=<$(shell echo $(GAMES) | tr ' ' '|')>"; exit 1; fi
	@$(MAKE) --no-print-directory check-stack STACK=$(GAME)
	@$(MAKE) --no-print-directory deploy
	@for g in $(filter-out $(GAME),$(GAMES)); do \
		ssh $(HOST) "docker ps -q --filter label=com.docker.compose.project=$$g | xargs -r docker stop"; done
	$(call compose,up -d,$(GAME))

backup: ## Run the restic host backup now
	ssh $(HOST) 'sudo systemctl start homelab-backup.service && journalctl -u homelab-backup -n 20 --no-pager'

fetch-backups: ## Copy all (encrypted) backup repositories to this desktop
	@mkdir -p $(BACKUP_DIR)
	ssh $(HOST) 'sudo /usr/local/sbin/homelab-backup-export' > $(BACKUP_DIR)/homelab-$$(date +%F).tar.part \
		&& mv $(BACKUP_DIR)/homelab-$$(date +%F).tar.part $(BACKUP_DIR)/homelab-$$(date +%F).tar
	@ls -lh $(BACKUP_DIR)

mc: ## Minecraft console command (make mc CMD="list")
	ssh $(HOST) 'docker exec mc rcon-cli $(CMD)'

# --- Minecraft shortcuts (docs/06-minecraft.md) ------------------------------
# Minecraft Java names: 3-16 letters, digits or underscores. Checked before anything is sent over SSH;
# NAME is read from the environment (make exports command-line variables), so quotes cannot break out.
check-name:
	@printf '%s' "$$NAME" | grep -Eqx '[A-Za-z0-9_]{3,16}' || { echo "Usage: make $(firstword $(MAKECMDGOALS)) NAME=<Minecraft name>"; exit 1; }

mc-list: ## Who is online, and who is on the whitelist
	@ssh $(HOST) 'docker exec mc rcon-cli list; docker exec mc rcon-cli whitelist list'

mc-add: check-name ## Put a player on the whitelist (make mc-add NAME=Steve)
	ssh $(HOST) 'docker exec mc rcon-cli whitelist add $(NAME)'

mc-remove: check-name ## Remove a player from the whitelist (also delete the name from MC_WHITELIST)
	ssh $(HOST) 'docker exec mc rcon-cli whitelist remove $(NAME)'

mc-backup: ## Back up the Minecraft world now (restic, mc-backup container)
	ssh $(HOST) 'docker exec mc-backup backup now'

mc-snapshots: ## List the Minecraft world backups
	ssh $(HOST) 'docker exec mc-backup restic snapshots'

# --- Gateway for friends (VPS + WireGuard, docs/04-remote-access.md) ---------

gateway: ## Set up the VPS and the WireGuard tunnel (homelab must be awake)
	cd ansible && ansible-playbook gateway.yml

tunnel: ## WireGuard status on the homelab (last handshake, traffic)
	ssh -t $(HOST) 'sudo wg show'

# --- Development -------------------------------------------------------------

lint: ## Run all static checks (same as CI)
	./scripts/lint.sh
