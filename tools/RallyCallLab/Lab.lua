local _, L = ...
local fmt = string.format
L.faces = {"当前标准字体", "GameFontNormal", "霞鹜文楷", "Rurutia (可选)", "ARKai_C"}
L.scales = {.75,.83,.97,1,1.13,1.25}
-- Synthetic examples. Truncation is allowed for descriptions and names.
L.samples = {
    {"role", "10", 14, 24, 39},
    {"count", "40/40", 15, 58, 39},
    {"button", "当前队伍", 11, 66, 24},
    {"leader", "风吹过艾尔文森林", 12, 118, 39, 1, true},
    {"level", "(55-60)", 11, 64, 32},
    {"class", "死亡骑士", 12, 68, 21},
    {"activity", "黑石深渊（竞技场） +3", 12, 120, 39, 2, true},
    {"note", "来个治疗，打完直接下一把。欢迎新手，组满就出发。", 13, 353, 34, 2, true},
}
-- Both suites use identical text, fonts and scale steps. Only the boxes change.
L.stress={}
for i,s in ipairs(L.samples) do
    L.stress[i]={unpack(s)}
    if s[1]=="leader" then L.stress[i][4]=90 end
    if s[1]=="note" then L.stress[i][4]=140 end
end
local paths={
    [3]="Interface\\AddOns\\RallyCallLab\\Fonts\\WenKai.ttf",
    [4]="Interface\\AddOns\\RurutiaSuite\\Media\\Fonts\\Rurutia.ttf",
    [5]="Fonts\\ARKai_C.ttf",
}
local function available(v)
    return not (issecretvalue and issecretvalue(v)) and v ~= nil
end
function L.font(fs, index, size)
    if index == 1 then
        return fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\ARKai_T.ttf",size,"")
    end
    if paths[index] then
        if index==4 and C_AddOns and not C_AddOns.DoesAddOnExist("RurutiaSuite") then return false end
        local ok,set=pcall(fs.SetFont,fs,paths[index],size,"")
        return ok and set and fs:GetFont()~=nil
    end
    local obj = _G[L.faces[index]]
    if not obj then return false end
    fs:SetFontObject(obj)
    return fs:GetFont() ~= nil
end

function L.environment()
    local w,h = GetPhysicalScreenSize()
    local p = UIParent
    local scale = p:GetEffectiveScale()
    local version,build,_,interface = GetBuildInfo()
    local platform = IsMacClient and IsMacClient() and "macOS" or
        IsWindowsClient and IsWindowsClient() and "Windows" or "unknown"
    return {
        fmt("RallyCallLab 0.3.0   %s   %s   %s (%s)   %s",platform,GetLocale(),version,build,interface),
        fmt("画面 %d × %d    UIParent %.1f × %.1f    缩放 %.4f    每单位 %.3f px",
            w,h,p:GetWidth(),p:GetHeight(),scale,h*scale/768),
    }
end

