
--[[
    Blue Lock Rivals: Ultimate
    Obsidian UI Library
    Multi-Tab Edition
]]

--==================================================
-- SERVICES
--==================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer

--==================================================
-- LOAD UI LIBRARY
--==================================================

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"

local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true

local Window = Library:CreateWindow({
    Title = "Blue Lock Rivals: Ultimate",
    Footer = "Ultimate Edition",
    Icon = 95816097006870,
    NotifySide = "Right",
    ShowCustomCursor = true,
})

--==================================================
-- TABS
--==================================================

local Tabs = {
    Movement = Window:AddTab("Movement", "footprints"),
    Ball = Window:AddTab("Ball", "goal"),
    Hitbox = Window:AddTab("Hitbox", "scan"),
    LocalPlayer = Window:AddTab("Local Player", "user"),
    CustomSkills = Window:AddTab("Custom Skills", "zap"),
    Settings = Window:AddTab("Settings", "settings"),
}

local Movement = Tabs.Movement:AddGroupbox({
    Side = "Left", Name = "Movement", IconName = "footprints",
})
local Ball = Tabs.Ball:AddGroupbox({
    Side = "Left", Name = "Ball Assistance", IconName = "goal",
})
local Goalie = Tabs.Ball:AddGroupbox({
    Side = "Right", Name = "Goalie", IconName = "shield",
})
local Hitbox = Tabs.Hitbox:AddGroupbox({
    Side = "Left", Name = "Hitbox", IconName = "scan",
})
local LocalPlayerGroup = Tabs.LocalPlayer:AddGroupbox({
    Side = "Left", Name = "Camera", IconName = "camera",
})
local SkillsGroup = Tabs.CustomSkills:AddGroupbox({
    Side = "Left", Name = "Skill Buttons", IconName = "zap",
})
local Other = Tabs.Settings:AddGroupbox({
    Side = "Left", Name = "Interface", IconName = "settings",
})

--==================================================
-- NOTIFICATIONS
--==================================================

local function Notify(title, message)
    Library:Notify({
        Title = title,
        Description = message,
        Time = 3,
    })
end

--==================================================
-- TP WALK
--==================================================

local TPWalkSpeed = 0.18
local TPWalkConnection = nil

local function StopTPWalk()
    if TPWalkConnection then
        TPWalkConnection:Disconnect()
        TPWalkConnection = nil
    end
end

local function StartTPWalk()
    StopTPWalk()

    local function BindCharacter(character)
        StopTPWalk()

        local humanoid = character:WaitForChild("Humanoid", 10)
        if not humanoid then
            return
        end

        TPWalkConnection = RunService.Heartbeat:Connect(function(delta)
            if not character.Parent
                or not humanoid.Parent
                or humanoid.Health <= 0 then

                StopTPWalk()
                return
            end

            if humanoid.MoveDirection.Magnitude > 0 then
                character:TranslateBy(
                    humanoid.MoveDirection
                    * TPWalkSpeed
                    * delta
                    * 10
                )
            end
        end)
    end

    if Player.Character then
        BindCharacter(Player.Character)
    end

    -- Rebind after respawn
    local respawnConnection

    respawnConnection = Player.CharacterAdded:Connect(function(character)
        if not Toggles.TPWalk or not Toggles.TPWalk.Value then
            return
        end

        BindCharacter(character)
    end)

    TPWalkRespawnConnection = respawnConnection
end

local TPWalkRespawnConnection

Movement:AddSlider("TPWalkSpeed", {
    Text = "TP Walk Speed",
    Default = 0.18,
    Min = 0.10,
    Max = 5,
    Rounding = 2,
    Suffix = " Speed",

    Callback = function(value)
        TPWalkSpeed = math.floor(value * 100 + 0.5) / 100
    end,
})

Movement:AddToggle("TPWalk", {
    Text = "TP Walk",
    Default = false,

    Callback = function(value)
        if value then
            StartTPWalk()
            Notify("TP Walk", "Enabled")
        else
            StopTPWalk()

            if TPWalkRespawnConnection then
                TPWalkRespawnConnection:Disconnect()
                TPWalkRespawnConnection = nil
            end

            Notify("TP Walk", "Disabled")
        end
    end,
})

--==================================================
-- FLYING BALL
--==================================================

local FlyingBallEnabled = false

local FLYING_BALL_URL =
    "https://raw.githubusercontent.com/TheScript101/Gren/refs/heads/main/BlueLock/GUI/FlyingBall.lua"

local function EnableFlyingBall()
    local success, err = pcall(function()
        local source = game:HttpGet(FLYING_BALL_URL)
        local func = loadstring(source)

        assert(func, "Unable to compile Flying Ball script")

        func()
    end)

    if not success then
        Notify("Flying Ball Error", tostring(err))
    else
        Notify("Flying Ball", "Enabled")
    end
end

local function DisableFlyingBall()
    local playerGui = Player:FindFirstChild("PlayerGui")

    if playerGui then
        local gui = playerGui:FindFirstChild("MoveBallGui")

        if gui then
            gui:Destroy()
        end
    end

    Notify("Flying Ball", "Disabled")
end

Ball:AddToggle("FlyingBall", {
    Text = "Flying Ball",
    Default = false,

    Callback = function(value)
        FlyingBallEnabled = value

        if value then
            EnableFlyingBall()
        else
            DisableFlyingBall()
        end
    end,
})

--==================================================
-- BALL TRAJECTORY PREDICTOR
--==================================================

local LINE_COLOR = Color3.fromRGB(0, 255, 0)
local LINE_THICKNESS = 0.45
local SEGMENTS = 55
local TIME_STEP = 0.055
local GRAVITY_SCALE = 0.45
local MAGNUS_STRENGTH = 0.02
local DRAG_PER_SECOND = 0
local MIN_SPEED = 0.5
local GROUND_CHECK_DIST = 2.5
local GROUND_LIFT = 0.25
local WALL_CLEARANCE = 0.05
local BALL_RADIUS_PADDING = 0.25

local PredictionFolder
local PredictionSegments = {}
local PredictionConnection

local LastHighlightedFootball
local ActiveHighlight

local function HidePrediction()
    for _, part in ipairs(PredictionSegments) do
        part.Transparency = 1
    end
end

local function ClearPrediction()
    if PredictionConnection then
        PredictionConnection:Disconnect()
        PredictionConnection = nil
    end

    if ActiveHighlight then
        ActiveHighlight:Destroy()
        ActiveHighlight = nil
    end

    LastHighlightedFootball = nil

    if PredictionFolder then
        PredictionFolder:Destroy()
        PredictionFolder = nil
    end

    table.clear(PredictionSegments)
end

local function EnsureBallHighlight(football)
    if LastHighlightedFootball ~= football then

        if ActiveHighlight then
            ActiveHighlight:Destroy()
        end

        local highlight = Instance.new("Highlight")
        highlight.Name = "BallTrackerHighlight"
        highlight.Adornee = football
        highlight.FillColor = LINE_COLOR
        highlight.FillTransparency = 0.4
        highlight.OutlineColor = Color3.new(1, 1, 1)
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = football

        ActiveHighlight = highlight
        LastHighlightedFootball = football

    elseif ActiveHighlight and ActiveHighlight.Parent ~= football then
        ActiveHighlight.Adornee = football
        ActiveHighlight.Parent = football
    end
end

local function IsBallPart(instance, football)
    return instance == football
        or (instance ~= nil and instance:IsDescendantOf(football))
end

local function RaycastExcludingBall(origin, delta, football, baseFilter)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude

    local filter = {}

    for _, item in ipairs(baseFilter) do
        table.insert(filter, item)
    end

    local remainingOrigin = origin
    local remainingDelta = delta

    for _ = 1, 4 do
        params.FilterDescendantsInstances = filter

        local hit = Workspace:Raycast(
            remainingOrigin,
            remainingDelta,
            params
        )

        if not hit then
            return nil
        end

        if not IsBallPart(hit.Instance, football) then
            return hit
        end

        local hitDistance = (hit.Position - remainingOrigin).Magnitude
        local step = math.min(hitDistance + 0.05, remainingDelta.Magnitude)

        if remainingDelta.Magnitude > 0 then
            remainingOrigin += remainingDelta.Unit * step
        end

        remainingDelta = (origin + delta) - remainingOrigin

        if remainingDelta.Magnitude < 0.01 then
            return nil
        end

        table.insert(filter, hit.Instance)
    end

    return nil
end

local function StartPrediction()
    ClearPrediction()

    PredictionFolder = Instance.new("Folder")
    PredictionFolder.Name = "BallPredictionVisuals"
    PredictionFolder.Parent = Workspace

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
        part.Parent = PredictionFolder

        PredictionSegments[i] = part
    end

    PredictionConnection = RunService.RenderStepped:Connect(function()
        if not Toggles.Trajectory or not Toggles.Trajectory.Value then
            return
        end

        local football = Workspace:FindFirstChild("Football")

        if not football then
            if ActiveHighlight then
                ActiveHighlight:Destroy()
                ActiveHighlight = nil
            end

            LastHighlightedFootball = nil
            HidePrediction()
            return
        end

        EnsureBallHighlight(football)

        local trackPart =
            football:FindFirstChild("Hitbox")
            or (football:IsA("BasePart") and football)
            or football.PrimaryPart

        if not trackPart or not trackPart:IsA("BasePart") then
            HidePrediction()
            return
        end

        local pos = trackPart.Position
        local vel = trackPart.AssemblyLinearVelocity
        local angVel = trackPart.AssemblyAngularVelocity
        local speed = vel.Magnitude

        if speed < MIN_SPEED then
            HidePrediction()
            return
        end

        local baseFilter = {PredictionFolder}
        local ballRadius = math.max(
            trackPart.Size.X,
            trackPart.Size.Y,
            trackPart.Size.Z
        ) * 0.5

        local groundRay = RaycastExcludingBall(
            pos - Vector3.new(0, ballRadius * 0.5, 0),
            Vector3.new(0, -GROUND_CHECK_DIST, 0),
            football,
            baseFilter
        )

        local isRolling = groundRay ~= nil and math.abs(vel.Y) < 4

        local gravity = isRolling
            and Vector3.zero
            or Vector3.new(0, -Workspace.Gravity * GRAVITY_SCALE, 0)

        local velDir = vel.Unit

        local startOffset = velDir * math.min(
            ballRadius + BALL_RADIUS_PADDING,
            speed * TIME_STEP * 0.5
        )

        local currentPos = isRolling
            and Vector3.new(
                pos.X,
                groundRay.Position.Y + GROUND_LIFT,
                pos.Z
            ) + Vector3.new(startOffset.X, 0, startOffset.Z)
            or pos + startOffset

        local currentVel = isRolling
            and Vector3.new(vel.X, 0, vel.Z)
            or vel

        local dragFactor = DRAG_PER_SECOND > 0
            and math.exp(-DRAG_PER_SECOND * TIME_STEP)
            or 1

        local hitSurface = false

        for i = 1, SEGMENTS do
            local segment = PredictionSegments[i]

            if hitSurface then
                segment.Transparency = 1
                continue
            end

            local magnusAccel = angVel:Cross(currentVel) * MAGNUS_STRENGTH

            if isRolling then
                magnusAccel = Vector3.new(
                    magnusAccel.X,
                    0,
                    magnusAccel.Z
                )
            end

            local totalAccel = gravity + magnusAccel

            local nextVel =
                (currentVel + totalAccel * TIME_STEP) * dragFactor

            local candidatePos =
                currentPos
                + currentVel * TIME_STEP
                + 0.5 * totalAccel * (TIME_STEP ^ 2)

            local rawDelta = candidatePos - currentPos

            local rayResult = RaycastExcludingBall(
                currentPos,
                rawDelta,
                football,
                baseFilter
            )

            local nextPos = candidatePos

            if rayResult then
                nextPos = rayResult.Position + rayResult.Normal * WALL_CLEARANCE
                hitSurface = true

            elseif isRolling then
                local stepGround = RaycastExcludingBall(
                    candidatePos + Vector3.new(0, 2, 0),
                    Vector3.new(0, -5, 0),
                    football,
                    baseFilter
                )

                if stepGround then
                    local liftedPos = Vector3.new(
                        candidatePos.X,
                        stepGround.Position.Y + GROUND_LIFT,
                        candidatePos.Z
                    )

                    local liftRay = RaycastExcludingBall(
                        currentPos,
                        liftedPos - currentPos,
                        football,
                        baseFilter
                    )

                    if liftRay then
                        nextPos =
                            liftRay.Position + liftRay.Normal * WALL_CLEARANCE
                        hitSurface = true
                    else
                        nextPos = liftedPos
                    end
                end
            end

            local direction = nextPos - currentPos
            local distance = direction.Magnitude

            if distance > 0.05 then
                local midpoint = currentPos + direction * 0.5

                segment.Size = Vector3.new(
                    LINE_THICKNESS,
                    LINE_THICKNESS,
                    distance
                )

                segment.CFrame = CFrame.lookAt(midpoint, nextPos)
                segment.Transparency = 0.05 + (i / SEGMENTS) * 0.55
            else
                segment.Transparency = 1
            end

            currentPos = nextPos
            currentVel = nextVel
        end
    end)
end

Ball:AddToggle("Trajectory", {
    Text = "Ball Trajectory Predictor",
    Default = false,

    Callback = function(value)
        if value then
            StartPrediction()
            Notify("Trajectory", "Enabled")
        else
            ClearPrediction()
            Notify("Trajectory", "Disabled")
        end
    end,
})

--==================================================
-- METAVISION YELLOW CYLINDER INDICATOR
--==================================================

local META_COLOR = Color3.fromRGB(255, 235, 0)
local META_DIAMETER = 1.35
local META_SEGMENTS = 45
local META_TIME_STEP = 0.055
local META_GRAVITY_SCALE = 0.45
local META_MAGNUS_STRENGTH = 0.02
local META_DRAG_PER_SECOND = 0.0
local META_MIN_SPEED = 24
local META_HIDE_ON_GROUND_SLIDE = true
local META_GROUND_CHECK_DIST = 2.2
local META_SURFACE_OFFSET = 0.08
local META_GOAL_PAD = 0.35
local META_VEL_SMOOTH = 0.45 -- 0 = raw velocity, higher = less replication jitter

local MetaFolder: Folder? = nil
local MetaCylinders: { Part } = {}
local MetaConnection: RBXScriptConnection? = nil
local MetaSmoothedVel: Vector3? = nil
local MetaRayParams: RaycastParams? = nil

local GOAL_CORNER_OFFSETS = {
	Vector3.new(-0.5, -0.5, -0.5), Vector3.new(-0.5, -0.5,  0.5),
	Vector3.new(-0.5,  0.5, -0.5), Vector3.new(-0.5,  0.5,  0.5),
	Vector3.new( 0.5, -0.5, -0.5), Vector3.new( 0.5, -0.5,  0.5),
	Vector3.new( 0.5,  0.5, -0.5), Vector3.new( 0.5,  0.5,  0.5),
}

local function HideMetavisionTube()
	for _, cyl in ipairs(MetaCylinders) do
		cyl.Transparency = 1
	end
end

local function StopMetavision()
	if MetaConnection then
		MetaConnection:Disconnect()
		MetaConnection = nil
	end
	if MetaFolder then
		MetaFolder:Destroy()
		MetaFolder = nil
	end
	table.clear(MetaCylinders)
	MetaSmoothedVel = nil
	MetaRayParams = nil
end

local function IsBallInstance(inst: Instance?, football: Instance): boolean
	return inst == football or (inst ~= nil and inst:IsDescendantOf(football))
end

local function GetGoalBoxes()
	local boxes = {}
	local goalsFolder = Workspace:FindFirstChild("Goals")
	if not goalsFolder then
		return boxes
	end

	for _, name in ipairs({ "Away", "Home" }) do
		local goal = goalsFolder:FindFirstChild(name)
		if goal then
			if goal:IsA("BasePart") then
				table.insert(boxes, { cframe = goal.CFrame, size = goal.Size })
			elseif goal:IsA("Model") then
				local cf, size = goal:GetBoundingBox()
				table.insert(boxes, { cframe = cf, size = size })
			else
				local minV = Vector3.new(math.huge, math.huge, math.huge)
				local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)
				local found = false
				for _, desc in ipairs(goal:GetDescendants()) do
					if desc:IsA("BasePart") then
						found = true
						for _, corner in ipairs(GOAL_CORNER_OFFSETS) do
							local w = desc.CFrame:PointToWorldSpace(desc.Size * corner)
							minV = minV:Min(w)
							maxV = maxV:Max(w)
						end
					end
				end
				if found then
					table.insert(boxes, { cframe = CFrame.new((minV + maxV) * 0.5), size = maxV - minV })
				end
			end
		end
	end

	return boxes
end

local function IntersectSegmentGoalBox(p0: Vector3, p1: Vector3, box): (number?, Vector3?)
	local localP0 = box.cframe:PointToObjectSpace(p0)
	local localP1 = box.cframe:PointToObjectSpace(p1)
	local dir = localP1 - localP0
	local half = box.size * 0.5 + Vector3.new(META_GOAL_PAD, META_GOAL_PAD, META_GOAL_PAD)

	local tMin, tMax = 0, 1
	local axes = {
		{ localP0.X, dir.X, half.X },
		{ localP0.Y, dir.Y, half.Y },
		{ localP0.Z, dir.Z, half.Z },
	}

	for _, axis in ipairs(axes) do
		local o, d, h = axis[1], axis[2], axis[3]
		if math.abs(d) < 1e-6 then
			if o < -h or o > h then
				return nil, nil
			end
		else
			local invD = 1 / d
			local t1, t2 = (-h - o) * invD, (h - o) * invD
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			if t1 > tMin then tMin = t1 end
			if t2 < tMax then tMax = t2 end
			if tMin > tMax then return nil, nil end
		end
	end

	if tMin >= 0 and tMin <= 1 then
		local hit = p0:Lerp(p1, tMin)
		local back = dir.Magnitude > 1e-4 and -box.cframe:VectorToWorldSpace(dir).Unit or Vector3.zero
		return tMin, hit + back * META_SURFACE_OFFSET
	end

	return nil, nil
end

local function RaycastExcludingBall(origin: Vector3, delta: Vector3, football: Instance): RaycastResult?
	if not MetaRayParams or not MetaFolder then
		return nil
	end

	local filter = { MetaFolder }
	local curOrigin = origin
	local curDelta = delta

	for _ = 1, 4 do
		MetaRayParams.FilterDescendantsInstances = filter
		local hit = Workspace:Raycast(curOrigin, curDelta, MetaRayParams)
		if not hit then
			return nil
		end
		if not IsBallInstance(hit.Instance, football) then
			return hit
		end

		local dist = (hit.Position - curOrigin).Magnitude
		local step = math.min(dist + 0.05, curDelta.Magnitude)
		curOrigin = curOrigin + curDelta.Unit * step
		curDelta = (origin + delta) - curOrigin
		if curDelta.Magnitude < 0.01 then
			return nil
		end
		table.insert(filter, hit.Instance)
	end

	return nil
end

