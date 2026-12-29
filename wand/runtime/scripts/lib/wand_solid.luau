--!strict
-- What a spell meets on its way. A bolt is followed from the wand's tip, frame by frame: one ray from where it was to where it is now, so a car that drives in between is met too.
-- A held beam ends at the first solid thing. Loose things of the world are lifted, pulled, thrown and set on fire; what the game holds fast only gets the hit.
-- Never touched: things of a mission or of a script (the broom, too), doors, pickups, and what somebody wears or carries.
local Solid: any = { fixed = {}, kicks = {}, told = {}, SOLID = 1 + 2 + 16, ALL = 31, wait = 0.6 }
local call: any, log: any, now: any, Ray: any, host: any
local GUN = 0

function Solid.setup(t: any) host = t; call, log, now, Ray = t.call, t.log, t.now, t.ray; GUN = t.joaat("weaponspec_pistol_service_default") end
local function there(h: any): boolean return h ~= nil and vise.native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function spot(h: any): any local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true); return x and { x, y, z } or nil end
local function mix(a: any, b: any, k: number): any return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
local function far(a: any, b: any): number return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2) end
local function read(b: any): any return { buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8) } end
local function speed(h: any): any local x, y, z = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", h, -1); return x and { x, y, z } or { 0, 0, 0 } end
local function isObject(h: any): boolean return call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", h) == true end
-- who wears or carries it, or the thing itself
local function owner(h: any): any
    if not isObject(h) then return h end
    for _ = 1, 3 do
        if call("ENTITY::IS_ENTITY_ATTACHED", "h->b", h) ~= true then return h end
        local to = call("ENTITY::GET_ENTITY_ATTACHED_TO", "h->h", h); if not there(to) then return h end
        h = to
    end
    return h
end
-- the first solid thing from a to b that is not you, not what you wear or hold, and not `but`. Answers: point, normal, thing (nil: the world itself)
function Solid.cast(me: any, a: any, b: any, flags: number, skip: any, but: any): (any, any, any)
    local from = a
    for _ = 1, 4 do
        local yes, h = Ray.cast(skip or me, from, b, flags); if yes ~= true then return nil end
        local p, n = read(Ray.pos), read(Ray.nor)
        local o = h and there(h) and owner(h) or nil
        if o == nil or o ~= me and o ~= but and h ~= host.wand() then return p, n, o end
        local l = far(p, b); if l < 0.2 then return nil end
        from = mix(p, b, 0.15 / l)
    end
    return nil
end

-- ---- a bolt on its way ----
-- q: ped, id, target (nil: nobody), car, to, at. Answers "over" when it has arrived or is spent, a table { p, n, h, d } when something was in the way
local TRY = { 0, 0.42, -0.45, -0.85 } -- chest, head, hips, knees: a person half behind something is still hit where they show
function Solid.fly(q: any, me: any): any
    local t = now() - q.at; if t < 0 then return nil end
    if q.stop or q.done then return "over" end
    local goal = q.target and there(q.target) and host.chest(q.target) or q.to; if not goal then q.done = true; return "over" end
    if not q.from then
        local tip = host.tip(me); local m = spot(me); if not tip or not m then return nil end
        q.from = tip; q.d = 0
        local p, n, h = Solid.cast(me, { m[1], m[2], tip[3] }, tip, Solid.SOLID, nil, q.target) -- the wand is through a wall already
        if p then q.stop = { p = p, n = n, h = h, d = { 0, 0, 1 }, close = true }; return q.stop end
        if q.target and not q.car then
            for i, z in ipairs(TRY) do
                if not Solid.cast(me, tip, { goal[1], goal[2], goal[3] + z }, Solid.SOLID, nil, q.target) then q.high = z; if i > 1 then log("the bolt goes where the person shows: " .. (z > 0 and "the head" or "lower down")) end; break end
            end
        end
    end
    if q.ride then q.from = host.tip(me) or q.from end -- on the broom: measured from the wand as it flies on
    if q.high and q.target then goal = { goal[1], goal[2], goal[3] + q.high } end
    local len = math.max(0.3, far(q.from, goal)); local d = math.min(host.way(q.id, t), len)
    local a, b = q.ride and (q.last or q.from) or mix(q.from, goal, math.min(q.d, len) / len), mix(q.from, goal, (d + (d >= len and not q.target and 0.15 or 0)) / len)
    q.d = d; q.last = b
    if far(a, b) > 0.01 then
        local p, n, h = Solid.cast(me, a, b, Solid.ALL, nil, q.target)
        if p and h and h ~= q.target and (host.riding(h) == q.target and q.target ~= nil or q.target and host.riding(q.target) == h) then p = nil end -- somebody in the vehicle meant, or the vehicle around the person meant
        if p then q.stop = { p = p, n = n, h = h, d = mix({ 0, 0, 0 }, { b[1] - a[1], b[2] - a[2], b[3] - a[3] }, 1 / far(a, b)), far = far(q.from, p) }; return q.stop end
    end
    if d >= len then q.done = true; return "over" end
    return nil
