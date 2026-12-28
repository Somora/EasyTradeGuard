local _, G = ...
-- All controls are addon-owned. No secure/protected trade button is touched.
local teal, muted, orange, text = {}, {}, {}, {}
local themeNames={teal="Dark teal",classic="Classic gold",contrast="High contrast",wow="Classic WoW",class="Class colored"}
local nextTheme={teal="classic",classic="contrast",contrast="wow",wow="class",class="teal"}
local palettes={
    teal={bg={.075,.085,.10,1},edge={.25,.29,.31,1},accent={.25,.85,.77},muted={.68,.73,.76},warning={1,.72,.40},text={.94,.96,.96}},
    classic={bg={.12,.09,.06,1},edge={.56,.37,.12,1},accent={1,.78,.35},muted={.85,.75,.59},warning={1,.52,.27},text={1,.93,.76}},
    contrast={bg={.015,.025,.045,1},edge={.44,.63,.82,1},accent={.51,.83,1},muted={.82,.91,1},warning={1,.86,.35},text={1,1,1}},
    wow={bg={.075,.055,.035,1},edge={.48,.32,.16,1},accent={1,.82,.28},muted={.80,.75,.65},warning={1,.70,.32},text={1,.96,.84}},
}
local flatBackdrop={bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}
local wowBackdrop={bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tile=true,tileSize=32,edgeSize=18,
    insets={left=5,right=5,top=5,bottom=5}}
local themedPanels, themedText, themedButtons = {}, {}, {}
local theme, palette = "teal", palettes.teal
local function readable(v)
    return (not issecretvalue or not issecretvalue(v)) and (not canaccessvalue or canaccessvalue(v))
end
local function component(v)
    return readable(v) and type(v)=="number" and v>=0 and v<=1
end
local function classPalette()
    if type(UnitClass)~="function" then return palettes.teal end
    local ok,_,class=pcall(UnitClass,"player")
    if not ok or not readable(class) or type(class)~="string" then return palettes.teal end
    local c
    if C_ClassColor and type(C_ClassColor.GetClassColor)=="function" then
        local got,v=pcall(C_ClassColor.GetClassColor,class)
        if got and readable(v) and type(v)=="table" then c=v end
    end
    if not c and type(RAID_CLASS_COLORS)=="table" then c=RAID_CLASS_COLORS[class] end
    if not readable(c) or type(c)~="table" or not component(c.r) or not component(c.g) or not component(c.b) then return palettes.teal end
    local function tint(base,strength)
        return {base+c.r*strength,base+c.g*strength,base+c.b*strength,1}
    end
    return {bg=tint(.035,.085),edge=tint(.16,.58),accent=tint(.54,.46),
        muted=tint(.72,.15),warning={1,.79,.43},text={.97,.97,.97}}
end
local function colorValue(c)
    if c==teal then return palette.accent elseif c==muted then return palette.muted
    elseif c==orange then return palette.warning elseif c==text then return palette.text end
    return c
end
local function color(f,c)
    themedText[f]=c
    f:SetTextColor(unpack(colorValue(c)))
end
local function stylePanel(f)
    f:SetBackdrop(theme=="wow" and wowBackdrop or flatBackdrop)
    if theme=="wow" then
        f:SetBackdropColor(1,1,1,1); f:SetBackdropBorderColor(1,.89,.65,1)
    else
        f:SetBackdropColor(unpack(palette.bg)); f:SetBackdropBorderColor(unpack(palette.edge))
    end
end
local function styleButton(b)
    -- Native template stays intact; tint its own regions, not any host UI.
    local r,g,blue=unpack(theme=="wow" and {1,1,1} or palette.accent)
    for _,key in ipairs({"Left","Middle","Right"}) do
        local region=b[key]
        if type(region)=="table" and type(region.SetVertexColor)=="function" then
            region:SetVertexColor(r,g,blue)
        end
    end
    local normal=b.GetNormalTexture and b:GetNormalTexture()
    if normal and type(normal.SetVertexColor)=="function" then normal:SetVertexColor(r,g,blue) end
    local font=b.GetFontString and b:GetFontString()
    if font and type(font.SetTextColor)=="function" and theme~="wow" then font:SetTextColor(unpack(palette.text))
    elseif font and type(font.SetTextColor)=="function" then font:SetTextColor(1,.82,0) end
end
local function applyTheme(key)
    theme=themeNames[key] and key or "teal"
    palette=theme=="class" and classPalette() or palettes[theme]
    for _,f in ipairs(themedPanels) do stylePanel(f) end
    for f,c in pairs(themedText) do f:SetTextColor(unpack(colorValue(c))) end
    for _,b in ipairs(themedButtons) do styleButton(b) end
