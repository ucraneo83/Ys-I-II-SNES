# Building the ROMs

## What you need
* **Your own disc** *Ys Book I & II* (USA, TurboGrafx-CD) as a CHD image (version 5, as `chdman createcd` makes it). The build checks that it is this disc; the Japanese one will not do.
* **Linux**, or WSL on Windows. About 2 GB free in `YS_HOME` (default `~/ys`), and about half an hour to an hour the first time, depending on the computer.
* `git`, `gcc`, `python3` with `numpy` and `Pillow` (Ubuntu: `sudo apt install git gcc python3-numpy python3-pil`).
* **[PVSnesLib](https://github.com/alekmaul/pvsneslib)** 4.x, for its WLA DX assembler: unpack a release for Linux to `~/ys/tools/pvsneslib`, or set `PVSNESLIB_HOME` to where you have it.

Folder names must not contain spaces.

## Build
```
./build_all.sh "/path/to/Ys Book I & II.chd"
```
The ROMs are then in `release/Ys Book I/` and `release/Ys Book II/`. If it stops, start it again: it goes on where it was. `YS_HOME=/other/folder ./build_all.sh ...` works in another folder.

What it does:
1. fetches PCERecomp and YsRecomp (Fabiano Gelain, MIT) at fixed versions: an emulation of the console and recorded play sessions of the original;
2. reads the disc: data, tracks, and which parts of the program are code (`port/analyse.py`) and what they touch while they run (`port/run_access.sh`);
3. lets the original's sound driver play every sound once and writes down what it does (`port/run_snd_all.sh`, `port/snd2.sh`);
4. decodes the CD's music and speech and packs them for the SNES's sound chip (`tools/build_msu.py`, `tools/build_stream.py`);
5. lets the original play its cutscenes and records what the video chip shows (`port/record_all.sh`), then turns that into data for the SNES (`tools/conv_film.py`);
6. converts maps and pictures, translates the program, assembles and joins everything (`tools/build.sh`, `tools/build2.sh`).

After a change in `src` or `port/hooks*.txt`: `tools/build.sh code` or `tools/build2.sh code`.

The checksum at the end can differ from somebody else's: the music is packed with fast arithmetic that rounds differently from processor to processor.

## The drums (optional)
Compression takes most of the treble out of the CD's songs. With this step the SNES's sound chip plays the drums itself, and only the rest of each song comes from the compressed recording. The drums are made from your own disc; they are not in this repository.

After `build_all.sh` has run once (it takes the songs from the disc):

```
python3 -m venv ~/drumpy
~/drumpy/bin/pip install torch demucs scipy soundfile numpy
YS_PY=~/drumpy/bin/python tools/drums/make_drums.sh
./build_all.sh "Ys Book I & II.chd"
```

* It works through 17 songs and takes one to two hours on a small computer. Stopped or broken off: start it again, it goes on with the song it was at. Single songs: `make_drums.sh 1:17 2:13` (book:song).
* It needs g++ and git, about 2 GB of free memory for the separation and 1.5 GB of disk. [Demucs](https://github.com/adefossez/demucs), which separates the drums from the other instruments, fetches its model the first time; the script fetches the sound chip's emulation out of Mesen 2.
* Tried on one computer only: Linux programs under WSL, the separation by a Python on Windows (Demucs 4.1.0). The installation above, all of it on Linux, has not been tried yet.
* Your drums will not be bit for bit those of the released ROMs: two songs of Book I there were made with a person listening, and the separation differs a little from computer to computer.
Without this step everything works as before, with the songs as plain recordings: `build_all.sh` does that by itself. 
How it works: [DRUMS.md](DRUMS.md).

## Tests
`port/run_round.sh` (Book I) and `port/round2.sh` (Book II) compare the ROMs with the original: memory after every step, pictures dot by dot, sounds, cutscenes, saved games; a scripted player walks through the games;
deliberately broken ROMs have to be noticed. They need more than the build does:
* a build of [Mesen 2](https://github.com/SourMesen/Mesen2) that runs without a window, takes `HOME ROM SCRIPT.lua SECONDS`, and knows 8 MB ExLoROM cartridges, as `$YS_EMU/mesenh-exlo` (default folder `~/emu/harness`). It is not part of this project;
* PCERecomp built with its own CMake files (`build/pce_trace`);
* for the sound tests, the Snes9x core of RetroArch and `ffmpeg`.