end
-- where the end of a beam from the tip to `to` is: nil when nothing solid is in between
function Solid.cut(me: any, tip: any, to: any, but: any): any
    if but and not there(but) then but = nil end; local p = Solid.cast(me, tip, to, Solid.SOLID, but, but); return p
end
-- a held beam: e.cut is where it ends, e.lift how much higher or lower than the middle it points. True after it was cut for too long
local LOOK = { { 0, 0 }, { 0.5, 0 }, { -0.45, 0 }, { 0.1, 0.35 }, { 0.1, -0.35 } }
function Solid.hold(e: any, me: any, tip: any, p: any, big: number): boolean
    local dx, dy = p[1] - tip[1], p[2] - tip[2]; local l = math.max(0.1, math.sqrt(dx * dx + dy * dy)); local rx, ry = dy / l, -dx / l
    local s = e.see or { 0, 0 }; local first: any = nil
    for i = 0, #LOOK do -- first where it points already, then the others: a lamp post hides nobody
        local o = i == 0 and s or { LOOK[i][1] * big, LOOK[i][2] * big }
        local c = Solid.cut(me, tip, { p[1] + rx * o[2], p[2] + ry * o[2], p[3] + o[1] }, e.ped or e.car)
        if not c then
            if e.cut then e.cut = nil end
            e.see = o; e.cutAt = nil; local w = e.off2 or { 0, 0 }; e.off2 = { w[1] + (o[1] - w[1]) * 0.3, w[2] + (o[2] - w[2]) * 0.3 }; e.beam = { rx * e.off2[2], ry * e.off2[2], e.off2[1] }
            return false
        end
        first = first or c
        if i == 0 and now() < (e.lookAt or 0) then break end -- the others only ten times a second
        if i == 0 then e.lookAt = now() + 0.1 end
    end
    e.cut = first; e.cutAt = e.cutAt or now()
    return now() - e.cutAt > Solid.wait
end
function Solid.fine(e: any, p: any, up: number): any
    if e.cut then return e.cut end
    local b = e.beam or { 0, 0, 0 }; return { p[1] + b[1], p[2] + b[2], p[3] + b[3] + up }
end

-- ---- things ----
local function model(h: any): any return call("ENTITY::GET_ENTITY_MODEL", "h->u64", h) end
local function half(h: any): number return host.half(h) end
local function mass(h: any): number local m = call("ENTITY::_GET_ENTITY_MASS", "h->f32", h); return m and m == m and m > 0 and m < 1e7 and m or 30 end
function Solid.why(h: any): any -- why it is left alone; nil: a spell may take it
    if not there(h) or not isObject(h) then return "no thing" end
    if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h) ~= false then return "it belongs to a mission or a script" end
    if call("VISE::_IS_MISSION_ACTIVE", "->b") ~= false then return "a mission is on" end
    if call("ENTITY::IS_ENTITY_ATTACHED", "h->b", h) == true then return "it hangs on something" end
    if call("OBJECT::_IS_PROP_A_DOOR", "h->b", h) == true then return "a door" end
    if call("OBJECT::DOES_PICKUP_OBJECT_EXIST", "h->b", h) == true then return "a pickup" end
    return nil
