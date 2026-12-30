--!strict
-- How the world takes a spell. GTA decides who stares, films, runs, fights or calls the police: the wand only tells the game that
-- something shocking happened, with the game's own calls (EVENT::ADD_SHOCKING_EVENT_AT_POSITION and _FOR_ENTITY), the event types and the
-- argument shapes its own scripts use. Witnesses, their calls and the police are always GTA's own. It never makes anyone flee and never touches the wanted level.
local Panic = { on = true, told = 0 }

local TYPE = { stare = 135, danger = 129, fire = 161, blast = 160 } -- EVENT_SHOCKING_BEAT_INTERESTING_HIGH, _BEAT_DANGEROUS, _FIRE, _EXPLOSION
local NAME = { [135] = "something to stare at", [129] = "danger", [161] = "fire", [160] = "explosion" }
-- what happened: event, how far it is seen, how far it is heard (m), how long it stays (s)
local WHAT = {
    levioso = { cast = { "stare", 20, 8, 3 }, hit = { "danger", 22, 8, 0 }, hold = { "danger", 22, 8, 0 }, car = { "danger", 32, 15, 0 } },
    accio = { cast = { "stare", 18, 8, 3 }, hit = { "danger", 22, 8, 0 }, hold = { "danger", 22, 8, 0 }, car = { "danger", 30, 15, 0 } },
    incendio = { cast = { "danger", 32, 18, 0 }, hit = { "fire", 45, 25, 4 }, hold = { "fire", 40, 20, 3 }, car = { "fire", 50, 25, 4 } },
    depulso = { cast = { "stare", 20, 10, 3 }, hit = { "danger", 30, 12, 0 }, hold = { "danger", 22, 8, 0 }, car = { "danger", 40, 25, 0 } },
    stupefy = { cast = { "stare", 18, 8, 3 }, hit = { "danger", 22, 8, 0 }, hold = { "danger", 22, 8, 0 }, car = { "stare", 20, 10, 3 } },
    confringo = { cast = { "danger", 32, 20, 0 }, hit = { "fire", 50, 35, 4 }, hold = { "fire", 40, 20, 3 }, car = { "blast", 60, 60, -1 } },
    expelliarmus = { cast = { "stare", 20, 10, 3 }, hit = { "danger", 25, 10, 0 }, hold = { "danger", 22, 8, 0 }, car = { "stare", 20, 10, 3 } },
    glacius = { cast = { "stare", 20, 8, 3 }, hit = { "danger", 25, 10, 0 }, hold = { "danger", 22, 8, 0 }, car = { "stare", 20, 10, 3 } },
    bombarda = { cast = { "danger", 35, 25, 0 }, hit = { "danger", 60, 60, 0 }, hold = { "danger", 40, 20, 0 }, car = { "blast", 70, 70, -1 } },
    descendo = { cast = { "stare", 18, 8, 3 }, hit = { "danger", 25, 12, 0 }, hold = { "danger", 22, 8, 0 }, car = { "danger", 32, 18, 0 } },
    flipendo = { cast = { "stare", 20, 8, 3 }, hit = { "danger", 25, 10, 0 }, hold = { "danger", 22, 8, 0 }, car = { "danger", 35, 20, 0 } },
    petrificus = { cast = { "stare", 20, 8, 3 }, hit = { "danger", 25, 10, 0 }, hold = { "danger", 22, 8, 0 }, car = { "stare", 25, 12, 3 } },
    arresto = { cast = { "stare", 20, 8, 3 }, hit = { "stare", 25, 10, 3 }, hold = { "stare", 22, 8, 3 }, car = { "stare", 25, 12, 3 } },
    crucio = { cast = { "danger", 30, 20, 0 }, hit = { "danger", 45, 30, 0 }, hold = { "danger", 35, 20, 0 }, car = { "danger", 35, 20, 0 } },
    imperio = { cast = { "stare", 20, 8, 3 }, hit = { "danger", 22, 8, 0 }, hold = { "danger", 22, 8, 0 }, car = { "stare", 22, 10, 3 } },
    avada = { cast = { "danger", 35, 25, 0 }, hit = { "danger", 50, 35, 0 }, hold = { "danger", 40, 20, 0 }, car = { "blast", 70, 70, -1 } },
} :: { [string]: { [string]: { any } } }
local LEAST, HOLD, SAMPLES = 6, 2.5, 3 -- m: a smaller circle is not worth an event; s between events while a spell is held; polls at once

local call: any, log: any, now: any, nearby: any, ours: any
local last: { [string]: number } = {}
local lastAny, sceneAt, quiet, quietTold = 0, 0, nil :: string?, nil :: string?
local polls: { any } = {}

function Panic.setup(t: any) call, log, now, nearby, ours = t.call, t.log, t.now, t.nearby, t.ours end

local function busy(): string? -- no events in missions and cutscenes
    if now() >= sceneAt then
        sceneAt = now() + 0.5
        quiet = call("VISE::_IS_MISSION_ACTIVE", "->b") ~= false and "a mission" or call("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") ~= false and "a cutscene" or nil
    end
    return quiet
end

local function state(p: any, me: any): string?
    if call("PED::IS_PED_FLEEING", "h->b", p) == true then return "flee" end
    if call("PED::IS_PED_IN_COMBAT", "h,h->b", p, me) == true then return "fight" end
    if call("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", p, true) == true then return "phone" end
    if call("PED::_IS_PED_RESPONDING_TO_ANY_EVENT", "h->b", p) == true then return "react" end
    return nil
