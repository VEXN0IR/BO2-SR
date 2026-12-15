#!/usr/bin/env python3
"""BO2-SR builder - three Black Ops II Zombies patches for the Xbox 360 (TU18, PaP Loader). Created by V£XNØIR.

  patch_solo_ee       solo_ee/_zm_bot.gsc    -> scripts/maps/mp/zombies/_zm_bot.gsc
  patch_bo2_speedrun  speedrun/src/*.gsc     -> scripts/maps/mp/gametypes_zm/_clientids.gsc  (presets: standard, timer)
  patch_e115_menu     menu/_scoreboard.gsc   -> scripts/maps/mp/gametypes_zm/_scoreboard.gsc   (testing only: flags speedrun runs)
                      (menu/_scoreboard.gsc is made by menu/port_menu.py from the Element 115 menu's source)

Each is compiled with gsc-tool (https://github.com/xensik/gsc-tool, open source: -m comp -g t6 -s xb2) and
checked (big-endian T6 script, right name, the speedrun patch's PAPV1 line present once). Then:
  out/*_manual.zip      copy-by-hand packages
  out/whitelist.h       the release list PaP Loader is built with (Solo-EE + speedrun builds; never the menu)
  out/olympus/<patch>/  Olympus 360 releases (manifest.json + files), when --release-url is given

  py build.py --gsc-tool C:\\tools\\gsc-tool.exe --release-url https://github.com/VEXN0IR/BO2-SR/releases/download/v2.1/
"""
import argparse, hashlib, os, re, shutil, subprocess, sys, zipfile

SOLO_VERSION, SR_VERSION, MENU_VERSION = '1.4', '2.2', '1.9'
HERE = os.path.dirname(os.path.abspath(__file__))
MAGIC = bytes.fromhex('80475343 0d0a0006')          # T6 compiled script, Xbox 360 (big-endian)
MARK = b'PAPV1:' + b'?' * 64
SOLO = 'maps/mp/zombies/_zm_bot.gsc'
SR = 'maps/mp/gametypes_zm/_clientids.gsc'
MENU = 'maps/mp/gametypes_zm/_scoreboard.gsc'

SR_PRESETS = [   # id, label (Olympus menu), about, settings, release name (24 chars max, shown by the loader)
    ('standard', 'Standard: perma-perks, bank, fridge',
     'As the PC Easter egg timer: every perma-perk but Insta-Kill and a full bank (250,000) at every load, the PC fridge gun, online flags. Timer, splits, verification line.',
     dict(perma=1, bank=250, fridge=1, parity=1, label=''), 'BO2-SR %s standard' % SR_VERSION),
    ('timer', 'Timer only (no profile changes)',
     'Timer, splits, attempt counter, verification line and tamper checks. No perma-perks, bank, fridge or online flags.',
     dict(perma=0, bank=0, fridge=0, parity=0, label='TIMER'), 'BO2-SR %s timer' % SR_VERSION),
]


def sr_source(pid, s):
    block = '\n'.join(['// @@PRESET-BEGIN  (written by build.py: %s)' % pid, 'sr_preset()', '{',
                       '    cfg = spawnstruct();', '    cfg.id = "%s";' % pid,
                       '    cfg.perma = %d;' % s['perma'], '    cfg.bank = %d;' % s['bank'], '    cfg.fridge = %d;' % s['fridge'],
                       '    cfg.parity = %d;' % s['parity'], '    cfg.label = "%s";' % s['label'], '    return cfg;', '}',
                       '// @@PRESET-END'])
    d = os.path.join(HERE, 'speedrun', 'src')
    text = ''.join(open(os.path.join(d, n), encoding='utf-8').read() for n in sorted(os.listdir(d)) if n.endswith('.gsc'))
    text, n = re.subn(r'// @@PRESET-BEGIN.*?// @@PRESET-END', lambda m: block, text, flags=re.S)
    if n != 1: sys.exit('speedrun/src: expected one @@PRESET block, found %d' % n)
    text, n = re.subn(r'level\.sr_version = "[^"]*";', 'level.sr_version = "%s";' % SR_VERSION, text)
    if n != 1: sys.exit('speedrun/src: expected one level.sr_version line, found %d' % n)
    return text


