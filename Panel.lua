local _, R = ...
local DS = R.DS

local PANEL_W = 940
local ROW_H = DS.size.rowHeight
local TITLE_H, HEAD_H, LIST_H, FOOTER_H = 38, 28, 9 * ROW_H, 34
local FILTER_H = 32
local PANEL_H = TITLE_H + FILTER_H + HEAD_H + LIST_H + FOOTER_H + 2
local BODY_W, BODY_H = PANEL_W - 2, PANEL_H - 2
local LIST_Y = TITLE_H + FILTER_H + HEAD_H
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

    addRoster(row)

    local hasFooter = #row.names > 1 or R.contacted(row)
    if hasFooter then
        tip:AddDivider(6, 6)
    end
    if #row.names > 1 then
        tip:AddLine("报名活动：" .. table.concat(row.names, "、"), "accentDim", { style = "caption", wrap = true, spacing = 2 })
    end
    if R.contacted(row) then
        tip:AddLine("已联系过该队长", "success", { style = "caption" })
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

local function rowWidget(parent)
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
        x = COLS.activity.x,
        y = 0,
        w = COLS.activity.w,
        h = ROW_H,
        wrap = true, maxLines = 2,
        style = "meta",
        color = "textSecondary",
    })
    if b.activity.SetNonSpaceWrap then b.activity:SetNonSpaceWrap(true) end
    b.pinnedTag = DS.createText(b, {
        x = COLS.activity.x,
        y = 31,
        w = COLS.activity.w,
        h = 15,
        style = "micro",
        color = "accent",
        text = "当前队伍",
    })
    b.pinnedTag:Hide()

    b.note = DS.createText(b, {
        x = COLS.note.x,
        y = 4,
        w = COLS.note.w,
        h = ROW_H - 8,
        style = "body",
        color = "textPrimary",
        wrap = true,
        maxLines = 2,
        spacing = 3,
        valign = "MIDDLE",
    })

    b.number = DS.createText(b, {
        x = COLS.number.x, y = 0, w = COLS.number.w, h = ROW_H,
        style = "partySize",
    })

    b.statusTag = DS.createText(b, {
        x = actionX + 23, y = 0, w = COLS.action.w - 23, h = ROW_H,
        style = "caption", color = "delistedStatus", text = "已下架",
    })

    b.composition = DS.createRoleCounts(b, {
        x = COLS.composition.x, y = 0, w = COLS.composition.w, h = ROW_H,
    })

    b.leader = DS.createText(b, {
        x = COLS.leader.x,
        y = 0,
        w = COLS.leader.w,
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
        b.action:SetParentHovered(hovered, alpha > 0)
    end
    b.syncVisual = syncVisual

    b.action = DS.createButton(b, {
        x = COLS.action.x,
        y = math.floor((ROW_H - DS.size.controlSm) / 2),
        w = COLS.action.w,
        h = DS.size.controlSm,
        variant = "rowAction",
        textStyle = "caption",
        label = "密语",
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
            if self.target == row and row then R.tell(row) end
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

    b.mask = DS.createSurface(b, { bg = "dimMask" })
    b.mask:SetPoint("TOPLEFT", 3, 0)
    -- Dim the entire background, keeping the whisper control independently legible.
    b.mask:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    b.mask:SetFrameLevel(b.composition:GetFrameLevel() + 1)
    b.action:SetFrameLevel(b.mask:GetFrameLevel() + 1)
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
    b.activity:ClearAllPoints()
    if current then
        b.activity:SetPoint("TOPLEFT", COLS.activity.x, -1)
        b.activity:SetSize(COLS.activity.w, 30)
        b.pinnedTag:Show()
    else
        b.activity:SetPoint("TOPLEFT", COLS.activity.x, 0)
        b.activity:SetSize(COLS.activity.w, ROW_H)
        b.pinnedTag:Hide()
    end

    -- Preserve intact native protected comment tokens without wrapping markup.
    positionNote(b.note, descriptionX, DS.space.xs)
    b.note:SetText(row.comment ~= "" and row.comment or DS.colorize("无招募说明", muted and "delistedText" or "textFaint"))
    local cap = row.activity.max
    DS.setTextColor(b.note, muted and "delistedText" or "textPrimary")
    DS.setTextColor(b.number, muted and "delistedText" or "countText")
    if muted and not b.statusIcon then
        b.statusIcon = DS.createIcon(b, "delisted", {
            x = actionX + 5, y = (ROW_H - 14) / 2, size = 14, color = "delistedStatus",
        })
    end
    if b.statusIcon then b.statusIcon:SetShown(muted) end
    b.statusTag:SetShown(muted)
    b.action:SetShown(not muted)
    if muted then b._btnHover = false end
    b.number:SetText(cap and (row.n .. "/" .. cap) or (row.n .. "人"))
    b.composition:SetCounts(showTeam and not row.activity.raid and row.roles, muted)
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
DS.addFill(frame, "bgFrame")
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
    frame:StartMoving()
end)
bar:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    local x, y = frame:GetCenter()
    R.db.x, R.db.y = x - UIParent:GetWidth() / 2, y - UIParent:GetHeight() / 2
end)

local emblem = DS.createSurface(bar, {
    x = DS.space.lg,
    y = 9,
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
local refreshW = 100 -- room for 搜索中 29秒 without moving adjacent controls
local refreshX = closeX - 2 * DS.space.md - refreshW
local autoX = refreshX - DS.space.md - 98 - 56
local selectX, selectW = 102, 222
local selector = DS.createSelectTrigger(bar, {
    x = selectX, y = 5, w = selectW, h = DS.size.controlMd,
    placeholder = "选择副本",
    onClick = function() R.menu() end,
    onClear = function() R.select(nil) end,
})
local statusX = selectX + selectW + DS.space.lg
local statusBadge = DS.createStatusBadge(bar, {
    x = statusX,
    y = 7,
    w = autoX - statusX - DS.space.md,
    h = DS.size.controlSm,
})

local autoControl = DS.createSegmentedControl(bar, {
    x = autoX,
    y = 7,
    leftW = 98,
    rightW = 56,
    h = DS.size.controlSm,
    leftLabel = "自动刷新",
    rightLabel = "15 秒",
    onLeftClick = function() R.toggleAuto() end,
    onRightClick = function() R.changeDelay() end,
})

local refreshBtn = DS.createButton(bar, {
    x = refreshX,
    y = 7,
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
    y = 7,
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
    x=0, y=TITLE_H, w=BODY_W, h=FILTER_H, bg="bgToolbar",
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
        x=x+24, y=4, width=56, h=DS.size.controlSm, labels={"不限", "无"..label, "有"..label},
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
local function clearFilters()
    filters = {}
    R.draw(true)
end
local resetFilters = DS.createButton(toolbar, {
    x=498, y=4, w=64, h=24, label="重置", icon="close", variant="ghost", onClick=clearFilters,
})
local paused = DS.createText(toolbar, {
    x=14, y=0, w=460, h=FILTER_H, style="caption", color="textMuted",
})

-- Column Header
local head = DS.createSurface(body, {
    x = 0,
    y = TITLE_H + FILTER_H,
    w = BODY_W,
    h = HEAD_H,
    bg = "bgColHead",
})
DS.addDivider(head, "HORIZONTAL", { color = "borderSubtle" })

local function heading(col, text, align)
    return DS.createText(head, { x = col.x, y = 0, w = col.w, h = HEAD_H, style = "caption",
        color = "textFaint", align = align, text = text })
end
heading(COLS.activity, "副本")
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
heading(COLS.leader, "队长")
local teamHeader = heading(COLS.composition, "团队")
local noteHeader = heading(COLS.note, "说明")
heading(COLS.action, "联系", "CENTER")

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
        emptyState:SetMessage("请选择一个副本", "从左上角下拉菜单选择地下城或团队副本")
    elseif R.searchStart then
        emptyState:SetMessage("正在搜索队伍…", R.selected.name)
    elseif not R.updated then
        emptyState:SetMessage(R.message and R.message ~= "" and R.message or "等待搜索结果", "点击右上角「刷新」重新获取列表")
    else
        emptyState:SetMessage("当前副本暂无队伍", "可点击右上角刷新，或开启自动刷新持续关注")
    end
    emptyState:Show()
end

local widgets, display = {}, {}
local function draw(reset)
    local y = reset and 0 or listScroll:GetScroll()
    local anchor = display[math.floor(y / ROW_H) + 1]
    local ok, pinned = pcall(R.pin, R.selected, R.rows)
    -- The selected activity controls the entire table, including pinned rows.
    local activity = R.selected or (ok and pinned and pinned.activity)
    local showTeam = not (activity and activity.raid)
    local descriptionX = showTeam and COLS.note.x or COLS.composition.x
    teamHeader:SetShown(showTeam)
    positionNote(noteHeader, descriptionX, 0)
    local active = next(filters) ~= nil
    controls:SetShown(showTeam)
    paused:SetShown(not showTeam)
    paused:SetText(active and "团本已暂停职责筛选，切回地下城后恢复" or "团队副本不提供职责筛选")
    resetFilters:SetShown(active)
    for role, group in pairs(roleGroups) do
        local choice = filters[role]
        group:Select(choice == "none" and 2 or choice == "has" and 3 or 1, not showTeam)
    end
    local applied = showTeam and active
    local stats
    display, stats = R.visible(R.rows, ok and pinned or nil, R.sortMode, applied and filters or nil)

    local contentH = math.max(LIST_H, #display * ROW_H)
    listScroll:SetContentHeight(contentH)

    for i = 1, math.max(#display, #widgets) do
        if not widgets[i] then
            local b = rowWidget(listScroll.child)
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
    autoControl:SetActive(R.auto)
    autoControl:SetRightLabel(R.db.delay .. " 秒")

    local summary = "总共 " .. #display .. " 条"
    if applied then
        summary = "显示 " .. stats.matched .. " / " .. stats.total .. " 条"
        if #display > stats.matched then summary = summary .. "（另置顶 1）" end
        if stats.unknown > 0 then summary = summary .. " · " .. stats.unknown .. " 条职责未知" end
    end
    footerLeft:SetText(summary)
    footerRight:SetText(footerSort[R.sortMode])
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
local MENU_W, MENU_MAX_H = 252, 340
local menu = DS.createPopover(body, {
    x = selectX,
    y = TITLE_H - 2,
    w = MENU_W,
    h = MENU_MAX_H + 8,
})
menu:HookScript("OnShow", function() selector:SetOpen(true) end)
menu:SetScript("OnHide", function() selector:SetOpen(false) end)

local menuScroll = DS.createScrollArea(menu, {
    x = 1,
    y = 4,
    w = MENU_W - 8,
    h = MENU_MAX_H,
    step = 28,
    trackOffset = 2,
})

local menuItems, menuHeaders = {}, {}
local function acquireHeader(idx)
    if not menuHeaders[idx] then
        local h = CreateFrame("Frame", nil, menuScroll.child)
        h:SetSize(MENU_W - 8, 24)
        h.rule = DS.addDivider(h, "HORIZONTAL", { edge = "TOP", insetLeft = 10, insetRight = 10, color = "borderSubtle" })
        h.label = DS.createText(h, {
            x = DS.space.lg,
            y = 2,
            w = MENU_W - 28,
            h = 22,
            style = "caption",
                color = "accentDim",
        })
        menuHeaders[idx] = h
    end
    return menuHeaders[idx]
end

local function acquireItem(idx)
    if not menuItems[idx] then
        menuItems[idx] = DS.createButton(menuScroll.child, {
            x = 0,
            y = 0,
            w = MENU_W - 8,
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

function R.menu()
    if menu:IsShown() then
        menu:Hide()
        return
    end
    tip:Hide()
    local ok, items = pcall(R.catalog)
    if not ok or #items == 0 then
        R.message = "副本目录暂不可用"
        R.status()
        return
    end
    for _, h in ipairs(menuHeaders) do h:Hide() end
    for _, b in ipairs(menuItems) do b:Hide() end

    local yOffset, hIdx, iIdx, cat = 0, 0, 0, nil
    local selectedId = R.selected and R.selected.id
    for _, a in ipairs(items) do
        if cat ~= a.category then
            cat = a.category
            hIdx = hIdx + 1
            local header = acquireHeader(hIdx)
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT", 0, -yOffset)
            header.rule:SetShown(hIdx > 1)
            header.label:SetText(a.raid and "团队副本" or "地下城")
            header:Show()
            yOffset = yOffset + 24
        end
        iIdx = iIdx + 1
        local btn = acquireItem(iIdx)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", 0, -yOffset)
        btn.activity = a
        btn:SetLabel(a.name)
        btn:SetState(selectedId == a.id and "active" or "default")
        btn:Show()
        yOffset = yOffset + 28
    end

    local visibleH = math.min(MENU_MAX_H, yOffset)
    menuScroll:SetViewportHeight(visibleH)
    menuScroll:SetContentHeight(yOffset)
    menuScroll:ScrollTo(0)
    menu:SetHeight(visibleH + 8)
    menu:Show()
end

function R.dismiss()
    menu:Hide()
    tip:Hide()
end

function R.initPanel()
    frame:SetPoint("CENTER", UIParent, "CENTER", R.db.x or 0, R.db.y or 0)
    local mini = DS.createMinimapButton({
        name = "RallyCallMinimap",
    })
    local function position()
        local r = Minimap:GetWidth() / 2 + 4
        mini:ClearAllPoints()
        mini:SetPoint("CENTER", Minimap, "CENTER", r * math.cos(R.db.angle), r * math.sin(R.db.angle))
    end
    position()
    mini:RegisterForDrag("LeftButton")
    mini:SetScript("OnDragStart", function()
        tip:HideFor(mini)
        mini:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local cx, cy = Minimap:GetCenter()
            local scale = Minimap:GetEffectiveScale()
            R.db.angle = math.atan2(y / scale - cy, x / scale - cx)
            position()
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
    table.insert(UISpecialFrames, "RallyCallPanel")
end
