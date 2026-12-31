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
    {id=2,key="DUNGEONS"}, {id=114,key="RAIDS"},
    {id=116,key="QUESTS_AND_ZONES"}, {id=118,key="BATTLEGROUNDS"}, {id=120,key="CUSTOM"},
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
    return R.activity(id,R.activityName(id,name),cat,number(a.minLevelSuggestion) or number(a.minLevel),number(a.maxNumPlayers)),a
end
local function contains(ids,id)
    for _,v in ipairs(ids or {}) do if clean(v)==id then return true end end
end

-- Use the client group names and ordering. Missing group metadata leaves a
-- selectable standalone activity, even on clients without the group API.
local function mapGroup(groups, id, info)
    local key = number(read(LFGUtil_GetActivityGroupForActivity, id)) or number(info.groupFinderActivityGroupID)
    if not key or key<=0 or not api.GetActivityGroupInfo then return end
    if not groups[key] then
        local ok, name, order = pcall(api.GetActivityGroupInfo, key)
        if not ok or text(name)=="" then return end
        groups[key] = {id=key, name=R.activityGroupName(key, text(name)), order=number(order) or 0}
    end
    return groups[key]
end

local function nameBefore(a,b)
    if a.name==b.name then return a.id<b.id end
    if strcmputf8i then return strcmputf8i(a.name,b.name)<0 end
    return a.name<b.name
end

local function mapBefore(a,b)
    local x,y = a.group,b.group
    if x~=y then
        if not x or not y then return x==nil end
        if x.order~=y.order then return x.order<y.order end
        return nameBefore(x,y)
    end
    if a.order~=b.order then return a.order>b.order end
    if a.upper~=b.upper then return a.upper>b.upper end
    if a.level~=b.level then return a.level>b.level end
    return nameBefore(a,b)
end

function R.isCatalogChange(event, first)
    return event=="PLAYER_LEVEL_UP" or event=="LFG_LIST_AVAILABILITY_UPDATE"
        or (event=="CVAR_UPDATE" and clean(first)=="disableSuggestedLevelActivityFilter")
end

function R.catalog(groupMaps,wanted)
    local groups={}
    local rows={}
    local active=read(api.GetActiveEntryInfo)
    local ignore=GetCVarBool("disableSuggestedLevelActivityFilter")
    local level=UnitLevel("player")
    for _,category in ipairs(R.categories) do
        local cat=category.id
        local native=read(LFGUtil_GetFilteredActivities,cat)
        for _,id in ipairs(native or read(api.GetAvailableActivities,cat) or {}) do
            local a,info
            if not wanted or wanted[id] then a,info=activity(id) end
            if a and a.category==cat then
                local lo,hi=number(info.minLevelSuggestion) or 0,number(info.maxLevelSuggestion) or 0
                if native or ignore or (active and contains(clean(active.activityIDs),id))
                    or ((lo<=0 or level>=lo) and (hi<=0 or level<=hi)) then
                    if groupMaps and cat==116 then
                        a.group = mapGroup(groups, id, info)
                        a.order = number(info.orderIndex) or 0
                        a.upper = hi>0 and hi or math.huge
                    end
                    if (cat==2 or a.raid or cat==118 or cat==116) and lo>0 and hi>=lo then
                        a.suggestedMin, a.suggestedMax = lo, hi
                    end
                    if a.raid then
                        a.mapID = number(info.mapID)
                        a.difficultyID = number(info.difficultyID)
                        a.redirectedDifficultyID = number(info.redirectedDifficultyID)
                    end
                    rows[#rows+1]=a
                end
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.category~=b.category then return a.category<b.category end
        if groupMaps and a.category==116 then return mapBefore(a,b) end
        if a.level~=b.level then return a.level>b.level end
        return a.id<b.id
    end)
    return rows
end

