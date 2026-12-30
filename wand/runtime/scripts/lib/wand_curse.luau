--!strict
-- Petrificus Totalus, Arresto Momentum, Crucio and Imperio: colours, bolts, hits, and what each does to people, vehicles, things and the world.
-- From Hogwarts Legacy: the victims' clips, colours, icons, sounds. Built on the user's own PC, like all the others.
-- Made here: falling like a board (from the stiff stance into the lying one), the slowing down, everything vehicles do.
-- GTA's own: who somebody under Imperio fights and how, following you, drivers getting out, falls, witnesses, police. Nothing is spawned.
-- lib/wand_four.luau loads it and calls tick(). After a fault in setup only the first twelve spells are there.
-- Licence: GPL-3.0, see LICENSE in the repository.
local Curse: any = { thralls = {} }
local H: any, Fly: any, call: any, log: any, now: any, CAR: any, Four: any, Kit: any
type V = { number }

local IDS = { "petrificus", "arresto", "crucio", "imperio" }
local NAME = { petrificus = "Petrificus Totalus", arresto = "Arresto Momentum", crucio = "Crucio", imperio = "Imperio" }
local LOOK = { -- Hogwarts' own colours
    petrificus = { col = { 0.54, 1.0, 0.84 }, core = { 0.93, 1.0, 0.98 }, light = { 138, 255, 214 }, speed = 20, gain = 400, top = 50, flash = 0.35 },
    arresto = { col = { 0.54, 0.66, 1.0 }, core = { 0.92, 0.95, 1.0 }, light = { 138, 168, 255 }, speed = 20, gain = 400, top = 50, flash = 0.3 },
    crucio = { col = { 1.0, 0.22, 0.05 }, core = { 1.0, 0.80, 0.62 }, light = { 255, 60, 14 }, speed = 24, gain = 400, top = 50, flash = 0.4 },
    imperio = { col = { 1.0, 0.65, 0.29 }, core = { 1.0, 0.95, 0.80 }, light = { 255, 166, 74 }, speed = 20, gain = 400, top = 50, flash = 0.3 },
}
local CLIPS = {
    petrificus_start = { "hlspell@petrificus", 1.5 }, petrificus_loop = { "hlspell@petrificus", 3.0 }, petrificus_splat = { "hlspell@petrificus", 1.033 },
    crucio_start = { "hlspell@crucio", 1.867 }, crucio_loop = { "hlspell@crucio", 8.3 }, crucio_end = { "hlspell@crucio", 2.533 },
    imperio_start = { "hlspell@imperio", 1.7 }, imperio_loop = { "hlspell@imperio", 2.567 }, imperio_end = { "hlspell@imperio", 1.633 },
}
local SWINGS = { crucio = { "cast_crucio", 1.04 }, imperio = { "cast_imperio", 0.73 } } -- Hogwarts' own casts and when they let go; the other two have none and use the common ones
local QUICK = { petrificus = 0.24, arresto = 0.22, crucio = 0.42, imperio = 0.34 } -- s from the click until the spell leaves
local BACK = { -- metres backwards every 0.1 s, taken out of the Hogwarts clips
    crucio = { 0, 0, 0, 0, 0.031, 0.122, 0.214, 0.306, 0.367 },
    imperio = { 0, 0.284, 0.637, 0.996, 1.3, 1.54, 1.801, 2.016, 2.176, 2.322, 2.397, 2.442, 2.459 },
}
local RISE = { 0, 0.528, 0.646, 0.705, 0.756, 0.798, 0.833, 0.860, 0.879, 0.889, 0.894, 0.882, 0.827 } -- popup_back, every 0.1 s of the clip
local STIFF = 8.0 -- s flat on the back
local PAIN = 5.5 -- s; a second cast while it goes on starts the time anew
local SLOW = 0.22 -- the speed of time for somebody under Arresto Momentum
local SERVE = 30 -- s under Imperio
Curse.loud = {
    petrificus_cast = 0.67, petrificus_travel = 0.82, petrificus_impact = 1.0, petrificus_surface = 0.66,
    arresto_whoosh = 1.0, arresto_cast = 0.44, arresto_impact = 0.75, arresto_surface = 0.59, arresto_loop = 0.42, arresto_fizzle = 0.51,
    crucio_cast = 1.0, crucio_travel = 0.50, crucio_impact = 0.35, crucio_surface = 0.31, crucio_loop = 0.35, crucio_end = 0.57, crucio_fizzle = 0.36,
    imperio_whoosh = 0.40, imperio_cast = 1.0, imperio_travel = 0.73, imperio_impact = 0.50, imperio_surface = 0.46, imperio_loop = 0.59, imperio_end = 0.79, imperio_fizzle = 0.54,
} -- as in wand_four.luau: Hogwarts' value to the power of 0.6
Curse.also = { petrificus = { "travel" }, arresto = { "whoosh" }, crucio = { "travel" }, imperio = { "whoosh", "travel" } }
Curse.fizzles = { arresto = true, crucio = true, imperio = true }

