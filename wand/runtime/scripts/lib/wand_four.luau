--!strict
-- Depulso, Stupefy, Confringo and Expelliarmus: colours, bolts, hits, and what each does to people, vehicles, things and the world.
-- From Hogwarts Legacy: the victims' clips, how far they travel, colours, pictures, icons, sounds, the push and how flat it is, who is caught beside Confringo (1.5 m).
-- Made here from its values: the bolt drawn on the overlay, the size of the push in GTA (worked out from the game's numbers, not measured), damage in GTA's points.
-- GTA's own: fire, explosions, falls, witnesses, police. wand_flashlight.luau calls setup() once and asks the rest where a spell lands.
-- Licence: GPL-3.0, see LICENSE in the repository.
local Four: any = { is = { depulso = true, stupefy = true, confringo = true, expelliarmus = true }, name = { depulso = "Depulso", stupefy = "Stupefy", confringo = "Confringo", expelliarmus = "Expelliarmus" }, knock = true, quick = true, flat = {}, n = 0, more = {} } -- more: the spells of lib/wand_more.luau, by name
local H: any, Fly: any, call: any, log: any, now: any, HIT: any, TICK: any, CAR: any
type V = { number }

local PUSH, RISE = 12.5, math.rad(24) -- m/s; 9.5 and 20 degrees up to v0.22.0, twice as far now
local BLOW = 4.3 -- Confringo
local FLAT = { -- metres backwards every 0.1 s, out of the Hogwarts clips
    expelliarmus_disarmed = { 0, 0.14, 0.28, 0.41, 0.55, 0.69, 0.83, 0.97, 1.11, 1.25, 1.39, 1.48 },
    expelliarmus_stumble = { 0, 0.10, 0.32, 0.55, 0.79, 1.08, 1.41, 1.75, 2.13, 2.50, 2.71, 2.84 },
}
local HIGH = { -- metres up every 0.1 s, and when Hogwarts lets them go limp
    confringo_down_back = { limp = 0.63, 0, 0.43, 0.83, 1.12, 1.23, 1.09, 0.72, 0.19 },
    confringo_down_front = { limp = 0.37, 0, 0.64, 1.02, 1.24, 1.33, 1.23, 0.74, 0 },
}
local CLIPS = {
    depulso_start = { "hlspell@depulso", 0.2 }, depulso_tumble_1 = { "hlspell@depulso", 1.067 }, depulso_tumble_2 = { "hlspell@depulso", 1.067 }, stupefy_hitch = { "hlspell@stupefy", 1.333 },
    confringo_down_back = { "hlspell@confringo", 1.1 }, confringo_down_front = { "hlspell@confringo", 1.1 },
    expelliarmus_disarmed = { "hlspell@expelliarmus", 1.067 }, expelliarmus_stumble = { "hlspell@expelliarmus", 1.067 },
}
local LOOK = { -- as in the main script: Hogwarts' colours, brightest channel 1, light values turned into screen values
    depulso = { col = { 0.32, 0.62, 1.0 }, core = { 0.86, 0.94, 1.0 }, light = { 82, 139, 255 }, speed = 20, gain = 400, top = 50, flash = 0.35 },
    stupefy = { col = { 1.0, 0.22, 0.14 }, core = { 1.0, 0.80, 0.72 }, light = { 255, 77, 51 }, speed = 20, gain = 400, top = 50, flash = 0.25 },
    confringo = { col = { 1.0, 0.42, 0.10 }, core = { 1.0, 0.84, 0.58 }, light = { 255, 96, 24 }, speed = 20, gain = 400, top = 50, flash = 0.4 },
    expelliarmus = { col = { 1.0, 0.90, 0.55 }, core = { 1.0, 0.99, 0.88 }, light = { 255, 252, 121 }, speed = 20, gain = 400, top = 50, flash = 0.35 },
}
-- how loud, from the levels in Hogwarts' sound banks (its 0 to 1 to the power of 0.6, or the quiet ones would be lost in GTA's streets)
Four.loud = {
    stupefy_whoosh = 0.51, stupefy_cast = 0.56, stupefy_travel = 0.22, stupefy_surface = 0.76, confringo_cast = 0.46, confringo_travel = 0.19, confringo_surface = 0.71, confringo_fizzle = 0.25,
    depulso_whoosh = 0.94, depulso_impact = 0.93, depulso_surface = 0.37, expelliarmus_cast = 0.36, expelliarmus_travel = 0.54, expelliarmus_impact = 0.89, expelliarmus_surface = 0.32, expelliarmus_fizzle = 0.15,
}
local ALSO = { depulso = { "whoosh" }, stupefy = { "whoosh", "travel" }, confringo = { "", "travel" }, expelliarmus = { "whoosh", "travel" } } -- besides voice and cast

local function rnd(a: number, b: number): number return a + (b - a) * math.random() end
local function add(p: V, v: V, k: number): V return { p[1] + v[1] * k, p[2] + v[2] * k, p[3] + v[3] * k } end
local function size(v: V): number return math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]) end
local function at(e: any): V return { e.x, e.y, e.z } end
local function where(h: any): any local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true); return x and { x, y, z } or nil end
local function away(me: any, p: V): (number, number) -- level, from you to there
    local m = where(me); if not m then return 0, 1 end
    local dx, dy = p[1] - m[1], p[2] - m[2]; local l = math.max(0.01, math.sqrt(dx * dx + dy * dy)); return dx / l, dy / l
end

function Four.swing(id: string): string? -- Stupefy: Hogwarts' two quick casts in turn
    if Four.more[id] then return Four.more[id].swing(id) end
    if id ~= "stupefy" then return nil end
    Four.n += 1; return Four.n % 2 == 1 and "cast_2" or "cast_3"
end
local FIRE: { [string]: number } = { depulso = 0.24, stupefy = 0.20 } -- s from the click until the spell leaves; Hogwarts' swings with our lead-in take 0.32 to 0.42
function Four.fire(id: string): number? if Four.more[id] then return Four.more[id].fire(id) end; return Four.quick and FIRE[id] or nil end
function Four.rest(id: string): number? return id == "stupefy" and 0.12 or nil end -- s after the spell left until the next may start
function Four.sounds(queue: any, id: string, ped: any, fire: number)
    local a = ALSO[id] or Four.more[id] and Four.more[id].also[id]; if not a then return end
    if a[1] ~= "" then table.insert(queue, { at = now(), ped = ped, file = id .. "_" .. a[1] }) end
    if a[2] then table.insert(queue, { at = now() + fire + 0.02, ped = ped, file = id .. "_" .. a[2] }) end
