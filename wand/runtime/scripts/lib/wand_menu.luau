-- The wand's keys, menu and saved settings. The menu itself is lib/hogwarts_ui.luau, shared with the brooms.
-- wand_flashlight.luau calls setup() once, tick() once a frame and draw() from its HUD callback.
-- Licence: GPL-3.0, see LICENSE in the repository.
local Quick = require("wand_quick")
local UI = require("hogwarts_ui")(Quick.actions({ -- the defaults; all of them can be changed in the game
    { id = "draw", label = "Take out the wand", key = "HOME", pad = "LB+B" },
    { id = "cast", label = "Cast (hold to keep it going)", key = "LMB", pad = "RT" },
    { id = "next", label = "Next spell", key = "END", pad = "LB+X" },
    { id = "after", label = "Next spell while aiming (tap)", key = "RIGHT", pad = "DPAD_RIGHT" },
    { id = "before", label = "Spell before while aiming (tap)", key = "LEFT", pad = "DPAD_LEFT" },
    { id = "menu", label = "This menu", key = "DELETE", pad = "LB+Y" },
    { id = "near", label = "Hold target nearer", key = "COMMA", pad = "DPAD_DOWN" },
    { id = "far", label = "Hold target farther", key = "PERIOD", pad = "DPAD_UP" },
    { id = "bright", label = "Spell brightness", key = "PAUSE" },
    { id = "feel", label = "Depulso + Stupefy: quick or as before", key = "BACKSLASH" },
    { id = "book", label = "Spell book", key = "MINUS", pad = "" },
    { id = "lock", label = "Lock on / let go", key = "XBUTTON1", pad = "RS" },
    { id = "wheel", label = "Spell wheel (hold, or tap)", key = "EQUALS", pad = "LB+LS" },
}))
local Catalog = require("spell_catalog")
local loadout
local wheelIcons = {}
local STORE = "menu" -- one entry in the script's own storage: spell, settings, keys
local Menu = { hud = {} }
local saved, at, ready, off = {}, 0, false, true -- off: the broom has the controls
local saveAt: number? = nil
local host: any = nil

local function now() return vise.time.clock() end
local function ask(name) -- the broom script's answer; false without it
    if not (vise.exports and vise.exports.has and vise.exports.has(name)) then return false end
    local ok, yes = pcall(vise.exports.call, name)
    return ok and yes == true
end

-- ---- on screen ----
local short: any = nil -- the spell's name: small, one second, then it fades
function Menu.show(s) short = { s, now() } end
local named: any = nil -- a combo's name: a little larger, in gold, between two thin lines
function Menu.combo(name, n) named = { name, now(), n } end
local function drawNamed(t) -- 1.6 s
    local age = t - named[2]; if age > 1.6 then named = nil; return end; if UI.isOpen() then return end
    local w, h = vise.ui.viewport_size(); if not w or w <= 0 then return end
    local k = h / 1080; local a = math.clamp(age / 0.10, 0, 1) * math.clamp((1.6 - age) / 0.45, 0, 1); local s = named[3] > 1 and named[1] .. "  x" .. named[3] or named[1]
    local px = 30 * k * (1 + 0.18 * (1 - math.clamp(age / 0.16, 0, 1))); local y = h * 0.735; local wide = vise.ui.measure_text_px(s, px, 0) / 2 + 22 * k; local long = 90 * k * math.clamp(age / 0.3, 0, 1)
    vise.ui.draw_text_px(w / 2 + 1.5 * k, y + 1.5 * k, s, px, 0, 0, 0, 0.75 * a, 0, 1); vise.ui.draw_text_px(w / 2, y, s, px, 1.0, 0.85, 0.48, a, 0, 1)
    for _, d in { -1, 1 } do local x = w / 2 + d * wide; vise.ui.draw_line(x, y + px * 0.6, x + d * long, y + px * 0.6, 1.0, 0.82, 0.45, 0.7 * a, 1.5 * k) end
end
function Menu.note(s, seconds) -- a fault, or the keys were put back
    s = string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
    Menu.hud.notice = s; Menu.hud.till = now() + (seconds or 2.5)
