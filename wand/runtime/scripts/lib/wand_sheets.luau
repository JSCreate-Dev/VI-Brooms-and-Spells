--!strict
-- The wand's pictures as sheets in video memory. VISE's draw_image looks its file up on the disk at every single call (0.2 ms here);
-- a canvas does not. One canvas holds a whole sequence; a cut-out rectangle shows one picture of it.
-- Unpacked a little per frame, so nothing stutters; until a sheet is ready the wand draws the old picture files.
local Sheets = { at = {} :: { [string]: { number } }, books = {} :: { [string]: { number } }, ids = {} :: { number }, state = "waiting", left = 0, bad = nil :: string?, waits = 0, count = 0, all = 0, warmed = 0 }

local ORDER = { "one1", "ball1", "jet1", "jet2", "jet3", "dir1", "smoke1", "glowsmoke1", "still1", "whisp1", "lick1", "burn1", "wild1" }
local LOAD: { [string]: () -> any } = {
    one1 = function() return require("wand_sheet_one1") end,
    ball1 = function() return require("wand_sheet_ball1") end,
    jet1 = function() return require("wand_sheet_jet1") end,
    jet2 = function() return require("wand_sheet_jet2") end,
    jet3 = function() return require("wand_sheet_jet3") end,
    dir1 = function() return require("wand_sheet_dir1") end,
    smoke1 = function() return require("wand_sheet_smoke1") end,
    glowsmoke1 = function() return require("wand_sheet_glowsmoke1") end,
    still1 = function() return require("wand_sheet_still1") end,
    whisp1 = function() return require("wand_sheet_whisp1") end,
    lick1 = function() return require("wand_sheet_lick1") end,
    burn1 = function() return require("wand_sheet_burn1") end,
    wild1 = function() return require("wand_sheet_wild1") end,
}
local job: any = nil
local out: buffer? = nil
local done = 0
local askAt, refused = 0, 0
local fresh: { number }, warmAt = {}, 0 -- sheets that were never drawn yet
local SPARE = 2 -- VISE has 16 places for all mods together: so many must still be free after each of ours
Sheets.all = #ORDER

local function settle(why: string) -- the table is full: what is in stays, the picture files do the rest
    Sheets.state = "part"; Sheets.bad = why; job, out = nil, nil
end
local function room(): boolean -- are there places left for others?
    local got: { number } = {}
    for _ = 1, SPARE do local id = vise.ui.canvas_create(16, 16); if id then table.insert(got, id) end end
    for _, id in ipairs(got) do vise.ui.canvas_destroy(id) end
    return #got == SPARE
end

local function start(name: string)
    local m = LOAD[name]()
    local d: string = m.d; m.d = nil -- the module stays in VISE's memory, its long text need not
    local size: number = m.size
    if not out or buffer.len(out) ~= size * size * 4 then out = nil; out = buffer.create(size * size * 4) end
    local lut = table.create(64, 0)
    for i = 0, 63 do
        local function b(k: number): number return tonumber(string.sub(m.lut, i * 8 + k * 2 + 1, i * 8 + k * 2 + 2), 16) :: number end
        lut[i + 1] = b(0) + b(1) * 256 + b(2) * 65536 + b(3) * 16777216
    end
    -- one table for every 12-bit start: symbol * 16 + length
    local tab = buffer.create(4096 * 2); local code = 0
    for ln = 1, 12 do
        for s = 0, 64 do
            if tonumber(string.sub(m.len, s + 1, s + 1), 16) == ln then
                local from = bit32.lshift(code, 12 - ln)
                for k = from, from + bit32.lshift(1, 12 - ln) - 1 do buffer.writeu16(tab, k * 2, s * 16 + ln) end
                code += 1
            end
        end
        code *= 2
    end
    local blank = buffer.create(m.run * 4); for i = 0, m.run - 1 do buffer.writeu32(blank, i * 4, lut[1]) end -- see-through, but in the flame's colour: no dark seam when the picture is stretched
    job = { name = name, m = m, d = buffer.fromstring(d), size = size, lut = lut, tab = tab, blank = blank, row = 0, at = 0, bits = 0, n = 0, up = buffer.create(size + 1), cur = buffer.create(size + 1) }
end