end

-- ---- people ----
local function take(p: any, name: string): any -- out of another spell first. Answers that one, if its clip still runs and the next is to blend out of it
    local old = H.fx[p]; if not old then return nil end
    local up = H.heightOf(old); old.hand = up <= 0.4 and old.clip ~= nil and old.kind ~= "avada" or nil; if Four.more[old.kind] then Four.more[old.kind].freed(old) end; H.release(old, name, up > 0.4); return old.hand and old or nil
end
local function start(p: any, me: any, id: string, clip: string): any
    if H.fx[p] and H.fx[p].kind == "avada" then log(Four.name[id] .. " missed: still under a spell"); return nil end
    if H.fx[p] and (H.dict[(H.clip[clip] or CLIPS[clip])[1]] or {}).state ~= "ready" then log(Four.name[id] .. ": no clips, the other spell goes on"); return nil end
    local old = take(p, Four.name[id]); local e = H.begin(p, me, Four.name[id], id, clip)
    if old and not e then call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", p, vise.joaat(CLIPS[old.clip] and CLIPS[old.clip][1] or H.clip[old.clip][1]), vise.joaat(old.clip), 0.35); call("TASK::CLEAR_PED_TASKS", "h,b,b->", p, true, false) end
    if e then e.soft = old and 0.22 or nil end; return e
end
local function wall(e: any, dx: number, dy: number, z: number, far: number): boolean
    return H.ray(e.ped, { e.px or e.x, e.py or e.y, z }, { (e.px or e.x) + dx * far, (e.py or e.y) + dy * far, z }, 1 + 2 + 16) == true
end
local function throw(e: any, me: any, v: V, why: string) e.push = v; H.release(e, why, true) end

function Four.air(p: any, me: any): boolean -- somebody Levioso or Accio holds in the air: harder still, as in Hogwarts
    local old = H.fx[p]; if not old or old.kind == "avada" or H.heightOf(old) <= 0.4 then return false end
    local dx, dy = away(me, old.ped and where(p) or at(old)); local v = PUSH * 1.28 -- 16 m/s: from there on the landing alone would kill
    if where(p) then H.play("depulso_impact", where(p)) end
    log("Depulso on someone in the air: stronger still"); throw(old, me, { dx * v * math.cos(RISE), dy * v * math.cos(RISE), v * math.sin(RISE) }, "Depulso"); return true
end
local function behind(e: any, me: any, but: any) -- the push goes on through the one it meets: who stands close behind goes down as well
    local n = 0; local ax, ay = -e.dx, -e.dy
    for _, q in ipairs(H.near(me)) do
        if n >= 3 then break end
        if q ~= but and not H.fx[q] and H.unfit(q, me) == nil then local c = where(q)
            if c and math.abs(c[3] - e.z) < 1.5 then local x, y = c[1] - e.x, c[2] - e.y; local far, side = x * ax + y * ay, x * ay - y * ax
                if far > -0.4 and far < 4 and math.abs(side) < 1.6 then n += 1; local k = 6.5 - 0.8 * math.max(far, 0); local v = { ax * k + ay * side, ay * k - ax * side, 1.8 }
                    if H.limp(q, 900, 2200) then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", q, v[1], v[2], v[3]); Fly.kicks[q] = { v = v, till = now() + 0.3 } end
                    Fly.harm("hit", q, 5, "Depulso behind a person") end end
        end
    end
    if n > 0 then log(string.format("Depulso: %d more behind them knocked down", n)) end
end
local function depulso(p: any, me: any)
    if Four.air(p, me) then return end
    local e = start(p, me, "depulso", "depulso_start"); if not e then return end
    e.ax, e.ay = -e.dx, -e.dy; e.vh, e.vz = PUSH * math.cos(RISE), PUSH * math.sin(RISE); e.px, e.py = e.x, e.y
    H.play("depulso_impact", at(e)); behind(e, me, p); e.ease = Four.quick or nil; H.stage(e, "start", "depulso_start", (e.soft or e.ease) and 0.12 or 0.08, false)
    if wall(e, e.ax, e.ay, e.z + 0.2, 0.9) then throw(e, me, { e.ax * 3, e.ay * 3, 1.5 }, "a wall right behind them") end
end
local function flying(e: any, age: number, done: boolean)
    local t = now() - e.born; H.turn(e, e.ease and 0.25 or 0.15)
    if e.stage == "start" and done then H.stage(e, "tumble", "depulso_tumble_" .. math.random(1, 2), 0.2, true) end
    local x, y, z = e.x + e.ax * e.vh * t, e.y + e.ay * e.vh * t, e.z + e.vz * t - 4.905 * t * t; local vz = e.vz - 9.81 * t
    local v = { e.ax * e.vh, e.ay * e.vh, vz }; local step = math.sqrt((x - e.px) ^ 2 + (y - e.py) ^ 2) + 0.6
    if e.ease and vz < 0 and e.stood and (H.ground(x, y, z + 0.6) or -1e9) > z - e.stood - 0.9 then throw(e, nil, v, "over to the game's fall, still in the air"); return end -- upside down on the ground is too late: the game then pushes the body out of it
    if wall(e, e.ax, e.ay, (e.pz or e.z) + 0.1, step) then throw(e, nil, v, "against something"); return end
    e.px, e.py, e.pz = x, y, z
    local g = t > 0.2 and H.ground(x, y, z + 0.6) or nil
    if g and z - g < (e.stood or 1) + 0.05 or t > 1.6 then throw(e, nil, { v[1] * 0.85, v[2] * 0.85, math.max(vz, -4) }, g and "back on the ground" or "far enough"); return end
    if not e.stood then local g0 = H.ground(e.x, e.y, e.z + 0.3); e.stood = g0 and math.clamp(e.z - g0, 0.2, 1.4) or 1 end
    H.place(e, x, y, z)
