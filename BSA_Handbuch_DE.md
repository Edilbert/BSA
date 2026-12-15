# BSA – Bit Shift Assembler

## Benutzerhandbuch (Deutsch)

Beschriebene Version des Assemblers: **15-Dec-2026**

---

## Inhalt

1. [Einführung](#1-einführung)
2. [Übersetzen des Assemblers](#2-übersetzen-des-assemblers)
3. [Aufruf](#3-aufruf)
4. [Aufbau des Quelltexts](#4-aufbau-des-quelltexts)
5. [Zahlen, Zeichenketten und Ausdrücke](#5-zahlen-zeichenketten-und-ausdrücke)
6. [Symbole](#6-symbole)
7. [Ziel-CPUs und Befehlssatz](#7-ziel-cpus-und-befehlssatz)
8. [Adressierungsarten](#8-adressierungsarten)
9. [Erweiterungen des 45GS02 (MEGA65)](#9-erweiterungen-des-45gs02-mega65)
10. [Pseudobefehle (Direktiven)](#10-pseudobefehle-direktiven)
11. [Makros](#11-makros)
12. [Bedingte Assemblierung](#12-bedingte-assemblierung)
13. [Module und lokale Labels](#13-module-und-lokale-labels)
14. [Ausgabedateien](#14-ausgabedateien)
15. [MEGA65-ROM-Kompatibilitätsmodus](#15-mega65-rom-kompatibilitätsmodus)
16. [Fehlerbehandlung](#16-fehlerbehandlung)
17. [Grenzen](#17-grenzen)
18. [Änderungen und Einschränkungen](#18-änderungen-und-einschränkungen)
19. [Syntaxhervorhebung in Vim](#19-syntaxhervorhebung-in-vim)
20. [Kurzreferenz](#20-kurzreferenz)

---

## 1. Einführung

BSA (Bit Shift Assembler) ist ein Cross-Assembler für die 65xx-Prozessorfamilie. Er läuft auf einem modernen Rechner (macOS, Linux, Windows oder jedem System mit einem Standard-C-Compiler) und erzeugt Binärcode für 8-Bit-Zielrechner wie die Commodore-Computer, Atari, Apple II, Acorn BBC und den MEGA65.

Unterstützte CPUs:

| CPU      | Typische Rechner                         |
|----------|------------------------------------------|
| `6502`   | Commodore, Atari, Apple II, Acorn BBC    |
| `65SC02` | Apple IIc                                |
| `65C02`  | Apple IIc, Apple IIe (enhanced)          |
| `45GS02` | Commodore C65, MEGA65                    |
| `65816`  | Apple IIgs, C256 Foenix (8-Bit-Teilmenge)|

Die wichtigsten Eigenschaften:

* vollständiger 6502-Befehlssatz sowie die Erweiterungen von 65C02 und 45GS02, einschließlich der 32-Bit-Q-Befehle des MEGA65
* automatische Wahl der Zeropage- bzw. Basepage-Adressierung
* optionale automatische Sprungoptimierung (kurze/lange Verzweigungen) für den 45GS02
* Ausdrücke mit Operatoren und Prioritäten wie in C
* Makros mit bis zu 10 Parametern
* bedingte Assemblierung (`#if`, `#ifdef`, `#else`, `#endif`, `#error`)
* Module mit lokalen Labels
* Include-Dateien
* Datendirektiven für Bytes, Wörter, Zeichenketten (ASCII, PETSCII, Bildschirmcode), Commodore-Gleitkommazahlen und Bitmuster
* Listing mit Querverweisliste aller Symbole
* beliebige Speicherbereiche lassen sich als Binärdateien schreiben
* ein Kompatibilitätsmodus für die originalen C65/MEGA65-ROM-Quellen (Syntax des VAX-BSO-Assemblers)

BSA ist ein Kommandozeilenprogramm; eine grafische Oberfläche gibt es nicht.

Die Software ist gemeinfrei (siehe `LICENSE`, The Unlicense).

---

## 2. Übersetzen des Assemblers

Der gesamte Assembler besteht aus einer einzigen C-Quelldatei, `bsa.c`. Er benötigt nur die C-Standardbibliothek.

**Linux / macOS / andere Unix-Systeme**

```sh
gcc -O2 -o bsa bsa.c -lm
```

(`-lm` bindet die Mathematikbibliothek ein, die manche Systeme für die Gleitkomma-Direktiven brauchen.)

**Windows**

`bsa.c` mit Visual C (`cl bsa.c`) oder mit MinGW/gcc wie oben übersetzen.

**macOS mit Apple Silicon**

Das Repository enthält ein fertiges Programm `bsa_m2.x` für Macs mit M-Prozessor. Es kann umbenannt oder in ein Verzeichnis im `PATH` kopiert werden, zum Beispiel:

```sh
cp bsa_m2.x /usr/local/bin/bsa
```

---

## 3. Aufruf

### 3.1 Kommandozeile

```
bsa [OPTION]... <quelle>
```

`<quelle>` ist der Name der Quelldatei. Fehlt die Endung, wird `.asm` angehängt:

```sh
bsa hello          # liest hello.asm, schreibt hello.lst
bsa hello.asm      # dasselbe
bsa rom.src        # liest rom.src, MEGA65-ROM-Kompatibilitätsmodus (Kapitel 15)
```

Optionen und Dateiname dürfen in beliebiger Reihenfolge stehen.

| Option      | Bedeutung                                                                  |
|-------------|----------------------------------------------------------------------------|
| `-b`        | Sprungoptimierung einschalten (nur 45GS02, siehe 9.6)                      |
| `-d`        | interne Debug-Informationen in die Datei `Debug.lst` schreiben             |
| `-D<NAME>=<wert>` | Symbol definieren; dieser Wert hat Vorrang vor einer Definition im Quelltext |
| `-i`        | Groß-/Kleinschreibung bei Symbolnamen ignorieren                           |
| `-n`        | Zeilennummern ins Listing schreiben                                        |
| `-p`        | vorverarbeiteten Quelltext (Makros expandiert, übersprungene Zeilen entfernt, Includes eingefügt) nach `<name>.pp` schreiben |
| `-x`        | die Quelle ist ein BSA-Listing: dessen Hex-Spalten auch im neuen Listing entfernen (siehe 14.4) |

Beispiel:

```sh
bsa -b -n -DC64=1 -DDEBUG=0 kernal
```

### 3.2 Dateien

Für eine Quelle `name.asm` verwendet der Assembler:

| Datei         | Inhalt                                                     |
|---------------|------------------------------------------------------------|
| `name.asm`    | Quelltext (Eingabe)                                        |
| `name.lst`    | Listing mit Symbol-Querverweisliste (wird immer geschrieben) |
| `name.pp`     | vorverarbeiteter Quelltext (Option `-p`)                   |
| `Debug.lst`   | Debug-Informationen (Option `-d`)                          |
| *beliebig*    | Binärdateien, die im Quelltext mit `.STORE` festgelegt sind |

Die Binärausgabe wird ausschließlich im Quelltext mit der Direktive `.STORE` gesteuert (siehe 10.9). Ohne `.STORE` entsteht keine Binärdatei.

### 3.3 Bildschirmausgabe

Während der Assemblierung gibt BSA einen kurzen Bericht aus:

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

Mit Sprungoptimierung wird zusätzlich die Zahl der Label-Änderungen je Durchlauf angezeigt. Symbole, die benutzt, aber nie definiert wurden, erscheinen als `* Undefined : name`.

### 3.4 Durchläufe

BSA assembliert den Quelltext in 20 Durchläufen: 19 Durchläufe lösen alle Symbole auf (Vorwärtsreferenzen, Optimierung der Sprunglängen), der letzte schreibt Listing und Speicherabbild. Labels dürfen deshalb vor ihrer Definition benutzt werden, auch in Ausdrücken, Datendirektiven und Bedingungen.

---

## 4. Aufbau des Quelltexts

### 4.1 Zeilen

Eine Quelltextzeile hat allgemein die Form

```
[label[:]]  [mnemonic | direktive | makroaufruf]  [operand]  [; kommentar]
```

* Die Felder werden durch Leerzeichen oder Tabulatoren getrennt. Das Format ist frei: Labels müssen nicht in Spalte 1 stehen, Mnemonics dürfen in Spalte 1 stehen.
* Ein Doppelpunkt nach einem Label ist erlaubt, aber nicht nötig.
* Ein Wort allein in einer Zeile ist ein Label. Ein Wort, auf das ein Operand folgt, das aber weder Mnemonic der gewählten CPU noch Direktive noch Makro ist, wird als Fehler gemeldet (`Unknown mnemonic or directive`). Ebenso gemeldet wird ein **eingerücktes** Wort allein in der Zeile, das ein Befehl einer anderen CPU ist (z. B. `PHX` in 6502-Code: `Instruction [PHX] not available for CPU 6502`).
* Eine Zeile darf höchstens 255 Zeichen lang sein.
* Zeilenenden können LF oder CR LF sein.

### 4.2 Kommentare

* Alles nach einem Semikolon `;` (außerhalb von Zeichenketten) ist Kommentar.
* Eine Zeile, deren erstes Nicht-Leerzeichen `*` ist, ist eine Kommentarzeile – außer `* = adresse`, das den Programmzähler setzt.
* Leerzeilen sind erlaubt.

```
; Kommentarzeile
* auch das ist eine Kommentarzeile
        LDA #0          ; Kommentar am Zeilenende
```

### 4.3 Groß- und Kleinschreibung

* Mnemonics und Direktiven unterscheiden **nicht** zwischen Groß- und Kleinschreibung: `LDA`, `lda` und `Lda` sind gleich, ebenso `.BYTE`, `.byte`, `.Byte`.
* Symbole (Labels, Konstanten, Makronamen) unterscheiden standardmäßig **sehr wohl**: `Lab_10` und `LAB_10` sind verschiedene Symbole.
* Die Option `-i` oder die Direktive `.CASE -` schaltet die Unterscheidung bei Symbolen ab, `.CASE +` wieder ein. Da die Einstellung über die Durchläufe hinweg erhalten bleibt, gehört sie am besten an den Anfang des Quelltexts.

---

## 5. Zahlen, Zeichenketten und Ausdrücke

### 5.1 Zahlenkonstanten

| Schreibweise    | Bedeutung                                                     |
|-----------------|---------------------------------------------------------------|
| `123`           | dezimal                                                       |
| `$1A2F`         | hexadezimal                                                   |
| `%01011010`     | binär                                                         |
| `%..**.*..`     | binär mit `*` = 1 und `.` = 0 (Leerzeichen werden ignoriert)  |
| `'A'`           | Zeichenkonstante (Wert des ASCII-Zeichens)                    |
| `@177`          | oktal (nur im MEGA65-ROM-Kompatibilitätsmodus)                |

Eine Dezimalkonstante mit Buchstaben, z. B. `12AB`, wird als Fehler gemeldet („leading $ for hex missing“).

Escape-Sequenzen in Zeichenkonstanten und Zeichenketten:

| Escape | Wert          |
|--------|---------------|
| `\r`   | 13 (CR)       |
| `\n`   | 10 (LF)       |
| `\a`   | 7 (BEL)       |
| `\e`   | 27 (ESC)      |
| `\0`   | 0             |
| `\x`   | das Zeichen `x` selbst, z. B. `\"` oder `\\` |

`LDA #'` ohne weiteres Zeichen oder gefolgt von einem Leerzeichen lädt ein Leerzeichen (Commodore-Schreibweise).

### 5.2 Programmzähler

In einem Operanden steht `*` an der Stelle eines Wertes für den aktuellen Programmzähler (Adresse des ersten Bytes des aktuellen Befehls):

```
Here    JMP *           ; Endlosschleife
        .FILL $A000-* (0)
```

### 5.3 Operatoren

Einstellige Operatoren (vorangestellt):

| Operator | Bedeutung                                                              |
|----------|------------------------------------------------------------------------|
| `<`      | Low-Byte (Bits 0–7)                                                    |
| `>`      | High-Byte (Bits 8–15)                                                  |
| `-`      | Negation                                                               |
| `+`      | positives Vorzeichen                                                   |
| `!`      | logisches NICHT (Ergebnis 0 oder 1)                                    |
| `~`      | bitweises Komplement                                                   |
| `^`      | 16-Bit-(absolute) Adressierung erzwingen, siehe 8.3                    |
| `?`      | Länge in Bytes der Datenzeile an einem Label, siehe 5.5                |
| `( )` `[ ]` | Klammerung                                                          |

Zweistellige Operatoren, höchste Priorität zuerst (Operatoren gleicher Priorität werden von links nach rechts ausgewertet):

| Priorität | Operatoren          | Bedeutung                                |
|-----------|---------------------|------------------------------------------|
| 11        | `*` `/`             | Multiplikation, ganzzahlige Division     |
| 10        | `+` `-`             | Addition, Subtraktion                    |
| 9         | `<<` `>>`           | Linksschieben, Rechtsschieben            |
| 8         | `<` `<=` `>` `>=`   | Vergleich                                |
| 7         | `==` `!=`           | gleich, ungleich                         |
| 6         | `&`                 | bitweises UND                            |
| 5         | `^`                 | bitweises exklusives ODER                |
| 4         | `\|`                | bitweises ODER                           |
| 3         | `&&`                | logisches UND                            |
| 2         | `\|\|`              | logisches ODER                           |

Vergleichs- und logische Operatoren liefern `0` (falsch) oder `1` (wahr). Eine Division durch null ergibt einen undefinierten Wert.

Zur Klammerung dienen runde und eckige Klammern. Eckige Klammern sind dort nützlich, wo runde Klammern als indirekte Adressierung gelesen würden:

```
        LDA Table_Offset + 2 * [LEN-1]
        LDA (Ptr),Y                     ; indirekte Adressierung
        LDA [Base+2]*4,X                ; nur Klammerung
```

Gerechnet wird mit der Ganzzahlarithmetik des Wirtsrechners (mindestens 32 Bit).

### 5.4 Zeichenketten

Zeichenketten stehen in Anführungszeichen `"…"` oder Apostrophen `'…'`. Sie sind in Datendirektiven (`.BYTE`, `.PET`, `.DISP` …) erlaubt, nicht aber als Operand eines Befehls.

* Escape-Sequenzen wie in 5.1 sind möglich.
* Der Begrenzer wird innerhalb der Zeichenkette verdoppelt: `'It''s'`, `"say ""hi"""`. Alternativ schreibt man `\'` oder `\"`.
* Ein `^` direkt nach dem schließenden Begrenzer oder die Endung `+$80` setzt Bit 7 des **letzten** Zeichens (Endekennung, wie in vielen Commodore-ROM-Tabellen):

```
Keywords .BYTE "END"^,"FOR"^      ; $45 $4E $C4 $46 $4F $D2
         .BYTE "NEXT"+$80
```

### 5.5 Längenoperator `?`

`?Label` liefert die Anzahl der Bytes, die die Zeile `.BYTE`, `.PET`, `.DISP`, `.WORD`, `.BIGW` … mit diesem Label erzeugt:

```
Message .BYTE "Hello, world!",13
        LDX #?Message           ; LDX #14
```

### 5.6 Undefinierte Werte

Ein (noch) nicht definiertes Symbol hat intern den Wert `UNDEF` (`$FF0000`). In den Zwischendurchläufen ist das normal. Im letzten Durchlauf ist die Verwendung eines undefinierten Symbols in einem Befehl oder einer Datendirektive ein Fehler.

---

## 6. Symbole

### 6.1 Namen

Ein Symbolname beginnt mit einem Buchstaben oder `_` und darf Buchstaben, Ziffern, `_`, `.` und `$` enthalten. Namen werden mit bis zu 255 Zeichen gespeichert; im Listing erscheinen höchstens 30 Zeichen.

> Mnemonics, die für die gewählte CPU gültig sind (z. B. `LDA`, `INC`), können nicht als Label verwendet werden. Ein Label mit dem Namen eines Befehls einer anderen CPU (z. B. `TAB` in 6502-Code) ist möglich, und zwar in Spalte 1 allein in einer Zeile oder als Konstante (`TAB = 9`).

### 6.2 Labels

Ein Name am Anfang einer Anweisung, der weder Mnemonic noch Direktive noch Makro ist, ist ein Label. Es erhält den aktuellen Wert des Programmzählers:

```
Start   LDX #0
Loop:   INX
        BNE Loop
```

Ein Label darf auch allein in einer Zeile stehen.

### 6.3 Konstanten

Eine Konstante wird mit `=` zugewiesen:

```
CR      = 13
Screen  = $0400
Columns = 40
LastRow = Screen + 24 * Columns
```

Eine Konstante darf mehrmals zugewiesen werden, sofern der Wert stets gleich ist; verschiedene Werte führen zum Fehler „Multiple assignments for label“.

### 6.4 Definitionen auf der Kommandozeile

`-DNAME=wert` definiert ein Symbol, bevor der Quelltext gelesen wird. Ein solches Symbol ist **gesperrt**: Zuweisungen im Quelltext werden ignoriert, die Kommandozeile hat also Vorrang:

```
C64 = 1                 ; Voreinstellung im Quelltext
```

```sh
bsa -DC64=0 kernal      ; C64 hat den Wert 0
```

### 6.5 Nicht initialisierte Daten (BSS)

Neben dem Programmzähler führt BSA einen zweiten Adresszähler für Variablen, die Speicher belegen, aber keinen Code erzeugen (BSS):

```
        & = $033A               ; BSS-Zähler setzen
TXTTAB  .BSS 2                  ; TXTTAB = $033A, Zähler jetzt $033C
VARTAB  .BSS 2                  ; VARTAB = $033C
Flag    .BSS 1                  ; Flag   = $033E
```

### 6.6 Querverweisliste

Am Ende des Listings stehen alle Symbole mit Wert und den Zeilennummern, in denen sie verwendet werden (siehe 14.2).

---

## 7. Ziel-CPUs und Befehlssatz

### 7.1 Wahl der CPU

```
        .CPU 6502       ; Voreinstellung
        .CPU 65SC02
        .CPU 65C02
        .CPU 45GS02
        .CPU 65816
```

Die CPU kann an jeder Stelle des Quelltexts gewechselt werden. Voreingestellt ist `6502`. Es werden nur Befehle und Adressierungsarten angenommen, die die gewählte CPU kennt.

### 7.2 6502

Alle 56 dokumentierten 6502-Befehle mit allen Adressierungsarten. Akkumulatorbefehle können mit oder ohne `A` geschrieben werden:

```
        ASL A
        ASL             ; dasselbe
```

### 7.3 65SC02 / 65C02

Zusätzlich zum 6502 (BSA behandelt 65SC02 und 65C02 gleich):

| Befehl                | Beschreibung                         |
|-----------------------|--------------------------------------|
| `BRA` (auch `BRU`)    | unbedingte Verzweigung               |
| `PHX` `PLX` `PHY` `PLY` | X und Y auf den Stapel / vom Stapel |
| `INC A` / `INA`, `DEC A` / `DEA` | Akkumulator erhöhen/vermindern |
| `STZ`                 | Null speichern (zp, zp,X, abs, abs,X) |
| `BIT #imm`, `BIT zp,X`, `BIT abs,X` | weitere BIT-Adressierungen |
| `JMP (abs,X)`         | indiziert-indirekter Sprung          |
| `ORA/AND/EOR/ADC/STA/LDA/CMP/SBC (zp)` | Zeropage indirekt, z. B. `LDA ($FB)` = `B2 FB` |
| `TSB` `TRB`           | Bits testen und setzen/löschen (zp, abs) |
| `RMBn` `SMBn` `BBRn` `BBSn` | Bitbefehle (Rockwell/WDC, **nur 65C02**, siehe 9.5) |

### 7.4 45GS02

Alle 65C02-Befehle sowie die Erweiterungen von C65/MEGA65, beschrieben in Kapitel 9.

### 7.5 65816

Die Unterstützung beschränkt sich auf die 8-Bit-Teilmenge: Zusätzlich zu den 65SC02-Befehlen (ohne die Bitbefehle `RMBn` … `BBSn`) gibt es die impliziten Befehle `PHD TCS PLD TSA/TSC WDM PHK TCD RTL TDC PHB PLB TYX WAI STP XBA/SWA XCE` sowie `JSR (abs,X)` (Opcode `$FC`). Lange Adressen, 16-Bit-Direktwerte, `REP`/`SEP` und die Blockbefehle `MVN`/`MVP` mit Operanden werden nicht unterstützt.

### 7.6 `BIT` ohne Operand

`BIT` ohne Operand ergibt das einzelne Byte `$2C`. Das ist der bekannte Trick, den folgenden Zwei-Byte-Befehl zu überspringen:

```
        LDA #1
        BIT             ; $2C: überspringt das folgende LDA #2
Entry2  LDA #2
```

---

## 8. Adressierungsarten

### 8.1 Schreibweise

| Art                          | Syntax           | Beispiel           |
|------------------------------|------------------|--------------------|
| implizit / Akkumulator       | –  / `A`         | `INX`, `ROL A`     |
| unmittelbar                  | `#wert`          | `LDA #$20`         |
| Zeropage / absolut           | `adr`            | `LDA $FB`, `LDA $C000` |
| X-indiziert                  | `adr,X`          | `LDA $D000,X`      |
| Y-indiziert                  | `adr,Y`          | `LDA $D000,Y`      |
| indiziert-indirekt           | `(zp,X)`         | `LDA ($FB,X)`      |
| indirekt-indiziert           | `(zp),Y`         | `LDA ($FB),Y`      |
| indirekt                     | `(adr)`          | `JMP ($FFFC)`      |
| 65SC02+: Zeropage indirekt   | `(zp)`           | `LDA ($FB)`        |
| relativ                      | `ziel`           | `BNE Loop`         |
| 45GS02: indirekt Z           | `(zp),Z`         | `LDA ($FB),Z`      |
| 45GS02: 32 Bit indirekt Z    | `[zp],Z`         | `LDA [$FB],Z`      |
| 45GS02: stapelrelativ        | `(offset,SP),Y`  | `LDA ($03,SP),Y`   |
| 45GS02: indiziert-indirekt   | `(abs,X)`        | `JSR (Table,X)`    |

Leerzeichen zwischen den Teilen (z. B. `$D000, X`) sind erlaubt. Die Indexregister dürfen groß oder klein geschrieben werden.

Unmittelbare Werte müssen im Bereich −128 … 255 liegen (Ausnahme: `PHW #wert`, 16 Bit).

### 8.2 Automatische Zeropage-Adressierung

Ist eine Adresse kleiner als 256 und hat der Befehl eine Zeropage-Variante, verwendet BSA automatisch die kürzere Zeropage-Form – auch bei Vorwärtsreferenzen, die in den Durchläufen aufgelöst werden:

```
Ptr     = $FB
        LDA Ptr         ; A5 FB      (Zeropage)
        LDA $C000       ; AD 00 C0   (absolut)
        LDX $20,Y       ; B6 20      (Zeropage,Y)
```

Beim 45GS02 ist die „Zeropage“ die mit `.BASE` gewählte Basepage (siehe 9.2).

### 8.3 Absolute Adressierung erzwingen

Manchmal wird auch für eine Adresse unter 256 die absolute Form gebraucht (z. B. bei selbstmodifizierendem Code oder genauem Timing). Dafür gibt es zwei Schreibweisen:

```
        LDA ^$10        ; AD 10 00
        LDA `$10        ; AD 10 00  (Backtick vor dem Operanden)
```

---

## 9. Erweiterungen des 45GS02 (MEGA65)

Alles in diesem Kapitel setzt `.CPU 45GS02` voraus.

### 9.1 Z-Register und weitere Befehle

| Befehl      | Beschreibung                                      |
|-------------|---------------------------------------------------|
| `LDZ` `STZ` `CPZ` | Z laden (`#`, abs, abs,X), Null speichern, Z vergleichen |
| `INZ` `DEZ` `PHZ` `PLZ` `TAZ` `TZA` | Operationen mit dem Z-Register |
| `TAB` `TBA` | A ↔ Basepage-Register B übertragen                |
| `TSY` `TYS` | High-Byte des Stapelzeigers ↔ Y übertragen        |
| `CLE` `SEE` | Extended-Stack-Flag löschen/setzen                |
| `NEG` / `NEG A` | Akkumulator negieren                          |
| `ASR` / `ASR A`, `ASR zp`, `ASR zp,X` | arithmetisch rechts schieben |
| `INW zp` `DEW zp` | 16-Bit-Wort in der Basepage erhöhen/vermindern |
| `ASW abs` `ROW abs` | 16-Bit-Wort arithmetisch links schieben / links rotieren |
| `PHW #imm16`, `PHW abs` | 16-Bit-Wort auf den Stapel            |
| `TSB` `TRB` | Bits testen und setzen/löschen (zp, abs)          |
| `MAP` (= `AUG`) | Speicher-Mapping                              |
| `EOM`       | Ende des Mappings (= `NOP`, `$EA`)                |
| `STY abs,X` | zusätzliche Adressierungsart                      |
| `JSR (abs)`, `JSR (abs,X)` | indirekte Unterprogrammaufrufe     |

### 9.2 Basepage

Der 45GS02 kann die Zeropage auf eine beliebige Seite verlegen (Register B). Mit `.BASE` teilt man dem Assembler mit, welche Seite aktiv ist, damit er die Basepage-Adressierung automatisch wählen kann:

```
        .BASE $D0
        LDA #$D0
        TAB             ; B = $D0
        LDA $D012       ; A5 12  (Basepage)
        LDA $0012       ; AD 12 00 (absolut, nicht in der Basepage)
```

Voreingestellt ist `.BASE 0`.

### 9.3 Indirekte Adressierung mit Z und 32 Bit

```
        LDA ($FB),Z     ; B2 FB       16-Bit-Zeiger in $FB/$FC, indiziert mit Z
        LDA [$FB],Z     ; EA B2 FB    32-Bit-Zeiger in $FB–$FE, indiziert mit Z
        STA [$FB],Z     ; EA 92 FB
```

Für die flache 32-Bit-Adressierung erzeugt BSA das nötige `NOP`-Präfix (`$EA`) selbst.
`LDA ($FB)` ist gleichbedeutend mit `LDA ($FB),Z` (65C02-Schreibweise).

### 9.4 Stapelrelative Adressierung

```
        LDA ($03,SP),Y  ; E2 03
        STA ($03,SP),Y  ; 82 03
```

### 9.5 Bitbefehle

```
        RMB3 Flags              ; Bit 3 eines Basepage-Bytes löschen
        SMB7 Flags              ; Bit 7 setzen
        BBR0 Flags,Target       ; verzweigen, wenn Bit 0 gelöscht ist
        BBS1 Flags,Target       ; verzweigen, wenn Bit 1 gesetzt ist
```

Die Bitnummer 0–7 ist Teil des Mnemonics. Die Adresse muss in der Basepage liegen, das Sprungziel innerhalb von −128…+127 Bytes. Diese Befehle gibt es auch bei `.CPU 65C02` (Rockwell/WDC 65C02).

### 9.6 Lange Verzweigungen und Sprungoptimierung

Jede bedingte Verzweigung und `BRA` hat eine lange Form mit 16-Bit-Distanz, geschrieben mit vorangestelltem `L`:

```
        LBNE Far        ; D3 lo hi
        LBEQ Far        ; F3 lo hi
        LBRA Far        ; 83 lo hi
        BSR  Sub        ; 63 lo hi   Unterprogrammaufruf (16 Bit relativ)

`BSR` gibt es nur beim 45GS02.
```

Lange Verzweigungen: `LBPL LBMI LBVC LBVS LBCC LBCS LBNE LBEQ LBRA`.

Mit der Option **`-b`** wählt BSA die Länge selbst: Jede kurze Verzweigung (`BNE`, `BEQ`, … `BRA`), deren Ziel außer Reichweite liegt, wird als lange Verzweigung assembliert, alle anderen bleiben kurz. Die Anzahl der Label-Änderungen je Durchlauf erscheint im Bericht auf dem Bildschirm. Ohne `-b` ist eine zu weite kurze Verzweigung ein Fehler („Branch too long“).

### 9.7 Q-Register (32 Bit)

Das Q-Register fasst A, X, Y und Z (A = niedrigstes Byte, Z = höchstes Byte) zu einem 32-Bit-Register zusammen. Die Q-Befehle werden mit der Endung `Q` geschrieben:

| Befehl      | Funktion             | Befehl      | Funktion                  |
|-------------|----------------------|-------------|---------------------------|
| `LDQ`       | Q laden              | `ASLQ`      | arithmetisch links schieben |
| `STQ`       | Q speichern          | `LSRQ`      | logisch rechts schieben   |
| `ADCQ`      | Addition mit Übertrag | `ROLQ`     | links rotieren            |
| `SBCQ`      | Subtraktion mit Übertrag | `RORQ`  | rechts rotieren           |
| `ANDQ`      | UND                  | `ASRQ`      | arithmetisch rechts schieben |
| `ORQ`       | ODER                 | `INQ`       | erhöhen                   |
| `EORQ`      | exklusives ODER      | `DEQ`       | vermindern                |
| `CMPQ`      | vergleichen          | `BITQ`      | Bittest                   |

Adressierungsarten:

```
        ASLQ            ; 42 42 0A          Q-Register (auch: ASLQ Q)
        INQ             ; 42 42 1A          Q-Register (auch: INQ Q)
        DEQ             ; 42 42 3A          Q-Register (auch: DEQ Q)
        LDQ  $FB        ; 42 42 A5 FB       Basepage
        LDQ  $1234      ; 42 42 AD 34 12    absolut
        LDQ  ($FB)      ; 42 42 B2 FB       16 Bit indirekt (auch: LDQ ($FB),Z)
        LDQ  [$FB]      ; 42 42 EA B2 FB    32 Bit indirekt (auch: LDQ [$FB],Z)
```

Ohne Speicheroperand (Q-Register) sind nur `ASLQ`, `LSRQ`, `ROLQ`, `RORQ`, `ASRQ`, `INQ` und `DEQ` möglich. `ASRQ` mit Speicheroperand gibt es nur für die Basepage (`ASRQ $FB` → `42 42 44 FB`).

BSA erzeugt das Präfix `$42 $42` (`NEG NEG`) und bei 32-Bit-indirekter Adressierung das zusätzliche `$EA` selbst.

---

## 10. Pseudobefehle (Direktiven)

Direktiven werden mit einem führenden Punkt geschrieben (`.BYTE`); Groß- und Kleinschreibung sind gleichwertig. Vielen Direktiven darf ein Label vorangehen. (Nach einem Label darf der Punkt fehlen, z. B. `Tab BYTE 1,2` – am Anfang einer Anweisung würde ein Name ohne Punkt aber als Label gelesen; deshalb immer den Punkt schreiben.)

### 10.1 Übersicht

| Direktive          | Funktion                                                      |
|--------------------|---------------------------------------------------------------|
| `.CPU name`        | Ziel-CPU wählen                                               |
| `.ORG adr`, `* = adr` | Programmzähler setzen                                      |
| `& = adr`          | BSS-Zähler setzen                                             |
| `.BSS n`           | n Bytes im BSS-Bereich reservieren                            |
| `.BASE seite`      | Basepage für den 45GS02                                       |
| `.BYTE` / `.BYT`   | Bytes und ASCII-Zeichenketten                                 |
| `.PET`             | PETSCII-Zeichenketten                                         |
| `.DISP`            | Zeichenketten in Bildschirmcode                               |
| `.BHEX`            | Bytes hexadezimal ohne `$`                                    |
| `.WORD` / `.WOR`   | 16-Bit-Wörter, Little Endian                                  |
| `.BIGW`            | 16-Bit-Wörter, Big Endian                                     |
| `.HEX4`            | 4 ASCII-Hexziffern eines Wertes                               |
| `.DEC4`            | 4 ASCII-Dezimalziffern eines Wertes                           |
| `.QUAD`            | 32-Bit-Ganzzahl, Big Endian                                   |
| `.REAL`            | Commodore-Gleitkommazahl, 5 Bytes                             |
| `.REAL4`           | Commodore-Gleitkommazahl, 4 Bytes                             |
| `.BITS`            | Byte aus einem Bitmuster (höchstes Bit zuerst)                |
| `.LITS`            | Byte aus einem Bitmuster (niedrigstes Bit zuerst)             |
| `.FILL n (w)`      | n Bytes mit dem Wert w                                        |
| `.STORE a,l,"d"`   | Speicherbereich in eine Binärdatei schreiben                  |
| `.LOAD`            | Binärdateien eine Ladeadresse voranstellen                    |
| `.INCLUDE "datei"` | Quelldatei einfügen                                           |
| `.CASE +` / `.CASE -` | Symbole mit / ohne Unterscheidung der Schreibweise         |
| `.SIZE`            | Größe des aktuellen Moduls im Listing anzeigen                |
| `.END`             | Ende des Quelltexts; alle folgenden Zeilen werden ignoriert   |
| `.SKI`, `.PAG`, `.NAM`, `.SUBTTL` | aus Kompatibilitätsgründen angenommen, ohne Wirkung |

### 10.2 `.ORG` und `* =` – Programmzähler

```
        .ORG $E000
        * = $E000               ; dasselbe
```

Der Programmzähler darf beliebig oft gesetzt werden. Der Code entsteht in einem Speicherabbild von 64 KB; über `$FFFF` hinaus zu assemblieren ist ein Fehler.

### 10.3 `.BYTE` – Bytes und Zeichenketten

```
        .BYTE $20,"Example",0
        .BYTE 'A','B',13
        .BYTE <Table,>Table
        .BYT  1,2,3
```

Zahlenwerte werden als ein Byte abgelegt. Werte größer als 255 oder kleiner als −127 werden als **zwei** Bytes (Little Endian) abgelegt, es sei denn, der Ausdruck beginnt mit `<` oder `>`:

```
        .BYTE 300       ; 2C 01
        .BYTE -1        ; FF
        .BYTE <300      ; 2C
```

**Gepackte und gehashte Dreibuchstaben-Codes** (Mnemonic-Tabellen für Maschinensprachemonitore und Disassembler):

```
        .BYTE <"BRK"    ; Low-Byte des gepackten Wortes
        .BYTE >"BRK"    ; High-Byte des gepackten Wortes
        .BYTE #"ABC"    ; 2-Byte-Hashwert
        .BYTE <"BRK",<"ORA",<"ASL"      ; mehrere Codes in einer Zeile
```

* Gepackt: Jeder Buchstabe wird mit 5 Bit kodiert (Zeichen − 63); das 16-Bit-Wort ist `c1<<11 | c2<<6 | c3<<1`. `<"…"` liefert das Low-Byte, `>"…"` das High-Byte.
* Hash: `(c1−64)·729 + (c2−64)·27 + (c3−64)`, abgelegt als 16-Bit-Wort (Little Endian).

### 10.4 `.PET` und `.DISP` – Commodore-Zeichensätze

```
        .PET  "Hello"   ; C8 45 4C 4C 4F
        .DISP "Hello"   ; 48 05 0C 0C 0F
```

* `.PET` wandelt ASCII in PETSCII für den Groß-/Kleinschrift-Zeichensatz: `A–Z` → `$C1–$DA`, `a–z` → `$41–$5A`.
* `.DISP` wandelt in Bildschirmcode: `a–z` → `$01–$1A`, alle anderen Zeichen bleiben unverändert.

Zahleneinträge sind wie bei `.BYTE` erlaubt.

### 10.5 `.BHEX` – hexadezimale Bytes

Alle Zahlen werden ohne `$`-Präfix als hexadezimal gelesen:

```
        .BHEX 20,1f,33,af       ; 20 1F 33 AF
```

### 10.6 `.WORD`, `.BIGW` – 16-Bit-Wörter

```
        .WORD LAB_10, WriteTape, $0200  ; Low-Byte zuerst
        .BIGW LAB_10, WriteTape, $0200  ; High-Byte zuerst
```

### 10.7 `.HEX4`, `.DEC4`, `.QUAD`

```
        .HEX4 $BEEF     ; "BEEF"  42 45 45 46
        .DEC4 1234      ; "1234"  31 32 33 34
        .QUAD 100000    ; 00 01 86 A0
        .QUAD $000186A0 ; 00 01 86 A0 (Hexziffern wie angegeben)
```

`.HEX4` und `.DEC4` nehmen Ausdrücke an. `.QUAD` nimmt eine Dezimalzahl oder eine Folge von 8 Hexziffern nach `$` an (keine Ausdrücke).

### 10.8 `.REAL`, `.REAL4` – Commodore-Gleitkommazahlen

```
        .REAL  3.14159265358979 ; 82 49 0F DA A2   5-Byte-Format (C64-BASIC)
        .REAL4 3.1415926        ; 82 49 0F DA      4-Byte-Format
        .REAL  $82490FDAA2      ; rohe Hex-Bytes (ohne Leerzeichen)
        .REAL  @202,@111,@017,@332,@242 ; rohe Oktal-Bytes
```

Der Wert wird auf die Länge der Mantisse gerundet. Zur Kontrolle zeigt das Listing den zurückgerechneten Wert an.

### 10.9 `.STORE` – Binärdateien schreiben

```
        .STORE start, länge, "dateiname"
```

Schreibt `länge` Bytes des Speicherabbilds ab `start` in die Datei. Bis zu 20 `.STORE`-Direktiven sind erlaubt; jede erzeugt eine Datei. Die Direktive darf überall stehen, üblicherweise am Ende des Quelltexts:

```
        * = $E000
Kernal  ...
        .STORE Kernal, $2000, "kernal.rom"
        .STORE $C000, *-$C000, "part.bin"
```

Speicher, der nicht mit Code gefüllt wurde, enthält `$00` (im MEGA65-ROM-Kompatibilitätsmodus `$FF`).

### 10.10 `.LOAD` – Commodore-Ladeadresse

```
        .LOAD
```

Steht `.LOAD` irgendwo im Quelltext, erhält **jede** mit `.STORE` geschriebene Binärdatei die Startadresse als 2-Byte-Präfix (Low-Byte zuerst) – das Format der Commodore-`PRG`-Dateien:

```
        .LOAD
        * = $0801
        ...
        .STORE $0801, *-$0801, "hello.prg"
```

### 10.11 `.FILL` – Speicher füllen

```
        .FILL anzahl (wert)
        .FILL 16 ($EA)          ; 16 × NOP
        .FILL $A000-* (0)       ; bis $9FFF auffüllen
```

Die Anzahl muss zwischen 0 und 32767 liegen; der Wert in Klammern wird als Byte abgelegt.

### 10.12 `.BITS`, `.LITS` – Bitmuster

Acht Zeichen `*` (1) und `.` (0), Leerzeichen erlaubt:

```
        .BITS ..****..          ; 3C   erstes Zeichen = Bit 7
        .BITS .*....*.          ; 42
        .LITS ***.....          ; 07   erstes Zeichen = Bit 0
```

Praktisch für Zeichensätze und Sprites.

### 10.13 `.BSS` und `& =`

Siehe 6.5. `.BSS n` reserviert 1–32767 Bytes und erhöht den BSS-Zähler; steht ein Label davor, erhält es den alten Zählerwert.

### 10.14 `.BASE`

Siehe 9.2. Wert 0–255.

### 10.15 `.INCLUDE`

```
        .INCLUDE "macros.inc"
        !SRC "macros.inc"       ; alternative Schreibweise (ACME)
```

Die Datei wird an dieser Stelle eingefügt. Includes lassen sich bis zu 99 Ebenen tief schachteln. Der Dateiname bezieht sich auf das aktuelle Arbeitsverzeichnis.

### 10.16 `.CASE`

```
        .CASE -         ; Symbole ohne Unterscheidung der Schreibweise (wie Option -i)
        .CASE +         ; Symbole mit Unterscheidung (Voreinstellung)
```

### 10.17 `.SIZE`

Schreibt die Größe des aktuellen Moduls (Anzahl der Bytes seit `MODULE`) ins Listing; siehe Kapitel 13.

### 10.18 `.END`

`.END` beendet die Assemblierung. Alle folgenden Zeilen werden ignoriert – auch die der Dateien, die die aktuelle Datei mit `.INCLUDE` einbinden. Das ist praktisch, um Notizen oder nicht benutzten Code am Ende eines Quelltexts aufzubewahren.

### 10.19 Kompatibilitätsdirektiven

`.SKI`, `.PAG`, `.NAM`, `.SUBTTL` (Listing-Steuerung anderer Assembler) werden angenommen und ignoriert. Auch das Präfix `!ADDR` (ACME) wird ignoriert.

---

## 11. Makros

### 11.1 Definition

```
MACRO name(param1, param2, ...)
   anweisungen
ENDMAC
```

* Ein Makro hat 0 bis 10 Parameter. Die Klammern sind auch ohne Parameter nötig: `MACRO SaveRegs()`.
* Im Rumpf wird jedes Vorkommen eines Parameternamens durch den Text des Arguments ersetzt.
* Ein Makro muss vor seiner Verwendung definiert sein. Es sind bis zu 64 Makros möglich; der Rumpf darf beliebig lang sein.

### 11.2 Aufruf

Das Makro wird mit seinem Namen und den Argumenten in Klammern aufgerufen. Vor dem Aufruf darf ein Label stehen.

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

Das Listing zeigt den Aufruf, gefolgt von den expandierten Zeilen.

### 11.3 Regeln für Argumente

* Ein Argument ist beliebiger Text bis zum nächsten Komma oder zur schließenden Klammer. Kommas und Klammern innerhalb von Klammern `( )` `[ ]` oder in Anführungszeichen zählen nicht. Leerzeichen um ein Argument werden entfernt.

  ```
  MACRO Poke(Adr,Val)
     LDA Val
     STA Adr
  ENDMAC

          Poke($D020,#0)          ; LDA #0        / STA $D020
          Poke(Ptr,#<[Tab+1])     ; LDA #<[Tab+1] / STA Ptr
          Poke(Vector,#',')       ; LDA #','      / STA Vector
  ```

* Eine Adressierungsart mit einem Komma außerhalb von Klammern, wie `(Ptr),Y`, lässt sich nicht als ein Argument übergeben. Man schreibt den Index dann in den Rumpf, z. B. `LDA Ptr,Y` mit dem Argument `(Ptr)`.
* Ein Parameter wird nur als ganzes Wort ersetzt: Beim Parameter `A` bleibt die Rumpfzeile `STA Abc` unverändert.
* Die Anzahl der Argumente im Aufruf muss mit der Definition übereinstimmen.

---

## 12. Bedingte Assemblierung

### 12.1 Syntax

```
#if ausdruck            ; wahr, wenn der Wert definiert und nicht 0 ist
#ifdef symbol           ; wahr, wenn das Symbol definiert ist
#else
#endif
#error meldung          ; Assemblierung mit einer Meldung abbrechen
```

Das `#` muss das erste Nicht-Leerzeichen der Zeile sein. Bedingungen lassen sich bis zu 10 Ebenen tief schachteln.

Undefinierte Symbole gelten in `#if` als falsch (sie erscheinen im Bericht auf dem Bildschirm als `Undefined`). `#ifdef` prüft nur, ob ein Symbol definiert ist.

### 12.2 Beispiele

```
#if C64
        STA $D000
#else
        STA $9000
#endif
```

```
#if C64 | PLUS4          ; wahr, wenn C64 oder PLUS4 nicht null ist
        LDA #MASK
#if C64
        STA ICR_REG
#else
        STA PLUS4_ICR_REG
#endif                   ; Ende des inneren #if
#endif                   ; Ende des äußeren #if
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

`#error` wird nur ausgeführt, wenn es nicht in einem übersprungenen Abschnitt steht.

Häufig werden die Bedingungen von der Kommandozeile aus gesteuert:

```sh
bsa -DC64=1 os       # C64-Version
bsa -DC64=0 os       # VC-20-Version
```

Im Listing sind Bedingungen mit `TRUE` oder `FALSE` markiert, übersprungene Zeilen mit `SKIP`. Ein fehlendes `#endif` wird nach den ersten Durchläufen, vor dem letzten Durchlauf, gemeldet.

---

## 13. Module und lokale Labels

Ein Modul fasst einen Codeabschnitt zusammen und gibt ihm einen eigenen Namensraum für lokale Labels:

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
_loop   STA $0400,X     ; kein Konflikt mit _loop aus PrintString
        INX
        BNE _loop
        RTS
ENDMOD
```

* `MODULE name` definiert das Label `name` an der aktuellen Adresse und öffnet den Namensraum.
* Innerhalb des Moduls sind Namen, die mit `_` beginnen, lokal: Aus `_loop` wird intern `PrintString_loop`; unter diesem Namen erscheint es auch in der Querverweisliste.
* `ENDMOD` schließt das Modul und schreibt seine Größe ins Listing:
  `ENDMOD [PrintString] Size = 13 [$d]`.
* `.SIZE` innerhalb des Moduls schreibt die Größe an dieser Stelle.
* Außerhalb von Modulen sind `_`-Namen nicht lokal. (Vor dem ersten `MODULE` erhalten sie das Präfix `Main`, z. B. wird `_init` zu `Main_init`.)

---

## 14. Ausgabedateien

### 14.1 Listing

Beispiel (mit Option `-n`):

```
    4 c000 a9 0d    Start:  LDA #CR
    5 c002 85 fb            STA Ptr
    6 c004 b1 fb            LDA (Ptr),Y
    7 c006 d0 f8            BNE Start
    8 c008 48 65 6c Message .BYTE "Hello\r",0
    9 000d          CR      = 13
```

Spalten: Zeilennummer (Option `-n`), Adresse, bis zu drei Code-Bytes, Quelltextzeile. Bei längeren Datenzeilen erscheinen nur die ersten Bytes; bei Befehlen und Daten mit 4 oder 5 Bytes stehen die übrigen Bytes in der Einrückung des Quelltexts. Zeilen mit `.ORG` oder `* =` zeigen die neue Adresse. Bei Konstanten und Labels wird der Wert angezeigt. In Include-Dateien beginnt die Zeilenzählung neu; das Ende einer Include-Datei wird durch eine Kommentarzeile markiert.

### 14.2 Symboltabellen

Am Ende des Listings schreibt BSA drei Tabellen:

1. alle Symbole, sortiert nach Wert,
2. Symbole mit Werten `$0000–$00FF` (Zeropage), sortiert nach Anzahl der Verweise,
3. Symbole mit Werten `$0000–$4000`, sortiert nach Anzahl der Verweise.

Jeder Eintrag enthält Name, Wert und die Zeilennummern aller Verweise. Die angehängten Buchstaben bedeuten:

| Zeichen | Bedeutung                                       |
|---------|-------------------------------------------------|
| `D`     | Definition des Symbols                          |
| `x`     | Verwendung in `(zp,X)`-Adressierung             |
| `y`     | Verwendung in `(zp),Y`-Adressierung             |

Zwei Zeropage-Symbole an aufeinanderfolgenden Adressen, von denen das erste mit `(zp),Y` verwendet wird, erscheinen als Zeigerpaar, z. B. `PtrLo/PtrHi`.

Die Tabellen zeigen auf einen Blick, welche Zeropage-Zellen am häufigsten benutzt werden – nützlich beim Optimieren.

### 14.3 Binärdateien

Siehe `.STORE` (10.9) und `.LOAD` (10.10).

### 14.4 Ein Listing assemblieren (`-x`)

BSA kann seine eigenen Listings wieder assemblieren. So kann man ein Listing bearbeiten und direkt assemblieren:

```sh
cp prog.lst prog2.asm
bsa -x prog2
```

* Mit der Option `-x` werden Listings mit und ohne Zeilennummern angenommen. Die Spalten vor dem Quelltext (Zeilennummer, Adresse, Code-Bytes, `TRUE`/`FALSE`/`SKIP`) werden entfernt, auch im neuen Listing.
* Ohne `-x` werden Listings mit Zeilennummern (Option `-n`) automatisch erkannt.
* Die Assemblierung endet an der Symboltabelle des Listings.
* Listings mit Makroaufrufen oder `.INCLUDE` sollte man nicht erneut assemblieren: Das Listing enthält die expandierten Makrozeilen und die eingefügten Zeilen bereits, sie würden doppelt assembliert.

---

## 15. MEGA65-ROM-Kompatibilitätsmodus

Hat die Quelldatei die Endung `.src`, schaltet BSA in einen Modus für die originalen Commodore-C65/MEGA65-ROM-Quellen, die für den VAX-BSO-Assembler geschrieben wurden:

* CPU `45GS02`
* Sprungoptimierung ein (`-b`)
* Symbole ohne Unterscheidung der Schreibweise (`-i`)
* unbenutzter Speicher wird mit `$FF` statt `$00` gefüllt
* Oktalkonstanten mit `@` (z. B. `@177`)
* lokale Labels der Form `10$`, `20$`, die zwischen zwei normalen Labels gelten
* `.REAL` nimmt Oktal-Bytes an

Der Bericht auf dem Bildschirm zeigt `!!! MEGA65 ROM compatibility mode !!!`.

---

## 16. Fehlerbehandlung

Fehler werden auf dem Bildschirm und im Listing ausgegeben, mit Dateiname, Zeilennummer, der Quelltextzeile und einer Markierung `^` unter der Fehlerstelle:

```
        BNE Far
        ^

*** Error in file test.asm line 2:
Branch too long (200)
```

Die meisten Fehler brechen die Assemblierung sofort ab. Einige Fehler (z. B. „Not a byte value“) werden nur gezählt; die Assemblierung läuft dann weiter und endet nach 10 Fehlern. In beiden Fällen endet BSA mit dem Rückgabewert 1, sodass `make` und Skripte den Fehler erkennen; nach einer fehlerfreien Assemblierung ist der Rückgabewert 0.

Häufige Meldungen:

| Meldung                                   | Ursache                                          |
|-------------------------------------------|--------------------------------------------------|
| `NAME = UNDEFINED`                        | Symbol benutzt, aber nie definiert               |
| `Unknown mnemonic or directive [x] for CPU y` | Tippfehler oder Befehl auf dieser CPU nicht vorhanden |
| `Instruction [x] not available for CPU y` | Befehl ohne Operand einer anderen CPU, z. B. `PHX` auf dem 6502 |
| `Branch too long (n)`                     | Ziel außer Reichweite; `-b` oder lange Verzweigung verwenden |
| `Branch to undefined label`               | Sprungziel nicht definiert                       |
| `Immediate value out of range (n)`        | `#`-Wert nicht in −128…255                       |
| `Illegal instruction or operand for CPU x`| Adressierungsart auf dieser CPU nicht vorhanden  |
| `Multiple label definition [x]`           | Label zweimal mit verschiedenen Werten definiert |
| `Multiple assignments for label [x]`      | Konstante zweimal mit verschiedenen Werten zugewiesen |
| `Phase error label [x]`                   | Labelwert unterscheidet sich zwischen Durchläufen |
| `Wrong decimal constant or leading $ for hex missing` | z. B. `LDA 1F` statt `LDA $1F`      |
| `Undefined program counter (PC)`          | Code vor dem ersten `.ORG` / `* =`               |
| `Wrong # of arguments in [m]`             | Makroaufruf mit falscher Argumentzahl            |
| `Syntax error in macro arguments, missing ')'` | Makroaufruf ohne schließende Klammer        |
| `More than 10 #IF or #IFDEF conditions nested` | zu tiefe Schachtelung                       |
| `endif without if`                        | überzähliges `#endif`                            |
| `Program counter exceeds 64 KB`           | Code jenseits von `$FFFF`                        |

---

## 17. Grenzen

| Größe                        | Grenze       |
|------------------------------|--------------|
| Zeilenlänge                  | 255 Zeichen  |
| Symbole                      | 8000         |
| Makros                       | 64           |
| Makroparameter               | 10           |
| Schachtelung von `#if`       | 10           |
| Schachtelung von Includes    | 99           |
| `.STORE`-Dateien             | 20           |
| Dateiname in `.STORE`        | 79 Zeichen   |
| Anzahl bei `.FILL`, `.BSS`   | 32767        |
| Adressraum                   | 64 KB        |

---

## 18. Änderungen und Einschränkungen

### 18.1 Änderungen in der Version 15-Dec-2026

* Unbekannte Mnemonics und Befehle, die die gewählte CPU nicht hat, werden als Fehler gemeldet. Bisher wurden sie stillschweigend als Label behandelt und der Rest der Zeile ignoriert. Auch ein eingerückter Befehl einer anderen CPU ohne Operand (z. B. `PHX` in 6502-Code) wird gemeldet.
* `(zp)`-Adressierung (`LDA ($12)`) erzeugt den 65C02-Code `B2 12` (auf dem 45GS02 ist das `LDA ($12),Z`). Bisher entstand die 32-Bit-Form `EA B2 12`. Auf dem 6502 ist sie ein Fehler.
* `(zp),Z`, `[zp],Z`, `JSR (abs)`, `STX abs,Y`, `ASR` und `BSR` werden nur noch beim 45GS02 angenommen.
* `TSB`/`TRB` gibt es für 65SC02, 65C02 und 65816, `RMBn`/`SMBn`/`BBRn`/`BBSn` für den 65C02.
* 65816: `JSR abs` wird als `$20` assembliert (bisher `$FC`).
* Q-Register: `INQ`, `DEQ` (auch `INQ Q`, `DEQ Q`) und `ASRQ zp` sind möglich; `BITQ` erhält sein Präfix `$42 $42`.
* `.END` beendet die Assemblierung.
* Mehrere gepackte Codes `<"…"`, `>"…"`, `#"…"` in einer `.BYTE`-Zeile.
* Verdoppelter Begrenzer `""` in Zeichenketten mit Anführungszeichen.
* Makroargumente dürfen beliebiger Text sein (`$D020`, `#0`, `(Ptr)` …); Parameter werden nur als ganze Wörter ersetzt.
* `#ifdef` mit einem undefinierten Symbol bricht nicht mehr ab; undefinierte Symbole gelten in `#if` als falsch; 10 Schachtelungsebenen.
* Absolute Pfade für die Quelldatei werden angenommen.
* `-x` nimmt Listings mit und ohne Zeilennummern an.
* Das Listing zeigt bei `.ORG`/`* =` die neue Adresse und führt `.LOAD`, `.BASE`, `.SKI`, `.PAG`, `.NAM` und `.SUBTTL` auf.
* Rückgabewert 1 nach Fehlern.

### 18.2 Einschränkungen

* Ein Wort allein in Spalte 1 ist immer ein Label, auch wenn es ein Mnemonic einer anderen CPU ist. Auch ein Tippfehler in einem Befehl ohne Operand (z. B. `RTSS`) wird als Label gelesen. Ein Blick in die Symboltabelle auf unerwartete Namen hilft.
* Die Unterstützung des 65816 beschränkt sich auf die 8-Bit-Teilmenge (siehe 7.5).
* Listings mit Makroaufrufen oder Include-Dateien lassen sich mit `-x` nicht erneut assemblieren (siehe 14.4).

---

## 19. Syntaxhervorhebung in Vim

Die Datei `asm.vim` enthält eine Syntaxdefinition für Vim, die die 45GS02-Mnemonics kennt. Installation:

```sh
mkdir -p ~/.vim/syntax
cp asm.vim ~/.vim/syntax/asm.vim
```

Vim verwendet sie dann für Dateien vom Typ `asm`. Für `.src`-Dateien ergänzt man in `~/.vimrc`:

```vim
au BufRead,BufNewFile *.src set filetype=asm
```

---

## 20. Kurzreferenz

```
; ---------- Kommandozeile ----------
; bsa [-b] [-d] [-DNAME=wert] [-i] [-n] [-p] [-x] quelle[.asm|.src]

; ---------- CPU und Adressen ----------
        .CPU 45GS02             ; 6502 65SC02 65C02 45GS02 65816
        * = $2001               ; oder .ORG $2001
        & = $0340               ; BSS-Zähler
        .BASE $00               ; Basepage (45GS02)

; ---------- Symbole ----------
CR      = 13                    ; Konstante
Var     .BSS 2                  ; nicht initialisierte Variable
Label:  RTS                     ; Label (Doppelpunkt optional)

; ---------- Daten ----------
        .BYTE 1,$FF,%1010,'A',"text",0
        .BYTE "END"^            ; Bit 7 des letzten Zeichens gesetzt
        .PET  "Hello"           ; PETSCII
        .DISP "Hello"           ; Bildschirmcode
        .BHEX 20,FF,A0
        .WORD Label,$1234       ; Little Endian
        .BIGW $1234             ; Big Endian
        .HEX4 $1234             ; "1234"
        .DEC4 99                ; "  99"
        .QUAD 100000            ; 32 Bit
        .REAL 3.14159           ; CBM-Gleitkomma, 5 Bytes
        .REAL4 3.14159          ; CBM-Gleitkomma, 4 Bytes
        .BITS ..****..          ; Bitmuster
        .FILL 10 ($EA)

; ---------- Operatoren ----------
;  <lo  >hi  ^16Bit  ?Länge  *PC  !nicht  ~kompl
;  * / + - << >> < <= > >= == != & ^ | && ||  ( ) [ ]

; ---------- Dateien ----------
        .INCLUDE "defs.inc"
        .LOAD                   ; PRG-Ladeadresse
        .STORE $2001,*-$2001,"prog.prg"

; ---------- Makros ----------
MACRO Name(p1,p2)
        LDA #p1
        STA p2
ENDMAC
        Name(Value,Target)

; ---------- Bedingungen ----------
#if AUSDRUCK / #ifdef SYM / #else / #endif / #error text

; ---------- Module ----------
MODULE Sub
_loop   DEX
        BNE _loop
        RTS
ENDMOD
```
