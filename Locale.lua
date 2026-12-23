local _, R = ...
local fallback = R.LOCALE.enUS

function R.initLocale()
    local locale = GetLocale and GetLocale() or "enUS"
    R.locale = locale == "enGB" and "enUS" or locale
end
R.initLocale()

function R.L(key, default)
    local active = R.LOCALE[R.locale] or fallback
    return active[key] or fallback[key] or default or key
end

-- Preserve client-provided names, including locales without a RallyCall UI.
function R.nativeName(name, key)
    if name and name ~= "" then return name end
    if key then return R.L(key, R.L("UNKNOWN")) end
end

function R.activityName(id, nativeName)
    return R.nativeName(nativeName, "ACTIVITY_" .. tostring(id))
end

function R.activityGroupName(id, nativeName)
    return R.nativeName(nativeName, "GROUP_" .. tostring(id))
end
