PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
PROG   := tetherd

.PHONY: install uninstall lint check test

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
	bash -n tests/test_tetherd.sh
	@echo "Syntax OK"

# Static analysis (requires shellcheck).
lint:
	shellcheck bin/$(PROG) install.sh uninstall.sh tests/test_tetherd.sh

# Offline test suite (macOS; never touches Wi-Fi). Run with the system bash 3.2
# too, since that is what /usr/bin/env bash finds on a stock Mac.
test:
	bash tests/test_tetherd.sh
	/bin/bash tests/test_tetherd.sh
