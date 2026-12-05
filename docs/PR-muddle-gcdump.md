> Pull request: [PDP-10/its#2406](https://github.com/PDP-10/its/pull/2406)

Muddle 54/55/56: fix GC-DUMP/GC-READ (and PURIFY) on the KL10 and KS10

## Summary

On a KL10 or KS10, Muddle's `GC-DUMP` crashes with an MPV in `%CWINF`
(`BLT 1,1777(2)`), writes wrong data, or produces a file that `GC-READ`
cannot read back (it hangs). The cause is a KA10/KL10/KS10 difference in
the `.MPVA` user variable, which Muddle's copy-on-write code relies on.
The fix is one instruction in `GCPWRT` (INTERR):

- **Muddle 54 and 56:** in the source, `src/muds54/interr.349` and
  `src/mudsys/interr.420`. It is written so that no code moves.
- **Muddle 55:** binary only, so `build/muddle.tcl` applies the same
  three words to `MUDSAV; TS MUD55` with DDT, then makes the page
  pure again (see [Review](#review-keep-the-page-pure)).

With the fix, on KLH10:

- `GC-DUMP`/`GC-READ` round-trip all the object types tested.
- Infocom's original ZAP writes the Zork II story file with the real
  `GC-DUMP`, and ZIP reads it with the real `GC-READ`.
- ZIP's SAVE and RESTORE work as well.

## Symptoms (KLH10, before the fix)

| Muddle | Test | Result |
|---|---|---|
| 54 | `GC-DUMP` to a file and `GC-READ` of `'(1 2 3)`, `"ABC"`, `[1 "A" (B)]` | Read back, but not `=?` |
| 54 | `![1 2 3!]` to a file | `FATAL ERROR GC-DUMP -- TYPE FIXUP FAILURE` |
| 54 | `<IBYTES 8 94348>` to a file, then `GC-READ` | Dump OK, `GC-READ` hangs, also in a fresh Muddle |
| 54 | `GC-DUMP` after Infocom's ZAP has assembled Zork II, or a `<GC 0 T>` at that point | `PURPG; 703665>>BLT 1,1777(2)` |
| 56 | `[1 "A" (B) ![1 2!] "XYZ"]` to a file | `GC-DUMP` hangs |
| 55 | `"ABC"`, `![1 2 3!]`, `[1 "A" (B)]`, `<IBYTES 8 5>` | `FATAL ERROR MPV IN GARBAGE COLLECTOR` |
| 55 | `'(1 2 3)` to a file and back | Wrong data: `(17468227571 ...`, then `RSUBR-ENTRY-UNLINKED` and `BAD-PNAME` on printing |

DDT shows that the crashing instruction is the `BLT A,1777(B)` in
`%CWINF` (MUDITS).

## Cause

During `GC-DUMP` (and `PURIFY`), Muddle maps its core image read-only
and simulates copy-on-write. A write into such a page gives a pure-write
MPV, which goes to `GCPWRT` (INTERR):

```
GCPWRT:	...
	.SUSET	[.RMPVA,,A]	; address of the MPV
	...
	PUSHJ	P,%CWINF	; GO DO COPY/WRITE
```

`%CWINF` (MUDITS) maps the page at a buffer page, gets a fresh page and
copies the buffer back:

```
	HRLZ	A,(P)		; GET START OF BUFFER
	HRR	A,-1(P)		; GET START OF SOURCE PAGE
	EXCH	B,-1(P)		; GET BEGINNING OF SOURCE PAGE
	BLT	A,1777(B)
```

It expects A to be the **start of the page**. That holds on a KA10, but
not on a KL10 or KS10. ITS sets `.MPVA` in `MPVMAS` (`src/system/its.1652`):

```
MPVMAS:
IFN KA10P,[
	HLRZ T,UPJPC(U)
	LSH T,10.		;HIGH BITS ONLY ON KA
] ;KA10P
IFE KA10P, HRRZ T,UPFW(U)
	HRRM T,IOTLSR(U)
```

- **KA10:** the hardware only provides the page number, so `.MPVA` is
  page-aligned.
- **KL10 and KS10:** `.MPVA` is the right half of the page fail word,
  i.e. the **exact** faulting address.

`doc/sysdoc/intrup.108` documents this: "rounded down to a page boundary
on KA-10's".

On a KL10 or KS10 the BLT therefore starts mid-page and runs up to 1777
words into the next page. If that page is read-only or missing, the
result is the MPV above. Otherwise the page contents end up shifted by
the offset, which gives the wrong data and the hanging `GC-READ`.

Muddle was developed on MIT-DM, a KA10, so this never showed. The
TENEX branch of the same handler (`PWRIT`) already rounds:
`ANDCMI A,1777 ; TO PAGE BOUNDRY`. The ITS branch doesn't.

## Fix

```diff
 	TLZ	A,200
 	MOVEM	A,TSINT		; SVE A
-	MOVE	A,TSAVA
 	SOS	TSINTR
 	.SUSET	[.RMPVA,,A]
+	ANDCMI	A,1777		; TO PAGE BOUNDARY (EXACT ADDRESS ON KL10/KS10)
 	CAML	A,RPURBT	; SKIP IF NOT PURE
```

- **On a KA10 it changes nothing:** `.MPVA` is already page-aligned
  there.
- **It replaces a dead instruction:** `MOVE A,TSAVA` loads A, and the
  next instruction but one, `.SUSET [.RMPVA,,A]`, overwrites it. So the
  instruction count stays the same and nothing after `GCPWRT` moves.
- **Why that matters:** `MUD54 INIT` patches several absolute addresses
  behind INTERR (e.g. `763065/`, and the literals `747756` and
  `737306`). They would have to be changed if code moved.
- **The other uses of A stay correct:** the `CAML A,RPURBT` /
  `CAIL A,HIBOT` checks work on the page address as before.

## Testing

All tests ran on KLH10 (KS10), with the PDP-10/its CI disk image of
commit f2d00b8. Muddle 54 and 56 were rebuilt from the patched sources
on ITS with the same steps as `build/muddle.tcl`: `:xfile mudNN assem`,
`:mudsys;stink`, `:xfile mudNN init`. All modules assembled and linked
without errors (37 for Muddle 54, 34 for Muddle 56). I made the build
in a copy of the source directory and restored the original `MUDSAV;`
files afterwards.

**Binary comparison** (decoded from DUMP tapes, by memory address):

- **Code:** in the pure code (≥ 700000), the rebuilt `TS MUD54` and
  `TS MUD56` differ from the CI-built ones in exactly three words,
  `GCPWRT+7` to `GCPWRT+11`. For Muddle 54 these are `713107`–`713111`;
  for Muddle 56 they are `714047`–`714051`.
- **Data:** the other differences are in impure pages 0, 3, 4 and 7,
  data written during initialisation such as the dump date.
- **Other files:** `AGC MUD54`, `SQUOZE TAB54`, `AGC MUD56`,
  `SGC MUD56` and `SQUOZE TAB56` are byte-identical to the CI-built
  ones.

**Functional tests**, each in a fresh Muddle: `GC-DUMP` to a file, then
`GC-READ`, then `=?`:

| Object | Muddle 54 before → after | Muddle 56 before → after |
|---|---|---|
| `'(1 2 3)` | not `=?` → `T` | – |
| `'(1 (2 "three") [4])` | – → `T` | – |
| `"ABC"` | not `=?` → `T` | – |
| `![1 2 3!]` | TYPE FIXUP FAILURE → `T` | – |
| `[1 "A" (B) ![1 2!] "XYZ"]` (list, string, UVECTOR in a vector) | – → `T` | hangs → `T` |
| `<IBYTES 8 94348>` | `GC-READ` hangs → `T` | – → `T` |

End to end, Infocom's original Zork II tool chain (`zap.mud.171`,
`zip.mud.96`, sources unchanged) ran on the fixed Muddle 54:

- **ZAP:** both passes, then `GC-DUMP` of the 94348-byte story file.
- **GC-READ:** a fresh Muddle reads it back as `BYTES 94348`. The bytes
  are identical to the story ZAP produces when it writes them as text
  instead.
- **ZIP:** loads the story with `GC-READ`, plays Zork II, and `$verify`
  says "Game correct.".
- **SAVE/RESTORE:** ZIP's SAVE is a `GC-DUMP` and RESTORE a `GC-READ` of
  the game state. Saving, moving and restoring brings the game back to
  the saved room with the same inventory.

The docs example in `doc/muddle.md` was recorded with the rebuilt
Muddle 56. Only the command name was changed to `:mdl`.

**Not tested:**

- **KA10 (`pdp10-ka`, the default `EMULATOR`):** by the `MPVMAS` code
  above, the `ANDCMI` is a no-op there. This also explains why the CI
  build never showed the problem.
- **KL10 (`pdp10-kl`):** same `.MPVA` behaviour as the KS10.
- **`PURIFY`:** it uses the same `GCPWRT` path (`NPWRIT`) and should be
  fixed as well.

## Muddle 55

`TS MUD55` exists only as a binary; there is no Muddle 55 source. Before
the fix it crashed the same way on KLH10:

```
PURPG; 703752>>BLT 1,1777(2)
FATAL ERROR MPV IN GARBAGE COLLECTOR
```

The binary has symbols, and its `GCPWRT` and `%CWINF` are instruction
for instruction the same as Muddle 54's, including the dead
`MOVE A,TSAVA` at `GCPWRT+7`. So `build/muddle.tcl` patches it with the
`purify` helper, like the MIDAS 77 patch in `misc.tcl`:

```tcl
purify mud55 "mudsav; ts mud55" {
    respond "*" "gcpwrt+11/"
    respond "CLUNQ+76" "trz a,1777^"
    respond "TSINTR" "\0332q^"
    respond "TSAVA" "\0332q\r"
    respond "\n" ":corblk pure .\r"
    respond "*" ":pdump mudsav; ts mud55\r"
}
```

This is the version after review. The first version, which the tests
below were first run with, typed the three instructions in from
`GCPWRT+7` downwards (`SOS TSINTR`, `.SUSET CLUNQ+76`,
`ANDCMI 1,1777`) and had no `:corblk`.

This runs before the `SYS1; TS MUD55` link, so the later `:mud55` steps
in `muddle.tcl` already use the patched interpreter. `PCOMP`, `ASSEM`,
`ECOMP` and `ZONE 55SAVE` are save files that run on this interpreter,
so they get the fix too.

Tested on our ITS by sending exactly these keystrokes against
`MUDSAV; TS MUD55`:

- **The patch:** `:pdump` keeps the symbol table. A fresh `:load`
  resolves `GCPWRT` (713160) and shows the three new words.
- **GC-DUMP:** `:mud55` round-trips `'(1 2 3)`, `"ABC"`, `![1 2 3!]`,
  `[1 "A" (B) ![1 2!] "XYZ"]` and `<IBYTES 8 94348>` through a file. An
  in-memory `<GC-DUMP .X <>>`, which crashed before, works too.
- **`:pcomp`:** it still compiles.
- **Zork II:** Infocom's ZAP writes the story with the real `GC-DUMP`
  (identical to the Muddle 54 dump except two header words). ZIP loads
  it with `GC-READ`, plays, and SAVE/RESTORE work.
- **Regression:** the whole existing Muddle 55 tool chain ran unchanged
  on the patched interpreter. `:pcomp` compiled `zilch.mud.188`, the
  compiled ZILCH compiled Zork II with the same 10 ZAP files identical
  to Infocom's, ZAP's story was byte-identical to before, and ZIP
  played.

Afterwards I restored the original `MUDSAV; TS MUD55` on the test
system.

## Review: keep the page pure

Lars Brinkhoff reviewed the Muddle 55 patch: *"Modifying this page in
DDT makes it unpure, so needs a `:corblk pure .` to make it pure again
before pdumping. Also, to copy two instructions up, one can use the
`$Q` command of DDT and modify upwards."* Both points are in the fourth
commit, `Muddle 55: keep the patched GCPWRT page pure.`

**Why purity matters.** ITS divides a job's memory into pages of 2000
(octal) words. A *pure* page is read-only and shared by every job that
runs the same program; an *impure* page is a private, writable copy.
Code belongs in pure pages. When DDT deposits into a pure page, ITS
first gives the job a private copy and DDT prints `UNPURE`. `:PDUMP`
records each page's status in the file's page map, so without
`:corblk pure .` the patched page of the interpreter was saved as
impure. Every Muddle 55 job then got its own copy of that page, the
interpreter code on it was writable, and the file was no longer the
original plus three words. Muddle also reads the page map of its own
TS file.

**How the new patch works.** In DDT, `addr/` opens a word and shows it,
Return stores what you typed and closes the word, `^` stores it and
opens the word *above*, and `$Q` / `$2Q` are the last and the
second-to-last value DDT showed. So:

| Step | DDT shows | Typed | Result |
|---|---|---|---|
| `gcpwrt+11/` | `.SUSET CLUNQ+76` | `trz a,1777^` | +11 = `TRZ A,1777`, opens +10 |
| | `SOS TSINTR` | `$2q^` | +10 = the old +11 (`.SUSET`), opens +7 |
| | `MOVE A,TSAVA` | `$2q` Return | +7 = the old +10 (`SOS TSINTR`) |
| | | `:corblk pure .` | the page of `.` (GCPWRT+7) is pure again |

The moved instructions are copied bit for bit instead of typed in again,
so they no longer depend on how DDT prints the literal `[.RMPVA,,A]`
(`CLUNQ+76`). `TRZ A,1777` and `ANDCMI A,1777` both clear the low ten
bits of A.

**Tests on KLH10 (KS10)**, with the original binary from
`bin/mudsav/ts.mud55`:

- **Code:** `GCPWRT` is at 713160, and the patched words 713167–713171
  are all on page 345, so one `:corblk` is enough. The first deposit
  prints `UNPURE`; afterwards +6 to +13 read `MOVEM A,TSINT`,
  `SOS TSINTR`, `.SUSET CLUNQ+76`, `TRZ A,1777`, `CAML A,RPURBT`,
  `CAIL A,HIBOT`.
- **Purity (`:cortyp gcpwrt` after `:load`):**

  | Binary | Page 345 |
  |---|---|
  | original | Pure |
  | first version of the patch | **Impure** |
  | reviewed version | Pure |

- **GC-DUMP/GC-READ** of `[1 "two" (3 4.5) ![6 7!] <ISTRING 20000 !\A>
  <IUVECTOR 5000 17> <IVECTOR 3000 "x">]` through a file, then `=?`:
  original `#FALSE ()` (and a hang on the first try); both patched
  versions `T`.
- **Zork II** with the reviewed binary installed as `MUDSAV; TS MUD55`:
  `:pcomp` of ZILCH, ZILCH, ZAP (94348 bytes, real `GC-DUMP`) and ZIP
  with `$verify` ("Game correct."), SAVE in one session and RESTORE in a
  new one. `Z2 ZIP`, `Z2 ZSYM`, `ZILCH NBIN` and all ZAP files are
  byte-identical to the run with the first version.

## Files

- `src/muds54/interr.349`, `src/mudsys/interr.420`: the fix. The change
  is one line each, so I kept the file names. I can rename them to
  `interr.350` and `interr.421` if you prefer, as CONTRIBUTING.md asks
  for major changes.
- `build/muddle.tcl`: the DDT patch of `MUDSAV; TS MUD55` (separate
  commit, and a fourth one after review).
- `doc/muddle.md`: a short GC-DUMP/GC-READ example and a note on the
  `.MPVA` difference.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
