--!strict
-- The wand on the broom: when it is out, what is different while it is, and what it asks of the broom script. The spells themselves stay in wand_flashlight.luau.
-- The broom keeps its heading, speed and grip as long as broom.aim(true) is asked; it says no while he rolls, gets on or off, adjusts his grip, was thrown about, or flies in another script's pose.
-- Licence: GPL-3.0, see LICENSE in the repository.
local Ride: any = { on = false, allow = true, fire = true, tow = true, v = { 0, 0, 0 }, speed = 0, n = 0 }
local H: any = nil
local WAIT = 0.25 -- s that LB must be held alone before it aims: a shorter press belongs to the broom's own LB shortcuts
local OTHERS = { "A", "B", "X", "Y", "RB", "LS", "RS", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" }
-- what counts differently up there; put back when the wand goes away
local NEW: { [string]: any } = { miss = 1.8, wide = 2.5, body = 0, holdNear = 4, holdFar = 24, holdCar = 30, clear = 5, holdHigh = 14, fling = 1.1, quick = 70, touch = 1, most = 60, holdStep = 140, rideSpeed = 36 }
local old: any = nil; local ranges: any = nil
local lbAt: number? = nil; local lbUsed, asking, busyAt, toldNo = false, false, 0, false

local function now(): number return vise.time.clock() end
local function ask(name: string, ...): any -- the broom script's answer; nil without it
    if not (vise.exports and vise.exports.has and vise.exports.has(name)) then return nil end
    local ok, r = pcall(vise.exports.call, name, ...); return ok and r or nil
end
function Ride.setup(h: any) -- cfg, spells, ready() (nil or why not), busy(), away(why), log
    H = h
    if vise.exports and vise.exports.provide then vise.exports.provide("wand.riding", function() return Ride.on == true end) end
end
local function pad(): boolean
    local kind = vise.input.pad_connected() and vise.input.pad_type() or "none"; return kind ~= "none" and kind ~= "generic"
end
local function wants(): (boolean, string)
    if vise.input.is_down("RMB") then return true, "right mouse button" end
    if not pad() or not vise.input.pad_is_down("LB") then lbAt = nil; lbUsed = false; return false, "" end
    if not lbAt then lbAt = now(); Ride.stick = math.abs(vise.input.pad_axis("LX")) end
    if not lbUsed and not Ride.on then
        for _, b in ipairs(OTHERS) do if vise.input.pad_is_down(b) and not (b == "A" and Ride.boosts) then lbUsed = true end end -- A held from before: he is boosting
        if Ride.stick < 0.5 and math.abs(vise.input.pad_axis("LX")) > 0.6 then lbUsed = true end -- a flick after LB: a barrel roll
    end
    return not lbUsed and now() - (lbAt :: number) >= WAIT, "LB"
end
local function change() -- the numbers of the ground go into a drawer
    if old then return end
    old = {}; for k, v in pairs(NEW) do old[k] = H.cfg[k] == nil and "none" or H.cfg[k]; H.cfg[k] = v end
    old.blastNear = H.cfg.blastNear; ranges = {}; for i, s in ipairs(H.spells) do ranges[i] = s.range end
end
local function back()
    if not old then return end
    for k, v in pairs(old) do H.cfg[k] = v ~= "none" and v or nil end; old = nil
    for i, r in ipairs(ranges) do if H.spells[i] then H.spells[i].range = r end end
end
function Ride.stop(why: string)
    if asking then asking = false; ask("broom.aim", false) end
    if not Ride.on then return end
    Ride.on = false; H.away(why); back() -- what is held is let go with the numbers of the air
    H.log(string.format("wand away on the broom after %.1f s (%s)", now() - Ride.at, why))
end
function Ride.tick(riding: boolean) -- once a frame, before anything asks Ride.on
    if not riding then if Ride.on or asking then Ride.stop("off the broom") end; Ride.boosts = false; Ride.v = { 0, 0, 0 }; Ride.speed = 0; return end
    local st = ask("broom.state")
    if type(st) == "table" and type(st.vx) == "number" and type(st.vy) == "number" and type(st.vz) == "number" then
        Ride.v = { st.vx, st.vy, st.vz }; Ride.speed = math.sqrt(st.vx * st.vx + st.vy * st.vy + st.vz * st.vz); Ride.boosts = st.boost == true or Ride.boosts and vise.input.pad_is_down("A") end
    local want, how = false, ""; if Ride.allow then want, how = wants() end
    if Ride.on and not want then -- a spell that has begun is finished first; what is held stays as long as its button is down
        if H.busy() then if busyAt == 0 then busyAt = now() end; want = H.held() or now() - busyAt < 1.5 end
    else busyAt = 0 end
    if not want then if Ride.on or asking then Ride.stop("no longer aiming") end; return end
    local no = H.ready(); if no then if not toldNo then toldNo = true; H.log("no wand on the broom: " .. no) end; if Ride.on or asking then Ride.stop(no) end; return end
    asking = true
    if ask("broom.aim", true) ~= true then
        if Ride.on then Ride.stop("the broom needs both hands"); asking = true end -- asks on: as soon as the roll is over it comes out
        return
    end
    if not Ride.on then
        Ride.on = true; Ride.at = now(); Ride.n += 1; busyAt = 0; change()
        H.log(string.format("wand out on the broom (%s), %.0f m/s", how, Ride.speed))
    end
    for i, r in ipairs(ranges) do H.spells[i].range = H.spells[i].id == "incendio" and r + 6 or r + 0.6 * Ride.speed end
    H.cfg.blastNear = old.blastNear + 0.4 * Ride.speed -- he flies into it: further off the faster he is
end
function Ride.holds(h: any) ask("broom.tow", h) end -- the broom does not bump into what hangs on the wand
function Ride.round(m: any, p: any, g: any): any -- somebody he has already flown past comes round him in an arc, never through him
    if not m then return g end
    local fx, fy = g[1] - m[1], g[2] - m[2]; local l = math.sqrt(fx * fx + fy * fy); if l < 0.1 then return g end; fx /= l; fy /= l
    local qx, qy = p[1] - m[1], p[2] - m[2]; local ahead, side = qx * fx + qy * fy, qx * fy - qy * fx
    if ahead > 3.2 or l < 3 then return g end
    local s = side < 0 and -1 or 1; local wide = 5.5
    local to = math.abs(side) > 3.5 and 4.5 or math.min(ahead + 2, 1) -- first out to the side, then past him
    return { m[1] + fx * to + fy * s * wide, m[2] + fy * to - fx * s * wide, m[3] + 1.5 }
end
function Ride.blast() if Ride.on or Ride.speed > 0 then ask("broom.spare", 2) end end -- nothing thrown about by his own blast throws him off
function Ride.limit(yaw: number, up: number): (number, number) -- how far the arm reaches on the broom: across the chest less, down more
    return math.clamp(yaw, -math.rad(105), math.rad(65)), math.clamp(up, -math.rad(70), math.rad(60))
end
function Ride.wind(p: any, tip: any): any -- fire born near the wand flies along with him for the greater part and is blown back by the rest; what burns where the jet lands stays there
    if not Ride.on or Ride.speed < 1 or not tip then return nil end
    local d = math.sqrt((p[1] - tip[1]) ^ 2 + (p[2] - tip[2]) ^ 2 + (p[3] - tip[3]) ^ 2); local k = 0.85 * math.clamp(1 - (d - 4) / 12, 0, 1); if k <= 0 then return nil end
    return { Ride.v[1] * k, Ride.v[2] * k, Ride.v[3] * k }
end
return Ride
