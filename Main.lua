local addon,R=...
BINDING_HEADER_RALLYCALL="集结号"
BINDING_NAME_RALLYCALL_TOGGLE="打开或关闭集结号"
R.rows={}
local contacted={}
local pending,dirty,queued
local SEARCH_TIMEOUT=30
local whisperTarget
local epoch=0
local frame=R.panel
local function message(s)
    R.message=s
    R.status()
end
function RallyCall_Toggle()
    if R.db then frame:SetShown(not frame:IsShown()) end
end
SLASH_RALLYCALL1="/rally"
SlashCmdList.RALLYCALL=RallyCall_Toggle

function R.contacted(row)
    return row.leader and contacted[row.key]==row.leader
end
local invited, cooldown={},{}
function R.inviteState(row)
    local remaining=(cooldown[row.leader] or 0)-GetTime()
    return invited[row.key]==row.leader and row.leader~=nil, math.max(0,math.ceil(remaining))
end

function R.invite(row)
    if not R.canInvite(row) then return end
    local _,seconds=R.inviteState(row)
    if seconds>0 then return end
    if not R.currentPlayer(row) then message("挂牌已变化，请刷新"); return end
    if not pcall(C_PartyInfo.InviteUnit,row.leader) then message("无法发起邀请"); return end
    invited[row.key]=row.leader
    cooldown[row.leader]=GetTime()+5
    R.draw()
end

function R.tell(row)
    if row.pinned or row.gone or row.delisted or not row.leader then return end
    if row.n==1 and not R.currentPlayer(row) then message("挂牌已变化，请刷新"); return end
    if not ChatFrameUtil or not ChatFrameUtil.SendTell then message("原生密语暂不可用"); return end
    R.dismiss()
    whisperTarget={key=row.key,leader=row.leader}
    local ok=pcall(ChatFrameUtil.SendTell,row.leader)
    if not ok then whisperTarget=nil; message("无法打开密语，请稍后重试") end
end
local function sent(name)
    name=R.clean(name)
    if type(name)~="string" or name=="" then return end
    if whisperTarget and whisperTarget.leader==name then
        contacted[whisperTarget.key]=name
        whisperTarget=nil
        R.draw()
        return
    end
    local match
    for _,r in ipairs(R.rows) do
        if r.leader and (r.leader==name or (not name:find("-",1,true) and r.leader:match("^[^-]+")==name)) then
            if match and match.leader~=r.leader then return end
            match=r
        end
    end
    if match then contacted[match.key]=match.leader; R.draw() end
end

local function schedule()
    R.nextRefresh=R.auto and R.selected and GetTime()+R.db.delay or nil
end
function R.changeDelay(seconds)
    R.db.delay=seconds
    schedule()
    R.draw()
end
function R.toggleAuto()
    R.auto=not R.auto
    R.db.auto=R.auto
    schedule()
    R.draw()
end

