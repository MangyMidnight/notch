PREFIX  ?= /usr/local
BINDIR  ?= $(PREFIX)/bin
DATADIR ?= $(PREFIX)/share/notchd
# The helper scripts: the notch finds them here, so they stay off everyone's PATH.
LIBEXECDIR ?= $(PREFIX)/lib/notchd
UNITDIR ?= $(PREFIX)/lib/systemd/user

# The Material Symbols Rounded icon font, found among the installed fonts unless given.
ICONS ?= $(shell find /usr/share/fonts /usr/local/share/fonts $(HOME)/.local/share/fonts \
           -iname 'MaterialSymbolsRounded*.ttf' 2>/dev/null | head -n1)

SCRIPTS = scripts/notch-art scripts/notch-bars scripts/notch-running scripts/notch-show scripts/notch-stats scripts/notch-weather

.PHONY: install uninstall

install:
	@test -n "$(ICONS)" || { echo "The Material Symbols Rounded font is not installed."; \
	  echo "Arch: pacman -S ttf-material-symbols-variable. Or: make install ICONS=/path/to/MaterialSymbolsRounded.ttf"; exit 1; }
	install -Dm644 -t $(DESTDIR)$(DATADIR) qml/*.qml
	ln -sf "$(ICONS)" $(DESTDIR)$(DATADIR)/icons.ttf
	install -Dm755 -t $(DESTDIR)$(LIBEXECDIR) $(SCRIPTS)
	sed -e 's|@datadir@|$(DATADIR)|' -e 's|@libexecdir@|$(LIBEXECDIR)|' notchd.in > notchd.tmp && install -Dm755 notchd.tmp $(DESTDIR)$(BINDIR)/notchd && rm notchd.tmp
	sed 's|@bindir@|$(BINDIR)|' notchd.service.in > notchd.service.tmp && \
	  install -Dm644 notchd.service.tmp $(DESTDIR)$(UNITDIR)/notchd.service && rm notchd.service.tmp
	# The names from before 2026-12-15 still work: the `notch` command and notch.service.
	ln -sf notchd $(DESTDIR)$(BINDIR)/notch
	ln -sf notchd.service $(DESTDIR)$(UNITDIR)/notch.service
	# On from the start, for every user, at each login: `systemctl --user mask notchd` turns it off.
	install -d $(DESTDIR)$(UNITDIR)/graphical-session.target.wants
	ln -sf ../notchd.service $(DESTDIR)$(UNITDIR)/graphical-session.target.wants/notchd.service

uninstall:
	rm -rf $(DESTDIR)$(DATADIR) $(DESTDIR)$(LIBEXECDIR)
	# The places from before the rename to notchd (2026-12-15) too.
	rm -rf $(DESTDIR)$(PREFIX)/share/notch $(DESTDIR)$(PREFIX)/lib/notch
	# The helpers' old place too, from before they moved out of BINDIR.
	rm -f $(DESTDIR)$(BINDIR)/notchd $(DESTDIR)$(BINDIR)/notch $(addprefix $(DESTDIR)$(BINDIR)/,$(notdir $(SCRIPTS)))
	rm -f $(DESTDIR)$(UNITDIR)/notchd.service $(DESTDIR)$(UNITDIR)/notch.service
	rm -f $(DESTDIR)$(UNITDIR)/graphical-session.target.wants/notchd.service $(DESTDIR)$(UNITDIR)/graphical-session.target.wants/notch.service
