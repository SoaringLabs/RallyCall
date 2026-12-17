-- The browser owns its own selection. Never write R.selected from this dialog.
local _,R=...
local DS,api,clean=R.DS,C_LFGList,R.clean
local limit=Constants and Constants.LFGConstsExposed and Constants.LFGConstsExposed.GROUP_FINDER_MAX_ACTIVITY_CAPACITY or 16
local roles={"TANK","HEALER","DAMAGER"}
local labels={"坦克","治疗","输出"}
local ui,form,draft,pending,lease,confirm
local paint,submit,selectCategory
local function grouped() return IsInGroup(LE_PARTY_CATEGORY_HOME) end
local function allowed()
    return not grouped() or (UnitIsGroupLeader and UnitIsGroupLeader("player",LE_PARTY_CATEGORY_HOME)==true)
end
local function active() return clean(api.HasActiveEntryInfo()) end
local function say(text)
    R.message=text
    R.status()
    if form then ui.status:SetText(text) end
end
local function call(fn,...)
    local ok,value=pcall(fn,...)
    return ok and clean(value) or nil
end

-- The secure comment field is the submission source. Preserve its parent,
-- anchors and scripts. Never copy a Lua string into the protected edit box.
local function release()
    if not lease then return end
    local old=lease
    lease=nil
    local c=old.comment
    c.EditBox:ClearFocus()
    c:ClearAllPoints()
    c:SetParent(old.parent)
    c:SetSize(old.w,old.h)
    for _,point in ipairs(old.points) do c:SetPoint(unpack(point)) end
    c:SetFrameStrata(old.strata)
    c:SetFrameLevel(old.level)
    c.EditBox:SetEnabled(old.enabled)
    c.EditBox.Instructions:SetText(old.hint)
    c:SetShown(old.shown)
end
local function acquire(edit)
    if not LFGListingFrame then C_AddOns.LoadAddOn("Blizzard_GroupFinder_VanillaStyle") end
    local frame=LFGListingFrame
    local c=frame and frame.ActivityView and frame.ActivityView.Comment
    if not c or frame:IsVisible() then return false end
    -- Do not discard an unfinished draft in Blizzard's own window.
    if not edit and frame.dirty and clean(c.EditBox:GetText())~="" then
        return false,"请先在官方组队窗口处理未发布的说明"
    end
    if not ui.watched then
        frame:HookScript("OnShow",function() if lease then R.closeRecruit() end end)
        ui.watched=true
    end
    local box=c.EditBox
    lease={comment=c,parent=c:GetParent(),strata=c:GetFrameStrata(),w=c:GetWidth(),h=c:GetHeight(),level=c:GetFrameLevel(),
        enabled=box:IsEnabled(),hint=box.Instructions:GetText(),shown=c:IsShown(),points={}}
    for i=1,c:GetNumPoints() do lease.points[i]={c:GetPoint(i)} end
    c:ClearAllPoints()
    c:SetParent(ui.input)
    c:SetFrameStrata(ui.input:GetFrameStrata())
    c:SetFrameLevel(ui.input:GetFrameLevel()+1)
    c:SetPoint("TOPLEFT",ui.input,"TOPLEFT",5,-5)
    c:SetPoint("BOTTOMRIGHT",ui.input,"BOTTOMRIGHT",-5,5)
    c:Show()
    if edit then api.CopyActiveEntryInfoToCreationFields() else api.ClearCreationTextFields() end
    return true
end
-- Forced closes (combat, panel hide, native UI takeover) release immediately.
function R.closeRecruit()
    if not ui then return end
    form,confirm=nil,nil
    ui.shade:SetScript("OnUpdate",nil)
    ui.shade:Hide()
    release()
end

local function position(alpha)
    ui.shade:SetAlpha(alpha)
    ui.dialog:SetPoint("CENTER",ui.shade,"CENTER",0,-6*(1-alpha))
end

