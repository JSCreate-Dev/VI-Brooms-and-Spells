--!strict
-- Slow motion while the spell wheel is held open. The wand's own clock slows down with the game, so a spell that holds somebody keeps in step with it.
-- The wheel says every frame that it is open; when it stops saying so, for whatever reason, the time runs normally again.
local clock = vise.time.clock
local Slow: any = { rate = 0.22, beat = -9 }
local k, real, at = 1.0, clock(), clock()
local sent: number? = nil -- what the game was told last; nil: nothing of ours is in force
local last, provided = clock(), false
function Slow.now(): number return at + (clock() - real) * k end
local function pace(n: number) local r = clock(); at += (r - real) * k; real = r; k = n end
function Slow.tick(call: any)
    if not provided and vise.exports and vise.exports.provide then provided = true; vise.exports.provide("wand.slow", function() Slow.beat = clock() end) end
    local r = clock(); local dt = math.clamp(r - last, 0, 0.1); last = r
    local want = r - Slow.beat < 0.2 and Slow.rate or 1; if want == 1 and sent == nil then return end
    local n = want < k and math.max(want, k - dt / 0.12) or math.min(want, k + dt / 0.16)
    if n ~= k then pace(n) end
    call("MISC::SET_TIME_SCALE", "f32->", math.clamp(k, 0.05, 1)); sent = k; if k >= 1 then sent = nil end
end
function Slow.stop(call: any) if sent then sent = nil; call("MISC::SET_TIME_SCALE", "f32->", 1.0) end; if k ~= 1 then pace(1) end end
return Slow
