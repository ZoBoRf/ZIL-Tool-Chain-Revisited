"ZIP opens Z2 ZIP (story) and Z2 ZSYM (symbols); ZAP wrote Z2.ZIP 1, Z2.ZSY 1."
<RENAME "Z2.ZIP 1" TO "Z2 ZIP">
<RENAME "Z2.ZSY 1" TO "Z2 ZSYM">

"Driver for the ORIGINAL ZIP (zip.mud.96, getstr.mud.2, zops.mud.18,
 zstr.mud.2), playing the Zork II story file that the original ZAP wrote with the
 REAL GC-DUMP (jobs/zap55), on Muddle 55 with the GC-DUMP fix (this build: :mud55),
 with the REAL GC-READ.  SAVE/RESTORE use GC-DUMP/GC-READ too.
 The sources are unchanged; the ITS adaptations are made here.

 Files: ZIP itself knows ITS names (<L? ,MUDDLE 100>: \"Z2 ZSYM\",
 \"Z2 ZIP\").  Z2 ZIP = ZAP's story file (Z2.ZIP 1, ZAP's GC-DUMP),
 read with GC-READ; Z2 ZSYM = ZAP's symbol file (Z2.ZSY 1).

 Input: see 5.; type Return (CR) as usual."

"1. ZAC: TOPS-20 assembler code (debug symbols, DTRACE?) - stub."
<PACKAGE "ZAC">
<ENTRY DSOPEN DSCLOSE DSPRINT DSREAD>
<DEFINE DSOPEN ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSOPEN>>
<DEFINE DSCLOSE ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSCLOSE>>
<DEFINE DSPRINT ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSPRINT>>
<DEFINE DSREAD ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSREAD>>
<ENDPACKAGE>

"2. ZOPS predates VERIFY (Zork II r22): add it to the opcode table."
<USE "ZOPS">
<SETG ORIG-DEFOPS ,DEFOPS>
<SETG DEFOPS
      <FUNCTION (ZOPOB!-IZOPS!-ZOPS!-PACKAGE
		 "OPTIONAL" (OPTABLE!-IZOPS!-ZOPS!-PACKAGE <>))
	<ORIG-DEFOPS .ZOPOB!-IZOPS!-ZOPS!-PACKAGE
		     .OPTABLE!-IZOPS!-ZOPS!-PACKAGE>
	<DEFOP!-IZOPS!-ZOPS!-PACKAGE "VERIFY" 189 T <>>>>

"3. GC-READ: the real one.  Needs the GC-DUMP fix (in this build)."
<USE "ZIP">

"4. ZIP has no handler for the VERIFY opcode: a predicate that succeeds."
<OPFUNCT ,<LOOKUP "VERIFY" <GET OPS!-IZIP!-ZIP!-PACKAGE OBLIST>>
	 <FUNCTION () <PUTPRED!-IZIP!-ZIP!-PACKAGE T>>>

"4a. SAVE and RESTORE are predicates in ZOPS (PRED? T), but ZIP 96's
     OP-SAVE/OP-RESTORE never call PUTPRED: the branch byte would be run
     as the next instruction (ILLEGAL-OPERATION ZIP 0).  Wrap them.  After
     RESTORE, ZPC is the saved one, at SAVE's branch: SAVE then succeeds."
<SETG ORIG-OP-SAVE ,OP-SAVE!-IZIP!-ZIP!-PACKAGE>
<SETG ORIG-OP-RESTORE ,OP-RESTORE!-IZIP!-ZIP!-PACKAGE>
<OPFUNCT ,<LOOKUP "SAVE" <GET OPS!-IZIP!-ZIP!-PACKAGE OBLIST>>
	 <FUNCTION () <ORIG-OP-SAVE> <PUTPRED!-IZIP!-ZIP!-PACKAGE T>>>
<OPFUNCT ,<LOOKUP "RESTORE" <GET OPS!-IZIP!-ZIP!-PACKAGE OBLIST>>
	 <FUNCTION () <ORIG-OP-RESTORE> <PUTPRED!-IZIP!-ZIP!-PACKAGE T>>>

"5. Line end.  ZIP makes LF (TOPS-20 end of line) the terminal's
    activation character (<PUT <1 <BACK ,INCHAN>> 6 #LOSE 10>; Muddle's
    default is ESC = 27).  On ITS a line ends with CR (Muddle then has
    CR LF in its buffer), a typed LF never activates, so ZIP would wait
    forever.  Change the loaded code, not the file: every #LOSE 10 in ZIP
    and ZREP becomes #LOSE 13.  READSTRING still stops at BREAKS = LF;
    the CR before it is a word break for ZIP's parser."
<DEFINE SUBST-LOSE (OBJ)
	<COND (<==? .OBJ #LOSE 10> #LOSE 13)
	      (<MEMQ <PRIMTYPE .OBJ> '(LIST VECTOR)>
	       <MAPR <>
		     <FUNCTION (R) <PUT .R 1 <SUBST-LOSE <1 .R>>>>
		     .OBJ>
	       .OBJ)
	      (.OBJ)>>
<SUBST-LOSE ,ZIP!-ZIP!-PACKAGE>
<SUBST-LOSE ,ZREP!-IZIP!-ZIP!-PACKAGE>

<ZIP "Z2">