end

function Panic.tell(spell: string, what: string, me: any, at: { number }?) -- at: where it happened; without it, you are what people look at
    if not Panic.on or not call then return false end
    local w = WHAT[spell] and WHAT[spell][what]; if not w then return false end
    local t = now(); local key = spell .. what
    if t - lastAny < 0.25 or t - (last[key] or -9) < (what == "hold" and HOLD or 0.6) then return false end
    local why = busy(); if why then if quietTold ~= why then quietTold = why; log("people: no alarm during " .. why) end; return false end
    quietTold = nil
    local px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true); if not px then return false end
    local c = at or { px, py, pz }; local see, hear = w[2], w[3]
    -- everybody in the circle would hear of it, also people who belong to a mission, a companion or a script: the circle stops before them
    local crowd, cut = {}, nil
    for _, p in ipairs(nearby(me)) do
        local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true)
        if x and p ~= me and not ours(p) and call("ENTITY::IS_ENTITY_DEAD", "h->b", p) == false then
            local d = math.sqrt((x - c[1]) ^ 2 + (y - c[2]) ^ 2 + (z - c[3]) ^ 2)
            if d < math.max(see, hear) + 5 then
                if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", p) ~= false then if not cut or d < cut then cut = d end else table.insert(crowd, { p = p, d = d }) end
            end
        end
    end
    if cut and cut - 1 < math.max(see, hear) then see, hear = math.min(see, cut - 1), math.min(hear, cut - 1) end
    last[key], lastAny = t, t
    if see < LEAST then log(string.format("people: %s %s, no alarm: someone of a mission or a script stands %.0f m away", spell, what, cut or 0)); return false end
    local kind = TYPE[w[1]]; local keep = {}
    for _, e in ipairs(crowd) do if e.d <= math.max(see, hear) then table.insert(keep, e) end end
    local id
    if at then id = call("EVENT::ADD_SHOCKING_EVENT_AT_POSITION", "u32,v3,f32,f32,f32,f32,f32,f32,f32,v3,f32,i32,i32->i32", kind, c[1], c[2], c[3], w[4], see, hear, -1, -1, -1, -1, 0, 0, 0, -1, -1, -1)
    else id = call("EVENT::ADD_SHOCKING_EVENT_FOR_ENTITY", "u32,h,f32,f32,f32,f32,f32,f32,f32,v3,f32,f32,i32,i32,i32->i32", kind, me, w[4], see, hear, -1, -1, -1, -1, 0, 0, 0, -1, 180, 0, -1, -1) end
    Panic.told += 1
    local line = string.format("people: %s %s: %s, seen up to %.0f m, heard up to %.0f m%s (number %s)", spell, what, NAME[kind], see, hear, cut and ", kept away from someone of a mission" or "", tostring(id))
    if #polls < SAMPLES and what ~= "hold" or #polls == 0 then
        while #keep > 24 do table.remove(keep) end
        table.insert(polls, { line = line, me = me, crowd = keep, i = 1, step = 0, at = t, next = t })
    else log(line) end
    return true
end

local LOOK = { 0, 1.5, 4.5 } -- s: just before they can react, then twice after
function Panic.tick(me: any, wand: boolean)
    if not call then return end
    local q = polls[1]; if not q or now() < q.next then return end
    for _ = 1, 4 do -- a few people per frame
        local e = q.crowd[q.i]
        if not e then
            q.step += 1; q.i = 1
            if q.step >= #LOOK then
                local all, n, sees, cars = {}, { flee = 0, fight = 0, phone = 0, react = 0 }, 0, 0; local before = 0
                for _, c in ipairs(q.crowd) do
                    if c.sees then sees += 1 end; if c.was then before += 1 end
                    for _, k in ipairs({ "flee", "fight", "phone", "react" }) do if c[k] then n[k] += 1; if k == "flee" and c.car then cars += 1 end; break end end
                end
                local some = n.flee + n.fight + n.phone + n.react
                if n.flee > 0 then table.insert(all, n.flee .. " flee" .. (cars > 0 and " (" .. cars .. " in a vehicle)" or "")) end
                if n.fight > 0 then table.insert(all, n.fight .. " fight") end
                if n.phone > 0 then table.insert(all, n.phone .. " with the phone out") end
                if n.react > 0 then table.insert(all, n.react .. " react another way") end
                log(string.format("%s; %d people there, %d see you, %d were already alarmed; within 4.5 s %d more react%s; wanted level %s", q.line, #q.crowd, sees, before, some, some > 0 and ": " .. table.concat(all, ", ") or "", tostring(call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", q.me))))
                table.remove(polls, 1); if polls[1] then polls[1].late = now() - polls[1].at end
            else q.next = math.max(now(), q.at + LOOK[q.step + 1]) end
            return
        end
        q.i += 1
        if call("ENTITY::DOES_ENTITY_EXIST", "h->b", e.p) == true and call("ENTITY::IS_ENTITY_DEAD", "h->b", e.p) == false then
            local s = state(e.p, q.me)
            if q.step == 0 then e.was = s; e.sees = call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,b,b->b", e.p, q.me, true, false) == true; e.car = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e.p, false, false, false) == true
            elseif s and s ~= e.was then e[s] = true end -- only what is new since the spell
        end
    end
end

function Panic.stop()
    polls = {}
end

return Panic
