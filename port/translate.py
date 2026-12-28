#!/usr/bin/env python3
"""Translate the PC-Engine program of Ys I (HuC6280) into 65816 assembly for the SNES.
  translate.py ANALYSIS.pickle HOOKS OUT.asm OUT.json [AREAS] [--report]        AREAS = hexadecimal file numbers, 0E,10,...
The original's 64 KB keep their addresses inside bank $7E: zero page and stack at $0000-$01FF, its RAM at $2200-$3FFF,
program banks $80 and $81 (tables, variables) at $4000 and $6000, banks $83-$86 (scene data) flat at $8000-$FFFF.
Code runs from ROM: each program bank holds the common code (resident + bank $80) at the same place, then one page-3 bank;
the low three bits of the ROM bank number are those of the original's bank ($81, $82, $86), so a task's bank is its ROM bank.
HOOKS (hooks.txt) lists what is replaced: 'ADDRESS kind [name]', see read_hooks. The output holds the game's code: never commit it."""
import json, os, pickle, re, sys
from collections import defaultdict
sys.path.insert(0, os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/PCERecomp/tools/recomp'))
from pcerecomp.opcodes import OPCODES

A = pickle.load(open(sys.argv[1], 'rb')); ID = {n: b for b, n in A['names'].items()}
PROG = os.getenv('YS_PROG', '08'); TWO = PROG == '30'           # $08 = the program of Ys I, $30 = that of Ys II: nearly the same, some routines lie a little further on
G = lambda a: a + 5 if TWO and 0x57A0 <= a < 0x5F00 else a
SRC = {'80': ID[f'program ${PROG} (bank 80)'], '81': ID[f'program ${PROG} (bank 81)'], '82': ID[f'program ${PROG} (bank 82)'], '83': ID[f'program ${PROG} (bank 83)']};     # 83: only the start of the program, in page 5
RES = ID['resident $00 (bank 80)']
AREAS = [n for n in range(256) if f'area ${n:02X} (bank 86)' in ID and n in [int(x, 16) for x in (sys.argv[5] if len(sys.argv) > 5 and sys.argv[5][0] != '-' else '').split(',') if x]]
for n in AREAS: SRC[f'A{n:02X}'] = ID[f'area ${n:02X} (bank 86)']   # spaces 80, 81, 82 and one per area
MEM = {k: bytearray(A['bytes'][b]) for k, b in SRC.items()}; SPACE = {b: k for k, b in SRC.items()}; SPACE[RES] = '80'
real = {b: set() for b in (RES, *SRC.values())}
for p, b, o in A['code']:
    if b in real: real[b].add(o)
RESEND = 0x7D7                                    # $4000-$47D6: resident part (the program is loaded behind it)
for o in range(RESEND): MEM['80'][o] = A['bytes'][RES][o]
WR = {'STA', 'STX', 'STY', 'STZ', 'INC', 'DEC', 'ASL', 'LSR', 'ROL', 'ROR', 'TSB', 'TRB'}; WEAK = {(b, o) for _, b, o in A['weak']}; WRITTEN = set()
for p, b, o in A['code']:                        # places in the program that its own code writes to
    if b in real and (b, o) not in WEAK and OPCODES[A['bytes'][b][o]].mnemonic in WR and OPCODES[A['bytes'][b][o]].mode == 'abs':
        t = int.from_bytes(A['bytes'][b][o + 1:o + 3], 'little')
        if 0x4000 <= t < 0x8000 and (t >= 0x6000 or SPACE[b][0] != 'A'): WRITTEN.add(('80' if t < 0x6000 else SPACE[b], t & 0x1FFF))
MOD = WRITTEN
def modified(sp, a): return (space(sp, a) or sp, a & 0x1FFF) in MOD
def space(sp, a): return '80' if 0x4000 <= a < 0x6000 else '83' if 0xA000 <= a < 0xC000 and sp in ('80', '83') else sp if 0x6000 <= a < 0x8000 and sp not in ('80', '83') else None
def byte(sp, a): s = space(sp, a) or sp; return MEM[s][a & 0x1FFF]
def word(sp, a): return byte(sp, a) | byte(sp, a + 1) << 8

hooks, roots, jumps, tasks = {}, [], {}, []
def read_hooks(fn):
    """BB:AAAA skip          the routine does nothing here
       BB:AAAA native NAME   call our routine NAME (8-bit registers, ends with rtl) instead, then return
       BB:AAAA inline TEXT   replace the one instruction at this place by TEXT (lines separated by ' ; ')
       BB:AAAA to BB:AAAA    jump to another place
       BB:AAAA root          translate from here, whoever calls it (tasks, routines our code calls)
       BB:AAAA task [B:A]    a task starts here (the game stores this address); translated as B:A if given
       BB:AAAA jumps A,B,..  where the indirect jump at this place can go"""
    for l in open(fn):
        l = re.split(r'(?:^|\s)#\s', l)[0].strip()
        if not l: continue
        f = l.split(None, 2); sp, a = f[0].split(':'); k = (sp, int(a, 16))
        if f[1] == 'root': roots.append(k)
        elif f[1] == 'task': t = f[2].split(':') if len(f) > 2 else (sp, a); t = (t[0], int(t[1], 16)); roots.append(t); tasks.append((k[1], sp, t))
        elif f[1] == 'jumps': jumps[k] = [int(x, 16) for x in f[2].split(',')]
        else: hooks[k] = (f[1], f[2] if len(f) > 2 else '')
read_hooks(sys.argv[2])
FAR = {0x4B63: '81', 0x4B69: '82', 0x4B6F: '86', 0x4803: '81', 0x4806: '82'}
PBMAP = 0x0510                                   # program bank of each page-3 bank, for the dispatcher
lab = lambda sp, a: f'L{sp}_{a:04X}'; labspace = lambda l: tuple((lambda q: (q[0], int(q[1], 16)))(l[1:].split('_')))
NZ_W = {'LDA', 'LDX', 'LDY', 'AND', 'ORA', 'EOR', 'ADC', 'SBC', 'CMP', 'CPX', 'CPY', 'INC', 'DEC', 'INX', 'INY', 'DEX', 'DEY', 'TAX', 'TAY', 'TXA', 'TYA', 'PLA', 'PLX', 'PLY', 'ASL', 'LSR', 'ROL', 'ROR', 'TST', 'PLP'}
NZ_R = {'BEQ', 'BNE', 'BMI', 'BPL', 'PHP', 'BVC', 'BVS'}
def dead(sp, a, what, n=12):
    """Is the register ('NZ', 'A') overwritten before it is read, whatever happens after address a?"""
    for _ in range(n):
        s = space(sp, a)
        if not s or (s, a) in hooks: return False
        d = [byte(sp, a + i) for i in range(4)]; op = OPCODES[d[0]]; m = op.mnemonic
        if what == 'NZ':
            if m in NZ_R: return False
            if m in NZ_W: return True
        else:
            if m in ('LDA', 'CLA', 'PLA', 'TXA', 'TYA', 'TMA') : return True
            if m in ('STA', 'PHA', 'TAX', 'TAY', 'ADC', 'SBC', 'AND', 'ORA', 'EOR', 'CMP', 'BIT', 'TSB', 'TRB', 'SAX', 'SAY') or op.mode == 'acc': return False
        if m in ('JSR', 'BSR', 'RTS', 'RTI', 'BRK') or op.flow in ('call', 'return') or m[:3] in ('BBR', 'BBS'): return False
        if m == 'JMP':
            if op.mode != 'abs': return False
            a = d[1] | d[2] << 8; continue
        if m == 'BRA': a = a + 2 + (d[1] ^ 0x80) - 0x80; continue
        if op.mode == 'rel': return dead(sp, a + 2 + (d[1] ^ 0x80) - 0x80, what, 4) and dead(sp, a + 2, what, 4)
        a += op.size
    return False

R82 = {}                                          # variables inside bank $82: they move to low RAM
def cell82(a): return R82.setdefault(a, None)
out, far, problems, need, seen = {}, set(), [], [], set()   # out: (space, address) -> (lines, next address or None)
NAT = set(); SRCOF = {}; CUR = [None]
def chain(k):
    r = []
    while k and len(r) < 60: r.append(k); k = SRCOF.get(k)
    return " < ".join(f"{s}:{a:04X}" for j, (s, a) in enumerate(r) if j == len(r) - 1 or r[j + 1] and not 0 <= a - r[j + 1][1] <= 4)
def want(sp, a):
    s = space(sp, a)
    if sp == '80' and a in ((0x6CE8, 0x6D00) if TWO else (0x6C9F, 0x6CB7)): s = '82'      # a task of bank $82 that runs in common code
    if s is None: problems.append(f'{sp}: leaves the program to {a:04X}: {chain(CUR[0])}'); return f'Trap'
    if (s, a) not in seen: seen.add((s, a)); need.append((s, a)); SRCOF[s, a] = CUR[0]
    return lab(s, a)
AOPS = {'ORA', 'AND', 'EOR', 'ADC', 'STA', 'LDA', 'CMP', 'SBC'}
def flagsafe(x, sp, nxt):                         # x changes N and Z, the original does not
    return x if dead(sp, nxt, 'NZ') else ['php'] + x + ['plp']
RUN = pickle.load(open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/access/ys1.pickle'), 'rb'))
def own_page(sp, a):
    if sp[0] == 'A': return True
    if sp != '82': return False
    k = 2 << 13 | a & 0x1FFF; return not RUN[0][k] or bool(RUN[1][k] >> 19 & 1)     # never seen, or seen in page 3
BIOS = {0xE0BA: 'Rnd', 0xE0BD: 'Mul8', 0xE0C9: 'Div16', 0xE02D: 'SongFade', 0xE018: 'SongPause', 0xE0AE: 'MaskAddr', 0xE03F: 'VoicePlay', 0xE042: 'VoiceStop', 0xE045: 'VoiceState'}      # the last only in the bosses' own code
KNOWN57 = {('81', 0x7E75 if TWO else 0x7E13)}                        # called with X, Y set by its callers: in hooks.txt
def one(sp, a):
    """65816 lines for the instruction at sp:a, and where it goes on"""
    d = [byte(sp, a + i) for i in range(8)]; op = OPCODES[d[0]]; m, mode, n = op.mnemonic, op.mode, op.size; nxt = a + n; i = m.lower(); t = d[1] | d[2] << 8
    hw = lambda why: (problems.append(f'{sp}:{a:04X} {why}'), ([f'jsl Trap ; {sp}:{a:04X} {why}'], None))[1]
    if m == 'BRK': return [f'jsl Trap'], None
    if m == 'RTS': return ['rts'], None
    if m == 'JSR' or m == 'JMP' and mode == 'abs':
        if 0x4000 <= t < 0x4070 or 0x4800 <= t < 0x4950:                 # through the call table, to something special?
            if byte('80', t) == 0x4C and word('80', t + 1) in (G(0x57E6), G(0x57E2), 0x53F4, 0x53D3, 0x43B2, 0x42E7, 0x4397): t = word('80', t + 1)
        if t in FAR and m == 'JSR':
            if d[3] != 0x80 or d[4] != 2: return hw('far call without address')
            w = d[5] | d[6] << 8; b = FAR[t]
            if b != '86' and w < 0x6000 and byte(b, w) == 0x4C and word(b, w + 1) >= 0x6000: w = word(b, w + 1)   # through the call table
            if b == '86': NAT.add(f'Area_{w:04X}'); return [f'jsl Area_{w:04X}'], a + 7
            if ('80' if w < 0x6000 else b) == '80' or b == sp: return [f'jsr {want(b, w)}'], a + 7
            want(b, w); far.add((b, w)); return [f'jsl F{b}_{w:04X}'], a + 7
        if t == 0x482A: t = 0x53F4
        if t in (0x53D3, 0x53F4) and m == 'JSR':  # four parameters behind the call
            if d[3] != 0x80 or d[4] != 4: return hw('call without four parameters')
            v = [byte(sp, a + 5 + k) for k in range(4)]; x = sum(([f'lda.b #${v[k]:02X}', f'sta.b ${0x3F + k:02X}'] for k in range(4)), [])
            if t == 0x53F4: far.add(('81', 0x6024)); want('81', 0x6024); x += ['jsr L81_6024' if sp == '81' else 'jsl F81_6024']
            return x, a + 9
        if t in (0x402A, 0x43B2) and m == 'JSR':  # go on at the address behind the call
            w = d[5] | d[6] << 8; q = [t for x, _, t in tasks if x == w]; l = want(*q[0]) if q else want(sp, w); return [f'ldy.b #<{l}', f'lda.b #>{l}', f'jsr {want(sp, 0x4373)}'], a + 7
        if t in (0x401B, 0x42E7) and m == 'JSR':  # new task; its address is behind the call
            w = d[5] | d[6] << 8; lo, hi = (f'${w & 255:02X}', f'${w >> 8:02X}') if any(w == x for x, _, _ in tasks) else (lambda l: (f'<{l}', f'>{l}'))(want(sp, w))
            return ['pha', f'lda.b #{lo}', 'sta.b $20', f'lda.b #{hi}', 'sta.b $21', 'pla', f'jsr {want(sp, 0x4302)}'], a + 7
        if t in (0x4397, 0x4027, 0x4B73, 0x4B76): return hw(f'reads behind its call ({t:04X})')
        if t == G(0x57E6) and m == 'JSR' and sp[0] == 'A':     # new task, address in $20: from a table?
            for q in range(a - 10, a - 24, -1):
                e = [byte(sp, q + i) for i in range(10)]
                if e[2] >= 0x60 and e[0] in (0xBD, 0xB9) and e[3:5] == [0x85, 0x20] and e[5] == e[0] and e[8:10] == [0x85, 0x21]:
                    k = e[1] | e[2] << 8; ts = []
                    while (not ts or k < min(ts)) and 0x6000 <= word(sp, k) < 0x8000: ts.append(word(sp, k)); k += 2
                    assert ts, (sp, hex(a)); print(f'table of tasks at {sp}:{e[1] | e[2] << 8:04X}:', ' '.join(f'{x:04X}' for x in ts))
                    for x in ts: EVENTS[int(sp[1:], 16)].add(x); want(sp, x)
                    break
        if t == G(0x57E2) and m == 'JSR':            # new task, address in X:Y
            if byte(sp, a - 4) == 0xA2 and byte(sp, a - 2) == 0xA0:
                w = byte(sp, a - 3) << 8 | byte(sp, a - 1); b = f'{0x80 + d[4]:02X}' if d[3] == 0xA9 and d[5:7] == [0x4C, 0xAA] else sp
                if sp[0] != 'A' and not any(x == w for x, _, _ in tasks): k = ('80' if w < 0x6000 else b, w); tasks.append((w, b, k)); print(f'task {k[0]}:{w:04X} made at {sp}:{a:04X}'); want(*k)
                elif sp[0] == 'A': EVENTS[int(sp[1:], 16)].add(w); want(sp, w)
            elif (sp, a) not in KNOWN57: problems.append(f'{sp}:{a:04X} new task with an address from elsewhere')
        if t in BIOS and (t != 0xE0AE or sp[0] == 'A'): NAT.add(BIOS[t]); return [f'jsl {BIOS[t]}'] + (['rts'] if m == 'JMP' else []), nxt if m == 'JSR' else None
        if t >= 0xE000: return hw(f'BIOS {t:04X}')
        return [f'{i} {want(sp, t)}'], nxt if m == 'JSR' else None
    if m == 'BSR': return [f'jsr {want(sp, nxt + (d[1] ^ 0x80) - 0x80)}'], nxt
    if m == 'BRA': return [('bra', want(sp, nxt + (d[1] ^ 0x80) - 0x80))], None
    if mode == 'rel': return [(i, want(sp, nxt + (d[1] ^ 0x80) - 0x80))], nxt
    if mode in ('ind', 'indx'):
        ts = jumps.get((sp, a)) or [q[0] * 0x2000 + q[2] for q in A['tables'].get(((a >> 13), SRC[sp], a & 0x1FFF), [])]
        if not ts and sp[0] == 'A' and t == 0x2000: return ['lda.b $00', 'sta.b $44', 'lda.b $01', 'sta.b $45', 'jsl AreaEvent', 'rts'], None   # what a person does when spoken to
        if not ts: return hw(f'indirect jump {t:04X}')
        if mode == 'indx':
            k = [word(sp, t + 2 * j) for j in range(len(ts))]
            return [('jmpx', [want(sp, q) for q in k])], None
        x = ['rep #$20', '.ACCU 16', f'lda.w ${t - 0x2000 if t < 0x2200 else t:04X}']
        for q in dict.fromkeys(ts): x += [f'cmp.w #${q:04X}', 'bne +', 'sep #$20', '.ACCU 8', f'jmp {want(sp, q)}', '+', '.ACCU 16']
        return x + ['sep #$20', '.ACCU 8', 'jsl Trap'], None
    if m[:3] in ('RMB', 'SMB'):
        x = [f'lda.b #${1 << int(m[3]):02X}', f'{"trb" if m[0] == "R" else "tsb"}.b ${d[1]:02X}']
        if not dead(sp, nxt, 'A'): x = ['pha'] + x + ['pla']
        return flagsafe(x, sp, nxt), nxt
    if m[:3] in ('BBR', 'BBS'):
        to = nxt + (d[2] ^ 0x80) - 0x80; l = want(sp, to); bit = 1 << int(m[3]); A_ = dead(sp, nxt, 'A') and dead(sp, to, 'A'); F = dead(sp, nxt, 'NZ') and dead(sp, to, 'NZ'); take = 'beq' if m[2] == 'R' else 'bne'
        t0 = [f'lda.b #${bit:02X}', f'bit.b ${d[1]:02X}']
        if A_ and F: return t0 + [(take, l)], nxt
        pre = ([] if F else ['php']) + ([] if A_ else ['pha']); post = ([] if A_ else ['pla']) + ([] if F else ['plp'])
        return pre + t0 + [{'beq': 'bne +', 'bne': 'beq +'}[take]] + post + [f'jmp {l}', '+'] + post, nxt
    if m in ('CLA', 'CLX', 'CLY'): return flagsafe([f'ld{i[2]}.b #0'], sp, nxt), nxt
    if m in ('SAX', 'SAY', 'SXY'):
        return flagsafe({'SAX': ['pha', 'txa', 'plx'], 'SAY': ['pha', 'tya', 'ply'], 'SXY': ['phx', 'phy', 'plx', 'ply']}[m], sp, nxt), nxt
    if m in ('CSH', 'CSL', 'SEI', 'CLI', 'NOP'): return [], nxt
    if m in ('TAM', 'TMA', 'ST0', 'ST1', 'ST2', 'SET', 'TSX', 'TXS', 'RTI', 'SED', '???') or mode == 'block':
        if m == 'TII' and 0x2000 <= t < 0x8000: return hw('block copy')
        return hw(m + (f' {t:04X}' if mode == 'block' else f' #{d[1]:02X}' if m[0] == 'T' else ''))
    if m == 'TST':
        zp = mode.startswith('immzp'); x = ',x' if mode.endswith('x') else ''; w = d[2] if zp else d[2] | d[3] << 8
        ad = f'bit.b ${w:02X}{x}' if zp else f'bit.w ${loc(sp, w, a)}{x}'
        if dead(sp, nxt, 'A'): return [f'lda.b #${d[1]:02X}', ad], nxt
        return ['sta.w TMPA', f'lda.b #${d[1]:02X}', ad, 'php', 'lda.w TMPA', 'plp'], nxt
    if mode in ('imp', 'acc'): return [i + (' a' if mode == 'acc' else '')], nxt
    if mode == 'imm':
        if modified(sp, a + 1): return [f'{i}.w ${loc(sp, a + 1, a)}'], nxt
        return [f'{i}.b #${d[1]:02X}'], nxt
    if n == 2:
        if modified(sp, a + 1): return hw('modified zero page address')
        if mode in ('izy', 'izp') and m in AOPS and m != 'STA' and own_page(sp, a):      # the pointer may point into the bank's own page
            return [f'pea ${(0x100 if mode == "izy" else 0) + d[1]:04X}', f'jsl Get{"82" if sp == "82" else "86"}', f'{i}.w TMPX'], nxt
        return [i + {'zp': '.b $%02X', 'zpx': '.b $%02X,x', 'zpy': '.b $%02X,y', 'izp': ' ($%02X)', 'izx': ' ($%02X,x)', 'izy': ' ($%02X),y'}[mode] % d[1]], nxt
    if mode in ('abs', 'absx', 'absy'):
        if modified(sp, a + 1) or modified(sp, a + 2): return hw(f'modified address {m} {t:04X}')
        if t < 0x2000: return hw(f'I/O {t:04X} {m}')
        x = {'abs': '', 'absx': ',x', 'absy': ',y'}[mode]
        if sp == '82' and 0x6000 <= t < 0x8000 and t not in VAR82: return own82(sp, a, m, i, mode, t, nxt), nxt
        if sp == '80' and 0x6000 <= t < 0x8000 or t >= 0x8000 and not (sp == '83' and 0xA000 <= t < 0xC000): return hw(f'address {t:04X} {m}')
        return [f'{i}.w ${loc(sp, t, a)}{x}'], nxt
    return hw(f'{m} {mode}')
VAR82 = {0x6446, 0x6720, 0x687A, 0x6EE4, 0x6EE6, 0x6EFC, 0x6F18, 0x6F29, 0x6F36, 0x6F3A, 0x6F3E, 0x6F4F} if TWO else {0x643A, 0x6D5F, 0x6EB1, 0x6EB3, 0x6EC9, 0x6EE6, 0x6EF3}
BASE82 = 0x0500; CELL82 = {a: BASE82 + k for k, a in enumerate(sorted(VAR82))}
def loc(sp, t, a):
    if t < 0x2000: problems.append(f'{sp}:{a:04X} I/O {t:04X}')
    if 0x2000 <= t < 0x2200: return f'{t - 0x2000:04X}'
    if sp[0] == 'A' and 0x6000 <= t < 0x8000: return f'{t + 0x8000:04X}'       # the area's page lies at $E000
    if sp == '82' and 0x6000 <= t < 0x8000: return f'{CELL82[t]:04X}' if t in CELL82 else (problems.append(f'{sp}:{a:04X} variable {t:04X}'), '0000')[1]
    return f'{t:04X}'
def own82(sp, a, m, i, mode, t, nxt):             # tables of bank $82 stay in ROM: long addresses
    l = f'IMG82+${t - 0x6000:04X}'
    if m in AOPS:
        if mode == 'abs': return [f'{i}.l {l}']
        if mode == 'absx': return [f'{i}.l {l},x']
        if m == 'LDA': return ['phx', 'tyx', f'lda.l {l},x', 'plx'] + ([] if dead(sp, nxt, 'NZ') else ['ora.b #0'])
        return ['phx', 'tyx', f'{i}.l {l},x', 'php', 'sta.w TMPA', 'lda 2,s', 'tax', 'lda.w TMPA', 'plp', 'sta.w TMPA', 'plx', 'lda.w TMPA'] if m == 'STA' else ['stx.w TMPX', 'tyx', f'{i}.l {l},x', 'php', 'ldx.w TMPX', 'plp']
    if m in ('LDX', 'LDY'):
        r = m[2].lower(); ix = {'abs': '', 'absx': ',x', 'absy': ',x'}[mode]
        pre = ['tyx'] if mode == 'absy' else []
        return ['pha'] + pre + [f'lda.l {l}{ix}', f'ta{r}', 'pla', f'in{r}', f'de{r}']
    if m == 'BIT': return ['pha', f'lda.l {l}{",x" if mode == "absx" else ""}', 'sta.w TMPX', 'pla', 'bit.w TMPX']
    problems.append(f'82:{a:04X} {m} {mode} {t:04X} on its own page'); return ['jsl Trap']

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
EVENTS = {n: set() for n in AREAS}; ACT = {}; TALK = []
if AREAS:                                         # what the areas' data points to: the routines of the scenes' trigger zones
    import ysscenes as Y
    disc = open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read()
    if TWO: Y.SCENES = 56
    for i, (f, k) in enumerate(Y.scene_table(disc, 0x30, 0x5783) if TWO else Y.scene_table(disc)):
        if f in EVENTS and (48 <= i < 56 if TWO else 64 <= i < 73): ar = Y.Area(disc, f); EVENTS[f].add(ar.u(ar.u((8 + k) * 2) + 7))       # a house: the routine of its people
        if f in EVENTS and (i < 48 if TWO else Y.playable(None, i)):
            ar = Y.Area(disc, f); sc = Y.Scene(ar, k); EVENTS[f] |= {x for t in sc.trig for x in t[4:6]}; ph = ar.u(sc.map + 11); PHASE = [ar.u(ph + 1 + 2 * z) for z in range(ar.ev[ph])] if ph < 0x7FF0 and ar.ev[ph] < 12 else []; EVENTS[f] |= {x for x in PHASE if 0x6000 <= x < 0x8000}; q = sc.actors          # (PHASE: entrance $80 and up, a saved game: a routine for every phase $31BF of the scene, $81:714C)
            while ar.ev[q + 2] != 0xFF:            # actor list: routine, priority, bank, wait, count, parameters
                w, b = ar.u(q), 0x80 + ar.ev[q + 3]
                if b == 0x86 and w >= 0x6000:
                    EVENTS[f].add(w); v = ar.u(q + 14) if ar.ev[q + 5] >= 10 else 0      # parameters 8 and 9: a routine of its own
                    if 0x6000 <= v < 0x8000 and w not in (): EVENTS[f].add(v)
                elif (w, b) not in ACT: ACT[w, b] = (f, i)
                v = ar.u(q + 17) if ar.ev[q + 5] >= 13 else 0        # parameters 11 and 12: what happens when he is spoken to
                if 0x6000 <= v < 0x8000 and v not in EVENTS[f]: EVENTS[f].add(v); TALK.append(f'{f:02X}:{v:04X} (scene {i})')
                q += 6 + ar.ev[q + 5]
if TWO: EVENTS.get(0x3C, set()).discard(0x79D1)          # a parameter that only looks like an address: data lies there
if TALK: print(len(TALK), 'routines of people who are spoken to:', ' '.join(TALK))
VEC = range(0x7F00, 0x7F24 if TWO else 0x7F2D, 3)                    # the area's call table
for n in AREAS:
    for v in VEC:
        if byte(f'A{n:02X}', v) == 0x4C: want(f'A{n:02X}', v)
    for x in sorted(EVENTS[n]): want(f'A{n:02X}', x)
have = {(a, sp) for a, sp, _ in tasks}
for (w, b), who in sorted(ACT.items()):            # actors whose routine is in the program itself
    if not any(a == w for a, _ in have): print(f'actor routine {b:02X}:{w:04X} (file {who[0]:02X}, scene {who[1]}) is not in hooks.txt')
for sp, a in roots: want(sp, a)
while need:
    sp, a = need.pop(); CUR[0] = (sp, a)
    h = hooks.get((sp, a)); nx = None
    if h and h[0] == 'skip': x = ['rts']
    elif h and h[0] == 'native': NAT.add(h[1]); x = [f'jsl {h[1]}', 'rts']
    elif h and h[0] == 'to': s2, a2 = h[1].split(':'); x = [f'jmp {want(s2, int(a2, 16))}']
    elif h and h[0] == 'inline':
        x = [l.strip() for l in h[1].split(' ; ')]; nx = a + OPCODES[byte(sp, a)].size; NAT |= {l.split()[1] for l in x if l.startswith('jsl ') and l.split()[1][0].isupper()}
        if x[-1] in ('rts', 'rtl') or x[-1].startswith('jmp '): nx = None
        if x[-1].startswith('next '): nx = int(x.pop().split()[1], 16)
    else: x, nx = one(sp, a)
    out[sp, a] = (x, nx)
    if nx is not None: want(sp, nx)

own = {x for x, _, _ in tasks if x >= 0x6000}
for k, v in EVENTS.items():
    if v & own: print(f'area {k:02X}: addresses that are also tasks of the program: {[hex(x) for x in v & own]} (FindTask asks who calls)')
# --- sizes, branches that are too long
SZ = {'b': 2, 'w': 3, 'l': 4}
def size(l):
    if isinstance(l, tuple): return 3 + 2 * len(l[1]) if l[0] == 'jmpx' else 2
    f = l.split(' ;')[0].split()
    if not f or f[0][0] in '.+-' or f[0].endswith(':'): return 0
    o = f[0]; ar = f[1] if len(f) > 1 else ''
    if '.' in o: return SZ[o.split('.')[1]] + (0)
    if o in ('jsl', 'jml'): return 4
    if o in ('jsr', 'jmp', 'pea', 'per', 'brl', 'mvn'): return 3
    if o in ('rep', 'sep') or o[0] == 'b' and o not in ('bit',) or ar.startswith(('(', '#', '1', '2')): return 2
    return 1
def layout(sp, base):
    ks = sorted(k for k in out if k[0] == sp); long = set(); pos = {}
    while True:
        p = base
        for j, k in enumerate(ks):
            pos[k] = p; x, nx = out[k]
            for q, l in enumerate(x): p += (5 if l[0] != 'bra' else 3) if (k, q) in long else size(l)
            if nx is not None and (j + 1 == len(ks) or ks[j + 1][1] != nx): p += 3
        new = set()
        for k in ks:
            p = pos[k]
            for q, l in enumerate(out[k][0]):
                if isinstance(l, tuple) and l[0] != 'jmpx' and (k, q) not in long:
                    t = pos.get(labspace(l[1])) if l[1][0] == 'L' else None
                    if t is None or abs(t - p) > 118: new.add((k, q))
                p += (5 if l[0] != 'bra' else 3) if (k, q) in long else size(l)
        if not new: return ks, long, p_end(ks, long, pos)
        long |= new
def p_end(ks, long, pos):
    if not ks: return 0
    k = ks[-1]; return pos[k] + sum((5 if l[0] != 'bra' else 3) if (k, q) in long else size(l) for q, l in enumerate(out[k][0])) + 3
INV = {'beq': 'bne', 'bne': 'beq', 'bcc': 'bcs', 'bcs': 'bcc', 'bpl': 'bmi', 'bmi': 'bpl', 'bvc': 'bvs', 'bvs': 'bvc'}
def text(sp, base):
    ks, long, end = layout(sp, base); r = []
    for j, k in enumerate(ks):
        r.append(f'{lab(*k)}:'); x, nx = out[k]
        for q, l in enumerate(x):
            if isinstance(l, tuple) and l[0] == 'jmpx': r += [f'  jmp (T{sp}_{k[1]:04X},x)', f'T{sp}_{k[1]:04X}:'] + [f'  .dw {t}' for t in l[1]]
            elif isinstance(l, tuple) and (k, q) in long: r += [f'  jmp {l[1]}'] if l[0] == 'bra' else [f'  {INV[l[0]]} +', f'  jmp {l[1]}', '+']
            elif isinstance(l, tuple): r.append(f'  {l[0]} {l[1]}')
            else: r.append(l if l[0] in '+.' else '  ' + l)
        if nx is not None and (j + 1 == len(ks) or ks[j + 1][1] != nx): r.append(f'  jmp {lab(space(sp, nx), nx)}')
    return r, end
if '--report' in sys.argv:
    cnt = pickle.load(open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/access/ys1.pickle'), 'rb'))
    for p in problems: print(p, "   via", chain((p[:2], int(p[3:7], 16))) if p[2] == ":" and p[3:7].isalnum() else "")
    print({s: sum(k[0] == s for k in out) for s in SRC}, 'instructions; far entries', len(far), '; native', sorted(NAT))
AT = {}
T80, e80 = text('80', 0x8000); T81, e81 = text('81', e80 + 0x80); T82, e82 = text('82', e80 + 0x80); T83, e83 = text('83', e80 + 0x80)
print(f'common ends at {e80:04X}, bank 81 at {e81:04X}, bank 82 at {e82:04X}, bank 83 at {e83:04X}; {len(problems)} problems')
F81 = [s for b, w in sorted(far) if b == '81' for s in (f'F81_{w:04X}:', f'  jsr L81_{w:04X}', '  rtl')]; F82 = [s for b, w in sorted(far) if b == '82' for s in (f'F82_{w:04X}:', f'  jsr L82_{w:04X}', '  rtl')]
json.dump(dict(common=T80, p81=T81 + F81, p82=T82 + F82, e80=e80, tasks=[(a, 0 if a < 0x6000 else int(sp, 16), lab(*t)) for a, sp, t in tasks], cells82={f'{a:04X}': c for a, c in CELL82.items()}, native=sorted(NAT), labels=sorted(f'{s}:{a:04X}' for s, a in out)), open(sys.argv[4], 'w'))
# --- the assembly source: common code (bank 1 = \$A1; mkrom.py copies it to banks 2 and 6), bank $81 behind it, bank $82 in bank 2, its tables in bank 3
org = e80 + 0x80 - 0x8000
def section(n, bank, at, lines): return [f'.BANK {bank} SLOT 0', f'.ORG ${at:04X}', f'.SECTION "{n}" FORCE', '.ACCU 8', '.INDEX 8'] + lines + ['.ENDS']
src = ['; made by port/translate.py from the disc: do not publish', '.BASE $A0', '.DEFINE LOGICSIZE $%04X' % org]
src += section('logic0', 1, 0, T80 + ['RunLogic:', '  jsr L80_4274', '  jsr L80_4EAD', '  rtl', 'NewScene:', f'  jsr L80_{G(0x5D22):04X}', '  rtl']) + section('logic1', 1, org, T81 + F81) + section('logic2', 2, org, T82 + F82)
for j, n in enumerate(AREAS):                     # areas: bank 6. A table of calls, a table of events, the code
    s = f'A{n:02X}'; head = 4 * len(VEC) + 4 * len(EVENTS[n]) + 3; bk = next(b for b in ((6, 14, 22, 30, 38) if not TWO else (6, 14, 22, 30, 38, 46, 54, 62)) if text(s, AT.get(b, e80 + 0x80) + head)[1] < 0xFFC0)
    T, e = text(s, AT.get(bk, e80 + 0x80) + head); at = AT.get(bk, e80 + 0x80) - 0x8000; AT[bk] = e + 0x40
    ev = [f'V{s}:'] + [q for v in VEC for q in ((f'  jsr {lab(s, v)}', '  rtl') if (s, v) in out else ('  rtl', '  rtl', '  rtl', '  rtl'))] + ['  rts', f'E{s}:'] + [f'.dw ${x:04X}, {lab(s, x)}' for x in sorted(EVENTS[n])] + ['.dw 0']
    src += section(s, bk, at, ev + T); print(f'area {n:02X} bank {0xA0 + bk:02X} ends at {e:04X}, {len(EVENTS[n])} events')
src += section('logic3', 3, org, T83 + ['LogicStart:', '  jsr L80_499E', '  rtl'])
cells = ['CELLS82:'] + [q for a, c in CELL82.items() for q in (f'  lda.l IMG82+${a - 0x6000:04X}', f'  sta.w ${c:04X}')] + ['  rts']      # called by native code, 8 bits
dump = lambda b: ['.db ' + ', '.join(f'${v:02X}' for v in b[k:k + 16]) for k in range(0, len(b), 16)]
src += section('image80', 7, 0, ['IMG80:'] + dump(MEM['80'] + MEM['81'] + MEM['83']))
src += section('image82', 4, 0, ['IMG82:'] + ['.db ' + ', '.join(f'${v:02X}' for v in MEM['82'][k:k + 16]) for k in range(0, 0x2000, 16)])
src += section('cells82', 5, 0x1800, cells + ['CELLTAB:'] + [f'  .dw ${a:04X}, ${c:04X}' for a, c in CELL82.items()] + ['  .dw 0'])      # (the table for texts that the program changes: ReadText)
src += section('tasks', 4, 0x2000, ['TASKS:'] + [f'.dw ${a:04X}, ${0 if a < 0x6000 else int(sp, 16):02X}, {lab(*t)}' for a, sp, t in tasks] + ['.dw 0'] + ['AREAS:'] + [f'.db ${n:02X}\n.dl VA{n:02X}\n.dw EA{n:02X}' for n in AREAS] + ['.db 0'])
open(sys.argv[3], 'w').write('\n'.join(src) + '\n')
