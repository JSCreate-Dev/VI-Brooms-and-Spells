-- Broom Flight v0.18.0 for GTA VI (VISE Luau).
-- Flight feel modelled on open-world broom flying: hover in place, fly where the camera looks, climb / dive, boost that drains and refills.
-- Moves the player the way GTA-6-Webshooters by dreddsy does: he rides a hidden "carrier" object that the script moves each frame.
-- Licence: GPL-3.0. The brooms, riding moves and sounds are not part of the source: the installer makes them from your own Hogwarts Legacy.
--
-- KEYS: all of them can be changed in the game. F6 opens the menu (brooms, settings, keys); the defaults are in the list below.
--
-- Only runs its flight code while you are on the broom; when off it only checks the keys.

local CFG = {
    cruise = 18,        -- m/s top speed without boost
    boost = 45,         -- m/s top speed while boosting (162 km/h)
    boostAccel = 2.2,   -- times accel while boosting: 18 to 45 m/s takes as long as 18 to 40 did in v0.15.0
    accel = 9,          -- m/s2 towards the wanted speed
    brake = 5,          -- m/s2 slow-down with no input (you hover once stopped)
    climb = 8,          -- m/s straight up / down with Space / Ctrl
    boostDrain = 0.125, -- eight seconds of boost from full
    boostFill = 0.12,   -- refill per second when not boosting
    bankMax = 35,       -- degrees of roll in turns
    pitchMax = 30,      -- degrees of nose up / down
    seatUp = 0.0,       -- player height on the carrier (m), tune if he floats or sinks
    landSpeed = 4,      -- below this speed, touching the ground ends the flight
    carThrow = 15,      -- m/s of a vehicle driving into you that throws you off, 54 km/h
}
-- Steering: A / D (left stick) turn the broom, the mouse (right stick) aims it, speed is kept through turns.
-- One row per flight stage, as Hogwarts Legacy splits hover / fast flight / boost.
--   turn  = deg/s a held key turns     | react = how fast that turn builds up (1/s)
--   grip  = how fast travel direction follows the nose (1/s): higher = less sideways drift
local STEER = {
    -- turn: Hogwarts' yaw interp speed (hover 1.2-1.8, passive 0.86, turbo 0.69) x 90 deg of full stick.
    -- react: builds up softly like its yaw spring; its own 0.45 s half-life (1.5/s) feels late on keys, so quicker here.
    hover = { turn = 135, react = 4.5, grip = 6 },
    fly   = { turn = 77,  react = 3.5, grip = 4.5 },
    boost = { turn = 62,  react = 3,   grip = 3.5 },
    release = 1.6,      -- the turn stops this much faster than it starts
    slide = 5,          -- m/s sideways at most (Hogwarts' own limit)
    halt = 26,          -- m/s2 with the brake held: from boost to a stop in under two seconds, from cruise in 0.7. Works with W or boost still held
    rear = 26,          -- degrees the nose comes up while braking hard
    -- brake drift: brake and turn at speed. The nose swings round, the broom slides on; let go of the brake and it shoots out along the nose
    drift = { turn = 135, react = 6, grip = 1.0, from = 7, till = 4.5, brake = 6, slide = 26, bank = 1.5, out = 0.9, kick = 2.8 }, -- brake: and 0.08 more for every m/s
    mouse = 5,          -- how eagerly the nose chases the mouse aim (1/s)
    mouseMax = 1.7,     -- mouse may turn this much faster than the keys
    bank = 42,          -- degrees of roll in the hardest turn
    camRoll = 0.18,     -- share of that roll the camera shows
    reverse = 0.35,     -- backwards speed, share of cruise
}
-- With a controller the broom flies like the game's planes: right trigger throttle, left trigger brake, the left stick
-- banks and lifts the nose, X / B are the rudder. The nose stays where you leave it, and it coasts when you let go.
-- Below "hover" m/s it handles like a helicopter instead, so it can stop, rise, sink and land.
local PLANE = {
    bank = 50,          -- degrees of roll with the stick right over
    bankIn = 4.5,       -- how fast it rolls in and out (1/s)
    turn = 0.9,         -- turning in a full bank, times the "turn" numbers above
    pull = 0.6,         -- pulling the nose up in a bank tightens the turn by this share
    pitch = 62,         -- degrees a second the nose moves
    pitchMax = 65,      -- steepest climb or dive
    show = 45,          -- steepest the rider is drawn
    rudder = 32,        -- degrees a second
    coast = 1.4,        -- m/s2 lost with the throttle closed
    brake = 26,         -- m/s2 with the left trigger fully in
    hover = 7,          -- m/s
    slope = 0.3,        -- how much a dive speeds it up and a climb slows it down
    camera = 7,         -- how closely the camera follows the nose (1/s)
    lead = 0.6,         -- how much it turns along with the broom instead of trailing behind it
}

local function log(s) vise.log("broom: " .. s) end
local UI = require("hogwarts_ui")({ -- keys, menu and everything on screen; these are the defaults
    { id = "mount", label = "Get on / get off", key = "F1", pad = "LB+DPAD_LEFT" },
    { id = "off", label = "Get off (while riding)", key = "", pad = "Y" },
    { id = "menu", label = "This menu", key = "F6", pad = "LB+DPAD_DOWN" },
    { id = "next", label = "Next broom (while riding)", key = "R", pad = "RB" },
    { id = "fwd", label = "Fly forward / throttle", key = "W", pad = "RT" },
    { id = "back", label = "Slow down / back", key = "S", pad = "LT" },
    { id = "left", label = "Turn left", key = "A", pad = "LSTICK_LEFT" },
    { id = "right", label = "Turn right", key = "D", pad = "LSTICK_RIGHT" },
    { id = "up", label = "Climb / nose up", key = "SPACE", pad = "LSTICK_DOWN" },
    { id = "down", label = "Dive / nose down", key = "CTRL", pad = "LSTICK_UP" },
    { id = "rud_l", label = "Rudder left", key = "", pad = "X" },
    { id = "rud_r", label = "Rudder right", key = "", pad = "B" },
    { id = "boost", label = "Boost", key = "SHIFT", pad = "A" },
    { id = "roll_l", label = "Barrel roll left", key = "Q", pad = "LB+LSTICK_LEFT" },
    { id = "roll_r", label = "Barrel roll right", key = "E", pad = "LB+LSTICK_RIGHT" },
    { id = "camera", label = "Flight camera on / off", key = "K", pad = "LB+Y" },
    { id = "distance", label = "Camera distance", key = "L", pad = "LB+X" },
    { id = "endless", label = "Unlimited boost on / off", key = "B", pad = "LB+A" },
    { id = "tune", label = "Adjust your grip", key = "F2", pad = "LB+RS" },
})
local failed = {}
local function call(name, sig, ...)
    local r = table.pack(pcall(vise.native.call, name, sig, ...))
    if not r[1] then
        if not failed[name] then failed[name] = true; log(name .. " failed: " .. tostring(r[2])) end
        return nil
    end
    if name == "VISE::_CREATE_OBJECT" and r[2] ~= 1 and not failed.refused then failed.refused = true; log("VISE refused to create a prop, answer " .. tostring(r[2])) end
    return table.unpack(r, 2, r.n)
end
local function now() return vise.time.clock() end
local function playerPed() return call("PLAYER::PLAYER_PED_ID", "->h") end

-- ---- vectors ----
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function len(a) return math.sqrt(dot(a, a)) end
local function add(a, b, k) k = k or 1; return { a[1] + b[1] * k, a[2] + b[2] * k, a[3] + b[3] * k } end
local function mul(a, k) return { a[1] * k, a[2] * k, a[3] * k } end
local function unit(a, d) local l = len(a); if l < 1e-5 then return d or { 0, 1, 0 } end return mul(a, 1 / l) end
local function flat(a) return { a[1], a[2], 0 } end
local function lerp(a, b, k) return a + (b - a) * math.clamp(k, 0, 1) end
local function angleDiff(a, b) local d = (b - a) % (2 * math.pi); if d > math.pi then d -= 2 * math.pi end return d end

-- ---- ray (same flags as Web Shooters: world, vehicles, objects; skip things without collision) ----
local SOLID = 1 + 2 + 16
local bHit, bPos, bNor, bEnt = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)
local function ray(a, b, ped)
    local id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", a[1], a[2], a[3], b[1], b[2], b[3], SOLID, ped, 4)
    if not id then return nil end
    buffer.fill(bHit, 0, 0); buffer.fill(bEnt, 0, 0)
    call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,i32->i32", id, bHit, bPos, bNor, bEnt, 0)
    if buffer.readu8(bHit, 0) == 0 then return nil end
    local p = { buffer.readf32(bPos, 0), buffer.readf32(bPos, 4), buffer.readf32(bPos, 8) }
    local n = { buffer.readf32(bNor, 0), buffer.readf32(bNor, 4), buffer.readf32(bNor, 8) }
    return p, n, len(add(p, a, -1)), buffer.readstring(bEnt, 0, 16)
end
local NOBODY = string.rep("\0", 16)
local Wand: any = { askAt = -9, k = 0, spare = 0, towAt = -9 } -- the wand script aims from the broom: on, course (the way he keeps flying), k: 0..1 how far the right hand is off the handle
function Wand.tows(e) return e ~= nil and e == Wand.tow and now() - Wand.towAt < 0.5 end
local function carSpeed(e) -- velocity of the vehicle a ray hit; nil for everything else
    if not e or e == NOBODY or not call("ENTITY::DOES_ENTITY_EXIST", "h->b", e) or not call("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", e) then return nil end
    local x, y, z = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", e, -1)
    return x and { x, y or 0, z or 0 } or nil
end

-- ---- camera direction ----
local function camera()
    local ok, rx, _, rz = pcall(vise.native.call, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    if not ok or type(rx) ~= "number" then return nil end
    -- GTA VI 1.0.2.1 returns radians here (VISE validator), used as they are
    local f = { -math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx) }
    local r = { math.cos(rz), math.sin(rz), 0 }
    return f, r
end

-- ---- aim: gameplay camera (mouse) + what A / D turned ----
local Aim = { off = 0, low = 0 }
local function wrap(a) a = (a + math.pi) % (2 * math.pi) - math.pi; return a end
local LOOK = { 0xA987235F, 0xD2047988 } -- INPUT_LOOK_LR, INPUT_LOOK_UD
local function looking()
    for _, h in ipairs(LOOK) do
        local v = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, h)
        if type(v) == "number" and math.abs(v) > 0.002 then return true end
    end
    return false
end
-- Reads the camera once per tick. A camera that swings round on its own must not steer:
-- once look input has been seen working, camera movement without it is cancelled out.
local function aimTick()
    local ok, rx, _, rz = pcall(vise.native.call, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    if not ok or type(rx) ~= "number" then return false end
    local moved = Aim.cam and wrap(rz - Aim.cam) or 0
    local look = looking()
    if look then Aim.lookAt = now(); if math.abs(moved) > 0.0005 then Aim.proven = true end end
    if Aim.proven and now() - (Aim.lookAt or -9) > 0.25 then Aim.off = wrap(Aim.off - moved) end
    Aim.tilt = (Aim.tilt or 0) * 0.94 -- left over from flying with the controller, fades out
    if Aim.low ~= 0 then -- goes again only while he moves the view that way himself, so nothing ever moves by itself
        local d = rx - (Aim.rx or rx); if d * Aim.low < 0 then Aim.low = math.sign(Aim.low) * math.max(0, math.abs(Aim.low) - math.abs(d) * 0.7)
        elseif look and math.abs(d) < 1e-5 and math.abs(call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, LOOK[2]) or 0) > 0.05 then Aim.low *= 0.96 end -- the game's camera is at its end
    end
    Aim.cam = rz; Aim.rx = rx; Aim.pitch = math.clamp(rx + Aim.tilt + Aim.low, -1.4, 1.4); Aim.yaw = wrap(rz + Aim.off)
    return true
end
local function aimVectors()
    if not Aim.yaw then return nil end
    local y, p = Aim.yaw, Aim.pitch
    return { -math.sin(y) * math.cos(p), math.cos(y) * math.cos(p), math.sin(p) }, { math.cos(y), math.sin(y), 0 }
end

-- ---- controls ----
local J = vise.joaat
local BLOCK = { J("INPUT_ATTACK"), J("INPUT_ATTACK2"), J("INPUT_AIM"), J("INPUT_JUMP"), J("INPUT_DUCK"), J("INPUT_SPRINT"),
    J("INPUT_MELEE_ATTACK_LIGHT"), J("INPUT_MELEE_ATTACK_HEAVY"), J("INPUT_ENTER"), J("INPUT_PARACHUTE_DEPLOY"), J("INPUT_PARACHUTE_DETACH"),
    J("INPUT_COVER"), J("INPUT_RELOAD"), J("INPUT_MELEE_FIRE"), J("INPUT_MELEE_GRAPPLE"), J("INPUT_PING"), J("INPUT_PICKUP") }

local function soft(v) return v * (0.45 + 0.55 * v * v) end -- fine control near the middle of the stick
local function stick(fast)
    local x, y = math.clamp(UI.pull("right") + UI.pull("rud_r") - UI.pull("left") - UI.pull("rud_l"), -1, 1), UI.pull("fwd") - UI.pull("back")
    local m = math.sqrt(x * x + y * y)
    if fast and m > 0 and m < 1 then -- a stick held partly: finer control while boosting
        local t0, v0, m0, t1, v1, m1 = 0, 0, 0.1639, 0.9, 0.685, 1.5402
        if m > 0.9 then t0, v0, m0, t1, v1, m1 = 0.9, 0.685, 1.5402, 1, 1, 5.1318 end
        local d = t1 - t0; local u = (m - t0) / d; local u2, u3 = u * u, u * u * u
        local out = (2 * u3 - 3 * u2 + 1) * v0 + (u3 - 2 * u2 + u) * d * m0 + (3 * u2 - 2 * u3) * v1 + (u3 - u2) * d * m1
        x, y = x / m * out, y / m * out
    end
    local l = math.sqrt(x * x + y * y); if l > 1 then x /= l; y /= l end
    return x, y
end

local ALIGN_BLOCK = {
    0x4CF871D0, -- phone
    0x0F39B3D4, -- radar mode
    0x972F8D1E, -- character wheel
    0xE8342FF2, -- multiplayer info
    0x580C4473, -- HUD special
    0xF1301666, -- vehicle headlight
    0xAC4BD4F1, -- wheel menu
    0xD9D0E1C0, -- jump
    0x8FFC75D6, -- sprint
    0xCEFD9220, -- enter vehicle
    0x07CE1E61, -- attack
    0xF84FA74F, -- aim
    0xB2F377E8, -- melee
    0xE30CD707, -- reload
    0xDE794E3E, -- cover
    0xDB096B85, -- duck
    0x06052D11, -- dive
    0x7DCA9C75, -- talk
    0xB73BCA77, -- context
    0xF19BE385, -- context secondary
    0x9469BE68, -- draw weapon
    0xCEE12B50, -- special ability
    0xD0842EDF, -- next weapon
    0xF78D7337, -- previous weapon
    0x7F8D09B8, -- next camera
    0x9959A6F0, -- look behind
    0xF8982F00, -- lock-on
    0xF63A17F9, 0x26A18F47, 0x09A92B8B, -- lock-on options
    0xF6BB7378, 0x424BD2D2, -- interact
    0xFEFAB9B4, -- vehicle exit
    0x63A0D258, -- horn
    0x65D24C98, -- handbrake
    0x22E0F7E7, 0x9785CE13, -- radio
    0x889A626F, -- vehicle weapon
    0x4D8FB4C1, 0xFDA83190, -- move
}

-- ---- state ----
local B = { on = false, v = { 0, 0, 0 }, p = { 0, 0, 0 }, yaw = 0, pitch = 0, roll = 0, meter = 1, boosting = false }
local HUD = { meter = nil, boosting = false }
-- Crashes. knock: m/s straight into something that throws him off; hard: from here the angle no longer matters much, and it hurts more;
-- floor: the same for the ground (only a boosted dive is that fast, a landing never); water: a dive into it; person: him, too, when he hits somebody
local Fall: any = { calls = true, mode = "full", hits = {}, feel = 1, LIMITS = {
    full = { knock = 11, hard = 24, share = 0.5, floor = 22, water = 14, person = 26 },
    deadly = { knock = 11, hard = 24, share = 0.5, floor = 22, water = 14, person = 26 }, -- as full, but the fall can kill
    light = { knock = 28, hard = 99, share = 0.7, floor = 35, water = 28, person = 99 } } }

local Stop: any = { k = 0, drift = 0, lines = 0, at = 0 } -- the brake: k and drift 0..1 how far he leans into it
-- Up to v0.17.0 this also called PLAYER::SET_PLAYER_INVINCIBLE. In 1.0.2.1 that only holds a fighting stance and protects nobody (VISE's own notes), so riding never made him invincible
-- and a crash could kill. Real protection is ENTITY::SET_ENTITY_INVINCIBLE, used here for one thing only: from being thrown off until he is down and still
function Fall.guard(ped, on)
    if on == (Fall.guarded ~= nil) then return end
    if on and Fall.mode == "deadly" then return end
    local who = on and ped or Fall.guarded; Fall.guarded = on and ped or nil
    if who and (on or call("ENTITY::DOES_ENTITY_EXIST", "h->b", who) == true) then call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", who, on) end
end
local function invincible(ped, on)
    call("PED::SET_PED_CAN_RAGDOLL", "h,b,i32->", ped, not on, 2)
end

-- ---- carrier: hidden object the player is attached to (Web Shooters' proven trick) ----
local CARRIER = "prop_am_orn_clown_01b"
local car = { phase = "idle", t = 0 }
local function deleteEntity(h)
    if h and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) then local b = buffer.create(16); buffer.writestring(b, 0, h, 16); call("ENTITY::DELETE_ENTITY", "buf->", b) end
end
local function carrierTick(ped) -- returns true once ready
    if car.phase == "ready" then
        if call("ENTITY::DOES_ENTITY_EXIST", "h->b", car.h) then return true end
        car.h = nil; car.phase = "idle"
    end
    local hash = vise.mm3_64(CARRIER)
    if car.phase == "idle" then car.phase = "load"; car.t = now() end
    if car.phase == "load" then
        if call("STREAMING::HAS_MODEL_LOADED", "u64->b", hash) then
            local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
            car.p = { x, y, z - 9 }; car.phase = "find"; car.t = now()
            call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", hash, x, y, z - 9, false)
        else
            call("STREAMING::REQUEST_MODEL", "u64,i32->", hash, 0)
            if now() - car.t > 20 then car.phase = "idle"; log("carrier model slow to load, trying again") end
        end
    elseif car.phase == "find" then
        local o = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", car.p[1], car.p[2], car.p[3], 0.9, hash, false, false, true)
        if o and call("ENTITY::DOES_ENTITY_EXIST", "h->b", o) then
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", o, true, true)
            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o, false)
            call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", o, false, false, false)
            call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", o, true)
            car.h = o; car.phase = "ready"; log("carrier ready"); return true
        elseif now() - car.t > 5 then car.phase = "idle"; log("carrier not created, trying again") end
    end
    return false
end

-- ---- the brooms ----
local BROOMS = { "hl_broom_moontrimmer", "hl_broom_darkwizard", "hl_broom_silverarrow", "hl_broom_house", "hl_broom_wildfire", "hl_broom_windwisp", "hl_broom_yewweaver" }
local broom = { selected = 1, phase = "idle", t = 0, forward = 0, height = 0, side = 0, poses = {} }
-- Average hand-midpoint displacement measured from the actual retargeted Hogwarts
-- clips, relative to hover. GTA raw axes, metres; see measure_grip.py.
-- Hover calibration is untouched. These are placement corrections, not new clips.
local GRIP = {
    fwd = {-0.1544, 0.3146, -0.0383}, sl = {-0.1491, 0.2994, -0.0400},
    sr = {-0.1625, 0.2994, -0.0382}, sup = {-0.1535, 0.3007, -0.0361}, sdn = {-0.1546, 0.2855, -0.0337},
    fl = {-0.1220, 0.3173, -0.0455}, fr = {-0.1814, 0.3244, -0.0355},
    fup = {-0.1539, 0.3061, -0.0348}, fdn = {-0.1556, 0.2978, -0.0371},
    tfwd = {-0.1617, 0.0644, 0.0612}, tl = {-0.1457, 0.0707, 0.0636}, tr = {-0.1890, 0.0747, 0.0681},
    tup = {-0.1616, 0.0888, 0.0608}, tdn = {-0.1621, 0.0535, 0.0687},
}
broom.grip = {0, 0, 0}; broom.gripTarget = {0, 0, 0}
local BROOM_STORAGE = "broom_flight.placement.v3"
local placements = {}
local legacyPlacements = {}
if vise.storage and vise.storage.get then
    local ok,old=pcall(vise.storage.get,"broom_flight.placement.v1")
    if ok and type(old)=="table" and type(old.positions)=="table" then
        for _,model in ipairs(BROOMS) do
            local p=old.positions[model]
            if type(p)=="table" and type(p.forward)=="number" and type(p.height)=="number"
                and p.forward==p.forward and p.height==p.height and math.abs(p.forward)<=5 and math.abs(p.height)<=5 then
                legacyPlacements[model]={forward=p.forward,height=p.height}
            end
        end
    end
end
local cameraPreferences = { enabled = true, preset = 2 }
local endlessBoost = false
local flipNose = false -- controller: stick forward lifts the nose
local sprayOn = true -- water spray and dust when flying low
local saveDue = nil
local function validOffset(v)
    return type(v) == "number" and v == v and math.abs(v) <= 5
end
local function rememberPlacement()
    placements[BROOMS[broom.selected]] = { forward = broom.forward, height = broom.height, side = broom.side, poses = broom.poses }
end
local function savePlacement()
    rememberPlacement()
    if not (vise.storage and vise.storage.set) then log("placement save unavailable: storage API missing"); return false end
    local ok, result = pcall(vise.storage.set, BROOM_STORAGE, { selected = BROOMS[broom.fallback or broom.selected], positions = placements, moonSeen = true, seatFit = true, endless = endlessBoost, flip = flipNose, spray = sprayOn, crash = Fall.mode, call = Fall.calls, camera = { chosen = true, enabled = cameraPreferences.enabled, preset = cameraPreferences.preset } })
    if not ok or result == false then log("placement save failed: " .. tostring(result)); return false end
    saveDue = nil
    log(string.format("saved %s: forward %.2f height %.2f", BROOMS[broom.selected], broom.forward, broom.height))
    return true
end
local function restorePlacement()
    local p = placements[BROOMS[broom.selected]]
    broom.forward = p and p.forward or 0
    broom.height = p and p.height or 0
    broom.side=p and p.side or 0; broom.poses=p and p.poses or {}; broom.trimNow=nil
