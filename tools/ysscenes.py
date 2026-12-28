#!/usr/bin/env python3
"""The scenes of Ys I and their exits: ysscenes.py DISC [-v]
Scene table: program file 8 at $82:7D24 (2 bytes per scene: area file, index). Area header word 8+index -> record:
length, map, tile set, sprites, actors (offsets in the even file). Map header +9 = trigger list, 10 bytes each:
x, y (cells, 16 bits; bit 15 of y ends the list... of x's high byte), width, height, routine when Adol stands there, routine on arriving there."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ysarea import *
SCENES = 73
BOOK = int(os.environ.get('YS_BOOK', '1')); PLAY = {1: 57, 2: 48}[BOOK]; REF = {1: 14, 2: 0x34}[BOOK]          # which of the two games; scenes with a map; an area to take what is the same in all of them from
if BOOK == 2: SCENES = 56
def scene_table(disc, prog={1: 8, 2: 0x30}[BOOK], at={1: 0x5D24 - 0x800, 2: 0x5783}[BOOK]):
    p = area_file(disc, prog); return [(p[at + i * 2], p[at + i * 2 + 1]) for i in range(SCENES)]
class Scene:
    def __init__(self, area, index):
        u = area.u; r = u((8 + index) * 2); self.rec = area.ev[r:r + 1 + area.ev[r]]; self.map, self.tiles, self.sprites, self.actors = (u(r + 1 + i * 2) for i in range(4))
        self.trig = []; e = area.ev; q = u(self.map + 9)
        while q + 10 <= 0x8000 and not e[q + 1] & 0x80 and len(self.trig) < (64 if BOOK == 1 else 160): self.trig.append((u(q), u(q + 2), e[q + 4], e[q + 5], u(q + 6), u(q + 8))); q += 10
        self.ended = q < 0x8000 and bool(e[q + 1] & 0x80)
def playable(T, i): return i < PLAY          # 57-63 repeat Minea (scene 0); 64-72 are picture scenes (9-byte records)
def code(area, a, n=28):
    """Instructions of a routine in the area's code bank (window $6000 = file offset $6000)."""
    sys.path.insert(0, os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/PCERecomp/tools/recomp'))
    from pcerecomp.opcodes import OPCODES
    out = []
    while n and 0x6000 <= a < 0x8000:
        b = area.ev[a:a + 7]; o = OPCODES[b[0]]; out.append((a, o.mnemonic, o.mode, b[:o.size]))
        a += o.size; n -= 1
        if o.mnemonic in ('RTS', 'RTI') or (o.mnemonic == 'JMP') or o.mnemonic == 'BRA': break
    return out
def lib(area):
    """The exit helpers sit at the end of the bank; find them by their bytes: STX $6E / STA $00 / LDX $75."""
    p = area.ev.find(bytes.fromhex('866e8500a675bd862c'.replace('2c', '28')), 0x6000); return p
class Stop(Exception): pass
def run(area, a, facing, fill=0, a0=0, ram0=None):
    """Follow a trigger routine: what it does to scene ($6D), entry ($6E), and which outside routines it calls."""
    from pcerecomp.opcodes import OPCODES
    e = area.ev; ram = dict(ram0 or {}); A = a0; X = Y = 0; Z = N = C = False; st = []; calls = []; n = 0
    rd = lambda q: ram.get(q, facing << 2 if 0x2886 <= q < 0x28B6 else fill if 0x2A00 <= q < 0x2D00 else 0)
    zp = lambda q: 0x2000 + q
    try:
        while True:
            n += 1
            if n > 300 or not 0x6000 <= a < 0x8000: raise Stop
            o = OPCODES[e[a]]; b = e[a:a + o.size]; m, md = o.mnemonic, o.mode; w = b[1] | b[2] << 8 if o.size > 2 else 0; nx = a + o.size; rel = lambda k: nx + (k - 256 if k > 127 else k)
            ea = {'zp': lambda: zp(b[1]), 'zpx': lambda: zp(b[1] + X & 255), 'abs': lambda: w, 'absx': lambda: w + X, 'absy': lambda: w + Y}.get(md, lambda: None)()
            val = b[1] if md == 'imm' else (e[ea] if ea is not None and 0x6000 <= ea < 0x8000 else rd(ea)) if ea is not None else A
            def nz(v):
                nonlocal Z, N; Z, N = v & 255 == 0, bool(v & 128); return v & 255
            if m == 'LDA': A = nz(val)
            elif m == 'LDX': X = nz(val)
            elif m == 'LDY': Y = nz(val)
            elif m in ('CLA', 'CLX', 'CLY'): A, X, Y = (0 if m == 'CLA' else A), (0 if m == 'CLX' else X), (0 if m == 'CLY' else Y)
            elif m in ('STA', 'STX', 'STY', 'STZ'): ram[ea] = {'STA': A, 'STX': X, 'STY': Y, 'STZ': 0}[m]
            elif m in ('TAX', 'TAY', 'TXA', 'TYA'):
                v = nz(A if m[1] == 'A' else X if m[1] == 'X' else Y); A, X, Y = (v if m[2] == 'A' else A), (v if m[2] == 'X' else X), (v if m[2] == 'Y' else Y)
            elif m == 'AND': A = nz(A & val)
            elif m == 'ORA': A = nz(A | val)
            elif m == 'EOR': A = nz(A ^ val)
            elif m == 'CMP': C = A >= val; nz(A - val)
            elif m == 'CPX': C = X >= val; nz(X - val)
            elif m == 'CPY': C = Y >= val; nz(Y - val)
            elif m == 'BIT': Z = A & val == 0
            elif m == 'TST': q = (zp(b[2]) if md == 'immzp' else b[2] | b[3] << 8); Z = rd(q) & b[1] == 0
            elif m in ('TSB', 'TRB'): ram[ea] = rd(ea) | A if m == 'TSB' else rd(ea) & ~A
            elif m == 'LSR' and md == 'acc': C = bool(A & 1); A = nz(A >> 1)
            elif m == 'ASL' and md == 'acc': C = bool(A & 128); A = nz(A << 1 & 255)
            elif m in ("INX", "DEX"): X = nz(X + (1 if m[0] == "I" else -1) & 255)
            elif m in ("INY", "DEY"): Y = nz(Y + (1 if m[0] == "I" else -1) & 255)
            elif m in ("INC", "DEC"): v = nz((A if md == "acc" else rd(ea)) + (1 if m[0] == "I" else -1) & 255); A, _ = (v, 0) if md == "acc" else (A, ram.__setitem__(ea, v))
            elif m == "CLC": C = False
            elif m == 'SEC': C = True
            elif m == 'ADC': v = A + val + C; C = v > 255; A = nz(v & 255)
            elif m[:3] in ('SMB', 'RMB'): q = zp(b[1]); k = 1 << int(m[3]); ram[q] = rd(q) | k if m[0] == 'S' else rd(q) & ~k
            elif m[:3] in ('BBR', 'BBS'): nx = rel(b[2]) if bool(rd(zp(b[1])) >> int(m[3]) & 1) == (m[2] == 'S') else nx
            elif m in ('BRA', 'BNE', 'BEQ', 'BCC', 'BCS', 'BMI', 'BPL'): nx = rel(b[1]) if {'BRA': True, 'BNE': not Z, 'BEQ': Z, 'BCC': not C, 'BCS': C, 'BMI': N, 'BPL': not N}[m] else nx
            elif m in ('PHA', 'PHX', 'PHY'): st.append((m[2], {'A': A, 'X': X, 'Y': Y}[m[2]]))
            elif m in ('PLA', 'PLX', 'PLY'):
                v = nz(st.pop()[1]); A, X, Y = (v if m[2] == 'A' else A), (v if m[2] == 'X' else X), (v if m[2] == 'Y' else Y)
            elif m in ('JSR', 'BSR', 'JMP'):
                t = w if m != 'BSR' else rel(b[1])
                if 0x6000 <= t < 0x8000:
                    if m != 'JMP': st.append(('R', nx))
                    nx = t
                elif t == 0x48C3: A = nz(facing)                     # his looking direction
                else:
                    calls.append(t); ram.setdefault(("A", t), A)
                    if m == 'JMP': raise Stop
                    if e[nx:nx + 2] == b'\x80\x02': calls[-1] = e[nx + 2] | e[nx + 3] << 8 | t << 16; nx += 4
            elif m == 'RTS':
                if not st: raise Stop
                nx = st.pop()[1]
            else: calls.append(m); raise Stop
            a = nx
    except (Stop, IndexError): pass
    ram['A'] = A
    return ram.get(0x206D), ram.get(0x206E), calls, ram
def swaps(area, scene, m):
    """[(position, entry without any flag)], [(position, entry to take instead, flag's address, bit)]: blocks of a map that depend on the story (mode bit 4; the area's filter at $7F1E, asked for every block by $81:6B80)"""
    if not m.mode & 0x10: return [], []
    ask = lambda p, f: run(area, 0x7F1E, 0, 0, p, {0x206D: scene, **f})[3]['A']; out = []; base = [(p, ask(p, {})) for p in range(m.w * m.h)]
    for p, z in base:
        for a in range(0x2ABF, 0x2AE0):
            for b in range(8):
                q = ask(p, {a: 1 << b})
                if q != z: out.append((p, q, a, 1 << b))
    return [x for x in base if x[0] != x[1]], out
def exits(area, t):
    """[(facing, scene or None = same, entry, needs a flag)] of a trigger."""
    out = []
    for d in range(4):
        r = [run(area, t[4], d, f) for f in (0, 255)]; g = [(q[0], q[1]) if 0x480C in q[2] else None for q in r]
        if g[0] or g[1]: out.append((d,) + (g[0] or g[1]) + (g[0] != g[1],))
    return out
def arrival(area, t):
    """(x, y, direction or None, steps walked in) for somebody who comes in at a trigger."""
    r = run(area, t[5], 0)[3]; d = r.get(0x2826); n = r.get(0x27F6, 0) if d is not None else 0
    if d is None: d = r.get(("A", 0x490B))
    return t[0] + (t[2] >> 1), t[1] + (t[3] >> 1), d, n
if __name__ == "__main__":
    code(Area(open(sys.argv[1], 'rb').read(), 14), 0x6000, 1)            # loads the opcode table
    disc = open(sys.argv[1], 'rb').read(); T = scene_table(disc); A = {}; G = {}; n = 0
    for i, (f, k) in enumerate(T):
        a = A.setdefault(f, Area(disc, f))
        if not playable(T, i): print(f"scene {i:02} file {f} #{k} no map of its own"); continue
        s = Scene(a, k); e = a.ev; ts = TileSet(a, s.tiles); m = Map(a, s.map); used = {c for q in m.rows for c in q}
        print(f'scene {i:02} file {f} #{k} map {s.map:04x} {m.w}x{m.h} mode {m.mode:02x} out {m.outside:02x} tiles {s.tiles:04x} n {len(ts.gfx) // 32} pals {len(ts.pals)} used {sorted({ts.high[c] >> 4 for c in used})} low {sorted({ts.high[c] & 15 for c in used})} back {ts.pals[0][0]:03x} triggers {len(s.trig)}{"" if s.ended else " NOT ENDED"}')
        for j, t in enumerate(s.trig):
            x = exits(a, t); G.setdefault(i, []).extend((q[1], q[2]) for q in x); n += bool(x); c = run(a, t[4], 1)[2] if not x else ''; ar = run(a, t[5], 0); arr = arrival(a, t)
            if '-v' in sys.argv: print(f'   {j}: {t[0]},{t[1]} {t[2]}x{t[3]}', ' '.join(f'{"DURL"[d]}->{"same" if z is None else z}/{en}{"?" if q else ""}' for d, z, en, q in x) or f'({" ".join(hex(q) if type(q) is int else q for q in c)})', f'arrive {t[5]:04x}', arr, [hex(q) if type(q) is int else q for q in ar[2]])
    seen, q = {1}, [1]
    while q:
        for z, _ in G.get(q.pop(), []):
            if z is not None and z < SCENES and z not in seen: seen.add(z); q.append(z)
    print(n, 'exit triggers; scenes reachable from scene 1 by exits:', len(seen), '; not reached:', sorted(set(range(SCENES)) - seen))
