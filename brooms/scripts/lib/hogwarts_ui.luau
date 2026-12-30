-- Key bindings and the in-game menu, shared by the broom and the wand, and everything it draws.
-- The script calls tick() once a frame, asks down() / hit() instead of reading keys itself,
-- and calls draw() from its HUD callback. No game natives in here, so draw() is safe on the render thread.
-- Licence: GPL-3.0, see LICENSE in the repository.

-- What can be bound comes from the script: { id, label, key, pad }. pad: controller button names as VISE knows them
-- (Xbox names); "LB+X" means hold LB and press X, "" = not set. LSTICK_UP and so on are the
-- four ways a stick can be pushed, and work anywhere a button does.
-- The action called "menu" opens and closes the menu. The keys that move around in the menu can be changed too.
-- Nobody can lock himself out: holding Backspace, or both sticks pressed in, for 5 seconds puts every key back to normal.

-- Keys the "press a key" step listens for. Not Esc: that is the pause menu.
local KEYS = {}
for c in string.gmatch("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", ".") do KEYS[#KEYS + 1] = c end
for _, k in ipairs({ "ENTER", "BACKSPACE" }) do KEYS[#KEYS + 1] = k end
for i = 1, 12 do KEYS[#KEYS + 1] = "F" .. i end
for i = 0, 9 do KEYS[#KEYS + 1] = "NUMPAD" .. i end
for _, k in ipairs({ "SPACE", "SHIFT", "CTRL", "ALT", "TAB", "CAPSLOCK", "UP", "DOWN", "LEFT", "RIGHT", "HOME", "END", "PAGEUP", "PAGEDOWN",
    "INSERT", "DELETE", "MULTIPLY", "ADD", "SUBTRACT", "DECIMAL", "DIVIDE", "LMB", "RMB", "MMB", "XBUTTON1", "XBUTTON2",
    "SEMICOLON", "EQUALS", "COMMA", "MINUS", "PERIOD", "SLASH", "GRAVE", "LBRACKET", "BACKSLASH", "RBRACKET", "APOSTROPHE" }) do KEYS[#KEYS + 1] = k end
local PADS = { "A", "B", "X", "Y", "RB", "LT", "RT", "LS", "RS", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" } -- LB alone is only a "hold" button
local STICK = { LSTICK_UP = { "LY", 1 }, LSTICK_DOWN = { "LY", -1 }, LSTICK_LEFT = { "LX", -1 }, LSTICK_RIGHT = { "LX", 1 },
    RSTICK_UP = { "RY", 1 }, RSTICK_DOWN = { "RY", -1 }, RSTICK_LEFT = { "RX", -1 }, RSTICK_RIGHT = { "RX", 1 } }
for k in pairs(STICK) do PADS[#PADS + 1] = k end
local KNOWN_KEY, KNOWN_PAD = {}, { [""] = true }
for _, k in ipairs(KEYS) do KNOWN_KEY[k] = true end
for _, b in ipairs(PADS) do KNOWN_PAD[b] = true; KNOWN_PAD["LB+" .. b] = true; KNOWN_PAD["LT+" .. b] = true; KNOWN_PAD["LT+RB+" .. b] = true end

local NICE = { ENTER = "Enter", BACKSPACE = "Backspace", SPACE = "Space", SHIFT = "Shift", CTRL = "Ctrl", ALT = "Alt", TAB = "Tab", CAPSLOCK = "Caps Lock", UP = "Up arrow", DOWN = "Down arrow",
    LEFT = "Left arrow", RIGHT = "Right arrow", HOME = "Home", END = "End", PAGEUP = "Page Up", PAGEDOWN = "Page Down", INSERT = "Insert", DELETE = "Delete",
    MULTIPLY = "Num *", ADD = "Num +", SUBTRACT = "Num -", DECIMAL = "Num .", DIVIDE = "Num /", LMB = "Left mouse", RMB = "Right mouse", MMB = "Middle mouse", XBUTTON1 = "Mouse 4", XBUTTON2 = "Mouse 5",
    SEMICOLON = ";", EQUALS = "=", COMMA = ",", MINUS = "-", PERIOD = ".", SLASH = "/", GRAVE = "`", LBRACKET = "[", BACKSLASH = "\\", RBRACKET = "]", APOSTROPHE = "'" }
for i = 0, 9 do NICE["NUMPAD" .. i] = "Num " .. i end
local ARROW = { DPAD_UP = "D-pad up", DPAD_DOWN = "D-pad down", DPAD_LEFT = "D-pad left", DPAD_RIGHT = "D-pad right",
    LSTICK_UP = "Left stick up", LSTICK_DOWN = "Left stick down", LSTICK_LEFT = "Left stick left", LSTICK_RIGHT = "Left stick right",
    RSTICK_UP = "Right stick up", RSTICK_DOWN = "Right stick down", RSTICK_LEFT = "Right stick left", RSTICK_RIGHT = "Right stick right" }
local PS = { A = "Cross", B = "Circle", X = "Square", Y = "Triangle", LB = "L1", RB = "R1", LT = "L2", RT = "R2", LS = "L3", RS = "R3" }

return function(ACTIONS) -- one menu for each script that calls this
local UI = {}
ACTIONS = table.clone(ACTIONS)
for _, n in ipairs({ { "up", "up", "UP", "DPAD_UP" }, { "dn", "down", "DOWN", "DPAD_DOWN" }, { "lf", "left", "LEFT", "DPAD_LEFT" },
    { "rt", "right", "RIGHT", "DPAD_RIGHT" }, { "ok", "choose", "ENTER", "A" }, { "no", "back", "BACKSPACE", "B" } }) do
    ACTIONS[#ACTIONS + 1] = { id = "menu_" .. n[1], label = "In this menu: " .. n[2], key = n[3], pad = n[4], nav = true } -- only count while it is open
end
local BY = {}
for _, a in ipairs(ACTIONS) do BY[a.id] = a end

-- ---- state ----
local bind = { key = {}, pad = {} }
local was, edge, held = {}, {}, {}
local menu = { open = false, page = 1, row = { 1, 1, 1, 1 }, nav = {}, capture = nil }
local PAGES = { "", "Settings", "Keys" }
local host = nil
local clock, rescueAt, rescued = 0, nil, false
local hints, rides, hintUntil = true, 0, 0
local bar = { a = 0, fullAt = 0 }
local family = "none"
local card = { seen = false, a = 0 } -- the help card for the first time he plays
local onPad = false -- the last thing used was the controller

local function defaults()
    for _, a in ipairs(ACTIONS) do bind.key[a.id] = a.key or ""; bind.pad[a.id] = a.pad or "" end
end
defaults()

local function save()
    if host then host.save({ key = table.clone(bind.key), pad = table.clone(bind.pad), hints = hints, rides = rides, card = card.seen, layout = host.layout }) end
end

local function keyDown(k)
    if k == "" then return false end
    if k == "CTRL" then return vise.input.is_down("LCONTROL") or vise.input.is_down("CONTROL") end
    if k == "SHIFT" then return vise.input.is_down("LSHIFT") or vise.input.is_down("SHIFT") end
    return vise.input.is_down(k)
end
local function padHeld(b) -- one button, or a stick pushed that way
    local st = STICK[b]
    if st then return vise.input.pad_axis(st[1]) * st[2] > 0.6 end
    return vise.input.pad_is_down(b)
end
-- UI.order: a button that was down before LB stays what it is on its own (he boosts or turns, then holds LB to aim). UI.single: LB is held for the wand, the sticks fly on
local early: { [string]: boolean }, lbWas = {}, false
local chords = false; for _, a in ipairs(ACTIONS) do if a.chord then chords = true end end
local function alone(b) return early[b] == true or UI.single == true and STICK[b] ~= nil end
local function padDown(b)
    if b == "" or family == "none" then return false end
    if b:sub(1, 3) == "LB+" then return vise.input.pad_is_down("LB") and not alone(b:sub(4)) and padHeld(b:sub(4)) end
    if b:sub(1, 6) == "LT+RB+" then return vise.input.pad_is_down("LT") and vise.input.pad_is_down("RB") and padHeld(b:sub(7)) end
    if b:sub(1, 3) == "LT+" then return vise.input.pad_is_down("LT") and not (vise.input.pad_is_down("RB") and chords) and padHeld(b:sub(4)) end
    -- a button on its own does not count while LB is held for a combination that uses it
    if vise.input.pad_is_down("LB") and not alone(b) then
        for _, other in pairs(bind.pad) do if other == "LB+" .. b then return false end end
    end
    return padHeld(b)
end

local function niceKey(k) return k == "" and "not set" or NICE[k] or k end
local function nicePad(b)
    if b == "" then return "not set" end
    local ps = family == "dualsense" or family == "dualshock"
    local one = function(x) return ARROW[x] or (ps and PS[x]) or x end
    if b:sub(1, 6) == "LT+RB+" then return one("LT") .. " + " .. one("RB") .. " + " .. one(b:sub(7)) end
    if b:sub(1, 3) == "LT+" then return one("LT") .. " + " .. one(b:sub(4)) end
    if b:sub(1, 3) == "LB+" then return one("LB") .. " + " .. one(b:sub(4)) end
    return one(b)
end
local function name(id) -- the button to show in a hint: the controller's when one is connected and the action has one
    if family ~= "none" and bind.pad[id] ~= "" then return nicePad(bind.pad[id]) end
    return niceKey(bind.key[id])
end
UI.name = name

-- ---- what the flight script asks ----
function UI.setup(h)
    host = h; PAGES[1] = h.title
    local saved = h.load()
    if type(saved) ~= "table" then return end
    for _, a in ipairs(ACTIONS) do
        local k, p = type(saved.key) == "table" and saved.key[a.id], type(saved.pad) == "table" and saved.pad[a.id]
        if KNOWN_KEY[k] then bind.key[a.id] = k end
        if KNOWN_PAD[p] and saved.layout == h.layout then bind.pad[a.id] = p end -- buttons saved for an older layout are dropped
    end
    hints = saved.hints ~= false
    if type(saved.rides) == "number" then rides = saved.rides end
    card.seen = saved.card == true
end
function UI.cardSeen() return card.seen end
function UI.cardUp() return card.till ~= nil end
function UI.showCard(rows, seconds) card.rows = rows; card.till = clock + seconds end -- rows: { heading } or { label, button }
function UI.cardRows(rows) card.rows = rows end
function UI.closeCard()
    if not card.till then return end
    card.till = nil
    if not card.seen then card.seen = true; save() end
end
function UI.isOpen() return menu.open end
function UI.down(id) return not menu.open and held[id] == true end
function UI.hit(id) return not menu.open and edge[id] == true end
function UI.pull(id) -- how far: a key or button is 1, a stick or trigger anything from 0 to 1
    if menu.open then return 0 end
    if keyDown(bind.key[id]) then return 1 end
    local b = bind.pad[id]; local st = STICK[b]
    if family == "none" then return 0 end
    if st or b == "LT" or b == "RT" then
        if vise.input.pad_is_down("LB") and not alone(b) then -- held for a combination that uses this stick or trigger
            for _, other in pairs(bind.pad) do if other == "LB+" .. b then return 0 end end
        end
        if st then return math.clamp(vise.input.pad_axis(st[1]) * st[2] / 0.92, 0, 1) end
        return math.clamp((vise.input.pad_axis(b) - 0.06) / 0.9, 0, 1)
    end
    return padDown(b) and 1 or 0
end
function UI.pad() return family ~= "none" end
function UI.onPad() return onPad end
function UI.axis(a) return (menu.open or family == "none") and 0 or vise.input.pad_axis(a) end -- the camera stick
function UI.close()
    if menu.open and menu.page == 4 then host.grip.stop() end
    menu.open = false; menu.capture = nil
end
function UI.openGrip() -- the "adjust your grip" page: up / down picks a line, left / right changes it
    menu.open = true; menu.page = 4; menu.row[4] = 1; menu.capture = nil; menu.note = nil; menu.nav = {}; menu.rows = host.grip.rows(); hintUntil = 0
end
function UI.inGrip() return menu.open and menu.page == 4 end
function UI.started() -- a ride starts, or the wand comes out: show the main keys the first few times
    if not hints then return end
    rides += 1; hintUntil = clock + 9
    if rides >= 5 then hints = false end
    save()
end

-- ---- menu ----
local function rowsOf(page) -- { label, value }, or { label, key, pad } on the keys page
    local out = {}
    if page == 1 then
        local cur = host.selected()
        for i, n in ipairs(host.items) do out[i] = { label = n, value = i == cur and "selected" or "" } end
    elseif page == 2 then
        for i, s in ipairs(host.settings) do out[i] = { label = s.label, value = s.value() } end
        out[#out + 1] = { label = "Show the main keys at the start", value = hints and "on" or "off" }
    elseif page == 4 then out = host.grip.rows()
    else
        for i, a in ipairs(ACTIONS) do out[i] = { label = a.label, key = niceKey(bind.key[a.id]), pad = nicePad(bind.pad[a.id]) } end
        out[#out + 1] = { label = "Put all keys back to normal", key = "", pad = "" }
    end
    return out
end

local function assign(device, id, value)
    local map = bind[device]
    local text = BY[id].label .. " is now " .. (device == "key" and niceKey(value) or nicePad(value))
    for _, a in ipairs(ACTIONS) do
        if a.id ~= id and map[a.id] == value and a.nav == BY[id].nav then
            map[a.id] = map[id] -- swap, so no key ever does two things
            text ..= ". " .. a.label .. " moved to " .. (device == "key" and niceKey(map[a.id]) or nicePad(map[a.id]))
        end
    end
    map[id] = value; menu.capture = nil; menu.note = text
    for _, a in ipairs(ACTIONS) do was[a.id] = true end -- the key is still held: wait for its release
    for k in pairs(menu.nav) do menu.nav[k].was = true end
    save()
end

local function captureTick()
    local c = menu.capture
    if clock > c.till then menu.capture = nil; menu.note = "Nothing changed"; return end
    for _, k in ipairs(KEYS) do
        local d = keyDown(k)
        if d and c.seen[k] == false then assign("key", c.id, k); return end
        c.seen[k] = d
    end
    if family == "none" then return end
    local lb = vise.input.pad_is_down("LB")
    local chord = BY[c.id].chord and vise.input.pad_is_down("LT") and (vise.input.pad_is_down("RB") and "LT+RB+" or "LT+") or nil -- a quick cast: LT, or LT and RB, are its "hold" buttons
    for _, b in ipairs(PADS) do
        local d = padHeld(b)
        if BY[c.id].chord and (b == "LT" or b == "RB") then d = false end
        if d and c.seenPad[b] == false then assign("pad", c.id, (chord or lb and "LB+" or "") .. b); return end
        c.seenPad[b] = d
    end
end

local function navKey(id, repeats)
    local n = menu.nav[id]; if not n then n = { was = true }; menu.nav[id] = n end
    local d = held["menu_" .. id]
    local fire = false
    if d and not n.was then fire = true; n.at = clock + 0.4
    elseif d and repeats and n.at and clock >= n.at then fire = true; n.at = clock + 0.09 end
    if not d then n.at = nil end
    n.was = d
    return fire
end

local function openMenu()
    menu.open = true; menu.capture = nil; menu.note = nil; menu.nav = {}; hintUntil = 0
    menu.page = 1; menu.row = { host.selected(), 1, 1, 1 }
end

local function menuTick()
    if menu.capture then captureTick(); menu.rows = rowsOf(menu.page); return end
    local up, dn = navKey("up", true), navKey("dn", true)
    local lf, rt = navKey("lf", menu.page == 4), navKey("rt", menu.page == 4)
    local ok, no = navKey("ok"), navKey("no")
    if no then UI.close(); return end
    if menu.page == 4 then
        if lf or rt then host.grip.change(menu.row[4], rt and 1 or -1); menu.note = nil end
    elseif lf or rt then menu.page = (menu.page - 1 + (rt and 1 or -1)) % 3 + 1; menu.note = nil end
    local rows = rowsOf(menu.page)
    local r = math.clamp(menu.row[menu.page], 1, #rows)
    if up then r = (r - 2) % #rows + 1; menu.note = nil end
    if dn then r = r % #rows + 1; menu.note = nil end
    menu.row[menu.page] = r
    if ok then
        if menu.page == 1 then host.pick(r)
        elseif menu.page == 2 then
            if r <= #host.settings then
                local s = host.settings[r]
                menu.note = s.run() or nil
                if s.closes or not menu.open then UI.close(); return end
            else hints = not hints; if hints then rides = 0 end; save() end
        elseif menu.page == 4 then
            if host.grip.run(r) then UI.close(); return end
        elseif r <= #ACTIONS then
            menu.capture = { id = ACTIONS[r].id, till = clock + 6, seen = {}, seenPad = {} }
        else defaults(); save(); menu.note = "All keys are back to normal" end
        rows = rowsOf(menu.page)
    end
    menu.rows = rows
end

-- One call a frame, before anything asks down() or hit(). riding: he is on the broom (for the boost bar).
function UI.tick(t, dt, riding, meter, endless)
    clock = t
    family = vise.input.pad_connected() and vise.input.pad_type() or "none"
    if family == "generic" then family = "none" end -- VODKA turns the keyboard into a pretend pad that shows up as this
    local typing = menu.capture ~= nil
    local lb = UI.order == true and family ~= "none" and vise.input.pad_is_down("LB")
    if not lb then early = {} elseif not lbWas then for _, b in ipairs(PADS) do early[b] = padHeld(b) end
    else for b, on in pairs(early) do if on and not padHeld(b) then early[b] = false end end end
    lbWas = lb
    if family == "none" then onPad = false
    else
        for _, ax in ipairs({ "LX", "LY", "RX", "RY", "LT", "RT" }) do if math.abs(vise.input.pad_axis(ax)) > 0.25 then onPad = true end end
    end
    for _, a in ipairs(ACTIONS) do
        local k = bind.key[a.id]
        local kd, pd = keyDown(k), padDown(bind.pad[a.id])
        local d = kd or pd
        if pd then onPad = true elseif kd then onPad = false end
        local tap = k ~= "" and vise.input.just_pressed(k) -- a tap shorter than one frame
        edge[a.id] = not was[a.id] and (d or tap)
        was[a.id] = d; held[a.id] = d
    end
    -- the way out if the keys are a mess
    local both = vise.input.is_down("BACKSPACE") or family ~= "none" and vise.input.pad_is_down("LS") and vise.input.pad_is_down("RS")
    if not both then rescueAt = nil; rescued = false
    elseif not rescued then
        rescueAt = rescueAt or t
        if t - rescueAt >= 5 then rescued = true; menu.capture = nil; defaults(); save(); menu.note = "All keys are back to normal"; host.say(menu.note) end
    end
    if edge.menu and not typing then
        if menu.open then UI.close() elseif not host.canOpen or host.canOpen() then openMenu() end
    elseif menu.open and menu.page == 4 and edge.tune then UI.close() end
    if menu.open then menuTick() end
    if card.till and (menu.open or t > card.till) then UI.closeCard() end
    card.a += ((card.till and 1 or 0) - card.a) * (1 - math.exp(-7 * dt))
    -- the boost bar fades out while it is full
    if not riding or endless or (meter or 1) < 0.995 then bar.fullAt = t end
    local want = riding and not endless and t - bar.fullAt < 1.5 and 1 or 0
    bar.a += (want - bar.a) * (1 - math.exp(-8 * dt))
end

-- ---- drawing (render thread) ----
local GOLD, WHITE, GREY = { 0.95, 0.80, 0.35 }, { 0.95, 0.95, 0.96 }, { 0.66, 0.67, 0.72 }
local function text(x, y, s, size, c, a, weight, align)
    local ok = vise.ui.draw_text_px and vise.ui.draw_text_px(x, y, s, size, c[1], c[2], c[3], a, weight or 0, align or 0)
    if not ok then -- older overlay: one size only
        local w = align and align > 0 and vise.ui.measure_text and vise.ui.measure_text(s) or 0
        vise.ui.draw_text(x - (align == 1 and w / 2 or align == 2 and w or 0), y, s, c[1], c[2], c[3], a)
    end
end
local function width(s, size)
    local w = vise.ui.measure_text_px and vise.ui.measure_text_px(s, size, 0) or 0
    return w > 0 and w or #s * size * 0.52
end
local function pill(cx, y, lines, s, top) -- centred lines on one dark plate; y is its bottom edge
    local size, pad, w = 19 * s, 12 * s, 0
    for _, l in ipairs(lines) do w = math.max(w, width(l, size)) end
    local h = #lines * 25 * s + 12 * s
    vise.ui.draw_rect(cx - w / 2 - pad, y - h, w + pad * 2, h, 0.04, 0.04, 0.06, 0.72, 8 * s)
    for i, l in ipairs(lines) do text(cx, y - h + 7 * s + (i - 1) * 25 * s, l, size, i == 1 and top or GREY, 1, 0, 1) end
    return y - h - 8 * s
end

local function drawMenu(vw, vh, s)
    local rows = menu.rows; if not rows then return end
    local keysPage = menu.page == 3
    local rowH, w = math.min(31, 860 / #rows) * s, (keysPage and 720 or 560) * s
    local h = 98 * s + #rows * rowH + 68 * s
    local x, y = vw - w - 48 * s, math.max(24 * s, (vh - h) / 2)
    vise.ui.draw_rect(x, y, w, h, 0.04, 0.04, 0.06, 0.90, 12 * s)
    vise.ui.draw_rect(x, y + 58 * s, w, 1.5 * s, 1, 1, 1, 0.12)
    local tx = x + 24 * s
    for i, p in ipairs(menu.page == 4 and { "Adjust your grip" } or PAGES) do
        local on = i == menu.page or menu.page == 4
        text(tx, y + 18 * s, p, 25 * s, on and GOLD or GREY, 1, on and 2 or 0)
        local tw = width(p, 25 * s)
        if on then vise.ui.draw_rect(tx, y + 55 * s, tw, 4 * s, GOLD[1], GOLD[2], GOLD[3], 1, 2 * s) end
        tx += tw + 34 * s
    end
    if keysPage then
        text(x + 385 * s, y + 68 * s, "Keyboard", 16 * s, GREY, 1)
        text(x + 505 * s, y + 68 * s, "Controller", 16 * s, GREY, 1)
    end
    local ry = y + 92 * s
    for i, r in ipairs(rows) do
        local on = i == menu.row[menu.page]
        if on then vise.ui.draw_rect(x + 12 * s, ry, w - 24 * s, rowH - 2 * s, GOLD[1], GOLD[2], GOLD[3], 0.18, 6 * s) end
        text(x + 24 * s, ry + 5 * s, r.label, 19 * s, WHITE, 1)
        if keysPage then
            local c = on and menu.capture
            text(x + 385 * s, ry + 5 * s, c and "press a key or button..." or r.key, 19 * s, GOLD, 1)
            if not c then text(x + 505 * s, ry + 5 * s, r.pad, 19 * s, r.pad == "not set" and GREY or GOLD, 1) end
        else text(x + w - 24 * s, ry + 5 * s, r.value, 19 * s, GOLD, 1, 0, 2) end
        ry += rowH
    end
    local foot = name("menu_up") .. " / " .. name("menu_dn") .. ": move,   "
    if menu.capture then foot = "Wait a moment to cancel"
    elseif menu.page == 4 then foot ..= name("menu_lf") .. " / " .. name("menu_rt") .. ": change,   " .. name("menu_no") .. ": done"
    else foot ..= name("menu_ok") .. ": choose,   " .. name("menu_lf") .. " / " .. name("menu_rt") .. ": page,   " .. name("menu_no") .. ": close" end
    if keysPage and not menu.note then text(x + 24 * s, ry + 12 * s, "Stuck? Hold Backspace, or press both sticks in, for 5 seconds: all keys go back to normal.", 16 * s, GREY, 1) end
    if menu.note then text(x + 24 * s, ry + 8 * s, menu.note, 17 * s, WHITE, 1) end
    text(x + 24 * s, ry + 34 * s, foot, 16 * s, GREY, 1)
end

local function drawCard(vw, vh, s)
    local a, rowH, w = card.a, 29 * s, 470 * s
    local h = 78 * s + 50 * s
    for _, r in ipairs(card.rows) do h += r[2] and rowH or 38 * s end
    local x, y = vw - w - 48 * s, (vh - h) / 2
    vise.ui.draw_rect(x, y, w, h, 0.04, 0.04, 0.06, 0.86 * a, 12 * s)
    text(x + 24 * s, y + 18 * s, "VI Brooms and Spells", 25 * s, GOLD, a, 2)
    vise.ui.draw_rect(x + 24 * s, y + 56 * s, w - 48 * s, 1.5 * s, 1, 1, 1, 0.14 * a)
    local ry = y + 62 * s
    for _, r in ipairs(card.rows) do
        if r[2] then
            text(x + 24 * s, ry + 4 * s, r[1], 18 * s, WHITE, a); text(x + w - 24 * s, ry + 4 * s, r[2], 18 * s, GOLD, a, 0, 2); ry += rowH
        else text(x + 24 * s, ry + 12 * s, r[1], 16 * s, GREY, a); ry += 38 * s end
    end
    text(x + 24 * s, ry + 18 * s, "Every key can be changed in the menus.", 16 * s, GREY, a)
end

function UI.draw(hud) -- hud: { active, meter, boosting, notice }
    local vw, vh = vise.ui.viewport_size(); if vw <= 0 then return end
    local s = vh / 1080
    local cx, y = vw / 2, vh - 90 * s
    if hud.meter and bar.a > 0.02 then
        local w, x, a = 220 * s, cx - 110 * s, bar.a
        vise.ui.draw_rect(x - 2 * s, y - 5 * s, w + 4 * s, 10 * s, 0, 0, 0, 0.5 * a, 5 * s)
        local c = hud.boosting and { 1, 0.95, 0.70 } or GOLD
        if hud.meter > 0.01 then vise.ui.draw_rect(x, y - 3 * s, w * hud.meter, 6 * s, c[1], c[2], c[3], 0.95 * a, 3 * s) end
    end
    if menu.open then drawMenu(vw, vh, s); return end
    if card.a > 0.02 and card.rows then drawCard(vw, vh, s) end
    local at = y - 16 * s
    if hud.notice then at = pill(cx, at, { hud.notice }, s, GOLD) end
    if hud.active and clock < hintUntil then
        pill(cx, at, host.hint(name), s, WHITE)
    end
end

return UI
end