end
local function loadPlacement()
    if not (vise.storage and vise.storage.get) then return end
    local ok, saved = pcall(vise.storage.get, BROOM_STORAGE)
    if not ok or type(saved) ~= "table" then
        -- Migrate selected model and camera; old model-origin offsets are not
        -- grip trims. Keep the old storage key intact for rollback.
        ok,saved=pcall(vise.storage.get,"broom_flight.placement.v2")
        if not ok or type(saved)~="table" then ok,saved=pcall(vise.storage.get,"broom_flight.placement.v1");if ok and type(saved)=="table" then saved={selected=saved.selected,camera=saved.camera,positions={}} end end
        if not ok or type(saved)~="table" then return end
        -- Start the new geometry fit without offsets tuned against the old tilt.
        saved={selected=saved.selected,camera=saved.camera,positions={}}
    end
    if type(saved.positions) == "table" then
        for _, model in ipairs(BROOMS) do
            local p = saved.positions[model]
            if type(p) == "table" and validOffset(p.forward) and validOffset(p.height) then
                local poses={}
                for _,key in ipairs({"hover","flight","boost","left","right","other_hover","other_flight","other_boost","other_left","other_right"}) do
                    local src=type(p.poses)=="table" and p.poses[key] or nil
                    if type(src)=="table" then
                        local dest={}
                        for _,field in ipairs({"side","forward","height","pitch","yaw"}) do
                            local v=src[field];dest[field]=validOffset(v) and v or 0
                            if field=="pitch" or field=="yaw" then dest[field]=type(v)=="number" and v==v and math.abs(v)<=30 and v or 0 end
                        end
                        if saved.seatFit or model:sub(1,3)~="hl_" or not key:find("hover") then poses[key]=dest end
                    end
                end
                placements[model] = { forward = p.forward, height = p.height, side=validOffset(p.side) and p.side or 0, poses=poses }
            end
        end
    end
    if saved.moonSeen then for i, model in ipairs(BROOMS) do if model == saved.selected then broom.selected = i end end end -- older saves start on the new broom
    endlessBoost = saved.endless == true
    flipNose = saved.flip == true
    sprayOn = saved.spray ~= false
    Fall.calls = saved.call ~= false
    if saved.crash == "light" or saved.crash == "off" or saved.crash == "deadly" then Fall.mode = saved.crash end
    if type(saved.camera) == "table" then
        if type(saved.camera.enabled) == "boolean" and saved.camera.chosen then cameraPreferences.enabled = saved.camera.enabled end
        local index = saved.camera.preset
        if type(index) == "number" and index % 1 == 0 and index >= 1 and index <= 3 then cameraPreferences.preset = index end
    end
    restorePlacement()
    log(string.format("restored saved broom, placement and camera (offset side %.2f forward %.2f height %.2f)", broom.side, broom.forward, broom.height))
end
loadPlacement()
local function broomDropOld() if broom.old then deleteEntity(broom.old); broom.old = nil end end
local function broomDelete(keep) -- keep: the object stays, hidden, for the next flight
    broom.fade = nil
    broomDropOld()
    if keep and broom.h and call("ENTITY::DOES_ENTITY_EXIST", "h->b", broom.h) then
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", broom.h, false); broom.visible = false
    else
        deleteEntity(broom.h)
        broom.h = nil; broom.phase = "idle"
    end
    broom.shown=nil;broom.ease=nil;broom.fixed=nil; broom.grip = {0, 0, 0}; broom.handLocal=nil; broom.gripOwn=nil; broom.handLogged=nil; broom.shaftQ=nil; broom.trimNow=nil
    if not B.on then broom.gripTarget = {0, 0, 0} end
end
local HOVER_HAND = {0,0.396,-0.982} -- where the two hands hold the handle, until the live hands take over
-- Source-derived rigid movement. This does not bend the GTA broom's bristles.
local function qmul(a,b)
    return {a[4]*b[1]+a[1]*b[4]+a[2]*b[3]-a[3]*b[2],
        a[4]*b[2]-a[1]*b[3]+a[2]*b[4]+a[3]*b[1],
        a[4]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[4],
        a[4]*b[4]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3]}
end
local function qblend(a,b,t)
    local sign = a[1]*b[1]+a[2]*b[2]+a[3]*b[3]+a[4]*b[4] < 0 and -1 or 1
    local q, size = {}, 0
    for i=1,4 do q[i]=a[i]+(b[i]*sign-a[i])*t; size+=q[i]*q[i] end
    size=math.sqrt(size)
    for i=1,4 do q[i]/=size end
    return q
end
local function qrotate(q,v)
    local p=qmul(qmul(q,{v[1],v[2],v[3],0}),{-q[1],-q[2],-q[3],q[4]})
    return {p[1],p[2],p[3]}
end
local function qangles(q) -- order 2: ZXY, radians
    local size=math.sqrt(q[1]^2+q[2]^2+q[3]^2+q[4]^2)
    local x,y,z,w=q[1]/size,q[2]/size,q[3]/size,q[4]/size
    local r21=2*(y*z+x*w)
    local pitch=math.asin(math.clamp(r21,-1,1))
    if math.abs(math.cos(pitch))<1e-4 then
        return pitch,0,math.atan2(2*(x*y+z*w),1-2*(y*y+z*z))
    end
    return pitch,math.atan2(-2*(x*z-y*w),1-2*(x*x+y*y)),
        math.atan2(-2*(x*y-z*w),1-2*(x*x+z*z))
end
-- Native GTA broom geometry: shaft direction is brush -> measured grip.
local MODEL_GRIP = {hl_broom_wildfire={0,-0.119,1.841},hl_broom_windwisp={0.006,-0.155,1.626},hl_broom_yewweaver={0.001,-0.162,1.859},hl_broom_silverarrow={0,-0.163,2.090},hl_broom_house={0.001,-0.154,1.813},hl_broom_darkwizard={0,-0.170,1.759},hl_broom_moontrimmer={0,-0.163,1.758},prop_am_tool_broom_01a={0.00101000,0.02878400,1.02978550},prop_am_tool_broom_01b={0.00000000,-0.70119350,0.95286450},prop_am_tool_broom_02a={-0.00048826,0.00000046,1.24658215},prop_am_tool_broom_03a={0.00000000,0.17212102,1.16210949}}
local MODEL_BRUSH = {hl_broom_wildfire={0,-0.340,0},hl_broom_windwisp={0.006,-0.155,0},hl_broom_yewweaver={0.001,-0.162,0},hl_broom_silverarrow={0,-0.163,0},hl_broom_house={0.001,-0.154,0},hl_broom_darkwizard={0,-0.170,0},hl_broom_moontrimmer={0,-0.163,0},prop_am_tool_broom_01a={0.00585939,0.00830078,0.02587900},prop_am_tool_broom_01b={-0.01171874,-0.00634764,0.05078184},prop_am_tool_broom_02a={0.00000001,0.00000046,0.00244142},prop_am_tool_broom_03a={0.00000000,-0.00146496,0.00000000}}
local function cross(a,b) return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]} end
local function qfromAngles(x,y,z)
    return qmul(qmul({0,0,math.sin(z/2),math.cos(z/2)},{math.sin(x/2),0,0,math.cos(x/2)}),{0,math.sin(y/2),0,math.cos(y/2)})
end
local function qbetween(a,b)
    a=unit(a);b=unit(b);local d=math.clamp(dot(a,b),-1,1)
    if d<-.99999 then local axis=unit(cross(a,math.abs(a[1])<.8 and {1,0,0} or {0,1,0}));return {axis[1],axis[2],axis[3],0} end
    local c=cross(a,b);local s=math.sqrt(2*(1+d))
    return {c[1]/s,c[2]/s,c[3]/s,s/2}
end
local function fitShaft(model,direction,right) -- right: which way the rider's right side points, so the broom banks with him
    local axis=unit(add(MODEL_GRIP[model],MODEL_BRUSH[model],-1))
    local first=qbetween(axis,direction)
    local modelRight=unit(add({1,0,0},axis,-axis[1]))
    local targetRight=unit(cross(direction,{0,0,1}),{1,0,0})
    if right then targetRight=unit(add(right,direction,-dot(right,direction)),targetRight) end
    return qmul(qbetween(qrotate(first,modelRight),targetRight),first)
end
local mainClips={"hover","fwd","tfwd","sl","sr"}
local mainIndex={hover=1,fwd=2,tfwd=3,sl=4,sr=5}
local function hoverish(id) return id ~= nil and (id:sub(1,5)=="idle_" or id:sub(1,5)=="hhit_" or id:sub(1,3)=="go_" or id=="mount_land") end
local function alignmentPose()
    local id=broom.animId or "hover"
    if hoverish(id) then return "hover" end
    if id=="hl" or id=="sl" or id=="fl" or id=="tl" then return "left" end
    if id=="hr" or id=="sr" or id=="fr" or id=="tr" then return "right" end
    if id=="tfwd" or id=="tup" or id=="tdn" then return "boost" end
    if id=="hover" or id=="hup" or id=="hdn" or id=="mount" or id=="intohover" then return "hover" end
    return "flight"
end
local function poseTrim()
    local key=alignmentPose();broom.poses=broom.poses or {}
    if not broom.poses[key] then broom.poses[key]={side=0,forward=0,height=0,pitch=0,yaw=0} end
    local other="other_"..key
    if not broom.poses[other] then broom.poses[other]=table.clone(broom.poses[key]) end
    if not mainIndex[broom.animId or "hover"] and not hoverish(broom.animId) then return broom.poses[other],other end
    return broom.poses[key],key
end
local function finitePoint(x,y,z)
    return type(x)=="number" and type(y)=="number" and type(z)=="number" and x==x and y==y and z==z
        and math.abs(x)<1000000 and math.abs(y)<1000000 and math.abs(z)<1000000
end
local function gripBone(ped,name)
    local x,y,z=call("PED::GET_PED_BONE_COORDS","h,u32,v3->v3",ped,J(name),0,0,0)
    if finitePoint(x,y,z) then return {x,y,z} end
end
local ROLLS = {rolll=-1,fastroll_l=-1,rollr=1,fastroll_r=1}
-- The roll is inside the rider's clip: the body circles the handle once. Read that turn
-- from the thighs, hips and hands, and turn the broom about its own shaft by the same angle.
local function rollTick(ped,id,dt)
    local px,py,pz=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",ped,true)
    local rx,ry,rz=call("ENTITY::GET_ENTITY_ROTATION","h,i32->v3",ped,2)
    if not finitePoint(px,py,pz) or not finitePoint(rx,ry,rz) or not broom.shaftQ then return end
    local q=qfromAngles(rx,ry,rz);local inverse={-q[1],-q[2],-q[3],q[4]}
    local function bone(name) local p=gripBone(ped,name);return p and qrotate(inverse,add(p,{px,py,pz},-1)) end
    local R=broom.roll
    if not R or R.t~=broom.animT then
        R={t=broom.animT,angle=0,hand=broom.handLocal};broom.roll=R
        R.axis=unit(qrotate(broom.shaftQ,add(MODEL_GRIP[BROOMS[broom.selected]],MODEL_BRUSH[BROOMS[broom.selected]],-1)))
        R.base=fitShaft(BROOMS[broom.selected],R.axis)
    end
    local lt,rt,hip=bone("SKEL_L_Thigh"),bone("SKEL_R_Thigh"),bone("SKEL_Pelvis")
    local lh,rh=bone("SKEL_L_Hand"),bone("SKEL_R_Hand")
    local wide=lt and rt and len(add(rt,lt,-1)) or 0
    local hands=lh and rh and len(add(lh,rh,-1))<1 and mul(add(lh,rh),.5)
    local angle
    if hands and hip and wide>.05 and wide<.6 and len(add(hands,hip,-1))<1.5 then
        local right=mul(add(rt,lt,-1),1/wide)
        local ahead=add(hands,hip,-1);ahead=add(ahead,right,-dot(ahead,right))
        if len(ahead)>.05 then
            local up=cross(right,unit(ahead))
            angle=math.atan2(-right[3],up[3])
        end
        if not R.off then R.off=R.hand and add(R.hand,hands,-1) or {0,0,0} end
        broom.handLocal=add(hands,R.off,1-math.clamp((now()-R.t)/.2,0,1)) -- ease onto the live hands
    end
    if not angle then -- bones unreadable: follow the clip's clock instead
        local u=math.clamp((now()-R.t)*1000/((broom.animMs or 1000)*.55),0,1)
        angle=ROLLS[id]*2*math.pi*u*u*(3-2*u)
    end
    local step=(angle-(R.seen or 0)+math.pi)%(2*math.pi)-math.pi
    R.seen=angle
    -- The bones show the last drawn frame; the broom is placed for the next one.
    local lead=R.started and math.clamp(step,-.6,.6) or 0
    R.started=true;R.angle=angle+lead
    local h=R.angle/2;local n=math.sin(h)
    R.q={R.axis[1]*n,R.axis[2]*n,R.axis[3]*n,math.cos(h)}
    broom.shaftQ=qmul(R.q,R.base);broom.propQ=broom.shaftQ
    if not R.told and math.abs(angle)>2.5 then R.told=true;if not broom.rollTold then broom.rollTold=true;log("broom turns with the barrel roll") end end
end
local function handAlignmentTick(ped,dt)
    local trim=poseTrim()
    local wantedTrim={broom.side+trim.side,broom.forward+trim.forward,broom.height+trim.height}
    broom.trimNow=not B.alignHold and broom.trimNow and add(broom.trimNow,add(wantedTrim,broom.trimNow,-1),1-math.exp(-12*dt)) or wantedTrim
    local id=broom.animId or ""
    if ROLLS[id] and not B.alignHold then rollTick(ped,id,dt);return end
    broom.roll=nil
    local getOn=id:sub(1,5)=="mount" and now()-(broom.animT or 0)>(broom.animMs or 0)*.00055
    if id:sub(1,5)=="mount" and id~="mount_land" and not getOn then return end -- the hands are still on their way
    local target,along,right
    if B.alignHold and broom.fixed then
        target,along,right=broom.fixed.target,broom.fixed.along,broom.fixed.right
    else
    local left,rightHand=gripBone(ped,"SKEL_L_Finger21"),gripBone(ped,"SKEL_R_Finger21")
    if not left or not rightHand or len(add(left,rightHand,-1))<.02 or len(add(left,rightHand,-1))>1.6 then
        left,rightHand=gripBone(ped,"SKEL_L_Hand"),gripBone(ped,"SKEL_R_Hand")
    end
    local px,py,pz=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",ped,true)
    local rx,ry,rz=call("ENTITY::GET_ENTITY_ROTATION","h,i32->v3",ped,2)
    if not left or not rightHand or not finitePoint(px,py,pz) or not finitePoint(rx,ry,rz) then return end
    local pedQ=qfromAngles(rx,ry,rz);local inverse={-pedQ[1],-pedQ[2],-pedQ[3],pedQ[4]}
    local function here(p) return qrotate(inverse,add(p,{px,py,pz},-1)) end
    left,rightHand=here(left),here(rightHand)
    -- The rider's own axes: his right side from leg joint to leg joint, ahead, and up out of his hips. In a fast
    -- turn he leans up to 39 degrees, so "below him" is not straight down: measured in his axes, the handle keeps
    -- the same place between his legs in every Hogwarts clip.
    local lt,rt=gripBone(ped,"SKEL_L_Thigh"),gripBone(ped,"SKEL_R_Thigh")
    local lk,rk=gripBone(ped,"SKEL_L_Calf"),gripBone(ped,"SKEL_R_Calf")
    if not lt or not rt then return end
    lt,rt=here(lt),here(rt)
    local wide=len(add(rt,lt,-1))
    if wide<.05 or wide>.6 or len(lt)>2.5 then return end
    right=mul(add(rt,lt,-1),1/wide)
    local joint=mul(add(lt,rt),.5)
    local ahead=unit(add({0,1,0},right,-right[2]),{0,1,0})
    local up=cross(right,ahead)
    local size=lk and rk and math.clamp((len(add(here(lk),lt,-1))+len(add(here(rk),rt,-1)))/2/.418,.5,1.5) or 1 -- his thigh against the one the clips were made for
    local function own(p) local d=add(p,joint,-1);return {dot(d,right),dot(d,ahead),dot(d,up)} end
    left,rightHand=own(left),own(rightHand)
    -- A hand that is off the handle's line (waving, resting on the leg) is ignored.
    local function holds(h) return math.abs(h[1])<.16*size and math.abs(h[3]+.13*size)<.13*size and h[2]>.25*size end
    local onL,onR=holds(left),holds(rightHand)
    if Wand.on or Wand.k>0 then onR=false end -- that hand has the wand: the handle hangs from the left one, where it was
    local gap=broom.handGap or {-.01,.09,0}
    local grip
    if onL and onR then
        local d=add(rightHand,left,-1)
        broom.handGap=broom.handGap and add(gap,add(d,gap,-1),1-math.exp(-6*dt)) or d
        grip=mul(add(left,rightHand),.5)
    elseif onL then grip=add(left,gap,.5)
    elseif onR then grip=add(rightHand,gap,-.5)
    else grip=broom.gripOwn end -- no hand on the handle: it stays where it was, seen from his hips
    if not grip then return end
    broom.gripOwn=grip
    local lift=(alignmentPose()=="hover" or id=="hl" or id=="hr") and BROOMS[broom.selected]:sub(1,3)=="hl_" and .03 or 0 -- his hand closes slightly above the bone
    target=add(add(add(joint,right,grip[1]),ahead,grip[2]),up,grip[3]+lift)
    if len(target)>2.5 then return end
    -- 13 cm out of the leg joints: the body ends about 10 cm from them, the rest is half the handle.
    along=add(target,add(joint,up,-.13*size),-1)
    if B.alignHold and now()>=(broom.settle or 0) then broom.fixed={target=target,along=along,right=right} end
    end
    local yaw=math.clamp(math.atan2(-along[1],math.max(along[2],.12)),-math.rad(30),math.rad(30))+math.rad(trim.yaw)
    local pitch=math.clamp(math.atan2(along[3],math.max(len(flat(along)),.2)),-math.rad(25),math.rad(55))+math.rad(trim.pitch)
    pitch=math.clamp(pitch,-math.rad(25),math.rad(65))
    local direction={-math.sin(yaw)*math.cos(pitch),math.cos(yaw)*math.cos(pitch),math.sin(pitch)}
    local full=fitShaft(BROOMS[broom.selected],direction,right)
    local k=B.alignHold and 1 or 1-math.exp(-18*dt)
    broom.handLocal=broom.handLocal and add(broom.handLocal,add(target,broom.handLocal,-1),k) or target
    broom.shaftQ=broom.shaftQ and qblend(broom.shaftQ,full,k) or full
    broom.propQ=broom.shaftQ
    broom.handLogged=true
end
local function startEase(duration)
    local shown=broom.shown
    if shown then broom.ease={at=now(),duration=duration,point=shown.point,q=shown.q} end
end
local function propAttachment()
    local model=BROOMS[broom.selected]
    local full=broom.shaftQ or fitShaft(model,{0,.9971,.0767})
    local anchor=broom.handLocal or HOVER_HAND
    local trim=broom.trimNow or {broom.side,broom.forward,broom.height}
    if broom.roll and broom.roll.q then trim=qrotate(broom.roll.q,trim) end
    -- Blend at the grip so rotating a long broom does not swing the handle away.
    local point=add(anchor,trim)
    local e=broom.ease
    if e then
        local u=math.clamp((now()-e.at)/e.duration,0,1)
        if u>=1 then broom.ease=nil else
            local w=u*u*(3-2*u)
            point=add(e.point,add(point,e.point,-1),w)
            full=qblend(e.q,full,w)
        end
    end
    local origin=add(point,qrotate(full,MODEL_GRIP[model]),-1)
    local rx,ry,rz=qangles(full)
    return origin,rx,ry,rz,point,full
end

local Chips -- filled in below
local function broomAttach()
    local origin,rx,ry,rz,point,full=propAttachment()
    broom.shown={point=point,q=full}
    broom.at={origin=origin,q=full}
    broom.attachedQ={table.unpack(broom.propQ)}
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", broom.h, car.h, -1,
        origin[1],origin[2],origin[3],rx,ry,rz,false,false,false,false,2)
end
local function broomFade()
    local f = broom.fade; if not f then return end
    local u = (now() - f) / (broom.fadeTime or 0.55)
    if u > 0.6 then broomDropOld() end
    if u >= 1 then broom.fade = nil; call("ENTITY::RESET_ENTITY_ALPHA", "h->", broom.h); return end
    local k = math.clamp((u - 0.3) / 0.7, 0, 1)
    call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", broom.h, math.floor(40 + 215 * k * k * (3 - 2 * k)), false)
end
local function broomShow() -- first look at this broom since it was hidden
    broom.fadeTime = Chips.ready and 0.55 or 1.1 -- a longer fade when its picture may still have to load
    broom.fade = now(); broomFade()
    broom.visible = true; call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", broom.h, true)
end
-- ---- another script's flying pose: it asks again and again (broom.cloak, broom.pose); a second without asking and the ride is normal ----
local Guest = { bumps = 0, thrown = 0 }
function Wand.free() -- may he let go of the handle with his right hand now?
    return B.on and cameraPreferences.enabled and not B.alignHold and not Guest.posed() and not UI.isOpen() and now() - (B.onSince or 0) > 1.5 and now() >= (B.recoveryUntil or 0) and Wand.settled()
end
function Guest.posed() return Guest.id ~= nil and now() - Guest.poseAt < 1 and not B.alignHold end
function Guest.loaded() -- is its clip there?
    if call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", Guest.dict) then return true end
    if now() >= (Guest.askAt or 0) then Guest.askAt = now() + 1; call("STREAMING::REQUEST_ANIM_DICT", "u32->", Guest.dict) end
    return false
end
function Guest.hides() -- never a rider sitting on nothing: the broom stays until the pose can be played
    if not Guest.cloakAt or now() - Guest.cloakAt >= 1 or B.alignHold then return false end
    return not Guest.posed() or Guest.loaded()
end
-- ---- small helper props: made one at a time under the ground, then hung on something ----
local function helperMake(e, base, t) -- true once the prop exists; "failed" when the game does not know the model
    if e.h then return true end
    local hash = vise.mm3_64(e.model)
    if not e.p then
        if call("STREAMING::HAS_MODEL_LOADED", "u64->b", hash) then
            e.p = { base[1], base[2], base[3] - 8 }; e.t = t
            call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", hash, e.p[1], e.p[2], e.p[3], false)
        else
            e.t = e.t or t; call("STREAMING::REQUEST_MODEL", "u64,i32->", hash, 0)
            if t - e.t > 10 then return "failed" end
        end
        return false
    end
    local o = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", e.p[1], e.p[2], e.p[3], 0.9, hash, false, false, true)
    if o and call("ENTITY::DOES_ENTITY_EXIST", "h->b", o) then
        e.h = o; e.p = nil; e.t = nil
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", o, true, true)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", o, false, false, false)
        return true
    end
    if t - e.t > 5 then e.p = nil; e.t = nil; e.lost = (e.lost or 0) + 1; if e.lost > 2 then return "failed" end end
    return false
