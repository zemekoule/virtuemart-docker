# Dev stack pro modul Packeta (Joomla + VirtueMart) s víc instancemi Joomly.
# Instance = compose.<instance>.yml (j5, j6, …); vybírá se J=<instance>, default DEFAULT_J z .env.
# Makefile je jen tenký obal nad scripts/*.sh — logika zůstává ve skriptech.

-include .env
J ?= $(DEFAULT_J)
export J

.PHONY: certs up down down-all build restart shell shell-root php xdebug mysql logs \
        pack install-module reinstall-module db-snapshot db-restore \
        configure-debug configure-mail configure-vm send-mail reset-env help

help: ## Vypíše dostupné cíle
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(firstword $(MAKEFILE_LIST)) | awk 'BEGIN{FS=":.*?## "}{printf "  %-18s %s\n", $$1, $$2}'

# --- lifecycle ---------------------------------------------------------------
certs: ## HTTPS certifikát pro všechny instance do ~/.dev-certs (vyžaduje mkcert)
	./scripts/certs.sh

up: ## Nahodí instanci J (+ sdílené služby a MariaDB)
	./scripts/up.sh

down: ## Zastaví a odstraní kontejner instance J (data zůstávají)
	docker compose -p vm-$(J) -f compose.$(J).yml down

down-all: ## Zastaví všechny instance i MariaDB (sdílené služby nechá běžet)
	./scripts/down-all.sh

build: ## Rebuild image instance J; ARGS="--no-cache"
	./scripts/build.sh $(ARGS)

restart: ## Restart kontejneru instance J
	./scripts/restart.sh

reset-env: ## Smaže runtime state instance J; ARGS="--with-image" i image
	./scripts/reset-env.sh $(ARGS)

# --- shell / php -------------------------------------------------------------
shell: ## Interaktivní bash v instanci J (www-data)
	./scripts/bash-www-data.sh

shell-root: ## Interaktivní bash v instanci J (root)
	./scripts/bash-root.sh

php: ## PHP CLI v instanci J; ARGS="cli/joomla.php extension:list"
	./scripts/php-www-data.sh $(ARGS)

xdebug: ## PHP CLI s Xdebug triggerem; ARGS="cli/joomla.php …"
	./scripts/xdebug-php-www-data.sh $(ARGS)

mysql: ## MariaDB shell nad databází instance J (heslo asdf je hardcoded i ve skriptech)
	./scripts/mysql.sh

logs: ## Sleduje logy instance J
	docker logs -f --tail=100 vm_$(J)

# --- modul -------------------------------------------------------------------
pack: ## Zazipuje modules/packeta/ → ./packeta.zip
	./scripts/pack-module.sh

install-module: ## Nainstaluje modul do instance J přes Joomla CLI (fresh install)
	./scripts/install-module.sh

reinstall-module: ## Odinstaluje + nainstaluje modul znovu (po změně manifestu / install.sql)
	./scripts/reinstall-module.sh

# --- DB snapshot/restore -----------------------------------------------------
db-snapshot: ## Dump DB instance J → ./db-snapshots/<J>/<NAME>.sql; NAME=clean-joomla-vm
	./scripts/db-snapshot.sh $(NAME)

db-restore: ## Obnoví DB instance J ze ./db-snapshots/<J>/<NAME>.sql; NAME=clean-joomla-vm
	./scripts/db-restore.sh $(NAME)

# --- post-install konfigurace ------------------------------------------------
configure-debug: ## Zapne Joomla debug + maximum error reporting
	./scripts/configure-joomla-debug.sh

configure-mail: ## Nastaví Joomla mailer na SMTP do Mailpitu
	./scripts/configure-joomla-mail.sh

configure-vm: ## Post-install nastavení VirtueMartu (enable shipment plugin, …)
	./scripts/configure-vm-after-install.sh

send-mail: ## Pošle testovací e-mail do Mailpitu (http://mailpit.localhost)
	./scripts/send-test-mail.sh
