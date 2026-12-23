-- Minimal WoW event and widget harness. Load the real manifest and slash handler.
local buttons, listener, copy = {}
local widget = {}
function widget:SetScript(key, fn) self[key] = fn end
function widget:SetText(text)
    self.text = text
    if self.kind == "Button" then buttons[text] = self end
end
function widget:CreateFontString() return CreateFrame("label") end
function CreateFrame(kind)
    local f = setmetatable({kind=kind}, {__index=function(_, k)
        return widget[k] or function() end
    end})
    if kind == "EditBox" then copy = f end
    if kind == "Frame" then listener = f end
    return f
end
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
print("PASS: manifest, panel, commands, events, ledger and restricted reads")
