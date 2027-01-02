local addonName, R = ...
local DS = R.DS
R.version = C_AddOns and C_AddOns.GetAddOnMetadata(addonName, "Version") or ""

-- SoaringUI creates an 18-unit clear button inside inputs and select triggers.
-- Keep its left edge clear of the text and its right edge clear of the arrow.
local function sizeClearButton(control, inset)
    local clear = control.clearBtn
    clear:SetSize(DS.size.controlXs, DS.size.controlXs)
    clear:ClearAllPoints()
    clear:SetPoint("RIGHT", control, "RIGHT", -inset, 0)
end

function R.createSelectTrigger(parent, opts)
    local trigger = DS.createSelectTrigger(parent, opts)
    sizeClearButton(trigger, 22)
    return trigger
end

local PANEL_W = 972
local ROW_H, NOTE_INSET = 36, 1
local TITLE_H, HEAD_H, LIST_H, FOOTER_H = 38, 24, 13 * ROW_H, 32
local QUERY_H = TITLE_H
local TITLE_CONTROL_Y = (TITLE_H - DS.size.controlSm) / 2
local LIST_Y = TITLE_H + QUERY_H + HEAD_H + 1
local FOOTER_Y = LIST_Y + LIST_H + 1
local PANEL_H = FOOTER_Y + FOOTER_H + 2
local BODY_W, BODY_H = PANEL_W - 2, PANEL_H - 2
local LIST_W = BODY_W - 10

-- Shared column geometry guarantees pixel-aligned header and rows.
local actionW = 2 * 58 + DS.space.sm
local whisperW -- Set after choosing the locale, without moving the note column.
local actionX = LIST_W - DS.space.lg - actionW
local activityW = 120
local numberW, numberGap, leaderW = 58, 8, 118
local numberX = 14 + activityW + numberGap
local leaderX = numberX + numberW + numberGap
local teamX, teamW = leaderX + leaderW + DS.space.sm, 3 * DS.size.roleSlot
local noteX = teamX + teamW + DS.space.sm
local COLS = {
    activity    = { x = 14,  w = activityW  },
    number      = { x = numberX, w = numberW  },
    leader      = { x = leaderX, w = leaderW },
    composition = { x = teamX, w = teamW },
    note        = { x = noteX, w = actionX - noteX - DS.space.lg },
    action      = { x = actionX, w = actionW },
}

local players = false
local playerActionX = LIST_W - DS.space.lg - 134
local playerAreaX, playerAreaW = 398, 108
local playerNoteX = playerAreaX + playerAreaW + DS.space.md
local PLAYER = {
    activity={x=14,w=110}, leader={x=126,w=146}, number={x=272,w=48},
    composition={x=320,w=78}, area={x=playerAreaX,w=playerAreaW},
    note={x=playerNoteX,w=playerActionX-playerNoteX-10}, action={x=playerActionX,w=134},
}
local ROLES = {}
-- Initialized after the client or development locale is selected.
local english

local tip = DS.getTooltip()
local blockMenu

local detailRoles = { "TANK", "HEALER", "DAMAGER", "NONE" }
local memberColumns = {
    {offset=DS.size.detailIcon + DS.space.xs, width=42, color="textSecondary"},
    {at=0.30, width=68},
    {at=0.63, width=40, align="RIGHT", color="textSecondary"},
    {at=1, offset=-34, width=34, align="RIGHT", color="accentBright"},
}
local raidColumns = {
    {width=72}, {at=0.5, offset=-44, width=30, align="RIGHT"},
    {at=0.5, offset=14, width=72}, {at=1, offset=-30, width=30, align="RIGHT"},
}

local function measureWidth(fs)
    return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0
end

local function categoryKey(id)
    for _, c in ipairs(R.categories) do
        if c.id == id then return c.key end
    end
end

local function categoryLabels()
    local labels = {}
    for i, category in ipairs(R.categories) do labels[i] = R.L(category.key) end
    return labels
end

local function classLabel(class)
    local name = R.nativeName(LOCALIZED_CLASS_NAMES_MALE[class]) or R.L("UNKNOWN")
    return "|cff" .. DS.classHex(class) .. name .. "|r"
end

