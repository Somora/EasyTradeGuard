local _, G = ...

-- Validate before comparison, arithmetic, indexing or persistence.
local function readable(v)
    return (not issecretvalue or not issecretvalue(v))
        and (not canaccessvalue or canaccessvalue(v))
end

local function integer(v, minimum)
    return readable(v) and type(v) == "number" and v >= minimum
        and v <= 999999999999 and v == math.floor(v)
end

local function side(info, money, index, getLink)
    local s = {items = {}, slots = {}, cash = money()}
    assert(integer(s.cash, 0))
    for i = 1, 7 do
        local name, texture, count, quality, _, _, seventh, eighth = info(i)
        local id = eighth
        if index == 7 then id = seventh end
        assert(readable(name) and readable(texture) and readable(count) and readable(id))
        if name ~= nil then
            assert(type(name) == "string" and name ~= "" and i < 7)
            assert(integer(id, 1) and integer(count, 1))
            s.items[id] = (s.items[id] or 0) + count
            local link
            if type(getLink)=="function" then
                local ok,v=pcall(getLink,i)
                if ok and readable(v) and type(v)=="string" and #v<4096
                    and tonumber(v:match("|Hitem:(%d+)"))==id then link=v end
            end
            s.slots[i]={id=id,name=name,count=count,
                texture=(type(texture)=="number" or type(texture)=="string") and texture or nil,
                quality=integer(quality,0) and quality or nil,link=link}
        else
            assert(texture == nil and (count == nil or count == 0) and id == nil)
        end
    end
    return s
end

function G.read()
    local name, realm = UnitFullName("NPC")
    assert(readable(name) and readable(realm) and type(name) == "string" and name ~= "")
    if not realm or realm == "" then realm = GetNormalizedRealmName() end
    assert(readable(realm) and type(realm) == "string" and realm ~= "")
    return {who = name .. "-" .. realm,
        give = side(GetTradePlayerItemInfo, GetPlayerTradeMoney, 8, GetTradePlayerItemLink),
        take = side(GetTradeTargetItemInfo, GetTargetTradeMoney, 7, GetTradeTargetItemLink)}
end

