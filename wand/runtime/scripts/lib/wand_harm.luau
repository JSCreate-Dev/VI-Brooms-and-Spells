--!strict
-- What a spell does to somebody's health, done the way GTA does it for its own weapons: you are the attacker and a real weapon is named.
-- Whether it is a crime, who saw it, who calls and how many stars follow is all GTA's own. Nothing here reports a crime or touches the wanted level; it is only read, for the log.
-- Three ways to hurt, tried in this order: PED::APPLY_DAMAGE_TO_PED with a weapon, a real bullet from right in front of the person, and the plain health value.
local Harm = { way = "damage", bullets = true, swaps = 0, dry = 0 }
local call: any, log: any, now: any, nearby: any, clear: any
local GUN, FIRE = 0, 0xDF8E89EB -- weaponspec_pistol_service_default; WEAPON_FIRE
local WAIT, LATER = 0.15, 8 -- s until the health is read again, so nobody is hit twice; s until the wanted level is read
local open: { any } = {} -- hurt just now, health not read yet
local cases: { any } = {} -- waiting for the line in the log
local soon: { any } = {}
local seen: { score: any, level: any, at: number, told: number } = { score = nil, level = nil, at = 0, told = -99 }
local last = { text = "no spell yet", at = -99 }

function Harm.setup(t: any) call, log, now, nearby, clear = t.call, t.log, t.now, t.nearby, t.clear; GUN = t.joaat("weaponspec_pistol_service_default") end
local function here(p: any): boolean return call("ENTITY::DOES_ENTITY_EXIST", "h->b", p) == true end
local function dead(p: any): boolean return call("ENTITY::IS_ENTITY_DEAD", "h->b", p) == true end
local function health(p: any): number return call("ENTITY::GET_ENTITY_HEALTH", "h->i32", p) or 0 end
local function spot(p: any): any local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true); return x and { x, y, z } or nil end
local function allowed(p: any, me: any): boolean -- never you, another player, or anybody of a mission, a companion or a script
    return p ~= nil and p ~= me and here(p) and not dead(me) and call("PED::IS_PED_A_PLAYER", "h->b", p) == false and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", p) == false
end
local function law(me: any): (any, any) return call("LAW::GET_WANTED_SCORE", "h->i32", me), call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me) end
local function flags(me: any): string
    return string.format("max level %s, wanted level disabled %s, witnesses allowed %s, active %s", tostring(call("PLAYER::GET_MAX_WANTED_LEVEL", "->i32")), tostring(call("PLAYER::_IS_WANTED_LEVEL_DISABLED", "h->b", me)),
        tostring(call("LAW::_ARE_WITNESSES_ENABLED_FOR_PED", "h->b", me)), tostring(call("LAW::ARE_WITNESSES_ACTIVE", "h->b", me)))
end
local function eyes(p: any, me: any): number -- how many people within 40 m see you, at most eight are asked
    local c, n, asked = spot(me), 0, 0; if not c then return 0 end
    for _, o in ipairs(nearby(me)) do
        if asked >= 8 then break end
        local q = o ~= p and o ~= me and spot(o) or nil
        if q and (q[1] - c[1]) ^ 2 + (q[2] - c[2]) ^ 2 < 1600 and not dead(o) then asked += 1; if call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,b,b->b", o, me, true, false) == true then n += 1 end end
    end
    return n
end

local function shoot(q: any): boolean -- from half a metre in front of the chest, on your side, and only with nothing in between
    if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", q.p, false, false, false) == true then return false end
    local a, b = spot(q.me), spot(q.p); if not a or not b then return false end
    local dx, dy = a[1] - b[1], a[2] - b[2]; local l = math.sqrt(dx * dx + dy * dy); if l < 1.2 then return false end
    local z = b[3] + 0.3; local from = { b[1] + dx / l * 0.55, b[2] + dy / l * 0.55, z }; if not clear(q.p, from, { b[1], b[2], z }) then return false end
    call("MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS", "v3,v3,i32,b,u32,h,b,f32,b->", from[1], from[2], z, b[1] - dx / l * 0.1, b[2] - dy / l * 0.1, z, q.amount, true, GUN, q.me, false, -1, false)
    return true
end
local ORDER = { damage = { "damage", "health" }, bullet = { "bullet", "damage", "health" } }
local function try(q: any)
    q.n += 1; local how = ORDER[q.way][q.n]; if how == "bullet" and not shoot(q) then q.n += 1; how = "damage" end
    q.how = how
    if how == "damage" then call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", q.p, q.amount, 0, q.me, true, q.weapon)
    elseif how == "health" then call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", q.p, math.max(0, q.h0 - q.amount), q.me, false, false) end
    q.at = now() + WAIT
