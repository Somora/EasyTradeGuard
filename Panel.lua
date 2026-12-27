local _, G = ...
-- All controls are addon-owned. No secure/protected trade button is touched.
local teal, muted, orange = {.25,.85,.77}, {.72,.76,.80}, {1,.62,.32}
local function color(f, c) f:SetTextColor(unpack(c)) end
local function number(v)
    return (not issecretvalue or not issecretvalue(v))
        and (not canaccessvalue or canaccessvalue(v))
        and type(v)=="number" and v==v and math.abs(v)<1000000
end
local function panel(w,h,point,x,y,name)
    local f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    f:SetSize(w,h)
    f:SetPoint(point, UIParent, point, x,y)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
    f:SetBackdropColor(.075,.085,.10,.97)
    f:SetBackdropBorderColor(.19,.35,.36,1)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    return f
end
local function label(f,x,y,w,font)
    local l=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
    l:SetPoint("TOPLEFT",x,-y)
    l:SetWidth(w)
    l:SetJustifyH("LEFT")
    l:SetJustifyV("TOP")
    return l
end
local function button(f,x,y,w,text,action)
    local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    b:SetSize(w,23)
    b:SetPoint("TOPLEFT",x,-y)
    b:SetText(text)
    b:SetScript("OnClick",action)
    return b
end
local function field(f,x,y,w)
    local e=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
    e:SetSize(w,24)
    e:SetPoint("TOPLEFT",x,-y)
    e:SetAutoFocus(false)
    e:SetMaxLetters(2048)
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    return e
end
local function hide(f) f:Hide() end
local function enabled(b,value) if value then b:Enable() else b:Disable() end end

local frame = panel(390,453,"TOPRIGHT",-20,-145,"EasyTradeGuardTradePanel")
local ticker=CreateFrame("Frame","EasyTradeGuardDockTicker")
ticker:Hide()
local requested,detached,lastX,lastY=false,false,nil,nil
local elapsed=0

-- Read screen geometry only. Anchor our own panel exclusively to UIParent,
-- never to TradeFrame: addons may move or reparent the Blizzard window.
local function tradeGeometry()
    assert(TradeFrame and (not TradeFrame.IsForbidden or not TradeFrame:IsForbidden()))
    local visible=TradeFrame:IsVisible()
    assert((not issecretvalue or not issecretvalue(visible))
        and (not canaccessvalue or canaccessvalue(visible)) and visible==true)
    local left,bottom,width,height=TradeFrame:GetRect()
    local parentLeft,parentBottom,sw,sh=UIParent:GetRect()
    local ts,ps=TradeFrame:GetEffectiveScale(),UIParent:GetEffectiveScale()
    -- Nil and restricted geometry must never be compared or transformed.
    assert(number(left) and number(bottom) and number(width) and number(height)
        and number(parentLeft) and number(parentBottom) and number(sw) and number(sh)
        and number(ts) and number(ps))
    assert(width>0 and height>0 and sw>0 and sh>0 and ts>0 and ps>0)
    local scale=ts/ps
    return left*scale-parentLeft,bottom*scale-parentBottom,width*scale,height*scale,sw,sh
end
local function dock()
    if not requested or detached then return false end
    local ok,left,bottom,width,height,sw,sh=pcall(tradeGeometry)
    if not ok then
        frame:Hide()
        lastX,lastY=nil,nil
        return false
    end
    local margin,gap,pw,ph=8,10,390,453
    local right,top=left+width,bottom+height
    local x,y=right+gap,top
    if x+pw>sw-margin then
        if left-gap-pw>=margin then
            x=left-gap-pw
        elseif bottom-gap-ph>=margin then
            x,y=left,bottom-gap
        elseif top+gap+ph<=sh-margin then
            x,y=left,top+gap+ph
        end
    end
    x=math.max(margin,math.min(x,sw-pw-margin))
    y=math.max(ph+margin,math.min(y,sh-margin))
    -- Position before Show: never flash at the original fallback anchor.
    if lastX~=x or lastY~=y then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x,y)
        lastX,lastY=x,y
    end
    frame:Show()
    return true