local function StartMetavision()
	StopMetavision()

	local folder = Workspace:FindFirstChild("MetavisionTrajectory")
	if folder then
		folder:Destroy()
	end

	folder = Instance.new("Folder")
	folder.Name = "MetavisionTrajectory"
	folder.Parent = Workspace
	MetaFolder = folder

	MetaRayParams = RaycastParams.new()
	MetaRayParams.FilterType = Enum.RaycastFilterType.Exclude

	for i = 1, META_SEGMENTS do
		local cyl = Instance.new("Part")
		cyl.Name = "MetaCyl_" .. i
		cyl.Shape = Enum.PartType.Cylinder
		cyl.Anchored = true
		cyl.CanCollide = false
		cyl.CanQuery = false
		cyl.CanTouch = false
		cyl.CastShadow = false
		cyl.Material = Enum.Material.Neon
		cyl.Color = META_COLOR
		cyl.Transparency = 1
		cyl.Size = Vector3.new(1, META_DIAMETER, META_DIAMETER)
		cyl.Parent = folder
		MetaCylinders[i] = cyl
	end

	MetaConnection = RunService.RenderStepped:Connect(function(dt)
		if not Toggles.Metavision or not Toggles.Metavision.Value then
			HideMetavisionTube()
			return
		end

		local football = Workspace:FindFirstChild("Football")
		if not football then
			MetaSmoothedVel = nil
			HideMetavisionTube()
			return
		end

		local trackPart = football:FindFirstChild("Hitbox")
			or (football:IsA("BasePart") and football or football.PrimaryPart)
		if not trackPart or not trackPart:IsA("BasePart") then
			HideMetavisionTube()
			return
		end

		local pos = trackPart.Position
		local rawVel = trackPart.AssemblyLinearVelocity
		if META_VEL_SMOOTH > 0 then
			local alpha = math.clamp(dt * (META_VEL_SMOOTH * 25), 0, 1)
			MetaSmoothedVel = MetaSmoothedVel and MetaSmoothedVel:Lerp(rawVel, alpha) or rawVel
		else
			MetaSmoothedVel = rawVel
		end
		local vel = MetaSmoothedVel
		local angVel = trackPart.AssemblyAngularVelocity
		local speed = vel.Magnitude

		if speed < META_MIN_SPEED then
			HideMetavisionTube()
			return
		end

		local radius = math.max(trackPart.Size.X, trackPart.Size.Y, trackPart.Size.Z) * 0.5
		local groundRay = RaycastExcludingBall(
			pos - Vector3.new(0, radius * 0.5, 0),
			Vector3.new(0, -META_GROUND_CHECK_DIST, 0),
			football
		)
		local isOnGround = groundRay ~= nil and math.abs(vel.Y) < 4.5

		if META_HIDE_ON_GROUND_SLIDE and isOnGround then
			HideMetavisionTube()
			return
		end

		local goalBoxes = GetGoalBoxes()
		local curPos = pos + vel.Unit * math.min(radius + 0.2, speed * META_TIME_STEP * 0.5)
		local curVel = vel
		local gravity = Vector3.new(0, -Workspace.Gravity * META_GRAVITY_SCALE, 0)
		local dragFactor = META_DRAG_PER_SECOND > 0 and math.exp(-META_DRAG_PER_SECOND * META_TIME_STEP) or 1
		local stopped = false

		for i = 1, META_SEGMENTS do
			local cyl = MetaCylinders[i]
			if stopped then
				cyl.Transparency = 1
				continue
			end

			local accel = gravity + angVel:Cross(curVel) * META_MAGNUS_STRENGTH
			local nextVel = (curVel + accel * META_TIME_STEP) * dragFactor
			local candPos = curPos + curVel * META_TIME_STEP + 0.5 * accel * (META_TIME_STEP ^ 2)

			local rayHit = RaycastExcludingBall(curPos, candPos - curPos, football)
			local bestT = math.huge
			local nextPos = candPos
			local hitSomething = false

			if rayHit then
				local segLen = (candPos - curPos).Magnitude
				bestT = segLen > 1e-4 and ((rayHit.Position - curPos).Magnitude / segLen) or 0
				nextPos = rayHit.Position + rayHit.Normal * META_SURFACE_OFFSET
				hitSomething = true
			end

			for _, box in ipairs(goalBoxes) do
				local tGoal, hitGoalPos = IntersectSegmentGoalBox(curPos, candPos, box)
				if tGoal and hitGoalPos and tGoal < bestT then
					bestT = tGoal
					nextPos = hitGoalPos
					hitSomething = true
				end
			end

			local delta = nextPos - curPos
			local dist = delta.Magnitude
			if dist > 0.08 then
				local mid = curPos + delta * 0.5
				cyl.Size = Vector3.new(dist, META_DIAMETER, META_DIAMETER)
				cyl.CFrame = CFrame.lookAt(mid, nextPos) * CFrame.Angles(0, 0, math.pi / 2)
				cyl.Transparency = 0.12 + (i / META_SEGMENTS) * 0.45
			else
				cyl.Transparency = 1
			end

			curPos = nextPos
			curVel = nextVel

			if hitSomething then
				stopped = true
			end
		end
	end)
end

Ball:AddSlider("MetavisionDiameter", {
	Text = "Metavision Width",
	Default = 1.35,
	Min = 0.4,
	Max = 3.0,
	Rounding = 2,
	Callback = function(value)
		META_DIAMETER = value
	end,
})

Ball:AddToggle("Metavision", {
	Text = "Metavision Cylinder",
	Default = false,
	Callback = function(value)
		if value then
			StartMetavision()
			Notify("Metavision", "Enabled")
		else
			StopMetavision()
			Notify("Metavision", "Disabled")
		end
	end,
})


--==================================================
-- AUTO DRIBBLE
--==================================================

local AutoDribbleConnection
local AutoDribbleCharacterConnection
local AutoDribbleLastTrigger = 0
local AutoDribbleActiveTrack = nil

local AutoDribbleRange = 30
local AUTO_Dribble_COOLDOWN = 0.65

local function NormalizeAnimId(raw)
    if type(raw) == "table" then
        raw = raw[1] or raw.Default or raw.Main
    end
    if type(raw) == "number" then
        return "rbxassetid://" .. tostring(raw)
    end
    if type(raw) == "string" and raw ~= "" then
        if raw:match("^rbxassetid://") or raw:match("^http") then
            return raw
        end
        return "rbxassetid://" .. raw
    end
    return nil
end

local function StartAutoDribble()
    if AutoDribbleConnection then
        AutoDribbleConnection:Disconnect()
    end

    local success, result = pcall(function()
        local Knit = ReplicatedStorage.Packages.Knit
        local BallService = Knit.Services.BallService
        local DribbleRemote = BallService.RE.Dribble

        local Animations = require(ReplicatedStorage.Assets.Animations)

        local Character
        local Root
        local Humanoid
        local Animator

        local function BindCharacter(character)
            Character = character
            Root = character:WaitForChild("HumanoidRootPart")
            Humanoid = character:WaitForChild("Humanoid")
            Animator = Humanoid:FindFirstChildOfClass("Animator")
                or Instance.new("Animator", Humanoid)
            AutoDribbleActiveTrack = nil
        end

        if Player.Character then
            BindCharacter(Player.Character)
        end

        if AutoDribbleCharacterConnection then
            AutoDribbleCharacterConnection:Disconnect()
        end

        AutoDribbleCharacterConnection =
            Player.CharacterAdded:Connect(BindCharacter)

        local function GetDribbleAnimation(style)
            local dribbles = Animations and Animations.Dribbles
            if not dribbles or not style then
                return nil
            end

            local rawEntry = dribbles[style]
                or dribbles[tostring(style)]
                or dribbles.Default
            local animId = NormalizeAnimId(rawEntry)
            if not animId or not Animator then
                return nil
            end

            local animation = Instance.new("Animation")
            animation.AnimationId = animId

            local ok, track = pcall(function()
                return Animator:LoadAnimation(animation)
            end)
            if ok and track then
                track.Priority = Enum.AnimationPriority.Action4
                return track
            end
            return nil
        end

        local function IsSliding(player)
            if player == Player or not player.Character then
                return false
            end

            local character = player.Character
            local values = character:FindFirstChild("Values")
            local sliding = values and values:FindFirstChild("Sliding")
            local humanoid = character:FindFirstChildOfClass("Humanoid")

            return (sliding and sliding.Value)
                or (
                    humanoid
                    and humanoid.MoveDirection.Magnitude > 0
                    and humanoid.WalkSpeed == 0
                )
        end

        local function IsEnemy(player)
            return Player.Team
                and player.Team
                and Player.Team ~= player.Team
        end

        local function Dribble(distance)
            if not Character
                or not Root
                or not Character:FindFirstChild("Values") then
                return
            end

            local values = Character.Values
            local hasBall = values:FindFirstChild("HasBall")

            if not hasBall or not hasBall.Value then
                return
            end

            local now = os.clock()
            if now - AutoDribbleLastTrigger < AUTO_Dribble_COOLDOWN then
                return
            end
            AutoDribbleLastTrigger = now

            DribbleRemote:FireServer()

            local stats = Player:FindFirstChild("PlayerStats")
            local style = stats and stats:FindFirstChild("Style")

            if style then
                local animation = GetDribbleAnimation(style.Value)

                if animation then
                    if AutoDribbleActiveTrack and AutoDribbleActiveTrack.IsPlaying then
                        pcall(function() AutoDribbleActiveTrack:Stop(0.05) end)
                    end
                    AutoDribbleActiveTrack = animation
                    animation:Play(0.05, 1, math.clamp(1 + (10 - distance) / 10, 1, 2))
                end
            end

            local football = Workspace:FindFirstChild("Football")

            if football then
                football.AssemblyLinearVelocity = Vector3.zero
                football.CFrame = Root.CFrame * CFrame.new(0, -2.5, 0)
            end
        end

        AutoDribbleConnection = RunService.Heartbeat:Connect(function()
            if not Toggles.AutoDribble or not Toggles.AutoDribble.Value then
                return
            end

            if not Character or not Root or not Root.Parent then
                return
            end

            for _, otherPlayer in ipairs(Players:GetPlayers()) do
                if IsEnemy(otherPlayer) and IsSliding(otherPlayer) then
                    local enemyRoot = otherPlayer.Character
                        and otherPlayer.Character:FindFirstChild("HumanoidRootPart")

                    if enemyRoot then
                        local distance = (enemyRoot.Position - Root.Position).Magnitude

                        if distance < AutoDribbleRange then
                            Dribble(distance)
                            break
                        end
                    end
                end
            end
        end)
    end)

    if not success then
        Notify("Auto Dribble Error", tostring(result))
    else
        Notify("Auto Dribble", "Enabled")
    end
end

local function StopAutoDribble()
    if AutoDribbleConnection then
        AutoDribbleConnection:Disconnect()
        AutoDribbleConnection = nil
    end

    if AutoDribbleCharacterConnection then
        AutoDribbleCharacterConnection:Disconnect()
        AutoDribbleCharacterConnection = nil
    end

    if AutoDribbleActiveTrack then
        pcall(function() AutoDribbleActiveTrack:Stop(0.1) end)
        AutoDribbleActiveTrack = nil
    end
end

Ball:AddSlider("AutoDribbleRange", {
    Text = "Auto Dribble Range",
    Default = 30,
    Min = 5,
    Max = 60,
    Rounding = 0,

    Callback = function(value)
        AutoDribbleRange = value
    end,
})

Ball:AddToggle("AutoDribble", {
    Text = "Auto Dribble",
    Default = false,

    Callback = function(value)
        if value then
            StartAutoDribble()
        else
            StopAutoDribble()
            Notify("Auto Dribble", "Disabled")
        end
    end,
})

--==================================================
-- ABILITY COOLDOWN
--==================================================

local CooldownOriginals = nil
local CooldownEnabled = false

local function EnableAbilityCooldown()
    if CooldownOriginals then
        return
    end

    local success, err = pcall(function()
        local Controllers = ReplicatedStorage:WaitForChild("Controllers")
        local AbilityController = require(Controllers.AbilityController)

        local legacy = AbilityController.legacy
        local legacyFunctions = require(
            Controllers.AbilityController.LegacyFunctions
        )

        local originalAbilityCooldown = legacy.AbilityCooldown
        local originalLegacyCooldown = legacyFunctions.AbilityCooldown

        CooldownOriginals = {
            Legacy = legacy,
            LegacyFunctions = legacyFunctions,
            OriginalAbilityCooldown = originalAbilityCooldown,
            OriginalLegacyCooldown = originalLegacyCooldown,
            AbilityValues = {},
        }

        legacy.AbilityCooldown = function(self, name, ...)
            return originalAbilityCooldown(self, name, 0, ...)
        end

        legacyFunctions.AbilityCooldown = function(a, b, c, d, ...)
            return originalLegacyCooldown(a, b, c, 0, ...)
        end

        for _, number in ipairs({"One", "Two", "Three"}) do
            CooldownOriginals.AbilityValues[number] =
                legacy["Ability" .. number]

            legacy["Ability" .. number] = 0
            legacy:AbilityCooldown(
                string.gsub(number, "One", "1")
                    :gsub("Two", "2")
                    :gsub("Three", "3"),
                0
            )
        end
    end)

    if not success then
        CooldownOriginals = nil
        Notify("Cooldown Error", tostring(err))
    else
        Notify("Ability Cooldown", "Enabled")
    end
end

local function DisableAbilityCooldown()
    if not CooldownOriginals then
        return
    end

    pcall(function()
        local originals = CooldownOriginals

        originals.Legacy.AbilityCooldown =
            originals.OriginalAbilityCooldown

        originals.LegacyFunctions.AbilityCooldown =
            originals.OriginalLegacyCooldown

        for number, value in pairs(originals.AbilityValues) do
            originals.Legacy["Ability" .. number] = value
        end
    end)

    CooldownOriginals = nil
    Notify("Ability Cooldown", "Restored original functions")
end

Ball:AddToggle("AbilityCooldown", {
    Text = "Ability CD",
    Default = false,

    Callback = function(value)
        if value then
            EnableAbilityCooldown()
        else
            DisableAbilityCooldown()
        end
    end,
})

--==================================================
-- HITBOX SYSTEM
--==================================================

local HitboxSize = 10
local HitboxConnection

local TrackedHitbox = nil
local TrackedOutline = nil
local TrackedFootball = nil
local OriginalBallSize = nil
local TrackedBallPart = nil

local HITBOX_OUTLINE_NAME = "HitboxCyanOutline"
local HITBOX_OUTLINE_COLOR = Color3.fromRGB(0, 255, 255)

local function GetFootballFromRoot(root)
	if not root then return nil end
	if root.Name == "Football" then return root end
	return root:FindFirstChild("Football", true)
end

local function FindFootball()
	local football = Workspace:FindFirstChild("Football")
	if football then return football end

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character then
			football = GetFootballFromRoot(character)
			if football then return football end
		end
	end
	return nil
end

local function GetBallVisualPart(football)
	if not football then return nil end
	if football:IsA("BasePart") and football.Name ~= "Hitbox" then
		return football
	end
	for _, desc in ipairs(football:GetDescendants()) do
		if desc:IsA("BasePart") and desc.Name ~= "Hitbox" then
			return desc
		end
	end
	return nil
end

local function GetFootballHitbox(football)
	if not football then return nil end

	-- Capture the ball's normal size once without ever resizing it as a fallback.
	local ballPart = GetBallVisualPart(football)
	if ballPart and ballPart ~= TrackedBallPart then
		TrackedBallPart = ballPart
		OriginalBallSize = ballPart.Size
	end

	if football:IsA("BasePart") and football.Name == "Hitbox" then
		return football
	end

	local hitbox = football:FindFirstChild("Hitbox", true)
	if hitbox and hitbox:IsA("BasePart") then
		return hitbox
	end

	return nil
end

local function RestoreBallSize()
	if TrackedBallPart and TrackedBallPart.Parent and OriginalBallSize then
		if TrackedBallPart.Size ~= OriginalBallSize then
			TrackedBallPart.Size = OriginalBallSize
		end
	end
end

local function LocateHitbox(forceScan)
	if not forceScan and TrackedFootball and TrackedFootball.Parent then
		local cached = GetFootballHitbox(TrackedFootball)
		if cached and cached.Parent then
			TrackedHitbox = cached
			return cached
		end
	end

	local football = FindFootball()
	TrackedFootball = football
	TrackedHitbox = GetFootballHitbox(football)
	return TrackedHitbox
end

local function ApplyHitboxOutline(hitbox)
	if not hitbox or not hitbox.Parent then return end
	local outline = hitbox:FindFirstChild(HITBOX_OUTLINE_NAME)
	if not outline or not outline:IsA("SelectionBox") then
		if outline then outline:Destroy() end
		outline = Instance.new("SelectionBox")
		outline.Name = HITBOX_OUTLINE_NAME
		outline.LineThickness = 0.08
		outline.SurfaceTransparency = 1
		outline.Parent = hitbox
	end
	outline.Adornee = hitbox
	outline.Color3 = HITBOX_OUTLINE_COLOR
	outline.Visible = true
	TrackedOutline = outline
end

local function ApplyHitbox()
	local hitbox = LocateHitbox(false)
	if not hitbox or hitbox.Name ~= "Hitbox" then return end
	local targetSize = Vector3.new(HitboxSize, HitboxSize, HitboxSize)
	if hitbox.Size ~= targetSize then
		hitbox.Size = targetSize
	end
	RestoreBallSize()
	ApplyHitboxOutline(hitbox)
end

local function StartHitbox()
	if HitboxConnection then HitboxConnection:Disconnect() end
	TrackedFootball, TrackedHitbox, TrackedOutline = nil, nil, nil
	ApplyHitbox()
	HitboxConnection = RunService.Heartbeat:Connect(function()
		if not Toggles.HitboxEnabled or not Toggles.HitboxEnabled.Value then return end
		if not TrackedFootball or not TrackedFootball.Parent
			or not TrackedHitbox or not TrackedHitbox.Parent
			or not TrackedHitbox:IsDescendantOf(TrackedFootball) then
			TrackedFootball, TrackedHitbox = nil, nil
			LocateHitbox(true)
		end
		ApplyHitbox()
	end)
	Notify("Hitbox", "Enabled")
end

local function StopHitbox()
	if HitboxConnection then HitboxConnection:Disconnect(); HitboxConnection = nil end
	if TrackedOutline and TrackedOutline.Parent then TrackedOutline:Destroy() end
	RestoreBallSize()
	TrackedOutline, TrackedHitbox, TrackedFootball, TrackedBallPart, OriginalBallSize = nil, nil, nil, nil, nil
	Notify("Hitbox", "Disabled")
end

local function FixHitbox()
	if TrackedOutline and TrackedOutline.Parent then TrackedOutline:Destroy() end
	TrackedFootball, TrackedHitbox = nil, nil
	local hitbox = LocateHitbox(true)
	if not hitbox or hitbox.Name ~= "Hitbox" then
		Notify("Fix Hitbox", "Live football hitbox not found; try again when the ball is active")
		return
	end
	hitbox.Size = Vector3.new(HitboxSize, HitboxSize, HitboxSize)
	RestoreBallSize()
	ApplyHitboxOutline(hitbox)
	Notify("Fix Hitbox", "Rescanned the current football and refreshed its hitbox")
end

Hitbox:AddSlider("HitboxSize", {
	Text = "Hitbox Size",
	Default = 10,
	Min = 2.5,
	Max = 20,
	Rounding = 1,

	Callback = function(value)
		HitboxSize = value

		if Toggles.HitboxEnabled and Toggles.HitboxEnabled.Value then
			ApplyHitbox()
		end
	end,
})

Hitbox:AddToggle("HitboxEnabled", {
	Text = "Enable Hitbox",
	Default = false,

	Callback = function(value)
		if value then
			StartHitbox()
		else
			StopHitbox()
		end
	end,
})

Hitbox:AddButton({
	Text = "Fix Hitbox",
	Func = function()
		FixHitbox()
	end,

	Tooltip = "Rescans the football, reapplies its size and recreates the cyan outline.",
})

--==================================================
-- LOCAL PLAYER: FREECAM + FIX CAMERA
--==================================================

local FreecamEnabled = false
local FreecamConnections = {}
local FreecamPart = nil
local FreecamSavedType = nil
local FreecamSavedSubject = nil
local FreecamButtonGui = nil
local FreecamButtonEnabled = false

local function DisconnectFreecamConnections()
    for _, connection in ipairs(FreecamConnections) do
        if connection then connection:Disconnect() end
    end
    table.clear(FreecamConnections)
end

local function StopFreecam()
    FreecamEnabled = false
    DisconnectFreecamConnections()
    if FreecamPart then FreecamPart:Destroy(); FreecamPart = nil end

    local camera = Workspace.CurrentCamera
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root then root.Anchored = false end
    if camera then
        camera.CameraType = FreecamSavedType or Enum.CameraType.Custom
        camera.CameraSubject = humanoid or root
    end
    FreecamSavedType, FreecamSavedSubject = nil, nil
end

