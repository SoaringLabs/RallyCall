-- Opt-in experiment. A quest flag and a currency gain are separate observations.
local _, L = ...
local currency = 3469
local wings = {
    {"侧门", 83993,83994,83995,83996,83997,83998},
    {"正门", 83984,83985,83986,83987,83988,83990,83991,83992},
    {"通灵", 83971,83972,83973,83974,83975,83976,83977,83978,83979,83980,83981,83982,83983},
}
local function safe(v)
    if not (issecretvalue and issecretvalue(v)) then return v end
    return nil
end
local function read(fn,...)
    if not fn then return nil end
    local ok,v=pcall(fn,...)
    if ok then return safe(v) end
    return nil
end
local function number(v)
    if type(safe(v))=="number" then return v end
    return "?"
end

-- Compare the APIs independently. Empty lists can be transient on login/logout.
local function flags()
    local api=C_QuestLog or {}
    local ids=read(api.GetAllCompletedQuestIDs)
    local completed={}
    if type(ids)=="table" then
        for _,id in ipairs(ids) do
            if type(safe(id))=="number" then completed[id]=true end
        end
    end
    local ready=next(completed)~=nil
    local details,summary={},{}
    for _,wing in ipairs(wings) do
        local single,bulk={},{}
        local yes,unknown,diff=0,0,0
        for i=2,#wing do
            local id=wing[i]
            local v=read(api.IsQuestFlaggedCompleted,id)
            local a=v==true and "1" or v==false and "0" or "?"
            local b=ready and (completed[id] and "1" or "0") or "?"
            single[i-1],bulk[i-1]=a,b
            if a=="?" or b=="?" then unknown=unknown+1
            elseif a~=b then diff=diff+1
            elseif a=="1" then yes=yes+1 end
        end
        details[#details+1]=table.concat(single).."/"..table.concat(bulk)
        summary[#summary+1]=wing[1].." "..yes.."/"..(#wing-1)
            ..(unknown>0 and " 未知"..unknown or "")..(diff>0 and " 分歧"..diff or "")
    end
    return table.concat(details," "),table.concat(summary,"  ")
end

local function sample(run,stage)
    local t=GetTime()
    local info=read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,currency)
    local qty=type(info)=="table" and number(info.quantity) or "?"
    local mask,summary=flags()
    local reset=read(C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset)
    local line=("%.3f %s qty=%s reset=%s %s"):format(t-run.start,stage,qty,number(reset),mask)
    run.lines[#run.lines+1]=line
    if #run.lines>128 then table.remove(run.lines,5) end -- preserve header and baseline
    return "雷亚尔 "..qty.."  "..summary
end

local function loot()
    local n=read(GetNumLootItems)
    if type(n)~="number" then return "?" end
    local result="absent"
    for slot=1,n do
        local link=read(GetLootSlotLink,slot)
        if type(link)~="string" then result="?"
        elseif link:match("currency:3469%f[%D]") then
            local guid=read(GetLootSourceInfo,slot)
            local npc=type(guid)=="string" and guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
            return "3469 npc="..(npc or "?")
        end
    end
    return result
end

local active
local frame=CreateFrame("Frame")
local function finish()
    frame:UnregisterAllEvents()
    local run=active
    active=nil
    run.save(run.lines)
end
frame:SetScript("OnEvent",function(_,event,id,_,delta,_,success)
    local run=active
    if not run then return end
    if event=="PLAYER_LOGOUT" then finish(); return end
    local stage=event
    if event=="CURRENCY_DISPLAY_UPDATE" then
        if safe(id)~=currency then return end
        stage=stage.." delta="..number(delta)
    elseif event=="LOOT_READY" or event=="LOOT_OPENED" then
        local source=loot()
        if not source:match("^3469") and GetTime()>run.untilLoot then return end
        stage=stage.." slot="..source
        run.open=true
    elseif event=="LOOT_CLOSED" then
        if not run.open then return end
        run.open=false
    else
        stage=stage.." enc="..number(id)
        if event=="ENCOUNTER_END" then stage=stage.." success="..number(success) end
        if event=="BOSS_KILL" or (event=="ENCOUNTER_END" and safe(success)==1) then
            run.untilLoot=GetTime()+90
        end
    end
    sample(run,stage)
    if event=="BOSS_KILL" or event=="ENCOUNTER_END" or event=="CURRENCY_DISPLAY_UPDATE" or event=="LOOT_OPENED" then
        C_Timer.After(2,function()
            if active==run then sample(run,stage.." +2s") end
        end)
    end
end)

function L.real(mode,save)
    if mode~="" and mode~="start" and mode~="stop" then
        print("Lab: /rclab real [start|stop]"); return
    end
    if mode=="stop" and not active then print("Lab: 雷亚尔未采样"); return end
    if not active then
        local lines=L.environment()
        lines[3]="模式 雷亚尔 3469 time="..number(read(GetServerTime)).." 单查/列表 侧门 正门 通灵"
        local run={start=GetTime(),untilLoot=-1,lines=lines,save=save}
        print("Lab",sample(run,"baseline"))
        if mode=="" then save(lines); return end
        active=run
        for _,event in ipairs({"ENCOUNTER_START","ENCOUNTER_END","BOSS_KILL","LOOT_READY","LOOT_OPENED",
            "LOOT_CLOSED","CURRENCY_DISPLAY_UPDATE","PLAYER_LOGOUT"}) do
            if not pcall(frame.RegisterEvent,frame,event) then lines[#lines+1]="unsupported "..event end
        end
        print("Lab: 已开始采样，结束用 /rclab real stop")
    else
        print("Lab",sample(active,mode=="stop" and "stop" or "manual"))
        if mode=="stop" then finish(); print("Lab: 已停止，/reload 后可读存档")
        else print("Lab: 采样中，已追加快照") end
    end
end
