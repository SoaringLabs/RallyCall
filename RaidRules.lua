local _,R=...
local DS,clean=R.DS,R.clean
local LIMIT,JOIN_DELAY,LEADER_GRACE=5,3,1
local reminder,seen,batch,refreshPicker
local formingRaid,firstJoin
local HOME=LE_PARTY_CATEGORY_HOME

local function saved()
    local all=R.db.raidRules
    local entry=type(all)=="table" and all[clean(UnitGUID("player"))]
    if type(entry)=="table" and type(entry.lines)=="table" then return entry end
end

local function validate(lines)
    local slots={}
    for i=1,LIMIT do
        local text=R.normalizeChatText(lines[i])
        if #text>R.chatBytes or R.chatLength(text)>R.chatLimit then return nil,i end
        if text~="" then
            slots[i]=text
        end
    end
    return slots
end

-- Compare peers by GUID across party and raid unit tokens. An incomplete
-- snapshot must never replace the initial membership of an existing group.
local function roster(raid)
    local me=clean(UnitGUID("player"))
    local count=clean(GetNumGroupMembers(HOME))
    if not me or not count or count<1 then return end
    local members={}
    for i=1,count do
        local unit=raid and "raid"..i or (i==1 and "player" or "party"..(i-1))
        local id=clean(UnitGUID(unit))
        if not id or members[id] then return end
        members[id]=true
    end
    if not members[me] then return end
    members[me]=nil
    return members
end

-- Capture before submitting, but activate only after the listing is confirmed.
-- A solo leader has zero peers, even if someone joins before confirmation.
function R.raidListingSnapshot()
    if not IsInGroup(HOME) then return {members={},solo=true} end
    return {members=roster(IsInRaid(HOME))}
end

local function leading()
    return clean(IsInRaid(HOME)) and clean(UnitIsGroupLeader("player",HOME))
end

local function channel()
    if not clean(UnitIsGroupLeader("player",HOME)) then return end
    if clean(IsInRaid(HOME)) then
        -- The send timer may see the promotion before the roster event.
        formingRaid=false
        return "RAID"
    end
    if formingRaid and IsInGroup(HOME) then return "PARTY" end
end

local function checkListing()
    local allowed=R.raidReminderAllowed()
    if allowed==false then R.setRaidReminder(nil) end
    return allowed
end

local function announce(round)
    if round~=batch then return end
    local target=channel()
    if not target then R.setRaidReminder(nil); return end
    if InCombatLockdown() then round.paused=true; return end
    local members=roster(target=="RAID")
    local present=false
    for id in pairs(round.joined) do
        if members and members[id] then present=true; break end
    end
    batch=nil
    if not present or not checkListing() then return end
    -- Anyone already in the roster receives this broadcast; record them so a
    -- delayed GROUP_ROSTER_UPDATE does not schedule a duplicate round.
    for id in pairs(members) do seen[id]=true end
    local send=C_ChatInfo and C_ChatInfo.SendChatMessage
    local ok,result=pcall(send,reminder,target)
    if not ok or result==false then print(R.L("RALLYCALL").."  "..R.L("RAID_FAILED")) end
end

local function updateRoster(recheck)
    local target=channel()
    if not target then
        if formingRaid and not recheck and not IsInGroup(HOME) then return end
        -- Only the initial solo -> group transition may precede the leader flag.
        -- Never restart the grace period or let an old callback affect a new group.
        if not firstJoin or recheck then R.setRaidReminder(nil);return end
        if not firstJoin.at then
            local wait=firstJoin
            wait.at=GetTime()
            C_Timer.After(LEADER_GRACE,function()
                if firstJoin==wait then updateRoster(true) end
            end)
        end
        return
    end
    local joinedAt=firstJoin and firstJoin.at
    firstJoin=nil
    local members=roster(target=="RAID")
    if not members then return end
    -- Do not announce to players already present when a reminder is selected.
    if not seen then seen=members; return end
    for id in pairs(members) do
        if not seen[id] then
            seen[id]=true
            if not batch then
                local round={joined={}}
                batch=round
                local delay=joinedAt and math.max(0,JOIN_DELAY-(GetTime()-joinedAt)) or JOIN_DELAY
                C_Timer.After(delay,function() announce(round) end)
            end
            batch.joined[id]=true
        end
    end
end

-- Only templates persist. Keep a copy of the chosen text for this group.
function R.raidReminder() return reminder end

function R.setRaidReminder(value,listing)
    formingRaid=value~=nil and listing~=nil
    firstJoin=formingRaid and listing.solo and {} or nil
    reminder,seen,batch=value,listing and listing.members,nil
    if reminder then updateRoster() end
    if refreshPicker then refreshPicker() end
end

function R.raidRulesEvent(event,login,reload)
    if event=="GROUP_LEFT" or (event=="PLAYER_ENTERING_WORLD" and (login or reload)) then
        R.setRaidReminder(nil)
    elseif event=="LFG_LIST_ACTIVE_ENTRY_UPDATE"
        or event=="LFG_LIST_ENTRY_EXPIRED_TIMEOUT"
        or event=="LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS" then
        if reminder then checkListing() end
    elseif event=="GROUP_ROSTER_UPDATE" or event=="PARTY_LEADER_CHANGED" or event=="PLAYER_ENTERING_WORLD" then
        if reminder then updateRoster() end
        if refreshPicker then refreshPicker() end
    elseif event=="PLAYER_REGEN_ENABLED" and batch and batch.paused then
        batch.paused=nil
        announce(batch)
    end
