# Convenience targets for platform operators
# Usage: make -C platform/automation verify

PLATFORM_ROOT := $(abspath ..)
SCRIPTS := $(PLATFORM_ROOT)/scripts

.PHONY: verify health backup-all install-harbor install-argocd offline-help

verify:
	$(SCRIPTS)/validation/verify-install.sh

health:
	$(SCRIPTS)/validation/health-check.sh

backup-all:
	$(SCRIPTS)/backup/backup.sh --component all

install-harbor:
	$(SCRIPTS)/install/install-harbor.sh

install-argocd:
	$(SCRIPTS)/install/install-argocd.sh

offline-help:
	@echo "On connected bastion:"
	@echo "  $(SCRIPTS)/offline/download-images.sh"
	@echo "  $(SCRIPTS)/offline/download-charts.sh"
	@echo "  $(SCRIPTS)/offline/export-images.sh"