local function StartFreecam()
    if FreecamEnabled then return end
    local camera = Workspace.CurrentCamera
    local character = Player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not camera or not root then
        Notify("Freecam", "Character or camera is unavailable")
        return
    end

    FreecamEnabled = true
    FreecamSavedType = camera.CameraType
    FreecamSavedSubject = camera.CameraSubject
    local camPart = Instance.new("Part")
    camPart.Name = "LocalFreecamSubject"
    camPart.Size = Vector3.new(1, 1, 1)
    camPart.Transparency = 1
    camPart.Anchored = true
    camPart.CanCollide = false
    camPart.CanTouch = false
    camPart.CanQuery = false
    camPart.CFrame = camera.CFrame
    camPart.Parent = Workspace
    FreecamPart = camPart

    root.Anchored = true
    camera.CameraType = Enum.CameraType.Custom
    camera.CameraSubject = camPart

    local keys = {w=false, a=false, s=false, d=false, up=false, down=false}
    local smoothed = Vector3.zero
    table.insert(FreecamConnections, RunService.RenderStepped:Connect(function(dt)
        if not FreecamEnabled or not camPart.Parent then return end
        local currentCamera = Workspace.CurrentCamera
        if not currentCamera then return end
        local x = (keys.d and 1 or 0) - (keys.a and 1 or 0)
        local z = (keys.s and 1 or 0) - (keys.w and 1 or 0)
        local y = (keys.up and 1 or 0) - (keys.down and 1 or 0)
        local input = Vector3.new(x, y, z)
        if input.Magnitude > 1 then input = input.Unit end
        local target = input * 35
        smoothed = smoothed:Lerp(target, math.clamp(dt * 8, 0, 1))
        local look = currentCamera.CFrame.LookVector
        local right = currentCamera.CFrame.RightVector
        local move = right * smoothed.X + look * -smoothed.Z + Vector3.yAxis * smoothed.Y
        camPart.CFrame = CFrame.lookAt(camPart.Position + move * dt, camPart.Position + move * dt + look)
        currentCamera.CameraSubject = camPart
    end))
    table.insert(FreecamConnections, UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        local key = input.KeyCode
        if key == Enum.KeyCode.W then keys.w = true
        elseif key == Enum.KeyCode.A then keys.a = true
        elseif key == Enum.KeyCode.S then keys.s = true
        elseif key == Enum.KeyCode.D then keys.d = true
        elseif key == Enum.KeyCode.Space or key == Enum.KeyCode.E then keys.up = true
        elseif key == Enum.KeyCode.LeftControl or key == Enum.KeyCode.Q then keys.down = true end
    end))
    table.insert(FreecamConnections, UserInputService.InputEnded:Connect(function(input)
        local key = input.KeyCode
        if key == Enum.KeyCode.W then keys.w = false
        elseif key == Enum.KeyCode.A then keys.a = false
        elseif key == Enum.KeyCode.S then keys.s = false
        elseif key == Enum.KeyCode.D then keys.d = false
        elseif key == Enum.KeyCode.Space or key == Enum.KeyCode.E then keys.up = false
        elseif key == Enum.KeyCode.LeftControl or key == Enum.KeyCode.Q then keys.down = false end
    end))
    Notify("Freecam", "Enabled")
end

local function FixCamera()
    if FreecamEnabled then StopFreecam() end
    local camera = Workspace.CurrentCamera
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root then root.Anchored = false end
    if camera then
        camera.CameraType = Enum.CameraType.Custom
        camera.CameraSubject = humanoid or root
    end
    Notify("Fix Cam", "Camera restored to your character")
end

local function RemoveFreecamButton()
    if FreecamButtonGui then FreecamButtonGui:Destroy(); FreecamButtonGui = nil end
end

local function CreateFreecamButton()
    RemoveFreecamButton()
    local playerGui = Player:FindFirstChildOfClass("PlayerGui")
    if not playerGui then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "UltimateFreecamButton"
    gui.ResetOnSpawn = false
    gui.Parent = playerGui
    local button = Instance.new("TextButton")
    button.Name = "ToggleFreecam"
    button.Size = UDim2.fromOffset(125, 42)
    button.Position = UDim2.new(1, -145, 0.55, 0)
    button.BackgroundColor3 = Color3.fromRGB(28, 28, 35)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Text = "Freecam: OFF"
    button.TextSize = 14
    button.Font = Enum.Font.GothamSemibold
    button.Parent = gui
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 8); corner.Parent = button
    local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(0, 200, 255); stroke.Thickness = 1.2; stroke.Parent = button
    button.Activated:Connect(function()
        if FreecamEnabled then
            StopFreecam(); button.Text = "Freecam: OFF"
        else
            StartFreecam(); button.Text = FreecamEnabled and "Freecam: ON" or "Freecam: OFF"
        end
    end)
    FreecamButtonGui = gui
end

LocalPlayerGroup:AddToggle("Freecam", {
    Text = "Freecam", Default = false,
    Callback = function(value)
        if value then StartFreecam() else StopFreecam() end
    end,
})

LocalPlayerGroup:AddToggle("FreecamButton", {
    Text = "Freecam (Button)", Default = false,
    Callback = function(value)
        FreecamButtonEnabled = value
        if value then CreateFreecamButton() else RemoveFreecamButton(); StopFreecam() end
    end,
})

LocalPlayerGroup:AddButton({
    Text = "Fix Cam",
    Func = function()
        FixCamera()
        if Toggles.Freecam then Toggles.Freecam:SetValue(false) end
    end,
    Tooltip = "Instantly restores the camera to your character.",
})


--==================================================
-- AUTO DIVE (GOALIE SECTION)
--==================================================
local AutoDiveConnection = nil
local AutoDiveCharacterConnection = nil
local AutoDiveBusy = false
local AutoDiveReadyAt = 0
local AutoDiveActiveUntil = 0
local AutoDiveHangUntil = 0
local AutoDiveFollowThroughUntil = 0
local AutoDiveStartedAt = 0
local AutoDiveDiveDir = Vector3.zero
local AutoDiveTarget = nil
local AutoDiveBallPart = nil
local AutoDiveAnimationTrack = nil
local AutoDiveBurstApplied = false
local AutoDiveHadBallInWorkspace = false
local AutoDiveCurrentBurstSpeed = 125
local AutoDiveCurrentMinSpeed = 45
local AutoDiveInitialGoalDist = math.huge
local AutoDiveInitialGoalCenter = nil
local AutoDiveIsFrontDive = false

local AutoStealConnection = nil
local AutoStealBusy = false
local AutoStealTarget = nil
local AutoStealStartedAt = 0
local AutoStealAnimationTrack = nil
local AutoStealLastHasBall = false

local AUTO_DIVE_MAX_RANGE = 55
local AUTO_DIVE_TRIGGER_RANGE = 30
local AUTO_DIVE_BURST_SPEED = 125
local AUTO_DIVE_MIN_SPEED = 45
local AUTO_DIVE_HOP_VELOCITY = 26
local AUTO_DIVE_MAX_TIME = 0.95
local AUTO_DIVE_AIR_HANG_MIN = 0.25
local AUTO_DIVE_AIR_HANG_MAX = 0.50
local AUTO_DIVE_BALL_LOCK_TIME = 0.50
local AUTO_DIVE_PING_OVERSHOOT = 5.5
local AUTO_DIVE_FOLLOWTHROUGH_TIME = 0.22
local AUTO_DIVE_FOLLOWTHROUGH_SPEED = 48
local AUTO_DIVE_COOLDOWN = 2.50
local AUTO_DIVE_NO_CD_COOLDOWN = 0.30
local AUTO_DIVE_MIN_APPROACH = 0.12
local AUTO_DIVE_GOAL_CLEARANCE = 1.6
local AUTO_DIVE_MIN_LATERAL_RATIO = 0.78
local AUTO_DIVE_MAX_FORWARD_RATIO = 0.45
local AUTO_DIVE_REQUIRE_GK_STATE = true
local AUTO_DIVE_FRONT_DOT = 0.55

local ANTI_JUKE_MIN_SPEED = 36
local ANTI_JUKE_ENEMY_BALL_DIST = 11.5
local ANTI_JUKE_STRONG_OVERRIDE_SPEED = 55

local AUTO_DIVE_REBOUND_GOAL_MARGIN = 6.0
local AUTO_DIVE_REBOUND_AWAY_DOT = -0.20

local AUTO_DIVE_FAST_BALL_SPEED = 65
local AUTO_DIVE_FAST_MAX_RANGE = 80
local AUTO_DIVE_FAST_TRIGGER_RANGE = 45
local AUTO_DIVE_FAST_BURST_SPEED = 160
local AUTO_DIVE_FAST_MIN_SPEED = 62

local AUTO_STEAL_RANGE = 18
local AUTO_STEAL_LOCK_TIME = 0.40
local AUTO_STEAL_TURN_TIME = 0.18
local AUTO_STEAL_MAX_OUT = 0.35

local DIVE_ANIM_RIGHT = "18694492159"
local DIVE_ANIM_LEFT = "18694489186"
local DIVE_ANIM_FRONT = "18694494525"

local DiveSpeedMultiplier = 1

local function GetActiveDiveCooldown()
	if Toggles.AutoDiveNoCD and Toggles.AutoDiveNoCD.Value then
		return AUTO_DIVE_NO_CD_COOLDOWN
	end
	return AUTO_DIVE_COOLDOWN
end

local function IsLikelyJuke(ballPart, speed)
	if not (Toggles.AntiJuke and Toggles.AntiJuke.Value) then
		return false
	end
	if speed >= ANTI_JUKE_STRONG_OVERRIDE_SPEED then
		return false
	end
	if speed < ANTI_JUKE_MIN_SPEED then
		return true
	end
	for _, otherPlayer in ipairs(Players:GetPlayers()) do
		if otherPlayer \~= Player and otherPlayer.Character then
			local isEnemy = (not Player.Team or not otherPlayer.Team) or (Player.Team \~= otherPlayer.Team)
			if isEnemy then
				local enemyRoot = otherPlayer.Character:FindFirstChild("HumanoidRootPart")
				if enemyRoot and (enemyRoot.Position - ballPart.Position).Magnitude <= ANTI_JUKE_ENEMY_BALL_DIST then
					return true
				end
			end
		end
	end
	return false
end

local function GetAutoDiveState()
	local charFolder = Workspace:FindFirstChild(Player.Name)
	local values = (charFolder and charFolder:FindFirstChild("Values"))
		or (Player.Character and Player.Character:FindFirstChild("Values"))
		or Player:FindFirstChild("Values")
	if not values then
		return false, not AUTO_DIVE_REQUIRE_GK_STATE, not AUTO_DIVE_REQUIRE_GK_STATE, not AUTO_DIVE_REQUIRE_GK_STATE
	end
	local hasBall = values:FindFirstChild("HasBall")
	local goalie = values:FindFirstChild("Goalie")
	local penalty = values:FindFirstChild("IsInPenalty")
	local smallBox = values:FindFirstChild("IsInSmallBox")
	local hb = hasBall and hasBall.Value == true or false
	if not AUTO_DIVE_REQUIRE_GK_STATE then
		return hb, true, true, true
	end
	local gk = goalie and goalie.Value == true or false
	local pen = penalty and penalty.Value == true or false
	local box = smallBox and smallBox.Value == true or false
	return hb, gk, pen, box
end

local function GetAutoDiveFootball()
	local football = Workspace:FindFirstChild("Football")
	if not football then
		return nil, nil, false
	end
	local part = (football:IsA("Model") and football:FindFirstChild("Hitbox", true))
		or (football:IsA("BasePart") and football)
		or football.PrimaryPart
		or football:FindFirstChildWhichIsA("BasePart", true)
	if part and part:IsA("BasePart") then
		return football, part, true
	end
	return nil, nil, false
end

local function GetAutoDiveGoalBoxes()
	local boxes = {}
	local goalsFolder = Workspace:FindFirstChild("Goals")
	if not goalsFolder then return boxes end
	for _, name in ipairs({ "Away", "Home" }) do
		local goal = goalsFolder:FindFirstChild(name)
		if goal then
			if goal:IsA("BasePart") then
				table.insert(boxes, { cframe = goal.CFrame, size = goal.Size })
			elseif goal:IsA("Model") then
				local cf, size = goal:GetBoundingBox()
				table.insert(boxes, { cframe = cf, size = size })
			end
		end
	end
	return boxes
end

local function GetNearestGoalCenter(fromPos, goalBoxes)
	local bestPos = nil
	local bestDist = math.huge
	for _, box in ipairs(goalBoxes) do
		local pos = box.cframe.Position
		local d = (pos - fromPos).Magnitude
		if d < bestDist then
			bestDist = d
			bestPos = pos
		end
	end
	return bestPos, bestDist
end

local function IsReboundingAwayFromGoal(ballPart, goalBoxes, initialGoalPos, initialGoalDist)
	if #goalBoxes == 0 then
		return false
	end
	local vel = ballPart.AssemblyLinearVelocity
	local speed = vel.Magnitude
	if speed < 2 then
		return false
	end
	local nearestPos, nearestDist = GetNearestGoalCenter(ballPart.Position, goalBoxes)
	if not nearestPos then
		return false
	end
	if initialGoalDist < math.huge and nearestDist > initialGoalDist + AUTO_DIVE_REBOUND_GOAL_MARGIN then
		return true
	end
	local refGoal = initialGoalPos or nearestPos
	local toGoal = refGoal - ballPart.Position
	if toGoal.Magnitude > 0.01 then
		local approachDot = vel.Unit:Dot(toGoal.Unit)
		if approachDot < AUTO_DIVE_REBOUND_AWAY_DOT then
			return true
		end
	end
	return false
end

local function IntersectGoalPlane(p0, p1, box)
	local lp0 = box.cframe:PointToObjectSpace(p0)
	local lp1 = box.cframe:PointToObjectSpace(p1)
	local dir = lp1 - lp0
	local half = box.size * 0.5 + Vector3.new(0.4, 0.4, 0.4)
	local tMin, tMax = 0, 1
	local axes = {
		{ lp0.X, dir.X, half.X },
		{ lp0.Y, dir.Y, half.Y },
		{ lp0.Z, dir.Z, half.Z },
	}
	for _, a in ipairs(axes) do
		local o, d, h = a[1], a[2], a[3]
		if math.abs(d) < 1e-6 then
			if o < -h or o > h then return nil, nil end
		else
			local inv = 1 / d
			local t1, t2 = (-h - o) * inv, (h - o) * inv
			if t1 > t2 then t1, t2 = t2, t1 end
			if t1 > tMin then tMin = t1 end
			if t2 < tMax then tMax = t2 end
			if tMin > tMax then return nil, nil end
		end
	end
	if tMin >= 0 and tMin <= 1 then
		local hit = p0:Lerp(p1, tMin)
		local back = (p0 - p1).Magnitude > 1e-4 and (p0 - p1).Unit or Vector3.zero
		return tMin, hit + back * AUTO_DIVE_GOAL_CLEARANCE
	end
	return nil, nil
end

local function GetPredictedIntercept(ballPart, root, goalBoxes)
	local pos = ballPart.Position
	local vel = ballPart.AssemblyLinearVelocity
	local angVel = ballPart.AssemblyAngularVelocity
	local speed = vel.Magnitude
	if speed < 2 then
		return pos, 0
	end
	local gravScale = (type(GRAVITY_SCALE) == "number") and GRAVITY_SCALE or 0.45
	local magnusStr = (type(MAGNUS_STRENGTH) == "number") and MAGNUS_STRENGTH or 0.02
	local gravity = Vector3.new(0, -Workspace.Gravity * gravScale, 0)
	goalBoxes = goalBoxes or GetAutoDiveGoalBoxes()
	local dt = 0.03
	local maxT = 0.70
	local curPos = pos
	local curVel = vel
	local bestPos = pos
	local bestT = 0
	local bestDist = (pos - root.Position).Magnitude
	local t = 0
	while t < maxT do
		local accel = gravity + angVel:Cross(curVel) * magnusStr
		local nextVel = curVel + accel * dt
		local nextPos = curPos + curVel * dt + 0.5 * accel * (dt * dt)
		t += dt
		for _, box in ipairs(goalBoxes) do
			local tHit, clampedPos = IntersectGoalPlane(curPos, nextPos, box)
			if tHit and clampedPos then
				return clampedPos, math.max(0.03, t - dt + tHit * dt)
			end
		end
		local d = (nextPos - root.Position).Magnitude
		if d < bestDist then
			bestDist = d
			bestPos = nextPos
			bestT = t
		end
		curPos = nextPos
		curVel = nextVel
	end
	return bestPos, bestT
end

local function ComputeLateralDiveDir(root, targetPos)
	local delta = targetPos - root.Position
	local flat = Vector3.new(delta.X, 0, delta.Z)
	if flat.Magnitude < 0.1 then
		return AutoDiveDiveDir.Magnitude > 0.01 and AutoDiveDiveDir or root.CFrame.RightVector
	end
	local localDir = root.CFrame:VectorToObjectSpace(flat.Unit)
	local sideSign = localDir.X >= 0 and 1 or -1
	local clampedZ = math.clamp(localDir.Z, -AUTO_DIVE_MAX_FORWARD_RATIO, AUTO_DIVE_MAX_FORWARD_RATIO)
	local lateralX = math.max(math.abs(localDir.X), AUTO_DIVE_MIN_LATERAL_RATIO) * sideSign
	local biasedLocal = Vector3.new(lateralX, 0, clampedZ).Unit
	return root.CFrame:VectorToWorldSpace(biasedLocal).Unit
end

local function IsBallInFront(root, ballPos)
	local toBall = Vector3.new(ballPos.X - root.Position.X, 0, ballPos.Z - root.Position.Z)
	if toBall.Magnitude < 0.1 then return false end
	return root.CFrame.LookVector:Dot(toBall.Unit) >= AUTO_DIVE_FRONT_DOT
end

local function PlayDiveAnimation(humanoid, root, targetPos, forceFront)
	local localTarget = root.CFrame:PointToObjectSpace(targetPos)
	local animationId
	if forceFront or (math.abs(localTarget.X) < 4 and localTarget.Z < 0) then
		animationId = DIVE_ANIM_FRONT
	else
		animationId = localTarget.X >= 0 and DIVE_ANIM_RIGHT or DIVE_ANIM_LEFT
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://" .. animationId
	local ok, track = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	if ok and track then
		for _, playing in ipairs(animator:GetPlayingAnimationTracks()) do
			if playing \~= track then
				pcall(function() playing:Stop(0) end)
			end
		end
		track.Priority = Enum.AnimationPriority.Action4
		track:Play(0.01, 1, 1.45)
		return track
	end
	return nil
end

local function FireDiveRemote()
	pcall(function()
		local packages = ReplicatedStorage:FindFirstChild("Packages")
		local knit = packages and packages:FindFirstChild("Knit")
		local services = knit and knit:FindFirstChild("Services")
		local ballService = services and services:FindFirstChild("BallService")
		local re = ballService and ballService:FindFirstChild("RE")
		local dive = re and re:FindFirstChild("Dive")
		if dive and dive:IsA("RemoteEvent") then
			dive:FireServer()
		end
	end)
end

local function FireSlideRemote()
	pcall(function()
		local packages = ReplicatedStorage:FindFirstChild("Packages")
		local knit = packages and packages:FindFirstChild("Knit")
		local services = knit and knit:FindFirstChild("Services")
		local ballService = services and services:FindFirstChild("BallService")
		local re = ballService and ballService:FindFirstChild("RE")
		local slide = re and re:FindFirstChild("Slide")
		if slide and slide:IsA("RemoteEvent") then
			slide:FireServer()
		end
	end)
end

local function ApplyDiveVelocity(root, targetPos, isFirstFrame, inAirHang, isFront)
	local delta = targetPos - root.Position
	local flat = Vector3.new(delta.X, 0, delta.Z)
	local dist = flat.Magnitude
	local dir
	if isFront then
		dir = flat.Magnitude > 0.1 and flat.Unit or root.CFrame.LookVector
		AutoDiveDiveDir = dir
	else
		dir = ComputeLateralDiveDir(root, targetPos)
		AutoDiveDiveDir = dir
	end
	local burst = AutoDiveCurrentBurstSpeed * DiveSpeedMultiplier
	local minSpd = AutoDiveCurrentMinSpeed * DiveSpeedMultiplier
	local speed = isFirstFrame
		and math.clamp(dist * 13 * DiveSpeedMultiplier, minSpd, burst)
		or math.clamp(dist * 9.5 * DiveSpeedMultiplier, minSpd * 0.85, burst * 0.92)
	local verticalVel = root.AssemblyLinearVelocity.Y
	if isFirstFrame then
		local heightDiff = math.clamp((targetPos.Y - root.Position.Y) * 1.65, 10, AUTO_DIVE_HOP_VELOCITY)
		verticalVel = math.max(verticalVel, heightDiff)
	elseif inAirHang then
		if verticalVel < 3.5 then
			verticalVel = math.min(verticalVel + 4.0, 4.5)
		end
	end
	root.AssemblyLinearVelocity = Vector3.new(dir.X * speed, verticalVel, dir.Z * speed)
end

local function ResetAutoDiveState(cooldownUntil)
	AutoDiveBusy = false
	AutoDiveTarget = nil
	AutoDiveBallPart = nil
	AutoDiveBurstApplied = false
	AutoDiveHadBallInWorkspace = false
	AutoDiveFollowThroughUntil = 0
	AutoDiveHangUntil = 0
	AutoDiveStartedAt = 0
	AutoDiveInitialGoalDist = math.huge
	AutoDiveInitialGoalCenter = nil
	AutoDiveDiveDir = Vector3.zero
	AutoDiveIsFrontDive = false
	if cooldownUntil then
		AutoDiveReadyAt = cooldownUntil
	end
	if AutoDiveAnimationTrack then
		pcall(function() AutoDiveAnimationTrack:Stop(0.06) end)
		AutoDiveAnimationTrack = nil
	end
end

local function StopAutoDive()
	if AutoDiveConnection then
		AutoDiveConnection:Disconnect()
		AutoDiveConnection = nil
	end
	if AutoDiveCharacterConnection then
		AutoDiveCharacterConnection:Disconnect()
		AutoDiveCharacterConnection = nil
	end
	ResetAutoDiveState(nil)
end

