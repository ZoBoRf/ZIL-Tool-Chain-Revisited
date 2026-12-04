# Infocom's ZIL tool chain on ITS: ZILCH → ZAP → ZIP (Zork II)

> **Note (ZIL-Tool-Chain-Revisited):** this is the record of the first
> attempt, ITS in Docker with `expect` scripts. The Docker setup itself
> (`its.sh`, `toolchain.sh`, `jobs/`, `m54fix`, `m55fix`, …) is not part of
> this repository, and the paths below are those of the original working
> tree. The `M54FIX`/`M55FIX` DDT patches described in §8 are superseded by
> the source fix in [../patches/its/](../patches/its/); see the
> [README](../README.md).

This guide reproduces Infocom's original 1980/81 tool chain on a real ITS
running in Docker, using **Muddle 55** and the **unmodified original
sources**. Zork II (release 42) is the example:

```
 Zork II *.ZIL ──ZILCH──▶ *.ZAP ──ZAP──▶ story file ──ZIP──▶ play
 (zork2-mac-r22)  zilch.mud.188   zap.mud.171             zip.mud.96
                  compiled with :pcomp
```

Every adaptation to ITS lives in a small driver file (`run.mud`) per
step, never in the original sources. You can run the chain in two ways:

- **Automatically** (§3): `./toolchain.sh` runs it end to end
  (17.6 min measured with the default transfer by virtual magtape,
  ITS.md §5a; 35 min with FTP, `ITS_TRANSFER=ftp`).
- **Interactively** (§5): type the same steps at an ITS terminal.

Before you start, read `ITS.md`. It explains how to build and
start the container, `./its.sh`, jobs, file transfer (tape or FTP)
and file names. All paths
here are relative to `/home/rob/project/its/docker`.

