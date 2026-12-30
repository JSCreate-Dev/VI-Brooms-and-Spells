--!strict
-- Named combos. Nothing to choose beforehand: two spells in the right order on the same person, and the second one does more.
-- It only watches what the spells do already; switched off in the wand menu, every spell is exactly as before.
type V = { number }
local Combo: any = { on = true, live = {}, done = {} }
local H: any, Four: any, Fly: any, call: any, log: any, now: any
local rnd = function(a: number, b: number): number return a + (b - a) * math.random() end
-- after: what the first spell left behind. held = Levioso has them up, pulled = Accio brought them, ice = frozen, flying = thrown and still in the air, bare = just disarmed
Combo.list = {
    { id = "falling_star", name = "Falling Star", after = "held", with = "descendo", first = "Levioso", next = "Descendo", hurt = 14, ring = 4.0, text = "What rises at a whisper comes down like thunder. Mind who is standing underneath." },
    { id = "cannonball", name = "Cannonball", after = "held", with = "depulso", first = "Levioso", next = "Depulso", hurt = 8, text = "With no ground to hold on to, nobody argues with a good shove." },
    { id = "cartwheel", name = "Cartwheel", after = "held", with = "flipendo", first = "Levioso", next = "Flipendo", hurt = 6, text = "Once over for show, once more for luck. The landing is their own affair." },
    { id = "skyburst", name = "Skyburst", after = "held", with = "bombarda", first = "Levioso", next = "Bombarda", hurt = 12, ring = 3.5, soon = true, text = "Lift, aim, look away. The cheapest fireworks in the county." },
    { id = "return_to_sender", name = "Return to Sender", after = "pulled", with = "depulso", first = "Accio", next = "Depulso", hurt = 10, push = 1.2, text = "Come here. No, on second thought, go away." },
    { id = "welcome_mat", name = "Welcome Mat", after = "pulled", with = "descendo", first = "Accio", next = "Descendo", hurt = 14, ring = 2.5, soon = true, text = "Bring them to your door and show them the floor." },
    { id = "close_quarters", name = "Close Quarters", after = "pulled", with = "bombarda", first = "Accio", next = "Bombarda", hurt = 12, push = 1.15, text = "Not advised indoors, near glass, or in a good coat." },
    { id = "icebreaker", name = "Icebreaker", after = "ice", with = "depulso", first = "Glacius", next = "Depulso", hurt = 16, ice = true, push = 1.15, text = "An awkward silence, ended all at once." },
    { id = "cold_snap", name = "Cold Snap", after = "ice", with = "bombarda", first = "Glacius", next = "Bombarda", hurt = 20, ice = true, text = "Freeze first. It makes a far better noise." },
    { id = "frostfire", name = "Frostfire", after = "ice", with = "confringo", first = "Glacius", next = "Confringo", hurt = 20, ice = true, text = "Ice and flame never could share a room." },
    { id = "clipped_wings", name = "Clipped Wings", after = "flying", with = "descendo", first = "Depulso, Flipendo or Bombarda", next = "Descendo", hurt = 14, ring = 3.0, slam = 13, text = "They were leaving anyway. Now they are staying." },
    { id = "lights_out", name = "Lights Out", after = "bare", with = "stupefy", first = "Expelliarmus", next = "Stupefy", hurt = 6, text = "First the weapon, then the wits. Good manners cost nothing." },
}
local BY: { [string]: any } = {}
for _, c in ipairs(Combo.list) do BY[c.after .. ":" .. c.with] = c end
local THROWS = { depulso = true, flipendo = true, bombarda = true }
local LEFT: { [string]: number } = { flying = 2.6, pulled = 2.0, bare = 4.0 } -- s for which it still counts once the first spell itself is over
local mark: { [any]: any } = {} -- per person: the last spell, when, and how many combos in a row
local wait: { any } = {} -- somebody on the way down: the ring comes when they land

local function where(h: any): any local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true); return x and { x, y, z } or nil end
local function limp(p: any): boolean return call("PED::IS_PED_RAGDOLL", "h->b", p) == true end
local function height(p: any): number local c = where(p); local g = c and H.ground(c[1], c[2], c[3]); return c and g and c[3] - g or 0 end
local function longer(p: any): number return Four.lock and Four.lock.on and Four.lock.p == p and 1.7 or 1 end -- locked on to: more time to choose the next spell
local function state(p: any): string? -- what they are in at the moment the next spell arrives
    local e = H.fx[p]; local m = mark[p]
    if e then
        if e.kind == "levioso" then return H.heightOf(e) > 0.4 and "held" or nil end
        if e.kind == "accio" then return "pulled" end
        if e.kind == "glacius" then return "ice" end
        if THROWS[e.kind] then return "flying" end
        if e.kind == "expelliarmus" then return "bare" end
        return nil
    end
    if not m then return nil end
    local age = now() - m.at
    if THROWS[m.id] and age < LEFT.flying then local up = height(p); if up > 1.4 or up > 0.9 and limp(p) then return "flying" end end
    if m.id == "accio" and age < LEFT.pulled * longer(p) then return "pulled" end
    if m.id == "expelliarmus" and age < LEFT.bare * longer(p) then return "bare" end
    return nil