local function rnd(a: number, b: number): number return a + (b - a) * math.random() end
local function there(h: any): boolean return h ~= nil and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function dead(h: any): boolean return call("ENTITY::IS_ENTITY_DEAD", "h->b", h) == true end
local function where(h: any): any local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true); return x and { x, y, z } or nil end
local function push(h: any, x: number, y: number, z: number) call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", h, x, y, z) end
local function inside(p: any): boolean return call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) == true end
local plan: { any } = {} -- { at, v, f }: what comes a little later
local function later(s: number, v: any, f: () -> ()) if #plan < 40 then table.insert(plan, { at = now() + s, v = v, f = f }) end end
local function along(t: { number }, age: number): number -- a value out of a table with one entry every 0.1 s
    local i = math.clamp(age / 0.1, 0, #t - 1); local n = math.min(math.floor(i), #t - 2); return t[n + 1] + (t[n + 2] - t[n + 1]) * (i - n)
end
function Curse.swing(id: string): string? local s = (SWINGS :: any)[id]; return s and s.ok and s[1] or nil end
function Curse.fire(id: string): number? return (QUICK :: any)[id] end

-- ---- slowed down: vehicles, things, and people who were falling or flying ----
local slow: { [any]: any } = {}
local function calm(v: any, long: number, crawl: number, what: string, hard: boolean?) -- hard: brakes to a standstill on the ground instead
    slow[v] = { till = now() + long, at = now(), crawl = crawl, what = what, hard = hard, from = H.speedOf(v) }
end
local function calmTick()
    for v, s in pairs(slow) do local t = now()
        if not there(v) then slow[v] = nil
        elseif t > s.till or H.fx[v] or H.cars[v] then slow[v] = nil; log(s.what .. ": time runs on")
        else
            local o = H.speedOf(v); local w = math.sqrt(o[1] ^ 2 + o[2] ^ 2); local lim = s.crawl + (math.sqrt(s.from[1] ^ 2 + s.from[2] ^ 2) - s.crawl) * math.exp(-(s.hard and 3.5 or 7) * (t - s.at)); local k = w > math.max(lim, 0) and math.max(lim, 0) / math.max(w, 0.01) or 1
            local z = o[3]; if not s.hard and z < -0.6 then z = -0.6 + (z + 0.6) * math.exp(-9 * math.min(t - s.at, 0.5)) elseif z > 1 and not s.hard then z *= 0.8 end
            if k < 1 or z ~= o[3] then push(v, o[1] * k, o[2] * k, z) end
            if not s.hard and H.cfg.visuals and t >= (s.fx or 0) then s.fx = t + 0.12; local c = where(v); if c then Fly.spark({ c[1] + rnd(-1, 1), c[2] + rnd(-1, 1), c[3] + rnd(-0.4, 0.9) }, { 0, 0, rnd(-0.1, 0.2) }, rnd(0.6, 1.1), nil, LOOK.arresto.col, true) end end
        end
    end
end

-- ---- people ----
local function blocked(e: any, far: number): boolean -- something solid behind them, along the way the spell drives them
    return H.ray(e.ped, { e.x, e.y, e.z + 0.1 }, { e.x - e.dx * far, e.y - e.dy * far, e.z + 0.1 }, 1 + 2 + 16) == true
end
local function petrificus(p: any, me: any)
    local old = H.fx[p]
    if old and old.kind == "petrificus" then old.till = now() + STIFF; H.play("petrificus_impact", { old.x, old.y, old.z }); log("Petrificus Totalus on somebody stiff already: the time starts anew"); return end
    if old and old.kind ~= "avada" and H.heightOf(old) > 0.4 then local c = where(p); H.play("petrificus_impact", c); old.push = { 0, 0, -1 }; H.release(old, NAME.petrificus, true); H.limp(p, 7000, 8000); log("Petrificus Totalus on somebody in the air: down, and out for a while"); return end
    local e = Kit.start(p, me, "petrificus", "petrificus_start"); if not e then return end
    e.till = now() + STIFF; H.play("petrificus_impact", { e.x, e.y, e.z }); H.stage(e, "snap", "petrificus_start", 0.08, false)
end
local function stiff(e: any, age: number)
    H.turn(e, 0.2); H.place(e, e.x, e.y, e.z)
    if e.stage == "snap" and age > 0.42 then H.stage(e, "stand", "petrificus_loop", 0.12, true)
    elseif e.stage == "stand" and age > 0.3 then
        if blocked(e, 2.0) then e.push = { 0, 0, 0 }; H.release(e, "no room to fall over", true); H.limp(e.ped, 6000, 7000); return end
        H.stage(e, "board", "petrificus_splat", 0.5, true); e.fell = now() -- both poses are stiff: blending from one into the other tips them over backwards, round the heels
    elseif e.stage == "board" then
        if not e.thud and age > 0.44 then e.thud = true; local c = { e.x - e.dx * 1.2, e.y - e.dy * 1.2, e.z - 0.85 }; H.play("thud_vehicle", c, 0.55); Fly.jolt(c, 0.07); if H.cfg.visuals then Fly.once("dust", c, 0.5) end; Fly.harm("hit", e.ped, 12, "Petrificus Totalus on a person") end
        if now() > e.till then e.push = { 0, 0, 0 }; Four.flat[e.ped] = now() + 0.5; H.release(e, "time is up", true); H.limp(e.ped, 700, 1800) end -- from there the game gets them up by itself
    end
end
local function arresto(p: any, me: any)
    local old = H.fx[p]; if old and old.kind == "arresto" then H.play("arresto_impact", where(p)); log("Arresto Momentum on somebody slowed already"); return end
    if old and old.kind ~= "avada" and H.heightOf(old) > 0.4 then H.release(old, NAME.arresto, true); H.play("arresto_impact", where(p)); if H.limp(p, 5000, 6000) then calm(p, 4.5, 0.4, "Arresto Momentum on a person") end; return end
    local e = Kit.start(p, me, "arresto", "popup_back"); if not e then return end
    H.play("arresto_impact", { e.x, e.y, e.z }); e.loop = H.play("arresto_loop", { e.x, e.y, e.z }); H.stage(e, "slow", "popup_back", 0.25, false, SLOW)
end
local function slowed(e: any, age: number) -- swept off their feet, at a fifth of the speed
    H.turn(e, 1.0); local c = age * SLOW; local up = along(RISE, c); local back = 0.5 * c
    H.place(e, e.x - e.dx * back, e.y - e.dy * back, e.z + up)
    if H.cfg.visuals and now() >= (e.fxAt or 0) then e.fxAt = now() + 0.1; Fly.spark({ e.x + rnd(-0.6, 0.6), e.y + rnd(-0.6, 0.6), e.z + up + rnd(-0.6, 0.6) }, { 0, 0, rnd(-0.05, 0.12) }, rnd(0.7, 1.2), nil, LOOK.arresto.col, true) end
    if c >= 1.06 then e.push = { -e.dx * 1.0, -e.dy * 1.0, -1.5 }; H.release(e, "time runs on", true); H.limp(e.ped, 900, 2200) end
end
local function lightning(e: any, up: number) -- red threads over the body
    if not H.cfg.visuals or now() < (e.fxAt or 0) then return end; e.fxAt = now() + 0.05
    for _ = 1, 2 do Fly.spark({ e.x + rnd(-0.35, 0.35), e.y + rnd(-0.35, 0.35), up + rnd(-0.7, 0.5) }, { rnd(-1.6, 1.6), rnd(-1.6, 1.6), rnd(-0.6, 1.8) }, rnd(0.12, 0.3), nil, Fly.mix(LOOK.crucio.col, LOOK.crucio.core, math.random()), true) end
end
local function crucio(p: any, me: any)
    local old = H.fx[p]; if old and old.kind == "crucio" and old.stage ~= "up" then old.till = now() + PAIN; H.play("crucio_impact", { old.x, old.y, old.z }); log("Crucio goes on: the time starts anew"); return end
    local e = Kit.start(p, me, "crucio", "crucio_start"); if not e then return end
    e.till = now() + PAIN; e.hurtAt = now() + 0.9; H.play("crucio_impact", { e.x, e.y, e.z }); e.loop = H.play("crucio_loop", { e.x, e.y, e.z }); e.room = not blocked(e, 0.9); H.stage(e, "down", "crucio_start", 0.10, false)
end
local function pain(e: any, age: number, done: boolean)
    local back = e.room and along(BACK.crucio, now() - e.born) or 0; H.turn(e, 0.2); H.place(e, e.x - e.dx * back, e.y - e.dy * back, e.z)
    if e.stage == "up" then if done then H.release(e, "finished") end; return end
    lightning(e, e.z - 0.2); Fly.shine({ e.x, e.y, e.z }, "crucio", 4, 3 + 2 * math.random())
    if now() >= e.hurtAt then e.hurtAt = now() + 0.8; local h = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", e.ped); if type(h) == "number" and h > 112 then Fly.harm("hit", e.ped, 6, "Crucio on a person") end end -- hurts, does not kill
    if e.stage == "down" and done then H.stage(e, "pain", "crucio_loop", 0.15, true) end
    if e.stage == "pain" and now() > e.till then H.play("crucio_end", { e.x, e.y, e.z }); H.stage(e, "up", "crucio_end", 0.2, false) end
end

-- ---- Imperio: they do as you wish ----
local thralls: { [any]: any } = Curse.thralls
local function count(): number local n = 0; for _ in pairs(thralls) do n += 1 end; return n end
local function free(p: any, why: string)
    local s = thralls[p]; thralls[p] = nil; if not s then return end; log(string.format("Imperio over (%s): fought %d, %s", why, s.fought, s.proof and "seen fighting" or "never seen fighting"))
    if there(p) and not dead(p) and not H.fx[p] then call("TASK::CLEAR_PED_TASKS", "h,b,b->", p, true, false); if s.shy == false then call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, false) end end