end
-- the spell in use, small, at the top right, as long as the wand is out. The wand above it is GTA's own display of the weapon in hand (mods\textures\hl_wand_hand.dgtex is its picture).
-- With wanted stars GTA moves its display down by 40 of 1080 lines, and the spell goes along
local PLACE = { right = 33, down = 54, icon = 24, text = 17, stars = 40 } -- on a screen 1080 high; 33 is the edge GTA's own bars and map keep
-- every symbol in its spell's own colour from Hogwarts, lighter where the pure one would be lost on a dark street
local TINT: { [string]: { number } } = { levio = { 0.72, 0.56, 1.0 }, accio = { 1.0, 0.80, 0.36 }, incen = { 1.0, 0.56, 0.16 }, avada = { 0.38, 1.0, 0.50 }, depul = { 0.42, 0.72, 1.0 }, stupe = { 1.0, 0.45, 0.40 }, confr = { 1.0, 0.44, 0.10 }, expel = { 1.0, 0.94, 0.66 }, glaci = { 0.60, 0.90, 1.0 }, bomba = { 0.50, 0.68, 1.0 }, desce = { 1.0, 0.42, 0.36 }, flipe = { 0.52, 0.58, 1.0 }, petri = { 0.60, 1.0, 0.86 }, arres = { 0.62, 0.72, 1.0 }, cruci = { 1.0, 0.36, 0.18 }, imper = { 1.0, 0.72, 0.36 } }
local PLAIN = { 0.97, 0.97, 0.95 }
local spell: any = nil
local alive, seen, quietAt = 0, 0, 0
local starred, starAt, stars = 0, 0, false
local quiet: any = nil; local drawn: any = nil; local told: any = nil; local lines = 0
function Menu.spell(id, name) if not spell or spell[1] ~= id then spell = { id, name, spell and now() or -9 } end end
-- where GTA hides its own display too. A signal counts only after it was seen off once, and never again once it is on while a spell flies: so none can hide the display for good
local SIGNS: { any } = { { "a cutscene", "ANIMSCENE::_IS_CUTSCENE_PLAYING" }, { "a black screen", "CAMERA::IS_SCREEN_FADED_OUT" }, { "the pause menu", "MISC::_GET_PAUSE_STATE_FLAGS" } }
local function hidden(call, casting)
    local why = nil
    for _, s in ipairs(SIGNS) do
        if not s.odd then
            if call(s[2], "->b") ~= true then s.off = true
            elseif casting then s.odd = true; host.log("the signal for " .. s[1] .. " is on during play: not used")
            elseif s.off then why = why or s[1]
            elseif not s.told then s.told = true; host.log("the signal for " .. s[1] .. " was never off: not used yet") end
        end
    end
    return why
end
local function report(t) -- for the log: is it on the screen, where, and if not, why
    local why = not Menu.hud.active and "the wand is away" or not host.get("spell") and "switched off in the menu" or quiet or UI.isOpen() and "the menu is open" or not drawn and "nothing drawn yet" or nil
    local s = why and "hidden: " .. why or drawn
    if s ~= told and lines < 40 and (why ~= "nothing drawn yet" or t > (Menu.outAt or t) + 1) then told = s; lines += 1; host.log("top right display " .. s) end
end
local function drawSpell(t, w, h)
    local on = Menu.hud.active and spell and host.get("spell") and not quiet and not UI.isOpen() and t - alive < 0.25; if not on then drawn = nil end
    seen = math.clamp(seen + (on and 0.12 or -0.2), 0, 1); if seen <= 0 or not spell then return end
    local ui, k, a = vise.ui, h / 1080, 0.92 * seen; local fresh = math.clamp(1 - (t - spell[3]) / 0.45, 0, 1); a = math.min(1, a + 0.08 * fresh)
    local x, y, px = w - PLACE.right * k, (PLACE.down + PLACE.stars * starred + host.get("spellAt")) * k, PLACE.text * k
    local wide = ui.measure_text_px and ui.measure_text_px(spell[2], px, 1) or #spell[2] * px * 0.55
    for _, o in ipairs({ { 1.2, 1.3 }, { -1.2, 0.4 }, { 0, 2.6 } }) do ui.draw_text_px(x - wide + o[1] * k, y + o[2] * k, spell[2], px, 0.03, 0.02, 0.05, (o[2] > 2 and 0.35 or 0.7) * a, 1, 0) end
    ui.draw_text_px(x - wide, y, spell[2], px, 0.96, 0.96, 0.95, a, 1, 0)
    local s = PLACE.icon * (1 + 0.22 * fresh) * k; local ix, iy = x - wide - 6 * k - (PLACE.icon * k + s) / 2, y + px * 0.62 - s / 2
    if on then drawn = string.format("shown: %s at %d, %d on a screen of %d x %d%s", spell[2], x - wide, (PLACE.down + (stars and PLACE.stars or 0) + host.get("spellAt")) * k, w, h, stars and ", below the wanted stars" or "") end
    if host.icon and host.icon("back_" .. spell[1], ix, iy, s, s, 0.03, 0.02, 0.05, 0.9 * a) then local c = TINT[spell[1]] or PLAIN; host.icon("icon_" .. spell[1], ix, iy, s, s, c[1], c[2], c[3], a) end -- without its picture: the name alone
