local _, R = ...
local DS = R.DS

local PANEL_W = 940
local ROW_H = DS.size.rowHeight
local NOTE_INSET = 3
local TITLE_H, HEAD_H, LIST_H, FOOTER_H = 38, 24, 11 * ROW_H, 32
local FILTER_H = 30
local QUERY_H = TITLE_H
local TITLE_CONTROL_Y = (TITLE_H - DS.size.controlSm) / 2
local FILTER_CONTROL_Y = (FILTER_H - DS.size.controlSm) / 2
local PANEL_H = TITLE_H + QUERY_H + FILTER_H + HEAD_H + LIST_H + FOOTER_H + 2
local BODY_W, BODY_H = PANEL_W - 2, PANEL_H - 2
local LIST_Y = TITLE_H + QUERY_H + FILTER_H + HEAD_H
local FOOTER_Y = LIST_Y + LIST_H
local LIST_W = BODY_W - 10

-- Shared column geometry guarantees pixel-aligned header and rows.
local actionX = LIST_W - DS.space.lg - 66
local activityW = 120
local numberX = 14 + activityW + DS.space.lg
local leaderX = numberX + 54 + DS.space.lg
local teamX, teamW = leaderX + 114 + DS.space.lg, 3 * DS.size.roleSlot
local noteX = teamX + teamW + DS.space.lg
local COLS = {
    activity    = { x = 14,  w = activityW  },
    number      = { x = numberX, w = 54  },
    leader      = { x = leaderX, w = 114 },
    composition = { x = teamX, w = teamW },
    note        = { x = noteX, w = actionX - noteX - DS.space.lg },
    action      = { x = actionX, w = 66 },
}

local players = false
local PLAYER = {
    activity={x=14,w=110}, leader={x=126,w=146}, number={x=272,w=48},
    composition={x=320,w=78}, note={x=398,w=374}, action={x=782,w=134},
}
local ROLES = { TANK = "坦克", HEALER = "治疗", DAMAGER = "输出" }

local tip = DS.getTooltip()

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

local function classLabel(class)
    local name = LOCALIZED_CLASS_NAMES_MALE[class] or "未知"
    return "|cff" .. DS.classHex(class) .. name .. "|r"
end

local function addRoster(row)
    if #row.members == 0 then return end
    tip:AddDivider(7, 5)
    if row.activity.raid then
        local counts, classes = {}, {}
        for _, member in ipairs(row.members) do
            local class = member.class or "UNKNOWN"
            if not counts[class] then classes[#classes+1] = class end
            counts[class] = (counts[class] or 0) + 1
        end
        table.sort(classes)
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
                    ROLES[role] or "未分配", classLabel(member.class),
                    (member.level or "?") .. "级", member.leader and "队长" or "",
                }, DS.media.roleAtlas[role], gap)
                previous = role
            end
        end
    end
end

local function showRowTooltip(b)
    local row = b.row
    if not row then return end
    tip:Begin(b, { anchor = "RIGHT", minWidth = 268, maxWidth = 340 })
    tip:AddTitle(row.activity.name .. "  ·  " .. (row.leader or "未知队长"), "textPrimary")
    if not row.unknownAge then
        local mins = math.max(0, math.floor((GetTime() - row.created) / 60))
        local prefix = row.style and row.style ~= "" and (row.style .. "  ·  ") or ""
        tip:AddLine(prefix .. "发布于 " .. mins .. " 分钟前", "textMuted", { style = "caption", padTop = 2 })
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
        if R.inviteState(row) then tip:AddLine("已尝试邀请", "success") end
    else
        addRoster(row)
    end

    local hasFooter = #row.names > 1 or R.contacted(row)
    if hasFooter then
        tip:AddDivider(6, 6)
    end
    if #row.names > 1 then
        tip:AddLine("报名活动：" .. table.concat(row.names, "、"), "accentDim", { style = "caption", wrap = true, spacing = 2 })
    end
    if R.contacted(row) then
        tip:AddLine(players and "已密语该玩家" or "已联系过该队长", "success", { style = "caption" })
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

-- Share the group view's role art and the client's class portraits.
local function playerIcon(icon,key)
    icon:SetShown(key~=nil)
    if not key then return end
    local role=DS.media.roleAtlas[key]
    if role then
        icon:SetAtlas(role,false)
        return
    end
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
    b.portrait=b:CreateTexture(nil,"ARTWORK")
    b.portrait:SetSize(20,20)
    b.portrait:SetPoint("LEFT",126,0)
    b.me=DS.createSurface(b,{y=12,w=20,h=16,bg="bgInput",border="accentDim"})
    DS.createText(b.me,{x=0,y=0,w=20,h=16,style="caption",align="CENTER",color="accentBright",text="我"})
    b.icons={}
    for i=1,3 do
        local icon=b:CreateTexture(nil,"ARTWORK")
        icon:SetSize(20,20)
        icon:SetPoint("LEFT",320+(i-1)*24,0)
        b.icons[i]=icon
    end
end

local function paintInvite(b,row)
    local used,seconds=R.inviteState(row)
    local enabled=seconds==0 and R.canInvite(row) or false
    b.invite:SetIconShown(used and seconds==0)
    b.invite:SetLabel(seconds>0 and seconds.."s" or "邀请")
    b.invite:SetState(not enabled and "disabled" or used and "contacted" or "default")
    b.invite:SetControlEnabled(enabled)
    if seconds>0 then
        b.invite:SetSurface("accentTint","accentBorder")
        DS.setTextColor(b.invite.caption,"warning")
    end
end

