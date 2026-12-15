-- lua5.1 tests/run.lua [path to installed addon]
local root=(arg[1] or ".").."/"
local R={}
local function loadPart(name) assert(loadfile(root..name..".lua"))("RallyCall",R) end
loadPart("Model")
local words=R.tokens("  任务   来t 4=1 + [ ")
assert(#words==5 and R.highlight("[来T+ 4=1 任务",words):find("来T",1,true))
assert(not R.highlight("来T任务",words))
assert(R.highlight("来T",R.tokens("来t"))=="|cfff7cf79来T|r")
assert(R.highlight("abc",R.tokens("ab bc"))=="|cfff7cf79abc|r")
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
assert(keys(R.visible(rows,nil,{},"",true))=="four three old unknown")
assert(keys(R.visible(rows,nil,{},"",false))=="unknown three old four")
assert(keys(R.visible(rows,rows[3],{},"奶",false))=="full")
assert(keys(R.visible(rows,nil,{solo=true},"任务",true))=="four three old solo unknown")
print("PASS filters, plain-text highlighting, priority, capacity and sorting")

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
local methods={}
for word in ([[SetPoint ClearAllPoints SetAllPoints SetSize SetWidth SetFrameStrata SetFrameLevel
    SetClampedToScreen SetMovable SetColorTexture SetJustifyH SetWordWrap SetFont SetFontObject
    SetTextColor SetSpacing SetMaxLines SetEnabled EnableMouse EnableMouseWheel RegisterForDrag
    SetAutoFocus SetMaxLetters ClearFocus SetNormalTexture SetHighlightTexture SetScrollChild
    RegisterEvent AddLine SetOwner SetText StartMoving StopMovingOrSizing]]):gmatch("%S+") do
    methods[word]=function() end
end
function methods:SetText(v) self.text=v; if self.OnTextChanged then self:OnTextChanged() end end
function methods:GetText() return self.text end
function methods:SetScript(k,f) self[k]=f end
function methods:GetFrameLevel() return 2 end
function methods:GetWidth() return 160 end
function methods:SetHeight(h) self.h=h end
function methods:GetHeight() return self.h or 432 end
function methods:IsOwned() return false end
function methods:SetVerticalScroll(v) self.scroll=v end
function methods:GetVerticalScroll() return self.scroll or 0 end
function methods:Hide() self.shown=false;if self.OnHide then self:OnHide() end end
function methods:Show() self.shown=true;if self.OnShow then self:OnShow() end end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:IsShown() return self.shown end
function CreateFrame(kind)
    local o=setmetatable({kind=kind},{__index=methods})
    frames[#frames+1]=o
    return o
end
function methods:CreateTexture() return CreateFrame("Texture") end
function methods:CreateFontString() return CreateFrame("Font") end
UISpecialFrames,SlashCmdList,RAID_CLASS_COLORS,LOCALIZED_CLASS_NAMES_MALE={},{},{},{MAGE="法师"}
Minimap,UIParent,GameTooltip=CreateFrame(),CreateFrame(),CreateFrame()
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
    GetActivityInfoTable=function(id) return {categoryID=id==838 and 114 or 2,fullName="副本"..id,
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
loadPart("Client")
loadPart("Panel")
loadPart("Main")
local events=frames[#frames]
local function fire(...) events:OnEvent(...) end
local done="LFG_LIST_SEARCH_RESULTS_RECEIVED"
fire("PLAYER_LOGIN")
RallyCall_Toggle()
assert(#requests==0 and R.panel:IsShown())
R.menu()
local catalog=R.catalog()
assert(#catalog==3)
local a,b,c=catalog[2],catalog[1],catalog[3]
assert(a.id==812 and c.id==838)
R.select(a); R.select(b); R.select(c)
assert(#requests==1)
fire(done);advance(0)
assert(#requests==2 and requests[2]==838 and #R.rows==0)
result=838;fire(done)
assert(#R.rows==1 and R.rows[1].activity.raid and #R.rows[1].members==4)
R.request();fire("LFG_LIST_SEARCH_FAILED","throttled")
assert(#R.rows==1 and R.updated==0 and not R.auto)
R.bySlots=true; R.query="任务"
R.select(a);assert(not R.updated and #R.rows==0 and R.query=="" and R.bySlots)
result=812;fire(done)
assert(R.rows[1].activity.short=="黑下")
R.tell(R.rows[1]);assert(target=="大橘-一区" and not R.contacted(R.rows[1]))
fire("CHAT_MSG_WHISPER_INFORM","hello","其他人")
assert(not R.contacted(R.rows[1]))
fire("CHAT_MSG_WHISPER_INFORM","hello","大橘-一区")
assert(R.contacted(R.rows[1]))
R.toggleAuto(); local n=#requests
advance(15);assert(#requests==n+1);fire(done);assert(R.contacted(R.rows[1]))
RallyCall_Toggle();advance(50);assert(#requests==n+1)
RallyCall_Toggle();R.request()
advance(18)
info.comment="18秒后返回"
fire(done)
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
active={activityIDs={800},comment="自己的活动"}
assert(#R.catalog()==4 and R.pin(a,R.rows).activity.id==800)
R.draw()
R.select(nil)
assert(#R.rows==0 and R.selected==nil)
print("PASS login, level filter, latest selection, refresh, whisper, pin, close and timeout")
