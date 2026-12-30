local path = "app/src/main/assets/wow/addons/ForeverGo/Locale.lua"
local function loadFor(code)
    local ns = { app = {} }
    GetLocale = function() return code end
    assert(loadfile(path))("ForeverGo", ns)
    return ns.L
end

local zh = loadFor("zhCN")
assert(zh("Touch mode") ~= "Touch mode")
assert(zh("Untranslated") == "Untranslated")
assert(loadFor("zhTW")("Touch mode") == "Touch mode")
assert(loadFor("enUS")("Touch mode") == "Touch mode")
