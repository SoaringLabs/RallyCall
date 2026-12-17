-- lua5.1 tests/run.lua [path to installed addon]
local root=(arg[1] or ".").."/"
local R={}
local function loadPart(name) assert(loadfile(root..name..".lua"))("RallyCall",R) end
loadPart("DesignSystem")
loadPart("Model")
local function row(key,n,max,age)
    return {key=key,n=n,activity={max=max},created=-age,comment="任务"}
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
    assert(counts.HEALER==2 and counts.TANK==1 and counts.PRIEST==1 and counts.MAGE==1)
    assert(keys(R.players(pool,me,{MAGE=true},{TANK=true}))=="me")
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
function methods:SetScale(v) self.scale=v end
function methods:GetScale() return self.scale or 1 end
function methods:GetAlpha() return self.alpha or 1 end
function methods:SetAlpha(v) assert(v>=0 and v<=1);self.alpha=v end
function methods:HookScript(k,hook)
    local old=self[k]
    self[k]=function(...) old(...);hook(...) end
end
for word in ([[SetPoint ClearAllPoints SetAllPoints SetSize SetWidth SetFrameStrata
    SetOrientation SetMinMaxValues SetValueStep SetObeyStepOnDrag SetThumbTexture SetClampedToScreen SetMovable SetColorTexture SetJustifyH SetJustifyV SetTexture SetTexCoord SetWordWrap SetFont SetFontObject
    SetTextColor SetSpacing SetMaxLines SetEnabled EnableMouse EnableMouseWheel RegisterForDrag
    SetAutoFocus SetMaxLetters ClearFocus SetNormalTexture SetHighlightTexture SetScrollChild
    RegisterEvent AddLine SetOwner SetText StartMoving StopMovingOrSizing]]):gmatch("%S+") do
    methods[word]=function() end
end
function methods:SetText(v) self.text=v; if self.OnTextChanged then self:OnTextChanged() end end
function methods:GetText() return self.text end
function methods:SetScript(k,f) self[k]=f end
function methods:SetFrameStrata(strata) self.strata=strata end
function methods:GetFrameStrata()
    return self.strata or (self.parent and self.parent:GetFrameStrata()) or "MEDIUM"