end
local rowTill = -9
local function drawRow(t, w, h) -- all spells as small pictures under the name for a moment after a change, the one in use bright
    local list = wheelIcons; if not list or #list < 5 or not spell or not host.icon or seen <= 0 then return end
    local gold = Quick.on and Quick.gold or ""; if gold ~= "" then rowTill = t + 0.4 end; local a = seen * math.clamp((math.max(spell[3] + 1.6, rowTill) - t) / 0.4, 0, 1); if a <= 0 then return end
    local k = h / 1080; local step = 25 * k; local x, y = w - PLACE.right * k - #list * step, (PLACE.down + PLACE.stars * starred + host.get("spellAt") + 27) * k
    for i, id in ipairs(list) do local on = id == spell[1]; local s = (on and 24 or 18) * k; local cx, cy = x + (i - 0.5) * step, y + 12 * k
        if host.icon("back_" .. id, cx - s / 2, cy - s / 2, s, s, 0.03, 0.02, 0.05, 0.85 * a) then local c = TINT[id] or PLAIN; host.icon("icon_" .. id, cx - s / 2, cy - s / 2, s, s, c[1], c[2], c[3], (on and 1 or 0.72) * a) end
        if Quick.on and not UI.onPad() and #list == 8 then local g = string.find(gold, tostring(i), 1, true) ~= nil; local px = 12 * k; vise.ui.draw_text_px(cx + k, y + 26 * k, tostring(i), px, 0, 0, 0, 0.7 * a, 0, 1); vise.ui.draw_text_px(cx, y + 25 * k, tostring(i), px, g and 1 or 0.9, g and 0.8 or 0.9, g and 0.34 or 0.9, (g and 1 or 0.6) * a, 0, 1)
        elseif string.find(gold, tostring(i), 1, true) then vise.ui.draw_rect(cx - 7 * k, y + 27 * k, 14 * k, 2 * k, 1, 0.8, 0.34, a, k) end end
end
function Menu.draw()
    if not ready then return end
    local t = now()
    local vw, vh = vise.ui.viewport_size(); if vw > 0 then drawSpell(t, vw, vh); drawRow(t, vw, vh) end
    if Menu.hud.notice and t > Menu.hud.till then Menu.hud.notice = nil end
    if named then drawNamed(t) end
    if short and t > short[2] + 1.25 then short = nil end
    UI.draw({ notice = Menu.hud.notice, active = not Menu.hud.notice and not short and Menu.hud.active or nil }) -- one line at a time
    if short and not Menu.hud.notice and not UI.isOpen() then
        local w, h = vise.ui.viewport_size(); if w <= 0 then return end
        local k = h / 1080; local a = math.clamp((short[2] + 1.25 - t) / 0.25, 0, 1)
        vise.ui.draw_text_px(w / 2 + k, h - 95 * k, short[1], 18 * k, 0, 0, 0, 0.7 * a, 0, 1)
        vise.ui.draw_text_px(w / 2, h - 96 * k, short[1], 18 * k, 0.95, 0.95, 0.96, a, 0, 1)
    end
end

