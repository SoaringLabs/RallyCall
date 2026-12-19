-- The browser owns its own selection. Never write R.selected from this dialog.
local _,R=...
local DS,api,clean=R.DS,C_LFGList,R.clean
local limit=Constants and Constants.LFGConstsExposed and Constants.LFGConstsExposed.GROUP_FINDER_MAX_ACTIVITY_CAPACITY or 16
local roles={"TANK","HEALER","DAMAGER"}
local labels={"坦克","治疗","输出"}
local ui,form,draft,pending,lease,confirm
local paint,submit,selectCategory,validate
local function grouped() return IsInGroup(LE_PARTY_CATEGORY_HOME) end
local function allowed()
    return not grouped() or (UnitIsGroupLeader and UnitIsGroupLeader("player",LE_PARTY_CATEGORY_HOME)==true)
end
local function active() return clean(api.HasActiveEntryInfo()) end
local function say(text)
    R.message=text
    if R.panel:IsShown() then R.status() end
    if form then ui.status:SetText(text) end
end
local function call(fn,...)
    local ok,value=pcall(fn,...)
    return ok and clean(value) or nil
end

-- The secure comment field is the submission source. Preserve its parent,
-- anchors and scripts. Never copy a Lua string into the protected edit box.
local inputPadX,inputPadY=8,6
local inputInset,scrollbarSpace=5,18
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
    c.EditBox:SetTextInsets(unpack(old.insets))
    c.EditBox:SetWidth(old.boxWidth)
    local hint=c.EditBox.Instructions
    hint:ClearAllPoints()
    hint:SetWidth(old.hintWidth)
    for _,point in ipairs(old.hintPoints) do hint:SetPoint(unpack(point)) end
    if old.inputFont then c.EditBox:SetFont(unpack(old.inputFont)) end
    if old.hintFont then c.EditBox.Instructions:SetFont(unpack(old.hintFont)) end
    c.EditBox.Instructions:SetText(old.hint)
    c:SetShown(old.shown)
    -- Only undo edits made during our lease. Blizzard may already have loaded
    -- a new listing or reclaimed the field when its own window opened.
    local frame=LFGListingFrame
    if old.typed and frame.dirty and not frame:IsVisible() then
        local listed=active()
        if listed~=nil then
            local restored=pcall(listed and api.CopyActiveEntryInfoToCreationFields or api.ClearCreationTextFields)
            if restored and not old.dirty then frame:SetDirty(false) end
        end
    end
