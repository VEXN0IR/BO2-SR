
// ---------------------------------------------------------------- attempt log records
// One line per event through logprint (the engine's game log): start, every split, restart, Easter egg, end of
// the game, every flag. Fields are ';'-separated:
//   BO2SR;1;<session>;<attempt>;<map>;<mode>;<event>;<detail>;<ms since start>;<gettime>;<CLEAN|FLAGGED>;<reasons>;
//   <this file SHA-256 (8)>;<Solo-EE state><its SHA-256 (8)>;<dvar fingerprint>;<live frame>
// PaP Loader keeps them in PaPLoader\logs\sr_attempt_logs.txt with a chained HMAC-SHA256 per line once it can
// read the game log; 1.2.0 signs each line as EVT;<line> through the game's logprint table entry.
sr_log( ev, detail )
{
    t = 0;

    if ( isdefined( level.sr_t0 ) )
        t = gettime() - level.sr_t0;

    state = "CLEAN";

    if ( level.sr_flagged )
        state = "FLAGGED";

    logprint( "BO2SR;1;" + sr_sid_text() + ";" + level.sr_attempt + ";" + level.sr_map + ";" + level.sr_mode + ";" + ev + ";" + detail + ";" + t + ";" + gettime() + ";" + state + ";" + level.sr_reasons + ";" + level.sr_self_sha + ";" + level.sr_solo_state + level.sr_solo_sha + ";" + sr_hex4( level.sr_dvar_fp ) + ";" + sr_frame() + "\n" );
}
