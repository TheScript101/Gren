local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ==========================================
-- ABILITY 1: MOON PALACE CONFIG
-- ==========================================
local MOON_DETECT_ANIM_ID = "rbxassetid://122607727974119"
local MOON_PALACE_ANIM_ID = "rbxassetid://115561023870463"

local MOON_PALACE_DURATION = 0.8
local PRE_TP_WAIT = 0.26
local LOOP_WAIT = 0.05
local LOOP_COUNT = 6
local PUNCH_COUNT = 4
local PUNCH_INTERVAL = 0.4

-- ==========================================
-- ABILITY 2: PROJECTION BREAKER / BOUNDING CONFIG
-- ==========================================
local BOUNDING_DETECT_ANIM_ID = "rbxassetid://101079657277587"
local BOUNDING_ANIM_ID = "rbxassetid://139956651661073"

local VELOCITY_1_LOCAL = Vector3.new(0, 40, 40) -- Up (+Y) and Backward (+Z), No track
local VELOCITY_1_DURATION = 0.5
local BOUNDING_WAIT = 0.5

local VELOCITY_2_LOCAL = Vector3.new(0, -250, -200) -- Dives down & forward, then slides along ground
local GROUND_SLIDE_Y = 0 -- Keeps sliding flat on ground once touching floor
local GROUND_CHECK_DISTANCE = 3.5 -- Adjust if your character/hip height is taller or shorter
local VELOCITY_2_DURATION = 0.25

-- Remote reference
local punchRemote = ReplicatedStorage
	:WaitForChild("Knit")
	:WaitForChild("Knit")
	:WaitForChild("Services")
	:WaitForChild("NaoyaService")
	:WaitForChild("RE")
	:WaitForChild("Activated")

local selectedTargetModel: Model? = nil
local currentHighlight: Highlight? = nil
local isRunningSequence = false
local animConnection: RBXScriptConnection? = nil

-- Normalize animation IDs for reliable comparison
local function normalizeAnimId(id: string?): string
	if not id then
		return ""
	end
	local digits = string.match(id, "%d+")
	return digits or id
end

local moonDetectDigits = normalizeAnimId(MOON_DETECT_ANIM_ID)
local boundingDetectDigits = normalizeAnimId(BOUNDING_DETECT_ANIM_ID)

-- Clear previous chams highlight
local function clearHighlight()
	if currentHighlight then
		currentHighlight:Destroy()
		currentHighlight = nil
	end
end

-- Apply soft red highlight ("chams") to a target character
local function applyTargetHighlight(targetModel: Model)
	clearHighlight()

	local highlight = Instance.new("Highlight")
	highlight.Name = "TargetChamsHighlight"
	highlight.Adornee = targetModel
	highlight.FillColor = Color3.fromRGB(255, 85, 85)
	highlight.FillTransparency = 0.65
	highlight.OutlineColor = Color3.fromRGB(255, 130, 130)
	highlight.OutlineTransparency = 0.2
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = targetModel

	currentHighlight = highlight
end

-- Find nearest living character to LocalPlayer
local function getNearestTarget(): Model?
	local myChar = player.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not myRoot then
		return nil
	end

	local nearestModel: Model? = nil
	local shortestDistance = math.huge

	for _, otherPlayer in ipairs(Players:GetPlayers()) do
		if otherPlayer ~= player then
			local char = otherPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?

			if char and hum and hum.Health > 0 and root then
				local dist = (root.Position - myRoot.Position).Magnitude
				if dist < shortestDistance then
					shortestDistance = dist
					nearestModel = char
				end
			end
		end
	end

	return nearestModel
end

-- Helper to play an animation on LocalPlayer
local function playAnimation(animId: string, stopAfterSeconds: number?): AnimationTrack?
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end

	local anim = Instance.new("Animation")
	anim.AnimationId = animId

	local track = animator:LoadAnimation(anim)
	track.Priority = Enum.AnimationPriority.Action
	track:Play()

	anim:Destroy()

	if stopAfterSeconds and stopAfterSeconds > 0 then
		task.delay(stopAfterSeconds, function()
			if track and track.IsPlaying then
				track:Stop(0)
			end
		end)
	end

	return track
