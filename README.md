# The ZIL Tool Chain, Revisited

Infocom's original tool chain, **ZILCH → ZAP → ZIP**, on ITS: from the
Zork II sources to a playable game. This time it uses the **unchanged
original sources**, the **real `GC-DUMP` and `GC-READ`**, and working
**SAVE and RESTORE**. It runs on all three Muddles that ITS has: 54, 55
and 56.

```
 Zork II *.ZIL ──ZILCH──▶ *.ZAP ──ZAP──▶ story file ──ZIP──▶ play
 (zork2-mac-r22)  zilch.mud.188   zap.mud.171             zip.mud.96
```

This is the follow-up to [ZIL-Tool-Chain](https://github.com/ZoBoRf/ZIL-Tool-Chain)
(2022), which in turn followed [ZILCH-How-to](https://github.com/ZoBoRf/ZILCH-How-to).
In 2022 the chain only ran with edited sources and with text files in
place of `GC-DUMP`. The ToDo list at the end of that write-up asked:
*"Perhaps somebody can repair the `GC-SAVE` and `GC-READ` stuff in
current ITS muddle?"* That has now been done. The cause was a single
instruction in Muddle, and the fix is [pull request #2406](https://github.com/PDP-10/its/pull/2406) to PDP-10/its.

> **Note on authorship:** most of this work was done by **Claude Opus 5.5**
> (Anthropic's AI model, working in Claude Code). That includes the
> Muddle patches: the bug hunt in the Muddle and ITS sources, the fix,
> the DDT patch for Muddle 55, the rebuilds and the tests. It also
> includes the driver files, the scripts, the recorded sessions and
> these documents. The author suggested the ideas and the sequence of
> steps to the AI and checked the results.

## What you find here

- **Why, and the first attempt** ([sections 1–2](#1-motivation)): what
  was still missing in 2022, and how ITS in Docker with Muddle 55 got
  the chain running except for `GC-DUMP`.
- **The problems** ([section 3](#3-the-problems-muddle-by-muddle)):
  what Muddle 54, 55 and 56 each lack or get wrong for Infocom's
  programs, and how the driver files make up for it.
- **The Muddle fix** ([section 4](#4-the-fix-gc-dump-and-gc-read-on-the-ks10),
  [docs/PR-muddle-gcdump.md](docs/PR-muddle-gcdump.md)): why `GC-DUMP`
  and `GC-READ` fail on a KS10/KL10, the one-instruction fix in all three
  Muddles, and [pull request #2406](https://github.com/PDP-10/its/pull/2406) to PDP-10/its ([patches/its/](patches/its/)).
- **Setting up ITS** ([section 5](#5-setup-its-new-its-with-the-patches)):
  building ITS with the patches, networking, and what went wrong on the
  way.
- **Tapes** ([section 6](#6-moving-files-magtapes), [docs/TAPES.md](docs/TAPES.md)):
  moving files between the host and ITS with DUMP and `itstar`.
- **The tool chain by hand** ([section 7](#7-zilch-zap-and-zip-on-all-three-muddles),
  [docs/ZILCH-on-ALL.md](docs/ZILCH-on-ALL.md)): ZILCH, ZAP and ZIP
  on each Muddle, from a ready-made tape, with every command and its
  real output.
- **Zork II played to the end** ([section 8](#8-zork-ii-played-to-400-points),
  [docs/WALKTHROUGH-Zork2-MDL55.md](docs/WALKTHROUGH-Zork2-MDL55.md)):
  400 of 400 points on Muddle 55, with the full session log.
- **What is still open** ([section 9](#9-what-is-still-open)).
- **Getting around on ITS** ([docs/USING-ITS.md](docs/USING-ITS.md)):
  introductions to ITS and DDT, the author's login file, and an `st`
  terminal whose cursor keys work in ITS Emacs.

## Results

| | Muddle 55 (`:mud55`) | Muddle 56 (`:mdl`) | Muddle 54 (`:mudsav;mud54`) |
|---|---|---|---|
| ZILCH | **compiled** with `:pcomp` (7½ min), then 14 s | interpreted, 413 s | interpreted, 388 s |
| ZAP (2 passes, 94348-byte story) | about 6 min | about 10 min | about 8 min |
| Story written with the real `GC-DUMP`, read with the real `GC-READ` | yes | yes | yes |
| ZIP: play, `$verify` ("Game correct."), SAVE/RESTORE (also in a new session) | works | works | works |
| Changes to Infocom's sources | none | none | none |

Zork II built this way was also played through to the end on Muddle 55:
**400 of 400 points in 480 moves** ([section 8](#8-zork-ii-played-to-400-points)).

**The machine behind these times.** All times in this repository (and
in the linked documents) are wall-clock times measured on one modest
host:

| | |
|---|---|
| Host | VMware virtual machine, 2 virtual CPUs on an Intel Core i3-2310M (2.1 GHz, Sandy Bridge, 2011), 6 GB RAM, virtual disk |
| OS | Debian GNU/Linux 13 (trixie), kernel 6.12 |
| Emulator | KLH10 (KS10) as built by PDP-10/its; the Docker runs used the same host |

KLH10 emulates one CPU in one host thread, so what counts is the
single-core speed of the host. A current desktop machine should be
several times faster. The ITS build (`make its`, about 2.5 hours) ran on
the same host. The times the programs print themselves (`ZILCH finished
in … seconds`, `ZAP pass #1 completed in …`) come from Muddle's `TIME`,
the CPU time of the emulated job. They depend on the host's speed in
the same way.

## Contents

1. [Motivation](#1-motivation)
2. [What we tried first: Docker and Muddle 55](#2-what-we-tried-first-docker-and-muddle-55)
3. [The problems, Muddle by Muddle](#3-the-problems-muddle-by-muddle)
4. [The fix: GC-DUMP and GC-READ on the KS10](#4-the-fix-gc-dump-and-gc-read-on-the-ks10)
5. [Setup: "ITS-New" with the patches](#5-setup-its-new-its-with-the-patches)
6. [Moving files: magtapes](#6-moving-files-magtapes)
7. [ZILCH, ZAP and ZIP on all three Muddles](#7-zilch-zap-and-zip-on-all-three-muddles)
8. [Zork II played to 400 points](#8-zork-ii-played-to-400-points)
9. [What is still open](#9-what-is-still-open)
10. [Repository layout](#10-repository-layout)
11. [Using ITS and DDT: references and terminal setup](#11-using-its-and-ddt-references-and-terminal-setup)
12. [Credits and sources](#12-credits-and-sources)
13. [License](#13-license)

---

## 1. Motivation

[ZIL-Tool-Chain](https://github.com/ZoBoRf/ZIL-Tool-Chain) got ZAP and ZIP
running on an ITS built in April 2022 with Muddle 56, but only with
workarounds:

- **`GC-DUMP` crashed Muddle**, so ZAP wrote the story file with `PRINT`
  as text instead of as a binary `GC-DUMP`.
- **`GC-READ` didn't work either.** ZIP couldn't read that text file
  directly; a separate loader (`ZIPIT MUD`) read it into a list, copied
  it into a byte vector before ZIP was loaded, and ZIP was changed to
  take it from there.
- **SAVE and RESTORE** in the game (a `GC-DUMP`/`GC-READ` of the game
  state) couldn't work at all.
- **Infocom's sources were edited** for ITS: file names, `SORT` →
  `SORTEX`, `.5` → `0.5`, `#LOSE 10` → `#LOSE 13`, `DTRACE?`, the
  `ZAC` package.

The goals of this round:

1. Run Infocom's programs **unchanged**. Every adaptation goes into a
   small driver file that is loaded first, never into the sources.
2. Use the **real `GC-DUMP` and `GC-READ`**, so that the story file is
   a genuine binary dump and SAVE/RESTORE work.
3. Do it on **every Muddle** ITS has (54, 55, 56) and compare the
   results.
4. Make it **reproducible**: one tape per Muddle, every command written
   down with its real output.

## 2. What we tried first: Docker and Muddle 55

The first setup was ITS in a Docker container: KLH10 with the prebuilt
disk image from the PDP-10/its CI (ITS f2d00b8, 2026-10-13), driven by
`expect` scripts so that every step could run unattended. The full
account, with all drivers and tests, is
[docs/TOOLCHAIN-Docker.md](docs/TOOLCHAIN-Docker.md). (The Docker scripts
themselves are not part of this repository; the document is kept for the
history and the details.)

What we found there:

- **Muddle 55 has what the tool chain needs.** It has the package system
  (`PACKAGE`, `USE`, `ENTRY`), `SORT` (through the `SORTX` library),
  the `NULL` type, and it reads `.5` as a number. Most of the 2022
  workarounds simply weren't necessary any more.
- **Muddle 55 has the compiler `:pcomp`.** Compiled, ZILCH translates
  Zork II in 13–14 s instead of 267 s interpreted, with identical
  output.
- **ZILCH's output is close to Infocom's.** 10 of the 12 ZAP files are
  identical to Infocom's 1981 output (`zork2-mac-r22`). `ZORK2` has one
  extra `ENDLOD::` line (as in ZILCH-How-to), and `ZORK2DAT` has the
  same definitions in a different order.
- **Only three things had to be added to ZILCH**, all in the driver:
  `SYNONYM` re-installed as an interpreted function (the compiled
  `"CALL"` version gets evaluated arguments), the release number (ITS
  file names have no TOPS-20 version), and the `VERIFY` opcode.
- **But `GC-DUMP` was still broken**, in all three Muddles. Strings,
  vectors and byte vectors crashed Muddle 55 with
  `FATAL ERROR MPV IN GARBAGE COLLECTOR`; lists read back as garbage.
  Muddle 54 got further (small byte vectors round-tripped), but the
  94348-byte story made `GC-READ` hang, and after ZAP had run, any full
  GC crashed in `PURPG; 703665>>BLT 1,1777(2)`.

So the first working chain still went through a text dump of the story
(`#8 {1 0 0 42 …}`) and a host tool that turned it into a binary file.
That was the starting point for the bug hunt in
[section 4](#4-the-fix-gc-dump-and-gc-read-on-the-ks10).

Once the bug was found, we first patched copies of the Muddle binaries
with DDT (`M54FIX;TS MUD54`, `M55FIX;TS MUD55`). Then the fix went into
the Muddle sources in a branch of PDP-10/its, ITS was rebuilt from that
branch, and the native installation ("ITS-New", section 5) now runs that
build. Everything from section 5 on uses it.

## 3. The problems, Muddle by Muddle

The three Muddles on ITS are quite different. Every problem below is
solved by the GC-DUMP fix (section 4) or by the driver files; nothing in
Infocom's sources is changed. What remains open is listed in
[section 9](#9-what-is-still-open).

### 3.1 Muddle 55 (`:mud55`)

| Problem | Seen as | Solution |
|---|---|---|
| Binary only: there is no Muddle 55 source in PDP-10/its, only `MUDSAV; TS MUD55` (3/24/1981) and its GC overlay `AGC MUD55` | — | The fix is applied as a DDT patch during the ITS build (section 4) |
| `GC-DUMP` | `FATAL ERROR MPV IN GARBAGE COLLECTOR` for strings, vectors, byte vectors; `'(1 2 3)` reads back as `(17468227571 …`, then `RSUBR-ENTRY-UNLINKED` | `.MPVA` fix |
| Compiled `SYNONYM` | `TOO-MANY-ARGUMENTS-SUPPLIED` at the first `<SYNONYM …>` | `RZILCH MUD` re-installs the interpreted definition |
| `ZORK2DAT` order | Same definitions as Infocom's, but in another order, so other `ACT?` numbers | Not a bug of the chain; Muddle 55 most likely hashes atoms differently. Accepted |

### 3.2 Muddle 56 (`:mdl`)

| Problem | Seen as | Solution |
|---|---|---|
| No package system | `PACKAGE`, `USE`, `ENTRY` unassigned | ZILCH: simple stubs; ZAP/ZIP: `ITSPKG URS234` |
| No `SORT`, no `NULL` type | — | `SORT MUD` (`SORTEX`), `<NEWTYPE NULL LIST>` |
| Reads `.5` as `<LVAL 5>` | After ZAP's pass 2: `UNBOUND-VARIABLE \5!-IZAP` | `RZAP MUD` binds the atom `5` to 0.5 around `<ZAP "Z2">` |
| No `:pcomp` | — | ZILCH runs interpreted (about 7 min) |
| `GC-DUMP` | Hangs on `[1 "A" (B) ![1 2!] "XYZ"]` | `.MPVA` fix, in the source (`src/mudsys/interr.420`) |
| Slow symbol sort | ZAP needs about 4 more minutes for `Z2.ZSY` | Interpreted `SORTEX`; just wait |

Muddle 56 is the only one that reproduces Infocom's order in `ZORK2DAT`:
its ZILCH output differs from Infocom's in only 13 lines.

### 3.3 Muddle 54 (`:mudsav;mud54`)

| Problem | Seen as | Solution |
|---|---|---|
| No package system, no `SORT` (the `SORTX` library is missing), no `NULL` | `UNASSIGNED-VARIABLE SORTX` | As for 56; `NULL` via `<CHTYPE <> NULL>` (a literal `#NULL <>` fails with `BAD-TYPE-NAME`) |
| No `OFFSET`, `LSH`, `FILE-EXISTS?` | — | Small definitions in the drivers. `OFFSET` must be a FUNCTION: Muddle 54 applies a FIX only with one argument |
| No `:mud54` command | — | Start it as `:mudsav;mud54` |
| `GC-DUMP` | `'(1 2 3)`, `"ABC"` read back wrong; `![1 2 3!]`: `FATAL ERROR GC-DUMP -- TYPE FIXUP FAILURE`; the 94348-byte story: `GC-READ` hangs; after ZAP any full GC: `PURPG; 703665>>BLT 1,1777(2)` | `.MPVA` fix, in the source (`src/muds54/interr.349`) |
| No `:pcomp` | — | ZILCH runs interpreted (about 6½ min) |

### 3.4 Problems common to all three

These come from Infocom's programs being written for TOPS-20, from ZIP
96's age, or from ITS and the emulator:

| Problem | Seen as | Solution |
|---|---|---|
| TOPS-20 file names | ZAP opens `"ZORK2DAT.ZAP"`, which ITS reads as `ZORK2D >` | `RZAP MUD` renames ZILCH's output (`ZORK2D ZAP` → `ZORK2D 1`, `MAIN ZAP` → `MAIN.Z 1`, …); `RZIP MUD` renames ZAP's output |
| `ZAC`: TOPS-20 assembler code (JSYS calls) for debug symbols | — | Stub package; `DTRACE?` off |
| `VERIFY` opcode missing in ZILCH 4.5, ZOPS and ZIP | — | Added by the drivers; `$verify` answers "Game correct." |
| Release number from the TOPS-20 file version | — | `ID-GEN` replaced; release 42 |
| ZIP waits for LF to end a line; on ITS a line ends with CR | ZIP never reacts to Return | `RZIP MUD` changes `#LOSE 10` to `#LOSE 13` in the *loaded* `ZIP` and `ZREP` |
| ZIP 96's `OP-SAVE`/`OP-RESTORE` never call `PUTPRED` | After SAVE: `ILLEGAL-OPERATION ZIP 0` | The driver wraps both with `<PUTPRED T>` |
| SAVE/RESTORE read the name with Muddle's `READ` | ZIP waits after the name | Type the name, then ESC, then Return ("Beg pardon?" is harmless) |
| Fast input is lost | Forms longer than about 70 characters arrive incomplete | Type at a normal pace; put code into files |
| Reading a second tape in one ITS session | DUMP: `MAG TAPE STATUS TM03 error status decode routine needs to be written` | Type `rewind` in DUMP before `load` |
| Story not comparable with Infocom's `zork2.z3` (83128 bytes) | — | ZAP 171 is an early assembler: ZIP-format header, no `.FSTR` abbreviations (Infocom used XZAP). Expected |

## 4. The fix: GC-DUMP and GC-READ on the KS10

During `GC-DUMP` (and `PURIFY`) Muddle maps its pages read-only and
simulates copy-on-write: a write raises an MPV interrupt, the handler
`GCPWRT` reads the faulting address from the ITS user variable `.MPVA`,
and `%CWINF` copies the whole page with `BLT A,1777(B)`, starting at that
address.

That address must be the **start of the page**. On a KA10 it is: the
hardware only reports the page number. On a **KL10 and KS10** ITS puts
the **exact** faulting address into `.MPVA` (`MPVMAS` in
`src/system/its.1652`; `doc/sysdoc/intrup.108`: "rounded down to a page
boundary on KA-10's"). So on KLH10 the BLT starts in the middle of a page
and runs into the next one. That gives the MPV, or page contents shifted
by the offset: wrong data, a hanging `GC-READ`, a crashing GC.

Muddle was developed on MIT-DM, a KA10, so this never showed, and the
PDP-10/its CI builds with the KA10 emulator by default, so it doesn't
show there either. The TENEX branch of the same handler already rounds;
the ITS branch didn't.

The fix is one instruction, in place of a dead one, so no code moves:

```diff
 	TLZ	A,200
 	MOVEM	A,TSINT		; SVE A
-	MOVE	A,TSAVA
 	SOS	TSINTR
 	.SUSET	[.RMPVA,,A]
+	ANDCMI	A,1777		; TO PAGE BOUNDARY (EXACT ADDRESS ON KL10/KS10)
 	CAML	A,RPURBT	; SKIP IF NOT PURE
```

- **Muddle 54 and 56:** in the source (`src/muds54/interr.349`,
  `src/mudsys/interr.420`).
- **Muddle 55:** binary only, so `build/muddle.tcl` patches
  `MUDSAV; TS MUD55` with DDT, by symbol (`GCPWRT+7` to `GCPWRT+11`).
  `:pcomp` and the other 55SAVE files run on this interpreter and get
  the fix too.
- **Review of the Muddle 55 patch:** Lars Brinkhoff pointed out that a
  DDT deposit makes the page it is in impure, and `:pdump` saved it
  that way. The interpreter's code is meant to be pure: read-only and
  shared by every job that runs it. The patch now makes the page pure
  again with `:corblk pure .` before `:pdump`. It also no longer types
  the moved instructions in again: it starts at `GCPWRT+11`, puts in
  `TRZ A,1777`, and copies the two instructions above it one word up
  with DDT's `$2Q` while going up with `^`. Tested on KLH10:
  `:cortyp gcpwrt` shows page 345 pure (the first version left it
  impure), and the Zork II chain gives a byte-identical story file.
  Details in [docs/PR-muddle-gcdump.md](docs/PR-muddle-gcdump.md#review-keep-the-page-pure).
- **On a KA10 it changes nothing:** `.MPVA` is page-aligned there.

The full analysis, the tests (binary comparison of the rebuilt Muddles,
round trips of every object type, the whole Zork II chain) and the PR
text: **[docs/PR-muddle-gcdump.md](docs/PR-muddle-gcdump.md)**.

- **Pull request to PDP-10/its:** [PDP-10/its#2406](https://github.com/PDP-10/its/pull/2406)
- **Branch:** `muddle-gcdump-mpva`, four commits on PDP-10/its master
  f2d00b8.
- **The commits as patch files:** [patches/its/](patches/its/)
  1. `Muddle 54/56: round .MPVA to a page in GC-DUMP/PURIFY copy-on-write.`
  2. `Muddle: document GC-DUMP and GC-READ.` (an example in `doc/muddle.md`)
  3. `Muddle 55: apply the GCPWRT .MPVA fix by a DDT patch.`
  4. `Muddle 55: keep the patched GCPWRT page pure.` (after review)

This also answers the question from the 2022 ToDo list, which pointed to
[PDP-10/its#1957](https://github.com/PDP-10/its/issues/1957).

## 5. Setup: "ITS-New" (ITS with the patches)

"ITS-New" is a native (non-Docker) ITS on Linux: KLH10 (KS10) built from
PDP-10/its with the four patches, in `~/itsnew`. Everything from here on
was done on it.

### 5.1 Build

```sh
git clone https://github.com/PDP-10/its.git ~/itsnew
cd ~/itsnew
git checkout -b muddle-gcdump-mpva f2d00b8          # tested base; newer master should work
git am /path/to/ZIL-Tool-Chain-Revisited/patches/its/*.patch
make its EMULATOR=klh10                              # about 2.5 hours
```

- The build needs the tools listed in PDP-10/its's README, among them
  `expect`. (Our host has no `expect`, so we ran the build in a
  container with the same tree mounted; the result is the same.)
- The result is `out/klh10/rp0.dsk` and the emulator in `build/klh10`.
  **Don't run `make` again** once you have your own files on that disk:
  it rebuilds `rp0.dsk`. Back up the disk before any experiment.
- Already have an ITS with your own files on it? Build the new one
  separately, then move your directories over by tape (DUMP on the old
  system, `load crdir` on the new one, section 6). This keeps file dates
  and authors.

### 5.2 Network and emulator configuration

The emulator talks to the host through a tun device that KLH10's `dpimp`
creates: a point-to-point link from the host to ITS at
**192.168.1.100**. Two changes to `out/klh10/dskdmp.ini` were needed;
our file is [config/dskdmp.ini](config/dskdmp.ini):

- **No `gwaddr=` on the IMP line.** With it, KLH10 picks its "pcap"
  method, and the network doesn't come up (`NET: TIMED OUT`). Use:

  ```
  devdef imp  ub3   lhdh   addr=767600 br=6 vec=250 ipaddr=192.168.1.100
  ```

- **Keep the `devdef chaos` line.** This ITS has Chaosnet compiled in
  and BUGHALTs at boot without the CH11 ("CHAOSNET INTERFACE NOT
  RESPONDING").

If 192.168.1.100 is used in your LAN, the host will route it to ITS
instead.

### 5.3 Start and connect

```sh
cd ~/itsnew && ./start            # the console; runs kn10-ks-its with sudo (for the tun)
TERM=vt100 telnet 192.168.1.100   # in a second terminal: your ITS terminal (80x25)
```

Log in with `:login NAME`. In the console window, **Ctrl-\\** stops the
emulator and gives the `KLH10>` prompt (used for mounting tapes);
`continue` lets ITS run on. On a German keyboard, where `\` is AltGr+ß,
press **Ctrl-AltGr-\\** (Ctrl+AltGr+ß).

New to ITS and DDT? See [docs/USING-ITS.md](docs/USING-ITS.md) for
introductions, and for a terminal setup with working cursor keys in
Emacs.

### 5.4 Things we ran into

- **`MFDCLB` from DSKDMP at boot is intermittent.** Simply boot again
  before suspecting the disk.
- **Wrong date after moving a disk** to another emulator directory (we
  saw May 2031): the time offset belongs to the KLH10 time base it was
  set with. Set the time once with `:PDSET`.
- **`dpchaos: bind failed`** after an emulator crash: `dpchaos`/`dpimp`
  are still running as root and hold UDP port 44042. Find them with
  `pgrep -a -x dpchaos` and end them with `sudo kill`.
- **Connection refused right after a burst of connections:** ITS's SYN
  queue is tiny and recovers after about a minute.
- **Shut down cleanly** before copying the disk: `:lock`, then `5kill`,
  and wait for `SHUTDOWN COMPLETE`.

### 5.5 Files from this repository

```sh
mkdir -p ~/itsnew/tapes
cp tapes/zil5?.tape ~/itsnew/tapes/
cp -r tapes/src ~/itsnew/tapes/                  # the tapes' contents, to change and rebuild them
make -C ~/itsnew/tools/itstar                    # itstar: host tool for DUMP tapes
```

## 6. Moving files: magtapes

Files go between the host and ITS on virtual magtapes. The host tool
`itstar` reads and writes ITS DUMP tapes (and converts text between ITS
CRLF/7-bit and Unix LF); ITS's own `DUMP` program writes and loads them.
Unlike FTP, this keeps file dates and authors, handles binary files, and
is fast.

In short, to load a tape into ITS:

1. **Mount** it in the console: Ctrl-\\, then
   `devmount mta0 /home/USER/itsnew/tapes/zil55.tape` and `continue`.
   For a new tape to write to, add `create` on the same line.
2. **Load** it at the ITS terminal: `:dump`, then `load crdir`
   (creates missing directories), `Z55;* *`, an empty line, `quit`.
3. For a **second tape in the same ITS session**, type `rewind` in DUMP
   before `load`.

To back up a directory, mount a new tape with `create` and use `dump`
instead of `load`. On the host, `itstar -tf` lists a tape, `itstar -xf`
unpacks it, and `itstar -cf` makes one from a folder (folder name = ITS
directory, `name.ext` = `NAME EXT`).

The step-by-step guide, with every prompt and the usual errors:
**[docs/TAPES.md](docs/TAPES.md)**.

## 7. ZILCH, ZAP and ZIP on all three Muddles

The chain is run **by hand at the ITS terminal**, once with each Muddle.
Each Muddle has its own tape with everything it needs:

| Tape | ITS directory | Muddle | Files |
|---|---|---|---|
| [tapes/zil55.tape](tapes/zil55.tape) | `Z55;` | 55 | 22 |
| [tapes/zil56.tape](tapes/zil56.tape) | `Z56;` | 56 | 24 |
| [tapes/zil54.tape](tapes/zil54.tape) | `Z54;` | 54 | 24 |

The contents are in [tapes/src/z55](tapes/src/z55), [z56](tapes/src/z56)
and [z54](tapes/src/z54). All three contain the same **original sources**:

- Zork II r22: `ZORK2 ZIL` and the other `* ZIL` files;
- ZILCH 4.5 (`ZILCH MUD` = zilch.mud.188) and `ZSTR MUD`;
- ZAP (`ZAP MUD` = zap.mud.171), `ZOPS MUD`, and Infocom's hand-written
  `CRUFTY 1` (crufty.xzap);
- ZIP (`ZIP MUD` = zip.mud.96) and `GETSTR MUD`.

Muddle 56 and 54 also get `ITSPKG URS234` and `SORT MUD` (SORTEX). Plus
three **drivers**, one per step, in which every adaptation is made and
commented:

| Driver | Does |
|---|---|
| `RZILCH MUD` | Loads ZILCH (55: the compiled `ZILCH NBIN`), sets release 42, adds `VERIFY`; 56/54: package stubs, SORTEX, NULL. Then `<ZILCH "ZORK2">`. |
| `RZAP MUD` | Renames ZILCH's output to the TOPS-20-style names ZAP opens, stubs `ZAC`, adds `VERIFY`; 56/54: ITSPKG, SORTEX, OFFSET; 56: the `.5` fix. Then `<ZAP "Z2">`. |
| `RZIP MUD` | Renames ZAP's output, adds `VERIFY`, the SAVE/RESTORE fix and the CR line end; 56/54: ITSPKG, OFFSET, LSH. Then `<ZIP "Z2">`. |

With Muddle 55 the whole session looks like this (`$` = press ESC, which
makes Muddle evaluate the form):

```
:login z55
:dump                                  load crdir, Z55;* *, empty line, quit
:logout
:login z55
:pcomp
<FILE-COMPILE "ZILCH MUD">$            runs disowned; about 7½ min until
                                       "Job PCOMP wants the TTY", then
:job pcomp  :continue  ^Z  :kill       → ZILCH NBIN
:mud55
<FLOAD "RZILCH MUD">$                  → ZILCH finished in 13.6 seconds."DONE"
<QUIT>$                                → twelve * ZAP files
:mud55
<FLOAD "RZAP MUD">$                    → 94348 bytes used.  :KILL
                                       → Z2.ZIP 1 (real GC-DUMP), Z2.ZSY 1
:mud55
<FLOAD "RZIP MUD">$                    → ZORK II: The Wizard of Frobozz …
>save   Name: zsave$   (ESC, then Return)
>restore   Name: zsave$
>$verify                               → Game correct.
```

Muddle 56 (`:mdl`) and Muddle 54 (`:mudsav;mud54`) are the same without
the `:pcomp` step; ZILCH then runs interpreted.

**Comparison of the results** (all three directories fetched by tape and
compared on the host):

- **ZILCH output:** 55 and 54 are identical. With 56 only `ZORK2D`
  differs: Muddle 56 keeps Infocom's order of the definitions (13 lines
  differ from Infocom's `zork2d.zap`; 55 and 54: 7933).
- **Story file** (94348 bytes each): 55 and 54 are byte-identical. The
  56 story differs in 11694 bytes, because of its different `ZORK2D`
  (other `ACT?` numbers).
- **Symbol file:** the same symbols; 56 and 54 order equal values
  differently (SORTEX instead of SORT).
- **SAVE in one session, RESTORE in a fresh one** works with all three.

The complete guide, with every command and its real output for each
Muddle, the troubleshooting list and the comparison:
**[docs/ZILCH-on-ALL.md](docs/ZILCH-on-ALL.md)**. The unabridged
recordings of every step are in [logs/zilch-on-all/](logs/zilch-on-all/)
(`z55-3.log` = Muddle 55, step 3, and so on).

## 8. Zork II played to 400 points

To check that the game really works (and not just its first rooms), the
chain was run once more on Muddle 55 on ITS-New, and then the whole game
was played at the ITS terminal: **400 of 400 points in 480 moves, rank
"Superior Adventurer"**, with 10 saves and 2 restores (one after losing
the princess, one after the Wizard's Ferment spell in the balloon).

It was played by Claude Opus 5.5 through a telnet session
in tmux, which anyone could watch live with `tmux attach -r`. Claude
followed published walkthroughs and, where they were vague, read the
game's ZIL sources on the tape. The helper scripts are in
[tools/zplay/](tools/zplay/): `zk` types slowly into the session (ITS
loses fast input) and returns only the new output, `watch.sh` opens a
read-only window on it.

- **The write-up**: setup, build timings, the route stage by stage, the
  hints used, and what went wrong:
  **[docs/WALKTHROUGH-Zork2-MDL55.md](docs/WALKTHROUGH-Zork2-MDL55.md)**
- **The complete terminal output** of that session, from the tape load
  to the final score:
  **[docs/WALKTHROUGH-Zork2-MDL55-LOG.md](docs/WALKTHROUGH-Zork2-MDL55-LOG.md)**

## 9. What is still open

- **The pull request** [PDP-10/its#2406](https://github.com/PDP-10/its/pull/2406) has to be reviewed and merged.
- **Untested on a real KA10 or the KA10/KL10 emulators.** By the ITS
  code the fix is a no-op on a KA10 and needed on a KL10.
- **`PURIFY` was not tested.** It should be fixed too, but nothing here
  depends on it:
  - **What it is:** `<PURIFY obj ...>` is a Muddle SUBR. It moves
    objects into pure (read-only, shareable) storage that the garbage
    collector then ignores. After a save, other jobs can share these
    pages. Its typical use is building libraries and save files.
  - **Why it is affected:** like `GC-DUMP`, it runs a mini-GC that writes
    into pages Muddle has mapped read-only. Muddle sets the flag
    `NPWRIT` (in `UTILIT`) while it purifies. `GCPWRT` then sends those
    writes through the same copy-on-write routine `%CWINF` as during
    `GC-DUMP` (`SKIPN GCDFLG` / `SKIPE NPWRIT`). So on a KL10 or KS10 it
    had the same bug, and the `ANDCMI` fixes it in the same place.
  - **Is it used here?** No. ZILCH, ZAP, ZIP and the drivers never call
    it. The ITS build doesn't either: the `purify` in `build/*.tcl`,
    used for the Muddle 55 patch, is a Tcl helper that loads a binary
    into DDT and dumps it, unrelated to Muddle's `PURIFY`. In
    PDP-10/its, only `src/lcf/build.cmd` calls `<PURIFY ...>`, and the
    ITS build doesn't run it.
  - **Still open:** test `<PURIFY ...>` followed by a save on KLH10, with
    and without the fix.
- **Muddle 54, in-memory dumps:** `<GC-DUMP .X <>>` of the 94348-byte
  story still fails with `CANT SHARE INFERIOR PAGE`, and `GC-READ` after
  an in-memory dump of a vector with `PDL-OVERFLOW-BUFFER-EXHAUSTED`. The
  tool chain only dumps to files, so it isn't affected.
- **`ZORK2DAT` order** on Muddle 55 and 54 differs from Infocom's; only
  Muddle 56 reproduces it. Probably atom hashing; not investigated.
- **The story file vs. Infocom's `zork2.z3`:** that needs XZAP and
  `zork2freq.xzap` (frequent-word abbreviations), not ZAP 171.
- **`ZIL`, the ZIL interpreter** (`zil.mud.176`), which the 2022
  write-up also ran, was not part of this round.

## 10. Repository layout

| Path | What |
|---|---|
| [README.md](README.md) | This document |
| [LICENSE](LICENSE) | MIT License (scope: [section 13](#13-license)) |
| [docs/PR-muddle-gcdump.md](docs/PR-muddle-gcdump.md) | The GC-DUMP fix: cause, fix, tests (the text of [PDP-10/its#2406](https://github.com/PDP-10/its/pull/2406)) |
| [docs/TAPES.md](docs/TAPES.md) | Magtapes with the native ITS: back up, load, change tapes |
| [docs/ZILCH-on-ALL.md](docs/ZILCH-on-ALL.md) | ZILCH → ZAP → ZIP by hand on Muddle 55, 56 and 54, with all output |
| [docs/WALKTHROUGH-Zork2-MDL55.md](docs/WALKTHROUGH-Zork2-MDL55.md) | Zork II built and played to 400 points on Muddle 55 |
| [docs/WALKTHROUGH-Zork2-MDL55-LOG.md](docs/WALKTHROUGH-Zork2-MDL55-LOG.md) | The complete terminal output of that session |
| [docs/USING-ITS.md](docs/USING-ITS.md) | References for ITS and DDT, the login file, `st` with cursor keys for Emacs |
| [docs/TOOLCHAIN-Docker.md](docs/TOOLCHAIN-Docker.md) | The first attempt: automated chain in Docker, all tests of the GC-DUMP hunt |
| [patches/its/](patches/its/) | The four commits for PDP-10/its (`git am`) |
| [config/dskdmp.ini](config/dskdmp.ini) | KLH10 configuration of ITS-New (tun networking, Chaosnet) |
| [config/rob.login](config/rob.login) | The author's ITS login file (`ROB; ROB LOGIN`) |
| [config/st-cursor-keys.diff](config/st-cursor-keys.diff) | `st` 0.8.2: cursor keys send `^P ^N ^B ^F` for ITS Emacs |
| [tapes/](tapes/) | `zil55.tape`, `zil56.tape`, `zil54.tape`: sources and drivers per Muddle |
| [tapes/src/](tapes/src/) | The tapes' contents as host files (`itstar -cf ../zil56.tape z56` rebuilds one) |
| [logs/zilch-on-all/](logs/zilch-on-all/) | Unabridged recordings of every step of ZILCH-on-ALL |
| [tools/zplay/](tools/zplay/) | `zk`, `watch.sh`, `retry.sh`, `make-log.py`: the tmux session helpers of the walkthrough |

## 11. Using ITS and DDT: references and terminal setup

New to ITS? **[docs/USING-ITS.md](docs/USING-ITS.md)** collects:

- **Introductions:** the [Obsolescence Guaranteed](https://obsolescenceguaranteed.blogspot.com/)
  blog, the [DDT cheat sheet for Unix users](https://github.com/PDP-10/its/blob/master/doc/DDT.md),
  and a [PiDP-10 group answer](https://groups.google.com/g/pidp-10/c/mUAUlmt7xPw/m/rV7mn77bAAAJ)
  on listing files and all directories (`:print dsk:m.f.d. (file)`).
- **Directories and disk space:** `:PRUFD`, `:LISTF`, `:DSKUSE` and
  `:PEEK` (then `d`).
- **The author's login file** (`:tctyp aaa page=25 width=79 scroll`).
- **An `st` terminal whose cursor keys send `^P ^N ^B ^F`,** so that they
  work in ITS Emacs.

## 12. Credits and sources

- **Infocom's sources:** ZILCH, ZAP, ZIP and their libraries from
  [PDP-10/zil](https://github.com/PDP-10/zil); Zork II r22
  (`zork2-mac-r22`) from [eblong.com](https://eblong.com/infocom/sources/zork2-mac-r22.zip).
  Both via [ZILCH-How-to](https://github.com/ZoBoRf/ZILCH-How-to)'s
  `origfiles/`.
- **ITS, Muddle and KLH10:** [PDP-10/its](https://github.com/PDP-10/its)
  and [PDP-10/klh10](https://github.com/PDP-10/klh10).
- **Package system:** `ITSPKG URS234` (`src/rrs/itspkg.urs234` in
  PDP-10/its), see also Rick Shiffman's
  [ITSPKG](https://github.com/Rick-Shiffman/ITSPKG).
- **SORTEX:** a source version of `SORTX` from the later MIM library
  (`mimlib/sortx.mud` of PDP-10/muddle), via ZILCH-How-to.
- **Walkthroughs** used for the 400-point game: Frank Walters, "ZORK II
  Solution", and an anonymous "Zork II Walkthrough (alt)"; see
  [docs/WALKTHROUGH-Zork2-MDL55.md §8](docs/WALKTHROUGH-Zork2-MDL55.md#8-hints-used).
- **Claude Opus 5.5** (Anthropic), in Claude Code, did most of the work:
  the analysis, the Muddle patches, the scripts and these documents. The
  author contributed the ideas and the order of the steps (see the note
  at the top).

## 13. License

The author's own work in this repository is under the
[MIT License](LICENSE): the documents, the driver files (`RZILCH MUD`,
`RZAP MUD`, `RZIP MUD`), the scripts in [tools/](tools/), the logs and the
configuration files.

Files from others keep their original terms. That includes:

- **Infocom's sources** on the tapes and in [tapes/src/](tapes/src/):
  Zork II, ZILCH, ZSTR, ZAP, ZOPS, ZIP, GETSTR, CRUFTY.
- **`ITSPKG URS234`** and **`SORT MUD`** (SORTEX).
- **The patches to PDP-10/its** in [patches/its/](patches/its/): they
  change files of PDP-10/its and fall under its license terms.
- **The `st` change** in [config/st-cursor-keys.diff](config/st-cursor-keys.diff):
  `st` has its own MIT license.
