#!/usr/bin/env bash
# the SNES sound chip of Mesen 2 alone, as a program: dspplay ARAM.bin EVENTS.txt SECONDS OUT.s16   (EVENTS: sample number, register, value, in order; 32000 samples a second, stereo). A local test tool, not distributed (Mesen: GPL 3)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); B=${YS_CHIP:-$YS_HOME/notes2}; M=${YS_MESEN:-$HOME/emu/Mesen2}; mkdir -p $B/stub/SNES $B/stub/Shared $B/stub/Utilities; cd $B
cat > stub/pch.h <<'C'
#pragma once
#include <cstdint>
#include <cstring>
#include <cstdio>
#include <cstdlib>
#include <algorithm>
#include <vector>
#include <memory>
using std::unique_ptr;
#define __forceinline inline
#define SV(x) (void)(x)
#define SVI(x) (void)(x)
#define SVArray(x, n) (void)(x)
C
cat > stub/Utilities/ISerializable.h <<'C'
#pragma once
class Serializer; class ISerializable { public: virtual void Serialize(Serializer& s) = 0; virtual ~ISerializable() {} };
C
cat > stub/Utilities/Serializer.h <<'C'
#pragma once
class Serializer {};
C
cat > stub/Shared/EmuSettings.h <<'C'
#pragma once
#include "pch.h"
enum class DspInterpolationType { Gauss, Cubic, Sinc, None };
struct SnesConfig { DspInterpolationType InterpolationType = DspInterpolationType::Gauss; uint32_t ChannelVolumes[8] = {100,100,100,100,100,100,100,100}; };
class EmuSettings { SnesConfig c; public: SnesConfig& GetSnesConfig() { return c; } };
C
cat > stub/Shared/Emulator.h <<'C'
#pragma once
#include "Shared/EmuSettings.h"
enum class MemoryType { SpcDspRegisters };
class Emulator { EmuSettings s; public: EmuSettings* GetSettings() { return &s; } void RegisterMemory(MemoryType, void*, int) {} };
C
cat > stub/SNES/SnesConsole.h <<'C'
#pragma once
class SnesConsole { public: void InitializeRam(void* p, int n) { memset(p, 0, n); } };
C
cat > stub/SNES/Spc.h <<'C'
#pragma once
#include "pch.h"
class Spc { public: uint8_t ram[65536]; uint8_t DspReadRam(uint16_t a) { return ram[a]; } void DspWriteRam(uint16_t a, uint8_t v) { ram[a] = v; } };
C
cat > main.cpp <<'C'
#include "pch.h"
#include "SNES/DSP/Dsp.h"
#include "SNES/Spc.h"
#include "SNES/SnesConsole.h"
#include "Shared/Emulator.h"
int main(int c, char** v) {
  static Spc spc; SnesConsole con; static Emulator emu; FILE* f = fopen(v[1], "rb"); if (!f || fread(spc.ram, 1, 65536, f) != 65536) return 1; fclose(f); static Dsp dsp(&emu, &con, &spc); dsp.Reset();
  f = fopen(v[2], "r"); long t; int r, x; bool more = fscanf(f, "%ld %d %d", &t, &r, &x) == 3; long n = (long)(atof(v[3]) * 32000); FILE* o = fopen(v[4], "wb");
  for (long i = 0; i < n; i++) { int q = 0; while (more && t <= i && q++ < 64) { dsp.Write(r, x); more = fscanf(f, "%ld %d %d", &t, &r, &x) == 3; } dsp.ResetOutput(); for (int k = 0; k < 32; k++) dsp.Exec(); fwrite(dsp.GetSamples(), 2, 2, o); }
  fclose(o); return 0; }
C
S=$M/Core; mkdir -p src/SNES; cp -r $S/SNES/DSP src/SNES/; rm -f src/SNES/DSP/*.o
g++ -O2 -w -std=c++17 -Istub -Isrc main.cpp src/SNES/DSP/Dsp.cpp src/SNES/DSP/DspVoice.cpp -o dspplay && gcc -O2 -w "$HERE/brr.c" -lm -o brr
