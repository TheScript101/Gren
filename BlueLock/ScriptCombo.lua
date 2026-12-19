--[[
	WARNING: Heads up! This script has not been verified by ScriptBlox. Use at your own risk!
]]
if not getgenv().AutoDribbleSettings then getgenv().AutoDribbleSettings={
    Enabled = true,
    range = 30
}
end
local S,R,P,U=getgenv().AutoDribbleSettings,game:GetService"ReplicatedStorage",game:GetService"Players",game:GetService"RunService"
local L=P.LocalPlayer or P.PlayerAdded:Wait()
local function i()local c=L.Character or L.CharacterAdded:Wait()return c,c:WaitForChild"HumanoidRootPart",c:WaitForChild"Humanoid"end
local C,H,M=i()L.CharacterAdded:Connect(function()C,H,M=i()end)
local B=R.Packages.Knit.Services.BallService.RE.Dribble
local A=require(R.Assets.Animations)
local G=function(s)if A.Dribbles[s]then local a=Instance.new"Animation"a.AnimationId=A.Dribbles[s]return M:LoadAnimation(a)end end
local T=function(p)if p~=L and p.Character then local c=p.Character local v=c.Values and c.Values.Sliding local h=c:FindFirstChildOfClass"Humanoid"return(v and v.Value)or(h and h.MoveDirection.Magnitude>0 and h.WalkSpeed==0)end end
local O=function(p)return L.Team and p.Team and L.Team~=p.Team end
local D=function(d)if S.Enabled and C.Values and C.Values.HasBall.Value then B:FireServer()local s=L.PlayerStats.Style.Value local t=G(s)if t then t:Play()t:AdjustSpeed(math.clamp(1+(10-d)/10,1,2))end local f=workspace:FindFirstChild"Football"if f then f.AssemblyLinearVelocity=Vector3.new()f.CFrame=H.CFrame*CFrame.new(0,-2.5,0)end end end
U.Heartbeat:Connect(function()if S.Enabled and C and H then for _,p in pairs(P:GetPlayers())do if O(p)and T(p)then local r=p.Character and p.Character:FindFirstChild"HumanoidRootPart"if r then local d=(r.Position-H.Position).Magnitude if d<S.range then D(d)break end end end end end end)

-- [[ Rscripts Risk Notice ]]
-- This script is not verified by rscripts.net. Deal with caution.
--
-- Stay safe:
--   • Never log in on unofficial Roblox sites or lookalike domains.
--   • Real Roblox links use roblox.com (check the .com ending).
--   • Treat fake Roblox login / "claim reward" pages as phishing.
-- [[ End Rscripts Risk Notice ]]

local r=game.ReplicatedStorage local i,l=require(r.Controllers.AbilityController).legacy,require(r.Controllers.AbilityController.LegacyFunctions)local o,ol=i.AbilityCooldown,l.AbilityCooldown i.AbilityCooldown,l.AbilityCooldown=function(s,n,...)return o(s,n,0,...)end,function(a,b,c,d,...)return ol(a,b,c,0,...)end for n=1,3 do i["Ability"..({"One","Two","Three"})[n]]=0 i:AbilityCooldown(tostring(n),0)end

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
