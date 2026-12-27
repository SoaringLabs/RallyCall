-- Forever daily dungeon rewards. One quest flag per reward, including paired
-- encounters and bosses that award multiple coins. See docs/research/undermine-reals.md.
local _, R = ...
local Reals = {currencyID=3469, icon=133799}
R.Reals = Reals

local function boss(quest, coins, inferred)
    return {quest=quest, coins=coins or 1, inferred=inferred}
end

local dungeons = {
    -- Sunken Temple
    [810] = {boss(96185), boss(96186), boss(96187), boss(96188), boss(96189), boss(96190)},
    -- Blackrock Depths
    [811] = {boss(83940), boss(83946), boss(83945), boss(83943), boss(83942), boss(83944), boss(83941), boss(83939), boss(83938), boss(83937, 2)},
    -- Lower Blackrock Spire
    [812] = {boss(83947), boss(83948), boss(83949), boss(83950), boss(83951), boss(83953), boss(83952), boss(83954, 3)},
    -- Upper Blackrock Spire
    [837] = {boss(83955), boss(83956), boss(83957), boss(83958, 3)},
    -- Dire Maul (East)
    [813] = {boss(83959), boss(83962), boss(83961), boss(83960), boss(83963)},
    -- Dire Maul (West)
    [814] = {boss(83965), boss(83966), boss(83968), boss(83969), boss(83970)},
    -- Dire Maul (North)
    [815] = {boss(83964, 3)},
    -- Scholomance
    [797] = {boss(83971), boss(83972), boss(83973), boss(83974), boss(83975), boss(83976), boss(83977), boss(83978), boss(83979), boss(83980), boss(83981), boss(83982), boss(83983)},
    -- Stratholme (Main Gate)
    [816] = {boss(83984), boss(83985), boss(83986), boss(83987), boss(83988), boss(83990), boss(83991), boss(83992)},
    -- Stratholme (Service Gate)
    [1603] = {boss(83993), boss(83994), boss(83995), boss(83996), boss(83997), boss(83998, 2)},
    -- Blackmaw Hold
    [1979] = {boss(96191), boss(96192), boss(96193), boss(96194), boss(96195), boss(96196), boss(96197)},
    -- The Shaper's Terrace
    [1978] = {boss(96198), boss(96199), boss(96200), boss(96201), boss(96202), boss(100487), boss(100488), boss(100486), boss(100489, 1, true), boss(96203)},
}

for _,d in pairs(dungeons) do
    d.coins=0
    for _,b in ipairs(d) do
        d.coins=d.coins+b.coins
    end
end

function Reals.enabled()
    return C_CurrencyInfo~=nil and C_CurrencyInfo.GetCurrencyInfo~=nil
end

function Reals.supports(activity)
    return activity~=nil and activity.category==2 and dungeons[activity.id]~=nil
end

function Reals.hasSupported(items)
    if type(items)~="table" then return false end
    for _,activity in ipairs(items) do
        if Reals.supports(activity) then return true end
    end
    return false
end

function Reals.name(b)
    return R.L("REALS_BOSS_"..b.quest)
end

function Reals.badge(b)
    if b.inferred then return R.L("REALS_INFERRED") end
    if b.coins>1 then return "×"..b.coins end
end

local function read(fn, ...)
    if not fn then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return R.clean(value) end
end

-- Only keep a snapshot while the panel is open. Never infer a kill from loot,
-- or a reward from the currency balance (which also includes other sources).
function Reals.refresh()
    local seconds=read(C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset)
    Reals.resetAt = type(seconds)=="number" and GetTime()+math.max(1,seconds+1) or nil
    for _,d in pairs(dungeons) do d.ready=false end
    local info = read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, Reals.currencyID)
    local icon = type(info)=="table" and R.clean(info.iconFileID)
    if type(icon)=="number" and icon>0 then Reals.icon=icon end
end

function Reals.progress(activity)
    local d = activity.category==2 and dungeons[activity.id]
    if not d then return end
    if not d.ready then
        d.total, d.count, d.unknown = #d, 0, 0
        for _,b in ipairs(d) do
            local flag = read(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, b.quest)
            if type(flag)~="boolean" then
                b.recorded=nil
                d.unknown=d.unknown+1
            else
                b.recorded=flag
                if flag then d.count=d.count+1 end
            end
        end
        d.ready=true
    end
    return d
end

function Reals.fraction(d)
    if d.unknown>0 then return "—", "textMuted" end
    return ("%d/%d"):format(d.count,d.total),
        d.count==0 and "textMuted" or d.count==d.total and "success" or "accent"
end

function Reals.summary(d)
    if d.unknown>0 then return R.L("REALS_UNKNOWN"):format(d.unknown) end
    if d.count==0 then return R.L("REALS_NONE") end
    if d.count==d.total then return R.L("REALS_FULL") end
    return R.L("REALS_PARTIAL"):format(d.count,d.total-d.count)
end