-- ---- keys ----
local ALOFT = { cast = true, next = true, after = true, before = true, near = true, far = true, lock = true }; for i = 1, 8 do ALOFT["q" .. i] = true end -- what works while the wand is out on the broom (Menu.free)
local Book = { at = -9, n = 0, w = 0, down = false, busy = false } -- lib-less neighbour: spell_book.luau, a script of its own. While it is open the wand hears no keys; it says so every frame, so a book that stops can never lock the wand
local function hushed() return now() - Book.at < 0.25 end
local function live(id) if hushed() then return false end; return not off or Menu.free == true and ALOFT[id] == true and not ((id == "next" or string.sub(id, 1, 1) == "q") and UI.onPad()) end -- the controller's LB+X is the broom's camera distance; there the D-pad changes the spell
function Menu.hit(id) if id == "draw" and Menu.tapped then Menu.tapped = nil; return true end; return live(id) and UI.hit(id) end
function Menu.down(id) if id == "cast" and live(id) then local q = Quick.cast(); if q ~= nil then return q end end; return live(id) and (UI.down(id) or UI.hit(id)) end -- hit: a click shorter than one frame
function Menu.riding() return ask("broom.riding") end
function Menu.close() if UI.isOpen() then UI.close() end end
function Menu.isOpen() return UI.isOpen() or hushed() end
function Menu.name(id) return UI.name(id) end
function Menu.out(on) -- the wand is in the hand, or no longer
    if on and not Menu.hud.active and not saved.hinted then saved.hinted = true; saveAt = now() + 0.6; UI.started() end -- the main keys: only the very first time
    if on and not Menu.hud.active then Menu.outAt = now() end; Menu.hud.active = on or nil
end

-- ---- settings: each knows its value and how to go to the next one ----
local function flag(id, label)
    return { id = id, label = label, value = function() return host.get(id) and "on" or "off" end, run = function() Menu.set(id, not host.get(id)) end }