local function transition(goal)
    local start=ui.shade:GetAlpha()
    local elapsed=0
    local duration=DS.motion.panel*math.abs(goal-start)
    if duration==0 then
        if goal==0 then R.closeRecruit() end
        return
    end
    ui.shade:SetScript("OnUpdate",function(self,dt)
        elapsed=elapsed+dt
        local left=math.max(0,1-elapsed/duration)
        position(goal+(start-goal)*left*left)
        if left==0 then
            self:SetScript("OnUpdate",nil)
            if goal==0 then R.closeRecruit() end
        end
    end)
end

local function dismiss()
    if not form then return end
    form,confirm=nil,nil
    if lease then lease.comment.EditBox:ClearFocus() end
    ui.blocker:Show()
    transition(0)
end

local function button(parent,x,y,w,h,label,click,variant)
    return DS.createButton(parent,{x=x,y=y,w=w,h=h,label=label,onClick=click,variant=variant})
end
local function text(parent,x,y,w,h,label,color)
    return DS.createText(parent,{x=x,y=y,w=w,h=h,text=label,color=color or "accent",wrap=true})
end
local function build()
    ui={rows={},roles={},tags={}}
    local shade=DS.createSurface(R.panel,{bg="bgShadow"})
    ui.shade=shade
    shade:Hide()
    shade:SetAllPoints(R.panel)
    -- The browser and its nested rows share DIALOG. Raise the entire modal tree.
    shade:SetFrameStrata("FULLSCREEN_DIALOG")
    shade:EnableMouse(true)
    shade:EnableMouseWheel(true)
    local f=DS.createSurface(shade,{w=660,h=434,bg="bgFrame",border="borderFocus",corners=true})
    ui.dialog=f
    ui.blocker=CreateFrame("Frame",nil,shade)
    ui.blocker:SetAllPoints(shade)
    ui.blocker:SetFrameLevel(f:GetFrameLevel()+20)
    ui.blocker:EnableMouse(true)
    ui.blocker:EnableMouseWheel(true)
    ui.blocker:Hide()
    local header=DS.createSurface(f,{x=1,y=1,w=658,h=36,bg="bgTitlebar"})
    ui.title=text(header,14,0,520,36,"","accentBright")
    button(header,624,4,28,28,"×",dismiss,"ghost")
    local categories={}
    for i,cat in ipairs(R.categories) do categories[i]=cat.name end
    ui.cats=DS.createSlidingSegments(f,{
        x=12,y=49,h=DS.size.controlSm,widths={58,70,82,46,56},
        labels=categories,neutralFirst=false,
        onSelect=function(index) selectCategory(R.categories[index].id) end,
    })
    ui.count=text(f,14,77,176,24,"","textSecondary")
    ui.clear=button(f,264,77,62,24,"清空",function() form.ids={};paint() end,"ghost")
    ui.list=DS.createScrollArea(f,{x=12,y=104,w=308,h=280,step=28})
    DS.createSurface(f,{x=338,y=48,w=1,h=335,bg="borderFrame"})
    ui.summary=text(f,350,46,298,24,"")
    ui.chips=DS.createScrollArea(f,{x=350,y=72,w=288,h=84,step=28})
    ui.empty=text(ui.chips.child,0,0,280,26,"从左侧选择活动","textMuted")
    for i=1,limit do
        ui.tags[i]=button(ui.chips.child,((i-1)%2)*144,math.floor((i-1)/2)*28,141,25,"",function()
            form.ids[form.selection[i]]=nil
            paint()
        end)
    end
    ui.roleTitle=text(f,350,162,298,24,"")
    for i,key in ipairs(roles) do
        local b=button(f,350+(i-1)*101,189,96,31,labels[i],function()
            if form.group then form.roles={[key]=true}
            else form.roles[key]=not form.roles[key] end
            paint()
        end)
        local icon=b:CreateTexture(nil,"ARTWORK")
        icon:SetAtlas(DS.media.roleAtlas[key],false)
        icon:SetSize(19,19)
        icon:SetPoint("LEFT",8,0)
        b.tick=DS.createIcon(b,"check",{point="RIGHT",ox=-8,color="accentBright"})
        ui.roles[i]=b
    end
    ui.noteTitle=text(f,350,226,298,24,"招募说明")
    ui.input=DS.createSurface(f,{x=350,y=252,w=298,h=131,bg="bgInput",border="borderControl"})
    ui.note=text(ui.input,7,4,284,123,"","textPrimary")
    ui.remove=button(f,12,394,98,29,"取消招募",function()
        if confirm and GetTime()<confirm then submit(true);return end
        confirm=GetTime()+3
        local deadline=confirm
        paint()
        C_Timer.After(3,function()
            if confirm==deadline then confirm=nil;paint() end
        end)
    end)
    ui.status=text(f,118,391,344,35,"","textSecondary")
    button(f,472,394,68,29,"关闭",dismiss)
    ui.save=button(f,548,394,100,29,"发布招募",function() submit(false) end,"primary")