end
local function acquire(edit)
    if not LFGListingFrame then C_AddOns.LoadAddOn("Blizzard_GroupFinder_VanillaStyle") end
    local frame=LFGListingFrame
    local c=frame and frame.ActivityView and frame.ActivityView.Comment
    if not c or frame:IsVisible() then return false end
    -- Do not discard an unfinished draft in Blizzard's own window.
    if frame.dirty and (edit or clean(c.EditBox:GetText())~="") then
        return false,"请先在官方组队窗口处理未发布的说明"
    end
    if not ui.watched then
        frame:HookScript("OnShow",function() if lease then R.closeRecruit() end end)
        c.EditBox:HookScript("OnTextChanged",function(box,userInput)
            if not lease or lease.comment.EditBox~=box then return end
            if userInput then lease.typed=true end
            if form and form.auto and not pending then
                validate(form)
            end
        end)
        ui.watched=true
    end
    local box=c.EditBox
    local hint=box.Instructions
    local hintPoints={}
    for i=1,hint:GetNumPoints() do hintPoints[i]={hint:GetPoint(i)} end
    lease={dirty=frame.dirty,insets={box:GetTextInsets()},hintPoints=hintPoints,comment=c,parent=c:GetParent(),strata=c:GetFrameStrata(),w=c:GetWidth(),h=c:GetHeight(),level=c:GetFrameLevel(),
        boxWidth=box:GetWidth(),hintWidth=hint:GetWidth(),
        enabled=box:IsEnabled(),hint=box.Instructions:GetText(),shown=c:IsShown(),points={}}
    local inputFace,inputSize,inputFlags=box:GetFont()
    if inputFace and inputSize then
        lease.inputFont={inputFace,inputSize,inputFlags}
        box:SetFont(inputFace,DS.type.meta.size,"")
    end
    local face,size,flags=box.Instructions:GetFont()
    if face and size then
        lease.hintFont={face,size,flags}
        box.Instructions:SetFont(face,DS.type.meta.size,"")
    end
    for i=1,c:GetNumPoints() do lease.points[i]={c:GetPoint(i)} end
    box:SetTextInsets(inputPadX,inputPadX,inputPadY,inputPadY)
    hint:ClearAllPoints()
    hint:SetPoint("TOPLEFT",box,"TOPLEFT",inputPadX,-inputPadY)
    c:ClearAllPoints()
    c:SetParent(ui.input)
    c:SetFrameStrata(ui.input:GetFrameStrata())
    c:SetFrameLevel(ui.input:GetFrameLevel()+1)
    c:SetPoint("TOPLEFT",ui.input,"TOPLEFT",inputInset,-inputInset)
    c:SetPoint("BOTTOMRIGHT",ui.input,"BOTTOMRIGHT",-inputInset,inputInset)
    -- Blizzard sets both widths only on load. Keep its scrollbar gutter when reparenting.
    local boxWidth=ui.input:GetWidth()-2*inputInset-scrollbarSpace
    box:SetWidth(boxWidth)
    hint:SetWidth(boxWidth-2*inputPadX)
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
    ui={rows={},roles={},cats={}}
    local shade=DS.createSurface(R.panel,{bg="bgShadow"})
    ui.shade=shade
    shade:Hide()
    shade:SetAllPoints(R.panel)
    DS.raiseOverlay(shade)
    shade:EnableMouse(true)
    shade:EnableMouseWheel(true)
    local f=DS.createSurface(shade,{w=712,h=392,bg="bgFrame",border="borderFrame",corners=true})
    ui.dialog=f
    ui.blocker=CreateFrame("Frame",nil,shade)
    ui.blocker:SetAllPoints(shade)
    ui.blocker:SetFrameLevel(f:GetFrameLevel()+20)
    ui.blocker:EnableMouse(true)
    ui.blocker:EnableMouseWheel(true)
    ui.blocker:Hide()
    local header=DS.createSurface(f,{x=1,y=1,w=710,h=38,bg="bgTitlebar"})
    DS.addDivider(header,"HORIZONTAL",{color="borderSubtle"})
    ui.title=DS.createText(header,{x=14,y=0,w=600,h=38,style="title",color="accentBright"})
    DS.createButton(header,{x=674,y=7,w=DS.size.controlSm,h=DS.size.controlSm,
        variant="ghost",icon="xRegular",iconSize=14,iconOnly=true,onClick=dismiss})
    local nav=DS.createSurface(f,{x=1,y=39,w=710,h=38,bg="bgToolbar"})
    DS.addDivider(nav,"HORIZONTAL",{color="borderSubtle"})
    for i,cat in ipairs(R.categories) do
        ui.cats[i]=DS.createButton(nav,{x=12+(i-1)*106,y=3,w=100,h=32,
            variant="ghost",underline=true,label=cat.name,textStyle="body",
            onClick=function() if form.cat~=cat.id then selectCategory(cat.id) end end})
    end
    text(f,14,88,68,24,"选择活动")
    ui.count=DS.createText(f,{x=82,y=88,w=230,h=24,style="meta"})
    ui.clear=button(f,350,88,52,24,"清空",function() form.ids={};paint() end,"ghost")
    ui.list=DS.createScrollArea(f,{x=14,y=120,w=388,h=212,step=36})
    DS.createSurface(f,{x=411,y=77,w=1,h=268,bg="borderFrame"})
    ui.roleTitle=text(f,424,88,274,24,"")
    for i,key in ipairs(roles) do
        local b=button(f,424+(i-1)*94,120,86,32,labels[i],function()
            if form.group then form.roles={[key]=true}
            else form.roles[key]=not form.roles[key] end
            paint()
        end)
        local icon=b:CreateTexture(nil,"ARTWORK")
        icon:SetAtlas(DS.media.roleAtlas[key],false)
        icon:SetSize(18,18)
        icon:SetPoint("LEFT",8,0)
        b.tick=DS.createIcon(b,"check",{point="RIGHT",size=12,ox=-6,color="accentBright"})
        ui.roles[i]=b
    end
    ui.noteTitle=text(f,424,169,274,24,"招募说明")
    ui.input=DS.createSurface(f,{x=424,y=201,w=274,h=131,bg="bgInput",border="borderControl"})
    ui.note=text(ui.input,7,4,260,123,"","textPrimary")
    local footer=DS.createSurface(f,{x=1,y=345,w=710,h=46,bg="bgFooter"})
    DS.createSurface(footer,{x=0,y=0,w=710,h=1,bg="borderSubtle"})
    ui.remove=button(footer,13,11,98,DS.size.controlSm,"取消招募",function()
        if confirm and GetTime()<confirm then submit(true);return end
        confirm=GetTime()+3
        local deadline=confirm
        paint()
        C_Timer.After(3,function()
            if confirm==deadline then confirm=nil;paint() end
        end)
    end)
    ui.status=text(footer,119,5,378,36,"","textSecondary")
    button(footer,509,11,80,DS.size.controlSm,"关闭",dismiss)
    ui.save=button(footer,597,11,100,DS.size.controlSm,"发布招募",function() submit(false) end,"primary")