local function GetEnemyWithBallNear(root, maxRange)
	local myTeam = Player.Team
	if not myTeam then return nil, nil end
	for _, other in ipairs(Players:GetPlayers()) do
		if other \~= Player and other.Team and other.Team \~= myTeam and other.Character then
			local char = other.Character
			local hrp = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 then
				local dist = (hrp.Position - root.Position).Magnitude
				if dist <= maxRange then
					local hasFootball = char:FindFirstChild("Football", true)
						or (Workspace:FindFirstChild(other.Name) and Workspace[other.Name]:FindFirstChild("Football", true))
					local values = Workspace:FindFirstChild(other.Name) and Workspace[other.Name]:FindFirstChild("Values")
					local hasBallVal = values and values:FindFirstChild("HasBall")
					local inPenalty = values and values:FindFirstChild("IsInPenalty")
					local hasBall = (hasFootball \~= nil) or (hasBallVal and hasBallVal.Value == true)
					local inBox = inPenalty and inPenalty.Value == true
					if hasBall and inBox then
						return other, hrp
					end
				end
			end
		end
	end
	return nil, nil
end

local function SmoothFaceTarget(root, targetPos, duration)
	local startCF = root.CFrame
	local lookAt = CFrame.lookAt(root.Position, Vector3.new(targetPos.X, root.Position.Y, targetPos.Z))
	local elapsed = 0
	while elapsed < duration do
		local dt = RunService.Heartbeat:Wait()
		elapsed += dt
		local alpha = math.clamp(elapsed / duration, 0, 1)
		root.CFrame = startCF:Lerp(lookAt, alpha)
	end
	root.CFrame = lookAt
end

local function StartAutoSteal()
	if AutoStealConnection then
		AutoStealConnection:Disconnect()
		AutoStealConnection = nil
	end
	AutoStealBusy = false
	AutoStealTarget = nil
	AutoStealStartedAt = 0
	AutoStealLastHasBall = false

	AutoStealConnection = RunService.Heartbeat:Connect(function()
		if not Toggles.AutoSteal or not Toggles.AutoSteal.Value then return end
		local character = Player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then return end

		local hasBall, isGoalie, inPenalty, inSmallBox = GetAutoDiveState()
		local now = os.clock()

		if hasBall then
			AutoStealLastHasBall = true
			if AutoStealBusy then
				AutoStealBusy = false
				AutoStealTarget = nil
				if AutoStealAnimationTrack then
					pcall(function() AutoStealAnimationTrack:Stop(0.05) end)
					AutoStealAnimationTrack = nil
				end
				AutoDiveReadyAt = now + GetActiveDiveCooldown()
			end
			return
		end

		if AutoStealLastHasBall and not hasBall then
			AutoStealLastHasBall = false
		end

		if AutoStealBusy then
			if now - AutoStealStartedAt > AUTO_STEAL_LOCK_TIME then
				AutoStealBusy = false
				AutoStealTarget = nil
				if AutoStealAnimationTrack then
					pcall(function() AutoStealAnimationTrack:Stop(0.05) end)
					AutoStealAnimationTrack = nil
				end
				AutoDiveReadyAt = now + GetActiveDiveCooldown()
				return
			end
			if AutoStealTarget and AutoStealTarget.Parent then
				local targetPos = AutoStealTarget.Position
				local toTarget = Vector3.new(targetPos.X - root.Position.X, 0, targetPos.Z - root.Position.Z)
				if toTarget.Magnitude > 0.1 then
					local walkSpeed = humanoid.WalkSpeed
					if walkSpeed < 8 then walkSpeed = 16 end
					local dir = toTarget.Unit
					root.CFrame = CFrame.lookAt(root.Position, Vector3.new(targetPos.X, root.Position.Y, targetPos.Z))
					root.AssemblyLinearVelocity = Vector3.new(dir.X * walkSpeed * 1.15, root.AssemblyLinearVelocity.Y, dir.Z * walkSpeed * 1.15)
				end
			end
			return
		end

		if AutoDiveBusy then return end
		if now < AutoDiveReadyAt then return end
		if not (isGoalie and inPenalty) then return end

		local enemy, enemyRoot = GetEnemyWithBallNear(root, AUTO_STEAL_RANGE)
		if not enemy or not enemyRoot then return end

		local dist = (enemyRoot.Position - root.Position).Magnitude
		if dist > AUTO_STEAL_RANGE then return end

		AutoStealBusy = true
		AutoStealTarget = enemyRoot
		AutoStealStartedAt = now

		task.spawn(function()
			SmoothFaceTarget(root, enemyRoot.Position, AUTO_STEAL_TURN_TIME)
			if not AutoStealBusy then return end

			local animator = humanoid:FindFirstChildOfClass("Animator")
			if not animator then
				animator = Instance.new("Animator")
				animator.Parent = humanoid
			end
			local anim = Instance.new("Animation")
			anim.AnimationId = "rbxassetid://" .. DIVE_ANIM_FRONT
			local ok, track = pcall(function()
				return animator:LoadAnimation(anim)
			end)
			if ok and track then
				for _, playing in ipairs(animator:GetPlayingAnimationTracks()) do
					pcall(function() playing:Stop(0) end)
				end
				track.Priority = Enum.AnimationPriority.Action4
				track:Play(0.01, 1, 1.35)
				AutoStealAnimationTrack = track
			end

			FireDiveRemote()
			task.wait(0.05)
			FireSlideRemote()

			local diveDir = Vector3.new(enemyRoot.Position.X - root.Position.X, 0, enemyRoot.Position.Z - root.Position.Z)
			if diveDir.Magnitude > 0.1 then
				diveDir = diveDir.Unit
			else
				diveDir = root.CFrame.LookVector
			end
			local burst = 95 * DiveSpeedMultiplier
			root.AssemblyLinearVelocity = Vector3.new(diveDir.X * burst, math.max(root.AssemblyLinearVelocity.Y, 18), diveDir.Z * burst)
		end)
	end)
end

local function StopAutoSteal()
	if AutoStealConnection then
		AutoStealConnection:Disconnect()
		AutoStealConnection = nil
	end
	AutoStealBusy = false
	AutoStealTarget = nil
	if AutoStealAnimationTrack then
		pcall(function() AutoStealAnimationTrack:Stop(0.05) end)
		AutoStealAnimationTrack = nil
	end
end

local function StartAutoDive()
	StopAutoDive()
	AutoDiveReadyAt = 0

	AutoDiveCharacterConnection = Player.CharacterAdded:Connect(function()
		ResetAutoDiveState(nil)
		AutoStealBusy = false
		AutoStealTarget = nil
	end)

	AutoDiveConnection = RunService.Heartbeat:Connect(function()
		if not Toggles.AutoDive or not Toggles.AutoDive.Value then return end

		local character = Player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then return end

		local hasBall, isGoalie, inPenalty, inSmallBox = GetAutoDiveState()
		local now = os.clock()

		if AutoDiveBusy then
			local _, livePart, stillInWorkspace = GetAutoDiveFootball()

			if livePart and livePart.Parent then
				local currentGoalBoxes = GetAutoDiveGoalBoxes()
				if IsReboundingAwayFromGoal(livePart, currentGoalBoxes, AutoDiveInitialGoalCenter, AutoDiveInitialGoalDist) then
					local currentVelocity = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = Vector3.new(currentVelocity.X * 0.20, currentVelocity.Y, currentVelocity.Z * 0.20)
					ResetAutoDiveState(now + GetActiveDiveCooldown())
					return
				end
			end

			if AutoDiveHadBallInWorkspace and not stillInWorkspace and AutoDiveFollowThroughUntil == 0 then
				AutoDiveFollowThroughUntil = now + AUTO_DIVE_FOLLOWTHROUGH_TIME
				AutoDiveActiveUntil = math.max(AutoDiveActiveUntil, AutoDiveFollowThroughUntil)
			end

			if AutoDiveFollowThroughUntil > 0 then
				if now < AutoDiveFollowThroughUntil and AutoDiveDiveDir.Magnitude > 0.01 then
					local fallY = math.min(root.AssemblyLinearVelocity.Y, -6)
					root.AssemblyLinearVelocity = Vector3.new(
						AutoDiveDiveDir.X * AUTO_DIVE_FOLLOWTHROUGH_SPEED,
						fallY,
						AutoDiveDiveDir.Z * AUTO_DIVE_FOLLOWTHROUGH_SPEED
					)
					return
				else
					ResetAutoDiveState(now + GetActiveDiveCooldown())
					return
				end
			end

			if now < AutoDiveActiveUntil then
				local goalBoxes = GetAutoDiveGoalBoxes()
				local canTrackBall = livePart and livePart.Parent
					and not IsReboundingAwayFromGoal(livePart, goalBoxes, AutoDiveInitialGoalCenter, AutoDiveInitialGoalDist)

				if canTrackBall then
					AutoDiveBallPart = livePart
					AutoDiveTarget = GetPredictedIntercept(livePart, root, goalBoxes)
				else
					AutoDiveBallPart = nil
					AutoDiveTarget = nil
				end

				if AutoDiveTarget then
					local elapsed = now - AutoDiveStartedAt
					local finalTarget = AutoDiveTarget
					if canTrackBall and elapsed >= AUTO_DIVE_BALL_LOCK_TIME then
						local pushAlpha = math.clamp((elapsed - AUTO_DIVE_BALL_LOCK_TIME) / 0.25, 0, 1)
						local pushDir = AutoDiveIsFrontDive and AutoDiveDiveDir or ComputeLateralDiveDir(root, AutoDiveTarget)
						finalTarget = finalTarget + pushDir * (AUTO_DIVE_PING_OVERSHOOT * pushAlpha)
					end
					ApplyDiveVelocity(root, finalTarget, not AutoDiveBurstApplied, now < AutoDiveHangUntil, AutoDiveIsFrontDive)
					AutoDiveBurstApplied = true
				end
			else
				ResetAutoDiveState(now + GetActiveDiveCooldown())
			end
			return
		end

		if hasBall or not (isGoalie and inPenalty and inSmallBox) then return end
		if now < AutoDiveReadyAt then return end
		if AutoStealBusy then return end

		local football, ballPart, inWorkspace = GetAutoDiveFootball()
		if not football or not ballPart or not inWorkspace then return end

		local goalBoxes = GetAutoDiveGoalBoxes()
		if IsReboundingAwayFromGoal(ballPart, goalBoxes, nil, math.huge) then return end

		local vel = ballPart.AssemblyLinearVelocity
		local speed = vel.Magnitude
		if speed < 10 then return end
		if IsLikelyJuke(ballPart, speed) then return end

		local isFastShot = speed >= AUTO_DIVE_FAST_BALL_SPEED
		local activeMaxRange = isFastShot and AUTO_DIVE_FAST_MAX_RANGE or AUTO_DIVE_MAX_RANGE
		local activeTriggerRange = isFastShot and AUTO_DIVE_FAST_TRIGGER_RANGE or AUTO_DIVE_TRIGGER_RANGE

		local toPlayer = root.Position - ballPart.Position
		local distance = toPlayer.Magnitude
		if distance > activeMaxRange or distance < 0.01 then return end

		local approaching = vel:Dot(toPlayer.Unit) > speed * AUTO_DIVE_MIN_APPROACH
		if not approaching then return end

		local predicted, tHit = GetPredictedIntercept(ballPart, root, goalBoxes)
		local distToIntercept = (predicted - root.Position).Magnitude

		if distance <= activeTriggerRange
			and distToIntercept <= (isFastShot and 36 or 28)
			and tHit <= (isFastShot and 0.72 or 0.65) then

			if humanoid.FloorMaterial \~= Enum.Material.Air then
				humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			end

			local goalCenter, goalDist = GetNearestGoalCenter(ballPart.Position, goalBoxes)
			local isFront = IsBallInFront(root, ballPart.Position)

			AutoDiveCurrentBurstSpeed = isFastShot and AUTO_DIVE_FAST_BURST_SPEED or AUTO_DIVE_BURST_SPEED
			AutoDiveCurrentMinSpeed = isFastShot and AUTO_DIVE_FAST_MIN_SPEED or AUTO_DIVE_MIN_SPEED

			local extraHang = AUTO_DIVE_AIR_HANG_MIN + math.random() * (AUTO_DIVE_AIR_HANG_MAX - AUTO_DIVE_AIR_HANG_MIN)

			AutoDiveInitialGoalCenter = goalCenter
			AutoDiveInitialGoalDist = goalDist
			AutoDiveTarget = predicted
			AutoDiveBallPart = ballPart
			AutoDiveBusy = true
			AutoDiveBurstApplied = false
			AutoDiveHadBallInWorkspace = true
			AutoDiveFollowThroughUntil = 0
			AutoDiveStartedAt = now
			AutoDiveHangUntil = now + extraHang
			AutoDiveActiveUntil = now + AUTO_DIVE_MAX_TIME + extraHang
			AutoDiveIsFrontDive = isFront

			if isFront then
				local flat = Vector3.new(predicted.X - root.Position.X, 0, predicted.Z - root.Position.Z)
				AutoDiveDiveDir = flat.Magnitude > 0.1 and flat.Unit or root.CFrame.LookVector
			else
				AutoDiveDiveDir = ComputeLateralDiveDir(root, predicted)
			end

			AutoDiveAnimationTrack = PlayDiveAnimation(humanoid, root, predicted, isFront)
			ApplyDiveVelocity(root, predicted, true, true, isFront)
			AutoDiveBurstApplied = true
			FireDiveRemote()
		end
	end)

	Notify("Auto Dive", "Enabled")
end

Goalie:AddSlider("DiveSpeed", {
	Text = "Diving Speed",
	Default = 1,
	Min = 0.5,
	Max = 2.0,
	Rounding = 2,
	Callback = function(value)
		DiveSpeedMultiplier = value
	end,
})

Goalie:AddToggle("AutoDive", {
	Text = "Auto Dive",
	Default = false,
	Callback = function(value)
		if value then
			StartAutoDive()
		else
			StopAutoDive()
			if Toggles.AntiJuke and Toggles.AntiJuke.Value then
				Toggles.AntiJuke:SetValue(false)
			end
			if Toggles.AutoDiveNoCD and Toggles.AutoDiveNoCD.Value then
				Toggles.AutoDiveNoCD:SetValue(false)
			end
			Notify("Auto Dive", "Disabled")
		end
	end,
})

Goalie:AddToggle("AntiJuke", {
	Text = "Anti Juke",
	Default = false,
	Tooltip = "Requires Auto Dive. Prevents diving on weak fake kicks when an enemy is close to the ball.",
	Callback = function(value)
		if value and (not Toggles.AutoDive or not Toggles.AutoDive.Value) then
			if Toggles.AutoDive then
				Toggles.AutoDive:SetValue(true)
			end
		end
		Notify("Anti Juke", value and "Enabled" or "Disabled")
	end,
})

Goalie:AddToggle("AutoDiveNoCD", {
	Text = "No CD",
	Default = false,
	Tooltip = "Removes cooldown for both Auto Dive and Auto Steal",
	Callback = function(value)
		if value and (not Toggles.AutoDive or not Toggles.AutoDive.Value) then
			if Toggles.AutoDive then
				Toggles.AutoDive:SetValue(true)
			end
		end
		Notify("Auto Dive No CD", value and "No CD active" or "Using 2.5s CD")
	end,
})

Goalie:AddToggle("AutoSteal", {
	Text = "Auto Steal",
	Default = false,
	Tooltip = "Locks onto nearby enemy with ball in penalty and front-dives. Shares CD with Auto Dive.",
	Callback = function(value)
		if value then
			StartAutoSteal()
			if not Toggles.AutoDive or not Toggles.AutoDive.Value then
				if Toggles.AutoDive then
					Toggles.AutoDive:SetValue(true)
				end
			end
			Notify("Auto Steal", "Enabled")
		else
			StopAutoSteal()
			Notify("Auto Steal", "Disabled")
		end
	end,
})

--==================================================
-- CUSTOM SKILLS: FIVE PASTED MOVES
--==================================================
do
-- Mirage Return + Ricochet Drive + Pendulum Snap + Fake-Out Switchback + Stratosphere Drop
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer

-- Ankle-Breaker Wall tuning
local AB_TOUCH_DISABLE = 1.2
local AB_MAX_TOTAL_TIME = 11.2 -- Hard cap under 12s (including rebound back)
local AB_MISS_HEIGHT = 10 -- Studs above enemy goal to hit the invisible wall
local AB_JUKE_HEIGHT = 42 -- High bounce over enemy so they can't jump/grab
local AB_JUKE_LAND_DIST = 26 -- Lands far away so they can't slide into it
local AB_AVOID_RADIUS = 14
local AB_AVOID_OFFSET = 28

local ankleSelfBtn: TextButton? = nil
local ankleOtherBtn: TextButton? = nil

local MR_ANIMATION_ID = "rbxassetid://18668827116"
local RD_ANIMATION_ID = "rbxassetid://91664238379501"
local PS_ANIMATION_ID = "rbxassetid://18668827116"
local FS_ANIMATION_ID = "rbxassetid://91664238379501"
local SD_ANIMATION_ID = "rbxassetid://18668827116"
local BALL_NAME = "Football"
local KICK_POWER = 100
local KICK_DIR = Vector3.new(-0.05844176933169365, 0.9848077297210693, -0.16351836919784546)

-- Mirage Return tuning
local MR_TOUCH_DISABLE = 1.5
local MR_LAUNCH_DURATION = 0.85
local MR_HANG_DURATION = 0.25
local MR_CURVE_DURATION = 2.6
local MR_CURVE_STRENGTH = 68
local MR_CURVE_LIFT = 22
local MR_PREDICTION_LEAD = 0.55
local MR_MAX_PREDICTION = 32
local CURVE_SEQUENCE = { -1, 1, -1, 1 }

-- Ricochet Drive tuning
local RD_TOUCH_DISABLE = 1.2
local RD_MAX_BOUNCES = 8
local RD_MAX_STEP_DIST = 34
local RD_FINAL_SHOT_RADIUS = 20
local RD_BOUNCE_AVOID_RADIUS = 13
local RD_BOUNCE_AVOID_OFFSET = 32
local RD_FINAL_SHOT_DURATION = 0.48
local RD_FINAL_CURVE_STRENGTH = 28
local RD_FINAL_CURVE_LIFT = 11
local RD_CORNER_OFFSET = 14

-- Pendulum Snap tuning
local PS_TOUCH_DISABLE = 1.2
local PS_LAUNCH_DURATION = 0.65
local PS_SWAY_DURATION = 1.1
local PS_SNAP_DURATION = 0.75
local PS_SWAY_AMPLITUDE = 28
local PS_PREDICTION_LEAD = 0.45
local PS_MAX_PREDICTION = 26

-- Fake-Out Switchback tuning
local FS_TOUCH_DISABLE = 1.35
local FS_FAKE_DURATION = 0.95
local FS_SWITCH_DURATION = 1.2
local FS_FAKE_BEND = 42
local FS_FAKE_OVERHEAD = 20
local FS_SWITCH_BEND = 36
local FS_PREDICTION_LEAD = 0.45
local FS_MAX_PREDICTION = 28

-- Stratosphere Drop tuning
local SD_TOUCH_DISABLE = 1.2
local SD_LAUNCH_DURATION = 0.55
local SD_LAUNCH_HEIGHT = 145
local SD_LAUNCH_FORWARD = 32
local SD_TRACK_DURATION = 4.0
local SD_TRACK_HEIGHT = 115
local SD_DROP_DURATION = 0.42
local SD_PREDICTION_LEAD = 0.4
local SD_MAX_PREDICTION = 26

local curveIndex = 0
local ricochetCornerIndex = 0
local pendulumSign = 1
local switchbackSign = 1
local isBusy = false
local activeBall: BasePart? = nil
local mirageBtn: TextButton? = nil
local ricochetBtn: TextButton? = nil
local pendulumBtn: TextButton? = nil
local switchbackBtn: TextButton? = nil
local stratBtn: TextButton? = nil
local stratOtherBtn: TextButton? = nil
local goalMirageBtn: TextButton? = nil

local function getGuiParent()
	return player:WaitForChild("PlayerGui")
end