local function paintPlayer(b,row)
    local muted=row.delisted
    local level=row.members[1] and row.members[1].level
    b.number:SetText(level and level>0 and tostring(level) or "—")
    playerIcon(b.portrait,row.class)
    b.portrait:SetDesaturated(muted)
    b.leader:SetWidth(row.pinned and 90 or 116)
    b.me:SetShown(row.pinned)
    if row.pinned then
        b.me:ClearAllPoints()
        b.me:SetPoint("LEFT",158+math.min(90,b.leader:GetStringWidth()),0)
    end
    local n=0
    for _,key in ipairs(detailRoles) do
        if ROLES[key] and (row.roles[key] or 0)>0 then
            n=n+1
            playerIcon(b.icons[n],key)
            b.icons[n]:SetDesaturated(muted)
        end
    end
    for i,icon in ipairs(b.icons) do icon:SetShown(i<=n) end
    b.action:SetShown(not muted and not row.pinned)
    b.invite:SetShown(not muted and not row.pinned)
    if not muted and not row.pinned then paintInvite(b,row) end
end

local function rowWidget(parent,solo)
    local cols=solo and PLAYER or COLS
    local b = DS.createSurface(parent, {
        kind = "Button",
        x = 0,
        y = 0,
        w = LIST_W,
        h = ROW_H,
        bg = "rowBg",
    })
    b:EnableMouse(true)
    b._rowHover = false
    b._btnHover = false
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
    b.note = DS.createText(b, {
        x = cols.note.x,
        y = NOTE_INSET,
        w = cols.note.w,
        h = ROW_H - 2 * NOTE_INSET,
        style = "body",
        color = "textPrimary",
        wrap = true,
        maxLines = 2,
        spacing = 2,
        valign = "MIDDLE",
    })

    b.number = DS.createText(b, {
        x = cols.number.x, y = 0, w = cols.number.w, h = ROW_H,
        style = "partySize",
    })

    b.statusTag = DS.createText(b, {
        x = solo and 837 or actionX + 23, y = 0, w = 43, h = ROW_H,
        style = "caption", color = "delistedStatus", text = "已下架",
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

    local function syncVisual()
        local hovered = b._rowHover or b._btnHover
        local alpha = b.row and maskAlpha(b.row) or 0
        DS.fade(b.mask, alpha, DS.motion.row)
        b.dimMark:SetAccent(alpha > 0 and "accentDim" or nil)
        DS.fade(b.action, alpha > 0 and 0.76 or 1, DS.motion.row)
        if b.row and b.row.delisted then
            DS.setFill(b.bg, "rowDelisted")
            DS.setFill(b.divider, "borderRow")
            b.accent:SetAccent(nil)
            DS.setTextColor(b.activity, "delistedText")
        elseif alpha > 0 then
            DS.setFill(b.bg, "rowBg")
            DS.setFill(b.divider, "borderRow")
            b.accent:SetAccent(nil)
            DS.setTextColor(b.activity, "textSecondary")
        elseif b._kind == "pinned" then
            DS.setFill(b.bg, hovered and "rowPinnedHover" or "rowPinned")
            DS.setFill(b.divider, "borderRowPinned")
            b.accent:SetAccent("rowAccentPinned")
            DS.setTextColor(b.activity, "textPrimary")
        elseif b._kind == "fresh" then
            DS.setFill(b.bg, hovered and "rowFreshHover" or "rowFresh")
            DS.setFill(b.divider, "borderRow")
            b.accent:SetAccent("rowAccentFresh")
            DS.setTextColor(b.activity, hovered and "textPrimary" or "textSecondary")
        else
            DS.setFill(b.bg, hovered and "rowHover" or "rowBg")
            DS.setFill(b.divider, "borderRow")
            b.accent:SetAccent(hovered and "rowAccentHover" or nil)
            DS.setTextColor(b.activity, hovered and "textPrimary" or "textSecondary")
        end
        if b.invite then
            if b.invite._enabled then b.invite:SetParentHovered(hovered, alpha > 0) end
            DS.fade(b.invite, alpha > 0 and 0.76 or 1, DS.motion.row)
        end
        b.action:SetParentHovered(hovered, alpha > 0)
    end
    b.syncVisual = syncVisual

    local function actionButton(x,label,handler)
        return DS.createButton(b, {
            x = x,
            y = math.floor((ROW_H - DS.size.controlSm) / 2),
            w = solo and 62 or cols.action.w,
            h = DS.size.controlSm,
            variant = "rowAction",
            textStyle = "caption",
            label = label,
            icon = "check",
            iconSize = 10,
            iconGap = 4,
            iconShown = false,
            fallbackTextW = 22,
            onMouseDown = function(self)
                self.target = b.row
            end,
            onClick = function(self)
                local row = b.row
                if self.target == row and row and self._enabled then handler(row) end
                self.target = nil
            end,
            onEnter = function()
                b._btnHover = true
                syncVisual()
                showRowTooltip(b)
            end,
            onLeave = function()
                b._btnHover = false
                syncVisual()
                if not b._rowHover then tip:HideFor(b) end
            end,
        })
    end
    b.action=actionButton(solo and 784 or actionX,"密语",function(row) R.tell(row) end)
    if solo then
        b.invite=actionButton(852,"邀请",function(row) R.invite(row) end)
    end

    b.mask = DS.createSurface(b, { bg = "dimMask" })
    b.mask:SetPoint("TOPLEFT", 3, 0)
    -- Dim the entire background, keeping the whisper control independently legible.
    b.mask:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    b.mask:SetFrameLevel((b.composition or b.me):GetFrameLevel() + 1)
    b.action:SetFrameLevel(b.mask:GetFrameLevel() + 1)
    if solo then b.invite:SetFrameLevel(b.mask:GetFrameLevel()+1) end
    b.mask:EnableMouse(false)
    b.mask:SetAlpha(0)
    b:SetScript("OnMouseDown", function(self, button)
        self.pressedKey = button == "LeftButton" and self.row and not self.row.delisted and self.row.key
    end)
    b:SetScript("OnClick", function(self, button)
        local key = self.pressedKey
        self.pressedKey = nil
        if button ~= "LeftButton" or not key or not self.row or self.row.delisted or self.row.key ~= key then return end
        dimmed[key] = not dimmed[key] or nil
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
        if not b._btnHover then tip:HideFor(b) end
    end)
    b:SetScript("OnHide", function()
        b.pressedKey = nil
        b._rowHover = false
        b._btnHover = false
        tip:HideFor(b)
    end)

    return b
end

local function positionNote(label, x, inset)
    if label.noteX == x then return end
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", x, -inset)
    label:SetWidth(actionX - x - DS.space.lg)
    label.noteX = x
end

local function paint(b, row, showTeam, descriptionX)
    if row and (not b.row or b.row.key ~= row.key) then
        DS.fade(b.mask, maskAlpha(row))
    end
    b.row = row
    if not row then
        tip:HideFor(b)
        b:Hide()
        return
    end
    b:Show()

    local current = row.pinned == true
    b._kind = current and "pinned" or (row.fresh and "fresh" or "normal")

    local muted = row.delisted == true
    local extraColor = muted and "delistedText" or "accentDim"
    local extra = #row.names > 1 and (" " .. DS.colorize("+" .. (#row.names - 1), extraColor)) or ""
    b.activity:SetText(row.activity.name .. extra)

    -- Preserve intact native protected comment tokens without wrapping markup.
    if not b.invite then positionNote(b.note, descriptionX, NOTE_INSET) end
    b.note:SetText(row.comment ~= "" and row.comment or DS.colorize("无招募说明", muted and "delistedText" or "textFaint"))
    local cap = row.activity.max
    DS.setTextColor(b.note, muted and "delistedText" or "textPrimary")
    DS.setTextColor(b.number, muted and "delistedText" or "countText")
    if muted and not b.statusIcon then
        b.statusIcon = DS.createIcon(b, "delisted", {
            x = b.invite and 819 or actionX + 5, y = (ROW_H - 14) / 2, size = 14, color = "delistedStatus",
        })
    end
    if b.statusIcon then b.statusIcon:SetShown(muted) end
    b.statusTag:SetShown(muted)
    b.action:SetShown(not muted)
    if muted then b._btnHover = false end
    if not b.invite then
        b.number:SetText(cap and (row.n .. "/" .. cap) or (row.n .. "人"))
        b.composition:SetCounts(showTeam and row.activity.category == 2 and row.roles, muted)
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
        b.action:SetLabel("当前队伍")
        b.action:SetState("pinned")
        b.action:SetControlEnabled(false)
    elseif not canWhisper then
        b.action:SetIconShown(false)
        b.action:SetLabel("密语")
        b.action:SetState("disabled")
        b.action:SetControlEnabled(false)
    elseif sent then
        b.action:SetIconShown(true)
        b.action:SetLabel("密语")
        b.action:SetState("contacted")
        b.action:SetControlEnabled(true)
    else
        b.action:SetIconShown(false)
        b.action:SetLabel("密语")
        b.action:SetState("default")
        b.action:SetControlEnabled(true)
    end

    if b.invite then paintPlayer(b,row) end
    b.syncVisual()
    if tip:IsOwned(b) then showRowTooltip(b) end
end

-- Main Window
local frame = CreateFrame("Frame", "RallyCallPanel", UIParent)
R.panel = frame
frame:Hide()
frame:SetFrameStrata("DIALOG")
frame:SetSize(PANEL_W, PANEL_H)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)

DS.addBorder(frame, "borderFrame", 1, "BORDER")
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
    w = 54,
    h = TITLE_H,
    style = "title",
    color = "textPrimary",
    text = "集结号",
})

