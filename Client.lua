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
local function activity(id)
    local a=read(api.GetActivityInfoTable,id)
    if not a then return end
    local cat=number(a.categoryID)
    if cat~=2 and cat~=114 then return end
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
    for _,cat in ipairs({2,114}) do
        local native=read(LFGUtil_GetFilteredActivities,cat)
        for _,id in ipairs(native or read(api.GetAvailableActivities,cat) or {}) do
            local a=activity(id)
            if a then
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

local function base(a,info)
    local names={}
    for _,id in ipairs(clean(info.activityIDs) or {}) do
        local entry=activity(clean(id))
        if entry then names[#names+1]=entry.name end
    end
    local style=number(info.generalPlaystyle)
    -- Only pass intact native LFG tokens through to FontString. Escape ordinary markup.
    local comment=clean(info.comment)
    local native=type(comment)=="string" and comment:match("^|Kt%d+|k$")~=nil
    return {activity=a,names=names,comment=native and comment or text(comment),members={},
        style=style and read(GetGeneralPlaystyleString,style),roles={}}
end

local function listing(id,a)
    local info=read(api.GetSearchResultInfo,id)
    if not info then return end
    local ids=clean(info.activityIDs)
    if not ids or #ids==0 then return end
    if not contains(ids,a.id) then return nil,"foreign" end
    local guid=clean(info.partyGUID)
    local n=number(info.numMembers)
    if not guid or not n or n<1 then return end
    local row=base(a,info)
    row.key=guid
    row.id=id
    row.n=n
    row.own=clean(info.hasSelf)==true
    row.gone=clean(info.isDelisted)==true
    row.created=GetTime()-(number(info.age) or 0)
    row.leader=clean(info.leaderName)
    local leader=read(api.GetSearchResultLeaderInfo,id) or {}
    row.class=clean(leader.classFilename)
    local counts=read(api.GetSearchResultMemberCounts,id) or {}
    for _,k in ipairs({"TANK","HEALER","DAMAGER"}) do row.roles[k]=number(counts[k]) end
    for i=1,math.min(n,40) do
        local m=read(api.GetSearchResultPlayerInfo,id,i)
        if m then
            row.members[#row.members+1]={class=clean(m.classFilename),level=number(m.level),
                role=clean(m.assignedRole),leader=clean(m.isLeader)==true}
        end
    end
    return row
end

function R.results(a)
    local total,ids=api.GetSearchResults()
    if type(clean(ids))~="table" or (number(total) or 0)>0 and #ids==0 then return end
    local rows,missing={},0
    for _,id in ipairs(ids) do
        local ok,row,reason=pcall(listing,id,a)
        -- A different activity indicates another search owns the shared cache.
        if reason=="foreign" then return nil,"foreign" end
        if ok and row then
            rows[#rows+1]=row
        else
            missing=missing+1
        end
    end
    if #rows==0 and missing>0 then return nil,"unavailable" end
    return rows,missing
end

function R.pin(a,rows)
    local active=read(api.GetActiveEntryInfo)
    local ids=active and clean(active.activityIDs)
    local selected=a and contains(ids,a.id) and a or nil
    local own
    for _,r in ipairs(rows) do if r.own and not r.gone then own=r;break end end
    if own and (not ids or selected) then return own end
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
    return row
end
