-- Page order is also the artwork index. Never use it as the wand's runtime index.
-- Licence: GPL-3.0
local C = {}
C.names = {
    "Levioso", "Accio", "Incendio", "Avada Kedavra", "Depulso", "Stupefy", "Confringo", "Expelliarmus",
    "Glacius", "Bombarda", "Descendo", "Flipendo", "Petrificus Totalus", "Arresto Momentum",
    "Crucio", "Protego", "Imperio", "Diffindo", "Disillusionment", "Reparo",
}
C.ids = {
    "levioso","accio","incendio","avada","depulso","stupefy","confringo","expelliarmus",
    "glacius","bombarda","descendo","flipendo","petrificus","arresto","crucio","protego","imperio","diffindo","disillusionment","reparo",
}
local initial = {levioso=true, accio=true, incendio=true, avada=true, depulso=true, stupefy=true, confringo=true, expelliarmus=true}
function C.new(names, saved)
    local self = {slots={}, available={}, runtime={}, earned={}, learned=0}
    local old = type(saved.loadout) == "table" and saved.loadout or {}
    local grants = type(saved.learned) == "table" and saved.learned or {}
    for p,id in ipairs(C.ids) do
        self.runtime[p] = table.find(names,C.names[p]) or 0
        if grants[id] == true then self.earned[id] = true end
        if self.runtime[p] ~= 0 and (initial[id] or self.earned[id]) then
            self.available[p] = true
            self.learned += 1
        end
    end
    function self:slot(p) return table.find(self.slots,p) end
    function self:fill()
        for p in ipairs(C.ids) do
            if self.available[p] and not self:slot(p) then
                local i = self:slot(0)
                if not i then break end
                self.slots[i] = p
            end
        end
    end
    for i=1,8 do
        local p = table.find(C.ids,old[i])
        self.slots[i] = if p and self.available[p] and not self:slot(p) then p else 0
    end
    self:fill()
    function self:save()
        saved.learned = table.clone(self.earned)
        saved.loadout = {}
        for i,p in ipairs(self.slots) do saved.loadout[i] = C.ids[p] or "" end
    end
    function self:grant(id)
        local p = table.find(C.ids,id)
        if not p or self.runtime[p] == 0 then return false end
        if not self.available[p] then
            self.earned[id], self.available[p] = true,true
            self.learned += 1
            self:fill()
            self:save()
        end
        return true
    end
    function self:assign(p,i)
        if not self.available[p] or not self.slots[i] then return false end
        local j = self:slot(p)
        if j then self.slots[j] = self.slots[i] end
        self.slots[i] = p
        self:save()
        return true
    end
    function self:page(n) return table.find(self.runtime,n) end
    function self:can(n)
        local p = self:page(n)
        return p ~= nil and self.available[p] == true
    end
    function self:cycle(n,by)
        local i = self:slot(self:page(n)) or (by > 0 and 0 or 1)
        for _=1,8 do
            i = (i-1+by)%8+1
            local p = self.slots[i]
            if p ~= 0 then return self.runtime[p] end
        end
        return n
    end
    return self
end
return C
