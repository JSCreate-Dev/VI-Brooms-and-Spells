--!strict
-- The spell book and the spell wheel for the Elder Wand. A script of its own: the wand menu owns unlocks and the saved wheel.
-- Its keys are in the wand's menu (lib/wand_menu.luau). Take this file away and the wand works as before.
-- The pages are in scripts/spell_book/, all drawn by us.
-- Licence: GPL-3.0, see LICENSE in the repository.
local Catalog: any = require("spell_catalog")
local NAMES: {string} = Catalog.names
local PAGES = #NAMES + 2 -- behind the spells: two pages of named combos
local slots: {number} = {1,2,3,4,5,6,7,8}
local flags, learned, editing = "", 0, false
local assignedAt = -9
local gold: { [number]: boolean } = {} -- pages whose spell would finish a combo on the one locked on to
local function unlocked(p: number): boolean return p > 0 and flags:sub(p,p) == "1" end
local function position(p: number): number return table.find(slots,p) or 1 end
local INK = { {0.36,0.18,0.62},{0.60,0.38,0.02},{0.72,0.26,0.02},{0.05,0.42,0.16},{0.12,0.34,0.63},{0.66,0.11,0.09},{0.70,0.20,0.03},{0.52,0.40,0.04},{0.08,0.42,0.58},{0.20,0.28,0.62},
    {0.62,0.12,0.10},{0.22,0.24,0.62},{0.08,0.44,0.30},{0.28,0.30,0.60},{0.62,0.10,0.06},{0.30,0.32,0.56},{0.58,0.34,0.04},{0.24,0.26,0.52},{0.34,0.32,0.46},{0.50,0.38,0.05} } -- on parchment, by page
local BOOK = { w = 1540, h = 892 }
local WHEEL = { size = 860, r = 275, seg = 340, mid = 330 }
-- what the game must not do while one of the two is open; walking and the camera stay free. The wand menu's own list
local QUIET = { 0x4CF871D0, 0x0F39B3D4, 0x972F8D1E, 0xE8342FF2, 0x580C4473, 0xF1301666, 0xAC4BD4F1, 0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220, 0x07CE1E61, 0xF84FA74F,
    0xB2F377E8, 0xE30CD707, 0xDE794E3E, 0xDB096B85, 0x06052D11, 0x7DCA9C75, 0xB73BCA77, 0xF19BE385, 0x9469BE68, 0xCEE12B50, 0xD0842EDF, 0xF78D7337, 0x7F8D09B8,
    0x9959A6F0, 0xF8982F00, 0xF63A17F9, 0x26A18F47, 0x09A92B8B, 0xF6BB7378, 0x424BD2D2, 0xFEFAB9B4, 0x63A0D258, 0x65D24C98, 0x22E0F7E7, 0x9785CE13, 0x889A626F,
    0x4D8FB4C1, 0xFDA83190 }

local V: any = vise
local function now(): number return V.time.clock() end
local function log(s: string) V.log("spell book: " .. s) end
local mode: string? = nil -- "book", "wheel"
local page, from, turnAt = 1, 1, -9 -- the page shown, the one before it, when it was turned
local spot = 1 -- on the wheel
local openAt, fade, hushTill = 0, 0, 0
local shown: string? = nil -- what is still fading out
local held = false -- the wheel stays while its key is down
local seen: any = nil -- how often the keys had been pressed
local px, py, yaw, pitch = 0.0, 0.0, nil :: number?, nil :: number?
local health: number? = nil
local pauseWasOff = false
local bad: string? = nil
local pad = false
local missing: { [string]: string } = {} -- pictures that are not there: "new", then "told"
local last = 0
local KEYS = { "1", "2", "3", "4", "5", "6", "7", "8", "LEFT", "RIGHT", "UP", "DOWN", "ENTER", "BACKSPACE", "LMB" }
local PADS = { "DPAD_LEFT", "DPAD_RIGHT", "DPAD_UP", "DPAD_DOWN", "A", "B", "RT", "LB", "RB", "Y", "X" }
-- With the wand out, Tab / LB is the spell wheel's: held it opens, a short press puts the wand away. GTA's own wheel is kept shut for as long as the wand is out
local GAME: { number } = {}
local SHUT: { number } = { V.joaat("INPUT_OPEN_WHEEL_MENU"), V.joaat("INPUT_TOGGLE_HOLSTER") } -- all the time; the others only while Tab / LB is down
for _, n in ipairs({ "INPUT_DRAW_WEAPON", "INPUT_SELECT_WEAPON", "INPUT_WEAPON_WHEEL_NEXT", "INPUT_WEAPON_WHEEL_PREV", "INPUT_SELECT_WEAPON_UNARMED", "INPUT_SELECT_WEAPON_MELEE", "INPUT_SELECT_WEAPON_HANDGUN",
    "INPUT_SELECT_WEAPON_SHOTGUN", "INPUT_SELECT_WEAPON_SMG", "INPUT_SELECT_WEAPON_AUTO_RIFLE", "INPUT_SELECT_WEAPON_SNIPER", "INPUT_SELECT_WEAPON_HEAVY", "INPUT_SELECT_WEAPON_SPECIAL" }) do table.insert(GAME, V.joaat(n)) end
