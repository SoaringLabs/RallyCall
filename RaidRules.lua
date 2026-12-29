local _,R=...
local DS,clean=R.DS,R.clean
local LIMIT,JOIN_DELAY,LINE_DELAY=5,3,1.5
local messages,seen,batch

local function saved()
    local all=R.db.raidRules
    local entry=type(all)=="table" and all[clean(UnitGUID("player"))]
    if type(entry)=="table" and type(entry.lines)=="table" then return entry end
end

local function validate(lines)
    local slots,ordered={},{}
    for i=1,LIMIT do
        local text=R.normalizeChatText(lines[i])
        if #text>R.chatBytes or R.chatLength(text)>R.chatLimit then return nil,i end
        if text~="" then
            slots[i]=text
            ordered[#ordered+1]=text
        end
    end
    return slots,ordered
end

-- Ignore incomplete snapshots. Raid indices move when subgroups change.
local function roster()
    local me=clean(UnitGUID("player"))
    local count=clean(GetNumGroupMembers())
    if not me or not count then return end
    local members={}
    for i=1,count do
        local id=clean(UnitGUID("raid"..i))
        if not id or members[id] then return end
        members[id]=true
    end
    if members[me] then return members end
end

local function leading()
    return clean(IsInRaid()) and clean(UnitIsGroupLeader("player"))
end

local function sendNext(round)
    if round~=batch then return end
    if not leading() then seen,batch=nil,nil; return end
    if InCombatLockdown() then round.paused=true; return end
    local members=roster()
    local present=false
    for id in pairs(round.joined) do
        if members and members[id] then present=true; break end
    end
    if not present then batch=nil; return end

    local send=C_ChatInfo and C_ChatInfo.SendChatMessage
    local ok,result=pcall(send,messages[round.index],"RAID")
    if not ok or result==false then
        batch=nil
        print(R.L("RALLYCALL").."  "..R.L("RAID_FAILED"))
        return
    end
    round.index=round.index+1
    if messages[round.index] then
        C_Timer.After(LINE_DELAY,function() sendNext(round) end)
    else
        batch=nil
    end
end

local function updateRoster()
    if not leading() then seen,batch=nil,nil; return end
    local members=roster()
    if not members then return end
    -- First snapshot after login, enabling, or becoming leader is a baseline.
    if not seen then seen=members; return end
    for id in pairs(members) do
        if not seen[id] then
            seen[id]=true
            if not batch then
                local round={joined={},index=1}
                batch=round
                C_Timer.After(JOIN_DELAY,function() sendNext(round) end)
            end
            batch.joined[id]=true
        end
    end
end

local function refresh()
    messages,seen,batch=nil,nil,nil
    local entry=saved()
    if entry and entry.enabled==true then
        local slots,ordered=validate(entry.lines)
        if slots and #ordered>0 then
            messages=ordered
            updateRoster()
        end
    end
end

function R.raidRulesEvent(event,login,reload)
    if event=="PLAYER_ENTERING_WORLD" then
        if login or reload or not messages then refresh() else updateRoster() end
    elseif not messages then return
    elseif event=="GROUP_LEFT" then seen,batch=nil,nil
    elseif event=="GROUP_ROSTER_UPDATE" or event=="PARTY_LEADER_CHANGED" then updateRoster()
    elseif event=="PLAYER_REGEN_ENABLED" and batch and batch.paused then
        batch.paused=nil
        sendNext(batch)
    end
end

function R.buildRaidRules(page,section)
    local fields={}
    local status=DS.createText(page,{x=15,y=428,w=182,h=28,style="caption"})
    local function report(text,color)
        status:SetText(text)
        DS.setTextColor(status,color or "textMuted")
    end
    local function changed() report(R.L("RAID_DIRTY"),"accent") end
    local toggle=DS.createCheckbox(page,{
        x=15,y=54,w=284,h=28,variant="chip",label=R.L("RAID_AUTO"),onChange=changed,
    })
    DS.createText(page,{x=15,y=90,w=284,h=52,wrap=true,valign="TOP",style="caption",
        color="textSecondary",text=R.L("RAID_HELP")})
    section(page,150,"RAID_MESSAGES")
    for i=1,LIMIT do
        local y=178+(i-1)*40
        DS.createText(page,{x=15,y=y,w=18,h=30,style="caption",color="accent",text=tostring(i)})
        local field=DS.createInput(page,{x=33,y=y,w=266,h=30,maxLetters=R.chatLimit,
            placeholder=R.L(i==1 and "RAID_EXAMPLE" or "RAID_OPTIONAL"),onChange=changed})
        field.edit:SetMaxBytes(R.chatBytes)
        fields[i]=field
    end
    DS.createText(page,{x=15,y=380,w=284,h=38,wrap=true,valign="TOP",style="caption",
        color="textMuted",text=R.L("RAID_HINT")})
    local function load()
        local entry=saved()
        toggle:SetValue(entry and entry.enabled==true,true)
        for i,field in ipairs(fields) do
            field:SetValue(R.normalizeChatText(entry and entry.lines[i]),true)
            if field.edit.SetCursorPosition then field.edit:SetCursorPosition(0) end
        end
        report(R.L("INTRO_CHARACTER"))
    end
    local function save()
        local id=clean(UnitGUID("player"))
        if not id then report(R.L("RAID_UNAVAILABLE"),"warning");return end
        local lines={}
        for i,field in ipairs(fields) do
            field:ClearFocus()
            lines[i]=field:GetValue()
        end
        local slots,ordered=validate(lines)
        if not slots then report(R.L("RAID_LONG"):format(ordered),"warning");return end
        if toggle:GetValue() and #ordered==0 then report(R.L("RAID_EMPTY"),"warning");return end
        if type(R.db.raidRules)~="table" then R.db.raidRules={} end
        R.db.raidRules[id]=#ordered>0 and {enabled=toggle:GetValue(),lines=slots} or nil
        refresh()
        load()
        report(R.L("RAID_SAVED"),"successBright")
    end
    DS.createButton(page,{x=205,y=428,w=94,h=28,variant="primary",label=R.L("RAID_SAVE"),onClick=save})
    page:SetScript("OnShow",load)
    load()
end