end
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
    themedPanels[#themedPanels+1]=f
    stylePanel(f)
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
    color(l,text)
    return l
end
local function button(f,x,y,w,text,action)
    local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    b:SetSize(w,23)
    b:SetPoint("TOPLEFT",x,-y)
    b:SetText(text)
    b:SetScript("OnClick",action)
    themedButtons[#themedButtons+1]=b
    styleButton(b)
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
local dueNotice=label(frame,14,350,268); color(dueNotice,teal); frame.dueNotice=dueNotice
local feedback=label(frame,14,368,362); color(feedback,orange)
local form, ledger, basic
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
button(frame,262,393,116,"Reset plan",function() perform("reset") end)
button(frame,12,422,366,"Advanced",function() G.openLedger() end)
local dueLink=button(frame,284,344,94,"View due",function()
    local _,t=G.data()
    if t and t.offer and not t.restricted then
        G.openLedger("due","="..t.offer.who)
    end
end)
dueLink:Hide()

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
    dueNotice:SetText(dueCount>0 and (dueCount.." outstanding agreement(s) with this partner.") or "")
    if dueCount>0 then dueLink:Show() else dueLink:Hide() end
end
function G.visible(show,allowFallback)
    if show and not requested and basic then basic:Hide() end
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
local tip=label(form,14,42,342); tip:SetText("Drop bag items into item fields (adds 1), or paste links/IDs. Edit x quantity; comma-separate items.")
local giveName=label(form,14,95,248)
local give=field(form,20,114,332)
local takeName=label(form,14,147,248)
local take=field(form,20,166,332)
local paidName=label(form,14,198,150); paidName:SetText("Gold you pay")
local paid=field(form,20,217,154)
local receiveName=label(form,194,198,155); receiveName:SetText("Gold you receive")
local received=field(form,200,217,152)
local errorLabel=label(form,14,249,342); color(errorLabel,orange)
local mode
local function dropItem(field, kind, fromClick)
    if fromClick then
        if type(GetCursorInfo)~="function" then return end
        local ok,cursorType=pcall(GetCursorInfo)
        if not ok or not readable(cursorType) or cursorType~="item" then return end
    end
    local draft=G.dropDraftItem(mode,kind,field:GetText())
    if draft then
        field:SetText(draft)
        errorLabel:SetText("Item added to draft (1). Edit quantity; Apply terms when ready.")
    else
        errorLabel:SetText("Cannot add. Check item and draft; clear a different crafting product first.")
    end
end
give:SetScript("OnReceiveDrag",function(self) dropItem(self,"give") end)
take:SetScript("OnReceiveDrag",function(self) dropItem(self,"take") end)
give:SetScript("OnMouseUp",function(self) dropItem(self,"give",true) end)
take:SetScript("OnMouseUp",function(self) dropItem(self,"take",true) end)
button(form,280,91,72,"Clear give",function() give:SetText(""); errorLabel:SetText("Give draft cleared. Terms unchanged.") end)
button(form,280,143,72,"Clear get",function() take:SetText(""); errorLabel:SetText("Get draft cleared. Terms unchanged.") end)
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
    if ledger then ledger:Hide() end
    if basic then basic:Hide() end
    form:Show()
end

-- Normal entry points open only a small settings/info panel. History,
-- order management and terms remain available by explicit navigation.
basic=panel(370,198,"CENTER",0,0,"EasyTradeGuardBasic")
local basicTitle=label(basic,14,12,318,"GameFontNormalLarge"); color(basicTitle,teal)
basicTitle:SetText("EasyTradeGuard")
button(basic,334,8,26,"X",function() hide(basic) end)
local basicInfo=label(basic,14,42,342); basicInfo:SetHeight(49)
basicInfo:SetText("Review items and gold in the panel beside the trade window. Nothing is accepted or changed automatically.")
local styleChoice,soundChoice
styleChoice=button(basic,14,95,170,"Style: Dark teal",function()
    local db,active=G.data(); if not db then return end
    db.theme=nextTheme[db.theme] or "teal"; applyTheme(db.theme)
    styleChoice:SetText("Style: "..themeNames[db.theme])
    if active then G.draw(active) end
end)
soundChoice=button(basic,190,95,166,"Sound: off",function()
    local db=G.data(); if not db then return end
    G.setChangeSound(not db.changeSound)
    soundChoice:SetText(db.changeSound and "Sound: on" or "Sound: off")
end)
local showTrade=button(basic,14,125,170,"Show current trade",function()
    if perform("show") then hide(basic) end
end)
button(basic,190,125,166,"Advanced / ledger",function() G.openLedger() end)
local basicHint=label(basic,14,161,342); color(basicHint,muted)
basicHint:SetText("Advanced: trade history, sale terms and crafting orders.")
function G.openBasic()
    if ledger then ledger:Hide() end
    basic:Show()
    local _,active=G.data()
    enabled(showTrade,active~=nil)
end

ledger=panel(650,535,"CENTER",0,0,"EasyTradeGuardLedger")
local ledgerTitle=label(ledger,14,12,335,"GameFontNormalLarge"); color(ledgerTitle,teal)
ledgerTitle:SetText("EasyTradeGuard / Local ledger")
button(ledger,500,8,108,"Basic",function() G.openBasic() end)
button(ledger,614,8,26,"X",function() hide(ledger) end)
local tab, page, chosen, armed = "history",1,nil,nil
local search=field(ledger,20,79,310)
local searchLabel=label(ledger,14,62,320); searchLabel:SetText("Search partner, status, item ID or record number")
local itemFilterLabel=label(ledger,340,62,152); itemFilterLabel:SetText("Product ID / name")
local itemFilter=field(ledger,345,79,150)
local ageLabels={all="Any age",recent="< 24 hours",day="24h or older",week="7d or older",unknown="Unknown age"}
local ageNext={all="recent",recent="day",day="week",week="unknown",unknown="all"}
local age="all"
local ageButton
local rows={}
local count=label(ledger,14,111,420); color(count,muted)
local selection=label(ledger,14,296,622); selection:SetHeight(86)
local instruction=label(ledger,14,384,622); color(instruction,orange); instruction:SetHeight(38)
local noteLabel=label(ledger,14,426,622)
noteLabel:SetText("Private note (optional; not included in copied reports)")
local note=field(ledger,20,446,398); note:SetMaxLetters(240)
local noteSave, noteClear, noteStatus
local copyButton, confirmButton, cancelButton, deliveryButton, verifyButton
local function resetSelection() chosen=nil; armed=nil; note:SetText("") end
local function switch(which)
    tab=which; page=1; resetSelection(); age="all"
    search:SetText(""); itemFilter:SetText(""); G.refreshLedger()
end
ageButton=button(ledger,506,79,130,"Any age",function()
    age=ageNext[age] or "all"; page=1; resetSelection(); G.refreshLedger()
end)
button(ledger,14,30,120,"History",function() switch("history") end)
button(ledger,142,30,120,"Outstanding",function() switch("due") end)
local reopen=button(ledger,270,30,120,"Show trade",function() if perform("show") then hide(ledger) end end)
local saleTerms=button(ledger,398,30,112,"Sale terms",function() G.openTerms("sale") end)
local craftTerms=button(ledger,518,30,118,"Craft agreement",function() G.openTerms("craft") end)
button(ledger,438,110,92,"Previous",function() if page>1 then page=page-1; resetSelection(); G.refreshLedger() end end)
button(ledger,539,110,97,"Next",function() page=page+1; resetSelection(); G.refreshLedger() end)
for i=1,6 do
    local b=button(ledger,14,140+(i-1)*25,622,"",function() end)
    b:SetScript("OnClick",function()
        chosen=b.recordID; armed=nil; note:SetText(""); noteStatus:SetText("")
        local db=G.data()
        local d=tab=="due" and db and db.due[chosen]
        if d and type(d.note)=="string" then note:SetText(d.note) end
        G.refreshLedger()
    end)
    local font=b.GetFontString and b:GetFontString()
    if font and type(font.SetMaxLines)=="function" then font:SetMaxLines(1) end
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
copyButton=button(ledger,14,502,98,"Copy report",function()
    local db=G.data(); local r=chosen and db and findRecord(db,chosen)
    if r then
        G.export(tab=="due" and G.dueReport(chosen,r)
            or G.report(r))
    end
end)
confirmButton=button(ledger,118,502,104,"Confirm record",function() arm("confirm") end)
cancelButton=button(ledger,228,502,104,"Cancel record",function() arm("cancel") end)
deliveryButton=button(ledger,118,502,214,"Plan (partial) delivery",function()
    if chosen and perform("deliver "..chosen) then hide(ledger) end
end)
verifyButton=button(ledger,340,502,296,"I verified - apply",function()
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
noteStatus=label(ledger,14,474,620); color(noteStatus,orange)
local function saveNote(value)
    local db=G.data()
    if not db or tab~="due" or not chosen or not db.due[chosen] then return end
    local ok=pcall(G.saveDueNote,db,chosen,value)
    if ok then note:SetText(db.due[chosen].note or "") end
    noteStatus:SetText(ok and "Private note saved." or "Invalid note. Use plain text, up to 240 bytes.")
end
noteSave=button(ledger,428,446,99,"Save note",function() saveNote(note:GetText()) end)
noteClear=button(ledger,535,446,101,"Clear note",function() saveNote("") end)
search:SetScript("OnTextChanged",function() page=1; resetSelection(); noteStatus:SetText(""); G.refreshLedger() end)
itemFilter:SetScript("OnTextChanged",function() page=1; resetSelection(); noteStatus:SetText(""); G.refreshLedger() end)

local function shown(o, visible)
    if visible then o:Show() else o:Hide() end
end

function G.refreshLedger()
    local db,active=G.data()
    if not db then return end
    enabled(showTrade,active~=nil)
    if not ledger:IsShown() then return end
    enabled(reopen,active~=nil)
    enabled(saleTerms,active~=nil); enabled(craftTerms,active~=nil)
    local entries={}
    local query=(search:GetText() or ""):lower()
    local dueTab=tab=="due"
    searchLabel:SetText(dueTab and "Partner (prefix = for exact Name-Realm) or #ID" or
        "Search partner, status, item ID or record number")
    shown(itemFilterLabel,dueTab); shown(itemFilter,dueTab); shown(ageButton,dueTab)
    ageButton:SetText(ageLabels[age])
    if tab=="history" then
        for _,r in ipairs(db.history) do
            if G.report(r):lower():find(query,1,true) then
                entries[#entries+1]={id=r.id,text="#"..r.id.."  "..r.who.."  |  "..r.status.."  |  "..r.time}
            end
        end
    else
        for id,d in pairs(db.due) do
            local product=G.itemName(d.product) or ("Item #"..d.product)
            local line="#"..id.."  "..d.who.." owes "..product.." x"..d.count.."  |  "..G.dueAge(d)
            if G.matchesDue(id,d,query,itemFilter:GetText() or "",age) then entries[#entries+1]={id=id,text=line} end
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
    local showNote=dueTab and r~=nil
    for _,o in ipairs({noteLabel,note,noteSave,noteClear,noteStatus}) do shown(o,showNote) end
    enabled(noteSave,showNote); enabled(noteClear,showNote)
    if not showNote then note:SetText(""); noteStatus:SetText("") end
    local canResolve=r and not active and tab=="history" and r.status=="uncertain"
    local canDeliver=r and tab=="due" and active and active.offer and active.who==r.who
    if tab=="due" then confirmButton:Hide(); cancelButton:Hide(); deliveryButton:Show()
    else deliveryButton:Hide(); confirmButton:Show(); cancelButton:Show() end
    shown(verifyButton,not dueTab)
    enabled(deliveryButton,canDeliver); enabled(confirmButton,canResolve and r.match); enabled(cancelButton,canResolve)
    if not canResolve then armed=nil end
    enabled(verifyButton,armed and canResolve)
    if not r then selection:SetText("Select a record for details.")
    elseif tab=="due" then selection:SetText("#"..chosen.."  "..r.who.."\nOutstanding: "..(G.itemName(r.product) or ("Item #"..r.product)).." (ID "..r.product..") x"..r.count.."\nMaterials / fee: "..G.describe(r.give).."\nRecorded: "..(r.createdLabel or "unknown").." / "..G.dueAge(r))
    else selection:SetText(G.report(r)) end
    if armed=="confirm" then instruction:SetText("Check inventory and money first. Apply only if this record actually completed.")
    elseif armed=="cancel" then instruction:SetText("Verify that this trade did NOT complete before marking it cancelled.")
    elseif tab=="due" then instruction:SetText("During a trade with the same partner, plan its full or partial return. Confirm the new trade record after receipt.")
    else instruction:SetText("Acceptance or closure alone is not proof of completion. Uncertain records remain unresolved until you verify.") end
end
function G.openLedger(which,partner)
    basic:Hide()
    resetSelection()
    ledger:Show()
    if which then
        switch(which)
        if partner then search:SetText(partner) end
    end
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
    if db then
        applyTheme(db.theme)
        styleChoice:SetText("Style: "..themeNames[db.theme])
        soundChoice:SetText(db.changeSound and "Sound: on" or "Sound: off")
    end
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
            if ledger:IsShown() then hide(ledger)
            elseif basic:IsShown() then hide(basic)
            else G.openBasic() end
        end)
        launcher:SetScript("OnEnter",function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self,"ANCHOR_LEFT")
            GameTooltip:AddLine("EasyTradeGuard",1,.82,0)
            GameTooltip:AddLine("Left-click: settings / advanced trade ledger",1,1,1)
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
