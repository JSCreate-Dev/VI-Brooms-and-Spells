--!strict
-- Spray and foam for the broom low over water: the broom says where, this draws. The pictures are computed here, so they are our own.
-- VISE draws upright rectangles only. "sheet" stands on the water, "foam" is squeezed so that it seems to lie on it, "mist" is soft, "drops" are short streaks.
type Piece = { look: string, cell: number, p: { number }, v: { number }, at: number, life: number, w0: number, w1: number, tall: number, a: number, near: number }
local Water = { on = true, last = nil :: number?, state = "waiting", most = 140, front = {} :: { { any } }, id = nil :: number?, told = false, taken = 0, thin = 0, light = 1, bad = nil :: string? }
local SIZE, CELL = 512, 128 -- 16 pictures: 8 sheets, 4 foams, 4 mists
local ALL: { Piece } = {}
local out: buffer? = nil
local row = 0
local askAt, tries, lightAt, slow, warm = 0, 0, -99, 0, false
local floor, min, max, sqrt, exp, sin = math.floor, math.min, math.max, math.sqrt, math.exp, math.sin
local LAY = { drag = { sheet = 0.7, foam = 0, mist = 0.8, drops = 0.3 }, fall = { sheet = 9.8, foam = 0, mist = 0.5, drops = 9.8 } }

-- pictures ------------------------------------------------------------------------------------------------------
local lat = buffer.create(256 * 256) -- a table of chance numbers
local chance, filled = 12345, 0 -- filled bit by bit after the start: all at once is more than half of the work VISE allows a script while it loads
local function fill() local s = chance; for i = filled, filled + 4095 do s = (s * 1103515245 % 2147483648 + 12345) % 2147483648; buffer.writeu8(lat, i, floor(s / 8388608) % 256) end; chance = s; filled += 4096 end
local function noise(x: number, y: number): number -- 0 to 1, smooth
    local xi, yi = floor(x), floor(y); local fx, fy = x - xi, y - yi; fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    local a, b = (yi % 256) * 256, ((yi + 1) % 256) * 256; local c, d = xi % 256, (xi + 1) % 256; local r = buffer.readu8
    local t = r(lat, a + c) * (1 - fx) + r(lat, a + d) * fx; local u = r(lat, b + c) * (1 - fx) + r(lat, b + d) * fx
    return (t * (1 - fy) + u * fy) / 255
end
local function step(a: number, b: number, x: number): number local t = min(max((x - a) / (b - a), 0), 1); return t * t * (3 - 2 * t) end
local function picture(c: number, x: number, y: number): (number, number) -- how much covers, how bright; x and y from 0 to 1, y downwards
    local ox, oy = (c % 8) * 37.7, c * 19.3; local side = step(0, 0.22, x) * step(0, 0.22, 1 - x)
    if c < 8 then -- water thrown up: dense at the foot, torn into fingers and drops at the top
        local up = 1 - y; local lean = x + up * (noise(ox + x * 3, oy) - 0.5) * 0.3
        local crest = (0.42 + 0.50 * noise(ox + lean * 5, oy + 3) * (0.6 + 0.4 * noise(ox + lean * 15, oy + 7))) * (0.45 + 0.55 * side)
        local body = (1 - step(crest * 0.35, crest, up)) * step(0.02, 0.42, up + (noise(ox + x * 6, oy + 50) - 0.5) * 0.2) -- soft at the foot too: a hard edge there looks like a rung of a ladder
        local torn = noise(ox + lean * 9, oy + up * 6) * 0.6 + noise(ox + lean * 24, oy + up * 15) * 0.4
        local dots = step(0.80, 0.90, noise(ox + x * 38, oy + y * 38)) * (1 - step(crest, crest + 0.28, up)) * 0.6 * step(0.2, 0.4, up)
        local a = max(body * step(0.10 + up * 0.35, 0.55 + up * 0.35, torn), dots) * side * step(0, 0.08, y)
        return a, 0.82 + 0.18 * torn + 0.05 * up
    elseif c < 12 then -- foam: a lace with holes in it
        local dx, dy = (x - 0.5) * 2, (y - 0.5) * 2; local rim = 1 - step(0.45, 1, sqrt(dx * dx + dy * dy) + (noise(ox + x * 6, oy + y * 6) - 0.5) * 0.35)
        local wx, wy = noise(ox + x * 5, oy + y * 5 + 40), noise(ox + x * 5 + 60, oy + y * 5)
        local l1 = 1 - math.abs(noise(ox + x * 9 + wx * 2, oy + y * 9 + wy * 2) * 2 - 1); local l2 = 1 - math.abs(noise(ox + x * 21 + wy * 2, oy + y * 21) * 2 - 1)
        return rim * min(1, 0.18 + step(0.62, 0.95, l1) * 0.75 + step(0.70, 0.96, l2) * 0.45), 0.86 + 0.14 * l1
    end
    local dx, dy = (x - 0.5) * 2, (y - 0.5) * 2; local rim = 1 - step(0.05, 0.98, sqrt(dx * dx + dy * dy))
    return rim * (0.45 + 0.55 * (noise(ox + x * 4, oy + y * 4) * 0.6 + noise(ox + x * 10, oy + y * 10) * 0.4)), 0.95