-- Forever LFG activity ID -> outdoor uiMapID, x%, y% (DungeonsForever 2.2.70).
local entrances = {
    [796] = {1413, 46.0, 36.4},
    [797] = {1422, 68.9, 72.8},
    [798] = {1454, 51.5, 49.7},
    [799] = {1436, 42.5, 71.7},
    [800] = {1421, 44.8, 67.8},
    [801] = {1440, 14.1, 13.1},
    [802] = {1453, 50.4, 66.2}, -- Forever Stormwind portal, not the street entrance
    [803] = {1426, 24.4, 39.8},
    [804] = {1413, 41.8, 89.4},
    [805] = {1420, 85.2, 32.1},
    [806] = {1413, 49.1, 93.4},
    [807] = {1418, 44.6, 12.1},
    [808] = {1446, 38.7, 20.0},
    [809] = {1443, 29.1, 62.5},
    [810] = {1435, 69.5, 52.5},
    [811] = {1427, 45.6, 89.4},
    [812] = {1428, 33.0, 25.2},
    [813] = {1444, 64.8, 30.2},
    [814] = {1444, 60.3, 30.2},
    [815] = {1444, 62.5, 24.9},
    [816] = {1423, 27.1, 10.7},
    [827] = {1420, 85.2, 32.1},
    [828] = {1420, 85.2, 32.1},
    [829] = {1420, 85.2, 32.1},
    [837] = {1428, 33.0, 25.2},
    [1603] = {1423, 43.5, 19.4},
    [1978] = {1449, 48.1, 6.1},
    [1979] = {1447, 38.6, 33.2},
    [1980] = {1445, 75.3, 14.1},
    [1981] = {1437, 47.8, 56.3},
    [1982] = {1420, 65.0, 70.0},
    [1983] = {1416, 8.0, 61.2},
    [1984] = {1455, 28.2, 47.7},
    [1985] = {1434, 21.5, 27.7},
    [1986] = {2548, 37.5, 37.9},
}

function R.dungeonEntrance(a)
    if a and a.category == 2 then return entrances[a.id] end
end

function R.markEntrance(a)
    local p = R.dungeonEntrance(a)
    local map = C_Map
    local open = map and map.OpenWorldMap or OpenWorldMap
    if not (p and map and map.SetUserWaypoint and CreateVector2D and open) then return false end
    if map.CanSetUserWaypointOnMap and not read(map.CanSetUserWaypointOnMap, p[1]) then return false end
    local point = {uiMapID=p[1], position=CreateVector2D(p[2]/100, p[3]/100)}
    local ok, result = pcall(map.SetUserWaypoint, point)
    if not ok or result == false then return false end
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, false)
    end
    ok, result = pcall(open, p[1])
    if not ok or result == false then return false, "open" end
    return true
end

-- Booty Bay "In Demand" quests: Forever LFG activity ID -> required item ID.
-- Each objective needs one item. Quest log order differs from the picker.
local weeklyDungeons = {
    [96075] = {[837]=272017, [812]=272018, [811]=272019},   -- Blackrock
    [96076] = {[813]=272020, [814]=272021, [815]=272022},   -- Dire Maul
    [96087] = {[797]=272023, [816]=272025, [1603]=272024},  -- Scholomance and Stratholme
    [96088] = {[810]=272026, [1979]=272027, [1978]=272028}, -- Temple, Blackmaw, Shaper's Terrace
}

-- Re-read the character's log even if the quest predates addon installation.
function R.weeklyActivities()
    local log = C_QuestLog or {}
    local current
    for id,activities in pairs(weeklyDungeons) do
        local accepted = read(log.IsOnQuest,id)
        if accepted==nil then
            accepted = (number(read(log.GetLogIndexForQuestID,id)) or 0)>0
        end
        if accepted then
            if current then return end
            current = activities
        end
    end
    if not current then return end
    local marked = {}
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    for activity,item in pairs(current) do
        -- Missing or restricted bag data keeps the ordinary gold badge.
        local owned = number(read(count,item))
        marked[activity] = owned and owned>0 and "complete" or "weekly"
    end
    return marked
end

-- Expired saves may still report kills. Match the raid info panel's active flag.
function R.raidLocks()
    local locks = {}
    local count = number(read(GetNumSavedInstances))
    if not count then return end
    for i=1,count do
        local ok, _, id, _, difficulty, locked, extended, _, raid, _, _, total, killed, _, map =
            pcall(GetSavedInstanceInfo, i)
        if not ok or not number(difficulty) then return end
        if clean(raid) and (clean(locked) or clean(extended)) then
            if not number(map) or map<=0 or difficulty<=0 or not number(killed) or killed<0
                or not number(total) or total<=0 or total<killed then return end
            local redirect = number(read(C_RaidLocks and C_RaidLocks.GetRedirectedDifficultyID, map, difficulty))
            locks[#locks+1] = {
                map=map, difficulty=difficulty, redirect=redirect, killed=killed, total=total,
                index=i, id=number(id),
            }
        end
    end
    return locks
