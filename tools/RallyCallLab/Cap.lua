-- Read the same cache at three layers. Keep party identities in memory only.
local _, L = ...
local function safe(v)
    if not (issecretvalue and issecretvalue(v)) then return v end
end

local previous, pending
local function capture(source, category, ids, save)
    local api, frame = C_LFGList, LFGBrowseFrame
    local total, raw = api.GetSearchResults()
    local count, filtered = api.GetFilteredSearchResults()
    if type(safe(raw))~="table" or type(safe(filtered))~="table" or type(safe(frame.results))~="table" then
        print("Lab: 搜索缓存不可读")
        return
    end
    local _,build=GetBuildInfo()
    local lines={("Cap build=%s source=%s category=%d ids=%s"):format(build,source,category,table.concat(ids,","))}
    local info, wanted, parties, foreign = {}, {}, {}, 0
    for _,id in ipairs(ids) do wanted[id]=true end
    local function summarize(label,n,list,baseline)
        local solo,team,offSolo,offTeam,unknown,diff=0,0,0,0,0,0
        local seen={}
        for _,id in ipairs(list) do
            if not info[id] then
                local ok,r=pcall(api.GetSearchResultInfo,id)
                info[id]=ok and safe(r) or false
            end
            local r=info[id]
            local size=r and safe(r.numMembers)
            local off=r and safe(r.isDelisted)
            if type(size)~="number" or size<1 then unknown=unknown+1
            elseif size==1 then
                solo=solo+1
                if off then offSolo=offSolo+1 end
            else
                team=team+1
                if off then offTeam=offTeam+1 end
                local key=safe(r.partyGUID)
                if not baseline and off==false and key and key~="" then parties[key]=true end
            end
            if not baseline and r then
                local hit=false
                for _,a in ipairs(safe(r.activityIDs) or {}) do
                    if wanted[safe(a)] then hit=true end
                end
                if not hit then foreign=foreign+1 end
            end
            seen[id]=true
            if baseline and not baseline[id] then diff=diff+1 end
        end
        for id in pairs(baseline or {}) do if not seen[id] then diff=diff+1 end end
        lines[#lines+1]=("%s %s/%d solo=%d team=%d off=%d/%d unknown=%d diff=%d"):format(
            label,tostring(safe(n)),#list,solo,team,offSolo,offTeam,unknown,diff)
        return seen
    end
    local all=summarize("raw",total,raw)
    local subset=summarize("filtered",count,filtered,all)
    summarize("panel",frame.totalResults,frame.results,subset)
    local key=lines[1]:gsub("source=%w+ ","")
    local same,added,lost=0,0,0
    if previous and previous.key==key then
        for p in pairs(parties) do
            if previous.parties[p] then same=same+1 else added=added+1 end
        end
        for p in pairs(previous.parties) do if not parties[p] then lost=lost+1 end end
    end
    lines[5]=("unmatched=%d comparable=%s same=%d added=%d lost=%d"):format(
        foreign,tostring(previous~=nil and previous.key==key),same,added,lost)
    previous={key=key,parties=parties}
    save(lines)
    print("Lab",source,category,#ids)
    for i=2,#lines do print(lines[i]) end
end

function L.cap(mode,save)
    local f=LFGBrowseFrame
    if pending then print("Lab: 请等待本次搜索结束") return end
    if not f or not f:IsVisible() or f.searching or f.searchFailed then
        print("Lab: 请打开官方浏览页，刷新成功后再试") return
    end
    local category=f.CategoryDropdown:GetValue()
    if not category or category<=0 then return end
    local selected=f.ActivityDropdown.selectedValues
    if #selected==0 then selected=LFGUtil_GetFilteredActivities(category) end
    local ids={}
    for i,id in ipairs(selected) do ids[i]=id end
    if #ids==0 then print("Lab: 没有可查询活动") return end
    if mode=="" then return capture("snapshot",category,ids,save) end
    if mode~="test" then print("/rclab cap 或 /rclab cap test") return end
    if InCombatLockdown() then print("Lab: 战斗中暂停") return end
    local listener=CreateFrame("Frame")
    pending=listener
    local function finish(reason)
        if pending~=listener then return end
        pending=nil
        listener:UnregisterAllEvents()
        listener:SetScript("OnEvent",nil)
        if reason then print("Lab",reason) return end
        capture("direct",category,ids,save)
    end
    listener:RegisterEvent("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    listener:RegisterEvent("LFG_LIST_SEARCH_FAILED")
    listener:SetScript("OnEvent",function(self,event)
        self:UnregisterAllEvents()
        if event=="LFG_LIST_SEARCH_FAILED" then finish("搜索失败") return end
        C_Timer.After(0,function() finish() end)
    end)
    local ok,result=pcall(C_LFGList.Search,category,0,0,nil,false,nil,ids)
    if not ok or result==false then finish("搜索受限") return end
    C_Timer.After(15,function() finish("搜索超时") end)
end