end
function methods:SetFrameLevel(level) self.level=level end
function methods:GetFrameLevel() return self.level or 2 end
function methods:SetJustifyH(align) self.align=align end
function methods:SetFont(_,size) self.fontSize=size end
function methods:SetColorTexture(r,g,b,a) self.fill=table.concat({r,g,b,a},",") end
function methods:SetPoint(...) self.point={...} end
function methods:ClearAllPoints() self.point=nil end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:GetWidth() return self.w or 160 end
function methods:GetStringWidth() return #(self.text or "")*5 end
function methods:GetStringHeight() return 15 end
function methods:GetEffectiveScale() return 1 end
function methods:GetLeft() return self.left or 10 end
function methods:GetRight() return self:GetLeft()+self:GetWidth() end
function methods:GetTop() return self.top or 500 end
function methods:GetBottom() return self:GetTop()-self:GetHeight() end
function methods:GetParent() return self.parent end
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
function methods:Show() self.shown=true;if self.OnShow then self:OnShow() end end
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
UISpecialFrames,SlashCmdList,RAID_CLASS_COLORS,LOCALIZED_CLASS_NAMES_MALE={},{},{},{MAGE="法师"}
Minimap,UIParent,GameTooltip=CreateFrame(),CreateFrame(),CreateFrame()
UIParent:SetSize(1440,900)
C_AddOns={GetAddOnMetadata=function() return "test-version" end}
CLASS_ICON_TCOORDS={DRUID={.75,1,0,.25}}
local active
function IsInGroup() return active~=nil end
function UnitLevel() return 60 end
function GetCVarBool() return false end
function InCombatLockdown() return false end
function IsInRaid() return false end
function GetNumGroupMembers() return 1 end
function UnitName() return "我" end
function UnitClass() return "法师","MAGE" end
function UnitGroupRolesAssigned() return "DAMAGER" end
local target
ChatFrameUtil={SendTell=function(name) target=name end}
local result=812
local info={leaderName="大橘-一区",numMembers=4,partyGUID="team1",age=41,comment="来T，任务",isDelisted=false}
C_LFGList={
    GetAvailableActivities=function(cat) return cat==2 and {812,797,800} or {838} end,
    GetActivityInfoTable=function(id) return {categoryID=id==838 and 114 or 2,fullName=id==812 and "黑石塔下层" or "副本"..id,
        maxNumPlayers=id==838 and 40 or 5,minLevelSuggestion=10,maxLevelSuggestion=id==800 and 30 or 60} end,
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
    local name=line:match("^([%w_]+)%.lua%s*$")
    if name and name~="Model" and name~="DesignSystem" then loadPart(name) end
end
local function hasText(fragment)
    for _,widget in ipairs(frames) do
        if type(widget.text)=="string" and widget.text:find(fragment,1,true) then return true end
    end
    return false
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
local events=frames[#frames]
local function fire(...) events:OnEvent(...) end
local done="LFG_LIST_SEARCH_RESULTS_RECEIVED"
fire("PLAYER_LOGIN")
RallyCall_Toggle()
assert(#requests==0 and R.panel:IsShown() and R.sortMode=="latest" and not hasText("显示单人"))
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
for _,w in ipairs(frames) do if w.chevron then selector=w end end
local arrow,clear=selector.chevron,selector.clearBtn
local function checkSelector(direction)
    assert(arrow._direction==direction)
    for _,part in ipairs({arrow,clear}) do
        assert(part.point[1]=="RIGHT" and part.point[2]==selector and part.point[3]=="RIGHT" and part.point[5]==0)
    end
    assert(clear.icon.point[1]=="CENTER" and clear.icon.point[5]==0)
    local line=arrow._lines[1].line
    assert((line.endPoint[4]>line.startPoint[4])==(direction=="up"))
end
checkSelector("down")
assert(not clear:IsShown())
selector:OnClick()
checkSelector("up")
local menu
for _,w in ipairs(frames) do
    assert(w.kind~="EditBox")
    if w.OnShow and w~=R.panel and w:GetAlpha()==0 then menu=w end
end
assert(menu)
local startY=menu.point[5]
animate(0.06)
assert(menu:GetAlpha()>0 and menu:GetAlpha()<1)
R.dismiss()
checkSelector("down")
local allocated=#frames
R.menu()
animate(0.2)
assert(menu:GetAlpha()==1 and menu.point[5]==startY-4)
assert(#frames==allocated, "reopening the same menu must reuse its controls")
local catalog=R.catalog()
assert(#catalog==3)
local a,b,c=catalog[2],catalog[1],catalog[3]
assert(a.id==812 and c.id==838)
R.select(a); R.select(b); R.select(c)
assert(clear:IsShown())
checkSelector("down")
assert(#requests==1)
fire(done);advance(0)
assert(#requests==2 and requests[2]==838 and #R.rows==0)
result=838;fire(done)
assert(#R.rows==1 and R.rows[1].activity.raid and #R.rows[1].members==4)
R.request();fire("LFG_LIST_SEARCH_FAILED","throttled")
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
local function findWidget(match)
    for _,widget in ipairs(frames) do if match(widget) then return widget end end
    error("expected widget missing")
end
assert(R.panel:GetWidth()==940 and hasText("团队"))
local summary=findWidget(function(w) return w.text=="总共 1 条" end)
local order=findWidget(function(w) return w.text=="人数多优先" end)
local sort=findWidget(function(w) return w.caption and w.caption.text=="人数" end)
assert(sort.down:IsShown() and not sort.up:IsShown() and sort.down:GetWidth()==7)
sort:OnEnter()
assert(R.DS.getTooltip():IsOwned(sort) and hasText("点击切换为人数从少到多"))
sort:OnClick()
assert(order.text=="人数少优先")
assert(R.sortMode=="asc" and sort.up:IsShown() and not sort.down:IsShown())
sort:OnClick()
assert(order.text=="最新发布优先")
assert(R.sortMode=="latest" and sort.up:IsShown() and sort.down:IsShown())
sort:OnLeave()
assert(not R.DS.getTooltip():IsShown())
sort:OnClick()
assert(R.sortMode=="desc")
local action=findWidget(function(w) return w.caption and w.caption.text=="密语" and w.OnMouseDown end)
local tip=R.DS.getTooltip()
local owner=action:GetParent()
assert(not action.icon:IsShown())
assert(owner.number.fontSize==15 and owner.number.text=="4/5" and owner.note.fontSize==13)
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
    assert(slot.count.fontSize==14 and slot.count.text==(i==3 and "4" or "0"))
    assert(slot.icon.atlas=="groupfinder-icon-role-large-"..role and slot.icon:GetWidth()==22)
    assert(slot.count.align=="CENTER" and slot.icon.point[4]==slot.count.point[2]+slot.count:GetWidth()+1)
end
local first=owner.row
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
raid.activity,raid.n=c,36
local teamHeader=findWidget(function(w) return w.text=="团队" end)
local noteHeader=findWidget(function(w) return w.text=="说明" end)
local dungeonWidth=owner.note:GetWidth()
R.selected,R.rows=c,{}
R.draw()
assert(not teamHeader:IsShown() and noteHeader.point[2]==comp.point[2])
R.rows={raid}
R.draw()
assert(owner.note.point[2]==noteHeader.point[2] and owner.note:GetWidth()==noteHeader:GetWidth())
assert(owner.note:GetWidth()>dungeonWidth)
assert(owner.number.text=="36/40" and not comp:IsShown())
R.selected,R.rows=a,{first}
R.draw()
assert(teamHeader:IsShown() and owner.note:GetWidth()==dungeonWidth)
assert(comp:IsShown() and owner.number.text=="4/5")
do
    local function button(label)
        return findWidget(function(w) return w.caption and w.caption.text==label end)
    end
    local before=#requests
    local tank,heal,reset=button("无坦克"),button("有治疗"),button("重置")
    assert(hasText("队伍筛选") and not reset:IsShown())
    local t,h=tank:GetParent().thumb,heal:GetParent().thumb
    local checked=0
    for _,b in ipairs(frames) do
        if b.caption and (b:GetParent()==tank:GetParent() or b:GetParent()==heal:GetParent()) then
            assert(b:GetWidth()==56 and b:GetHeight()==24)
            b:OnEnter()
            assert(b._hovered and not tip:IsOwned(b) and not tip:IsShown())
            b:OnLeave()
            checked=checked+1
        end
    end
    assert(checked==6 and t:GetHeight()==20 and t.border and t.bg)
    assert(t.point[2]==2 and h.point[2]==2)
    tank:OnMouseDown()
    assert(tank.caption.point[3]==-1)
    tank:OnMouseUp()
    assert(tank.caption.point[3]==0)
    button("有坦克"):OnClick()
    animate(.06)
    local x=t.point[2]
    assert(x>58 and x<114 and h.point[2]==2)
    tank:OnClick()
    assert(t.point[2]==x)
    animate(.09)
    assert(t.point[2]>58 and t.point[2]<x)
    R.draw()
    animate(.09)
    assert(t.point[2]==58 and not t.OnUpdate)
    assert(tank._state=="active" and reset:IsShown() and owner:IsShown())
    heal:OnClick()
    assert(not owner:IsShown() and summary.text=="显示 0 / 1 条")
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
    assert(owner.activity:GetHeight()==owner:GetHeight())
    R.pin=pin
    R.selected,R.rows=c,{raid}
    R.draw()
    assert(owner.row==raid and not clear:GetParent():IsShown() and not teamHeader:IsShown())
    R.selected,R.rows=a,{first}
    R.draw()
    assert(heal._state=="active" and not owner:IsShown())
    heal:OnClick()
    assert(owner.row==first and tank._state=="active" and heal._state~="active")
    button("有坦克"):OnClick()
    assert(tank._state~="active" and not owner:IsShown())
    clear:OnClick()
    assert(owner.row==first and not reset:IsShown())
    button("无治疗"):OnClick()
    button("无坦克"):OnClick()
    animate(.18)
    assert(t.point[2]==58 and h.point[2]==58)
    reset:OnClick()
    animate(.09)
    assert(t.point[2]==h.point[2] and t.point[2]>2 and t.point[2]<58)
    animate(.09)
    assert(t.point[2]==2 and h.point[2]==2 and not t.OnUpdate and not h.OnUpdate)
    assert(not reset:IsShown() and summary.text=="总共 1 条" and #requests==before)
    print("PASS compact role controls, unobstructed hover, local redraw, empty reset, pinned exception and raid suspension")
end
local edge=0
for _,cell in ipairs({owner.activity,owner.number,owner.leader,owner.composition,owner.note,action}) do
    assert(cell.point[2]>=edge)
    edge=cell.point[2]+cell:GetWidth()
end
assert(edge<=owner:GetWidth() and owner.note:GetWidth()>346)
for text,cell in pairs({["活动"]=owner.activity,["队长"]=owner.leader,["团队"]=owner.composition,["说明"]=owner.note,["联系"]=action}) do
    local header=findWidget(function(w) return w.text==text end)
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
local normalFill=action.bg.fill
action:OnEnter()
assert(action.bg.fill~=normalFill)
action:OnLeave(); clickRow(owner); animate(0.2)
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
    assert(visible==11 and R.panel:GetHeight()==604)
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
local beforeDraw=#frames
R.draw(); R.draw()
assert(#frames==beforeDraw,"redraw must reuse row icons")
print("PASS six columns, typography, independent dimming and motion, reorder and independent whisper")
R.toggleAuto(); local n=#requests
advance(15);assert(#requests==n+1);fire(done);assert(R.contacted(R.rows[1]))
RallyCall_Toggle();advance(50);assert(#requests==n+1)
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
C_LFGList.GetSearchResultInfo=getInfo
C_LFGList.GetSearchResults=getResults
advance(0.5)
assert(R.message=="" and #R.rows==1)
local stamp=R.updated
R.request(); advance(29)
assert(R.searchStart and R.updated==stamp)
advance(1)
assert(not R.auto and #R.rows==1 and R.updated==stamp and R.message:find("超时"))
assert(hasText("超时") and not hasText("秒前更新"))
animate(0.5)
assert(not spin.OnUpdate and spin.mask.rotation==0 and refresh.caption.text=="刷新")
print("PASS refresh rotation, repeated status, completion and timeout")
local before=#requests
R.request()
assert(#requests==before+1)
result=838;fire(done)
assert(R.searchStart and R.updated==stamp)
result=812;fire(done)
assert(not R.searchStart and R.updated==now)
-- A temporarily unreadable result set gets a local re-read without another search.
R.request()
C_LFGList.GetSearchResultInfo=function() return nil end
fire(done)
assert(R.searchStart and #R.rows==1)
C_LFGList.GetSearchResultInfo=getInfo
advance(0.5)
assert(not R.searchStart and R.updated==now and #requests==before+2)
R.toggleAuto()
R.request()
local sent=#requests
advance(18);fire(done);advance(1)
assert(R.auto and #requests==sent)
R.toggleAuto()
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
    assert(owner.composition.slots[2].count.text=="1" and team.sortN==4)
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
    advance(0.5)
    assert(owner.row.delisted and owner.row.n==5)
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
    assert(second.row.key=="reading" and summary.text=="总共 2 条")
    target=nil
    R.tell(owner.row)
    assert(not target)
    C_LFGList.GetSearchResults=function() return 1,{12} end
    update()
    assert(owner.row.delisted and second.row.key=="reading")
    R.request();fire("LFG_LIST_SEARCH_FAILED")
    assert(owner.row.delisted)
    R.request();fire(done)
    assert(#R.rows==1 and owner.row.key=="reading" and not owner.statusTag:IsShown())
    assert(not icon.desaturated and icon:GetAlpha()==1 and action:IsShown() and not owner.statusIcon:IsShown())
    C_LFGList.GetSearchResults=function() return 0,{} end
    update()
    assert(owner.row.delisted and owner.row.key=="reading")
    R.toggleAuto();advance(15)
    assert(R.searchStart and owner.row.delisted)
    fire(done)
    assert(#R.rows==0 and not owner.row)
    R.toggleAuto()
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
assert(#R.rows==0 and R.selected==nil and summary.text=="总共 0 条") -- single-player entries belong to the player view
active=nil
R.draw()
assert(summary.text=="总共 0 条")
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
    local gear=find(function(w) return w._kind=="gear" end).parent
    local drawer=button("重置界面位置").parent
    local mini=find(function(w) return w.name=="RallyCallMinimap" end)
    assert(button("查找玩家").OnClick and button("创建队伍").OnClick)
    gear:OnClick()
    assert(drawer:IsShown() and hasText("test-version"))
    -- Simulate a collector that re-parents icons and tracks only explicit Show/Hide calls.
    local calls={}
    mini.SetShown=function() error("collector cannot observe SetShown") end
    mini.Show=function(self) calls[#calls+1]="show"; methods.Show(self) end
    mini.Hide=function(self) calls[#calls+1]="hide"; methods.Hide(self) end
    button("显示小地图按钮"):OnClick()
    assert(not mini:IsShown() and R.db.showMinimap==false)
    button("显示小地图按钮"):OnClick()
    assert(mini:IsShown() and table.concat(calls,",")=="hide,show")
    local anchor=mini.point
    mini.parent=CreateFrame("Frame")
    button("锁定窗口位置"):OnClick()
    assert(R.db.locked)
    R.db.x,R.db.y,R.db.angle=42,25,1
    button("重置界面位置"):OnClick()
    assert(not R.db.x and not R.db.y and R.db.angle==2.5)
    assert(mini.point==anchor)
    mini.parent=Minimap
    button("重置界面位置"):OnClick()
    assert(mini.point~=anchor and mini.point[2]==Minimap)
    button("60 秒"):OnClick()
    assert(R.db.delay==60)
    for _,w in ipairs(frames) do
        if w.kind=="Slider" then w:SetValue(w.value==100 and 110 or 40) end
    end
    assert(R.panel.scale==1.1 and R.db.transparency==40)
    drawer.over=true
    R.panel:OnEvent("GLOBAL_MOUSE_DOWN")
    assert(drawer:IsShown())
    drawer.over=false
    R.panel:OnEvent("GLOBAL_MOUSE_DOWN")
    assert(not drawer:IsShown())
    button("人数"):OnClick()
    assert(R.db.sortMode==R.sortMode)
    button("自动刷新"):OnClick()
    assert(R.db.auto and not R.nextRefresh)
    local before=#requests
    local categories={[116]="任务和地图",[118]="战场",[120]="自定义"}
    C_LFGList.GetAvailableActivities=function(cat) return categories[cat] and {cat+1000} or {} end
    C_LFGList.GetActivityInfoTable=function(id)
        return {categoryID=id-1000, fullName="目标"..id, maxNumPlayers=0}
    end
    C_LFGList.Search=function(cat,_,_,_,_,_,ids)
        assert(#ids==1 and cat==ids[1]-1000)
        requests[#requests+1]=ids[1]
    end
    for _,cat in ipairs({116,118,120}) do
        selector:OnClick()
        button(categories[cat]):OnClick()
        assert(#requests==before and menu:IsShown())
        result=cat+1000
        button("目标"..result):OnClick()
        before=before+1
        assert(not menu:IsShown() and requests[before]==result and not R.selected.max)
        assert(R.nextRefresh==now+60)
        info.numMembers=1
        fire(done)
        assert(summary.text=="总共 0 条")
        R.request()
        before=before+1
        info.numMembers=2
        fire(done)
        assert(summary.text=="总共 1 条")
    end
    -- Exercise the player tab through live callbacks, including stale search IDs.
    local invited={}
    C_PartyInfo={InviteUnit=function(name) invited[#invited+1]=name end}
    C_LFGList.GetSearchResultPlayerInfo=function()
        return {classFilename="DRUID",level=59,lfgRoles={tank=true,healer=true,dps=false}}
    end
    info.numMembers,info.partyGUID,info.leaderName,info.isDelisted=1,"solo5","小熊-一区",false
    R.request()
    before=before+1
    fire(done)
    button("查找玩家"):OnClick()
    local b=button("邀请").parent
    assert(b.row and b.row.class=="DRUID" and b.number.text=="59")
    assert(b.icons[1]:IsShown() and b.icons[2]:IsShown() and not b.icons[3]:IsShown())
    assert(b.h==40 and b.action.w==62 and b.invite.w==62 and b.note.point[2]==398)
    local tank=find(function(w) return w.count and w.caption and w.caption.text=="坦克" end)
    local dps=find(function(w) return w.count and w.caption and w.caption.text=="输出" end)
    local mage=find(function(w) return w.group and w.count and w.point[2]==254 end)
    local druid=find(function(w) return w.group and w.count and w.point[2]==338 end)
    local function texture(button)
        return find(function(w) return w.parent==button and w.kind=="Texture" and (w.atlas or w.texture) end)
    end
    assert(mage.parent==druid.parent and tank.parent==dps.parent and mage.parent~=tank.parent)
    assert(mage.parent.w==9*42+4 and tank.parent.w==3*72+4 and tank.parent.h==24)
    assert(mage._variant=="segment" and tank._variant=="segment")
    mage:OnEnter()
    animate(.3)
    assert(mage.highlight:GetAlpha()==1)
    mage:OnLeave()
    animate(.3)
    assert(mage.highlight:GetAlpha()==0)
    assert(texture(tank).atlas==R.DS.media.roleAtlas.TANK)
    assert(texture(dps).atlas==R.DS.media.roleAtlas.DAMAGER)
    assert(b.icons[1].atlas==texture(tank).atlas and b.icons[2].atlas==R.DS.media.roleAtlas.HEALER)
    assert(b.portrait.texture:find("UI-CHARACTERCREATE-CLASSES",1,true))
    assert(texture(druid).texture==b.portrait.texture and texture(druid).coords[1]==.75)
    assert(texture(mage).texture:find("ClassIcon_MAGE",1,true))
    assert(tank.count.text=="1" and dps.count.text=="0" and druid.count.text=="1")
    dps:OnClick()
    assert(not b:IsShown())
    tank:OnClick()
    assert(b:IsShown())
    mage:OnClick()
    assert(not b:IsShown() and druid.count.text=="1")
    druid:OnClick()
    animate(.3)
    assert(mage.highlight:GetAlpha()==1 and druid.highlight:GetAlpha()==1)
    assert(tank.highlight:GetAlpha()==1 and dps.highlight:GetAlpha()==1)
    assert(b:IsShown() and #requests==before)
    local function press(action)
        action:OnMouseDown("LeftButton")
        action:OnClick("LeftButton")
    end
    info.partyGUID="reused"
    press(b.invite)
    assert(#invited==0)
    info.partyGUID="solo5"
    press(b.invite)
    press(b.invite)
    assert(#invited==1 and invited[1]==info.leaderName and b.invite.caption.text=="5s")
    assert(not b.action._iconShown)
    press(b.action)
    assert(target==info.leaderName)
    fire("CHAT_MSG_WHISPER_INFORM","hello",target)
    advance(5)
    assert(b.invite._enabled and b.invite._iconShown and b.action._iconShown)
    UnitIsGroupLeader=function() return false end
    UnitIsGroupAssistant=function() return false end
    active={activityIDs={result}}
    assert(not R.canInvite(b.row))
    active=nil
    b.row.own=true
    R.draw()
    assert(b.me:IsShown() and not b.invite:IsShown() and not b.action:IsShown() and tank.count.text=="0")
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
    assert(b.icons[1].atlas==R.DS.media.roleAtlas.DAMAGER and not b.icons[2]:IsShown())
    live={tank=false,healer=false,dps=false}
    fire("LFG_LIST_ROLE_UPDATE")
    assert(not b.icons[1]:IsShown() and #requests==before)
    active=nil
    C_LFGListRoles=nil
    UnitGroupRolesAssigned=oldAssigned
    assert(cached.roles.TANK==1 and cached.roles.HEALER==1)
    cached.own=false
    R.draw()
    info.isDelisted=true
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",11)
    advance(.5)
    assert(b.row.delisted and b.statusTag:IsShown() and not b.invite:IsShown() and not b.action:IsShown())
    button("查找队伍"):OnClick()
    assert(not b:IsShown() and #requests==before)
    button("查找玩家"):OnClick()
    assert(b:IsShown() and tank._state=="active")
    R.select(nil)
    assert(tank._state=="default" and druid._state=="default" and not b:IsShown())
    print("PASS player layout, local multi-select, counts, stale target, invite cooldown, whisper, self and delisting")
    R.panel:Hide()
    assert(not R.nextRefresh and R.db.auto and not R.db.selected)
    local restored={}
    for line in io.lines(root.."RallyCall.toc") do
        local path=line:match("^([%w_]+%.lua)%s*$")
        if path then assert(loadfile(root..path))("RallyCall",restored) end
    end
    local login=frames[#frames]
    login:OnEvent("PLAYER_LOGIN")
    restored.panel:Show()
    assert(restored.db.delay==60 and restored.auto and restored.sortMode==R.sortMode)
    assert(restored.panel.scale==1.1 and restored.db.locked and restored.db.transparency==40)
    assert(not restored.selected and not restored.nextRefresh and #requests==before)
    print("PASS navigation, three new categories, single search, group-only results and settings")
end

-- Recruitment uses the native comment widget and separate solo/group roles.
do
    local leader,removed,posted,updated,solo,role=true,0
    local native=CreateFrame("Frame")
    local comment=CreateFrame("ScrollFrame",nil,native)
    local box=CreateFrame("EditBox",nil,comment)
    box.Instructions=CreateFrame("Font",nil,box)
    box.Instructions:SetText("native")
    comment.EditBox=box
    comment:SetFrameStrata("HIGH")
    native.ActivityView={Comment=comment}
    native.OnShow=function() end
    LFGListingFrame=native
    function methods:IsVisible() return self.shown end
    function methods:IsEnabled() return true end
    function methods:GetNumPoints() return 0 end
    function methods:SetParent(p) self.parent=p end
    function UnitIsGroupLeader() return leader end
    function UnitSetRole(_,r) role=r end
    C_LFGListRoles={SetRoles=function(r) solo=r;return true end}
    local api=C_LFGList
    api.GetAvailableActivities=function(cat) return cat==2 and {812,797} or {} end
    api.GetActivityInfoTable=function(id)
        return {categoryID=2,fullName="副本"..id,maxNumPlayers=5}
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
    R.recruitButton:OnClick()
    assert(comment.parent~=native and control("坦克")._state=="default")
    local dialog=comment.parent.parent
    local shade=dialog.parent
    assert(not hasText("创建队伍    单人") and shade:GetAlpha()==0)
    animate(.06)
    assert(shade:GetAlpha()>0 and shade:GetAlpha()<1 and dialog.point[5]<0)
    animate(.1)
    assert(shade:GetAlpha()==1 and dialog.point[5]==0)
    assert(R.panel:GetFrameStrata()=="DIALOG")
    assert(dialog.parent:GetFrameStrata()=="FULLSCREEN_DIALOG","shade must cover nested listing controls")
    assert(dialog:GetFrameStrata()=="FULLSCREEN_DIALOG" and box:GetFrameStrata()=="FULLSCREEN_DIALOG")
    local tank,heal,dps=control("坦克"),control("治疗"),control("输出")
    assert(tank.point[3]==heal.point[3] and heal.point[3]==dps.point[3])
    assert(tank.point[2]+tank.w<heal.point[2] and heal.point[2]+heal.w<dps.point[2])
    assert(dps.point[2]+dps.w==comment.parent.point[2]+comment.parent.w)
    assert(hasText("已选 1 项    共 2 项"))
    click("副本797")
    assert(hasText("已选 2 项    共 2 项"))
    click("坦克")
    click("治疗")
    click("关闭")
    animate(.04)
    local partial=shade:GetAlpha()
    assert(partial>0 and partial<1 and shade:IsShown())
    R.openRecruit()
    assert(shade:GetAlpha()==partial)
    animate(.2)
    assert(shade:IsShown() and shade:GetAlpha()==1)
    click("关闭")
    animate(.2)
    assert(not shade:IsShown() and not shade.OnUpdate)
    assert(comment:GetFrameStrata()=="HIGH")
    assert(comment.parent==native and box.Instructions.text=="native")
    R.openRecruit()
    animate(.2)
    assert(control("治疗")._state=="active")
    click("发布招募")
    assert(#posted.activityIDs==2 and solo.tank and solo.healer and not solo.dps)
    assert(not R.recruitButton._enabled)
    R.recruitEvent("LFG_LIST_ENTRY_CREATION_FAILED")
    assert(comment.parent~=native)
    click("发布招募")
    active={activityIDs={812,797},comment="来治疗",voiceMode=2,newPlayerFriendly=true}
    R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    animate(.2)
    assert(comment.parent==native and R.selected==selected)
    R.openRecruit()
    click("坦克")
    assert(control("输出")._state=="default")
    click("副本797  ×")
    click("更新招募")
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
    assert(hasText("|Ku77|k") and not control("团队副本")._enabled)
    assert(comment.parent==native and not control("更新招募"):IsShown() and not control("坦克")._enabled)
    leader=true
    R.recruitEvent("PARTY_LEADER_CHANGED")
    R.openRecruit()
    click("取消招募")
    advance(3.1)
    assert(removed==0)
    click("取消招募")
    click(R.DS.colorize("确认取消","danger"))
    assert(removed==1)
    active=nil
    R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    assert(comment.parent==native)
    R.openRecruit()
    assert(control("坦克")._state=="default")
    native:Show()
    assert(comment.parent==native)
    native:Hide()
    api.GetAvailableActivities=function(cat)
        local items={}
        if cat==2 then for i=1,17 do items[i]=i end end
        return items
    end
    R.openRecruit()
    for i=1,17 do click("副本"..i) end
    assert(hasText("已选 16 项    共 17 项"))
    assert(control("副本17")._state=="default" and control("副本16")._state=="active")
    local size=GetNumGroupMembers
    GetNumGroupMembers=function() return 5 end
    R.recruitEvent("GROUP_ROSTER_UPDATE")
    assert(not control("发布招募")._enabled)
    GetNumGroupMembers=size
    local tabs=control("地下城").parent
    assert(tabs.w==316 and tabs.h==R.DS.size.controlSm and tabs.selected==1)
    assert(control("团队副本")._variant=="segment")
    click("团队副本")
    animate(.03)
    assert(tabs.thumb.point[2]>2 and tabs.thumb.point[2]<60)
    click("任务和地图")
    animate(.4)
    assert(tabs.thumb.point[2]==130 and tabs.thumb.w==82)
    click("自定义")
    animate(.4)
    assert(tabs.thumb.point[2]+tabs.thumb.w==tabs.w-2)
    click("地下城")
    animate(.4)
    assert(tabs.thumb.point[2]==2 and tabs.thumb.w==58)
    assert(not control("发布招募")._enabled)
    click("副本2")
    api.CreateListing=function(data)
        active={activityIDs=data.activityIDs}
        R.recruitEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
        return true
    end
    click("发布招募")
    animate(.2)
    assert(comment.parent==native and R.recruitButton._enabled and active.activityIDs[1]==2)
    print("PASS recruitment draft, creation, role APIs, update confirmation, member view, removal and native ownership")
end
