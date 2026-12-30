--!strict
-- What the spells do to vehicles beyond the push: stalled engines, doors, glass, tyres, more fire. All of it is the game's own; nothing is spawned.
-- lib/wand_four.luau loads it and calls tick(). It wraps the vehicle half of each spell, which still does its own part first. Switched off, or after a fault here, only that part is left.
-- Vehicles of missions, your own, trains, boats and aircraft are refused by the wand before anything here happens.
-- Licence: GPL-3.0, see LICENSE in the repository.
local Cars: any = { on = true }
local H: any, Fly: any, call: any, log: any, now: any, CAR: any
local plan: { any } = {} -- { at, v, f, name }: what comes a little later
local cold: { [any]: any } = {} -- vehicles Stupefy has stalled
local fires: { [any]: any } = {} -- burning ones, for the smoke
local ripped: { [any]: number } = {}
local me: any = nil
local COLD = 9 -- s without engine and lights, like people under Stupefy
local BRAKE, GAS = 27, 23 -- TASK_VEHICLE_TEMP_ACTION: 27 brakes to a stop (seen in this game); 23 is GTA V's number for full throttle, never tried here

local function rnd(a: number, b: number): number return a + (b - a) * math.random() end
local function there(h: any): boolean return h ~= nil and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function dead(h: any): boolean return call("ENTITY::IS_ENTITY_DEAD", "h->b", h) == true end
local function where(h: any): any local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true); return x and { x, y, z } or nil end
local function speed(h: any): number local v = H.speedOf(h); return math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]) end
local function later(s: number, v: any, name: string, f: () -> ()) if #plan < 60 then table.insert(plan, { at = now() + s, v = v, f = f, name = name }) end end
local function bike(v: any): boolean
    local m = call("ENTITY::GET_ENTITY_MODEL", "h->u64", v); return m ~= nil and (call("VEHICLE::IS_THIS_MODEL_A_BIKE", "u64->b", m) == true or call("VEHICLE::IS_THIS_MODEL_A_BICYCLE", "u64->b", m) == true)
end
local function sitting(v: any, seat: number): any -- somebody alive the spells may touch
    local p = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, seat)
    if not p or not there(p) or p == me or dead(p) or call("PED::IS_PED_A_PLAYER", "h->b", p) ~= false or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", p) ~= false then return nil end
    return p
end
local function inside(p: any): boolean return call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) == true end
local function brake(v: any, ms: number) local p = sitting(v, -1); if p then call("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", p, v, BRAKE, ms) end end
local function horn(v: any, ms: number) call("VEHICLE::_PLAY_VEHICLE_HORN_FOR_DURATION", "h,i32->", v, ms) end
local function alarm(v: any) call("VEHICLE::SET_VEHICLE_ALARM", "h,b->", v, true); call("VEHICLE::START_VEHICLE_ALARM", "h->", v) end
local function glass(v: any) for i = 0, 7 do call("VEHICLE::SMASH_VEHICLE_WINDOW", "h,i32->", v, i) end end
local function doors(v: any): number local n = call("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS", "h->i32", v); return type(n) == "number" and math.clamp(n, 0, 6) or 0 end
local function open(v: any, i: number) call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", v, i, true, false) end
local function off(v: any, i: number) call("VEHICLE::SET_VEHICLE_DOOR_BROKEN", "h,i32,b->", v, i, false) end -- false: the door lies there afterwards
local function tyre(v: any, i: number) call("VEHICLE::SET_VEHICLE_TYRE_BURST", "h,i32,b,f32->", v, i, false, 1000) end
local function side(v: any, p: any): number -- the front door on that side: 0 left, 1 right
    local b = Fly.axes(v); if not b or not p then return 0 end; return Fly.inside(b, p)[1] > 0 and 1 or 0
end
local function on(v: any, along: number, up: number, across: number?): any -- a point on the vehicle, along: -1 its tail, 1 its nose
    local b = Fly.axes(v); return b and Fly.outside(b, { across or 0, along * math.max(H.half(v), 1) * 0.8, up }) or nil
end
local function fall(p: any, v: any, x: number, y: number, z: number) -- out of the saddle or the seat, limp, with that speed on top of the vehicle's
    if not H.limp(p, 1200, 3000) then return end
    local s = H.speedOf(v); local k = { s[1] * 0.7 + x, s[2] * 0.7 + y, math.max(s[3], 0) + z }
    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p, k[1], k[2], k[3]); Fly.kicks[p] = { v = k, till = now() + 0.3 }