local function inspect(root, lines, mark)
    local factor = root:GetEffectiveScale()/UIParent:GetEffectiveScale()
    local w,h = root:GetWidth()*factor,root:GetHeight()*factor
    local fits = w<=UIParent:GetWidth() and h<=UIParent:GetHeight()
    lines[#lines+1]=fmt("主窗口 %.1f × %.1f    独立缩放 %.0f%%    有效缩放 %.4f    %s",
        w,h,root:GetScale()*100,root:GetEffectiveScale(),fits and "尺寸可容纳" or "超出屏幕尺寸")
    local view = LFGListingFrame and LFGListingFrame.ActivityView
    local comment = view and view.Comment
    local count,clipped,skipped = 0,0,0
    local input = "招募输入框未显示，打开可编辑的招募页后重新检测"
    local details = {}
    local function region(r)
        if not r:IsObjectType("FontString") or not r:IsVisible() then return end
        local cut = r:IsTruncated()
        if not available(cut) then skipped=skipped+1; return end
        count=count+1
        if not cut then return end
        local x,y,width,height = r:GetRect()
        if not (available(x) and available(y) and available(width) and available(height)) then
            skipped=skipped+1; return
        end
        clipped=clipped+1
        local ratio=r:GetEffectiveScale()/UIParent:GetEffectiveScale()
        details[#details+1]=fmt("截断 #%d   左下坐标 %.1f, %.1f    尺寸 %.1f × %.1f",
            clipped,x*ratio,y*ratio,width*ratio,height*ratio)
        if mark then mark(x*ratio,y*ratio,width*ratio,height*ratio) end
    end
    local function visit(f)
        if (f.IsForbidden and f:IsForbidden()) or not f:IsVisible() then return end
        if f==comment and f.EditBox then
            local box=f.EditBox
            local outer,inner=f:GetWidth(),box:GetWidth()
            input=fmt("招募说明   可视区 %.1f    编辑区 %.1f    提示 %.1f    %s",
                outer,inner,box.Instructions:GetWidth(),inner>outer+.5 and "编辑区较宽，检查换行" or "请核对换行")
        end
        for _,r in ipairs({f:GetRegions()}) do
            if not pcall(region,r) then skipped=skipped+1 end
        end
        for _,child in ipairs({f:GetChildren()}) do
            if not pcall(visit,child) then skipped=skipped+1 end
        end
    end
    visit(root)
    lines[#lines+1]=input
    lines[#lines+1]=fmt("可读文字 %d    检出截断 %d    跳过 %d    截断可能符合设计",count,clipped,skipped)
    for _,line in ipairs(details) do lines[#lines+1]=line end
end

function L.scan(mark)
    local lines=L.environment()
    local root=RallyCallPanel
    if not root or not root:IsVisible() then
        lines[3]="未检测到可见的 RallyCall 窗口。可独立运行样本，或先用 /rally 打开。"
    elseif not pcall(inspect,root,lines,mark) then
        lines[#lines+1]="部分控件不可读取，本次检测不完整"
    end
    local view=LFGListingFrame and LFGListingFrame.ActivityView
    local c=view and view.Comment
    if c and c.EditBox then
        local ok,metric=pcall(function()
            return fmt("原生说明 visible=%s outer=%.1f inner=%.1f hint=%.1f scroll=%.1f range=%.1f",
                tostring(c:IsVisible()),c:GetWidth(),c.EditBox:GetWidth(),c.EditBox.Instructions:GetWidth(),
                c:GetVerticalScroll(),c:GetVerticalScrollRange())
        end)
        if ok then lines[#lines+1]=metric end
    end
    return lines
end

-- One lab-owned row per fixture. Wait for layout between configurations.
local pool
local function prepare(face,scale,samples)
    pool=pool or {}
    for i,s in ipairs(samples) do
        local row=pool[i]
        if not row then
            row=CreateFrame("Frame",nil,UIParent)
            row:SetPoint("CENTER")
            row:SetAlpha(0)
            row.fonts={}
            pool[i]=row
        end
        -- Keep explicit SetFont overrides out of inherited FontObject samples.
        if row.fs then row.fs:Hide() end
        if not row.fonts[face] then
            row.fs=row:CreateFontString(nil,"ARTWORK")
            row.fonts[face]=row.fs
            row.fs:SetAllPoints()
            row.fs:SetWordWrap(s[6]==2)
            row.fs:SetMaxLines(s[6] or 1)
            if i==7 then row.fs:SetNonSpaceWrap(true) end
            if i==8 then row.fs:SetSpacing(2) end
        end
        row.fs=row.fonts[face]
        row.fs:Show()
        row:SetScale(scale)
        row:SetSize(s[4],s[5])
        row.valid=L.font(row.fs,face,s[3])
        if row.valid then row.fs:SetText(s[2]) end
        row:Show()
    end
end
local function measure(fs,s)
    local path,size=fs:GetFont()
    local width,height=fs:GetUnboundedStringWidth(),fs:GetStringHeight()
    local truncated=fs:IsTruncated()
    local cut=truncated or height>s[5]+.5 or (s[6]~=2 and width>s[4]+.5)
    return cut and (s[7] and "review" or "overflow") or "ok",
        fmt("naturalW=%.2f drawnH=%.2f box=%dx%d font=%s/%.1f truncated=%s",width,height,s[4],s[5],path,size,tostring(truncated))
end

function L.run(update,finish,stress)
    if L.running then return end
    L.running=true
    local samples=stress and L.stress or L.samples
    local lines=L.scan()
    table.insert(lines,1,stress and "模式 极限压力" or "模式 真实布局")
    local n,groups=0,#L.faces*#L.scales
    local totals={ok=0,review=0,overflow=0,skip=0}
    local function stop(reason)
        if pool then for _,row in ipairs(pool) do row:Hide() end end
        L.running=false
        local summary=fmt("%s   通过 %d   溢出 %d   需复核 %d   跳过 %d",
            reason,totals.ok,totals.overflow,totals.review,totals.skip)
        table.insert(lines,1,summary)
        finish(lines)
    end
    local function step()
        if L.cancel then return stop("环境变化，已中止") end
        if n>0 then
            for i,s in ipairs(samples) do
                local row=pool[i]
                local ok,state,detail
                if row.valid then ok,state,detail=pcall(measure,row.fs,s) end
                if not ok or not row.valid then state,detail="skip","unavailable" end
                totals[state]=totals[state]+1
                lines[#lines+1]=s[1].." "..state.." "..detail
            end
        end
        if n==groups then return stop("样本完成") end
        local face=math.floor(n/#L.scales)+1
        local scale=L.scales[n%#L.scales+1]
        n=n+1
        prepare(face,scale,samples)
        lines[#lines+1]=fmt("[%s  %.0f%%  effective=%.4f]",L.faces[face],scale*100,pool[1]:GetEffectiveScale())
        update(n,groups)
        C_Timer.After(.06,function()
            if not pcall(step) and L.running then stop("测量失败，已中止") end
        end)
    end
    L.cancel=false
    if not pcall(step) and L.running then stop("初始化失败，已中止") end
end

-- Compare consecutive snapshots in memory only. Never export names or IDs.
local priorParties, priorNames = {}, {}
local function readable(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function query(fn, ...)
    if not fn then return end
    local ok, value = pcall(fn, ...)
    if ok then return readable(value) end
end
local function playerID(v)
    v=readable(v)
    if type(v)=="string" and v:match("^Player%-%d+%-%x+$") then return v end
end
function L.leaders()
    local api=C_LFGList or {}
    local ok,_,ids=pcall(api.GetSearchResults)
    if not ok or type(readable(ids))~="table" or #ids==0 then
        print("请先搜索有多人队伍的活动，等列表加载完成。")
        return
    end
    local realm=query(GetNormalizedRealmName)
    local parties,names={},{}
    local teams,solo,skip,short,same,other,unknown,missing=0,0,0,0,0,0,0,0
    local resultID,detailID,details,matched,changed,regroup,tracked=0,0,0,0,0,0,0
    for _,id in ipairs(ids) do
        local r=query(api.GetSearchResultInfo,id)
        local n=r and readable(r.numMembers)
        if type(n)~="number" or n<1 or readable(r.isDelisted)~=false then skip=skip+1
        elseif n==1 then solo=solo+1
        else
            teams=teams+1
            local d=query(api.GetSearchResultLeaderInfo,id)
            if d then details=details+1 end
            if playerID(r.leaderGUID) then resultID=resultID+1 end
            if d and (playerID(d.guid) or playerID(d.playerGUID) or playerID(d.leaderGUID)) then
                detailID=detailID+1
            end
            local name=readable(r.leaderName)
            local key=readable(r.partyGUID)
            if type(name)~="string" or name=="" or name:find("|",1,true) then missing=missing+1
            else
                local suffix=name:match("^[^%-]+%-(.+)$")
                if not suffix then short=short+1
                elseif not realm or realm=="" then unknown=unknown+1
                elseif suffix:gsub("%s","")==realm then same=same+1
                else other=other+1 end
                if type(key)=="string" and key~="" and not key:find("|",1,true) then
                    tracked=tracked+1
                    parties[key],names[name]=name,key
                    if priorParties[key]==name then matched=matched+1
                    elseif priorParties[key] then changed=changed+1 end
                    if priorNames[name] and priorNames[name]~=key then regroup=regroup+1 end
                end
            end
        end
    end
    if tracked>0 then priorParties,priorNames=parties,names end
    local _,build=GetBuildInfo()
    local lines={
        fmt("Leader build=%s teams=%d solo=%d skipped=%d",build,teams,solo,skip),
        fmt("name short=%d local=%d other=%d unknown=%d missing=%d",short,same,other,unknown,missing),
        fmt("PlayerGUID result=%d detail=%d detailsRead=%d",resultID,detailID,details),
        fmt("tracked=%d same=%d changed=%d newParty=%d",tracked,matched,changed,regroup),
    }
    for _,line in ipairs(lines) do print(line) end
    return lines
end
