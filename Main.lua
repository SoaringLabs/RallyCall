local addon,R=...
BINDING_HEADER_RALLYCALL=R.L("RALLYCALL")
BINDING_NAME_RALLYCALL_TOGGLE=R.L("MAIN_WINDOW_TOGGLE_BINDING")
R.rows={}
R.selectedActivities={}
local contacted={}
local pending,dirty,late
local SEARCH_TIMEOUT=30
local changed,byResult,freshRows=nil,{},{}
local hiddenAt,resume,menuDirty,redrawPending
local combat=false
local loggedIn,firstLogin
local groupGone,entryGone
local function paused() return combat or InCombatLockdown() end

-- Bound each session history independently, including long open sessions.
local histories=setmetatable({},{__mode="k"})
function R.remember(map,key,value)
    local h=histories[map]
    if not h then h={next=1};histories[map]=h end
    if value and not map[key] then
        local old=h[h.next]
        if old and h[old]==h.next then map[old],h[old]=nil,nil end
        h[h.next],h[key]=key,h.next
        h.next=h.next%256+1
    end
    map[key]=value
end

-- A short name can refer only to this realm. Keep spaces within a character name.
local function sameLeader(a,b)
    a,b=R.clean(a),R.clean(b)
    if type(a)~="string" or a=="" or type(b)~="string" or b=="" then return false end
    if a==b then return true end
    if not GetNormalizedRealmName then return false end
    if #a>#b then a,b=b,a end
    if a:find("-",1,true) or b:sub(1,#a+1)~=a.."-" then return false end
    local ok,realm=pcall(GetNormalizedRealmName)
    realm=ok and R.clean(realm)
    return type(realm)=="string" and realm~="" and b:sub(#a+2)==realm
end

local whisperTarget, introDraft
local submittedDrafts={}
local epoch=0
local frame=R.panel
local function message(s)
    R.message=s
    R.status()
end
-- Let Blizzard handle Escape ordering without hiding the visible panel mid-fade.
local escape = CreateFrame("Frame", "RallyCallPanelEscape", frame)
escape:Hide()
table.insert(UISpecialFrames, "RallyCallPanelEscape")
local closing = R.createCloseBlocker(frame,frame:GetFrameLevel()+100)

function R.closePanel()
    if not frame:IsShown() or closing:IsShown() then return end
    closing:Show()
    escape:Hide()
    R.DS.getTooltip():Hide()
    R.DS.disappear(frame, "panel")
end
escape:SetScript("OnHide",function(self)
    if self:IsShown() or not frame:IsShown() or closing:IsShown() then return end
    if R.dismissPanelOverlay() then
        self:Show() -- Re-arm the panel for the next Escape.
    else
        R.closePanel()
    end
end)

function RallyCall_Toggle()
    if not loggedIn then return end
    if closing:IsShown() then
        closing:Hide()
        escape:Show()
        R.DS.fade(frame, 1, R.DS.motion.panel*(1-frame:GetAlpha()))
    elseif frame:IsShown() then
        R.closePanel()
    else
        frame:Show()
    end
end
SLASH_RALLYCALL1="/rally"
SlashCmdList.RALLYCALL=RallyCall_Toggle

function R.contacted(row)
    return row.leader and sameLeader(contacted[row.key], row.leader)
end
local invited, cooldown={},{}
function R.inviteState(row)
    local remaining=(cooldown[row.leader] or 0)-GetTime()
    local attempt=invited[row.key]
    local action=attempt and attempt.leader==row.leader and attempt.action
    return action, math.max(0,math.ceil(remaining))
end

function R.invite(row,expectedAction)
    local action,enabled=R.inviteAction(row)
    if not enabled or action~=expectedAction then return end
    local _,seconds=R.inviteState(row)
    if seconds>0 then return end
    if not R.currentPlayer(row) then message(R.L("LISTING_CHANGED_REFRESH_AND_TRY_AGAIN")); return end
    -- The native party API routes ordinary members' invites to the leader.
    if not pcall(C_PartyInfo.InviteUnit,row.leader) then
        message(R.L(action == "suggest" and "SUGGEST_FAILED" or "INVITE_FAILED"))
        return
    end
    R.remember(invited,row.key,{leader=row.leader,action=action})
    cooldown[row.leader]=GetTime()+5
    R.repaint(row.key)
end

function R.tell(row)
    if row.pinned or row.gone or row.delisted or not row.leader then return end
    if row.n==1 and not R.currentPlayer(row) then message(R.L("LISTING_CHANGED_REFRESH_AND_TRY_AGAIN")); return end
    if not ChatFrameUtil or not ChatFrameUtil.SendTell then message(R.L("NATIVE_WHISPER_UNAVAILABLE")); return end
    R.dismiss()
    whisperTarget={key=row.key,leader=row.leader}
    local ok=pcall(ChatFrameUtil.SendTell,row.leader)
    if not ok then
        whisperTarget=nil
        message(R.L("UNABLE_TO_OPEN_WHISPER_TRY_AGAIN_LATER"))
    else
        introDraft=nil
    end
end

-- Track the pending whisper separately from the native chat edit box.
local introSent, sending = {}, {}
local confirm
function R.cancelResend()
    if not confirm then return end
    local key = confirm.key
    confirm = nil
    if frame:IsShown() then R.repaint(key) end
end

R.chatLimit, R.chatBytes = 80, 255
function R.chatLength(text)
    return select(2, text:gsub("[^\128-\191]", ""))
end

function R.normalizeChatText(text)
    if type(text) ~= "string" then return "" end
    text = text:gsub("%c"," "):gsub("|","｜"):match("^%s*(.-)%s*$")
    return (text:gsub("^/","／"))
end

function R.introduction()
    local id = R.clean(UnitGUID("player"))
    local entries = R.db.introductions
    local text = R.normalizeChatText(type(entries)=="table" and id and entries[id])
    if #text > R.chatBytes or R.chatLength(text) > R.chatLimit then return "" end
    return text
end

function R.saveIntroduction(value)
    local id = R.clean(UnitGUID("player"))
    local text = R.normalizeChatText(value)
    if not id or #text > R.chatBytes or R.chatLength(text) > R.chatLimit then return false end
    if type(R.db.introductions) ~= "table" then R.db.introductions = {} end
    R.db.introductions[id] = text ~= "" and text or nil
    return true
end

local function pendingSend(name)
    if sending[name] then return name,sending[name] end
    if not next(sending) then return end
    for leader,request in pairs(sending) do
        if sameLeader(leader,name) then return leader,request end
    end
end

function R.introState(row)
    if not row.leader then return end
    local _, pendingReq = pendingSend(row.leader)
    if pendingReq and pendingReq.key == row.key then return "pending" end
    if confirm and confirm.key == row.key and sameLeader(confirm.leader, row.leader) then return "confirm" end
    if sameLeader(introSent[row.key], row.leader) then return "sent" end
end

local function boxText(edit)
    local text=R.clean(edit:GetText())
    if type(text)=="string" then return text end
end

local function sameDraftMessage(a,b)
    if type(a)~="string" or type(b)~="string" then return false end
    if a==b then return true end
    local trimmed=a:match("^%s*(.-)%s*$")
    return trimmed~="" and trimmed==b:match("^%s*(.-)%s*$")
end

local function markIntroduced(request)
    R.remember(introSent,request.key,request.leader)
    if frame:IsShown() then R.repaint(request.key) end
end

-- Keep the full character name separate from the message. Splitting a /w
-- command on spaces would turn part of a Forever name into message text.
local watchedBoxes = setmetatable({}, {__mode="k"})
local preparingDraft = false

local function isWhisperTo(box,leader)
    return R.clean(box:GetChatType())=="WHISPER" and sameLeader(box:GetTellTarget(),leader)
end

local function isReusableIntroDraft(box,existing)
    local draft=introDraft
    return draft and draft.box==box and existing==draft.initialText and isWhisperTo(box,draft.leader)
end

-- Enter can clear the native edit and drop focus before our Enter hook runs.
-- Keep the last valid whisper just for this frame. Focus loss alone never submits.
local function watchChatBox(box)
    if watchedBoxes[box] then return end
    local function currentDraft(self)
        if not preparingDraft and introDraft and introDraft.box==self then return introDraft end
    end
    box:HookScript("OnTextChanged",function(self)
        local draft=currentDraft(self)
        if not draft then return end
        local text=boxText(self)
        if text=="" then
            C_Timer.After(0,function()
                if introDraft==draft and boxText(self)=="" then draft.lastText=nil end
            end)
        elseif text and isWhisperTo(self,draft.leader) then
            draft.lastText=text
        else
            introDraft=nil
        end
    end)
    box:HookScript("OnEscapePressed",function(self)
        if currentDraft(self) then introDraft=nil end
    end)
    box:HookScript("OnEditFocusLost",function(self)
        local draft=currentDraft(self)
        if not draft then return end
        C_Timer.After(0,function()
            if introDraft==draft then introDraft=nil end
        end)
    end)
    box:HookScript("OnEnterPressed",function(self)
        local draft=currentDraft(self)
        if not draft then return end
        introDraft=nil
        local text=boxText(self)
        if text=="" then
            text=draft.lastText
        elseif not isWhisperTo(self,draft.leader) then
            return
        end
        if not text or text:match("^%s*/") or not text:find("%S") then return end
        if sameDraftMessage(draft.receipt,text) then
            draft.receipt=nil
            markIntroduced(draft)
            return
        end
        local submitted={key=draft.key,leader=draft.leader,text=text}
        submittedDrafts[#submittedDrafts+1]=submitted
        C_Timer.After(8,function()
            for i,item in ipairs(submittedDrafts) do
                if item==submitted then table.remove(submittedDrafts,i); break end
            end
        end)
    end)
    watchedBoxes[box]=true
end

local function openIntroDraft(name, text)
    local chat = ChatFrameUtil
    if not chat or not chat.ChooseBoxForSend or not chat.ActivateChat or not chat.GetActiveWindow then
        return nil
    end
    local active = chat.GetActiveWindow()
    local box = chat.ChooseBoxForSend()
    if not box then return nil end
    if active and active~=box and boxText(active)~="" then return nil,"INTRO_DRAFT_BUSY" end
    local existing = boxText(box)
    if existing == nil or (existing ~= "" and not isReusableIntroDraft(box, existing)) then
        return nil,"INTRO_DRAFT_BUSY"
    end
    local prevType = box.GetChatType and R.clean(box:GetChatType())
    local prevTarget = box.GetTellTarget and R.clean(box:GetTellTarget())
    local prevCursor = box.GetCursorPosition and R.clean(box:GetCursorPosition())
    local wasActive = active == box
    local function restore()
        if not wasActive and chat.GetActiveWindow() == box then
            if chat.DeactivateChat then
                pcall(chat.DeactivateChat, box)
            elseif box.ClearFocus then
                pcall(box.ClearFocus, box)
            end
        end
        if box.SetTellTarget then
            local restored = pcall(box.SetTellTarget, box, prevTarget)
            if not restored and prevTarget == nil then
                pcall(box.SetTellTarget, box, "")
            end
        end
        if box.SetChatType then
            pcall(box.SetChatType, box, prevType)
        end
        if box.SetText then
            pcall(box.SetText, box, existing)
        end
        if type(prevCursor) == "number" and box.SetCursorPosition then
            pcall(box.SetCursorPosition, box, prevCursor)
        end
        if wasActive and chat.UpdateHeader then
            pcall(chat.UpdateHeader, box)
        end
    end
    preparingDraft=true
    local ok,ready=pcall(function()
        box:SetTellTarget(name)
        box:SetChatType("WHISPER")
        chat.ActivateChat(box)
        if chat.GetActiveWindow()~=box or not isWhisperTo(box,name) then return false end
        box:SetText(text)
        if box.SetCursorPosition then box:SetCursorPosition(#text) end
        if wasActive and chat.UpdateHeader then chat.UpdateHeader(box) end
        watchChatBox(box)
        return chat.GetActiveWindow()==box and isWhisperTo(box,name) and boxText(box)==text
    end)
    if not ok or not ready then pcall(restore) end
    preparingDraft=false
    if ok and ready then return box end
end

function R.introduce(row, button)
    if not R.db.showIntro then return end
    if row.pinned or row.own or row.gone or row.delisted or not row.leader or row.leader=="" then return end
    local text = R.introduction()
    if button=="RightButton" or text=="" then
        R.editIntroduction()
        return
    end
    if button~="LeftButton" or pendingSend(row.leader) then return end
    if not R.currentListing(row) then message(R.L("LISTING_CHANGED_REFRESH_AND_TRY_AGAIN")); return end
    if not R.db.directIntro then
        R.dismiss()
        local ok,box,reason=pcall(openIntroDraft,row.leader,text)
        if not ok or not box then
            message(R.L(reason or "UNABLE_TO_OPEN_WHISPER_TRY_AGAIN_LATER"))
            return
        end
        if R.message==R.L("INTRO_DRAFT_BUSY") or R.message==R.L("UNABLE_TO_OPEN_WHISPER_TRY_AGAIN_LATER") then
            message("")
        end
        whisperTarget=nil
        introDraft={key=row.key,leader=row.leader,box=box,initialText=text,lastText=text}
        return
    end
    if R.introState(row)=="sent" then
        R.cancelResend()
        local request = {key=row.key,leader=row.leader}
        confirm = request
        R.repaint(row.key)
        C_Timer.After(4,function()
            if confirm == request then R.cancelResend() end
        end)
        return
    end
    local send = C_ChatInfo and C_ChatInfo.SendChatMessage
    if not send then message(R.L("NATIVE_WHISPER_UNAVAILABLE")); return end
    local name, key = row.leader, row.key
    local request = {key=key,leader=name,text=text}
    sending[name] = request
    R.cancelResend()
    if R.message==R.L("INTRO_FAILED") or R.message==R.L("INTRO_TIMEOUT") then message("") end
    -- One hardware click, one whisper. Never retry an unconfirmed send.
    local ok, result = pcall(send,text,"WHISPER",nil,name)
    if not ok or result==false then
        if sending[name] == request then sending[name]=nil end
        message(R.L("INTRO_FAILED"))
    else
        C_Timer.After(8,function()
            if sending[name] ~= request then return end
            sending[name]=nil
            if frame:IsShown() then R.repaint(key); message(R.L("INTRO_TIMEOUT")) end
        end)
    end
    R.repaint(key)
end

local function markContacted(name)
    if whisperTarget and sameLeader(whisperTarget.leader, name) then
        local key, leader = whisperTarget.key, whisperTarget.leader
        whisperTarget = nil
        R.remember(contacted, key, leader)
        if frame:IsShown() then R.repaint(key) end
        return
    end
    if not frame:IsShown() or paused() then return end
    local match
    for _,r in ipairs(R.rows) do
        if sameLeader(r.leader, name) then
            if match and match.key~=r.key then return end
            match=r
        end
    end
    if match then R.remember(contacted,match.key,match.leader); R.repaint(match.key) end
end

local function sent(name,text)
    name=R.clean(name)
    if type(name)~="string" or name=="" then return end
    local cleanText = R.clean(text)
    local leader,request=pendingSend(name)
    if request and cleanText==request.text then
        sending[leader]=nil
        markIntroduced(request)
        return
    end
    for i,item in ipairs(submittedDrafts) do
        if sameLeader(item.leader,name) and sameDraftMessage(cleanText,item.text) then
            table.remove(submittedDrafts,i)
            markIntroduced(item)
            return
        end
    end
    -- Some clients acknowledge during the native Enter handler. Only the
    -- originating draft may claim that receipt before the next frame.
    local draft=introDraft
    if draft and not draft.receipt and sameLeader(draft.leader,name) and sameDraftMessage(cleanText,draft.lastText) then
        draft.receipt=cleanText
        C_Timer.After(0,function()
            if draft.receipt then
                draft.receipt=nil
                markContacted(name)
            end
        end)
        return
    end
    markContacted(name)
end

function R.activeSelection()
    if not R.selected then
        if #R.selectedActivities > 0 then R.selectedActivities = {} end
        return R.selectedActivities
    end
    if R.selectedActivities[1] ~= R.selected then
        R.selectedActivities = { R.selected }
    end
    return R.selectedActivities
end

local function sameSelectionList(a, b)
    if #a ~= #b then return false end
    if #a == 0 then return true end
    if a[1].category ~= b[1].category then return false end
    local set = {}
    for _, item in ipairs(b) do set[item.id] = true end
    for _, item in ipairs(a) do
        if not set[item.id] then return false end
    end
    return true
end

local function schedule()
    R.nextRefresh=R.auto and R.selected and GetTime()+R.db.delay or nil
end
function R.setAutoRefresh(seconds)
    if seconds~=0 and seconds~=30 and seconds~=60 then return end
    local enabled=seconds~=0
    if R.auto==enabled and R.db.auto==enabled and (not enabled or seconds==R.db.delay) then return end
    if enabled then R.db.delay=seconds end
    R.auto,R.db.auto=enabled,enabled
    schedule()
    if R.syncAuto then R.syncAuto() end
end

local function clearResults()
    groupGone,entryGone=nil,nil
    R.rows,R.updated,byResult,freshRows,changed={},nil,{},{},nil
end

local function snapshot(completed, requireMatch, changes)
    local known={}
    for _,r in ipairs(R.rows) do
        known[r.key]=r
    end
    local ok,rows,missing,unreadable=pcall(R.results,R.activeSelection(),not completed and byResult or nil,changes)
    if not ok or not rows then return false,missing end
    if requireMatch and #rows==0 then return false,"empty" end
    local function retain(prev,latest)
        -- Keep solo identity and role filters stable if the player joined a group.
        local row=prev.n==1 and prev or latest or prev
        row.delisted=true
        row.areaName=nil
        row.created=prev.created
        row.sortN=prev.sortN or prev.n
        row.filterRoles=prev.filterRoles or prev.roles
        row.latest,row.recheck=nil,nil
        return row
    end
    local stamp=GetTime()
    for i,r in ipairs(rows) do
        local prev=known[r.key]
        known[r.key]=nil
        if prev and not completed and (prev.delisted or r.delisted) then
            rows[i]=retain(prev,r)
        elseif prev then
            r.fresh=prev.fresh
            if math.abs(prev.created-r.created)<2 then r.created=prev.created end
        elseif R.updated then r.fresh=stamp end
    end
    -- A removed ID may still expose a final roster even after leaving the list.
    -- A successful search replaces the snapshot, including a valid empty result.
    if not completed then
        for _,prev in pairs(known) do
            if not prev.own and not prev.gone then
                if not unreadable[prev.id] or prev.delisted or (prev.latest and prev.latest.delisted) then
                    if not prev.delisted and not prev.latest then R.captureUpdate(prev) end
                    rows[#rows+1]=retain(prev,prev.latest)
                else
                    -- A temporarily unreadable listing keeps its row, but its location is unknown.
                    if prev.latest and prev.latest.n==1 then prev.latest,prev.recheck=nil,nil end
                    if prev.areaName then
                        prev.areaName=nil
                        redrawPending=true
                    end
                    rows[#rows+1]=prev
                end
            end
        end
    end
    byResult,freshRows={},{}
    for _,row in ipairs(rows) do
        if row.id and not row.own and not row.gone then byResult[row.id]=row end
        if row.fresh then freshRows[row.key]=row end
    end
    if completed then groupGone,entryGone=nil,nil end
    local oldRows=R.rows
    R.rows=rows
    if completed then
        R.updated=stamp
    elseif not changes or redrawPending or not R.patchRows(rows,oldRows) then
        R.draw()
    end
    return true,missing
end
-- Empty and failed events have no activity ID. During overlap, give a matching
-- result a short head start and accept late matches until the original deadline.
local function deferAmbiguous(req, failed)
    if req.deferred then return end
    req.deferred=true
    C_Timer.After(2,function()
        if pending~=req or req.epoch~=epoch then return end
        if not frame:IsShown() or paused() then
            req.deferred=nil
            req.ready,req.failure=true,failed and R.L("SEARCH_FAILED") or nil
            return
        end
        pending,R.searchStart,R.manualLoading,late=nil,nil,nil,req
        if not failed then
            clearResults()
            R.updated=GetTime()
        end
        message(failed and R.L("SEARCH_FAILED_REFRESH_MANUALLY") or "")
        R.draw()
    end)
end

local function finish(errorText, fromEvent)
    local req=pending
    if not frame:IsShown() or paused() then
        if req then
            if fromEvent or not errorText then
                req.ready,req.failure=true,errorText
            else
                pending,R.searchStart,R.manualLoading=nil,nil,nil
                resume=true
            end
        elseif fromEvent then late=nil end
        return
    end
    if not req then
        if late and late.epoch~=epoch and fromEvent then late=nil; return end
        if late and fromEvent and not errorText then
            local matched,missing=snapshot(true,true)
            if matched then
                local reset=late.manual
                late=nil
                R.draw(reset)
                message(missing>0 and R.L("MISSING_COUNT"):format(missing) or "")
                if missing>0 then dirty=GetTime()+0.5 end
            end
        end
        return
    end
    if errorText and fromEvent and req.overlap then
        deferAmbiguous(req,true)
        return
    end
    local success,detail
    if not errorText then
        success,detail=snapshot(true,req.overlap)
        if detail=="foreign" then return end
        if detail=="empty" then deferAmbiguous(req,false); return end
        if not success and not req.recheck then
            req.recheck=true
            C_Timer.After(0.5,function()
                if pending==req then finish() end
            end)
            return
        end
    end
    pending,R.searchStart,R.manualLoading=nil,nil,nil
    if errorText then
        R.auto=false
        R.nextRefresh=nil
        message(R.L("ERROR_REFRESH_HINT"):format(errorText, R.L("REFRESH_MANUALLY")))
        R.draw()
        return
    end
    if success then
        R.draw(req.manual)
        if R.nextRefresh and GetTime()+1>=R.nextRefresh then schedule() end
        message(detail>0 and R.L("MISSING_COUNT"):format(detail) or "")
        if detail>0 then dirty=GetTime()+0.5 end
    else
        R.auto=false
        R.nextRefresh=nil
        message(R.L("RESULTS_UNAVAILABLE_OR_MISMATCHED_TRY_AGAIN"))
        R.draw()
    end
end

function R.request(mode)
    if not frame:IsShown() then return end
    local selection = R.activeSelection()
    if #selection == 0 then message(R.L("CHOOSE_AN_ACTIVITY_FIRST")); return end
    if pending then return end
    if paused() then resume=true;schedule();message(R.L("SEARCH_PAUSED_IN_COMBAT"));return end
    local ids = {}
    for i, item in ipairs(selection) do ids[i] = item.id end
    local req={epoch=epoch, overlap=late~=nil, manual=(mode or "manual")=="manual"}
    pending,dirty,late,changed=req,nil,nil,nil
    R.searchStart=GetTime()
    if req.manual then
        clearResults()
        R.manualLoading=true
        R.draw(true)
    end
    message("")
    schedule()
    local ok,result=pcall(C_LFGList.Search,selection[1].category,0,0,nil,false,nil,ids)
    if pending~=req then return end
    if not ok or R.clean(result)==false then finish(R.L("SEARCH_RESTRICTED"));return end
    C_Timer.After(SEARCH_TIMEOUT,function()
        if late==req then late=nil end
        if pending==req then
            finish(R.L("SEARCH_TIMEOUT"):format(SEARCH_TIMEOUT))
        end
    end)
end
-- Store only IDs. Resolve against the current character's available activities.
local recentCache
function R.recentActivities()
    if recentCache then return recentCache end
    local ids=R.db and R.db.recentActivities
    if type(ids)~="table" or not ids[1] then recentCache={}; return recentCache end
    local wanted={}
    for i=1,3 do
        local id=ids[i]
        if type(id)=="number" then wanted[id]=true end
    end
    local ok,items=pcall(R.catalog,false,wanted)
    if not ok or #items==0 then return {} end
    local byId={}
    for _,item in ipairs(items) do byId[item.id]=item end
    recentCache={}
    for i=1,3 do
        local item=byId[ids[i]]
        if item then
            recentCache[#recentCache+1]=item
            byId[item.id]=nil
        end
    end
    return recentCache
end

local function rememberActivity(id)
    local previous=R.db.recentActivities
    local ids={id}
    if type(previous)=="table" then
        for i=1,3 do
            local old=previous[i]
            if type(old)=="number" and old~=id and old~=ids[2] then ids[#ids+1]=old end
            if #ids==3 then break end
        end
    end
    R.db.recentActivities=ids
    recentCache=nil
end

function R.selectActivities(list, opts)
    R.dismiss()
    local cleanList, seen, cat = {}, {}, nil
    if type(list) == "table" then
        for _, item in ipairs(list) do
            if item and item.id and not seen[item.id] then
                if not cat then cat = item.category end
                if item.category == cat then
                    seen[item.id] = true
                    cleanList[#cleanList + 1] = item
                end
            end
        end
    end
    local current = R.activeSelection()
    if not (opts and opts.force) and sameSelectionList(current, cleanList) then return end
    epoch=epoch+1
    if #cleanList == 1 then rememberActivity(cleanList[1].id) end
    R.resetPlayerFilters()
    clearResults()
    R.selectedActivities = cleanList
    R.selected,R.nextRefresh,resume=cleanList[1],nil,nil
    dirty,R.searchStart,R.manualLoading=nil,nil,nil
    -- Detach the old search immediately. Its timer cannot finish a new request.
    if pending then late,pending=pending,nil end
    R.draw(true)
    message("")
    if R.selected then R.request(opts and opts.mode or "initial") end
end

function R.select(a, opts)
    R.selectActivities(a and {a} or {}, opts)
end
local function invalidateMenu()
    if not menuDirty or not frame:IsShown() or paused() then return end
    menuDirty,recentCache=nil,nil
    local selection = R.activeSelection()
    if #selection == 0 then R.draw() end
    R.dismiss()
    if #selection == 0 then return end
    local ok,items=pcall(R.catalog)
    if not ok or #items==0 then return end
    local byId, kept = {}, {}
    for _,a in ipairs(items) do byId[a.id] = a end
    for _,a in ipairs(selection) do
        if byId[a.id] then kept[#kept + 1] = byId[a.id] end
    end
    if #kept < #selection then
        R.selectActivities(kept)
    else
        R.selectedActivities = kept
        R.selected = kept[1]
    end
end
local function reconcileOwn()
    if not groupGone and not entryGone then return end
    for _,row in ipairs(R.rows) do
        if row.own and (entryGone or row.n>1) then row.gone=true end
    end
    groupGone,entryGone=nil,nil
end

-- Share in-flight searches across quick closes and combat.
local function resumeSearch()
    if paused() then return end
    if pending and pending.ready then
        pending.ready=nil
        finish(pending.failure,true)
    elseif resume and R.selected then
        resume=nil
        R.request("initial")
    end
end

-- Keep the highest version seen across characters, including after a rollback.
local function versionParts(version)
    if type(version)~="string" then return end
    local major,minor,patch=version:match("^(%d+)%.(%d+)%.(%d+)$")
    return tonumber(major),tonumber(minor),tonumber(patch)
end
local function newerVersion(current, previous)
    local major,minor,patch=versionParts(current)
    local a,b,c=versionParts(previous)
    if not major then return false end
    if not a then return true end
    if major~=a then return major>a end
    if minor~=b then return minor>b end
    return patch>c
end

-- Our saved variables are available before login and before the main UI exists.
local pendingNotice
local function addonLoaded(events)
    firstLogin = RallyCallDB == nil
    RallyCallDB = RallyCallDB or {}
    R.db = RallyCallDB
    R.initLocale()
    local version = R.version:gsub("^[vV]",""):gsub("%-dev$","")
    if version ~= R.L("UPDATE_VERSION") then return end
    R.updateVersion = version
    if not newerVersion(version,R.db.lastUpdateVersion) then return end
    if firstLogin then
        R.db.lastUpdateVersion = version
    else
        pendingNotice = true
        events:RegisterEvent("LOADING_SCREEN_DISABLED")
    end
end

-- The native dialog owns the invite. Only decorate it while the same listing
-- is still present in a recent search, without running a search ourselves.
local searchAt,invite,card
local function dismissInvite()
    invite=nil
    if card then card:Hide();card:ClearAllPoints() end
end
local function matchesInviteText(request,label)
    if not label or not label.GetText then return false end
    local ok,text=pcall(label.GetText,label)
    if not ok then return false end
    text=R.clean(text)
    if type(text)~="string" then return false end
    if request.title then return text==request.title end
    -- The native title can include a quest icon, friend colors and a queue warning.
    local first=text:match("^[^\n]*"):gsub("^|A.-|a","")
    first=first:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|cn[%w_]+:",""):gsub("|r","")
    if first~=request.expected then return false end
    request.title=text
    return true
end
local function invitePopup(request)
    if LFGInvitePopup and LFGInvitePopup:IsShown() then
        if not request or (request.roles and matchesInviteText(request,LFGInvitePopupText)) then return LFGInvitePopup end
    end
    if request and request.roles then return end
    local found
    for i=1,STATICPOPUP_NUMDIALOGS or 4 do
        local popup=_G["StaticPopup"..i]
        if popup and popup:IsShown() then
            local which=R.clean(popup.which)
            if which=="PARTY_INVITE" or which=="PARTY_INVITE_XREALM" then
                if not request then return popup end
                local label=popup.Text or (popup.GetTextFontString and popup:GetTextFontString())
                if matchesInviteText(request,label) then
                    if found then return end
                    found=popup
                end
            end
        end
    end
    return found
end
local function hasRecentSearch()
    if not searchAt then return false end
    local age=GetTime()-searchAt
    return age>=0 and age<5*60
end
local function tickInvite()
    if not hasRecentSearch() or not invite or invitePopup(invite)~=invite.popup then dismissInvite() end
end
local function refreshInvite(request,retry)
    if request~=invite then return end
    request.queued=nil
    if paused() or not hasRecentSearch() then return dismissInvite() end
    local popup=invitePopup(request)
    if request.popup and request.popup~=popup then return dismissInvite() end
    if popup then
        local ok,row=pcall(R.invitationListing,request)
        if not ok or not row then return dismissInvite() end
        if not card then
            card=R.createInvitationCard()
            card:SetScript("OnUpdate",tickInvite)
        end
        local shown=card:Present(popup,row)
        if shown then
            request.popup=popup
            return
        end
        if shown==nil then return dismissInvite() end
    end
    -- Retry only the first layout, never a disappearing or replaced dialog.
    if retry then
        C_Timer.After(0.15,function() refreshInvite(request) end)
    else
        dismissInvite()
    end
end
local function invitationEvent(event,name,tank,healer,damage,crossRealm,crossShard,_,guid)
    if event=="PLAYER_ENTERING_WORLD" or event=="LFG_LIST_SEARCH_FAILED" then
        searchAt=nil
        dismissInvite()
    elseif event=="PARTY_INVITE_CANCEL" or event=="GROUP_JOINED" or event=="PLAYER_REGEN_DISABLED" then
        dismissInvite()
    elseif event=="PARTY_INVITE_REQUEST" then
        dismissInvite()
        if paused() or not hasRecentSearch() then return end
        name,guid=R.clean(name),R.clean(guid)
        if type(guid)~="string" or not guid:match("^Player%-") then guid=nil end
        -- Pin the party before waiting for Blizzard to display its dialog.
        local ok,match=pcall(R.invitationMatch,name,guid)
        if not ok or not match then return end
        local roles=R.clean(tank) or R.clean(healer) or R.clean(damage)
        local template=INVITATION
        if not roles then
            if GetPartyInviteString then template=GetPartyInviteString(R.clean(crossRealm),R.clean(crossShard))
            elseif R.clean(crossRealm) then template=INVITATION_XREALM end
        end
        if not template then return end
        local request={name=name,guid=match.guid,key=match.key,ids=match.ids,roles=roles,expected=template:format(name)}
        invite=request
        C_Timer.After(0,function() refreshInvite(request,true) end)
    elseif event=="LFG_LIST_SEARCH_RESULTS_RECEIVED" or event=="LFG_LIST_SEARCH_RESULT_UPDATED"
        or event=="LFG_LIST_UPDATE_SEARCH_RESULTS" then
        if event=="LFG_LIST_SEARCH_RESULTS_RECEIVED" then searchAt=GetTime() end
        local request=invite
        if request and request.popup and not request.queued then
            if event=="LFG_LIST_SEARCH_RESULT_UPDATED" and not R.invitationAffected(request,R.clean(name)) then return end
            -- Process the first change immediately and batch subsequent bursts.
            local now=GetTime()
            local delay=math.max(0,(request.nextRefresh or 0)-now)
            request.queued=true
            C_Timer.After(delay,function()
                request.nextRefresh=GetTime()+0.15
                refreshInvite(request)
            end)
        end
    end
end

local events=CreateFrame("Frame")
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED","GROUP_LEFT",
    "PLAYER_REGEN_ENABLED","PARTY_LEADER_CHANGED","PLAYER_REGEN_DISABLED",
    "PARTY_INVITE_REQUEST","PARTY_INVITE_CANCEL","GROUP_JOINED",
    "LFG_LIST_ENTRY_EXPIRED_TIMEOUT","LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS",
    "LFG_LIST_ENTRY_CREATION_FAILED","PLAYER_ROLES_ASSIGNED","LFG_LIST_ROLE_UPDATE","LFG_LIST_SEARCH_RESULTS_RECEIVED","LFG_LIST_SEARCH_FAILED",
    "LFG_LIST_SEARCH_RESULT_UPDATED","LFG_LIST_UPDATE_SEARCH_RESULTS","LFG_LIST_ACTIVE_ENTRY_UPDATE",
    "GROUP_ROSTER_UPDATE","CHAT_MSG_WHISPER_INFORM","PLAYER_LEVEL_UP","CVAR_UPDATE","LFG_LIST_AVAILABILITY_UPDATE"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent",function(self,event,first,second,...)
    if event=="ADDON_LOADED" then
        if first==addon then
            self:UnregisterEvent(event)
            addonLoaded(self)
        end
        return
    elseif event=="LOADING_SCREEN_DISABLED" then
        self:UnregisterEvent(event)
        if pendingNotice then
            pendingNotice = nil
            R.showStartupNotice()
        end
        return
    end
    -- Both the reminder and the recruitment draft belong to the home group.
    if event=="GROUP_LEFT" and first~=nil and first~=LE_PARTY_CATEGORY_HOME then return end
    if loggedIn then
        invitationEvent(event,first,second,...)
        R.raidRulesEvent(event,first,second)
        R.recruitEvent(event,first)
    end
    if event=="PLAYER_LOGIN" then
        R.db.showIntro = R.db.showIntro ~= false
        R.db.directIntro = R.db.directIntro == true
        if type(R.db.blockedLeaders)~="table" then R.db.blockedLeaders={} end
        BINDING_HEADER_RALLYCALL=R.L("RALLYCALL")
        BINDING_NAME_RALLYCALL_TOGGLE=R.L("MAIN_WINDOW_TOGGLE_BINDING")
        if R.db.delay~=60 then R.db.delay=30 end
        R.auto=R.db.auto==true
        R.sortMode=R.nextSort[R.db.sortMode] and R.db.sortMode or "latest"
        R.db.angle=R.db.angle or 2.5
        R.initPanel()
        loggedIn=true
        if firstLogin then
            print(R.DS.colorize(R.L("RALLYCALL"),"accent").."  "..R.L("TYPE_RALLY_COMMAND"))
        end
    elseif not loggedIn then return
    elseif event=="PLAYER_REGEN_DISABLED" then
        combat=true
        changed=nil
    elseif event=="PLAYER_REGEN_ENABLED" then
        combat=false
        if frame:IsShown() then
            invalidateMenu()
            if dirty then dirty=GetTime()+0.35 end
            resumeSearch()
        end
    elseif event=="CHAT_MSG_WHISPER_INFORM" then sent(second,first)
    elseif event=="LFG_LIST_SEARCH_RESULTS_RECEIVED" then finish(nil,true)
    elseif event=="LFG_LIST_SEARCH_FAILED" then finish(R.L("SEARCH_FAILED"),true)
    elseif event=="LFG_LIST_SEARCH_RESULT_UPDATED" or event=="LFG_LIST_UPDATE_SEARCH_RESULTS" then
        if R.updated and not pending and frame:IsShown() then
            if paused() then dirty=dirty or GetTime();return end
            local id=event=="LFG_LIST_SEARCH_RESULT_UPDATED" and R.clean(first)
            if not dirty and id then changed={} end
            if not id then changed=nil
            else
                if changed then changed[id]=true end
                local row=byResult[id]
                if row then R.captureUpdate(row) end
            end
            dirty=dirty or GetTime()+0.35
        end
    elseif event=="LFG_LIST_ROLE_UPDATE" then
        if frame:IsShown() and not paused() then R.draw() end
    elseif event=="ZONE_CHANGED_NEW_AREA" or event=="ZONE_CHANGED" or event=="PLAYER_ENTERING_WORLD" then
        if frame:IsShown() and not R.manualLoading and R.needsZoneRedraw() then
            redrawPending=true
        end
    elseif event=="GROUP_ROSTER_UPDATE" or event=="LFG_LIST_ACTIVE_ENTRY_UPDATE" then
        if R.invalidateCatalog then R.invalidateCatalog() end
        recentCache=nil
        if not frame:IsShown() and not R.rows[1] then return end
        if event=="GROUP_ROSTER_UPDATE" then
            if not groupGone and not IsInGroup() then groupGone=true end
        elseif not C_LFGList.HasActiveEntryInfo() then entryGone=true end
        redrawPending=true
    elseif R.isCatalogChange(event,first) then
        if R.invalidateCatalog then R.invalidateCatalog() end
        if not menuDirty then
            menuDirty=true
            if frame:IsShown() and not paused() then C_Timer.After(0,invalidateMenu) end
        end
    end
end)
-- At most one outstanding timer, even during rapid open/close cycles.
local cleanupScheduled
local function cleanup()
    cleanupScheduled=nil
    if not hiddenAt then return end
    local age=GetTime()-hiddenAt
    if age>=30 then
        recentCache,whisperTarget,cooldown=nil,nil,{}
        R.trimRecruit()
    end
    if age>=120 then
        clearResults()
        contacted,invited,introSent={},{},{}
        introDraft,submittedDrafts=nil,{}
        R.releaseList()
        -- Return home without drawing the hidden panel or resuming a timed-out search.
        epoch=epoch+1
        R.selected,R.selectedActivities,resume,pending,late=nil,{},nil,nil,nil
        R.searchStart,R.manualLoading,R.message=nil,nil,""
        if R.clearMapReturn then R.clearMapReturn() end
        return
    end
    cleanupScheduled=true
    C_Timer.After((age<30 and 30 or 120)-age,cleanup)
end
frame:SetScript("OnHide",function()
    closing:Hide()
    escape:Hide()
    R.DS.fade(frame, 1)
    changed=nil
    hiddenAt=GetTime()
    if not cleanupScheduled then cleanupScheduled=true;C_Timer.After(30,cleanup) end
    R.closeRecruit()
    R.dismiss()
    R.nextRefresh,dirty=nil,nil
end)
frame:SetScript("OnShow",function()
    escape:Show()
    if WorldMapFrame and WorldMapFrame:IsShown() and R.clearMapReturn then
        R.clearMapReturn()
    end
    hiddenAt,redrawPending=nil,nil
    reconcileOwn()
    if R.buildPanel then R.buildPanel() end
    -- The opening draw already refreshes the welcome shortcuts.
    if R.selected then invalidateMenu()
    elseif menuDirty then menuDirty,recentCache=nil,nil end
    R.layoutPanel(true)
    R.recruitEvent("SHOW")
    R.DS.appear(frame, "panel")
    R.draw()
    R.status()
    schedule()
    resumeSearch()
end)
local elapsed=0
frame:SetScript("OnUpdate",function(_,dt)
    if closing:IsShown() then return end
    elapsed=elapsed+dt
    if elapsed<0.25 then return end
    elapsed=0
    if paused() then return end
    R.layoutPanel()
    local now=GetTime()
    local reals=R.Reals
    local dueReset = reals.resetAt and now>=reals.resetAt
    local dueRetry = reals.retryAt and now>=reals.retryAt
    local dueRefresh = reals.refreshAt and now>=reals.refreshAt
    if dueReset or dueRetry or dueRefresh then
        if dueRefresh then reals.refreshAt=nil end
        if dueRetry then reals.retryAt=nil end
        if dueReset then reals.resetAt=nil end
        R.refreshReals()
    end
    if redrawPending then reconcileOwn() end
    if dirty and now>=dirty and not pending then
        local changes=changed
        dirty,changed=nil,nil
        local ok,missing=snapshot(false,nil,changes)
        if ok then redrawPending=nil end
        if ok and R.message:find(R.L("MISSING"), 1, true) then
            message(missing>0 and R.L("MISSING_COUNT"):format(missing) or "")
        end
    end
    if next(cooldown) then
        R.updateInvites(cooldown)
        for name,untilTime in pairs(cooldown) do
            if now>=untilTime then cooldown[name]=nil end
        end
    end
    if redrawPending then redrawPending=nil;R.draw() end
    for key,r in pairs(freshRows) do
        if now-r.fresh>4 then
            r.fresh,freshRows[key]=nil,nil
            R.repaint(key)
        end
    end
    if R.nextRefresh and now>=R.nextRefresh and not pending then R.request("auto") end
    if R.searchStart then R.status() end
end)