end
local function steps(id, label, list)
    local function where() local v, best = host.get(id), 1; for i, s in ipairs(list) do if math.abs(s[1] - v) < math.abs(list[best][1] - v) then best = i end end; return best end
    return { id = id, label = label, value = function() return list[where()][2] end, run = function() Menu.set(id, list[where() % #list + 1][1]) end }
end
local OWN = { wheeltab = true, slow = true, keys8 = true }
local SETTINGS = {
    flag("sounds", "Spell sounds"),
    flag("crosshair", "Crosshair"),
    flag("effects", "Spell effects"),
    steps("bright", "Spell brightness", { { 0.5, "50%" }, { 0.75, "75%" }, { 1, "100%" }, { 1.3, "130%" }, { 1.6, "160%" } }),
    flag("lumos", "Wand light (Lumos)"),
    steps("shake", "Camera shake", { { 0, "off" }, { 0.5, "half" }, { 1, "full" } }),
    flag("panic", "People react to spells"),
    flag("leave", "Incendio leaves fire"),
    flag("knock", "Stupefy knocks people out"),
    flag("quick", "Quick Depulso and Stupefy"),
    flag("carfx", "Spells do more to vehicles"),
    flag("combos", "Spell combos"),
    flag("lock", "Lock on to who you hit"),
    flag("keys8", "Quick casts (aim + 1 to 8)"),
    flag("wheeltab", "Spell wheel on Tab / LB"),
    flag("slow", "Slow motion in the wheel"),
    flag("spell", "Current spell on screen"),
    steps("spellAt", "Its height", { { 0, "standard" }, { 12, "lower" }, { 28, "lower still" }, { 50, "lowest" }, { 90, "far down" } }),
    flag("ride", "Wand on the broom"),
    flag("ridefire", "Fire stream from the broom"),
    flag("ridetow", "Towing from the broom"),
}
local ROW = {}
for _, s in ipairs(SETTINGS) do ROW[s.id] = s end

local function write()
    saveAt = nil; if not ready then return end
    local ok, yes = pcall(vise.storage.set, STORE, table.clone(saved))
    if not (ok and yes) then host.log("settings not saved: " .. tostring(yes)); Menu.note("Settings not saved",3) end
end
function Menu.set(id, value)
    host.set(id, value); saved.set = saved.set or {}; saved.set[id] = value; saveAt = now() + 0.6
end
function Menu.step(id) -- from its key: the next value, shown on screen
    ROW[id].run(); Menu.show(ROW[id].label .. ": " .. ROW[id].value()); host.log(ROW[id].label .. ": " .. ROW[id].value())
end
function Menu.cycle(n,by) return loadout:cycle(n,by) end
function Menu.picked(n) saved.spellId = Catalog.ids[loadout:page(n)]; saved.spell = n; saveAt = now() + 0.6 end

-- h: spells, selected(), pick(n), get(id), set(id, value), blocked() (why the menu may not open, or nil), log
function Menu.setup(h)
    local get, set = h.get, h.set -- two settings of the wheel are kept here, the wand has no use for them
    h.get = function(id) if OWN[id] ~= nil then return OWN[id] end; return get(id) end
    h.set = function(id, v) if OWN[id] ~= nil then OWN[id] = v else set(id, v) end end
    host = h
    local ok, was = pcall(vise.storage.get, STORE)
    if ok and type(was) == "table" then saved = table.clone(was) end
    if type(saved.set) ~= "table" then saved.set = {} end
    saved.set.police = nil -- up to v0.14 witnesses could be kept from calling the police
    for _, s in ipairs(SETTINGS) do
        local v = saved.set[s.id]
        if type(v) == type(h.get(s.id)) and (type(v) ~= "number" or v == v and v >= 0 and v <= (s.id == "spellAt" and 90 or 1.6)) then h.set(s.id, v) end
    end
    loadout = Catalog.new(h.spells,saved)
    for _,id in ipairs({"glacius","bombarda","descendo","flipendo","petrificus","arresto","crucio","imperio"}) do loadout:grant(id) end -- finished spells are learned; the rest of the book stays locked
    local n = loadout.runtime[table.find(Catalog.ids,saved.spellId)] or saved.spell
    if type(n) == "number" and loadout:can(n) then h.pick(n)
    elseif not loadout:can(h.selected()) then h.pick(loadout:cycle(h.selected(),1)) end
    local function choose(i)
        if type(i) ~= "number" or not loadout:can(i) then return false end
        h.pick(i)
        Menu.picked(i)
        return true
    end
    local titles = table.clone(h.spells)
    for i,name in ipairs(h.spells) do if not loadout:can(i) then titles[i] = name .. "  (locked)" end end
    UI.setup({
        title = "Spells", items = titles, selected = h.selected, settings = SETTINGS,
        pick = function(i) if not choose(i) then Menu.note("Spell locked",2) end end,
        hint = function(key)
            return { key("cast") .. " cast, hold to keep it going,   " .. key("next") .. " next spell", key("menu") .. " for spells, settings and keys" }
        end,
        say = function(s) Menu.note(s, 4) end,
        canOpen = function() return not hushed() and not off and h.blocked() == nil end,
        load = function() return type(saved.keys) == "table" and saved.keys or nil end,
        save = function(data) saved.keys = data; host.log("keys saved: spell book " .. UI.name("book") .. ", spell wheel " .. UI.name("wheel")); if data.hints and data.rides == 0 then saved.hinted = nil end; saveAt = now() + 0.6 end,
    })
    ready = true
    if vise.exports and vise.exports.provide then 
        vise.exports.provide("wand.menu", function() return UI.isOpen() end)
        vise.exports.provide("wand.key", function(id) return (id == "draw" or id == "cast" or id == "next" or id == "menu" or id == "book" or id == "wheel") and UI.name(id) or nil end) -- for the broom's help card
        local function refresh()
            table.clear(wheelIcons)
            for _,p in ipairs(loadout.slots) do
                local icon = h.icons and h.icons[loadout.runtime[p]]
                if icon then table.insert(wheelIcons,icon) end
            end
            local flags = {}
            for p in ipairs(Catalog.ids) do flags[p] = loadout.available[p] and "1" or "0" end
            Book.flags = table.concat(flags)
            Book.slots = table.concat(loadout.slots,",")
        end
        refresh()
        vise.exports.provide("wand.book", function() -- for the spell book: which spell, whether it may open, and how often its keys were pressed
            return { gold = Menu.hud.active and h.gold and h.gold() or "", free = Book.can == true and not UI.isOpen() and not Book.held and h.blocked() == nil, tab = OWN.wheeltab and Menu.hud.active == true and not off and not UI.isOpen() and h.blocked() == nil, slow = OWN.slow, page = loadout:page(h.selected()), slots = Book.slots, flags = Book.flags, learned = loadout.learned, n = h.selected(), all = #h.spells, out = Menu.hud.active == true, ok = Book.can == true and not UI.isOpen() and not Book.busy and h.blocked() == nil, ride = off, book = Book.n, wheel = Book.w, down = Book.down, pad = UI.onPad() }
        end)
        vise.exports.provide("wand.hush", function() Book.at = now() end)
        vise.exports.provide("wand.tap", function() -- a short press of Tab: the wand away, and out again
            if not Menu.hud.active then Menu.tapped = true; return end
            local ok, me = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h"); if ok and me then pcall(vise.native.call, "WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", me, vise.joaat("weapon_unarmed"), false, 0, false, false, 0) end
        end)
        vise.exports.provide("wand.pick", choose)
        vise.exports.provide("wand.read", function(p) return choose(loadout.runtime[p]) end)
        vise.exports.provide("wand.assign", function(p,i)
            if not loadout:assign(p,i) then return false end
            refresh()
            write()
            return true
        end)
        vise.exports.provide("wand.unlock", function(id)
            if not loadout:grant(id) then return false end
            local n = loadout.runtime[table.find(Catalog.ids,id)]
            titles[n] = h.spells[n]
            refresh()
            write()
            return true
        end)
    end
end

-- what the game must not do while the menu is open; the camera stays free. The same list as the broom's
local QUIET = { 0x4CF871D0, 0x0F39B3D4, 0x972F8D1E, 0xE8342FF2, 0x580C4473, 0xF1301666, 0xAC4BD4F1, 0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220, 0x07CE1E61, 0xF84FA74F,
    0xB2F377E8, 0xE30CD707, 0xDE794E3E, 0xDB096B85, 0x06052D11, 0x7DCA9C75, 0xB73BCA77, 0xF19BE385, 0x9469BE68, 0xCEE12B50, 0xD0842EDF, 0xF78D7337, 0x7F8D09B8,
    0x9959A6F0, 0xF8982F00, 0xF63A17F9, 0x26A18F47, 0x09A92B8B, 0xF6BB7378, 0x424BD2D2, 0xFEFAB9B4, 0x63A0D258, 0x65D24C98, 0x22E0F7E7, 0x9785CE13, 0x889A626F,
    0x4D8FB4C1, 0xFDA83190 }

function Menu.tick(call, casting, holding) -- first thing every frame
    local t = now(); alive = t; if Menu.hud.active and t >= quietAt then quietAt = t + 0.1; quiet = hidden(call, casting); local me = call("PLAYER::PLAYER_PED_ID", "->h"); stars = me ~= nil and (call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me) or 0) > 0 end; if t >= (Menu.reportAt or 0) then Menu.reportAt = t + 0.5; report(t) end; local dt = math.clamp(t - at, 1 / 240, 0.1); at = t
    starAt = math.clamp(starAt + (stars and dt or -dt) * 5, 0, 1); starred = starAt * starAt * (3 - 2 * starAt)
    off = ask("broom.riding") or ask("broom.menu")
    UI.tick(t, dt, false) -- also while the broom has the controls: holding Backspace must reset these keys too
    Book.busy = casting == true; Book.held = holding == true; Book.can = not off or Menu.free == true and not ask("broom.menu"); Book.down = Book.can and UI.down("wheel"); if Book.can then if UI.hit("book") then Book.n += 1 end; if UI.hit("wheel") then Book.w += 1; local out = Menu.hud.active == true; host.log("the wheel's key was pressed (" .. UI.name("wheel") .. "), the wand is " .. (out and "out" or "away")); if not out and not off and not UI.isOpen() and host.blocked() == nil then Menu.note("Take out the wand first") end end end
    if UI.isOpen() and (off or host.blocked()) then UI.close() end -- something happened to you while it was open
    if UI.isOpen() then for _, c in ipairs(QUIET) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, false) end end
    Menu.quick(call, t)
    if saveAt and t >= saveAt then write() end
end
local ASK = { ui = UI, live = live, slot = function(i) local n = loadout.runtime[loadout.slots[i]]; return n and loadout:can(n) and n or nil end, log = function(s) host.log(s) end }
function ASK.fill(call) ASK.call, ASK.wheel, ASK.rest, ASK.selected, ASK.pick, ASK.gold = call, host.wheel, host.rest, host.selected, host.pick, host.gold; ASK.fill = nil end
function Menu.quick(call, t) -- the number keys and LT + a face button
    if not ready then return end; if ASK.fill then ASK.fill(call) end
    Quick.on = OWN.keys8; ASK.aloft = off; ASK.early = Menu.early -- lib/wand_lock.luau
    ASK.out = Menu.hud.active == true and not UI.isOpen() and not hushed() and (not off or Menu.free == true)
    local ok, e = pcall(Quick.tick, t, ASK); if not ok then Quick.clear(); OWN.keys8 = false; host.log("quick casts switched off: " .. tostring(e)) end
end
function Menu.stop() if saveAt then write() end end
return Menu