def compile_one(tool, workdir, script, text, marker):
    shutil.rmtree(workdir, ignore_errors=True)
    src = os.path.join(workdir, 'src', *script.split('/'))
    os.makedirs(os.path.dirname(src))
    with open(src, 'w', encoding='utf-8', newline='\n') as f: f.write(text)
    r = subprocess.run([tool, '-m', 'comp', '-g', 't6', '-s', 'xb2', 'src'], cwd=workdir, capture_output=True, text=True)
    out = os.path.join(workdir, 'compiled', 't6', *script.split('/'))
    if r.returncode != 0 or not os.path.exists(out): sys.exit('gsc-tool failed on %s:\n%s%s' % (script, r.stdout, r.stderr))
    data = open(out, 'rb').read()
    if not data.startswith(MAGIC) or script.encode() not in data: sys.exit('%s: not a big-endian T6 script named %s' % (out, script))
    if marker and data.count(MARK) != 1: sys.exit('%s: the PAPV1 integrity line must be in the compiled file exactly once' % out)
    if not marker and MARK in data: sys.exit('%s: unexpected PAPV1 line' % out)
    return out


def stage(b, name, script, compiled):
    d = os.path.join(b, '_stage', name); os.makedirs(os.path.join(d, 'scripts', os.path.dirname(script)))
    shutil.copyfile(compiled, os.path.join(d, 'scripts', script))
    return d


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--gsc-tool', default=shutil.which('gsc-tool') or 'gsc-tool')
    ap.add_argument('--out', default=os.path.join(HERE, 'out'))
    ap.add_argument('--release-url', help='GitHub release folder URL: also makes the Olympus 360 releases')
    ap.add_argument('--olyport', default=os.path.join(HERE, '..', 'Olympus360-Database', 'tools', 'olyport.py'))
    a = ap.parse_args()
    b = os.path.join(a.out, '_build'); shutil.rmtree(a.out, ignore_errors=True)
    rd = lambda p: open(os.path.join(HERE, p), encoding='utf-8').read()

    solo = compile_one(a.gsc_tool, os.path.join(b, 'solo'), SOLO, rd('solo_ee/_zm_bot.gsc'), False)
    # the test menu's source isn't in the public package: without it, the menu is simply skipped
    has_menu = os.path.exists(os.path.join(HERE, 'menu', '_scoreboard.gsc'))
    menu = compile_one(a.gsc_tool, os.path.join(b, 'menu'), MENU, rd('menu/_scoreboard.gsc'), False) if has_menu else None
    sdir, mdir = stage(b, 'solo', SOLO, solo), (stage(b, 'menu', MENU, menu) if has_menu else None)
    rel = [('scripts/' + SOLO, solo, 'Solo-EE Offline %s' % SOLO_VERSION)]
    sr_stage = {}
    for pid, label, about, s, name in SR_PRESETS:
        c = compile_one(a.gsc_tool, os.path.join(b, pid), SR, sr_source(pid, s), True)
        sr_stage[pid] = stage(b, pid, SR, c)
        rel.append(('scripts/' + SR, c, name))
    for path, f, name in rel + ([('scripts/' + MENU, menu, 'Element 115 test menu %s' % MENU_VERSION)] if has_menu else []):
        print('  %-28s %6d bytes  sha256 %s' % (name, os.path.getsize(f), hashlib.sha256(open(f, 'rb').read()).hexdigest()))

    # the loader's release list: path (as under the PaPLoader folder), SHA-256, release name. Never the menu.
    with open(os.path.join(a.out, 'whitelist.h'), 'w', newline='\n') as h:
        h.write('/* PaP Loader release list - written by BO2-SR build.py (Solo-EE %s, speedrun %s). Do not edit. */\n' % (SOLO_VERSION, SR_VERSION))
        h.write('static const pap_known g_known[] = {\n')
        for path, f, name in rel:
            dig = hashlib.sha256(open(f, 'rb').read()).digest()
            h.write('    { "%s", { %s }, "%s" },\n' % (path.replace('/', '\\\\'), ', '.join('0x%02X' % x for x in dig), name))
        h.write('};\n')

    readme = os.path.join(HERE, 'README.md')
    with zipfile.ZipFile(os.path.join(a.out, 'BO2-SR-Solo-EE_v%s_manual.zip' % SOLO_VERSION), 'w', zipfile.ZIP_DEFLATED) as z:
        z.write(solo, 'PaPLoader/scripts/' + SOLO); z.write(readme, 'README.md')
    with zipfile.ZipFile(os.path.join(a.out, 'BO2-SR-Speedrun_v%s_manual.zip' % SR_VERSION), 'w', zipfile.ZIP_DEFLATED) as z:
        z.write(os.path.join(sr_stage['standard'], 'scripts', SR), 'PaPLoader/scripts/' + SR)
        for pid in sr_stage: z.write(os.path.join(sr_stage[pid], 'scripts', SR), 'presets/%s/_clientids.gsc' % pid)
        z.write(readme, 'README.md')
    if has_menu:
        with zipfile.ZipFile(os.path.join(a.out, 'BO2-SR-Test-Menu_v%s_manual.zip' % MENU_VERSION), 'w', zipfile.ZIP_DEFLATED) as z:
            z.write(menu, 'PaPLoader/scripts/' + MENU); z.write(readme, 'README.md')
    print('wrote', a.out)

    if a.release_url:
        common = ['--root', 'paploader', '--requires-tu', '18', '--release-url', a.release_url,
                  '--titleid', '415608C3', '--game', 'Call of Duty: Black Ops II', '--source-platform', 'Xbox 360',
                  '--source-game', 'Call of Duty: Black Ops II (TU18)', '--tool', 'gsc-tool',
                  '--original-author', 'V£XNØIR', '--port-author', 'V£XNØIR', '--save', 'any',
                  '--warning', 'Needs PaP Loader 1.1.4 or newer (1.4.2 for VERIFIED, the signed split log, personal bests, world records and the remote-memory check), Peer Pressure or Dash Launch, Title Update 18.',
                  '--warning', 'Offline and System Link only: on Xbox Live it does nothing.']
        subprocess.run([sys.executable, a.olyport, 'make', '--out', os.path.join(a.out, 'olympus', 'solo-ee'), '--id', 'bo2-solo-ee',
                        '--version', SOLO_VERSION, '--name', 'BO2 Solo-EE Offline',
                        '--description', 'Fewer-player Easter eggs offline, exactly as the PC Easter egg timer allows (HuthTV T6EE 6.4). Nothing else.',
                        '--warning', 'Changes only the steps the PC timer changes, the navcard stats and the online flags. Works alone or with BO2-SR Speedrun.',
                        '--notes-file', os.path.join(HERE, 'NOTES_solo.md'), '--mod', sdir] + common, check=True)
        cmd = [sys.executable, a.olyport, 'make', '--out', os.path.join(a.out, 'olympus', 'speedrun'), '--id', 'bo2-sr-speedrun',
               '--version', SR_VERSION, '--name', 'BO2-SR Speedrun & Anti-Cheat',
               '--description', 'Timer, splits, attempts and a live verification line with tamper checks for BO2 Zombies (offline).',
               '--warning', 'The standard preset writes your offline profile\'s perma-perk stats, as farming does.',
               '--notes-file', os.path.join(HERE, 'NOTES_speedrun.md')] + common
        for pid, label, about, _, _ in SR_PRESETS: cmd += ['--preset', pid, label, about, sr_stage[pid]]
        subprocess.run(cmd, check=True)
        if has_menu: subprocess.run([sys.executable, a.olyport, 'make', '--out', os.path.join(a.out, 'olympus', 'menu'), '--id', 'bo2-e115-test-menu',
                        '--version', MENU_VERSION, '--name', 'Element 115 Menu (test build)',
                        '--description', 'Mod menu for testing BO2 Zombies mods: god mode, no clip, weapons, teleports. Flags speedrun runs.',
                        '--warning', 'For testing only: while it is installed, every BO2-SR speedrun run is flagged (ERR_MOD_MENU).',
                        '--warning', 'Works next to BO2-SR Speedrun and Solo-EE Offline (its own script file).',
                        '--warning', 'Menu 1.0-1.4 used maps\\mp\\_fxanim.gsc, which stops TranZit from loading. Update removes it; if you copied it by hand, delete it.',
                        '--notes-file', os.path.join(HERE, 'NOTES_menu.md'), '--mod', mdir] + common, check=True)


if __name__ == '__main__':
    main()
