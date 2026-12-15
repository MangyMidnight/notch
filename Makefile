PREFIX  ?= /usr/local
BINDIR  ?= $(PREFIX)/bin
DATADIR ?= $(PREFIX)/share/notch
# The helper scripts: the notch finds them here, so they stay off everyone's PATH.
LIBEXECDIR ?= $(PREFIX)/lib/notch
UNITDIR ?= $(PREFIX)/lib/systemd/user

# The Material Symbols Rounded icon font, found among the installed fonts unless given.
ICONS ?= $(shell find /usr/share/fonts /usr/local/share/fonts $(HOME)/.local/share/fonts \
           -iname 'MaterialSymbolsRounded*.ttf' 2>/dev/null | head -n1)

SCRIPTS = scripts/notch-art scripts/notch-bars scripts/notch-running scripts/notch-stats scripts/notch-weather

.PHONY: install uninstall

install:
	@test -n "$(ICONS)" || { echo "The Material Symbols Rounded font is not installed."; \
	  echo "Arch: pacman -S ttf-material-symbols-variable. Or: make install ICONS=/path/to/MaterialSymbolsRounded.ttf"; exit 1; }
	install -Dm644 -t $(DESTDIR)$(DATADIR) qml/*.qml
	ln -sf "$(ICONS)" $(DESTDIR)$(DATADIR)/icons.ttf
	install -Dm755 -t $(DESTDIR)$(LIBEXECDIR) $(SCRIPTS)
	sed -e 's|@datadir@|$(DATADIR)|' -e 's|@libexecdir@|$(LIBEXECDIR)|' notch.in > notch.tmp && install -Dm755 notch.tmp $(DESTDIR)$(BINDIR)/notch && rm notch.tmp
	sed 's|@bindir@|$(BINDIR)|' notch.service.in > notch.service.tmp && \
	  install -Dm644 notch.service.tmp $(DESTDIR)$(UNITDIR)/notch.service && rm notch.service.tmp
	# On from the start, for every user, at each login: `systemctl --user mask notch` turns it off.
	install -d $(DESTDIR)$(UNITDIR)/graphical-session.target.wants
	ln -sf ../notch.service $(DESTDIR)$(UNITDIR)/graphical-session.target.wants/notch.service

uninstall:
	rm -rf $(DESTDIR)$(DATADIR) $(DESTDIR)$(LIBEXECDIR)
	# The helpers' old place too, from before they moved out of BINDIR.
	rm -f $(DESTDIR)$(BINDIR)/notch $(addprefix $(DESTDIR)$(BINDIR)/,$(notdir $(SCRIPTS)))
	rm -f $(DESTDIR)$(UNITDIR)/notch.service $(DESTDIR)$(UNITDIR)/graphical-session.target.wants/notch.service
