local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SPEED = 0.18
local tpwalkStack = 0
local tpwalking

local function bindCharacter(character)
	if tpwalking then
		tpwalking:Disconnect()
		tpwalking = nil
	end

	local humanoid = character and character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end

	tpwalking = RunService.Heartbeat:Connect(function(delta)
		if not (character and character.Parent and humanoid and humanoid.Parent and humanoid.Health > 0) then
			if tpwalking then
				tpwalking:Disconnect()
				tpwalking = nil
			end
			return
		end

		if humanoid.MoveDirection.Magnitude > 0 then
			character:TranslateBy(humanoid.MoveDirection * (SPEED + tpwalkStack) * delta * 10)
		end
	end)
end

local player = Players.LocalPlayer
if player.Character then
	bindCharacter(player.Character)
end

player.CharacterAdded:Connect(function(character)
	bindCharacter(character)
end)
