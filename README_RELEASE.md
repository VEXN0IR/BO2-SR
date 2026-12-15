# BO2-SR — Black Ops II Zombies speedrun suite (Xbox 360, TU18)

Created by **V£XNØIR**.

BO2-SR 2.7 = **Speedrun & Anti-Cheat 2.2**, **Solo-EE Offline 1.4** and **PaP Loader 1.4.2** (the Element 115 test menu stays at 1.9). 2.7 is built so Xbox 360 runs compare one for one with PC runs: the timer, the start-of-match setup and the fewer-player rules are the ones of the PC Easter egg timer zwr.gg links (HuthTV's T6EE 6.4).

| Patch | Version | Database id | File (under `PaPLoader\scripts\`) | What it is |
|---|---|---|---|---|
| **Speedrun & Anti-Cheat** (`patch_bo2_speedrun`) | 2.2 | `bo2-sr-speedrun` | `maps\mp\gametypes_zm\_clientids.gsc` | Timer, splits, personal bests, world records, attempts, restart, perma-perks/bank/fridge as on PC, verification line and hash, tamper flags. |
| **Solo-EE Offline** (`patch_solo_ee`) | 1.4 | `bo2-solo-ee` | `maps\mp\zombies\_zm_bot.gsc` | Exactly the PC timer's fewer-player Easter egg rules, the navcards and the online flags. Nothing else. |
| **Element 115 Menu, test build** (`patch_e115_menu`) | 1.9 | `bo2-e115-test-menu` | `maps\mp\gametypes_zm\_scoreboard.gsc` | Mod menu for testing. **Every speedrun run with it installed is flagged.** |

---

## For leaderboard staff and verifiers

### What it runs on
| | |
|---|---|
| Game | Call of Duty: Black Ops II — Zombies (`default_mp.xex`) |
| Title ID | **415608C3** |
| Title Update | **18** (`default_mp.xex` 0.0.0.2 → **0.0.18.2**). Olympus 360 warns when TU18 isn't found. |
| Media ID | Not checked. PaP Loader doesn't go by the media ID: it finds TU18's code by its bytes (below) and does nothing if they aren't there. Players can read their disc's media ID in Aurora (the game's details) and post it with a run if a board asks. |
| Consoles | Peer Pressure (PaP Loader as a sideloaded title plugin) · RGH/JTAG and BadUpdate (PaP Loader as a Dash Launch plugin) |
| Modes | Offline and System Link only. **Signed in to Xbox Live, PaP Loader loads nothing.** |

### What it hooks (TU18, multiplayer/zombies executable)
- **Script assets as the game loads them:** the hook sits in `Load_ScriptParseTreeAsset` (0x822CA4C8), found by its own bytes `81630000 39400032 7C7F1B78 91410050` at function + 0x14. When the game loads one of the three scripts above from the map's zone, PaP Loader hands the game the BO2-SR copy instead (same asset name). Nothing else is replaced, and a script it doesn't know is reported, never loaded silently.
- **`logprint`** (builtin table entry 0x82972410, function 0x82363D08): only lines that start with `BO2SR;` are copied into the signed run log; the game's own call still runs.
- **One dvar set** to answer the speedrun script's questions (`sr_pb`, `sr_wr`, `sr_env`).
- It reads no stats, changes no game code beyond those three hook points, and touches no memory on Xbox Live.

### Permanent or dynamic?
**Dynamic.** Every change exists only in memory while Black Ops II runs. No game file on the hard drive or the disc is changed, and turning the console off (or removing the files) puts the game back as it was. The only thing written outside PaP Loader's own folder is the offline profile's perma-perk, bank and navcard stats in the **standard** preset and with Solo-EE — the same stats farming them in the game writes. The **timer-only** preset writes nothing.

### Install
- **Olympus 360 (1.5.1+):** Online Database → Mods and Patches → Call of Duty: Black Ops II → **PaP Loader** → Install, then **BO2-SR Speedrun & Anti-Cheat** (and **BO2 Solo-EE Offline** for fewer-player runs) → Install. On Dash Launch consoles Olympus asks before it adds PaP Loader's plugin line (`pluginN = Hdd:\PaPLoader\PaPLoader_DL.xex`) to `launch.ini`, and backs every `launch.ini` up first (`Olympus360\Backups\launch.ini\`).
- **By hand:**
  - Peer Pressure: `PaPLoader.xex` and `415608c3.ini` into `Hdd1:\PeerPressure\SideLoading\`.
  - Dash Launch (RGH/JTAG, BadUpdate): `PaPLoader_DL.xex` into `Hdd1:\PaPLoader\` and `pluginN = Hdd:\PaPLoader\PaPLoader_DL.xex` in a free slot under `[Plugins]` of `launch.ini`.
  - Scripts: `PaPLoader\scripts\...` from each manual zip into `Hdd1:\PaPLoader\scripts\`.
  - Title Update 18 on.

### Revert
- **Olympus 360:** Remove on each patch, and on PaP Loader. Removing PaP Loader takes only its own line out of `launch.ini`, and puts back a `415608c3.ini` it had backed up on Peer Pressure.
- **By hand:** delete the `.gsc` files under `PaPLoader\scripts\` (the game uses its own scripts again at the next map load); delete `PaPLoader.xex` / `415608c3.ini` from `SideLoading`, or the plugin line from `launch.ini`. Nothing else needs undoing.

### What a video must show
1. **The status toast at the main menu** (always shown): `BO2-SR: VANILLA - BO2-SR 2.2 standard VERIFIED` or `BO2-SR: SOLO-EE - BO2-SR 2.2 standard VERIFIED, Solo-EE VERIFIED`. VERIFIED = the exact released file (SHA-256 on PaP Loader's release list).
2. **The build flash at the start and at the end of the run** (big text, centre): `BO2-SR 2.2 standard VERIFIED 0EC64DA3 Solo-EE V 6C587585`. NOT VERIFIED or UNCHECKED instead of VERIFIED means a changed or unknown file.
3. **The verification line, bottom-left, the whole run:** `F3020912 01 4512 7C2E SOLO-EE V0EC64DA3` = session ID, attempt, live frame (server frames, 20 a second, redrawn every frame — a slowed or spliced video shows), a 4-hex check, the mode, then V/U/? and the first 8 hex of the running script's SHA-256.
4. Any flag — see below.

Released hashes (SHA-256 of the files in `PaPLoader\scripts\`):

| File | Release | SHA-256 |
|---|---|---|
| `_clientids.gsc` | BO2-SR 2.2 standard | `0EC64DA3B58C15DF825C0CE21D2B69AC9B5E453B5DA933B6A76169EFA1BF978C` |
| `_clientids.gsc` | BO2-SR 2.2 timer | `49C7F49F36264094508D9D097E94B02824B7F7467FC7BB2AE87EDC2554EA22DD` |
| `_zm_bot.gsc` | Solo-EE Offline 1.4 | `6C587585C52EA7381FFBE063B6FE7557D64D4320CEFB1CC095C0E9D1EF61D39B` |

(PaP Loader writes the verification result into a reserved `PAPV1:` text slot of the speedrun script as it loads it, so the copy in memory differs from the file only in that slot.)

### Flags — never silent
Checked every 0.5 s. A flag shows **`RUN FLAGGED: <reason>`** in big red letters, turns the title, the timer and the verification line red, adds `FLAGGED` and the reason codes to the line, changes the session ID for good, and goes in the signed log. The run can't become a PB.

| Code | Trigger |
|---|---|
| `ERR_SV_CHEATS` | `sv_cheats` ≠ 0 |
| `ERR_TIMESCALE` | `timescale` ≠ 1 |
| `ERR_SUSTAIN_AMMO` | `player_sustainAmmo` ≠ 0 |
| `ERR_ZOMBIE_CHEAT` | devgui cheats |
| `ERR_GODMODE` / `ERR_NOCLIP` | god mode / noclip or ufo on a player |
| `ERR_ATTEMPTS` | attempt counter changed |
| `ERR_DVAR_<NAME>` | a watched dvar changed after the match started, or one of the PC timer's dvars is off its vanilla value: `bg_gravity` 800, `g_speed` 190, `player_backSpeedScale` 0.7, `player_strafeSpeedScale` 0.8, `player_sprintUnlimited` 0, `cg_weaponCycleDelay` 0 |
| `ERR_REMOTE_MEMORY_JRPC` / `_XRPC` / `_XDRPC` | a remote memory plugin (JRPC2, XRPC, XDRPC) is loaded on the console (PaP Loader 1.4.2 looks the modules up by name) |
| — (warning, logged) | **XBDM** (the debug monitor) is loaded: a yellow warning on screen and an `ENV;xbdm` line in the signed log, so the board can decide. Turn it off for record runs. |
| `ERR_UNVERIFIED_GSC` | this script, or the running Solo-EE script, isn't on PaP Loader's release list |
| `ERR_EXTRA_GSC` | any other file in PaP Loader's scripts folder |
| `ERR_SOLO_NOT_RUNNING` | the Solo-EE file is there but isn't the one running |
| `ERR_MOD_MENU` | the Element 115 test menu is loaded |

**Signed run log** (`PaPLoader\logs\sr_attempt_logs.txt`): game starts, script loads with full SHA-256, the start, every split, the end, restarts, game over, every flag and the environment check, each line signed by PaP Loader in a chain. Players copy it to USB with Olympus 360 (*Run logs > Copy to USB*) and send it **unedited** with the video; a changed, added or removed line shows up. The board's key checks the signatures.

**Tamper-evident, not tamper-proof:** on a modded console nothing is impossible to fake, so the video stays the main proof. Whether a leaderboard accepts these runs is that leaderboard's call.

### PC parity (HuthTV's T6EE 6.4, the timer zwr.gg links)

| | PC timer | BO2-SR 2.2 / Solo-EE 1.4 |
|---|---|---|
| Timer start | players get control; Mob: or the first afterlife + 0.45 s | same |
| Timer end | TranZit side finished · Die Rise spire fireball (both sides) · Buried `sq_*_complete` · Mob solo: headsets, co-op: showdown + 2 s · Origins: game end after Samantha | same |
| Round timer | none | none (zwr.gg: no in-game round timers since July 4, 2025) |
| Bank | full | full (250,000) at every load |
| Perma-perks | all but Insta-Kill, at every load | same; during the match the game's own rules take and give them |
| Fridge | default gun per map (chat command to change) | the same defaults (TranZit upgraded RPG, Die Rise SVU, Buried solo upgraded MTAR+MMS, co-op MP5); no chat on console |
| RNG (box, drops, spawns, health) | untouched | untouched |
| Dvar checks | its restricted dvars | the same ones that exist on the console, plus BO2-SR's own |
| Script hashes | `flashScriptHashes` at start and end (Plutonium) | build + SHA-256 flash at start and end, the verification line all run |
| FOV | 65–120, 90 default | fixed 65 on the console |
| Navcards | put in at the start (Victis maps) | same (Solo-EE). If an offline profile doesn't keep the stats, the corner says so and the table/card is vanilla — never faster than PC |
| TranZit Maxis turbines | solo: one counts as two | same |
| Die Rise elevators / floor symbols / Richtofen pads | N for N players | same (floor symbols: the unlit ones switch off as soon as N are lit; PC at its next 1-second check) |
| Die Rise Maxis lion pads | <4: second ball on a flinging pair; solo (and 3p after the first ball): one pad takes a ball | same; the second ball on a pair adds no second flinging animation |
| Buried time bomb | every player present | same, checked in the same 0.25 s frames |
| Buried bells | 1–2p: no time limit | same |
| Buried wisp | 1–2p: energy kept full | same |
| Buried sharpshooter | 1p 20 targets, 2p 39, else all | same |
| Origins, TranZit Richtofen | vanilla | vanilla |
| Mob solo ending | timer stops at the headsets | same; Solo-EE's helper only joins after that, for the ending |

### Source code
The readable source of both scripts is public (**scripts only**; PaP Loader's code and keys stay private): `VEXN0IR/BO2-SR` on GitHub, and the `source\` folder of the release zip. To check a build:
1. Build [gsc-tool](https://github.com/xensik/gsc-tool) (open source).
2. `python3 build.py --gsc-tool <gsc-tool> --out out` — it joins the speedrun pieces, makes both presets and compiles with `-m comp -g t6 -s xb2`.
3. Compare the SHA-256 of `out/_build/*/compiled/...` with the table above (`out/whitelist.h` is the release list PaP Loader carries).

---

## Speedrun & Anti-Cheat 2.2

**A LiveSplit-style panel in the top-right corner** and the **verification line** in the bottom-left corner, up as soon as the map opens (above the intro's black screen).

```
                              +----------------------------------+
                              | Buried Maxis  Solo-EE        #12 |   map, side (once the run shows it), category, attempt
                              | Power On            -2.1  1:21.4 |   steps done: +/- against your PB run
                              |[Gallows                   2:02.5]|   (green ahead, red behind, gold = best ever);
                              | Break Orbs                3:58.0 |   the route's next steps in grey (your PB's times);
                              | Lantern                   4:44.1 |   blue bar = the step you're on
                              |                    4:12.3        |   run timer: green, gold when done, red if flagged
                              | Personal Best            12:41.0 |   from PaPLoader\pb (this side's)
                              | World Record             12:10.0 |   zwr.gg (pb\wr.txt), this side's; every 3 s: Xbox
                              | Round 3                          |   round number (no round timer)
                              +----------------------------------+
F3020912 01   4512   7C2E SOLO-EE V0EC64DA3            <- verification line, bottom-left (the frame counts every frame)
```

### Splits: your Easter egg routes
Each step is a signal the map's own scripts give (a flag, a notify or a value they set), never a guess from where you stand. The last split is where the PC timer stops.

| Map | Side | Splits, in route order | Timer stops at |
|---|---|---|---|
| TranZit | Richtofen | Power On, Jet Gun, 25 Explosives, EMP Grenades, 4 Lamp Posts | the side finished |
| TranZit | Maxis | Power On, Power Off, EMP Grenades, Avogadro, EMP Avogadro, Lamps | the side finished |
| Die Rise | Richtofen | Power On, Trample Steam, Nav Table (optional), Sliquifier, Elevators, Floor Symbols, Dragon Orbs, Sliquify Orbs, Sacrifice, Spire | Spire (the fireball) |
| Die Rise | Maxis | Trample Steam, Power On, Nav Table (optional), Elevators, Floor Symbols, Dragon Orbs, Buddha Kills, PAP Knife, 4 Tramples, 2 Orbs, Galvaknuckles, Spire | Spire (the fireball) |
| Buried | Richtofen | Free Arthur, Power On, Guillotine, Freeze Orbs, Lantern, Cipher Signs, Wisp + Souls, Round Infinity, Maze Levers, Sharpshooter | Sharpshooter |
| Buried | Maxis | Free Arthur, Power On, Gallows, Break Orbs, Lantern, Cipher Signs, Wisp Escort, Maze Bells, Sharpshooters | Sharpshooters |
| Mob of the Dead | solo | Key & Dogs, Plane Built, Flight 1, Spoon & Skulls, Flight 2, Flight 3, Spiral Numbers, Audio Headsets | Audio Headsets |
| Mob of the Dead | co-op | … Audio Headsets, Final Flight, Showdown | Showdown + 2 s |
| Origins | - | 6 Generators, Gramophone, Build Staffs, Upgrade Staffs, 4 Soul Chests, G-strikes, Ascend, Rain Fire, Unleash Horde, Winged Beast, Raise Hell, Freedom | Freedom (game end) |

- **The side is found by itself** (TranZit, Die Rise, Buried) from the first step only that side does, or at the start when the game only offers one side. The title shows it, and the PB and World Record rows switch to that side's.
- Not a split: Die Rise's "Mahjong tile decoded" (the game has no signal for it).
- On maps without a route: power, the first Pack-a-Punch, and every sidequest stage.

### Presets
- **Standard (as the PC timer gives):**
  - **Bank:** 250,000 at every load (TranZit: the moment the bank opens after the intro).
  - **Perma-perks:** at every load (a new match or any restart), every perma-perk the map has except **Insta-Kill**, which is taken out — the same as the PC timer. During the match the game's own rules take one away or give it, as on PC. Where an offline profile doesn't keep the stats, a second line says BO2-SR keeps them for the match; the game's rules still apply.
  - **Fridge:** the PC timer's gun at every load — TranZit the upgraded RPG, Die Rise the SVU, Buried the upgraded MTAR with MMS (solo) or the MP5 (co-op).
  - Starting points (500) and gun (M1911) are never touched. The online flags are set.
  - Co-op: every player keeps their own stats; everyone should be on their own profile.
- **Timer only:** nothing changes in the game.

**Restart:** D-pad Down, Up, Down (each within 1 s), any time in the match (host only in co-op).

### Personal bests and world records
- **PBs** (PaP Loader 1.3.0+) in `PaPLoader\pb\`, one per map, start, game type, players, category and side, plus `runs.txt` with every finished run. Each split shows +/- against your PB run (gold = best ever at that split). Only approved runs count: clean, verified scripts, nothing else in `PaPLoader\scripts`.
- **World records** from zwr.gg's BO2 Easter egg boards, kept in `PaPLoader\pb\wr.txt`; the Olympus 360 database re-reads zwr.gg four times a day and publishes **"BO2-SR World Records"** when a record changes. The row shows the record for your map, players, bank and side, and every 3 s the Xbox record when there is one. These are comparisons only: a record counts when zwr.gg accepts it.

### Changed in 2.2
- The PC timer's start and end points (Die Rise Richtofen now ends at the spire as well; Mob solo at the headsets, co-op 2 s after the showdown; Origins at the game end after Samantha).
- No round timer (zwr.gg rule, PC parity).
- Perma-perks, bank and fridge as the PC timer gives them (2.1 followed the B2OP round-1 carry-over rule and a Pack-a-Punched fridge gun).
- Build + hash flash at the start and end of every run.
- `RUN FLAGGED` banner and red title; the PC timer's dvar checks; the remote-memory plugin check (PaP Loader 1.4.2).

Older: 2.1 routes as splits and one PB per side · 2.0 counting timers and world records · 1.8–1.9 the LiveSplit panel and PBs · 1.1–1.7 the bottom-left line, live frame, tamper checks, perma-perks on offline profiles, the Mob helper.

---

## Solo-EE Offline 1.4

Exactly the fewer-player changes of the PC timer — no more, no less. "Players" = the count when the match starts.
- **Navcards** (TranZit, Die Rise, Buried, any player count): each player's "table built" and "navcard applied" stats for the map are put in at the start, so the table spawns built and needs no card. If the offline profile doesn't keep them, the corner says so.
- **TranZit Maxis, alone:** one turbine counts for both (at the tower and at the lamp). 2+ players and TranZit Richtofen: vanilla.
- **Die Rise:** as many elevators held at once, floor symbols lit in order (the rest then switch off lit) and Richtofen trample steams placed as there are players.
- **Die Rise Maxis trample steams (lion spots):** with fewer than 4, a ball may also go on a pair already flinging one (2 players: 2 pads, both balls on the same pair). Alone, one pad on any lion spot takes a ball. 3 players: the same once the first ball flies. As in the vanilla step, a ball resets if its carrier then takes or picks up a trample steam.
- **Buried Richtofen time bomb:** every player present in the area.
- **Buried Maxis, 1–2 players:** the bells have no 10-second limit (only a wrong bell resets), and the wisp's energy never runs out.
- **Buried sharpshooter:** alone the Candy Shop's 20 targets are enough, 2 players Candy Shop + Saloon (39); 3+ players every target.
- **Origins:** vanilla.
- **Mob of the Dead, alone:** a solo run ends at the audio headsets. For the ending (the final flight needs a second player and the Weasel), a helper player joins after the headsets: it spawns next round, takes no damage and zombies ignore it until the bridge. If you're the Weasel take it down; if it's the Weasel beat it. It needs a free player slot: if the corner says there's none, start from a System Link lobby.
- It also sets the online flags (`level.onlinegame`, `level.rankedmatch`) once the players have control.
- **Nothing else:** no zombie health, spawns, drops, points, perks, weapons or random rolls. One exception: from the round Mob's helper spawns, the game counts 2 players.
- How it's done on the console: the PC timer replaces map functions, which the console can't, so Solo-EE gives each step's own check what it looks for, at the moment it looks (it only calls the game's core scripts). For the Buried bells, whose 10-second limit sits in a thread nothing can hold back, Solo-EE runs the bell order itself with the step's own timing and lights, minus the limit; the bells, the error ring and the reset are still the step's own.

1.4: the PC timer's rules exactly (navcards; turbines solo only; Die Rise elevators, floor symbols and lion pads; Buried bells, wisp and sharpshooter). 1.3: TranZit Richtofen vanilla. 1.2: Die Rise Maxis pads, Mob alone. 1.1: online flags timing.

---

## Element 115 Menu, test build 1.9
Your Element 115 menu in `maps\mp\gametypes_zm\_scoreboard.gsc`: Aim + Knife opens it, LT/RT scroll, X selects, Knife goes back. Main Mods, Fun Mods, Weapons, Teleport, Visions, Players, Game Settings, Map Mods, Menu Settings, Credits. **For testing only:** with it installed every speedrun run is flagged (`ERR_MOD_MENU`), and PaP Loader counts it as another script.

---

## PaP Loader 1.4.2
- Runs the three scripts on Peer Pressure, and as a Dash Launch plugin on RGH/JTAG and BadUpdate. Off on Xbox Live.
- Release list: speedrun 2.2 (standard, timer) and Solo-EE 1.4. Status toast at the main menu, the signed run log, PBs and world records.
- **1.4.2:** answers the speedrun script's environment check (`ENVQ`): it looks up whether JRPC2, XRPC, XDRPC or XBDM are loaded (by module name only; nothing of theirs is read or changed).
- Signed by V£XNØIR; Olympus 360 checks the signature before it installs it.

## Files in this release
- `BO2-SR-Speedrun_v2.2_manual.zip`, `BO2-SR-Solo-EE_v1.4_manual.zip`, `BO2-SR-Test-Menu_v1.9_manual.zip` — `PaPLoader\scripts\...` for a hand install.
- `PaPLoader_1.4.2.zip` — the signed loader.
- `world_records\PaPLoader\pb\wr.txt` — zwr.gg records (Olympus keeps it up to date).
- `source\` — the readable script source and the build script.
