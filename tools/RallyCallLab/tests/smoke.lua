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

assert(gcCalls==0,"must never call collectgarbage")
assert(cvarWrites==0,"must never call SetCVar")
assert(#RallyCallLabDB.history==20)
print("PASS: standalone, tabs, 240 cases, live scan, secrets, interruption, missing font, export, perf diagnostics")
