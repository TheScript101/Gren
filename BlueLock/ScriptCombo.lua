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

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

-- Configuration
local LINE_COLOR = Color3.fromRGB(0, 255, 0) -- Bright neon green
local LINE_THICKNESS = 0.45                  -- Thicker line for goalkeeper visibility
local SEGMENTS = 55                          -- More segments to stay smooth over long shots
local TIME_STEP = 0.055                      -- ~3.0s horizon (SEGMENTS * TIME_STEP)
local GRAVITY_SCALE = 0.45                   -- Airborne gravity multiplier
local MAGNUS_STRENGTH = 0.02                 -- Curve/spin strength (0 = no curve)
local MIN_SPEED = 0.5                        -- Lowered so rolling balls still draw a line
local GROUND_CHECK_DIST = 2.5                -- How close to a surface counts as "rolling"
local GROUND_LIFT = 0.25                     -- Height above the ground so the line doesn't clip
local WALL_CLEARANCE = 0.05                  -- Tiny inset so segments don't z-fight on hit surfaces

-- Folder to hold the prediction line parts
local visualsFolder = Workspace:FindFirstChild("BallPredictionVisuals")
if visualsFolder then
	visualsFolder:Destroy()
end
visualsFolder = Instance.new("Folder")
visualsFolder.Name = "BallPredictionVisuals"
visualsFolder.Parent = Workspace

-- Create reusable line segment parts
local segments = {}
for i = 1, SEGMENTS do
	local part = Instance.new("Part")
	part.Name = "PredSegment_" .. i
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = LINE_COLOR
	part.Transparency = 1
	part.Size = Vector3.new(LINE_THICKNESS, LINE_THICKNESS, 1)
	part.Parent = visualsFolder
	segments[i] = part
end

-- Helper to hide all line segments
local function hideLine()
	for i = 1, SEGMENTS do
		segments[i].Transparency = 1
	end
end

-- Highlight the Football Model/Part itself so it renders properly through walls
local function ensureHighlight(football)
	local highlight = football:FindFirstChild("BallTrackerHighlight")
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.Name = "BallTrackerHighlight"
		highlight.Adornee = football
		highlight.FillColor = LINE_COLOR
		highlight.FillTransparency = 0.4
		highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Enabled = true
		highlight.Parent = football
	end
	return highlight
end

-- Main update loop
RunService.RenderStepped:Connect(function()
	local football = Workspace:FindFirstChild("Football")
	if not football then
		hideLine()
		return
	end

	ensureHighlight(football)

	local trackPart = football:FindFirstChild("Hitbox") or (football:IsA("BasePart") and football or football.PrimaryPart)
	if not trackPart or not trackPart:IsA("BasePart") then
		hideLine()
		return
	end

	local pos = trackPart.Position
	local vel = trackPart.AssemblyLinearVelocity
	local angVel = trackPart.AssemblyAngularVelocity

	if vel.Magnitude < MIN_SPEED then
		hideLine()
		return
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { visualsFolder } -- Keep Football/Hitbox in the raycast filter so barriers aren't skipped

	-- Detect if the ball is already rolling on the ground
	local groundRay = Workspace:Raycast(pos, Vector3.new(0, -GROUND_CHECK_DIST, 0), rayParams)
	local isRolling = groundRay ~= nil
		and groundRay.Instance ~= football
		and not groundRay.Instance:IsDescendantOf(football)
		and math.abs(vel.Y) < 4

	local gravity = isRolling
		and Vector3.zero
		or Vector3.new(0, -Workspace.Gravity * GRAVITY_SCALE, 0)

	local currentPos = isRolling
		and Vector3.new(pos.X, groundRay.Position.Y + GROUND_LIFT, pos.Z)
		or pos

	local currentVel = isRolling
		and Vector3.new(vel.X, 0, vel.Z)
		or vel

	local hitSurface = false

	for i = 1, SEGMENTS do
		local segment = segments[i]

		if hitSurface then
			segment.Transparency = 1
			continue
		end

		-- Horizontal spin curve still works while rolling; vertical gravity is skipped on the ground
		local magnusAccel = angVel:Cross(currentVel) * MAGNUS_STRENGTH
		if isRolling then
			magnusAccel = Vector3.new(magnusAccel.X, 0, magnusAccel.Z)
		end

		local totalAccel = gravity + magnusAccel
		local nextVel = currentVel + totalAccel * TIME_STEP
		local candidatePos = currentPos + currentVel * TIME_STEP + 0.5 * totalAccel * (TIME_STEP ^ 2)

		-- Block against walls, posts, and floors first so the raw trajectory can't punch through
		local rawDelta = candidatePos - currentPos
		local rayResult = Workspace:Raycast(currentPos, rawDelta, rayParams)
		while rayResult and (rayResult.Instance == football or rayResult.Instance:IsDescendantOf(football)) do
			local advance = (rayResult.Position - currentPos) + rawDelta.Unit * 0.05
			currentPos += advance
			rawDelta = candidatePos - currentPos
			if rawDelta.Magnitude < 0.01 then
				rayResult = nil
				break
			end
			rayResult = Workspace:Raycast(currentPos, rawDelta, rayParams)
		end

		local nextPos = candidatePos
		if rayResult then
			nextPos = rayResult.Position + rayResult.Normal * WALL_CLEARANCE
			hitSurface = true
		elseif isRolling then
			-- Snap each step to the turf height underneath without letting it punch through overhead/side walls
			local stepGround = Workspace:Raycast(candidatePos + Vector3.new(0, 2, 0), Vector3.new(0, -5, 0), rayParams)
			if stepGround and stepGround.Instance ~= football and not stepGround.Instance:IsDescendantOf(football) then
				local liftedPos = Vector3.new(candidatePos.X, stepGround.Position.Y + GROUND_LIFT, candidatePos.Z)
				local liftRay = Workspace:Raycast(currentPos, liftedPos - currentPos, rayParams)
				if liftRay and liftRay.Instance ~= football and not liftRay.Instance:IsDescendantOf(football) then
					nextPos = liftRay.Position + liftRay.Normal * WALL_CLEARANCE
					hitSurface = true
				else
					nextPos = liftedPos
				end
			end
		end

		local direction = nextPos - currentPos
		local dist = direction.Magnitude
		if dist > 0.05 then
			local midPoint = currentPos + direction * 0.5
			segment.Size = Vector3.new(LINE_THICKNESS, LINE_THICKNESS, dist)
			segment.CFrame = CFrame.lookAt(midPoint, nextPos)
			-- Longer fade curve so far-away shots stay readable into the box
			segment.Transparency = 0.05 + (i / SEGMENTS) * 0.55
		else
			segment.Transparency = 1
		end

		currentPos = nextPos
		currentVel = nextVel
	end
end)

