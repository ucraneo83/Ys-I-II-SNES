-- the title as a player meets it. YS_WAY: whole = the opening is skipped, the title is watched, waited at, START, the menu tried out, Beginning chosen; quick = START as early as possible; idle = nobody presses anything (does the opening come again?);
-- continue = with a saved game. A picture at every station and every YS_EVERY pictures, and what the program's variables say -> YS_OUT/title.txt
local ram, f, way, out = emu.memType.snesWorkRam, 0, os.getenv("YS_WAY"), os.getenv("YS_OUT"); local E = tonumber(os.getenv("YS_EVERY") or "0"); local function b(a) return emu.read(a, ram) end
local o = io.open(out .. "/title.txt", "w"); local V = {}; for l in io.lines(os.getenv("YS_VARS")) do local k, v = l:match("(%S+) (%d+)"); V[k] = tonumber(v) end
local function shot(n) local p = io.open(out .. "/" .. n .. ".png", "wb"); p:write(emu.takeScreenshot()); p:close() end
local W = {whole = "start@op w400 wait@pause shot:goddess w120 a w330 shot:menu right shot:right left shot:left down shot:steps a shot:calm a shot:original up shot:up b wait@film w200 shot:beginning start wait@off w400 shot:game",
  quick = "start@op w90 start wait@menu w20 shot:menu b wait@film w60 start wait@off w400 shot:game", idle = "start@op wait@pause w2100 shot:late w400 shot:again", continue = "start@op w90 start wait@menu w20 shot:menu start wait@off w500 shot:game"}
local S, i, since, press, titlef, t = {}, 1, 0, nil, nil, 0; for w in W[way]:gmatch("%S+") do S[#S + 1] = w end; local held = 0; local waited = 0
emu.addEventCallback(function() f = f + 1; local on = b(0x1B7D) ~= 0; local s = S[i]; since = since + 1; local function nxt() o:write(string.format("%d %s | film %d number %d pause %d end %d row %d calm %d nosave %d scene %d\n", f, s, b(0x1B7D), b(0x1BA8), b(0x1BAA), b(0x1B87), b(0x1BB0), b(0x1B79), b(0x1B7E), b(V.scene))); o:flush(); i = i + 1; since = 0 end
  if held > 0 then held = held - 1 end; if on and b(0x1BAA) == 1 then waited = waited + 1 end
  if E > 0 and on and b(0x1BA8) >= 3 then t = t + 1; if t % E == 0 then shot(string.format("t%05d", t)) end end
  if not s then if held == 0 then local w = io.open(out .. "/waited.txt", "w"); w:write(waited .. "\n"); w:close(); o:write("done\n"); o:close(); emu.stop(0) end; return end
  if s == "start@op" then if f > 300 and on then press = "start"; held = 6; nxt() end
  elseif s:sub(1, 5) == "wait@" then local w = s:sub(6); if w == "pause" and on and b(0x1BAA) == 1 or w == "menu" and on and b(0x1BA8) >= 3 and b(0x1B87) == 1 or w == "off" and not on or w == "film" and on and b(0x1BA8) == 1 and since > 30 then nxt() end
  elseif s:sub(1, 5) == "shot:" then if since >= 12 then shot(s:sub(6)); nxt() end
  elseif s:match("^w%d+$") then if since >= tonumber(s:sub(2)) then nxt() end
  elseif held == 0 then if since == 1 then press = s; held = 6 elseif since > 14 then nxt() end end
  if f > 16000 then shot("stopped"); o:write("stopped at " .. s .. "\n"); o:close(); emu.stop(1) end end, emu.eventType.endFrame)
emu.addEventCallback(function() local q = {}; for _, k in ipairs({"a", "b", "x", "y", "l", "r", "start", "select", "up", "down", "left", "right"}) do q[k] = held > 0 and press == k end; emu.setInput(q, 0) end, emu.eventType.inputPolled)
