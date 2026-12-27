local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local plr = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.SCP096Cleanup then
	pcall(env.SCP096Cleanup)
end

_G.SCP096Stop = false
_G.SCP096Volume = _G.SCP096Volume or 0.9

local RENDER_NAME = "SCP096_Render"

local V = Vector3.new
local C = CFrame.new

local function degCF(x, y, z, rx, ry, rz)
	return C(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

local function cylCF(axis, x, y, z, rx, ry, rz)
	local r = CFrame.identity
	if axis == "Y" then
		r = CFrame.Angles(0, 0, math.rad(90))
	elseif axis == "Z" then
		r = CFrame.Angles(0, math.rad(90), 0)
	end
	return degCF(x, y, z, rx, ry, rz) * r
end

local COLORS = {
	skin = Color3.fromRGB(232, 228, 220),
	skinDark = Color3.fromRGB(210, 205, 195),
	nail = Color3.fromRGB(40, 38, 36),
	eye = Color3.fromRGB(20, 18, 16),
	mouth = Color3.fromRGB(50, 30, 30),
	bone = Color3.fromRGB(245, 240, 230),
}

local BONE_ORDER = {
	"Pelvis", "Torso", "Head",
	"ThighL", "ShinL", "FootL",
	"ThighR", "ShinR", "FootR",
	"UpperArmL", "ForearmL", "HandL",
	"UpperArmR", "ForearmR", "HandR",
}

local ARM_UPPER = 2.35
local ARM_FORE = 2.45
local LEG_THIGH = 1.85
local LEG_SHIN = 1.80

local function M(name, shape, cf, sz, role)
	return {
		name = name,
		shape = shape or "Normal",
		cf = cf,
		sz = sz,
		role = role or "skin"
	}
end

local MODEL_SPEC = {
	Pelvis = {
		M("Hip", "Normal", degCF(0, 0.05, 0), V(0.55, 0.28, 0.38), "skin"),
		M("PelvisCore", "Normal", degCF(0, -0.12, 0), V(0.48, 0.22, 0.32), "skinDark"),
	},
	Torso = {
		M("Waist", "Normal", degCF(0, 0.35, 0), V(0.58, 0.55, 0.36), "skin"),
		M("RibCage", "Normal", degCF(0, 1.05, 0), V(0.72, 0.95, 0.42), "skin"),
		M("ChestHollow", "Normal", degCF(0, 1.15, -0.18), V(0.55, 0.70, 0.12), "skinDark"),
		M("Spine", "Cylinder", cylCF("Y", 0, 0.85, 0.12), V(1.6, 0.12, 0.12), "bone"),
		M("Collar", "Normal", degCF(0, 1.55, 0), V(0.78, 0.18, 0.40), "skin"),
		M("ShoulderL", "Ball", degCF(-0.48, 1.48, 0), V(0.42, 0.42, 0.42), "skin"),
		M("ShoulderR", "Ball", degCF(0.48, 1.48, 0), V(0.42, 0.42, 0.42), "skin"),
	},
	Head = {
		M("Neck", "Cylinder", cylCF("Y", 0, 0.18, 0), V(0.42, 0.22, 0.22), "skin"),
		M("Skull", "Ball", degCF(0, 0.55, 0), V(0.72, 0.85, 0.78), "skin"),
		M("Jaw", "Wedge", degCF(0, 0.22, -0.22, 0, 0, 180), V(0.42, 0.28, 0.32), "skinDark"),
		M("EyeL", "Ball", degCF(-0.16, 0.58, -0.32), V(0.14, 0.12, 0.08), "eye"),
		M("EyeR", "Ball", degCF(0.16, 0.58, -0.32), V(0.14, 0.12, 0.08), "eye"),
		M("Mouth", "Normal", degCF(0, 0.32, -0.34), V(0.28, 0.08, 0.06), "mouth"),
		M("Teeth", "Normal", degCF(0, 0.34, -0.36), V(0.24, 0.04, 0.04), "bone"),
	},
	ThighL = {
		M("ThighL", "Cylinder", cylCF("Z", 0, 0, -LEG_THIGH * 0.5), V(LEG_THIGH, 0.32, 0.32), "skin"),
		M("KneeL", "Ball", degCF(0, 0, -LEG_THIGH), V(0.34, 0.34, 0.34), "skin"),
	},
	ShinL = {
		M("ShinL", "Cylinder", cylCF("Z", 0, 0, -LEG_SHIN * 0.5), V(LEG_SHIN, 0.26, 0.26), "skin"),
	},
	FootL = {
		M("FootL", "Normal", degCF(0, -0.12, -0.18), V(0.28, 0.14, 0.55), "skinDark"),
		M("ToeL", "Wedge", degCF(0, -0.12, -0.48), V(0.26, 0.12, 0.18), "skin"),
	},
	ThighR = {
		M("ThighR", "Cylinder", cylCF("Z", 0, 0, -LEG_THIGH * 0.5), V(LEG_THIGH, 0.32, 0.32), "skin"),
		M("KneeR", "Ball", degCF(0, 0, -LEG_THIGH), V(0.34, 0.34, 0.34), "skin"),
	},
	ShinR = {
		M("ShinR", "Cylinder", cylCF("Z", 0, 0, -LEG_SHIN * 0.5), V(LEG_SHIN, 0.26, 0.26), "skin"),
	},
	FootR = {
		M("FootR", "Normal", degCF(0, -0.12, -0.18), V(0.28, 0.14, 0.55), "skinDark"),
		M("ToeR", "Wedge", degCF(0, -0.12, -0.48), V(0.26, 0.12, 0.18), "skin"),
	},
	UpperArmL = {
		M("UpperArmL", "Cylinder", cylCF("Z", 0, 0, -ARM_UPPER * 0.5), V(ARM_UPPER, 0.22, 0.22), "skin"),
		M("ElbowL", "Ball", degCF(0, 0, -ARM_UPPER), V(0.26, 0.26, 0.26), "skin"),
	},
	ForearmL = {
		M("ForearmL", "Cylinder", cylCF("Z", 0, 0, -ARM_FORE * 0.5), V(ARM_FORE, 0.18, 0.18), "skin"),
	},
	HandL = {
		M("PalmL", "Normal", degCF(0, 0, -0.12), V(0.22, 0.08, 0.28), "skin"),
		M("FingerL1", "Cylinder", cylCF("Z", -0.07, 0, -0.32), V(0.32, 0.05, 0.05), "skin"),
		M("FingerL2", "Cylinder", cylCF("Z", 0, 0, -0.34), V(0.34, 0.05, 0.05), "skin"),
		M("FingerL3", "Cylinder", cylCF("Z", 0.07, 0, -0.32), V(0.30, 0.05, 0.05), "skin"),
		M("ThumbL", "Cylinder", cylCF("Z", 0.12, 0.02, -0.14, 0, -35), V(0.22, 0.055, 0.055), "skin"),
		M("NailL", "Normal", degCF(0, 0.03, -0.42), V(0.18, 0.03, 0.08), "nail"),
	},
	UpperArmR = {
		M("UpperArmR", "Cylinder", cylCF("Z", 0, 0, -ARM_UPPER * 0.5), V(ARM_UPPER, 0.22, 0.22), "skin"),
		M("ElbowR", "Ball", degCF(0, 0, -ARM_UPPER), V(0.26, 0.26, 0.26), "skin"),
	},
	ForearmR = {
		M("ForearmR", "Cylinder", cylCF("Z", 0, 0, -ARM_FORE * 0.5), V(ARM_FORE, 0.18, 0.18), "skin"),
	},
	HandR = {
		M("PalmR", "Normal", degCF(0, 0, -0.12), V(0.22, 0.08, 0.28), "skin"),
		M("FingerR1", "Cylinder", cylCF("Z", 0.07, 0, -0.32), V(0.32, 0.05, 0.05), "skin"),
		M("FingerR2", "Cylinder", cylCF("Z", 0, 0, -0.34), V(0.34, 0.05, 0.05), "skin"),
		M("FingerR3", "Cylinder", cylCF("Z", -0.07, 0, -0.32), V(0.30, 0.05, 0.05), "skin"),
		M("ThumbR", "Cylinder", cylCF("Z", -0.12, 0.02, -0.14, 0, 35), V(0.22, 0.055, 0.055), "skin"),
		M("NailR", "Normal", degCF(0, 0.03, -0.42), V(0.18, 0.03, 0.08), "nail"),
	},
}

local BLUEPRINT = {}
for _, boneName in ipairs(BONE_ORDER) do
	local list = MODEL_SPEC[boneName]
	if list then
		for _, spec in ipairs(list) do
			spec.bone = boneName
			BLUEPRINT[#BLUEPRINT + 1] = spec
		end
	end
end
local TOTAL = #BLUEPRINT

local CFG = {
	walkSpeed = 14,
	runSpeed = 48,
	attackRange = 14,
	attackCooldown = 0.95,
	attackAnimTime = 0.55,
	batchSize = 32,
	sendTick = 0.032,
}

local STATE = {
	alive = true,
	epoch = 0,
	blocks = {},
	unsupportedShapes = {},
	inFlightBatches = 0,
	lastSendAt = 0,
	cachedTool = nil,
	cachedEndpoint = nil,
	mustEquipTool = false,
	checkedBackpack = false,
	lastEquipTry = 0,
	connections = {},
}

local CTRL = {
	sitting = false,
	crying = false,
	running = false,
	attackCD = 0,
	attackAnim = 0,
	shakeT = 0,
	sitAlpha = 0,
	cryAlpha = 0,
	gaitPhase = 0,
	gaitAmp = 0,
	moveSpeed = 0,
	lastPos = nil,
	savedWalkSpeed = nil,
	savedJumpPower = nil,
	savedAutoRotate = nil,
	rayParams = nil,
	rayDirty = true,
	breathT = 0,
}

local function getChar()
	return plr.Character
end

local function getCharParts(c)
	if not c then return nil end
	local hrp = c:FindFirstChild("HumanoidRootPart")
	local hum = c:FindFirstChildOfClass("Humanoid")
	local head = c:FindFirstChild("Head")
	local realParts = {}
	for _, inst in ipairs(c:GetDescendants()) do
		if inst:IsA("BasePart") and inst \~= hrp and inst.Name \~= "SCP096" and not inst:FindFirstAncestorOfClass("Tool") then
			realParts[#realParts + 1] = inst
		end
	end
	return { hrp = hrp, hum = hum, head = head, realParts = realParts }
end

local function getF3XTool()
	if STATE.cachedTool and STATE.cachedTool.Parent then
		return STATE.cachedTool
	end
	local c = getChar()
	local bp = plr:FindFirstChild("Backpack")
	local t = nil
	if c then
		t = c:FindFirstChild("Building Tools")
	end
	if not t and bp then
		t = bp:FindFirstChild("Building Tools")
	end
	STATE.cachedTool = t
	STATE.cachedEndpoint = nil
	return t
end

local function getF3XEndpoint(allowEquip)
	local t = getF3XTool()
	if not t then return nil end
	local c = getChar()
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if allowEquip and STATE.mustEquipTool and c and hum and t.Parent \~= c then
		local now = os.clock()
		if now - STATE.lastEquipTry >= 0.4 then
			STATE.lastEquipTry = now
			pcall(function()
				hum:EquipTool(t)
			end)
		end
	end
	local handle = t:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		handle.LocalTransparencyModifier = 1
	end
	if STATE.cachedEndpoint and STATE.cachedEndpoint.Parent then
		return STATE.cachedEndpoint
	end
	local api = t:FindFirstChild("SyncAPI")
	local ep = api and api:FindFirstChild("ServerEndpoint")
	STATE.cachedEndpoint = ep
	return ep
end

local function resolveColor(role)
	return COLORS[role] or COLORS.skin
end

local function resolveMaterial(role)
	if role == "eye" or role == "mouth" then
		return Enum.Material.SmoothPlastic
	end
	if role == "nail" then
		return Enum.Material.Metal
	end
	return Enum.Material.SmoothPlastic
end

local function makeBlockRecord(idx, p, bp)
	return {
		id = idx,
		part = p,
		bone = bp.bone,
		name = bp.name,
		shape = bp.shape,
		role = bp.role,
		localCF = bp.cf,
		localSize = bp.sz,
		serverCF = p.CFrame,
		targetCF = p.CFrame,
		inTransit = false,
	}
end

local function createPartWithShape(ep, shape, cf)
	local targetShape = STATE.unsupportedShapes[shape] and "Normal" or shape
	local ok, p = pcall(function()
		return ep:InvokeServer("CreatePart", targetShape, cf, workspace)
	end)
	if ok and typeof(p) == "Instance" and p:IsA("BasePart") then
		return p, targetShape
	end
	if targetShape \~= "Normal" then
		STATE.unsupportedShapes[shape] = true
		local ok2, p2 = pcall(function()
			return ep:InvokeServer("CreatePart", "Normal", cf, workspace)
		end)
		if ok2 and typeof(p2) == "Instance" and p2:IsA("BasePart") then
			return p2, "Normal"
		end
	end
	return nil, nil
end

local function buildOrScan()
	local c = getChar()
	if not c then
		warn("[SCP096] No character")
		return false
	end
	local hrp = c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart", 4)
	if not hrp then
		warn("[SCP096] No HumanoidRootPart")
		return false
	end
	local tool = getF3XTool()
	if not tool then
		warn("[SCP096] Building Tools (F3X) not found in Backpack or Character")
		return false
	end
	local ep = getF3XEndpoint(false)
	if not ep then
		warn("[SCP096] SyncAPI.ServerEndpoint missing")
		return false
	end

	local byIdx = {}
	local freeByShape = {}
	for _, p in ipairs(workspace:GetChildren()) do
		if p.Name == "SCP096" and p:IsA("BasePart") then
			local idx = p:GetAttribute("SCP096Idx")
			local sh = p:GetAttribute("SCP096Shape") or "Normal"
			if typeof(idx) == "number" and BLUEPRINT[idx] and BLUEPRINT[idx].shape == sh and not byIdx[idx] then
				byIdx[idx] = p
			else
				freeByShape[sh] = freeByShape[sh] or {}
				table.insert(freeByShape[sh], p)
			end
		end
	end

	if not STATE.checkedBackpack then
		STATE.checkedBackpack = true
		if tool.Parent \~= c then
			local probeOk = false
			local existing = nil
			for _, p in pairs(byIdx) do
				existing = p
				break
			end
			if not existing then
				for _, list in pairs(freeByShape) do
					if list[1] then
						existing = list[1]
						break
					end
				end
			end
			if existing then
				local ok, res = pcall(function()
					return ep:InvokeServer("SyncColor", {{Part = existing, Color = existing.Color}})
				end)
				if ok and res \~= false then
					probeOk = true
				end
			else
				local ok, p = pcall(function()
					return ep:InvokeServer("CreatePart", "Normal", hrp.CFrame * C(0, 8, -8), workspace)
				end)
				if ok and typeof(p) == "Instance" and p:IsA("BasePart") then
					probeOk = true
					p.Name = "SCP096"
					p:SetAttribute("SCP096Shape", "Normal")
					freeByShape["Normal"] = freeByShape["Normal"] or {}
					table.insert(freeByShape["Normal"], p)
				end
			end
			if not probeOk then
				STATE.mustEquipTool = true
				local hum = c:FindFirstChildOfClass("Humanoid")
				if hum then
					pcall(function()
						hum:EquipTool(tool)
					end)
					local t0 = os.clock()
					while tool.Parent \~= c and os.clock() - t0 < 2 do
						task.wait()
					end
				end
			end
		end
		ep = getF3XEndpoint(true)
	end

	STATE.blocks = {}
	local missing = {}
	for i = 1, TOTAL do
		local bp = BLUEPRINT[i]
		local pool = freeByShape[bp.shape]
		local p = byIdx[i]
		if not p and pool then
			p = table.remove(pool)
		end
		if p then
			p:SetAttribute("SCP096Idx", i)
			p:SetAttribute("SCP096Shape", bp.shape)
			STATE.blocks[i] = makeBlockRecord(i, p, bp)
		else
			missing[#missing + 1] = i
		end
	end

	for _, idx in ipairs(missing) do
		local bp = BLUEPRINT[idx]
		local p, usedShape = createPartWithShape(ep, bp.shape, hrp.CFrame * C(0, 10, -10))
		if p then
			p.Name = "SCP096"
			p:SetAttribute("SCP096Idx", idx)
			p:SetAttribute("SCP096Shape", usedShape or bp.shape)
			STATE.blocks[idx] = makeBlockRecord(idx, p, bp)
		end
	end

	local colorItems = {}
	local matItems = {}
	local colItems = {}
	local anchorItems = {}
	for i = 1, TOTAL do
		local b = STATE.blocks[i]
		if b and b.part and b.part.Parent then
			local col = resolveColor(b.role)
			local mat = resolveMaterial(b.role)
			b.part.Color = col
			b.part.Material = mat
			b.part.Transparency = 0
			b.part.CanCollide = false
			b.part.Anchored = true
			colorItems[#colorItems + 1] = {Part = b.part, Color = col}
			matItems[#matItems + 1] = {Part = b.part, Material = mat, Transparency = 0}
			colItems[#colItems + 1] = {Part = b.part, CanCollide = false}
			anchorItems[#anchorItems + 1] = {Part = b.part, Anchored = true}
		end
	end

	if #colorItems > 0 then
		task.spawn(function()
			pcall(function()
				ep:InvokeServer("SyncColor", colorItems)
			end)
		end)
	end
	if #matItems > 0 then
		task.spawn(function()
			pcall(function()
				ep:InvokeServer("SyncMaterial", matItems)
			end)
		end)
	end
	if #colItems > 0 then
		task.spawn(function()
			pcall(function()
				ep:InvokeServer("SyncCollision", colItems)
			end)
		end)
	end
	if #anchorItems > 0 then
		task.spawn(function()
			pcall(function()
				ep:InvokeServer("SyncAnchor", anchorItems)
			end)
		end)
	end

	for start = 1, TOTAL, CFG.batchSize do
		local lot = {}
		for k = start, math.min(start + CFG.batchSize - 1, TOTAL) do
			local b = STATE.blocks[k]
			if b and b.part then
				lot[#lot + 1] = {Part = b.part, Size = b.localSize, CFrame = b.part.CFrame}
			end
		end
		if #lot > 0 then
			pcall(function()
				ep:InvokeServer("SyncResize", lot)
			end)
		end
	end

	CTRL.rayDirty = true
	CTRL.lastPos = hrp.Position
	print("[SCP096] Morph ready - " .. TOTAL .. " parts")
	return true
end

local function hideRealBody(parts, hide)
	if not parts then return end
	for _, p in ipairs(parts.realParts) do
		if p and p.Parent then
			p.LocalTransparencyModifier = hide and 1 or 0
		end
	end
	if parts.head then
		for _, d in ipairs(parts.head:GetDescendants()) do
			if d:IsA("Decal") or d:IsA("Texture") then
				d.Transparency = hide and 1 or 0
			end
		end
	end
end

local function refreshRayParams()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = false
	params.IgnoreWater = true
	local ignore = {}
	local c = getChar()
	if c then
		ignore[#ignore + 1] = c
	end
	for i = 1, TOTAL do
		local b = STATE.blocks[i]
		if b and b.part then
			ignore[#ignore + 1] = b.part
		end
	end
	params.FilterDescendantsInstances = ignore
	CTRL.rayParams = params
	CTRL.rayDirty = false
end

local function evaluateRig(dt, cam, parts)
	local hrp = parts.hrp
	local rootCF = hrp.CFrame

	local sitA = CTRL.sitAlpha
	local cryA = CTRL.cryAlpha
	local atkA = 0
	if CFG.attackAnimTime > 0 then
		atkA = math.clamp(CTRL.attackAnim / CFG.attackAnimTime, 0, 1)
	end
	local atkCurve = math.sin(atkA * math.pi)

	local shake = 0
	local shake2 = 0
	if cryA > 0.05 then
		shake = (math.sin(CTRL.shakeT * 24) * 0.10 + math.sin(CTRL.shakeT * 39) * 0.05) * cryA
		shake2 = math.sin(CTRL.shakeT * 31) * 0.07 * cryA
	end

	local breath = math.sin(CTRL.breathT * 1.7) * 0.028
	local gait = CTRL.gaitPhase
	local amp = CTRL.gaitAmp

	local legSwing = math.sin(gait) * amp
	local legSwing2 = math.sin(gait + math.pi) * amp
	local armSwing = math.sin(gait + math.pi) * amp * 0.60
	local armSwing2 = math.sin(gait) * amp * 0.60
	local kneeBend = math.max(0, -math.sin(gait)) * amp * 0.75
	local kneeBend2 = math.max(0, -math.sin(gait + math.pi)) * amp * 0.75
	local bodyBob = math.abs(math.sin(gait)) * amp * 0.06

	local pelvisY = 1.08 + sitA * -0.95 + breath * 0.35 - bodyBob
	local torsoLean = sitA * 0.40 + cryA * 0.16 + atkCurve * -0.28
	local headPitch = sitA * 0.65 + cryA * 0.32 + shake * 0.5 + atkCurve * -0.18

	local boneCFs = {}

	boneCFs.Pelvis = rootCF * C(0, pelvisY, 0) * CFrame.Angles(sitA * 0.45 + atkCurve * 0.15, 0, shake2 * 0.35)
	boneCFs.Torso = boneCFs.Pelvis * C(0, 0.15, 0) * CFrame.Angles(-torsoLean + breath, shake2 * 0.45, 0)
	boneCFs.Head = boneCFs.Torso * C(0, 1.72, 0) * CFrame.Angles(headPitch, shake * 0.75, shake2 * 0.6)

	if sitA > 0.12 then
		local legSpread = sitA * 0.60
		boneCFs.ThighL = boneCFs.Pelvis * C(-0.22, -0.1, 0) * CFrame.Angles(sitA * 1.48, 0, legSpread)
		boneCFs.ShinL = boneCFs.ThighL * C(0, 0, -LEG_THIGH) * CFrame.Angles(sitA * -1.70, 0, 0)
		boneCFs.FootL = boneCFs.ShinL * C(0, 0, -LEG_SHIN) * CFrame.Angles(sitA * 0.48, 0, 0)
		boneCFs.ThighR = boneCFs.Pelvis * C(0.22, -0.1, 0) * CFrame.Angles(sitA * 1.48, 0, -legSpread)
		boneCFs.ShinR = boneCFs.ThighR * C(0, 0, -LEG_THIGH) * CFrame.Angles(sitA * -1.70, 0, 0)
		boneCFs.FootR = boneCFs.ShinR * C(0, 0, -LEG_SHIN) * CFrame.Angles(sitA * 0.48, 0, 0)
	else
		boneCFs.ThighL = boneCFs.Pelvis * C(-0.20, -0.08, 0) * CFrame.Angles(legSwing * 0.90 + atkCurve * 0.40, 0, 0.05)
		boneCFs.ShinL = boneCFs.ThighL * C(0, 0, -LEG_THIGH) * CFrame.Angles(-kneeBend * 1.15 - math.max(0, legSwing) * 0.28, 0, 0)
		boneCFs.FootL = boneCFs.ShinL * C(0, 0, -LEG_SHIN) * CFrame.Angles(math.max(0, -legSwing) * 0.38, 0, 0)
		boneCFs.ThighR = boneCFs.Pelvis * C(0.20, -0.08, 0) * CFrame.Angles(legSwing2 * 0.90 + atkCurve * 0.40, 0, -0.05)
		boneCFs.ShinR = boneCFs.ThighR * C(0, 0, -LEG_THIGH) * CFrame.Angles(-kneeBend2 * 1.15 - math.max(0, legSwing2) * 0.28, 0, 0)
		boneCFs.FootR = boneCFs.ShinR * C(0, 0, -LEG_SHIN) * CFrame.Angles(math.max(0, -legSwing2) * 0.38, 0, 0)
	end

	if atkA > 0.04 then
		local reach = atkCurve * 1.7
		boneCFs.UpperArmL = boneCFs.Torso * C(-0.48, 1.45, 0) * CFrame.Angles(-1.15 - reach * 0.45, 0.35, -0.65 - reach * 0.35)
		boneCFs.ForearmL = boneCFs.UpperArmL * C(0, 0, -ARM_UPPER) * CFrame.Angles(-0.45 - reach * 0.55, 0, -0.25)
		boneCFs.HandL = boneCFs.ForearmL * C(0, 0, -ARM_FORE) * CFrame.Angles(0.35, 0.55, -0.45)
		boneCFs.UpperArmR = boneCFs.Torso * C(0.48, 1.45, 0) * CFrame.Angles(-1.15 - reach * 0.45, -0.35, 0.65 + reach * 0.35)
		boneCFs.ForearmR = boneCFs.UpperArmR * C(0, 0, -ARM_UPPER) * CFrame.Angles(-0.45 - reach * 0.55, 0, 0.25)
		boneCFs.HandR = boneCFs.ForearmR * C(0, 0, -ARM_FORE) * CFrame.Angles(0.35, -0.55, 0.45)
	elseif cryA > 0.25 or sitA > 0.35 then
		local cover = math.max(cryA, sitA)
		boneCFs.HandL = boneCFs.Head * C(-0.25, 0.10 + shake * 0.15, -0.40) * CFrame.Angles(0.75 + shake * 0.4, 0.90, -1.05)
		boneCFs.HandR = boneCFs.Head * C(0.25, 0.10 + shake * 0.15, -0.40) * CFrame.Angles(0.75 + shake * 0.4, -0.90, 1.05)
		boneCFs.ForearmL = boneCFs.HandL * C(0, 0, 0.60) * CFrame.Angles(0.50, 0, 0.40)
		boneCFs.ForearmR = boneCFs.HandR * C(0, 0, 0.60) * CFrame.Angles(0.50, 0, -0.40)
		boneCFs.UpperArmL = boneCFs.ForearmL * C(0, 0, 0.98) * CFrame.Angles(0.40, 0, 0.30)
		boneCFs.UpperArmR = boneCFs.ForearmR * C(0, 0, 0.98) * CFrame.Angles(0.40, 0, -0.30)
	else
		boneCFs.UpperArmL = boneCFs.Torso * C(-0.48, 1.45, 0) * CFrame.Angles(-0.28 + armSwing * 0.75, 0, -0.20 + armSwing * 0.18)
		boneCFs.ForearmL = boneCFs.UpperArmL * C(0, 0, -ARM_UPPER) * CFrame.Angles(-0.38 - math.max(0, armSwing) * 0.45, 0, -0.12)
		boneCFs.HandL = boneCFs.ForearmL * C(0, 0, -ARM_FORE) * CFrame.Angles(0.18, 0.22, -0.18)
		boneCFs.UpperArmR = boneCFs.Torso * C(0.48, 1.45, 0) * CFrame.Angles(-0.28 + armSwing2 * 0.75, 0, 0.20 + armSwing2 * 0.18)
		boneCFs.ForearmR = boneCFs.UpperArmR * C(0, 0, -ARM_UPPER) * CFrame.Angles(-0.38 - math.max(0, armSwing2) * 0.45, 0, 0.12)
		boneCFs.HandR = boneCFs.ForearmR * C(0, 0, -ARM_FORE) * CFrame.Angles(0.18, -0.22, 0.18)
	end

	return boneCFs
end

local function applyLocalVisuals(boneCFs)
	for i = 1, TOTAL do
		local b = STATE.blocks[i]
		if b and b.part and b.part.Parent and boneCFs[b.bone] then
			local cf = boneCFs[b.bone] * b.localCF
			b.targetCF = cf
			b.part.CFrame = cf
			b.part.Size = b.localSize
		end
	end
end

local function stepCustomMovement(dt, parts)
	local hum = parts.hum
	local hrp = parts.hrp
	if not hum or not hrp then return end

	if CTRL.savedWalkSpeed == nil then
		CTRL.savedWalkSpeed = hum.WalkSpeed
		CTRL.savedJumpPower = hum.JumpPower
		CTRL.savedAutoRotate = hum.AutoRotate
	end

	local pos = hrp.Position
	if CTRL.lastPos then
		local delta = (pos - CTRL.lastPos) * V(1, 0, 1)
		CTRL.moveSpeed = delta.Magnitude / math.max(dt, 0.001)
	end
	CTRL.lastPos = pos

	if CTRL.sitting then
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum.AutoRotate = false
		CTRL.gaitAmp = 0
		return
	end

	hum.AutoRotate = true
	local targetSpeed = CTRL.running and CFG.runSpeed or CFG.walkSpeed
	hum.WalkSpeed = targetSpeed
	hum.JumpPower = CTRL.savedJumpPower or 50

	local base = CTRL.running and CFG.runSpeed or CFG.walkSpeed
	local speedNorm = math.clamp(CTRL.moveSpeed / math.max(base, 1), 0, 1.5)
	local targetAmp = speedNorm * (CTRL.running and 1.20 or 0.80)
	CTRL.gaitAmp = CTRL.gaitAmp + (targetAmp - CTRL.gaitAmp) * (1 - math.exp(-11 * dt))

	if CTRL.gaitAmp > 0.04 then
		local rate = (CTRL.running and 10.0 or 6.5) * (0.65 + speedNorm * 0.55)
		CTRL.gaitPhase = CTRL.gaitPhase + dt * rate
	end
end

local function performAttack()
	if CTRL.attackCD > 0 or CTRL.sitting then return end
	CTRL.attackCD = CFG.attackCooldown
	CTRL.attackAnim = CFG.attackAnimTime

	local cam = workspace.CurrentCamera
	local parts = getCharParts(getChar())
	if not cam or not parts or not parts.hrp then return end

	if CTRL.rayDirty or not CTRL.rayParams then
		refreshRayParams()
	end

	local origin = parts.hrp.Position + V(0, 2.9, 0)
	local dir = cam.CFrame.LookVector * CFG.attackRange
	local hit = workspace:Raycast(origin, dir, CTRL.rayParams)

	local targetModel = nil
	local targetHum = nil

	if hit and hit.Instance then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if hum and model \~= getChar() and hum.Health > 0 then
			targetModel = model
			targetHum = hum
		end
	end

	if not targetModel then
		for _, p in ipairs(Players:GetPlayers()) do
			if p \~= plr and p.Character then
				local hum = p.Character:FindFirstChildOfClass("Humanoid")
				local thrp = p.Character:FindFirstChild("HumanoidRootPart")
				if hum and hum.Health > 0 and thrp then
					local dist = (thrp.Position - parts.hrp.Position).Magnitude
					if dist <= CFG.attackRange then
						targetModel = p.Character
						targetHum = hum
						break
					end
				end
			end
		end
	end

	if targetModel and targetHum then
		local ep = getF3XEndpoint(true)
		if ep then
			local toRemove = {}
			for _, inst in ipairs(targetModel:GetDescendants()) do
				if inst:IsA("BasePart") then
					toRemove[#toRemove + 1] = inst
				end
			end
			if #toRemove > 0 then
				task.spawn(function()
					pcall(function()
						ep:InvokeServer("Remove", toRemove)
					end)
				end)
			end
		end
		pcall(function()
			targetHum.Health = 0
		end)
	end
end

local function toggleSit()
	CTRL.sitting = not CTRL.sitting
	if CTRL.sitting then
		CTRL.crying = true
		CTRL.running = false
	else
		CTRL.crying = false
	end
end

local function toggleCry()
	if CTRL.sitting then return end
	CTRL.crying = not CTRL.crying
end

local function toggleRun()
	if CTRL.sitting then return end
	CTRL.running = not CTRL.running
end

local function initSounds()
	local old = SoundService:FindFirstChild("SCP096_SFX")
	if old then
		pcall(function()
			old:Destroy()
		end)
	end
	local f = Instance.new("Folder")
	f.Name = "SCP096_SFX"
	f.Parent = SoundService
end

local MOBILE_GUI = nil

local function buildMobileUI()
	if MOBILE_GUI and MOBILE_GUI.Parent then
		MOBILE_GUI:Destroy()
	end
	if not (UIS.TouchEnabled or _G.SCP096Mobile) then
		return
	end
	local pg = plr:FindFirstChildOfClass("PlayerGui")
	if not pg then return end

	local sg = Instance.new("ScreenGui")
	sg.Name = "SCP096_Mobile"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.Parent = pg
	MOBILE_GUI = sg

	local function btn(text, pos, size, col, fn)
		local b = Instance.new("TextButton")
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 15
		b.TextColor3 = Color3.fromRGB(240, 240, 240)
		b.BackgroundColor3 = col
		b.BackgroundTransparency = 0.25
		b.Position = pos
		b.Size = size
		b.Parent = sg
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = b
		b.MouseButton1Click:Connect(fn)
		return b
	end

	btn("SIT", UDim2.new(1, -100, 1, -280), UDim2.new(0, 80, 0, 50), Color3.fromRGB(60, 50, 40), toggleSit)
	btn("CRY", UDim2.new(1, -100, 1, -220), UDim2.new(0, 80, 0, 50), Color3.fromRGB(80, 40, 40), toggleCry)
	btn("RUN", UDim2.new(1, -100, 1, -160), UDim2.new(0, 80, 0, 50), Color3.fromRGB(40, 60, 40), toggleRun)
	btn("ATK", UDim2.new(1, -110, 1, -100), UDim2.new(0, 90, 0, 70), Color3.fromRGB(140, 30, 30), performAttack)
end

local function cleanup()
	if not STATE.alive then return end
	STATE.alive = false
	STATE.epoch = STATE.epoch + 1
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	for _, conn in ipairs(STATE.connections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	STATE.connections = {}
	if MOBILE_GUI and MOBILE_GUI.Parent then
		pcall(function()
			MOBILE_GUI:Destroy()
		end)
	end
	MOBILE_GUI = nil
	local parts = getCharParts(getChar())
	if parts and parts.hum then
		if CTRL.savedWalkSpeed then
			parts.hum.WalkSpeed = CTRL.savedWalkSpeed
		end
		if CTRL.savedJumpPower then
			parts.hum.JumpPower = CTRL.savedJumpPower
		end
		if CTRL.savedAutoRotate \~= nil then
			parts.hum.AutoRotate = CTRL.savedAutoRotate
		end
	end
	hideRealBody(parts, false)
end

env.SCP096Cleanup = cleanup

initSounds()
buildMobileUI()

local okScan = pcall(buildOrScan)
if not okScan then
	warn("[SCP096] Build failed - make sure Building Tools is in your backpack")
end

STATE.connections[#STATE.connections + 1] = UIS.InputBegan:Connect(function(inp, gp)
	if gp or UIS:GetFocusedTextBox() then return end
	local kc = inp.KeyCode
	if kc == Enum.KeyCode.F6 then
		_G.SCP096Stop = true
		cleanup()
	elseif kc == Enum.KeyCode.One or kc == Enum.KeyCode.Z then
		toggleSit()
	elseif kc == Enum.KeyCode.Two or kc == Enum.KeyCode.X then
		toggleCry()
	elseif kc == Enum.KeyCode.Three or kc == Enum.KeyCode.C then
		toggleRun()
	elseif kc == Enum.KeyCode.Four or kc == Enum.KeyCode.V or kc == Enum.KeyCode.F then
		performAttack()
	elseif kc == Enum.KeyCode.B then
		task.spawn(function()
			pcall(buildOrScan)
		end)
	end
end)

STATE.connections[#STATE.connections + 1] = plr.CharacterAdded:Connect(function()
	CTRL.rayDirty = true
	task.delay(0.8, function()
		if STATE.alive then
			pcall(buildOrScan)
		end
	end)
end)

RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not STATE.alive or _G.SCP096Stop then
		cleanup()
		return
	end
	dt = math.min(dt, 0.05)

	local cam = workspace.CurrentCamera
	local parts = getCharParts(getChar())
	if not cam or not parts or not parts.hrp or not parts.hum then
		return
	end

	if CTRL.attackCD > 0 then
		CTRL.attackCD = math.max(0, CTRL.attackCD - dt)
	end
	if CTRL.attackAnim > 0 then
		CTRL.attackAnim = math.max(0, CTRL.attackAnim - dt)
	end
	if CTRL.crying then
		CTRL.shakeT = CTRL.shakeT + dt
	end
	CTRL.breathT = CTRL.breathT + dt

	CTRL.sitAlpha = CTRL.sitAlpha + ((CTRL.sitting and 1 or 0) - CTRL.sitAlpha) * (1 - math.exp(-10 * dt))
	CTRL.cryAlpha = CTRL.cryAlpha + ((CTRL.crying and 1 or 0) - CTRL.cryAlpha) * (1 - math.exp(-8 * dt))

	stepCustomMovement(dt, parts)
	local boneCFs = evaluateRig(dt, cam, parts)
	applyLocalVisuals(boneCFs)
	hideRealBody(parts, true)

	local ep = getF3XEndpoint(true)
	if ep and STATE.inFlightBatches < 3 and (os.clock() - STATE.lastSendAt) >= CFG.sendTick then
		local moveItems = {}
		for i = 1, TOTAL do
			local b = STATE.blocks[i]
			if b and b.part and b.part.Parent and not b.inTransit then
				local dist = (b.targetCF.Position - b.serverCF.Position).Magnitude
				if dist > 0.06 then
					moveItems[#moveItems + 1] = {block = b, item = {Part = b.part, CFrame = b.targetCF}}
				end
			end
			if #moveItems >= CFG.batchSize then
				break
			end
		end
		if #moveItems > 0 then
			STATE.lastSendAt = os.clock()
			STATE.inFlightBatches = STATE.inFlightBatches + 1
			local lot = {}
			for _, e in ipairs(moveItems) do
				e.block.inTransit = true
				lot[#lot + 1] = e.item
			end
			task.spawn(function()
				local ok, res = pcall(function()
					return ep:InvokeServer("SyncMove", lot)
				end)
				STATE.inFlightBatches = math.max(0, STATE.inFlightBatches - 1)
				for _, e in ipairs(moveItems) do
					e.block.inTransit = false
					if ok and res \~= false then
						e.block.serverCF = e.item.CFrame
					end
				end
			end)
		end
	end
end)

print("[SCP096] Loaded | 1/Z = Sit | 2/X = Cry | 3/C = Run | 4/V/F = Attack | B = Rescan | F6 = Stop")
