--!strict
-- Glacius, Bombarda, Descendo and Flipendo: colours, bolts, hits, and what each does to people, vehicles, things and the world.
-- From Hogwarts Legacy: the victims' clips, how high they carry somebody, colours, icons, sounds. Built on the user's own PC, like all the others.
-- Made here: the ice (drawn on the overlay along the bones), the size of the pushes, everything vehicles do.
-- GTA's own: the explosion, falls, glass, tyres, engines, witnesses, police. Nothing is spawned.
-- lib/wand_four.luau loads it and calls tick(). After a fault in setup only the first eight spells are there; a fault later ends what these four were doing.
-- Licence: GPL-3.0, see LICENSE in the repository.
local More: any = { frozen = 0 }
local H: any, Fly: any, call: any, log: any, now: any, CAR: any, Four: any, Kit: any
type V = { number }

local IDS = { "glacius", "bombarda", "descendo", "flipendo" }
local NAME = { glacius = "Glacius", bombarda = "Bombarda", descendo = "Descendo", flipendo = "Flipendo" }
local LOOK = { -- brightest channel 1; Hogwarts stores none for Glacius, so its ice blue is ours
    glacius = { col = { 0.50, 0.86, 1.0 }, core = { 0.93, 0.99, 1.0 }, light = { 120, 205, 255 }, speed = 20, gain = 400, top = 50, flash = 0.35 },
    bombarda = { col = { 0.36, 0.58, 1.0 }, core = { 0.88, 0.93, 1.0 }, light = { 92, 148, 255 }, speed = 20, gain = 400, top = 50, flash = 0.45 },
    descendo = { col = { 1.0, 0.16, 0.12 }, core = { 1.0, 0.74, 0.68 }, light = { 255, 46, 36 }, speed = 20, gain = 400, top = 50, flash = 0.3 },
    flipendo = { col = { 0.26, 0.34, 1.0 }, core = { 0.80, 0.84, 1.0 }, light = { 62, 82, 255 }, speed = 20, gain = 400, top = 50, flash = 0.3 },
}
local CLIPS = {
    glacius_shakeoff = { "hlspell@glacius", 1.167 }, glacius_shakeoff_2 = { "hlspell@glacius", 1.0 }, descendo_grnd = { "hlspell@descendo", 0.7 },
    popup_back = { "hlspell@popup", 1.8 }, popup_front = { "hlspell@popup", 1.7 }, popup_air = { "hlspell@popup", 1.8 },
}
local SWINGS = { bombarda = { "cast_bombarda", 0.10 }, flipendo = { "cast_flipendo", 0.53 }, descendo = { "cast_descendo", 0.07 } } -- Hogwarts' own casts and when the wand points ahead in them; Glacius uses the common ones
local QUICK = { bombarda = 0.26, flipendo = 0.32, descendo = 0.22, glacius = 0.24 } -- s from the click until the spell leaves
local RISE = { -- metres up every 0.1 s out of the Hogwarts clips, and when they let go
    popup_back = { limp = 1.12, 0, 0.528, 0.646, 0.705, 0.756, 0.798, 0.833, 0.860, 0.879, 0.889, 0.894, 0.882, 0.827 },
    popup_front = { limp = 1.10, 0, 0.391, 0.593, 0.754, 0.871, 0.951, 0.998, 1.018, 1.019, 1.001, 0.946, 0.839, 0.659 },
    popup_air = { limp = 1.12, 0, 0.199, 0.237, 0.270, 0.296, 0.316, 0.330, 0.338, 0.338, 0.332, 0.318, 0.295, 0.249 },
}
local ICE = 8.0 -- s in the ice, and how it comes and goes
local GROW, BREAK = 0.8, 0.45
local BLAST = 15.0 -- m/s; Depulso has 12.5
local BACK = 2.4 -- m/s backwards while Flipendo turns them over
More.loud = { -- how loud, as in wand_four.luau: Hogwarts' value to the power of 0.6
    glacius_whoosh = 0.87, glacius_cast = 0.63, glacius_travel = 0.76, glacius_impact = 0.61, glacius_surface = 1.0, glacius_shatter = 0.85, glacius_fizzle = 0.55,
    bombarda_whoosh = 0.51, bombarda_cast = 0.70, bombarda_travel = 0.61, bombarda_impact = 1.0, bombarda_surface = 0.97,
    descendo_whoosh = 0.73, descendo_cast = 0.72, descendo_travel = 0.99, descendo_impact = 1.0, descendo_surface = 0.56, descendo_fizzle = 0.46,
    flipendo_whoosh = 0.79, flipendo_cast = 0.96, flipendo_impact = 1.0, flipendo_surface = 0.63,
}
More.also = { glacius = { "whoosh", "travel" }, bombarda = { "whoosh", "travel" }, descendo = { "whoosh", "travel" }, flipendo = { "whoosh" } }
More.fizzles = { glacius = true, descendo = true }

