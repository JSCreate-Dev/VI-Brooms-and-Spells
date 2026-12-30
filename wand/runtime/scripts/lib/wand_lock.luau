--!strict
-- Lock-on: the next spells go to the one you hit, without aiming anew, until you let go. The camera stays yours; only the spells follow.
-- Whom you hit is locked by itself for a while; the key (wand menu, "Lock on / let go") locks whoever is under the crosshair for as long as you like.
-- It only answers one question of the wand's own search (get). Nothing is drawn on anybody. Switched off, or after a fault here, aiming is exactly as before.
-- Licence: GPL-3.0, see LICENSE in the repository.
local Lock: any = { on = true, p = nil }
local H: any, Four: any, Fly: any, call: any, log: any, now: any, CAR: any
type V = { number }
local STAY = 9 -- s after the last hit, when it locked by itself
local FAR, WIDE, LOST = 45, math.cos(math.rad(75)), 1.6 -- m; further to the side than this it is not used, and after so many seconds it ends
local NEARBY = math.cos(math.rad(14)) -- within this the lock wins over somebody else under the crosshair
local MORE = 3.5 -- s Levioso waits longer while you choose or have chosen another spell

local STICK = { vise.joaat("INPUT_LOOK_BEHIND"), vise.joaat("INPUT_PING"), vise.joaat("INPUT_PING_SP") } -- what the game does with the right stick's click
local function alive(p: any): boolean return call("ENTITY::DOES_ENTITY_EXIST", "h->b", p) == true and call("ENTITY::IS_ENTITY_DEAD", "h->b", p) ~= true end
local function where(p: any): any
    if Lock.car then local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true); return x and { x, y, z + 0.4 } or nil end
    return H.chest(p)
end
local function side(c: V, o: V, f: V): number local x, y, z = c[1] - o[1], c[2] - o[2], c[3] - o[3]; return (x * f[1] + y * f[2] + z * f[3]) / math.max(0.01, math.sqrt(x * x + y * y + z * z)) end
function Lock.free(why: string) if Lock.p then log("lock-on ends: " .. why) end; Lock.p, Lock.hard = nil, false end
local function set(p: any, hard: boolean)
    if Lock.p ~= p then Lock.p, Lock.car, Lock.hard = p, CAR.is(p), hard; Lock.look, Lock.lost = 0, nil; log(string.format("lock-on: a %s, %s", Lock.car and "vehicle" or "person", hard and "with the key" or "just hit")) end
    Lock.hard = Lock.hard or hard; Lock.till = now() + STAY
end
function Lock.hit(p: any) if Lock.on and alive(p) and not (Lock.hard and Lock.p ~= p) then set(p, false) end end
function Lock.get(me: any, o: V, f: V): any -- whom the next spell is meant for, or nil: search as always
    local p = Lock.p; if not p or not Lock.on or not alive(p) then return nil end
    local c = where(p); if not c then return nil end; local k = side(c, o, f); if k < WIDE then return nil end
    if Lock.hard or k > NEARBY then return p end
    local hit, e = H.ray(me, o, { o[1] + f[1] * 36, o[2] + f[2] * 36, o[3] + f[3] * 36 }, 1 + 2 + 4 + 8 + 16) -- clearly aiming at somebody else
    if hit and e and e ~= p and (CAR.is(e) or call("ENTITY::IS_ENTITY_A_PED", "h->b", e) == true) and not (Lock.car and call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", e, false) == p) then return nil end
    return p
end
function Lock.linger(e: any): number return Lock.on and Lock.p == e.ped and (H.menu.isOpen() or H.selected() ~= "levioso") and MORE or 0 end
local function key(me: any)
    local old = Lock.p; Lock.p = nil; local miss = H.cfg.miss; H.cfg.miss = 2.5; local ok, p = pcall(H.find, me); H.cfg.miss = miss; Lock.p = old
    if ok and p and p ~= old and alive(p) then Lock.p = nil; set(p, true) elseif old then Lock.free("your key") else log("lock-on: nobody there") end
end
function Lock.tick(me: any)
    if not Lock.on then if Lock.p then Lock.free("switched off") end; return end
    if me and H.menu.hit("lock") and not (vise.input.pad_is_down("LS") or vise.input.pad_is_down("LB")) then key(me) end -- both sticks: the game's focus mode
    if Lock.p or vise.input.pad_is_down("RS") == true then for _, c in ipairs(STICK) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, true) end end -- the right stick's click must not turn the camera round
    local p = Lock.p; if not p then return end; local t = now()
    if t < Lock.look then return end; Lock.look = t + 0.15
    if not alive(p) then Lock.free("gone"); return end
    if not Lock.hard and t > Lock.till then Lock.free("a while without a hit"); return end
    local c = where(p); if not c or not me then Lock.free("gone"); return end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true); if not x then return end
    if (c[1] - x) ^ 2 + (c[2] - y) ^ 2 + (c[3] - z) ^ 2 > FAR * FAR then Lock.free("too far away"); return end
    local seen = call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,b,b->b", me, p, true, false) == true
    local cam = H.cam(); local f = cam and cam.f; local ok = seen and not (f and side(c, cam.p, f) < WIDE)
    if ok then Lock.lost = nil else Lock.lost = Lock.lost or t; if t - Lock.lost > LOST then Lock.free(seen and "you looked away" or "out of sight") end end
end
function Lock.clear() Lock.free("the wand is away") end
function Lock.setup(h: any, four: any)
    H, Four = h, four; Fly, call, log, now, CAR = h.fly, h.call, h.log, h.now, h.car
    for _, s in ipairs(h.spells) do local id = s.id
        if id ~= "avada" then
            local person, car = h.hit[id], CAR[id]
            if person then h.hit[id] = function(p: any, me: any, ...) person(p, me, ...); if Lock.p == p or h.fx[p] or call("PED::IS_PED_RAGDOLL", "h->b", p) == true then Lock.hit(p) end end end
            if car then CAR[id] = function(v: any, me: any, ...) local fit = CAR.is(v) and h.unfitCar(v, me, id) == nil; car(v, me, ...); if fit then Lock.hit(v) end end end
        end
    end
    h.menu.early = function(n: number, before: number?): boolean
        local s = h.spells[n]; local b = before and h.spells[before]; local c = four.combo; if not (s and c and c.early) then return false end
        return c.early(s.id, Lock.on and Lock.p or nil, b ~= nil and b.id == "levioso" and s.id ~= "levioso")
    end
    Fly.lock = Lock
end
return Lock
