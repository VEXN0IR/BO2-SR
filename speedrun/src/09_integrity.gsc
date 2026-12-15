
// ---------------------------------------------------------------- PaP Loader's integrity line
// level.sr_integrity is "PAPV1:" + 64 characters. PaP Loader 1.1+ overwrites the 64 characters in this file's
// bytes (same length) before the game links it:
//   6 this file   V = SHA-256 on the loader's release list, U = not on it
//   8-15 this file's SHA-256 (first 8 hex)
//   17 Solo-EE file (scripts\maps\mp\zombies\_zm_bot.gsc): V / U / - (not there)
//   19-26 its SHA-256 (first 8 hex)
//   28-29 other scripts in PaP Loader's scripts folder (decimal, 99 = 99 or more)
//   31-38 the loader's number for this map load (hex)
//   40-44 loader version   46-69 the release name of this file
// Still "?" = an older loader, or none: the HUD says UNCHECKED, never VERIFIED.
sr_integrity_read()
{
    s = level.sr_integrity;
    level.sr_ldr = s.size == 70 && getsubstr( s, 6, 7 ) != "?";
    level.sr_self = "?";
    level.sr_self_sha = "????????";
    level.sr_solo_state = "?";
    level.sr_solo_sha = "????????";
    level.sr_extra = 0;
    level.sr_nonce_hi = 0;
    level.sr_nonce_lo = 0;
    level.sr_ldr_ver = "";
    level.sr_build = "";

    if ( !level.sr_ldr )
        return;

    level.sr_self = getsubstr( s, 6, 7 );
    level.sr_self_sha = getsubstr( s, 8, 16 );
    level.sr_solo_state = getsubstr( s, 17, 18 );
    level.sr_solo_sha = getsubstr( s, 19, 27 );
    level.sr_extra = sr_num( getsubstr( s, 28, 30 ), 10 );
    level.sr_nonce_hi = sr_num( getsubstr( s, 31, 35 ), 16 );
    level.sr_nonce_lo = sr_num( getsubstr( s, 35, 39 ), 16 );
    level.sr_ldr_ver = getsubstr( s, 40, 45 );
    level.sr_build = getsubstr( s, 46, 70 );
}

sr_num( text, base )
{
    digits = "0123456789ABCDEF";
    v = 0;

    for ( i = 0; i < text.size; i++ )
    {
        c = getsubstr( text, i, i + 1 );
        d = -1;

        for ( j = 0; j < base; j++ )
        {
            if ( getsubstr( digits, j, j + 1 ) == c )
            {
                d = j;
                break;
            }
        }

        if ( d < 0 )
            return 0;

        v = v * base + d;
    }

    return v;
}

// 2.2: the build, its verification and its hash in big letters at the start and the end of a run, so a video
// shows them (the PC timer flashes its script hashes at both points the same way). The line in the bottom-left
// corner stays the whole run.
sr_verify_flash()
{
    if ( !level.sr_ldr )
    {
        iprintlnbold( "BO2-SR " + level.sr_version + " - ^3UNCHECKED^7 (no PaP Loader check)" );
        return;
    }

    v = "^1NOT VERIFIED";

    if ( level.sr_self == "V" )
        v = "^2VERIFIED";

    t = sr_rtrim( level.sr_build ) + " " + v + "^7 " + level.sr_self_sha;

    if ( level.sr_solo_state != "-" && level.sr_solo_state != "?" )
    {
        s = "^1U";

        if ( level.sr_solo_state == "V" )
            s = "^2V";

        t = t + " ^7Solo-EE " + s + "^7 " + level.sr_solo_sha;
    }

    if ( level.sr_flagged )
        t = t + " ^1FLAGGED";

    iprintlnbold( t );
}

// the release name without the spaces that pad it in the PAPV1 slot
sr_rtrim( s )
{
    n = s.size;

    while ( n > 0 && getsubstr( s, n - 1, n ) == " " )
        n--;

    return getsubstr( s, 0, n );
}