local function setButtonsLocked(locked: boolean, activeName: string?)
	if mirageBtn and mirageBtn.Parent then
		mirageBtn.Active = not locked
		mirageBtn.AutoButtonColor = not locked
		mirageBtn.Text = (locked and activeName == "Mirage") and "Mirage..." or "Mirage Return"
	end
	if ricochetBtn and ricochetBtn.Parent then
		ricochetBtn.Active = not locked
		ricochetBtn.AutoButtonColor = not locked
		ricochetBtn.Text = (locked and activeName == "Ricochet") and "Bouncing..." or "Ricochet Drive"
	end
	if pendulumBtn and pendulumBtn.Parent then
		pendulumBtn.Active = not locked
		pendulumBtn.AutoButtonColor = not locked
		pendulumBtn.Text = (locked and activeName == "Pendulum") and "Passing..." or "Pendulum Snap"
	end
	if switchbackBtn and switchbackBtn.Parent then
		switchbackBtn.Active = not locked
		switchbackBtn.AutoButtonColor = not locked
		switchbackBtn.Text = (locked and activeName == "Switchback") and "Faking..." or "Fake-Out Switch"
	end
	for _, button in ipairs({ stratBtn, stratOtherBtn }) do
		if button and button.Parent then
			button.Active = not locked
			button.AutoButtonColor = not locked
			button.Text = locked and activeName == "Strat" and "..." or (button == stratBtn and "Self" or "Other")
		end
	end
	for _, button in ipairs({ ankleSelfBtn, ankleOtherBtn }) do
		if button and button.Parent then
			button.Active = not locked
			button.AutoButtonColor = not locked
			if locked and activeName == "AnkleWall" then
				button.Text = "..."
			else
				button.Text = (button == ankleOtherBtn) and "Other" or "Self"
			end
		end
	end
	if goalMirageBtn and goalMirageBtn.Parent then
		goalMirageBtn.Active = not locked
		goalMirageBtn.AutoButtonColor = not locked
		goalMirageBtn.Text = locked and activeName == "GoalMirage" and "Mirage..." or "Goal Mirage"
	end

	-- Generic lock for all new skill buttons (and any others in abilityButtons)
	if abilityButtons then
		local nameMap = {
			Orbital = "Orbital Ring",
			Vortex = "Vortex Spiral",
			Lightning = "Lightning Zigzag",
			Boomerang = "Boomerang Curve",
			Slingshot = "Slingshot Arc",
			Tornado = "Tornado Drop",
			Phantom = "Phantom Weave",
			Comet = "Comet Slam",
		}
		for key, btn in pairs(abilityButtons) do
			if btn and btn.Parent and btn:IsA("TextButton") then
				btn.Active = not locked
				btn.AutoButtonColor = not locked
				if locked and activeName == key then
					btn.Text = "..."
				elseif nameMap[key] then
					btn.Text = nameMap[key]
				end
			elseif btn and btn.Parent and btn:IsA("Frame") then
				-- Self/Other frames stay as-is (already handled above for Strat/Ankle)
			end
		end
	end
end

local function showCenterNotice(msg: string)
	local parent = getGuiParent()
	local old = parent:FindFirstChild("AbilityNoticeGui")
	if old then old:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AbilityNoticeGui"
	gui.ResetOnSpawn = false
	gui.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0, 420, 0, 52)
	label.Position = UDim2.new(0.5, -210, 0.5, -26)
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = msg
	label.Parent = gui

	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 10)
	task.delay(1.8, function()
		if gui.Parent then gui:Destroy() end
	end)
end

local function hasBall(): boolean
	local charFolder = workspace:FindFirstChild(player.Name)
	local values = charFolder and charFolder:FindFirstChild("Values")
	local hb = values and values:FindFirstChild("HasBall")
	return hb ~= nil and hb:IsA("BoolValue") and hb.Value == true
end

local function extractBasePart(obj: Instance?): BasePart?
	if not obj then return nil end
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") then
		local ballAnims = obj:FindFirstChild("BallAnims")
		local namedBall = ballAnims and ballAnims:FindFirstChild("BALL")
		if namedBall and namedBall:IsA("BasePart") then
			return namedBall
		end
		return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function findBallPart(): BasePart?
	local wsBall = extractBasePart(workspace:FindFirstChild(BALL_NAME))
	if wsBall then return wsBall end

	local charFolder = workspace:FindFirstChild(player.Name)
	if charFolder then
		local charBall = extractBasePart(charFolder:FindFirstChild(BALL_NAME))
		if charBall then return charBall end
	end
	return nil
end

local function setBallCanTouch(ball: BasePart?, enabled: boolean)
	if not ball or not ball.Parent then return end
	pcall(function()
		ball.CanTouch = enabled
	end)
end

local function clearMovers(ball: BasePart?)
	if not ball or not ball.Parent then return end
	for _, name in ipairs({ "AuraBV", "AuraBG" }) do
		local m = ball:FindFirstChild(name)
		if m then m:Destroy() end
	end
end

local function ensureMovers(ball: BasePart)
	local bv = ball:FindFirstChild("AuraBV") :: BodyVelocity?
	if not bv then
		bv = Instance.new("BodyVelocity")
		bv.Name = "AuraBV"
		bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
		bv.P = 4500
		bv.Parent = ball
	end

	local bg = ball:FindFirstChild("AuraBG") :: BodyGyro?
	if not bg then
		bg = Instance.new("BodyGyro")
		bg.Name = "AuraBG"
		bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
		bg.P = 6000
		bg.D = 600
		bg.Parent = ball
	end
	return bv, bg
end

local function playAnim(humanoid: Humanoid, animId: string)
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local anim = Instance.new("Animation")
	anim.AnimationId = animId
	animator:LoadAnimation(anim):Play()
end

local function fireShoot()
	local ok, err = pcall(function()
		local re = ReplicatedStorage
			:WaitForChild("Packages")
			:WaitForChild("Knit")
			:WaitForChild("Services")
			:WaitForChild("BallService")
			:WaitForChild("RE")
			:WaitForChild("Shoot")
		re:FireServer(KICK_POWER, nil, nil, KICK_DIR)
	end)
	if not ok then
		warn("[Ability] Shoot failed:", err)
	end
end

local function getGoalPosition(goalInstance: Instance?): Vector3?
	if not goalInstance then return nil end
	if goalInstance:IsA("BasePart") then
		return goalInstance.Position
	end
	if goalInstance:IsA("Model") then
		local ok, cf = pcall(function()
			return goalInstance:GetBoundingBox()
		end)
		if ok then
			return cf.Position
		end
		local part = goalInstance.PrimaryPart or goalInstance:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.Position
		end
	end
	return nil
end

local function getEnemyGoalPosition(): Vector3?
	local team = player.Team
	if not team then return nil end

	local goals = workspace:FindFirstChild("Goals")
	if not goals then return nil end

	-- Swapped to match your map's goal placement (Home shoots at Goals.Home, Away at Goals.Away)
	if team.Name == "Home" then
		return getGoalPosition(goals:FindFirstChild("Home"))
	elseif team.Name == "Away" then
		return getGoalPosition(goals:FindFirstChild("Away"))
	end
	return nil
end

local function getTeammateCandidates(fromPos: Vector3): { BasePart }
	local myTeam = player.Team
	if not myTeam or (myTeam.Name ~= "Home" and myTeam.Name ~= "Away") then
		return {}
	end

	local entries = {}
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Team == myTeam and other.Character then
			local hum = other.Character:FindFirstChildOfClass("Humanoid")
			local hrp = other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hum and hum.Health > 0 and hrp then
				table.insert(entries, { root = hrp, dist = (hrp.Position - fromPos).Magnitude })
			end
		end
	end

	table.sort(entries, function(a, b)
		return a.dist < b.dist
	end)

	local roots = {}
	for _, entry in ipairs(entries) do
		table.insert(roots, entry.root)
	end
	return roots
end

local function pickTeammateRoot(fromPos: Vector3): BasePart?
	local candidates = getTeammateCandidates(fromPos)
	return candidates[1]
end

local function pickRandomTeammateRoot(fromPos: Vector3): BasePart?
	local candidates = getTeammateCandidates(fromPos)
	if #candidates == 0 then return nil end
	return candidates[math.random(1, #candidates)]
end

local function getAvoidOffsetForSegment(segStart: Vector3, segEnd: Vector3, right: Vector3): Vector3
	local closestDist = math.huge
	local avoidSign = 0

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			local hrp = other.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				local seg = segEnd - segStart
				local segLenSq = seg:Dot(seg)
				if segLenSq > 0.01 then
					local t = math.clamp((hrp.Position - segStart):Dot(seg) / segLenSq, 0, 1)
					local closestPt = segStart + seg * t
					local offset = hrp.Position - closestPt
					local flatDist = Vector3.new(offset.X, 0, offset.Z).Magnitude
					if flatDist < RD_BOUNCE_AVOID_RADIUS and flatDist < closestDist then
						closestDist = flatDist
						local sideDot = Vector3.new(offset.X, 0, offset.Z):Dot(right)
						avoidSign = sideDot >= 0 and -1 or 1
					end
				end
			end
		end
	end

	return right * (avoidSign * RD_BOUNCE_AVOID_OFFSET)
end

local function isBlocked(pos: Vector3, radius: number): boolean
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			local hrp = other.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") and (hrp.Position - pos).Magnitude < radius then
				return true
			end
		end
	end
	return false
end

local function pickApproachOffset(rootPos: Vector3, forward: Vector3, right: Vector3, sideSign: number): Vector3
	local candidates = {
		right * (sideSign * 16) + Vector3.new(0, 4, 0),
		-forward * 14 + right * (sideSign * 10) + Vector3.new(0, 2, 0),
		forward * 14 + right * (sideSign * 10) + Vector3.new(0, 2, 0),
		Vector3.new(0, 16, 0),
		right * 18,
		-right * 18,
	}
	for _, off in ipairs(candidates) do
		if not isBlocked(rootPos + off, 9) then
			return off
		end
	end
	return Vector3.new(0, 16, 0)
end

local function getPredictedRootPosition(root: BasePart, smoothedVel: Vector3, u: number, leadSeconds: number, maxDist: number): Vector3
	local basePos = root.Position + Vector3.new(0, 1.5, 0)
	local flatVel = Vector3.new(smoothedVel.X, 0, smoothedVel.Z)
	local leadOffset = flatVel * (leadSeconds * (1 - 0.5 * u))
	if leadOffset.Magnitude > maxDist then
		leadOffset = leadOffset.Unit * maxDist
	end
	return basePos + leadOffset
end

local function cleanup(ball: BasePart?)
	setBallCanTouch(ball, true)
	clearMovers(ball)
	activeBall = nil
	isBusy = false
	setButtonsLocked(false, nil)
end

task.spawn(function()
	while true do
		task.wait(0.1)
		if hasBall() and activeBall then
			setBallCanTouch(activeBall, true)
			clearMovers(activeBall)
		end
	end
end)

-- 1) Mirage Return
local function runMirageReturn()
	if isBusy then return end
	if not hasBall() then
		showCenterNotice("You Need The Ball For This To Work.")
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then return end

	isBusy = true
	setButtonsLocked(true, "Mirage")
	curveIndex = (curveIndex % #CURVE_SEQUENCE) + 1
	local sideSign = CURVE_SEQUENCE[curveIndex]

	local ok, err = pcall(function()
		playAnim(humanoid, MR_ANIMATION_ID)
		task.wait(0.5)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 30 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.05)
		end
		if not ball then return end
		activeBall = ball

		setBallCanTouch(ball, false)
		task.delay(MR_TOUCH_DISABLE, function()
			if activeBall == ball then
				setBallCanTouch(ball, true)
			end
		end)

		local look = root.CFrame.LookVector
		local forward = Vector3.new(look.X, 0, look.Z)
		forward = forward.Magnitude > 0.01 and forward.Unit or Vector3.new(0, 0, -1)
		local right = Vector3.new(-forward.Z, 0, forward.X)

		local startPos = ball.Position
		local apexPos = startPos + forward * 55 + Vector3.new(0, 52, 0)
		local smoothedVel = Vector3.zero

		local t0 = 0
		while t0 < MR_LAUNCH_DURATION do
			local dt = RunService.Heartbeat:Wait()
			t0 += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(t0 / MR_LAUNCH_DURATION, 0, 1)
			local target = startPos:Lerp(apexPos, u)
			local desiredVel = (target - ball.Position) / math.max(dt, 1 / 60)
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 12, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 10, 0, 1))
			end
		end

		task.wait(MR_HANG_DURATION)

		local arcStart = ball.Position
		local approachOffset = pickApproachOffset(root.Position, forward, right, sideSign)
		local elapsed = 0
		local prevRootPos = root.Position
		local smoothedPlayerVel = root.AssemblyLinearVelocity

		while elapsed < MR_CURVE_DURATION do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			if hasBall() then break end

			local safeDt = math.max(dt, 1 / 60)
			local rawPlayerVel = root.AssemblyLinearVelocity
			if rawPlayerVel.Magnitude < 0.5 then
				rawPlayerVel = (root.Position - prevRootPos) / safeDt
			end
			prevRootPos = root.Position
			smoothedPlayerVel = smoothedPlayerVel:Lerp(rawPlayerVel, math.clamp(dt * 8, 0, 1))

			local u = math.clamp(elapsed / MR_CURVE_DURATION, 0, 1)
			local predictedRoot = getPredictedRootPosition(root, smoothedPlayerVel, u, MR_PREDICTION_LEAD, MR_MAX_PREDICTION)
			local curveEnvelope = math.sin(u * math.pi) ^ 0.85

			local ctrl = arcStart:Lerp(predictedRoot + approachOffset, 0.55)
				+ right * (sideSign * MR_CURVE_STRENGTH * curveEnvelope)
				+ Vector3.new(0, MR_CURVE_LIFT * curveEnvelope, 0)

			local inv = 1 - u
			local desiredPos = (inv * inv) * arcStart + (2 * inv * u) * ctrl + (u * u) * predictedRoot

			local nextU = math.clamp(u + 0.04, 0, 1)
			local nInv = 1 - nextU
			local nextPos = (nInv * nInv) * arcStart + (2 * nInv * nextU) * ctrl + (nextU * nextU) * predictedRoot
			local curveVel = (nextPos - desiredPos) / math.max((nextU - u) * MR_CURVE_DURATION, 0.016)
			local targetVel = curveVel + (desiredPos - ball.Position) * 3.5

			smoothedVel = smoothedVel:Lerp(targetVel, math.clamp(dt * 14, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 10, 0, 1))
			end

			if (ball.Position - root.Position).Magnitude < 4.5 and u > 0.72 then
				break
			end
		end
	end)

	if not ok then
		warn("[MirageReturn] Error:", err)
	end
	cleanup(activeBall)
end

-- 2) Ricochet Drive
local function runRicochetDrive()
	if isBusy then return end
	if not hasBall() then
		showCenterNotice("You Need The Ball For This To Work.")
		return
	end

	local goalPos = getEnemyGoalPosition()
	if not goalPos then
		showCenterNotice("Join Home or Away team first.")
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	isBusy = true
	setButtonsLocked(true, "Ricochet")
	curveIndex = (curveIndex % #CURVE_SEQUENCE) + 1
	ricochetCornerIndex = (ricochetCornerIndex % #CURVE_SEQUENCE) + 1
	local cornerSign = CURVE_SEQUENCE[ricochetCornerIndex]
	local finalSideSign = -cornerSign

	local ok, err = pcall(function()
		playAnim(humanoid, RD_ANIMATION_ID)
		task.wait(0.5)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 30 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.05)
		end
		if not ball then return end
		activeBall = ball

		setBallCanTouch(ball, false)
		task.delay(RD_TOUCH_DISABLE, function()
			if activeBall == ball then
				setBallCanTouch(ball, true)
			end
		end)

		local startPos = ball.Position
		local floorY = math.min(startPos.Y, goalPos.Y + 2)
		local toGoalFlat = Vector3.new(goalPos.X - startPos.X, 0, goalPos.Z - startPos.Z)
		local totalDist = toGoalFlat.Magnitude
		local forward = totalDist > 0.1 and toGoalFlat.Unit or Vector3.new(0, 0, -1)
		local right = Vector3.new(-forward.Z, 0, forward.X)

		local bounceCount = math.clamp(math.floor(totalDist / 42) + 3, 4, RD_MAX_BOUNCES)
		local usableDist = math.max(totalDist - RD_FINAL_SHOT_RADIUS, 0)
		local stepDist = usableDist > 0 and math.min(RD_MAX_STEP_DIST, usableDist / bounceCount) or 0

		local smoothedVel = Vector3.zero
		local segStart = ball.Position

		for i = 1, bounceCount do
			ball = findBallPart() or ball
			activeBall = ball

			local flatDistToGoal = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z).Magnitude
			if flatDistToGoal <= RD_FINAL_SHOT_RADIUS then
				break
			end

			local isFinalBounce = (i == bounceCount)
			local remainingToCutoff = math.max(flatDistToGoal - RD_FINAL_SHOT_RADIUS, 0)
			local hopDist = math.min(stepDist, remainingToCutoff)
			local dirToGoal = flatDistToGoal > 0.1
				and Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z).Unit
				or forward

			local lateralBias = isFinalBounce and (cornerSign * (RD_CORNER_OFFSET * 1.45)) or (CURVE_SEQUENCE[((i + curveIndex) % #CURVE_SEQUENCE) + 1] * 8)
			local segEnd = Vector3.new(
				ball.Position.X + dirToGoal.X * hopDist + right.X * lateralBias,
				floorY + (isFinalBounce and 4 or 1.5),
				ball.Position.Z + dirToGoal.Z * hopDist + right.Z * lateralBias
			)

			local bounceHeight = isFinalBounce and 44 or (18 + i * 3.2)
			local bounceDuration = isFinalBounce and 0.68 or 0.48
			local avoidOffset = getAvoidOffsetForSegment(segStart, segEnd, right)

			local ctrl = segStart:Lerp(segEnd, 0.5)
				+ avoidOffset
				+ right * (isFinalBounce and (cornerSign * 16) or 0)
				+ Vector3.new(0, bounceHeight, 0)

			local elapsed = 0
			while elapsed < bounceDuration do
				local dt = RunService.Heartbeat:Wait()
				elapsed += dt
				ball = findBallPart() or ball
				activeBall = ball

				local distNow = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z).Magnitude
				if distNow <= RD_FINAL_SHOT_RADIUS then
					break
				end

				local u = math.clamp(elapsed / bounceDuration, 0, 1)
				local inv = 1 - u
				local desiredPos = (inv * inv) * segStart + (2 * inv * u) * ctrl + (u * u) * segEnd

				local nextU = math.clamp(u + 0.05, 0, 1)
				local nInv = 1 - nextU
				local nextPos = (nInv * nInv) * segStart + (2 * nInv * nextU) * ctrl + (nextU * nextU) * segEnd

				local curveVel = (nextPos - desiredPos) / math.max((nextU - u) * bounceDuration, 0.016)
				local targetVel = curveVel + (desiredPos - ball.Position) * 4
				smoothedVel = smoothedVel:Lerp(targetVel, math.clamp(dt * 16, 0, 1))

				local bv, bg = ensureMovers(ball)
				bv.Velocity = smoothedVel
				if smoothedVel.Magnitude > 2 then
					bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 12, 0, 1))
				end
			end

			segStart = ball.Position
		end

		ball = findBallPart() or ball
		activeBall = ball
		local shotTarget = Vector3.new(goalPos.X, floorY + 5, goalPos.Z) + right * (cornerSign * RD_CORNER_OFFSET)
		local shotStart = ball.Position
		local shotCtrl = shotStart:Lerp(shotTarget, 0.5)
			+ right * (finalSideSign * RD_FINAL_CURVE_STRENGTH)
			+ Vector3.new(0, RD_FINAL_CURVE_LIFT, 0)
		local shotElapsed = 0

		while shotElapsed < RD_FINAL_SHOT_DURATION do
			local dt = RunService.Heartbeat:Wait()
			shotElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(shotElapsed / RD_FINAL_SHOT_DURATION, 0, 1)
			local inv = 1 - u
			local desiredPos = (inv * inv) * shotStart + (2 * inv * u) * shotCtrl + (u * u) * shotTarget

			local nextU = math.clamp(u + 0.06, 0, 1)
			local nInv = 1 - nextU
			local nextPos = (nInv * nInv) * shotStart + (2 * nInv * nextU) * shotCtrl + (nextU * nextU) * shotTarget

			local curveVel = (nextPos - desiredPos) / math.max((nextU - u) * RD_FINAL_SHOT_DURATION, 0.016)
			local targetVel = curveVel + (desiredPos - ball.Position) * 5
			smoothedVel = smoothedVel:Lerp(targetVel, math.clamp(dt * 20, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 14, 0, 1))
			end
		end
	end)

	if not ok then
		warn("[RicochetDrive] Error:", err)
	end
	cleanup(activeBall)
end

