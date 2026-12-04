"Driver for the ORIGINAL ZILCH (zilch.mud.188) on Zork II r22, Muddle 54 and 56.
 zilch.mud, zstr.mud and the ZIL files are unchanged."

<SET RECCHN ,OUTCHAN>
<SET ZCHN ,OUTCHAN>

"Muddle 54 has no package system: USE just loads the file, the
 package declarations are no-ops (everything lands in the one oblist)."
<COND (<NOT <GASSIGNED? USE>>
       <SETG PACKAGE <FUNCTION ("TUPLE" T) T>>
       <SETG ENTRY <FUNCTION ("TUPLE" T) T>>
       <SETG RENTRY <FUNCTION ("TUPLE" T) T>>
       <SETG ENDPACKAGE <FUNCTION ("TUPLE" T) T>>
       <SETG USE <FUNCTION ("TUPLE" T)
                   <MAPF <> <FUNCTION (F) <FLOAD .F "MUD">> .T> T>>)>

"SORT: Muddle 54's SORT SUBR wants SORTX from the library, which is
 missing for 54; use SORTEX of the job (sort.mud) instead."
<FLOAD "SORT MUD">
<SETG SORT ,SORTEX>

"NULL is predefined in Muddle 55, not in 54."
<COND (<NOT <GASSIGNED? NULL>> <NEWTYPE NULL LIST> <SETG NULL <CHTYPE <> NULL>>)>

<FLOAD "ZILCH MUD">

<SETG ID-GEN <FUNCTION (C) <SETG ZORK-VERSION 42>>>
<ADD-OP VERIFY 0 0 T <>>

<ZILCH "ZORK2">
