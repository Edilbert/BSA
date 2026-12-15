# BSA – Bit Shift Assembler

## User Manual (English)

Version of the assembler described here: **15-Dec-2026**

---

## Contents

1. [Introduction](#1-introduction)
2. [Building the assembler](#2-building-the-assembler)
3. [Running the assembler](#3-running-the-assembler)
4. [Source format](#4-source-format)
5. [Numbers, strings and expressions](#5-numbers-strings-and-expressions)
6. [Symbols](#6-symbols)
7. [Target CPUs and instruction set](#7-target-cpus-and-instruction-set)
8. [Addressing modes](#8-addressing-modes)
9. [45GS02 extensions (MEGA65)](#9-45gs02-extensions-mega65)
10. [Pseudo operations (directives)](#10-pseudo-operations-directives)
11. [Macros](#11-macros)
12. [Conditional assembly](#12-conditional-assembly)
13. [Modules and local labels](#13-modules-and-local-labels)
14. [Output files](#14-output-files)
15. [MEGA65 ROM compatibility mode](#15-mega65-rom-compatibility-mode)
16. [Error handling](#16-error-handling)
17. [Limits](#17-limits)
18. [Changes and limitations](#18-changes-and-limitations)
19. [Vim syntax highlighting](#19-vim-syntax-highlighting)
20. [Quick reference](#20-quick-reference)

---

## 1. Introduction

BSA (Bit Shift Assembler) is a cross‑assembler for the 65xx processor family. It runs on a modern host (macOS, Linux, Windows or any system with a standard C compiler) and produces binary code for 8‑bit target machines such as the Commodore computers, Atari, Apple II, Acorn BBC and the MEGA65.

Supported CPUs:

| CPU      | Typical machines                         |
|----------|------------------------------------------|
| `6502`   | Commodore, Atari, Apple II, Acorn BBC    |
| `65SC02` | Apple IIc                                |
| `65C02`  | Apple IIc, Apple IIe (enhanced)          |
| `45GS02` | Commodore C65, MEGA65                    |
| `65816`  | Apple IIgs, C256 Foenix (8‑bit subset)   |

Main features:

* complete 6502 instruction set plus 65C02 and 45GS02 extensions, including the 32‑bit Q instructions of the MEGA65
* automatic selection of zero‑page (base‑page) addressing
* optional automatic branch optimisation (short/long branches) for the 45GS02
* expressions with C‑style operators and priorities
* macros with up to 10 parameters
* conditional assembly (`#if`, `#ifdef`, `#else`, `#endif`, `#error`)
* modules with local labels
* include files
* data directives for bytes, words, strings (ASCII, PETSCII, screen codes), Commodore floating‑point numbers and bit patterns
* a listing file with a cross reference of all symbols
* any number of memory ranges can be written to binary files
* a compatibility mode for the original C65/MEGA65 ROM sources (VAX BSO syntax)

BSA is a command‑line program; there is no graphical user interface.

The software is released into the public domain (see `LICENSE`, The Unlicense).

---

## 2. Building the assembler

The whole assembler consists of a single C source file, `bsa.c`. It uses only the standard C library.

**Linux / macOS / other Unix systems**

```sh
gcc -O2 -o bsa bsa.c -lm
```

(`-lm` links the math library, which is needed on some systems for the floating‑point directives.)

**Windows**

Compile `bsa.c` with Visual C (`cl bsa.c`) or with MinGW/gcc as shown above.

**macOS with Apple Silicon**

The repository contains a ready‑to‑run binary `bsa_m2.x` for Macs with an M‑series CPU. Rename it or copy it to a directory in your `PATH`, for example:

```sh
cp bsa_m2.x /usr/local/bin/bsa
```

---

## 3. Running the assembler

### 3.1 Command line

```
bsa [OPTION]... <source>
```

`<source>` is the name of the source file. If no extension is given, `.asm` is appended:

```sh
bsa hello          # reads hello.asm, writes hello.lst
bsa hello.asm      # the same
bsa rom.src        # reads rom.src, MEGA65 ROM compatibility mode (see chapter 15)
```

Options and the file name may appear in any order.

| Option      | Meaning                                                                    |
|-------------|----------------------------------------------------------------------------|
| `-b`        | enable branch optimisation (45GS02 only, see 9.6)                          |
| `-d`        | write internal debugging details to the file `Debug.lst`                  |
| `-D<NAME>=<value>` | define a symbol; this value overrides a definition in the source   |
| `-i`        | ignore upper/lower case in symbol names                                    |
| `-n`        | include line numbers in the listing                                        |
| `-p`        | write the preprocessed source (macros expanded, skipped lines removed, includes inserted) to `<name>.pp` |
| `-x`        | the source is a BSA listing: remove its hex columns also from the new listing (see 14.4) |

Example:

```sh
bsa -b -n -DC64=1 -DDEBUG=0 kernal
```

### 3.2 Files

For a source named `name.asm` the assembler uses:

| File          | Contents                                                   |
|---------------|------------------------------------------------------------|
| `name.asm`    | source (input)                                             |
| `name.lst`    | listing with symbol cross reference (always written)       |
| `name.pp`     | preprocessed source (option `-p`)                          |
| `Debug.lst`   | debugging information (option `-d`)                        |
| *any*         | binary files defined with `.STORE` inside the source       |

Binary output is controlled exclusively from within the source with the directive `.STORE` (see 10.9). Without `.STORE` no binary file is produced.

### 3.3 Console output

During assembly BSA prints a short report:

```
*******************************************
* Bit Shifter's Assembler 15-Dec-2026     *
* --------------------------------------- *
* Source: hello.asm                       *
* List  : hello.lst                       *
* -b:Off     -i:Off     -n:Off     -x:Off *
*******************************************
* Source Lines:     48                    *
* Symbols     :     10                    *
* Macros      :      0                    *
*******************************************
* OK, no errors                           *
*******************************************
```

With branch optimisation, the number of label changes per pass is reported as well. Symbols that were used but never defined are listed as `* Undefined : name`.

### 3.4 Passes

BSA assembles the source in 20 passes: 19 passes resolve all symbols (forward references, branch length optimisation), the last pass writes the listing and the binary image. Labels may therefore be used before they are defined, also in expressions, data directives and conditions.

---

## 4. Source format

### 4.1 Lines

A source line has the general form

```
[label[:]]  [mnemonic | directive | macro call]  [operand]  [; comment]
```

* Fields are separated by blanks or tabs. The layout is free: labels need not start in column 1, mnemonics may start in column 1.
* A colon after a label is optional.
* A word standing alone on a line is a label. A word that is followed by an operand but is neither a mnemonic of the selected CPU, a directive nor a macro is reported as an error (`Unknown mnemonic or directive`). An **indented** word alone on a line that is an instruction of another CPU (e.g. `PHX` in 6502 code) is reported as well (`Instruction [PHX] not available for CPU 6502`).
* A line may contain at most 255 characters.
* Line ends may be LF or CR LF.

### 4.2 Comments

* Everything after a semicolon `;` (outside of strings) is a comment.
* A line whose first non‑blank character is `*` is a comment line – except `* = address`, which sets the program counter.
* Empty lines are allowed.

```
; full line comment
* this is a comment line as well
        LDA #0          ; trailing comment
```

### 4.3 Case sensitivity

* Mnemonics and directives are **not** case sensitive: `LDA`, `lda` and `Lda` are the same; `.BYTE`, `.byte`, `.Byte` too.
* Symbols (labels, constants, macro names) **are** case sensitive by default: `Lab_10` and `LAB_10` are different symbols.
* Option `-i` or the directive `.CASE -` makes symbols case insensitive. `.CASE +` makes them case sensitive again. As the setting stays active across passes, it is best placed at the beginning of the source.

---

## 5. Numbers, strings and expressions

### 5.1 Numeric constants

| Notation        | Meaning                                                       |
|-----------------|---------------------------------------------------------------|
| `123`           | decimal                                                       |
| `$1A2F`         | hexadecimal                                                   |
| `%01011010`     | binary                                                        |
| `%..**.*..`     | binary with `*` = 1 and `.` = 0 (blanks are ignored)          |
| `'A'`           | character constant (value of the ASCII character)             |
| `@177`          | octal (only in MEGA65 ROM compatibility mode)                 |

A decimal constant containing letters, e.g. `12AB`, is reported as an error ("leading $ for hex missing").

Escape sequences in character constants and strings:

| Escape | Value         |
|--------|---------------|
| `\r`   | 13 (CR)       |
| `\n`   | 10 (LF)       |
| `\a`   | 7 (BEL)       |
| `\e`   | 27 (ESC)      |
| `\0`   | 0             |
| `\x`   | the character `x` itself, e.g. `\"` or `\\` |

`LDA #'` followed by nothing or a blank loads a space character (Commodore syntax).

### 5.2 Program counter

In an operand, `*` at the position of a value denotes the current program counter (address of the first byte of the current instruction):

```
Here    JMP *           ; endless loop
        .FILL $A000-* (0)
```

### 5.3 Operators

Unary operators (prefix):

| Operator | Meaning                                                                |
|----------|------------------------------------------------------------------------|
| `<`      | low byte (bits 0–7)                                                    |
| `>`      | high byte (bits 8–15)                                                  |
| `-`      | negation                                                               |
| `+`      | positive sign                                                          |
| `!`      | logical NOT (result 0 or 1)                                            |
| `~`      | bitwise complement                                                     |
| `^`      | force 16‑bit (absolute) addressing, see 8.3                            |
| `?`      | length in bytes of the data line at a label, see 5.5                   |
| `( )` `[ ]` | grouping                                                            |

Binary operators, highest priority first (operators of equal priority are evaluated from left to right):

| Priority | Operators            | Meaning                                  |
|----------|----------------------|------------------------------------------|
| 11       | `*` `/`              | multiplication, integer division         |
| 10       | `+` `-`              | addition, subtraction                    |
| 9        | `<<` `>>`            | shift left, shift right                  |
| 8        | `<` `<=` `>` `>=`    | comparison                               |
| 7        | `==` `!=`            | equal, not equal                         |
| 6        | `&`                  | bitwise AND                              |
| 5        | `^`                  | bitwise XOR                              |
| 4        | `\|`                 | bitwise OR                               |
| 3        | `&&`                 | logical AND                              |
| 2        | `\|\|`               | logical OR                               |

Comparison and logical operators return `0` (false) or `1` (true). Division by zero yields an undefined value.

Both round and square brackets can be used for grouping. Square brackets are useful where round brackets would be read as indirect addressing:

```
        LDA Table_Offset + 2 * [LEN-1]
        LDA (Ptr),Y                     ; indirect addressing
        LDA [Base+2]*4,X                ; grouping only
```

All calculations use the integer arithmetic of the host (at least 32 bit).

### 5.4 Strings

Strings are enclosed in double quotes `"…"` or apostrophes `'…'`. They are allowed in data directives (`.BYTE`, `.PET`, `.DISP` …) but not as instruction operands.

* Escape sequences as in 5.1 may be used.
* The delimiter inside a string is written twice: `'It''s'`, `"say ""hi"""`. Alternatively use `\'` or `\"`.
* A `^` directly after the closing delimiter, or the suffix `+$80`, sets bit 7 of the **last** character (end marker as used in many Commodore ROM tables):

```
Keywords .BYTE "END"^,"FOR"^      ; $45 $4E $C4 $46 $4F $D2
         .BYTE "NEXT"+$80
```

### 5.5 Length operator `?`

`?Label` returns the number of bytes generated by the `.BYTE`, `.PET`, `.DISP`, `.WORD`, `.BIGW` … line that carries `Label`:

```
Message .BYTE "Hello, world!",13
        LDX #?Message           ; LDX #14
```

### 5.6 Undefined values

A symbol that is not (yet) defined has the internal value `UNDEF` (`$FF0000`). In intermediate passes this is normal. In the final pass, the use of an undefined symbol in an instruction or data directive is an error.

---

## 6. Symbols

### 6.1 Names

A symbol name starts with a letter or `_` and may contain letters, digits, `_`, `.` and `$`. Names are stored with up to 255 characters; in the listing they are shown with up to 30 characters.

> Mnemonics that are valid for the selected CPU (e.g. `LDA`, `INC`) cannot be used as labels. A label with the name of an instruction of another CPU (e.g. `TAB` in 6502 code) is possible in column 1 on a line of its own, or as a constant (`TAB = 9`).

### 6.2 Labels

A name at the beginning of a statement that is neither a mnemonic, a directive nor a macro is a label. It gets the current value of the program counter:

```
Start   LDX #0
Loop:   INX
        BNE Loop
```

A label may stand alone on a line.

### 6.3 Constants

A constant is assigned with `=`:

```
CR      = 13
Screen  = $0400
Columns = 40
LastRow = Screen + 24 * Columns
```

A constant may be assigned several times as long as the value is always the same; different values result in the error "Multiple assignments for label".

### 6.4 Definitions on the command line

`-DNAME=value` defines a symbol before the source is read. Such a symbol is **locked**: assignments in the source are ignored, so the command line has priority:

```
C64 = 1                 ; default in the source
```

```sh
bsa -DC64=0 kernal      ; C64 has the value 0
```

### 6.5 Uninitialised data (BSS)

Besides the program counter, BSA maintains a second address counter for variables that occupy memory but generate no code (BSS):

```
        & = $033A               ; set BSS counter
TXTTAB  .BSS 2                  ; TXTTAB = $033A, counter now $033C
VARTAB  .BSS 2                  ; VARTAB = $033C
Flag    .BSS 1                  ; Flag   = $033E
```

### 6.6 Cross reference

All symbols are listed at the end of the listing with their value and the line numbers in which they are used (see 14.2).

---

## 7. Target CPUs and instruction set

### 7.1 Selecting the CPU

```
        .CPU 6502       ; default
        .CPU 65SC02
        .CPU 65C02
        .CPU 45GS02
        .CPU 65816
```

The CPU can be changed at any point in the source. The default is `6502`. Only instructions and addressing modes valid for the selected CPU are accepted.

### 7.2 6502

All 56 documented 6502 instructions with all addressing modes. Accumulator instructions can be written with or without `A`:

```
        ASL A
        ASL             ; the same
```

### 7.3 65SC02 / 65C02

In addition to the 6502 (BSA treats 65SC02 and 65C02 identically):

| Instruction           | Description                          |
|-----------------------|--------------------------------------|
| `BRA` (also `BRU`)    | branch always                        |
| `PHX` `PLX` `PHY` `PLY` | push/pull X and Y                  |
| `INC A` / `INA`, `DEC A` / `DEA` | increment/decrement accumulator |
| `STZ`                 | store zero (zp, zp,X, abs, abs,X)    |
| `BIT #imm`, `BIT zp,X`, `BIT abs,X` | additional BIT modes   |
| `JMP (abs,X)`         | indexed indirect jump                |
| `ORA/AND/EOR/ADC/STA/LDA/CMP/SBC (zp)` | zero‑page indirect, e.g. `LDA ($FB)` = `B2 FB` |
| `TSB` `TRB`           | test and set/reset bits (zp, abs)    |
| `RMBn` `SMBn` `BBRn` `BBSn` | bit instructions (Rockwell/WDC, **65C02 only**, see 9.5) |

### 7.4 45GS02

All 65C02 instructions plus the extensions of the C65/MEGA65, described in chapter 9.

### 7.5 65816

Support is limited to the 8‑bit subset: in addition to the 65SC02 instructions (without the bit instructions `RMBn` … `BBSn`) the implied instructions `PHD TCS PLD TSA/TSC WDM PHK TCD RTL TDC PHB PLB TYX WAI STP XBA/SWA XCE` and `JSR (abs,X)` (opcode `$FC`) are available. Long addresses, 16‑bit immediate values, `REP`/`SEP` and the block moves `MVN`/`MVP` with operands are not supported.

### 7.6 `BIT` without operand

`BIT` without an operand assembles to the single byte `$2C`. This is the well‑known trick to skip the following two‑byte instruction:

```
        LDA #1
        BIT             ; $2C: skips the next LDA #2
Entry2  LDA #2
```

---

## 8. Addressing modes

### 8.1 Syntax

| Mode                         | Syntax           | Example            |
|------------------------------|------------------|--------------------|
| implied / accumulator        | –  / `A`         | `INX`, `ROL A`     |
| immediate                    | `#value`         | `LDA #$20`         |
| zero page / absolute         | `addr`           | `LDA $FB`, `LDA $C000` |
| indexed X                    | `addr,X`         | `LDA $D000,X`      |
| indexed Y                    | `addr,Y`         | `LDA $D000,Y`      |
| indexed indirect             | `(zp,X)`         | `LDA ($FB,X)`      |
| indirect indexed             | `(zp),Y`         | `LDA ($FB),Y`      |
| indirect                     | `(addr)`         | `JMP ($FFFC)`      |
| 65SC02+: zero‑page indirect  | `(zp)`           | `LDA ($FB)`        |
| relative                     | `target`         | `BNE Loop`         |
| 45GS02: indirect Z           | `(zp),Z`         | `LDA ($FB),Z`      |
| 45GS02: 32‑bit indirect Z    | `[zp],Z`         | `LDA [$FB],Z`      |
| 45GS02: stack relative       | `(offset,SP),Y`  | `LDA ($03,SP),Y`   |
| 45GS02: indexed indirect     | `(abs,X)`        | `JSR (Table,X)`    |

Blanks between the parts (e.g. `$D000, X`) are allowed. The index registers can be written in upper or lower case.

Immediate values must be in the range −128 … 255 (exception: `PHW #value`, 16 bit).

### 8.2 Automatic zero‑page addressing

If an address is less than 256 and the instruction has a zero‑page variant, BSA automatically uses the shorter zero‑page form – also for forward references, which are resolved in the passes:

```
Ptr     = $FB
        LDA Ptr         ; A5 FB      (zero page)
        LDA $C000       ; AD 00 C0   (absolute)
        LDX $20,Y       ; B6 20      (zero page,Y)
```

On the 45GS02 the “zero page” is the base page selected with `.BASE` (see 9.2).

### 8.3 Forcing absolute addressing

Sometimes the absolute form is required even for an address below 256 (e.g. for self‑modifying code or exact timing). Two notations are available:

```
        LDA ^$10        ; AD 10 00
        LDA `$10        ; AD 10 00  (backtick before the operand)
```

---

## 9. 45GS02 extensions (MEGA65)

All features of this chapter require `.CPU 45GS02`.

### 9.1 Z register and further instructions

| Instruction | Description                                       |
|-------------|---------------------------------------------------|
| `LDZ` `STZ` `CPZ` | load Z (`#`, abs, abs,X), store zero, compare Z |
| `INZ` `DEZ` `PHZ` `PLZ` `TAZ` `TZA` | Z register operations   |
| `TAB` `TBA` | transfer A ↔ base page register B                |
| `TSY` `TYS` | transfer stack pointer high byte ↔ Y             |
| `CLE` `SEE` | clear/set extended stack flag                     |
| `NEG` / `NEG A` | negate accumulator                            |
| `ASR` / `ASR A`, `ASR zp`, `ASR zp,X` | arithmetic shift right  |
| `INW zp` `DEW zp` | increment/decrement 16‑bit word in base page |
| `ASW abs` `ROW abs` | arithmetic shift left / rotate left of a 16‑bit word |
| `PHW #imm16`, `PHW abs` | push 16‑bit word                      |
| `TSB` `TRB` | test and set/reset bits (zp, abs)                 |
| `MAP` (= `AUG`) | memory mapping                                |
| `EOM`       | end of mapping (= `NOP`, `$EA`)                   |
| `STY abs,X` | additional addressing mode                        |
| `JSR (abs)`, `JSR (abs,X)` | indirect subroutine calls          |

### 9.2 Base page

The 45GS02 can relocate the zero page to any page (register B). `.BASE` tells the assembler which page is active, so that it can choose base‑page addressing automatically:

```
        .BASE $D0
        LDA #$D0
        TAB             ; B = $D0
        LDA $D012       ; A5 12  (base page)
        LDA $0012       ; AD 12 00 (absolute, not in base page)
```

The default is `.BASE 0`.

### 9.3 Indirect addressing with Z and 32 bit

```
        LDA ($FB),Z     ; B2 FB       16‑bit pointer in $FB/$FC, indexed with Z
        LDA [$FB],Z     ; EA B2 FB    32‑bit pointer in $FB–$FE, indexed with Z
        STA [$FB],Z     ; EA 92 FB
```

For the 32‑bit flat address mode BSA automatically emits the `NOP` prefix (`$EA`).
`LDA ($FB)` is the same as `LDA ($FB),Z` (65C02 notation).

### 9.4 Stack relative addressing

```
        LDA ($03,SP),Y  ; E2 03
        STA ($03,SP),Y  ; 82 03
```

### 9.5 Bit instructions

```
        RMB3 Flags              ; reset bit 3 of a base‑page byte
        SMB7 Flags              ; set   bit 7
        BBR0 Flags,Target       ; branch if bit 0 is reset
        BBS1 Flags,Target       ; branch if bit 1 is set
```

The bit number 0–7 is part of the mnemonic. The address must be in the base page, the branch target within −128…+127 bytes. These instructions are also available with `.CPU 65C02` (Rockwell/WDC 65C02).

### 9.6 Long branches and branch optimisation

Each conditional branch and `BRA` has a long form with a 16‑bit offset, written with a leading `L`:

```
        LBNE Far        ; D3 lo hi
        LBEQ Far        ; F3 lo hi
        LBRA Far        ; 83 lo hi
        BSR  Sub        ; 63 lo hi   branch to subroutine (16‑bit relative)

`BSR` exists only on the 45GS02.
```

Long branches: `LBPL LBMI LBVC LBVS LBCC LBCS LBNE LBEQ LBRA`.

With option **`-b`** BSA chooses the length itself: every short branch (`BNE`, `BEQ`, … `BRA`) whose target is out of range is assembled as a long branch, all others stay short. The number of label changes per pass is shown in the console report. Without `-b` a short branch that is too far away is an error ("Branch too long").

### 9.7 Q register (32 bit)

The Q register combines A, X, Y and Z (A = lowest byte, Z = highest byte) to a 32‑bit register. The Q instructions are written with the suffix `Q`:

| Instruction | Function             | Instruction | Function                  |
|-------------|----------------------|-------------|---------------------------|
| `LDQ`       | load Q               | `ASLQ`      | arithmetic shift left     |
| `STQ`       | store Q              | `LSRQ`      | logical shift right       |
| `ADCQ`      | add with carry       | `ROLQ`      | rotate left               |
| `SBCQ`      | subtract with carry  | `RORQ`      | rotate right              |
| `ANDQ`      | AND                  | `ASRQ`      | arithmetic shift right    |
| `ORQ`       | OR                   | `INQ`       | increment                 |
| `EORQ`      | exclusive OR         | `DEQ`       | decrement                 |
| `CMPQ`      | compare              | `BITQ`      | bit test                  |

Addressing modes:

```
        ASLQ            ; 42 42 0A          Q register (also: ASLQ Q)
        INQ             ; 42 42 1A          Q register (also: INQ Q)
        DEQ             ; 42 42 3A          Q register (also: DEQ Q)
        LDQ  $FB        ; 42 42 A5 FB       base page
        LDQ  $1234      ; 42 42 AD 34 12    absolute
        LDQ  ($FB)      ; 42 42 B2 FB       16‑bit indirect (also: LDQ ($FB),Z)
        LDQ  [$FB]      ; 42 42 EA B2 FB    32‑bit indirect (also: LDQ [$FB],Z)
```

Without a memory operand (Q register) only `ASLQ`, `LSRQ`, `ROLQ`, `RORQ`, `ASRQ`, `INQ` and `DEQ` are possible. `ASRQ` with a memory operand exists only for the base page (`ASRQ $FB` → `42 42 44 FB`).

BSA automatically emits the prefix `$42 $42` (`NEG NEG`) and, for 32‑bit indirect addressing, the additional `$EA`.

---

## 10. Pseudo operations (directives)

Directives are written with a leading dot (`.BYTE`); upper and lower case are equivalent. Many directives may be preceded by a label. (After a label the dot may be omitted, e.g. `Tab BYTE 1,2` – but at the start of a statement a name without dot would be taken as a label, so always use the dot.)

### 10.1 Overview

| Directive          | Function                                                      |
|--------------------|---------------------------------------------------------------|
| `.CPU name`        | select the target CPU                                         |
| `.ORG addr`, `* = addr` | set the program counter                                  |
| `& = addr`         | set the BSS counter                                           |
| `.BSS n`           | reserve n bytes in the BSS area                               |
| `.BASE page`       | base page for the 45GS02                                      |
| `.BYTE` / `.BYT`   | bytes and ASCII strings                                       |
| `.PET`             | PETSCII strings                                               |
| `.DISP`            | screen code strings                                           |
| `.BHEX`            | bytes in hexadecimal without `$`                              |
| `.WORD` / `.WOR`   | 16‑bit words, little endian                                   |
| `.BIGW`            | 16‑bit words, big endian                                      |
| `.HEX4`            | 4 ASCII hex digits of a value                                 |
| `.DEC4`            | 4 ASCII decimal digits of a value                             |
| `.QUAD`            | 32‑bit integer, big endian                                    |
| `.REAL`            | Commodore floating‑point number, 5 bytes                      |
| `.REAL4`           | Commodore floating‑point number, 4 bytes                      |
| `.BITS`            | byte from a bit pattern (MSB first)                           |
| `.LITS`            | byte from a bit pattern (LSB first)                           |
| `.FILL n (v)`      | n bytes with value v                                          |
| `.STORE a,l,"f"`   | write memory range to a binary file                           |
| `.LOAD`            | prefix binary files with a load address                       |
| `.INCLUDE "file"`  | insert a source file                                          |
| `.CASE +` / `.CASE -` | symbols case sensitive / insensitive                       |
| `.SIZE`            | show size of the current module in the listing                |
| `.END`             | end of the source; all following lines are ignored            |
| `.SKI`, `.PAG`, `.NAM`, `.SUBTTL` | accepted for compatibility, no effect          |

### 10.2 `.ORG` and `* =` – program counter

```
        .ORG $E000
        * = $E000               ; the same
```

The program counter may be set any number of times. Code is generated in a 64 KB memory image; it is an error to assemble beyond `$FFFF`.

### 10.3 `.BYTE` – bytes and strings

```
        .BYTE $20,"Example",0
        .BYTE 'A','B',13
        .BYTE <Table,>Table
        .BYT  1,2,3
```

Numeric values are stored as one byte. Values greater than 255 or less than −127 are stored as **two** bytes (little endian), unless the expression starts with `<` or `>`:

```
        .BYTE 300       ; 2C 01
        .BYTE -1        ; FF
        .BYTE <300      ; 2C
```

**Packed and hashed three‑letter codes** (mnemonic tables for machine language monitors and disassemblers):

```
        .BYTE <"BRK"    ; low  byte of packed word
        .BYTE >"BRK"    ; high byte of packed word
        .BYTE #"ABC"    ; 2‑byte hash value
        .BYTE <"BRK",<"ORA",<"ASL"      ; several codes in one line
```

* Packed: each letter is coded with 5 bits (character − 63); the 16‑bit word is `c1<<11 | c2<<6 | c3<<1`. `<"…"` yields the low byte, `>"…"` the high byte.
* Hash: `(c1−64)·729 + (c2−64)·27 + (c3−64)`, stored as a 16‑bit word (little endian).

### 10.4 `.PET` and `.DISP` – Commodore character sets

```
        .PET  "Hello"   ; C8 45 4C 4C 4F
        .DISP "Hello"   ; 48 05 0C 0C 0F
```

* `.PET` converts ASCII to PETSCII for the upper/lower case character set: `A–Z` → `$C1–$DA`, `a–z` → `$41–$5A`.
* `.DISP` converts to screen codes: `a–z` → `$01–$1A`, all other characters unchanged.

Numeric items are allowed as with `.BYTE`.

### 10.5 `.BHEX` – hexadecimal bytes

All numbers are read as hexadecimal without a `$` prefix:

```
        .BHEX 20,1f,33,af       ; 20 1F 33 AF
```

### 10.6 `.WORD`, `.BIGW` – 16‑bit words

```
        .WORD LAB_10, WriteTape, $0200  ; low byte first
        .BIGW LAB_10, WriteTape, $0200  ; high byte first
```

### 10.7 `.HEX4`, `.DEC4`, `.QUAD`

```
        .HEX4 $BEEF     ; "BEEF"  42 45 45 46
        .DEC4 1234      ; "1234"  31 32 33 34
        .QUAD 100000    ; 00 01 86 A0
        .QUAD $000186A0 ; 00 01 86 A0 (hex digits as given)
```

`.HEX4` and `.DEC4` accept expressions. `.QUAD` accepts a decimal number or a sequence of 8 hex digits after `$` (no expressions).

### 10.8 `.REAL`, `.REAL4` – Commodore floating point

```
        .REAL  3.14159265358979 ; 82 49 0F DA A2   5‑byte format (C64 BASIC)
        .REAL4 3.1415926        ; 82 49 0F DA      4‑byte format
        .REAL  $82490FDAA2      ; raw hex bytes (no blanks)
        .REAL  @202,@111,@017,@332,@242 ; raw octal bytes
```

The value is rounded to the mantissa length. The listing shows the decoded value for checking.

### 10.9 `.STORE` – writing binary files

```
        .STORE start, length, "filename"
```

Writes `length` bytes of the memory image beginning at `start` to the file. Up to 20 `.STORE` directives are allowed; each creates one file. The directive may be placed anywhere, typically at the end of the source:

```
        * = $E000
Kernal  ...
        .STORE Kernal, $2000, "kernal.rom"
        .STORE $C000, *-$C000, "part.bin"
```

Memory not filled by code contains `$00` (in MEGA65 ROM compatibility mode `$FF`).

### 10.10 `.LOAD` – Commodore load address

```
        .LOAD
```

If `.LOAD` appears anywhere in the source, **every** binary file written with `.STORE` gets the start address as a 2‑byte prefix (low byte first) – the format of Commodore `PRG` files:

```
        .LOAD
        * = $0801
        ...
        .STORE $0801, *-$0801, "hello.prg"
```

### 10.11 `.FILL` – fill memory

```
        .FILL count (value)
        .FILL 16 ($EA)          ; 16 × NOP
        .FILL $A000-* (0)       ; fill up to $9FFF
```

The count must be between 0 and 32767; the value in brackets is stored as a byte.

### 10.12 `.BITS`, `.LITS` – bit patterns

Eight characters `*` (1) and `.` (0), blanks allowed:

```
        .BITS ..****..          ; 3C   first character = bit 7
        .BITS .*....*.          ; 42
        .LITS ***.....          ; 07   first character = bit 0
```

Handy for character sets and sprites.

### 10.13 `.BSS` and `& =`

See 6.5. `.BSS n` reserves 1–32767 bytes and advances the BSS counter; with a label in front, the label gets the old counter value.

### 10.14 `.BASE`

See 9.2. Value 0–255.

### 10.15 `.INCLUDE`

```
        .INCLUDE "macros.inc"
        !SRC "macros.inc"       ; alternative syntax (ACME)
```

The file is inserted at this point. Includes can be nested up to 99 levels. The file name is relative to the current working directory.

### 10.16 `.CASE`

```
        .CASE -         ; symbols case insensitive (like option -i)
        .CASE +         ; symbols case sensitive (default)
```

### 10.17 `.SIZE`

Writes the size of the current module (number of bytes since `MODULE`) into the listing; see chapter 13.

### 10.18 `.END`

`.END` ends the assembly. All following lines are ignored – also those of the files that include the current file with `.INCLUDE`. This is useful for keeping notes or unused code at the end of a source.

### 10.19 Compatibility directives

`.SKI`, `.PAG`, `.NAM`, `.SUBTTL` (listing control of other assemblers) are accepted and ignored. The prefix `!ADDR` (ACME) is ignored as well.

---

## 11. Macros

### 11.1 Definition

```
MACRO name(param1, param2, ...)
   statements
ENDMAC
```

* A macro has 0 to 10 parameters. The parentheses are required even without parameters: `MACRO SaveRegs()`.
* In the body, every occurrence of a parameter name is replaced by the argument text.
* A macro must be defined before it is used. Up to 64 macros are possible; the body may have any length.

### 11.2 Call

The macro is called by its name, with the arguments in parentheses. A label may precede the call.

```
MACRO LDXY(Word)
   LDX Word
   LDY Word+1
ENDMAC

MACRO PokeB(Adr,Val)
   LDA #Val
   STA Adr
ENDMAC

MACRO SaveRegs()
   PHA
   TXA
   PHA
   TYA
   PHA
ENDMAC

        LDXY(Vector)            ; LDX Vector / LDY Vector+1
        PokeB(BORDER,0)         ; LDA #0 / STA BORDER
Entry   SaveRegs()
```

The listing shows the call followed by the expanded lines.

### 11.3 Rules for arguments

* An argument is any text up to the next comma or the closing parenthesis. Commas and parentheses inside brackets `( )` `[ ]` or inside quotes do not count. Blanks around an argument are removed.

  ```
  MACRO Poke(Adr,Val)
     LDA Val
     STA Adr
  ENDMAC

          Poke($D020,#0)          ; LDA #0        / STA $D020
          Poke(Ptr,#<[Tab+1])     ; LDA #<[Tab+1] / STA Ptr
          Poke(Vector,#',')       ; LDA #','      / STA Vector
  ```

* An addressing mode with a comma outside of brackets, such as `(Ptr),Y`, cannot be passed as one argument. Put the index into the macro body instead, e.g. `LDA Ptr,Y` with the argument `(Ptr)`.
* A parameter is only replaced as a whole word: with the parameter `A`, the body line `STA Abc` stays unchanged.
* The number of arguments in the call must match the definition.

---

## 12. Conditional assembly

### 12.1 Syntax

```
#if expression          ; true if value is defined and not 0
#ifdef symbol           ; true if symbol is defined
#else
#endif
#error message          ; stop assembly with a message
```

The `#` must be the first non‑blank character of the line. Conditions can be nested up to 10 levels.

Undefined symbols in `#if` count as false (they are listed as `Undefined` in the console report). `#ifdef` only tests whether a symbol is defined.

### 12.2 Examples

```
#if C64
        STA $D000
#else
        STA $9000
#endif
```

```
#if C64 | PLUS4          ; true if C64 or PLUS4 is not zero
        LDA #MASK
#if C64
        STA ICR_REG
#else
        STA PLUS4_ICR_REG
#endif                   ; end of inner #if
#endif                   ; end of outer #if
```

```
#ifdef DEBUG
        JSR DumpRegisters
#endif
```

```
#if (MAXLEN & $ff00)
   #error This code is 8 bit only, MAXLEN too large!
#endif
```

`#error` is only executed if it is not in a skipped section.

The conditions are often controlled from the command line:

```sh
bsa -DC64=1 os       # C64 version
bsa -DC64=0 os       # VIC‑20 version
```

In the listing, conditions are marked with `TRUE` or `FALSE`; skipped lines are marked with `SKIP`. A missing `#endif` is reported after the first passes, before the final pass.

---

## 13. Modules and local labels

A module groups a section of code and gives it its own namespace for local labels:

```
MODULE PrintString
        LDY #0
_loop   LDA (Ptr),Y
        BEQ _end
        JSR CHROUT
        INY
        BNE _loop
_end    RTS
ENDMOD

MODULE ClearScreen
        LDX #0
_loop   STA $0400,X     ; no conflict with PrintString's _loop
        INX
        BNE _loop
        RTS
ENDMOD
```

* `MODULE name` defines the label `name` at the current address and opens the scope.
* Within the module, names starting with `_` are local: `_loop` becomes `PrintString_loop` internally and appears with this name in the cross reference.
* `ENDMOD` closes the module and writes its size to the listing:
  `ENDMOD [PrintString] Size = 13 [$d]`.
* `.SIZE` inside the module writes the current size at this point.
* Outside of modules, `_` names are not local. (Before the first `MODULE` they are prefixed with `Main`, e.g. `_init` becomes `Main_init`.)

---

## 14. Output files

### 14.1 Listing

Example (with option `-n`):

```
    4 c000 a9 0d    Start:  LDA #CR
    5 c002 85 fb            STA Ptr
    6 c004 b1 fb            LDA (Ptr),Y
    7 c006 d0 f8            BNE Start
    8 c008 48 65 6c Message .BYTE "Hello\r",0
    9 000d          CR      = 13
```

Columns: line number (option `-n`), address, up to three code bytes, source line. Longer data lines show only the first bytes; for instructions and data of 4 or 5 bytes the remaining bytes are written into the indentation of the source text. Lines with `.ORG` or `* =` show the new address. For constants and labels the value is shown. Lines from include files restart the line numbering; the end of an include file is marked by a comment line.

### 14.2 Symbol tables

At the end of the listing BSA writes three tables:

1. all symbols sorted by value,
2. symbols with values `$0000–$00FF` (zero page), sorted by number of references,
3. symbols with values `$0000–$4000`, sorted by number of references.

Each entry contains the name, the value and the line numbers of all references. The suffixes mean:

| Suffix | Meaning                                         |
|--------|-------------------------------------------------|
| `D`    | definition of the symbol                        |
| `x`    | use in `(zp,X)` addressing                      |
| `y`    | use in `(zp),Y` addressing                      |

Two zero‑page symbols at consecutive addresses, of which the first is used with `(zp),Y`, are shown as a pointer pair, e.g. `PtrLo/PtrHi`.

The tables show at a glance which zero‑page cells are used most – useful when optimising.

### 14.3 Binary files

See `.STORE` (10.9) and `.LOAD` (10.10).

### 14.4 Assembling a listing (`-x`)

BSA can assemble its own listing files again. This allows a listing to be edited and assembled directly:

```sh
cp prog.lst prog2.asm
bsa -x prog2
```

* With option `-x`, listings with and without line numbers are accepted. The columns in front of the source text (line number, address, code bytes, `TRUE`/`FALSE`/`SKIP`) are removed, also from the new listing.
* Without `-x`, listings with line numbers (option `-n`) are recognised automatically.
* The assembly stops at the symbol table of the listing.
* Listings that contain macro calls or `.INCLUDE` should not be assembled again: the listing already contains the expanded macro lines and the included lines, so they would be assembled twice.

---

## 15. MEGA65 ROM compatibility mode

If the source file has the extension `.src`, BSA switches to a mode for the original Commodore C65 / MEGA65 ROM sources, which were written for the VAX BSO assembler:

* CPU `45GS02`
* branch optimisation on (`-b`)
* symbols case insensitive (`-i`)
* unused memory filled with `$FF` instead of `$00`
* octal constants with `@` (e.g. `@177`)
* local labels of the form `10$`, `20$`, which are valid between two normal labels
* `.REAL` accepts octal bytes

The console report shows `!!! MEGA65 ROM compatibility mode !!!`.

---

## 16. Error handling

Errors are written to the console and into the listing, with file name, line number, the source line and a marker `^` under the error position:

```
        BNE Far
        ^

*** Error in file test.asm line 2:
Branch too long (200)
```

Most errors stop the assembly immediately. A few errors (e.g. "Not a byte value") are only counted; the assembly then continues and stops after 10 errors. In both cases BSA ends with exit code 1, so that `make` and scripts can detect the failure; after a successful assembly the exit code is 0.

Frequent messages:

| Message                                   | Cause                                            |
|-------------------------------------------|--------------------------------------------------|
| `NAME = UNDEFINED`                        | symbol used but never defined                    |
| `Unknown mnemonic or directive [x] for CPU y` | typo, or instruction not available on this CPU |
| `Instruction [x] not available for CPU y` | instruction without operand of another CPU, e.g. `PHX` on the 6502 |
| `Branch too long (n)`                     | target out of range; use `-b` or a long branch   |
| `Branch to undefined label`               | branch target not defined                        |
| `Immediate value out of range (n)`        | `#` value not in −128…255                        |
| `Illegal instruction or operand for CPU x`| addressing mode not available on this CPU        |
| `Multiple label definition [x]`           | label defined twice with different values        |
| `Multiple assignments for label [x]`      | constant assigned twice with different values    |
| `Phase error label [x]`                   | label value differs between passes               |
| `Wrong decimal constant or leading $ for hex missing` | e.g. `LDA 1F` instead of `LDA $1F`  |
| `Undefined program counter (PC)`          | code before the first `.ORG` / `* =`             |
| `Wrong # of arguments in [m]`             | macro call with wrong number of arguments        |
| `Syntax error in macro arguments, missing ')'` | macro call without closing parenthesis      |
| `More than 10 #IF or #IFDEF conditions nested` | nesting too deep                            |
| `endif without if`                        | superfluous `#endif`                             |
| `Program counter exceeds 64 KB`           | code beyond `$FFFF`                              |

---

## 17. Limits

| Item                         | Limit        |
|------------------------------|--------------|
| line length                  | 255 characters |
| symbols                      | 8000         |
| macros                       | 64           |
| macro parameters             | 10           |
| nesting of `#if`             | 10           |
| nesting of includes          | 99           |
| `.STORE` files               | 20           |
| file name in `.STORE`        | 79 characters |
| `.FILL`, `.BSS` count        | 32767        |
| address space                | 64 KB        |

---

## 18. Changes and limitations

### 18.1 Changes in version 15-Dec-2026

* Unknown mnemonics and instructions that are not available on the selected CPU are reported as errors. Before, they were silently taken as labels and the rest of the line was ignored. An indented instruction of another CPU without operand (e.g. `PHX` in 6502 code) is reported too.
* `(zp)` addressing (`LDA ($12)`) produces the 65C02 code `B2 12` (on the 45GS02 this is `LDA ($12),Z`). Before, the 32‑bit form `EA B2 12` was generated. On the 6502 it is an error.
* `(zp),Z`, `[zp],Z`, `JSR (abs)`, `STX abs,Y`, `ASR` and `BSR` are accepted only for the 45GS02.
* `TSB`/`TRB` are available for 65SC02, 65C02 and 65816, `RMBn`/`SMBn`/`BBRn`/`BBSn` for the 65C02.
* 65816: `JSR abs` is assembled as `$20` (before: `$FC`).
* Q register: `INQ`, `DEQ` (also `INQ Q`, `DEQ Q`) and `ASRQ zp` are possible; `BITQ` gets its `$42 $42` prefix.
* `.END` ends the assembly.
* Several packed codes `<"…"`, `>"…"`, `#"…"` in one `.BYTE` line.
* Doubled delimiter `""` inside double‑quoted strings.
* Macro arguments may be any text (`$D020`, `#0`, `(Ptr)` …); parameters are replaced as whole words only.
* `#ifdef` with an undefined symbol no longer aborts; undefined symbols in `#if` count as false; 10 nesting levels.
* Absolute paths are accepted for the source file.
* `-x` accepts listings with and without line numbers.
* The listing shows the new address for `.ORG`/`* =` and lists `.LOAD`, `.BASE`, `.SKI`, `.PAG`, `.NAM` and `.SUBTTL`.
* Exit code 1 after errors.

### 18.2 Limitations

* A word standing alone in column 1 is always a label, even if it is a mnemonic of another CPU. A typo in an instruction without operand (e.g. `RTSS`) is also taken as label. Check the symbol table for unexpected names.
* 65816 support is limited to the 8‑bit subset (see 7.5).
* Listings with macro calls or include files cannot be assembled again with `-x` (see 14.4).

---

## 19. Vim syntax highlighting

The file `asm.vim` contains a syntax definition for Vim that knows the 45GS02 mnemonics. Installation:

```sh
mkdir -p ~/.vim/syntax
cp asm.vim ~/.vim/syntax/asm.vim
```

Vim then uses it for files of type `asm`. For `.src` files, add to `~/.vimrc`:

```vim
au BufRead,BufNewFile *.src set filetype=asm
```

---

## 20. Quick reference

```
; ---------- command line ----------
; bsa [-b] [-d] [-DNAME=val] [-i] [-n] [-p] [-x] source[.asm|.src]

; ---------- CPU and addresses ----------
        .CPU 45GS02             ; 6502 65SC02 65C02 45GS02 65816
        * = $2001               ; or .ORG $2001
        & = $0340               ; BSS counter
        .BASE $00               ; base page (45GS02)

; ---------- symbols ----------
CR      = 13                    ; constant
Var     .BSS 2                  ; uninitialised variable
Label:  RTS                     ; label (colon optional)

; ---------- data ----------
        .BYTE 1,$FF,%1010,'A',"text",0
        .BYTE "END"^            ; bit 7 of last char set
        .PET  "Hello"           ; PETSCII
        .DISP "Hello"           ; screen codes
        .BHEX 20,FF,A0
        .WORD Label,$1234       ; little endian
        .BIGW $1234             ; big endian
        .HEX4 $1234             ; "1234"
        .DEC4 99                ; "  99"
        .QUAD 100000            ; 32 bit
        .REAL 3.14159           ; CBM float 5 bytes
        .REAL4 3.14159          ; CBM float 4 bytes
        .BITS ..****..          ; bit pattern
        .FILL 10 ($EA)

; ---------- operators ----------
;  <lo  >hi  ^force16  ?length  *pc  !not  ~compl
;  * / + - << >> < <= > >= == != & ^ | && ||  ( ) [ ]

; ---------- files ----------
        .INCLUDE "defs.inc"
        .LOAD                   ; PRG load address
        .STORE $2001,*-$2001,"prog.prg"

; ---------- macros ----------
MACRO Name(p1,p2)
        LDA #p1
        STA p2
ENDMAC
        Name(Value,Target)

; ---------- conditions ----------
#if EXPR / #ifdef SYM / #else / #endif / #error text

; ---------- modules ----------
MODULE Sub
_loop   DEX
        BNE _loop
        RTS
ENDMOD
```