local OTHERS = { "A", "X", "Y", "LS", "RS", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" } -- LB with one of these is another mod's or the wand's own combination
local tab: any = { at = nil, dead = false, mine = false, lines = 0 }
local was: { [string]: boolean } = {}
local edge: { [string]: boolean } = {}

local function call(name: string, sig: string, ...: any): ...any
    local r = table.pack(pcall(V.native.call, name, sig, ...)); if not r[1] then return nil end
    return table.unpack(r, 2, r.n)
end
local function wand(name: string, ...: any): any -- nil when the wand is not there or older
    if not (V.exports and V.exports.has and V.exports.has(name)) then return nil end
    local ok, r = pcall(V.exports.call, name, ...); return ok and r or nil
end
local function onPad(): boolean return V.input.pad_connected() and V.input.pad_type() ~= "none" and V.input.pad_type() ~= "generic" end -- VODKA makes a pretend pad out of the keyboard
local function readKeys()
    local p = onPad()
    for _, k in ipairs(KEYS) do local d = V.input.is_down(k) == true; edge[k] = d and not was[k]; was[k] = d end
    for _, k in ipairs(PADS) do local d = p and V.input.pad_is_down(k) == true; edge["p" .. k] = d and not was["p" .. k]; was["p" .. k] = d end
end
local function anyDown(): boolean return was.ENTER or was.LMB or was.BACKSPACE or was.pA or was.pB or was.pRT or was.pY or false end
local function hit(a: string, b: string?): boolean return edge[a] == true or b ~= nil and edge["p" .. b] == true end

local function close(why: string)
    if not mode then return end
    log(mode .. " closed, " .. why); shown = mode; mode = nil; tab.dead = true; hushTill = now() + 1.5
end
local function open(what: string, n: number)
    editing = false; assignedAt = -9; tab.mine = false; mode, shown = what, what; openAt = now(); fade = 0; page, from, turnAt, spot = n, n, -9, position(n); px, py, yaw, pitch = 0, 0, nil, nil; health = nil
    for k in pairs(was) do was[k] = true end; for k in pairs(edge) do edge[k] = false end -- a key already held does nothing
    log(what .. " open at " .. NAMES[n])
end
local function pick(p: number)
    if p == 0 then close("empty slot"); return end
    if unlocked(p) and wand("wand.read",p) then close(NAMES[p] .. " chosen") end
end
local function turn(by: number, all: number) assignedAt = -9; from = page; page = (page - 1 + by) % all + 1; turnAt = now() end

local function direction(x:number,y:number)
    local angle = math.atan2(x,y)
    local delta = (angle - (spot-1)*math.pi/4 + math.pi)%(2*math.pi)-math.pi
    if math.abs(delta) > math.rad(27) then spot = math.floor(angle/(math.pi/4)+0.5)%8+1 end
end
-- While you choose, the camera stands still, as with GTA's own weapon wheel. The mouse is then read off the game's look controls instead of off the camera.
-- What those controls say (which way, how much) is learned while the camera still turns with them; until then, and if they say nothing, the camera moves as before
local LOOK: { number } = { V.joaat("INPUT_LOOK_LR"), V.joaat("INPUT_LOOK_UD") }
local Still: any = { way = "off", n = 0, cam = 0, val = 0, x = 0, y = 0, try = 0, fails = 0, slips = 0 }
local function wrap(a: number): number return (a + math.pi) % (2 * math.pi) - math.pi end
local function look(): (number, number)
    for _, c in ipairs(LOOK) do call("PAD::ENABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, true) end -- one that was off in the last frame reads as nothing otherwise
    local v = { 0, 0 }
    for i, c in ipairs(LOOK) do for _, n in ipairs({ "PAD::GET_CONTROL_NORMAL", "PAD::GET_CONTROL_UNBOUND_NORMAL" }) do
        local a = call(n, "i32,u32->f32", 0, c); if type(a) == "number" and a == a and math.abs(a) > 0.002 then v[i] = math.clamp(a, -20, 20); break end
    end end
    return v[1], v[2]
end
local function shut() for _, c in ipairs(LOOK) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, true) end end
local function view(): (number?, number?) -- to the side and up, radians
    local a, _, c = call("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2); if type(a) ~= "number" or type(c) ~= "number" then return nil, nil end
    return c, a
end
local function learn(x: number, y: number, dx: number, dy: number) -- controls, and what the camera did with them
    if math.abs(x) + math.abs(y) < 0.004 or math.abs(dx) + math.abs(dy) < 0.0008 then return end
    Still.n = math.min(Still.n + 1, 1000); Still.cam = Still.cam * 0.97 + math.abs(dx) + math.abs(dy); Still.val = Still.val * 0.97 + math.abs(x) + math.abs(y)
    Still.x = math.clamp(Still.x + x * dx / (math.abs(x * dx) + 1e-6), -20, 20); Still.y = math.clamp(Still.y + y * dy / (math.abs(y * dy) + 1e-6), -20, 20)
    if Still.n == 8 and Still.way == "off" then Still.way = "try"; log("the mouse is read off the look controls") end
end
local function watch() -- with the wand out and no wheel: learn once how the camera follows the look controls
    if Still.n >= 60 or onPad() or V.input.is_down("RMB") == true then Still.ly = nil; return end
    local c, a = view(); if not c then return end
    if Still.ly and Still.lv then learn(Still.lv[1], Still.lv[2], -wrap(c - Still.ly), a :: number - Still.lp) end
    local v1, v2 = 0, 0; for i, k in ipairs(LOOK) do local v = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, k); if type(v) == "number" and v == v then if i == 1 then v1 = v else v2 = v end end end
    Still.ly, Still.lp, Still.lv = c, a, { v1, v2 }
end
local function moved(dx: number, dy: number)
    px += dx; py += dy; local l = math.sqrt(px * px + py * py); if l > 0.09 then px *= 0.09 / l; py *= 0.09 / l end
    if l > 0.03 then direction(px, py) end
end
local function back(c: number, a: number) -- the camera goes back to where it was when you began to choose
    if not yaw then return end
    local h, p = call("CAMERA::GET_GAMEPLAY_CAM_RELATIVE_HEADING", "->f32"), call("CAMERA::GET_GAMEPLAY_CAM_RELATIVE_PITCH", "->f32")
    if type(h) == "number" and type(p) == "number" then call("CAMERA::_CUT_GAMEPLAY_CAM_TO_RELATIVE_HEADING_AND_PITCH", "f32,f32->", wrap(h + wrap(yaw - c)), p + (pitch :: number) - a) end
end
local function pointer(dt: number) -- which way the mouse or the right stick points
    if onPad() then
        local x, y = V.input.pad_axis("RX") or 0, V.input.pad_axis("RY") or 0; shut(); yaw = nil
        if x * x + y * y > 0.3 then direction(x,y) end; return
    end
    local c, a = view(); if not c or not a then return end
    local x, y = look(); local dx, dy = 0, 0; if yaw and pitch then dx, dy = -wrap(c - yaw), a - pitch end
    local gain = math.clamp(Still.cam / math.max(Still.val, 1e-6), 0.0005, 0.5); local sx, sy = if Still.x < 0 then -1 else 1, if Still.y > 0 then 1 else -1
    local on = math.abs(x) + math.abs(y) > 0.004
    if Still.way == "off" then -- not known yet: read off the camera it turns
        if yaw and dt > 0 then learn(x, y, dx, dy); if math.sqrt(dx * dx + dy * dy) / dt > 0.12 then moved(dx, dy) end end -- slower than that is the camera swinging back by itself
        yaw, pitch = c, a; return
    end
    if on then moved(x * gain * sx, y * gain * sy) end
    if Still.way == "try" then -- do the controls still speak while they are switched off? Found out once, in the first movement
        if Still.try > 0 then
            if on then Still.way = "shut"; log("the camera stands still while you choose")
            else Still.try -= 1; if Still.try == 0 then Still.fails += 1; if Still.fails >= 4 then Still.way = "back"; log("the camera is put back while you choose") end end end
        elseif on then Still.try = 3 end
        if Still.way == "shut" or Still.try > 0 then shut() end
        yaw, pitch = c, a; return
    end
    if not yaw then yaw, pitch = c, a end
    if Still.way == "shut" then shut()
        if on and (dx * x * sx > 0 and math.abs(dx) > 0.3 * gain * math.abs(x) or dy * y * sy > 0 and math.abs(dy) > 0.3 * gain * math.abs(y)) and math.abs(dx) + math.abs(dy) > 0.002 then Still.slips += 1; if Still.slips >= 8 then Still.way = "back"; log("the camera turned all the same, so it is put back while you choose") end end
        yaw, pitch = c, a
    elseif math.abs(dx) + math.abs(dy) > 0.0005 then back(c, a) end
end
local function tabTick(st: any, t: number): (boolean, boolean) -- is it down, and is it time to open the wheel
    local lb = onPad() and V.input.pad_is_down("LB") == true; local down = lb or V.input.is_down("TAB") == true
    if st.tab ~= true then -- the wand is away: Tab is GTA's. Only when a short press has put it away does the next one take it out again
        if down then tab.at, tab.dead = tab.at or t, true
        elseif tab.at then
            if tab.put and t - tab.at < 0.2 and st.out ~= true and st.ok == true then
                local me = call("PLAYER::PLAYER_PED_ID", "->h"); local w = me and call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", me)
                if w == 0 or w == V.joaat("weapon_unarmed") then log("short press: the wand comes out"); wand("wand.tap") end; tab.put = false
            end
            tab.at = nil
        end
        return down, false
    end
    for _, c in ipairs(SHUT) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, true) end
    if down then for _, c in ipairs(GAME) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, true) end end
    if not down then
        if tab.at and not tab.dead and not mode and t - tab.at < 0.2 then log("short press: the wand goes away"); tab.put = true; wand("wand.tap") end
        tab.at = nil; return false, false
    end
    if not tab.at then tab.at, tab.dead = t, false end
    if lb then for _, b in ipairs(OTHERS) do if V.input.pad_is_down(b) == true then tab.dead = true end end end
    return true, not tab.dead and t - tab.at >= 0.17
