-- the tests do not watch the cutscenes: a mark that the program reads while it starts (film.asm). YS_FILM_END=1: only the first 10 seconds, the ending is played
do local f, e = 0, os.getenv("YS_FILM_END"); emu.addEventCallback(function() f = f + 1; local ram = emu.memType.snesWorkRam
  if e and f >= 600 then if f == 600 then emu.write(0x1FFF4, 0, ram) end elseif f < 60 or f % 30 == 0 then emu.write(0x1FFF4, 0xA5, ram) end end, emu.eventType.endFrame) end
