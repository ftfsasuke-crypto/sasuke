-- ==========================================
-- Ghost Hub V26.3 - Final Loader
-- ==========================================
local URL = "https://pastebin.com/raw/kBkySKjn"

local okFetch, source = pcall(function()
    return game:HttpGet(URL)
end)

if not okFetch or type(source) ~= "string" or #source < 50 then
    warn("[Ghost Hub Loader] فشل تحميل السكربت من Pastebin:", tostring(source))
    return
end

local fn, compileErr = loadstring(source)
if not fn then
    warn("[Ghost Hub Loader] خطأ في كود السكربت:", tostring(compileErr))
    return
end

local okRun, runErr = pcall(fn)
if not okRun then
    warn("[Ghost Hub Loader] خطأ أثناء التشغيل:", tostring(runErr))
end