end
function Water.build(till: number) -- a few points of the pictures; true when all are there
    if filled < 65536 then fill(); return false end
    local o = out or buffer.create(SIZE * SIZE * 4); out = o; local clock = vise.time.clock; local most = row + 1024 -- points a frame, however fast the PC is
    while row < SIZE * SIZE and row < most do
        for i = row, min(row + 63, SIZE * SIZE - 1) do
            local px, py = i % SIZE, floor(i / SIZE); local c = floor(py / CELL) * 4 + floor(px / CELL)
            local a, l = picture(c, (px % CELL + 0.5) / CELL, (py % CELL + 0.5) / CELL); local g = floor(min(l, 1) * 255 + 0.5)
            buffer.writeu32(o, i * 4, floor(g * 0.96) + g * 256 + min(255, floor(g * 1.02)) * 65536 + floor(min(max(a, 0), 1) * 255 + 0.5) * 16777216)
        end
        row += 64; if clock() > till then break end
    end
    return row >= SIZE * SIZE
end
function Water.pixels(): buffer? return out end

function Water.load(log: (string) -> (), last: boolean) -- called every tick; last: the spells' pictures have their places, so they come first
    if Water.state == "waiting" then if last and Water.build(vise.time.clock() + 0.0008) then Water.state = "built" end
    elseif Water.state == "built" and last and vise.time.clock() >= askAt then
        askAt = vise.time.clock() + 0.5; tries += 1; local got: { number } = {}
        for _ = 1, 3 do local id = vise.ui.canvas_create(#got == 0 and SIZE or 16, #got == 0 and SIZE or 16); if id then table.insert(got, id) end end -- ours and two that must stay free for other mods
        for i = 2, #got do vise.ui.canvas_destroy(got[i]) end
        if #got == 3 and vise.ui.canvas_update(got[1], out :: buffer) then Water.id = got[1]; Water.state = "ready"; out = nil; log("water: pictures ready")
        else
            if got[1] then vise.ui.canvas_destroy(got[1]) end
            if tries >= 12 then Water.state = "off"; out = nil; log("water: no free place for the pictures, no spray") end
        end
    end
end

-- pieces --------------------------------------------------------------------------------------------------------
local turn = 0
function Water.add(look: any, ...: any): boolean -- look, x, y, z, vx, vy, vz, wide at birth, wide at the end, tall (share of the width), life, a
    if Water.state ~= "ready" or not Water.on or not (LAY.fall :: any)[look] or select("#", ...) < 11 then return false end
    local n = { ... }; for i = 1, 11 do if type(n[i]) ~= "number" or n[i] ~= n[i] or math.abs(n[i]) > 1e5 then return false end end
    if #ALL >= Water.most then return false end
    turn += 1; if Water.thin > 0 and look ~= "sheet" and turn % (Water.thin + 1) ~= 0 then return false end
    local cell = look == "sheet" and turn * 5 % 8 or look == "foam" and 8 + turn % 4 or 12 + turn % 4
    for _ = 1, look == "drops" and 4 or 1 do
        if #ALL >= Water.most then break end
        local v = { n[4], n[5], n[6] }; if look == "drops" then local q = 0.35 * sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]) + 0.4; for i = 1, 3 do v[i] += (math.random() * 2 - 1) * q end; v[3] = math.abs(v[3]) end
        table.insert(ALL, { look = look, cell = cell, p = { n[1], n[2], n[3] }, v = v, at = vise.time.clock(), life = min(max(n[10], 0.1), 3), w0 = min(max(n[7], 0.05), 6), w1 = min(max(n[8], 0.05), 6), tall = min(max(n[9], 0.05), 2), a = min(max(n[11], 0), 1), near = 0 })
    end
    Water.taken += 1; return true
end
function Water.count(): number return #ALL end
function Water.clear() table.clear(ALL); Water.front = {} end

