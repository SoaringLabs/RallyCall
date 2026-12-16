local _, R = ...
function R.activity(id, name, category, level, capacity)
    return { id=id, name=name, raid=category==114,
        category=category, level=level or 0, max=capacity and capacity>0 and capacity or nil }
end

R.sortMode="latest"
R.nextSort={latest="desc", desc="asc", asc="latest"}

-- Only selected roles need a known registration count.
local function matchesRoles(counts, filters)
    local matches = true
    for role, choice in pairs(filters) do
        local n = counts and counts[role]
        if n == nil then return false, true end
        if (n > 0) ~= (choice == "has") then matches = false end
    end
    return matches
end

function R.visible(rows, pinned, mode, filters)
    local stats = {total=0, matched=0, unknown=0}
    local out,seen={},{}
    local function add(row,own)
        if not row or row.gone or seen[row.key] then return end
        local cap=row.activity.max
        if not own and cap and row.n>=cap then return end
        row.pinned=own
        seen[row.key]=true
        if not own then
            stats.total = stats.total + 1
            if filters then
                local match, unknown = matchesRoles(row.roles, filters)
                if unknown then stats.unknown = stats.unknown + 1 end
                if not match then return end
            end
            stats.matched = stats.matched + 1
        end
        out[#out+1]=row
    end
    add(pinned,true)
    for _,row in ipairs(rows) do add(row,false) end
    table.sort(out,function(a,b)
        if a.pinned~=b.pinned then return a.pinned end
        if (a.n==1)~=(b.n==1) then return b.n==1 end
        if mode=="desc" and a.n~=b.n then return a.n>b.n end
        if mode=="asc" and a.n~=b.n then return a.n<b.n end
        if a.created~=b.created then return a.created>b.created end
        return a.key<b.key
    end)
    return out, stats
end