end
-- The game only keeps a picture loaded while something drawn uses it. Chips of 5 mm, one with each Hogwarts
-- broom's picture, ride inside him, so no broom has to load its picture while he looks at it.
Chips = { at = 0, i = 1, list = {} }
for _, m in ipairs(BROOMS) do if m:sub(1, 9) == "hl_broom_" then Chips.list[#Chips.list + 1] = { model = "hl_chip_" .. m:sub(10) } end end
local function chipsTick(ped, t)
    if Chips.off or t < Chips.at then return end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true); if not x then return end
    local e = Chips.list[Chips.i]
    if e then
        Chips.at = t + 0.1
        local done = helperMake(e, { x, y, z }, t)
        if done == "failed" then Chips.off = true; log("picture keeper " .. e.model .. " not available"); return end
        if done then
            call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", e.h, ped, -1, 0, 0, 0.05 + 0.01 * Chips.i, 0, 0, 0, false, false, false, false, 2)
            e.ped = ped; Chips.i += 1
            if Chips.i > #Chips.list and not Chips.ready then Chips.ready = true; log("broom pictures are kept loaded") end
        end
        return
    end
    Chips.at = t + 1
    for i, c in ipairs(Chips.list) do
        if not call("ENTITY::DOES_ENTITY_EXIST", "h->b", c.h) then c.h = nil; Chips.i = i; return end
        if c.ped ~= ped or not call("ENTITY::IS_ENTITY_ATTACHED", "h->b", c.h) then
            call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", c.h, ped, -1, 0, 0, 0.05 + 0.01 * i, 0, 0, 0, false, false, false, false, 2); c.ped = ped
        end
    end
end
-- ---- the House broom's three ribbons ----
-- Each hangs in five short pieces between six joints (model space: x right, y down, z to the handle's tip).
-- It hangs under its weight, is carried back by the wind of the flight, and flutters.
local Rib = { model = "hl_broom_house", list = {}, strips = {
    { name = "a", joints = {{-0.0293,-0.1000,1.9565},{-0.0338,-0.0163,1.9531},{-0.0366,0.0674,1.9499},{-0.0380,0.1511,1.9467},{-0.0381,0.2348,1.9429},{-0.0397,0.3185,1.9408}} },
    { name = "b", joints = {{-0.0896,-0.0700,0.5496},{-0.0889,0.0101,0.5499},{-0.0899,0.0902,0.5459},{-0.0924,0.1703,0.5438},{-0.0969,0.2504,0.5430},{-0.1007,0.3305,0.5488}} },
    { name = "c", joints = {{-0.0896,-0.0700,0.5335},{-0.0889,0.0101,0.5336},{-0.0899,0.0903,0.5296},{-0.0924,0.1704,0.5275},{-0.0969,0.2506,0.5268},{-0.1007,0.3307,0.5324}} },
} }
for n, s in ipairs(Rib.strips) do
    s.phase = n * 2.1; s.parts = {}; s.long = {}
    for k = 1, 5 do
        local e = { model = "hl_house_ribbon_" .. s.name .. k }
        s.parts[k] = e; Rib.list[#Rib.list + 1] = e; s.long[k] = len(add(s.joints[k + 1], s.joints[k], -1))
    end
end
local function ribbonsWanted() return BROOMS[broom.selected] == Rib.model end
local function ribbonShow(on)
    if Rib.shown == on then return end
    Rib.shown = on; Rib.fresh = true
    for _, e in ipairs(Rib.list) do if e.h then call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e.h, on) end end
end
local function ribbonClear()
    if not Rib.any then return end
    for _, e in ipairs(Rib.list) do deleteEntity(e.h); e.h = nil; e.p = nil; e.t = nil; e.lost = nil end
    Rib.any = nil; Rib.ready = nil; Rib.shown = nil
end
local function ribbonSpawn(base) -- one step per call
    if Rib.failed then return end
    for _, e in ipairs(Rib.list) do
        if not e.h then
            Rib.any = true
            local done = helperMake(e, base, now())
            if done == "failed" then Rib.failed = true; log("ribbon " .. e.model .. " not available, the House broom flies without ribbons"); ribbonClear(); return end
            if done then
                call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e.h, false)
                call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", e.h, car.h, -1, 0, 0, -1, 0, 0, 0, false, false, false, false, 2)
            end
            return
        end
    end
    Rib.ready = true; Rib.shown = false; log("House broom ribbons ready")
end
local function ribbonTick(dt)
    if not ribbonsWanted() then
        if Rib.any and not broom.old then ribbonClear() end
        return
    end
    if not Rib.ready then ribbonSpawn(B.p); return end
    local at = broom.at; if not at or not broom.visible then return end
    if not call("ENTITY::DOES_ENTITY_EXIST", "h->b", Rib.list[1].h) then ribbonClear(); return end
    ribbonShow(true)
    dt = math.clamp(dt, 0.001, 0.05)
    -- Everything here is in world directions, measured from the carrier.
    local qc = qfromAngles(math.rad(B.pitch or 0), math.rad(B.roll or 0), B.yaw or 0); local qcBack = { -qc[1], -qc[2], -qc[3], qc[4] }
    local qb = qmul(qc, at.q); local qbBack = { -qb[1], -qb[2], -qb[3], qb[4] }
    local origin = qrotate(qc, at.origin)
    local speed = len(B.v); local wind = math.min(speed * 1.2, 45); local gust = wind / 45
    local pull = unit(add({ 0, 0, -9.8 }, B.v, speed > 0.1 and -wind / speed or 0)) -- weight and wind together
    local side = qrotate(qb, { 1, 0, 0 })
    Rib.clock = (Rib.clock or 0) + 2 * math.pi * (0.5 + 3.2 * gust) * dt -- the phase runs on when the beat changes
    local flap, bob = 0.05 + 0.30 * gust, 0.02 + 0.10 * gust
    for _, s in ipairs(Rib.strips) do
        local J = s.joints
        if Rib.fresh or not s.at then
            s.at = {}; s.dir = {}
            for k = 1, 5 do s.dir[k] = pull end
        end
        local P, D = s.at, s.dir
        P[1] = add(origin, qrotate(qb, J[1]))
        for k = 1, 5 do
            -- every piece follows the one above it a moment later, so turns run down the ribbon
            D[k] = unit(add(D[k], add(k == 1 and pull or D[k - 1], D[k], -1), 1 - math.exp(-(k == 1 and 9 or 15) * dt)), pull)
            local grow = 0.25 + 0.15 * k
            local a = flap * grow * math.sin(Rib.clock - 1.0 * k + s.phase)
            local b = bob * grow * math.sin(Rib.clock * 0.63 - 0.8 * k + s.phase * 1.7)
            local d = unit({ D[k][1] + side[1] * a, D[k][2] + side[2] * a, D[k][3] + side[3] * a + b })
            local p = add(P[k], d, s.long[k])
            -- stays outside the brush, and outside the handle with his hands on it
            local m = qrotate(qbBack, add(p, origin, -1))
            local wide = m[3] < 0.70 and 0.145 or 0.095
            local dx, dy = m[1], m[2] + 0.13; local r = math.sqrt(dx * dx + dy * dy)
            if m[3] > -0.1 and r < wide then
                if r < 0.001 then dx, dy, r = -1, 0, 1 end
                m[1] = dx / r * wide; m[2] = dy / r * wide - 0.13
                p = add(P[k], unit(add(add(origin, qrotate(qb, m)), P[k], -1), d), s.long[k])
            end
            P[k + 1] = p
        end
        local q = qb
        for k = 1, 5 do
            q = qmul(qbetween(qrotate(q, add(J[k + 1], J[k], -1)), add(P[k + 1], P[k], -1)), q)
            local o = qrotate(qcBack, P[k]); local rx, ry, rz = qangles(qmul(qcBack, q))
            call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", s.parts[k].h, car.h, -1, o[1], o[2], o[3], rx, ry, rz, false, false, false, false, 2)
        end
    end
    Rib.fresh = nil
end
local function broomPark(o) -- hangs on the hidden carrier, roughly where the hands will be
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", o, car.h, -1, 0, 0, -1, 0, 0, 0, false, false, false, false, 2)
end
local function broomSpawn(base)
    local hash = vise.mm3_64(BROOMS[broom.selected])
    if broom.phase == "idle" then broom.phase = "load"; broom.t = now() end
    if broom.phase == "load" then
        if call("STREAMING::HAS_MODEL_LOADED", "u64->b", hash) then
            broom.p = { base[1], base[2], base[3] - 8 }
            call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", hash, broom.p[1], broom.p[2], broom.p[3], false)
            broom.phase = "find"; broom.t = now()
        else
            call("STREAMING::REQUEST_MODEL", "u64,i32->", hash, 0)
            local moon = BROOMS[broom.selected]:sub(1, 3) == "hl_"
            if now() - broom.t > (moon and 8 or 15) then
                broom.phase = "failed"; log("broom model did not load; F6 selects another")
                if moon then
                    log(BROOMS[broom.selected] .. " known to the game: " .. tostring(call("STREAMING::IS_MODEL_VALID", "u64->b", hash)))
                    broom.missing = broom.missing or {}; broom.missing[broom.selected] = true
                    local other; for i in ipairs(BROOMS) do if not broom.missing[i] then other = i; break end end
                    if other then -- another one instead; his own choice stays saved
                        rememberPlacement(); broom.fallback = broom.fallback or broom.selected; broom.selected = other; restorePlacement(); broom.phase = "idle"
                    else HUD.notice = "The brooms did not load. Please run the installer again."; HUD.noticeUntil = now() + 8 end
                end
            end
        end
    elseif broom.phase == "find" then
        local o = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", broom.p[1], broom.p[2], broom.p[3], 0.9, hash, false, false, true)
        if o and call("ENTITY::DOES_ENTITY_EXIST", "h->b", o) and not (Fall.loose and Fall.loose.h == o) then
            broom.h = o; broom.phase = "ready"
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", o, true, true)
            call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", o, false, false, false)
            if B.on and not Guest.hides() then broomAttach(); broomShow()
            elseif B.on then broomAttach(); broom.visible = false; call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o, false)
            else broom.visible = false; call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o, false); broomPark(o) end
            log((B.on and "visible broom attached: " or "broom waits hidden: ") .. BROOMS[broom.selected])
        elseif now() - broom.t > 5 then broom.phase = "failed"; log("broom spawn not found; pick another one") end
    end
end

local function broomTick(ped, dt)
    if broom.phase == "failed" then broomDropOld(); return end
    if broom.h then
        if call("ENTITY::DOES_ENTITY_EXIST", "h->b", broom.h) then
            local changed = false
            local hide = Guest.hides()
            if hide and broom.visible then
                broom.visible = false; broom.fade = nil; broomDropOld(); ribbonShow(false)
                call("ENTITY::RESET_ENTITY_ALPHA", "h->", broom.h); call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", broom.h, false)
            elseif not hide and not broom.visible then broomShow() end
            broomFade()
            local before = {table.unpack(broom.grip)}
            local k = 1 - math.exp(-10 * dt)
            for i = 1, 3 do broom.grip[i] = lerp(broom.grip[i], broom.gripTarget[i], k) end
            local poseChanged = broom.handLocal ~= nil or len(add(broom.grip, before, -1)) > 0.00001
            for i=1,4 do
                if not broom.attachedQ or math.abs(broom.propQ[i]-broom.attachedQ[i])>0.00001 then poseChanged=true end
            end
            local trim,mode=poseTrim(); broom.gripMode=mode
            if B.alignHold then
                changed=B.gripChanged==true;B.gripChanged=nil
                if changed then
                    for _,k in ipairs({"side","forward","height"}) do trim[k]=math.clamp(trim[k],-.75,.75) end
                    trim.pitch=math.clamp(trim.pitch,-20,20);trim.yaw=math.clamp(trim.yaw,-20,20)
                    rememberPlacement();saveDue=now()+.6
                    log(string.format("grip %s: side %.2f forward %.2f height %.2f pitch %.0f yaw %.0f",mode,trim.side,trim.forward,trim.height,trim.pitch,trim.yaw))
                end
            end
            if changed then handAlignmentTick(ped,dt) end
            if changed or broom.ease or (poseChanged and (not B.alignHold or not broom.fixed or not broom.fixed.applied)) then
                broomAttach()
                if B.alignHold and broom.fixed then broom.fixed.applied=true end
            end
            return
        end
        broom.h = nil; broom.phase = "idle"
    end
    broomSpawn(B.p)
end
-- ---- flight chase camera ----
local flightCam = cameraPreferences
flightCam.fov = 68
local CAMERA_PRESETS = { { name = "close", distance = 3.5, fov = 60 }, { name = "chase", distance = 5.5, fov = 68 }, { name = "wide", distance = 8, fov = 75 } }
local function flightCamDrop() if flightCam.dying then call("CAMERA::DESTROY_CAM", "i32,b->", flightCam.dying, false); flightCam.dying = nil end end
local function flightCamOff(glide) -- glide: milliseconds back to the game's camera
    if not glide then flightCamDrop() end
    if flightCam.id then
        flightCamDrop()
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, glide ~= nil, glide or 0, true, false, 0)
        flightCam.dying = flightCam.id; flightCam.id = nil; flightCam.dropAt = now() + (glide or 0) / 1000 + 0.2
        if not glide then flightCamDrop() end
    end
    flightCam.p = nil; flightCam.off = nil; flightCam.room = nil; flightCam.side = nil
end
local function flightCamTick(ped, dt)
    if not flightCam.enabled then return end
    local f, r = aimVectors(); if not f then return end
    if not flightCam.id then
        if now() < (flightCam.retry or 0) then return end
        flightCamDrop()
        local id = call("CAMERA::CREATE_CAMERA", "u32,b->i32", 0x19286A9, false)
        if not id or id == 0 or id == -1 then -- the game has none free right now: try again shortly
            if not flightCam.told then flightCam.told = true; log("no flight camera yet, trying again") end
            flightCam.retry = now() + 0.5; return
        end
        flightCam.told = nil
        flightCam.id = id; flightCam.fresh = true
    end
    local speed = len(B.v)
    local target = add(B.p, { 0, 0, -0.3 }); if Guest.lag then target = add(target, Guest.lag, -1) end
    if Wand.k > 0 then local w = Wand.k * Wand.k * (3 - 2 * Wand.k); target = add(add(target, r, 0.75 * w), { 0, 0, 0.35 * w }) end -- he moves a little to the left, out of the crosshair
    local preset = CAMERA_PRESETS[flightCam.preset]
    local rush = math.min(speed / 30, 1) + math.clamp((speed - 40) / 40, 0, 0.125) -- the last part: above the old top speed
    local distance = preset.distance + rush * 2
    -- controller: straight behind the broom and moving with it, so uneven frames can't shake it; otherwise a little to the right
    flightCam.side = lerp(flightCam.side or 0.5, B.plane and 0 or 0.5, 1 - math.exp(-3 * dt))
    flightCam.far = flightCam.p and lerp(flightCam.far or distance, distance, 1 - math.exp(-3 * dt)) or distance
    local wanted = add(add(add(target, f, -flightCam.far), r, flightCam.side), { 0, 0, 1.0 })
    local p
    if B.plane then
        flightCam.off = flightCam.off and mul(flightCam.off, math.exp(-6 * dt)) or flightCam.p and add(flightCam.p, wanted, -1) or { 0, 0, 0 }
        p = add(wanted, flightCam.off)
    else
        flightCam.off = nil
        p = flightCam.p and add(flightCam.p, add(wanted, flightCam.p, -1), 1 - math.exp(-10 * dt)) or wanted
    end
    flightCam.p = p
    local hit, normal, near = ray(target, p, ped)
    local full = len(add(p, target, -1))
    if hit then
        p = add(hit, normal, 0.25); flightCam.room = math.min(near / math.max(full, 0.1), 1)
    elseif (flightCam.room or 1) < 0.99 then -- something was in the way: back out again gently
        flightCam.room = lerp(flightCam.room, 1, 1 - math.exp(-4 * dt)); p = add(target, add(p, target, -1), flightCam.room)
    end
    local aim = add(add(target, f, 1.2), p, -1)
    local pitch = math.atan2(aim[3], math.sqrt(aim[1]^2 + aim[2]^2))
    local yaw = math.atan2(-aim[1], aim[2])
    flightCam.fov = lerp(flightCam.fov, preset.fov + rush * 10 - (Wand.on and 7 or 0), dt * (Wand.on and 6 or 3))
    call("CAMERA::SET_CAM_COORD", "i32,v3,b->", flightCam.id, p[1], p[2], p[3], false)
    call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", flightCam.id, pitch, math.rad(B.roll or 0) * STEER.camRoll, yaw, 2, false)
    call("CAMERA::SET_CAM_FOV", "i32,f32->", flightCam.id, flightCam.fov)
    if flightCam.fresh then
        flightCam.fresh = nil
        call("CAMERA::SET_CAM_ACTIVE", "i32,b->", flightCam.id, true)
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, true, 450, true, false, 0)
    end
end

-- ---- sounds: Hogwarts Legacy broom sounds (scripts\broom_sounds, 16-bit WAV) ----
-- VISE sounds have no loop and no live volume: a loop is two overlapping copies (the fades are in the files),
-- and the volume is the distance from a listener that this script keeps at 0,0,0.
local SND = { dir = "broom_sounds/", fails = 0, loops = {}, after = {}, FAR = 80, LENGTH = 9, LAP = 1, MASTER = 0.52 }
for _, name in ipairs({ "wind", "hiss", "hum" }) do SND.loops[name] = { gain = 0, want = 0, voices = {}, nextAt = 0 } end
local function soundStart(file, x, y, volume)
    if SND.fails >= 6 or not vise.audio or not vise.audio.play_at then return nil end
    pcall(vise.audio.listener, 0, 0, 0, 0)
    local ok, id = pcall(vise.audio.play_at, SND.dir .. file .. ".wav", x, y, 0, { near = 1, far = SND.FAR, volume = volume })
    if ok and id then
        if not SND.told then SND.told = true; log("broom sounds play") end
        SND.fails = 0; return id
    end
    SND.fails += 1
    if SND.fails == 6 then log("broom sounds do not play: " .. tostring(id)) end
    return nil
end
-- one-shot; side -1 left .. 1 right; rest = seconds before the same kind may sound again
local function sound(kind, variants, volume, side, rest)
    local t = now(); if t < (SND.after[kind] or 0) then return end
    SND.after[kind] = t + (rest or 0.4)
    local pick = variants > 1 and math.random(variants) or 0
    if pick > 0 and pick == SND[kind] then pick = pick % variants + 1 end
    SND[kind] = pick
    local a = (side or 0) * 1.1
    soundStart(kind .. (pick > 0 and tostring(pick) or ""), math.sin(a), math.cos(a), volume * SND.MASTER)
end
local function soundStop()
    for _, l in pairs(SND.loops) do
        for _, id in ipairs(l.voices) do pcall(vise.audio.stop, id) end
        l.voices = {}; l.nextAt = 0; l.gain = 0
    end
end
local function soundTick(dt, speed, lean, boosting, near) -- near: 0..1, how much of it arrives when the broom is not under him
    if SND.fails >= 6 then return end
    local t = now(); local fast = math.clamp(speed / 34, 0, speed > 37.4 and math.min(1.1 + (speed - 37.4) / 55, 1.24) or 1.1); local started = false
    SND.loops.wind.want = 0.03 + 0.25 * fast ^ 1.3 + (boosting and 0.03 or 0)
    SND.loops.hiss.want = math.clamp((speed - 12) / 24, 0, 1) * (boosting and 0.18 or 0.12)
    SND.loops.hum.want = 0.4 - 0.34 * math.min(1, speed / 12)
    for name, l in pairs(SND.loops) do
        l.gain = lerp(l.gain, l.want * SND.MASTER * (near or 1), 1 - math.exp(-dt * 3))
        local d = 1 / math.clamp(l.gain, 0.013, 1)
        local x, y = d * math.sin(lean * 0.25), d * math.cos(lean * 0.25)
        for _, id in ipairs(l.voices) do pcall(vise.audio.move, id, x, y, 0) end
        if t >= l.nextAt and not started then started = true -- one long file per tick
            local id = soundStart(name, x, y, 1)
            l.nextAt = t + (id and SND.LENGTH - SND.LAP or 1)
            if id then table.insert(l.voices, id); if #l.voices > 2 then table.remove(l.voices, 1) end end
        end
    end
end