end
local function unseat(v: any, name: string, dx: number, dy: number): number -- riders come off a motorbike or bicycle
    local n = 0
    for seat = -1, 0 do local p = sitting(v, seat); if p then n += 1; call("PED::KNOCK_PED_OFF_VEHICLE", "h->", p)
        later(0.12, v, "the rider", function() if there(p) and not dead(p) then if inside(p) then call("PED::_WARP_PED_OUT_OF_VEHICLE", "h->", p); later(0.1, v, "the rider again", function() if there(p) and not inside(p) then fall(p, v, dx * 3, dy * 3, 1.5) end end) else fall(p, v, dx * 3, dy * 3, 1.5) end end end)
    end end
    if n > 0 then log(string.format("%s: %d off the bike", name, n)); later(0.8, v, "the rider, for the log", function() log(name .. ": the saddle is " .. (sitting(v, -1) and "STILL taken" or "empty")) end) end
    return n
end

-- ---- Stupefy: the car is out cold too ----
local function wake(v: any, why: string)
    local c = cold[v]; cold[v] = nil; if not c or not there(v) then return end
    call("VEHICLE::_SET_VEHICLE_LIGHTS_FORCED_OFF", "h,b->", v, false)
    if not dead(v) then call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, c.ran and sitting(v, -1) ~= nil, false, false) end -- the last one: it may be started again
    log("Stupefy on a vehicle over (" .. why .. ")")
end
local function stall(v: any, dx: number, dy: number)
    local ran = call("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", v) == true; local had = cold[v]
    cold[v] = { till = now() + COLD, at = 0, ran = had and had.ran or ran, tries = 0, dark = had and 9 or 0 }
    log(string.format("Stupefy stalls a vehicle: engine %s, %.0f m/s, %s", ran and "running" or "off", speed(v), sitting(v, -1) and "somebody at the wheel" or "nobody at the wheel"))
    if bike(v) then unseat(v, "Stupefy", dx, dy); return end
    if sitting(v, -1) then later(1.3, v, "brakes", function() brake(v, 6000) end); later(1.0, v, "head on the horn", function() if sitting(v, -1) and cold[v] then horn(v, 2600) end end)
    else later(0.5, v, "alarm", function() alarm(v) end) end
end
local function coldTick()
    local t = now()
    for v, c in pairs(cold) do if t >= c.at then
        if not there(v) then cold[v] = nil
        elseif t > c.till then wake(v, "time is up")
        elseif me and call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) == v then wake(v, "you got in")
        else
            c.dark += 1; c.at = t + (c.dark <= 5 and 0.09 or 0.4) -- the lights flicker, then they are out
            call("VEHICLE::_SET_VEHICLE_LIGHTS_FORCED_OFF", "h,b->", v, c.dark > 5 or c.dark % 2 == 1)
            if c.dark >= 3 and call("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", v) == true then c.tries += 1; call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, false, true, true)
                if c.tries == 3 then log("Stupefy: the engine keeps running, the game starts it again") end end
        end
    end end
end

-- ---- Expelliarmus: disarmed, for a car ----
local function out(v: any, tries: number) -- the driver through the open door, once it is slow enough for that
    local p = sitting(v, -1); if not p then return end
    if speed(v) > 8 then if tries < 24 then later(0.25, v, "the driver", function() out(v, tries + 1) end) else log("Expelliarmus: too fast to take the driver out") end; return end
    local b = Fly.axes(v); if not b then return end
    call("PED::_WARP_PED_OUT_OF_VEHICLE", "h->", p)
    local n = 0; local function look()
        n += 1; if not there(p) or dead(p) then return end
        if inside(p) then if n < 6 then later(0.1, v, "the driver", look) else log("Expelliarmus: the game does not let the driver out") end; return end
        fall(p, v, -b[2][1] * 4.5, -b[2][2] * 4.5, 2.2); log(string.format("Expelliarmus: the driver is out after %.1f s", n * 0.1))
    end
    later(0.05, v, "the driver", look)
end
local function disarm(v: any, dx: number, dy: number)
    if bike(v) then unseat(v, "Expelliarmus", dx, dy); return end
    local n = doors(v); log(string.format("Expelliarmus opens a vehicle: %d doors, %.0f m/s", n, speed(v)))
    for i = 0, n - 1 do later(0.04 * i, v, "doors", function() open(v, i) end) end
    if sitting(v, -1) then if speed(v) > 8 then brake(v, 5000) end; later(0.18, v, "the driver", function() out(v, 0) end) end
end

