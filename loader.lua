-- loader.lua — загрузчик для esp.lua с GitHub
-- 1) Замени USER и REPO на свои (репозиторий должен быть ПУБЛИЧНЫМ)
-- 2) Закинь esp.lua и этот файл в репозиторий (ветка main)
-- 3) В экзекуторе запускай одну строку:
--    loadstring(game:HttpGet("https://raw.githubusercontent.com/USER/REPO/main/loader.lua"))()

local USER = "gemer45000-bit"
local REPO = "Esp-lockal-roblox"
local BRANCH = "main"
local FILE = "esp.lua"

local url = string.format(
	"https://raw.githubusercontent.com/%s/%s/%s/%s?v=%d",
	USER, REPO, BRANCH, FILE, os.time()
)

local ok, src = pcall(function()
	return game:HttpGet(url)
end)

if not ok or type(src) ~= "string" or #src < 50 then
	warn("[ESP] не удалось скачать скрипт: " .. tostring(src))
	return
end

local chunk, err = loadstring(src)
if not chunk then
	chunk, err = load(src, FILE)
end
if not chunk then
	warn("[ESP] ошибка компиляции: " .. tostring(err))
	return
end

chunk()