local function snapshot(completed)
    local known,byID={},{}
    for _,r in ipairs(R.rows) do
        known[r.key]=r
        if not completed and r.id and not r.own and not r.gone then byID[r.id]=r end
    end
    local ok,rows,missing,unreadable=pcall(R.results,R.selected,not completed and byID or nil)
    if not ok or not rows then return false,missing end
    local function retain(prev,latest)
        -- Keep solo identity and role filters stable if the player joined a group.
        local row=prev.n==1 and prev or latest or prev
        row.delisted=true
        row.created=prev.created
        row.sortN=prev.sortN or prev.n
        row.filterRoles=prev.filterRoles or prev.roles
        row.latest=nil
        return row
    end
    local stamp=GetTime()
    for i,r in ipairs(rows) do
        local prev=known[r.key]
        known[r.key]=nil
        if prev and not completed and (prev.delisted or r.delisted) then
            rows[i]=retain(prev,r)
        elseif prev then
            r.fresh=prev.fresh
            if math.abs(prev.created-r.created)<2 then r.created=prev.created end
        elseif R.updated then r.fresh=stamp end
    end
    -- A removed ID may still expose a final roster even after leaving the list.
    -- A successful search replaces the snapshot, including a valid empty result.
    if not completed then
        for _,prev in pairs(known) do
            if not prev.own and not prev.gone then
                if not unreadable[prev.id] or prev.delisted or (prev.latest and prev.latest.delisted) then
                    if not prev.delisted and not prev.latest then R.captureUpdate(prev) end
                    rows[#rows+1]=retain(prev,prev.latest)
                else
                    rows[#rows+1]=prev
                end
            end
        end
    end
    R.rows=rows
    if completed then R.updated=stamp end
    R.draw()
    return true,missing
end
local function finish(errorText)
    local req=pending
    if not req then return end
    local success,detail
    if not errorText and req.epoch==epoch then
        success,detail=snapshot(true)
        -- A late response for a previous dungeon must not consume our request.
        if not success and detail=="foreign" then return end
        if not success and not req.recheck then
            req.recheck=true
            C_Timer.After(0.5,function()
                if pending==req then finish() end
            end)
            return
        end
    end
    pending,R.searchStart=nil,nil
    if errorText and req.epoch~=epoch and not queued then R.status(); return end
    if errorText then
        R.auto=false
        queued=false
        R.nextRefresh=nil
        if req.epoch~=epoch then
            message("上次请求未成功，请稍后刷新当前活动")
        else
            message(errorText.."，请稍后手动刷新")
        end
        R.draw()
        return
    end
    if req.epoch~=epoch then
        R.status()
        if queued and frame:IsShown() then
            queued=false
            local latest=epoch
            C_Timer.After(0,function()
                if epoch==latest and frame:IsShown() and not pending and R.selected then R.request() end
            end)
        end
        return
    end
    if success then
        if R.nextRefresh and GetTime()+1>=R.nextRefresh then schedule() end
        message(detail>0 and ("暂缺 "..detail.." 条") or "")
        if detail>0 then dirty=GetTime()+0.5 end
    else
        R.auto=false
        R.nextRefresh=nil
        message("结果不匹配或暂不可读，请重试")
        R.draw()
    end
end

function R.request()
    if not frame:IsShown() then return end
    if not R.selected then message("请先选择活动"); return end
    if pending then
        queued=pending.epoch~=epoch
        return
    end
    if InCombatLockdown() then schedule();message("战斗中暂停搜索");return end
    local a=R.selected
    local req={epoch=epoch}
    pending,queued,dirty=req,false,nil
    R.searchStart=GetTime()
    message("")
    schedule()
    local ok,result=pcall(C_LFGList.Search,a.category,0,0,nil,false,nil,{a.id})
    if pending~=req then return end
    if not ok or R.clean(result)==false then finish("搜索受限");return end
    C_Timer.After(SEARCH_TIMEOUT,function()
        if pending==req then
            finish("搜索超时（"..SEARCH_TIMEOUT.." 秒）")
        end
    end)
end
function R.select(a)
    R.dismiss()
    if (R.selected and R.selected.id)==(a and a.id) then return end
    epoch=epoch+1
    R.resetPlayerFilters()
    R.selected,R.rows,R.updated,R.nextRefresh=a,{},nil,nil
    queued,dirty=false,nil
    R.draw(true)
    message("")
    if a then R.request() end
end
local function invalidateMenu()
    if frame:IsShown() then R.dismiss() end
    if R.selected then
        local ok,items=pcall(R.catalog)
        if not ok or #items==0 then return end
        for _,a in ipairs(items) do
            if a.id==R.selected.id then R.selected=a;return end
        end
        R.select(nil)
    end
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PARTY_LEADER_CHANGED","PLAYER_REGEN_DISABLED",
    "LFG_LIST_ENTRY_CREATION_FAILED","PLAYER_ROLES_ASSIGNED","LFG_LIST_ROLE_UPDATE","LFG_LIST_SEARCH_RESULTS_RECEIVED","LFG_LIST_SEARCH_FAILED",
    "LFG_LIST_SEARCH_RESULT_UPDATED","LFG_LIST_UPDATE_SEARCH_RESULTS","LFG_LIST_ACTIVE_ENTRY_UPDATE",
    "GROUP_ROSTER_UPDATE","CHAT_MSG_WHISPER_INFORM","PLAYER_LEVEL_UP","CVAR_UPDATE","LFG_LIST_AVAILABILITY_UPDATE"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent",function(_,event,first,second)
    if R.db then R.recruitEvent(event) end
    if event=="PLAYER_LOGIN" then
        RallyCallDB=RallyCallDB or {}
        R.db=RallyCallDB
        if R.db.delay~=30 and R.db.delay~=60 then R.db.delay=15 end
        R.auto=R.db.auto==true
        R.sortMode=R.nextSort[R.db.sortMode] and R.db.sortMode or "latest"
        R.db.angle=R.db.angle or 2.5
        R.initPanel()
        print(R.DS.colorize("集结号","accent").."  输入 /rally 打开找队伍面板")
    elseif not R.db then return
    elseif event=="CHAT_MSG_WHISPER_INFORM" then sent(second)
    elseif event=="LFG_LIST_SEARCH_RESULTS_RECEIVED" then finish()
    elseif event=="LFG_LIST_SEARCH_FAILED" then finish("搜索失败")
    elseif event=="LFG_LIST_SEARCH_RESULT_UPDATED" or event=="LFG_LIST_UPDATE_SEARCH_RESULTS" then
        if R.updated and not pending and frame:IsShown() then
            if event=="LFG_LIST_SEARCH_RESULT_UPDATED" and R.clean(first) then
                for _,row in ipairs(R.rows) do
                    if row.id==first and not row.own and not row.gone then
                        R.captureUpdate(row)
                        break
                    end
                end
            end
            dirty=dirty or GetTime()+0.35
        end
    elseif event=="LFG_LIST_ROLE_UPDATE" then
        if frame:IsShown() then R.draw() end
    elseif event=="GROUP_ROSTER_UPDATE" or event=="LFG_LIST_ACTIVE_ENTRY_UPDATE" then
        if (event=="GROUP_ROSTER_UPDATE" and not IsInGroup()) or
            (event=="LFG_LIST_ACTIVE_ENTRY_UPDATE" and not C_LFGList.HasActiveEntryInfo()) then
            for _,row in ipairs(R.rows) do
                if row.own and (row.n>1 or event=="LFG_LIST_ACTIVE_ENTRY_UPDATE") then row.gone=true end
            end
        end
        if frame:IsShown() then R.draw() end
    elseif event=="PLAYER_LEVEL_UP" or event=="LFG_LIST_AVAILABILITY_UPDATE" or
        (event=="CVAR_UPDATE" and R.clean(first)=="disableSuggestedLevelActivityFilter") then
        C_Timer.After(0,invalidateMenu)
    end
end)
frame:SetScript("OnHide",function()
    R.closeRecruit()
    R.dismiss()
    R.nextRefresh,dirty,queued=nil,nil,false
end)
frame:SetScript("OnShow",function()
    R.recruitEvent("SHOW")
    R.DS.appear(frame, "panel")
    R.draw()
    R.status()
    schedule()
end)
local elapsed=0
frame:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<0.25 then return end
    elapsed=0
    local now=GetTime()
    if dirty and now>=dirty and not pending then
        dirty=nil
        local ok,missing=snapshot(false)
        if ok and R.message:find("^暂缺") then
            message(missing>0 and ("暂缺 "..missing.." 条") or "")
        end
    end
    if next(cooldown) then
        R.updateInvites(cooldown)
        for name,untilTime in pairs(cooldown) do
            if now>=untilTime then cooldown[name]=nil end
        end
    end
    local redraw=false
    for _,r in ipairs(R.rows) do
        if r.fresh and now-r.fresh>4 then r.fresh=nil;redraw=true end
    end
    if redraw then R.draw() end
    if R.nextRefresh and now>=R.nextRefresh and not pending then R.request() end
    if R.searchStart then R.status() end
end)
