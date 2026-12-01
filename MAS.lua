local URLS = {
"https://raw.githubusercontent.com/WooDeax/Animation_rbs/main/Mobile%20Animation%20Editor%20v4.lua",
"https://raw.githubusercontent.com/WooDeax/Animation_rbs/refs/heads/main/Mobile%20Animation%20Editor%20v4.lua",
"https://raw.githubusercontent.com/WooDeax/Animation_rbs/master/Mobile%20Animation%20Editor%20v4.lua",
}
​local rawCode = nil
local lastResponse = ""
​for _, url in ipairs(URLS) do
local ok, res = pcall(function()
return game:HttpGet(url, true)
end)
if ok and type(res) == "string" and #res > 0 then
lastResponse = res
if not res:match("^%s404:") and not res:match("^%s<") then
rawCode = res
break
end
end
end
​if not rawCode then
warn("[Loader] GitHub не отдал файл! Ответ сервера: " .. tostring(lastResponse):sub(1, 120))
warn("[Loader] Проверь: 1) Репозиторий Public (не Private); 2) Точное имя файла и ветку main.")
return
end
​-- Убираем UTF-8 BOM и случайные markdown-кавычки lua / 
rawCode = rawCode:gsub("^\239\187\191", "")
rawCode = rawCode:gsub("^%s*[%w]*%s*\n", "") rawCode = rawCode:gsub("\n%s*[%w]%s$", "")
​local fn, err = loadstring(rawCode)
if not fn then
warn("[Loader] Ошибка компиляции внутри файла: " .. tostring(err))
warn("[Loader] Начало файла: " .. rawCode:sub(1, 120))
return
end
​fn()