-- ---- animations: Hogwarts Legacy broom clips, one loose dictionary each: mods\stream\addon\hlbroom@<id>.zcd ----
local MAIN = { -- without all of these he does not get on; clip length in ms
    hover = 2333, hup = 2333, hdn = 2333, hl = 2333, hr = 2333, fwd = 2333, sl = 2333, sr = 2333, sup = 2000,
    sdn = 2067, mount = 667, mountrun = 1433, mountair = 667, intofly = 1333, intohover = 2333, tfwd = 967, tl = 967, tr = 967,
    tup = 967, tdn = 967, fl = 2333, fr = 2333, fup = 2333, fdn = 2333, dis = 3067, disrun = 1667, disair = 667,
    disdive = 667, rolll = 1300, rollr = 1300, crashwall = 3000, bumpfront = 1333, crashleft = 2000, crashright = 2000,
}
local DICTS = {}
for id, ms in pairs(MAIN) do DICTS[#DICTS + 1] = { dict = "hlbroom@" .. id, clips = { [id] = id }, ms = { [id] = ms } } end
local CLIP = {}
for _, d in ipairs(DICTS) do for id, c in pairs(d.clips) do CLIP[id] = { dict = J(d.dict), clip = J(c), ms = d.ms[id], id = id } end end
-- More of them. Every one of these is optional.
local EXTRA = { idle_look = 5400, idle_cheek = 3633, idle_stretch = 8133, idle_bugs = 2333, idle_wave = 6767, go_fwd = 967, go_left = 967, go_right = 967,
    mount_walk = 1767, mount_water = 667, mount_land = 1033, hit_l = 1333, hit_r = 1333, hit_f = 1333, hit_b = 1333, hvy_l = 2000, hvy_r = 2000,
    hhit_l = 1333, hhit_r = 1333, hhit_f = 1333, hhit_b = 1333, fastroll_l = 1000, fastroll_r = 1000, fall_fly = 4067 }
local IDLES = { "idle_look", "idle_bugs", "idle_cheek", "idle_look", "idle_stretch", "idle_wave" }
for id, ms in pairs(EXTRA) do CLIP[id] = { dict = J("hlbroom@" .. id), clip = J(id), ms = ms, id = id } end
local X = { ready = {}, tries = 0, nextAt = 0, count = 0 }
local function extraTick() -- asks for the dictionaries once a second, for 15 s at most
    if X.done or now() < X.nextAt then return end
    X.nextAt = now() + 1; X.tries += 1
    local missing, total = nil, 0
    for id in pairs(EXTRA) do
        total += 1
        if not X.ready[id] then
            if call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", CLIP[id].dict) then X.ready[id] = true; X.count += 1
            else missing = id; call("STREAMING::REQUEST_ANIM_DICT", "u32->", CLIP[id].dict) end
        end
    end
    if not missing or X.tries >= 15 then X.done = true; log(string.format("extra Hogwarts clips ready: %d of %d%s", X.count, total, missing and ", missing e.g. " .. missing or "")) end
end
local function have(id) return X.ready[id] == true end
local A = { id = nil, t0 = 0, loop = false }
local function dictsReady()
    local all = true
    for _, d in ipairs(DICTS) do
        local h = J(d.dict)
        if not call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", h) then all = false; call("STREAMING::REQUEST_ANIM_DICT", "u32->", h) end
    end
    return all
end
local function play(ped, id, blend, loop)
    local c = CLIP[id]
    if not c or A.id == id then return end
    if broom.animId~=id and (loop or id=="intohover" or id=="intofly") then
        startEase(B.alignHold and .45 or .30)
    elseif not loop then broom.ease=nil end
    local H, b = 8, buffer.create(0x98) -- same scripted-anim block as Web Shooters
    buffer.writeu32(b, H, c.dict); buffer.writeu32(b, H + 4, c.clip)
    buffer.writef32(b, H + 0xC, 1); buffer.writef32(b, H + 0x10, 1); buffer.writef32(b, H + 0x18, blend); buffer.writef32(b, H + 0x1C, 0.25)
    buffer.writei32(b, H + 0x20, -1); buffer.writeu32(b, H + 0x30, loop and 1 or 2); buffer.writef32(b, H + 0x48, -1)
    call("TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,sbuf->", ped, b)
    A.id = id; A.c = c; A.t0 = now(); A.loop = loop
    broom.animId=id; broom.animT=A.t0; broom.animMs=c.ms
    if GRIP[id] then broom.gripTarget = GRIP[id]
    elseif id == "hover" or id == "hup" or id == "hdn" or id == "hl" or id == "hr" or id:sub(1,5) == "mount" then
        broom.gripTarget = {0, 0, 0}
    end
end
local function animDone(early) return not A.c or (not A.loop and (now() - A.t0) * 1000 >= A.c.ms - (early or 0)) end
-- Low-speed brushing and floor contact do not trigger full-body reactions.
local function collisionReaction(ped,normal,incoming)
    if math.abs(normal[3])>.65 or incoming<3 or now()<(B.reactionAfter or 0) then return end
    if Guest.posed() and A.id == Guest.id then -- no rider's reaction: he does not sit on a broom
        Guest.bumps += 1; sound("bump", 1, math.clamp(incoming / 14, .35, 1), 0, .5)
        B.reactionAfter = now() + 1.2
        if incoming >= 8 then B.recoveryUntil = now() + .6; B.boosting = false end
        return
    end
    if A.c and not A.loop and not animDone(50) then return end
    local side=dot(normal,{math.cos(B.yaw),math.sin(B.yaw),0})
    local front=dot(normal,{-math.sin(B.yaw),math.cos(B.yaw),0})
    local id
    sound("bump",1,math.clamp(incoming/14,.35,1),math.clamp(-side,-1,1),.5)
    local st=B.anim
    if st and st.hover or incoming<8 then -- a light knock: the rider sways, the flight goes on. Hogwarts names the hover pair the other way round.
        local light=st and st.hover and "hhit_" or "hit_"
        local where=math.abs(side)>.45 and ((side>0)==(light=="hit_") and "l" or "r") or front<0 and "f" or "b"
        if have(light..where) then play(ped,light..where,.15,false); B.reactionAfter=now()+CLIP[light..where].ms/1000+.8; return end
    end
    if math.abs(side)>.45 then
        if incoming<8 then return end
        if incoming>=18 and have("hvy_l") and have("hvy_r") then
            id=side>0 and "hvy_l" or "hvy_r";play(ped,id,.15,false)
            B.recoveryUntil=now()+.8;B.reactionAfter=now()+CLIP[id].ms/1000+.8;B.boosting=false
            return
        end
        id=side>0 and "crashleft" or "crashright"
    else id=incoming>=8 and "crashwall" or "bumpfront" end
    -- crashfront is retargeted for inspection, but not packed: it tumbles
    -- the rider and needs a separately verified crash/dismount sequence.
    play(ped,id,.15,false)
    B.recoveryUntil=now()+CLIP[id].ms/1000
    B.reactionAfter=B.recoveryUntil+.8
    if B.anim then B.anim.roll=nil end
    B.boosting=false
end

local function stopAnim(ped, blend)
    if A.c then call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", ped, A.c.dict, A.c.clip, blend or 0.3) end
    A.id = nil; A.c = nil
end
-- A roll asked for while another script's pose is on him: he sweeps to that side instead. It is added to the step before the checks for walls, ground and cars.
Guest.SWEEP = { time = 0.9, side = 5, up = 1.2, rest = 0.4 }
Guest.rollL, Guest.rollR = 0, 0
function Guest.sweep(side) -- side: -1 left, 1 right. False: one is still running, or has only just ended
    if Guest.sw or now() < (Guest.swNext or 0) then return false end
    Guest.sw = { side = side, t = 0, far = 0, high = 0 }
    if side < 0 then Guest.rollL += 1 else Guest.rollR += 1 end
    return true
end
function Guest.rollNow() -- 0..1 through the ordinary barrel roll; nil without one
    if not (A.c and (A.id == "rolll" or A.id == "rollr" or A.id == "fastroll_l" or A.id == "fastroll_r")) then return nil end
    local k = (now() - A.t0) * 1000 / A.c.ms; return k < 1 and math.max(k, 0) or nil
end
function Guest.sweepEnd(why)
    local s = Guest.sw; if not s then return end
    Guest.sw = nil; Guest.swNext = now() + Guest.SWEEP.rest
    log(string.format("sweep to the %s: %.1f m in %.2f s, %s", s.side < 0 and "left" or "right", s.far, s.t, why))
end
function Guest.sweepStep(dt) -- how far to the side and up this frame
    local s, S = Guest.sw, Guest.SWEEP; local k = math.exp(-3.5 * dt)
    local lag = Guest.lag; if lag then Guest.lag = len(lag) > 0.005 and mul(lag, k) or nil end -- the camera follows half of it at once, the rest a little later
    if not s then return nil end
    if not Guest.posed() or not A.id or A.id:sub(1, 5) ~= "pose:" then Guest.sweepEnd("the pose ended"); return nil end -- it may change to a rolling pose meanwhile
    s.t = math.min(s.t + dt, S.time); local u = s.t / S.time
    local far, high = S.side * u * u * (3 - 2 * u), S.up * math.sin(math.pi * u)
    local d = (far - s.far) * s.side; local v = { math.cos(B.yaw) * d, math.sin(B.yaw) * d, high - s.high }
    s.far, s.high = far, high
    Guest.lag = add(Guest.lag or { 0, 0, 0 }, { v[1], v[2], 0 }, 0.5)
    return v
end
function Guest.tick(ped, st) -- true while the other script's pose is on him
    if Guest.posed() and not Guest.loaded() and A.id and A.id:sub(1, 5) == "pose:" then return true end -- the next pose is still loading: the old one goes on
    if not Guest.posed() or not Guest.loaded() then
        if A.id and A.id:sub(1, 5) == "pose:" then A.id = "mount"; A.c = nil end -- from here straight into the riding clips
        return false
    end
    st.roll = nil
    if A.id ~= Guest.id then
        if A.id and A.id:sub(1, 5) == "pose:" and now() - A.t0 < 0.4 then return true end
        CLIP[Guest.id] = { dict = Guest.dict, clip = Guest.clip, ms = Guest.ms, id = Guest.id }
        play(ped, Guest.id, 0.35, true); A.check = now()
    elseif now() - (A.check or 0) > 0.5 then -- something else stopped it: play it again
        A.check = now()
        if not call("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", ped, A.c.dict, A.c.clip, 3) then A.id = "pose:"; play(ped, Guest.id, 0.2, true) end
    end
    return true
end
-- which clip fits the flight right now: one-shots (mount, into fly / hover, rolls) run to their end first
local function animTick(ped, st)
    if not dictsReady() or Guest.tick(ped, st) then return end
    local idling = A.id ~= nil and A.id:sub(1, 5) == "idle_"
    local still = st.hover and st.idle
    if A.c and not A.loop and not animDone(150) and not (idling and not still) then return end -- an idle break stops as soon as you steer
    if idling then A.id = "idle_over" end
    local id
    if st.roll then id = st.roll; st.roll = nil; play(ped, id, 0.2, false); return end
    if A.id == "mountair" and st.hover and have("mount_land") then play(ped, "mount_land", 0.25, false); return end
    if not still or A.id ~= "hover" then X.idleAt = now() + 9 + math.random() * 9
    elseif now() >= (X.idleAt or math.huge) then
        X.idleAt = nil; X.idleN = (X.idleN or math.random(#IDLES)) % #IDLES + 1
        local pick = IDLES[X.idleN]
        if have(pick) then play(ped, pick, 0.35, false); return end
    end
    if st.hover then
        if A.id and A.id ~= "hover" and A.id:sub(1, 1) ~= "h" and A.id ~= "mount" and A.id ~= "mountair" and A.id ~= "mountrun" and A.id ~= "intohover" and A.id ~= "mount_water" and A.id ~= "mount_walk" and not hoverish(A.id) then play(ped, "intohover", 0.3, false); return end
        id = st.vy > 0.3 and "hup" or st.vy < -0.3 and "hdn" or st.side < -0.4 and "hl" or st.side > 0.4 and "hr" or "hover"
    else
        if A.id == nil or A.id == "hover" or A.id == "hup" or A.id == "hdn" or A.id == "hl" or A.id == "hr" or A.id == "mount" or A.id == "mountair" or A.id == "mountrun" or A.id == "mount_walk" or A.id == "mount_water" or (hoverish(A.id) and A.id:sub(1, 3) ~= "go_") then play(ped, "intofly", 0.3, false); return end
        local t, cl = st.turn, st.climb
        if st.boost then id = cl > 0.35 and "tup" or cl < -0.35 and "tdn" or t < -0.35 and "tl" or t > 0.35 and "tr" or "tfwd"
        elseif st.fast then id = cl > 0.35 and "fup" or cl < -0.35 and "fdn" or t < -0.35 and "fl" or t > 0.35 and "fr" or "fwd"
        elseif st.creep and math.abs(cl) <= 0.35 and have("go_fwd") and have("go_left") and have("go_right") then id = t < -0.35 and "go_left" or t > 0.35 and "go_right" or "go_fwd"
        else id = cl > 0.35 and "sup" or cl < -0.35 and "sdn" or t < -0.35 and "sl" or t > 0.35 and "sr" or "fwd" end
    end
    if id ~= A.pending then A.pending = id; A.pendingAt = now() end
    if id ~= A.id and now() - (A.pendingAt or 0) >= 0.12 and now() - A.t0 > 0.25 then play(ped, id, 0.35, true) end
    if A.c and A.loop and now() - (A.check or 0) > 0.5 then -- something else stopped it: play it again
        A.check = now()
        local playing = call("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", ped, A.c.dict, A.c.clip, 3)
        if playing then A.misses = 0 end
        if playing and not A.told then A.told = true; log("riding clip plays: " .. A.id) end
        if not playing then A.misses = (A.misses or 0) + 1; if A.misses == 6 then log("riding clips keep stopping: " .. A.id) end end
        if not playing then local k = A.id; A.id = nil; play(ped, k, 0.2, true) end
    end
end

-- ---- mount / dismount ----
local function endDive(ped)
    local st = call("PED::GET_PED_PARACHUTE_STATE", "h->i32", ped) or -1
    if call("PED::IS_PED_IN_PARACHUTE_FREE_FALL", "h->b", ped) or st >= 1 then call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, true, false) end
end
function Wand.settled() return A.id ~= nil and not (A.id:find("roll") and not animDone(150)) and A.id:sub(1, 5) ~= "mount" end
local Seat = { hover = { 0, 0, -0.76 } } -- hips below the player's origin while hovering; measured again in every hover
local function hips(ped) -- world offset of the hips from the player's origin
    local b = gripBone(ped, "SKEL_ROOT") or gripBone(ped, "SKEL_Pelvis"); if not b then return nil end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not finitePoint(x, y, z) then return nil end
    local d = add(b, { x, y, z }, -1)
    return len(d) < 4 and d or nil
end
local function turned(v, yaw) return { v[1] * math.cos(yaw) - v[2] * math.sin(yaw), v[1] * math.sin(yaw) + v[2] * math.cos(yaw), v[3] } end
local function seatTick(ped)
    local s = Seat.from
    if not s then
        Seat.shift = nil
        if A.id == "hover" and now() - A.t0 > 1 and len(B.v) < 0.3 and math.abs(B.pitch) < 0.05 and math.abs(B.roll) < 0.05 then
            local h = hips(ped); if h then Seat.hover = add(Seat.hover, add(turned(h, -B.yaw), Seat.hover, -1), 0.1) end
        end
        return
    end
    local age, length = now() - Seat.t0, Seat.length
    local h = hips(ped)
    if not h or age > length + 0.8 or not B.on then Seat.from = nil; Seat.shift = nil; return end
    local u = math.clamp(age / length, 0, 1); u = u * u * (3 - 2 * u)
    local out = 1 - math.clamp((age - length - 0.4) / 0.4, 0, 1)
    Seat.shift = mul(add(add(s, add(turned(Seat.hover, B.yaw), s, -1), u), h, -1), out)
end
local function place()
    local s = Seat.shift or { 0, 0, 0 }
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", car.h, B.p[1] + s[1], B.p[2] + s[2], B.p[3] + (B.bob or 0) + s[3], false, false, true, -1.0)
    call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", car.h, math.rad(B.pitch), math.rad(B.roll), B.yaw, 2, false) -- radians, as Web Shooters
end
-- ---- legs and handle against the world ----
-- Three rods, hips to each foot and hips to the broom's tip, are checked against walls, cars and ground.
local Legs = { low = 1.0, turn = 0 }
local function legsReset() Legs.low = 1.0; Legs.turn = 0; Legs.touch = nil; Legs.rods = nil end
local function legsRead(ped, dt)
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not finitePoint(x, y, z) then Legs.rods = nil; return end
    local function off(name) local b = gripBone(ped, name); if not b then return nil end; b = add(b, { x, y, z }, -1); return len(b) < 2.6 and b or nil end
    local hip, lf, rf = off("SKEL_Pelvis"), off("SKEL_L_Toe0") or off("SKEL_L_Foot"), off("SKEL_R_Toe0") or off("SKEL_R_Foot")
    if not hip or not lf or not rf then Legs.rods = nil; Legs.low = lerp(Legs.low, 1.0, 1 - math.exp(-3 * dt)); return end
    local lk, rk = off("SKEL_L_Calf"), off("SKEL_R_Calf")
    local lowest = math.min(lf[3], rf[3], lk and lk[3] or 0, rk and rk[3] or 0)
    local want = math.clamp(-lowest + 0.08, 1.0, 1.95)
    Legs.low = lerp(Legs.low, want, 1 - math.exp(-(want > Legs.low and 5 or 2) * dt))
    local cp = math.cos(math.rad(B.pitch))
    local ahead = { -math.sin(B.yaw) * cp, math.cos(B.yaw) * cp, math.sin(math.rad(B.pitch)) }
    local seat = add(hip, { 0, 0, -0.1 })
    Legs.rods = { { hip, lf }, { hip, rf }, { seat, add(seat, ahead, 0.95) } }
end
local function legsPush(ped, nextP) -- returns the corrected position
    local rods = Legs.rods; if not rods then return nextP end
    Legs.turn = Legs.turn % 3 + 1
    local busy = Legs.touch and now() - Legs.touch < 0.5 -- touching something: check all three, otherwise one per tick
    for i = 1, 3 do
        if busy or i == Legs.turn then
            local a, b = add(nextP, rods[i][1]), add(nextP, rods[i][2])
            local hit, n, _, what = ray(a, add(b, unit(add(b, a, -1)), 0.08), ped)
            local depth = hit and dot(add(hit, b, -1), n) + 0.08 or 0
            if depth > 0 and depth < 1.5 then
                local floorish = n[3] > 0.65
                local moved = add(nextP, n, math.min(depth, floorish and 0.12 or 0.3))
                local wall = ray(nextP, add(moved, n, 0.3), ped) -- never push him into something else
                if not wall then
                    nextP = moved
                    local base = carSpeed(what) -- a touch on a moving vehicle counts at the difference in speed
                    local incoming = -dot(base and add(B.v, base, -1) or B.v, n)
                    if Fall.check(n, incoming, base) then B.p = nextP; Fall.off(ped, n, incoming, base); return nil end
                    if incoming > 0 then
                        if not floorish and incoming >= 3 then collisionReaction(ped, n, math.min(incoming, 7.5)) end
                        B.v = add(B.v, n, incoming); B.lift = 0; B.lifted = 0
                    end
                    if not Legs.touch then log("leg or handle touch: pushed clear") end
                    Legs.touch = now()
                end
            end
        end
    end
    return nextP
end

-- ---- calling the broom: hold the button that gets on. It flies in and waits beside him; in a fall it catches him. Hold again: it leaves ----
-- On its way the hidden carrier flies with it, so ribbons and grip work as in flight. All places here are the carrier's; the broom hangs about 1 m under it.
local Call: any = { hold = 0.3, from = 38, wait = 45 }
local function yawOf(v, or_) return math.abs(v[1]) + math.abs(v[2]) > 0.05 and math.atan2(-v[1], v[2]) or or_ end
local function pedAt(ped) local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true); return x and { x, y, z } or nil end
function Call.stop(why) -- gone at once
    if not Call.st then return end
    Call.st = nil; B.v = { 0, 0, 0 }; B.pitch = 0; B.roll = 0
    if not B.on then soundStop(); ribbonShow(false); broomDelete(why ~= "script unloaded") end
    if why then log("called broom: " .. why) end
end
function Call.take(ped) -- he gets on: where is the broom, if near enough to slide into his hands
    local c = Call.c; local st = Call.st; if not st then return nil end
    Call.st = nil; local p = pedAt(ped); local s = broom.shown
    if st == "find" or st == "go" or not c or not p or not s or not broom.visible or Call.h ~= broom.h or len(add(c, p, -1)) > 5 then
        if broom.h and broom.visible then broomDelete(true) end; ribbonShow(false); return nil
    end
    broom.fade = nil; call("ENTITY::RESET_ENTITY_ALPHA", "h->", broom.h)
    local q = qfromAngles(math.rad(B.pitch), math.rad(B.roll), B.yaw)
    return { p = add(c, qrotate(q, s.point)), q = qmul(q, s.q) }
end
function Call.hand(w) -- after place(): the same spot, seen from the carrier under him
    local s = Seat.shift or { 0, 0, 0 }; local at = { B.p[1] + s[1], B.p[2] + s[2], B.p[3] + (B.bob or 0) + s[3] }
    local q = qfromAngles(math.rad(B.pitch), math.rad(B.roll), B.yaw); local back = { -q[1], -q[2], -q[3], q[4] }
    broom.ease = { at = now(), duration = 0.35, point = qrotate(back, add(w.p, at, -1)), q = qmul(back, w.q) }
end
function Call.beside(ped, p) -- a free place next to him, along the way he faces
    local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0; Call.face = h
    local f, r = { -math.sin(h), math.cos(h), 0 }, { math.cos(h), math.sin(h), 0 }
    if call("PED::IS_PED_SWIMMING", "h->b", ped) == true then return add(add(p, r, 1), { 0, 0, 1.4 }) end
    for _, o in ipairs({ mul(r, 0.95), mul(r, -0.95), mul(f, 1.6) }) do
        local mid = add(p, o)
        if not ray(p, add(mid, unit(o), 0.25), ped) and not ray(add(mid, f, -0.9), add(mid, f, 1.1), ped) then
            local g = ray(add(mid, { 0, 0, 0.4 }), add(mid, { 0, 0, -2.4 }), ped)
            if g then return { mid[1], mid[2], g[3] + 1.9 } end
        end
    end
    return add(p, { 0, 0, 1.5 }) -- no room: above his head, out of the walls
end
function Call.falling(ped, p)
    local _, _, vz = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", ped, -1)
    return (vz or 0) < -5 and call("PED::IS_PED_SWIMMING", "h->b", ped) ~= true and not ray(p, add(p, { 0, 0, -5 }), ped)
end
function Call.start(ped, t)
    if Call.st and Call.st ~= "go" then
        if Call.st == "find" then return end
        Call.st = "go"; Call.t = t; log("called broom: sent away"); sound("turn", 3, 0.5); return
    end
    if Guest.hides() then return end
    Call.stop(); Call.st = "find"; Call.t = t; Call.try = 0; Call.ped = ped; Call.h = nil; Call.c = nil; Call.v = { 0, 0, 0 }; Call.over = 0
    soundStart("summon", 0, 1, 0.8 * SND.MASTER)
end
function Call.path(ped, p) -- one try a frame: high up in front of the camera first, with a free way down; true once there is one
    local n = Call.try; Call.try += 1
    if Call.catch then -- he falls: it comes from the front, a little under him
        local a = (Call.cam or 0) + (n % 2 == 0 and 0.5 or -0.5); local d = { -math.sin(a), math.cos(a), 0 }
        Call.S = add(mul(d, 24), { 0, 0, 6 }); Call.C = add(mul(d, 9), { 0, 0, -5 }); Call.long = 0.95; return true
    end
    local H = Call.goal; local angles = { 0.7, -0.7, 0.3, -0.3, 1.3, -1.3, 2.2, -2.2, 3.1 }
    if n < 2 * #angles then
        local a = (Call.cam or 0) + angles[n % #angles + 1]; local d = { -math.sin(a), math.cos(a), 0 }; local steep = n >= #angles
        local S, K = add(mul(d, steep and 20 or Call.from), { 0, 0, steep and 26 or 13 }), add(mul(d, steep and 6 or 13), { 0, 0, 1.6 })
        local mid = add(add(mul(S, 0.25), K, 0.5), { 0, 0, 0 }) -- the middle of the curve
        if ray(H, add(H, mul(K, 0.5)), ped) or ray(add(H, mul(K, 0.5)), add(H, mid), ped) or ray(add(H, mid), add(H, S), ped) then return false end
        Call.S = S; Call.C = K; Call.long = 2.3; return true
    end
    local hit, _, d = ray(H, add(H, { 0, 0, 25 }), ped); local up = hit and math.max(0, d - 1.5) or 25 -- no way in from the side
    Call.S = { 0, 0, up }; Call.C = { 0, 0, up * 0.4 }; Call.long = 0.6 + up * 0.05; return true
end
function Call.tick(ped, t, dt)
    local st = Call.st; if not st then return end
    if Call.ped ~= ped or Guest.hides() then Call.stop("character changed or hidden"); return end
    if call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) == true then Call.stop("dead"); return end
    if st ~= "go" and call("PED::IS_PED_IN_ANY_VEHICLE", "h,i32,i32,i32->b", ped, 0, 0, 1) == true then Call.st = "go"; Call.t = t; st = "go" end
    local p = pedAt(ped); if not p then return end
    if not carrierTick(ped) then if t - Call.t > 10 then Call.stop("the carrier is not there") end; return end
    if not (broom.h and call("ENTITY::DOES_ENTITY_EXIST", "h->b", broom.h)) then -- first call, or another broom was picked
        Call.h = nil; if broom.h then broom.h = nil; broom.phase = "idle" end
        if broom.phase == "failed" then Call.stop("the broom did not load"); return end
        broomSpawn(p); return
    end
    if ribbonsWanted() and not Rib.ready and not Rib.failed then ribbonSpawn(p); return end
    local f = camera(); if f then Call.cam = yawOf(f, 0) end
    if st ~= "go" and t >= (Call.lookAt or 0) then Call.lookAt = t + 0.15; Call.catch = st ~= "wait" and Call.falling(ped, p) end
    if st == "find" then
        if not Call.goal or Call.try == 0 then Call.goal = Call.catch and p or Call.beside(ped, p); Call.near = p end
        if not Call.path(ped, p) then return end
        Call.st = "in"; st = "in"; Call.t = t; Call.H = Call.goal; Call.c = add(Call.H, Call.S); B.yaw = yawOf(mul(Call.S, -1), 0); B.pitch = 0; B.roll = 0; Call.whoosh = nil
        log(string.format("called broom: comes from %.0f m, %.0f m up, way %d%s", len(flat(Call.S)), Call.S[3], Call.try, Call.catch and ", to catch you" or ""))
    end
    local old = Call.c; local c, want, flat_ = old, nil, 0 -- flat_: 0..1, how far it has turned to its place
    if st == "in" then
        local u = math.clamp((t - Call.t) / Call.long, 0, 1); local e = 1 - (1 - u) ^ 2; local k = 1 - e
        if Call.catch then Call.H = add(p, { 0, 0, 0.5 })
        else
            if len(add(p, Call.near, -1)) > 1 then Call.near = p; Call.goal = Call.beside(ped, p) end
            Call.H = add(Call.H, add(Call.goal, Call.H, -1), 1 - math.exp(-7 * dt))
        end
        c = add(add(add(Call.H, Call.S, k * k), Call.C, 2 * k * e), { 0, 0, Call.over }); flat_ = math.clamp((e - 0.72) / 0.28, 0, 1)
        if not Call.whoosh and u > 0.35 then Call.whoosh = true; sound("turn", 3, 0.7, Call.side) end
        if u >= 1 then
            if Call.catch then log("called broom: catches you"); Call.c = c; B.wantMount = t; return end
            Call.st = "wait"; Call.t = t; Call.over = 0; log("called broom: waits beside you")
        end
    elseif st == "wait" then
        local gap = len(add(p, Call.near, -1))
        if gap > 14 then -- he is away: a new flight from here
            Call.near = p; Call.goal = Call.beside(ped, p); Call.S = add(c, Call.goal, -1); Call.C = add(mul(Call.S, 0.4), { 0, 0, 3 }); Call.H = Call.goal; Call.long = math.clamp(gap / 12, 1.2, 4)
            if len(Call.S) > 90 then Call.stop("too far away"); return end
            Call.st = "in"; Call.t = t
        elseif gap > 3 then Call.near = p; Call.goal = Call.beside(ped, p); Call.still = t
        elseif len(add(p, Call.last or p, -1)) > 0.3 * dt then Call.still = t
        elseif gap > 0.5 and t - (Call.still or t) > 0.4 and len(flat(add(p, Call.goal, -1))) > 2.2 then Call.near = p; Call.goal = Call.beside(ped, p) end -- he stopped a little way off: come up to him
        Call.last = p
        local to = add(Call.goal, c, -1); local d = len(to)
        Call.v = add(Call.v, add(mul(unit(to), math.min(9, d * 3)), Call.v, -1), 1 - math.exp(-5 * dt))
        c = add(c, Call.v, dt); flat_ = 1
        if t - Call.t > Call.wait and d < 0.5 then Call.st = "go"; Call.t = t; log("called broom: leaves, you did not get on") end
    else -- go
        local age = t - Call.t; if age > 1.5 then Call.stop("gone"); return end
        local d = { -math.sin(B.yaw), math.cos(B.yaw), 0.55 }; c = add(c, d, (2 + 20 * age) * dt)
        call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", broom.h, math.floor(255 * math.clamp((1.4 - age) / 0.6, 0, 1)), false)
    end
    local step = add(c, old, -1); local l = len(step)
    if l > 0.02 and st ~= "find" and not Call.catch then -- something in the way (measured at the broom, not at the carrier): over it, not through it
        local a = add(old, { 0, 0, -0.95 }); local hit = ray(a, add(add(a, step), unit(step), 0.9), ped)
        if hit then
            if st == "in" then Call.over = math.min(Call.over + 9 * dt, 5); c = add(old, { 0, 0, 9 * dt }) else c = old; Call.v = { 0, 0, 0 }; if st == "go" then c = add(old, { 0, 0, 6 * dt }) end end
        elseif st == "in" then Call.over = Call.over * math.exp(-1.5 * dt) end
    end
    local v = mul(add(c, old, -1), 1 / dt); local speed = len(v); Call.c = c
    B.v = add(B.v, add(v, B.v, -1), 1 - math.exp(-10 * dt)) -- the ribbons hang by it
    local yaw = speed > 1.2 and yawOf(v, B.yaw) or B.yaw; if st ~= "go" and (flat_ > 0) then yaw += angleDiff(yaw, Call.face or yaw) * flat_ end
    local turn = math.clamp(angleDiff(B.yaw, yaw) * 6, -3, 3) * (1 - math.exp(-9 * dt)) / 6; if st ~= "go" then B.yaw += turn * 2 end
    local nose = speed > 1.2 and math.deg(math.asin(math.clamp(v[3] / speed, -1, 1))) * (1 - flat_) or 0
    B.pitch = lerp(B.pitch, math.clamp(nose, -50, 45), 1 - math.exp(-7 * dt)); B.roll = lerp(B.roll, math.clamp(-turn / dt * 14, -50, 50) * (1 - flat_), 1 - math.exp(-5 * dt))
    local bob = st == "wait" and 0.04 * math.sin(t * 1.9) or 0
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", car.h, c[1], c[2], c[3] + bob, false, false, true, -1.0)
    call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", car.h, math.rad(B.pitch), math.rad(B.roll), B.yaw, 2, false)
    if Call.h ~= broom.h then Call.h = broom.h; broom.propQ = { 0, 0, 0, 1 }; broomAttach(); broomShow() end
    if st ~= "go" then broomFade() end; ribbonTick(dt)
    local away = add(c, p, -1); local far = len(away); local _, right = camera(); Call.side = right and far > 1.5 and math.clamp(dot(away, right) / far, -1, 1) or 0
    soundTick(dt, speed, Call.side * 4, false, math.clamp(1.3 - far / 32, 0, 1))
end

local function mount(ped)
    if vise.exports.has("webswing.release") then -- hanging on a web: let go first, or both pull at him
        local ok, was = pcall(vise.exports.call, "webswing.release"); if ok and was then log("web let go for the broom") end
    end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0
    -- Capture approach motion before attachment changes the player's velocity.
    local vx, vy, vz = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", ped, -1)
    endDive(ped)
    local run = math.sqrt((vx or 0) ^ 2 + (vy or 0) ^ 2)
    local keep = run > 1 and math.min(run, 8) / run or 0 -- a running start keeps its speed
    local h0 = hips(ped); local waiting = Call.take(ped)
    B.p = { x, y, z + 0.6 }; B.v = { (vx or 0) * keep, (vy or 0) * keep, 2 }; B.yaw = h; B.pitch = 0; B.roll = 0
    if Fall.t0 then Fall.t0 = nil; Fall.v = nil; Fall.hurtAt = nil; Fall.h0 = nil; Fall.stopAt = nil; Fall.limpAt = nil end
    Fall.drop(); B.drift = nil; B.slingUntil = nil; Stop.now = nil; Stop.slide = nil; Stop.k = 0; Stop.drift = 0; Stop.held = false
    B.on = true; B.onSince = now(); legsReset(); B.ped = ped; B.safe = nil; B.offUntil = nil; B.alignHold=false
    B.boostLocked = false; B.boosting = false; B.anim = nil; B.bob = 0; B.plane = nil; B.braked = nil; B.backing = nil; B.walkStick = true; B.flown = nil; B.startZ = z; Aim.tilt = 0
    X.idleAt=nil; B.wasBoost=false; B.recoveryUntil=nil; B.reactionAfter=nil; broom.propQ={0,0,0,1}
    B.yawRate = 0; B.keyRate = 0; B.lift = 0; B.lifted = 0; Aim.off = 0; Aim.cam = nil; Aim.lookAt = nil; Aim.low = 0; Aim.rx = nil -- what aiming with the wand left over ends with the ride
    A.pending = nil
    invincible(ped, true)
    local id = (vz or 0) < -3 and "mountair" or run > 3 and "mountrun" or "mount"
    if id == "mount" and run > 1 and have("mount_walk") then id = "mount_walk" end
    if have("mount_water") and (call("PED::IS_PED_SWIMMING", "h->b", ped) or call("ENTITY::IS_ENTITY_IN_WATER", "h->b", ped)) then id = "mount_water" end
    sound("mount", 1, 0.8)
    Seat.from = h0 and add(h0, { 0, 0, -0.6 }) or nil; Seat.t0 = now(); Seat.length = CLIP[id].ms / 1000; Seat.shift = nil
    seatTick(ped); place()
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", ped, car.h, -1, 0, 0, CFG.seatUp, 0, 0, 0, false, false, false, false, 2)
    A.id = nil; play(ped, id, 0.2, false)
    HUD.active = true; UI.started()
    if broom.h and call("ENTITY::DOES_ENTITY_EXIST", "h->b", broom.h) then -- already waiting: in his hands from the first frame
        if waiting then Call.hand(waiting) end
        broomAttach(); if not Guest.hides() and not broom.visible then broomShow() end
        log("mounted, broom was waiting: " .. BROOMS[broom.selected])
    else log("mounted") end
end
local function dismount(ped, why, landed, thrown)
    if not B.on then return end
    B.on = false; B.alignHold=false; Guest.sweepEnd(thrown and "crash" or "off the broom"); Guest.lag = nil; Guest.swNext = nil
    soundStop()
    if why ~= "script unloaded" and not thrown then sound("dismount", 1, 0.8) end
    flightCamOff(why ~= "script unloaded" and (thrown and 700 or 400) or nil)
    ribbonShow(false); broomDelete(why ~= "script unloaded")
    if thrown then Guest.thrown += 1 end
    local posed = A.id ~= nil and A.id:sub(1, 5) == "pose:"
    B.drift = nil
    local fly = thrown -- the riding clip holds him until the body physics have him
    if not fly then stopAnim(ped, posed and 0.3 or 0.1) end
    call("ENTITY::DETACH_ENTITY", "h,b,b->", ped, true, true)
    local under = ray(add(B.p, { 0, 0, 0.6 }), add(B.p, { 0, 0, -1.05 }), ped)
    if under and B.p[3] < under[3] + 1.02 then B.p[3] = under[3] + 1.02 end -- never let him go with his feet in the ground
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, B.p[1], B.p[2], B.p[3] + (thrown and B.bob or 0), false, false, true, -1.0)
    call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", ped, fly and math.rad(B.pitch) or 0, fly and math.rad(B.roll) or 0, B.yaw, 2, false)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", ped, true, true, false)
    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, B.v[1], B.v[2], math.min(B.v[3], 0))
    B.safe = now() + 2.0 -- no fall damage for a moment after getting off
    local hs = len(flat(B.v))
    if fly then -- nothing to clear
    elseif thrown then
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
    elseif posed and landed then -- he comes down on his feet, there is no broom to step off
    elseif dictsReady() then play(ped, landed and (hs > 4 and "disrun" or "dis") or (B.v[3] < -6 and "disdive" or "disair"), 0.2, false) end
    B.offUntil = now() + (A.c and A.c.ms / 1000 or 0) + 0.15
    B.offPed = ped
    HUD.meter = nil; HUD.active = nil
    log("dismounted (" .. why .. ")")