end
local function bold(p: any) -- ordinary people run from a fight: under Imperio they do not. The same calls gang mods use for their fighters
    call("TASK::CLEAR_PED_TASKS", "h,b,b->", p, true, false); call("PED::SET_PED_FLEE_ATTRIBUTES", "h,i32,b->", p, 0, false); call("PED::SET_PED_COMBAT_ABILITY", "h,i32->", p, 2)
    call("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", p, 5, true); call("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", p, 46, true); call("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", p, 17, false) -- always fights, also bare-handed against somebody armed, never flees
end
local function serve(p: any, me: any, shy: any)
    if thralls[p] then thralls[p].till = now() + SERVE; return end
    if count() >= 3 then local first, at = nil, math.huge; for q, s in pairs(thralls) do if s.till < at then first, at = q, s.till end end; free(first, "a fourth one") end
    thralls[p] = { me = me, till = now() + SERVE, at = now() + 0.2, fought = 0, shy = shy }; call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true); bold(p); log("Imperio: serves you for " .. SERVE .. " s")
end
local function foe(p: any, me: any): any -- the nearest one on foot; whoever fights you comes first
    local c = where(p); if not c then return nil end; local best, far = nil, 25
    for _, q in ipairs(H.near(me)) do
        if q ~= p and q ~= me and not thralls[q] and not H.fx[q] and H.unfit(q, me) == nil then local o = where(q)
            if o then local d = math.sqrt((o[1] - c[1]) ^ 2 + (o[2] - c[2]) ^ 2 + (o[3] - c[3]) ^ 2); if call("PED::IS_PED_IN_COMBAT", "h,h->b", q, me) == true then d *= 0.3 end; if d < far then best, far = q, d end end end
    end
    return best
