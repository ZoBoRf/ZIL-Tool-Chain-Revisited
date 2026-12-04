# ZILCH on all three Muddles: Zork II with Muddle 55, 56 and 54, by hand

Infocom's original ZIL tool chain, run by hand at an ITS terminal, once
with each Muddle on the native ITS in `~/itsnew`:

```
 Zork II *.ZIL ──ZILCH──▶ *.ZAP ──ZAP──▶ story file ──ZIP──▶ play
 (zork2-mac-r22)  zilch.mud.188   zap.mud.171             zip.mud.96
```

Each Muddle has its own tape in `~/itsnew/tapes/` with everything it
needs: the unchanged original sources and three small driver files that
make up for what that Muddle lacks. You load a tape with DUMP and then
type the commands below. Every command is shown with its real output.

The background (what was adapted and why) is in
[TOOLCHAIN-Docker.md](TOOLCHAIN-Docker.md). There the chain runs
automatically in Docker; here you do it yourself.

## Contents

- [Results](#results)
- [Before you start](#before-you-start)
  - [The tapes](#the-tapes)
- [1. Muddle 55: compiled ZILCH, ZAP, ZIP](#1-muddle-55-compiled-zilch-zap-zip)
  - [1.1 Mount the tape (console)](#11-mount-the-tape-console)
  - [1.2 Load the tape with DUMP (ITS terminal)](#12-load-the-tape-with-dump-its-terminal)
  - [1.3 Log out and in again](#13-log-out-and-in-again)
  - [1.4 Compile ZILCH with `:pcomp`](#14-compile-zilch-with-pcomp)
  - [1.5 Run ZILCH](#15-run-zilch)
  - [1.6 Run ZAP](#16-run-zap)
  - [1.7 Play with ZIP](#17-play-with-zip)
  - [1.8 RESTORE in a new session](#18-restore-in-a-new-session)
- [2. Muddle 56: interpreted ZILCH, ZAP, ZIP](#2-muddle-56-interpreted-zilch-zap-zip)
  - [2.1 Mount the tape (console)](#21-mount-the-tape-console)
  - [2.2 Load the tape with DUMP, with `rewind` first](#22-load-the-tape-with-dump-with-rewind-first)
  - [2.3 Run ZILCH (interpreted)](#23-run-zilch-interpreted)
  - [2.4 Run ZAP](#24-run-zap)
  - [2.5 Play with ZIP](#25-play-with-zip)
  - [2.6 RESTORE in a new session](#26-restore-in-a-new-session)
- [3. Muddle 54: interpreted ZILCH, ZAP, ZIP](#3-muddle-54-interpreted-zilch-zap-zip)
  - [3.1 Mount the tape (console)](#31-mount-the-tape-console)
  - [3.2 Load the tape with DUMP, with `rewind` first](#32-load-the-tape-with-dump-with-rewind-first)
  - [3.3 Run ZILCH (interpreted)](#33-run-zilch-interpreted)
  - [3.4 Run ZAP](#34-run-zap)
  - [3.5 Play with ZIP](#35-play-with-zip)
  - [3.6 RESTORE in a new session](#36-restore-in-a-new-session)
- [4. Comparison of the results](#4-comparison-of-the-results)
- [5. If something goes wrong](#5-if-something-goes-wrong)
- [6. Files](#6-files)

## Results

| | Muddle 55 (`:mud55`) | Muddle 56 (`:mdl`) | Muddle 54 (`:mudsav;mud54`) |
|---|---|---|---|
| ZILCH | **compiled** with `:pcomp` (7½ min), then 14 s | interpreted, 413 s | interpreted, 388 s |
| ZAP (2 passes, 94348 bytes) | about 6 min | about 10 min | about 8 min |
| ZIP: play, SAVE/RESTORE (also in a new session), `$verify` | works | works | works |
| ZILCH output | | ZORK2D in Infocom's 1981 order (13 lines differ) | identical to 55 |
| Story file | | differs from 55 (because of ZORK2D) | byte-identical to 55 |

All three use the **real** GC-DUMP and GC-READ: the ITS in `~/itsnew` is
built from the branch `muddle-gcdump-mpva`, which fixes them in all three
Muddles ([PR-muddle-gcdump.md](PR-muddle-gcdump.md)).

What the tool chain needs, and which Muddle has it (tested with
`<GASSIGNED? ...>` and a GC-DUMP/GC-READ round trip):

| Needed by ZILCH / ZAP / ZIP | 55 | 56 | 54 | Driver supplies it with |
|---|---|---|---|---|
| Package system (`PACKAGE`, `USE`, `ENTRY`) | yes | no | no | ZILCH: simple stubs; ZAP/ZIP: RRS's `ITSPKG URS234` |
| `SORT` (needs the SORTX library) | yes | no | no | `SORT MUD` (SORTEX) |
| `NULL` type | yes | no | no | `<NEWTYPE NULL LIST>` |
| `OFFSET`, `LSH`, `FILE-EXISTS?` | yes | yes | no | small definitions in the drivers |
| Reads `.5` as the number 0.5 | yes | **no** | yes | 56 only: binds the atom `5` to 0.5 around `<ZAP ...>` |
| `:pcomp` (compiler) | yes | no | no | ZILCH runs interpreted |
| Muddle's own source in PDP-10/its | **no**, binary only | yes, `src/mudsys` | yes, `src/muds54` | – |

Muddle 54 and 56 are assembled from source during the ITS build, with
the GC-DUMP fix in the source (`interr.349`, `interr.420`). Muddle 55
exists only as original binaries in `bin/mudsav` (`TS MUD55` of 3/24/1981
and its GC overlay `AGC MUD55`); the build applies the same fix to it as
a DDT patch. The compiler `:pcomp` is binary only too
(`bin/mudsav/pcomp.55save`), and the SORTX library only compiled
(`bin/mbprog/sortx.nbin`; 55 loads a SORTX for SORT, its log shows `/SORTX`). For 56 and 54,
`SORT MUD` is SORTEX, a source version from the later MIM library
(`mimlib/sortx.mud` of PDP-10/muddle, via ZILCH-How-to).

That is why Muddle 55 comes first, then 56, then 54.

The transcripts were recorded on 2026-12-03 on a copy of the same ITS
(the untouched disk of the same build, in a container). Your directory
listings will show other dates, and your own system messages may appear.

## Before you start

- **Your native ITS can keep running** as it is. Nothing here needs a
  restart. Start it with `cd ~/itsnew && ./start` if it isn't running.
- You need two windows:
  - the **console**, the terminal where `./start` runs. You only use it to
    mount a tape: **Ctrl-\\** (German keyboard: Ctrl-AltGr-\\) stops the emulator and shows `KLH10>`, and
    `continue` lets ITS run on (see [TAPES.md](TAPES.md));
  - the **ITS terminal**: `TERM=vt100 telnet 192.168.1.100` (80x25), where you type everything else.
- Notation:
  - `$` in Muddle means: press **ESC**. Muddle only evaluates a form after
    ESC, and echoes it as `$`. Don't press Return after it.
  - In DDT (the `*` prompt) commands end with Return.
  - `^Z` means Ctrl-Z.
- Type Muddle forms at a normal pace. ITS can lose input that arrives very
  fast (pasting more than about 70 characters at once).
- The three ITS directories `Z55;`, `Z56;` and `Z54;` are new; loading the
  tapes creates them (about 1.5 MB in all).

### The tapes

| Tape | ITS directory | Muddle | Contents |
|---|---|---|---|
| `~/itsnew/tapes/zil55.tape` | `Z55;` | 55 | 22 files |
| `~/itsnew/tapes/zil56.tape` | `Z56;` | 56 | 24 files |
| `~/itsnew/tapes/zil54.tape` | `Z54;` | 54 | 24 files |

All three contain the same original sources:

- Zork II r22: `ZORK2 ZIL` and the other `* ZIL` files (11 files);
- ZILCH 4.5 (`ZILCH MUD` = zilch.mud.188) and `ZSTR MUD`;
- ZAP (`ZAP MUD` = zap.mud.171), `ZOPS MUD`, and Infocom's hand-written
  `CRUFTY 1` (crufty.xzap, which ZAP inserts);
- ZIP (`ZIP MUD` = zip.mud.96), `GETSTR MUD` and its copy `GETSTR 1`.

Each tape also has three drivers, one per step. Every change for ITS or
for that Muddle is in a driver, never in the sources; each change is
commented there:

| Driver | Does |
|---|---|
| `RZILCH MUD` | Loads ZILCH, sets the release number (42) and adds the VERIFY opcode, then `<ZILCH "ZORK2">`. 55: loads the compiled `ZILCH NBIN`. 56/54: adds package stubs, SORTEX and NULL, then loads `ZILCH MUD`. |
| `RZAP MUD` | Renames ZILCH's output to the TOPS-20-style names ZAP opens (`ZORK2D ZAP` → `ZORK2D 1`, `MAIN ZAP` → `MAIN.Z 1`, …), stubs the TOPS-20 package ZAC, adds VERIFY, then `<ZAP "Z2">`. 56/54: ITSPKG, SORTEX, OFFSET; 56: the `.5` fix. |
| `RZIP MUD` | Renames ZAP's output to the names ZIP opens (`Z2.ZIP 1` → `Z2 ZIP`, `Z2.ZSY 1` → `Z2 ZSYM`), adds handlers for VERIFY and for SAVE/RESTORE, makes Return end an input line, then `<ZIP "Z2">`. 56/54: ITSPKG, OFFSET, LSH. |

The source folders are `~/itsnew/tapes/src/z55`, `z56` and `z54`. If you
change a file there, make the tape again, for example:

```sh
cd ~/itsnew/tapes/src && ~/itsnew/tools/itstar/itstar -cf ../zil56.tape z56
```

---

## 1. Muddle 55: compiled ZILCH, ZAP, ZIP

Muddle 55 has everything the tool chain needs, and it is the only one
with the Muddle compiler `:pcomp`. ZILCH is therefore compiled first and
then runs about 30 times faster than interpreted.

### 1.1 Mount the tape (console)

In the `./start` window press **Ctrl-\\**, then:

```
KLH10> devmount mta0 /home/USER/itsnew/tapes/zil55.tape
Mount succeeded.
KLH10> continue
```

No `create` here: the tape exists, and DUMP reads it.

### 1.2 Load the tape with DUMP (ITS terminal)

Log in with the name of the new directory, then let DUMP load the tape.
`load crdir` creates the directory. The answers you type are `load crdir`,
`Z55;* *`, an empty line (Return), and `quit`:

```
:login z55
DB: Z55; Z55 MAIL - NON-EXISTENT DIRECTORY
:dump
DUMP  .449   

_load crdir
FILE=Z55;* *
FILE=

TAPE NO      1 CREATION DATE  261203
 E-O-T 
_quit

:KILL 
*:listf z55;
DB   Z55   
FREE BLOCKS #0=5394 
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 07:17:49
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:18:02
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
```

The message `NON-EXISTENT DIRECTORY` at login is expected: `Z55;` doesn't
exist yet.

### 1.3 Log out and in again

```
:logout
:login z55
```

**Don't skip this.** At the first login `Z55;` didn't exist, so it is not
your working directory yet. `:pcomp` would then answer
`#FALSE ("INPUT FILE NOT FOUND")`.

### 1.4 Compile ZILCH with `:pcomp`

The compiler runs "disowned" in the background and gives you the DDT
prompt back right away. When it has finished (about 7½ minutes), DDT
says `Job PCOMP wants the TTY`. Then take the job back, let it end, and
kill it; only then is its log `ZILCH RECORD` closed:

```
:login z55

To see system messages, do ":MSGS<CR>"
:pcomp
You have about 8 cpu minutes to do your thing.
MUDDLE COMPILER NOW READY.
T
<FILE-COMPILE "ZILCH MUD">$
Input from DSK:Z55;ZILCH MUD
Output to DSK:Z55;ZILCH NBIN
Bounds checking on.
Default declaration is UNSPECIAL.
Output in fast mode.
Temporary output going to:  _ZILCH >
Running disowned, with record on DSK:Z55;ZILCH RECORD
Toodle-oo.
:PROCED
*
Job PCOMP wants the TTY
:job pcomp
DTTY; 716064>>.CALL 716712 (IOT)   
*:continue
"So you re-owned me, eh?  I'm done anyway."
716157)   XCT 35(2)   :kill
*:listf

DB   Z55   
FREE BLOCKS #0=5367 
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 07:17:49
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:18:02
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZILCH  NBIN   25 ! 12/3/2026 12:30:28
  0   ZILCH  RECORD 2 ! 12/3/2026 12:23:13
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
*:logout
```

What you type: `:pcomp`, then `<FILE-COMPILE "ZILCH MUD">$`, wait for
`Job PCOMP wants the TTY`, then `:job pcomp`, `:continue`, `^Z`, `:kill`.
The result is `ZILCH NBIN`. You can log out while it compiles; at the
next login answer "Attach Your Detached Tree" with Space.

### 1.5 Run ZILCH

```
:login z55

To see system messages, do ":MSGS<CR>"
:mud55
MUDDLE 55 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZILCH MUD">$
/ZSTR 
ZIL Debugging Compiler 4.5
--------------------------
Input file: ZORK2.ZILLoader/ ZORK II: The Wizard of Frobozz

Input file: DUNGEON.ZIL/SORTX 
Input file: SYNTAX.ZIL
Input file: MACROS.ZIL
Compiling routine: ZPROB
Global reference: LUCKY
Code length: 1 bytes.
Compilation time: 0.35480111E-2 seconds.
Compiling routine: PICK-ONE
Code length: 1 bytes.
Compilation time: 0.0000000 seconds.
... (about 2350 more lines: one block per routine, then the
     symbol tables; the full log is ../logs/zilch-on-all/z55-3.log)
Total code length: 414 bytes.
ZILCH finished in 13.649532 seconds."DONE"
<QUIT>$

:KILL 
*:listf

DB   Z55   
FREE BLOCKS #0=5279 
  0   ACTION ZAP    21 ! 12/3/2026 12:31:33
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZAP    1 ! 12/3/2026 12:31:24
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS ZAP    1 ! 12/3/2026 12:31:28
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO ZAP    1 ! 12/3/2026 12:31:21
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   MACROS ZAP    1 ! 12/3/2026 12:31:24
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZAP    1 ! 12/3/2026 12:31:24
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   PARSER ZAP    5 ! 12/3/2026 12:31:25
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 07:17:49
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:18:02
  0   SYNTAX ZAP    1 ! 12/3/2026 12:31:23
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZAP    9 ! 12/3/2026 12:31:28
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZILCH  NBIN   25 ! 12/3/2026 12:30:28
  0   ZILCH  RECORD 2 ! 12/3/2026 12:23:13
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZAP    1 ! 12/3/2026 12:31:21
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZORK2D ZAP    38 ! 12/3/2026 12:31:43
  0   ZORK2S ZAP    8 ! 12/3/2026 12:31:47
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
*:logout
```

ZILCH wrote twelve `* ZAP` files. `"DONE"` is FLOAD's answer at the end
of `RZILCH MUD`. `<QUIT>$` leaves Muddle.

### 1.6 Run ZAP

ZAP ends Muddle itself (`:KILL`). Don't type `<QUIT>$` afterwards.

```
:login z55

To see system messages, do ":MSGS<CR>"
:mud55
MUDDLE 55 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZAP MUD">$
/ZOPS /ZAP /ZSTR ZAP pass #1 completed in 129 seconds.
ZAP pass #2 completed in 181 seconds.
94348 bytes used.
72 instructions assembled per second./SORTX 

:KILL 
*:listf

DB   Z55   
FREE BLOCKS #0=5252 
  0   ACTION 1      21 ! 12/3/2026 12:31:33
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CLOCK. 1      1 ! 12/3/2026 12:31:24
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS 1      1 ! 12/3/2026 12:31:28
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO 1      1 ! 12/3/2026 12:31:21
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   MACROS 1      1 ! 12/3/2026 12:31:24
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN.Z 1      1 ! 12/3/2026 12:31:24
  0   PARSER 1      5 ! 12/3/2026 12:31:25
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 07:17:49
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:18:02
  0   SYNTAX 1      1 ! 12/3/2026 12:31:23
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   VERBS. 1      9 ! 12/3/2026 12:31:28
  0   Z2.ZAP 1      1 ! 12/3/2026 12:31:21
  0   Z2.ZIP 1      24 ! 12/3/2026 12:38:28
  0   Z2.ZSY 1      3 ! 12/3/2026 12:38:30
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZILCH  NBIN   25 ! 12/3/2026 12:30:28
  0   ZILCH  RECORD 2 ! 12/3/2026 12:23:13
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZORK2D 1      38 ! 12/3/2026 12:31:43
  0   ZORK2S 1      8 ! 12/3/2026 12:31:47
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
*:logout
```

ZAP wrote the story file `Z2.ZIP 1` with the real GC-DUMP, and the
symbol file `Z2.ZSY 1`. The renamed ZILCH output (`ZORK2D 1`,
`MAIN.Z 1`, …) is in the listing too.

### 1.7 Play with ZIP

ZIP loads the story with the real GC-READ. Type the game commands with
Return as usual. **SAVE and RESTORE** ask for a name, which Muddle's
`READ` reads: type the name, then **ESC**, then **Return**. The game
answers `Ok.` and then `Beg pardon?` for the Return; that does no harm.

```
:login z55

To see system messages, do ":MSGS<CR>"
:mud55
MUDDLE 55 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZIP MUD">$
/ZOPS /ZIP /ZSTR ZORK II: The Wizard of Frobozz
Copyright 1981 by Infocom, Inc.
All rights reserved.
ZORK is a trademark of Infocom, Inc.
Release 42 / Serial number ^@^@^@^@^@^@

Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>look
Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>take all
sword: Taken.lamp: Taken.
>south
Narrow Tunnel
You are standing at the southern end of a narrow tunnel where it opens into a w!
ide cavern. The cavern is dimly illuminated by phosphorescent mosses clinging t!
o its high ceiling. A deep ravine winds through the cavern, with a small stream!
 at the bottom. The walls of the ravine are steep and crumbly. A foot bridge cr!
osses the ravine to the south.

>save

Name: zsave$
Ok.
>Beg pardon?

>south
Foot Bridge
You are standing on a crude but sturdy wooden foot bridge crossing a deep ravin!
e. The path runs north and south from here.

>restore

Name: zsave$
Ok.
>Beg pardon?

>look
Narrow Tunnel
You are standing at the southern end of a narrow tunnel where it opens into a w!
ide cavern. The cavern is dimly illuminated by phosphorescent mosses clinging t!
o its high ceiling. A deep ravine winds through the cavern, with a small stream!
 at the bottom. The walls of the ravine are steep and crumbly. A foot bridge cr!
osses the ravine to the south.

>inventory
You are carrying:  A lamp
  A sword

>$verify
Verifying game...
Game correct.
>score
Your score would be 0 (total of 400 points), in 7 moves.
This score gives you the rank of Beginner.

>quit
Your score would be 0 (total of 400 points), in 8 moves.
This score gives you the rank of Beginner.
Do you wish to leave the game? (Y is affirmative): >y

:KILL 
*:listf
```

SAVE wrote the file `ZSAVE` with GC-DUMP, RESTORE read it with GC-READ:
after the RESTORE you are back in the Narrow Tunnel with lamp and sword.
`$verify` answers `Game correct.`

### 1.8 RESTORE in a new session

A saved game also survives the end of the session: the save file stays on
disk, and a new Muddle reads it back with GC-READ. Session A plays to the
Foot Bridge, saves as `zses2` and quits ZIP (then `:logout`):

```
:login z55

To see system messages, do ":MSGS<CR>"
:mud55
MUDDLE 55 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZIP MUD">$
/ZOPS /ZIP /ZSTR ZORK II: The Wizard of Frobozz
Copyright 1981 by Infocom, Inc.
All rights reserved.
ZORK is a trademark of Infocom, Inc.
Release 42 / Serial number ^@^@^@^@^@^@

Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>take all
sword: Taken.lamp: Taken.
>south
Narrow Tunnel
You are standing at the southern end of a narrow tunnel where it opens into a w!
ide cavern. The cavern is dimly illuminated by phosphorescent mosses clinging t!
o its high ceiling. A deep ravine winds through the cavern, with a small stream!
 at the bottom. The walls of the ravine are steep and crumbly. A foot bridge cr!
osses the ravine to the south.

>south
Foot Bridge
You are standing on a crude but sturdy wooden foot bridge crossing a deep ravin!
e. The path runs north and south from here.

>save

Name: zses2$
Ok.
>Beg pardon?

>quit
Your score would be 0 (total of 400 points), in 4 moves.
This score gives you the rank of Beginner.
Do you wish to leave the game? (Y is affirmative): >y

:KILL
```

Session B is a new telnet connection with a new login and a fresh
`:mud55`. The game starts again in the barrow with empty hands; after
`restore` (name `zses2`) you are on the Foot Bridge with lamp and sword, and
the move count carries on from the saved game:

```
:login z55

To see system messages, do ":MSGS<CR>"
:mud55
MUDDLE 55 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZIP MUD">$
/ZOPS /ZIP /ZSTR ZORK II: The Wizard of Frobozz
Copyright 1981 by Infocom, Inc.
All rights reserved.
ZORK is a trademark of Infocom, Inc.
Release 42 / Serial number ^@^@^@^@^@^@

Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>inventory
You are empty handed.
>restore

Name: zses2$
Ok.
>Beg pardon?

>look
Foot Bridge
You are standing on a crude but sturdy wooden foot bridge crossing a deep ravin!
e. The path runs north and south from here.

>inventory
You are carrying:  A lamp
  A sword

>score
Your score would be 0 (total of 400 points), in 6 moves.
This score gives you the rank of Beginner.

>$verify
Verifying game...
Game correct.
>quit
Your score would be 0 (total of 400 points), in 8 moves.
This score gives you the rank of Beginner.
Do you wish to leave the game? (Y is affirmative): >y

:KILL 
*:listf
DB   Z55   
FREE BLOCKS #0=4869
...
  0   ZSAVE. 1      5 ! 12/3/2026 12:45:19
  0   ZSAVE. 2      5 ! 12/3/2026 12:46:19
  0   ZSES2. 1      5 ! 12/3/2026 21:32:03
```

The save file is `ZSES2. 1` (5 blocks), next to the `ZSAVE.` files from
1.7. A name that has no save file stops ZIP with `OPEN-FAILED`, a save
from another game with `WRONG-VERSION-OR-GAME` (`zip.mud`, `OP-RESTORE`).

---

## 2. Muddle 56: interpreted ZILCH, ZAP, ZIP

Muddle 56 is the newest of the three, but for this tool chain it lacks
the package system, SORT and NULL. It has OFFSET, LSH and FILE-EXISTS?.
It also reads the number `.5` in ZAP as a variable; `RZAP MUD` makes up
for that (section 2.4). There is no `:pcomp` for 56, so ZILCH runs
interpreted.

### 2.1 Mount the tape (console)

In the `./start` window press **Ctrl-\\**, then:

```
KLH10> devunmount mta0
No tape mounted.
KLH10> devmount mta0 /home/USER/itsnew/tapes/zil56.tape
Mount succeeded.
KLH10> continue
```

`No tape mounted.` is fine: DUMP unloaded the previous tape itself.

### 2.2 Load the tape with DUMP, with `rewind` first

If a tape was already read in this ITS session, DUMP has to rewind
first. Without it, `load` fails with
`MAG TAPE STATUS TM03 error status decode routine needs to be written ?`
(recorded at the first attempt for this tape). So type `rewind` before
`load crdir`:

```
:login z56
DB: Z56; Z56 MAIL - NON-EXISTENT DIRECTORY
:dump
DUMP  .449   

_rewind

_load crdir
FILE=Z56;* *
FILE=

TAPE NO      1 CREATION DATE  261203
 E-O-T 
_quit

:KILL 
*:listf z56;

DB   Z56   
FREE BLOCKS #0=5222 
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   ITSPKG URS234 4 ! 12/3/2026 07:17:49
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 07:17:58
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:17:58
  0   SORT   MUD    1 ! 12/3/2026 07:17:49
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
*:logout
```

### 2.3 Run ZILCH (interpreted)

Log out and in again first (as in 1.3), so that `Z56;` is your working
directory:

```
:logout
:login z56
```

```
:login z56
--Attach Your Detached Tree-- (Space=yes, Rubout=no):Left Detached

To see system messages, do ":MSGS<CR>"
mdl
MUDDLE 56 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZILCH MUD">$

ZIL Debugging Compiler 4.5
--------------------------
Input file: ZORK2.ZILLoader/ ZORK II: The Wizard of Frobozz

Input file: DUNGEON.ZIL
Input file: SYNTAX.ZIL
Input file: MACROS.ZIL
Compiling routine: ZPROB
Global reference: LUCKY
Code length: 1 bytes.
Compilation time: 0.38178825 seconds.
Compiling routine: PICK-ONE
Code length: 1 bytes.
... (about 2350 more lines: one block per routine, then the
     symbol tables; the full log is ../logs/zilch-on-all/z56-2.log)
Total code length: 414 bytes.
ZILCH finished in 412.86853 seconds."DONE"
<QUIT>$

:KILL 
*:listf

DB   Z56   
FREE BLOCKS #0=5134 
  0   ACTION ZAP    21 ! 12/3/2026 12:50:36
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZAP    1 ! 12/3/2026 12:49:23
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS ZAP    1 ! 12/3/2026 12:49:44
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO ZAP    1 ! 12/3/2026 12:48:40
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   ITSPKG URS234 4 ! 12/3/2026 07:17:49
  0   MACROS ZAP    1 ! 12/3/2026 12:49:22
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZAP    1 ! 12/3/2026 12:49:23
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   PARSER ZAP    5 ! 12/3/2026 12:49:26
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 07:17:58
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:17:58
  0   SORT   MUD    1 ! 12/3/2026 07:17:49
  0   SYNTAX ZAP    1 ! 12/3/2026 12:49:20
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZAP    9 ! 12/3/2026 12:49:46
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZAP    1 ! 12/3/2026 12:48:40
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZORK2D ZAP    38 ! 12/3/2026 12:53:09
  0   ZORK2S ZAP    8 ! 12/3/2026 12:55:48
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
*:logout
```

In this recording the login found a job left over from an earlier attempt
("Attach Your Detached Tree"). The `:` of `:mdl` went to that question, so
the line shows `mdl`. You'll normally not see the question; type `:mdl`.

ZILCH writes the same twelve files as with 55. Only `ZORK2D ZAP` differs:
Muddle 56 lists the definitions in the same order as Infocom's 1981
output; 55 and 54 don't.

### 2.4 Run ZAP

```
:login z56

To see system messages, do ":MSGS<CR>"
:mdl
MUDDLE 56 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZAP MUD">$
ZAP pass #1 completed in 125 seconds.
ZAP pass #2 completed in 174 seconds.
94348 bytes used.
75 instructions assembled per second.

:KILL
```

The listing, from a separate login after ZAP had ended:

```
:listf

DB   Z56   
FREE BLOCKS #0=5106 
  0   ACTION 1      21 ! 12/3/2026 12:50:36
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CLOCK. 1      1 ! 12/3/2026 12:49:23
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS 1      1 ! 12/3/2026 12:49:44
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO 1      1 ! 12/3/2026 12:48:40
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   ITSPKG URS234 4 ! 12/3/2026 07:17:49
  0   MACROS 1      1 ! 12/3/2026 12:49:22
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN.Z 1      1 ! 12/3/2026 12:49:23
  0   PARSER 1      5 ! 12/3/2026 12:49:26
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 08:09:21
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:17:58
  0   SORT   MUD    1 ! 12/3/2026 07:17:49
  0   SYNTAX 1      1 ! 12/3/2026 12:49:20
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   VERBS. 1      9 ! 12/3/2026 12:49:46
  0   Z2.ZAP 1      1 ! 12/3/2026 12:48:40
  0   Z2.ZIP 1      24 ! 12/3/2026 13:25:04
  0   Z2.ZSY 1      3 ! 12/3/2026 13:28:54
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZORK2D 1      38 ! 12/3/2026 12:53:09
  0   ZORK2S 1      8 ! 12/3/2026 12:55:48
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
*:logout
```


Without the fix in `RZAP MUD`, Muddle 56 stops after pass 2:

```
94348 bytes used.

*ERROR*
UNBOUND-VARIABLE
\5!-IZAP
LVAL
LISTENING-AT-LEVEL 2 PROCESS 1
```

The cause is ZAP's `<FIX <+ .5 </ ,INS ...>>>` (zap.mud line 1000): Muddle 56
reads `.5` as `<LVAL 5>`, the value of a variable named `5`. Interpreted
Muddle binds variables dynamically, so `RZAP MUD` runs ZAP as
`<PROG ((\5!-IZAP!-ZAP!-PACKAGE 0.5)) <ZAP "Z2">>`.

After the story `Z2.ZIP 1`, ZAP takes about 4 more minutes for the symbol
file `Z2.ZSY 1`: the interpreted SORTEX is much slower than 55's SORT.
Wait for `:KILL`.

### 2.5 Play with ZIP

As in 1.7: name for SAVE and RESTORE, then ESC, then Return.

```
:login z56

To see system messages, do ":MSGS<CR>"
:mdl
MUDDLE 56 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZIP MUD">$

[LSH-TEST #WORD *000000000010* #WORD *000000000001* #WORD *000000000077* #WORD 
*500000000000*] ZORK II: The Wizard of Frobozz
Copyright 1981 by Infocom, Inc.
All rights reserved.
ZORK is a trademark of Infocom, Inc.
Release 42 / Serial number ^@^@^@^@^@^@

Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>look
Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>take all
sword: Taken.lamp: Taken.
>south
Narrow Tunnel
You are standing at the southern end of a narrow tunnel where it opens into a w!
ide cavern. The cavern is dimly illuminated by phosphorescent mosses clinging t!
o its high ceiling. A deep ravine winds through the cavern, with a small stream!
 at the bottom. The walls of the ravine are steep and crumbly. A foot bridge cr!
osses the ravine to the south.

>save

Name: zsave$
Ok.
>Beg pardon?

>south
Foot Bridge
You are standing on a crude but sturdy wooden foot bridge crossing a deep ravin!
e. The path runs north and south from here.

>restore

Name: zsave$
Ok.
>Beg pardon?

>look
Narrow Tunnel
You are standing at the southern end of a narrow tunnel where it opens into a w!
ide cavern. The cavern is dimly illuminated by phosphorescent mosses clinging t!
o its high ceiling. A deep ravine winds through the cavern, with a small stream!
 at the bottom. The walls of the ravine are steep and crumbly. A foot bridge cr!
osses the ravine to the south.

>inventory
You are carrying:  A lamp
  A sword

>$verify
Verifying game...
Game correct.
>score
Your score would be 0 (total of 400 points), in 7 moves.
This score gives you the rank of Beginner.

>quit
Your score would be 0 (total of 400 points), in 8 moves.
This score gives you the rank of Beginner.
Do you wish to leave the game? (Y is affirmative): >y

:KILL 
*:listf
```

The `[LSH-TEST ...]` line comes from `RZIP MUD`: a check of the LSH
replacement it would define for Muddle 54. Muddle 56 has its own LSH.

### 2.6 RESTORE in a new session

As in 1.8: session A saves at the Foot Bridge as `zses2` and quits ZIP
(then `:logout`):

```
:login z56

To see system messages, do ":MSGS<CR>"
:mdl
MUDDLE 56 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZIP MUD">$

[LSH-TEST #WORD *000000000010* #WORD *000000000001* #WORD *000000000077* #WORD 
*500000000000*] ZORK II: The Wizard of Frobozz
Copyright 1981 by Infocom, Inc.
All rights reserved.
ZORK is a trademark of Infocom, Inc.
Release 42 / Serial number ^@^@^@^@^@^@

Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>take all
sword: Taken.lamp: Taken.
>south
Narrow Tunnel
You are standing at the southern end of a narrow tunnel where it opens into a w!
ide cavern. The cavern is dimly illuminated by phosphorescent mosses clinging t!
o its high ceiling. A deep ravine winds through the cavern, with a small stream!
 at the bottom. The walls of the ravine are steep and crumbly. A foot bridge cr!
osses the ravine to the south.

>south
Foot Bridge
You are standing on a crude but sturdy wooden foot bridge crossing a deep ravin!
e. The path runs north and south from here.

>save

Name: zses2$
Ok.
>Beg pardon?

>quit
Your score would be 0 (total of 400 points), in 4 moves.
This score gives you the rank of Beginner.
Do you wish to leave the game? (Y is affirmative): >y

:KILL
```

Session B: new login, fresh Muddle 56, RESTORE:

```
:login z56

To see system messages, do ":MSGS<CR>"
:mdl
MUDDLE 56 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZIP MUD">$

[LSH-TEST #WORD *000000000010* #WORD *000000000001* #WORD *000000000077* #WORD 
*500000000000*] ZORK II: The Wizard of Frobozz
Copyright 1981 by Infocom, Inc.
All rights reserved.
ZORK is a trademark of Infocom, Inc.
Release 42 / Serial number ^@^@^@^@^@^@

Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>inventory
You are empty handed.
>restore

Name: zses2$
Ok.
>Beg pardon?

>look
Foot Bridge
You are standing on a crude but sturdy wooden foot bridge crossing a deep ravin!
e. The path runs north and south from here.

>inventory
You are carrying:  A lamp
  A sword

>score
Your score would be 0 (total of 400 points), in 6 moves.
This score gives you the rank of Beginner.

>$verify
Verifying game...
Game correct.
>quit
Your score would be 0 (total of 400 points), in 8 moves.
This score gives you the rank of Beginner.
Do you wish to leave the game? (Y is affirmative): >y

:KILL 
*:listf
DB   Z56   
FREE BLOCKS #0=4863
...
  0   ZSAVE. 1      5 ! 12/3/2026 13:30:24
  0   ZSES2. 1      5 ! 12/3/2026 22:12:03
```


---

## 3. Muddle 54: interpreted ZILCH, ZAP, ZIP

Muddle 54 lacks everything in the table above. The drivers supply all of
it. `:mud54` is not a command on this ITS; start it as
`:mudsav;mud54` (DDT runs `MUDSAV;TS MUD54`).

### 3.1 Mount the tape (console)

In the `./start` window press **Ctrl-\\**, then:

```
KLH10> devunmount mta0
No tape mounted.
KLH10> devmount mta0 /home/USER/itsnew/tapes/zil54.tape
Mount succeeded.
KLH10> continue
```

### 3.2 Load the tape with DUMP, with `rewind` first

```
:login z54
DB: Z54; Z54 MAIL - NON-EXISTENT DIRECTORY
:dump
DUMP  .449   

_rewind

_load crdir
FILE=Z54;* *
FILE=

TAPE NO      1 CREATION DATE  261203
 E-O-T 
_quit

:KILL 
*:listf z54;

DB   Z54   
FREE BLOCKS #0=4995 
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   ITSPKG URS234 4 ! 12/3/2026 07:17:49
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 07:17:58
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:17:58
  0   SORT   MUD    1 ! 12/3/2026 07:17:49
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
*:logout
```

### 3.3 Run ZILCH (interpreted)

Log out and in again first:

```
:logout
:login z54
```

```
:login z54

To see system messages, do ":MSGS<CR>"
:mudsav;mud54
MUDDLE 54 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZILCH MUD">$

ZIL Debugging Compiler 4.5
--------------------------
Input file: ZORK2.ZILLoader/ ZORK II: The Wizard of Frobozz

Input file: DUNGEON.ZIL
Input file: SYNTAX.ZIL
Input file: MACROS.ZIL
Compiling routine: ZPROB
Global reference: LUCKY
Code length: 1 bytes.
Compilation time: 0.32190799 seconds.
Compiling routine: PICK-ONE
Code length: 1 bytes.
Compilation time: 0.35007953E-1 seconds.
... (about 2350 more lines: one block per routine, then the
     symbol tables; the full log is ../logs/zilch-on-all/z54-2.log)
Total code length: 414 bytes.
ZILCH finished in 388.13342 seconds."DONE"
<QUIT>$
:KILL
*:listf

DB   Z54   
FREE BLOCKS #0=4907 
  0   ACTION ZAP    21 ! 12/3/2026 13:33:40
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZAP    1 ! 12/3/2026 13:32:32
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS ZAP    1 ! 12/3/2026 13:32:54
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO ZAP    1 ! 12/3/2026 13:31:43
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   ITSPKG URS234 4 ! 12/3/2026 07:17:49
  0   MACROS ZAP    1 ! 12/3/2026 13:32:31
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZAP    1 ! 12/3/2026 13:32:33
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   PARSER ZAP    5 ! 12/3/2026 13:32:36
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 07:17:58
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:17:58
  0   SORT   MUD    1 ! 12/3/2026 07:17:49
  0   SYNTAX ZAP    1 ! 12/3/2026 13:32:30
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZAP    9 ! 12/3/2026 13:32:55
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZAP    1 ! 12/3/2026 13:31:43
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZORK2D ZAP    38 ! 12/3/2026 13:36:06
  0   ZORK2S ZAP    8 ! 12/3/2026 13:38:31
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
*:logout
```

### 3.4 Run ZAP

```
:login z54

To see system messages, do ":MSGS<CR>"
:mudsav;mud54
MUDDLE 54 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZAP MUD">$
ZAP pass #1 completed in 117 seconds.
ZAP pass #2 completed in 163 seconds.
94348 bytes used.
80 instructions assembled per second.
:KILL
*:listf

DB   Z54   
FREE BLOCKS #0=4880 
  0   ACTION 1      21 ! 12/3/2026 13:33:40
  0   ACTION ZIL    25 ! 12/3/2026 07:17:49
  0   CLOCK  ZIL    1 ! 12/3/2026 07:17:49
  0   CLOCK. 1      1 ! 12/3/2026 13:32:32
  0   CRUFTY 1      1 ! 12/3/2026 07:17:49
  0   CRUFTY ZIL    1 ! 12/3/2026 07:17:49
  0   DEMONS 1      1 ! 12/3/2026 13:32:54
  0   DEMONS ZIL    1 ! 12/3/2026 07:17:49
  0   DUNGEO 1      1 ! 12/3/2026 13:31:43
  0   DUNGEO ZIL    15 ! 12/3/2026 07:17:49
  0   GETSTR 1      1 ! 12/3/2026 07:17:49
  0   GETSTR MUD    1 ! 12/3/2026 07:17:49
  0   ITSPKG URS234 4 ! 12/3/2026 07:17:49
  0   MACROS 1      1 ! 12/3/2026 13:32:31
  0   MACROS ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN   ZIL    1 ! 12/3/2026 07:17:49
  0   MAIN.Z 1      1 ! 12/3/2026 13:32:33
  0   PARSER 1      5 ! 12/3/2026 13:32:36
  0   PARSER ZIL    6 ! 12/3/2026 07:17:49
  0   RZAP   MUD    1 ! 12/3/2026 07:17:58
  0   RZILCH MUD    1 ! 12/3/2026 07:17:49
  0   RZIP   MUD    1 ! 12/3/2026 07:17:58
  0   SORT   MUD    1 ! 12/3/2026 07:17:49
  0   SYNTAX 1      1 ! 12/3/2026 13:32:30
  0   SYNTAX ZIL    3 ! 12/3/2026 07:17:49
  0   VERBS  ZIL    10 ! 12/3/2026 07:17:49
  0   VERBS. 1      9 ! 12/3/2026 13:32:55
  0   Z2.ZAP 1      1 ! 12/3/2026 13:31:43
  0   Z2.ZIP 1      24 ! 12/3/2026 13:44:37
  0   Z2.ZSY 1      3 ! 12/3/2026 13:47:05
  0   ZAP    MUD    7 ! 12/3/2026 07:17:49
  0   ZILCH  MUD    15 ! 12/3/2026 07:17:49
  0   ZIP    MUD    6 ! 12/3/2026 07:17:49
  0   ZOPS   MUD    1 ! 12/3/2026 07:17:49
  0   ZORK2  ZIL    1 ! 12/3/2026 07:17:49
  0   ZORK2D 1      38 ! 12/3/2026 13:36:06
  0   ZORK2S 1      8 ! 12/3/2026 13:38:31
  0   ZSTR   MUD    1 ! 12/3/2026 07:17:49
*:logout
```

### 3.5 Play with ZIP

```
:login z54

To see system messages, do ":MSGS<CR>"
:mudsav;mud54
MUDDLE 54 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZIP MUD">$

[LSH-TEST #WORD *000000000010* #WORD *000000000001* #WORD *000000000077* #WORD 
*500000000000*] ZORK II: The Wizard of Frobozz
Copyright 1981 by Infocom, Inc.
All rights reserved.
ZORK is a trademark of Infocom, Inc.
Release 42 / Serial number ^@^@^@^@^@^@

Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>look
Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>take all
sword: Taken.lamp: Taken.
>south
Narrow Tunnel
You are standing at the southern end of a narrow tunnel where it opens into a w!
ide cavern. The cavern is dimly illuminated by phosphorescent mosses clinging t!
o its high ceiling. A deep ravine winds through the cavern, with a small stream!
 at the bottom. The walls of the ravine are steep and crumbly. A foot bridge cr!
osses the ravine to the south.

>save

Name: zsave$
Ok.
>Beg pardon?

>south
Foot Bridge
You are standing on a crude but sturdy wooden foot bridge crossing a deep ravin!
e. The path runs north and south from here.

>restore

Name: zsave$
Ok.
>Beg pardon?

>look
Narrow Tunnel
You are standing at the southern end of a narrow tunnel where it opens into a w!
ide cavern. The cavern is dimly illuminated by phosphorescent mosses clinging t!
o its high ceiling. A deep ravine winds through the cavern, with a small stream!
 at the bottom. The walls of the ravine are steep and crumbly. A foot bridge cr!
osses the ravine to the south.

>inventory
You are carrying:  A lamp
  A sword

>$verify
Verifying game...
Game correct.
>score
Your score would be 0 (total of 400 points), in 7 moves.
This score gives you the rank of Beginner.

>quit
Your score would be 0 (total of 400 points), in 8 moves.
This score gives you the rank of Beginner.
Do you wish to leave the game? (Y is affirmative): >y
:KILL
*:listf
```

### 3.6 RESTORE in a new session

As in 1.8: session A saves at the Foot Bridge as `zses2` and quits ZIP
(then `:logout`):

```
:login z54

To see system messages, do ":MSGS<CR>"
:mudsav;mud54
MUDDLE 54 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZIP MUD">$

[LSH-TEST #WORD *000000000010* #WORD *000000000001* #WORD *000000000077* #WORD 
*500000000000*] ZORK II: The Wizard of Frobozz
Copyright 1981 by Infocom, Inc.
All rights reserved.
ZORK is a trademark of Infocom, Inc.
Release 42 / Serial number ^@^@^@^@^@^@

Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>take all
sword: Taken.lamp: Taken.
>south
Narrow Tunnel
You are standing at the southern end of a narrow tunnel where it opens into a w!
ide cavern. The cavern is dimly illuminated by phosphorescent mosses clinging t!
o its high ceiling. A deep ravine winds through the cavern, with a small stream!
 at the bottom. The walls of the ravine are steep and crumbly. A foot bridge cr!
osses the ravine to the south.

>south
Foot Bridge
You are standing on a crude but sturdy wooden foot bridge crossing a deep ravin!
e. The path runs north and south from here.

>save

Name: zses2$
Ok.
>Beg pardon?

>quit
Your score would be 0 (total of 400 points), in 4 moves.
This score gives you the rank of Beginner.
Do you wish to leave the game? (Y is affirmative): >y
:KILL
```

Session B: new login, fresh Muddle 54, RESTORE:

```
:login z54

To see system messages, do ":MSGS<CR>"
:mudsav;mud54
MUDDLE 54 IN OPERATION.
LISTENING-AT-LEVEL 1 PROCESS 1
<FLOAD "RZIP MUD">$

[LSH-TEST #WORD *000000000010* #WORD *000000000001* #WORD *000000000077* #WORD 
*500000000000*] ZORK II: The Wizard of Frobozz
Copyright 1981 by Infocom, Inc.
All rights reserved.
ZORK is a trademark of Infocom, Inc.
Release 42 / Serial number ^@^@^@^@^@^@

Inside the Barrow
You are inside an ancient barrow hidden deep within a dark forest. The barrow o!
pens into a narrow tunnel at its southern end. You can see a faint glow at the !
far end.
A sword of Elvish workmanship is on the ground.
A strangely familiar brass lantern is lying on the ground.

>inventory
You are empty handed.
>restore

Name: zses2$
Ok.
>Beg pardon?

>look
Foot Bridge
You are standing on a crude but sturdy wooden foot bridge crossing a deep ravin!
e. The path runs north and south from here.

>inventory
You are carrying:  A lamp
  A sword

>score
Your score would be 0 (total of 400 points), in 6 moves.
This score gives you the rank of Beginner.

>$verify
Verifying game...
Game correct.
>quit
Your score would be 0 (total of 400 points), in 8 moves.
This score gives you the rank of Beginner.
Do you wish to leave the game? (Y is affirmative): >y
:KILL
*:listf
DB   Z54   
FREE BLOCKS #0=4858
...
  0   ZSAVE. 1      5 ! 12/3/2026 13:47:39
  0   ZSES2. 1      5 ! 12/3/2026 22:14:55
```


---

## 4. Comparison of the results

All three directories were written to one tape afterwards and compared
on the host with `itstar` and `gcdump2bin` (Docker setup):

- **ZILCH output:** Muddle 55 and 54 produce identical `* ZAP` files.
  With 56 only `ZORK2D` differs, in the order of the definitions; it
  matches Infocom's original `zork2d.zap` except for 13 lines (55 and 54:
  7933 differing lines).
- **Story file** (94348 bytes each): 55 and 54 are byte-identical, and
  identical to the story of the automated run in TOOLCHAIN.md
  (`results/zork2-zap.zip` of the Docker setup). The 56 story differs in 11694 bytes,
  as a result of the different ZORK2D (other `ACT?` numbers).
- **Symbol file** `Z2 ZSYM`: same symbols; 56 and 54 sort equal values in
  another order (SORTEX instead of SORT).

To fetch your own results to the host, write the directories to a new
tape (see [TAPES.md](TAPES.md), section A, with `FILE=` `Z55;* *`, then
`Z56;* *`, then `Z54;* *`) and unpack it with `itstar -xf`.

## 5. If something goes wrong

- **`MAG TAPE STATUS TM03 error status decode routine needs to be written`**
  in DUMP: a tape was already read in this ITS session. Type `rewind`,
  then `load crdir` again.
- **`#FALSE ("INPUT FILE NOT FOUND")`** from `:pcomp` or `FLOAD`: you
  aren't in the right directory. Log out and log in with `z55`, `z56` or
  `z54`.
- **`--Attach Your Detached Tree--`** at login: a job of an earlier
  session is still there (for example after a closed window). Space
  attaches it. Then `^Z` and `:kill`, or simply `:logout`, which ends it.
- **ZIP waits after a SAVE or RESTORE name:** the name needs ESC *and*
  Return.
- **A Muddle error** (`*ERROR*`, `LISTENING-AT-LEVEL 2`): `<QUIT>$` leaves
  Muddle. A driver can be run again; the renames at its start then just
  return `#FALSE` and do no harm.
- **Don't type `<QUIT>$` after ZAP's `:KILL`:** that is already DDT, which
  doesn't understand it.

## 6. Files

| Path | What |
|---|---|
| `~/itsnew/tapes/zil55.tape`, `zil56.tape`, `zil54.tape` | The three tapes (in this repository: [`../tapes/`](../tapes/)) |
| `~/itsnew/tapes/src/z55`, `z56`, `z54` | Their contents (here: [`../tapes/src/`](../tapes/src/)) (sources and drivers) |
| [`../logs/zilch-on-all/*.log`](../logs/zilch-on-all/) | The full recorded sessions, one per step (`z55-3.log` = Muddle 55, step 3; `z55-6a/6b.log` = 1.8, `z56-5a/5b.log` = 2.6, `z54-5a/5b.log` = 3.6) |
