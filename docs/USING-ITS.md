# Using ITS and DDT: references and terminal setup

Pointers for newcomers to ITS, plus the author's terminal setup: the
login file and an `st` with cursor keys that work in ITS Emacs. Part of
[ZIL-Tool-Chain-Revisited](../README.md).

## Contents

1. [Where to learn ITS and DDT](#1-where-to-learn-its-and-ddt)
2. [Directories and disk space](#2-directories-and-disk-space)
3. [The login file](#3-the-login-file)
4. [`st` with cursor keys for Emacs](#4-st-with-cursor-keys-for-emacs)

## 1. Where to learn ITS and DDT

DDT is ITS's command shell. You type `:` commands (`:login`, `:listf`,
`:mdl`), control characters (`^F`, `^Z`) and ESC (shown as `$`). These
pages are a good start:

- **[Obsolescence Guaranteed](https://obsolescenceguaranteed.blogspot.com/)**,
  the blog of the makers of the PiDP-10: an introduction to using ITS,
  for newcomers.
- **[DDT cheat sheet for Unix users](https://github.com/PDP-10/its/blob/master/doc/DDT.md)**
  (`doc/DDT.md` in PDP-10/its): Unix commands and their DDT
  equivalents, for example `ls` = `^F` or `:listf`, `ls -l` = `:lf`,
  `cd dir` = `:cwd dir`, `mv f1 f2` = `:rename f1,f2`. Type `^Z` first to
  get a DDT prompt on a new connection.
- **[Listing files and directories](https://groups.google.com/g/pidp-10/c/mUAUlmt7xPw/m/rV7mn77bAAAJ)**
  (thread "ITS questions" in the PiDP-10 group, answer by Eric Swenson):
  - `dsk^F` lists your current directory without changing it (`^F` =
    Ctrl-F).
  - `:listf dsk:z55;` lists one directory.
  - `:print dsk:m.f.d. (file)` (or `:prufd`) lists **all directories**
    on the disk. It prints the master file directory.

## 2. Directories and disk space

On ITS you work with the system through DDT, the debugger that also
serves as the command shell.

### 2.1 List all directories

ITS has a flat file system without subdirectories. Every user or system
area is a top-level directory (a User File Directory, UFD), and all of
them are registered in the Master File Directory (MFD). To list all
directories on the disk (`DSK:`), print the special file
`M.F.D. (FILE)`:

- **DDT's print command:** type `^R DSK:M.F.D. (FILE)` (press Ctrl+R,
  then type the file name).
- **The colon command:** type `:PRINT DSK:M.F.D. (FILE)` and press
  Return.
- **`:PRUFD`** prints the same list.

To see the files of one directory, use `:LISTF SYS;` or, in DDT,
`SYS^F` (the directory name, then Ctrl+F). Ctrl+F alone lists your
current directory.

### 2.2 Show free space on the disk

Depending on whether you want a quick check or a full breakdown:

- **Quick check, any directory listing:** the header of every listing
  (`^F`, `:LISTF`) shows the free blocks on each mounted disk pack, for
  example `FREE BLOCKS #0=5394`.
- **Disk usage:** `:DSKUSE` shows the statistics of your own directory,
  `:DSKUSE NAME` those of another one. `:DSKUSE $` gives a summary of the
  whole disk system, and `:DSKUSE #` a detailed one, which takes longer.
  `:DSKUSE *` shows a table of all directories.
- **System monitor:** `:PEEK` shows the system status live. Press `C`
  for the disk channel display. Its header shows the free blocks for
  each pack. `?` lists all display modes, and `Q` quits.

## 3. The login file

When you log in, DDT runs the commands in `NAME; NAME LOGIN` if that
file exists. The author's [`ROB; ROB LOGIN`](../config/rob.login) has
one line:

```
:tctyp aaa page=25 width=79 scroll
```

It tells ITS the terminal's type and size, and switches on scroll
mode. `aaa` is the type to use for a VT100 (see the DDT cheat sheet:
`TERM=vt100` = `:tctyp aaa`). The size is 25 lines of 79 columns, and
scroll mode is on, so the 80x25 window scrolls like a normal
terminal. The size matches the `st` window below.

Log in as another user (one without a login file) when you run scripts
that wait for DDT's prompts. The login file changes the terminal
output, and an `expect` script can then miss a prompt.

## 4. `st` with cursor keys for Emacs

The author connects with [suckless `st`](https://st.suckless.org/)
0.8.2, 80x25, font Liberation Mono 18:

```sh
st -g 80x25 -t ITS -f "Liberation Mono:pixelsize=18:antialias=true:autohint=true" \
   -e sh -c 'TERM=vt100 exec telnet 192.168.1.100'
```

ITS Emacs doesn't understand the VT100 escape sequences that cursor
keys normally send. Instead, Emacs moves with control keys: `^P` up,
`^N` down, `^B` left, `^F` right. So in this `st` the cursor keys send
exactly those characters. The change is in `config.h`
([config/st-cursor-keys.diff](../config/st-cursor-keys.diff)):

| Key | Normally sends | Sends here |
|---|---|---|
| Up | `ESC [ A` / `ESC O A` | `^P` (`\020`) |
| Down | `ESC [ B` / `ESC O B` | `^N` (`\016`) |
| Left | `ESC [ D` / `ESC O D` | `^B` (`\002`) |
| Right | `ESC [ C` / `ESC O C` | `^F` (`\006`) |

Outside Emacs the keys keep these meanings: Right at the DDT prompt is
`^F`, a directory listing.

The author's `st` with these extensions is published on GitHub:
[ZoBoRf/st, branch `master-rob`](https://github.com/ZoBoRf/st/tree/master-rob).
It is current upstream `st` (0.9.3) with this `config.h` and the
launcher scripts `go.sh` and `goshell.sh`.
