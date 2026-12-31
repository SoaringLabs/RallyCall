local _, R = ...
function R.activity(id, name, category, level, capacity)
    return { id=id, name=name, raid=category==114,
        category=category, level=level or 0, max=capacity and capacity>0 and capacity or nil }
end

function R.activityLevelLabel(a)
    local lo,hi=a.suggestedMin,a.suggestedMax
    if not lo or not hi then return "" end
    return lo==hi and ("(%d)"):format(lo) or ("(%d-%d)"):format(lo,hi)
end

R.sortMode="latest"
R.nextSort={latest="desc", desc="asc", asc="latest"}

-- The last raid option includes all higher counts.
R.raidRoleCaps = { TANK = 2, HEALER = 4 }

-- Only selected roles need a known registration count.
local function matchesRoles(counts, filters)
    local matches = true
    for role, choice in pairs(filters) do
        local n = counts and counts[role]
        if n == nil then return false, true end
        if type(choice) == "number" then
            if math.min(n, R.raidRoleCaps[role]) ~= choice then matches = false end
        elseif (n > 0) ~= (choice == "has") then
            matches = false
        end
    end
    return matches
end

-- Forever supplies the complete two-part name in one field. Keep it intact.
function R.canBlockLeader(row)
    return row and not row.own and not row.pinned and not row.delisted and not row.gone
        and row.n>1 and type(row.leader)=="string" and row.leader~=""
        and not row.leader:find("|",1,true)
end

function R.blocked(row)
    return not row.own and (row.sortN or row.n)>1 and R.db and R.db.blockedLeaders
        and R.db.blockedLeaders[row.leader]==true
end

function R.visible(rows, pinned, mode, filters, groupsOnly, singleActivityOnly)
    local stats = {total=0, matched=0, unknown=0, blocked=0, multi=0}
    local out,seen={},{}
    local function add(row,own)
        if not row or row.gone or seen[row.key] then return end
        -- Keep the last roster of a delisted group in its original view.
        if groupsOnly and (row.sortN or row.n)<=1 then return end
        row.pinned=own
        seen[row.key]=true
        if not own then
            if R.blocked(row) then
                stats.blocked = stats.blocked + 1
                return
            end
            stats.total = stats.total + 1
            if filters then
                local match, unknown = matchesRoles(row.filterRoles or row.roles, filters)
                if unknown then stats.unknown = stats.unknown + 1 end
                if not match then return end
            end
            -- Only count groups that toggling this filter would actually change.
            if row.multiActivity then
                stats.multi = stats.multi + 1
                if singleActivityOnly then return end
            end
            stats.matched = stats.matched + 1
        end
        out[#out+1]=row
    end
    add(pinned,true)
    for _,row in ipairs(rows) do add(row,false) end
    table.sort(out,function(a,b)
        if a.pinned~=b.pinned then return a.pinned end
        local an,bn=a.sortN or a.n,b.sortN or b.n
        if (an==1)~=(bn==1) then return bn==1 end
        if mode=="desc" and an~=bn then return an>bn end
        if mode=="asc" and an~=bn then return an<bn end
        if a.created~=b.created then return a.created>b.created end
        return a.key<b.key
    end)
    return out, stats
end

-- Counts describe the whole activity, independent of the current selection.
function R.players(rows, pinned, classes, roles)
    local candidates, counts = {}, {}
    for _, row in ipairs(rows) do
        if (row.sortN or row.n)==1 and not row.gone then
            candidates[#candidates+1]=row
            -- Keep the live role selection when the search also contains our listing.
            if row.own and (not pinned or pinned.key~=row.key) then pinned=row end
        end
    end
    if pinned and pinned.n~=1 then pinned=nil end
    local ordered, stats=R.visible(candidates,pinned,"latest")
    local out={}
    stats.matched=0
    for _,row in ipairs(ordered) do
        if row.pinned then
            out[#out+1]=row
        else
            local class=row.class
            -- Each set of counts reflects only the opposite filter.
            local classMatch=not next(classes) or classes[class]
            local match=not next(roles)
            for role,n in pairs(row.roles) do
                if n>0 then
                    if classMatch then counts[role]=(counts[role] or 0)+1 end
                    if roles[role] then match=true end
                end
            end
            if match and class then counts[class]=(counts[class] or 0)+1 end
            if match and classMatch then
                out[#out+1]=row
                stats.matched=stats.matched+1
            end
        end
    end
    return out,stats,counts
end