end
-- amount: points of health (a person has about 200, and dies at 100). o: kill, fire, quiet (no line), done(died)
function Harm.hit(me: any, p: any, amount: number, name: string, o: any?)
    o = o or {}; if not call or not allowed(p, me) or dead(p) then return false end
    for _, q in ipairs(open) do if q.p == p then if o.kill and not q.kill then q.next = { me, p, amount, name, o } end; return true end end -- the hit before is not read yet
    local score, level = law(me)
    local q = { me = me, p = p, h0 = health(p), amount = o.kill and 10000 or math.floor(amount), name = name, kill = o.kill == true, weapon = o.fire and FIRE or GUN, quiet = o.quiet, done = o.done, n = 0, at = 0, score = score, level = level, how = "",
        way = o.kill and not o.fire and Harm.way or "damage", eyes = not o.quiet and eyes(p, me) or 0 }
    last.text, last.at = name, now()
    table.insert(open, q); try(q); return true
end
function Harm.later(wait: number, ...: any) if #soon < 24 then table.insert(soon, { at = now() + wait, a = table.pack(...) }) end end
function Harm.case(me: any, name: string, v: any) -- a vehicle: one line about it later
    if not call or #cases >= 12 then return end
    local score, level = law(me); last.text, last.at = name, now()
    table.insert(cases, { car = v, me = me, name = name, at = now() + LATER, score = score, level = level, eyes = eyes(v, me), e0 = call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", v) or -1 })
end

local function settle(q: any) -- the health after a hit
    if not here(q.p) then if q.done then q.done(true) end; return true end
    local h, gone = health(q.p), dead(q.p); local worked = gone or not q.kill and h < q.h0
    if not worked and q.n < #ORDER[q.way] and (q.kill or not dead(q.me)) then try(q); return false end
    if q.done then q.done(gone) end
    if not q.quiet and #cases < 12 then
        table.insert(cases, { me = q.me, name = q.name, at = now() + LATER, score = q.score, level = q.level, eyes = q.eyes, kill = q.kill, how = not worked and "NOTHING that worked" or q.how == "damage" and q.weapon == FIRE and "fire" or q.how, way = q.way,
            text = string.format("health %d to %d%s, hurt by you: %s", q.h0, h, gone and " (dead)" or "", tostring(call("ENTITY::_GET_ENTITY_MOST_RECENT_DAMAGER", "h->h", q.p) == q.me)) })
    end
    return true
end
local HOW = { damage = "damage of a gun", fire = "damage of fire", bullet = "a bullet", health = "health only, no weapon" }
local function learn(c: any, score: any, level: any) -- kills in plain view that GTA does not count: the other way next time
    if not c.kill or c.eyes < 1 or not score or not c.score then return end
    if score > c.score or (level or 0) > 0 then Harm.dry = 0; return end
    Harm.dry += 1
    if Harm.dry >= 2 and Harm.bullets and Harm.swaps < 2 then
        Harm.dry = 0; Harm.swaps += 1; Harm.way = Harm.way == "damage" and "bullet" or "damage"
        log("crime: two kills in plain view changed nothing for the police, from now on by " .. HOW[Harm.way])
    end
end
function Harm.tick(me: any)
    if not call then return end
    local t = now()
    if t >= seen.at then
        seen.at = t + 0.5; local score, level = law(me)
        if level ~= nil and seen.level ~= nil and level ~= seen.level then log(string.format("crime: WANTED LEVEL %d to %d, score %s; last spell %s", seen.level, level, tostring(score), last.at < 0 and last.text or string.format("%.0f s ago (%s)", t - last.at, last.text)))
        elseif score ~= nil and seen.score ~= nil and score > seen.score and t - seen.told > 5 then seen.told = t; log(string.format("crime: wanted score %d to %d, level %s", seen.score, score, tostring(level))) end
        if seen.level == nil and level ~= nil then log(string.format("crime: at the start wanted level %s, score %s, %s", tostring(level), tostring(score), flags(me))) end
        seen.score, seen.level = score, level
    end
    for i = #soon, 1, -1 do if t >= soon[i].at then local a = table.remove(soon, i).a; Harm.hit(table.unpack(a, 1, a.n)) end end
    for i = #open, 1, -1 do local q = open[i]; if q and t >= q.at and settle(q) then table.remove(open, i); if q.next then Harm.hit(table.unpack(q.next)) end end end
    local c = cases[1]
    if c and t >= c.at then
        table.remove(cases, 1); local score, level = law(me); local text = c.text
        if c.car then
            text = not here(c.car) and "the vehicle is gone" or string.format("engine %.2f to %.2f, burning %s, wreck %s", c.e0, call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", c.car) or -1, tostring(call("VEHICLE::IS_VEHICLE_ON_FIRE", "h->b", c.car)), tostring(dead(c.car)))
        else text = "by " .. (HOW[c.how] or c.how) .. ", " .. text end
        log(string.format("crime: %s: %s; %d saw you; 8 s later score %s to %s, level %s to %s; %s", c.name, text, c.eyes, tostring(c.score), tostring(score), tostring(c.level), tostring(level), flags(me)))
        learn(c, score, level)
    end
end
function Harm.stop() -- nothing half done stays: a kill that has begun is finished
    for _, q in ipairs(open) do if q.kill and here(q.p) and not dead(q.p) then call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", q.p, 0, q.me, false, false) end end
    table.clear(open); table.clear(soon) -- the lines still to come are kept, the wand may be put away by then
end
return Harm
