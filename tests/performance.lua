-- lua5.1 tests/run.lua <addon directory> perf [baseline]
local R,frames,fire,advance,requests,baseline=...
-- Isolated test VM only. Never force garbage collection in the game.
local function heap()
    collectgarbage("collect")
    return math.floor(collectgarbage("count")+.5)
end
local api=C_LFGList
local members,activityReads,draws=0,0,0
local player,activity=api.GetSearchResultPlayerInfo,api.GetActivityInfoTable
api.GetSearchResultPlayerInfo=function(...)
    members=members+1
    return player(...)
end
api.GetActivityInfoTable=function(...)
    activityReads=activityReads+1
    return activity(...)
end
local ids={}
for i=1,100 do ids[i]=i end
api.GetSearchResults=function() return #ids,ids end
api.GetSearchResultInfo=function(id)
    return {partyGUID="raid"..id,numMembers=40,activityIDs={838},leaderName="leader"..id,age=id}
end
local function countRows()
    local count,first=0
    for _,w in ipairs(frames) do
        if w.syncVisual and w.row then
            count=count+1
            if w.row.id==1 then first=w end
        end
    end
    return count,first
end
local done="LFG_LIST_SEARCH_RESULTS_RECEIVED"
print("login UI objects",#frames,"test VM KB",heap())
RallyCall_Toggle()
local draw=R.draw
R.draw=function(...) draws=draws+1;return draw(...) end
local before=#frames
local raid=R.activity(838,"团本",114,60,40)
R.select(raid)
fire(done)
local n,first=countRows()
print("100x40: bound rows, new UI objects, member reads, activity reads",n,#frames-before,members,activityReads,"test VM KB",heap())
assert(first and #R.rows==100)
local view=first.parent.parent
local previous=draws
fire("CHAT_MSG_WHISPER_INFORM",nil,"leader1")
print("whisper full draws",draws-previous)
local whisperDraws=draws-previous
view:OnMouseWheel(-88)
local last
for _,w in ipairs(frames) do if w.row and w.row.id==100 then last=w end end
assert(last and last.syncVisual)
last:OnEnter()
last:OnLeave()
local total=#frames
for i=1,100 do RallyCall_Toggle();RallyCall_Toggle() end
assert(#frames==total and #requests==1)
RallyCall_Toggle()
advance(121)
print("rows after 121s hidden",#R.rows,"test VM KB",heap())
if baseline then return end
assert(n<=16 and members==40 and activityReads<=2 and whisperDraws==0)
assert(#R.rows==0 and countRows()==0 and #requests==1)
RallyCall_Toggle()
assert(not R.selected and not R.searchStart and #requests==1)
assert(R.db.recentActivities[1]==838)
local welcome
for _,w in ipairs(frames) do
    if type(w.texture)=="string" and w.texture:find("RallyValley.blp",1,true) then welcome=w.parent end
end
assert(welcome and welcome:IsShown(), "sleep must reopen on the welcome page")
R.select(raid)
assert(#requests==2 and requests[2]==838)
fire(done)
assert(#R.rows==100)
print("PASS viewport, lazy roster, local whisper, 100 reopens and sleep")

-- An interrupted search should consume its result once, only when visible.
local info=api.GetSearchResultInfo
local reads=0
local comment="new"
api.GetSearchResultInfo=function(id)
    reads=reads+1
    local result=info(id)
    result.comment=comment
    result.age=id+GetTime()-121
    return result
end
R.request("auto")
RallyCall_Toggle()
previous=draws
fire(done)
fire("CHAT_MSG_WHISPER_INFORM",nil,"leader2")
fire("LFG_LIST_SEARCH_RESULT_UPDATED",1)
advance(1)
assert(reads==0 and draws==previous)
RallyCall_Toggle()
assert(reads==100 and #requests==3 and R.rows[1].comment==comment)
local _,top=countRows()
assert(top)
local old=top.row
comment="updated"
reads,previous=0,draws
fire("LFG_LIST_SEARCH_RESULT_UPDATED",1)
advance(.5)
assert(reads==1 and draws==previous and top.row~=old and top.row.comment==comment)
print("PASS hidden callbacks, in-flight reuse and incremental note change")

-- A recycled result ID cannot supply a roster or receive a stale click.
local saved=top.row
local beforeMembers=members
api.GetSearchResultInfo=function(id)
    local result=info(id)
    result.partyGUID="other"
    return result
end
R.loadRoster(R.rows[2])
assert(members==beforeMembers and R.rows[2].lazyRoster)
api.GetSearchResultInfo=info
top.action:OnMouseDown("LeftButton")
view:OnMouseWheel(-88)
assert(not top.action.target and top.row~=saved)
view:OnMouseWheel(88)
assert(top.row==saved)
print("PASS recycled result ID and virtual button target safety")

R.setAutoRefresh(30)
previous=draws
fire("PLAYER_REGEN_DISABLED")
for i=1,100 do
    fire("LFG_LIST_SEARCH_RESULT_UPDATED",1)
    fire("GROUP_ROSTER_UPDATE")
end
advance(35)
assert(#requests==3 and draws==previous and members==beforeMembers)
fire("PLAYER_REGEN_ENABLED")
advance(.5)
assert(#requests==4)
fire(done)
R.setAutoRefresh(0)
previous=draws
for i=1,100 do fire("GROUP_ROSTER_UPDATE") end
advance(.5)
assert(draws==previous+1)
print("PASS combat suppression, single resume and roster burst coalescing")

local history={}
for i=1,1000 do R.remember(history,"k"..i,true) end
local size=0
for _ in pairs(history) do size=size+1 end
assert(size==256 and history.k1000 and not history.k1)
local stable=#frames
for i=1,60 do
    R.request("auto")
    fire(done)
    advance(30)
end
assert(#frames==stable and countRows()<=15)
print("PASS bounded history, stable UI pool for 60 refreshes over 30 simulated minutes")

-- A burst must not decode forty members per duplicate notification.
local start=members
for i=1,100 do fire("LFG_LIST_SEARCH_RESULT_UPDATED",1) end
advance(.5)
assert(members-start<=40)
local oldRequests=#requests
R.request("auto")
RallyCall_Toggle()
advance(31)
assert(#requests==oldRequests+1 and not R.searchStart and #R.rows==100)
advance(88)
RallyCall_Toggle()
assert(#requests==oldRequests+2)
fire(done)
RallyCall_Toggle()
advance(119)
assert(#R.rows==100 and R.selected)
advance(1)
assert(#R.rows==0 and not R.selected)
print("PASS duplicate update burst and quick reopen resetting idle deadline")

-- Both pools stay bounded independently even after switching tabs at depth.
for i=101,500 do ids[i]=i end
local readPlayer=api.GetSearchResultPlayerInfo
api.GetSearchResultPlayerInfo=function(id,index)
    local member=readPlayer(id,index)
    member.areaName=id%2==1 and ("Zone "..id) or nil
    return member
end
api.GetSearchResultInfo=function(id)
    local result=info(id)
    result.numMembers=1
    return result
end
RallyCall_Toggle()
assert(#requests==oldRequests+2)
R.select(raid)
fire(done)
local tab
for _,w in ipairs(frames) do
    if w.caption and w.caption.text=="查找玩家" then tab=w end
end
tab:OnClick()
local playerCount,playerRow=countRows()
assert(playerCount==15 and playerRow.invite and #R.rows==500)
assert(playerRow.area.text=="Zone 1")
local playerView=playerRow.parent.parent
stable=#frames
for i=1,488 do playerView:OnMouseWheel(-1) end
local found=false
for _,w in ipairs(frames) do
    if w.row and w.invite then
        local id=w.row.id
        assert(w.area.text==(id%2==1 and ("Zone "..id) or "—"),"wrong zone after scrolling")
        if id==500 then found=true end
    end
end
assert(found and #frames==stable)
local previousScroll=playerView:GetVerticalScroll()
RallyCall_Toggle()
advance(30)
RallyCall_Toggle()
assert(playerView:GetVerticalScroll()==previousScroll and #R.rows==500)
api.GetSearchResultPlayerInfo=readPlayer
print("PASS 500 players, recycled zones, bottom row, stable scroll pool and short close")

-- Reopening the selector reuses its catalog. Revalidate after availability
-- changes, and resolve just the saved IDs on the welcome page.
R.select(nil)
local startReads=activityReads
R.menu()
local catalogReads=activityReads-startReads
assert(catalogReads>0)
R.menu()
R.menu()
assert(activityReads==startReads+catalogReads)
R.menu()
fire("LFG_LIST_AVAILABILITY_UPDATE")
advance(0)
local afterInvalidation=activityReads
assert(afterInvalidation-startReads-catalogReads<catalogReads)
R.menu()
assert(activityReads>afterInvalidation)
R.menu()
print("PASS catalog reuse, selective recent lookup and invalidation")

-- A hidden timeout or combat must not restart a search after sleep.
R.select(raid)
fire(done)
R.setAutoRefresh(30)
R.request("manual")
local beforeSleep=#requests
RallyCall_Toggle()
advance(30)
advance(90)
fire("PLAYER_REGEN_DISABLED")
RallyCall_Toggle()
fire("PLAYER_REGEN_ENABLED")
fire(done)
advance(61)
assert(R.auto and not R.nextRefresh and not R.selected and not R.manualLoading)
assert(#requests==beforeSleep and #R.rows==0)
R.select(raid)
assert(#requests==beforeSleep+1 and R.nextRefresh==GetTime()+30)
print("PASS sleep returns home, preserves auto preference and waits for a selection")

-- Multi-activity search (5 activities, 100 groups) keeps pooled rows & reads bounded.
R.setAutoRefresh(0)
local oldSearch = api.Search
local multiCalls = 0
api.Search = function(cat,_,_,_,_,_,searchIds)
    multiCalls = multiCalls + 1
    assert(#searchIds == 5 and cat == 2)
    requests[#requests+1] = searchIds[1]
end
local oldInfoFn = api.GetSearchResultInfo
local multiIds = {837, 812, 811, 816, 797}
local multiActs = {}
for i, id in ipairs(multiIds) do multiActs[i] = R.activity(id, "副本"..id, 2, 55, id==837 and 10 or 5) end
local hundred = {}
for i = 1, 100 do hundred[i] = i end
api.GetSearchResults = function() return #hundred, hundred end
api.GetSearchResultInfo = function(id)
    local acts = (id % 3 == 0) and {837, 812} or (id % 3 == 1) and {811, 816, 797} or {812}
    return { partyGUID="m"..id, numMembers=4, activityIDs=acts, leaderName="mlead"..id, age=id }
end
local beforeMultiFrames, beforeMultiMembers = #frames, members
R.selectActivities(multiActs)
fire(done)
assert(multiCalls == 1 and #R.rows == 100 and countRows() <= 16 and members == beforeMultiMembers)
local steadyFrames = #frames
for _ = 1, 10 do
    R.request("auto")
    fire(done)
    advance(1)
end
assert(multiCalls == 11 and #frames == steadyFrames and countRows() <= 16)
RallyCall_Toggle()
advance(121)
assert(#R.rows == 0 and #R.activeSelection() == 0)
api.Search = oldSearch
api.GetSearchResultInfo = oldInfoFn
print("PASS multi-activity 5x100 pooled rows, zero member reads, stable pool and sleep cleanup")

-- Reals burst coalescing across all 12 supported dungeons (83 flags) keeps queries bounded.
do
    local oldAvail, oldCurrency, oldQuest, oldDate = api.GetAvailableActivities, C_CurrencyInfo, C_QuestLog, C_DateAndTime
    local all12 = {797,810,811,812,813,814,815,816,837,1603,1978,1979}
    local flagReads = 0
    api.GetAvailableActivities = function(cat) return cat == 2 and all12 or oldAvail(cat) end
    C_CurrencyInfo = { GetCurrencyInfo = function() return { quantity = 10, iconFileID = 133799 } end }
    C_QuestLog = { IsQuestFlaggedCompleted = function() flagReads = flagReads + 1; return false end }
    C_DateAndTime = { GetSecondsUntilDailyReset = function() return 3600 end }
    RallyCall_Toggle()
    R.invalidateCatalog()
    R.menu()
    local menu
    for _,w in ipairs(frames) do
        if w.realHeader and w.footer and w:IsOpen() then menu = w; break end
    end
    assert(menu and menu.realHeader:IsShown() and flagReads == 83)
    for _=1,20 do menu:OnEvent("QUEST_LOG_UPDATE") end
    assert(flagReads == 83)
    advance(0.25)
    assert(flagReads == 166, "20 QUEST_LOG_UPDATE events must coalesce to 83 flag reads")
    for _=1,5 do
        menu:OnEvent("CURRENCY_DISPLAY_UPDATE", 3469)
        menu:OnEvent("LOOT_CLOSED")
    end
    advance(0.25)
    assert(flagReads == 249)
    advance(0.25)
    assert(flagReads == 332, "0.5s delayed retry after loot/currency")
    advance(1.0)
    assert(flagReads == 332)
    for _=1,10 do menu:OnEvent("BAG_UPDATE_DELAYED") end
    assert(flagReads == 332)
    local row
    for _,w in ipairs(frames) do
        if w.activity and w.activity.id == 816 and w.checkBox then row = w; break end
    end
    for _=1,10 do row:OnClick() end
    assert(flagReads == 332)
    R.dismiss()
    for _=1,20 do menu:OnEvent("QUEST_LOG_UPDATE") end
    advance(1.0)
    assert(flagReads == 332)
    RallyCall_Toggle()
    api.GetAvailableActivities, C_CurrencyInfo, C_QuestLog, C_DateAndTime = oldAvail, oldCurrency, oldQuest, oldDate
    print("PASS Reals 12-dungeon 20-event burst coalescing, 0.5s retry, bag/check silence and close cancel")
end
