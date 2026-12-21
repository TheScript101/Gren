local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

-- Configuration
local LINE_COLOR = Color3.fromRGB(0, 255, 0) -- Bright neon green
local LINE_THICKNESS = 0.45                  -- Thicker line for goalkeeper visibility
local SEGMENTS = 55                          -- Segments over the prediction window
local TIME_STEP = 0.055                      -- Time step per segment (~3.0s max horizon)
local GRAVITY_SCALE = 0.45                   -- Airborne gravity multiplier (tune to game)
local MAGNUS_STRENGTH = 0.02                 -- Curve/spin strength (0 = no curve)
local DRAG_PER_SECOND = 0.0                  -- Exponential velocity damping (e.g. 0.15 if shots slow down)
local MIN_SPEED = 0.5                        -- Minimum ball speed to render trajectory
local GROUND_CHECK_DIST = 2.5                -- Distance below ball treated as rolling
local GROUND_LIFT = 0.25                     -- Turf clearance for rolling segments
local WALL_CLEARANCE = 0.05                  -- Offset off hit normals to prevent z-fighting
local BALL_RADIUS_PADDING = 0.25             -- Keeps first ray outside the ball's extents

-- Folder to hold prediction line parts
local visualsFolder = Workspace:FindFirstChild("BallPredictionVisuals")
if visualsFolder then
	visualsFolder:Destroy()
end
visualsFolder = Instance.new("Folder")
visualsFolder.Name = "BallPredictionVisuals"
visualsFolder.Parent = Workspace

local segments = table.create(SEGMENTS)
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

local lastHighlightedFootball: Instance? = nil
local activeHighlight: Highlight? = nil

local function hideLine()
	for i = 1, SEGMENTS do
		segments[i].Transparency = 1
	end
end

local function clearHighlight()
	if activeHighlight then
		activeHighlight:Destroy()
		activeHighlight = nil
	end
	lastHighlightedFootball = nil
end

-- Attach Highlight to Football and clean up if the ball model is replaced
local function ensureHighlight(football: Instance)
	if lastHighlightedFootball ~= football then
		clearHighlight()
		local highlight = Instance.new("Highlight")
		highlight.Name = "BallTrackerHighlight"
		highlight.Adornee = football
		highlight.FillColor = LINE_COLOR
		highlight.FillTransparency = 0.4
		highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Enabled = true
		highlight.Parent = football

		activeHighlight = highlight
		lastHighlightedFootball = football
	elseif activeHighlight and activeHighlight.Parent ~= football then
		activeHighlight.Adornee = football
		activeHighlight.Parent = football
	end
end

local function isBallPart(inst: Instance?, football: Instance): boolean
	return inst == football or (inst ~= nil and inst:IsDescendantOf(football))
end

local function getBallRadius(trackPart: BasePart): number
	local ext = trackPart.Size
	return math.max(ext.X, ext.Y, ext.Z) * 0.5
end

