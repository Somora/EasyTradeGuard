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
function widget:Enable() self.enabled=true end
function widget:Disable() self.enabled=false end
function widget:CreateFontString() return CreateFrame("label") end
function widget:CreateTexture() return CreateFrame("texture") end
function widget:SetPoint(...) self.point={...} end
function CreateFrame(kind,name)
    local f = setmetatable({kind=kind,shown=true,enabled=true}, {__index=function(_, k)
        return widget[k] or function() end
    end})
    if name then named[name]=f end
    if kind == "EditBox" then copy = f; edits[#edits+1]=f end
    if kind == "Frame" then listener = f end
    return f
end
local cursorX,cursorY,shape=0,0,"ROUND"
Minimap={GetWidth=function() return 140 end,GetHeight=function() return 140 end, GetFrameLevel=function() return 3 end,
    GetCenter=function() return 500,500 end,GetEffectiveScale=function() return 1 end,
    IsForbidden=function() return false end}
function GetCursorPosition() return cursorX,cursorY end
function GetMinimapShape() return shape end
date = os.date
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
icon:OnMouseDown(); icon:OnClick()
icon:OnMouseDown(); icon:OnClick()
print("PASS: named minimap icon, circular/square drag, position saved")
local function last() return db.history[1] end
local function start() fire("TRADE_SHOW") end
local function finish() fire("TRADE_CLOSED") end
sent = {{10,2},{10,3}}
start()
buttons["Mark gift"]:OnClick()
finish()
assert(last().plan.mode == "gift" and last().offer.give.items[10] == 5)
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
assert(db.due[2].count == 3)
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
buttons["Craft agreement"]:OnClick()
local offset=#edits-6
local give,take,paid,received,search=edits[offset+1],edits[offset+2],edits[offset+3],edits[offset+4],edits[offset+5]
give:SetText("|cffffffff|Hitem:10::::::::|h[Material with spaces]|h|rx2")
take:SetText("20x3")
paid:SetText("not gold")
buttons["Apply terms"]:OnClick()
assert(not select(2,G.data()).plan)
paid:SetText("0")
buttons["Apply terms"]:OnClick()
assert(select(2,G.data()).plan.mode=="craft")
finish()
local craftID=last().id
local newIcon=named.EasyTradeGuardMinimapButton; newIcon:OnMouseDown(); newIcon:OnClick()
buttons["History"]:OnClick()
search:SetText("#"..craftID.." ")
local row
for text,b in pairs(buttons) do if b:IsShown() and text:find("#"..craftID.."  Maker",1,true) then row=b end end
assert(row); row:OnClick()
assert(buttons["Confirm record"].enabled)
buttons["Confirm record"]:OnClick()
assert(last().status=="uncertain" and not db.due[craftID])
buttons["I verified - apply"]:OnClick()
assert(last().status=="user-confirmed" and db.due[craftID].count==3)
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
buttons["Plan (partial) delivery"]:OnClick()
assert(select(2,G.data()).plan.mode=="delivery")
finish()
local deliveryID=last().id
G.openLedger(); buttons["History"]:OnClick(); search:SetText("#"..deliveryID.." ")
for text,b in pairs(buttons) do if b:IsShown() and text:find("#"..deliveryID.."  Maker",1,true) then row=b end end
row:OnClick(); buttons["Confirm record"]:OnClick(); buttons["I verified - apply"]:OnClick()
assert(db.due[craftID].count==2)
start(); buttons["Sale terms"]:OnClick()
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
