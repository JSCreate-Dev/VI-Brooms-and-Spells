-- Smoke Flight v0.4.2 for GTA VI (VISE Luau): black smoke behind you while you fly, without a visible broom.
-- A layer on top of Broom Flight 0.16.0 or newer, which hides the broom and holds the flying pose when asked.
-- Our own drawing; no files from other mods.
-- Page Down: smoke on or off. It starts switched off.
local KEY = "PAGEDOWN"
local Draw = require("smoke_draw")
-- The flying poses: loose clip files, made from your own Hogwarts Legacy. head, feet: where they are from his middle, metres ahead and up.
local POSES = {
    rolll = { "smokeflight@rolll", "rolll", 1000, head = { 0, 0.3 }, feet = { -0.6, -0.3 } }, rollr = { "smokeflight@rollr", "rollr", 1000, head = { 0, 0.3 }, feet = { -0.6, -0.3 } },
    slow = { "smokeflight@float", "float", 7833, head = { 0.11, 0.75 }, feet = { -0.13, -0.87 } },
    fast = { "smokeflight@glide", "glide", 5700, head = { 0.45, 0.45 }, feet = { -0.66, -0.25 } },
}
local function log(s) vise.log("smoke: " .. s) end
local J = vise.joaat
local now = vise.time.clock
local min, max, sqrt, sin, cos = math.min, math.max, math.sqrt, math.sin, math.cos
local failed = {}
local function call(name, sig, ...)
    local r = table.pack(pcall(vise.native.call, name, sig, ...))
    if not r[1] then if not failed[name] then failed[name] = true; log(name .. " failed: " .. tostring(r[2])) end return nil end
    return table.unpack(r, 2, r.n)
end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function len(a) return sqrt(dot(a, a)) end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function unit(a, d) local l = len(a); if l < 1e-5 then return d end return { a[1] / l, a[2] / l, a[3] / l } end
local function step(a, b, x) local t = min(max((x - a) / (b - a), 0), 1); return t * t * (3 - 2 * t) end
local function rnd(a, b) return a + (b - a) * math.random() end

-- ---- camera: read once a frame, then every puff is plain arithmetic ----
local bx, by = buffer.create(8), buffer.create(8)
local function screen(p)
    if call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", p[1], p[2], p[3], bx, by) ~= true then return nil end
    local x, y = buffer.readf32(bx, 0), buffer.readf32(by, 0)
    if x ~= x or y ~= y or math.abs(x) > 4 or math.abs(y) > 4 then return nil end
    return x, y
end
local function camera()
    local rx, _, rz = call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2); local x, y, z = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    if type(rx) ~= "number" or type(x) ~= "number" or type(rz) ~= "number" then return nil end
    local f = { -sin(rz) * cos(rx), cos(rz) * cos(rx), sin(rx) }; local r = unit({ f[2], -f[1], 0 }, { 1, 0, 0 }); local u = cross(r, f)
    local c = { x + f[1] * 5, y + f[2] * 5, z + f[3] * 5 }
    local cx, cy = screen(c); local ax, ay = screen({ c[1] + r[1], c[2] + r[2], c[3] + r[3] }); local ex, ey = screen({ c[1] + u[1], c[2] + u[2], c[3] + u[3] })
    if not cx or not ax or not ex then return nil end
    local a1, a2, b1, b2 = (ax - cx) * 5, (ay - cy) * 5, (ex - cx) * 5, (ey - cy) * 5
    local scale = math.abs(b2); if scale < 0.05 then return nil end
    return { p = { x, y, z }, f = f, scale = scale, see = function(px, py, pz)
        px -= x; py -= y; pz -= z; local far = px * f[1] + py * f[2] + pz * f[3]; if far < 0.2 then return nil end
        local a, b = (px * r[1] + py * r[2] + pz * r[3]) / far, (px * u[1] + py * u[2] + pz * u[3]) / far
        return cx + a * a1 + b * b1, cy + a * a2 + b * b2, far
    end }
end

