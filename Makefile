# ---------------------------------------------------------------------------
# Makefile für BSA
#
# Plattformen:
#   Linux                 make
#   macOS                 make            (Xcode Command Line Tools)
#   Windows 11 / MSYS2    make            (MinGW-w64-Shell oder Git Bash)
#   Windows 11 / cmd      mingw32-make    (MinGW-w64 bzw. w64devkit im PATH)
#
# Targets:
#   all (Standard)  Programm bauen
#   debug           Neu bauen mit Debug-Informationen, ohne Optimierung
#   man             Manpage bsa.1 aus bsa.1.in erzeugen (Linux: zusätzlich bsa.1.gz)
#   man-view        erzeugte Manpage im Terminal anzeigen
#   man-pdf         Manpage als PDF (bsa.pdf) erzeugen
#   man-check       Manpage auf Formatfehler prüfen
#   install         Programm und Manpage installieren
#   uninstall       installiertes Programm und Manpage entfernen
#   clean           erzeugte Dateien löschen
#   distclean       wie clean, zusätzlich Editor-Sicherungsdateien
#   help            diese Übersicht anzeigen
#
# Variablen (auf der Kommandozeile überschreibbar):
#   CC, CFLAGS, LDFLAGS, LDLIBS, PREFIX, BINDIR, MANDIR, DESTDIR, DEBUG=1,
#   VERSION (Standard: Zeile "Version:" im Kopf von bsa.c, sonst heutiges Datum)
#   Beispiel:  make PREFIX=$HOME/.local install
# ---------------------------------------------------------------------------

PROG := bsa
# Nur diese Dateien gehören zum Assembler; andere Programme im selben
# Verzeichnis werden ignoriert.
SRCS := $(PROG).c
HDRS :=

# --- Plattform erkennen ----------------------------------------------------

ifeq ($(OS),Windows_NT)
  PLATFORM := windows
  EXE      := .exe
  ifeq ($(origin CC),default)
    CC := gcc
  endif
  ifdef MSYSTEM
    # MSYS2 / Git Bash: Unix-Shell und Unix-Werkzeuge vorhanden
    WINCMD := 0
  else
    # reine Windows-Konsole: Befehle über cmd.exe ausführen
    WINCMD := 1
    SHELL  := cmd.exe
  endif
else
  UNAME_S := $(shell uname -s)
  ifeq ($(UNAME_S),Darwin)
    PLATFORM := macos
  else
    PLATFORM := linux
  endif
  EXE    :=
  WINCMD := 0
endif

TARGET := $(PROG)$(EXE)

# --- Compiler-Einstellungen ------------------------------------------------

ifdef DEBUG
  CFLAGS ?= -g -O0 -DDEBUG
else
  CFLAGS ?= -O2
endif
# Compiler-Warnungen; abschalten mit: make WARN=-w
WARN ?= -Wall -Wextra
override CFLAGS += $(WARN)
# macOS: Option -fno-common wird benötigt
ifeq ($(PLATFORM),macos)
  override CFLAGS += -fno-common
endif
LDFLAGS ?=
LDLIBS  ?= -lm

# --- Installationsziel -----------------------------------------------------

ifeq ($(WINCMD),1)
  PREFIX ?= $(LOCALAPPDATA)\Programs\$(PROG)
  BINDIR ?= $(PREFIX)
else
  PREFIX ?= /usr/local
  BINDIR ?= $(PREFIX)/bin
endif

INSTALL ?= install

# --- Manpage ---------------------------------------------------------------
# Linux: komprimiert (bsa.1.gz), macOS: unkomprimiert (bsa.1).
# Formatierer: mandoc (macOS ab 13, viele Linux-Systeme) oder groff.

MANSRC  := $(PROG).1.in
MANPAGE := $(PROG).1
MANDIR  ?= $(PREFIX)/share/man/man1
ifeq ($(WINCMD),0)
  VERSION ?= $(shell sed -n 's/^Version: *//p' $(PROG).c 2>/dev/null | head -n 1)
  ifeq ($(VERSION),)
    override VERSION := $(shell date +%Y.%m.%d)
  endif