end
local function stateCar(v: any): string? -- the same for a vehicle
    local e = H.cars[v]; local m = mark[v]
    if e then if e.kind == "levioso" then return H.heightOf(e) > 0.4 and "held" or nil end; return e.kind == "accio" and "pulled" or nil end
    if Four.late and Four.late.iced and Four.late.iced(v) then return "ice" end
    if not m then return nil end; local age = now() - m.at
    if THROWS[m.id] and age < LEFT.flying and height(v) > 1.5 then return "flying" end
    if m.id == "accio" and age < LEFT.pulled * longer(v) then return "pulled" end
    if m.id == "expelliarmus" and age < LEFT.bare * longer(v) then return "bare" end
    return nil
end
function Combo.finish(p: any): { [string]: string } -- which spells would finish a combo on them now
    local r = {}; local ok, s = pcall(H.car.is(p) and stateCar or state, p); if ok and s then for _, c in ipairs(Combo.list) do if c.after == s then r[c.with] = c.name end end end; return r
end
function Combo.early(id: string, p: any, sent: boolean): boolean -- would end a lift that has only just begun; sent: Levioso is still on its way
    if not Combo.on or not BY["held:" .. id] then return false end
    local e = p and (H.fx[p] or H.cars[p]) or nil; if e and e.kind == "levioso" then return H.heightOf(e) < 0.15 and now() - e.born < 1.6 end
    return sent
end
function Combo.slots(p: any): string local r = {}; for id in pairs(Combo.finish(p)) do table.insert(r, id) end; return table.concat(r, ",") end
local function ring(me: any, p: V, far: number, but: any, name: string) -- a ring of dust along the ground; who stands in it goes down
    if H.cfg.visuals then
        local z = p[3] + 0.15; Fly.once("dust", { p[1], p[2], z }, 1.1)
        for i = 1, 12 do local a = i * math.pi / 6 + rnd(-0.15, 0.15); Fly.puff("haze", { p[1] + math.cos(a) * 0.5, p[2] + math.sin(a) * 0.5, z }, { math.cos(a) * far * 2.4, math.sin(a) * far * 2.4, rnd(0.1, 0.5) }, rnd(0.8, 1.4), 0.6, rnd(1.5, 2.2), 0.42, { drag = 3.4, rise = 0.15, tint = { 0.52, 0.49, 0.45 }, plain = true }) end
        for _ = 1, 16 do Fly.spark({ p[1], p[2], z + 0.1 }, { rnd(-6, 6), rnd(-6, 6), rnd(1, 5) }, rnd(0.4, 0.9), nil, { 1.0, 0.86, 0.55 }) end
    end
    Fly.jolt(p, 0.14); local n = 0
    for _, q in ipairs(H.near(me)) do
        if n >= 5 then break end
        if q ~= but and not H.fx[q] and H.unfit(q, me) == nil then local c = where(q)
            if c and math.abs(c[3] - p[3] - 1) < 1.6 then local x, y = c[1] - p[1], c[2] - p[2]; local d = math.sqrt(x * x + y * y)
                if d < far then n += 1; local w = math.max(d, 0.3); local k = 5.5 * (1 - 0.5 * d / far); local v = { x / w * k, y / w * k, 2.0 }
                    if H.limp(q, 900, 2400) then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", q, v[1], v[2], v[3]); Fly.kicks[q] = { v = v, till = now() + 0.3 } end
                    Fly.harm("hit", q, 8, name .. " beside a person") end end
        end
    end
    log(string.format("combo %s: the ring, %d knocked over", name, n))
end
local function fire(c: any, p: any, me: any, n: number) -- the second spell has just landed
    local x = c.hurt * math.min(1.75, 1 + 0.25 * (n - 1))
    if c.push then
        local e = H.fx[p]; local k = Fly.kicks[p]
        if e and e.vh then e.vh *= c.push; e.vz *= c.push elseif k then k.v = { k.v[1] * c.push, k.v[2] * c.push, k.v[3] } end
    end
    if c.slam and limp(p) then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p, 0, 0, -c.slam); Fly.kicks[p] = { v = { 0, 0, -c.slam }, till = now() + 0.2 } end
    if c.ice then local at = where(p); if at and Four.late and Four.late.shards then Four.late.shards(at, 30, 0.5, 7) end end
    if c.ring then if c.soon then local at = where(p); if at then local g = H.ground(at[1], at[2], at[3]); ring(me, { at[1], at[2], g or at[3] - 1 }, c.ring, p, c.name) end else table.insert(wait, { p = p, me = me, c = c, at = now(), till = now() + 1.6 }) end end
    Fly.harm("later", 0.6, p, math.floor(x), "Combo " .. c.name) -- a moment later: two hits at once count as one
    Combo.done[c.id] = (Combo.done[c.id] or 0) + 1; if Combo.show then pcall(Combo.show, c.name, n) end
    log(string.format("combo %s: %s, then %s; number %d in a row, %d more damage", c.name, c.first, c.next, n, math.floor(x)))
