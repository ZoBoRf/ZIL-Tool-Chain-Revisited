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
  three words to `MUDSAV; TS MUD55` with DDT.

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
    respond "*" "gcpwrt+7/"
    respond "TSAVA" "SOS TSINTR\n"
    respond "GCPWRT+10/" ".SUSET CLUNQ+76\n"
    respond "GCPWRT+11/" "ANDCMI 1,1777\r"
    respond "\n" ":pdump mudsav; ts mud55\r"
}
```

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

## Files

- `src/muds54/interr.349`, `src/mudsys/interr.420`: the fix. The change
  is one line each, so I kept the file names. I can rename them to
  `interr.350` and `interr.421` if you prefer, as CONTRIBUTING.md asks
  for major changes.
- `build/muddle.tcl`: the DDT patch of `MUDSAV; TS MUD55` (separate
  commit).
- `doc/muddle.md`: a short GC-DUMP/GC-READ example and a note on the
  `.MPVA` difference.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