function Water.tick(view: any, scale: number, cam: { number }, see: any, past: any, hours: () -> number?) -- the list for the drawing; scale: height of one metre at one metre, in screens
    local T = vise.time.clock(); local gap = T - (Water.last or T); Water.last = T
    if #ALL == 0 then if #Water.front > 0 then Water.front = {} end; slow = 0; return end
    if gap > 0.045 and gap < 0.5 then slow = min(slow + 1, 12) elseif slow > 0 then slow -= 0.25 end; Water.thin = slow >= 8 and 2 or slow >= 4 and 1 or 0
    if T - lightAt > 2 then lightAt = T; local h = hours(); if h then local day = step(5, 7.5, h) * (1 - step(18.5, 21, h)); Water.light = 0.22 + 0.78 * day end end -- the overlay is not lit by the game: white would glow at night
    local L = Water.light; local list: { any } = {}
    for i = #ALL, 1, -1 do local q = ALL[i]; local t = T - q.at
        if t >= q.life then ALL[i] = ALL[#ALL]; ALL[#ALL] = nil
        elseif view then
            local g = (LAY.drag :: any)[q.look]; local e = g > 0 and (1 - exp(-g * t)) / g or t; local k = t / q.life; local z = q.p[3] + q.v[3] * e - (LAY.fall :: any)[q.look] * 0.5 * t * t
            local x, y = q.p[1] + q.v[1] * e, q.p[2] + q.v[2] * e; if q.look ~= "drops" then z = max(z, q.p[3]) end
            local sx, sy, far = see(x, y, z)
            if not sx then ALL[i] = ALL[#ALL]; ALL[#ALL] = nil -- behind the camera: he flies on, so its place is free for a new one
            elseif far > 0.6 and sx > -0.6 and sx < 1.6 and sy > -0.8 and sy < 1.8 and z >= q.p[3] - 0.05 then
                local a = q.a * min(max((far - 0.6) / 1.2, 0), 1) * past(sx, sy, far)
                if q.look == "drops" then
                    local s = 0.022; local x2, y2 = see(x - q.v[1] * s, y - q.v[2] * s, z - (q.v[3] - 9.8 * t) * s)
                    if x2 then table.insert(list, { far, 0, sx, sy, x2, y2, 0.92 * L, 0.96 * L, L, a * (1 - k * k), min(max(0.018 * scale / far, 0.0010), 0.0032) }) end
                else
                    local w = (q.w0 + (q.w1 - q.w0) * (1 - (1 - k) * (1 - k))) * scale / far; local h
                    if q.look == "sheet" then h = w * q.tall * (k < 0.25 and 0.55 + 1.8 * k or 1 - 0.55 * (k - 0.25) / 0.75); sy -= h * 0.45; a *= min(1, 0.5 + k * 6) * min(1, (1 - k) * 2.2)
                    elseif q.look == "foam" then h = w * min(max((cam[3] - z) / far, 0.05), 1); a *= min(1, 0.4 + k * 6) * (1 - k)
                    else h = w * q.tall; sy -= h * 0.4; a *= min(1, 0.3 + k * 5) * (1 - k) end
                    if a > 0.015 and w > 0.002 then table.insert(list, { far, 1, sx, sy, w, h, 0.95 * L, 0.98 * L, L, min(a, 1), q.cell }) end
                end
            end
        end
    end
    table.sort(list, function(a, b) return a[1] > b[1] end) -- the farthest first
    Water.front = list
end

function Water.hud(W: number, H: number) -- while VISE draws; no game calls
    local ui, id = vise.ui, Water.id; if not id then return end
    if not warm then warm = true; ui.push_clip_rect(-9, -9, 1, 1); ui.canvas_draw(id, -9, -9, 1, 1, 1, 1, 1, 0.004); ui.pop_clip_rect() end -- its video memory is made at the first drawing
    for _, t in ipairs(Water.front) do
        if t[2] == 0 then ui.draw_line(t[3] * W, t[4] * H, t[5] * W, t[6] * H, t[7], t[8], t[9], t[10], max(1, t[11] * H))
        else
            local w, h = t[5] * H, t[6] * H; local x, y = t[3] * W - w / 2, t[4] * H - h / 2; local c = t[11]
            local ex, ey = w * 0.008, h * 0.008 -- not the outermost points: the neighbour picture would show
            ui.push_clip_rect(x + ex, y + ey, w - 2 * ex, h - 2 * ey); ui.canvas_draw(id, x - (c % 4) * w, y - floor(c / 4) * h, w * 4, h * 4, t[7], t[8], t[9], t[10]); ui.pop_clip_rect()
        end
    end
end

function Water.stop() Water.clear(); if Water.id then pcall(vise.ui.canvas_destroy, Water.id); Water.id = nil end; Water.state = "off" end
return Water
