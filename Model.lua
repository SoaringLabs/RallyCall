local _, R = ...
local aliases = {
    [837]="黑上", [812]="黑下", [811]="深渊", [797]="通灵",
    [816]="斯坦正门", [1603]="斯坦后门", [813]="厄运东", [838]="黑龙", [1987]="海山",
}

function R.activity(id, name, category, level, capacity)
    return { id=id, name=name, short=aliases[id] or name, raid=category==114,
        category=category, level=level or 0, max=capacity and capacity>0 and capacity or nil }
end

function R.tokens(text)
    local words={}
    for word in text:lower():gmatch("%S+") do words[#words+1]=word end
    return words
end

-- Plain byte offsets remain valid when folding ASCII in UTF-8 text.
function R.highlight(text,words)
    if #words==0 then return text end
    local lower,marks=text:lower(),{}
    for _,word in ipairs(words) do
        local i,j=lower:find(word,1,true)
        if not i then return nil end
        while i do
            for k=i,j do marks[k]=true end
            i,j=lower:find(word,i+1,true)
        end
    end
    local out={}
    for i=1,#text do
        if marks[i]~=marks[i-1] then out[#out+1]=marks[i] and "|cfff7cf79" or "|r" end
        out[#out+1]=text:sub(i,i)
    end
    return table.concat(out)..(marks[#text] and "|r" or "")
end

function R.visible(rows, pinned, prefs, query, bySlots)
    local words=R.tokens(query)
    local out,seen={},{}
    local function add(row,own)
        if not row or row.gone or seen[row.key] then return end
        local cap=row.activity.max
        if not own and ((row.n==1 and not prefs.solo) or (cap and row.n>=cap)) then return end
        local marked=R.highlight(row.comment,words)
        if not own and not marked then return end
        row.text=marked or row.comment
        row.pinned=own
        row.free=cap and cap-row.n or math.huge
        seen[row.key]=true
        out[#out+1]=row
    end
    add(pinned,true)
    for _,row in ipairs(rows) do add(row,false) end
    table.sort(out,function(a,b)
        if a.pinned~=b.pinned then return a.pinned end
        if bySlots and a.free~=b.free then return a.free<b.free end
        if a.created~=b.created then return a.created>b.created end
        return a.key<b.key
    end)
    return out
end