local function rows(j: any, till: number)
    local d, tab, lut, size, o = j.d :: buffer, j.tab :: buffer, j.lut :: { number }, j.size :: number, out :: buffer
    local at, bits, n, last = j.at :: number, j.bits :: number, j.n :: number, buffer.len(j.d) :: number
    local readu8, writeu8, readu16, writeu32 = buffer.readu8, buffer.writeu8, buffer.readu16, buffer.writeu32
    local rshift, lshift, band = bit32.rshift, bit32.lshift, bit32.band
    local run: number = j.m.run; local most = j.row + 20 -- lines a frame, however fast the PC is: VISE counts steps, not time
    while j.row < size and j.row < most do
        local up, cur = j.up :: buffer, j.cur :: buffer -- column x is kept at x + 1; place 0 is the empty border
        local x, base = 0, j.row * size * 4
        while x < size do
            while n < 12 do
                local c = 0
                if at < last then c = readu8(d, at); if c == 112 then c = 92 end; c -= 48; at += 1 end
                bits = lshift(band(bits, 0xFFF), 6) + c; n += 6
            end
            local e = readu16(tab, band(rshift(bits, n - 12), 0xFFF) * 2); local s = rshift(e, 4); n -= band(e, 15)
            if s == 64 then
                buffer.fill(cur, x + 1, 0, run); buffer.copy(o, base + x * 4, j.blank)
                x += run
            else
                local l, u, ul = readu8(cur, x), readu8(up, x + 1), readu8(up, x)
                if ul >= l and ul >= u then s += l < u and l or u elseif ul <= l and ul <= u then s += l > u and l or u else s += l + u - ul end
                s = band(s, 63); writeu8(cur, x + 1, s); writeu32(o, base + x * 4, lut[s + 1])
                x += 1
            end
        end
        j.up, j.cur = cur, up; j.row += 1
        if vise.time.clock() > till then break end
    end
    j.at, j.bits, j.n = at, bits, n
end

function Sheets.tick(most: number, overlay: boolean?) -- most: seconds it may take now; overlay: VISE's overlay has already drawn, so a refusal means there is no room
    if Sheets.state == "ready" or Sheets.state == "off" or Sheets.state == "part" then return end
    if not job then
        local name = ORDER[done + 1]
        if not name then Sheets.state = "ready"; out = nil; return end
        Sheets.state = "loading"
        start(name); return
    end
    local j = job
    if j.row < j.size then rows(j, vise.time.clock() + most); return end
    if vise.time.clock() < askAt then return end
    local id = vise.ui.canvas_create(j.size, j.size)
    if not id then -- before the overlay is there VISE refuses everything: keep the unpacked sheet and ask again. v0.13 gave up here
        askAt = vise.time.clock() + 0.5; Sheets.waits += 1
        if overlay then refused += 1; if refused >= 6 then settle("no free place for " .. j.name) end end
        return
    end
    refused = 0
    if not room() then vise.ui.canvas_destroy(id); settle("the last places are left to other mods"); return end
    table.insert(Sheets.ids, id)
    if not vise.ui.canvas_update(id, out :: buffer) then error("picture sheet " .. j.name .. " was not taken") end
    local m = j.m
    for _, b in ipairs(m.names) do
        local name, first, count, turns, turn0 = b[1], b[2], b[3], b[4], b[5]
        for t = 0, math.max(turns, 1) - 1 do for k = 0, count - 1 do
            local c = first + t * count + k; local cx, cy = c % m.grid, math.floor(c / m.grid)
            Sheets.at[turns == 0 and name or name .. "_" .. (k + 1) .. "_" .. (t + turn0)] = { id, cx * m.cell, cy * m.cell, m.cell, name == "wisp" and m.cell / 4 or m.cell, m.size }
        end end
        if turns > 0 then local old = Sheets.books[name]; Sheets.books[name] = { count, math.max(old and old[2] or 0, turn0 + turns) } end
    end
    for _, b in ipairs(m.more or {}) do Sheets.at[b[1]] = { id, b[2], b[3], b[4], b[5] or b[4], m.size } end -- small ones in a free corner
    table.insert(fresh, id); done += 1; Sheets.count = done; job = nil
end

function Sheets.warm() -- call while drawing and nothing is going on. VISE makes a sheet's video memory the first time the sheet is drawn: 72 ms in the first Levioso, 410 ms in the first Incendio (several at once). One unseen drawing each, one at a time, does it beforehand
    local id = fresh[1]; if not id or vise.time.clock() < warmAt then return end
    warmAt = vise.time.clock() + 0.25
    vise.ui.push_clip_rect(-9, -9, 1, 1)
    if vise.ui.canvas_draw(id, -9, -9, 1, 1, 1, 1, 1, 0.004) then table.remove(fresh, 1); Sheets.warmed += 1 end
    vise.ui.pop_clip_rect()
end

function Sheets.draw(name: string, x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number): boolean -- false: not here, use the file
    local c = Sheets.at[name]; if not c then return false end
    local ui = vise.ui; local sx, sy = w / c[4], h / c[5]
    ui.push_clip_rect(x, y, w, h)
    local ok = ui.canvas_draw(c[1], x - c[2] * sx, y - c[3] * sy, c[6] * sx, c[6] * sy, r, g, b, a)
    ui.pop_clip_rect()
    return ok
end

function Sheets.stop(why: string) -- back to the picture files
    for _, id in ipairs(Sheets.ids) do pcall(vise.ui.canvas_destroy, id) end
    Sheets.ids, Sheets.at, Sheets.books = {}, {}, {}; Sheets.state = "off"; Sheets.bad = why; job, out = nil, nil; fresh = {}
end

return Sheets
