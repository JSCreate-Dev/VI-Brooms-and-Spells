--!nocheck
-- The black smoke of the smoke flight, drawn over the game's picture. Our own pictures, computed here: nothing from any other game or mod.
-- VISE draws upright rectangles only, without depth: walls hide the smoke through the "seen" value that every piece carries.
local S = { state = "waiting", most = 230, thin = 0, light = 1, count = 0, mid = 0, front = {}, id = nil, tries = 0, askAt = 0 }
local SIZE, CELL, PER = 768, 192, 640 -- 16 pictures: 0-7 billows, 8-11 torn billows, 12-15 soft balls; PER: points per frame
local floor, min, max, sqrt, sin, cos, abs, exp = math.floor, math.min, math.max, math.sqrt, math.sin, math.cos, math.abs, math.exp
local clock = vise.time.clock

-- ---- pictures, a few points per frame: VISE stops a script that does too much at once ----
local lat = buffer.create(65536); local chance, filled = 90211, 0
local function fill() local s = chance; for i = filled, filled + 4095 do s = (s * 1103515245 % 2147483648 + 12345) % 2147483648; buffer.writeu8(lat, i, floor(s / 8388608) % 256) end; chance = s; filled += 4096 end
local function noise(x, y)
    local xi, yi = floor(x), floor(y); local fx, fy = x - xi, y - yi; fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    local a, b = (yi % 256) * 256, ((yi + 1) % 256) * 256; local c, d = xi % 256, (xi + 1) % 256; local r = buffer.readu8
    local t = r(lat, a + c) * (1 - fx) + r(lat, a + d) * fx; local u = r(lat, b + c) * (1 - fx) + r(lat, b + d) * fx
    return (t * (1 - fy) + u * fy) / 255
