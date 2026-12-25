local addon, G = ...
local db, active
local events = CreateFrame("Frame")
local function say(msg)
    print("|cffffcc66EasyTradeGuard|r "..msg)
end

local function refresh()
    local ok, o = pcall(G.read)
    if ok and (not active.who or active.who == o.who) then
        active.who, active.offer = o.who, o
    else
        active.offer = nil
    end
    G.draw(active)
    G.refreshLedger()
end

local function close(cancelled)
    local row = G.finish(db, active, cancelled)
    active = nil
    G.visible(false)
    G.refreshLedger()
    say("#"..row.id.." "..row.status.." - "..row.warning..
        ". Open ETG > History to review this record.")
end

local function event(_, name, arg)
    if name == "ADDON_LOADED" then
        if arg == addon then
            EasyTradeGuardDB = EasyTradeGuardDB or {serial=0, history={}, due={}}
            db = EasyTradeGuardDB
            events:UnregisterEvent(name)
            G.ready()
        end
    elseif not db then return
    elseif name == "PLAYER_LOGIN" then G.ready()
    elseif name == "TRADE_SHOW" then
        if active then close(false) end
        active = {}
        refresh()
        G.visible(true)
        G.refreshLedger()
    elseif active then
        if name == "TRADE_CLOSED" or name == "PLAYER_LOGOUT" then close(false)
        elseif name == "TRADE_REQUEST_CANCEL" then close(true)
        else
            if name == "TRADE_CURRENCY_CHANGED" then active.restricted = true end
            refresh()
        end
    end
end

for name in ("ADDON_LOADED PLAYER_LOGIN PLAYER_LOGOUT TRADE_SHOW TRADE_CLOSED TRADE_REQUEST_CANCEL "..
    "TRADE_ACCEPT_UPDATE TRADE_UPDATE TRADE_PLAYER_ITEM_CHANGED TRADE_TARGET_ITEM_CHANGED "..
    "PLAYER_TRADE_MONEY TRADE_MONEY_CHANGED TRADE_CURRENCY_CHANGED"):gmatch("%S+") do
    events:RegisterEvent(name)
end
events:SetScript("OnEvent", event)

function G.report(r)
    local p, o = r.plan, r.offer
    local text = "#"..r.id.." "..r.time.." "..r.who.." "..r.status.." "..
        (p and p.mode or "standard").." / "..r.warning
    if o then text = text.." / give "..G.describe(o.give).." / get "..G.describe(o.take) end
    if p and p.give then text = text.." / terms "..G.describe(p.give).." -> "..G.describe(p.take) end
    if p and p.product then text = text.." / due "..p.product.."x"..p.count end
    if p and p.ref then text = text.." for #"..p.ref end
    return text
end

function G.data()
    return db, active
end

function G.setTerms(mode, give, take, paid, received)
    local ok = pcall(function()
        assert(active)
        local plan = G.formPlan(mode, give, take, paid, received)
        refresh()
        active.plan = plan
        G.draw(active)
        G.visible(true)
    end)
    return ok
end

local function run(input)
    assert(db)
    local cmd, rest = input:match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "" then
        G.openLedger()
        say("Use /etg sale GIVE GET [payGold receiveGold] or /etg craft MATERIALS PRODUCT [payGold]")
        say("Items: 123x2,456x1 or - for none. /etg lock, gift, reset, show, due, deliver ID")
        say("/etg history [search], report ID, confirm ID, cancel ID, clear YES")
    elseif cmd == "panel" then
        G.openLedger()
    elseif cmd == "history" then
        local found = false
        for _, r in ipairs(db.history) do
            local line = G.report(r)
            if line:lower():find(rest:lower(), 1, true) then say(line) found = true end
        end
        if not found then say("No matching records.") end
    elseif cmd == "due" then
        if not next(db.due) then say("No outstanding products.") end
        for id, d in pairs(db.due) do
            say("#"..id.." "..d.who.." owes "..d.product.."x"..d.count.." for "..G.describe(d.give))
        end
    elseif cmd == "clear" then
        assert(not active and rest == "YES")
        db.history = {}
        say("History cleared. Outstanding agreements kept.")
        G.refreshLedger()
    elseif cmd == "report" or cmd == "confirm" or cmd == "cancel" then
        for _, r in ipairs(db.history) do
            if r.id == tonumber(rest) then
                if cmd == "report" then
                    say("Copy selection with Ctrl+C. Escape closes.")
                    G.export(G.report(r))
                else
                    assert(not active)
                    G.resolve(db, r, cmd == "cancel")
                    say(G.report(r))
                    G.refreshLedger()
                end
                return
            end
        end
        say("Record not found.")
    else
        assert(active)
        if cmd == "hide" then G.visible(false) return end
        refresh()
        local o = active.offer
        if cmd == "sale" or cmd == "craft" then
            local args = {}
            for word in rest:gmatch("%S+") do args[#args+1] = word end
            assert(#args >= 2 and #args <= (cmd == "craft" and 3 or 4))
            active.plan = G.plan(cmd, unpack(args))
        elseif cmd == "gift" or cmd == "lock" then
            assert(o and not active.restricted)
            assert(next(o.give.items) or o.give.cash > 0 or next(o.take.items) or o.take.cash > 0)
            if cmd == "gift" then assert(not next(o.take.items) and o.take.cash == 0) end
            active.plan = {mode=cmd == "gift" and "gift" or "sale", give=o.give, take=o.take}
        elseif cmd == "deliver" then
            local d = db.due[tonumber(rest)]
            assert(d and o and o.who == d.who)
            active.plan = {mode="delivery", ref=tonumber(rest), product=d.product, count=d.count}
        elseif cmd == "reset" then active.plan = nil
        else assert(cmd == "show") end
        G.draw(active)
        G.visible(true, cmd == "show")
    end
end

function G.command(input)
    local ok = pcall(run, input)
    if not ok then say("Cannot apply. Check terms, partner and trade status. /etg for help.") end
    return ok
end
SLASH_EASYTRADEGUARD1 = "/etg"
SlashCmdList.EASYTRADEGUARD = G.command