-- 3) Pendulum Snap
local function runPendulumSnap()
	if isBusy then return end
	if not hasBall() then
		showCenterNotice("You Need The Ball For This To Work.")
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then return end

	isBusy = true
	setButtonsLocked(true, "Pendulum")
	pendulumSign = -pendulumSign

	local ok, err = pcall(function()
		playAnim(humanoid, PS_ANIMATION_ID)
		task.wait(0.5)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 30 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.05)
		end
		if not ball then return end
		activeBall = ball

		setBallCanTouch(ball, false)
		task.delay(PS_TOUCH_DISABLE, function()
			if activeBall == ball then
				setBallCanTouch(ball, true)
			end
		end)

		local look = root.CFrame.LookVector
		local forward = Vector3.new(look.X, 0, look.Z)
		forward = forward.Magnitude > 0.01 and forward.Unit or Vector3.new(0, 0, -1)
		local right = Vector3.new(-forward.Z, 0, forward.X)

		local startPos = ball.Position
		local stallCenter = startPos + forward * 28 + Vector3.new(0, 44, 0)
		local smoothedVel = Vector3.zero

		local t0 = 0
		while t0 < PS_LAUNCH_DURATION do
			local dt = RunService.Heartbeat:Wait()
			t0 += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(t0 / PS_LAUNCH_DURATION, 0, 1)
			local target = startPos:Lerp(stallCenter, u)
			local desiredVel = (target - ball.Position) / math.max(dt, 1 / 60)
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 12, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 10, 0, 1))
			end
		end

		local swayElapsed = 0
		while swayElapsed < PS_SWAY_DURATION do
			local dt = RunService.Heartbeat:Wait()
			swayElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local phase = (swayElapsed / PS_SWAY_DURATION) * math.pi * 2
			local swayTarget = stallCenter + right * (math.sin(phase) * PS_SWAY_AMPLITUDE * pendulumSign)
			local desiredVel = (swayTarget - ball.Position) * 6
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 14, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 10, 0, 1))
			end
		end

		local targetRoot = pickTeammateRoot(ball.Position) or root
		local snapStart = ball.Position
		local snapElapsed = 0
		local prevTargetPos = targetRoot.Position
		local smoothedTargetVel = targetRoot.AssemblyLinearVelocity

		while snapElapsed < PS_SNAP_DURATION do
			local dt = RunService.Heartbeat:Wait()
			snapElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			if hasBall() then break end

			local liveTeammate = pickTeammateRoot(ball.Position)
			if liveTeammate and liveTeammate ~= targetRoot and snapElapsed < PS_SNAP_DURATION * 0.4 then
				targetRoot = liveTeammate
				prevTargetPos = targetRoot.Position
			end

			local safeDt = math.max(dt, 1 / 60)
			local rawVel = targetRoot.AssemblyLinearVelocity
			if rawVel.Magnitude < 0.5 then
				rawVel = (targetRoot.Position - prevTargetPos) / safeDt
			end
			prevTargetPos = targetRoot.Position
			smoothedTargetVel = smoothedTargetVel:Lerp(rawVel, math.clamp(dt * 8, 0, 1))

			local u = math.clamp(snapElapsed / PS_SNAP_DURATION, 0, 1)
			local predictedTarget = getPredictedRootPosition(targetRoot, smoothedTargetVel, u, PS_PREDICTION_LEAD, PS_MAX_PREDICTION)
			local ctrl = snapStart:Lerp(predictedTarget, 0.5) - right * (pendulumSign * 26 * math.sin(u * math.pi))
			local inv = 1 - u
			local desiredPos = (inv * inv) * snapStart + (2 * inv * u) * ctrl + (u * u) * predictedTarget

			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1 / 60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.45, math.clamp(dt * 18, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 14, 0, 1))
			end

			if (ball.Position - targetRoot.Position).Magnitude < 4.5 and u > 0.65 then
				break
			end
		end
	end)

	if not ok then
		warn("[PendulumSnap] Error:", err)
	end
	cleanup(activeBall)
end

-- 4) Fake-Out Switchback (lifts OVER player 1 so they can't steal, then whips across to player 2)
local function runFakeOutSwitchback()
	if isBusy then return end
	if not hasBall() then
		showCenterNotice("You Need The Ball For This To Work.")
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then return end

	isBusy = true
	setButtonsLocked(true, "Switchback")
	switchbackSign = -switchbackSign

	local ok, err = pcall(function()
		playAnim(humanoid, FS_ANIMATION_ID)
		task.wait(0.5)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 30 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.05)
		end
		if not ball then return end
		activeBall = ball

		setBallCanTouch(ball, false)
		task.delay(FS_TOUCH_DISABLE, function()
			if activeBall == ball then
				setBallCanTouch(ball, true)
			end
		end)

		local look = root.CFrame.LookVector
		local forward = Vector3.new(look.X, 0, look.Z)
		forward = forward.Magnitude > 0.01 and forward.Unit or Vector3.new(0, 0, -1)
		local right = Vector3.new(-forward.Z, 0, forward.X)

		local teammates = getTeammateCandidates(ball.Position)
		local decoyRoot = teammates[1] or root
		local finalRoot = teammates[2] or teammates[1] or root

		local startPos = ball.Position
		local smoothedVel = Vector3.zero

		-- Phase 1: Lift OVER decoy teammate so they can't grab it before the switch
		local fakeElapsed = 0
		local prevDecoyPos = decoyRoot.Position
		local smoothedDecoyVel = decoyRoot.AssemblyLinearVelocity

		while fakeElapsed < FS_FAKE_DURATION do
			local dt = RunService.Heartbeat:Wait()
			fakeElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local safeDt = math.max(dt, 1 / 60)
			local rawVel = decoyRoot.AssemblyLinearVelocity
			if rawVel.Magnitude < 0.5 then
				rawVel = (decoyRoot.Position - prevDecoyPos) / safeDt
			end
			prevDecoyPos = decoyRoot.Position
			smoothedDecoyVel = smoothedDecoyVel:Lerp(rawVel, math.clamp(dt * 8, 0, 1))

			local u = math.clamp(fakeElapsed / FS_FAKE_DURATION, 0, 1)
			local fakeTarget = teammates[1]
				and (getPredictedRootPosition(decoyRoot, smoothedDecoyVel, u, FS_PREDICTION_LEAD, FS_MAX_PREDICTION) + Vector3.new(0, FS_FAKE_OVERHEAD, 0))
				or (startPos + forward * 48 + Vector3.new(0, 36, 0))

			local ctrl = startPos:Lerp(fakeTarget, 0.55)
				+ right * (switchbackSign * FS_FAKE_BEND * math.sin(u * math.pi))
				+ Vector3.new(0, (FS_FAKE_OVERHEAD + 14) * math.sin(u * math.pi), 0)

			local inv = 1 - u
			local desiredPos = (inv * inv) * startPos + (2 * inv * u) * ctrl + (u * u) * fakeTarget
			local desiredVel = (desiredPos - ball.Position) / safeDt
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.6, math.clamp(dt * 16, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 12, 0, 1))
			end
		end

		-- Phase 2: Whip across field to opposite/second teammate and drop into pickup height
		local switchStart = ball.Position
		local switchElapsed = 0
		local prevFinalPos = finalRoot.Position
		local smoothedFinalVel = finalRoot.AssemblyLinearVelocity

		while switchElapsed < FS_SWITCH_DURATION do
			local dt = RunService.Heartbeat:Wait()
			switchElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			if hasBall() then break end

			local safeDt = math.max(dt, 1 / 60)
			local rawVel = finalRoot.AssemblyLinearVelocity
			if rawVel.Magnitude < 0.5 then
				rawVel = (finalRoot.Position - prevFinalPos) / safeDt
			end
			prevFinalPos = finalRoot.Position
			smoothedFinalVel = smoothedFinalVel:Lerp(rawVel, math.clamp(dt * 8, 0, 1))

			local u = math.clamp(switchElapsed / FS_SWITCH_DURATION, 0, 1)
			local predictedFinal = getPredictedRootPosition(finalRoot, smoothedFinalVel, u, FS_PREDICTION_LEAD, FS_MAX_PREDICTION)
			local dropBias = Vector3.new(0, (1 - u) * 14, 0)
			local ctrl = switchStart:Lerp(predictedFinal + dropBias, 0.5)
				- right * (switchbackSign * FS_SWITCH_BEND * math.sin(u * math.pi))
				+ Vector3.new(0, 16 * math.sin(u * math.pi), 0)

			local inv = 1 - u
			local desiredPos = (inv * inv) * switchStart + (2 * inv * u) * ctrl + (u * u) * predictedFinal
			local desiredVel = (desiredPos - ball.Position) / safeDt
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.55, math.clamp(dt * 18, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 14, 0, 1))
			end

			if (ball.Position - finalRoot.Position).Magnitude < 4.5 and u > 0.68 then
				break
			end
		end
	end)

	if not ok then
		warn("[FakeOutSwitchback] Error:", err)
	end
	cleanup(activeBall)
end

-- 5) Stratosphere Drop (fast high-forward launch -> tracks teammate or self overhead for 4s -> fast drop)
local function runStratosphereDrop(targetMode: string?)
	if isBusy then return end
	if not hasBall() then
		showCenterNotice("You Need The Ball For This To Work.")
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then return end

	if targetMode == "Other" then
		local randomTeammate = pickRandomTeammateRoot(root.Position)
		if not randomTeammate then
			showCenterNotice("No Teammate Available.")
			return
		end
	end

	isBusy = true
	setButtonsLocked(true, "Strat")

	local ok, err = pcall(function()
		playAnim(humanoid, SD_ANIMATION_ID)
		task.wait(0.5)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 30 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.05)
		end
		if not ball then return end
		activeBall = ball

		setBallCanTouch(ball, false)
		task.delay(SD_TOUCH_DISABLE, function()
			if activeBall == ball then
				setBallCanTouch(ball, true)
			end
		end)

		local look = root.CFrame.LookVector
		local forward = Vector3.new(look.X, 0, look.Z)
		forward = forward.Magnitude > 0.01 and forward.Unit or Vector3.new(0, 0, -1)

		local targetRoot = (targetMode == "Other" and pickRandomTeammateRoot(ball.Position)) or root
		local startPos = ball.Position
		local skyApex = startPos + forward * SD_LAUNCH_FORWARD + Vector3.new(0, SD_LAUNCH_HEIGHT, 0)
		local smoothedVel = Vector3.zero

		-- Phase 1: Fast launch high up and slightly forward
		local launchElapsed = 0
		while launchElapsed < SD_LAUNCH_DURATION do
			local dt = RunService.Heartbeat:Wait()
			launchElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(launchElapsed / SD_LAUNCH_DURATION, 0, 1)
			local targetPos = startPos:Lerp(skyApex, u)
			local desiredVel = (targetPos - ball.Position) / math.max(dt, 1 / 60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.75, math.clamp(dt * 18, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 12, 0, 1))
			end
		end

		-- Phase 2: Track target character high overhead for 4 seconds
		local trackElapsed = 0
		while trackElapsed < SD_TRACK_DURATION do
			local dt = RunService.Heartbeat:Wait()
			trackElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			if targetMode == "Other" and (not targetRoot or not targetRoot.Parent) then
				targetRoot = pickRandomTeammateRoot(ball.Position) or root
			end

			local hoverPos = targetRoot.Position + Vector3.new(0, SD_TRACK_HEIGHT, 0)
			local desiredVel = (hoverPos - ball.Position) * 5.5
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 14, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 10, 0, 1))
			end
		end

		-- Phase 3: Drop fast onto predicted position while still auto-tracking
		local dropElapsed = 0
		local prevTargetPos = targetRoot.Position
		local smoothedTargetVel = targetRoot.AssemblyLinearVelocity

		while dropElapsed < SD_DROP_DURATION do
			local dt = RunService.Heartbeat:Wait()
			dropElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			if hasBall() then break end

			local safeDt = math.max(dt, 1 / 60)
			local rawVel = targetRoot.AssemblyLinearVelocity
			if rawVel.Magnitude < 0.5 then
				rawVel = (targetRoot.Position - prevTargetPos) / safeDt
			end
			prevTargetPos = targetRoot.Position
			smoothedTargetVel = smoothedTargetVel:Lerp(rawVel, math.clamp(dt * 10, 0, 1))

			local u = math.clamp(dropElapsed / SD_DROP_DURATION, 0, 1)
			local predictedTarget = getPredictedRootPosition(targetRoot, smoothedTargetVel, u, SD_PREDICTION_LEAD, SD_MAX_PREDICTION)
			local toTarget = predictedTarget - ball.Position
			local desiredVel = toTarget / math.max(SD_DROP_DURATION * (1 - 0.55 * u), 0.14)
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 22, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 16, 0, 1))
			end

			if toTarget.Magnitude < 4.5 then
				break
			end
		end
	end)

	if not ok then
		warn("[StratosphereDrop] Error:", err)
	end
	cleanup(activeBall)
end

-- 6) Goal Mirage: up-front launch -> forward left/right wall-bounce loop -> RNG left/right curve into goal
local function runGoalMirage()
	if isBusy then return end
	if not hasBall() then
		showCenterNotice("You Need The Ball For This To Work.")
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goal = getEnemyGoalPosition()
	if not humanoid or not root or not goal then
		showCenterNotice("Enemy Goal Not Found.")
		return
	end

	isBusy = true
	setButtonsLocked(true, "GoalMirage")

	local ok, err = pcall(function()
		playAnim(humanoid, FS_ANIMATION_ID)
		task.wait(0.45)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 30 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.05)
		end
		if not ball then return end
		activeBall = ball
		setBallCanTouch(ball, false)

		local startPos = ball.Position
		local flat = Vector3.new(goal.X - startPos.X, 0, goal.Z - startPos.Z)
		if flat.Magnitude < 1 then return end
		local forward = flat.Unit
		local right = Vector3.new(-forward.Z, 0, forward.X)

		local startedAt = os.clock()
		local MAX_TOTAL_TIME = 10.0
		local LOOP_TIMEOUT = 8.0
		local FINAL_TRIGGER_DIST = 50.0
		local WALL_HALF_WIDTH = 55 -- fallback width if no side wall is hit
		local SIDE_SPEED = 355
		local FORWARD_SPEED = 50

		local smoothedVel = Vector3.zero

		-- Phase 1: Up-front launch (~0, 50, 50 relative to goal direction)
		local launchDuration = 0.85
		local launchTarget = startPos + Vector3.new(0, 50, 0) + forward * 50
		local launchElapsed = 0
		while launchElapsed < launchDuration and (os.clock() - startedAt) < MAX_TOTAL_TIME do
			local dt = RunService.Heartbeat:Wait()
			launchElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(launchElapsed / launchDuration, 0, 1)
			local desiredPos = startPos:Lerp(launchTarget, u)
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1 / 60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.7, math.clamp(dt * 16, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 14, 0, 1))
			end
		end

		-- Phase 2: Zig-zag left/right hitting side walls while moving forward
		-- Stops as soon as within 50 studs of the goal OR after 8 seconds
		local sideSign = (math.random(0, 1) == 0) and -1 or 1
		local cruiseHeight = ball.Position.Y
		local centerLine = startPos
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { character, ball }

		while (os.clock() - startedAt) < LOOP_TIMEOUT do
			local dt = RunService.Heartbeat:Wait()
			ball = findBallPart() or ball
			activeBall = ball

			local toGoalFlat = Vector3.new(goal.X - ball.Position.X, 0, goal.Z - ball.Position.Z)
			if toGoalFlat.Magnitude <= FINAL_TRIGGER_DIST then
				break
			end

			local dirToGoal = toGoalFlat.Unit
			local rightVec = Vector3.new(-dirToGoal.Z, 0, dirToGoal.X)

			-- Check if we are about to hit a side wall (raycast)
			local wallHit = workspace:Raycast(ball.Position, rightVec * (sideSign * 5.5), rayParams)
			local lateralFromCenter = (ball.Position - centerLine):Dot(right)

			if wallHit then
				-- Flip direction on wall hit
				sideSign = -sideSign
			elseif math.abs(lateralFromCenter) >= WALL_HALF_WIDTH then
				-- Fallback bounce if walls aren't tall enough at cruiseHeight
				sideSign = (lateralFromCenter > 0) and -1 or 1
			end

			-- Keep moving forward while whipping left/right and holding a steady moderate height
			local heightCorrection = (cruiseHeight - ball.Position.Y) * 4
			local targetVel = (dirToGoal * FORWARD_SPEED)
				+ (rightVec * (sideSign * SIDE_SPEED))
				+ Vector3.new(0, heightCorrection, 0)

			smoothedVel = smoothedVel:Lerp(targetVel, math.clamp(dt * 18, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 16, 0, 1))
			end
		end

		-- Phase 3: RNG left/right curve into the goal (clamped to stay <= 10s total)
		ball = findBallPart() or ball
		activeBall = ball

		local remainingTotal = math.max(0.45, MAX_TOTAL_TIME - (os.clock() - startedAt))
		local shotDuration = math.clamp(1.15, 0.45, remainingTotal)
		local shotSide = (math.random(0, 1) == 0) and -1 or 1

		local shotStart = ball.Position
		local finalGoalTarget = Vector3.new(goal.X, goal.Y + 3, goal.Z) + right * (shotSide * 11)
		local shotCtrl = shotStart:Lerp(finalGoalTarget, 0.5)
			+ right * (shotSide * 32)
			+ Vector3.new(0, 16, 0)

		local shotElapsed = 0
		while shotElapsed < shotDuration and (os.clock() - startedAt) < MAX_TOTAL_TIME do
			local dt = RunService.Heartbeat:Wait()
			shotElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(shotElapsed / shotDuration, 0, 1)
			local inv = 1 - u
			local desiredPos = (inv * inv) * shotStart + (2 * inv * u) * shotCtrl + (u * u) * finalGoalTarget
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1 / 60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.65, math.clamp(dt * 20, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 16, 0, 1))
			end
		end
	end)

	if not ok then
		warn("[GoalMirage] Error:", err)
	end
	cleanup(activeBall)
end

