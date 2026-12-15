# BSA – Bit Shift Assembler

A cross‑assembler for the **6502 / 65SC02 / 65C02 / 45GS02** CPU family, with support for the 8‑bit subset of the 65816.
It runs on any host with a standard C compiler (macOS, Linux, Windows, …) and produces binary code for
Commodore computers, Atari, Apple II, Acorn BBC and the **MEGA65**.

BSA supports all address modes and instructions of the **45GS02** used in the MEGA65 (Commodore C65),
including the Z register, base page relocation, 32‑bit flat indirect addressing, long branches and the
32‑bit Q instructions.

## Features

* 6502, 65SC02, 65C02 (including the Rockwell/WDC bit instructions) and 45GS02 instruction sets,
  65816 8‑bit subset
* unknown mnemonics and instructions not available on the selected CPU are reported as errors
* automatic zero page / base page addressing, forced absolute addressing with `^` or `` ` ``
* automatic short/long branch optimisation for the 45GS02 (`-b`)
* C‑style expressions with operator priorities, `<` / `>` for low/high byte
* macros with up to 10 parameters; arguments may be any text such as `$D020` or `#0`
* conditional assembly: `#if`, `#ifdef`, `#else`, `#endif`, `#error`
* modules with local labels and size information
* include files
* data directives: bytes, words (little and big endian), ASCII, PETSCII and screen code strings,
  Commodore floating‑point numbers, bit patterns, packed mnemonic codes
* listing file with a full symbol cross reference
* up to 20 binary output files per source, optionally with Commodore load address (PRG format)
* compatibility mode for the original C65/MEGA65 ROM sources (`.src` files, VAX BSO syntax)
* listings can be assembled again (`-x`)

## Building and installing

The assembler is a single C file without dependencies. The supplied `Makefile` works on
Linux, macOS and Windows 11:

| System                         | Command                          | Requirement                        |
|--------------------------------|----------------------------------|------------------------------------|
| Linux                          | `make`                           | gcc or clang, make                 |
| macOS                          | `make`                           | Xcode Command Line Tools           |
| Windows 11, MSYS2 or Git Bash  | `make`                           | MinGW‑w64 gcc                      |
| Windows 11, command prompt     | `mingw32-make`                   | MinGW‑w64 gcc in `PATH`            |

```sh
make                 # build bsa (bsa.exe on Windows)
sudo make install    # install bsa and its man page below /usr/local
bsa hello            # assemble hello.asm
```

### Make targets

| Target           | Action                                                                 |
|------------------|------------------------------------------------------------------------|
| `all` (default)  | build the assembler                                                     |
| `debug`          | rebuild with debug information and without optimisation                |
| `man`            | generate the man page `bsa.1` from `bsa.1.in` (Linux: also `bsa.1.gz`)  |
| `man-view`       | show the generated man page in the terminal                             |
| `man-pdf`        | write the man page as `bsa.pdf`                                         |
| `man-check`      | check the man page for formatting errors                                |
| `install`        | install the assembler and the man page                                  |
| `uninstall`      | remove the installed files                                              |
| `clean`          | remove all generated files                                              |
| `distclean`      | like `clean`, also removes editor backup files                          |
| `help`           | show platform, compiler, targets and install directories               |

### Installation directories

| System                     | Program                              | Man page                          |
|----------------------------|--------------------------------------|-----------------------------------|
| Linux, macOS, MSYS2        | `$(PREFIX)/bin`                      | `$(PREFIX)/share/man/man1`        |
| Windows command prompt     | `%LOCALAPPDATA%\Programs\bsa`        | –                                 |

`PREFIX` defaults to `/usr/local`. To install without administrator rights, for example:

```sh
make PREFIX=$HOME/.local install
```

On Windows add `%LOCALAPPDATA%\Programs\bsa` to the `PATH` after `mingw32-make install`.

Further variables that can be set on the command line: `CC`, `CFLAGS`, `LDFLAGS`, `LDLIBS`,
`BINDIR`, `MANDIR`, `DESTDIR` (for packaging) and `WARN`.
Compiler warnings are switched off by default; `make WARN="-Wall -Wextra"` switches them on.

Without make the assembler can also be built directly:

```sh
gcc -O2 -o bsa bsa.c -lm
```

On Windows, Visual C (`cl bsa.c`) works as well.

### Man page

On Linux and macOS (and MSYS2) `make install` also installs the man page, so after installation

```sh
man bsa
```

shows a summary of options, files and exit codes. The man page is generated from `bsa.1.in`;
the version is taken from the line `Version:` at the beginning of `bsa.c`.
To read it without installing, use `make man-view`; `make man-pdf` creates a printable PDF.
The formatter `mandoc` is used if available (standard on macOS 13 and later), otherwise `groff`.
On Linux the man page is installed compressed (`bsa.1.gz`), on macOS uncompressed.

## Usage

```
bsa [OPTION]... <source>
```

| Option        | Meaning                                                   |
|---------------|-----------------------------------------------------------|
| `-b`          | enable branch optimisation (45GS02)                       |
| `-d`          | write debug information to `Debug.lst`                    |
| `-DNAME=val`  | define a symbol, overriding a definition in the source    |
| `-i`          | ignore case in symbol names                               |
| `-n`          | include line numbers in the listing                       |
| `-p`          | write the preprocessed source to `<name>.pp`              |
| `-x`          | assemble a listing file (skip the hex columns)            |

The exit code is 0 after a successful assembly and 1 after errors.

`bsa hello` reads `hello.asm` and writes the listing with cross reference `hello.lst`.
Binary files are written by the `.STORE` directive in the source.
A source file with the extension `.src` switches on the MEGA65 ROM compatibility mode.

## Example

```asm
; hello.asm – C64 "Hello" program
        .CPU 6502
        .LOAD                           ; write PRG load address
        * = $0801

        .WORD Next,10                   ; BASIC line 10
        .BYTE $9E,"2061",0              ; SYS 2061
Next    .WORD 0

CHROUT  = $FFD2

Start   LDX #0
Loop    LDA Message,X
        BEQ Done
        JSR CHROUT
        INX
        BNE Loop
Done    RTS

Message .BYTE "HELLO, WORLD!",13,0

        .STORE $0801,*-$0801,"hello.prg"
```

```sh
bsa hello
```

## Documentation

* man page `bsa(1)`: `man bsa` after `make install`, or `make man-view`
* [User manual (English)](BSA_Manual_EN.md)
* [Benutzerhandbuch (Deutsch)](BSA_Handbuch_DE.md)

A short reference and the list of changes are also contained in the comment at the beginning of `bsa.c`.

Current version: **15-Dec-2026** – see chapter 18 of the manual for the changes.

## Files

| File          | Contents                                          |
|---------------|---------------------------------------------------|
| `bsa.c`       | source code of the assembler                      |
| `Makefile`    | build, install and man page generation            |
| `bsa.1.in`    | source of the man page `bsa(1)`                   |
| `asm.vim`     | Vim syntax highlighting for 45GS02 assembler code |
| `LICENSE`     | The Unlicense                                     |

## License

This is free and unencumbered software released into the public domain.
See [LICENSE](LICENSE) or <https://unlicense.org>.
