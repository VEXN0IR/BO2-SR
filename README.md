# BO2-SR — script source (Black Ops II Zombies, Xbox 360, TU18)

Created by **V£XNØIR**. GitHub: VEXN0IR.

This is the readable source of the two scripts leaderboard staff check, published so anyone can read it and rebuild the exact released files:

| Release | Source | Built file (under `PaPLoader\scripts\`) | SHA-256 |
|---|---|---|---|
| BO2-SR Speedrun & Anti-Cheat 2.2 — standard | `speedrun/src/*.gsc` (joined: `joined/standard/_clientids.gsc`) | `maps\mp\gametypes_zm\_clientids.gsc` | `0EC64DA3B58C15DF825C0CE21D2B69AC9B5E453B5DA933B6A76169EFA1BF978C` |
| BO2-SR Speedrun & Anti-Cheat 2.2 — timer only | `speedrun/src/*.gsc` (joined: `joined/timer/_clientids.gsc`) | `maps\mp\gametypes_zm\_clientids.gsc` | `49C7F49F36264094508D9D097E94B02824B7F7467FC7BB2AE87EDC2554EA22DD` |
| BO2 Solo-EE Offline 1.4 | `solo_ee/_zm_bot.gsc` | `maps\mp\zombies\_zm_bot.gsc` | `6C587585C52EA7381FFBE063B6FE7557D64D4320CEFB1CC095C0E9D1EF61D39B` |

What's not here: PaP Loader (the plugin that loads these scripts and signs the run log) and its keys stay private, and so does the Element 115 test menu. Everything a script does in the game is in these files.

## Rebuild and compare
1. Build [gsc-tool](https://github.com/xensik/gsc-tool) (open source, by xensik).
2. `python3 build.py --gsc-tool <path to gsc-tool> --out out`
   - joins `speedrun/src/00_header.gsc` … `12_routes.gsc` into `_clientids.gsc` for each preset (`01_preset.gsc` gets the preset's settings), compiles it and Solo-EE with `-m comp -g t6 -s xb2` (Xbox 360, big-endian T6), and checks each file;
   - prints each file's SHA-256 and writes `out/whitelist.h`, the release list PaP Loader is built with.
3. The SHA-256 values must match the table above (and the ones on the verification line / build flash in a run video: the first 8 hex).

The speedrun script holds a reserved `PAPV1:` slot (64 characters) that PaP Loader fills with its verification result as the game loads the script; the file on disk, and its SHA-256, are as built.

`check_names.py <script> <folder of the game's ZM scripts>` checks that every function a script calls is its own, a game core script's, or a builtin (Solo-EE only calls core scripts). `check_routes.py speedrun/src` checks the split routes against the steps.

## Where to look
- Timer start and end, splits: `speedrun/src/04_timer.gsc`, `12_routes.gsc`
- HUD and verification line: `03_hud.gsc`
- Tamper checks and flags: `06_tamper.gsc`; release check and the build flash: `09_integrity.gsc`
- Perma-perks, bank, fridge: `07_profile.gsc`
- Signed log lines: `10_log.gsc` (lines start `BO2SR;`, PaP Loader signs them)
- Every fewer-player rule: `solo_ee/_zm_bot.gsc` (each function says which PC-timer rule it matches)

What each release does, the PC parity table and the verifier guide: `README_RELEASE.md`.

Credit V£XNØIR if you reuse any of it.
