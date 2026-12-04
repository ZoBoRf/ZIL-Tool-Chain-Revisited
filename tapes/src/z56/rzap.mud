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

"0. Muddle 54 has no package system: load RRS's minimal ITSPKG
    (PDP-10/its src/rrs/itspkg.urs234, as in ZoBoRf's ZIL-Tool-Chain)."
"   ITSPKG needs FILE-EXISTS? (Muddle 56 has it, 54 not); on ROOT, since
    ITSPKG's code only sees the IPKG, PKG and ROOT oblists."
<COND (<NOT <GASSIGNED? FILE-EXISTS?!->>
       <SETG FILE-EXISTS?!-
	     <FUNCTION (F "AUX" (C <OPEN "READ" .F>))
		<COND (.C <CLOSE .C> T)>>>)>
<FLOAD "ITSPKG URS234">

"   OFFSET (ZOPS: <SETG OPCODE <OFFSET 1 OP>>) is not in Muddle 54.  An
    OFFSET n applies like the FIX n (<OPCODE .X> = <1 .X>, and
    <OPCODE .X V> = <1 .X V> puts), so a FIX will do."
<COND (<NOT <GASSIGNED? OFFSET!->>
       <SETG OFFSET!- <FUNCTION (N "OPTIONAL" T) .N>>)>

"   SORT (used for the symbol table): the SUBR wants the missing SORTX."
<FLOAD "SORT MUD">
<SETG SORT ,SORTEX>

"1. ZAC stub (TOPS-20 JSYS code for debug symbols); DTRACE? off below."
<PACKAGE "ZAC">
<ENTRY DSOPEN DSCLOSE DSPRINT DSREAD>
<DEFINE DSOPEN ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSOPEN>>
<DEFINE DSCLOSE ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSCLOSE>>
<DEFINE DSPRINT ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSPRINT>>
<DEFINE DSREAD ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSREAD>>
<ENDPACKAGE>

"2. VERIFY opcode, added whenever DEFOPS builds the table."
<USE "ZOPS">
<SETG ORIG-DEFOPS ,DEFOPS>
<SETG DEFOPS
      <FUNCTION (ZOPOB!-IZOPS!-ZOPS!-PACKAGE
		 "OPTIONAL" (OPTABLE!-IZOPS!-ZOPS!-PACKAGE <>))
	<ORIG-DEFOPS .ZOPOB!-IZOPS!-ZOPS!-PACKAGE
		     .OPTABLE!-IZOPS!-ZOPS!-PACKAGE>
	<DEFOP!-IZOPS!-ZOPS!-PACKAGE "VERIFY" 189 T <>>>>

"3. GC-DUMP: the real one.  Needs a Muddle with the GC-DUMP fix (this build has it:
    GCPWRT rounds the .MPVA address to its page, see TOOLCHAIN.md §8)."
<USE "ZAP">
<SETG DTRACE? <>>

"4. Muddle 56 reads the number .5 in ZAP (zap.mud line 1000,
    <FIX <+ .5 ...>>) as <LVAL 5>, the value of an atom named 5
    (UNBOUND-VARIABLE \\5!-IZAP after pass 2).  Interpreted Muddle binds
    locals dynamically: bind that atom to 0.5 around the call."
<PROG ((\5!-IZAP!-ZAP!-PACKAGE 0.5)) <ZAP "Z2">>