function G.describe(s)
    local parts = {}
    for id, n in pairs(s.items) do parts[#parts+1] = id .. "x" .. n end
    table.sort(parts)
    parts[#parts+1] = ("%.4fg"):format(s.cash / 10000)
    return table.concat(parts, " ")
end

-- Slot-level comparison preserves changes to same-ID variants when a readable
-- item hyperlink is available. A missing link never proves identity.
function G.delta(old,new)
    local changes, rows = {}, {}
    if not old or not new then return changes,rows end
    for i=1,6 do
        local a,b=(old.slots or {})[i],(new.slots or {})[i]
        if a or b then
            local detail
            if not a then detail="+ "..b.name.." x"..b.count
            elseif not b then detail="- "..a.name.." x"..a.count
            elseif a.id~=b.id or a.name~=b.name then detail=a.name.." -> "..b.name
            elseif a.count~=b.count then detail=b.name.." x"..a.count.." -> x"..b.count
            elseif a.link and b.link and a.link~=b.link then detail=b.name.." variant changed"
            elseif not a.link or not b.link then
                if a.quality~=b.quality or a.texture~=b.texture or a.link~=b.link then
                    detail=b.name.." details changed (unverified)"
                end
            elseif a.quality~=b.quality then detail=b.name.." quality changed" end
            if detail then rows[i]=true; changes[#changes+1]="Slot "..i..": "..detail end
        end
    end
    if old.cash~=new.cash then changes[#changes+1]=("Gold %.4fg -> %.4fg"):format(old.cash/10000,new.cash/10000) end
    return changes,rows
end
function G.offerMatches(a,b)
    if not a or not b or a.who~=b.who then return false end
    for _,key in ipairs({"give","take"}) do
        local x,y=a[key],b[key]
        if G.describe(x)~=G.describe(y) or #G.delta(x,y)>0 then return false end
        for i=1,6 do
            local z=(x.slots or {})[i]
            if z and not z.link then return false end
        end
    end
    return true
end

local function empty(s)
    return not next(s.items) and s.cash == 0
end

local function same(a, b)
    return G.describe(a) == G.describe(b)
end

-- itemIDxquantity[,itemIDxquantity] and optional decimal gold
local function parse(list, gold)
    local whole, fraction = gold:match("^(%d+)%.?(%d*)$")
    assert(whole and #fraction <= 4)
    local cash = tonumber(whole)*10000 + tonumber((fraction.."0000"):sub(1,4))
    assert(integer(cash, 0))
    local s = {items = {}, cash = cash}
    if list ~= "-" then
        local slots = 0
        for part in (list..","):gmatch("(.-),") do
            local id, n = part:match("^(%d+)x(%d+)$")
            id, n = tonumber(id), tonumber(n)
            slots = slots + 1
            assert(integer(id, 1) and integer(n, 1) and not s.items[id] and slots <= 6)
            s.items[id] = n
        end
    end
    return s
end

function G.plan(mode, give, take, paid, received)
    local a, b = parse(give, paid or "0"), parse(take, received or "0")
    assert(not empty(a) or not empty(b))
    if mode == "craft" then
        local id, count = next(b.items)
        assert(next(a.items) and id and not next(b.items, id) and b.cash == 0)
        return {mode = mode, give = a, take = parse("-", "0"), product = id, count = count}
    end
    assert(mode == "sale")
    return {mode = mode, give = a, take = b}
end

-- Accept copied item links or base IDs in the guided UI. The parser still
-- validates the normalized IDs/counts and copper precision via G.plan.
local function formList(text)
    assert(type(text) == "string" and #text <= 2048)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:gsub("|Hitem:(%d+)[^|]*|h[^|]*|h", "%1")
    text = text:gsub("%s+", "")
    if text == "" or text == "-" then return "-" end
    local items = {}
    local order = {}
    for part in (text..","):gmatch("(.-),") do
        local id, count = part:match("^(%d+)x(%d+)$")
        if not id then id, count = part:match("^(%d+)$"), "1" end
        id, count = tonumber(id), tonumber(count)
        assert(integer(id, 1) and integer(count, 1))
        if not items[id] then order[#order+1] = id end
        items[id] = (items[id] or 0) + count
        assert(integer(items[id], 1))
    end
    local list = {}
    for _, id in ipairs(order) do list[#list+1] = id.."x"..items[id] end
    return table.concat(list, ",")
end

function G.formPlan(mode, give, take, paid, received)
    local function gold(v)
        v = (v or ""):match("^%s*(.-)%s*$")
        return v == "" and "0" or v
    end
    return G.plan(mode, formList(give), formList(take), gold(paid), gold(received))
end

function G.review(t)
    local o, p = t.offer, t.plan
    if not o or t.restricted then return "UNKNOWN - check both sides manually" end
    local out, incoming = not empty(o.give), not empty(o.take)
    local risk = out ~= incoming and "ONE-WAY - " or ""
    if not out and not incoming and not p then return "Waiting for offers" end
    if p and p.mode == "delivery" then
        local n = o.take.items[p.product]
        if out or not n or n > p.count or o.take.cash ~= 0 or next(o.take.items) ~= p.product or next(o.take.items, p.product) then
            return risk.."UNMATCHED delivery"
        end
        return risk..(n < p.count and "Partial delivery" or "Full delivery"), n
    end
    if p and (not same(p.give,o.give) or not same(p.take,o.take)) then
        return risk.."CHANGED / unmatched items, count or gold"
    end
    if p and p.mode == "gift" then return "Intentional gift - nothing in return", true end
    if p and p.mode == "craft" then return "MATERIAL HANDOVER - product due later", true end
    if not out and not incoming then return "Empty trade" end
    if risk ~= "" then return risk.."verify gift or materials", true end
    return p and "Listed totals match - review details" or "Review both sides / set terms", true
end

function G.finish(db, t, cancelled)
    local warning, match = G.review(t)
    db.serial = db.serial + 1
    local row = {id=db.serial, time=date("%Y-%m-%d %H:%M"), who=t.who or "?",
        offer=t.offer, plan=t.plan, warning=warning, match=match,
        status=cancelled and "cancelled" or "uncertain"}
    table.insert(db.history, 1, row)
    db.history[101] = nil
    return row
end

function G.resolve(db, row, cancel)
    assert(row.status == "uncertain")
    if cancel then row.status = "cancelled" return end
    assert(row.match)
    local p = row.plan
    if p and p.mode == "craft" then
        db.due[row.id] = {who=row.who, product=p.product, count=p.count, give=p.give}
    elseif p and p.mode == "delivery" then
        local d = db.due[p.ref]
        assert(d and d.who == row.who and d.product == p.product and d.count >= row.match)
        d.count = d.count - row.match
        if d.count == 0 then db.due[p.ref] = nil end
    end
    row.status = "user-confirmed"
end
