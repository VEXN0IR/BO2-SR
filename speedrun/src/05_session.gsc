
// ---------------------------------------------------------------- session ID
// 8 hex digits from the match start time, two random numbers and the loader's per-map-load number (when PaP
// Loader 1.1+ filled it in). New every match start, restarts included: the first and last frame of a run's video
// must show the same ID, and the log has it.
sr_session_new()
{
    t = gettime();
    level.sr_sid_hi = ( randomint( 65536 ) + t + level.sr_nonce_hi ) % 65536;
    level.sr_sid_lo = ( randomint( 65536 ) + int( t / 65536 ) + level.sr_attempt * 7919 + level.sr_nonce_lo ) % 65536;
}

sr_sid_text()
{
    return sr_hex4( level.sr_sid_hi ) + sr_hex4( level.sr_sid_lo );
}

sr_hex4( v )
{
    digits = "0123456789ABCDEF";
    out = "";

    for ( i = 0; i < 4; i++ )
    {
        d = v % 16;
        out = getsubstr( digits, d, d + 1 ) + out;
        v = int( v / 16 );
    }

    return out;
}

// a flagged run gets a different ID from here on: a clean start spliced to a flagged end shows two IDs
sr_session_mutate()
{
    level.sr_sid_hi = ( level.sr_sid_hi * 31 + 42405 ) % 65536;
    level.sr_sid_lo = ( level.sr_sid_lo * 17 + 24301 ) % 65536;
}