end

-- ---- vehicles that drive into you ----
-- The nearby list comes from the game five times a second; each moving vehicle close by is then followed every tick.
local Cars = { list = {}, at = 0, size = {} }
local function carBox(car) -- the model's own size, cached
    local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", car); if not model then return nil end
    local s = Cars.size[model]
    if s == nil then
        local a, b = buffer.create(16), buffer.create(16)
        call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, a, b)
        local lo = { buffer.readf32(a, 0), buffer.readf32(a, 4), buffer.readf32(a, 8) }
        local hi = { buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8) }
        local w, l, h = hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3]
        if not (w > 0.4 and w < 8 and l > 1 and l < 40 and h > 0.4 and h < 12) then lo, hi = { -1, -2.4, -0.7 }, { 1, 2.4, 0.8 } end
        s = { lo = lo, hi = hi }; Cars.size[model] = s
    end
    return s
end
local function carsScan(ped)
    if now() < Cars.at or not (vise.memory and vise.memory.read) then return end
    Cars.at = now() + 0.2; Cars.list = {}
    local out = buffer.create(16)
    call("PED::GET_PED_NEARBY_VEHICLES", "h,buf->", ped, out)
    local at = buffer.readu32(out, 0) + buffer.readu32(out, 4) * 4294967296
    if at < 65536 then return end
    local head = vise.memory.read(at, 0x28); if not head or buffer.readu32(head, 0x10) ~= 16 then return end
    local n = math.min(buffer.readu32(head, 8), 32); if n < 1 then return end
    local refs = vise.memory.read(at + 0x28, n * 16); if not refs then return end
    for i = 0, n - 1 do
        local car = buffer.readstring(refs, i * 16, 16)
        if car ~= NOBODY and call("ENTITY::DOES_ENTITY_EXIST", "h->b", car) and call("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", car) then
            local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", car, true)
            local d = x and len(add({ x, y, z }, B.p, -1))
            if d and d < 25 then Cars.list[#Cars.list + 1] = { car = car, d = d } end
        end
    end
    if not Cars.told then Cars.told = true; log(string.format("vehicle watch works: %d in the game's list", n)) end
    table.sort(Cars.list, function(a, b) return a.d < b.d end)
    for i = #Cars.list, 5, -1 do Cars.list[i] = nil end
end
local function boxEntry(a, b, lo, hi) -- first touch of the way a -> b with a box: share of the way, axis, side
    local t0, t1, axis, side = 0, 1, nil, 0
    for i = 1, 3 do
        local d = b[i] - a[i]
        if math.abs(d) < 1e-6 then if a[i] < lo[i] or a[i] > hi[i] then return nil end
        else
            local u, w = (lo[i] - a[i]) / d, (hi[i] - a[i]) / d; local s = -1
            if u > w then u, w = w, u; s = 1 end
            if u > t0 then t0 = u; axis = i; side = s end
            t1 = math.min(t1, w); if t0 > t1 then return nil end
        end
    end
    return t0, axis, side
end
local function carsHit(ped, nextP, dt) -- corrected position, direction away from the car, its velocity, speed of the hit
    carsScan(ped)
    if now() < (Cars.again or 0) then return nil end
    for _, c in ipairs(Cars.list) do
        local vx, vy, vz = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", c.car, -1)
        local v = vx and { vx, vy or 0, vz or 0 }
        if v and len(v) > 3 and not Wand.tows(c.car) then -- standing ones are met by the exact rays
            local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", c.car, true)
            local rx, ry, rz = call("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", c.car, 2)
            local s = finitePoint(x, y, z) and finitePoint(rx, ry, rz) and carBox(c.car)
            if s then
                local q = qfromAngles(rx, ry, rz); local inv = { -q[1], -q[2], -q[3], q[4] }
                local rel = add(B.v, v, -1)
                local h = s.hi[3] - s.lo[3]; local l = s.hi[2] - s.lo[2]
                local tall = h > 2.1 -- vans, trucks, buses: one box; cars: body, and a shorter cabin on top
                local body = { s.lo, { s.hi[1], s.hi[2], tall and s.hi[3] or s.lo[3] + h * 0.62 } }
                local cabin = not tall and { { s.lo[1] + 0.1, s.lo[2] + l * 0.12, s.lo[3] }, { s.hi[1] - 0.1, s.hi[2] - l * 0.3, s.hi[3] } }
                local rods = Legs.rods
                local points = rods and { rods[1][1], add(rods[1][1], { 0, 0, 0.6 }), rods[1][2], rods[2][2], rods[3][2] } or { { 0, 0, -0.8 }, { 0, 0, -0.2 } }
                for _, p in ipairs(points) do
                    local to = add(add(nextP, p), { x, y, z }, -1)
                    local a, b = qrotate(inv, add(to, rel, -dt * 1.5)), qrotate(inv, to)
                    for _, box in ipairs({ body, cabin or nil }) do
                        local t, axis, side = boxEntry(a, b, box[1], box[2])
                        if t and axis then
                            local n = { 0, 0, 0 }; n[axis] = side; n = qrotate(q, n)
                            local incoming = -dot(rel, n)
                            if incoming > 1 then
                                local face = side > 0 and box[2][axis] or box[1][axis]
                                local out = math.clamp((face - b[axis]) * side + 0.1, 0, 1.2)
                                Cars.again = now() + 0.35
                                return add(nextP, n, out), n, v, incoming
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

-- ---- crashes ----
function Fall.check(n, incoming, base) -- hard and straight enough to throw him off?
    if base and now() < Wand.spare and len(base) > 3 then return false end -- flung at him by his own blast
    local m = Fall.LIMITS[Fall.mode]
    if not m or incoming < 3 or now() - (B.onSince or 0) <= 2 then return false end
    if n[3] > 0.65 then return incoming >= m.floor end
    if incoming < m.knock then return false end
    return incoming >= m.hard or incoming >= m.share * len(base and add(B.v, base, -1) or B.v) -- along a wall it is a scrape
end
-- The broom without its rider: thrown by the script, so its file needs no physics. It spins, bounces, comes to lie, and is gone after some seconds.
function Fall.drop()
    if B.on or not Fall.t0 then Fall.guard(nil, false) end -- riding again: the protection of the last fall ends
    local l = Fall.loose; if l then Fall.loose = nil; deleteEntity(l.h) end
end
function Fall.let(v, hard)
    Fall.drop()
    if Guest.hides() and not broom.visible then return end -- another script flies him without a broom: none falls out of the air
    local h, at = broom.h, broom.at
    if not h or not at or not call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) then return end
    local model = BROOMS[broom.selected]
    local qc = qfromAngles(math.rad(B.pitch), math.rad(B.roll), B.yaw); local q = qmul(qc, at.q)
    local mid = mul(add(MODEL_GRIP[model], MODEL_BRUSH[model]), 0.5)
    local s = Seat.shift or { 0, 0, 0 }
    local c = add(add(add({ B.p[1], B.p[2], B.p[3] + (B.bob or 0) }, s), qrotate(qc, at.origin)), qrotate(q, mid))
    local axis = unit({ math.cos(B.yaw), math.sin(B.yaw), 0.6 * (math.random() - 0.5) })
    call("ENTITY::DETACH_ENTITY", "h,b,b->", h, false, false)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
    call("ENTITY::RESET_ENTITY_ALPHA", "h->", h); call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
    Fall.loose = { h = h, c = c, q = q, mid = mid, shaft = unit(add(MODEL_GRIP[model], MODEL_BRUSH[model], -1)), v = v, axis = axis, spin = -(hard and 9 or 6) * (0.8 + 0.4 * math.random()), t0 = now(), wet = 0 }
    broom.h = nil; broom.phase = "idle"; broom.visible = false; broom.fade = nil
end
function Fall.place(l)
    local o = add(l.c, qrotate(l.q, l.mid), -1); local x, y, z = qangles(l.q)
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", l.h, o[1], o[2], o[3], false, false, true, -1.0)
    call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", l.h, x, y, z, 2, false)
end
function Fall.lie(l, n, at, why) l.rest = now(); l.n = n; l.c = at; l.why = why; l.from = l.q
    local s = qrotate(l.q, l.shaft); local along = unit(add(s, n, -dot(s, n)), { 1, 0, 0 }); l.to = qmul(qbetween(s, along), l.q)
end
function Fall.waterAt(p)
    Fall.buf = Fall.buf or buffer.create(16); buffer.fill(Fall.buf, 0, 0)
    return call("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", p[1], p[2], p[3], Fall.buf) and buffer.readf32(Fall.buf, 0) or nil
end
function Fall.looseTick(ped, t, dt)
    local l = Fall.loose; if not l then return end
    if not call("ENTITY::DOES_ENTITY_EXIST", "h->b", l.h) then Fall.loose = nil; return end
    if l.rest then
        local age = t - l.rest
        if age < 0.5 then local u = math.clamp(age / 0.3, 0, 1); l.q = qblend(l.from, l.to, u * u * (3 - 2 * u)); Fall.place(l) end
        if age > 7 then Fall.drop() elseif age > 6 then call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", l.h, math.floor(255 * (7 - age)), false) end
        return
    end
    if t - l.t0 > 12 then Fall.drop(); return end
    dt = math.min(dt, 0.05)
    l.v = mul(add(l.v, { 0, 0, -9.8 * dt }), math.exp(-0.15 * dt))
    local to = add(l.c, l.v, dt)
    if t >= l.wet then l.wet = t + 0.15; l.sea = Fall.waterAt(to) end
    if l.sea and to[3] < l.sea and l.c[3] > l.sea - 2 then Fall.lie(l, { 0, 0, 1 }, { to[1], to[2], l.sea + 0.02 }, "on the water"); return end
    local hit, n = ray(l.c, add(to, unit(l.v), 0.12), ped)
    if hit then
        local into = -dot(l.v, n); if into > 0 then l.v = mul(add(l.v, n, into * 1.35), 0.6); l.spin *= -0.55 end
        l.c = add(hit, n, 0.13)
        if into > 3 then sound("bump", 1, math.clamp(into / 25, 0.15, 0.5), 0, 0.3) end
        if n[3] > 0.65 and len(l.v) < 2.2 then Fall.lie(l, n, add(hit, n, 0.09), "on the ground"); return end
    else l.c = to end
    local a = l.spin * dt / 2; local s = math.sin(a)
    l.q = qmul({ l.axis[1] * s, l.axis[2] * s, l.axis[3] * s, math.cos(a) }, l.q); Fall.place(l)
