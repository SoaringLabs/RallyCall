local addon,R=...
BINDING_HEADER_RALLYCALL="集结号"
BINDING_NAME_RALLYCALL_TOGGLE="打开或关闭集结号"
R.rows={}
local contacted={}
local pending,dirty,late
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
function R.setAutoRefresh(seconds)
    if seconds~=0 and seconds~=30 and seconds~=60 then return end
    local enabled=seconds~=0
    if R.auto==enabled and R.db.auto==enabled and (not enabled or seconds==R.db.delay) then return end
    if enabled then R.db.delay=seconds end
    R.auto,R.db.auto=enabled,enabled
    schedule()
    R.draw()
end

local function snapshot(completed, requireMatch)
    local known,byID={},{}
    for _,r in ipairs(R.rows) do
        known[r.key]=r
        if not completed and r.id and not r.own and not r.gone then byID[r.id]=r end
    end
    local ok,rows,missing,unreadable=pcall(R.results,R.selected,not completed and byID or nil)
    if not ok or not rows then return false,missing end
    if requireMatch and #rows==0 then return false,"empty" end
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
    if completed then R.updated=stamp else R.draw() end
    return true,missing
end
-- Empty and failed events have no activity ID. During overlap, give a matching
-- result a short head start and accept late matches until the original deadline.
local function deferAmbiguous(req, failed)
    if req.deferred then return end
    req.deferred=true
    C_Timer.After(2,function()
        if pending~=req or req.epoch~=epoch then return end
        pending,R.searchStart,R.manualLoading,late=nil,nil,nil,req
        if not failed then
            R.rows,R.updated={},GetTime()
        end
        message(failed and "搜索失败，请稍后手动刷新" or "")
        R.draw()
    end)
end

local function finish(errorText, fromEvent)
    local req=pending
    if not req then
        if late and late.epoch~=epoch and fromEvent then late=nil; return end
        if late and fromEvent and not errorText then
            local matched,missing=snapshot(true,true)
            if matched then
                local reset=late.manual
                late=nil
                R.draw(reset)
                message(missing>0 and ("暂缺 "..missing.." 条") or "")
                if missing>0 then dirty=GetTime()+0.5 end
            end
        end
        return
    end
    if errorText and fromEvent and req.overlap then
        deferAmbiguous(req,true)
        return
    end
    local success,detail
    if not errorText then
        success,detail=snapshot(true,req.overlap)
        if detail=="foreign" then return end
        if detail=="empty" then deferAmbiguous(req,false); return end
        if not success and not req.recheck then
            req.recheck=true
            C_Timer.After(0.5,function()
                if pending==req then finish() end
            end)
            return
        end
    end
    pending,R.searchStart,R.manualLoading=nil,nil,nil
    if errorText then
        R.auto=false
        R.nextRefresh=nil
        message(errorText.."，请稍后手动刷新")
        R.draw()
        return
    end
    if success then
        R.draw(req.manual)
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

function R.request(mode)
    if not frame:IsShown() then return end
    if not R.selected then message("请先选择活动"); return end
    if pending then return end
    if InCombatLockdown() then schedule();message("战斗中暂停搜索");return end
    local a=R.selected
    local req={epoch=epoch, overlap=late~=nil, manual=(mode or "manual")=="manual"}
    pending,dirty,late=req,nil,nil
    R.searchStart=GetTime()
    if req.manual then
        R.rows,R.updated,R.manualLoading={},nil,true
        R.draw(true)
    end
    message("")
    schedule()
    local ok,result=pcall(C_LFGList.Search,a.category,0,0,nil,false,nil,{a.id})
    if pending~=req then return end
    if not ok or R.clean(result)==false then finish("搜索受限");return end
    C_Timer.After(SEARCH_TIMEOUT,function()
        if late==req then late=nil end
        if pending==req then
            finish("搜索超时（"..SEARCH_TIMEOUT.." 秒）")
        end
    end)
end
-- Store only IDs. Resolve against the current character's available activities.
local recentCache
function R.recentActivities()
    if recentCache then return recentCache end
    local ids=R.db and R.db.recentActivities
    if type(ids)~="table" or not ids[1] then recentCache={}; return recentCache end
    local ok,items=pcall(R.catalog)
    if not ok or #items==0 then return {} end
    local byId={}
    for _,item in ipairs(items) do byId[item.id]=item end
    recentCache={}
    for i=1,3 do
        local item=byId[ids[i]]
        if item then
            recentCache[#recentCache+1]=item
            byId[item.id]=nil
        end
    end
    return recentCache
end

local function rememberActivity(id)
    local previous=R.db.recentActivities
    local ids={id}
    if type(previous)=="table" then
        for i=1,3 do
            local old=previous[i]
            if type(old)=="number" and old~=id and old~=ids[2] then ids[#ids+1]=old end
            if #ids==3 then break end
        end
    end
    R.db.recentActivities=ids
    recentCache=nil
end

function R.select(a)
    R.dismiss()
    if (R.selected and R.selected.id)==(a and a.id) then return end
    epoch=epoch+1
    if a then rememberActivity(a.id) end
    R.resetPlayerFilters()
    R.selected,R.rows,R.updated,R.nextRefresh=a,{},nil,nil
    dirty,R.searchStart,R.manualLoading=nil,nil,nil
    -- Detach the old search immediately. Its timer cannot finish a new request.
    if pending then late,pending=pending,nil end
    R.draw(true)
    message("")
    if a then R.request("initial") end
end
local function invalidateMenu()
    recentCache=nil
    if not R.selected and frame:IsShown() then R.draw() end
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
    "LFG_LIST_ENTRY_EXPIRED_TIMEOUT","LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS",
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
        if R.db.delay~=60 then R.db.delay=30 end
        R.auto=R.db.auto==true
        R.sortMode=R.nextSort[R.db.sortMode] and R.db.sortMode or "latest"
        R.db.angle=R.db.angle or 2.5
        R.initPanel()
        print(R.DS.colorize("集结号","accent").."  输入 /rally 打开找队伍面板")
    elseif not R.db then return
    elseif event=="CHAT_MSG_WHISPER_INFORM" then sent(second)
    elseif event=="LFG_LIST_SEARCH_RESULTS_RECEIVED" then finish(nil,true)
    elseif event=="LFG_LIST_SEARCH_FAILED" then finish("搜索失败",true)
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
    R.nextRefresh,dirty=nil,nil
end)
frame:SetScript("OnShow",function()
    R.layoutPanel(true)
    recentCache=nil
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
    R.layoutPanel()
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
    if R.nextRefresh and now>=R.nextRefresh and not pending then R.request("auto") end
    if R.searchStart then R.status() end
end)