-- ---- walls: the trail has marks every few metres; is there something between the camera and each of them? ----
local bHit, b1, b2, b3 = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)
local function blocked(a, b, ped)
    local id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", a[1], a[2], a[3], b[1], b[2], b[3], 1 + 2, ped, 4)
    if not id then return false end
    buffer.fill(bHit, 0, 0); call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,i32->i32", id, bHit, b1, b2, b3, 0)
    return buffer.readu8(bHit, 0) ~= 0
end
local marks, turn = {}, 0
local function seen(n) return n and n.v or 1 end
local function marksTick(ped, cam, t, dt)
    for i = #marks, 1, -1 do if t - marks[i].at > 3 then table.remove(marks, i) end end
    for i = 1, min(5, #marks) do
        turn = turn % #marks + 1; local n = i == 1 and marks[#marks] or marks[turn] -- the newest every time: he is next to it
        local d = { n.p[1] - cam.p[1], n.p[2] - cam.p[2], n.p[3] - cam.p[3] }; local l = len(d)
        if l < 1.5 then n.w = 1 else local k = (l - 0.8) / l; n.w = blocked(cam.p, { cam.p[1] + d[1] * k, cam.p[2] + d[2] * k, cam.p[3] + d[3] * k }, ped) and 0 or 1 end
    end
    for _, n in ipairs(marks) do n.v += (n.w - n.v) * (1 - math.exp(-dt * 14)) end
end

-- ---- his body: the broom's script is asked four times a second; if we stop asking, it goes back to normal riding by itself ----
local Body = { at = 0, pose = POSES.slow }
local function ask(name, ...) if not vise.exports.has(name) then return nil end local ok, r = pcall(vise.exports.call, name, ...); if ok then return r end return nil end
local function bodyOff() if Body.on then Body.on = false; ask("broom.pose"); ask("broom.cloak", false) end end
local function bodyTick(t, speed)
    local want = Body.pose ~= POSES.slow and (speed > 8 and POSES.fast or POSES.slow) or (speed > 12 and POSES.fast or POSES.slow)
    if Body.roll then want = Body.roll < 0 and POSES.rolll or POSES.rollr end
    if want == Body.pose and t < Body.at then return end
    Body.pose = want; Body.at = t + 0.25
    if not vise.exports.has("broom.pose") then
        if not Body.told then Body.told = true; log("this broom script has no flying pose, it needs Broom Flight 0.16.0") end
        return
    end
    Body.on = true; ask("broom.cloak", true)
    local plays = ask("broom.pose", want[1], want[2], want[3])
    if plays and not Body.seen then Body.seen = true; log("flying pose plays: " .. want[2]) end
end

-- ---- the smoke itself ----
local on, note, noteTill = false, nil, 0
local me = { v = { 0, 0, 0 }, twist = 0, left = 0, ground = 0, sinceMark = 9 }
local function reset() me.p = nil; me.v = { 0, 0, 0 }; me.left = 0; me.riding = nil; Draw.clear(); marks = {} end
local function burst(p, n, power) -- a ring that flies out and up, not a ball
    local mark = { p = { p[1], p[2], p[3] }, at = now(), v = 1, w = 1 }; marks[#marks + 1] = mark
    for i = 1, n do
        local a = i / n * 6.283 + rnd(-0.3, 0.3); local s = power * rnd(0.5, 1.2); local z = rnd(-0.7, 0.6)
        Draw.add(i % 3 == 0 and "torn" or "billow", p[1] + cos(a) * 0.3, p[2] + sin(a) * 0.3, p[3] + z, cos(a) * s, sin(a) * s, rnd(0.1, 1.0) * power * 0.7, 0.8, rnd(1.8, 2.8), rnd(0.8, 1.4), 0.85, mark, 0, 0.08)
    end
end
local function smokeTick(p, dir, side, up, speed, dt, t)
    local gone = me.gone or 0; local plume = max(step(10, 22, speed), gone) -- 0: a bank of smoke from the waist down, 1: a column of smoke behind him
    local thin = 1 + 0.5 * Draw.thin
    if me.sinceMark > 3 or #marks == 0 then marks[#marks + 1] = { p = { p[1], p[2], p[3] }, at = t, v = marks[#marks] and marks[#marks].v or 1, w = marks[#marks] and marks[#marks].w or 1 }; me.sinceMark = 0 end
    local mark = marks[#marks]; local feet = Body.pose.feet; local gx, gy = -dir[1], -dir[2]; if speed < 0.6 then gx, gy = 0, 0 end
    -- the core: thick smoke that stays with him and hides his legs, so everything else has something to grow out of
    me.core = (me.core or 0) + dt * 26 / thin
    while me.core >= 1 do me.core -= 1
        local k = rnd(0.15, 1.15); local a = rnd(0, 6.283); local r = rnd(0, 0.26)
        local x, y, z = p[1] + gx * feet[1] * k, p[2] + gy * feet[1] * k, p[3] + feet[2] * k
        Draw.add("front", x + cos(a) * r, y + sin(a) * r, z + rnd(-0.12, 0.12), dir[1] * 0.8 + cos(a) * 0.3, dir[2] * 0.8 + sin(a) * 0.3, dir[3] * 0.8 - 0.25 * (1 - plume), 0.55, rnd(1.1, 1.5), rnd(0.55, 0.8), 0.92, mark, 0.97, 0.14)
    end
    if gone > 0.1 then -- in a roll the smoke takes all of him
        me.whole = (me.whole or 0) + dt * 60 * gone / thin
        while me.whole >= 1 do me.whole -= 1
            Draw.add("front", p[1] + rnd(-0.3, 0.3), p[2] + rnd(-0.3, 0.3), p[3] + rnd(-0.7, 0.85), dir[1] * 1.2 + rnd(-0.6, 0.6), dir[2] * 1.2 + rnd(-0.6, 0.6), dir[3] * 1.2 + rnd(-0.5, 0.5), 1.0, 1.7, rnd(0.30, 0.45), 0.95, mark, 1, 0.05)
        end
    end
    -- the bank: rolls out from under him, keeps some of his movement
    if plume < 0.95 then
        me.ground += dt * 34 * (1 - plume) / thin
        while me.ground >= 1 do me.ground -= 1
            local a, r = rnd(0, 6.283), rnd(0.05, 0.45); local out = rnd(0.35, 1.1)
            Draw.add(math.random() < 0.25 and "torn" or "billow", p[1] + cos(a) * r + dir[1] * 0.2, p[2] + sin(a) * r + dir[2] * 0.2, p[3] - rnd(0.35, 1.05), cos(a) * out, sin(a) * out, rnd(-0.6, 0.1), 0.75, rnd(1.7, 2.7), rnd(1.0, 1.7), 0.80, mark, rnd(0.45, 0.92), 0.22)
        end
    end
    -- the column: a full middle and two strands turning round it, one step of it per so many metres
    if plume > 0.05 then
        local moved = speed * dt; local gap = max(0.60, speed * 0.027) * thin * (1 - 0.5 * gone); me.left += moved; local soon = min(0.10, 1.2 / speed)
        while me.left >= gap do me.left -= gap; me.twist += 0.62 * (Body.roll or 1); me.n = (me.n or 0) + 1
            local back = me.left + 0.5
            for s = 0, 1 do
                local a = me.twist + s * 3.1416 + 0.35 * sin(me.twist * 0.37); local ca, sa = cos(a), sin(a); local r = 0.34 + 0.75 * gone; local out = rnd(0.9, 1.6) * (1 - 0.6 * gone)
                local ox, oy, oz = side[1] * ca + up[1] * sa, side[2] * ca + up[2] * sa, side[3] * ca + up[3] * sa
                Draw.add("billow", p[1] + dir[1] * back + ox * r, p[2] + dir[2] * back + oy * r, p[3] + dir[3] * back + oz * r, ox * out - dir[1] * speed * 0.10, oy * out - dir[2] * speed * 0.10, oz * out - dir[3] * speed * 0.10,
                    1.7, rnd(2.7, 3.8), rnd(0.95, 1.4), 0.86 * plume, mark, 0, soon)
            end
            Draw.add("ball", p[1] + dir[1] * back, p[2] + dir[2] * back, p[3] + dir[3] * back, 0, 0, 0, 2.1, 3.0, 0.95, 0.88 * plume, mark, 0, soon) -- fills the middle
            if me.n % 3 == 0 then local a = me.twist * 1.7; local ox, oy, oz = side[1] * cos(a) + up[1] * sin(a), side[2] * cos(a) + up[2] * sin(a), side[3] * cos(a) + up[3] * sin(a)
                Draw.add("torn", p[1] + dir[1] * (back + 0.4) + ox * 0.3, p[2] + dir[2] * (back + 0.4) + oy * 0.3, p[3] + dir[3] * (back + 0.4) + oz * 0.3, ox * 2.2, oy * 2.2, oz * 2.2, 1.2, rnd(3.2, 4.8), rnd(1.1, 1.6), 0.60 * plume, mark, 0, soon * 2) end
        end
        -- the head: closes over him at speed and moves along
        me.head = (me.head or 0) + dt * (44 * plume + 40 * gone) / thin
        while me.head >= 1 do me.head -= 1
            local k = rnd(-0.2 - 0.9 * gone, 3.2)
            Draw.add("front", p[1] + dir[1] * k + rnd(-0.2, 0.2), p[2] + dir[2] * k + rnd(-0.2, 0.2), p[3] + dir[3] * k + rnd(-0.28, 0.2), dir[1] * 1.6, dir[2] * 1.6, dir[3] * 1.6, 0.9, 1.6, 0.45, 0.90 * plume, mark, 0.97, 0.10)
        end
    end
end

local last, loadedAt, hud, bad = nil, now(), false, nil
local function tick()
    local t = now(); local dt = math.clamp(last and t - last or 1 / 30, 1 / 240, 0.1); last = t
    Draw.load(log, hud and t - loadedAt > 45)
    if vise.input.just_pressed(KEY) then
        on = not on; note = "Smoke: " .. (on and "on" or "off"); noteTill = t + 4; log(note)
        if on and Draw.state ~= "ready" then note = note .. (Draw.state == "off" and " (no free picture place)" or " (ready in a moment)") end
        if not on then reset(); bodyOff() end
    end
    if note and t > noteTill then note = nil end
    if not on then return end
    local ped = call("PLAYER::PLAYER_PED_ID", "->h"); if not ped then return end
    if call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) or call("PED::IS_PED_IN_ANY_VEHICLE", "h,i32,i32,i32->b", ped, 0, 0, 1) then if me.p then reset() end return end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true); if not x then return end
    local p = { x, y, z }; local move = me.p and { x - me.p[1], y - me.p[2], z - me.p[3] } or { 0, 0, 0 }
    if len(move) > 12 then reset(); move = { 0, 0, 0 } end -- he was moved, not flying
    me.p = p; me.sinceMark += len(move)
    local ease = 1 - math.exp(-dt * 12); for i = 1, 3 do me.v[i] += (move[i] / dt - me.v[i]) * ease end
    local speed = len(me.v); local ahead = unit(me.v, { 0, 1, 0 }); local dir = { -ahead[1], -ahead[2], -ahead[3] }
    if speed < 0.6 then dir = { 0, 0, -1 } end
    local side = unit({ ahead[2], -ahead[1], 0 }, { 1, 0, 0 }); local up = cross(side, ahead)
    local riding = vise.exports.has("broom.riding") and vise.exports.call("broom.riding") == true
    local st = riding and ask("broom.state")
    if me.riding ~= nil and riding ~= me.riding then me.burstAt = t; me.posed = nil; burst(p, 26, riding and 3.4 or 2.6) end
    if riding ~= me.riding then me.bumps = nil end
    me.riding = riding
    -- a roll: he goes up in smoke, winds sideways round his path and forms again; it can end early, at a wall
    local rolling = st and st.posed and st.rollKind ~= "roll" and st.rollAt or nil
    if rolling and not Body.roll then Body.roll = (st.rollSide or 1) < 0 and -1 or 1; burst(p, 16, 2.6)
    elseif not rolling and Body.roll then Body.roll = nil; burst(p, 18, 2.0) end
    me.gone = (me.gone or 0) + ((rolling and 1 or 0) - (me.gone or 0)) * (1 - math.exp(-dt * (rolling and 14 or 6)))
    bodyTick(t, riding and speed or 0)
    if st then
        if me.bumps and st.bumps > me.bumps then burst(p, 14, 2.4) end -- he hit something: a gust of smoke
        me.bumps = st.bumps
        if st.posed and me.posed == false and t - (me.burstAt or -9) > 1 then burst(p, 20, 2.4) end -- covers the change from the broom to the pose
        me.posed = st.posed
        if not st.posed and riding and t - (me.poseLog or -99) > 20 and Body.on then me.poseLog = t; log("waiting for the flying pose") end
    end
    local cam = camera()
    smokeTick(p, dir, side, up, speed, dt, t)
    if not cam then Draw.front = {}; return end
    marksTick(ped, cam, t, dt)
    local h, f = Body.pose.head, Body.pose.feet; local gx, gy = -dir[1], -dir[2]; if speed < 0.6 then gx, gy = 0, 0 end
    local tx, ty, far = cam.see(x + gx * h[1], y + gy * h[1], z + h[2]); local fx, fy = cam.see(x + gx * f[1], y + gy * f[1], z + f[2]); local wide = far and 0.26 * cam.scale / far
    local plume = step(10, 22, speed)
    local function past(sx, sy, f, close) -- his body stays readable from the waist up, his legs go into the smoke; and the trail lets you see where he flies
        if not tx or not fx then return 1 end
        local k = (sy - ty) / max(fy - ty, 0.01); local legs = max(step(0.42, 0.72, k), 0.75 * plume, me.gone or 0)
        if f < far - 1.1 and not close then local open = step(0.08, 0.40, math.abs(sx - tx) + 0.6 * math.abs(sy - (ty + fy) / 2)); return max(0.38 + 0.62 * open, 0.8 * (me.gone or 0)) end
        if k < -0.25 or (me.gone or 0) > 0.6 then return 1 end
        local off = math.clamp(math.abs(sx - tx - (fx - tx) * math.clamp(k, 0, 1)) * 1.78 / wide * 0.9 - 0.45, 0, 1)
        return max(off, legs)
    end
    Draw.mid = p[3] - 0.4
    Draw.tick(cam, function() return call("CLOCK::GET_CLOCK_HOURS", "->i32") end, seen, past, move)
    local f1 = Body.pose.feet
    Draw.whip({ x + gx * f1[1] * 0.5, y + gy * f1[1] * 0.5, z + f1[2] * 0.5 }, dir, side, up, speed, dt, cam, 0.62 * step(3, 12, speed), seen(marks[#marks]), past)
    if t - (me.logT or 0) > 5 then me.logT = t; log(string.format("smoke form, speed %.0f, %d puffs, %d drawn, thin %d, %.0f ms a frame", speed, Draw.count, Draw.drawn or -1, Draw.thin, dt * 1000)) end
end
Draw.tails(4, 9, 3.4)
local told = false
vise.on_tick(function()
    if bad then if not told then told = true; log("stopped: " .. bad); pcall(bodyOff) end return end
    local ok, e = pcall(tick)
    if not ok then bad = tostring(e); log("switched off: " .. bad); pcall(bodyOff); pcall(Draw.stop); note = nil end
end)
vise.ui.on_hud(function()
    hud = true; if bad then return end
    local W, H = vise.ui.viewport_size()
    if on then local ok, e = pcall(Draw.hud, W, H); if not ok then bad = "drawing: " .. tostring(e) end end
end)
vise.ui.on_hud(function() -- on its own: a fault in here must not take the smoke with it
    if not note then return end
    local W, H = vise.ui.viewport_size()
    vise.ui.draw_text_px(W * 0.5, H * 0.86, note, H * 0.022, 1, 1, 1, 0.9, 1, 1)
end)
vise.exports.provide("smoke.on", function() return on and bad == nil end)
vise.on_unload(function() bodyOff(); Draw.stop() end)
log("loaded v0.4.2, Page Down: smoke on or off")