end
-- people: knocked over by the game's own body physics, no health taken by the script
function Fall.knock(p, v)
    local k = buffer.create(0x80); buffer.writeu32(k, 0, 0x4349E22B); buffer.writei32(k, 4, 1500); buffer.writei32(k, 8, 4500)
    call("PED::SET_PED_CAN_RAGDOLL", "h,b->", p, true)
    return call("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", p, k) == true
end
function Fall.hitsTick(t)
    for p, e in pairs(Fall.hits) do
        if t > e.till or not call("ENTITY::DOES_ENTITY_EXIST", "h->b", p) then Fall.hits[p] = nil
        elseif e.v then
            if call("PED::IS_PED_RAGDOLL", "h->b", p) == true then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p, e.v[1], e.v[2], e.v[3]); e.v = nil
            elseif t >= e.at and e.tries < 7 then e.at = t + 0.12; e.tries += 1; Fall.knock(p, e.v) end
        end
    end
end
function Fall.people(ped, step) -- true when he was thrown off by it
    local speed = len(B.v); if speed < 5 or Fall.mode == "off" or Seat.from ~= nil then return false end
    Fall.low = not Fall.low
    local from = add(B.p, { 0, 0, Fall.low and -0.9 or -0.25 }); local dir = unit(B.v)
    local to = add(from, dir, len(step) * 2.2 + 0.9)
    local id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", from[1], from[2], from[3], to[1], to[2], to[3], 4 + 8, ped, 4); if not id then return false end
    buffer.fill(bHit, 0, 0); buffer.fill(bEnt, 0, 0)
    call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,i32->i32", id, bHit, bPos, bNor, bEnt, 0)
    if buffer.readu8(bHit, 0) == 0 then return false end
    local p = buffer.readstring(bEnt, 0, 16)
    if p == NOBODY or p == ped or Wand.tows(p) or Fall.hits[p] or call("ENTITY::IS_ENTITY_A_PED", "h->b", p) ~= true or call("PED::IS_PED_A_PLAYER", "h->b", p) ~= false
        or call("PED::IS_PED_IN_ANY_VEHICLE", "h,i32,i32,i32->b", p, 0, 0, 1) == true then return false end
    if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", p) ~= false then return false end -- somebody of a mission, a companion: left alone
    local v = mul(B.v, math.min(0.55, 10 / speed)); v[3] = math.max(v[3], 0) + 2.2
    Fall.hits[p] = { v = v, at = now() + 0.12, tries = 1, till = now() + 1.5 }
    local ok = Fall.knock(p, v)
    log(string.format("flew into somebody at %.0f m/s: %s", speed, ok and "knocked over" or "asking again"))
    local m = Fall.LIMITS[Fall.mode]
    if speed >= m.person and now() - (B.onSince or 0) > 2 then Fall.off(ped, mul(dir, -1), math.min(speed, m.hard - 1), nil); return true end
    collisionReaction(ped, mul(dir, -1), math.min(speed, 7.5)); B.v = mul(B.v, 0.7)
    return false
end
-- He is thrown off. n: away from what he hit; base: the speed of the vehicle, if it was one; hit: where; sea: height of the water he dived into
function Fall.off(ped, n, incoming, base, sea)
    local V, m = B.v, Fall.LIMITS[Fall.mode] or Fall.LIMITS.full
    local speed, floor = len(V), n[3] > 0.65; local hard = incoming >= math.min(m.hard, 28)
    local slide = add(V, n, -dot(V, n)); local v, how
    if sea then v = mul(V, 0.4); how = "into the water"
    elseif base and dot(base, n) > 2 then v = add(add(add(mul(base, 0.6), n, 2.5), { 0, 0, 3 }), V, 0.25); how = "hit by a vehicle"
    elseif floor then v = add(mul(slide, 0.75), n, math.min(incoming * 0.18, 4)); how = "into the ground"
    else
        local dir = unit(flat(V)); local top = add(B.p, { 0, 0, 1.2 })
        if speed > 6 and not ray(top, add(top, dir, 3), ped) then -- something low, a pole or a person: he goes on over it
            v = mul(V, 0.6); v[3] = math.max(v[3], 0) + 3; how = "over the top"; B.p = add(B.p, { 0, 0, 0.45 })
        else v = add(add(mul(slide, 0.7), n, math.min(1.5 + incoming * 0.16, 5.5)), { 0, 0, 1.2 }); how = "against it" end
    end
    if len(v) > 26 then v = mul(unit(v), 26) end
    B.recoveryUntil = nil; B.boosting = false; B.wasBoost = false
    sound("bump", 1, 1, 0, 0)
    Fall.let(sea and mul(V, 0.35) or how == "over the top" and add(mul(V, -0.12), { 0, 0, 2 }) or add(add(mul(slide, 0.5), n, math.min(2 + incoming * 0.2, 7)), { 0, 0, 2.5 }), hard)
    B.v = v
    dismount(ped, string.format("crash, %.0f of %.0f m/s, %s%s", incoming, speed, how, hard and ", hard" or ""), nil, true)
    B.safe = nil; B.offUntil = nil
    local t = now()
    Fall.guard(ped, true); Fall.goal = nil; Fall.h0 = nil; Fall.t0 = t; Fall.ped = ped; Fall.still = nil; Fall.nextAt = nil; Fall.limpAt = nil; Fall.tilt = nil; Fall.stopAt = t + 1.2; Fall.tries = 0; Fall.askAt = t; Fall.limp = nil; Fall.v = v; Fall.hard = hard
    Fall.spin = mul({ math.cos(B.yaw), math.sin(B.yaw), 0 }, -math.clamp(speed * 0.22, 2, 7))
    Fall.hurtAt = not (sea and speed < 30) and t + 0.05 or nil; Fall.share = hard and math.clamp(0.55 + (incoming - m.hard) * 0.015, 0.55, 0.8) or 0.25
    Fall.ask(ped)
end
function Fall.ask(ped) -- limp, from the impact on
    Fall.tries += 1; Fall.askAt = now() + 0.1
    call("PED::SET_PED_CAN_RAGDOLL", "h,b,i32->", ped, true, 2)
    local k = buffer.create(0x80) -- 16 cells: kind "relax", shortest and longest time in ms
    buffer.writeu32(k, 0, 0x4349E22B); buffer.writei32(k, 4, Fall.hard and 2000 or 1300); buffer.writei32(k, 8, Fall.hard and 5500 or 4000)
    Fall.took = call("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", ped, k) == true
    local v = Fall.v; if v then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, v[1], v[2], v[3]) end
end
-- What the crash costs, of his full health; a fifth of it is always left. The landing itself costs nothing more: until v0.17.0 it came on top, unprotected, and killed
function Fall.hurt(ped, t)
    if not Fall.hurtAt or t < Fall.hurtAt then return end
    local h = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped) or 0
    if Fall.goal then
        log(string.format("the crash cost %d of %d health, %d left%s", Fall.h0 - h, Fall.h0, h, Fall.guarded and ", protected until he is up again" or "")); Fall.hurtAt = nil; Fall.goal = nil; Fall.h0 = nil; return
    end
    local most = call("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", ped, false) or 0;
    local goal = math.floor(math.max(most * 0.2, h - most * Fall.share))
    if most <= 0 or goal >= h then Fall.hurtAt = nil; return end
    Fall.h0 = h; Fall.goal = goal; Fall.hurtAt = t + 0.1; call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", ped, goal, ped, false, false)
end
function Fall.finish(ped, why)
    if not Fall.t0 then return end
    log(string.format("%s after %.1f s", why, now() - Fall.t0))
    if Fall.stopAt then stopAnim(ped, 0.1) end
    Fall.t0 = nil; Fall.still = nil; Fall.stopAt = nil; Fall.limpAt = nil; Fall.hurtAt = nil; Fall.h0 = nil; Fall.goal = nil; Fall.v = nil; Fall.limp = nil; Fall.guard(ped, false); invincible(ped, false)
end
function Fall.tick(ped, t)
    if not Fall.t0 then return end
    if B.on or Fall.ped ~= ped then
        Fall.guard(ped, false)
        Fall.t0 = nil; Fall.goal = nil; Fall.hurtAt = nil; Fall.h0 = nil; Fall.v = nil; Fall.stopAt = nil; Fall.limpAt = nil; return
    end
    local age = t - Fall.t0
    if call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) == true then Fall.finish(ped, "dead"); return end
    Fall.hurt(ped, t)
    if not Fall.limp then
        if call("PED::IS_PED_RAGDOLL", "h->b", ped) == true then -- the body physics have him: once more the speed, and the turn
            Fall.limp = t; Fall.limpAt = nil; stopAnim(ped, 0.1); Fall.stopAt = nil
            local v, w = Fall.v, Fall.spin
            if v and age < 0.6 then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", ped, v[1], v[2], v[3] - 9.8 * age); call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", ped, w[1], w[2], w[3]) end
            Fall.v = nil; log(string.format("tumbling, limp %.2f s after the crash, try %d", age, Fall.tries))
        elseif Fall.limpAt then -- the falling clip plays instead; ask again at its end
            if t >= Fall.limpAt then Fall.limpAt = nil; Fall.v = nil; Fall.ask(ped); Fall.stopAt = t + 0.25; Fall.tries = 99 end
        elseif Fall.tries < 6 then if t >= Fall.askAt then Fall.ask(ped) end
        elseif Fall.tries < 99 then
            Fall.tries = 98; log("the game does not let him go limp, he falls with the clip")
            if have("fall_fly") then play(ped, "fall_fly", 0.15, false); Fall.stopAt = nil; Fall.limpAt = t + 1.1 else stopAnim(ped, 0.1); Fall.stopAt = nil; Fall.tries = 99 end
        end
    end
    if Fall.stopAt and t >= Fall.stopAt then Fall.stopAt = nil; stopAnim(ped, 0.1) end
    if age < 0.8 or t < (Fall.nextAt or 0) then return end
    Fall.nextAt = t + 0.2
    if call("PED::IS_PED_SWIMMING", "h->b", ped) == true then Fall.finish(ped, "swimming"); return end
    local vx, vy, vz = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", ped, -1)
    local still = vx and len({ vx, vy or 0, vz or 0 }) < 1.5
    if not still then Fall.still = nil elseif not Fall.still then Fall.still = t end
    local limp = call("PED::IS_PED_RAGDOLL", "h->b", ped) == true or call("TASK::IS_PED_GETTING_UP", "h->b", ped) == true
    if Fall.still and t - Fall.still > 0.8 and not limp then Fall.finish(ped, "on his feet again") elseif Fall.still and t - Fall.still > 15 then Fall.finish(ped, "still lying there") elseif not Fall.still and age > 60 then Fall.finish(ped, "still falling, no longer watched") end
end
-- Poles, trees and corners pass beside the one ray in the middle: a second one looks ahead at his left, his right and his head by turns, and stays where it sees something
function Fall.feeler(ped, step) -- hit, normal, vehicle's speed
    local speed, l = len(B.v), len(step); if speed < 8 or Fall.mode == "off" then return nil end
    local dir = unit(B.v); local side = unit(cross(dir, { 0, 0, 1 }), { 1, 0, 0 })
    local o = Fall.feel == 1 and add(mul(side, 0.38), { 0, 0, -0.3 }) or Fall.feel == 2 and add(mul(side, -0.38), { 0, 0, -0.3 }) or { 0, 0, 0.55 }
    local a = add(B.p, o); local hit, n, d, what = ray(a, add(a, dir, l * 4 + 0.7), ped); if hit and Wand.tows(what) then hit = nil end
    if not hit then Fall.feel = Fall.feel % 3 + 1; return nil end
    if n[3] > 0.65 or dot(n, dir) > -0.05 then Fall.feel = Fall.feel % 3 + 1; return nil end
    if d > l + 0.7 then return nil end -- not there yet: this one is asked again next time
    Fall.feel = Fall.feel % 3 + 1
    return hit, n, carSpeed(what)
end

-- ---- flight ----
-- One step of flying with the controller: turns the broom, moves the nose and the camera.
-- Returns the speed to go to, how fast to get there, the lift and the stick's up / down.
function Wand.stop(why)
    if Wand.on then log(string.format("both hands on the broom again (%s), %.0f m/s", why, len(B.v))) end
    Wand.on = nil; Wand.course = nil; Wand.left = nil; UI.single = nil
end
function Wand.tick(dt) -- before the flight step
    local on = now() - Wand.askAt < 1 and Wand.free()
    if on and not Wand.on then
        Wand.on = true; Wand.left = nil; Wand.speed = len(B.v)
        if not Wand.course then Wand.course = B.yaw; Wand.nose = B.plane and B.nose or math.asin(math.clamp(B.v[3] / math.max(len(B.v), 3), -0.8, 0.8)) end
        Wand.yaw = Aim.yaw or B.yaw; Wand.pitch = Aim.pitch or 0
        log(string.format("one hand off the broom for the wand, %.0f m/s", len(B.v)))
    elseif Wand.on and not on then Wand.on = nil; Wand.left = now(); Wand.did = 0; log(string.format("back to flying, %.0f m/s", len(B.v))) end
    if Wand.left and now() - Wand.left > 0.45 then Wand.left = nil; Wand.course = nil end
    Wand.k = math.clamp(Wand.k + (Wand.on and dt / 0.25 or -dt / 0.45), 0, 1); UI.single = Wand.on
    if Wand.course then Wand.nose *= math.exp(-(Wand.nose < 0 and 1 or 0.5) * dt) end -- he looks elsewhere: a dive levels out by itself
end
function Wand.swing(yaw, pitch) -- after aiming the view swings back to the nose in 0.4 s: how much of what is left goes in this frame
    if not Wand.left then return 0, 0 end
    local q = math.clamp((now() - Wand.left) / 0.4, 0, 1); q = q * q * (3 - 2 * q); local k = Wand.did >= 1 and 0 or (q - Wand.did) / (1 - Wand.did); Wand.did = q
    return yaw * k, pitch * k
end
local function planeStep(dt, stage, top)
    local x, pull = soft(UI.pull("right") - UI.pull("left")), soft(UI.pull("up") - UI.pull("down"))
    if flipNose then pull = -pull end
    local gas, brake = UI.pull("fwd"), UI.pull("back")
    if B.walkStick then -- still held from walking (or aiming) when he got on: counts only after he lets go once
        if math.abs(pull) < 0.1 and brake < 0.1 then B.walkStick = nil else pull = 0; brake = 0 end
    end
    local s = len(B.v)
    local still = 1 - math.clamp((s - 3) / (PLANE.hover - 3), 0, 1) -- 1 = hovering, 0 = flying like a plane
    -- roll, and the turn that comes from it; standing still the stick turns him on the spot
    if B.drift and gas > 0.02 or Wand.on then gas = 0 end
    local wantBank = x * PLANE.bank * (1 - 0.65 * still)
    B.bank = lerp(B.bank or 0, wantBank, 1 - math.exp(-PLANE.bankIn * dt))
    local banked = B.bank / PLANE.bank
    local wantNose = pull * math.rad(PLANE.pitch) * (1 - still)
    B.noseRate = lerp(B.noseRate or 0, wantNose, 1 - math.exp(-6 * dt))
    local rate = -math.rad(stage.turn) * PLANE.turn * (banked * (1 - still) + x * 0.8 * still)
    rate -= banked * math.max(0, B.noseRate) * PLANE.pull
    rate -= (UI.pull("rud_r") - UI.pull("rud_l")) * math.rad(PLANE.rudder) * (1 + still)
    B.yawRate = lerp(B.yawRate or 0, rate, 1 - math.exp(-8 * dt)); B.keyRate = 0
    B.yaw = wrap(B.yaw + B.yawRate * dt)
    -- nose: stays where it is left, comes level again in a hover
    local lim = math.rad(PLANE.pitchMax)
    B.nose = math.clamp(((B.nose or 0) + B.noseRate * dt) * math.exp(-2.5 * still * dt), -lim, lim)
    -- throttle, brake, and gravity's share on the way up and down
    local go, by
    if B.boosting then go, by = top, CFG.accel * CFG.boostAccel
    elseif gas > 0.02 then go, by = gas * top, CFG.accel
        if s > go then by = PLANE.coast * 2.45 end
    elseif Wand.on then go, by = Wand.speed, CFG.accel -- the trigger casts: he keeps the speed he came with
    else go, by = 0, PLANE.coast * (s > CFG.cruise and 1.23 or 1) + 2.5 * still end
    go *= 1 - PLANE.slope * math.sin(B.nose)
    if brake > 0.02 and not B.boosting then
        if s >= 0.4 and s > 3 then B.backing = false end
        if s < 0.4 and not B.braked then B.backing = true end -- backwards only with a fresh pull once he has stopped
        go = B.backing and -brake * CFG.cruise * STEER.reverse or 0; by = B.backing and CFG.accel or PLANE.brake * brake
        B.braked = true; if Wand.on then Wand.speed = math.min(Wand.speed, s) end
    else B.braked = false; B.backing = false end
    -- camera: behind the broom; the right stick looks around and lets go again
    local look = B.look or { 0, 0, 0 }; B.look = look
    local lx, ly = UI.axis("RX"), UI.axis("RY")
    lx = math.abs(lx) > 0.12 and lx or 0; ly = math.abs(ly) > 0.12 and ly or 0 -- a worn stick must not creep
    if Wand.on then -- the stick aims, finer than it looks around; the view stays on the target while the broom turns
        Wand.yaw = wrap(Wand.yaw - lx * (0.35 + 0.65 * math.abs(lx)) * 2.1 * dt); Wand.pitch = math.clamp(Wand.pitch + ly * (0.35 + 0.65 * math.abs(ly)) * 1.4 * dt, -1.2, 1.2)
    elseif Wand.left then local a, b = Wand.swing(look[1], look[2]); look[1] -= a; look[2] -= b
    elseif lx ~= 0 or ly ~= 0 then
        look[1] = wrap(look[1] - lx * 2.6 * dt); look[2] = math.clamp(look[2] + ly * 1.6 * dt, -0.9, 0.9); look[3] = now()
    elseif now() - look[3] > 0.9 and s > 2 then
        local k = math.exp(-3 * math.min(1, now() - look[3] - 0.9) * dt); look[1] *= k; look[2] *= k -- lets go softly
    end
    -- a damped spring, so the view starts and stops turning gently, the same to both sides
    local w, h = PLANE.camera, dt / 3
    for _ = 1, 3 do
        B.camTurn += (w * w * angleDiff(B.camYaw, B.yaw) - 2 * w * (B.camTurn - B.yawRate * PLANE.lead)) * h
        B.camYaw = wrap(B.camYaw + B.camTurn * h)
        B.camTilt += (w * w * (B.nose * 0.85 - B.camNose) - 2 * w * (B.camTilt - B.noseRate * 0.85 * PLANE.lead)) * h
        B.camNose += B.camTilt * h
    end
    if Wand.on then look[1] = angleDiff(B.camYaw, Wand.yaw); look[2] = Wand.pitch - B.camNose; look[3] = now() end
    Aim.low = 0; Aim.yaw = wrap(B.camYaw + look[1]); Aim.pitch = math.clamp(B.camNose + look[2], -1.2, 1.2)
    Aim.off = wrap(Aim.yaw - Aim.cam); Aim.tilt = Aim.pitch - Aim.rx -- the mouse takes over from here
    return go, by, pull * CFG.climb * still, pull, still
end

function Stop.note(what, s, speed, extra)
    Stop.lines += 1; if Stop.lines > 80 then return end
    log(string.format("%s: %.0f to %.0f m/s in %.1f s, nose turned %.0f degrees, %s%s", what, s.v, speed, now() - s.at, math.deg(s.turn), B.plane and "controller" or "keyboard", extra or ""))
end
function Stop.tick(dt, hold, x) -- after the step: lean, sound, vapour, log
    local speed = len(B.v); local d = Stop.yaw and angleDiff(Stop.yaw, B.yaw) or 0; Stop.yaw = B.yaw
    local s = Stop.now
    if hold and not s and speed > 3 then s = { at = now(), v = speed, turn = 0 }; Stop.now = s; if speed > 6 then sound("climb", 3, math.clamp(speed / 30, 0.45, 0.95), 0, 0.5) end end
    if s then s.turn += d; if not hold or speed < 0.6 then if now() - s.at > 0.12 and not s.drift then Stop.note("brake", s, speed) end; if not hold then Stop.now = nil else s.drift = true end end end
    local w = Stop.slide
    if B.drift and not w then w = { at = now(), v = speed, turn = 0 }; Stop.slide = w; if s then s.drift = true end; sound("roll", 3, 0.75, x * 0.6, 0.6) end
    if w then w.turn += d; if not B.drift then Stop.slide = nil; if now() - w.at > 0.12 then Stop.note("drift", w, speed, B.slingUntil and now() < B.slingUntil and ", shot out of it" or ", no kick") end end end
    Stop.k = lerp(Stop.k, hold and not B.drift and math.clamp(speed / 9, 0, 1) or 0, 1 - math.exp(-(hold and 14 or 5) * dt))
    Stop.drift = lerp(Stop.drift, B.drift and 1 or 0, 1 - math.exp(-9 * dt))
    if (Stop.k > 0.35 or Stop.drift > 0.4) and speed > 7 and now() >= Stop.at and vise.exports.has("wand.water") then Stop.at = now() + 0.035 -- vapour torn off in front of him: the wand script draws it, as the wake
        local fx, fy = B.v[1] / speed, B.v[2] / speed; local side = (math.random() - 0.5) * 1.6; local b = math.clamp(speed / 30, 0.35, 1)
        pcall(vise.exports.call, "wand.water", "mist", B.p[1] + fx * 0.9 - fy * side, B.p[2] + fy * 0.9 + fx * side, B.p[3] - 0.5, fx * speed * 0.55, fy * speed * 0.55, 0.6, 0.4, 1.5 + b, 0.45, 0.5, 0.2 * b)
    end
