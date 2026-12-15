// BO2-SR Speedrun & Anti-Cheat (patch_bo2_speedrun) - Black Ops II Zombies, Xbox 360 TU18. Created by V£XNØIR.
// maps/mp/gametypes_zm/_clientids.gsc - runs on every Zombies map from _globallogic::callback_startgametype.
// Works alone (VANILLA) or with the Solo-EE Offline patch (maps/mp/zombies/_zm_bot.gsc), which it detects
// (SOLO-EE). Offline and System Link only: on Xbox Live it only keeps the stock client ids.
// Only ZM Core scripts are called; map logic is read through level flags, notifies and fields.
// Integrity: PaP Loader 1.1+ hashes this file and the Solo-EE file on disk (SHA-256), checks them against the
// release list built into the loader, and writes the result into the PAPV1 line below before the game links it.
#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\gametypes_zm\_hud_util;