local closeX = BODY_W - DS.space.lg - 24
local function reserved(x, width, title)
    local button = DS.createButton(bar, {
        x=x, y=TITLE_CONTROL_Y, w=width, h=DS.size.controlSm,
        variant="ghost", label=title,
        onEnter=function(self)
            tip:Begin(self, {minWidth=154})
            tip:AddTitle(title)
            tip:AddLine("此功能暂未开放", "textSecondary")
            tip:Finish()
        end,
        onLeave=function(self) tip:HideFor(self) end,
    })
    button:SetState("disabled")
end
local function switchTab(solo)
    R.dismiss()
    if players==solo then return end
    players=solo
    R.draw(true)
end
local groupsTab = DS.createButton(bar, {
    x=104, y=3, w=94, h=TITLE_H-6, variant="ghost", underline=true,
    label="查找队伍", onClick=function() switchTab(false) end,
})
groupsTab:SetState("active")
local playersTab=DS.createButton(bar,{
    x=204,y=3,w=94,h=TITLE_H-6,variant="ghost",underline=true,
    label="查找玩家",onClick=function() switchTab(true) end,
})
reserved(closeX-182, 100, "创建队伍")

local query = DS.createSurface(body, {
    x=0, y=TITLE_H, w=BODY_W, h=QUERY_H, bg="bgToolbar",
})
DS.addDivider(query, "HORIZONTAL", {color="borderSubtle"})
local refreshW = 100 -- room for 搜索中 29秒 without moving adjacent controls
local refreshX = BODY_W - DS.space.lg - refreshW
local autoX = refreshX - DS.space.md - 98
local selectX, selectW = 14, 244
local selector = DS.createSelectTrigger(query, {
    x = selectX, y = (TITLE_H - DS.size.controlMd) / 2, w = selectW, h = DS.size.controlMd,
    placeholder = "选择活动",
    onClick = function() R.menu() end,
    onClear = function() R.select(nil) end,
})
local statusX = selectX + selectW + DS.space.lg
local statusBadge = DS.createStatusBadge(query, {
    x = statusX,
    y = TITLE_CONTROL_Y,
    w = autoX - statusX - DS.space.md,
    h = DS.size.controlSm,
})

