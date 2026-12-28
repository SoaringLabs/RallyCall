-- Lua 5.1 simulation. Run from addon root. Synthetic measurements only.
local realCollectGarbage = collectgarbage
local gcCalls, cvarWrites = 0, 0
function collectgarbage(...)
    gcCalls = gcCalls + 1
    return realCollectGarbage(...)
end
function SetCVar(...)
    cvarWrites = cvarWrites + 1
end
local M,queue,buttons={},{},{}
local function noop() end
for name in ("SetPoint SetFrameStrata SetClampedToScreen SetMovable EnableMouse RegisterForDrag SetColorTexture SetJustifyH SetJustifyV SetSpacing SetWordWrap SetMaxLines SetNonSpaceWrap SetAlpha SetAllPoints SetMultiLine SetAutoFocus SetScrollChild ClearFocus SetCursorPosition SetVerticalScroll SetAtlas SetRoundLayoutToNearestPixel RegisterEvent SetEnabled ClearAllPoints StartMoving StopMovingOrSizing SetFocus HighlightText"):gmatch("%S+") do M[name]=noop end
function CreateFrame(kind,name,parent)
    local f=setmetatable({kind=kind,shown=true,w=0,h=0,scripts={},parent=parent},{__index=M})
    if name then _G[name]=f end
    if kind=="Button" then buttons[#buttons+1]=f end
    return f
end
function M:CreateTexture() return CreateFrame("Texture") end
function M:CreateFontString() return CreateFrame("FontString",nil,self) end
function M:SetText(t) self.text=t end
function M:SetScript(k,v) self.scripts[k]=v end
function M:SetShown(v)
    if self.shown==v then return end
    self.shown=v
    local fn=self.scripts[v and "OnShow" or "OnHide"]
    if fn then fn(self) end
end
function M:Hide() self:SetShown(false) end
function M:Show() self:SetShown(true) end
function M:IsShown() return self.shown end
M.IsVisible=M.IsShown
function M:SetSize(w,h) self.w,self.h=w,h end
function M:GetWidth() return self.w end
function M:GetHeight() return self.h end
function M:GetScale() return self.scale or 1 end
M.GetEffectiveScale=M.GetScale
function M:SetScale(v) self.scale=v end
function M:SetFont(path,size) self.path=path; self.font=size; return true end
function M:SetFontObject(obj) self.font=15 end
function M:GetFont() return self.path or "Fonts/Test.ttf",self.font end
function M:GetUnboundedStringWidth() return self.parent.w+1 end
function M:GetStringHeight() return 15 end
function M:IsTruncated() return true end
function M:GetChildren() return unpack(self.children or {}) end
function M:GetRegions() return unpack(self.regions or {}) end
function M:GetRect() return 20,30,40,50 end
function M:IsObjectType(k) return self.kind==k end
function GetPhysicalScreenSize() return 1920,1080 end
function GetBuildInfo() return "1","2","",16001 end
function GetLocale() return "zhCN" end
function IsMacClient() return true end
function issecretvalue(v) return v=="secret" end
UIParent=CreateFrame("Frame")
UIParent:SetSize(1200,800)
GameFontNormal,GameFontNormalSmall,GameFontHighlightSmall={},{},{}
UISpecialFrames,SlashCmdList={},{}
C_Timer={After=function(_,fn) table.insert(queue,fn) end}
local function flush() while #queue>0 do table.remove(queue,1)() end end
local function click(name)
    for _,b in ipairs(buttons) do if b.text==name then return b.scripts.OnClick(b) end end
    error(name)
end
local L={}
for file in io.lines("RallyCallLab.toc") do
    if file:match("%.lua$") then assert(loadfile(file))("RallyCallLab",L) end
end
local cmd=SlashCmdList.RALLYCALLLAB
cmd("")
assert(RallyCallLabWindow:IsShown())
click("字体对照")
for i=1,8 do click("下一条") end
click("像素对照"); click("113%")
cmd("run"); cmd("run"); assert(#queue==1); flush()
assert(RallyCallLabDB.report:find("溢出 150") and RallyCallLabDB.report:find("需复核 90"))
assert(RallyCallLabDB.report:find("未检测到"))
assert(RallyCallLabDB.report:find("WenKai.ttf",1,true))
local first=RallyCallLabDB.report
assert(first:find("模式 真实布局") and first:find("box=118x39") and first:find("box=353x34"))
click("极限压力"); cmd("run"); flush()
local stress=RallyCallLabDB.report
assert(stress:find("模式 极限压力") and stress:find("box=90x39") and stress:find("box=140x34"))
assert(stress:find("truncated=true") and not stress:find("box=353x34"))
click("真实布局"); flush()
assert(RallyCallLabDB.report==first)
local root=CreateFrame("Frame","RallyCallPanel")
root:SetSize(940,604)
local unavailable=root:CreateFontString()
unavailable.IsTruncated=function() return "secret" end
local label=root:CreateFontString()
label:SetText("私人内容")
root.regions={label,unavailable}
local c=CreateFrame("ScrollFrame")
c:SetSize(264,121)
c.EditBox=CreateFrame("EditBox")
c.EditBox:SetSize(376,121)
c.EditBox.Instructions=c:CreateFontString()
root.children={c}
LFGListingFrame={ActivityView={Comment=c}}
cmd("scan")
assert(RallyCallLabDB.history[1]==first and #RallyCallLabDB.history==4)
local r=RallyCallLabDB.report
assert(r:find("编辑区较宽") and r:find("截断 #1") and r:find("跳过 1") and not r:find("私人内容"))
assert(c.EditBox:GetWidth()==376 and root:GetScale()==1)
cmd("run"); RallyCallLabWindow.scripts.OnEvent(); flush()
assert(not L.running and RallyCallLabDB.report:find("中止"))
M.IsTruncated=function() return false end
M.GetUnboundedStringWidth=function() return 10 end
cmd("run"); flush()
assert(RallyCallLabDB.report:find("通过 240"))
GameFontNormal=nil
cmd("run"); flush()
assert(RallyCallLabDB.report:find("跳过 48"))
cmd("report"); click("全选报告"); click("关闭")
assert(not RallyCallLabWindow:IsShown())
function c:GetVerticalScroll() return 12 end
function c:GetVerticalScrollRange() return 30 end
for i=1,25 do cmd("check") end
assert(#RallyCallLabDB.history==20 and RallyCallLabDB.report:find("scroll=12.0 range=30.0"))
assert(not RallyCallLabWindow:IsShown())

-- Performance diagnostics smoke tests (RALLYCALL-11)
assert(L.perf and not L.perf.isRunning())
assert(L.perf.frame.scripts.OnUpdate==nil and not L.perf.frame:IsShown())

local clock=100.0
function GetTime() return clock end
local function tick(dt)
    clock=clock+dt
    local fn=L.perf.frame.scripts.OnUpdate
    assert(fn,"expected active OnUpdate")
    fn(L.perf.frame,dt)
end

-- 1. Missing APIs: one-shot snap + full start/mark/stop session without opening Lab window
cmd("perf snap 基线")
assert(not RallyCallLabWindow:IsShown())
assert(not L.perf.isRunning() and L.perf.frame.scripts.OnUpdate==nil)
local snapMissing=RallyCallLabDB.report
assert(snapMissing:find("模式 性能快照",1,true))
assert(snapMissing:find("memory=不可用",1,true) and snapMissing:find("profiler=不可用",1,true) and snapMissing:find("scriptProfile=不可用",1,true))
assert(snapMissing:find("未触发GC",1,true) and snapMissing:find("未修改CVar",1,true))

-- Guard mark/stop when idle
cmd("perf mark 提前")
cmd("perf stop 提前")
assert(not L.perf.isRunning() and L.perf.frame.scripts.OnUpdate==nil)

cmd("perf start 40 起始")
assert(not RallyCallLabWindow:IsShown())
assert(L.perf.isRunning() and L.perf.frame:IsShown() and L.perf.frame.scripts.OnUpdate~=nil)
cmd("perf start 80 重复") -- ignored while running
assert(L.perf.status().spikeMs==40)
cmd("perf status")
tick(0.016)
tick(0.045)
tick(0.110)
cmd("perf mark 刷新")
tick(0.020)
tick(0.055)
cmd("perf stop 结束")
assert(not L.perf.isRunning() and L.perf.frame.scripts.OnUpdate==nil and not L.perf.frame:IsShown())
assert(not RallyCallLabWindow:IsShown())
local missingReport=RallyCallLabDB.report
assert(missingReport:find("模式 性能观测",1,true))
assert(missingReport:find("frames=5",1,true) and missingReport:find("spikes(>=40.0ms)=3",1,true))
assert(missingReport:find(">=50ms=2",1,true) and missingReport:find(">=100ms=1",1,true))
assert(missingReport:find("阶段 #0",1,true) and missingReport:find("阶段 #1",1,true) and missingReport:find("阶段 #2",1,true))
assert(missingReport:find("尖峰 #3",1,true) and missingReport:find("label=刷新",1,true))

-- 2. Full APIs with scriptProfile=off: verify zero polling in OnUpdate, skipNextFrame, C_AddOnProfiler & memory deltas
local rcLoadedState=true
local memUpdateCalls,cpuUpdateCalls=0,0
local rcMemKB,labMemKB=180.0,45.0
local rcCpuMs,labCpuMs=10.0,2.0
local scriptProfileOn=false
local profOver5=1
C_AddOns={
    DoesAddOnExist=function() return false end,
    IsAddOnLoaded=function(name)
        if name=="RallyCall" then return true,rcLoadedState end
        return true,true
    end,
}
function GetFramerate() return 59.5 end
function UpdateAddOnMemoryUsage() memUpdateCalls=memUpdateCalls+1 end
function GetAddOnMemoryUsage(name) return name=="RallyCall" and rcMemKB or labMemKB end
function GetCVarBool(name) if name=="scriptProfile" then return scriptProfileOn end end
function UpdateAddOnCPUUsage() cpuUpdateCalls=cpuUpdateCalls+1 end
function GetAddOnCPUUsage(name) return name=="RallyCall" and rcCpuMs or labCpuMs end
Enum={
    AddOnProfilerMetric={
        SessionAverageTime=1,
        RecentAverageTime=2,
        PeakTime=3,
        LastTime=4,
        CountTimeOver5Ms=5,
        CountTimeOver10Ms=6,
        CountTimeOver50Ms=7,
    },
}
C_AddOnProfiler={
    IsEnabled=function() return true end,
    GetAddOnMetric=function(name,metric)
        if name~="RallyCall" then return 0 end
        if metric==1 then return 0.15 end
        if metric==2 then return 0.22 end
        if metric==3 then return 6.40 end
        if metric==4 then return 0.18 end
        if metric==5 then return profOver5 end
        if metric==6 then return 0 end
        if metric==7 then return 0 end
    end,
}

root:Hide()
cmd("perf start 33.3 基线")
assert(memUpdateCalls==1 and cpuUpdateCalls==0)
tick(0.150) -- probe-self frame right after UpdateAddOnMemoryUsage must be skipped
tick(0.016)
tick(0.016)
tick(0.016)
assert(memUpdateCalls==1 and cpuUpdateCalls==0) -- never polled inside OnUpdate
root:Show()
rcMemKB=195.5
labMemKB=46.2
profOver5=3
tick(0.062)
cmd("perf mark 打开列表")
assert(memUpdateCalls==2 and cpuUpdateCalls==0)
tick(0.180) -- probe-self frame right after mark must be skipped
tick(0.016)
rcMemKB=192.0
root:Hide()
cmd("perf stop 结束")
assert(memUpdateCalls==3 and cpuUpdateCalls==0)
assert(not L.perf.isRunning() and L.perf.frame.scripts.OnUpdate==nil)
local fullReport=RallyCallLabDB.report
assert(fullReport:find("RallyCall=已加载",1,true) and fullReport:find("观测自耗跳过帧=2",1,true))
assert(fullReport:find("起始=180.0KB",1,true) and fullReport:find("结束=192.0KB",1,true) and fullReport:find("变化=+12.0KB",1,true) and fullReport:find("阶段峰值=195.5KB",1,true))
assert(fullReport:find("profiler(最近=0.22ms",1,true) and fullReport:find("legacy=off(未修改)",1,true))
assert(fullReport:find("d>5ms=+2",1,true))
assert(fullReport:find("frames=5",1,true) and fullReport:find("spikes(>=33.3ms)=1",1,true))
assert(fullReport:find("ms=62.00",1,true) and fullReport:find("visible=true",1,true))

-- 3. UI workflow + legacy scriptProfile=on + bounded spike cap (>40 spikes)
scriptProfileOn=true
memUpdateCalls,cpuUpdateCalls=0,0
rcCpuMs=10.0
cmd("perf")
assert(RallyCallLabWindow:IsShown())
click("50ms")
click("开始观测")
assert(L.perf.isRunning() and memUpdateCalls==1 and cpuUpdateCalls==1)
tick(0.080) -- skipped probe-self frame
for i=1,45 do
    clock=clock+0.20
    tick(0.060)
end
assert(memUpdateCalls==1 and cpuUpdateCalls==1)
rcCpuMs=25.0
click("标记刷新")
assert(memUpdateCalls==2 and cpuUpdateCalls==2)
tick(0.090) -- skipped probe-self frame
clock=clock+5.0
tick(0.016)
rcCpuMs=31.0
click("停止并保存")
assert(memUpdateCalls==3 and cpuUpdateCalls==3)
assert(not L.perf.isRunning() and L.perf.frame.scripts.OnUpdate==nil)
local legacyReport=RallyCallLabDB.report
assert(legacyReport:find("legacy(RallyCall 起始=10.00ms 结束=31.00ms 变化=+21.00ms",1,true))
assert(legacyReport:find("spikes(>=50.0ms)=45",1,true))
assert(legacyReport:find("仅保留前 40 条，省略 5 条",1,true))
assert(legacyReport:find("label=刷新",1,true))
click("关闭")
assert(not RallyCallLabWindow:IsShown())

-- 4. Unloaded RallyCall snapshot + status while idle
rcLoadedState=false
cmd("perf snap 未加载检查")
local unloadedSnap=RallyCallLabDB.report
assert(unloadedSnap:find("RallyCall=未加载",1,true) and unloadedSnap:find("rcMem=未加载",1,true))
assert(unloadedSnap:find("profiler=目标未加载",1,true) and unloadedSnap:find("legacy=目标未加载",1,true))
cmd("perf status")

-- Compare different ID sets of equal size. Only aggregate diagnostics are saved.
local comments={"|Kt1234|k","|Ku4321|k","任务测试","","secret"}
C_LFGList={
    GetSearchResults=function() return 5,{1,2,3,4,5} end,
    GetFilteredSearchResults=function() return 5,{2,3,4,5,6} end,
    GetSearchResultInfo=function(id) return {comment=comments[id]} end
}
C_Intl={FindStringMatches=function(s,w,strength)
    assert(strength==0)
    return {string.find(s,w,1,true)}
end}
cmd("keyword 任务")
local report=RallyCallLabDB.report
assert(report:find("omitted=1 extra=1",1,true))
assert(report:find("tokens=2 other=1 empty=1 skipped=1",1,true))
assert(report:find("positive=+ negative=- tokenHits=0 unresolved=0",1,true))
assert(report:find("sample Intl: - - +",1,true))
assert(not report:find("任务",1,true) and not report:find("|K",1,true))
C_Intl=nil
cmd("keyword")
assert(RallyCallLabDB.report:find("positive=NA negative=NA tokenHits=0 unresolved=2",1,true))
RallyCallLabKeywords:Hide()
assert(RallyCallLabKeywords.rows[2].text=="")
local leaders={"大橘-一区","小熊","小熊-二区","secret","|Kt123|k"}
function GetNormalizedRealmName() return "一区" end
C_LFGList.GetSearchResultInfo=function(i)
    return {numMembers=3,partyGUID="Party-"..i,leaderName=leaders[i],isDelisted=false,
        leaderGUID=i==1 and "Player-12-ABC" or "secret"}
end
C_LFGList.GetSearchResultLeaderInfo=function(i)
    if i==2 then error("unavailable") end
    return {guid=i==3 and "Player-34-FFF" or "Party-1"}
end
cmd("leader")
local summary=RallyCallLabDB.report
assert(summary:find("short=1 local=1 other=1 unknown=0 missing=2",1,true))
assert(summary:find("result=1 detail=1 detailsRead=4",1,true))
assert(not summary:find("小熊") and not summary:find("ABC") and not summary:find("Party%-"))
leaders[2],leaders[4]="新队长","小熊"
cmd("leader")
assert(RallyCallLabDB.report:find("tracked=4 same=2 changed=1 newParty=1",1,true))
C_LFGList.GetSearchResultLeaderInfo=nil
C_LFGList.GetSearchResultInfo=function(i)
    return {numMembers=i==1 and 1 or 2,partyGUID="Party-"..i,leaderName=leaders[i],
        isDelisted=i==3 or (i==4 and "secret")}
end
cmd("leader")
assert(RallyCallLabDB.report:find("teams=2 solo=1 skipped=2",1,true))
assert(RallyCallLabDB.report:find("detailsRead=0",1,true))
local last=RallyCallLabDB.report
C_LFGList.GetSearchResults=function() return 0,{} end
cmd("leader")
assert(RallyCallLabDB.report==last)
assert(gcCalls==0,"must never call collectgarbage")
assert(cvarWrites==0,"must never call SetCVar")
assert(#RallyCallLabDB.history==20)
print("PASS: standalone, tabs, 240 cases, live scan, secrets, interruption, missing font, export, perf diagnostics, keyword and leader probes")

-- The probe should measure a possible cap without imposing one.
local ids,filtered,shown={},{},{}
for i=1,101 do
    ids[i]=i
    if i<101 then filtered[i]=i end
    if i<100 then shown[i]=i end
end
LFGBrowseFrame={IsVisible=function() return true end,CategoryDropdown={GetValue=function() return 2 end},
    ActivityDropdown={selectedValues={}},results=shown,totalResults=99}
function LFGUtil_GetFilteredActivities() return {812,797} end
function InCombatLockdown() return false end
function C_LFGList.GetSearchResults() return 101,ids end
function C_LFGList.GetFilteredSearchResults() return 100,filtered end
function C_LFGList.GetSearchResultInfo(id)
    return {numMembers=id<=50 and 1 or 4,isDelisted=id==99,partyGUID="private"..id,activityIDs={797}}
end
cmd("cap")
local report=RallyCallLabDB.report
assert(report:find("raw 101/101 solo=50 team=51 off=0/1",1,true))
assert(report:find("filtered 100/100 solo=50 team=50 off=0/1 unknown=0 diff=1",1,true))
assert(report:find("panel 99/99 solo=50 team=49 off=0/1 unknown=0 diff=1",1,true))
assert(not report:find("private"))
local listener,calls=nil,0
function M:UnregisterAllEvents() end
function M:RegisterEvent() listener=self end
function C_LFGList.Search(cat,a,b,c,d,e,list)
    assert(cat==2 and a==0 and b==0 and c==nil and d==false and e==nil and list[2]==797)
    calls=calls+1
end
cmd("cap test")
cmd("cap test")
assert(calls==1)
listener.scripts.OnEvent(listener,"LFG_LIST_SEARCH_RESULTS_RECEIVED")
table.remove(queue)()
assert(RallyCallLabDB.report:find("comparable=true same=50 added=0 lost=0",1,true))
local success=RallyCallLabDB.report
cmd("cap test")
listener.scripts.OnEvent(listener,"LFG_LIST_SEARCH_FAILED")
assert(RallyCallLabDB.report==success)
print("PASS: native snapshot, >50 teams, direct search, overlap, failure and privacy")

cmd("real")
assert(RallyCallLabDB.report:find("qty=? reset=? ??????/??????",1,true))
local done={83993,83994,83995,83996,83997,83998,83985,83987,83988,83991,83992}
local qty=162
C_CurrencyInfo={GetCurrencyInfo=function(id) assert(id==3469); return {quantity=qty} end}
C_QuestLog={
    GetAllCompletedQuestIDs=function() return done end,
    IsQuestFlaggedCompleted=function(id)
        if id==83971 then return "secret" end
        if id==83972 then error("unreadable") end
        if id==83973 then return true end
        for _,q in ipairs(done) do if q==id then return true end end
        return false
    end,
}
function GetNumLootItems() return 2 end
function GetLootSlotLink(i) return i==1 and "currency:34690" or "|Hcurrency:3469|h[x]|h" end
function GetLootSourceInfo(i) assert(i==2); return "Creature-0-1-329-1-10997-ABCDEF" end
cmd("real start")
local function emit(...) listener.scripts.OnEvent(listener,...) end
emit("ENCOUNTER_START",475)
emit("ENCOUNTER_END",475,"private",1,5,1)
emit("BOSS_KILL",475)
flush()
emit("LOOT_READY")
emit("LOOT_OPENED")
flush()
done[#done+1]=83990
qty=163
emit("CURRENCY_DISPLAY_UPDATE",3402,55,9)
emit("CURRENCY_DISPLAY_UPDATE",3469,qty,1)
emit("LOOT_CLOSED")
cmd("real stop")
flush()
local recorded=RallyCallLabDB.report
for _,s in ipairs({"111111/111111 01011011/01011011 ??1","ENCOUNTER_END enc=475 success=1",
    "BOSS_KILL enc=475 +2s","LOOT_OPENED slot=3469 npc=10997 +2s qty=162",
    "CURRENCY_DISPLAY_UPDATE delta=1 qty=163","01011111/01011111","LOOT_CLOSED"}) do
    assert(recorded:find(s,1,true),s)
end
assert(not recorded:find("private") and not recorded:find("ABCDEF") and not recorded:find("delta=9"))
done={}
cmd("real start")
emit("BOSS_KILL","secret")
emit("PLAYER_LOGOUT")
assert(RallyCallLabDB.report:find("000000/??????",1,true))
assert(RallyCallLabDB.report:find("BOSS_KILL enc=?",1,true))
print("PASS: real baseline, API disagreement, secrets, pre-loot vs receipt, stop and logout")