end
local function step(a, b, x) local t = min(max((x - a) / (b - a), 0), 1); return t * t * (3 - 2 * t) end
local function curls(x, y) return noise(x, y) * 0.56 + noise(x * 2.1 + 9, y * 2.1) * 0.28 + noise(x * 4.3, y * 4.3 + 5) * 0.16 end
-- First how much smoke there is at every point, then the light: it comes from above and is used up on its way down through the smoke.
-- A billow is a heap of balls: where the biggest one stands out, its round side tells how the light falls on it.
local HEAPS = {}
for c = 0, 11 do
    local heap = { { 0.02, 0.04, 0.56 } }; local n = c < 8 and 9 or 6; local turn = c * 1.9
    for i = 1, n do local a = turn + i / n * 6.283 + 0.5 * sin(c * 7.1 + i * 3.7); local far = 0.42 + 0.07 * sin(c * 2.3 + i * 5.1); heap[#heap + 1] = { far * cos(a), far * sin(a), 0.30 + 0.06 * sin(c * 4.7 + i * 2.9) } end
    if c < 8 then for i = 1, 5 do local a = turn * 2 + i * 1.33; local far = 0.20 + 0.10 * sin(c + i * 4.1); heap[#heap + 1] = { far * cos(a), far * sin(a), 0.22, 0.16 } end end -- the small ones in front
    HEAPS[c] = heap
end
local lit = 0 -- second result of thick(): how much light this point gets from above
local function thick(c, x, y)
    local ox, oy = c * 23.7, c * 11.3; local dx, dy = (x - 0.5) * 2, (y - 0.5) * 2; local r = sqrt(dx * dx + dy * dy); lit = 0.5
    if r > 1 then return 0 end
    if c >= 12 then local n = curls(ox + x * 3.2, oy + y * 3.2); lit = 0.42 + 0.35 * n - 0.22 * dy; return (1 - step(0.0, 0.98, r)) * (0.70 + 0.30 * n) end -- soft balls
    local wx, wy = noise(ox + x * 4.5, oy + y * 4.5 + 40) - 0.5, noise(ox + x * 4.5 + 60, oy + y * 4.5) - 0.5 -- bends the balls a little
    local n = curls(ox + x * 8 + wx * 1.5, oy + y * 8 + wy * 1.5); local qx, qy = dx + wx * 0.30, dy + wy * 0.30
    local edge, nx, ny, nz, sum = -1, 0, 0, 0, 1e-6
    for _, b in HEAPS[c] do
        local ex, ey, br = qx - b[1], qy - b[2], b[3]; local d2 = ex * ex + ey * ey; local e = br - d2 / br
        if e > edge then edge = e end
        if e > -0.12 then local z = sqrt(max(br * br - d2, 0)); local w = exp(13 * (z + (b[4] or 0))) - 0.9; nx += ex / br * w; ny += ey / br * w; nz += z / br * w; sum += w end -- they melt into each other
    end
    lit = max(0, 0.58 * -ny / sum + 0.20 * -nx / sum + 0.36 * nz / sum + 0.10) * (0.40 + 1.2 * n) + 0.17
    local a = step(-0.02, c < 8 and 0.34 or 0.42, edge + (n - 0.5) * 0.66) * (1 - step(0.74, 1.0, r))
    if c >= 8 then a *= step(0.30, 0.62, n + 0.10) * 0.9 end -- torn: with holes, for the outside
    return a
end
local out, row, deep = nil, 0, nil
function S.build(till) -- true when all pictures are there
    if filled < 65536 then fill(); return false end
    out = out or buffer.create(SIZE * SIZE * 4); deep = deep or table.create(SIZE, 0); local most = row + PER
    while row < SIZE * SIZE and row < most do
        for i = row, row + 63 do
            local px, py = i % SIZE, floor(i / SIZE); local ix, iy = px % CELL, py % CELL; local c = floor(py / CELL) * 4 + floor(px / CELL)
            local a = thick(c, (ix + 0.5) / CELL, (iy + 0.5) / CELL)
            local d = iy == 0 and 0 or deep[px + 1]; d = d * (1 - 2.2 / CELL) + a * (3.4 / CELL); deep[px + 1] = d
            local g = floor(min(max((0.45 + 0.55 * exp(-1.6 * d)) * lit * 1.15, 0.05), 1) * 255 + 0.5)
            buffer.writeu32(out, i * 4, g + g * 256 + g * 65536 + floor(min(max(a, 0), 1) * 255 + 0.5) * 16777216)
        end
        row += 64; if clock() > till then break end
    end
    return row >= SIZE * SIZE
end
function S.pixels() return out end
function S.load(log, may) -- may: the wand and its water have had time to take their places
    if S.state == "waiting" then if S.build(clock() + 0.0008) then S.state = "built"; log("pictures computed") end
    elseif S.state == "built" and may and clock() >= S.askAt then
        S.askAt = clock() + 0.5; S.tries += 1
        local id = vise.ui.canvas_create(SIZE, SIZE); local spare = id and vise.ui.canvas_create(16, 16); if spare then vise.ui.canvas_destroy(spare) end -- one place stays free for others
        if id and spare and vise.ui.canvas_update(id, out) then S.id = id; S.state = "ready"; out = nil; log("pictures ready at try " .. S.tries)
        else
            if id then vise.ui.canvas_destroy(id) end
            if S.tries >= 12 then S.state = "off"; out = nil; log("no free place for the pictures, only GTA's smoke will show") end
        end
    end
end

-- ---- pieces: born in the world, they stay behind and turn round the line he flew ----
local ALL = {}
function S.add(kind, x, y, z, vx, vy, vz, w0, w1, life, a, node, tie, grow) -- node: where on the trail (for walls); tie: share of his movement it keeps; grow: seconds until it is all there
    if #ALL >= S.most then return false end
    local c = kind == "billow" and math.random(0, 7) or kind == "torn" and math.random(8, 11) or kind == "front" and math.random() < 0.55 and math.random(0, 7) or math.random(12, 15)
    ALL[#ALL + 1] = { kind = kind, c = c, x = x, y = y, z = z, vx = vx, vy = vy, vz = vz, w0 = w0, w1 = w1, at = clock(), life = life, a = a, node = node, tie = tie or 0, grow = grow or 0.15, sh = 0.85 + 0.3 * math.random(), px = math.random() * 6.3 }
    return true
end
function S.clear() table.clear(ALL); S.front = {} end
local last, slow, lightAt = nil, 0, -99
function S.tick(cam, hours, seen, me, move) -- cam: see(x,y,z) -> sx, sy, far and scale; me: his place on screen; move: how far he came since the last frame
    local T = clock(); local gap = T - (last or T); last = T; S.count = #ALL
    if gap > 0.045 and gap < 0.5 then slow = min(slow + 1, 12) elseif slow > 0 then slow -= 0.25 end; S.thin = slow >= 8 and 2 or slow >= 4 and 1 or 0
    if T - lightAt > 2 then lightAt = T; local h = hours(); if h then S.light = 0.30 + 0.70 * step(5, 7.5, h) * (1 - step(18.5, 21, h)) end end -- the overlay is not lit by the game
    local L = S.light; local cold = 1 - L -- more blue at night
    local list = {}; local see, scale = cam.see, cam.scale
    for i = #ALL, 1, -1 do local q = ALL[i]; local t = T - q.at
        if t >= q.life then ALL[i] = ALL[#ALL]; ALL[#ALL] = nil
        else
            if not q.old then q.old = true -- born where he is now: this frame's movement is already in it
            elseif q.tie > 0 then q.x += move[1] * q.tie; q.y += move[2] * q.tie; q.z += move[3] * q.tie end
            local k = t / q.life; local e = (1 - exp(-1.6 * t)) / 1.6
            local x, y, z = q.x + q.vx * e, q.y + q.vy * e, q.z + q.vz * e + 0.10 * t * t
            local sx, sy, far = see(x, y, z)
            if sx and far > 0.7 and sx > -0.5 and sx < 1.5 and sy > -0.7 and sy < 1.7 then
                local w = (q.w0 + (q.w1 - q.w0) * (1 - (1 - k) * (1 - k))) * scale / far; local h = w
                if q.kind ~= "ball" then w *= 1 + 0.10 * sin(q.px + t * 2.3); h *= 1 + 0.10 * cos(q.px + t * 1.9) end
                local a = q.a * step(0, q.grow, t) * (1 - step(0.25, 1, k)) * min(max((far - 1.1) / 3.2, 0), 1) * seen(q.node)
                if me then a *= me(sx, sy, far, q.kind == "front") end
                if a > 0.012 and w > 0.003 then
                    local s = (0.185 * L + 0.065) * q.sh * (1 + 0.35 * min(max(z - S.mid, -1), 1)) -- charcoal; the top of the cloud gets more light than its belly
                    list[#list + 1] = { far, sx, sy, w, h, s * (0.96 - 0.22 * cold), s * (1.0 - 0.06 * cold), s * (1.10 + 0.45 * cold), min(a, 0.97), q.c }
                end
            end
        end
    end
    table.sort(list, function(a, b) return a[1] > b[1] end); S.front = list
end

-- ---- tails: chains that swing behind him, drawn as rows of soft smoke that overlap, thick where they leave him and thin at the end ----
local ROPE = {}
function S.tails(n, points, long) ROPE = {}; for i = 1, n do ROPE[i] = { n = points, seg = long * (0.7 + 0.6 * ((i * 0.618) % 1)) / points, p = nil, ph = i * 2.4, ang = i / n * 6.283, c = 12 + i % 4 } end end
function S.whip(o, dir, side, up, speed, dt, cam, alpha, seen, me) -- o: where they leave him; dir: against his flight. After S.tick.
    if alpha < 0.02 then for _, r in ipairs(ROPE) do r.p = nil end return end
    local T = clock(); local L = S.light; local list = S.front; local dark = (0.17 * L + 0.065); local cold = 1 - L
    for _, r in ipairs(ROPE) do
        local ca, sa = cos(r.ang + T * 0.7), sin(r.ang + T * 0.7); local w0 = 0.14
        local bx, by, bz = o[1] + side[1] * ca * w0 + up[1] * sa * w0, o[2] + side[2] * ca * w0 + up[2] * sa * w0, o[3] + side[3] * ca * w0 + up[3] * sa * w0
        if not r.p or (r.p[1][1] - bx) ^ 2 + (r.p[1][2] - by) ^ 2 + (r.p[1][3] - bz) ^ 2 > 64 then r.p = {}; for i = 1, r.n do r.p[i] = { bx + dir[1] * r.seg * i, by + dir[2] * r.seg * i, bz + dir[3] * r.seg * i } end end
        local px, py, pz = bx, by, bz; local blow = min(speed / 14, 1)
        for i, p in ipairs(r.p) do
            local k = i / r.n; local wave = sin(T * (3 + 5 * blow) - i * 0.62 + r.ph) * (0.12 + 0.70 * blow) * k; local lift = cos(T * (2.5 + 4 * blow) - i * 0.5 + r.ph * 1.7) * (0.10 + 0.55 * blow) * k
            local gx = dir[1] * blow + side[1] * (wave + ca * 0.30 * k) + up[1] * (lift + sa * 0.30 * k); local gy = dir[2] * blow + side[2] * (wave + ca * 0.30 * k) + up[2] * (lift + sa * 0.30 * k)
            local gz = dir[3] * blow + side[3] * (wave + ca * 0.30 * k) + up[3] * (lift + sa * 0.30 * k) - (1 - blow) * 0.9
            local follow = 1 - exp(-dt * (18 - 9 * k)) -- the end lags behind
            local tx, ty, tz = px + gx * r.seg, py + gy * r.seg, pz + gz * r.seg
            local x, y, z = p[1] + (tx - p[1]) * follow, p[2] + (ty - p[2]) * follow, p[3] + (tz - p[3]) * follow
            local dx, dy, dz = x - px, y - py, z - pz; local d = sqrt(dx * dx + dy * dy + dz * dz); local q = d > 1e-4 and r.seg / d or 0
            x, y, z = px + dx * q, py + dy * q, pz + dz * q; p[1], p[2], p[3] = x, y, z
            for half = 1, 2 do local f = half / 2; local kk = (i - 1 + f) / r.n
                local sx, sy, far = cam.see(px + (x - px) * f, py + (y - py) * f, pz + (z - pz) * f)
                if sx and far > 1 then
                    local w = (0.62 * (1 - kk) ^ 0.8 + 0.12) * cam.scale / far; local a = alpha * (1 - kk) ^ 0.7 * seen; if me then a *= me(sx, sy, far, true) end
                    if a > 0.012 then list[#list + 1] = { far, sx, sy, w, w, dark * (0.96 - 0.22 * cold), dark, dark * (1.10 + 0.45 * cold), a, r.c } end
                end
            end
            px, py, pz = x, y, z
        end
    end
    table.sort(list, function(a, b) return a[1] > b[1] end)
end

local warm = false
function S.hud(W, H) -- while VISE draws: no game calls
    local ui, id = vise.ui, S.id
    if id and not warm then warm = true; ui.push_clip_rect(-9, -9, 1, 1); ui.canvas_draw(id, -9, -9, 1, 1, 1, 1, 1, 0.004); ui.pop_clip_rect() end
    local drawn = 0
    if id then for _, t in ipairs(S.front) do
        local w, h = t[4] * H, t[5] * H; local x, y = t[2] * W - w / 2, t[3] * H - h / 2; local c = t[10]; local ex, ey = w * 0.008, h * 0.008
        ui.push_clip_rect(x + ex, y + ey, w - 2 * ex, h - 2 * ey); if ui.canvas_draw(id, x - (c % 4) * w, y - floor(c / 4) * h, w * 4, h * 4, t[6], t[7], t[8], t[9]) then drawn += 1 end; ui.pop_clip_rect()
    end end
    S.drawn = drawn -- how many VISE took, for the log
end
function S.stop() S.clear(); if S.id then pcall(vise.ui.canvas_destroy, S.id); S.id = nil end; S.state = "off" end
return S