local autoControl = DS.createToggleChip(query, {
    x=autoX, y=TITLE_CONTROL_Y, w=98, h=DS.size.controlSm,
    label="自动刷新", onClick=function() R.toggleAuto() end,
})

local refreshBtn = DS.createButton(query, {
    x = refreshX,
    y = TITLE_CONTROL_Y,
    w = refreshW,
    h = DS.size.controlSm,
    variant = "primary",
    textStyle = "control",
    label = "刷新",
    icon = "refresh",
    iconSize = 14,
    iconGap = 4,
    fallbackTextW = 24,
    onClick = function() R.request() end,
})

DS.addDivider(bar, "VERTICAL", { x = closeX - DS.space.md, insetTop = 11, insetBottom = 11, color = "borderSubtle" })

DS.createButton(bar, {
    x = closeX,
    y = TITLE_CONTROL_Y,
    w = 24,
    h = DS.size.controlSm,
    variant = "ghost",
    icon = "close",
    iconSize = 11,
    iconOnly = true,
    onClick = function() frame:Hide() end,
})

-- Session-local choices survive dungeon changes and pause in raids.
local filters, roleGroups = {}, {}
local roleChoices = {[2]="none", [3]="has"}
local toolbar = DS.createSurface(body, {
    x=0, y=TITLE_H + QUERY_H, w=BODY_W, h=FILTER_H, bg="bgToolbar",
})
DS.addDivider(toolbar, "HORIZONTAL", { color="borderSubtle" })
local controls = DS.createSurface(toolbar, {x=0, y=0, w=490, h=FILTER_H})
DS.createText(controls, {x=14, y=0, w=62, h=FILTER_H, style="caption", text="队伍筛选", color="textSecondary"})

local function addRoleGroup(x, role, label)
    local icon = controls:CreateTexture(nil, "ARTWORK")
    icon:SetAtlas(DS.media.roleAtlas[role], false)
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", controls, "LEFT", x, 0)
    roleGroups[role] = DS.createSlidingSegments(controls, {
        x=x+24, y=FILTER_CONTROL_Y, width=56, h=DS.size.controlSm, labels={"不限", "无"..label, "有"..label},
        onSelect=function(index)
            local choice = roleChoices[index]
            if filters[role] == choice then filters[role] = nil
            else filters[role] = choice end
            R.draw(true)
        end,
    })
end
addRoleGroup(80, "TANK", "坦克")
addRoleGroup(292, "HEALER", "治疗")
local classes,roles={},{}
function R.resetPlayerFilters()
    for k in pairs(classes) do classes[k]=nil end
    for k in pairs(roles) do roles[k]=nil end
end
local function clearFilters()
    if players then R.resetPlayerFilters() else filters = {} end
    R.draw(true)
end
local resetFilters = DS.createButton(toolbar, {
    x=498, y=FILTER_CONTROL_Y, w=64, h=DS.size.controlSm, label="重置", icon="close", variant="ghost", onClick=clearFilters,
})
local paused = DS.createText(toolbar, {
    x=14, y=0, w=460, h=FILTER_H, style="caption", color="textMuted",
})

local playerBar=DS.createSurface(toolbar,{x=0,y=0,w=BODY_W,h=FILTER_H})
local choices={}
-- Match the team segments, with a separate highlight for each selected value.
local function playerSegments(x,title,keys,group,width)
    local h,inset=DS.size.controlSm,2
    DS.createText(playerBar,{x=x,y=0,w=34,h=FILTER_H,style="caption",text=title,color="textSecondary"})
    local track=DS.createSurface(playerBar,{
        x=x+36,y=FILTER_CONTROL_Y,w=#keys*width+2*inset,h=h,bg="bgInput",border="borderControl",
    })
    for i,key in ipairs(keys) do
        local left=inset+(i-1)*width
        local role=ROLES[key]
        local label=role or classLabel(key)
        local highlight=DS.createSurface(track,{
            x=left,y=inset,w=width,h=h-2*inset,bg="segmentGold",border="segmentRim",
        })
        highlight:EnableMouse(false)
        highlight:SetAlpha(0)
        local button=DS.createButton(track,{
            x=left,y=0,w=width,h=h,label=role or "",fontSize=12,variant="segment",
            padLeft=22,padRight=20,
            onClick=function()
                group[key]=not group[key] or nil
                R.draw(true)
            end,
            onEnter=function(self)
                tip:Begin(self,{minWidth=110})
                tip:AddTitle(label.."  "..self.count:GetText().." 人")
                tip:Finish()
                if not group[key] then
                    highlight:SetSurface("segmentIdle","borderControlHover")
                    DS.fade(highlight,1,DS.motion.segment)
                end
            end,
            onLeave=function(self)
                tip:HideFor(self)
                if not group[key] then DS.fade(highlight,0,DS.motion.segment) end
            end,
        })
        button:SetFrameLevel(highlight:GetFrameLevel()+1)
        local icon=button:CreateTexture(nil,"ARTWORK")
        icon:SetSize(18,18)
        icon:SetPoint("LEFT",4,0)
        playerIcon(icon,key)
        button.count=DS.createText(button,{x=width-20,y=0,w=19,h=h,
            align="CENTER",style="caption",size=10,color="textSecondary"})
        button.group=group
        button.highlight=highlight
        choices[key]=button
    end
