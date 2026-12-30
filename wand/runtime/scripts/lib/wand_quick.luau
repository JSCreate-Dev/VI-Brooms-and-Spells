--!strict
-- Quick casts: one press casts that spell of the wheel at once, without opening it. Hold aim (right mouse) and tap 1 to 8; on a controller hold the left trigger and tap a face button, with RB for the second four.
-- Without aiming the number keys stay what they are: TrueKeys changes weapons with them (keys.py in the package frees them while aiming).
-- The spells and their order are the wheel's own. A press during a cast is kept and goes off as soon as the wand is free, so two spells can be tapped one after the other.
-- It works through the cast button itself: the wand sees its button pressed with the right spell in hand. Switched off, nothing here does anything.
-- Licence: GPL-3.0, see LICENSE in the repository.
local Quick: any = { on = true, gold = "" }
local KEEP = 1.2 -- s a press waits for the cast before it
local PADS = { "LT+Y", "LT+B", "LT+A", "LT+X", "LT+RB+Y", "LT+RB+B", "LT+RB+A", "LT+RB+X" } -- clockwise from the top, like the wheel
local FACE: { number } = {} -- and of the face buttons and RB, only while the left trigger is held with the wand out
for _, n in ipairs({ "JUMP", "DUCK", "RELOAD", "ENTER", "QUICK_SWAP_WEAPON", "CONTEXT_A", "CONTEXT_B", "CONTEXT_X", "CONTEXT_Y", "CONTEXT_ACTION", "MELEE_ATTACK", "MELEE_BLOCK", "SHOVE", "COVER", "SWITCH_CHARACTER", "SWITCH_CAMERA", "NEXT_CAMERA", "CONCEAL_WEAPON",
    "SPECIAL_ABILITY_ACTION", "QUICK_THROW_AIM", "SURRENDER", "INTERACT_MIDDLE_FINGER", "INTERACT_LOCKON_POS", "INTERACT_LOCKON_NEG", "INTERACT_LOCKON_A", "INTERACT_LOCKON_Y", "INTERACT_LOCKON_ROB", "INTERACT_LOCKON_TRACK_ANIMAL", "INTERACT_LOCKON_TARGET_INFO" }) do table.insert(FACE, vise.joaat("INPUT_" .. n)) end

local want: any, held: any = nil, nil -- the press that waits; the number whose key is being held for a cast
local goldAt, faceTill = 0, 0
local last: any = nil -- the quick cast before: which spell, when

function Quick.actions(list: { any }): { any }
    for i = 1, 8 do table.insert(list, { id = "q" .. i, label = "While aiming: wheel spell " .. i, key = tostring(i), pad = PADS[i], chord = true }) end
    return list
end
-- asked in place of the cast button: true pressed, false let go, nil: whatever the button itself says
function Quick.cast(): boolean? if held then return true elseif want then return false end; return nil end
function Quick.clear() want, held = nil, nil end

-- h: out (the wand is in the hand and hears keys), live(id), ui, wheel(), rest(), slot(i) -> spell number or nil, selected(), pick(n), gold(), aloft, log, call
function Quick.tick(t: number, h: any)
    if not Quick.on or not h.out then want, held = nil, nil; Quick.gold = ""; return end
    if t >= goldAt then goldAt = t + 0.15; Quick.gold = h.gold and h.gold() or "" end
    if h.ui.pad() and not h.aloft and vise.input.pad_is_down("LT") then faceTill = t + 0.25 end -- a little longer: LT is often let go first
    if t < faceTill then for _, c in ipairs(FACE) do h.call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, true) end end
    if held and not h.ui.down("q" .. held) then held = nil end
    for i = 1, vise.input.is_down("RMB") and 8 or h.ui.pad() and 8 or 0 do
        if h.live("q" .. i) and h.ui.hit("q" .. i) and (h.ui.onPad() or vise.input.is_down("RMB")) and not (h.wheel and h.wheel()) then
            local n = h.slot(i)
            if n then want = { i = i, n = n, at = t, press = t }; held = nil; return end -- the button is let go for this one frame
        end
    end
    if not want then return end
    if h.early and h.early(want.n, last and t - last.at < 1.0 and last.n or nil) then want.at = math.max(want.at, t - KEEP + 0.3); want.early = true; return end -- the lift has only begun: a moment later it is a combo
    if t - want.at > KEEP then h.log(string.format("quick cast %d: no cast, the wand was busy for %.1f s", want.i, KEEP)); want = nil; return end
    if h.rest and h.rest() > 0 then return end
    if want.n ~= h.selected() then h.pick(want.n) end
    h.log(string.format("quick cast %d%s: waited %.2f s%s", want.i, h.ui.onPad() and " (controller)" or "", t - want.press, want.early and ", for the lift" or ""))
    last = { n = want.n, at = t }; held = want.i; want = nil
end
return Quick