end
local function fireCar(c: any, v: any, me: any, n: number)
    local x = c.hurt * math.min(1.75, 1 + 0.25 * (n - 1)); local s = H.speedOf(v); local at = where(v); if not at then return end
    if c.push then local k = math.min(c.push * 1.15, 28 / math.max(1, math.sqrt(s[1] ^ 2 + s[2] ^ 2))); if k > 1 then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, s[1] * k, s[2] * k, s[3] * 1.1) end
    elseif c.slam then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", v, s[1] * 0.4, s[2] * 0.4, -c.slam) end
    if c.ice and Four.late and Four.late.shards then Four.late.shards(at, 34, 1.4, 7) end
    if c.ring then if c.soon then ring(me, { at[1], at[2], H.ground(at[1], at[2], at[3]) or at[3] - 1 }, c.ring + 1, v, c.name) else table.insert(wait, { p = v, me = me, c = c, at = now(), till = now() + 1.8, car = true }) end end
    local k = math.clamp(1 - x / 50, 0.2, 1); H.car.wear(v, k, k)
    Combo.done[c.id] = (Combo.done[c.id] or 0) + 1; if Combo.show then pcall(Combo.show, c.name, n) end
    log(string.format("combo %s on a vehicle: %s, then %s; number %d in a row", c.name, c.first, c.next, n))
end
local function wrapCar(id: string, plain: any): any
    return function(v: any, me: any, ...)
        local fit = Combo.on and H.car.is(v) and H.unfitCar(v, me, id) == nil; if not fit then plain(v, me, ...); return end
        local ok, s = pcall(stateCar, v); local m = mark[v]; local c = ok and s and BY[s .. ":" .. id] or nil; plain(v, me, ...)
        local n = m and now() - m.at < 8 and m.n or 0
        if c then n += 1; local fine, why = pcall(fireCar, c, v, me, n); if not fine then Combo.on = false; log("combos switched off: " .. tostring(why)) end end
        mark[v] = { id = id, at = now(), n = n }
    end
end
local function wrap(id: string, plain: any): any
    return function(p: any, me: any, ...)
        if not Combo.on then plain(p, me, ...); return end
        local ok, s = pcall(state, p); local e, m = H.fx[p], mark[p]; local c = ok and s and BY[s .. ":" .. id] or nil
        local was = c and (call("ENTITY::IS_ENTITY_DEAD", "h->b", p) == true)
        plain(p, me, ...)
        local took = H.fx[p] ~= e or e == nil and limp(p); if not took then return end
        local n = m and now() - m.at < 6 and m.n or 0
        if c and not was then n += 1; local fine, why = pcall(fire, c, p, me, n); if not fine then Combo.on = false; log("combos switched off: " .. tostring(why)) end end
        mark[p] = { id = id, at = now(), n = n }
    end
end
function Combo.tick()
    for i = #wait, 1, -1 do local w = wait[i]; local t = now()
        if t > w.till or call("ENTITY::DOES_ENTITY_EXIST", "h->b", w.p) ~= true then table.remove(wait, i)
        elseif t - w.at > 0.05 then local c = where(w.p); local g = c and H.ground(c[1], c[2], c[3] + 0.3)
            if c and g and c[3] - g < (w.car and 1.3 or 0.75) then table.remove(wait, i); ring(w.me, { c[1], c[2], g }, w.c.ring, w.p, w.c.name) end end
    end
    if now() >= (Combo.sweep or 0) then Combo.sweep = now() + 3; for p, m in pairs(mark) do if now() - m.at > 8 then mark[p] = nil end end end
end
function Combo.clear() table.clear(mark); table.clear(wait) end
function Combo.setup(h: any, four: any)
    H, Four = h, four; Fly, call, log, now = h.fly, h.call, h.log, h.now
    for _, s in ipairs(h.spells) do if h.hit[s.id] and s.id ~= "avada" then h.hit[s.id] = wrap(s.id, h.hit[s.id]); if h.car[s.id] then h.car[s.id] = wrapCar(s.id, h.car[s.id]) end end end
    Combo.show = h.show
    if vise.exports and vise.exports.provide then vise.exports.provide("wand.combos", function() -- for the list in the spell book
        local r = {}; for i, c in ipairs(Combo.list) do r[i] = { id = c.id, name = c.name, first = c.first, next = c.next, text = c.text, done = Combo.done[c.id] or 0 } end; return { on = Combo.on, list = r } end) end
end
return Combo