end
playerSegments(14,"职业",{"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"},classes,42)
playerSegments(448,"职责",{"TANK","HEALER","DAMAGER"},roles,72)
local hint=DS.createText(playerBar,{x=708,y=0,w=142,h=FILTER_H,style="caption",align="RIGHT",color="textMuted"})
local resetPlayers=DS.createButton(playerBar,{x=860,y=3,w=64,h=24,label="重置",icon="close",variant="ghost",onClick=clearFilters})
local function updateChoices(counts)
    local c,r=0,0
    for key,button in pairs(choices) do
        local selected=button.group[key]
        if selected then
            if ROLES[key] then r=r+1 else c=c+1 end
        end
        button.count:SetText(tostring(counts[key] or 0))
        button:SetState(selected and "active" or "default")
        local highlight=button.highlight
        highlight:SetSurface(selected and "segmentGold" or "segmentIdle",
            selected and "segmentRim" or "borderControlHover")
        DS.fade(highlight,(selected or button._hovered) and 1 or 0,DS.motion.segment)
        DS.setTextColor(button.count,selected and "accentBright" or "textSecondary")
        button:SetAlpha((selected or counts[key]) and 1 or .55)
    end
    local active=c+r>0
    hint:SetText(active and ("已选 "..c.." 职业 · "..r.." 职责") or "多选即时筛选")
    DS.setTextColor(hint,active and "accentBright" or "textMuted")
    resetPlayers:SetControlEnabled(active)
    resetPlayers:SetState(active and "active" or "disabled")
    return active
end

-- Column Header
local head = DS.createSurface(body, {
    x = 0,
    y = TITLE_H + QUERY_H + FILTER_H,
    w = BODY_W,
    h = HEAD_H,
    bg = "bgColHead",
})
DS.addDivider(head, "HORIZONTAL", { color = "borderSubtle" })

local function heading(col, text, align)
    return DS.createText(head, { x = col.x, y = 0, w = col.w, h = HEAD_H, style = "caption",
        color = "textFaint", align = align, text = text })
end
local activityHeader=heading(COLS.activity, "活动")
local sortLabels = {latest="最新发布优先", desc="人数从多到少", asc="人数从少到多"}
local footerSort = {latest="最新发布优先", desc="人数多优先", asc="人数少优先"}
local function showSortHint(button)
    tip:Begin(button, { minWidth = 200 })
    tip:AddTitle("当前排序  " .. sortLabels[R.sortMode])
    tip:AddLine("点击切换为" .. sortLabels[R.nextSort[R.sortMode]], "textSecondary")
    tip:Finish()
end
local sortBtn = DS.createButton(head, {
    x = COLS.number.x - 6,
    y = 2,
    w = COLS.number.w + 12,
    h = HEAD_H - 4,
    variant = "ghost",
    textStyle = "caption",
    align = "LEFT",
    padLeft = 6,
    padRight = 6,
    underline = true,
    label = "人数",
    onEnter = showSortHint,
    onLeave = function(self) tip:HideFor(self) end,
    onClick = function(self)
        R.sortMode = R.nextSort[R.sortMode]
        R.db.sortMode = R.sortMode
        R.draw(true)
        if tip:IsOwned(self) then showSortHint(self) end
    end,
})
sortBtn.up = DS.createIcon(sortBtn, "chevron", {
    size = 7, thickness = 1, point = "LEFT", ox = 32, direction = "up",
})
sortBtn.down = DS.createIcon(sortBtn, "chevron", {
    size = 7, thickness = 1, point = "LEFT", ox = 32, oy = -3, direction = "down", color = "textSecondary",
})
local leaderHeader=heading(COLS.leader, "队长")
local teamHeader = heading(COLS.composition, "团队")
local noteHeader = heading(COLS.note, "说明")
local actionHeader=heading(COLS.action, "联系", "CENTER")
local playerHeaders={
    heading(PLAYER.activity,"活动"),heading(PLAYER.leader,"玩家"),heading(PLAYER.number,"等级","CENTER"),
    heading(PLAYER.composition,"职责"),heading(PLAYER.note,"说明"),heading(PLAYER.action,"操作","CENTER"),
}

-- Listing Viewport & Empty State
local listScroll = DS.createScrollArea(body, {
    x = 0,
    y = LIST_Y,
    w = LIST_W,
    h = LIST_H,
    step = ROW_H,
    trackOffset = 3,
    onScroll = function() tip:Hide() end,
})

local emptyState = DS.createEmptyState(body, {
    x = 0,
    y = LIST_Y,
    w = LIST_W,
    h = LIST_H,
})

-- Footer Bar
local footerBar = DS.createSurface(body, {
    x = 0,
    y = FOOTER_Y,
    w = BODY_W,
    h = FOOTER_H,
    bg = "bgFooter",
})
DS.addDivider(footerBar, "HORIZONTAL", { edge = "TOP", color = "borderSubtle" })

local footerLeft = DS.createText(footerBar, {
    x = 14,
    y = 0,
    w = 540,
    h = FOOTER_H,
    style = "caption",
    size = 11,
    color = "textMuted",
})

local footerRight = DS.createText(footerBar, {
    x = 560,
    y = 0,
    w = BODY_W - 574,
    h = FOOTER_H,
    style = "caption",
    size = 11,
    color = "textFaint",
    align = "RIGHT",
})

