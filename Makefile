PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
PROG   := tetherd

.PHONY: install uninstall lint check

install:
	install -d "$(BINDIR)"
	install -m 0755 bin/$(PROG) "$(BINDIR)/$(PROG)"
	@echo "Installed $(PROG) to $(BINDIR)/$(PROG)"

uninstall:
	rm -f "$(BINDIR)/$(PROG)"
	@echo "Removed $(BINDIR)/$(PROG)"

# Syntax check (no execution).
check:
	bash -n bin/$(PROG)
	bash -n install.sh
	bash -n uninstall.sh
	@echo "Syntax OK"

# Static analysis (requires shellcheck).
lint:
	shellcheck bin/$(PROG) install.sh uninstall.sh
