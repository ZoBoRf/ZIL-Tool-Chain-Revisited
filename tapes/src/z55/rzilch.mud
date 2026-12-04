"Driver for the COMPILED original ZILCH (zilch.mud.188) on Zork II r22, Muddle 55.
 zilch.mud, zstr.mud and the ZIL files are unchanged; the only
 adaptations to ITS are made here, after loading ZILCH."

<SET RECCHN ,OUTCHAN>
<SET ZCHN ,OUTCHAN>

<FLOAD "ZILCH NBIN">   ;"compiled by :pcomp (compile.its) from the original zilch.mud"

"0. SYNONYM uses the \"CALL\" argument indicator (gets the whole form);
    the compiled version is called with the evaluated arguments instead
    (TOO-MANY-ARGUMENTS-SUPPLIED).  Use the original definition interpreted:"
<SETG SYNONYM #FUNCTION (("CALL" FOO)
	<SETG SYNLIST (<PUT .FOO 1 OSYNONYM> !,SYNLIST)>)>

"1. ID-GEN takes the release number from the TOPS-20 file version
    (ZORK2.ZIL.42); ITS file names have none.  Zork II r22 = release 42."
<SETG ID-GEN <FUNCTION (C) <SETG ZORK-VERSION 42>>>

"2. ZILCH 4.5 predates the VERIFY opcode used by V-$VERIFY in Zork II r22."
<ADD-OP VERIFY 0 0 T <>>

<ZILCH "ZORK2">
