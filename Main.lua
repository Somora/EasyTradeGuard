local addon, G = ...
local db, active, pending
local events = CreateFrame("Frame")
local function say(msg)
    print("|cffffcc66EasyTradeGuard|r "..msg)
end

-- One optional audible alert per explicit review. Initial trade snapshots,
-- unknown states and repeated events never play a sound. Re-review to arm it
-- again; a new trade or disabled setting starts unarmed.
local function watchReviewedOffer(t, o)
    if not db.changeSound or not t.soundReview or t.restricted then
        t.soundReview = nil
        return
    end
    if o and G.reviewedChange(t.soundReview,o.take) then
        t.soundReview = nil
        local kit = SOUNDKIT and SOUNDKIT.RAID_WARNING
        if type(PlaySound) == "function" and type(kit) == "number" then
            pcall(PlaySound, kit, nil, true)
        end
    end
end

function G.setChangeSound(enabled)
    db.changeSound = enabled == true
    if active then active.soundReview = nil end
end

local function refresh()
    local ok, o = pcall(G.read)
    if ok and (not active.who or active.who == o.who) then
        active.who, active.offer = o.who, o
        watchReviewedOffer(active, o)
        if not active.baseline and (next(o.take.items) or o.take.cash>0) then active.baseline=o.take end
        if active.accepted and not G.offerMatches(active.accepted,o) then active.accepted=nil; active.gameReported=nil end
    else
        active.offer = nil; active.accepted=nil; active.gameReported=nil; active.soundReview=nil
    end
    G.draw(active)
    G.refreshLedger()
end

local function complete(row)
    if row.status~="uncertain" then return end
    row.gameReported=true
    -- Ledger agreements always require checking the actual returned product.
    if row.match and (not row.plan or row.plan.mode=="sale" or row.plan.mode=="gift") then
        row.status="game-confirmed"
    end
    G.refreshLedger()
end
local function confirmedMessage(arg,msg)
    if (issecretvalue and (issecretvalue(arg) or issecretvalue(msg))) or
        (canaccessvalue and (not canaccessvalue(arg) or not canaccessvalue(msg))) then return false end
    if type(arg)~="number" or type(msg)~="string" or type(ERR_TRADE_COMPLETE)~="string"
        or msg~=ERR_TRADE_COMPLETE or type(GetGameMessageInfo)~="function" then return false end
    local ok,id=pcall(GetGameMessageInfo,arg)
    return ok and (not issecretvalue or not issecretvalue(id)) and (not canaccessvalue or canaccessvalue(id))
        and id=="ERR_TRADE_COMPLETE"
end
local function close(cancelled)
    local row = G.finish(db, active, cancelled)
    pending=nil
    if not cancelled and active.accepted and G.offerMatches(active.accepted,active.offer) and row.match and #G.delta(active.baseline,active.offer.take)==0 then
        if active.gameReported then complete(row)
        elseif type(GetTime)=="function" then pending={row=row,time=GetTime()} end
    end
    active = nil
    G.visible(false)
    G.refreshLedger()
    say("#"..row.id.." "..row.status.." - "..row.warning..
        ". ETG > Advanced > History to review.")
end

local function event(_, name, arg, arg2)
    if name == "ADDON_LOADED" then
        if arg == addon then
            EasyTradeGuardDB = EasyTradeGuardDB or {serial=0, history={}, due={}}
            db = EasyTradeGuardDB
            G.initializeLedgerMetadata(db)
            events:UnregisterEvent(name)
            G.ready()
        end
    elseif not db then return
    elseif name == "PLAYER_LOGIN" then G.ready()
    elseif name == "GET_ITEM_INFO_RECEIVED" then G.refreshLedger()
    elseif name == "UI_INFO_MESSAGE" then
        if confirmedMessage(arg,arg2) then
            if active and active.accepted and G.offerMatches(active.accepted,active.offer) then active.gameReported=true
            elseif not active and pending and db.history[1]==pending.row and GetTime()-pending.time<=2 then
                complete(pending.row); pending=nil
            end
        end
    elseif name == "TRADE_REQUEST_CANCEL" and not active then pending=nil
    elseif name == "TRADE_SHOW" then
        if active then close(false) end
        pending=nil; active = {}
        refresh()
        G.visible(true)
        G.refreshLedger()
    elseif active then
        if name == "PLAYER_LOGOUT" then active.accepted=nil; close(false); pending=nil
        elseif name == "TRADE_CLOSED" then close(false)
        elseif name == "TRADE_REQUEST_CANCEL" then close(true)
        else
            if name == "TRADE_CURRENCY_CHANGED" then active.restricted = true end
            refresh()
            if name=="TRADE_ACCEPT_UPDATE" then
                local function accepted(v) return (not issecretvalue or not issecretvalue(v)) and (not canaccessvalue or canaccessvalue(v)) and v==1 end
                if accepted(arg) and accepted(arg2) and active.offer and G.offerMatches(active.offer,active.offer) then active.accepted=active.offer
                else active.accepted=nil; active.gameReported=nil end
            end
        end
    end
end

for name in ("ADDON_LOADED PLAYER_LOGIN PLAYER_LOGOUT TRADE_SHOW TRADE_CLOSED TRADE_REQUEST_CANCEL "..
    "UI_INFO_MESSAGE GET_ITEM_INFO_RECEIVED TRADE_ACCEPT_UPDATE TRADE_UPDATE TRADE_PLAYER_ITEM_CHANGED TRADE_TARGET_ITEM_CHANGED "..
    "PLAYER_TRADE_MONEY TRADE_MONEY_CHANGED TRADE_CURRENCY_CHANGED"):gmatch("%S+") do
    events:RegisterEvent(name)
end
events:SetScript("OnEvent", event)

function G.report(r)
    local p, o = r.plan, r.offer
    local text = "#"..r.id.." "..r.time.." "..r.who.." "..r.status.." "..
        (p and p.mode or "standard").." / "..r.warning..(r.gameReported and " / game reported trade complete" or "")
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
        G.openBasic()
    elseif cmd == "help" then
        say("Use /etg sale GIVE GET [payGold receiveGold] or /etg craft MATERIALS PRODUCT [payGold]")
        say("Items: 123x2,456x1 or - for none. /etg lock, gift, reset, show, due, deliver ID")
        say("/etg panel or /etg ledger: advanced; /etg history [search], report ID, confirm ID, cancel ID, clear YES")
    elseif cmd == "panel" or cmd == "ledger" then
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
            say(G.dueReport(id,d))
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
        if cmd == "review" or cmd == "lock" or cmd == "gift" or cmd == "reset" then active.soundReview=nil end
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
            active.baseline=o.take
            if db.changeSound and cmd == "lock" then active.soundReview=o.take end
            active.plan = {mode=cmd == "gift" and "gift" or "sale", give=o.give, take=o.take}
        elseif cmd == "deliver" then
            local d = db.due[tonumber(rest)]
            assert(d and o and o.who == d.who)
            active.plan = {mode="delivery", ref=tonumber(rest), product=d.product, count=d.count}
        elseif cmd == "review" then
            assert(o); active.baseline=o.take
            if db.changeSound and not active.restricted then active.soundReview=o.take end
        elseif cmd == "reset" then active.plan = nil; active.baseline=o and o.take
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
