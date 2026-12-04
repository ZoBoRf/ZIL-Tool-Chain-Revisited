"ZIP opens Z2 ZIP (story) and Z2 ZSYM (symbols); ZAP wrote Z2.ZIP 1, Z2.ZSY 1."
<RENAME "Z2.ZIP 1" TO "Z2 ZIP">
<RENAME "Z2.ZSY 1" TO "Z2 ZSYM">

"0. Muddle 54: RRS's ITSPKG for PACKAGE/USE (needs FILE-EXISTS? on
    ROOT), OFFSET for ZOPS (a FIX does the same)."
<COND (<NOT <GASSIGNED? FILE-EXISTS?!->>
       <SETG FILE-EXISTS?!-
	     <FUNCTION (F "AUX" (C <OPEN "READ" .F>))
		<COND (.C <CLOSE .C> T)>>>)>
<FLOAD "ITSPKG URS234">
"   OFFSET n: <ACC .X> = <NTH .X n>, <ACC .X V> = <PUT .X n .V>.  Muddle 54
    applies a FIX only with one argument, so build a FUNCTION per offset."
<COND (<NOT <GASSIGNED? OFFSET!->>
       <SETG OFFSET!-
	     <FUNCTION (N "OPTIONAL" T)
		<CHTYPE ('(S "OPTIONAL" V)
			 <FORM COND
			       (<FORM ASSIGNED? V>
				<FORM PUT <FORM LVAL S> .N <FORM LVAL V>>)
			       (<FORM NTH <FORM LVAL S> .N>)>)
			FUNCTION>>>)>

"   LSH (logical shift, not in Muddle 54), from GETBITS/PUTBITS."
<COND (<NOT <GASSIGNED? LSH!->>
       <SETG LSH!-
	     <FUNCTION (X N)
		<COND (<0? .N> .X)
		      (<OR <G=? .N 36> <L=? .N -36>> <CHTYPE 0 WORD>)
		      (<G? .N 0>
		       <PUTBITS <CHTYPE 0 WORD> <BITS <- 36 .N> .N>
				<GETBITS .X <BITS <- 36 .N> 0>>>)
		      (<GETBITS .X <BITS <+ 36 .N> <- .N>>>)>>>)>
<PRINT [LSH-TEST <LSH 1 3> <LSH 8 -3> <LSH -1 -30> <LSH 5 33>]>

"1. ZAC: TOPS-20 assembler code (debug symbols) - stub."
<PACKAGE "ZAC">
<ENTRY DSOPEN DSCLOSE DSPRINT DSREAD>
<DEFINE DSOPEN ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSOPEN>>
<DEFINE DSCLOSE ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSCLOSE>>
<DEFINE DSPRINT ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSPRINT>>
<DEFINE DSREAD ("TUPLE" X) <ERROR ZAC-NEEDS-TOPS-20!-ERRORS DSREAD>>
<ENDPACKAGE>

"2. VERIFY opcode in the opcode table."
<USE "ZOPS">
<SETG ORIG-DEFOPS ,DEFOPS>
<SETG DEFOPS
      <FUNCTION (ZOPOB!-IZOPS!-ZOPS!-PACKAGE
		 "OPTIONAL" (OPTABLE!-IZOPS!-ZOPS!-PACKAGE <>))
	<ORIG-DEFOPS .ZOPOB!-IZOPS!-ZOPS!-PACKAGE
		     .OPTABLE!-IZOPS!-ZOPS!-PACKAGE>
	<DEFOP!-IZOPS!-ZOPS!-PACKAGE "VERIFY" 189 T <>>>>

"3. GC-READ: the real one."
<USE "ZIP">

"4. VERIFY handler: a predicate that succeeds."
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

"5. Line end: every #LOSE 10 (LF activates) in ZIP and ZREP -> #LOSE 13."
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