local function rnd(a: number, b: number): number return a + (b - a) * math.random() end
local function there(h: any): boolean return h ~= nil and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function dead(h: any): boolean return call("ENTITY::IS_ENTITY_DEAD", "h->b", h) == true end
local function where(h: any): any local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true); return x and { x, y, z } or nil end
local function push(h: any, x: number, y: number, z: number) call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", h, x, y, z) end
local function away(me: any, p: V): (number, number)
    local m = where(me); if not m then return 0, 1 end
    local dx, dy = p[1] - m[1], p[2] - m[2]; local l = math.max(0.01, math.sqrt(dx * dx + dy * dy)); return dx / l, dy / l
end
local plan: { any } = {} -- { at, v, f }: what comes a little later
local function later(s: number, v: any, f: () -> ()) if #plan < 40 then table.insert(plan, { at = now() + s, v = v, f = f }) end end

function More.swing(id: string): string? local s = SWINGS[id]; return s and s.ok and s[1] or nil end
function More.fire(id: string): number? return QUICK[id] end

-- ---- the ice ----
-- Our own pictures of ice (wand_fx/ice_*.png), one on every limb, at the nearest of twelve angles. It climbs from the feet and breaks from the head down.
-- Each picture costs VISE a look at the disk, so somebody frozen is at most thirteen of them, and a second person gets the seven big ones.
local BONES = { "SKEL_Head", "SKEL_Neck0", "SKEL_Spine3", "SKEL_Pelvis", "SKEL_L_UpperArm", "SKEL_L_Forearm", "SKEL_L_Hand", "SKEL_R_UpperArm", "SKEL_R_Forearm", "SKEL_R_Hand", "SKEL_L_Thigh", "SKEL_L_Calf", "SKEL_L_Foot", "SKEL_R_Thigh", "SKEL_R_Calf", "SKEL_R_Foot" }
local LIMBS = { { 11, 12, 1.5, true }, { 14, 15, 1.5, true }, { 12, 13, 1.45, true }, { 15, 16, 1.45, true }, { 13, 13, 0.5 }, { 16, 16, 0.5 }, { 2, 4, 1.5, true, "ice_body" }, { 8, 9, 1.5 }, { 5, 6, 1.5 }, { 9, 10, 1.6 }, { 6, 7, 1.6 }, { 1, 1, 0.52, true, "ice_head" } } -- from bone to bone, the picture's size against that length (or in metres), also for a second person, its own picture
local WIDE = 9 / 16 -- a screen's height in screen widths, set anew each time
-- p: bones on the screen { x, y, metres away, height }, low and high: between which heights there is ice, a: how solid
function More.crust(p: { any }, low: number, high: number, a: number, seed: number, few: boolean?)
    local lit = 0.62 + 0.38 * (Fly.sun or 1) -- the overlay is not lit by the street: at night the ice is darker
    for i, l in ipairs(LIMBS) do local u, v = p[l[1]], p[l[2]]
        if u and v and (l[4] or not few) then
            local far = (u[3] + v[3]) / 2; local mid = (u[4] + v[4]) / 2; local k = math.clamp((high - mid) / 0.16 + 0.5, 0, 1); if k > 0 then -- it shoots up as the frost line passes
                local dx, dy = (v[1] - u[1]) / WIDE, v[2] - u[2]; local len = math.sqrt(dx * dx + dy * dy); local one = Fly.scale / far
                local least = i <= 7 and 0.62 or 0.40; local size = l[1] == l[2] and l[3] * one or math.max(len * l[3], least * one); local name = l[5]
                if not name then if l[1] == l[2] then name = "ice_foot" else local deg = math.floor(math.deg(math.atan2(-dy, dx)) / 15 + 0.5) * 15 % 180; name = "ice_" .. ((seed + i) % 2 + 1) .. "_" .. deg end end
                local grow = 0.72 + 0.28 * k; local x, y = (u[1] + v[1]) / 2, (u[2] + v[2]) / 2; if name == "ice_foot" then y -= 0.02 * one end
                Fly.add({ name, x, y, size * grow, size * grow, lit, lit, lit, a * k })
            end
        end
    end
