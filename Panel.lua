local _, G = ...
local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
frame:SetSize(330, 242)
frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -145)
frame:SetFrameStrata("DIALOG")
frame:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=14})
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:Hide()

local function label(y, font)
    local f = frame:CreateFontString(nil, "OVERLAY", font)
    f:SetPoint("TOPLEFT", 12, -y)
    f:SetWidth(306)
    f:SetJustifyH("LEFT")
    return f
end
local title = label(12, "GameFontNormal")
local warning = label(34, "GameFontNormal")
warning:SetTextColor(1, .48, .25)
local details = label(70, "GameFontHighlightSmall")
details:SetHeight(130)
details:SetJustifyV("TOP")

local function button(x, text, action)
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetSize(98, 24)
    b:SetPoint("BOTTOMLEFT", x, 12)
    b:SetText(text)
    b:SetScript("OnClick", function() G.command(action) end)
end
button(12, "Lock sale", "lock")
button(116, "Mark gift", "gift")
button(220, "Close", "hide")

function G.draw(t)
    local o, p = t.offer, t.plan
    title:SetText("EasyTradeGuard  /  "..(t.who or "?"))
    local message = G.review(t)
    warning:SetText(message)
    local body = o and ("Give: "..G.describe(o.give).."\nGet: "..G.describe(o.take))
        or "Incomplete data or enchant slot in use"
    if p then
        body = body.."\n"..p.mode
        if p.give then body = body.."  "..G.describe(p.give).." -> "..G.describe(p.take) end
        if p.product then body = body.."  due "..p.product.."x"..p.count end
    end
    details:SetText(body.."\n/etg for terms and history")
end

function G.visible(show)
    if show then frame:Show() else frame:Hide() end
end

local copy = CreateFrame("EditBox", nil, UIParent, "InputBoxTemplate")
copy:SetSize(420, 32)
copy:SetPoint("CENTER", UIParent, "CENTER", 0, 170)
copy:SetFrameStrata("DIALOG")
copy:SetAutoFocus(false)
copy:SetScript("OnEscapePressed", function(self) self:ClearFocus() self:Hide() end)
copy:Hide()

function G.export(text)
    copy:Show()
    copy:SetText(text)
    copy:SetFocus()
    copy:HighlightText()
end
