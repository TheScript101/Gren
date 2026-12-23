--[[
    Blue Lock Rivals: Ultimate - MINIMAL UI TEST
    If this shows a window, Semesta works and we can load the full script.
]]

local Semesta = loadstring(game:HttpGet("https://raw.githubusercontent.com/TheScript101/Gren/refs/heads/main/BlueLock/GUI/Semesta.lua"))()

local Win = Semesta:CreateWindow({
	Title = "Blue Lock Rivals: Ultimate",
	Size = Vector2.new(665, 355),
	Layout = "Sidebar",
	Theme = "Midnight",
	SaveName = "BlueLockUltimate_V4_Test",
	GuiName = "BlueLockUltimate_V4_Test",
	ToggleKey = Enum.KeyCode.RightShift,
	ToggleIcon = "menu",
	Icon = "sparkles",
	borders = true,
	StartOpen = true,
	Settings = true,
	Bubble = true,
})

local Movement = Win:AddTab("Movement", "footprints")
local Ball = Win:AddTab("Ball", "goal")
local Hitbox = Win:AddTab("Hitbox", "scan")
local LocalPlayer = Win:AddTab("Local Player", "user")
local CustomSkills = Win:AddTab("Custom Skills", "zap")

Movement:AddSection("Movement")
Movement:AddToggle({
	Title = "TP Walk (test)",
	Flag = "TPWalkTest",
	Default = false,
	Callback = function(v)
		Win:Notify({
			Title = "TP Walk",
			Content = v and "Enabled (test only)" or "Disabled",
			Duration = 2,
		})
	end,
})

Movement:AddSlider({
	Title = "TP Walk Speed (test)",
	Min = 0.1,
	Max = 5,
	Step = 0.01,
	Default = 0.18,
	Flag = "TPWalkSpeedTest",
	Callback = function(v) end,
})

Ball:AddSection("Ball Assistance")
Ball:AddToggle({
	Title = "Flying Ball (test)",
	Flag = "FlyingBallTest",
	Default = false,
	Callback = function(v)
		Win:Notify({ Title = "Flying Ball", Content = tostring(v), Duration = 2 })
	end,
})

Hitbox:AddSection("Hitbox")
LocalPlayer:AddSection("Camera")
CustomSkills:AddSection("Skill Buttons")

Win:Notify({
	Title = "Blue Lock Rivals: Ultimate",
	Content = "MINIMAL TEST loaded - if you see this, UI works!",
	Duration = 5,
})