end
local function trouble(): string? -- reasons to put it away at once
    local paused = call("MISC::_GET_PAUSE_STATE_FLAGS", "->b") == true
    if not paused then pauseWasOff = true elseif pauseWasOff then return "the game is paused" end
    local me = call("PLAYER::PLAYER_PED_ID", "->h"); if not me or not V.native.handle_valid(me) then return "no player" end
    if call("PED::IS_PED_RAGDOLL", "h->b", me) == true then return "you fell" end
    local h = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", me); if type(h) == "number" then if health and h < health then return "you were hurt" end; health = h end
    return nil
end
local function tick()
    local t = now(); local dt = math.clamp(t - last, 0, 0.1); last = t
    local st = wand("wand.book"); readKeys()
    if type(st) ~= "table" or type(st.n) ~= "number" then seen = nil; if mode then close("the wand script stopped") end; return end
    if not st.page or not st.flags or not st.slots then return end
    if mode or not seen or st.book ~= seen.book or st.wheel ~= seen.wheel then
        flags, learned = st.flags, st.learned
        local i = 0
        for v in string.gmatch(st.slots,"%d+") do i += 1; slots[i] = tonumber(v) or 0 end
    end
    table.clear(gold); if mode == "wheel" and type(st.gold) == "string" then for id in string.gmatch(st.gold, "%a+") do local p = table.find(Catalog.ids, id); if p then gold[p] = true end end end
    local fresh = seen; seen = { book = st.book, wheel = st.wheel }; if not fresh then return end
    pad = st.pad == true; local tabDown, tabOpen = tabTick(st, t)
    local book, wheel = st.book ~= fresh.book, st.wheel ~= fresh.wheel
    if not mode then
        if st.out == true and st.ride ~= true then watch() else Still.ly = nil end
        if t < hushTill then if anyDown() then wand("wand.hush") else hushTill = 0 end end -- the click that chose a spell must not cast it
        if (book or wheel) and st.ok == true and t >= hushTill then
            pauseWasOff = pauseWasOff or call("MISC::_GET_PAUSE_STATE_FLAGS", "->b") ~= true
            if book and st.ride ~= true then open("book", st.page) elseif wheel and st.out == true then open("wheel", st.page); held = true end
            if mode then wand("wand.hush") end
        end
        if not mode and tabOpen and st.free == true and st.out == true and st.ride ~= true then
            pauseWasOff = pauseWasOff or call("MISC::_GET_PAUSE_STATE_FLAGS", "->b") ~= true
            open("wheel", st.page); held, tab.mine = true, true; wand("wand.hush")
        end
        return
    end
    if mode == "wheel" and tab.mine and tab.dead then close("another button"); return end
    if mode == "wheel" and held and st.slow == true then wand("wand.slow") end
    local why = trouble() or ((tab.mine and st.free or not tab.mine and st.ok) ~= true or mode == "book" and st.ride == true) and "not now" or nil; if why then close(why); return end
    wand("wand.hush"); for _, c in ipairs(QUIET) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, false) end
    if mode == "book" then
        if editing then
            pointer(dt)
            if hit("BACKSPACE","B") or book then editing = false
            elseif hit("LEFT","DPAD_LEFT") or edge.pLB then spot = (spot-2)%8+1
            elseif hit("RIGHT","DPAD_RIGHT") or edge.pRB then spot = spot%8+1
            elseif hit("ENTER","A") and wand("wand.assign",page,spot) then editing = false; assignedAt = now() end
        elseif hit("BACKSPACE","B") or book then close("put away")
        elseif hit("UP","Y") and unlocked(page) then editing = true; spot = position(page); px,py,yaw,pitch = 0,0,nil,nil
        elseif hit("DOWN","X") then from = page; page = if page > #NAMES then st.page else #NAMES + 1; turnAt = now(); assignedAt = -9 -- to the combos and back
        elseif hit("ENTER","A") then if page <= #NAMES then pick(page) end
        elseif hit("RIGHT","DPAD_RIGHT") or edge.pRB then turn(1,PAGES)
        elseif hit("LEFT","DPAD_LEFT") or edge.pLB then turn(-1,PAGES) end
    else
        pointer(dt)
        if hit("RIGHT", "DPAD_RIGHT") and not (held and pad) then spot = spot % 8 + 1 elseif hit("LEFT", "DPAD_LEFT") then spot = (spot - 2) % 8 + 1 end
        if hit("BACKSPACE","B") then close("put away"); return end
        for i = 1, 8 do if edge[tostring(i)] and slots[i] ~= 0 then tab.dead = true; held = false; pick(slots[i]); return end end
        if held and not (tab.mine and tabDown or not tab.mine and st.down == true) then held = false; if t - openAt > 0.25 then pick(slots[spot]); return end -- let go after holding: taken. After a tap it stays
        elseif not held and wheel then pick(slots[spot]); return end
        if (book or edge.pY) and st.ride ~= true then held = false; open("book", slots[spot] ~= 0 and slots[spot] or st.page); return end -- from the wheel to that spell's page
        if not held and (hit("ENTER", "A") or hit("LMB", "RT")) then pick(slots[spot]) end
    end
