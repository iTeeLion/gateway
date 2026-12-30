# ============================================================
#  Makefile для работы с Docker Compose
#  Использование: make <цель>
# ============================================================

COMPOSE_FILE ?= docker-compose.yml
DC := docker compose -f $(COMPOSE_FILE)

# Сервис для точечных операций: make logs SERVICE=web
SERVICE ?=

# Сколько последних строк логов показывать при старте
LOG_TAIL ?= 100

GREEN  := \033[0;32m
YELLOW := \033[0;33m
RED    := \033[0;31m
NC     := \033[0m

.PHONY: help build rebuild up up-quiet down stop restart logs ps shell update upgrade clean prune

# ------------------------------------------------------------
# Справка (цель по умолчанию)
# ------------------------------------------------------------
help:
	@echo "$(GREEN)Доступные команды:$(NC)"
	@echo "  make build     — собрать образы"
	@echo "  make rebuild   — пересобрать образы без кеша"
	@echo "  make up        — запустить с пересборкой и открыть логи"
	@echo "  make up-quiet  — запустить с пересборкой без логов"
	@echo "  make down      — остановить и удалить контейнеры"
	@echo "  make stop      — остановить контейнеры (без удаления)"
	@echo "  make restart   — перезапустить контейнеры"
	@echo "  make logs      — показать логи (SERVICE=web для одного сервиса)"
	@echo "  make ps        — статус контейнеров"
	@echo "  make shell     — зайти в контейнер (SERVICE=web)"
	@echo "  make update    — обновить образы из registry и пересоздать"
	@echo "  make upgrade   — update + apt update -y + apt upgrade -y на хосте"
	@echo "  make clean     — удалить контейнеры, сети и тома"
	@echo "  make prune     — очистить неиспользуемые образы/сети"
	@echo ""
	@echo "$(YELLOW)Переменные:$(NC)"
	@echo "  COMPOSE_FILE=$(COMPOSE_FILE)"
	@echo "  SERVICE=$(SERVICE)"
	@echo "  LOG_TAIL=$(LOG_TAIL)"

# ------------------------------------------------------------
# Сборка
# ------------------------------------------------------------
build:
	@echo "$(GREEN)>>> Сборка образов$(NC)"
	$(DC) build

rebuild:
	@echo "$(GREEN)>>> Пересборка образов без кеша$(NC)"
	$(DC) build --no-cache

# ------------------------------------------------------------
# Запуск + автоматическое открытие логов
# ------------------------------------------------------------
up:
	@echo "$(GREEN)>>> Запуск контейнеров с пересборкой$(NC)"
	$(DC) up -d --build --force-recreate --remove-orphans
	@$(DC) ps
	@echo "$(GREEN)>>> Логи (Ctrl+C для выхода)$(NC)"
	$(DC) logs -f --tail=$(LOG_TAIL)

# Запуск без логов (для CI / скриптов)
up-quiet:
	@echo "$(GREEN)>>> Запуск контейнеров с пересборкой$(NC)"
	$(DC) up -d --build --force-recreate --remove-orphans
	@$(DC) ps

# ------------------------------------------------------------
# Остановка
# ------------------------------------------------------------
stop:
	@echo "$(YELLOW)>>> Остановка контейнеров$(NC)"
	$(DC) stop

down:
	@echo "$(YELLOW)>>> Остановка и удаление контейнеров$(NC)"
	$(DC) down --remove-orphans

restart:
	@echo "$(GREEN)>>> Перезапуск контейнеров$(NC)"
ifdef SERVICE
	$(DC) restart $(SERVICE)
else
	$(DC) restart
endif

# ------------------------------------------------------------
# Логи
# ------------------------------------------------------------
logs:
	@echo "$(GREEN)>>> Логи (Ctrl+C для выхода)$(NC)"
ifdef SERVICE
	$(DC) logs -f --tail=$(LOG_TAIL) $(SERVICE)
else
	$(DC) logs -f --tail=$(LOG_TAIL)
endif

# ------------------------------------------------------------
# Статус и отладка
# ------------------------------------------------------------
ps:
	@$(DC) ps

shell:
ifndef SERVICE
	@echo "$(RED)Укажите сервис: make shell SERVICE=web$(NC)"
	@exit 1
endif
	$(DC) exec $(SERVICE) /bin/sh || $(DC) exec $(SERVICE) /bin/bash

# ------------------------------------------------------------
# Обновление образов
# ------------------------------------------------------------
update:
	@echo "$(GREEN)>>> Получение новых образов из registry$(NC)"
	$(DC) pull
	@echo "$(GREEN)>>> Пересоздание контейнеров$(NC)"
	$(DC) up -d --force-recreate --remove-orphans
	@$(DC) ps
	@echo "$(GREEN)>>> Логи (Ctrl+C для выхода)$(NC)"
	$(DC) logs -f --tail=$(LOG_TAIL)

# ------------------------------------------------------------
# Полное обновление: docker update + apt update/upgrade
# ------------------------------------------------------------
upgrade:
	@echo "$(GREEN)>>> [1/2] Обновление контейнеров$(NC)"
	$(MAKE) update
	@echo "$(GREEN)>>> [2/2] Обновление пакетов на хосте$(NC)"
	sudo apt update -y
	sudo apt upgrade -y
	@echo "$(GREEN)>>> Готово$(NC)"

# ------------------------------------------------------------
# Очистка
# ------------------------------------------------------------
clean:
	@echo "$(RED)>>> Удаление контейнеров, сетей и томов$(NC)"
	$(DC) down -v --remove-orphans

prune:
	@echo "$(RED)>>> Очистка неиспользуемых ресурсов Docker$(NC)"
	docker system prune -f
