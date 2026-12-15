"""Every function a BO2-SR script calls must be its own, a ZM Core script function it can reach, or a builtin the
stock T6 scripts use. Usage: check_names.py <script.gsc> <t6-scripts ZM folder>"""
import os, re, sys
src = open(sys.argv[1]).read()
nc = re.sub(r'"[^"\n]*"', '""', re.sub(r'//[^\n]*', '', re.sub(r'/\*.*?\*/', '', src, flags=re.S)))
defined = set(re.findall(r'^([a-z_0-9]+)\(', nc, re.M))
calls = set(re.findall(r'(?<![:\w])([a-z_][a-z_0-9]*)\s*\(', nc))
kw = {'if', 'for', 'while', 'foreach', 'switch', 'return', 'isdefined', 'wait', 'int', 'array'}
root = sys.argv[2]; allsrc = ''
for d, _, fs in os.walk(root):
    for f in fs:
        if f.endswith('.gsc'): allsrc += open(os.path.join(d, f), errors='ignore').read()
bad = []
for c in sorted(calls - defined - kw):
    if not re.search(r'(?<![\w])' + c + r'\s*\(', allsrc): bad.append(c)
for q in sorted(set(re.findall(r'(maps\\[\w\\]+)::(\w+)', nc))):
    p = os.path.join(root, 'Core', q[0].replace('\\', '/') + '.gsc')
    if not (os.path.exists(p) and re.search(r'^' + q[1] + r'\(', open(p).read(), re.M)): bad.append('::'.join(q))
print('names OK: %d calls' % len(calls) if not bad else 'UNKNOWN: ' + ', '.join(bad))
sys.exit(1 if bad else 0)