local function addRoster(row)
    if #row.members == 0 then return end
    tip:AddDivider(7, 5)
    if row.activity.raid then
        if not row.raidClasses then
            local counts, classes = {}, {}
            for _, member in ipairs(row.members) do
                local class = member.class or "UNKNOWN"
                if not counts[class] then classes[#classes+1] = class end
                counts[class] = (counts[class] or 0) + 1
            end
            table.sort(classes)
            row.raidClasses,row.raidCounts=classes,counts
        end
        local classes,counts=row.raidClasses,row.raidCounts
        for i=1,#classes,2 do
            local a, b = classes[i], classes[i+1]
            tip:AddColumns(raidColumns, {classLabel(a), tostring(counts[a]), b and classLabel(b), b and tostring(counts[b])})
        end
        return
    end

    -- Keep the server's order within each role. Missing assignments stay visible.
    local previous
    for _, role in ipairs(detailRoles) do
        for _, member in ipairs(row.members) do
            local assigned = ROLES[member.role] and member.role or "NONE"
            if assigned == role then
                local gap = previous and previous ~= role and DS.space.xs or 0
                tip:AddColumns(memberColumns, {
                    ROLES[role] or R.L("UNASSIGNED"), classLabel(member.class),
                    R.L("LEVEL_VALUE"):format(member.level or "?", R.L("TEXT_17")), member.leader and R.L("LEADER") or "",
                }, DS.media.roleAtlas[role], gap)
                previous = role
            end
        end
    end
end

local function fitsGroupCap(n, cap)
    -- A cross-listed party may already exceed the smaller dungeon's limit.
    return cap and n <= cap
end

local function groupSize(row, activity)
    if fitsGroupCap(row.n, activity.max) then
        return row.n .. "/" .. activity.max
    end
end

local function showRowTooltip(b)
    if blockMenu and blockMenu:IsOpen() then return end
    local row = b.row
    if not row then return end
    if b.intro and b.intro:IsShown() and b.intro._hovered and b.intro._enabled then
        local text = R.introduction()
        tip:Begin(b.intro, {anchor="LEFT",minWidth=256,maxWidth=300})
        tip:AddTitle(R.L("INTRO_TITLE").."  ·  "..UnitName("player"),"accentBright")
        tip:AddLine(text~="" and text or R.L("INTRO_EMPTY"),"textPrimary",{wrap=true,spacing=3,padTop=6})
        tip:AddDivider(6,6)
        local state = R.introState(row)
        local hint = text=="" and "INTRO_WRITE" or state=="pending" and "INTRO_PENDING"
            or not R.db.directIntro and "INTRO_DRAFT_TIP"
            or (state=="sent" or state=="confirm") and "INTRO_AGAIN" or "INTRO_TIP"
        tip:AddLine(R.L(hint),"accent",{style="caption"})
        tip:Finish()
        return
    end
    tip:Begin(b, { anchor = "RIGHT", minWidth = 268, maxWidth = 340 })
    tip:AddTitle(row.activity.name .. "  ·  " .. (row.leader or R.L("UNKNOWN_LEADER")), "textPrimary")
    if not row.unknownAge then
        local mins = math.max(0, math.floor((GetTime() - row.created) / 60))
        tip:AddLine(R.L("PUBLISHED_MINUTES_AGO"):format(mins), "textMuted", { style = "caption", padTop = 2 })
    end
    if row.comment ~= "" then
        tip:AddDivider(6, 6)
        -- Pass intact native protected comment tokens directly without wrapping markup.
        tip:AddLine(row.comment, "textPrimary", { style = "body", wrap = true, spacing = 3 })
    end

    if players then
        local roles={}
        for _,key in ipairs(detailRoles) do
            if (row.roles[key] or 0)>0 then roles[#roles+1]=ROLES[key] end
        end
        tip:AddLine(classLabel(row.class) .. "  " .. table.concat(roles," / "), "textSecondary")
        if row.areaName and R.clean(b.area:IsTruncated()) then
            tip:AddLine(row.areaName,"textSecondary",{wrap=true})
        end
        local attempt=R.inviteState(row)
        if attempt then tip:AddLine(R.L(attempt=="suggest" and "SUGGEST_ATTEMPT" or "INVITE_ATTEMPT"), "success") end
    else
        R.loadRoster(row)
        addRoster(row)
    end

    local introduced = not players and R.introState(row)=="sent"
    local hasFooter = #row.names > 1 or R.contacted(row) or introduced
    if hasFooter then
        tip:AddDivider(6, 6)
    end
    if #row.names > 1 then
        local matched, other = row.matchedActivities, row.otherNames
        if matched and other and #matched > 0 and #matched + #other == #row.names then
            local labels = {}
            for i, activity in ipairs(matched) do
                local size = not players and row.mixedCaps and groupSize(row, activity)
                labels[i] = size and (activity.name .. " " .. size) or activity.name
            end
            tip:AddLine(R.L("MATCHED_ACTIVITIES_LINE"):format(table.concat(labels, R.L("LIST_SEPARATOR"))), "accentBright", { style = "caption", wrap = true, spacing = 2, padTop = 2 })
            if #other > 0 then
                tip:AddLine(R.L("OTHER_ACTIVITIES_LINE"):format(table.concat(other, R.L("LIST_SEPARATOR"))), "textMuted", { style = "caption", wrap = true, spacing = 2, padTop = 2 })
            end
        else
            tip:AddLine(R.L("SELECTED_ACTIVITIES"):format(table.concat(row.names, R.L("LIST_SEPARATOR"))), "accentDim", { style = "caption", wrap = true, spacing = 2 })
        end
    end
    if R.contacted(row) then
        tip:AddLine(players and R.L("WHISPER_SENT_TO_THIS_PLAYER") or R.L("LEADER_CONTACTED"), "success", { style = "caption" })
    end
    if introduced then
        tip:AddLine(R.L("INTRO_SENT"), "success", {style="caption"})
    end
    if not players and R.canBlockLeader(row) then
        tip:AddLine(R.L("BLOCK_HINT"), "textMuted", {style="caption",padTop=4})
    end
    tip:Finish()
end

-- Row widgets are recycled as sorting and search results change.
local dimmed = {}
local function maskAlpha(row)
    if row.delisted then return 0 end
    if dimmed[row.key] then return 0.51 end
    return 0
end

-- Recycled portraits can change class without allocating another texture.
local function setPortrait(icon,key)
    icon:SetShown(key~=nil)
    if not key then return end
    local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[key]
    if coords then
        icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        icon:SetTexCoord(unpack(coords))
    else
        icon:SetTexture("Interface\\Icons\\ClassIcon_"..key)
        icon:SetTexCoord(0,1,0,1)
    end
end

local function playerDetails(b)
    b.area=DS.createText(b, {
        x=PLAYER.area.x, y=0, w=PLAYER.area.w, h=ROW_H,
        style="meta", wrap=true, maxLines=2,
    })
    if b.area.SetNonSpaceWrap then b.area:SetNonSpaceWrap(true) end
    b.portrait=DS.createClassIcon(b,{size=20})
    b.portrait:ClearAllPoints()
    b.portrait:SetPoint("LEFT",126,0)
    b.me=DS.createSurface(b,{y=12,w=20,h=16,bg="bgInput",border="accentDim"})
    DS.createText(b.me,{x=0,y=0,w=20,h=16,style="caption",align="CENTER",color="accentBright",text=R.L("ME")})
    b.icons={}
    for _,role in ipairs(detailRoles) do
        if DS.media.roleAtlas[role] then
            b.icons[role]=DS.createRoleIcon(b,{role=role,size=DS.size.roleIcon})
        end
    end
end

local function paintInvite(b,row)
    local used,seconds=R.inviteState(row)
    local action,available=R.inviteAction(row)
    local invite, cooling = b.invite, seconds > 0
    invite.inviteAction = action
    invite:SetIconShown(used and not cooling)
    invite:SetLabel(cooling and seconds.."s" or R.L(action == "suggest" and "SUGGEST_INVITE" or "INVITE"))
    -- Keep the countdown highlighted but non-interactive. SoaringUI owns its colors.
    invite:SetState(cooling and "active" or not available and "disabled" or used and "contacted" or "default")
    invite:SetControlEnabled(not cooling and available or false)
end

local function paintPlayer(b,row)
    local muted=row.delisted
    local level=row.members[1] and row.members[1].level
    b.number:SetText(level and level>0 and tostring(level) or "—")
    b.area:SetText(row.areaName or "—")
    DS.setTextColor(b.area,muted and "delistedText" or row.areaName and "textSecondary" or "textFaint")
    setPortrait(b.portrait,row.class)
    b.portrait:SetDesaturated(muted)
    b.leader:SetWidth(row.pinned and 90 or 116)
    b.me:SetShown(row.pinned)
    if row.pinned then
        b.me:ClearAllPoints()
        b.me:SetPoint("LEFT",158+math.min(90,b.leader:GetStringWidth()),0)
    end
    local x=320
    for _,key in ipairs(detailRoles) do
        local icon=b.icons[key]
        if icon then
            local shown=(row.roles[key] or 0)>0
            icon:SetShown(shown)
            if shown then
                icon:ClearAllPoints()
                icon:SetPoint("LEFT",x,0)
                icon:SetDesaturated(muted)
                x=x+24
            end
        end
    end
    b.action:SetShown(not muted and not row.pinned)
    b.invite:SetShown(not muted and not row.pinned)
    if not muted and not row.pinned then paintInvite(b,row) end
end

local rowStyles = {
    normal = { bg="rowBg", hover="rowHover" },
    fresh = { bg="rowFresh", hover="rowFreshHover", accent="rowAccentFresh" },
    pinned = { bg="rowPinned", hover="rowPinnedHover", accent="rowAccentPinned", text="textPrimary", divider="borderRowPinned" },
    dimmed = { bg="rowBg", text="textSecondary" },
    delisted = { bg="rowDelisted", text="delistedText" },
    preview = { bg="rowBg", text="textSecondary", accent="accent" },
}

local function styleResultRow(b, style, hovered, instant)
    local hot = hovered and style.hover ~= nil
    -- Use the same cells and hover palette as SoaringUI Table. Only the
    -- activity cell follows row ink; the other columns have semantic colors.
    if b.rowStyle ~= style then
        b.rowStyle = style
        instant = true
        if style.text then
            b.cells = nil
            DS.setTextColor(b.activity, style.text)
        else
            b.cells = b.activityCells
        end
        DS.setFill(b.divider, style.divider or "borderRow")
        b.accent:SetAccent(style.accent)
        -- Allocate status layers only when this slot first needs them.
        if style.bg ~= "rowBg" and not b.statusBg then
            b.statusBg = DS.addFill(b, style.bg, "BACKGROUND", -1)
        end
        if b.statusBg then DS.setFill(b.statusBg, style.bg) end
        if style == rowStyles.fresh or style == rowStyles.pinned then
            b.statusHover = b.statusHover or DS.addFill(b, style.hover, "BACKGROUND", 1)
            DS.setFill(b.statusHover, style.hover)
        end
        b.bg:SetShown(style == rowStyles.normal)
    end
    b._hovered = hot
    b:ApplyStyle(instant)
    if b.statusHover then
        DS.fade(b.statusHover, hot and style ~= rowStyles.normal and 1 or 0, instant and 0 or DS.motion.row)
    end
end

local function rowWidget(parent,solo,activityFilter)
    local cols=solo and PLAYER or COLS
    local b = DS.createButton(parent, {
        x=0, y=0, w=LIST_W, h=ROW_H, align="LEFT", variant="menuItem", colorMotion="row",
    })
    b.caption:Hide()
    b:EnableMouse(true)
    b._rowHover = false
    b._kind = "normal"

    b.divider = DS.addDivider(b, "HORIZONTAL", { color = "borderRow" })
    b.accent = DS.addAccentBar(b, 2, 3)
    b.dimMark = DS.addAccentBar(b, 3, (ROW_H - 18) / 2)

    b.activity = DS.createText(b, {
        x = cols.activity.x,
        y = 0,
        w = cols.activity.w,
        h = ROW_H,
        wrap = true, maxLines = 2,
        style = "meta",
        color = "textSecondary",
    })
    if b.activity.SetNonSpaceWrap then b.activity:SetNonSpaceWrap(true) end
    b.activityCells = { b.activity }
    b.note = DS.createText(b, {
        x = cols.note.x,
        y = NOTE_INSET,
        w = cols.note.w,
        h = ROW_H - 2 * NOTE_INSET,
        style = "body", size = 12,
        color = "textPrimary",
        wrap = true,
        maxLines = 2,
        spacing = 2,
        valign = "MIDDLE",
    })

    b.number = DS.createText(b, {
        x = cols.number.x, y = 0, w = cols.number.w, h = ROW_H,
        style = "partySize", size = 14,
    })

    b.statusX = cols.action.x + cols.action.w/2 - 28
    b.statusTag = DS.createText(b, {
        x = b.statusX + 18, y = 0, w = 43, h = ROW_H,
        style = "caption", color = "delistedStatus", text = R.L("DELISTED"),
    })

    if solo then
        playerDetails(b)
        b.number:SetJustifyH("CENTER")
    else
        b.composition = DS.createRoleCounts(b, {
            x = cols.composition.x, y = 0, w = cols.composition.w, h = ROW_H,
        })
    end

    b.leader = DS.createText(b, {
        x = solo and 153 or cols.leader.x,
        y = 0,
        w = cols.leader.w,
        h = ROW_H,
        style = "meta",
        color = "textPrimary",
    })

    local function overAction()
        return b.action._hovered or b.secondary._hovered
    end
    local function syncVisual(refreshActivity, instant)
        local menuTarget = blockMenu and blockMenu:IsOpen() and blockMenu.widget == b and b.row and b.row.key == blockMenu.key
        -- A hide or rebind can run before child buttons receive OnLeave.
        local hovered = not instant and (b._rowHover or overAction() or menuTarget) or false
        local preview = not solo and activityFilter.preview and b.row and b.row.multiActivity and not b.row.pinned
        local dimmedAlpha = b.row and maskAlpha(b.row) or 0
        local alpha = preview and math.max(dimmedAlpha, 0.56) or dimmedAlpha
        local seconds = instant and 0 or DS.motion.row
        DS.fade(b.mask, alpha, seconds)
        b.dimMark:SetAccent(not preview and dimmedAlpha > 0 and "accentDim" or nil)
        if refreshActivity and b.row then
            local extra = #b.row.names - 1
            local color = preview and "accentBright" or b.row.delisted and "delistedText" or "accentDim"
            b.activity:SetText(b.row.activity.name .. (extra > 0 and " " .. DS.colorize("+"..extra, color) or ""))
        end
        local style = preview and rowStyles.preview or b.row and b.row.delisted and rowStyles.delisted
            or alpha > 0 and rowStyles.dimmed or rowStyles[b._kind]
        styleResultRow(b, style, hovered, instant)
        local secondary = b.secondary
        local rowDimmed = alpha > 0
        local opacity = preview and 0.45 or (rowDimmed and 0.76 or 1)
        secondary:SetParentHovered(hovered and not preview, rowDimmed)
        b.action:SetParentHovered(hovered and not preview, rowDimmed)
        -- Apply new contact states on muted rows without a hover transition.
        if instant or (refreshActivity and rowDimmed) then
            secondary:ApplyStyle(true)
            b.action:ApplyStyle(true)
        end
        DS.fade(secondary, opacity, seconds)
        DS.fade(b.action, opacity, seconds)
    end
    b.syncVisual = syncVisual

    local function actionButton(x,width,label,handler)
        return DS.createButton(b, {
            x = x,
            y = (ROW_H - DS.size.controlSm) / 2,
            w = width,
            h = DS.size.controlSm,
            variant = "rowAction",
            colorMotion = "row",
            pressFeedback = true,
            textStyle = "caption",
            label = label,
            icon = "check",
            iconSize = solo and 10 or 9,
            iconGap = solo and 4 or 3,
            iconShown = false,
            fallbackTextW = 22,
            onMouseDown = function(self)
                if not self._enabled then return end
                self.target = b.row
                self.targetLeader = b.row and b.row.leader
                self.targetAction = self.inviteAction
            end,
            onClick = function(self, button)
                local row = b.row
                if self.target == row and row and self.targetLeader == row.leader and self._enabled then
                    handler(row,self.targetAction,button)
                end
                self.target = nil
            end,
            onEnter = function()
                syncVisual()
                showRowTooltip(b)
            end,
            onLeave = function(self)
                tip:HideFor(self)
                syncVisual()
                if b._rowHover or overAction() then showRowTooltip(b) else tip:HideFor(b) end
            end,
        })
    end
    b.action=actionButton(solo and playerActionX+2 or actionX,solo and (english and 64 or 54) or whisperW,R.L("WHISPER"),function(row) R.tell(row) end)
    if solo then
        b.invite=actionButton(playerActionX+(english and 72 or 62),english and 60 or 70,R.L("INVITE"),R.invite)
    else
        b.intro=actionButton(actionX+whisperW+DS.space.sm,actionW-whisperW-DS.space.sm,R.L("INTRO"),function(row,_,button)
            R.introduce(row,button)
        end)
        b.intro:RegisterForClicks("LeftButtonUp","RightButtonUp")
    end
    b.secondary = b.invite or b.intro
    local function releaseContact(self)
        self.target = nil
        tip:HideFor(self)
    end
    b.action:HookScript("OnHide", releaseContact)
    b.secondary:HookScript("OnHide", releaseContact)

    b.mask = DS.createSurface(b, { bg = "dimMask" })
    b.mask:SetPoint("TOPLEFT", 3, 0)
    -- Dim the entire background, keeping the whisper control independently legible.
    b.mask:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    b.mask:SetFrameLevel((b.composition or b.me):GetFrameLevel() + 1)
    b.action:SetFrameLevel(b.mask:GetFrameLevel() + 1)
    b.secondary:SetFrameLevel(b.mask:GetFrameLevel()+1)
    b.mask:EnableMouse(false)
    b.mask:SetAlpha(0)
    if not solo then b:RegisterForClicks("LeftButtonUp","RightButtonUp") end
    b:SetScript("OnMouseDown", function(self, button)
        self.pressedKey = self.row and not self.row.delisted and self.row.key
        self.pressedLeader = button=="RightButton" and self.row and self.row.leader
    end)
    b:SetScript("OnClick", function(self, button)
        local key,leader = self.pressedKey,self.pressedLeader
        self.pressedKey,self.pressedLeader = nil,nil
        if button=="RightButton" and not solo and R.canBlockLeader(self.row)
            and self.row.key==key and self.row.leader==leader then
            R.confirmBlock(self)
            return
        end
        if button ~= "LeftButton" or not key or not self.row or self.row.delisted or self.row.key ~= key then return end
        R.remember(dimmed,key,not dimmed[key] or nil)
        syncVisual()
    end)
    b:SetScript("OnEnter", function()
        b._rowHover = true
        syncVisual()
        showRowTooltip(b)
    end)
    b:SetScript("OnLeave", function()
        b._rowHover = false
        syncVisual()
        if not overAction() then tip:HideFor(b) end
    end)
    b:HookScript("OnHide", function()
        b.pressedKey, b.pressedLeader = nil, nil
        b._rowHover = false
        b.action.target, b.secondary.target = nil, nil
        syncVisual(false, true)
        tip:HideFor(b.secondary)
        tip:HideFor(b)
    end)

    return b
end

local function showsTeam(activity)
    return activity ~= nil and (activity.category == 2 or activity.raid)
end

local function contactLeft()
    return R.db.showIntro and actionX or actionX + actionW - whisperW
end

local function positionNote(label, x, inset)
    local right = contactLeft()
    if label.noteX == x and label.noteRight == right then return end
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", x, -inset)
    label:SetWidth(right - x - DS.space.lg)
    label.noteX, label.noteRight = x, right
end

local function paint(b, row, showTeam, descriptionX)
    local rebound = not row or not b.row or b.boundKey ~= row.key or b.boundLeader ~= row.leader
    if rebound then
        b.boundKey, b.boundLeader = row and row.key, row and row.leader
        b._rowHover = false
        b.pressedKey, b.pressedLeader = nil, nil
        -- Let SoaringUI settle a press or hover before binding a new target.
        if b.row then
            b.action:Hide()
            b.secondary:Hide()
            tip:HideFor(b)
        end
    end
    if rebound or b.row~=row then
        b.action.target, b.secondary.target = nil, nil
    end
    b.row = row
    if blockMenu and blockMenu:IsOpen() and blockMenu.widget == b
        and (not row or row.key ~= blockMenu.key or row.leader ~= blockMenu.nameKey) then
        blockMenu:Hide()
    end
    if not row then
        tip:HideFor(b)
        b:Hide()
        return
    end
    b:Show()

    local current = row.pinned == true
    if b.intro then
        local width = current and R.db.showIntro and actionW or whisperW
        if b.action:GetWidth()~=width then b.action:SetButtonWidth(width) end
        if b.showIntro~=R.db.showIntro then
            b.showIntro=R.db.showIntro
            local left = contactLeft()
            b.action:SetPoint("TOPLEFT",left,-(ROW_H-DS.size.controlSm)/2)
            b.statusX = left + (b.showIntro and actionW or whisperW)/2 - 28
            b.statusTag:SetPoint("TOPLEFT",b.statusX+18,0)
            if b.statusIcon then b.statusIcon:SetPoint("TOPLEFT",b.statusX,-(ROW_H-14)/2) end
        end
    end
    b._kind = current and "pinned" or (row.fresh and "fresh" or "normal")

    local muted = row.delisted == true

    -- Preserve intact native protected comment tokens without wrapping markup.
    if not b.invite then positionNote(b.note, descriptionX, NOTE_INSET) end
    b.note:SetText(row.comment ~= "" and row.comment or DS.colorize(R.L("NO_RECRUITMENT_NOTE"), muted and "delistedText" or "textFaint"))
    DS.setTextColor(b.note, muted and "delistedText" or "textPrimary")
    DS.setTextColor(b.number, muted and "delistedText" or "countText")
    if muted and not b.statusIcon then
        b.statusIcon = DS.createIcon(b, "delisted", {
            x = b.statusX, y = (b:GetHeight() - 14) / 2, size = 14, color = "delistedStatus",
        })
    end
    if b.statusIcon then b.statusIcon:SetShown(muted) end
    b.statusTag:SetShown(muted)
    if not b.invite then
        b.action:SetShown(not muted)
        b.number:SetText(groupSize(row, row.activity) or R.L("PLAYER_COUNT"):format(row.n))
        b.composition:SetCounts(showTeam and showsTeam(row.activity) and row.roles, muted)
    end
    if muted and row.leader and row.leader ~= "" then
        b.leader:SetText(DS.colorize(row.leader, "delistedText"))
    elseif row.leader and row.leader ~= "" then
        b.leader:SetText("|cff" .. DS.classHex(row.class) .. row.leader .. "|r")
    else
        b.leader:SetText(DS.colorize("—", muted and "delistedText" or "textFaint"))
    end

    local sent = R.contacted(row)
    local canWhisper = not current and not row.delisted and row.leader ~= nil and row.leader ~= ""
    if current then
        b.action:SetIconShown(false)
        b.action:SetLabel(R.L("CURRENT_GROUP"))
        b.action:SetState("pinned")
        b.action:SetControlEnabled(false)
    elseif not canWhisper then
        b.action:SetIconShown(false)
        b.action:SetLabel(R.L("WHISPER"))
        b.action:SetState("disabled")
        b.action:SetControlEnabled(false)
    elseif sent then
        b.action:SetIconShown(true)
        b.action:SetLabel(R.L("WHISPER"))
        b.action:SetState("contacted")
        b.action:SetControlEnabled(true)
    else
        b.action:SetIconShown(false)
        b.action:SetLabel(R.L("WHISPER"))
        b.action:SetState("default")
        b.action:SetControlEnabled(true)
    end

    if b.intro then
        local state = R.introState(row)
        local enabled = canWhisper and not row.own and not row.gone
        b.intro:SetShown(R.db.showIntro and not muted and not current)
        b.intro:SetControlEnabled(enabled)
        b.intro:SetIconShown(state=="sent")
        b.intro:SetLabel(R.L(state=="confirm" and "INTRO_CONFIRM" or state=="pending" and "INTRO_PENDING" or "INTRO"))
        b.intro:SetState(not enabled and "disabled" or state=="sent" and "contacted" or state=="confirm" and "active" or "default")
        if tip:IsOwned(b.intro) then
            if b.intro._enabled then showRowTooltip(b) else tip:HideFor(b.intro) end
        end
    end
    if b.invite then paintPlayer(b,row) end
    b.syncVisual(true, rebound)
    if tip:IsOwned(b) then showRowTooltip(b) end
end

-- Main Window
local frame = DS.createSurface(UIParent,{name="RallyCallPanel"})
R.panel = frame
frame:Hide()
local mini, positionMini, launcher
local function createLauncher(db)
    local b = DS.createSurface(UIParent,{kind="Button",name="RallyCallLauncher",w=98,h=DS.size.controlLg})
    b:SetFrameStrata("MEDIUM")
    b:SetClampedToScreen(true)
    b:RegisterForDrag("LeftButton")
    local plate = b:CreateTexture(nil, "BACKGROUND")
    plate:SetAllPoints(b)
    plate:SetTexture("Interface\\AddOns\\RallyCall\\RallyPlate.tga")
    local logo = DS.createLogo(b, 24)
    logo:ClearAllPoints()
    logo:SetPoint("CENTER", b, "LEFT", 16, 0)
    local title = DS.createText(b, {
        x=32, y=0, w=62, h=DS.size.controlLg, align="CENTER", size=14, text=R.L("RALLYCALL"),
    })

    -- Fractions of the available travel keep all four edges reachable after resizing.
    local function bounds()
        return math.max(1, UIParent:GetWidth()-b:GetWidth()), math.max(1, UIParent:GetHeight()-b:GetHeight())
    end
    local function coordinates()
        return db.launcherX or .26, db.launcherY or .24
    end
    local function position()
        local w, h = bounds()
        local x, y = coordinates()
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x*w, -y*h)
    end
    b:RegisterEvent("DISPLAY_SIZE_CHANGED")
    b:RegisterEvent("UI_SCALE_CHANGED")
    b:SetScript("OnEvent", position)
    position()

    local function highlight(on)
        local shade = on and 1 or .87
        plate:SetVertexColor(shade, shade, shade)
        title:SetTextColor(1, on and .97 or .88, on and .84 or .65)
    end
    highlight(false)
    b:SetScript("OnEnter", function() highlight(true) end)
    b:SetScript("OnLeave", function() highlight(false) end)
    b:SetScript("OnMouseDown", function() b.wasDragged = false end)
    b:SetScript("OnClick", function()
        if not b.wasDragged then RallyCall_Toggle() end
    end)
    b:SetScript("OnDragStart", function()
        b.wasDragged = true
        local startX, startY = GetCursorPosition()
        local x, y = coordinates()
        local w, h = bounds()
        local scale = UIParent:GetEffectiveScale()
        b:SetScript("OnUpdate", function()
            local cx, cy = GetCursorPosition()
            db.launcherX = math.max(0, math.min(1, x+(cx-startX)/scale/w))
            db.launcherY = math.max(0, math.min(1, y+(startY-cy)/scale/h))
            position()
        end)
    end)
    local function stop()
        b:SetScript("OnUpdate", nil)
    end
    b:SetScript("OnDragStop", stop)
    b:SetScript("OnHide", function()
        stop()
        highlight(false)
    end)
    function b:ResetPosition()
        db.launcherX, db.launcherY = nil, nil
        position()
    end
    return b
end


-- Keep only the shell and launchers alive until the first open.
local function characterLabel()
    local _, token = UnitClass("player")
    local level = R.L("LEVEL_VALUE"):format(UnitLevel("player"), R.L("TEXT_17"))
    return UnitName("player").."  ·  "..level.." "..classLabel(token)
end

-- Block clicks until the exit animation has released the underlying controls.
function R.createCloseBlocker(parent,level)
    local blocker=DS.createSurface(parent)
    blocker:SetAllPoints(parent)
    blocker:SetFrameLevel(level)
    blocker:EnableMouse(true)
    blocker:EnableMouseWheel(true)
    blocker:Hide()
    return blocker
end

local function dialogHeader(dialog)
    local header=DS.createSurface(dialog,{x=1,y=1,w=dialog:GetWidth()-2,h=DS.layout.header,bg="bgTitlebar"})
    DS.addDivider(header,"HORIZONTAL",{})
    return header
end

local function createNoticeShell(parent, overlay, w)
    local shade
    if overlay then
        shade = DS.createSurface(parent,{x=0,y=0,w=BODY_W,h=BODY_H,bg="bgShadow"})
        shade:EnableMouse(true)
        shade:EnableMouseWheel(true)
    else
        -- Center the standalone notice without covering or blocking the game.
        shade = DS.createSurface(parent)
        shade:SetFrameStrata("DIALOG")
        shade:SetPoint("CENTER",parent,"CENTER")
        shade:SetSize(1,1)
    end
    shade:Hide()
    local dialog = DS.createSurface(shade,{w=w,h=1,bg="bgFrame",border="borderFrame",corners=true})
    dialog:EnableMouse(true)
    return shade,dialog,dialogHeader(dialog)
end

-- Reserve the right-hand actions before laying out status text or a draft summary.
function R.createFooterActions(parent, opts)
    local inset, gap, h = DS.space.xl, DS.space.md, DS.size.controlMd
    local top = opts.top or 0
    local y = top + (parent:GetHeight() - top - h) / 2
    local primaryW, secondaryW = 100, 80
    local primaryX = parent:GetWidth() - inset - primaryW
    local secondaryX = primaryX - gap - secondaryW
    local function action(x, w, variant, label, onClick)
        return DS.createButton(parent, {
            x=x, y=y, w=w, h=h, variant=variant, textStyle="control",
            label=R.L(label), onClick=onClick,
        })
    end
    return {
        primary = action(primaryX, primaryW, "primary", opts.primary, opts.onPrimary),
        secondary = action(secondaryX, secondaryW, "secondary", opts.secondary, opts.onSecondary),
        auxiliary = action(inset, secondaryW, "ghost", opts.auxiliary, opts.onAuxiliary),
        contentLeft = inset + secondaryW + gap,
        contentRight = secondaryX - gap,
    }
end

local function createIntroEditor(parent, onSaved)
    local shade=DS.createDialog(parent,{w=420,h=296,padding=0,border="borderFrame",stack=R.overlayStack})
    local dialog=shade.face
    local header=dialogHeader(dialog)
    local title = DS.createText(header,{x=14,y=0,w=214,h=DS.layout.header,style="body",color="accentBright"})
    DS.createText(header,{x=230,y=0,w=140,h=DS.layout.header,style="caption",align="RIGHT",text=R.L("INTRO_CHARACTER")})
    local banner = DS.createSurface(dialog,{x=16,y=49,w=388,h=44,bg="accentTint",border="accentBorder"})
    local help = DS.createText(banner,{x=10,y=3,w=368,h=38,wrap=true,spacing=2,style="control",color="accentBright"})
    local settingsHint = DS.createText(banner,{x=10,y=23,w=368,h=16,style="caption",color="textSecondary"})
    local identity = DS.createText(dialog,{x=16,y=96,w=388,h=24,style="caption",color="accent"})
    local hint = DS.createText(dialog,{x=16,y=211,w=294,h=26,style="caption"})
    local count = DS.createText(dialog,{x=312,y=211,w=92,h=26,style="caption",color="accent",align="RIGHT"})
    local footerTop = 242
    DS.addDivider(dialog,"HORIZONTAL",{y=footerTop})
    local edit
    local function close()
        if shade:Close() then edit:ClearFocus() end
    end
    local function save()
        if not shade:IsOpen() then return end
        if not R.saveIntroduction(edit:GetText()) then
            hint:SetText(R.L("INTRO_INVALID"))
            DS.setTextColor(hint,"danger")
            return
        end
        close()
        onSaved()
    end
    local function syncEditor(text)
        count:SetText(R.chatLength(text).."/"..R.chatLimit)
        hint:SetText(R.L("INTRO_SAVE_HINT"))
        DS.setTextColor(hint,"textMuted")
    end
    edit = DS.createTextArea(dialog,{
        x=16,y=122,w=388,h=88,placeholder=R.L("INTRO_HINT"),maxLetters=R.chatLimit,maxBytes=R.chatBytes,
        onEscape=close, onChange=syncEditor,
    })
    DS.createButton(header,{x=382,y=6,w=DS.size.controlSm,h=DS.size.controlSm,variant="ghost",icon="xRegular",iconSize=14,iconOnly=true,onClick=close})
    R.createFooterActions(dialog, {
        top=footerTop, primary="INTRO_SAVE", onPrimary=save,
        secondary="CANCEL", onSecondary=close,
        auxiliary="CLEAR", onAuxiliary=function() edit:SetText(""); edit:SetFocus() end,
    })
    shade:SetScript("OnMouseDown",close)
    shade:HookScript("OnHide",function() edit:ClearFocus() end)
    function shade:OpenEditor(fromSettings)
        local text = R.introduction()
        title:SetText(R.L(text=="" and "INTRO_ADD" or "INTRO_EDIT"))
        local helpKey = not R.db.showIntro and "INTRO_HIDDEN" or not R.db.directIntro and "INTRO_DRAFT_HELP"
            or text=="" and "INTRO_FIRST" or "INTRO_HELP"
        help:SetHeight(fromSettings and 38 or 19)
        help:SetText(R.L(helpKey))
        settingsHint:SetShown(not fromSettings)
        if not fromSettings then
            local alternative = R.L(R.db.directIntro and "INTRO_ENTER" or "INTRO_DIRECT")
            settingsHint:SetText(R.L("INTRO_SETTINGS_HINT"):format(alternative))
        end
        identity:SetText(characterLabel())
        edit:SetText(text)
        syncEditor(text)
        self:Open()
        edit:SetFocus()
    end
    return shade
end

local function addNoticeArtwork(body)
    -- Upper-right RallyValley.blp citadel silhouette dissolving into bgFrame
    local valley = body:CreateTexture(nil, "BACKGROUND", nil, 1)
    valley:SetTexture("Interface\\AddOns\\RallyCall\\RallyValley.blp")
    valley:SetTexCoord(0.36, 1.00, 0.18, 0.64)
    valley:SetSize(224, 82)
    valley:SetPoint("TOPRIGHT", 0, 0)
    valley:SetAlpha(0.86)
    local bgR, bgG, bgB = DS.rgba("bgFrame")
    local function addScrim(point, ox, oy, w, h, sublevel, dir, a1, a2)
        local t = body:CreateTexture(nil, "BACKGROUND", nil, sublevel)
        t:SetPoint(point, valley, point, ox, oy)
        t:SetSize(w, h)
        if t.SetGradient and CreateColor then
            t:SetColorTexture(1, 1, 1, 1)
            t:SetGradient(dir, CreateColor(bgR, bgG, bgB, a1), CreateColor(bgR, bgG, bgB, a2))
        else
            t:SetColorTexture(bgR, bgG, bgB, (a1 + a2) * 0.5)
        end
    end
    addScrim("TOPLEFT", 0, 0, 67, 82, 2, "HORIZONTAL", 1.00, 0.90)
    addScrim("TOPLEFT", 67, 0, 90, 82, 2, "HORIZONTAL", 0.90, 0.36)
    addScrim("TOPLEFT", 157, 0, 67, 82, 2, "HORIZONTAL", 0.36, 0.48)
    addScrim("TOPLEFT", 0, 0, 224, 38, 3, "VERTICAL", 0.10, 0.22)
    addScrim("BOTTOMLEFT", 0, 0, 224, 44, 3, "VERTICAL", 1.00, 0.10)
end

-- A non-interactive example row. Keep the highlighted action on the right.
local function createNoticeExample(body, example, width)
    local row = DS.createSurface(body, { w = width, h = 36, bg = "bgInput", border = "borderControl" })
    local context = DS.createText(row, { style = "caption", color = { 0.522, 0.494, 0.447, 1 }, text = example.context })
    context:SetPoint("LEFT", row, "LEFT", 12, 0)
    context:SetHeight(36)
    local function chip(text, active)
        local box = DS.createSurface(row, {
            w = 48, h = 21, bg = active and "bgControlActive" or "transparent",
            border = active and "borderFocus" or "borderSubtle",
        })
        local label = DS.createText(box, {
            style = "caption", align = "CENTER", text = text,
            color = active and "accentBright" or { 0.541, 0.514, 0.471, 1 },
        })
        label:SetPoint("CENTER")
        local w = math.min(128, math.max(48, math.ceil(measureWidth(label)) + 18))
        box:SetWidth(w)
        label:SetWidth(w - 12)
        return box
    end
    local primary = chip(example.primary, true)
    primary:SetPoint("RIGHT", row, "RIGHT", -10, 0)
    local sheen = primary:CreateTexture(nil, "ARTWORK")
    sheen:SetPoint("TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", -1, -1)
    sheen:SetHeight(1)
    local r,g,b = DS.rgba("accentBright")
    sheen:SetColorTexture(r,g,b,0.16)
    local available = width - 12 - 10 - primary:GetWidth() - 10
    if example.secondary then
        local secondary = chip(example.secondary, false)
        secondary:SetPoint("RIGHT", primary, "LEFT", -6, 0)
        available = available - secondary:GetWidth() - 6
    end
    local contextW = math.min(available, math.ceil(measureWidth(context)))
    context:SetWidth(contextW)
    local remaining = available - contextW
    if remaining >= 39 then
        local prev = row:CreateTexture(nil, "ARTWORK")
        prev:SetSize(1, 12)
        prev:SetPoint("LEFT", context, "RIGHT", 8, 0)
        DS.setFill(prev, "borderSubtle")
        remaining = remaining - 9
        local sr,sg,sb = DS.rgba("textSecondary")
        for i,w in ipairs({22,48,92}) do
            if remaining < 26 then break end
            local bar = row:CreateTexture(nil, "ARTWORK")
            bar:SetSize(math.min(w, remaining - 8), 4)
            bar:SetPoint("LEFT", prev, "RIGHT", 8, 0)
            bar:SetColorTexture(sr,sg,sb,i==3 and 0.09 or 0.15)
            remaining = remaining - w - 8
            prev = bar
        end
    end
    return row
end

-- Build only configured blocks. Reflow after Show to use live font metrics.
local function createNoticeBody(body, data, pad, width)
    local function text(value, size, color, w, spacing)
        if not value then return end
        local fs = DS.createText(body, {
            text = value, size = size, color = color, wrap = true, valign = "TOP", spacing = spacing or 4,
        })
        fs:SetWidth(w or width)
        return fs
    end
    local function rule()
        return DS.addDivider(body, "HORIZONTAL", { color = "borderSubtle" })
    end
    local headline = text(data.headline, R.locale=="zhCN" and 17 or 16.5, "textPrimary", width, 3)
    if headline then addNoticeArtwork(body) end
    local lead = text(data.lead, 12.5, {0.800,0.769,0.718,1}, 360, 5)
    local example = data.example and createNoticeExample(body, data.example, width)
    local steps = {}
    for i,value in ipairs(data.steps or {}) do
        steps[i] = text(value, 12.5, {0.824,0.792,0.741,1}, width, 5)
    end
    local hasFeature = headline or lead or example or #steps > 0
    local hint = text(data.hint, 11.5, {0.627,0.596,0.545,1}, width - 19)
    local gear, hintRule
    if hint then
        if hasFeature then hintRule = rule() end
        gear = DS.createIcon(body,"gearSix",{size=12,color="textMuted"})
    end

    local rows = {}
    local labelW = R.locale=="zhCN" and 62 or 108
    for i,change in ipairs(data.changes or {}) do
        local pip = body:CreateTexture(nil, "ARTWORK")
        pip:SetSize(3, 3)
        DS.setFill(pip, "accentDim")
        rows[i] = {
            pip = pip, label = text(change[1], 12, "textPrimary", labelW),
            detail = text(change[2], 12, {0.710,0.682,0.631,1}, width - 17 - labelW),
        }
    end
    local divider, section, line
    if #rows > 0 then
        if hasFeature or hint then divider = rule() end
        if data.section then
            section = text(data.section, 11, "accent")
            line = DS.addDivider(body, "HORIZONTAL", { color = "borderFrame" })
        end
    end

    local function place(widget, x, y)
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
    end
    local function height(fs, minH, extra)
        return math.max(minH, math.ceil(fs:GetStringHeight() or 0) + extra)
    end
    local function alignMarker(marker, fs, gap)
        local first = fs.GetLineHeight and fs:GetLineHeight()
        if not first or first <= 0 then first = select(2, fs:GetFont()) end
        marker:ClearAllPoints()
        marker:SetPoint("RIGHT", fs, "TOPLEFT", -gap, -first / 2)
    end
    return function()
        local y = 0
        local function block(widget, gap, h)
            if not widget then return end
            y = y + (y==0 and 17 or gap)
            place(widget, pad, y)
            y = y + h
        end
        if headline then block(headline, 0, height(headline, 21, 1)) end
        if lead then block(lead, 5, height(lead, 19, 4)) end
        block(example, 13, 36)
        for i,step in ipairs(steps) do
            block(step, i==1 and 12 or 4, height(step, 20, 5))
        end
        if hintRule then
            hintRule:SetWidth(width)
            block(hintRule, 11, 1)
        end
        if hint then
            y = y + 13
            place(hint, pad + 19, y)
            alignMarker(gear, hint, 7)
            y = y + height(hint, 12, 0)
        end
        if divider then
            y = y + 13
            place(divider, 0, y)
            divider:SetWidth(width + 2 * pad)
            y = y + 1
        end
        if #rows > 0 then y = y + 13 end
        if section then
            place(section, pad, y)
            local remaining = width - math.ceil(measureWidth(section)) - 9
            line:SetShown(remaining > 0)
            if remaining > 0 then
                line:ClearAllPoints()
                line:SetPoint("TOPRIGHT", body, "TOPRIGHT", -pad, -(y + 8))
                line:SetWidth(remaining)
            end
            y = y + height(section, 16, 2) + 9
        end
        for i,item in ipairs(rows) do
            if i > 1 then y = y + 6 end
            place(item.label, pad + 13, y)
            alignMarker(item.pip, item.label, 8)
            place(item.detail, pad + 17 + labelW, y)
            y = y + math.max(height(item.label, 18, 4), height(item.detail, 18, 4))
        end
        return y + 14
    end
end

local function createUpdateNotice(parent, overlay, onDismiss)
    local W, pad = 464, DS.space.xl
    local contentW = W - 2 - 2 * pad
    local shade, dialog, header = createNoticeShell(parent, overlay, W)

    -- Eyebrow titlebar: 20x20 emblem + brand · vX.Y.Z What's New + close button
    local emblem = DS.createSurface(header, { x = 14, y = 8, w = 20, h = 20, bg = "bgEmblem", border = "borderSubtle" })
    DS.createLogo(emblem, 16)
    local brand = DS.createText(header, { size = 12.5, color = "textSecondary", text = R.L("RALLYCALL") })
    brand:SetPoint("LEFT", emblem, "RIGHT", 8, 0)
    brand:SetHeight(DS.layout.header)
    local dot = DS.createText(header, { style = "caption", color = "textFaint", text = "·" })
    dot:SetPoint("LEFT", brand, "RIGHT", 8, 0)
    dot:SetHeight(DS.layout.header)
    local meta = DS.createText(header, {
        size = 11.5, color = "textMuted",
        text = "v" .. R.updateVersion .. " " .. R.L("UPDATE_NOTICE"),
    })
    meta:SetPoint("LEFT", dot, "RIGHT", 8, 0)
    meta:SetPoint("RIGHT", header, "RIGHT", -36, 0)
    meta:SetHeight(DS.layout.header)

    local contentTop = 1 + DS.layout.header
    local scroll = DS.createScrollArea(dialog, { x = 1, y = contentTop, w = W - 2, h = 1, trackOffset = -8 })
    local layoutBody = createNoticeBody(scroll.child, R.L("UPDATE_CONTENT"), pad, contentW)

    -- Footer bar (OK button remains parented to dialog)
    local footerRule = DS.addDivider(dialog, "HORIZONTAL", { color = "borderSubtle" })
    local footerBg = dialog:CreateTexture(nil, "BACKGROUND", nil, 1)
    DS.setFill(footerBg, "bgFooter")
    local okW, okH, footerPadY = 84, DS.size.controlMd, 10
    local footerH = okH + 2 * footerPadY

    local closing, dragging
    local function stopDrag()
        if not dragging then return end
        dragging = false
        dialog:StopMovingOrSizing()
    end
    dialog:SetMovable(true)
    dialog:SetClampedToScreen(true)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if closing then return end
        dragging = true
        dialog:StartMoving()
    end)
    header:SetScript("OnDragStop", stopDrag)
    shade:SetScript("OnHide", stopDrag)

    local function close()
        if closing then return end
        closing = true
        stopDrag()
        if onDismiss then onDismiss() end
        DS.disappear(shade, "panel")
    end
    DS.createButton(header, {
        x = W - 2 - DS.space.sm - DS.size.controlSm, y = DS.space.sm, w = DS.size.controlSm, h = DS.size.controlSm,
        variant = "ghost", icon = "xRegular", iconSize = 13, iconOnly = true, onClick = close,
    })
    local okBtn = DS.createButton(dialog, {
        x = W - 1 - pad - okW, y = 0, w = okW, h = okH,
        variant = "primary", label = R.L("UPDATE_OK"), onClick = close,
    })

    local function layout()
        local bodyH = layoutBody()
        local screenH = UIParent:GetHeight() * UIParent:GetEffectiveScale() / dialog:GetEffectiveScale()
        local maxH = math.min(560, math.floor(screenH * 0.85))
        local viewport = math.min(bodyH, math.max(60, maxH - contentTop - footerH - 2))
        scroll:SetViewportHeight(viewport)
        scroll:SetContentHeight(bodyH)
        scroll:ScrollTo(0)
        local footerTop = contentTop + viewport + 1
        footerRule:ClearAllPoints()
        footerRule:SetPoint("TOPLEFT", dialog, "TOPLEFT", 1, 1 - footerTop)
        footerRule:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -1, 1 - footerTop)
        footerBg:ClearAllPoints()
        footerBg:SetPoint("TOPLEFT", dialog, "TOPLEFT", 1, -footerTop)
        footerBg:SetPoint("BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -1, 1)
        okBtn:ClearAllPoints()
        okBtn:SetPoint("TOPLEFT", dialog, "TOPLEFT", W - 1 - pad - okW, -(footerTop + footerPadY))
        dialog:SetHeight(footerTop + footerH + 1)
    end

    shade.Close = close
    if overlay then
        shade:SetScript("OnMouseDown", close)
        R.overlayStack:Attach(shade)
    end
    function shade:Open()
        closing = false
        -- Only fade opacity. Reanchoring during the fade would undo a drag.
        dialog:ClearAllPoints()
        dialog:SetPoint("CENTER", self, "CENTER")
        self:Show()
        DS.appear(self, "panel")
        -- Measure after Show so wrapped strings use the current UI scale.
        layout()
    end
    return shade
end

function R.showStartupNotice()
    -- A click during the fade also counts as seeing the notice.
    local function markShown()
        R.db.lastUpdateVersion = R.updateVersion
    end
    local notice = createUpdateNotice(UIParent, nil, markShown)
    R.startupNotice = notice
    local escape = CreateFrame("Frame","RallyCallUpdateEscape",notice)
    -- The child only receives updates while the notice is visible.
    escape:SetScript("OnUpdate",function(self)
        if notice:GetAlpha()<1 then return end
        self:SetScript("OnUpdate",nil)
        table.insert(UISpecialFrames,"RallyCallUpdateEscape")
        markShown()
    end)
    escape:SetScript("OnHide",function(self)
        if not self:IsShown() and notice:IsShown() then notice:Close() end
    end)
    notice:HookScript("OnHide",function(self)
        if not self:IsShown() then escape:Hide() end
    end)
    escape:Show()
    notice:Open()
end

local Reals = R.Reals
local function coinTexture(parent, x, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("LEFT", parent, "LEFT", x, 0)
    icon:SetSize(size, size)
    icon:SetTexture(Reals.icon)
    return icon
end

local function realTooltip(owner)
    tip:Begin(owner,{anchor="BOTTOM",minWidth=220,maxWidth=310,gap=5})
    tip:AddTitle(R.L("REALS_TITLE"), "accentBright")
    tip:AddDivider(5,5)
    tip:AddLine(R.L("REALS_RATIO"), "textPrimary",{wrap=true})
    tip:AddLine(R.L("REALS_MULTI"), "textMuted",{style="caption",wrap=true})
    tip:AddLine(R.L("REALS_NOTE"),"textMuted",{style="caption",wrap=true})
    tip:Finish()
end

-- Empty results and footer feedback belong to RallyCall's presentation.
local function resultMessage(parent,o)
    local box=DS.createSurface(parent,o)
    box:Hide()
    local pad=o.padX or 40
    local width=o.w-2*pad
    local rule=DS.createSurface(box,{w=28,h=2,bg="accentDim"})
    box.title=DS.createText(box,{w=width,h=22,style="body",align="CENTER",color="textSecondary"})
    box.subtitle=DS.createText(box,{w=width,h=o.wrapSubtitle and 36 or 20,style="caption",
        align="CENTER",color="textFaint",wrap=o.wrapSubtitle,maxLines=o.wrapSubtitle and 2,
        valign=o.wrapSubtitle and "TOP" or "MIDDLE",spacing=o.wrapSubtitle and 2})
    function box:SetMessage(title,detail)
        local y=math.floor(self:GetHeight()/2)-(detail and detail~="" and 24 or 11)
        rule:SetPoint("TOP",0,12-y)
        self.title:SetPoint("TOPLEFT",pad,-y)
        self.subtitle:SetPoint("TOPLEFT",pad,-y-24)
        self.title:SetText(title or "")
        self.subtitle:SetText(detail or "")
    end
    return box
end

local function footerStatus(parent)
    local box=DS.createSurface(parent,{x=334,y=4,w=360,h=24})
    local dot=DS.createSurface(box,{w=5,h=5,bg="textMuted"})
    dot:SetPoint("LEFT",0,0)
    box.label=DS.createText(box,{x=11,y=0,w=349,h=24,style="caption",color="textMuted"})
    function box:SetStatus(text,tone)
        local color=tone=="info" and "textMuted" or tone or "textMuted"
        dot:SetSurface(color=="busy" and "accent" or color)
        DS.setTextColor(self.label,color=="busy" and "accentBright" or color)
        self.label:SetText(text or "")
        self:SetShown(text~=nil and text~="")
    end
    box:Hide()
    return box
end

-- White 64px masks from @phosphor-icons/core 2.1.1, assets/bold.
local iconRoot = "Interface\\AddOns\\RallyCall\\"
local caretPath = iconRoot .. "CaretDownBold.tga"

local function setCaretUp(caret, up)
    caret:SetTexCoord(0, 1, up and 1 or 0, up and 0 or 1)
end

local function setCaretProgress(caret, progress)
    local fold = 1 - 2 * progress
    caret:SetHeight(math.max(1, caret:GetWidth() * math.abs(fold)))
    setCaretUp(caret, fold < 0)
end

local function createCaret(parent, size, up, layer)
    local caret = parent:CreateTexture(nil, layer or "ARTWORK")
    caret:SetTexture(caretPath)
    caret:SetSize(size, size)
    setCaretUp(caret, up)
    return caret
end

-- RallyCall owns this UI instance. Route nested controls (chips, selects,
-- inputs and context menus) through the same masks as the panel and recruitment.
do
    local originalIcon = DS.createIcon
    local masks = {
        close = "XBold", check = "CheckBold", mapPinBold = "MapPinBold",
        delisted = "ProhibitBold", ring = "CircleBold", star = "StarBold",
        window = "AppWindowBold", info = "InfoBold", search = "MagnifyingGlassBold",
        list = "ListBulletsBold", copy = "CopyBold",
    }
    local function setColor(self, token)
        self.mask:SetVertexColor(DS.rgba(token))
    end
    local function flip(self, progress)
        setCaretProgress(self.mask, progress)
    end
    local function revealCheck(self, progress)
        -- Reveal the two strokes left to right without stretching the artwork.
        local p = math.max(0, math.min(1, progress))
        self:SetScale(.65 + .35 * p)
        self:SetAlpha(p)
        local width = math.max(.001, p)
        self.mask:SetWidth(self:GetWidth() * width)
        self.mask:SetTexCoord(0, width, 0, 1)
    end
    function DS.createIcon(parent, kind, opts)
        -- The default Checkbox draws its two-stroke mark inside a rail.
        -- Keep the Bold mask for chips and standalone status icons.
        if kind == "check" then
            local box = parent:GetParent()
            local row = box and box:GetParent()
            if row and row.SetRowChecked then return originalIcon(parent, kind, opts) end
        end
        local name = masks[kind]
        if not name and kind ~= "chevron" then return originalIcon(parent, kind, opts) end
        opts = opts or {}
        local size, layer = opts.size or 12, opts.layer or "OVERLAY"
        local icon = DS.createSurface(parent, {w=size, h=size, x=opts.x, y=opts.y})
        icon._kind = kind
        icon:EnableMouse(false)
        if opts.point then
            icon:SetPoint(opts.point, opts.relTo or parent, opts.relPoint or opts.point, opts.ox or 0, opts.oy or 0)
        end
        if kind == "chevron" then
            icon.mask = createCaret(icon, size, opts.direction == "up", layer)
            icon.SetChevronProgress = flip
        else
            icon.mask = icon:CreateTexture(nil, layer)
            icon.mask:SetTexture(iconRoot .. name .. ".tga")
            icon.mask:SetSize(size, size)
            if kind == "check" then icon.SetCheckProgress = revealCheck end
        end
        icon.mask:SetPoint(kind == "check" and "LEFT" or "CENTER")
        icon.SetColor = setColor
        icon:SetColor(opts.color or "textMuted")
        return icon
    end
end

-- Activity rows and role buttons own their selection rules. Only forward
-- visual feedback to the checkbox so clicking the square never toggles twice.
local function setRowChecked(row, id, checked, animate)
    local box = row.checkBox
    local rebound = box.itemKey ~= id or not row:IsShown()
    if rebound and box.itemKey then
        -- SetValue skips equal values. Let SoaringUI settle the previous
        -- record's motion and hover before this row is reused.
        row._hovered = false
        box:Hide()
        box:Show()
    end
    box.itemKey = id
    local snap = rebound or not animate
    box:SetValue(checked, snap)
    -- Otherwise let the menu and recruitment button use their own defaults.
    row:SetState(checked and "active" or "default", snap or nil)
end

local checkboxFeedback = {}
for _, event in ipairs({"OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp"}) do
    local needsEnabled = event == "OnEnter" or event == "OnMouseDown"
    checkboxFeedback[event] = function(row, ...)
        if needsEnabled and not row._enabled then return end
        local box = row.checkBox
        local handler = box:GetScript(event)
        if handler then handler(box, ...) end
    end
end

function R.attachRowCheckbox(row, x)
    row.SetRowChecked = setRowChecked
    local box = DS.createCheckbox(row, {w=24, h=row:GetHeight()})
    box:SetPoint("LEFT", row.face, "LEFT", x, 0)
    box:EnableMouse(false)
    row.checkBox = box
    for event, feedback in pairs(checkboxFeedback) do row:HookScript(event, feedback) end
    row:HookScript("OnDisable", checkboxFeedback.OnLeave)
end

function R.buildPanel()
R.buildPanel=nil
-- RallyCallPanelEscape owns the native UISpecialFrames entry.
R.overlayStack=DS.createOverlayStack(frame,{keyboard=false})
english = R.locale ~= "zhCN"
whisperW = english and 64 or 58
if english then
    memberColumns[4].offset, memberColumns[4].width = -42, 42
end
ROLES.TANK, ROLES.HEALER, ROLES.DAMAGER = R.L("TANK"), R.L("HEALER"), R.L("DPS")
frame:SetFrameStrata("HIGH")
frame:SetSize(PANEL_W, PANEL_H)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)

DS.addBorder(frame, "borderFrame", DS.size.border, "BORDER")
DS.addCornerTicks(frame, "borderCorner", 4)

local body = DS.createSurface(frame, {
    x = 1,
    y = 1,
    w = BODY_W,
    h = BODY_H,
    bg = "bgFrame",
})

-- Titlebar
local bar = DS.createSurface(body, {
    x = 0,
    y = 0,
    w = BODY_W,
    h = TITLE_H,
    bg = "bgTitlebar",
})
DS.addDivider(bar, "HORIZONTAL", { color = "borderSubtle" })
bar:EnableMouse(true)
bar:RegisterForDrag("LeftButton")
bar:SetScript("OnDragStart", function()
    tip:Hide()
    if not R.db.locked then frame:StartMoving() end
end)
bar:SetScript("OnDragStop", function()
    if R.db.locked then return end
    frame:StopMovingOrSizing()
    local x, y = frame:GetCenter()
    local scale = frame:GetScale()
    R.db.x = x * scale - UIParent:GetWidth() / 2
    R.db.y = y * scale - UIParent:GetHeight() / 2
end)

local emblem = DS.createSurface(bar, {
    x = DS.space.lg,
    y = (TITLE_H - 20) / 2,
    w = 20,
    h = 20,
    bg = "bgEmblem",
    border = "borderSubtle",
})
emblem:EnableMouse(false)
DS.createLogo(emblem, 18)

DS.createText(bar, {
    x = 38,
    y = 0,
    w = english and 64 or 54,
    h = TITLE_H,
    style = "title",
    color = "textPrimary",
    text = R.L("RALLYCALL"),
})

local TITLE_ICON_SIZE = 14
local closeX = BODY_W - DS.space.lg - DS.size.controlSm
local settingsX = closeX - DS.space.lg - DS.size.controlSm
local function switchTab(solo)
    R.dismiss()
    if players==solo then return end
    players=solo
    -- Both tabs use the same search snapshot, including in-flight refreshes.
    R.draw(true)
end
local groupsTab = DS.createButton(bar, {
    x=english and 112 or 104, y=3, w=english and 108 or 94, h=DS.size.controlLg, variant="ghost", underline=true,
    icon="usersThree", iconSize=14, iconGap=3,
    label=R.L("FIND_GROUPS"), onClick=function() switchTab(false) end,
})
groupsTab:SetState("active")
local playersTab=DS.createButton(bar,{
    x=english and 226 or 204,y=3,w=english and 108 or 94,h=DS.size.controlLg,variant="ghost",underline=true,
    icon="user", iconSize=14, iconGap=3,
    label=R.L("FIND_PLAYERS"),onClick=function() switchTab(true) end,
})
local recruitW = english and 118 or 100
R.recruitButton = DS.createButton(bar, {
    x=settingsX-2*DS.space.lg-recruitW, y=TITLE_CONTROL_Y, w=recruitW, h=DS.size.controlSm,
    variant="primary", icon="plus", iconSize=14, iconGap=5,
    label=R.L("CREATE_GROUP"), onClick=function() R.openRecruit() end,
})

-- Keep the same icon slot when the plus changes to a listing indicator.
local recruitIcon = R.recruitButton.icon
local marker = DS.createSurface(recruitIcon, {w=6,h=6})
marker:SetPoint("CENTER")
local dotWide = marker:CreateTexture(nil, "ARTWORK")
local dotTall = marker:CreateTexture(nil, "ARTWORK")
dotWide:SetPoint("CENTER")
dotWide:SetSize(6,4)
dotTall:SetPoint("CENTER")
dotTall:SetSize(4,6)
marker:Hide()

function R.recruitButton:SetRecruitState(listed, canManage, submitting)
    if self.listed==listed and self.canManage==canManage and self.submitting==submitting then return end
    self.listed,self.canManage,self.submitting=listed,canManage,submitting
    local enabled = not submitting and listed ~= nil and (canManage or listed == true)
    self:SetLabel(submitting and R.L("SUBMITTING").."…" or listed and (canManage and R.L("MANAGE_LISTING") or R.L("VIEW_LISTING")) or R.L("CREATE_GROUP"))
    self:SetVariant(listed and not canManage and "secondary" or "primary")
    self:SetIconShown(not submitting)
    recruitIcon.mask:SetShown(not listed)
    marker:SetShown(listed == true and not submitting)
    local color = canManage and "success" or "textMuted"
    DS.setFill(dotWide, color)
    DS.setFill(dotTall, color)
    self:SetControlEnabled(enabled)
    self:SetState(enabled and "default" or "disabled")
end

local query = DS.createSurface(body, {
    x=0, y=TITLE_H, w=BODY_W, h=QUERY_H, bg="bgToolbar",
})
DS.addDivider(query, "HORIZONTAL", {color="borderSubtle"})
local refreshW = english and 112 or 100 -- room for localized search status
local refreshX = BODY_W - DS.space.lg - refreshW
local selectX, selectW = 14, english and 266 or 244
local selector = R.createSelectTrigger(query, {
    x = selectX, y = (TITLE_H - DS.size.controlMd) / 2, w = selectW, h = DS.size.controlMd,
    placeholder = R.L("CHOOSE_ACTIVITY"),
    onClick = function() R.menu() end,
    onClear = function() R.select(nil) end,
})
if english then selector.caption:SetWordWrap(true) end
local countPill = DS.createSurface(selector, {
    w = 36, h = 17, bg = "accentSoft", border = "accentBorder",
})
countPill:EnableMouse(false)
countPill.label = DS.createText(countPill, {
    x = 0, y = 0, w = 36, h = 17, style = "micro",
    color = "accentBright", align = "CENTER",
})
countPill:Hide()
selector.countPill = countPill

local triggerTipCols = {
    { width = 166, color = "textPrimary" },
    { at = 1, offset = -56, width = 56, align = "RIGHT", color = "textMuted" },
}
local triggerTipTwoCols = {
    { width = 132, color = "textPrimary" },
    { at = 0.5, offset = -44, width = 40, align = "RIGHT", color = "textMuted" },
    { at = 0.5, offset = 10, width = 132, color = "textPrimary" },
    { at = 1, offset = -40, width = 40, align = "RIGHT", color = "textMuted" },
}
local menu
local function showSelectorTooltip()
    if (menu and menu:IsOpen()) or (blockMenu and blockMenu:IsOpen()) then return end
    local sel = R.activeSelection()
    if #sel < 2 then return end
    local catName = R.L(categoryKey(sel[1].category) or "CUSTOM")
    local wide = #sel > 15
    tip:Begin(selector, {
        anchor = "BOTTOM",
        minWidth = wide and 372 or 244,
        maxWidth = wide and 420 or 320,
        gap = 4,
    })
    tip:AddTitle(R.L("SELECTED_CATEGORY_SUMMARY"):format(#sel, catName), "accentBright")
    tip:AddDivider(6, 5)
    if wide then
        for i = 1, #sel, 2 do
            local a, b = sel[i], sel[i + 1]
            tip:AddColumns(triggerTipTwoCols, {
                a.name, R.activityLevelLabel(a),
                b and b.name or "", b and R.activityLevelLabel(b) or "",
            })
        end
    else
        for _, item in ipairs(sel) do
            tip:AddColumns(triggerTipCols, { item.name, R.activityLevelLabel(item) })
        end
    end
    tip:Finish()
end
selector:HookScript("OnEnter", showSelectorTooltip)
selector:HookScript("OnLeave", function(self) tip:HideFor(self) end)

local entrance = DS.createButton(selector, {
    w=52, h=DS.size.controlXs, variant="secondary", textStyle="control",
    label=R.L("ENTRANCE"), icon="mapPinBold", iconSize=13, iconGap=3,
    onEnter=function(self)
        local sel = R.activeSelection()
        if #sel ~= 1 then return end
        local p = R.dungeonEntrance(sel[1])
        if not p then return end
        tip:Begin(self, {anchor="RIGHT", minWidth=152})
        tip:AddTitle(R.L("MARK_ENTRANCE_ON_MAP"), "accentBright")
        tip:AddLine(string.format("%s  %.1f, %.1f", R.L("ZONE_" .. p[1], R.L("UNKNOWN")), p[2], p[3]), "textSecondary")
        tip:Finish()
    end,
    onLeave=function(self) tip:HideFor(self) end,
    onClick=function(self)
        tip:HideFor(self)
        local sel = R.activeSelection()
        if #sel ~= 1 then return end
        local ok, reason = R.markEntrance(sel[1])
        if ok then
            if R.message == self.lastError then R.message = "" end
            self.lastError = nil
            frame:Hide() -- The HIGH browser would otherwise cover the world map.
        else
            self.lastError = reason == "open" and R.L("ENTRANCE_MARKED_THE_WORLD_MAP_CANNOT_OPEN") or R.L("UNABLE_TO_MARK_THE_DUNGEON_ENTRANCE")
            R.message = self.lastError
            R.status()
        end
    end,
})
entrance:Hide()

local function layoutSelector(force)
    local sel = R.activeSelection()
    local count = #sel
    local name, point, key
    if count == 0 then
        key = ""
    elseif count == 1 then
        name = sel[1].name
        point = R.dungeonEntrance(sel[1])
        key = tostring(sel[1].id) .. ":" .. (name or "")
    else
        local parts, ids = {}, {}
        for i, item in ipairs(sel) do
            parts[i] = item.name
            ids[i] = tostring(item.id)
        end
        name = table.concat(parts, R.L("LIST_SEPARATOR"))
        key = table.concat(ids, ",") .. ":" .. name
    end
    if not force and selector.lastKey == key and selector.lastEntrance == point then return end
    selector.lastKey, selector.lastEntrance = key, point
    local gap = 8
    if count >= 2 then
        selector.caption:SetWordWrap(false)
        countPill.label:SetText(R.L("SELECTED_PILL_COUNT"):format(count))
        local pillW = math.max(32, math.ceil(measureWidth(countPill.label)) + 12)
        countPill:SetSize(pillW, 17)
        countPill.label:SetSize(pillW, 17)
        selector:SetValue(name, nil, pillW + gap)
        entrance:Hide()
        tip:HideFor(entrance)
        local caption = selector.caption
        local width = math.min(caption:GetWidth(), math.ceil(caption:GetUnboundedStringWidth()))
        countPill:ClearAllPoints()
        countPill:SetPoint("LEFT", selector, "LEFT", 10 + width + gap, 0)
        countPill:Show()
    else
        if english then selector.caption:SetWordWrap(true) end
        countPill:Hide()
        tip:HideFor(selector)
        selector:SetValue(name, nil, point and entrance:GetWidth() + gap)
        entrance:SetShown(point ~= nil)
        if point then
            local caption = selector.caption
            local width = math.min(caption:GetWidth(), math.ceil(caption:GetUnboundedStringWidth()))
            entrance:ClearAllPoints()
            entrance:SetPoint("LEFT", selector, "LEFT", 10 + width + gap, 0)
        else
            tip:HideFor(entrance)
        end
    end
end

function R.syncAuto() end
local refreshBtn = DS.createButton(query, {
    x = refreshX,
    y = TITLE_CONTROL_Y,
    w = refreshW,
    h = DS.size.controlSm,
    variant = "secondary",
    textStyle = "control",
    label = R.L("REFRESH"),
    icon = "refresh",
    iconSize = 14,
    iconGap = 4,
    fallbackTextW = 24,
    onClick = function() R.request("manual") end,
})

DS.addDivider(bar, "VERTICAL", { x = settingsX - DS.space.lg, insetTop = 11, insetBottom = 11, color = "borderSubtle" })

bar.closeButton = DS.createButton(bar, {
    x = closeX,
    y = TITLE_CONTROL_Y,
    w = DS.size.controlSm,
    h = DS.size.controlSm,
    variant = "ghost",
    icon = "xRegular",
    iconSize = TITLE_ICON_SIZE,
    iconOnly = true,
    onClick = function() R.closePanel() end,
})

-- Keep dungeon presence and raid counts independent for this session.
local groupWidgets, playerWidgets, display = {}, {}, {}
local filtersByCategory = { [2] = {}, [114] = {} }
local filters, rolePills, roleMenus = filtersByCategory[2], {}, {}
local roleOrder = { "TANK", "HEALER" }
local controlsX = selectX + selectW + 14
local controls = DS.createSurface(query, {x=controlsX, y=0, w=refreshX - controlsX - 8, h=QUERY_H})
DS.addDivider(controls, "VERTICAL", {x=0, insetTop=9, insetBottom=9, color="borderControl"})

local activityFilter = { active = false, preview = false, multiCount = 0 }
local function setMultiPreview(enabled)
    local nextState = enabled == true
    if activityFilter.preview == nextState then return end
    activityFilter.preview = nextState
    for _, b in ipairs(groupWidgets) do
        if b.row and b.row.multiActivity and not b.row.pinned then b.syncVisual(true) end
    end
end
local function closeRoleMenus(instant)
    for _, pop in pairs(roleMenus) do pop:SetOpen(false, instant) end
end

local function addFilterClearButton(btn, clear)
    -- Keep the filter's hover and tooltip when the pointer moves between the pill and its ×.
    local function leave()
        btn._leavingClear = true
        btn:GetScript("OnLeave")(btn)
        btn._leavingClear = nil
    end
    btn.clearBtn = DS.createButton(btn, {
        w = DS.size.controlXs, h = DS.size.controlXs, variant = "ghost", icon = "close", iconSize = 8, iconOnly = true,
        onEnter = function() btn:GetScript("OnEnter")(btn) end,
        onLeave = function(self)
            -- Moving back onto the pill fires OnEnter right after this OnLeave.
            if btn:IsMouseOver() and not self:IsMouseOver() then return end
            leave()
        end,
        onClick = function()
            leave() -- Clearing hides this button before it can receive OnLeave.
            clear()
            closeRoleMenus()
            R.draw(true)
        end,
    })
    btn.clearBtn:ClearAllPoints()
    btn.clearBtn:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
    btn.clearBtn:SetFrameLevel(btn:GetFrameLevel() + 2)
    btn.clearBtn:Hide()
end

local filterRightPad = DS.size.controlXs + 4
local function addRolePill(role, label)
    local menuW = english and 112 or 104
    local choices = {
        { value = nil, label = R.L("ANY") },
        { value = "none", label = R.L("ROLE_FILTER_NO"):format(label) },
        { value = "has", label = R.L("ROLE_FILTER_HAS"):format(label) },
    }
    local raidChoices = { choices[1] }
    local cap = R.raidRoleCaps[role]
    for n = 0, cap do
        raidChoices[#raidChoices + 1] = {
            value = n, label = R.L(n == cap and "ROLE_FILTER_MIN" or "ROLE_FILTER_COUNT"):format(n),
        }
    end
    local btn
    btn = DS.createButton(controls, {
        y = TITLE_CONTROL_Y, w = 82, h = DS.size.controlSm,
        variant = "secondary", textStyle = "caption", align = "LEFT",
        padLeft = 24, padRight = filterRightPad, label = label,
        onClick = function()
            local pop = roleMenus[role]
            if pop:IsOpen() then pop:SetOpen(false); return end
            R.dismiss()
            pop:SetOpen(true)
        end,
    })
    btn.role = role
    btn.baseLabel = label
    btn.roleIcon = DS.createRoleIcon(btn, { role = role, size = 16 })
    btn.roleIcon:ClearAllPoints()
    btn.roleIcon:SetPoint("LEFT", btn, "LEFT", 5, 0)
    btn.chevron = DS.createIcon(btn, "chevron", {
        size = 8, direction = "down", color = "textMuted",
        point = "RIGHT", relTo = btn, relPoint = "RIGHT", ox = -8, oy = 0,
    })
    addFilterClearButton(btn, function() filters[role] = nil end)

    local pop = DS.createPopover(body, {
        stack = R.overlayStack, trigger = btn, anchor = btn,
        w = menuW, h = #raidChoices * DS.size.controlSm + 8,
    })
    pop.items = {}
    for i, opt in ipairs(raidChoices) do
        local item = DS.createButton(pop, {
            x = 4, y = 4 + (i - 1) * DS.size.controlSm, w = menuW - 8, h = DS.size.controlSm,
            variant = "ghost", textStyle = "caption", align = "LEFT",
            padLeft = 8, padRight = 20, label = opt.label,
            onClick = function()
                filters[role] = pop.items[i].choiceValue
                pop:SetOpen(false)
                R.draw(true)
            end,
        })
        item.check = DS.createIcon(item, "check", {
            size = 9, color = "accentBright", point = "RIGHT", ox = -7,
        })
        item.check:Hide()
        pop.items[i] = item
    end
    function pop:SetCategory(category)
        if self.category == category then return end
        self:SetOpen(false, true)
        self.category = category
        local options = category == 114 and raidChoices or choices
        self:SetHeight(#options * DS.size.controlSm + 8)
        for i, item in ipairs(self.items) do
            local option = options[i]
            item:SetShown(option ~= nil)
            if option then
                item.choiceValue = option.value
                item:SetLabel(option.label)
            end
        end
    end
    function pop:SetItemsEnabled(open)
        for _, item in ipairs(self.items) do item:EnableMouse(open) end
    end
    function btn:SetOpen(open)
        self._menuOpen = open == true
        local active = filters[role] ~= nil or self._menuOpen
        self:SetState(active and "active" or "default")
        self.chevron:SetColor(self._menuOpen and "accentBright" or "textMuted")
    end
    function btn:SetOpenProgress(value)
        self.chevron:SetChevronProgress(value)
    end
    rolePills[role] = btn
    roleMenus[role] = pop
end
addRolePill("TANK", R.L("TANK"))
addRolePill("HEALER", R.L("HEALER"))

local multiBtn
local function multiKindWord(category)
    return R.L(category == 2 and "MULTI_DUNGEONS" or category == 114 and "MULTI_RAIDS" or "MULTI_ACTIVITIES")
end
local function multiHideLabel(category)
    return R.L(category == 2 and "MULTI_HIDE_DUNGEON" or category == 114 and "MULTI_HIDE_RAID" or "MULTI_HIDE_ACTIVITY")
end
local function showMultiTooltip()
    if not multiBtn or not multiBtn:IsShown() then return end
    local kind = multiKindWord(activityFilter.category)
    local n = activityFilter.multiCount or 0
    tip:Begin(multiBtn, { anchor = "BOTTOM", minWidth = 228, maxWidth = 280, gap = 4 })
    tip:AddTitle(R.L("MULTI_TIP_TITLE"):format(kind), "accentBright")
    local desc
    if activityFilter.active then
        if n == 0 then desc = R.L("MULTI_TIP_NONE"):format(kind)
        elseif n == 1 then desc = R.L("MULTI_TIP_ON_ONE"):format(kind)
        else desc = R.L("MULTI_TIP_ON"):format(n, kind) end
    else
        if n == 1 then desc = R.L("MULTI_TIP_OFF_ONE"):format(kind)
        else desc = R.L("MULTI_TIP_OFF"):format(n, kind) end
    end
    tip:AddLine(desc, "textSecondary", { style = "caption", wrap = true, spacing = 2, padTop = 2 })
    tip:Finish()
end
multiBtn = DS.createButton(controls, {
    y = TITLE_CONTROL_Y, w = 112, h = DS.size.controlSm,
    variant = "secondary", textStyle = "caption", align = "LEFT",
    padLeft = 10, padRight = 10, label = R.L("MULTI_HIDE_DUNGEON"),
    onEnter = function()
        if not activityFilter.active and (activityFilter.multiCount or 0) > 0 then
            setMultiPreview(true)
        end
        showMultiTooltip()
    end,
    onLeave = function(self)
        setMultiPreview(false)
        if not self._leavingClear and self.clearBtn and self.clearBtn:IsShown() and self.clearBtn:IsMouseOver() then
            return
        end
        tip:HideFor(self)
    end,
    onClick = function(self)
        closeRoleMenus()
        setMultiPreview(false)
        activityFilter.active = not activityFilter.active
        R.draw(true)
        if tip:IsOwned(self) then showMultiTooltip() end
    end,
})
addFilterClearButton(multiBtn, function() activityFilter.active = false end)
multiBtn:HookScript("OnHide", function(self)
    setMultiPreview(false)
    tip:HideFor(self)
end)
activityFilter.button = multiBtn

function activityFilter:Refresh(showGroups, showRoles, category, stats)
    self.emptyDetail, self.emptyAction = nil, nil
    self.category = category
    local n = stats and stats.multi or 0
    self.multiCount = n

    if not showRoles then closeRoleMenus(true) end
    if showGroups and self.active and n > 0 and stats and stats.matched == 0 then
        local kind = multiKindWord(category)
        local suffix = n == 1 and "_ONE" or ""
        self.emptyDetail = n == 1 and R.L("MULTI_ALL_ONE"):format(kind) or R.L("MULTI_ALL"):format(n, kind)
        self.emptyAction = R.L("MULTI_SHOW"..suffix):format(n)
    end

    local showMulti = showGroups == true and (self.active or (R.updated and n > 0))
    if not showMulti or self.active or n == 0 then setMultiPreview(false) end

    local x, gap = 12, 6
    for _, role in ipairs(roleOrder) do
        local btn, pop = rolePills[role], roleMenus[role]
        btn:SetShown(showRoles == true)
        if showRoles then
            pop:SetCategory(category)
            local choice = filters[role]
            local active = choice ~= nil
            local text = choice == "none" and R.L("ROLE_FILTER_NO"):format(btn.baseLabel)
                or choice == "has" and R.L("ROLE_FILTER_HAS"):format(btn.baseLabel)
                or btn.baseLabel
            if type(choice) == "number" then
                text = btn.baseLabel .. " " .. choice .. (choice == R.raidRoleCaps[role] and "+" or "")
            end
            btn:SetLabel(text)
            btn:SetState((active or btn._menuOpen) and "active" or "default")
            btn.chevron:SetShown(not active)
            btn.clearBtn:SetShown(active)
            local w = math.max(english and 68 or 66, 24 + math.ceil(measureWidth(btn.caption)) + filterRightPad)
            btn:SetButtonWidth(w, filterRightPad)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", x, -TITLE_CONTROL_Y)
            x = x + w + gap
            for _, item in ipairs(pop.items) do
                local selected = item.choiceValue == choice
                item:SetState(selected and "active" or "default")
                item.check:SetShown(selected)
            end
        end
    end

    multiBtn:SetShown(showMulti)
    if showMulti then
        local label = multiHideLabel(category)
        multiBtn:SetLabel(label)
        multiBtn:SetState(self.active and "active" or "default")
        multiBtn.clearBtn:SetShown(self.active)
        local rightPad = self.active and filterRightPad or 10
        local w = 10 + math.ceil(measureWidth(multiBtn.caption)) + rightPad
        multiBtn:SetButtonWidth(w, rightPad)
        multiBtn:ClearAllPoints()
        multiBtn:SetPoint("TOPLEFT", x, -TITLE_CONTROL_Y)
        if tip:IsOwned(multiBtn) then showMultiTooltip() end
    else
        tip:HideFor(multiBtn)
    end

    controls:SetShown(showRoles == true or showMulti)
end

local classes,roles={},{}
function R.resetPlayerFilters()
    for k in pairs(classes) do classes[k]=nil end
    for k in pairs(roles) do roles[k]=nil end
end
local function clearFilters()
    if players then
        R.resetPlayerFilters()
    else
        closeRoleMenus()
        for role in pairs(filters) do filters[role] = nil end
    end
    R.draw(true)
end
local playerBar=DS.createSurface(query,{x=selectX+selectW,y=0,w=refreshX-selectX-selectW,h=QUERY_H})
local classMenu,updateChoices
local function buildPlayerFilters()
    local classKeys={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
    local choices,portraits={},{}
    local function clearClasses()
        for key in pairs(classes) do classes[key]=nil end
        R.draw(true)
    end
    local gap,roleWidth,roleStep=DS.space.sm,86,90
    local roleStart=2*gap+1
    local roleEnd=roleStart+2*roleStep+roleWidth
    local classX=roleEnd+2*gap+1
    for _,x in ipairs({gap,roleEnd+gap}) do
        DS.addDivider(playerBar,"VERTICAL",{x=x,insetTop=11,insetBottom=11,color="borderControl"})
    end
    local classTrigger=R.createSelectTrigger(playerBar,{
        x=classX,y=TITLE_CONTROL_Y,w=170,h=DS.size.controlSm,placeholder=R.L("ALL_CLASSES"),
        onClick=function()
            if classMenu:IsOpen() then classMenu:SetOpen(false); return end
            R.dismiss()
            classMenu:SetOpen(true)
        end,
    })
    for i=1,2 do
        local icon=DS.createClassIcon(classTrigger,{size=16})
        icon:ClearAllPoints()
        icon:SetPoint("LEFT",9+(i-1)*19,0)
        portraits[i]=icon
    end
    classMenu=DS.createPopover(body,{
        stack=R.overlayStack,
        trigger=classTrigger,x=selectX+selectW+classX+170-324,y=TITLE_H+QUERY_H-2,w=324,h=150,
    })
    DS.createText(classMenu,{x=11,y=5,w=120,h=24,style="caption",text=R.L("SELECT_CLASSES"),color="accentBright"})
    local clear=DS.createButton(classMenu,{x=240,y=5,w=76,h=DS.size.controlSm,label=R.L("CLEAR_CLASSES"),variant="ghost",onClick=clearClasses})
    local reset=DS.createButton(playerBar,{x=472,y=TITLE_CONTROL_Y,w=60,h=DS.size.controlSm,label=R.L("RESET"),
        icon="close",variant="ghost",onClick=clearFilters})

    local iconLeft, iconSize, labelGap = 5, DS.size.detailIcon, english and 2 or DS.space.sm
    local function choice(parent,key,group,x,y,w,h)
        local button=DS.createButton(parent,{
            x=x,y=y,w=w,h=h,variant="secondary",textStyle="caption",
            label=ROLES[key] or classLabel(key),align="LEFT",
            padLeft=iconLeft+iconSize+labelGap,padRight=23,
            onClick=function()
                group[key]=not group[key] or nil
                R.draw(true)
            end,
        })
        local icon
        if ROLES[key] then
            icon=DS.createRoleIcon(button,{role=key,size=iconSize})
        else
            icon=DS.createClassIcon(button,{class=key,size=iconSize})
            if not (CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[key]) then setPortrait(icon,key) end
        end
        icon:ClearAllPoints()
        icon:SetPoint("LEFT",iconLeft,0)
        button.count=DS.createText(button,{x=w-23,y=0,w=21,h=h,
            align="CENTER",style="caption",color="textSecondary"})
        button.group=group
        choices[key]=button
    end
    for i,key in ipairs({"TANK","HEALER","DAMAGER"}) do
        choice(playerBar,key,roles,roleStart+(i-1)*roleStep,TITLE_CONTROL_Y,roleWidth,DS.size.controlSm)
    end
    for i,key in ipairs(classKeys) do
        choice(classMenu,key,classes,11+(i-1)%3*102,34+math.floor((i-1)/3)*37,98,DS.size.controlLg)
    end

    function classMenu:SetItemsEnabled(open)
        clear:EnableMouse(open)
        for _,key in ipairs(classKeys) do choices[key]:EnableMouse(open) end
    end

    function updateChoices(counts)
        for key,button in pairs(choices) do
            local selected=button.group[key]
            local n=counts[key] or 0
            button.count:SetText(tostring(n))
            button:SetControlEnabled(selected or n>0)
            button:SetState(selected and "active" or "default")
            button:SetAlpha((selected or n>0) and 1 or .5)
            DS.setTextColor(button.count,selected and "accentBright" or "textSecondary")
        end
        local picked={}
        for _,key in ipairs(classKeys) do
            if classes[key] then picked[#picked+1]=key end
        end
        local n=#picked
        local showNames=n<=2
        local names={}
        for i,icon in ipairs(portraits) do
            local key=showNames and picked[i] or nil
            setPortrait(icon,key)
            if key then names[i]=classLabel(key) end
        end
        local caption = showNames and table.concat(names,R.L("LIST_SEPARATOR")) or R.L("SELECTED_CLASSES_COUNT"):format(n)
        classTrigger:SetValue(caption, showNames and n*19 or 0)
        if n==2 and english and classTrigger.caption:GetUnboundedStringWidth()>classTrigger.caption:GetWidth() then
            classTrigger:SetValue(R.L("SELECTED_CLASSES_COUNT"):format(n), n*19)
        end
        clear:SetShown(n>0)
        local active=n>0 or next(roles)~=nil
        reset:SetShown(active)
        return active
    end
end

-- Column Header
local head = DS.createSurface(body, {
    x = 0,
    y = TITLE_H + QUERY_H,
    w = BODY_W,
    h = HEAD_H,
    bg = "bgColHead",
})
DS.addDivider(head, "HORIZONTAL", { color = "borderSubtle" })

local function heading(col, text, align)
    return DS.createText(head, { x = col.x, y = 0, w = col.w, h = HEAD_H, style = "caption",
        color = "textFaint", align = align, text = text })
end
local activityHeader=heading(COLS.activity, R.L("ACTIVITY"))
local sortLabels = {latest=R.L("SORT_LATEST"), desc=R.L("SORT_DESC"), asc=R.L("SORT_ASC")}
local footerSort = {latest=R.L("SORT_LATEST"), desc=R.L("FOOTER_SORT_DESC"), asc=R.L("FOOTER_SORT_ASC")}
local function showSortHint(button)
    tip:Begin(button, { minWidth = 200 })
    tip:AddTitle(R.L("CURRENT_SORT_VALUE"):format(R.L("CURRENT_SORT"), sortLabels[R.sortMode]))
    tip:AddLine(R.L("SWITCH_SORT"):format(sortLabels[R.nextSort[R.sortMode]]), "textSecondary")
    tip:Finish()
end
local sortBtn = DS.createButton(head, {
    x = COLS.number.x - 6,
    y = (HEAD_H - DS.size.controlXs) / 2,
    w = COLS.number.w + 12,
    h = DS.size.controlXs,
    variant = "ghost",
    textStyle = "caption",
    align = "LEFT",
    padLeft = 6,
    padRight = 6,
    underline = true,
    label = R.L("SIZE"),
    onEnter = showSortHint,
    onLeave = function(self) tip:HideFor(self) end,
    onClick = function(self)
        R.sortMode = R.nextSort[R.sortMode]
        R.db.sortMode = R.sortMode
        R.draw(true)
        if tip:IsOwned(self) then showSortHint(self) end
    end,
})
sortBtn.up = createCaret(sortBtn, 7, true)
sortBtn.down = createCaret(sortBtn, 7, false)
local leaderHeader=heading(COLS.leader, R.L("LEADER"))
local teamHeader = heading(COLS.composition, R.L("ROLES"))
local noteHeader = heading(COLS.note, R.L("NOTE"))
local actionHeader=heading(COLS.action, R.L("CONTACT"), "CENTER")
local playerHeaders={
    heading(PLAYER.activity,R.L("ACTIVITY")),heading(PLAYER.leader,R.L("PLAYER")),heading(PLAYER.number,R.L("LEVEL"),"CENTER"),
    heading(PLAYER.composition,R.L("ROLES_2")),heading(PLAYER.area,R.L("ZONE")),
    heading(PLAYER.note,R.L("NOTE")),heading(PLAYER.action,R.L("ACTION"),"CENTER"),
}

-- Listing Viewport & Empty State
local bindViewport,undoBlock,openBlockedLeaders,closeBlockedLeaders,blockedModal,blockedEntry
local function utf8Ends(text)
    local ends = {}
    local i, len = 1, #text
    while i <= len do
        local b = text:byte(i)
        local step = b >= 240 and 4 or b >= 224 and 3 or b >= 192 and 2 or 1
        i = math.min(len + 1, i + step)
        ends[#ends + 1] = i - 1
    end
    return ends
end
local undoMaxW = 314
local function layoutUndoBlock()
    if not undoBlock or not undoBlock.nameKey then return end
    local maxW = undoBlock._maxW or undoMaxW
    local minW = math.min(120, maxW)
    local padW = 22
    local name = undoBlock.nameKey
    local full = R.L("UNDO_BLOCK"):format(name)
    undoBlock:SetLabel(full)
    local fullW = math.ceil(measureWidth(undoBlock.caption))
    if fullW + padW <= maxW then
        undoBlock:SetButtonWidth(math.min(maxW, math.max(minW, fullW + padW)))
        return
    end
    local ends = utf8Ends(name)
    local lo, hi, bestText, bestW = 1, #ends - 1, nil, nil
    while lo <= hi do
        local mid = math.floor((lo + hi) / 2)
        local prefix = name:sub(1, ends[mid]):gsub("%s+$", "")
        if prefix == "" then
            lo = mid + 1
        else
            local candidate = R.L("UNDO_BLOCK"):format(prefix .. "…")
            undoBlock:SetLabel(candidate)
            local w = math.ceil(measureWidth(undoBlock.caption))
            if w + padW <= maxW then
                bestText, bestW = candidate, w
                lo = mid + 1
            else
                hi = mid - 1
            end
        end
    end
    if bestText then
        undoBlock:SetLabel(bestText)
        undoBlock:SetButtonWidth(math.min(maxW, math.max(minW, bestW + padW)))
        return
    end
    local short = R.L("UNDO_BLOCK_SHORT")
    undoBlock:SetLabel(short)
    local shortW = math.ceil(measureWidth(undoBlock.caption))
    undoBlock:SetButtonWidth(math.min(maxW, math.max(minW, shortW + padW)))
end
local function blockedCount()
    local count = 0
    if R.db and R.db.blockedLeaders then
        for name, blocked in pairs(R.db.blockedLeaders) do
            if blocked == true and type(name) == "string" then count = count + 1 end
        end
    end
    return count
end
local listScroll = DS.createScrollArea(body, {
    x = 0,
    y = LIST_Y,
    w = LIST_W,
    h = LIST_H,
    step = ROW_H,
    trackOffset = 3,
    onScroll = function(y) tip:Hide();bindViewport(y) end,
})

local emptyState = resultMessage(body, {
    x = 0,
    y = LIST_Y,
    w = LIST_W,
    h = LIST_H,
})

local loadingIcon = DS.createIcon(body, "refresh", {
    size = 24, point = "CENTER", relTo = emptyState, oy = 15, color = "accent",
})
local loadingLabel = DS.createText(body, {
    x = 0, y = LIST_Y + math.floor(LIST_H / 2) + 6, w = LIST_W, h = 22,
    style = "body", color = "textSecondary", align = "CENTER",
})
loadingLabel:SetText(R.L("SEARCHING_DOTS"))
loadingIcon:Hide()
loadingLabel:Hide()

-- Footer Bar
local footerBar = DS.createSurface(body, {
    x = 0,
    y = FOOTER_Y,
    w = BODY_W,
    h = FOOTER_H,
    bg = "bgFooter",
})
DS.addDivider(footerBar, "HORIZONTAL", { edge = "TOP", color = "borderSubtle" })

local version = R.version
local versionLabel, versionDivider
if version ~= "" then
    versionLabel = DS.createText(footerBar, {
        text="v"..version:gsub("^[vV]", ""), style="micro",
        color="textFaint", align="RIGHT",
    })
    versionLabel:SetAlpha(0.9)
    versionDivider = DS.addDivider(footerBar, "VERTICAL", {insetTop=10,insetBottom=10,color="borderControl"})
end
local statusBadge = footerStatus(footerBar)
local footerLeft = DS.createText(footerBar, {
    x = 14,
    y = 0,
    w = 310,
    h = FOOTER_H,
    style = "caption",
    color = "textMuted",
})

local footerRight = DS.createText(footerBar, {
    w = 90,
    h = FOOTER_H,
    style = "caption",
    color = "textFaint",
    align = "RIGHT",
    text = footerSort[R.sortMode] or R.L("SORT_LATEST"),
})
local countInset = DS.space.md
local blockedDivider = DS.addDivider(footerBar, "VERTICAL", {insetTop=10,insetBottom=10,color="borderControl"})
blockedEntry = DS.createButton(footerBar, {
    w = 110,
    h = DS.size.controlSm,
    variant = "footerEntry",
    colorMotion = "control",
    textStyle = "caption",
    align = "LEFT",
    padLeft = DS.space.md,
    padRight = DS.space.md,
    icon = "delisted",
    iconSize = 12,
    iconGap = 5,
    iconOffsetY = -1,
    label = R.L("BLOCKED_FOOTER"),
    onClick = function()
        if blockedModal and blockedModal:IsOpen() then
            closeBlockedLeaders()
        else
            openBlockedLeaders()
        end
    end,
})
blockedEntry.countLabel = DS.createText(blockedEntry, {
    w = 28,
    h = DS.size.controlSm,
    style = "caption",
    color = "textFaint",
    align = "RIGHT",
    text = "(0)",
})
blockedEntry.countLabel:SetPoint("RIGHT", blockedEntry, "RIGHT", -countInset, 0)
blockedEntry._count = 0
local baseBlockedEntryStyle = blockedEntry.ApplyStyle
function blockedEntry:ApplyStyle(instant)
    baseBlockedEntryStyle(self, instant)
    local color = self._state == "active" and "accentBright"
        or (self._count and self._count > 0) and "accent"
        or self._hovered and "textMuted" or "textFaint"
    DS.setTextColor(self.countLabel, color)
end
blockedEntry:ApplyStyle()
R.blockedEntry = blockedEntry

local lastFooterSort, lastFooterCount
local function layoutFooter(force)
    local count = blockedCount()
    local sortText = footerRight:GetText() or ""
    if not force and sortText == lastFooterSort and count == lastFooterCount then return end
    lastFooterSort, lastFooterCount = sortText, count

    -- Measure from the text edges. The extra width on a right-aligned
    -- FontString and the button hit area's padding are not visible gaps.
    local function placeLabel(label, divider, right, maxWidth)
        local textW = math.min(maxWidth, math.ceil(measureWidth(label)))
        local width = textW + 2
        label:ClearAllPoints()
        label:SetSize(width, FOOTER_H)
        label:SetPoint("TOPLEFT", right - width, 0)
        local dividerX = right - textW - DS.space.lg - divider:GetWidth()
        divider:ClearAllPoints()
        divider:SetPoint("TOPLEFT", dividerX, -10)
        divider:SetPoint("BOTTOMLEFT", dividerX, 10)
        return dividerX - DS.space.lg
    end
    local right = BODY_W - 14
    if versionLabel then right = placeLabel(versionLabel, versionDivider, right, 158) end
    local entryRight = placeLabel(footerRight, blockedDivider, right, 114) + countInset

    blockedEntry._count = count
    blockedEntry.countLabel:SetText("(" .. count .. ")")
    local labelW = math.ceil(measureWidth(blockedEntry.caption))
    local countW = math.ceil(measureWidth(blockedEntry.countLabel)) + 2
    local entryW = 8 + blockedEntry._iconSize + blockedEntry._iconGap + labelW + 4 + countW + countInset
    local entryX = entryRight - entryW
    blockedEntry:ClearAllPoints()
    blockedEntry:SetPoint("TOPLEFT", entryX, -(FOOTER_H - DS.size.controlSm)/2)
    blockedEntry.countLabel:SetWidth(countW)
    blockedEntry:SetButtonWidth(entryW, countW + countInset + 4)
    blockedEntry:ApplyStyle()

    local badgeX = 334
    if entryX - 10 - badgeX < 180 then
        badgeX = math.max(220, entryX - 10 - 180)
    end
    footerLeft:SetWidth(math.max(100, badgeX - 14 - 10))
    undoMaxW = math.max(120, badgeX - 12 - 8)
    if undoBlock then
        undoBlock._maxW = undoMaxW
        if undoBlock:IsShown() then
            layoutUndoBlock()
        end
    end
    local badgeWidth = math.max(0, entryX - badgeX - 10)
    statusBadge:ClearAllPoints()
    statusBadge:SetPoint("TOPLEFT", badgeX, -4)
    statusBadge:SetWidth(badgeWidth)
    statusBadge.label:SetWidth(math.max(0, badgeWidth - 24))
end

-- Created only on the first empty visit. Other empty states keep their own actions.
local welcome
local function createWelcome()
    local box=DS.createSurface(body,{x=0,y=LIST_Y,w=BODY_W,h=LIST_H})
    local landscape=box:CreateTexture(nil,"BACKGROUND")
    landscape:SetAllPoints(box)
    landscape:SetTexture("Interface\\AddOns\\RallyCall\\RallyValley.blp")
    landscape:SetAlpha(.5)
    local recentY=147
    local cluster=DS.createSurface(box,{w=BODY_W,h=recentY+DS.size.controlMd})
    local center=BODY_W/2
    local horn=cluster:CreateTexture(nil,"ARTWORK")
    horn:SetSize(38,38)
    horn:SetPoint("TOP",0,0)
    horn:SetTexture("Interface\\AddOns\\RallyCall\\RallyHorn.tga")
    for _,side in ipairs({-1,1}) do
        local rule=cluster:CreateTexture(nil,"ARTWORK")
        rule:SetPoint("TOP",side*54,-19)
        rule:SetSize(46,1)
        DS.setFill(rule,"accentDim")
        rule:SetAlpha(.55)
    end
    local title=DS.createText(cluster,{x=0,y=50,w=BODY_W,h=26,size=17,align="CENTER",color="textPrimary"})
    local start=DS.createButton(cluster,{x=center-63,y=93,w=126,h=DS.size.controlLg,variant="primary",
        label=R.L("CHOOSE_ACTIVITY"),padRight=14,onClick=function() R.menu() end})
    DS.createIcon(start,"chevron",{point="RIGHT",ox=english and -11 or -21,size=10,color="accentBright"})
    local recent=DS.createSurface(cluster,{w=BODY_W,h=DS.size.controlMd})
    local label=DS.createText(recent,{x=0,y=0,w=52,h=DS.size.controlMd,style="caption"})
    label:SetText(R.L("RECENTLY_VIEWED"))
    local shortcuts={}
    for i=1,3 do
        local button=DS.createButton(recent,{w=160,h=DS.size.controlMd,textStyle="caption",onClick=function(self)
            if self.activity then R.select(self.activity) end
        end})
        shortcuts[i]=button
    end
    local rendered
    function box:Refresh()
        title:SetText(players and R.L("FINDING_PLAYERS") or R.L("FINDING_GROUPS"))
        local items=R.recentActivities()
        if items==rendered then return end
        rendered=items
        local width=52
        for i,button in ipairs(shortcuts) do
            local item=items[i]
            button.activity=item
            button:SetShown(item~=nil)
            if item then
                button.caption:SetWidth(260)
                button:SetLabel(item.name)
                local w=math.min(270,math.max(60,math.ceil(button.caption:GetStringWidth())+18))
                button:SetWidth(w)
                button.caption:SetWidth(w)
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT",width,0)
                width=width+w+8
            end
        end
        recent:SetShown(#items>0)
        recent:ClearAllPoints()
        recent:SetPoint("TOPLEFT",math.floor((BODY_W-width+8)/2),-recentY)
        cluster:ClearAllPoints()
        cluster:SetPoint("TOP",0,#items>0 and -104 or -128)
    end
    return box
end

local clearEmpty = DS.createButton(emptyState, {
    w=134, h=DS.size.controlSm, label=R.L("CLEAR_ROLE_FILTERS"),
    onClick=function()
        if not activityFilter.emptyAction then return clearFilters() end
        activityFilter.active = false
        R.draw(true)
    end,
})
clearEmpty:SetPoint("TOP",0,-math.floor(LIST_H/2)-32)
local filteredOut, allBlocked = false, false
local function updateEmptyState(count)
    local loading = R.manualLoading == true
    loadingIcon:SetShown(loading)
    loadingIcon:SetBusy(loading, not loading)
    loadingLabel:SetShown(loading)
    if loading then
        emptyState:Hide()
        if welcome then welcome:Hide() end
        return
    end
    if not R.selected and count==0 then
        emptyState:Hide()
        if not welcome then welcome=createWelcome() end
        welcome:Refresh()
        welcome:Show()
        return
    end
    if welcome then welcome:Hide() end
    clearEmpty:SetShown(filteredOut)
    if filteredOut then
        clearEmpty:SetLabel(activityFilter.emptyAction or R.L(players and "CLEAR_PLAYER_FILTERS" or "CLEAR_ROLE_FILTERS"))
        clearEmpty:SetButtonWidth(activityFilter.emptyAction and 174 or 134)
        emptyState:SetMessage(R.L(players and "NO_MATCHING_PLAYERS" or "NO_MATCHING_GROUPS"), activityFilter.emptyDetail)
        emptyState:Show()
        return
    end
    if count > 0 then
        emptyState:Hide()
        return
    end
    if allBlocked then
        emptyState:SetMessage(R.L("ALL_GROUPS_BLOCKED"), R.L("ALL_GROUPS_BLOCKED_HINT"))
        emptyState:Show()
        return
    end
    local sel = R.activeSelection()
    if R.searchStart and not R.updated then
        local names = {}
        for i, item in ipairs(sel) do names[i] = item.name end
        emptyState:SetMessage(players and R.L("FINDING_PLAYERS") or R.L("FINDING_GROUPS"), table.concat(names, R.L("LIST_SEPARATOR")))
    elseif not R.updated then
        emptyState:SetMessage(R.message and R.message ~= "" and R.message or R.L("WAITING_FOR_RESULTS"))
    else
        emptyState:SetMessage(players and R.L("NO_PLAYERS_FOR_ACTIVITY") or R.L("NO_GROUPS_FOR_ACTIVITY"))
    end
    emptyState:Show()
end

function R.updateInvites(cooldown)
    if not players then return end
    for _,b in ipairs(playerWidgets) do
        if b.row and cooldown[b.row.leader] and b.invite:IsShown() then paintInvite(b,b.row) end
    end
end
-- Recycle a fixed ring. A one-row scroll only binds the entering row.
local poolSize=LIST_H/ROW_H+2
local teamColumn,noteX
bindViewport=function(y,force)
    if blockMenu and blockMenu:IsOpen() and (force or blockMenu.scroll~=y) then blockMenu:Hide() end
    local widgets=players and playerWidgets or groupWidgets
    local first=math.max(1,math.floor(y/ROW_H))
    local last=math.min(#display,first+poolSize-1)
    for i=first,last do
        local slot=(i-1)%poolSize+1
        local b=widgets[slot]
        if not b then
            b=rowWidget(listScroll.child,players,activityFilter)
            widgets[slot]=b
        end
        if b.index~=i then
            b.index=i
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",0,-(i-1)*ROW_H)
        end
        if force or b.row~=display[i] then paint(b,display[i],teamColumn,noteX) end
    end
    for _,b in ipairs(widgets) do
        if b.row and (b.index<first or b.index>last) then paint(b,nil) end
    end
end

function R.repaint(key)
    for _,b in ipairs(players and playerWidgets or groupWidgets) do
        if b.row and b.row.key==key then
            paint(b,b.row,teamColumn,noteX)
            return
        end
    end
end

-- Rebuild the list when an update can change visibility or sort order.
function R.patchRows(rows,old)
    if #rows~=#old then return false end
    local replacements={}
    for i,r in ipairs(rows) do
        local prev=old[i]
        if r.delisted then return false end
        if r~=prev then
            if r.key~=prev.key or r.own or prev.own or prev.delisted
                or R.blocked(r)~=R.blocked(prev)
                or (not players and r.multiActivity~=prev.multiActivity)
                or r.n~=prev.n or r.created~=prev.created or r.class~=prev.class
                or r.roles.TANK~=prev.roles.TANK or r.roles.HEALER~=prev.roles.HEALER
                or r.roles.DAMAGER~=prev.roles.DAMAGER then return false end
            if blockMenu and blockMenu:IsOpen() and blockMenu.key==r.key and blockMenu.nameKey~=r.leader then
                blockMenu:Hide()
            end
            replacements[prev]=r
        end
    end
    for i,row in ipairs(display) do
        if replacements[row] then display[i]=replacements[row] end
    end
    bindViewport(listScroll:GetScroll())
    return true
end

local function draw(reset)
    local y = reset and 0 or listScroll:GetScroll()
    local anchor = display[math.floor(y / ROW_H) + 1]
    local selection = R.activeSelection()
    local ok, pinned = pcall(R.pin, selection, R.rows, players and not R.manualLoading)
    -- The selected activity controls the entire table, including pinned rows.
    for _,b in ipairs(players and groupWidgets or playerWidgets) do
        if b.row then paint(b,nil) end
    end
    for _,h in ipairs(playerHeaders) do h:SetShown(players) end
    for _,h in ipairs({activityHeader,leaderHeader,sortBtn,noteHeader,actionHeader}) do h:SetShown(not players) end
    groupsTab:SetState(players and "default" or "active")
    playersTab:SetState(players and "active" or "default")
    if players and not classMenu then buildPlayerFilters() end
    playerBar:SetShown(players)
    if R.manualLoading or not ok or (not players and pinned and pinned.n<=1) then pinned=nil end
    local activity = R.selected or (pinned and pinned.activity)
    local showTeam = not players and showsTeam(activity)
    local descriptionX = showTeam and COLS.note.x or COLS.composition.x
    teamHeader:SetShown(showTeam)
    positionNote(noteHeader, descriptionX, 0)
    actionHeader:SetPoint("TOPLEFT",contactLeft(),0)
    actionHeader:SetWidth(R.db.showIntro and actionW or whisperW)
    local showGroups = not players and R.selected ~= nil
    local showRoles = showGroups and filtersByCategory[R.selected.category] ~= nil
    if showRoles then filters = filtersByCategory[R.selected.category] end
    local applied,stats,counts
    if players then
        display,stats,counts=R.players(R.rows,pinned,classes,roles)
        applied=updateChoices(counts)
    else
        local roleFilters = showRoles and next(filters) and filters or nil
        local singleOnly = showGroups and activityFilter.active
        applied = singleOnly or roleFilters ~= nil
        display,stats=R.visible(R.rows,pinned,R.sortMode,roleFilters,true,singleOnly)
    end

    activityFilter:Refresh(showGroups, showRoles, showGroups and R.selected.category, stats)
    listScroll:SetContentHeight(#display * ROW_H)

    if not reset and anchor then
        for i,row in ipairs(display) do
            if row.key==anchor.key then y=(i-1)*ROW_H+y%ROW_H;break end
        end
    end
    teamColumn,noteX=showTeam,descriptionX
    listScroll:ScrollTo(y)
    bindViewport(listScroll:GetScroll(),true)
    filteredOut = applied and stats.total > 0 and stats.matched == 0
    allBlocked = not players and stats.total == 0 and (stats.blocked or 0) > 0
    updateEmptyState(#display)

    layoutSelector()
    local latest = R.sortMode == "latest"
    sortBtn:SetState(latest and "default" or "active")
    for direction, arrow in pairs({asc=sortBtn.up, desc=sortBtn.down}) do
        arrow:SetPoint("LEFT", sortBtn, "LEFT", 32, latest and (direction=="asc" and 2.25 or -2.25) or 0)
        arrow:SetVertexColor(DS.rgba(latest and "textSecondary" or "accentBright"))
        arrow:SetShown(latest or R.sortMode == direction)
    end
    R.syncAuto()

    local summary
    if applied then
        summary = R.L(players and "SHOWING_PLAYERS_COUNT" or "SHOWING_COUNT"):format(stats.matched, stats.total)
        if #display > stats.matched then summary = summary .. R.L("PINNED_ONE") end
        if not players and stats.unknown > 0 then summary = summary .. " · " .. R.L("UNKNOWN_ROLES_COUNT"):format(stats.unknown) end
    else
        summary = R.L(players and "TOTAL_PLAYERS_COUNT" or "TOTAL_COUNT"):format(#display)
    end
    footerLeft:SetText(R.manualLoading and "" or R.selected and summary or R.L("UNSELECTED_ACTIVITY"))
    footerRight:SetText(players and R.L("SORT_LATEST") or footerSort[R.sortMode])
    layoutFooter()
end
R.draw = draw

local function unblock(name)
    if not name then return end
    R.db.blockedLeaders[name] = nil
    if undoBlock and undoBlock.nameKey == name then undoBlock:Hide() end
    draw()
    if blockedModal and blockedModal:IsOpen() then
        blockedModal:Refresh(true)
    end
end

function R.confirmBlock(widget)
    R.dismiss()
    if not blockMenu then
        blockMenu = DS.createContextMenu(body, {
            stack = R.overlayStack,
            minW = english and 204 or 176,
            maxW = 276,
            rowH = DS.size.controlMd,
        })
        blockMenu._onHide = function(self)
            local prev = self.widget
            self.widget, self.key, self.nameKey = nil, nil, nil
            if prev and prev.syncVisual then prev.syncVisual() end
        end
        blockMenu.blockItem = blockMenu:AddItem({
            variant = "menuItemDanger",
            icon = "delisted",
            label = R.L("BLOCK_LEADER"),
            onClick = function()
                local targetWidget = blockMenu.widget
                local row = targetWidget and targetWidget.row
                local key, name = blockMenu.key, blockMenu.nameKey
                blockMenu:Close()
                if not R.canBlockLeader(row) or row.key ~= key or row.leader ~= name then return end
                R.db.blockedLeaders[name] = true
                draw()
                undoBlock.nameKey = name
                layoutUndoBlock()
                undoBlock:Show()
                DS.appear(undoBlock, "control")
                local stamp = {}
                undoBlock.stamp = stamp
                C_Timer.After(8, function() if undoBlock.stamp == stamp then undoBlock:Hide() end end)
            end,
        })
        blockMenu.manageItem = blockMenu:AddItem({
            variant = "menuItem",
            icon = "list",
            label = R.L("MANAGE_BLOCKED_LEADERS"),
            hasMeta = true,
            onClick = function()
                blockMenu:Close()
                openBlockedLeaders()
            end,
        })
        undoBlock = DS.createButton(footerBar, {
            x = 12,
            y = 4,
            w = 314,
            h = DS.size.controlSm,
            variant = "ghost",
            state = "active",
            textStyle = "caption",
            align = "LEFT",
            padLeft = 10,
            padRight = 10,
            accentBar = true,
            accentInset = 3,
            onClick = function(self) unblock(self.nameKey) end,
        })
        undoBlock._maxW = undoMaxW
        undoBlock:SetScript("OnShow", function() footerLeft:Hide() end)
        undoBlock:HookScript("OnHide", function()
            undoBlock.nameKey = nil
            DS.fade(undoBlock, 1)
            footerLeft:Show()
        end)
        undoBlock:Hide()
    end
    local count = blockedCount()
    blockMenu.manageItem.meta:SetText(count > 0 and tostring(count) or "")
    blockMenu.widget, blockMenu.key, blockMenu.nameKey = widget, widget.row.key, widget.row.leader
    blockMenu.scroll = listScroll:GetScroll()
    local r, g, b = DS.classRGB(widget.row.class)
    blockMenu:Open({
        title = widget.row.leader,
        titleRGB = widget.row.class and { r, g, b } or nil,
        titleColor = "accentBright",
        fallbackX = leaderX,
        fallbackY = LIST_Y + (widget.index - 1) * ROW_H - blockMenu.scroll + math.floor(ROW_H / 2),
    })
    if widget.syncVisual then widget.syncVisual() end
end

local function containsLocalized(msg, keys)
    for _, key in ipairs(keys) do
        local text = R.L(key)
        if text and text ~= "" then
            -- Formatted messages contain placeholders such as %d. Match the
            -- stable prefix as well so status classification works in every
            -- locale after formatting.
            local prefix = text:match("^(.-)%%")
            if (msg:find(text, 1, true) or (prefix and prefix ~= "" and msg:find(prefix, 1, true))) then
                return true
            end
        end
    end
    return false
end

local function classifyStatus(msg)
    if not msg or msg == "" then return "info" end
    if containsLocalized(msg, {
        "SEARCH_FAILED", "SEARCH_FAILED_REFRESH_MANUALLY", "SEARCH_TIMEOUT",
        "SEARCH_RESTRICTED", "NATIVE_WHISPER_UNAVAILABLE", "INTRO_FAILED", "INTRO_TIMEOUT",
        "UNABLE_TO_OPEN_WHISPER_TRY_AGAIN_LATER", "RESULTS_UNAVAILABLE_OR_MISMATCHED_TRY_AGAIN",
        "COULD_NOT_CONFIRM_SUCCESS_CHECK_THE_CURRENT_LISTING",
    }) then
        return "danger"
    end
    if containsLocalized(msg, {
        "LISTING_EXPIRED_PUBLISH_AGAIN", "THE_GROUP_IS_FULL_LISTING_ENDED", "INTRO_DRAFT_BUSY",
        "MISSING", "SEARCH_PAUSED_IN_COMBAT", "CHOOSE_AN_ACTIVITY_FIRST",
    }) then
        return "warning"
    end
    return "info"
end

function R.status()
    local searching = R.searchStart ~= nil
    local label = R.L("REFRESH")
    if searching then
        local sec = math.max(0, math.floor(GetTime() - R.searchStart))
        label = sec > 0 and R.L("SEARCHING_SECONDS"):format(sec) or R.L("SEARCHING")
    end
    if refreshBtn.caption:GetText() ~= label then refreshBtn:SetLabel(label) end
    refreshBtn:SetState(searching and "busy" or "default", not R.selected)
    statusBadge:SetStatus(R.message, classifyStatus(R.message))
    if #display == 0 then updateEmptyState(0) end
end

-- Activity Dropdown Popover (shared by Find Groups and Find Players)
local MENU_ROW_H = DS.size.controlMd
local MENU_W, MENU_MAX_H, CATEGORY_W = english and 540 or 498, 12 * MENU_ROW_H, 134
local MENU_FOOTER_H = 42
local LEVEL_W = english and 60 or 56
local PIN_W, PIN_H, PIN_GAP = 22, DS.size.controlXs, 6
menu = DS.createPopover(body, {closeOnEscape=false,closeOnOutside=false,
    trigger = selector,
    x = selectX,
    y = TITLE_H + QUERY_H - 2,
    w = MENU_W,
    h = MENU_MAX_H + 8,
})

local ITEM_W = MENU_W - CATEGORY_W - 8

-- Paint through the scrollbar gutter, but keep the columns on the row grid.
local REAL_HEADER_H = 24
local CURRENCY_RIGHT = ITEM_W - 8 - LEVEL_W - PIN_GAP - PIN_W - 11
local PIN_X
local details
local menuItems = {}
local realHeader = DS.createSurface(menu,{x=CATEGORY_W,y=1,w=MENU_W-CATEGORY_W-1,h=REAL_HEADER_H,bg="bgColHead"})
menu.realHeader=realHeader
local headerMeasured = false
local layoutRealHeader
do
    DS.addDivider(realHeader,"HORIZONTAL",{color="borderSubtle"})
    local iconSize, iconGap = 13, 2
    local cell = DS.createSurface(realHeader,{kind="Button"})
    local label = DS.createText(cell,{x=iconSize+iconGap,y=0,style="caption",text=R.L("REALS_HEADER"),color="accent"})
    local level = DS.createText(realHeader,{style="caption",align="CENTER",color="textMuted"})
    local entrance = DS.createText(realHeader,{y=0,w=PIN_W+6,h=REAL_HEADER_H,
        style="caption",text=R.L("ENTRANCE"),align="CENTER",color="textMuted"})
    realHeader.cell=cell
    realHeader.icon=coinTexture(cell,0,iconSize)
    realHeader.label=label
    realHeader.level=level
    realHeader.entrance=entrance
    layoutRealHeader = function()
        label:SetWidth(200)
        local measuredLabel = math.ceil(measureWidth(label))
        local labelW = measuredLabel > 0 and measuredLabel or (english and 84 or 48)
        label:SetSize(labelW,REAL_HEADER_H)
        cell:SetSize(iconSize+iconGap+labelW,REAL_HEADER_H)
        cell:ClearAllPoints()
        cell:SetPoint("TOPRIGHT",realHeader,"TOPLEFT",CURRENCY_RIGHT,0)
        -- LEVEL_W includes unused space to the left of the right-aligned text.
        -- Measure a two-digit range once so the whole pin column stays straight.
        level:SetWidth(LEVEL_W)
        level:SetText(R.activityLevelLabel({suggestedMin=58,suggestedMax=60}))
        local measuredRange = math.ceil(measureWidth(level))
        local rangeW = math.min(LEVEL_W, measuredRange > 0 and measuredRange or (english and 44 or 42))
        local rangeX = ITEM_W - 8 - rangeW
        level:SetText(R.L("LEVEL"))
        level:SetSize(rangeW,REAL_HEADER_H)
        level:ClearAllPoints()
        level:SetPoint("TOPLEFT",rangeX,0)
        PIN_X = math.floor((CURRENCY_RIGHT + rangeX - PIN_W)/2 + 0.5)
        entrance:ClearAllPoints()
        entrance:SetPoint("TOPLEFT",PIN_X-3,0)
        for _,btn in ipairs(menuItems) do
            if btn.pinBtn then
                btn.pinBtn:ClearAllPoints()
                btn.pinBtn:SetPoint("TOPLEFT",PIN_X,-(MENU_ROW_H-PIN_H)/2)
            end
        end
        headerMeasured = measuredLabel > 0 and measuredRange > 0
    end
    layoutRealHeader()
    realHeader:EnableMouse(true)
    realHeader:SetScript("OnEnter",function()
        if details then details:Clear() end
    end)
    cell:SetScript("OnEnter",function(self)
        if details then details:Clear() end
        realTooltip(self)
    end)
    cell:SetScript("OnLeave",function(self) tip:HideFor(self) end)
end
realHeader:Hide()

local showCategory
local draftCat, draftIds, viewingCat = nil, {}, nil
local function copyArray(src)
    local out = {}
    if src then
        for i, v in ipairs(src) do out[i] = v end
    end
    return out
end
local function draftIndex(id)
    for i, v in ipairs(draftIds) do
        if v == id then return i end
    end
end
local function draftHas(id)
    return draftIndex(id) ~= nil
end
local function isDraftDirty()
    local sel = R.activeSelection()
    if #draftIds ~= #sel then return true end
    if #draftIds == 0 then return false end
    if draftCat ~= sel[1].category then return true end
    local set = {}
    for _, item in ipairs(sel) do set[item.id] = true end
    for _, id in ipairs(draftIds) do
        if not set[id] then return true end
    end
    return false
end

local menuScroll = DS.createScrollArea(menu, {
    x = CATEGORY_W,
    y = 4,
    w = ITEM_W,
    h = MENU_MAX_H,
    step = MENU_ROW_H,
    trackOffset = 2,
    onScroll = function()
        menu.details:Clear()
        tip:Hide()
    end,
})
menu.scroll = menuScroll

local menuFooter = DS.createSurface(menu, {
    w = MENU_W - 2, h = MENU_FOOTER_H, bg = "bgFooter",
})
menuFooter:SetPoint("BOTTOMLEFT", menu, "BOTTOMLEFT", 1, 1)
DS.addDivider(menuFooter, "HORIZONTAL", { edge = "TOP", color = "borderSubtle" })
menuFooter.dirtyDot = DS.createSurface(menuFooter, {
    x = DS.space.xl, y = (MENU_FOOTER_H - 5) / 2, w = 5, h = 5, bg = "accent",
})
menuFooter.dirtyDot:Hide()
menuFooter.summary = DS.createText(menuFooter, {
    x = DS.space.xl, y = 0, w = 220, h = MENU_FOOTER_H,
    style = "caption", color = "textSecondary",
})
local commitDraft
do
    local actions = R.createFooterActions(menuFooter, {
        primary="SEARCH", onPrimary=function() commitDraft() end,
        secondary="CANCEL", onSecondary=function() menu:Close() end,
        auxiliary="CLEAR", onAuxiliary=function()
            draftIds = {}
            showCategory(viewingCat, menuScroll:GetScroll(), true)
        end,
    })
    menuFooter.applyBtn, menuFooter.cancelBtn = actions.primary, actions.secondary
    menuFooter.clearBtn, menuFooter.contentRight = actions.auxiliary, actions.contentRight
end
menuFooter:Hide()
menu.footer = menuFooter

local categorySidebar = DS.createSidebar(menu, {
    x=4, y=4, w=CATEGORY_W-8, items=categoryLabels(),
    onChange=function(index) showCategory(R.categories[index].id) end,
})
-- The popover already frames both columns.
categorySidebar:SetSurface("transparent", "transparent")
local catalog,catalogAt
function R.invalidateCatalog()
    catalogAt=nil
end

-- The client catalog takes precedence, even below the usual raid level.
function R.createActivityEmptyState(parent, opts)
    local box = DS.createSurface(parent,{x=opts.x,y=opts.y,w=opts.w,h=opts.h})
    box:Hide()

    -- The 712-unit dialog is 950 pixels wide in the reference screenshot.
    -- Anchor all four elements to the center so the selector can resize.
    local width = opts.w - 40
    local icon = box:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\AddOns\\RallyCall\\RaidLock.tga")
    icon:SetSize(26, 26)
    icon:SetPoint("CENTER", box, "CENTER", 0, 39)
    local title = DS.createText(box, {w=width,h=17,style="control",align="CENTER"})
    local desc = DS.createText(box, {w=width,h=16,style="micro",color="textMuted",align="CENTER"})
    desc:SetPoint("CENTER", box, "CENTER", 0, -16)
    local level = DS.createText(box, {w=width,h=14,style="micro",color="textFaint",align="CENTER"})
    level:SetPoint("CENTER", box, "CENTER", 0, -38)

    function box:SetCategory(category)
        local raid = category == 114
        local current = raid and R.clean(UnitLevel("player"))
        local required = 60
        local locked = type(current) == "number" and current > 0 and current < required
        icon:SetShown(locked)
        desc:SetShown(locked)
        level:SetShown(locked)
        title:ClearAllPoints()
        title:SetPoint("CENTER", self, "CENTER", 0, locked and 7 or 0)
        DS.setTextColor(title, locked and "textPrimary" or "textMuted")
        if locked then
            title:SetText(R.L("RAIDS_LOCKED_TITLE"))
            desc:SetText(R.L("RAIDS_LOCKED_DESC"):format(required))
            level:SetText(R.L("RAIDS_LOCKED_LEVEL"):format(current, required))
        else
            title:SetText(R.L(raid and "NO_RAIDS_AVAILABLE" or "NO_ACTIVITIES_AVAILABLE"))
        end
        self:Show()
        return locked
    end
    return box
end

local menuEmpty = R.createActivityEmptyState(menu, {
    x=CATEGORY_W, y=4, w=MENU_W-CATEGORY_W-1, h=categorySidebar:GetHeight(),
})
local function progressColor(lock)
    if lock.killed == 0 then return "textMuted" end
    return lock.killed == lock.total and "success" or "accent"
end

local COIN_ICON, COIN_GAP, SUB_GAP = 12, 2, 8
details = DS.createSurface(menu, {w=256, h=36, bg="bgTooltip", border="borderDropdown"})
menu.details = details
details:SetPoint("TOPLEFT", menu, "TOPRIGHT", -1, 0)
details:EnableMouse(true)
details:Hide()
details.title = DS.createText(details, {x=12,y=10,w=184,h=18,style="body",color="accentBright"})
details.count = DS.createText(details, {x=200,y=10,w=44,h=18,align="RIGHT"})
details.idLabel = DS.createText(details, {x=12,y=32,w=232,h=16,style="caption"})
details.rule = DS.createSurface(details, {w=232,h=1,bg="borderSubtle"})
details.body = DS.createScrollArea(details, {x=12,w=232,h=22,step=22})
details.rows = {}
details.coins=DS.createSurface(details,{x=182,y=32,w=62,h=16})
details.coins.icon=coinTexture(details.coins,0,COIN_ICON)
details.coins.label=DS.createText(details.coins,{x=COIN_ICON+COIN_GAP,y=0,w=48,h=16,style="micro",color="textSecondary",align="RIGHT"})
details.note=DS.createText(details,{w=232,h=english and 40 or 30,style="micro",wrap=true,color="textMuted"})
details.note:SetPoint("BOTTOMLEFT",details,"BOTTOMLEFT",12,0)
details.noteRule=DS.createSurface(details,{w=232,h=1,bg="borderSubtle"})
details.noteRule:SetPoint("BOTTOMLEFT",details.note,"TOPLEFT",0,0)

function details:Clear()
    if self.owner then
        local previous = self.owner
        self.owner = nil
        previous:ApplyStyle()
    end
    self:Hide()
end

-- Keep the last hovered activity highlighted across the scrollbar gutter and into the panel.
details.edge = DS.createSurface(details, {w=2,h=MENU_ROW_H,bg="accent"})
details:SetScript("OnUpdate", function(self)
    if not menu:IsMouseOver() and not self:IsMouseOver() then self:Clear() end
end)

function details:ShowActivity(btn)
    local changed = self.owner ~= btn
    if changed then self:Clear() end
    local lock, daily = btn.lock, btn.daily
    if not (lock or daily) or not menu:IsOpen() then self:Clear(); return end
    tip:HideFor(realHeader.cell)
    self.owner = btn
    self.title:SetText(btn.activity.name)
    self.count:SetText(btn.progress:GetText())
    DS.setTextColor(self.count,btn.progressColor)
    local id = lock and lock.killed>0 and lock.id and lock.id>0 and lock.id
    self.idLabel:SetWidth(232)
    self.idLabel:SetText(daily and Reals.summary(daily) or id and R.L("INSTANCE_ID_VALUE"):format(R.L("DUNGEON_ID"), id) or "")
    self.idLabel:SetShown(not not (daily or id))
    local header = (daily or id) and 56 or 36
    local multi = daily and daily.coins>daily.total
    self.coins:SetShown(not not multi)
    if multi then
        self.coins.icon:SetTexture(Reals.icon)
        self.coins.label:SetWidth(232)
        self.coins.label:SetText(R.L("REALS_COINS"):format(daily.coins))
        local coinTextW = math.ceil(measureWidth(self.coins.label))
        if coinTextW <= 0 then coinTextW = english and 44 or 38 end
        coinTextW = math.min(232 - COIN_ICON - COIN_GAP, coinTextW)
        local coinsW = COIN_ICON + COIN_GAP + coinTextW
        local availSummaryW = 232 - coinsW - SUB_GAP
        local summaryW = math.ceil(measureWidth(self.idLabel))
        local stacked = availSummaryW < 40 or summaryW > availSummaryW
        self.coins:SetSize(coinsW, 16)
        self.coins.label:SetSize(coinTextW, 16)
        self.coins:ClearAllPoints()
        self.coins:SetPoint("TOPLEFT", 244 - coinsW, stacked and -50 or -32)
        self.idLabel:SetWidth(stacked and 232 or availSummaryW)
        if stacked then header = 74 end
    end
    self.rule:SetPoint("TOPLEFT", 12, -header)
    local bosses = daily or R.raidBosses(lock) or {{name=R.L("BOSS_DETAILS_UNAVAILABLE")}}
    local footer = daily and (english and 40 or 30) or 0
    local height = math.min(#bosses*22, (daily and 408 or 384)-header-15-footer)
    local paneH = header+15+height+footer
    self:SetHeight(paneH)
    self.note:SetShown(daily~=nil)
    self.noteRule:SetShown(daily~=nil)
    if daily then self.note:SetText(R.L(multi and "REALS_MULTI" or "REALS_NOTE")) end

    local offset = 4 + (daily and REAL_HEADER_H or 0) + btn.menuY - menuScroll:GetScroll()
    local top = daily and math.max(0,offset+MENU_ROW_H-paneH) or 0
    self:SetPoint("TOPLEFT",menu,"TOPRIGHT",-1,-top)
    self.edge:SetPoint("TOPRIGHT",self,"TOPLEFT",0,top-offset)
    local body = self.body
    body.view:SetPoint("TOPLEFT", 12, -header-7)
    body.track:SetPoint("TOPLEFT", 246, -header-7)
    body:SetViewportHeight(height)
    body:SetContentHeight(#bosses*22)
    body:ScrollTo(changed and 0 or body:GetScroll())
    for i,boss in ipairs(bosses) do
        local line = self.rows[i]
        if not line then
            line = DS.createSurface(body.child, {x=0,y=(i-1)*22,w=232,h=22})
            line.dot = DS.createSurface(line, {x=0,y=9,w=4,h=4,bg="raidAvailable"})
            line.name = DS.createText(line, {x=10,y=0,w=english and 166 or 176,h=22,style=english and "caption" or "control"})
            line.status = DS.createText(line, {x=english and 180 or 190,y=0,w=english and 52 or 42,h=22,style="caption",align="RIGHT"})
            self.rows[i] = line
        end
        local badge = daily and Reals.badge(boss)
        if line.badge then line.badge:Hide() end
        if daily then
            if not line.check then
                line.check=DS.createIcon(line,"check",{size=9,point="LEFT",color="success"})
                line.ring=DS.createIcon(line,"ring",{size=6,point="LEFT",ox=1,color="accentBright"})
            end
            local recorded = boss.recorded
            local color = recorded==nil and "textMuted" or recorded and "success" or "accentBright"
            line.dot:Hide()
            line.check:SetShown(recorded==true)
            line.ring:SetShown(recorded==false)
            local maxWidth=english and 158 or 176
            line.name:SetWidth(maxWidth)
            line.name:SetText(Reals.name(boss))
            if badge then
                if not line.badge then
                    line.badge=DS.createSurface(line,{h=14,w=20,bg="accentTint",border="accentBorder"})
                    line.badge.label=DS.createText(line.badge,{x=0,y=0,w=20,h=14,style="micro",align="CENTER",color="accentBright"})
                end
                local tag=line.badge
                tag.label:SetText(badge)
                local w=math.ceil(measureWidth(tag.label))+8
                tag:SetWidth(w)
                tag.label:SetWidth(w)
                line.name:SetWidth(maxWidth-w-4)
                tag:SetPoint("LEFT",line,"LEFT",14+math.min(line.name:GetWidth(),math.ceil(measureWidth(line.name))),0)
                DS.setTextColor(tag.label,recorded and "success" or "accentBright")
                tag:Show()
            end
            line.status:SetWidth(english and 62 or 42)
            line.status:SetPoint("TOPLEFT",english and 170 or 190,0)
            line.status:SetText(R.L(recorded==nil and "UNKNOWN" or recorded and "REALS_RECORDED" or "REALS_MISSING"))
            DS.setTextColor(line.name,recorded==false and "textPrimary" or "textMuted")
            DS.setTextColor(line.status,color)
        else
            if line.check then
                line.check:Hide()
                line.ring:Hide()
                line.name:SetWidth(english and 166 or 176)
                line.status:SetWidth(english and 52 or 42)
                line.status:SetPoint("TOPLEFT",english and 180 or 190,0)
            end
            line.dot:Show()
            local dead = boss.dead
            local color = dead==nil and "textMuted" or dead and "raidDefeated" or "raidAvailable"
            line.dot:SetSurface(color)
            line.dot:SetAlpha(dead and 0.65 or 1)
            line.name:SetText(boss.name)
            DS.setTextColor(line.name, dead==false and "textPrimary" or "textMuted")
            line.status:SetText(dead==nil and R.L("UNKNOWN") or dead and R.L("DEFEATED") or R.L("AVAILABLE_TO_KILL"))
            DS.setTextColor(line.status, color)
        end
        line:Show()
    end
    for i=#bosses+1,#self.rows do self.rows[i]:Hide() end
    self:Show()
end

-- Real world map return: suspend panel while WorldMapFrame is shown, then restore exact draft & scroll.
local mapReturn, worldMapHooked
function R.clearMapReturn() mapReturn = nil end

local function loadCatalog()
    local ok, items = true, catalog
    local now = GetTime()
    if not catalogAt or now - catalogAt >= 15 then
        ok, items = pcall(R.catalog, true)
        if ok and #items > 0 then catalogAt = now end
    end
    if not ok or #items == 0 then return nil end
    catalog = items
    return items
end

local function syncDraftFromCommitted()
    local sel = R.activeSelection()
    draftIds = {}
    if #sel > 0 then
        draftCat = sel[1].category
        for i, item in ipairs(sel) do draftIds[i] = item.id end
    else
        draftCat = nil
    end
end

local function restoreFromMap()
    local saved = mapReturn
    if not saved then return end
    if WorldMapFrame and WorldMapFrame:IsShown() then return end
    mapReturn = nil
    if not frame:IsShown() then frame:Show() end
    if not frame:IsShown() then return end
    if players ~= saved.players then return end
    local items = loadCatalog()
    if not items then return end
    local valid = {}
    for _, item in ipairs(items) do valid[item.id] = item end
    draftIds = {}
    draftCat = nil
    for _, id in ipairs(saved.draftIds or {}) do
        local item = valid[id]
        if item and (not draftCat or item.category == draftCat) then
            draftCat = item.category
            draftIds[#draftIds + 1] = id
        end
    end
    local targetCat = saved.viewingCat or draftCat or items[1].category
    showCategory(targetCat, saved.scroll or 0)
    menu:SetOpen(true, true)
end

local function ensureWorldMapHook()
    if worldMapHooked or not WorldMapFrame or not WorldMapFrame.HookScript then return end
    worldMapHooked = true
    WorldMapFrame:HookScript("OnHide", function()
        if not mapReturn then return end
        if C_Timer and C_Timer.After then
            C_Timer.After(0, restoreFromMap)
        else
            restoreFromMap()
        end
    end)
end

local function markRowEntrance(a)
    if not a then return end
    tip:Hide()
    details:Clear()
    local saved = {
        draftCat = draftCat,
        draftIds = copyArray(draftIds),
        viewingCat = viewingCat,
        scroll = menuScroll:GetScroll(),
        players = players,
    }
    local ok, reason = R.markEntrance(a)
    if ok then
        if R.message == menu.lastMapError then R.message = "" end
        menu.lastMapError = nil
        R.status()
        if WorldMapFrame and WorldMapFrame:IsShown() then
            mapReturn = saved
            ensureWorldMapHook()
            frame:Hide()
        end
    else
        menu.lastMapError = reason == "open"
            and R.L("ENTRANCE_MARKED_THE_WORLD_MAP_CANNOT_OPEN")
            or R.L("UNABLE_TO_MARK_THE_DUNGEON_ENTRANCE")
        R.message = menu.lastMapError
        R.status()
    end
end

local function showPinTooltip(pinBtn, a)
    local p = R.dungeonEntrance(a)
    if not p then return end
    tip:Begin(pinBtn, { anchor = "RIGHT", minWidth = 200, maxWidth = 260, gap = 10 })
    tip:AddTitle(R.L("MARK_ENTRANCE_ON_MAP"), "accentBright")
    tip:AddLine(string.format("%s  %.1f, %.1f", R.L("ZONE_" .. p[1], R.L("UNKNOWN")), p[2], p[3]), "textSecondary")
    tip:Finish()
end

-- Only allocate decoration for rows that have held a weekly dungeon.
local function addWeeklyBadge(btn)
    local edge, bright = {0.56,0.44,0.24,1}, {0.78,0.63,0.35,1}
    local gold, ink = {0.21,0.165,0.09,1}, {0.96,0.84,0.55,1}
    local green, mint = {0.125,0.18,0.145,1}, {0.67,0.84,0.64,1}
    local doneEdge, doneBright = {0.31,0.43,0.31,1}, {0.52,0.68,0.49,1}
    local badgeW = english and 44 or 32
    local badge = DS.createSurface(btn, {w=badgeW,h=16,bg=gold,border=edge})
    badge:SetPoint("RIGHT",btn.levelLabel,"LEFT",-2,0)
    badge.highlight = DS.createSurface(badge, {border=bright})
    badge.highlight:SetAllPoints(badge)
    badge.highlight:SetAlpha(0)
    badge.highlight:EnableMouse(false)
    badge.label = DS.createText(badge, {w=badgeW,h=16,style="micro",align="CENTER",
        text=R.L("WEEKLY"),color=ink})
    badge.label:SetPoint("RIGHT",badge,"RIGHT",0,0)
    badge.check = DS.createIcon(badge,"check",{size=11,point="LEFT",ox=4,color=mint})
    function badge:SetComplete(done)
        self:SetWidth(badgeW + (done and 14 or 0))
        self.check:SetShown(done)
        DS.setTextColor(self.label,done and mint or ink)
        self:SetSurface(done and green or gold, done and doneEdge or edge)
        self.highlight.border:SetColor(done and doneBright or bright)
    end
    local wash = btn:CreateTexture(nil,"BACKGROUND",nil,1)
    wash:SetPoint("LEFT",btn,"LEFT",0,0)
    wash:SetSize(ITEM_W*0.78,MENU_ROW_H)
    wash:SetColorTexture(1,1,1,1)
    if wash.SetGradient and CreateColor then
        wash:SetGradient("HORIZONTAL",CreateColor(0.855,0.678,0.361,0.14),CreateColor(0.855,0.678,0.361,0))
    else
        wash:SetColorTexture(0.855,0.678,0.361,0.06)
    end
    btn.weeklyBadge, btn.weeklyWash = badge, wash
    function badge:Sync(hovered, instant)
        wash:SetShown(btn.weekly and not btn.weeklyDone and btn._state~="active")
        DS.fade(self.highlight, btn.weekly and hovered and 1 or 0, instant and 0 or DS.motion.row)
    end
end

-- Only allocate a button for rows that have shown a dungeon entrance.
local function createEntranceButton(row)
    local pin = DS.createButton(row, {
        x=PIN_X, y=(MENU_ROW_H-PIN_H)/2, w=PIN_W, h=PIN_H,
        variant="rowAction", icon="pin", iconSize=12, iconOnly=true, pressFeedback=true,
        onEnter=function(self)
            details:Clear()
            row:ApplyStyle()
            showPinTooltip(self, row.activity)
        end,
        onLeave=function(self)
            row:ApplyStyle()
            tip:HideFor(self)
        end,
        onClick=function() markRowEntrance(row.activity) end,
    })
    pin:SetFrameLevel(row:GetFrameLevel() + 2)
    -- A double-click here must never commit the parent row's selection.
    pin:SetScript("OnDoubleClick", function() end)
    pin:HookScript("OnHide", function(self) tip:HideFor(self) end)
    return pin
end

local function updateProgress(btn, locks, weekly)
    local a = btn.activity
    btn.lock = R.raidProgress(a, locks)
    btn.daily = realHeader:IsShown() and Reals.progress(a) or nil
    local status = a.category==2 and weekly and weekly[a.id]
    btn.weekly = not not status
    btn.weeklyDone = status=="complete"
    btn.progress:SetShown(btn.lock ~= nil or btn.daily ~= nil)
    local leftX = a.group and 44 or 32
    local right = 8 + LEVEL_W + 6
    if btn.daily then
        right = ITEM_W - CURRENCY_RIGHT
    elseif btn.hasPin then
        right = ITEM_W - PIN_X + PIN_GAP
    end
    if btn.lock or btn.daily then
        local score,color
        if btn.daily then
            score,color=Reals.fraction(btn.daily)
        else
            score,color=("%d/%d"):format(btn.lock.killed, btn.lock.total),progressColor(btn.lock)
        end
        btn.progress:ClearAllPoints()
        btn.progress:SetPoint("RIGHT",btn,"RIGHT",-right,0)
        btn.progress:SetText(score)
        btn.progressColor=color
        DS.setTextColor(btn.progress,color)
        right=right+44
    end
    if btn.weekly then
        if not btn.weeklyBadge then addWeeklyBadge(btn) end
        btn.weeklyBadge:SetComplete(btn.weeklyDone)
        btn.weeklyBadge:ClearAllPoints()
        if btn.daily then
            btn.weeklyBadge:SetPoint("RIGHT",btn.progress,"LEFT",-6,0)
        elseif btn.hasPin then
            btn.weeklyBadge:SetPoint("RIGHT", btn.pinBtn, "LEFT", -6, 0)
        else
            btn.weeklyBadge:SetPoint("RIGHT", btn.levelLabel, "LEFT", -2, 0)
        end
        right = right + btn.weeklyBadge:GetWidth() + 6
    end
    btn.caption:SetWidth(math.max(40, ITEM_W - leftX - right))
    -- A completed weekly and the currency column can share a long wing name.
    btn.caption:SetWordWrap(english or (btn.weekly and btn.daily~=nil))
    if btn.weeklyBadge then
        btn.weeklyBadge:SetShown(btn.weekly)
        btn:ApplyStyle()
    end
    if details.owner==btn or btn._hovered then details:ShowActivity(btn) end
end

local function toggleDraft(a)
    if not a then return end
    if draftCat ~= a.category then
        draftCat = a.category
        draftIds = { a.id }
    else
        local idx = draftIndex(a.id)
        if idx then
            table.remove(draftIds, idx)
            if #draftIds == 0 then draftCat = nil end
        else
            draftIds[#draftIds + 1] = a.id
        end
    end
end

local function acquireItem(idx)
    if not menuItems[idx] then
        local btn
        btn = DS.createButton(menuScroll.child, {
            x = 0,
            y = 0,
            w = ITEM_W,
            h = MENU_ROW_H,
            variant = "menuItem",
            colorMotion = "row",
            textStyle = "control",
            align = "LEFT",
            padLeft = 12,
            padRight = 10,
            accentBar = true,
            accentInset = 4,
            onEnter = function(self)
                if self.hasPin then self.pinBtn:SetParentHovered(true) end
                details:ShowActivity(self)
            end,
            onLeave = function(self)
                if self.hasPin then self.pinBtn:SetParentHovered(false) end
            end,
            onClick = function(self)
                if not self.activity then return end
                toggleDraft(self.activity)
                showCategory(viewingCat, menuScroll:GetScroll(), true)
            end,
        })
        -- Keep one SoaringUI tint across the row, the pin and the detail card.
        -- Only a real pointer over the row should reopen details on refresh.
        local apply = btn.ApplyStyle
        function btn:ApplyStyle(instant)
            local overRow = self._hovered
            local overPin = self.hasPin and self.pinBtn and self.pinBtn._hovered
            self._hovered = overRow or details.owner==self or overPin or false
            apply(self, instant)
            if self.weeklyBadge then self.weeklyBadge:Sync(self._hovered, instant) end
            self._hovered = overRow
        end
        btn:SetScript("OnDoubleClick", function(self)
            if not self.activity then return end
            R.select(self.activity, { force = true })
        end)

        R.attachRowCheckbox(btn, 10)

        btn.progress = DS.createText(btn, {w=38,h=MENU_ROW_H,align="RIGHT"})
        btn.levelLabel = DS.createText(btn, {
            x=ITEM_W-8-LEVEL_W, y=0, w=LEVEL_W, h=MENU_ROW_H, style="caption", align="RIGHT",
        })

        menuItems[idx] = btn
    end
    return menuItems[idx]
end

-- Refresh visible rows without resetting the scroll position.
menu:RegisterEvent("UPDATE_INSTANCE_INFO")
menu:RegisterEvent("QUEST_LOG_UPDATE")
menu:RegisterEvent("BAG_UPDATE_DELAYED")
menu:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
menu:RegisterEvent("LOOT_CLOSED")
menu:RegisterEvent("PLAYER_ENTERING_WORLD")
local REALS_COALESCE = 0.15
local function applyProgress(locks, weekly)
    for _,btn in ipairs(menuItems) do
        if btn:IsShown() then updateProgress(btn, locks, weekly) end
    end
end

local function weeklyChanged(weekly)
    for _,btn in ipairs(menuItems) do
        if btn:IsShown() and btn.activity and btn.activity.category==2 then
            local status = weekly and weekly[btn.activity.id]
            if (not not status) ~= (not not btn.weekly) or (status == "complete") ~= (not not btn.weeklyDone) then
                return true
            end
        end
    end
    return false
end

local function scheduleReals(retry)
    local now = GetTime()
    -- Keep the first refresh bounded, but allow the last loot flag time to settle.
    if not Reals.refreshAt then Reals.refreshAt = now + REALS_COALESCE end
    if retry then Reals.retryAt = now + 0.5 end
end

function menu:RefreshProgress(event)
    if not self:IsOpen() then return end
    if event~="UPDATE_INSTANCE_INFO" and self.category~=2 then return end
    if event=="UPDATE_INSTANCE_INFO" and self.category~=114 then return end
    applyProgress(self.category==114 and R.raidLocks(), self.category==2 and R.weeklyActivities())
end

function R.refreshReals()
    if not frame:IsShown() or not menu:IsOpen() or menu.category~=2 or not realHeader:IsShown() or not Reals.enabled() then
        Reals.refreshAt, Reals.retryAt, Reals.resetAt = nil, nil, nil
        return
    end
    Reals.refresh()
    realHeader.icon:SetTexture(Reals.icon)
    menu:RefreshProgress()
end

menu:SetScript("OnEvent", function(self,event,id)
    if not frame:IsShown() or not self:IsOpen() then return end
    if event=="UPDATE_INSTANCE_INFO" or event=="BAG_UPDATE_DELAYED" then
        self:RefreshProgress(event)
        return
    end
    if self.category~=2 then return end
    if not realHeader:IsShown() or not Reals.enabled() then
        if event=="QUEST_LOG_UPDATE" then self:RefreshProgress(event) end
        return
    end
    local cleanId = R.clean(id)
    if event=="CURRENCY_DISPLAY_UPDATE" and cleanId~=nil and cleanId~=Reals.currencyID then return end
    if event=="QUEST_LOG_UPDATE" then
        local weekly = R.weeklyActivities()
        if weeklyChanged(weekly) then applyProgress(nil, weekly) end
    end
    -- Coalesce event bursts without starving, and keep a 0.5s retry after loot or currency changes.
    scheduleReals(event=="CURRENCY_DISPLAY_UPDATE" or event=="LOOT_CLOSED")
end)

local groupButtons, collapsed = {}, {}
local GROUP_HEADER_H, GROUP_GAP = DS.size.controlSm, 9

local function sizeActivityMenu(contentH, minH, headerH)
    local height = math.min(MENU_MAX_H, math.max(minH, contentH))
    if menuScroll.view:GetHeight() ~= height then menuScroll:SetViewportHeight(height) end
    menuScroll:SetContentHeight(math.max(height, contentH))
    menu:SetHeight(height + 8 + MENU_FOOTER_H + headerH)
end

-- Only move the group headers and clip their lists. Keep row text, checkboxes
-- and hit targets at their normal size throughout the transition.
local function layoutMapGroups()
    local y = groupButtons[1].top
    for i, group in ipairs(groupButtons) do
        if not group:IsShown() then break end
        if i > 1 then y = y + GROUP_GAP end
        local height = group.rowsHeight * group.expansion
        group:SetPoint("TOPLEFT", 0, -y)
        group.list:SetHeight(math.max(1, height))
        group.list:SetShown(height > 0)
        y = y + GROUP_HEADER_H + height
    end
    sizeActivityMenu(y, categorySidebar:GetHeight(), 0)
end

local function toggleGroup(btn)
    details:Clear()
    tip:Hide()
    btn.folded = not btn.folded
    collapsed[btn.groupID] = btn.folded
    local function enableRows(enabled)
        for i = btn.firstRow, btn.lastRow do
            menuItems[i]:EnableMouse(enabled)
        end
    end
    enableRows(false)
    local seconds = DS.motion.menu * (btn.folded and DS.motion.exitFactor or 1)
    DS.transition(btn, btn.expansion, btn.folded and 0 or 1, seconds, function(value)
        btn.expansion = value
        btn.icon:SetChevronProgress(value)
        layoutMapGroups()
    end, function() enableRows(true) end)
end

local function groupHeader(index, group, y, selected, checkedCount)
    local btn = groupButtons[index]
    if not btn then
        btn = DS.createButton(menuScroll.child, {
            w=ITEM_W, h=GROUP_HEADER_H, variant="menuItem", textStyle="caption", align="LEFT",
            colorMotion="row", icon="chevron", iconSize=12, iconGap=4, padLeft=10, padRight=22,
            onClick=toggleGroup,
        })
        groupButtons[index] = btn
        btn.dot = DS.createSurface(btn, {w=4,h=4,bg="accent"})
        btn.dot:SetPoint("RIGHT", btn, "RIGHT", -12, 0)
        btn.checkedLabel = DS.createText(btn, {
            w = 64, h = GROUP_HEADER_H, style = "micro", color = "accent", align = "RIGHT",
        })
        btn.checkedLabel:SetPoint("RIGHT", btn, "RIGHT", -10, 0)
        btn.checkedLabel:Hide()
        btn.list = CreateFrame("Frame", nil, menuScroll.child)
        btn.list:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, 0)
        btn.list:SetWidth(ITEM_W)
        btn.list:SetClipsChildren(true)
        btn.rule = DS.createSurface(btn, {x=10,y=-4,w=ITEM_W-20,h=1,bg="borderSubtle"})
    end
    local rebound = btn.groupID~=group.id or not btn:IsShown()
    if rebound then btn._hovered = false end
    btn.groupID = group.id
    btn.folded = collapsed[group.id]
    btn.top, btn.rowsHeight, btn.firstRow = y, 0, nil
    btn.expansion = btn.folded and 0 or 1
    btn:SetLabel(group.name)
    if (checkedCount or 0) > 0 then
        btn.checkedLabel:SetText(R.L("ZONE_GROUP_CHECKED"):format(checkedCount))
        btn.checkedLabel:Show()
        btn.dot:Hide()
    else
        btn.checkedLabel:Hide()
        btn.dot:SetShown(not not (btn.folded and selected))
    end
    btn.rule:SetShown(y>0)
    btn.icon:SetChevronProgress(btn.expansion)
    btn:SetState(selected and "active" or "default", rebound)
    btn:Show()
end

local function updateMenuFooter()
    menuFooter:Show()
    local n = #draftIds
    local dirty = isDraftDirty()
    local hasOtherCat = n > 0 and draftCat ~= viewingCat
    menuFooter.dirtyDot:SetShown(dirty and n > 0)
    local textX = DS.space.xl + (menuFooter.dirtyDot:IsShown() and menuFooter.dirtyDot:GetWidth() + DS.space.md or 0)
    menuFooter.summary:ClearAllPoints()
    menuFooter.summary:SetPoint("TOPLEFT", menuFooter, "TOPLEFT", textX, 0)
    if n == 0 then
        menuFooter.summary:SetText("")
    elseif hasOtherCat then
        local catName = R.L(categoryKey(draftCat) or "CUSTOM")
        menuFooter.summary:SetText(R.L("DRAFT_OTHER_CATEGORY"):format(catName, n))
        DS.setTextColor(menuFooter.summary, "accentBright")
    else
        menuFooter.summary:SetText(R.L("DRAFT_SELECTED_COUNT"):format(n))
        DS.setTextColor(menuFooter.summary, dirty and "accentBright" or "textSecondary")
    end
    menuFooter.applyBtn:SetControlEnabled(n > 0)
    local clearW = n > 0 and (menuFooter.clearBtn:GetWidth() + DS.space.md) or 0
    local maxSummaryW = menuFooter.contentRight - textX - clearW
    local summaryW = math.min(maxSummaryW, math.ceil(measureWidth(menuFooter.summary)) + 2)
    menuFooter.summary:SetWidth(summaryW)
    menuFooter.clearBtn:SetShown(n > 0)
    if n > 0 then
        menuFooter.clearBtn:ClearAllPoints()
        menuFooter.clearBtn:SetPoint("LEFT", menuFooter, "LEFT", textX + summaryW + DS.space.md, 0)
    end
end

local catDivider = DS.addDivider(menu, "VERTICAL", {x=CATEGORY_W-1, color="borderSubtle"})
for _, cb in ipairs(categorySidebar.buttons) do
    cb.countBadge = DS.createSurface(cb, {
        w = 18, h = 16, bg = "bgControlActive", border = "accentBorder",
    })
    cb.countBadge:EnableMouse(false)
    cb.countBadge:SetPoint("RIGHT", cb, "RIGHT", -6, 0)
    cb.countBadge.label = DS.createText(cb.countBadge, {
        x = 0, y = 0, w = 18, h = 16, style = "micro", color = "accentBright", align = "CENTER",
    })
    cb.countBadge:Hide()
end

showCategory = function(category, keepScroll, animateChecks)
    -- Rebinding pooled rows invalidates the old groups' transition callbacks.
    for _, group in ipairs(groupButtons) do group:SetScript("OnUpdate", nil) end
    details:Clear()
    tip:Hide()
    viewingCat = category
    menu.category = category
    if category == 2 and not headerMeasured then layoutRealHeader() end
    local hasReals = category==2 and Reals.enabled() and Reals.hasSupported(catalog)
    if hasReals then
        if not keepScroll or not menu:IsOpen() then
            Reals.refreshAt, Reals.retryAt = nil, nil
            Reals.refresh()
        end
    else
        Reals.refreshAt, Reals.retryAt, Reals.resetAt = nil, nil, nil
    end
    local headerH = hasReals and REAL_HEADER_H or 0
    realHeader:SetShown(hasReals)
    if hasReals then realHeader.icon:SetTexture(Reals.icon) end
    menuScroll.view:SetPoint("TOPLEFT",CATEGORY_W,-4-headerH)
    menuScroll.track:SetPoint("TOPLEFT",CATEGORY_W+ITEM_W+2,-4-headerH)
    local locks = category == 114 and R.raidLocks()
    local weekly = category==2 and R.weeklyActivities()
    for index, button in ipairs(categorySidebar.buttons) do
        local id = R.categories[index].id
        local viewing = id == category
        -- Only restore the indicator on open. A draft edit must not stop a slide.
        if viewing and (not menu:IsOpen() or categorySidebar.selected~=index) then
            categorySidebar:Select(index, true)
        end
        local n = draftCat == id and #draftIds or 0
        button.countBadge:SetShown(n > 0)
        if n > 0 then
            button.countBadge.label:SetText(tostring(n))
            local bw = math.max(18, math.ceil(measureWidth(button.countBadge.label)) + 10)
            button.countBadge:SetSize(bw, 16)
            button.countBadge.label:SetSize(bw, 16)
            button:SetButtonWidth(button:GetWidth(), bw+10)
            button.countBadge:SetSurface(viewing and "bgControlActive" or "accentTint",
                viewing and "accentBorder" or "borderControlHover")
            DS.setTextColor(button.countBadge.label, viewing and "accentBright" or "accent")
        else
            button:SetButtonWidth(button:GetWidth(), 6)
        end
    end

    local selectedGroups, groupCounts = {}, {}
    if category == 116 then
        for _, a in ipairs(catalog) do
            if a.category == 116 and a.group then
                local hit = draftCat == 116 and draftHas(a.id)
                if hit then
                    selectedGroups[a.group.id] = true
                    groupCounts[a.group.id] = (groupCounts[a.group.id] or 0) + 1
                    if not keepScroll then collapsed[a.group.id] = false end
                end
            end
        end
    end

    local footerH = MENU_FOOTER_H

    local count, scroll, firstCheckedScroll, y, headers = 0, 0, nil, 0, 0
    local lastGroup
    for _, a in ipairs(catalog) do
        if a.category==category and a.group and a.group~=lastGroup then
            lastGroup = a.group
            headers = headers+1
            if y>0 then y=y+GROUP_GAP end
            groupHeader(headers, a.group, y, selectedGroups[a.group.id], groupCounts[a.group.id])
            y=y+GROUP_HEADER_H
        end
        if a.category == category then
            count = count + 1
            local btn = acquireItem(count)
            local checked = draftCat == category and draftHas(a.id)
            local group = a.group and groupButtons[headers]
            local parent = group and group.list or menuScroll.child
            btn:ClearAllPoints()
            if btn:GetParent() ~= parent then btn:SetParent(parent) end
            btn:SetPoint("TOPLEFT", 0, -(group and group.rowsHeight or y))
            btn:EnableMouse(true)
            if group then
                group.firstRow = group.firstRow or count
                group.lastRow = count
                group.rowsHeight = group.rowsHeight + MENU_ROW_H
            end
            btn.menuY = y
            btn.hasPin = R.dungeonEntrance(a) ~= nil
            if btn.pinBtn and (not btn.hasPin or not btn.activity or btn.activity.id ~= a.id) then
                btn.pinBtn:Hide()
            end
            local leftX = a.group and 44 or 32
            btn.checkBox:ClearAllPoints()
            btn.checkBox:SetPoint("LEFT", a.group and 22 or 10, 0)
            btn.caption:ClearAllPoints()
            btn.caption:SetPoint("TOPLEFT", leftX, 0)
            btn.levelLabel:ClearAllPoints()
            btn.levelLabel:SetPoint("TOPLEFT", ITEM_W - 8 - LEVEL_W, 0)
            btn.activity = a
            btn:SetLabel(a.name)
            btn.levelLabel:SetText(R.activityLevelLabel(a))
            DS.setTextColor(btn.levelLabel, checked and (a.group and "accentDim" or "accent") or "textMuted")
            btn:SetRowChecked(a.id, checked, animateChecks)
            if btn.hasPin then
                btn.pinBtn = btn.pinBtn or createEntranceButton(btn)
                btn.pinBtn:SetParentHovered(btn._hovered)
                btn.pinBtn:SetState(btn._state, not animateChecks)
                btn.pinBtn:Show()
            end
            updateProgress(btn, locks, weekly)
            btn:Show()
            if not group or not group.folded then
                if checked and not firstCheckedScroll then
                    firstCheckedScroll = category==116 and math.max(0, y + MENU_ROW_H - MENU_MAX_H) or y
                end
                y=y+MENU_ROW_H
            end
        end
    end
    for i=count+1,#menuItems do
        menuItems[i]:Hide()
    end
    for i=headers+1,#groupButtons do
        groupButtons[i]:Hide()
        groupButtons[i].list:Hide()
    end

    local minListH = categorySidebar:GetHeight()
    if y == 0 then
        if menuEmpty:SetCategory(category) then
            minListH = math.max(minListH, 6 * MENU_ROW_H)
        end
        menuEmpty:SetHeight(minListH)
    else
        menuEmpty:Hide()
    end
    if headers > 0 then layoutMapGroups() else sizeActivityMenu(y, minListH, headerH) end
    menuScroll:ScrollTo(keepScroll ~= nil and keepScroll or (firstCheckedScroll or scroll))

    catDivider:ClearAllPoints()
    catDivider:SetPoint("TOPLEFT", CATEGORY_W - 1, 0)
    catDivider:SetPoint("BOTTOMLEFT", CATEGORY_W - 1, footerH)
    updateMenuFooter()
    if category == 114 and y > 0 and RequestRaidInfo then pcall(RequestRaidInfo) end
end

-- The detail card extends beyond the popover. Treat both it and the trigger
-- as part of the same hit area without changing the popover's positioning.
function menu:Close(instant)
    syncDraftFromCommitted()
    self:SetOpen(false, instant)
end
R.overlayStack:Attach(menu, {
    closeOnOutside=true,
    anchor={IsMouseOver=function()
        return selector:IsMouseOver() or (details:IsShown() and details:IsMouseOver())
    end},
})

commitDraft = function()
    if #draftIds == 0 then return end
    local byId = {}
    for _, item in ipairs(catalog or {}) do byId[item.id] = item end
    local list = {}
    for _, id in ipairs(draftIds) do
        local item = byId[id]
        if item and (not list[1] or item.category == list[1].category) then
            list[#list + 1] = item
        end
    end
    if #list == 0 then return end
    menu:SetOpen(false)
    R.selectActivities(list, { force = true })
end

local function onMenuKey(self, key)
    if InCombatLockdown() then return end
    if (key == "ENTER" or key == "NUMPADENTER") and #draftIds > 0 and R.overlayStack:Top()==self then
        self:SetPropagateKeyboardInput(false)
        commitDraft()
    else
        self:SetPropagateKeyboardInput(true)
    end
end

function menu:SetItemsEnabled(enabled)
    if enabled then
        -- Reversing a fade can reopen the menu without another OnShow.
        R.overlayStack:Raise(self)
    else
        details:Clear()
        tip:Hide()
        Reals.refreshAt, Reals.retryAt, Reals.resetAt = nil, nil, nil
    end
    realHeader:EnableMouse(enabled)
    realHeader.cell:EnableMouse(enabled)
    menuScroll.view:EnableMouseWheel(enabled)
    menuFooter.clearBtn:EnableMouse(enabled)
    menuFooter.cancelBtn:EnableMouse(enabled)
    menuFooter.applyBtn:EnableMouse(enabled)
    for _,button in ipairs(groupButtons) do
        if not enabled then
            button:SetScript("OnUpdate", nil)
            if button._hovered then button:GetScript("OnLeave")(button) end
        end
        button:EnableMouse(enabled)
    end
    for _, button in ipairs(categorySidebar.buttons) do
        -- A reversed exit never reaches OnHide to clear the previous hover.
        if not enabled and button._hovered then
            button._hovered = false
            button:ApplyStyle()
        end
        button:EnableMouse(enabled)
    end
    for _, button in ipairs(menuItems) do
        if not enabled and button._hovered then button:GetScript("OnLeave")(button) end
        button:EnableMouse(enabled)
        local pin = button.pinBtn
        if pin then
            if not enabled and pin._hovered then pin:GetScript("OnLeave")(pin) end
            pin:EnableMouse(enabled)
        end
    end
    if enabled and not InCombatLockdown() then
        self:SetPropagateKeyboardInput(true)
        self:SetScript("OnKeyDown", onMenuKey)
    else
        self:SetScript("OnKeyDown", nil)
    end
end

function R.releaseList()
    display,dimmed,catalog,catalogAt={},{},nil,nil
    filteredOut,allBlocked=false,false
    activityFilter:Refresh(false, false, nil, nil)
    mapReturn = nil
    for _,pool in ipairs({groupWidgets,playerWidgets}) do
        for _,b in ipairs(pool) do if b.row then paint(b,nil) end end
    end
    for _,b in ipairs(menuItems) do b.activity,b.lock,b.daily=nil,nil,nil end
    listScroll:ScrollTo(0)
end

function R.menu()
    if menu:IsOpen() then menu:Close(); return end
    R.dismiss()
    local items = loadCatalog()
    if not items then
        R.message = R.L("ACTIVITY_CATALOG_UNAVAILABLE")
        R.status()
        return
    end
    syncDraftFromCommitted()
    showCategory(R.selected and R.selected.category or items[1].category)
    menu:SetOpen(true)
end

-- Cover the title bar too, so only the drawer close button is available.
local settingsShade = DS.createSurface(body, {
    x=0, y=0, w=BODY_W, h=BODY_H, bg="bgShadow",
})
DS.raiseOverlay(settingsShade)
settingsShade:EnableMouse(true)
settingsShade:EnableMouseWheel(true)
settingsShade:Hide()
local drawerWidth = 458
local drawer = DS.createSurface(settingsShade, {
    x=BODY_W-drawerWidth, y=0, w=drawerWidth, h=BODY_H,
    bg="bgFrame",
})
-- The main window already frames the other three edges.
DS.addDivider(drawer,"VERTICAL",{x=0,color="borderFrame"})
drawer:EnableMouse(true)
drawer:EnableMouseWheel(true)
drawer:Hide()
local settingsOpen = false
local function renderSettings(progress)
    settingsShade:SetAlpha(progress)
    drawer:SetPoint("TOPLEFT", settingsShade, "TOPLEFT", BODY_W-drawerWidth+18*(1-progress), 0)
end
local function animateSettings(open)
    if settingsOpen == open then return end
    settingsOpen = open
    local start = drawer:IsShown() and settingsShade:GetAlpha() or 0
    local goal = open and 1 or 0
    if open then
        renderSettings(start)
        bar.closeButton:Hide()
        settingsShade:Show()
        drawer:Show()
    end
    -- Keep the host surface unclipped so the raid picker can extend beyond its page.
    DS.transition(settingsShade, start, goal, open and DS.motion.menu or DS.motion.panel,
        renderSettings, function() if not open then drawer:Hide() end end)
end
local function positionPanel()
    frame:ClearAllPoints()
    local scale = frame:GetScale()
    frame:SetPoint("CENTER", UIParent, "CENTER", (R.db.x or 0)/scale, (R.db.y or 0)/scale)
end

-- UI replacements may scale UIParent without firing UI_SCALE_CHANGED.
-- Recheck the geometry on the existing visible-panel tick, not every frame.
local lastWidth,lastHeight,lastPixels,lastScale,scaleTitle
function R.layoutPanel(force)
    local w,h = UIParent:GetWidth(),UIParent:GetHeight()
    local _,pixels = GetPhysicalScreenSize()
    if w<=0 or h<=0 or not pixels or pixels<=0 then return end
    local requested = R.db.scale
    if not force and w==lastWidth and h==lastHeight and pixels==lastPixels and requested==lastScale then return end
    lastWidth,lastHeight,lastPixels,lastScale = w,h,pixels,requested
    local limit = math.floor(100*math.min(w/PANEL_W,h/PANEL_H))
    local percent = math.max(1, math.min(requested,limit))
    frame:SetScale(percent/100)
    positionPanel()
    layoutFooter(true)
    layoutSelector(true)
    if blockedModal and blockedModal:IsOpen() then
        blockedModal:Refresh(true)
    end
    if scaleTitle then
        scaleTitle:SetText(percent<requested and (R.L("WINDOW_SCALE_ACTUAL"):format(percent)) or R.L("WINDOW_SCALE"))
    end
end

local MODAL = {
    w = 468,
    innerW = 466,
    headH = 38,
    subbarH = 40,
    colHeadH = 24,
    rowH = 36,
    maxRows = 8,
    emptyH = 156,
    footerH = 36,
    searchAt = 10,
    listW = 458,
}

local function buildBlockedModal()
    local shade=DS.createDialog(body,{w=MODAL.w,h=232,padding=0,
        stack=R.overlayStack,closeOnOutside=true,anchor=blockedEntry})
    shade:ClearAllPoints()
    shade:SetPoint("TOPLEFT",0,-TITLE_H)
    shade:SetSize(BODY_W,FOOTER_Y-TITLE_H)
    local dialog=shade.face
    dialog:EnableMouseWheel(true)

    local blocker = R.createCloseBlocker(shade,dialog:GetFrameLevel()+20)
    DS.addDivider(dialog,"HORIZONTAL",{y=1,insetLeft=1,insetRight=1,layer="ARTWORK",color="accentBorder"})

    local headBar = DS.createSurface(dialog, {
        x = 1,
        y = 1,
        w = MODAL.innerW,
        h = MODAL.headH,
        bg = "bgTitlebar",
    })
    DS.addDivider(headBar, "HORIZONTAL", { color = "borderSubtle" })
    DS.createIcon(headBar, "delisted", { size = 13, color = "accent", point = "LEFT", ox = 14 })
    local titleLabel = DS.createText(headBar, {
        x = 34,
        y = 0,
        w = 240,
        h = MODAL.headH,
        style = "title",
        color = "accentBright",
        text = R.L("BLOCKED_LEADERS"),
    })
    local countPill = DS.createSurface(headBar, {
        w = 40,
        h = 18,
        bg = "bgControl",
        border = "borderControl",
    })
    countPill.label = DS.createText(countPill, {
        x = 0,
        y = 0,
        w = 40,
        h = 18,
        style = "caption",
        color = "accent",
        align = "CENTER",
        text = "",
    })
    local closeBtn = DS.createButton(headBar, {
        x = MODAL.innerW - 10 - DS.size.controlSm,
        y = 7,
        w = DS.size.controlSm,
        h = DS.size.controlSm,
        variant = "ghost",
        icon = "xRegular",
        iconSize = 14,
        iconOnly = true,
        onClick = function() closeBlockedLeaders() end,
    })

    local subbar = DS.createSurface(dialog, {
        x = 1,
        y = 1 + MODAL.headH,
        w = MODAL.innerW,
        h = MODAL.subbarH,
        bg = "bgToolbar",
    })
    DS.addDivider(subbar, "HORIZONTAL", { color = "borderSubtle" })

    local modal = {
        shade = shade,
        blocker = blocker,
        dialog = dialog,
        head = headBar,
        title = titleLabel,
        countPill = countPill,
        closeBtn = closeBtn,
        subbar = subbar,
        rows = {},
        shown = {},
    }

    local searchBox = DS.createInput(subbar, {
        icon="search", clearable=true, maxLetters=64,
        x = 14,
        y = 7,
        w = MODAL.innerW - 28,
        h = 26,
        placeholder = R.L("BLOCKED_SEARCH_PLACEHOLDER"),
        onChange = function()
            if shade:IsOpen() then modal:Refresh(false) end
        end,
        onEscape = function()
            closeBlockedLeaders()
        end,
    })
    sizeClearButton(searchBox, 3)
    modal.searchBox = searchBox

    local btnW = english and 68 or 54
    local btnX = MODAL.listW - 10 - btnW
    local nameW = btnX - 14 - 12

    local colHead = DS.createSurface(dialog, {
        x = 1,
        y = 1 + MODAL.headH,
        w = MODAL.innerW,
        h = MODAL.colHeadH,
        bg = "bgColHead",
    })
    DS.addDivider(colHead, "HORIZONTAL", { color = "borderSubtle" })
    colHead.leaderLabel = DS.createText(colHead, {
        x = 14,
        y = 0,
        w = nameW,
        h = MODAL.colHeadH,
        style = "caption",
        color = "textFaint",
        align = "LEFT",
        text = R.L("BLOCKED_LEADER_COLUMN"),
    })
    colHead.actionLabel = DS.createText(colHead, {
        x = btnX,
        y = 0,
        w = btnW,
        h = MODAL.colHeadH,
        style = "caption",
        color = "textFaint",
        align = "CENTER",
        text = R.L("ACTION"),
    })
    modal.colHead = colHead

    local bindModalViewport
    local modalScroll = DS.createScrollArea(dialog, {
        x = 1,
        y = 1 + MODAL.headH + MODAL.colHeadH,
        w = MODAL.listW,
        h = MODAL.maxRows * MODAL.rowH,
        step = MODAL.rowH,
        trackOffset = 2,
        onScroll = function(y)
            tip:Hide()
            bindModalViewport(y)
        end,
    })
    modal.scroll = modalScroll

    local modalEmpty = resultMessage(dialog, {
        x = 1,
        y = 1 + MODAL.headH,
        w = MODAL.innerW,
        h = MODAL.emptyH,
        padX = 28,
        wrapSubtitle = true,
    })
    modal.emptyState = modalEmpty

    local modalFooter = DS.createSurface(dialog, {
        w = MODAL.innerW,
        h = MODAL.footerH,
        bg = "bgFooter",
    })
    modalFooter:SetPoint("BOTTOMLEFT", dialog, "BOTTOMLEFT", 1, 1)
    DS.addDivider(modalFooter, "HORIZONTAL", { edge = "TOP", color = "borderSubtle" })
    modalFooter.hint = DS.createText(modalFooter, {
        x = 14,
        y = 0,
        w = MODAL.innerW - 28,
        h = MODAL.footerH,
        style = "caption",
        color = "textFaint",
        align = "LEFT",
    })
    -- Keep the previous list in memory only. Undo merges any later blocks.
    local previous
    local actionRight = btnX + btnW
    local function syncFooter(total)
        local undoing = previous ~= nil
        local showClear = not undoing and total > 0
        modalFooter.undo:SetShown(undoing)
        modalFooter.clear:SetShown(showClear)
        if showClear then
            modalFooter.clear:SetLabel(R.L("UNBLOCK_ALL"):format(total))
        end
        modalFooter.hint:SetText(undoing and R.L("UNBLOCKED_ALL"):format(previous.count)
            or "")
        local action = undoing and modalFooter.undo or (showClear and modalFooter.clear or nil)
        if action then
            local width = math.ceil(measureWidth(action.caption)) + 20
            action:SetButtonWidth(width)
            action:ClearAllPoints()
            action:SetPoint("TOPLEFT", actionRight - width, -(MODAL.footerH - DS.size.controlSm) / 2)
            modalFooter.hint:SetWidth(actionRight - width - 14 - 8)
        else
            modalFooter.hint:SetWidth(MODAL.innerW - 28)
        end
    end
    local function footerAction(label, onClick)
        return DS.createButton(modalFooter, {
            w = btnW, h = DS.size.controlSm, variant = "ghost",
            align = "CENTER", textStyle = "caption",
            label = label, onClick = onClick,
        })
    end
    modalFooter.clear = footerAction("", function()
        local count = blockedCount()
        if not modal:IsOpen() or previous or count == 0 then return end
        local snapshot = { names = R.db.blockedLeaders, count = count }
        previous = snapshot
        R.db.blockedLeaders = {}
        if undoBlock then undoBlock:Hide() end
        draw()
        modal:Refresh(false)
        C_Timer.After(8, function()
            if previous ~= snapshot then return end
            previous = nil
            if modal:IsOpen() then modal:Refresh(true) end
        end)
    end)
    modalFooter.undo = footerAction(R.L("UNDO_UNBLOCK_ALL"), function()
        if not modal:IsOpen() or not previous then return end
        for name, blocked in pairs(previous.names) do
            if blocked == true then R.db.blockedLeaders[name] = true end
        end
        previous = nil
        draw()
        modal:Refresh(false)
    end)
    modalFooter.undo:SetState("active")
    modal.footer = modalFooter

    local poolSize = MODAL.maxRows + 1
    local function createModalRow()
        local row = DS.createButton(modalScroll.child, {
            w = MODAL.listW, h = MODAL.rowH, align = "LEFT",
            variant = "menuItem", colorMotion = "row",
        })
        row.caption:Hide()
        row._rowHover = false
        DS.addDivider(row, "HORIZONTAL", { color = "borderRow" })
        row.name = DS.createText(row, {
            x = 14,
            y = 0,
            w = nameW,
            h = MODAL.rowH,
            style = "body",
            color = "textSecondary",
            align = "LEFT",
            maxLines = 1,
        })

        row.cells = {row.name}

        local function syncRowVisual()
            row._hovered = row._rowHover or row.unblockBtn._hovered
            row:ApplyStyle()
            row.unblockBtn:SetParentHovered(row._hovered)
        end

        row.unblockBtn = DS.createButton(row, {
            x = btnX,
            y = (MODAL.rowH - DS.size.controlSm) / 2,
            w = btnW,
            h = DS.size.controlSm,
            variant = "rowAction",
            colorMotion = "row",
            pressFeedback = true,
            textStyle = "caption",
            label = R.L("UNBLOCK_LEADER"),
            onEnter = syncRowVisual,
            onLeave = function()
                syncRowVisual()
                if not row._rowHover then tip:HideFor(row) end
            end,
            -- A recycled row can point at a different leader by mouse-up.
            onMouseDown = function(self) self.pressedName = self.nameKey end,
            onClick = function(self)
                local name = self.pressedName
                self.pressedName = nil
                if not name or name ~= self.nameKey or not modal:IsOpen() then return end
                tip:HideFor(row)
                unblock(name)
            end,
        })

        row:SetScript("OnEnter", function(self)
            self._rowHover = true
            syncRowVisual()
            if self.nameKey and measureWidth(self.name) > self.name:GetWidth() then
                tip:Begin(self, { anchor = "RIGHT", minWidth = 180, maxWidth = 360 })
                tip:AddTitle(self.nameKey, "textPrimary")
                tip:Finish()
            end
        end)
        row:SetScript("OnLeave", function(self)
            self._rowHover = false
            syncRowVisual()
            if not self.unblockBtn._hovered then tip:HideFor(self) end
        end)
        row:HookScript("OnShow", function(self) self.unblockBtn:Show() end)
        row:HookScript("OnHide", function(self)
            self._rowHover = false
            self.unblockBtn.pressedName = nil
            self.unblockBtn:Hide()
            self.unblockBtn:SetParentHovered(false)
            self.unblockBtn:ApplyStyle(true)
            tip:HideFor(self)
        end)
        return row
    end

    bindModalViewport = function(y, force)
        local list = modal.shown
        local count = #list
        local first = math.max(1, math.floor((y or 0) / MODAL.rowH) + 1)
        local span = ((y or 0) % MODAL.rowH == 0) and (MODAL.maxRows - 1) or MODAL.maxRows
        local last = math.min(count, first + span)
        for i = first, last do
            local slot = (i - 1) % poolSize + 1
            local row = modal.rows[slot]
            if not row then
                row = createModalRow()
                modal.rows[slot] = row
            end
            if row.index ~= i then
                row.index = i
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", 0, -(i - 1) * MODAL.rowH)
            end
            local name = list[i]
            if force or row.nameKey ~= name or not row:IsShown() then
                -- Settle both tints and any held press before reusing a slot.
                if row.nameKey and (row.nameKey ~= name or not modal:IsOpen()) then row:Hide() end
                row.nameKey = name
                row.unblockBtn.nameKey = name
                row.name:SetText(name)
                row:Show()
            end
        end
        for slot = 1, poolSize do
            local row = modal.rows[slot]
            if row and row:IsShown() and (not row.index or row.index < first or row.index > last) then
                row.nameKey = nil
                row.unblockBtn.nameKey = nil
                row.unblockBtn.pressedName = nil
                row:Hide()
            end
        end
    end

    -- Escape, backdrop, search and toolbar all enter the same close path.
    local closeDialog = shade.Close
    function shade:Close()
        if not self:IsOpen() then return false end
        searchBox:ClearFocus()
        blocker:Show()
        tip:Hide()
        return closeDialog(self)
    end
    shade:SetScript("OnMouseDown", function(self) self:Close() end)
    shade:HookScript("OnHide", function(self)
        for _, row in pairs(modal.rows) do
            row.unblockBtn.pressedName = nil
        end
        searchBox:ClearFocus()
        dialog:ClearAllPoints()
        dialog:SetPoint("CENTER", self, "CENTER", 0, 0)
        tip:Hide()
        blockedEntry:SetState("default")
    end)

    function modal:IsOpen()
        return shade:IsOpen()
    end

    function modal:Refresh(keepScroll)
        local all = {}
        if R.db and R.db.blockedLeaders then
            for name, blocked in pairs(R.db.blockedLeaders) do
                if blocked == true and type(name) == "string" then
                    all[#all + 1] = name
                end
            end
        end
        table.sort(all)

        local total = #all
        local showSearch = total >= MODAL.searchAt
        if not showSearch then
            searchBox:ClearFocus()
            searchBox:SetValue("", true)
        end
        subbar:SetShown(showSearch)

        local rawQuery = showSearch and searchBox:GetValue() or ""
        local queryText = rawQuery:match("^%s*(.-)%s*$") or ""
        local hasQuery = queryText ~= ""

        local shown
        if hasQuery then
            local needle = string.lower(queryText)
            shown = {}
            for _, name in ipairs(all) do
                if string.lower(name):find(needle, 1, true) then
                    shown[#shown + 1] = name
                end
            end
        else
            shown = all
        end
        self.shown = shown

        local titleW = math.ceil(measureWidth(titleLabel))
        countPill.label:SetText(R.L("BLOCKED_COUNT"):format(total))
        local pillW = math.max(26, math.ceil(measureWidth(countPill.label)) + 12)
        countPill:SetSize(pillW, 18)
        countPill.label:SetSize(pillW, 18)
        countPill:ClearAllPoints()
        countPill:SetPoint("LEFT", headBar, "LEFT", 34 + titleW + 8, 0)
        DS.setTextColor(countPill.label, total > 0 and "accent" or "textFaint")

        local y = 1 + MODAL.headH
        if showSearch then
            subbar:ClearAllPoints()
            subbar:SetPoint("TOPLEFT", dialog, "TOPLEFT", 1, -y)
            y = y + MODAL.subbarH
        end

        local showColHead = total > 0
        colHead:SetShown(showColHead)
        if showColHead then
            colHead:ClearAllPoints()
            colHead:SetPoint("TOPLEFT", dialog, "TOPLEFT", 1, -y)
            colHead.leaderLabel:SetText(hasQuery
                and R.L("BLOCKED_LEADER_MATCHES"):format(#shown, total)
                or R.L("BLOCKED_LEADER_COLUMN"))
            y = y + MODAL.colHeadH
        end

        local listY = y
        local listH = total == 0 and MODAL.emptyH or math.min(MODAL.maxRows, total) * MODAL.rowH
        local showFooter = total > 0 or previous ~= nil
        modalFooter:SetShown(showFooter)
        local modalH = listY + listH + (showFooter and MODAL.footerH or 0) + 1
        dialog:SetSize(MODAL.w, modalH)

        modalScroll.view:ClearAllPoints()
        modalScroll.view:SetPoint("TOPLEFT", dialog, "TOPLEFT", 1, -listY)
        modalScroll.track:ClearAllPoints()
        modalScroll.track:SetPoint("TOPLEFT", dialog, "TOPLEFT", 1 + MODAL.listW + 2, -listY)
        modalScroll:SetViewportHeight(listH)

        local hasRows = #shown > 0
        modalScroll.view:SetShown(hasRows)
        if hasRows then
            modalScroll:SetContentHeight(#shown * MODAL.rowH)
            modalScroll:ScrollTo(keepScroll and modalScroll:GetScroll() or 0)
            bindModalViewport(modalScroll:GetScroll(), true)
            modalEmpty:Hide()
        else
            modalScroll:SetContentHeight(0)
            modalScroll:ScrollTo(0)
            bindModalViewport(0, true)
            modalEmpty:ClearAllPoints()
            modalEmpty:SetPoint("TOPLEFT", dialog, "TOPLEFT", 1, -listY)
            modalEmpty:SetHeight(listH)
            if total == 0 then
                modalEmpty:SetMessage(R.L("NO_BLOCKED_LEADERS"), R.L("NO_BLOCKED_LEADERS_HINT"))
            else
                modalEmpty:SetMessage(R.L("NO_MATCHING_BLOCKED_LEADERS"))
            end
            modalEmpty:Show()
        end

        syncFooter(total)
    end

    blockedModal = modal
    R.blockedModal = modal
    return modal
end

closeBlockedLeaders = function()
    if blockedModal then blockedModal.shade:Close() end
end
R.closeBlockedLeaders = closeBlockedLeaders

openBlockedLeaders = function()
    local start = blockedModal and blockedModal.shade:IsShown() and blockedModal.shade:GetAlpha() or 0
    if R.closeRecruit then R.closeRecruit() end
    R.dismiss()
    local modal = blockedModal or buildBlockedModal()
    modal.searchBox:ClearFocus()
    modal.searchBox:SetValue("", true)
    modal:Refresh(false)
    blockedEntry:SetState("active")
    modal.blocker:Hide()
    modal.dialog:Show()
    modal.shade:SetAlpha(start)
    modal.shade:Open()
end
R.openBlockedLeaders = openBlockedLeaders

local introEditor, refreshIntroCard
function R.editIntroduction()
    if not settingsOpen then R.dismiss() end
    tip:Hide()
    if not introEditor then
        introEditor = createIntroEditor(body,function()
            if refreshIntroCard then refreshIntroCard() end
            if not settingsOpen and (not R.message or R.message=="") then
                statusBadge:SetStatus(R.L("INTRO_SAVED"),"info")
                C_Timer.After(3,function()
                    if statusBadge.label:GetText()==R.L("INTRO_SAVED") then R.status() end
                end)
            end
        end)
    end
    introEditor:OpenEditor(settingsOpen)
end

function R.showUpdateNotice()
    tip:Hide()
    if R.startupNotice then R.startupNotice:Hide() end
    R.updateNotice = R.updateNotice or createUpdateNotice(body,true)
    R.updateNotice:Open()
end

local function applyTransparency(value)
    local r,g,b=DS.rgba("bgFrame")
    body.bg:SetColorTexture(r,g,b,1-value)
end

local function buildSettings()
    local db = R.db
    local function label(parent,x,y,w,h,text,style,color,align)
        return DS.createText(parent,{x=x,y=y,w=w,h=h,text=text,style=style or "control",
            color=color or "textPrimary",align=align})
    end
    local innerW=drawer:GetWidth()-1
    local header=DS.createSurface(drawer,{x=1,y=0,w=innerW,h=TITLE_H,bg="bgTitlebar"})
    DS.addDivider(header,"HORIZONTAL",{color="borderSubtle"})
    label(header,14,0,220,TITLE_H,R.L("SETTINGS"),"body","accentBright")
    DS.createButton(header, {
        x=innerW-DS.space.lg-DS.size.controlSm, y=TITLE_CONTROL_Y,
        w=DS.size.controlSm, h=DS.size.controlSm, variant="ghost", icon="xRegular", iconSize=TITLE_ICON_SIZE, iconOnly=true,
        onClick=function() animateSettings(false) end,
    })

    local navWidth = drawerWidth-314
    local nav = DS.createSurface(drawer,{x=1,y=TITLE_H,w=navWidth-1,h=BODY_H-TITLE_H,bg="bgInput"})
    DS.addDivider(nav,"VERTICAL",{x=navWidth-2,color="borderSubtle"})
    local pages, titles, icons = {}, {}, {}
    local function selectPage(index)
        for i,page in ipairs(pages) do
            page:SetShown(i==index)
        end
        DS.appear(pages[index],"panel")
    end
    local function category(key, icon)
        local index = #pages+1
        local title = R.L(key)
        local page = DS.createSurface(drawer,{x=navWidth,y=TITLE_H,w=314,h=BODY_H-TITLE_H})
        pages[index], titles[index], icons[index] = page, title, icon
        label(page,15,4,284,34,title,"body","textPrimary")
        DS.addDivider(page,"HORIZONTAL",{y=39,insetLeft=15,insetRight=15})
        return page
    end
    local common = category("SETTINGS_GENERAL", "star")
    local introPage = category("INTRO", "user")
    local rules = category("RAID_RULES", "usersThree")
    local appearance = category("SETTINGS_UI", "window")
    local about = category("ABOUT_HELP", "info")
    local sidebar = DS.createSidebar(nav, {
        x=7, y=10, w=navWidth-15, items=titles, onChange=selectPage,
    })
    sidebar:SetSurface("transparent", "transparent")
    for i, icon in ipairs(icons) do
        -- Let the sidebar button lay out and tint the icon with its label.
        local button = sidebar.buttons[i]
        button.icon = DS.createIcon(button, icon, {size=12})
        button._iconSize, button._iconGap = 12, DS.space.md
        button:SetIconShown(true)
        button:ApplyStyle(true)
    end
    DS.addDivider(nav,"HORIZONTAL",{y=nav:GetHeight()-34,insetLeft=DS.space.md,insetRight=DS.space.md})
    label(nav,14,nav:GetHeight()-27,120,20,"RallyCall "..version,"caption","textFaint")
    local function section(page,y,key)
        local title = label(page,15,y,246,18,R.L(key),"caption","accent")
        DS.addDivider(page,"HORIZONTAL",{y=y+9,insetLeft=24+math.ceil(measureWidth(title)),insetRight=15,color="borderFrame"})
    end
    rules:SetScript("OnShow",function() R.buildRaidRules(rules,section) end)
    section(introPage,52,"INTRO_TITLE")
    local card = DS.createSurface(introPage,{x=15,y=78,w=284,h=181,bg="bgInput",border="borderControl"})
    local who = label(card,10,7,198,22,"","caption","accentBright")
    local count = label(card,211,7,63,22,"","caption","textMuted","RIGHT")
    local quote = DS.createSurface(card,{x=10,y=35,w=264,h=98,bg="bgFrame"})
    DS.addAccentBar(quote,2):SetAccent("accent")
    local preview = DS.createText(quote,{x=10,y=8,w=244,h=82,wrap=true,spacing=2,style="control",align="LEFT",valign="TOP"})
    local editHint = label(card,10,142,165,DS.size.controlMd,"","caption","textMuted")
    local edit = DS.createButton(card,{x=180,y=142,w=94,h=DS.size.controlMd,variant="primary",onClick=R.editIntroduction})
    refreshIntroCard = function()
        local value = R.introduction()
        who:SetText(characterLabel())
        editHint:SetText(R.L(db.showIntro and "INTRO_RIGHT" or "INTRO_CHARACTER"))
        count:SetText(R.chatLength(value).."/"..R.chatLimit)
        preview:SetText(value=="" and R.L("INTRO_EMPTY") or value)
        DS.setTextColor(preview,value=="" and "textMuted" or "textPrimary")
        edit:SetLabel(R.L(value=="" and "INTRO_ADD_SHORT" or "INTRO_EDIT_SHORT"))
    end
    introPage:SetScript("OnShow",refreshIntroCard)
    section(introPage,276,"INTRO_LIST")
    DS.createCheckbox(introPage,{
        x=15,y=302,w=284,h=DS.size.controlMd,label=R.L("INTRO_SHOW"),
        variant="chip",value=db.showIntro,onChange=function(value)
            db.showIntro=value
            R.cancelResend()
            refreshIntroCard()
            if not players then R.draw() end
        end,
    })
    section(introPage,348,"INTRO_MODE")
    local modeHint = DS.createText(introPage,{x=15,y=406,w=284,h=42,wrap=true,valign="TOP",style="caption"})
    local mode
    local function syncMode()
        mode:Select(db.directIntro and 2 or 1)
        modeHint:SetText(R.L(db.directIntro and "INTRO_HELP" or "INTRO_DRAFT_HELP"))
    end
    mode = DS.createSlidingSegments(introPage,{
        x=15,y=374,widths={140,140},h=DS.size.controlSm,neutralFirst=false,
        labels={R.L("INTRO_ENTER"),R.L("INTRO_DIRECT")},
        onSelect=function(index)
            db.directIntro = index==2
            R.cancelResend()
            syncMode()
        end,
    })
    syncMode()

    section(common,52,"AUTO_REFRESH")
    local intervals=DS.createSlidingSegments(common,{
        x=15,y=78,widths={94,94,92},h=DS.size.controlSm,labels={R.L("OFF"),R.L("SECONDS_30"),R.L("SECONDS_60")},neutralFirst=false,
        onSelect=function(index) R.setAutoRefresh((index-1)*30) end,
    })
    local current = label(common,15,106,177,22,"","caption","textMuted")
    label(common,192,106,107,22,R.L("REFRESH_PAUSE"),"caption","textMuted","RIGHT")
    function R.syncAuto()
        intervals:Select(not R.auto and 1 or db.delay==30 and 2 or 3, not drawer:IsShown())
        current:SetText(R.auto and R.L("REFRESH_CURRENT"):format(db.delay) or "")
    end
    R.syncAuto()
    section(appearance,48,"SETTINGS_ENTRY")
    local function toggle(y, text, key, default, apply)
        if db[key] == nil then db[key] = default end
        DS.createCheckbox(appearance, {
            x=15, y=y, w=284, h=DS.size.controlMd, label=text,
            variant="chip",value=db[key],onChange=function(value)
                db[key]=value
                if apply then apply(value) end
            end,
        })
        if apply then apply(db[key]) end
    end
    toggle(75, R.L("MINIMAP_BUTTON"), "showMinimap", true, function(show)
        -- Minimap collectors hook explicit Show/Hide calls.
        if show then mini:Show() else mini:Hide() end
    end)
    toggle(111, R.L("LAUNCHER_BUTTON"), "showLauncher", true, function(show) launcher:SetShown(show) end)
    toggle(147, R.L("LOCK_POSITION"), "locked", false)
    DS.createButton(appearance, {
        x=15,y=180,w=284,h=DS.size.controlMd,variant="ghost",label=R.L("RESET_INTERFACE_POSITION"),
        icon="refresh",iconSize=12,iconGap=4,fallbackTextW=72,
        onClick=function()
            db.x, db.y, db.angle = nil, nil, 2.5
            positionPanel()
            positionMini()
            launcher:ResetPosition()
        end,
    })

    section(appearance,218,"WINDOW_APPEARANCE")
    local function slider(y, title, key, low, high, default, apply)
        local titleLabel=label(appearance,15,y,190,20,title)
        if key=="scale" then scaleTitle=titleLabel end
        local control
        local reset=DS.createButton(appearance,{
            x=279,y=y,w=DS.size.controlXs,h=DS.size.controlXs,variant="ghost",icon="refresh",iconSize=11,iconOnly=true,
            onEnter=function(b)
                tip:Begin(b,{minWidth=128})
                tip:AddTitle(R.L("RESTORE_DEFAULT_VALUE"):format(R.L("RESTORE_DEFAULT"), default))
                tip:Finish()
            end,
            onLeave=function(b) tip:HideFor(b) end,
            onClick=function(b) tip:HideFor(b); control:SetValue(default) end,
        })
        local function update(value)
            db[key] = math.floor(value+0.5)
            reset:SetShown(db[key]~=default)
            apply(db[key]/100)
        end
        -- SoaringUI owns the numeric readout. Reserve its suffix in the same row.
        control=DS.createSlider(appearance,{
            x=15,y=y+24,w=270,h=18,min=low,max=high,step=1,
            value=tonumber(db[key]) or default,onChange=update,
        })
        label(appearance,285,y+24,14,18,"%","control","accentBright")
        update(control:GetValue())
        return control.slider
    end
    slider(242, R.L("WINDOW_SCALE"), "scale", 75, 125, 100, function()
        R.layoutPanel(true)
    end)
    local transparency = slider(302, R.L("BACKGROUND_OPACITY"), "transparency", 0, 80, 2, applyTransparency)

    -- Fade only the shade texture so the drawer stays readable and blocks clicks.
    local previewing = false
    local function endPreview(duration)
        previewing = false
        transparency:UnregisterEvent("GLOBAL_MOUSE_UP")
        DS.fade(settingsShade.bg, 1, duration)
    end
    local function release(_, button)
        if previewing and button == "LeftButton" then endPreview(DS.motion.menu) end
    end
    transparency:HookScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        previewing = true
        self:RegisterEvent("GLOBAL_MOUSE_UP")
        DS.fade(settingsShade.bg, 0, DS.motion.control)
    end)
    transparency:HookScript("OnMouseUp", release)
    transparency:SetScript("OnEvent", function(self, _, button) release(self, button) end)
    appearance:HookScript("OnHide", function() endPreview() end)

    label(appearance,15,356,284,25,R.L("OPACITY_HINT"),"caption","textMuted")

    local scene=DS.createSurface(about,{x=15,y=56,w=284,h=94,bg="bgInput",border="borderControl"})
    local art=scene:CreateTexture(nil,"BACKGROUND")
    art:SetAllPoints(scene)
    art:SetTexture("Interface\\AddOns\\RallyCall\\RallyValley.blp")
    art:SetTexCoord(0,1,.17,.83)
    art:SetAlpha(.26)
    label(scene,14,20,256,24,R.L("RALLYCALL").."  "..version,"body","textPrimary")
    label(scene,14,47,256,22,R.L("TAGLINE").."  ·  SoaringLabs","caption","accent")
    -- Both links share one full-row field so the complete Issues URL fits.
    local field=DS.createInput(about,{w=284,h=DS.size.controlSm,fontSize=DS.type.caption.size})
    local edit=field.edit
    local url
    DS.raiseOverlay(field)
    -- Let the field handle clicks so a caret can't replace the selection.
    edit:EnableMouse(false)
    field:SetScript("OnMouseUp",function() edit:HighlightText() end)
    edit:HookScript("OnTextChanged",function(self,userInput)
        if userInput then
            self:SetText(url)
            self:HighlightText()
        end
    end)
    edit:HookScript("OnEditFocusLost",function() field:Hide() end)
    field:SetScript("OnEvent",function(self)
        if not self:IsMouseOver() then self:ClearFocus() end
    end)
    field:HookScript("OnHide",function(self)
        self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    end)
    field:Hide()
    about:HookScript("OnHide",function() field:Hide() end)

    local function info(y,key,value,address)
        label(about,15,y,66,30,key,"caption","textMuted")
        DS.addDivider(about,"HORIZONTAL",{y=y+30,insetLeft=15,insetRight=15})
        if not address then
            label(about,81,y,218,30,value,"caption","textSecondary")
            return
        end
        local link=DS.createSurface(about,{kind="Button",x=81,y=y+1,w=218,h=DS.size.controlMd})
        link.caption=label(link,0,0,200,DS.size.controlMd,value,"caption","textSecondary")
        link.icon=DS.createIcon(link,"copy",{size=14,point="RIGHT",color="accent"})
        link.icon:Hide()
        local function clearHover()
            DS.setTextColor(link.caption,"textSecondary")
            link.icon:Hide()
        end
        link:SetScript("OnEnter",function()
            DS.setTextColor(link.caption,"accent")
            link.icon:Show()
        end)
        link:SetScript("OnLeave",clearHover)
        link:SetScript("OnHide",clearHover)
        link:SetScript("OnClick",function()
            clearHover()
            url=address
            field:ClearAllPoints()
            field:SetPoint("TOPLEFT",15,-y-3)
            field:SetValue(url,true)
            field:Show()
            field:RegisterEvent("GLOBAL_MOUSE_DOWN")
            field:SetFocus()
            edit:HighlightText()
        end)
    end
    local repository="github.com/SoaringLabs/RallyCall"
    info(166,R.L("COMMAND"),R.L("COMMAND_VALUE"):format("/rally"))
    info(197,R.L("HOTKEY"),R.L("KEYBINDING_PATH"))
    info(228,R.L("OPEN_SOURCE"),repository,"https://"..repository)
    info(259,R.L("FEEDBACK"),R.L("GITHUB_ISSUES_FEEDBACK"),"https://"..repository.."/issues")
    if R.updateVersion then
        DS.createButton(about,{x=15,y=306,w=110,h=DS.size.controlMd,variant="secondary",
            label=R.L("UPDATE_NOTICE"),onClick=R.showUpdateNotice})
    end
    drawer:HookScript("OnShow",function()
        sidebar:Select(1, true)
        selectPage(1)
    end)
end

local settingsButton
drawer:SetScript("OnHide", function()
    settingsOpen = false
    settingsShade:SetScript("OnUpdate", nil)
    settingsShade:Hide()
    bar.closeButton:Show()
    settingsButton:SetState("default")
end)
settingsButton = DS.createButton(bar, {
    x=settingsX, y=TITLE_CONTROL_Y,
    w=DS.size.controlSm, h=DS.size.controlSm,
    variant="ghost", icon="gearSix", iconSize=TITLE_ICON_SIZE, iconOnly=true,
    onClick=function()
        if buildSettings then buildSettings();buildSettings=nil end
        if settingsOpen then animateSettings(false); return end
        if not drawer:IsShown() then R.dismiss() end
        settingsButton:SetState("active")
        animateSettings(true)
    end,
})
function drawer:IsOpen() return settingsOpen end
function drawer:Close() animateSettings(false) end
R.overlayStack:Attach(drawer,{closeOnOutside=true,anchor=settingsButton})

frame:RegisterEvent("UI_SCALE_CHANGED")
frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
frame:SetScript("OnEvent", function() lastPixels=nil end)

function R.dismissPanelOverlay()
    local top=R.overlayStack:Top()
    if not top then return false end
    -- The stack skips keyboard handling in combat. The native Escape entry
    -- can still close our own UI without changing keyboard propagation.
    if InCombatLockdown() then top:Close() else R.overlayStack:Dismiss() end
    -- Foreign focus and closing animations must also protect the panel.
    return true
end

function R.dismiss()
    R.cancelResend()
    if R.updateNotice and not frame:IsShown() then R.updateNotice:Hide() end
    if introEditor then introEditor:Hide() end
    if blockMenu and (blockMenu:IsOpen() or not frame:IsShown()) then blockMenu:Hide() end
    if blockedModal then blockedModal.shade:Hide() end
    if undoBlock and not frame:IsShown() then undoBlock:Hide() end
    if classMenu then classMenu:SetOpen(false, not frame:IsShown()) end
    closeRoleMenus(not frame:IsShown())
    drawer:Hide()
    menu:Close(not frame:IsShown())
    tip:Hide()
end

applyTransparency(R.db.transparency/100)
end

-- A passive companion to the native dialog. It never owns clicks or Escape.
function R.createInvitationCard()
    local w=306
    local padX=12
    local innerPad=padX-1
    local card=DS.createSurface(UIParent,{w=w,h=107,bg="bgFrame",border="borderTooltip",corners=true,cornerLen=4})
    card:Hide()
    card:SetFrameStrata("DIALOG")
    card:EnableMouse(false)

    local header=DS.createSurface(card,{x=1,y=1,w=w-2,h=35,bg="bgTitlebar"})
    -- Signature 1px warm-bronze top accent hairline (matches DS.createTooltip).
    local topAccent=header:CreateTexture(nil,"OVERLAY")
    topAccent:SetPoint("TOPLEFT",0,0)
    topAccent:SetPoint("TOPRIGHT",0,0)
    topAccent:SetHeight(1)
    DS.setFill(topAccent,"accentBorder")
    DS.addDivider(header,"HORIZONTAL",{color="borderSubtle"})

    local title=DS.createText(header,{x=innerPad,y=10,w=w-2-innerPad*2-64,h=15,style="title",color="accentBright",wrap=true,spacing=2,valign="TOP"})
    if title.SetNonSpaceWrap then title:SetNonSpaceWrap(true) end

    local countBox=DS.createSurface(header,{w=56,h=16})
    countBox:SetPoint("RIGHT",header,"RIGHT",-innerPad,0)
    local sizeCap=DS.createText(countBox,{size=11,color="textMuted",align="RIGHT"})
    sizeCap:SetPoint("RIGHT",countBox,"RIGHT",0,-1)
    local sizeSlash=DS.createText(countBox,{size=10,color="textFaint",align="RIGHT",text="/"})
    local sizeNow=DS.createText(countBox,{size=13,color="countText",align="RIGHT"})
    -- A slight same-color shadow adds weight without changing the shared font.
    sizeNow:SetShadowColor(DS.rgba("countText"))
    sizeNow:SetShadowOffset(0.4,0)
    local countRule=countBox:CreateTexture(nil,"ARTWORK")
    countRule:SetSize(1,12)
    DS.setFill(countRule,"textDisabled")

    local noteWrap=DS.createSurface(card,{x=padX,y=0,w=w-padX*2,h=14})
    local noteBar=DS.addAccentBar(noteWrap,2,1)
    noteBar:SetAccent("accentBorder")
    noteBar:SetAlpha(0.78)
    local message=DS.createText(noteWrap,{x=9,y=0,w=w-padX*2-9,h=14,style="body",color="textPrimary",wrap=true,spacing=3,valign="TOP"})
    if message.SetNonSpaceWrap then message:SetNonSpaceWrap(true) end

    local footer=DS.createSurface(card,{x=1,y=0,w=w-2,h=31,bg="bgFooter"})
    local footerRule=DS.addDivider(footer,"HORIZONTAL",{edge="TOP",color="borderSubtle"})
    local roleOrder={"TANK","HEALER","DAMAGER"}
    local slots={}
    for _,role in ipairs(roleOrder) do
        local icon=DS.createRoleIcon(footer,{role=role,size=16})
        local count=DS.createText(footer,{size=13,color="countText",align="LEFT"})
        slots[role]={icon=icon,count=count}
    end
    local brand=DS.createText(footer,{style="caption",color="accentDim",align="RIGHT",text=R.L("RALLYCALL")})
    brand:SetPoint("RIGHT",footer,"RIGHT",-innerPad,0)
    local logo=DS.createSurface(footer,{w=12,h=12})
    logo:SetPoint("RIGHT",brand,"LEFT",-5,0)
    DS.createLogo(logo,12)
    logo:SetAlpha(0.88)

    local unitText=(R.L("PLAYERS") or ""):match("^%s*(.-)%s*$")
    local actSep=DS.colorize(" · ","accentDim")
    function card:Present(popup,listing)
        self:Hide()
        self:ClearAllPoints()
        -- A shown native dialog can still be waiting for its first layout.
        local top=R.clean(popup:GetTop())
        local bottom=top and R.clean(popup:GetBottom())
        local popupW=R.clean(popup:GetWidth())
        local popupScale=R.clean(popup:GetEffectiveScale())
        local cardScale=R.clean(self:GetEffectiveScale())
        local screenH=R.clean(UIParent:GetHeight())
        if not bottom or top<=bottom or not popupW or popupW<=0
            or not popupScale or popupScale<=0 or not cardScale or cardScale<=0
            or not screenH or screenH<=0 then return false end
        local scale=popupScale/cardScale
        local width=math.max(288,popupW*scale)
        local headerW=width-2
        self:SetWidth(width)
        header:SetWidth(headerW)
        footer:SetWidth(headerW)

        local names={}
        local sharedMax=listing.activities[1] and listing.activities[1].max
        for i,a in ipairs(listing.activities) do
            names[i]=a.name
            if a.max~=sharedMax then sharedMax=nil end
        end
        local showCap=fitsGroupCap(listing.n,sharedMax)
        sizeNow:SetText(tostring(listing.n))
        if showCap then
            sizeCap:SetText(tostring(sharedMax))
            sizeSlash:Show()
            sizeSlash:ClearAllPoints()
            sizeSlash:SetPoint("RIGHT",sizeCap,"LEFT",-2,0)
            sizeNow:ClearAllPoints()
            sizeNow:SetPoint("RIGHT",sizeSlash,"LEFT",-2,1)
        else
            sizeCap:SetText(unitText)
            sizeSlash:Hide()
            sizeNow:ClearAllPoints()
            sizeNow:SetPoint("RIGHT",sizeCap,"LEFT",-2,1)
        end
        countRule:ClearAllPoints()
        countRule:SetPoint("RIGHT",sizeNow,"LEFT",-9,0)
        local countW=math.ceil(sizeCap:GetStringWidth()+(showCap and (sizeSlash:GetStringWidth()+4) or 2)+sizeNow:GetStringWidth()+10)
        countBox:SetWidth(math.max(24,countW))

        title:SetWidth(math.max(120,headerW-innerPad*2-countBox:GetWidth()-10))
        title:SetText(table.concat(names,actSep))
        title:SetHeight(0)
        local titleH=math.max(14,math.ceil(title:GetStringHeight()))
        title:SetHeight(titleH)
        local headerH=math.max(34,titleH+20)
        local titleY=math.floor((headerH-titleH)/2)
        title:ClearAllPoints()
        title:SetPoint("TOPLEFT",header,"TOPLEFT",innerPad,-titleY)
        countBox:ClearAllPoints()
        if titleH<=20 then
            countBox:SetPoint("RIGHT",header,"RIGHT",-innerPad,0)
        else
            countBox:SetPoint("TOPRIGHT",header,"TOPRIGHT",-innerPad,-titleY)
        end
        header:SetHeight(headerH)

        local y=1+headerH
        -- Lua's %s misses the ideographic space. Only normalize for this check.
        local hasNote=listing.comment and listing.comment:gsub("　",""):find("%S")~=nil
        footerRule:SetShown(hasNote)
        if hasNote then
            y=y+10
            local noteW=width-padX*2
            noteWrap:SetWidth(noteW)
            message:SetWidth(noteW-9)
            -- Pass the protected recruitment token intact to the font string.
            message:SetText(listing.comment)
            message:SetHeight(0)
            local h=math.max(13,math.ceil(message:GetStringHeight()))
            message:SetHeight(h)
            noteWrap:SetHeight(h)
            noteWrap:ClearAllPoints()
            noteWrap:SetPoint("TOPLEFT",padX,-y)
            noteWrap:Show()
            y=y+h+10
        else
            message:SetText("")
            noteWrap:Hide()
        end

        footer:ClearAllPoints()
        footer:SetPoint("TOPLEFT",1,-y)
        local rx=innerPad
        for _,role in ipairs(roleOrder) do
            local slot=slots[role]
            local count=listing.roles and listing.roles[role]
            local zero=count==0
            slot.icon:ClearAllPoints()
            slot.icon:SetPoint("LEFT",footer,"LEFT",rx,0)
            slot.icon:SetDesaturated(zero)
            slot.icon:SetAlpha(zero and 0.44 or 1)
            slot.count:SetText(tostring(count or "?"))
            DS.setTextColor(slot.count,zero and "textFaint" or "countText")
            slot.count:SetShadowColor(DS.rgba(zero and "textFaint" or "countText"))
            slot.count:SetShadowOffset(zero and 0 or 0.4,0)
            slot.count:ClearAllPoints()
            slot.count:SetPoint("LEFT",slot.icon,"RIGHT",5,0)
            rx=rx+16+5+math.max(8,math.ceil(slot.count:GetStringWidth()))+14
        end
        self:SetHeight(y+31+1)
        if bottom*scale>=self:GetHeight()+6 then
            self:SetPoint("TOP",popup,"BOTTOM",0,-6)
        elseif top*scale+self:GetHeight()+6<=screenH then
            self:SetPoint("BOTTOM",popup,"TOP",0,6)
        else
            return
        end
        self:Show()
        return true
    end
    return card
end

function R.initPanel()
    mini = DS.createMinimapButton({
        name = "RallyCallMinimap",
    })
    mini:SetSize(DS.size.controlLg,DS.size.controlLg)
    positionMini = function()
        if mini:GetParent() ~= Minimap then return end
        local r = Minimap:GetWidth() / 2 + 4
        mini:ClearAllPoints()
        mini:SetPoint("CENTER", Minimap, "CENTER", r * math.cos(R.db.angle), r * math.sin(R.db.angle))
    end
    positionMini()
    mini:RegisterForDrag("LeftButton")
    mini:SetScript("OnDragStart", function()
        tip:HideFor(mini)
        mini:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local cx, cy = Minimap:GetCenter()
            local scale = Minimap:GetEffectiveScale()
            R.db.angle = math.atan2(y / scale - cy, x / scale - cx)
            positionMini()
        end)
    end)
    mini:SetScript("OnDragStop", function() mini:SetScript("OnUpdate", nil) end)
    mini:SetScript("OnClick", RallyCall_Toggle)
    mini:SetScript("OnEnter", function()
        mini:SetHovered(true)
        tip:Begin(mini, { anchor = "LEFT", minWidth = 176, maxWidth = 228 })
        tip:AddTitle(R.locale=="zhCN" and R.L("RALLYCALL") .. " · RallyCall" or R.L("RALLYCALL"), "accentBright")
        tip:AddLine(R.L("MINI_BUTTON_HELP"), "textSecondary", { style = "caption", wrap = true, padTop = 2 })
        tip:Finish()
    end)
    mini:SetScript("OnLeave", function()
        mini:SetHovered(false)
        tip:HideFor(mini)
    end)
    local db=R.db
    db.scale=math.min(125,math.max(75,tonumber(db.scale) or 100))
    db.transparency=math.min(80,math.max(0,tonumber(db.transparency) or 2))
    db.showLauncher=db.showLauncher~=false
    db.showMinimap=db.showMinimap~=false
    launcher=createLauncher(db)
    launcher:SetShown(db.showLauncher)
    if db.showMinimap then mini:Show() else mini:Hide() end
end