end

-- Update only the footer while typing in Blizzard's native comment field.
validate=function(d)
    local reason
    if d.readonly then reason="仅队长可以管理招募"
    elseif #d.selection==0 then reason="请至少选择一项活动"
    elseif d.full then reason="部分活动人数已满"
    elseif #d.selection>limit then reason="超出活动上限"
    elseif d.auto then
        if not d.auth then
            reason="该分类需要账号验证"
        else
            local note=clean(lease.comment.EditBox:GetText())
            if not note or not note:find("%S") then reason="请填写招募说明" end
        end
    end
    d.valid=not reason and not pending
    ui.save:SetControlEnabled(d.valid)
    ui.status:SetText(reason or d.failure or "")
end

paint=function()
    local d=form
    local writable=not d.readonly and not pending
    d.full=false
    d.selection={}
    local n=GetNumGroupMembers(LE_PARTY_CATEGORY_HOME)
    for _,a in ipairs(d.items) do
        if d.ids[a.id] then
            table.insert(d.selection,a.id)
            if a.max and a.max<=n then d.full=true end
        end
    end
    local caption=d.readonly and "查看招募" or d.edit and "管理招募" or "创建队伍"
    ui.title:SetText(caption..(d.group and ("    队伍人数 "..n) or ""))
    for i,c in ipairs(R.categories) do
        ui.cats[i]:SetState(c.id==d.cat and "active" or "default")
        ui.cats[i]:SetControlEnabled(writable)
    end
    ui.count:SetText("已选 "..#d.selection.." / "..#d.items)
    local canChoose=writable and not d.auto
    ui.clear:SetShown(canChoose and #d.selection>0)
    ui.list:SetContentHeight(math.max(0,math.ceil(#d.items/2)*36-4))
    for i=1,math.max(#d.items,#ui.rows) do
        local a=d.items[i]
        local b=ui.rows[i]
        if not b then
            b=DS.createButton(ui.list.child,{x=((i-1)%2)*196,y=math.floor((i-1)/2)*36,
                w=192,h=32,align="LEFT",padLeft=30,padRight=5,
                onClick=function()
                    local id=form.items[i].id
                    if form.ids[id] then form.ids[id]=nil
                    elseif #form.selection<limit then form.ids[id]=true
                    else say("最多选择 "..limit.." 项活动");return end
                    paint()
                end})
            b.caption:SetWordWrap(true)
            b.levelLabel=DS.createText(b,{x=b:GetWidth()-6-DS.size.levelRange,y=0,w=DS.size.levelRange,h=32,style="caption",align="RIGHT"})
            local check=DS.createSurface(b,{x=8,y=9,w=14,h=14,bg="bgInput",border="borderControlHover"})
            b.tick=DS.createIcon(check,"check",{point="CENTER",size=12,color="accentBright"})
            ui.rows[i]=b
        end
        b:SetShown(a~=nil)
        if a then
            local level=R.activityLevelLabel(a)
            b.levelLabel:SetText(level)
            DS.setTextColor(b.levelLabel,d.ids[a.id] and "accent" or "textMuted")
            local reserve=level~="" and math.ceil(b.levelLabel:GetUnboundedStringWidth())+5 or 0
            b.caption:SetWidth(b:GetWidth()-30-6-reserve)
            b:SetLabel(a.name)
            b.tick:SetShown(d.ids[a.id]==true)
            b:SetState(d.ids[a.id] and "active" or "default")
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
        box.Instructions:SetText(not d.auth and "填写说明需要账号验证" or d.auto and "请填写招募说明" or "填写招募说明（选填）")
    end
    ui.note:SetShown(d.readonly)
    ui.remove:SetShown(d.edit and not d.readonly)
    ui.remove:SetControlEnabled(writable)
    ui.remove:SetLabel(confirm and DS.colorize("确认取消","danger") or "取消招募")
    ui.save:SetShown(not d.readonly)
    ui.save:SetLabel(pending and "提交中" or d.edit and "更新招募" or "发布招募")
    validate(d)
end

selectCategory=function(id)
    local d=form
    if d.cat~=id then d.ids={} end
    d.cat,d.items=id,{}
    ui.list:ScrollTo(0)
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
    if not R.recruitButton or not R.panel:IsShown() then return end
    R.recruitButton:SetRecruitState(active(), allowed(), pending ~= nil)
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
    d.failure=nil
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

local savedMessage
local function finish(request,ok)
    if request~=pending then return end
    if request.submitting then request.signal=ok;return end
    pending=nil
    entry()
    if not ok then
        local reason=request.failure or "未确认操作成功，请核对当前挂牌"
        if form then form.failure=reason;paint() end
        say(reason)
        return
    end
    if not request.edit then draft=nil end
    dismiss()
    savedMessage=nil
    if request.remove then say("已取消招募");return end
    savedMessage=request.roleFailed and "招募已保存，职责未更新" or "招募已保存"
    say(savedMessage)
end

submit=function(remove)
    local d=form
    if not d or pending or d.readonly or not allowed() or active()~=d.edit or grouped()~=d.group
        or InCombatLockdown() then return end
    local current=d.edit and call(api.GetActiveEntryInfo)
    if d.edit and (not current or not sameActivities(d.original,clean(current.activityIDs))) then say("挂牌已变化，请重新打开");return end
    d.failure=nil
    local data
    if not remove then
        paint()
        if not d.valid then return end
        data={activityIDs=d.selection,newPlayerFriendly=current and clean(current.newPlayerFriendly) or false,
            voiceMode=current and clean(current.voiceMode) or nil}
        if not d.edit then data.generalPlaystyle=Enum.LFGEntryGeneralPlaystyle.FunSerious end
    end
    confirm=nil
    local request={edit=d.edit,remove=remove,ids=d.selection,submitting=true}
    pending=request
    entry()
    local ok,result
    if remove then ok,result=pcall(api.RemoveListing)
    else ok,result=pcall(d.edit and api.UpdateListing or api.CreateListing,data) end
    if request.signal==false or not ok or clean(result)==false or (not remove and clean(result)~=true) then
        if not d.edit and not request.failure then
            request.failure=not ok and "创建接口调用出错，请检查游戏报错" or "游戏未接受创建请求，请检查系统提示"
        end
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

function R.trimRecruit()
    if draft and not form and not pending then
        draft.catalog,draft.items,draft.selection=nil,nil,nil
    end
end

function R.recruitEvent(event)
    if not R.panel:IsShown() and not pending and not savedMessage and not form then return end
    if event=="PLAYER_REGEN_DISABLED" then R.closeRecruit();return end
    if event=="LFG_LIST_ENTRY_EXPIRED_TIMEOUT" or event=="LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS" then
        if active()~=false or (pending and not pending.edit) then return end
        local reason=event=="LFG_LIST_ENTRY_EXPIRED_TIMEOUT" and "招募已过期，请重新发布" or "队伍人数超出上限，招募已失效"
        savedMessage=nil
        if pending then
            pending.failure=reason
            finish(pending,false)
        end
        if form and form.edit then R.closeRecruit() end
        entry()
        say(reason)
        return
    end
    if event=="LFG_LIST_ENTRY_CREATION_FAILED" then
        if pending then
            if not pending.edit then pending.failure="游戏返回创建失败，请检查系统提示" end
            finish(pending,false)
        end
        return
    end
    if event~="SHOW" and event~="GROUP_ROSTER_UPDATE" and event~="PARTY_LEADER_CHANGED"
        and event~="LFG_LIST_ACTIVE_ENTRY_UPDATE" and event~="PLAYER_ROLES_ASSIGNED" then return end
    entry()
    if event=="LFG_LIST_ACTIVE_ENTRY_UPDATE" then
        -- The client can report removal before it sends the expiry reason.
        if savedMessage and active()==false then
            if R.message==savedMessage then say("招募已结束") end
            savedMessage=nil
        end
        if pending then
            if pending.remove then
                if active()==false then finish(pending,true) end
            else
                local current=call(api.GetActiveEntryInfo)
                if current and active()==true and sameActivities(pending.ids,clean(current.activityIDs)) then
                    finish(pending,true)
                end
            end
            return
        elseif form and (form.edit or active()==true) then
            R.closeRecruit()
        end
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
