local _, R = ...

local DS = {}
R.DS = DS

-- Inherit HIGH from the panel. Leave room for nested rows, masks and
-- action buttons below each overlay without competing with system dialogs.
function DS.raiseOverlay(frame)
    frame:SetFrameLevel(frame:GetParent():GetFrameLevel() + 20)
end

local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\ARKai_T.ttf"

local function parseColor(hex, alpha)
    return {
        tonumber(hex:sub(1, 2), 16) / 255,
        tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255,
        alpha or 1,
        hex = hex,
    }
end

-- Design Tokens: Warm Charcoal & Antique Bronze palette
DS.color = {
    -- Surfaces
    bgFrame         = parseColor("181715", 0.98),
    bgTitlebar      = parseColor("211f1b", 1.00),
    bgToolbar       = parseColor("1c1a17", 1.00),
    bgColHead       = parseColor("141311", 1.00),
    bgFooter        = parseColor("151412", 1.00),
    bgInput         = parseColor("12110f", 1.00),
    bgDropdown      = parseColor("1c1a17", 0.99),
    bgTooltip       = parseColor("191714", 0.98),
    bgControl       = parseColor("24211c", 1.00),
    bgControlHover  = parseColor("2e2922", 1.00),
    bgControlActive = parseColor("332b1f", 1.00),
    bgControlSubtle = parseColor("171512", 1.00),
    segmentIdle     = parseColor("3b352d"),
    segmentGold     = parseColor("574225"),
    segmentRim      = parseColor("9d7946"),
    bgShadow        = parseColor("080706", 0.55),
    bgEmblem        = parseColor("14120f", 1.00),
    transparent     = parseColor("000000", 0.00),

    -- Borders & hairlines (restrained bronze/charcoal framing)
    borderFrame        = parseColor("3b342a", 0.86),
    borderCorner       = parseColor("c8a86b", 0.28),
    borderSubtle       = parseColor("2b2721", 0.74),
    borderRow          = parseColor("24211c", 0.58),
    borderRowPinned    = parseColor("5a4b33", 0.48),
    borderControl      = parseColor("342e26", 0.82),
    borderControlHover = parseColor("786445", 0.84),
    borderFocus        = parseColor("c8a86b", 0.72),
    borderDropdown     = parseColor("433a2d", 0.90),
    borderTooltip      = parseColor("443b2e", 0.88),
    tooltipRule        = parseColor("332d25", 0.72),

    -- Accent & semantic states
    accent        = parseColor("c8a86b", 1.00),
    accentBright  = parseColor("ead4a4", 1.00),
    accentDim     = parseColor("927b52", 1.00),
    accentSoft    = parseColor("c8a86b", 0.14),
    accentTint    = parseColor("c8a86b", 0.08),
    accentBorder  = parseColor("c8a86b", 0.44),
    pinBg         = parseColor("c8a86b", 0.06),
    pinBgChecked  = parseColor("c8a86b", 0.10),
    pinBgHover    = parseColor("c8a86b", 0.22),
    pinBorder     = parseColor("927b52", 0.36),
    pinBorderRow  = parseColor("c8a86b", 0.50),
    pinIcon       = parseColor("b8965d", 1.00),

    raidDefeated  = parseColor("e83c37", 1.00),
    raidAvailable = parseColor("3edc47", 1.00),
    success       = parseColor("7bb88e", 1.00),
    successBright = parseColor("9ad4ac", 1.00),
    successBg     = parseColor("7bb88e", 0.11),
    successHover  = parseColor("7bb88e", 0.17),
    successBorder = parseColor("7bb88e", 0.40),

    warning       = parseColor("d8a062", 1.00),
    danger        = parseColor("d1776e", 1.00),
    dangerBright  = parseColor("e4958d", 1.00),
    dangerSoft    = parseColor("d1776e", 0.12),

    -- Row states
    rowDelisted = parseColor("161616", 1),
    delistedText = parseColor("898989", 1),
    delistedStatus = parseColor("a9a8a6", 1),
    dimMask = parseColor("080706", 1),
    rowBg          = parseColor("181715", 0),
    rowHover       = parseColor("23201b", 1.00),
    rowPinned      = parseColor("252017", 1.00),
    rowPinnedHover = parseColor("2e271c", 1.00),
    rowFresh       = parseColor("222019", 1.00),
    rowFreshHover  = parseColor("2b271e", 1.00),
    rowAccentHover  = parseColor("c8a86b", 0.50),
    rowAccentPinned = parseColor("c8a86b", 0.95),
    rowAccentFresh  = parseColor("c8a86b", 0.72),

    -- Typography
    textPrimary   = parseColor("ece7de", 1.00),
    textSecondary = parseColor("cac2b5", 1.00),
    textMuted     = parseColor("948d81", 1.00),
    textFaint     = parseColor("666056", 1.00),
    textDisabled  = parseColor("585249", 1.00),

    countText = parseColor("fffaf0", 1.00),

    -- Scrollbar
    scrollTrack      = parseColor("141311", 0.55),
    scrollThumb      = parseColor("7d6b4f", 0.58),
    scrollThumbHover = parseColor("ab9266", 0.84),

    -- Ghost hover wash
    ghostHover       = parseColor("f0e4cc", 0.055),
    ghostBorderHover = parseColor("f0e4cc", 0.12),
}

DS.type = {
    partySize = { size = 15, color = "countText" },
    roleCount = { size = 14, color = "countText" },
    title   = { size = 14, color = "textPrimary" },
    body    = { size = 13, color = "textPrimary" },
    control = { size = 12, color = "textPrimary" },
    meta    = { size = 12, color = "textSecondary" },
    caption = { size = 11, color = "textMuted" },
    micro   = { size = 10, color = "accent" },
}

DS.space = {
    xs = 4,
    sm = 6,
    md = 8,
    lg = 12,
    xl = 16,
}

DS.size = {
    roleIcon = 21,
    detailIcon = 18,
    detailRow = 21,
    levelRange = 64,
    roleSlot = 49,
    roleGap = 4,
    controlSm = 24,
    controlMd = 28,
    rowHeight = 40,
    scrollW   = 4,
    border    = 1,
}

-- Camelot RoleCountLargeNoScriptsTemplate
DS.media = {
    logo = "Interface\\AddOns\\RallyCall\\RallyCall.tga",
    refresh = "Interface\\AddOns\\RallyCall\\Refresh.tga",
    usersThree = "Interface\\AddOns\\RallyCall\\UsersThree.tga",
    gearSix = "Interface\\AddOns\\RallyCall\\GearSix.tga",
    xRegular = "Interface\\AddOns\\RallyCall\\XRegular.tga",
    plus = "Interface\\AddOns\\RallyCall\\PlusRegular.tga",
    user = "Interface\\AddOns\\RallyCall\\User.tga",
    roleAtlas = {
        TANK    = "groupfinder-icon-role-large-tank",
        HEALER  = "groupfinder-icon-role-large-heal",
        DAMAGER = "groupfinder-icon-role-large-dps",
    },
}

function DS.resolveColor(token)
    if type(token) == "table" then return token end
    return DS.color[token] or DS.color.textPrimary
end

function DS.rgba(token)
    local c = DS.resolveColor(token)
    return c[1], c[2], c[3], c[4]
end

function DS.hex(token)
    return DS.resolveColor(token).hex
end

function DS.colorize(text, token)
    return "|cff" .. DS.hex(token) .. (text or "") .. "|r"
end

function DS.classHex(classFilename)
    local c = classFilename and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFilename]
    if c and c.colorStr then return c.colorStr:sub(-6) end
    return DS.hex("textPrimary")
end

function DS.classRGB(classFilename)
    local hex = DS.classHex(classFilename)
    return tonumber(hex:sub(1, 2), 16) / 255,
        tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255
end

function DS.setFill(tex, token)
    tex:SetColorTexture(DS.rgba(token))
end

function DS.setTextColor(fs, token)
    local r, g, b = DS.rgba(token)
    fs:SetTextColor(r, g, b)
end