end
local warm: { string } = { "ice_body", "ice_head", "ice_foot" }; for v = 1, 2 do for d = 0, 165, 15 do table.insert(warm, "ice_" .. v .. "_" .. d) end end
local warmAt = 0
local function shards(p: V, n: number, wide: number, out: number) -- it breaks: splinters and cold dust
    for _ = 1, n do Fly.spark({ p[1] + rnd(-wide, wide), p[2] + rnd(-wide, wide), p[3] + rnd(-0.7, 0.8) }, { rnd(-out, out), rnd(-out, out), rnd(0, out) }, rnd(0.4, 1.0), nil, { 0.82, 0.96, 1.0 }) end
    if H.cfg.visuals then for _ = 1, 4 do Fly.puff("haze", { p[1] + rnd(-0.3, 0.3), p[2] + rnd(-0.3, 0.3), p[3] + rnd(-0.6, 0.6) }, { rnd(-1.2, 1.2), rnd(-1.2, 1.2), rnd(0, 0.6) }, rnd(0.8, 1.5), 0.5, 1.5, 0.30, { drag = 3, rise = -0.15, tint = { 0.80, 0.92, 1.0 }, plain = true }) end end
end
More.shards = shards
local cars: { [any]: any } = {} -- vehicles in the ice
local function icy(): { any } local r = {}; for _, e in pairs(H.fx) do if e.kind == "glacius" then table.insert(r, e) end end; return r end
function More.warm() -- each picture is read from the disk the first time it is drawn: one at a time, invisible, while nothing goes on
    if warm[1] and now() >= warmAt then warmAt = now() + 0.25; Fly.add({ table.remove(warm), -0.5, -0.5, 0.001, 0.001, 1, 1, 1, 0.004 }) end
end
function More.draw(me: any)
    if not Fly.scale then return end
    local vw, vh = vise.ui.viewport_size(); if vw and vw > 100 then WIDE = vh / vw end
    local shown = 0
    for _, e in ipairs(icy()) do
        if shown < 2 and e.iced then shown += 1; local t = now(); local base = e.z - 1.05
            if t >= (e.lookAt or 0) then e.lookAt = t + 0.2; e.behind = Fly.hidden({ e.x, e.y, e.z }, me) end
            local up = math.clamp((t - e.born) / GROW, 0, 1); local down = e.crack and math.clamp((t - e.crack) / BREAK, 0, 1) or 0
            if not e.behind and down < 1 then
                local p = {}; for i, b in ipairs(BONES) do local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", e.ped, vise.joaat(b), 0, 0, 0); if x then local sx, sy, far = Fly.at({ x, y, z }); p[i] = sx and { sx, sy, far, z } or nil end end
                More.crust(p, base, base + 0.05 + 2.2 * (up * up * (3 - 2 * up)) - 2.2 * down, 0.92, e.seed, shown > 1)
                if H.cfg.visuals and t >= (e.mistAt or 0) then e.mistAt = t + 0.22; Fly.puff("haze", { e.x + rnd(-0.3, 0.3), e.y + rnd(-0.3, 0.3), base + rnd(0.1, 1.2 * up) }, { rnd(-0.3, 0.3), rnd(-0.3, 0.3), 0 }, rnd(1.2, 1.9), 0.4, 1.1, 0.20, { drag = 1, rise = -0.18, tint = { 0.82, 0.93, 1.0 }, plain = true })
                    if math.random() < 0.7 then Fly.spark({ e.x + rnd(-0.3, 0.3), e.y + rnd(-0.3, 0.3), base + rnd(0.2, 1.7) }, { 0, 0, 0.1 }, rnd(0.5, 0.9), nil, { 0.9, 0.98, 1 }, true) end end
                Fly.shine({ e.x, e.y, e.z }, "glacius", 4, 4 * up * (1 - down))
            end
        end
    end
    for v, c in pairs(cars) do -- frost on the wheels, climbing; the mist does the rest
        if shown >= 3 then break end
        if c.spots and now() < c.till then shown += 1; local k = math.clamp((now() - c.born) / 0.9, 0, 1); local a = 0.85 * math.clamp((c.till - now()) / 0.6, 0, 1)
            if now() >= (c.look or 0) then c.look = now() + 0.2; local p = where(v); c.behind = not p or Fly.hidden(p, me) end
            local b = not c.behind and Fly.axes(v) or nil
            local m = b and where(me); local side = b and m and Fly.inside(b, m)[1] or 0
            if b then for i, o in ipairs(c.spots) do local x, y, far; if o[1] * side >= 0 then x, y, far = Fly.at(Fly.outside(b, o)) end -- not the wheels on the far side: the picture would lie on top of the car
                if x then local w = 0.95 * Fly.scale / far * (0.6 + 0.4 * k); Fly.add({ "ice_foot", x, y - 0.1 * w, w, w, 0.8, 0.8, 0.8, a * k }) end end end
        end
    end
end

