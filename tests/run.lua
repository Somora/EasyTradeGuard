-- Minimal WoW event and widget harness. Load the real manifest and slash handler.
local buttons, listener, copy, edits, named = {}, nil, nil, {}, {}
local widget = {}
function widget:SetScript(key, fn) self[key] = fn end
function widget:SetText(text)
    self.text = text
    if self.kind == "Button" then buttons[text] = self end
    if self.kind == "EditBox" and rawget(self,"OnTextChanged") then self:OnTextChanged() end
end
function widget:GetText() return rawget(self,"text") or "" end
function widget:Show() self.shown=true end
function widget:Hide() self.shown=false end
function widget:IsShown() return self.shown end
function widget:IsVisible()
    return self.shown and (not self.parent or not self.parent.IsVisible or self.parent:IsVisible())
end
function widget:Enable() self.enabled=true end
function widget:Disable() self.enabled=false end
function widget:CreateFontString() return CreateFrame("label") end
function widget:CreateTexture() return CreateFrame("texture") end
function widget:SetPoint(...) self.point={...} end
function widget:SetBackdrop(v) self.backdrop=v end
function widget:SetBackdropColor(...) self.bg={...} end
function widget:SetBackdropBorderColor(...) self.edge={...} end
function widget:SetTextColor(...) self.color={...} end
function CreateFrame(kind,name,parent)
    local f = setmetatable({kind=kind,parent=parent,shown=true,enabled=true}, {__index=function(_, k)
        return widget[k] or function() end
    end})
    if name then named[name]=f end
    if kind == "EditBox" then copy = f; edits[#edits+1]=f end
    if kind == "Frame" then listener = f end
    return f
end
local tradeVisible,tradeForbidden=false,false
local tradeLeft,tradeBottom,tradeWidth,tradeHeight,tradeScale=300,300,300,400,1
UIParent={GetRect=function() return 0,0,1200,900 end,GetEffectiveScale=function() return 1 end}
TradeFrame={IsVisible=function() return tradeVisible end,IsForbidden=function() return tradeForbidden end,
    GetRect=function() assert(not tradeForbidden); return tradeLeft,tradeBottom,tradeWidth,tradeHeight end,
    GetEffectiveScale=function() return tradeScale end}
local cursorX,cursorY,shape=0,0,"ROUND"
Minimap={GetWidth=function() return 140 end,GetHeight=function() return 140 end, GetFrameLevel=function() return 3 end,
    GetCenter=function() return 500,500 end,GetEffectiveScale=function() return 1 end,
    IsForbidden=function() return false end}
function GetCursorPosition() return cursorX,cursorY end
function GetMinimapShape() return shape end
date = os.date
local clock=1700000000
function GetServerTime() return clock end
SlashCmdList = {}
local who, sent, got, pay, receive = "Maker", {}, {}, 0, 0
local secret = {}
function issecretvalue(value) return value == secret end
function UnitFullName(unit) assert(unit == "NPC") return who, "Realm" end
function GetPlayerTradeMoney() return pay end
function GetTargetTradeMoney() return receive end
function GetTradePlayerItemInfo(i)
    local a = sent[i]
    if a then return "mat", 1, a[2], 1, nil, false, false, a[1] end
end
function GetTradeTargetItemInfo(i)
    local a = got[i]
    if a then return "result", 1, a[2], 1, true, nil, a[1] end
end
local function fire(event, ...)
    listener:OnEvent(event, ...)
end
local function loadAddon()
    local G = {}
    for file in io.lines("EasyTradeGuard.toc") do
        if file:match("%.lua$") then assert(loadfile(file))("EasyTradeGuard", G) end
    end
    fire("ADDON_LOADED", "EasyTradeGuard")
    assert(SLASH_EASYTRADEGUARD1 == "/etg")
    return G, SlashCmdList.EASYTRADEGUARD
end
local G, cmd = loadAddon()
local db = EasyTradeGuardDB
local icon=named.EasyTradeGuardMinimapButton
assert(icon and icon:IsShown() and not buttons.ETG)
assert(icon.point[2]==Minimap and icon.point[4]<0 and icon.point[5]<0)
icon:OnMouseDown()
icon:OnDragStart()
cursorX,cursorY=500,600
icon:OnUpdate()
icon:OnDragStop()
assert(math.abs(db.minimapAngle-90)<0.001 and math.abs(icon.point[4])<0.001 and icon.point[5]>0)
-- A diagonal position on a square minimap is anchored near its corner.
shape="SQUARE"
icon:OnMouseDown(); icon:OnDragStart()
cursorX,cursorY=600,600
icon:OnUpdate(); icon:OnDragStop()
assert(math.abs(db.minimapAngle-45)<0.001 and math.abs(icon.point[4]-72)<0.001 and math.abs(icon.point[5]-72)<0.001)
fire("PLAYER_LOGIN")
assert(math.abs(icon.point[4]-72)<0.001)
shape="ROUND"
fire("PLAYER_LOGIN")
assert(math.abs(icon.point[4]-72/math.sqrt(2))<0.001)
local basicPanel=named.EasyTradeGuardBasic
local advancedLedger=named.EasyTradeGuardLedger
assert(not basicPanel:IsShown() and not advancedLedger:IsShown())
icon:OnMouseDown(); icon:OnClick()
assert(basicPanel:IsShown() and not advancedLedger:IsShown())
assert(buttons["Style: Dark teal"]:IsVisible() and buttons["Sound: off"]:IsVisible())
assert(not buttons["Show current trade"].enabled)
assert(not buttons["Craft agreement"]:IsVisible() and not buttons["Sale terms"]:IsVisible())
buttons["Advanced / ledger"]:OnClick()
assert(not basicPanel:IsShown() and advancedLedger:IsShown())
assert(not buttons["Craft agreement"].enabled and not buttons["Sale terms"].enabled)
buttons["Basic"]:OnClick()
assert(basicPanel:IsShown() and not advancedLedger:IsShown())
icon:OnMouseDown(); icon:OnClick()
assert(not basicPanel:IsShown())
cmd(""); assert(basicPanel:IsShown() and not advancedLedger:IsShown())
cmd("panel"); assert(not basicPanel:IsShown() and advancedLedger:IsShown())
cmd(""); assert(basicPanel:IsShown() and not advancedLedger:IsShown())
cmd("ledger"); assert(advancedLedger:IsShown() and not basicPanel:IsShown())
icon:OnMouseDown(); icon:OnClick()
assert(not advancedLedger:IsShown() and not basicPanel:IsShown())
print("PASS: basic minimap/slash entry, style/sound, Advanced/Basic navigation, explicit panel and ledger shortcuts")
print("PASS: named minimap icon, circular/square drag, position saved")
local function last() return db.history[1] end
local function start() tradeVisible=true; fire("TRADE_SHOW") end
local function finish() tradeVisible=false; fire("TRADE_CLOSED") end
sent = {{10,2},{10,3}}
-- TRADE_SHOW may precede the Blizzard window's geometry/visibility.
tradeVisible=false
fire("TRADE_SHOW")
local tradePanel=named.EasyTradeGuardTradePanel
local dockTicker=named.EasyTradeGuardDockTicker
assert(not tradePanel:IsShown() and dockTicker:IsShown())
tradeVisible=true
dockTicker:OnUpdate(.1)
assert(tradePanel:IsShown() and tradePanel.point[2]==UIParent and tradePanel.point[3]=="BOTTOMLEFT")
assert(tradePanel.point[4]==610 and tradePanel.point[5]==700)
assert(buttons["Advanced"]:IsVisible() and not buttons["Craft agreement"]:IsVisible()
    and not buttons["Sale terms"]:IsVisible())
assert(cmd("") and basicPanel:IsShown() and buttons["Show current trade"].enabled)
buttons["Show current trade"]:OnClick()
assert(tradePanel:IsShown() and not basicPanel:IsShown() and not advancedLedger:IsShown())
assert(cmd("help"))

-- Move and scale the host window without anchoring to it.
tradeLeft=350
dockTicker:OnUpdate(.1)
assert(tradePanel.point[4]==660)
tradeScale=.8
dockTicker:OnUpdate(.1)
assert(math.abs(tradePanel.point[4]-530)<.001 and math.abs(tradePanel.point[5]-560)<.001)
tradeScale=1
tradeLeft=800
dockTicker:OnUpdate(.1)
assert(tradePanel.point[4]==400) -- flipped left
tradePanel:OnDragStart(); tradePanel:OnDragStop()
tradeLeft=100
dockTicker:OnUpdate(.1)
assert(tradePanel.point[4]==400) -- detached panel stays put
buttons["Dock"]:OnClick()
assert(tradePanel.point[4]==410)
tradeForbidden=true
dockTicker:OnUpdate(.1)
assert(not tradePanel:IsShown())
tradeForbidden=false
dockTicker:OnUpdate(.1)
assert(tradePanel:IsShown())
-- An explicit Show trade works even in an alternative UI.
tradeVisible=false
dockTicker:OnUpdate(.1)
assert(not tradePanel:IsShown())
cmd("show")
assert(tradePanel:IsShown() and tradePanel.point[1]=="TOPRIGHT")
tradeVisible=true
buttons["Dock"]:OnClick()
assert(tradePanel.point[4]==410)
buttons["Mark gift"]:OnClick()
finish()
assert(last().plan.mode == "gift" and last().offer.give.items[10] == 5)
assert(not tradePanel:IsShown() and not dockTicker:IsShown())
print("PASS: delayed dock, move/scale, left fallback, detach, reattach, forbidden frame, explicit fallback and close")
cmd("confirm 1")
assert(not next(db.due))
start()
cmd("craft 10x5 20x3 1.0001")
pay = 10001
fire("PLAYER_TRADE_MONEY")
fire("TRADE_ACCEPT_UPDATE",1,1)
finish()
finish()
assert(last().status == "uncertain" and not next(db.due) and db.serial == 2)
cmd("confirm 2")
assert(db.due[2].count == 3 and db.due[2].createdAt==clock)
clock=clock+90000
assert(G.dueAge(db.due[2])=="1d 1h old")
G, cmd = loadAddon()
assert(math.abs(db.minimapAngle-45)<0.001 and math.abs(named.EasyTradeGuardMinimapButton.point[4]-72/math.sqrt(2))<0.001)
sent, got, pay = {}, {{20,1}}, 0
start()
cmd("deliver 2")
finish()
cmd("confirm 3")
cmd("confirm 3")
assert(db.due[2].count == 2)
start()
cmd("deliver 2")
got[2] = {19,1}
fire("TRADE_TARGET_ITEM_CHANGED")
finish()
assert(not last().match and db.due[2].count == 2)
got = {{20,2}}
start()
cmd("deliver 2")
fire("TRADE_REQUEST_CANCEL")
finish()
assert(last().status == "cancelled" and db.due[2].count == 2)
start()
cmd("deliver 2")
finish()
cmd("confirm 6")
assert(not next(db.due))
for _, change in ipairs({
    function() got[1][1] = 9 end,
    function() got[1][2] = 1 end,
    function() receive = 100 end
}) do
    got, receive = {{20,2}}, 0
    start()
    cmd("sale - 20x2 0 0")
    change()
    fire("TRADE_UPDATE")
    finish()
    assert(last().warning:find("CHANGED") and not last().match)
end
receive = 0
start()
buttons["Lock sale"]:OnClick()
cmd("reset")
finish()
assert(not last().plan and last().warning:find("ONE-WAY", 1, true))
cmd("cancel 10")
assert(last().status == "cancelled")
local original = GetTradeTargetItemInfo
for _, bad in ipairs({
    function() error("forbidden") end,
    function() return "item", 1, secret end,
    function() return "item", 1, 1, 1, true, nil, secret end,
    function(i) if i == 7 then return "enchant",1,1 end end
}) do
    GetTradeTargetItemInfo = bad
    start()
    finish()
    assert(not last().offer and not last().match)
end
GetTradeTargetItemInfo = original
pay = secret
start()
finish()
assert(not last().offer)
pay = 0
start()
fire("TRADE_CURRENCY_CHANGED")
finish()
assert(not last().match)
cmd("report 3")
assert(copy.text:find("user%-confirmed") and copy.text:find("20x1"))
cmd("history NO_SUCH_PARTNER")
sent, got = {{10,5}}, {}
start()
cmd("craft 10x5 20x3")
finish()
local ref = last().id
cmd("confirm "..ref)
who, sent, got = "Other", {}, {{20,1}}
start()
cmd("deliver "..ref)
finish()
assert(not last().plan and db.due[ref].count == 3)
for i=1,101 do G.finish(db, {}, false) end
assert(#db.history == 100)
cmd("clear YES")
assert(#db.history == 0 and db.due[ref].count == 3)
-- UI-driven form, search, manual confirm, partial delivery, and cancellation.
who, sent, got, pay, receive = "Maker", {{10,2}}, {}, 0, 0
start()
buttons["Advanced"]:OnClick(); assert(buttons["Craft agreement"]:IsVisible() and buttons["Craft agreement"].enabled); buttons["Craft agreement"]:OnClick()
local offset=#edits-9
local give,take,paid,received,template,search=edits[offset+1],edits[offset+2],edits[offset+3],edits[offset+4],edits[offset+5],edits[offset+6]
give:SetText("|cffffffff|Hitem:10::::::::|h[Material with spaces]|h|rx2")
take:SetText("20x3")
paid:SetText("not gold")
buttons["Apply terms"]:OnClick()
assert(not select(2,G.data()).plan)
paid:SetText("0")
template:SetText("Craft basic")
buttons["Save template"]:OnClick()
assert(db.templates.craft["Craft basic"].give=="10x2")
assert(not select(2,G.data()).plan) -- save is not apply
give:SetText(""); take:SetText("")
template:SetText("")
buttons["Next saved"]:OnClick()
assert(template:GetText()=="Craft basic")
buttons["Load template"]:OnClick()
assert(give:GetText()=="10x2" and take:GetText()=="20x3")
assert(not select(2,G.data()).plan) -- load is not apply
buttons["Apply terms"]:OnClick()
assert(select(2,G.data()).plan.mode=="craft")
finish()
local craftID=last().id
local newIcon=named.EasyTradeGuardMinimapButton; newIcon:OnMouseDown(); newIcon:OnClick()
assert(named.EasyTradeGuardBasic:IsShown() and not named.EasyTradeGuardLedger:IsShown())
buttons["Advanced / ledger"]:OnClick()
buttons["History"]:OnClick()
search:SetText("#"..craftID.." ")
local row
for text,b in pairs(buttons) do if b:IsShown() and b.recordID==craftID then row=b end end
assert(row); row:OnClick()
assert(buttons["Confirm record"].enabled)
buttons["Confirm record"]:OnClick()
assert(last().status=="uncertain" and not db.due[craftID])
buttons["I verified - apply"]:OnClick()
assert(last().status=="user-confirmed" and db.due[craftID].count==3)
assert(db.due[craftID].createdAt==clock and G.dueAge(db.due[craftID])=="<1h old")
buttons["Copy report"]:OnClick()
assert(copy.text:find("user%-confirmed"))
buttons["Outstanding"]:OnClick()
search:SetText("#"..craftID.." ")
for text,b in pairs(buttons) do if b:IsShown() and text:find("#"..craftID.."  Maker",1,true) then row=b end end
row:OnClick()
assert(not buttons["Plan (partial) delivery"].enabled)
sent,got={},{{20,1}}
start()
assert(buttons["Plan (partial) delivery"].enabled)
assert(named.EasyTradeGuardTradePanel.dueNotice:GetText():find("outstanding agreement",1,true))
assert(buttons["View due"]:IsVisible())
buttons["View due"]:OnClick()
assert(named.EasyTradeGuardLedger:IsShown() and search:GetText()=="=Maker-Realm")
assert(db.due[craftID].count==3)
for text,b in pairs(buttons) do if b:IsShown() and b.recordID==craftID then row=b end end
row:OnClick()
assert(buttons["Plan (partial) delivery"].enabled)
buttons["Plan (partial) delivery"]:OnClick()
assert(select(2,G.data()).plan.mode=="delivery")
finish()
local deliveryID=last().id
G.openLedger(); buttons["History"]:OnClick(); search:SetText("#"..deliveryID.." ")
for text,b in pairs(buttons) do if b:IsShown() and text:find("#"..deliveryID.."  Maker",1,true) then row=b end end
row:OnClick(); buttons["Confirm record"]:OnClick(); buttons["I verified - apply"]:OnClick()
assert(db.due[craftID].count==2)
start(); buttons["Advanced"]:OnClick(); assert(buttons["Sale terms"]:IsVisible() and buttons["Sale terms"].enabled); buttons["Sale terms"]:OnClick()
give:SetText("10x1, 10x2"); take:SetText("20"); paid:SetText("0"); received:SetText("1.23456")
buttons["Apply terms"]:OnClick(); assert(not select(2,G.data()).plan)
received:SetText("1.25"); buttons["Apply terms"]:OnClick()
assert(select(2,G.data()).plan.give.items[10]==3)
finish()
local cancelledID=last().id
G.openLedger(); buttons["History"]:OnClick(); search:SetText("#"..cancelledID.." ")
for text,b in pairs(buttons) do if b:IsShown() and text:find("#"..cancelledID.."  Maker",1,true) then row=b end end
row:OnClick(); buttons["Cancel record"]:OnClick()
assert(last().status=="uncertain")
buttons["I verified - apply"]:OnClick(); assert(last().status=="cancelled")
print("PASS: guided terms, ledger search, explicit resolution, local copy and partial delivery")
print("PASS: manifest, panel, commands, events, ledger and restricted reads")

-- Positive completion needs an accepted, readable unchanged snapshot, the
-- exact localized client completion event and close; agreements stay manual.
local variant="a"
function GetTradePlayerItemLink(i) local a=sent[i]; if a then return "|Hitem:"..a[1]..":"..variant.."|h[mat]|h" end end
function GetTradeTargetItemLink(i) local a=got[i]; if a then return "|Hitem:"..a[1]..":"..variant.."|h[result]|h" end end
ERR_TRADE_COMPLETE="Trade complete."
function GetGameMessageInfo(n) return n==1 and "ERR_TRADE_COMPLETE" or "ERR_OTHER" end
local t=100
function GetTime() return t end
sent,got,pay,receive={{10,2}},{{20,2}},0,100
start(); local active=select(2,G.data()); assert(active.offer.take.slots[1].link and active.offer.take.slots[1].quality==1)
buttons["Review"]:OnClick(); got[1][2]=1; receive=200; fire("TRADE_TARGET_ITEM_CHANGED")
local delta,rows=G.delta(active.baseline,active.offer.take)
assert(#delta==2 and rows[1] and delta[1]:find("x2 -> x1",1,true))
buttons["Review"]:OnClick(); variant="b"; fire("TRADE_TARGET_ITEM_CHANGED")
assert(G.delta(active.baseline,active.offer.take)[1]:find("variant changed",1,true))
buttons["Review"]:OnClick(); got={}; fire("TRADE_TARGET_ITEM_CHANGED"); assert(G.delta(active.baseline,active.offer.take)[1]:find("- result",1,true)); finish()
got={{20,2}}; start(); fire("TRADE_ACCEPT_UPDATE",1,1); fire("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE); finish(); assert(last().status=="game-confirmed")
start(); fire("TRADE_ACCEPT_UPDATE",1,1); finish(); assert(last().status=="uncertain"); fire("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE); assert(last().status=="game-confirmed")
start(); fire("TRADE_ACCEPT_UPDATE",1,1); finish(); t=t+3; fire("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE); assert(last().status=="uncertain")
start(); fire("TRADE_ACCEPT_UPDATE",1,1); variant="c"; fire("TRADE_TARGET_ITEM_CHANGED"); fire("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE); finish(); assert(last().status=="uncertain")
start(); fire("TRADE_ACCEPT_UPDATE",1,1); fire("TRADE_REQUEST_CANCEL"); fire("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE); assert(last().status=="cancelled")
start(); fire("TRADE_ACCEPT_UPDATE",1,1); finish(); fire("TRADE_REQUEST_CANCEL"); fire("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE); assert(last().status=="uncertain")
start(); fire("TRADE_ACCEPT_UPDATE",1,1); fire("UI_INFO_MESSAGE",1,"Other info"); finish(); assert(last().status=="uncertain")
start(); fire("TRADE_ACCEPT_UPDATE",1,1); fire("UI_INFO_MESSAGE",2,ERR_TRADE_COMPLETE); finish(); assert(last().status=="uncertain")
GetTradeTargetItemLink=function() return secret end
start(); fire("TRADE_ACCEPT_UPDATE",1,1); fire("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE); finish(); assert(last().status=="uncertain" and not last().offer.take.slots[1].link)
function GetTradeTargetItemLink(i) local a=got[i]; if a then return "|Hitem:"..a[1]..":a|h[result]|h" end end
sent,got,pay,receive={{10,2}},{},0,0
start(); cmd("craft 10x2 20x1"); fire("TRADE_ACCEPT_UPDATE",1,1); fire("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE); finish(); assert(last().gameReported and last().status=="uncertain" and not db.due[last().id])
print("PASS: slot presentation and exact quantity/money/variant/removal changes, strict completion, late/cancelled/changed/unreadable outcomes and manual crafting")

-- Templates survive a reload, are type-separated, and invalid terms never
-- overwrite a saved template. Loading produces an independent draft.
assert(db.templates.craft["Craft basic"].take=="20x3")
assert(not pcall(G.loadTemplate,db,"sale","Craft basic"))
assert(not pcall(G.saveTemplate,db,"craft","Craft basic","10x2","20x3,21x1","0","0"))
assert(db.templates.craft["Craft basic"].take=="20x3")
assert(G.saveTemplate(db,"sale","Repeat vendor","101x2","102","0","4.5001")=="Repeat vendor")
local draft=G.loadTemplate(db,"sale","Repeat vendor")
assert(draft.give=="101x2" and draft.received=="4.5001")
draft.give="changed"
assert(G.loadTemplate(db,"sale","Repeat vendor").give=="101x2")
G,cmd=loadAddon()
assert(G.loadTemplate(db,"sale","Repeat vendor").received=="4.5001")
G.deleteTemplate(db,"sale","Repeat vendor")
assert(not pcall(G.loadTemplate,db,"sale","Repeat vendor") and db.templates.craft["Craft basic"])
-- Existing ledgers without a time retain the recorded local date if present,
-- age remains honestly unknown and partner notices compare exact full names.
local legacy={history={{id=1,who="Maker-Realm",status="user-confirmed",plan={mode="craft",product=3},time="2026-01-01 09:00"}},
    due={[1]={who="Maker-Realm",product=3,count=2,give={items={},cash=0}},
    [2]={who="Other-Realm",product=3,count=1,give={items={},cash=0}}}}
G.initializeLedgerMetadata(legacy)
assert(legacy.due[1].createdLabel=="2026-01-01 09:00")
assert(not legacy.due[1].createdAt and G.dueAge(legacy.due[1])=="age unknown")
assert(G.dueReport(1,legacy.due[1]):find("2026-01-01",1,true))
assert(G.countOutstanding(legacy,"Maker-Realm")==1 and G.countOutstanding(legacy,"Maker-Other")==0)
who="Someone new";start();assert(named.EasyTradeGuardTradePanel.dueNotice:GetText()=="" and not buttons["View due"]:IsShown());finish()
print("PASS: reusable validated templates, explicit draft load/apply, persistent timestamp and age, legacy uncertainty and exact-partner notice")


-- New opt-in audio: a single alert after review or lock, only for the
-- partner's changed readable offer, and no alert on opening a trade.
local played=0
SOUNDKIT={RAID_WARNING=8959}
function PlaySound(id,_,noDuplicates)
    assert(id==8959 and noDuplicates==true)
    played=played+1
end
db.changeSound=false
who="Maker"; sent,got,pay,receive={{10,2}},{{20,2}},0,0
start(); buttons["Review"]:OnClick(); got[1][2]=3; fire("TRADE_TARGET_ITEM_CHANGED")
assert(played==0)
G.openBasic(); buttons["Sound: off"]:OnClick()
assert(db.changeSound==true)
fire("TRADE_UPDATE"); assert(played==0)
buttons["Review"]:OnClick()
sent[1][2]=3; fire("TRADE_PLAYER_ITEM_CHANGED"); assert(played==0)
got[1][2]=4; fire("TRADE_TARGET_ITEM_CHANGED"); assert(played==1)
fire("TRADE_UPDATE"); fire("TRADE_ACCEPT_UPDATE",1,1); assert(played==1)
receive=100; fire("TRADE_MONEY_CHANGED"); assert(played==1)
buttons["Review"]:OnClick(); receive=200; fire("TRADE_MONEY_CHANGED"); assert(played==2)
buttons["Review"]:OnClick(); receive=secret; fire("TRADE_MONEY_CHANGED")
assert(played==2)
receive=300; fire("TRADE_MONEY_CHANGED"); assert(played==2)
buttons["Review"]:OnClick(); fire("TRADE_CURRENCY_CHANGED"); assert(played==2)
finish(); start(); got[1][2]=5; fire("TRADE_TARGET_ITEM_CHANGED"); assert(played==2)
buttons["Lock sale"]:OnClick(); got[1][2]=6; fire("TRADE_TARGET_ITEM_CHANGED"); assert(played==3)
finish()
G,cmd=loadAddon()
assert(db.changeSound and buttons["Sound: on"])
buttons["Sound: on"]:OnClick(); assert(not db.changeSound)
local reviewed={slots={{id=10,count=1,name="mat"}},cash=0}
local cached={slots={{id=10,count=1,name="mat",link="|Hitem:10:a|h[mat]|h",quality=1}},cash=0}
assert(not G.reviewedChange(reviewed,cached))
assert(not G.reviewedChange(cached,reviewed))
assert(G.reviewedChange(cached,{slots={{id=10,count=1,name="mat",link="|Hitem:10:b|h[mat]|h",quality=1}},cash=0}))
print("PASS: optional sound, explicit review/lock arming, one warning per review, no own-side/unknown/repeat/new-trade/cache-only alert, persistence")

-- Themes cycle all approved choices, persist, recolor actual owned panels,
-- including the classic dialog backdrop and known player's class accent.
function UnitClass(unit) assert(unit=="player"); return "Mage","MAGE",8 end
RAID_CLASS_COLORS={MAGE={r=.25,g=.78,b=.92}}
local themed=named.EasyTradeGuardTradePanel
local themedLedger=named.EasyTradeGuardLedger
assert(db.theme=="teal")
buttons["Style: Dark teal"]:OnClick(); assert(db.theme=="classic" and themed.bg[1]==.12)
buttons["Style: Classic gold"]:OnClick(); assert(db.theme=="contrast" and themed.bg[1]==.015)
buttons["Style: High contrast"]:OnClick(); assert(db.theme=="wow" and themed.backdrop.edgeSize==18)
buttons["Style: Classic WoW"]:OnClick(); assert(db.theme=="class" and themed.backdrop.edgeSize==1 and themed.bg[3]>themed.bg[1])
assert(themedLedger.bg[3]==themed.bg[3])
G,cmd=loadAddon(); assert(db.theme=="class" and named.EasyTradeGuardTradePanel.bg[3]>.08)
buttons["Style: Class colored"]:OnClick(); assert(db.theme=="teal" and named.EasyTradeGuardTradePanel.bg[1]==.075)
print("PASS: per-character theme cycle, class color, classic artwork and reload")

-- Drag payloads stage one item only and require Apply. Repeated drop
-- aggregates a quantity; unsupported/restricted/crafting multi-product
-- drops never change the draft or clear the cursor.
local kind,cursorID,clears
function GetCursorInfo() return kind,cursorID end
function ClearCursor() clears=clears+1; kind,cursorID=nil,nil end
clears=0
sent,got,pay,receive={{10,2}},{},0,0
start(); buttons["Advanced"]:OnClick(); assert(buttons["Craft agreement"]:IsVisible() and buttons["Craft agreement"].enabled); buttons["Craft agreement"]:OnClick()
offset=#edits-9
give,take,paid,received,template,search=edits[offset+1],edits[offset+2],edits[offset+3],edits[offset+4],edits[offset+5],edits[offset+6]
kind,cursorID="item",10; give:OnReceiveDrag(); assert(give:GetText()=="10x1" and clears==1)
kind,cursorID="item",10; give:OnMouseUp(); assert(give:GetText()=="10x2" and clears==2)
kind,cursorID="spell",30; give:OnReceiveDrag(); assert(give:GetText()=="10x2" and clears==2)
kind,cursorID=secret,30; give:OnReceiveDrag(); assert(clears==2)
kind,cursorID="item",secret; give:OnReceiveDrag(); assert(clears==2)
kind,cursorID="item",20; take:OnReceiveDrag(); assert(take:GetText()=="20x1" and clears==3)
kind,cursorID="item",21; take:OnReceiveDrag(); assert(take:GetText()=="20x1" and clears==3 and cursorID==21)
assert(not select(2,G.data()).plan)
buttons["Clear get"]:OnClick(); assert(take:GetText()=="" and clears==3)
take:OnReceiveDrag(); assert(take:GetText()=="21x1" and clears==4)
buttons["Apply terms"]:OnClick()
assert(select(2,G.data()).plan.product==21 and select(2,G.data()).plan.give.items[10]==2)
finish()
local dropCraft=last().id
cmd("confirm "..dropCraft)
assert(db.due[dropCraft].count==1 and db.due[dropCraft].product==21)
print("PASS: bag drop to drafts, quantities, explicit clear/apply, restricted/non-item cursor and product constraint")

-- Filter by exact or partial partner, product ID or cached name, and age.
-- Deliberately unavailable name and age cannot be guessed.
function GetItemInfo(id) if id==21 then return "Crafted belt" end end
local fixture={who="Maker-Realm",product=21,count=1,give={items={},cash=0},createdAt=clock-2*3600}
assert(G.matchesDue(10,fixture,"maker","belt","recent"))
assert(G.matchesDue(10,fixture,"=maker-realm","21","all"))
assert(not G.matchesDue(10,fixture,"=maker","21","all"))
assert(not G.matchesDue(10,fixture,"other","21","all"))
assert(not G.matchesDue(10,fixture,"","2","all"))
assert(not G.matchesDue(10,fixture,"","21","day"))
fixture.createdAt=clock-8*86400
assert(G.matchesDue(10,fixture,"#10","","week") and not G.matchesDue(10,fixture,"#1","","all"))
fixture.createdAt=nil
assert(G.matchesDue(10,fixture,"","","unknown") and not G.matchesDue(10,fixture,"","","week"))
assert(not G.matchesDue(10,{who="Other-Realm",product=99},"","belt","all"))
G.openLedger(); buttons["Outstanding"]:OnClick()
local itemFilter,note=edits[offset+7],edits[offset+8]
search:SetText("=maker-realm"); itemFilter:SetText("21")
local function visibleRecord(id)
    for _,b in pairs(buttons) do if b:IsShown() and b.recordID==id then return b end end
end
assert(visibleRecord(dropCraft))
buttons["Any age"]:OnClick(); assert(visibleRecord(dropCraft))
buttons["< 24 hours"]:OnClick(); assert(not visibleRecord(dropCraft))
buttons["24h or older"]:OnClick(); buttons["7d or older"]:OnClick(); buttons["Unknown age"]:OnClick()
assert(visibleRecord(dropCraft))
visibleRecord(dropCraft):OnClick(); note:SetText("Private test")
assert(not db.due[dropCraft].note); buttons["Save note"]:OnClick()
assert(db.due[dropCraft].note=="Private test" and db.due[dropCraft].count==1)
buttons["Copy report"]:OnClick(); assert(not copy:GetText():find("Private test",1,true))
assert(not pcall(G.saveDueNote,db,dropCraft,"|Hitem:"))
assert(db.due[dropCraft].note=="Private test")
G,cmd=loadAddon(); G.openLedger(); buttons["Outstanding"]:OnClick()
offset=#edits-9
search,itemFilter,note=edits[offset+6],edits[offset+7],edits[offset+8]
search:SetText("#"..dropCraft); assert(visibleRecord(dropCraft))
visibleRecord(dropCraft):OnClick(); assert(note:GetText()=="Private test")
buttons["Clear note"]:OnClick(); assert(not db.due[dropCraft].note and db.due[dropCraft].count==1)
print("PASS: independent outstanding-order filters, legacy unknown age, local notes save/reload/clear with no obligation or report modification")
