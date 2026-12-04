# Magtapes with the native ITS (~/itsnew)

How to back up an ITS directory to a tape file on the host, and how to make
a tape on the host and load it into ITS. This is for the native setup:
`cd ~/itsnew && ./start` in one terminal (the ITS console), and
`TERM=vt100 telnet 192.168.1.100` in another (your ITS session; see
[README §5](../README.md#5-setup-its-new-its-with-the-patches)).
Replace `USER` in the paths below with your user name: KLH10 needs
absolute paths.

## Preparation (once)

```sh
mkdir -p ~/itsnew/tapes
```

- `itstar`, the host-side tool for ITS DUMP tapes, is at
  `~/itsnew/tools/itstar/itstar`. If it is missing, build it with
  `make -C ~/itsnew/tools/itstar` (on link errors, run `make clean` first).
- The emulator runs as root (via sudo in `./start`), so tapes it creates
  belong to root. Use `sudo chown $USER: FILE` afterwards.
- Always give tape paths as absolute paths. The emulator runs in
  `~/itsnew/build/klh10`.

## A. Back up a directory (here Z2;) to a tape

**1. Mount a new, empty tape.** In the `./start` terminal (the ITS console):

- Press **Ctrl-\\**. The emulator stops and shows `KLH10>`. (On a German
  keyboard: **Ctrl-AltGr-\\**, i.e. Ctrl+AltGr+ß.)
- Type:

  ```
  devmount mta0 /home/USER/itsnew/tapes/z2-2026-12-03.tape create
  continue
  ```

  `create` must be on the same line as `devmount`. Without it the emulator
  tries to open an existing file: `Cannot open tape file`.
  `Mount succeeded.` means it worked, and `continue` resumes ITS.

**2. Run DUMP.** In the `st` window, logged in to ITS:

```
:dump
```

DUMP asks questions. The left column is what **DUMP prints**; after the
`→` is what **you type**, followed by Enter. Never type `_`, `FILE=` or
`TAPE NO=` yourself: DUMP answers that with `?`.

```
DUMP prints     you type
_            →  dump
FILE=        →  Z2;* *
FILE=        →  (nothing, just Enter: no more files)
TAPE NO=     →  1
THAT TAPE IS LESS THAN 30 DAYS OLD
 ARE YOU SURE ?  →  Y   (only if it appears; no Enter needed)
```

DUMP keeps a record of the tape numbers it has written. The question
only means that tape number 1 was used recently. That doesn't matter
for tape files on the host.

DUMP writes the files and lists them. When `_` appears again, type `quit`.
DUMP rewinds and unloads the tape by itself.

**3. On the host:** make the tape yours and check its contents.

```sh
sudo chown $USER: ~/itsnew/tapes/z2-2026-12-03.tape
~/itsnew/tools/itstar/itstar -tf ~/itsnew/tapes/z2-2026-12-03.tape
```

You can also unpack the tape on the host. That gives a folder `z2/` with
files like `action.zil`, and text files come out with Unix line endings:

```sh
mkdir -p /tmp/z2x && cd /tmp/z2x && ~/itsnew/tools/itstar/itstar -xf ~/itsnew/tapes/z2-2026-12-03.tape
```

## B. Make a tape on the host and load it into ITS

**1. Make the tape on the host.** The folder name becomes the ITS
directory, and `name.ext` becomes `NAME EXT`. Each name part can have at
most 6 characters.

```sh
mkdir -p ~/itsnew/tapes/src/test
cp hello.mud ~/itsnew/tapes/src/test/           # → TEST;HELLO MUD
cd ~/itsnew/tapes/src && ~/itsnew/tools/itstar/itstar -cf ../test.tape test
~/itsnew/tools/itstar/itstar -tf ../test.tape   # check: TEST;HELLO MUD
```

**2. Mount the tape.** In the console: press **Ctrl-\\**, then type the
following. Leave out `create` here, because the tape already exists.

```
devmount mta0 /home/USER/itsnew/tapes/test.tape
continue
```

**3. Load it.** In `st`:

```
DUMP prints     you type
*            →  :dump
_            →  load crdir      (crdir: create the directory if it doesn't exist)
FILE=        →  TEST;* *
FILE=        →  (nothing, just Enter)
```

DUMP shows `TAPE NO 1 ...` and ends with `E-O-T`. Then type `quit` and
check the result with `:listf test;`.

Note: `load` overwrites files in ITS that have the same name.

## C. Change tapes

In the console, while DUMP isn't working with the tape (it has finished, or you typed `quit`):

1. Press **Ctrl-\\** to get the `KLH10>` prompt.
2. Remove the old tape:

   ```
   devunmount mta0
   ```

   `No tape mounted.` is fine: DUMP already unloaded the tape when it finished.
3. Mount the next tape. Use `create` for a new, empty tape to write to; leave it out
   for an existing tape to read:

   ```
   devmount mta0 /home/USER/itsnew/tapes/backup-2026-12-03.tape create
   continue
   ```

Then run `:dump` again in `st`. Writing several tapes one after another in
one session works (tested 2026-12-03). For *loading* a second tape in the
same session, type `rewind` in DUMP before `load` (see the TM03 error below).

## If something goes wrong

- **`MAG TAPE STATUS TM03 error status decode routine needs to be written`:**
  happens when a second tape is *loaded* (read) in the same ITS session.
  Fix: in DUMP, type `rewind` first, then `load` again (tested 2026-12-03;
  no restart needed). Writing several tapes works without it.
- **`Do you want to retrieve it anyway?`** during `load`: the file on disk
  is newer than the one on tape. `Y` overwrites it, `N` keeps the disk file.
- **`Tape data file ... already exists` with `create`:** that name is
  taken. Pick a new name, or delete the old file first (with `sudo`,
  because it belongs to root).
- **DUMP answers `?`:** the input wasn't a DUMP command. Type only the
  answers (see the tables above); a typo can be deleted with Backspace/Delete.
  `quit` leaves DUMP.
- **Back to the emulator prompt by mistake:** typing `continue` at
  `KLH10>` resumes ITS.