-- 7) Ankle-Breaker Wall: flat turf route -> high/far juke over each enemy -> miss 10 studs above goal -> wall rebound to Self/Other
local function runAnkleBreakerWall(targetMode: string?)
	if isBusy then return end
	if not hasBall() then
		showCenterNotice("You Need The Ball For This To Work.")
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goalPos = getEnemyGoalPosition()
	if not humanoid or not root or not goalPos then
		showCenterNotice("Enemy Goal Not Found.")
		return
	end

	if targetMode == "Other" and not pickRandomTeammateRoot(root.Position) then
		showCenterNotice("No Teammate Available.")
		return
	end

	isBusy = true
	setButtonsLocked(true, "AnkleWall")

	local ok, err = pcall(function()
		playAnim(humanoid, RD_ANIMATION_ID)
		task.wait(0.45)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 30 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.05)
		end
		if not ball then return end
		activeBall = ball

		setBallCanTouch(ball, false)
		task.delay(AB_TOUCH_DISABLE, function()
			if activeBall == ball then
				setBallCanTouch(ball, true)
			end
		end)

		local startedAt = os.clock()
		local floorY = math.min(ball.Position.Y, goalPos.Y + 1.5)
		local myTeam = player.Team
		local smoothedVel = Vector3.zero

		-- Gather living enemy roots sorted closest-to-farthest
		local enemies: { BasePart } = {}
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Team ~= myTeam and other.Character then
				local hum = other.Character:FindFirstChildOfClass("Humanoid")
				local hrp = other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hum and hum.Health > 0 and hrp then
					table.insert(enemies, hrp)
				end
			end
		end

		table.sort(enemies, function(a, b)
			return (a.Position - ball.Position).Magnitude < (b.Position - ball.Position).Magnitude
		end)

		-- Juke repeat rules: 1 enemy = 3x, 2 = 2x, 3+ = 1x
		local enemyCount = #enemies
		local jukesPerEnemy = 1
		if enemyCount == 1 then
			jukesPerEnemy = 3
		elseif enemyCount == 2 then
			jukesPerEnemy = 2
		end

		local totalJukes = math.max(enemyCount * jukesPerEnemy, 1)
		-- Less enemies = slower & clearer; more enemies = faster to stay under 10s
		local jukeBudget = math.clamp(7.0 - (enemyCount * 0.15), 4.8, 7.0)
		local segTimeScale = math.clamp(jukeBudget / totalJukes, 0.72, 2.2)

		local function steerSegment(segStart: Vector3, segEnd: Vector3, ctrlOffset: Vector3, duration: number, easeOut: boolean?)
			local elapsed = 0
			local ctrl = segStart:Lerp(segEnd, 0.5) + ctrlOffset
			while elapsed < duration and (os.clock() - startedAt) < AB_MAX_TOTAL_TIME do
				local dt = RunService.Heartbeat:Wait()
				elapsed += dt
				ball = findBallPart() or ball
				activeBall = ball

				local rawU = math.clamp(elapsed / duration, 0, 1)
				-- easeOut = starts fast then slows down as it approaches you
				local u = easeOut and (1 - (1 - rawU) ^ 2.3) or rawU
				local inv = 1 - u
				local desiredPos = (inv * inv) * segStart + (2 * inv * u) * ctrl + (u * u) * segEnd

				local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1 / 60)
				smoothedVel = smoothedVel:Lerp(desiredVel * 0.65, math.clamp(dt * 18, 0, 1))

				local bv, bg = ensureMovers(ball)
				bv.Velocity = smoothedVel
				if smoothedVel.Magnitude > 2 then
					bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 14, 0, 1))
				end
			end
		end

		local jukeSide = 1
		if enemyCount > 0 then
			for pass = 1, jukesPerEnemy do
				for _, enemyRoot in ipairs(enemies) do
					if (os.clock() - startedAt) >= 7.6 then break end
					if not enemyRoot or not enemyRoot.Parent then continue end

					ball = findBallPart() or ball
					activeBall = ball

					local toEnemyFlat = Vector3.new(enemyRoot.Position.X - ball.Position.X, 0, enemyRoot.Position.Z - ball.Position.Z)
					local dir = toEnemyFlat.Magnitude > 0.1 and toEnemyFlat.Unit or Vector3.new(0, 0, -1)
					local right = Vector3.new(-dir.Z, 0, dir.X)

					-- 1) Low flat turf approach, sidestepping anyone in the way
					local approachPos = Vector3.new(
						enemyRoot.Position.X - dir.X * 14,
						floorY + 1.5,
						enemyRoot.Position.Z - dir.Z * 14
					)
					local avoidOffset = getAvoidOffsetForSegment(ball.Position, approachPos, right)
					if avoidOffset.Magnitude > AB_AVOID_OFFSET then
						avoidOffset = avoidOffset.Unit * AB_AVOID_OFFSET
					end
					steerSegment(ball.Position, approachPos, avoidOffset, math.clamp(segTimeScale * 0.42, 0.28, 0.85), false)

					-- 2) High & far juke bounce right over the enemy
					ball = findBallPart() or ball
					jukeSide = -jukeSide
					local landPos = Vector3.new(
						enemyRoot.Position.X + dir.X * AB_JUKE_LAND_DIST + right.X * (jukeSide * 10),
						floorY + 1.5,
						enemyRoot.Position.Z + dir.Z * AB_JUKE_LAND_DIST + right.Z * (jukeSide * 10)
					)
					local jukeCtrlOffset = right * (jukeSide * 12) + Vector3.new(0, AB_JUKE_HEIGHT + (pass * 4), 0)
					steerSegment(ball.Position, landPos, jukeCtrlOffset, math.clamp(segTimeScale * 0.58, 0.42, 1.15), false)
				end
			end
		end

		-- Phase 3: Fast, strong curve shot aimed 10 studs ABOVE the goal (hits the invisible wall)
		ball = findBallPart() or ball
		activeBall = ball
		local toGoal = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z)
		local goalDir = toGoal.Magnitude > 0.1 and toGoal.Unit or Vector3.new(0, 0, -1)
		local goalRight = Vector3.new(-goalDir.Z, 0, goalDir.X)
		local missTarget = Vector3.new(goalPos.X, goalPos.Y + AB_MISS_HEIGHT, goalPos.Z)
		local missCtrl = goalRight * (jukeSide * 30) + Vector3.new(0, 12, 0)
		steerSegment(ball.Position, missTarget, missCtrl, 0.65, false)

		-- Phase 4: Rebound back to Self or random Other teammate (fast off wall, slows as it arrives)
		ball = findBallPart() or ball
		activeBall = ball
		local returnRoot = (targetMode == "Other" and pickRandomTeammateRoot(ball.Position)) or root
		local remainingTime = math.clamp(AB_MAX_TOTAL_TIME - (os.clock() - startedAt), 0.9, 2.6)
		local returnTarget = returnRoot.Position + Vector3.new(0, 2, 0)
		local returnCtrl = goalRight * (-jukeSide * 18) + Vector3.new(0, 16, 0)
		steerSegment(ball.Position, returnTarget, returnCtrl, remainingTime, true)
	end)

	if not ok then
		warn("[AnkleBreakerWall] Error:", err)
	end
	cleanup(activeBall)
end

--==================================================
-- NEW CUSTOM SKILLS (8 unique abilities, all < 11s)
--==================================================

-- Shared animation for new skills (reuse existing nice ones)
local NEW_ANIM_A = "rbxassetid://18668827116"
local NEW_ANIM_B = "rbxassetid://91664238379501"

-- 8) Orbital Ring â€“ rises, rapidly orbits player ~3s, slams, bounces, curves to goal
local function runOrbitalRing()
	if isBusy then return end
	if not hasBall() then
		showCenterNotice("You Need The Ball For This To Work.")
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goalPos = getEnemyGoalPosition()
	if not humanoid or not root or not goalPos then
		showCenterNotice("Enemy Goal Not Found.")
		return
	end

	isBusy = true
	setButtonsLocked(true, "Orbital")

	local ok, err = pcall(function()
		playAnim(humanoid, NEW_ANIM_A)
		task.wait(0.4)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 25 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.04)
		end
		if not ball then return end
		activeBall = ball
		setBallCanTouch(ball, false)
		task.delay(1.1, function() if activeBall == ball then setBallCanTouch(ball, true) end end)

		local startedAt = os.clock()
		local MAX_T = 10.5
		local smoothedVel = Vector3.zero

		-- Phase 1: Rise + rapid orbit around player (~3.2s)
		local orbitDuration = 3.2
		local orbitRadius = 11
		local orbitHeight = 18
		local orbitSpeed = 9.5 -- rad/s (fast rings)
		local orbitElapsed = 0
		local startAngle = math.atan2(root.CFrame.LookVector.Z, root.CFrame.LookVector.X)

		while orbitElapsed < orbitDuration and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			orbitElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local angle = startAngle + orbitElapsed * orbitSpeed
			local targetPos = root.Position
				+ Vector3.new(math.cos(angle) * orbitRadius, orbitHeight + math.sin(orbitElapsed * 4) * 2.5, math.sin(angle) * orbitRadius)

			local desiredVel = (targetPos - ball.Position) * 9
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 16, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 14, 0, 1))
			end
		end

		-- Phase 2: Hard slam down
		local slamDuration = 0.55
		local slamStart = ball.Position
		local slamTarget = Vector3.new(root.Position.X, root.Position.Y + 1.5, root.Position.Z) + root.CFrame.LookVector * 8
		local slamElapsed = 0
		while slamElapsed < slamDuration and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			slamElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(slamElapsed / slamDuration, 0, 1)
			local desiredPos = slamStart:Lerp(slamTarget, u * u)
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60) * 1.1
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 20, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
		end

		-- Phase 3: Bounce up + curve into goal
		local bounceDuration = 0.7
		local bounceApex = ball.Position + Vector3.new(0, 28, 0) + (goalPos - ball.Position).Unit * 18
		local bounceElapsed = 0
		while bounceElapsed < bounceDuration and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			bounceElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(bounceElapsed / bounceDuration, 0, 1)
			local desiredPos = ball.Position:Lerp(bounceApex, 0.15) -- gentle rise
			local desiredVel = (bounceApex - ball.Position) * (1.8 - u)
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 12, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
		end

		-- Final curve to goal
		local finalDuration = math.clamp(2.2, 0.8, MAX_T - (os.clock() - startedAt))
		local finalStart = ball.Position
		local side = (math.random() > 0.5) and 1 or -1
		local toGoal = Vector3.new(goalPos.X - finalStart.X, 0, goalPos.Z - finalStart.Z)
		local right = Vector3.new(-toGoal.Unit.Z, 0, toGoal.Unit.X)
		local finalTarget = Vector3.new(goalPos.X, goalPos.Y + 3.5, goalPos.Z) + right * (side * 9)
		local ctrl = finalStart:Lerp(finalTarget, 0.45) + right * (side * 38) + Vector3.new(0, 22, 0)

		local finalElapsed = 0
		while finalElapsed < finalDuration and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			finalElapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(finalElapsed / finalDuration, 0, 1)
			local inv = 1 - u
			local desiredPos = (inv * inv) * finalStart + (2 * inv * u) * ctrl + (u * u) * finalTarget
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.7, math.clamp(dt * 18, 0, 1))

			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 14, 0, 1))
			end
		end
	end)

	if not ok then warn("[OrbitalRing] Error:", err) end
	cleanup(activeBall)
end

-- 9) Vortex Spiral â€“ tight spinning rise then expands into wide spiral toward goal
local function runVortexSpiral()
	if isBusy then return end
	if not hasBall() then showCenterNotice("You Need The Ball For This To Work.") return end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goalPos = getEnemyGoalPosition()
	if not humanoid or not root or not goalPos then showCenterNotice("Enemy Goal Not Found.") return end

	isBusy = true
	setButtonsLocked(true, "Vortex")

	local ok, err = pcall(function()
		playAnim(humanoid, NEW_ANIM_B)
		task.wait(0.4)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 25 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.04)
		end
		if not ball then return end
		activeBall = ball
		setBallCanTouch(ball, false)
		task.delay(1.0, function() if activeBall == ball then setBallCanTouch(ball, true) end end)

		local startedAt = os.clock()
		local MAX_T = 10.2
		local smoothedVel = Vector3.zero
		local toGoal = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z)
		local forward = toGoal.Magnitude > 1 and toGoal.Unit or root.CFrame.LookVector
		local right = Vector3.new(-forward.Z, 0, forward.X)

		-- Tight vortex rise (2.4s)
		local vortexDur = 2.4
		local elapsed = 0
		local basePos = ball.Position
		while elapsed < vortexDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / vortexDur, 0, 1)
			local radius = 4 + u * 9
			local height = 8 + u * 38
			local angle = elapsed * 11
			local target = basePos + forward * (u * 22) + right * (math.cos(angle) * radius) + Vector3.new(0, height, 0) + Vector3.new(0, 0, math.sin(angle) * radius)

			local desiredVel = (target - ball.Position) * 8.5
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 15, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 12, 0, 1))
			end
		end

		-- Expanding spiral toward goal (remaining time)
		local spiralDur = math.clamp(4.8, 1.5, MAX_T - (os.clock() - startedAt))
		local spiralStart = ball.Position
		elapsed = 0
		while elapsed < spiralDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / spiralDur, 0, 1)
			local radius = 18 * (1 - u * 0.7)
			local angle = elapsed * 6.5
			local progress = spiralStart:Lerp(Vector3.new(goalPos.X, goalPos.Y + 4, goalPos.Z), u)
			local target = progress + right * (math.cos(angle) * radius) + Vector3.new(0, math.sin(angle) * 6 + 8 * (1 - u), 0)

			local desiredVel = (target - ball.Position) * 7
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 14, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 12, 0, 1))
			end
		end
	end)

	if not ok then warn("[VortexSpiral] Error:", err) end
	cleanup(activeBall)
end

-- 10) Lightning Zigzag â€“ aggressive high-speed left-right zigs while advancing
local function runLightningZigzag()
	if isBusy then return end
	if not hasBall() then showCenterNotice("You Need The Ball For This To Work.") return end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goalPos = getEnemyGoalPosition()
	if not humanoid or not root or not goalPos then showCenterNotice("Enemy Goal Not Found.") return end

	isBusy = true
	setButtonsLocked(true, "Lightning")

	local ok, err = pcall(function()
		playAnim(humanoid, NEW_ANIM_A)
		task.wait(0.35)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 25 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.04)
		end
		if not ball then return end
		activeBall = ball
		setBallCanTouch(ball, false)
		task.delay(0.9, function() if activeBall == ball then setBallCanTouch(ball, true) end end)

		local startedAt = os.clock()
		local MAX_T = 9.8
		local smoothedVel = Vector3.zero
		local toGoal = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z)
		local forward = toGoal.Magnitude > 1 and toGoal.Unit or root.CFrame.LookVector
		local right = Vector3.new(-forward.Z, 0, forward.X)

		local zigCount = 7
		local side = 1
		for i = 1, zigCount do
			if (os.clock() - startedAt) > MAX_T - 1.2 then break end
			ball = findBallPart() or ball
			activeBall = ball

			local remaining = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z).Magnitude
			local hopDist = math.clamp(remaining / (zigCount - i + 2), 12, 28)
			local height = 6 + (i % 2) * 9
			local target = ball.Position + forward * hopDist + right * (side * (18 + i * 1.5)) + Vector3.new(0, height, 0)
			side = -side

			local segDur = 0.55 + (i * 0.04)
			local segStart = ball.Position
			local elapsed = 0
			while elapsed < segDur and (os.clock() - startedAt) < MAX_T do
				local dt = RunService.Heartbeat:Wait()
				elapsed += dt
				ball = findBallPart() or ball
				activeBall = ball

				local u = math.clamp(elapsed / segDur, 0, 1)
				local ctrl = segStart:Lerp(target, 0.5) + Vector3.new(0, 12, 0)
				local inv = 1 - u
				local desiredPos = (inv * inv) * segStart + (2 * inv * u) * ctrl + (u * u) * target
				local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
				smoothedVel = smoothedVel:Lerp(desiredVel * 0.85, math.clamp(dt * 18, 0, 1))

				local bv, bg = ensureMovers(ball)
				bv.Velocity = smoothedVel
				if smoothedVel.Magnitude > 2 then
					bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 14, 0, 1))
				end
			end
		end

		-- Final snap to goal
		local finalDur = math.clamp(1.4, 0.6, MAX_T - (os.clock() - startedAt))
		local finalStart = ball.Position
		local finalTarget = Vector3.new(goalPos.X, goalPos.Y + 3, goalPos.Z)
		local elapsed = 0
		while elapsed < finalDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / finalDur, 0, 1)
			local desiredPos = finalStart:Lerp(finalTarget, u * u)
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.75, math.clamp(dt * 20, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
		end
	end)

	if not ok then warn("[LightningZigzag] Error:", err) end
	cleanup(activeBall)
end

-- 11) Boomerang Curve â€“ shoots past goal then curves sharply back in
local function runBoomerangCurve()
	if isBusy then return end
	if not hasBall() then showCenterNotice("You Need The Ball For This To Work.") return end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goalPos = getEnemyGoalPosition()
	if not humanoid or not root or not goalPos then showCenterNotice("Enemy Goal Not Found.") return end

	isBusy = true
	setButtonsLocked(true, "Boomerang")

	local ok, err = pcall(function()
		playAnim(humanoid, NEW_ANIM_B)
		task.wait(0.4)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 25 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.04)
		end
		if not ball then return end
		activeBall = ball
		setBallCanTouch(ball, false)
		task.delay(1.0, function() if activeBall == ball then setBallCanTouch(ball, true) end end)

		local startedAt = os.clock()
		local MAX_T = 10.0
		local smoothedVel = Vector3.zero
		local toGoal = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z)
		local forward = toGoal.Magnitude > 1 and toGoal.Unit or root.CFrame.LookVector
		local right = Vector3.new(-forward.Z, 0, forward.X)
		local side = (math.random() > 0.5) and 1 or -1

		-- Phase 1: Overshoot past the goal
		local overshoot = goalPos + forward * 38 + right * (side * 22) + Vector3.new(0, 26, 0)
		local goDur = 2.6
		local elapsed = 0
		local startPos = ball.Position
		while elapsed < goDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / goDur, 0, 1)
			local ctrl = startPos:Lerp(overshoot, 0.5) + right * (side * 25) + Vector3.new(0, 18, 0)
			local inv = 1 - u
			local desiredPos = (inv * inv) * startPos + (2 * inv * u) * ctrl + (u * u) * overshoot
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.7, math.clamp(dt * 15, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 12, 0, 1))
			end
		end

		-- Phase 2: Sharp curve back into the goal
		local returnDur = math.clamp(3.8, 1.5, MAX_T - (os.clock() - startedAt))
		local returnStart = ball.Position
		local finalTarget = Vector3.new(goalPos.X, goalPos.Y + 3.2, goalPos.Z)
		elapsed = 0
		while elapsed < returnDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / returnDur, 0, 1)
			local ctrl = returnStart:Lerp(finalTarget, 0.4) - right * (side * 42) + Vector3.new(0, 14 * (1 - u), 0)
			local inv = 1 - u
			local desiredPos = (inv * inv) * returnStart + (2 * inv * u) * ctrl + (u * u) * finalTarget
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.75, math.clamp(dt * 16, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 13, 0, 1))
			end
		end
	end)

	if not ok then warn("[BoomerangCurve] Error:", err) end
	cleanup(activeBall)
end

-- 12) Slingshot Arc â€“ pulls back then launches in a big powerful arc
local function runSlingshotArc()
	if isBusy then return end
	if not hasBall() then showCenterNotice("You Need The Ball For This To Work.") return end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goalPos = getEnemyGoalPosition()
	if not humanoid or not root or not goalPos then showCenterNotice("Enemy Goal Not Found.") return end

	isBusy = true
	setButtonsLocked(true, "Slingshot")

	local ok, err = pcall(function()
		playAnim(humanoid, NEW_ANIM_A)
		task.wait(0.4)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 25 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.04)
		end
		if not ball then return end
		activeBall = ball
		setBallCanTouch(ball, false)
		task.delay(1.1, function() if activeBall == ball then setBallCanTouch(ball, true) end end)

		local startedAt = os.clock()
		local MAX_T = 10.3
		local smoothedVel = Vector3.zero
		local toGoal = Vector3.new(goalPos.X - root.Position.X, 0, goalPos.Z - root.Position.Z)
		local forward = toGoal.Magnitude > 1 and toGoal.Unit or root.CFrame.LookVector
		local right = Vector3.new(-forward.Z, 0, forward.X)

		-- Phase 1: Pull back (load the slingshot)
		local pullDur = 1.15
		local pullTarget = root.Position - forward * 16 + Vector3.new(0, 9, 0)
		local elapsed = 0
		local startPos = ball.Position
		while elapsed < pullDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / pullDur, 0, 1)
			local desiredPos = startPos:Lerp(pullTarget, u)
			local desiredVel = (desiredPos - ball.Position) * 7
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 14, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
		end

		-- Phase 2: Massive arc launch toward goal
		local launchDur = math.clamp(5.8, 2.0, MAX_T - (os.clock() - startedAt))
		local launchStart = ball.Position
		local side = (math.random() > 0.5) and 1 or -1
		local apex = launchStart:Lerp(goalPos, 0.45) + Vector3.new(0, 55, 0) + right * (side * 18)
		local finalTarget = Vector3.new(goalPos.X, goalPos.Y + 3.5, goalPos.Z)
		elapsed = 0
		while elapsed < launchDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / launchDur, 0, 1)
			-- Quadratic Bezier via apex
			local inv = 1 - u
			local desiredPos = (inv * inv) * launchStart + (2 * inv * u) * apex + (u * u) * finalTarget
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.8, math.clamp(dt * 16, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 13, 0, 1))
			end
		end
	end)

	if not ok then warn("[SlingshotArc] Error:", err) end
	cleanup(activeBall)
end