end

paint=function()
    local d=form
    local writable=not d.readonly and not pending
    local names,full={},false
    d.selection={}
    local n=GetNumGroupMembers(LE_PARTY_CATEGORY_HOME)
    for _,a in ipairs(d.items) do
        if d.ids[a.id] then
            table.insert(d.selection,a.id)
            table.insert(names,a.name)
            if a.max and a.max<=n then full=true end
        end
    end
    local caption=d.readonly and "查看招募" or d.edit and "管理招募" or "创建队伍"
    ui.title:SetText(caption..(d.group and ("    队伍人数 "..n) or ""))
    ui.cats:SetControlEnabled(writable)
    for i,c in ipairs(R.categories) do
        if c.id==d.cat then
            ui.cats:Select(i,not ui.shade:IsShown())
            ui.summary:SetText("已选活动 · "..c.name)
        end
    end
    ui.count:SetText("已选 "..#names.." 项    共 "..#d.items.." 项")
    local canChoose=writable and not d.auto
    ui.clear:SetShown(canChoose and #names>0)
    ui.list:SetContentHeight(#d.items*28)
    for i=1,math.max(#d.items,#ui.rows) do
        local a=d.items[i]
        local b=ui.rows[i]
        if not b then
            b=DS.createButton(ui.list.child,{x=0,y=(i-1)*28,w=308,h=27,align="LEFT",padLeft=30,
                onClick=function()
                    local id=form.items[i].id
                    if form.ids[id] then form.ids[id]=nil
                    elseif #form.selection<limit then form.ids[id]=true
                    else say("最多选择 "..limit.." 项活动");return end
                    paint()
                end})
            b.tick=DS.createIcon(b,"check",{point="LEFT",ox=9,color="accentBright"})
            ui.rows[i]=b
        end
        b:SetShown(a~=nil)
        if a then
            b:SetLabel(a.name)
            b.tick:SetShown(d.ids[a.id]==true)
            b:SetState(d.ids[a.id] and "active" or "default")
            b:SetControlEnabled(canChoose)
        end
    end
    ui.empty:SetShown(#names==0)
    ui.chips:SetContentHeight(math.ceil(#names/2)*28)
    ui.chips:ScrollTo(ui.chips:GetScroll())
    for i,b in ipairs(ui.tags) do
        b:SetShown(names[i]~=nil)
        if names[i] then
            b:SetLabel(names[i]..(canChoose and "  ×" or ""))
            b:SetControlEnabled(canChoose)
        end
    end
    ui.roleTitle:SetText(d.group and "我的职责 · 单选" or "我的职责 · 可多选")
    for i,k in ipairs(roles) do
        local b=ui.roles[i]
        b.tick:SetShown(d.roles[k]==true)
        b:SetState(d.roles[k] and "active" or "default")
        b:SetControlEnabled(writable)
    end
    if lease then
        local box=lease.comment.EditBox
        box:SetEnabled(writable and d.auth)
        box.Instructions:SetText(not d.auth and "该分类需要账号验证" or d.auto and "请填写招募说明" or "填写招募说明（选填）")
    end
    ui.note:SetShown(d.readonly)
    ui.remove:SetShown(d.edit and not d.readonly)
    ui.remove:SetControlEnabled(writable)
    ui.remove:SetLabel(confirm and DS.colorize("确认取消","danger") or "取消招募")
    ui.save:SetShown(not d.readonly)
    ui.save:SetLabel(pending and "提交中" or d.edit and "更新招募" or "发布招募")
    d.valid=not full and #names>0 and #names<=limit
    ui.save:SetControlEnabled(writable and d.valid)
    ui.status:SetText(d.readonly and "仅队长可以管理招募" or full and "部分活动人数已满" or
        #names>limit and "超出活动上限" or "")
end

selectCategory=function(id)
    local d=form
    if d.cat~=id then d.ids={} end
    d.cat,d.items=id,{}
    ui.list:ScrollTo(0)
    ui.chips:ScrollTo(0)
    local info=call(api.GetLfgCategoryInfo,id)
    d.auto=info and info.autoChooseActivity
    d.auth=not d.readonly and call(api.IsPlayerAuthenticatedForLFG,id)==true
    for _,a in ipairs(d.catalog) do
        if a.category==id and (not d.readonly or d.ids[a.id]) then
            table.insert(d.items,a)
            if d.auto and not d.readonly then d.ids[a.id]=true end
        end
    end
    paint()
end

local function entry()
    local listed=active()
    local enabled=allowed()
    R.recruitButton:SetLabel(listed and (enabled and "管理招募" or "查看招募") or "创建队伍")
    R.recruitButton:SetControlEnabled(not pending and listed~=nil and (enabled or listed))
end

function R.openRecruit()
    local edit=active()
    if form or pending or edit==nil or (not edit and not allowed()) then return end
    if InCombatLockdown() then say("战斗中无法打开招募");return end
    local current=edit and call(api.GetActiveEntryInfo)
    local ids=current and clean(current.activityIDs)
    if edit and (not ids or not clean(ids[1])) then say("暂时无法读取挂牌");return end
    R.dismiss()
    if not ui then build() end
    local start=ui.shade:IsShown() and ui.shade:GetAlpha() or 0
    if ui.shade:IsShown() then R.closeRecruit() end
    local d=not edit and draft or {ids={},roles={}}
    local catalog=call(R.catalog)
    if not catalog then ui.shade:Hide();say("活动目录暂不可用");return end
    d.catalog=catalog
    d.edit,d.readonly=edit,not allowed()
    if edit then
        d.original=ids
        local known={}
        for _,a in ipairs(d.catalog) do known[a.id]=a end
        for _,id in ipairs(ids) do
            local a=known[clean(id)]
            if not a or (d.cat and a.category~=d.cat) then
                ui.shade:Hide();say("请在官方面板管理此挂牌");return
            end
            d.cat,d.ids[id]=a.category,true
        end
        ui.note:SetText(R.displayComment(current.comment) or "说明暂不可读")
        local r=C_LFGListRoles and call(C_LFGListRoles.GetRoles)
        if r then d.roles={TANK=r.tank,HEALER=r.healer,DAMAGER=r.dps} end
    elseif not draft and R.selected then
        d.cat=R.selected.category
        d.ids[R.selected.id]=true
    end
    if grouped() and (d~=draft or not d.group) then
        local role=clean(UnitGroupRolesAssigned("player"))
        d.roles=role and {[role]=true} or {}
    elseif d.group and not grouped() then d.roles={} end
    d.group=grouped()
    form=d
    if not d.readonly then
        local ok,ready,reason=pcall(acquire,edit)
        if not ok or not ready then
            R.closeRecruit();say(reason or "原生说明框不可用，请关闭官方组队窗口后重试");return
        end
    end
    if not edit then draft=d end
    selectCategory(d.cat or 2)
    ui.blocker:Hide()
    position(start)
    ui.shade:Show()
    transition(1)
end

local function sameActivities(expected,actual)
    if not actual or #expected~=#actual then return false end
    local set={}
    for _,id in ipairs(expected) do set[id]=true end
    for _,id in ipairs(actual) do if not set[clean(id)] then return false end end
    return true
end

local function finish(request,ok)
    if request~=pending then return end
    if request.submitting then request.signal=ok;return end
    pending=nil
    entry()
    if not ok then
        if form then paint() end
        say("未确认操作成功，请核对当前挂牌")
        return
    end
    if not request.edit then draft=nil end
    dismiss()
    say(request.roleFailed and "招募已保存，职责未更新" or request.remove and "已取消招募" or "招募已保存")
end

submit=function(remove)
    local d=form
    if not d or pending or d.readonly or not allowed() or active()~=d.edit or grouped()~=d.group
        or InCombatLockdown() then return end
    local current=d.edit and call(api.GetActiveEntryInfo)
    if d.edit and (not current or not sameActivities(d.original,clean(current.activityIDs))) then say("挂牌已变化，请重新打开");return end
    local data
    if not remove then
        paint()
        if not d.valid then return end
        local note=clean(lease.comment.EditBox:GetText())
        if d.auto and (not note or note=="") then say("请填写招募说明");return end
        data={activityIDs=d.selection,newPlayerFriendly=current and clean(current.newPlayerFriendly) or false,
            voiceMode=current and clean(current.voiceMode) or nil}
    end
    confirm=nil
    local request={edit=d.edit,remove=remove,ids=d.selection,submitting=true}
    pending=request
    entry()
    local ok,result
    if remove then ok,result=pcall(api.RemoveListing)
    else ok,result=pcall(d.edit and api.UpdateListing or api.CreateListing,data) end
    if request.signal==false or not ok or clean(result)==false or (not remove and clean(result)~=true) then
        request.submitting=false
        finish(request,false);return
    end
    if not remove then
        if d.group then
            for _,k in ipairs(roles) do
                if d.roles[k] and UnitGroupRolesAssigned("player")~=k then
                    local changed,value=pcall(UnitSetRole,"player",k)
                    request.roleFailed=not changed or value==false
                end
            end
        else
            request.roleFailed=not call(C_LFGListRoles and C_LFGListRoles.SetRoles,{tank=not not d.roles.TANK,
                healer=not not d.roles.HEALER,dps=not not d.roles.DAMAGER})
        end
    end
    request.submitting=false
    if request.signal~=nil then finish(request,request.signal);return end
    if form then paint() end
    C_Timer.After(15,function() if pending==request then finish(request,false) end end)
end

function R.recruitEvent(event)
    if event=="PLAYER_REGEN_DISABLED" then R.closeRecruit();return end
    if event=="LFG_LIST_ENTRY_CREATION_FAILED" then
        if pending then finish(pending,false) end
        return
    end
    if event~="SHOW" and event~="GROUP_ROSTER_UPDATE" and event~="PARTY_LEADER_CHANGED"
        and event~="LFG_LIST_ACTIVE_ENTRY_UPDATE" and event~="PLAYER_ROLES_ASSIGNED" then return end
    entry()
    if event=="LFG_LIST_ACTIVE_ENTRY_UPDATE" then
        if pending then
            if pending.remove then
                if active()==false then finish(pending,true) end
            else
                local current=call(api.GetActiveEntryInfo)
                if current and sameActivities(pending.ids,clean(current.activityIDs)) then finish(pending,true) end
            end
            return
        elseif form then R.closeRecruit() end
    end
    if form then
        if form.readonly~=(not allowed()) or form.group~=grouped() or form.edit~=active() then
            R.closeRecruit()
        else
            if form.group and event=="PLAYER_ROLES_ASSIGNED" then
                local role=clean(UnitGroupRolesAssigned("player"))
                form.roles=role and {[role]=true} or {}
            end
            paint()
        end
    end
end