end
function Solid.held(h: any): any -- why it does not move; nil: worth a try
    local k = model(h); if k and Solid.fixed[k] then return "the game holds it fast" end
    if half(h) > 4 then return "too big" elseif mass(h) > host.most then return "too heavy" end
    return nil
end
function Solid.usable(h: any): boolean -- for the crosshair, asked again only after a while
    local c = Solid.last
    if not c or c.h ~= h or now() > c.till then c = { h = h, till = now() + 1, yes = Solid.why(h) == nil and Solid.held(h) == nil }; Solid.last = c end
    return c.yes
end
function Solid.wake(h: any) call("ENTITY::SET_ENTITY_DYNAMIC", "h,b->", h, true); call("PHYSICS::ACTIVATE_PHYSICS", "h->", h) end
function Solid.stuck(h: any, name: string)
    local k = model(h); if k then Solid.fixed[k] = true end
    log(string.format("%s: this thing does not move, the game holds it fast (%s)", name, Solid.name(h)))
end
function Solid.name(h: any): string
    local m = model(h); local s = type(m) == "string" and (string.gsub(string.reverse(m), ".", function(c) return string.format("%02X", string.byte(c)) end)) or tostring(m)
    return string.format("model %s, %.0f kg, half length %.1f m", s, mass(h), half(h))
end
-- one light bullet from right in front of it: glass and wood break the way the game breaks them
function Solid.crack(me: any, p: any, d: any)
    call("MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS", "v3,v3,i32,b,u32,h,b,f32,b->", p[1] - d[1] * 0.4, p[2] - d[2] * 0.4, p[3] - d[3] * 0.4, p[1] + d[1] * 0.25, p[2] + d[2] * 0.25, p[3] + d[3] * 0.25, 60, true, GUN, me, false, -1, false)
end
function Solid.shove(h: any, name: string, d: any, power: number) -- by weight: a bin flies, a crate slides
    local k = math.clamp(math.sqrt(60 / math.max(mass(h), 1)), 0.12, 1.2); local v = speed(h); local w = power * k
    Solid.wake(h); local c = spot(h); if not c then return end
    table.insert(Solid.kicks, { h = h, name = name, v = { v[1] + d[1] * w, v[2] + d[2] * w, v[3] + math.max(d[3], -0.1) * w + 0.28 * w }, w = { -d[2] * 5 * k, d[1] * 5 * k, 2 * k }, at = now(), c = c, n = 0 })
    log(string.format("%s throws a thing with %.1f m/s: %s", name, w, Solid.name(h)))
end
function Solid.tick()
    local t = now()
    for i = #Solid.kicks, 1, -1 do local q = Solid.kicks[i]
        if not there(q.h) or t - q.at > 0.5 then
            table.remove(Solid.kicks, i)
            if there(q.h) then local c = spot(q.h); if c and far(c, q.c) < 0.04 then Solid.stuck(q.h, q.name) end end
        elseif q.n < 3 then -- its physics may wake up a frame later
            local v = speed(q.h); q.n += 1
            if v[1] * q.v[1] + v[2] * q.v[2] + v[3] * q.v[3] < 0.3 * (q.v[1] ^ 2 + q.v[2] ^ 2 + q.v[3] ^ 2) then
                call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", q.h, q.v[1], q.v[2], q.v[3]); call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", q.h, q.w[1], q.w[2], q.w[3])
            end
        end
    end
end
Solid.mass, Solid.owner, Solid.there = mass, owner, there
return Solid