local clearEmpty = DS.createButton(emptyState, {
    x=math.floor((LIST_W-134)/2), y=math.floor(LIST_H/2)+32, w=134,
    label="清空职责筛选", onClick=clearFilters,
})
local filteredOut = false
local function updateEmptyState(count)
    clearEmpty:SetShown(filteredOut)
    clearEmpty:SetLabel(players and "清空玩家筛选" or "清空职责筛选")
    if filteredOut and players then
        emptyState:SetMessage("没有符合条件的玩家","试试放宽职业或职责条件")
        emptyState:Show()
        return
    end
    if filteredOut then
        emptyState:SetMessage("没有符合条件的队伍", "试试放宽坦克或治疗条件")
        emptyState:Show()
        return
    end
    if count > 0 then
        emptyState:Hide()
        return
    end
    if not R.selected then
        emptyState:SetMessage("请选择一个活动", "从左上角下拉菜单选择要查找的活动")
    elseif R.searchStart then
        emptyState:SetMessage(players and "正在搜索玩家…" or "正在搜索队伍…", R.selected.name)
    elseif not R.updated then
        emptyState:SetMessage(R.message and R.message ~= "" and R.message or "等待搜索结果", "点击右上角「刷新」重新获取列表")
    else
        emptyState:SetMessage(players and "当前活动暂无玩家" or "当前活动暂无队伍", "可点击右上角刷新，或开启自动刷新持续关注")
    end
    emptyState:Show()
end

local groupWidgets,playerWidgets,display={},{},{}
function R.updateInvites(cooldown)
    if not players then return end
    for _,b in ipairs(playerWidgets) do
        if b.row and cooldown[b.row.leader] and b.invite:IsShown() then paintInvite(b,b.row) end
    end
