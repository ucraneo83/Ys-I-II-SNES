#!/usr/bin/env python3
"""drumpack.py pack BOOK OUT.drums | unpack FILE.drums | list FILE.drums      the drums of one game's songs as one file (docs/DRUMS.md).
In it, for each song: the drum sounds, every stroke, and the packed recording without its drums: all that port/build_drums.sh (Ys I) and port/build_drums2.sh (Ys II) need, so that a build needs neither the separation of the recording nor
what follows it. unpack writes to ~/ys/drums or ~/ys/drums2 and never changes a file that is there and differs. Made from the disc's own music: a pack is private like the ROM, never in the repository (*.drums is ignored)."""
import os, re, sys, zipfile
H = os.path.expanduser(os.environ.get('YS_HOME', '~/ys')); BASE = ('ram.bin', 'd.txt', 'meta.txt', 'stream.bin', 'timing.txt')
BOOKS = {'1': ('drums', (3, 4, 5, 7, 17, 19), BASE), '2': ('drums2', (8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 20), BASE + ('stream.txt', 'div.txt'))}
names = lambda b: [f'{n}/{f}' for n in BOOKS[b][1] for f in BOOKS[b][2]]

def pack(b, out):
    with zipfile.ZipFile(out + '.new', 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        def put(name, data): z.writestr(zipfile.ZipInfo(name), data, zipfile.ZIP_DEFLATED, 9)          # (without the time: the same drums give the same file)
        put('book', b.encode())
        for f in names(b): put(f, open(f'{H}/{BOOKS[b][0]}/{f}', 'rb').read())
    os.replace(out + '.new', out); print(f'{out}: book {b}, {len(BOOKS[b][1])} songs, {os.path.getsize(out) // 1024} KB')

def load(path):
    try:
        with zipfile.ZipFile(path) as z:
            b = z.read('book').decode() if 'book' in z.namelist() else ''
            if b not in BOOKS or sorted(z.namelist()) != sorted(['book'] + names(b)): sys.exit(f'{path}: not a whole pack of drums')
            if sum(i.file_size for i in z.infolist()) > 64 << 20: sys.exit(f'{path}: too large')
            return b, {f: z.read(f) for f in names(b)}          # (zip checks every file's CRC32)
    except (zipfile.BadZipFile, zipfile.zlib.error, EOFError, UnicodeDecodeError, NotImplementedError, RuntimeError) as e: sys.exit(f'{path}: damaged ({e})')

def unpack(path):
    b, files = load(path); to = f'{H}/{BOOKS[b][0]}'; other = [f for f, d in files.items() if os.path.exists(f'{to}/{f}') and open(f'{to}/{f}', 'rb').read() != d]
    if other: sys.exit(f'{to} has other drums already ({", ".join(other[:4])}{" ..." if len(other) > 4 else ""}): nothing was changed')
    for f, d in files.items():
        os.makedirs(os.path.dirname(f'{to}/{f}'), exist_ok=True)
        if not os.path.exists(f'{to}/{f}'): open(f'{to}/{f}.new', 'wb').write(d); os.replace(f'{to}/{f}.new', f'{to}/{f}')
    print(f'{path}: {len(BOOKS[b][1])} songs of book {b} -> {to}')

if __name__ == '__main__':
    a = sys.argv[1:]
    if len(a) == 3 and a[0] == 'pack' and a[1] in BOOKS: pack(a[1], a[2])
    elif len(a) == 2 and a[0] == 'unpack': unpack(a[1])
    elif len(a) == 2 and a[0] == 'list': b, f = load(a[1]); print(f'book {b}: songs {", ".join(map(str, BOOKS[b][1]))}; {sum(map(len, f.values())) // 1024} KB unpacked')
    else: sys.exit(__doc__)