-- A single driver runs only while transitions are active. Reversals start
-- at the current opacity, and recycled rows can snap to their new state.
DS.motion = { segment=0.18, panel=0.12, menu=0.14, tooltip=0.09, control=0.08, row=0.14, refreshTurn=1.1, refreshStop=0.36 }
local transitions, driver = {}, nil
local function tick(self, dt)
    local finished
    for target, t in pairs(transitions) do
        t.elapsed = t.elapsed + dt
        local remaining = math.max(0, 1 - t.elapsed / t.duration)
        target:SetAlpha(t.goal + (t.start - t.goal) * remaining * remaining)
        if t.position then t.position(remaining * remaining) end
        if remaining == 0 then
            transitions[target] = nil
            if t.hide then
                finished = finished or {}
                finished[#finished+1] = target
            end
        end
    end
    -- OnHide handlers can add or cancel other transitions.
    if finished then
        for _, target in ipairs(finished) do
            if not transitions[target] and target:GetAlpha()==0 then target:Hide() end
        end
    end
    if not next(transitions) then self:Hide() end
end

function DS.fade(target, goal, duration)
    local current = transitions[target]
    if not duration or duration <= 0 then
        transitions[target] = nil
        target:SetAlpha(goal)
        return
    end
    if current and current.goal == goal then return end
    local start = target:GetAlpha()
    if start == goal then transitions[target] = nil; return end
    if not driver then
        driver = CreateFrame("Frame")
        driver:SetScript("OnUpdate", tick)
    end
    transitions[target] = {start=start, goal=goal, elapsed=0, duration=duration}
    driver:Show()
end

function DS.appear(target, kind, position)
    DS.fade(target, kind == "control" and 0.55 or 0)
    DS.fade(target, 1, DS.motion[kind])
    if position then
        position(1)
        transitions[target].position = position
    end
end

-- Replacing this fade (for example by reopening) also cancels the pending hide.
function DS.disappear(target, kind, position)
    local alpha = target:GetAlpha()
    if alpha <= 0 then target:Hide(); return end
    DS.fade(target, 0, DS.motion[kind] * alpha)
    local t = transitions[target]
    t.hide = true
    if position then
        t.position = function(rem) position(1 - alpha * rem) end
    end
end

-- Both modal dialogs reverse from the current opacity on rapid toggles.
function DS.transitionDialog(shade, dialog, start, goal, onClosed)
    local function position(alpha)
        shade:SetAlpha(alpha)
        dialog:SetPoint("CENTER", shade, "CENTER", 0, -6 * (1 - alpha))
    end
    local elapsed = 0
    local duration = DS.motion.panel * math.abs(goal - start)
    local function step(self, dt)
        elapsed = elapsed + dt
        local left = duration > 0 and math.max(0, 1 - elapsed / duration) or 0
        position(goal + (start - goal) * left * left)
        if left == 0 then
            self:SetScript("OnUpdate", nil)
            if goal == 0 then onClosed() end
        end
    end
    shade:SetScript("OnUpdate", step)
    step(shade, 0)
    if goal == 1 then shade:Show() end
end

-- Surface & framing primitives
function DS.addFill(parent, token, layer, sublevel)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
    t:SetAllPoints()
    DS.setFill(t, token or "transparent")
    return t
end

function DS.addBorder(parent, token, thickness, layer)
    local size = thickness or DS.size.border
    local drawLayer = layer or "BORDER"
    local edges = {}
    local function edge()
        local t = parent:CreateTexture(nil, drawLayer)
        DS.setFill(t, token or "borderSubtle")
        return t
    end
    edges.top = edge()
    edges.top:SetPoint("TOPLEFT", 0, 0)
    edges.top:SetPoint("TOPRIGHT", 0, 0)
    edges.top:SetHeight(size)

    edges.bottom = edge()
    edges.bottom:SetPoint("BOTTOMLEFT", 0, 0)
    edges.bottom:SetPoint("BOTTOMRIGHT", 0, 0)
    edges.bottom:SetHeight(size)

    edges.left = edge()
    edges.left:SetPoint("TOPLEFT", 0, -size)
    edges.left:SetPoint("BOTTOMLEFT", 0, size)
    edges.left:SetWidth(size)

    edges.right = edge()
    edges.right:SetPoint("TOPRIGHT", 0, -size)
    edges.right:SetPoint("BOTTOMRIGHT", 0, size)
    edges.right:SetWidth(size)

    function edges:SetColor(nextToken)
        for _, side in ipairs({ self.top, self.bottom, self.left, self.right }) do
            DS.setFill(side, nextToken)
        end
    end
    function edges:SetShown(visible)
        for _, side in ipairs({ self.top, self.bottom, self.left, self.right }) do
            side:SetShown(visible)
        end
    end
    return edges
end

function DS.addCornerTicks(parent, token, length)
    local len = length or 4
    local color = token or "borderCorner"
    local function seg()
        local t = parent:CreateTexture(nil, "OVERLAY")
        DS.setFill(t, color)
        return t
    end
    local specs = {
        { "TOPLEFT", len, 1 }, { "TOPLEFT", 1, len },
        { "TOPRIGHT", len, 1 }, { "TOPRIGHT", 1, len },
        { "BOTTOMLEFT", len, 1 }, { "BOTTOMLEFT", 1, len },
        { "BOTTOMRIGHT", len, 1 }, { "BOTTOMRIGHT", 1, len },
    }
    for _, s in ipairs(specs) do
        local t = seg()
        t:SetPoint(s[1], 0, 0)
        t:SetSize(s[2], s[3])
    end
end

function DS.addDivider(parent, orientation, opts)
    opts = opts or {}
    local t = parent:CreateTexture(nil, opts.layer or "BORDER")
    DS.setFill(t, opts.color or "borderSubtle")
    if orientation == "VERTICAL" then
        t:SetWidth(opts.thickness or 1)
        if opts.x then
            t:SetPoint("TOPLEFT", opts.x, -(opts.insetTop or 0))
            t:SetPoint("BOTTOMLEFT", opts.x, opts.insetBottom or 0)
        else
            t:SetPoint("TOP", 0, -(opts.insetTop or 0))
            t:SetPoint("BOTTOM", 0, opts.insetBottom or 0)
        end
    else
        t:SetHeight(opts.thickness or 1)
        if opts.edge == "TOP" then
            t:SetPoint("TOPLEFT", opts.insetLeft or 0, 0)
            t:SetPoint("TOPRIGHT", -(opts.insetRight or 0), 0)
        elseif opts.y then
            t:SetPoint("TOPLEFT", opts.insetLeft or 0, -opts.y)
            t:SetPoint("TOPRIGHT", -(opts.insetRight or 0), -opts.y)
        else
            t:SetPoint("BOTTOMLEFT", opts.insetLeft or 0, 0)
            t:SetPoint("BOTTOMRIGHT", -(opts.insetRight or 0), 0)
        end
    end
    return t
end

function DS.addAccentBar(parent, width, insetY)
    local bar = parent:CreateTexture(nil, "ARTWORK")
    local pad = insetY or 0
    bar:SetPoint("TOPLEFT", 0, -pad)
    bar:SetPoint("BOTTOMLEFT", 0, pad)
    bar:SetWidth(width or 2)
    bar:Hide()
    function bar:SetAccent(token)
        if token then
            DS.setFill(self, token)
            self:Show()
        else
            self:Hide()
        end
    end
    return bar
end

function DS.createSurface(parent, opts)
    opts = opts or {}
    local f = CreateFrame(opts.kind or "Frame", opts.name, parent)
    if opts.x ~= nil or opts.y ~= nil then
        f:SetPoint("TOPLEFT", opts.x or 0, -(opts.y or 0))
    end
    if opts.w and opts.h then
        f:SetSize(opts.w, opts.h)
    end
    if opts.bg then
        f.bg = DS.addFill(f, opts.bg)
    end
    if opts.border then
        f.border = DS.addBorder(f, opts.border, opts.borderSize)
    end
    if opts.corners then
        DS.addCornerTicks(f, opts.cornerColor, opts.cornerLen)
    end
    function f:SetSurface(bgToken, borderToken)
        if self.bg and bgToken then DS.setFill(self.bg, bgToken) end
        if self.border and borderToken then self.border:SetColor(borderToken) end
    end
    return f
end

-- Typography primitive
function DS.createText(parent, opts)
    opts = opts or {}
    local preset = DS.type[opts.style or "control"] or DS.type.control
    local fs = parent:CreateFontString(nil, opts.layer or "OVERLAY", "GameFontHighlight")
    if opts.x ~= nil or opts.y ~= nil then
        fs:SetPoint("TOPLEFT", opts.x or 0, -(opts.y or 0))
    end
    if opts.w and opts.h then
        fs:SetSize(opts.w, opts.h)
    end
    fs:SetJustifyH(opts.align or "LEFT")
    if fs.SetJustifyV then
        fs:SetJustifyV(opts.valign or "MIDDLE")
    end
    fs:SetWordWrap(opts.wrap == true)
    if opts.maxLines then fs:SetMaxLines(opts.maxLines) end
    if opts.spacing then fs:SetSpacing(opts.spacing) end
    fs:SetFont(FONT_PATH, opts.size or preset.size, "")
    DS.setTextColor(fs, opts.color or preset.color)
    fs:SetText(opts.text or "")
    return fs
end

-- Measure the role font once per pooled row, never during count updates.
local roleOrder = { "TANK", "HEALER", "DAMAGER" }
function DS.createRoleCounts(parent, opts)
    local group = DS.createSurface(parent, opts)
    group.slots = {}
    local size, step = DS.size.roleIcon, DS.size.roleSlot
    local digitWidth
    local function digit(x)
        local label = DS.createText(group, {x=x, y=0, style="roleCount", align="CENTER"})
        if not digitWidth then
            local widest = 0
            for n = 0, 9 do
                label:SetText(tostring(n))
                widest = math.max(widest, label:GetStringWidth())
            end
            label:SetText("")
            local limit = (step - size - DS.size.roleGap) / 2
            digitWidth = widest > 0 and math.min(math.ceil(widest), limit) or limit
        end
        label:SetSize(digitWidth, opts.h)
        return label
    end
    for i, role in ipairs(roleOrder) do
        local x = (i - 1) * step
        local count = digit(x)
        local second = digit(x + digitWidth)
        local icon = group:CreateTexture(nil, "ARTWORK")
        icon:SetAtlas(DS.media.roleAtlas[role], false)
        icon:SetSize(size, size)
        icon:SetPoint("LEFT", count, "LEFT", 2 * digitWidth + DS.size.roleGap, 0)
        group.slots[i] = { count = count, second = second, icon = icon }
    end
    function group:SetCounts(counts, delisted)
        if not counts then self:Hide(); return end
        for i, role in ipairs(roleOrder) do
            local slot = self.slots[i]
            local text = tostring(counts[role] or "?")
            if slot.text ~= text then
                local two = #text == 2
                slot.count:SetText(two and text:sub(1, 1) or "")
                slot.second:SetText(two and text:sub(2, 2) or text)
                slot.text = text
            end
            local color = delisted and "delistedText" or "countText"
            DS.setTextColor(slot.count, color)
            DS.setTextColor(slot.second, color)
            slot.icon:SetDesaturated(delisted == true)
            slot.icon:SetAlpha(delisted and 0.44 or 1)
        end
        self:Show()
    end
    return group
end

-- Centralized geometric vector icons (native lines and tintable masks, mouse click-through)
local function addLineSegment(holder, lines, layer, thickness, x1, y1, x2, y2, alphaScale)
    local line = holder:CreateLine(nil, layer)
    line:SetThickness(thickness)
    line:SetStartPoint("CENTER", holder, x1, y1)
    line:SetEndPoint("CENTER", holder, x2, y2)
    lines[#lines + 1] = { line = line, alphaScale = alphaScale or 1 }
    return line
end

local function updateChevronGeometry(holder, progress)
    local s = holder._size
    local t = holder._thickness
    local hw = s * 0.36
    local hh = s * 0.18
    local len = math.sqrt(hw * hw + (2 * hh) * (2 * hh))
    local d = (t * hh / hw) * 0.90
    local extX = d * (hw / len)
    local extY = d * (2 * hh / len)
    -- Fold through a horizontal line without moving the icon's center.
    local scale = 1 - 2 * progress
    local outer = (hh + extY * 0.25) * scale
    local inner = -(hh + extY * 0.75) * scale
    local l1, l2 = holder._lines[1].line, holder._lines[2].line
    l1:SetStartPoint("CENTER", holder, -hw, outer)
    l1:SetEndPoint("CENTER", holder, extX, inner)
    l2:SetStartPoint("CENTER", holder, hw, outer)
    l2:SetEndPoint("CENTER", holder, -extX, inner)
end

function DS.createIcon(parent, kind, opts)
    opts = opts or {}
    local s = opts.size or 12
    local layer = opts.layer or "OVERLAY"
    local holder = CreateFrame("Frame", nil, parent)
    holder:EnableMouse(false)
    holder:SetSize(s, s)
    if opts.point then
        holder:SetPoint(opts.point, opts.relTo or parent, opts.relPoint or opts.point, opts.ox or 0, opts.oy or 0)
    elseif opts.x ~= nil or opts.y ~= nil then
        holder:SetPoint("TOPLEFT", opts.x or 0, -(opts.y or 0))
    end

    local lines = {}
    holder._kind = kind
    holder._size = s
    holder._lines = lines

    if kind == "chevron" then
        local t = opts.thickness or 1.4
        holder._thickness = t
        holder._direction = opts.direction or "down"
        function holder:SetChevronProgress(value)
            if value == 0 or value == 1 then
                self._direction = value == 1 and "up" or "down"
            end
            updateChevronGeometry(self, value)
        end
        addLineSegment(holder, lines, layer, t, 0, 0, 0, 0)
        addLineSegment(holder, lines, layer, t, 0, 0, 0, 0)
        updateChevronGeometry(holder, holder._direction == "up" and 1 or 0)
    elseif kind == "close" then
        local t = opts.thickness or 1.35
        local r = s * 0.34
        addLineSegment(holder, lines, layer, t, -r, r, r, -r)
        addLineSegment(holder, lines, layer, t, -r, -r, r, r)
    elseif kind == "check" then
        local t = opts.thickness or 1.45
        local vx, vy = -s * 0.12, -s * 0.22
        local ext = t * 0.32
        addLineSegment(holder, lines, layer, t, -s * 0.38, s * 0.04, vx + ext, vy - ext)
        addLineSegment(holder, lines, layer, t, vx - ext, vy - ext, s * 0.40, s * 0.30)
    elseif kind == "ring" then
        local r = (s-1)/2
        local x,y = r,0
        for i=1,8 do
            local angle = i*math.pi/4
            local nx,ny = math.cos(angle)*r, math.sin(angle)*r
            addLineSegment(holder,lines,layer,1,x,y,nx,ny)
            x,y = nx,ny
        end
    elseif kind == "star" then
        local x,y = 0,s*.46
        for i=1,10 do
            local angle, radius = i*math.pi/5, s*(i%2==0 and .46 or .23)
            local nx,ny = math.sin(angle)*radius, math.cos(angle)*radius
            addLineSegment(holder,lines,layer,1.1,x,y,nx,ny)
            x,y = nx,ny
        end
    elseif kind == "window" then
        local w,h = s*.42,s*.36
        addLineSegment(holder,lines,layer,1,-w,h,w,h)
        addLineSegment(holder,lines,layer,1,-w,-h,w,-h)
        for _,x in ipairs({-w,w}) do addLineSegment(holder,lines,layer,1,x,-h,x,h) end
        addLineSegment(holder,lines,layer,1,-w,h*.32,w,h*.32)
        addLineSegment(holder,lines,layer,1,-w*.3,h*.32,-w*.3,-h)
    elseif kind == "delisted" or kind == "info" then
        local r = s * 0.42
        local step = math.pi / 8
        for i = 0, 15 do
            local a, b = i * step - 0.04, (i + 1) * step + 0.04
            addLineSegment(holder, lines, layer, 1.2,
                r * math.cos(a), r * math.sin(a), r * math.cos(b), r * math.sin(b))
        end
        if kind=="info" then
            addLineSegment(holder,lines,layer,1.2,0,-s*.2,0,s*.02)
            addLineSegment(holder,lines,layer,1.4,-.5,s*.18,.5,s*.18)
        else
            local d = r / math.sqrt(2)
            addLineSegment(holder, lines, layer, 1.2, -d, -d, d, d)
        end
    elseif kind == "list" then
        local t = opts.thickness or 1.3
        local ys = { s * 0.30, 0, -s * 0.30 }
        for _, y in ipairs(ys) do
            addLineSegment(holder, lines, layer, t, -s * 0.38, y, -s * 0.24, y)
            addLineSegment(holder, lines, layer, t, -s * 0.08, y, s * 0.38, y)
        end
    elseif kind == "pin" then
        local r, cy = s * .32, s * .13
        local x, y = 0, -s * .45
        for i = 0, 10 do
            local angle = math.pi * (1.2 - i * .14)
            local nx, ny = r * math.cos(angle), cy + r * math.sin(angle)
            addLineSegment(holder, lines, layer, 1.2, x, y, nx, ny)
            x, y = nx, ny
        end
        addLineSegment(holder, lines, layer, 1.2, x, y, 0, -s * .45)
        addLineSegment(holder, lines, layer, 2, -1, cy, 1, cy)
    elseif kind == "search" then
        local t = opts.thickness or 1.3
        local cx, cy = -s * 0.11, s * 0.11
        local r = s * 0.28
        local steps = 10
        local step = (2 * math.pi) / steps
        local pad = step * 0.08
        for i = 0, steps - 1 do
            local a1 = i * step - pad
            local a2 = (i + 1) * step + pad
            addLineSegment(
                holder, lines, layer, t,
                cx + r * math.cos(a1), cy + r * math.sin(a1),
                cx + r * math.cos(a2), cy + r * math.sin(a2)
            )
        end
        local diag = 0.7071
        addLineSegment(
            holder, lines, layer, t * 1.12,
            cx + r * diag, cy - r * diag,
            s * 0.40, -s * 0.40
        )
    elseif kind == "usersThree" or kind == "user" or kind == "gearSix" or kind == "xRegular" or kind == "plus" then
        holder.mask = holder:CreateTexture(nil, layer)
        holder.mask:SetAllPoints(holder)
        holder.mask:SetTexture(DS.media[kind])
    elseif kind == "refresh" then
        local mask = holder:CreateTexture(nil, layer)
        mask:SetAllPoints(holder)
        mask:SetTexture(DS.media.refresh)
        holder.mask = mask
        -- The two arrows are symmetric. Settle at the next half turn.
        local phase, busy, start, elapsed = 0, false, 0, 0
        local function rotate(self, dt)
            if busy then
                phase = (phase + 2 * dt / DS.motion.refreshTurn) % 1
            else
                elapsed = elapsed + dt
                local left = math.max(0, 1 - elapsed / DS.motion.refreshStop)
                phase = 1 - (1 - start) * left * left
                if left == 0 then
                    phase = 0
                    self:SetScript("OnUpdate", nil)
                end
            end
            mask:SetRotation(-math.pi * phase)
        end
        function holder:SetBusy(active, instant)
            if instant and not active then
                phase, busy = 0, false
                self:SetScript("OnUpdate", nil)
                mask:SetRotation(0)
                return
            end
            if busy == active then return end
            busy = active
            start, elapsed = phase, 0
            self:SetScript("OnUpdate", rotate)
        end

    end

    function holder:SetColor(token)
        local r, g, b, a = DS.rgba(token)
        if self.mask then self.mask:SetVertexColor(r, g, b, a or 1) end
        for _, entry in ipairs(self._lines) do
            entry.line:SetColorTexture(r, g, b, (a or 1) * entry.alphaScale)
        end
    end

    function holder:SetDirection(dir)
        if self._kind ~= "chevron" then return end
        local nextDir = (dir == "up") and "up" or "down"
        if self._direction == nextDir then return end
        self._direction = nextDir
        updateChevronGeometry(self, nextDir == "up" and 1 or 0)
    end

    holder:SetColor(opts.color or "textMuted")
    return holder
end

-- Button style matrix (centralized states for every button variant)
local BUTTON_STYLES = {
    segment = {
        default = { bg="transparent", border="transparent", text="textMuted" },
        hover   = { bg="transparent", border="transparent", text="textPrimary" },
        active  = { bg="transparent", border="transparent", text="accentBright" },
    },
    secondary = {
        default  = { bg = "bgControl",       border = "borderControl",      text = "textSecondary" },
        hover    = { bg = "bgControlHover",  border = "borderControlHover", text = "textPrimary" },
        active   = { bg = "bgControlActive", border = "borderFocus",        text = "accentBright" },
        disabled = { bg = "bgControlSubtle", border = "borderSubtle",       text = "textDisabled" },
    },
    primary = {
        default  = { bg = "bgControlActive", border = "borderControlHover", text = "accentBright" },
        hover    = { bg = "accentSoft",      border = "borderFocus",        text = "textPrimary" },
        busy     = { bg = "bgControlSubtle", border = "accentBorder",       text = "accent" },
        disabled = { bg = "bgControlSubtle", border = "borderSubtle",       text = "textDisabled" },
    },
    ghost = {
        default  = { bg = "transparent",     border = "transparent",        text = "textMuted" },
        hover    = { bg = "ghostHover",      border = "ghostBorderHover",   text = "textPrimary" },
        active   = { bg = "accentTint",      border = "transparent",        text = "accent" },
        activeHover = { bg = "accentSoft",   border = "accentBorder",       text = "accentBright" },
        disabled = { bg = "transparent",     border = "transparent",        text = "textDisabled" },
    },
    rowAction = {
        active         = { bg = "accentSoft",  border = "borderFocus",        text = "accentBright" },
        default        = { bg = "transparent", border = "borderSubtle",       text = "textMuted" },
        parentHover    = { bg = "accentTint",  border = "accentBorder",       text = "accentBright" },
        hover          = { bg = "accentSoft",  border = "borderFocus",        text = "textPrimary" },
        contacted      = { bg = "successBg",   border = "successBorder",      text = "success" },
        contactedHover = { bg = "successHover", border = "success",           text = "successBright" },
        pinned         = { bg = "transparent", border = "transparent",        text = "accentDim" },
        disabled       = { bg = "transparent", border = "borderRow",          text = "textDisabled" },
    },
    menuItem = {
        default     = { bg = "transparent", border = "transparent", text = "textSecondary" },
        hover       = { bg = "ghostHover",  border = "transparent", text = "textPrimary" },
        active      = { bg = "accentSoft",  border = "transparent", text = "accentBright" },
        activeHover = { bg = "accentSoft",  border = "transparent", text = "textPrimary" },
        disabled    = { bg = "transparent", border = "transparent", text = "textFaint" },
    },
    menuItemDanger = {
        default  = { bg = "transparent", border = "transparent", text = "danger",       icon = "danger" },
        hover    = { bg = "dangerSoft",  border = "transparent", text = "dangerBright", icon = "dangerBright" },
        disabled = { bg = "transparent", border = "transparent", text = "textFaint",    icon = "textFaint" },
    },
    footerEntry = {
        default     = { bg = "transparent",     border = "transparent",        text = "textMuted",    icon = "textMuted" },
        hover       = { bg = "bgControl",       border = "borderControlHover", text = "textPrimary",  icon = "textPrimary" },
        active      = { bg = "bgControlActive", border = "accentBorder",       text = "accentBright", icon = "accentBright" },
        activeHover = { bg = "accentSoft",      border = "borderFocus",        text = "textPrimary",  icon = "textPrimary" },
        disabled    = { bg = "transparent",     border = "transparent",        text = "textDisabled", icon = "textDisabled" },
    },
}

function DS.createButton(parent, opts)
    opts = opts or {}
    local btnW = opts.w or 60
    local btnH = opts.h or DS.size.controlSm
    local b = DS.createSurface(parent, {
        kind = "Button",
        x = opts.x,
        y = opts.y,
        w = btnW,
        h = btnH,
        bg = "transparent",
        border = "transparent",
    })
    b._variant = opts.variant or "secondary"
    b._state = opts.state or "default"
    b._enabled = true
    b._hovered = false
    b._parentHovered = false
    b._iconOnly = opts.iconOnly == true
    b._iconShown = opts.icon ~= nil and (opts.iconShown ~= false)
    b._iconSize = opts.iconSize or 12
    b._iconGap = opts.iconGap or 5
    b._align = opts.align or "CENTER"

    local padL = opts.padLeft or 0
    local padR = opts.padRight or 0
    b._padL = padL
    b._padR = padR
    b.caption = DS.createText(b, {
        x = padL,
        y = 0,
        w = math.max(1, btnW - padL - padR),
        h = btnH,
        style = opts.textStyle or "control",
        size = opts.fontSize,
        align = b._align,
        text = opts.label or "",
    })
    if b._iconOnly then
        b.caption:Hide()
    end

    if opts.icon then
        b.icon = DS.createIcon(b, opts.icon, {
            size = b._iconSize,
            thickness = opts.iconThickness,
            color = opts.iconColor or "textMuted",
            point = "CENTER",
        })
        b.icon:SetShown(b._iconShown)
    end

    local function layoutContent()
        local w = b:GetWidth() or btnW
        local leftPad, rightPad = b._padL, b._padR
        if not b.icon then
            b.caption:SetSize(math.max(1, w - leftPad - rightPad), btnH)
            return
        end
        if b._iconOnly then
            b.icon:ClearAllPoints()
            b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
            b.icon:SetShown(b._iconShown)
            return
        end
        if not b._iconShown then
            b.icon:Hide()
            b.caption:ClearAllPoints()
            b.caption:SetPoint("TOPLEFT", b, "TOPLEFT", leftPad, 0)
            b.caption:SetSize(math.max(1, w - leftPad - rightPad), btnH)
            b.caption:SetJustifyH(b._align)
            return
        end
        b.icon:Show()
        if b._align == "LEFT" then
            local iconX = leftPad > 0 and leftPad or 8
            local textX = iconX + b._iconSize + b._iconGap
            b.icon:ClearAllPoints()
            b.icon:SetPoint("LEFT", b, "LEFT", iconX, opts.iconOffsetY or 0)
            b.caption:ClearAllPoints()
            b.caption:SetPoint("LEFT", b, "LEFT", textX, 0)
            b.caption:SetSize(math.max(1, w - textX - rightPad), btnH)
            b.caption:SetJustifyH("LEFT")
        else
            b.caption:SetWidth(w)
            local textW = b.caption:GetStringWidth() or 0
            if textW <= 0 then
                textW = opts.fallbackTextW or 24
            end
            textW = math.min(textW, math.max(1, w - b._iconSize - b._iconGap - 8))
            local totalW = b._iconSize + b._iconGap + textW
            local startX = math.max(5, math.floor((w - totalW) / 2 + 0.5))
            local textX = startX + b._iconSize + b._iconGap
            b.icon:ClearAllPoints()
            b.icon:SetPoint("LEFT", b, "LEFT", startX, opts.iconOffsetY or 0)
            b.caption:ClearAllPoints()
            b.caption:SetPoint("LEFT", b, "LEFT", textX, 0)
            b.caption:SetSize(math.max(1, w - textX - 4), btnH)
            b.caption:SetJustifyH("LEFT")
        end
    end

    if opts.accentBar then
        b.accentBar = DS.addAccentBar(b, 2, opts.accentInset or 0)
    end
    if opts.underline then
        b.underline = b:CreateTexture(nil, "OVERLAY")
        b.underline:SetPoint("BOTTOMLEFT", padL, 0)
        b.underline:SetPoint("BOTTOMRIGHT", -padR, 0)
        b.underline:SetHeight(2)
        b.underline:Hide()
    end

    local function resolvePalette()
        local map = BUTTON_STYLES[b._variant] or BUTTON_STYLES.secondary
        if b._state == "disabled" then return map.disabled end
        if not b._enabled then
            if b.underline and map.disabled then return map.disabled end
            return map[b._state] or map.disabled or map.default
        end
        if b._suppressHover then return map[b._state] or map.default end
        if b._state == "contacted" then
            if b._hovered or b._parentHovered then
                return map.contactedHover or map.contacted
            end
            return map.contacted
        end
        if b._state == "active" then
            if b._hovered and map.activeHover then return map.activeHover end
            return map.active or map.default
        end
        if b._state == "busy" then
            return map.busy or map.default
        end
        if b._hovered then return map.hover or map.default end
        if b._parentHovered and map.parentHover then return map.parentHover end
        return map.default
    end

    function b:ApplyStyle()
        local p = resolvePalette()
        self:SetSurface(p.bg, p.border)
        DS.setTextColor(self.caption, p.text)
        if self.icon then
            self.icon:SetColor(p.icon or p.text)
        end
        if self.accentBar then
            self.accentBar:SetAccent(self._state == "active" and "accent" or nil)
        end
        if self.underline then
            DS.setFill(self.underline, self._enabled and "accent" or "accentDim")
            self.underline:SetShown(self._state == "active")
        end
    end

    function b:SetLabel(text)
        self.caption:SetText(text or "")
        -- Text-only controls may reserve space for a separate level label.
        if self.icon then layoutContent() end
    end

    function b:SetButtonWidth(width, rightPad)
        if rightPad ~= nil then self._padR = rightPad end
        self:SetWidth(width)
        layoutContent()
    end

    function b:SetIconShown(shown)
        if not self.icon then return end
        local flag = shown == true
        if self._iconShown == flag then return end
        self._iconShown = flag
        layoutContent()
    end

    function b:SetVariant(variant)
        self._variant = variant
        self:ApplyStyle()
    end

    function b:SetState(state, instant)
        self._state = state or "default"
        if self.icon and self.icon.SetBusy then self.icon:SetBusy(self._state == "busy", instant) end
        self:ApplyStyle()
    end

    function b:SetParentHovered(flag, suppressHover)
        self._suppressHover = suppressHover == true
        self._parentHovered = flag == true and not self._suppressHover
        self:ApplyStyle()
    end

    function b:SetControlEnabled(enabled)
        self._enabled = enabled ~= false
        self:SetEnabled(self._enabled)
        if not self._enabled then self._hovered = false end
        self:ApplyStyle()
    end

    b:SetScript("OnEnter", function(self)
        self._hovered = true
        self:ApplyStyle()
        if not self._suppressHover then DS.appear(self.bg, "control") end
        if opts.onEnter then opts.onEnter(self) end
    end)
    b:SetScript("OnLeave", function(self)
        self._hovered = false
        self:ApplyStyle()
        if opts.onLeave then opts.onLeave(self) end
    end)
    b:SetScript("OnHide", function(self)
        if self._hovered then
            self._hovered = false
            self:ApplyStyle()
        end
    end)
    if opts.onMouseDown then
        b:SetScript("OnMouseDown", opts.onMouseDown)
    end
    if opts.onClick then
        b:SetScript("OnClick", opts.onClick)
    end

    layoutContent()
    b:ApplyStyle()
    return b
end

function DS.createSlidingSegments(parent, opts)
    local height, inset = opts.h, 2
    local widths, offsets, total = {}, {}, 0
    for i in ipairs(opts.labels) do
        widths[i] = opts.widths and opts.widths[i] or opts.width
        offsets[i] = inset + total
        total = total + widths[i]
    end
    local track = DS.createSurface(parent, {
        x=opts.x, y=opts.y, w=total + 2*inset, h=height,
        bg="bgInput", border="borderControl",
    })
    local thumb = DS.createSurface(track, {
        w=widths[1], h=height-2*inset, bg="segmentIdle", border="borderControlHover",
    })
    track.thumb = thumb
    thumb:EnableMouse(false)
    local current, origin, goal, elapsed = inset, inset, inset, 0
    local currentW, originW, goalW = widths[1], widths[1], widths[1]
    local function place(x, w)
        currentW = w
        thumb:SetWidth(w)
        current = x
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPLEFT", x, -inset)
    end
    local function finish()
        thumb:SetScript("OnUpdate", nil)
        place(goal, goalW)
    end
    local function slide(_, dt)
        elapsed = elapsed + dt
        if elapsed >= DS.motion.segment then finish(); return end
        local left = 1 - elapsed / DS.motion.segment
        place(goal + (origin - goal) * left^3, goalW + (originW - goalW) * left^3)
    end
    thumb:SetScript("OnHide", finish)
    thumb:Show()
    local buttons = {}
    local function pressed(button, down)
        button.caption:ClearAllPoints()
        button.caption:SetPoint("TOPLEFT", 0, down and -1 or 0)
    end
    for i, label in ipairs(opts.labels) do
        local button = DS.createButton(track, {
            x=offsets[i], y=0, w=widths[i], h=height, label=label,
            fontSize=12, variant="segment",
            onMouseDown=function(b) pressed(b, true) end,
            onClick=function() opts.onSelect(i) end,
        })
        button:SetFrameLevel(thumb:GetFrameLevel()+1)
        button:SetScript("OnMouseUp", function(b) pressed(b, false) end)
        button:HookScript("OnHide", function(b) pressed(b, false) end)
        buttons[i] = button
    end
    function track:SetControlEnabled(enabled)
        for _, button in ipairs(buttons) do button:SetControlEnabled(enabled) end
    end
    function track:Select(index, snap)
        if self.selected == index then
            if snap then finish() end
            return
        end
        local initial = self.selected == nil
        self.selected = index
        local neutral = index == 1 and opts.neutralFirst ~= false
        thumb:SetSurface(neutral and "segmentIdle" or "segmentGold",
            neutral and "borderControlHover" or "segmentRim")
        for i, button in ipairs(buttons) do
            button:SetState(i == index and "active" or "default")
        end
        origin, goal, elapsed = current, offsets[index], 0
        originW, goalW = currentW, widths[index]
        if initial or snap or origin == goal then finish()
        else thumb:SetScript("OnUpdate", slide) end
    end
    return track
end

-- Segmented two-part toggle + cycle control (e.g. Auto-Refresh ON/OFF | 15s)
function DS.createSegmentedControl(parent, opts)
    local h = opts.h or DS.size.controlSm
    local leftW = opts.leftW or 96
    local rightW = opts.rightW or 56
    local box = DS.createSurface(parent, {
        x = opts.x,
        y = opts.y,
        w = leftW + rightW,
        h = h,
        bg = "bgControlSubtle",
        border = "borderControl",
    })

    local left = CreateFrame("Button", nil, box)
    left:SetPoint("TOPLEFT", 1, -1)
    left:SetSize(leftW - 1, h - 2)
    left.bg = DS.addFill(left, "transparent")

    local dot = left:CreateTexture(nil, "OVERLAY")
    dot:SetPoint("LEFT", 9, 0)
    dot:SetSize(5, 5)
    DS.setFill(dot, "textFaint")

    local leftLabel = DS.createText(left, {
        x = 20,
        y = 0,
        w = leftW - 24,
        h = h - 2,
        style = "caption",
        size = 11,
        align = "LEFT",
        text = opts.leftLabel or "",
    })

    DS.addDivider(box, "VERTICAL", { x = leftW, insetTop = 3, insetBottom = 3, color = "borderSubtle" })

    local right = CreateFrame("Button", nil, box)
    right:SetPoint("TOPLEFT", leftW + 1, -1)
    right:SetSize(rightW - 2, h - 2)
    right.bg = DS.addFill(right, "transparent")

    local rightLabel = DS.createText(right, {
        x = 0,
        y = 0,
        w = rightW - 2,
        h = h - 2,
        style = "caption",
        size = 11,
        align = "CENTER",
        text = opts.rightLabel or "",
    })

    box._active = false
    box._leftHover = false
    box._rightHover = false

    local function sync()
        if box._active then
            box.border:SetColor(box._leftHover and "success" or "successBorder")
            DS.setFill(dot, box._leftHover and "successBright" or "success")
            DS.setFill(left.bg, box._leftHover and "successHover" or "successBg")
            DS.setTextColor(leftLabel, box._leftHover and "successBright" or "success")
            DS.setFill(right.bg, box._rightHover and "ghostHover" or "transparent")
            DS.setTextColor(rightLabel, box._rightHover and "textPrimary" or "textSecondary")
        else
            box.border:SetColor((box._leftHover or box._rightHover) and "borderControlHover" or "borderControl")
            DS.setFill(dot, box._leftHover and "textMuted" or "textFaint")
            DS.setFill(left.bg, box._leftHover and "ghostHover" or "transparent")
            DS.setTextColor(leftLabel, box._leftHover and "textPrimary" or "textMuted")
            DS.setFill(right.bg, box._rightHover and "ghostHover" or "transparent")
            DS.setTextColor(rightLabel, box._rightHover and "textPrimary" or "textMuted")
        end
    end

    left:SetScript("OnEnter", function() box._leftHover = true; sync(); DS.appear(left.bg, "control") end)
    left:SetScript("OnLeave", function() box._leftHover = false; sync() end)
    left:SetScript("OnClick", function() if opts.onLeftClick then opts.onLeftClick() end end)

    right:SetScript("OnEnter", function() box._rightHover = true; sync(); DS.appear(right.bg, "control") end)
    right:SetScript("OnLeave", function() box._rightHover = false; sync() end)
    right:SetScript("OnClick", function() if opts.onRightClick then opts.onRightClick() end end)

    function box:SetActive(active)
        self._active = active == true
        sync()
    end
    function box:SetRightLabel(text)
        rightLabel:SetText(text or "")
    end

    sync()
    return box
end

-- Toggle chip with geometric checkbox indicator
function DS.createToggleChip(parent, opts)
    local w = opts.w or 112
    local h = opts.h or DS.size.controlMd
    local b = DS.createSurface(parent, {
        kind = "Button",
        x = opts.x,
        y = opts.y,
        w = w,
        h = h,
        bg = "bgInput",
        border = "borderControl",
    })
    b._checked = false
    b._hovered = false

    local checkBox = DS.createSurface(b, {
        w = 12,
        h = 12,
        bg = "bgControlSubtle",
        border = "borderControlHover",
    })
    checkBox:EnableMouse(false)
    checkBox:SetPoint("RIGHT", b, "RIGHT", -10, 0)

    local checkMark = DS.createIcon(checkBox, "check", {
        size = 9,
        thickness = 1.45,
        color = "accentBright",
        point = "CENTER",
    })
    checkMark:Hide()

    local label = DS.createText(b, {
        w = w - 38,
        h = h,
        style = "control",
        align = "LEFT",
        text = opts.label or "",
    })
    label:SetPoint("LEFT", b, "LEFT", 10, 0)

    local function sync()
        if b._checked then
            b:SetSurface(b._hovered and "accentSoft" or "accentTint", b._hovered and "borderFocus" or "accentBorder")
            checkBox:SetSurface("bgControlActive", "accent")
            checkMark:SetColor(b._hovered and "textPrimary" or "accentBright")
            checkMark:Show()
            DS.setTextColor(label, b._hovered and "textPrimary" or "accentBright")
        else
            b:SetSurface(b._hovered and "bgControl" or "bgInput", b._hovered and "borderControlHover" or "borderControl")
            checkBox:SetSurface("bgControlSubtle", b._hovered and "borderControlHover" or "borderControl")
            checkMark:Hide()
            DS.setTextColor(label, b._hovered and "textSecondary" or "textMuted")
        end
    end

    b:SetScript("OnEnter", function() b._hovered = true; sync(); DS.appear(b.bg, "control") end)
    b:SetScript("OnLeave", function() b._hovered = false; sync() end)
    b:SetScript("OnClick", function() if opts.onClick then opts.onClick() end end)

    function b:SetChecked(checked)
        self._checked = checked == true
        sync()
    end

    sync()
    return b
end

-- Dropdown trigger with inline clear action & frameless thin-line chevron on a shared vertical centerline
function DS.createSelectTrigger(parent, opts)
    local w = opts.w or 206
    local h = opts.h or DS.size.controlMd
    local b = DS.createSurface(parent, {
        kind = "Button",
        x = opts.x,
        y = opts.y,
        w = w,
        h = h,
        bg = "bgInput",
        border = "borderControl",
    })
    b._open = false
    b._hovered = false
    b._clearHover = false
    b._hasValue = false

    local label = DS.createText(b, {
        w = w - 34,
        h = h,
        style = "control",
        align = "LEFT",
        text = opts.placeholder or "",
    })
    label:SetPoint("LEFT", b, "LEFT", 10, 0)

    -- Independently centered against RIGHT edge of trigger; never affected by text baseline/length
    local chevron = DS.createIcon(b, "chevron", {
        size = 10,
        thickness = 1.4,
        direction = "down",
        color = "textMuted",
        point = "RIGHT",
        relTo = b,
        relPoint = "RIGHT",
        ox = -9,
        oy = 0,
    })

    local function sync()
        if b._open then
            b:SetSurface("bgControlSubtle", "borderFocus")
            chevron:SetColor("accentBright")
        elseif b._hovered or b._clearHover then
            b:SetSurface("bgControl", "borderControlHover")
            chevron:SetColor("textPrimary")
        else
            b:SetSurface("bgInput", "borderControl")
            chevron:SetColor("textMuted")
        end
        DS.setTextColor(label, b._hasValue and "textPrimary" or "textMuted")
    end

    -- Shares exact RIGHT/CENTER vertical centerline (oy = 0) with chevron
    local clearBtn = DS.createButton(b, {
        w = 18,
        h = 18,
        variant = "ghost",
        icon = "close",
        iconSize = 9,
        iconOnly = true,
        onEnter = function() b._clearHover = true; sync() end,
        onLeave = function() b._clearHover = false; sync() end,
        onClick = function()
            if opts.onClear then opts.onClear() end
        end,
    })
    clearBtn:ClearAllPoints()
    clearBtn:SetPoint("RIGHT", b, "RIGHT", -24, 0)
    clearBtn:SetFrameLevel(b:GetFrameLevel() + 2)
    clearBtn:Hide()

    b:SetScript("OnEnter", function() b._hovered = true; sync(); DS.appear(b.bg, "control") end)
    b:SetScript("OnLeave", function() b._hovered = false; sync() end)
    b:SetScript("OnClick", function() if opts.onClick then opts.onClick() end end)

    function b:SetValue(text, iconWidth, trailingWidth)
        self._hasValue = text ~= nil and text ~= ""
        label:SetText(self._hasValue and text or (opts.placeholder or ""))
        local showClear = self._hasValue and opts.onClear ~= nil
        if iconWidth then
            label:ClearAllPoints()
            label:SetPoint("LEFT", b, "LEFT", 10 + iconWidth, 0)
        end
        label:SetWidth(w - (showClear and 56 or 34) - (iconWidth or 0) - (trailingWidth or 0))
        clearBtn:SetShown(showClear)
        sync()
    end

    function b:SetOpen(open)
        self._open = open == true
        sync()
    end

    function b:SetOpenProgress(value)
        chevron:SetChevronProgress(value)
    end

    b.caption = label
    b.chevron = chevron
    b.clearBtn = clearBtn
    b:SetValue(nil)
    return b
end

-- Titlebar status badge (hides cleanly when empty)
function DS.createStatusBadge(parent, opts)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetPoint("TOPLEFT", opts.x or 0, -(opts.y or 0))
    holder:SetSize(opts.w or 360, opts.h or 24)
    holder:Hide()

    DS.addDivider(holder, "VERTICAL", { x = 0, insetTop = 5, insetBottom = 5, color = "borderSubtle" })

    local dot = holder:CreateTexture(nil, "OVERLAY")
    dot:SetPoint("LEFT", 10, 0)
    dot:SetSize(5, 5)
    DS.setFill(dot, "textMuted")

    local text = DS.createText(holder, {
        x = 21,
        y = 0,
        w = (opts.w or 360) - 24,
        h = opts.h or 24,
        style = "caption",
        size = 11,
        color = "textMuted",
        align = "LEFT",
    })

    local TONES = {
        info    = { dot = "textMuted", text = "textMuted" },
        busy    = { dot = "accent",    text = "accentBright" },
        warning = { dot = "warning",   text = "warning" },
        danger  = { dot = "danger",    text = "danger" },
    }

    function holder:SetStatus(msg, tone)
        if not msg or msg == "" then
            text:SetText("")
            self:Hide()
            return
        end
        local palette = TONES[tone or "info"] or TONES.info
        DS.setFill(dot, palette.dot)
        DS.setTextColor(text, palette.text)
        text:SetText(msg)
        self:Show()
    end

    holder.label = text
    return holder
end

-- Reusable ScrollArea with slim bronze thumb that hides when content fits
function DS.createScrollArea(parent, opts)
    local x = opts.x or 0
    local y = opts.y or 0
    local w = opts.w or 300
    local h = opts.h or 300
    local step = opts.step or DS.size.rowHeight
    local trackOffset = opts.trackOffset or 2

    local view = CreateFrame("ScrollFrame", nil, parent)
    view:SetPoint("TOPLEFT", x, -y)
    view:SetSize(w, h)

    local child = CreateFrame("Frame", nil, view)
    child:SetSize(w, h)
    view:SetScrollChild(child)
    view:EnableMouseWheel(true)

    local track = DS.createSurface(parent, {
        x = x + w + trackOffset,
        y = y,
        w = DS.size.scrollW,
        h = h,
        bg = "scrollTrack",
    })
    local thumb = DS.createSurface(track, {
        x = 0,
        y = 0,
        w = DS.size.scrollW,
        h = h,
        bg = "scrollThumb",
    })
    track:Hide()

    local viewHeight = h
    local contentHeight = h

    local function syncThumb(offset)
        local range = math.max(0, contentHeight - viewHeight)
        if range <= 0 then
            track:Hide()
            return
        end
        track:Show()
        local thumbH = math.max(28, math.floor(viewHeight * viewHeight / contentHeight))
        local maxTravel = math.max(1, viewHeight - thumbH)
        local ratio = math.max(0, math.min(1, (offset or 0) / range))
        thumb:SetHeight(thumbH)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP", 0, -math.floor(ratio * maxTravel))
    end

    view:SetScript("OnMouseWheel", function(self, delta)
        local range = self.GetVerticalScrollRange and self:GetVerticalScrollRange()
            or math.max(0, contentHeight - viewHeight)
        local nextY = math.max(0, math.min(range, self:GetVerticalScroll() - delta * step))
        self:SetVerticalScroll(nextY)
        syncThumb(nextY)
        if opts.onScroll then opts.onScroll(nextY) end
    end)

    view:SetScript("OnVerticalScroll", function(_, offset)
        syncThumb(offset)
    end)

    local api = { view = view, child = child, track = track, thumb = thumb }

    function api:SetViewportHeight(nextH)
        viewHeight = nextH
        view:SetHeight(nextH)
        track:SetHeight(nextH)
        syncThumb(view:GetVerticalScroll())
    end

    function api:SetContentHeight(nextH)
        contentHeight = math.max(viewHeight, nextH)
        child:SetHeight(contentHeight)
        syncThumb(view:GetVerticalScroll())
    end

    function api:ScrollTo(offset)
        local range = math.max(0, contentHeight - viewHeight)
        local clamped = math.max(0, math.min(range, offset or 0))
        view:SetVerticalScroll(clamped)
        syncThumb(clamped)
    end

    function api:GetScroll()
        return view:GetVerticalScroll()
    end

    return api
end

-- Elevated popover surface (dropdown menus, floating overlays)
function DS.createPopover(parent, opts)
    local pop = DS.createSurface(parent, {
        x = opts.x,
        y = opts.y,
        w = opts.w,
        h = opts.h,
        bg = "bgDropdown",
        border = "borderDropdown",
    })
    DS.raiseOverlay(pop)
    local progress, start, goal, elapsed, duration = 0, 0, 0, 0, 0
    local function render(value)
        progress = value
        pop:SetAlpha(value)
        pop:SetPoint("TOPLEFT", parent, "TOPLEFT", opts.x, -opts.y + 4 * (1 - value))
        opts.trigger:SetOpenProgress(value)
    end
    local function finish()
        pop:SetScript("OnUpdate", nil)
        render(goal)
        if goal == 0 then pop:Hide() end
    end
    local function step(_, dt)
        elapsed = elapsed + dt
        if elapsed >= duration then finish(); return end
        local left = 1 - elapsed / duration
        render(goal + (start - goal) * left * left)
    end
    function pop:IsOpen() return goal == 1 end
    function pop:SetOpen(open, instant)
        if open == self:IsOpen() then
            if instant and self:IsShown() then finish() end
            return
        end
        start, goal, elapsed = progress, open and 1 or 0, 0
        duration = DS.motion.menu * math.abs(goal - start)
        opts.trigger:SetOpen(open)
        self:EnableMouse(open)
        self:SetItemsEnabled(open)
        if open then self:Show() end
        if instant or duration == 0 then finish()
        else self:SetScript("OnUpdate", step) end
    end
    render(0)
    pop:Hide()
    return pop
end

-- Compact elevated context menu (dynamic sizing, edge-flipping, menu motion, ESC close)
function DS.createContextMenu(parent, opts)
    opts = opts or {}
    local minW = opts.minW or 176
    local maxW = opts.maxW or 264
    local padX = opts.padX or 12
    local padTop = opts.padTop or 8
    local padBottom = opts.padBottom or 4
    local rowH = opts.rowH or 28
    local edge = opts.edge or 6

    local menu = DS.createSurface(parent, {
        w = minW,
        h = 40,
        bg = "bgDropdown",
        border = "borderDropdown",
    })
    DS.raiseOverlay(menu)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:EnableMouseWheel(true)
    menu:Hide()

    local topAccent = menu:CreateTexture(nil, "ARTWORK")
    topAccent:SetPoint("TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", -1, -1)
    topAccent:SetHeight(1)
    DS.setFill(topAccent, "accentBorder")

    menu.title = DS.createText(menu, {
        x = padX,
        y = padTop,
        w = minW - 2 * padX,
        h = 18,
        style = "body",
        color = "textPrimary",
        align = "LEFT",
        valign = "TOP",
        wrap = true,
        maxLines = 2,
        spacing = 2,
    })
    if menu.title.SetNonSpaceWrap then menu.title:SetNonSpaceWrap(true) end

    local divider = DS.addDivider(menu, "HORIZONTAL", {
        insetLeft = 8,
        insetRight = 8,
        color = "borderSubtle",
    })

    local items = {}
    menu.items = items

    function menu:AddItem(spec)
        local btn
        btn = DS.createButton(menu, {
            x = 1,
            y = 0,
            w = minW - 2,
            h = rowH,
            variant = spec.variant or "menuItem",
            textStyle = "control",
            align = "LEFT",
            padLeft = padX - 1,
            padRight = spec.hasMeta and 38 or (padX - 1),
            icon = spec.icon,
            iconSize = spec.iconSize or 12,
            iconGap = spec.iconGap or 7,
            label = spec.label or "",
            onClick = function(...)
                if menu:IsOpen() and spec.onClick then spec.onClick(...) end
            end,
        })
        if spec.hasMeta then
            btn.meta = DS.createText(btn, {
                w = 34,
                h = rowH,
                style = "caption",
                align = "RIGHT",
                color = "textMuted",
            })
            btn.meta:SetPoint("RIGHT", btn, "RIGHT", -(padX - 1), 0)
            local baseApply = btn.ApplyStyle
            function btn:ApplyStyle()
                baseApply(self)
                DS.setTextColor(self.meta, (self._hovered and self._enabled and not self._suppressHover)
                    and "textSecondary" or "textMuted")
            end
            btn:ApplyStyle()
        end
        btn:Show()
        items[#items + 1] = btn
        return btn
    end

    local function measureWidth(fs)
        return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0
    end

    local function onKey(self, key)
        if InCombatLockdown() then return end
        self:SetPropagateKeyboardInput(key ~= "ESCAPE")
        if key == "ESCAPE" then self:Close() end
    end

    function menu:IsOpen()
        return self:IsShown() and not self.closing
    end

    local function deactivate(self)
        self:SetScript("OnKeyDown", nil)
        for _, item in ipairs(items) do
            if item._hovered then
                item._hovered = false
                item:ApplyStyle()
            elseif item.meta then
                DS.setTextColor(item.meta, "textMuted")
            end
        end
        if self._onHide then self._onHide(self) end
    end

    function menu:Close()
        if not self:IsOpen() then return end
        self.closing = true
        deactivate(self)
        for _, item in ipairs(items) do item:EnableMouse(false) end
        DS.disappear(self, "menu", self.position)
    end

    menu:SetScript("OnHide", function(self)
        DS.fade(self, 1)
        if not self.closing then deactivate(self) end
        self.closing = false
    end)

    function menu:Open(spec)
        self.closing = false
        for _, item in ipairs(items) do item:EnableMouse(true) end
        spec = spec or {}
        self.title:SetWidth(0)
        self.title:SetHeight(0)
        self.title:SetText(spec.title or "")
        if spec.titleRGB then
            self.title:SetTextColor(spec.titleRGB[1], spec.titleRGB[2], spec.titleRGB[3])
        else
            DS.setTextColor(self.title, spec.titleColor or "accentBright")
        end

        local neededW = math.ceil(measureWidth(self.title)) + 2 * padX + 2
        for _, item in ipairs(items) do
            if item:IsShown() ~= false then
                local labelW = math.ceil(measureWidth(item.caption))
                local textX = (padX - 1) + (item.icon and (item._iconSize + item._iconGap) or 0)
                local metaText = item.meta and item.meta:GetText()
                local metaW = metaText and metaText ~= "" and math.ceil(measureWidth(item.meta)) or 0
                local rightPad = metaW > 0 and (metaW + padX + 8) or (padX - 1)
                item._nextPadR = rightPad
                neededW = math.max(neededW, 2 + textX + labelW + rightPad + 4)
            end
        end

        local w = math.max(minW, math.min(maxW, math.ceil(neededW)))
        local contentW = w - 2 * padX
        self.title:ClearAllPoints()
        self.title:SetPoint("TOPLEFT", self, "TOPLEFT", padX, -padTop)
        self.title:SetWidth(contentW)
        self.title:SetHeight(0)
        local titleH = math.max(18, math.min(38, math.ceil(self.title:GetStringHeight() or 0)))
        self.title:SetHeight(titleH)

        local divY = padTop + titleH + 6
        divider:ClearAllPoints()
        divider:SetPoint("TOPLEFT", self, "TOPLEFT", 8, -divY)
        divider:SetPoint("TOPRIGHT", self, "TOPRIGHT", -8, -divY)

        local y = divY + 1 + 4
        for _, item in ipairs(items) do
            if item:IsShown() ~= false then
                item:ClearAllPoints()
                item:SetPoint("TOPLEFT", self, "TOPLEFT", 1, -y)
                item:SetButtonWidth(w - 2, item._nextPadR)
                y = y + rowH
            end
        end

        local h = y + padBottom
        self:SetSize(w, h)

        local parentW = parent:GetWidth() or 940
        local parentH = parent:GetHeight() or 560
        local x, anchorY = spec.fallbackX or edge, spec.fallbackY or edge
        local usedCursor = false
        if spec.atCursor ~= false and GetCursorPosition then
            local scale = parent:GetEffectiveScale()
            local left, top = parent:GetLeft(), parent:GetTop()
            if scale and scale > 0 and left and top then
                local cx, cy = GetCursorPosition()
                if cx and cy then
                    local lx = cx / scale - left
                    local ly = top - cy / scale
                    if lx >= 0 and lx <= parentW and ly >= 0 and ly <= parentH then
                        x, anchorY = lx, ly
                        usedCursor = true
                    end
                end
            end
        end

        local gap = usedCursor and 2 or 0
        local posX = x + gap
        if posX + w > parentW - edge then
            posX = x - w - gap
        end
        posX = math.max(edge, math.min(parentW - edge - w, math.floor(posX + 0.5)))

        local flippedUp = false
        local posY = anchorY + gap
        if posY + h > parentH - edge then
            posY = anchorY - h - gap
            flippedUp = true
        end
        posY = math.max(edge, math.min(parentH - edge - h, math.floor(posY + 0.5)))

        local slide = flippedUp and -4 or 4
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", parent, "TOPLEFT", posX, -posY)
        self:Show()
        if not InCombatLockdown() then
            self:SetPropagateKeyboardInput(true)
            self:SetScript("OnKeyDown", onKey)
        else
            self:SetScript("OnKeyDown", nil)
        end
        self.position = function(rem)
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", parent, "TOPLEFT", posX, -posY + slide * rem)
        end
        DS.appear(self, "menu", self.position)
    end

    return menu
end

-- A single chat message that wraps visually and normalizes pasted line breaks.
function DS.createTextArea(parent, opts)
    local box = DS.createSurface(parent, {
        x=opts.x, y=opts.y, w=opts.w, h=opts.h, bg="bgInput", border="borderControl",
    })
    local hint = DS.createText(box, {
        x=10, y=9, w=opts.w-20, h=opts.h-18, wrap=true, valign="TOP",
        text=opts.placeholder, style="body", color="textFaint",
    })
    local edit = CreateFrame("EditBox", nil, box)
    edit:SetPoint("TOPLEFT", 10, -9)
    edit:SetSize(opts.w-20, opts.h-18)
    edit:SetAutoFocus(false)
    edit:SetMultiLine(true)
    edit:SetMaxLetters(opts.maxLetters)
    edit:SetMaxBytes(opts.maxBytes)
    edit:SetFont(FONT_PATH, DS.type.body.size, "")
    DS.setTextColor(edit, "textPrimary")
    box:EnableMouse(true)
    box:SetScript("OnMouseDown",function() edit:SetFocus() end)
    edit:SetScript("OnEditFocusGained",function() box:SetSurface(nil,"borderFocus") end)
    edit:SetScript("OnEditFocusLost",function() box:SetSurface(nil,"borderControl") end)
    local normalizing, lastText = false, nil
    edit:SetScript("OnTextChanged",function(self)
        if normalizing then return end
        local text = self:GetText() or ""
        if text:find("[\r\n]") then
            local pos = self.GetCursorPosition and self:GetCursorPosition()
            -- Cursor offsets are bytes. A pasted CRLF collapses to one space.
            if pos then pos = #(text:sub(1,pos):gsub("[\r\n]+"," ")) end
            normalizing = true
            local ok, err = pcall(self.SetText, self, (text:gsub("[\r\n]+"," ")))
            normalizing = false
            if not ok then error(err, 0) end
            text = self:GetText() or ""
            if pos and self.SetCursorPosition then self:SetCursorPosition(math.min(#text,pos)) end
        end
        hint:SetShown(text=="")
        if text == lastText then return end
        lastText = text
        if opts.onChange then opts.onChange(text) end
    end)
    edit:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    edit:SetScript("OnEscapePressed",opts.onEscape)
    return edit
end

-- Compact search input with icon, placeholder, inline clear button and focus framing
function DS.createSearchBox(parent, opts)
    opts = opts or {}
    local w = opts.w or 238
    local h = opts.h or 26
    local box = DS.createSurface(parent, {
        x = opts.x,
        y = opts.y,
        w = w,
        h = h,
        bg = "bgInput",
        border = "borderControl",
    })
    box:EnableMouse(true)
    box._focused = false
    box._hovered = false
    box._clearHover = false
    box._suppress = false

    local searchIcon = DS.createIcon(box, "search", {
        size = 11,
        color = "textFaint",
        point = "LEFT",
        relTo = box,
        relPoint = "LEFT",
        ox = 8,
    })

    local edit = CreateFrame("EditBox", nil, box)
    edit:SetPoint("TOPLEFT", box, "TOPLEFT", 26, 0)
    edit:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -24, 0)
    edit:SetSize(math.max(1, w - 50), h)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(opts.maxLetters or 64)
    edit:SetFont(FONT_PATH, opts.fontSize or DS.type.control.size, "")
    DS.setTextColor(edit, "textPrimary")

    local placeholder = DS.createText(box, {
        x = 26,
        y = 0,
        w = math.max(1, w - 50),
        h = h,
        style = "control",
        size = opts.fontSize,
        color = "textFaint",
        align = "LEFT",
        text = opts.placeholder or "",
    })

    local clearBtn
    local function syncVisual()
        if box._focused then
            box.border:SetColor("borderFocus")
            searchIcon:SetColor("accent")
        elseif box._hovered or box._clearHover then
            box.border:SetColor("borderControlHover")
            searchIcon:SetColor("textMuted")
        else
            box.border:SetColor("borderControl")
            searchIcon:SetColor("textFaint")
        end
    end

    clearBtn = DS.createButton(box, {
        w = 18,
        h = 18,
        variant = "ghost",
        icon = "close",
        iconSize = 9,
        iconOnly = true,
        onEnter = function() box._clearHover = true; syncVisual() end,
        onLeave = function() box._clearHover = false; syncVisual() end,
        onClick = function()
            box._clearHover = false
            box:SetValue("")
            if edit.SetFocus then edit:SetFocus() end
            syncVisual()
        end,
    })
    clearBtn:ClearAllPoints()
    clearBtn:SetPoint("RIGHT", box, "RIGHT", -4, 0)
    clearBtn:SetFrameLevel(edit:GetFrameLevel() + 2)
    clearBtn:Hide()

    local function syncEmpty()
        local text = edit:GetText() or ""
        local hasText = text ~= ""
        placeholder:SetShown(not hasText)
        clearBtn:SetShown(hasText)
        if not hasText and box._clearHover then
            box._clearHover = false
            syncVisual()
        end
    end

    box:SetScript("OnEnter", function() box._hovered = true; syncVisual() end)
    box:SetScript("OnLeave", function() box._hovered = false; syncVisual() end)
    box:SetScript("OnMouseDown", function()
        if edit.SetFocus then edit:SetFocus() end
    end)

    edit:SetScript("OnEnter", function() box._hovered = true; syncVisual() end)
    edit:SetScript("OnLeave", function() box._hovered = false; syncVisual() end)
    edit:SetScript("OnEditFocusGained", function()
        box._focused = true
        syncVisual()
    end)
    edit:SetScript("OnEditFocusLost", function()
        box._focused = false
        syncVisual()
    end)
    edit:SetScript("OnTextChanged", function(self)
        syncEmpty()
        if not box._suppress and opts.onChange then
            opts.onChange(self:GetText() or "")
        end
    end)
    edit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        if opts.onEscape then opts.onEscape(self) end
    end)
    edit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    box:SetScript("OnHide", function()
        box._focused = false
        box._hovered = false
        box._clearHover = false
        edit:ClearFocus()
        syncVisual()
    end)

    function box:GetValue()
        return edit:GetText() or ""
    end

    function box:SetValue(text, silent)
        local value = text or ""
        if (edit:GetText() or "") == value then
            syncEmpty()
            return
        end
        box._suppress = silent == true
        edit:SetText(value)
        box._suppress = false
        syncEmpty()
    end

    function box:ClearFocus()
        edit:ClearFocus()
        box._focused = false
        syncVisual()
    end

    box.edit = edit
    box.placeholder = placeholder
    box.clearBtn = clearBtn
    box.icon = searchIcon
    syncEmpty()
    syncVisual()
    return box
end

-- Centered empty-state panel for zero-row views
function DS.createEmptyState(parent, opts)
    local box = CreateFrame("Frame", nil, parent)
    box:SetPoint("TOPLEFT", opts.x or 0, -(opts.y or 0))
    local boxW = opts.w or 400
    local boxH = opts.h or 300
    box:SetSize(boxW, boxH)
    box:Hide()

    local padX = opts.padX or 40
    local textW = math.max(80, boxW - 2 * padX)
    local accentRule = box:CreateTexture(nil, "ARTWORK")
    accentRule:SetSize(28, 2)
    DS.setFill(accentRule, "accentDim")

    local title = DS.createText(box, {
        w = textW,
        h = 22,
        style = "body",
        color = "textSecondary",
        align = "CENTER",
    })

    local wrapSubtitle = opts.wrapSubtitle == true
    local subtitle = DS.createText(box, {
        w = textW,
        h = wrapSubtitle and 36 or 20,
        style = "caption",
        color = "textFaint",
        align = "CENTER",
        valign = wrapSubtitle and "TOP" or "MIDDLE",
        wrap = wrapSubtitle,
        maxLines = wrapSubtitle and 2 or nil,
        spacing = wrapSubtitle and 2 or nil,
    })
    box.title = title
    box.subtitle = subtitle

    local hasDetail = true
    local function layout(h)
        local centerY = math.floor(h / 2) - (hasDetail and 24 or 11)
        accentRule:ClearAllPoints()
        accentRule:SetPoint("TOP", 0, -(centerY - 12))
        title:ClearAllPoints()
        title:SetPoint("TOPLEFT", padX, -centerY)
        subtitle:ClearAllPoints()
        subtitle:SetPoint("TOPLEFT", padX, -(centerY + 24))
    end

    function box:SetBoxHeight(nextH)
        boxH = nextH
        self:SetHeight(nextH)
        layout(nextH)
    end

    function box:SetMessage(heading, detail)
        title:SetText(heading or "")
        subtitle:SetText(detail or "")
        local showDetail = detail ~= nil and detail ~= ""
        if hasDetail ~= showDetail then
            hasDetail = showDetail
            layout(boxH)
        end
    end

    layout(boxH)
    return box
end

-- Keep the full-color artwork independent of control tint and hover state.
function DS.createLogo(parent, size)
    local logo = parent:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(DS.media.logo)
    logo:SetSize(size, size)
    logo:SetPoint("CENTER", parent, "CENTER", 0, 0)
    return logo
end

function DS.createMinimapButton(opts)
    opts = opts or {}
    local mini = CreateFrame("Button", opts.name, Minimap)
    mini:SetSize(30, 30)
    mini:SetFrameStrata("MEDIUM")
    mini:SetFrameLevel(Minimap:GetFrameLevel() + 12)

    local bg = DS.addFill(mini, "bgEmblem", "BACKGROUND")
    local border = DS.addBorder(mini, "borderControl", 1, "OVERLAY")

    local icon = DS.createLogo(mini, 24)

    local glow = mini:CreateTexture(nil, "HIGHLIGHT")
    glow:SetPoint("TOPLEFT", 1, -1)
    glow:SetPoint("BOTTOMRIGHT", -1, 1)
    DS.setFill(glow, "accentTint")

    function mini:SetHovered(hovered)
        local active = hovered == true
        border:SetColor(active and "borderFocus" or "borderControl")
        DS.setFill(bg, active and "bgControl" or "bgEmblem")
    end

    mini.bg = bg
    mini.border = border
    mini.icon = icon
    return mini
end

-- Unified self-drawn tooltip (pooled lines/dividers, word wrap, dynamic size, screen-edge clamping)
local sharedTooltip

function DS.createTooltip()
    local tip = DS.createSurface(UIParent, {
        w = 220,
        h = 60,
        bg = "bgTooltip",
        border = "borderTooltip",
    })
    tip:SetFrameStrata("TOOLTIP")
    tip:SetClampedToScreen(true)
    tip:EnableMouse(false)
    tip:Hide()

    -- Subtle warm-bronze top accent hairline inside the tooltip border
    local topAccent = tip:CreateTexture(nil, "ARTWORK")
    topAccent:SetPoint("TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", -1, -1)
    topAccent:SetHeight(1)
    DS.setFill(topAccent, "accentBorder")

    local linePool = {}
    local dividerPool = {}
    local columnPool = {}
    local entries = {}
    local entryCount = 0

    local PAD_X = 12
    local PAD_Y = 10
    local LINE_GAP = 4

    local function acquireLine(idx)
        local fs = linePool[idx]
        if not fs then
            fs = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            fs:SetJustifyH("LEFT")
            if fs.SetJustifyV then
                fs:SetJustifyV("TOP")
            end
            linePool[idx] = fs
        end
        return fs
    end

    local function acquireDivider(idx)
        local d = dividerPool[idx]
        if not d then
            d = tip:CreateTexture(nil, "ARTWORK")
            DS.setFill(d, "tooltipRule")
            d:SetHeight(1)
            dividerPool[idx] = d
        end
        return d
    end

    local function pushEntry(kind)
        entryCount = entryCount + 1
        local e = entries[entryCount]
        if not e then
            e = {}
            entries[entryCount] = e
        end
        e.kind = kind
        return e
    end

    function tip:Begin(owner, opts)
        opts = opts or {}
        self._owner = owner
        self._anchor = opts.anchor or "RIGHT"
        self._minW = opts.minWidth or 180
        self._maxW = opts.maxWidth or 340
        self._gap = opts.gap or 8
        entryCount = 0
    end

    function tip:AddTitle(text, colorToken)
        local e = pushEntry("text")
        e.text = text or ""
        e.color = colorToken or "textPrimary"
        e.size = DS.type.body.size
        e.wrap = true
        e.spacing = 2
        e.padTop = 0
        e.padBottom = 1
    end

    function tip:AddLine(text, colorToken, opts)
        opts = opts or {}
        local preset = DS.type[opts.style or "meta"] or DS.type.meta
        local e = pushEntry("text")
        -- Store verbatim so native protected comment tokens pass directly to FontString:SetText
        e.text = text or ""
        e.color = colorToken or preset.color
        e.size = opts.size or preset.size
        e.wrap = opts.wrap == true
        e.spacing = opts.spacing or 2
        e.padTop = opts.padTop
        e.padBottom = opts.padBottom or 0
    end

    function tip:AddDivider(padTop, padBottom)
        local e = pushEntry("divider")
        e.padTop = padTop or 6
        e.padBottom = padBottom or 6
    end

    -- Column rows share the tooltip's vertical flow but have independent anchors.
    function tip:AddColumns(layout, values, atlas, gap)
        local e = pushEntry("columns")
        e.layout, e.values, e.atlas = layout, values, atlas
        e.padTop, e.padBottom = gap or 0, 0
    end

    local function placeColumns(index, entry, y, width)
        local row = columnPool[index]
        if not row then
            row = DS.createSurface(tip, {})
            row:EnableMouse(false)
            row.cells = {}
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(DS.size.detailIcon, DS.size.detailIcon)
            row.icon:SetPoint("LEFT", row, "LEFT", 0, 0)
            columnPool[index] = row
        end
        row:SetSize(width, DS.size.detailRow)
        row:SetPoint("TOPLEFT", tip, "TOPLEFT", PAD_X, -y)
        if entry.atlas then row.icon:SetAtlas(entry.atlas, false) end
        row.icon:SetShown(entry.atlas ~= nil)
        for i, col in ipairs(entry.layout) do
            local cell = row.cells[i]
            if not cell then
                cell = DS.createText(row, { style = "meta" })
                row.cells[i] = cell
            end
            local x = math.floor(width * (col.at or 0)) + (col.offset or 0)
            cell:SetPoint("LEFT", row, "LEFT", x, 0)
            cell:SetSize(col.width, DS.size.detailRow)
            cell:SetJustifyH(col.align or "LEFT")
            DS.setTextColor(cell, col.color or "textPrimary")
            cell:SetText(entry.values[i] or "")
            cell:Show()
        end
        for i = #entry.layout + 1, #row.cells do row.cells[i]:Hide() end
        row:Show()
    end

    function tip:Finish()
        local minContentW = math.max(80, self._minW - PAD_X * 2)
        local maxContentW = math.max(minContentW, self._maxW - PAD_X * 2)

        local lineIdx = 0
        local divIdx, columnIdx = 0, 0
        local measuredW = 0

        -- Pass 1: configure pooled FontStrings and measure natural width
        for i = 1, entryCount do
            local e = entries[i]
            if e.kind == "text" then
                lineIdx = lineIdx + 1
                local fs = acquireLine(lineIdx)
                e._fs = fs
                fs:SetFont(FONT_PATH, e.size, "")
                DS.setTextColor(fs, e.color)
                fs:SetWordWrap(e.wrap)
                if fs.SetNonSpaceWrap then
                    fs:SetNonSpaceWrap(e.wrap)
                end
                fs:SetSpacing(e.spacing)
                fs:SetWidth(0)
                fs:SetHeight(0)
                fs:SetText(e.text)
                local w = (fs:GetStringWidth() or 0) + 2
                if w > measuredW then measuredW = w end
            end
        end

        for i = lineIdx + 1, #linePool do
            linePool[i]:Hide()
        end

        local contentW = math.max(minContentW, math.min(maxContentW, math.ceil(measuredW)))

        -- Pass 2: position entries and compute exact dynamic wrapped height
        local y = PAD_Y
        local prevKind = nil
        for i = 1, entryCount do
            local e = entries[i]
            if i > 1 then
                if e.kind == "divider" then
                    y = y + e.padTop
                elseif prevKind == "divider" then
                    y = y + (e.padTop or 0)
                else
                    y = y + (e.padTop or LINE_GAP)
                end
            end

            if e.kind == "divider" then
                divIdx = divIdx + 1
                local d = acquireDivider(divIdx)
                d:ClearAllPoints()
                d:SetPoint("TOPLEFT", self, "TOPLEFT", PAD_X, -y)
                d:SetPoint("TOPRIGHT", self, "TOPRIGHT", -PAD_X, -y)
                d:Show()
                y = y + 1 + e.padBottom
            elseif e.kind == "columns" then
                columnIdx = columnIdx + 1
                placeColumns(columnIdx, e, y, contentW)
                y = y + DS.size.detailRow
            else
                local fs = e._fs
                fs:ClearAllPoints()
                fs:SetPoint("TOPLEFT", self, "TOPLEFT", PAD_X, -y)
                fs:SetWidth(contentW)
                fs:SetHeight(0)
                fs:Show()
                local h = math.ceil(fs:GetStringHeight() or 0)
                local minH = e.size + 3
                if h < minH then h = minH end
                y = y + h + e.padBottom
            end
            prevKind = e.kind
        end

        for i = columnIdx + 1, #columnPool do columnPool[i]:Hide() end
        for i = divIdx + 1, #dividerPool do
            dividerPool[i]:Hide()
        end

        local totalW = contentW + PAD_X * 2
        local totalH = y + PAD_Y
        self:SetSize(totalW, totalH)

        -- Position relative to owner in UIParent coordinates with screen-edge flipping & clamping
        local owner = self._owner
        local screenW = UIParent:GetWidth()
        local screenH = UIParent:GetHeight()
        local uiScale = UIParent:GetEffectiveScale()
        local ownerScale = owner and owner:GetEffectiveScale() or uiScale
        local scaleRatio = (uiScale and uiScale > 0 and ownerScale and ownerScale > 0) and (ownerScale / uiScale) or 1

        local oLeft = owner and owner:GetLeft()
        local oRight = owner and owner:GetRight()
        local oTop = owner and owner:GetTop()
        local oBottom = owner and owner:GetBottom()

        self:ClearAllPoints()
        if oLeft and oRight and oTop and oBottom and screenW and screenH and screenW > 0 and screenH > 0 then
            oLeft = oLeft * scaleRatio
            oRight = oRight * scaleRatio
            oTop = oTop * scaleRatio
            oBottom = oBottom * scaleRatio

            local edge = 12
            local gap = self._gap
            local x, yTop
            if self._anchor == "BOTTOM" then
                x = oLeft
                yTop = oBottom - gap
                if yTop - totalH < edge then
                    yTop = oTop + gap + totalH
                end
            else
                if self._anchor == "LEFT" then
                    x = oLeft - gap - totalW
                    if x < edge then
                        x = oRight + gap
                    end
                else
                    x = oRight + gap
                    if x + totalW > screenW - edge then
                        x = oLeft - gap - totalW
                    end
                end
                yTop = oTop
                if yTop - totalH < edge then
                    yTop = totalH + edge
                end
            end
            x = math.max(edge, math.min(screenW - edge - totalW, x))
            if yTop > screenH - edge then
                yTop = screenH - edge
            end

            self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", math.floor(x + 0.5), math.floor(yTop + 0.5))
        elseif owner then
            if self._anchor == "BOTTOM" then
                self:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -self._gap)
            elseif self._anchor == "LEFT" then
                self:SetPoint("TOPRIGHT", owner, "TOPLEFT", -self._gap, 0)
            else
                self:SetPoint("TOPLEFT", owner, "TOPRIGHT", self._gap, 0)
            end
        else
            self:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end

        if not self:IsShown() then DS.appear(self, "tooltip") end
        self:Show()
    end

    function tip:IsOwned(owner)
        return self:IsShown() and self._owner == owner
    end

    function tip:HideFor(owner)
        if not owner or self._owner == owner then
            self._owner = nil
            self:Hide()
        end
    end

    tip:SetScript("OnHide", function(self)
        self._owner = nil
    end)

    return tip
end

function DS.getTooltip()
    if not sharedTooltip then
        sharedTooltip = DS.createTooltip()
    end
    return sharedTooltip
end