-- Raycast from `origin` along `delta`, ignoring only the ball's own parts (not skipping walls behind it)
local function raycastExcludingBall(
	origin: Vector3,
	delta: Vector3,
	football: Instance,
	baseFilter: { Instance }
): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local filter = table.create(#baseFilter + 1)
	for i, item in ipairs(baseFilter) do
		filter[i] = item
	end

	local remainingOrigin = origin
	local remainingDelta = delta

	for _ = 1, 4 do
		params.FilterDescendantsInstances = filter
		local hit = Workspace:Raycast(remainingOrigin, remainingDelta, params)
		if not hit then
			return nil
		end
		if not isBallPart(hit.Instance, football) then
			return hit
		end

		-- Advance just past the hit point along the ray without changing the remaining vector
		local hitDist = (hit.Position - remainingOrigin).Magnitude
		local step = math.min(hitDist + 0.05, remainingDelta.Magnitude)
		remainingOrigin = remainingOrigin + remainingDelta.Unit * step
		remainingDelta = (origin + delta) - remainingOrigin
		if remainingDelta.Magnitude < 0.01 then
			return nil
		end
		table.insert(filter, hit.Instance)
	end

	return nil
end

RunService.RenderStepped:Connect(function()
	local football = Workspace:FindFirstChild("Football")
	if not football then
		clearHighlight()
		hideLine()
		return
	end

	ensureHighlight(football)

	local trackPart = football:FindFirstChild("Hitbox")
		or (football:IsA("BasePart") and football or football.PrimaryPart)
	if not trackPart or not trackPart:IsA("BasePart") then
		hideLine()
		return
	end

	local pos = trackPart.Position
	local vel = trackPart.AssemblyLinearVelocity
	local angVel = trackPart.AssemblyAngularVelocity
	local speed = vel.Magnitude

	if speed < MIN_SPEED then
		hideLine()
		return
	end

	local baseFilter = { visualsFolder }
	local ballRadius = getBallRadius(trackPart)

	-- Ground check starts just below the ball's bottom surface
	local groundRay = raycastExcludingBall(
		pos - Vector3.new(0, ballRadius * 0.5, 0),
		Vector3.new(0, -GROUND_CHECK_DIST, 0),
		football,
		baseFilter
	)
	local isRolling = groundRay ~= nil and math.abs(vel.Y) < 4

	local gravity = isRolling
		and Vector3.zero
		or Vector3.new(0, -Workspace.Gravity * GRAVITY_SCALE, 0)

	-- Start the first segment slightly ahead of the ball so it doesn't poke out the back
	local velDir = vel.Unit
	local startOffset = velDir * math.min(ballRadius + BALL_RADIUS_PADDING, speed * TIME_STEP * 0.5)

	local currentPos = isRolling
		and Vector3.new(pos.X, groundRay.Position.Y + GROUND_LIFT, pos.Z) + Vector3.new(startOffset.X, 0, startOffset.Z)
		or pos + startOffset

	local currentVel = isRolling
		and Vector3.new(vel.X, 0, vel.Z)
		or vel

	local dragFactor = DRAG_PER_SECOND > 0 and math.exp(-DRAG_PER_SECOND * TIME_STEP) or 1
	local hitSurface = false

	for i = 1, SEGMENTS do
		local segment = segments[i]

		if hitSurface then
			segment.Transparency = 1
			continue
		end

		local magnusAccel = angVel:Cross(currentVel) * MAGNUS_STRENGTH
		if isRolling then
			magnusAccel = Vector3.new(magnusAccel.X, 0, magnusAccel.Z)
		end

		local totalAccel = gravity + magnusAccel
		local nextVel = (currentVel + totalAccel * TIME_STEP) * dragFactor
		local candidatePos = currentPos + currentVel * TIME_STEP + 0.5 * totalAccel * (TIME_STEP ^ 2)

		local rawDelta = candidatePos - currentPos
		local rayResult = raycastExcludingBall(currentPos, rawDelta, football, baseFilter)

		local nextPos = candidatePos
		if rayResult then
			nextPos = rayResult.Position + rayResult.Normal * WALL_CLEARANCE
			hitSurface = true
		elseif isRolling then
			local stepGround = raycastExcludingBall(
				candidatePos + Vector3.new(0, 2, 0),
				Vector3.new(0, -5, 0),
				football,
				baseFilter
			)
			if stepGround then
				local liftedPos = Vector3.new(candidatePos.X, stepGround.Position.Y + GROUND_LIFT, candidatePos.Z)
				local liftRay = raycastExcludingBall(currentPos, liftedPos - currentPos, football, baseFilter)
				if liftRay then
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
			segment.Transparency = 0.05 + (i / SEGMENTS) * 0.55
		else
			segment.Transparency = 1
		end

		currentPos = nextPos
		currentVel = nextVel
	end
end)