end
local function thrallTick()
    for p, s in pairs(thralls) do local t = now()
        if t >= (s.fx or 0) and H.cfg.visuals and there(p) then s.fx = t + 0.16; local c = where(p); if c then local a = t * 4; Fly.spark({ c[1] + math.cos(a) * 0.28, c[2] + math.sin(a) * 0.28, c[3] + 0.82 }, { 0, 0, 0.12 }, 0.7, nil, LOOK.imperio.col, true) end end -- a thread of gold round the head
        if t >= s.at then s.at = t + 0.7
            if not there(p) or dead(p) then thralls[p] = nil; log("Imperio over: " .. (there(p) and "they died" or "gone"))
            elseif H.fx[p] then free(p, "another spell")
            elseif t > s.till then free(p, "time is up")
            elseif call("PED::IS_PED_RAGDOLL", "h->b", p) ~= true and not inside(p) then
                local on = s.foe and there(s.foe) and not dead(s.foe) and s.foe or nil
                if on and call("PED::IS_PED_IN_COMBAT", "h,h->b", p, on) == true then s.proof = true; s.lazy = t
                elseif not on or t - (s.lazy or t) > 4 then local q = foe(p, s.me)
                    if q then s.foe, s.lazy = q, t; s.fought += 1; if s.fought > 1 and not s.proof then bold(p) end; s.go = nil; call("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", p, q, 0, 16, 0, 0); call("PED::SET_PED_KEEP_TASK", "h,b->", p, true); log("Imperio: sent against the nearest one")
                    else s.foe = nil; local c, m = where(p), where(s.me)
                        if c and m and t >= (s.go or 0) then s.go = t + 4; if (c[1] - m[1]) ^ 2 + (c[2] - m[2]) ^ 2 > 16 then call("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", p, s.me, -1, 2.5, 2.0) end end end end
            end
        end
    end
