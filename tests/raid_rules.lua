-- Exercise the real settings callbacks and game event handler with a synthetic raid.
local R,frames,fire,advance,button,gear,animate,mouseDown=...
local oldRaid,oldLeader,oldCount,oldGUID=IsInRaid,UnitIsGroupLeader,GetNumGroupMembers,UnitGUID
local oldChat,oldCombat=C_ChatInfo,InCombatLockdown
local raid,leader,combat=true,true,false
local player="Player-1"
local members={player,"Old"}
local sent={}
function IsInRaid() return raid end
function UnitIsGroupLeader(unit) return unit=="player" and leader end
function GetNumGroupMembers() return #members end
function UnitGUID(unit)
    if unit=="player" then return player end
    return members[tonumber(unit:match("^raid(%d+)$"))]
end
function InCombatLockdown() return combat end
local function send(text,channel,...)
    sent[#sent+1]={text,channel,select("#",...)}
end
C_ChatInfo={SendChatMessage=send}
local function roster(...)
    members={player,...}
    fire("GROUP_ROSTER_UPDATE")
end
local function expect(...)
    assert(#sent==select("#",...), "unexpected number of raid chat messages: "..#sent)
    for i,msg in ipairs(sent) do
        assert(msg[1]==select(i,...) and msg[2]=="RAID" and msg[3]==0)
    end
    sent={}
end

local tab=button("团规")
tab:OnClick()
local save=button(R.L("RAID_SAVE"))
local page=save.parent
local fields,feedback={}
for _,w in ipairs(frames) do
    if w.parent==page and w.kind=="Font" and w.point[3]==save.point[3] then feedback=w end
    if w.parent==page and w.edit then fields[#fields+1]=w end
end
assert(page:IsShown() and #fields==5 and feedback:GetText()=="")
for i,field in ipairs(fields) do
    assert(field:GetValue()=="" and field.edit.maxLetters==80 and field.edit.maxBytes==255)
    assert(field.point[2]+field.w==page.w-15 and -field.point[3]+field.h<page.h)
end
roster("Old","Already here")
advance(4)
fields[2]:SetValue("  ")
fields[1]:SetValue(string.rep("中",81))
save:OnClick()
assert(not R.db.raidRules and feedback:GetText()==R.L("RAID_LONG"):format(1))
fields[1]:SetValue(" YY 1234 ")
assert(feedback:GetText()=="")
fields[3]:SetValue("/roll\n|")
fields[5]:SetValue("Thanks")
save:OnClick()
assert(feedback:GetText()=="")
local entry=R.db.raidRules[player]
assert(not entry.lines[2] and entry.lines[3]=="／roll ｜" and entry.lines[5]=="Thanks")
fields[3]:SetValue("draft")
button("常用"):OnClick()
tab:OnClick()
assert(fields[3]:GetValue()==entry.lines[3])
player="Alt"
button("常用"):OnClick()
tab:OnClick()
assert(fields[1]:GetValue()=="")
player="Player-1"
button("常用"):OnClick()
tab:OnClick()
assert(fields[1]:GetValue()=="YY 1234")
advance(5)
expect()
print("PASS raid rules editor, validation, sparse lines, character scope and unsaved drafts")

-- No listing, no open panel and no raid instance required.
local picker
for _,w in ipairs(frames) do if w.parent==page and w.Sync then picker=w end end
local function pick(value,outsideDrawer)
    picker:OnClick()
    for _,w in ipairs(frames) do
        if w.parent and w.parent.IsOpen and w.parent:IsOpen() and w.caption and w.caption.text==value then
            if outsideDrawer then
                -- A long press below the drawer must not dismiss it before mouse-up.
                animate(.2)
                local idle=w.bg.fill
                w:OnEnter()
                assert(w._variant=="menuItem" and w.bg.fill==idle)
                animate(R.DS.motion.row/3)
                local mid=w.bg.fill
                page.parent.over,w.parent.over=false,true
                mouseDown()
                animate(.25)
                assert(mid~=idle and mid~=w.bg.fill and w.bg.fill==table.concat({R.DS.rgba("ghostHover")},","))
                assert(page.parent:IsShown() and w.parent:IsOpen(),"menu click dismissed raid settings")
                w.parent.over=false
            end
            w:OnClick()
            return
        end
    end
    error("Missing reminder "..value)
end
assert(not R.raidReminder())
fields[4]:SetValue(string.rep("团",80))
save:OnClick()
pick("4  "..string.rep("团",80),true)
assert(R.raidReminder()==string.rep("团",80))
picker:OnClick()
animate(.2)
local menu=R.overlayStack:Top()
assert(menu~=page.parent and menu:IsOpen() and not menu.OnKeyDown)
local selected=button("4  "..string.rep("团",80))
assert(selected.parent==menu and not selected._hovered and selected._state=="active")
assert(selected.bg.fill==table.concat({R.DS.rgba("accentSoft")},","))
picker.over=true
mouseDown()
assert(menu:IsOpen())
picker.over=false
mouseDown()
animate(.25)
assert(not menu:IsShown() and R.overlayStack:Top()==page.parent,"one click should only close the picker")
picker:OnClick()
animate(.2)
assert(R.overlayStack:Dismiss())
animate(.04)
assert(R.overlayStack:Dismiss())
animate(.2)
assert(not menu:IsShown() and page.parent:IsShown() and R.raidReminder()==string.rep("团",80))
mouseDown()
animate(.25)
assert(not page.parent:IsShown() and not R.overlayStack:Top())
print("PASS raid picker trigger, outside click, repeated Escape and independent drawer dismissal")
gear:OnClick()
animate(.2)
tab:OnClick()
pick("1  YY 1234")
assert(R.raidReminder()=="YY 1234")
fields[1]:SetValue("Edited")
save:OnClick()
assert(R.raidReminder()=="YY 1234")
picker:OnClick()
animate(.2)
assert(R.overlayStack:Top()==menu)
R.panel:Hide()
assert(not R.overlayStack:Top() and not menu:IsShown())
roster("Already here","Old")
advance(4)
expect()
roster("Old","A")
advance(2)
roster("B","A","Old")
fire("PLAYER_ENTERING_WORLD",false,false)
fire("GROUP_ROSTER_UPDATE")
advance(.9)
expect()
advance(.1)
expect("YY 1234")
advance(10)
expect()
roster("C","A","B","Old")
advance(3)
expect("YY 1234")
roster("A","C","Old")
roster("A","C","Old","B")
advance(5)
expect()
print("PASS unlisted raid, burst joins, reorder, rejoin and one ordered RAID broadcast")

-- An unreadable unit must not turn the rest of the raid into new members.
roster("Old",false)
roster("Old","A","B")
advance(4)
expect()
roster("Old","Gone")
roster("Old")
advance(4)
expect()
roster("Old","Lost leader")
leader=false
advance(4)
leader=true
fire("PARTY_LEADER_CHANGED")
advance(4)
expect()
assert(not R.raidReminder())
R.setRaidReminder("YY 1234")
roster("Old","Reload")
fire("PLAYER_ENTERING_WORLD",false,true)
advance(4)
expect()
assert(not R.raidReminder())
R.setRaidReminder("YY 1234")
roster("Old","First")
advance(3)
leader=false
fire("PARTY_LEADER_CHANGED")
advance(2)
roster("Old","Not leader")
leader=true
fire("PARTY_LEADER_CHANGED")
advance(4)
expect("YY 1234")
raid=false
roster("Party")
advance(4)
raid=true
roster("Converted")
advance(4)
expect()
print("PASS no stale sends after departure, loss of leadership, reload or party conversion")

R.setRaidReminder("YY 1234")
roster("Converted","Late")
combat=true
advance(3)
expect()
combat=false
fire("PLAYER_REGEN_ENABLED")
expect("YY 1234")
fire("GROUP_LEFT")
roster("New raid")
advance(4)
expect()
assert(not R.raidReminder())
R.setRaidReminder("YY 1234")
local attempts=0
C_ChatInfo.SendChatMessage=function() attempts=attempts+1; return false end
roster("New raid","Failure")
advance(3)
fire("GROUP_ROSTER_UPDATE")
advance(4)
assert(attempts==1)
C_ChatInfo.SendChatMessage=function() attempts=attempts+1;error("blocked") end
roster("New raid","Blocked")
advance(3)
advance(4)
assert(attempts==2)
C_ChatInfo.SendChatMessage=send
roster("New raid","Pending")
R.panel:Show()
gear:OnClick()
animate(.2)
tab:OnClick()
assert(page.parent:IsShown())
pick(R.L("RAID_OFF"))
advance(5)
roster("New raid","Disabled")
advance(5)
expect()
assert(not R.raidReminder())
for _,f in ipairs(fields) do f:SetValue("") end
save:OnClick()
assert(not R.db.raidRules[player])
IsInRaid,UnitIsGroupLeader,GetNumGroupMembers,UnitGUID=oldRaid,oldLeader,oldCount,oldGUID
C_ChatInfo,InCombatLockdown=oldChat,oldCombat
print("PASS combat delay, disband, failure without retry, disabling and clearing raid rules")