end

-- Apply linear velocity (track = false locks initial facing; track = true follows live orientation)
local function isGrounded(hrp: BasePart): boolean
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local ignoreList = {}
	if player.Character then
		table.insert(ignoreList, player.Character)
	end
	if selectedTargetModel then
		table.insert(ignoreList, selectedTargetModel)
	end
	rayParams.FilterDescendantsInstances = ignoreList

	local result = workspace:Raycast(hrp.Position, Vector3.new(0, -GROUND_CHECK_DISTANCE, 0), rayParams)
	return result ~= nil
end

local function applyCharacterVelocity(localVec: Vector3, duration: number, trackOrientation: boolean, slideOnGround: boolean)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp then
		return
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "AbilityVelAttachment"
	attachment.Parent = hrp

	local lv = Instance.new("LinearVelocity")
	lv.Name = "AbilityLinearVelocity"
	lv.Attachment0 = attachment
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.MaxForce = math.huge

	local function computeVelocity(): Vector3
		local worldVec = hrp.CFrame:VectorToWorldSpace(localVec)
		if slideOnGround and isGrounded(hrp) then
			-- Keep horizontal/tracked movement, zero out downward slam so it slides instead of bouncing
			local flatForward = Vector3.new(worldVec.X, GROUND_SLIDE_Y, worldVec.Z)
			return flatForward
		end
		return worldVec
	end

	lv.VectorVelocity = computeVelocity()
	lv.Parent = hrp

	local prevAutoRotate = hum and hum.AutoRotate
	if slideOnGround and hum then
		hum.AutoRotate = false
	end

	local conn: RBXScriptConnection? = nil
	if trackOrientation or slideOnGround then
		conn = RunService.Heartbeat:Connect(function()
			if not hrp or not hrp.Parent or not lv.Parent then
				return
			end
			if trackOrientation then
				lv.VectorVelocity = computeVelocity()
			elseif slideOnGround and isGrounded(hrp) then
				local current = lv.VectorVelocity
				lv.VectorVelocity = Vector3.new(current.X, GROUND_SLIDE_Y, current.Z)
			end
		end)
	end

	task.wait(duration)

	if conn then
		conn:Disconnect()
	end
	if hum and prevAutoRotate ~= nil then
		hum.AutoRotate = prevAutoRotate
	end
	if lv then
		lv:Destroy()
	end
	if attachment then
		attachment:Destroy()
	end
end

-- Teleport player 1 stud behind target and face them
local function teleportBehindTarget(targetModel: Model)
	local myChar = player.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart") :: BasePart?
	local targetRoot = targetModel:FindFirstChild("HumanoidRootPart") :: BasePart?

	if not myRoot or not targetRoot then
		return
	end

	local behindPos = targetRoot.Position - (targetRoot.CFrame.LookVector * 1)
	myRoot.CFrame = CFrame.lookAt(behindPos, Vector3.new(targetRoot.Position.X, behindPos.Y, targetRoot.Position.Z))
end

-- Fire punch remote 1-4 times with 0.4s wait between each
local function executePunches()
	for _ = 1, PUNCH_COUNT do
		local args = {
			[1] = false,
		}
		punchRemote:FireServer(unpack(args))
		task.wait(PUNCH_INTERVAL)
	end
end