end

function R.createRaidPicker(parent,x,y,w,onSelect)
    local trigger,menu
    local rows={}
    local function open()
        if menu:IsOpen() then menu:Close();return end
        local entry=saved()
        local lines=entry and validate(entry.lines) or {}
        local n,top=0,4
        local function item(value,label)
            n=n+1
            local row=rows[n]
            if not row then
                row=DS.createButton(menu,{w=menu:GetWidth()-8,h=DS.size.controlLg,padRight=8,
                    variant="menuItem",colorMotion="row",align="LEFT",padLeft=8,onClick=function()
                        if not menu:IsOpen() then return end
                        menu:Close()
                        onSelect(row.message)
                    end})
                row.caption:SetWordWrap(true)
                if row.caption.SetNonSpaceWrap then row.caption:SetNonSpaceWrap(true) end
                rows[n]=row
            end
            row.message=value
            row:SetLabel(label)
            row.caption:SetHeight(0)
            local height=math.max(DS.size.controlLg,math.ceil(row.caption:GetStringHeight())+12)
            row.caption:SetHeight(height)
            row:SetHeight(height)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT",menu,"TOPLEFT",4,-top)
            top=top+height
            -- Reopening can reverse a fade before the old option receives OnHide.
            row._hovered=false
            row:SetState(trigger.value==value and "active" or "default",true)
            row:Show()
        end
        item(nil,R.L("RAID_OFF"))
        for i=1,LIMIT do
            if lines[i] then item(lines[i],i.."  "..lines[i]) end
        end
        for i=n+1,#rows do rows[i]:Hide() end
        menu.hint:SetShown(n==1)
        menu:SetHeight(top+4+(n==1 and 36 or 0))
        menu:Open()
    end
    trigger=R.createSelectTrigger(parent,{x=x,y=y,w=w,h=DS.size.controlSm,placeholder=R.L("RAID_OFF"),onClick=open})
    menu=DS.createPopover(parent,{stack=R.overlayStack,anchor=trigger,trigger=trigger,w=400,h=40})
    function menu:SetItemsEnabled(enabled)
        for _,row in ipairs(rows) do row:EnableMouse(enabled) end
    end
    menu.hint=DS.createText(menu,{x=12,y=36,w=376,h=36,wrap=true,style="caption",
        color="textMuted",text=R.L("RAID_NO_TEMPLATES")})
    function trigger:Sync(value,visible)
        self.value=value
        self:SetValue(value)
        self:SetShown(visible)
        if not visible then menu:SetOpen(false,true) end
    end
    trigger:HookScript("OnHide",function() menu:SetOpen(false,true) end)
    return trigger,menu
end

function R.buildRaidRules(page,section)
    local fields={}
    local errorText=DS.createText(page,{x=15,y=390,w=182,h=28,style="caption",color="warning"})
    local function clearError() errorText:SetText("") end
    DS.createText(page,{x=15,y=54,w=284,h=52,wrap=true,valign="TOP",style="caption",
        color="textSecondary",text=R.L("RAID_HELP")})
    section(page,112,"RAID_MESSAGES")
    for i=1,LIMIT do
        local y=140+(i-1)*40
        DS.createText(page,{x=15,y=y,w=18,h=30,style="caption",color="accent",text=tostring(i)})
        local field=DS.createInput(page,{x=33,y=y,w=266,h=30,maxLetters=R.chatLimit,
            placeholder=R.L(i==1 and "RAID_EXAMPLE" or "RAID_OPTIONAL"),onChange=clearError})
        field.edit:SetMaxBytes(R.chatBytes)
        fields[i]=field
    end
    DS.createText(page,{x=15,y=342,w=284,h=38,wrap=true,valign="TOP",style="caption",
        color="textMuted",text=R.L("RAID_HINT")})
    local function load()
        local entry=saved()
        for i,field in ipairs(fields) do
            field:SetValue(R.normalizeChatText(entry and entry.lines[i]),true)
            if field.edit.SetCursorPosition then field.edit:SetCursorPosition(0) end
        end
        clearError()
    end
    local function save()
        local id=clean(UnitGUID("player"))
        if not id then errorText:SetText(R.L("RAID_UNAVAILABLE"));return end
        local lines={}
        for i,field in ipairs(fields) do
            field:ClearFocus()
            lines[i]=field:GetValue()
        end
        local slots,invalid=validate(lines)
        if not slots then errorText:SetText(R.L("RAID_LONG"):format(invalid));return end
        if type(R.db.raidRules)~="table" then R.db.raidRules={} end
        R.db.raidRules[id]=next(slots) and {lines=slots} or nil
        load()
    end
    DS.createButton(page,{x=205,y=390,w=94,h=DS.size.controlMd,variant="primary",label=R.L("RAID_SAVE"),onClick=save})
    local title=DS.createText(page,{x=15,y=444,w=284,h=22,style="caption",color="accent",text=R.L("RAID_CURRENT")})
    local picker=R.createRaidPicker(page,15,472,284,function(value)
        if leading() then R.setRaidReminder(value) end
    end)
    refreshPicker=function()
        if not page:IsShown() or (page.IsVisible and not page:IsVisible()) then return end
        local show=leading()==true
        title:SetShown(show)
        picker:Sync(reminder,show)
    end
    page:SetScript("OnShow",function() load();refreshPicker() end)
    load()
    refreshPicker()
end