end
local function imperio(p: any, me: any)
    local shy = nil; if thralls[p] then shy = thralls[p].shy; thralls[p].till = now() + SERVE; H.play("imperio_impact", where(p)); log("Imperio on somebody who serves you already: the time starts anew"); return end
    local e = Kit.start(p, me, "imperio", "imperio_start"); if not e then return end
    e.me = me; H.play("imperio_impact", { e.x, e.y, e.z }); e.loop = H.play("imperio_loop", { e.x, e.y, e.z }); e.px, e.py = e.x, e.y; e.back = 0; H.stage(e, "reel", "imperio_start", 0.10, false)
end
local function bend(e: any, age: number, done: boolean)
    local want = along(BACK.imperio, now() - e.born); if want > e.back and not e.shut then if blocked(e, want + 0.6) then e.shut = true else e.back = want end end
    H.turn(e, 0.2); H.place(e, e.x - e.dx * e.back, e.y - e.dy * e.back, e.z)
    if H.cfg.visuals and now() >= (e.fxAt or 0) then e.fxAt = now() + 0.07; local a = now() * 7; Fly.spark({ e.x - e.dx * e.back + math.cos(a) * 0.35, e.y - e.dy * e.back + math.sin(a) * 0.35, e.z + 0.55 }, { 0, 0, 0.25 }, 0.6, nil, LOOK.imperio.col, true) end
    if e.stage == "reel" and done then H.stage(e, "bend", "imperio_loop", 0.15, true) elseif e.stage == "bend" and age > 1.4 then H.play("imperio_end", { e.x, e.y, e.z }, 0.7); H.stage(e, "rise", "imperio_end", 0.2, false)
    elseif e.stage == "rise" and done then local p, shy, me = e.ped, e.blocked == true, e.me; H.release(e, "finished"); if there(p) and not dead(p) then serve(p, me, shy) end end
