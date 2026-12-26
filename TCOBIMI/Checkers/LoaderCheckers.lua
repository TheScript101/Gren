--[[
	WARNING: Heads up! This script has not been verified by ScriptBlox. Use at your own risk!
]]
local url = "https://raw.githubusercontent.com/TheScript101/Gren/refs/heads/main/TCOBIMI/Checkers/Checkers.lua"

local ok, body = pcall(function()
	return game:HttpGet(url)
end)

if not ok or type(body) ~= "string" or #body == 0 then
	warn("HttpGet failed:", body)
	return
end

local fn, compileErr = loadstring(body)
if not fn then
	warn("Compile error:", compileErr)
	return
end

local runOk, runErr = pcall(fn)
if not runOk then
	warn("Runtime error:", runErr)
end
