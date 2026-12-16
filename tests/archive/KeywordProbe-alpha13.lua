local _,R=...

-- Inspect the existing cache only. Never write names, result IDs, tokens or queries.
local function cacheCounts(fn)
    if type(fn)~="function" then return end
    local ok,total,ids=pcall(fn)
    if not ok or type(R.clean(ids))~="table" then return end
    local set={}
    for _,id in ipairs(ids) do
        if type(R.clean(id))=="number" then set[id]=true end
    end
    return {total=type(R.clean(total))=="number" and total or nil,count=#ids},set
end

local function apiNames()
    local names={}
    for k,v in pairs(C_LFGList) do
        if type(k)=="string" and type(v)=="function" then
            local name=k:lower()
            if name:find("search") or name:find("filter") or name:find("match")
                or name:find("text") or name:find("keyword") or name:find("comment") then
                names[#names+1]=k
            end
        end
    end
    table.sort(names)
    return names
end

local function probe()
    if not R.db or not R.selected or not R.updated or R.searchStart or R.message~="" then
        print("集结号 请先选择副本，等刷新成功后再输入 /rcprobe")
        return
    end
    local raw,rawIDs=cacheCounts(C_LFGList.GetSearchResults)
    local filtered,filteredIDs=cacheCounts(C_LFGList.GetFilteredSearchResults)
    local sample={activity=R.selected.id,raw=raw,filtered=filtered,rows=#R.rows,
        plain=0,protected=0,empty=0,unavailable=0,pinned=0,words=#R.tokens(R.query)}
    if rawIDs then sample.inCache=0 end
    if filteredIDs then sample.inFiltered=0 end

    -- R.visible updates render attributes. Use separate tables to leave the UI untouched.
    local rows={}
    for i,row in ipairs(R.rows) do
        rows[i]=setmetatable({}, {__index=row})
        if rawIDs and rawIDs[row.id] then sample.inCache=sample.inCache+1 end
        if filteredIDs and filteredIDs[row.id] then sample.inFiltered=sample.inFiltered+1 end
    end
    local ok,pin=pcall(R.pin,R.selected,rows)
    sample.pinReadable=ok
    if not ok then pin=nil end
    local before=R.visible(rows,pin,"",false)
    for _,row in ipairs(before) do
        local kind=row.pinned and "pinned" or row.nativeComment and "protected"
            or row.commentUnavailable and "unavailable" or row.comment=="" and "empty" or "plain"
        sample[kind]=sample[kind]+1
    end
    local after,skipped=R.visible(rows,pin,R.query,false)
    sample.before, sample.after, sample.skipped=#before,#after,skipped
    if sample.words>0 then sample.matches=#after-skipped-sample.pinned end
    local report=R.db.keywordProbe or {samples={}}
    report.apis=apiNames()
    report.samples[#report.samples+1]=sample
    if #report.samples>12 then table.remove(report.samples,1) end
    R.db.keywordProbe=report
    print(("集结号 筛选前 %d 条，明文 %d，受保护 %d，空白 %d，不可读 %d，置顶 %d"):format(
        #before,sample.plain,sample.protected,sample.empty,sample.unavailable,sample.pinned))
    if sample.words>0 then
        print(("集结号 %d 个关键词，明文命中 %d，跳过受保护 %d，筛选后 %d 条"):format(
            sample.words,sample.matches,skipped,#after))
    else
        print("集结号 未检测到关键词。可在集结号搜索框输入文字后再运行 /rcprobe")
    end
    print("集结号 已采样，输入 /reload 保存。")
end

SLASH_RALLYCALLPROBE1="/rcprobe"
SlashCmdList.RALLYCALLPROBE=probe