endif
MANDATE := $(shell date +%Y-%m-%d)

ifeq ($(PLATFORM),linux)
  MANFILE := $(MANPAGE).gz
else
  MANFILE := $(MANPAGE)
endif

ifeq ($(WINCMD),0)
  HAVE_MANDOC := $(shell command -v mandoc 2>/dev/null)
endif
ifneq ($(HAVE_MANDOC),)
  ROFF_TXT   := mandoc -man -Tutf8
  ROFF_PDF   := mandoc -man -Tpdf
  ROFF_CHECK := mandoc -man -Tlint -Wwarning
else
  ROFF_TXT   := groff -man -Tutf8
  ROFF_PDF   := groff -man -Tpdf
  ROFF_CHECK := groff -man -ww -z
endif

# --- Regeln ----------------------------------------------------------------

.PHONY: all debug man man-view man-pdf man-check install uninstall clean distclean help

all: $(TARGET)

$(TARGET): $(SRCS) $(HDRS)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $(SRCS) $(LDLIBS)

debug:
	$(MAKE) clean
	$(MAKE) DEBUG=1

ifeq ($(WINCMD),1)

man man-view man-pdf man-check:
	@echo Manpages werden nur unter Linux, macOS und MSYS2 erzeugt.

install: $(TARGET)
	if not exist "$(DESTDIR)$(BINDIR)" mkdir "$(DESTDIR)$(BINDIR)"
	copy /Y $(TARGET) "$(DESTDIR)$(BINDIR)\$(TARGET)"

uninstall:
	if exist "$(DESTDIR)$(BINDIR)\$(TARGET)" del /Q "$(DESTDIR)$(BINDIR)\$(TARGET)"

clean:
	if exist $(TARGET) del /Q $(TARGET)
	if exist *.o del /Q *.o

distclean: clean
	if exist *~ del /Q *~
	if exist *.bak del /Q *.bak

else

man: $(MANFILE)

$(MANPAGE): $(MANSRC)
	sed -e 's/@VERSION@/$(VERSION)/g' -e 's/@DATE@/$(MANDATE)/g' $(MANSRC) > $@

$(MANPAGE).gz: $(MANPAGE)
	gzip -9 -n -c $(MANPAGE) > $@

man-view: $(MANPAGE)
	$(ROFF_TXT) $(MANPAGE) | less -R

man-pdf: $(PROG).pdf

$(PROG).pdf: $(MANPAGE)
	$(ROFF_PDF) $(MANPAGE) > $@

man-check: $(MANPAGE)
	$(ROFF_CHECK) $(MANPAGE)

install: $(TARGET) $(MANFILE)
	$(INSTALL) -d "$(DESTDIR)$(BINDIR)"
	$(INSTALL) -m 755 $(TARGET) "$(DESTDIR)$(BINDIR)/$(TARGET)"
	$(INSTALL) -d "$(DESTDIR)$(MANDIR)"
	$(INSTALL) -m 644 $(MANFILE) "$(DESTDIR)$(MANDIR)/$(MANFILE)"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/$(TARGET)"
	rm -f "$(DESTDIR)$(MANDIR)/$(MANPAGE)" "$(DESTDIR)$(MANDIR)/$(MANPAGE).gz"

clean:
	rm -f $(TARGET) *.o $(MANPAGE) $(MANPAGE).gz $(PROG).pdf
	rm -rf $(TARGET).dSYM

distclean: clean
	rm -f *~ *.bak

endif

help:
	@echo Plattform: $(PLATFORM)   Compiler: $(CC)   Ziel: $(TARGET)
	@echo Targets:   all debug man man-view man-pdf man-check install uninstall clean distclean help
	@echo Install:   $(DESTDIR)$(BINDIR)  Manpage: $(DESTDIR)$(MANDIR)
