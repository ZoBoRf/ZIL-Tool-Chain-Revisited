# Zork II on Muddle 55, played by Claude through a terminal you can watch

On 2026-12-04 Claude built Zork II on the native ~/itsnew ITS with ZILCH, ZAP
and ZIP on Muddle 55, following steps 1.2 to 1.7 of
[ZILCH-on-ALL.md](ZILCH-on-ALL.md). Claude then played the game to the end:
**400 of 400 points in 480 moves, rank "Superior Adventurer"**. Claude read
every screen and typed every command into a live telnet session. You could
watch the session in an `st` window while it happened.

The complete terminal output is in
[WALKTHROUGH-Zork2-MDL55-LOG.md](WALKTHROUGH-Zork2-MDL55-LOG.md). This file
explains how the setup works, how the build went, the route through the game,
and which hints were used.

## Contents

1. [Result](#1-result)
2. [The setup: tmux instead of an MCP server](#2-the-setup-tmux-instead-of-an-mcp-server)
3. [How to watch](#3-how-to-watch)
4. [The helper `zk`](#4-the-helper-zk)
5. [Problems we hit, and their fixes](#5-problems-we-hit-and-their-fixes)
6. [The build: steps 1.1 to 1.7](#6-the-build-steps-11-to-17)
7. [The game, stage by stage](#7-the-game-stage-by-stage)
8. [Hints used](#8-hints-used)
9. [Files](#9-files)
10. [Doing it again](#10-doing-it-again)

---

## 1. Result

| | |
|---|---|
| ITS | native ~/itsnew (branch `muddle-gcdump-mpva`, KLH10), terminal TTY 11 |
| ITS user / directory | `Z55` / `Z55;` (created from `~/itsnew/tapes/zil55.tape`) |
| Muddle | 55 (`:mud55`), ZILCH compiled with `:pcomp` |
| Game | Zork II r22 sources, release 42 (set by `RZILCH MUD`) |
| Score | 400 / 400, 480 moves, "Superior Adventurer" |
| Restores | 2 (each to get out of a dead end, see [7.4](#74-dead-end-1-the-princess) and [7.8](#78-dead-end-2-ferment-in-the-balloon)) |
| Saves left in `Z55;` | `ZS1` to `ZS10` |
| Wall-clock | about 2 hours, of which about 15 minutes were the compiles |

Build timings compared with the guide:

| Step | Guide (2026-12-03) | This run |
|---|---|---|
| `:pcomp` of ZILCH | about 7½ min | 6½ min (`ZILCH RECORD` 14:29:38, `ZILCH NBIN` 14:36:14) |
| ZILCH | 13.65 s | 13.32 s |
| ZAP pass 1 / pass 2 | 129 s / 181 s | 127 s / 178 s |
| Story file | 94348 bytes | 94348 bytes |

---

## 2. The setup: tmux instead of an MCP server

The question was whether we needed a small MCP server so that Claude could
"sit at the terminal". We didn't. Claude can only run separate shell
commands, and none of them can stay connected to telnet. So the telnet
connection has to live somewhere that outlasts each command. A **tmux
session** does exactly that:

```
 Claude (Bash tool)                 tmux session "zork" (80x25)               ITS
 ──────────────────                 ───────────────────────────               ───
 zk g "north"  ── send-keys ──────▶  TERM=vt100 telnet 192.168.1.100 ──────▶  TTY 11
               ◀─ capture-pane ───   (keeps running between commands)  ◀────  DDT / Muddle / ZIP
               ◀─ session.log  ───   pipe-pane copies all output to a file
                                         ▲
 you:  tmux attach -r -t zork  ──────────┘  (second client, read-only)
```

- `tmux send-keys` types into the session.
- `tmux capture-pane` reads the current screen.
- `tmux pipe-pane` copies all output to `zplay/session.log`. The helper uses
  this file to show only the text a command produced, and it became the
  [LOG](WALKTHROUGH-Zork2-MDL55-LOG.md).
- Any number of clients can attach to a tmux session. You attach a second,
  read-only one and see the same screen as Claude, live.

Ready-made tmux MCP servers exist, for example
[tmux-mcp](https://raw.githubusercontent.com/fr1sk/tmux-mcp/HEAD/README.md),
[tmux-mcp-server](https://lobehub.com/ar/mcp/porkbutts-tmux-mcp-server),
[mcp-tmux](https://raw.githubusercontent.com/k8ika0s/mcp-tmux/HEAD/README.md)
and [t-pane](https://mcpservers.org/en/servers/cni-locates-rumen/t-pane).
They offer the same send-keys and capture-pane operations, and would have
added a dependency without adding a capability. What a game on ITS needs
(type slowly, wait for the prompt, return only the new text) is easier to
build into one small shell script. Other routes didn't fit: the host has no
`expect` (the other scripts here run it inside the container), and Python
3.13 has dropped `telnetlib`.

What's needed, all present on the host: `tmux`, `telnet`, `bash`, and the
running native ITS (`cd ~/itsnew && ./start`).

---

## 3. How to watch

Start this once Claude has opened the session (`zk start`):

```sh
tools/zplay/watch.sh        # st window (80x25, like the telnet terminal), read-only
tools/zplay/watch.sh rw     # same, but you can type too
```

Or, in any terminal (for example the VS Code terminal):

```sh
tmux attach -r -t zork              # -r = read-only
```

`Ctrl-b d` detaches. The session and the game keep running.

`watch.sh` opens `st` with the same geometry and font as the author's telnet terminal (suckless `st`)
(80x25, Liberation Mono 18), with `tmux attach` in place of telnet. The
session runs with the status bar off and `window-size manual`, so your window
is exactly the 80x25 ITS terminal, and attaching doesn't resize what Claude
sees.

What you see: the ITS screen as if someone were typing at it. Characters
arrive one at a time, about 60 ms apart. This is deliberate (see
[section 5](#5-problems-we-hit-and-their-fixes)), and it makes the session
easy to follow. Read-only mode matters because anything you type in `rw`
mode lands in the same input stream as Claude's commands.

---

## 4. The helper `zk`

[zplay/zk](../tools/zplay/zk) is a bash script of about 80 lines. Each subcommand is
one step:

| Command | Does |
|---|---|
| `zk start` | Creates tmux session `zork` (80x25, status off, history 50000), runs `TERM=vt100 telnet 192.168.1.100`, starts `pipe-pane` to `zplay/session.log`, and shows the login banner. |
| `zk s "TEXT" [T]` | Types TEXT slowly, presses Return, waits until the screen has been still for 1.5 s (at most T s, default 20), and prints the screen. For DDT and DUMP. |
| `zk t 'TEXT\e' [T]` | The same without Return. For Muddle forms, which end with ESC (`\e` in TEXT). |
| `zk k KEY… [T]` | Sends tmux key names (`C-z`, `Escape`, `Space`, `Enter`). |
| `zk g "cmd1" "cmd2" …` | **Game mode.** For each command: type it, press Return, wait until the output ends in a prompt (`>`, `Name: ` or `*`) and has stopped growing for 0.8 s (at most 90 s), then print **only the new output**, read from `session.log`. |
| `zk w [T]` / `zk screen` | Wait until quiet, then show the screen / show it now. |
| `zk stop` | Kills the session. |

Details that matter on ITS:

- **Slow typing.** One `send-keys -l` per character with a 60 ms pause
  (`ZK_DELAY` changes it). ITS loses input that arrives in a burst; the
  guide warns about pasting more than about 70 characters, and `itssess`
  types at 80 ms per character.
- **`;` is escaped as `\;`**, because tmux would read a lone `;` argument as
  its own command separator.
- **`\e` becomes a real ESC key** (`send-keys Escape`), which Muddle needs
  to evaluate a form.
- **Game mode reads the log, not the screen.** A long answer can scroll part
  of itself off the 25-line screen, but the log has all of it. The ANSI
  escapes, CR and NUL are stripped before printing.

There are two small helpers next to it:

- [zplay/retry.sh](../tools/zplay/retry.sh) `DIR TARGET N`: tries a direction out
  of the spinning Carousel Room until it reaches TARGET. Each wrong room is
  undone with its known way back (Marble Hall → south, Cobwebby Corridor →
  northeast, Cool Room → southeast, Path Near Stream → southwest,
  Topiary → west). On an unknown room it stops and shows the output.
- [zplay/make-log.py](../tools/zplay/make-log.py) turns `session.log` into the
  [LOG](WALKTHROUGH-Zork2-MDL55-LOG.md) file.

To wait for long jobs (`:pcomp`, ZILCH, ZAP, the ZIP load), Claude ran a
shell loop that checks the screen every 5 to 10 s for the line that marks
the end:

```sh
until tmux capture-pane -p -t zork | grep -q "wants the TTY"; do sleep 10; done
```

---

## 5. Problems we hit, and their fixes

| Problem | Seen as | Fix |
|---|---|---|
| tmux swallowed `;` | `:listf z55` and `FILE=Z55* *`: DUMP loaded nothing | `zk` sends `\;`. |
| Second tape read in the same ITS session | DUMP `load` reported `E-O-T` and loaded nothing (the tape had already been read once, and that first read was wasted on the lost `;`) | `rewind` in DUMP, then `load crdir` (see [TAPES.md](TAPES.md)). |
| Typing during output | `quit:listf z E-O-T` in the log: `quit` was typed while DUMP was still writing | Harmless here. Game mode now waits for the prompt. |
| `:login` after `:logout` was lost | "Console 11 Free", then no echo | `Ctrl-Z` (`zk k C-z`) gives a new DDT, then log in. |
| First version of game mode answered too early | `take all` printed `sword:`, paused over 1.5 s, and the next command was typed in the middle | Wait for a prompt at the end of the output plus 0.8 s of silence, instead of a quiet screen. |
| Session closed at the end | `Message from GUNNER … You will be logged out in five minutes if your idleness continues.` then `Connection closed by foreign host.` | Expected: ITS's idle watcher. The tmux session ends with telnet. Run `zk start` again for a new one. |

---

## 6. The build: steps 1.1 to 1.7

**1.1 Mount the tape.** This step is done at the emulator console, which
Claude can't reach, so you did it: Ctrl-\\ in the `./start` window, then
`devmount mta0 /home/USER/itsnew/tapes/zil55.tape` and `continue`.

Everything after that went through `zk`:

```sh
zk start
zk s ":login z55"                  # DB: Z55; Z55 MAIL - NON-EXISTENT DIRECTORY
zk s ":dump"
zk s "rewind"                      # needed here, see section 5
zk s "load crdir"
zk s "Z55;* *"
zk s "" 90                         # empty FILE= line: start; TAPE NO 1 ... E-O-T
zk s "quit"
zk s ":listf z55;"                 # 22 files, as in the guide
zk s ":logout";  zk k C-z;  zk s ":login z55"          # 1.3
zk s ":pcomp" 90
zk t '<FILE-COMPILE "ZILCH MUD">\e'                    # 1.4, runs disowned
#   ... wait for "Job PCOMP wants the TTY" (6.5 min)
zk s ":job pcomp";  zk s ":continue";  zk k C-z;  zk s ":kill"
zk s ":mud55";  zk t '<FLOAD "RZILCH MUD">\e'          # 1.5
#   ... wait for "DONE"
zk t '<QUIT>\e'
zk s ":mud55";  zk t '<FLOAD "RZAP MUD">\e'            # 1.6
#   ... wait for ":KILL" (ZAP ends Muddle itself)
zk s ":mud55";  zk t '<FLOAD "RZIP MUD">\e'            # 1.7
#   ... wait for the first ">" prompt; the story loads with GC-READ
```

The output matches the guide line for line, apart from times and dates
(LOG sections 1 to 5). SAVE and RESTORE worked as described in 1.7: type
`save`, then the name, ESC and Return. With `zk` that is:

```sh
zk g "save";  zk t 'zs1\e' 30;  zk g ""      # the "" is the Return → "Beg pardon?"
```

---

## 7. The game, stage by stage

The commands below are the ones actually typed, in order, on the path that
won. The two dead ends are listed too, because they show what to avoid. All
output is in the [LOG](WALKTHROUGH-Zork2-MDL55-LOG.md); section numbers here
match its sections 6.1 to 6.13.

### 7.1 Barrow, gazebo, teapot, Carousel Room

```
take all, south, south, southwest, turn on lamp, south          (Dark Tunnel)
southeast, enter gazebo, take all        (matchbook, teapot, place mat, newspaper, letter opener)
exit, north, northeast, fill teapot with water                   (Shallow Ford)
south, southwest, southwest                                       (Carousel Room)
save ZS1
```

Walters' walkthrough says "go north and NE to Shallow Ford". From the garden
that is north to the Dark Tunnel, then northeast.

### 7.2 Riddle Room, well, cakes, robot, red sphere, pearls

```
drop sword, matchbook, mat, newspaper, letter opener
southeast  … repeated until Riddle Room          (8 tries; zplay/retry.sh)
say "well", east (Pearl Room), east (Circular Room)
get in bucket, pour water into bucket, get out of bucket, east   (Tea Room)
take green cake, take red cake, take blue cake, eat green cake, east   (Pool Room)
throw red cake into pool, take candies, west, eat blue cake
northwest (Low Room), read paper, tell robot "go east", east (Machine Room)
tell robot "push triangular button"        (stops the carousel)
tell robot "go south", south (Dingy Closet), take sphere       → cage
tell robot "lift cage", take sphere
north, then west/southeast until the Tea Room   (Low Room is magnetic; 3 tries)
west, get in bucket, fill teapot with water      (bucket descends)
get out of bucket, west, take necklace, west, down     (Carousel Room)
save ZS2
```

On the way the string was picked up in the Cobwebby Corridor, and the brick
was seen in the Marble Hall.

### 7.3 Violin, Guarded Room, to the dragon

```
open box, take violin, southwest, southwest              (Guarded Room)
drop violin, necklace, sphere, candy, teapot, string
north, northeast, take sword, northwest, north, north    (Dragon Room)
save ZS3
```

### 7.4 Dead end 1: the princess

The dragon died as described (attack, south, attack, south, attack, west
into the Ice Room). The princess woke and walked off while Claude was taking
the statuette. Claude didn't follow her and went to the gazebo by another
route. She arrived there first, and when the unicorn came there was nobody
to hand the gold key to: the rose lay in the gazebo, and the key was gone
for good. The key is a treasure, and it opens the lizard's door, so the game
could no longer be won. **Restore ZS3.**

### 7.5 Dragon, princess, gold key

```
attack dragon with sword, south (Stone Bridge), attack dragon with sword,
south (Cool Room), attack dragon with sword, west (Ice Room)   → dragon drowns
east, drop sword, north, north, north (Dragon Lair), open chest, take statuette
south, east, east, down, south        (step by step after her: Dragon Room,
                                       End of Ledge, Ledge in Ravine, Deep Ford,
                                       Marble Hall)
take brick                 (she opens the secret passage east)
east, wait, east (Formal Garden), north, wait, enter gazebo, wait, wait
                           → unicorn; she hands over the gold key and a rose
save ZS4
```

Rule (from the source, see [section 8](#8-hints-used)): stay in her room
until she leaves, then go the way the message names, one step at a time.

### 7.6 Bank of Zork

```
exit, north, southwest, southwest (Carousel), drop rose, key, statuette, brick
northwest, north, north, west (Fresco Room), west (Bank Entrance)
northwest, west (Safety Depository), south, take portrait, north, drop portrait
walk through curtain (Small Room), walk through south wall,
walk through curtain (Vault), take bills, walk through north wall, drop bills
west, west, take portrait, take bills, walk through curtain (West Viewing Room)
south, east, east  → Dragon Room, south, south, southeast (Carousel)
take key, take statuette, southwest, southwest, drop all four treasures
north, northeast
save ZS5
```

(One `east` too many led to the End of Ledge; `north` returns to the Dragon
Room.)

### 7.7 Tiny Room and Dreary Room, blue sphere, balloon supplies

```
take mat, take letter opener, north, north (Deep Ford), up, up (Tiny Room)
put mat under door, move lid, put letter opener in keyhole, pull mat,
take key, take letter opener, unlock door with key, open door, north,
take sphere, drop key, drop letter opener
south, down, down, south, south (Carousel)
take brick, take newspaper, take matchbook, southwest, southwest,
drop sphere, take string, north, northeast
save ZS6
```

The lamp announced "a bit dimmer" here. From the source that leaves about
300 turns, enough for the rest if no turns are wasted. From then on the lamp
went off in lit places when it wasn't needed.

### 7.8 Dead end 2: Ferment in the balloon

In the balloon the Wizard cast "F…" and "You begin to feel lightheaded".
The source's spell table identifies that as **Ferment**: every WALK goes in
a random direction. `land` is a WALK, so Claude landed on the Narrow Ledge
without the balloon (and without tying it), and the balloon floated off.
**Restore ZS6.**

### 7.9 Balloon: crown, coin, stamp, ruby

```
northwest, west, west, south (Volcano Bottom)
get in basket, open receptacle, put newspaper in receptacle,
light match, light newspaper with match
wait ×4  (Volcano Core, Near Small Ledge, by Viewing Ledge, Near Wide Ledge)
land, tie wire to hook        → the Wizard casts Float: you rise out of the basket
turn off lamp, wait …          until "You sink quietly down again" (safe:
                                Wide Ledge is ground, not air)
south (Dusty Room), put string in brick, put brick in hole,
light match, light string with match, north        → explosion
south, take crown, take card, north
get in basket, close receptacle, untie wire, drop crown, wait
turn on lamp (the shaft is dark), wait, wait (Wide Ledge collapses behind us),
wait (Near Small Ledge), land, tie wire to hook, take coin,
get out of basket, south (Library), take purple book, take white book,
open purple book, north, take stamp
get in basket, untie wire, wait ×3   (lands at Volcano Bottom)
take crown, drop purple book, drop white book, get out of basket,
north, take ruby, east, up (Lava Tube), south, southwest (Guarded Room)
drop card
save ZS7
```

The Wizard also cast "Fierce" (harmless here) and, earlier in the Cobwebby
Corridor, a spell whose glow fizzled.

### 7.10 Lizard, spheres, aquarium, black sphere

```
take candy, give candy to lizard, take key, unlock door with key, open door
take red sphere, take blue sphere …   (several "slips from your arms":
                                       too many items carried, see 8.4)
south (Wizard's Workshop), west (Wizard's Workroom)
put red sphere on ruby stand, put blue sphere on sapphire stand
west (Aquarium Room), throw ruby at aquarium      → "bounces harmlessly"
take ruby, east, east, north, drop ruby, drop crown, take portrait,
south, west, west, throw portrait at aquarium     → glass breaks, serpent dies
take clear sphere, take portrait, east, put clear sphere on diamond stand
                                                   → black sphere
take black sphere, south (Pentagram Room), drop portrait, stamp, zorkmid, black sphere
north, east, north, take ruby, crown, statuette, necklace, key, bills, violin,
south, west, south, drop all of them
save ZS8      (score 315, 419 moves)
```

### 7.11 Demon and wand

```
put black sphere in circle                      → demon; the Wizard is powerless
take X, give X to demon   for violin, bills, key, necklace, statuette,
                          crown, ruby, portrait, stamp, zorkmid
tell demon "give wand to me"
take wand
save ZS9
```

(`give X to demon` needs X in your hands; dropping the treasures first cost
five "you don't even have it" moves.)

### 7.12 Menhir, collar, diamond maze

```
north, east, north, north, northeast (Carousel), south (Menhir Room)
wave wand at menhir, say "float", southwest (Kennel), take collar, northeast
score                                    (380, 461 moves)
south (Stairway), down (Oddly-angled Room)
north  … until the window is "flickering dimly" (home plate, club lies there; 2 tries)
southeast (dimly glowing), northeast (glowing), northwest (glowing brightly),
southwest  → "strange rusty squeal", window "glowing serenely"
south      → back at the stairway room, the floor has opened downwards
save ZS10
```

### 7.13 Cerberus and the crypt

```
down (Cerberus Room), put collar on dog, east, open door, south (Crypt)
score                                    (400, 477 moves)
turn off lamp, open secret door, south  → end, 400/400 in 480 moves
```

---

## 8. Hints used

Claude did not solve the puzzles independently. It followed published
walkthroughs, and where they were imprecise or something unexpected happened,
it read the game's ZIL source on disk.

### 8.1 Walkthroughs (from a web search)

| Source | Used for |
|---|---|
| Frank Walters (T.A.C.O. BELL), "ZORK II Solution", [ctrl-alt-rees.com/…/ZORKII.TXT](https://ctrl-alt-rees.com/archive/www.cyou.com-~richard/ZORKII.TXT) | **The main route**: order of stages, riddle answer "well", bucket and cakes, robot commands, cage, dragon to the Ice Room, Bank walls and curtain, mat and letter opener, balloon and brick, demon fee and `TELL DEMON "GIVE MAGIC WAND TO ME"`, menhir FLOAT, collar, lamp off in the crypt. Also its list of the Wizard's spells. |
| Anonymous, "Zork II Walkthrough (alt)", [colorcomputerarchive.com](https://colorcomputerarchive.com/repo/Documents/Walkthroughs/Infocom%20Adventures/Zork%20II%20Walkthrough%20(Infocom)%20(alt).txt) | Cross-check: wording of commands (`pour water`, `tell robot lift cage`), the treasure list, and the base order SE, NE, NW, SW. |

Also found but not used:
[StrategyWiki](https://strategywiki.org/wiki/Zork_II:_The_Wizard_of_Frobozz/Table_of_Contents).

### 8.2 The game's own source

The ZIL sources are on disk in `~/itsnew/tapes/src/z55/` (`action.zil`,
`dungeo.zil`). They were read when a walkthrough wasn't enough:

| Situation | What was read | What it said |
|---|---|---|
| Princess missed (7.4) | `I-PRINCESS`, table `PRDIRS`, `I-UNICORN` (action.zil about line 2616) | Her fixed route: Dragon Room → east End of Ledge → east Ledge in Ravine → down Deep Ford → south Marble Hall (secret door) → east Path Near Stream → east Formal Garden → north North End of Garden → in Gazebo. Six turns after she reaches the gazebo, the unicorn comes. The key and rose are handed over only if you are in the Gazebo or the North End of Garden; otherwise she vanishes and the key with her. |
| "You begin to feel lightheaded" (7.8) | `SPELL-HINTS`, spell constants, the `S-FERMENT` check | That message is Ferment; every WALK becomes `RANDOM-WALK`. |
| "You rise majestically out of the basket" (7.9) | `S-FLOAT` handling | Float is only deadly if it wears off in an air room (`RAIRBIT`) or at the top of the well. On the Wide Ledge you just wait. |
| "The lamp appears a bit dimmer" (7.7) | `LAMP-TABLE` | Warnings at 300, 100 and 50 turns left. |
| Ruby bounced off the aquarium (7.10) | `AQUARIUM-FCN`, object `SIZE`s in dungeo.zil | The glass breaks only for a weapon or an object with SIZE > 10. A first, faulty `awk` read the ruby as size 40; it has no SIZE. The objects that qualify include the sword (30), the portrait (25), the lamp (15) and the place mat (12). |
| Oddly-angled Room (7.12) | `DIAMOND-MOTION`, `DIDIRS`, `DIAMOND-ROOMS` | Any move from the stairway room may land you on one of the four "bases". From there the moves must be SE, NE, NW, SW in that order (window: flickering dimly → dimly glowing → glowing → glowing brightly → serenely), worth 5 points. |

### 8.3 Where the walkthrough and the game differed

- The way to the Shallow Ford is north then northeast from the garden, not
  "north and NE" from the gazebo.
- Walters' "follow her immediately" is the whole point. "Wait until the
  unicorn comes" works only if you are with her.
- The aquarium needs the club or the sword, as both walkthroughs say. The
  ruby attempt was Claude's own shortcut, based on the faulty size reading.
- Not done, because not needed for 400 points: Room 8 (grue repellent), the
  flask, reading the books, carrying the sword or the club into the maze.

### 8.4 Randomness this run

Riddle Room: 8 tries out of the spinning Carousel. Low Room back to the Tea
Room: 3 tries. Maze home plate: 2 tries. Wizard spells: Ferment (fatal for
that attempt), Float, Fierce, and one whose glow fizzled. The "slips from your
arms" in the Guarded Room is not a spell: `verbs.zil` lets a random item drop
when you take something while carrying more than a few items
(`FUMBLE-NUMBER`, `FUMBLE-PROB`), so carrying fewer things avoids it.

---

## 9. Files

| Path | What |
|---|---|
| [WALKTHROUGH-Zork2-MDL55.md](WALKTHROUGH-Zork2-MDL55.md) | This write-up. |
| [WALKTHROUGH-Zork2-MDL55-LOG.md](WALKTHROUGH-Zork2-MDL55-LOG.md) | The complete terminal output, in sections. |
| [zplay/zk](../tools/zplay/zk) | The session helper. |
| [zplay/watch.sh](../tools/zplay/watch.sh) | Opens an `st` window on the session (read-only, or `rw`). |
| [zplay/retry.sh](../tools/zplay/retry.sh) | Retries a direction out of the Carousel Room. |
| [zplay/make-log.py](../tools/zplay/make-log.py) | Builds the LOG file from a session log. |
| ITS `Z55;` | Sources, the build (`ZILCH NBIN`, `Z2.ZIP 1`, …) and the saves `ZS1` to `ZS10`. |

---

## 10. Doing it again

Play from a save, with Claude or yourself:

```sh
cd tools/zplay
./zk start;  ./watch.sh                     # session, and your window on it
./zk s ":login z55";  ./zk s ":mud55" 20
./zk t '<FLOAD "RZIP MUD">\e' 120           # wait for the first ">"
./zk g "restore";  ./zk t 'zs8\e' 30;  ./zk g ""    # e.g. before the demon
./zk g "look"
```

Rebuild from the tape: [section 6](#6-the-build-steps-11-to-17). First, in
the console, Ctrl-\\, `devmount mta0 …/zil55.tape`, `continue`. `Z55;`
already exists now, so `load crdir` would also offer to overwrite the newer
files ("retrieve it anyway?").

Regenerate the LOG file from a new capture:

```sh
python3 tools/zplay/make-log.py tools/zplay/session.log docs/WALKTHROUGH-Zork2-MDL55-LOG.md
```

The section markers in `make-log.py` (the `save`/`restore` lines) belong to
this run; a different run needs its own list.