end
Curse.freed = function(_: any) end
function Curse.lying(id: string, p: any, me: any, c: V, dx: number, dy: number) -- somebody down or in the air already
    H.play(id .. "_impact", c)
    if id == "arresto" then if H.limp(p, 5000, 6000) then calm(p, 4.5, 0.4, "Arresto Momentum on a person") end -- caught in mid-air: sinks down gently
    elseif id == "petrificus" then H.limp(p, 7000, 8000)
    elseif id == "crucio" then if H.limp(p, 1500, 3000) then push(p, rnd(-1, 1), rnd(-1, 1), 1.8) end; Fly.harm("hit", p, 12, "Crucio on a person")
        for i = 1, 5 do later(i * 0.7, p, function() if dead(p) or H.fx[p] or not H.limp(p, 900, 1800) then return end; push(p, rnd(-1.4, 1.4), rnd(-1.4, 1.4), rnd(1.0, 2.0)); local o = where(p); if o then lightning({ x = o[1], y = o[2], z = o[3] }, o[3]); Fly.shine(o, "crucio", 4, 4) end; local h = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", p); if type(h) == "number" and h > 112 then Fly.harm("hit", p, 5, "Crucio on a person") end end) end
    elseif H.limp(p, 300, 1200) then local serves = p; later(3, p, function() if not dead(serves) and not H.fx[serves] and H.unfit(serves, me) == nil then serve(serves, me, false) end end) end
end

-- ---- vehicles ----
local function sitting(v: any, seat: number, me: any): any
    local p = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, seat)
    if not p or not there(p) or p == me or dead(p) or call("PED::IS_PED_A_PLAYER", "h->b", p) ~= false then return nil end; return p
end
local function brake(p: any, v: any, ms: number) call("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", p, v, 27, ms) end
local function horn(v: any, ms: number) call("VEHICLE::_PLAY_VEHICLE_HORN_FOR_DURATION", "h,i32->", v, ms) end
local cold: { [any]: any } = {} -- vehicles under Petrificus: the engine stays off
local function warm(v: any) local c = cold[v]; cold[v] = nil; if c and there(v) and not dead(v) then if c.ran and sitting(v, -1, nil) then call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, true, false, false) end; log("Petrificus Totalus on a vehicle over") end end
local function coldTick(me: any)
    for v, c in pairs(cold) do if now() >= c.at then c.at = now() + 0.3
        if not there(v) then cold[v] = nil elseif now() > c.till or call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) == v then warm(v)
        elseif call("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", v) == true then call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, false, true, true) end end end
end
local function outAndServe(v: any, p: any, me: any, n: number) -- the driver gets out, and once on foot does as you wish
    if not there(p) or dead(p) then return end
    if inside(p) then if n == 0 or n == 4 then call("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", p, 0, 0) end; if n < 12 then later(0.6, p, function() outAndServe(v, p, me, n + 1) end) else log("Imperio: the driver stays inside") end; return end
    if H.unfit(p, me) == nil and not H.fx[p] then serve(p, me, false) end
