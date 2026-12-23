-- Only included by scripts/package.py --dev. Never change the game API.
local _, R = ...
local initClient, nativeName = R.initLocale, R.nativeName
local previewNames = {
    ["战士"] = "Warrior",
    ["圣骑士"] = "Paladin",
    ["猎人"] = "Hunter",
    ["潜行者"] = "Rogue",
    ["牧师"] = "Priest",
    ["萨满祭司"] = "Shaman",
    ["法师"] = "Mage",
    ["术士"] = "Warlock",
    ["德鲁伊"] = "Druid",
}

function R.initLocale()
    initClient()
    local client = R.locale
    local requested = R.db.devLocale
    local preview = R.db.apiPreview == "enUS"
    if requested == "enGB" then requested = "enUS" end
    if preview then
        requested = "enUS"
        for key, name in pairs(R.LOCALE.zhCN) do
            if key:match("^ACTIVITY_%d+$") or key:match("^GROUP_%d+$")
                or key:match("^ZONE_") or key:match("^BOSS_") then
                previewNames[name] = R.LOCALE.enUS[key]
            end
        end
        print("RallyCall DEV: enUS API preview (simulated)")
    end
    if R.LOCALE[requested] then R.locale = requested end
    R.nativeName = nativeName
    if not preview and R.locale == client then return end
    local names = R.LOCALE[R.locale]
    function R.nativeName(name, key)
        return (key and names[key]) or (preview and previewNames[name]) or nativeName(name, key)
    end
end
