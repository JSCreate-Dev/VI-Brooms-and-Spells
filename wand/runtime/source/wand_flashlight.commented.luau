-- The Elder Wand in place of the flashlight, with Hogwarts Legacy's own hold, point, casts, sounds and four spells, v0.26.0 for GTA VI
-- (VISE 0.9.7 Luau). The game's flashlight is still the item you carry; its model is hidden.
--
-- All keys can be changed in the game (Delete opens the menu); the defaults are in lib/wand_menu.luau.
-- Hold the cast button: Levioso and Accio keep hold of someone (let go to throw), Incendio keeps blowing.
--
-- The arm is moved by VISE's pose service on right-arm bones only; you never get an animation task, so you can keep walking.
-- The victims do get one: there the whole body is what we want.
-- Needs mods\stream\addon\hl_wand_elder.zdr + .ztyp, hlspell@levioso.zcd, hlspell@victims.zcd, hlspell@struck.zcd, mods\textures\hl_wand_elder_diffuse.dgtex, scripts\wand_sounds\, scripts\wand_fx\.

local CFG = {
    item = "weaponspec_tool_flashlight_default",   -- 0xEBA4BBDE
    model = "hl_wand_elder",                          -- the tip points along the model's +X, 0.294 m from the grip
    tip = 0.294,
    bones = { "SKEL_R_Hand", "PH_R_Hand" },        -- fixed to the hand, never to the flashlight: v0.1 did that and nothing was drawn
    clips = true,                                  -- false: the game's own flashlight arm, as v0.3
    grip = { offset = { 0.0655, 0.0044, -0.0319 }, axes = { { 0.9583, 0.1007, -0.2674 }, { 0.2691, -0.0038, 0.9631 }, { 0.0959, -0.9949, -0.0307 } } }, -- Hogwarts' WandSocket on SKEL_R_Hand
    nudge = { 0, 0, 0 },                           -- metres along the wand, to its left, up; adjust after a look
    reverse = false,                               -- true: tip out of the other end of the fist
    lumos = false,                                 -- the flashlight's beam and a soft glow at the wand's tip; a setting in the menu
    glow = { r = 200, g = 220, b = 255, range = 6, power = 4 },
    sounds = true, volume = 0.9,
    helpers = true,                                -- also move the sleeve and twist bones with the arm
    lookUp = 55, lookSide = 70,                    -- degrees the pointing arm may leave straight ahead
    miss = 1.0,                                    -- m beside the crosshair that still counts, when aiming
    cone = 0.9,                                    -- not aiming: 0.9 is about 26 degrees to either side
    body = 0.5, bodyMost = 24,                     -- share of Hogwarts' chest turn that goes along, and the most in degrees; 0 = arm only
    crosshair = true, visuals = true, spell = true, spellAt = 0,              -- drawn on VISE's overlay; false switches them off, the spells stay
    cars = true, carMost = 60000, carStop = 5.5, carBlast = 19, carJolt = 2.4, -- carJolt: the knock when the green bolt lands, m/s on 1500 kg. vehicles: heaviest one that Accio pulls (kg; Levioso lifts any), how far from you it stops (m), how hard Avada Kedavra blasts: the push on 1500 kg (m/s); a 5000 kg truck gets 55 % of it, a 900 kg car 125 %, nothing goes faster than 25
    glide = true,                                  -- move people with speed, so their animation keeps playing; false = put them in place every frame, as v0.8 did
    lift = 2.2, floatFor = 3.0,                    -- m and s; Hogwarts' own height is not in its files, matched by eye
    push = 9.0,                                    -- m/s, how hard Avada Kedavra throws the one it kills (2)
    blast = 1, blastNear = 8, splash = 3.5, splashHurt = 45, -- Avada Kedavra's explosion: 0 = none, 1 = GTA's own strength; never closer to you than so many m; people that near the one it hits are thrown too and lose so many points
    holdAfter = 0.35, holdMost = 30,               -- s; a click longer than this is a hold, and no hold lasts longer than that
    holdNear = 1.75, holdFar = 14, holdSpeed = 22,  -- m, m, m/s; the distances are Hogwarts' Wingardium Leviosa, the speed limit is ours
    avadaMost = 10,                                -- s that Avada Kedavra can keep someone struck before it ends by itself (ours)
    holdBurn = 6, holdCars = 3,                    -- so many people and vehicles burn from the stream at once
    panic = true,                                  -- people take fright at spells, through GTA's own events
    shake = 1,                                     -- the small knock of the camera when a spell lands: 0 = off, 0.5 = half. Once per hit, never while a click is held
    fxMost = 90, paint = 1.5, fireAlpha = 0.58, gtaFire = true, gtaTry = true,                  -- pieces of fire and smoke in the air at once; how solid all the drawn flames are, 1 = as up to v0.18, lower lets more of GTA's own fire through; GTA's own small fire where the flames touch the ground
    -- how strong Levioso, Accio and Incendio are; in brackets what v0.15 had
    far = 60,                                      -- m, how far Levioso and Accio reach (40)
    liftTime = 1.0, carRise = 6,                   -- s until someone is up (1.57), a heavy vehicle takes up to twice that; m/s a vehicle rises at most (2)
    slam = 14, throw = 22, fling = 1.5,            -- m/s: Levioso drives them into the ground (0), Accio hurls them where you aim (0); swung sideways while let go: so many times the speed they had (1)
    pull = 0.044, snap = true,                     -- s for each metre that Accio pulls a person (0.064); snap: fastest at once, softer at the end
    carPull = 24, carGrab = 22, carNear = 2.2, carFloat = 0.4, -- Accio on a vehicle: m/s at most (12), m/s2 (10), how hard it brakes near you (1.5), m above the ground (0.25)
    holdCar = 18, holdHigh = 10, holdStep = 100, reachSpeed = 10, -- held: m for vehicles (12), m above you (6), m/s2 (60), m/s for nearer and farther (5)
    hurt = 5, slamHurt = 40,                       -- points of health: when the spell takes hold (never the last ones), when they hit the ground or are thrown (a person has 100 to lose at most)
    sear = 25, scorch = 2, burnAfter = 1, burnFor = 14, burnHurt = 20, touchHurt = 8, -- the first hit of the flames; m around it where others catch fire too; s until GTA's own fire takes over from the stumble (2);
    -- and every 0.4 s that the held flames stay on somebody:
                     -- s a person burns (4.5) and points lost each second (0)
    carWreck = 7, object = 12, molotov = true,    -- s until a burning vehicle blows up if GTA's fire has not done it, 0 = never; s an object burns; one molotov of yours where Incendio lands 4 m or more from you
    impact = 1,                                    -- dust, thud and knock when somebody or something thrown hits the ground or a wall: 0 = off, 0.5 = half
    heldAtMost = 15,                               -- s; whatever happens, nobody stays up longer
}

local Menu = require("wand_menu") -- keys, menu, settings and the line on screen
local Own = { rows = {}, at = 0 } -- vise.log starts anew with every game start; this one stays: scripts\.data\wand_flashlight.json, "this_time" and "time_before"
do local ok, m = pcall(require, "wand_ride"); Own.ride = ok and m or { on = false, v = { 0, 0, 0 }, speed = 0, missing = tostring(m), setup = function() end, tick = function() end, holds = function() end, blast = function() end, wind = function() end } end -- the wand on the broom
local KEEP, BEFORE = 20000, 12000 -- letters; VISE allows a script 65,536 in all
local ROUTINE = { "search (", " arm pose", " flies ", "bolt on screen", " target:", "from click to hit", "click seen", " item in hand" } -- plain text only: in a pattern search VISE counts every letter as a step, 8 patterns over a full log are too many
function Own.trim(rows, most) -- the first 20 always stay; then everyday lines go, oldest first, and only then the others
    local n = 0; for _, r in ipairs(rows) do n += #r + 6 end
    for _, pass in ipairs({ true, false }) do local i = 21
        while n > most and i <= #rows do local go = not pass; if pass then for _, p in ipairs(ROUTINE) do if string.find(rows[i], p, 1, true) then go = true; break end end end
            if go then n -= #rows[i] + 6; table.remove(rows, i) else i += 1 end end
    end
    return n
end
do local ok, old = pcall(function() return vise.storage.get("this_time") end); if ok and type(old) == "table" then Own.old = old end end
function Own.past() -- the last game's log becomes "time_before". Not while loading: v0.20 trimmed a full log there, went over VISE's 120,000 steps and was not loaded at all
    local old = Own.old; Own.old = nil; local rows, cast, n = {}, false, 0
    for i = math.max(1, #old - 300), #old do local r = old[i]; if type(r) == "string" then table.insert(rows, string.sub(r, 1, 440)); if string.find(r, " cast ", 1, true) and string.match(string.sub(r, 1, 40), " cast %d+ %(") then cast = true end end end
    if cast then Own.trim(rows, BEFORE); pcall(vise.storage.set, "time_before", rows) end -- a start without spells in between does not push the last test out
end
local function log(s)
    vise.log("wand: " .. s); Own.last, Own.lastAt = s, vise.time.clock()
    local r = string.format("%.1f %s", vise.time.clock(), string.sub(s, 1, 420)); table.insert(Own.rows, r); Own.size = (Own.size or 0) + #r + 6; if Own.size > KEEP then Own.size = Own.trim(Own.rows, KEEP * 0.95) end
    Own.dirty = true
end
local function keepLog(at_once)
    if Own.old then pcall(Own.past); if not at_once then return end end
    if not Own.dirty or not at_once and vise.time.clock() < Own.at then return end
    if not at_once and Own.busy and vise.time.clock() < Own.at + 20 then return end; Own.dirty = false; Own.at = vise.time.clock() + 3 -- not in the middle of a spell
    local ok, yes = pcall(vise.storage.set, "this_time", Own.rows)
    if not (ok and yes) and not Own.told then Own.told = true; vise.log("wand: could not keep its own log: " .. tostring(yes)) end
end
local function tell(s) log(s); Menu.note(s, 4) end -- on screen: only faults you can do something about
local function say(s) log(s) end
local function did(what) Own.did = (Own.did and #Own.did < 160 and Own.did .. ", " or "") .. what end -- what began in this frame, for the line about the slowest one
local failed = {}
local function call(name, sig, ...)
    local r = table.pack(pcall(vise.native.call, name, sig, ...))
    if not r[1] then
        if not failed[name] then failed[name] = true; log(name .. " failed: " .. tostring(r[2])) end
        return nil
    end
    return table.unpack(r, 2, r.n)
end
Own.slow = require("wand_slow") -- the clock of all spells; it slows down with the game while the spell wheel is held open
local now = Own.slow.now
function Own.aiming() return Own.ride.on or call("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", 0) == true end -- GTA knows of no aiming on the broom
local J = vise.joaat
local ITEM, MODEL = J(CFG.item), vise.mm3_64(CFG.model)
local function qmul(a, b)
    return { a[4] * b[1] + a[1] * b[4] + a[2] * b[3] - a[3] * b[2], a[4] * b[2] - a[1] * b[3] + a[2] * b[4] + a[3] * b[1],
        a[4] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[4], a[4] * b[4] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3] }
end
local function qinv(q) return { -q[1], -q[2], -q[3], q[4] } end
local function qrot(q, v) local r = qmul(qmul(q, { v[1], v[2], v[3], 0 }), qinv(q)); return { r[1], r[2], r[3] } end
local function unit(v) local l = math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]); return l > 1e-6 and { v[1] / l, v[2] / l, v[3] / l } or nil end
local function qpart(q, k) -- k of the way from no turn to q
    local s = q[4] < 0 and -1 or 1
    local a = 2 * math.acos(math.clamp(q[4] * s, -1, 1)); local u = unit({ q[1] * s, q[2] * s, q[3] * s })
    if not u then return { 0, 0, 0, 1 } end
    local n = math.sin(a * k / 2); return { u[1] * n, u[2] * n, u[3] * n, math.cos(a * k / 2) }
end
local function qbetween(a, b) -- shortest turn from direction a to b
    local w = 1 + a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
    if w < 1e-4 then return { 0, 0, 0, 1 } end
    local q = { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1], w }
    local l = math.sqrt(q[1] ^ 2 + q[2] ^ 2 + q[3] ^ 2 + w * w); return { q[1] / l, q[2] / l, q[3] / l, w / l }
end
local function qtwist(q) -- the part of a turn about the bone's own length
    local l = math.sqrt(q[1] * q[1] + q[4] * q[4]); if l < 1e-4 then return { 0, 0, 0, 1 } end
    local s = q[4] < 0 and -1 or 1; return { q[1] / l * s, 0, 0, q[4] / l * s }
end
local function exists(h) return h ~= nil and vise.native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function selected(ped) return call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped) end
local function owns(ped) return call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", ped, ITEM, 0, false) == true end

local Hero = { at = 0, on = false, seen = nil, ver = nil, verAt = 0 }
local function hero(ped) -- are another mod's flight powers on? Looked at ten times a second; without the mod the answer is no
    if now() < Hero.at then return Hero.on end
    Hero.at = now() + 0.1; Hero.on = false
    local ok, on = pcall(function()
        local function num(n) local h = J(n); if h >= 2 ^ 31 then h -= 2 ^ 32 end; if call("DECORATOR::DECOR_EXIST_ON", "h,i32->b", ped, h) ~= true then return nil end; return call("DECORATOR::DECOR_GET_INT", "h,i32->i32", ped, h) end
        local flags = num("sm_flags"); if not flags or flags % 2 ~= 1 then return false end
        local ver = num("sm_ver"); if ver ~= Hero.ver then Hero.ver, Hero.verAt = ver, now() end
        return not (ver and ver >= 100 and now() - Hero.verAt > 1.5) -- the mark stays when the mod has stopped; its counter does not
    end)
    Hero.on = ok and on == true
    if Hero.on ~= Hero.seen then if Hero.seen ~= nil or Hero.on then log("another mod's flight powers are " .. (Hero.on and "on: the wand steps aside" or "off")) end; Hero.seen = Hero.on end
    return Hero.on
end
local function whyNot(ped) -- where the wand has no business
    if hero(ped) then return "another mod's flight powers are on" end
    if Menu.riding() and not Own.ride.on then return "you are on the broom" end -- its triggers fly it
    if call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) then return "you are down" end
    if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) then return "you are in a vehicle" end
    if not Own.ride.on and call("ENTITY::IS_ENTITY_ATTACHED", "h->b", ped) then return "you are on the broom, a web or something else" end
    return nil
end

-- ---- the key: own it, then take it out ----
-- Fit 0 (equip if there is room), then 3 (store). Never 1 or 2: those throw away what you carry.
local FITS = { 0, 3 }
local K = nil -- step "give"/"draw", try, untilAt
local function draw(ped)
    call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", ped, ITEM, true, 0, false, false, 0)
    K = { step = "draw", untilAt = now() + 3 }
end
local function give(ped, try)
    local r = call("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32,i32->i32", ped, ITEM, 1, FITS[try])
    log(string.format("asked for a flashlight (way %d of %d): %s", try, #FITS, r == 1 and "accepted" or "refused (" .. tostring(r) .. ")"))
    K = { step = "give", try = try, untilAt = now() + (r == 1 and 3 or 0) }
end
local function press(ped)
    local why = whyNot(ped)
    if why then say("not now, " .. why); return end
    if selected(ped) == ITEM then say("already out"); return end
    if K then say("one moment"); return end
    if owns(ped) then log("you have a flashlight: taking it out"); draw(ped); return end
    if call("WEAPON::IS_WEAPON_VALID", "u32->b", ITEM) ~= true then tell("no flashlight in this game version"); return end
    say("getting a flashlight"); give(ped, 1)
end
local function keyTick(ped)
    if not K then return end
    if selected(ped) == ITEM then K = nil; return end
    if K.step == "give" then
        if owns(ped) then log("you have a flashlight now: taking it out"); draw(ped)
        elseif now() >= K.untilAt then
            if FITS[K.try + 1] then give(ped, K.try + 1)
            else K = nil; tell("the game did not give you a flashlight. Get one first, then pick it in the weapon wheel") end
        end
    elseif now() >= K.untilAt then K = nil; tell("it did not come out. Pick the flashlight in the weapon wheel") end
end

-- ---- the wand model ----
local P = { phase = "idle", t = 0 } -- h, x, y, z, on: what it is fixed to
local function findProp() return call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", P.x, P.y, P.z, 0.9, MODEL, false, false, true) end
local function deleteProp()
    if P.phase == "find" and not P.h then P.h = findProp() end -- put away before it reached the hand
    if exists(P.h) then
        local b = buffer.create(16); buffer.writestring(b, 0, P.h, 16)
        call("ENTITY::DELETE_ENTITY", "buf->", b)
    end
    P.h, P.on, P.step, P.pins, P.best, P.proofAt = nil, nil, nil, nil, nil, nil
    if P.phase ~= "failed" then P.phase = "idle" end
end
-- Where the wand sits is measured, not guessed: pin it to the hand with no offset, read the hand's axes from it, work out
-- where the flashlight is in those axes, pin it there, then read it back. How the game reads the turn is tried in turn.
local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function size(a) return math.sqrt(dot(a, a)) end
local function frame(e) -- its origin and three axes in the world
    local f = {}
    for i, o in ipairs({ { 0, 0, 0 }, { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }) do
        local x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, o[1], o[2], o[3])
        if not x then return nil end
        f[i] = { x, y, z }
    end
    for i = 2, 4 do
        f[i] = sub(f[i], f[1]); local l = size(f[i])
        if l < 0.5 or l > 1.5 then return nil end
        f[i] = { f[i][1] / l, f[i][2] / l, f[i][3] / l }
    end
    return f
end
local function inside(f, v) return { dot(v, f[2]), dot(v, f[3]), dot(v, f[4]) } end
local function asin(v) return math.asin(math.clamp(v, -1, 1)) end
-- m[i] is the wand's axis i in the hand's axes
local READ = {
    { "z-x-y, radians", 1, function(m) return asin(m[2][3]), math.atan2(-m[1][3], m[3][3]), math.atan2(-m[2][1], m[2][2]) end },
    { "z-x-y, degrees", 180 / math.pi, function(m) return asin(m[2][3]), math.atan2(-m[1][3], m[3][3]), math.atan2(-m[2][1], m[2][2]) end },
    { "z-y-x, radians", 1, function(m) return math.atan2(m[2][3], m[3][3]), asin(-m[1][3]), math.atan2(m[1][2], m[1][1]) end },
    { "x-y-z, radians", 1, function(m) return math.atan2(-m[3][2], m[3][3]), asin(m[3][1]), math.atan2(-m[2][1], m[1][1]) end },
}
local fit = nil -- kept for the whole session per character: ped, bone, off, m, way
local function pin(ped, bone, o, x, y, z)
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", P.h, ped, bone, o[1], o[2], o[3], x, y, z, false, false, false, false, 2)
    P.pinAt = now()
end
local function pinFit(ped, way)
    local r = READ[way]; local x, y, z = r[3](fit.m)
    pin(ped, fit.bone, fit.off, x * r[2], y * r[2], z * r[2])
end
local function onHand(ped) return call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", P.h, ped) == true end
local function show()
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", P.h, true)
    if (call("ENTITY::GET_ENTITY_ALPHA", "h->i32", P.h) or 255) < 255 then call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", P.h, 255, false) end
end
local function proof(ped, torch, when) -- everything that decides whether you can see it
    if not exists(P.h) then log("check " .. when .. ": the wand is gone"); return end
    local f = frame(P.h); local hx, hy, hz = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", ped, J("SKEL_R_Hand"), 0, 0, 0)
    local px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    local far = f and hx and size(sub(f[1], { hx, hy, hz }))
    log(string.format("check %s: exists, on the hand %s, %s m from the wrist, visible %s, alpha %s, flashlight visible %s", when, tostring(onHand(ped)),
        far and string.format("%.3f", far) or "?", tostring(call("ENTITY::IS_ENTITY_VISIBLE", "h->b", P.h)), tostring(call("ENTITY::GET_ENTITY_ALPHA", "h->i32", P.h)),
        exists(torch) and tostring(call("ENTITY::IS_ENTITY_VISIBLE", "h->b", torch)) or "none"))
    if f and px then
        local body = frame(ped)
        log(string.format("check %s: wand at %.2f %.2f %.2f, you at %.2f %.2f %.2f, tip points %s forward, %.2f up", when, f[1][1], f[1][2], f[1][3], px, py, pz,
            body and string.format("%.2f", dot(f[2], body[3])) or "?", f[2][3]))
    end
end
local function giveUp(why) deleteProp(); P.phase = "failed"; log(why); tell("the wand did not load, so you see the flashlight"); return false end
-- ---- the arm ----
local BONES = { "skel_r_clavicle", "skel_r_upperarm", "skel_r_forearm", "skel_r_hand", "skel_r_finger00", "skel_r_finger01", "skel_r_finger02", "skel_r_finger10", "skel_r_finger11", "skel_r_finger12", "skel_r_finger13", "skel_r_finger20", "skel_r_finger21", "skel_r_finger22", "skel_r_finger23", "skel_r_finger30", "skel_r_finger31", "skel_r_finger32", "skel_r_finger33", "skel_r_finger40", "skel_r_finger41", "skel_r_finger42", "skel_r_finger43" }
local CLIPS = require("wand_clips")
local HELPERS = { -- bone, how it follows the arm, share, turn at rest, place at rest (male, female)
    { "gm_u01_r_delt_o", "orbit", 0.5, { 0.7217, 0.1218, -0.1134, 0.6719 }, { 0.1537, -0.0228, 0.0678 }, { 0.1287, -0.0227, 0.0543 } },
    { "gm_u01_r_delt_f", "orbit", 0.5, { 0.1964, 0.0115, -0.0575, 0.9788 }, { 0.1361, 0.0526, 0.0028 }, { 0.1135, 0.0496, -0.0037 } },
    { "gm_u01_r_delt_b", "orbit", 0.5, { 0.9607, 0.2597, -0.0257, 0.0950 }, { 0.1746, -0.0787, -0.0079 }, { 0.1494, -0.0637, -0.0169 } },
    { "bm_r_deltoidmid", "orbit", 0.5, { 0.6736, 0.3634, -0.1853, 0.6163 }, { 0.1195, -0.0269, 0.0709 }, { 0.0965, -0.0300, 0.0553 } },
    { "bm_r_deltoidfront", "orbit", 0.5, { 0.5773, 0.1989, -0.1271, 0.7816 }, { 0.0378, 0.0318, 0.0332 }, { 0.0278, 0.0206, 0.0297 } },
    { "bm_r_deltoidback", "orbit", 0.5, { 0.6706, 0.4019, 0.0017, 0.6235 }, { 0.1075, -0.1083, 0.0198 }, { 0.0882, -0.0889, 0.0083 } },
    { "rb_r_shoulder01", "untwist", 1.0, { -0.0000, 0.0000, 0.0000, 1.0000 }, { 0.0000, -0.0000, 0.0000 }, { 0.0000, -0.0000, -0.0000 } },
    { "rb_r_shoulder02", "untwist", 0.667, { -0.0000, 0.0000, 0.0000, 1.0000 }, { 0.0998, 0.0000, -0.0000 }, { 0.0906, -0.0000, 0.0000 } },
    { "rb_r_shoulder03", "untwist", 0.333, { -0.0000, 0.0000, 0.0000, 1.0000 }, { 0.1998, 0.0000, -0.0000 }, { 0.1813, -0.0000, -0.0000 } },
    { "rb_r_wrist03", "twist", 0.289, { 0.0000, -0.0000, -0.0000, 1.0000 }, { 0.0747, -0.0000, 0.0000 }, { 0.0748, -0.0000, 0.0000 } },
    { "rb_r_wrist02", "twist", 0.576, { 0.0000, -0.0000, -0.0000, 1.0000 }, { 0.1490, -0.0000, -0.0000 }, { 0.1493, -0.0000, -0.0001 } },
    { "rb_r_wrist01", "twist", 0.865, { 0.0000, -0.0000, -0.0000, 1.0000 }, { 0.2238, -0.0000, -0.0002 }, { 0.2239, -0.0000, -0.0002 } },
    { "gm_u01_r_upperarm01_o", "rest", 0, { 0.7368, 0.0686, -0.0623, 0.6698 }, { 0.0267, -0.0149, 0.0524 }, { 0.0352, -0.0138, 0.0471 } },
    { "gm_u01_r_upperarm01_i", "rest", 0, { -0.5883, -0.0281, -0.0386, 0.8073 }, { 0.0773, -0.0014, -0.0632 }, { 0.0748, -0.0013, -0.0462 } },
    { "gm_u01_r_upperarm01_cf", "rest", 0, { 0.0741, 0.0081, -0.1079, 0.9914 }, { 0.0502, 0.0459, -0.0046 }, { 0.0558, 0.0417, -0.0024 } },
    { "gm_u01_r_upperarm01_cb", "rest", 0, { 0.9923, 0.0852, -0.0077, 0.0896 }, { 0.0489, -0.0699, -0.0116 }, { 0.0572, -0.0663, -0.0080 } },
    { "gm_u01_r_upperarm02_o", "rest", 0, { 0.6711, 0.0046, -0.0050, 0.7413 }, { -0.0333, -0.0132, 0.0339 }, { -0.0133, -0.0128, 0.0345 } },
    { "gm_u01_r_upperarm02_i", "rest", 0, { -0.6664, -0.0397, -0.0443, 0.7433 }, { -0.0242, -0.0160, -0.0608 }, { -0.0087, -0.0127, -0.0465 } },
    { "gm_u01_r_upperarm02_cf", "rest", 0, { -0.0304, -0.0002, -0.0070, 0.9995 }, { -0.0325, 0.0418, -0.0221 }, { -0.0139, 0.0347, -0.0109 } },
    { "gm_u01_r_upperarm02_cb", "rest", 0, { 0.9977, 0.0563, -0.0021, 0.0370 }, { -0.0411, -0.0675, -0.0182 }, { -0.0218, -0.0570, -0.0118 } },
    { "gm_u01_r_elbow_o", "rest", 0, { 0.7055, -0.0641, 0.0639, 0.7029 }, { -0.0168, 0.0140, 0.0386 }, { -0.0014, -0.0014, 0.0387 } },
    { "gm_u01_r_elbow_i", "rest", 0, { -0.7686, 0.0401, 0.0333, 0.6376 }, { -0.0113, -0.0102, -0.0547 }, { 0.0020, -0.0102, -0.0458 } },
    { "gm_u01_r_elbow_cf", "rest", 0, { -0.1530, -0.0196, -0.1257, 0.9800 }, { -0.0050, 0.0383, -0.0166 }, { 0.0077, 0.0263, -0.0090 } },
    { "gm_u01_r_elbow_cb", "rest", 0, { 0.9977, -0.0611, 0.0018, 0.0290 }, { -0.0258, -0.0442, -0.0068 }, { -0.0078, -0.0477, -0.0061 } },
    { "gm_u01_r_forearm01_o", "rest", 0, { 0.6650, 0.0270, -0.0302, 0.7457 }, { 0.0942, 0.0049, 0.0376 }, { 0.1034, -0.0040, 0.0335 } },
    { "gm_u01_r_forearm01_i", "rest", 0, { -0.8104, -0.0603, -0.0433, 0.5812 }, { 0.0980, -0.0221, -0.0426 }, { 0.1053, -0.0186, -0.0369 } },
    { "gm_u01_r_forearm01_cf", "rest", 0, { -0.1782, -0.0084, -0.0462, 0.9829 }, { 0.0967, 0.0354, -0.0129 }, { 0.1038, 0.0248, -0.0079 } },
    { "gm_u01_r_forearm01_cb", "rest", 0, { 0.9955, 0.0313, -0.0028, 0.0892 }, { 0.0943, -0.0479, 0.0016 }, { 0.1038, -0.0454, -0.0003 } },
    { "gm_u01_r_forearm02_o", "rest", 0, { 0.6795, 0.0066, -0.0071, 0.7336 }, { 0.2362, -0.0015, 0.0270 }, { 0.2413, -0.0006, 0.0178 } },
    { "gm_u01_r_forearm02_i", "rest", 0, { -0.7413, -0.0368, -0.0332, 0.6693 }, { 0.2384, -0.0107, -0.0176 }, { 0.2440, -0.0108, -0.0196 } },
    { "gm_u01_r_forearm02_cf", "rest", 0, { -0.2219, 0.0226, 0.0986, 0.9698 }, { 0.2387, 0.0287, -0.0032 }, { 0.2446, 0.0233, -0.0081 } },
    { "gm_u01_r_forearm02_cb", "rest", 0, { 0.9996, 0.0044, 0.0001, -0.0295 }, { 0.2380, -0.0342, 0.0024 }, { 0.2435, -0.0307, -0.0019 } },
}
local ARM = { -- the arm at rest: turns of collarbone and upper arm, and how far along each bone the next one starts (metres)
    clavicle = { 0.1234, 0.7157, -0.2486, 0.6408 }, upper = { -0.0021, 0.3259, 0.1480, 0.9338 }, shoulder = { 0.1661, 0, 0 }, elbow = { 0.2995, 0, 0 }, wrist = { 0.2588, 0, 0 } }
-- The Hogwarts casts whose chest turns least (v0.7 had heavy cast 3, where it turns 142 degrees: far too much for an arm alone).
-- LEAD: the arm first eases into the clip's opening pose. SWING: when the spell leaves the wand (Hogwarts' own mark + LEAD). TAIL: how long the swing goes on after that.
local LEAD = 0.12
local SWING = { cast_1 = 0.300 + LEAD, cast_2 = 0.200 + LEAD, cast_3 = 0.200 + LEAD, cast_avada = 0.436 + LEAD, cast_accio = 0.267 + LEAD }
local TAIL = { cast_accio = 1.1 }
local Pose = (vise :: any).anim and (vise :: any).anim.pose
local Load = { state = CFG.clips and "ask" or "off", at = 0 }
local Hold = {} -- the click that is held; filled in below
local Arm = { clip = nil, w = 0, seen = {} } -- ped, clip, t, loop, from, blend; w: how much of the arm is ours, 0..1
function Load.unpack(c) -- the turns of one movement, from its text: when it is first needed, or one a frame after the start
    if c.v then return c end
    local v = table.create(c.n * #BONES * 4, 0)
    for i = 1, c.n * #BONES * 4 do local x = tonumber(string.sub(c.q, i * 4 - 3, i * 4), 16); v[i] = (x >= 32768 and x - 65536 or x) / 32767 end
    c.v = v
    if c.chest ~= "" then c.t = table.create(c.n * 4, 0); for i = 1, c.n * 4 do local x = tonumber(string.sub(c.chest, i * 4 - 3, i * 4), 16); c.t[i] = (x >= 32768 and x - 65536 or x) / 32767 end end
    return c
end
function Load.next() for _, c in pairs(CLIPS) do if not c.v then Load.unpack(c); return end end; Load.next = nil end
local function poseOff(why) -- the game's own arm from here on; the wand is fitted to the flashlight again
    Load.state = "failed"; log("arm poses off: " .. why .. ". The game's flashlight arm is used")
    if Pose and Arm.ped then pcall(Pose.clear_all) end
    Arm = { clip = nil, w = 0, seen = Arm.seen }
end
local function loadTick()
    if Load.state ~= "ask" or now() < Load.at then return end
    Load.at = now() + 0.5; Load.t = Load.t or now()
    local ok, yes = pcall(function() return Pose.is_available() end)
    if ok and yes then Load.state = "ready"; log("arm poses ready: " .. #BONES .. " right-arm bones, no animation task"); Load.warm = true
    elseif now() - Load.t > 20 then poseOff("VISE's pose service is not there") end
end
local function mix(a, b, k) -- quaternion lists, short way round
    local o = table.create(#a, 0)
    for i = 1, #a, 4 do
        local s = a[i] * b[i] + a[i + 1] * b[i + 1] + a[i + 2] * b[i + 2] + a[i + 3] * b[i + 3] < 0 and -k or k
        local x, y, z, w = a[i] * (1 - k) + b[i] * s, a[i + 1] * (1 - k) + b[i + 1] * s, a[i + 2] * (1 - k) + b[i + 2] * s, a[i + 3] * (1 - k) + b[i + 3] * s
        local l = math.sqrt(x * x + y * y + z * z + w * w)
        o[i], o[i + 1], o[i + 2], o[i + 3] = x / l, y / l, z / l, w / l
    end
    return o
end
local function sample(clip, t, loop)
    local c, m = Load.unpack(CLIPS[clip]), #BONES * 4
    local f = 0
    if c.n > 1 then f = (loop and t % c.len or math.min(t, c.len)) / c.len * (c.n - 1) end
    local i = math.min(math.floor(f), math.max(c.n - 2, 0))
    local a = table.move(c.v, i * m + 1, (i + 1) * m, 1, table.create(m, 0))
    if c.n == 1 then return a end
    return mix(a, table.move(c.v, (i + 1) * m + 1, (i + 2) * m, 1, table.create(m, 0)), f - i)
end
-- the quick release of Depulso and Stupefy (Four.fire): the spell leaves after a.fire seconds. The clip runs faster up to Hogwarts' mark, then eases back to its own pace; every other cast is as it was
function Load.mark(a) return a.fire or SWING[a.clip] end
function Load.clipAt(a, age) -- s into the clip, age s after the click
    local m = SWING[a.clip]; if not m then return age elseif not a.fire then return math.max(0, age - LEAD) end
    m -= LEAD; local lead = 0.05; local rate = m / (a.fire - lead); if age <= a.fire then return math.max(0, age - lead) * rate end
    local past = age - a.fire; return m + past + (rate - 1) * 0.1 * (1 - math.exp(-past / 0.1))
end
local function arm(ped, clip, blend, loop, again, fire)
    if Load.state ~= "ready" or (Arm.clip == clip and Arm.ped == ped and not Arm.stopping and not again) then return end
    local same = Arm.ped == ped and Arm.w > 0
    Arm = { ped = ped, clip = clip, t = now(), last = Arm.last, loop = loop, blend = blend, from = same and Arm.now or nil, now = same and Arm.now or nil, w = same and Arm.w or 0, seen = Arm.seen,
        have = Arm.ped == ped and Arm.have or nil, male = Arm.male, dir = Arm.ped == ped and Arm.dir or nil, sk = same and Arm.sk or 0, noHelp = Arm.ped == ped and Arm.noHelp or nil, at = Arm.at, atUntil = Arm.atUntil, fire = fire }
end
-- ---- where the arm points ----
local Cam = {} -- p, f, at: once per tick
local function camTick()
    local rx, _, rz = call("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2) -- radians
    local x, y, z = call("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
    if Menu.riding() then -- the broom has a camera of its own: what is drawn has to fit that one
        local a, _, c = call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2); local p, q, w = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        if type(a) == "number" and type(p) == "number" and type(x) == "number" and (p - x) ^ 2 + (q - y) ^ 2 + (w - z) ^ 2 < 2500 then rx, rz, x, y, z = a, c, p, q, w end
    end
    if type(rx) ~= "number" or type(x) ~= "number" then Cam.f = nil; return end
    Cam.p = { x, y, z }; Cam.yaw = rz; Cam.f = { -math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx) }
end
local function bonePoint(ped, name, x, y, z)
    local a, b, c = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", ped, J(name), x or 0, y or 0, z or 0)
    return a and { a, b, c } or nil
end
local function boneAxes(ped, name) -- its place and three axes in the world
    local o = bonePoint(ped, name); if not o then return nil end
    local f = { o }
    for i = 1, 3 do
        local p = bonePoint(ped, name, i == 1 and 1 or 0, i == 2 and 1 or 0, i == 3 and 1 or 0); local u = p and unit({ p[1] - o[1], p[2] - o[2], p[3] - o[3] })
        if not u then return nil end
        f[i + 1] = u
    end
    return f
end
local function aimLine(ped) -- from the shoulder to what the crosshair is on, kept within reach of the arm; world direction
    if not Cam.f then return nil end
    local s, h = bonePoint(ped, "SKEL_R_UpperArm"), call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    if not s or not h then return nil end
    local at = Arm.at; if at and now() > (Arm.atUntil or 0) then at = nil end
    if not at then at = { Cam.p[1] + Cam.f[1] * 25, Cam.p[2] + Cam.f[2] * 25, Cam.p[3] + Cam.f[3] * 25 } end
    local d = unit({ at[1] - s[1], at[2] - s[2], at[3] - s[3] }); if not d then return nil end
    local yaw = (math.atan2(-d[1], d[2]) - h + math.pi) % (2 * math.pi) - math.pi -- 0 is straight ahead of the body
    local up = math.asin(math.clamp(d[3], -1, 1))
    if math.abs(yaw) > math.rad(120) then yaw = 0 end -- the camera looks at your face: point ahead
    if Own.ride.on then yaw, up = Own.ride.limit(yaw, up); yaw += h else yaw = math.clamp(yaw, -math.rad(CFG.lookSide), math.rad(CFG.lookSide)) + h; up = math.clamp(up, -math.rad(CFG.lookUp), math.rad(CFG.lookUp)) end
    return { -math.sin(yaw) * math.cos(up), math.cos(yaw) * math.cos(up), math.sin(up) }
end
local function steer(ped, q, k, dt) -- turns the upper arm so shoulder and wand tip are in line with the aim; q is the list of turns
    if k <= 0 then return q end
    local want, chest = aimLine(ped), boneAxes(ped, "SKEL_Spine6")
    if not want or not chest then return q end
    local d = Arm.dir or want; local m = 1 - math.exp(-dt / 0.08); d = unit({ d[1] + (want[1] - d[1]) * m, d[2] + (want[2] - d[2]) * m, d[3] + (want[3] - d[3]) * m }) or want; Arm.dir = d
    local l = { d[1] * chest[2][1] + d[2] * chest[2][2] + d[3] * chest[2][3], d[1] * chest[3][1] + d[2] * chest[3][2] + d[3] * chest[3][3], d[1] * chest[4][1] + d[2] * chest[4][2] + d[3] * chest[4][3] }
    local c, u, f, h = { q[1], q[2], q[3], q[4] }, { q[5], q[6], q[7], q[8] }, { q[9], q[10], q[11], q[12] }, { q[13], q[14], q[15], q[16] }
    local g = CFG.grip; local tip = {}; for i = 1, 3 do tip[i] = g.offset[i] + g.axes[1][i] * CFG.tip end
    local v = qrot(h, tip); v = qrot(f, { v[1] + ARM.wrist[1], v[2], v[3] }); v[1] += ARM.elbow[1]
    local cu = qmul(c, u); local have = unit(qrot(cu, v)); if not have then return q end
    local n = qmul(qinv(c), qmul(qpart(qbetween(have, unit(l) or have), k), cu))
    q[5], q[6], q[7], q[8] = n[1], n[2], n[3], n[4]
    return q
end
-- ---- sleeve and twist bones: the game sets these for its own flashlight arm, so they have to be moved along with ours ----
local function helperRows(ped, q, rows)
    if not CFG.helpers or Arm.noHelp then return end
    if not Arm.have then
        Arm.have = {}; Arm.male = call("PED::IS_PED_MALE", "h,i32->b", ped, 0) ~= false; local n = 0
        for i, r in ipairs(HELPERS) do
            local k = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, J(r[1])); Arm.have[i] = k ~= nil and k >= 0; if Arm.have[i] then n += 1 end
        end
        if not Arm.seen.helpers then Arm.seen.helpers = true; log(string.format("sleeve and twist bones on this character: %d of %d", n, #HELPERS)) end
    end
    local u, h = { q[5], q[6], q[7], q[8] }, { q[13], q[14], q[15], q[16] }
    local tw = qtwist(qmul(qinv(ARM.upper), u)); local hand = qtwist(h)
    local swing = qmul(qmul(u, qinv(tw)), qinv(ARM.upper)) -- where the upper arm went from rest, in the collarbone's axes, without its twist
    for i, r in ipairs(HELPERS) do
        if Arm.have[i] then
            local t, p, how, k = r[4], Arm.male and r[5] or r[6], r[2], r[3]
            if how == "orbit" then
                local o = qpart(swing, k); local v = qrot(o, { p[1] - ARM.shoulder[1], p[2], p[3] })
                t = qmul(o, t); p = { v[1] + ARM.shoulder[1], v[2], v[3] }
            elseif how == "untwist" then t = qpart(qinv(tw), k)
            elseif how == "twist" then t = qpart(hand, k) end
            rows[r[1]] = { rot = { x = t[1], y = t[2], z = t[3], w = t[4] }, pos = how == "orbit" and { x = p[1], y = p[2], z = p[3] } or nil }
        end
    end
end
-- ---- a share of Hogwarts' chest turn, on the spine above the hips only; the head gives most of it back ----
local Body = { w = 0 } -- W: turns of spine and neck when the cast began, seen from the body's heading
local SPINE = { "SKEL_Spine2", "SKEL_Spine3", "SKEL_Spine4", "SKEL_Spine5" }
local function axesTurn(f, h) -- three axes in the world -> a turn, seen from heading h
    local c, s = math.cos(-h), math.sin(-h); local m = {}
    for i = 1, 3 do local v = f[i + 1]; m[i] = { v[1] * c - v[2] * s, v[1] * s + v[2] * c, v[3] } end
    local a, b, d = m[1], m[2], m[3]; local w = math.sqrt(math.max(0, 1 + a[1] + b[2] + d[3])) / 2; local q
    if w > 0.1 then q = { (b[3] - d[2]) / (4 * w), (d[1] - a[3]) / (4 * w), (a[2] - b[1]) / (4 * w), w }
    elseif a[1] > b[2] and a[1] > d[3] then local k = math.sqrt(math.max(1e-9, 1 + a[1] - b[2] - d[3])) * 2; q = { k / 4, (b[1] + a[2]) / k, (d[1] + a[3]) / k, (b[3] - d[2]) / k }
    elseif b[2] > d[3] then local k = math.sqrt(math.max(1e-9, 1 + b[2] - a[1] - d[3])) * 2; q = { (b[1] + a[2]) / k, k / 4, (d[2] + b[3]) / k, (d[1] - a[3]) / k }
    else local k = math.sqrt(math.max(1e-9, 1 + d[3] - a[1] - b[2])) * 2; q = { (d[1] + a[3]) / k, (d[2] + b[3]) / k, k / 4, (a[2] - b[1]) / k } end
    local l = math.sqrt(q[1] ^ 2 + q[2] ^ 2 + q[3] ^ 2 + q[4] ^ 2); return { q[1] / l, q[2] / l, q[3] / l, q[4] / l }
end
local function readSpine(ped)
    local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped); if not h then return nil end
    local W = {}
    for _, n in ipairs({ "SKEL_Spine1", "SKEL_Spine2", "SKEL_Spine3", "SKEL_Spine4", "SKEL_Spine5", "SKEL_Spine6", "SKEL_Neck0" }) do
        local f = boneAxes(ped, n); if not f then return nil end
        W[n] = axesTurn(f, h)
    end
    return W
end
local function angle(a, b) return math.deg(2 * math.acos(math.clamp(math.abs(a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4]), 0, 1))) end
local function bodyGone(ped)
    if Body.on then pcall(Pose.clear_all) end -- everything this script has set, and nothing of any other mod; the arm is written again in the same frame
    Body.on, Body.W, Body.w, Body.t = nil, nil, 0, nil
end
local function bodyTurn(ped, t, dt, rows) -- adds the spine rows; returns how far the chest is turned, in its own axes
    local fire = Load.mark(Arm); local age = t - Arm.t
    local want = fire and CFG.body > 0 and not Body.off and not Arm.stopping and age < fire + 0.3
    if want and not Body.W then Body.W = readSpine(ped); if not Body.W then Body.off = true; log("the spine cannot be read: arm only") end end
    if not Body.W then return nil end
    Body.w = math.clamp(Body.w + (want and dt / 0.2 or -dt / 0.3), 0, 1)
    if Body.w <= 0 then bodyGone(ped); return nil end
    local c = Load.unpack(CLIPS[Arm.clip])
    if c.t then -- Hogwarts' chest at this moment
        local f = math.clamp(Load.clipAt(Arm, age) / c.len, 0, 1) * (c.n - 1); local i = math.min(math.floor(f), c.n - 2)
        Body.q = mix(table.move(c.t, i * 4 + 1, i * 4 + 4, 1, {}), table.move(c.t, i * 4 + 5, i * 4 + 8, 1, {}), f - i)
    end
    if not Body.q then return nil end
    local full = 2 * math.acos(math.clamp(math.abs(Body.q[4]), 0, 1)); local share = math.min(CFG.body, math.rad(CFG.bodyMost) / math.max(full, 1e-4))
    if Body.shown then share = Body.shown + math.clamp(share - Body.shown, -dt * 2, dt * 2) end; Body.shown = share
    local k = Body.w * Body.w * (3 - 2 * Body.w) * share
    local W, last = Body.W, { 0, 0, 0, 1 }; local D = qpart(Body.q, k)
    local before = W.SKEL_Spine1
    for i, n in ipairs(SPINE) do
        local d = qpart(D, i / #SPINE); local r = qmul(qmul(qinv(before), qinv(last)), qmul(d, W[n])); before, last = W[n], d
        rows[string.lower(n)] = { rot = { x = r[1], y = r[2], z = r[3], w = r[4] } }
    end
    local n = qmul(qmul(qinv(W.SKEL_Spine6), qinv(D)), qmul(qpart(D, 0.25), W.SKEL_Neck0)); rows.skel_neck0 = { rot = { x = n[1], y = n[2], z = n[3], w = n[4] } }
    Body.on = true
    if not Body.checked and Body.w >= 1 and Body.D and age > fire + 0.15 then -- once: is the chest where it was put? If the game turns it as well, leave it alone
        Body.checked = true; local R = readSpine(ped)
        if R then
            local off = angle(qmul(qinv(R.SKEL_Spine1), R.SKEL_Spine6), qmul(qinv(W.SKEL_Spine1), qmul(Body.D, W.SKEL_Spine6)))
            log(string.format("chest turned %.0f degrees with the cast, %.0f degrees from where the script put it", angle(Body.D, { 0, 0, 0, 1 }), off))
            if off > 8 then Body.off = true; log("the chest does not follow: arm only from here on") end
        end
    end
    Body.D = D
    return qmul(qmul(qinv(W.SKEL_Spine6), D), W.SKEL_Spine6)
end
local function armStop() if Arm.clip then Arm.stopping = true end end -- fades out over 0.3 s in armTick
local function armTick(ped)
    local t = now(); local dt = math.clamp(t - (Arm.last or t), 0, 0.1); Arm.last = t
    if not Arm.clip then return end
    if Arm.ped ~= ped or Load.state ~= "ready" then
        pcall(Pose.clear_all); Body.on = nil
        Arm = { clip = nil, w = 0, seen = Arm.seen, last = t }; return
    end
    Arm.w = math.clamp(Arm.w + (Arm.stopping and -dt / 0.3 or dt / 0.15), 0, 1)
    if Arm.stopping and Arm.w <= 0 then
        pcall(Pose.clear_all); Body.on = nil; Arm = { clip = nil, w = 0, seen = Arm.seen, last = t }; log("arm handed back to the game"); return
    end
    if Arm.w <= 0 then return end
    local cast = Load.mark(Arm)
    local q = sample(Arm.clip, Load.clipAt(Arm, t - Arm.t), Arm.loop)
    local k = math.clamp((t - Arm.t) / Arm.blend, 0, 1)
    if Arm.from and k < 1 then q = mix(Arm.from, q, k * k * (3 - 2 * k)) end
    local rows = {}
    local turned = bodyTurn(ped, t, dt, rows)
    -- one share for pointing, kept from clip to clip: the swing runs into the point instead of jumping to it
    local point = Arm.clip == "wand_point" or cast and t - Arm.t > cast - 0.15 and (Arm.clip ~= "cast_accio" or t - Arm.t < cast + 0.1)
    Arm.sk = math.clamp((Arm.sk or 0) + (point and dt / 0.2 or -dt / 0.25), 0, 1)
    if Arm.sk <= 0 then Arm.dir = nil end
    Arm.now = table.clone(q)
    if turned then -- the chest turned under the arm: turn the upper arm back, so the hand still goes where Hogwarts has it
        local c, u = { q[1], q[2], q[3], q[4] }, { q[5], q[6], q[7], q[8] }; local n = qmul(qmul(qinv(c), qinv(turned)), qmul(c, u)); q[5], q[6], q[7], q[8] = n[1], n[2], n[3], n[4]
    end
    q = steer(ped, q, Arm.sk * Arm.sk * (3 - 2 * Arm.sk), dt)
    if not turned then Arm.now = q end
    helperRows(ped, q, rows)
    for i, b in ipairs(BONES) do rows[b] = { rot = { x = q[i * 4 - 3], y = q[i * 4 - 2], z = q[i * 4 - 1], w = q[i * 4] } } end
    local ok, yes, why = pcall(Pose.set_many, ped, rows, { weight = Arm.w, ttl = 600 }) -- lets go by itself if this script ever stops
    if (not ok or yes ~= true) and turned then Body.off = true; bodyGone(ped); log("the spine was refused (" .. tostring(ok and why or yes) .. "): arm only from here on"); return end
    if (not ok or yes ~= true) and Arm.have and not Arm.noHelp then Arm.noHelp = true; log("the sleeve bones were refused (" .. tostring(ok and why or yes) .. "): arm only from here on"); return end
    if not ok or yes ~= true then
        poseOff(tostring(ok and why or yes)); fit = nil
        if P.h then P.on, P.step = nil, nil end
        return
    end
    if not Arm.seen[Arm.clip] then Arm.seen[Arm.clip] = true; log("arm pose plays: " .. Arm.clip) end
end
local function armGone() -- at once
    if Arm.clip and Pose then pcall(Pose.clear_all) end
    Body.on = nil
    Arm = { clip = nil, w = 0, seen = Arm.seen, last = Arm.last }
end
-- Safety: if you push to walk for 0.7 s and do not move while the arm is ours, let go of the arm until the wand is drawn again.
local Move = {}
local function moveTick(ped)
    if Move.off then
        local x, y = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if x and now() - Move.offAt > 1.5 and (x - Move.x) ^ 2 + (y - Move.y) ^ 2 > 0.25 then Move.off = nil; log("you walk again: the arm is back") end
    end
    if not Arm.clip or Arm.stopping or Move.off or Own.ride.on then Move.t = nil; return end
    local x = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, 0x4D8FB4C1) or 0
    local y = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, 0xFDA83190) or 0
    local px, py = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not px or x * x + y * y < 0.36 then Move.t = nil; return end
    if not Move.t then Move.t, Move.x, Move.y = now(), px, py; return end
    if (px - Move.x) ^ 2 + (py - Move.y) ^ 2 > 0.04 then
        if not Move.seen then Move.seen = true; log("walking works with the wand out") end
        Move.t, Move.x, Move.y = now(), px, py
    elseif now() - Move.t > 1.5 then Move.off = true; Move.offAt = now(); armStop(); log("you pushed to move but stood still, so the arm was let go") end
end
local function armWant(ped) -- Hogwarts' timing: 0.4 s draw, the hold takes over 0.1 s before its end and blends in over 0.35 s
    if Load.state ~= "ready" or Move.off then return end
    local aim = Own.aiming()
    if Arm.ped ~= ped or not Arm.clip or Arm.stopping then arm(ped, Own.ride.on and "wand_point" or "wand_draw", Own.ride.on and 0.3 or 0.1, Own.ride.on == true)
    elseif Arm.clip == "wand_draw" and now() - Arm.t < 0.3 then return
    elseif SWING[Arm.clip] and now() - Arm.t < Load.mark(Arm) + (TAIL[Arm.clip] or 0.4) then return -- let the swing end in its point
    elseif aim or Hold.arm() then arm(ped, "wand_point", 0.25, true)
    else arm(ped, "wand_hold", 0.45, true) end
end
local function boneFrame(ped)
    local f = {}
    for i, o in ipairs({ { 0, 0, 0 }, { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }) do
        local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", ped, J("SKEL_R_Hand"), o[1], o[2], o[3])
        if not x then return nil end
        f[i] = { x, y, z }
    end
    for i = 2, 4 do
        f[i] = sub(f[i], f[1]); local l = size(f[i])
        if l < 0.5 or l > 1.5 then return nil end
        f[i] = { f[i][1] / l, f[i][2] / l, f[i][3] / l }
    end
    return f
end
local function fix(ped, torch) -- true once it sits in the hand
    if P.on == ped then return true end
    local step = P.step
    if not step then
        if fit and fit.ped == ped then P.way = fit.way; pinFit(ped, fit.way); show(); P.step = "check"; return false end
        fit = nil
        local bone
        for _, n in ipairs(CFG.bones) do
            local i = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, J(n))
            if i and i >= 0 then bone = i; log("hand bone " .. n .. " = " .. i); break end
        end
        if not bone then return giveUp("the hand bone was not found") end
        P.bone = bone
        if Load.state == "ready" then -- Hogwarts' grip is known in the hand's own axes, so nothing has to be measured
            local g, m = CFG.grip, {}
            local s = CFG.reverse and -1 or 1
            for i = 1, 3 do local k = i < 3 and s or 1; m[i] = { g.axes[i][1] * k, g.axes[i][2] * k, g.axes[i][3] * k } end
            local o = {}
            for i = 1, 3 do o[i] = g.offset[i] + m[1][i] * CFG.nudge[1] + m[2][i] * CFG.nudge[2] + m[3][i] * CFG.nudge[3] end
            fit = { ped = ped, bone = bone, off = o, m = m, hogwarts = true }
            P.way = 1; P.best = nil; pinFit(ped, 1); show(); P.step = "check"
            return false
        end
        pin(ped, bone, { 0, 0, 0 }, 0, 0, 0); show(); P.step = "measure"
        return false
    end
    if now() - P.pinAt < 0.2 then return false end
    if not onHand(ped) then
        P.pins = (P.pins or 0) + 1
        if P.pins >= 3 then return giveUp("the wand would not stay in the hand") end
        fit = nil; P.step = nil
        return false
    end
    local me, t = frame(P.h), nil
    if fit and fit.hogwarts then -- where the wand should be, from the hand itself
        local h = boneFrame(ped)
        if h then
            local function out(v) return { h[2][1] * v[1] + h[3][1] * v[2] + h[4][1] * v[3], h[2][2] * v[1] + h[3][2] * v[2] + h[4][2] * v[3], h[2][3] * v[1] + h[3][3] * v[2] + h[4][3] * v[3] } end
            local o = out(fit.off)
            t = { { h[1][1] + o[1], h[1][2] + o[2], h[1][3] + o[3] }, out(fit.m[1]), out(fit.m[2]), out(fit.m[3]) }
        end
    else t = frame(torch) end
    if not me or not t then
        if now() - P.pinAt > 3 then return giveUp("the hand could not be measured") end
        return false
    end
    if step == "measure" then
        local s = CFG.reverse and -1 or 1 -- half a turn about the wand's own up
        local n = CFG.nudge
        local at = {}
        for i = 1, 3 do at[i] = t[1][i] + s * t[2][i] * n[1] + s * t[3][i] * n[2] + t[4][i] * n[3] end
        local function turned(v) return { v[1] * s, v[2] * s, v[3] * s } end
        fit = { ped = ped, bone = P.bone, off = inside(me, sub(at, me[1])), m = { inside(me, turned(t[2])), inside(me, turned(t[3])), inside(me, t[4]) } }
        log(string.format("flashlight sits %.3f %.3f %.3f m from the hand bone", fit.off[1], fit.off[2], fit.off[3]))
        P.way = 1; P.best = nil; pinFit(ped, 1); P.step = "check"
        return false
    end
    local s = CFG.reverse and not fit.hogwarts and -1 or 1
    local off = math.deg(math.acos(math.clamp(math.min(dot(me[2], t[2]) * s, dot(me[4], t[4])), -1, 1)))
    local cm = size(sub(me[1], t[1])) * 100
    log(string.format("lined up with %s (%s): %.1f cm and %.0f degrees off", fit.hogwarts and "Hogwarts' grip" or "the flashlight", READ[P.way][1], cm, off))
    if fit.way == nil and off > 12 then
        if not P.best or off < P.best.off then P.best = { off = off, way = P.way } end
        if READ[P.way + 1] then P.way += 1; pinFit(ped, P.way); return false end
        if P.way ~= P.best.way then P.way = P.best.way; pinFit(ped, P.way) end
        log("WARNING: no way of reading the turn fits; using the nearest")
    end
    fit.way = P.way; P.on = ped; P.proofAt = now() + 1
    log("wand in hand, fixed to the hand")
    return true
end
local function propTick(ped, torch) -- true while the wand is in the hand
    if P.phase == "failed" then return false end
    if P.h and not exists(P.h) then log("the game removed the wand; making it again"); P.h, P.on, P.step, P.pins, P.best, P.proofAt = nil, nil, nil, nil, nil, nil; P.phase = "idle" end
    if P.h then return fix(ped, torch) end
    if P.phase == "idle" then P.phase = "load"; P.t = now() end
    if P.phase == "load" then
        if call("STREAMING::HAS_MODEL_LOADED", "u64->b", MODEL) then
            local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
            if not x then return false end
            P.x, P.y, P.z = x, y, z - 8 -- made out of sight, then found there
            call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", MODEL, P.x, P.y, P.z, false)
            P.phase = "find"; P.t = now()
        else
            call("STREAMING::REQUEST_MODEL", "u64,i32->", MODEL, 0)
            if now() - P.t > 8 then
                P.phase = "failed"
                log("known to the game: " .. tostring(call("STREAMING::IS_MODEL_VALID", "u64->b", MODEL)))
                tell("the wand did not load, so you see the flashlight")
            end
        end
    elseif P.phase == "find" then
        local o = findProp()
        if exists(o) then
            P.h = o; P.phase = "ready"
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", o, true, true)
            call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", o, false, false, false)
            return fix(ped, torch)
        elseif now() - P.t > 5 then P.phase = "failed"; log("the wand model was made but not found"); tell("the wand did not load, so you see the flashlight") end
    end
    return false
end

local STUMBLE = { 0.0, 0.43, 0.9, 1.44, 2.0, 2.57, 3.09, 3.55, 3.9, 4.12, 4.17, 4.17, 4.17, 4.17, 4.17, 4.17, 4.17, 4.17, 4.17, 4.17, 4.17 } -- metres backwards, every 0.2 s: the way the Hogwarts clip travels
-- ---- spells and sounds ----
local SPELLS = { -- range in metres
    { name = "Levioso", id = "levioso", range = CFG.far },
    { name = "Accio", id = "accio", range = CFG.far, swing = "cast_accio" },
    { name = "Incendio", id = "incendio", range = 10 }, -- 7 up to v0.17; Hogwarts' flame is 5 m long, measured from the wand
    { name = "Avada Kedavra", id = "avada", range = 40, swing = "cast_avada", breaks = true }, -- also takes someone another spell holds
}
local Spell = { n = 1, swing = 0 }
local Click = { seen = {} }
local Safe = { n = {}, at = {} }
function Safe.run(what, f, ...) -- one part of the tick: a fault in it is logged once and ends what it was doing, the wand goes on
    local ok, e = pcall(f, ...); if ok then return true, e end
    if now() - (Safe.at[what] or -99) > 30 then Safe.n[what] = 0 end; Safe.at[what] = now(); Safe.n[what] += 1
    if Safe.n[what] == 1 then log("FAULT in " .. what .. ": " .. tostring(e) .. "; only this ends, the wand goes on") end
    if Safe.n[what] >= 60 then error(what .. " keeps failing: " .. tostring(e), 0) end -- then something is really wrong: off, as before
    return false
end
local function part(what, f, ...) -- swing, sound and target each on their own: one failing leaves the others
    local r = table.pack(pcall(f, ...))
    if r[1] then return table.unpack(r, 2, r.n) end
    log("the " .. what .. " failed: " .. tostring(r[2])); return nil
end
local Snd = { queue = {}, live = {}, fails = 0 }
local function play(file, at, volume) -- at the place it comes from, heard from the camera
    if not CFG.sounds or now() < (Snd.rest or 0) or not at then return nil end
    if not vise.audio or not vise.audio.play_at then
        if not Snd.told then Snd.told = true; log("no sound: this VISE has no play_at") end
        return nil
    end
    if Cam.f then pcall(vise.audio.listener, Cam.p[1], Cam.p[2], Cam.p[3], Cam.yaw) end
    local ok, id = pcall(vise.audio.play_at, "wand_sounds/" .. file .. ".wav", at[1], at[2], at[3], { near = 5, far = 45, volume = CFG.volume * (volume or 1) * (Snd.loud and Snd.loud[file] or 1) })
    did("sound " .. file)
    if ok and id then
        if not Snd.ok then Snd.ok = true; log("sounds play (" .. file .. ")") end
        Snd.fails = 0; return id
    end
    Snd.fails += 1; log("sound did not play: wand_sounds/" .. file .. ".wav (" .. tostring(id) .. ")")
    if Snd.fails == 4 then Snd.fails = 0; Snd.rest = now() + 15; say("the spell sounds do not play") end
    return nil
end
local function stopSound(id) if id and vise.audio and vise.audio.stop then pcall(vise.audio.stop, id) end end
local function tipPoint(ped)
    if exists(P.h) then local x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", P.h, CFG.tip, 0, 0); if x then return { x, y, z } end end
    return bonePoint(ped, "SKEL_R_Hand")
end
local function soundTick()
    if Cam.f and vise.audio and vise.audio.listener and (#Snd.live > 0 or #Snd.queue > 0) then pcall(vise.audio.listener, Cam.p[1], Cam.p[2], Cam.p[3], Cam.yaw) end
    for i = #Snd.live, 1, -1 do if now() >= Snd.live[i].till then table.remove(Snd.live, i) end end
    for i = #Snd.queue, 1, -1 do
        local s = Snd.queue[i]
        if now() >= s.at then
            table.remove(Snd.queue, i)
            local id = play(s.file, s.voice and bonePoint(s.ped, "SKEL_Head") or tipPoint(s.ped))
            if id then table.insert(Snd.live, { id = id, till = now() + 4.5 }) end
        end
    end
end
local function setSpell(n) Spell.n = n; log(SPELLS[n].name) end

-- ---- who is hit: one search per click ----
local function unfit(p, me)
    if not exists(p) then return "gone" end
    if p == me or call("PED::IS_PED_A_PLAYER", "h->b", p) then return "a player" end
    if call("PED::IS_PED_HUMAN", "h->b", p) ~= true then return "not human" end
    if call("ENTITY::IS_ENTITY_DEAD", "h->b", p) or call("PED::IS_PED_FATALLY_INJURED", "h->b", p) then return "dead" end
    if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", p) ~= false then return "belongs to a mission, a companion or a script" end
    if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) == true then return "in a vehicle" end
    if call("PED::IS_PED_RAGDOLL", "h->b", p) or call("PED::IS_PED_SWIMMING", "h->b", p) then return "already down or swimming" end
    if call("ENTITY::IS_ENTITY_ATTACHED", "h->b", p) then local to = call("ENTITY::GET_ENTITY_ATTACHED_TO", "h->h", p); if not to or not exists(to) or call("ENTITY::IS_ENTITY_A_PED", "h->b", to) ~= false or call("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", to) ~= false then return "attached to a person or a vehicle" end end
    return nil
end
local function chest(p) local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true); return x and { x, y, z + 0.3 } or nil end
local Fx = {} -- everyone a spell is working on
local Ray = { ALL = 1 + 2 + 4 + 8 + 16, hit = buffer.create(16), pos = buffer.create(16), nor = buffer.create(16), ent = buffer.create(16) } -- 1 world, 2 vehicles, 4 and 8 people, 16 objects (read in the game's code)
function Ray.cast(skip, a, b, flags) -- answers at once: hit something or not, and what
    local id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", a[1], a[2], a[3], b[1], b[2], b[3], flags, skip, 4)
    if not id then return nil end
    buffer.fill(Ray.hit, 0, 0); buffer.fill(Ray.ent, 0, 0)
    call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,i32->i32", id, Ray.hit, Ray.pos, Ray.nor, Ray.ent, 0)
    if buffer.readu8(Ray.hit, 0) == 0 then return false end
    local e = buffer.readstring(Ray.ent, 0, 16); return true, vise.native.handle_valid(e) and e or nil
end
function Ray.clear(me, a, b) return Ray.cast(me, a, b, 1 + 2 + 16) == false end -- no wall, car or object between
local People = {} -- the game's own list of who is near you, at most 64
function People.near(me)
    local r = {}; local out = buffer.create(16)
    call("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", me, out, -1)
    local at = buffer.readu32(out, 0) + buffer.readu32(out, 4) * 4294967296; if at < 65536 then return r end
    local head = vise.memory.read(at, 0x28); if not head or buffer.readu32(head, 0x10) ~= 16 then return r end
    local n = math.min(buffer.readu32(head, 8), 64); local refs = n > 0 and vise.memory.read(at + 0x28, n * 16)
    if refs then for i = 0, n - 1 do local p = buffer.readstring(refs, i * 16, 16); if vise.native.handle_valid(p) then table.insert(r, p) end end end
    return r
end
local CAR = { rider = {} } -- filled in below, with the vehicles
local D = nil -- while the flashlight is out: ped, hidden, hideAt, casts, castAt, down, light, noTorchAt
local function findTarget(me, aim, spell, quiet) -- also gives why the one under the crosshair is refused
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true); local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", me)
    if not x or not h then return nil end
    aim = aim and Cam.f ~= nil
    local o, f = { x, y, z }, { -math.sin(h), math.cos(h), 0 }
    if aim then -- start level with you, not at the camera behind you
        local ahead = math.max(0, (x - Cam.p[1]) * Cam.f[1] + (y - Cam.p[2]) * Cam.f[2] + (z - Cam.p[3]) * Cam.f[3])
        f = Cam.f; o = { Cam.p[1] + f[1] * ahead, Cam.p[2] + f[2] * ahead, Cam.p[3] + f[3] * ahead }
    end
    local best, score, dist, near, why, seen = nil, 1e9, 0, 0, {}, {}
    local function consider(p, hit, car) -- hit: a ray through the crosshair met this person, so nothing is in between
        if p == me or not vise.native.handle_valid(p) or (seen[p] and not hit) then return end
        local c = exists(p) and chest(p) or nil; if not c then return end
        if not seen[p] then near += 1; seen[p] = true end
        local v = { c[1] - o[1], c[2] - o[2], c[3] - o[3] }; local along = v[1] * f[1] + v[2] * f[2] + v[3] * f[3]; local len = size(v); local away = size(sub(c, { x, y, z }))
        local s = hit and hit - 1 or nil -- beside the crosshair a person goes before a vehicle
        if not s and aim then local beside = math.sqrt(math.max(0, len * len - along * along)); if beside <= math.max(CFG.miss, along * 0.055) then s = beside * 4 + along * 0.1 end
        elseif not s and len > 0.3 and math.abs(v[3]) < 3 and (v[1] * f[1] + v[2] * f[2]) / math.max(0.01, math.sqrt(v[1] * v[1] + v[2] * v[2])) >= CFG.cone then s = len end
        local no
        if away > spell.range + (car and 2 or 0) then no = "too far away"
        elseif not s or (along <= 0 and not hit) then no = aim and "beside the crosshair" or "not in front of you"
        else
            if car then no = CAR.unfit(p, me, spell.id) else no = unfit(p, me); if no and CAR.lies and CAR.lies(p, no, spell.id) then no = nil end; no = no or (Fx[p] and not (spell.breaks and Fx[p].kind ~= "avada" or spell.id == "accio" and Fx[p].kind == "levioso" or Fx[p].kind == "glacius") and "still under a spell") or nil end
            if not no and s < score then
                if hit or call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,b,b->b", me, p, true, false) == true or Ray.clear(me, { x, y, z + 0.5 }, c) then best, score, dist = p, s, away
                else no = "behind something" end
            end
        end
        why[p] = no
    end
    local lk = Own.lock and Own.lock.get(me, o, f) -- lib/wand_lock.luau: the one locked on to comes first
    if lk then consider(lk, 1, CAR.is(lk)); local no = why[lk]
        if best then if not quiet then log(string.format("target: locked on to, %.1f m away", dist)) end; return best, dist, nil end
        if no and no ~= "too far away" then if quiet then return nil, 0, nil, no end; return nil, 0, "not this one: " .. no end
    end
    -- 1: what is under the crosshair: a thin ray, then two rings of rays around it, 0.2 and 0.45 m wide
    local how, rays, met = "ray", 0, 0; Own.obj = nil
    local refused
    local r = unit({ f[2], -f[1], 0 }) or { 1, 0, 0 }; local u = { r[2] * f[3] - r[3] * f[2], r[3] * f[1] - r[1] * f[3], r[1] * f[2] - r[2] * f[1] }
    local reach = spell.range + 1
    for ring, wide in ipairs({ 0, 0.2, 0.45 }) do wide *= CFG.wide or 1
        for i = 1, ring == 1 and 1 or 6 do
            local a = i * math.pi / 3; local cr, cu = math.cos(a) * wide, math.sin(a) * wide
            local p0 = { o[1] + r[1] * cr + u[1] * cu, o[2] + r[2] * cr + u[2] * cu, o[3] + r[3] * cr + u[3] * cu }
            local hit, e = Ray.cast(me, p0, { p0[1] + f[1] * reach, p0[2] + f[2] * reach, p0[3] + f[3] * reach }, Ray.ALL)
            rays += 1
            if hit and e and exists(e) and e ~= me then
                local car = CFG.cars and CAR.is(e)
                if not car and CFG.cars and call("ENTITY::IS_ENTITY_A_PED", "h->b", e) == true and call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, false) == true then
                    local v = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", e, false); if v and CAR.is(v) then CAR.rider[v] = { e, now() }; e, car = v, true end
                end
                if not car and not Own.obj and aim and Own.solid and call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", e) == true then
                    local q = { buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) }; if size(sub(q, { x, y, z })) <= spell.range and Own.solid.usable(e) then Own.obj = { h = e, p = q, ring = ring } end
                end
                if car or call("ENTITY::IS_ENTITY_A_PED", "h->b", e) == true then met += 1; consider(e, ring == 1 and 1 or car and 2 or 1, car); if not best then refused = refused or why[e] end end
            end
        end
        if best or refused then break end
    end
    -- 2: the game's own list of people around you, read the way the brooms read its list of cars; the one nearest to the crosshair
    local listed, found = 0, 0
    if not best and not refused then
        how = "the game's list"
        pcall(function()
            local all = People.near(me); listed = #all; for _, p in ipairs(all) do consider(p) end
        end)
    end
    -- 3: the closest person to points along the aim. Of the last four switches the first (dead people) is off; the other three must be on,
    -- or the game leaves out everyone who stands at a spot, patrols or is busy with something (read in the game's code, 23 December).
    if not best and not refused and not quiet then
        how = "closest person"
        for d = 1.5, math.min(math.max(spell.range, 3), 20), 1.5 do
            for _, side in ipairs((aim or d < 5) and { 0 } or { 0, -d * 0.3, d * 0.3 }) do
                local out = buffer.create(16)
                if call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", o[1] + f[1] * d - f[2] * side, o[2] + f[2] * d + f[1] * side, o[3] + f[3] * d, 2.0, true, true, out, false, true, true, true) == true then found += 1; consider(buffer.readstring(out, 0, 16)) end
            end
        end
    end
    if quiet then return best, dist, nil, refused end
    local count, words = {}, {}
    for _, w in pairs(why) do if not count[w] then table.insert(words, w) end; count[w] = (count[w] or 0) + 1 end
    table.sort(words, function(a, b) return count[a] > count[b] or count[a] == count[b] and a < b end)
    for i, w in ipairs(words) do words[i] = count[w] .. " " .. w end
    log(string.format("search (%s): %d of %d rays met someone, %d in the game's list, %d closest-person answers; %d people in all%s", aim and "crosshair" or "ahead", met, rays, listed, found, near, words[1] and "; not taken: " .. table.concat(words, ", ") or ""))
    if best then log(string.format("target: a %s %.1f m away, found by %s", CAR.is(best) and "vehicle" or "person", dist, how)); return best, dist, nil end
    log("no target")
    if refused then return nil, 0, "not this one: " .. refused end
    return nil, 0, near == 0 and "the game shows nobody near you" or string.format("%d %s near, 0 usable: %s", near, near == 1 and "person" or "people", table.concat(words, ", "))
end

-- ---- crosshair and what flies out of the wand ----
-- Pictures, colours, speeds and the jagged line are Hogwarts'. They are drawn see-through on VISE's overlay, at the place in the world where they belong, and lit with GTA's own light.
-- Nothing here touches a person or a car: if a picture fails, the spell still works.
local Fly = { live = {}, back = {}, front = {}, most = 6, pieces = 700, lights = 0,
    bolt = { 0.263, 0.205, -0.007, -0.08, -0.115, -0.17, -0.212, -0.26, -0.235, -0.17, -0.07, 0.13, 0.398, 0.533, 0.913, 1.0, 0.9, 0.62, -0.085, -0.365, -0.565, -0.25, -0.197, -0.237, -0.07, 0.343, 0.44, 0.305, 0.11, -0.422, -0.905, -0.802, -0.79, -0.797, -0.61, -0.27, -0.122, -0.3, -0.44, -0.26, 0.035, 0.17, 0.365, 0.64, 0.51, 0.525, 0.153, 0.245 }, -- the line in VFX_T_LightningTrailSingle_E
    look = { -- col: Hogwarts' own colour, brightest channel 1, turned from light values into screen values. speed, gain, top: m/s, m/s2, m/s
        levioso = { col = { 0.52, 0.36, 1.00 }, core = { 0.95, 0.91, 1.0 }, light = { 105, 60, 255 }, speed = 20, gain = 400, top = 50, flash = 0.4 },
        accio = { col = { 1.00, 0.83, 0.51 }, core = { 1.0, 0.95, 0.82 }, light = { 255, 216, 156 }, speed = 20, gain = 1000, top = 50, flash = 0.5 },
        incendio = { col = { 1.0, 0.50, 0.14 }, core = { 1.0, 0.82, 0.60 }, light = { 255, 105, 30 }, speed = 20, gain = 400, top = 100, flash = 0.3 }, -- between its trail { 1.00, 0.40, 0.08 } and its sparks
        avada = { col = { 0.32, 1.00, 0.50 }, core = { 0.86, 1.0, 0.91 }, light = { 108, 255, 100 }, speed = 20, gain = 400, top = 50, flash = 0.8 },
    } }
function Fly.linger(e) return Fly.lock and Fly.lock.linger(e) or 0 end
function Fly.time(id, d) -- seconds for d metres: starts at 20 m/s and is pulled towards the target, as in Hogwarts
    local l = Fly.look[id]; local d1 = (l.top * l.top - l.speed * l.speed) / (2 * l.gain)
    if d <= d1 then return (math.sqrt(l.speed * l.speed + 2 * l.gain * d) - l.speed) / l.gain end
    return (l.top - l.speed) / l.gain + (d - d1) / l.top
end
function Fly.way(id, t) -- metres after t seconds
    local l = Fly.look[id]; local t1 = (l.top - l.speed) / l.gain; local a = math.min(t, t1)
    return l.speed * a + 0.5 * l.gain * a * a + math.max(0, t - t1) * l.top
end
function Fly.mix(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
Fly.bx, Fly.by = buffer.create(8), buffer.create(8)
function Fly.at(p) -- place on the screen, 0..1, and metres in front of the camera
    local v = sub(p, Cam.p); local far = dot(v, Cam.f); if far < 0.2 then return nil end
    if call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", p[1], p[2], p[3], Fly.bx, Fly.by) ~= true then return nil end
    local x, y = buffer.readf32(Fly.bx, 0), buffer.readf32(Fly.by, 0)
    if x ~= x or y ~= y or math.abs(x) > 4 or math.abs(y) > 4 then return nil end
    return x, y, far
end
function Fly.measure() -- how high one metre is on the screen, one metre away
    Fly.scale = nil; if not Cam.f then return end
    local c = { Cam.p[1] + Cam.f[1] * 5, Cam.p[2] + Cam.f[2] * 5, Cam.p[3] + Cam.f[3] * 5 }
    Fly.r = unit({ Cam.f[2], -Cam.f[1], 0 }) or { 1, 0, 0 }; local r, f = Fly.r, Cam.f
    Fly.u = { r[2] * f[3] - r[3] * f[2], r[3] * f[1] - r[1] * f[3], r[1] * f[2] - r[2] * f[1] }
    local _, y1 = Fly.at(c); local _, y2 = Fly.at({ c[1] + Fly.u[1], c[2] + Fly.u[2], c[3] + Fly.u[3] })
    if y1 and y2 and math.abs(y1 - y2) > 0.01 then Fly.scale = math.abs(y1 - y2) * 5 end
end
function Fly.add(t) if #Fly.back < Fly.pieces - (t[1] == 0 and 160 or 0) then table.insert(Fly.back, t) end end -- the last 160 places are for pictures: a line never pushes out a glow

-- how light it is: GTA's own numbers for this hour and weather. sun: 0 night, 1 day. power: what GTA multiplies the light of its own effects by (1 by day, 3 at night)
Fly.sun, Fly.power, Fly.bright, Fly.skyAt = 0.5, 1, 1, 0
local HOUR, SUN, POWER = { 0, 4, 5, 6, 7, 9, 12, 16, 18, 19, 20, 21, 22, 24 }, { 0, 0, 0.5, 1, 1, 1, 1, 1, 0.5, 1, 0.5, 0.5, 0, 0 }, { 3, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 3, 3 } -- GTA's sunny day, used if VISE cannot read the live values
function Fly.sky(me)
    if now() < Fly.skyAt then return end; Fly.skyAt = now() + 1
    local function live(n) local ok, v = pcall(vise.native.call, "VISE::_GET_TIMECYCLE_VAR", "u32->f32", vise.joaat(n)); return ok and type(v) == "number" and v == v and v >= 0 and v < 100 and v or nil end
    local sun, power, how = live("sky_scattering_sun_intensity_multiplier"), live("particle_light_intensity_mult"), "GTA's live values"
    if not sun or not power then
        how = "GTA's table by the clock"; local h = (call("CLOCK::GET_CLOCK_HOURS", "->i32") or 12) + (call("CLOCK::GET_CLOCK_MINUTES", "->i32") or 0) / 60
        for i = 1, #HOUR - 1 do if h >= HOUR[i] and h <= HOUR[i + 1] then local k = (h - HOUR[i]) / (HOUR[i + 1] - HOUR[i]); sun = SUN[i] + (SUN[i + 1] - SUN[i]) * k; power = POWER[i] + (POWER[i + 1] - POWER[i]) * k end end
    end
    sun, power = math.clamp(sun or 0.5, 0, 1), math.clamp(power or 1, 1, 3)
    if (call("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", me) or 0) ~= 0 then sun = math.min(sun, 0.4) end
    Fly.sun, Fly.power = sun, power
    local told = string.format("%.1f %.1f", sun, power); if told ~= Fly.skyTold then Fly.skyTold = told; log("daylight " .. told:gsub(" ", ", effect light x") .. " (" .. how .. ")") end
end
local function soft(c, a) local k = 0.3 * Fly.sun; return { c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k }, a * (1 - 0.4 * Fly.sun) * Fly.bright end -- a glow over a bright scene: paler and fainter, as added light would be
function Fly.pic(name, p, wide, c, a, tall) -- wide: metres; never more than 45 % of the screen's height
    if a <= 0.01 or not Fly.scale then return end
    if name == "glow" then c, a = soft(c, a)
        local x, y, far = Fly.at(p); if not x then return end; local h = math.min(wide * Fly.scale / far, 0.45) * (Fly.near or 1)
        if h > 0.05 and a > 0.12 then local hot = h * 0.44; Fly.add({ "glow", x, y, h, (tall or 1) * h, c[1], c[2], c[3], math.min(a * 0.72, 1) }); Fly.add({ "glow", x, y, hot, (tall or 1) * hot, c[1] + (1 - c[1]) * 0.45, c[2] + (1 - c[2]) * 0.45, c[3] + (1 - c[3]) * 0.45, math.min(a * 0.62, 1) }); return end
    elseif name ~= "smoke" then a *= Fly.bright end
    local x, y, far = Fly.at(p); if x then local h = math.min(wide * Fly.scale / far, 0.45) * (Fly.near or 1); Fly.add({ name, x, y, h, (tall or 1) * h, c[1], c[2], c[3], math.min(a, 1) }) end
end
function Fly.line(ps, wide, c, core, a, from, to, least, to_wide) -- a glowing line through points in the world: wide and faint, then narrow and bright; from, to: how bright at its two ends; to_wide: another width at the last point
    if not Fly.scale or a <= 0.01 then return end
    local s = {}; for i, p in ipairs(ps) do local x, y, far = Fly.at(p); s[i] = x and { x, y, math.max(Fly.scale / far, (least or 0) / wide) } or false end
    local pale, faint = soft(c, 1)
    for _, l in ipairs({ { 1, 0.10 * faint, pale }, { 0.5, 0.28 * faint, pale }, { 0.2, 0.7 * Fly.bright, c }, { 0.09, 0.95 * Fly.bright, core } }) do
        for i = 1, #s - 1 do local p, q = s[i], s[i + 1]
            if p and q then local n = i / #s; local k = (from or 1) + ((to or 1) - (from or 1)) * n; local w = wide + ((to_wide or wide) - wide) * n; Fly.add({ 0, p[1], p[2], q[1], q[2], l[3][1], l[3][2], l[3][3], math.min(1, a * l[2] * k), w * l[1] * p[3] }) end
        end
    end
end
local SOFT = { { 1, 0.26 }, { 0.66, 0.34 }, { 0.38, 0.42 }, { 0.17, 0.50 } } -- share of the width, share of the brightness: together they fall off softly to the sides
function Fly.beam(a, b, wide, c, alpha) -- Hogwarts' soft beam; narrow at the wand, full width after two thirds of the way, a little narrower again at the end
    local x1, y1, f1 = Fly.at(a); local x2, y2, f2 = Fly.at(b); if not x1 or not x2 or not Fly.scale then return end
    local col, k = soft(c, alpha); local n = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) > 0.1 and 7 or 3
    for l, q in ipairs(SOFT) do local w = 0.12 * (l - 1); local r, g, bl = col[1] + (1 - col[1]) * w, col[2] + (1 - col[2]) * w, col[3] + (1 - col[3]) * w
        for i = 0, n - 1 do local u, v = i / n, (i + 1) / n; local m = (u + v) / 2; local taper = (0.32 + 0.68 * math.min(1, m * 1.5)) * (1 - 0.45 * math.clamp((m - 0.86) / 0.14, 0, 1))
            Fly.add({ 0, x1 + (x2 - x1) * u, y1 + (y2 - y1) * u, x1 + (x2 - x1) * v, y1 + (y2 - y1) * v, r, g, bl, math.min(k * 1.5 * q[2], 1), wide * q[1] * taper * Fly.scale / (f1 + (f2 - f1) * m) }) end
    end
end
function Fly.shine(p, id, range, power) if Fly.lights < 4 and p and power > 0.05 then Fly.lights += 1; local c = Fly.look[id].light; call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", p[1], p[2], p[3], c[1], c[2], c[3], range, power * 0.6 * Fly.power * Fly.bright) end end
function Fly.tip(ped) -- the wand's tip. In first person, if the arm is out of the picture, a spot low on the right instead, so the spell still comes from you
    local t = tipPoint(ped); if not t or not Cam.f then return t end
    local v = sub(t, Cam.p); Fly.first = false
    local h = bonePoint(ped, "SKEL_Head"); if not h or size(sub(h, Cam.p)) > 0.6 then return t end
    Fly.first = true; local x, y = Fly.at(t); if dot(v, Cam.f) > 0.25 and x and x > 0.02 and x < 0.98 and y > 0.02 and y < 0.98 then return t end
    local f, r, u = Cam.f, Fly.r, Fly.u; if not r then return t end
    return { Cam.p[1] + f[1] * 0.8 + r[1] * 0.3 - u[1] * 0.24, Cam.p[2] + f[2] * 0.8 + r[2] * 0.3 - u[2] * 0.24, Cam.p[3] + f[3] * 0.8 - u[3] * 0.24 }
end
function Fly.hidden(p, me) local v = sub(p, Cam.p); local l = size(v); if l < 0.6 then return false end; local k = (l - 0.5) / l; return Ray.cast(me, Cam.p, { Cam.p[1] + v[1] * k, Cam.p[2] + v[2] * k, Cam.p[3] + v[3] * k }, 1 + 16) == true end

function Fly.goal(s) -- where it is going now: a person who walks is followed, as in Hogwarts
    if s.q and s.q.stop then s.to = s.q.stop.p; return s.to end
    if s.target and exists(s.target) then s.to = chest(s.target) or s.to; if s.q and s.q.high and s.q.high ~= 0 then s.to = { s.to[1], s.to[2], s.to[3] + s.q.high } end
        if s.id == "incendio" and Fly.me and CAR.is(s.target) then s.to = Fly.meet(Fly.me, s.target) or s.to end end
    return s.to
end
function Fly.meet(me, v) -- the point of this vehicle under the crosshair, or else the one the wand would meet
    if not Cam.f then return nil end; local far = SPELLS[3].range + (Own.ride.on and 14 or 8); local yes, h = Ray.cast(me, Cam.p, { Cam.p[1] + Cam.f[1] * far, Cam.p[2] + Cam.f[2] * far, Cam.p[3] + Cam.f[3] * far }, Ray.ALL)
    if yes and h == v then return { buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) } end
    local tip = Fly.tip(me); local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", v, true); if not tip or not x then return nil end; local c = { x, y, z + 0.2 }; yes, h = Ray.cast(me, tip, c, Ray.ALL); if yes and h == v then return { buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) } end
end
function Fly.cast(ped, id, target, to, at, q) -- at: when it leaves the wand
    if not CFG.visuals or Fly.off then return end
    Fly.used = now(); if #Fly.live >= Fly.most then table.remove(Fly.live, 1) end
    local s = { ped = ped, id = id, target = target, to = to, at = at, q = q, seed = math.random() * 6.28 }; table.insert(Fly.live, s); if q then q.fx = s end
end
local function side(a, b) -- two directions across the way from a to b
    local f = unit(sub(b, a)) or { 0, 1, 0 }; local r = unit({ f[2], -f[1], 0 }) or { 1, 0, 0 }
    return f, r, { r[2] * f[3] - r[3] * f[2], r[3] * f[1] - r[1] * f[3], r[1] * f[2] - r[2] * f[1] }
end
local function off(p, r, u, a, b) return { p[1] + r[1] * a + u[1] * b, p[2] + r[2] * a + u[2] * b, p[3] + r[3] * a + u[3] * b } end
Fly.draw = {}
function Fly.draw.levioso(s, l, d, len, f, r, u, t) -- violet-white curl: Hogwarts' ribbons live a quarter of a second and get wider and fainter as they age; plus its soft beam
    local tail = math.min(d, 12); local n = 30
    Fly.beam(s.from, Fly.mix(s.from, s.to, d / len), 0.5, l.col, 0.26 * s.fade)
    for k = 0, 1 do
        local ps = {}
        for i = 0, n do local q = d - tail * (1 - i / n); local a = q * 2.4 + s.seed + k * math.pi - t * 9; local w = 0.13 * math.min(1, q * 1.5) * (1.4 - 1.0 * i / n)
            table.insert(ps, off(Fly.mix(s.from, s.to, q / len), r, u, math.cos(a) * w, math.sin(a) * w)) end
        Fly.line(ps, 0.28, l.col, l.core, s.fade, 0, 1, 0.012, 0.09)
    end
end
function Fly.draw.accio(s, l, d, len, f, r, u, t) -- warm ribbon that lives 0.13 s, Hogwarts' reel-in beam, and gold wisps beside it
    local tail = math.min(d, 6.6); local n = 15
    Fly.beam(s.from, Fly.mix(s.from, s.to, d / len), 0.42, l.col, 0.24 * s.fade)
    for k = 0, 2 do
        local ps = {}
        for i = 0, n do local q = d - tail * (1 - i / n); local a = q * 1.7 + s.seed + k * 2.09; local w = (0.05 + 0.12 * math.sin(q * 2.3 + k) ^ 2) * math.min(1, q)
            table.insert(ps, off(Fly.mix(s.from, s.to, q / len), r, u, math.cos(a) * w, math.sin(a) * w)) end
        Fly.line(ps, k == 0 and 0.22 or 0.06, l.col, l.core, s.fade * (k == 0 and 1 or 0.7), 0, 1, k == 0 and 0.012 or 0.004)
    end
end
function Fly.draw.avada(s, l, d, len, f, r, u, t) -- jagged bolt from the wand to the hit, 13 to 26 cm wide, for about a second
    local x1, y1 = Fly.at(s.from); local x2, y2 = Fly.at(Fly.mix(s.from, s.to, d / len)); if not x1 or not x2 or not Fly.scale then return end
    local long = math.sqrt(((x2 - x1) * 1.78) ^ 2 + (y2 - y1) ^ 2) -- in screen heights
    local n = math.clamp(math.floor(long * 60), 7, 26); local flip = math.floor(t / 0.06); if flip ~= s.flip then s.flip = flip; s.j, s.k = math.random(0, 47), math.random(0, 47) end
    local least = 0.38 * math.clamp((0.30 - long) / 0.22, 0, 1) + 0.03 -- seen end-on it swings wider, or nobody sees it; seen from the side it stays a bolt
    local b, m = Fly.bolt, #Fly.bolt; local ps = {}
    for i = 0, n do local q = 2.5 * ((1 + d / 2.5) ^ (i / n) - 1); local p = Fly.mix(s.from, s.to, q / len); local at = i * 5
        local w = math.clamp(0.07 * long * math.max(0.3, dot(sub(p, Cam.p), Cam.f)) / Fly.scale, least, math.max(least, 0.5)) * math.min(1, i / 2, (n - i) / 2)
        table.insert(ps, off(p, Fly.r, Fly.u, b[(at + s.j) % m + 1] * w, b[(at + s.k) % m + 1] * w)) end
    local xa, xb, ya, yb = 9, -9, 9, -9 -- how much of the screen it really covers: only the part inside the picture counts
    for _, p in ipairs(ps) do local x, y = Fly.at(p); if x and x > 0 and x < 1 and y > 0 and y < 1 then xa, xb, ya, yb = math.min(xa, x), math.max(xb, x), math.min(ya, y), math.max(yb, y) end end
    local big = xb > xa and math.sqrt(((xb - xa) * 1.78) ^ 2 + (yb - ya) ^ 2) or 0
    if big > 0.05 and s.fade > 0.25 then s.shown = (s.shown or 0) + math.min(0.05, now() - (s.last or now())); s.most = math.max(s.most or 0, big) end; s.last = now()
    Fly.line(ps, long > 0.3 and 0.13 or 0.26, l.col, l.core, s.fade * (0.93 + 0.07 * math.sin(t * 12)), 1, 1, 0.04, long > 0.3 and 0.26 or nil)
end
Fly.land = {} -- where it lands. a: seconds since; true while there is more to come
function Fly.land.levioso(s, l, a)
    local k = a / 0.4; if k >= 1 then return end
    if s.seen then
        Fly.pic("glow", s.to, 0.9 + 0.5 * k, l.col, 0.8 * (1 - k)); Fly.pic("flare", s.to, 0.7 + 0.3 * k, l.core, 1 - k)
        if a < 0.3 then for i = 1, 3 do local ps = {}; for n = 0, 10 do local x = i * 2.1 + s.seed + n / 10 * 2.6; local w = 0.25 + 2.2 * a + 0.1 * i; table.insert(ps, off(s.to, Fly.r, Fly.u, math.cos(x) * w, math.sin(x) * w)) end; Fly.line(ps, 0.06, l.col, l.core, 1 - a / 0.3) end end -- its short arcs
    end
    Fly.shine(s.to, s.id, 7, 9 * (1 - k)); return true
end
function Fly.land.accio(s, l, a) -- Hogwarts only bends the air here; a small glow stands in for that
    local k = a / 0.25; if k >= 1 then return end
    if s.seen then Fly.pic("glow", s.to, 0.8 + 0.4 * k, l.col, 0.6 * (1 - k)); Fly.pic("flare", s.to, 0.5, l.core, 0.7 * (1 - k)) end
    Fly.shine(s.to, s.id, 6, 6 * (1 - k)); return true
end
function Fly.land.avada(s, l, a) -- a 3 m flash for 0.15 s, turning wisps up to 3.6 m, green light for 1.5 s, specks and dark smoke after it
    if a >= 3 then return end
    if s.seen then
        if a < 0.15 then Fly.pic("glow", s.to, 3.0, l.col, 1 - a / 0.15); Fly.pic("flare", s.to, 2.2, l.core, 1 - a / 0.15) end
        if a > 0.1 and a < 0.45 then local k = (a - 0.1) / 0.35; Fly.pic("glow", s.to, 0.8 + 2.8 * math.min(1, k * 3), l.col, 0.5 * (1 - k)) end
        for i = 1, 12 do local x = i * 2.4 + s.seed; local w = 0.25 + 0.06 * i + 0.15 * a; Fly.pic("glow", off(s.to, Fly.r, Fly.u, math.cos(x) * w, math.sin(x) * w * 0.8 - 0.12 * a), 0.05, l.core, 1 - a / 3) end
    end
    Fly.shine(s.to, s.id, 12, 16 * math.clamp(1 - a / 1.5, 0, 1) ^ 2); return true
end
-- ---- the fire: Hogwarts' own animated pictures, moved piece by piece as its flame blast is built ----
-- From Hogwarts: the picture sequences and their colours, which layers there are and when they start, how many of each compared with the others, the speed (18.5 m/s, braked by 5 per second) and the light that starts blue.
-- Our choice, because the files do not say: how long and how big each piece is, how many are drawn in all, how bright it is over GTA's picture.
do
local BOOK = { ball = { 12, 4, 3 }, jet = { 12, 8, 4 }, dir = { 10, 3, 3 }, lick = { 10, 2, 3 }, burn = { 16, 2, 2 }, wild = { 12, 2, 2 }, haze = { 11, 2, 1 }, whisp = { 12, 4, 3 }, arc = { 1, 4, 4 }, ink = { 1, 4, 3 }, curl = { 1, 4, 3 }, soft = { 1, 4, 3 } } -- pictures, turned copies, layer (1 is drawn first)
local Q, S = {}, {} -- pieces and sparks in the air
Fly.Q, Fly.S, Fly.cores = Q, S, {}
local function rnd(a, b) return a + (b - a) * math.random() end
function Fly.frame() -- the camera as numbers, so a piece costs no call into the game
    Fly.view = nil; if not Fly.scale or not Fly.r then return end
    local p, f, r, u = Cam.p, Cam.f, Fly.r, Fly.u; local c = { p[1] + f[1] * 5, p[2] + f[2] * 5, p[3] + f[3] * 5 }
    local x, y = Fly.at(c); local rx, ry = Fly.at({ c[1] + r[1], c[2] + r[2], c[3] + r[3] }); local ux, uy = Fly.at({ c[1] + u[1], c[2] + u[2], c[3] + u[3] })
    if x and rx and ux then Fly.view = { x, y, (rx - x) * 5, (ry - y) * 5, (ux - x) * 5, (uy - y) * 5 } end
end
local function see(x, y, z)
    local p, f, r, u, w = Cam.p, Cam.f, Fly.r, Fly.u, Fly.view; x -= p[1]; y -= p[2]; z -= p[3]
    local far = x * f[1] + y * f[2] + z * f[3]; if far < 0.2 then return nil end
    local a, b = (x * r[1] + y * r[2] + z * r[3]) / far, (x * u[1] + y * u[2] + z * u[3]) / far
    return w[1] + a * w[3] + b * w[5], w[2] + a * w[4] + b * w[6], far
end
local Me = nil -- where you stand on the screen: whatever is behind you is hidden by your body, as it would be in the game
local function body()
    Me = nil; if not Fly.view or not Fly.me then return end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", Fly.me, true); if not x then return end
    local tx, ty, far = see(x, y, z + 0.75); local bx, by = see(x, y, z - 0.95); if tx and bx and far > 0.8 then Me = { tx, ty, bx, by, far, 0.30 * Fly.scale / far } end
end
local function past(sx, sy, far) -- 1: free, 0: right behind you
    if not Me or far < Me[5] + 0.1 or sy < Me[2] - Me[6] or sy > Me[4] then return 1 end
    local k = math.clamp((sy - Me[2]) / math.max(Me[4] - Me[2], 0.01), 0, 1); return math.clamp(math.abs(sx - Me[1] - (Me[3] - Me[1]) * k) * 1.78 / Me[6] * 1.6 - 1, 0, 1)
end
local WARM = { 1, 0.84, 0.58 } -- drawn flames in the orange of GTA's
local FIRE = { jet = 1, wild = 1, dir = 1, lick = 1, ball = 1 }
function Fly.blend(to) -- 1: Hogwarts' pictures alone, 0.55: GTA's own fire burns under them
    local up = false; for k, g in pairs(Fly.G.on) do if g.name == "flame" or g.name == "fire" or g.name == "torch" then up = true; break end end
    Fly.own = (Fly.own or 1) + ((up and 0.55 or 1) - (Fly.own or 1)) * 0.15; return Fly.own
end
function Fly.puff(b, p, v, life, s0, s1, a, o) -- o: drag, rise, tint, d + len: stays before that wall, g: who hides it
    if #Q >= CFG.fxMost then return end; o = o or {}
    table.insert(Q, { w = Own.ride.on and Own.ride.wind(p, Fly.tip(Fly.me)) or nil, b = b, n = BOOK[b][1], turn = math.random(0, BOOK[b][2] - 1), at = now() - (o.old or 0), p = p, v = v, life = life, s0 = s0, s1 = s1, a = a, drag = o.drag or 5, rise = o.rise or 0.4, tint = o.tint or FIRE[b] and WARM or nil, fire = FIRE[b], plain = o.plain, o = o.o, d = o.d, len = o.len, g = o.g, bx = rnd(-1, 1), by = rnd(-1, 1) })
end
function Fly.spark(p, v, life, g, c, up) if #S < 90 then local w = Own.ride.on and Own.ride.wind(p, Fly.tip(Fly.me)); if w then v = { v[1] + w[1] * 1.6, v[2] + w[2] * 1.6, v[3] + w[3] * 1.6 } end; table.insert(S, { at = now(), p = p, v = v, life = life, g = g, c = c, fall = up and -0.22 or 2.2, up = up }) end end -- up: an ember, rises slowly and glimmers
local function veil(g, me, o, d, len) -- walls, objects and vehicles in front of the fire hide it: looked at in four places, ten times a second
    g.v = g.v or { 1, 1, 1, 1 }; g.w = g.w or { 1, 1, 1, 1 }; g.o, g.d, g.len = o, d, math.max(len, 0.5)
    if now() >= (g.look or 0) then g.look = now() + 0.1; g.f = g.f or {}; for i = 1, 4 do local q = len * (i - 0.7) / 3.4; local p = { o[1] + d[1] * q, o[2] + d[2] * q, o[3] + d[3] * q }; g.w[i] = Fly.hidden(p, me) and 0 or 1
        g.f[i] = Ray.cast(me, p, { p[1], p[2], p[3] - 3 }, 1) == true and buffer.readf32(Ray.pos, 8) or nil end end -- and how high the ground is there
    for i = 1, 4 do g.v[i] += (g.w[i] - g.v[i]) * 0.3 end
end
Fly.veil = veil
local function shown(g, x, y, z) if not g or not g.v then return 1 end; local q = ((x - g.o[1]) * g.d[1] + (y - g.o[2]) * g.d[2] + (z - g.o[3]) * g.d[3]) / g.len; return g.v[math.clamp(math.floor(q * 3.4 + 1.2), 1, 4)] end
local function floorAt(g, x, y, z) if not g or not g.f or not g.o then return nil end; local q = ((x - g.o[1]) * g.d[1] + (y - g.o[2]) * g.d[2] + (z - g.o[3]) * g.d[3]) / g.len; return g.f[math.clamp(math.floor(q * 3.4 + 1.2), 1, 4)] end
local function where(q, t) -- where a piece is t seconds after its birth
    local k = (1 - math.exp(-q.drag * t)) / q.drag; local x, y, z = q.p[1] + q.v[1] * k, q.p[2] + q.v[2] * k, q.p[3] + q.v[3] * k + q.rise * t; if q.w then x += q.w[1] * t; y += q.w[2] * t; z += q.w[3] * t; return x, y, z end
    if q.len then local over = (x - q.o[1]) * q.d[1] + (y - q.o[2]) * q.d[2] + (z - q.o[3]) * q.d[3] - q.len; if over > 0 then local w = math.min(over, 1.2); x -= q.d[1] * over; y -= q.d[2] * over; z += w * 0.3 - q.d[3] * over; x += Fly.r[1] * q.bx * w * 0.7; y += Fly.r[2] * q.bx * w * 0.7 end end -- spreads on a wall
    return x, y, z
end
local function draw()
    local T = now(); local W, H, dead = Fly.view, Fly.scale, 0; if not W then return end
    body(); local own = Fly.blend(); local layers = { {}, {}, {}, {} }
    for i = #Q, 1, -1 do local q = Q[i]; local t = T - q.at
        if t >= q.life then Q[i] = Q[#Q]; Q[#Q] = nil elseif t >= 0 then table.insert(layers[BOOK[q.b][3]], q) end
    end
    for l = 1, 4 do if l > 1 then table.sort(layers[l], function(m, n) return (T - m.at) / m.life > (T - n.at) / n.life end) end; for _, q in ipairs(layers[l]) do -- the youngest, hottest ones on top
        local t = T - q.at; local k = t / q.life; local x, y, z = where(q, t); local sx, sy, far = see(x, y, z)
        if sx and sx > -0.5 and sx < 1.5 and sy > -0.5 and sy < 1.5 then
            local a = q.a * math.min(1, k * 12) * math.min(1, (1 - k) * 3) * math.clamp((far - 0.5) / (q.fire and 1.6 or 0.6), 0, 1) * shown(q.g, x, y, z) * past(sx, sy, far) * Fly.bright -- fades before the camera
            if q.fire then a *= CFG.fireAlpha end; if q.fire and own < 0.98 then local w = (1 - own) / 0.45; a *= own; if q.len then a *= 1 - 0.6 * w * math.clamp(((x - q.o[1]) * q.d[1] + (y - q.o[2]) * q.d[2] + (z - q.o[3]) * q.d[3]) / math.max(q.len, 1), 0, 1) end; a *= 1 - 0.35 * w * k end -- the further from the wand and the older, the more it leaves to GTA's fire
            local wide = q.s0 + (q.s1 - q.s0) * (1 - (1 - k) * (1 - k)); local floor = floorAt(q.g, x, y, z)
            if floor then -- no hard line where a flat picture would cut into the ground: it rolls along it, and what is still in it fades
                local deep = floor - (z - wide * 0.5); if deep > 0 then local up = math.min(deep, wide * 0.38); z += up; sx, sy, far = see(x, y, z); a *= math.clamp(1 - (deep - up) / (wide * 0.6), 0, 1); if not sx then a = 0 end end
            end
            if a > 0.02 then
                local h = math.min(wide * H / far, 0.42); local turn = math.min(q.turn, BOOK[q.b][2] - 1)
                if q.b == "jet" and not q.any then local x2, y2 = see(x + q.v[1] * 0.02, y + q.v[2] * 0.02, z + q.v[3] * 0.02); if x2 then local vx, vy = (x2 - sx) * 1.78, sy - y2; if vx * vx + vy * vy > 1e-6 then q.way = math.floor(math.atan2(vy, vx) / (math.pi / 4) + 0.5) % 8 end end; turn = q.way or turn end -- blows the way it flies
                local f = k * (q.n - 1); local i = math.floor(f); f -= i; local r, g, b = 1, 1, 1; if q.tint then r, g, b = q.tint[1], q.tint[2], q.tint[3] end; local lit = q.b == "haze" and not q.plain and Fly.sheets.at["lit_1_0"] and q.n == 36; if lit then r, g, b = r * 0.82, g * 0.82, b * 0.82; a *= q.tint and q.tint[2] > q.tint[1] and 0.42 or 0.66 end -- two pictures of the sequence, one fading into the other
                if q.n > i + 1 and f > 0.04 then Fly.add({ q.b .. "_" .. (i + 2) .. "_" .. turn, sx, sy, h, h, r, g, b, math.min(1, a * f * (2 - f)) }) end
                if f < 0.96 then f = 1 - f; Fly.add({ q.b .. "_" .. (i + 1) .. "_" .. turn, sx, sy, h, h, r, g, b, math.min(1, a * f * (2 - f)) }) end
                if lit then local c = q.tint and q.tint[2] > q.tint[1] and { 0.36, 0.95, 0.42 } or { 1, 0.52, 0.20 }; local w = a * 1.25 * (1 - k) ^ 1.5; if w > 0.02 then Fly.add({ "lit_" .. math.floor(k * 35 + 0.5) + 1 .. "_0", sx, sy, h, h, c[1], c[2], c[3], math.min(1, w) }) end end -- the spell's light on the side of the smoke that faces it, from Hogwarts' own relief pictures
            end
        end
    end; if l == 1 and Fly.jetRows then for _, t in ipairs(Fly.jetRows) do Fly.add(t) end; Fly.jetRows = nil end end
    for _, c in ipairs(Fly.cores) do Fly.pic("glow", c[1], c[2], { 1, 0.76, 0.38 }, c[3] * own * 0.8 * CFG.fireAlpha); Fly.pic("glow", c[1], c[2] * 0.5, { 1, 0.93, 0.72 }, c[3] * own * 0.7 * CFG.fireAlpha) end; Fly.cores = {} -- many flames over each other add up to white in Hogwarts; the overlay only covers, so the hot middle is painted
    for i = #S, 1, -1 do local q = S[i]; local t = T - q.at
        if t >= q.life then S[i] = S[#S]; S[#S] = nil
        else
            local k = t / q.life; local e = math.exp(-2.5 * t); local d = (1 - e) / 2.5; local x, y, z = q.p[1] + q.v[1] * d, q.p[2] + q.v[2] * d, q.p[3] + q.v[3] * d - q.fall * t * t
            local vx, vy, vz = q.v[1] * e, q.v[2] * e, q.v[3] * e - 2 * q.fall * t; local x1, y1, far = see(x, y, z); local x2, y2 = see(x - vx * 0.014, y - vy * 0.014, z - vz * 0.014)
            if x1 and x2 and far > 0.7 then
                local a = (1 - k * k) * (q.up and 0.78 + 0.22 * math.sin(t * 11 + q.at * 40) or 1) * math.clamp((far - 0.7) / 1.3, 0, 1) * shown(q.g, x, y, z) * past(x1, y1, far) * Fly.bright; local w = math.clamp(0.014 * H / far, 0.0011, 0.0032); local c = q.c or { 1, 0.86 - 0.5 * k, 0.55 - 0.5 * k }
                if a > 0.03 then if not q.up then Fly.add({ 0, x1, y1, x2, y2, c[1], c[2] * 0.6, c[3] * 0.4, a * 0.35, w * 3 }) end; Fly.add({ 0, x1, y1, x2, y2, c[1], c[2], c[3], a, w }) end
            end
        end
    end
end
function Fly.lamp(p, c, range, power) if Fly.lights < 4 and power > 0.05 then Fly.lights += 1; call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", p[1], p[2], p[3], math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), range, power * 0.6 * Fly.power * Fly.bright) end end
local function flame(k) -- the colour of Hogwarts' three flame lights over their life: blue, violet, red-orange
    if k < 0.1 then return Fly.mix({ 0.31, 0.52, 1 }, { 0.67, 0.56, 1 }, k * 10) elseif k < 0.25 then return Fly.mix({ 0.67, 0.56, 1 }, { 1, 0.44, 0.10 }, (k - 0.1) / 0.15) end; return { 1, 0.44, 0.10 }
end
local function flick(x) return 0.84 + 0.11 * math.sin(now() * 12.5 + x) + 0.07 * math.sin(now() * 7.1 + x * 2) end
local function due(s, key, total, t, from, to) -- how many of this layer are born now
    s.n = s.n or {}; local want = t < from and 0 or to <= from and total or math.min(total, math.ceil(total * (t - from) / (to - from))); local n = want - (s.n[key] or 0); s.n[key] = want; return math.max(0, n)
end
local function aside(f, r, u, x, w) return { f[1] + (r[1] * math.cos(x) + u[1] * math.sin(x)) * w, f[2] + (r[2] * math.cos(x) + u[2] * math.sin(x)) * w, f[3] + (r[3] * math.cos(x) + u[3] * math.sin(x)) * w } end
local function times(v, k) return { v[1] * k, v[2] * k, v[3] * k } end
local function axes(f) local r = unit({ f[2], -f[1], 0 }) or { 1, 0, 0 }; return r, { r[2] * f[3], -r[1] * f[3], r[1] * f[2] - r[2] * f[1] } end
local DARK = { 0.20, 0.17, 0.155 }
local JETS, NEAR
local function shoot(b, tip, f, r, u, reach, cone, life, s0, s1, a, o) local x = math.random() * 6.28; local v = times(aside(f, r, u, x, cone * math.sqrt(math.random())), reach * 5 * rnd(0.6, 1.02)); Fly.puff(b, { tip[1] + f[1] * 0.08, tip[2] + f[2] * 0.08, tip[3] + f[3] * 0.08 }, v, life * rnd(0.8, 1.25), s0 * rnd(0.8, 1.2), s1 * rnd(0.75, 1.25), a, o) end
local function bloom(b, tip, f, r, u, reach, from, w, life, s0, s1, a, o) -- the fire that opens up along the way
    local q = reach * rnd(from, 1); local x = math.random() * 6.28; local c = math.cos(x) * w * q / 7; local s = math.sin(x) * w * q / 7
    Fly.puff(b, { tip[1] + f[1] * q + r[1] * c + u[1] * s, tip[2] + f[2] * q + r[2] * c + u[2] * s, tip[3] + f[3] * q + u[3] * s }, { f[1] * 3 + r[1] * c * 3, f[2] * 3 + r[2] * c * 3, f[3] * 3 + u[3] * s * 3 }, life * rnd(0.8, 1.3), s0 * rnd(0.8, 1.2), s1 * rnd(0.75, 1.25), a, o)
end
function Fly.fire(s, l, t, me) -- one click: Hogwarts' flame blast, a quarter of a second long
    local tip = (t < 0.25 or s.q and s.q.ride) and Fly.tip(s.ped) or s.muzzle or s.from; s.muzzle = tip; local f = unit(sub(s.to, tip)) or side(s.from, s.to); local r, u = axes(f); local long = math.clamp(size(sub(s.to, tip)), 0.8, SPELLS[3].range)
    s.g = s.g or {}; veil(s.g, me, tip, f, long); local o = { o = tip, d = f, len = long + 0.4, g = s.g }
    local head, tail = long * (1 - math.exp(-9 * t)) * 1.05, long * math.clamp((t - 0.30) / 0.28, 0, 1) -- it leaves the wand, stands for a moment and runs out
    if tail < long then Fly.hose(s, tip, f, long, math.min(head, long), tail, 1, s.target ~= nil or s.wall) end
    local os = { drag = 2.5, rise = 0.95, tint = DARK, g = s.g }
    for _ = 1, due(s, "haze", 4, t, 0.2, 0.5) do bloom("haze", tip, f, r, u, long, 0.6, 0.15, 1.1, 0.35, 1.0, 0.30, os) end
    for _ = 1, due(s, "spark", 24, t, 0, 0.12) do local x = math.random() * 6.28; local up = math.random() < 0.35; Fly.spark(tip, times(aside(f, r, u, x, 0.09 * math.random()), long * 2.4 * rnd(0.4, 1.35)), up and rnd(0.9, 1.6) or rnd(0.35, 1.1), s.g, nil, up) end
    if t < 0.14 then local k = 1 - t / 0.14; Fly.pic("glow", tip, 0.55, { 0.35, 0.62, 1 }, 0.9 * k); Fly.pic("flare", tip, 0.35, { 0.80, 0.92, 1 }, k) end -- starts blue
    local way = (1 - math.exp(-5 * t)); for i = 1, 2 do local q = long * way * (i == 1 and 0.55 or 0.95); local k = t / 0.94; if k < 1 then Fly.lamp({ tip[1] + f[1] * q, tip[2] + f[2] * q, tip[3] + f[3] * q + 0.2 }, flame(k), 9, (k < 0.25 and 13 or 13 * (1 - (k - 0.25) / 0.75) ^ 1.6) * flick(i)) end end
    s.key = s.key or "cast" .. tostring(s):sub(-6) -- GTA's own flames under the pictures, laid along the blast
    if t < 0.55 then Fly.under(s.g.v[1] > 0 and tip or nil, f, NEAR, t, function(i) local q = long - 0.15; return { tip[1] + f[1] * q, tip[2] + f[2] * q, tip[3] + f[3] * q - 0.1 * i }, 0.10 + 0.08 * i end, (s.target or s.wall) and 2 or 0) end
    if t > 0.2 and not s.looked then s.looked = true -- a wall or the ground in the way: GTA's own small fire there for a moment
        local yes, h; if not s.target then yes, h = Ray.cast(me, tip, { tip[1] + f[1] * (SPELLS[3].range + 0.5), tip[2] + f[2] * (SPELLS[3].range + 0.5), tip[3] + f[3] * (SPELLS[3].range + 0.5) }, 1 + 2 + 16) end
        if yes == true and h and CAR.is(h) then s.wall = true; local p = Fly.landed(tip, { tip[1] + f[1], tip[2] + f[2], tip[3] + f[3] }); if p then Fly.burst(p, s.g); Fly.stick(h, p, 12) end
        elseif yes == true then s.wall = true; Fly.burst({ buffer.readf32(Ray.pos, 0) - f[1] * 0.2, buffer.readf32(Ray.pos, 4) - f[2] * 0.2, buffer.readf32(Ray.pos, 8) - f[3] * 0.2 }, s.g); Fly.ground(me, { buffer.readf32(Ray.pos, 0) - f[1] * 0.3, buffer.readf32(Ray.pos, 4) - f[2] * 0.3, buffer.readf32(Ray.pos, 8) }) end
    end
end
function Fly.burst(p, g, part)
    -- where it hits: 70 flames, 43 smoke clouds and a light of 8 m for a second in Hogwarts. In five parts, one per frame
    local function any(w) return { rnd(-1, 1) * w, rnd(-1, 1) * w, rnd(-0.6, 1) * w } end
    if part == 1 then for _ = 1, 5 do Fly.puff("ball", { p[1] + rnd(-0.2, 0.2), p[2] + rnd(-0.2, 0.2), p[3] + rnd(-0.3, 0.3) }, any(6), rnd(0.45, 0.8), 0.4, rnd(1.0, 1.7), 0.95, { drag = 5, rise = 0.7, g = g }) end
    elseif part == 2 then for _ = 1, 4 do Fly.puff("dir", { p[1], p[2], p[3] }, any(7), rnd(0.45, 0.8), 0.4, rnd(1.0, 1.6), 0.9, { drag = 5, rise = 0.8, g = g }) end
    elseif part == 4 then for _ = 1, 4 do Fly.puff("haze", { p[1], p[2], p[3] + 0.2 }, any(2), rnd(0.9, 1.4), 0.5, 1.4, 0.34, { drag = 3, rise = 0.9, tint = DARK, g = g, old = -0.15 }) end end
    if part == 2 or part == 3 then for _ = 1, 13 do Fly.spark({ p[1], p[2], p[3] }, { rnd(-1, 1) * 6, rnd(-1, 1) * 6, rnd(-0.2, 1) * 6 }, rnd(0.4, 1.2), g) end end
end
function Fly.land.incendio(s, l, a)
    if a >= 1 then return end
    if not s.burst then s.burst = true; if s.seen then Fly.burst(s.to, nil) end end
    if s.seen and a < 0.3 then Fly.pic("glow", s.to, 2.4, l.col, 0.45 * (1 - a / 0.3)) end
    Fly.lamp(s.to, { 1, 0.44, 0.10 }, 10, 13 * (1 - a) ^ 1.4 * flick(5)); return true
end
-- the held stream: the same layers, all the time
-- One narrow jet, not a fan: 12 cm across at the wand, half a metre after 10 m. Its pictures sit on the way itself and move along it, each cycle with other dice, so there is never a gap; it opens up only where it lands.
JETS, NEAR = 42, 0.32 -- pictures along the way; size of GTA's own flame jet, which opens like a fan: kept to the first metre
local function dice(i, c) local x = math.sin(i * 12.9898 + c * 78.233) * 43758.5453; return x - math.floor(x) end
function Fly.across(q) return 0.12 + 0.035 * q end
function Fly.hose(o, tip, d, len, head, tail, a, hit) -- o keeps what must last from frame to frame
    local W, H = Fly.view, Fly.scale; if not W or not H or len < 0.05 then return end
    local r, u = axes(d); local T = now(); local dt = math.min(0.05, T - (o.hoseAt or T)); o.hoseAt = T; local g = o.g
    local late = o.late or d; local m = 1 - math.exp(-dt / 0.07); late = unit({ late[1] + (d[1] - late[1]) * m, late[2] + (d[2] - late[2]) * m, late[3] + (d[3] - late[3]) * m }) or d; o.late = late
    local lx, lu = dot(sub(late, d), r), dot(sub(late, d), u); if Own.ride.on then local w = Own.ride.v; lx -= dot(w, r) * 0.004; lu -= dot(w, u) * 0.004 end; lx, lu = math.clamp(lx, -0.25, 0.25), math.clamp(lu, -0.25, 0.25) -- the wind of the flight bends it back
    local function at(q, x, y) -- the middle of the jet q metres from the wand: it wavers a little, and its belly trails behind when you turn. Both ends stay where they belong
        local k = math.min(1, q / 1.5) * math.clamp((len - q) / 1.2, 0, 1); local b = q * math.sin(math.pi * math.min(1, q / len)) * 0.7
        x = (x or 0) + k * (0.030 * math.sin(q * 1.7 - T * 15) + 0.018 * math.sin(q * 3.1 - T * 23 + 1)) + lx * b; y = (y or 0) + k * (0.026 * math.sin(q * 1.4 - T * 13 + 2) + 0.018 * math.sin(q * 2.7 - T * 21)) + lu * b
        return { tip[1] + d[1] * q + r[1] * x + u[1] * y, tip[2] + d[2] * q + r[2] * x + u[2] * y, tip[3] + d[3] * q + u[3] * y }
    end
    local from, to = math.max(tail, 0.02), math.min(head, len); if to - from < 0.1 then return end
    local ps, open = {}, 1; for i = 0, 11 do local p = at(from + (to - from) * i / 11); ps[i + 1] = p; if i % 3 == 1 then open = math.min(open, shown(g, p[1], p[2], p[3])) end end
    if to >= len * 0.98 and not hit then for i = 1, 3 do table.remove(ps) end end -- nothing there: the hot middle ends before the flames do
    local back = Fly.back; Fly.back = {} -- kept apart: it comes over the smoke and under the splash
    Fly.line(ps, 0.34, { 1, 0.50, 0.12 }, { 1, 0.88, 0.58 }, 0.80 * a * open * flick(2), 1, 0.45, 0, 0.80) -- hot and bright inside
    local way = 0; local p1, p2 = at(from), at(to); local x1, y1 = see(p1[1], p1[2], p1[3]); local x2, y2 = see(p2[1], p2[2], p2[3]); if x1 and x2 then way = math.floor(math.atan2(y1 - y2, (x2 - x1) * 1.78) / (math.pi / 4) + 0.5) % 8 end
    for i = 1, JETS do
        local c = i / JETS + T * 2; local n = math.floor(c); local k = c - n; local q = len * k ^ 1.35
        if q > from and q < to then
            local edge = i % 3 == 0; local w = Fly.across(q); local x = dice(i, n) * 6.28; local e = w * (edge and 0.30 or 0.14) * dice(n, i + 7); local p = at(q, math.cos(x) * e, math.sin(x) * e); local sx, sy, far = see(p[1], p[2], p[3])
            if sx and sx > -0.3 and sx < 1.3 and sy > -0.3 and sy < 1.3 then
                local v = a * (edge and 0.75 or 0.95) * CFG.fireAlpha * math.min(1, k * 14) * (hit and 1 or math.min(1, (1 - k) * 7)) * math.clamp((far - 0.35) / 0.8, 0, 1) * shown(g, p[1], p[2], p[3]) * past(sx, sy, far) * Fly.bright
                if v > 0.02 then
                    local b = edge and "wild" or "jet"; local h = math.min(w * (edge and 1.55 or 1.95) * (0.85 + 0.3 * dice(i + 3, n)) * H / far, 0.30); local turn = edge and i % BOOK.wild[2] or (way + (i % 4 == 1 and 1 or i % 4 == 2 and 7 or 0)) % 8
                    local z = (edge and 0.15 or 0.08) * (BOOK[b][1] - 1) + (edge and 0.45 or 0.42) * k * (BOOK[b][1] - 1) + dice(i, n + 5); local y = math.floor(z); z -= y; y = math.min(y, BOOK[b][1] - 2)
                    if z > 0.04 then Fly.add({ b .. "_" .. (y + 2) .. "_" .. turn, sx, sy, h, h, WARM[1], WARM[2], WARM[3], math.min(1, v * z * (2 - z)) }) end
                    z = 1 - z; if z > 0.04 then Fly.add({ b .. "_" .. (y + 1) .. "_" .. turn, sx, sy, h, h, WARM[1], WARM[2], WARM[3], math.min(1, v * z * (2 - z)) }) end
                end
            end
        end
    end
    for i = 1, 11 do local q = from + (to - from) * (i / 11) ^ 1.35 * (hit and 1 or 0.86); local p = at(q); Fly.pic("glow", p, Fly.across(q) * 1.15, { 1, 0.80, 0.42 }, 0.62 * a * open * flick(i) * (function() local x, y, z = see(p[1], p[2], p[3]); return x and past(x, y, z) or 0 end)()) end -- the hot middle, over the flames
    Fly.jetRows = Fly.jetRows or {}; for _, l in ipairs(Fly.back) do table.insert(Fly.jetRows, l) end; Fly.back = back
end
function Fly.splash(p, n, g, d) -- where the jet lands it opens up along the surface, away from the middle
    local r, u = axes(n); local x = math.random() * 6.28; local v = times(aside({ n[1] * 0.25 + d[1] * 0.05, n[2] * 0.25 + d[2] * 0.05, n[3] * 0.25 + d[3] * 0.05 }, r, u, x, 1), rnd(2.0, 4.6)); local b = math.random(); b = b < 0.45 and "wild" or b < 0.8 and "dir" or "lick"
    Fly.puff(b, { p[1] + n[1] * 0.10, p[2] + n[2] * 0.10, p[3] + n[3] * 0.10 }, v, rnd(0.30, 0.52), 0.28, rnd(0.6, 0.95), 0.92, { drag = 5.5, rise = 0.9, g = g })
end
local RATE = { splash = 24, tail = 7, haze = 3, spark = 26 }
function Fly.stream(f, me)
    local tip, d, len = f.tip, f.dir, f.len; local r, u = axes(d); local t = now(); local dt = math.min(0.05, t - (f.blowAt or t - 0.0167)); f.blowAt = t; f.g = f.g or {}; f.owe = f.owe or {}
    local hit = f.want < SPELLS[3].range - 0.15; local there = hit and len > f.want - 0.35; local p = { tip[1] + d[1] * len, tip[2] + d[2] * len, tip[3] + d[3] * len }; local n = f.nor or { -d[1], -d[2], -d[3] }
    veil(f.g, me, tip, d, len); local os = { drag = 2.5, rise = 0.95, tint = DARK, g = f.g }
    for b, m in pairs(RATE) do
        f.owe[b] = (f.owe[b] or 0) + m * dt
        while f.owe[b] >= 1 do f.owe[b] -= 1
            if b == "splash" then if there then Fly.splash(p, n, f.g, d) end
            elseif b == "tail" then if not hit then bloom("wild", tip, d, r, u, len, 0.90, 0.05, 0.30, 0.30, 0.48, 0.7, { drag = 3, rise = 0.25, g = f.g }) end
            elseif b == "haze" then if not hit then Fly.puff("haze", { p[1] + d[1] * 0.4, p[2] + d[2] * 0.4, p[3] + d[3] * 0.4 }, { d[1] * 2, d[2] * 2, 0.5 }, rnd(0.6, 0.9), 0.25, 0.6, 0.22, os) else Fly.puff("haze", { p[1] + n[1] * 0.2, p[2] + n[2] * 0.2, p[3] + n[3] * 0.2 + 0.15 }, { n[1] * 0.6 + rnd(-0.3, 0.3), n[2] * 0.6 + rnd(-0.3, 0.3), 0.8 }, rnd(0.9, 1.3), 0.35, 1.1, 0.30, os) end
            else Fly.spark(tip, times(aside(d, r, u, math.random() * 6.28, 0.07 * math.random()), 24 * rnd(0.5, 1.3)), rnd(0.3, 0.8), f.g, nil, math.random() < 0.25) end
        end
    end
    Fly.hose(f, tip, d, len, len, 0, math.min(1, (t - f.at) * 8 + 0.3), hit)
    Fly.pic("glow", tip, 0.40, { 0.45, 0.66, 1 }, 0.6 * flick(1)); Fly.pic("flare", tip, 0.24, { 0.85, 0.94, 1 }, 0.8)
    if there then Fly.pic("glow", { p[1] + n[1] * 0.12, p[2] + n[2] * 0.12, p[3] + n[3] * 0.12 }, 1.1, Fly.look.incendio.col, 0.42 * CFG.fireAlpha * flick(3) * f.g.v[4]); table.insert(Fly.cores, { { p[1] + n[1] * 0.1, p[2] + n[2] * 0.1, p[3] + n[3] * 0.1 }, 0.5, 0.6 * flick(9) * f.g.v[4] }) end
    for i = 1, 2 do local q = len * (i == 1 and 0.4 or 0.95); Fly.lamp({ tip[1] + d[1] * q, tip[2] + d[2] * q, tip[3] + d[3] * q + 0.2 }, { 1, 0.44, 0.10 }, 9, 11 * flick(i)) end
    Fly.gta("heat", "haze", { tip[1] + d[1] * len * 0.55, tip[2] + d[2] * len * 0.55, tip[3] + d[3] * len * 0.55 }, 0.8, nil, nil, 0.4) -- the only thing here that really bends the picture behind it
    Fly.under(tip, d, NEAR, t - f.at + 0.6, function(i) local q = len - 0.15; return { tip[1] + d[1] * q, tip[2] + d[2] * q, tip[3] + d[3] * q - 0.08 * i }, 0.10 + 0.08 * i end, there and 2 or 0)
    if len < SPELLS[3].range - 0.6 and t >= (f.groundAt or 0) then f.groundAt = t + 0.6; Fly.ground(me, { tip[1] + d[1] * (len - 0.3), tip[2] + d[2] * (len - 0.3), tip[3] + d[3] * (len - 0.3) }) end
end
-- fire that sticks to a vehicle where the jet met it: kept in the vehicle's own directions, so it goes where the vehicle goes, and grows from that spot
Fly.stuck = {}
local function own(v, x, y, z) return call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", v, x, y, z) end
function Fly.axes(v) -- where the vehicle is and its own three directions
    local ox, oy, oz = own(v, 0, 0, 0); if not ox then return nil end; local b = { { ox, oy, oz } }
    for i = 1, 3 do local x, y, z = own(v, i == 1 and 1 or 0, i == 2 and 1 or 0, i == 3 and 1 or 0); if not x then return nil end; b[i + 1] = { x - ox, y - oy, z - oz } end
    return b
end
function Fly.inside(b, p) local d = sub(p, b[1]); return { dot(d, b[2]), dot(d, b[3]), dot(d, b[4]) } end
function Fly.outside(b, q) local o = { 0, 0, 0 }; for i = 1, 3 do o[i] = b[1][i] + b[2][i] * q[1] + b[3][i] * q[2] + b[4][i] * q[3] end; return o end
local GROW = { { 0, 0, 0, 1 }, { 1.2, 0.55, 0.08, 0.8 }, { 2.4, -0.6, 0.10, 0.85 }, { 4.0, 1.15, 0.15, 0.9 }, { 5.2, -1.2, 0.12, 0.8 } } -- s after the first flame, m along the vehicle, m up, size
local function tongues(c, q, at, along, up, big) -- three flames of different sizes instead of one large picture. The two larger ones are Hogwarts' rising tongues, which begin softly; "burn" ends in a hard straight foot, so it stays small
    for k, s in ipairs({ 1.10, 0.82, 0.34 }) do
        table.insert(c.list, { q = { q[1], math.clamp(q[2] + along + (k == 1 and 0 or k == 2 and 0.27 or -0.25) + rnd(-0.06, 0.06), -c.half, c.half), q[3] + up + (k == 1 and 0 or rnd(-0.08, 0.10)) },
            at = at + (k - 1) * 0.35, size = s * big * rnd(0.92, 1.08), seed = math.random(), book = k == 3 and "burn" or "lick", tries = 0, first = k == 1 }) end
end
function Fly.stick(v, p, long)
    local b = Fly.axes(v); if not b then return end; local q = Fly.inside(b, p); local t = now()
    for _, c in ipairs(Fly.stuck) do if c.v == v then c.till = math.max(c.till, t + long)
        if size(sub(c.q, q)) >= 0.7 and c.more < 2 then c.more += 1; tongues(c, q, t, 0, 0, 0.9) end; return end end
    if #Fly.stuck >= 3 then table.remove(Fly.stuck, 1) end
    local c = { v = v, q = q, at = t, till = t + long, half = math.max(CAR.half(v), 1.5) * 0.8, more = 0, list = {} }
    for _, e in ipairs(GROW) do tongues(c, q, t + e[1], e[2], e[3], e[4]) end; table.insert(Fly.stuck, c)
end
function Fly.lay(c, b, e, me) -- where the look from the camera to this flame meets the bodywork: there it burns. Nothing of the vehicle there: no flame
    e.tries += 1; e.again = now() + 0.3; local w = Fly.outside(b, e.q); local d = unit(sub(w, Cam.p))
    local yes, h = Ray.cast(me, Cam.p, { w[1] + d[1] * 1.6, w[2] + d[2] * 1.6, w[3] + d[3] * 1.6 }, Ray.ALL); if not (yes and h == c.v) then return end
    local p = { buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) }; if size(sub(p, w)) > 0.9 then return end
    local n = { buffer.readf32(Ray.nor, 0), buffer.readf32(Ray.nor, 4), buffer.readf32(Ray.nor, 8) }; if size(n) < 0.5 or dot(n, d) > 0 then n = { -d[1], -d[2], -d[3] } end
    e.on = Fly.inside(b, { p[1] + n[1] * 0.03, p[2] + n[2] * 0.03, p[3] + n[3] * 0.03 }); e.n = { dot(n, b[2]), dot(n, b[3]), dot(n, b[4]) }; e.at = math.max(e.at, now())
end
function Fly.stuckDraw(me)
    local asked = false -- one look a frame
    for i = #Fly.stuck, 1, -1 do local c = Fly.stuck[i]; local t = now(); local b = t <= c.till and exists(c.v) and Fly.axes(c.v)
        if not b then table.remove(Fly.stuck, i)
        elseif Fly.view then
            if t >= (c.look or 0) then c.look = t + 0.25; local w = Fly.outside(b, c.q); c.behind = Fly.hidden({ w[1], w[2], w[3] + 0.2 }, me) end; c.vis = (c.vis or 1) + ((c.behind and 0 or 1) - (c.vis or 1)) * 0.12
            local lit = 0
            for n, e in ipairs(c.list) do local age = t - e.at
                if age > 0 and not e.on and e.tries < 4 and not asked and t >= (e.again or 0) then asked = true; Fly.lay(c, b, e, me); age = t - e.at end
                if age > 0 and e.on then local w = Fly.outside(b, e.on); lit += 1
                    local gone = math.clamp((c.till - t - e.seed * 0.8) / 1.5, 0, 1); local breath = 0.5 + 0.5 * math.sin(t * (1.6 + e.seed) + e.seed * 40)
                    local wide = e.size * (0.45 + 0.55 * math.min(1, age / 3)) * (0.86 + 0.18 * breath); local sx, sy, far = see(w[1], w[2], w[3] + wide * 0.30)
                    if sx and c.vis > 0.03 then
                        local eye = unit(sub(Cam.p, w)); local face = math.clamp((eye[1] * (b[2][1] * e.n[1] + b[3][1] * e.n[2] + b[4][1] * e.n[3]) + eye[2] * (b[2][2] * e.n[1] + b[3][2] * e.n[2] + b[4][2] * e.n[3]) + eye[3] * (b[2][3] * e.n[1] + b[3][3] * e.n[2] + b[4][3] * e.n[3]) + 0.10) / 0.35, 0, 1) -- a side that turns away takes its flames with it
                        local B = BOOK[e.book]; local f = ((t * 0.8 + e.seed) % 1) * B[1]; local k = math.floor(f); f -= k; local h = math.min(wide * Fly.scale / far, 0.4)
                        local a = 0.74 * CFG.fireAlpha * c.vis * gone * face * math.min(1, age / 0.8) * (0.70 + 0.30 * breath) * Fly.bright * math.clamp((far - 0.4) / 0.6, 0, 1); local turn = "_" .. n % B[2]
                        if a > 0.01 then
                            if e.first then Fly.pic("glow", { w[1], w[2], w[3] + wide * 0.25 }, wide * 1.7, { 1, 0.50, 0.16 }, 0.11 * c.vis * gone * face * math.min(1, age / 0.8)) end -- a soft light on the paint, so the flames have no hard end
                            Fly.add({ e.book .. "_" .. (k + 1) % B[1] + 1 .. turn, sx, sy, h, h, 1, 0.80, 0.52, a * f * (2 - f) }); f = 1 - f; Fly.add({ e.book .. "_" .. k + 1 .. turn, sx, sy, h, h, 1, 0.80, 0.52, a * f * (2 - f) })
                        end
                    end
                    if i == #Fly.stuck and (n == 1 or n == 10) then Fly.gta("stuck" .. (n == 1 and 1 or 4), "fire", w, n == 1 and 0.18 or 0.26) end -- GTA's own flames at the same place
                    if lit == 1 then Fly.lamp({ w[1], w[2], w[3] + 0.4 }, { 1, 0.44, 0.10 }, 6, (3 + 4 * math.min(1, age / 5)) * flick(i + 6) * gone) end
                end
            end
        end
    end
end
-- someone who burns: Hogwarts puts its torch pictures on arms, body, head and feet
local SPOT = { { "SKEL_Pelvis", 0.75, 0.10 }, { "SKEL_Spine3", 0.85, 0.15 }, { "SKEL_Head", 0.55, 0.12 }, { "SKEL_L_Forearm", 0.45, 0.05 }, { "SKEL_R_Forearm", 0.45, 0.05 }, { "SKEL_L_Foot", 0.40, 0.08 }, { "SKEL_R_Foot", 0.40, 0.08 } }
function Fly.burning(p, b, n, me)
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true); if not x or not Fly.view then return end
    if now() >= (b.lookAt or 0) then b.lookAt = now() + 0.25; b.behind = Fly.hidden({ x, y, z }, me) end; b.vis = (b.vis or 0) + ((b.behind and 0 or 1) - (b.vis or 0)) * 0.12
    if n <= 2 then Fly.lamp({ x, y, z + 0.2 }, { 1, 0.44, 0.10 }, 5, 5 * flick(n)) end
    if b.vis < 0.03 then return end
    for i = 1, n <= 2 and 7 or 2 do local q = SPOT[i]; local c = bonePoint(p, q[1])
        if c then local sx, sy, far = see(c[1], c[2], c[3] + q[2] * 0.5 + q[3] - 0.15)
            if sx then local f = ((now() * (BOOK.burn[1] == 36 and 0.5 or 0.8) + i * 0.37 + n * 0.21) % 1) * BOOK.burn[1]; local k = math.floor(f); f -= k; local h = math.min(q[2] * (n > 2 and 1.5 or 1.15) * Fly.scale / far, 0.5); local a = 0.8 * CFG.fireAlpha * b.vis * Fly.bright * math.clamp((far - 0.4) / 0.6, 0, 1); local turn = "_" .. i % BOOK.burn[2]
                Fly.add({ "burn_" .. (k + 1) % BOOK.burn[1] + 1 .. turn, sx, sy, h, h, 1, 0.80, 0.52, a * f * (2 - f) }); f = 1 - f; Fly.add({ "burn_" .. k + 1 .. turn, sx, sy, h, h, 1, 0.80, 0.52, a * f * (2 - f) }) end
        end
    end
    if now() >= (b.puffAt or 0) then b.puffAt = now() + (n <= 2 and 0.14 or 0.4)
        Fly.puff("haze", { x + rnd(-0.2, 0.2), y + rnd(-0.2, 0.2), z + 0.7 }, { 0, 0, 1 }, rnd(1, 1.5), 0.5, 1.3, 0.34 * b.vis, { drag = 1, rise = 0.6, tint = DARK }); Fly.puff("lick", { x + rnd(-0.25, 0.25), y + rnd(-0.25, 0.25), z + rnd(-0.6, 0.4) }, { 0, 0, 1.4 }, rnd(0.4, 0.6), 0.4, 0.8, 0.8 * b.vis, { drag = 1 }); Fly.spark({ x, y, z + rnd(-0.3, 0.5) }, { rnd(-1, 1), rnd(-1, 1), rnd(1.5, 3.5) }, rnd(0.5, 1)) end
end
function Fly.struck(c, o, wide) -- what the green bolt holds on to: Hogwarts' green light and sparks
    local l = Fly.look.avada; local t = now(); local a = 0.86 + 0.14 * math.sin(t * 11)
    Fly.pic("glow", c, 1.5 * wide, l.col, 0.42 * a); Fly.pic("flare", c, 0.7 * wide * a, l.core, 0.8)
    if t >= (o.sparkAt or 0) then o.sparkAt = t + 0.05; Fly.spark(c, { rnd(-1, 1) * 4, rnd(-1, 1) * 4, rnd(-0.5, 1) * 4 }, rnd(0.25, 0.6), nil, { 0.62, 1, 0.68 }) end
    Fly.lamp(c, { 0.42, 1, 0.39 }, 8, 9 * a); Fly.gta("struck", "crackle", c, 0.5 * wide, nil, { 0.42, 1, 0.39 }); Fly.gta("struck2", "sparks", c, 0.35 * wide, nil, { 0.42, 1, 0.39 })
end
-- GTA's own particle effects under the pictures: fire, heat haze, smoke, sparks and dust with real depth, drawn by the game itself.
-- { pack, effect }. Where the names come from: S = GTA's own scripts start it that way, V = VISE's menu uses it, M = another VISE mod uses it. Only the live game shows whether they can be seen
local G = { on = {}, bad = {}, told = {}, once = 0, most = 6, level = 1, FX = {
    fire = { "ent_core_amb", "ent_amb_fire_bonfire" },      -- S V M
    flame = { "exp_core", "exp_sht_flame" },                -- D: GTA's own list of explosions uses it for its flame jet (7.5 s, size 1.5); pack as for exp_sht_steam beside it (M)
    torch = { "core", "ent_amb_fire_torch" },               -- V
    haze = { "ent_core_amb", "ent_amb_heathaze" },          -- M
    smoke = { "core", "veh_engine_smoke_plane" },           -- V
    crackle = { "core", "ent_amb_electric_crackle" },       -- V
    arcs = { "core", "ent_amb_electric_sparks_lrg" },       -- known to the game in the 23 December test
    sparks = { "core", "ent_anm_electric_sparks_burst_loop" }, -- V
    wash = { "core", "veh_air_downwash_dirt" },             -- V
    clang = { "core", "col_bang_metal" }, stone = { "core", "col_bang_concrete" }, dust = { "core", "debris_dust" } } } -- M, these play once
Fly.G = G; G.queue = {}
local function hash(n) local h = vise.joaat(n); return h >= 2 ^ 31 and h - 2 ^ 32 or h end -- these calls take signed numbers
local function pack(name) -- true when the effect can be started now
    local f = G.FX[name]; if not CFG.gtaFire or not f or (G.bad[name] or 0) >= 2 then return nil end
    if call("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", vise.joaat(f[1])) ~= true then
        if now() >= (G["ask" .. f[1]] or 0) then G["ask" .. f[1]] = now() + 2; call("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", vise.joaat(f[1])) end
        return nil
    end
    call("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", vise.joaat(f[1])); return f
end
local function start(name, p, a, scale)
    local f = pack(name); if not f then return nil end; did("effect " .. f[2])
    local h = call("GRAPHICS::_START_PTFX_LOOPED_AT_COORD", "i32,v3,v3,f32,b,b,b,b,i32->i32", hash(f[2]), p[1], p[2], p[3], a[1], a[2], a[3], scale, false, false, false, true, 0)
    if type(h) ~= "number" or h <= 0 then G.bad[name] = (G.bad[name] or 0) + 1; log(string.format("GTA effect %s (%s): did not start (%s)%s", f[2], f[1], tostring(h), G.bad[name] >= 2 and ", only the drawn pictures from here on" or "")); return nil end
    return h
end
function Fly.lean(d) return { math.asin(math.clamp(d[3], -1, 1)) - math.pi / 2, 0, math.atan2(-d[1], d[2]) } end -- turns an effect that rises so that it goes along d
function Fly.gta(key, name, p, scale, d, tint, keep) -- called every frame while it should be there; stops by itself 0.15 s after the last call
    local g = G.on[key]; local a = d and Fly.lean(d) or { 0, 0, 0 }
    if g and g.name == name then
        g.till = now() + (keep or 0.15); if size(sub(p, g.p)) > 0.02 or g.a[3] ~= a[3] or g.a[1] ~= a[1] then g.p, g.a = p, a; call("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", "i32,v3,v3->", g.h, p[1], p[2], p[3], a[1], a[2], a[3]) end
        return
    end
    if now() < (G.gap or 0) then if keep then local w = { key, name, p, scale, d, tint, keep, now() + 0.5 }; for i, o in ipairs(G.queue) do if o[1] == key then w[8] = o[8]; G.queue[i] = w; return end end; table.insert(G.queue, w) end; return end -- one new effect at a time; those asked for only once wait for their turn
    local n = 0; for _ in pairs(G.on) do n += 1 end; if n >= G.most or now() < (G.next or 0) then return end
    local h = start(name, p, a, scale); if not h then G.next = now() + 0.1; return end; G.gap = now() + 0.07
    if tint then call("GRAPHICS::SET_PARTICLE_FX_LOOPED_COLOUR", "i32,f32,f32,f32,b->", h, tint[1], tint[2], tint[3], false) end
    if name == "fire" and string.sub(key, 1, 6) == "ground" then call("GRAPHICS::SET_PARTICLE_FX_LOOPED_ALPHA", "i32,f32->", h, CFG.fireAlpha) end -- the ones that stay on the ground: GTA's real flames show through
    if g then G.stop(g) end; G.on[key] = { h = h, name = name, p = p, a = a, till = now() + (keep or 0.15), look = now() + 0.12, tint = tint ~= nil }
end
function Fly.jet(key, p, d, scale) if (G.bad.flame or 0) < 2 then Fly.gta(key, "flame", p, scale, d) else Fly.gta(key, "torch", p, scale * 0.7, d) end end -- GTA's flame jet, or its torch where that one does not start
-- GTA's fire under a cast: one jet for the click and the hold together, never two; the fires come after it one by one, because everything at once is what made the graphics card stall in v0.10
G.HOW = { "jet and two fires", "two fires, no jet", "one fire" }
function Fly.under(tip, d, scale, t, at, most) -- most: how many fires, 0 = the jet alone
    local l = G.level; if G.cut and now() < G.cut then l = math.max(l, 2) end
    if l == 1 and tip then Fly.jet("jet", tip, d, scale) end
    for i = 1, math.min(most or 2, l == 3 and 1 or 2) do if t > 0.12 + 0.14 * i then local p, w = at(i); Fly.gta("under" .. i, "fire", p, w, d) end end
end
function G.slow(ms, base) -- three slow frames in a row while the fire is on: the jet goes at once; the second time it stays away until the next game start
    table.clear(G.queue); G.cut = now() + 1; for _, k in ipairs({ "emb", "jet", "under2" }) do local g = G.on[k]; if g then G.stop(g, true); G.on[k] = nil end end
    G.overs = (G.overs or 0) + 1; local down = G.overs >= 2 and G.level < 3; if down or G.overs <= 2 then log(string.format("GTA's fire (%s) is too heavy: %.0f ms a frame, normal is %.0f; %s", G.HOW[G.level], ms, base, down and "from now on " .. G.HOW[G.level + 1] or "cut short this time")) end; if down then G.level += 1; G.overs = 0 end
end
function Fly.once(name, p, scale) -- a short one that ends by itself
    if now() < G.once then return end; local f = pack(name); if not f then return end; G.once = now() + 0.05
    local r = call("GRAPHICS::_TRIGGER_PARTICLE_FX_NON_LOOPED_AT_COORD", "i32,v3,v3,f32,b,b,b,b,i32->i32", hash(f[2]), p[1], p[2], p[3], 0, 0, 0, scale, false, false, false, true, 0)
    if not G.told[name] then G.told[name] = true; log(string.format("GTA effect %s (%s): played once, the game answers %s (it answers 0 either way)", f[2], f[1], tostring(r))) end
end
function G.stop(g, hard) call("GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", g.h, false); if hard then call("GRAPHICS::REMOVE_PARTICLE_FX", "i32,b->", g.h, false) end end
function Fly.ground(me, p, name, scale) -- fire that stays on the ground for a moment. Only to look at: it burns nobody
    if not CFG.gtaFire or Ray.cast(me, { p[1], p[2], p[3] + 0.3 }, { p[1], p[2], p[3] - 1.2 }, 1 + 16) ~= true then return end
    local at = { buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) }; local n, free = 0, nil
    for i = 1, 3 do local g = G.on["ground" .. i]; if g then n += 1; if size(sub(g.p, at)) < 1 then g.till = now() + 2.5; return end else free = free or i end end
    if free then Fly.gta("ground" .. free, name or "fire", at, scale or 0.3, nil, nil, 2.5) end
end
function Fly.groundTick(all)
    if CFG.gtaFire and not G.asked and not all then G.asked = true; Fly.G = G; for _, n in ipairs({ "ent_core", "ent_core_amb", "core", "exp_core" }) do call("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", vise.joaat(n)) end end
    if all then table.clear(G.queue) else while G.queue[1] and now() > G.queue[1][8] do table.remove(G.queue, 1) end; if G.queue[1] and now() >= (G.gap or 0) then local w = table.remove(G.queue, 1); Fly.gta(w[1], w[2], w[3], w[4], w[5], w[6], w[7]) end end
    for k, g in pairs(table.clone(G.on)) do
        if g.look and now() >= g.look then g.look = nil; if not G.told[g.name] then G.told[g.name] = true; local f = G.FX[g.name]; log(string.format("GTA effect %s (%s): id %d, there: %s%s", f[2], f[1], g.h, tostring(call("GRAPHICS::DOES_PARTICLE_FX_LOOPED_EXIST", "i32->b", g.h)), g.tint and ", asked for another colour" or "")) end end
        if all or now() >= g.till then G.stop(g, all); G.on[k] = nil
        elseif G.JOB[g.name] and now() >= (g.alive or g.look or 0) + 0.3 then g.alive = now(); if call("GRAPHICS::DOES_PARTICLE_FX_LOOPED_EXIST", "i32->b", g.h) ~= true then G.on[k] = nil end end -- a short one that is over may start again
    end
    if not all and not CFG.gtaTry then return end
    if not all and G.try ~= false and #Fly.live == 0 and #Q == 0 and next(G.on) == nil and now() >= (G.tryAt or now() + 1) then G.probe() elseif not G.tryAt then G.tryAt = now() + 3 end
end
-- once per game start, with the wand out and nothing going on: which other effect names does the game know? Started very small, 30 m under the ground, and taken away at once. Only the log uses the answer
-- what each job can use, best first. Names: found in GTA's own effect tables (24 December), by trying words against the numbers there
G.JOB = {
    zap = { "avada", { "ent_amb_electric_sparks", 0.8 }, { "ent_sht_electric_sparks", 0.8 }, { "ent_dst_electric_atm", 0.7 }, { "ent_brk_electric_spark", 0.8 }, { "ent_amb_electric_sparks_lrg", 0.7 }, { "ent_amb_electric_crackle", 0.8 } },
    embers = { "incendio", { "ent_sht_embers", 0.8 }, { "ent_sht_sparks", 0.7 }, { "ent_amb_fire_sparkler", 0.6 }, { "ent_anm_fire_lighter_sparks", 1.0 } },
    blaze = { "incendio", { "ent_brk_fire_barrel", 0.5 }, { "ent_amb_fire_barrel", 0.5 }, { "ent_amb_fire_firepit", 0.45 } },
    motes = { "levioso", { "ent_amb_dust_motes", 0.7 }, { "ent_amb_insects_fireflies", 0.5 }, { "ent_amb_dust_falling", 0.6 }, { "ent_amb_wind_dust_sm", 0.4 } },
    kick = { "accio", { "ent_col_dust_gen", 0.8 }, { "ent_dst_dust", 0.6 }, { "ent_amb_wind_dust_lrg", 0.3 } },
}
G.TINT = { avada = { 0.42, 1, 0.39 }, levioso = { 0.62, 0.45, 1 }, accio = { 1, 0.85, 0.60 } }
G.ORDER = { "zap", "embers", "blaze", "motes", "kick" }
G.known, G.mine, G.TRY = {}, {}, {}
for _, j in ipairs(G.ORDER) do for i = 2, #G.JOB[j] do for _, p in ipairs({ "ent_core", "core", "ent_core_amb" }) do table.insert(G.TRY, { p, G.JOB[j][i][1] }) end end
    local yes, was = pcall(vise.storage.get, "fx_" .. j); if yes and type(was) == "string" then G.mine[j] = was end end
table.insert(G.TRY, { "core", "not_a_real_effect" })
function G.probe()
    G.tryAt = now() + 0.05; G.try = (G.try or 0) + 1; while G.TRY[G.try] and G.known[G.TRY[G.try][2]] do G.try += 1 end; local f = G.TRY[G.try] -- one pack that has it is enough
    if not f then G.try = false; for _, j in ipairs(G.ORDER) do local e = G.use(j); log("GTA effect for " .. G.JOB[j][1] .. " (" .. j .. "): " .. (e and G.FX[j][1] .. "/" .. e[1] .. (G.mine[j] == e[1] and ", your choice" or "") or "none known, it stays as it was in v0.12")) end; log("GTA effect names the game knows: " .. (G.yes or "none") .. " | unknown: " .. (G.no or "none")); return end
    local h = f[1]; if call("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", vise.joaat(h)) ~= true then G.no = (G.no and G.no .. ", " or "") .. h .. "/" .. f[2] .. " (pack not loaded)"; return end
    local p = Cam.p; if not p then return end; call("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", vise.joaat(h))
    local id = call("GRAPHICS::_START_PTFX_LOOPED_AT_COORD", "i32,v3,v3,f32,b,b,b,b,i32->i32", hash(f[2]), p[1], p[2], p[3] - 30, 0, 0, 0, 0.01, false, false, false, true, 0)
    if type(id) == "number" and id > 0 then G.known[f[2]] = h; G.yes = (G.yes and G.yes .. ", " or "") .. h .. "/" .. f[2]; G.stop({ h = id }, true) else G.no = (G.no and G.no .. ", " or "") .. h .. "/" .. f[2] end
end
-- the other three: Hogwarts' moving wisps, crackle and ink, with drag, soft ends and walls that hide them, as for the fire
local GREEN, BLACK = { 0.10, 0.30, 0.13 }, { 0.03, 0.07, 0.04 }
local function tone(l, k) return Fly.mix(l.col, l.core, k) end
function Fly.wisp(kind, p, l, v, w, life, a, g) Fly.puff(kind, p, v, life * rnd(0.8, 1.25), w * 0.45, w * rnd(0.9, 1.3), a, { drag = 2.5, rise = 0.12, tint = tone(l, rnd(0.25, 0.75)), g = g }) end
function Fly.trail(o, a, b, l, rate, pull) -- wisps and sparks born along the way from a to b; pull: m/s along it, below 0 back to the wand
    local t = now(); local dt = math.min(0.05, t - (o.trailAt or t - 0.0167)); o.trailAt = t; o.trailOwe = (o.trailOwe or 0) + rate * dt; local d = sub(b, a); local len = size(d); if len < 0.4 then return end; local f = unit(d)
    o.vg = o.vg or {}; veil(o.vg, Fly.me, a, f, len)
    while o.trailOwe >= 1 do o.trailOwe -= 1
        local q = math.random(); local c = { a[1] + d[1] * q + rnd(-0.07, 0.07), a[2] + d[2] * q + rnd(-0.07, 0.07), a[3] + d[3] * q + rnd(-0.07, 0.07) }; local v = { f[1] * pull + rnd(-0.4, 0.4), f[2] * pull + rnd(-0.4, 0.4), f[3] * pull + rnd(-0.3, 0.5) }
        Fly.wisp(math.random() < 0.65 and "whisp" or "soft", c, l, v, rnd(0.28, 0.55), 0.5, 0.75, o.vg)
        if math.random() < 0.7 then local up = math.random() < 0.65; Fly.spark(c, { v[1] * 1.5, v[2] * 1.5, v[3] * 1.5 + rnd(0, 0.8) }, up and rnd(0.7, 1.4) or rnd(0.3, 0.7), o.vg, tone(l, rnd(0.35, 0.8)), up) end
    end
end
function Fly.swirl(o, p, l, rate, w) -- wisps that turn round someone who is held
    local t = now(); if t < (o.swirlAt or 0) then return end; o.swirlAt = t + 1 / rate; local x = t * 4.2 + math.random() * 0.8; local h = rnd(-0.7, 0.7)
    Fly.wisp("whisp", { p[1] + math.cos(x) * w, p[2] + math.sin(x) * w, p[3] + h }, l, { -math.sin(x) * 2.2, math.cos(x) * 2.2, 0.5 }, 0.7, 0.65, 0.7); if math.random() < 0.5 then Fly.spark({ p[1] + math.cos(x) * w, p[2] + math.sin(x) * w, p[3] + h }, { -math.sin(x) * 2, math.cos(x) * 2, 1.2 }, 0.6, nil, tone(l, 0.6)) end
end
local flyOf = {}; for _, n in ipairs({ "levioso", "accio", "avada" }) do flyOf[n] = Fly.draw[n]
    Fly.draw[n] = function(s, l, d, len, f, r, u, t) flyOf[n](s, l, d, len, f, r, u, t)
        local back = math.max(0, d - (n == "avada" and 30 or 5)); if s.fade > 0.3 then Fly.trail(s, Fly.mix(s.from, s.to, back / len), Fly.mix(s.from, s.to, d / len), l, n == "avada" and 34 or 60, n == "accio" and -3 or 0.8) end
        if n == "avada" and now() >= (s.arcAt or 0) then s.arcAt = now() + 0.09; local q = math.random() * d / len; Fly.wisp("arc", Fly.mix(s.from, s.to, q), l, { 0, 0, 0 }, 0.45, 0.14, 0.4 * s.fade); Fly.wisp("arc", s.from, l, { 0, 0, 0 }, 0.3, 0.12, 0.5 * s.fade) end
    end
end
local landOf = { levioso = Fly.land.levioso, accio = Fly.land.accio, avada = Fly.land.avada }
local function open(p, l, kind, n, speed, w, life, a) for i = 1, n do local x = i / n * 6.2832 + rnd(-0.3, 0.3); local v = {}; for k = 1, 3 do v[k] = (Fly.r[k] * math.cos(x) + Fly.u[k] * math.sin(x)) * speed * rnd(0.6, 1.2) end; Fly.wisp(kind, { p[1] + v[1] * 0.04, p[2] + v[2] * 0.04, p[3] + v[3] * 0.04 }, l, v, w, life, a) end end
function Fly.land.levioso(s, l, a)
    if s.seen and not s.opened then s.opened = true; open(s.to, l, "whisp", 9, 3.2, 0.9, 0.6, 0.85); open(s.to, l, "curl", 2, 0.4, 1.5, 0.55, 0.7); for _ = 1, 22 do Fly.spark(s.to, { rnd(-1, 1) * 3, rnd(-1, 1) * 3, rnd(-0.2, 1) * 3.5 }, rnd(0.4, 0.9), nil, tone(l, 0.6)) end; Fly.ground(Fly.me, s.to, "wash", 0.25) end
    return landOf.levioso(s, l, a)
end
function Fly.land.accio(s, l, a)
    if s.seen and not s.opened then s.opened = true; open(s.to, l, "whisp", 7, 1.6, 0.8, 0.5, 0.8); open(s.to, l, "soft", 3, 0.8, 1.1, 0.45, 0.8); local f = unit(sub(s.from, s.to)) or { 0, 0, 1 }; for _ = 1, 22 do Fly.spark(s.to, { f[1] * rnd(3, 9) + rnd(-1, 1), f[2] * rnd(3, 9) + rnd(-1, 1), f[3] * rnd(3, 9) + rnd(-1, 1) }, rnd(0.3, 0.8), nil, tone(l, 0.6)) end; Fly.once("dust", { s.to[1], s.to[2], s.to[3] - 0.9 }, 0.6) end
    return landOf.accio(s, l, a)
end
function Fly.land.avada(s, l, a)
    if s.seen and not s.opened then s.opened = true
        local deep = { col = l.col, core = Fly.mix(l.col, l.core, 0.35) }; open(s.to, deep, "arc", 2, 0.3, 2.6, 0.32, 0.42); open(s.to, deep, "arc", 1, 0.1, 1.0, 0.22, 0.8); open(s.to, deep, "whisp", 9, 6, 1.1, 0.6, 0.8); open(s.to, l, "ink", 5, 3, 1.3, 0.55, 0.8)
        for i = 1, 14 do Fly.puff("haze", { s.to[1] + rnd(-0.3, 0.3), s.to[2] + rnd(-0.3, 0.3), s.to[3] + rnd(-0.4, 0.3) }, { rnd(-1.5, 1.5), rnd(-1.5, 1.5), rnd(-0.2, 1) }, rnd(1.0, 2.5), 0.6, rnd(1.3, 2.2), 0.42, { drag = 2.5, rise = 0.35, tint = i % 2 == 0 and GREEN or BLACK, old = -0.1 }) end
        for _ = 1, 60 do Fly.spark(s.to, { rnd(-1, 1) * 8, rnd(-1, 1) * 8, rnd(-0.6, 1) * 8 }, rnd(0.3, 1.1), nil, tone(l, rnd(0.3, 0.9))) end
        if not s.hitCar then Fly.gta("avadawash", "wash", { s.to[1], s.to[2], s.to[3] - 0.8 }, 0.7, nil, nil, 0.4) end; Fly.gta("avadahit", "sparks", s.to, 0.6, nil, { 0.42, 1, 0.39 }, 0.45); Fly.gta("avadahit2", s.hitCar and "arcs" or "crackle", s.to, 0.8, nil, { 0.42, 1, 0.39 }, 0.6); Fly.once(s.hitCar and "clang" or "dust", s.hitCar and s.to or { s.to[1], s.to[2], s.to[3] - 0.9 }, s.hitCar and 1.2 or 0.7)
    end
    return landOf.avada(s, l, a)
end
-- v0.11: more in the green bolt and the violet hold, all of it lines and small pictures (they cost next to nothing)
local function fine(ps, wide, c, core, a, from, to, least) -- as Fly.line with two strokes instead of four
    if not Fly.scale or a <= 0.02 then return end
    from, to, least = from or 1, to or 1, least or 0
    local s = {}; for i, p in ipairs(ps) do local x, y, far = Fly.at(p); s[i] = x and { x, y, math.max(Fly.scale / far, least / wide) } or false end
    for i = 1, #s - 1 do local p, q = s[i], s[i + 1]; if p and q then local k = a * (from + (to - from) * i / #s) * Fly.bright; Fly.add({ 0, p[1], p[2], q[1], q[2], c[1], c[2], c[3], math.min(1, k * 0.30), wide * 0.8 * p[3] }); Fly.add({ 0, p[1], p[2], q[1], q[2], core[1], core[2], core[3], math.min(1, k * 0.9), wide * 0.16 * p[3] }) end end
end
local function jag(a, b, n, w, j, k) -- a line from a to b with Hogwarts' jags, w metres wide at most
    local ps, m = {}, #Fly.bolt
    for i = 0, n do local v = w * math.min(1, i / 2, (n - i) / 2); table.insert(ps, off(Fly.mix(a, b, i / n), Fly.r, Fly.u, Fly.bolt[(i * 5 + j) % m + 1] * v, Fly.bolt[(i * 5 + k) % m + 1] * v)) end
    return ps
end
local boltOf = Fly.draw.avada
function Fly.draw.avada(s, l, d, len, f, r, u, t)
    boltOf(s, l, d, len, f, r, u, t); if not Fly.scale or not Fly.r or s.fade < 0.05 or d < 0.5 then return end
    local head = Fly.mix(s.from, s.to, d / len); local flip = math.floor(t / 0.045)
    Fly.beam(s.from, head, 0.62, l.col, 0.17 * s.fade) -- the air round it glows
    if s.flip2 ~= flip then s.flip2 = flip; s.j2, s.k2 = math.random(0, 47), math.random(0, 47); s.forks = {} -- side branches, new ones 22 times a second
        for i = 1, 3 do local q = rnd(0.12, 0.92) * d / len; local a = Fly.mix(s.from, s.to, q); local w, h = rnd(-0.55, 0.55), rnd(-0.45, 0.55); local long = rnd(0.3, 0.9); local e = off(a, Fly.r, Fly.u, w, h); s.forks[i] = { a, { e[1] + f[1] * long, e[2] + f[2] * long, e[3] + f[3] * long }, math.random(0, 47), math.random(0, 47) } end
    end
    fine(jag(s.from, head, 11, 0.16, s.j2, s.k2), 0.10, l.col, l.core, 0.75 * s.fade, 1, 1, 0.004)
    for _, q in ipairs(s.forks or {}) do fine(jag(q[1], q[2], 4, 0.16, q[3], q[4]), 0.08, l.col, l.core, 0.8 * s.fade, 1, 0.1, 0.003) end
    for i = 0, 2 do local q = (t * 24 + i * len / 3) % len; if q < d then Fly.pic("flare", Fly.mix(s.from, s.to, q / len), 0.20, l.core, 0.75 * s.fade) end end -- light runs along it
end
local LIMBS = { { "SKEL_Head", "SKEL_Spine3" }, { "SKEL_Spine3", "SKEL_L_Forearm" }, { "SKEL_Spine3", "SKEL_R_Forearm" }, { "SKEL_Spine3", "SKEL_Pelvis" }, { "SKEL_Pelvis", "SKEL_L_Foot" }, { "SKEL_Pelvis", "SKEL_R_Foot" } }
local BODY = { { "SKEL_Head", "SKEL_Spine3", "SKEL_Pelvis" }, { "SKEL_L_Hand", "SKEL_L_Forearm", "SKEL_Spine3", "SKEL_R_Forearm", "SKEL_R_Hand" }, { "SKEL_L_Foot", "SKEL_L_Calf", "SKEL_Pelvis", "SKEL_R_Calf", "SKEL_R_Foot" } }
local function lit(ped, l, a, wide) -- light that clings to the whole body
    for _, row in ipairs(BODY) do local ps = {}; for _, b in ipairs(row) do local q = bonePoint(ped, b); if q then table.insert(ps, q) end end
        if #ps > 1 then fine(ps, wide, l.col, l.col, a, 1, 1, 0.012) end end
end
local struckOf = Fly.struck
function Fly.struck(c, o, wide) -- the crackle crawls over whoever, or whatever, is held
    struckOf(c, o, wide); if not Fly.r then return end
    local l = Fly.look.avada; local t = now(); local flick = 0.88 + 0.12 * math.sin(t * 9.4)
    Fly.pic("glow", c, 3.4 * wide, l.col, 0.30 * flick); if o.ped and not o.car then lit(o.ped, l, 0.75 * flick, 0.34) end
    if t >= (o.arcAt or 0) then o.arcAt = t + 0.06; local x = math.random() * 6.2832; local w = rnd(0.15, 0.75) * wide; local q = { c[1] + math.cos(x) * w, c[2] + math.sin(x) * w, c[3] + rnd(-0.8, 0.8) }
        Fly.puff("arc", q, { 0, 0, 0.3 }, rnd(0.10, 0.2), rnd(0.5, 0.9), rnd(0.7, 1.1), 1, { drag = 1, rise = 0, tint = tone(l, rnd(0.4, 0.9)) }) -- Hogwarts' own crackle
        Fly.puff("whisp", q, { math.cos(x) * 1.6, math.sin(x) * 1.6, 1.2 }, rnd(0.45, 0.8), 0.4, rnd(0.8, 1.2), 0.75, { drag = 2.5, rise = 0.6, tint = tone(l, rnd(0.1, 0.5)) }) end
    if t >= (o.crawlAt or 0) then o.crawlAt = t + 0.07; o.crawl = {}
        for i = 1, 5 do local a, b
            if o.ped and not o.car then local q = LIMBS[math.random(1, #LIMBS)]; a, b = bonePoint(o.ped, q[1]), bonePoint(o.ped, q[2])
            else a = off(c, Fly.r, Fly.u, rnd(-1.5, 1.5), rnd(-0.5, 0.6)); b = off(c, Fly.r, Fly.u, rnd(-1.5, 1.5), rnd(-0.5, 0.6)) end
            if a and b then table.insert(o.crawl, { a, b, math.random(0, 47), math.random(0, 47) }) end
        end
    end
    for _, q in ipairs(o.crawl or {}) do fine(jag(q[1], q[2], 7, 0.2, q[3], q[4]), 0.10, l.col, l.core, 0.85, 1, 1, 0.003) end
end
local avadaOf = Fly.land.avada
function Fly.land.avada(s, l, a) -- plus one ring that runs outwards
    if s.seen and a < 0.28 and Fly.r then local k = a / 0.28; local w = 0.25 + 2.1 * (1 - (1 - k) ^ 2); local ps = {}; for i = 0, 22 do local x = i / 22 * 6.2832; table.insert(ps, off(s.to, Fly.r, Fly.u, math.cos(x) * w, math.sin(x) * w)) end; fine(ps, 0.10 * (1 - k) + 0.03, l.col, l.core, 0.8 * (1 - k)) end
    return avadaOf(s, l, a)
end
local swirlOf = Fly.swirl
function Fly.swirl(o, p, l, rate, w)
    swirlOf(o, p, l, rate, w); if l ~= Fly.look.levioso and l ~= Fly.look.wing or not Fly.r then return end
    local t = now(); local a = 0.8 + 0.2 * math.sin(t * 3.1)
    Fly.pic("glow", p, 3.0 * math.max(1, w), l.col, 0.34 * a); if o.ped and not o.m then lit(o.ped, l, 0.6 * a, 0.36) end
    if (o.up or 0) < 3 then for k = 0, 1 do local ps = {}; local big = (0.75 + 0.2 * k + 0.06 * math.sin(t * 2.6 + k * 2)) * math.max(1, w); for i = 0, 18 do local x = i / 18 * 6.2832; table.insert(ps, { p[1] + math.cos(x) * big, p[2] + math.sin(x) * big, p[3] - 1.05 + 0.03 * math.sin(3 * x + t * (k == 0 and 5 or -4)) }) end; fine(ps, 0.16 - 0.06 * k, l.col, l.core, 0.8 - 0.25 * k, 1, 1, 0.003) end end -- two rings of light under the feet -- a soft shell of light
    if t >= (o.moteAt or 0) then o.moteAt = t + 0.05; local x = math.random() * 6.2832; Fly.puff("soft", { p[1] + math.cos(x) * w, p[2] + math.sin(x) * w, p[3] - 0.95 }, { 0, 0, 1.1 }, rnd(0.8, 1.3), 0.17, 0.07, 0.95, { drag = 0.6, rise = 0.5, tint = tone(l, rnd(0.4, 0.9)) }) end -- motes rise from the ground
    for k = 0, 1 do local ps = {}; local h = ((t * 0.45 + k * 0.5) % 1); for i = 0, 14 do local x = t * 3.4 + k * 3.14 + i / 14 * 4.2; table.insert(ps, { p[1] + math.cos(x) * w * 1.1, p[2] + math.sin(x) * w * 1.1, p[3] - 1.1 + 1.3 * h + 0.06 * i }) end; fine(ps, 0.14, l.col, l.core, 0.95 * math.sin(math.pi * h), 0, 1, 0.003) end -- two bright threads climb round
end
local leviosoOf = Fly.draw.levioso
function Fly.draw.levioso(s, l, d, len, f, r, u, t) leviosoOf(s, l, d, len, f, r, u, t); if Fly.scale and d > 0.5 then for i = 0, 1 do local q = (t * 18 + i * len / 2) % len; if q < d then Fly.pic("flare", Fly.mix(s.from, s.to, q / len), 0.16, l.core, 0.7 * s.fade) end end end end
-- ---- v0.13 ----
-- From Hogwarts: colours, wisps, crackle. From GTA: the particles, the lights, the knock of the camera. Ours: how they are layered, the rings, the embers' paths and the light that runs along
function G.use(j) -- the effect for a job: your choice, or the first one this game knows
    local job = G.JOB[j]; local e = nil
    for i = 2, #job do if G.known[job[i][1]] and (not e or job[i][1] == G.mine[j]) then e = job[i] end end
    if not e then return nil end
    if not G.FX[j] or G.FX[j][2] ~= e[1] then G.FX[j] = { G.known[e[1]], e[1] }; G.bad[j] = 0 end
    return e
end
function G.tired() -- three slow frames in a row: the wide glow and the new effects pause for five seconds, the second time they stay away until the game starts again
    G.tiredN = (G.tiredN or 0) + 1; G.rest = now() + (G.tiredN >= 2 and 1e9 or 5); table.clear(G.queue)
    for _, k in ipairs({ "zap", "motes", "kick", "blaze", "emb" }) do local g = G.on[k]; if g then G.stop(g, true); G.on[k] = nil end end
    if G.tiredN <= 2 then log("the wide glow and the new GTA effects are too heavy here: " .. (G.tiredN >= 2 and "off from now on, as in v0.12" or "paused for five seconds")) end
end
function Fly.job(key, j, p, scale, keep) if G.rest and now() < G.rest then return end; local e = G.use(j); if e then Fly.gta(key, j, p, scale * e[2], nil, G.TINT[G.JOB[j][1]], keep) end end
function Fly.run(a, b, c, t, power) -- light that runs along the way and shines on the ground, walls and people it passes; at any one place at most twice a second
    local k = t / math.max(0.55, size(sub(b, a)) / 22) % 1; Fly.lamp(Fly.mix(a, b, k), c, 7, power * math.sin(math.pi * k))
end
function Fly.flash(p, c, a, range, power) if a < 0.28 then Fly.lamp(p, c, range, power * (1 - a / 0.28) ^ 2) end end -- the short burst of light where it lands
local function halo(a, b, c, w, alpha) -- a row of wide soft lights along the way: the air round a bright beam lights up too. As many as fit without piling up
    if G.rest and now() < G.rest then return end
    local x1, y1 = Fly.at(a); local x2, y2 = Fly.at(b); if not x1 or not x2 then return end; Fly.haloAt = now()
    local n = math.clamp(math.ceil(math.sqrt(((x2 - x1) * 1.78) ^ 2 + (y2 - y1) ^ 2) * 7), 1, 4)
    for i = 1, n do Fly.pic("glow", Fly.mix(a, b, (i - 0.4) / n), w * (0.7 + 0.3 * i / n), c, alpha) end
end
local function shell(p, l, a, wide, k) -- where it lands: a big soft light that opens and goes, a white-hot middle inside it
    if a > 0.45 or G.rest and now() < G.rest then return end; Fly.haloAt = now()
    local q = a / 0.45; Fly.pic("glow", p, wide * (0.55 + 0.45 * math.sqrt(q)), l.col, k * (1 - q) ^ 1.5); if q < 0.4 then Fly.pic("flare", p, wide * 0.42, { 1, 1, 1 }, (1 - q / 0.4) * 0.9); Fly.pic("glow", p, wide * 0.24, l.core, 1 - q / 0.4) end
end
local Jolt = { at = -9, stop = nil }
function Fly.jolt(p, k) -- one small knock of the camera per hit
    if CFG.shake <= 0 or not Cam.p or now() - Jolt.at < 0.6 then return end
    local w = k * math.clamp(CFG.shake, 0, 1.5) * math.clamp(1.15 - size(sub(p, Cam.p)) / 30, 0.15, 1) * (Fly.first and 0.6 or 1)
    Jolt.at = now(); Jolt.stop = now() + 0.4; Jolt.n = (Jolt.n or 0) + 1; call("CAMERA::SHAKE_GAMEPLAY_CAM", "i32,f32->", hash("JOLT_SHAKE"), w)
    if not Jolt.told then Jolt.told = true; log(string.format("camera knock %.2f (shake = 0 in the script switches it off)", w)) end
end
function Fly.joltTick(all) if Jolt.stop and (all or now() >= Jolt.stop) then Jolt.stop = nil; call("CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->", false) end end
local function wave(p, l, k, from, to, a) -- a thin ring of light; from, to: metres
    if k < 0 or k >= 1 or not Fly.r then return end
    local w = from + (to - from) * (1 - (1 - k) ^ 2); local ps = {}; for i = 0, 14 do local x = i / 14 * 6.2832; table.insert(ps, off(p, Fly.r, Fly.u, math.cos(x) * w, math.sin(x) * w)) end
    fine(ps, 0.12 * (1 - k) + 0.03, l.col, l.core, a * (1 - k))
end
local function motes(p, l, n, w, up) for _ = 1, n do Fly.spark({ p[1] + rnd(-w, w), p[2] + rnd(-w, w), p[3] + rnd(-w, w) }, { rnd(-0.9, 0.9), rnd(-0.9, 0.9), rnd(0.2, up) }, rnd(0.9, 1.9), nil, tone(l, rnd(0.3, 0.9)), true) end end
local function feet(p) return { p[1], p[2], p[3] - 0.9 } end
local land3 = { levioso = Fly.land.levioso, accio = Fly.land.accio, avada = Fly.land.avada }
function Fly.land.levioso(s, l, a) -- light, then ring, then motes that rise
    if s.seen then
        if not s.l1 then s.l1 = true; Fly.jolt(s.to, 0.05) end
        if a > 0.12 and not s.l2 then s.l2 = true; motes(s.to, l, 16, 0.45, 1.3) end
        shell(s.to, l, a, 5.5, 1.1); wave(s.to, l, a / 0.36, 0.2, 1.25, 0.7); Fly.flash(s.to, l.col, a, 11, 16); if a < 0.4 then Fly.job("motes", "motes", feet(s.to), 1, 1.2) end
    end
    return land3.levioso(s, l, a)
end
function Fly.land.accio(s, l, a) -- the ring closes: it pulls
    if s.seen then
        if not s.l1 then s.l1 = true; Fly.jolt(s.to, 0.05) end
        if a > 0.10 and not s.l2 then s.l2 = true; motes(s.to, l, 14, 0.4, 1.0) end
        shell(s.to, l, a, 4.6, 1.0); wave(s.to, l, a / 0.25, 1.15, 0.15, 0.8); Fly.flash(s.to, l.col, a, 10, 14); if a < 0.2 then Fly.job("kick", "kick", feet(s.to), 1, 0.6) end
    end
    return land3.accio(s, l, a)
end
function Fly.land.avada(s, l, a) -- flash, ring and sparks, crackle that jumps on, green embers that hang in the smoke
    if s.seen then
        if not s.l1 then s.l1 = true; Fly.jolt(s.to, 0.12) end
        if a < 0.2 then Fly.job("zap", "zap", s.to, 1, 0.7) end
        if a > 0.12 and not s.l2 then s.l2 = true; for _ = 1, 3 do Fly.wisp("arc", { s.to[1] + rnd(-0.5, 0.5), s.to[2] + rnd(-0.5, 0.5), s.to[3] + rnd(-0.7, 0.5) }, l, { 0, 0, 0 }, rnd(0.7, 1.2), 0.16, 0.8) end end
        if a > 0.30 and not s.l3 then s.l3 = true; motes(s.to, l, 26, 0.7, 1.6) end
        shell(s.to, l, a, 8, 1.3); Fly.flash(s.to, G.TINT.avada, a, 16, 26)
    end
    return land3.avada(s, l, a)
end
local burst3 = Fly.burst; Fly.parts = {}
function Fly.burst(p, g)
    table.insert(Fly.parts, { p = p, g = g, n = 0 }); Fly.jolt(p, 0.08); Fly.boom = { p = p, at = now() }
end
function Fly.partTick()
    for i = #Fly.parts, 1, -1 do local b = Fly.parts[i]; b.n += 1; if b.n < 5 then burst3(b.p, b.g, b.n) else motes(b.p, { col = { 1, 0.34, 0.06 }, core = { 1, 0.75, 0.35 } }, 14, 0.5, 2.2); table.remove(Fly.parts, i) end end
end
function Fly.after(me) -- what goes on after a hit, once per frame
    Fly.partTick(); Fly.joltTick(); local b = Fly.boom; if not b then return end
    local a = now() - b.at; if a > 0.5 then Fly.boom = nil; return end
    shell(b.p, Fly.look.incendio, a, 6, 1.0); Fly.flash(b.p, { 1, 0.5, 0.16 }, a, 13, 20); wave(b.p, Fly.look.incendio, a / 0.24, 0.2, 1.3, 0.45)
    if G.level == 1 and a < 0.2 then Fly.job("blaze", "blaze", b.p, 1, 0.6) end; if a < 0.3 then Fly.job("emb", "embers", b.p, 1, 0.8) end
end
local bolt3 = Fly.draw.avada
function Fly.draw.avada(s, l, d, len, f, r, u, t) halo(s.from, Fly.mix(s.from, s.to, d / len), l.col, 3.0, 0.62 * s.fade); bolt3(s, l, d, len, f, r, u, t); if s.fade > 0.2 and d >= len * 0.98 then Fly.run(s.from, s.to, G.TINT.avada, t, 12 * s.fade) end end
for _, n in ipairs({ "levioso", "accio" }) do local was = Fly.draw[n]; Fly.draw[n] = function(s, l, d, len, f, r, u, t) halo(Fly.mix(s.from, s.to, math.max(0, d - 8) / len), Fly.mix(s.from, s.to, d / len), l.col, 2.1, 0.55 * s.fade); was(s, l, d, len, f, r, u, t) end end
local stream3 = Fly.stream
function Fly.stream(f, me)
    stream3(f, me); local t, d, n = f.tip, f.dir, 0; for _ in pairs(G.on) do n += 1 end
    Fly.run(t, { t[1] + d[1] * f.len, t[2] + d[2] * f.len, t[3] + d[3] * f.len }, { 1, 0.50, 0.14 }, now() - f.at, 9)
    if G.level == 1 and not (G.cut and now() < G.cut) and now() - f.at > 0.5 and (n < 5 or G.on.emb) then local q = f.len * 0.85; Fly.job("emb", "embers", { t[1] + d[1] * q, t[2] + d[2] * q, t[3] + d[3] * q }, 0.8, 0.4) end
end
local swirl3 = Fly.swirl
function Fly.swirl(o, p, l, rate, w) -- someone is held: light runs along the ribbon, GTA's own dust hangs round their feet
    swirl3(o, p, l, rate, w); local tip = Fly.me and Fly.tip(Fly.me); if tip then halo(tip, p, l.col, 1.7, 0.42); Fly.run(tip, p, l.col, now(), 7) end
    if l ~= Fly.look.accio then Fly.job("motes", "motes", feet(p), math.max(1, w), 0.6) end
end
-- pictures are read from disk the first time they are drawn: when there is no room in video memory, one per frame from the start of the game on, before the wand is out
do local ok, m = pcall(require, "wand_sheets"); Fly.sheets = ok and m or { at = {}, books = {}, state = "off", tick = function() end, draw = function() return false end, stop = function() end }; if not ok then log("no picture sheets, the picture files are used: " .. tostring(m)) end end
function Fly.sheetTick() -- unpacks a little per frame; a sequence is used once all its sheets are there
    local S = Fly.sheets; if S.state == "off" or S.state == "ready" or S.state == "part" then return end
    local ok, e = pcall(S.tick, 0.0012, Fly.hudSeen == true)
    if not ok then S.stop(tostring(e)); log("picture sheets switched off, the picture files are used: " .. tostring(e)); for n, b in pairs(Fly.oldBook or {}) do BOOK[n][1], BOOK[n][2] = b[1], b[2] end; return end
    for n, b in pairs(S.books) do if BOOK[n] and n ~= "jet" and (BOOK[n][1] ~= b[1] or BOOK[n][2] ~= b[2]) then Fly.oldBook = Fly.oldBook or {}; Fly.oldBook[n] = { BOOK[n][1], BOOK[n][2] }; BOOK[n][1], BOOK[n][2] = b[1], b[2] end end
    if S.waits == 1 and not Fly.toldWait then Fly.toldWait = true; log("picture sheets: VISE's overlay is not ready yet, asking again every half second") end
    if S.count == 1 and not Fly.toldFirst then Fly.toldFirst = true; log(string.format("picture sheets: the first one was taken %.1f s after the start, at try %d", now() - Fly.t0, S.waits + 1)) end
    if S.state == "ready" or S.state == "part" then
        local n, files = 0, 0; for _ in pairs(S.at) do n += 1 end
        for i = #Fly.wait, 1, -1 do if S.at[Fly.wait[i]] then table.remove(Fly.wait, i) else files += 1 end end
        if S.state == "ready" then Fly.wait = {}; log(string.format("picture sheets ready after %.1f s: %d of %d sheets, %d pictures from the pack, 0 from separate files", now() - Fly.t0, S.count, S.all, n))
        else log(string.format("picture sheets: %d of %d fit after %.1f s (%s), %d pictures from the pack, %d from separate files", S.count, S.all, now() - Fly.t0, tostring(S.bad), n, files)) end
    end
end
Fly.t0 = now()
Fly.wait = {}
for _, b in ipairs({ "jet", "wild", "ball", "dir", "lick", "haze", "burn", "whisp", "arc", "ink", "curl", "soft" }) do for i = 1, BOOK[b][1] do for t = 0, BOOK[b][2] - 1 do table.insert(Fly.wait, b .. "_" .. i .. "_" .. t) end end end
function Fly.pieceDraw()
    draw(); local W = Fly.water; if not W then return end
    local ok, e = pcall(W.tick, CFG.visuals and Fly.view, Fly.scale or 1, Cam.p, see, past, function() return call("CLOCK::GET_CLOCK_HOURS", "->i32") end)
    if not ok then log("water: switched off, " .. tostring(e)); pcall(W.stop); Fly.water = nil end
end
do local ok, m = pcall(require, "wand_water"); if ok then Fly.water = m else log("no spray over water, the module is missing: " .. tostring(m)) end end
function Fly.dropAll() table.clear(Fly.parts); table.clear(Q); table.clear(S); table.clear(Fly.stuck); Fly.boom = nil; Fly.joltTick(true); Fly.groundTick(true) end
end
function Fly.one(s, me) -- true when it is over
    local t = now() - s.at; local l = Fly.look[s.id]
    if t < 0 then -- the glow at the tip while the arm winds up; Hogwarts lets it grow for 0.3 to 0.35 s
        local k = 1 + t / (s.q and s.q.wind or 0.35); local tip = k > 0 and Fly.tip(s.ped)
        if tip then Fly.pic("glow", tip, 0.30, s.id == "incendio" and Fly.mix({ 0.45, 0.75, 1 }, l.col, k) or l.col, 0.7 * k); Fly.pic("flare", tip, 0.18, l.core, 0.8 * k * k); Fly.shine(tip, s.id, 4, (s.id == "avada" and 6 or 3) * k) end
        if tip and s.id == "avada" and Fly.r then for i = 1, 8 do local x = i * 2.4 - t * 6; local w = 0.22 * (1 - k) + 0.03; Fly.line({ tip, off(tip, Fly.r, Fly.u, math.cos(x) * w, math.sin(x) * w), off(tip, Fly.r, Fly.u, math.cos(x + 0.7) * w * 1.6, math.sin(x + 0.7) * w * 1.6) }, 0.02, l.col, l.core, k) end end -- its green ribbons run together at the tip
        return false
    end
    if not s.from then s.from = Fly.tip(s.ped); if not s.from then return true end; Fly.goal(s); s.len = math.max(0.3, size(sub(s.to, s.from))); s.need = Fly.time(s.id, s.len); log(string.format("%s flies %.1f m in %.2f s, %s person", s.id, s.len, s.need, Fly.first and "first" or "third")) end
    if t < l.flash then -- flash at the tip: Hogwarts' flare is 25 to 30 cm, Avada Kedavra's wisp 50 cm
        local k = 1 - t / l.flash; local tip = Fly.tip(s.ped) or s.from; local big = s.id == "avada" and 0.5 or 0.3
        Fly.pic("glow", tip, big * 1.5, l.col, 0.7 * k); Fly.pic("flare", tip, big * (0.7 + 0.5 * k), l.core, s.id == "avada" and math.clamp(1 - t / 0.15, 0.35 * k, 1) or k); Fly.shine(tip, s.id, 6, 9 * k)
    end
    if s.q and s.q.stop and not s.hit then s.to = s.q.stop.p; s.len = math.max(0.3, size(sub(s.to, s.from))); s.need = math.min(s.need, t) end -- something was in the way: it ends there
    local fade = s.id == "avada" and 0.5 or 0.15; local stay = s.id == "avada" and math.max(0.5, s.need + 0.1) or s.need -- Hogwarts lets the beam fade for half a second
    if s.id == "incendio" then if t < 1.5 then Fly.fire(s, l, t, me) end
    elseif t < stay + fade then
        if s.id == "avada" or s.q and s.q.ride then s.from = Fly.tip(s.ped) or s.from end
        if not s.hit then Fly.goal(s) end; local keep = s.to; if s.hit and s.id == "avada" and Fly.solid then s.to = Fly.solid.cut(me, s.from, Fly.mix(s.to, s.from, 0.02), s.target) or s.to end; s.len = math.max(0.3, size(sub(s.to, s.from))); local d = math.min(Fly.way(s.id, t), s.len); local head = Fly.mix(s.from, s.to, d / s.len); local f, r, u = side(s.from, s.to)
        s.fade = math.clamp((stay + fade - t) / fade, 0, 1)
        Fly.draw[s.id](s, l, d, s.len, f, r, u, t); s.to = keep
        if t < s.need then Fly.pic("glow", head, 0.7, l.col, 0.8); Fly.pic("flare", head, 0.45, l.core, 0.95); Fly.shine(head, s.id, 7, 9) end
    elseif s.id == "avada" and not s.told then s.told = true
        local ok = (s.shown or 0) >= 0.5 and (s.most or 0) >= 0.08; log(string.format("bolt on screen for %.2f s, up to %.0f%% of the screen's height%s", s.shown or 0, (s.most or 0) * 100, ok and "" or " WARNING: too short or too small to see"))
    end
    if s.q and s.q.ride and not s.hit and not s.q.stop and s.id ~= "incendio" then s.need = Fly.way(s.id, t) >= s.len and math.min(s.need, t) or math.max(t + 0.01, Fly.time(s.id, s.len)) end
    if t >= s.need and not s.hit then s.hit = now(); s.seen = not Fly.hidden(s.to, me); s.any = s.target ~= nil or s.id ~= "incendio" end
    if s.hit and Fly.four then Fly.near = Fly.four.near(s, me) end
    local more = s.hit and s.any and Fly.land[s.id](s, l, now() - s.hit); Fly.near = nil
    return not more and t > math.max(l.flash, s.need, s.id == "incendio" and 1.5 or stay + fade + 0.05)
end
-- the crosshair: what a click would take, asked ten times a second in the same way the click asks
local Aim = { at = 0 }
function Aim.tick(me)
    local on = CFG.crosshair and D ~= nil and P.on ~= nil and Cam.f ~= nil and Own.aiming()
    if not on then Aim.on = false; return end
    local s = SPELLS[Spell.n]
    if now() >= Aim.at or Aim.id ~= s.id or not Aim.on then
        Aim.at = now() + 0.1; Aim.id = s.id
        Aim.p, Aim.dist, Aim.no = nil, 0, nil
        local p, dist, _, no = findTarget(me, true, s, true); Aim.p, Aim.dist, Aim.no = p or not no and Own.obj or nil, dist, no
    end
    Aim.on = true
    local x, y = 0.5, 0.5; local c = { Cam.p[1] + Cam.f[1] * 30, Cam.p[2] + Cam.f[2] * 30, Cam.p[3] + Cam.f[3] * 30 }
    local a, b = Fly.at(c); if a then x, y = a, b end
    Fly.add({ 1, x, y, Aim.p and 1 or 0.35 }) -- one dot: bright on someone or something the spell can take, dim otherwise
end

function Fly.budget() -- how many screens the pictures cover together; over the limit the faintest ones go
    local sum, pics = 0, {}
    for i, t in ipairs(Fly.back) do if type(t[1]) == "string" then local w = t[4] / 1.78; local x, y = math.min(1, t[2] + w / 2) - math.max(0, t[2] - w / 2), math.min(1, t[3] + t[5] / 2) - math.max(0, t[3] - t[5] / 2)
        if x > 0 and y > 0 then sum += x * y; if x * y > 0.004 then table.insert(pics, { i, x * y, t[9] }) end end end end
    Fly.painted = sum; if sum <= CFG.paint then return end
    table.sort(pics, function(a, b) return a[3] < b[3] end); local gone = {}
    for _, p in ipairs(pics) do if sum <= CFG.paint then break end; sum -= p[2]; gone[p[1]] = true end
    local keep = {}; for i, t in ipairs(Fly.back) do if not gone[i] then table.insert(keep, t) end end; Fly.back = keep; Fly.painted = sum
end
function Fly.tick(me)
    Fly.me = me
    Fly.back = {}; Fly.lights = 0; if not Fly.off then pcall(Fly.sky, me) end
    if Fly.off or not Cam.f then Fly.front = {}; return end
    local ok, e = pcall(function()
        Fly.groundTick(); if #Fly.live > 0 or Fly.more then Fly.measure(); Fly.frame() end
        for i = #Fly.live, 1, -1 do local s = Fly.live[i]; if s.ped ~= me or Fly.one(s, me) then table.remove(Fly.live, i) end end
        if Fly.more then Fly.more(me) end
        Fly.after(me); Fly.stuckDraw(me); Fly.pieceDraw()
    end)
    if ok then Fly.budget() end
    if not CFG.visuals then Fly.back = {} end -- switched off in the menu: only the crosshair
    local ok2, e2 = pcall(Aim.tick, me)
    if not ok or not ok2 then Fly.off = true; Fly.live, Fly.back = {}, {}; Aim.on = false; log("visuals switched off, the spells go on: " .. tostring(e or e2)) end
    Fly.front = Fly.back
end
function Fly.clear() Fly.dropAll(); Fly.live, Fly.back, Fly.front = {}, {}, {}; Aim.on = false end -- the wake stays: it belongs to the broom
function Fly.hud() -- drawn by VISE every frame; no game calls in here
    local W, H = vise.ui.viewport_size(); if not W or W < 100 then return end
    local ui = vise.ui; local water = Fly.water
    if water and not water.hudBad and CFG.visuals then local ok, e = pcall(water.hud, W, H); if not ok then water.hudBad = tostring(e); pcall(ui.pop_clip_rect) end end
    Fly.hudSeen = true -- so VISE's overlay is there
    if #Fly.wait > 0 and (Fly.sheets.state == "off" or Fly.sheets.state == "part") and not Own.busy then ui.draw_image("wand_fx/" .. table.remove(Fly.wait, 1) .. ".png", -9, -9, 1, 1, 1, 1, 1, 0.004) end
    if Fly.sheets.warm and not Own.busy and #Fly.front < 2 then local had = Fly.sheets.warmed; Fly.sheets.warm(); if Fly.sheets.warmed ~= had then log(string.format("picture sheet %d of %d into video memory, %.1f s after the start", Fly.sheets.warmed, Fly.sheets.all, now() - Fly.t0)) end; if Fly.sheets.warmed == Fly.sheets.all and not Fly.toldWarm then Fly.toldWarm = true; log(string.format("picture sheets: all in video memory %.1f s after the start", now() - Fly.t0)) end end
    for _, t in ipairs(Fly.front) do
        local k = t[1]
        if k == 0 then ui.draw_line(t[2] * W, t[3] * H, t[4] * W, t[5] * H, t[6], t[7], t[8], t[9], math.clamp(t[10] * H, 1, 60))
        elseif type(k) == "string" then
            local w, h = t[4] * H, t[5] * H
            if Fly.sheets.draw(k, t[2] * W - w / 2, t[3] * H - h / 2, w, h, t[6], t[7], t[8], t[9]) then Fly.packs = (Fly.packs or 0) + 1
            else Fly.files = (Fly.files or 0) + 1; if not ui.draw_image("wand_fx/" .. k .. ".png", t[2] * W - w / 2, t[3] * H - h / 2, w, h, t[6], t[7], t[8], t[9]) and not Fly.nopic then Fly.nopic = k end end
        else
            local x, y, a, q = t[2] * W, t[3] * H, t[4], H / 1080
            ui.draw_rect(x - 3 * q, y - 3 * q, 6 * q, 6 * q, 0, 0, 0, 0.5 * a, 3 * q); ui.draw_rect(x - 2 * q, y - 2 * q, 4 * q, 4 * q, 1, 1, 1, a, 2 * q)
        end
    end
end
local Cost = { on = false }; Fly.Cost = Cost
function Cost.clock() return now() end
function Cost.add(k, t0) if t0 then local ms = (now() - t0) * 1000; Cost[k] = (Cost[k] or 0) + ms; Cost.now = (Cost.now or 0) + ms; Cost["now_" .. k] = (Cost["now_" .. k] or 0) + ms end end
function Cost.frame() -- once per frame, before anything else
    local t = now(); local gap = Cost.t and t - Cost.t or 0; Cost.t = t
    local didNow, nt, nh, files = Own.did, Cost.now_tick or 0, Cost.now_hud or 0, (Fly.files or 0) - (Cost.filesAt or 0); Own.did, Cost.now_tick, Cost.now_hud, Cost.filesAt = nil, 0, 0, Fly.files or 0
    local busy = #Fly.live > 0 or #Fly.Q > 0 or Hold.fire ~= nil or Hold.struck ~= nil or Hold.pend ~= nil; Own.busy = busy
    if gap <= 0 or gap >= 1 then Cost.now = 0; return end
    if not busy and D and not Cost.on and gap < 0.2 then Cost.base = Cost.base and Cost.base + (gap - Cost.base) * 0.04 or gap end
    if busy then
        if not Cost.on then Cost.on = true; Cost.n, Cost.tick, Cost.hud, Cost.pics, Cost.paint, Cost.a, Cost.b, Cost.an, Cost.bn, Cost.am, Cost.bm, Cost.row, Cost.from = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, nil; Cost.id, Cost.held = nil, false; Fly.files, Fly.packs, Cost.filesAt, Cost.worst = 0, 0, 0, nil end
        local s = Fly.live[#Fly.live]; if s and s.at <= t and not Cost.from then Cost.from, Cost.id = t, s.id end; if Hold.press and Hold.long() then Cost.held = true end
        if Cost.n > 0 and gap > (Cost.worst and Cost.worst[1] or 0) then Cost.worst = { gap, t, Cost.from and t - Cost.from, nt, nh, didNow, Own.lastAt and t - Own.lastAt < gap + 0.05 and Own.last or nil, math.max(files, 0), #Fly.front } end
        Cost.n += 1; Cost.pics = math.max(Cost.pics, #Fly.front); Cost.paint = math.max(Cost.paint, Fly.painted or 0)
        if Cost.from then if t - Cost.from < 0.5 then Cost.a += gap; Cost.an += 1; Cost.am = math.max(Cost.am, gap) else Cost.b += gap; Cost.bn += 1; Cost.bm = math.max(Cost.bm, gap) end end
        local b = Cost.base; local own = (Cost.now or 0) / 1000; local hot = b and (next(Fly.G.on) ~= nil or t - (Fly.haloAt or -9) < 0.1) and gap - own > math.max(b * 1.4, b + 0.010); Cost.row = hot and Cost.row + 1 or 0
        if Cost.row >= 3 then Cost.row = -4; Fly.G.tired(); if next(Fly.G.on) ~= nil and (Cost.id == "incendio" or Hold.fire) then Fly.G.slow(gap * 1000, b * 1000) end end
    elseif Cost.on then Cost.on = false
        if Cost.n > 10 then log(string.format("frames, %s %s: normal %.0f ms; first half second %.0f, worst %.0f; after that %.0f, worst %.0f; script %.2f ms, drawing %.2f ms; at most %d pictures and lines, %d drawn from the pack, %d drawn from files, %.1f screens painted; GTA's fire: %s", Cost.id or "-", Cost.held and "held" or "click", (Cost.base or 0) * 1000, Cost.a / math.max(1, Cost.an) * 1000, Cost.am * 1000, Cost.b / math.max(1, Cost.bn) * 1000, Cost.bm * 1000, Cost.tick / Cost.n, Cost.hud / Cost.n, Cost.pics, Fly.packs or 0, Fly.files or 0, Cost.paint, Fly.G and Fly.G.HOW[Fly.G.level] or "-"))
            local w = Cost.worst; if w and w[1] > math.max((Cost.base or 0.03) * 1.5, 0.05) then log(string.format("slowest frame of it: %.0f ms, %s; this script %.1f ms and its drawing %.1f ms of that, so %.0f ms elsewhere; %d pictures and lines, %d from files; began in it: %s; in the log just before: %s", w[1] * 1000, w[3] and string.format("%.2f s after the spell left the wand", w[3]) or "before the spell left the wand", w[4], w[5], math.max(0, w[1] * 1000 - w[4] - w[5]), w[9], w[8], w[6] or "nothing of ours", w[7] and string.sub(w[7], 1, 90) or "nothing")) end
        end
    end
    Cost.now = 0
end
if vise.ui and vise.ui.on_hud then pcall(vise.ui.on_hud, function() local c0 = Cost.on and Cost.clock(); local ok, e = pcall(Fly.hud); Cost.add("hud", c0); if not Menu.bad then local fine, why = pcall(Menu.draw); if not fine then Menu.bad = tostring(why) end end; if not ok then Fly.front = {}; if not Fly.off then Fly.off = true; Fly.bad = tostring(e) end end end)
else Fly.off = true; log("no crosshair and no visuals: this VISE has no overlay") end

-- ---- what the spells do: Hogwarts' own clips on the victim, moved by the script as the spell moves them there ----
local CLIP = { -- dictionary, length in seconds
    levioso_lift = { "hlspell@levioso", 1.567 }, levioso_float = { "hlspell@levioso", 2.167 }, struck_start = { "hlspell@struck", 0.733 }, struck_loop = { "hlspell@struck", 6.3 }, levioso_drop = { "hlspell@levioso", 1.133 }, levioso_land = { "hlspell@levioso", 1.767 },
    accio_1 = { "hlspell@victims", 2.267 }, accio_2 = { "hlspell@victims", 2.267 }, incendio_stumble = { "hlspell@victims", 4.033 },
}
local Dict = { ["hlspell@levioso"] = {}, ["hlspell@victims"] = {}, ["hlspell@struck"] = {} }
local function clipTick()
    for name, d in pairs(Dict) do
        if not d.state and now() >= (d.at or 0) then
            d.at = now() + 0.5; d.t = d.t or now()
            if call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", J(name)) then d.state = "ready"; log(name .. " loaded")
            elseif now() - d.t > 15 then d.state = "failed"; log(string.format("%s did not load (known to the game: %s): its spells only play their cast and sound", name, tostring(call("STREAMING::DOES_ANIM_DICT_EXIST", "u32->b", J(name)))))
            else call("STREAMING::REQUEST_ANIM_DICT", "u32->", J(name)) end
        elseif d.state == "ready" and D and now() >= (d.check or 0) then d.check = now() + 1 -- the game may throw it out again
            if call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", J(name)) ~= true then log(name .. " was dropped by the game: loading it again"); d.state, d.t, d.at = nil, nil, now() + 0.5; call("STREAMING::REQUEST_ANIM_DICT", "u32->", J(name)) end
        end
    end
end
local function clipOn(p, clip, blend, loop, rate)
    local H, b = 8, buffer.create(0x98)
    buffer.writeu32(b, H, J(CLIP[clip][1])); buffer.writeu32(b, H + 4, J(clip))
    buffer.writef32(b, H + 0xC, rate or 1); buffer.writef32(b, H + 0x10, 1); buffer.writef32(b, H + 0x18, blend); buffer.writef32(b, H + 0x1C, 0.25)
    buffer.writei32(b, H + 0x20, -1); buffer.writeu32(b, H + 0x30, loop and 1 or 2); buffer.writef32(b, H + 0x48, -1)
    call("TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,sbuf->", p, b)
end
local function limp(p, least, most) -- the game's own fall; the same request the broom uses
    call("PED::SET_PED_CAN_RAGDOLL", "h,b->", p, true)
    local k = buffer.create(0x80); buffer.writeu32(k, 0, 0x4349E22B); buffer.writei32(k, 4, least); buffer.writei32(k, 8, most)
    return call("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", p, k) == true
end
local function heightOf(e) local _, _, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e.ped, true); return z and z - e.z or 0 end
local function putInPlace(e, x, y, z) call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", e.ped, x, y, z, false, false, true, -1.0) end -- 2nd flag must stay false: true deletes people in the way
local function byPlace(e, why) -- back to the way that worked in v0.8
    e.how = "place"; call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e.ped, 0, 0, 0); call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e.ped, true); e.path = nil; e.slip = true
    log(e.name .. ": pushing the person does not work (" .. why .. "): put in place every frame from here on")
end
local function place(e, x, y, z) -- by speed: as fast as the way itself goes, plus a soft pull back onto it, so a slow frame does not throw anybody
    local t = now(); local cx, cy, cz = nil, nil, nil; if e.how == "glide" or e.slip == true then cx, cy, cz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e.ped, true) end
    if e.how == "glide" then
        if not cx then return end
        local w = e.path; local dt = w and t - w[4] or 0; if w and dt < 0.0005 then return end; e.path = { x, y, z, t }
        local v = { 0, 0, 0 }; if w and dt < 0.25 then v = { (x - w[1]) / dt, (y - w[2]) / dt, (z - w[3]) / dt } end
        local err = { x - cx, y - cy, z - cz }; local off, fast = size(err), size(v)
        e.late = off > math.max(0.6, fast * 0.15) and (e.late or 0) + math.min(dt, 0.05) or 0
        if e.late > 0.35 then byPlace(e, string.format("%.1f m behind", off))
        else
            local pull = math.min(9, 0.6 / math.max(dt, 0.004)); v = { v[1] + err[1] * pull, v[2] + err[2] * pull, v[3] + err[3] * pull }
            if e.sent then local s = sub(v, e.sent); local step, most = size(s), 2.5 + 160 * dt; if step > most then v = { e.sent[1] + s[1] * most / step, e.sent[2] + s[2] * most / step, e.sent[3] + s[3] * most / step } end end
            local l = size(v); local k = l > 45 and 45 / l or 1; v = { v[1] * k, v[2] * k, v[3] * k }; e.sent = v
            call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e.ped, v[1], v[2], v[3]); return
        end
    end
    if e.slip == true then e.slip = cx and { cx - x, cy - y, cz - z, t } or nil end -- slides over in a quarter of a second instead of jumping there
    if e.slip then local k = math.exp(-(t - e.slip[4]) / 0.08); if k < 0.01 then e.slip = nil else x += e.slip[1] * k; y += e.slip[2] * k; z += e.slip[3] * k end end
    putInPlace(e, x, y, z)
end
local function setHeight(e, h) place(e, e.x, e.y, e.z + h) end

-- ---- fire: GTA's own, on this one person, put out after Hogwarts' 4.5 s ----
local Burn = {}
local function burnTick(all)
    for p, b in pairs(table.clone(Burn)) do
        if not exists(p) then Burn[p] = nil; stopSound(b.sound)
        elseif all or now() >= b.till then
            Burn[p] = nil; stopSound(b.sound)
            call("FIRE::STOP_ENTITY_FIRE", "h,b,b->", p, true, true)
            log("fire put out" .. (call("ENTITY::IS_ENTITY_DEAD", "h->b", p) and ", the person died in it" or ""))
        else
            if b.sound and vise.audio.move then local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true); if x then pcall(vise.audio.move, b.sound, x, y, z) end end
            if not b.unlit and b.told and CFG.burnHurt > 0 then -- GTA's fire names nobody; the burns do: you, with fire
                if not b.dead and call("ENTITY::IS_ENTITY_DEAD", "h->b", p) == true then b.dead = true; b.till = math.min(b.till, now() + 5) end
                if not b.dead and now() >= (b.hurtAt or 0) then b.hurtAt = now() + 1; Fly.harm("hit", p, CFG.burnHurt, (b.name or "Incendio") .. " burns a person", { fire = true, quiet = b.said }); b.said = true end
            end
            if b.unlit and (now() >= b.at or not Fx[p]) then b.unlit = nil; b.at = now(); call("FIRE::START_ENTITY_FIRE", "h,f32,i32,i32->", p, 0.0, 0, 0); Fly.leave("keep", p, 1) end
            if not b.unlit and not b.told and now() >= b.at + 0.4 then
                local yes = call("FIRE::IS_ENTITY_ON_FIRE", "h->b", p) == true
                log("GTA's fire on the person, strength " .. (b.again and "1" or "0") .. ": " .. (yes and "burning" or "NOT burning"))
                if yes or b.again then b.told = true else b.again = true; b.at = now(); call("FIRE::START_ENTITY_FIRE", "h,f32,i32,i32->", p, 1.0, 0, 0) end
            end
        end
    end
end

-- ---- the way somebody can be moved: level steps, no walls, no drops ----
local SOLID = 1 + 2 + 16 -- world, vehicles, objects; the flags of the broom and Web Shooters
local rHit, rPos, rNor, rEnt, gZ, gNor = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(8), buffer.create(16)
local function ground(x, y, z)
    if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, gZ, gNor) ~= true then return nil end
    return buffer.readf32(gZ, 0)
end
local STEP = 0.5
local function pathFor(p, x, y, z, dx, dy, want, body) -- body: with the width of a person and what is low, not only one line; heights every half metre and how far it goes
    local g = ground(x, y, z); local off = g and z - g or 1
    if off < 0 or off > 2.6 then return { z }, 0, "no ground below" end
    local free, why, wall = want, "clear", nil
    for _, o in ipairs(body and { { 0, 0 }, { 0, -0.5 }, { 0.28, 0 }, { -0.28, 0 } } or { { 0, 0 } }) do
        local ox, oy, oz = x - dy * o[1], y + dx * o[1], z + o[2]
        local id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", ox, oy, oz, ox + dx * (want + 0.5), oy + dy * (want + 0.5), oz, SOLID, p, 4)
        if not id then return { z }, 0, "no wall check" end
        buffer.fill(rHit, 0, 0); call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,i32->i32", id, rHit, rPos, rNor, rEnt, 0)
        if buffer.readu8(rHit, 0) ~= 0 then local gap = size(sub({ buffer.readf32(rPos, 0), buffer.readf32(rPos, 4), oz }, { ox, oy, oz })); free = math.min(free, math.max(0, gap - (body and 0.65 or 0.5))); wall = math.min(wall or gap, gap); why = "wall" end
    end
    local zs, last, far = { z }, g or z - off, 0
    for i = 1, math.ceil(want / STEP) do
        local d = i * STEP; if d - STEP >= free then break end
        local h = ground(x + dx * d, y + dy * d, last + 1)
        if not h or math.abs(h - last) > 0.45 then why = h and "step or edge" or "no ground"; break end
        last = h; far = d; zs[i + 1] = h + off
    end
    return zs, math.min(free, far, want), why, wall
end
local function along(e, d) -- puts the person d metres along the way
    d = math.clamp(d, 0, e.far); local i = math.floor(d / STEP); local a = e.zs[i + 1] or e.zs[#e.zs]; local b = e.zs[i + 2] or a
    place(e, e.x + e.dx * d, e.y + e.dy * d, a + (b - a) * (d / STEP - i))
end

-- ---- on whoever it hit: drawn while the spell holds them, gone with it ----
local Cars = {} -- vehicles a spell is working on
function Fly.ring(c, wide, a, b, h, l, alpha) -- a ring that faces its own x axis, turned like the F7 test's
    local ca, sa, cb, sb, ch, sh = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(h), math.sin(h); local ps = {}
    for i = 0, 20 do local t = i / 20 * 6.2832; local y, z = math.cos(t) * wide, math.sin(t) * wide
        local x1, z1 = z * sb, z * cb; local y2, z2 = y * ca - z1 * sa, y * sa + z1 * ca; table.insert(ps, { c[1] + x1 * ch - y2 * sh, c[2] + x1 * sh + y2 * ch, c[3] + z2 }) end
    Fly.line(ps, 0.12, l.col, l.core, alpha * 0.8, 0.55, 1)
end
function Fly.more(me)
    local shown = 0
    local function on(e, wide, low, high)
        if shown >= 4 then return end
        local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e.ped, true); if not x then return end
        shown += 1; if now() >= (e.lookAt or 0) then e.lookAt = now() + 0.25; e.behind = Fly.hidden({ x, y, z }, me) end
        if e.behind or e.cut then return end
        local age = now() - e.born
        if e.kind == "levioso" and e.stage ~= "land" then -- the three tilted, turning rings of the F7 test (Hogwarts' arc shape, 51 cm); they start round the chest and sink to the legs
            local l = Fly.look.levioso; local gone = e.stage == "drop" and now() - e.t or 0; local a = math.min(1, age * 5) * math.max(0, 1 - gone / 0.5); local sink = math.min(1, age / 1.5)
            local c = { x, y, z + high + (low - high) * 0.6 * sink }
            for i = 1, 3 do Fly.ring(c, wide, age * 2 + i, i * math.pi / 3, (i - 2) * 0.6 + age, l, a * 0.6) end
            if a > 0.5 and not e.held then Fly.swirl(e, c, l, 15, wide * 1.1) end
            Fly.beam({ x, y, z + low }, { x, y, (e.z or z) - 1 }, wide * 0.6, l.col, 0.12 * a) -- Hogwarts' faint beam down to the ground
            if wide < 1 and not e.thing then -- trails of a fifth of a second on hands and feet, and a puff there when the float ends
                e.tr = e.tr or {}
                for _, b in ipairs({ "SKEL_L_Hand", "SKEL_R_Hand", "SKEL_L_Foot", "SKEL_R_Foot" }) do
                    local p = bonePoint(e.ped, b); local q = e.tr[b] or {}; e.tr[b] = q
                    if p then table.insert(q, p); if #q > 12 then table.remove(q, 1) end; Fly.line(q, 0.16, l.col, l.col, 0.45 * a, 0, 1)
                        if e.stage == "drop" and gone < 0.6 then Fly.pic("smoke", p, 0.4 + 0.8 * gone, { 0.66, 0.6, 1 }, 0.26 * (1 - gone / 0.6)) end end
                end
            end
            Fly.shine(c, "levioso", 4 + wide, 8 * a)
        elseif e.kind == "accio" and age < 1.2 then -- the gold spiral is from Hogwarts' upgraded Accio; the plain one only shows it on books and rings
            local l = Fly.look.accio; local a = math.min(1, age * 6) * math.clamp((1.2 - age) / 0.5, 0, 1)
            if not e.held then if a > 0.3 then Fly.swirl(e, { x, y, z + 0.1 }, l, 26, wide * 0.9) end; local tip = Fly.tip(me); if tip and age < 1 then Fly.trail(e, tip, { x, y, z + 0.2 }, l, 46, -4) end end -- the reel-in beam, one second
            Fly.shine({ x, y, z }, "accio", 4 + wide, 5 * a)
        end
    end
    Hold.draw(me)
    for _, e in pairs(Fx) do on(e, 0.51, -0.85, 0.2) end
    for _, e in pairs(Cars) do if e.thing then on(e, e.wide, -0.3, 0.3) else on(e, 2.4, -0.4, 0.5) end end
    local n = 0
    for p, b in pairs(Burn) do -- Hogwarts keeps flames on the victim for 4.5 s; GTA's own fire burns underneath
        n += 1; Fly.burning(p, b, n, me)
    end
end

-- ---- back into the game world: what a person does afterwards is GTA's own choice ----
local After = {}; Fly.easing = {} -- easing: clips that go on until the fall has really begun. After: people a spell let go of, looked at once more 3 seconds later
local WATCH = { "SKEL_Head", "SKEL_Pelvis", "SKEL_L_Hand" }
local function speedOf(p) local x, y, z = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", p, -1); return x and { x, y, z } or { 0, 0, 0 } end
local function poseStep(e, what) -- the biggest jump of head, hips or hand from one frame to the next, beyond their speed
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e.ped, true); if not x then return end
    local t = now(); local at = {}; for i, b in ipairs(WATCH) do local p = bonePoint(e.ped, b); at[i] = p and sub(p, { x, y, z }) or false end
    if e.bones and t > e.bonesAt then
        for i = 1, 3 do if at[i] and e.bones[i] then local d = math.max(0, size(sub(at[i], e.bones[i])) - 5 * (t - e.bonesAt)) * 100; if d > (e.jump or 0) then e.jump, e.jumpAt = d, string.format("%s, a frame of %.0f ms", what, (t - e.bonesAt) * 1000) end end end
        local d = math.max(0, size(sub({ x, y, z }, e.body)) - math.max(size(speedOf(e.ped)), e.fast or 0) * (t - e.bonesAt)) * 100; e.fast = size(speedOf(e.ped)); if d > (e.hop or 0) then e.hop, e.hopAt = d, what end
    end
    e.bones, e.bonesAt, e.body = at, t, { x, y, z }
end
Fly.kicks = {}
-- where they come down: dust, a thud and a small knock, by how hard it was and how far away. Read from the speed they lose, never guessed from the time
local Boom = { soon = {}, at = -9 } -- Avada Kedavra's explosions: GTA's own, with you as the owner, so what they do counts as yours
Fly.booms = Boom
function Boom.at_(me, p, car) -- true when there was one
    if CFG.blast <= 0 or now() - Boom.at < (car and 0.15 or 0.8) then return false end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true); if not x or call("ENTITY::IS_ENTITY_DEAD", "h->b", me) == true then return false end
    local far = size({ p[1] - x, p[2] - y, p[3] - z }); local why = far < CFG.blastNear and "too close to you" or call("VISE::_IS_MISSION_ACTIVE", "->b") ~= false and "a mission" or call("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") ~= false and "a cutscene" or not Fly.nobody(me, p, 12) and "someone of a mission near" or nil
    if why then log(string.format("%s: no explosion, %s (%.0f m)", Boom.who or "Avada Kedavra", why, far)); return false end
    Own.ride.blast(); Boom.at = now(); local k = math.clamp(CFG.blast, 0, 2) * (car and 1 or 0.7) * (far < 12 and 0.6 or 1) -- weaker near you
    call("FIRE::ADD_OWNED_EXPLOSION", "h,v3,i32,f32,b,b,f32->", me, p[1], p[2], p[3], car and 5 or 0, k, true, false, far < 25 and 0.5 or 0.25) -- 5: a car blowing up, 0: a grenade
    log(string.format("%s: an explosion of yours, %s, strength %.2f, %.0f m from you", Boom.who or "Avada Kedavra", car and "a vehicle" or "the ground or a wall", k, far)); return true
end
function Boom.splash(me, p, but) -- people right beside the one it hits
    local ok, l = pcall(Fly.people, me); local n = 0
    for _, q in ipairs(ok and l or {}) do
        if n >= 4 then break end
        if q ~= but and not Fx[q] and Fly.unfit(q, me) == nil then local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", q, true); local d = x and { x - p[1], y - p[2], z - p[3] }
            if d and size(d) < CFG.splash then n += 1; local w = math.max(0.3, math.sqrt(d[1] * d[1] + d[2] * d[2])); local v = { d[1] / w * 5, d[2] / w * 5, 2.5 }
                if limp(q, 900, 2500) then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", q, v[1], v[2], v[3]); Fly.kicks[q] = { v = v, till = now() + 0.4 }; Fly.down.watch(q, "Avada Kedavra", false, v, 0.9) end
                Fly.harm("hit", q, CFG.splashHurt, "Avada Kedavra beside a person") end
        end
    end
    if n > 0 then log(string.format("Avada Kedavra: %d more beside them thrown", n)) end
end
function Boom.tick(me) -- shots that met nobody: where they meet the ground, a wall or a thing
    for i = #Boom.soon, 1, -1 do local b = Boom.soon[i]
        if now() >= b.at then table.remove(Boom.soon, i)
            local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true); local a = x and { x, y, z + 0.5 }; local d = a and sub(b.to, a); local l = d and size(d) or 0
            if l > 1 then local e = { a[1] + d[1] * (l + 1.5) / l, a[2] + d[2] * (l + 1.5) / l, a[3] + d[3] * (l + 1.5) / l }
                local yes, h = Ray.cast(me, a, e, 1 + 16); if yes == true and not Fly.props(h) then Boom.at_(me, Fly.landed(a, e), false) end end
        end
    end
end
local Down = { list = {}, at = -9 }
Fly.down = Down
local function rnd(a, b) return a + (b - a) * math.random() end
function Down.watch(p, name, car, v, half)
    if CFG.impact <= 0 then return end
    for i, w in ipairs(Down.list) do if w.p == p then table.remove(Down.list, i); break end end
    if #Down.list >= 8 then table.remove(Down.list, 1) end
    table.insert(Down.list, { p = p, name = name, car = car, half = half, v = v, vt = now(), at = now(), next = 0, n = 0 })
end
function Down.touch(w, c, d, speed) -- what they ran into: nil when there is nothing, then it was no impact
    local reach = math.max(w.half, 0.9) + 0.6 + speed * 0.05
    for _, q in ipairs({ d, { 0, 0, -1 } }) do -- the way they flew, then straight down
        if Ray.cast(w.p, c, { c[1] + q[1] * reach, c[2] + q[2] * reach, c[3] + q[3] * reach }, 1 + 2 + 16) == true then
            return { buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) }, q[3] < -0.6
        end
    end
    return nil
end
function Down.show(w, at, flat, loss)
    local far = Cam.p and size(sub(at, Cam.p)) or 0; local k = math.clamp((loss - 3) / 15, 0.1, 1) * math.clamp(CFG.impact, 0, 1.5); local big = w.car and 1.9 or 1
    if far < 45 then play(w.car and "thud_vehicle" or "thud_person", at, 0.35 + 0.65 * k); Fly.jolt(at, (w.car and 0.06 or 0.04) + (w.car and 0.07 or 0.05) * math.min(k, 1)) end
    if far < 60 and CFG.visuals then
        local soil = { 0.62, 0.56, 0.48 }
        for i = 1, math.floor(4 + 5 * k) do local x = i * 2.4 + rnd(-0.4, 0.4); local q = (1.2 + 2.6 * k) * big
            Fly.puff("haze", { at[1] + math.cos(x) * 0.2 * big, at[2] + math.sin(x) * 0.2 * big, at[3] + 0.12 }, { math.cos(x) * q, math.sin(x) * q, rnd(0.3, 0.9) }, rnd(0.7, 1.2), 0.35 * big, (0.8 + 0.9 * k) * big, 0.2 + 0.2 * k, { drag = 2.6, rise = 0.15, tint = soil, plain = true }) end
        if flat and not (Fly.G and Fly.G.rest and now() < Fly.G.rest) then Down.key = (Down.key or 0) % 2 + 1; Fly.gta("down" .. Down.key, "wash", at, (0.25 + 0.45 * k) * (w.car and 1.5 or 1), nil, nil, 0.35) end -- GTA's own dust, known to start in this game; two at once at most
        if k > 0.35 then Fly.once("dust", at, (0.5 + 0.7 * k) * big) end
    end
    log(string.format("%s: %s hits %s with %.1f m/s, %.0f m from the camera", w.name, w.what or w.car and "the vehicle" or "the person", flat and "the ground" or "a wall", loss, far))
end
function Down.tick()
    for i = #Down.list, 1, -1 do local w = Down.list[i]; local t = now()
        if not exists(w.p) or t - w.at > 4 or w.n >= 3 or CFG.impact <= 0 or (Fx[w.p] and Fx[w.p].kind ~= "avada" or Cars[w.p]) and t - w.at > 0.05 then table.remove(Down.list, i)
        elseif not Fly.kicks[w.p] then -- until the fall has begun the speed is not theirs yet
            local v = speedOf(w.p); local was = size(w.v); local d = was > 0.1 and { w.v[1] / was, w.v[2] / was, w.v[3] / was } or { 0, 0, -1 }; local loss = math.max(was - dot(v, d), w.v[3] < 0 and v[3] - w.v[3] or 0) -- a fall that ends counts too while they slide on
            if loss > 3.5 and t >= w.next then local cx, cy, cz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", w.p, true); local at, flat = nil, nil; if cx then at, flat = Down.touch(w, { cx, cy, cz }, d, was) end
                if at then w.next = t + 0.45; w.n += 1; w.v, w.vt = v, t; if t - Down.at >= 0.08 then Down.at = t; Down.show(w, at, flat, loss) end end
            end
            if loss <= 0 or t - w.vt > 0.15 then w.v, w.vt = v, t end -- the fastest of the last moments: a car gives way over several frames
        end
    end
end
function Fly.letGo(all) -- the clip ends once the game's own fall has them. Ended sooner, the body blends towards standing for those few frames and then drops: that was the jump
    for p, c in pairs(table.clone(Fly.easing)) do local there = exists(p)
        if all or not there or now() > c.till or call("PED::IS_PED_RAGDOLL", "h->b", p) == true then Fly.easing[p] = nil
            if there then call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", p, J(CLIP[c.clip][1]), J(c.clip), 0.35); if not all and now() > c.till then log(c.clip .. ": the fall did not begin within half a second") end end end
    end
end
local function afterTick(me)
    if not Safe.run("impacts", Down.tick) then table.clear(Down.list) end
    if Fly.four and not Safe.run("weapon dropping", Fly.four.tick) then Fly.four.clear() end
    if not Safe.run("explosions", Boom.tick, me) then table.clear(Boom.soon) end
    for p, k in pairs(table.clone(Fly.kicks)) do -- the fall takes a few frames to begin: the push is given once more then
        if now() > k.till or not exists(p) then Fly.kicks[p] = nil elseif call("PED::IS_PED_RAGDOLL", "h->b", p) == true then Fly.kicks[p] = nil; call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p, k.v[1], k.v[2], k.v[3] - (k.at and 9.81 * (now() - k.at) or 0)) end
    end
    Fly.letGo(false)
    for i = #After, 1, -1 do local a = After[i]
        if not exists(a.ped) then table.remove(After, i)
        elseif not a.told then
            poseStep(a, "letting go")
            if now() - a.at > 0.3 then a.told = true; log(string.format("%s handover: %.1f m/s before, %.1f m/s after; beyond their speed, the biggest step of a body part in one frame %.0f cm (%s), of the whole body %.0f cm (%s)%s", a.name, a.before, size(speedOf(a.ped)), a.jump or 0, a.jumpAt or "-", a.hop or 0, a.hopAt or "-", (a.jump or 0) > 25 and " WARNING: a visible jump" or "")) end
        elseif now() - a.at > 3 then
            table.remove(After, i); local p = a.ped; local x, y = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true); local far = x and math.sqrt((x - a.x) ^ 2 + (y - a.y) ^ 2) or 0; local v = size(speedOf(p))
            local does = call("ENTITY::IS_ENTITY_DEAD", "h->b", p) == true and "dead" or call("PED::IS_PED_RAGDOLL", "h->b", p) == true and "still on the ground" or call("PED::IS_PED_IN_COMBAT", "h,h->b", p, me) == true and "fights you" or call("PED::IS_PED_FLEEING", "h->b", p) == true and "flees" or v > 2.5 and "runs" or v > 0.4 and "walks" or "stands still"
            log(string.format("%s, 3 s later: %s, %.1f m away from there; events %s", a.name, does, far, call("PED::_GET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h->b", p) == (a.blocked == true) and "as before the spell" or Fx[p] and "blocked by the next spell" or "still blocked: WRONG"))
        end
    end
end

-- ---- vehicles: Hogwarts has none, so what happens to them is our choice, with Hogwarts' times, damping and height ----
do -- everything the rest needs hangs on CAR
local Doom = {} -- drivers who should be dead and cars that should burn: looked at once more
local function isCar(h) return h ~= nil and exists(h) and call("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", h) == true end
local KIND = { { "VEHICLE::IS_THIS_MODEL_A_TRAIN", "a train" }, { "VEHICLE::IS_THIS_MODEL_A_BOAT", "a boat" }, { "VEHICLE::_IS_THIS_MODEL_A_JETSKI", "a boat" }, { "VEHICLE::IS_THIS_MODEL_A_HELI", "an aircraft" }, { "VEHICLE::IS_THIS_MODEL_A_PLANE", "an aircraft" } }
local function massOf(v) local m = call("ENTITY::_GET_ENTITY_MASS", "h->f32", v); return m and m > 50 and m < 200000 and m or 1500 end
local function unfitCar(v, me, id)
    if call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) == v then return "your own vehicle" end
    if call("ENTITY::IS_ENTITY_DEAD", "h->b", v) == true then return "a wreck" end
    if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", v) ~= false then return "a vehicle that belongs to a mission, to you or to a script" end
    local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", v); if not model then return "an unknown vehicle" end
    for _, k in ipairs(KIND) do if call(k[1], "u64->b", model) == true then return k[2] end end
    if call("ENTITY::IS_ENTITY_ATTACHED", "h->b", v) then return "attached to something" end
    if id == "accio" and massOf(v) > CFG.carMost then return "too heavy" end
    if Cars[v] and not (id == "avada" or Fly.four and Fly.four.is[id] or id == "accio" and Cars[v].kind == "levioso") then return "still under a spell" end
    for seat = -1, 14 do local p = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, seat); if p and exists(p) and (p == me or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", p) ~= false) then return "someone from a mission, or you, sits in it" end end
    return nil
end
function CAR.half(v) -- half its length, m: a bus is held further away than a car
    local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", v); if not model then return 0 end
    local a, b = buffer.create(16), buffer.create(16); call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, a, b)
    local f = buffer.readf32; local h = math.max(math.abs(f(a, 4)), math.abs(f(b, 4)), math.abs(f(a, 0)), math.abs(f(b, 0)))
    return h == h and h < 30 and h or 0
end
local function carReleaseNow(e, why)
    Hold.over(e, why); Cars[e.ped] = nil; stopSound(e.loop); e.on = e.thing and "a thing" or "a vehicle"; if not exists(e.ped) then log(e.name .. " on " .. e.on .. " over (" .. why .. "): it no longer exists"); return end
    call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", e.ped, true)
    log(string.format("%s on %s over (%s): rose %.2f m, moved %.1f m, gravity on", e.name, e.on, why, e.up, e.far))
    if e.slam or e.throw then local k = Fly.kick(e, math.clamp(math.sqrt(1500 / e.m), 0.6, 1.15)); if k and e.thing then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e.ped, k[1], k[2], k[3]); Fly.down.watch(e.ped, e.name, false, k, CAR.half(e.ped)); Fly.down.list[#Fly.down.list].what = "the thing" elseif k then
        call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e.ped, k[1], k[2], k[3]); CAR.wear(e.ped, 0.7, 0.65); Fly.down.watch(e.ped, e.name, true, k, CAR.half(e.ped)); Fly.harm("later", 0.35, call("VEHICLE::GET_DRIVER_OF_VEHICLE", "h->h", e.ped), CFG.slamHurt, e.name .. " throws a driver"); Fly.harm("case", e.name .. " throws a vehicle", e.ped) end end
end
local function carRelease(e, why)
    local ok, x = pcall(carReleaseNow, e, why); if ok then return end
    if not Safe.toldCar then Safe.toldCar = true; log("FAULT while letting go of a vehicle: " .. tostring(x)) end
    Cars[e.ped] = nil; if exists(e.ped) then call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", e.ped, true) end
end
local function carBegin(v, me, name, kind)
    local why = isCar(v) and unfitCar(v, me, kind) or not isCar(v) and "gone" or nil; if why then log(name .. " missed the vehicle: " .. why); return nil end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", v, true); if not x then return nil end
    local g = ground(x, y, z); local m = massOf(v); if Cars[v] then carRelease(Cars[v], "taken over by " .. name) end
    local e = { ped = v, name = name, kind = kind, x = x, y = y, z = z, born = now(), t = now(), m = m, slow = math.clamp(math.sqrt(m / 1500), 0.8, 2), off = g and z - g or 0.7, base = z, v0 = speedOf(v), up = 0, far = 0 }
    if kind == "levioso" then e.lift = Fly.room(v, x, y, z, 1.2) end
    e.press = Hold.now; Cars[v] = e; CAR.blame(v, name .. " on a driver"); log(string.format("%s hits a vehicle: %.0f kg, %.1f m/s", name, m, size(e.v0))); return e
end
function CAR.thing(h, me, kind, name)
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true); if not x then return false end
    if Cars[h] then if Cars[h].kind == kind then return false end; carRelease(Cars[h], "taken over by " .. name) end
    Fly.solid.wake(h); local g = ground(x, y, z + 0.3); local wide = CAR.half(h)
    local e = { ped = h, thing = true, name = name, kind = kind, x = x, y = y, z = z, born = now(), t = now(), m = Fly.solid.mass(h), slow = 0.8, off = math.clamp(g and z - g or 0.4, 0, 3), base = z, v0 = speedOf(h), up = 0, far = 0, stop = 1.9 + wide, wide = math.clamp(wide + 0.15, 0.35, 2.4) }
    if kind == "levioso" then e.lift = Fly.room(h, x, y, z, 0.6); e.stage = "lift"; play("levioso_impact", { x, y, z }); e.loop = play("levioso_float", { x, y, z + 0.5 }) else e.stage = "pull"; play("accio_impact", { x, y, z }); e.loop = play("accio_pull", { x, y, z }) end
    e.press = Hold.now; Cars[h] = e; call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", h, false); log(string.format("%s takes a thing: %s", name, Fly.solid.name(h))); return true
end
function CAR.levioso(v, me) local e = carBegin(v, me, "Levioso", "levioso"); if e then e.stage = "lift"; call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", v, false); play("levioso_impact", { e.x, e.y, e.z }); e.loop = play("levioso_float", { e.x, e.y, e.z + 1 }) end end
function CAR.accio(v, me) local e = carBegin(v, me, "Accio", "accio"); if e then e.stage = "pull"; play("accio_impact", { e.x, e.y, e.z }); e.loop = play("accio_pull", { e.x, e.y, e.z }) end end
function CAR.incendio(v, me)
    local why = isCar(v) and unfitCar(v, me, "incendio") or not isCar(v) and "gone" or nil; if why then log("Incendio missed the vehicle: " .. why); return end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", v, true); if x then play("incendio_impact", { x, y, z }) end
    local spot = Fly.meet(me, v) or x and { x, y, z + 0.4 }; if spot then Fly.stick(v, spot, 20) end
    for _, c in ipairs(CAR.lit) do if c.car == v then log("Incendio on a vehicle that burns already: the fire takes hold in one more place"); return end end
    for _, c in ipairs(Doom) do if c.car == v then return end end
    call("FIRE::START_ENTITY_FIRE", "h,f32,i32,i32->", v, 1.0, 0, 0); table.insert(Doom, { car = v, at = now() + 0.5, born = now(), engine = call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", v) }) -- the engine is worn down bit by bit in litTick: broken at once it made a wreck within 2 s
    CAR.blame(v, "Incendio on a driver"); Fly.leave("keep", v, 2.5, true); Fly.leave("later", v, 0.3, true); Fly.harm("case", "Incendio on a vehicle", v) -- a small fire under it, no molotov: that burned the vehicle a second time
end
function CAR.which(v) -- for the log: a crash after a blast must be traceable to the kind of vehicle
    local m = call("ENTITY::GET_ENTITY_MODEL", "h->u64", v); local n = 0
    for seat = -1, 14 do local p = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, seat); if p and exists(p) then n += 1 end end
    return string.format("model %s, half length %.1f m, %.0f kg, %d people in it", type(m) == "string" and (string.gsub(string.reverse(m), ".", function(c) return string.format("%02X", string.byte(c)) end)) or type(m) == "number" and string.format("%.0f", m) or tostring(m), CAR.half(v), massOf(v), n)
end
function CAR.avada(v, me, rider, go) -- a blast: a big shove, dents, broken glass, and whoever drives (or sat under the crosshair) dies
    local why = isCar(v) and unfitCar(v, me, "avada") or not isCar(v) and "gone" or nil; if go and why == "a wreck" then why = nil; log("the vehicle is a wreck by now: thrown all the same") end; if why then log("Avada Kedavra missed the vehicle: " .. why); return end
    if Cars[v] then carRelease(Cars[v], "Avada Kedavra") end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", v, true); local mx, my = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true); if not x or not mx then return end
    local d = math.max(0.5, math.sqrt((x - mx) ^ 2 + (y - my) ^ 2)); local dx, dy = (x - mx) / d, (y - my) / d
    local k = math.clamp(math.sqrt(1500 / massOf(v)), 0.5, 1.25); local old = speedOf(v)
    if not go then log("Avada Kedavra, the vehicle: " .. CAR.which(v)); CAR.strike(v, me, rider, old, dx, dy, k)
        if Hold.hits() then Hold.pend = { car = v, rider = rider, at = now() }; log("Avada Kedavra stays on the vehicle, the knockback comes when you let go"); return end
    end
    local push = CFG.carBlast * k - (go and 0 or CFG.carJolt * k) -- a click: the knock is part of it. Lighter vehicles fly further; never more than 25 m/s in all
    local vx, vy = old[1] + dx * push, old[2] + dy * push; local most = math.max(1, math.sqrt(vx * vx + vy * vy) / 25)
    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, vx / most, vy / most, math.clamp(old[3], -5, 5) + 1.5 + 3 * k)
    call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", v, -dy * 1.6 * k, dx * 1.6 * k, 0.8 * k) -- tips away from you
    local boom = Fly.booms.at_(me, { x, y, z }, true); CAR.wear(v, boom and 0.2 or 0.3, boom and 0.1 or 0.2); Fly.harm("case", "Avada Kedavra blasts a vehicle", v)
    log(string.format("Avada Kedavra blasts a vehicle: %.0f kg, pushed with %.1f m/s", massOf(v), push))
    table.insert(Doom, { blast = v, x = x, y = y, z = z, top = z, at = now() + 2 }); CAR.after = { v = v, n = 0, at = now() + 1 }
end
function CAR.wear(v, most1, most2) -- dents and engine; in this game 0 to 1, not 0 to 1000
    local body, engine = call("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", v) or 1, call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", v) or 1
    if body <= 1 then call("VEHICLE::SET_VEHICLE_BODY_HEALTH", "h,f32->", v, math.min(body, most1)) end
    if engine <= 1 then call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", v, math.min(engine, most2)) end
end
function CAR.strike(v, me, rider, old, dx, dy, k) -- the moment the bolt lands: a knock, dents, broken glass, and whoever drives (or sat under the crosshair) dies
    local p = rider and exists(rider) and rider or call("VEHICLE::GET_DRIVER_OF_VEHICLE", "h->h", v); local hit = p and exists(p) and p ~= me
    if hit and call("PED::IS_PED_A_PLAYER", "h->b", p) == false and call("ENTITY::IS_ENTITY_DEAD", "h->b", p) ~= true then Fly.harm("hit", p, 0, "Avada Kedavra on a driver", { kill = true, done = function(dead) log("Avada Kedavra on a driver: " .. (dead and "dead" or "the game did NOT let the driver die")) end }) end
    local j = CFG.carJolt * k; old[1] += dx * j; old[2] += dy * j; old[3] += 0.5 * k
    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, old[1], old[2], old[3]); call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", v, -dy * 0.7 * k, dx * 0.7 * k, 0.2)
    for w = 0, 7 do call("VEHICLE::SMASH_VEHICLE_WINDOW", "h,i32->", v, w) end
    CAR.wear(v, 0.6, 0.55); log(string.format("Avada Kedavra hits a vehicle: knocked with %.1f m/s, glass broken, %s", j, hit and "driver hit" or "nobody at the wheel"))
end
-- people in a vehicle's seat: taken out first where the game allows it, then the spell takes them
local Seat = {}
function CAR.seat(p, v, id, me)
    if id == "avada" and Hold.hits() then CAR.avada(v, me, p); return end
    if unfitCar(v, me, "seat") then log("the person stays in the seat: " .. unfitCar(v, me, "seat")); return end
    if size(speedOf(v)) > 8 then log("too fast to take anyone out: the vehicle takes the spell"); CAR[id](v, me, p); return end
    call("PED::_WARP_PED_OUT_OF_VEHICLE", "h->", p); table.insert(Seat, { press = Hold.now, ped = p, car = v, id = id, at = now() }); log("taking the person out of the seat")
end
local function seatTick(me)
    for i = #Seat, 1, -1 do local q = Seat[i]; Hold.now = q.press
        if not exists(q.ped) or call("ENTITY::IS_ENTITY_DEAD", "h->b", q.ped) == true then table.remove(Seat, i)
        elseif call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", q.ped, false, false, false) ~= true then table.remove(Seat, i); log(string.format("out of the seat after %.2f s", now() - q.at)); part("spell", CAR.hit[q.id], q.ped, me)
        elseif now() - q.at > 0.6 then table.remove(Seat, i); log("the game does not let them out: the vehicle takes the spell"); CAR[q.id](q.car, me, q.ped) end
        Hold.now = nil
    end
end
CAR.lit = {}
local function state(v) return string.format("engine %.2f, body %.2f, health %.0f", call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", v) or -1, call("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", v) or -1, call("ENTITY::GET_ENTITY_HEALTH", "h->i32", v) or -1) end
local function litTick(me) -- a vehicle we set alight burns until it is a wreck, as with any fire in GTA
    for i = #CAR.lit, 1, -1 do local c = CAR.lit[i]
        if now() >= c.look then
            c.look = now() + 0.25; local v, age = c.car, now() - c.at; if age >= (c.say or 0) and exists(v) then c.say = math.floor(age) + 1; if c.say <= 12 then table.insert(c.told, string.format("%.1f s %s", age, state(v))) end end
            if not exists(v) or call("ENTITY::IS_ENTITY_DEAD", "h->b", v) == true then table.remove(CAR.lit, i); log(string.format("the burning vehicle is %s after %.1f s; before that: %s", exists(v) and "a wreck" or "gone", age, table.concat(c.told, " | ")))
            elseif age > 45 or unfitCar(v, me, "avada") then table.remove(CAR.lit, i); log("the burning vehicle is left to the game: " .. (unfitCar(v, me, "avada") or "too long"))
            elseif call("FIRE::IS_ENTITY_ON_FIRE", "h->b", v) ~= true and call("VEHICLE::IS_VEHICLE_ON_FIRE", "h->b", v) ~= true and c.n < 4 then c.n += 1; call("FIRE::START_ENTITY_FIRE", "h,f32,i32,i32->", v, 1.0, 0, 0); Fly.leave("keep", v, 2.5, true); log("the vehicle had stopped burning: lit again")
            else
                -- half of its engine's health goes over the seconds until the wreck, the rest after it. What the fire takes faster than that is given back; a big loss at once (shots, a crash) is not ours and stays
                local engine = call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", v) or 1
                if engine <= 2 then local plan = c.engine * (age < CFG.carWreck and 1 - 0.5 * age / CFG.carWreck or math.max(0, 0.5 - (age - CFG.carWreck) / 6)); local lost = (c.last or c.engine) - engine
                    if lost > 0.4 then c.engine = c.engine * math.max(0, engine) / math.max(c.last or c.engine, 0.01); plan = math.max(0, math.min(plan, engine)) end; c.last = plan; call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", v, plan) end
                if age >= CFG.carWreck then
                    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", v, true); local mx, my, mz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true)
                    if x and mx and size({ x - mx, y - my, z - mz }) > 8 and Fly.nobody(me, { x, y, z }, 12) and call("VISE::_IS_MISSION_ACTIVE", "->b") == false then
                        table.remove(CAR.lit, i); log("the burning vehicle blows up, by you"); call("FIRE::ADD_OWNED_EXPLOSION", "h,v3,i32,f32,b,b,f32->", me, x, y, z, 5, 1.0, true, false, 0.5) -- EXP_TAG_CAR
                    end
                end
            end
        end
    end
end
local function carTick(me)
    seatTick(me); litTick(me)
    local a = CAR.after; if a and now() >= a.at then a.n += 1; a.at = now() + 1; if a.n >= 8 then CAR.after = nil end -- the last of these lines tells when a crash came
        log(string.format("%d s after the blast: vehicle there %s, wreck %s", a.n, tostring(exists(a.v)), tostring(exists(a.v) and call("ENTITY::IS_ENTITY_DEAD", "h->b", a.v)))) end
    for i = #Doom, 1, -1 do local d = Doom[i]
        if now() >= d.at then
            if d.blast then
                table.remove(Doom, i); if exists(d.blast) then local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", d.blast, true); if x then log(string.format("2 s after the blast: the vehicle moved %.1f m, still going %.1f m/s", math.sqrt((x - d.x) ^ 2 + (y - d.y) ^ 2), size(speedOf(d.blast)))) end end
            else
                local on = exists(d.car) and (call("FIRE::IS_ENTITY_ON_FIRE", "h->b", d.car) == true or call("VEHICLE::IS_VEHICLE_ON_FIRE", "h->b", d.car) == true)
                if on or d.again or not exists(d.car) then table.remove(Doom, i); if on and CFG.carWreck > 0 then table.insert(CAR.lit, { car = d.car, at = d.born, look = now(), n = 0, told = {}, engine = math.clamp(d.engine or 1, 0.05, 1) }) end; log("Incendio on a vehicle: " .. (on and "burning, the rest is GTA's" or "NOT burning")) else d.again = true; d.at = now() + 0.6; call("FIRE::START_ENTITY_FIRE", "h,f32,i32,i32->", d.car, 1.0, 0, 0) end
            end
        end
    end
    for _, e in pairs(table.clone(Cars)) do
        local v = e.ped; local age = now() - e.t
        if not exists(v) then carRelease(e, "gone") elseif not e.thing and call("ENTITY::IS_ENTITY_DEAD", "h->b", v) == true then carRelease(e, "wrecked")
        elseif now() - e.born > (e.held and CFG.holdMost + 5 or CFG.heldAtMost) then carRelease(e, "held too long") elseif call("ENTITY::IS_ENTITY_DEAD", "h->b", me) then carRelease(e, "you died")
        elseif call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) == v then carRelease(e, "you got in")
        else
            local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", v, true)
            if x then
                e.up = math.max(e.up, z - e.z); e.far = math.max(e.far, math.sqrt((x - e.x) ^ 2 + (y - e.y) ^ 2))
                if e.thing and not e.free then
                    if e.up > 0.05 or e.far > 0.1 then e.free = true elseif age > 0.5 then Fly.solid.stuck(v, e.name); e.throw, e.slam = nil, nil; carRelease(e, "it does not move"); continue elseif not e.woke and age > 0.1 then e.woke = true; Fly.solid.wake(v) end
                end
                if Hold.car(e, me, x, y, z, age) then -- done
                elseif e.kind == "accio" and not e.thing and CAR.pull and CAR.pull(e, me, x, y, z, age, Hold.on(e) and not e.held) then -- lib/wand_cars.luau; what follows is for things, and for vehicles should that part fail
                elseif e.kind == "levioso" then
                    local top = e.lift or CFG.lift; local long = CFG.liftTime * e.slow; local h, up = top, 0 -- height wanted and how fast it changes
                    if e.stage == "lift" then local k = math.min(1, age / long); h = top * k * k * (3 - 2 * k); up = top * 6 * k * (1 - k) / long; if k == 1 then e.stage, e.t = "float", now() end
                    elseif e.stage == "float" then if age >= CFG.floatFor + Fly.linger(e) then if CFG.slam > 0 then e.slam = true; carRelease(e, "slammed"); continue end; e.stage, e.t = "drop", now() end
                    else long = 1.4 * e.slow; local k = math.min(1, age / long); h = top * (1 - k * k * (3 - 2 * k)); up = -top * 6 * k * (1 - k) / long; if k == 1 and (z - e.base < 0.03 or age > long + 0.8) then e.stage = "down" end end
                    local g = ground(x, y, z); if g and math.abs(g + e.off - e.base) < 1.5 then e.base += (g + e.off - e.base) * 0.1 end -- follows the road, not every kerb
                    local damp = math.exp(-1.5 * (now() - e.born)) -- Hogwarts' LinearDamping while floating
                    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, e.v0[1] * damp, e.v0[2] * damp, math.clamp((e.base + h - z) * 6 + up, -math.min(CFG.carRise, 2.5), CFG.carRise)); call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", v, 0, 0, 0)
                    if e.stage == "down" then carRelease(e, "finished") elseif e.stage == "float" and not e.told then e.told = true; if e.up < 0.3 then log("WARNING: the vehicle does not lift") end end
                else
                    local mx, my, mz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true); local dx, dy = mx - x, my - y; local d = math.sqrt(dx * dx + dy * dy); dx, dy = dx / math.max(d, 0.01), dy / math.max(d, 0.01)
                    e.stop = e.stop or math.min(CFG.carStop, math.max(4.5, d - 1.5)); local left = d - e.stop; local wait = Hold.on(e) and not e.held and left <= 0.3 and age < 1; local most = math.min(CFG.carPull, CFG.carPull * 1.167 * math.clamp(math.sqrt(1500 / e.m), 0.55, 1)); local want = math.min(most, age * CFG.carGrab, left * CFG.carNear); e.limit = e.limit or math.min(12, 3.5 + 1.3 * left / most + size(e.v0) / 6); local damp = math.exp(-4 * age); if not e.light then e.light = true; call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", v, false) end; local g = ground(x, y, z); if g and math.abs(g + e.off - e.base) < 2 then e.base += (g + e.off - e.base) * 0.2 end
                    local see = e.thing and math.min(math.max(1 + CAR.half(v), want * 0.15), left) or math.min(math.max(4.5, want * 0.3), left + 2); local blocked = left > 0.3 and Ray.cast(v, { x, y, z + 0.3 }, { x + dx * see, y + dy * see, z + 0.3 }, Ray.ALL) == true -- never through a wall or over a person
                    if wait then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, 0, 0, math.clamp((e.base + CFG.carFloat - z) * 5, -3, 3)) -- the click is still down: Hold.car takes it in a moment
                    elseif left <= 0.3 or blocked or age > e.limit then
                        call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, 0, 0, math.min(0, speedOf(v)[3])); carRelease(e, blocked and "something in the way" or age > e.limit and "took too long" or "finished")
                    else call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, dx * math.max(want, 0.5) + e.v0[1] * damp, dy * math.max(want, 0.5) + e.v0[2] * damp, math.clamp((e.base + CFG.carFloat - z) * 5, -3, 3)) end
                end
            end
        end
    end
end
CAR.is, CAR.unfit, CAR.tick, CAR.release, CAR.mass = isCar, unfitCar, carTick, carRelease, massOf
function CAR.clear() Doom, Seat, CAR.lit = {}, {}, {} end
end

local function healthOf(p) return call("ENTITY::GET_ENTITY_HEALTH", "h->i32", p) end
local function measure(e) -- read from the game, not from what the script asked for
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e.ped, true); if not x then return end
    if not e.m then e.m = { x = x, y = y, z = z, up = 0, far = 0, hp = healthOf(e.ped) } end
    e.m.up = math.max(e.m.up, z - e.m.z); e.m.far = math.max(e.m.far, math.sqrt((x - e.m.x) ^ 2 + (y - e.m.y) ^ 2))
end
local me0 = nil -- you
local function releaseNow(e, why, fall) -- every way out ends here
    fall = fall or e.held; Hold.over(e, why)
    if exists(e.ped) then measure(e); if e.m then log(string.format("measured on the person: rose %.2f m, moved %.1f m, health %s to %s", e.m.up, e.m.far, tostring(e.m.hp), tostring(healthOf(e.ped)))) end end
    Fx[e.ped] = nil; stopSound(e.loop)
    local p = e.ped
    if not exists(p) then log(e.name .. " over (" .. why .. "): the person no longer exists"); return end
    local dead = call("ENTITY::IS_ENTITY_DEAD", "h->b", p) == true
    if e.kind == "avada" and not e.struck then log(string.format("%s over (%s)%s", e.name, why, dead and ", dead" or "")); return end
    if e.kind == "levioso" and not dead and not fall and heightOf(e) > 0.02 then setHeight(e, 0) end
    local v = speedOf(p); local kick = not dead and (e.push or (e.slam or e.throw) and Fly.kick(e, 1)) or nil; if kick then v = kick end; local quick = size(v)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p, false)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", p, true, true, false)
    call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", p, true)
    local limped = (fall or heightOf(e) > 0.3 and e.kind ~= "accio") and not dead and limp(p, 700, 2000)
    if limped and quick > 0.2 and quick < (CFG.quick or 30) then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p, v[1], v[2], v[3]) end
    if kick then if limped then Fly.kicks[p] = { v = v, till = now() + 0.4, at = e.ease and now() or nil } end; Fly.down.watch(p, e.name, false, v, 0.9); Fly.harm("later", 0.35, p, CFG.slamHurt, e.name .. " throws a person") end
    if limped and e.ease and e.clip then Fly.easing[p] = { clip = e.clip, till = now() + 0.5 }
    elseif e.clip and not e.hand then call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", p, J(CLIP[e.clip][1]), J(e.clip), 0.35) end
    if not dead and not limped and not e.hand then call("TASK::CLEAR_PED_TASKS", "h,b,b->", p, true, false) end
    if e.blocked == false then call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, false) end
    if not dead and not e.struck and not e.hand and why ~= "Avada Kedavra" and why ~= "script stopped" and why ~= "script error" then
        table.insert(After, { ped = p, name = e.name, at = now(), before = quick, x = e.x, y = e.y, blocked = e.blocked, jump = e.jump, jumpAt = e.jumpAt, hop = e.hop, hopAt = e.hopAt, bones = e.bones, bonesAt = e.bonesAt, body = e.body })
    end
    log(string.format("%s over (%s): unfrozen, collision and gravity on%s%s", e.name, why, fall and (limped and ", the game's own fall" or ", the game refused the fall") or "", dead and ", dead" or ""))
    if e.struck then e.struck = nil; if Hold.struck == e then Hold.struck = nil end; if not dead then Hold.finish(p) end end -- however the hold ended: nobody is left standing in it
end
local function release(e, why, fall) -- and when that itself fails: at least nobody is left hanging
    local ok, x = pcall(releaseNow, e, why, fall); if ok then return end
    if not Safe.told then Safe.told = true; log("FAULT while letting go of a person: " .. tostring(x) .. "; set free the short way") end
    local p = e.ped; Fx[p] = nil; if Hold.struck == e then Hold.struck = nil end; if not exists(p) then return end
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p, false); call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", p, true, true, false); call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", p, true)
    if e.clip then call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", p, J(CLIP[e.clip][1]), J(e.clip), 0.35) end
    if e.blocked == false then call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, false) end
    if e.struck then call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", p, 0, me0, false, false) end -- as at every end of that spell
end
local function runs(e) return call("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", e.ped, J(CLIP[e.clip][1]), J(e.clip), 3) == true end
local function why(e) return string.format("its file %s, %s", call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", J(CLIP[e.clip][1])) == true and "loaded" or "NOT loaded", call("PED::IS_PED_RAGDOLL", "h->b", e.ped) == true and "the person is falling" or "the person is not falling") end
local function ready(e) -- true: go on. Held where they are until the clip runs, 0.6 s at most
    local w = e.wait; if not w then return true end
    if runs(e) then e.wait = nil; e.t, e.look = w.on, now() + 0.35; if w.n > 1 then log(e.clip .. " started at try " .. w.n) end; return true end
    if now() - w.at > 0.6 then e.wait = nil; e.t, e.look = now(), now() + 0.05; log(string.format("%s does not start (%s): lifted without it", e.clip, why(e))); return true end
    if now() - w.on > 0.2 then w.n += 1; w.on = now(); if w.n == 3 then call("TASK::CLEAR_PED_TASKS", "h,b,b->", e.ped, true, false) end; clipOn(e.ped, e.clip, 0.2, false) end
    return false
end
local function stage(e, name, clip, blend, loop, rate)
    if e.clip then log(string.format("%s ends at %.2f m", e.clip, heightOf(e))) end
    e.stage, e.t, e.clip, e.look, e.seen, e.once = name, now(), clip, now() + 0.35, nil, { blend, loop, rate }
    clipOn(e.ped, clip, blend, loop, rate)
end
local function begin(p, me, name, kind, clip) -- checks once more at the moment of the hit
    local old = kind == "accio" and Fx[p] and Fx[p].kind == "levioso" and Fx[p] or nil
    local why = unfit(p, me) or (Fx[p] and not old and "still under a spell") or nil
    if why then log(name .. " missed: " .. why); return nil end
    if clip and Dict[CLIP[clip][1]].state ~= "ready" then log(name .. ": no clips, so nothing happens to the person"); return nil end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true); local mx, my = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true)
    if not x or not mx then return nil end
    local l = math.max(0.01, math.sqrt((mx - x) ^ 2 + (my - y) ^ 2))
    local e = { ped = p, name = name, kind = kind, x = x, y = y, z = z, born = now(), dx = (mx - x) / l, dy = (my - y) / l, away = l, h0 = call("ENTITY::GET_ENTITY_HEADING", "h->f32", p) or 0 } -- dx, dy: towards you
    if call("ENTITY::IS_ENTITY_ATTACHED", "h->b", p) then call("ENTITY::DETACH_ENTITY", "h,b,b->", p, true, true); log("let go of what they sat on or held") end
    if old then stopSound(old.loop); log("taken over from Levioso at " .. string.format("%.2f m", heightOf(old))) end
    if kind == "levioso" then e.lift = Fly.room(p, x, y, z, 0.8) end
    local h0 = healthOf(p) or 0; if h0 > 100 + CFG.hurt * 3 and not old then Fly.harm("hit", p, kind == "incendio" and math.max(CFG.hurt, math.min(CFG.sear, h0 - 105)) or CFG.hurt, name .. " on a person") end -- before the clip, so it cannot cut it short
    e.press = Hold.now; Fx[p] = e; measure(e); poseStep(e, name)
    if clip then
        if old then e.blocked = old.blocked else e.blocked = call("PED::_GET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h->b", p) == true end
        call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true) -- no running away in the middle of it
        if CFG.glide and not (old and old.how == "place") then e.how = "glide"; call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", p, false) else call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p, true) end
    end
    return e
end
local function turn(e, time) -- to face you
    if e.faced then return end
    local want = math.atan2(-e.dx, e.dy); local d = (want - e.h0 + math.pi) % (2 * math.pi) - math.pi; local k = math.min(1, (now() - e.born) / time); local even = k * k * (3 - 2 * k)
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", e.ped, (e.h0 + d * even + math.pi) % (2 * math.pi) - math.pi)
    if k == 1 then e.faced = true end
end

local HIT = {}
CAR.hit = HIT
function HIT.levioso(p, me)
    local e = begin(p, me, "Levioso", "levioso", "levioso_lift"); if not e then return end
    play("levioso_impact", { e.x, e.y, e.z }); stage(e, "lift", "levioso_lift", 0.2, false); e.wait = { at = now(), on = now(), n = 1 }
end
function HIT.accio(p, me)
    local e = begin(p, me, "Accio", "accio", "accio_1"); if not e then return end
    local why; e.zs, e.far, why = pathFor(p, e.x, e.y, e.z, e.dx, e.dy, math.max(0, e.away - 2))
    log(string.format("Accio: %.1f m to pull, %.1f m free (%s)", math.max(0, e.away - 2), e.far, why))
    e.long = math.max(0.45, e.far * CFG.pull) -- Hogwarts: half a second, and never faster than 25 m/s
    play("accio_impact", { e.x, e.y, e.z }); e.loop = play("accio_pull", { e.x, e.y, e.z })
    Spell.pull = 3 - (Spell.pull or 2); e.short = e.far < 2; stage(e, "pull", "accio_" .. Spell.pull, e.short and 0.35 or 0.2, false, Spell.pull == 2 and 0.7 or 1) -- Hogwarts has two and picks one. The second throws an arm round at 15 m/s: 34 cm in one frame here, so it runs a little slower
end
function HIT.incendio(p, me, beside)
    local e = begin(p, me, "Incendio", "incendio", "incendio_stumble"); if not e then return end
    e.dx, e.dy = -e.dx, -e.dy; local why, wall; e.zs, e.far, why, wall = pathFor(p, e.x, e.y, e.z, e.dx, e.dy, STUMBLE[#STUMBLE], true); e.dx, e.dy = -e.dx, -e.dy
    e.tight = e.far < 0.6 and e.how == "glide"; if e.tight then e.far = 0 end -- no room behind them: they stay where they are
    log(string.format("Incendio: stumbles %.1f m back (%s%s)", e.far, why, e.tight and string.format(", no room: stays on the spot, wall %s", wall and string.format("%.2f m behind", wall) or "not measured") or ""))
    play("incendio_impact", { e.x, e.y, e.z })
    stage(e, "burn", "incendio_stumble", e.tight and 0.35 or 0.2, false, e.tight and 0.8 or 1)
    Burn[p] = { at = now() + CFG.burnAfter, unlit = true, till = now() + CFG.burnAfter + CFG.burnFor, sound = play("incendio_fire", { e.x, e.y, e.z }) }; Fly.leave("later", p, CFG.burnAfter + 0.2, true) -- not before: it would cut the stumble short
    if beside or CFG.scorch <= 0 then return end -- the flames spread to those right beside
    local n, all = 0, 0; for _ in pairs(Burn) do all += 1 end
    for _, q in ipairs(People.near(me)) do if n >= 3 or all + n >= CFG.holdBurn then break end
        if q ~= p and not Burn[q] and not Fx[q] and unfit(q, me) == nil then local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", q, true); if x and size({ x - e.x, y - e.y, z - e.z }) < CFG.scorch then n += 1; HIT.incendio(q, me, true) end end end
    if n > 0 then log(string.format("Incendio: %d more beside them caught fire", n)) end
end
function HIT.avada(p, me, soft) -- soft: at the end of a hold, straight down
    if not soft and not Fx[p] and Hold.hits() and Dict["hlspell@struck"].state == "ready" then -- still held: struck, and kept so (Hogwarts' reaction to Crucio; Avada Kedavra has none of its own)
        local e = begin(p, me, "Avada Kedavra", "avada", "struck_start")
        if e then e.struck, e.held, e.heldAt = true, true, now(); Hold.struck = e; stage(e, "struck", "struck_start", 0.12, false); return end
    end
    if Fx[p] and Fx[p].kind ~= "avada" then release(Fx[p], "Avada Kedavra", true) end
    local e = Fx[p] == nil and not (call("PED::IS_PED_A_PLAYER", "h->b", p) or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", p) ~= false) and exists(p) and call("ENTITY::IS_ENTITY_DEAD", "h->b", p) ~= true and call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) ~= true
    if not e then log("Avada Kedavra missed: the person is gone, dead or in a vehicle"); return end
    local x, y = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true); local mx, my = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true); if not x or not mx then return end
    local l = math.max(0.01, math.sqrt((x - mx) ^ 2 + (y - my) ^ 2))
    e = { soft = soft, ped = p, name = "Avada Kedavra", kind = "avada", born = now(), t = now(), dx = (x - mx) / l, dy = (y - my) / l }; Fx[p] = e; measure(e)
    if not soft then local z = select(3, call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true)); if z then Fly.booms.splash(me, { x, y, z }, p) end end
    local ok = limp(p, 1500, 5000) -- Hogwarts has no death clip for this spell: a plain ragdoll
    Fly.harm("hit", p, 0, "Avada Kedavra on a person", { kill = true })
    e.limp = ok; log("Avada Kedavra hits: ragdoll " .. (ok and "accepted" or "refused, the game's own death instead"))
end

local function smooth(k) k = math.clamp(k, 0, 1); return k * k * (3 - 2 * k) end
local function pulled(k) k = math.clamp(k, 0, 1); return math.min(1, 3.3792 * (k ^ 3 - 2 * k * k + k) + 3 * k * k - 2 * k ^ 3 + 0.0971 * (k ^ 3 - k * k)) end -- C_NpcReact_Accio_Speed
local function drop(e) if e.stage == "lift" or e.stage == "float" then e.from = heightOf(e); stage(e, "drop", "levioso_drop", 0.35, false); stopSound(e.loop); e.loop = nil end end
local TICK = {}
function TICK.levioso(e, age, done)
    if e.stage == "lift" then
        setHeight(e, e.lift * smooth(age / CFG.liftTime))
        if done then e.loop = play("levioso_float", { e.x, e.y, e.z + 1 }); stage(e, "float", "levioso_float", 0.2, true) end
    elseif e.stage == "float" then
        setHeight(e, e.lift)
        if age >= CFG.floatFor + Fly.linger(e) then if CFG.slam > 0 then e.slam = true; release(e, "slammed", true) else drop(e) end end
    elseif e.stage == "drop" then
        local k = math.clamp((age / 1.133 - 0.4) / 0.55, 0, 1); setHeight(e, e.from * (1 - k * k))
        if done then setHeight(e, 0); stage(e, "land", "levioso_land", 0.45, false) end
    else if e.how == "glide" then setHeight(e, 0) end; if done then release(e, "finished") end end
end
function TICK.accio(e, age) -- half a second to you, held there in the pose, then down
    turn(e, e.short and 0.4 or 0.25); along(e, e.far * (CFG.snap and 1 - (1 - math.clamp(age / e.long, 0, 1)) ^ 2 or pulled(age / e.long)))
    if e.loop and vise.audio.move and age < e.long + 0.1 then local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e.ped, true); if x then pcall(vise.audio.move, e.loop, x, y, z) end end
    if age >= e.long + 1.567 then release(e, "finished", true) end -- 0.2 s before the clip's end, where Hogwarts goes over to its fall
end
function TICK.incendio(e, age, done)
    turn(e, e.tight and 0.5 or 0.25)
    if e.tight then -- the clip leans back into the wall and GTA pushes them out of it: give way to that, never pull them back in. Pulling was the jump of 25 cm
        local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e.ped, true)
        if x then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e.ped, 0, 0, math.clamp((e.z - z) * 5, -1.5, 1.5)); e.x, e.y = x, y end
        if done then release(e, "finished") end; return
    end
    local i = math.min(age / 0.2, #STUMBLE - 1); local n = math.floor(i); local a = STUMBLE[n + 1]; local d = a + ((STUMBLE[n + 2] or a) - a) * (i - n)
    e.dx, e.dy = -e.dx, -e.dy; along(e, d); e.dx, e.dy = -e.dx, -e.dy
    if done then release(e, "finished") end
end
function TICK.avada(e, age)
    local dead = call("ENTITY::IS_ENTITY_DEAD", "h->b", e.ped) == true
    if not e.pushed and (call("PED::IS_PED_RAGDOLL", "h->b", e.ped) == true or age > 0.3) then
        e.pushed = true; call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e.ped, e.dx * CFG.push * (e.soft and 0.25 or 1), e.dy * CFG.push * (e.soft and 0.25 or 1), e.soft and 0 or CFG.push * 0.35); if not e.soft then Fly.down.watch(e.ped, e.name, false, { e.dx * CFG.push, e.dy * CFG.push, CFG.push * 0.35 }, 0.9) end
    end
    if e.limp == false and age > (e.limps or 0) * 0.12 + 0.08 and (e.limps or 0) < 7 and call("PED::IS_PED_RAGDOLL", "h->b", e.ped) ~= true then e.limps = (e.limps or 0) + 1; if limp(e.ped, 1500, 5000) then e.limp = true; log("the fall was accepted at try " .. e.limps + 1) end end
    if age > 1 then release(e, dead and "finished" or "the game did NOT let the person die") end
end
-- ---- held click: Levioso and Accio keep hold of one person or vehicle, Incendio keeps blowing. Built like Hogwarts' Wingardium Leviosa ----
do
local ZOOM = { far = J("INPUT_SNIPER_ZOOM_IN_SECONDARY"), near = J("INPUT_SNIPER_ZOOM_OUT_SECONDARY") } -- what TrueKeys sends for the mouse wheel while the right button is down; there the wheel does not change the weapon
local QUIET = {}; for _, n in ipairs({ "ACCURATE_AIM", "PHONE", "PHONE_CAMERA", "SELECT_RADAR_MODE", "MAINTAIN_RADAR_MODE", "REVEAL_HUD", "DROP_WEAPON", "TOGGLE_WEAPON_SCOPE", "WEAPON_SPECIAL" }) do table.insert(QUIET, J("INPUT_" .. n)) end -- switched off for the frame only, so whatever ends the hold brings them back
local function wish() -- 1 farther, -1 nearer, 0; and through what
    local ok, r, how = pcall(function()
        if call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, ZOOM.far) == true then return 1, "mouse wheel" elseif call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, ZOOM.near) == true then return -1, "mouse wheel" end
        local n = Fly.four and Fly.four.notch() or 0; if n ~= 0 then return -n, "mouse wheel" end
        if Menu.down("far") then return 1, "button" elseif Menu.down("near") then return -1, "button" end
        return 0
    end)
    return ok and r or 0, how
end
function Hold.reach(e, dt)
    for _, h in ipairs(QUIET) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end
    local w, how = wish(); e.want = math.clamp((e.want or e.reach) + w * CFG.reachSpeed * dt, e.near, e.farMost) -- one notch of the wheel is about 60 cm
    if how and not Hold.told then Hold.told = {} end; if how and not Hold.told[how] then Hold.told[how] = true; log("distance changed with the " .. how) end
    if w ~= 0 then e.moved = true; if how == "mouse wheel" then Hold.wheelAt = now() end end
    e.reach += math.clamp((e.want - e.reach) * (1 - math.exp(-7 * dt)), -CFG.reachSpeed * dt, CFG.reachSpeed * dt) -- starts and stops softly
end
local function pos(h) local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true); return x and { x, y, z } or nil end
function Hold.on(e) return Hold.press ~= nil and e.press == Hold.press end -- still the same press that cast this spell
function Hold.long() return Hold.press ~= nil and now() - Hold.press.at >= CFG.holdAfter end
function Hold.arm() return Hold.long() and (Hold.press.id ~= "avada" or Hold.struck ~= nil or Hold.pend ~= nil) end
function Hold.hits() return Hold.now ~= nil and Hold.now == Hold.press and Hold.long() end -- the click is still down at the moment of the hit
function Hold.start(id, leave) Hold.press = { at = now(), id = id, leave = now() + leave } end
function Hold.stop(why)
    if Hold.fire then
        local f = Hold.fire; Hold.fire = nil; stopSound(f.hum); f.stopped = now();
        play("incendio_end", f.tip); if f.dir and now() - f.at > 1 then local q = f.len * 0.7; Fly.gta("after", "smoke", { f.tip[1] + f.dir[1] * q, f.tip[2] + f.dir[2] * q, f.tip[3] + f.dir[3] * q - 0.3 }, 0.18, nil, { 0.35, 0.32, 0.30 }, 0.7) end; log(string.format("fire stream over (%s): %.1f s, touched %d people and %d vehicles%s", why, now() - f.at, f.people, f.cars, f.missN and string.format("; on a vehicle for %.1f s, its end %.0f cm beside the crosshair, at worst %.0f", f.missN * 0.1, f.missSum / f.missN * 100, f.missMost * 100) or ""))
        if D then D.castAt = math.max(D.castAt, now() + 0.2) end
    end
    Hold.why = why; Hold.press, Hold.struck = nil, nil; local q = Hold.pend; Hold.pend = nil -- the blast comes when you let go, or whatever else ends the hold
    if q then log(string.format("the bolt stayed on the vehicle for %.1f s (%s)", now() - q.at, why)); Hold.fade = { ped = q.car, at = now(), kind = "avada", s = q.s }; Hold.now = nil; if exists(q.car) then CAR.avada(q.car, me0, q.rider, true); local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", q.car, true); if x then Fly.tell("avada", "car", { x, y, z }) end end end
end
function Hold.clear() Hold.stop("cleared"); Hold.fade = nil end
local function hum(o, file, at, long) -- starts the next round just before this one ends; the files fade in and out for 0.3 s
    if not at then return end
    if not o.hum or now() >= (o.humAt or 0) then o.hum = play(file, at, 0.8); o.humAt = now() + (o.hum and long - 0.3 or 3)
    elseif vise.audio and vise.audio.move then pcall(vise.audio.move, o.hum, at[1], at[2], at[3]) end
end

local function goal(e, me, off) -- where the crosshair wants it: e.reach metres from you, over the ground, on this side of walls
    local m = pos(me); if not m or not Cam.f then return nil end
    local c = { m[1], m[2], m[3] + 0.5 }; local f = Cam.f
    local ahead = math.max(0, dot(sub(c, Cam.p), f)); local r = e.reach
    local g = { Cam.p[1] + f[1] * (ahead + r), Cam.p[2] + f[2] * (ahead + r), Cam.p[3] + f[3] * (ahead + r) }
    local down = -math.deg(asin(f[3])) -- Hogwarts lifts it as you look down: 0.2 m at 15 degrees, 1.88 m at 90
    if down > 0 then g[3] += down < 15 and down / 15 * 0.2 or 0.2 + (down - 15) / 75 * 1.68 end
    local dx, dy = g[1] - m[1], g[2] - m[2]; local flat = math.sqrt(dx * dx + dy * dy); local least = e.near * 0.9
    if flat < least then -- never on top of you
        local h = math.sqrt(f[1] * f[1] + f[2] * f[2]); if h < 0.05 then return nil end
        g[1], g[2] = m[1] + f[1] / h * least, m[2] + f[2] / h * least
    end
    local way = sub(g, c); local long = size(way); local room = e.car and not e.thing and 2.6 or 0.6
    if Ray.cast(e.ped, c, { c[1] + way[1] * (1 + room / long), c[2] + way[2] * (1 + room / long), c[3] + way[3] * (1 + room / long) }, SOLID) == true then
        local hit = { buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) }; local free = math.max(0, size(sub(hit, c)) - room)
        if free < long then local k = free / long; g = { c[1] + way[1] * k, c[2] + way[2] * k, c[3] + way[3] * k } end
    end
    local floor = ground(g[1], g[2], math.max(g[3], m[3]) + 0.5); if floor then g[3] = math.max(g[3], floor + off + 0.4) end -- Hogwarts' RiseHeight 40 cm
    g[3] = math.min(g[3], m[3] + CFG.holdHigh) -- Hogwarts' WingardiumMaxHeight
    return g, floor
end
local function carry(e, me, off, most) -- one step, by speed; true if it could be done
    local p = pos(e.ped); local t = now(); local dt = math.clamp(t - (e.ct or t - 0.0167), 0.004, 0.1); e.ct = t; if not p then return false end
    Hold.reach(e, dt)
    local g, floor = goal(e, me, off); g = g or p
    if Own.ride.on then g = Own.ride.round(pos(me), p, g); if dot(sub(g, p), sub(g, p)) > 0.01 then most = math.min(CFG.rideSpeed or most, math.sqrt(1.1 * CFG.holdStep * size(sub(g, p)))) end end
    local v = sub(g, p); local ramp = math.min(1, (t - e.heldAt) / 0.5); local k = 5 * ramp -- Hogwarts: full strength after half a second
    v = { v[1] * k, v[2] * k, v[3] * k }; local l = size(v); if l > most then v = { v[1] * most / l, v[2] * most / l, v[3] * most / l } end
    local own = Own.ride.on and Own.ride.v or nil; if own then Own.ride.holds(e.ped) end
    local dv = sub(v, e.vel); local step = size(dv); local limit = CFG.holdStep * dt -- no jerks
    if step > limit then v = { e.vel[1] + dv[1] * limit / step, e.vel[2] + dv[2] * limit / step, e.vel[3] + dv[3] * limit / step } end
    e.vel = v; if own then v = { v[1] + own[1], v[2] + own[2], v[3] + own[3] } end
    if e.how == "place" then putInPlace(e, p[1] + v[1] * dt, p[2] + v[2] * dt, p[3] + v[3] * dt) else call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e.ped, v[1], v[2], v[3]) end
    e.x, e.y = p[1], p[2]; if floor then e.z = floor + off end
    local lag = size(sub(g, p)); if t - e.heldAt > 2 then e.lag = math.max(e.lag or 0, lag) end; e.high = math.max(e.high or 0, p[3] - e.z)
    if not e.near5 and lag < 0.5 then e.near5 = t - e.heldAt end
    Arm.at, Arm.atUntil = { p[1], p[2], p[3] + 0.2 }, t + 0.15; hum(e, "wingardium_hold", p, 15.79)
    return true
end
local function take(e, me, near, far, reach, what)
    local m, p = pos(me), pos(e.ped); if not m or not p then return false end
    e.held, e.heldAt, e.vel, e.near, e.farMost = true, now(), speedOf(e.ped), near, far; if Own.ride.on then e.vel = sub(e.vel, Own.ride.v) elseif size(e.vel) > 30 then e.vel = { 0, 0, 0 } end
    e.reach = math.clamp(reach or size(sub(p, m)), near, far); stopSound(e.loop); e.loop = nil
    if e.kind == "levioso" then play("wingardium_start", p) end
    log(string.format("%s: holding %s, %.1f m away", e.name, what, e.reach)); e.want = e.reach;
    return true
end
function Hold.over(e, why) -- the beam fades for half a second, as in Hogwarts
    stopSound(e.hum); e.hum = nil; if not e.held then return end
    local v = exists(e.ped) and speedOf(e.ped) or { 0, 0, 0 }
    Hold.fade = { ped = e.ped, at = now(), kind = e.kind, s = e.s }
    if e.struck then log(string.format("Avada Kedavra held for %.1f s (%s)", now() - e.heldAt, why)); return end
    log(string.format("%s: let go after %.1f s (%s) at %.1f m/s, %.1f m up; followed the crosshair within half a metre after %s, at most %.1f m behind it", e.name, now() - e.heldAt, why, size(v), e.high or 0, e.near5 and string.format("%.1f s", e.near5) or "never", e.lag or 0) .. (e.moved and string.format(", distance set to %.1f m", e.reach) or ""))
end
function Hold.person(e, me, age, done) -- true: this frame is done
    if e.struck then -- Avada Kedavra: stays struck until you let go; release() then kills
        if not Hold.on(e) then release(e, Hold.why or "you let go", true)
        else
            if e.clip == "struck_start" and done then stage(e, "struck", "struck_loop", 0.25, true) end
            if e.how == "glide" then place(e, e.x, e.y, e.z) end
            Arm.at, Arm.atUntil = chest(e.ped) or { e.x, e.y, e.z }, now() + 0.15
        end
        return true
    end
    if not e.held then
        if Own.ride.on and not Own.ride.tow then return false end
        if not Hold.on(e) or not Hold.long() or e.how == nil then return false end
        if e.kind == "levioso" and not ((e.stage == "lift" or e.stage == "float") and now() - e.born >= 0.25) or e.kind == "accio" and age < (Own.ride.on and 0.2 or e.long) or e.kind ~= "levioso" and e.kind ~= "accio" then return false end
        if not take(e, me, CFG.holdNear, CFG.holdFar, e.kind == "accio" and 2 or nil, "a person") then return false end
        if e.kind == "accio" and not Own.ride.on then e.near = 1.75 end
    end
    if not Hold.on(e) then e.throw = Hold.why == "you let go"; release(e, Hold.why or "you let go", true); return true end
    if e.stage == "lift" and done or e.stage == "pull" and age >= math.min(e.long + 1.3, 1.95) then stage(e, "float", "levioso_float", 0.3, true) end
    if not carry(e, me, 1, CFG.holdSpeed) then release(e, "lost", true) end
    return true
end
function Hold.car(e, me, x, y, z, age) -- the same for a vehicle
    if not e.held then
        if Own.ride.on and not Own.ride.tow then return false end
        if not Hold.on(e) or not Hold.long() or now() - e.born < 0.25 or e.stage == "drop" or e.stage == "down" then return false end
        if e.kind == "accio" and not Own.ride.on then
            local m = pos(me); if not m then return false end
            local dx, dy = m[1] - x, m[2] - y; local d = math.max(0.01, math.sqrt(dx * dx + dy * dy)); if d > (e.stop or CFG.carStop) + 0.6 and age <= 5.9 and (size(speedOf(e.ped)) > 0.6 or age < 1) then return false end
        end
        e.car = true; local near = e.thing and math.max(CFG.holdNear, CAR.half(e.ped) + 1) or math.max(4.5, CAR.half(e.ped) + (CFG.clear or 2)); if not take(e, me, near, math.max(CFG.holdCar, near + 5), e.kind == "accio" and (e.stop or CFG.carStop) or nil, e.thing and "a thing" or "a vehicle") then return false end
        call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", e.ped, false)
    end
    if not Hold.on(e) then e.throw = Hold.why == "you let go"; CAR.release(e, Hold.why or "you let go"); return true end
    if not carry(e, me, e.off, CFG.holdSpeed * math.clamp(1500 / e.m, 0.4, 1)) then CAR.release(e, "lost"); return true end
    call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", e.ped, 0, 0, 0)
    return true
end

-- the fire stream: rays from the wand's tip, ten times a second; who is touched burns exactly as from one Incendio
local function count(t) local n = 0; for _ in pairs(t) do n += 1 end; return n end
function Hold.see(e, me, h, up) -- ends the beam at what is in between; after a moment the spell lets go
    if not Fly.solid then return end; local p, tip = exists(h) and pos(h), Fly.tip(me) or tipPoint(me); if not p or not tip then return end
    if Fly.solid.hold(e, me, tip, { p[1], p[2], p[3] + up }, e.car and not e.thing and 1.6 or 1) then Hold.stop("a wall in between") end
end
function Hold.to(e, p, up) return Fly.solid and Fly.solid.fine(e, p, up) or { p[1], p[2], p[3] + up } end
local function touch(f, h, me)
    if call("ENTITY::IS_ENTITY_A_PED", "h->b", h) == true and call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true then local v = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", h, false); if v and CAR.is(v) then h = v end end
    if CAR.is(h) then
        if not CFG.cars or f.lit[h] or CAR.unfit(h, me, "incendio") then return end
        f.touch[h] = (f.touch[h] or 0) + 1 -- a vehicle has to be in the fire for a third of a second, so a sweep does not blow up the street
        if f.touch[h] >= (CFG.touch or 3) and count(Hold.carsLit) < CFG.holdCars then f.lit[h] = true; Hold.carsLit[h] = now(); f.cars += 1; CAR.incendio(h, me) end
    elseif call("ENTITY::IS_ENTITY_A_PED", "h->b", h) == true then
        local b = Burn[h]
        if b then b.first = b.first or now(); if not b.dead and now() >= (b.touchAt or b.first + 0.4) then b.touchAt = now() + 0.4; if (healthOf(h) or 0) > 100 then Fly.harm("hit", h, CFG.touchHurt, "Incendio held on a person", { fire = true, quiet = true }) end end if not b.unlit then b.till = math.max(b.till, math.min(now() + 3, b.first + math.max(12, CFG.burnFor))) end -- burns on while it stays in the fire
        elseif not Fx[h] and count(Burn) < CFG.holdBurn and not unfit(h, me) then HIT.incendio(h, me); if Burn[h] then f.people += 1 end end
    else f.touch[h] = (f.touch[h] or 0) + 1; if f.touch[h] == 3 then Fly.alight(h) end
    end
end
Hold.carsLit = {}
local function stream(me)
    for v, at in pairs(table.clone(Hold.carsLit)) do if now() - at > 10 or not exists(v) then Hold.carsLit[v] = nil end end
    local pr = Hold.press
    if not Hold.fire then
        if not (pr and pr.id == "incendio" and (not Own.ride.on or Own.ride.fire) and Hold.long() and now() >= pr.leave + 0.15 and D and P.on) then return end
        Hold.fire = { at = now(), len = 1, want = SPELLS[3].range, lit = {}, touch = {}, people = 0, cars = 0, look = 0 }; log("fire stream starts")
    end
    local f = Hold.fire; local tip = Fly.tip(me) or tipPoint(me); if not tip or not D or not P.on then Hold.stop("no wand"); return end
    if now() - f.at > CFG.holdMost then Hold.stop("long enough"); return end
    local m = pos(me); local d = aimLine(me); if not m or not d then return end
    f.tip = tip; local range = SPELLS[3].range
    if Cam.f and dot(d, Cam.f) > 0.5 then -- meets the crosshair where the crosshair meets the world: a wall, a car, the ground; else at the end of its reach
        local ahead = math.max(0, dot(sub(tip, Cam.p), Cam.f)); local t = now()
        if t >= (f.eyeAt or 0) then f.eyeAt = t + 0.05
            local a, b = { Cam.p[1] + Cam.f[1] * ahead, Cam.p[2] + Cam.f[2] * ahead, Cam.p[3] + Cam.f[3] * ahead }, { Cam.p[1] + Cam.f[1] * (ahead + range), Cam.p[2] + Cam.f[2] * (ahead + range), Cam.p[3] + Cam.f[3] * (ahead + range) }
            local yes, h = Ray.cast(me, a, b, Ray.ALL); f.eye, f.nor, f.eyeOn = range, nil, nil
            if yes then f.eye = math.max(1, size(sub({ buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) }, a))); f.eyeOn = h or true
                local n = unit({ buffer.readf32(Ray.nor, 0), buffer.readf32(Ray.nor, 4), buffer.readf32(Ray.nor, 8) }); if n and dot(n, Cam.f) < 0 then f.nor = n end end
        end
        f.mark = f.mark and f.mark + (f.eye - f.mark) * (1 - math.exp(-math.min(0.1, t - f.markAt) / 0.04)) or f.eye; f.markAt = t; local far = ahead + f.mark
        local to = { Cam.p[1] + Cam.f[1] * far, Cam.p[2] + Cam.f[2] * far, Cam.p[3] + Cam.f[3] * far }
        d = unit(sub(to, tip)) or d; f.on = f.eyeOn and size(sub(to, tip)) or nil; Arm.at, Arm.atUntil = to, now() + 0.15
    else f.on, f.nor = nil, nil end
    f.dir = d
    if now() >= f.look then
        f.look = now() + 0.1; local r = unit({ d[2], -d[1], 0 }) or { 1, 0, 0 }; local u = { r[2] * d[3], -r[1] * d[3], r[1] * d[2] - r[2] * d[1] }
        local start = { m[1], m[2], tip[3] }; f.want = range; local seen = {}
        for i, q in ipairs({ { 0, 0 }, { 0.5, 0 }, { -0.5, 0 }, { 0, 0.45 }, { 0, -0.6 }, { 1, 0 }, { -1, 0 } }) do
            local to = { tip[1] + d[1] * range + r[1] * q[1] + u[1] * q[2], tip[2] + d[2] * range + r[2] * q[1] + u[2] * q[2], tip[3] + d[3] * range + u[3] * q[2] }
            local yes, h = Ray.cast(me, i == 1 and start or tip, to, Ray.ALL) -- the first one starts inside you: the tip may be through a wall
            if yes then
                if i == 1 then f.want = math.max(0.5, size(sub({ buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) }, tip)))
                    if not h or call("ENTITY::IS_ENTITY_A_PED", "h->b", h) ~= true and call("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", h) ~= true and not Fly.props(h) then local p = Fly.landed(start, to); if p then Fly.leave("at", me, p) end end
                    if f.on and f.on < range and f.want > f.on - 0.6 then f.want = f.on end -- the crosshair's own point is the exact one
                    if h and CAR.is(h) then f.car = h; local why = CAR.unfit(h, me, "incendio"); if why == "a wreck" then Fly.stick(h, { tip[1] + d[1] * f.want, tip[2] + d[2] * f.want, tip[3] + d[3] * f.want }, 6) end
                        if Cam.f then local e = { tip[1] + d[1] * f.len, tip[2] + d[2] * f.len, tip[3] + d[3] * f.len }; local w = sub(e, Cam.p); local k = dot(w, Cam.f); local miss = math.sqrt(math.max(0, dot(w, w) - k * k)); f.missN = (f.missN or 0) + 1; f.missSum = (f.missSum or 0) + miss; f.missMost = math.max(f.missMost or 0, miss) end end
                end
                if h and h ~= me and exists(h) and not seen[h] then seen[h] = true; touch(f, h, me) end
            end
            if i == 1 and yes and f.want < 1 and not h then break end
        end
    end
    f.len = f.len + math.clamp(f.want - f.len, -0.8, 0.35)
    if Fly.solid then -- every frame: never through a car that drives in between
        local p, n = Fly.solid.cast(me, tip, { tip[1] + d[1] * f.len, tip[2] + d[2] * f.len, tip[3] + d[3] * f.len }, Ray.ALL)
        if p then local l = math.max(0.5, size(sub(p, tip))); if l < f.len then if l < f.want - 0.3 then f.want = l; f.nor = n and dot(n, d) < 0 and n or f.nor end; f.len = l end end
    end
    hum(f, "incendio_hold", tip, 23.19)
end

-- what you see
Fly.look.wing = { col = Fly.look.levioso.col, core = { 0.85, 0.67, 1.0 } } -- the core is the colour of Hogwarts' Wingardium beam (2.08, 1.22, 3 as light)
local function ribbon(a, b, l, alpha) -- 20 points, 6 cm at the wand (Hogwarts: 1.4) to 27 cm at the target, swaying by 13.5 cm
    if alpha <= 0.02 then return end
    local f, r, u = unit(sub(b, a)), nil, nil; if not f then return end
    r = unit({ f[2], -f[1], 0 }) or { 1, 0, 0 }; u = { r[2] * f[3], -r[1] * f[3], r[1] * f[2] - r[2] * f[1] }; local long = size(sub(b, a)); local t = now()
    Fly.beam(a, b, 0.42, l.col, 0.24 * alpha)
    for k = 0, 1 do
        local ps = {}
        for i = 0, 20 do
            local n = i / 20; local w = 0.135 * math.sin(math.pi * math.min(1, n * 1.1)) * (k == 0 and 1 or -1.3); local x = n * long
            local s, h = w * math.sin(x * 1.9 - t * 7 + k), w * 0.8 * math.sin(x * 1.3 - t * 5.2 + 2 + k * 2)
            table.insert(ps, { a[1] + (b[1] - a[1]) * n + r[1] * s + u[1] * h, a[2] + (b[2] - a[2]) * n + r[2] * s + u[2] * h, a[3] + (b[3] - a[3]) * n + u[3] * h })
        end
        Fly.line(ps, k == 0 and 0.10 or 0.05, l.col, l.core, alpha * (k == 0 and 0.9 or 0.55), 0.8, 1, 0.003, k == 0 and 0.27 or 0.12)
    end
end
function Hold.bolt(o, tip, to, a) -- the bolt that stays: the same one as on a click, new jags 16 times a second
    local d = sub(to, tip); local len = size(d); if len < 0.3 then return end; local f = unit(d); o.s = o.s or { seed = math.random() * 6.28, born = now() }; local s = o.s; s.from, s.to, s.fade = tip, to, a * (0.92 + 0.08 * math.sin(now() * 12))
    Fly.draw.avada(s, Fly.look.avada, len, len, f, Fly.r, Fly.u, now() - s.born)
end
function Hold.draw(me)
    if Hold.pend then local q = Hold.pend; local p, tip = pos(q.car), Fly.tip(me); if p and tip then Hold.bolt(q, tip, Hold.to(q, p, 0.4), 1); if not q.cut then Fly.struck({ p[1], p[2], p[3] + 0.4 }, q, 1.6) end; Fly.shine(tip, "avada", 5, 6) end end
    for _, list in ipairs({ Fx, Cars }) do for _, e in pairs(list) do
        if e.held then
            local p, tip = pos(e.ped), Fly.tip(me)
            if p and tip and e.struck then local c = chest(e.ped) or p; Hold.bolt(e, tip, Hold.to(e, c, 0), 1); if not e.cut then Fly.struck(c, e, 1) end; Fly.pic("glow", tip, 0.45, Fly.look.avada.col, 0.7); Fly.pic("flare", tip, 0.3, Fly.look.avada.core, 0.8); Fly.shine(tip, "avada", 5, 6)
            elseif p and tip then
                local l = e.kind == "accio" and Fly.look.accio or Fly.look.wing; local w = Hold.to(e, p, 0.1); ribbon(tip, w, l, math.min(1, (now() - e.heldAt) * 4)); if e.cut then Fly.pic("glow", w, 0.4, l.col, 0.6); Fly.pic("flare", w, 0.25, l.core, 0.7) end; Fly.trail(e, tip, w, l, 42, e.kind == "accio" and -3 or 1.5); Fly.swirl(e, e.cut or p, l, e.cut and 3 or 16, e.cut and 0.2 or e.m and type(e.m) == "number" and not e.thing and 1.6 or 0.6); if (e.up or 0) < 3 and now() >= (e.washAt or 0) then e.washAt = now() + 0.6; Fly.ground(me, { p[1], p[2], p[3] - 0.6 }, "wash", 0.2) end
                Fly.pic("glow", tip, 0.32, l.col, 0.6); Fly.pic("flare", tip, 0.2, l.core, 0.7); Fly.shine(tip, e.kind, 4, 5); Fly.shine(p, e.kind, 6, 5)
            end
        end
    end end
    local o = Hold.fade
    if o then
        local a = 1 - (now() - o.at) / 0.514; local p, tip = exists(o.ped) and pos(o.ped), Fly.tip(me)
        local up = o.kind == "avada" and 0.2 or 0.1; local w = p and tip and (Fly.solid and Fly.solid.cut(me, tip, { p[1], p[2], p[3] + up }, o.ped) or { p[1], p[2], p[3] + up })
        if a <= 0 or not p or not tip then Hold.fade = nil elseif o.kind == "avada" then Hold.bolt(o, tip, w, a) else ribbon(tip, w, o.kind == "accio" and Fly.look.accio or Fly.look.wing, a) end
    end
    local f = Hold.fire
    if f and f.dir then
        Fly.stream(f, me)
    end
end
function Hold.tick(me)
    if Hold.press and not Hold.down() then Hold.stop("you let go") end
    if Hold.press and (call("ENTITY::IS_ENTITY_DEAD", "h->b", me) == true) then Hold.stop("you died") end
    if Hold.press and now() - Hold.press.at > CFG.holdMost then Hold.stop("long enough") end
    local q = Hold.struck or Hold.pend
    if Hold.press and q then
        local h = q.car or q.ped; local p, m = exists(h) and pos(h) or nil, pos(me)
        if q.car and p then Arm.at, Arm.atUntil = { p[1], p[2], p[3] + 0.4 }, now() + 0.15 end
        if not p or not m then Hold.stop("the target is gone") elseif now() - (q.heldAt or q.at) > CFG.avadaMost then Hold.stop("long enough")
        elseif size(sub(p, m)) > 50 then Hold.stop("too far away")
        elseif now() >= (q.sightAt or 0) then q.sightAt = now() + 0.25
            local c = { m[1], m[2], m[3] + 0.5 }; if Ray.cast(h, c, { p[1], p[2], p[3] + 0.3 }, 1) == true then q.blind = (q.blind or 0) + 1 else q.blind = 0 end -- walls and ground only: the wand and whatever else hangs on you are objects
            if q.blind >= 3 then Hold.stop("a wall in between") end
        end
    end
    if Hold.press then
        for _, list in ipairs({ Fx, Cars }) do for _, e in pairs(list) do if e.held and Hold.on(e) then Hold.see(e, me, e.ped, e.struck and 0.3 or 0.1); if not Hold.press then break end end end; if not Hold.press then break end end
        if Hold.press and Hold.pend then Hold.see(Hold.pend, me, Hold.pend.car, 0.4) end
    end
    if Hold.press and (Hold.struck or Hold.pend or Hold.fire or next(Fx) or next(Cars)) and call("PED::IS_PED_RAGDOLL", "h->b", me) == true then Hold.stop("you were knocked down") end
    stream(me)
end
end
Hold.finish = function(p) local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true); HIT.avada(p, me0, true); if x and Fly.tell then Fly.tell("avada", "hit", { x, y, z }) end end
local function pos0(h) if not exists(h) then return nil end; local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true); return x and { x, y, z } or nil end
do local ok, m = pcall(require, "wand_harm"); Fly.hurts = ok and m or nil; if ok then m.setup({ call = call, log = log, now = now, joaat = J, nearby = function(p) local o, l = pcall(People.near, p); return o and l or {} end,
    clear = function(p, a, b) return Ray.cast(p, a, b, 1 + 2 + 4 + 8 + 16) == false end }) else log("spells hurt by plain health only, the module is missing: " .. tostring(m)) end end
function Fly.harm(what, a, ...) -- hit(who, points, name, options), later(s, who, points, name), case(name, vehicle); never stops a spell, whatever goes wrong
    if Fly.hurts then
        local ok, e = pcall(function(...) if what == "later" then if exists((...)) then Fly.hurts.later(a, me0, ...) end; return true end; return Fly.hurts[what](me0, a, ...) end, ...)
        if ok and (e ~= false or what ~= "hit") then return elseif not ok then log("harm: switched off, " .. tostring(e)); Fly.hurts = nil end -- not taken, because you are dead: a kill is still finished below
    end
    local _, _, o = ...; if what == "hit" and o and o.kill then call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", a, 0, me0, false, false); if o.done then o.done(true) end end
end
function Fly.nobody(me, p, wide) -- nobody of a mission within so many metres
    local ok, l = pcall(People.near, me); for _, o in ipairs(ok and l or {}) do if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", o) ~= false then local q = pos0(o); if q and size(sub(q, p)) < wide then return false end end end
    return true
end
function Fly.room(p, x, y, z, over) -- how high this one can go before a ceiling
    local top = CFG.lift; buffer.fill(Ray.pos, 0, 0)
    if Ray.cast(p, { x, y, z + 0.2 }, { x, y, z + top + over }, 1 + 16) == true then local free = buffer.readf32(Ray.pos, 8) - z - over; if free < top then log(string.format("a ceiling: %.1f m of room", math.max(free, 0))); top = math.max(0.2, free) end end
    return top
end
function Fly.kick(e, k) -- the speed someone leaves with: swung sideways they keep their way and more, else Levioso drives them down and Accio hurls them where you aim
    local v = speedOf(e.ped); local most = CFG.most or 28; local flat = math.sqrt(v[1] * v[1] + v[2] * v[2]); local out
    if e.throw and flat > 5 and CFG.fling > 1 then out = { v[1] * CFG.fling, v[2] * CFG.fling, v[3] * CFG.fling + 2 }
    elseif e.kind == "levioso" and CFG.slam > 0 then out = { v[1], v[2], -CFG.slam * math.max(k, 0.8) }
    elseif e.kind == "accio" and e.throw and CFG.throw > 0 and Cam.f then out = { Cam.f[1] * CFG.throw * k, Cam.f[2] * CFG.throw * k, Cam.f[3] * CFG.throw * k + 3 } end
    if not out then return nil end
    local l = size(out); if l > most then out = { out[1] * most / l, out[2] * most / l, out[3] * most / l }; l = most end
    log(string.format("%s: %s with %.1f m/s", e.name, out[3] < -math.sqrt(out[1] ^ 2 + out[2] ^ 2) and "driven into the ground" or "thrown", l)); return out
end
do local ok, m = pcall(require, "wand_solid"); Fly.solid = ok and m or nil; Own.solid = Fly.solid
    if ok then m.setup({ call = call, log = log, now = now, joaat = J, ray = Ray, chest = chest, way = Fly.way, half = CAR.half, most = 6000, wand = function() return P.h end, tip = function(p) return Fly.tip(p) or tipPoint(p) end,
        riding = function(h) return call("ENTITY::IS_ENTITY_A_PED", "h->b", h) == true and call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true and call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", h, false) or nil end })
    else log("spells pass through things, the module is missing: " .. tostring(m)) end end
Fly.things = {}
Fly.people, Fly.unfit = function(me) return People.near(me) end, unfit
function Fly.props(h) return h ~= nil and exists(h) and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h) == true end -- a thing that belongs to a mission: no fire on it
function Fly.alight(h) -- an object the flames stay on, or land on
    if CFG.object <= 0 or not Fly.left or not Fly.left.on or #Fly.things >= 4 or not exists(h) or call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", h) ~= true or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h) ~= false or call("VISE::_IS_MISSION_ACTIVE", "->b") ~= false then return end
    for _, t in ipairs(Fly.things) do if t.h == h then return end end; if Fly.solid and Fly.solid.why(h) then return end
    call("FIRE::START_ENTITY_FIRE", "h,f32,i32,i32->", h, 1.0, 0, 0); table.insert(Fly.things, { h = h, at = now() }); Fly.leave("keep", h, 1.5)
end
function Fly.thingTick(all)
    for i = #Fly.things, 1, -1 do local t = Fly.things[i]; local age = now() - t.at
        if not exists(t.h) then table.remove(Fly.things, i)
        elseif all or age > CFG.object then table.remove(Fly.things, i); call("FIRE::STOP_ENTITY_FIRE", "h,b,b->", t.h, true, true)
        elseif age > 0.5 and not t.told then t.told = true; log("Incendio on an object: " .. (call("FIRE::IS_ENTITY_ON_FIRE", "h->b", t.h) == true and "burning" or "the game does not let this one burn")) end
    end
end
do local ok, m = pcall(require, "wand_fire"); if ok then Fly.left = m; m.molotov = CFG.molotov; m.setup({ call = call, log = log, now = now, nearby = function(p) local o, l = pcall(People.near, p); return o and l or {} end }) else log("no fire is left behind, the module is missing: " .. tostring(m)) end end
function Fly.leave(what, ...) -- fire that Incendio leaves behind; never stops a spell, whatever goes wrong
    if not Fly.left then return end
    local ok, e = pcall(Fly.left[what], ...); if not ok then log("fire left behind: switched off, " .. tostring(e)); pcall(Fly.left.clear); Fly.left = nil end
end
function CAR.blame(v, name) -- whoever drives learns that it was you: one point of health, as for people on foot. Fleeing, fighting or calling the police is up to GTA
    local p = call("VEHICLE::GET_DRIVER_OF_VEHICLE", "h->h", v); if not p or not exists(p) or p == me0 or call("ENTITY::IS_ENTITY_DEAD", "h->b", me0) == true then return end
    if call("PED::IS_PED_A_PLAYER", "h->b", p) ~= false or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", p) ~= false or call("ENTITY::IS_ENTITY_DEAD", "h->b", p) == true or (healthOf(p) or 0) <= 100 + CFG.hurt * 3 then return end
    Fly.harm("hit", p, CFG.hurt, name)
end
function Fly.landed(from, to, me) -- the point where the ray last met something solid, a little off the surface
    local p = { buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) }; local d = unit(sub(to, from)); if not d then return nil end
    return { p[1] - d[1] * 0.08, p[2] - d[2] * 0.08, p[3] - d[3] * 0.08 }
end
function Fly.leaveTick(me)
    if not Fly.left then return end; Fly.left.most = Fly.G and Fly.G.level > 1 and 4 or 8 -- fewer where GTA's fire proved too heavy
    Fly.leave("tick", me, function(to)
        local m, tip = pos0(me), tipPoint(me); if not m then return nil end
        local a = { m[1], m[2], tip and tip[3] or m[3] + 0.5 }; local d = unit(sub(to, a)); if not d then return nil end -- from inside you: the tip may be through a wall
        local far = SPELLS[3].range + 0.5; local b = { a[1] + d[1] * far, a[2] + d[2] * far, a[3] + d[3] * far }
        local yes, h = Ray.cast(me, a, b, 1 + 16); if yes and Fly.props(h) then return nil end; if yes and h then Fly.alight(h) end; return yes == true and Fly.landed(a, b) or nil
    end, call("ENTITY::IS_ENTITY_DEAD", "h->b", me) == true)
end
do local ok, m = pcall(require, "wand_panic"); Fly.panic = ok and CFG.panic and m or nil; if not ok then log("nobody takes fright, the module is missing: " .. tostring(m)) end
    if Fly.panic then
        Fly.panic.setup({ call = call, log = log, now = now, nearby = function(p) local ok, r = pcall(People.near, p); return ok and r or {} end, ours = function(p) return Fx[p] ~= nil end })
    end
end
function Fly.tell(id, what, at) -- never stops a spell, whatever goes wrong
    if not Fly.panic then return end; Fly.toldAt = now()
    local ok, e = pcall(Fly.panic.tell, id, what, me0, at); if not ok then log("people: switched off, " .. tostring(e)); pcall(Fly.panic.stop); Fly.panic = nil end
end
local function panicTick(me)
    if not Fly.panic then return end
    if Hold.fire and Hold.fire.dir and now() - Hold.fire.at > 0.5 then local f = Hold.fire; Fly.tell("incendio", "hold", { f.tip[1] + f.dir[1] * f.len * 0.7, f.tip[2] + f.dir[2] * f.len * 0.7, f.tip[3] + f.dir[3] * f.len * 0.7 })
    elseif Hold.pend then local p = pos0(Hold.pend.car); if p then Fly.tell("avada", "hold", p) end
    else for _, list in ipairs({ Fx, Cars }) do for _, e in pairs(list) do if e.held then local p = pos0(e.ped); if p then Fly.tell(e.kind, "hold", p) end; break end end end end
    local ok, e = pcall(Fly.panic.tick, me, D ~= nil or now() - (Fly.toldAt or -99) < 60); if not ok then log("people: switched off, " .. tostring(e)); pcall(Fly.panic.stop); Fly.panic = nil end
end
local function effectTick(me)
    me0 = me; panicTick(me)
    if now() >= (Fly.sceneAt or 0) then Fly.sceneAt = now() + 0.2; if (next(Fx) or next(Cars) or next(Burn)) and call("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then log("a cutscene starts: every spell lets go"); for _, e in pairs(table.clone(Fx)) do release(e, "cutscene") end; for _, e in pairs(table.clone(Cars)) do CAR.release(e, "cutscene") end; burnTick(true); CAR.clear(); Hold.clear() end end
    if not Safe.run("what follows a spell", afterTick, me) then After = {}; Fly.kicks = {} end
    if not Safe.run("the held spell", Hold.tick, me) then Safe.run("letting go", Hold.stop, "a fault") end
    if not Safe.run("vehicles", CAR.tick, me) then for _, e in pairs(table.clone(Cars)) do Safe.run("a vehicle's release", CAR.release, e, "a fault") end end
    Safe.run("burning objects", Fly.thingTick, false)
    if Fly.hurts then local ok, e = pcall(Fly.hurts.tick, me); if not ok then log("harm: switched off, " .. tostring(e)); Fly.hurts = nil end end
    if not Safe.run("burning people", burnTick, false) then Safe.run("putting out", burnTick, true) end
    for p, e in pairs(table.clone(Fx)) do if not Safe.run("a spell on a person", Fly.onePerson, me, e) then if not Safe.run("a person's release", release, e, "a fault") then Fx[p] = nil end end end
end
function Fly.onePerson(me, e)
    do
        local age = now() - e.t; measure(e); if (e.kind ~= "avada" or e.struck) and exists(e.ped) then poseStep(e, e.clip or "-") end
        if not exists(e.ped) then release(e, "gone")
        elseif e.kind == "avada" and not e.struck then e.me = me; TICK.avada(e, age)
        elseif call("ENTITY::IS_ENTITY_DEAD", "h->b", e.ped) or call("PED::IS_PED_FATALLY_INJURED", "h->b", e.ped) then release(e, "died")
        elseif now() - e.born > (e.held and CFG.holdMost + 5 or CFG.heldAtMost) then release(e, "held too long")
        elseif call("ENTITY::IS_ENTITY_DEAD", "h->b", me) then release(e, "you died")
        else
            local bad = false; local go = ready(e); if not go then setHeight(e, 0) end; age = now() - e.t
            if go and now() >= e.look then -- is the clip still on the person?
                e.look = now() + 0.5; bad = call("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", e.ped, J(CLIP[e.clip][1]), J(e.clip), 3) ~= true
                if bad and e.once and not e.seen and e.kind ~= "incendio" then local o = e.once; e.once = nil; log(string.format("%s has not started (%s): asked once more", e.clip, why(e))); clipOn(e.ped, e.clip, o[1], o[2], o[3]); e.look = now() + 0.2; e.later = true; bad = false else e.later = nil end
                if not e.seen and not e.later then e.seen = true; log(e.clip .. " on the person: " .. (bad and "NOT started" or "started") .. (e.how == "glide" and ", pushed along" or ", put in place")); if bad and Fly.four and Fly.four.is[e.kind] then Fly.four.unplayed(e); return end; if bad and e.how == "glide" then byPlace(e, "the clip does not play either") end end
            end
            if e.seen and not bad then e.began = true end
            if not go then -- not yet
            elseif bad and e.kind == "incendio" then release(e, "the game's own burning took over")
            elseif Hold.person(e, me, age, age >= CLIP[e.clip][2] - 0.03) then -- done
            else TICK[e.kind](e, age, age >= CLIP[e.clip][2] - 0.03) end
        end
    end
end

-- ---- a cast: swing, line, sound, then the hit ----
local Shots = {} -- on their way: ped, target (none: miss), id, clicked, hitAt, and where the bolt is: from, d, stop
-- something was in the way: whoever or whatever it is gets the spell
function Fly.blocked(s, b, me)
    local h, id = b.h, s.id; local name = SPELLS[Spell.n].name; for _, q in ipairs(SPELLS) do if q.id == id then name = q.name end end
    local car = h and CAR.is(h) and h or h and Fly.riding(h) or nil; if car and not CAR.is(car) then car = nil end
    local person = not car and h and call("ENTITY::IS_ENTITY_A_PED", "h->b", h) == true; local what, why = "the world", nil
    local p = { b.p[1] - b.d[1] * 0.08, b.p[2] - b.d[2] * 0.08, b.p[3] - b.d[3] * 0.08 }; local took, boom = false, false
    if s.fx then s.fx.target = nil end; Hold.now = s.press
    if car then what = "a vehicle"; why = not CFG.cars and "vehicles are off" or CAR.unfit(car, me, id)
        if not why then took = true; if s.fx then s.fx.target = car end; part("spell on a vehicle", CAR[id], car, me, car ~= h and h or nil); Fly.tell(id, "car", p) end
    elseif person then what = "a person"; why = unfit(h, me); if why and Fly.four and Fly.four.lies(h, why, id) then why = nil end; why = why or Fx[h] and Fx[h].kind ~= "glacius" and "still under a spell" or nil
        if not why then took = true; if s.fx then s.fx.target = h end; part("spell", HIT[id], h, me); if Fx[h] or id == "incendio" then Fly.tell(id, "hit", p) end end
    elseif h then what = "a thing"; why = Fly.solid.why(h); local fast = not why and Fly.solid.held(h)
        if Fly.four and Fly.four.is[id] then took = Fly.four.meets(id, me, p, b, h, why, fast)
        elseif not why and id == "incendio" then Fly.alight(h); took = true
        elseif not why and id == "avada" then Fly.solid.crack(me, p, b.d); boom = Fly.booms.at_(me, p, false); if exists(h) and not fast then Fly.solid.shove(h, name, b.d, 17) end; took = true
        elseif not why and not fast then took = CAR.thing(h, me, id, name) end
        why = why or fast
    end
    Hold.now = nil; if s.press == Hold.press and Hold.press and id ~= "incendio" and not took then Hold.stop("it hit something solid") end
    if Fly.four and Fly.four.is[id] then if not car and (not h or person and not took) then Fly.four.meets(id, me, p, b, nil, nil, nil) elseif car and not took then play(id .. "_surface", p) end
    elseif not took and id ~= "avada" then play(id .. "_impact", p) end
    if id == "avada" and not h then if not Fly.booms.at_(me, p, false) then Fly.solid.crack(me, p, b.d) end; if CFG.visuals then Fly.once("dust", p, 0.4) end end
    if id == "incendio" and not car and not person and not Fly.props(h) then Fly.leave("shot", b.p, 0.05) end
    log(string.format("%s ends at %s after %.1f m%s%s", name, what, b.far or 0, s.target and ", in the way of the one meant" or "", why and " (" .. why .. ")" or ""))
end
function Fly.riding(h) return call("ENTITY::IS_ENTITY_A_PED", "h->b", h) == true and call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true and call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", h, false) or nil end
function Fly.spent(s, me) -- arrived with nobody there: what it did so far
    if Fly.four and Fly.four.is[s.id] then Fly.four.spent(s.id, s.to) elseif s.id == "incendio" then Fly.leave("shot", s.to, 0.05) elseif s.id == "avada" and CFG.blast > 0 then table.insert(Fly.booms.soon, { to = s.to, at = now() }) end
end
local function shotTick(me)
    if Fly.solid then Fly.solid.tick() end
    for i = #Shots, 1, -1 do local s = Shots[i]
        local b = Fly.solid and s.ped == me and Fly.solid.fly(s, me)
        if type(b) == "table" then table.remove(Shots, i); Fly.blocked(s, b, me)
        elseif s.miss then if b == "over" or not b and now() >= s.late then table.remove(Shots, i); if s.to then Fly.spent(s, me) end end
        elseif s.ride and (b == "over" or now() >= s.hitAt + 1.5) or not s.ride and now() >= s.hitAt then
            table.remove(Shots, i); Hold.now = nil
            if s.ped == me then local at0 = pos0(s.target); local was = Fx[s.target]; Hold.now = s.press; log(string.format("%s: %.2f s from click to hit, %.1f m", s.id, now() - s.clicked, s.dist)); if s.car and s.rider and (s.id == "levioso" or s.id == "accio") then part("spell on someone in a seat", CAR.seat, s.rider, s.target, s.id, me) elseif s.car then part("spell on a vehicle", CAR[s.id], s.target, me, s.rider) else part("spell", HIT[s.id], s.target, me) end; Hold.now = nil; if at0 and (s.car or Fx[s.target] ~= was) then Fly.tell(s.id, s.car and "car" or "hit", at0) end end
        end
    end
end
local function missPoint(ped, aim, range) -- nobody there: the spell still flies to what is behind the crosshair
    local tip = tipPoint(ped); if not tip then return nil end
    local f, o = Cam.f, Cam.p
    if not aim or not f then local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0; f = { -math.sin(h), math.cos(h), 0 }; o = tip end
    if Own.ride.on and o ~= tip then local a = math.max(0, dot(sub(tip, o), f)); o = { o[1] + f[1] * a, o[2] + f[2] * a, o[3] + f[3] * a } end -- level with him, not at the camera behind him
    local far = range + math.max(0, dot(sub(tip, o), f)); local to = { o[1] + f[1] * far, o[2] + f[2] * far, o[3] + f[3] * far }
    buffer.fill(Ray.pos, 0, 0)
    if Ray.cast(ped, o, to, Ray.ALL) == true then local p = { buffer.readf32(Ray.pos, 0), buffer.readf32(Ray.pos, 4), buffer.readf32(Ray.pos, 8) }; if dot(sub(p, o), f) > 0.3 then return p end end
    return to
end
local function castNow(ped, aim) -- returns the seconds until the next cast may start
    local s = SPELLS[Spell.n]
    local swing = s.swing or Fly.four and Fly.four.swing(s.id); if not swing then Spell.swing = Spell.swing % 3 + 1; swing = "cast_" .. Spell.swing end
    local quick = Fly.four and Fly.four.fire(s.id); local fire = quick or SWING[swing]; Hold.start(s.id, fire)
    part("sound", function()
        if Spell.sex ~= ped then Spell.sex = ped; Spell.voice = call("PED::IS_PED_MALE", "h,i32->b", ped, 0) == false and "female" or "male"; log("spoken lines: " .. Spell.voice) end
        table.insert(Snd.queue, { at = now(), ped = ped, file = s.id .. "_voice_" .. (Spell.voice or "male"), voice = true })
        table.insert(Snd.queue, { at = now() + fire, ped = ped, file = s.id .. "_cast" }); if Fly.four then Fly.four.sounds(Snd.queue, s.id, ped, fire) end
    end)
    Arm.at = nil
    part("arm swing", function()
        if not CFG.clips or Load.state ~= "ready" or Move.off then
            local why = Move.off and "the arm was let go earlier; put the wand away and out again" or "the arm poses are off (" .. tostring(Load.state) .. ")"
            log("no swing: " .. why)
        else arm(ped, swing, quick and 0.12 or 0.2, false, true, quick) end
    end)
    local p, dist, no = part("search for a target", findTarget, ped, aim, s); Fly.aimed = p ~= nil
    local thing = not p and Own.obj or nil; local to = p and chest(p) or thing and thing.ring > 1 and thing.p or missPoint(ped, aim, s.range); local q
    if p then
        local r = CAR.rider[p]; q = { press = Hold.press, car = CAR.is(p), rider = r and now() - r[2] < 0.05 and r[1] or nil, ped = ped, target = p, id = s.id, dist = dist, clicked = now(), hitAt = now() + fire + Fly.time(s.id, dist) }
        local c = chest(p); if c then Arm.at, Arm.atUntil = c, now() + fire + 0.4 end
    else q = { miss = true, press = Hold.press, ped = ped, id = s.id, dist = 0, clicked = now(), hitAt = math.huge }; log(s.name .. ": " .. (no or thing and "a thing under the crosshair" or "nobody there")) end
    q.ride = Own.ride.on or nil; q.wind = quick; q.to, q.at = to, now() + fire; local m = pos0(ped); q.late = q.at + (to and m and Fly.time(s.id, size(sub(to, m))) or 0) + (Fly.solid and 0.5 or 0); table.insert(Shots, q)
    part("visuals", function() if to then Fly.cast(ped, s.id, p, to, now() + fire, q) end end)
    return fire + (Fly.four and Fly.four.rest(s.id) or 0.33) -- Hogwarts allows the next heavy cast 10 frames after the spell left
end
local function castOff(why, gently) -- wand gone: nothing more is said, fired or held up
    Snd.queue = {}; Shots = {}; Fly.clear(); Hold.clear()
    if not gently then Fly.letGo(true) end
    for _, s in ipairs(Snd.live) do stopSound(s.id) end; Snd.live = {}
    for _, e in pairs(table.clone(Fx)) do
        if not gently then release(e, why) elseif e.kind == "levioso" and not e.held then drop(e) end -- the others are over by themselves within seconds
    end
    if Fly.four then Fly.four.clear() end; if not gently then burnTick(true); Fly.thingTick(true); Fly.kicks = {}; table.clear(Fly.down.list); table.clear(Fly.booms.soon); if Fly.solid then table.clear(Fly.solid.kicks) end; if Fly.hurts then pcall(Fly.hurts.stop) end; for _, e in pairs(table.clone(Cars)) do CAR.release(e, why) end; After = {}; CAR.clear() else for _, e in pairs(Cars) do if e.kind == "levioso" and e.stage ~= "drop" and not e.held then e.stage, e.t = "drop", now() end end end
end

-- ---- one-time check: did the sleeve bones really move with the arm? ----
local Check = {}
local function checkTick(ped)
    if Check.done or Arm.clip ~= "wand_point" or now() - Arm.t < 1 or not Arm.now or Arm.w < 1 then return end
    Check.done = true
    local s, e, h, t = bonePoint(ped, "SKEL_R_UpperArm"), bonePoint(ped, "SKEL_R_Forearm"), bonePoint(ped, "SKEL_R_Hand"), tipPoint(ped)
    if not s or not e or not h or not t then return end
    local a, b = unit(sub(e, s)), unit(sub(h, e)); local w, d = unit(sub(t, s)), aimLine(ped)
    if a and b and w and d then log(string.format("point: elbow %.0f degrees, hand %.2f m from the shoulder, wand %.0f degrees off the aim", 180 - math.deg(math.acos(math.clamp(dot(a, b), -1, 1))), size(sub(h, s)), math.deg(math.acos(math.clamp(dot(w, d), -1, 1))))) end
    local c = boneAxes(ped, "SKEL_R_Clavicle"); if not c or not Arm.have or Arm.noHelp then return end
    local rows = {}; helperRows(ped, Arm.now, rows)
    for i = 1, 3 do
        local r = rows[HELPERS[i][1]]; local p = r and bonePoint(ped, HELPERS[i][1])
        if p then local v = sub(p, c[1]); local g = { dot(v, c[2]), dot(v, c[3]), dot(v, c[4]) }
            log(string.format("sleeve bone %s is %.1f cm from where the script put it", HELPERS[i][1], size(sub(g, { r.pos.x, r.pos.y, r.pos.z })) * 100)) end
    end
end

-- ---- while the flashlight is out ----
-- Only the attack buttons are switched off, not aiming. VISE reads the mouse and pad itself, so the button still casts.
local ATTACK = { J("INPUT_ATTACK"), J("INPUT_ATTACK2"), J("INPUT_MELEE_ATTACK_LIGHT"), J("INPUT_MELEE_ATTACK_HEAVY"),
    J("INPUT_MELEE_ATTACK_ALTERNATE"), J("INPUT_MELEE_ATTACK1"), J("INPUT_MELEE_ATTACK2") }
local function hide(on) call("WEAPON::SET_PED_CURRENT_WEAPON_VISIBLE", "h,b,b,b->", D.ped, not on, false, false); D.hidden = on end
local Beam = { at = 0, n = 0 }
function Beam.set(torch, on) call("WEAPON::_SET_FLASHLIGHT_ON_WEAPON_OBJECT", "h,b->", torch, on); Beam.torch = not on and torch or nil end
function Beam.tick(torch, light) -- off again whenever the game lights it: drawing, aiming and reloading may
    if CFG.lumos then if Beam.torch and not light then Beam.set(torch, true) end; Beam.torch = nil; return end
    if Beam.looked and now() >= Beam.looked then Beam.looked = nil; log(string.format("the flashlight's beam %s (the flashlight itself says %s)", light and "is still ON after switching it off" or "is off", tostring(call("WEAPON::_IS_FLASHLIGHT_ON_WEAPON_OBJECT", "h->b", torch)))) end
    if light then if Beam.n == 0 then Beam.looked = now() + 0.3 end; Beam.n += 1; Beam.set(torch, false) end
end
function Beam.back() -- as it was, for the game's own flashlight
    if Beam.torch and exists(Beam.torch) then Beam.set(Beam.torch, true) end
    Beam.torch, Beam.n, Beam.looked = nil, 0, nil
end
local E = nil -- the put-away clip after D has ended: ped, goneAt, stopAt
local function endNow() if E then E = nil; deleteProp(); armStop() end end
local function endTick(ped) -- Hogwarts hides the wand 0.265 s into its 1 s clip and fades the arm out over the last 0.3 s
    if not E then return end
    if E.ped ~= ped or not E.ride and (whyNot(ped) or selected(ped) ~= 0) then endNow(); return end
    if E.goneAt and now() >= E.goneAt then E.goneAt = nil; deleteProp() end
    if now() >= E.stopAt then E = nil; deleteProp(); armStop() end
end
local function putAway(why, clip)
    if not D then endNow(); return end
    Menu.out(false)
    Beam.back(); if D.hidden and exists(D.ped) then hide(false) end
    castOff(why, why == "another item")
    if clip and Load.state == "ready" and not Move.off and P.on == D.ped then
        arm(D.ped, "wand_put", 0.15, false); P.proofAt = nil
        E = { ped = D.ped, goneAt = now() + 0.265, stopAt = now() + 0.7 }
    elseif Own.away and P.h then E = { ped = D.ped, ride = true, goneAt = now() + 0.18, stopAt = now() + 0.2 }; armStop()
    else deleteProp(); armStop() end
    Move.off = nil
    log(string.format("put away (%s): wand removed, flashlight visible, attack buttons back; %d cast(s)", why, D.casts))
    D = nil
end
local function lineUp(torch) -- once: numbers for setting offset and turn
    local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", torch)
    local a, b = buffer.create(16), buffer.create(16)
    if model then
        call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, a, b)
        local f = buffer.readf32
        log(string.format("flashlight model %s, box x %.3f..%.3f y %.3f..%.3f z %.3f..%.3f", tostring(model),
            f(a, 0), f(b, 0), f(a, 4), f(b, 4), f(a, 8), f(b, 8)))
    end
end
-- ---- the cast button ----
local function pressed() return Menu.down("cast") and "button" or nil end
Hold.down = pressed
local function wheel() return not Own.ride.on and (vise.input.is_down("TAB") or vise.input.pad_is_down("LB")) end -- the weapon wheel's own buttons; no game state for it is known
local function castGo(ped, how, light)
    D.casts += 1
    local aim = Own.aiming()
    log(string.format("cast %d (%s): %s (%s, light %s)", D.casts, how, SPELLS[Spell.n].name, aim and "aiming" or "not aiming", light and "on" or "off"))
    D.castAt = now() + castNow(ped, aim); if Spell.n <= 2 or SPELLS[Spell.n].mild or not Fly.aimed then Fly.tell(SPELLS[Spell.n].id, "cast") end -- the two that kill: with somebody in front the crime itself comes first, so nobody has run off before they see it
end
local function clickTick(ped, light)
    local down = pressed()
    if down and not D.down then
        local why
        if wheel() then why = "the weapon wheel is open"
        elseif not P.on then why = P.phase == "failed" and "the wand did not load" or "the wand is not in your hand yet"
        elseif now() < D.castAt then why = "still casting" end
        if why == "still casting" and D.castAt - now() <= 0.45 then D.next = down -- late in the cast: goes off as soon as it may
        elseif why and Own.ride.on and not P.on and P.phase ~= "failed" then D.next = down -- aimed and cast at once: goes off as soon as the wand is there
        elseif why then log("click " .. (D.clicks or 0) + 1 .. " (" .. down .. "): no cast, " .. why);
        else
            castGo(ped, down, light)
        end
        D.clicks = (D.clicks or 0) + 1
    end
    if D.next and now() >= D.castAt and (P.on or not Own.ride.on) then local how = D.next; D.next = nil; if P.on and not wheel() then castGo(ped, how .. ", kept", light) end end
    D.down = down ~= nil
end

local function outTick(ped)
    if D and D.ped ~= ped then putAway("character changed") end
    local why = whyNot(ped) or (selected(ped) ~= ITEM and not Own.ride.on and "another item" or nil)
    if why == "another item" and D and Hold.wheelAt and now() - Hold.wheelAt < 1.5 and selected(ped) ~= 0 then Hold.wheelAt = nil; Hold.stop("the wheel changed the weapon"); log("the wheel was still turning from the distance: wand taken out again"); call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", ped, ITEM, true, 0, false, false, 0); D.keep = now() + 0.6 end
    if why == "another item" and D and D.keep and now() < D.keep then return end
    if not why and not Own.ride.on and Fly.four and Fly.four.down(ped) then why = "you are not on your feet" end
    if why then if D then putAway(why, why == "another item" and selected(ped) == 0) end; if Fly.four then Fly.four.bare(ped, why == "you are not on your feet" or why == "you are on the broom" and selected(ped) == ITEM) end; return end
    if Fly.four then Fly.four.bare(ped, false) end; endNow()
    if not D then
        D = { ped = ped, hideAt = 0, casts = 0, castAt = 0, down = true } -- down: a button already held does not cast
        log("flashlight out: showing the wand"); Menu.out(true)
    end
    for _, h in ipairs(ATTACK) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end

    local torch = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", ped, 0)
    if exists(torch) or Own.ride.on then
        if not D.lined and exists(torch) then D.lined = true; lineUp(torch) end
        D.noTorchAt = nil
        armWant(ped)
        if propTick(ped, torch) then
            if now() >= D.hideAt then -- repeated: drawing or aiming may show the flashlight again
                D.hideAt = now() + 0.25; hide(true)
                if call("ENTITY::IS_ENTITY_VISIBLE", "h->b", P.h) == false then
                    if not D.reshown then D.reshown = true; log("the wand was hidden with the flashlight: showing it again") end
                    show()
                end
            end
            if P.proofAt and now() >= P.proofAt then P.proofAt = nil; proof(ped, torch, "after 1 s") end
            local aim = Own.aiming()
            if aim and not D.aimed then D.aimAt = D.aimAt or now(); if now() - D.aimAt > 0.6 then D.aimed = true; proof(ped, torch, "while aiming") end
            elseif not aim then D.aimAt = nil end
        elseif D.hidden then hide(false) end
    else -- being drawn or put away: no flashlight in the hand yet
        if P.h then deleteProp() end
        D.noTorchAt = D.noTorchAt or now()
        if now() - D.noTorchAt > 4 and not D.told then D.told = true; log("the flashlight is picked but not in your hand") end
    end

    local light = call("WEAPON::IS_FLASH_LIGHT_ON", "h->b", ped) == true
    if light ~= D.light then D.light = light; log("the game says the light is " .. (light and "ON" or "off")) end
    if exists(torch) then Beam.tick(torch, light) end
    if light and CFG.lumos and P.on then
        local x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", P.h, CFG.tip + 0.02, 0, 0)
        local g = CFG.glow
        if x then call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, z, g.r, g.g, g.b, g.range, g.power) end
    end
    if not D.melee and call("PED::IS_PED_IN_MELEE_COMBAT", "h->b", ped) then D.melee = true; log("WARNING: the game says you are in a fist fight with the wand out") end

    clickTick(ped, light)
    if Menu.hit("feel") then Menu.step("quick") end
    if CFG.visuals and Menu.hit("bright") then Menu.step("bright") end
    local by = Menu.hit("next") and 1 or Fly.four and Fly.four.turned(Own.aiming() or vise.input.is_down("RMB") or vise.input.pad_is_down("LT"), Menu.isOpen() or wheel(), Hold.fire ~= nil or Hold.struck ~= nil or Hold.pend ~= nil or pressed() ~= nil or Hold.press ~= nil and Hold.long(), Menu) or 0
    if by ~= 0 then local n = Menu.cycle(Spell.n, by); D.next = nil; Hold.stop("another spell"); setSpell(n); Menu.picked(n); if not CFG.spell then Menu.show(SPELLS[n].name) end end
end

local broken, lastPick = false, nil
;(function() -- the four spells of v0.22: everything about them is in lib/wand_four.luau
    local ok, m = pcall(require, "wand_four"); if not ok then log("only the first four spells, the module is missing: " .. tostring(m)); return end
    local fine, e = pcall(m.setup, { fly = Fly, call = call, log = log, now = now, cfg = CFG, hit = HIT, tick = TICK, car = CAR, clip = CLIP, dict = Dict, spells = SPELLS, fx = Fx, cars = Cars, play = play, near = People.near, unfit = unfit, unfitCar = CAR.unfit,
        begin = begin, stage = stage, release = release, place = place, turn = turn, along = along, pathFor = pathFor, ground = ground, heightOf = heightOf, limp = limp, speedOf = speedOf, massOf = CAR.mass, half = CAR.half, boom = Boom,
        ray = function(...) return Ray.cast(...) end, crack = function(...) if Fly.solid then Fly.solid.crack(...) end end, shove = function(...) if Fly.solid then Fly.solid.shove(...) end end,
        show = function(...) Menu.combo(...) end, menu = Menu, chest = chest, cam = function() return Cam end, selected = function() return SPELLS[Spell.n].id end, find = function(me) return (findTarget(me, true, SPELLS[Spell.n], true)) end, clips = CLIPS, swings = SWING, burn = function(p, after, at, name) local b = Burn[p]; if b then stopSound(b.sound) end; Burn[p] = { at = now() + after, unlit = true, till = now() + after + CFG.burnFor, sound = play("incendio_fire", at), name = name } end })
    if fine then Fly.four = m; Own.lock = Fly.lock; Snd.loud = m.loud else log("only the first four spells: " .. tostring(e)); for i = #SPELLS, 5, -1 do SPELLS[i] = nil end end
end)()
do
    local GET = { lock = function() return Fly.lock ~= nil and Fly.lock.on end, combos = function() return Fly.four ~= nil and Fly.four.combo ~= nil and Fly.four.combo.on end, spell = function() return CFG.spell end, spellAt = function() return CFG.spellAt end, sounds = function() return CFG.sounds end, crosshair = function() return CFG.crosshair end, knock = function() return Fly.four ~= nil and Fly.four.knock end, quick = function() return Fly.four ~= nil and Fly.four.quick end, carfx = function() return Fly.four ~= nil and Fly.four.cars ~= nil and Fly.four.cars.on end, effects = function() return CFG.visuals end, bright = function() return Fly.bright end,
        ride = function() return Own.ride.allow == true end, ridefire = function() return Own.ride.fire == true end, ridetow = function() return Own.ride.tow == true end, lumos = function() return CFG.lumos end, shake = function() return CFG.shake end, panic = function() return Fly.panic ~= nil and Fly.panic.on end, leave = function() return Fly.left == nil or Fly.left.on end }
    local SET = {
        sounds = function(v) CFG.sounds = v; if not v then Snd.queue = {}; for _, s in ipairs(Snd.live) do stopSound(s.id) end; Snd.live = {} end end,
        lock = function(v) if Fly.lock then Fly.lock.on = v end end, combos = function(v) if Fly.four and Fly.four.combo then Fly.four.combo.on = v end end, spell = function(v) CFG.spell = v end, knock = function(v) if Fly.four then Fly.four.knock = v end end, quick = function(v) if Fly.four then Fly.four.quick = v end end, carfx = function(v) if Fly.four and Fly.four.cars then Fly.four.cars.on = v end end, spellAt = function(v) CFG.spellAt = v end, crosshair = function(v) CFG.crosshair = v end, effects = function(v) CFG.visuals = v; CFG.gtaFire = v; if not v then Fly.clear() end end, bright = function(v) Fly.bright = math.max(v, 0.5) end,
        lumos = function(v) CFG.lumos = v end, leave = function(v) if Fly.left then Fly.left.on = v end end, shake = function(v) CFG.shake = v end,
        panic = function(v) if Fly.panic then Fly.panic.on = v end end,
        ride = function(v) Own.ride.allow = v end, ridefire = function(v) Own.ride.fire = v end, ridetow = function(v) Own.ride.tow = v end,
    }
    local names = {}; Own.icons = {}; for i, s in ipairs(SPELLS) do names[i] = s.name; Own.icons[i] = string.sub(s.id, 1, 5) end
    Menu.setup({ gold = function() local c, l = Fly.four and Fly.four.combo, Fly.lock; return c and c.on and l and l.p and c.slots(l.p) or "" end, icon = function(...) return Fly.sheets ~= nil and Fly.sheets.draw(...) end, spells = names, icons = Own.icons, log = log, selected = function() return Spell.n end, wheel = wheel, rest = function() return D and P.on and D.castAt - now() or 9 end,
        pick = function(n) if n ~= Spell.n then if D then D.next = nil end; Hold.stop("another spell"); setSpell(n) end end,
        get = function(id) return GET[id]() end, set = function(id, v) SET[id](v) end,
        blocked = function() if broken then return "switched off" end; local ped = vise.native.available() and call("PLAYER::PLAYER_PED_ID", "->h"); if not exists(ped) then return "no player" end; return whyNot(ped) end })
end
Own.ride.setup({ cfg = CFG, spells = SPELLS, log = log, busy = function() return Hold.press ~= nil or #Shots > 0 or D ~= nil and D.next ~= nil end, held = function() return Hold.press ~= nil end,
    ready = function() if broken then return "switched off" elseif Load.state ~= "ready" then return "the arm poses are off" elseif P.phase == "failed" then return "the wand did not load" elseif Fly.solid == nil then return "a part is missing" end; local ped = call("PLAYER::PLAYER_PED_ID", "->h"); return exists(ped) and hero(ped) and "another mod's flight powers are on" or nil end,
    away = function(why) Own.away = true; pcall(putAway, why); Own.away = nil end }); if Own.ride.missing then log("no wand on the broom, the module is missing: " .. Own.ride.missing) end
local Early = { at = 0, n = 0 } -- made ready while no wand is out
function Early.tick(ped)
    if D or Arm.ped then Load.warm = nil; return end
    if Load.warm then Load.warm = nil -- the first pose of all makes VISE put its hook into the game: 97 ms, in v0.13 just as the wand came out. A turn of nothing on the right hand does the same now
        local t = now(); local ok, yes, why = pcall(Pose.set_many, ped, { skel_r_hand = { rot = { x = 0, y = 0, z = 0, w = 1 } } }, { weight = 0.001, additive = true, ttl = 50 }); pcall(Pose.clear_all)
        log(string.format("arm poses prepared before the wand is out: %s, %.0f ms", ok and yes == true and "yes" or tostring(ok and why or yes), (now() - t) * 1000)); return
    end
    if not Early.model and Early.n < 10 and now() >= Early.at then Early.at = now() + 1; Early.n += 1
        if call("STREAMING::HAS_MODEL_LOADED", "u64->b", MODEL) then Early.model = true; log("wand model loaded before the wand is out") else call("STREAMING::REQUEST_MODEL", "u64,i32->", MODEL, 0) end end
end
local function tick()
    Menu.tick(call, Hold.press ~= nil or #Fly.live > 0, Hold.press ~= nil); if D then Menu.spell(string.sub(SPELLS[Spell.n].id, 1, 5), SPELLS[Spell.n].name) end
    local key = false
    if Menu.hit("draw") then Menu.wait = now() end -- with LB held the weapon wheel is open: take the wand out when it has closed
    if Menu.wait then if vise.input.pad_is_down("LB") then Menu.late = now() + 0.25 elseif now() >= (Menu.late or 0) then key = true; Menu.wait, Menu.late = nil, nil end end
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not exists(ped) then
        Fly.leave("clear", "no player"); putAway("no player"); castOff("no player"); K = nil; armGone()
        if key then log("key seen, but there is no player yet") end
        return
    end
    local pick = selected(ped)
    if pick ~= lastPick then lastPick = pick; log(string.format("item in hand is now 0x%08X%s", pick or 0, pick == ITEM and " (flashlight)" or "")) end
    if key then log("key seen"); press(ped) end
    loadTick(); clipTick(); if not Safe.run("the wand on the broom", Own.ride.tick, Menu.riding()) then Safe.run("the wand on the broom", Own.ride.stop, "a fault") end; Menu.free = Own.ride.on; camTick(); Early.tick(ped)
    keyTick(ped)
    endTick(ped); moveTick(ped)
    outTick(ped)
    armTick(ped)
    Safe.run("the bone check", checkTick, ped); Safe.run("sounds", soundTick); if not Safe.run("a spell on its way", shotTick, ped) then Shots = {} end
    effectTick(ped); Fly.tick(ped); Safe.run("fire left behind", Fly.leaveTick, ped)
end
vise.on_tick(function()
    keepLog(false); if Load.next then Load.next() else Fly.sheetTick() end
    if Fly.water then local k = Fly.sheets.state; local ok, e = pcall(Fly.water.load, log, k == "ready" or k == "part" or k == "off"); if not ok then log("water: switched off, " .. tostring(e)); Fly.water = nil end
        if Fly.water and Fly.water.hudBad and not Fly.water.told then Fly.water.told = true; log("water: cannot be drawn: " .. Fly.water.hudBad) end end
    if Fly.bad then log("visuals switched off, the spells go on: " .. Fly.bad); Fly.bad = nil end
    if Menu.bad and Menu.bad ~= Menu.told then Menu.told = Menu.bad; log("the menu cannot be drawn: " .. Menu.bad) end
    if type(Fly.nopic) == "string" then log("picture not drawn: wand_fx/" .. Fly.nopic .. ".png"); Fly.nopic = true end
    if broken or not vise.native.available() then return end
    Own.slow.tick(call); Fly.Cost.frame(); local c0 = Fly.Cost.on and Fly.Cost.clock(); local ok, err = pcall(tick); Fly.Cost.add("tick", c0)
    if ok then Safe.row = 0 end
    if not ok and (Safe.row or 0) < 90 then -- a fault outside the guarded parts: every spell lets go, the wand stays. Only when it goes on for about two seconds is it switched off
        Safe.row = (Safe.row or 0) + 1; if Safe.row == 1 then log("FAULT: " .. tostring(err) .. "; every spell lets go, the wand goes on"); pcall(castOff, "a fault") end
    elseif not ok then
        broken = true; Own.slow.stop(call); Fly.leave("clear", "script error"); if Fly.panic then pcall(Fly.panic.stop) end; pcall(putAway, "script error"); pcall(Menu.close); pcall(castOff, "script error"); armGone()
        tell("the wand switched itself off, see vise.log"); log("error: " .. tostring(err))
    end
end)
if vise.exports and vise.exports.provide then vise.exports.provide("wand.water", function(...) return not broken and not Fly.off and CFG.visuals and Fly.water ~= nil and Fly.water.add(...) == true end) end
vise.on_unload(function(reason)
    pcall(Menu.stop); keepLog(true); pcall(Fly.sheets.stop, "script stopped"); if Fly.water then pcall(Fly.water.stop) end
    if reason == "shutdown" then return end -- the game is closing: natives are gone
    Own.slow.stop(call); Fly.leave("clear", "script stopped")
    if Fly.panic then pcall(Fly.panic.stop) end
    pcall(putAway, "script stopped"); pcall(castOff, "script stopped"); armGone()
end)
log("v0.31.1 (Elder Wand, " .. #SPELLS .. " spells) loaded: pick the flashlight in the weapon wheel, or press " .. Menu.name("draw") .. "; " .. Menu.name("next") .. " changes the spell, " .. Menu.name("menu") .. " opens the menu")
