--[[
    WARNING: Heads up! This script has not been verified by ScriptBlox. Use at your own risk!
]]
local URL = "https://raw.githubusercontent.com/USER/REPO/main/hub.lua"

local fn, res = pcall(function()
    return loadstring(game:HttpGet(URL, true))
end)

if not fn or not res then
    return warn("[HUB] fetch 失敗: " .. tostring(res))
end

local ok, err = pcall(res)
if not ok then warn("[HUB] 実行エラー: " .. tostring(err)) end
