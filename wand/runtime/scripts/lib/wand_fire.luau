--!strict
-- Fire that Incendio leaves behind: GTA's own small fires, lit where the flames land and put out again by us.
-- FIRE::START_SCRIPT_FIRE with the values the game's own scripts give it for a fire on the ground: 60, no name, 5, 0.
-- They are real: people, animals and vehicles that touch them can catch fire, and so can you.
-- A bigger landing spot, away from you, gets GTA's own molotov with you as its owner (FIRE::ADD_OWNED_EXPLOSION): it burns what stands there and counts as your doing.
-- Putting out reaches only the ground: where a vehicle or a person we lit still burns, it waits.
local Fire = { on = true, most = 8, molotov = false }
local WIDE, WEIGHT, SAFE, PAUSE, MOLOTOV = 3.5, 3, 4, 2.5, 2 -- m; counts as so many of the eight; m from you; s between two; EXP_TAG_MOLOTOV
local WAITS = 45 -- s: a fire next to something burning is left that long at most
local APART, LASTS, YOU, FAR = 1.7, 12, 1.5, 60 -- m between two; s; m around you that stay free; m away from you: out early

local call: any, log: any, now: any, nearby: any
local burning: { any } = {} -- vehicles, people and objects we lit
local lastBig = -99
local lit: { any } = {} -- oldest first
local soon: { any } = {}
local ashes: { any } = {} -- where one went out: looked at again, so that nothing it spread to burns on
local checkAt, quiet, lastAt = 0, false, 0
local told: { [string]: boolean } = {}
local number, water = buffer.create(16), buffer.create(16)

function Fire.setup(t: any) call, log, now, nearby = t.call, t.log, t.now, t.nearby end
local function once(key: string, text: string) if not told[key] then told[key] = true; log("fire left behind: " .. text) end end
local function far(a: any, b: any): number return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2) end
local function where(e: any): any
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true); return x and { x, y, z } or nil
end
function Fire.keep(e: any, reach: number, car: boolean?) -- we lit this one: no putting out right beside it while it burns
    for _, b in ipairs(burning) do if b.e == e then b.at = now(); return end end
    if #burning >= 16 then table.remove(burning, 1) end; table.insert(burning, { e = e, reach = reach, at = now(), car = car })
end
local function near(p: any, r: number): boolean -- something of ours burns there
    for i = #burning, 1, -1 do local b = burning[i]
        local on = now() - b.at < 60 and call("ENTITY::DOES_ENTITY_EXIST", "h->b", b.e) == true and (now() - b.at < 2 or call("FIRE::IS_ENTITY_ON_FIRE", "h->b", b.e) == true)
        if not on then table.remove(burning, i) else local q = where(b.e); if q and far(q, p) < r + b.reach then return true end end
    end
    return false
end
local function load(): number local n = 0; for _, f in ipairs(lit) do n += f.w or 1 end; return n end
local function count(p: any): any return call("FIRE::GET_NUMBER_OF_FIRES_IN_RANGE", "v3,f32->i32", p[1], p[2], p[3], 2.5) end

local function out(i: number, wide: boolean?) -- 1 m, so a younger one next to it burns on
    local f = table.remove(lit, i); local p = f.p
    call("FIRE::STOP_FIRE_IN_RANGE", "v3,f32->", p[1], p[2], p[3], f.w and WIDE or wide and 2.5 or 1.0)
    if not told.out then once("out", string.format("the first one put out after %.1f s, the game still counts %s within 2.5 m", now() - f.at, tostring(count(p)))) end
    if not wide then table.insert(ashes, { p = p, at = now() + 1, n = 1 }) end
end
local AGAIN = { 3, 6 } -- s until the next look
local function sweep() -- one spot per frame
    local a = ashes[1]; if not a or now() < a.at then return end
    table.remove(ashes, 1)
    for _, f in ipairs(lit) do if far(f.p, a.p) < 4 then a.at = now() + 2; table.insert(ashes, a); return end end -- a younger one of ours still burns here: after it
    if near(a.p, 3) then a.hold = a.hold or now(); if now() - a.hold < WAITS then a.at = now() + 1; table.insert(ashes, a); return end end
    if (count(a.p) or 0) > 0 then call("FIRE::STOP_FIRE_IN_RANGE", "v3,f32->", a.p[1], a.p[2], a.p[3], 3.0); once("spread", "it had spread, the rest is put out too") end
    if AGAIN[a.n] then a.at = now() + AGAIN[a.n]; a.n += 1; table.insert(ashes, a) end
