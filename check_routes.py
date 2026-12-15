"""BO2-SR 2.1: every route label is produced by a step (or a freeze), every step label is on its map's route,
labels are 1-14 characters with none of ; | , = and each route has no repeats. Usage: check_routes.py <speedrun/src>"""
import os, re, sys
d = sys.argv[1]
r = open(os.path.join(d, '12_routes.gsc'), encoding='utf-8').read()
t = open(os.path.join(d, '04_timer.gsc'), encoding='utf-8').read()
maps = {'zm_transit': 'sr_route_transit', 'zm_highrise': 'sr_route_highrise', 'zm_buried': 'sr_route_buried',
        'zm_prison': 'sr_route_prison', 'zm_tomb': 'sr_route_tomb'}
body = r[r.index('sr_route_for( side )'):r.index('sr_route_pos_calc()')]
routes = {}
for m in maps:
    blk = body[body.index('case "%s":' % m):]
    blk = blk[:blk.index('break;')]
    lits = re.findall(r's = "([^"]*)";', blk)
    routes[m] = [x.split(',') for x in lits]
    for add in re.findall(r's = s \+ "([^"]*)";', blk):      # a variant: the first route + this (e.g. co-op)
        routes[m].append((lits[0] + add).split(','))
def funcs_from(name, seen=None):
    """the text of a map's route function and every sr_step_* helper it threads"""
    seen = seen or set()
    if name in seen: return ''
    seen.add(name)
    m = re.search(r'^%s\(\)\n\{.*?^\}' % re.escape(name), r, re.M | re.S)
    if not m: return ''
    txt = m.group(0)
    for h in set(re.findall(r'thread (sr_step_\w+)\(\s*\)', txt)):
        txt += funcs_from(h, seen)
    return txt
freezes = set(re.findall(r'sr_freeze(?:_at)?\(\s*"[^"]*",\s*"([A-Z0-9][A-Z0-9 &+\-]*)"', t))
bad = []
for m, fn in maps.items():
    txt = funcs_from(fn)
    steps = set(re.findall(r'"([A-Z0-9][A-Z0-9 &+\-]*)"', txt))
    made = steps | freezes
    made |= {'FLIGHT %d' % i for i in (1, 2, 3)} if 'sr_step_flights' in txt else set()
    allr = set(sum(routes[m], []))
    for lst in routes[m]:
        if len(lst) != len(set(lst)): bad.append('%s: repeat in %s' % (m, lst))
        for lb in lst:
            if not (1 <= len(lb) <= 14) or re.search(r'[;|,=]', lb): bad.append('%s: bad label %r' % (m, lb))
            if lb not in made: bad.append('%s: route label %r has no step' % (m, lb))
    for lb in steps - allr:
        if lb not in ('EE', 'EE MAXIS', 'EE RICHTOFEN') and not lb.startswith('FLIGHT ') and lb.upper() == lb and ' ' in lb or lb in ('KEY & DOGS',):
            if lb not in allr: bad.append('%s: step %r not on a route' % (m, lb))
    print('%-12s routes %s' % (m, ' / '.join(str(len(x)) for x in routes[m])))
print('routes OK' if not bad else '\n'.join(bad)); sys.exit(1 if bad else 0)