-- ---- people ----
local function glacius(p: any, me: any)
    local old = H.fx[p]; if old and old.kind == "glacius" then old.till = now() + ICE; H.play("glacius_impact", { old.x, old.y, old.z }); log("Glacius on somebody in the ice: the time starts anew"); return end
    local e = Kit.start(p, me, "glacius", "glacius_shakeoff"); if not e then return end
    e.till = now() + ICE; e.seed = math.random(1, 9); e.iced = true; H.play("glacius_impact", { e.x, e.y, e.z }); H.stage(e, "ice", "glacius_shakeoff", 0.45, false, 0.001) -- the first pose of Hogwarts' own way out of the ice, held still
    local g = H.ground(e.x, e.y, e.z); if g and e.z - g > 1.4 then e.fall = e.z; e.g = g + 1.0 end -- somebody caught in the air comes down first
end
local function cracked(e: any, why: string) if e.crack then return end; e.crack = now(); H.play("glacius_shatter", { e.x, e.y, e.z }); shards({ e.x, e.y, e.z }, 22, 0.3, 3); log("Glacius: the ice breaks (" .. why .. ")") end
local function ice(e: any, age: number, done: boolean)
    if e.stage == "ice" then
        if e.fall then e.z = math.max(e.g, e.fall - 4.905 * (now() - e.born) ^ 2); if e.z <= e.g then e.fall = nil end end
        H.place(e, e.x, e.y, e.z)
        if now() >= (e.hpAt or 0) then e.hpAt = now() + 0.1; local h = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", e.ped)
            if type(h) == "number" then if e.hp and now() - e.born > 0.6 and h < e.hp - 3 then cracked(e, "hurt"); e.push = nil; H.release(e, "the ice was broken", true); return end; e.hp = h end end
        if now() >= e.till then cracked(e, "time is up"); H.stage(e, "off", "glacius_shakeoff" .. (math.random() < 0.5 and "_2" or ""), 0.1, false) end
    else H.place(e, e.x, e.y, e.z); if done then H.release(e, "finished") end end
end
More.freed = function(e: any) if e.kind == "glacius" and not e.crack then shards({ e.x, e.y, e.z }, 26, 0.3, 4); H.play("glacius_shatter", { e.x, e.y, e.z }) end end -- another spell takes them out of it

local function dusty(p: V, big: number) -- stone dust and splinters, no fire: that is Confringo's
    if not H.cfg.visuals then return end
    local z = p[3] - 0.6; Fly.once("dust", { p[1], p[2], z }, 1.3 * big)
    for i = 1, 10 do local a = i * 0.628 + rnd(-0.2, 0.2); Fly.puff("haze", { p[1] + math.cos(a) * 0.4, p[2] + math.sin(a) * 0.4, z + rnd(0, 0.5) }, { math.cos(a) * 7 * big, math.sin(a) * 7 * big, rnd(0.3, 1.6) }, rnd(1.2, 2.3), 0.8 * big, rnd(2.2, 3.4) * big, 0.42, { drag = 3.2, rise = 0.25, tint = { 0.50, 0.47, 0.43 }, plain = true }) end
    for _ = 1, 30 do Fly.spark(p, { rnd(-8, 8), rnd(-8, 8), rnd(1, 9) }, rnd(0.5, 1.2), nil, math.random() < 0.6 and { 0.62, 0.58, 0.52 } or LOOK.bombarda.core) end
end
local function blast(p: V, me: any, but: any): number -- everyone near is thrown outwards, less the further away
    local n = 0
    for _, q in ipairs(H.near(me)) do
        if n >= 6 then break end
        if q ~= but and not H.fx[q] and H.unfit(q, me) == nil then local c = where(q)
            if c then local x, y, z = c[1] - p[1], c[2] - p[2], c[3] - p[3]; local d = math.sqrt(x * x + y * y + z * z)
                if d < 4.5 then n += 1; local w = math.max(0.3, math.sqrt(x * x + y * y)); local k = 9 * (1 - d / 6); local v = { x / w * k, y / w * k, 2 + k * 0.35 }
                    if H.limp(q, 1200, 3000) then push(q, v[1], v[2], v[3]); Fly.kicks[q] = { v = v, till = now() + 0.4 }; Fly.down.watch(q, "Bombarda", false, v, 0.9) end
                    Fly.harm("hit", q, 25, "Bombarda beside a person") end end
        end
    end
    if n > 0 then log(string.format("Bombarda: %d more near it thrown", n)) end; return n
