local _,R=...
local api=C_LFGList

function R.clean(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end
local clean=R.clean
local function read(fn,...)
    if not fn then return end
    local ok,value=pcall(fn,...)
    if ok then return clean(value) end
end
local function text(value)
    value=clean(value)
    if type(value)=="string" then return (value:gsub("|","｜")) end
    return ""
end
local function number(v)
    v=clean(v)
    if type(v)=="number" then return v end
end
-- Camelot LFGVanilla_Constants, in selector order.
R.categories={
    {id=2,name="地下城"}, {id=114,name="团队副本"},
    {id=116,name="任务和地图"}, {id=118,name="战场"}, {id=120,name="自定义"},
}
local supported={}
for _,cat in ipairs(R.categories) do supported[cat.id]=true end
local function activity(id)
    local a=read(api.GetActivityInfoTable,id)
    if not a then return end
    local cat=number(a.categoryID)
    if not supported[cat] then return end
    local name=text(a.fullName)
    if name=="" then name=text(a.shortName) end
    return R.activity(id,name,cat,number(a.minLevelSuggestion) or number(a.minLevel),number(a.maxNumPlayers))
end
local function contains(ids,id)
    for _,v in ipairs(ids or {}) do if clean(v)==id then return true end end
end

function R.catalog()
    local rows={}
    local active=read(api.GetActiveEntryInfo)
    local ignore=GetCVarBool("disableSuggestedLevelActivityFilter")
    local level=UnitLevel("player")
    for _,category in ipairs(R.categories) do
        local cat=category.id
        local native=read(LFGUtil_GetFilteredActivities,cat)
        for _,id in ipairs(native or read(api.GetAvailableActivities,cat) or {}) do
            local a=activity(id)
            if a and a.category==cat then
                local info=read(api.GetActivityInfoTable,id) or {}
                local lo,hi=number(info.minLevelSuggestion) or 0,number(info.maxLevelSuggestion) or 0
                if native or ignore or (active and contains(clean(active.activityIDs),id))
                    or ((lo<=0 or level>=lo) and (hi<=0 or level<=hi)) then
                    rows[#rows+1]=a
                end
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.category~=b.category then return a.category<b.category end
        if a.level~=b.level then return a.level>b.level end
        return a.id<b.id
    end)
    return rows
end

-- FontString resolves intact search (Kt) and active-entry (Ku) tokens.
-- Never pass through arbitrary embedded markup or try to decode the text.
function R.displayComment(value)
    local comment=clean(value)
    if type(comment)~="string" then return nil end
    if comment:match("^|K[tu]%d+|k$") then return comment end
    return text(comment)
end

local function base(a,info)
    local names={}
    for _,id in ipairs(clean(info.activityIDs) or {}) do
        local entry=activity(clean(id))
        if entry then names[#names+1]=entry.name end
    end
    local style=number(info.generalPlaystyle)
    return {activity=a,names=names,comment=R.displayComment(info.comment) or "",members={},
        style=style and read(GetGeneralPlaystyleString,style),roles={}}
end

local soloFields={TANK="tank",HEALER="healer",DAMAGER="dps"}
local function applySoloRoles(row,roles)
    if type(roles)~="table" then return end
    for role,field in pairs(soloFields) do
        local selected=clean(roles[field])
        if type(selected)=="boolean" then row.roles[role]=selected and 1 or 0 end
    end
end

-- Solo listings have independent role flags. The party assignment can be NONE
-- even with several LFG roles selected. Keep the existing data if unavailable.
local function withLiveRoles(row)
    if row.n~=1 or not C_LFGListRoles then return row end
    local live=read(C_LFGListRoles.GetRoles)
    if type(live)~="table" then return row end
    -- Never overwrite the search snapshot with the player's current selection.
    local pin={roles={}}
    for key,value in pairs(row) do if key~="roles" then pin[key]=value end end
    for key,value in pairs(row.roles) do pin.roles[key]=value end
    applySoloRoles(pin,live)
    return pin
end

local function listing(id,a,previous)
    local info=read(api.GetSearchResultInfo,id)
    if not info then return end
    local ids=clean(info.activityIDs)
    if ids and #ids>0 and not contains(ids,a.id) then return nil,"foreign" end
    local guid=clean(info.partyGUID)
    local delisted=clean(info.isDelisted)==true
    -- Only retain delisted data within the search that established this identity.
    if previous and guid and guid~=previous.key then previous=nil end
    if previous and previous.delisted then delisted=true end
    if not delisted then previous=nil end
    if delisted and not previous then return nil,"delisted" end
    if not delisted and (not ids or #ids==0 or not guid) then return end
    local n=number(info.numMembers)
    if not n or n<1 then
        if not previous then return end
        n=previous.n
    end
    local row=base(a,info)
    row.key=guid or previous.key
    row.delisted=delisted
    row.id=id
    row.n=n
    row.own=clean(info.hasSelf)==true
    row.created=GetTime()-(number(info.age) or 0)
    row.leader=clean(info.leaderName)
    local leader=read(api.GetSearchResultLeaderInfo,id) or {}
    row.class=clean(leader.classFilename)
    local counts=read(api.GetSearchResultMemberCounts,id) or {}
    for _,k in ipairs({"TANK","HEALER","DAMAGER"}) do
        row.roles[k]=number(counts[k])
    end
    if previous then
        if #row.names==0 then row.names=previous.names end
        if row.comment=="" then row.comment=previous.comment end
        row.style=row.style or previous.style
        if not row.leader or row.leader=="" then row.leader=previous.leader end
        if row.leader==previous.leader then row.class=row.class or previous.class end
        local roles=row.roles
        if roles.TANK==0 and roles.HEALER==0 and roles.DAMAGER==0 then
            row.roles=previous.roles
        else
            for k,v in pairs(previous.roles) do
                if roles[k]==nil then roles[k]=v end
            end
        end
    end
    for i=1,math.min(n,40) do
        local m=read(api.GetSearchResultPlayerInfo,id,i)
        local old=previous and previous.members[i]
        if m then
            if n==1 then
                row.class=clean(m.classFilename) or row.class
                applySoloRoles(row,clean(m.lfgRoles))
            end
            local member={class=clean(m.classFilename),level=number(m.level),
                role=clean(m.assignedRole),leader=clean(m.isLeader)}
            if old and (not member.class or member.class==old.class) then
                for k,v in pairs(old) do if member[k]==nil then member[k]=v end end
            end
            row.members[i]=member
        elseif old then
            row.members[i]=old
        else
            row.members[i]={}
        end
    end
    return row
end

-- Capture the event before the shared search cache drops the result ID.
function R.captureUpdate(prev)
    local ok,row=pcall(listing,prev.id,prev.activity,prev.latest or prev)
    if ok and row and row.key==prev.key then prev.latest=row end
end

function R.results(a,previousByID)
    local total,ids=api.GetSearchResults()
    if type(clean(ids))~="table" or (number(total) or 0)>0 and #ids==0 then return end
    local rows,missing,unreadable={},0,{}
    for _,id in ipairs(ids) do
        local prev=previousByID and previousByID[id]
        local ok,row,reason=pcall(listing,id,a,prev and (prev.latest or prev))
        -- A different activity indicates another search owns the shared cache.
        if reason=="foreign" then return nil,"foreign" end
        if ok and row then
            rows[#rows+1]=row
        elseif reason~="delisted" then
            unreadable[id]=true
            missing=missing+1
        end
    end
    if #rows==0 and missing>0 and not previousByID then return nil,"unavailable" end
    return rows,missing,unreadable
end

function R.pin(a,rows)
    local active=read(api.GetActiveEntryInfo)
    local ids=active and clean(active.activityIDs)
    local selected=a and contains(ids,a.id) and a or nil
    local own
    for _,r in ipairs(rows) do if r.own and not r.gone then own=r;break end end
    if own and (not ids or selected) then return withLiveRoles(own) end
    if not ids then return end
    for _,id in ipairs(ids) do
        selected=selected or activity(clean(id))
    end
    if not selected then return end
    local row=base(selected,active)
    row.key=clean(active.partyGUID) or "current"
    row.n=math.max(1,GetNumGroupMembers())
    row.created=GetTime()
    row.unknownAge=true
    row.roles={TANK=0,HEALER=0,DAMAGER=0}
    for i=1,row.n do
        local unit=IsInRaid() and "raid"..i or (i==1 and "player" or "party"..(i-1))
        local _,class=UnitClass(unit)
        local role=clean(UnitGroupRolesAssigned(unit))
        local leader=row.n==1 or clean(UnitIsGroupLeader(unit))
        if leader then row.leader=clean(UnitName(unit)); row.class=clean(class) end
        if row.roles[role] then row.roles[role]=row.roles[role]+1 end
        row.members[i]={class=clean(class),level=clean(UnitLevel(unit)),role=role,leader=leader}
    end
    return withLiveRoles(row)
end

function R.canInvite(row)
    return not row.pinned and not row.own and not row.gone and not row.delisted
        and row.n==1 and row.leader and row.leader~=""
        and C_PartyInfo and C_PartyInfo.InviteUnit
        and (not IsInGroup() or UnitIsGroupLeader("player") or UnitIsGroupAssistant("player"))
end

-- Search IDs can be reused between mouse-down and click.
function R.currentPlayer(row)
    local info=read(api.GetSearchResultInfo,row.id)
    return info and clean(info.partyGUID)==row.key and clean(info.leaderName)==row.leader
        and number(info.numMembers)==1 and clean(info.isDelisted)==false and not clean(info.hasSelf)
end