end

-- ---- on screen; no calls into the game from here ----
local function pic(name: string, x: number, y: number, w: number, h: number, c: { number }?, a: number): boolean
    if a <= 0.004 then return true end
    local ok = V.ui.draw_image(name, x, y, w, h, c and c[1] or 1, c and c[2] or 1, c and c[3] or 1, a) == true
    if not ok and not missing[name] then missing[name] = "new" end
    return ok
end
local function symbol(n: number, x: number, y: number, s: number, c: { number }, a: number)
    if n == 0 then return end
    pic("spell_book/folio/own_" .. n .. ".png", x - s / 2, y - s / 2, s, s, c, a)
end
local function words(x: number, y: number, s: string, size: number, a: number, align: number)
    V.ui.draw_text_px(x + 1, y + 1, s, size, 0, 0, 0, 0.8 * a, 0, align); V.ui.draw_text_px(x, y, s, size, 0.95, 0.95, 0.96, a, 0, align)
end
local function sony(): boolean local t = V.input.pad_type(); return t == "dualsense" or t == "dualshock" end
local function hints(cx: number, y: number, k: number, list: { { string } }, a: number)
    local size = 19 * k; local parts: { any } = {}; local wide = 0
    for _, p in ipairs(list) do local b = V.ui.measure_text_px(p[1], size * 0.85, 1); local w = V.ui.measure_text_px(p[2], size, 0); table.insert(parts, { p[1], p[2], b, w }); wide += b + w + 62 * k end
    local x = cx - (wide - 36 * k) / 2
    for _, p in ipairs(parts) do
        V.ui.draw_rect(x, y, p[3] + 18 * k, 27 * k, 0.04, 0.04, 0.06, 0.8 * a, 6 * k)
        V.ui.draw_text_px(x + 9 * k, y + 5 * k, p[1], size * 0.85, 1, 0.86, 0.5, a, 1, 0); words(x + p[3] + 26 * k, y + 3 * k, p[2], size, a, 0); x += p[3] + p[4] + 62 * k
    end