end
ticker:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed>=.08 then elapsed=0; dock() end
end)
frame:SetScript("OnDragStart",function(self)
    detached=true
    self:StartMoving()
end)
frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
local title = label(frame,14,12,230,"GameFontNormalLarge"); color(title,teal)
local warning = label(frame,14,42,362,"GameFontNormal")
local giveHeader=label(frame,14,80,175); color(giveHeader,teal)
local takeHeader=label(frame,200,80,175); color(takeHeader,teal)
local slots={give={},take={}}
local red={1,.24,.25}
local function quality(q)
    if type(q)=="number" and type(ITEM_QUALITY_COLORS)=="table" then
        local c=ITEM_QUALITY_COLORS[q]
        if c and c.r and c.g and c.b then return {c.r,c.g,c.b} end
    end
    return muted
end
for _,key in ipairs({"give","take"}) do
    local x=key=="give" and 14 or 200
    for i=1,6 do
        local b=CreateFrame("Button",nil,frame)
        b:SetSize(174,24); b:SetPoint("TOPLEFT",x,-(100+(i-1)*25))
        local icon=b:CreateTexture(nil,"ARTWORK"); icon:SetSize(22,22); icon:SetPoint("LEFT")
        local name=label(b,26,2,145)
        b.icon,b.itemName=icon,name
        b:SetScript("OnEnter",function(self)
            if not GameTooltip or not self.item then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            local item=self.item
            local ok=false
            if item.link and GameTooltip.SetHyperlink then ok=pcall(GameTooltip.SetHyperlink,GameTooltip,item.link) end
            if not ok then GameTooltip:AddLine(item.name or ("Item #"..item.id)); GameTooltip:AddLine("Item ID: "..item.id) end
            GameTooltip:AddLine("Quantity: "..item.count,1,1,1)
            if not item.link then GameTooltip:AddLine("Item variant not verified",1,.5,.3) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
        slots[key][i]=b
    end
end
local changeText=label(frame,14,257,362); changeText:SetHeight(52); color(changeText,red)
local details=label(frame,14,308,362); details:SetHeight(40)
local dueNotice=label(frame,14,350,362); color(dueNotice,teal); frame.dueNotice=dueNotice
local feedback=label(frame,14,368,362); color(feedback,orange)
local form, ledger
local function perform(command)
    local ok=G.command(command)
    feedback:SetText(ok and "" or "Cannot apply: review the current offer and partner.")
    return ok
end
button(frame,298,8,50,"Dock",function() detached=false; lastX,lastY=nil,nil; dock() end)
button(frame,247,8,48,"Review",function() perform("review") end)
button(frame,354,8,26,"X",function() G.visible(false) end)
button(frame,12,393,116,"Lock sale",function() perform("lock") end)
button(frame,137,393,116,"Mark gift",function() perform("gift") end)
button(frame,262,393,116,"Sale terms",function() G.openTerms("sale") end)
button(frame,12,422,116,"Craft agreement",function() G.openTerms("craft") end)
button(frame,137,422,116,"History / due",function() G.openLedger() end)
button(frame,262,422,116,"Reset plan",function() perform("reset") end)

function G.draw(t)
    local o,p=t.offer,t.plan
    title:SetText("EasyTradeGuard / "..(t.who or "Unknown partner"))
    local message=G.review(t)
    color(warning, (message:find("UNKNOWN",1,true) or message:find("CHANGED",1,true)
        or message:find("UNMATCHED",1,true) or message:find("ONE-WAY",1,true)) and orange or teal)
    warning:SetText(message)
    local changes,changedRows=G.delta(t.baseline,o and o.take)
    for _,key in ipairs({"give","take"}) do
        local side=o and o[key]
        local cash=side and ("%.4fg"):format(side.cash/10000) or "?"
        local header=key=="give" and giveHeader or takeHeader
        header:SetText((key=="give" and "GIVE: " or "GET: ")..cash)
        color(header,key=="take" and t.baseline and side and t.baseline.cash~=side.cash and red or teal)
        for i,b in ipairs(slots[key]) do
            local item=side and (side.slots or {})[i]
            b.item=item
            b.icon:SetTexture(item and item.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
            b.itemName:SetText(item and (item.name.." x"..item.count..(item.link and "" or " ?")) or ("Slot "..i.." —"))
            color(b.itemName,key=="take" and changedRows[i] and red or (item and quality(item.quality) or muted))
        end
    end
    local lines={}
    for i=1,math.min(3,#changes) do lines[#lines+1]=changes[i] end
    if #changes>3 then lines[#lines+1]="+"..(#changes-3).." more changed slots (red)" end
    changeText:SetText(#changes>0 and table.concat(lines,"\n") or "Review partner offer before accepting; ? means unverified variant.")
    details:SetText(p and ("PLAN: "..p.mode..(p.product and (" / product due: "..p.product.."x"..p.count) or "")) or "No plan locked. Review captures current partner offer.")
    local dueCount=(o and not t.restricted) and G.countOutstanding(G.data(),o.who) or 0
    dueNotice:SetText(dueCount>0 and (dueCount.." outstanding agreement(s) with this partner — see History / due.") or "")
end
function G.visible(show,allowFallback)
    requested=show
    if show then
        ticker:Show()
        if detached then frame:Show()
        elseif not dock() and allowFallback then
            -- An explicit Show trade still works with a replacement UI whose
            -- Blizzard TradeFrame is hidden/unreadable.
            detached=true
            frame:ClearAllPoints()
            frame:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-20,-145)
            frame:Show()
        end
    else
        ticker:Hide()
        frame:StopMovingOrSizing()
        detached=false
        lastX,lastY=nil,nil
        frame:Hide()
        if form then form:Hide() end
    end
end

form=panel(370,421,"CENTER",0,20)
local formTitle=label(form,14,12,320,"GameFontNormalLarge"); color(formTitle,teal)
local tip=label(form,14,42,342); tip:SetText("Use IDs or pasted item links. Add x quantity (e.g. 123x4); separate items with commas.")
local giveName=label(form,14,95,342)
local give=field(form,20,114,332)
local takeName=label(form,14,147,342)
local take=field(form,20,166,332)
local paidName=label(form,14,198,150); paidName:SetText("Gold you pay")
local paid=field(form,20,217,154)
local receiveName=label(form,194,198,155); receiveName:SetText("Gold you receive")
local received=field(form,200,217,152)
local errorLabel=label(form,14,249,342); color(errorLabel,orange)
local mode
local templateLabel=label(form,14,328,342)
templateLabel:SetText("Template name (saved locally; pick or type a name)")
local templateName=field(form,20,348,244)
templateName:SetMaxLetters(40)
local function templateAction(fn, success)
    local db=G.data()
    local ok,result=pcall(fn,db,mode,templateName:GetText())
    errorLabel:SetText(ok and success or "Cannot use template. Check name, terms, type and limit (30).")
    return ok,result
end
button(form,267,348,89,"Next saved",function()
    local db=G.data()
    local names=G.templateNames(db,mode)
    if #names==0 then errorLabel:SetText("No saved templates for these terms.");return end
    local current=0
    for i,name in ipairs(names) do if name==templateName:GetText() then current=i;break end end
    templateName:SetText(names[current%#names+1])
    errorLabel:SetText("Select Load to fill the form; no trade action.")
end)
button(form,14,385,110,"Save template",function()
    local ok,name=templateAction(function(db,kind,key)
        return G.saveTemplate(db,kind,key,give:GetText(),take:GetText(),paid:GetText(),
            kind=="craft" and "0" or received:GetText())
    end,"Template saved (replaces same name). Terms not applied.")
    if ok then templateName:SetText(name) end
end)
button(form,129,385,104,"Load template",function()
    local ok,t=templateAction(G.loadTemplate,"Template loaded. Review, then Apply terms.")
    if ok then give:SetText(t.give);take:SetText(t.take);paid:SetText(t.paid);received:SetText(t.received) end
end)
button(form,238,385,118,"Delete template",function()
    local ok=templateAction(G.deleteTemplate,"Template deleted; current terms unchanged.")
    if ok then templateName:SetText("") end
end)
button(form,334,8,26,"X",function() hide(form) end)
button(form,14,287,162,"Apply terms",function()
    local ok=G.setTerms(mode,give:GetText(),take:GetText(),paid:GetText(),
        mode=="craft" and "0" or received:GetText())
    if ok then hide(form) else errorLabel:SetText("Invalid terms. Check item IDs, counts, gold and trade status.") end
end)
button(form,194,287,162,"Cancel terms",function() hide(form) end)
function G.openTerms(kind)
    local _, active=G.data()
    if not active then return end
    mode=kind
    formTitle:SetText(kind=="craft" and "Crafting agreement" or "Sale / purchase terms")
    giveName:SetText(kind=="craft" and "Materials you hand over" or "Items you give")
    takeName:SetText(kind=="craft" and "One product owed later" or "Items you expect")
    give:SetText(""); take:SetText(""); paid:SetText("0"); received:SetText("0"); templateName:SetText("")
    if kind=="craft" then received:Hide(); receiveName:Hide() else received:Show(); receiveName:Show() end
    errorLabel:SetText("")
    form:Show()
end

ledger=panel(570,450,"CENTER",0,0)
local ledgerTitle=label(ledger,14,12,500,"GameFontNormalLarge"); color(ledgerTitle,teal)
ledgerTitle:SetText("EasyTradeGuard / Local ledger")
button(ledger,534,8,26,"X",function() hide(ledger) end)
local tab, page, chosen, armed = "history",1,nil,nil
local search=field(ledger,20,74,330)
local searchLabel=label(ledger,14,57,540); searchLabel:SetText("Search by partner, status, item ID or record number")
local rows={}
local count=label(ledger,14,106,540); color(count,muted)
local selection=label(ledger,14,282,540); selection:SetHeight(94)
local instruction=label(ledger,14,374,540); color(instruction,orange); instruction:SetHeight(38)
local copyButton, confirmButton, cancelButton, deliveryButton, verifyButton
local function resetSelection() chosen=nil; armed=nil end
local function switch(which) tab=which; page=1; resetSelection(); search:SetText(""); G.refreshLedger() end
button(ledger,14,30,120,"History",function() switch("history") end)
button(ledger,142,30,120,"Outstanding",function() switch("due") end)
local reopen=button(ledger,270,30,120,"Show trade",function() if perform("show") then hide(ledger) end end)
button(ledger,365,74,86,"Previous",function() if page>1 then page=page-1; resetSelection(); G.refreshLedger() end end)
button(ledger,461,74,95,"Next",function() page=page+1; resetSelection(); G.refreshLedger() end)
for i=1,6 do
    local b=button(ledger,14,126+(i-1)*25,542,"",function() end)
    b:SetScript("OnClick",function() chosen=b.recordID; armed=nil; G.refreshLedger() end)
    rows[i]=b
end
local function findRecord(db,id)
    if tab=="due" then return db.due[id] end
    for _,r in ipairs(db.history) do if r.id==id then return r end end
end
local function arm(action)
    armed=action
    G.refreshLedger()
end
copyButton=button(ledger,14,417,98,"Copy report",function()
    local db=G.data(); local r=chosen and db and findRecord(db,chosen)
    if r then
        G.export(tab=="due" and G.dueReport(chosen,r)
            or G.report(r))
    end
end)
confirmButton=button(ledger,118,417,104,"Confirm record",function() arm("confirm") end)
cancelButton=button(ledger,228,417,104,"Cancel record",function() arm("cancel") end)
deliveryButton=button(ledger,118,417,214,"Plan (partial) delivery",function()
    if chosen and perform("deliver "..chosen) then hide(ledger) end
end)
verifyButton=button(ledger,340,417,216,"I verified - apply",function()
    local db,active=G.data()
    local r=chosen and db and findRecord(db,chosen)
    local action=armed
    armed=nil
    if r and not active and tab=="history" and r.status=="uncertain" and action
        and (action=="cancel" or r.match) then
        G.command(action.." "..chosen)
    end
    G.refreshLedger()
end)
search:SetScript("OnTextChanged",function() page=1; resetSelection(); G.refreshLedger() end)

function G.refreshLedger()
    if not ledger:IsShown() then return end
    local db,active=G.data()
    if not db then return end
    enabled(reopen,active~=nil)
    local entries={}
    local query=(search:GetText() or ""):lower()
    if tab=="history" then
        for _,r in ipairs(db.history) do
            if G.report(r):lower():find(query,1,true) then
                entries[#entries+1]={id=r.id,text="#"..r.id.."  "..r.who.."  |  "..r.status.."  |  "..r.time}
            end
        end
    else
        for id,d in pairs(db.due) do
            local line="#"..id.."  "..d.who.." owes "..d.product.."x"..d.count.."  |  "..G.dueAge(d)
            if (line.." "..G.dueReport(id,d)):lower():find(query,1,true) then entries[#entries+1]={id=id,text=line} end
        end
        table.sort(entries,function(a,b) return a.id>b.id end)
    end
    local pages=math.max(1,math.ceil(#entries/6))
    page=math.min(page,pages)
    count:SetText(tab.." / "..#entries.." results   |   Page "..page.." of "..pages)
    for i,b in ipairs(rows) do
        local r=entries[(page-1)*6+i]
        b.recordID=r and r.id or nil
        if r then b:SetText((chosen==r.id and "> " or "")..r.text); b:Show() else b:Hide() end
    end
    local r=chosen and findRecord(db,chosen)
    enabled(copyButton,r~=nil)
    local canResolve=r and not active and tab=="history" and r.status=="uncertain"
    local canDeliver=r and tab=="due" and active and active.offer and active.who==r.who
    if tab=="due" then confirmButton:Hide(); cancelButton:Hide(); deliveryButton:Show()
    else deliveryButton:Hide(); confirmButton:Show(); cancelButton:Show() end
    enabled(deliveryButton,canDeliver); enabled(confirmButton,canResolve and r.match); enabled(cancelButton,canResolve)
    if not canResolve then armed=nil end
    enabled(verifyButton,armed and canResolve)
    if not r then selection:SetText("Select a record for details.")
    elseif tab=="due" then selection:SetText("#"..chosen.."  "..r.who.."\nOutstanding: "..r.product.."x"..r.count.."\nMaterials / fee: "..G.describe(r.give).."\nRecorded: "..(r.createdLabel or "unknown").." / "..G.dueAge(r))
    else selection:SetText(G.report(r)) end
    if armed=="confirm" then instruction:SetText("Check inventory and money first. Apply only if this record actually completed.")
    elseif armed=="cancel" then instruction:SetText("Verify that this trade did NOT complete before marking it cancelled.")
    elseif tab=="due" then instruction:SetText("During a trade with the same partner, plan its full or partial return. Confirm the new trade record after receipt.")
    else instruction:SetText("Acceptance or closure alone is not proof of completion. Uncertain records remain unresolved until you verify.") end
end
function G.openLedger()
    resetSelection()
    ledger:Show()
    G.refreshLedger()
end
-- Named addon-owned minimap button, with no external library dependency.
-- Only this button is moved; the minimap and Blizzard's controls are untouched.
local launcher
local defaultAngle=225
local function currentAngle(db)
    return number(db.minimapAngle) and db.minimapAngle%360 or defaultAngle
end
local function position(angle)
    if not launcher or not Minimap or (Minimap.IsForbidden and Minimap:IsForbidden()) then return end
    local w,h=Minimap:GetWidth(),Minimap:GetHeight()
    if not number(w) or not number(h) or w<=0 or h<=0 then return end
    local x,y=math.cos(math.rad(angle)),math.sin(math.rad(angle))
    local rx,ry=w/2+2,h/2+2
    local shape
    if type(GetMinimapShape)=="function" then
        local ok,value=pcall(GetMinimapShape)
        if ok and (not issecretvalue or not issecretvalue(value)) and (not canaccessvalue or canaccessvalue(value)) and type(value)=="string" then shape=value end
    end
    if shape=="SQUARE" then
        local radius=math.min(rx/math.max(math.abs(x),.000001),ry/math.max(math.abs(y),.000001))
        x,y=x*radius,y*radius
    else
        x,y=x*rx,y*ry
    end
    launcher:ClearAllPoints()
    launcher:SetPoint("CENTER",Minimap,"CENTER",x,y)
end
local function dragPosition()
    local db=G.data()
    if not db or not Minimap or (Minimap.IsForbidden and Minimap:IsForbidden()) then return end
    local mx,my=Minimap:GetCenter()
    local px,py=GetCursorPosition()
    local scale=Minimap:GetEffectiveScale()
    if not number(mx) or not number(my) or not number(px) or not number(py)
        or not number(scale) or scale<=0 then return end
    local dx,dy=px/scale-mx,py/scale-my
    if dx==0 and dy==0 then return end
    db.minimapAngle=math.deg(math.atan2(dy,dx))%360
    position(db.minimapAngle)
end
function G.ready()
    local db=G.data()
    if not db or not Minimap or (Minimap.IsForbidden and Minimap:IsForbidden()) then return end
    if not launcher then
        launcher=CreateFrame("Button","EasyTradeGuardMinimapButton",Minimap)
        launcher:SetSize(32,32)
        local level=Minimap:GetFrameLevel()
        if number(level) then launcher:SetFrameLevel(level+5) end
        launcher:RegisterForClicks("LeftButtonUp")
        launcher:RegisterForDrag("LeftButton")
        local background=launcher:CreateTexture(nil,"BACKGROUND")
        background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
        background:SetAllPoints()
        local icon=launcher:CreateTexture(nil,"ARTWORK")
        icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
        icon:SetSize(20,20)
        icon:SetPoint("CENTER",0,1)
        icon:SetTexCoord(.07,.93,.07,.93)
        local border=launcher:CreateTexture(nil,"OVERLAY")
        border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        border:SetSize(54,54)
        border:SetPoint("TOPLEFT",-1,1)
        launcher:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight","ADD")
        launcher:SetScript("OnMouseDown",function(self) self.dragged=false end)
        launcher:SetScript("OnDragStart",function(self)
            self.dragged=true
            if GameTooltip then GameTooltip:Hide() end
            self:SetScript("OnUpdate",dragPosition)
        end)
        launcher:SetScript("OnDragStop",function(self)
            dragPosition()
            self:SetScript("OnUpdate",nil)
        end)
        launcher:SetScript("OnClick",function(self)
            if self.dragged then self.dragged=false; return end
            if ledger:IsShown() then hide(ledger) else G.openLedger() end
        end)
        launcher:SetScript("OnEnter",function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self,"ANCHOR_LEFT")
            GameTooltip:AddLine("EasyTradeGuard",1,.82,0)
            GameTooltip:AddLine("Left-click: trade history and agreements",1,1,1)
            GameTooltip:AddLine("Left-drag: move minimap icon",.7,.8,.8)
            GameTooltip:Show()
        end)
        launcher:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
        launcher:SetScript("OnShow",function()
            local current=G.data()
            if current then position(currentAngle(current)) end
        end)
    end
    position(currentAngle(db))
    launcher:Show()
end

local copy=field(UIParent,0,0,530)
copy:ClearAllPoints()
copy:SetPoint("CENTER",UIParent,"CENTER",0,230)
copy:SetFrameStrata("DIALOG")
copy:SetScript("OnEscapePressed",function(self) self:ClearFocus(); self:Hide() end)
copy:Hide()
function G.export(text)
    copy:Show(); copy:SetText(text); copy:SetFocus(); copy:HighlightText()
end