end
local function fly(ped, dt)
    if not aimTick() then return end
    local f, r = camera(); if not f then return end
    Wand.tick(dt)
    local x, y = stick(B.boosting)
    local held = UI.pull("back"); if B.walkStick and UI.onPad() then held = 0 end
    local hold = flightCam.enabled and held > 0.25 and now() >= (B.recoveryUntil or 0) -- the brake wins over W and boost
    if not hold then Stop.held = nil elseif Stop.held == nil then Stop.held = len(B.v) > 3 end -- begun at speed: it ends in a hover; backwards only with a fresh pull
    local stops = hold and Stop.held == true
    if stops and y > -held then y = -held end
    local up = UI.down("up") and 1 or 0
    local down = UI.down("down") and 1 or 0
    local plane = flightCam.enabled and UI.onPad() -- flying with the controller
    if plane and not B.plane then -- takes over from wherever the broom is heading
        B.camYaw = Aim.yaw; B.camNose = Aim.pitch; B.bank = B.roll; B.look = nil; B.noseRate = 0; B.camTurn = B.yawRate or 0; B.camTilt = 0
        B.nose = len(B.v) > 3 and math.asin(math.clamp(B.v[3] / len(B.v), -0.8, 0.8)) or 0
    end
    B.plane = plane
    local wantBoost = not stops and UI.down("boost") and (plane or y > 0.2) and now()>=(B.recoveryUntil or 0)

    -- boost meter
    if endlessBoost then B.meter = 1; B.boostLocked = false end
    if not wantBoost and B.meter >= 0.25 then B.boostLocked = false end
    if wantBoost and not B.boostLocked and B.meter > 0 then B.boosting = true; B.meter = endlessBoost and 1 or math.max(0, B.meter - CFG.boostDrain * dt)
    else B.boosting = false; B.meter = math.min(1, B.meter + CFG.boostFill * dt) end
    if B.meter <= 0 then B.boosting = false; B.boostLocked = true end
    local top = B.boosting and CFG.boost or CFG.cruise

    local classic = not flightCam.enabled   -- K (game camera): old camera-relative flying
    -- W + A is full speed and full turn, not 70 % of each
    local mag, big = math.min(1, math.sqrt(x * x + y * y)), math.max(math.abs(x), math.abs(y), 0.001)
    local steer, throttle = x / big * mag, math.abs(y) > 0.15 and (y > 0 and mag or -mag) or 0
    local stage = B.boosting and STEER.boost or len(flat(B.v)) < 4 and STEER.hover or STEER.fly
    local D, fast = STEER.drift, len(flat(B.v))
    local wants = stops and math.abs(UI.pull("right") - UI.pull("left")) > (plane and 0.4 or 0.3)
    if wants and fast > (B.drift and D.till or D.from) then
        if not B.drift then B.drift = now() end
        stage = D
    elseif B.drift then
        if now() - B.drift > 0.25 and (UI.pull("fwd") > 0.3 or UI.down("boost")) then B.slingUntil = now() + D.out; sound("boost", 4, 0.8, 0, 0.5) end
        if not wants or fast <= D.till then B.drift = nil end
    end
    local sling = not B.drift and now() < (B.slingUntil or 0)
    if classic then
        Aim.off = 0
        local want = add(mul(f, y * top), r, x * top * 0.6)
        want[3] += (up - down) * CFG.climb
        if now()<(B.recoveryUntil or 0) then want=mul(want,.3) end
        if len(want) > top then want = mul(unit(want), top) end
        local diff = add(want, B.v, -1); local dl = len(diff)
        local rate = (x == 0 and y == 0 and up == 0 and down == 0) and CFG.brake or (B.boosting and CFG.accel * CFG.boostAccel or CFG.accel)
        if dl > 0 then B.v = add(B.v, diff, math.min(1, rate * dt / dl)) end
    else
        -- 1. keys swing the aim round, the nose chases the aim
        local pSpeed, pRate, pLift, pStick, still
        if plane then pSpeed, pRate, pLift, pStick, still = planeStep(dt, stage, top) else
        local maxTurn = math.rad(stage.turn)
        local react = math.abs(steer) < 0.05 and stage.react * STEER.release or stage.react
        B.keyRate = lerp(B.keyRate or 0, -(B.drift and math.sign(steer) or steer) * maxTurn, 1 - math.exp(-react * dt))
        if math.abs(B.keyRate) < 0.002 then B.keyRate = 0 end
        if Wand.course then -- the mouse has the wand: A and D turn the course, the view stays where he aims
            Wand.course = wrap(Wand.course + B.keyRate * dt)
            local a, b = Wand.swing(angleDiff(Aim.yaw, Wand.course), Wand.nose - Aim.pitch)
            if a ~= 0 or b ~= 0 then Aim.off = wrap(Aim.off + a); Aim.yaw = wrap(Aim.yaw + a); Aim.low += b; Aim.pitch += b end
        else Aim.off = wrap(Aim.off + B.keyRate * dt); Aim.yaw = wrap(Aim.yaw + B.keyRate * dt) end
        local cap = maxTurn * STEER.mouseMax
        local wantRate = math.clamp(angleDiff(B.yaw, Wand.course or Aim.yaw) * STEER.mouse + B.keyRate, -cap, cap)
        B.yawRate = lerp(B.yawRate or 0, wantRate, 1 - math.exp(-stage.react * 2 * dt))
        B.yaw = wrap(B.yaw + B.yawRate * dt)
        end
        -- 2. speed along the nose; turning never costs speed
        local np = plane and B.nose or Wand.course and Wand.nose or Aim.pitch
        local cp = math.cos(np)
        local nose = { -math.sin(B.yaw) * cp, math.cos(B.yaw) * cp, math.sin(np) }
        local speed = pSpeed or throttle >= 0 and throttle * top or throttle * CFG.cruise * STEER.reverse
        if now() < (B.recoveryUntil or 0) then speed *= .3 end
        local idle = y == 0 and up == 0 and down == 0
        local rate = pRate or idle and CFG.brake * (len(B.v) > CFG.cruise and 1.25 or 1) or (B.boosting and CFG.accel * CFG.boostAccel or CFG.accel)
        if B.drift then speed = 0; rate = D.brake + 0.08 * fast elseif stops and not plane then speed = 0; rate = STEER.halt * math.min(1, held * 1.2) elseif sling and speed > 0 then rate *= D.kick end
        local lift = B.lift or 0
        if plane then -- the rest of the flight code sees the stick as climb and dive only while he hovers
            up = still > 0.5 and math.max(pStick, 0) or 0; down = still > 0.5 and math.max(-pStick, 0) or 0
        end
        lift += math.clamp((pLift or (up - down) * CFG.climb) - lift, -CFG.accel * 1.6 * dt, CFG.accel * 1.6 * dt); B.lift = lift
        local v = add(B.v, { 0, 0, -(B.lifted or 0) }); local s = len(v)
        local along = dot(v, nose)
        local ns = along < 0 and -s or s
        ns += math.clamp(speed - ns, -rate * dt, rate * dt)
        local wantDir = mul(nose, ns < 0 and -1 or 1)
        local grip = sling and 9 or stage.grip
        if B.drift and ns >= 0 then -- he slides on; the way he goes follows the nose only slowly, and never turns him backwards
            wantDir = nose; ns = math.max(s - rate * dt, 0)
        end
        local dir = s > 0.3 and unit(add(mul(unit(v), math.exp(-grip * dt)), wantDir, 1 - math.exp(-grip * dt)), wantDir) or wantDir
        local side = add(dir, wantDir, -dot(dir, wantDir)); local slip = len(side) * math.abs(ns)
        local most = B.drift and D.slide or sling and 12 or STEER.slide
        if slip > most and dot(dir, wantDir) > 0 then dir = unit(add(wantDir, side, most / slip), wantDir) end
        B.v = mul(dir, math.abs(ns)); B.v[3] += lift; B.lifted = lift
    end

    -- gentle bob while hovering
    local hover = len(B.v) < 1
    B.bob = hover and math.sin(now() * 2.2) * 0.08 or 0

    -- collision: move, stop at walls, slide along them
    local step = mul(B.v, dt)
    local sweep = Guest.sweepStep(dt); if sweep then step = add(step, sweep) end -- not part of his speed: touching something sideways is no crash
    local nextP = add(B.p, step)
    local hit, n, d, what = ray(B.p, add(nextP, unit(step), 0.6), ped); if hit and Wand.tows(what) then hit = nil end
    if hit and len(step) > 1e-4 then
        Guest.sweepEnd("something was in the way")
        local base=carSpeed(what)
        local incoming=math.max(0,-dot(base and add(B.v,base,-1) or B.v,n))
        if base and now()-(B.carLog or 0)>1 then B.carLog=now();log(string.format("flew into a vehicle, %.0f m/s",incoming)) end
        -- Thrown off: straight into something solid. Glancing hits count only for their inward part.
        if Fall.check(n,incoming,base) then B.p=add(hit,n,.8);Fall.off(ped,n,incoming,base);return end
        collisionReaction(ped,n,incoming)
        nextP = add(hit, n, 0.6)
        B.v = add(B.v, n, incoming); B.lift = 0; B.lifted = 0
    end
    if not hit then
        local at, fn, fbase = Fall.feeler(ped, step)
        if at then
            Guest.sweepEnd("something was in the way")
            local incoming = math.max(0, -dot(fbase and add(B.v, fbase, -1) or B.v, fn))
            if Fall.check(fn, incoming, fbase) then Fall.off(ped, fn, incoming, fbase); return end
            collisionReaction(ped, fn, incoming)
            nextP = add(nextP, fn, 0.12); B.v = add(B.v, fn, incoming); B.lift = 0; B.lifted = 0
        end
    end
    if Fall.people(ped, step) then return end
    local dive = Fall.LIMITS[Fall.mode]
    if dive and B.v[3] < -5 and len(B.v) >= dive.water and now() - (B.onSince or 0) > 2 then
        local sea = Fall.waterAt(nextP)
        if sea and nextP[3] < sea - 0.1 and B.p[3] > sea - 2 then B.p = { nextP[1], nextP[2], sea }; Fall.off(ped, { 0, 0, 1 }, -B.v[3], nil, sea); return end
    end
    legsRead(ped, dt)
    local struck, sn, sbase, sincoming = carsHit(ped, nextP, dt)
    if struck then
        Guest.sweepEnd("a vehicle was in the way"); nextP = struck
        log(string.format("hit by a vehicle, %.0f m/s", sincoming))
        if Fall.mode ~= "off" and sincoming >= CFG.carThrow and now() >= Wand.spare and now() - (B.onSince or 0) > 2 then
            B.p = nextP; Fall.off(ped, sn, sincoming, sbase); return
        end
        collisionReaction(ped, sn, sincoming)
        B.v = add(B.v, sn, sincoming + 1.5); B.lift = 0; B.lifted = 0
    end
    -- ground below: keep the feet above it, land when slow and going down
    if Seat.from == nil then nextP = legsPush(ped, nextP) end -- not while he is still climbing on
    if not nextP then return end -- that was a crash
    local low = Legs.low
    local g = ray(add(nextP, { 0, 0, 0.2 }), add(nextP, { 0, 0, -low - 0.4 }), ped)
    if g then
        local floor = g[3] + low
        if nextP[3] < floor and Fall.check({ 0, 0, 1 }, -B.v[3]) then nextP[3] = floor; B.p = nextP; Fall.off(ped, { 0, 0, 1 }, -B.v[3]); return end
        if nextP[3] < floor then nextP[3] = floor; if plane then B.nose = math.max(B.nose, 0) end; if B.v[3] < 0 then B.v[3] = 0; B.lift = 0; B.lifted = 0 end end
        -- never while he is getting on; and the stick held forward to get going must not land him before he has flown
        local settle = now() - (B.onSince or 0) > 1.5 and (down > (plane and 0.3 or 0) and (B.flown or not plane) or plane and B.braked and not B.backing)
        if settle and len(flat(B.v)) < CFG.landSpeed and nextP[3] - g[3] < low + 0.2 then B.p = nextP; dismount(ped, "landed", true); return end
    end
    B.p = nextP; if Guest.sw and Guest.sw.t >= Guest.SWEEP.time then Guest.sweepEnd("whole") end
    if not B.flown and (len(B.v) > 6 or B.p[3] - (B.startZ or B.p[3]) > 3) then B.flown = true end
    seatTick(ped)

    -- body: face the way you fly, lean into turns and climbs
    local fl = flat(B.v); local hs = len(fl)
    local turn, lean
    if classic then
        local targetYaw = hs > 1.5 and math.atan2(-fl[1], fl[2]) or math.atan2(-f[1], f[2])
        turn = angleDiff(B.yaw, targetYaw)
        B.yaw += turn * (1 - math.exp(-dt * 4))
        B.roll = lerp(B.roll, math.clamp(-math.deg(turn) * 1.2, -CFG.bankMax, CFG.bankMax) * math.min(1, hs / 8), dt * 4)
        lean = math.clamp(-math.deg(turn) / 25, -1, 1)
    elseif plane then
        B.roll = B.bank * (1 + 0.25 * Stop.drift); lean = math.clamp(B.bank / PLANE.bank * 1.1, -1, 1)
    else
        lean = math.clamp(-B.yawRate / math.rad(stage.turn), -1, 1)
        local bank = lean * STEER.bank * math.clamp(hs / 10, 0.25, 1) * (B.drift and STEER.drift.bank or 1)
        B.roll = lerp(B.roll, bank, 1 - math.exp(-dt * (math.abs(bank) > math.abs(B.roll) and 6 or 4)))
    end
    local steepest = plane and PLANE.show or CFG.pitchMax
    Stop.tick(dt, stops, x); local rear = STEER.rear * Stop.k + 11 * Stop.drift
    B.pitch = lerp(B.pitch, math.clamp(math.deg(math.atan2(B.v[3], math.max(hs, 4))), -steepest, steepest) + rear, math.min(1, dt * (rear > 1 and 11 or plane and 8 or 4)))
    place()
    local fwdAmt = dot(flat(B.v), { -math.sin(B.yaw), math.cos(B.yaw), 0 })
    B.anim = B.anim or {}
    local st = B.anim
    if st.hover == nil then st.hover = true end
    if st.hover then st.hover = hs < 3 and math.abs(B.v[3]) < 3.5
    else st.hover = hs < 2 and math.abs(B.v[3]) < 2.5 end
    st.vy = (up - down); st.side = x
    st.turn = lean; st.climb = math.clamp(B.v[3] / math.max(hs, 4), -1, 1)
    st.boost = B.boosting
    st.idle = not Wand.on and x == 0 and y == 0 and up == 0 and down == 0
    st.creep = hs < (st.creep and 8 or 6)
    st.fast = hs > CFG.cruise * (st.fast and 0.6 or 0.75)
    local rollL, rollR = not Wand.on and UI.hit("roll_l"), not Wand.on and UI.hit("roll_r")
    if Guest.posed() and A.id == Guest.id then
        if (B.boosting or st.fast) and (rollL or rollR) and Guest.sweep(rollL and -1 or 1) then sound("roll", 3, 0.8, rollL and -0.6 or 0.6, 0) end
    elseif (B.boosting or st.fast) and (rollL or rollR) and not (A.id and A.id:find("roll") and not animDone(150)) then
        st.roll = B.boosting and (rollL and "rolll" or "rollr") or rollL and "fastroll_l" or "fastroll_r"
        Guest.clips = (Guest.clips or 0) + 1; log(string.format("barrel roll %s", rollL and "left" or "right"))
        if not B.boosting and not have(st.roll) then st.roll = rollL and "rolll" or "rollr" end
        sound("roll", 3, 0.8, rollL and -0.6 or 0.6, 0.8)
    end
    animTick(ped, st)
    -- wind and whooshes
    soundTick(dt, len(B.v), lean, B.boosting)
    if B.boosting and not B.wasBoost then sound("boost", 4, 0.8, 0, 0.8) end
    B.wasBoost = B.boosting
    local hard = math.abs(lean) > 0.75 and hs > 9
    if hard and not B.wasHard then sound("turn", 3, 0.3, lean * 0.7, 2.5) end
    B.wasHard = hard or (B.wasHard and math.abs(lean) > 0.45)
    local steep = math.abs(st.climb) > 0.5 and len(B.v) > 9
    if steep and not B.wasSteep then sound("climb", 3, 0.3, 0, 2.5) end
    B.wasSteep = steep or (B.wasSteep and math.abs(st.climb) > 0.3)
    HUD.meter = B.meter; HUD.boosting = B.boosting
end