end
local function boom(me: any, p: V): boolean H.boom.who = "Bombarda"; local ok = H.boom.at_(me, p, false); H.boom.who = nil; return ok end
local function bombarda(p: any, me: any)
    if H.fx[p] and H.fx[p].kind ~= "avada" and H.heightOf(H.fx[p]) > 0.4 then Four.air(p, me); return end
    local e = Kit.start(p, me, "bombarda", "depulso_start"); if not e then return end
    e.ax, e.ay = -e.dx, -e.dy; local up = math.rad(30); e.vh, e.vz = BLAST * math.cos(up), BLAST * math.sin(up); e.px, e.py = e.x, e.y; e.ease = true
    H.play("bombarda_impact", { e.x, e.y, e.z }); H.stage(e, "start", "depulso_start", 0.10, false); Fly.harm("hit", p, 45, "Bombarda on a person"); blast({ e.x, e.y, e.z }, me, p); dusty({ e.x, e.y, e.z }, 1)
end
local function descendo(p: any, me: any)
    local old = H.fx[p]; local high = old and old.kind ~= "avada" and H.heightOf(old) or 0; local c = where(p); if not c then return end
    if high > 0.4 then -- held in the air: straight down, as hard as it goes
        H.play("descendo_impact", c); old.push = { 0, 0, -math.min(16, 7 + 2.5 * high) }; log(string.format("Descendo on somebody %.1f m up: slammed down", high)); H.release(old, "Descendo", true); return end
    local g = not old and H.ground(c[1], c[2], c[3]) -- thrown a moment ago, the fall has not begun: down from where they are, without the clip for the ground
    if g and c[3] - g > 1.4 and H.limp(p, 1200, 3000) then H.play("descendo_impact", c); push(p, 0, 0, -8); Fly.kicks[p] = { v = { 0, 0, -8 }, till = now() + 0.3 }; log("Descendo on somebody in the air: down"); return end
    local e = Kit.start(p, me, "descendo", "descendo_grnd"); if not e then return end
    H.play("descendo_impact", { e.x, e.y, e.z }); H.stage(e, "down", "descendo_grnd", 0.08, false)
end
local function pressed(e: any, age: number)
    H.place(e, e.x, e.y, e.z)
    if age > 0.17 and not e.splat then e.splat = true; Fly.jolt({ e.x, e.y, e.z - 0.8 }, 0.1); if H.cfg.visuals then Fly.once("dust", { e.x, e.y, e.z - 0.9 }, 0.7) end; Fly.harm("hit", e.ped, 18, "Descendo on a person") end -- where Hogwarts has them hit the ground
    if age > 0.40 then local p = e.ped; e.push = nil; e.ease = true; H.release(e, "flat on the ground", true); if H.limp(p, 2500, 4000) then push(p, 0, 0, -1.5) end end
end
local function flipendo(p: any, me: any)
    local old = H.fx[p]; local high = old and old.kind ~= "avada" and H.heightOf(old) or 0; local z0 = high > 0.4 and where(p) or nil
    local e = Kit.start(p, me, "flipendo", "popup_back"); if not e then return end
    if z0 then e.x, e.y, e.z = z0[1], z0[2], z0[3] end
    local front = -math.sin(e.h0) * e.dx + math.cos(e.h0) * e.dy >= 0; local clip = z0 and "popup_air" or front and "popup_back" or "popup_front" -- hit from the front: over backwards
    e.rise = RISE[clip]; e.ax, e.ay = -e.dx, -e.dy; e.px, e.py = e.x, e.y; e.ease = true; if not front then e.dx, e.dy = -e.dx, -e.dy end
    H.play("flipendo_impact", { e.x, e.y, e.z }); H.stage(e, "over", clip, 0.10, false)
end
local function over(e: any, age: number)
    H.turn(e, 0.15); local h = e.rise; local i = math.min(age / 0.1, #h - 1.001); local n = math.floor(i); local a, b = h[n + 1], h[n + 2]; local up = a + (b - a) * (i - n)
    local x, y = e.x + e.ax * BACK * age, e.y + e.ay * BACK * age; local v = { e.ax * BACK, e.ay * BACK, math.clamp((b - a) / 0.1, -4, 2) }
    local step = math.sqrt((x - e.px) ^ 2 + (y - e.py) ^ 2) + 0.6; local z = e.z + up + 0.1
    if H.ray(e.ped, { e.px, e.py, z }, { e.px + e.ax * step, e.py + e.ay * step, z }, 1 + 2 + 16) == true then e.push = { 0, 0, v[3] }; H.release(e, "against something", true); return end
    if age >= h.limp then e.push = { v[1], v[2], -1.5 }; H.release(e, "over to the game's fall", true); return end
    e.px, e.py = x, y; H.place(e, x, y, e.z + up)
end
function More.lying(id: string, p: any, me: any, c: V, dx: number, dy: number) -- somebody who is down already: the game's own fall goes on
    H.play(id .. "_impact", c); local v = id == "bombarda" and { dx * 11, dy * 11, 6 } or id == "flipendo" and { dx * 2, dy * 2, 4.5 } or id == "descendo" and { 0, 0, -6 } or { 0, 0, 0 }
    if H.limp(p, id == "glacius" and 6000 or 1200, id == "glacius" and 7000 or 3000) then push(p, v[1], v[2], v[3]) end
    if id == "bombarda" then Fly.harm("hit", p, 45, "Bombarda on a person"); blast(c, me, p); dusty(c, 1) elseif id == "glacius" then shards(c, 14, 0.4, 1.5) end
end

-- ---- vehicles ----
local function sitting(v: any, seat: number, me: any): any
    local p = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, seat)
    if not p or not there(p) or p == me or dead(p) or call("PED::IS_PED_A_PLAYER", "h->b", p) ~= false then return nil end; return p