end

-- Hogwarts' flinch, then out cold: limp for 8 to 10 s, then the game lets them get up by itself
local COLD = { 8000, 10000 }
local Out: any = {} -- who lies there, and until when
local function nudge(p: any, me: any): boolean -- once more on somebody who is down: a jolt, and the time starts anew
    if not (Out[p] and now() < Out[p] and call("PED::IS_PED_RAGDOLL", "h->b", p) == true and call("ENTITY::IS_ENTITY_DEAD", "h->b", p) ~= true) then return false end
    local c = where(p); if not c then return false end; local dx, dy = away(me, c); H.play("stupefy_impact", c)
    if H.limp(p, COLD[1], COLD[2]) then Out[p] = now() + COLD[2] / 1000; call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p, dx * 2.5, dy * 2.5, 1.5) end
    log("Stupefy on somebody who is out cold: a jolt, and the time starts anew"); return true
end
local function stupefy(p: any, me: any)
    local old = H.fx[p]; if old and old.kind == "stupefy" and now() - old.t < 0.7 then H.play("stupefy_impact", at(old)); log("Stupefy again at once: the running reaction goes on"); return end
    local e = start(p, me, "stupefy", "stupefy_hitch"); if not e then return end
    H.play("stupefy_impact", at(e)); e.ease = Four.quick or nil; H.stage(e, "hitch", "stupefy_hitch", e.soft or e.ease and 0.12 or 0.08, false)