end
function Fire.clear(why: string?)
    table.clear(soon); table.clear(ashes); if #lit == 0 then return end
    if why then log(string.format("fire left behind: %d put out (%s)", #lit, why)) end
    for i = #lit, 1, -1 do out(i, true) end
end
local function off(): boolean -- missions and cutscenes
    if now() >= checkAt then
        checkAt = now() + 0.5
        quiet = call("VISE::_IS_MISSION_ACTIVE", "->b") ~= false or call("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") ~= false
        if quiet then once("quiet", "none during missions and cutscenes") end
    end
    return quiet
end
local function below(p: any): any -- the ground under somebody, at most 2.5 m down
    if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", p[1], p[2], p[3] + 0.3, number, water) ~= true then return nil end
    local z = buffer.readf32(number, 0); return p[3] - z < 2.5 and { p[1], p[2], z } or nil
end

local function room(w: number, p: any): boolean -- the oldest go out for it, but never one beside something that burns
    local i = 1
    while load() + w > math.max(1, Fire.most) do
        while lit[i] and near(lit[i].p, lit[i].w and WIDE or 1) do i += 1 end
        if not lit[i] then return false end; out(i)
    end
    return true
end
local function big(me: any, m: any, p: any): boolean -- one molotov of yours for this spot
    if not Fire.molotov or Fire.most < 8 or now() - lastBig < PAUSE or far(m, p) < SAFE then return false end
    for _, f in ipairs(lit) do if far(f.p, p) < (f.w and WIDE + 1 or APART) then return false end end
    for _, b in ipairs(burning) do if b.car and now() - b.at < 60 then local q = where(b.e); if q and far(q, p) < WIDE + b.reach then return false end end end -- never beside a vehicle we lit: it would burn twice as fast
    for _, o in ipairs(nearby(me)) do
        local q = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", o) ~= false and where(o) or nil; if q and far(q, p) < 8 then once("someone", "no molotov near people of a mission"); return false end
    end
    if not room(WEIGHT, p) then return false end
    lastBig, lastAt = now(), now()
    call("FIRE::ADD_OWNED_EXPLOSION", "h,v3,i32,f32,b,b,f32->", me, p[1], p[2], p[3], MOLOTOV, 1.0, true, false, 0.0)
    table.insert(lit, { p = p, at = now(), w = WEIGHT, look = now() + 1 }); return true
end
function Fire.at(me: any, p: any, small: boolean?) -- lights one here, if it may
    if not Fire.on or not call or off() then return false end
    if now() - lastAt < 0.05 then return false end -- never two in one frame
    local m = where(me); if not m or not (p[1] == p[1] and p[2] == p[2] and p[3] == p[3]) then return false end
    if math.sqrt((p[1] - m[1]) ^ 2 + (p[2] - m[2]) ^ 2) < YOU and math.abs(p[3] - m[3]) < 2.5 then return false end
    for _, f in ipairs(lit) do if far(f.p, p) < (f.w and 2.5 or APART) then return false end end
    buffer.fill(water, 0, 0)
    if call("WATER::GET_WATER_HEIGHT", "v3,buf->b", p[1], p[2], p[3], water) == true and buffer.readf32(water, 0) > p[3] + 0.05 then return false end
    if not small and big(me, m, p) then return true end
    if not room(1, p) then return false end
    lastAt = now()
    local id = call("FIRE::START_SCRIPT_FIRE", "v3,f32,u64,f32,i32->i32", p[1], p[2], p[3], 60, 0, 5, 0)
    if not id or id == 0 then once("no", "the game did not light one"); return false end
    table.insert(lit, { p = p, at = now(), id = id })
    once("first", string.format("the first one is lit, number %s, the game counts %s there", tostring(id), tostring(count(p))))
    return true
end
function Fire.later(e: any, wait: number, small: boolean?) -- under a person or vehicle, when the flames have taken hold
    if Fire.on and call and #soon < 16 then table.insert(soon, { e = e, p = where(e), at = now() + wait, small = small }) end
end
function Fire.tick(me: any, ray: any, dead: boolean) -- once per frame
    if #lit == 0 and #soon == 0 and #ashes == 0 then return end
    if dead then Fire.clear("you died"); return end
    if not Fire.on then Fire.clear("switched off"); return end
    if off() then Fire.clear("a mission or cutscene"); return end
    for i = #soon, 1, -1 do
        local s = soon[i]
        if now() >= s.at then
            if s.to then
                if now() - lastAt >= 0.05 then table.remove(soon, i); local p = ray(s.to); if p then Fire.at(me, p) end end
            elseif now() - lastAt >= 0.05 then
                table.remove(soon, i); local p = call("ENTITY::DOES_ENTITY_EXIST", "h->b", s.e) == true and where(s.e) or s.p
                local g = p and below(p); if g then Fire.at(me, g, s.small) end
            end
        end
    end
    for i = #lit, 1, -1 do local f = lit[i]
        if f.look and now() >= f.look then
            f.look = nil; local n = count(f.p) or 0; once("molotov", string.format("the first molotov of yours has landed, the game counts %s fires there", tostring(n)))
            if n == 0 then Fire.none = (Fire.none or 0) + 1; if Fire.none >= 2 then Fire.molotov = false; once("none", "the molotovs leave no fire: small fires only from now on") end else Fire.none = 0 end
        end
        if now() - f.at >= LASTS and now() >= (f.wait or 0) then if now() - f.at < WAITS and near(f.p, f.w and WIDE or 1) then f.wait = now() + 1; once("wait", "one stays a while, something burns beside it") else out(i) end end
    end
    sweep()
    if lit[1] then local m = where(me); if m and far(m, lit[1].p) > FAR then out(1) end end
end
function Fire.shot(to: any, wait: number) -- nobody hit: where the burst meets the ground, a wall or an object
    if Fire.on and call and #soon < 16 then table.insert(soon, { to = to, at = now() + wait }) end
end
function Fire.count(): number return #lit end
return Fire