end
local function glass(v: any) for i = 0, 7 do call("VEHICLE::SMASH_VEHICLE_WINDOW", "h,i32->", v, i) end end
local function tyre(v: any, i: number) call("VEHICLE::SET_VEHICLE_TYRE_BURST", "h,i32,b,f32->", v, i, false, 1000) end
local function thaw(v: any, why: string)
    local c = cars[v]; cars[v] = nil; if not c or not there(v) then return end
    call("VEHICLE::SET_VEHICLE_REDUCE_GRIP", "h,b->", v, false); if c.ran and not dead(v) then call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, sitting(v, -1, nil) ~= nil, false, false) end
    local p = where(v); if p and why ~= "the wand stops" then H.play("glacius_shatter", p, 0.7); shards({ p[1], p[2], p[3] - 0.2 }, 18, 1.0, 2.5) end; log("Glacius on a vehicle over (" .. why .. ")")
end
local function carIce(v: any, me: any, c: V)
    local had = cars[v]; local n = 0; for _ in pairs(cars) do n += 1 end; if not had and n >= 3 then log("Glacius: three vehicles in the ice already"); return end
    local half = math.max(H.half(v), 1.2); local ran = had and had.ran or call("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", v) == true
    cars[v] = { born = had and had.born or now(), till = now() + ICE + 1, at = 0, ran = ran, spots = { { -0.8, half * 0.62, -0.35 }, { 0.8, half * 0.62, -0.35 }, { -0.8, -half * 0.62, -0.35 }, { 0.8, -half * 0.62, -0.35 }, { 0, half * 0.72, 0.32 } } }
    H.play("glacius_impact", c); call("VEHICLE::SET_VEHICLE_REDUCE_GRIP", "h,b->", v, true)
    if not had then later(0.5, v, function() local p = sitting(v, -1, me); if p then call("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", p, v, 27, 6000) end end) end
    log(string.format("Glacius on a vehicle: engine %s, no grip for %.0f s", ran and "running" or "off", ICE + 1))
end
local function carTick(me: any)
    local t = now()
    for v, c in pairs(cars) do if t >= c.at then c.at = t + 0.3
        if not there(v) then cars[v] = nil elseif t >= c.till then thaw(v, "time is up") elseif dead(v) then thaw(v, "a wreck")
        elseif call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) == v then thaw(v, "you got in")
        elseif t - c.born > 0.35 and call("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", v) == true then call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, false, true, true) end end end