-- ---- fire ----
local function smoke()
    if not H.cfg.visuals or Fly.off then return end
    local t = now(); local m = me and where(me)
    for v, f in pairs(fires) do
        if t > f.till or not there(v) then fires[v] = nil
        elseif t >= f.at then f.at = t + 0.17; local p = on(v, rnd(-0.5, 0.7), 0.9, rnd(-0.4, 0.4))
            if p and m and math.abs(p[1] - m[1]) + math.abs(p[2] - m[2]) < 70 then local k = math.min(1, (t - f.born) / 3)
                Fly.puff("haze", p, { rnd(-0.3, 0.3), rnd(-0.3, 0.3), 1.6 + k }, rnd(1.6, 2.4), 0.7 + 0.5 * k, 1.8 + 1.6 * k, 0.30 + 0.2 * k, { drag = 0.6, rise = 0.7, tint = { 0.10, 0.09, 0.09 }, old = -0.05 })
                if math.random() < 0.6 then Fly.spark(p, { rnd(-0.8, 0.8), rnd(-0.8, 0.8), rnd(1, 3) }, rnd(0.6, 1.3), nil, { 1, 0.6, 0.2 }, true) end end end
    end
end
local function spread(v: any, along: number, up: number) -- the flames take hold there as well
    local p = on(v, along, up); if not p then return end
    for _, c in ipairs(Fly.stuck) do if c.v == v and c.more >= 1 and (c.extra or 0) < 3 then c.extra = (c.extra or 0) + 1; c.more = 1 end end -- three more places than a tap allows
    Fly.stick(v, p, 14)
end
local function burning(v: any): boolean return there(v) and (call("FIRE::IS_ENTITY_ON_FIRE", "h->b", v) == true or call("VEHICLE::IS_VEHICLE_ON_FIRE", "h->b", v) == true) end
local function blaze(v: any, long: number)
    local n = 0; for _ in pairs(fires) do n += 1 end; if fires[v] or n >= 3 then return end -- three at once, for the frame rate
    fires[v] = { born = now(), at = 0, till = now() + long }
end
local function run(v: any) -- whoever sits in it gets out
    local n = 0; brake(v, 1200)
    later(0.9, v, "getting out", function()
        for seat = -1, 6 do local p = sitting(v, seat); if p then n += 1; call("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", p, 120 * n, 0) end end
        if n > 0 then later(3, v, "getting out, for the log", function() local left = 0; for seat = -1, 6 do if sitting(v, seat) then left += 1 end end; log(string.format("the burning vehicle: %d told to get out, %d still inside 3 s later", n, left)) end) end
    end)