end
local function flinch(e: any, age: number, done: boolean)
    H.place(e, e.x, e.y, e.z)
    if Four.knock and age > 0.42 then local p = e.ped; local v = { -e.dx * 2.6, -e.dy * 2.6, 0.8 }; e.push = nil; H.release(e, "knocked out", true)
        if H.limp(p, COLD[1], COLD[2]) then Out[p] = now() + COLD[2] / 1000; Four.laid[p] = { till = now() + COLD[1] / 1000 - 1, at = now() + 0.4, n = 0 }; call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p, v[1], v[2], v[3]); if e.ease then Fly.kicks[p] = { v = v, till = now() + 0.4, at = now() } end; table.insert(Four.falls, { p = p, at = now(), h = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", p) }) end
        return
    end
    if done then H.release(e, "finished") end
end

local function burst(p: V, big: number) -- Hogwarts' own fire pictures, thrown outwards
    if not H.cfg.visuals then return end
    for i = 1, 9 do Fly.puff("ball", { p[1] + rnd(-0.2, 0.2), p[2] + rnd(-0.2, 0.2), p[3] + rnd(-0.2, 0.3) }, { rnd(-3, 3) * big, rnd(-3, 3) * big, rnd(-0.5, 3) * big }, rnd(0.35, 0.65), 0.5 * big, rnd(1.0, 1.7) * big, 0.8, { drag = 4, rise = 0.8 }) end
    for _ = 1, 5 do Fly.puff("haze", { p[1] + rnd(-0.4, 0.4), p[2] + rnd(-0.4, 0.4), p[3] + rnd(0, 0.5) }, { rnd(-1, 1), rnd(-1, 1), rnd(0.5, 1.5) }, rnd(1.0, 1.9), 0.7 * big, rnd(1.5, 2.3) * big, 0.38, { drag = 2.5, rise = 0.5, tint = { 0.16, 0.14, 0.13 }, old = -0.12 }) end
    for _ = 1, 26 do Fly.spark(p, { rnd(-7, 7), rnd(-7, 7), rnd(-1, 8) }, rnd(0.4, 1.0), nil, Fly.mix(LOOK.confringo.col, LOOK.confringo.core, math.random())) end
end
local function beside(p: V, me: any, but: any) -- Hogwarts: everyone within 1.5 m is thrown too
    local n = 0
    for _, q in ipairs(H.near(me)) do
        if n >= 4 then break end
        if q ~= but and not H.fx[q] and H.unfit(q, me) == nil then local c = where(q); local d: any = c and { c[1] - p[1], c[2] - p[2], c[3] - p[3] }
            if d and size(d) < 1.5 then n += 1; local w = math.max(0.3, math.sqrt(d[1] * d[1] + d[2] * d[2])); local v = { d[1] / w * BLOW, d[2] / w * BLOW, 2.2 }
                if H.limp(q, 900, 2500) then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", q, v[1], v[2], v[3]); Fly.kicks[q] = { v = v, till = now() + 0.4 }; Fly.down.watch(q, "Confringo", false, v, 0.9) end
                Fly.harm("hit", q, 20, "Confringo beside a person", { fire = true }) end
        end
    end
    if n > 0 then log(string.format("Confringo: %d more beside them thrown", n)) end
end
local function confringo(p: any, me: any)
    local e = start(p, me, "confringo", "confringo_down_back"); if not e then return end
    local fx, fy = -math.sin(e.h0), math.cos(e.h0); local front = fx * e.dx + fy * e.dy >= 0 -- hit from the front: onto the back
    e.ax, e.ay = -e.dx, -e.dy; e.px, e.py = e.x, e.y; if not front then e.dx, e.dy = -e.dx, -e.dy end
    local clip = front and "confringo_down_back" or "confringo_down_front"; e.high = HIGH[clip]
    H.play("confringo_impact", at(e)); H.stage(e, "thrown", clip, e.soft and 0.12 or 0.08, false)
    Fly.harm("hit", p, 20, "Confringo on a person", { fire = true }); H.burn(p, 0.9, at(e), "Confringo"); burst({ e.x, e.y, e.z + 0.2 }, 1); beside(at(e), me, p)
end
local function blown(e: any, age: number)
    H.turn(e, 0.12); local t = age; local h = e.high; local i = math.min(t / 0.1, #h - 1.001); local n = math.floor(i); local a, b = h[n + 1], h[n + 2]; local up = a + (b - a) * (i - n)
    local x, y = e.x + e.ax * BLOW * t, e.y + e.ay * BLOW * t; local v = { e.ax * BLOW, e.ay * BLOW, math.clamp((b - a) / 0.1, -4, 4) }
    if wall(e, e.ax, e.ay, e.z + up + 0.1, math.sqrt((x - e.px) ^ 2 + (y - e.py) ^ 2) + 0.6) then throw(e, nil, v, "against something"); return end
    if t >= h.limp then throw(e, nil, v, "limp where Hogwarts lets go"); return end
    e.px, e.py = x, y; H.place(e, x, y, e.z + up)
end

-- the weapon: this call was never tried in the game. Noted before and after, asked once per person, and never again once it fails
local Drop: any = { list = {}, bad = nil, told = 0 }
local NONE: { [number]: boolean } = {}
local function armed(p: any): any
    local w = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", p); return type(w) == "number" and w ~= 0 and not NONE[w] and w or nil
end
function Drop.ask(p: any, w: number)
    if Drop.bad then return end
    if Drop.told < 6 then log(string.format("Expelliarmus: asking the game to drop weapon %08X", w)) end
    local ok, r = pcall(vise.native.call, "WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", p, false, 0, false, false)
    if not ok then Drop.bad = tostring(r); log("Expelliarmus: the call to drop a weapon fails (" .. Drop.bad .. "): only the stumble from here on"); return end
    table.insert(Drop.list, { p = p, w = w, at = now() + 0.4, n = 1 })
end
function Drop.tick()
    for i = #Drop.list, 1, -1 do local q = Drop.list[i]
        if now() >= q.at then
            local there = call("ENTITY::DOES_ENTITY_EXIST", "h->b", q.p) == true; local gone = there and armed(q.p) ~= q.w
            if there and not gone and q.n == 1 and call("ENTITY::IS_ENTITY_DEAD", "h->b", q.p) ~= true then q.n = 2; q.at = now() + 0.4
                local ok = pcall(vise.native.call, "WEAPON::SET_PED_DROPS_INVENTORY_WEAPON", "h,u32->", q.p, q.w); if not ok then table.remove(Drop.list, i) end
            else table.remove(Drop.list, i); Drop.told += 1; if there and Drop.told <= 6 then log(string.format("Expelliarmus: the weapon is %s (%s)", gone and "out of the hand" or "STILL in the hand", q.n == 1 and "first call" or "second call")) end end
        end
    end
end
local function expelliarmus(p: any, me: any)
    local w = armed(p); local clip = w and "expelliarmus_disarmed" or "expelliarmus_stumble"
    local e = start(p, me, "expelliarmus", clip); if not e then return end
    e.back = FLAT[clip]; e.dx, e.dy = -e.dx, -e.dy; local why; e.zs, e.far, why = H.pathFor(p, e.x, e.y, e.z, e.dx, e.dy, e.back[#e.back], true); e.dx, e.dy = -e.dx, -e.dy
    log(string.format("Expelliarmus: %s, %.1f m back (%s)", w and "armed" or "no weapon in the hand", e.far, why))
    H.play("expelliarmus_impact", at(e)); H.stage(e, "back", clip, e.soft or 0.12, false); if w then Drop.ask(p, w) end
end
local function reeling(e: any, age: number, done: boolean)
    H.turn(e, 0.2); local i = math.min(age / 0.1, #e.back - 1.001); local n = math.floor(i); local a, b = e.back[n + 1], e.back[n + 2]
    e.dx, e.dy = -e.dx, -e.dy; H.along(e, math.min(a + (b - a) * (i - n), e.far)); e.dx, e.dy = -e.dx, -e.dy
    if done then H.release(e, "finished") end
end

-- the clip did not start, not even at the second try. In the first run somebody running away then slid 2.8 m on their feet; now they stumble and go down by the game's own physics
Four.falls = {}
function Four.unplayed(e: any)
    local k = e.kind == "depulso" and PUSH * math.cos(RISE) or e.kind == "expelliarmus" and 3.2 or 2.6; local p = e.ped
    log(string.format("%s: %s does not play (running %s, fleeing %s): the game's own fall instead", e.name, tostring(e.clip), tostring(H.speedOf(p) and size(H.speedOf(p)) > 2), tostring(call("PED::IS_PED_FLEEING", "h->b", p))))
    e.push = nil; H.release(e, "the clip does not play", true); if H.limp(p, 900, 2200) then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p, -e.dx * k, -e.dy * k, e.kind == "depulso" and PUSH * math.sin(RISE) or 0.6) end
end

-- ---- somebody who already lies there: no clip, or they would jump to their feet for it; the game's own physics moves them
function Four.lies(p: any, why: string, id: string): boolean
    return Four.is[id] == true and why == "already down or swimming" and call("PED::IS_PED_SWIMMING", "h->b", p) ~= true and not H.fx[p]
end
function Four.lying(p: any, me: any, id: string): boolean -- true: done here
    local b = H.fx[p]; if b and b.kind == "petrificus" and b.fell and now() - b.fell > 0.4 then b.push = { 0, 0, 0 }; H.release(b, Four.name[id], true); Four.flat[p] = now() + 0.5 end -- stiff on their back: no other spell stands them up again first
    if H.fx[p] or call("PED::IS_PED_RAGDOLL", "h->b", p) ~= true and now() > (Four.flat[p] or 0) or call("ENTITY::IS_ENTITY_DEAD", "h->b", p) == true then return false end
    if id == "stupefy" and nudge(p, me) then return true end
    local c = where(p); if not c then return true end; local dx, dy = away(me, c)
    local k, up, least, most = 1.5, 0.8, 900, 2200
    if id == "depulso" then k, up = PUSH * math.cos(RISE), PUSH * math.sin(RISE) elseif id == "confringo" then k, up = BLOW, 2.2 elseif id == "stupefy" then k, up, least, most = 2.5, 1.5, Four.knock and COLD[1] or 900, Four.knock and COLD[2] or 2200 end
    if Four.more[id] then Four.more[id].lying(id, p, me, c, dx, dy); log(Four.name[id] .. " on somebody lying there: the game's own fall goes on"); return true end
    H.play(id .. "_impact", c)
    if H.limp(p, least, most) then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p, dx * k, dy * k, up); if id == "stupefy" and Four.knock then Out[p] = now() + most / 1000 end end
    if id == "confringo" then Fly.harm("hit", p, 20, "Confringo on a person", { fire = true }); H.burn(p, 0.9, c, "Confringo"); burst({ c[1], c[2], c[3] + 0.2 }, 1); beside(c, me, p) end
    log(Four.name[id] .. " on somebody lying there: the game's own fall goes on"); return true
end

-- ---- you: no wand in the hand while you are thrown about, falling or getting up ----
local Me: any = { till = 0 }
function Four.down(ped: any): boolean
    local why = call("PED::IS_PED_RAGDOLL", "h->b", ped) == true and "limp" or call("TASK::IS_PED_GETTING_UP", "h->b", ped) == true and "getting up" or nil
    if not why and call("PED::IS_PED_FALLING", "h->b", ped) == true then Me.fall = Me.fall or now(); if now() - Me.fall > 0.4 then why = "falling" end elseif not why then Me.fall = nil end
    if why then if not Me.on then Me.on = now(); log("no wand for now: you are " .. why) end; Me.till = now() + 0.5; return true end
    if now() < Me.till then return true end
    if Me.on then log(string.format("on your feet again after %.1f s", now() - Me.on)); Me.on = nil end
    return false
end
function Four.bare(ped: any, on: boolean) -- the plain flashlight is hidden for as long
    if on then if not Me.bare or now() >= Me.again then Me.bare = ped; Me.again = now() + 0.25; call("WEAPON::SET_PED_CURRENT_WEAPON_VISIBLE", "h,b,b,b->", ped, false, false, false) end
    elseif Me.bare then local p = Me.bare; Me.bare = nil; if call("ENTITY::DOES_ENTITY_EXIST", "h->b", p) == true then call("WEAPON::SET_PED_CURRENT_WEAPON_VISIBLE", "h,b,b,b->", p, true, false, false) end end
end

-- ---- vehicles, things, the world ----
local CARPUSH = { depulso = 14, stupefy = 1.0, confringo = 5, expelliarmus = 2.2 }
local THING = { depulso = 20, stupefy = 4, confringo = 18, expelliarmus = 8 }
local function boom(me: any, p: V, car: boolean): boolean H.boom.who = "Confringo"; local ok = H.boom.at_(me, p, car); H.boom.who = nil; return ok end
local function vehicle(id: string, v: any, me: any)
    local name = Four.name[id]; local why = H.unfitCar(v, me, id); if why then log(name .. " missed the vehicle: " .. why); return end
    if H.cars[v] then CAR.release(H.cars[v], name) end
    local c = where(v); if not c then return end; local spot = Fly.meet and Fly.meet(me, v) or { c[1], c[2], c[3] + 0.4 }
    local dx, dy = away(me, c); local m = H.massOf(v); local k = math.clamp(math.sqrt(1500 / m), id == "depulso" and 0.45 or 0.35, 1.25); local w = CARPUSH[id] * k; local old = H.speedOf(v)
    local bang = id == "confringo" and boom(me, spot, false)
    local vx, vy = old[1] + dx * w, old[2] + dy * w; local most = math.max(1, math.sqrt(vx * vx + vy * vy) / math.max(25, size(old)))
    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, vx / most, vy / most, old[3] + (id == "stupefy" and 0 or 0.16 * w))
    if id ~= "stupefy" then call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", v, -dy * 0.09 * w, dx * 0.09 * w, 0.05 * w) end
    if id == "confringo" then H.play("confringo_impact", c); burst(spot, 1.3); Fly.stick(v, spot, 7); CAR.wear(v, 0.5, 0.45); if not bang then for i = 0, 7 do call("VEHICLE::SMASH_VEHICLE_WINDOW", "h,i32->", v, i) end end
    else H.play(id .. (id == "stupefy" and "_surface" or "_impact"), c) end
    if id == "depulso" or id == "confringo" then Fly.down.watch(v, name, true, { vx / most, vy / most, 0 }, H.half(v)); Fly.harm("case", name .. " on a vehicle", v) end
    CAR.blame(v, name .. " on a driver"); log(string.format("%s hits a vehicle: %.0f kg, pushed with %.1f m/s", name, m, w))
end
-- something else was in the way or was meant: b = { p, d, n, h }; why: left alone, fast: held fast by the game. Answers whether it took the spell
function Four.meets(id: string, me: any, p: V, b: any, h: any, why: any, fast: any): boolean
    if Four.more[id] then return Four.more[id].meets(id, me, p, b, h, why, fast) end
    local took = h ~= nil and not why
    if id == "confringo" then local free = h == nil or took -- nothing explodes on what belongs to a mission
        H.play("confringo_surface", p); burst(p, 1.2); if free then H.crack(me, p, b.d) end
        if not (free and boom(me, p, false)) and H.cfg.visuals then Fly.once("dust", p, 0.5) end
        beside(p, me, nil); if took then Fly.alight(h) end
    else
        H.play(id .. "_surface", p); if id == "depulso" and H.cfg.visuals then Fly.once("dust", p, 0.4) end
        if took and id == "depulso" then H.crack(me, p, b.d) end
    end
    if took and not fast and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true then H.shove(h, Four.name[id], b.d, THING[id]) end
    return took
end
function Four.spent(id: string, p: V) if id == "confringo" or id == "expelliarmus" or Four.more[id] and Four.more[id].fizzles[id] then H.play(id .. "_fizzle", p) end end

-- ---- pictures ----
local function pic(name: string, p: V, wide: number, c: V, a: number, tall: number?) if Fly.sheets.at[name] then Fly.pic(name, p, wide, c, a, tall) end end
local function flash(p: V, l: any, t: number, wide: number, long: number)
    local q = t / long; if q >= 1 then return end
    Fly.pic("glow", p, wide * (0.6 + 0.4 * math.sqrt(q)), l.col, (1 - q) ^ 1.5); if q < 0.45 then Fly.pic("flare", p, wide * 0.4, { 1, 1, 1 }, (1 - q / 0.45) * 0.9) end
end
local TAIL = { depulso = 7, stupefy = 5, confringo = 6, expelliarmus = 7 }
local function bolt(id: string) return function(s: any, l: any, d: number, len: number, f: V, r: V, u: V, t: number)
    local head, tail = Fly.mix(s.from, s.to, d / len), Fly.mix(s.from, s.to, math.max(0, d - TAIL[id]) / len); local fade = s.fade; local long = math.min(d, TAIL[id])
    Fly.beam(tail, head, id == "depulso" and 0.42 or 0.32, l.col, 0.6 * fade)
    Fly.line({ tail, head }, id == "stupefy" and 0.10 or 0.14, l.col, l.core, 0.9 * fade, 0.1, 1)
    if long > 0.4 then
        for k = 1, id == "confringo" and 1 or 2 do -- the threads round it: Hogwarts' trails twist (Depulso), fork (Stupefy) or arc (Expelliarmus)
            local ps = {}; for i = 0, 9 do local q = i / 9; local w, x
                if id == "stupefy" then w = 0.16 * (1 - q) + 0.03; x = Fly.bolt[(math.floor(t * 30) * 5 + i * 3 + k * 17) % #Fly.bolt + 1] * 4 + k * 3.14 else w = 0.13 * math.sin(math.pi * q) + 0.02; x = q * long * 1.6 - t * 14 + k * 3.14 end
                ps[i + 1] = add(add(Fly.mix(tail, head, q), r, math.cos(x) * w), u, math.sin(x) * w) end
            Fly.line(ps, 0.045, l.col, l.core, 0.75 * fade, 0.2, 1)
        end
    end
    if fade > 0.3 then
        Fly.trail(s, tail, head, l, id == "confringo" and 26 or 42, 0.8)
        if id == "confringo" and now() >= (s.fireAt or 0) and d < len then s.fireAt = now() + 0.012; Fly.puff("ball", { head[1], head[2], head[3] }, { f[1] * 6 + rnd(-0.4, 0.4), f[2] * 6 + rnd(-0.4, 0.4), f[3] * 6 + rnd(-0.2, 0.6) }, rnd(0.18, 0.32), 0.38, rnd(0.45, 0.7), 0.85) end
    end
    if t < s.need then
        if id == "depulso" then pic("f_caustic", head, 0.75, l.col, 0.8) elseif id == "stupefy" then pic("f_streak", head, 1.5, l.col, 0.8, 0.25) elseif id == "expelliarmus" then pic("f_core", head, 0.6, l.col, 0.7) end
    end
end end
local LAND: { [string]: any } = {}
-- The overlay lies on top of everything, so a flash as wide as in Hogwarts covered you, too, when it landed a few metres away: that looked as if it went off right in front of you.
-- From 9 m on nothing changes; nearer it shrinks with the distance. Only the four new spells: the first four keep the look that was approved
function Four.near(s: any, me: any): number
    if not LAND[s.id] then return 1 end
    if not s.close then local m = where(me); s.close = m and math.clamp(size({ s.to[1] - m[1], s.to[2] - m[2], s.to[3] - m[3] }) / 9, 0.38, 1) or 1 end
    return s.close
end
function LAND.depulso(s: any, l: any, a: number)
    if not s.lit then s.lit = true; Fly.jolt(s.to, 0.14); H.play("depulso_area", s.to, 0.7); H.play("thud_vehicle", s.to, 0.75) -- Hogwarts' own wide blow and a deep thump under it
        if H.cfg.visuals then local low = { s.to[1], s.to[2], s.to[3] - 0.9 }; Fly.once("dust", low, 0.9); Fly.gta("depulsowash", "wash", low, 0.55, nil, nil, 0.35) end
        for i = 1, 24 do Fly.spark(s.to, { rnd(-5, 5), rnd(-5, 5), rnd(-1, 5) }, rnd(0.3, 0.8), nil, Fly.mix(l.col, l.core, math.random())) end end
    if a < 0.36 then local q = a / 0.36; Fly.ring({ s.to[1], s.to[2], s.to[3] - 0.7 }, 0.5 + 5.5 * math.sqrt(q), 0, math.pi / 2, 0, l, 0.85 * (1 - q)) end -- the shockwave over the ground
    flash(s.to, l, a, 4.6, 0.4); pic("f_core", s.to, 1.9, l.core, 1 - a / 0.16); pic("f_web", s.to, 0.9 + 3.2 * a, l.col, 0.9 * (1 - a / 0.45))
    pic("f_wisp1", s.to, 1.0 + 1.8 * a, l.col, 0.75 * (1 - a / 0.7)); if a > 0.08 then pic("f_wisp2", s.to, 1.0 + 2.6 * a, l.col, 0.6 * (1 - a / 0.8)) end; pic("f_ring", s.to, 0.8 + 9 * a, l.col, 0.55 * (1 - a / 0.32))
end
function LAND.stupefy(s: any, l: any, a: number)
    if not s.lit then s.lit = true; for i = 1, 16 do Fly.spark(s.to, { rnd(-4, 4), rnd(-4, 4), rnd(-1, 4) }, rnd(0.25, 0.6), nil, Fly.mix(l.col, l.core, math.random())) end end
    flash(s.to, l, a, 3.2, 0.3); pic("f_streak", s.to, 3.2, l.col, 1 - a / 0.14, 0.25); pic("f_ring", s.to, 0.5 + 6.5 * a, l.col, 0.9 * (1 - a / 0.34)); pic("f_crack", s.to, 1.4 + 2.2 * a, l.col, 1 - a / 0.45); pic("f_threads", s.to, 1.6 + 2.2 * a, l.col, 0.85 * (1 - a / 0.65))
end
function LAND.confringo(s: any, l: any, a: number)
    if not s.lit then s.lit = true; Fly.jolt(s.to, 0.14) end
    flash(s.to, l, a, 6.0, 0.45); pic("f_core", s.to, 2.4, l.core, 1 - a / 0.14); pic("f_ring", s.to, 0.9 + 11 * a, l.col, 0.6 * (1 - a / 0.3)); pic("f_burst", s.to, 1.4 + 3.4 * a, l.col, 0.7 * (1 - a / 0.3))
end
function LAND.expelliarmus(s: any, l: any, a: number)
    if not s.lit then s.lit = true; Fly.jolt(s.to, 0.07); for i = 1, 22 do Fly.spark(s.to, { rnd(-4, 4), rnd(-4, 4), rnd(-0.5, 5) }, rnd(0.3, 0.9), nil, Fly.mix(l.col, l.core, math.random())) end end
    flash(s.to, l, a, 3.8, 0.35); pic("f_core", s.to, 1.7, l.core, 1 - a / 0.16); pic("f_ring", s.to, 0.6 + 7 * a, l.col, 0.55 * (1 - a / 0.32)); pic("f_burst", s.to, 1.1 + 3.6 * a, l.col, 0.5 * (1 - a / 0.3)); pic("f_cloud", s.to, 1.0 + 3.4 * a, l.col, 0.3 * (1 - a / 0.65)); pic("f_web", s.to, 1.3 + 2.6 * a, l.core, 0.6 * (1 - a / 0.5))
end
local function land(id: string) return function(s: any, l: any, a: number): boolean
    if a >= 0.8 then return false end
    if s.seen then LAND[id](s, l, a) end
    Fly.shine(s.to, id, id == "confringo" and 12 or 8, (id == "confringo" and 18 or 11) * math.max(0, 1 - a / 0.5)); return true
end end

-- ---- choosing quickly while aiming: one notch of the mouse wheel, or a tap left or right on the D-pad or the arrow keys ----
-- The wheel comes as one of two pairs of game actions. TrueKeys sends the scope zoom while the right button is down. Without it VODKA sends next / previous weapon,
-- which would put the wand away: so that pair is read first and then switched off, for this frame only. If the game does not show it to a script, the wheel does nothing while aiming.
local Wheel: any = { was = {}, at = -9, dir = 0, till = -9, kept = 0, seen = { -9, -9 }, lines = 0, asked = -9, aim = -9 }
local PAIRS: any, TAP: any = nil, nil
local TAPFOR = 0.25 -- s; a longer press belongs to GTA or to another mod
local function off(list) for _, h in ipairs(list) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end end
-- In the first run only some notches counted. Two reasons in v0.22.0: an action switched off in one frame can still read as "not pressed" in the next, and two quick notches without a gap were one.
-- So: switch the pair on again, read it in three ways, count every beginning, switch it off
local function wheelTurned(): number -- how many spells further: 1 per notch down, -1 per notch up
    if not PAIRS then
        PAIRS = {}; for i, n in ipairs({ "SNIPER_ZOOM_OUT_SECONDARY", "SNIPER_ZOOM_IN_SECONDARY", "NEXT_WEAPON", "PREV_WEAPON" }) do PAIRS[i] = vise.joaat("INPUT_" .. n) end
    end
    local t, sum = now(), 0
    for i, h in ipairs(PAIRS) do
        local w = Wheel.was[i] or { on = false, at = -9, up = -9 }; Wheel.was[i] = w
        local on = call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, h) == true; local fresh = call("PAD::IS_CONTROL_JUST_PRESSED", "i32,u32->b", 0, h) == true
        local left = not on and not fresh and call("PAD::IS_CONTROL_JUST_RELEASED", "i32,u32->b", 0, h) == true
        local how = on and not w.on and "pressed" or fresh and t - w.at > 0.04 and "pressed anew" or left and t - w.up > 0.2 and t - w.at > 0.2 and "let go" or nil
        if on or fresh or left then w.up = t end; w.on = on
        if how then local pair = i > 2 and 2 or 1
            if t - Wheel.seen[3 - pair] < 0.3 then how = nil else Wheel.seen[pair] = t; w.at = t end -- TrueKeys and VODKA may both report the same notch
            if how then sum += i % 2 == 1 and 1 or -1; Wheel.how = how
                if not Wheel.told then Wheel.told = true; log("the mouse wheel is read through " .. (i > 2 and "VODKA's weapon change, which is off while you aim" or "TrueKeys' zoom")) end
                if i > 2 then Wheel.dir = sum > 0 and 1 or -1; Wheel.till = t + 0.12 end
            end
        end
    end
    off({ PAIRS[3], PAIRS[4] }); return sum
end
function Four.notch(): number Wheel.asked = now(); return now() < Wheel.till and Wheel.dir or 0 end -- for the distance of what a spell holds
local press: any = {}
local function tapped(menu: any): number
    if not TAP then
        TAP = {}; for _, n in ipairs({ "OPEN_PHOTO_MODE", "SHOW_SWITCH_CHARACTER", "TAG_TARGET", "SWITCH_FIRING_MODE", "WEAPON_SPECIAL_TWO", "QUICK_USE_ITEM", "OPEN_POCKET_MENU", "ITEM_HAND_SWAP", "PLAYER_MENU", "QUICK_USE_ITEM_ALT", "WEAPON_SPECIAL_THREE", "ON_FOOT_NEXT_RADIO", "ON_FOOT_RADIO_ON_OFF" }) do table.insert(TAP, vise.joaat("INPUT_" .. n)) end
    end
    local r, long, any = 0, false, false
    for id, d in pairs({ after = 1, before = -1 }) do
        if menu.down(id) then press[id] = press[id] or now(); any = true; if now() - press[id] > TAPFOR then long = true end
        elseif press[id] then if press[id] > 0 and now() - press[id] <= TAPFOR + 0.02 then r = d end; press[id] = nil
        elseif menu.hit(id) then r = d end -- shorter than one frame
    end
    local kind = vise.input.pad_connected() and vise.input.pad_type() or "none" -- "generic" is VODKA's keyboard: there E would lose its use
    if not long and (any or r ~= 0 or kind ~= "none" and kind ~= "generic") then off(TAP) end
    return r
end
function Four.turned(aiming: boolean, away: boolean, busy: boolean, menu: any): number -- how many spells further, or back; away: a menu or the weapon wheel is open
    local t = now(); if aiming then Wheel.aim = t end
    if away or not (busy or t - Wheel.aim < 0.35) then -- a short look away from aiming, as between two shots, does not count
        Wheel.was = {}; Wheel.kept = 0; for id in pairs({ after = 1, before = 1 }) do press[id] = menu.down(id) and -9 or nil end; return 0 -- a press that began before does not count
    end
    local fresh = Wheel.idle ~= nil and t - Wheel.idle > 0.3; Wheel.idle = t
    for _, h in ipairs(PAIRS or {}) do call("PAD::ENABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end
    local w, b = wheelTurned(), tapped(menu); if fresh then w = 0 end -- one that was already turning
    local holds = t - Wheel.asked < 0.15
    if w ~= 0 then Wheel.kept = holds and 0 or math.clamp(Wheel.kept + w, -4, 4)
        if Wheel.lines < 40 then Wheel.lines += 1; log(string.format("wheel notch %d: %s (%s), %s", Wheel.lines, w > 0 and "next" or "before", Wheel.how, holds and "for the distance" or busy and "kept until the cast is out" or "used")) end
    end
    if busy then if holds then Wheel.kept = 0 end; return 0 end
    local by = Wheel.kept; Wheel.kept = 0; return by ~= 0 and by or b
end

Four.laid = {} -- the game now and then lets somebody up after 3 s who was sitting or leaning: asked again, so they stay down as long as the others
function Four.stay()
    local t = now()
    for p, l in pairs(Four.laid) do if t >= l.at then l.at = t + 0.2
        if t > l.till or H.fx[p] or l.n >= 4 or call("ENTITY::DOES_ENTITY_EXIST", "h->b", p) ~= true or call("ENTITY::IS_ENTITY_DEAD", "h->b", p) == true then Four.laid[p] = nil
        elseif call("PED::IS_PED_RAGDOLL", "h->b", p) ~= true then
            l.n += 1; local left = math.max(1500, math.floor((l.till - t) * 1000)); log(string.format("Stupefy: up again %.1f s too early, put back down (%s)", l.till - t, H.limp(p, left, left + 2000) and "taken" or "refused"))
        end end end
end
function Four.tick()
    if Four.cars then Four.cars.tick() end; if Four.late then Four.late.tick(Fly.me) end; if Four.curse then Four.curse.tick(Fly.me) end; if Four.combo then Four.combo.tick() end; if Four.lock then Four.lock.tick(Fly.me) end; Four.stay()
    if #Drop.list > 0 then Drop.tick() end
    local f = Four.falls[1]; if f and now() - f.at > 2.5 then table.remove(Four.falls, 1) -- for the log: do they lie there, and did the fall hurt
        if call("ENTITY::DOES_ENTITY_EXIST", "h->b", f.p) == true then log(string.format("Stupefy, 2.5 s later: %s, health %s to %s", call("ENTITY::IS_ENTITY_DEAD", "h->b", f.p) == true and "DEAD" or call("PED::IS_PED_RAGDOLL", "h->b", f.p) == true and "out cold" or "already up", tostring(f.h), tostring(call("ENTITY::GET_ENTITY_HEALTH", "h->i32", f.p)))) end
        for p, till in pairs(Out) do if now() > till then Out[p] = nil end end
    end
end
function Four.clear() if Four.cars then Four.cars.clear() end; if Four.late then Four.late.clear() end; if Four.curse then Four.curse.clear() end; if Four.combo then Four.combo.clear() end; if Four.lock then Four.lock.clear() end; table.clear(Drop.list); table.clear(Four.falls); table.clear(Four.laid); table.clear(Four.flat); table.clear(Out) end
function Four.setup(h: any)
    H = h; Fly, call, log, now, HIT, TICK, CAR = h.fly, h.call, h.log, h.now, h.hit, h.tick, h.car
    for _, n in ipairs({ "weaponspec_unarmed_default", "weapon_unarmed" }) do NONE[vise.joaat(n)] = true end
    for k, v in pairs(CLIPS) do h.clip[k] = v; h.dict[v[1]] = h.dict[v[1]] or {} end
    CAR.lies = Four.lies
    for id, f in pairs({ depulso = depulso, stupefy = stupefy, confringo = confringo, expelliarmus = expelliarmus }) do HIT[id] = function(p: any, me: any) if not Four.lying(p, me, id) then f(p, me) end end end
    TICK.depulso, TICK.stupefy, TICK.confringo, TICK.expelliarmus = flying, flinch, blown, reeling
    for _, id in ipairs({ "depulso", "stupefy", "confringo", "expelliarmus" }) do
        Fly.look[id] = LOOK[id]; Fly.draw[id] = bolt(id); Fly.land[id] = land(id); CAR[id] = function(v: any, me: any) vehicle(id, v, me) end
        table.insert(h.spells, { name = Four.name[id], id = id, range = id == "stupefy" and 40 or 35, breaks = true, mild = id ~= "confringo" })
    end
    local ok, m = pcall(require, "wand_cars"); local fine, e = ok, m; if ok then m.burst = burst; fine, e = pcall(m.setup, h) end -- what else the spells do to vehicles
    if fine then Four.cars = m else log("no more than the push for vehicles: " .. tostring(e)) end
    ok, m = pcall(require, "wand_more"); fine, e = ok, m; local had = #h.spells -- Glacius, Bombarda, Descendo, Flipendo
    if ok then fine, e = pcall(m.setup, h, Four, { start = start, flying = flying, bolt = bolt, landed = land, land = LAND, tail = TAIL, flash = flash, pic = pic }) end
    if fine then Four.late = m else for i = #h.spells, had + 1, -1 do h.spells[i] = nil end; table.clear(Four.more); log("only the first eight spells: " .. tostring(e)) end
    if Four.late then ok, m = pcall(require, "wand_curse"); fine, e = ok, m; had = #h.spells -- Petrificus Totalus, Arresto Momentum, Crucio, Imperio
        if ok then fine, e = pcall(m.setup, h, Four, { start = start, bolt = bolt, landed = land, land = LAND, tail = TAIL, flash = flash, pic = pic }) end
        if fine then Four.curse = m else for i = #h.spells, had + 1, -1 do local id = h.spells[i].id; h.spells[i] = nil; Four.more[id] = nil; Four.is[id] = nil end; log("only the first twelve spells: " .. tostring(e)) end end
    ok, m = pcall(require, "wand_combo"); fine, e = ok, m; if ok then fine, e = pcall(m.setup, h, Four) end; if fine then Four.combo = m else log("no combos: " .. tostring(e)) end
    ok, m = pcall(require, "wand_lock"); fine, e = ok, m; if ok then fine, e = pcall(m.setup, h, Four) end; if fine then Four.lock = m else Fly.lock = nil; log("no lock-on: " .. tostring(e)) end
end
return Four