end
function More.vehicle(id: string, v: any, me: any)
    local why = H.unfitCar(v, me, id); if why then log(NAME[id] .. " missed the vehicle: " .. why); return end
    local held = H.cars[v]; local c = where(v); if not c then return end; local high = held and c[3] - (H.ground(c[1], c[2], c[3]) or c[3]) or 0; if held then CAR.release(held, NAME[id]) end
    local dx, dy = away(me, c); local m = H.massOf(v); local k = math.clamp(math.sqrt(1500 / m), 0.4, 1.25); local old = H.speedOf(v)
    if id == "glacius" then carIce(v, me, c)
    elseif id == "bombarda" then
        local spot = Fly.meet and Fly.meet(me, v) or { c[1], c[2], c[3] + 0.4 }; boom(me, spot); H.play("bombarda_impact", c); local w = 11 * k
        push(v, old[1] + dx * w, old[2] + dy * w, math.max(old[3], 0) + 5.5 * k); call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", v, -dy * 1.3 * k, dx * 1.3 * k, rnd(-0.8, 0.8))
        glass(v); CAR.wear(v, 0.3, 0.35); dusty(spot, 1.4); blast(spot, me, nil); tyre(v, 0); tyre(v, 1)
        later(0.03, v, function() local n = call("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS", "h->i32", v); for i = 0, math.clamp(type(n) == "number" and n or 0, 0, 6) - 1 do if i == 4 or math.random() < 0.6 then call("VEHICLE::SET_VEHICLE_DOOR_BROKEN", "h,i32,b->", v, i, false) end end end)
        Fly.down.watch(v, "Bombarda", true, { dx * w, dy * w, 0 }, H.half(v)); Fly.harm("case", "Bombarda on a vehicle", v)
    elseif id == "descendo" then
        H.play("descendo_impact", c); push(v, old[1] * 0.5, old[2] * 0.5, -(high > 1 and math.min(20, 8 + 2 * high) or 7)); Fly.jolt(c, 0.12); if H.cfg.visuals then Fly.once("dust", { c[1], c[2], c[3] - 0.5 }, 1.1) end
        later(high > 1 and 0.25 or 0.06, v, function() for _, i in ipairs({ 0, 1, 4, 5 }) do tyre(v, i) end; glass(v); CAR.wear(v, high > 1 and 0.3 or 0.6, high > 1 and 0.3 or 0.6); call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", v, 4, true, false) end)
        Fly.harm("case", "Descendo on a vehicle", v)
    else -- over it goes, about once round before it lands; a lorry only rocks
        H.play("flipendo_impact", c); local up, spin = 7.2 * k, 4.3 * k * k
        push(v, old[1] * 0.6 + dx * 3 * k, old[2] * 0.6 + dy * 3 * k, up); call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", v, -dy * spin, dx * spin, 0); Fly.down.watch(v, "Flipendo", true, { dx * 3, dy * 3, 0 }, H.half(v)); Fly.harm("case", "Flipendo on a vehicle", v)
        later(0.9, v, function() glass(v) end)
    end
    CAR.blame(v, NAME[id] .. " on a driver"); log(string.format("%s hits a vehicle: %.0f kg", NAME[id], m))
end
-- ---- things and the world ----
local THING = { glacius = 2, bombarda = 24, descendo = 0, flipendo = 7 }
function More.meets(id: string, me: any, p: V, b: any, h: any, why: any, fast: any): boolean
    local took = h ~= nil and not why; H.play(id .. "_surface", p)
    if id == "bombarda" then dusty(p, 1.3); if h == nil or took then boom(me, p); H.crack(me, p, b.d) end; blast(p, me, nil)
    elseif id == "glacius" then shards(p, 16, 0.25, 2) elseif H.cfg.visuals then Fly.once("dust", p, 0.4) end
    if took and not fast and there(h) then
        if id == "descendo" then push(h, 0, 0, -8) elseif id == "flipendo" then H.shove(h, NAME[id], { b.d[1] * 0.5, b.d[2] * 0.5, 0.8 }, THING[id]) else H.shove(h, NAME[id], b.d, THING[id]) end end
    return took
end

-- ---- pictures where it lands ----
local LAND: { [string]: any } = {}
function LAND.glacius(s: any, l: any, a: number, flash: any, pic: any)
    if not s.lit then s.lit = true; shards(s.to, 12, 0.2, 2.5) end
    flash(s.to, l, a, 3.6, 0.4); pic("f_crack", s.to, 1.0 + 2.6 * a, l.core, 1 - a / 0.55); pic("f_ring", s.to, 0.5 + 5 * a, l.col, 0.7 * (1 - a / 0.4)); pic("f_web", s.to, 1.0 + 1.6 * a, l.core, 0.6 * (1 - a / 0.7))
end
function LAND.bombarda(s: any, l: any, a: number, flash: any, pic: any)
    if not s.lit then s.lit = true; Fly.jolt(s.to, 0.22) end
    local low = { s.to[1], s.to[2], s.to[3] - 0.7 }; if a < 0.5 then local q = a / 0.5; Fly.ring(low, 0.6 + 8.5 * math.sqrt(q), 0, math.pi / 2, 0, l, 0.9 * (1 - q)) end; if a > 0.08 and a < 0.62 then local q = (a - 0.08) / 0.54; Fly.ring(low, 0.4 + 6 * math.sqrt(q), 0, math.pi / 2, 0, l, 0.5 * (1 - q)) end -- two waves over the ground
    flash(s.to, l, a, 7.0, 0.4); pic("f_core", s.to, 3.0, l.core, 1 - a / 0.15); pic("f_ring", s.to, 1.0 + 14 * a, l.col, 0.7 * (1 - a / 0.35)); pic("f_burst", s.to, 1.6 + 4 * a, l.core, 0.6 * (1 - a / 0.3))
end
function LAND.descendo(s: any, l: any, a: number, flash: any, pic: any)
    if not s.lit then s.lit = true; for _ = 1, 16 do Fly.spark({ s.to[1] + rnd(-0.3, 0.3), s.to[2] + rnd(-0.3, 0.3), s.to[3] + rnd(0.5, 1.6) }, { rnd(-0.6, 0.6), rnd(-0.6, 0.6), rnd(-9, -4) }, rnd(0.2, 0.45), nil, Fly.mix(l.col, l.core, math.random())) end end
    flash(s.to, l, a, 3.2, 0.3); if a < 0.3 then Fly.beam({ s.to[1], s.to[2], s.to[3] + 2.4 }, { s.to[1], s.to[2], s.to[3] - 1 }, 0.9, l.col, 0.5 * (1 - a / 0.3)) end -- a stroke from above
    if a > 0.12 and a < 0.5 then local q = (a - 0.12) / 0.38; Fly.ring({ s.to[1], s.to[2], s.to[3] - 1.0 }, 0.3 + 2.6 * math.sqrt(q), 0, math.pi / 2, 0, l, 0.8 * (1 - q)) end
end
function LAND.flipendo(s: any, l: any, a: number, flash: any, pic: any)
    if not s.lit then s.lit = true; for _ = 1, 18 do Fly.spark(s.to, { rnd(-3, 3), rnd(-3, 3), rnd(1, 6) }, rnd(0.3, 0.8), nil, Fly.mix(l.col, l.core, math.random())) end end
    flash(s.to, l, a, 3.6, 0.32); if a < 0.5 then local q = a / 0.5; Fly.ring(s.to, 0.4 + 1.1 * q, a * 11, 0, (s.turn or 0), l, 0.8 * (1 - q)) end; pic("f_wisp1", s.to, 1.0 + 2 * a, l.col, 0.75 * (1 - a / 0.6)) -- a hoop that turns over with them
end

function More.iced(v: any): boolean return cars[v] ~= nil end
function More.tick(me: any)
    if not (next(plan) or next(cars)) then return end
    local t, n = now(), 0
    for i = #plan, 1, -1 do local q = plan[i]; if t >= q.at and n < 4 then table.remove(plan, i); n += 1; if there(q.v) then q.f() end end end
    carTick(me)
end
function More.clear() table.clear(plan); for v in pairs(table.clone(cars)) do thaw(v, "the wand stops") end end
function More.setup(h: any, four: any, kit: any)
    H, Four, Kit = h, four, kit; Fly, call, log, now, CAR = h.fly, h.call, h.log, h.now, h.car
    local ok, own = pcall(require, "wand_clips_next"); if not ok then log("the common casts for the new spells: " .. string.sub(tostring(own), 1, 120)) end
    for _, s in pairs(SWINGS) do if ok and type(own) == "table" and own[s[1]] and h.clips and h.swings then h.clips[s[1]] = own[s[1]]; h.swings[s[1]] = s[2] + 0.12; s.ok = true end end
    for k, v in pairs(CLIPS) do h.clip[k] = v; h.dict[v[1]] = h.dict[v[1]] or {} end
    local WHAT = { glacius = glacius, bombarda = bombarda, descendo = descendo, flipendo = flipendo }
    h.tick.glacius, h.tick.bombarda, h.tick.descendo, h.tick.flipendo = ice, kit.flying, pressed, over
    kit.tail.glacius, kit.tail.bombarda, kit.tail.descendo, kit.tail.flipendo = 6, 8, 5, 6
    for k, v in pairs(More.loud) do four.loud[k] = v end
    for _, id in ipairs(IDS) do
        four.is[id] = true; four.name[id] = NAME[id]; four.more[id] = More; Fly.look[id] = LOOK[id]; Fly.draw[id] = kit.bolt(id); kit.land[id] = function(s: any, l: any, a: number) LAND[id](s, l, a, kit.flash, kit.pic) end; Fly.land[id] = kit.landed(id)
        h.hit[id] = function(p: any, me: any) if not four.lying(p, me, id) then WHAT[id](p, me) end end; CAR[id] = function(v: any, me: any) More.vehicle(id, v, me) end
        table.insert(h.spells, { name = NAME[id], id = id, range = 35, breaks = true, mild = id ~= "bombarda" })
    end
    for _, id in ipairs({ "levioso", "accio", "incendio" }) do local plain = h.hit[id] -- the first three take somebody out of the ice; fire melts it
        h.hit[id] = function(p: any, ...) local e = H.fx[p]; if e and e.kind == "glacius" then More.freed(e); H.release(e, NAME.glacius .. " ends"); if H.fx[p] then return end end; plain(p, ...) end end
    local first = Fly.more; Fly.more = function(me: any) first(me); if #Fly.live == 0 then More.warm() end; if next(cars) or next(h.fx) then More.draw(me) end end
end
return More
