local _, R = ...
function R.activity(id, name, category, level, capacity)
    return { id=id, name=name, raid=category==114,
        category=category, level=level or 0, max=capacity and capacity>0 and capacity or nil }
end

R.sortMode="latest"
R.nextSort={latest="desc", desc="asc", asc="latest"}

function R.visible(rows, pinned, mode)
    local out,seen={},{}
    local function add(row,own)
        if not row or row.gone or seen[row.key] then return end
        local cap=row.activity.max
        if not own and cap and row.n>=cap then return end
        row.pinned=own
        seen[row.key]=true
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
    return out
end