end
local function ring(cx:number,cy:number,k:number,a:number)
    local s = WHEEL.size*k
    pic("spell_book/wheel/ring.png",cx-s/2,cy-s/2,s,s,nil,a)
    for i = 1,8 do
        local on = i == spot
        local b = (i-1)*math.pi/4
        local r = (WHEEL.r + (on and 8 or 0))*k
        local x,y = cx+math.sin(b)*r,cy-math.cos(b)*r
        if on then
            local g = WHEEL.seg*k
            pic("spell_book/wheel/on_" .. i .. ".png",x-g/2,y-g/2,g,g,nil,a)
        end
        if gold[slots[i]] and not on then local g = WHEEL.seg*k; pic("spell_book/wheel/on_" .. i .. ".png",x-g/2,y-g/2,g,g,{1,0.86,0.5},a*(0.42+0.16*math.sin(now()*6))) end
        symbol(slots[i],x,y,(on and 124 or 100)*k,INK[slots[i]] or {0.3,0.2,0.1},a)
    end
    local p = slots[spot]
    local m = WHEEL.mid*k
    if p > 0 then pic("spell_book/wheel/mid_" .. p .. ".png",cx-m/2,cy-m/2,m,m,nil,a) else V.ui.draw_text_px(cx,cy-14*k,"Empty",26*k,0.17,0.10,0.06,a,0,1) end