end
local function incendio(v: any)
    if fires[v] then for _, f in ipairs(plan) do if f.v == v and f.fire then f.at = math.max(now(), f.at - 1) end end; return end -- more of the stream: everything comes a second sooner
    blaze(v, 9); local bikes = bike(v)
    local function step(s: number, name: string, f: () -> ()) later(s, v, name, function() if burning(v) then f() end end); plan[#plan].fire = true end
    step(1.0, "fire on the bonnet", function() spread(v, 0.75, 0.55) end); step(2.2, "fire in the cabin", function() spread(v, -0.1, 0.9); if not bikes then glass(v) end end); step(3.4, "fire at the tail", function() spread(v, -0.8, 0.5) end)
    step(1.6, "fire below", function() Fly.leave("later", v, 0, true) end)
    for i, w in ipairs(bikes and { 0, 4 } or { 0, 5, 1, 4 }) do step(2.4 + i * 0.75, "a tyre", function() tyre(v, w) end) end
    if bikes then later(0.7, v, "off the bike", function() if burning(v) then unseat(v, "Incendio", 0, 0) end end) else run(v) end
end
local function around(c: any) -- burning patches on the road around it
    for i = 0, 4 do local a = i * 1.257 + rnd(-0.3, 0.3); local r = rnd(2.4, 3.6); local x, y = c[1] + math.cos(a) * r, c[2] + math.sin(a) * r
        later(0.25 + 0.12 * i, nil, "fire on the road", function() local g = H.ground(x, y, c[3] + 0.8); if g and math.abs(g - c[3]) < 2 then Fly.leave("at", me, { x, y, g }) end end) end
end
local function confringo(v: any, dx: number, dy: number)
    local c = where(v); if not c then return end; local m = where(me); local bikes = bike(v)
    if H.cfg.visuals and Cars.burst then Cars.burst({ c[1], c[2], c[3] + 0.7 }, 1.9); later(0.14, v, "the second ball of fire", function() local p = on(v, rnd(-0.6, 0.6), 0.6); if p then Cars.burst(p, 1.5) end end) end
    if bikes then unseat(v, "Confringo", dx, dy) else local n = doors(v); if n > 0 then local d = n > 1 and side(v, m) or 0; later(0.03, v, "a door", function() off(v, d); if n > 4 then open(v, 4) end end) end end
    tyre(v, dx * dy > 0 and 0 or 1); around(c); blaze(v, 9)
    later(0.4, v, "it burns on", function()
        if dead(v) then local p = on(v, 0, 0.5); if p then Fly.stick(v, p, 12) end; spread(v, 0.7, 0.4); return end
        if H.unfitCar(v, me, "confringo") then return end
        for _, l in ipairs(CAR.lit) do if l.car == v then return end end
        call("FIRE::START_ENTITY_FIRE", "h,f32,i32,i32->", v, 1.0, 0, 0); Fly.leave("keep", v, 2.5, true); spread(v, 0.6, 0.5); run(v)
        if H.cfg.carWreck > 0 then table.insert(CAR.lit, { car = v, at = now(), look = now() + 0.5, n = 0, told = {}, engine = math.clamp(call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", v) or 1, 0.05, 1) }) end
        log("Confringo: the vehicle burns on")
    end)
    later(1.6, v, "fire at the tail", function() spread(v, -0.7, 0.5) end)
end

-- ---- the other three ----
local function depulso(v: any, dx: number, dy: number)
    if bike(v) then unseat(v, "Depulso", dx, dy); return end
    glass(v); if doors(v) > 4 then later(0.1, v, "the bonnet", function() open(v, 4) end) end
    if sitting(v, -1) then later(0.3, v, "horn", function() horn(v, 700) end) else later(0.4, v, "alarm", function() alarm(v) end) end
end
local function levioso(v: any)
    local first = true
    local function spin() local e = H.cars[v]; local p = sitting(v, -1); if not e or e.kind ~= "levioso" or not p then return end
        call("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", p, v, GAS, 900); if first then first = false; horn(v, 1300) end; later(1.0, v, "wheels", spin) end
    later(0.5, v, "wheels", spin)
    later(0.7, v, "hazard lights", function() if H.cars[v] then call("VEHICLE::SET_VEHICLE_INDICATOR_LIGHTS", "h,b,b->", v, true, true) end end)
    later(9, v, "hazard lights off", function() call("VEHICLE::SET_VEHICLE_INDICATOR_LIGHTS", "h,b,b->", v, false, false) end)
end
local function accio(v: any) -- the pull is the spell; a door comes off only once the vehicle is on its way
    local c, m = where(v), where(me); if not c or not m or ripped[v] or bike(v) then return end
    if math.sqrt((c[1] - m[1]) ^ 2 + (c[2] - m[2]) ^ 2) < 12 or doors(v) < 2 then return end -- only a hard pull from some way off
    brake(v, 4000)
    local n = 0; local function look() local e = H.cars[v]; n += 1; if not e or e.kind ~= "accio" or e.held then return end
        if e.far > 5 then ripped[v] = now(); off(v, side(v, where(me))); log("Accio: a door comes off on the way") elseif n < 12 then later(0.12, v, "a door", look) end end
    later(0.2, v, "a door", look)
end

-- ---- Accio: the whole vehicle comes to you ----
local PULL = { most = 26, grab = 30, near = 2.6, low = 0.55, gap = 3.2, rise = 9, hops = { 2.2, 4.4 } } -- m/s, m/s2, how hard it brakes near you, m off the road, m between you and its nearest end, m/s up, m over what is in the way
local PEOPLE, SOLID = 4 + 8, 1 + 2 + 16
local function pull(e: any, who: any, x: number, y: number, z: number, age: number, down: boolean)
    local v = e.ped; local m = where(who); if not m then return end
    local t = now(); local dx, dy = m[1] - x, m[2] - y; local d = math.max(0.01, math.sqrt(dx * dx + dy * dy)); dx /= d; dy /= d
    if not e.pull then
        local half = math.max(H.half(v), 1); e.pull = { half = half, best = d, at = t, hop = 0, till = 0 }
        e.stop = math.min(math.max(5.5, half + PULL.gap), math.max(half + 1.8, d - 1.5)); call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", v, false)
    end
    local q = e.pull; local left = d - e.stop
    local own = H.speedOf(who); local away = math.max(0, -(own[1] * dx + own[2] * dy)) -- you move off (on foot, in a car, on the broom): it comes after you
    local want = math.min(PULL.most * math.clamp(math.sqrt(1800 / e.m), 0.5, 1), 4 + age * PULL.grab, left * PULL.near); want = math.max(want, 0) + math.min(away, 25)
    if left < q.best - 0.3 then q.best, q.at = left, t end
    local g = H.ground(x, y, z); if g and math.abs(g + e.off - e.base) < 2.5 then e.base += (g + e.off - e.base) * 0.25 end
    local why: any = nil
    if left <= 0.3 then q.here = q.here or t end
    if left <= 0.3 and not (down and t - q.here < 1) then why = "finished" elseif t - q.at > 1.6 and left > 0.3 then why = "it comes no nearer" end
    if left > 0.3 and not why then
        local see = math.min(q.half + 1.5 + want * 0.22, d - 1); local a = { x, y, e.base + 0.3 }; local b = { x + dx * see, y + dy * see, a[3] }
        local hit, body = H.ray(v, a, b, PEOPLE)
        if hit and not (body and call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", body, false) == v) then why = "somebody in the way" -- whoever sits in it does not count
        elseif H.ray(v, a, b, SOLID) == true then local over: number? = nil -- a kerb, a slope, a parked car: up and over it, if there is room
            for _, up in ipairs(PULL.hops) do if up >= q.hop and H.ray(v, { x, y, a[3] + up }, { b[1], b[2], a[3] + up }, SOLID) == false and H.ray(v, { x, y, z + 0.5 }, { x, y, e.base + up + 1.2 }, SOLID) == false then over = up; break end end
            if over then if q.hop < over then q.hop = over; q.hops = (q.hops or 0) + 1 end; q.till = left - see - q.half; q.shut = nil
            else q.shut = q.shut or t; want = math.min(want, 2); if t - q.shut > 0.5 then why = "something in the way" end end
        else q.shut = nil; if q.hop > 0 and left < math.max(q.till, 1.5) then q.hop = 0 end end
    end
    local low = PULL.low + math.min(0.5, math.max(left, 0) * 0.02); local up = e.base + math.max(low, q.hop) - z
    if q.hop > 0 and up > 0.7 then want = math.min(want, 5) end -- first up, then over
    if why then
        local k = d > q.half + 3 and math.min(want, 1.2) or 0; call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, dx * k, dy * k, -0.5) -- it lands with a thud, not on your toes
        if q.hops then log(string.format("Accio: the vehicle went over something, %d times", q.hops)) end
        CAR.release(e, why); return
    end
    local damp = math.exp(-5 * age)
    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, dx * want + e.v0[1] * damp, dy * want + e.v0[2] * damp, math.clamp(up * 6, -4, PULL.rise))
    local b = Fly.axes(v); local turn = 0 -- whichever end is nearer swings round to you
    if b then local s = b[2][1] * dx + b[2][2] * dy < 0 and -1 or 1; turn = math.clamp((b[2][1] * dy - b[2][2] * dx) * s * 3, -1.8, 1.8) * math.min(1, age * 3) end
    call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", v, 0, 0, turn)
end
local MORE: { [string]: (any, number, number) -> () } = { stupefy = stall, expelliarmus = disarm, incendio = incendio, confringo = confringo, depulso = depulso, levioso = levioso, accio = accio }

local broken = false
local function fault(what: string, e: any) broken = true; log("more for vehicles: switched off, " .. what .. ": " .. tostring(e)); pcall(Cars.clear) end
function Cars.clear() table.clear(plan); table.clear(fires); table.clear(ripped); for v in pairs(table.clone(cold)) do wake(v, "the wand stops") end end
function Cars.tick()
    if broken then return end
    if not (next(plan) or next(cold) or next(fires)) then return end
    local ok, e = pcall(function()
        local t, n = now(), 0
        for i = #plan, 1, -1 do local q = plan[i]; if q and t >= q.at and n < 4 then table.remove(plan, i); n += 1; if q.v == nil or there(q.v) then q.f() end end end -- at most four things a frame
        coldTick(); smoke()
    end); if not ok then fault("later on", e) end
end
function Cars.setup(h: any)
    H = h; Fly, call, log, now, CAR = h.fly, h.call, h.log, h.now, h.car
    CAR.pull = function(...) local ok, e = pcall(pull, ...); if not ok then CAR.pull = nil; log("Accio on vehicles: back to the plain pull, " .. tostring(e)) end; return ok end
    for id, more in pairs(MORE) do local first = CAR[id]
        CAR[id] = function(v: any, who: any, ...)
            local fit = Cars.on and not broken and CAR.is(v) and h.unfitCar(v, who, id) == nil; local a, b = fit and where(v), fit and where(who)
            if fit then me = who end; first(v, who, ...)
            if not a or not b or not there(v) then return end
            local dx, dy = a[1] - b[1], a[2] - b[2]; local l = math.max(0.01, math.sqrt(dx * dx + dy * dy))
            local ok, e = pcall(more, v, dx / l, dy / l); if not ok then fault(id, e) end
        end
    end
end
return Cars