-- ==========================================
-- SEQUENCE 1: MOON PALACE
-- ==========================================
local function runMoonPalaceSequence()
	if isRunningSequence then
		return
	end

	if not selectedTargetModel or not selectedTargetModel.Parent then
		selectedTargetModel = getNearestTarget()
		if not selectedTargetModel then
			return
		end
		applyTargetHighlight(selectedTargetModel)
	end

	isRunningSequence = true

	local success, err = pcall(function()
		playAnimation(MOON_PALACE_ANIM_ID, MOON_PALACE_DURATION)
		task.wait(PRE_TP_WAIT)

		if selectedTargetModel and selectedTargetModel.Parent then
			teleportBehindTarget(selectedTargetModel)
		end

		for _ = 1, LOOP_COUNT do
			task.wait(LOOP_WAIT)
			if selectedTargetModel and selectedTargetModel.Parent then
				teleportBehindTarget(selectedTargetModel)
			end
		end

		executePunches()
	end)

	if not success then
		warn("Moon Palace sequence error:", err)
	end

	isRunningSequence = false
end

-- ==========================================
-- SEQUENCE 2: PROJECTION BREAKER / BOUNDING
-- ==========================================
local function runBoundingSequence()
	if isRunningSequence then
		return
	end

	isRunningSequence = true

	local success, err = pcall(function()
		-- Start Bounding animation
		playAnimation(BOUNDING_ANIM_ID, nil)

-- Velocity 1: [0, 40, 40] (Up & Backwards) for 0.5s (No track, no ground slide)
task.spawn(function()
	applyCharacterVelocity(VELOCITY_1_LOCAL, VELOCITY_1_DURATION, false, false)
end)

-- [0.5] WAIT
task.wait(BOUNDING_WAIT)

-- Velocity 2: [0, -250, -200] (Down & Forwards) for 0.25s (With track + ground slide)
applyCharacterVelocity(VELOCITY_2_LOCAL, VELOCITY_2_DURATION, true, true)


	if not success then
		warn("Bounding sequence error:", err)
	end

	isRunningSequence = false
end

-- Listen for trigger animations on LocalPlayer's Animator
local function hookCharacterAnimations(character: Model)
	if animConnection then
		animConnection:Disconnect()
		animConnection = nil
	end

	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end

	local animator = humanoid:WaitForChild("Animator", 10) :: Animator?
	if not animator then
		return
	end

	animConnection = animator.AnimationPlayed:Connect(function(track: AnimationTrack)
		local animObj = track.Animation
		local trackId = animObj and normalizeAnimId(animObj.AnimationId) or ""

		if trackId == moonDetectDigits then
			task.spawn(runMoonPalaceSequence)
		elseif trackId == boundingDetectDigits then
			task.spawn(runBoundingSequence)
		end
	end)
end

if player.Character then
	hookCharacterAnimations(player.Character)
end
player.CharacterAdded:Connect(hookCharacterAnimations)

-- Build top-middle draggable "Target" TextButton
local function createTargetSelectorButton()
	local existing = playerGui:FindFirstChild("TargetSelectionGui")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "TargetSelectionGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local button = Instance.new("TextButton")
	button.Name = "SelectNearestTargetButton"
	button.Size = UDim2.fromOffset(110, 38)
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.Position = UDim2.new(0.5, 0, 0, 14)
	button.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
	button.BackgroundTransparency = 0.15
	button.Font = Enum.Font.GothamBold
	button.TextSize = 16
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.Text = "Target"
	button.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 85, 85)
	stroke.Thickness = 1.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	-- Smooth custom drag handling (works with mouse & touch)
	local dragging = false
	local dragStart: Vector2? = nil
	local startPos: UDim2? = nil
	local movedDistance = 0

	button.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = button.Position
			movedDistance = 0
		end
	end)

	button.InputChanged:Connect(function(input: InputObject)
		if dragging and dragStart and startPos then
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local delta = input.Position - dragStart
				movedDistance = math.max(movedDistance, delta.Magnitude)
				button.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging then
				dragging = false
				if movedDistance < 8 then
					local nearest = getNearestTarget()
					if nearest then
						selectedTargetModel = nearest
						applyTargetHighlight(nearest)
					else
						selectedTargetModel = nil
						clearHighlight()
					end
				end
			end
		end
	end)
end

createTargetSelectorButton()