-- ---- quiet preloading while he is on foot ----
local Pre = { at = 0, i = 1 }
local function preloadTick(t)
    if t < Pre.at then return end
    Pre.start = Pre.start or t
    if t - Pre.start < 6 then return end -- let the game settle after loading
    Pre.at = t + 0.15 -- one item at a time, so nothing hitches
    if not Pre.list then
        Pre.list = { { model = vise.mm3_64(CARRIER) } }
        for _, d in ipairs(DICTS) do Pre.list[#Pre.list + 1] = { dict = J(d.dict) } end
        for id in pairs(EXTRA) do Pre.list[#Pre.list + 1] = { dict = CLIP[id].dict, id = id } end
    end
    local want = vise.mm3_64(BROOMS[broom.selected]) -- the chosen broom is kept ready, also after F6
    if not call("STREAMING::HAS_MODEL_LOADED", "u64->b", want) then
        Pre.tries = Pre.want == want and (Pre.tries or 0) + 1 or 1; Pre.want = want
        if Pre.tries < 40 then call("STREAMING::REQUEST_MODEL", "u64,i32->", want, 0) end
    end
    local e = Pre.list[Pre.i]
    if not e then
        if not Pre.done then Pre.done = true; log("ready to mount: broom, clips and carrier loaded") end
        Pre.at = t + 2; Pre.i = 1; return -- look again now and then, the game may have dropped something
    end
    local loaded
    if e.model then loaded = call("STREAMING::HAS_MODEL_LOADED", "u64->b", e.model) else loaded = call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", e.dict) end
    if loaded then
        if e.id and not X.ready[e.id] then X.ready[e.id] = true; X.count += 1 end
        Pre.i += 1; e.n = 0; if Pre.done then Pre.at = t + 0.5 end
    else
        if e.model then call("STREAMING::REQUEST_MODEL", "u64,i32->", e.model, 0) else call("STREAMING::REQUEST_ANIM_DICT", "u32->", e.dict) end
        e.n = (e.n or 0) + 1; if e.n > 15 then e.n = 0; Pre.i += 1 end
    end
end

-- ---- standby: carrier and broom exist, hidden, before he presses the key ----
local Stand = { at = 0, sounds = { "mount", "wind", "hiss", "hum", "bump", "boost1", "boost2", "boost3", "boost4", "turn1", "turn2", "turn3", "climb1", "climb2", "climb3", "roll1", "roll2", "roll3", "dismount" }, n = 1 }
local function standbyMove(x, y, z)
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", car.h, x, y, z, false, false, true, -1.0)
end
local function standbyTick(ped, t)
    if not Pre.done or Fall.t0 or B.offUntil then return end
    if t < Stand.at then return end
    Stand.at = t + 0.1
    if not carrierTick(ped) then return end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true); if not x then return end
    if Stand.n <= #Stand.sounds then -- first use of the sound engine and of each file costs a moment: spend it here, silently
        if vise.audio and vise.audio.play_at then
            local ok, id = pcall(vise.audio.play_at, SND.dir .. Stand.sounds[Stand.n] .. ".wav", 0, 1, 0, { near = 1, far = SND.FAR, volume = 0 })
            if ok and id then pcall(vise.audio.stop, id) end
        end
        Stand.n += 1; return
    end
    if broom.phase ~= "failed" and not (broom.h and call("ENTITY::DOES_ENTITY_EXIST", "h->b", broom.h)) then
        if broom.h then broom.h = nil; broom.phase = "idle" end
        broomSpawn({ x, y, z }); return
    end
    if ribbonsWanted() and not Rib.ready and not Rib.failed then ribbonSpawn({ x, y, z }); return end
    Stand.at = t + 2; standbyMove(x, y, z - 9) -- all done: only keep the carrier near him
end

-- ---- menu, settings and keys (lib/hogwarts_ui.luau) ----
local NAMES = {}
do
    local nice = { hl_broom_moontrimmer = "Moon Trimmer", hl_broom_darkwizard = "Dark Wizard", hl_broom_silverarrow = "Silver Arrow", hl_broom_house = "House Broom",
        hl_broom_wildfire = "Wild Fire", hl_broom_windwisp = "Wind Wisp", hl_broom_yewweaver = "Yew Weaver" }
    for i, m in ipairs(BROOMS) do
        NAMES[i] = nice[m] or m
    end
end
local function say(what, seconds) if what then HUD.notice = what; HUD.noticeUntil = now() + seconds; log(what) end end
local function pickBroom(i)
    if i == broom.selected and not broom.fallback then return end
    rememberPlacement()
    local old = B.on and broom.h -- the old one stays in his hands until the new one is there
    if old then broomDropOld(); broom.h = nil end
    broomDelete(); if old then broom.old = old end
    broom.selected = i; broom.fallback = nil
    restorePlacement()
    saveDue = now() + 0.6
    if not B.on and not ribbonsWanted() then ribbonClear() end
    log("selected broom " .. i .. "/" .. #BROOMS .. ": " .. BROOMS[i])
end
local Do = { -- what the keys and the settings page switch; each returns the line to show
    camera = function()
        flightCam.enabled = not flightCam.enabled
        if not flightCam.enabled then flightCamOff() end
        saveDue = now() + 0.6
        return "Flight camera " .. (flightCam.enabled and "on" or "off")
    end,
    distance = function()
        flightCam.preset = flightCam.preset % #CAMERA_PRESETS + 1; flightCam.enabled = true
        saveDue = now() + 0.6
        return "Camera distance: " .. CAMERA_PRESETS[flightCam.preset].name
    end,
    endless = function()
        endlessBoost = not endlessBoost; saveDue = now() + 0.6
        return "Unlimited boost " .. (endlessBoost and "on" or "off")
    end,
}
-- Flying low: a wake on water, a little dust over ground (GTA's own effect).
local Spray = { at = 0, next = 0, assets = {}, buf = buffer.create(16) }
local SPRAY = { -- low: starts under this height (m), fast: over this speed (m/s); size: smallest and largest; tried from top to bottom
    water = { low = 4, fast = 8, tail = 1.0 }, -- tail: how far behind him the wake starts (m)
    dust = { low = 2.6, fast = 12, size = { 0.3, 0.9 }, { "core", "veh_air_downwash_dirt" }, { "ent_core", "ent_amb_wind_dust_lrg" } },
}
local function sprayStop(now_)
    if not Spray.id then return end
    call("GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", Spray.id, false)
    if now_ then call("GRAPHICS::REMOVE_PARTICLE_FX", "i32,b->", Spray.id, false) end
    Spray.id = nil; Spray.kind = nil
end
local function sprayAsset(pack, t) -- true once loaded, false when the game does not have it
    local a = Spray.assets[pack]; if not a then a = { from = t }; Spray.assets[pack] = a end
    if a.ok ~= nil then return a.ok end
    if call("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", J(pack)) then a.ok = true
    elseif t - a.from > 6 then a.ok = false; log("effects " .. pack .. " did not load")
    else call("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", J(pack)) end
    return a.ok
end
local function sprayStart(kind, t, x, y, z, yaw, size)
    local k = SPRAY[kind]
    for _, e in ipairs(k) do
        if not e.bad then
            local ready = sprayAsset(e[1], t)
            if ready == nil then return end -- still loading
            if ready then
                local h = J(e[2]); if h >= 2 ^ 31 then h -= 2 ^ 32 end
                call("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", J(e[1]))
                local id = call("GRAPHICS::_START_PTFX_LOOPED_AT_COORD", "i32,v3,v3,f32,b,b,b,b,i32->i32", h, x, y, z, 0, 0, yaw, size, false, false, false, true, 0)
                if id and id > 0 then
                    Spray.id = id; Spray.kind = kind
                    if not e.told then e.told = true; log("low flight: " .. e[2] .. " started") end
                    return
                end
                e.tries = (e.tries or 0) + 1
                if e.tries >= 3 then e.bad = true; log("low flight: " .. e[2] .. " does not start") end
                return
            end
            e.bad = true
        end
    end
end
-- The wake: two low sheets going outwards, foam between them, some mist and drops. The wand script draws it (wand.water).
local function wakeStep(x, y, z, fx, fy, k) -- one step of it, k = 0..1 how strong; fx, fy = the way he flies
    local n = (Spray.step or 0) + 1; Spray.step = n
    local rx, ry, r = fy, -fx, math.random
    local function put(look, side, out, up, ...)
        local ok, taken = pcall(vise.exports.call, "wand.water", look, x + rx * side, y + ry * side, z, rx * out, ry * out, up, ...)
        if not Spray.told then Spray.told = true; log("low flight: wake " .. tostring(ok and taken == true)) end
    end
    for side = -1, 1, 2 do
        put("sheet", side * (0.35 + 0.12 * r()), side * (3.2 + 2.4 * k * r()), 0.8 + 0.7 * r(), 0.6 + 0.3 * k, 1.4 + 1.2 * k, 0.5 + 0.3 * r(), 0.45, 0.34 + 0.34 * k)
        if n % 9 == 0 then put("drops", side * 0.5, side * (3 + 2 * r()), 1.5 + 1.5 * r(), 0.1, 0.1, 1, 0.5, 0.4 * k + 0.2) end
    end
    if n % 4 == 0 then put("foam", 0.3 * (r() - 0.5), 0, 0, 0.8, 1.8 + 1.2 * k, 0.5, 0.7, 0.25 + 0.25 * k) end
    if n % 6 == 0 then for side = -1, 1, 2 do put("mist", side * 0.6, side * 3, 0.8, 0.8, 1.8 + k, 0.6, 0.6, 0.14 * k + 0.04) end end
end
local function wakeTick(speed, k)
    local h = math.sqrt(B.v[1] * B.v[1] + B.v[2] * B.v[2])
    if h < 3 or not vise.exports.has("wand.water") then Spray.last = nil; return end
    local fx, fy = B.v[1] / h, B.v[2] / h
    local tail = SPRAY.water.tail + math.max(0, 1.5 - (B.p[3] - Spray.z)) -- very low: further back, never at his legs
    local x, y = B.p[1] - fx * tail, B.p[2] - fy * tail
    local last = Spray.last
    if not last then Spray.last = { x, y }; return end
    local dx, dy = x - last[1], y - last[2]; local d, gap = math.sqrt(dx * dx + dy * dy), math.max(0.2, speed * 0.008)
    if d > 12 then Spray.last = { x, y }; return end -- he was moved, not flying
    local n = math.min(12, math.floor(d / gap))
    for i = 1, n do wakeStep(last[1] + dx / d * gap * i, last[2] + dy / d * gap * i, Spray.z, fx, fy, k) end
    if n > 0 then Spray.last = { last[1] + dx / d * gap * n, last[2] + dy / d * gap * n } end
end
local function sprayTick(ped, t)
    if not (sprayOn and B.on and Seat.from == nil) or B.alignHold then sprayStop(); Spray.last = nil; return end
    local p, speed = B.p, len(B.v)
    if t >= Spray.at then -- what is below, five times a second
        Spray.at = t + 0.2; Spray.under = nil
        local g, _, _, what = ray(p, add(p, { 0, 0, -6 }), ped); local gz = g and g[3]
        buffer.fill(Spray.buf, 0, 0)
        local wz = call("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", p[1], p[2], p[3], Spray.buf) and buffer.readf32(Spray.buf, 0) or nil
        if wz and p[3] - wz > -0.5 and p[3] - wz < 6 and (not gz or wz > gz + 0.1) then
            Spray.under = "water"; Spray.z = wz
            if not Spray.found then Spray.found = true; log(string.format("low flight: water at height %.1f, broom at %.1f", wz, p[3])) end
        elseif gz and not carSpeed(what) then Spray.under = "dust"; Spray.z = gz end
        if Spray.id and not call("GRAPHICS::DOES_PARTICLE_FX_LOOPED_EXIST", "i32->b", Spray.id) then Spray.id = nil; Spray.kind = nil end
    end
    local kind = Spray.under; local k = kind and SPRAY[kind]
    if Spray.id and Spray.kind ~= kind then sprayStop() end
    if kind ~= "water" then Spray.last = nil end
    if not k then return end
    local high, more = p[3] - Spray.z, (Spray.id or Spray.last) and 1.25 or 1 -- a little slack, so it does not flicker on and off
    local hard = math.max(Stop.k, Stop.drift); more *= 1 + 1.2 * hard
    if high > k.low * more or speed < k.fast / more then sprayStop(); Spray.last = nil; return end
    local much = math.clamp((1 - high / (k.low * 1.25 * (1 + 1.2 * hard))) * math.min(1, speed / 30 + 0.6 * hard), 0, 1)
    if kind == "water" then wakeTick(speed, much ^ 0.6); return end
    local size = lerp(k.size[1], k.size[2], much) * (1 + 0.9 * hard)
    local x, y, z = p[1] + math.sin(B.yaw) * 0.6, p[2] - math.cos(B.yaw) * 0.6, Spray.z + 0.05
    if not Spray.id then
        if t >= Spray.next then Spray.next = t + 0.25; sprayStart(kind, t, x, y, z, B.yaw, size) end
        return
    end
    call("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", "i32,v3,v3->", Spray.id, x, y, z, 0, 0, B.yaw)
    call("GRAPHICS::SET_PARTICLE_FX_LOOPED_SCALE", "i32,f32->", Spray.id, size)
end
-- The help card: once, the first time he walks around with the mod installed.
local Card = { moved = 0, at = 0 }
local function cardRows()
    local rows = { { "BROOMS" }, { "Get on or off", UI.name("mount") }, { "Call your broom", Fall.calls and "hold " .. UI.name("mount") or "off" }, { "Go", UI.name("fwd") }, { "Boost", UI.name("boost") }, { "Choose a broom, settings", UI.name("menu") } }
    if vise.exports.has("wand.key") then
        rows[#rows + 1] = { "SPELLS" }
        for _, r in ipairs({ { "Wand out or away", "draw" }, { "Cast, hold to keep it going", "cast" }, { "Next spell", "next" }, { "Spells menu", "menu" } }) do
            local ok, key = pcall(vise.exports.call, "wand.key", r[2])
            if ok and type(key) == "string" then rows[#rows + 1] = { r[1], key } end
        end
    end
    return rows
end
local function cardTick(ped, t, dt)
    if UI.cardUp() then
        if t > Card.at then Card.at = t + 0.5; UI.cardRows(cardRows()) end -- keyboard and controller names, whichever he uses
        return
    end
    if UI.cardSeen() or B.on or UI.isOpen() or not Pre.done or t < Card.at then return end
    Card.at = t + 0.25
    local x, y = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", ped, -1)
    if x and x * x + y * y > 0.6 and not call("PED::IS_PED_IN_ANY_VEHICLE", "h,i32,i32,i32->b", ped, 0, 0, 1) then Card.moved += 0.25 end
    if Card.moved >= 1.5 then UI.showCard(cardRows(), 25); log("help card shown") end
end
local function onOff(v) return v and "on" or "off" end
local KEY_STORAGE = "broom_flight.keys.v1"
UI.setup({
    title = "Brooms", items = NAMES, layout = 2, -- 2: the controller flies like a plane
    hint = function(key)
        return { key("fwd") .. " go,   " .. key("back") .. " slow down,   " .. key("up") .. " / " .. key("down") .. " up and down,   " .. key("boost") .. " boost,   " .. key("mount") .. " get off",
            key("menu") .. " for brooms, settings and keys" }
    end,
    say = function(what) say(what, 4) end,
    canOpen = function() if Wand.on and UI.onPad() then return false end; return not vise.exports.has("wand.menu") or vise.exports.call("wand.menu") ~= true end, -- the spells menu is open
    selected = function() return broom.selected end,
    pick = pickBroom,
    settings = {
        { label = "Unlimited boost", value = function() return onOff(endlessBoost) end, run = function() Do.endless() end },
        { label = "Controller: flip nose up and down", value = function() return onOff(flipNose) end, run = function() flipNose = not flipNose; saveDue = now() + 0.6 end },
        { label = "Flight camera", value = function() return onOff(flightCam.enabled) end, run = function() Do.camera() end },
        { label = "Camera distance", value = function() return CAMERA_PRESETS[flightCam.preset].name end, run = function() Do.distance() end },
        { label = "Adjust your grip on this broom", value = function() return B.on and "start" or "get on first" end, closes = true,
            run = function() if B.on then B.wantTune = true end end },
        { label = "Put this broom's grip back to normal", value = function() return "reset" end,
            run = function()
                broom.forward = 0; broom.height = 0; broom.side = 0; broom.poses = {}; broom.trimNow = nil; broom.fixed = nil
                saveDue = now() + 0.6
                return "The grip is back to normal"
            end },
        { label = "Hold the button to call the broom", value = function() return onOff(Fall.calls) end, run = function() Fall.calls = not Fall.calls; saveDue = now() + 0.6; if not Fall.calls then Call.stop("switched off") end end },
        { label = "Crashes", value = function() return Fall.mode == "deadly" and "full, can kill" or Fall.mode end, run = function() Fall.mode = Fall.mode == "full" and "light" or Fall.mode == "light" and "off" or Fall.mode == "off" and "deadly" or "full"; saveDue = now() + 0.6 end },
        { label = "Spray and dust when flying low", value = function() return onOff(sprayOn) end, run = function() sprayOn = not sprayOn; saveDue = now() + 0.6 end },
        { label = "Show the help card", value = function() return "show" end, closes = true, run = function() Card.want = true end },
    },
    grip = { -- the page behind "Adjust your grip"; he hangs still while it is open
        rows = function()
            local g = poseTrim()
            local pose = (broom.gripMode or "hover"):gsub("other_", "")
            local cm = function(v) return string.format("%+.0f cm", v * 100) end
            return { { label = "Riding pose", value = "< " .. pose .. " >" }, { label = "Sideways", value = cm(g.side) }, { label = "Forward", value = cm(g.forward) },
                { label = "Height", value = cm(g.height) }, { label = "Tilt", value = string.format("%+.0f deg", g.pitch) }, { label = "Turn", value = string.format("%+.0f deg", g.yaw) },
                { label = "Put this pose back to normal", value = "" }, { label = "Done", value = "" } }
        end,
        change = function(row, dir)
            local g = poseTrim()
            if row == 1 then B.previewStep = dir; return end
            local what = ({ [2] = { "side", 0.01 }, [3] = { "forward", 0.01 }, [4] = { "height", 0.01 }, [5] = { "pitch", 1 }, [6] = { "yaw", -1 } })[row]
            if what then g[what[1]] += what[2] * dir; B.gripChanged = true end
        end,
        run = function(row) -- true closes the page
            if row == 7 then
                local g = poseTrim()
                for _, k in ipairs({ "side", "forward", "height", "pitch", "yaw" }) do g[k] = 0 end
                B.gripChanged = true
            end
            return row == 8
        end,
        stop = function() if B.alignHold then B.wantTune = true end end,
    },
    load = function()
        if not (vise.storage and vise.storage.get) then return nil end
        local ok, saved = pcall(vise.storage.get, KEY_STORAGE)
        return ok and saved or nil
    end,
    save = function(data)
        if vise.storage and vise.storage.set then
            local ok, result = pcall(vise.storage.set, KEY_STORAGE, data)
            if not ok or result == false then log("keys not saved: " .. tostring(result)) end
        end
    end,
})

-- ---- main tick ----
local last = nil
vise.on_tick(function()
    local t = now(); local dt = math.clamp(last and t - last or 1 / 30, 1 / 240, 0.1); last = t
    local ped = playerPed(); if not ped then return end
    UI.order = B.on and vise.exports.has("wand.riding"); if not B.on and (Wand.on or Wand.k > 0) then Wand.stop("off the broom"); Wand.k = 0; Aim.low = 0 end
    UI.tick(t, dt, B.on, B.meter, endlessBoost)
    if UI.isOpen() then for _, h in ipairs(ALIGN_BLOCK) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false) end end
    if Card.want and not UI.isOpen() then Card.want = nil; UI.showCard(cardRows(), 25) end
    cardTick(ped, t, dt)
    sprayTick(ped, t)
    if not B.on then HUD.active = nil; if UI.inGrip() then UI.close() end end
    if HUD.noticeUntil and t >= HUD.noticeUntil then HUD.notice = nil; HUD.noticeUntil = nil end
    -- Finish the one-shot before returning full control to normal locomotion.
    if B.offUntil and t >= B.offUntil then
        B.offUntil = nil
        if B.offPed == ped and not B.on then
            stopAnim(ped, 0.1)
            log("dismount animation cleared")
        end
        B.offPed = nil
    end
    Fall.tick(ped, t); Fall.looseTick(ped, t, dt); if next(Fall.hits) then Fall.hitsTick(t) end
    if flightCam.dying and t >= flightCam.dropAt then flightCamDrop() end
    if B.safe and t > B.safe then B.safe = nil; invincible(ped, false) end

    if B.on and (UI.hit("tune") or B.wantTune) then
        B.wantTune = nil
        if B.alignHold then
            startEase(.25);B.alignHold=false;log("alignment hold off")
        elseif A.c and A.loop and not Guest.posed() then
            broom.settle=0;broom.fixed=nil;B.alignHold=true;B.v={0,0,0};B.boosting=false;B.bob=0;log("alignment hold on");UI.openGrip()
        else say("Wait until you sit on the broom, then try again", 3) end
    end
    if B.on and B.alignHold then
        local delta=B.previewStep or 0;B.previewStep=nil
        if delta~=0 then
            local idx=mainIndex[A.id]
            local nextIndex=idx and ((idx-1+delta)%#mainClips+1) or (delta==1 and 1 or #mainClips)
            play(ped,mainClips[nextIndex],.40,true)
            broom.fixed=nil;broom.settle=t+.45
            log("alignment preview "..A.id)
        end
        -- Same per-frame gameplay suppression as the installed UI kit. Camera
        -- look axes are deliberately absent. Raw VISE key polling still works.
        for _,h in ipairs(ALIGN_BLOCK) do call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,h,false) end
    end
    if B.on and not B.alignHold then
        for id, run in pairs(Do) do if UI.hit(id) then say(run(), 2) end end
    end
    if saveDue and t >= saveDue then savePlacement(); if saveDue then saveDue = t + 5 end end
    if B.on and UI.hit("next") and not B.alignHold then pickBroom(broom.selected % #BROOMS + 1); say(NAMES[broom.selected], 2) end

    local pressed = UI.hit("mount") and not (Wand.on and UI.onPad()) or B.on and UI.hit("off") -- LB is held for the wand: the D-pad changes the spell
    if B.on or B.wantMount or not Fall.calls then Call.key = nil
    elseif pressed then Call.key = t end
    if Call.key then -- on foot: a short press gets on when it ends, a long one calls the broom
        pressed = false
        if not UI.down("mount") then Call.key = nil; pressed = true
        elseif t - Call.key >= Call.hold then
            Call.key = nil
            if call("PED::IS_PED_IN_ANY_VEHICLE", "h,i32,i32,i32->b", ped, 0, 0, 1) then log("get out of the vehicle first") else Call.start(ped, t) end
        end
    end

    if B.on and B.ped ~= ped then
        local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if x and len(add({ x, y, z }, B.p, -1)) < 40 and not call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) and not call("PED::IS_PED_IN_ANY_VEHICLE", "h,i32,i32,i32->b", ped, 0, 0, 1) and carrierTick(ped) then
            B.ped = ped; endDive(ped); invincible(ped, true)
            call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", ped, car.h, -1, 0, 0, CFG.seatUp, 0, 0, 0, false, false, false, false, 2)
            A.id = nil; A.c = nil; A.pending = nil; B.anim = nil; Seat.from = nil; Seat.shift = nil; broom.gripOwn = nil
            play(ped, len(B.v) < 3 and "hover" or "fwd", 0.1, true)
            log("character changed, still on the broom")
        end
    end
    if B.on and B.ped ~= ped then soundStop(); flightCamOff(); ribbonShow(false); broomDelete(); B.on = false; HUD.meter = nil; log("character changed, broom off") end
    if B.on or B.wantMount then extraTick() end
    if Pre.done then chipsTick(ped, t) end
    if not B.on and not B.wantMount then
        preloadTick(t); if Call.st then Call.tick(ped, t, dt) else standbyTick(ped, t) end
        if pressed then
            if call("PED::IS_PED_IN_ANY_VEHICLE", "h,i32,i32,i32->b", ped, 0, 0, 1) then log("get out of the vehicle first") return end
            B.wantMount = t
        end
        if not B.wantMount then return end
    end

    if B.wantMount then -- wait for the carrier, then get on
        local carrierReady = carrierTick(ped)
        if dictsReady() and carrierReady then B.wantMount = nil; mount(ped)
        elseif t - B.wantMount > 25 then B.wantMount = nil; log("could not get the carrier ready") end
        return
    end

    if call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) then dismount(ped, "dead"); return end
    if pressed then dismount(ped, "key"); return end
    if not carrierTick(ped) then dismount(ped, "carrier lost"); return end
    for _, h in ipairs(BLOCK) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end
    if not call("ENTITY::IS_ENTITY_ATTACHED", "h->b", ped) then -- a skydive or cutscene took him off
        endDive(ped)
        call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", ped, car.h, -1, 0, 0, CFG.seatUp, 0, 0, 0, false, false, false, false, 2)
    end
    if B.alignHold then
        B.v={0,0,0};B.lift=0;B.lifted=0;B.boosting=false;B.bob=0;aimTick();place()
        HUD.meter=B.meter;HUD.boosting=false;soundTick(dt,0,0,false)
    else fly(ped,dt) end
    if B.on then if not Guest.posed() then handAlignmentTick(ped,dt) end; broomTick(ped, dt); ribbonTick(dt); flightCamTick(ped, dt) end
    if t - (B.logT or 0) > 2 then
        B.logT = t
        log(string.format("flying %.0f %.0f %.0f, speed %.1f, boost %.0f%%", B.p[1], B.p[2], B.p[3], len(B.v), B.meter * 100))
    end
end)

vise.exports.provide("broom.riding", function() return B.on == true end)
vise.exports.provide("broom.menu", UI.isOpen)
-- For scripts that fly him without a visible broom. Ask at least twice a second, on foot too, so it is there from the first frame.
vise.exports.provide("broom.cloak", function(on) Guest.cloakAt = on and now() or nil; return B.on and broom.visible == false end) -- true: hidden now
vise.exports.provide("broom.pose", function(dict, clip, ms) -- a looping clip instead of the riding clips; broom.pose() ends it. true: it plays now
    if type(dict) ~= "string" or type(clip) ~= "string" then Guest.id = nil; return false end
    local id = "pose:" .. dict .. ":" .. clip
    if Guest.id ~= id then Guest.dict = J(dict); Guest.clip = J(clip); Guest.ms = tonumber(ms) or 1000; Guest.id = id; Guest.askAt = nil end
    Guest.poseAt = now()
    return B.on and A.id == id
end)
-- For the wand script. aim(true): asked at least twice a second, he keeps heading and speed and takes his right hand off the handle; true when he does. It ends a second after the last asking.
vise.exports.provide("broom.aim", function(on) Wand.askAt = on == true and B.on and now() or -9; return on == true and (Wand.on == true or Wand.free()) == true end)
vise.exports.provide("broom.tow", function(h) if type(h) == "string" then Wand.tow = h; Wand.towAt = now() end end) -- what hangs on the wand: he does not bump into it
vise.exports.provide("broom.spare", function(s) Wand.spare = now() + math.clamp(tonumber(s) or 0, 0, 3) end) -- a blast of his own: no vehicle flung about by it throws him off
vise.exports.provide("broom.thrown", function() return Guest.thrown end) -- how often he was thrown off since the script started
vise.exports.provide("broom.state", function() -- nil on foot; angles as the script uses them: yaw in radians, pitch and roll in degrees
    if not B.on then return nil end
    local st = B.anim or {}
    return { x = B.p[1], y = B.p[2], z = B.p[3], vx = B.v[1], vy = B.v[2], vz = B.v[3], yaw = B.yaw, pitch = B.pitch, roll = B.roll,
        hover = st.hover ~= false, boost = B.boosting == true, turn = st.turn or 0, climb = st.climb or 0, bumps = Guest.bumps, thrown = Guest.thrown,
        posed = Guest.posed() and A.id ~= nil and A.id:sub(1, 5) == "pose:", hidden = broom.visible == false, model = BROOMS[broom.selected], clip = A.id, free = Wand.free(), aiming = Wand.on == true,
        rollL = Guest.rollL, rollR = Guest.rollR, rolls = Guest.clips or 0, rollKind = Guest.sw and "sweep" or Guest.rollNow() and "roll" or nil, rollAt = Guest.sw and Guest.sw.t / Guest.SWEEP.time or Guest.rollNow(), rollSide = Guest.sw and Guest.sw.side or Guest.rollNow() and (A.id:sub(-1) == "l" and -1 or 1) or nil } -- rollKind "roll": his ordinary barrel roll without the sweep, rolls counts those -- rollL, rollR: sweeps so far; rollAt 0..1 and rollSide -1 left, 1 right only while one runs
end)
vise.on_unload(function()
    soundStop(); sprayStop(true)
    if saveDue then savePlacement() end
    local ped = playerPed()
    if ped and B.on then dismount(ped, "script unloaded"); invincible(ped, false) elseif ped and Fall.t0 then Fall.finish(ped, "script unloaded") end
    Fall.guard(ped, false)
    Fall.drop(); Call.stop("script unloaded")
    flightCamOff()
    broomDelete(); ribbonClear()
    for _, c in ipairs(Chips.list) do deleteEntity(c.h) end
    deleteEntity(car.h)
end)

-- ---- on screen (render thread: no natives) ----
vise.ui.on_hud(function() UI.draw(HUD) end)

say(string.format("Broom Flight is ready: %s gets on, %s opens the menu", UI.name("mount"), UI.name("menu")), 12)
log("loaded v0.18.0")
