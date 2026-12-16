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

function R.visible(rows, pinned, mode, filters, groupsOnly)
    local stats = {total=0, matched=0, unknown=0}
    local out,seen={},{}
    local function add(row,own)
        if not row or row.gone or seen[row.key] then return end
        -- Keep the last roster of a delisted group in its original view.
        if groupsOnly and (row.sortN or row.n)<=1 then return end
        row.pinned=own
        seen[row.key]=true
        if not own then
            stats.total = stats.total + 1
            if filters then
                local match, unknown = matchesRoles(row.filterRoles or row.roles, filters)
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
        local an,bn=a.sortN or a.n,b.sortN or b.n
        if (an==1)~=(bn==1) then return bn==1 end
        if mode=="desc" and an~=bn then return an>bn end
        if mode=="asc" and an~=bn then return an<bn end
        if a.created~=b.created then return a.created>b.created end
        return a.key<b.key
    end)
    return out, stats
end