end
function Curse.vehicle(id: string, v: any, me: any)
    local why = H.unfitCar(v, me, id); if why then log(NAME[id] .. " missed the vehicle: " .. why); return end
    local c = where(v); if not c then return end; if H.cars[v] then CAR.release(H.cars[v], NAME[id]) end
    local p = sitting(v, -1, me); local s = H.speedOf(v); H.play(id .. "_impact", c)
    if id == "petrificus" then -- every wheel locks, everything goes still
        cold[v] = { till = now() + STIFF, at = now() + 0.1, ran = call("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", v) == true }; calm(v, 5, 0, "Petrificus Totalus on a vehicle", true); if p then brake(p, v, 8000) end
        if H.cfg.visuals and s[1] ^ 2 + s[2] ^ 2 > 30 then Fly.once("dust", { c[1], c[2], c[3] - 0.5 }, 0.8) end
    elseif id == "arresto" then calm(v, 5, 1.2, "Arresto Momentum on a vehicle")
    elseif id == "crucio" then
        if p then horn(v, 2200); brake(p, v, 3500); Fly.harm("later", 0.4, p, 20, "Crucio on a driver"); later(2.2, v, function() for seat = -1, 2 do local q = sitting(v, seat, me); if q then call("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", q, 150 * (seat + 1), 0) end end end)
        else call("VEHICLE::SET_VEHICLE_ALARM", "h,b->", v, true); call("VEHICLE::START_VEHICLE_ALARM", "h->", v) end
        CAR.wear(v, 0.85, 0.85)
    elseif p then brake(p, v, 4000); later(1.2, p, function() outAndServe(v, p, me, 0) end)
    else horn(v, 400); call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", v, 0, false, false) end -- nobody there to obey: it opens the door for you
    CAR.blame(v, NAME[id] .. " on a driver"); log(string.format("%s hits a vehicle: %.0f kg, %.0f m/s, %s", NAME[id], H.massOf(v), math.sqrt(s[1] ^ 2 + s[2] ^ 2), p and "somebody at the wheel" or "nobody at the wheel"))
end
function Curse.meets(id: string, me: any, p: V, b: any, h: any, why: any, fast: any): boolean
    local took = h ~= nil and not why; H.play(id .. "_surface", p); if H.cfg.visuals and id ~= "arresto" then Fly.once("dust", p, 0.3) end
    if took and not fast and there(h) then if id == "arresto" then calm(h, 5, 0.3, "Arresto Momentum on a thing") elseif id == "crucio" then H.shove(h, NAME[id], b.d, 3) end end
    return took
end

-- ---- pictures where it lands ----
local LAND: { [string]: any } = {}
function LAND.petrificus(s: any, l: any, a: number, flash: any, pic: any)
    if not s.lit then s.lit = true; for _ = 1, 14 do Fly.spark(s.to, { rnd(-3, 3), rnd(-3, 3), rnd(-1, 3) }, rnd(0.2, 0.5), nil, Fly.mix(l.col, l.core, math.random())) end end
    flash(s.to, l, a, 3.4, 0.35); pic("f_web", s.to, 2.6 - 1.4 * math.min(1, a / 0.3), l.core, 0.9 * (1 - a / 0.55)); pic("f_ring", s.to, math.max(0.4, 3.2 - 8 * a), l.col, 0.7 * (1 - a / 0.4)) -- it closes in on them
end
function LAND.arresto(s: any, l: any, a: number, flash: any, pic: any)
    flash(s.to, l, a, 3.6, 0.6); pic("f_ring", s.to, 0.6 + 2.6 * math.sqrt(a), l.col, 0.7 * (1 - a / 0.8)); pic("f_caustic", s.to, 1.2 + 0.8 * a, l.col, 0.7 * (1 - a / 0.8))
    local q = a / 0.8; Fly.ring({ s.to[1], s.to[2], s.to[3] + 0.8 - 1.6 * q }, 0.9, a * 2, math.pi / 2, 0, l, 0.8 * (1 - q)) -- a slow ring sinks down over them
