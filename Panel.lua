local _,R=...
local gold,white,muted,green="c8a86b","ece7de","afa597","7bb88e"
local function rgb(c)
    return tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5,6),16)/255
end
local function fill(parent,color)
    local t=parent:CreateTexture(nil,"BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(rgb(color))
    return t
end
local function box(parent,kind,x,y,w,h,color)
    local f=CreateFrame(kind or "Frame",nil,parent)
    f:SetPoint("TOPLEFT",x,-y)
    f:SetSize(w,h)
    if color then f.bg=fill(f,color) end
    return f
end
local function label(parent,x,y,w,h,s,color,size)
    local l=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    l:SetPoint("TOPLEFT",x,-y)
    l:SetSize(w,h)
    l:SetJustifyH("LEFT")
    l:SetWordWrap(false)
    l:SetFont(STANDARD_TEXT_FONT,size or 13,"")
    l:SetTextColor(rgb(color or white))
    l:SetText(s or "")
    return l
end
local function button(parent,x,y,w,h,title,action)
    local b=box(parent,"Button",x,y,w,h,"292620")
    b.caption=label(b,0,0,w,h,title,white)
    b.caption:SetJustifyH("CENTER")
    local glow=b:CreateTexture(nil,"HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(0.9,0.8,0.6,0.12)
    b:SetScript("OnClick",action)
    return b
end
local function tint(class)
    local c=class and RAID_CLASS_COLORS[class]
    return c and c.colorStr and c.colorStr:sub(-6) or white
end
local roles={TANK="坦克",HEALER="治疗",DAMAGER="输出"}
local function tooltip(b)
    local row=b.row
    if not row then return end
    local t=GameTooltip
    t:SetOwner(b,"ANCHOR_RIGHT")
    t:SetText(row.activity.name.."  ·  "..(row.leader or "未知队长"))
    if not row.unknownAge then
        t:AddLine((row.style or "").."  发布于 "..math.max(0,math.floor((GetTime()-row.created)/60)).." 分钟前")
    end
    if row.comment~="" then t:AddLine(row.text,1,1,1,true) end
    local classes={}
    for _,m in ipairs(row.members) do
        local class=m.class and LOCALIZED_CLASS_NAMES_MALE[m.class] or "未知"
        if row.activity.raid then classes[class]=(classes[class] or 0)+1
        else
            t:AddLine("|cff"..tint(m.class)..class.."|r  "..(m.level or "?").."级  "..(roles[m.role] or "")..(m.leader and "  队长" or ""))
        end
    end
    if row.activity.raid then
        local names={}
        for name,n in pairs(classes) do names[#names+1]=name.." × "..n end
        table.sort(names)
        t:AddLine(table.concat(names,"   "),1,1,1,true)
    end
    if #row.names>1 then t:AddLine("报名活动："..table.concat(row.names,"、"),0.78,0.72,0.63,true) end
    if R.contacted(row) then t:AddLine("已联系过该队长",0.48,0.8,0.6) end
    t:Show()
end
local function rowWidget(parent)
    local b=box(parent,"Frame",0,0,796,47,"191816")
    b:EnableMouse(true)
    b.activity=label(b,12,0,80,47,"",muted)
    b.note=label(b,96,3,332,41)
    b.note:SetWordWrap(true)
    b.note:SetMaxLines(2)
    b.note:SetSpacing(2)
    b.number=label(b,440,0,48,47)
    b.composition=label(b,487,0,109,47)
    b.leader=label(b,602,0,112,47)
    b.action=button(b,722,11,62,25,"密语",function(self)
        local row=b.row
        if self.target==row and row then R.tell(row) end
        self.target=nil
    end)
    b.action:SetScript("OnMouseDown",function(self) self.target=b.row end)
    b:SetScript("OnEnter",function()
        b.bg:SetColorTexture(rgb("302b24"))
        tooltip(b)
    end)
    b:SetScript("OnLeave",function()
        b.bg:SetColorTexture(rgb(b.color or "191816"))
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    end)
    return b
end
local function comp(row)
    if row.activity.raid then return "" end
    local function stat(role,atlas)
        return "|A:groupfinder-icon-role-micro-"..atlas..":14:14|a"..(row.roles[role] or "?")
    end
    return stat("TANK","tank").." "..stat("HEALER","heal").." "..stat("DAMAGER","dps")
end
-- These controls use Blizzard textures rather than missing CJK font glyphs.
local check="|TInterface\\Buttons\\UI-CheckBox-Check:16:16|t "
local arrow="|A:common-dropdown-a-button:18:18|a"
local function paint(b,row)
    b.row=row
    if not row then
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
        b:Hide()
        return
    end
    b:Show()
    local current=row.pinned
    b.color=current and "332b1e" or row.fresh and "26251d" or "191816"
    b.bg:SetColorTexture(rgb(b.color))
    b.activity:SetText(row.activity.short..(#row.names>1 and " +"..(#row.names-1) or ""))
    b.note:SetText(row.text~="" and row.text or "|cff938c80无招募说明|r")
    b.number:SetText(row.n..(row.activity.max and "/"..row.activity.max or "人"))
    b.composition:SetText(comp(row))
    b.leader:SetText("|cff"..tint(row.class)..(row.leader or "—").."|r")
    local sent=R.contacted(row)
    b.action.caption:SetText(current and "当前队伍" or sent and check.."密语" or "密语")
    b.action.caption:SetTextColor(rgb(current and gold or sent and green or muted))
    b.action:SetEnabled(not current and row.leader~=nil and row.leader~="")
    if GameTooltip:IsOwned(b) then tooltip(b) end
end

local frame=CreateFrame("Frame","RallyCallPanel",UIParent)
R.panel=frame
frame:Hide()
frame:SetFrameStrata("DIALOG")
frame:SetSize(820,604)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
fill(frame,"514637")
local body=box(frame,nil,1,1,818,602,"191816")
local bar=box(body,nil,0,0,818,40,"211f1b")
bar:EnableMouse(true)
bar:RegisterForDrag("LeftButton")
bar:SetScript("OnDragStart",function() frame:StartMoving() end)
bar:SetScript("OnDragStop",function()
    frame:StopMovingOrSizing()
    local x,y=frame:GetCenter()
    R.db.x,R.db.y=x-UIParent:GetWidth()/2,y-UIParent:GetHeight()/2
end)
label(bar,14,0,90,40,"集结号",gold,16)
local status=label(bar,102,0,358,40,"",muted,12)
local auto=button(bar,466,7,102,26,"自动刷新 关",function() R.toggleAuto() end)
local interval=button(bar,574,7,62,26,"",function() R.changeDelay() end)
button(bar,644,7,96,26,"刷新",function() R.request() end)
button(bar,772,7,32,26,"×",function() frame:Hide() end)

local selector=button(body,12,48,196,30,"选择副本",function() R.menu() end)
button(body,210,48,26,30,"×",function() R.select(nil) end)
local field=box(body,nil,246,48,436,30,"100f0e")
local hint=label(field,10,0,408,30,"搜索招募说明（空格分隔多个词）",muted)
local edit=box(field,"EditBox",8,0,416,30)
edit:SetFontObject(GameFontHighlight)
edit:SetAutoFocus(false)
edit:SetMaxLetters(80)
edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
edit:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
edit:SetScript("OnTextChanged",function(self)
    R.query=self:GetText()
    hint:SetShown(R.query=="")
    if R.db then R.draw(true) end
end)
local solo=button(body,692,48,114,30,"",function() R.db.solo=not R.db.solo; R.draw(true) end)
local head=box(body,nil,0,86,818,32,"141311")
label(head,16,0,80,32,"副本",muted)
label(head,100,0,318,32,"招募说明",muted)
local sort=button(head,443,3,102,26,"人数",function() R.bySlots=not R.bySlots; R.draw(true) end)
label(head,606,0,96,32,"队长",muted)
label(head,744,0,60,32,"联系",muted)
local footer=label(body,16,555,780,46,"",muted,12)

local function scroll(parent,x,y,w,h)
    local view=box(parent,"ScrollFrame",x,y,w,h)
    local child=CreateFrame("Frame",nil,view)
    child:SetSize(w,h)
    view:SetScrollChild(child)
    view:EnableMouseWheel(true)
    view:SetScript("OnMouseWheel",function(self,d)
        self:SetVerticalScroll(math.max(0,math.min(self:GetVerticalScrollRange(),self:GetVerticalScroll()-d*48)))
    end)
    return view,child
end
local view,child=scroll(body,4,118,796,432)
local track=box(body,nil,803,118,4,432,"121110")
local thumb=box(track,nil,0,0,4,432,"8b7550")
view:SetScript("OnVerticalScroll",function(self,v)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOP",0,-v*432/child:GetHeight())
end)
local widgets,display={},{}
local function draw(reset)
    local y=reset and 0 or view:GetVerticalScroll()
    local anchor=display[math.floor(y/48)+1]
    local ok,pinned=pcall(R.pin,R.selected,R.rows)
    display=R.visible(R.rows,ok and pinned or nil,R.db,R.query,R.bySlots)
    child:SetHeight(math.max(432,#display*48))
    thumb:SetHeight(432*432/child:GetHeight())
    for i=1,math.max(#display,#widgets) do
        if not widgets[i] then
            local b=rowWidget(child)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",0,-(i-1)*48)
            widgets[i]=b
        end
        paint(widgets[i],display[i])
        if not reset and anchor and display[i] and display[i].key==anchor.key then y=(i-1)*48+y%48 end
    end
    view:SetVerticalScroll(math.min(y,child:GetHeight()-432))
    selector.caption:SetText((R.selected and R.selected.name or "选择副本").." "..arrow)
    sort.caption:SetText(R.bySlots and "空位优先" or "人数")
    solo.caption:SetText((R.db.solo and check or "").."显示单人")
    auto.caption:SetText("自动刷新 "..(R.auto and "开" or "关"))
    interval.caption:SetText(R.db.delay.." 秒")
    local msg=R.selected and ("显示 "..#display.." 条") or "请选择一个副本"
    if R.selected and #display==0 and R.updated then msg=#R.rows>0 and "当前筛选没有匹配的队伍" or "暂无队伍" end
    footer:SetText(msg.."     ·     "..(R.bySlots and "剩余空位优先" or "最新发布优先").."     ·     悬停查看详情")
end
R.draw=draw
function R.status()
    local age=R.updated and ("   "..math.floor(GetTime()-R.updated).." 秒前更新") or ""
    local progress=R.searchStart and (" "..math.floor(GetTime()-R.searchStart).." 秒") or ""
    status:SetText((R.message or "")..progress..age)
end
local menu=box(body,nil,12,80,260,342,"40382a")
menu:SetFrameStrata("FULLSCREEN_DIALOG")
menu:EnableMouse(true)
menu:Hide()
local pick,options=scroll(menu,1,1,258,340)
fill(options,"211f1b")
local choices={}
function R.menu()
    if menu:IsShown() then menu:Hide();return end
    local ok,items=pcall(R.catalog)
    if not ok or #items==0 then R.message="副本目录暂不可用"; R.status();return end
    for _,b in ipairs(choices) do b:Hide() end
    local i,cat=0,nil
    local function choice(title,a)
        i=i+1
        local b=choices[i] or button(options,0,(i-1)*28,258,27,"",function(self) R.select(self.activity) end)
        choices[i]=b
        b.activity=a
        b.caption:SetText(title)
        b.caption:SetTextColor(rgb(a and white or gold))
        b:SetEnabled(a~=nil)
        b:Show()
    end
    for _,a in ipairs(items) do
        if cat~=a.category then cat=a.category;choice(a.raid and "团队副本" or "地下城") end
        choice(a.name,a)
    end
    options:SetHeight(i*28)
    menu:SetHeight(math.min(340,i*28)+2)
    pick:SetHeight(math.min(340,i*28))
    pick:SetVerticalScroll(0)
    menu:Show()
end
function R.dismiss() menu:Hide();edit:ClearFocus() end
function R.clearQuery() edit:SetText(""); R.query="";hint:Show() end
function R.initPanel()
    frame:SetPoint("CENTER",UIParent,"CENTER",R.db.x or 0,R.db.y or 0)
    local mini=CreateFrame("Button","RallyCallMinimap",Minimap)
    mini:SetSize(29,29)
    mini:SetFrameStrata("MEDIUM")
    mini:SetFrameLevel(Minimap:GetFrameLevel()+12)
    mini:SetNormalTexture("Interface/Icons/INV_Misc_Horn_01")
    mini:SetHighlightTexture("Interface/Buttons/ButtonHilight-Square","ADD")
    local function position()
        local r=Minimap:GetWidth()/2+4
        mini:ClearAllPoints()
        mini:SetPoint("CENTER",Minimap,"CENTER",r*math.cos(R.db.angle),r*math.sin(R.db.angle))
    end
    position()
    mini:RegisterForDrag("LeftButton")
    mini:SetScript("OnDragStart",function()
        mini:SetScript("OnUpdate",function()
            local x,y=GetCursorPosition()
            local cx,cy=Minimap:GetCenter()
            local scale=Minimap:GetEffectiveScale()
            R.db.angle=math.atan2(y/scale-cy,x/scale-cx)
            position()
        end)
    end)
    mini:SetScript("OnDragStop",function() mini:SetScript("OnUpdate",nil) end)
    mini:SetScript("OnClick",RallyCall_Toggle)
    mini:SetScript("OnEnter",function()
        GameTooltip:SetOwner(mini,"ANCHOR_LEFT")
        GameTooltip:SetText("集结号 · RallyCall")
        GameTooltip:AddLine("点击找队伍，拖动调整位置")
        GameTooltip:Show()
    end)
    mini:SetScript("OnLeave",function() GameTooltip:Hide() end)
    table.insert(UISpecialFrames,"RallyCallPanel")
end