-- 13) Tornado Drop â€“ spins upward into a tornado, holds, then drops near goal
local function runTornadoDrop()
	if isBusy then return end
	if not hasBall() then showCenterNotice("You Need The Ball For This To Work.") return end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goalPos = getEnemyGoalPosition()
	if not humanoid or not root or not goalPos then showCenterNotice("Enemy Goal Not Found.") return end

	isBusy = true
	setButtonsLocked(true, "Tornado")

	local ok, err = pcall(function()
		playAnim(humanoid, NEW_ANIM_B)
		task.wait(0.4)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 25 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.04)
		end
		if not ball then return end
		activeBall = ball
		setBallCanTouch(ball, false)
		task.delay(1.0, function() if activeBall == ball then setBallCanTouch(ball, true) end end)

		local startedAt = os.clock()
		local MAX_T = 10.4
		local smoothedVel = Vector3.zero
		local toGoal = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z)
		local forward = toGoal.Magnitude > 1 and toGoal.Unit or root.CFrame.LookVector
		local right = Vector3.new(-forward.Z, 0, forward.X)

		-- Rise while spinning (tornado)
		local riseDur = 2.8
		local elapsed = 0
		local base = ball.Position
		while elapsed < riseDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / riseDur, 0, 1)
			local radius = 7 * (1 - u * 0.4)
			local angle = elapsed * 13
			local height = 12 + u * 52
			local progress = forward * (u * 28)
			local target = base + progress + right * (math.cos(angle) * radius) + Vector3.new(0, height, math.sin(angle) * radius)

			local desiredVel = (target - ball.Position) * 9
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 16, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 14, 0, 1))
			end
		end

		-- Hold high briefly while still spinning slowly
		local holdDur = 1.1
		elapsed = 0
		local holdCenter = ball.Position
		while elapsed < holdDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local angle = elapsed * 5
			local target = holdCenter + right * (math.cos(angle) * 5) + Vector3.new(0, math.sin(elapsed * 3) * 2, math.sin(angle) * 5)
			local desiredVel = (target - ball.Position) * 6
			smoothedVel = smoothedVel:Lerp(desiredVel, math.clamp(dt * 12, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
		end

		-- Hard vertical drop toward goal area
		local dropDur = math.clamp(2.8, 1.0, MAX_T - (os.clock() - startedAt))
		local dropStart = ball.Position
		local dropTarget = Vector3.new(goalPos.X, goalPos.Y + 2.5, goalPos.Z) + right * ((math.random() > 0.5) and 6 or -6)
		elapsed = 0
		while elapsed < dropDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / dropDur, 0, 1)
			local desiredPos = dropStart:Lerp(dropTarget, u * u * u) -- ease-in for slam feel
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.9, math.clamp(dt * 20, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
		end
	end)

	if not ok then warn("[TornadoDrop] Error:", err) end
	cleanup(activeBall)
end

-- 14) Phantom Weave â€“ low weaving path that snakes around players then rises to goal
local function runPhantomWeave()
	if isBusy then return end
	if not hasBall() then showCenterNotice("You Need The Ball For This To Work.") return end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goalPos = getEnemyGoalPosition()
	if not humanoid or not root or not goalPos then showCenterNotice("Enemy Goal Not Found.") return end

	isBusy = true
	setButtonsLocked(true, "Phantom")

	local ok, err = pcall(function()
		playAnim(humanoid, NEW_ANIM_A)
		task.wait(0.35)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 25 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.04)
		end
		if not ball then return end
		activeBall = ball
		setBallCanTouch(ball, false)
		task.delay(0.95, function() if activeBall == ball then setBallCanTouch(ball, true) end end)

		local startedAt = os.clock()
		local MAX_T = 10.1
		local smoothedVel = Vector3.zero
		local toGoal = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z)
		local forward = toGoal.Magnitude > 1 and toGoal.Unit or root.CFrame.LookVector
		local right = Vector3.new(-forward.Z, 0, forward.X)

		local weaveCount = 6
		local side = 1
		for i = 1, weaveCount do
			if (os.clock() - startedAt) > MAX_T - 1.5 then break end
			ball = findBallPart() or ball
			activeBall = ball

			local remaining = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z).Magnitude
			local hop = math.clamp(remaining / (weaveCount - i + 2.5), 14, 26)
			local height = 2.2 + math.sin(i) * 1.8 -- stays low
			local target = ball.Position + forward * hop + right * (side * (16 + i)) + Vector3.new(0, height, 0)

			-- Avoid nearby enemies a bit
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player and plr.Character then
					local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
					if hrp and (hrp.Position - target).Magnitude < 11 then
						target = target + right * (side * 9)
						break
					end
				end
			end

			side = -side
			local segDur = 0.62
			local segStart = ball.Position
			local elapsed = 0
			while elapsed < segDur and (os.clock() - startedAt) < MAX_T do
				local dt = RunService.Heartbeat:Wait()
				elapsed += dt
				ball = findBallPart() or ball
				activeBall = ball

				local u = math.clamp(elapsed / segDur, 0, 1)
				local ctrl = segStart:Lerp(target, 0.5) + Vector3.new(0, 5, 0)
				local inv = 1 - u
				local desiredPos = (inv * inv) * segStart + (2 * inv * u) * ctrl + (u * u) * target
				local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
				smoothedVel = smoothedVel:Lerp(desiredVel * 0.8, math.clamp(dt * 17, 0, 1))
				local bv, bg = ensureMovers(ball)
				bv.Velocity = smoothedVel
			end
		end

		-- Final rise + curve into goal
		local finalDur = math.clamp(2.6, 1.0, MAX_T - (os.clock() - startedAt))
		local finalStart = ball.Position
		local sideSign = side
		local finalTarget = Vector3.new(goalPos.X, goalPos.Y + 3.8, goalPos.Z)
		local ctrl = finalStart:Lerp(finalTarget, 0.5) + right * (sideSign * 28) + Vector3.new(0, 24, 0)
		local elapsed = 0
		while elapsed < finalDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / finalDur, 0, 1)
			local inv = 1 - u
			local desiredPos = (inv * inv) * finalStart + (2 * inv * u) * ctrl + (u * u) * finalTarget
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.7, math.clamp(dt * 16, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 12, 0, 1))
			end
		end
	end)

	if not ok then warn("[PhantomWeave] Error:", err) end
	cleanup(activeBall)
end

-- 15) Comet Slam â€“ fast high-angle launch that finishes with a hard downward slam near goal
local function runCometSlam()
	if isBusy then return end
	if not hasBall() then showCenterNotice("You Need The Ball For This To Work.") return end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local goalPos = getEnemyGoalPosition()
	if not humanoid or not root or not goalPos then showCenterNotice("Enemy Goal Not Found.") return end

	isBusy = true
	setButtonsLocked(true, "Comet")

	local ok, err = pcall(function()
		playAnim(humanoid, NEW_ANIM_B)
		task.wait(0.4)
		fireShoot()

		local ball: BasePart?
		for _ = 1, 25 do
			ball = extractBasePart(workspace:FindFirstChild(BALL_NAME))
			if ball then break end
			task.wait(0.04)
		end
		if not ball then return end
		activeBall = ball
		setBallCanTouch(ball, false)
		task.delay(1.0, function() if activeBall == ball then setBallCanTouch(ball, true) end end)

		local startedAt = os.clock()
		local MAX_T = 9.9
		local smoothedVel = Vector3.zero
		local toGoal = Vector3.new(goalPos.X - ball.Position.X, 0, goalPos.Z - ball.Position.Z)
		local forward = toGoal.Magnitude > 1 and toGoal.Unit or root.CFrame.LookVector
		local right = Vector3.new(-forward.Z, 0, forward.X)
		local side = (math.random() > 0.5) and 1 or -1

		-- Long high comet arc
		local arcDur = 4.2
		local startPos = ball.Position
		local apex = startPos:Lerp(goalPos, 0.5) + Vector3.new(0, 62, 0) + right * (side * 20)
		local nearGoal = Vector3.new(goalPos.X, goalPos.Y + 18, goalPos.Z) + right * (side * 8)
		local elapsed = 0
		while elapsed < arcDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / arcDur, 0, 1)
			local inv = 1 - u
			local desiredPos = (inv * inv) * startPos + (2 * inv * u) * apex + (u * u) * nearGoal
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 0.75, math.clamp(dt * 15, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
			if smoothedVel.Magnitude > 2 then
				bg.CFrame = bg.CFrame:Lerp(CFrame.lookAt(ball.Position, ball.Position + smoothedVel.Unit), math.clamp(dt * 12, 0, 1))
			end
		end

		-- Hard downward slam
		local slamDur = math.clamp(2.0, 0.8, MAX_T - (os.clock() - startedAt))
		local slamStart = ball.Position
		local slamTarget = Vector3.new(goalPos.X, goalPos.Y + 2.2, goalPos.Z)
		elapsed = 0
		while elapsed < slamDur and (os.clock() - startedAt) < MAX_T do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			ball = findBallPart() or ball
			activeBall = ball

			local u = math.clamp(elapsed / slamDur, 0, 1)
			local desiredPos = slamStart:Lerp(slamTarget, u * u)
			local desiredVel = (desiredPos - ball.Position) / math.max(dt, 1/60)
			smoothedVel = smoothedVel:Lerp(desiredVel * 1.05, math.clamp(dt * 22, 0, 1))
			local bv, bg = ensureMovers(ball)
			bv.Velocity = smoothedVel
		end
	end)

	if not ok then warn("[CometSlam] Error:", err) end
	cleanup(activeBall)
end

-- Compact, individually-toggleable buttons for the Custom Skills tab.
local abilityGui: ScreenGui? = nil
local abilityHolder: Frame? = nil
local abilityButtons = {}

local abilitySpecs = {
    {
        key = "AnkleWall",
        toggle = "SkillAnkleBreakerWall",
        text = "Ankle-Breaker Wall",
        name = "AnkleBreakerWallButton",
        color = Color3.fromRGB(255, 95, 95),
        fn = runAnkleBreakerWall,
    },
	
    {
        key = "Mirage",
        toggle = "SkillMirageReturn",
        text = "Mirage Return",
        name = "MirageReturnButton",
        color = Color3.fromRGB(130, 90, 255),
        fn = runMirageReturn,
    },
    {
        key = "Ricochet",
        toggle = "SkillRicochetDrive",
        text = "Ricochet Drive",
        name = "RicochetDriveButton",
        color = Color3.fromRGB(255, 140, 60),
        fn = runRicochetDrive,
    },
    {
        key = "Pendulum",
        toggle = "SkillPendulumSnap",
        text = "Pendulum Snap",
        name = "PendulumSnapButton",
        color = Color3.fromRGB(70, 210, 255),
        fn = runPendulumSnap,
    },
    {
        key = "Switchback",
        toggle = "SkillFakeOutSwitchback",
        text = "Fake-Out Switch",
        name = "FakeOutSwitchButton",
        color = Color3.fromRGB(255, 85, 165),
        fn = runFakeOutSwitchback,
    },
    {
        key = "Strat",
        toggle = "SkillStratosphereDrop",
        text = "Strat Drop",
        name = "StratDropButton",
        color = Color3.fromRGB(120, 255, 170),
        fn = runStratosphereDrop,
    },
    {
        key = "GoalMirage",
        toggle = "SkillGoalMirage",
        text = "Goal Mirage",
        name = "GoalMirageButton",
        color = Color3.fromRGB(255, 220, 90),
        fn = runGoalMirage,
    },
    -- NEW SKILLS
    {
        key = "Orbital",
        toggle = "SkillOrbitalRing",
        text = "Orbital Ring",
        name = "OrbitalRingButton",
        color = Color3.fromRGB(180, 80, 255),
        fn = runOrbitalRing,
    },
    {
        key = "Vortex",
        toggle = "SkillVortexSpiral",
        text = "Vortex Spiral",
        name = "VortexSpiralButton",
        color = Color3.fromRGB(60, 200, 255),
        fn = runVortexSpiral,
    },
    {
        key = "Lightning",
        toggle = "SkillLightningZigzag",
        text = "Lightning Zigzag",
        name = "LightningZigzagButton",
        color = Color3.fromRGB(255, 230, 60),
        fn = runLightningZigzag,
    },
    {
        key = "Boomerang",
        toggle = "SkillBoomerangCurve",
        text = "Boomerang Curve",
        name = "BoomerangCurveButton",
        color = Color3.fromRGB(255, 120, 40),
        fn = runBoomerangCurve,
    },
    {
        key = "Slingshot",
        toggle = "SkillSlingshotArc",
        text = "Slingshot Arc",
        name = "SlingshotArcButton",
        color = Color3.fromRGB(100, 255, 140),
        fn = runSlingshotArc,
    },
    {
        key = "Tornado",
        toggle = "SkillTornadoDrop",
        text = "Tornado Drop",
        name = "TornadoDropButton",
        color = Color3.fromRGB(160, 100, 255),
        fn = runTornadoDrop,
    },
    {
        key = "Phantom",
        toggle = "SkillPhantomWeave",
        text = "Phantom Weave",
        name = "PhantomWeaveButton",
        color = Color3.fromRGB(200, 200, 255),
        fn = runPhantomWeave,
    },
    {
        key = "Comet",
        toggle = "SkillCometSlam",
        text = "Comet Slam",
        name = "CometSlamButton",
        color = Color3.fromRGB(255, 90, 60),
        fn = runCometSlam,
    },
}

local function ensureAbilityGui()
    if abilityGui and abilityGui.Parent then
        return
    end

    local parent = getGuiParent()
    local old = parent:FindFirstChild("AuraAbilitiesGui")
    if old then old:Destroy() end
    local oldOld = parent:FindFirstChild("AuraKickGui")
    if oldOld then oldOld:Destroy() end

    abilityGui = Instance.new("ScreenGui")
    abilityGui.Name = "AuraAbilitiesGui"
    abilityGui.ResetOnSpawn = false
    abilityGui.IgnoreGuiInset = true
    abilityGui.Parent = parent

    abilityHolder = Instance.new("Frame")
    abilityHolder.Name = "AbilityButtons"
    abilityHolder.AnchorPoint = Vector2.new(1, 1)
    abilityHolder.Position = UDim2.new(1, -14, 1, -100)
    abilityHolder.Size = UDim2.fromOffset(122, 0)
    abilityHolder.AutomaticSize = Enum.AutomaticSize.Y
    abilityHolder.BackgroundTransparency = 1
    abilityHolder.Visible = false
    abilityHolder.Parent = abilityGui

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 5)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = abilityHolder

    for index, spec in ipairs(abilitySpecs) do
                if spec.key == "Strat" or spec.key == "AnkleWall" then
            local isAnkle = (spec.key == "AnkleWall")
            local wrap = Instance.new("Frame")
            wrap.Name = spec.name
            wrap.LayoutOrder = isAnkle and 0 or index
            wrap.Size = UDim2.new(1, -6, 0, 56)
            wrap.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
            wrap.Visible = false
            wrap.Parent = abilityHolder
            Instance.new("UICorner", wrap).CornerRadius = UDim.new(0, 7)

            local stroke = Instance.new("UIStroke", wrap)
            stroke.Color = spec.color
            stroke.Thickness = 1.5

            local title = Instance.new("TextLabel", wrap)
            title.Name = "AbilityName"
            title.Position = UDim2.new(0, 0, 0, 2)
            title.Size = UDim2.new(1, 0, 0, 18)
            title.BackgroundTransparency = 1
            title.Active = false
            title.Text = isAnkle and "Ankle-Breaker Wall" or "Stratosphere Drop"
            title.TextColor3 = Color3.new(1, 1, 1)
            title.Font = Enum.Font.GothamSemibold
            title.TextSize = 11

            local divider = Instance.new("Frame", wrap)
            divider.Size = UDim2.new(0, 1, 0, 28)
            divider.Position = UDim2.new(0.5, 0, 0, 24)
            divider.BackgroundColor3 = Color3.fromRGB(90, 90, 105)
            divider.BorderSizePixel = 0

            local otherBtn = Instance.new("TextButton", wrap)
            otherBtn.Name = "OtherButton"
            otherBtn.Position = UDim2.new(0, 2, 0, 24)
            otherBtn.Size = UDim2.new(0.5, -3, 0, 29)

            local selfBtn = Instance.new("TextButton", wrap)
            selfBtn.Name = "SelfButton"
            selfBtn.Position = UDim2.new(0.5, 1, 0, 24)
            selfBtn.Size = UDim2.new(0.5, -3, 0, 29)

            for _, b in ipairs({ otherBtn, selfBtn }) do
                b.BackgroundTransparency = 1
                b.TextColor3 = Color3.new(1, 1, 1)
                b.Font = Enum.Font.GothamBold
                b.TextSize = 11
                b.AutoButtonColor = true
            end

            otherBtn.Text = "Other"
            selfBtn.Text = "Self"

            otherBtn.Activated:Connect(function() task.spawn(spec.fn, "Other") end)
            selfBtn.Activated:Connect(function() task.spawn(spec.fn, "Self") end)

            abilityButtons[spec.key] = wrap
            if isAnkle then
                ankleOtherBtn = otherBtn
                ankleSelfBtn = selfBtn
            else
                stratOtherBtn = otherBtn
                stratBtn = selfBtn
            end
        else
            local btn = Instance.new("TextButton")
            btn.Name = spec.name; btn.LayoutOrder = index; btn.Size = UDim2.new(1, -6, 0, 32)
            btn.BackgroundColor3 = Color3.fromRGB(25, 25, 35); btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            btn.Font = Enum.Font.GothamSemibold; btn.TextSize = 12; btn.TextWrapped = false
            btn.TextTruncate = Enum.TextTruncate.AtEnd; btn.Text = spec.text; btn.Visible = false; btn.Parent = abilityHolder
            local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 7); corner.Parent = btn
            local stroke = Instance.new("UIStroke"); stroke.Color = spec.color; stroke.Thickness = 1.5; stroke.Parent = btn
            btn.Activated:Connect(function() task.spawn(spec.fn) end)
            abilityButtons[spec.key] = btn
            if spec.key == "GoalMirage" then goalMirageBtn = btn end
            if spec.key == "Mirage" then mirageBtn = btn end
            if spec.key == "Ricochet" then ricochetBtn = btn end
            if spec.key == "Pendulum" then pendulumBtn = btn end
            if spec.key == "Switchback" then switchbackBtn = btn end
        end
    end
end

local function setAbilityButtonVisible(key: string, visible: boolean)
    ensureAbilityGui()
    local button = abilityButtons[key]
    if button then
        button.Visible = visible
    end

    local anyVisible = false
    for _, currentButton in pairs(abilityButtons) do
        if currentButton.Visible then
            anyVisible = true
            break
        end
    end

    if abilityHolder then
        abilityHolder.Visible = anyVisible
    end
end

ensureAbilityGui()

SkillsGroup:AddToggle("SkillMirageReturn", {
    Text = "Mirage Return Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Mirage", value)
    end,
})

SkillsGroup:AddToggle("SkillRicochetDrive", {
    Text = "Ricochet Drive Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Ricochet", value)
    end,
})

SkillsGroup:AddToggle("SkillPendulumSnap", {
    Text = "Pendulum Snap Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Pendulum", value)
    end,
})

SkillsGroup:AddToggle("SkillFakeOutSwitchback", {
    Text = "Fake-Out Switch Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Switchback", value)
    end,
})

SkillsGroup:AddToggle("SkillStratosphereDrop", {
    Text = "Strat Drop Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Strat", value)
    end,
})

SkillsGroup:AddToggle("SkillGoalMirage", {
    Text = "Goal Mirage Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("GoalMirage", value)
    end,
})

	SkillsGroup:AddToggle("SkillAnkleBreakerWall", {
    Text = "Ankle-Breaker Wall Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("AnkleWall", value)
    end,
})

-- New skill toggles
SkillsGroup:AddToggle("SkillOrbitalRing", {
    Text = "Orbital Ring Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Orbital", value)
    end,
})

SkillsGroup:AddToggle("SkillVortexSpiral", {
    Text = "Vortex Spiral Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Vortex", value)
    end,
})

SkillsGroup:AddToggle("SkillLightningZigzag", {
    Text = "Lightning Zigzag Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Lightning", value)
    end,
})

SkillsGroup:AddToggle("SkillBoomerangCurve", {
    Text = "Boomerang Curve Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Boomerang", value)
    end,
})

SkillsGroup:AddToggle("SkillSlingshotArc", {
    Text = "Slingshot Arc Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Slingshot", value)
    end,
})

SkillsGroup:AddToggle("SkillTornadoDrop", {
    Text = "Tornado Drop Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Tornado", value)
    end,
})

SkillsGroup:AddToggle("SkillPhantomWeave", {
    Text = "Phantom Weave Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Phantom", value)
    end,
})

SkillsGroup:AddToggle("SkillCometSlam", {
    Text = "Comet Slam Button",
    Default = false,
    Callback = function(value)
        setAbilityButtonVisible("Comet", value)
    end,
})


Library:OnUnload(function()
    if abilityGui then
        abilityGui:Destroy()
        abilityGui = nil
        abilityHolder = nil
    end
end)

end

--==================================================
-- UI SETTINGS
--==================================================

local MenuGroup = Other

MenuGroup:AddLabel("Menu Keybind")
    :AddKeyPicker("MenuKeybind", {
        Default = "RightShift",
        NoUI = true,
        Text = "Toggle Menu",
    })

Library.ToggleKeybind = Options.MenuKeybind

MenuGroup:AddToggle("ShowKeybindMenu", {
    Text = "Show Keybind Menu",
    Default = Library.KeybindFrame.Visible,

    Callback = function(value)
        Library.KeybindFrame.Visible = value
    end,
})

MenuGroup:AddToggle("CustomCursor", {
    Text = "Custom Cursor",
    Default = Library.ShowCustomCursor,

    Callback = function(value)
        Library.ShowCustomCursor = value
    end,
})

MenuGroup:AddDivider()

MenuGroup:AddButton({
    Text = "Unload Script",
    Func = function()
        Library:Unload()
    end,

    Tooltip = "Disables the UI and cleans up active features.",
})

--==================================================
-- THEME MANAGER & SAVE MANAGER
--==================================================

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({
    "MenuKeybind",
})

ThemeManager:SetFolder("BlueLockUltimate")
SaveManager:SetFolder("BlueLockUltimate")

SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

--==================================================
-- CLEANUP
--==================================================

Library:OnUnload(function()

    StopTPWalk()

    if TPWalkRespawnConnection then
        TPWalkRespawnConnection:Disconnect()
        TPWalkRespawnConnection = nil
    end

    DisableFlyingBall()
    ClearPrediction()
    StopAutoDribble()
    StopHitbox()
    StopAutoDive()
    StopFreecam()
    RemoveFreecamButton()
    DisableAbilityCooldown()
	StopMetavision()

end)

--==================================================
-- FINISHED
--==================================================

Notify(
    "Blue Lock Rivals: Ultimate",
    "Successfully loaded!"
)

SaveManager:LoadAutoloadConfig()
