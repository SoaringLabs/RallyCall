-- lua5.1 tests/run.lua [path to installed addon]
local root=(arg[1] or ".").."/"
local R={}
local function loadPart(name) assert(loadfile(root..name..".lua"))("RallyCall",R) end
function GetLocale() return "zhCN" end
loadPart("SoaringUI")
assert(R.SoaringUI and R.SoaringUI.version=="1.2.0" and R.DS == R.SoaringUI, "RallyCall must use the embedded SoaringUI runtime")
loadPart("Model")
local function row(key,n,max,age)
    return {key=key,n=n,activity={max=max},created=-age,comment="任务"}
end
do
    local team = row("raid", 19, 20, 1)
    for tanks=0,3 do
        for healers=0,5 do
            team.roles={TANK=tanks,HEALER=healers}
            for t=0,2 do
                for h=0,4 do
                    local expected=(tanks==t or t==2 and tanks>2) and (healers==h or h==4 and healers>4)
                    assert((#R.visible({team},nil,"latest",{TANK=t,HEALER=h})==1)==expected)
                end
            end
        end
    end
    team.roles={TANK=0}
    local visible,stats=R.visible({team},nil,"latest",{HEALER=0})
    assert(#visible==0 and stats.unknown==1)
    assert(#R.visible({team},nil,"latest",{TANK=0})==1)
end
local rows={row("unknown",4,nil,1),row("solo",1,5,3),row("full",5,5,2),row("four",4,5,10),
    row("three",3,5,3),row("old",3,5,4)}
local function keys(visible)
    local ids={}
    for _,r in ipairs(visible) do ids[#ids+1]=r.key end
    return table.concat(ids," ")
end
assert(keys(R.visible(rows,nil,"latest"))=="unknown full three old four solo")
assert(keys(R.visible(rows,nil,"desc"))=="full unknown four three old solo")
assert(keys(R.visible(rows,nil,"asc"))=="three old unknown four full solo")
assert(keys(R.visible(rows,rows[3],"asc"))=="full three old unknown four solo")
assert(rows[3].pinned)
local over=row("over",6,5,1)
local gone=row("gone",5,5,2)
gone.gone=true
assert(keys(R.visible({gone,over},nil,"latest"))=="over")
print("PASS newest, both member orders, pinned and single listings")

do
    local function team(key,tank,heal)
        local r=row(key,3,5,1)
        r.roles={TANK=tank,HEALER=heal}
        return r
    end
    local partial,missing=team("partial",0,nil),team("unknown",nil,1)
    local own,match=team("own",1,0),team("match",0,2)
    local candidates={own,match,partial,missing,team("other",1,1),match,rows[3]}
    local result,stats=R.visible(candidates,own,"latest",{TANK="none",HEALER="has"})
    assert(keys(result)=="own match" and stats.total==5 and stats.matched==1 and stats.unknown==3)
    result,stats=R.visible({partial,missing},nil,"latest",{TANK="none"})
    assert(keys(result)=="partial" and stats.unknown==1)
    for _,tank in ipairs({0,1}) do
        for _,heal in ipairs({0,2}) do
            local choices={TANK=tank==0 and "none" or "has",HEALER=heal==0 and "none" or "has"}
            assert(keys(R.visible({team("yes",tank,heal),team("no",1-tank,heal),
                team("other",tank,2-heal)},nil,"latest",choices))=="yes")
        end
    end
    print("PASS all role combinations, partial counts, pinned, duplicate and full teams")
end

do
    local function solo(key,class,age,roles)
        local r=row(key,1,5,age)
        r.class,r.roles=class,roles
        return r
    end
    local me=solo("me","PRIEST",100,{HEALER=1})
    local bear=solo("bear","DRUID",3,{TANK=1,HEALER=1})
    local mage=solo("mage","MAGE",1,{DAMAGER=1})
    local other=solo("other","PRIEST",5,{HEALER=1})
    me.own=true
    local pool={rows[1],bear,me,mage,mage,other}
    local visible,stats,counts=R.players(pool,me,{DRUID=true,MAGE=true},{HEALER=true,DAMAGER=true})
    assert(keys(visible)=="me mage bear" and stats.total==3 and stats.matched==2)
    assert(counts.HEALER==1 and counts.TANK==1 and counts.PRIEST==1 and counts.MAGE==1)
    visible,stats,counts=R.players(pool,me,{MAGE=true},{TANK=true})
    assert(keys(visible)=="me" and stats.matched==0)
    assert(counts.DRUID==1 and not counts.MAGE and counts.DAMAGER==1 and not counts.TANK)
    print("PASS player ordering, duplicates, pinned exception, class and role counts")
end

local now,timers,requests,frames=0,{},{},{}
function GetTime() return now end
C_Timer={After=function(dt,fn) timers[#timers+1]={at=now+dt,fn=fn} end}
local function advance(dt)
    now=now+dt
    for i=#timers,1,-1 do
        if timers[i].at<=now then table.remove(timers,i).fn() end
    end
    if R.panel:IsShown() then R.panel.OnUpdate(R.panel,dt) end
end
local function animate(dt)
    for _,f in ipairs(frames) do
        if f~=R.panel and f.OnUpdate and f:IsShown() then f:OnUpdate(dt) end
    end
end
local methods={}
function methods:SetValue(v) self.value=v; if self.OnValueChanged then self:OnValueChanged(v) end end
function methods:IsMouseOver() return self.over end
function methods:SetClipsChildren(v) self.clipsChildren=v end
function methods:SetScale(v) self.scale=v end
function methods:GetScale() return self.scale or 1 end
function methods:GetAlpha() return self.alpha or 1 end
function methods:SetAlpha(v) assert(v>=0 and v<=1);self.alpha=v end
function methods:HookScript(k,hook)
    local old=self[k]
    self[k]=function(...) if old then old(...) end; hook(...) end
end
for word in ([[SetPoint ClearAllPoints SetAllPoints SetSize SetWidth SetFrameStrata
    SetOrientation SetMinMaxValues SetValueStep SetObeyStepOnDrag SetThumbTexture SetClampedToScreen SetMovable SetColorTexture SetJustifyH SetJustifyV SetTexture SetTexCoord SetWordWrap SetFont SetFontObject
    SetShadowColor SetShadowOffset SetTextColor SetSpacing SetMaxLines SetEnabled EnableMouse EnableMouseWheel RegisterForDrag RegisterForClicks
    SetMultiLine SetMaxBytes SetFocus SetAutoFocus SetMaxLetters ClearFocus SetNormalTexture SetHighlightTexture SetScrollChild
    AddLine SetOwner SetText StartMoving StopMovingOrSizing]]):gmatch("%S+") do
    methods[word]=function() end
end
function methods:RegisterEvent(event)
    self.events=self.events or {}
    self.events[event]=true
end
function methods:UnregisterEvent(event)
    if self.events then self.events[event]=nil end
end
function methods:SetMovable(value) self.movable=value end
function methods:SetClampedToScreen(value) self.clamped=value end
function methods:RegisterForDrag(button) self.dragButton=button end
function methods:StartMoving() self.moving=true end
function methods:StopMovingOrSizing() self.moving=false end
function methods:SetPropagateKeyboardInput(value) self.propagate=value end
function methods:EnableMouse(enabled) self.mouseEnabled=enabled end
function methods:SetTextColor(r,g,b) self.textColor=table.concat({r,g,b},",") end
function methods:SetText(v)
    local previous=self.text or ""
    self.text=v
    -- The first open must also work when an unchanged empty edit emits no event.
    if self.OnTextChanged and not (self.multiLine and previous=="" and v=="") then self:OnTextChanged() end
end
function methods:GetText() return self.text end
function methods:SetMultiLine(value) self.multiLine=value end
function methods:SetMaxLetters(value) self.maxLetters=value end
function methods:SetMaxBytes(value) self.maxBytes=value end
function methods:SetScript(k,f) self[k]=f end
function methods:GetScript(k) return self[k] end
function methods:SetFrameStrata(strata) self.strata=strata end
function methods:GetFrameStrata()
    return self.strata or (self.parent and self.parent:GetFrameStrata()) or "MEDIUM"
end
function methods:SetFrameLevel(level) self.level=level end
function methods:GetFrameLevel()
    return self.level or (self.parent and self.parent:GetFrameLevel()+1) or 0
end
function methods:SetJustifyH(align) self.align=align end
function methods:SetJustifyV(align) self.valign=align end
function methods:SetFont(_,size) self.fontSize=size end
function methods:SetColorTexture(r,g,b,a) self.fill=table.concat({r,g,b,a},",") end
function CreateColor(...) return {...} end
function methods:SetGradient(dir,left,right) self.gradient={dir,left,right} end
function methods:SetPoint(...) self.point={...} end
function methods:ClearAllPoints() self.point=nil end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:GetWidth() return self.w or 160 end
function methods:GetStringWidth() return #(self.text or "")*5 end
function methods:SetWordWrap(value) self.wrap=value end
function methods:IsTruncated() return self.truncated==true end
function methods:SetMaxLines(value) self.maxLines=value end
function methods:GetLineHeight() return self.lineHeight or self.fontSize end
function methods:GetStringHeight() return 15 end
function methods:GetEffectiveScale() return 1 end
function methods:GetLeft() return self.left or 10 end
function methods:GetRight() return self:GetLeft()+self:GetWidth() end
function methods:GetTop() return self.top or 500 end
function methods:GetBottom() return self:GetTop()-self:GetHeight() end
function methods:GetParent() return self.parent end
function methods:SetParent(p) self.parent=p end
function methods:SetThickness(v) assert(v>0); self.thickness=v end
function methods:SetStartPoint(...) self.startPoint={...} end
function methods:SetEndPoint(...) self.endPoint={...} end
function methods:SetDesaturated(v) self.desaturated=v end
function methods:SetAtlas(atlas) self.atlas=atlas end
function methods:SetRotation(angle) self.rotation=angle end
function methods:SetVertexColor(r,g,b,a) self.tint={r,g,b,a} end
function methods:SetTexCoord(...) self.coords={...} end
function methods:SetTexture(path) self.texture=path end
function methods:SetHeight(h) self.h=h end
function methods:GetHeight() return self.h or 432 end
function methods:IsOwned() return false end
function methods:SetVerticalScroll(v) self.scroll=v end
function methods:GetVerticalScroll() return self.scroll or 0 end
function methods:Hide() self.shown=false;if self.OnHide then self:OnHide() end end
function methods:Show()
    -- Reversing an exit animation does not fire OnShow for a visible frame.
    if self.shown then return end
    self.shown=true
    if self.OnShow then self:OnShow() end
end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:IsShown() return self.shown end
function CreateFrame(kind,name,parent)
    local o=setmetatable({kind=kind,parent=parent,name=name},{__index=methods})
    frames[#frames+1]=o
    return o
end
function methods:CreateLine() return CreateFrame("Line",nil,self) end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:CreateFontString() return CreateFrame("Font",nil,self) end
UISpecialFrames,SlashCmdList,RAID_CLASS_COLORS,LOCALIZED_CLASS_NAMES_MALE={},{},{},{MAGE="法师",DRUID="德鲁伊",PRIEST="牧师"}
Minimap,UIParent,GameTooltip=CreateFrame(),CreateFrame(),CreateFrame()
UIParent:SetSize(1440,900)
local displayHeight=2160
function GetPhysicalScreenSize() return displayHeight*16/9,displayHeight end
function methods:GetUnboundedStringWidth() return self.naturalWidth or self:GetStringWidth() end
RAID_CLASS_COLORS.MAGE={colorStr="ff69ccf0"}
RAID_CLASS_COLORS.DRUID={colorStr="ffff7d0a"}
RAID_CLASS_COLORS.PRIEST={colorStr="ffffffff"}
local addonVersion
for line in io.lines(root.."RallyCall.toc") do
    addonVersion = line:match("^## Version: (.+)$") or addonVersion
end
C_AddOns={GetAddOnMetadata=function(name, field)
    assert(name=="RallyCall" and field=="Version")
    return addonVersion
end}
CLASS_ICON_TCOORDS={DRUID={.75,1,0,.25}}
LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE=1,2
local active
function IsInGroup() return active~=nil end
function UnitLevel() return 60 end
function GetCVarBool() return false end
function InCombatLockdown() return false end
function IsInRaid() return false end
function GetNumGroupMembers() return 1 end
function UnitGUID() return "Player-1" end
function UnitName() return "我" end
function UnitClass() return "法师","MAGE" end
function UnitGroupRolesAssigned() return "DAMAGER" end
local target
ChatFrameUtil={SendTell=function(name) target=name end}
local result=812
local info={leaderName="大橘-一区",numMembers=4,partyGUID="team1",age=41,comment="来T，任务",isDelisted=false}
C_LFGList={
    GetAvailableActivities=function(cat) return cat==2 and {812,797,800} or {838} end,
    GetActivityInfoTable=function(id) return {categoryID=id==838 and 114 or 2,
        mapID=123,difficultyID=9,redirectedDifficultyID=9,fullName=id==812 and "黑石塔下层" or "副本"..id,
        maxNumPlayers=id==838 and 40 or 5,minLevelSuggestion=id==838 and 60 or 10,maxLevelSuggestion=id==800 and 30 or 60} end,
    Search=function(cat,_,_,_,_,_,ids)
        assert(#ids==1)
        requests[#requests+1]=ids[1]
    end,
    GetSearchResults=function() return 1,{11} end,
    GetSearchResultInfo=function() info.activityIDs={result}; return info end,
    GetSearchResultPlayerInfo=function(_,i) return {classFilename="MAGE",assignedRole="DAMAGER",level=60,isLeader=i==1} end,
    GetSearchResultMemberCounts=function() return {TANK=0,HEALER=0,DAMAGER=4} end,
    GetActiveEntryInfo=function() return active end,
    HasActiveEntryInfo=function() return active~=nil end,
}
-- Load UI modules in the same order as the game, including the shared design system.
for line in io.lines(root.."RallyCall.toc") do
    local name=line:match("^([%w_/]+)%.lua%s*$")
    if name and name~="Model" and name~="SoaringUI" then loadPart(name) end
end
local function hasText(fragment)
    for _,widget in ipairs(frames) do
        if type(widget.text)=="string" and widget.text:find(fragment,1,true) then return true end
    end
    return false
end
-- Mock widgets default to visible until explicitly hidden. Ignore labels
-- retained under a hidden parent or in another window.
local function showsLabel(container, label)
    for _, widget in ipairs(frames) do
        if widget.text == label then
            local node = widget
            while node and node.shown ~= false do
                if node == container then return true end
                node = node.parent
            end
        end
    end
    return false
end
local function resultAction(label)
    for _,w in ipairs(frames) do
        if w.caption and w.caption.text==label and showsLabel(w,label) and showsLabel(R.panel,label) then return w end
    end
    error("missing result action: "..label)
end
local function checkArtwork()
    for _,w in ipairs(frames) do
        local value=(w.text or "").." "..(w.texture or "")
        for _,asset in ipairs({"common-dropdown-a-button","UI-CheckBox-Check","INV_Misc_Horn_01"}) do
            assert(not value:find(asset,1,true),"unexpected stock control artwork: "..asset)
        end
        assert(w.text~="×","draw close and clear icons independently of the font")
    end
end

-- Exercise SoaringUI feedback through the single hit target for rows and roles.
local function checkRowCheckbox(row)
    local box=assert(row.checkBox, "row needs a SoaringUI checkbox")
    local mark,rail=box.mark,box.rail
    assert(not box:GetValue() and box.mouseEnabled==false)
    assert(mark._lines and #mark._lines==2 and not mark.mask)
    assert(rail.w==14 and rail.h==14 and mark:GetAlpha()==0)
    mark:Show(); rail:Show() -- Mock frames start hidden.
    row:OnEnter()
    animate(.2)
    assert(rail.bg.fill==table.concat({R.DS.rgba("bgControl")},","))
    row:OnMouseDown("LeftButton")
    animate(.04)
    assert(rail:GetScale()<1)
    row:OnMouseUp("LeftButton")
    row:OnClick()
    animate(.04)
    local partial=mark:GetAlpha()
    assert(box:GetValue() and partial>0 and partial<1)
    row:OnClick()
    assert(not box:GetValue() and mark:GetAlpha()==partial)
    animate(.2)
    assert(mark:GetAlpha()==0 and not mark.OnUpdate and rail:GetScale()==1)
    row:OnClick()
    animate(.2)
    assert(mark:GetAlpha()==1 and not mark.OnUpdate)
    assert(rail.border.top.fill==table.concat({R.DS.rgba("accent")},","))
    row:OnLeave()
    animate(.2)
    assert(rail.border.top.fill==table.concat({R.DS.rgba("segmentRim")},","))
    row:OnClick()
    animate(.2)
    assert(not box:GetValue() and mark:GetAlpha()==0)
    R.DS.setReducedMotion(true)
    row:OnClick()
    assert(box:GetValue() and mark:GetAlpha()==1 and not mark.OnUpdate)
    row:OnClick()
    assert(not box:GetValue() and mark:GetAlpha()==0 and not mark.OnUpdate)
    R.DS.setReducedMotion(false)
end

-- Fallback must not mask a missing translation or a mismatched format string.
for locale,strings in pairs(R.LOCALE) do
    for key,value in pairs(strings) do
        if key:find("BLOCK",1,true) or key:match("^INTRO") or key:match("^SETTINGS") or key:match("^REALS_") then
            local other=assert(R.LOCALE[locale=="zhCN" and "enUS" or "zhCN"][key],key)
            local function placeholders(text)
                local out={}
                for spec in text:gmatch("%%[sd]") do out[#out+1]=spec end
                return table.concat(out)
            end
            assert(value~="" and placeholders(value)==placeholders(other),key)
        end
    end
end
-- Both languages must describe the same blocks, including array lengths.
do
    local function compare(a,b)
        assert(type(a)==type(b))
        if type(a)=="string" then
            assert(a:find("%S") and b:find("%S"))
        else
            for k,v in pairs(a) do compare(v,b[k]) end
            for k in pairs(b) do assert(a[k]) end
        end
    end
    local data=R.LOCALE.enUS.UPDATE_CONTENT
    compare(data,R.LOCALE.zhCN.UPDATE_CONTENT)
    for _,key in ipairs({"headline","lead","hint","section"}) do
        assert(not data[key] or type(data[key])=="string",key)
    end
    for _,step in ipairs(data.steps or {}) do assert(type(step)=="string") end
    assert(data.headline or data.lead or data.hint or #(data.steps or {})+#(data.changes or {})>0)
    if data.example then
        assert(type(data.example.context)=="string" and type(data.example.primary)=="string")
        assert(not data.example.secondary or type(data.example.secondary)=="string")
    end
    for _,row in ipairs(data.changes or {}) do
        assert(#row==2 and type(row[1])=="string" and type(row[2])=="string")
    end
end

local function checkUpdateNotice(notice,addon)
    addon=addon or R
    local data=addon.L("UPDATE_CONTENT")
    local labels,buttons,art,pips,view={},0,{},{},nil
    local function plain(text)
        return (text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))
    end
    for _,widget in ipairs(frames) do
        local parent=widget.parent
        while parent and parent~=notice do parent=parent.parent end
        if parent then
            if widget.text then labels[plain(widget.text)]=widget end
            if widget.texture then art[widget.texture]=widget end
            if widget.kind=="Button" then buttons=buttons+1 end
            if widget.kind=="ScrollFrame" then view=widget end
            if widget.w==3 and widget.h==3 then pips[#pips+1]=widget end
        end
    end
    local function label(value) return assert(labels[plain(value)],value) end
    local ok=label(addon.L("UPDATE_OK")).parent
    local dialog=ok.parent
    assert(dialog.parent==notice and dialog.w==464 and dialog.point[1]=="CENTER")
    assert(view.parent==dialog)
    for _,text in pairs(labels) do
        assert(text.parent~=dialog,"notice footer should only contain the confirmation button")
    end
    label("v"..addon.updateVersion.." "..addon.L("UPDATE_NOTICE"))
    assert(ok.w==84 and ok.h==28 and buttons==2)
    assert(ok.point[4]+ok.w==dialog.w-17 and -ok.point[5]+ok.h==dialog.h-11)
    local valley=art["Interface\\AddOns\\RallyCall\\RallyValley.blp"]
    assert(art[R.DS.media.logo] and (not valley)==(not data.headline))
    if valley then
        assert(valley.w==224 and valley.h==82 and valley.coords[1]==0.36 and valley.coords[4]==0.64)
        label(data.headline)
    end
    if data.lead then label(data.lead) end
    if data.example then
        local ex=data.example
        local chip=label(ex.primary).parent
        assert(not chip.mouseEnabled and not chip.OnClick and not chip.OnMouseDown)
        assert(chip.parent.w==430 and chip.parent.h==36)
        label(ex.context)
        if ex.secondary then
            local secondary=label(ex.secondary).parent
            assert(secondary.point[2]==chip and not secondary.mouseEnabled)
        end
    end
    for _,step in ipairs(data.steps or {}) do label(step) end
    local function assertMarker(marker,text,gap)
        local point=marker.point
        assert(point[1]=="RIGHT" and point[2]==text and point[3]=="TOPLEFT")
        assert(point[4]==-gap and point[5]==-text:GetLineHeight()/2)
    end
    local gear=art[R.DS.media.gearSix]
    assert((not gear)==(not data.hint))
    if gear then assertMarker(gear.parent,label(data.hint),7) end
    assert(#pips==#(data.changes or {}))
    if data.section and #pips>0 then label(data.section) end
    for i,pip in ipairs(pips) do
        local title=pip.point[2]
        assert(plain(title.text)==plain(data.changes[i][1]))
        assertMarker(pip,title,8)
        label(data.changes[i][2])
    end
    local header=label(addon.L("RALLYCALL")).parent
    assert(header.parent==dialog and header.mouseEnabled and header.dragButton=="LeftButton")
    assert(dialog.movable and dialog.clamped)
    header:OnDragStart()
    assert(dialog.moving and not addon.panel.moving)
    dialog:SetPoint("TOPLEFT",UIParent,"TOPLEFT",45,-60)
    header:OnDragStop()
    assert(not dialog.moving)
    return dialog,view,header,label
end
local events=frames[#frames]
local function fire(...) events:OnEvent(...) end
-- Dispatch outside clicks through the same listener as the game.
local function mouseDown()
    for _,frame in ipairs(frames) do
        if frame.events and frame.events.GLOBAL_MOUSE_DOWN then
            frame:OnEvent("GLOBAL_MOUSE_DOWN")
        end
    end
end
local function checkAboutLinks()
    local repository="github.com/SoaringLabs/RallyCall"
    local source,issues,field
    for _,w in ipairs(frames) do
        if w.caption and w.caption.text==repository then source=w end
        if w.caption and w.caption.text=="GitHub Issues" then issues=w end
    end
    assert(source and issues and source.OnClick and issues.OnClick,"expected two copyable About links")
    local page=source.parent
    local drawer=page.parent
    for _,w in ipairs(frames) do
        if w.parent==page and w.edit then field=w end
    end
    assert(page:IsShown() and field and not field:IsShown())
    local edit=field.edit
    function edit:SetFocus()
        if not self.focused then self.focused=true; self:OnEditFocusGained() end
    end
    function edit:ClearFocus()
        if self.focused then self.focused=false; self:OnEditFocusLost() end
    end
    function edit:HighlightText() self.selected=self.text end
    local tip=R.DS.getTooltip()
    drawer.over=true
    for _,link in ipairs({source,issues}) do
        local url="https://"..repository..(link==issues and "/issues" or "")
        local normal=link.caption.textColor
        assert(not link.icon:IsShown())
        link:OnEnter()
        assert(link.caption.textColor~=normal and link.icon:IsShown() and not tip:IsShown())
        link:OnLeave()
        assert(link.caption.textColor==normal and not link.icon:IsShown())
        link:OnEnter()
        mouseDown()
        link:OnClick()
        assert(not link.icon:IsShown() and field:IsShown() and edit.focused and edit.selected==url)
        assert(link.h==28 and field.point[3]==link.point[3]-(link.h-field.h)/2)
        assert(field.w-16>=edit:GetStringWidth())
        assert(not tip:IsShown(),"selecting an About link should not show a tooltip")
        field.over=true
        mouseDown()
        edit.selected=nil
        field:OnMouseUp()
        assert(field:IsShown() and edit.selected==url)
        field.over=false
        edit.text,edit.selected="pasted",nil
        edit:OnTextChanged(true)
        assert(edit.text==url and edit.selected==url)
    end
    mouseDown()
    assert(not field:IsShown() and not edit.focused and drawer:IsShown())
    assert(not field.events.GLOBAL_MOUSE_DOWN and source.caption.text==repository and issues.caption.text=="GitHub Issues")
    source:OnClick()
    edit:OnEscapePressed()
    assert(not field:IsShown() and page:IsShown() and drawer:IsShown())
    issues:OnClick()
    edit:OnEnterPressed()
    assert(not field:IsShown() and not edit.focused)
    source:OnClick()
    page:Hide()
    page:Show()
    assert(not field:IsShown() and not edit.focused)
    drawer.over=nil
    print("PASS About links, full selection without a tooltip, input protection and focus cleanup")
    return page
end
local done="LFG_LIST_SEARCH_RESULTS_RECEIVED"
if arg[2]=="preview" or arg[2]=="release" then
    RallyCallDB={devLocale="enUS",apiPreview="enUS"}
end
do
    local original, hints = print, 0
    print=function(msg) if msg:find("/rally",1,true) then hints=hints+1 end end
    local firstLogin = RallyCallDB == nil
    fire("ADDON_LOADED","SomeOtherAddon")
    assert(not R.db and not R.startupNotice)
    fire("ADDON_LOADED","RallyCall")
    assert(R.updateVersion==addonVersion:gsub("%-dev$",""))
    assert(R.db.lastUpdateVersion==(firstLogin and R.updateVersion or nil))
    assert(not R.panel:IsShown() and R.buildPanel and #requests==0)
    assert(not R.startupNotice)
    fire("PLAYER_LOGIN")
    print=original
    assert(hints==(firstLogin and 1 or 0))
    assert(R.db.showIntro==true and R.db.directIntro==false and R.introduction()=="")
    fire("PLAYER_ENTERING_WORLD",true,false)
    animate(.2)
    assert(not R.startupNotice and not R.panel:IsShown() and R.buildPanel)
    fire("LOADING_SCREEN_DISABLED")
    if firstLogin then
        assert(not R.startupNotice)
    else
        assert(R.startupNotice and not R.db.lastUpdateVersion)
    end
end
if arg[2]~="perf" then
    local start=now
    local api=C_LFGList
    local results,get=api.GetSearchResults,api.GetSearchResultInfo
    local ids={11}
    local row={leaderName="苍穹 战斧",numMembers=36,isDelisted=false,partyGUID="raid",
        activityIDs={838},comment="|Kt42|k",leaderGUID="Player-1"}
    api.GetSearchResults=function() return #ids,ids end
    api.GetSearchResultInfo=function(id)
        if id==11 then return row end
        return {leaderName=row.leaderName,numMembers=4,isDelisted=false,partyGUID="other",activityIDs={812}}
    end
    local popup=CreateFrame("Frame",nil,UIParent)
    StaticPopup1=popup
    popup.which="PARTY_INVITE"
    INVITATION="%s邀请你加入队伍"
    popup.Text=popup:CreateFontString()
    popup.Text:SetText(INVITATION:format(row.leaderName))
    popup:SetSize(324,96)
    popup:Show()
    local function receive(name,guid,roles)
        fire("PARTY_INVITE_REQUEST",name or row.leaderName,false,false,roles or false,false,false,false,guid or "Player-1")
    end
    local function request(name,guid,roles)
        receive(name,guid,roles)
        advance(0)
        for _,f in ipairs(frames) do if f.Present and f:IsShown() then return f end end
    end
    assert(not request())
    fire(done)
    assert(not request("苍穹") and not request(nil,"Player-2"))
    row.leaderGUID=nil
    ids[2]=12
    assert(not request())
    -- A later duplicate without a GUID cannot override an explicit mismatch.
    local originalInfo=api.GetSearchResultInfo
    api.GetSearchResultInfo=function(id)
        if id==11 then return row end
        return {leaderName=row.leaderName,leaderGUID="Player-2",numMembers=4,
            isDelisted=false,partyGUID=row.partyGUID,activityIDs={812}}
    end
    ids[1],ids[2]=12,11
    assert(not request(),"conflicting first leader GUID")
    ids[1],ids[2]=11,12
    assert(not request(),"conflicting last leader GUID")
    api.GetSearchResultInfo=originalInfo
    ids[2]=nil
    row.numMembers=1
    assert(not request())
    row.numMembers=36
    local card=assert(request())
    local header
    for _,f in ipairs(frames) do
        if f.parent==card and showsLabel(f,R.activityName(838,"副本838")) then header=f end
    end
    assert(header)
    local function checkSize(n,cap)
        assert(showsLabel(header,tostring(n)) and showsLabel(header,"/")==(cap~=nil))
        assert(showsLabel(header,cap and tostring(cap) or R.L("PLAYERS"):match("^%s*(.-)%s*$")))
    end
    assert(card.point[2]==popup and showsLabel(card,row.comment))
    assert(card:GetWidth()==popup:GetWidth() and card:GetHeight()==103)
    checkSize(36,40)
    assert(not showsLabel(card,R.L("ROLES")) and showsLabel(card,"0") and showsLabel(card,R.L("RALLYCALL")))
    popup:SetWidth(306)
    assert(showsLabel(card,R.activityName(838,"副本838")))
    popup:Hide()
    card:OnUpdate(.1)
    assert(not card:IsShown())
    assert(not request())
    popup:Show()
    advance(.2)
    assert(card:IsShown())
    receive()
    row.partyGUID="replacement"
    advance(0)
    assert(not card:IsShown(),"party changed before first frame")
    row.partyGUID="raid"
    popup:Hide()
    assert(not request())
    row.partyGUID="replacement"
    popup:Show()
    advance(.2)
    assert(not card:IsShown(),"party changed during popup retry")
    row.partyGUID="raid"
    ids[2]=12
    receive()
    ids[2]=nil
    advance(0)
    assert(not card:IsShown(),"ambiguous at invitation time")

    -- A role picker and a standard invitation can be visible at the same time.
    LFGInvitePopup=CreateFrame("Frame",nil,UIParent)
    LFGInvitePopup:SetSize(306,189)
    LFGInvitePopupText=LFGInvitePopup:CreateFontString()
    LFGInvitePopupText:SetText(INVITATION:format("|cff00ff00"..row.leaderName.."|r"))
    LFGInvitePopup:Show()
    popup:Hide()
    assert(not request(),"unrelated role picker")
    popup:Show()
    advance(.2)
    assert(card:IsShown() and card.point[2]==popup)
    assert(request(nil,nil,true)==card and card.point[2]==LFGInvitePopup)
    LFGInvitePopupText:SetText(INVITATION:format(row.leaderName.."二号"))
    card:OnUpdate(.1)
    assert(not card:IsShown(),"reused popup now belongs to another inviter")
    LFGInvitePopup:Hide()
    LFGInvitePopup,LFGInvitePopupText=nil,nil
    StaticPopup2=CreateFrame("Frame",nil,UIParent)
    StaticPopup2.which="PARTY_INVITE"
    StaticPopup2.Text=popup.Text
    StaticPopup2:Show()
    assert(not request(),"two matching dialogs")
    fire("PARTY_INVITE_CANCEL")
    StaticPopup2:Hide()
    StaticPopup2=nil
    popup.Text:SetText(INVITATION:format("另一位队长"))
    assert(not request())
    popup.Text:SetText(INVITATION:format(row.leaderName).."\n\nqueue warning")
    popup.GetBottom=function() return nil end
    assert(not request() and not card.point)
    popup.GetBottom=nil
    advance(.2)
    assert(card:IsShown() and card.point[2]==popup)
    popup.GetTop=function() return nil end
    assert(not request())
    fire("PARTY_INVITE_CANCEL")
    popup.GetTop=nil
    advance(.2)
    assert(not card:IsShown())
    assert(request()==card)
    row.isDelisted=true
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
    advance(0)
    assert(not card:IsShown() and popup:IsShown())
    row.isDelisted=false
    row.activityIDs={812,797,797}
    row.numMembers=4
    row.comment=nil
    assert(request()==card and showsLabel(card,R.activityName(812,"黑石塔下层")..R.DS.colorize(" · ","accentDim")..R.activityName(797,"副本797")))
    assert(card:GetWidth()==306 and card:GetHeight()==68)
    checkSize(4,5)
    assert(not showsLabel(card,"|Kt42|k"))
    row.comment=" \t　\n"
    row.numMembers=6
    assert(request()==card and card:GetHeight()==68)
    checkSize(6)
    row.numMembers=4
    row.activityIDs={838,812}
    assert(request()==card)
    checkSize(4)
    local reads=0
    for i=2,100 do ids[i]=100+i end
    api.GetSearchResultInfo=function(id)
        reads=reads+1
        if id==11 or id==12 then return originalInfo(id) end
        return {leaderName="other"..id,numMembers=2,isDelisted=false,partyGUID="group"..id}
    end
    for i=2,21 do fire("LFG_LIST_SEARCH_RESULT_UPDATED",ids[i]); advance(.05) end
    assert(reads<=20 and card:IsShown(),"unrelated changes must not rescan all listings")
    reads=0
    for i=1,10 do
        row.comment="updated "..i
        fire("LFG_LIST_UPDATE_SEARCH_RESULTS")
        advance(.01)
    end
    advance(.2)
    assert(reads<=200 and showsLabel(card,"updated 10"),"coalesced refresh must reflect last change")
    ids[2]=12
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",12)
    advance(.2)
    assert(not card:IsShown(),"new conflicting result must invalidate card")
    api.GetSearchResultInfo=originalInfo
    ids={11}
    assert(request()==card)
    fire("GROUP_JOINED")
    assert(not card:IsShown() and request()==card)
    fire("PLAYER_REGEN_DISABLED")
    assert(not card:IsShown() and not request())
    fire("PLAYER_REGEN_ENABLED")
    assert(request()==card)
    fire("PARTY_INVITE_CANCEL")
    assert(not card:IsShown() and request()==card)
    advance(start+299-now)
    card:OnUpdate(.1)
    assert(card:IsShown() and request()==card)
    advance(1)
    card:OnUpdate(.1)
    assert(not card:IsShown() and not request() and popup:IsShown() and #requests==0)
    popup:Hide()
    StaticPopup1,INVITATION=nil,nil
    now=start
    fire("PLAYER_ENTERING_WORLD")
    api.GetSearchResults,api.GetSearchResultInfo=results,get
    print("PASS invitation identity, freshness, multiple activities and native popup lifetime")
end
local function checkFooterActions(primary, secondary, auxiliary, top)
    local footer = primary.parent
    local y = ((top or 0) + footer.h - 28) / 2
    for _,b in ipairs({primary, secondary, auxiliary}) do
        assert(b.parent==footer and b.h==28 and b.caption.fontSize==12)
        assert(b.caption:GetUnboundedStringWidth()<=b.w)
        if b.point[1]=="TOPLEFT" then assert(b.point[3]==-y) end
    end
    assert(primary.w==100 and primary._variant=="primary" and primary.point[2]+primary.w==footer.w-16)
    assert(secondary.w==80 and secondary._variant=="secondary" and secondary.point[2]+secondary.w+8==primary.point[2])
    assert(auxiliary.w==80 and auxiliary._variant=="ghost")
    if footer.summary and auxiliary:IsShown() then
        assert(auxiliary.point[1]=="LEFT" and auxiliary.point[5]==0)
        assert(auxiliary.point[4]==footer.summary.point[4]+footer.summary.w+8)
        assert(auxiliary.point[4]+auxiliary.w+8<=secondary.point[2])
    else
        assert(auxiliary.point[2]==16)
    end
end

local function checkButtonHeights()
    local size = R.DS.size
    local sizes = {[size.controlXs]=true, [size.controlSm]=true, [size.controlMd]=true, [size.controlLg]=true}
    for _,widget in ipairs(frames) do
        if widget.kind=="Button" and widget.h then
            if widget._variant=="sidebarItem" then
                assert(widget.h==30)
            elseif widget._variant=="menuItem" and (widget.action or widget.unblockBtn) then
                assert(widget.h==36)
            else
                assert(sizes[widget.h], ("unexpected %s button height %s"):format(
                    widget._variant or widget.name or "custom", widget.h))
            end
        end
    end
    print("PASS RALLYCALL-55 four button heights and unchanged sidebar and list rows")
end

local function testUpgrade()
    local notice=assert(R.startupNotice)
    assert(notice:IsShown() and notice.parent==UIParent and notice.strata=="DIALOG")
    assert(not notice.mouseEnabled and notice.point[1]=="CENTER")
    local dialog=checkUpdateNotice(notice)
    animate(.2)
    animate(.01)
    assert(dialog.point[1]=="TOPLEFT","fade reset the dragged position")
    fire("LOADING_SCREEN_DISABLED")
    assert(R.startupNotice==notice)
    local escape,ok
    for _,widget in ipairs(frames) do
        if widget.name=="RallyCallUpdateEscape" then escape=widget end
        if widget.caption and widget.caption.text==R.L("UPDATE_OK") then ok=widget end
    end
    assert(ok.parent.parent==notice and ok.parent.mouseEnabled and notice:GetAlpha()==1)
    assert(escape.parent==notice and escape:IsShown())
    assert(R.db.lastUpdateVersion==R.updateVersion)
    assert(UISpecialFrames[#UISpecialFrames]==escape.name)
    escape:Hide()
    animate(.05)
    assert(notice:IsShown() and notice:GetAlpha()<1)
    animate(.2)
    assert(not notice:IsShown() and not R.panel:IsShown() and R.buildPanel)
    fire("PLAYER_REGEN_ENABLED")
    SlashCmdList.RALLYCALL()
    animate(.2)
    assert(R.panel:IsShown() and not notice:IsShown() and not R.updateNotice)
    assert(#requests==0)
    print("PASS draggable notice after loading, Escape and lazy panel open")
end
if arg[2]=="release" then
    testUpgrade()
    assert(hasText("更新公告"))
    assert(hasText("查找队伍") and R.locale=="zhCN")
    assert(R.activityName(812,"客户端原名")=="客户端原名")
    assert(R.activityName(812,"")=="黑石塔下层")
    assert(R.nativeName("法师")=="法师")
    GetLocale = function() return "enGB" end
    R.initLocale()
    assert(R.locale=="enUS" and R.activityGroupName(295,nil)=="Eastern Kingdoms")
    assert(R.activityName(1988,nil)=="The Barrow Deeps")
    assert(R.activityName(99999,"New raid")=="New raid")
    print("PASS release ignores saved developer settings and follows client")
    return
end
if arg[2]=="preview" then
    C_CurrencyInfo={GetCurrencyInfo=function() return {quantity=9} end}
    C_QuestLog={IsQuestFlaggedCompleted=function(id) return id==83971 end}
    testUpgrade()
    assert(hasText("What’s New"))
    assert(hasText("Find Groups") and hasText("Dungeons") and not hasText("地下城"))
    -- Exercise the English controls with their real frame widths.
    do
        local groups, players
        for _,widget in ipairs(frames) do
            if widget.caption and widget.caption.text=="Find Groups" then groups=widget end
            if widget.caption and widget.caption.text=="Find Players" then players=widget end
        end
        assert(groups.parent==players.parent and groups.point[2]+groups.w+6==players.point[2])
        for _,button in ipairs({groups,players}) do
            assert(button.underline and button.w==108 and button.h==32)
            assert(button.icon.point[4]+button.icon.w<button.caption.point[4])
            assert(button.caption:GetStringWidth()<=button.caption.w)
            assert(button.caption.point[4]+button.caption.w<=button.w)
        end
    end
    for _,widget in ipairs(frames) do
        if widget._kind=="gearSix" and widget.parent.kind=="Button" then widget.parent:OnClick(); break end
    end
    for _,widget in ipairs(frames) do
        if widget.caption and widget.caption.text=="About & Help" then widget:OnClick(); break end
    end
    checkAboutLinks()
    for _,widget in ipairs(frames) do
        if widget.caption and widget.caption.text=="Blocked" then widget:OnClick(); break end
    end
    assert(hasText("No blocked leaders"))
    R.dismiss()
    assert(hasText("Reset Positions") and hasText("Appearance") and hasText("Off"))
    assert(hasText("30s") and hasText("60s") and hasText("Background Transparency"))
    assert(not hasText("Type " .. R.DS.colorize("/rally","accentBright") .. " to toggle RallyCall"))
    R.select(R.activity(812,"Lower Blackrock Spire",2,55,5))
    advance(19)
    assert(hasText("Searching 19s"))
    fire(done)
    assert(hasText("Map") and not hasText("Entrance"))
    do
        local oldSearch = C_LFGList.Search
        local oldInfo = C_LFGList.GetSearchResultInfo
        local multiCalls = {}
        C_LFGList.Search = function(cat,_,_,_,_,_,ids)
            multiCalls[#multiCalls+1] = { cat = cat, ids = ids }
        end
        R.menu()
        animate(0.2)
        assert(hasText("Cancel") and hasText("Search"))
        local menuEn = findWidget and nil
        for _,w in ipairs(frames) do
            if w.SetItemsEnabled and w.footer and w:IsOpen() then menuEn = w; break end
        end
        assert(menuEn and menuEn.w==540 and menuEn.footer:IsShown())
        local scholoRow, lbrsRow
        for _,w in ipairs(frames) do
            if w.activity and w.activity.id == 797 and w.pinBtn then scholoRow = w end
            if w.activity and w.activity.id == 812 and w.pinBtn then lbrsRow = w end
        end
        assert(scholoRow and scholoRow.pinBtn:IsShown() and lbrsRow)
        scholoRow.levelLabel:Show() -- Mock font strings start with no visibility flag.
        scholoRow:OnEnter()
        assert(scholoRow.levelLabel:IsShown())
        assert(menuEn.realHeader:IsShown() and menuEn.realHeader.label.text=="Daily Currency" and not R.realButton)
        assert(menuEn.realHeader.label.w>=menuEn.realHeader.label:GetUnboundedStringWidth())
        assert(menuEn.realHeader.cell.point[4]<menuEn.realHeader.entrance.point[2])
        assert(scholoRow.progress.text=="1/13" and menuEn.details.idLabel.text=="1 recorded · 12 missing")
        assert(not menuEn.details.coins:IsShown() and menuEn.details.idLabel.w==232)
        assert(menuEn.details.rows[1].status.text=="Recorded")
        assert(menuEn.details.rows[2].status.text=="No record" and menuEn.details.rows[1].name.text=="Kirtonos")
        lbrsRow:OnEnter()
        assert(menuEn.details.coins:IsShown() and menuEn.details.coins.label.text=="10 Reals")
        assert(menuEn.details.idLabel.text=="No records today" and menuEn.details.coins.point[3]==-32)
        assert(menuEn.details.coins.point[2]+menuEn.details.coins.w==244)
        assert(menuEn.details.idLabel.point[2]+menuEn.details.idLabel.w+8==menuEn.details.coins.point[2])
        assert(menuEn.details.idLabel:GetUnboundedStringWidth()<=menuEn.details.idLabel.w)
        lbrsRow:OnLeave()
        menuEn.realHeader.cell:OnEnter()
        assert(not menuEn.details:IsShown() and not menuEn.details.owner)
        assert(R.DS.getTooltip():IsOwned(menuEn.realHeader.cell))
        menuEn.realHeader.cell:OnLeave()
        do
            local oldFlag = C_QuestLog.IsQuestFlaggedCompleted
            local dmnState = false
            C_QuestLog.IsQuestFlaggedCompleted = function(id)
                if id == 83964 then
                    if dmnState == "err" then error("unavailable") end
                    return dmnState
                end
                return oldFlag(id)
            end
            for _,case in ipairs({{false,"No records today"},{true,"All recorded today"},{"err","Records unavailable: 1"}}) do
                dmnState = case[1]
                R.Reals.refresh()
                local dmn = R.Reals.progress({id=815, category=2})
                local summary = R.Reals.summary(dmn)
                assert(summary == case[2] and not summary:find("1 bosses", 1, true), summary)
            end
            C_QuestLog.IsQuestFlaggedCompleted = oldFlag
            R.Reals.refresh()
        end
        scholoRow:OnEnter()
        scholoRow.pinBtn:OnEnter()
        assert(scholoRow.levelLabel:IsShown() and hasText("Mark entrance on map") and not hasText("Keeps current draft"))
        scholoRow.pinBtn:OnLeave()
        scholoRow:OnLeave()
        menuEn.footer.summary.naturalWidth=600
        scholoRow:OnClick()
        checkFooterActions(menuEn.footer.applyBtn,menuEn.footer.cancelBtn,menuEn.footer.clearBtn)
        assert(menuEn.footer.summary.w<600 and menuEn.footer.dirtyDot.point[2]==16)
        menuEn.footer.summary.naturalWidth=nil
        assert(menuEn.footer.applyBtn.caption.text == "Search" and menuEn.footer.summary.text == "Selected: 2")
        local raidsBtn, dungeonsBtn
        for _,w in ipairs(frames) do
            if w.caption and w.caption.text == "Raids" and w.countBadge then raidsBtn = w end
            if w.caption and w.caption.text == "Dungeons" and w.countBadge then dungeonsBtn = w end
        end
        assert(raidsBtn.parent==dungeonsBtn.parent and dungeonsBtn.parent.indicator)
        raidsBtn:OnClick()
        assert(dungeonsBtn.countBadge:IsShown() and not hasText("Back to draft"))
        assert(dungeonsBtn.caption:GetStringWidth()<=dungeonsBtn.caption.w)
        assert(dungeonsBtn.caption.point[2]+dungeonsBtn.caption.w<dungeonsBtn.w-6-dungeonsBtn.countBadge.w)
        dungeonsBtn:OnClick()
        assert(menuEn.footer.applyBtn.caption.text == "Search" and menuEn.footer.summary.text == "Selected: 2")
        menuEn.footer.applyBtn:OnClick()
        animate(0.2)
        assert(#multiCalls == 1 and #multiCalls[1].ids == 2)
        assert(hasText("2 items"))
        C_LFGList.GetSearchResultInfo = function()
            return { leaderName = "EnLead", numMembers = 4, partyGUID = "enmulti", age = 10,
                comment = "LFM", isDelisted = false, activityIDs = { 812, 797, 837 } }
        end
        fire(done)
        assert(hasText("+2") and not hasText("Matched 2"))
        R.selectActivities({ R.activity(812,"Lower Blackrock Spire",2,55,5), R.activity(837,"Upper Blackrock Spire",2,58,10) })
        fire(done)
        local listing
        for _,w in ipairs(frames) do
            if w.row and w.row.key == "enmulti" and w.number and w:IsShown() then listing = w; break end
        end
        assert(listing and listing.number.text == "4/5")
        listing:OnEnter()
        assert(showsLabel(R.DS.getTooltip(), "Matched: Lower Blackrock Spire 4/5, Upper Blackrock Spire 4/10"))
        listing:OnLeave()
        local hide=resultAction("Hide multi-listed")
        hide:OnEnter()
        assert(showsLabel(R.DS.getTooltip(),"1 group is listed for multiple dungeons. Your multi-select search stays intact."))
        hide:OnClick()
        hide:OnLeave()
        assert(not listing:IsShown() and showsLabel(R.panel,"No matching groups") and hide.clearBtn:IsShown())
        resultAction("Show this group"):OnClick()
        assert(listing:IsShown() and #multiCalls==2)
        local oldResults=C_LFGList.GetSearchResults
        C_LFGList.GetSearchResults=function() return 3,{11,12,13} end
        C_LFGList.GetSearchResultInfo=function(id)
            return {leaderName="Lead"..id, numMembers=4, partyGUID="party"..id, age=id,
                activityIDs=id==13 and {812} or {812,837}}
        end
        R.request("manual")
        fire(done)
        hide:OnEnter()
        hide:OnClick()
        assert(showsLabel(R.DS.getTooltip(),"Hiding 2 groups listed for multiple dungeons. Click to show them again."))
        hide:OnLeave()
        hide.clearBtn:OnEnter()
        assert(R.DS.getTooltip():IsOwned(hide))
        hide.clearBtn:OnClick()
        assert(not hide.clearBtn:IsShown() and not R.DS.getTooltip():IsOwned(hide))
        assert(#multiCalls==3)
        C_LFGList.GetSearchResults=oldResults
        C_LFGList.Search = oldSearch
        C_LFGList.GetSearchResultInfo = oldInfo
        R.select(R.activity(812,"Lower Blackrock Spire",2,55,5))
        fire(done)
        print("PASS English multi-select popover, pin tooltip, cross-category navigation and additional activity count")
    end
    do
        local function button(label)
            for _,w in ipairs(frames) do
                if w.caption and w.caption.text==label then return w end
            end
            error("Missing English button: "..label)
        end
        local owner=button("Whisper").parent
        assert(owner.intro.caption.text=="Intro" and hasText("General") and hasText("Interface"))
        button("Raid Rules"):OnClick()
        assert(hasText("Raid Rules") and hasText("Message templates") and hasText("Pick one template"))
        assert(hasText("Show Intro in the group list") and hasText("Press Enter") and hasText("Send directly"))
        assert(owner.action.w==64 and owner.intro.w==52 and owner.note.w==329)
        assert(owner.intro.point[2]+owner.intro.w==owner.w-R.DS.space.lg)
        local measured=owner.action.caption
        measured.GetStringWidth=function() return 42 end
        owner.action:SetIconShown(true)
        assert(measured.w>=measured:GetStringWidth())
        measured.GetStringWidth=nil
        owner.action:SetIconShown(false)
        owner.intro:OnMouseDown("RightButton")
        owner.intro:OnClick("RightButton")
        assert(hasText("Add introduction") and hasText("Saving does not send a whisper"))
        assert(hasText("Settings → Intro: Send directly or hide the button.") and hasText("Add intro"))
        R.dismiss()
        local original=owner.row.leader
        owner.row.leader="Alpha River"
        owner:OnMouseDown("RightButton")
        owner:OnClick("RightButton")
        assert(hasText("Manage blocked leaders"))
        button("Block leader"):OnClick()
        assert(hasText("All groups for this activity are blocked") and hasText("Click Blocked in the footer"))
        assert(R.db.blockedLeaders["Alpha River"] and hasText("Blocked Alpha River · Undo"))
        for i=1,10 do R.db.blockedLeaders["Beta River"..i]=true end
        button("Blocked"):OnClick()
        local m=R.blockedModal
        assert(m.title.text=="Blocked leaders" and m.countPill.label.text=="11")
        assert(m.searchBox.placeholder.text=="Filter leader name…")
        m.searchBox.edit:SetText("  bETA rIVER9  ")
        assert(#m.shown==1 and m.shown[1]=="Beta River9")
        assert(m.colHead.leaderLabel.text=="Leader (1 / 11)")
        local remove=m.rows[1].unblockBtn
        assert(remove.caption.text=="Unblock")
        remove:OnMouseDown("LeftButton")
        remove:OnClick()
        assert(hasText("No matches") and #m.shown==0)
        m.searchBox.clearBtn:OnClick()
        assert(#m.shown==10 and m.searchBox:GetValue()=="")
        assert(m.footer.clear.caption.text=="Unblock all (10)")
        assert(m.footer.hint.point[2]+m.footer.hint.w<m.footer.clear.point[2])
        m.footer.clear:OnClick()
        assert(m.footer.hint.text=="Unblocked 10 in total")
        button("Undo unblock all"):OnClick()
        assert(#m.shown==10 and R.db.blockedLeaders["Alpha River"])
        R.dismiss()
        R.db.blockedLeaders={}
        R.draw()
        owner.row.leader=original
        print("PASS English block menu, literal search, single and bulk removal, undo")
    end
    -- The update notice can also contain a non-interactive “Find Players” label.
    resultAction("Find Players"):OnClick()
    do
        local player=C_LFGList.GetSearchResultPlayerInfo
        info.numMembers=1
        C_LFGList.GetSearchResultPlayerInfo=function() return {areaName="西瘟疫之地"} end
        R.request()
        fire(done)
        assert(showsLabel(R.panel,"Zone") and showsLabel(R.panel,"Western Plaguelands"))
        C_LFGList.GetSearchResultPlayerInfo=player
        info.numMembers=4
        print("PASS English player zone header and native area preview")
    end
    R.menu()
    R.openRecruit()
    assert(hasText("Activities") and hasText("Close") and hasText("List Group"))
    local activities, groups = 0, 0
    for key, native in pairs(R.LOCALE.zhCN) do
        local activity = key:match("^ACTIVITY_(%d+)$")
        local group = key:match("^GROUP_(%d+)$")
        if activity or group then
            local lookup = activity and R.activityName or R.activityGroupName
            local expected = R.LOCALE.enUS[key]
            assert(expected and expected ~= "" and expected ~= native, key)
            assert(lookup(tonumber(activity or group), native) == expected, key)
            assert(lookup(99999, native) == expected, key)
            if activity then activities = activities + 1 else groups = groups + 1 end
        end
    end
    assert(activities == 116 and groups == 7)
    assert(R.activityName(1987,"海加尔峰")=="Hyjal Summit")
    assert(R.activityName(1991,"海加尔山")=="Mount Hyjal")
    assert(R.activityName(1979,"黑喉要塞")=="Blackmaw Hold")
    assert(R.activityGroupName(99999,"未知分组")=="未知分组")
    assert(R.activityName(812,"黑石塔下层")=="Lower Blackrock Spire")
    assert(R.activityName(99999,"战歌峡谷")=="Warsong Gulch")
    assert(R.activityName(99999,"阿拉希盆地")=="Arathi Basin")
    assert(R.activityName(99999,"暗矛群岛")=="Darkspear Islands")
    assert(R.activityName(99999,"奥特兰克山谷")=="Alterac Valley")
    assert(R.activityName(1988,"深穴")=="The Barrow Deeps")
    assert(R.nativeName("卡利姆多")=="Kalimdor")
    assert(R.nativeName("法师")=="Mage")
    assert(R.activityName(99999,"未知活动")=="未知活动")
    assert(R.L("ZONE_1453")=="Stormwind City")
    assert(R.L("ZONE_"..R.dungeonEntrance({category=2,id=797})[1])=="Western Plaguelands")
    local lock={map=249,difficulty=9,total=1,killed=0}
    assert(R.raidBosses(lock)[1].name=="Onyxia")
    GetSavedInstanceEncounterInfo=function() return "奥妮克希亚",0,false end
    lock.index=1
    assert(R.raidBosses(lock)[1].name=="Onyxia")
    R.db.devLocale, R.db.apiPreview = nil, nil
    R.initLocale()
    assert(R.raidBosses(lock)[1].name=="奥妮克希亚" and R.L("ZONE_1422")=="西瘟疫之地")
    assert(R.activityName(1988,"深穴")=="深穴")
    assert(R.activityName(99999,"战歌峡谷")=="战歌峡谷")
    GetLocale = function() return "frFR" end
    R.initLocale()
    assert(R.activityName(812,"nom natif")=="nom natif" and R.L("DUNGEONS")=="Dungeons")
    checkButtonHeights()
    print("PASS English preview, native fallback and locale reset")
    return
end
if arg[2]=="perf" then
    return assert(loadfile("tests/performance.lua"))(R,frames,fire,advance,requests,arg[3])
end
assert(not R.auto and R.db.delay==30)
R.setAutoRefresh(15)
assert(R.db.delay==30)
local function findWidget(match)
    for _,widget in ipairs(frames) do if match(widget) then return widget end end
    error("expected widget missing")
end
local function panelEscape(top)
    local escape=findWidget(function(w) return w.name=="RallyCallPanelEscape" end)
    assert(escape:IsShown() and R.overlayStack:Top()==top)
    escape:Hide()
    assert(escape:IsShown() and R.panel:IsShown(),"Escape reached the panel under an overlay")
end
local entry=findWidget(function(w) return w.name=="RallyCallLauncher" end)
entry:OnMouseDown()
entry:OnClick()
assert(not R.startupNotice and not R.updateNotice,"a new install should only see the welcome hint")
assert(#requests==0 and R.panel:IsShown() and R.sortMode=="latest" and not hasText("显示单人"))
assert(_G.settingsButton==nil,"settings button must stay local to RallyCall")
checkArtwork()
local logoSizes={}
for _,w in ipairs(frames) do
    if w.texture==R.DS.media.logo then
        assert(w:GetWidth()==w:GetHeight() and w.point[1]=="CENTER")
        logoSizes[w:GetWidth()]=true
    end
end
assert(logoSizes[18] and logoSizes[24], "title and minimap must use the same logo")
local selector
for _,w in ipairs(frames) do if w.chevron and w.w==244 then selector=w end end
local arrow,clear=selector.chevron,selector.clearBtn
local function checkCaret(texture, up, size)
    assert(texture.texture=="Interface\\AddOns\\RallyCall\\CaretDownBold.tga")
    assert(texture:GetWidth()==size and texture:GetHeight()==size)
    assert(texture.coords[3]==(up and 1 or 0) and texture.coords[4]==(up and 0 or 1))
end
local function checkSelector(direction)
    checkCaret(arrow.mask, direction=="up", 10)
    assert(not arrow._lines)
    for _,part in ipairs({arrow,clear}) do
        assert(part.point[1]=="RIGHT" and part.point[2]==selector and part.point[3]=="RIGHT" and part.point[5]==0)
    end
    assert(clear.icon.point[1]=="CENTER" and clear.icon.point[5]==0)
    assert(clear.w==20 and clear.h==20 and clear.point[4]<=arrow.point[4]-arrow.w-2)
    assert(arrow.mask.tint[1]==R.DS.rgba(direction=="up" and "accentBright" or "textMuted"))
end
checkSelector("down")
assert(not clear:IsShown())
do
    local start,art,recent
    for _,w in ipairs(frames) do
        if w.caption and w.caption.text=="选择活动" and w.w==126 then start=w end
        if type(w.texture)=="string" and w.texture:find("RallyValley.blp",1,true) then art=w end
        if w.text=="最近查看" then recent=w.parent end
    end
    assert(art.parent:IsShown() and art:GetAlpha()==.5 and hasText("寻找同行的队伍"))
    assert(not recent:IsShown() and #requests==0)
    assert(start.h==32 and recent.h==28 and -recent.point[3]>=-start.point[3]+start.h)
    for _,w in ipairs(frames) do
        if w.parent==recent and w.kind=="Button" then assert(w.h==28) end
    end
    start:OnClick()
end
local menu
for _,w in ipairs(frames) do
    assert(w.kind~="EditBox")
    if w.SetItemsEnabled and w:IsOpen() then menu=w end
end
assert(menu)
checkFooterActions(menu.footer.applyBtn,menu.footer.cancelBtn,menu.footer.clearBtn)
assert(R.panel:GetFrameStrata()=="HIGH" and menu:GetFrameStrata()=="HIGH",
    "menus must cover the browser while staying below system dialogs")
local startY=menu.point[5]
local function checkCaretProgress(caret, size, progress)
    assert(not caret.rotation and caret:GetWidth()==size)
    assert(math.abs(caret:GetHeight()-math.max(1,size*math.abs(1-2*progress))) < 0.0001)
    assert(caret.coords[3]==(progress>0.5 and 1 or 0) and caret.coords[4]==1-caret.coords[3])
end
local function checkMenuHover(item)
    assert(item._variant=="menuItem" and item._state=="default" and not item._hovered)
    local bg,ink=item.bg.fill,item.caption.textColor
    local target=table.concat({R.DS.rgba("ghostHover")},",")
    item:OnEnter()
    assert(item.bg.fill==bg and item.caption.textColor==ink)
    animate(R.DS.motion.row/3)
    local mid=item.bg.fill
    assert(mid~=bg and mid~=target and item.caption.textColor~=ink)
    item:OnLeave()
    assert(item.bg.fill==mid)
    animate(.03)
    assert(item.bg.fill~=mid and item.bg.fill~=bg)
    item:OnEnter()
    animate(R.DS.motion.row)
    assert(item.bg.fill==target and item.caption.textColor==table.concat(R.DS.color.textPrimary,",",1,3))
    item:OnLeave()
    animate(R.DS.motion.row)
    assert(item.bg.fill==bg and item.caption.textColor==ink)
end
local function checkProgress()
    local alpha=menu:GetAlpha()
    assert(math.abs(menu.point[5] - (startY - 4*alpha)) < 0.0001)
    checkCaretProgress(arrow.mask, 10, alpha)
end
local allocated=#frames
local hoverCategory=findWidget(function(w) return w.countBadge and w.parent.parent==menu and w._state=="default" end)
local categoryIdle=hoverCategory.caption.textColor
local categoryBg=hoverCategory.bg.fill
hoverCategory:OnEnter()
animate(R.DS.motion.sidebarText/2)
assert(hoverCategory.caption.textColor~=categoryIdle and hoverCategory.bg.fill==categoryBg)
assert(menu:GetAlpha()>0 and menu:GetAlpha()<1)
checkProgress()
R.dismiss()
local opening=menu:GetAlpha()
animate(0.02)
assert(not menu:IsOpen() and menu:GetAlpha()>0 and menu:GetAlpha()<opening)
checkProgress()
local closing=menu:GetAlpha()
R.menu()
assert(menu:GetAlpha()==closing)
animate(0.2)
checkSelector("up")
assert(menu:GetAlpha()==1 and menu.point[5]==startY-4)
assert(hoverCategory.caption.textColor==categoryIdle and hoverCategory.bg.fill==categoryBg,
    "reopening before OnHide kept a stale category highlight")
mouseDown()
animate(0.07)
checkProgress()
assert(menu:GetAlpha()>0 and menu:GetAlpha()<1)
animate(0.08)
assert(not menu:IsShown() and not menu.OnUpdate)
checkSelector("down")
R.menu()
animate(0.2)
assert(#frames==allocated, "reopening the same menu must reuse its controls")
local catalog=R.catalog()
assert(#catalog==3)
local a,b,c=catalog[2],catalog[1],catalog[3]
assert(a.id==812 and c.id==838)
assert(a.suggestedMin==10 and a.suggestedMax==60 and c.suggestedMin==60 and c.suggestedMax==60)
do
    local getInfo = C_LFGList.GetActivityInfoTable
    C_LFGList.GetActivityInfoTable=function(id)
        local item=getInfo(id)
        if id==812 then item.maxLevelSuggestion=nil end
        return item
    end
    assert(not R.catalog()[2].suggestedMin)
    C_LFGList.GetActivityInfoTable=getInfo
    local function item(label)
        for _,w in ipairs(frames) do
            if w.caption and w.caption.text==label and w.levelLabel then return w end
        end
        error(label)
    end
    local row=item("副本797")
    assert(row.levelLabel.text=="(10-60)" and row.levelLabel.align=="RIGHT")
    local function category(name)
        for _,w in ipairs(frames) do
            if w.caption and w.caption.text==name and w._variant=="sidebarItem" then return w:OnClick() end
        end
        error(name)
    end
    do
        local active
        C_QuestLog={GetLogIndexForQuestID=function(id) return id==active and 1 or 0 end}
        for id,ids in pairs({[96075]={837,812,811},[96076]={813,814,815},
            [96087]={797,816,1603},[96088]={810,1979,1978}}) do
            active=id
            local marked=R.weeklyActivities()
            local n=0
            for _ in pairs(marked) do n=n+1 end
            assert(n==3 and marked[ids[1]] and marked[ids[2]] and marked[ids[3]])
        end
        -- Verify each drop independently, including both Stratholme entrances.
        local owned
        C_Item={GetItemCount=function(id) return id==owned and 1 or 0 end}
        for i,activity in ipairs({837,812,811,813,814,815,797,1603,816,810,1979,1978}) do
            active=({96075,96076,96087,96088})[math.ceil(i/3)]
            owned=272016+i
            local marked=R.weeklyActivities()
            assert(marked[activity]=="complete")
            for id,status in pairs(marked) do
                assert(id==activity or status=="weekly")
            end
        end
        active=96087
        local width=row.caption.w
        menu:OnEvent("QUEST_LOG_UPDATE")
        local badge, wash = row.weeklyBadge, row.weeklyWash
        assert(badge:IsShown() and badge.label.text=="周常" and not row.progress:IsShown())
        assert(row.pinBtn:IsShown())
        assert(badge.point[1]=="RIGHT" and badge.point[2]==row.pinBtn and badge.point[3]=="LEFT")
        local badgeX=row.pinBtn.point[2]+badge.point[4]-badge.w
        assert(badge.point[4]==-6 and 32+row.caption.w+6==badgeX)
        assert(wash:IsShown() and wash.gradient[1]=="HORIZONTAL" and wash.gradient[3][4]==0)
        local gold,captionWidth=badge.bg.fill,row.caption.w
        assert(not badge.check:IsShown() and badge.w==32)
        owned=272023
        menu:OnEvent("BAG_UPDATE_DELAYED")
        assert(badge.check:IsShown() and badge.check.point[2]==badge and badge.label.text=="周常")
        assert(badge.w==46 and badge.bg.fill~=gold and not wash:IsShown())
        assert(row.caption.w==captionWidth-14 and 32+row.caption.w+6==badgeX-14)
        row:OnEnter()
        row:OnLeave()
        row:SetState("active")
        row:SetState("default")
        assert(badge.check:IsShown() and not wash:IsShown())
        owned=nil
        menu:OnEvent("BAG_UPDATE_DELAYED")
        assert(not badge.check:IsShown() and wash:IsShown() and badge.bg.fill==gold)
        assert(badge.w==32 and row.caption.w==captionWidth)
        C_Item.GetItemCount=function() return 1 end
        menu:OnEvent("QUEST_LOG_UPDATE")
        assert(badge.check:IsShown())
        C_Item.GetItemCount=function() error("restricted") end
        menu:OnEvent("QUEST_LOG_UPDATE")
        assert(not badge.check:IsShown() and badge.bg.fill==gold and wash:IsShown())
        C_Item=nil
        local normal=badge.border.top.fill
        row:OnEnter()
        assert(badge.highlight:GetAlpha()==0 and badge.highlight.border.top.fill~=normal)
        animate(R.DS.motion.row/3)
        assert(badge.highlight:GetAlpha()>0 and badge.highlight:GetAlpha()<1)
        animate(R.DS.motion.row)
        assert(badge.highlight:GetAlpha()==1)
        row:OnLeave()
        animate(R.DS.motion.row)
        assert(badge.highlight:GetAlpha()==0 and badge.border.top.fill==normal)
        row:SetState("active")
        assert(badge:IsShown() and not wash:IsShown())
        row:SetState("default")
        local original=row.caption.text
        row:SetLabel(string.rep("斯坦索姆（仆从入口）",2))
        menu:OnEvent("QUEST_LOG_UPDATE")
        assert(row.pinBtn.point[2]+badge.point[4]-badge.w==badgeX and 32+row.caption.w+6==badgeX)
        row.levelLabel:SetText("(60)")
        menu:OnEvent("QUEST_LOG_UPDATE")
        assert(32+row.caption.w+6==badgeX and badge.point[2]==row.pinBtn)
        row.levelLabel:SetText("(10-60)")
        row:SetLabel(original)
        assert(not item("黑石塔下层").progress:IsShown() and row.levelLabel.text=="(10-60)")
        active=nil
        menu:OnEvent("QUEST_LOG_UPDATE")
        assert(not badge:IsShown() and not wash:IsShown() and row.caption.w==width)
        C_QuestLog.IsQuestFlaggedCompleted=function() return true end
        assert(not R.weeklyActivities())
        category("团队副本")
        assert(not row.progress:IsShown())
        -- Already accepted before opening the selector, without an acceptance event.
        active=96087
        category("地下城")
        assert(badge:IsShown() and wash:IsShown() and not row.progress:IsShown())
        C_QuestLog.IsOnQuest=function(id) return id==96087 or id==96075 end
        assert(not R.weeklyActivities())
        C_QuestLog.IsOnQuest=function() error("unavailable") end
        assert(R.weeklyActivities()[797])
        C_QuestLog=nil
        menu:OnEvent("QUEST_LOG_UPDATE")
        assert(not row.progress:IsShown() and not badge:IsShown() and not wash:IsShown())
        print("PASS weekly item mappings, badge updates, active log only, unavailable data and recycled rows")
    end
    local locked, extended, killed, total, difficulty, map = false, false, 1, 13, 9, 123
    local requestsForLocks=0
    function RequestRaidInfo() requestsForLocks=requestsForLocks+1 end
    function GetNumSavedInstances() return 1 end
    function GetSavedInstanceInfo()
        return "海加尔峰", 77, 0, difficulty, locked, extended, 0, true, 20, "20人", total, killed, false, map
    end
    C_RaidLocks={GetRedirectedDifficultyID=function(_,id) return id==10 and 9 or id end}
    category("团队副本")
    assert(requestsForLocks==1 and item("副本838")==row and row.levelLabel.text=="(60)")
    local pane, count = menu.details, row.progress
    function GetSavedInstanceEncounterInfo(index, i)
        assert(index==1)
        return "首领"..i, 0, i==5
    end
    row:OnEnter()
    assert(not count:IsShown() and not pane:IsShown(), "expired unknown raid must not warn")
    local function update(expected)
        menu:OnEvent("UPDATE_INSTANCE_INFO")
        assert(count:IsShown()==expected and pane:IsShown()==expected)
    end
    locked=true
    update(true)
    assert(count.text=="1/13" and count.align=="RIGHT" and not row.lockBadge)
    assert(pane.point[1]=="TOPLEFT" and pane.point[2]==menu and pane.point[3]=="TOPRIGHT")
    assert(pane.point[4]==-1 and pane.point[5]==0 and pane:GetWidth()==256 and pane:GetHeight()==357)
    assert(pane.idLabel.text=="副本 ID　77" and pane.count.text==count.text)
    assert(pane.rows[5].status.text=="已击杀" and pane.rows[1].status.text=="可击杀")
    assert(row:GetHeight()==28 and row.levelLabel.text=="(60)")
    local defeated = table.concat({232/255,60/255,55/255}, ",")
    assert(pane.rows[5].status.textColor==defeated and pane.rows[5].dot.bg.fill==defeated..",1")
    local available = table.concat({62/255,220/255,71/255}, ",")
    assert(pane.rows[1].status.textColor==available and pane.rows[1].dot.bg.fill==available..",1")
    local partialColor=count.textColor
    locked=false
    update(false)
    extended,killed=true,13
    update(true)
    assert(count.text=="13/13" and pane.rows[13].status.text=="已击杀")
    assert(count.textColor~=partialColor and row._enabled)
    local r,g,b=R.DS.rgba("success")
    assert(count.textColor==table.concat({r,g,b},","))
    killed=0
    update(true)
    assert(count.text=="0/13" and not pane.idLabel:IsShown() and pane:GetHeight()==337)
    killed,difficulty=1,8
    update(false)
    difficulty=10
    update(true)
    map=456
    update(false)
    map=123
    update(true)
    local raid=row.activity
    raid.mapID,raid.difficultyID=2981,242
    map,difficulty,extended=2981,242,false
    update(true)
    assert(count.text=="0/13" and pane.rows[5].status.text=="可击杀")
    assert(pane.rows[13].name.text=="荒野之王" and not pane.idLabel:IsShown())
    GetSavedInstanceEncounterInfo=nil
    locked=true
    update(true)
    assert(pane.rows[1].status.text=="未知")
    C_RaidLocks.IsEncounterComplete=function(m,id,d) return m==2981 and d==242 and id==3349 end
    update(true)
    assert(pane.rows[13].status.text=="已击杀" and pane.rows[1].status.text=="可击杀")
    total=14
    update(true)
    assert(count.text=="1/14" and pane.rows[1].name.text=="首领明细暂不可用")
    total=16
    GetSavedInstanceEncounterInfo=function(_,i) return "首领"..i, 0, i==15 end
    update(true)
    assert(pane:GetHeight()==384 and pane.body.track:IsShown())
    GetSavedInstanceEncounterInfo=nil
    GetNumSavedInstances=function() return 0 end
    for _,case in ipairs({{249,9,1},{249,186,1},{2981,242,13},{3052,243,8}}) do
        raid.mapID,raid.difficultyID=case[1],case[2]
        update(true)
        assert(count.text=="0/"..case[3] and pane:GetHeight()==51+case[3]*22)
        assert(not pane.rows[case[3]+1]:IsShown() and not pane.body.track:IsShown())
    end
    assert(pane.rows[8].name.text=="索尼娅·暗影之谷")
    local saved={map=3052,difficulty=243,total=8,killed=5,index=1}
    assert(R.raidProgress(raid,{saved})==saved)
    local bosses=R.raidBosses(saved)
    assert(#bosses==8 and bosses[1].name=="寒嚎" and bosses[8].name=="索尼娅·暗影之谷")
    saved.total=9
    assert(R.raidProgress(raid,{saved}).total==9)
    assert(R.raidBosses(saved)[9].name=="翁布里诺斯")
    GetSavedInstanceEncounterInfo=function(_,i) return "原生"..i,0,i<=5 end
    assert(R.raidBosses(saved)[9].name=="原生9")
    GetSavedInstanceEncounterInfo=nil
    saved.total=7
    assert(not R.raidBosses(saved))
    raid.difficultyID=999
    update(false)
    raid.difficultyID=243
    update(true)
    row:OnLeave()
    pane.over=true
    pane:OnUpdate()
    assert(pane:IsShown() and pane.owner==row)
    pane.over=false
    pane:OnUpdate()
    assert(not pane:IsShown() and not pane.owner)
    row:OnEnter()
    GetNumSavedInstances=function() error("unavailable") end
    update(false)
    row:OnLeave()
    category("地下城")
    assert(not count:IsShown() and not row.lock and not pane:IsShown())
    menu:OnEvent("UPDATE_INSTANCE_INFO")
    assert(not count:IsShown() and requestsForLocks==1)
    RequestRaidInfo,GetNumSavedInstances,GetSavedInstanceInfo,C_RaidLocks=nil,nil,nil,nil
    print("PASS raid lock expiry, active and extended kills, difficulty matching, live tooltip and pooled rows")
    -- Recreate a character snapshot without coupling rewards to kills or wallet changes.
    do
        local savedNow = now
        assert(#timers == 0)
        local api, oldAvailable = C_LFGList, C_LFGList.GetAvailableActivities
        local before, oldSelected, oldList = #requests, R.selected, R.selectedActivities
        local qty, reads, currencyReads, unreadable = 118, 0, 0, nil
        local weeklyQuest, ownedItem = 96087, 272025
        local flags = {[83985]=true,[83987]=true,[83988]=true,[83991]=true,[83992]=true}
        for id=83993,83998 do flags[id]=true end
        for id=83973,83983 do flags[id]=true end
        C_CurrencyInfo={GetCurrencyInfo=function(id)
            assert(id==3469)
            currencyReads=currencyReads+1
            return {quantity=qty,iconFileID=133799}
        end}
        C_QuestLog={
            IsOnQuest=function(id) return weeklyQuest~=nil and id==weeklyQuest end,
            IsQuestFlaggedCompleted=function(id)
                reads=reads+1
                if id==unreadable then error("unavailable") end
                return flags[id]==true
            end,
        }
        C_Item={GetItemCount=function(id) return ownedItem~=nil and id==ownedItem and 1 or 0 end}
        C_DateAndTime={GetSecondsUntilDailyReset=function() return 1000 end}

        -- Activity-ID support check must not touch quest or currency APIs.
        assert(R.Reals.supports({id=816,category=2}) and not R.Reals.supports({id=809,category=2}))
        assert(not R.Reals.supports({id=816,category=114}) and not R.Reals.supports(nil))
        assert(not R.Reals.hasSupported({}) and not R.Reals.hasSupported({{id=800,category=2},{id=809,category=2}}))
        assert(R.Reals.hasSupported({{id=809,category=2},{id=810,category=2}}))
        assert(reads==0 and currencyReads==0)

        -- Low-level dungeon catalog (no supported IDs) and empty dungeon catalog hide the header
        -- and skip Reals queries/retries while keeping weekly and raids working.
        local availDungeons = {800,809}
        api.GetAvailableActivities=function(cat)
            if cat==2 then return availDungeons end
            return oldAvailable(cat)
        end
        R.dismiss()
        R.invalidateCatalog()
        R.menu()
        assert(menu:IsOpen() and menu.category==2 and not menu.realHeader:IsShown() and menu.scroll.view.point[3]==-4)
        assert(reads==0 and currencyReads==0 and not R.Reals.refreshAt and not R.Reals.retryAt and not R.Reals.resetAt)
        menu:OnEvent("QUEST_LOG_UPDATE")
        menu:OnEvent("CURRENCY_DISPLAY_UPDATE",3469)
        menu:OnEvent("LOOT_CLOSED")
        menu:OnEvent("PLAYER_ENTERING_WORLD")
        advance(0.6)
        assert(reads==0 and currencyReads==0 and not R.Reals.refreshAt and not R.Reals.retryAt and not R.Reals.resetAt)
        availDungeons = {}
        R.dismiss()
        R.invalidateCatalog()
        R.menu()
        category("地下城")
        assert(not menu.realHeader:IsShown() and menu.scroll.view.point[3]==-4)
        assert(showsLabel(menu, "当前没有可选的活动"))
        menu:OnEvent("QUEST_LOG_UPDATE")
        menu:OnEvent("CURRENCY_DISPLAY_UPDATE",3469)
        menu:OnEvent("LOOT_CLOSED")
        advance(0.6)
        assert(reads==0 and currencyReads==0 and not R.Reals.refreshAt and not R.Reals.retryAt and not R.Reals.resetAt)

        -- Full 12-dungeon data verification.
        availDungeons = {809,810,816,1603,797}
        R.Reals.refresh()
        local slots,coins,unique = 0,0,{}
        for _,id in ipairs({797,810,811,812,813,814,815,816,837,1603,1978,1979}) do
            local d=R.Reals.progress({id=id,category=2})
            for _,boss in ipairs(d) do
                assert(not unique[boss.quest] and R.LOCALE.zhCN["REALS_BOSS_"..boss.quest])
                assert((boss.inferred or false)==(boss.quest==100489))
                unique[boss.quest]=true
                slots,coins=slots+1,coins+boss.coins
            end
        end
        assert(slots==83 and coins==91 and reads==83)
        assert(not R.Reals.progress({id=816,category=114}) and not R.Reals.progress({id=1980,category=2}))

        -- English and Chinese single-boss (Dire Maul North) summary branches must avoid "1 bosses".
        do
            local oldLocale = R.locale
            for _,spec in ipairs({
                {"enUS", false, "No records today"},
                {"enUS", true, "All recorded today"},
                {"enUS", "err", "Records unavailable: 1"},
                {"zhCN", false, "今日暂无记录"},
                {"zhCN", true, "今日已全部记录"},
                {"zhCN", "err", "记录暂不可读：1"},
            }) do
                R.locale = spec[1]
                flags[83964] = spec[2] == true or nil
                unreadable = spec[2] == "err" and 83964 or nil
                R.Reals.refresh()
                local dmn = R.Reals.progress({id=815,category=2})
                local summary = R.Reals.summary(dmn)
                assert(summary == spec[3] and not summary:find("1 bosses",1,true), summary)
            end
            flags[83964], unreadable, R.locale = nil, nil, oldLocale
        end

        R.dismiss()
        R.invalidateCatalog()
        R.selected=R.activity(816,"斯坦索姆（主门）",2)
        assert(not R.realButton)
        R.menu()
        local main,side,scholo=item("副本816"),item("副本1603"),item("副本797")
        assert(menu:IsOpen() and menu.category==2 and menu.realHeader:IsShown() and menu.scroll.view.point[3]==-28)
        assert(menu.w==498)
        assert(menu.realHeader.icon.texture==133799 and not hasText("今日首领"))
        local header=menu.realHeader
        local currency=findWidget(function(w) return w.parent==header.cell and w.text=="每日货币" end)
        assert(currency.w>=currency:GetUnboundedStringWidth())
        local level=findWidget(function(w) return w.parent==header and w.text=="等级" end)
        assert(header.point[2]+header.w==menu.w-1, "header must reach the inner border")
        assert(currency.point[2]==header.icon.w+2 and header.cell.w==currency.point[2]+currency.w)
        local entrance=findWidget(function(w) return w.parent==header and w.text=="入口" end)
        assert(header.cell.point[1]=="TOPRIGHT" and header.cell.point[4]<entrance.point[2])
        assert(entrance.point[2]+entrance.w/2==main.pinBtn.point[2]+main.pinBtn.w/2)
        assert(level.align=="CENTER" and level.point[2]+level.w==main.levelLabel.point[2]+main.levelLabel.w)
        assert(not item("副本809").progress:IsShown() and item("副本810").progress.text=="0/6")
        assert(main.progress.text=="5/8" and side.progress.text=="6/6" and scholo.progress.text=="11/13")
        assert(main.weeklyDone and main.weeklyBadge.point[2]==main.progress and main.pinBtn:IsShown())
        for _,entry in ipairs({main,side,scholo,item("副本810")}) do
            local right=entry.w+entry.progress.point[4]
            assert(right==header.cell.point[4], "currency progress must align with its header")
            local pin=entry.pinBtn
            local range=entry.levelLabel
            local rangeLeft=range.point[2]+range.w-range:GetUnboundedStringWidth()
            assert(math.abs(level.point[2]-rangeLeft)<=1, "center the level heading over the visible range")
            assert(math.abs((pin.point[2]-right)-(rangeLeft-pin.point[2]-pin.w))<=1,
                "the entrance pin needs equal visible space on both sides")
        end

        -- Moving from a hovered row into the currency header clears details and old highlight (no double tooltip).
        menu.over=true
        animate(.2)
        checkMenuHover(item("副本809"))
        local normalBg, normalColor = main.bg.fill, main.caption.textColor
        main:OnEnter()
        assert(main.bg.fill==normalBg and main.caption.textColor==normalColor)
        assert(pane.owner==main and pane:IsShown() and pane.idLabel.text=="已记录 5 · 无记录 3")
        assert(pane.rows[6].name.text=="炮手威利" and pane.rows[6].status.text=="无记录")
        assert(pane.rows[2].status.text=="已记录" and pane.rows[2].check:IsShown() and not pane.rows[2].dot:IsShown())
        animate(R.DS.motion.row/3)
        local partial=main.bg.fill
        assert(partial~=normalBg and main.caption.textColor~=normalColor)
        main:OnLeave()
        menu.over,pane.over=false,true
        animate(R.DS.motion.row)
        local hlBg, hlColor = main.bg.fill, main.caption.textColor
        assert(hlBg~=partial and hlBg~=normalBg and not main._hovered and not main.checkBox.hover)
        animate(.25)
        assert(pane:IsShown() and pane.owner==main and main.bg.fill==hlBg and main.caption.textColor==hlColor)
        menu.over,pane.over=true,false
        menu.realHeader.cell:OnEnter()
        assert(not pane:IsShown() and not pane.owner, "moving into currency header must close details")
        assert(main.bg.fill==hlBg)
        animate(R.DS.motion.row)
        assert(main.bg.fill==normalBg and main.caption.textColor==normalColor, "old row highlight must clear")
        assert(R.DS.getTooltip():IsOwned(menu.realHeader.cell) and hasText("褪色的安德麦雷亚尔") and hasText(R.L("REALS_RATIO")))
        menu.realHeader.cell:OnLeave()
        assert(not R.DS.getTooltip():IsShown())
        main:OnEnter(); main:OnLeave()
        assert(pane:IsShown() and pane.owner==main)
        menu.realHeader:OnEnter()
        assert(not pane:IsShown() and not pane.owner and main.bg.fill==normalBg)
        menu.over=nil
        print("PASS RALLYCALL-55 activity hover reversal and retained highlight over progress details")

        -- Multi-coin details measure actual width, hug icon to text, right-align, stack on overflow,
        -- and cleanly restore single-coin and raid layouts.
        side:OnEnter()
        assert(pane.rows[6].name.text=="瑞文戴尔男爵" and pane.rows[6].badge.label.text=="×2" and pane.count.text=="6/6" and pane.note:IsShown())
        assert(pane.coins:IsShown() and pane.coins.label.text=="共 7 枚" and pane.idLabel.text=="今日已全部记录")
        assert(pane.coins.label.w==math.ceil(pane.coins.label:GetUnboundedStringWidth()))
        assert(pane.coins.icon.point[4]==0 and pane.coins.label.point[2]==pane.coins.icon.w+2)
        assert(pane.coins.w==pane.coins.label.point[2]+pane.coins.label.w)
        assert(pane.coins.point[2]+pane.coins.w==244 and pane.coins.point[3]==-32)
        assert(pane.idLabel.point[2]+pane.idLabel.w+8==pane.coins.point[2])
        assert(pane.idLabel:GetUnboundedStringWidth()<=pane.idLabel.w)
        assert(pane.rule.point[3]==-56 and pane.body.view.point[3]==-63)
        pane.idLabel.naturalWidth = 210
        side:OnLeave(); side:OnEnter()
        assert(pane.coins:IsShown() and pane.coins.point[3]==-50 and pane.coins.point[2]+pane.coins.w==244)
        assert(pane.idLabel.w==232 and pane.rule.point[3]==-74 and pane.body.view.point[3]==-81)
        pane.idLabel.naturalWidth = nil
        side:OnLeave()
        scholo:OnEnter()
        assert(not pane.coins:IsShown() and pane.idLabel.w==232 and pane.rule.point[3]==-56 and pane.body.view.point[3]==-63)
        assert(not pane.rows[6].badge:IsShown() and pane.body.view.h==13*22)
        scholo:OnLeave()

        -- Raid reuse after multi-coin dungeon restores dot/widths/note/coins cleanly.
        do
            side:OnEnter(); side:OnLeave()
            function GetNumSavedInstances() return 1 end
            function GetSavedInstanceInfo() return "奥妮克希亚", 88, 0, 9, true, false, 0, true, 40, "40人", 1, 1, false, 123 end
            function GetSavedInstanceEncounterInfo() return "奥妮克希亚", 0, true end
            category("团队副本")
            local raidRow = item("副本838")
            raidRow:OnEnter()
            assert(pane:IsShown() and not pane.coins:IsShown() and not pane.note:IsShown() and not pane.noteRule:IsShown())
            assert(pane.idLabel.w==232 and pane.idLabel.text=="副本 ID　88" and pane.rule.point[3]==-56)
            assert(pane.rows[1].dot:IsShown() and not pane.rows[1].check:IsShown() and not pane.rows[1].ring:IsShown())
            raidRow:OnLeave()
            GetNumSavedInstances, GetSavedInstanceInfo, GetSavedInstanceEncounterInfo = nil, nil, nil
            category("地下城")
            main, side, scholo = item("副本816"), item("副本1603"), item("副本797")
        end

        -- Real-tick coalescing, 0.5s delayed retry, unknown, multi-select and daily reset.
        main:OnEnter()
        local shownBosses = 6 + 8 + 6 + 13
        local firstReads = reads
        menu:OnEvent("CURRENCY_DISPLAY_UPDATE",123)
        assert(reads==firstReads and not R.Reals.refreshAt and not R.Reals.retryAt)
        qty=119
        menu:OnEvent("CURRENCY_DISPLAY_UPDATE",3469)
        menu:OnEvent("LOOT_CLOSED")
        for _=1,5 do menu:OnEvent("QUEST_LOG_UPDATE") end
        assert(reads==firstReads and R.Reals.refreshAt and R.Reals.retryAt==now+0.5)
        advance(0.25)
        assert(reads==firstReads+shownBosses and main.progress.text=="5/8")
        assert(not R.Reals.refreshAt and R.Reals.retryAt~=nil, "0.5s retry must survive the first coalesced refresh")
        flags[83990]=true
        advance(0.25)
        assert(reads==firstReads+2*shownBosses and main.progress.text=="6/8" and pane.rows[6].status.text=="已记录")
        assert(not R.Reals.retryAt)
        advance(0.5)
        assert(reads==firstReads+2*shownBosses)

        -- A second notification can arrive before the first retry. Its flag may settle later.
        menu:OnEvent("LOOT_CLOSED")
        advance(0.25)
        menu:OnEvent("CURRENCY_DISPLAY_UPDATE",3469)
        advance(0.25)
        assert(main.progress.text=="6/8")
        flags[83986]=true
        advance(0.25)
        assert(main.progress.text=="7/8" and pane.count.text=="7/8" and not R.Reals.retryAt)
        flags[83986]=nil
        unreadable=83990
        menu:OnEvent("QUEST_LOG_UPDATE")
        advance(0.25)
        assert(main.progress.text=="—" and pane.idLabel.text=="记录暂不可读：1" and pane.rows[6].status.text==R.L("UNKNOWN"))
        unreadable=nil
        main:OnLeave()
        R.selectedActivities={R.selected,side.activity}
        menu:OnEvent("QUEST_LOG_UPDATE")
        advance(0.25)
        assert(main.progress.text=="6/8" and side.progress.text=="6/6")

        -- Bag updates and checkbox/clear interactions must not re-query Reals, while weekly updates stay immediate.
        local beforeBag = reads
        main:OnClick()
        assert(reads==beforeBag)
        menu.footer.clearBtn:OnClick()
        assert(reads==beforeBag)
        ownedItem = nil
        menu:OnEvent("BAG_UPDATE_DELAYED")
        assert(not main.weeklyDone and not main.weeklyBadge.check:IsShown() and reads==beforeBag)
        assert(not R.Reals.refreshAt and not R.Reals.retryAt)
        ownedItem = 272025
        menu:OnEvent("BAG_UPDATE_DELAYED")
        assert(main.weeklyDone and main.weeklyBadge.check:IsShown() and reads==beforeBag)
        advance(0.5)
        assert(reads==beforeBag)
        weeklyQuest = nil
        menu:OnEvent("QUEST_LOG_UPDATE")
        assert(not main.weekly and not main.weeklyBadge:IsShown() and reads==beforeBag, "weekly removal must be immediate")
        weeklyQuest = 96087
        menu:OnEvent("QUEST_LOG_UPDATE")
        assert(main.weekly and main.weeklyBadge:IsShown() and reads==beforeBag, "weekly acceptance must be immediate")
        advance(0.25)
        assert(reads==beforeBag+shownBosses)

        -- 20x QUEST_LOG_UPDATE burst across all 12 supported dungeons reads 83 flags (1 refresh), not 1660,
        -- and a continuous stream does not starve.
        availDungeons = {797,810,811,812,813,814,815,816,837,1603,1978,1979}
        R.dismiss()
        R.invalidateCatalog()
        R.menu()
        local burstStart = reads
        for _=1,20 do menu:OnEvent("QUEST_LOG_UPDATE") end
        assert(reads==burstStart)
        advance(0.25)
        assert(reads==burstStart+83, "20 events across 12 dungeons must coalesce to 83 flag reads, got "..(reads-burstStart))
        advance(0.5)
        assert(reads==burstStart+83)
        local streamStart = reads
        for _=1,6 do
            menu:OnEvent("QUEST_LOG_UPDATE")
            advance(0.05)
        end
        assert(reads==streamStart+83, "continuous event stream must not starve coalesced refresh")
        advance(0.25) -- Drain any residual scheduled refresh after the stream ended.

        -- Real daily reset tick.
        flags = {}
        local resetWait = R.Reals.resetAt - now
        assert(resetWait > 0)
        advance(resetWait)
        assert(item("副本816").progress.text=="0/8" and item("副本1603").progress.text=="0/6")

        -- Closing menu or switching away cancels pending Reals refresh/retry; reopening reads immediately.
        menu:OnEvent("QUEST_LOG_UPDATE")
        menu:OnEvent("CURRENCY_DISPLAY_UPDATE",3469)
        assert(R.Reals.refreshAt and R.Reals.retryAt)
        category("团队副本")
        assert(not menu.realHeader:IsShown() and menu.scroll.view.point[3]==-4 and not pane:IsShown())
        assert(not R.Reals.refreshAt and not R.Reals.retryAt and not R.Reals.resetAt)
        local afterSwitch = reads
        advance(1.0)
        assert(reads==afterSwitch)
        category("地下城")
        assert(reads==afterSwitch+83)
        menu:OnEvent("QUEST_LOG_UPDATE")
        menu:OnEvent("LOOT_CLOSED")
        R.dismiss()
        assert(not R.Reals.refreshAt and not R.Reals.retryAt and not R.Reals.resetAt)
        local afterClose = reads
        advance(1.0)
        assert(reads==afterClose)
        flags[83985] = true
        R.menu()
        assert(reads==afterClose+83 and item("副本816").progress.text=="1/8", "reopening must read immediately")
        R.dismiss()

        -- First-render zero measurement fallback on realHeader (labelW and rangeW measuring 0) in zhCN and enUS.
        do
            local oldUnbounded, oldStrWidth, oldGetLocale = methods.GetUnboundedStringWidth, methods.GetStringWidth, GetLocale
            local savedFrames = #frames
            for _,spec in ipairs({
                {"zhCN", 48, 42, 60, 35},
                {"enUS", 84, 44, 70, 35},
            }) do
                GetLocale = function() return spec[1] end
                methods.GetUnboundedStringWidth = function() return 0 end
                methods.GetStringWidth = function() return 0 end
                local fresh = {}
                for _,mod in ipairs({"Locales/enUS","Locales/zhCN","Locale","SoaringUI","Model","Client","Reals","Panel"}) do
                    assert(loadfile(root..mod..".lua"))("RallyCall", fresh)
                end
                fresh.db = {scale=100, transparency=2, blockedLeaders={}}
                fresh.activeSelection = function() return {} end
                fresh.cancelResend = function() end
                fresh.buildPanel()
                local freshMenu
                for i=#frames,savedFrames+1,-1 do
                    if frames[i].realHeader and frames[i].footer then freshMenu = frames[i]; break end
                end
                local fh = freshMenu.realHeader
                assert(fh.label.w==spec[2] and fh.cell.w==13+2+spec[2])
                assert(fh.level.w==spec[3] and fh.level.point[2]+fh.level.w==freshMenu.w-134-8-8)
                assert(fh.entrance.point[2]>fh.cell.point[4]-4 and fh.entrance.point[2]+fh.entrance.w<=fh.level.point[2]+4)
                methods.GetUnboundedStringWidth, methods.GetStringWidth = oldUnbounded, oldStrWidth
                fresh.menu()
                assert(fh.label.w==spec[4] and fh.level.w==spec[5])
                for i=#frames,savedFrames+1,-1 do frames[i]=nil end
            end
            GetLocale = oldGetLocale
            methods.GetUnboundedStringWidth, methods.GetStringWidth = oldUnbounded, oldStrWidth
        end

        assert(#requests==before and #timers==0)
        R.selected,R.selectedActivities=oldSelected,oldList
        api.GetAvailableActivities=oldAvailable
        C_QuestLog,C_CurrencyInfo,C_DateAndTime,C_Item=nil,nil,nil,nil
        now = savedNow
        R.invalidateCatalog()
        R.menu()
        assert(not menu.realHeader:IsShown())
        print("PASS 83 daily rewards, low/empty catalog, header hover, multi-coin layout, coalescing, retry, reset and zero-width fallback")
    end

end
do
    local button=findWidget(function(w) return w.parent==selector and w.caption and w.caption.text=="入口" end)
    assert(not button:IsShown() and not R.dungeonEntrance({category=114,id=797}))
    assert(not R.dungeonEntrance({category=2,id=99999}))
    local function point(id) return R.dungeonEntrance({category=2,id=id}) end
    assert(point(802)[1]==1453 and point(802)[2]==50.4 and point(802)[3]==66.2)
    assert(R.L("ZONE_1453")=="暴风城")
    assert(point(816)[2]==27.1 and point(1603)[2]==43.5)
    assert(point(813)[2]==64.8 and point(814)[2]==60.3 and point(815)[2]==62.5)
    R.select(a)
    local clearLeft=selector.w+clear.point[4]-clear.w
    assert(button:IsShown() and button.h==20 and button.point[4]+button.w<=clearLeft-4)
    local caption=selector.caption
    local measure,anchor=caption.GetUnboundedStringWidth,button.SetPoint
    local reads,moves=0,0
    caption.GetUnboundedStringWidth=function(self)
        reads=reads+1
        return measure(self)
    end
    button.SetPoint=function(self,...)
        moves=moves+1
        return anchor(self,...)
    end
    local name=a.name
    a.name="斯坦索姆（仆从入口）"
    caption.naturalWidth=180
    R.draw()
    assert(caption.text==a.name and caption.w<caption.naturalWidth)
    assert(button.point[4]+button.w==clearLeft-4)
    for i=1,20 do R.draw(); R.layoutPanel() end
    assert(reads==1 and moves==1,"unchanged selector must not be measured or repositioned")
    caption.naturalWidth=95
    R.layoutPanel(true)
    assert(reads==2 and moves==2 and button.point[4]==18+95)
    caption.GetUnboundedStringWidth,button.SetPoint=nil,nil
    caption.naturalWidth=nil
    a.name=name
    R.draw()
    button:OnEnter()
    assert(hasText("燃烧平原  33.0, 25.2"))
    button:OnLeave()
    R.select(b)
    local oldMap,oldTrack,oldVector=C_Map,C_SuperTrack,CreateVector2D
    local pin,opened,tracked
    CreateVector2D=function(x,y) return {x=x,y=y} end
    C_Map={CanSetUserWaypointOnMap=function() return false end,
        SetUserWaypoint=function(p) pin=p end,OpenWorldMap=function(id) opened=id end}
    C_SuperTrack={SetSuperTrackedUserWaypoint=function(v) tracked=v end}
    local badge=findWidget(function(w) return w.SetStatus and w.label end)
    local function expectFailure(msg)
        button:OnClick()
        assert(R.panel:IsShown() and badge:IsShown() and badge.label.text==msg)
    end
    expectFailure("暂时无法标记副本入口")
    assert(not pin and not opened and tracked==nil)
    C_Map.CanSetUserWaypointOnMap=function(id) return id==1422 end
    local set,open=C_Map.SetUserWaypoint,C_Map.OpenWorldMap
    C_Map.SetUserWaypoint=function() error("blocked") end
    expectFailure("暂时无法标记副本入口")
    assert(not opened and tracked==nil)
    C_Map.SetUserWaypoint=set
    C_Map.OpenWorldMap=function() error("blocked") end
    expectFailure("入口已标记，无法打开世界地图")
    assert(pin.uiMapID==1422 and tracked==false)
    C_Map.OpenWorldMap=function() return false end
    expectFailure("入口已标记，无法打开世界地图")
    C_Map.OpenWorldMap=open
    pin,tracked=nil,nil
    button:OnClick()
    assert(pin.uiMapID==1422 and opened==1422 and tracked==false)
    assert(math.abs(pin.position.x-.689)<.0001 and math.abs(pin.position.y-.728)<.0001)
    assert(not R.panel:IsShown())
    C_Map,C_SuperTrack,CreateVector2D=oldMap,oldTrack,oldVector
    R.panel:Show()
    assert(not badge:IsShown())
    R.select(c)
    assert(not button:IsShown() and selector.caption.w==selector.w-56)
    print("PASS dungeon-only entrance, region tooltip, split entrances, waypoint without navigation")
end
assert(table.concat(R.db.recentActivities,",")=="838,797,812")
assert(clear:IsShown())
animate(0.2)
checkSelector("down")
assert(#requests==3 and requests[3]==838)
fire(done);advance(0)
assert(#requests==3 and R.searchStart and #R.rows==0)
result=838;fire(done)
assert(R.rows[1].lazyRoster and #R.rows[1].members==0)
R.loadRoster(R.rows[1])
assert(#R.rows==1 and R.rows[1].activity.raid and #R.rows[1].members==4)
R.request("auto");fire("LFG_LIST_SEARCH_FAILED","throttled")
assert(#R.rows==1 and R.updated==0 and not R.auto)
R.sortMode="desc"
R.select(a);assert(not R.updated and #R.rows==0 and R.sortMode=="desc")
result=812;fire(done)
assert(R.rows[1].activity.name=="黑石塔下层")
local original=info.comment
info.comment="|Kt1295|k"
local protected=R.results(a)
assert(R.visible(protected,nil,"latest")[1].comment==info.comment)
info.comment="|Ku6|k"
assert(R.results(a)[1].comment==info.comment)
info.comment="|Ku6|k|Tfake|t"
assert(R.results(a)[1].comment=="｜Ku6｜k｜Tfake｜t")
info.comment="|Tfake|t"
assert(R.results(a)[1].comment=="｜Tfake｜t")
info.comment=original
assert(R.panel:GetWidth()==972 and hasText("团队"))
local summary=findWidget(function(w) return w.text=="共 1 条" end)
local order=findWidget(function(w) return w.text=="人数多优先" end)
do
    local version=findWidget(function(w) return w.text=="v"..addonVersion end)
    assert(version.parent==summary.parent and version.point[2]+version.w==R.panel:GetWidth()-16)
    assert(version.fontSize<order.fontSize)
    local function checkFooterGaps()
        local button=R.blockedEntry
        assert(button.h==24 and button.countLabel.h==24 and -button.point[3]*2+button.h==button.parent.h)
        assert(button.icon.point[5]==-1 and button.caption.point[5]==0 and button.countLabel.point[5]==0)
        local countEnd=button.point[2]+button.w+button.countLabel.point[4]
        local sortEnd=order.point[2]+order.w
        local versionEnd=version.point[2]+version.w
        local gap=2*R.DS.space.lg+1
        assert(sortEnd-math.ceil(order:GetUnboundedStringWidth())-countEnd==gap)
        assert(versionEnd-math.ceil(version:GetUnboundedStringWidth())-sortEnd==gap)
    end
    checkFooterGaps()
    order.naturalWidth=46.5
    local before=version.w
    version.naturalWidth=before+12.25
    displayHeight=720
    R.panel:OnEvent("DISPLAY_SIZE_CHANGED")
    advance(.25)
    assert(version.w>=version.naturalWidth and version.point[2]+version.w==R.panel:GetWidth()-16,"stale version width")
    checkFooterGaps()
    order.naturalWidth=nil
    local badge=findWidget(function(w) return w.parent==summary.parent and w.label and w.SetStatus end)
    local blocked=findWidget(function(w)
        return w.parent==summary.parent and w.caption and w.caption.text:find("屏蔽名单",1,true)
    end)
    assert(badge.point[2]+badge.w<=blocked.point[2] and badge.label.w==badge.w-24)
    assert(blocked.point[2]+blocked.w<=order.point[2])
    version.naturalWidth=nil
    displayHeight=2160
    advance(.25)
    assert(version.w==before, "resolution restored without a scale event")
end
local sort=findWidget(function(w) return w.caption and w.caption.text=="人数" end)
checkCaret(sort.down, false, 7)
checkCaret(sort.up, true, 7)
assert(sort.down:IsShown() and not sort.up:IsShown() and sort.down.tint[1]==R.DS.rgba("accentBright"))
sort:OnEnter()
assert(R.DS.getTooltip():IsOwned(sort) and hasText("点击切换为人数从少到多"))
sort:OnClick()
assert(order.text=="人数少优先")
assert(R.sortMode=="asc" and sort.up:IsShown() and not sort.down:IsShown())
sort:OnClick()
assert(order.text=="最新发布优先")
assert(R.sortMode=="latest" and sort.up:IsShown() and sort.down:IsShown())
assert(sort.up.point[5]>0 and sort.down.point[5]<0 and sort.up.tint[1]==R.DS.rgba("textSecondary"))
sort:OnLeave()
assert(not R.DS.getTooltip():IsShown())
sort:OnClick()
assert(R.sortMode=="desc")
local action=findWidget(function(w) return w.caption and w.caption.text=="密语" and w.OnMouseDown end)
local tip=R.DS.getTooltip()
local owner=action:GetParent()
assert(menu:GetFrameLevel()>action:GetFrameLevel(), "menu must cover listing actions")
assert(not action.icon:IsShown())
assert(owner.number.fontSize==14 and owner.number.text=="4/5" and owner.note.fontSize==12)
assert(owner.number.w==58 and owner.number.point[2]+owner.number.w+8==owner.leader.point[2])
assert(owner.activity.text=="黑石塔下层")
local originalNames=owner.row.names
owner.row.names={"黑石塔下层","通灵学院","黑石塔上层"}
R.draw()
assert(owner.activity.text:find("黑石塔下层",1,true) and owner.activity.text:find("+2",1,true))
owner.row.names=originalNames
R.draw()
assert(owner.activity.text=="黑石塔下层")
local comp=owner.composition
assert(comp:IsShown())
for i,role in ipairs({"tank","heal","dps"}) do
    local slot=comp.slots[i]
    assert(slot.count.fontSize==14 and slot.count.text=="" and slot.second.text==(i==3 and "4" or "0"))
    assert(slot.icon.atlas=="groupfinder-icon-role-large-"..role and slot.icon:GetWidth()==21 and slot.icon:GetHeight()==21)
    assert(slot.count.point[2]==(i-1)*R.DS.size.roleSlot)
    assert(slot.count.align=="CENTER" and slot.icon.point[2]==slot.count)
    assert(slot.icon.point[4]==2*slot.count:GetWidth()+4)
end
do
    local originalWidth=methods.GetStringWidth
    function methods:GetStringWidth()
        if self.text=="8" then return 9.5 end
        return originalWidth(self)
    end
    local probe=R.DS.createRoleCounts(owner,{w=147,h=36})
    methods.GetStringWidth=originalWidth
    local slot=probe.slots[3]
    assert(slot.count:GetWidth()==10 and slot.second:GetWidth()==10)
    assert(slot.second.align=="CENTER" and slot.second.point[2]==slot.count.point[2]+10)
    for _,n in ipairs({1,8,12,40,0,"?"}) do
        probe:SetCounts({TANK=0,HEALER=0,DAMAGER=n})
        local text=tostring(n)
        assert(slot.count.text..slot.second.text==text)
        assert(slot.count.text==(#text==2 and text:sub(1,1) or ""))
        assert(slot.second.text==(#text==2 and text:sub(2,2) or text))
        assert(slot.icon.point[4]==2*10+4)
        assert(slot.icon.point[4]+slot.icon:GetWidth()<=R.DS.size.roleSlot)
    end
    probe:Hide()
end
local first=owner.row
do
    assert(owner.leader.w==118 and owner.leader.point[2]+118+6==owner.composition.point[2])
    assert(owner.activity.point[2]+owner.activity.w+8==owner.number.point[2])
    assert(not owner.leader.wrap and owner.note.wrap and owner.note.maxLines==2)
    local leader,comment=first.leader,first.comment
    first.leader="风吹过艾尔文森林-测试服务器"
    first.comment=string.rep("来个治疗，打完直接下一把。欢迎新手，组满就出发。",4)
    R.draw()
    owner:OnEnter()
    local function fullLine(text)
        return findWidget(function(w)
            return w.parent==tip and w:IsShown() and w.wrap and w.text==text and w.h==0
        end)
    end
    assert(fullLine(first.activity.name.."  ·  "..first.leader) and fullLine(first.comment))
    owner:OnLeave()
    first.leader,first.comment=leader,comment
    R.draw()
end
do
    local members, activity = first.members, first.activity
    LOCALIZED_CLASS_NAMES_MALE.PALADIN="圣骑士"
    LOCALIZED_CLASS_NAMES_MALE.PRIEST="牧师"
    first.members={
        {class="MAGE",role="DAMAGER",level=59,leader=true},
        {class="PRIEST",role="HEALER",level=60},
        {class="PALADIN",role="TANK",level=60},
        {class="MAGE"},
    }
    owner:OnEnter()
    local grid={}
    for _,w in ipairs(frames) do
        if w.parent==tip and w.cells and w:IsShown() then grid[#grid+1]=w end
    end
    assert(#grid==4 and grid[1].icon.atlas==R.DS.media.roleAtlas.TANK)
    for i,label in ipairs({"坦克","治疗","输出","未分配"}) do
        assert(grid[i].cells[1].text==label and grid[i].cells[3].align=="RIGHT")
    end
    assert(grid[3].cells[3].text=="59级" and grid[3].cells[4].text=="队长")
    assert(not grid[4].icon:IsShown() and grid[4].cells[3].text=="?级")
    local pooled=#frames
    owner:OnLeave(); owner:OnEnter()
    assert(#frames==pooled)
    first.activity=c
    owner:OnLeave(); owner:OnEnter()
    assert(grid[1].cells[1].text:find("法师",1,true) and grid[1].cells[2].text=="2")
    assert(grid[2].cells[3].text=="" and grid[2].cells[4].text=="")
    assert(not grid[1].icon:IsShown() and not grid[3]:IsShown())
    first.activity,first.members=activity,{}
    owner:OnLeave(); owner:OnEnter()
    assert(not grid[1]:IsShown())
    first.members=members
    owner:OnLeave()
    print("PASS grouped roster, leader, missing data, raid counts and tooltip reuse")
end
local raid={}
for k,v in pairs(first) do raid[k]=v end
raid.activity,raid.n,raid.roles=c,36,{TANK=2,HEALER=6,DAMAGER=28}
local bgActivity=R.activity(1118,"奥特兰克山谷",118,60,40)
local bg={}
for k,v in pairs(first) do bg[k]=v end
bg.activity,bg.n=bgActivity,12
local noteHeader=findWidget(function(w) return w.text=="说明" end)
local teamHeader=findWidget(function(w) return w.parent==noteHeader.parent and w.text=="团队" end)
local dungeonWidth=owner.note:GetWidth()
assert(dungeonWidth==329 and owner.intro.point[2]==action.point[2]+64,"reserve a separate introduction button")
R.selected,R.rows=c,{}
R.draw()
assert(teamHeader:IsShown() and noteHeader.point[2]>comp.point[2])
R.rows={raid}
R.draw()
assert(owner.note.point[2]==noteHeader.point[2] and owner.note:GetWidth()==dungeonWidth)
assert(owner.number.text=="36/40" and comp:IsShown())
assert(comp.slots[1].count.text..comp.slots[1].second.text=="2")
assert(comp.slots[2].count.text..comp.slots[2].second.text=="6")
assert(comp.slots[3].count.text..comp.slots[3].second.text=="28")
do
    local pin=R.pin
    R.selected,R.rows=nil,{}
    R.pin=function() return raid end
    R.draw()
    assert(teamHeader:IsShown() and owner.row==raid and comp:IsShown())
    R.pin=pin
end
R.selected,R.rows=bgActivity,{}
R.draw()
assert(not teamHeader:IsShown() and noteHeader.point[2]==comp.point[2])
R.rows={bg}
R.draw()
assert(owner.note.point[2]==noteHeader.point[2] and owner.note:GetWidth()==noteHeader:GetWidth())
assert(owner.note:GetWidth()>dungeonWidth)
assert(owner.number.text=="12/40" and not comp:IsShown())
R.selected,R.rows=a,{first}
R.draw()
assert(teamHeader:IsShown() and owner.note:GetWidth()==dungeonWidth)
assert(comp:IsShown() and owner.number.text=="4/5")
do
    local function button(label)
        return findWidget(function(w) return w.caption and w.caption.text==label end)
    end
    local function shownButton(label)
        return findWidget(function(w) return w.caption and w.caption.text==label and w:IsShown() end)
    end
    local before=#requests
    local tankPill,healPill=shownButton("坦克"),shownButton("治疗")
    local controls=tankPill.parent
    assert(not hasText("队伍筛选") and controls:IsShown())
    assert(controls.parent.h==38 and controls.point[2]==272)
    assert(tankPill:GetHeight()==24 and healPill:GetHeight()==24)
    assert(tankPill.roleIcon.atlas==R.DS.media.roleAtlas.TANK and tankPill.chevron:IsShown() and not tankPill.clearBtn:IsShown())
    assert(healPill.roleIcon.atlas==R.DS.media.roleAtlas.HEALER and healPill.chevron:IsShown() and not healPill.clearBtn:IsShown())
    assert(healPill.point[2]>tankPill.point[2]+tankPill:GetWidth())
    R.selected=nil
    R.draw(true)
    assert(not controls:IsShown() and not teamHeader:IsShown())
    R.selected=a
    R.draw(true)
    assert(controls:IsShown())
    tankPill:OnEnter()
    assert(tankPill._hovered and not tip:IsOwned(tankPill) and not tip:IsShown())
    tankPill:OnLeave()
    -- Open tank popover, verify single-open dismissal and selection.
    tankPill:OnClick()
    local noTank,hasTank=button("无坦克"),button("有坦克")
    local tankPop=noTank.parent
    assert(tankPop:IsOpen() and tankPill._state=="active")
    animate(.04)
    checkCaretProgress(tankPill.chevron.mask, 8, tankPop:GetAlpha())
    healPill:OnClick()
    local hasHeal=button("有治疗")
    local healPop=hasHeal.parent
    assert(healPop:IsOpen() and not tankPop:IsOpen())
    assert(R.dismissPanelOverlay() and not healPop:IsOpen())
    tankPill:OnClick()
    hasTank:OnClick()
    assert(not tankPop:IsOpen() and tankPill.caption.text=="有坦克" and tankPill._state=="active")
    assert(tankPill.clearBtn:IsShown() and not tankPill.chevron:IsShown())
    assert(not owner:IsShown() and summary.text=="0 / 1 条")
    assert(not showsLabel(controls,"清空"),"single active filter should not show Clear")
    tankPill:OnClick()
    noTank:OnClick()
    assert(tankPill.caption.text=="无坦克" and owner:IsShown() and summary.text=="1 / 1 条")
    healPill:OnClick()
    hasHeal:OnClick()
    assert(healPill.caption.text=="有治疗" and healPill.clearBtn:IsShown())
    assert(not showsLabel(controls,"清空"),"group filters should not show a toolbar Clear button")
    assert(not owner:IsShown() and summary.text=="0 / 1 条")
    R.status() -- a status tick must not replace the filtered empty state
    local clear=button("清空职责筛选")
    assert(clear:IsShown() and clear:GetParent():IsShown())
    local pin=R.pin
    local mine={}
    for key,value in pairs(first) do mine[key]=value end
    mine.key="my-party"
    R.pin=function() return mine end
    R.draw()
    assert(owner.row==mine and clear:GetParent():IsShown() and summary.text:find("另置顶 1"))
    assert(action.caption.text=="当前队伍" and not action._enabled)
    assert(action.caption.w==122 and not action.icon:IsShown())
    assert(owner.activity:GetHeight()==owner:GetHeight())
    owner:OnEnter(); animate(.05)
    assert(owner.accent:IsShown() and owner.statusHover:GetAlpha()>0 and owner.statusHover:GetAlpha()<1)
    assert(owner.statusHover.fill==table.concat({R.DS.rgba("rowPinnedHover")},","))
    owner:OnLeave(); animate(.2)
    assert(owner.statusHover:GetAlpha()==0 and not owner.intro:IsShown())
    R.pin=pin
    R.selected,R.rows=c,{raid}
    R.draw()
    assert(controls:IsShown() and tankPill:IsShown() and healPill:IsShown())
    assert(tankPill.caption.text=="坦克" and healPill.caption.text=="治疗")
    assert(tankPop:GetHeight()==104 and healPop:GetHeight()==152)
    assert(tankPop.items[4].caption.text=="2 人及以上" and healPop.items[6].caption.text=="4 人及以上")
    tankPill:OnClick()
    tankPop.items[4]:OnClick()
    healPill:OnClick()
    healPop.items[6]:OnClick()
    assert(tankPill.caption.text=="坦克 2+" and healPill.caption.text=="治疗 4+")
    assert(owner:IsShown() and tankPop.items[4].check:IsShown() and healPop.items[6].check:IsShown())
    healPill:OnClick()
    healPop.items[5]:OnClick()
    assert(not owner:IsShown() and clear:GetParent():IsShown())
    clear:OnClick()
    assert(owner:IsShown() and not tankPill.clearBtn:IsShown() and not healPill.clearBtn:IsShown())
    tankPill:OnClick()
    tankPop.items[4]:OnClick()
    R.selected,R.rows=bgActivity,{bg}
    R.draw()
    assert(not controls:IsShown() and owner.row==bg)
    R.selected,R.rows=c,{raid}
    R.draw()
    assert(tankPill.caption.text=="坦克 2+" and owner:IsShown())
    tankPill.clearBtn:OnClick()
    assert(owner.row==raid and not clear:GetParent():IsShown() and teamHeader:IsShown() and comp:IsShown())
    R.selected,R.rows=a,{first}
    R.draw()
    assert(tankPop:GetHeight()==80 and not tankPop.items[4]:IsShown())
    assert(healPill._state=="active" and not owner:IsShown())
    healPill.clearBtn:OnClick()
    assert(owner.row==first and tankPill._state=="active" and healPill._state~="active" and healPill.caption.text=="治疗")
    assert(not showsLabel(controls,"清空"))
    tankPill:OnClick()
    hasTank:OnClick()
    assert(not owner:IsShown())
    clear:OnClick()
    assert(owner.row==first and not clear:GetParent():IsShown() and tankPill.caption.text=="坦克")
    healPill:OnClick()
    button("无治疗"):OnClick()
    tankPill:OnClick()
    noTank:OnClick()
    assert(not showsLabel(controls,"清空") and summary.text=="1 / 1 条")
    tankPill.clearBtn:OnClick()
    assert(tankPill.caption.text=="坦克" and healPill.caption.text=="无治疗" and summary.text=="1 / 1 条")
    healPill.clearBtn:OnClick()
    assert(tankPill.caption.text=="坦克" and healPill.caption.text=="治疗")
    assert(not tankPill.clearBtn:IsShown() and not healPill.clearBtn:IsShown())
    assert(summary.text=="共 1 条" and #requests==before)
    print("PASS compact role pills, popover menu, clear buttons, local redraw, empty reset, pinned exception and independent raid counts")
end
do
    local team,before=owner.row,#requests
    local original=team.leader
    for _,candidate in ipairs({
        {n=1,leader="独行 玩家"}, {n=5,leader="|Kt123|k"}, {n=5,leader=""},
        {n=5,leader="自己 队伍",own=true}, {n=5,leader="已下架 队伍",delisted=true},
        {n=5,leader="自己 队伍",pinned=true},
    }) do assert(not R.canBlockLeader(candidate)) end
    team.leader="大橘 黑石山"
    local function rightClick()
        owner:OnMouseDown("RightButton")
        owner:OnClick("RightButton")
    end
    local oldCursor=GetCursorPosition
    local x,y=930,-90
    GetCursorPosition=function() return x,y end
    rightClick()
    animate(.25)
    local confirm=findWidget(function(w) return w.caption and w.caption.text=="屏蔽队长" end)
    local popup=confirm.parent
    assert(popup:IsShown() and popup.title.text==team.leader)
    assert(owner.bg.fill==table.concat({R.DS.rgba("rowHover")},",") and action._parentHovered)
    assert(confirm._variant=="menuItemDanger" and popup:GetFrameLevel()>action:GetFrameLevel())
    assert(popup.point[4]+popup.w<=920 and -popup.point[5]+popup.h<=590)
    assert(popup.manageItem.meta.text=="" and popup.manageItem._variant=="menuItem")
    popup.over=true
    mouseDown()
    assert(popup:IsShown())
    popup.over=false
    local openY=popup.point[5]
    mouseDown()
    animate(.07)
    assert(not popup:IsOpen() and popup:IsShown() and popup:GetAlpha()>0 and popup:GetAlpha()<1)
    assert(popup.point[5]~=openY and not confirm.mouseEnabled and not popup.OnKeyDown)
    confirm:OnClick()
    animate(.25)
    assert(not popup:IsShown() and not next(R.db.blockedLeaders))
    x,y=15,490
    rightClick()
    animate(.25)
    assert(popup:IsShown() and popup.point[4]>=6 and -popup.point[5]>=6)
    panelEscape(popup)
    animate(.05)
    assert(not popup:IsOpen() and popup:GetAlpha()>0 and popup:GetAlpha()<1)
    rightClick()
    animate(.25)
    assert(popup:IsOpen() and popup:GetAlpha()==1 and confirm.mouseEnabled)
    panelEscape(popup)
    animate(.2)
    assert(not popup:IsShown())
    R.db.blockedLeaders["测试 名单"]=true
    rightClick()
    assert(popup.manageItem.meta.text=="1")
    local muted=popup.manageItem.meta.textColor
    popup.manageItem:OnEnter()
    assert(popup.manageItem.meta.textColor~=muted)
    popup.manageItem:OnClick()
    assert(popup.manageItem.meta.textColor==muted)
    animate(.25)
    local dialog=findWidget(function(w) return w.w==468 and w:IsShown() end)
    local footer=findWidget(function(w)
        return w.parent==summary.parent and w.caption and w.caption.text:find("屏蔽名单",1,true)
    end)
    assert(not popup:IsShown() and dialog.h<432 and hasText("测试 名单"))
    local smallHeight=dialog.h
    R.dismiss()
    assert(not R.blockedModal:IsOpen())
    R.db.blockedLeaders["测试 名单"]=nil
    for i=1,10 do R.db.blockedLeaders[("测试 %02d"):format(i)]=true end
    footer:OnEnter()
    assert(footer._hovered and not tip:IsOwned(footer) and not tip:IsShown())
    footer:OnLeave()
    footer:OnClick()
    animate(.25)
    assert(dialog:IsShown() and dialog.h>smallHeight)
    local modal=R.blockedModal
    assert(modal.subbar:IsShown() and modal.scroll.track:IsShown() and modal.scroll.view.h==8*36)
    do
        local row=modal.rows[1]
        local remove=row.unblockBtn
        local function fill(token) return table.concat({R.DS.rgba(token)},",") end
        local idle,ink,button=row.bg.fill,row.name.textColor,remove.bg.fill
        assert(row._variant=="menuItem" and row.cells[1]==row.name and not row.accent)
        assert(remove._variant=="rowAction" and remove.face~=remove and remove.caption.point[2]==remove.face)
        row.name.naturalWidth=row.name.w+8
        row:OnEnter()
        assert(tip:IsOwned(row) and row.bg.fill==idle and remove.bg.fill==button)
        animate(R.DS.motion.row/3)
        local mid=row.bg.fill
        assert(mid~=idle and mid~=fill("rowHover") and row.name.textColor~=ink and remove.bg.fill~=button)
        modal:Refresh(true)
        assert(row.bg.fill==mid and tip:IsOwned(row))
        animate(R.DS.motion.row)
        assert(row.bg.fill==fill("rowHover") and remove.bg.fill==fill("accentTint"))
        row:OnLeave()
        remove:OnEnter()
        animate(R.DS.motion.row)
        assert(row.bg.fill==fill("rowHover") and remove.bg.fill==fill("accentSoft"))
        assert(remove.border.top.fill==fill("borderFocus"))
        remove.face:Show()
        local anchor=remove.point
        remove:OnMouseDown("LeftButton")
        animate(.04)
        assert(remove.pressedName=="测试 01" and remove.face.point[5]<0 and remove.point==anchor)
        -- Slot 1 is rebound to the tenth leader without seeing a mouse-up.
        modal.scroll.view:OnMouseWheel(-2)
        assert(modal.scroll:GetScroll()==72 and #modal.rows<=9)
        assert(row.nameKey=="测试 10" and not remove.pressedName and remove:IsShown())
        assert(not row._hovered and not remove._hovered and not remove._parentHovered and not tip:IsOwned(row))
        assert(not remove.face.OnUpdate and remove.face.point[5]==0 and row.bg.fill==idle and remove.bg.fill==button)
        remove:OnMouseUp("LeftButton")
        remove:OnClick()
        animate(.25)
        assert(row.name.textColor==ink and row.bg.fill==idle and remove.bg.fill==button)
        assert(R.db.blockedLeaders["测试 01"] and R.db.blockedLeaders["测试 10"])
        row.name.naturalWidth=nil
        R.DS.setReducedMotion(true)
        remove:OnEnter()
        assert(row.bg.fill==fill("rowHover") and remove.bg.fill==fill("accentSoft"))
        remove:OnLeave()
        assert(row.bg.fill==idle and remove.bg.fill==button)
        R.DS.setReducedMotion(false)
        print("PASS RALLYCALL-55 blocked rows, unblock handoff, interrupted press and recycled names")
    end
    local search=modal.searchBox.edit
    do
        local shade=modal.shade
        local function checkClosing()
            assert(not modal:IsOpen() and shade:IsShown() and modal.blocker:IsShown() and not shade.OnKeyDown)
            animate(.06)
            assert(shade:GetAlpha()>0 and shade:GetAlpha()<1 and dialog.point[5]>0 and dialog:GetScale()<1)
        end
        modal.closeBtn:OnClick()
        checkClosing()
        local partial=shade:GetAlpha()
        footer:OnClick()
        assert(modal:IsOpen() and shade:GetAlpha()==partial and not modal.blocker:IsShown())
        animate(.2)
        assert(shade:GetAlpha()==1 and dialog.point[5]==0 and not shade.OnUpdate)
        -- Foreign focus protects both layers. Focus in this dialog is released first.
        local focus=UIParent
        function GetCurrentKeyBoardFocus() return focus end
        panelEscape(shade)
        assert(modal:IsOpen())
        focus=search
        function search:ClearFocus() focus=nil end
        panelEscape(shade)
        assert(not focus and modal:IsOpen())
        search.ClearFocus,GetCurrentKeyBoardFocus=nil,nil
        for _,dismiss in ipairs({
            function() panelEscape(shade) end,
            function() search:OnEscapePressed() end,
            function() shade:OnMouseDown() end,
            function() mouseDown() end,
            function() footer:OnClick() end,
        }) do
            dismiss()
            checkClosing()
            animate(.2)
            assert(not shade:IsShown() and not shade.OnUpdate)
            footer:OnClick()
            animate(.2)
        end
        modal.closeBtn:OnClick()
        R.dismiss()
        assert(not shade:IsShown() and not shade.OnUpdate)
        footer:OnClick()
        animate(.2)
    end
    local oldCombat=InCombatLockdown
    InCombatLockdown=function() return true end
    search:OnEscapePressed()
    assert(not modal:IsOpen())
    footer:OnClick()
    assert(modal:IsOpen() and not modal.shade.OnKeyDown)
    panelEscape(modal.shade)
    assert(not modal:IsOpen())
    InCombatLockdown=oldCombat
    footer:OnClick()
    search:SetText("%[")
    assert(modal.emptyState:IsShown() and #modal.shown==0 and R.db.blockedLeaders["测试 10"])
    assert(modal.emptyState.subtitle.text=="")
    assert(modal.emptyState.title.point[3]==11-math.floor(modal.emptyState.h/2))
    assert(modal.emptyState.subtitle.maxLines==2 and modal.emptyState.subtitle.h>=32)
    assert(modal.searchBox.clearBtn.w==20 and modal.searchBox.clearBtn.h==20)
    modal.searchBox.clearBtn:OnEnter()
    assert(modal.searchBox._clearHover)
    modal.searchBox.clearBtn:OnClick()
    assert(not modal.searchBox._clearHover)
    search:SetText("试 01")
    local remove=modal.rows[1].unblockBtn
    remove:OnEnter()
    remove:OnMouseDown("LeftButton")
    animate(.04)
    assert(remove.face.point[5]<0)
    search:SetText("试 10")
    assert(not remove.pressedName and not remove._hovered and remove.face.point[5]==0 and not remove.face.OnUpdate)
    remove:OnClick()
    assert(R.db.blockedLeaders["测试 01"] and R.db.blockedLeaders["测试 10"])
    assert(#modal.shown==1 and remove.nameKey=="测试 10")
    local bulk=modal.footer
    assert(bulk:IsShown() and bulk.hint.text=="")
    assert(bulk.clear:IsShown() and bulk.clear.caption.text=="全部解除（10 位）")
    local function checkBulkLayout(button)
        assert(button.caption.align=="CENTER" and button.caption.w==button.w)
        assert(button.w==math.ceil(button.caption:GetUnboundedStringWidth())+20)
        assert(button.point[2]+button.w==remove.point[2]+remove.w)
        assert(bulk.hint.point[2]+bulk.hint.w<button.point[2])
    end
    checkBulkLayout(bulk.clear)
    bulk.clear:OnClick()
    assert(not next(R.db.blockedLeaders) and footer.countLabel.text=="(0)")
    assert(bulk.undo:IsShown() and not bulk.clear:IsShown() and search:GetText()=="")
    assert(bulk:IsShown() and bulk.hint.text=="已解除 10 位队长的屏蔽")
    assert(modal.emptyState.subtitle.text=="右键队伍可屏蔽队长")
    assert(modal.emptyState.title.point[3]==24-math.floor(modal.emptyState.h/2))
    checkBulkLayout(bulk.undo)
    local expire=timers[#timers]
    assert(expire.at==now+8)
    modal.closeBtn:OnClick()
    R.db.blockedLeaders["新增 队长"]=true
    footer:OnClick()
    bulk.undo:OnClick()
    assert(#modal.shown==11 and R.db.blockedLeaders["新增 队长"])
    search:SetText("新增")
    remove:OnMouseDown("LeftButton")
    remove:OnClick()
    search:SetText("")
    assert(#modal.shown==10 and not bulk.undo:IsShown() and bulk.clear:IsShown())
    expire.fn()
    assert(#modal.shown==10)
    search:SetText("试 10")
    local function unblockFirst()
        remove:OnMouseDown("LeftButton")
        remove:OnClick()
    end
    unblockFirst()
    assert(not R.db.blockedLeaders["测试 10"] and search:GetText()=="")
    assert(not modal.subbar:IsShown() and #modal.shown==9)
    for i=1,8 do unblockFirst() end
    assert(bulk.clear.caption.text=="全部解除（1 位）")
    checkBulkLayout(bulk.clear)
    bulk.clear:OnClick()
    timers[#timers].fn()
    assert(not bulk.undo:IsShown() and not bulk.clear:IsShown())
    assert(not bulk:IsShown() and bulk.hint.text=="")
    bulk.undo:OnClick()
    assert(not next(R.db.blockedLeaders) and hasText("暂无屏蔽的队长"))
    assert(footer.countLabel.text=="(0)" and modal.emptyState:IsShown())
    panelEscape(modal.shade)
    assert(not modal:IsOpen())
    footer:OnClick()
    modal.shade:OnMouseDown()
    assert(not R.blockedModal:IsOpen() and #requests==before)
    print("PASS shared blocked leaders modal, adaptive height, literal search, ten-to-nine transition and empty state")
    rightClick()
    assert(popup.manageItem.meta.text=="")
    GetCursorPosition=oldCursor
    team.leader="大橘 暴风城"
    confirm:OnClick()
    animate(.25)
    assert(not next(R.db.blockedLeaders))
    owner:OnMouseDown("RightButton")
    team.leader="大橘 黑石山"
    owner:OnClick("RightButton")
    assert(not confirm.parent:IsShown())
    rightClick()
    confirm:OnClick()
    assert(RallyCallDB.blockedLeaders[team.leader] and not owner.row and summary.text=="共 0 条")
    local other=row(team.key,team.n,5,1)
    other.created,other.roles,other.class,other.leader=team.created,team.roles,team.class,"大橘 暴风城"
    assert(not R.patchRows({other},{team}) and not R.patchRows({team},{other}))
    other.key="other"
    local again=row("relisted",3,5,2)
    again.leader=team.leader
    local visible,stats=R.visible({team,other,again},nil,"latest",nil,true)
    assert(#visible==1 and visible[1]==other and stats.total==1)
    again.delisted=true
    assert(#R.visible({again},nil,"latest",nil,true)==0)
    assert(R.visible({},again,"latest",nil,true)[1]==again)
    again.own=true
    assert(R.visible({again},nil,"latest",nil,true)[1]==again)
    local solo=row("solo",1,5,1)
    solo.leader,solo.roles,solo.class=team.leader,{},"MAGE"
    assert(R.players({solo},nil,{}, {})[1]==solo)
    local undo=findWidget(function(w) return w.caption and w.caption.text=="已屏蔽 大橘 黑石山 · 撤销" end)
    assert(undo:IsShown())
    undo:OnClick()
    assert(not next(R.db.blockedLeaders) and owner.row==team and not undo:IsShown() and #requests==before)
    local function blockAs(name)
        team.leader=name
        rightClick()
        confirm:OnClick()
        local timer=timers[#timers]
        assert(timer.at==now+8 and undo:IsShown())
        return timer
    end
    local longName=string.rep("风",12).." "..string.rep("月",12)
    blockAs(longName)
    assert(undo.caption.text:find("… · 撤销",1,true))
    assert(undo.caption:GetUnboundedStringWidth()<=undo.caption.w and undo.nameKey==longName)
    assert(hasText("当前活动的队伍均已被屏蔽") and hasText("点击底栏「屏蔽名单」"))
    undo:OnClick()
    assert(not next(R.db.blockedLeaders) and owner.row==team)
    local firstTimer=blockAs("首次 队长")
    R.db.blockedLeaders[team.leader]=nil
    R.draw()
    local secondTimer=blockAs("再次 队长")
    firstTimer.fn()
    assert(undo:IsShown() and undo.nameKey==team.leader)
    secondTimer.fn()
    assert(not undo:IsShown() and summary:IsShown())
    R.db.blockedLeaders[team.leader]=nil
    team.leader=original
    R.draw()
    print("PASS full leader identity, stale clicks, relisting, leader changes, pinned and solo exceptions, undo")
end
local edge=0
for _,cell in ipairs({owner.activity,owner.number,owner.leader,owner.composition,owner.note,action,owner.intro}) do
    assert(cell.point[2]>=edge)
    edge=cell.point[2]+cell:GetWidth()
end
assert(action.w==58 and owner.intro.w==58 and edge==owner:GetWidth()-R.DS.space.lg)
assert(edge<=owner:GetWidth() and owner.note:GetWidth()>=329)
for text,cell in pairs({["活动"]=owner.activity,["队长"]=owner.leader,["团队"]=owner.composition,["说明"]=owner.note,["联系"]=action}) do
    local header=findWidget(function(w) return w.parent==noteHeader.parent and w.text==text end)
    assert(header.point[2]==cell.point[2])
end
assert(sort.point[2]+sort.caption.point[2]==owner.number.point[2])
local function clickRow(w)
    w:OnMouseDown("LeftButton")
    w:OnClick("LeftButton")
end
local function checkFullTransition(previous)
    local team = owner.row
    local n = team.n
    team.n = team.activity.max
    R.draw(); animate(0.2)
    assert(owner.row==team and not owner.statusTag:IsShown() and owner.number.text=="5/5")
    local alpha=owner.mask:GetAlpha()
    assert(alpha==previous and action:IsShown() and action._enabled and action.caption.text=="密语")
    clickRow(owner); animate(0.2)
    assert(owner.mask:GetAlpha()~=alpha)
    clickRow(owner); animate(0.2)
    assert(owner.mask:GetAlpha()==alpha)
    team.n = n
    R.draw(); animate(0.2)
    assert(not owner.statusTag:IsShown() and owner.mask:GetAlpha()==previous)
end
checkFullTransition(0)
clickRow(owner)
animate(0.06)
assert(owner.mask:GetAlpha()>0 and owner.mask:GetAlpha()<0.58)
clickRow(owner); animate(0.2)
assert(owner.mask:GetAlpha()==0)
clickRow(owner); animate(0.2)
local dark=owner.mask:GetAlpha()
assert(dark>0.5 and owner.dimMark:IsShown())
local anchor=owner.mask.point
assert(anchor[1]=="BOTTOMRIGHT" and anchor[2]==owner and anchor[3]=="BOTTOMRIGHT" and anchor[4]==0)
assert(owner.composition:GetFrameLevel()<owner.mask:GetFrameLevel())
assert(owner.mask:GetFrameLevel()<action:GetFrameLevel() and action:GetAlpha()==0.76)
checkFullTransition(dark)
local function checkDimHover()
    local rowFill,buttonFill=owner.bg.fill,action.bg.fill
    for _,control in ipairs({owner,action}) do
        control:OnEnter()
        assert(action.bg:GetAlpha()==1 and tip:IsOwned(owner))
        animate(0.2)
        assert(owner.bg.fill==rowFill and owner.mask:GetAlpha()==dark)
        assert(action.bg.fill==buttonFill and action:GetAlpha()==0.76)
        control:OnLeave()
        animate(0.2)
    end
end
checkDimHover()
clickRow(owner); animate(0.2)
local function checkResultRowMotion(owner)
    local action,secondary=owner.action,owner.intro or owner.invite
    local function fill(name) return table.concat({R.DS.rgba(name)},",") end
    local idle,ink,button=owner.bg.fill,owner.activity.textColor,action.bg.fill
    local rowTime=R.DS.motion.row
    assert(owner._variant=="menuItem" and owner._kind=="normal")
    owner:OnEnter()
    assert(owner.bg.fill==idle and action.bg.fill==button,"row hover must not jump")
    animate(rowTime/3)
    local mid=owner.bg.fill
    assert(mid~=idle and mid~=fill("rowHover") and owner.activity.textColor~=ink)
    assert(action.bg.fill~=button and action.bg.fill==secondary.bg.fill)
    R.repaint(owner.row.key)
    assert(owner.bg.fill==mid,"same listing repaint interrupted hover")
    owner:OnLeave()
    assert(owner.bg.fill==mid)
    animate(.03)
    assert(owner.bg.fill~=mid and owner.bg.fill~=idle)
    owner:OnEnter()
    animate(rowTime)
    assert(owner.bg.fill==fill("rowHover") and not owner.accent:IsShown())
    assert(action.bg.fill==fill("accentTint") and secondary.bg.fill==action.bg.fill)
    for _,control in ipairs({action,secondary}) do
        local other=control==action and secondary or action
        assert(control._variant=="rowAction" and control.face~=control and not control.face.mouseEnabled)
        local anchor=control.point
        owner:OnLeave()
        control:OnEnter()
        animate(rowTime)
        assert(owner.bg.fill==fill("rowHover") and other.bg.fill==fill("accentTint"))
        assert(control.bg.fill==fill("accentSoft") and control.border.top.fill==fill("borderFocus"))
        assert(tip:IsOwned(control==owner.intro and control or owner))
        control.face:Show() -- The mock only animates explicitly shown frames.
        control:OnMouseDown("LeftButton")
        animate(.04)
        assert(control.face.point[5]<0 and control.caption.point[2]==control.face and control.point==anchor)
        control:OnMouseUp("LeftButton")
        control:OnLeave()
        owner:OnEnter()
        animate(.1); animate(.2)
        assert(control.face.point[5]==0 and not control.face.OnUpdate and control.bg.fill==other.bg.fill)
    end
    owner:OnLeave()
    animate(rowTime)
    assert(owner.bg.fill==idle and owner.activity.textColor==ink and action.bg.fill==button)
    R.DS.setReducedMotion(true)
    secondary:OnEnter()
    assert(owner.bg.fill==fill("rowHover") and secondary.bg.fill==fill("accentSoft"))
    secondary:OnLeave()
    assert(owner.bg.fill==idle and secondary.bg.fill==button)
    R.DS.setReducedMotion(false)
    local row=owner.row
    row.fresh=GetTime()
    R.repaint(row.key)
    owner:OnEnter(); animate(rowTime)
    assert(owner.accent:IsShown() and owner.statusHover:GetAlpha()==1 and owner.statusHover.fill==fill("rowFreshHover"))
    owner:OnLeave(); animate(.03)
    row.fresh=nil
    R.repaint(row.key)
    assert(owner.statusHover:GetAlpha()==0 and owner.bg.fill==idle)
    animate(rowTime)
    assert(action.bg.fill==button and secondary.bg.fill==button)
end
checkResultRowMotion(owner)
print("PASS RALLYCALL-55 table row motion, reversal, button handoff and fixed hit targets")
do
    local team,intro=owner.row,owner.intro
    local idle,ink,button=owner.bg.fill,owner.activity.textColor,action.bg.fill
    local leader=team.leader
    action:OnEnter()
    action:OnMouseDown("LeftButton")
    animate(.04)
    team.leader="替换队长"
    R.repaint(team.key)
    assert(not action.target and not tip:IsOwned(owner) and not action.face.OnUpdate and action.face.point[5]==0)
    assert(owner.bg.fill==idle and action.bg.fill==button and intro.bg.fill==button)
    team.leader=leader
    R.repaint(team.key)
    intro:OnEnter()
    intro:OnMouseDown("RightButton")
    animate(.04)
    R.db.showIntro=false
    R.draw(); animate(.2)
    assert(not intro.target and not tip:IsOwned(intro) and not intro.face.OnUpdate)
    assert(owner.bg.fill==idle and action.bg.fill==button)
    R.db.showIntro=true
    R.draw()
    assert(intro:IsShown() and intro.face.point[5]==0 and intro.bg.fill==button)
    owner:OnEnter(); animate(.05); owner:OnLeave()
    local key=team.key
    team.key="recycled-team"
    R.repaint(team.key)
    assert(owner.bg.fill==idle and intro.bg.fill==button and action.bg.fill==button)
    animate(.2)
    assert(owner.bg.fill==idle and owner.activity.textColor==ink)
    team.key=key
    R.repaint(key)
    print("PASS RALLYCALL-55 interrupted listing presses, leader replacement and hiding introduction")
end
clickRow(owner); animate(0.2)
assert(owner.mask:GetAlpha()==dark)
local function copyRow(row)
    local copy={}
    for k,v in pairs(row) do copy[k]=v end
    return copy
end
local originalRow=R.rows[1]
do
    local view=owner:GetParent():GetParent()
    local height=owner:GetHeight()
    local visible=view:GetHeight()/height
    assert(height==36 and visible==13 and R.panel:GetHeight()==604)
    assert(action:GetHeight()==24 and -action.point[3]*2+action:GetHeight()==height)
    assert(owner.note:GetHeight()>=34 and owner.note:GetHeight()-2*owner.note.point[3]==height)
    local saved=R.rows
    R.rows={}
    for i=1,visible+1 do
        local entry=copyRow(originalRow)
        entry.key="scroll-"..i
        R.rows[i]=entry
    end
    R.draw(true)
    view:OnMouseWheel(-1)
    assert(view:GetVerticalScroll()==height)
    view:OnMouseWheel(-1)
    assert(view:GetVerticalScroll()==height)
    R.rows=saved
    R.draw(true)
    assert(view:GetVerticalScroll()==0)
    print("PASS compact viewport, two-line notes, centered actions and whole-row scrolling")
end
local other=copyRow(originalRow)
other.key,other.n,other.created="team2",2,originalRow.created+1
R.rows={copyRow(originalRow),other}
R.draw()
assert(owner.mask:GetAlpha()==dark)
do
    local reading=findWidget(function(w) return w.row==other and w.action end)
    local full=copyRow(originalRow)
    full.n=5
    R.rows={full,copyRow(other)}
    R.draw(); animate(0.2)
    assert(owner.row==full and not owner.statusTag:IsShown())
    assert(reading.row.key==other.key and not reading.statusTag:IsShown())
    R.rows={copyRow(originalRow),other}
    R.draw(); animate(0.2)
    assert(reading.row==other and owner.mask:GetAlpha()==dark)
    print("PASS filling and reopening the preceding listing preserves the reading row")
end
owner:OnMouseDown("LeftButton")
sort:OnClick()
owner:OnClick("LeftButton")
local second=findWidget(function(w) return w.row and w.row.key==originalRow.key and w.action end)
assert(owner.row==other and owner.mask:GetAlpha()==0 and second.mask:GetAlpha()==dark)
clickRow(owner); animate(0.2)
assert(owner.mask:GetAlpha()==dark and second.mask:GetAlpha()==dark)
clickRow(owner); animate(0.2)
assert(owner.mask:GetAlpha()==0)
R.rows={originalRow}
sort:OnClick()
assert(owner.mask:GetAlpha()==dark)
action:OnEnter()
assert(tip:IsOwned(owner) and tip.point[4]>owner:GetRight())
action:OnLeave()
assert(not tip:IsShown())
owner.left,owner.top=600,50
local beforeHover=#frames
action:OnEnter()
assert(tip.point[4]+tip:GetWidth()<=owner:GetLeft() and tip.point[5]>=tip:GetHeight())
assert(#frames==beforeHover)
action:OnMouseDown()
action:OnClick()
assert(not tip:IsShown(),"dismiss detail when opening private chat")
action:OnLeave()
assert(target=="大橘-一区" and not R.contacted(R.rows[1]) and owner.mask:GetAlpha()==dark)
fire("CHAT_MSG_WHISPER_INFORM","hello","其他人")
assert(not R.contacted(R.rows[1]))
fire("CHAT_MSG_WHISPER_INFORM","hello","大橘-一区")
assert(R.contacted(R.rows[1]))
assert(action.icon:IsShown() and action.caption.text=="密语")
checkDimHover()
checkArtwork()
do
    local intro = owner.intro
    assert(intro._variant=="rowAction" and intro._variant==action._variant)
    local function checkFooter()
        for _,w in ipairs(frames) do
            if w.parent==summary.parent and w.caption then
                assert(w.caption.text~=R.L("INTRO_WRITE") and not w.caption.text:find("^自荐："))
            end
        end
    end
    checkFooter()
    local function click(button)
        intro:OnMouseDown(button)
        intro:OnClick(button)
    end
    local originalName, originalGUID = info.leaderName, UnitGUID
    local originalChat, sent = C_ChatInfo, {}
    C_ChatInfo={SendChatMessage=function(text,kind,language,to)
        assert(kind=="WHISPER" and not language)
        sent[#sent+1]={text=text,to=to}
    end}
    local team = owner.row
    local originalKey=team.key
    info.partyGUID,team.key="intro-test","intro-test"
    info.leaderName,team.leader="风行者 小雨","风行者 小雨"
    R.repaint(team.key)
    assert(intro:GetFrameLevel()>owner.mask:GetFrameLevel() and intro._enabled and not intro.icon:IsShown())
    assert(R.introduction()=="")
    assert(intro.bg.fill==action.bg.fill and intro.caption.textColor==action.caption.textColor)
    intro:OnEnter()
    assert(tip:IsOwned(intro) and hasText("尚未填写自我介绍"))
    intro:OnLeave()
    click("LeftButton")
    animate(.2)
    local edit=findWidget(function(w) return w.kind=="EditBox" and w.multiLine end)
    local dialog=edit.parent.parent
    local shade=dialog.parent
    local function control(text)
        return findWidget(function(w) return w.parent==dialog and w.caption and w.caption.text==text end)
    end
    checkFooterActions(control("保存"),control("取消"),control("清空"),242)
    assert(shade:IsShown() and edit:GetText()=="" and edit.maxLetters==80 and edit.maxBytes==255)
    local count=findWidget(function(w) return w.parent==dialog and w.text=="0/80" end)
    local hint=findWidget(function(w) return w.parent==dialog and w.text==R.L("INTRO_SAVE_HINT") end)
    UnitGUID=function() return nil end
    control("保存"):OnClick()
    assert(hint.text==R.L("INTRO_INVALID") and shade:IsShown())
    UnitGUID=originalGUID
    control("取消"):OnClick()
    animate(.2)
    click("LeftButton")
    animate(.2)
    assert(hint.text==R.L("INTRO_SAVE_HINT") and count.text=="0/80")
    edit:SetText("priest / warrior")
    assert(count.text=="16/80" and edit:GetText()=="priest / warrior")
    edit:SetText("a\rb\r\nc\nd")
    assert(edit:GetText()=="a b c d" and count.text=="7/80")
    function edit:GetCursorPosition() return self.cursor end
    function edit:SetCursorPosition(offset) self.cursor=offset end
    edit.cursor=#"中\r\n"
    edit:SetText("中\r\npriest")
    assert(edit.cursor==#"中 " and edit:GetText()=="中 priest" and count.text=="8/80")
    local guide=findWidget(function(w) return w.text=="在「设置 → 自荐」中可改为直接发送，或隐藏自荐按钮。" end)
    assert(guide:IsShown() and guide.point[3]==-23 and guide.fontSize==R.DS.type.caption.size)
    edit:SetText("  奶牧\n还缺治疗吗？  ")
    control("保存"):OnClick()
    animate(.2)
    assert(not shade:IsShown() and R.introduction()=="奶牧 还缺治疗吗？" and #sent==0)
    checkFooter()
    UnitGUID=function() return "Player-2" end
    assert(R.introduction()=="" and R.saveIntroduction("战士"))
    assert(not R.saveIntroduction(string.rep("中",81)) and R.introduction()=="战士")
    assert(not R.saveIntroduction(string.rep("🙂",63).."||") and R.introduction()=="战士")
    assert(R.saveIntroduction("   /1 priest/dps ") and R.introduction()=="／1 priest/dps")
    R.db.introductions["Player-2"]=" /w another test"
    assert(R.introduction()=="／w another test")
    assert(R.saveIntroduction(string.rep("中",80)) and R.chatLength(R.introduction())==80)
    UnitGUID=originalGUID
    click("RightButton");animate(.2)
    assert(shade:IsShown() and edit:GetText()=="奶牧 还缺治疗吗？")
    control("清空"):OnClick()
    assert(edit:GetText()=="")
    control("取消"):OnClick();animate(.2)
    assert(R.introduction()=="奶牧 还缺治疗吗？" and #sent==0)
    intro:OnMouseDown("LeftButton")
    info.leaderName,team.leader="替换队长","替换队长"
    intro:OnClick("LeftButton")
    team.leader="风行者 小雨"
    info.leaderName="另一人"
    click("LeftButton")
    info.leaderName=team.leader
    info.isDelisted=true
    click("LeftButton")
    info.isDelisted=false
    info.numMembers=1
    click("LeftButton")
    info.numMembers=4
    assert(#sent==0)
    assert(R.db.showIntro and not R.db.directIntro)
    local previousChat=ChatFrameUtil
    local box=CreateFrame("EditBox")
    function box:SetTellTarget(name) self.nameTarget=name end
    function box:GetTellTarget() return self.nameTarget end
    function box:SetChatType(kind) self.chatType=kind end
    function box:GetChatType() return self.chatType end
    function box:SetCursorPosition(offset) self.cursor=offset end
    box:SetText("")
    local activeBox
    local oldRealm=GetNormalizedRealmName
    GetNormalizedRealmName=function() return "一区" end
    ChatFrameUtil={
        ChooseBoxForSend=function() return box end,
        ActivateChat=function(chosen) activeBox=chosen end,
        GetActiveWindow=function() return activeBox end,
    }
    activeBox=CreateFrame("EditBox")
    activeBox:SetText("另一个窗口的草稿")
    click("LeftButton")
    assert(activeBox~=box and activeBox:GetText()=="另一个窗口的草稿" and R.message==R.L("INTRO_DRAFT_BUSY"))
    activeBox=nil
    box:SetText("暂时失焦的草稿")
    click("LeftButton")
    assert(not activeBox and box:GetText()=="暂时失焦的草稿" and R.message==R.L("INTRO_DRAFT_BUSY"))
    -- Even an identical message belongs to the player if RallyCall did not draft it.
    activeBox=box
    box:SetChatType("WHISPER")
    box:SetTellTarget("另一位队长")
    box:SetText(R.introduction())
    click("LeftButton")
    assert(box:GetTellTarget()=="另一位队长" and R.message==R.L("INTRO_DRAFT_BUSY"))
    box:SetText("")
    box:SetChatType("SAY")
    local activate=ChatFrameUtil.ActivateChat
    ChatFrameUtil.ActivateChat=function(chosen) chosen:SetChatType("PARTY") end
    click("LeftButton")
    assert(#sent==0 and box:GetText()=="" and box:GetChatType()=="SAY" and box:GetTellTarget()=="另一位队长")
    ChatFrameUtil.ActivateChat=activate
    click("LeftButton")
    assert(#sent==0 and activeBox==box and box:GetChatType()=="WHISPER")
    assert(box:GetTellTarget()=="风行者 小雨" and box:GetText()==R.introduction() and box.cursor==#R.introduction())
    assert(not R.introState(team) and not intro.icon:IsShown())
    box:OnEscapePressed()
    box:SetText("")
    fire("CHAT_MSG_WHISPER_INFORM","unrelated",team.leader)
    assert(not R.introState(team))
    click("LeftButton")
    activeBox=nil
    box:OnEditFocusLost()
    box:SetText("")
    fire("CHAT_MSG_WHISPER_INFORM","unrelated",team.leader)
    assert(not R.introState(team))
    -- An abandoned edit can still have text when the next chat gains focus.
    click("LeftButton")
    activeBox=nil
    box:OnEditFocusLost()
    advance(.05)
    activeBox=box
    box:SetText("普通密语")
    box:OnEnterPressed()
    fire("CHAT_MSG_WHISPER_INFORM","普通密语",team.leader)
    assert(not R.introState(team))
    box:SetText("")
    -- Some chat addons change the recipient in response to SetText.
    local setText=box.SetText
    box.SetText=function(self,text)
        setText(self,text)
        if text~="" then self:SetTellTarget("意外目标") end
    end
    click("LeftButton")
    assert(box:GetText()=="" and box:GetTellTarget()==team.leader and #sent==0)
    box.SetText=setText
    click("LeftButton")
    box:SetText("手动补充说明")
    click("LeftButton")
    assert(box:GetText()=="手动补充说明" and R.message==R.L("INTRO_DRAFT_BUSY") and #sent==0)
    activeBox=nil
    box:OnEditFocusLost()
    box:SetText("")
    box:OnEnterPressed() -- Native focus loss can precede the Enter hook.
    fire("CHAT_MSG_WHISPER_INFORM","手动补充说明",team.leader.."-二区")
    assert(not R.introState(team))
    fire("CHAT_MSG_WHISPER_INFORM","手动补充说明",team.leader.."-一区")
    assert(R.introState(team)=="sent" and intro.icon:IsShown() and #sent==0)
    click("LeftButton")
    assert(box:GetText()==R.introduction() and R.introState(team)=="sent" and #sent==0)
    box:OnEscapePressed()
    box:SetText("")
    info.partyGUID,team.key="early-ack","early-ack"
    click("LeftButton")
    fire("CHAT_MSG_WHISPER_INFORM",box:GetText(),team.leader)
    box:OnEscapePressed()
    box:SetText("")
    click("LeftButton")
    box:OnEnterPressed()
    assert(not R.introState(team),"a previous draft's receipt must not mark a new draft")
    fire("CHAT_MSG_WHISPER_INFORM",box:GetText(),team.leader)
    assert(R.introState(team)=="sent")
    box:SetText("")
    info.partyGUID,team.key="early-ack-same","early-ack-same"
    click("LeftButton")
    box:SetText("已改的自荐")
    fire("CHAT_MSG_WHISPER_INFORM",box:GetText(),team.leader)
    assert(not R.introState(team))
    box:SetText("")
    box:SetChatType("SAY")
    box:OnEditFocusLost()
    box:OnEnterPressed()
    advance(.01)
    assert(R.introState(team)=="sent")
    ChatFrameUtil=previousChat
    info.partyGUID,team.key="direct-test","direct-test"
    click("LeftButton")
    assert(#sent==0 and R.message==R.L("UNABLE_TO_OPEN_WHISPER_TRY_AGAIN_LATER"))
    R.db.showIntro=false
    R.draw()
    local header=findWidget(function(w) return w.text=="联系" end)
    assert(not intro:IsShown() and owner.note.w==393 and action.point[2]==header.point[2] and header.w==58)
    assert(action.point[2]+action.w==owner.w-R.DS.space.lg)
    R.db.showIntro=true
    R.db.directIntro=true
    click("RightButton");animate(.2)
    assert(guide:IsShown() and guide.text:find("改为回车发送",1,true))
    control("取消"):OnClick();animate(.2)
    R.draw()
    assert(intro:IsShown() and owner.note.w==329 and action.point[2]==header.point[2] and header.w==122)
    local send=C_ChatInfo.SendChatMessage
    C_ChatInfo.SendChatMessage=function() error("send rejected") end
    click("LeftButton")
    assert(not R.introState(team) and R.message==R.L("INTRO_FAILED"))
    C_ChatInfo.SendChatMessage=send
    click("LeftButton")
    click("LeftButton")
    assert(#sent==1 and sent[1].to==team.leader and sent[1].text==R.introduction())
    assert(not intro.icon:IsShown() and R.introState(team)=="pending")
    info.leaderName,team.leader="风行者 小雨-一区","风行者 小雨-一区"
    click("LeftButton")
    assert(#sent==1,"a local realm suffix must not bypass a pending send")
    info.leaderName,team.leader="风行者 小雨","风行者 小雨"
    fire("CHAT_MSG_WHISPER_INFORM",sent[1].text,"其他人")
    fire("CHAT_MSG_WHISPER_INFORM","另一个消息",team.leader)
    assert(R.introState(team)=="pending")
    fire("CHAT_MSG_WHISPER_INFORM",sent[1].text,team.leader.."-二区")
    assert(R.introState(team)=="pending")
    fire("CHAT_MSG_WHISPER_INFORM",sent[1].text,team.leader.."-一区")
    assert(intro.icon:IsShown() and R.introState(team)=="sent")
    click("LeftButton")
    assert(#sent==1 and intro.caption.text=="确认重发" and intro._state=="active")
    intro:OnEnter()
    assert(tip:IsOwned(intro))
    findWidget(function(w) return w.parent==tip and w.text==R.L("INTRO_AGAIN") and w:IsShown() end)
    intro:OnLeave()
    advance(4)
    assert(R.introState(team)=="sent")
    click("LeftButton");click("LeftButton")
    assert(#sent==2)
    advance(8)
    assert(R.introState(team)=="sent" and #sent==2 and R.message==R.L("INTRO_TIMEOUT"))
    info.partyGUID,team.key="local-realm","local-realm"
    info.leaderName,team.leader="风行者 小雨-一区","风行者 小雨-一区"
    click("LeftButton")
    GetNormalizedRealmName=nil
    fire("CHAT_MSG_WHISPER_INFORM",sent[3].text,"风行者 小雨")
    assert(R.introState(team)=="pending","a short name needs a verified local realm")
    GetNormalizedRealmName=function() return "一区" end
    fire("CHAT_MSG_WHISPER_INFORM",sent[3].text,"风行者 小雨")
    assert(R.introState(team)=="sent")
    GetNormalizedRealmName=oldRealm
    R.db.directIntro=false
    C_ChatInfo,info.leaderName,team.leader=originalChat,originalName,originalName
    info.partyGUID,team.key=originalKey,originalKey
    R.message=""
    R.repaint(team.key)
    assert(not intro.icon:IsShown() and not R.introState(team))
    assert(R.saveIntroduction("   ") and R.introduction()=="")
    print("PASS character introductions, editor cancel, exact target, whisper acknowledgement, timeout and resend")
end
local beforeDraw=#frames
R.draw(); R.draw()
assert(#frames==beforeDraw,"redraw must reuse row icons")
print("PASS six columns, typography, independent dimming and motion, reorder and independent whisper")
R.setAutoRefresh(30); local n=#requests
advance(15);assert(#requests==n)
R.setAutoRefresh(30) -- clicking the selected interval must not postpone refresh
advance(15);assert(#requests==n+1);fire(done);assert(R.contacted(R.rows[1]))
animate(.4) -- Let the refresh spinner settle before closing.
RallyCall_Toggle()
animate(.06)
assert(R.panel:IsShown() and R.panel:GetAlpha()>0 and R.panel:GetAlpha()<1)
animate(.2)
assert(not R.panel:IsShown())
advance(50);assert(#requests==n+1)
RallyCall_Toggle()
assert(not hasText("秒前更新"), "reopening must not show elapsed time since refresh")
local refresh=findWidget(function(w) return w.caption and w.caption.text=="刷新" end)
R.request()
assert(refresh.caption.text=="搜索中" and refresh.icon:GetWidth()==14 and R.message=="")
for _,w in ipairs(frames) do
    assert(w==refresh.caption or not (w.text or ""):find("搜索中",1,true))
end
local spin=refresh.icon
assert(spin.mask.texture==R.DS.media.refresh and spin.mask.tint and spin.OnUpdate)
animate(0.1)
local angle=spin.mask.rotation
assert(angle<0)
R.status()
animate(0.1)
assert(spin.mask.rotation<angle and refresh.caption.text=="搜索中")
advance(18)
assert(refresh.caption.text=="搜索中 18秒")
info.comment="18秒后返回"
fire(done)
animate(0.1)
assert(spin.OnUpdate and spin.mask.rotation~=0)
animate(0.4)
assert(not spin.OnUpdate and spin.mask.rotation==0 and refresh.caption.text=="刷新")
local slow=R.rows[1] and R.rows[1].comment==info.comment
print("18s response",slow,R.message)
local getInfo=C_LFGList.GetSearchResultInfo
local getResults=C_LFGList.GetSearchResults
C_LFGList.GetSearchResults=function() return 2,{11,12} end
C_LFGList.GetSearchResultInfo=function(id) if id==11 then return getInfo() end end
info.comment="部分结果可用"
R.request();fire(done)
local partial=R.rows[1] and R.rows[1].comment==info.comment
print("partial result",partial,R.message)
assert(slow and partial)
do
    local badge=findWidget(function(w) return w.label and type(w.label)=="table" and w.label.text==R.message and w.SetStatus end)
    assert(badge.parent==summary.parent and badge:IsShown())
    assert(summary.point[2]+summary.w<=badge.point[2] and badge.point[2]+badge.w<=order.point[2])
end
C_LFGList.GetSearchResultInfo=getInfo
C_LFGList.GetSearchResults=getResults
advance(0.5)
assert(R.message=="" and #R.rows==1)
do
    for _,outcome in ipairs({"success","failure","timeout","empty"}) do
        for _,reselect in ipairs({false,true}) do
            local sent=#requests
            R.request()
            advance(9)
            animate(.1)
            assert(refresh.caption.text=="搜索中 9秒" and spin.OnUpdate)
            clear:OnClick()
            assert(not R.selected and not R.nextRefresh and not R.searchStart)
            assert(refresh.caption.text=="刷新" and not spin.OnUpdate and spin.mask.rotation==0)
            if reselect then
                R.select(b); R.select(c); R.request()
                assert(#requests==sent+3 and requests[sent+2]==b.id and requests[sent+3]==c.id)
                assert(R.searchStart==now and refresh.caption.text=="搜索中")
            end
            if outcome=="success" then fire(done)
            elseif outcome=="failure" then fire("LFG_LIST_SEARCH_FAILED")
            elseif outcome=="empty" then
                C_LFGList.GetSearchResults=function() return 0,{} end
                fire(done)
                C_LFGList.GetSearchResults=getResults
            else advance(21) end
            assert(#R.rows==0 and not R.updated and R.auto and R.message=="")
            if reselect then
                assert(R.searchStart)
                if outcome=="empty" or outcome=="failure" then
                    advance(2)
                    assert(not R.searchStart and R.auto)
                    if outcome=="empty" then assert(R.updated==now) else assert(R.message:find("失败")) end
                end
                result=c.id
                fire(done)
                assert(R.rows[1].activity.id==c.id and not R.searchStart and R.message=="")
            else
                assert(#requests==sent+1 and not R.nextRefresh and not R.searchStart)
            end
            result=a.id
            R.select(a)
            fire(done)
            animate(.5)
        end
    end
    -- Replay the observed 92 A-only, 68 B-only and 10 shared listings.
    local ids={}
    for i=1,170 do ids[i]=i end
    C_LFGList.GetSearchResults=function() return #ids,ids end
    C_LFGList.GetSearchResultInfo=function(id)
        return {partyGUID="team"..id,numMembers=3,activityIDs=id<=92 and {c.id}
            or id<=160 and {b.id} or {c.id,b.id}}
    end
    R.select(c); advance(.159); R.select(b)
    fire("LFG_LIST_SEARCH_FAILED")
    fire(done)
    assert(#R.rows==78 and R.message=="" and not R.searchStart)
    advance(2)
    assert(#R.rows==78 and R.auto and R.message=="")
    for _,row in ipairs(R.rows) do assert(row.id>92 and row.activity.id==b.id) end
    local view=owner.parent.parent
    local label=findWidget(function(w) return w.text=="正在搜索…" end)
    local spinner=findWidget(function(w) return w._kind=="refresh" and w.w==24 end)
    view:OnMouseWheel(-1)
    local offset=view:GetVerticalScroll()
    assert(offset>0 and R.auto)
    advance(R.nextRefresh-now)
    assert(R.searchStart and #R.rows==78 and not label:IsShown() and not spinner.OnUpdate)
    ids[#ids+1]=171
    fire(done)
    assert(#R.rows==79 and R.rows[79].fresh and view:GetVerticalScroll()>=offset)
    refresh:OnClick()
    assert(R.auto and #R.rows==0 and not owner.row and view:GetVerticalScroll()==0)
    assert(label:IsShown() and spinner:IsShown() and spinner.OnUpdate and summary.text=="")
    animate(.1)
    assert(spinner.mask.rotation<0)
    fire(done)
    assert(not label:IsShown() and not spinner.OnUpdate and view:GetVerticalScroll()==0)
    assert(#R.rows==79 and not R.rows[79].fresh)
    refresh:OnClick()
    fire("LFG_LIST_SEARCH_FAILED")
    assert(not label:IsShown() and not spinner.OnUpdate and #R.rows==0 and R.message:find("失败"))
    refresh:OnClick()
    ids={}
    fire(done)
    assert(not label:IsShown() and not spinner.OnUpdate and R.updated and #R.rows==0 and R.message=="")
    print("PASS timer retains results, manual reset with auto enabled, spinner, failure, retry and empty success")
    C_LFGList.GetSearchResults=getResults
    C_LFGList.GetSearchResultInfo=getInfo
    R.select(a); fire(done); animate(.5)
    print("PASS immediate switch, clear, stale events, late recovery and mixed activity IDs")
end
local stamp=R.updated
R.request("auto"); advance(29)
assert(R.searchStart and R.updated==stamp)
advance(1)
assert(not R.auto and #R.rows==1 and R.updated==stamp and R.message:find("超时"))
assert(hasText("超时") and not hasText("秒前更新"))
animate(0.5)
assert(not spin.OnUpdate and spin.mask.rotation==0 and refresh.caption.text=="刷新")
print("PASS refresh rotation, repeated status, completion and timeout")
local before=#requests
R.request("auto")
assert(#requests==before+1)
result=838;fire(done)
assert(R.searchStart and R.updated==stamp)
result=812;fire(done)
assert(not R.searchStart and R.updated==now)
-- A temporarily unreadable result set gets a local re-read without another search.
R.request("auto")
C_LFGList.GetSearchResultInfo=function() return nil end
fire(done)
assert(R.searchStart and #R.rows==1)
C_LFGList.GetSearchResultInfo=getInfo
advance(0.5)
assert(not R.searchStart and R.updated==now and #requests==before+2)
R.setAutoRefresh(30)
R.request()
local sent=#requests
advance(18);fire(done);advance(1)
assert(R.auto and #requests==sent)
R.setAutoRefresh(0)
for _,widget in ipairs(frames) do
    if widget.text then
        for _,glyph in ipairs({"↕","▾","✓"}) do
            assert(not widget.text:find(glyph,1,true))
        end
    end
end
do
    local function update()
        fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
        advance(0.5)
    end
    local counts,player=C_LFGList.GetSearchResultMemberCounts,C_LFGList.GetSearchResultPlayerInfo
    local final=copyRow(getInfo())
    final.isDelisted,final.numMembers=true,5
    local function finalInfo() return final end
    C_LFGList.GetSearchResultInfo=finalInfo
    C_LFGList.GetSearchResultMemberCounts=function() return {HEALER=1,DAMAGER=4,TANK=0} end
    C_LFGList.GetSearchResultPlayerInfo=function(id,i)
        if i==5 then return {classFilename="PRIEST",assignedRole="HEALER",level=59} end
        return player(id,i)
    end
    update()
    local team=owner.row
    assert(team.delisted and owner.number.text=="5/5" and team.roles.HEALER==1)
    assert(#team.members==5 and team.members[5].role=="HEALER")
    assert(owner.composition.slots[2].count.text=="" and owner.composition.slots[2].second.text=="1" and team.sortN==4)
    local peer=row("peer",5,5,1)
    peer.created=team.created+1
    assert(R.visible({peer,team},nil,"asc")[1]==team)
    assert(R.visible({team},nil,"latest",{HEALER="none"})[1]==team)
    C_LFGList.GetSearchResultInfo=function() return {isDelisted=true,numMembers=0} end
    C_LFGList.GetSearchResultMemberCounts=function() return {} end
    C_LFGList.GetSearchResultPlayerInfo=function(_,i) if i==5 then return {level=60} end end
    update()
    team=owner.row
    assert(team.n==5 and team.roles.HEALER==1 and team.members[5].level==60)
    assert(team.members[5].class=="PRIEST" and team.members[1].class=="MAGE")
    assert(team.comment==info.comment and team.leader==info.leaderName)
    C_LFGList.GetSearchResultInfo=getInfo
    C_LFGList.GetSearchResultMemberCounts=counts
    C_LFGList.GetSearchResultPlayerInfo=player
    R.request();fire(done)
    assert(not owner.row.delisted and owner.row.n==4)
    C_LFGList.GetSearchResultInfo=finalInfo
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
    C_LFGList.GetSearchResults=function() return 0,{} end
    C_LFGList.GetSearchResultInfo=function() return nil end
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
    advance(0.5)
    assert(owner.row.delisted and owner.row.n==5)
    C_LFGList.GetSearchResults=getResults
    C_LFGList.GetSearchResultInfo=getInfo
    R.request();fire(done)
    assert(not owner.row.delisted and owner.row.n==4)
    C_LFGList.GetSearchResultInfo=finalInfo
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
    C_LFGList.GetSearchResultInfo=function() return nil end
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
    advance(0.5)
    assert(owner.row.delisted and owner.row.n==5)
    C_LFGList.GetSearchResultInfo=getInfo
    -- A party can fill just before its ID stops returning details, before an explicit delist.
    R.request();fire(done)
    assert(not owner.row.delisted and owner.row.n==4)
    final.isDelisted=false
    C_LFGList.GetSearchResultInfo=finalInfo
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
    C_LFGList.GetSearchResultInfo=function() return nil end
    update()
    assert(owner.row.n==5 and not owner.row.delisted,"preserve the last readable party roster")
    C_LFGList.GetSearchResults=function() return 0,{} end
    fire("LFG_LIST_UPDATE_SEARCH_RESULTS")
    advance(.5)
    assert(owner.row.n==5 and owner.row.delisted)
    C_LFGList.GetSearchResults=getResults
    C_LFGList.GetSearchResultInfo=getInfo
    print("PASS 4 to 5 on delist, healer, partial roster, stable ordering and event before eviction")
    local other=copyRow(info)
    other.partyGUID,other.numMembers,other.age="reading",2,info.age+60
    C_LFGList.GetSearchResults=function() return 2,{11,12} end
    C_LFGList.GetSearchResultInfo=function(id)
        if id==12 then return other end
        return getInfo()
    end
    R.request();fire(done)
    assert(owner.row.key=="team1" and second.row.key=="reading")
    C_LFGList.GetSearchResultInfo=function(id)
        if id==12 then return other end
        return {isDelisted=true,numMembers=0}
    end
    update()
    assert(owner.row.n==4 and #owner.row.members==4) -- no automatic fill on withdrawal
    assert(owner.row.delisted and owner.statusTag.text=="已下架" and owner.statusTag:IsShown())
    animate(0.2)
    assert(not action:IsShown() and owner.statusIcon:IsShown() and not owner.dimMark:IsShown())
    local icon=owner.composition.slots[1].icon
    assert(icon.desaturated and icon:GetAlpha()==0.44 and owner.mask:GetAlpha()==0)
    local bg=owner.bg.fill
    owner:OnEnter(); clickRow(owner); animate(0.2)
    assert(owner.bg.fill==bg and owner.mask:GetAlpha()==0 and owner.statusIcon:IsShown())
    owner:OnLeave()
    assert(second.row.key=="reading" and summary.text=="共 2 条")
    target=nil
    R.tell(owner.row)
    assert(not target)
    C_LFGList.GetSearchResults=function() return 1,{12} end
    update()
    assert(owner.row.delisted and second.row.key=="reading")
    R.request("auto");fire("LFG_LIST_SEARCH_FAILED")
    assert(owner.row.delisted)
    R.request();fire(done)
    assert(#R.rows==1 and owner.row.key=="reading" and not owner.statusTag:IsShown())
    assert(not icon.desaturated and icon:GetAlpha()==1 and action:IsShown() and not owner.statusIcon:IsShown())
    C_LFGList.GetSearchResults=function() return 0,{} end
    update()
    assert(owner.row.delisted and owner.row.key=="reading")
    R.setAutoRefresh(30);advance(30)
    assert(R.searchStart and owner.row.delisted)
    fire(done)
    assert(#R.rows==0 and not owner.row)
    R.setAutoRefresh(0)
    C_LFGList.GetSearchResults=getResults
    C_LFGList.GetSearchResultInfo=getInfo
    print("PASS delisting holds position through live updates and failure until manual or auto refresh")
end
active={activityIDs={800},comment="|Ku6|k"}
assert(R.pin(a,{}).comment==active.comment)
active.comment="自己的活动"
assert(#R.catalog()==4 and R.pin(a,R.rows).activity.id==800)
R.draw()
R.select(nil)
assert(#R.rows==0 and R.selected==nil and summary.text=="未选择活动") -- single-player entries belong to the player view
active=nil
R.draw()
assert(summary.text=="未选择活动")
print("PASS login, level filter, latest selection, refresh, whisper, pin, close and timeout")

-- RALLYCALL-4: exercise the actual UI callbacks rather than just the catalog.
do
    local function find(match)
        for _,w in ipairs(frames) do if match(w) then return w end end
        error("missing widget")
    end
    local function button(label)
        return find(function(w) return w.text==label and w.parent.kind=="Button" end).parent
    end
    local gear=find(function(w) return w._kind=="gearSix" and w.parent.kind=="Button" end).parent
    local close=find(function(w) return w._kind=="xRegular" end).parent
    assert(gear.icon.mask.texture==R.DS.media.gearSix and gear.icon:GetWidth()==14)
    assert(close.icon.mask.texture==R.DS.media.xRegular and close.icon:GetWidth()==14)
    assert(gear.parent==close.parent and gear:GetWidth()==24 and close:GetWidth()==24)
    assert(gear:GetHeight()==24 and close:GetHeight()==24 and close.OnClick)
    assert(close.point[2] - gear.point[2] == 24 + R.DS.space.lg)
    assert(gear.point[2] - R.recruitButton.point[2] == 100 + 2*R.DS.space.lg)
    assert(R.recruitButton._variant=="primary" and R.recruitButton.icon._kind=="plus")
    assert(R.recruitButton.icon.mask.texture==R.DS.media.plus and R.recruitButton.icon:GetWidth()==14)
    assert(refresh._variant=="secondary")
    gear:OnClick();animate(.2);gear:OnClick();animate(.2)
    local positionReset=button("重置界面位置")
    local appearance=positionReset.parent
    local drawer=appearance.parent
    assert(positionReset.icon._kind=="refresh" and positionReset.icon.w==12 and positionReset.h==28)
    local left=positionReset.icon.point[4]
    local right=positionReset.w-positionReset.caption.point[4]-positionReset.caption:GetStringWidth()
    assert(left>=5 and math.abs(left-right)<=1 and positionReset.caption.point[4]==left+16)
    local mini=find(function(w) return w.name=="RallyCallMinimap" end)
    assert(mini.w==32 and mini.h==32)
    do
        local launcher=find(function(w) return w.name=="RallyCallLauncher" end)
        assert(launcher.parent==UIParent and launcher:IsShown() and R.db.showLauncher)
        local cursor, oldCursor = 0, GetCursorPosition
        GetCursorPosition=function() return cursor,cursor end
        launcher:OnEnter()
        assert(not tip:IsOwned(launcher) and not tip:IsShown())
        launcher:OnLeave()
        launcher:OnMouseDown()
        launcher:OnDragStart()
        cursor=10000
        launcher:OnUpdate()
        launcher:OnDragStop()
        assert(not launcher.OnUpdate and R.db.launcherX==1 and R.db.launcherY==0)
        launcher:OnClick()
        assert(R.panel:IsShown())
        launcher:OnEvent("UI_SCALE_CHANGED")
        assert(launcher.point[4]==UIParent:GetWidth()-launcher:GetWidth())
        button("悬浮按钮"):OnClick()
        assert(not launcher:IsShown() and not R.db.showLauncher and mini:IsShown())
        button("悬浮按钮"):OnClick()
        assert(launcher:IsShown() and R.db.launcherX==1)
        GetCursorPosition=oldCursor
    end
    assert(button("查找玩家").OnClick and button("创建队伍").OnClick)
    do
        local groups, players = button("查找队伍"), button("查找玩家")
        assert(groups.icon.mask.texture == R.DS.media.usersThree and players.icon.mask.texture == R.DS.media.user)
        assert(groups:GetWidth() == 94 and players:GetWidth() == 94)
        assert(groups.parent==players.parent and groups.point[2]+groups.w+6==players.point[2])
        assert(groups.underline:IsShown() and not players.underline:IsShown())
        assert(groups.icon.point[2]==groups.face and players.icon.point[2]==players.face)
        assert(groups._variant=="ghost" and players._variant=="ghost")
        assert(groups.icon:GetWidth() == 14 and players.icon:GetWidth() == 14)
    end
    gear:OnEnter()
    assert(gear._hovered and not tip:IsOwned(gear) and not tip:IsShown())
    close:OnEnter()
    assert(gear.bg.fill == close.bg.fill and gear:GetWidth()==gear:GetHeight() and close:GetWidth()==close:GetHeight())
    close:OnLeave()
    gear:OnLeave()
    do
        local escape=findWidget(function(w) return w.name=="RallyCallPanelEscape" end)
        animate(.2)
        close:OnClick()
        animate(.06)
        local partial=R.panel:GetAlpha()
        assert(R.panel:IsShown() and partial>0 and partial<1 and not escape:IsShown())
        RallyCall_Toggle()
        assert(R.panel:GetAlpha()==partial)
        animate(.2)
        assert(R.panel:IsShown() and R.panel:GetAlpha()==1 and escape:IsShown())
        gear:OnClick()
        animate(.2)
        assert(drawer:IsShown())
        escape:Hide()
        animate(.06)
        assert(drawer:IsShown() and drawer.parent:GetAlpha()<1 and R.panel:GetAlpha()==1)
        escape:Hide() -- Repeated Escape during the fade must not close the panel.
        animate(.2)
        assert(not drawer:IsShown() and R.panel:IsShown() and escape:IsShown())
        escape:Hide()
        animate(.06)
        assert(R.panel:IsShown() and R.panel:GetAlpha()<1)
        animate(.2)
        assert(not R.panel:IsShown())
        SlashCmdList.RALLYCALL()
        animate(.2)
        assert(R.panel:IsShown() and R.panel:GetAlpha()==1)
    end
    gear:OnClick()
    assert(drawer:IsShown() and hasText(addonVersion))
    local shade=drawer.parent
    assert(shade:IsShown() and shade.mouseEnabled and shade:GetFrameStrata()=="HIGH")
    assert(drawer:GetFrameLevel()>shade:GetFrameLevel() and shade:GetFrameLevel()>action:GetFrameLevel())
    assert(shade.parent==gear.parent.parent and shade.point[2]==0 and shade.point[3]==0)
    assert(shade.w==shade.parent.w and shade.h==shade.parent.h)
    assert(shade:GetAlpha()==0 and drawer.point[4]==shade.w-drawer.w+18)
    animate(.2)
    assert(shade:GetAlpha()==1 and drawer.point[4]==shade.w-drawer.w and drawer.point[5]==0)
    do
        local edit=find(function(w) return w.kind=="EditBox" and w.multiLine end)
        local dialog=edit.parent.parent
        local tab=find(function(w) return w._variant=="sidebarItem" and w.caption.text=="自荐" end)
        local function ink(token) return table.concat({R.DS.rgba(token)},",",1,3) end
        local clear=table.concat({R.DS.rgba("transparent")},",")
        local idle,hot=ink("textSecondary"),ink("textPrimary")
        local duration=R.DS.motion.sidebarText
        assert(tab._state=="default" and tab.bg.fill==clear and tab.caption.textColor==idle)
        tab:OnEnter()
        assert(tab.caption.textColor==idle)
        animate(duration/2)
        local halfway=tab.caption.textColor
        assert(halfway~=idle and halfway~=hot and tab.bg.fill==clear and tab._state=="default")
        tab:OnLeave()
        assert(tab.caption.textColor==halfway, "hover reversal must start from the displayed color")
        animate(.03)
        assert(tab.caption.textColor~=halfway and tab.caption.textColor~=idle and tab.bg.fill==clear)
        animate(duration)
        assert(tab.caption.textColor==idle)
        R.DS.setReducedMotion(true)
        tab:OnEnter()
        assert(tab.caption.textColor==hot and tab.bg.fill==clear)
        tab:OnLeave()
        assert(tab.caption.textColor==idle)
        R.DS.setReducedMotion(false)
        local sidebar=tab.parent
        local indicator=sidebar.indicator
        indicator:Show() -- The mock only ticks explicitly shown frames.
        assert(sidebar.selected==1 and indicator.accentBar:IsShown() and indicator.point[3]==0)
        local selected=sidebar.buttons[1]
        selected:OnEnter()
        animate(duration)
        assert(selected.caption.textColor==ink("accentBright") and selected.bg.fill==clear)
        selected:OnLeave()
        tab:OnClick()
        assert(sidebar.selected==2 and indicator.point[3]==0)
        animate(R.DS.motion.segment/3)
        local offset=indicator.point[3]
        assert(offset<0 and offset>tab.point[3])
        button("常用"):OnClick()
        assert(sidebar.selected==1 and indicator.point[3]==offset)
        animate(.03)
        assert(indicator.point[3]>offset and indicator.point[3]<0)
        tab:OnClick()
        animate(R.DS.motion.segment)
        assert(indicator.point[3]==tab.point[3] and not indicator.OnUpdate)
        assert(tab.icon.point[2]==tab.face and tab.caption.textColor==table.concat(tab.icon.mask.tint,",",1,3))
        local visible=button("在列表中显示自荐按钮")
        local manual=button("回车发送")
        assert(tab._state=="active" and visible.parent:IsShown() and visible:GetValue() and manual.parent.selected==1)
        local preview=find(function(w) return w.text=="尚未填写自我介绍" and w.valign=="TOP" end)
        assert(preview.align=="LEFT" and preview.wrap and preview.h>=80)
        local count=find(function(w) return w.parent==preview.parent.parent and w.text=="0/80" end)
        assert(count.align=="RIGHT" and count.point[2]+count.w==count.parent.w-10)
        visible:OnClick()
        assert(not visible:GetValue() and not R.db.showIntro)
        visible:OnClick()
        button("直接发送"):OnClick()
        assert(R.db.showIntro and R.db.directIntro and manual.parent.selected==2)
        manual:OnClick()
        assert(not R.db.directIntro and manual.parent.selected==1)
        button("添加自我介绍"):OnClick()
        animate(.2)
        assert(dialog.parent:IsShown() and dialog.parent:GetFrameLevel()>drawer:GetFrameLevel())
        local guide=find(function(w) return w.text and w.text:find("设置 → 自荐",1,true) end)
        assert(not guide:IsShown())
        edit:SetText("已编辑")
        mouseDown()
        find(function(w) return w.parent==dialog and w.caption and w.caption.text=="保存" end):OnClick()
        animate(.2)
        assert(drawer:IsShown() and not dialog.parent:IsShown() and R.introduction()=="已编辑")
        assert(preview.text=="已编辑" and preview.valign=="TOP")
        assert(count.text=="3/80")
        button("编辑介绍"):OnClick()
        animate(.2)
        edit:SetText("不保存")
        edit:OnEscapePressed()
        animate(.2)
        assert(R.introduction()=="已编辑" and not dialog.parent:IsShown())
        button("编辑介绍"):OnClick()
        animate(.2)
        panelEscape(dialog.parent)
        animate(.04)
        panelEscape(dialog.parent)
        animate(.2)
        assert(not dialog.parent:IsShown() and drawer:IsShown() and R.overlayStack:Top()==drawer)
        print("PASS nested editor, repeated Escape and return to settings")
    end
    assert(loadfile("tests/raid_rules.lua"))(R,frames,fire,advance,button,gear,animate,mouseDown)
    button("界面外观"):OnClick()
    assert(appearance:IsShown())
    -- Simulate a collector that re-parents icons and tracks only explicit Show/Hide calls.
    local calls={}
    mini.SetShown=function() error("collector cannot observe SetShown") end
    mini.Show=function(self) calls[#calls+1]="show"; methods.Show(self) end
    mini.Hide=function(self) calls[#calls+1]="hide"; methods.Hide(self) end
    button("小地图按钮"):OnClick()
    assert(not mini:IsShown() and R.db.showMinimap==false)
    button("小地图按钮"):OnClick()
    assert(mini:IsShown() and table.concat(calls,",")=="hide,show")
    local anchor=mini.point
    mini.parent=CreateFrame("Frame")
    button("锁定位置"):OnClick()
    assert(R.db.locked)
    R.db.x,R.db.y,R.db.angle=42,25,1
    button("重置界面位置"):OnClick()
    assert(not R.db.x and not R.db.y and R.db.angle==2.5)
    assert(not R.db.launcherX and not R.db.launcherY)
    assert(mini.point==anchor)
    mini.parent=Minimap
    button("重置界面位置"):OnClick()
    assert(mini.point~=anchor and mini.point[2]==Minimap)
    do
        local off,short,long=button("关闭"),button("30 秒"),button("60 秒")
        local common=off.parent.parent
        assert(common.parent==drawer and off.parent.selected==1 and not hasText("15 秒"))
        local map, launcher, lock = button("小地图按钮"), button("悬浮按钮"), button("锁定位置")
        assert(drawer.w==458 and drawer.h==shade.parent.h and not drawer.border)
        local tops={75,111,147,180}
        for i,control in ipairs({map,launcher,lock,positionReset}) do
            assert(control.point[2]==15 and control.w==284 and control.point[3]==-tops[i])
            assert(control.h==28)
        end
        button("常用"):OnClick()
        assert(common:IsShown() and not appearance:IsShown())
        long:OnClick()
        assert(R.auto and R.db.auto and R.db.delay==60 and long.parent.selected==3)
        short:OnClick()
        assert(R.auto and R.db.delay==30 and short.parent.selected==2)
        off:OnClick()
        assert(not R.db.auto and not R.nextRefresh and off.parent.selected==1)
        local about=button("关于与帮助")
        about:OnClick()
        local details=checkAboutLinks()
        assert(details:IsShown() and not common:IsShown() and not appearance:IsShown())
        animate(R.DS.motion.segment)
        assert(about._state=="active" and about.parent.selected==5 and about.icon._kind=="info")
        assert(about.parent.indicator.point[3]==about.point[3] and about.parent.indicator.accentBar:IsShown())
        local replay=button("更新公告")
        replay:OnClick()
        animate(.2)
        local notice=assert(R.updateNotice)
        assert(notice:IsShown() and notice:GetFrameLevel()>drawer:GetFrameLevel())
        panelEscape(notice)
        animate(.2)
        assert(not notice:IsShown() and R.overlayStack:Top()==drawer)
        replay:OnClick()
        animate(.2)
        local dialog,view,header=checkUpdateNotice(notice)
        header:OnDragStart()
        local initialHeight=dialog.h
        mouseDown()
        notice:OnMouseDown()
        animate(.2)
        assert(not dialog.moving and not notice:IsShown() and drawer:IsShown() and details:IsShown())
        replay:OnClick()
        animate(.2)
        assert(dialog.point[1]=="CENTER" and view:GetVerticalScroll()==0 and dialog.h==initialHeight)
        local close=find(function(w)
            return w.icon and w.icon._kind=="xRegular" and w.parent.parent.parent==notice
        end)
        close:OnClick()
        animate(.2)
        assert(not notice:IsShown() and R.updateNotice==notice and R.db.lastUpdateVersion==R.updateVersion)
        button("界面外观"):OnClick()
        assert(appearance:IsShown() and not details:IsShown())
    end
    local sliders={}
    for _,w in ipairs(frames) do
        if w.kind=="Slider" and w.parent.parent==appearance then sliders[#sliders+1]=w end
    end
    assert(#sliders==2)
    local scaleLabel=find(function(w) return w.parent==sliders[1].parent and w.text=="100" end)
    local alphaLabel=find(function(w) return w.parent==sliders[2].parent and w.text=="2" end)
    for i,label in ipairs({scaleLabel,alphaLabel}) do
        local control=sliders[i].parent
        assert(control.slider==sliders[i] and control.knob and control.fill)
        assert(control.point[3]==-(266+(i-1)*60) and control.h==18 and control.w==270)
        local suffix=find(function(w) return w.parent==appearance and w.text=="%" and w.point[3]==control.point[3] end)
        assert(label.align=="RIGHT" and label.point[2]+label.w==control.w)
        assert(control.point[2]+control.w==suffix.point[2] and suffix.point[2]+suffix.w==299)
    end
    UIParent:SetSize(1187.2,667.8)
    sliders[1]:SetValue(125)
    assert(R.db.scale==125 and R.panel:GetScale()*604<=667.8 and R.panel:GetScale()>=1.10)
    assert(scaleLabel.text=="125" and hasText("窗口缩放（实际 110%）"))
    local savedX,savedY=R.db.x,R.db.y
    for _,wh in ipairs({{1365,768},{1024,768},{940,604},{700,400},{640,480},{1920,1080}}) do
        UIParent:SetSize(wh[1],wh[2])
        advance(.25)
        local scale=R.panel:GetScale()
        assert(scale*R.panel:GetWidth()<=wh[1]+.001 and scale*604<=wh[2]+.001)
        assert(R.db.scale==125 and R.db.x==savedX and R.db.y==savedY)
    end
    UIParent:SetSize(800,900)
    advance(.25)
    assert(R.panel:GetScale()*R.panel:GetWidth()<=800 and R.db.scale==125)
    UIParent:SetSize(1440,900)
    R.panel:OnEvent("UI_SCALE_CHANGED")
    advance(.25)
    assert(R.panel:GetScale()==1.25 and R.db.scale==125)
    sliders[1]:SetValue(110)
    local alpha = sliders[2]
    alpha:OnMouseDown("LeftButton")
    animate(.04)
    assert(shade.bg:GetAlpha()>0 and shade.bg:GetAlpha()<1)
    alpha:SetValue(40)
    animate(.2)
    assert(shade.bg:GetAlpha()==0 and shade:GetAlpha()==1 and shade.mouseEnabled and drawer:IsShown())
    alpha:OnEvent("GLOBAL_MOUSE_UP","LeftButton")
    animate(.2)
    assert(shade.bg:GetAlpha()==1)
    alpha:OnMouseDown("LeftButton")
    animate(.04)
    alpha:OnMouseUp("LeftButton")
    animate(.2)
    assert(shade.bg:GetAlpha()==1)
    alpha:OnMouseDown("LeftButton")
    animate(.2)
    gear:OnClick()
    animate(.2)
    gear:OnClick()
    animate(.2)
    assert(drawer:IsShown() and shade.bg:GetAlpha()==1)
    assert(scaleLabel.text=="110" and alphaLabel.text=="40")
    assert(R.panel.scale==1.1 and R.db.transparency==40)
    do
        local resets={}
        for _,w in ipairs(frames) do
            if w.parent==appearance and w._iconOnly and w.icon and w.icon._kind=="refresh" then resets[#resets+1]=w end
        end
        assert(#resets==2 and resets[1]:IsShown() and resets[2]:IsShown())
        resets[1]:OnClick()
        assert(not resets[1]:IsShown() and R.db.scale==100 and R.db.transparency==40)
        resets[2]:OnClick()
        assert(not resets[2]:IsShown() and R.db.transparency==2)
    end
    -- Keep distinct non-default values for the reload assertions below.
    sliders[1]:SetValue(110)
    sliders[2]:SetValue(40)
    gear:OnClick()
    animate(.06)
    local partial = shade:GetAlpha()
    assert(partial>0 and partial<1 and drawer:IsShown())
    assert(drawer.point[4]>shade.w-drawer.w and drawer.point[4]<shade.w-drawer.w+18)
    gear:OnClick()
    assert(shade:GetAlpha()==partial)
    animate(.2)
    assert(shade:GetAlpha()==1 and drawer:IsShown() and not shade.OnUpdate)
    drawer.over=true
    mouseDown()
    assert(drawer:IsShown())
    drawer.over=false
    mouseDown()
    assert(drawer:IsShown() and shade:IsShown())
    animate(.2)
    assert(not drawer:IsShown() and not shade:IsShown() and not shade.OnUpdate)
    -- Both directions use the host's short travel and the runtime's motion preference.
    R.DS.setReducedMotion(true)
    gear:OnClick()
    assert(shade:GetAlpha()==1 and drawer:IsShown() and not shade.OnUpdate and not close:IsShown())
    assert(drawer.w==458 and drawer.point[4]==shade.w-458)
    gear:OnClick()
    assert(not drawer:IsShown() and not shade:IsShown() and not shade.OnUpdate and close:IsShown())
    R.DS.setReducedMotion(false)
    gear:OnClick()
    assert(drawer.point[4]==shade.w-458+18 and shade:GetAlpha()==0)
    animate(R.DS.motion.menu/2)
    assert(shade:GetAlpha()==.75 and drawer.point[4]==shade.w-458+4.5)
    gear:OnClick()
    assert(shade:GetAlpha()==.75 and drawer.point[4]==shade.w-458+4.5)
    R.DS.setReducedMotion(true)
    animate(.001)
    assert(not drawer:IsShown() and not shade:IsShown() and not shade.OnUpdate and close:IsShown())
    R.DS.setReducedMotion(false)
    gear:OnClick()
    animate(.2)
    local dismiss=find(function(w) return w.parent and w.parent.parent==drawer and w.icon and w.icon._kind=="xRegular" end)
    assert(close:IsShown()==false and drawer:IsShown())
    assert(dismiss.parent.point[3]==0 and dismiss.parent.point[2]+dismiss.parent.w==drawer.w)
    assert(dismiss.w==close.w and dismiss.h==close.h and dismiss.icon.w==close.icon.w)
    assert(drawer.point[4]+dismiss.parent.point[2]+dismiss.point[2]==close.point[2])
    assert(drawer.point[5]+dismiss.parent.point[3]+dismiss.point[3]==close.point[3])
    dismiss:OnClick()
    animate(.06)
    assert(shade:GetAlpha()>0 and shade:GetAlpha()<1 and not close:IsShown())
    animate(.2)
    assert(close:IsShown() and R.panel:IsShown())
    gear:OnClick()
    animate(.2)
    R.dismiss()
    assert(close:IsShown())
    assert(not drawer:IsShown() and not shade:IsShown() and not shade.OnUpdate)
    button("人数"):OnClick()
    assert(R.db.sortMode==R.sortMode)
    gear:OnClick()
    button("60 秒"):OnClick()
    assert(R.db.auto and R.db.delay==60 and not R.nextRefresh)
    assert(button("60 秒").parent.selected==3)
    gear:OnClick()
    assert(not shade:IsShown() and not drawer:IsShown())
    local before=#requests
    local categories={[116]="任务和地图",[118]="战场",[120]="自定义"}
    C_LFGList.GetAvailableActivities=function(cat) return categories[cat] and {cat+1000} or {} end
    C_LFGList.GetActivityInfoTable=function(id)
        return {categoryID=id-1000, fullName="目标"..id, maxNumPlayers=0,
            minLevelSuggestion=id==1118 and 51 or nil, maxLevelSuggestion=id==1118 and 60 or nil}
    end
    C_LFGList.Search=function(cat,_,_,_,_,_,ids)
        assert(#ids==1 and cat==ids[1]-1000)
        requests[#requests+1]=ids[1]
    end
    do
        selector:OnClick()
        local first, last = button("地下城"), button("自定义")
        local sidebar=first.parent
        local indicator=sidebar.indicator
        indicator:Show()
        first:OnClick()
        animate(R.DS.motion.segment)
        assert(sidebar.selected==1 and indicator.point[3]==first.point[3] and indicator.accentBar:IsShown())
        last:OnEnter()
        animate(R.DS.motion.sidebarText)
        assert(last.caption.textColor==table.concat(R.DS.color.textPrimary,",",1,3))
        assert(last.bg.fill==table.concat({R.DS.rgba("transparent")},",") and sidebar.selected==1)
        last:OnClick()
        last:OnLeave()
        assert(sidebar.selected==5 and menu.category==120 and indicator.point[3]==first.point[3])
        animate(R.DS.motion.segment/3)
        local partial=indicator.point[3]
        assert(partial<0 and partial>last.point[3])
        first:OnClick()
        assert(sidebar.selected==1 and indicator.point[3]==partial)
        animate(.04)
        assert(indicator.point[3]>partial and indicator.point[3]<0)
        last:OnClick()
        animate(R.DS.motion.segment)
        assert(indicator.point[3]==last.point[3] and not indicator.OnUpdate)
        R.DS.setReducedMotion(true)
        first:OnClick()
        assert(indicator.point[3]==0 and not indicator.OnUpdate)
        R.DS.setReducedMotion(false)
        selector:OnClick()
        animate(.2)
        assert(not menu:IsShown())
        print("PASS RALLYCALL-55 both sidebars slide, reverse, retain icons and respect reduced motion")
    end
    do
        local api=C_LFGList
        local oldList,oldInfo,oldSelected=api.GetAvailableActivities,api.GetActivityInfoTable,R.selected
        api.GetAvailableActivities=function(cat)
            if cat==116 then return {11,10,9,8,7,6,5,4,3,2,1} end
            return {}
        end
        api.GetActivityGroupInfo=function(id)
            if id==296 then return "卡利姆多",1 end
            return "东部王国",2
        end
        api.GetActivityInfoTable=function(id)
            return {categoryID=116,fullName="地图"..id,groupFinderActivityGroupID=id<=6 and 296 or 295,
                minLevelSuggestion=55-id,maxLevelSuggestion=id==2 and 63 or 60}
        end
        R.selected={id=11,category=116}
        fire("LFG_LIST_AVAILABILITY_UPDATE");advance(0)
        selector:OnClick()
        animate(.2)
        local west,east=button("卡利姆多"),button("东部王国")
        local view=west.parent.parent
        local westArrow,eastArrow=west.icon.mask,east.icon.mask
        local function checkGroup(group, expanded)
            checkCaret(group.icon.mask, expanded, 12)
            assert(group.icon._kind=="chevron" and not group.icon.mask.rotation)
            assert(group.list.clipsChildren and group.list:IsShown()==expanded and not group.OnUpdate)
        end
        checkGroup(west, true)
        checkGroup(east, true)
        assert(west.icon.point[1]=="LEFT" and west.icon.point[4]==10 and west.caption.point[4]==26)
        local idle,ink=west.bg.fill,west.caption.textColor
        local function groupInk()
            assert(west.caption.textColor==table.concat(westArrow.tint,",",1,3))
            return westArrow.tint[1]
        end
        assert(groupInk()==R.DS.rgba("textSecondary"))
        west:OnEnter()
        assert(west.bg.fill==idle and west.caption.textColor==ink)
        animate(R.DS.motion.row/3)
        assert(west.bg.fill~=idle and west.caption.textColor~=ink and groupInk()~=R.DS.rgba("textPrimary"))
        animate(R.DS.motion.row)
        assert(groupInk()==R.DS.rgba("textPrimary"))
        west:OnLeave()
        assert(groupInk()==R.DS.rgba("textPrimary"))
        animate(R.DS.motion.row)
        assert(west.bg.fill==idle and west.caption.textColor==ink and groupInk()==R.DS.rgba("textSecondary"))
        assert(not west.count and not east.count and west:GetHeight()==24)
        assert(west.point[3]==0 and east.point[3]==-201 and view:GetVerticalScroll()==29)
        assert(west.list.point[2]==west and west.list.point[3]=="BOTTOMLEFT")
        assert(button("地图2").parent==west.list and button("地图2").point[3]==0 and button("地图2").levelLabel.text=="(53-63)")
        assert(button("地图2").caption.point[2]==44 and button("地图11").accentBar:IsShown())
        local allocated = #frames
        local halfExit = R.DS.motion.menu * R.DS.motion.exitFactor / 2
        east:OnClick()
        checkCaretProgress(eastArrow, 12, 1)
        assert(not button("地图11").mouseEnabled)
        east:OnEnter()
        animate(halfExit)
        checkCaretProgress(eastArrow, 12, .75)
        assert(east.caption.textColor==table.concat(eastArrow.tint,",",1,3))
        east:OnLeave()
        assert(east.list:GetHeight()==105)
        assert(menu:GetHeight()==380 and view:GetVerticalScroll()==0)
        animate(halfExit*.4)
        checkCaretProgress(eastArrow, 12, .51)
        assert(eastArrow:GetHeight()==1)
        animate(halfExit*.2)
        checkCaretProgress(eastArrow, 12, .36)
        animate(.2)
        checkGroup(east, false)
        assert(east._state=="active" and eastArrow.tint[1]==R.DS.rgba("accentBright"))
        assert(east.checkedLabel:IsShown() and east.checkedLabel.text=="已勾 1" and east.folded and not button("地图11").parent:IsShown())
        west:OnClick()
        animate(halfExit)
        assert(east.point[3]==-159 and west.list:GetHeight()==126 and menu:GetHeight()==233)
        west:OnClick()
        checkCaretProgress(westArrow, 12, .75)
        assert(east.point[3]==-159)
        animate(.02)
        checkCaretProgress(westArrow, 12, west.list:GetHeight()/168)
        assert(westArrow:GetHeight()>6 and westArrow:GetHeight()<12 and east.point[3]<-159)
        animate(.2)
        checkGroup(west, true)
        assert(east.point[3]==-201 and button("地图2").mouseEnabled)
        west:OnClick()
        animate(.2)
        checkGroup(west, false)
        assert(west._state=="default" and groupInk()==R.DS.rgba("textSecondary"))
        assert(west.folded and not west.checkedLabel:IsShown() and menu:GetHeight()==200)
        assert(#requests==before and menu:IsOpen() and #frames==allocated)
        -- Both groups may be in flight. Reversing one must not interrupt the other.
        west:OnClick()
        animate(.025)
        east:OnClick()
        animate(.035)
        assert(west.OnUpdate and east.OnUpdate and west.expansion>east.expansion)
        checkCaretProgress(westArrow, 12, west.list:GetHeight()/168)
        checkCaretProgress(eastArrow, 12, east.list:GetHeight()/140)
        assert(math.abs(east.point[3]+33+west.list:GetHeight())<.001)
        west:OnClick()
        animate(.2)
        checkGroup(west, false)
        checkGroup(east, true)
        assert(east.point[3]==-33 and menu:GetHeight()==247 and button("地图11").accentBar:IsShown())
        east:OnClick()
        animate(.2)
        checkGroup(east, false)
        assert(#frames==allocated and #requests==before and east.checkedLabel.text=="已勾 1")
        print("PASS map group caret, clipping, synchronized reflow, reversal and concurrent transitions")
        selector:OnClick()
        animate(.2)
        selector:OnClick()
        animate(.2)
        assert(west.folded and not east.folded and east.checkedLabel:IsShown())
        checkGroup(west, false)
        checkGroup(east, true)
        assert(button("地图11"):IsShown() and button("地图11").accentBar:IsShown())
        R.DS.setReducedMotion(true)
        west:OnClick()
        checkGroup(west, true)
        assert(menu:GetHeight()==386)
        R.DS.setReducedMotion(false)
        west:OnClick()
        animate(halfExit)
        button("战场"):OnClick()
        assert(not west:IsShown() and not east:IsShown() and not west.OnUpdate and not west.list:IsShown())
        button("任务和地图"):OnClick()
        assert(west.folded and east:IsShown())
        west:OnClick()
        animate(.04)
        selector:OnClick()
        assert(not west.OnUpdate)
        animate(.2)
        api.GetActivityGroupInfo=nil
        fire("LFG_LIST_AVAILABILITY_UPDATE");advance(0)
        selector:OnClick()
        assert(not west:IsShown() and button("地图2").caption.point[2]==32)
        assert(button("地图2").parent==menu.scroll.child and button("地图2").mouseEnabled)
        selector:OnClick()
        animate(.2)
        api.GetAvailableActivities,api.GetActivityInfoTable,R.selected=oldList,oldInfo,oldSelected
        fire("LFG_LIST_AVAILABILITY_UPDATE");advance(0)
        print("PASS map group ordering, level ranges, collapse, selected map reveal and ungrouped fallback")
    end
    for _,cat in ipairs({116,118,120}) do
        selector:OnClick()
        local category = button(categories[cat])
        category:OnClick()
        assert(category.caption.point[2] == 12)
        assert(category:GetHeight() == 30 and menu:GetHeight() == category.parent:GetHeight() + 8 + 42)
        assert(#requests==before and menu:IsShown())
        result=cat+1000
        assert(button("目标"..result):GetHeight() == 28)
        assert(button("目标"..result).levelLabel.text == (cat==118 and "(51-60)" or ""))
        animate(0.2)
        local item=button("目标"..result)
        assert(item.mouseEnabled and category.mouseEnabled)
        item:OnClick()
        assert(menu:IsOpen() and #requests==before)
        menu.footer.applyBtn:OnClick()
        assert(not item.mouseEnabled and not category.mouseEnabled and not menu:IsOpen())
        animate(0.05)
        assert(menu:IsShown() and menu:GetAlpha()<1)
        checkProgress()
        animate(0.1)
        checkSelector("down")
        before=before+1
        assert(not menu:IsShown() and requests[before]==result and not R.selected.max)
        assert(R.nextRefresh==now+60)
        info.numMembers=1
        fire(done)
        assert(summary.text=="共 0 条")
        R.request()
        before=before+1
        info.numMembers=2
        fire(done)
        assert(summary.text=="共 1 条")
    end
    -- Exercise the player tab through live callbacks, including stale search IDs.
    local invited={}
    C_PartyInfo={InviteUnit=function(name) invited[#invited+1]=name end}
    C_LFGList.GetSearchResultPlayerInfo=function()
        return {classFilename="DRUID",level=59,areaName="西瘟疫之地",lfgRoles={tank=true,healer=true,dps=false}}
    end
    info.numMembers,info.partyGUID,info.leaderName,info.isDelisted=1,"solo5","小熊-一区",false
    R.request()
    before=before+1
    fire(done)
    do
        local groups,players=button("查找队伍"),button("查找玩家")
        local activeTint=table.concat(groups.icon.mask.tint)
        local requestsBefore=#requests
        players:OnClick()
        assert(players.underline:IsShown() and not groups.underline:IsShown())
        R.draw()
        assert(players.underline:IsShown() and not groups.underline:IsShown())
        groups:OnClick()
        assert(groups.underline:IsShown() and not players.underline:IsShown())
        players:OnClick()
        assert(#requests==requestsBefore)
        assert(table.concat(players.icon.mask.tint)==activeTint and table.concat(groups.icon.mask.tint)~=activeTint)
        print("PASS RALLYCALL-55 search tab underlines track selection without repeating requests")
    end
    local b=button("邀请").parent
    assert(summary.text=="共 1 位玩家")
    assert(b.row and b.row.class=="DRUID" and b.number.text=="59")
    assert(b.icons.TANK:IsShown() and b.icons.HEALER:IsShown() and not b.icons.DAMAGER:IsShown())
    assert(b.parent.parent.h==468 and b.parent.parent.point[3]==-101)
    assert(b.number.fontSize==14 and b.note.fontSize==12)
    for _,icon in pairs(b.icons) do assert(icon:GetWidth()==21 and icon:GetHeight()==21) end
    assert(b.h==36 and b.action.w==54 and b.invite.w==70)
    do
        local fresh=b.row.fresh
        b.row.fresh=nil
        R.repaint(b.row.key); animate(.2)
        checkResultRowMotion(b)
        clickRow(b); animate(.2)
        b.invite:OnEnter(); animate(.2)
        assert(b.mask:GetAlpha()>.5 and b.invite:GetAlpha()==.76 and not b.invite._parentHovered)
        assert(b.invite.bg.fill==b.action.bg.fill and tip:IsOwned(b))
        b.invite:OnLeave()
        clickRow(b); animate(.2)
        b.row.fresh=fresh
        R.repaint(b.row.key)
        print("PASS RALLYCALL-55 shared player row, whisper and invite hover, press, dimming and reduced motion")
    end
    do
        local header=find(function(w) return w.text=="所在区域" end)
        assert(header:IsShown() and b.area.text=="西瘟疫之地")
        assert(b.area.point[2]==header.point[2] and b.area.w==header.w and b.area.wrap and b.area.maxLines==2)
        assert(b.area.point[2]>=320+2*24+21 and b.note.point[2]>=b.area.point[2]+b.area.w+R.DS.space.sm)
        assert(b.note.w>=280 and b.note.point[2]+b.note.w<b.action.point[2])
        local player,leader,list=C_LFGList.GetSearchResultPlayerInfo,C_LFGList.GetSearchResultLeaderInfo,C_LFGList.GetSearchResultInfo
        local area,fallback="奥特兰克山脉","铁炉堡"
        C_LFGList.GetSearchResultPlayerInfo=function()
            local m=player()
            m.areaName=area
            return m
        end
        C_LFGList.GetSearchResultLeaderInfo=function() return {areaName=fallback} end
        local function update()
            fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
            advance(.5)
        end
        update()
        assert(b.area.text==area,"update the current player in place")
        area=nil
        update()
        assert(b.area.text==fallback,"use the same solo listing's leader detail")
        local function colorOf(token)
            local r,g,bCol=R.DS.rgba(token)
            return table.concat({r,g,bCol},",")
        end
        local textSecondary,textFaint,delistedText=colorOf("textSecondary"),colorOf("textFaint"),colorOf("delistedText")
        assert(b.area.textColor==textSecondary,"known zone should use textSecondary")
        local secret,prior={},issecretvalue
        issecretvalue=function(value) return value==secret end
        for _,bad in ipairs({"", "  ", "|Kt123|k", 123, secret}) do
            area,fallback=bad,bad
            update()
            assert(b.area.text=="—" and not b.row.areaName and b.area.textColor==textFaint)
        end
        area="A very long zone name that does not fit in two lines"
        update()
        assert(b.area.text==area and b.area.textColor==textSecondary)
        -- Non-truncated and protected IsTruncated() values must not add the zone tooltip line.
        b.area.truncated=false
        b:OnEnter()
        assert(not showsLabel(R.DS.getTooltip(),area),"non-truncated zone should not duplicate in tooltip")
        b:OnLeave()
        b.area.IsTruncated=function() return secret end
        b:OnEnter()
        assert(not showsLabel(R.DS.getTooltip(),area),"protected IsTruncated must not add tooltip line")
        b:OnLeave()
        b.area.IsTruncated=nil
        issecretvalue=prior
        b.area.truncated=true
        b:OnEnter()
        assert(showsLabel(R.DS.getTooltip(),area))
        C_LFGList.GetSearchResultInfo=function() return nil end
        update()
        assert(b.area.text=="—" and b.area.textColor==textFaint and not showsLabel(R.DS.getTooltip(),area),"lost detail must clear both surfaces")
        b:OnLeave()
        C_LFGList.GetSearchResultInfo=list
        update()
        assert(b.area.text==area and b.area.textColor==textSecondary)
        -- Scenario A: same-batch read success followed by unreadable info within 0.35s while ID remains listed.
        b:OnEnter()
        assert(showsLabel(R.DS.getTooltip(),area))
        fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
        C_LFGList.GetSearchResultInfo=function() return nil end
        fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
        advance(.5)
        assert(b.area.text=="—" and not b.row.areaName and b.area.textColor==textFaint,"same-batch lost detail must clear row zone")
        assert(not showsLabel(R.DS.getTooltip(),area),"same-batch lost detail must clear tooltip zone")
        assert(#requests==before,"lost detail handling must not issue a search")
        C_LFGList.GetSearchResultInfo=list
        update()
        assert(b.area.text==area and showsLabel(R.DS.getTooltip(),area),"zone must recover once detail is readable again")
        -- Scenario B: captured detail becomes unreadable before a global refresh, then another item update arrives still unreadable.
        fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
        C_LFGList.GetSearchResultInfo=function() return nil end
        fire("LFG_LIST_UPDATE_SEARCH_RESULTS")
        advance(.5)
        assert(b.area.text=="—" and not b.row.areaName and not showsLabel(R.DS.getTooltip(),area),"global refresh must clear unreadable zone")
        fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
        advance(.5)
        assert(b.area.text=="—" and not b.row.areaName and not showsLabel(R.DS.getTooltip(),area),"subsequent unreadable update must not resurrect stale zone")
        assert(#requests==before,"unreadable follow-up must not issue a search")
        C_LFGList.GetSearchResultInfo=list
        update()
        assert(b.area.text==area and showsLabel(R.DS.getTooltip(),area),"zone must recover after global+item unreadable sequence")
        b:OnLeave()
        b.area.truncated=nil
        -- Solo 1->2 delist keeps solo identity/role view, clears zone, and uses delisted color.
        C_LFGList.GetSearchResultInfo=function()
            local changedInfo=copyRow(list())
            changedInfo.numMembers=2
            changedInfo.isDelisted=true
            return changedInfo
        end
        update()
        assert(b.row.n==1 and b.row.delisted and not b.row.areaName and b.area.text=="—","solo 1->2 delist must keep solo row and clear zone")
        assert(b.area.textColor==delistedText and b.statusTag:IsShown() and not b.invite:IsShown() and not b.action:IsShown())
        b.area.truncated=true
        b:OnEnter()
        assert(not showsLabel(R.DS.getTooltip(),area),"delisted solo row must not show old zone in tooltip")
        b:OnLeave()
        b.area.truncated=nil
        C_LFGList.GetSearchResultInfo=list
        local originalKey,originalName=info.partyGUID,info.leaderName
        info.partyGUID,info.leaderName="anotherSolo","另一名玩家"
        area,fallback=nil,nil
        R.request()
        before=before+1
        fire(done)
        assert(b.row.key=="anotherSolo" and b.area.text=="—","same result ID must not carry the old zone")
        info.partyGUID,info.leaderName=originalKey,originalName
        C_LFGList.GetSearchResultPlayerInfo=player
        C_LFGList.GetSearchResultLeaderInfo=leader
        R.request()
        before=before+1
        fire(done)
        assert(b.area.text=="西瘟疫之地")
        print("PASS solo zone sources, layout, incremental updates, invalid values and lost listing detail")
    end
    local tank=find(function(w) return w.count and w.caption and w.caption.text=="坦克" end)
    local dps=find(function(w) return w.count and w.caption and w.caption.text=="输出" end)
    local mage=find(function(w) return w.group and w.count and w.caption.text=="|cff69ccf0法师|r" end)
    local druid=find(function(w) return w.group and w.count and w.caption.text=="|cffff7d0a德鲁伊|r" end)
    local function texture(button)
        return find(function(w) return w.parent==button and w.kind=="Texture" and (w.atlas or w.texture) end)
    end
    assert(mage.parent==druid.parent and tank.parent==dps.parent and mage.parent~=tank.parent)
    local pick=button("全部职业")
    do
        local dividers={}
        for _,w in ipairs(frames) do
            if w.parent==tank.parent and w.kind=="Texture" and w.w==1 and w.point[1]=="BOTTOMLEFT" then
                dividers[#dividers+1]=w.point[2]
            end
        end
        assert(#dividers==2 and dividers[1]==6 and tank.point[2]-dividers[1]-1==6)
        assert(dividers[2]-dps.point[2]-dps.w==6 and pick.point[2]-dividers[2]-1==6)
    end
    local grid=mage.parent
    assert(tank.w==86 and tank.h==24 and pick.w==170 and grid.w==324)
    assert(druid.point[2]==215 and druid.point[3]==-108 and druid.h==32)
    pick:OnClick()
    animate(.3)
    assert(grid:IsOpen() and pick._open and not grid.OnKeyDown)
    -- Both menus can be visible mid-fade. The reopened one must regain Escape.
    R.menu()
    animate(.04)
    local activity=R.overlayStack:Top()
    assert(activity~=grid and activity:IsOpen())
    pick:OnClick()
    animate(.04)
    assert(grid:IsOpen() and not activity:IsOpen() and activity:IsShown())
    R.menu()
    assert(R.overlayStack:Top()==activity)
    panelEscape(activity)
    animate(.2)
    pick:OnClick()
    animate(.2)
    assert(R.overlayStack:Top()==grid)
    for _,choice in ipairs({tank,dps,mage,druid}) do
        local icon=texture(choice)
        assert(choice.caption.align=="LEFT" and choice.caption.point[2]==icon.point[2]+icon.w+6)
        assert(choice.caption.fontSize==11 and choice.count.fontSize==11)
        assert(choice.count.point[2]==choice.w-23 and choice.count.align=="CENTER")
        assert(choice.caption.point[2]+choice.caption.w==choice.count.point[2])
    end
    assert(texture(tank).atlas==R.DS.media.roleAtlas.TANK)
    assert(texture(dps).atlas==R.DS.media.roleAtlas.DAMAGER)
    assert(b.icons.TANK.atlas==texture(tank).atlas and b.icons.HEALER.atlas==R.DS.media.roleAtlas.HEALER)
    assert(b.portrait.texture:find("UI-CHARACTERCREATE-CLASSES",1,true))
    assert(texture(druid).texture==b.portrait.texture and texture(druid).coords[1]==.75)
    assert(texture(mage).texture:find("ClassIcon_MAGE",1,true))
    assert(tank.count.text=="1" and dps.count.text=="0" and druid.count.text=="1")
    assert(not dps._enabled and not mage._enabled)
    do
        local rows=R.rows
        local extra=copyRow(b.row)
        extra.key,extra.class,extra.roles="extra","MAGE",{DAMAGER=1}
        extra.created=b.row.created-1 -- The mage takes this slot only after filtering.
        extra.areaName=nil
        R.rows={b.row,extra}
        R.draw(true)
        assert(mage._enabled and dps._enabled and b.row.class=="DRUID")
        b.invite:OnEnter()
        b.invite:OnMouseDown("LeftButton")
        animate(.04)
        assert(b.invite.target==b.row and b.invite.face.point[5]<0)
        mage:OnClick()
        assert(grid:IsOpen() and pick.caption.text=="|cff69ccf0法师|r" and tank.count.text=="0")
        assert(b.row==extra and b.area.text=="—","recycled row leaked another player's zone")
        assert(not b.invite.target and not b.invite.face.OnUpdate and b.invite.face.point[5]==0)
        assert(not b._hovered and not b.invite._hovered and not tip:IsOwned(b))
        b.invite:OnMouseUp("LeftButton")
        b.invite:OnClick("LeftButton")
        assert(#invited==0)
        druid:OnClick()
        assert(pick.caption.text=="|cff69ccf0法师|r、|cffff7d0a德鲁伊|r" and tank.count.text=="1")
        local third=copyRow(extra)
        third.key,third.class="third","PRIEST"
        R.rows[3]=third
        R.draw(true)
        local priest=find(function(w) return w.group and w.caption.text=="|cffffffff牧师|r" end)
        priest:OnClick()
        assert(pick.caption.text=="已选 3 个职业" and grid:IsOpen())
        priest:OnClick()
        R.rows=rows
        R.draw(true)
        assert(mage._enabled and mage.count.text=="0" and mage._state=="active")
        mage:OnClick()
        assert(pick.caption.text=="|cffff7d0a德鲁伊|r" and not mage._enabled)
    end
    panelEscape(grid)
    assert(not grid:IsOpen() and R.panel:IsShown())
    tank:OnClick()
    pick:OnClick()
    button("清空职业"):OnClick()
    assert(grid:IsOpen() and pick.caption.text=="全部职业" and tank._state=="active")
    assert(showsLabel(tank.parent,"重置"),"player filters should retain their reset button")
    pick.over=true
    mouseDown()
    assert(grid:IsOpen(), "clicking the trigger must not dismiss before OnClick")
    pick.over=false
    grid.over=true
    mouseDown()
    assert(grid:IsOpen())
    grid.over=false
    mouseDown()
    assert(not grid:IsOpen())
    assert(b:IsShown() and #requests==before)
    local function press(action)
        action:OnMouseDown("LeftButton")
        action:OnMouseUp("LeftButton")
        action:OnClick("LeftButton")
    end
    info.partyGUID="reused"
    press(b.invite)
    assert(#invited==0)
    info.partyGUID="solo5"
    press(b.invite)
    press(b.invite)
    assert(#invited==1 and invited[1]==info.leaderName and b.invite.caption.text=="5s")
    assert(not b.invite._enabled and b.invite._state=="active" and not b.invite._iconShown)
    b.invite:OnEnter(); animate(.2)
    local cooling=b.invite.bg.fill
    assert(cooling==table.concat({R.DS.rgba("accentSoft")},","))
    b.invite:OnLeave()
    advance(1); animate(.2)
    assert(b.invite.caption.text=="4s" and b.invite.bg.fill==cooling and not b.invite._enabled)
    assert(not b.action._iconShown)
    press(b.action)
    assert(target==info.leaderName)
    fire("CHAT_MSG_WHISPER_INFORM","hello",target)
    advance(4); animate(.2)
    assert(b.invite._enabled and b.invite._iconShown and b.action._iconShown)
    assert(b.invite.bg.fill==table.concat({R.DS.rgba("successBg")},",") and b.invite.bg.fill==b.action.bg.fill)
    refresh:OnClick()
    before=before+1
    assert(R.manualLoading and not b.row and tank._state=="active")
    fire(done)
    assert(not R.manualLoading and tank._state=="active" and b.invite._iconShown and b.action._iconShown)
    assert(b.area.text=="西瘟疫之地")
    UnitIsGroupLeader=function() return false end
    UnitIsGroupAssistant=function() return false end
    do
        local oldGroup=IsInGroup
        IsInGroup=function() return true end
        fire("GROUP_ROSTER_UPDATE")
        advance(.3)
        assert(b.invite.caption.text=="提议邀请" and b.invite._enabled)
        assert(b.invite._iconShown and b.invite.caption.w>=4*b.invite.caption.fontSize)
        b.invite:OnEnter(); animate(.2)
        assert(b.invite.bg.fill==table.concat({R.DS.rgba("successHover")},","))
        b.invite:OnLeave(); animate(.2)
        C_PartyInfo.IsPartyFull=function() return true end
        press(b.invite)
        R.draw()
        assert(not b.invite._enabled and #invited==1)
        b:OnEnter(); animate(.2)
        assert(b.invite._state=="disabled" and b.invite.bg.fill==table.concat({R.DS.rgba("transparent")},","))
        b:OnLeave()
        C_PartyInfo.IsPartyFull=nil
        R.draw()
        b.invite:OnMouseDown("LeftButton")
        UnitIsGroupLeader=function() return true end
        b.invite:OnClick("LeftButton")
        R.draw()
        assert(#invited==1 and b.invite.caption.text=="邀请" and b.invite._enabled)
        UnitIsGroupLeader=function() return false end
        UnitIsGroupAssistant=function() return true end
        R.draw()
        assert(b.invite.caption.text=="邀请" and b.invite._enabled)
        UnitIsGroupAssistant=function() return false end
        R.draw()
        info.partyGUID="reused"
        press(b.invite)
        assert(#invited==1)
        info.partyGUID="solo5"
        press(b.invite)
        press(b.invite)
        assert(#invited==2 and invited[2]==info.leaderName and b.invite.caption.text=="5s")
        assert(R.inviteState(b.row)=="suggest")
        IsInGroup=oldGroup
        R.draw()
        press(b.invite)
        assert(#invited==2 and not b.invite._enabled)
        advance(5)
        assert(b.invite.caption.text=="邀请" and b.invite._enabled and b.invite._iconShown)
    end
    b.row.own=true
    R.draw()
    assert(b.me:IsShown() and not b.invite:IsShown() and not b.action:IsShown() and tank.count.text=="0")
    assert(b.area.text=="西瘟疫之地")
    local cached=b.row
    local live={tank=true,healer=true,dps=false}
    C_LFGListRoles={GetRoles=function() return live end}
    local oldAssigned=UnitGroupRolesAssigned
    UnitGroupRolesAssigned=function() return "NONE" end
    active={activityIDs={result}}
    local pinned=R.pin(R.selected,{})
    assert(pinned.roles.TANK==1 and pinned.roles.HEALER==1 and pinned.roles.DAMAGER==0)
    live={tank=false,healer=false,dps=true}
    fire("LFG_LIST_ROLE_UPDATE")
    assert(b.icons.DAMAGER:IsShown() and b.icons.DAMAGER.point[2]==320)
    assert(b.icons.DAMAGER.atlas==R.DS.media.roleAtlas.DAMAGER and not b.icons.HEALER:IsShown() and not b.icons.TANK:IsShown())
    live={tank=false,healer=false,dps=false}
    fire("LFG_LIST_ROLE_UPDATE")
    assert(not b.icons.DAMAGER:IsShown() and #requests==before)
    active=nil
    C_LFGListRoles=nil
    UnitGroupRolesAssigned=oldAssigned
    assert(cached.roles.TANK==1 and cached.roles.HEALER==1)
    -- Self-pinned active solo zone fallback: synthesized pin, zone changes, combat deferral, and isolation.
    do
        local function colorOf(token)
            local r,g,bCol=R.DS.rgba(token)
            return table.concat({r,g,bCol},",")
        end
        local textSecondary,textFaint,delistedText=colorOf("textSecondary"),colorOf("textFaint"),colorOf("delistedText")
        local oldRealZone,oldZone,oldMembers,oldRows=GetRealZoneText,GetZoneText,GetNumGroupMembers,R.rows
        local realZone,zoneText="铁炉堡","丹莫罗"
        GetRealZoneText=function() return realZone end
        GetZoneText=function() return zoneText end
        assert(events.events.ZONE_CHANGED_NEW_AREA and events.events.ZONE_CHANGED and events.events.PLAYER_ENTERING_WORLD,"zone events must be registered on main event frame")
        -- 1. Synthesized active solo pin (absent from search results) uses GetRealZoneText -> GetZoneText fallback.
        active={activityIDs={result}}
        GetNumGroupMembers=function() return 0 end
        R.rows={}
        R.draw()
        assert(b.row and b.row.pinned and b.row.n==1 and b.area.text=="铁炉堡" and b.area.textColor==textSecondary,"synthesized active solo pin must show current zone")
        GetNumGroupMembers=oldMembers
        local secret,prior={},issecretvalue
        issecretvalue=function(value) return value==secret end
        for _,bad in ipairs({"", "  ", "|Kt123|k", 123, secret}) do
            realZone,zoneText=bad,"丹莫罗"
            local synth=R.pin(R.selected,{})
            assert(synth and synth.areaName=="丹莫罗","invalid GetRealZoneText must fall back to GetZoneText")
        end
        GetRealZoneText=nil
        assert(R.pin(R.selected,{}).areaName=="丹莫罗","missing GetRealZoneText must fall back to GetZoneText")
        GetRealZoneText=function() return realZone end
        realZone,zoneText=secret,"  "
        R.draw()
        assert(b.area.text=="—" and not b.row.areaName and b.area.textColor==textFaint,"unknown current zone must render faint dash")
        issecretvalue=prior
        -- Native zone name passes through R.nativeName.
        local oldNative=R.nativeName
        R.nativeName=function(name) return name and ("["..name.."]") end
        realZone="暴风城"
        assert(R.pin(R.selected,{}).areaName=="[暴风城]","current zone must pass through R.nativeName")
        R.nativeName=oldNative
        -- 2. Zone changes update synthesized pin without searching or unnecessary redraws; combat defers redraw.
        local draws,origDraw=0,R.draw
        R.draw=function(...) draws=draws+1; return origDraw(...) end
        realZone="暴风城"
        origDraw()
        assert(b.area.text=="暴风城")
        draws=0
        fire("ZONE_CHANGED_NEW_AREA")
        fire("ZONE_CHANGED")
        advance(.25)
        assert(draws==0,"unchanged zone must not trigger redraw")
        realZone="艾尔文森林"
        fire("ZONE_CHANGED_NEW_AREA")
        advance(.25)
        assert(draws==1 and b.area.text=="艾尔文森林" and #requests==before,"zone change must update synthesized pin once without search")
        realZone="西部荒野"
        fire("ZONE_CHANGED")
        advance(.25)
        assert(draws==2 and b.area.text=="西部荒野" and #requests==before,"ZONE_CHANGED must update when zone text changes")
        realZone="通灵学院"
        fire("PLAYER_ENTERING_WORLD")
        advance(.25)
        assert(draws==3 and b.area.text=="通灵学院" and #requests==before,"loading screen transition must update synthesized pin")
        -- Combat defers zone redraw until combat ends.
        realZone="西瘟疫之地"
        fire("PLAYER_REGEN_DISABLED")
        fire("ZONE_CHANGED_NEW_AREA")
        advance(.5)
        assert(draws==3 and b.area.text=="通灵学院","combat must defer zone redraw")
        fire("PLAYER_REGEN_ENABLED")
        advance(.25)
        assert(draws==4 and b.area.text=="西瘟疫之地" and #requests==before,"zone redraw must flush after leaving combat")
        -- Hidden panel skips redraw on zone change and refreshes when reopened.
        R.panel:Hide()
        realZone="东瘟疫之地"
        fire("ZONE_CHANGED_NEW_AREA")
        advance(.5)
        assert(draws==4,"hidden panel must not redraw on zone change")
        R.panel:Show()
        assert(draws==5 and b.area.text=="东瘟疫之地","reopening panel must show updated current zone")
        button("查找队伍"):OnClick()
        draws=0
        realZone="荆棘谷"
        fire("ZONE_CHANGED_NEW_AREA")
        advance(.25)
        assert(draws==0,"Find Groups must ignore zone changes for a hidden solo pin")
        button("查找玩家"):OnClick()
        assert(b.area.text==realZone and #requests==before)
        -- 3. Matched search row with readable zone keeps search source and skips zone-change redraws.
        local searchOwn=copyRow(cached)
        searchOwn.own,searchOwn.delisted,searchOwn.areaName=true,false,"希利苏斯"
        R.rows={searchOwn}
        origDraw()
        assert(b.area.text=="希利苏斯","readable search zone must win over current zone")
        draws=0
        realZone="安戈洛环形山"
        fire("ZONE_CHANGED_NEW_AREA")
        advance(.25)
        assert(draws==0 and b.area.text=="希利苏斯","matched search zone must not redraw on player zone change")
        -- 4. Active own solo search row missing areaName falls back to current zone without polluting R.rows.
        searchOwn.areaName=nil
        origDraw()
        assert(b.area.text=="安戈洛环形山" and searchOwn.areaName==nil,"fallback must not mutate search snapshot row")
        draws=0
        realZone="塔纳利斯"
        fire("ZONE_CHANGED_NEW_AREA")
        advance(.25)
        assert(draws==1 and b.area.text=="塔纳利斯" and searchOwn.areaName==nil,"zone change updates active own fallback without polluting snapshot")
        -- 5. Never leak player's zone to inactive/delisted own row, other players, multi-person pin, or unlisted state.
        active=nil
        origDraw()
        assert(b.area.text=="—" and not b.row.areaName,"inactive own row without search zone must not read current zone")
        active={activityIDs={result}}
        searchOwn.delisted=true
        origDraw()
        assert(b.area.text=="—" and not b.row.areaName and b.area.textColor==delistedText,"delisted own row must not get current zone")
        local otherSolo=copyRow(cached)
        otherSolo.key,otherSolo.own,otherSolo.delisted,otherSolo.areaName="otherNoZone",false,false,nil
        active=nil
        R.rows={otherSolo}
        origDraw()
        assert(b.area.text=="—" and not b.row.areaName,"other player row must never receive current zone")
        draws=0
        realZone="加基森"
        fire("ZONE_CHANGED_NEW_AREA")
        advance(.25)
        assert(draws==0,"unlisted state must not redraw on zone change")
        active={activityIDs={result}}
        GetNumGroupMembers=function() return 2 end
        local groupPin=R.pin(R.selected,{})
        assert(groupPin and groupPin.n==2 and not groupPin.areaName,"multi-person pin must not receive solo zone")
        R.rows={}
        origDraw()
        draws=0
        realZone="菲拉斯"
        fire("ZONE_CHANGED_NEW_AREA")
        advance(.25)
        assert(draws==0,"multi-person pin must not redraw on zone change")
        R.draw=origDraw
        active=nil
        GetRealZoneText,GetZoneText,GetNumGroupMembers,R.rows=oldRealZone,oldZone,oldMembers,oldRows
        R.draw()
        print("PASS self-pinned solo zone fallback, zone transitions, combat deferral and isolation")
    end
    cached.own=false
    R.draw()
    info.isDelisted=true
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
    advance(.5)
    assert(b.row.delisted and b.statusTag:IsShown() and not b.invite:IsShown() and not b.action:IsShown())
    assert(b.area.text=="—" and not b.row.areaName)
    button("查找队伍"):OnClick()
    assert(not showsLabel(R.panel,"所在区域"))
    assert(not b:IsShown() and #requests==before)
    assert(b.parent.parent.h==468 and b.parent.parent.point[3]==-101)
    button("查找玩家"):OnClick()
    assert(b:IsShown() and tank._state=="active")
    R.select(nil)
    assert(summary.text=="未选择活动")
    assert(tank._state=="default" and druid._state=="default" and not b:IsShown())
    print("PASS player layout, local multi-select, counts, stale target, invite cooldown, whisper, self and delisting")
    R.panel:Hide()
    assert(not R.nextRefresh and R.db.auto and not R.db.selected)
    R.db.recentActivities={1116,1118,999999}
    local restored={}
    for line in io.lines(root.."RallyCall.toc") do
        local path=line:match("^([%w_/]+%.lua)%s*$")
        if path then assert(loadfile(root..path))("RallyCall",restored) end
    end
    local login=frames[#frames]
    local originalPrint=print
    print=function(msg) assert(not msg:find("/rally",1,true)) end
    login:OnEvent("ADDON_LOADED","RallyCall")
    login:OnEvent("PLAYER_LOGIN")
    print=originalPrint
    assert(not restored.startupNotice and not restored.updateNotice)
    restored.panel:Show()
    assert(restored.db.delay==60 and restored.auto and restored.sortMode==R.sortMode)
    assert(restored.panel.scale==1.1 and restored.db.locked and restored.db.transparency==40)
    assert(not restored.selected and not restored.nextRefresh and #requests==before)
    local recent=restored.recentActivities()
    assert(#recent==2 and recent[1].id==1116 and recent[2].id==1118)
    local shortcut
    for _,w in ipairs(frames) do
        if w.activity==recent[2] and w.caption then shortcut=w end
    end
    assert(shortcut:IsShown() and shortcut.parent:IsShown())
    shortcut:OnClick()
    assert(#requests==before+1 and requests[#requests]==1118)
    assert(table.concat(restored.db.recentActivities,",")=="1118,1116,999999")
    assert(not shortcut.parent.parent.parent:IsShown())
    restored.select(nil)
    assert(shortcut.parent.parent.parent:IsShown() and #requests==before+1)
    restored.panel:Hide()
    print("PASS empty artwork, shared selector, recent activity persistence, eligibility and quick search")
    print("PASS navigation, three new categories, single search, group-only results and settings")
end

-- Recruitment uses the native comment widget and separate solo/group roles.
R.panel:Show()
do
    local leader,removed,posted,updated,solo,role=true,0
    local native=CreateFrame("Frame")
    local comment=CreateFrame("ScrollFrame",nil,native)
    local box=CreateFrame("EditBox",nil,comment)
    function native:SetDirty(value) self.dirty=value end
    box.OnTextChanged=function(_,userInput)
        if userInput then native:SetDirty(true) end
    end
    local function typeNote(text)
        box.text=text
        box:OnTextChanged(true)
    end
    box.Instructions=CreateFrame("Font",nil,box)
    comment:SetSize(394,47)
    box:SetWidth(376)
    box.Instructions:SetWidth(394)
    box.Instructions:SetText("native")
    box.insets={1,2,3,4}
    function box:GetTextInsets() return unpack(self.insets) end
    function box:SetTextInsets(...) self.insets={...} end
    box.Instructions:SetPoint("TOPLEFT",box,"TOPLEFT",1,-2)
    function box.Instructions:GetNumPoints() return 1 end
    function box.Instructions:GetPoint() return unpack(self.point) end
    function box.Instructions:GetFont() return "native.ttf",16,"OUTLINE" end
    function box.Instructions:SetFont(face,size,flags)
        self.face,self.fontSize,self.flags=face,size,flags
    end
    box.SetFont=box.Instructions.SetFont
    function box:GetFont() return self.face,self.fontSize,self.flags end
    box:SetFont("input.ttf",15,"OUTLINE")
    comment.EditBox=box
    comment:SetFrameStrata("HIGH")
    native.ActivityView={Comment=comment}
    native.OnShow=function() end
    LFGListingFrame=native
    function methods:IsVisible() return self.shown end
    function methods:IsEnabled() return true end
    function methods:GetNumPoints() return 0 end
    function UnitIsGroupLeader() return leader end
    function UnitSetRole(_,r) role=r end
    C_LFGListRoles={SetRoles=function(r) solo=r;return true end}
    local api=C_LFGList
    api.GetAvailableActivities=function(cat) return cat==2 and {812,797} or {} end
    api.GetActivityInfoTable=function(id)
        return {categoryID=2,fullName="副本"..id,maxNumPlayers=5,
            minLevelSuggestion=id==812 and 55 or 60,maxLevelSuggestion=id>17 and 60 or nil}
    end
    api.IsPlayerAuthenticatedForLFG=function() return true end
    api.ClearCreationTextFields=function() box.text="" end
    api.CopyActiveEntryInfoToCreationFields=function() box.text=active.comment end
    api.CreateListing=function(data) posted=data;return true end
    api.UpdateListing=function(data) updated=data;return true end
    api.RemoveListing=function() removed=removed+1 end
    local start=#frames
    local function control(name)
        for i=start+1,#frames do
            local b=frames[i]
            if b.caption and b.caption.text==name then return b end
        end
        error("missing recruitment control "..name)
    end
    local function click(name)
        local b=control(name)
        assert(b._enabled and b.OnClick,name)
        b:OnClick()
    end
    active=nil
    R.selected=R.activity(812,"黑石塔下层",2)
    local selected=R.selected
    typeNote("官方未发布的草稿")
    R.openRecruit()
    assert(comment.parent==native and native.dirty and box.text=="官方未发布的草稿")
    native:SetDirty(false)
    R.recruitButton:OnClick()
    assert(comment.parent~=native and control("坦克")._state=="default")
    local dialog=comment.parent.parent
    local shade=dialog.parent
    assert(not hasText("创建队伍    单人") and shade:GetAlpha()==0)
    animate(.06)
    assert(shade:GetAlpha()>0 and shade:GetAlpha()<1 and dialog.point[5]>0 and dialog:GetScale()<1)
    animate(R.DS.motion.dialog)
    assert(shade:GetAlpha()==1 and dialog.point[5]==0)
    assert(R.panel:GetFrameStrata()=="HIGH")
    assert(shade:GetFrameStrata()=="HIGH" and shade:GetFrameLevel()>action:GetFrameLevel())
    assert(dialog:GetFrameLevel()>shade:GetFrameLevel() and box:GetFrameLevel()>dialog:GetFrameLevel())
    assert(dialog:GetFrameStrata()=="HIGH" and box:GetFrameStrata()=="HIGH")
    local tank,heal,dps=control("坦克"),control("治疗"),control("输出")
    assert(tank.point[3]==heal.point[3] and heal.point[3]==dps.point[3])
    assert(tank.point[2]+tank.w<heal.point[2] and heal.point[2]+heal.w<dps.point[2])
    assert(dps.point[2]+dps.w==comment.parent.point[2]+comment.parent.w)
    do
        for _,b in ipairs({tank,heal,dps}) do
            b:Show(); b.face:Show() -- Mock frames must be explicitly shown.
            assert(b.face~=b and not b.face.mouseEnabled and b.roleIcon.parent==b.face)
            assert(b.caption.point[2]==b.face and b.checkBox.point[2]==b.face)
            assert(b.roleIcon.point[2]+b.roleIcon.w<=b.caption.point[4])
            assert(b.caption.point[4]+b.caption.w<=b.checkBox.point[4] and b.checkBox.point[4]+b.checkBox.w<=b.w)
            assert(b.checkBox.mouseEnabled==false and b.checkBox.mark._lines and not b.tick)
        end
        checkRowCheckbox(tank)
        local target=tank.point
        tank:OnMouseDown("LeftButton")
        animate(.04)
        assert(tank.face.point[5]<0 and tank.point==target and tank.checkBox.rail:GetScale()<1)
        tank:OnMouseUp("LeftButton")
        animate(.10); animate(.2)
        assert(tank.face.point[5]==0 and not tank.face.OnUpdate and tank.checkBox.rail:GetScale()==1)
    end
    assert(hasText("已选 1 / 2"))
    assert(box:GetWidth()==246, "edit box must fit the 264-unit viewport including scrollbar space")
    assert(box.Instructions:GetWidth()==230, "hint must fit the padded text area")
    assert(table.concat(box.insets,",")=="8,8,6,6")
    assert(box.Instructions.point[4]==8 and box.Instructions.point[5]==-6)
    assert(box.face=="input.ttf" and box.fontSize==12 and box.flags=="")
    assert(box.Instructions.fontSize==12 and dialog.w==712 and dialog.h==392)
    checkFooterActions(control("发布招募"),control("关闭"),control("取消招募"))
    local first,second=control("副本812"),control("副本797")
    assert(first.point[3]==second.point[3] and math.abs(first.point[2]-second.point[2])==196)
    assert(first.levelLabel.text=="(55-60)" and second.levelLabel.text=="(60)")
    assert(first.levelLabel.align=="RIGHT" and first.levelLabel.fontSize==11)
    assert(first.levelLabel.w==64 and first.levelLabel.point[2]+first.levelLabel.w==186)
    assert(first.caption.w<second.caption.w)
    first.levelLabel.naturalWidth=62
    assert(first.checkBox and first.checkBox:GetValue() and first.checkBox.mark:GetAlpha()==1)
    assert(not first.checkBox.mark.OnUpdate and control("清空"):IsShown())
    checkRowCheckbox(second)
    assert(hasText("已选 1 / 2"))
    click("清空")
    assert(not first.checkBox:GetValue())
    assert(hasText("已选 0 / 2") and not control("清空"):IsShown() and not control("发布招募")._enabled)
    click("副本812")
    assert(first.caption.w==156-62-5)
    first.levelLabel.naturalWidth=nil
    click("副本797")
    assert(hasText("已选 2 / 2"))
    click("坦克")
    click("治疗")
    assert(tank.checkBox:GetValue() and heal.checkBox:GetValue() and not dps.checkBox:GetValue())
    typeNote("临时输入")
    assert(native.dirty)
    click("关闭")
    animate(.04)
    local partial=shade:GetAlpha()
    assert(partial>0 and partial<1 and shade:IsShown())
    R.openRecruit()
    assert(not native.dirty and box.text=="" and comment.parent~=native)
    assert(shade:GetAlpha()==partial)
    animate(.2)
    assert(shade:IsShown() and shade:GetAlpha()==1)
    do
        local escape=findWidget(function(w) return w.name=="RallyCallPanelEscape" end)
        panelEscape(shade)
        animate(.04)
        panelEscape(shade)
        animate(.2)
        assert(escape:IsShown() and R.panel:IsShown() and R.panel:GetAlpha()==1)
    end
    assert(not shade:IsShown() and not shade.OnUpdate)
    assert(comment:GetFrameStrata()=="HIGH")
    assert(comment.parent==native and box.Instructions.text=="native")
    assert(box:GetWidth()==376 and box.Instructions:GetWidth()==394)
    assert(table.concat(box.insets,",")=="1,2,3,4")
    assert(box.Instructions.point[4]==1 and box.Instructions.point[5]==-2)
    assert(box.face=="input.ttf" and box.fontSize==15 and box.flags=="OUTLINE")
    assert(box.Instructions.face=="native.ttf" and box.Instructions.fontSize==16 and box.Instructions.flags=="OUTLINE")
    R.openRecruit()
    animate(.2)
    assert(control("治疗")._state=="active" and heal.checkBox:GetValue() and tank.checkBox:GetValue())
    Enum=Enum or {}
    Enum.LFGEntryGeneralPlaystyle={None=0,FunRelaxed=2,FunSerious=3,Expert=4}
    native.ActivityView.PlayStyleDropdown={}
    GetGeneralPlaystyleString=function(id) return "风格"..id end
    native.ActivityView.generalPlaystyle=0
    click("发布招募")
    assert(posted.generalPlaystyle==3,"missing default playstyle")
    assert(not hasText("游戏风格 · 风格3"))
    assert(#posted.activityIDs==2 and solo.tank and solo.healer and not solo.dps)
    local entry=R.recruitButton
    assert(not entry._enabled and entry.caption.text=="提交中…" and not entry.icon:IsShown())
    assert(not tank._enabled and not control("团队副本")._enabled)
    tank:OnClick()
    assert(tank.checkBox:GetValue(), "submitting cannot change the selected roles")
    R.recruitEvent("LFG_LIST_ENTRY_CREATION_FAILED")
    assert(entry._enabled and entry.caption.text=="创建队伍" and entry.icon:IsShown())
    assert(comment.parent~=native)
    -- A rejected creation can be followed by a refresh with no active listing.
    R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    animate(.2)
    assert(entry.caption.text=="创建队伍" and shade:IsShown() and comment.parent~=native,
        "failed create closed the draft while entry still says "..entry.caption.text)
    assert(hasText("游戏返回创建失败，请检查系统提示"))
    native.ActivityView.generalPlaystyle=4
    click("发布招募")
    assert(posted.generalPlaystyle==Enum.LFGEntryGeneralPlaystyle.FunSerious)
    local hasEntry=api.HasActiveEntryInfo
    api.HasActiveEntryInfo=function() return false end
    active={activityIDs={812,797}}
    R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    assert(shade:IsShown() and entry.caption.text=="提交中…")
    api.HasActiveEntryInfo=hasEntry
    active={activityIDs={812,797},comment="来治疗",voiceMode=2,newPlayerFriendly=true}
    R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    animate(.2)
    assert(comment.parent==native and R.selected==selected)
    assert(entry.caption.text=="管理招募" and entry._variant=="primary" and not entry.icon.mask:IsShown())
    typeNote("官方尚未保存的修改")
    R.openRecruit()
    assert(comment.parent==native and box.text=="官方尚未保存的修改" and native.dirty)
    native:SetDirty(false)
    R.openRecruit()
    assert(box:GetWidth()==246 and box.Instructions:GetWidth()==230)
    assert(box.fontSize==12)
    typeNote("放弃修改")
    assert(box.fontSize==12)
    R.closeRecruit()
    assert(box:GetWidth()==376 and box.Instructions:GetWidth()==394)
    assert(box.fontSize==15)
    assert(not native.dirty and box.text==active.comment)
    R.openRecruit()
    assert(dps.checkBox:GetValue() and not tank.checkBox:GetValue() and not heal.checkBox:GetValue())
    click("坦克")
    assert(tank.checkBox:GetValue() and not dps.checkBox:GetValue() and dps._state=="default")
    click("坦克")
    assert(tank.checkBox:GetValue() and not heal.checkBox:GetValue() and not dps.checkBox:GetValue())
    click("副本797")
    assert(not second.checkBox:GetValue() and hasText("已选 1 / 2"))
    checkFooterActions(control("更新招募"),control("关闭"),control("取消招募"))
    click("更新招募")
    assert(updated.generalPlaystyle==nil)
    assert(role=="TANK" and updated.voiceMode==2 and updated.newPlayerFriendly)
    R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    assert(comment.parent~=native)
    active.activityIDs={812}
    R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    assert(comment.parent==native)
    active.comment="|Ku77|k"
    leader=false
    R.recruitEvent("PARTY_LEADER_CHANGED")
    R.openRecruit()
    assert(entry.caption.text=="查看招募" and entry._enabled and entry._variant=="secondary")
    local memberNote=findWidget(function(w) return w.text=="|Ku77|k" and w:IsShown() end)
    assert(memberNote.align=="LEFT" and memberNote.valign=="TOP" and memberNote.wrap, "member note must wrap from top left")
    assert(not control("团队副本")._enabled)
    assert(not first._enabled and first.checkBox:GetValue() and first.checkBox.mouseEnabled==false)
    assert(comment.parent==native and not control("更新招募"):IsShown() and not control("坦克")._enabled)
    local readOnly=tank.checkBox:GetValue()
    tank:OnEnter(); tank:OnMouseDown("LeftButton"); tank:OnClick(); tank:OnLeave()
    assert(tank.checkBox:GetValue()==readOnly and not tank.checkBox.hover and not tank.face.OnUpdate)
    print("PASS RALLYCALL-55 role checkbox motion, fixed target, solo and group rules, pending and read-only")
    leader=true
    R.recruitEvent("PARTY_LEADER_CHANGED")
    R.openRecruit()
    click("取消招募")
    advance(3.1)
    assert(removed==0)
    click("取消招募")
    click(R.DS.colorize("确认取消","danger"))
    assert(removed==1 and entry.caption.text=="提交中…")
    active=nil
    R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    assert(comment.parent==native)
    R.openRecruit()
    assert(entry.caption.text=="创建队伍" and entry.icon.mask:IsShown())
    assert(control("坦克")._state=="default")
    native:Show()
    assert(comment.parent==native)
    native:Hide()
    local available=12
    local oldInfo=api.GetActivityInfoTable
    api.GetActivityInfoTable=function(id)
        if id==999 then return {categoryID=120,fullName="自定义活动"} end
        return oldInfo(id)
    end
    api.GetLfgCategoryInfo=function(id) return {autoChooseActivity=id==120} end
    api.GetAvailableActivities=function(cat)
        local items={}
        if cat==120 then return {999} end
        if cat==2 then for i=1,available do items[i]=i end end
        return items
    end
    R.openRecruit()
    local grid=control("副本1").parent
    local view=grid.parent
    assert(control("副本1").levelLabel.text=="" and control("副本1").caption.w==156)
    assert(grid.h==212 and view.h==212)
    view:OnMouseWheel(-1)
    assert(view:GetVerticalScroll()==0)
    R.closeRecruit()
    available=17
    R.openRecruit()
    assert(grid.h==320)
    view:OnMouseWheel(-5)
    R.recruitEvent("LFG_LIST_AVAILABILITY_UPDATE")
    assert(view:GetVerticalScroll()==108)
    for i=1,17 do click("副本"..i) end
    assert(hasText("已选 16 / 17"))
    assert(control("副本17")._state=="default" and control("副本16")._state=="active")
    assert(not control("副本17").checkBox:GetValue() and control("副本16").checkBox:GetValue())
    local size=GetNumGroupMembers
    GetNumGroupMembers=function() return 5 end
    R.recruitEvent("GROUP_ROSTER_UPDATE")
    assert(not control("发布招募")._enabled)
    GetNumGroupMembers=size
    local function checkCategoryTab(selected)
        local nav=control("地下城").parent
        assert(nav.w==710 and nav.h==38)
        for i,category in ipairs(R.categories) do
            local tab=control(R.L(category.key))
            assert(tab.parent==nav and tab.h==32 and tab.w==100 and tab.point[2]==12+(i-1)*106)
            assert(tab._variant=="ghost" and tab.caption.fontSize==R.DS.type.body.size)
            assert(tab.underline:IsShown()==(i==selected))
        end
    end
    checkCategoryTab(1)
    local oldLevel = UnitLevel
    UnitLevel = function() return 52 end
    click("团队副本")
    checkCategoryTab(2)
    assert(showsLabel(dialog, "尚未解锁团队副本"), "missing recruitment raid level hint")
    assert(showsLabel(dialog, "角色达到 60 级后即可查看团队副本"))
    assert(showsLabel(dialog, "当前等级：52 / 60"))
    assert(not showsLabel(dialog, "已选 0 / 0") and not showsLabel(dialog, "请至少选择一项活动"))
    assert(not control("发布招募")._enabled)
    local language = R.locale
    R.locale = "enUS"
    R.recruitEvent("CVAR_UPDATE", "unrelatedSetting")
    assert(showsLabel(dialog, "当前等级：52 / 60"))
    R.recruitEvent("CVAR_UPDATE", "disableSuggestedLevelActivityFilter")
    assert(showsLabel(dialog, "Raids not unlocked yet") and showsLabel(dialog, "Current level: 52 / 60"))
    R.locale = language
    R.recruitEvent("LFG_LIST_AVAILABILITY_UPDATE")
    assert(showsLabel(dialog, "当前等级：52 / 60"))
    UnitLevel = oldLevel
    R.recruitEvent("PLAYER_LEVEL_UP", 60)
    assert(showsLabel(dialog, "暂无可用的团队副本") and not showsLabel(dialog, "当前等级：52 / 60"))
    assert(view:GetVerticalScroll()==0)
    checkCategoryTab(2)
    assert(not control("清空"):IsShown() and not control("副本17"):IsShown())
    click("任务和地图")
    checkCategoryTab(3)
    assert(showsLabel(dialog, "当前没有可选的活动") and not showsLabel(dialog, "尚未解锁团队副本"))
    click("团队副本")
    assert(showsLabel(dialog, "暂无可用的团队副本") and not showsLabel(dialog, "当前等级：52 / 60"))
    click("自定义")
    checkCategoryTab(5)
    local auto=control("自定义活动")
    assert(not auto._enabled and auto.checkBox:GetValue() and auto.checkBox.mark:GetAlpha()==1)
    auto:OnEnter()
    auto:OnMouseDown("LeftButton")
    animate(.2)
    assert(not auto.checkBox.hover and not auto.checkBox.rail.OnUpdate)
    auto:OnLeave()
    local save=control("发布招募")
    assert(not save._enabled and hasText("请填写招募说明"))
    box:SetText("   ")
    assert(not save._enabled)
    box:SetText("一起打")
    assert(save._enabled)
    box:SetText("")
    assert(not save._enabled)
    api.IsPlayerAuthenticatedForLFG=function() return false end
    click("地下城")
    click("自定义")
    assert(not save._enabled and hasText("该分类需要账号验证"))
    click("地下城")
    assert(hasText("请至少选择一项活动"))
    assert(hasText("已选 0 / 17"))
    checkCategoryTab(1)
    print("PASS RALLYCALL-55 recruitment tabs and category changes while editing")
    assert(not control("发布招募")._enabled)
    click("副本2")
    native.ActivityView.PlayStyleDropdown=nil
    api.CreateListing=function(data)
        assert(data.generalPlaystyle==Enum.LFGEntryGeneralPlaystyle.FunSerious)
        active={activityIDs=data.activityIDs}
        R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
        return true
    end
    click("发布招募")
    animate(.2)
    assert(comment.parent==native and R.recruitButton._enabled and active.activityIDs[1]==2)
    assert(R.message=="招募已保存")
    fire("LFG_LIST_ENTRY_EXPIRED_TIMEOUT")
    assert(R.message=="招募已保存")
    active=nil
    fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    assert(entry.caption.text=="创建队伍" and R.message=="招募已结束")
    fire("LFG_LIST_ENTRY_EXPIRED_TIMEOUT")
    assert(R.message=="招募已过期，请重新发布")
    fire("LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS")
    assert(R.message=="队伍人数超出上限，招募已失效")
    do
        local available,info,create=api.GetAvailableActivities,api.GetActivityInfoTable,api.CreateListing
        api.GetAvailableActivities=function(cat) return cat==114 and {838} or available(cat) end
        api.GetActivityInfoTable=function(id)
            if id==838 then return {categoryID=114,fullName="Raid 838",maxNumPlayers=40} end
            return info(id)
        end
        local pick
        for _,w in ipairs(frames) do if w.Sync and w.parent.parent==dialog then pick=w end end
        R.db.raidRules[UnitGUID("player")]={lines={[1]="A",[4]="B"}}
        R.selected=R.activity(838,"Raid 838",114)
        R.openRecruit()
        assert(pick:IsShown() and pick.caption.text=="不发送")
        pick:OnClick()
        animate(.2)
        local option=control("4  B")
        local pickerMenu=option.parent
        checkMenuHover(option)
        option:OnEnter()
        animate(.05)
        pick:OnClick()
        assert(not option.mouseEnabled and not pickerMenu:IsOpen())
        animate(.04)
        pick:OnClick()
        assert(control("4  B")==option and option.mouseEnabled and not option._hovered)
        assert(option.bg.fill==table.concat({R.DS.rgba("transparent")},","))
        animate(.2)
        print("PASS RALLYCALL-55 raid reminder option hover and immediate reopen")
        panelEscape(pickerMenu)
        animate(.04)
        panelEscape(pickerMenu)
        animate(.2)
        assert(R.overlayStack:Top()==shade and shade:IsOpen() and comment.parent~=native)
        assert(pick.caption.text=="不发送" and not R.raidReminder())
        pick:OnClick()
        click("4  B")
        assert(pick.caption.text=="B" and not R.raidReminder())
        api.CreateListing=function() return false end
        click("发布招募")
        assert(not R.raidReminder())
        api.CreateListing=function(data) posted=data;return true end
        click("发布招募")
        assert(not R.raidReminder() and not posted.reminder)
        active={activityIDs={838},comment=""}
        fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
        animate(.2)
        assert(R.raidReminder()=="B")
        R.openRecruit()
        assert(pick.caption.text=="B")
        pick:OnClick()
        click("1  A")
        click("关闭")
        animate(.2)
        assert(R.raidReminder()=="B")
        active=nil
        fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
        fire("GROUP_LEFT")
        R.openRecruit()
        assert(pick.caption.text=="不发送" and not R.raidReminder())
        R.db.raidRules[UnitGUID("player")]=nil
        pick:OnClick()
        assert(showsLabel(dialog,R.L("RAID_NO_TEMPLATES")))
        click("地下城")
        assert(not pick:IsShown())
        R.closeRecruit()

        -- A solo listing and actual group membership are independent. Use the real
        -- create dialog and confirmation callback, then change only the game roster.
        local function testFirstJoins()
            local group,raid,count,guid,chat=IsInGroup,IsInRaid,GetNumGroupMembers,UnitGUID,C_ChatInfo
            local wasLeader=UnitIsGroupLeader
            local me=guid("player")
            local members,inRaid,sent={},false,{}
            IsInGroup=function() return #members>0 end
            UnitIsGroupLeader=function() return #members>0 and leader end
            IsInRaid=function() return inRaid end
            GetNumGroupMembers=function() return #members>0 and #members+1 or 0 end
            UnitGUID=function(unit)
                if unit=="player" or (inRaid and unit=="raid1") then return me end
                local i=tonumber(unit:match(inRaid and "^raid(%d+)$" or "^party(%d+)$"))
                if i then return members[inRaid and i-1 or i] end
            end
            C_ChatInfo={SendChatMessage=function(msg,channel) sent[#sent+1]=channel..":"..msg end}
            R.db.raidRules[me]={lines={[4]="B"}}
            local function roster(isRaid,...)
                members,inRaid={...},isRaid
                fire("GROUP_ROSTER_UPDATE")
            end
            local function expect(want)
                local actual=table.concat(sent,",")
                assert(actual==want,"expected ["..want.."], got ["..actual.."]")
                sent={}
            end
            local function reset()
                active,members,inRaid=nil,{},false
                fire("GROUP_LEFT")
                fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
            end
            local function publish(beforeConfirm,dungeon)
                R.openRecruit()
                click("团队副本")
                if not control("Raid 838").checkBox:GetValue() then click("Raid 838") end
                pick:OnClick()
                click("4  B")
                if dungeon then click("地下城");click("副本2") end
                click("发布招募")
                if beforeConfirm then beforeConfirm() end
                active={activityIDs=posted.activityIDs,comment=""}
                fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
                animate(.2)
                assert(R.raidReminder()==(not dungeon and "B" or nil))
            end
            publish()
            roster(false,"One")
            advance(2)
            expect("")
            roster(false,"One","Two")
            advance(1)
            expect("PARTY:B")
            roster(true,"Two","One")
            advance(4)
            expect("")
            roster(true,"One","Two","Three")
            advance(3)
            expect("RAID:B")
            reset()
            publish()
            roster(true,"First")
            advance(3)
            expect("RAID:B")
            reset()
            publish()
            roster(false,"First")
            advance(1)
            roster(true,"First","Second")
            advance(2)
            expect("RAID:B")
            advance(3)
            expect("")
            reset()
            publish()
            roster(false,"First")
            inRaid=true -- The conversion event can arrive after the timer.
            advance(3)
            expect("RAID:B")
            roster(true,"First")
            advance(3)
            expect("")
            reset()
            print("PASS first party or raid join, batching and conversion before or after delivery")

            publish(function() roster(false,"Early");advance(4);expect("") end)
            advance(3)
            expect("PARTY:B")
            reset()
            roster(false,"Existing")
            publish()
            advance(4)
            expect("")
            roster(false,"Existing","New")
            advance(3)
            expect("PARTY:B")
            reset()
            publish()
            active=nil
            fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
            assert(not R.raidReminder())
            roster(false,"Unrelated")
            advance(4)
            expect("")
            reset()
            publish(nil,true)
            roster(false,"Dungeon")
            advance(4)
            expect("")
            reset()
            publish()
            roster(false,"First")
            leader=false
            advance(3)
            expect("")
            assert(not R.raidReminder())
            leader=true
            reset()
            print("PASS listing confirmation race, existing party baseline, solo delist, leadership and dungeon isolation")

            -- In a forming party, neither a queued announcement nor a later
            -- recruit can inherit the rules of an abandoned raid listing.
            publish()
            roster(false,"First")
            advance(1)
            R.openRecruit()
            click("取消招募")
            click(R.DS.colorize("确认取消","danger"))
            active=nil
            fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
            animate(.2)
            assert(not R.raidReminder())
            advance(2)
            roster(false,"First","Unrelated")
            advance(3)
            expect("")
            reset()
            for _,event in ipairs({"LFG_LIST_ENTRY_EXPIRED_TIMEOUT","LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS",
                "LFG_LIST_ACTIVE_ENTRY_UPDATE"}) do
                publish()
                roster(false,"First")
                fire(event) -- A late notification while the listing is still valid.
                assert(R.raidReminder()=="B")
                active=nil
                fire(event)
                assert(not R.raidReminder())
                advance(4)
                expect("")
                reset()
            end
            for _,converted in ipairs({false,true}) do
                publish()
                roster(converted,"First")
                active={activityIDs={2},comment=""} -- Changed in the native listing UI.
                fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
                roster(converted,"First","Dungeon")
                advance(3)
                expect("")
                assert(not R.raidReminder())
                reset()
            end
            publish()
            roster(false,"First")
            local readActivity=api.GetActivityInfoTable
            api.GetActivityInfoTable=function() return nil end
            fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
            advance(3)
            expect("") -- No speculative send when the listing cannot be verified.
            api.GetActivityInfoTable=readActivity
            fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
            roster(false,"First","Second")
            advance(3)
            expect("PARTY:B")
            reset()
            for _,converted in ipairs({false,true}) do
                publish()
                roster(converted,"First")
                inRaid=true -- Promotion may be visible before the roster notification.
                active=nil
                fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
                advance(3)
                expect("RAID:B")
                reset()
            end
            print("PASS cancel, delist, expiry and external dungeon switch stop party reminders, unlisted raid retained")

            -- Group membership can arrive before the initial leader flag.
            publish()
            leader=false
            roster(false,"First")
            assert(R.raidReminder()=="B")
            advance(.5)
            leader=true
            fire("PARTY_LEADER_CHANGED")
            advance(2.5)
            expect("PARTY:B")
            leader=false
            fire("PARTY_LEADER_CHANGED")
            assert(not R.raidReminder(),"losing confirmed leadership must clear immediately")
            leader=true
            reset()
            publish()
            leader=false
            roster(false,"First")
            leader=true -- No follow-up event. The bounded recheck must suffice.
            advance(1)
            advance(2)
            expect("PARTY:B")
            reset()
            publish()
            leader=false
            roster(false,"First")
            advance(4)
            assert(not R.raidReminder(),"initial leadership check must time out")
            leader=true
            fire("PARTY_LEADER_CHANGED")
            advance(4)
            expect("")
            reset()
            publish()
            leader=false
            roster(false,"Abandoned")
            reset()
            leader=true
            publish()
            advance(4)
            assert(R.raidReminder()=="B","a stale leadership timer cleared the next listing")
            roster(false,"New listing")
            advance(3)
            expect("PARTY:B")
            reset()
            print("PASS delayed initial leadership, bounded wait and immediate loss of confirmed leadership")

            publish()
            roster(false,"First")
            advance(2)
            members={"First","Second"} -- Timer sees this member before the roster event.
            advance(1)
            expect("PARTY:B")
            roster(true,"Second","First")
            advance(3)
            expect("")
            roster(true,"Third","Second","First")
            advance(3)
            expect("RAID:B")
            reset()
            print("PASS delayed roster event does not repeat an announcement after party to raid conversion")

            publish(function() fire("GROUP_LEFT",LE_PARTY_CATEGORY_INSTANCE) end)
            roster(false,"First")
            R.openRecruit()
            fire("GROUP_LEFT",LE_PARTY_CATEGORY_INSTANCE)
            assert(pick.caption.text=="B" and pick.value=="B" and R.raidReminder()=="B")
            advance(3)
            expect("PARTY:B")
            fire("GROUP_LEFT",LE_PARTY_CATEGORY_HOME)
            assert(not R.raidReminder() and pick.caption.text=="不发送" and pick.value==nil)
            pick:OnClick()
            local option=control("4  B")
            local off=findWidget(function(w)
                return w.parent==option.parent and w.caption and w.caption.text=="不发送"
            end)
            assert(off._state=="active" and option._state=="default")
            off:OnClick()
            R.closeRecruit()
            animate(.2)
            reset()
            print("PASS instance leave preserves pending, active and draft reminders, home leave resets selection")
            UnitIsGroupLeader=wasLeader
            IsInGroup,IsInRaid,GetNumGroupMembers,UnitGUID,C_ChatInfo=group,raid,count,guid,chat
        end
        testFirstJoins()
        api.GetAvailableActivities,api.GetActivityInfoTable,api.CreateListing=available,info,create
        R.db.raidRules[UnitGUID("player")]=nil
        R.selected=selected
        print("PASS raid template selection, failure, confirmation, cancellation and new group isolation")
    end
    print("PASS recruitment draft, creation, role APIs, update confirmation, member view, removal and native ownership")
end

-- RALLYCALL-32: Same-category multi-select, draft lifecycle, dungeon row entrance pins,
-- multi-hit vs cross-listed rows/tooltips, dedup/overlap/invalidation, and tab restoration.
do
    local function find(match)
        for _,w in ipairs(frames) do if match(w) then return w end end
        error("missing widget in RALLYCALL-32 test")
    end
    local function button(label)
        return find(function(w) return w.caption and w.caption.text==label end)
    end
    local api = C_LFGList
    local oldAvail, oldInfoTable, oldSearch = api.GetAvailableActivities, api.GetActivityInfoTable, api.Search
    local oldResults, oldResInfo, oldCounts, oldPlayer = api.GetSearchResults, api.GetSearchResultInfo, api.GetSearchResultMemberCounts, api.GetSearchResultPlayerInfo
    local oldMap, oldTrack, oldVector, oldWorldMap, oldCVar = C_Map, C_SuperTrack, CreateVector2D, WorldMapFrame, GetCVarBool
    GetCVarBool = function() return true end

    local dungeonCatalog = {
        [837] = { cat=2, name="黑石塔上层", max=10, lo=58, hi=60 },
        [812] = { cat=2, name="黑石塔下层", max=5,  lo=55, hi=60 },
        [811] = { cat=2, name="黑石深渊",   max=5,  lo=52, hi=60 },
        [816] = { cat=2, name="斯坦索姆（主门）", max=5, lo=58, hi=60 },
        [797] = { cat=2, name="通灵学院",   max=5,  lo=58, hi=60 },
        [813] = { cat=2, name="厄运之槌（东）", max=5, lo=55, hi=60 },
        [814] = { cat=2, name="厄运之槌（西）", max=5, lo=57, hi=60 },
        [815] = { cat=2, name="厄运之槌（北）", max=5, lo=58, hi=60 },
        [809] = { cat=2, name="玛拉顿",     max=5,  lo=46, hi=55 },
        [810] = { cat=2, name="沉没的神庙", max=5,  lo=50, hi=56 },
        [827] = { cat=2, name="血色修道院 - 军械库", max=5, lo=32, hi=42 },
        [828] = { cat=2, name="血色修道院 - 大教堂", max=5, lo=35, hi=45 },
        [1603]= { cat=2, name="斯坦索姆（仆从入口）", max=5, lo=58, hi=60 },
        [1978]= { cat=2, name="塑造者之台", max=5,  lo=58, hi=60 },
        [1979]= { cat=2, name="黑喉要塞",   max=5,  lo=58, hi=60 },
        [800] = { cat=2, name="影牙城堡",   max=5,  lo=22, hi=30 },
        [839] = { cat=114, name="熔火之心", max=40, lo=60, hi=60 },
        [840] = { cat=114, name="黑翼之巢", max=40, lo=60, hi=60 },
    }
    local availDungeons = {837,812,811,816,797,813,814,815,809,810,827,828,1603,1978,1979,800}
    local availRaids = {839,840}
    api.GetAvailableActivities = function(cat)
        if cat == 2 then return availDungeons end
        if cat == 114 then return availRaids end
        return {}
    end
    api.GetActivityInfoTable = function(id)
        local d = dungeonCatalog[id]
        if not d then return nil end
        return { categoryID=d.cat, fullName=d.name, maxNumPlayers=d.max,
            minLevelSuggestion=d.lo, maxLevelSuggestion=d.hi }
    end

    local searches = {}
    api.Search = function(cat,_,_,_,_,_,ids)
        local copy = {}
        for i,v in ipairs(ids) do copy[i] = v end
        searches[#searches+1] = { cat=cat, ids=copy }
        return true
    end

    local resultSet, resultMap = {}, {}
    api.GetSearchResults = function() return #resultSet, resultSet end
    api.GetSearchResultInfo = function(id) return resultMap[id] end
    api.GetSearchResultMemberCounts = function(id)
        local r = resultMap[id]
        return r and r._counts or { TANK=1, HEALER=1, DAMAGER=2 }
    end
    api.GetSearchResultPlayerInfo = function(_, i)
        return { classFilename="MAGE", assignedRole="DAMAGER", level=60, isLeader=i==1 }
    end

    -- Ensure we are on Find Groups with a clean catalog
    R.panel:Show()
    button("查找队伍"):OnClick()
    R.select(nil)
    fire("LFG_LIST_AVAILABILITY_UPDATE"); advance(0)

    local function findMenuRow(name)
        return find(function(w) return w.activity and w.caption and w.caption.text==name and w.checkBox end)
    end
    local function findCatBtn(name)
        return find(function(w) return w.countBadge and w.caption and w.caption.text==name end)
    end

    do
        local oldLevel, raids = UnitLevel, availRaids
        availRaids = {}
        R.invalidateCatalog()
        for _, tab in ipairs({"查找队伍", "查找玩家"}) do
            UnitLevel = function() return 59 end
            button(tab):OnClick()
            selector:OnClick(); animate(.2)
            findMenuRow("黑石深渊"):OnClick()
            findCatBtn("团队副本"):OnClick()
            assert(showsLabel(menu, "尚未解锁团队副本") and showsLabel(menu, "当前等级：59 / 60"), tab)
            assert(menu.footer.summary.text == "地下城 1 项" and menu.footer.applyBtn._enabled)
            findCatBtn("地下城"):OnClick()
            assert(not showsLabel(menu, "尚未解锁团队副本") and findMenuRow("黑石深渊").checkBox:GetValue())
            UnitLevel = oldLevel
            findCatBtn("团队副本"):OnClick()
            assert(showsLabel(menu, "暂无可用的团队副本"))
            menu.footer.cancelBtn:OnClick(); animate(.2)
        end
        button("查找队伍"):OnClick()
        availRaids = raids
        R.invalidateCatalog()
        UnitLevel = function() return 59 end
        selector:OnClick(); animate(.2)
        findCatBtn("团队副本"):OnClick()
        assert(not showsLabel(menu, "尚未解锁团队副本") and findMenuRow("熔火之心"):IsShown())
        menu.footer.cancelBtn:OnClick(); animate(.2)
        UnitLevel = oldLevel
    end
    -- 1. Open popover, check 5 dungeons (no cap of 3), verify draft-only behavior
    selector:OnClick()
    animate(.2)
    assert(menu:IsOpen() and menu.footer:IsShown())
    assert(not menu.footer.applyBtn._enabled and not menu.footer.clearBtn:IsShown())
    local beforeSearches = #searches
    checkRowCheckbox(findMenuRow("黑石塔上层"))
    do
        -- Reopen before the exit fade can deliver OnHide to the row.
        local row=findMenuRow("黑石塔上层")
        row:OnEnter()
        row:OnClick()
        row.pinBtn:OnEnter()
        animate(.04)
        assert(tip:IsOwned(row.pinBtn))
        menu.footer.cancelBtn:OnClick()
        animate(.02)
        selector:OnClick()
        animate(.2)
        assert(menu:IsOpen() and not row.checkBox:GetValue() and row.checkBox.mark:GetAlpha()==0)
        assert(not row._hovered and not row.checkBox.hover and not row.checkBox.mark.OnUpdate)
        assert(not row.pinBtn._hovered and not row.pinBtn._parentHovered and row.pinBtn.mouseEnabled)
        assert(not tip:IsOwned(row.pinBtn))
    end
    for _, name in ipairs({"黑石塔上层","黑石塔下层","黑石深渊","斯坦索姆（主门）","通灵学院"}) do
        findMenuRow(name):OnClick()
    end
    assert(#searches == beforeSearches, "checking rows must only update draft")
    assert(menu.footer.applyBtn._enabled and menu.footer.summary.text == "已选 5 项")
    assert(menu.footer.dirtyDot:IsShown() and menu.footer.clearBtn:IsShown())
    assert(findCatBtn("地下城").countBadge:IsShown() and findCatBtn("地下城").countBadge.label.text == "5")

    assert(menu.footer.applyBtn.caption.text == "搜索")
    -- 2. Cross-category browsing does not lose draft; checking first item in another category switches draft
    local recycledPin = findMenuRow("通灵学院").pinBtn
    recycledPin.face:Show()
    recycledPin:OnEnter()
    recycledPin:OnMouseDown("LeftButton")
    animate(.04)
    assert(tip:IsOwned(recycledPin) and recycledPin.face.point[5]<0)
    findCatBtn("团队副本"):OnClick()
    assert(findCatBtn("地下城").countBadge:IsShown() and findCatBtn("地下城").countBadge.label.text == "5")
    assert(menu.footer.summary.text == "地下城 5 项")
    checkFooterActions(menu.footer.applyBtn,menu.footer.cancelBtn,menu.footer.clearBtn)
    assert(not recycledPin:IsShown() and not recycledPin._hovered and not tip:IsOwned(recycledPin))
    assert(not recycledPin.face.OnUpdate and recycledPin.face.point[5]==0)
    local raidPin = findMenuRow("熔火之心").pinBtn
    assert(not raidPin or not raidPin:IsShown(), "raids must not show dungeon entrance pin")
    assert(findMenuRow("熔火之心").checkBox.mark:GetAlpha()==0)
    findCatBtn("地下城"):OnClick()
    assert(findMenuRow("通灵学院").pinBtn==recycledPin and recycledPin:IsShown() and recycledPin._state=="active")
    assert(findMenuRow("黑石塔上层")._state == "active")
    assert(findMenuRow("黑石塔上层").checkBox.mark:GetAlpha()==1)
    -- Switch to raids and check first item -> switches draft to Raids (1)
    findCatBtn("团队副本"):OnClick()
    findMenuRow("熔火之心"):OnClick()
    assert(findCatBtn("团队副本").countBadge.label.text == "1")
    assert(not findCatBtn("地下城").countBadge:IsShown() and menu.footer.summary.text == "已选 1 项")

    -- 3. Clear button empties draft & disables search; Cancel & Esc & outside click revert draft
    menu.footer.clearBtn:OnClick()
    assert(not menu.footer.applyBtn._enabled and not menu.footer.clearBtn:IsShown())
    assert(menu.footer.summary.text == "")
    findMenuRow("熔火之心"):OnClick()
    assert(menu.footer.summary.text == "已选 1 项")
    menu.footer.cancelBtn:OnClick()
    animate(.2)
    assert(not menu:IsOpen() and not R.selected and #searches == beforeSearches)

    -- Esc cancels draft without closing panel
    selector:OnClick(); animate(.2)
    findMenuRow("黑石塔上层"):OnClick()
    menu.details:Show()
    menu.details.over=true
    mouseDown()
    assert(menu:IsOpen(), "clicking the attached details must keep the draft open")
    menu.details.over=false
    panelEscape(menu)
    animate(.04)
    panelEscape(menu)
    animate(.2)
    assert(not menu:IsOpen() and not menu.details:IsShown() and not R.selected and #searches == beforeSearches)

    -- Outside click cancels draft
    selector:OnClick(); animate(.2)
    findMenuRow("黑石塔上层"):OnClick()
    menu.over, selector.over = false, false
    mouseDown()
    animate(.2)
    assert(not menu:IsOpen() and not R.selected and #searches == beforeSearches)

    -- 4. Dungeon row standalone pin: hover tooltip, real map mark,
    -- works on checked & unchecked rows, preserves draft and scroll when WorldMapFrame closes!
    local mapFrame = CreateFrame("Frame")
    mapFrame:Hide()
    WorldMapFrame = mapFrame
    local markedWaypoints, openedMaps, trackedVal = {}, {}, nil
    CreateVector2D = function(x,y) return { x=x, y=y } end
    C_Map = {
        CanSetUserWaypointOnMap = function() return true end,
        SetUserWaypoint = function(p) markedWaypoints[#markedWaypoints+1] = p; return true end,
        OpenWorldMap = function(id) openedMaps[#openedMaps+1] = id; mapFrame:Show(); return true end,
    }
    C_SuperTrack = { SetSuperTrackedUserWaypoint = function(v) trackedVal = v end }

    selector:OnClick(); animate(.2)
    findMenuRow("黑石塔上层"):OnClick()
    findMenuRow("黑石塔下层"):OnClick()
    -- Scroll the popover down before pinning an unselected dungeon
    menu.scroll.view:OnMouseWheel(-3)
    local savedScroll = menu.scroll:GetScroll()
    assert(savedScroll > 0)
    local scholo = findMenuRow("通灵学院")
    assert(scholo._state == "default" and scholo.pinBtn:IsShown())
    local pin = scholo.pinBtn
    assert(pin._variant=="rowAction" and pin._iconOnly and not pin.caption:IsShown())
    assert(pin.w==22 and pin.h==20 and pin.icon.w==12 and pin.icon._kind=="pin")
    assert(pin.icon._lines and not pin.icon.mask and pin.icon.point[2]==pin.face)
    assert(pin.face~=pin and not pin.face.mouseEnabled and pin:GetFrameLevel()>scholo:GetFrameLevel())
    pin.face:Show() -- The mock only drives OnUpdate on explicitly shown frames.
    local pinAnchor = pin.point
    -- Level stays visible when hovering either the row or its map pin.
    scholo.levelLabel:Show() -- Mock font strings start with no visibility flag.
    scholo:OnEnter()
    animate(.2)
    assert(scholo.levelLabel:IsShown() and pin._parentHovered)
    local rowTint,rowFill=pin.bg.fill,scholo.bg.fill
    scholo:OnLeave()
    pin:OnEnter()
    animate(.2)
    assert(scholo.bg.fill==rowFill and scholo.levelLabel:IsShown() and pin._hovered and pin.bg.fill~=rowTint)
    assert(tip:IsOwned(pin) and hasText("西瘟疫之地  68.9, 72.8") and hasText("在地图上标记入口") and not hasText("不改变勾选与搜索"))
    pin:OnMouseDown("LeftButton")
    animate(.04)
    assert(pin.face.point[5]<0 and pin.point==pinAnchor)
    pin:OnMouseUp("LeftButton")
    animate(.1); animate(.2)
    assert(pin.face.point[5]==0 and not pin.face.OnUpdate)
    pin:OnDoubleClick("LeftButton")
    assert(not scholo.checkBox:GetValue() and #searches==beforeSearches and #markedWaypoints==0)
    pin:OnLeave()
    assert(not tip:IsShown() and not pin._hovered)
    animate(R.DS.motion.row)
    assert(scholo.bg.fill~=rowFill)
    assert(not pin._parentHovered)
    R.DS.setReducedMotion(true)
    pin:OnMouseDown("LeftButton"); pin:OnMouseUp("LeftButton")
    assert(pin.face.point[5]==0 and not pin.face.OnUpdate)
    R.DS.setReducedMotion(false)
    -- Click pin on UNCHECKED row: marks map, hides panel while WorldMapFrame is shown, 0 searches, draft untouched
    scholo.pinBtn:OnClick()
    assert(#markedWaypoints == 1 and markedWaypoints[1].uiMapID == 1422 and openedMaps[1] == 1422 and trackedVal == false)
    assert(not R.panel:IsShown() and #searches == beforeSearches)
    -- Close real WorldMapFrame -> deferred restore reopens panel + popover + exact draft + exact scroll!
    mapFrame:Hide()
    advance(0)
    assert(R.panel:IsShown() and menu:IsOpen() and menu.scroll:GetScroll() == savedScroll)
    assert(menu.footer.summary.text == "已选 2 项" and findMenuRow("通灵学院")._state == "default")
    -- Also click pin on a CHECKED row
    menu.scroll:ScrollTo(0)
    local ubrsRow = findMenuRow("黑石塔上层")
    assert(ubrsRow._state == "active" and ubrsRow.pinBtn:IsShown())
    assert(ubrsRow.pinBtn._state=="active" and ubrsRow.checkBox:GetValue())
    ubrsRow.pinBtn:OnClick()
    assert(#markedWaypoints == 2 and markedWaypoints[2].uiMapID == 1428 and not R.panel:IsShown())
    mapFrame:Hide()
    advance(0)
    assert(R.panel:IsShown() and menu:IsOpen() and menu.footer.summary.text == "已选 2 项")
    assert(#searches == beforeSearches)

    -- Map failure keeps popover, draft, and scroll intact while reporting error
    C_Map.CanSetUserWaypointOnMap = function() return false end
    menu.scroll.view:OnMouseWheel(-2)
    local failScroll = menu.scroll:GetScroll()
    findMenuRow("通灵学院").pinBtn:OnClick()
    assert(R.panel:IsShown() and menu:IsOpen() and menu.scroll:GetScroll() == failScroll)
    assert(menu.footer.summary.text == "已选 2 项" and R.message == "暂时无法标记副本入口")
    C_Map.CanSetUserWaypointOnMap = function() return true end

    -- 5. Enter applies draft in a SINGLE C_LFGList.Search call with full ID array
    findMenuRow("黑石深渊"):OnClick()
    findMenuRow("斯坦索姆（主门）"):OnClick()
    findMenuRow("通灵学院"):OnClick()
    assert(menu.footer.summary.text == "已选 5 项")
    menu:OnKeyDown("ENTER")
    animate(.2)
    assert(not menu:IsOpen() and not menu.propagate)
    assert(#searches == beforeSearches + 1)
    assert(searches[#searches].cat == 2 and #searches[#searches].ids == 5)
    assert(table.concat(searches[#searches].ids, ",") == "837,812,811,816,797")

    -- Trigger bar shows count pill, hides toolbar entrance button, hover shows full list tooltip
    local toolbarEntrance = find(function(w) return w.parent==selector and w.caption and w.caption.text=="入口" end)
    assert(selector.countPill:IsShown() and selector.countPill.label.text == "5 项" and not toolbarEntrance:IsShown())
    selector:OnEnter()
    assert(tip:IsOwned(selector) and hasText("已选 5 项地下城") and hasText("通灵学院") and not hasText("单次查询汇总"))
    selector:OnLeave()
    assert(not tip:IsShown())

    -- 6. List multi-hit vs cross-listed rows, capacity, tooltip, partyGUID dedup, filters, block, contact
    resultSet = { 101, 102, 103, 104, 105 }
    resultMap = {
        -- Multi-hit (2) + cross-listed (1 unselected 809), listed with LBRS first then UBRS -> display the LBRS cap
        [101] = { partyGUID="multi-1", numMembers=4, age=10, leaderName="盾墙队长", isDelisted=false,
            comment="黑下黑上连刷", activityIDs={812, 837, 809}, _counts={TANK=1, HEALER=0, DAMAGER=3} },
        -- Duplicate partyGUID for multi-1 -> must be deduplicated cleanly
        [102] = { partyGUID="multi-1", numMembers=4, age=10, leaderName="盾墙队长", isDelisted=false,
            comment="黑下黑上连刷", activityIDs={812, 837, 809}, _counts={TANK=1, HEALER=0, DAMAGER=3} },
        -- Single-hit (812) + cross-listed (809) -> primary +1, cap 5
        [103] = { partyGUID="cross-1", numMembers=3, age=20, leaderName="法师队长", isDelisted=false,
            comment="黑下顺带玛拉顿", activityIDs={812, 809}, _counts={TANK=1, HEALER=1, DAMAGER=1} },
        -- Single-hit only (837) -> cap 10
        [104] = { partyGUID="single-1", numMembers=8, age=30, leaderName="猎人队长", isDelisted=false,
            comment="黑上全通", activityIDs={837}, _counts={TANK=2, HEALER=2, DAMAGER=4} },
        -- Multi-hit (3 matched, 0 other)
        [105] = { partyGUID="multi-3", numMembers=2, age=5, leaderName="圣骑队长", isDelisted=false,
            comment="三连车", activityIDs={811, 816, 797}, _counts={TANK=0, HEALER=1, DAMAGER=1} },
    }
    fire(done)
    assert(#R.rows == 4, "duplicate partyGUID must be deduplicated in results")
    local function findListRow(key)
        return find(function(w) return w.row and w.row.key == key and w.activity and w.number end)
    end
    local rMulti3 = findListRow("multi-3")
    local rMulti1 = findListRow("multi-1")
    local rCross1 = findListRow("cross-1")
    local rSingle1 = findListRow("single-1")
    assert(rMulti3.activity.text:find("+2",1,true))
    assert(rMulti1.activity.text:find("黑石塔下层",1,true) and rMulti1.activity.text:find("+2",1,true))
    assert(not rSingle1.activity.text:find("+",1,true))
    assert(rMulti1.number.text == "4/5", "LBRS row must use its own capacity even when UBRS also matches")
    assert(rCross1.activity.text:find("黑石塔下层",1,true) and rCross1.activity.text:find("+1",1,true))
    assert(rCross1.number.text == "3/5" and rSingle1.number.text == "8/10")
    assert(summary.text == "共 4 条")

    -- RALLYCALL-51: only matched activities with different limits need individual sizes.
    rMulti1:OnEnter()
    assert(tip:IsOwned(rMulti1) and showsLabel(tip, "已命中：黑石塔下层 4/5、黑石塔上层 4/10"))
    assert(showsLabel(tip, "同时招募：玛拉顿"))
    local function updateMulti(count, ids)
        resultMap[101].numMembers = count
        resultMap[101].activityIDs = ids or resultMap[101].activityIDs
        fire("LFG_LIST_SEARCH_RESULT_UPDATED", 101)
        advance(.5)
        return findListRow("multi-1")
    end
    assert(updateMulti(3).number.text == "3/5")
    assert(tip:IsOwned(rMulti1) and showsLabel(tip, "已命中：黑石塔下层 3/5、黑石塔上层 3/10"))
    rMulti1:OnLeave()
    rMulti3:OnEnter()
    assert(showsLabel(tip, "已命中：黑石深渊、斯坦索姆（主门）、通灵学院"), "same-size matches stay compact")
    rMulti3:OnLeave()

    -- The first match wins even with a cross-listing first and a repeated ID.
    local upperFirst = updateMulti(4, {809, 837, 812, 837})
    assert(upperFirst.activity.text:find("黑石塔上层",1,true) and upperFirst.number.text == "4/10")
    assert(upperFirst.activity.text:find("+2",1,true) and #R.rows == 4)
    upperFirst:OnEnter()
    assert(showsLabel(tip, "已命中：黑石塔上层 4/10、黑石塔下层 4/5"))
    upperFirst:OnLeave()
    local oversized = updateMulti(6, {812, 837, 809})
    assert(oversized.number.text == "6 人")
    oversized:OnEnter()
    assert(showsLabel(tip, "已命中：黑石塔下层、黑石塔上层 6/10"))
    oversized:OnLeave()
    assert(updateMulti(4).number.text == "4/5")

    -- Role filter, blocking, whispering, and current group (R.pin) work in multi-select
    resultAction("治疗"):OnClick()
    button("无治疗"):OnClick()
    assert(summary.text == "1 / 4 条")
    do
        local heal, hide = resultAction("无治疗"), resultAction("隐藏多副本队")
        local before = #searches
        hide:OnClick()
        assert(summary.text=="0 / 4 条" and hide.clearBtn and hide.clearBtn:IsShown())
        local idle = table.concat({R.DS.rgba("transparent")},",")
        local hover = table.concat({R.DS.rgba("ghostBorderHover")},",")
        for _,pill in ipairs({heal,hide}) do
            local clear = pill.clearBtn
            assert(clear._variant=="ghost" and clear._iconOnly and clear.icon._kind=="close")
            assert(clear.w==20 and clear.h==20 and clear.icon.w==8 and clear.point[4]==-2)
            assert(pill._padL+pill.caption.w+2<=pill.w+clear.point[4]-clear.w)
            assert(clear.border.top.fill==idle)
            clear:OnEnter()
            animate(.2)
            assert(clear.border.top.fill==hover and pill._hovered)
            assert(tip:IsOwned(hide)==(pill==hide))
            clear:OnLeave()
            animate(.2)
            assert(clear.border.top.fill==idle and not pill._hovered and not tip:IsOwned(hide))
        end
        local clear = hide.clearBtn
        -- Moving between the multi-filter pill and its clear button keeps the tooltip steady.
        hide.over, clear.over = true, false
        hide:OnEnter()
        animate(.2)
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==1)
        hide.over, clear.over = true, true
        hide:OnLeave()
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==1)
        clear:OnEnter()
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==1 and hide._hovered)
        hide.over, clear.over = true, false
        clear:OnLeave()
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==1 and hide._hovered)
        hide:OnEnter()
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==1 and hide._hovered)
        hide.over, clear.over = false, false
        hide:OnLeave()
        assert(not tip:IsShown() and not tip:IsOwned(hide) and not hide._hovered)
        -- Mid-fade handoff preserves progress instead of resetting to 0.
        hide.over, clear.over = true, false
        hide:OnEnter()
        animate(R.DS.motion.tooltip / 2)
        local mid = tip:GetAlpha()
        assert(mid > 0 and mid < 1)
        hide.over, clear.over = true, true
        hide:OnLeave()
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==mid)
        clear:OnEnter()
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==mid)
        hide.over, clear.over = true, false
        clear:OnLeave()
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==mid)
        hide:OnEnter()
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==mid)
        animate(R.DS.motion.tooltip)
        assert(tip:GetAlpha()==1)
        hide.over, clear.over = true, true
        hide:OnLeave()
        clear:OnEnter()
        hide.over, clear.over = false, false
        clear:OnLeave()
        assert(not tip:IsShown() and not tip:IsOwned(hide) and not hide._hovered)
        -- Occluding × while the pointer stays inside its bounds still clears hover and tooltip.
        hide.over, clear.over = true, true
        clear:OnEnter()
        animate(.2)
        clear:OnLeave()
        assert(not tip:IsShown() and not tip:IsOwned(hide) and not hide._hovered)
        clear.face:Show() -- Drive the press animation in the mock.
        hide.over, clear.over = true, true
        clear:OnEnter()
        animate(.2)
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==1)
        clear:OnMouseDown("LeftButton")
        animate(.04)
        assert(clear.face.point[5]<0)
        clear:OnMouseUp("LeftButton")
        clear:OnClick()
        assert(not clear:IsShown() and not tip:IsShown() and not tip:IsOwned(hide) and not hide._hovered)
        assert(not clear.face.OnUpdate and clear.face.point[5]==0)
        assert(heal.clearBtn:IsShown() and summary.text=="1 / 4 条")
        hide.over, clear.over = nil, nil
        hide:OnClick()
        assert(hide.clearBtn:IsShown() and hide.clearBtn.border.top.fill==idle)
        hide.over, clear.over = true, true
        clear:OnEnter()
        animate(.2)
        assert(tip:IsShown() and tip:IsOwned(hide) and tip:GetAlpha()==1)
        hide:Hide()
        assert(not tip:IsShown() and not tip:IsOwned(hide) and not hide._hovered)
        hide:Show()
        hide.over, clear.over = nil, nil
        heal.over, heal.clearBtn.over = true, false
        heal:OnEnter()
        heal.over, heal.clearBtn.over = true, true
        heal:OnLeave()
        heal.clearBtn:OnEnter()
        assert(heal._hovered and not tip:IsOwned(hide))
        heal.over, heal.clearBtn.over = true, false
        heal.clearBtn:OnLeave()
        assert(heal._hovered)
        heal:OnEnter()
        heal.over, heal.clearBtn.over = false, false
        heal:OnLeave()
        assert(not heal._hovered)
        heal.over, heal.clearBtn.over = true, true
        heal.clearBtn:OnEnter()
        heal.clearBtn:OnClick()
        heal.over, heal.clearBtn.over = nil, nil
        assert(not heal.clearBtn:IsShown() and not heal._hovered and hide._state=="active" and summary.text=="1 / 4 条")
        hide:OnClick()
        assert(#searches==before)
        print("PASS RALLYCALL-55 matching filter clear button borders, tooltip and independent local clears")
    end
    assert(summary.text == "共 4 条")

    -- Current group matches any selected activity in multi-select
    local oldActive = active
    active = { activityIDs = { 816, 809 }, partyGUID = "my-multi", comment = "自己队" }
    local pinnedMulti = R.pin(R.activeSelection(), R.rows)
    assert(pinnedMulti and pinnedMulti.activity.id == 816 and #pinnedMulti.matchedActivities == 1 and #pinnedMulti.otherNames == 1)
    active = oldActive
    do
        local oldMembers, oldRaid = GetNumGroupMembers, IsInRaid
        local groupSize = 4
        GetNumGroupMembers = function() return groupSize end
        IsInRaid = function() return groupSize > 5 end
        active = { activityIDs = { 812, 837 }, partyGUID = "my-mixed", comment = "自己队黑下黑上" }
        R.draw()
        local pinned = findListRow("my-mixed")
        assert(pinned.row.pinned and pinned.activity.text:find("黑石塔下层",1,true) and pinned.activity.text:find("+1",1,true))
        assert(pinned.number.text == "4/5")
        pinned:OnEnter()
        assert(tip:IsOwned(pinned) and showsLabel(tip, "已命中：黑石塔下层 4/5、黑石塔上层 4/10"))
        groupSize = 6
        R.draw()
        assert(findListRow("my-mixed") == pinned and pinned.number.text == "6 人")
        assert(tip:IsOwned(pinned) and showsLabel(tip, "已命中：黑石塔下层、黑石塔上层 6/10"))
        assert(not showsLabel(tip, "已命中：黑石塔下层 6/5、黑石塔上层 6/10"))
        pinned:OnLeave()
        active, GetNumGroupMembers, IsInRaid = oldActive, oldMembers, oldRaid
        R.draw()
    end

    -- Block & whisper on a multi-select row
    R.db.blockedLeaders["猎人队长"] = true
    R.draw()
    assert(summary.text == "共 3 条")
    R.db.blockedLeaders["猎人队长"] = nil
    R.draw()
    assert(summary.text == "共 4 条")
    target = nil
    rSingle1.action:OnMouseDown("LeftButton")
    rSingle1.action:OnClick("LeftButton")
    assert(target == "猎人队长")
    fire("CHAT_MSG_WHISPER_INFORM", "hi", "猎人队长")
    assert(R.contacted(rSingle1.row))

    -- Overlapping multi-ID request ignores foreign results and accepts matching results
    R.selectActivities({ R.activity(839,"熔火之心",114,60,40), R.activity(840,"黑翼之巢",114,60,40) })
    -- Fire stale dungeon result set (all foreign to current raid multi-selection)
    fire(done)
    assert(R.searchStart and #R.rows == 0, "foreign results from prior multi-search must be ignored")
    local savedResSet, savedResMap = resultSet, resultMap
    resultSet = { 201 }
    resultMap = {
        [201] = { partyGUID="raid-m1", numMembers=30, age=5, leaderName="团长", isDelisted=false,
            comment="MC+BWL", activityIDs={839, 840}, _counts={TANK=3, HEALER=7, DAMAGER=20} }
    }
    fire(done)
    assert(not R.searchStart and #R.rows == 1)
    local raidMatches = R.rows[1].matchedActivities
    assert(raidMatches[1].name == "熔火之心" and raidMatches[2].name == "黑翼之巢")
    resultSet, resultMap = savedResSet, savedResMap
    -- Missing capacity on the first match must not borrow the second match's limit.
    R.selectActivities({ R.activity(812,"黑石塔下层",2,55,0), R.activity(837,"黑石塔上层",2,58,10) })
    fire(done)
    local unknown = findListRow("multi-1")
    assert(unknown.number.text == "4 人")
    unknown:OnEnter()
    assert(showsLabel(tip, "已命中：黑石塔下层、黑石塔上层 4/10"))
    unknown:OnLeave()
    R.selectActivities({
        R.activity(837,"黑石塔上层",2,58,10), R.activity(812,"黑石塔下层",2,55,5),
        R.activity(811,"黑石深渊",2,52,5), R.activity(816,"斯坦索姆（主门）",2,58,5),
        R.activity(797,"通灵学院",2,58,5),
    })
    fire(done)

    -- Duplicate partyGUID: active listing wins over delisted duplicate; once both delist, multi-hit metadata is preserved
    resultMap[101] = { partyGUID="multi-1", numMembers=0, isDelisted=true, activityIDs={} }
    fire("LFG_LIST_SEARCH_RESULT_UPDATED", 101)
    advance(.5)
    assert(not findListRow("multi-1").row.delisted, "active duplicate with same partyGUID must win over delisted")
    resultMap[102] = { partyGUID="multi-1", numMembers=0, isDelisted=true, activityIDs={} }
    fire("LFG_LIST_SEARCH_RESULT_UPDATED", 102)
    advance(.5)
    local rDelisted = findListRow("multi-1")
    assert(rDelisted.row.delisted and rDelisted.activity.text:find("+2",1,true))
    assert(rDelisted.number.text == "4/5")
    rDelisted:OnEnter()
    assert(showsLabel(tip, "已命中：黑石塔下层 4/5、黑石塔上层 4/10"))
    rDelisted:OnLeave()
    print("PASS RALLYCALL-51 multi-activity limits, live roster changes, unknown limits and delisted rows")

    -- 7. Hover preserves the level range and double-click searches one activity.
    selector:OnClick(); animate(.2)
    local brdRow = findMenuRow("黑石深渊")
    local level = brdRow.levelLabel.text
    brdRow.levelLabel:Show() -- Mock font strings start with no visibility flag.
    brdRow:OnEnter()
    assert(brdRow.levelLabel:IsShown() and brdRow.levelLabel.text == level)
    brdRow:OnDoubleClick()
    animate(.2)
    assert(not menu:IsOpen() and #R.activeSelection() == 1 and R.selected.id == 811)
    assert(toolbarEntrance:IsShown() and not selector.countPill:IsShown())
    assert(#searches[#searches].ids == 1 and searches[#searches].ids[1] == 811)
    selector:OnClick(); animate(.2)
    -- Double-click another row -> immediate single search
    findMenuRow("通灵学院"):OnDoubleClick()
    animate(.2)
    assert(not menu:IsOpen() and #R.activeSelection() == 1 and R.selected.id == 797)
    assert(R.db.recentActivities[1] == 797 and R.db.recentActivities[2] == 811)

    -- 8. Switching tabs shares the selection, in-flight request and completed snapshot.
    local beforeTab = #searches
    button("查找玩家"):OnClick()
    button("查找队伍"):OnClick()
    assert(#searches == beforeTab)
    R.selectActivities({ R.activity(837,"黑石塔上层",2,58,10), R.activity(812,"黑石塔下层",2,55,5) })
    beforeTab = #searches
    button("查找玩家"):OnClick()
    assert(#R.activeSelection() == 2 and #searches == beforeTab)
    resultSet = {201,202}
    resultMap = {
        [201]={partyGUID="team",numMembers=3,age=20,leaderName="队长甲",isDelisted=false,activityIDs={837,812}},
        [202]={partyGUID="solo",numMembers=1,age=10,leaderName="玩家乙",isDelisted=false,activityIDs={812,837}},
    }
    fire(done)
    local sharedRows = R.rows
    assert(#sharedRows == 2 and summary.text == "共 1 位玩家",summary.text)
    do
        local soloRow = findListRow("solo")
        assert(soloRow.activity.text:find("黑石塔下层",1,true) and soloRow.activity.text:find("+1",1,true))
        assert(soloRow.number.text == "60")
        soloRow:OnEnter()
        assert(tip:IsOwned(soloRow) and showsLabel(tip, "已命中：黑石塔下层、黑石塔上层"))
        assert(not showsLabel(tip, "已命中：黑石塔下层 1/5、黑石塔上层 1/10"))
        soloRow:OnLeave()
    end
    button("查找队伍"):OnClick()
    do
        local teamRow = findListRow("team")
        assert(summary.text == "共 1 条" and teamRow.activity.text:find("黑石塔上层",1,true) and teamRow.activity.text:find("+1",1,true))
        assert(teamRow.number.text == "3/10")
        teamRow:OnEnter()
        assert(tip:IsOwned(teamRow) and showsLabel(tip, "已命中：黑石塔上层 3/10、黑石塔下层 3/5"))
        teamRow:OnLeave()
    end
    assert(R.rows == sharedRows and #searches == beforeTab)
    button("查找玩家"):OnClick()
    selector:OnClick(); animate(.2)
    assert(menu.footer:IsShown() and findMenuRow("黑石塔上层").checkBox:GetValue())
    assert(findMenuRow("黑石塔上层").checkBox.mouseEnabled==false)
    findMenuRow("通灵学院"):OnClick()
    assert(#searches == beforeTab and #R.activeSelection() == 2)
    menu.footer.applyBtn:OnClick(); animate(.2)
    assert(#searches == beforeTab+1 and table.concat(searches[#searches].ids,",") == "837,812,797")
    fire(done)
    button("查找队伍"):OnClick()
    assert(#R.activeSelection() == 3 and #searches == beforeTab+1)
    button("查找玩家"):OnClick()
    -- Only a real change to available activities causes a new request.
    availDungeons = {837, 811}
    fire("LFG_LIST_AVAILABILITY_UPDATE"); advance(0)
    assert(#searches == beforeTab+2 and #R.activeSelection() == 1 and R.selected.id == 837)
    button("查找队伍"):OnClick()
    assert(#searches == beforeTab+2)
    availDungeons = {837,812,811,816,797,813,814,815,809,810,827,828,1603,1978,1979,800}
    fire("LFG_LIST_AVAILABILITY_UPDATE"); advance(0)

    -- 9. Catalog invalidation narrows multi-select & re-searches remaining valid IDs
    R.selectActivities({ R.activity(837,"黑石塔上层",2,58,10), R.activity(812,"黑石塔下层",2,55,5), R.activity(811,"黑石深渊",2,52,5) })
    local beforeInv = #searches
    availDungeons = {837, 811}
    fire("LFG_LIST_AVAILABILITY_UPDATE"); advance(0)
    assert(#R.activeSelection() == 2 and #searches == beforeInv + 1 and table.concat(searches[#searches].ids, ",") == "837,811")

    -- 10. Active summary clear returns to welcome with recent shortcuts; >15 items tooltip uses 2 columns
    availDungeons = {837,812,811,816,797,813,814,815,809,810,827,828,1603,1978,1979,800}
    fire("LFG_LIST_AVAILABILITY_UPDATE"); advance(0)
    local all16 = {}
    for i, id in ipairs(availDungeons) do
        local d = dungeonCatalog[id]
        all16[i] = R.activity(id, d.name, 2, d.lo, d.max)
    end
    R.selectActivities(all16)
    assert(#R.activeSelection() == 16 and selector.countPill.label.text == "16 项")
    selector:OnEnter()
    assert(tip:IsOwned(selector) and tip:GetWidth() >= 372 and hasText("已选 16 项地下城"))
    selector:OnLeave()
    selector.clearBtn:OnClick()
    assert(#R.activeSelection() == 0 and not R.selected and summary.text == "未选择活动")
    assert(not selector.countPill:IsShown() and not toolbarEntrance:IsShown())

    -- RALLYCALL-49: count what each group listed, regardless of the search or available activity names.
    do
        assert(not hasText("仅单项招募") and not showsLabel(R.panel,"隐藏多副本队"))
        local lower=R.activity(812,"黑石塔下层",2,55,5)
        local upper=R.activity(837,"黑石塔上层",2,58,10)
        resultSet={301,302,303,304,305,306}
        resultMap={
            [301]={partyGUID="lower",numMembers=3,age=5,leaderName="甲",activityIDs={812,812}},
            [302]={partyGUID="upper",numMembers=4,age=6,leaderName="乙",activityIDs={837}},
            [303]={partyGUID="both",numMembers=3,age=7,leaderName="丙",activityIDs={837,812},_counts={TANK=0,HEALER=1,DAMAGER=2}},
            [304]={partyGUID="extra",numMembers=3,age=8,leaderName="丁",activityIDs={812,809}},
            [305]={partyGUID="unknown",numMembers=3,age=9,leaderName="戊",activityIDs={812,99999}},
            [306]={partyGUID="player",numMembers=1,age=10,leaderName="己",activityIDs={812,837}},
        }
        R.selectActivities({lower,upper})
        fire(done)
        local before,snapshot=#searches,R.rows
        local hide=resultAction("隐藏多副本队")
        local controls,view=hide.parent,findListRow("both").parent.parent
        local function gold(n) return R.DS.colorize(tostring(n),"accentBright") end
        local function pickRole(pillLabel, optLabel)
            resultAction(pillLabel):OnClick()
            button(optLabel):OnClick()
        end
        assert(summary.text=="共 5 条" and hide:IsShown() and hide._state=="default" and not hide.clearBtn:IsShown())
        assert(view.h==468 and view.point[3]==-101, "toolbar pill must preserve full 13-row viewport")
        local framesBefore=#frames
        hide:OnEnter()
        animate(.2)
        assert(findListRow("lower").mask:GetAlpha()==0 and findListRow("both").mask:GetAlpha()>0.5)
        assert(findListRow("both").activity.text:find(gold("+1"),1,true))
        assert(findListRow("unknown").mask:GetAlpha()>0.5)
        assert(tip:IsOwned(hide) and hasText("当前有 3 支队伍同时招募多个副本"))
        hide:OnLeave()
        animate(.2)
        assert(findListRow("both").mask:GetAlpha()==0 and #frames==framesBefore and not tip:IsOwned(hide))
        assert(not findListRow("both").activity.text:find(gold("+1"),1,true))
        hide:OnEnter()
        hide:OnClick()
        assert(summary.text=="2 / 5 条" and findListRow("lower"):IsShown() and findListRow("upper"):IsShown())
        assert(hide._state=="active" and hide.clearBtn:IsShown())
        button("查找玩家"):OnClick()
        assert(not hide:IsShown() and view.h==468 and view.point[3]==-101)
        assert(summary.text=="共 1 位玩家" and findListRow("player"):IsShown())
        button("查找队伍"):OnClick()
        assert(hide:IsShown() and hide._state=="active" and summary.text=="2 / 5 条")
        local oldActive,oldMembers=active,GetNumGroupMembers
        active={activityIDs={812,837},partyGUID="mine"}
        GetNumGroupMembers=function() return 3 end
        R.db.blockedLeaders["乙"]=true
        R.db.blockedLeaders["丁"]=true
        R.draw()
        assert(summary.text=="1 / 3 条（另置顶 1）" and findListRow("mine").row.pinned and findListRow("lower"):IsShown())
        assert(hide:IsShown() and hide._state=="active")
        pickRole("坦克","无坦克")
        assert(not showsLabel(controls,"清空"),"group filters should not show a toolbar Clear button")
        assert(summary.text=="0 / 3 条（另置顶 1）" and findListRow("mine").row.pinned and hide:IsShown())
        R.status()
        resultAction("恢复显示这支队伍"):OnClick()
        assert(summary.text=="1 / 3 条（另置顶 1）" and findListRow("both"):IsShown() and hide._state=="default")
        assert(not showsLabel(controls,"清空"))
        hide:OnEnter()
        animate(.2)
        assert(findListRow("mine").mask:GetAlpha()==0 and findListRow("both").mask:GetAlpha()>0.5)
        hide:OnLeave()
        animate(.2)
        resultAction("无坦克").clearBtn:OnClick()
        assert(summary.text=="共 4 条")
        assert(R.rows==snapshot and #searches==before and #R.activeSelection()==2)
        active,GetNumGroupMembers=oldActive,oldMembers
        R.db.blockedLeaders["乙"]=nil
        R.db.blockedLeaders["丁"]=nil

        -- With just one search target, altering only the listing IDs must still re-filter the row.
        R.select(lower)
        fire(done)
        before=#searches
        hide:OnClick()
        assert(summary.text=="1 / 4 条" and findListRow("lower"):IsShown())
        local function updateLower(ids,delisted)
            resultMap[301].activityIDs,resultMap[301].isDelisted=ids,delisted
            fire("LFG_LIST_SEARCH_RESULT_UPDATED",301)
            advance(.5)
        end
        updateLower({812,837})
        assert(summary.text=="0 / 4 条" and showsLabel(R.panel,"没有符合条件的队伍"))
        assert(hide:IsShown() and showsLabel(R.panel,"这 4 支队伍都在同时招募多个副本，已被隐藏。"))
        assert(showsLabel(R.panel,"恢复显示这 4 支队伍"))
        updateLower({812})
        assert(summary.text=="1 / 4 条" and findListRow("lower"):IsShown())
        updateLower({812,99999})
        updateLower({},true)
        assert(summary.text=="0 / 4 条" and #searches==before)
        resultAction("恢复显示这 4 支队伍"):OnClick()
        assert(summary.text=="共 4 条" and findListRow("lower").row.delisted)

        resultSet={301}
        resultMap[301].isDelisted=false
        resultMap[301].activityIDs={812}
        R.request("manual")
        assert(not hide:IsShown() and view.h==468)
        fire(done)
        assert(not hide:IsShown() and view.h==468 and view.point[3]==-101)
        updateLower({812,837})
        assert(hide:IsShown() and view.h==468)
        hide:OnEnter()
        animate(.2)
        assert(findListRow("lower").mask:GetAlpha()>0.5)
        updateLower({812})
        animate(.2)
        assert(not hide:IsShown() and findListRow("lower").mask:GetAlpha()==0)
        updateLower({812,837})
        assert(hide:IsShown() and findListRow("lower").mask:GetAlpha()==0)
        hide:OnClick()
        updateLower({812})
        assert(hide:IsShown() and hide._state=="active")
        hide:OnEnter()
        assert(tip:IsOwned(hide) and hasText("当前没有同时招募多个副本的队伍"))
        hide:OnLeave()
        resultSet={}
        R.request("manual")
        assert(hide:IsShown() and view.h==468)
        fire(done)
        assert(showsLabel(R.panel,"暂无队伍") and not showsLabel(R.panel,"没有符合条件的队伍"))
        hide.clearBtn:OnEnter()
        hide.clearBtn:OnClick()
        assert(not hide:IsShown() and not tip:IsOwned(hide) and summary.text=="共 0 条")
        print("PASS on-demand multi pill, compact roles, ghost preview, live updates, restore and inactive filter")

        resultSet={307}
        resultMap[307]={partyGUID="raids",numMembers=20,activityIDs={839,840}}
        R.select(R.activity(839,"熔火之心",114,60,40))
        fire(done)
        before=#searches
        assert(hide:IsShown() and hide.caption.text=="隐藏多团本队" and hide.point[2]>resultAction("治疗").point[2] and summary.text=="共 1 条")
        hide:OnClick()
        assert(summary.text=="0 / 1 条" and showsLabel(R.panel,"这支队伍同时招募多个团本，已被隐藏。"))
        resultAction("恢复显示这支队伍"):OnClick()
        assert(summary.text=="共 1 条" and #searches==before)
        R.select(nil)
        assert(not hide:IsShown() and not controls:IsShown())
        print("PASS RALLYCALL-49 local single-activity filter, distinct IDs, live updates, pins, players and raids")
    end

    -- Restore mocks
    api.GetAvailableActivities, api.GetActivityInfoTable, api.Search = oldAvail, oldInfoTable, oldSearch
    api.GetSearchResults, api.GetSearchResultInfo, api.GetSearchResultMemberCounts, api.GetSearchResultPlayerInfo = oldResults, oldResInfo, oldCounts, oldPlayer
    C_Map, C_SuperTrack, CreateVector2D, WorldMapFrame, GetCVarBool = oldMap, oldTrack, oldVector, oldWorldMap, oldCVar
    print("PASS RALLYCALL-32 multi-select, draft lifecycle, row entrance pins, map return, multi-hit UI, dedup, invalidation and shared tab results")
end

do
    -- Simulate updates and rollbacks using the same account across UI reloads.
    RallyCallDB={lastUpdateVersion="0.1.9"}
    local function login(version,content,fixture)
        local addon={}
        addonVersion=version
        for line in io.lines(root.."RallyCall.toc") do
            local path=line:match("^([%w_/]+%.lua)%s*$")
            if path then assert(loadfile(root..path))("RallyCall",addon) end
        end
        addon.LOCALE.zhCN.UPDATE_VERSION=content
        if fixture then addon.LOCALE.zhCN.UPDATE_CONTENT=fixture end
        local events=frames[#frames]
        events:OnEvent("ADDON_LOADED","RallyCall")
        assert(not addon.panel:IsShown() and addon.buildPanel)
        assert(not addon.startupNotice)
        events:OnEvent("PLAYER_LOGIN")
        events:OnEvent("PLAYER_ENTERING_WORLD",false,true)
        assert(not addon.startupNotice)
        events:OnEvent("LOADING_SCREEN_DISABLED")
        return addon,events
    end
    local upgraded,events=login("0.1.10","0.1.10")
    local notice=assert(upgraded.startupNotice)
    assert(notice:IsShown() and RallyCallDB.lastUpdateVersion=="0.1.9")
    local escape=findWidget(function(w) return w.name=="RallyCallUpdateEscape" and w.parent==notice end)
    animate(.2)
    animate(.01)
    assert(RallyCallDB.lastUpdateVersion=="0.1.10")
    local ok=findWidget(function(w)
        return w.caption and w.caption.text==upgraded.L("UPDATE_OK") and w.parent.parent==notice
    end)
    ok:OnClick()
    animate(.2)
    assert(not notice:IsShown() and not notice.OnUpdate)
    assert(not escape:IsShown())
    events:OnEvent("LOADING_SCREEN_DISABLED")
    assert(upgraded.startupNotice==notice and not notice:IsShown())
    RallyCall_Toggle()
    assert(not notice:IsShown() and not upgraded.updateNotice)
    upgraded.panel:Hide()
    assert(not login("0.1.10","0.1.10").startupNotice)
    assert(not login("0.1.10-dev","0.1.10").startupNotice)
    local rollback=login("0.1.9","0.1.9")
    assert(not rollback.startupNotice)
    RallyCall_Toggle()
    rollback.showUpdateNotice()
    assert(rollback.updateNotice:IsShown() and RallyCallDB.lastUpdateVersion=="0.1.10")
    local stale=login("0.2.0","0.1.10")
    assert(not stale.updateVersion and not stale.startupNotice and RallyCallDB.lastUpdateVersion=="0.1.10")
    local nextNotice=login("0.2.0","0.2.0").startupNotice
    assert(nextNotice:IsShown())
    nextNotice:Close()
    assert(not login("0.2.0","0.2.0").startupNotice)
    local fixes=login("0.2.1","0.2.1",{changes={{"Fix","One correction"}}})
    local short,view=checkUpdateNotice(fixes.startupNotice,fixes)
    view:OnMouseWheel(-1)
    assert(short.h<160 and view:GetVerticalScroll()==0)
    fixes.startupNotice:Close()

    local feature=login("0.2.2","0.2.2",{
        headline="Feature", example={context="Toolbar",primary="Filter"},
        steps={"One","Two","Three","Four"}, hint="Tip",
        changes={{"First","Description"},{"Second","Other"}},
    })
    local dialog,_,_,label=checkUpdateNotice(feature.startupNotice,feature)
    local copy,title,nextTitle=label("Tip"),label("First"),label("Second")
    local oldHeight,oldY=dialog.h,nextTitle.point[5]
    copy.lineHeight,title.lineHeight=14,16
    function copy:GetStringHeight() return 3*self.lineHeight+8 end
    function title:GetStringHeight() return 2*self.lineHeight+4 end
    feature.startupNotice:Open()
    checkUpdateNotice(feature.startupNotice,feature)
    local growth=(copy:GetStringHeight()-15)+(title:GetStringHeight()-15)
    assert(dialog.h==oldHeight+growth and nextTitle.point[5]==oldY-growth)
    feature.startupNotice:Close()

    local many={section="Fixes",changes={}}
    for i=1,40 do many.changes[i]={"Fix "..i,"Detail "..i} end
    local long=login("0.2.3","0.2.3",many)
    local window,scroll,_,lookup=checkUpdateNotice(long.startupNotice,long)
    local body=lookup("Detail 40").parent
    assert(window.h==560 and body.parent==scroll and body.h>scroll.h)
    scroll:OnMouseWheel(-100)
    assert(scroll:GetVerticalScroll()==body.h-scroll.h)
    scroll:OnMouseWheel(1)
    assert(scroll:GetVerticalScroll()<body.h-scroll.h)
    local screenHeight=UIParent:GetHeight()
    UIParent:SetHeight(480)
    long.startupNotice:Open()
    assert(scroll:GetVerticalScroll()==0 and window.h==408)
    UIParent:SetHeight(screenHeight)
    long.startupNotice:Close()
    local stepsOnly=login("0.2.4","0.2.4",{steps={"Read the note","Try it"}})
    local compact=checkUpdateNotice(stepsOnly.startupNotice,stepsOnly)
    assert(compact.h<180)
    stepsOnly.startupNotice:Close()
    print("PASS fixes-only notice, optional example, dynamic steps, wrapping and scroll limits")
    print("PASS update notice after loading, acknowledgment, reload, version ordering, dev parity, rollback and stale highlights")
end

do
    local names = {
        chevron="CaretDown", close="X", check="Check", mapPinBold="MapPin", delisted="Prohibit",
        ring="Circle", star="Star", window="AppWindow", info="Info", search="MagnifyingGlass",
        list="ListBullets", copy="Copy",
    }
    local seen = {}
    for _,widget in ipairs(frames) do
        local name = names[widget._kind]
        if name=="Check" and widget.parent.parent and widget.parent.parent.mark==widget then
            local box=widget.parent.parent
            assert(box.parent.checkBox==box and widget._lines and not widget.mask)
        elseif name then
            assert(widget.mask and widget.mask.texture=="Interface\\AddOns\\RallyCall\\"..name.."Bold.tga", name)
            assert(not widget._lines and not widget.mouseEnabled and widget.mask.tint, name)
            seen[name] = true
        end
    end
    for _,name in pairs(names) do
        assert(seen[name], "missing icon coverage: "..name)
        local file = assert(io.open(root..name.."Bold.tga", "rb"))
        assert(file:read(18):sub(13,17)==string.char(64,0,64,0,32), name)
        file:close()
    end
    local box = R.DS.createCheckbox(UIParent,{value=false,variant="chip",label="Test"})
    local mark = box.checkMark
    mark:Show() -- Mock frames start hidden and only shown frames receive OnUpdate.
    assert(mark:GetAlpha()==0)
    box:SetValue(true)
    animate(.04)
    local p=mark:GetAlpha()
    assert(p>0 and p<1 and mark.mask.coords[2]==p and mark.mask.w==mark.w*p)
    box:SetValue(false)
    assert(mark:GetAlpha()==p)
    animate(.2)
    assert(mark:GetAlpha()==0 and not mark.OnUpdate)
    box:SetValue(true,true)
    assert(mark.mask.coords[2]==1 and mark.mask.w==mark.w and mark:GetScale()==1)
    print("PASS 12 Phosphor Bold icons, nested controls, check reveal and reversal")
end
checkButtonHeights()
