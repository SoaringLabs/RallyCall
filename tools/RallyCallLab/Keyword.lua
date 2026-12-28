local _, L = ...
-- Read only the current result cache. Never persist queries, IDs or comments.
local function secret(v)
    return issecretvalue and issecretvalue(v)
end

local function match(text, word)
    if not (C_Intl and C_Intl.FindStringMatches) then return "NA" end
    local ok, offsets = pcall(C_Intl.FindStringMatches, text, word, 0)
    if not ok or secret(offsets) or type(offsets) ~= "table" then return "?" end
    return #offsets > 0 and "+" or "-"
end

local preview
local function show(samples, summary)
    if not preview then
        preview = CreateFrame("Frame", "RallyCallLabKeywords", UIParent)
        preview:SetSize(600, 314)
        preview:SetPoint("CENTER")
        preview:SetFrameStrata("DIALOG")
        local bg = preview:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(.03,.04,.06,.98)
        CreateFrame("Button",nil,preview,"UIPanelCloseButton"):SetPoint("TOPRIGHT")
        table.insert(UISpecialFrames, "RallyCallLabKeywords")
        preview.rows = {}
        for i=1,9 do
            local row = preview:CreateFontString(nil,"OVERLAY","GameFontHighlight")
            row:SetPoint("TOPLEFT",16,-12-(i-1)*33)
            row:SetSize(562,31)
            row:SetJustifyH("LEFT")
            preview.rows[i] = row
        end
        preview:SetScript("OnHide",function(self)
            for _,row in ipairs(self.rows) do row:SetText("") end
        end)
    end
    for i,row in ipairs(preview.rows) do
        row:SetText(i==1 and summary or samples[i-1] or "")
    end
    preview:Show()
end

function L.keyword(word)
    if word=="" then word="奶" end
    if word:find("|",1,true) or #word>48 then print("请使用简短的纯文本关键词") return end
    local api=C_LFGList
    local _, all=api.GetSearchResults()
    local _, filtered=api.GetFilteredSearchResults()
    if type(all)~="table" or type(filtered)~="table" then print("请先浏览活动") return end
    local included, seen, samples = {}, {}, {}
    local omitted, extra, tokens, plain, empty, skipped, hits, errors=0,0,0,0,0,0,0,0
    for _,id in ipairs(filtered) do included[id]=true end
    for _,id in ipairs(all) do
        seen[id]=true
        if not included[id] then omitted=omitted+1 end
        local info=api.GetSearchResultInfo(id)
        local s=info and info.comment
        if secret(s) or type(s)~="string" then skipped=skipped+1
        elseif s=="" then empty=empty+1
        else
            local token=s:match("^|K[tu]%d+|k$")~=nil
            if token then tokens=tokens+1 else plain=plain+1 end
            local result=match(s,word)
            if token then
                if result=="+" then hits=hits+1 elseif result~="-" then errors=errors+1 end
            end
            if #samples<8 then samples[#samples+1]=s end
        end
    end
    for _,id in ipairs(filtered) do if not seen[id] then extra=extra+1 end end
    local panel=LFGListFrame and LFGListFrame.SearchPanel
    local _,build=GetBuildInfo()
    local lines={
        "Keyword build="..build.." browse="..tostring(LFGBrowseFrame~=nil).." box="..tostring((panel and panel.SearchBox or LFGListSearchBox)~=nil),
        ("all=%d filtered=%d omitted=%d extra=%d"):format(#all,#filtered,omitted,extra),
        ("tokens=%d other=%d empty=%d skipped=%d"):format(tokens,plain,empty,skipped),
        ("Intl positive=%s negative=%s tokenHits=%d unresolved=%d"):format(match("来个奶","奶"),match("来个奶","矿"),hits,errors)
    }
    local marks={}
    for i,s in ipairs(samples) do marks[i]=match(s,word) end
    lines[5]="sample Intl: "..table.concat(marks," ")
    show(samples,"关键词「"..word.."」  按行匹配  "..table.concat(marks,"  "))
    for _,line in ipairs(lines) do print(line) end
    return lines
end