**Credits:** this redoes, with fewer changes, what Roman Bartke (ZoBoRf)
did in [ZILCH-How-to](https://github.com/ZoBoRf/ZILCH-How-to) (ZILCH) and
[ZIL-Tool-Chain](https://github.com/ZoBoRf/ZIL-Tool-Chain) (ZAP, ZIP), with
Muddle 56. The local clones are `/home/rob/project/its/ZILCH-How-to` and
`/home/rob/project/if/ZIL-Tool-Chain.github`.

---

## 1. Results

| Step | Program | Result (Muddle 55) |
|---|---|---|
| Compile ZILCH | `:pcomp` on `zilch.mud.188` | `ZILCH NBIN`. The compiler takes about 7 min; only "variable never used" warnings |
| ZILCH, interpreted | `zilch.mud.188` | Zork II compiled in **267 s** |
| ZILCH, compiled | `ZILCH NBIN` | Zork II compiled in **13–14 s** (about 20× faster). Output identical to the interpreted run |
| ZAP | `zap.mud.171` | 2 passes (124 s + 176 s). Story file of **94348 bytes** |
| ZIP | `zip.mud.96` | **Zork II plays**, including `$verify` → "Game correct." |

**With the real GC-DUMP/GC-READ** (§8): on Muddle 54 with a one-instruction
fix of its GC-DUMP (`M54FIX;TS MUD54`), ZAP writes the story with the
original GC-DUMP, and ZIP loads it with the original GC-READ. The story
is byte-identical to the text-dump one. SAVE and RESTORE work in the
game too.

**Comparison with Infocom's 1981 ZILCH output** (`zork2-mac-r22`):

- 10 of 12 ZAP files are **identical**: ACTIONS, CLOCK, DEMONS, DUNGEON,
  MACROS, MAIN, PARSER, SYNTAX, VERBS, ZORK2STR.
- **ZORK2:** one extra `ENDLOD::` line. ZILCH-How-to saw the same.
- **ZORK2DAT:** the same definitions in a different order, so the
  `ACT?` action numbers differ. Muddle 56 reproduces Infocom's order,
  Muddle 55 does not; most likely the two hash atoms differently.
- **CRUFTY:** not compiled. As in Infocom's build, the original
  `INSERT-CRUFTY` only emits `.INSERT "CRUFTY"`, which refers to
  Infocom's hand-written `crufty.xzap`.

The story file can't be compared with Infocom's `zork2.z3` (83128 bytes).
ZAP 171 is an early assembler: it writes a ZIP-format header (byte 0 = 1)
and has no `.FSTR` frequent-word abbreviations (Infocom used XZAP with
`zork2freq.xzap`).

**Muddle 55 vs. 56 vs. ZILCH-How-to's changes.** Muddle 55 provides what
the How-to had to work around:

| How-to change (Muddle 56) | Muddle 55 |
|---|---|
| `SORT` → own `SORTEX` (`sort.mud`) | `SORT` works (autoloads `SORTX` from the Muddle library) |
| `<USE "ZSTR">` → ZSTR inlined into zilch.mud | Package system built in: `USE` loads `ZSTR MUD` |
| `<NEWTYPE NULL LIST> <SETG NULL ...>` in the driver | `NULL` predefined |
| `BLOAT 90000 … 2900`, `<GC>` calls | not needed; Zork II's own `BLOAT 70000 … 2700` works |
| `PREPS` length guard, debug output | not needed |
| `MACROS MUD` preloaded | not needed |
| `ID-GEN` commented out, `ZORK-VERSION` 42 | still needed, done in the driver |
| `VERIFY` opcode added | still needed, done in the driver |

## 2. The adaptations

Every adaptation is in the driver `jobs/*/run.mud`, made after the
original code is loaded. Each is commented there.

### ZILCH (`jobs/zcomp/run.mud`; interpreted: `jobs/zorig/run.mud`)

1. **SYNONYM** (compiled ZILCH only). `<DEFINE SYNONYM ("CALL" FOO) …>`
   uses the `"CALL"` argument indicator, i.e. it receives the whole
   form. The compiled version is called with evaluated arguments, so you
   get `TOO-MANY-ARGUMENTS-SUPPLIED` at the first `<SYNONYM …>`. The
   driver re-installs the original two-line definition, interpreted.
   It is the only `"CALL"` function in ZILCH.
2. **ID-GEN.** It parses the release number from the TOPS-20 file version
   (`ZORK2.ZIL.42`), and ITS names have none. The driver uses
   `<SETG ID-GEN <FUNCTION (C) <SETG ZORK-VERSION 42>>>`.
3. **VERIFY.** ZILCH 4.5 predates the VERIFY opcode that Zork II r22
   uses. The driver adds `<ADD-OP VERIFY 0 0 T <>>`.

**Muddle 54** (`jobs/zorig54`, run with
`ITS_MUDDLE='mudsav;mud54' ./its.sh run jobs/zorig54`): the interpreted
original ZILCH also works there, in 390 s. The 12 ZAP files are byte-identical
to the Muddle 55 ones, and the same 73 warnings appear. Muddle 54 lacks
three things, which the driver supplies:

- `USE`/`PACKAGE`/`ENTRY`/`ENDPACKAGE`: there is no package system.
  `USE` just FLOADs the file, and the other three do nothing.
- `SORT`: the SUBR exists, but it autoloads SORTX, which is not
  available for 54 (`UNASSIGNED-VARIABLE SORTX`). The driver uses
  `SORTEX` from `sort.mud` of the Muddle 56 job.
- `NULL`: it is created with `<CHTYPE <> NULL>`. A literal `#NULL <>`
  fails with `BAD-TYPE-NAME`, because Muddle reads it before the
  NEWTYPE runs.

### ZAP (`jobs/zapz2/run.mud`)

1. **File names (no code change).** ZAP opens TOPS-20 names such as
   `"ZORK2DAT.ZAP"`. Muddle 55 on ITS opens these as FN1 = the first 6
   characters, FN2 = `>` (newest numbered version), e.g. `ZORK2D >`,
   `MAIN.Z >`, `CLOCK. >`. The ZILCH output is therefore uploaded as
   `ZORK2D 1`, `MAIN.Z 1`, `CLOCK. 1`, …, and the main file as
   `Z2.ZAP 1` for `<ZAP "Z2">`. Outputs: `Z2.ZIP` (story), `Z2.ZSY`
   (symbols).
2. **ZAC.** ZAC is Muddle assembler code with TOPS-20 JSYS calls (GTJFN,
   OPENF) for debug symbols. The driver defines a stub `ZAC` package and
   sets `DTRACE?` (an exported switch) to false.
3. **VERIFY.** ZOPS lacks it. The driver wraps the exported `DEFOPS`
   (which ZAP calls at load time) so that it also calls the internal
   `DEFOP!-IZOPS!-ZOPS!-PACKAGE "VERIFY" 189 T <>`.
4. **GC-DUMP.** The binary dump of the story bytes crashes Muddle 55
   (`PURPG; BLT` / MPV in the garbage collector), even after
   `<BLOAT 20000 0 0 500>` and `<GC 0 T>`. The driver redefines
   `GC-DUMP` to write the byte vector as text (`#8 {1 0 0 42 …}`) to
   `<FN1> ZTEXT`. `./ztext2bin` turns it into a binary file on the host.

   Small tests (`jobs/gcdump`, one fresh Muddle 55 per case,
   `<GC-DUMP .X <>>` into memory and `<GC-DUMP .X chan>` + `GC-READ`
   from a file):

   | object            | GC-DUMP                         | GC-READ |
   |-------------------|---------------------------------|---------|
   | `42`              | ok                              | ok, `=?` true |
   | `'(1 2 3)`        | ok (UVECTOR of 13)              | garbage `(17468227571 …`, then `RSUBR-ENTRY-UNLINKED`, `BAD-PNAME` |
   | `"ABC"`           | FATAL ERROR MPV IN GARBAGE COLLECTOR | – |
   | `![1 2 3!]`       | same crash                      | – |
   | `[1 "A" (B)]`     | same crash                      | – |
   | `<IBYTES 8 5>`    | same crash, also after BLOAT + `<GC 0 T>` | – |

   So in Muddle 55, GC-DUMP and GC-READ only work for simple values
   like a number. Strings, vectors and byte vectors crash the GC-DUMP,
   even into memory with no file, and lists don't read back.

   **Muddle 54** (`M='mudsav;mud54'`, built from source) does better:
   `42` and `<IBYTES 8 5>` round-trip (`=?` true). The list, string and
   vector dump without a crash but are not `=?` after GC-READ. The
   UVECTOR fails writing to the file with
   `FATAL ERROR GC-DUMP -- TYPE FIXUP FAILURE`.

   Byte vectors of other sizes in a fresh Muddle 54, dumped to a file
   only (no earlier in-memory dump):

   | bytes  | GC-DUMP to file | GC-READ back |
   |--------|-----------------|--------------|
   | 4000, 4200, 10000, 50000 | ok | ok, `=?` true |
   | 94348 (story size) | ok, 23596 words | hangs (timeout 25 min, also after `<BLOAT 40000>` and in a fresh session) |

   With an in-memory `<GC-DUMP .X <>>` first, 10000 bytes crash in
   `PURPG; BLT` and 94348 give `FATAL ERROR CANT SHARE INFERIOR PAGE`.

   **ZAP on Muddle 54** (`jobs/zap54`): with RRS's ITSPKG
   (`src/rrs/itspkg.urs234`) for `PACKAGE`/`USE`, a `FILE-EXISTS?` on
   ROOT (ITSPKG needs it), `OFFSET` defined as returning its FIX (for
   ZOPS) and SORTEX for `SORT`, the original ZAP gets through both
   passes (94348 bytes, as in Muddle 55). Muddle 54 reads `.5`
   correctly. The real GC-DUMP of the story then crashes in
   `PURPG; 703665>>BLT 1,1777(2)`. A `<GC 0 T>` just before it crashes
   the same way. So the full GC itself fails once ZAP's data is loaded,
   although the same dump works in a fresh Muddle.

   **Cause found and fixed** (§8): a KS10/KA10 difference in Muddle's
   copy-on-write for GC-DUMP. With the patched `M54FIX;TS MUD54`, ZAP and
   ZIP run with the real GC-DUMP/GC-READ.

### ZIP (`jobs/zipz2/run.mud`)

1. **ZAC stub, VERIFY in ZOPS:** as for ZAP.
2. **GC-READ.** The driver redefines it to read the story bytes from
   `Z2 ZIPIN` ("length b1 b2 …", written by `ztext2bin`) number by
   number into a fresh `<BYTES 8>`. This avoids one huge `READ`. ZIP
   itself already uses ITS names: `<L? ,MUDDLE 100>` gives `"Z2 ZIP"`
   and `"Z2 ZSYM"`.
3. **VERIFY handler.** ZIP has no `OP-VERIFY`. The driver installs a
   predicate that succeeds (`$verify` → "Game correct.").
4. **Line end.** ZIP makes LF (the TOPS-20 end of line) the terminal's
   activation character (`<PUT <1 <BACK ,INCHAN>> 6 #LOSE 10>`; Muddle's
   default is ESC = 27). On ITS a typed line ends with CR, and an LF
   never activates (tried ^J, CR and CR LF), so ZIP waits forever. The
   driver changes the *loaded* functions `ZIP` and `ZREP`: every
   `#LOSE 10` becomes `#LOSE 13`. Leave `BREAKS` (LF) alone: Muddle's
   buffer holds `… CR LF`, `READSTRING` stops at the LF, and the CR is a
   word break. (Setting `BREAKS` to CR leaves the LF in front of the
   next command: "I don't know the word '⏎take'".)
5. **Not adapted:** `SAVE`/`RESTORE` in the game use `GC-DUMP`/`GC-READ`
   on `.ZORKSAVE` files.

## 3. Automatic run

```sh
cd /home/rob/project/its/docker
./its.sh build                 # once (or after changing scripts)
./its.sh start && ./its.sh wait
./toolchain.sh                 # = ./toolchain.sh zilch zap zip
```

`toolchain.sh` runs three jobs (§4) and moves the files between them.
Each step can also run alone (`./toolchain.sh zap`) once the previous
step's output exists.

**By default ZAP and ZIP use the real GC-DUMP and GC-READ.** They run on
`M55FIX;TS MUD55`, Muddle 55 with the KS10 fix of §8, made by `m55fix`
if missing. ZILCH and `:pcomp` use the system `:mud55`.

| Step | Job | Runs | Produces |
|---|---|---|---|
| `zilch` | `jobs/zcomp` | `:pcomp` on `ZILCH MUD` (from `compile.its`), then `run.mud` | `out/files/*.zap`; `check.sh` compares them with Infocom's |
| `zap` | `jobs/zap55` | Renames the ZILCH output (§2 ZAP.1), then `run.mud` on `:m55fix;mud55`; ZAP's own GC-DUMP writes `Z2.ZIP` | `out/files/z2.zip@1` (binary GC-DUMP) → `jobs/zip55/z2.zip`; `./gcdump2bin` → `results/zork2-zap.zip`; `z2.zsy@1` → `jobs/zip55/z2.zsym` |
| `zip` | `jobs/zip55` | `run.mud` on `:m55fix;mud55` (ZIP's own GC-READ loads `Z2 ZIP`), typing `input.its` | `out/transcript.txt`: the game, including SAVE and RESTORE |

`TOOLCHAIN_DUMP=text ./toolchain.sh` runs the original route without the
fix, all on the system `:mud55`. There ZAP's story goes through a text
dump (`jobs/zapz2`, `ztext2bin`, `jobs/zipz2`; §2), and the game has no
SAVE/RESTORE.

For each job, `out/transcript.txt` is the complete terminal session.
To play other commands, edit `jobs/zip55/input.its` and run
`./toolchain.sh zip`. Put one command per line. A SAVE or RESTORE name
ends with ESC (`zsave` followed by a literal ESC character), because
Muddle's `READ` reads it. End with `quit` and `y`; an extra `y` does no
harm.

The interpreted ZILCH alone: `ITS_MUDDLE=mud55 ./its.sh run jobs/zorig`.

## 4. The job runner features used here

These are documented in ITS.md §7; here is what the tool chain needs.

- **`JOBDIR/compile.its`:** a list of ITS files (`ZILCH MUD`) that are
  compiled with `:pcomp` (`itspcomp`) after the upload and before
  `run.mud`. `itspcomp` waits until DDT says "Job PCOMP wants the TTY",
  then ends the compiler so its `RECORD` file is closed. Manual use:
  `./its.sh pcomp DIR "FN1 FN2"`.
- **`JOBDIR/input.its`:** lines typed after each prompt (`ITS_PROMPT`,
  default `>` at a line start or after `: `), each ended by `ITS_EOL`
  (default CR).
- **`ITS_ON_ERROR`:** forms typed when Muddle enters an error level.
  `toolchain.sh` uses `<FLOAD "ONERR MUD">`, which prints a backtrace of
  the frames (function and arguments) into the transcript. Keep these
  forms short: ITS loses fast typed input after about 70 characters.
- **End of a run:** `"DONE"` from FLOAD, or `:KILL` when the program
  calls `<QUIT>` (ZAP and ZIP do). Errors and crashes (`FATAL ERROR`,
  `XXX; nnn>>`) end the run early.
- **File names with dots:** a host file `main.z@1` is uploaded as the ITS
  file `MAIN.Z 1`, and downloads come back the same way.
- **`./ztext2bin ZTEXT [STORY] [ZIPIN]`:** converts ZAP's text dump.

## 5. Interactive run (by hand at an ITS terminal)

Use the same files as the jobs. `$` means: press **ESC** (Muddle
evaluates only on ESC).

### 5.1 Upload

Copy the files into the exchange folder and upload them, by tape
(`./its.sh tape put DIR files...`, ITS.md §5a) or by FTP (`./its.sh put`,
as below). Use `name@fn2` for names with a dot (§4):

```sh
X=/home/rob/project/its/xfer
cp jobs/zcomp/*.zil jobs/zcomp/zilch.mud jobs/zcomp/zstr.mud jobs/zcomp/run.mud $X/
./its.sh mkdir zil
cd $X && /home/rob/project/its/docker/its.sh put zil *.zil zilch.mud zstr.mud run.mud
```

### 5.2 Compile ZILCH

```
$ ./its.sh login
:login zil
:pcomp
MUDDLE COMPILER NOW READY.
<FILE-COMPILE "ZILCH MUD">$
...
Running disowned, with record on DSK:ZIL;ZILCH RECORD
Toodle-oo.
:PROCED
*                              (wait about 7 minutes)
Job PCOMP wants the TTY
:job pcomp
:continue
"So you re-owned me, eh?  I'm done anyway."
^Z                             (Ctrl-Z, back to DDT)
:kill
:listf                         (ZILCH NBIN is there; ZILCH RECORD = compiler log)
```

If you log out while it compiles: on the next login, answer
"--Attach Your Detached Tree--" with Space, then `:job pcomp`,
`:continue`, Ctrl-Z, `:kill`.

### 5.3 Run ZILCH

```
:mud55
MUDDLE 55 IN OPERATION.
<FLOAD "RUN MUD">$           (loads ZILCH NBIN, adaptations, <ZILCH "ZORK2">)
...
ZILCH finished in 13.8 seconds."DONE"
<QUIT>$
:listf                       (ACTION ZAP, ..., ZORK2 ZAP, ZORK2D ZAP, ZORK2S ZAP)
```

You can also type the forms of `run.mud` one by one. Interpreted:
`<FLOAD "ZILCH MUD">$` instead of the NBIN.

### 5.4 ZAP

ZAP and ZIP use the real GC-DUMP and GC-READ, so they run on the patched
Muddle 55 `M55FIX;TS MUD55` (§8), not on `:mud55`. Make it once (it stays
on the ITS disk):

```sh
docker exec its m55fix          # checks the three words, patches, :pdump m55fix;ts mud55
```

At the ITS terminal, start it with `:m55fix;mud55` (DDT runs
`M55FIX;TS MUD55`). It reports itself as Muddle 55.

ZAP needs the TOPS-20-derived names (§2 ZAP.1). The simplest way is
`./toolchain.sh zap` once: it leaves the `@1` copies in `jobs/zap55/`.
Then upload that job's files (`zap.mud zops.mud zstr.mud run.mud` and
all `*@1`, including `crufty@1`) and run:

```sh
X=/home/rob/project/its/xfer
mkdir -p $X/zap && cp jobs/zap55/*.mud jobs/zap55/*@1 $X/zap/
./its.sh mkdir zap
cd $X && /home/rob/project/its/docker/its.sh tape put zap zap/*
```

```
:login zap
:m55fix;mud55
MUDDLE 55 IN OPERATION.
<FLOAD "RUN MUD">$
ZAP pass #1 completed in 124 seconds.
ZAP pass #2 completed in 176 seconds.
94348 bytes used.
75 instructions assembled per second.
:KILL                         (ZAP ends with <QUIT>)
```

ZAP's own GC-DUMP wrote the story file `Z2.ZIP 1` and the symbol file
`Z2.ZSY 1`. Fetch them and extract the story on the host:

```sh
./its.sh tape get zap zapout          # -> $X/zapout/z2.zip@1, z2.zsy@1, ...
./gcdump2bin $X/zapout/z2.zip@1 story.zip
```

`gcdump2bin` prints `94348 bytes`. On the unpatched `:mud55` the same
GC-DUMP stops with an MPV or writes a corrupt file (§8.1). The old route
without the fix is a text dump (`jobs/zapz2`, `ztext2bin`; §2).

### 5.5 ZIP: play Zork II

Upload `zip.mud getstr.mud zops.mud zstr.mud` and `getstr@1`, the ZIP
`run.mud` of `jobs/zip55`, ZAP's story as `z2.zip` (→ `Z2 ZIP`) and its
symbol file as `z2.zsym` (→ `Z2 ZSYM`). `./toolchain.sh zap` puts both
into `jobs/zip55/`:

```sh
mkdir -p $X/zip && cp jobs/zip55/*.mud jobs/zip55/getstr@1 jobs/zip55/z2.zip jobs/zip55/z2.zsym $X/zip/
./its.sh mkdir zip
cd $X && /home/rob/project/its/docker/its.sh tape put zip zip/*
```

ZIP's own GC-READ loads `Z2 ZIP`. Then:

```
:login zip
:m55fix;mud55
<FLOAD "RUN MUD">$
ZORK II: The Wizard of Frobozz
...
>take all                     (now plain Return ends a line)
sword: Taken.lamp: Taken.
>south
Narrow Tunnel
...
>save
Name: zsave$                  (type the name, then ESC; no Return)
Ok.
>south
Foot Bridge
...
>restore
Name: zsave$
Ok.
>look
Narrow Tunnel                 (back where you saved, with lamp and sword)
...
>$verify
Verifying game...
Game correct.
>quit
... (Y is affirmative): >y
:KILL
```

SAVE writes `ZSAVE` with GC-DUMP and RESTORE reads it with GC-READ.
Muddle's `READ` reads the name, so it ends with ESC. A Return typed
after the ESC becomes an empty game command ("Beg pardon?"), which does
no harm. `run.mud` makes SAVE and RESTORE work at all (§8.4: ZIP 96
forgets their branch).

## 6. Files

| Path | What |
|---|---|
| `toolchain.sh` | The automatic chain (§3) |
| `gcdump2bin` | ZAP's binary story (GC-DUMP of a `<BYTES 8>`, as fetched by tape) → story file |
| `ztext2bin` | ZAP text dump → binary story file / ZIPIN (`TOOLCHAIN_DUMP=text`) |
| `m55fix`, `m54fix` | Make the GC-DUMP-fixed Muddles `M55FIX;TS MUD55`, `M54FIX;TS MUD54` (in the container, §8) |
| `itspcomp` | Run `:pcomp` on a file and wait for it (in the container) |
| `jobs/zorig/` | Interpreted ZILCH: original `zilch.mud` (= zilch.mud.188), `zstr.mud` (= zstr.mud.2), Zork II r22 ZIL, `run.mud` |
| `jobs/zcomp/` | Same, plus `compile.its` (`ZILCH MUD`), `check.sh`, `onerr.mud` |
| `jobs/zap55/`, `jobs/zip55/` | The default ZAP and ZIP jobs: like `zapz2`/`zipz2`, but with the real GC-DUMP/GC-READ, plus the SAVE/RESTORE fix in ZIP (§8.4) |
| `jobs/zapz2/` | `zap.mud` (= zap.mud.171), `zops.mud` (= zops.mud.18), `zstr.mud`, `crufty.xzap` (Infocom), `run.mud`; the `*@1` files are made by `toolchain.sh` |
| `jobs/zipz2/` | `zip.mud` (= zip.mud.96), `getstr.mud` (= getstr.mud.2; also as `getstr@1`), `zops.mud`, `zstr.mud`, `run.mud`, `input.its`, `z2.zip` (placeholder); `z2.zipin` and `z2.zsym` are made by `toolchain.sh` |
| `results/zork2-zap.zip` | The story file ZAP produced (binary, 94348 bytes) |

The original sources come from
[PDP-10/zil](https://github.com/PDP-10/zil) (`zork.z/`) and Zork II r22
from [eblong.com](https://eblong.com/infocom/sources/zork2-mac-r22.zip),
both via ZILCH-How-to's `origfiles/`. They are converted to LF only.

## 7. Pitfalls found on the way

- **Hung jobs kept running:** on a timeout `itsmdl` sent ^G, which only
  interrupts Muddle. A job hung in a SUBR (GC-READ) stayed alive,
  detached, after logout and took all the emulator's CPU. `itsmdl` now
  sends ^Z (back to DDT) before `:kill`. To find leftovers, log in and
  run `:peek`. To kill one, log in with its user name, attach the
  detached tree with Space, then ^Z and `:kill`.
- **GC-DUMP:** broken on this KS10 in Muddle 54, 55 and 56 for anything
  but plain values (see the table in §2, ZAP item 4). The cause is
  `.MPVA`, which is exact on a KS10 but page-rounded on a KA10. §8 has
  the fix: `m55fix`/`m54fix`. `toolchain.sh` uses it by default.
  Without the fix, use the text dump (`TOOLCHAIN_DUMP=text`).
  Muddle 55 is not built from source: `MUDSAV; TS MUD55` (3/24/1981)
  and its GC overlay `AGC MUD55` (4/25/1980) are original binaries from
  `bin/mudsav` of PDP-10/its, and there is no Muddle 55 source.
  Muddle 54 and 56 are assembled from `src/muds54` and `src/mudsys`.
  GC-DUMP, like an ordinary GC, loads the `AGC` overlay
  (`utilit` → `LODGC`). The year-older overlay is not the cause:
  Muddle 54 and 56, built from source, fail the same way.
- **Fast typed input:** ITS loses input typed faster than it reads
  (about 70 characters). Keep typed forms short and put code into files.
- **FTP:** the ITS SYN queue overflows easily ("TCP: SYN queue full" in
  `./its.sh logs`). Probing it every few seconds keeps it full, so
  `itsftp` probes every 30 s.
- **Listings:** ITS lists names with special characters quoted (`Z2^Q.ZAP`);
  `itsftp` strips the `^Q`.
- **`:pcomp` runs disowned:** its `RECORD` file stays open (FTP `555`)
  until the finished compiler gets the terminal back (§5.2).
- **ZIP output:** `sword: Taken.lamp: Taken.` (no line break between
  objects) is how this ZIP prints multiple objects. ZIL-Tool-Chain
  shows the same.

## 8. Muddle 54 with a fixed GC-DUMP: real GC-DUMP, GC-READ, SAVE/RESTORE

### 8.1 The bug

During GC-DUMP (and PURIFY), Muddle makes its own pages read-only and
copies a page when it is written to ("copy on write", simulated):

- the write into a read-only page raises an MPV interrupt;
- `GCPWRT` (INTERR) reads the faulting address from `.MPVA` and calls
  `%CWINF` (MUDITS);
- `%CWINF` maps the page read-only at a buffer page, gets a fresh page
  for it, and copies the buffer back with `BLT A,1777(B)`, i.e. a whole
  page (2000 words) from the address it was given.

On a **KA10**, ITS rounds `.MPVA` down to the page boundary. On the
**KS10** (KLH10) it is the exact word address (`its/doc/sysdoc/intrup.108`:
"rounded down to a page boundary on KA-10's"). So the BLT starts in the
middle of the page and runs into the next one. That gives the MPV
`PURPG; 703665>>BLT 1,1777(2)` (DDT shows it is the BLT in `%CWINF`), or
data shifted within the page: lists that read back wrong, a GC-READ that
hangs, a full GC after ZAP that crashes. The TENEX branch of the same
handler rounds (`ANDCMI A,1777`); the ITS branch doesn't. Muddle 56
(`src/mudsys/interr.420`) has the same code. Muddle 55 has no source
here, but crashes the same way.

### 8.2 The patch

The source fix is one instruction, `ANDCMI A,1777` after
`.SUSET [.RMPVA,,A]` in `GCPWRT`. It replaces the dead `MOVE A,TSAVA`
(A is reloaded by the `.SUSET` right after it), so no code moves and the
absolute addresses patched by `mud54.init` stay valid:

```
GCPWRT+7   713107/ SOS TSINTR            ; was MOVE A,TSAVA
GCPWRT+10  713110/ .SUSET [.RMPVA,,A]    ; was SOS TSINTR
GCPWRT+11  713111/ ANDCMI A,1777         ; was .SUSET [.RMPVA,,A]
```

The ITS kernel confirms the machine difference (`its/src/system/its.1652`,
`MPVMAS`). On a KA10, `.MPVA` = page number `LSH 10.` ("HIGH BITS ONLY
ON KA"). On a KL10 or KS10 it is `HRRZ UPFW(U)`, the exact address from
the page fail word. On a KA10 the fix is a no-op. The PDP-10/its build
defaults to `EMULATOR=pdp10-ka`, which is why its CI never shows the
bug; KLH10 (KS10) does.

- **`./m54fix`** (in the image) applies exactly these three words with
  DDT to a copy: `:load mudsav;ts mud54`, check, patch,
  `:pdump m54fix;ts mud54`. `MUDSAV;TS MUD54` stays unchanged. Use it
  with `ITS_MUDDLE='m54fix;mud54'`. For Muddle 56 the same patch at
  `GCPWRT+7` (`714047`–`714051`) gave `M56FIX;TS MUD56`, which works too.
  The unpatched `:mdl` hangs in GC-DUMP.
- **Source:** the fix is in `~/project/its.github`, branch
  `muddle-gcdump-mpva` (`src/muds54/interr.349`, `src/mudsys/interr.420`,
  `doc/muddle.md`). The PR text is `~/project/its/PR-muddle-gcdump.md`.
  Both Muddles were rebuilt from the patched source on ITS, in copies
  `M54SRC;`/`M56SRC;`, with `build/muddle.tcl`'s steps. The `MUDSAV;`
  originals were restored afterwards; backups are in `M54ORG;`/`M56ORG;`.
  The rebuilt pure code equals the DDT patch and differs from the CI
  build in exactly those three words. AGC/SGC/SQUOZE are byte-identical.
  The rebuilt binaries run as `:m54src;mud54` and `:m56src;mud56`.
- **Muddle 55:** binary only, same crash
  (`PURPG; 703752>>BLT 1,1777(2)`). The binary has symbols, and its
  `GCPWRT` is the same code, so the same patch applies by symbol:
  - **`./m55fix`** makes `M55FIX;TS MUD55` (`ITS_MUDDLE='m55fix;mud55'`).
    With it, `jobs/zap55` (the Muddle 55 ZAP driver without the text-dump
    replacement) writes the story with the real GC-DUMP.
  - **ZIP:** `jobs/zip55` loads it with the real GC-READ, and
    SAVE/RESTORE work.
  - **PR:** the commit "Muddle 55: apply the GCPWRT .MPVA fix by a DDT
    patch" patches `MUDSAV;TS MUD55` in `build/muddle.tcl` itself, which
    also covers `:pcomp` and the other 55SAVE files.

After each GC, Muddle maps the GC area back in from `MUDSAV;TS MUD54`.
That's harmless for the copies: `GCPWRT` (INTERR) lies below the GC area
(AGCMRK and up).

### 8.3 Results with the patched Muddle 54

| Test (fresh Muddle, GC-DUMP to a file, GC-READ back) | Muddle 54 | patched |
|---|---|---|
| `'(1 2 3)`, `"ABC"`, `[1 "A" (B)]` | read back wrong | `=?` true |
| `![1 2 3!]` | TYPE FIXUP FAILURE | `=?` true |
| `<IBYTES 8 94348>` (story size) | GC-READ hangs | `=?` true |
| In-memory `<GC-DUMP .X <>>` of 94348 bytes | CANT SHARE INFERIOR PAGE | same (not needed) |
| GC-READ after an in-memory GC-DUMP of a vector | — | PDL-OVERFLOW-BUFFER-EXHAUSTED (not needed) |

**ZAP** (`jobs/zap54`, driver without GC-DUMP replacement): both passes,
94348 bytes, then the **real GC-DUMP** writes `Z2.ZIP`. In a fresh
patched Muddle, the **real GC-READ** reads it as `BYTES 94348`. Its
content is byte-identical to the Muddle 55 text-dump story
(`results/zork2-zap.zip`). The symbol file has the same 903 symbols and
values; only symbols with equal values are in a different order (SORTEX
instead of SORT).

**ZIP** (`jobs/zip54`): loads that binary story with the real GC-READ.
Zork II plays, `$verify` → "Game correct.", and **SAVE/RESTORE work**:
SAVE at Narrow Tunnel → `Ok.` (file `ZSAVE. 1`), `south` → Foot Bridge,
RESTORE → `Ok.`, `look` → Narrow Tunnel, the inventory is intact.

```sh
ITS_MUDDLE='m54fix;mud54' ITS_TIMEOUT=1200 ./its.sh run jobs/zap54
cp jobs/zap54/out/files/z2.zip@1 jobs/zip54/z2.zip    # binary story (GC-DUMP)
cp jobs/zap54/out/files/z2.zsy@1 jobs/zip54/z2.zsym   # symbols
ITS_MUDDLE='m54fix;mud54' ITS_PROMPT='(\n|: )>|Name: ' ./its.sh run jobs/zip54
```

### 8.4 What the Muddle 54 drivers supply

Muddle 54 is older than 55 and lacks several things. The drivers
(`jobs/zap54/run.mud`, `jobs/zip54/run.mud`) supply them, never the
sources:

| Missing in Muddle 54 | Driver |
|---|---|
| Package system (`PACKAGE`, `USE`, ...) | RRS's ITSPKG (`its/src/rrs/itspkg.urs234`, as in ZIL-Tool-Chain) |
| `FILE-EXISTS?` (ITSPKG needs it) | Defined on ROOT with `OPEN`/`CLOSE` |
| `OFFSET` (ZOPS accessors) | A FUNCTION per offset: one argument `NTH`, two arguments `PUT`. (A FIX would do for reading, but Muddle 54 applies a FIX only with one argument: `TOO-MANY-ARGUMENTS-SUPPLIED`) |
| `SORT` (library SORTX missing) | `SORTEX` from `sort.mud` |
| `LSH` (ZIP) | `GETBITS`/`PUTBITS`/`BITS` |

ZIP-side fixes, independent of the Muddle version:

- **SAVE/RESTORE:** ZOPS declares them as predicates (`PRED? T`), but ZIP
  96's `OP-SAVE`/`OP-RESTORE` never call `PUTPRED`. The branch byte then
  runs as the next instruction (`ILLEGAL-OPERATION ZIP 0`). The driver
  wraps both with `<PUTPRED T>`. After RESTORE, the restored ZPC is at
  SAVE's branch, so the game continues as if SAVE had just succeeded.
- **SAVE's `Name:`** is read with Muddle's `READ`, so it ends with ESC
  (`zsave` ESC in `input.its`). The CR typed after it reaches ZIP as an
  empty command ("Beg pardon?").
- VERIFY and the CR line end, as in §2.