end
local function sheet(n: number): string return n > #NAMES and "spell_book/wheel/combos_" .. n - #NAMES .. ".png" or "spell_book/folio/page_" .. n .. ".png" end
local function drawBook(w: number, h: number, a: number)
    local k = math.min(w / 1920, h / 1080) * (0.97 + 0.03 * a); local bw, bh = BOOK.w * k, BOOK.h * k; local x, y = (w - bw) / 2, (h - bh) / 2 - 20 * k + (1 - a) * 24 * k
    V.ui.draw_rect(0, 0, w, h, 0.01, 0.01, 0.03, 0.42 * a, 0)
    local q = math.clamp((now() - turnAt) / 0.22, 0, 1); q = q * q * (3 - 2 * q)
    if q < 1 then pic(sheet(from), x, y, bw, bh, nil, a) end
    pic(sheet(page), x, y, bw, bh, nil, a * q)
    if editing then
        V.ui.draw_rect(x+30*k,y+22*k,740*k,848*k,0.04,0.03,0.02,0.96*a,0)
        ring(x+400*k,y+446*k,0.84*k,a)
    end
    local assigned = table.find(slots,page)
    local status = if not unlocked(page) then "LOCKED" elseif assigned then "WHEEL  " .. assigned else "LEARNED"
    if now()-assignedAt < 1.4 then status = "ASSIGNED TO SLOT  " .. spot end
    local strip = y + bh + 4*k
    V.ui.draw_rect(x,strip,bw,40*k,0.08,0.05,0.03,a*0.95,7*k)
    local text = "PAGE  " .. page .. " / " .. #NAMES .. "      |      " .. learned .. " LEARNED      |      " .. status
    if page > #NAMES then text = "COMBOS  " .. page - #NAMES .. " / 2      |      CAST ONE, THEN THE OTHER ON THE SAME PERSON" end
    if editing then
        local other = NAMES[slots[spot]] or "Empty"
        text = "SLOT  " .. spot .. " / 8     |     " .. (assigned == spot and "Already here" or assigned and "Swap with " .. other or "Replace " .. other) .. "     |     " .. NAMES[page]
    end
    words(w/2,strip+8*k,text,20*k,a,1)
    local actions = {{pad and (sony() and "L1 / R1" or "LB / RB") or "Left / Right",editing and "Choose slot" or "Turn page"}}
    if unlocked(page) then
        if not editing then table.insert(actions,{pad and (sony() and "Triangle" or "Y") or "Up","Assign to wheel"}) end
        table.insert(actions,{pad and (sony() and "Cross" or "A") or "Enter",editing and "Confirm" or "Use spell"})
    end
    if not editing then table.insert(actions,{pad and (sony() and "Square" or "X") or "Down",page > #NAMES and "Spells" or "Combos"}) end
    table.insert(actions,{pad and (sony() and "Circle" or "B") or "Backspace",editing and "Cancel" or "Close"})
    hints(w/2,strip+48*k,k,actions,a)
end
local function drawWheel(w: number, h: number, a: number)
    local k = math.min(w / 1920, h / 1080) * (0.94 + 0.06 * a); local cx, cy = w / 2, h / 2 - 20 * k; local s = WHEEL.size * k
    ring(cx,cy,k,a)
    if not held then hints(cx, cy + s / 2 + 4 * k, k, pad and { { sony() and "Cross" or "A", "Use this spell" }, { sony() and "Triangle" or "Y", "Open the book" }, { sony() and "Circle" or "B", "Close" } } or { { "Mouse or arrows", "Choose" }, { "Click", "Use this spell" }, { "Backspace", "Close" } }, a) end
end
local drawnAt = 0
-- A picture is read from the disk the first time it is drawn, about 20 ms for a page. So each is drawn once, invisible, in the first seconds, while the game is still loading
local warm: { string } = { "spell_book/wheel/ring.png" }
for i = 1, 8 do table.insert(warm, "spell_book/folio/page_" .. i .. ".png"); table.insert(warm, "spell_book/wheel/on_" .. i .. ".png"); table.insert(warm, "spell_book/folio/own_" .. i .. ".png"); table.insert(warm, "spell_book/wheel/mid_" .. i .. ".png") end
for i = 1,2 do table.insert(warm,"spell_book/wheel/combos_" .. i .. ".png") end
for i = 9,#NAMES do
    table.insert(warm,"spell_book/folio/page_" .. i .. ".png")
    table.insert(warm,"spell_book/folio/own_" .. i .. ".png")
    table.insert(warm,"spell_book/wheel/mid_" .. i .. ".png")
end
local warmAt = 0
local function hud()
    local t = now(); local dt = math.clamp(t - drawnAt, 0, 0.1); drawnAt = t
    if warm[1] and t >= warmAt then warmAt = t + 0.2; local n = table.remove(warm) :: string; if V.ui.draw_image(n, 0, 0, 1, 1, 1, 1, 1, 0) ~= true and not missing[n] then missing[n] = "new" end end
    fade = math.clamp(fade + (mode and dt / 0.14 or -dt / 0.11), 0, 1); if fade <= 0 then if not mode then shown = nil end; return end
    local w, h = V.ui.viewport_size(); if not w or w < 100 then return end
    local a = fade * fade * (3 - 2 * fade); if shown == "book" then drawBook(w, h, a) elseif shown == "wheel" then drawWheel(w, h, a) end
end

local faults = 0
V.on_tick(function()
    if bad and mode then mode, shown = nil, nil; log("switched off: " .. bad) end
    if bad or not V.native.available() then return end
    local ok, e = pcall(tick); if not ok then faults += 1; mode, shown = nil, nil; log("FAULT: " .. tostring(e)); if faults >= 3 then bad = tostring(e) end end
    if ok then for name, v in pairs(missing) do if v == "new" then missing[name] = "told"; log("picture not there: " .. name) end end end
end)
if V.ui and V.ui.on_hud then V.ui.on_hud(function() if bad then return end; local ok, e = pcall(hud); if not ok then bad = "drawing: " .. tostring(e) end end) end
log("v1.3 loaded: " .. #NAMES .. " pages")