end
local function draw(reset)
    local y = reset and 0 or listScroll:GetScroll()
    local anchor = display[math.floor(y / ROW_H) + 1]
    local ok, pinned = pcall(R.pin, R.selected, R.rows)
    -- The selected activity controls the entire table, including pinned rows.
    local widgets=players and playerWidgets or groupWidgets
    for _,b in ipairs(players and groupWidgets or playerWidgets) do
        if b.row then paint(b,nil) end
    end
    for _,h in ipairs(playerHeaders) do h:SetShown(players) end
    for _,h in ipairs({activityHeader,leaderHeader,sortBtn,noteHeader,actionHeader}) do h:SetShown(not players) end
    groupsTab:SetState(players and "default" or "active")
    playersTab:SetState(players and "active" or "default")
    playerBar:SetShown(players)
    if not ok or (not players and pinned and pinned.n<=1) then pinned=nil end
    local activity = R.selected or (pinned and pinned.activity)
    local showTeam = not players and (not activity or activity.category == 2)
    local descriptionX = showTeam and COLS.note.x or COLS.composition.x
    teamHeader:SetShown(showTeam)
    positionNote(noteHeader, descriptionX, 0)
    local active = next(filters) ~= nil
    controls:SetShown(showTeam)
    paused:SetShown(not players and not showTeam)
    paused:SetText(active and "已暂停职责筛选，切回地下城后恢复" or "此活动不提供职责筛选")
    resetFilters:SetShown(not players and active)
    for role, group in pairs(roleGroups) do
        local choice = filters[role]
        group:Select(choice == "none" and 2 or choice == "has" and 3 or 1, not showTeam)
    end
    local applied = showTeam and active
    local stats,counts
    if players then
        display,stats,counts=R.players(R.rows,pinned,classes,roles)
        applied=updateChoices(counts)
    else
        display,stats=R.visible(R.rows,pinned,R.sortMode,applied and filters or nil,true)
    end

    local contentH = math.max(LIST_H, #display * ROW_H)
    listScroll:SetContentHeight(contentH)

    for i = 1, math.max(#display, #widgets) do
        if not widgets[i] then
            local b = rowWidget(listScroll.child,players)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
            widgets[i] = b
        end
        paint(widgets[i], display[i], showTeam, descriptionX)
        if not reset and anchor and display[i] and display[i].key == anchor.key then
            y = (i - 1) * ROW_H + y % ROW_H
        end
    end
    listScroll:ScrollTo(y)
    filteredOut = applied and stats.total > 0 and stats.matched == 0
    updateEmptyState(#display)

    selector:SetValue(R.selected and R.selected.name or nil)
    local latest = R.sortMode == "latest"
    sortBtn:SetState(latest and "default" or "active")
    for direction, arrow in pairs({asc=sortBtn.up, desc=sortBtn.down}) do
        arrow:SetPoint("LEFT", sortBtn, "LEFT", 32, latest and (direction=="asc" and 2.25 or -2.25) or 0)
        arrow:SetColor(latest and "textSecondary" or "accentBright")
        arrow:SetShown(latest or R.sortMode == direction)
    end
    autoControl:SetChecked(R.auto)

    local summary = "总共 " .. #display .. " 条"
    if applied and not players then
        summary = "显示 " .. stats.matched .. " / " .. stats.total .. " 条"
        if #display > stats.matched then summary = summary .. "（另置顶 1）" end
        if stats.unknown > 0 then summary = summary .. " · " .. stats.unknown .. " 条职责未知" end
    end
    if players then
        if applied then
            summary="显示 "..stats.matched.." / "..stats.total.." 位玩家"..(#display>stats.matched and "（另置顶 1）" or "")
        else
            summary=R.selected and ("总共 "..#display.." 位玩家 · "..R.selected.name) or "未选择活动"
        end
    end
    footerLeft:SetText(summary)
    footerRight:SetText(players and "最新挂牌优先" or footerSort[R.sortMode])
end
R.draw = draw

local function classifyStatus(msg)
    if not msg or msg == "" then return "info" end
    if msg:find("失败", 1, true) or msg:find("超时", 1, true) or msg:find("受限", 1, true)
        or msg:find("不可用", 1, true) or msg:find("无法", 1, true)
        or msg:find("不匹配", 1, true) or msg:find("未成功", 1, true) then
        return "danger"
    end
    if msg:find("暂缺", 1, true) or msg:find("战斗中", 1, true) or msg:find("请先选择", 1, true) then
        return "warning"
    end
    return "info"
end

function R.status()
    local searching = R.searchStart ~= nil
    local label = "刷新"
    if searching then
        local sec = math.max(0, math.floor(GetTime() - R.searchStart))
        label = sec > 0 and ("搜索中 " .. sec .. "秒") or "搜索中"
    end
    if refreshBtn.caption:GetText() ~= label then refreshBtn:SetLabel(label) end
    refreshBtn:SetState(searching and "busy" or "default")
    statusBadge:SetStatus(R.message, classifyStatus(R.message))
    if #display == 0 then updateEmptyState(0) end
end

-- Dungeon Dropdown Popover
local MENU_W, MENU_MAX_H, CATEGORY_W = 412, 336, 134
local menu = DS.createPopover(body, {
    x = selectX,
    y = TITLE_H + QUERY_H - 2,
    w = MENU_W,
    h = MENU_MAX_H + 8,
})
menu:HookScript("OnShow", function() selector:SetOpen(true) end)
menu:SetScript("OnHide", function() selector:SetOpen(false) end)

local menuScroll = DS.createScrollArea(menu, {
    x = CATEGORY_W,
    y = 4,
    w = MENU_W - CATEGORY_W - 8,
    h = MENU_MAX_H,
    step = 28,
    trackOffset = 2,
})

local menuItems, categoryButtons = {}, {}
local catalog
local noActivities = DS.createText(menu, {
    x=CATEGORY_W, y=38, w=260, h=24, align="CENTER", color="textMuted", text="暂无可选活动",
})
local function acquireItem(idx)
    if not menuItems[idx] then
        menuItems[idx] = DS.createButton(menuScroll.child, {
            x = 0,
            y = 0,
            w = MENU_W - CATEGORY_W - 8,
            h = 28,
            variant = "menuItem",
            textStyle = "control",
            align = "LEFT",
            padLeft = 12,
            padRight = 10,
            accentBar = true,
            accentInset = 4,
            onClick = function(self)
                R.select(self.activity)
            end,
        })
    end
    return menuItems[idx]
end

local function showCategory(category)
    for id, button in pairs(categoryButtons) do
        button:SetState(id == category and "active" or "default")
    end
    local count, scroll = 0, 0
    for _, a in ipairs(catalog) do
        if a.category == category then
            count = count + 1
            local btn = acquireItem(count)
            local selected = R.selected and R.selected.id == a.id
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", 0, -(count-1)*28)
            btn.activity = a
            btn:SetLabel(a.name)
            btn:SetState(selected and "active" or "default")
            btn:Show()
            if selected then scroll = (count-1)*28 end
        end
    end
    for i=count+1,#menuItems do menuItems[i]:Hide() end
    noActivities:SetShown(count == 0)
    local height = math.min(MENU_MAX_H, math.max(#R.categories*32, count*28))
    menuScroll:SetViewportHeight(height)
    menuScroll:SetContentHeight(math.max(height, count*28))
    menuScroll:ScrollTo(scroll)
    menu:SetHeight(height+8)
end

DS.addDivider(menu, "VERTICAL", {x=CATEGORY_W-1, color="borderSubtle"})
for index, category in ipairs(R.categories) do
    categoryButtons[category.id] = DS.createButton(menu, {
        x=4, y=4+(index-1)*32, w=CATEGORY_W-8, h=32, variant="menuItem",
        align="LEFT", accentBar=true, label=category.name,
        onClick=function() showCategory(category.id) end,
    })
end

function R.menu()
    if menu:IsShown() then menu:Hide(); return end
    R.dismiss()
    local ok, items = pcall(R.catalog)
    if not ok or #items == 0 then
        R.message = "活动目录暂不可用"
        R.status()
        return
    end
    catalog = items
    showCategory(R.selected and R.selected.category or items[1].category)
    menu:Show()
end

-- The drawer stays inside the panel. Only the empty background and normal
-- listing surface fade, leaving text, icons and interactive controls opaque.
local drawer = DS.createSurface(body, {
    x=BODY_W-312, y=TITLE_H, w=312, h=BODY_H-TITLE_H,
    bg="bgDropdown", border="borderDropdown",
})
drawer:SetFrameStrata("FULLSCREEN_DIALOG")
drawer:EnableMouse(true)
drawer:EnableMouseWheel(true)
drawer:Hide()
local mini, positionMini
local function positionPanel()
    frame:ClearAllPoints()
    local scale = frame:GetScale()
    frame:SetPoint("CENTER", UIParent, "CENTER", (R.db.x or 0)/scale, (R.db.y or 0)/scale)
end

local function buildSettings()
    local db = R.db
    local function label(y, value, title)
        return DS.createText(drawer, {
            x=16, y=y, w=280, h=22, text=value,
            style=title and "title" or "control", color=title and "accent" or "textSecondary",
        })
    end
    local function toggle(y, text, key, default, apply)
        if db[key] == nil then db[key] = default end
        local chip
        chip = DS.createToggleChip(drawer, {
            x=16, y=y, w=280, h=26, label=text,
            onClick=function()
                db[key] = not db[key]
                chip:SetChecked(db[key])
                if apply then apply(db[key]) end
            end,
        })
        chip:SetChecked(db[key])
        if apply then apply(db[key]) end
    end
    label(10, "设置", true)
    DS.createButton(drawer, {
        x=272, y=8, w=24, h=24, variant="ghost", icon="close", iconOnly=true,
        onClick=function() drawer:Hide() end,
    })
    toggle(46, "显示小地图按钮", "showMinimap", true, function(show)
        -- Minimap collectors hook Show/Hide to track the addon's visibility preference.
        if show then mini:Show() else mini:Hide() end
    end)
    toggle(80, "锁定窗口位置", "locked", false)
    DS.createButton(drawer, {
        x=16, y=114, w=280, h=26, label="重置界面位置",
        onClick=function()
            db.x, db.y, db.angle = nil, nil, 2.5
            positionPanel()
            positionMini()
        end,
    })
    label(154, "自动刷新间隔")
    local intervals = {}
    local function syncInterval()
        for seconds, button in pairs(intervals) do
            button:SetState(db.delay == seconds and "active" or "default")
        end
    end
    for i, seconds in ipairs({15, 30, 60}) do
        intervals[seconds] = DS.createButton(drawer, {
            x=16+(i-1)*96, y=182, w=88, h=26, variant="ghost", underline=true,
            label=seconds.." 秒", onClick=function()
                R.changeDelay(seconds)
                syncInterval()
            end,
        })
    end
    syncInterval()

    local function slider(y, title, key, low, high, default, apply)
        local caption = label(y, title)
        local control = CreateFrame("Slider", nil, drawer)
        control:SetPoint("TOPLEFT", 16, -y-24)
        control:SetSize(280, 20)
        control:SetOrientation("HORIZONTAL")
        control:SetMinMaxValues(low, high)
        control:SetValueStep(1)
        control:SetObeyStepOnDrag(true)
        local track = control:CreateTexture(nil, "BACKGROUND")
        track:SetPoint("CENTER")
        track:SetSize(280, 3)
        DS.setFill(track, "borderControlHover")
        local thumb = control:CreateTexture(nil, "ARTWORK")
        thumb:SetSize(10, 16)
        DS.setFill(thumb, "accent")
        control:SetThumbTexture(thumb)
        local function update(_, value)
            db[key] = math.floor(value+0.5)
            caption:SetText(title.."    "..db[key].."%")
            apply(db[key]/100)
        end
        local value = math.min(high, math.max(low, tonumber(db[key]) or default))
        control:SetValue(value)
        update(control, value)
        control:SetScript("OnValueChanged", update)
        DS.createButton(drawer, {
            x=236, y=y, w=60, h=22, label="默认", variant="ghost",
            onClick=function() control:SetValue(default) end,
        })
    end
    slider(224, "窗口缩放", "scale", 75, 125, 100, function(value)
        frame:SetScale(value)
        positionPanel()
    end)
    slider(280, "背景透明度", "transparency", 0, 80, 2, function(value)
        local r, g, b = DS.rgba("bgFrame")
        body.bg:SetColorTexture(r, g, b, 1-value)
    end)

    label(346, "关于", true)
    local logo = DS.createSurface(drawer, {x=16, y=380, w=36, h=36})
    DS.createLogo(logo, 32)
    local version = C_AddOns and C_AddOns.GetAddOnMetadata("RallyCall", "Version") or ""
    DS.createText(drawer, {x=62, y=376, w=236, h=22, text="集结号  "..version, color="textPrimary"})
    DS.createText(drawer, {x=62, y=398, w=236, h=22, text="人齐了，出发！  ·  SoaringLabs", color="accent"})
    label(432, "开源  github.com/SoaringLabs/RallyCall")
    label(456, "反馈  请在 GitHub Issues 提交问题")
    label(490, "输入 /rally 打开或关闭集结号")
    label(514, "快捷键  游戏设置 → 按键绑定 → 集结号")
end

local settingsButton
drawer:SetScript("OnHide", function() settingsButton:SetState("default") end)
settingsButton = DS.createButton(bar, {
    x=closeX-46, y=TITLE_CONTROL_Y, w=30, h=DS.size.controlSm,
    variant="ghost", icon="gear", iconSize=17, iconOnly=true,
    onEnter=function(self)
        tip:Begin(self, {minWidth=80})
        tip:AddTitle("设置")
        tip:Finish()
    end,
    onLeave=function(self) tip:HideFor(self) end,
    onClick=function()
        if drawer:IsShown() then drawer:Hide(); return end
        R.dismiss()
        settingsButton:SetState("active")
        drawer:Show()
        DS.appear(drawer, "menu", function(remaining)
            drawer:SetPoint("TOPLEFT", body, "TOPLEFT", BODY_W-312+18*remaining, -TITLE_H)
        end)
    end,
})
frame:RegisterEvent("GLOBAL_MOUSE_DOWN")
frame:SetScript("OnEvent", function()
    if not frame:IsShown() then return end
    if menu:IsShown() and not menu:IsMouseOver() and not selector:IsMouseOver() then menu:Hide() end
    if drawer:IsShown() and not drawer:IsMouseOver() and not settingsButton:IsMouseOver() then drawer:Hide() end
end)

function R.dismiss()
    drawer:Hide()
    menu:Hide()
    tip:Hide()
end

function R.initPanel()
    mini = DS.createMinimapButton({
        name = "RallyCallMinimap",
    })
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
        tip:AddTitle("集结号 · RallyCall", "accentBright")
        tip:AddLine("点击找队伍，拖动调整位置", "textSecondary", { style = "caption", wrap = true, padTop = 2 })
        tip:Finish()
    end)
    mini:SetScript("OnLeave", function()
        mini:SetHovered(false)
        tip:HideFor(mini)
    end)
    buildSettings()
    table.insert(UISpecialFrames, "RallyCallPanel")
end