end
function LAND.crucio(s: any, l: any, a: number, flash: any, pic: any)
    if not s.lit then s.lit = true; Fly.jolt(s.to, 0.06); for _ = 1, 24 do Fly.spark(s.to, { rnd(-5, 5), rnd(-5, 5), rnd(-2, 4) }, rnd(0.15, 0.4), nil, Fly.mix(l.col, l.core, math.random())) end end
    flash(s.to, l, a, 3.6, 0.3); pic("f_crack", s.to, 1.4 + 2.4 * a, l.core, 1 - a / 0.4); pic("f_threads", s.to, 1.5 + 2.0 * a, l.col, 0.9 * (1 - a / 0.7)); pic("f_streak", s.to, 2.6, l.col, 1 - a / 0.14, 0.2)
end
function LAND.imperio(s: any, l: any, a: number, flash: any, pic: any)
    if not s.lit then s.lit = true; for i = 1, 16 do local g = i * 0.393; Fly.spark({ s.to[1] + math.cos(g) * 0.6, s.to[2] + math.sin(g) * 0.6, s.to[3] }, { -math.sin(g) * 2, math.cos(g) * 2, 0.8 }, rnd(0.4, 0.8), nil, l.col) end end
    flash(s.to, l, a, 3.2, 0.4); pic("f_wisp1", s.to, 1.0 + 1.2 * a, l.col, 0.8 * (1 - a / 0.7)); pic("f_wisp2", s.to, 1.2 + 1.6 * a, l.core, 0.5 * (1 - a / 0.8)); local q = a / 0.8; Fly.ring({ s.to[1], s.to[2], s.to[3] + 0.6 * q }, 0.7 - 0.4 * q, a * 9, math.pi / 2, 0, l, 0.8 * (1 - q))
end

function Curse.tick(me: any)
    if not (next(plan) or next(slow) or next(cold) or next(thralls)) then return end
    local t, n = now(), 0
    for i = #plan, 1, -1 do local q = plan[i]; if q and t >= q.at and n < 4 then table.remove(plan, i); n += 1; if there(q.v) then q.f() end end end
    calmTick(); coldTick(me); thrallTick()
end
function Curse.clear() table.clear(plan); table.clear(slow); for v in pairs(table.clone(cold)) do warm(v) end; for p in pairs(table.clone(thralls)) do free(p, "the wand stops") end end
function Curse.setup(h: any, four: any, kit: any)
    H, Four, Kit = h, four, kit; Fly, call, log, now, CAR = h.fly, h.call, h.log, h.now, h.car
    local ok, own = pcall(require, "wand_clips_next")
    for _, s in pairs(SWINGS) do if ok and type(own) == "table" and own[s[1]] and h.clips and h.swings then h.clips[s[1]] = own[s[1]]; h.swings[s[1]] = s[2]; (s :: any).ok = true end end
    for k, v in pairs(CLIPS) do h.clip[k] = v; h.dict[v[1]] = h.dict[v[1]] or {} end
    local WHAT = { petrificus = petrificus, arresto = arresto, crucio = crucio, imperio = imperio }
    h.tick.petrificus, h.tick.arresto, h.tick.crucio, h.tick.imperio = stiff, slowed, pain, bend
    kit.tail.petrificus, kit.tail.arresto, kit.tail.crucio, kit.tail.imperio = 5, 7, 8, 6
    for k, v in pairs(Curse.loud) do four.loud[k] = v end
    for _, id in ipairs(IDS) do
        four.is[id] = true; four.name[id] = NAME[id]; four.more[id] = Curse; Fly.look[id] = LOOK[id]; Fly.draw[id] = kit.bolt(id); kit.land[id] = function(s: any, l: any, a: number) LAND[id](s, l, a, kit.flash, kit.pic) end; Fly.land[id] = kit.landed(id)
        h.hit[id] = function(p: any, me: any) if not four.lying(p, me, id) then WHAT[id](p, me) end end; CAR[id] = function(v: any, me: any) Curse.vehicle(id, v, me) end
        table.insert(h.spells, { name = NAME[id], id = id, range = 35, breaks = true, mild = id ~= "crucio" })
    end
end
return Curse
