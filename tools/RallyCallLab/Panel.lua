local _,L=...
local fmt=string.format
local panel=CreateFrame("Frame","RallyCallLabWindow",UIParent)
panel:SetSize(760,490)
panel:SetPoint("CENTER")
panel:SetFrameStrata("DIALOG")
panel:SetClampedToScreen(true)
panel:SetMovable(true)
panel:EnableMouse(true)
panel:RegisterForDrag("LeftButton")
panel:SetScript("OnDragStart",panel.StartMoving)
panel:SetScript("OnDragStop",panel.StopMovingOrSizing)
panel:Hide()
table.insert(UISpecialFrames,"RallyCallLabWindow")

local function rect(parent,x,y,w,h,r,g,b,a)
    local t=parent:CreateTexture(nil,"BACKGROUND")
    t:SetPoint("TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:SetColorTexture(r,g,b,a or 1)
    return t
end
local function label(parent,x,y,w,h,str,style)
    local fs=parent:CreateFontString(nil,"OVERLAY",style or "GameFontHighlight")
    fs:SetPoint("TOPLEFT",x,-y)
    fs:SetSize(w,h)
    fs:SetJustifyH("LEFT")
    fs:SetText(str)
    return fs
end
local function button(parent,x,y,w,title,fn)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetSize(w,26)
    b:SetPoint("TOPLEFT",x,-y)
    b:SetText(title)
    b:SetScript("OnClick",fn)
    return b
end
rect(panel,0,0,760,490,.042,.064,.082,.99)
rect(panel,0,0,760,3,.26,.82,.72)
label(panel,20,10,450,32,"RallyCallLab   /   界面适配实验室","GameFontNormalLarge")
button(panel,675,13,66,"关闭",function() panel:Hide() end)
local status=label(panel,20,446,472,28,"","GameFontNormal")
local pages,tabs={},{}
local current=1
local function switch(idx)
    current=idx
    for i,page in ipairs(pages) do
        page:SetShown(i==idx)
        tabs[i]:SetEnabled(i~=idx)
    end
end
for i,title in ipairs({"环境与检测","字体对照","像素对照","报告"}) do
    local p=CreateFrame("Frame",nil,panel)
    p:SetPoint("TOPLEFT",20,-91)
    p:SetSize(720,345)
    pages[i]=p
    tabs[i]=button(panel,20+(i-1)*132,51,126,title,function() switch(i) end)
end

local marks={}
local function clearMarks()
    for _,m in ipairs(marks) do m:Hide() end
end
local function mark(x,y,w,h)
    local m
    for _,item in ipairs(marks) do if not item:IsShown() then m=item; break end end
    if not m then
        m=CreateFrame("Frame",nil,UIParent)
        m:SetFrameStrata("TOOLTIP")
        local t=m:CreateTexture()
        t:SetAllPoints()
        t:SetColorTexture(1,.43,.08,.38)
        marks[#marks+1]=m
    end
    m:ClearAllPoints()
    m:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x,y)
    m:SetSize(w,h)
    m:Show()
end
local overview=pages[1]
local info=label(overview,0,0,720,171,"")
info:SetJustifyV("TOP")
info:SetSpacing(10)
local function scan(showMarks)
    clearMarks()
    local lines=L.scan(showMarks and mark or nil)
    info:SetText(table.concat(lines,"\n",1,math.min(5,#lines)))
    return lines
end
label(overview,0,178,708,55,"打开组队列表或招募表单，再点「检测当前窗口」。橙色标记只表示文字截断，长名称或两行说明可能符合设计。标记为静态快照，移动窗口后请重新检测。")
label(overview,0,247,710,45,"样本测试使用独立控件，覆盖 5 组字体配置、6 档局部缩放、8 种文案。不会更改游戏设置或发布招募。","GameFontDisable")
local reportPage=pages[4]
local scroll=CreateFrame("ScrollFrame",nil,reportPage,"UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT",0,-36)
scroll:SetSize(686,299)
local edit=CreateFrame("EditBox",nil,scroll)
edit:SetMultiLine(true)
edit:SetAutoFocus(false)
edit:SetFontObject(GameFontHighlightSmall)
edit:SetSize(675,299)
edit:SetScript("OnEscapePressed",edit.ClearFocus)
scroll:SetScrollChild(edit)
label(reportPage,0,0,560,25,"此页显示最新报告，历史保留在本机。全选后用系统复制快捷键复制。")
button(reportPage,605,0,102,"全选报告",function() edit:SetFocus(); edit:HighlightText() end)
local function display(str)
    edit:SetText(str or "还没有报告，请检测窗口或运行样本。")
    edit:SetCursorPosition(0)
    edit:ClearFocus()
    scroll:SetVerticalScroll(0)
end
local function save(lines)
    RallyCallLabDB=RallyCallLabDB or {}
    local db=RallyCallLabDB
    db.history=db.history or {}
    if db.report and db.report~=db.history[#db.history] then table.insert(db.history,db.report) end
    db.report=table.concat(lines,"\n")
    table.insert(db.history,db.report)
    while #db.history>20 do table.remove(db.history,1) end
    display(RallyCallLabDB.report)
end
button(overview,0,308,152,"检测当前窗口",function()
    save(scan(true))
    status:SetText("快照已保存，可在报告页查看坐标")
end)
button(overview,160,308,110,"清除标记",clearMarks)

local fonts=pages[2]
label(fonts,0,0,720,25,"同一段文字，测量自然宽度与受限区域内的截断状态。")
local sample=1
local samples=L.samples
local rows={}
for i,name in ipairs(L.faces) do
    local y=38+(i-1)*48
    label(fonts,0,y,140,42,name,"GameFontNormal")
    local box=CreateFrame("Frame",nil,fonts)
    box:SetPoint("LEFT",fonts,"TOPLEFT",145,-y-21)
    local bg=box:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.12,.19,.23,1)
    local fs=box:CreateFontString(nil,"ARTWORK")
    fs:SetAllPoints()
    rows[i]={box=box,fs=fs,result=label(fonts,505,y,213,42,"")}
end
local sampleTitle=label(fonts,200,300,510,32,"")
local function refreshFonts()
    local s=samples[sample]
    sampleTitle:SetText(fmt("%d / %d   %s   %d × %d    %s",sample,#samples,s[1],s[4],s[5],s[2]))
    for i,row in ipairs(rows) do
        local fs=row.fs
        row.box:SetSize(s[4],s[5])
        fs:SetWordWrap(s[6]==2)
        fs:SetNonSpaceWrap(sample==7)
        fs:SetSpacing(sample==8 and 2 or 0)
        fs:SetMaxLines(s[6] or 1)
        if L.font(fs,i,s[3]) then
            fs:SetText(s[2])
            local _,size=fs:GetFont()
            row.result:SetText(fmt("字号 %.1f   宽 %.1f\n高 %.1f   %s",size,fs:GetUnboundedStringWidth(),
                fs:GetStringHeight(),fs:IsTruncated() and "截断" or "完整"))
        else row.result:SetText("字体不可用") end
    end
end
fonts:SetScript("OnShow",refreshFonts)
button(fonts,0,303,88,"上一条",function() sample=(sample-2)%#samples+1; refreshFonts() end)
button(fonts,95,303,88,"下一条",function() sample=sample%#samples+1; refreshFonts() end)

local pixels=pages[3]
label(pixels,0,0,716,35,"对照同样的边框、分割线和图标。两列均为实验样本，请目视检查粗细与清晰度。")
local pixelRows={}
local scaleIndex=4
local function setScale(i)
    scaleIndex=i
    for _,r in ipairs(pixelRows) do r:SetScale(L.scales[i]) end
    status:SetText(fmt("对照局部缩放 %.0f%%    实际有效缩放 %.4f",L.scales[i]*100,pixelRows[1]:GetEffectiveScale()))
end
for i=1,2 do
    local x=10+(i-1)*360
    local title=label(pixels,x,42,340,28,i==1 and "A   默认布局" or "B   原生像素取整","GameFontNormal")
    local r=CreateFrame("Frame",nil,pixels)
    local anchor=CreateFrame("Frame",nil,pixels)
    anchor:SetSize(1,1)
    anchor:SetPoint("TOPLEFT",x,-91)
    r:SetPoint("TOPLEFT",anchor,"TOPLEFT",0,0)
    r:SetSize(258,128)
    pixelRows[i]=r
    local function snap(t)
        if i==2 and not pcall(function() t:SetRoundLayoutToNearestPixel(true) end) then
            title:SetText("B   当前客户端不可用")
            r:Hide()
        end
    end
    for _,v in ipairs({{0,0,258,1},{0,127,258,1},{0,1,1,126},{257,1,1,126},{1,39,256,1},{1,78.5,256,1},{58.5,1,1,126}}) do
        snap(rect(r,v[1],v[2],v[3],v[4],.48,.66,.69))
    end
    for j,role in ipairs({"tank","heal","dps"}) do
        local t=r:CreateTexture(nil,"ARTWORK")
        t:SetSize(22,22)
        t:SetPoint("TOPLEFT",18,-9-(j-1)*40)
        t:SetAtlas("groupfinder-icon-role-large-"..role,false)
        snap(t)
        label(r,76,1+(j-1)*40,170,38,({"坦克   10","治疗   08","输出   22"})[j])
    end
end
for i,s in ipairs(L.scales) do
    button(pixels,(i-1)*112,303,105,fmt("%.0f%%",s*100),function() setScale(i) end)
end
pixels:SetScript("OnShow",function() setScale(scaleIndex) end)
local function run(stress)
    if L.running then return end
    samples=stress and L.stress or L.samples
    if fonts:IsShown() then refreshFonts() end
    clearMarks()
    L.run(function(n,total) status:SetText(fmt("正在测量   %d / %d",n,total)) end,
        function(lines)
            save(lines)
            status:SetText((stress and "压力  " or "布局  ")..lines[1])
            if panel:IsShown() then switch(4) end
        end,stress)
end
button(panel,500,446,116,"真实布局",function() run(false) end)
button(panel,622,446,116,"极限压力",function() run(true) end)
local function fit()
    panel:SetScale(math.min(1,UIParent:GetWidth()/780,UIParent:GetHeight()/510))
end
panel:SetScript("OnShow",function()
    fit()
    scan(false)
    display(RallyCallLabDB and RallyCallLabDB.report)
end)
panel:SetScript("OnHide",function() clearMarks(); edit:ClearFocus() end)
panel:RegisterEvent("UI_SCALE_CHANGED")
panel:RegisterEvent("DISPLAY_SIZE_CHANGED")
panel:SetScript("OnEvent",function()
    L.cancel=true
    clearMarks()
    if panel:IsShown() then fit(); scan(false); status:SetText("环境已改变，请重新检测") end
end)
switch(1)
SLASH_RALLYCALLLAB1="/rallytest"
SLASH_RALLYCALLLAB2="/rclab"
SlashCmdList.RALLYCALLLAB=function(msg)
    if msg=="" and panel:IsShown() then panel:Hide(); return end
    if msg=="check" then
        local lines=L.scan()
        save(lines)
        print("RallyCallLab",lines[#lines])
        return
    end
    panel:Show()
    if msg=="run" or msg=="stress" then run(msg=="stress")
    elseif msg=="scan" then switch(1); save(scan(true)); status:SetText("已检测当前窗口")
    elseif msg=="report" then switch(4)
    else switch(1); scan(false) end
end
