-- Lua 5.1 simulation. Run from addon root. Synthetic measurements only.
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
print("PASS: standalone, tabs, 240 cases, live scan, secrets, interruption, missing font, export")
