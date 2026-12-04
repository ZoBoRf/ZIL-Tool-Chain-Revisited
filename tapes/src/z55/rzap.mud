"Rename the ZILCH output to the names ZAP opens (TOPS-20 NAME.ZAP ->
 ITS FN1 = first 6 characters, FN2 = > = newest numbered version)."
<RENAME "ZORK2 ZAP" TO "Z2.ZAP 1">
<RENAME "ZORK2D ZAP" TO "ZORK2D 1">
<RENAME "DUNGEO ZAP" TO "DUNGEO 1">
<RENAME "SYNTAX ZAP" TO "SYNTAX 1">
<RENAME "MACROS ZAP" TO "MACROS 1">
<RENAME "CLOCK ZAP" TO "CLOCK. 1">
<RENAME "MAIN ZAP" TO "MAIN.Z 1">
<RENAME "PARSER ZAP" TO "PARSER 1">
<RENAME "DEMONS ZAP" TO "DEMONS 1">
<RENAME "VERBS ZAP" TO "VERBS. 1">
<RENAME "ACTION ZAP" TO "ACTION 1">
<RENAME "ZORK2S ZAP" TO "ZORK2S 1">

"Driver for the ORIGINAL ZAP (zap.mud.171, zops.mud.18, zstr.mud.2) on
 the output of the compiled original ZILCH for Zork II r22, PATCHED
 Muddle 55 (MUDSAV;TS MUD55 (has the fix)), with the REAL GC-DUMP.
 The sources are unchanged; the ITS adaptations are made here.

 Input names: ZAP opens TOPS-20 names (ZORK2DAT.ZAP), which ITS reads as
 FN1 = first 6 chars, FN2 = > (newest version): ZORK2D >.  The ZILCH
 output was therefore uploaded as ZORK2D 1, MAIN.Z 1, CLOCK. 1, ...,
 the main file as Z2.ZAP 1 (for <ZAP \"Z2\">).  CRUFTY 1 is Infocom's
 hand-written crufty.xzap (ZILCH only emits .INSERT \"CRUFTY\")."

"1. ZAC holds Muddle-assembler code calling TOPS-20 JSYSes (GTJFN, OPENF)
    to write debug symbols (DTRACE?).  Not usable on ITS: a stub package
    here, and DTRACE? off below."
<PACKAGE "ZAC">
<ENTRY DSOPEN DSCLOSE DSPRINT DSREAD>
<DEFINE DSOPEN ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSOPEN>>
<DEFINE DSCLOSE ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSCLOSE>>
<DEFINE DSPRINT ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSPRINT>>
<DEFINE DSREAD ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSREAD>>
<ENDPACKAGE>

"2. ZOPS (the opcode table) predates VERIFY, used by Zork II r22:
    add it whenever DEFOPS builds the table (ZAP calls it at load time)."
<USE "ZOPS">
<SETG ORIG-DEFOPS ,DEFOPS>
<SETG DEFOPS
      <FUNCTION (ZOPOB!-IZOPS!-ZOPS!-PACKAGE
		 "OPTIONAL" (OPTABLE!-IZOPS!-ZOPS!-PACKAGE <>))
	<ORIG-DEFOPS .ZOPOB!-IZOPS!-ZOPS!-PACKAGE
		     .OPTABLE!-IZOPS!-ZOPS!-PACKAGE>
	<DEFOP!-IZOPS!-ZOPS!-PACKAGE "VERIFY" 189 T <>>>>

"3. GC-DUMP: the real one.  Needs the patched Muddle 55 (MUDSAV;TS MUD55 (has the fix),
    made by m55fix: GCPWRT rounds .MPVA to its page, see TOOLCHAIN.md §8)."
<USE "ZAP">
<SETG DTRACE? <>>

<ZAP "Z2">