end

-- Forever 1.60.1.71427: DungeonEncounter bits by map, restricted to
-- difficulties present in GroupFinderActivity. Live saves take precedence.
local raidEncounters = {
    [249] = { difficulties={[9]=true, [186]=true},
        {id=1084},
    },
    [2981] = { difficulties={[242]=true},
        {id=3337},
        {id=3338},
        {id=3339},
        {id=3340},
        {id=3341},
        {id=3342},
        {id=3343},
        {id=3344},
        {id=3345},
        {id=3346},
        {id=3347},
        {id=3348},
        {id=3349},
    },
    [3052] = { difficulties={[243]=true},
        {id=3491},
        {id=3483},
        {id=3484},
        {id=3489},
        {id=3486},
        {id=3485},
        {id=3487},
        {id=3490},
        {id=3488, hidden=true}, -- Umbrinoth is absent from the standard 8-boss save.
    },
}

-- Keep the full DB2 roster for saves that explicitly report all encounters.
for _,list in pairs(raidEncounters) do
    local standard = {}
    for _,boss in ipairs(list) do
        if not boss.hidden then standard[#standard+1] = boss end
    end
    list.standard = standard
end

local function encounters(map, difficulty, total)
    local list = raidEncounters[map]
    if not list or not list.difficulties[difficulty] then return end
    if not total or total == #list.standard then return list.standard end
    if total == #list then return list end
end

-- Read a complete set from one source. Saved order can differ from DB2 order.
function R.raidBosses(lock)
    local list = encounters(lock.map, lock.difficulty, lock.total)
    local function collect(live)
        local bosses, count = {}, 0
        for i=1,lock.total do
            local name, dead
            if live then
                local ok, label, _, done = pcall(GetSavedInstanceEncounterInfo, lock.index, i)
                if not ok or text(label)=="" then return end
                name, dead = R.nativeName(text(label)), clean(done)
            else
                name = R.L("BOSS_" .. list[i].id, R.L("UNKNOWN"))
                if lock.killed>0 and lock.killed<lock.total then
                    dead = read(C_RaidLocks and C_RaidLocks.IsEncounterComplete, lock.map, list[i].id, lock.difficulty)
                end
            end
            if lock.killed==0 or lock.killed==lock.total then dead = lock.killed>0 end
            if type(dead)~="boolean" then dead=nil end
            if dead then count=count+1 end
            bosses[i]={name=name, dead=dead}
        end
        if count~=lock.killed then
            for _,boss in ipairs(bosses) do boss.dead=nil end
            return bosses, false
        end
        return bosses, true
    end
    local saved, valid
    if lock.index and GetSavedInstanceEncounterInfo then
        saved, valid = collect(true)
        if valid then return saved end
    end
    if list then
        local fallback, matched = collect(false)
        if matched or not saved then return fallback end
    end
    return saved
end

function R.raidProgress(activity, locks)
    if not locks or not activity.raid or not activity.difficultyID or activity.difficultyID<=0 then return end
    local shared
    for _,lock in ipairs(locks) do
        if lock.map==activity.mapID then
            if lock.difficulty==activity.difficultyID then return lock end
            if lock.redirect and lock.redirect>0 and lock.redirect==activity.redirectedDifficultyID then
                shared=lock
            end
        end
    end
    if shared then return shared end
    local list = encounters(activity.mapID, activity.difficultyID)
    if list then return {map=activity.mapID, difficulty=activity.difficultyID, killed=0, total=#list} end
end

-- FontString resolves intact search (Kt) and active-entry (Ku) tokens.
-- Never pass through arbitrary embedded markup or try to decode the text.
function R.displayComment(value)
    local comment=clean(value)
    if type(comment)~="string" then return nil end
    if comment:match("^|K[tu]%d+|k$") then return comment end
    return text(comment)
end

local function selectionMap(selected)
    local byId, first = {}, nil
    if not selected then return byId, nil end
    if selected.id then
        byId[selected.id] = selected
        return byId, selected
    end
    for _, item in ipairs(selected) do
        if item and item.id and not byId[item.id] then
            byId[item.id] = item
            if not first then first = item end
        end
    end
    return byId, first
end

local function base(a,info,cache,byId)
    local names, matched, otherNames = {}, {}, {}
    local seen = {}
    local activityCount = 0
    local mixedCaps = false
    for _,id in ipairs(clean(info.activityIDs) or {}) do
        local key=clean(id)
        if key and not seen[key] then
            seen[key] = true
            -- An unselected activity still counts even if its name is unavailable.
            activityCount = activityCount + 1
            local hit = byId and byId[key]
            local entry = hit or (cache and cache[key]) or activity(key)
            if not hit and cache then cache[key]=entry end
            if entry then
                names[#names+1]=entry.name
                if hit then
                    matched[#matched+1] = entry
                    if entry.max ~= a.max then mixedCaps = true end
                else
                    otherNames[#otherNames+1] = entry.name
                end
            end
        end
    end
    return {
        activity=a, names=names, matchedActivities=matched, otherNames=otherNames,
        multiActivity=activityCount>1, mixedCaps=mixedCaps,
        comment=R.displayComment(info.comment) or "", members={}, roles={},
    }
end

local soloFields={TANK="tank",HEALER="healer",DAMAGER="dps"}
local function applySoloRoles(row,roles)
    if type(roles)~="table" then return end
    for role,field in pairs(soloFields) do
        local selected=clean(roles[field])
        if type(selected)=="boolean" then row.roles[role]=selected and 1 or 0 end
    end
end

local function areaText(value)
    local name=clean(value)
    if type(name)=="string" and name:find("%S") and not name:find("|",1,true) then
        return R.nativeName(name)
    end
end

local function playerArea(detail)
    return detail and areaText(detail.areaName)
end

local function currentArea()
    return areaText(read(GetRealZoneText)) or areaText(read(GetZoneText))
end

local lastPinLive, lastPinArea = false, nil

-- Solo listings have independent role flags. The party assignment can be NONE
-- even with several LFG roles selected. Keep the existing data if unavailable.
local function withLiveSolo(row, fallbackArea)
    if row.n~=1 then return row end
    local live=C_LFGListRoles and read(C_LFGListRoles.GetRoles)
    local area
    if fallbackArea and not row.delisted and not row.areaName and (number(read(GetNumGroupMembers)) or 0)<=1 then
        area=currentArea()
        lastPinLive,lastPinArea=true,area
    end
    if type(live)~="table" and not area then return row end
    -- Never overwrite the search snapshot with the player's current selection or zone.
    local pin={roles={}}
    for key,value in pairs(row) do if key~="roles" then pin[key]=value end end
    for key,value in pairs(row.roles) do pin.roles[key]=value end
    if type(live)=="table" then applySoloRoles(pin,live) end
    if area then pin.areaName=area end
    return pin
end

function R.needsZoneRedraw()
    if not lastPinLive then return false end
    local active=read(api.GetActiveEntryInfo)
    if not (active and clean(active.activityIDs)) or (number(read(GetNumGroupMembers)) or 0)>1 then
        return false
    end
    return currentArea()~=lastPinArea
end

local function readRoster(row,previous,leader)
    local id,n=row.id,row.n
    for i=1,math.min(n,40) do
        local m=read(api.GetSearchResultPlayerInfo,id,i)
        -- A solo player is also the leader. Never inherit an older roster's location.
        if n==1 and not row.delisted then row.areaName=playerArea(m) or playerArea(leader) end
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
    row.lazyRoster=nil
end

-- Never attach members from a recycled native search ID.
function R.loadRoster(row)
    if not row.lazyRoster then return end
    local info=read(api.GetSearchResultInfo,row.id)
    if info and clean(info.partyGUID)==row.key and number(info.numMembers)==row.n then
        readRoster(row)
    end
end

local function listing(id,selected,previous,cache,capturedInfo)
    local byId, fallback = selectionMap(selected)
    local info=capturedInfo or read(api.GetSearchResultInfo,id)
    if not info then return end
    local ids=clean(info.activityIDs)
    local primary
    if ids and #ids>0 then
        for _,actId in ipairs(ids) do
            local hit = byId[clean(actId)]
            if hit then primary = hit; break end
        end
        if not primary then return nil,"foreign" end
    end
    local guid=clean(info.partyGUID)
    local delisted=clean(info.isDelisted)==true
    -- Only retain delisted data within the search that established this identity.
    if previous and guid and guid~=previous.key then previous=nil end
    if previous and previous.delisted then delisted=true end
    if not delisted then previous=nil end
    if delisted and not previous then return nil,"delisted" end
    if not delisted and (not ids or #ids==0 or not guid) then return end
    primary = primary or (previous and previous.activity) or fallback
    if not primary then return end
    local n=number(info.numMembers)
    if not n or n<1 then
        if not previous then return end
        n=previous.n
    end
    local row=base(primary,info,cache,byId)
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
        if #row.names==0 then
            row.names=previous.names
            row.multiActivity=previous.multiActivity
            row.matchedActivities=previous.matchedActivities
            row.mixedCaps=previous.mixedCaps
            row.otherNames=previous.otherNames
        end
        if row.comment=="" then row.comment=previous.comment end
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
    if n==1 or delisted or capturedInfo then
        readRoster(row,previous,leader)
    else
        row.lazyRoster=true
    end
    return row
end

-- Read only the current shared results. A former member, a partial name or a
-- remembered listing is not evidence of who is inviting us now.
function R.invitationMatch(name, inviterGUID)
    if type(name)~="string" or name=="" or name:find("|",1,true) then return end
    local _,ids=api.GetSearchResults()
    if type(clean(ids))~="table" then return end
    local match
    local knownLeader=inviterGUID
    for _,id in ipairs(ids) do
        local info=read(api.GetSearchResultInfo,clean(id))
        if info and clean(info.leaderName)==name and clean(info.isDelisted)==false
            and not clean(info.hasSelf) and (number(info.numMembers) or 0)>1 then
            local key=clean(info.partyGUID)
            if type(key)~="string" or key=="" or (match and match.key~=key) then return end
            -- Check every copy, even if the last result has no leader GUID.
            local leader=read(api.GetSearchResultLeaderInfo,id)
            local guid=clean(info.leaderGUID)
            local detail=leader and (clean(leader.guid) or clean(leader.playerGUID) or clean(leader.leaderGUID))
            if guid and detail and guid~=detail then return end
            guid=guid or detail
            if guid and knownLeader and guid~=knownLeader then return end
            knownLeader=guid or knownLeader
            match=match or {key=key,id=id,info=info,ids={}}
            match.ids[id]=true
        end
    end
    if match then match.guid=knownLeader end
    return match
end

function R.invitationAffected(request,id)
    if not id or request.ids[id] then return true end
    -- An unrelated result can turn into a second candidate after an update.
    local info=read(api.GetSearchResultInfo,id)
    return info and clean(info.leaderName)==request.name
end

function R.invitationListing(request)
    local match=R.invitationMatch(request.name,request.guid)
    if not match or match.key~=request.key then return end
    local info=match.info
    local activities,seen={},{}
    for _,id in ipairs(clean(info.activityIDs) or {}) do
        id=number(id)
        if not id then return end
        if not seen[id] then
            local a=activity(id)
            if not a or not a.name or a.name=="" then return end
            activities[#activities+1]=a
            seen[id]=true
        end
    end
    if #activities==0 then return end
    local counts=read(api.GetSearchResultMemberCounts,match.id) or {}
    request.ids,request.guid=match.ids,match.guid
    return {activities=activities,n=number(info.numMembers),comment=R.displayComment(info.comment),
        roles={TANK=number(counts.TANK),HEALER=number(counts.HEALER),DAMAGER=number(counts.DAMAGER)}}
end

-- Capture the event before the shared search cache drops the result ID.
function R.captureUpdate(prev)
    local info=read(api.GetSearchResultInfo,prev.id)
    if not info then
        -- Recheck a solo location, but keep a party's final roster before eviction.
        if prev.latest and prev.latest.n==1 then prev.recheck=true end
        return
    end
    -- Preserve the first roster before eviction, but defer repeat notifications
    -- for a still-active roster of the same size to the batch reconciliation.
    if prev.latest and not clean(info.isDelisted) and not prev.delisted
        and prev.latest.n==number(info.numMembers) then
        prev.recheck=true
        return
    end
    local selection = R.activeSelection and R.activeSelection()
    local target = (selection and #selection > 0) and selection or prev.activity
    local ok,row=pcall(listing,prev.id,target,prev.latest or prev,nil,info)
    if ok and row and row.key==prev.key then
        prev.latest,prev.recheck=row,nil
    else
        prev.latest,prev.recheck=nil,nil
    end
end

function R.results(selected,previousByID,changed)
    local cache={}
    local total,ids=api.GetSearchResults()
    if type(clean(ids))~="table" or (number(total) or 0)>0 and #ids==0 then return end
    local rows,byKey,missing,unreadable,foreign={},{},0,{},0
    for _,id in ipairs(ids) do
        local prev=previousByID and previousByID[id]
        local ok,row,reason
        if prev and changed and not changed[id] then
            ok,row=true,prev
        elseif prev and changed and prev.latest and not prev.recheck then
            ok,row=true,prev.latest
        else
            ok,row,reason=pcall(listing,id,selected,prev and (prev.latest or prev),cache)
        end
        -- Concurrent searches can share a result set. A multi-activity listing
        -- matches if any of its activity IDs is among the selected activities.
        if reason=="foreign" then
            foreign=foreign+1
        elseif ok and row then
            local existingIdx = byKey[row.key]
            if not existingIdx then
                byKey[row.key] = #rows + 1
                rows[#rows+1]=row
            elseif rows[existingIdx].delisted and not row.delisted then
                rows[existingIdx] = row
            end
        elseif reason~="delisted" then
            unreadable[id]=true
            missing=missing+1
        end
    end
    if foreign>0 and foreign==#ids then return nil,"foreign" end
    if #rows==0 and missing>0 and not previousByID then return nil,"unavailable" end
    return rows,missing,unreadable
end

-- Unlisted raids can opt in directly. A party needs a confirmed raid listing.
-- nil means the client cannot verify the listing yet, so skip this broadcast
-- without dropping the leader's choice for future joins.
function R.raidReminderAllowed()
    local listed=read(api.HasActiveEntryInfo)
    if listed==false then return clean(IsInRaid(LE_PARTY_CATEGORY_HOME)) end
    if not listed then return nil end
    local entry=read(api.GetActiveEntryInfo)
    local ids=entry and clean(entry.activityIDs)
    if type(ids)~="table" or not clean(ids[1]) then return nil end
    for _,id in ipairs(ids) do
        local key=clean(id)
        local info=key and read(api.GetActivityInfoTable,key)
        local category=info and number(info.categoryID)
        if not category then return nil end
        if category~=114 then return false end
    end
    return true
end

function R.pin(selected,rows,showZone)
    lastPinLive,lastPinArea=false,nil
    local byId = selectionMap(selected)
    local active=read(api.GetActiveEntryInfo)
    local ids=active and clean(active.activityIDs)
    local matched
    if ids then
        for _,id in ipairs(ids) do
            local hit = byId[clean(id)]
            if hit then matched = hit; break end
        end
    end
    local own
    for _,r in ipairs(rows) do if r.own and not r.gone then own=r;break end end
    if own and (not ids or matched) then return withLiveSolo(own, ids~=nil and showZone~=false) end
    if not ids then return end
    local primary = matched
    for _,id in ipairs(ids) do
        primary = primary or activity(clean(id))
    end
    if not primary then return end
    local row=base(primary,active,nil,byId)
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
    return withLiveSolo(row, showZone~=false)
end

function R.inviteAction(row)
    local suggest=IsInGroup() and not UnitIsGroupLeader("player") and not UnitIsGroupAssistant("player")
    local enabled=not row.pinned and not row.own and not row.gone and not row.delisted
        and row.n==1 and row.leader and row.leader~=""
        and C_PartyInfo and C_PartyInfo.InviteUnit
        and not (suggest and C_PartyInfo.IsPartyFull and C_PartyInfo.IsPartyFull())
    return suggest and "suggest" or "invite", enabled
end

-- Search IDs can be reused between mouse-down and click.
function R.currentListing(row, solo)
    local info=read(api.GetSearchResultInfo,row.id)
    local size=info and number(info.numMembers)
    return size and (solo and size==1 or not solo and size>1)
        and clean(info.partyGUID)==row.key and clean(info.leaderName)==row.leader
        and clean(info.isDelisted)==false and not clean(info.hasSelf)
end

function R.currentPlayer(row)
    return R.currentListing(row,true)
end
