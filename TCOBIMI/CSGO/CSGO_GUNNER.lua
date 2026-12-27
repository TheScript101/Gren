-- TACTICAL F3X ARSENAL (AWP + AK-47 + DESERT EAGLE) + CS:GO OPERATOR RIG + CUSTOM MOVEMENT + DRAWING HUD + SFX (v4)
-- Controls:
--   1 or F        : Draw / Holster Primary (AWP / AK-47)
--   2             : Draw / Holster Secondary (Desert Eagle)
--   4 or G        : Swap Primary between AWP and AK-47
--   3             : Holster to Third-Person Operator
--   Left Click    : Shoot (Hold for AK-47 Full-Auto)
--   Right Click   : Hold Aim/Scope  |  Q: Toggle Aim/Scope  |  Wheel: Zoom (AWP)
--   R             : Reload  |  V: Inspect  |  T: Cycle Theme  |  B: Rescan  |  F6: Stop & Restore
--   LeftShift     : Tactical Walk  |  LeftCtrl / C: Crouch  |  Z / X: Peek Lean  |  Space: Jump

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

assert(typeof(Drawing) == "table" and Drawing.new, "[WuzSniper] Drawing API nao suportada neste executor!")

local plr = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.WuzSniperCleanup then pcall(env.WuzSniperCleanup) end

_G.WuzSniperStop = false
if _G.WuzSniperSmooth == nil then _G.WuzSniperSmooth = true end
if _G.WuzSniperCustomMove == nil then _G.WuzSniperCustomMove = true end
if _G.WuzSniperSeeBody == nil then _G.WuzSniperSeeBody = false end
if _G.WuzSniperDeleteWorld == nil then _G.WuzSniperDeleteWorld = true end
if _G.WuzSniperIgnoreAccessories == nil then _G.WuzSniperIgnoreAccessories = true end
if _G.WuzSniperAutoRescope == nil then _G.WuzSniperAutoRescope = true end
if _G.WuzSniperRecoilKick == nil then _G.WuzSniperRecoilKick = true end
if _G.WuzSniperBreathSway == nil then _G.WuzSniperBreathSway = false end
if _G.WuzSniperCrosshair == nil then _G.WuzSniperCrosshair = true end
if _G.WuzSniperScopeBlur == nil then _G.WuzSniperScopeBlur = true end
if _G.WuzSniperVolume == nil then _G.WuzSniperVolume = 0.85 end
if _G.WuzSniperMute == nil then _G.WuzSniperMute = false end
if _G.WuzSniperAimAssist == nil then _G.WuzSniperAimAssist = true end
if _G.WuzSniperAimAssistCone == nil then _G.WuzSniperAimAssistCone = 3.5 end
if _G.WuzSniperAimAssistStrength == nil then _G.WuzSniperAimAssistStrength = 5.5 end

local RENDER_STEP_NAME = "WuzSniper_FPSRender"

-------------------------------------------------------------------
-- THEMES & SCULPTED CS:GO OPERATOR + AWP / AK-47 / DEAGLE GEOMETRY
-------------------------------------------------------------------
local THEMES = {
	{
		name = "Phantom Obsidian (SAS Crimson)",
		armor = Color3.fromRGB(30, 33, 39), frame = Color3.fromRGB(46, 50, 58),
		trim = Color3.fromRGB(132, 138, 150), piston = Color3.fromRGB(110, 118, 132),
		glow = Color3.fromRGB(255, 62, 68), core = Color3.fromRGB(255, 212, 148),
		gearDark = Color3.fromRGB(24, 26, 32), gearCloth = Color3.fromRGB(42, 46, 55),
		gearArmor = Color3.fromRGB(34, 38, 46), gearAccent = Color3.fromRGB(76, 82, 94),
		gearLeather = Color3.fromRGB(28, 25, 24), brass = Color3.fromRGB(198, 162, 74),
		visor = Color3.fromRGB(196, 48, 56), optic = Color3.fromRGB(34, 68, 86),
	},
	{
		name = "Arctic Spec-Ops (Cyan)",
		armor = Color3.fromRGB(214, 222, 232), frame = Color3.fromRGB(44, 52, 66),
		trim = Color3.fromRGB(74, 132, 198), piston = Color3.fromRGB(148, 162, 182),
		glow = Color3.fromRGB(0, 226, 255), core = Color3.fromRGB(212, 248, 255),
		gearDark = Color3.fromRGB(34, 40, 50), gearCloth = Color3.fromRGB(184, 194, 208),
		gearArmor = Color3.fromRGB(52, 62, 78), gearAccent = Color3.fromRGB(112, 128, 148),
		gearLeather = Color3.fromRGB(38, 42, 48), brass = Color3.fromRGB(196, 164, 84),
		visor = Color3.fromRGB(32, 184, 224), optic = Color3.fromRGB(28, 82, 108),
	},
	{
		name = "AWP Dragon Lore (Solar Gold)",
		armor = Color3.fromRGB(64, 62, 48), frame = Color3.fromRGB(38, 42, 52),
		trim = Color3.fromRGB(218, 168, 52), piston = Color3.fromRGB(172, 166, 152),
		glow = Color3.fromRGB(255, 192, 54), core = Color3.fromRGB(255, 238, 178),
		gearDark = Color3.fromRGB(26, 28, 34), gearCloth = Color3.fromRGB(58, 60, 50),
		gearArmor = Color3.fromRGB(38, 40, 48), gearAccent = Color3.fromRGB(168, 132, 52),
		gearLeather = Color3.fromRGB(44, 34, 26), brass = Color3.fromRGB(214, 174, 72),
		visor = Color3.fromRGB(224, 168, 48), optic = Color3.fromRGB(54, 72, 42),
	},
	{
		name = "Olive GIGN / AWP Green",
		armor = Color3.fromRGB(66, 82, 56), frame = Color3.fromRGB(30, 34, 32),
		trim = Color3.fromRGB(124, 132, 122), piston = Color3.fromRGB(98, 104, 100),
		glow = Color3.fromRGB(92, 238, 118), core = Color3.fromRGB(255, 218, 146),
		gearDark = Color3.fromRGB(24, 28, 26), gearCloth = Color3.fromRGB(46, 56, 48),
		gearArmor = Color3.fromRGB(34, 40, 36), gearAccent = Color3.fromRGB(78, 88, 72),
		gearLeather = Color3.fromRGB(32, 28, 24), brass = Color3.fromRGB(198, 162, 74),
		visor = Color3.fromRGB(76, 184, 104), optic = Color3.fromRGB(28, 74, 58),
	},
	{
		name = "Void Hyper-Beast (Abyssal)",
		armor = Color3.fromRGB(28, 24, 38), frame = Color3.fromRGB(52, 42, 74),
		trim = Color3.fromRGB(142, 78, 206), piston = Color3.fromRGB(154, 148, 178),
		glow = Color3.fromRGB(210, 68, 255), core = Color3.fromRGB(244, 204, 255),
		gearDark = Color3.fromRGB(20, 18, 28), gearCloth = Color3.fromRGB(44, 38, 62),
		gearArmor = Color3.fromRGB(32, 28, 44), gearAccent = Color3.fromRGB(110, 68, 162),
		gearLeather = Color3.fromRGB(26, 22, 32), brass = Color3.fromRGB(198, 162, 82),
		visor = Color3.fromRGB(196, 68, 228), optic = Color3.fromRGB(58, 38, 92),
	},
}

local V, C = Vector3.new, CFrame.new
local function degCF(x, y, z, rx, ry, rz)
	return C(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end
local function cylCF(axis, x, y, z, rx, ry, rz)
	local r = (axis == "Y" and CFrame.Angles(0, 0, math.rad(90))) or (axis == "Z" and CFrame.Angles(0, math.rad(90), 0)) or CFrame.identity
	return degCF(x, y, z, rx, ry, rz) * r
end
local function M(name, shape, cf, sz, role, prio, flags)
	flags = flags or ""
	return {
		name = name, shape = shape or "Normal", cf = cf, sz = sz, role = role, prio = prio or 1,
		isBody = string.find(flags, "B", 1, true) ~= nil,
		isHead = string.find(flags, "H", 1, true) ~= nil,
		isArm  = string.find(flags, "A", 1, true) ~= nil,
		fxType = (flags ~= "" and string.sub(flags, 1, 3) == "FX:") and string.sub(flags, 4) or nil,
	}
end

local ARM_UPPER_LEN = 1.18
local ARM_FORE_LEN  = 1.20
local LEG_THIGH_LEN = 1.22
local LEG_SHIN_LEN  = 1.20

local BONE_ORDER = {
	"Pelvis", "Torso", "Head",
	"ThighL", "ShinL", "FootL",
	"ThighR", "ShinR", "FootR",
	"UpperArmL", "ForearmL", "HandL",
	"UpperArmR", "ForearmR", "HandR", "TriggerFinger",
	"Rifle", "Bolt", "BoltHandle", "Trigger", "Mag",
	"AK47", "AK_Mag", "AK_Bolt",
	"Deagle", "Deagle_Slide", "Deagle_Mag",
	"FX",
}

local BONE_WEAPON = {
	Rifle = "awp", Bolt = "awp", BoltHandle = "awp", Trigger = "awp", Mag = "awp",
	AK47 = "ak47", AK_Mag = "ak47", AK_Bolt = "ak47",
	Deagle = "deagle", Deagle_Slide = "deagle", Deagle_Mag = "deagle",
}

local MODEL_SPEC = {
	Pelvis = {
		M("PelvisCore", "Normal", degCF(0, 0.04, 0), V(0.84, 0.32, 0.50), "gearCloth", 1.5, "B"),
		M("PelvisGroin", "Wedge", degCF(0, -0.09, -0.22, 0, 0, 180), V(0.70, 0.22, 0.14), "gearCloth", 1.35, "B"),
		M("PelvisCrotch", "Normal", degCF(0, -0.15, 0.02), V(0.32, 0.16, 0.44), "gearCloth", 1.3, "B"),
		M("HipBallL", "Ball", degCF(-0.40, -0.08, 0), V(0.46, 0.46, 0.46), "gearCloth", 1.35, "B"),
		M("HipBallR", "Ball", degCF(0.40, -0.08, 0), V(0.46, 0.46, 0.46), "gearCloth", 1.35, "B"),
		M("TacticalBelt", "Normal", degCF(0, 0.14, 0), V(0.96, 0.13, 0.56), "gearLeather", 1.3, "B"),
		M("BeltBuckle", "Normal", degCF(0, 0.14, -0.29), V(0.20, 0.12, 0.06), "piston", 1.15, "B"),
		M("BeltBuckleTab", "Normal", degCF(0, 0.14, -0.305), V(0.09, 0.08, 0.05), "gearAccent", 1.05, "B"),
		M("HipPouchL", "Normal", degCF(-0.50, 0.05, -0.02, 0, 0, 5), V(0.14, 0.25, 0.28), "gearDark", 1.1, "B"),
		M("DumpPouch", "Normal", degCF(-0.32, 0.00, 0.34, -5, 12, 0), V(0.28, 0.32, 0.17), "gearDark", 1.05, "B"),
		M("IFAKPouchR", "Normal", degCF(0.47, 0.04, 0.14, 0, -14, -5), V(0.16, 0.24, 0.26), "gearArmor", 1.05, "B"),
	},
	Torso = {
		M("WaistCore", "Normal", degCF(0, 0.24, 0.02), V(0.82, 0.42, 0.48), "gearCloth", 1.55, "B"),
		M("LatTapL", "Wedge", degCF(-0.46, 0.52, 0.02, 0, 90, 180), V(0.48, 0.52, 0.18), "gearCloth", 1.45, "B"),
		M("LatTapR", "Wedge", degCF(0.46, 0.52, 0.02, 0, -90, 180), V(0.48, 0.52, 0.18), "gearCloth", 1.45, "B"),
		M("ChestCore", "Normal", degCF(0, 0.74, 0.02), V(1.06, 0.58, 0.54), "gearCloth", 1.65, "B"),
		M("PlateFront", "Normal", degCF(0, 0.72, -0.28), V(0.82, 0.54, 0.12), "gearArmor", 1.6, "B"),
		M("PlateFrontSlope", "Wedge", degCF(0, 0.96, -0.24), V(0.72, 0.13, 0.16), "gearArmor", 1.45, "B"),
		M("PlateBack", "Normal", degCF(0, 0.73, 0.29), V(0.82, 0.56, 0.12), "gearArmor", 1.55, "B"),
		M("PlateBackSlope", "Wedge", degCF(0, 0.96, 0.26, 0, 180, 0), V(0.72, 0.13, 0.16), "gearArmor", 1.45, "B"),
		M("TrapSlopeL", "Wedge", degCF(-0.55, 1.05, 0.02, 0, 90, 0), V(0.50, 0.16, 0.40), "gearCloth", 1.45, "B"),
		M("TrapSlopeR", "Wedge", degCF(0.55, 1.05, 0.02, 0, -90, 0), V(0.50, 0.16, 0.40), "gearCloth", 1.45, "B"),
		M("CarrierStrapL", "Normal", degCF(-0.34, 1.07, 0.01, 0, 0, -8), V(0.18, 0.11, 0.54), "gearDark", 1.3, "B"),
		M("CarrierStrapR", "Normal", degCF(0.34, 1.07, 0.01, 0, 0, 8), V(0.18, 0.11, 0.54), "gearDark", 1.3, "B"),
		M("NeckGaiter", "Cylinder", cylCF("Y", 0, 1.12, 0.02), V(0.19, 0.50, 0.50), "gearDark", 1.4, "B"),
		M("MagPouchL", "Normal", degCF(-0.24, 0.54, -0.36), V(0.19, 0.26, 0.11), "gearDark", 1.2, "B"),
		M("MagPouchM", "Normal", degCF(0, 0.54, -0.36), V(0.19, 0.26, 0.11), "gearDark", 1.2, "B"),
		M("MagPouchR", "Normal", degCF(0.24, 0.54, -0.36), V(0.19, 0.26, 0.11), "gearDark", 1.2, "B"),
		M("AdminPouch", "Normal", degCF(0, 0.83, -0.35), V(0.44, 0.15, 0.08), "gearDark", 1.15, "B"),
		M("PatchAccent", "Normal", degCF(0.12, 0.84, -0.375), V(0.15, 0.08, 0.05), "trim", 1.05, "B"),
		M("AssaultPack", "Normal", degCF(0.04, 0.71, 0.43), V(0.58, 0.50, 0.20), "gearDark", 1.15, "B"),
		M("AssaultPackTop", "Wedge", degCF(0.04, 0.96, 0.43, 0, 180, 0), V(0.56, 0.11, 0.20), "gearArmor", 1.1, "B"),
		M("RadioBody", "Normal", degCF(-0.33, 0.80, 0.41), V(0.16, 0.32, 0.13), "gearDark", 1.1, "B"),
		M("PTTButton", "Normal", degCF(-0.34, 0.86, -0.33), V(0.09, 0.11, 0.07), "piston", 1.0, "B"),
		M("CommsAntenna", "Cylinder", cylCF("Y", -0.36, 1.22, 0.42, -12, 0, 5), V(0.58, 0.05, 0.05), "gearDark", 1.0, "B"),
	},
	Head = {
		M("Neck", "Cylinder", cylCF("Y", 0, 0.14, 0), V(0.32, 0.34, 0.34), "gearDark", 1.65, "BH"),
		M("Balaclava", "Ball", degCF(0, 0.44, 0.01), V(0.80, 0.84, 0.86), "gearDark", 1.85, "BH"),
		M("JawMask", "Wedge", degCF(0, 0.28, -0.25, 0, 0, 180), V(0.52, 0.28, 0.30), "gearArmor", 1.7, "BH"),
		M("NoseBridge", "Normal", degCF(0, 0.40, -0.37), V(0.20, 0.14, 0.14), "gearDark", 1.55, "BH"),
		M("MaskNozzle", "Cylinder", cylCF("Z", 0, 0.27, -0.40), V(0.13, 0.18, 0.18), "piston", 1.5, "BH"),
		M("MaskFilterL", "Cylinder", cylCF("Z", -0.20, 0.24, -0.35, 0, 28), V(0.17, 0.19, 0.19), "gearDark", 1.45, "BH"),
		M("MaskFilterR", "Cylinder", cylCF("Z", 0.20, 0.24, -0.35, 0, -28), V(0.17, 0.19, 0.19), "gearDark", 1.45, "BH"),
		M("HelmetDome", "Ball", degCF(0, 0.55, 0.04), V(0.96, 0.94, 1.02), "gearArmor", 1.9, "BH"),
		M("HelmetBrow", "Wedge", degCF(0, 0.69, -0.36), V(0.74, 0.14, 0.22), "gearArmor", 1.7, "BH"),
		M("HelmetNape", "Wedge", degCF(0, 0.48, 0.42, 0, 180, 0), V(0.78, 0.36, 0.24), "gearArmor", 1.65, "BH"),
		M("HelmetCounterwt", "Normal", degCF(0, 0.46, 0.54), V(0.32, 0.18, 0.09), "gearDark", 1.3, "BH"),
		M("HelmetRailL", "Normal", degCF(-0.46, 0.55, -0.02, -8, 0, 0), V(0.07, 0.10, 0.54), "gearAccent", 1.35, "BH"),
		M("HelmetRailR", "Normal", degCF(0.46, 0.55, -0.02, -8, 0, 0), V(0.07, 0.10, 0.54), "gearAccent", 1.35, "BH"),
		M("NVGMount", "Normal", degCF(0, 0.72, -0.47), V(0.20, 0.15, 0.08), "piston", 1.35, "BH"),
		M("NVGArm", "Normal", degCF(0, 0.82, -0.44, -26, 0, 0), V(0.10, 0.16, 0.18), "gearDark", 1.25, "BH"),
		M("GoggleFrame", "Normal", degCF(0, 0.49, -0.37), V(0.68, 0.21, 0.18), "gearDark", 1.75, "BH"),
		M("GoggleVisor", "Normal", degCF(0, 0.49, -0.44), V(0.60, 0.14, 0.08), "optic", 1.75, "BH"),
		M("GoggleStrap", "Normal", degCF(0, 0.49, 0.02), V(0.94, 0.09, 0.70), "gearDark", 1.3, "BH"),
		M("HeadsetL", "Cylinder", cylCF("X", -0.48, 0.40, 0.02), V(0.14, 0.32, 0.32), "gearAccent", 1.5, "BH"),
		M("HeadsetR", "Cylinder", cylCF("X", 0.48, 0.40, 0.02), V(0.14, 0.32, 0.32), "gearAccent", 1.5, "BH"),
		M("BoomMic", "Cylinder", cylCF("Z", -0.32, 0.28, -0.22, -16, -34), V(0.40, 0.05, 0.05), "gearDark", 1.2, "BH"),
	},
	ThighL = {
		M("ThighL_Upper", "Cylinder", cylCF("Z", 0, 0, -LEG_THIGH_LEN * 0.32), V(0.76, 0.56, 0.56), "gearCloth", 1.75, "B"),
		M("ThighL_Lower", "Cylinder", cylCF("Z", 0, 0, -LEG_THIGH_LEN * 0.72), V(0.64, 0.48, 0.48), "gearCloth", 1.7, "B"),
		M("ThighL_Cargo", "Normal", degCF(-0.26, 0.02, -0.58, 0, 0, 4), V(0.13, 0.32, 0.40), "gearCloth", 1.25, "B"),
		M("ThighL_Strap", "Cylinder", cylCF("Z", 0, 0, -0.52), V(0.12, 0.56, 0.56), "gearDark", 1.2, "B"),
		M("KneeL_Ball", "Ball", degCF(0, 0, -LEG_THIGH_LEN), V(0.45, 0.45, 0.45), "gearCloth", 1.65, "B"),
		M("KneeL_Pad", "Normal", degCF(0, 0.20, -LEG_THIGH_LEN), V(0.30, 0.11, 0.26), "gearDark", 1.4, "B"),
		M("KneeL_Cap", "Wedge", degCF(0, 0.24, -LEG_THIGH_LEN), V(0.24, 0.07, 0.18), "gearAccent", 1.25, "B"),
	},
	ShinL = {
		M("ShinL_Upper", "Cylinder", cylCF("Z", 0, -0.02, -LEG_SHIN_LEN * 0.34), V(0.76, 0.45, 0.45), "gearCloth", 1.75, "B"),
		M("ShinL_Lower", "Cylinder", cylCF("Z", 0, 0, -LEG_SHIN_LEN * 0.72), V(0.64, 0.39, 0.39), "gearCloth", 1.7, "B"),
		M("ShinL_Cuff", "Cylinder", cylCF("Z", 0, 0, -LEG_SHIN_LEN * 0.86), V(0.15, 0.44, 0.44), "gearCloth", 1.35, "B"),
		M("ShinL_Guard", "Wedge", degCF(0, 0.16, -LEG_SHIN_LEN * 0.42), V(0.25, 0.10, 0.66), "gearArmor", 1.3, "B"),
	},
	FootL = {
		M("BootL_Shaft", "Cylinder", cylCF("Y", 0, 0.04, 0.02), V(0.26, 0.38, 0.38), "gearLeather", 1.55, "B"),
		M("BootL_Heel", "Normal", degCF(0, -0.15, 0.06), V(0.38, 0.24, 0.28), "gearLeather", 1.6, "B"),
		M("BootL_Vamp", "Wedge", degCF(0, -0.13, -0.20), V(0.38, 0.24, 0.36), "gearDark", 1.6, "B"),
		M("BootL_Toe", "Wedge", degCF(0, -0.18, -0.44), V(0.38, 0.16, 0.20), "gearLeather", 1.55, "B"),
		M("BootL_Sole", "Normal", degCF(0, -0.27, -0.17), V(0.42, 0.08, 0.74), "gearAccent", 1.4, "B"),
	},
	ThighR = {
		M("ThighR_Upper", "Cylinder", cylCF("Z", 0, 0, -LEG_THIGH_LEN * 0.32), V(0.76, 0.56, 0.56), "gearCloth", 1.75, "B"),
		M("ThighR_Lower", "Cylinder", cylCF("Z", 0, 0, -LEG_THIGH_LEN * 0.72), V(0.64, 0.48, 0.48), "gearCloth", 1.7, "B"),
		M("ThighR_Strap1", "Cylinder", cylCF("Z", 0, 0, -0.46), V(0.10, 0.57, 0.57), "gearDark", 1.2, "B"),
		M("ThighR_Strap2", "Cylinder", cylCF("Z", 0, 0, -0.72), V(0.10, 0.51, 0.51), "gearDark", 1.2, "B"),
		M("HolsterPlate", "Normal", degCF(0.28, 0.00, -0.58), V(0.10, 0.32, 0.36), "gearDark", 1.25, "B"),
		M("HolsterShell", "Normal", degCF(0.34, 0.02, -0.60), V(0.13, 0.22, 0.32), "gearArmor", 1.2, "B"),
		M("SidearmGrip", "Normal", degCF(0.35, -0.05, -0.38, 18, 0, -8), V(0.09, 0.16, 0.22), "gearLeather", 1.15, "B"),
		M("KneeR_Ball", "Ball", degCF(0, 0, -LEG_THIGH_LEN), V(0.45, 0.45, 0.45), "gearCloth", 1.65, "B"),
		M("KneeR_Pad", "Normal", degCF(0, 0.20, -LEG_THIGH_LEN), V(0.30, 0.11, 0.26), "gearDark", 1.4, "B"),
		M("KneeR_Cap", "Wedge", degCF(0, 0.24, -LEG_THIGH_LEN), V(0.24, 0.07, 0.18), "gearAccent", 1.25, "B"),
	},
	ShinR = {
		M("ShinR_Upper", "Cylinder", cylCF("Z", 0, -0.02, -LEG_SHIN_LEN * 0.34), V(0.76, 0.45, 0.45), "gearCloth", 1.75, "B"),
		M("ShinR_Lower", "Cylinder", cylCF("Z", 0, 0, -LEG_SHIN_LEN * 0.72), V(0.64, 0.39, 0.39), "gearCloth", 1.7, "B"),
		M("ShinR_Cuff", "Cylinder", cylCF("Z", 0, 0, -LEG_SHIN_LEN * 0.86), V(0.15, 0.44, 0.44), "gearCloth", 1.35, "B"),
		M("ShinR_Guard", "Wedge", degCF(0, 0.16, -LEG_SHIN_LEN * 0.42), V(0.25, 0.10, 0.66), "gearArmor", 1.3, "B"),
	},
	FootR = {
		M("BootR_Shaft", "Cylinder", cylCF("Y", 0, 0.04, 0.02), V(0.26, 0.38, 0.38), "gearLeather", 1.55, "B"),
		M("BootR_Heel", "Normal", degCF(0, -0.15, 0.06), V(0.38, 0.24, 0.28), "gearLeather", 1.6, "B"),
		M("BootR_Vamp", "Wedge", degCF(0, -0.13, -0.20), V(0.38, 0.24, 0.36), "gearDark", 1.6, "B"),
		M("BootR_Toe", "Wedge", degCF(0, -0.18, -0.44), V(0.38, 0.16, 0.20), "gearLeather", 1.55, "B"),
		M("BootR_Sole", "Normal", degCF(0, -0.27, -0.17), V(0.42, 0.08, 0.74), "gearAccent", 1.4, "B"),
	},
	UpperArmL = {
		M("ArmL_Shoulder", "Ball", degCF(0, 0, -0.02), V(0.50, 0.50, 0.50), "sleeveL", 1.9, "A"),
		M("ArmL_Upper", "Cylinder", cylCF("Z", 0, 0, -ARM_UPPER_LEN * 0.50), V(ARM_UPPER_LEN, 0.44, 0.44), "sleeveL", 1.95, "A"),
		M("ArmL_Pocket", "Normal", degCF(0, 0.21, -0.48), V(0.22, 0.07, 0.30), "gearArmor", 1.55, "A"),
		M("ArmL_Elbow", "Ball", degCF(0, 0, -ARM_UPPER_LEN), V(0.41, 0.41, 0.41), "sleeveL", 1.85, "A"),
		M("ArmL_ElbowPad", "Normal", degCF(0, 0.19, -ARM_UPPER_LEN), V(0.22, 0.09, 0.24), "gearDark", 1.6, "A"),
	},
	ForearmL = {
		M("ArmL_RollCuff", "Cylinder", cylCF("Z", 0, 0, -0.18), V(0.24, 0.43, 0.43), "sleeveL", 1.9, "A"),
		M("ArmL_ForeUpper", "Cylinder", cylCF("Z", 0, 0, -ARM_FORE_LEN * 0.44), V(0.64, 0.38, 0.38), "skinL", 2.05, "A"),
		M("ArmL_Wrist", "Cylinder", cylCF("Z", 0, 0, -ARM_FORE_LEN * 0.78), V(0.48, 0.31, 0.31), "skinL", 2.05, "A"),
		M("ArmL_Gauntlet", "Cylinder", cylCF("Z", 0, 0, -ARM_FORE_LEN + 0.12), V(0.20, 0.35, 0.35), "gearDark", 1.95, "A"),
	},
	HandL = {
		M("HandL_Palm", "Normal", degCF(0, 0, -0.13), V(0.26, 0.12, 0.25), "glove", 2.15, "A"),
		M("HandL_WristStrap", "Normal", degCF(0, 0.04, 0.02), V(0.28, 0.14, 0.10), "gearLeather", 2.0, "A"),
		M("HandL_WatchBezel", "Normal", degCF(0.135, 0.02, 0.04), V(0.05, 0.13, 0.13), "piston", 1.9, "A"),
		M("HandL_WatchDial", "Normal", degCF(0.15, 0.02, 0.04), V(0.05, 0.09, 0.09), "glow", 1.9, "A"),
		M("HandL_Knuckle", "Wedge", degCF(0, 0.055, -0.24), V(0.27, 0.09, 0.13), "gearArmor", 1.95, "A"),
		M("HandL_Fingers", "Normal", degCF(-0.035, -0.07, -0.29, 32, 0, 0), V(0.19, 0.16, 0.11), "glove", 2.1, "A"),
		M("HandL_Index", "Normal", degCF(0.095, -0.045, -0.31, 22, 0, 0), V(0.065, 0.14, 0.08), "glove", 2.1, "A"),
		M("HandL_Thumb", "Cylinder", cylCF("Z", 0.14, 0.02, -0.16, -12, -22), V(0.20, 0.085, 0.085), "glove", 2.05, "A"),
	},
	UpperArmR = {
		M("ArmR_Shoulder", "Ball", degCF(0, 0, -0.02), V(0.50, 0.50, 0.50), "sleeveR", 1.9, "A"),
		M("ArmR_Upper", "Cylinder", cylCF("Z", 0, 0, -ARM_UPPER_LEN * 0.50), V(ARM_UPPER_LEN, 0.44, 0.44), "sleeveR", 1.95, "A"),
		M("ArmR_Pocket", "Normal", degCF(0, 0.21, -0.48), V(0.22, 0.07, 0.30), "gearArmor", 1.55, "A"),
		M("ArmR_Elbow", "Ball", degCF(0, 0, -ARM_UPPER_LEN), V(0.41, 0.41, 0.41), "sleeveR", 1.85, "A"),
		M("ArmR_ElbowPad", "Normal", degCF(0, 0.19, -ARM_UPPER_LEN), V(0.22, 0.09, 0.24), "gearDark", 1.6, "A"),
	},
	ForearmR = {
		M("ArmR_RollCuff", "Cylinder", cylCF("Z", 0, 0, -0.18), V(0.24, 0.43, 0.43), "sleeveR", 1.9, "A"),
		M("ArmR_ForeUpper", "Cylinder", cylCF("Z", 0, 0, -ARM_FORE_LEN * 0.44), V(0.64, 0.38, 0.38), "skinR", 2.05, "A"),
		M("ArmR_Wrist", "Cylinder", cylCF("Z", 0, 0, -ARM_FORE_LEN * 0.78), V(0.48, 0.31, 0.31), "skinR", 2.05, "A"),
		M("ArmR_Gauntlet", "Cylinder", cylCF("Z", 0, 0, -ARM_FORE_LEN + 0.12), V(0.20, 0.35, 0.35), "gearDark", 1.95, "A"),
	},
	HandR = {
		M("HandR_Palm", "Normal", degCF(0, 0, -0.13), V(0.26, 0.12, 0.25), "glove", 2.15, "A"),
		M("HandR_WristStrap", "Normal", degCF(0, 0.04, 0.02), V(0.28, 0.14, 0.10), "gearLeather", 2.0, "A"),
		M("HandR_Knuckle", "Wedge", degCF(0, 0.055, -0.24), V(0.27, 0.09, 0.13), "gearArmor", 1.95, "A"),
		M("HandR_Fingers", "Normal", degCF(0.035, -0.07, -0.29, 32, 0, 0), V(0.19, 0.16, 0.11), "glove", 2.1, "A"),
		M("HandR_Thumb", "Cylinder", cylCF("Z", -0.14, 0.02, -0.16, -12, 22), V(0.20, 0.085, 0.085), "glove", 2.05, "A"),
	},
	TriggerFinger = {
		M("HandR_Index", "Normal", degCF(0, -0.01, -0.09), V(0.065, 0.07, 0.19), "glove", 2.2, "A"),
	},
	Rifle = {
		M("ButtPad", "Normal", degCF(0, -0.08, 1.44), V(0.21, 0.42, 0.10), "gearLeather", 1.5),
		M("ButtSpacer", "Normal", degCF(0, -0.07, 1.36), V(0.20, 0.39, 0.08), "gearDark", 1.45),
		M("StockBody", "Normal", degCF(0, -0.06, 1.15), V(0.19, 0.34, 0.38), "armor", 1.6),
		M("StockRearSlope", "Wedge", degCF(0, -0.26, 1.16, 0, 180, 180), V(0.18, 0.10, 0.36), "armor", 1.5),
		M("CheekRest", "Cylinder", cylCF("Z", 0, 0.16, 1.08), V(0.44, 0.21, 0.21), "gearDark", 1.45),
		M("CheekPostL", "Cylinder", cylCF("Y", -0.05, 0.08, 1.10), V(0.16, 0.05, 0.05), "piston", 1.15),
		M("CheekPostR", "Cylinder", cylCF("Y", 0.05, 0.08, 1.10), V(0.16, 0.05, 0.05), "piston", 1.15),
		M("MonopodRear", "Cylinder", cylCF("Z", 0, -0.28, 1.24), V(0.24, 0.07, 0.07), "piston", 1.15),
		M("StockTopBridge", "Normal", degCF(0, 0.07, 0.78, -6, 0, 0), V(0.18, 0.12, 0.48), "armor", 1.55),
		M("StockBotStrut", "Normal", degCF(0, -0.34, 0.80, -14, 0, 0), V(0.16, 0.10, 0.56), "armor", 1.5),
		M("PistolGrip", "Normal", degCF(0, -0.22, 0.48, -20, 0, 0), V(0.16, 0.40, 0.20), "gearDark", 1.7),
		M("GripBase", "Normal", degCF(0, -0.40, 0.56), V(0.17, 0.09, 0.22), "frame", 1.4),
		M("ChassisSpine", "Normal", degCF(0, -0.10, -0.52), V(0.23, 0.12, 2.30), "frame", 1.8),
		M("ReceiverMain", "Normal", degCF(0, 0.05, -0.02), V(0.22, 0.24, 1.32), "frame", 1.85),
		M("ReceiverChamfL", "Wedge", degCF(-0.08, 0.18, -0.04, 0, 90, 0), V(1.24, 0.08, 0.08), "frame", 1.5),
		M("ReceiverChamfR", "Wedge", degCF(0.08, 0.18, -0.04, 0, -90, 0), V(1.24, 0.08, 0.08), "frame", 1.5),
		M("ChassisSkinL", "Normal", degCF(-0.115, -0.02, -0.06), V(0.05, 0.18, 1.18), "armor", 1.55),
		M("ChassisSkinR", "Normal", degCF(0.115, -0.02, -0.06), V(0.05, 0.18, 1.18), "armor", 1.55),
		M("EjectionPort", "Normal", degCF(0.08, 0.12, -0.08), V(0.09, 0.10, 0.46), "gearDark", 1.45),
		M("TriggerGuard", "Normal", degCF(0, -0.20, 0.22), V(0.07, 0.05, 0.30), "frame", 1.25),
		M("TriggerGuardF", "Normal", degCF(0, -0.14, 0.08, 22, 0, 0), V(0.07, 0.14, 0.05), "frame", 1.2),
		M("MagRelease", "Normal", degCF(0, -0.17, 0.04, -18, 0, 0), V(0.08, 0.12, 0.06), "piston", 1.2),
		M("Handguard", "Normal", degCF(0, -0.01, -1.16), V(0.23, 0.21, 1.06), "armor", 1.8),
		M("HandguardLow", "Normal", degCF(0, -0.09, -1.24), V(0.20, 0.10, 0.96), "frame", 1.55),
		M("HandguardNose", "Wedge", degCF(0, -0.02, -1.80, 0, 0, 180), V(0.21, 0.18, 0.28), "armor", 1.6),
		M("SlingSwivel", "Cylinder", cylCF("X", -0.12, -0.02, -1.54), V(0.08, 0.06, 0.06), "piston", 1.1),
		M("BipodSpigot", "Normal", degCF(0, -0.09, -1.72), V(0.14, 0.09, 0.22), "frame", 1.25),
		M("BipodLegL", "Cylinder", cylCF("Z", -0.12, -0.13, -1.32, 0, 4), V(0.76, 0.06, 0.06), "piston", 1.2),
		M("BipodLegR", "Cylinder", cylCF("Z", 0.12, -0.13, -1.32, 0, -4), V(0.76, 0.06, 0.06), "piston", 1.2),
		M("BipodFootL", "Cylinder", cylCF("Z", -0.14, -0.13, -0.94, 0, 4), V(0.14, 0.09, 0.09), "gearDark", 1.1),
		M("BipodFootR", "Cylinder", cylCF("Z", 0.14, -0.13, -0.94, 0, -4), V(0.14, 0.09, 0.09), "gearDark", 1.1),
		M("BarrelChamber", "Cylinder", cylCF("Z", 0, 0.08, -0.96), V(0.60, 0.15, 0.15), "piston", 1.85),
		M("BarrelMain", "Cylinder", cylCF("Z", 0, 0.08, -2.26), V(2.08, 0.115, 0.115), "piston", 1.9),
		M("BrakeCollar", "Cylinder", cylCF("Z", 0, 0.08, -3.26), V(0.14, 0.17, 0.17), "frame", 1.75),
		M("BrakeUpper", "Normal", degCF(0, 0.14, -3.44), V(0.20, 0.06, 0.34), "frame", 1.7),
		M("BrakeLower", "Normal", degCF(0, 0.02, -3.44), V(0.20, 0.06, 0.34), "frame", 1.7),
		M("BrakeBaffleM", "Normal", degCF(0, 0.08, -3.42), V(0.20, 0.15, 0.07), "frame", 1.65),
		M("BrakeBaffleT", "Normal", degCF(0, 0.08, -3.59), V(0.20, 0.15, 0.07), "frame", 1.65),
		M("BrakeBore", "Cylinder", cylCF("Z", 0, 0.08, -3.45), V(0.32, 0.10, 0.10), "gearDark", 1.55),
		M("TopRail", "Normal", degCF(0, 0.23, -0.06), V(0.14, 0.055, 1.18), "frame", 1.45),
		M("TopRailNotch", "Normal", degCF(0, 0.255, -0.06), V(0.11, 0.05, 1.10), "trim", 1.35),
		M("ScopeBaseF", "Normal", degCF(0, 0.33, -0.44), V(0.16, 0.15, 0.16), "frame", 1.45),
		M("ScopeBaseR", "Normal", degCF(0, 0.33, 0.16), V(0.16, 0.15, 0.16), "frame", 1.45),
		M("ScopeRingF", "Cylinder", cylCF("Z", 0, 0.45, -0.44), V(0.14, 0.21, 0.21), "trim", 1.45),
		M("ScopeRingR", "Cylinder", cylCF("Z", 0, 0.45, 0.16), V(0.14, 0.21, 0.21), "trim", 1.45),
		M("ScopeTube", "Cylinder", cylCF("Z", 0, 0.45, -0.12), V(0.96, 0.175, 0.175), "frame", 1.8),
		M("ScopeObjCone", "Cylinder", cylCF("Z", 0, 0.45, -0.62), V(0.22, 0.22, 0.22), "frame", 1.75),
		M("ScopeObjBell", "Cylinder", cylCF("Z", 0, 0.45, -0.84), V(0.34, 0.26, 0.26), "armor", 1.8),
		M("ScopeEyeBell", "Cylinder", cylCF("Z", 0, 0.45, 0.44), V(0.28, 0.23, 0.23), "armor", 1.8),
		M("ScopeMagRing", "Cylinder", cylCF("Z", 0, 0.45, 0.29), V(0.10, 0.24, 0.24), "trim", 1.5),
		M("ScopeThrow", "Normal", degCF(-0.12, 0.54, 0.29, 0, 0, 32), V(0.05, 0.11, 0.06), "piston", 1.25),
		M("TurretElev", "Cylinder", cylCF("Y", 0, 0.59, -0.14), V(0.15, 0.14, 0.14), "trim", 1.4),
		M("TurretWind", "Cylinder", cylCF("X", 0.14, 0.45, -0.14), V(0.13, 0.12, 0.12), "trim", 1.35),
		M("TurretParal", "Cylinder", cylCF("X", -0.14, 0.45, -0.14), V(0.12, 0.13, 0.13), "frame", 1.3),
		M("ScopeLensF", "Cylinder", cylCF("Z", 0, 0.45, -1.00), V(0.05, 0.21, 0.21), "optic", 1.65),
		M("ScopeLensR", "Cylinder", cylCF("Z", 0, 0.45, 0.57), V(0.05, 0.18, 0.18), "optic", 1.65),
	},
	Bolt = {
		M("BoltCarrier", "Cylinder", cylCF("Z", 0.04, 0.12, -0.02), V(0.56, 0.11, 0.11), "piston", 1.6),
		M("BoltShroud", "Cylinder", cylCF("Z", 0.02, 0.12, 0.56), V(0.14, 0.14, 0.14), "frame", 1.5),
		M("CockingPin", "Cylinder", cylCF("Z", 0.02, 0.12, 0.65), V(0.06, 0.06, 0.06), "glow", 1.35),
	},
	BoltHandle = {
		M("BoltCollar", "Cylinder", cylCF("Z", 0, 0, 0), V(0.08, 0.13, 0.13), "piston", 1.65),
		M("BoltStem", "Cylinder", cylCF("X", 0.11, -0.04, 0.04, 0, -14, -22), V(0.22, 0.055, 0.055), "piston", 1.7),
		M("BoltKnob", "Ball", degCF(0.21, -0.08, 0.08), V(0.12, 0.12, 0.12), "gearDark", 1.75),
	},
	Trigger = {
		M("TriggerBlade", "Wedge", degCF(0, -0.05, 0, 18, 0, 0), V(0.05, 0.14, 0.06), "piston", 1.25),
	},
	Mag = {
		M("MagazineBody", "Normal", degCF(0, -0.12, 0, -6, 0, 0), V(0.15, 0.36, 0.36), "gearDark", 1.65),
		M("MagazineRib", "Normal", degCF(0, -0.12, -0.17, -6, 0, 0), V(0.08, 0.30, 0.05), "gearAccent", 1.4),
		M("MagazineFoot", "Normal", degCF(0, -0.31, -0.02, -6, 0, 0), V(0.17, 0.07, 0.40), "frame", 1.5),
		M("MagTopRound", "Cylinder", cylCF("Z", 0, 0.06, -0.02), V(0.26, 0.065, 0.065), "brass", 1.45),
	},
	-- AK-47: stamped receiver, 35 deg gas block, 15 deg rolled slant brake, wood furniture, 12/28 deg curved banana mag
	AK47 = {
		M("AK_RecvMain", "Normal", degCF(0, 0.02, 0.06), V(0.17, 0.24, 0.86), "frame", 1.85),
		M("AK_RecvLower", "Normal", degCF(0, -0.10, 0.02), V(0.15, 0.13, 0.72), "frame", 1.7),
		M("AK_RecvRivetL", "Cylinder", cylCF("X", -0.088, 0.02, -0.12, 0, 0, 0), V(0.03, 0.055, 0.055), "trim", 1.4),
		M("AK_RecvRivetR", "Cylinder", cylCF("X", 0.088, 0.02, -0.12, 0, 0, 0), V(0.03, 0.055, 0.055), "trim", 1.4),
		M("AK_DustCover", "Normal", degCF(0, 0.155, 0.08), V(0.155, 0.075, 0.78), "armor", 1.62),
		M("AK_DustCoverRib", "Normal", degCF(0, 0.19, 0.08), V(0.10, 0.03, 0.72), "frame", 1.5),
		M("AK_GasBlock", "Normal", degCF(0, 0.12, -1.10, 35, 0, 0), V(0.11, 0.16, 0.17), "frame", 1.6),
		M("AK_GasBlockCap", "Cylinder", cylCF("Z", 0, 0.175, -1.13, -35, 0, 0), V(0.10, 0.09, 0.09), "piston", 1.45),
		M("AK_SelectorLever", "Normal", degCF(0.10, 0.10, 0.14, 0, 0, -16), V(0.025, 0.30, 0.09), "trim", 1.55),
		M("AK_ChargingHandle", "Normal", degCF(0.13, 0.12, 0.20, 0, 0, 12), V(0.06, 0.045, 0.15), "piston", 1.5),
		M("AK_ChargingKnob", "Ball", degCF(0.16, 0.13, 0.14), V(0.075, 0.075, 0.075), "gearDark", 1.5),
		M("AK_RearSightBase", "Normal", degCF(0, 0.20, -0.44, -8, 0, 0), V(0.13, 0.06, 0.20), "frame", 1.5),
		M("AK_RearSightLeaf", "Wedge", degCF(0, 0.245, -0.48, -14, 0, 0), V(0.10, 0.05, 0.07), "piston", 1.4),
		M("AK_FrontSightBase", "Normal", degCF(0, 0.13, -1.52), V(0.10, 0.11, 0.11), "frame", 1.45),
		M("AK_FrontSightEarsL", "Normal", degCF(-0.045, 0.225, -1.52, 0, 0, 9), V(0.03, 0.14, 0.12), "frame", 1.35),
		M("AK_FrontSightEarsR", "Normal", degCF(0.045, 0.225, -1.52, 0, 0, -9), V(0.03, 0.14, 0.12), "frame", 1.35),
		M("AK_FrontSightPost", "Cylinder", cylCF("Y", 0, 0.235, -1.52), V(0.09, 0.028, 0.028), "piston", 1.4),
		M("AK_Barrel", "Cylinder", cylCF("Z", 0, 0.055, -1.34), V(1.20, 0.075, 0.075), "piston", 1.8),
		M("AK_GasTube", "Cylinder", cylCF("Z", 0, 0.145, -0.82, -2, 0, 0), V(0.66, 0.085, 0.085), "piston", 1.5),
		M("AK_CleaningRod", "Cylinder", cylCF("Z", 0, -0.055, -1.36), V(1.10, 0.032, 0.032), "trim", 1.35),
		M("AK_MuzzleRunning", "Cylinder", cylCF("Z", 0, 0.055, -1.96, 0, 0, 15), V(0.26, 0.085, 0.085), "frame", 1.6),
		M("AK_MuzzleCrown", "Wedge", degCF(0, 0.055, -2.07, 0, 0, 15), V(0.09, 0.10, 0.13), "piston", 1.55),
		M("AK_HandguardUpper", "Normal", degCF(0, 0.115, -0.60, -2, 0, 0), V(0.155, 0.115, 0.60), "gearLeather", 1.72),
		M("AK_HandguardLower", "Normal", degCF(0, -0.035, -0.62), V(0.165, 0.145, 0.62), "gearLeather", 1.75),
		M("AK_HandguardRibL", "Normal", degCF(-0.083, -0.04, -0.60), V(0.02, 0.10, 0.54), "frame", 1.45),
		M("AK_HandguardRibR", "Normal", degCF(0.083, -0.04, -0.60), V(0.02, 0.10, 0.54), "frame", 1.45),
		M("AK_HandguardCap", "Normal", degCF(0, 0.02, -0.96, 0, 0, -35), V(0.17, 0.20, 0.09), "frame", 1.55),
		M("AK_Grip", "Normal", degCF(0, -0.20, 0.34, -22, 0, 0), V(0.135, 0.36, 0.175), "gearLeather", 1.7),
		M("AK_GripFingerGrooveL", "Normal", degCF(-0.065, -0.18, 0.31, -22, 0, 0), V(0.02, 0.20, 0.10), "frame", 1.4),
		M("AK_TriggerGuard", "Normal", degCF(0, -0.155, 0.10), V(0.06, 0.045, 0.28), "frame", 1.3),
		M("AK_TriggerGuardFront", "Normal", degCF(0, -0.095, 0.24, 16, 0, 0), V(0.06, 0.13, 0.05), "frame", 1.2),
		M("AK_Trigger", "Wedge", degCF(0, -0.095, 0.10, 22, 0, 0), V(0.05, 0.13, 0.055), "piston", 1.4),
		M("AK_MagRelease", "Normal", degCF(0, -0.135, -0.06), V(0.07, 0.10, 0.06), "piston", 1.2),
		M("AK_StockSleeve", "Normal", degCF(0, 0.02, 0.60), V(0.155, 0.20, 0.22), "frame", 1.5),
		M("AK_StockBody", "Normal", degCF(0, -0.035, 1.00, -8, 0, 0), V(0.14, 0.26, 0.66), "gearLeather", 1.55),
		M("AK_StockComb", "Normal", degCF(0, 0.10, 1.02, -8, 0, 0), V(0.12, 0.075, 0.60), "gearLeather", 1.45),
		M("AK_StockButtPlate", "Wedge", degCF(0, -0.055, 1.36, -8, 0, 0), V(0.15, 0.29, 0.07), "frame", 1.5),
		M("AK_StockTrapDoor", "Normal", degCF(0.072, 0.02, 1.08), V(0.02, 0.13, 0.20), "trim", 1.3),
		M("AK_SlingSwivelL", "Cylinder", cylCF("X", -0.09, -0.02, 1.20, 0, 0, 8), V(0.05, 0.055, 0.055), "piston", 1.2),
	},
	AK_Mag = {
		M("AK_MagBody1", "Normal", degCF(0, -0.08, -0.10, 12, 0, 0), V(0.125, 0.26, 0.185), "frame", 1.65),
		M("AK_MagBody2", "Normal", degCF(0, -0.30, -0.20, 22, 0, 0), V(0.125, 0.26, 0.180), "frame", 1.62),
		M("AK_MagBody3", "Normal", degCF(0, -0.52, -0.34, 28, 0, 0), V(0.125, 0.26, 0.175), "gearDark", 1.6),
		M("AK_MagBase", "Wedge", degCF(0, -0.66, -0.43, 28, 0, 0), V(0.13, 0.06, 0.20), "frame", 1.5),
		M("AK_MagRibL", "Normal", degCF(-0.065, -0.28, -0.20, 22, 0, 0), V(0.018, 0.42, 0.10), "trim", 1.35),
		M("AK_MagTopRound", "Cylinder", cylCF("Z", 0, 0.05, -0.10, 12, 0, 0), V(0.24, 0.062, 0.062), "brass", 1.5),
	},
	AK_Bolt = {
		M("AK_BoltCarrier", "Normal", degCF(0, 0.09, 0.10), V(0.115, 0.055, 0.34), "piston", 1.6),
		M("AK_BoltHandle", "Normal", degCF(0.10, 0.10, 0.22, 0, 0, 10), V(0.07, 0.05, 0.13), "piston", 1.55),
	},
	-- Desert Eagle: polygonal shroud, Picatinny rail, squared trigger guard, -20 deg grip
	Deagle = {
		M("DE_LowerFrame", "Normal", degCF(0, -0.06, -0.06), V(0.135, 0.13, 0.50), "frame", 1.75),
		M("DE_FrameDustCover", "Normal", degCF(0, -0.075, -0.30), V(0.125, 0.10, 0.20), "frame", 1.6),
		M("DE_FrontStrap", "Normal", degCF(0, -0.19, 0.10, -20, 0, 0), V(0.115, 0.20, 0.045), "gearDark", 1.55),
		M("DE_Grip", "Normal", degCF(0, -0.22, 0.13, -20, 0, 0), V(0.125, 0.34, 0.155), "gearDark", 1.72),
		M("DE_GripPanelL", "Normal", degCF(-0.068, -0.22, 0.13, -20, 0, 0), V(0.02, 0.26, 0.13), "gearLeather", 1.5),
		M("DE_GripPanelR", "Normal", degCF(0.068, -0.22, 0.13, -20, 0, 0), V(0.02, 0.26, 0.13), "gearLeather", 1.5),
		M("DE_Backstrap", "Normal", degCF(0, -0.20, 0.21, -20, 0, 0), V(0.13, 0.30, 0.05), "frame", 1.5),
		M("DE_TriggerGuard", "Normal", degCF(0, -0.13, 0.0), V(0.06, 0.045, 0.24), "frame", 1.35),
		M("DE_TriggerGuardSq", "Normal", degCF(0, -0.16, -0.12), V(0.06, 0.09, 0.045), "frame", 1.3),
		M("DE_Trigger", "Wedge", degCF(0, -0.10, 0.0, 16, 0, 0), V(0.045, 0.10, 0.05), "piston", 1.4),
		M("DE_BeaverTail", "Wedge", degCF(0, 0.0, 0.24, -28, 0, 0), V(0.13, 0.10, 0.10), "frame", 1.45),
		M("DE_ShroudL", "Normal", degCF(-0.072, 0.03, -0.34), V(0.03, 0.14, 0.42), "trim", 1.6),
		M("DE_ShroudR", "Normal", degCF(0.072, 0.03, -0.34), V(0.03, 0.14, 0.42), "trim", 1.6),
		M("DE_ShroudTop", "Normal", degCF(0, 0.105, -0.34), V(0.135, 0.03, 0.42), "trim", 1.6),
		M("DE_RailBase", "Normal", degCF(0, 0.125, -0.36), V(0.085, 0.028, 0.34), "frame", 1.5),
		M("DE_RailLug", "Normal", degCF(0, 0.145, -0.36), V(0.095, 0.018, 0.31), "piston", 1.45),
		M("DE_MuzzleRing", "Cylinder", cylCF("Z", 0, 0.035, -0.56), V(0.07, 0.125, 0.125), "piston", 1.55),
		M("DE_MuzzleCrown", "Cylinder", cylCF("Z", 0, 0.035, -0.585), V(0.04, 0.09, 0.09), "gearDark", 1.5),
		M("DE_NeonFrontSight", "Normal", degCF(0, 0.175, -0.50), V(0.028, 0.045, 0.05), "glow", 1.5),
		M("DE_TakedownLever", "Normal", degCF(-0.078, 0.0, 0.04), V(0.025, 0.07, 0.10), "piston", 1.3),
	},
	Deagle_Slide = {
		M("DE_SlideBody", "Normal", degCF(0, 0.115, -0.10), V(0.145, 0.105, 0.68), "trim", 1.82),
		M("DE_SlideRearSerr", "Normal", degCF(0, 0.115, 0.18), V(0.15, 0.10, 0.13), "frame", 1.5),
		M("DE_SlideEjectionPort", "Normal", degCF(0.075, 0.125, -0.02), V(0.02, 0.075, 0.28), "gearDark", 1.45),
		M("DE_RearSightBase", "Normal", degCF(0, 0.175, 0.20), V(0.10, 0.035, 0.055), "frame", 1.45),
		M("DE_RearSightNotchL", "Normal", degCF(-0.034, 0.195, 0.20), V(0.026, 0.03, 0.045), "piston", 1.4),
		M("DE_RearSightNotchR", "Normal", degCF(0.034, 0.195, 0.20), V(0.026, 0.03, 0.045), "piston", 1.4),
		M("DE_FrontSightBlade", "Normal", degCF(0, 0.19, -0.50), V(0.024, 0.04, 0.045), "glow", 1.5),
	},
	Deagle_Mag = {
		M("DE_MagBody", "Normal", degCF(0, -0.22, 0.13, -20, 0, 0), V(0.10, 0.28, 0.12), "frame", 1.55),
		M("DE_MagFloor", "Wedge", degCF(0, -0.365, 0.19, -20, 0, 0), V(0.11, 0.045, 0.14), "gearDark", 1.4),
	},
	FX = {
		M("FX_BulletTip", "Wedge", CFrame.identity, V(0.12, 0.12, 0.44), "brass", 4.6, "FX:bullet_tip"),
		M("FX_BulletCore", "Cylinder", CFrame.identity, V(1.10, 0.11, 0.11), "core", 4.8, "FX:bullet_core"),
		M("FX_BulletTrail", "Cylinder", CFrame.identity, V(3.50, 0.07, 0.07), "glow", 4.4, "FX:bullet_trail"),
		M("FX_FlashCore", "Ball", CFrame.identity, V(0.20, 0.20, 0.20), "core", 2.5, "FX:flash_core"),
		M("FX_FlashBrakeL", "Cylinder", CFrame.identity, V(0.55, 0.16, 0.16), "core", 2.4, "FX:flash_side_l"),
		M("FX_FlashBrakeR", "Cylinder", CFrame.identity, V(0.55, 0.16, 0.16), "core", 2.4, "FX:flash_side_r"),
		M("FX_Shell", "Cylinder", CFrame.identity, V(0.28, 0.065, 0.065), "brass", 3.2, "FX:shell"),
	},
}

local BLUEPRINT = {}
for _, boneName in ipairs(BONE_ORDER) do
	for _, spec in ipairs(MODEL_SPEC[boneName]) do
		spec.bone = boneName
		spec.weaponId = BONE_WEAPON[boneName]
		BLUEPRINT[#BLUEPRINT + 1] = spec
	end
end
local TOTAL = #BLUEPRINT

-------------------------------------------------------------------
-- WEAPONS, CONFIG & RUNTIME STATE
-------------------------------------------------------------------
local WEAPONS = {
	awp = {
		slot = 1, name = "AWP", auto = false, maxAmmo = 5,
		fireRate = 0.88, reloadTime = 2.05, equipTime = 0.50,
		fovADS = 16, hasScope = true,
		recoilPos = V(0, 0.038, 0.30),
		recoilRot = V(8.8, 1.8, 3.4),
		damage = 118, kickPitch = 0.115, kickYaw = 0.028, kickRoll = 0.055,
		sfxFire = "fire",
	},
	ak47 = {
		slot = 1, name = "AK-47", auto = true, maxAmmo = 30,
		fireRate = 0.10, reloadTime = 2.15, equipTime = 0.42,
		fovADS = 54, hasScope = false,
		recoilPos = V(0, 0.015, 0.09),
		recoilRot = V(2.2, 1.1, 1.4),
		damage = 34, kickPitch = 0.030, kickYaw = 0.014, kickRoll = 0.020,
		sfxFire = "ak_fire",
	},
	deagle = {
		slot = 2, name = "DESERT EAGLE", auto = false, maxAmmo = 7,
		fireRate = 0.24, reloadTime = 1.65, equipTime = 0.30,
		fovADS = 60, hasScope = false,
		recoilPos = V(0, 0.025, 0.14),
		recoilRot = V(6.5, 1.2, 2.2),
		damage = 62, kickPitch = 0.062, kickYaw = 0.020, kickRoll = 0.034,
		sfxFire = "deagle_fire",
	},
}

local CFG = {
	themeIdx = 1, baseFOV = 72, scopeFOV = 16, maxAmmo = 5,
	boltTime = 0.88, boltDelay = 0.16, reloadTime = 2.05, inspectTime = 3.10, equipTime = 0.50, holsterTime = 0.42,
	batchSize = 48, maxInflightBatches = 4, sendTick = 0.024, armStyle = "glove",
	bulletSpeed = 1200, bulletGravity = 0, bulletMaxDist = 2500, bulletMaxLife = 4.0,
	runSpeed = 20.0, walkSpeed = 10.5, crouchSpeed = 9.2, scopeSpeed = 8.2,
	groundAccel = 13.5, groundFriction = 8.8, stopSpeed = 6.5, airAccel = 16.0, airWishCap = 12.0,
	dollyInStuds = 2, dollyOutStuds = 25, dollyInTime = 0.16, dollyBackTime = 0.70, dollyEquipTime = 0.24,
}

local STATE = {
	alive = true, epoch = 0, blocks = {}, r6Blocks = {}, unsupportedShapes = {},
	holePool = {}, holeActive = {}, holeCarved = {},
	inFlightBatches = 0, lastSendAt = 0, avgRTT = 0, sentParts = 0, sentBatches = 0, rejectCount = 0,
	cachedTool = nil, cachedEndpoint = nil, mustEquipTool = false, checkedBackpack = false, lastEquipTry = 0,
	connections = {}, savedBToolsGuis = {},
}

local CTRL = {
	weaponId = "awp", primaryId = "awp",
	ammoByWep = { awp = 5, ak47 = 30, deagle = 7 },
	fireHeld = false, fireCooldown = 0,
	equipped = false, transition = nil, transAlpha = 0, equipSettle = 0,
	aimHold = false, aimToggle = false, aimAlpha = 0, prevScoped = false,
	ammo = 5, reloading = false, reloadTimer = 0, reloadStage = 0, reloadFromEmpty = false,
	boltTimer = 0, boltStage = 0, postShotHold = 0, inspecting = false, inspectTimer = 0, inspectVariant = 1, triggerPull = 0,
	moveVelXZ = V(), wallStuckTimer = 0, crouchHold = false, crouchToggle = false, crouching = false,
	crouchAlpha = 0, walking = false, leanAlpha = 0, inAir = false, inAirAlpha = 0, wasInAir = false,
	jumpBuffer = 0, landDip = 0, gaitPhase = 0, gaitAmp = 0, lastStepIdx = 0, lowerYaw = nil, turnStepAlpha = 0,
	timeAcc = 0, swayPitch = 0, swayYaw = 0, swayPosX = 0, swayPosY = 0, prevCamLook = nil,
	recoilPos = V(), recoilRot = V(), springPos = V(), springPosVel = V(), springRot = V(), springRotVel = V(),
	fovKick = 0, shotKickPending = false, lastLocalAimCF = nil, lastMuzzlePos = nil,
	fxTimer = 0, fxDuration = 0.06, fxMuzzlePos = V(), fxMuzzleCF = CFrame.identity, fxHitPos = V(), fxRoll = 0,
	shell = { active = false, pos = V(), vel = V(), rot = V(), angVel = V(), age = 0, maxAge = 0.85 },
	projectiles = {}, activeF3XBullet = nil,
	savedCamMode = nil, savedMinZoom = nil, savedMaxZoom = nil, savedFOV = nil, savedMouseIcon = nil, savedSens = nil,
	savedWalkSpeed = nil, savedAutoRotate = nil, savedCameraOffset = nil, savedFaceTrans = {}, savedDefaultSounds = {},
	dolly = { active = false, phase = nil, t = 0, from = 0.5, to = 0.5, dur = 0.5 }, pristineCam = nil,
	camRestored = true, moveRestored = true,
	serverBodyHidden = nil, bodyMaterialBusy = false, bodyMaterialNextAt = 0,
	rayParams = nil, rayDirty = true, currentTargetText = "", currentTargetDist = nil, currentTargetHostile = false,
	hitMarkerTimer = 0, hitMarkerHostile = false, lastDeleteNote = "", lastDeleteAt = 0,
}

-------------------------------------------------------------------
-- DUAL SOUND ENGINE (PROCEDURAL WAV SYNTH + ROBLOX/CLASSIC FALLBACK)
-------------------------------------------------------------------
local SFX = {
	folder = nil,
	mode = _G.WuzSniperSoundMode or "synth",
	synthAssets = {},
	robloxAssets = {
		fire = { id = "rbxassetid://9125402735", vol = 1.0, spd = 1.0 },
		ak_fire = { id = "rbxassetid://9125402735", vol = 0.78, spd = 1.22 },
		deagle_fire = { id = "rbxassetid://9125402735", vol = 0.92, spd = 0.82 },
		bolt_up = { id = "rbxasset://sounds/switch.mp3", vol = 0.45, spd = 1.45 },
		bolt_pull = { id = "rbxassetid://9125723211", vol = 0.50, spd = 1.10 },
		bolt_push = { id = "rbxassetid://9125723211", vol = 0.55, spd = 0.90 },
		shell_drop = { id = "rbxasset://sounds/electronicpingshort.mp3", vol = 0.25, spd = 2.10 },
		mag_out = { id = "rbxassetid://5214579647", vol = 0.65, spd = 1.15 },
		mag_in = { id = "rbxassetid://8302576808", vol = 0.75, spd = 1.05 },
		scope_in = { id = "rbxasset://sounds/clickfast.mp3", vol = 0.42, spd = 1.65 },
		scope_out = { id = "rbxasset://sounds/switch.mp3", vol = 0.36, spd = 1.25 },
		scope_zoom = { id = "rbxasset://sounds/SWITCH3.mp3", vol = 0.28, spd = 1.75 },
		equip = { id = "rbxasset://sounds/unsheath.mp3", vol = 0.50, spd = 1.15 },
		holster = { id = "rbxasset://sounds/swordslash.mp3", vol = 0.40, spd = 0.85 },
		hit = { id = "rbxassetid://9125836939", vol = 0.60, spd = 1.05 },
		kill = { id = "rbxassetid://4817809188", vol = 0.78, spd = 1.00 },
		dryfire = { id = "rbxasset://sounds/clickfast.mp3", vol = 0.48, spd = 1.95 },
		step = { id = "rbxasset://sounds/action_footsteps_plastic.mp3", vol = 0.25, spd = 1.15, tp = 0.05 },
		land = { id = "rbxasset://sounds/action_jump_land.mp3", vol = 0.42, spd = 0.95 },
	},
	classicAssets = {
		fire = { id = "rbxasset://sounds/collide.mp3", vol = 0.85, spd = 1.28 },
		ak_fire = { id = "rbxasset://sounds/collide.mp3", vol = 0.65, spd = 1.75 },
		deagle_fire = { id = "rbxasset://sounds/collide.mp3", vol = 0.80, spd = 1.45 },
		bolt_up = { id = "rbxasset://sounds/switch.mp3", vol = 0.45, spd = 1.45 },
		bolt_pull = { id = "rbxasset://sounds/clickfast.mp3", vol = 0.50, spd = 0.90 },
		bolt_push = { id = "rbxasset://sounds/snap.mp3", vol = 0.55, spd = 1.10 },
		shell_drop = { id = "rbxasset://sounds/electronicpingshort.mp3", vol = 0.25, spd = 2.10 },
		mag_out = { id = "rbxasset://sounds/button.mp3", vol = 0.50, spd = 1.25 },
		mag_in = { id = "rbxasset://sounds/metal.mp3", vol = 0.65, spd = 1.30 },
		scope_in = { id = "rbxasset://sounds/clickfast.mp3", vol = 0.42, spd = 1.65 },
		scope_out = { id = "rbxasset://sounds/switch.mp3", vol = 0.36, spd = 1.25 },
		scope_zoom = { id = "rbxasset://sounds/SWITCH3.mp3", vol = 0.28, spd = 1.75 },
		equip = { id = "rbxasset://sounds/unsheath.mp3", vol = 0.50, spd = 1.15 },
		holster = { id = "rbxasset://sounds/swordslash.mp3", vol = 0.40, spd = 0.85 },
		hit = { id = "rbxasset://sounds/electronicpingshort.mp3", vol = 0.45, spd = 1.35 },
		kill = { id = "rbxasset://sounds/flashbulb.mp3", vol = 0.60, spd = 1.25 },
		dryfire = { id = "rbxasset://sounds/clickfast.mp3", vol = 0.48, spd = 1.95 },
		step = { id = "rbxasset://sounds/action_footsteps_plastic.mp3", vol = 0.25, spd = 1.15, tp = 0.05 },
		land = { id = "rbxasset://sounds/action_jump_land.mp3", vol = 0.42, spd = 0.95 },
	},
}

local function encodeWAV(sr, dur, genFn)
	local n = math.max(64, math.floor(sr * dur))
	local dataBytes = n * 2
	local hasBuf = (type(buffer) == "table" and buffer.create and buffer.writestring and buffer.writeu32 and buffer.writeu16 and buffer.writei16 and buffer.tostring)
	local lp, rng = 0, 1337421

	local function rand()
		rng = (rng * 1664525 + 1013904223) % 4294967296
		return (rng / 2147483648) - 1
	end
	local function lowpass(x, cut)
		lp = lp + cut * (x - lp)
		return lp
	end

	if hasBuf then
		local b = buffer.create(44 + dataBytes)
		buffer.writestring(b, 0, "RIFF")
		buffer.writeu32(b, 4, 36 + dataBytes)
		buffer.writestring(b, 8, "WAVEfmt ")
		buffer.writeu32(b, 16, 16)
		buffer.writeu16(b, 20, 1)
		buffer.writeu16(b, 22, 1)
		buffer.writeu32(b, 24, sr)
		buffer.writeu32(b, 28, sr * 2)
		buffer.writeu16(b, 32, 2)
		buffer.writeu16(b, 34, 16)
		buffer.writestring(b, 36, "data")
		buffer.writeu32(b, 40, dataBytes)
		for i = 0, n - 1 do
			local s = math.clamp(genFn(i / sr, rand, lowpass), -1, 1)
			buffer.writei16(b, 44 + i * 2, math.floor(s * 32767))
		end
		return buffer.tostring(b)
	else
		local function u32(v)
			return string.char(v % 256, math.floor(v / 256) % 256, math.floor(v / 65536) % 256, math.floor(v / 16777216) % 256)
		end
		local function u16(v)
			return string.char(v % 256, math.floor(v / 256) % 256)
		end
		local out = { "RIFF", u32(36 + dataBytes), "WAVEfmt ", u32(16), u16(1), u16(1), u32(sr), u32(sr * 2), u16(2), u16(16), "data", u32(dataBytes) }
		for i = 0, n - 1 do
			local v = math.floor(math.clamp(genFn(i / sr, rand, lowpass), -1, 1) * 32767)
			if v < 0 then v += 65536 end
			out[#out + 1] = string.char(v % 256, math.floor(v / 256) % 256)
		end
		return table.concat(out)
	end
end

local function initSounds()
	local old = SoundService:FindFirstChild("WuzSniper_SFX")
	if old then pcall(function() old:Destroy() end) end
	local f = Instance.new("Folder")
	f.Name = "WuzSniper_SFX"
	f.Parent = SoundService
	SFX.folder = f

	local getAsset = getcustomasset or getsynasset
	local canSynth = (type(writefile) == "function" and type(getAsset) == "function")
	if canSynth then
		local dir = ""
		if type(makefolder) == "function" then
			pcall(function()
				if not (type(isfolder) == "function" and isfolder("WuzSniperSFX_v4")) then makefolder("WuzSniperSFX_v4") end
			end)
			if type(isfolder) ~= "function" or isfolder("WuzSniperSFX_v4") then dir = "WuzSniperSFX_v4/" end
		end

		local sr = 22050
		local specs = {
			fire = { 1.15, function(t, r, lp)
				local thump = math.sin(6.2832 * (145 * math.exp(-t * 24) + 38) * t) * math.exp(-t * 11.5) * 1.05
				local crack = r() * math.exp(-t * 52) * 1.05
				local body = lp(r(), math.max(0.025, 0.42 * math.exp(-t * 6.5))) * math.exp(-t * 4.2) * 0.95
				local echo = (t > 0.085) and (lp(r(), 0.14) * math.exp(-(t - 0.085) * 3.8) * 0.36) or 0
				local ring = (math.sin(6.2832 * 820 * t) + 0.45 * math.sin(6.2832 * 1380 * t)) * math.exp(-t * 26) * 0.13
				local mix = (thump + crack + body + echo + ring) * 1.5
				return mix / (1 + math.abs(mix) * 0.65)
			end, 1.0 },
			ak_fire = { 0.48, function(t, r, lp)
				local punch = math.sin(6.2832 * (190 * math.exp(-t * 34) + 58) * t) * math.exp(-t * 18) * 0.95
				local crack = r() * math.exp(-t * 48) * 1.1
				local body  = lp(r(), math.max(0.04, 0.50 * math.exp(-t * 9))) * math.exp(-t * 7.5) * 0.85
				local mix = (punch + crack + body) * 1.45
				return mix / (1 + math.abs(mix) * 0.6)
			end, 0.92 },
			deagle_fire = { 0.72, function(t, r, lp)
				local boom = math.sin(6.2832 * (165 * math.exp(-t * 28) + 46) * t) * math.exp(-t * 14) * 1.05
				local snap = r() * math.exp(-t * 42) * 1.15
				local ring = math.sin(6.2832 * 1120 * t) * math.exp(-t * 24) * 0.22
				local mix = (boom + snap + ring) * 1.6
				return mix / (1 + math.abs(mix) * 0.65)
			end, 1.0 },
			bolt_up = { 0.11, function(t, r)
				local click = math.sin(6.2832 * 2650 * t) * math.exp(-t * 75) * 0.55 + math.sin(6.2832 * 4100 * t) * math.exp(-t * 95) * 0.35
				return click + r() * math.exp(-t * 55) * 0.35
			end, 0.7 },
			bolt_pull = { 0.18, function(t, r, lp)
				local scrape = lp(r(), 0.25) * math.sin(math.min(1, t / 0.18) * math.pi) * 0.45
				local stop = (t > 0.11) and (math.sin(6.2832 * 1550 * (t - 0.11)) * math.exp(-(t - 0.11) * 70) * 0.65 + r() * math.exp(-(t - 0.11) * 80) * 0.4) or 0
				return scrape + stop
			end, 0.72 },
			bolt_push = { 0.20, function(t, r, lp)
				local slide = lp(r(), 0.22) * math.exp(-t * 16) * 0.32
				local lock = (t > 0.08) and (math.sin(6.2832 * 240 * math.exp(-(t - 0.08) * 30) * (t - 0.08)) * math.exp(-(t - 0.08) * 32) * 0.75 + math.sin(6.2832 * 2900 * (t - 0.08)) * math.exp(-(t - 0.08) * 75) * 0.45) or 0
				return slide + lock
			end, 0.78 },
			shell_drop = { 0.22, function(t)
				local b1 = (math.sin(6.2832 * 4420 * t) + 0.6 * math.sin(6.2832 * 6740 * t)) * math.exp(-t * 48) * 0.42
				local b2 = (t > 0.09) and ((math.sin(6.2832 * 4510 * (t - 0.09)) + 0.5 * math.sin(6.2832 * 6890 * (t - 0.09))) * math.exp(-(t - 0.09) * 58) * 0.26) or 0
				return b1 + b2
			end, 0.48 },
			mag_out = { 0.16, function(t, r, lp)
				local latch = math.sin(6.2832 * 2200 * t) * math.exp(-t * 80) * 0.55
				local slide = lp(r(), 0.18) * math.exp(-t * 15) * 0.45
				return latch + slide
			end, 0.75 },
			mag_in = { 0.21, function(t, r)
				local slap = math.sin(6.2832 * (170 * math.exp(-t * 25) + 60) * t) * math.exp(-t * 22) * 0.85
				local click = (t > 0.06) and (math.sin(6.2832 * 2700 * (t - 0.06)) * math.exp(-(t - 0.06) * 75) * 0.55) or 0
				return slap + click + r() * math.exp(-t * 36) * 0.30
			end, 0.82 },
			scope_in = { 0.055, function(t, r) return math.sin(6.2832 * 3300 * t) * math.exp(-t * 95) * 0.5 + r() * math.exp(-t * 110) * 0.22 end, 0.65 },
			scope_out = { 0.055, function(t, r) return math.sin(6.2832 * 2100 * t) * math.exp(-t * 95) * 0.45 + r() * math.exp(-t * 110) * 0.2 end, 0.6 },
			scope_zoom = { 0.04, function(t) return math.sin(6.2832 * 4200 * t) * math.exp(-t * 130) * 0.45 end, 0.5 },
			equip = { 0.24, function(t, r, lp)
				local cloth = lp(r(), 0.16) * math.sin(math.min(1, t / 0.24) * math.pi) * 0.42
				local clink = (t > 0.12) and (math.sin(6.2832 * 1950 * (t - 0.12)) * math.exp(-(t - 0.12) * 55) * 0.45) or 0
				return cloth + clink
			end, 0.72 },
			holster = { 0.20, function(t, r, lp) return lp(r(), 0.14) * math.exp(-t * 12) * 0.48 + math.sin(6.2832 * 1450 * t) * math.exp(-t * 60) * 0.25 end, 0.68 },
			hit = { 0.08, function(t) return (math.sin(6.2832 * 1850 * t) + 0.5 * math.sin(6.2832 * 3200 * t)) * math.exp(-t * 58) * 0.65 end, 0.72 },
			kill = { 0.16, function(t, r) return (math.sin(6.2832 * 1240 * t) + 0.7 * math.sin(6.2832 * 2480 * t)) * math.exp(-t * 24) * 0.75 + r() * math.exp(-t * 70) * 0.25 end, 0.85 },
			dryfire = { 0.055, function(t, r) return math.sin(6.2832 * 2900 * t) * math.exp(-t * 90) * 0.65 + r() * math.exp(-t * 100) * 0.25 end, 0.65 },
			step = { 0.10, function(t, r, lp) return math.sin(6.2832 * 95 * math.exp(-t * 35) * t) * math.exp(-t * 34) * 0.75 + lp(r(), 0.15) * math.exp(-t * 42) * 0.45 end, 0.55 },
			land = { 0.16, function(t, r, lp) return math.sin(6.2832 * 78 * math.exp(-t * 22) * t) * math.exp(-t * 20) * 0.88 + lp(r(), 0.18) * math.exp(-t * 24) * 0.55 end, 0.7 },
		}

		local allOk = true
		for name, sp in pairs(specs) do
			local path = dir .. "WuzSniper_v4_" .. name .. ".wav"
			local fileReady = (type(isfile) == "function" and isfile(path))
			if not fileReady then
				fileReady = pcall(writefile, path, encodeWAV(sr, sp[1], sp[2]))
			end
			if fileReady then
				local okA, assetId = pcall(getAsset, path)
				if okA and type(assetId) == "string" and assetId ~= "" then
					SFX.synthAssets[name] = { id = assetId, vol = sp[3], spd = 1.0 }
				else
					allOk = false; break
				end
			else
				allOk = false; break
			end
		end
		if not allOk then SFX.synthAssets = {} end
	end

	if SFX.mode == "synth" and not next(SFX.synthAssets) then
		SFX.mode = "roblox"
	end
end

local function playSFX(name, volMul, pitchMul)
	if _G.WuzSniperMute or not SFX.folder then return end
	local bank = (SFX.mode == "synth" and SFX.synthAssets[name] and SFX.synthAssets)
		or (SFX.mode == "roblox" and SFX.robloxAssets)
		or SFX.classicAssets
	local info = bank[name] or SFX.classicAssets[name]
	if not info then return end

	local s = Instance.new("Sound")
	s.Name = "SFX_" .. name
	s.SoundId = info.id
	s.Volume = math.clamp((info.vol or 0.7) * (volMul or 1) * (tonumber(_G.WuzSniperVolume) or 0.85), 0, 3)
	s.PlaybackSpeed = math.clamp((info.spd or 1) * (pitchMul or 1), 0.3, 3.0)
	if info.tp then s.TimePosition = info.tp end
	s.Parent = SFX.folder
	s:Play()
	Debris:AddItem(s, 3.0)
end

local function muteDefaultFootsteps(hrp, mute)
	if not hrp then return end
	for _, n in ipairs({ "Running", "Jumping", "Landing", "FreeFalling" }) do
		local s = hrp:FindFirstChild(n)
		if s and s:IsA("Sound") then
			if mute then
				if CTRL.savedDefaultSounds[s] == nil then CTRL.savedDefaultSounds[s] = s.Volume end
				s.Volume = 0
			elseif CTRL.savedDefaultSounds[s] ~= nil then
				s.Volume = CTRL.savedDefaultSounds[s]
				CTRL.savedDefaultSounds[s] = nil
			end
		end
	end
end

-------------------------------------------------------------------
-- CHARACTER HELPERS, PAINT, HOLE POOL, SCAN & CALIBRATION
-------------------------------------------------------------------
local function getChar() return plr.Character end

local function getCharParts(c)
	if not c then return nil end
	local hrp = c:FindFirstChild("HumanoidRootPart")
	local hum = c:FindFirstChildOfClass("Humanoid")
	local torso = c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso")
	local head = c:FindFirstChild("Head")
	local realParts = {}
	for _, inst in ipairs(c:GetDescendants()) do
		if inst:IsA("BasePart") and inst ~= hrp and inst.Name ~= "WuzSniper" and not inst:FindFirstAncestorOfClass("Tool") then
			realParts[#realParts + 1] = inst
		end
	end
	return { hrp = hrp, hum = hum, torso = torso, head = head, realParts = realParts }
end

local function getAvatarArmColors()
	local c = getChar()
	local bc = c and c:FindFirstChildOfClass("BodyColors")
	local aL = c and (c:FindFirstChild("Left Arm") or c:FindFirstChild("LeftLowerArm"))
	local aR = c and (c:FindFirstChild("Right Arm") or c:FindFirstChild("RightLowerArm"))
	return {
		skinL = (bc and bc.LeftArmColor3) or (aL and aL.Color) or Color3.fromRGB(232, 184, 146),
		skinR = (bc and bc.RightArmColor3) or (aR and aR.Color) or Color3.fromRGB(232, 184, 146),
	}
end

local function getF3XTool()
	if STATE.cachedTool and STATE.cachedTool:IsDescendantOf(game) then return STATE.cachedTool end
	local c = getChar()
	local bp = plr:FindFirstChild("Backpack")
	local t = (c and c:FindFirstChild("Building Tools")) or (bp and bp:FindFirstChild("Building Tools"))
	STATE.cachedTool = t
	STATE.cachedEndpoint = nil
	return t
end

local function suppressBToolsUI(hide)
	local pg = plr:FindFirstChild("PlayerGui")
	if not pg then return end
	if hide then
		for _, g in ipairs(pg:GetChildren()) do
			if g:IsA("ScreenGui") then
				local n = string.lower(g.Name)
				if string.find(n, "btools", 1, true) or string.find(n, "f3x", 1, true) or string.find(n, "building", 1, true) then
					if STATE.savedBToolsGuis[g] == nil then STATE.savedBToolsGuis[g] = g.Enabled end
					g.Enabled = false
				end
			end
		end
	else
		for g, was in pairs(STATE.savedBToolsGuis) do
			if g and g.Parent then g.Enabled = was end
		end
		STATE.savedBToolsGuis = {}
	end
end

local function getF3XEndpoint(allowEquip)
	local t = getF3XTool()
	if not t then return nil end
	local c = getChar()
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if allowEquip and STATE.mustEquipTool and c and hum and t.Parent ~= c then
		local now = os.clock()
		if now - STATE.lastEquipTry >= 0.35 then
			STATE.lastEquipTry = now
			pcall(function() hum:EquipTool(t) end)
		end
	end
	local handle = t:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then handle.LocalTransparencyModifier = 1 end
	if STATE.cachedEndpoint and STATE.cachedEndpoint:IsDescendantOf(t) then return STATE.cachedEndpoint end
	local api = t:FindFirstChild("SyncAPI")
	local ep = api and api:FindFirstChild("ServerEndpoint")
	STATE.cachedEndpoint = ep
	return ep
end

local function resolveBlockColor(b, theme, armCols)
	if b.role == "sleeveL" or b.role == "sleeveR" then
		return (CFG.armStyle == "pure") and ((b.role == "sleeveL") and armCols.skinL or armCols.skinR) or theme.gearCloth
	elseif b.role == "skinL" then
		return (CFG.armStyle == "pure") and armCols.skinL or theme.gearCloth:Lerp(armCols.skinL, 0.35)
	elseif b.role == "skinR" then
		return (CFG.armStyle == "pure") and armCols.skinR or theme.gearCloth:Lerp(armCols.skinR, 0.35)
	elseif b.role == "glove" then
		return (CFG.armStyle == "pure") and armCols.skinL or theme.gearDark
	end
	return theme[b.role] or theme.armor
end

local function resolveBlockMaterial(b)
	if b.role == "glow" or b.role == "core" or b.role == "visor" then
		return Enum.Material.Neon
	elseif b.role == "optic" then
		return Enum.Material.Glass
	elseif b.role == "piston" or b.role == "trim" or b.role == "brass" then
		return Enum.Material.Metal
	elseif b.role == "gearCloth" or b.role == "sleeveL" or b.role == "sleeveR" then
		return Enum.Material.Fabric
	elseif b.role == "gearDark" or b.role == "glove" or b.role == "gearLeather" or b.role == "armor" then
		return Enum.Material.Plastic
	end
	return Enum.Material.SmoothPlastic
end

local function isFxBlockActive(b)
	if not b.fxType then return true end
	if b.fxType == "flash_core" or b.fxType == "flash_side_l" or b.fxType == "flash_side_r" then
		return CTRL.fxTimer > 0.002
	elseif b.fxType == "shell" then
		return CTRL.shell.active
	else
		return (CTRL.activeF3XBullet ~= nil and CTRL.activeF3XBullet.alive)
	end
end

local function isWeaponBlockVisible(b)
	if not b.weaponId then return true end
	if CTRL.equipped or CTRL.transition ~= nil then
		return b.weaponId == CTRL.weaponId
	end
	return b.weaponId == CTRL.primaryId
end

local function desiredFxTransparency(b)
	if not isFxBlockActive(b) then return 1 end
	if b.fxType == "bullet_trail" then return 0.45 end
	if b.fxType == "flash_side_l" or b.fxType == "flash_side_r" then return 0.15 end
	return 0
end

local function desiredBlockTransparency(b)
	if b.fxType then return desiredFxTransparency(b) end
	if b.weaponId and not isWeaponBlockVisible(b) then return 1 end
	if b.role == "optic" then return 0.18 end
	return 0
end

local function paintAll(themeIdx)
	if themeIdx then CFG.themeIdx = ((themeIdx - 1) % #THEMES) + 1 end
	local theme = THEMES[CFG.themeIdx]
	local armCols = getAvatarArmColors()
	local ep = getF3XEndpoint(true)
	if not ep then return end

	local colorItems, matItems, colItems = {}, {}, {}
	for i = 1, TOTAL do
		local b = STATE.blocks[i]
		if b and b.part and b.part.Parent then
			local col = resolveBlockColor(b, theme, armCols)
			b.part.Color = col
			colorItems[#colorItems + 1] = { Part = b.part, Color = col }

			local mat = resolveBlockMaterial(b)
			local wantTrans = desiredBlockTransparency(b)
			b.serverTrans = wantTrans
			b.part.Material = mat
			b.part.Transparency = wantTrans
			matItems[#matItems + 1] = { Part = b.part, Material = mat, Transparency = wantTrans }
			colItems[#colItems + 1] = { Part = b.part, CanCollide = false }
		end
	end
	if #colorItems > 0 then task.spawn(function() pcall(function() ep:InvokeServer("SyncColor", colorItems) end) end) end
	if #matItems > 0 then task.spawn(function() pcall(function() ep:InvokeServer("SyncMaterial", matItems) end) end) end
	if #colItems > 0 then task.spawn(function() pcall(function() ep:InvokeServer("SyncCollision", colItems) end) end) end
end

local HOLE_HIDDEN_CF = CFrame.new(0, -5000, 0)
local HOLE_RADIUS_BY_WEP = { awp = 0.55, deagle = 0.38, ak47 = 0.30 }
local HOLE_POOL_SIZE = 48

local function syncHoleBatch(ep, mode, list)
	if ep and #list > 0 then task.spawn(function() pcall(function() ep:InvokeServer(mode, list) end) end) end
end

local function spawnHoleParts(ep, count, out)
	for i = 1, count, 12 do
		local n, done = math.min(12, count - i + 1), 0
		for _ = 1, n do
			task.spawn(function()
				local ok, p = pcall(function() return ep:InvokeServer("CreatePart", "Normal", HOLE_HIDDEN_CF, workspace) end)
				if ok and typeof(p) == "Instance" and p:IsA("BasePart") then p.Name = "__WuzCarvePool"; out[#out + 1] = p end
				done += 1
			end)
		end
		while done < n do task.wait() end
	end
end

local function initHolePool(ep)
	if not ep then return end
	for _, p in ipairs(workspace:GetChildren()) do
		if p.Name == "__WuzCarvePool" and p:IsA("BasePart") and #STATE.holePool < HOLE_POOL_SIZE then STATE.holePool[#STATE.holePool + 1] = p end
	end
	spawnHoleParts(ep, HOLE_POOL_SIZE - #STATE.holePool, STATE.holePool)
	local a, c, m = {}, {}, {}
	for _, p in ipairs(STATE.holePool) do
		a[#a + 1], c[#c + 1], m[#m + 1] = { Part = p, Anchored = true }, { Part = p, CanCollide = false }, { Part = p, Transparency = 1 }
	end
	syncHoleBatch(ep, "SyncAnchor", a); syncHoleBatch(ep, "SyncCollision", c); syncHoleBatch(ep, "SyncMaterial", m)
end

local function refreshRayParams()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = false
	params.IgnoreWater = true
	local ignore = {}
	local c = getChar()
	if c then ignore[#ignore + 1] = c end
	for i = 1, TOTAL do
		local b = STATE.blocks[i]
		if b and b.part then ignore[#ignore + 1] = b.part end
	end
	params.FilterDescendantsInstances = ignore
	CTRL.rayParams = params
	CTRL.rayDirty = false
end

local function makeBlockRecord(idx, p, bp)
	return {
		id = idx, part = p, bone = bp.bone, weaponId = bp.weaponId, name = bp.name, shape = bp.shape, role = bp.role, prio = bp.prio,
		isArm = bp.isArm, isBody = bp.isBody, isHead = bp.isHead, fxType = bp.fxType,
		localCF = bp.cf, localSize = bp.sz, serverCF = p.CFrame, serverSize = p.Size, serverTrans = p.Transparency,
		targetCF = p.CFrame, targetSize = bp.sz, inTransit = false, matInTransit = false, failCount = 0, retryAt = 0, lastSentAt = 0,
	}
end

local function createPartWithShape(ep, shape, cf)
	local targetShape = STATE.unsupportedShapes[shape] and "Normal" or shape
	local ok, p = pcall(function() return ep:InvokeServer("CreatePart", targetShape, cf, workspace) end)
	if ok and typeof(p) == "Instance" and p:IsA("BasePart") then return p, targetShape end
	if targetShape ~= "Normal" then
		STATE.unsupportedShapes[shape] = true
		local ok2, p2 = pcall(function() return ep:InvokeServer("CreatePart", "Normal", cf, workspace) end)
		if ok2 and typeof(p2) == "Instance" and p2:IsA("BasePart") then return p2, "Normal" end
	end
	return nil, nil
end

local function calibrateAll(ep)
	local anchorItems, sizeItems = {}, {}
	for i = 1, TOTAL do
		local b = STATE.blocks[i]
		if b and b.part and b.part.Parent then
			if not b.part.Anchored then anchorItems[#anchorItems + 1] = { Part = b.part, Anchored = true } end
			if (b.part.Size - b.localSize).Magnitude > 0.03 then
				sizeItems[#sizeItems + 1] = { block = b, item = { Part = b.part, Size = b.localSize, CFrame = b.part.CFrame } }
			end
		end
	end
	if #anchorItems > 0 then pcall(function() ep:InvokeServer("SyncAnchor", anchorItems) end) end
	for start = 1, #sizeItems, CFG.batchSize do
		local lot, entries = {}, {}
		for k = start, math.min(start + CFG.batchSize - 1, #sizeItems) do
			lot[#lot + 1] = sizeItems[k].item
			entries[#entries + 1] = sizeItems[k]
		end
		local ok, res = pcall(function() return ep:InvokeServer("SyncResize", lot) end)
		if ok and res ~= false then
			for _, e in ipairs(entries) do e.block.serverSize = e.item.Size; e.block.part.Size = e.item.Size end
		end
	end
end

local function buildOrScan()
	local c = getChar()
	local hrp = c and (c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart", 5))
	local tool = getF3XTool()
	assert(c and hrp, "Character not found.")
	assert(tool, "'Building Tools' (F3X) not found in Backpack or Character!")
	local ep = getF3XEndpoint(false)
	assert(ep, "SyncAPI.ServerEndpoint not found inside Building Tools!")

	local byIdx, freeByShape = {}, {}
	for _, p in ipairs(workspace:GetChildren()) do
		if p.Name == "WuzSniper" and p:IsA("BasePart") then
			local idx = p:GetAttribute("WuzSniperIdx")
			local sh = p:GetAttribute("WuzSniperShape") or "Normal"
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
		if tool.Parent ~= c then
			local probeOk = false
			local existing = next(byIdx) and byIdx[next(byIdx)]
			if not existing then
				for _, list in pairs(freeByShape) do if list[1] then existing = list[1]; break end end
			end
			if existing then
				local ok, res = pcall(function() return ep:InvokeServer("SyncColor", { { Part = existing, Color = existing.Color } }) end)
				if ok and res ~= false then probeOk = true end
			else
				local ok, p = pcall(function() return ep:InvokeServer("CreatePart", "Normal", hrp.CFrame * C(0, 4, -8), workspace) end)
				if ok and typeof(p) == "Instance" and p:IsA("BasePart") then
					probeOk = true; p.Name = "WuzSniper"; p:SetAttribute("WuzSniperShape", "Normal")
					freeByShape["Normal"] = freeByShape["Normal"] or {}
					table.insert(freeByShape["Normal"], p)
				end
			end
			if not probeOk then
				STATE.mustEquipTool = true
				local hum = c:FindFirstChildOfClass("Humanoid")
				if hum then
					pcall(function() hum:EquipTool(tool) end)
					local t0 = os.clock()
					while tool.Parent ~= c and os.clock() - t0 < 1.8 do task.wait() end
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
		local p = byIdx[i] or (pool and table.remove(pool))
		if p then
			p:SetAttribute("WuzSniperIdx", i); p:SetAttribute("WuzSniperShape", bp.shape)
			STATE.blocks[i] = makeBlockRecord(i, p, bp)
		else
			missing[#missing + 1] = i
		end
	end

	if #missing > 0 then
		local spawnBase = hrp.CFrame * C(0, 3, -8)
		for _ = 1, 5 do
			if #missing == 0 or _G.WuzSniperStop then break end
			local nextMissing = {}
			for start = 1, #missing, 5 do
				local n = math.min(5, #missing - start + 1)
				local done = 0
				for k = 0, n - 1 do
					local idx = missing[start + k]
					local bp = BLUEPRINT[idx]
					task.spawn(function()
						local cf = spawnBase * C((idx % 8) * 1.2, math.floor((idx % 32) / 8) * 1.2, 0)
						local p, actualShape = createPartWithShape(ep, bp.shape, cf)
						if p then
							p.Name = "WuzSniper"; p:SetAttribute("WuzSniperIdx", idx); p:SetAttribute("WuzSniperShape", actualShape)
							STATE.blocks[idx] = makeBlockRecord(idx, p, bp)
						else
							nextMissing[#nextMissing + 1] = idx
						end
						done += 1
					end)
				end
				while done < n do task.wait() end
				task.wait(0.04)
			end
			missing = nextMissing
		end
	end

	local unusedParts = {}
	for _, list in pairs(freeByShape) do
		for _, p in ipairs(list) do unusedParts[#unusedParts + 1] = p end
	end
	if #unusedParts > 0 then task.spawn(function() pcall(function() ep:InvokeServer("Remove", unusedParts) end) end) end

	local count = 0
	for i = 1, TOTAL do if STATE.blocks[i] then count += 1 end end
	calibrateAll(ep)
	task.spawn(initHolePool, ep)
	paintAll(CFG.themeIdx)
	CTRL.rayDirty = true
	return count
end

-------------------------------------------------------------------
-- CUSTOM MOVEMENT ENGINE (CS:GO ACCEL, COUNTER-STRAFE, CROUCH, LEAN, AIR-STRAFE)
-------------------------------------------------------------------
local function saveAndSetupMovement(parts)
	if not parts or not parts.hum then return end
	if CTRL.moveRestored then
		CTRL.savedWalkSpeed = parts.hum.WalkSpeed
		CTRL.savedAutoRotate = parts.hum.AutoRotate
		CTRL.savedCameraOffset = parts.hum.CameraOffset
		CTRL.moveRestored = false
	end
	parts.hum.AutoRotate = false
end

local function restoreMovement()
	if CTRL.moveRestored then return end
	CTRL.moveRestored = true
	local c = getChar()
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local hrp = c and c:FindFirstChild("HumanoidRootPart")
	if hum then
		if CTRL.savedWalkSpeed ~= nil then hum.WalkSpeed = CTRL.savedWalkSpeed end
		if CTRL.savedAutoRotate ~= nil then hum.AutoRotate = CTRL.savedAutoRotate end
		if CTRL.savedCameraOffset ~= nil then hum.CameraOffset = CTRL.savedCameraOffset end
	end
	muteDefaultFootsteps(hrp, false)
end

local function getMoveWishDir(cam, hum)
	if UIS:GetFocusedTextBox() or GuiService.MenuIsOpen then return V() end
	local f = (UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
	local r = (UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
	if f ~= 0 or r ~= 0 then
		local flatLook = V(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
		flatLook = (flatLook.Magnitude < 1e-4) and V(0, 0, -1) or flatLook.Unit
		local flatRight = V(-flatLook.Z, 0, flatLook.X)
		local dir = flatLook * f + flatRight * r
		return (dir.Magnitude > 1e-4) and dir.Unit or V()
	end
	if hum and hum.MoveDirection.Magnitude > 0.01 then
		local md = V(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
		return (md.Magnitude > 1e-4) and md.Unit or V()
	end
	return V()
end

local function stepCustomMovement(dt, cam, parts)
	local hum, hrp = parts.hum, parts.hrp
	saveAndSetupMovement(parts)
	muteDefaultFootsteps(hrp, _G.WuzSniperCustomMove)

	local typing = (UIS:GetFocusedTextBox() ~= nil or GuiService.MenuIsOpen)
	local wantCrouch = not typing and (CTRL.crouchHold or CTRL.crouchToggle)
	CTRL.crouch = wantCrouch
	CTRL.crouching = wantCrouch
	CTRL.walking = not typing and UIS:IsKeyDown(Enum.KeyCode.LeftShift) and not wantCrouch
	local leanTarget = (not typing) and ((UIS:IsKeyDown(Enum.KeyCode.X) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.Z) and 1 or 0)) or 0

	CTRL.crouchAlpha += ((wantCrouch and 1 or 0) - CTRL.crouchAlpha) * (1 - math.exp(-15 * dt))
	CTRL.leanAlpha += (leanTarget - CTRL.leanAlpha) * (1 - math.exp(-13 * dt))
	CTRL.landDip = math.max(0, CTRL.landDip - dt * 3.6)
	if CTRL.jumpBuffer > 0 then CTRL.jumpBuffer = math.max(0, CTRL.jumpBuffer - dt) end

	local hState = hum:GetState()
	local isAir = (hState == Enum.HumanoidStateType.Freefall or hState == Enum.HumanoidStateType.Jumping)
	CTRL.inAir = isAir
	if CTRL.wasInAir and not isAir then
		local impact = math.clamp(math.abs(hrp.AssemblyLinearVelocity.Y) / 48, 0.25, 1.0)
		CTRL.landDip = impact
		CTRL.springPosVel += V(0, -impact * 1.15, 0)
		playSFX("land", 0.35 + impact * 0.65, 0.94 + math.random() * 0.12)
	end
	CTRL.wasInAir = isAir
	CTRL.inAirAlpha += ((isAir and 1 or 0) - CTRL.inAirAlpha) * (1 - math.exp(-14 * dt))

	if not _G.WuzSniperCustomMove then
		local v = hrp.AssemblyLinearVelocity
		CTRL.moveVelXZ = V(v.X, 0, v.Z)
		hum.AutoRotate = true
		return
	end

	local maxSpd = CFG.runSpeed
	if wantCrouch then maxSpd = CFG.crouchSpeed elseif CTRL.walking then maxSpd = CFG.walkSpeed end
	if CTRL.equipped and CTRL.aimAlpha > 0.5 then maxSpd = math.min(maxSpd, CFG.scopeSpeed) end

	local wishDir = getMoveWishDir(cam, hum)
	local actualVelXZ = V(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)

	if not isAir then
		local spd = CTRL.moveVelXZ.Magnitude
		if spd > 0.01 then
			local drop = math.max(spd, CFG.stopSpeed) * CFG.groundFriction * dt
			CTRL.moveVelXZ *= math.max(0, spd - drop) / spd
		end
		if wishDir.Magnitude > 0.01 then
			local curSpd = CTRL.moveVelXZ:Dot(wishDir)
			local addSpd = maxSpd - curSpd
			if addSpd > 0 then
				local boost = (curSpd < -0.5) and 1.55 or 1.0
				CTRL.moveVelXZ += wishDir * math.min(CFG.groundAccel * boost * maxSpd * dt, addSpd)
			end
		end
		if CTRL.moveVelXZ.Magnitude > 3.0 and actualVelXZ.Magnitude < CTRL.moveVelXZ.Magnitude * 0.35 then
			CTRL.wallStuckTimer += dt
			if CTRL.wallStuckTimer > 0.12 then CTRL.moveVelXZ = CTRL.moveVelXZ:Lerp(actualVelXZ, 0.5) end
		else
			CTRL.wallStuckTimer = 0
		end
		local spdOut = CTRL.moveVelXZ.Magnitude
		if spdOut > 0.08 then
			hum.WalkSpeed = spdOut
			hum:Move(CTRL.moveVelXZ / spdOut, false)
		else
			hum.WalkSpeed = 0
			hum:Move(V(), false)
		end
		if CTRL.jumpBuffer > 0 then
			CTRL.jumpBuffer = 0
			hum.Jump = true
			playSFX("equip", 0.30, 1.35)
		end
	else
		if wishDir.Magnitude > 0.01 then
			local curSpd = CTRL.moveVelXZ:Dot(wishDir)
			local addSpd = math.min(maxSpd, CFG.airWishCap) - curSpd
			if addSpd > 0 then CTRL.moveVelXZ += wishDir * math.min(CFG.airAccel * maxSpd * dt, addSpd) end
		end
		hrp.AssemblyLinearVelocity = V(CTRL.moveVelXZ.X, hrp.AssemblyLinearVelocity.Y, CTRL.moveVelXZ.Z)
	end

	local flatLook = V(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	flatLook = (flatLook.Magnitude > 1e-4) and flatLook.Unit or V(0, 0, -1)
	local camYaw = math.atan2(-flatLook.X, -flatLook.Z)
	local targetHrpYaw = (CTRL.equipped or CTRL.transition == "equip" or CTRL.moveVelXZ.Magnitude <= 1.2)
		and camYaw or math.atan2(-CTRL.moveVelXZ.X, -CTRL.moveVelXZ.Z)
	local hrpLook = V(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
	local curHrpYaw = (hrpLook.Magnitude > 1e-4) and math.atan2(-hrpLook.X, -hrpLook.Z) or targetHrpYaw
	local diffYaw = math.atan2(math.sin(targetHrpYaw - curHrpYaw), math.cos(targetHrpYaw - curHrpYaw))
	local rotAlpha = CTRL.equipped and (1 - math.exp(-22 * dt)) or (1 - math.exp(-10 * dt))
	hrp.CFrame = C(hrp.Position) * CFrame.Angles(0, curHrpYaw + diffYaw * rotAlpha, 0)
	hum.CameraOffset = V(CTRL.leanAlpha * 0.78, -1.24 * CTRL.crouchAlpha - CTRL.landDip * 0.36, 0)
end

-------------------------------------------------------------------
-- UNIFIED 2-BONE IK + REALISTIC CS:GO OPERATOR RIG + SHELL PHYSICS
-------------------------------------------------------------------
local function stepSpringV3(pos, vel, target, stiffness, damping, dt)
	local force = (target - pos) * stiffness - vel * damping
	vel = vel + force * dt
	pos = pos + vel * dt
	return pos, vel
end

local function solveTwoBoneIK(rootPos, targetPos, bendHintDir, L1, L2, anchorAtTarget)
	local delta = targetPos - rootPos
	local rawDist = delta.Magnitude
	local fwdDir = (rawDist > 1e-4) and (delta / rawDist) or V(0, -1, 0)
	local bendDir = bendHintDir - fwdDir * bendHintDir:Dot(fwdDir)
	if bendDir.Magnitude < 1e-4 then bendDir = fwdDir:Cross((math.abs(fwdDir.Y) < 0.9) and Vector3.yAxis or Vector3.xAxis) end
	bendDir = bendDir.Unit

	local d = math.clamp(rawDist, math.abs(L1 - L2) + 0.05, (L1 + L2) * 0.996)
	local cosA = math.clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)
	local jointPos = rootPos + fwdDir * (L1 * cosA) + bendDir * (L1 * math.sqrt(math.max(0, 1 - cosA * cosA)))

	local upperDir = jointPos - rootPos
	upperDir = (upperDir.Magnitude > 1e-4) and upperDir.Unit or fwdDir
	local sideVec = upperDir:Cross(bendDir)
	sideVec = (sideVec.Magnitude > 1e-4) and sideVec.Unit or Vector3.xAxis
	local upperCF = CFrame.lookAt(rootPos, rootPos + upperDir, sideVec:Cross(upperDir).Unit)

	local foreVec = targetPos - jointPos
	local foreDir = (foreVec.Magnitude > 1e-4) and foreVec.Unit or fwdDir
	local lowerOrigin = anchorAtTarget and (targetPos - foreDir * L2) or jointPos
	local lowerCF = CFrame.lookAt(lowerOrigin, lowerOrigin + foreDir, sideVec:Cross(foreDir).Unit)
	return upperCF, lowerCF, lowerOrigin + foreDir * L2
end

local function computeHolsterCF(torsoCF)
	return torsoCF * C(0.06, 0.72, 0.54) * CFrame.Angles(0, 0, math.rad(46)) * CFrame.Angles(0, math.rad(-90), 0)
end

local function ejectShell(rifleCF)
	local sh = CTRL.shell
	sh.active = true
	sh.age = 0
	sh.bounced = false
	sh.dropSoundPlayed = false
	sh.pos = rifleCF:PointToWorldSpace(V(0.14, 0.14, -0.06))
	sh.vel = rifleCF:VectorToWorldSpace(V(7.4 + math.random() * 2.4, 5.4 + math.random() * 1.4, 2.1 + math.random() * 1.4)) + CTRL.moveVelXZ * 0.45
	sh.rot = V(math.random() * 3.14, math.random() * 3.14, math.random() * 3.14)
	sh.angVel = V(16 + math.random() * 12, (math.random() - 0.5) * 28, 12 + math.random() * 12)
end

local function stepShell(dt)
	local sh = CTRL.shell
	if not sh.active then return end
	sh.age += dt
	if sh.age >= sh.maxAge then sh.active = false; return end
	sh.vel += V(0, -34 * dt, 0)
	local stepV = sh.vel * dt
	if not sh.bounced and sh.age > 0.10 and stepV.Magnitude > 1e-4 then
		if CTRL.rayDirty or not CTRL.rayParams then refreshRayParams() end
		local hit = workspace:Raycast(sh.pos, stepV + V(0, -0.06, 0), CTRL.rayParams)
		if hit then
			sh.pos = hit.Position + hit.Normal * 0.04
			local vDot = sh.vel:Dot(hit.Normal)
			if vDot < 0 then sh.vel -= hit.Normal * (1.35 * vDot) end
			sh.vel *= 0.52
			sh.angVel *= 0.38
			sh.bounced = true
			if not sh.dropSoundPlayed then
				sh.dropSoundPlayed = true
				playSFX("shell_drop", 0.75, 0.94 + math.random() * 0.12)
			end
		else
			sh.pos += stepV
		end
	else
		sh.pos += stepV
	end
	if not sh.dropSoundPlayed and sh.age >= 0.46 then
		sh.dropSoundPlayed = true
		playSFX("shell_drop", 0.45, 0.92 + math.random() * 0.14)
	end
	sh.rot += sh.angVel * dt
end

local function evaluateRig(dt, cam, parts)
	local t, hrp, hum, camCF = CTRL.timeAcc, parts.hrp, parts.hum, cam.CFrame
	local floorOffset = (hum.RigType == Enum.HumanoidRigType.R15) and (hrp.Size.Y * 0.5 + hum.HipHeight) or (hrp.Size.Y * 0.5 + 2.0)
	local groundPos = hrp.Position - V(0, floorOffset, 0)

	local flatCamLook = V(camCF.LookVector.X, 0, camCF.LookVector.Z)
	flatCamLook = (flatCamLook.Magnitude > 1e-4) and flatCamLook.Unit or V(0, 0, -1)
	local camYaw = math.atan2(-flatCamLook.X, -flatCamLook.Z)
	local camPitch = math.asin(math.clamp(camCF.LookVector.Y, -0.98, 0.98))

	local speed = CTRL.moveVelXZ.Magnitude
	CTRL.gaitAmp += (math.clamp(speed / CFG.runSpeed, 0, 1.3) - CTRL.gaitAmp) * (1 - math.exp(-12 * dt))
	if CTRL.gaitAmp > 0.02 and not CTRL.inAir then
		CTRL.gaitPhase += dt * (6.2 + CTRL.gaitAmp * 5.2)
		local stepIdx = math.floor(CTRL.gaitPhase / math.pi)
		if stepIdx ~= CTRL.lastStepIdx then
			CTRL.lastStepIdx = stepIdx
			if speed > 2.2 then
				local stepVol = CTRL.walking and 0.14 or (CTRL.crouching and 0.22 or 0.65)
				playSFX("step", stepVol, 0.92 + math.random() * 0.16)
			end
		end
	end

	local armed = (CTRL.equipped or CTRL.transition == "equip")
	local desiredUpperYaw = (not CTRL.equipped and CTRL.transition == nil and speed > 1.2)
		and math.atan2(-CTRL.moveVelXZ.X, -CTRL.moveVelXZ.Z) or camYaw
	if CTRL.lowerYaw == nil then CTRL.lowerYaw = desiredUpperYaw end
	local yawDelta = math.atan2(math.sin(desiredUpperYaw - CTRL.lowerYaw), math.cos(desiredUpperYaw - CTRL.lowerYaw))
	if speed > 0.8 or math.abs(yawDelta) > math.rad(32) then
		CTRL.lowerYaw += yawDelta * (1 - math.exp(-11.5 * dt))
		if speed <= 0.8 then CTRL.turnStepAlpha = math.min(1, CTRL.turnStepAlpha + dt * 5.5) end
	else
		CTRL.turnStepAlpha = math.max(0, CTRL.turnStepAlpha - dt * 5.0)
	end
	local bladeYaw = armed and math.rad(22) or 0
	local lowerRelTwist = math.atan2(math.sin(desiredUpperYaw - CTRL.lowerYaw), math.cos(desiredUpperYaw - CTRL.lowerYaw)) + bladeYaw

	local pelvisHeight = 2.68 - 1.24 * CTRL.crouchAlpha - (1 - CTRL.inAirAlpha) * math.abs(math.sin(CTRL.gaitPhase)) * 0.11 * CTRL.gaitAmp - CTRL.landDip * 0.30
	local hipRoll = (1 - CTRL.inAirAlpha) * math.sin(CTRL.gaitPhase) * 0.048 * CTRL.gaitAmp
	local pelvisCF = C(groundPos.X, groundPos.Y + pelvisHeight, groundPos.Z)
		* CFrame.Angles(0, CTRL.lowerYaw, 0) * C(CTRL.leanAlpha * 0.26, 0, 0) * CFrame.Angles(0, 0, hipRoll)

	local localVel = CFrame.Angles(0, -desiredUpperYaw, 0):VectorToObjectSpace(CTRL.moveVelXZ)
	local fwdFrac = math.clamp(-localVel.Z / CFG.runSpeed, -1, 1)
	local strafeFrac = math.clamp(localVel.X / CFG.runSpeed, -1, 1)
	local torsoHunch = -math.rad(16 * CTRL.crouchAlpha + 7.5 * math.max(0, fwdFrac) * (1 - CTRL.inAirAlpha))
	local torsoAimPitch = armed and math.clamp(camPitch * 0.42, math.rad(-22), math.rad(22)) or 0
	local torsoLean = -CTRL.leanAlpha * math.rad(17) - strafeFrac * math.rad(3.8)
	local breathBody = math.sin(t * 1.45) * math.rad(1.1)
	local torsoCF = pelvisCF * C(0, 0.20, 0) * CFrame.Angles(0, lowerRelTwist, 0)
		* CFrame.Angles(torsoHunch + torsoAimPitch + breathBody, 0, torsoLean)

	local headPitch = armed and (camPitch - torsoAimPitch) or math.clamp(camPitch * 0.55, math.rad(-28), math.rad(28))
	local headRelYaw = (not armed and speed > 1.2)
		and math.clamp(math.atan2(math.sin(camYaw - desiredUpperYaw), math.cos(camYaw - desiredUpperYaw)), math.rad(-50), math.rad(50))
		or -bladeYaw
	local cheekWeldRoll = armed and math.rad(-9 * CTRL.aimAlpha) or 0
	local headCF = torsoCF * C(0, 1.16, 0.02) * CFrame.Angles(0, headRelYaw, 0)
		* CFrame.Angles(headPitch, 0, -torsoLean * 0.35 + cheekWeldRoll)

	-- 2-Bone Legs & Boots IK
	local hipL, hipR = pelvisCF:PointToWorldSpace(V(-0.42, -0.08, 0)), pelvisCF:PointToWorldSpace(V(0.42, -0.08, 0))
	local lowerBasis = C(groundPos) * CFrame.Angles(0, CTRL.lowerYaw + bladeYaw * 0.55, 0)
	local moveDirUnit = (speed > 0.5) and (CTRL.moveVelXZ / speed) or lowerBasis.LookVector
	local bladeAmt = armed and 1 or 0.22
	local strideDist = math.clamp(speed / CFG.runSpeed, 0, 1.25) * (1.14 - 0.28 * CTRL.crouchAlpha)
	local footLift = math.clamp(speed / CFG.runSpeed, 0, 1.1) * (0.50 - 0.15 * CTRL.crouchAlpha)
	local pL, pR = CTRL.gaitPhase, CTRL.gaitPhase + math.pi

	local walkOffL = moveDirUnit * (math.sin(pL) * strideDist) + Vector3.yAxis * (math.max(0, math.cos(pL)) * footLift + math.sin(CTRL.turnStepAlpha * math.pi) * 0.20)
	local walkOffR = moveDirUnit * (math.sin(pR) * strideDist) + Vector3.yAxis * (math.max(0, math.cos(pR)) * footLift)
	local crouchFootOut = 0.08 * CTRL.crouchAlpha
	local ankleL = (lowerBasis:PointToWorldSpace(V(-0.46 - crouchFootOut, 0.29, -0.24 * bladeAmt)) + walkOffL):Lerp(lowerBasis:PointToWorldSpace(V(-0.46, 1.22, -0.40)), CTRL.inAirAlpha)
	local ankleR = (lowerBasis:PointToWorldSpace(V(0.50 + crouchFootOut, 0.29, 0.28 * bladeAmt)) + walkOffR):Lerp(lowerBasis:PointToWorldSpace(V(0.50, 0.80, 0.30)), CTRL.inAirAlpha)

	local kneeL = (lowerBasis.LookVector * (1 + 0.55 * CTRL.crouchAlpha) - lowerBasis.RightVector * (0.20 + 0.14 * CTRL.crouchAlpha)).Unit
	local kneeR = (lowerBasis.LookVector * (1 + 0.55 * CTRL.crouchAlpha) + lowerBasis.RightVector * (0.24 + 0.14 * CTRL.crouchAlpha)).Unit
	local thighL_CF, shinL_CF, footAnchorL = solveTwoBoneIK(hipL, ankleL, kneeL, LEG_THIGH_LEN, LEG_SHIN_LEN, false)
	local thighR_CF, shinR_CF, footAnchorR = solveTwoBoneIK(hipR, ankleR, kneeR, LEG_THIGH_LEN, LEG_SHIN_LEN, false)

	local footL_CF = C(footAnchorL) * CFrame.Angles(0, CTRL.lowerYaw + bladeYaw * 0.4 + math.rad(6), 0)
		* CFrame.Angles(-math.sin(pL) * math.rad(18) * CTRL.gaitAmp * (1 - CTRL.inAirAlpha) - math.rad(24) * CTRL.inAirAlpha, 0, 0)
	local footR_CF = C(footAnchorR) * CFrame.Angles(0, CTRL.lowerYaw + bladeYaw * 0.4 - math.rad(14 * bladeAmt + 6), 0)
		* CFrame.Angles(-math.sin(pR) * math.rad(18) * CTRL.gaitAmp * (1 - CTRL.inAirAlpha) - math.rad(14) * CTRL.inAirAlpha, 0, 0)

	-- First-Person Viewmodel + Per-Weapon Poses, Blowback, Reload & Inspect
	local holsterCF = computeHolsterCF(torsoCF)
	local aimFrameCF = camCF
	if CTRL.equipped then
		CTRL.lastLocalAimCF = torsoCF:ToObjectSpace(camCF)
	elseif CTRL.transition == "holster" then
		aimFrameCF = torsoCF * (CTRL.lastLocalAimCF or C(0, 1.5, 0))
	elseif CTRL.transition == "equip" then
		aimFrameCF = C(headCF:PointToWorldSpace(V(0, 0.46, 0))) * camCF.Rotation
	end

	local curLook = aimFrameCF.LookVector
	if CTRL.prevCamLook and dt > 0 then
		local ld = aimFrameCF:VectorToObjectSpace(CTRL.prevCamLook)
		local damp = 1 - math.exp(-13 * dt)
		CTRL.swayYaw += (math.clamp(ld.X * 1.85, -0.14, 0.14) - CTRL.swayYaw) * damp
		CTRL.swayPitch += (math.clamp(-ld.Y * 1.85, -0.14, 0.14) - CTRL.swayPitch) * damp
		CTRL.swayPosX += (math.clamp(ld.X * 0.24, -0.055, 0.055) - CTRL.swayPosX) * (1 - math.exp(-10 * dt))
		CTRL.swayPosY += (math.clamp(-ld.Y * 0.20, -0.045, 0.045) - CTRL.swayPosY) * (1 - math.exp(-10 * dt))
	end
	CTRL.prevCamLook = curLook

	if dt > 0 then
		CTRL.springPos, CTRL.springPosVel = stepSpringV3(CTRL.springPos, CTRL.springPosVel, V(), 190, 17, dt)
		CTRL.springRot, CTRL.springRotVel = stepSpringV3(CTRL.springRot, CTRL.springRotVel, V(), 175, 15.5, dt)

		local rd = 1 - math.exp(-12.5 * dt)
		CTRL.recoilPos = CTRL.recoilPos:Lerp(V(), rd)
		CTRL.recoilRot = CTRL.recoilRot:Lerp(V(), rd)
		CTRL.triggerPull = math.max(0, CTRL.triggerPull - dt * 5.2)
		CTRL.equipSettle = math.max(0, (CTRL.equipSettle or 0) - dt * 3.4)
	end

	local canSprintPose = CTRL.equipped and CTRL.transition == nil and not CTRL.aimHold and not CTRL.aimToggle
		and not CTRL.reloading and CTRL.boltTimer <= 0 and CTRL.postShotHold <= 0 and not CTRL.inspecting
		and not CTRL.walking and not CTRL.crouching and speed > 13.5 and not CTRL.inAir
	CTRL.sprintAlpha = (CTRL.sprintAlpha or 0) + ((canSprintPose and 1 or 0) - (CTRL.sprintAlpha or 0)) * (1 - math.exp(-8.5 * dt))
	local spA = CTRL.sprintAlpha

	local wep = WEAPONS[CTRL.weaponId] or WEAPONS.awp
	local hipBase, adsBase
	if CTRL.weaponId == "ak47" then
		hipBase = C(0.32, -0.46, -0.88) * CFrame.Angles(0, math.rad(4), 0)
		adsBase = C(0.00, -0.34, -0.78)
	elseif CTRL.weaponId == "deagle" then
		hipBase = C(0.28, -0.42, -0.95) * CFrame.Angles(0, math.rad(2), 0)
		adsBase = C(0.00, -0.32, -0.86)
	else
		hipBase = C(0.36, -0.53, -1.04) * CFrame.Angles(0, math.rad(5), 0)
		adsBase = C(0.00, -0.45, -1.03)
	end

	local a = CTRL.aimAlpha
	local adsArc = math.sin(a * math.pi)
	local sprintPose = degCF(-0.18, -0.20, 0.04, -14, 34, 18)

	local steadyMul = (1 - 0.72 * a) * (1 - 0.35 * CTRL.crouchAlpha) * (CTRL.walking and 0.65 or 1.0)
	local breathX = (math.sin(t * 1.45) + 0.35 * math.sin(t * 2.9) + 0.15 * math.cos(t * 4.3)) * 0.006 * steadyMul
	local breathY = (math.cos(t * 1.45) * 0.0075 - math.sin(t * 2.9) * 0.0022) * steadyMul
	local bobScale = (1 - 0.78 * a) * CTRL.gaitAmp * (1 - CTRL.inAirAlpha) * (1 + 0.55 * spA)
	local settleDip = math.sin((CTRL.equipSettle or 0) * math.pi)

	local baseOffset = hipBase:Lerp(adsBase, a)
		* CFrame.identity:Lerp(sprintPose, spA)
		* C(
			breathX + math.cos(CTRL.gaitPhase * 0.5) * 0.028 * bobScale + CTRL.swayPosX * (1 - 0.7 * a) - adsArc * 0.035,
			breathY + math.abs(math.sin(CTRL.gaitPhase)) * -0.028 * bobScale + CTRL.swayPosY * (1 - 0.7 * a) - CTRL.landDip * 0.095 * (1 - a) - settleDip * 0.045 - adsArc * 0.025,
			settleDip * 0.045
		)
		* C(CTRL.recoilPos + CTRL.springPos)
		* CFrame.Angles(
			CTRL.recoilRot.X + CTRL.springRot.X + CTRL.swayPitch * (1 - 0.65 * a) + settleDip * math.rad(-3.8) + adsArc * math.rad(-2.2),
			CTRL.recoilRot.Y + CTRL.springRot.Y + CTRL.swayYaw * (1 - 0.65 * a),
			CTRL.recoilRot.Z + CTRL.springRot.Z + CTRL.swayYaw * 0.65 * (1 - 0.65 * a) + math.rad(-strafeFrac * 4.2 - CTRL.leanAlpha * 11) * (1 - 0.8 * a) + adsArc * math.rad(4.5)
		)

	local boltPullBack, boltLiftDeg, magOffset = 0, 0, CFrame.identity
	local rightHandOnBolt, leftHandOnMag, rightHandBack = 0, 0, 0

	local blowback = 0
	if CTRL.fireCooldown > 0 and wep.fireRate > 0 then
		local fFrac = CTRL.fireCooldown / wep.fireRate
		blowback = math.sin(math.clamp(fFrac, 0, 1) * math.pi)
	end

	if CTRL.boltTimer > 0 and CTRL.weaponId == "awp" then
		local p = 1 - (CTRL.boltTimer / CFG.boltTime)
		if p >= 0.14 and CTRL.boltStage < 1 then
			CTRL.boltStage = 1; playSFX("bolt_up")
			CTRL.springRotVel += V(math.rad(14), math.rad(-10), math.rad(-28))
		end
		if p >= 0.34 and CTRL.boltStage < 2 then
			CTRL.boltStage = 2; playSFX("bolt_pull")
			CTRL.springPosVel += V(0, -0.15, 0.95)
		end
		if p >= 0.58 and CTRL.boltStage < 3 then
			CTRL.boltStage = 3; playSFX("bolt_push")
			CTRL.springPosVel += V(0, 0.12, -1.10)
			CTRL.springRotVel += V(math.rad(-16), 0, math.rad(22))
		end
		if p < 0.14 then
			rightHandOnBolt = p / 0.14
			baseOffset *= degCF(0.02*rightHandOnBolt, 0.02*rightHandOnBolt, 0, 5*rightHandOnBolt, -7*rightHandOnBolt, -14*rightHandOnBolt)
		elseif p < 0.34 then
			local u = (p - 0.14) / 0.20; u = u * u * (3 - 2 * u)
			rightHandOnBolt = 1; boltLiftDeg = 60 * u
			baseOffset *= degCF(0.03, 0.02, 0.05 * u, 6, -9, -16)
		elseif p < 0.58 then
			local u = (p - 0.34) / 0.24; rightHandOnBolt = 1; boltLiftDeg = 60; boltPullBack = 0.48 * math.sin(u * math.pi * 0.5)
			baseOffset *= degCF(0.03, 0.02, 0.06, 6, -9, -16)
		elseif p < 0.80 then
			local u = (p - 0.58) / 0.22; u = u * u; rightHandOnBolt = 1; boltLiftDeg = 60; boltPullBack = 0.48 * (1 - u)
			baseOffset *= degCF(0.03, 0.02, 0.05 * (1 - u), 6, -9, -16)
		else
			local u = (p - 0.80) / 0.20; rightHandOnBolt = 1 - u; boltLiftDeg = 60 * (1 - u)
			baseOffset *= degCF(0.03*(1-u), 0.02*(1-u), 0, 6*(1-u), -9*(1-u), -16*(1-u))
		end
	elseif CTRL.reloading then
		local baseR = wep.reloadTime
		local totalR = CTRL.reloadFromEmpty and baseR or (baseR * 0.78)
		local p = math.clamp(1 - (CTRL.reloadTimer / math.max(0.1, totalR)), 0, 1)
		if p >= 0.18 and CTRL.reloadStage < 1 then
			CTRL.reloadStage = 1; playSFX("mag_out")
			CTRL.springPosVel += V(0, -0.35, 0.2)
		end
		if p >= 0.65 and CTRL.reloadStage < 2 then
			CTRL.reloadStage = 2; playSFX("mag_in")
			CTRL.springPosVel += V(0, 0.85, -0.25)
			CTRL.springRotVel += V(math.rad(28), 0, math.rad(-18))
		end
		if CTRL.reloadFromEmpty and p >= 0.82 and CTRL.reloadStage < 3 then
			CTRL.reloadStage = 3; playSFX("bolt_push", 0.92)
			CTRL.springPosVel += V(0, 0.15, -0.95)
		end

		if p < 0.18 then
			local u = p / 0.18; leftHandOnMag = u
			baseOffset *= degCF(-0.10*u, 0.06*u, 0.05*u, 14*u, 18*u, -30*u)
		elseif p < 0.52 then
			local u = (p - 0.18) / 0.34; leftHandOnMag = 1
			magOffset = degCF(-0.24*u, -0.92*u, 0.12*u, 18*u, 0, 14*u)
			baseOffset *= degCF(-0.10, 0.06, 0.05, 14, 18, -30)
		elseif p < 0.82 then
			local u = (p - 0.52) / 0.30; local inv = 1 - u; leftHandOnMag = 1
			magOffset = degCF(-0.24*inv, -0.92*inv, 0.12*inv, 18*inv, 0, 14*inv)
			local slap = (u > 0.80) and math.sin(((u - 0.80) / 0.20) * math.pi) * 0.05 or 0
			baseOffset *= degCF(-0.10, 0.06 + slap, 0.05, 14 + slap * 45, 18, -30)
		else
			local u = (p - 0.82) / 0.18; local inv = 1 - u; leftHandOnMag = inv
			baseOffset *= degCF(-0.10*inv, 0.06*inv, 0.05*inv, 14*inv, 18*inv, -30*inv)
		end
	end

	local preInspectOffset = baseOffset
	if CTRL.inspecting then
		local p = 1 - (CTRL.inspectTimer / CFG.inspectTime)
		if CTRL.weaponId == "deagle" then
			if p < 0.18 then
				local u = p / 0.18
				u = u * u * (3 - 2 * u)
				baseOffset *= degCF(-0.08 * u, 0.08 * u, -0.05 * u, 28 * u, 16 * u, -68 * u)
			elseif p < 0.60 then
				local u = (p - 0.18) / 0.42
				local spin = u * 720
				local wobble = math.sin(u * math.pi * 4) * 5
				baseOffset *= degCF(-0.08, 0.08 + math.sin(u * math.pi * 4) * 0.012, -0.05, 18 + wobble, 16 + spin, -72)
			elseif p < 0.86 then
				local u = (p - 0.60) / 0.26
				local arcY = 4 * u * (1 - u) * 0.56
				local airSpin = u * 360
				baseOffset *= degCF(-0.08 * (1 - u * 0.4), 0.08 + arcY, -0.05 - 0.06 * math.sin(u * math.pi), 18 * (1 - u), 16 + airSpin, -72 * (1 - u * 0.5))
			else
				local u = (p - 0.86) / 0.14
				local catchDip = math.sin(u * math.pi) * 0.06
				local inv = 1 - u
				baseOffset *= degCF(-0.05 * inv, 0.08 * inv - catchDip, -0.05 * inv, 28 * inv - catchDip * 120, 0, -24 * inv)
			end
		else
			local v = CTRL.inspectVariant or 1
			if v == 1 then
				local s1 = math.sin(math.min(1, p / 0.48) * math.pi)
				local s2 = (p > 0.44) and math.sin(math.min(1, (p - 0.44) / 0.56) * math.pi) or 0
				baseOffset *= degCF(-0.22 * s1 + 0.12 * s2, 0.12 * (s1 + s2), -0.10 * s1, 14 * s1 + 8 * s2, 46 * s1 - 36 * s2, -32 * s1 + 24 * s2)
			elseif v == 2 then
				local s = math.sin(p * math.pi)
				local check = (p > 0.25 and p < 0.78) and math.sin(((p - 0.25) / 0.53) * math.pi) or 0
				rightHandOnBolt = (CTRL.weaponId == "awp") and check or 0
				boltLiftDeg = 42 * check
				boltPullBack = 0.18 * check
				baseOffset *= degCF(-0.14 * s, 0.08 * s, 0.04 * s, 10 * s, 26 * s, -42 * s)
			else
				local s1 = math.sin(math.min(1, p / 0.52) * math.pi)
				local s2 = (p > 0.48) and math.sin(math.min(1, (p - 0.48) / 0.52) * math.pi) or 0
				baseOffset *= degCF(-0.10 * s1, 0.18 * s1 - 0.06 * s2, -0.14 * s1, -18 * s1 + 22 * s2, -28 * s1 + 18 * s2, 24 * s1 - 18 * s2)
			end
		end
	end

	local fpsRifleCF = aimFrameCF * baseOffset
	local stableRifleCF = aimFrameCF * preInspectOffset
	local rifleCF = fpsRifleCF
	if CTRL.transition == "equip" then
		local u = CTRL.transAlpha
		if u < 0.38 then
			rightHandBack = math.sin((u / 0.38) * math.pi * 0.5); rifleCF = holsterCF
		else
			local k = (u - 0.38) / 0.62; local s = k * k * (3 - 2 * k)
			rifleCF = holsterCF:Lerp(fpsRifleCF, s) + aimFrameCF:VectorToWorldSpace(V(0.88, 0.28, -0.34) * math.sin(s * math.pi))
			rightHandBack = 1 - s
		end
	elseif CTRL.transition == "holster" then
		local u = 1 - CTRL.transAlpha
		if u < 0.62 then
			local k = u / 0.62; local s = k * k * (3 - 2 * k)
			rifleCF = fpsRifleCF:Lerp(holsterCF, s) + aimFrameCF:VectorToWorldSpace(V(0.88, 0.28, -0.34) * math.sin(s * math.pi))
			rightHandBack = s
		else
			rightHandBack = 1 - ((u - 0.62) / 0.38); rifleCF = holsterCF
		end
	elseif not CTRL.equipped then
		rifleCF = holsterCF
	end

	if CTRL.weaponId == "awp" then
		if CTRL.boltTimer > 0 and not CTRL.shellEjected and (1 - CTRL.boltTimer / CFG.boltTime) >= 0.36 then
			CTRL.shellEjected = true; ejectShell(rifleCF)
		elseif CTRL.reloading and CTRL.reloadFromEmpty and not CTRL.shellEjected then
			local p = 1 - (CTRL.reloadTimer / wep.reloadTime)
			if p >= 0.72 then CTRL.shellEjected = true; ejectShell(rifleCF) end
		end
	end

	local boneCFs = {
		Pelvis = pelvisCF, Torso = torsoCF, Head = headCF,
		ThighL = thighL_CF, ShinL = shinL_CF, FootL = footL_CF,
		ThighR = thighR_CF, ShinR = shinR_CF, FootR = footR_CF,
		Rifle = rifleCF,
		Bolt = rifleCF * C(0, 0, boltPullBack),
		Trigger = rifleCF * C(0, -0.10, 0.26) * CFrame.Angles(math.rad(-22 * CTRL.triggerPull), 0, 0),
		Mag = rifleCF * C(0, -0.20, -0.24) * magOffset,
		AK47 = rifleCF,
		AK_Bolt = rifleCF * C(0, 0, blowback * 0.34),
		AK_Mag = rifleCF * magOffset,
		Deagle = rifleCF,
		Deagle_Slide = rifleCF * C(0, 0, (CTRL.ammo <= 0 and CTRL.weaponId == "deagle") and 0.22 or (blowback * 0.24)),
		Deagle_Mag = rifleCF * magOffset,
		FX = rifleCF,
	}
	boneCFs.BoltHandle = boneCFs.Bolt * C(0.08, 0.13, 0.14) * CFrame.Angles(0, 0, math.rad(boltLiftDeg))

	local shoulderL, shoulderR = torsoCF:PointToWorldSpace(V(-0.88, 0.94, 0.02)), torsoCF:PointToWorldSpace(V(0.88, 0.94, 0.02))
	local handL_T, handR_T, handL_CF, handR_CF
	local armSwing = math.sin(CTRL.gaitPhase) * 0.56 * CTRL.gaitAmp * (1 - CTRL.inAirAlpha)

	local handRefCF = rifleCF
	if not CTRL.equipped and CTRL.transition == nil then
		local airLift = CTRL.inAirAlpha * 0.28
		handL_T = torsoCF:PointToWorldSpace(V(-0.92, -0.82 + airLift + math.max(0, armSwing * 0.18), -0.18 - armSwing * 0.85))
		handR_T = torsoCF:PointToWorldSpace(V(0.92, -0.82 + airLift + math.max(0, -armSwing * 0.18), -0.18 + armSwing * 0.85))
	else
		local deagleInspect = CTRL.inspecting and CTRL.weaponId == "deagle"
		handRefCF = deagleInspect and stableRifleCF or rifleCF

		local gripW, foreW
		if CTRL.weaponId == "ak47" then
			gripW = handRefCF:PointToWorldSpace(V(0.03, -0.18, 0.44))
			foreW = handRefCF:PointToWorldSpace(V(-0.06, -0.06, -0.56))
		elseif CTRL.weaponId == "deagle" then
			local ip = deagleInspect and (1 - (CTRL.inspectTimer / CFG.inspectTime)) or 0
			local tossLift = (deagleInspect and ip >= 0.55 and ip < 0.88) and math.sin(((ip - 0.55) / 0.33) * math.pi) * 0.14 or 0
			gripW = handRefCF:PointToWorldSpace(V(0.02, -0.16 + tossLift, 0.16))
			foreW = deagleInspect
				and torsoCF:PointToWorldSpace(V(-0.92, -0.55, -0.22))
				or handRefCF:PointToWorldSpace(V(-0.05, -0.18, 0.18))
		else
			gripW = handRefCF:PointToWorldSpace(V(0.04, -0.16, 0.62))
			foreW = handRefCF:PointToWorldSpace(V(-0.08, -0.14, -0.64))
		end
		local boltK = boneCFs.BoltHandle:PointToWorldSpace(V(0.24, -0.02, 0.14))
		local magH  = (CTRL.weaponId == "ak47" and boneCFs.AK_Mag or (CTRL.weaponId == "deagle" and boneCFs.Deagle_Mag or boneCFs.Mag)):PointToWorldSpace(V(-0.08, -0.18, 0.16))
		local backG = torsoCF:PointToWorldSpace(V(0.42, 1.38, 0.56))
		handR_T = gripW:Lerp(boltK, rightHandOnBolt):Lerp(backG, rightHandBack)
		handL_T = foreW:Lerp(magH, leftHandOnMag)
		if CTRL.transition == "equip" and CTRL.transAlpha < 0.38 then
			handL_T = torsoCF:PointToWorldSpace(V(-0.96, -0.18, -0.12)):Lerp(foreW, CTRL.transAlpha / 0.38)
		elseif CTRL.transition == "holster" and (1 - CTRL.transAlpha) > 0.62 then
			local k = ((1 - CTRL.transAlpha) - 0.62) / 0.38
			handL_T = foreW:Lerp(torsoCF:PointToWorldSpace(V(-0.96, -0.18, -0.12)), k)
			handR_T = backG:Lerp(torsoCF:PointToWorldSpace(V(0.96, -0.18, -0.12)), k)
		end
	end

	local armBasis = armed and aimFrameCF or torsoCF
	local bendHintL = armed and armBasis:VectorToWorldSpace(V(-0.80, -0.65, 0.45)) or torsoCF:VectorToWorldSpace(V(-0.22, -0.25, 0.94))
	local bendHintR = armed and armBasis:VectorToWorldSpace(V(0.80, -0.65, 0.45)) or torsoCF:VectorToWorldSpace(V(0.22, -0.25, 0.94))
	local upL, foL, endL = solveTwoBoneIK(shoulderL, handL_T, bendHintL, ARM_UPPER_LEN, ARM_FORE_LEN, armed or CTRL.transition ~= nil)
	local upR, foR, endR = solveTwoBoneIK(shoulderR, handR_T, bendHintR, ARM_UPPER_LEN, ARM_FORE_LEN, armed or CTRL.transition ~= nil)

	if not CTRL.equipped and CTRL.transition == nil then
		handL_CF = C(endL) * foL.Rotation * CFrame.Angles(math.rad(-12), 0, math.rad(-82))
		handR_CF = C(endR) * foR.Rotation * CFrame.Angles(math.rad(-12), 0, math.rad(82))
	else
		local deagleInspect = CTRL.inspecting and CTRL.weaponId == "deagle"
		local inspectBlend, openBlend = 0, 0
		if deagleInspect then
			local ip = 1 - (CTRL.inspectTimer / CFG.inspectTime)
			if ip < 0.18 then
				local u = ip / 0.18
				inspectBlend = u * u * (3 - 2 * u)
			elseif ip < 0.60 then
				inspectBlend = 1
			elseif ip < 0.86 then
				inspectBlend = 1
				local u = (ip - 0.60) / 0.26
				openBlend = math.sin(u * math.pi)
			else
				inspectBlend = 1 - ((ip - 0.86) / 0.14)
			end
		end

		local gripRot = (handRefCF * CFrame.Angles(math.rad(-22), math.rad(10), math.rad(80))).Rotation
		local spinHandRot = (handRefCF * CFrame.Angles(math.rad(42), math.rad(14), math.rad(12))).Rotation
		local openPalmRot = (handRefCF * CFrame.Angles(math.rad(18), math.rad(-18), math.rad(-75))).Rotation
		gripRot = gripRot:Lerp(spinHandRot:Lerp(openPalmRot, openBlend), inspectBlend)

		local foreRot = (handRefCF * CFrame.Angles(math.rad(14), math.rad(-28), math.rad(42))).Rotation
		local magRot  = (boneCFs.Mag * CFrame.Angles(0, math.rad(-45), math.rad(65))).Rotation
		local boltRot = (boneCFs.BoltHandle * CFrame.Angles(0, math.rad(35), math.rad(75))).Rotation
		handL_CF = C(endL) * foreRot:Lerp(magRot, leftHandOnMag)
		handR_CF = C(endR) * gripRot:Lerp(boltRot, rightHandOnBolt)
	end

	boneCFs.UpperArmL, boneCFs.ForearmL, boneCFs.HandL = upL, foL, handL_CF
	boneCFs.UpperArmR, boneCFs.ForearmR, boneCFs.HandR = upR, foR, handR_CF

	local fPitch, fYaw
	if not CTRL.equipped and CTRL.transition == nil then
		fPitch, fYaw = math.rad(-34), math.rad(4)
	elseif CTRL.inspecting and CTRL.weaponId == "deagle" then
		local ip = 1 - (CTRL.inspectTimer / CFG.inspectTime)
		if ip >= 0.60 and ip < 0.86 then
			local u = (ip - 0.60) / 0.26
			local openAmt = math.sin(u * math.pi)
			fPitch = math.rad(28 - 24 * openAmt)
			fYaw = math.rad(-14 * openAmt)
		elseif ip >= 0.86 then
			local u = (ip - 0.86) / 0.14
			fPitch = math.rad(28 * (1 - u) - 14 * u)
			fYaw = math.rad(14 * u)
		else
			fPitch, fYaw = math.rad(28), math.rad(0)
		end
	elseif spA > 0.25 or CTRL.reloading or CTRL.boltTimer > 0 or CTRL.inspecting or CTRL.transition ~= nil then
		fPitch, fYaw = math.rad(6), math.rad(-6)
	else
		fPitch = math.rad(-14 - 22 * CTRL.triggerPull)
		fYaw = math.rad(14)
	end
	boneCFs.TriggerFinger = C(handR_CF:PointToWorldSpace(V(-0.095, 0.018, -0.24))) * handR_CF.Rotation * CFrame.Angles(fPitch, fYaw, 0)

	local muzzleZ = (CTRL.weaponId == "ak47" and -2.15) or (CTRL.weaponId == "deagle" and -0.55) or -3.58
	local muzzleCF = rifleCF * C(0, 0.08, muzzleZ)
	CTRL.lastMuzzleCF = muzzleCF
	CTRL.lastMuzzlePos = muzzleCF.Position
	return boneCFs, muzzleCF.Position
end

local function computeBlockTarget(b, boneCFs)
	if b.fxType == "bullet_tip" or b.fxType == "bullet_core" or b.fxType == "bullet_trail" then
		local proj = CTRL.activeF3XBullet
		if proj and proj.alive then
			local dir = (proj.vel.Magnitude > 1e-3) and proj.vel.Unit or V(0, 0, -1)
			local headCF = CFrame.lookAt(proj.pos, proj.pos + dir)
			if b.fxType == "bullet_tip" then
				return headCF * C(0, 0, -0.22), V(0.12, 0.12, 0.44)
			elseif b.fxType == "bullet_core" then
				return headCF * C(0, 0, 0.45) * CFrame.Angles(0, math.rad(90), 0), V(1.10, 0.11, 0.11)
			else
				local tl = math.clamp(proj.dist * 0.65, 0.45, 14)
				return headCF * C(0, 0, 1.00 + tl * 0.5) * CFrame.Angles(0, math.rad(90), 0), V(tl, 0.07, 0.07)
			end
		end
		return boneCFs.Rifle, V(0.12, 0.12, 0.18)
	elseif b.fxType == "flash_core" or b.fxType == "flash_side_l" or b.fxType == "flash_side_r" then
		if CTRL.fxTimer > 0.002 then
			local a = CTRL.fxTimer / math.max(0.01, CTRL.fxDuration)
			local mCF = CTRL.fxMuzzleCF
			if b.fxType == "flash_core" then
				return mCF * C(0, 0, -0.14) * CFrame.Angles(0, 0, CTRL.fxRoll), V(0.16 + 0.24 * a, 0.16 + 0.24 * a, 0.24 + 0.46 * a)
			elseif b.fxType == "flash_side_l" then
				return mCF * C(-0.26 - 0.12 * a, 0, 0.08) * CFrame.Angles(0, math.rad(-14), 0), V(0.42 + 0.44 * a, 0.12 + 0.08 * a, 0.12 + 0.08 * a)
			else
				return mCF * C(0.26 + 0.12 * a, 0, 0.08) * CFrame.Angles(0, math.rad(14), 0), V(0.42 + 0.44 * a, 0.12 + 0.08 * a, 0.12 + 0.08 * a)
			end
		end
		return boneCFs.Rifle, V(0.12, 0.12, 0.12)
	elseif b.fxType == "shell" then
		if CTRL.shell.active then
			local sh = CTRL.shell
			return C(sh.pos) * CFrame.Angles(sh.rot.X, sh.rot.Y, sh.rot.Z), V(0.28, 0.065, 0.065)
		end
		return boneCFs.Rifle, V(0.12, 0.065, 0.065)
	end
	return boneCFs[b.bone] * b.localCF, b.localSize
end

local function applyLocalVisuals(boneCFs)
	local wep = WEAPONS[CTRL.weaponId] or WEAPONS.awp
	local scopeMask = (CTRL.equipped and wep.hasScope and CTRL.aimAlpha >= 0.82)
	local hideBody1P = CTRL.equipped and not _G.WuzSniperSeeBody
	local hideTopRound = (CTRL.ammo <= 0) or (CTRL.reloading and CTRL.reloadFromEmpty and CTRL.reloadTimer > (wep.reloadTime * 0.55))

	for i = 1, TOTAL do
		local b = STATE.blocks[i]
		if b and b.part and b.part.Parent then
			local gCF, gSz = computeBlockTarget(b, boneCFs)
			b.targetCF, b.targetSize = gCF, gSz
			if _G.WuzSniperSmooth then b.part.CFrame = gCF; b.part.Size = gSz end
			if b.fxType then
				local activeFx = isFxBlockActive(b)
				b.part.Transparency = desiredFxTransparency(b)
				b.part.LocalTransparencyModifier = activeFx and 0 or 1
			elseif b.weaponId and not isWeaponBlockVisible(b) then
				b.part.Transparency = 1
				b.part.LocalTransparencyModifier = 1
			elseif b.name == "MagTopRound" or b.name == "AK_MagTopRound" then
				b.part.Transparency = hideTopRound and 1 or 0
				b.part.LocalTransparencyModifier = scopeMask and 1 or 0
			elseif b.isHead then
				b.part.LocalTransparencyModifier = (CTRL.equipped or CTRL.transition == "equip" or scopeMask) and 1 or 0
			elseif b.isBody then
				b.part.LocalTransparencyModifier = (hideBody1P or scopeMask) and 1 or 0
			else
				b.part.Transparency = desiredBlockTransparency(b)
				b.part.LocalTransparencyModifier = scopeMask and 1 or 0
			end
		end
	end
end

-------------------------------------------------------------------
-- CAMERA, EQUIP & WEAPON SWITCHING (real operator camera dolly)
-------------------------------------------------------------------
local DOLLY_MIN, DOLLY_MAX = 0.5, 400

local restoreCameraAndMouse, enterFirstPerson, stopDolly, stepDolly

local function capturePristineCam()
	if CTRL.pristineCam then return end
	local cam = workspace.CurrentCamera
	CTRL.pristineCam = {
		mode = plr.CameraMode,
		min = plr.CameraMinZoomDistance,
		max = plr.CameraMaxZoomDistance,
		fov = cam and cam.FieldOfView or CFG.baseFOV,
		icon = UIS.MouseIconEnabled,
		sens = UIS.MouseDeltaSensitivity,
	}
	CTRL.savedSens = CTRL.pristineCam.sens
	CTRL.savedFOV = CTRL.pristineCam.fov
end

local function camHeadDistance()
	local cam = workspace.CurrentCamera
	local c = getChar()
	local head = c and (c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart"))
	if not cam or not head then return DOLLY_MIN end
	return math.clamp((cam.CFrame.Position - head.Position).Magnitude, DOLLY_MIN, DOLLY_MAX)
end

-- Roblox clamps Min down to Max, so raise Max first, then pin both together
local function setCamDistance(dist)
	dist = math.clamp(dist, DOLLY_MIN, DOLLY_MAX)
	pcall(function()
		plr.CameraMaxZoomDistance = DOLLY_MAX
		plr.CameraMinZoomDistance = dist
		plr.CameraMaxZoomDistance = dist
	end)
end

function stopDolly()
	local d = CTRL.dolly
	d.active = false
	d.phase = nil
	d.t = 0
end

local function startDolly(phase, from, to, dur)
	local d = CTRL.dolly
	d.active = true
	d.phase = phase
	d.from = from
	d.to = to
	d.t = 0
	d.dur = math.max(0.05, dur)
end

local function easeOutBack(u)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
end

function stepDolly(dt, cam)
	local d = CTRL.dolly
	if not d.active or not cam then return end
	d.t += dt
	local u = math.clamp(d.t / d.dur, 0, 1)
	if d.phase == "in" then
		setCamDistance(d.from + (d.to - d.from) * (1 - (1 - u) * (1 - u)))
		if u >= 1 then
			startDolly("out", camHeadDistance(), CFG.dollyOutStuds, CFG.dollyBackTime)
			return
		end
	elseif d.phase == "out" then
		setCamDistance(d.from + (d.to - d.from) * easeOutBack(u))
		if u >= 1 then
			stopDolly()
			restoreCameraAndMouse()
			return
		end
	elseif d.phase == "equip" then
		setCamDistance(d.from + (d.to - d.from) * (1 - (1 - u) * (1 - u)))
		if u >= 1 then
			stopDolly()
			enterFirstPerson()
			return
		end
	end
	local pr = CTRL.pristineCam
	if pr and d.phase ~= "equip" then
		cam.FieldOfView += (pr.fov - cam.FieldOfView) * (1 - math.exp(-9 * dt))
	end
end

local function startOperatorDolly()
	local cam = workspace.CurrentCamera
	if not cam or not STATE.alive then restoreCameraAndMouse(); return end
	capturePristineCam()
	stopDolly()
	local d0 = camHeadDistance()
	pcall(function() plr.CameraMode = Enum.CameraMode.Classic end)
	setCamDistance(d0)
	pcall(function() UIS.MouseIconEnabled = CTRL.pristineCam.icon end)
	startDolly("in", d0, math.min(d0, CFG.dollyInStuds), CFG.dollyInTime)
end

local function startEquipDolly(equipTime)
	local cam = workspace.CurrentCamera
	if not cam then return end
	capturePristineCam()
	stopDolly()
	local d0 = camHeadDistance()
	if d0 <= 1.2 then return end
	pcall(function() plr.CameraMode = Enum.CameraMode.Classic end)
	setCamDistance(d0)
	startDolly("equip", d0, 0.6, (equipTime or 0.4) * 0.9)
end

local function beginHolster()
	if not STATE.alive or _G.WuzSniperStop then return end
	CTRL.equipped = false
	CTRL.transition = "holster"
	CTRL.transAlpha = 1
	CTRL.aimHold, CTRL.aimToggle, CTRL.aimAlpha, CTRL.prevScoped = false, false, 0, false
	CTRL.reloading, CTRL.inspecting, CTRL.boltTimer, CTRL.postShotHold, CTRL.fireHeld = false, false, 0, 0, false
	playSFX("holster")
	startOperatorDolly()
end

local function beginEquip()
	if not STATE.alive or _G.WuzSniperStop then return end
	local wep = WEAPONS[CTRL.weaponId] or WEAPONS.awp
	CTRL.aimHold, CTRL.aimToggle, CTRL.aimAlpha, CTRL.prevScoped = false, false, 0, false
	CTRL.reloading, CTRL.inspecting, CTRL.boltTimer, CTRL.postShotHold, CTRL.fireHeld = false, false, 0, 0, false
	CTRL.transition = "equip"
	CTRL.transAlpha = 0
	playSFX("equip")
	startEquipDolly(wep.equipTime)
end

function restoreCameraAndMouse()
	if CTRL.camRestored then return end
	CTRL.camRestored = true
	stopDolly()
	capturePristineCam()
	local pr, cam = CTRL.pristineCam, workspace.CurrentCamera
	if pr then
		pcall(function()
			plr.CameraMaxZoomDistance = pr.max
			plr.CameraMinZoomDistance = pr.min
			plr.CameraMaxZoomDistance = pr.max
		end)
		pcall(function() plr.CameraMode = pr.mode end)
		if cam then cam.FieldOfView = pr.fov end
		pcall(function() UIS.MouseIconEnabled = pr.icon end)
		pcall(function() UIS.MouseDeltaSensitivity = pr.sens end)
	end
	local t = getF3XTool()
	local handle = t and t:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then handle.LocalTransparencyModifier = 0 end
	suppressBToolsUI(false)
end

function enterFirstPerson()
	if CTRL.dolly.active and CTRL.dolly.phase == "equip" then return end
	capturePristineCam()
	CTRL.camRestored = false
	plr.CameraMode = Enum.CameraMode.LockFirstPerson
	plr.CameraMinZoomDistance, plr.CameraMaxZoomDistance = 0.5, 0.5
	UIS.MouseIconEnabled = false
	suppressBToolsUI(true)
end

local function hideLocalRealBody(parts, hide)
	if not parts then return end
	local mod = hide and 1 or 0
	for _, p in ipairs(parts.realParts) do p.LocalTransparencyModifier = mod end
	if parts.head then
		for _, d in ipairs(parts.head:GetChildren()) do
			if d:IsA("Decal") then
				if hide then
					if CTRL.savedFaceTrans[d] == nil then CTRL.savedFaceTrans[d] = d.Transparency end
					d.Transparency = 1
				elseif CTRL.savedFaceTrans[d] ~= nil then
					d.Transparency = CTRL.savedFaceTrans[d]; CTRL.savedFaceTrans[d] = nil
				end
			end
		end
	end
end

local function syncRealBodyVisibility(hide)
	if CTRL.bodyMaterialBusy or CTRL.serverBodyHidden == hide or os.clock() < CTRL.bodyMaterialNextAt then return end
	local ep, parts = getF3XEndpoint(true), getCharParts(getChar())
	if not ep or not parts then return end
	local matItems, targetT = {}, hide and 1 or 0
	for _, p in ipairs(parts.realParts) do
		if p and p.Parent then
			matItems[#matItems + 1] = { Part = p, Transparency = targetT }
		end
	end
	if #matItems == 0 then CTRL.serverBodyHidden = hide; return end

	CTRL.bodyMaterialBusy = true
	local epEpoch = STATE.epoch
	task.spawn(function()
		local ok, res = pcall(function() return ep:InvokeServer("SyncMaterial", matItems) end)
		if STATE.alive and epEpoch == STATE.epoch and (not ok or res == false) then
			local anyOk = false
			for _, item in ipairs(matItems) do
				local ok1, res1 = pcall(function() return ep:InvokeServer("SyncMaterial", { item }) end)
				if ok1 and res1 ~= false then anyOk = true end
			end
			ok, res = anyOk, anyOk
		end
		CTRL.bodyMaterialBusy = false
		if STATE.alive and epEpoch == STATE.epoch then
			if ok and res ~= false then
				CTRL.serverBodyHidden = hide
				CTRL.bodyMaterialNextAt = os.clock() + 0.05
			else
				CTRL.bodyMaterialNextAt = os.clock() + 0.50
			end
		end
	end)
end

local function switchWeapon(targetId)
	if not STATE.alive or _G.WuzSniperStop then return end
	if not WEAPONS[targetId] then return end
	if CTRL.equipped and CTRL.weaponId == targetId and CTRL.transition == nil then
		beginHolster()
		return
	end
	CTRL.ammoByWep[CTRL.weaponId] = CTRL.ammo
	CTRL.weaponId = targetId
	if WEAPONS[targetId].slot == 1 then CTRL.primaryId = targetId end
	CTRL.ammo = CTRL.ammoByWep[targetId] or WEAPONS[targetId].maxAmmo
	beginEquip()
end

local function toggleEquip()
	if not STATE.alive or _G.WuzSniperStop then return end
	if CTRL.transition == "equip" then beginHolster(); return end
	if CTRL.transition == "holster" then beginEquip(); return end
	if not CTRL.equipped then
		CTRL.ammo = CTRL.ammoByWep[CTRL.weaponId] or WEAPONS[CTRL.weaponId].maxAmmo
		beginEquip()
	else
		beginHolster()
	end
end

-------------------------------------------------------------------
-- HITSCAN RAYCAST, BALLISTIC PROJECTILES & DYNAMIC F3X HOLE CARVING
-------------------------------------------------------------------
local function performPenetratingRaycast(origin, direction)
	if CTRL.rayDirty or not CTRL.rayParams then refreshRayParams() end
	local baseList, tempFilter = CTRL.rayParams.FilterDescendantsInstances, {}
	for i = 1, #baseList do tempFilter[i] = baseList[i] end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide, params.IgnoreWater = false, true
	params.FilterDescendantsInstances = tempFilter

	local curOrigin, remaining, unitDir = origin, direction.Magnitude, direction.Unit
	for _ = 1, 12 do
		if remaining <= 0.1 then break end
		local hit = workspace:Raycast(curOrigin, unitDir * remaining, params)
		if not hit then return nil end
		local inst, skip = hit.Instance, false
		if inst.Name == "HumanoidRootPart" or inst.Name == "__WuzSniperBullet" or inst.Name == "__WuzSniperImpact" then
			skip = true
		elseif _G.WuzSniperIgnoreAccessories and inst:FindFirstAncestorOfClass("Accessory") then
			skip = true
		else
			local model = inst:FindFirstAncestorOfClass("Model")
			local hum = model and model:FindFirstChildOfClass("Humanoid")
			if hum and model ~= getChar() then return hit, model, hum
			elseif inst.Transparency >= 0.98 and not inst.CanCollide then skip = true end
		end
		if skip then
			tempFilter[#tempFilter + 1] = inst
			params.FilterDescendantsInstances = tempFilter
			remaining -= (hit.Position - curOrigin).Magnitude + 0.02
			curOrigin = hit.Position + unitDir * 0.02
		else
			return hit, nil, nil
		end
	end
	return nil
end

local function spawnImpactBurst(pos, isHostile)
	task.spawn(function()
		local p = Instance.new("Part")
		p.Name = "__WuzSniperImpact"; p.Shape = Enum.PartType.Ball; p.Material = Enum.Material.Neon
		p.Color = isHostile and Color3.fromRGB(255, 58, 72) or THEMES[CFG.themeIdx].core
		p.Size = isHostile and V(0.75, 0.75, 0.75) or V(0.38, 0.38, 0.38)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.CFrame, p.Parent = C(pos), workspace
		local t0 = os.clock()
		while p.Parent do
			local a = (os.clock() - t0) / 0.20
			if a >= 1 then break end
			p.Size = (isHostile and V(0.65, 0.65, 0.65) or V(0.34, 0.34, 0.34)) * (1 + a * 1.5)
			p.Transparency = a
			RunService.RenderStepped:Wait()
		end
		if p.Parent then p:Destroy() end
	end)
end

local function startReload()
	local wep = WEAPONS[CTRL.weaponId] or WEAPONS.awp
	if not CTRL.equipped or CTRL.transition ~= nil or CTRL.reloading or CTRL.ammo >= wep.maxAmmo then return end
	CTRL.reloadFromEmpty = (CTRL.ammo <= 0)
	CTRL.reloading = true
	CTRL.reloadTimer = CTRL.reloadFromEmpty and wep.reloadTime or (wep.reloadTime * 0.78)
	CTRL.reloadStage = 0
	CTRL.shellEjected = false
	CTRL.boltTimer = 0
	CTRL.postShotHold = 0
	CTRL.inspecting = false
	CTRL.aimHold, CTRL.aimToggle = false, false
end

local function makeBulletSubPart(name, size, mat, color, trans)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Material, p.Color, p.Transparency = name, size, mat, color, trans
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = workspace
	return p
end

local function destroyLocalBulletVisual(proj)
	if proj and proj.vis then
		for _, p in ipairs(proj.vis) do if p and p.Parent then pcall(function() p:Destroy() end) end end
		proj.vis = nil
	end
end

local function updateLocalBulletVisual(proj, showLocal)
	if not showLocal or not proj.alive then destroyLocalBulletVisual(proj); return end
	local th = THEMES[CFG.themeIdx]
	if not proj.vis then
		proj.vis = {
			makeBulletSubPart("__WuzSniperBullet", V(0.12, 0.12, 0.44), Enum.Material.Metal, th.brass, 0),
			makeBulletSubPart("__WuzSniperBullet", V(0.11, 0.11, 1.10), Enum.Material.Neon, th.core, 0),
			makeBulletSubPart("__WuzSniperBullet", V(0.07, 0.07, 3.50), Enum.Material.Neon, th.glow, 0.45),
		}
	end
	local dir = (proj.vel.Magnitude > 1e-3) and proj.vel.Unit or V(0, 0, -1)
	local headCF = CFrame.lookAt(proj.pos, proj.pos + dir)
	local tl = math.clamp(proj.dist * 0.65, 0.45, 14)
	proj.vis[1].CFrame = headCF * C(0, 0, -0.22)
	proj.vis[2].CFrame = headCF * C(0, 0, 0.45)
	proj.vis[3].Size = V(0.07, 0.07, tl); proj.vis[3].CFrame = headCF * C(0, 0, 1.00 + tl * 0.5)
end

local function carveHoleInHit(ep, part, hitPos, norm, rad)
	if not ep or STATE.holeCarved[part] or not part or not part.Parent or part:IsA("Terrain") then return false end
	if part.Name == "WuzSniper" or (part.Name == "Baseplate" and part.Size.Magnitude > 1200) then return false end

	local cf, sz = part.CFrame, part.Size
	local lHit, lNorm = cf:PointToObjectSpace(hitPos), cf:VectorToObjectSpace(norm)
	local ax, ay, az = math.abs(lNorm.X), math.abs(lNorm.Y), math.abs(lNorm.Z)
	local u = (ax >= ay and ax >= az) and "Y" or "X"
	local w = (ax < ay and ay >= az) and "Z" or ((ax >= ay and ax >= az) and "Z" or "Y")
	local hU, hW = sz[u] * 0.5, sz[w] * 0.5

	if sz[u] < 0.25 or sz[w] < 0.25 then return false end

	local cU = math.clamp(lHit[u], -hU + 0.05, hU - 0.05)
	local cW = math.clamp(lHit[w], -hW + 0.05, hW - 0.05)
	local radU = rad * (0.85 + math.random() * 0.33)
	local radW = rad * (0.85 + math.random() * 0.33)
	local u0, u1 = math.max(-hU, cU - radU), math.min(hU, cU + radU)
	local w0, w1 = math.max(-hW, cW - radW), math.min(hW, cW + radW)
	if (u1 - u0) < 0.08 or (w1 - w0) < 0.08 then return false end

	local function box(a0, a1, b0, b1, pad)
		local da, db = a1 - a0, b1 - b0
		if da <= 0.02 or db <= 0.02 then return nil end
		local o, s = { X = 0, Y = 0, Z = 0 }, { X = sz.X + pad, Y = sz.Y + pad, Z = sz.Z + pad }
		o[u], o[w], s[u], s[w] = (a0 + a1) * 0.5, (b0 + b1) * 0.5, da, db
		return { cf = cf * C(o.X, o.Y, o.Z), sz = V(s.X, s.Y, s.Z) }
	end

	local pcs = {}
	local function addBox(tbl, b)
		if b then tbl[#tbl + 1] = b end
	end
	addBox(pcs, box(-hU, hU, w1, hW, 0))
	addBox(pcs, box(-hU, hU, -hW, w0, 0))
	addBox(pcs, box(-hU, u0, w0, w1, 0))
	addBox(pcs, box(u1, hU, w0, w1, 0))
	if #pcs == 0 then return false end

	local t = 0.06
	local rims = {}
	if _G.WuzSniperHoleRim ~= false then
		addBox(rims, box(u0, u1, w1 - t, w1, 0.01))
		addBox(rims, box(u0, u1, w0, w0 + t, 0.01))
		addBox(rims, box(u0, u0 + t, w0 + t, w1 - t, 0.01))
		addBox(rims, box(u1 - t, u1, w0 + t, w1 - t, 0.01))
	end

	STATE.holeCarved[part] = true
	local col, mat, tr, anc, can = part.Color, part.Material, part.Transparency, part.Anchored, part.CanCollide
	task.spawn(function()
		local need = #pcs + #rims
		local got = {}
		while #got < need and #STATE.holePool > 0 do
			local p = table.remove(STATE.holePool)
			if p and p.Parent then got[#got + 1] = p end
		end
		if #got < need then spawnHoleParts(ep, need - #got, got) end
		if #got < #pcs then STATE.holeCarved[part] = nil; return end

		local rz, cl, mt, co, an = {}, {}, {}, {}, {}
		local function bind(p, sp, pCol, pMat, pTr, pCan, isRim)
			STATE.holeActive[#STATE.holeActive + 1] = p
			if isRim then STATE.holeCarved[p] = true end
			p.CFrame, p.Size, p.Color, p.Material, p.Transparency = sp.cf, sp.sz, pCol, pMat, pTr
			rz[#rz + 1], cl[#cl + 1] = { Part = p, Size = sp.sz, CFrame = sp.cf }, { Part = p, Color = pCol }
			mt[#mt + 1], co[#co + 1], an[#an + 1] = { Part = p, Material = pMat, Transparency = pTr }, { Part = p, CanCollide = pCan }, { Part = p, Anchored = anc }
		end
		for i, sp in ipairs(pcs) do bind(got[i], sp, col, mat, tr, can, false) end
		for j, sp in ipairs(rims) do if got[#pcs + j] then bind(got[#pcs + j], sp, Color3.fromRGB(24, 22, 22), Enum.Material.Slate, 0, false, true) end end

		part.Transparency, part.CanCollide = 1, false
		syncHoleBatch(ep, "SyncResize", rz); syncHoleBatch(ep, "SyncColor", cl); syncHoleBatch(ep, "SyncMaterial", mt)
		syncHoleBatch(ep, "SyncCollision", co); syncHoleBatch(ep, "SyncAnchor", an); syncHoleBatch(ep, "Remove", { part })
	end)
	return true
end

local function handleBulletImpact(hit, hitModel, hitHum, shotDir)
	local hitPos, hitPart = hit.Position, hit.Instance
	if not hitPart or not hitPart.Parent then return end
	local isPerson = (hitModel ~= nil and hitHum ~= nil)
	spawnImpactBurst(hitPos, isPerson)

	task.spawn(function()
		local len = 6.5
		local p = makeBulletSubPart("__WuzSniperBullet", V(0.07, 0.07, len), Enum.Material.Neon, THEMES[CFG.themeIdx].core, 0.35)
		p.CFrame = CFrame.lookAt(hitPos - shotDir * (len * 0.5), hitPos)
		local t0 = os.clock()
		while p.Parent do
			local a = (os.clock() - t0) / 0.16
			if a >= 1 then break end
			p.Transparency = 0.35 + a * 0.65; p.Size = V(0.07 * (1 - a * 0.65), 0.07 * (1 - a * 0.65), len)
			RunService.RenderStepped:Wait()
		end
		if p.Parent then p:Destroy() end
	end)

	if isPerson or _G.WuzSniperDeleteWorld then
		CTRL.hitMarkerTimer = 0.24; CTRL.hitMarkerHostile = isPerson
		playSFX(isPerson and "kill" or "hit")
		local tp = hitModel and Players:GetPlayerFromCharacter(hitModel)
		CTRL.lastDeleteNote = string.format("DELETED: %s [%s]", tp and tp.Name or (hitModel and hitModel.Name or "World"), hitPart.Name)
		CTRL.lastDeleteAt = os.clock()
		local ep = getF3XEndpoint(true)
		if ep then
			local rad = isPerson and 0.35 or (HOLE_RADIUS_BY_WEP[CTRL.weaponId] or 0.55)
			if not carveHoleInHit(ep, hitPart, hitPos, hit.Normal, rad) then
				task.spawn(function()
					local ok, res = pcall(function() return ep:InvokeServer("Remove", { hitPart }) end)
					if not ok or res == false then STATE.rejectCount += 1 end
				end)
			end
		end
	else
		CTRL.hitMarkerTimer = 0.14; CTRL.hitMarkerHostile = false
		playSFX("hit", 0.55, 0.90)
	end
end

local function stepProjectiles(dt)
	local list = CTRL.projectiles
	if #list == 0 then CTRL.activeF3XBullet = nil; return end
	local grav, i = CFG.bulletGravity or 0, 1
	while i <= #list do
		local proj = list[i]
		if not proj.alive then
			destroyLocalBulletVisual(proj); table.remove(list, i)
		else
			proj.age += dt; proj.vel += V(0, -grav * dt, 0)
			local stepVec = proj.vel * dt
			local stepDist = stepVec.Magnitude
			if stepDist > 1e-4 then
				local hit, hitModel, hitHum = performPenetratingRaycast(proj.pos, stepVec)
				if hit and hit.Instance then
					proj.pos = hit.Position; proj.dist += (hit.Position - proj.prevPos).Magnitude; proj.alive = false
					local shotDir = (proj.vel.Magnitude > 1e-3) and proj.vel.Unit or V(0, 0, -1)
					destroyLocalBulletVisual(proj); handleBulletImpact(hit, hitModel, hitHum, shotDir)
					if CTRL.activeF3XBullet == proj then CTRL.activeF3XBullet = nil end
					table.remove(list, i)
				else
					proj.prevPos = proj.pos; proj.pos += stepVec; proj.dist += stepDist
					if proj.age >= (CFG.bulletMaxLife or 4.0) or proj.dist >= (CFG.bulletMaxDist or 2500) or proj.pos.Y < -500 then
						proj.alive = false; destroyLocalBulletVisual(proj)
						if CTRL.activeF3XBullet == proj then CTRL.activeF3XBullet = nil end
						table.remove(list, i)
					else
						updateLocalBulletVisual(proj, proj ~= CTRL.activeF3XBullet); i += 1
					end
				end
			else i += 1 end
		end
	end
	if not CTRL.activeF3XBullet and #list > 0 then
		CTRL.activeF3XBullet = list[#list]; destroyLocalBulletVisual(CTRL.activeF3XBullet)
	end
end

local function fireWeapon()
	if not CTRL.equipped or CTRL.transition ~= nil or CTRL.reloading or CTRL.boltTimer > 0 or CTRL.postShotHold > 0 or CTRL.fireCooldown > 0 then return end
	local wep = WEAPONS[CTRL.weaponId] or WEAPONS.awp
	if CTRL.ammo <= 0 then playSFX("dryfire"); startReload(); return end
	local cam = workspace.CurrentCamera
	if not cam then return end

	CTRL.ammo -= 1
	CTRL.ammoByWep[CTRL.weaponId] = CTRL.ammo
	CTRL.inspecting = false; CTRL.triggerPull = 1.0
	CTRL.fireCooldown = wep.fireRate

	if CTRL.weaponId == "awp" then
		CTRL.postShotHold = (CTRL.ammo > 0) and CFG.boltDelay or 0
		CTRL.boltTimer = 0; CTRL.boltStage = 0; CTRL.shellEjected = false
	else
		ejectShell(CTRL.lastMuzzleCF or cam.CFrame)
	end

	playSFX(wep.sfxFire, 1.0, 0.97 + math.random() * 0.06)

	local adsScale = 1 - 0.35 * CTRL.aimAlpha
	CTRL.recoilPos += wep.recoilPos * adsScale
	CTRL.recoilRot += V(math.rad(wep.recoilRot.X * adsScale), math.rad((math.random() - 0.5) * wep.recoilRot.Y * adsScale), math.rad((math.random() - 0.5) * wep.recoilRot.Z * adsScale))
	CTRL.springPosVel += V((math.random() - 0.5) * 0.9 * adsScale, 1.2 * adsScale, 3.8 * adsScale)
	CTRL.springRotVel += V(math.rad(85 * adsScale), math.rad((math.random() - 0.5) * 24 * adsScale), math.rad((math.random() - 0.5) * 45 * adsScale))
	if _G.WuzSniperRecoilKick then
		CTRL.fovKick = (CTRL.weaponId == "awp" and 5.5 or 1.8) * (1 - 0.3 * CTRL.aimAlpha)
		CTRL.camKickPitch = (CTRL.camKickPitch or 0) + math.rad((wep.kickPitch or 0.06) * (1 - 0.35 * CTRL.aimAlpha))
		CTRL.camKickYaw = (CTRL.camKickYaw or 0) + math.rad((math.random() - 0.5) * (wep.kickYaw or 0.02) * (1 - 0.35 * CTRL.aimAlpha))
		CTRL.camKickRoll = (CTRL.camKickRoll or 0) + math.rad((math.random() - 0.5) * (wep.kickRoll or 0.03) * (1 - 0.35 * CTRL.aimAlpha))
	end

	local camPos, camDir = cam.CFrame.Position, cam.CFrame.LookVector
	local maxRange = CFG.bulletMaxDist or 2500
	local aimHit = performPenetratingRaycast(camPos, camDir * maxRange)
	local aimPoint = aimHit and aimHit.Position or (camPos + camDir * maxRange)
	local muzzlePos = CTRL.lastMuzzlePos or (camPos + camDir * 2.5)
	local spawnPos, launchDir = muzzlePos, camDir

	if aimHit and (aimHit.Position - camPos).Magnitude <= (muzzlePos - camPos).Magnitude + 0.6 then
		spawnPos = camPos + camDir * 0.45
	else
		local toAim = aimPoint - muzzlePos
		if toAim.Magnitude > 1.0 and toAim.Unit:Dot(camDir) > 0.35 then launchDir = toAim.Unit end
	end

	CTRL.fxMuzzleCF = CTRL.lastMuzzleCF or (C(muzzlePos) * cam.CFrame.Rotation)
	CTRL.fxMuzzlePos, CTRL.fxHitPos, CTRL.fxDuration, CTRL.fxTimer, CTRL.fxRoll = muzzlePos, aimPoint, 0.05, 0.05, math.random() * math.pi * 2
	local proj = { pos = spawnPos, prevPos = spawnPos, vel = launchDir * (tonumber(_G.WuzSniperBulletSpeed) or CFG.bulletSpeed), dist = 0, age = 0, alive = true, vis = nil }
	CTRL.projectiles[#CTRL.projectiles + 1] = proj
	if CTRL.activeF3XBullet and CTRL.activeF3XBullet.alive then updateLocalBulletVisual(CTRL.activeF3XBullet, true) end
	CTRL.activeF3XBullet = proj

	if CTRL.ammo <= 0 then
		task.delay(0.32, function()
			if STATE.alive and CTRL.equipped and CTRL.ammo <= 0 and not CTRL.reloading then startReload() end
		end)
	end
end

-------------------------------------------------------------------
-- DRAWING API HUD (CS:GO PANORAMA HUD + SCOPE + KILLFEED)
-------------------------------------------------------------------
local DRAW = {
	objs = {}, isSunc = false, lastVP = Vector2.zero,
	lastSeenDeleteAt = 0, cash = 4750, kills = 0,
	killfeed = {}, sessionStart = os.clock(), topInset = 36,
}

local function detectDrawingPolarity()
	local ok, p = pcall(Drawing.new, "Square")
	if ok and p then
		local t = p.Transparency
		pcall(function() if p.Remove then p:Remove() else p:Destroy() end end)
		DRAW.isSunc = (t == 0)
	end
end

local function dAlpha(opacity)
	local a = math.clamp(opacity, 0, 1)
	return DRAW.isSunc and (1 - a) or a
end

local function D(kind, props)
	local obj = Drawing.new(kind)
	if props then
		for k, v in pairs(props) do
			if k ~= "Opacity" then obj[k] = v end
		end
		if props.Opacity ~= nil then obj.Transparency = dAlpha(props.Opacity) end
	end
	DRAW.objs[#DRAW.objs + 1] = obj
	return obj
end

local function measureTextW(obj, fallbackChars)
	local b = obj.TextBounds
	if b and b.X and b.X > 2 then return b.X end
	return fallbackChars * ((obj.Size or 14) * 0.56)
end

local function formatCash(n)
	local s = tostring(math.max(0, math.floor(n)))
	return "$" .. (string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,"))):gsub("^,", ""))
end

local function formatStanceTag()
	local tag = CTRL.inAir and "AIR" or (CTRL.crouching and "CROUCH") or (CTRL.walking and "WALK") or (CTRL.moveVelXZ.Magnitude > 1.0 and "RUN" or "STAND")
	if CTRL.leanAlpha < -0.25 then tag = tag .. " | PEEK L" elseif CTRL.leanAlpha > 0.25 then tag = tag .. " | PEEK R" end
	return tag
end

local FONT_UI   = (Drawing.Fonts and (Drawing.Fonts.Plex or Drawing.Fonts.UI)) or 2
local FONT_MONO = (Drawing.Fonts and Drawing.Fonts.Monospace) or 3

local function buildHUD()
	for _, o in ipairs(DRAW.objs) do pcall(function() if o.Remove then o:Remove() else o:Destroy() end end) end
	DRAW.objs = {}
	DRAW.lastVP = Vector2.zero
	DRAW.lastSeenDeleteAt = CTRL.lastDeleteAt or 0
	DRAW.killfeed = {}
	DRAW.sessionStart = os.clock()
	detectDrawingPolarity()

	local csBg = Color3.fromRGB(12, 15, 20)
	local csWhite = Color3.fromRGB(244, 246, 250)
	local csMuted = Color3.fromRGB(168, 176, 190)

	DRAW.scopeSquares = {}
	for i = 1, 4 do DRAW.scopeSquares[i] = D("Square", { Filled = true, Color = Color3.fromRGB(3, 4, 6), Opacity = 1, ZIndex = 20, Visible = false }) end
	DRAW.scopeTris = {}
	local triOk = pcall(function()
		for i = 1, 32 do DRAW.scopeTris[i] = D("Triangle", { Filled = true, Color = Color3.fromRGB(3, 4, 6), Opacity = 1, ZIndex = 20, Visible = false }) end
	end)
	if not triOk then
		for _, t in ipairs(DRAW.scopeTris) do pcall(function() t:Remove() end) end
		DRAW.scopeTris = {}
		DRAW.scopeFallback = D("Circle", { Filled = false, NumSides = 72, Thickness = 900, Color = Color3.fromRGB(3, 4, 6), Opacity = 1, ZIndex = 20, Visible = false })
	end

	DRAW.scopeShadow = D("Circle", { Filled = false, NumSides = 72, Thickness = 18, Color = Color3.fromRGB(4, 5, 8), Opacity = 0.56, ZIndex = 22, Visible = false })
	DRAW.scopeRing   = D("Circle", { Filled = false, NumSides = 72, Thickness = 3.5, Color = Color3.fromRGB(18, 20, 24), Opacity = 0.98, ZIndex = 23, Visible = false })
	DRAW.scopeLineH  = D("Line", { Thickness = 1.4, Color = Color3.fromRGB(8, 10, 12), Opacity = 0.95, ZIndex = 22, Visible = false })
	DRAW.scopeLineV  = D("Line", { Thickness = 1.4, Color = Color3.fromRGB(8, 10, 12), Opacity = 0.95, ZIndex = 22, Visible = false })
	DRAW.scopeBlurH1 = D("Line", { Thickness = 1.5, Color = Color3.fromRGB(10, 12, 16), Opacity = 0.40, ZIndex = 22, Visible = false })
	DRAW.scopeBlurH2 = D("Line", { Thickness = 1.5, Color = Color3.fromRGB(10, 12, 16), Opacity = 0.40, ZIndex = 22, Visible = false })
	DRAW.scopeBlurV1 = D("Line", { Thickness = 1.5, Color = Color3.fromRGB(10, 12, 16), Opacity = 0.40, ZIndex = 22, Visible = false })
	DRAW.scopeBlurV2 = D("Line", { Thickness = 1.5, Color = Color3.fromRGB(10, 12, 16), Opacity = 0.40, ZIndex = 22, Visible = false })
	DRAW.scopePosts  = {}
	for i = 1, 4 do DRAW.scopePosts[i] = D("Line", { Thickness = 4.8, Color = Color3.fromRGB(6, 8, 10), Opacity = 0.98, ZIndex = 23, Visible = false }) end
	DRAW.scopeTicks  = {}
	for i = 1, 16 do DRAW.scopeTicks[i] = D("Line", { Thickness = 1.4, Color = Color3.fromRGB(10, 12, 16), Opacity = 0.92, ZIndex = 23, Visible = false }) end

	DRAW.scopeZoomLbl   = D("Text", { Size = 14, Font = FONT_MONO, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csMuted, Opacity = 0.9, ZIndex = 26, Visible = false })
	DRAW.scopeDistLbl   = D("Text", { Size = 14, Font = FONT_MONO, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csMuted, Opacity = 0.9, ZIndex = 26, Visible = false })
	DRAW.scopeTargetLbl = D("Text", { Size = 15, Font = FONT_MONO, Center = true, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = Color3.fromRGB(240, 74, 74), Opacity = 1, ZIndex = 26, Visible = false })

	DRAW.chOut, DRAW.chFg = {}, {}
	for i = 1, 4 do
		DRAW.chOut[i] = D("Line", { Thickness = 3.6, Color = Color3.fromRGB(6, 8, 10), Opacity = 0.88, ZIndex = 30, Visible = false })
		DRAW.chFg[i]  = D("Line", { Thickness = 1.6, Color = Color3.fromRGB(76, 255, 104), Opacity = 0.96, ZIndex = 31, Visible = false })
	end
	DRAW.chDotOut = D("Square", { Filled = true, Size = Vector2.new(4, 4), Color = Color3.fromRGB(6, 8, 10), Opacity = 0.88, ZIndex = 30, Visible = false })
	DRAW.chDot    = D("Square", { Filled = true, Size = Vector2.new(2, 2), Color = Color3.fromRGB(76, 255, 104), Opacity = 0.96, ZIndex = 31, Visible = false })

	DRAW.hitLines = {}
	for i = 1, 4 do DRAW.hitLines[i] = D("Line", { Thickness = 2.0, Color = Color3.fromRGB(255, 62, 68), Opacity = 1, ZIndex = 35, Visible = false }) end

	DRAW.matchBg      = D("Square", { Filled = true, Color = csBg, Opacity = 0.68, ZIndex = 40, Visible = false })
	DRAW.matchCtBar   = D("Square", { Filled = true, Color = Color3.fromRGB(96, 152, 218), Opacity = 0.95, ZIndex = 41, Visible = false })
	DRAW.matchTBar    = D("Square", { Filled = true, Color = Color3.fromRGB(218, 176, 94), Opacity = 0.95, ZIndex = 41, Visible = false })
	DRAW.matchCtLbl   = D("Text", { Size = 16, Font = FONT_UI, Center = true, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = Color3.fromRGB(132, 184, 244), Opacity = 1, ZIndex = 42, Visible = false })
	DRAW.matchTimeLbl = D("Text", { Size = 15, Font = FONT_MONO, Center = true, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csWhite, Opacity = 1, ZIndex = 42, Visible = false })
	DRAW.matchTLbl    = D("Text", { Size = 16, Font = FONT_UI, Center = true, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = Color3.fromRGB(238, 198, 114), Opacity = 1, ZIndex = 42, Visible = false })

	DRAW.cashBg    = D("Square", { Filled = true, Color = csBg, Opacity = 0.66, ZIndex = 40, Visible = false })
	DRAW.cashLbl   = D("Text", { Size = 18, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = Color3.fromRGB(128, 204, 102), Opacity = 1, ZIndex = 42, Visible = false })
	DRAW.stanceLbl = D("Text", { Size = 12, Font = FONT_MONO, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csMuted, Opacity = 0.95, ZIndex = 42, Visible = false })

	DRAW.hpBg      = D("Square", { Filled = true, Color = csBg, Opacity = 0.72, ZIndex = 40, Visible = false })
	DRAW.hpCrossH  = D("Square", { Filled = true, Size = Vector2.new(14, 4), Color = csWhite, Opacity = 0.95, ZIndex = 42, Visible = false })
	DRAW.hpCrossV  = D("Square", { Filled = true, Size = Vector2.new(4, 14), Color = csWhite, Opacity = 0.95, ZIndex = 42, Visible = false })
	DRAW.hpLbl     = D("Text", { Size = 28, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csWhite, Opacity = 1, ZIndex = 43, Visible = false })
	DRAW.hpBarBg   = D("Square", { Filled = true, Color = Color3.fromRGB(36, 42, 52), Opacity = 0.80, ZIndex = 41, Visible = false })
	DRAW.hpBarFg   = D("Square", { Filled = true, Color = csWhite, Opacity = 0.95, ZIndex = 42, Visible = false })
	DRAW.hpSep     = D("Square", { Filled = true, Size = Vector2.new(1, 32), Color = Color3.fromRGB(70, 78, 92), Opacity = 0.65, ZIndex = 41, Visible = false })
	DRAW.armShield = D("Square", { Filled = true, Size = Vector2.new(12, 10), Color = csWhite, Opacity = 0.92, ZIndex = 42, Visible = false })
	pcall(function()
		DRAW.armTip = D("Triangle", { Filled = true, Color = csWhite, Opacity = 0.92, ZIndex = 42, Visible = false })
	end)
	DRAW.armLbl    = D("Text", { Size = 28, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csWhite, Opacity = 1, ZIndex = 43, Visible = false })
	DRAW.armBarBg  = D("Square", { Filled = true, Color = Color3.fromRGB(36, 42, 52), Opacity = 0.80, ZIndex = 41, Visible = false })
	DRAW.armBarFg  = D("Square", { Filled = true, Color = Color3.fromRGB(114, 166, 224), Opacity = 0.95, ZIndex = 42, Visible = false })

	DRAW.slot1Bg   = D("Square", { Filled = true, Color = csBg, Opacity = 0.62, ZIndex = 40, Visible = false })
	DRAW.slot1Bar  = D("Square", { Filled = true, Size = Vector2.new(3, 24), Color = csWhite, Opacity = 1, ZIndex = 42, Visible = false })
	DRAW.slot1Lbl  = D("Text", { Size = 14, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csWhite, Text = "1  AWP", Opacity = 1, ZIndex = 42, Visible = false })
	DRAW.slot2Bg   = D("Square", { Filled = true, Color = csBg, Opacity = 0.62, ZIndex = 40, Visible = false })
	DRAW.slot2Bar  = D("Square", { Filled = true, Size = Vector2.new(3, 24), Color = csWhite, Opacity = 1, ZIndex = 42, Visible = false })
	DRAW.slot2Lbl  = D("Text", { Size = 14, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csMuted, Text = "2  DEAGLE", Opacity = 1, ZIndex = 42, Visible = false })
	DRAW.slot3Bg   = D("Square", { Filled = true, Color = csBg, Opacity = 0.45, ZIndex = 40, Visible = false })
	DRAW.slot3Bar  = D("Square", { Filled = true, Size = Vector2.new(3, 24), Color = csWhite, Opacity = 1, ZIndex = 42, Visible = false })
	DRAW.slot3Lbl  = D("Text", { Size = 14, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csMuted, Text = "3  OPERATOR", Opacity = 1, ZIndex = 42, Visible = false })

	DRAW.ammoBg    = D("Square", { Filled = true, Color = csBg, Opacity = 0.72, ZIndex = 40, Visible = false })
	DRAW.ammoLbl   = D("Text", { Size = 30, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csWhite, Opacity = 1, ZIndex = 43, Visible = false })
	DRAW.resLbl    = D("Text", { Size = 17, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csMuted, Opacity = 0.95, ZIndex = 43, Visible = false })
	DRAW.stateLbl  = D("Text", { Size = 12, Font = FONT_MONO, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csMuted, Opacity = 0.95, ZIndex = 43, Visible = false })
	DRAW.ammoProg  = D("Square", { Filled = true, Color = csWhite, Opacity = 0.95, ZIndex = 42, Visible = false })
	DRAW.hintLbl   = D("Text", { Size = 12, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = csMuted, Text = "[1/2] Armas  â€¢  [4/G] AWP/AK47  â€¢  [R] Reload  â€¢  [Ctrl/C] Crouch", Opacity = 0.88, ZIndex = 43, Visible = false })
	DRAW.ammoPips  = {}
	for i = 1, 7 do DRAW.ammoPips[i] = D("Square", { Filled = true, Size = Vector2.new(4, 16), Color = csWhite, Opacity = 0.95, ZIndex = 43, Visible = false }) end

	DRAW.kfRows = {}
	for i = 1, 4 do
		local r = {
			bg      = D("Square", { Filled = true, Color = Color3.fromRGB(14, 16, 20), Opacity = 0.78, ZIndex = 44, Visible = false }),
			border  = D("Square", { Filled = false, Thickness = 1.5, Color = Color3.fromRGB(220, 52, 52), Opacity = 0.95, ZIndex = 45, Visible = false }),
			killer  = D("Text", { Size = 14, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = Color3.fromRGB(114, 166, 224), Opacity = 1, ZIndex = 46, Visible = false }),
			awpBody = D("Square", { Filled = true, Size = Vector2.new(18, 4), Color = csWhite, Opacity = 0.95, ZIndex = 46, Visible = false }),
			awpScope = D("Square", { Filled = true, Size = Vector2.new(8, 2), Color = csWhite, Opacity = 0.95, ZIndex = 46, Visible = false }),
			awpBarl = D("Line", { Thickness = 1.8, Color = csWhite, Opacity = 0.95, ZIndex = 46, Visible = false }),
			hsRing  = D("Circle", { Filled = false, Radius = 5, NumSides = 16, Thickness = 1.4, Color = csWhite, Opacity = 0.95, ZIndex = 46, Visible = false }),
			hsDot   = D("Circle", { Filled = true, Radius = 2, NumSides = 12, Color = Color3.fromRGB(235, 62, 62), Opacity = 1, ZIndex = 47, Visible = false }),
			victim  = D("Text", { Size = 14, Font = FONT_UI, Outline = true, OutlineColor = Color3.new(0, 0, 0), Color = Color3.fromRGB(224, 184, 102), Opacity = 1, ZIndex = 46, Visible = false }),
		}
		DRAW.kfRows[i] = r
	end
end

local function layoutStaticViewport(vp)
	DRAW.lastVP = vp
	local insetOk, topLeftInset = pcall(function() return (GuiService:GetGuiInset()) end)
	local topInset = (insetOk and typeof(topLeftInset) == "Vector2") and topLeftInset.Y or 36
	DRAW.topInset = topInset

	local isMobile = UIS.TouchEnabled or _G.WuzSniperMobile
	local cx, cy = vp.X * 0.5, vp.Y * 0.5
	local R = math.floor(math.min(vp.X, vp.Y) * 0.42)

	do
		local mw, mh = 196, 32
		local mx, my = math.floor(cx - mw * 0.5), topInset + 6
		DRAW.matchBg.Position, DRAW.matchBg.Size = Vector2.new(mx, my), Vector2.new(mw, mh)
		DRAW.matchCtBar.Position, DRAW.matchCtBar.Size = Vector2.new(mx, my), Vector2.new(54, 2)
		DRAW.matchTBar.Position, DRAW.matchTBar.Size = Vector2.new(mx + mw - 54, my), Vector2.new(54, 2)
		DRAW.matchCtLbl.Position = Vector2.new(mx + 27, my + 8)
		DRAW.matchTimeLbl.Position = Vector2.new(cx, my + 8)
		DRAW.matchTLbl.Position = Vector2.new(mx + mw - 27, my + 8)
	end

	do
		local bw, bh = 260, 50
		local bx, by
		if isMobile then
			bx = vp.X - bw - 16
			by = topInset + 38
			DRAW.cashBg.Position, DRAW.cashBg.Size = Vector2.new(bx, topInset + 8), Vector2.new(bw, 26)
			DRAW.cashLbl.Position = Vector2.new(bx + 10, topInset + 12)
			DRAW.stanceLbl.Position = Vector2.new(bx + 112, topInset + 15)
		else
			bx, by = 20, vp.Y - 72
			DRAW.cashBg.Position, DRAW.cashBg.Size = Vector2.new(bx, by - 30), Vector2.new(bw, 26)
			DRAW.cashLbl.Position = Vector2.new(bx + 10, by - 26)
			DRAW.stanceLbl.Position = Vector2.new(bx + 112, by - 23)
		end

		DRAW.hpBg.Position, DRAW.hpBg.Size = Vector2.new(bx, by), Vector2.new(bw, bh)
		DRAW.hpCrossH.Position = Vector2.new(bx + 12, by + 20)
		DRAW.hpCrossV.Position = Vector2.new(bx + 17, by + 15)
		DRAW.hpLbl.Position = Vector2.new(bx + 34, by + 7)
		DRAW.hpBarBg.Position, DRAW.hpBarBg.Size = Vector2.new(bx + 12, by + 40), Vector2.new(104, 3)
		DRAW.hpBarFg.Position, DRAW.hpBarFg.Size = Vector2.new(bx + 12, by + 40), Vector2.new(104, 3)
		DRAW.hpSep.Position = Vector2.new(bx + 128, by + 9)

		DRAW.armShield.Position = Vector2.new(bx + 140, by + 13)
		if DRAW.armTip then
			DRAW.armTip.PointA = Vector2.new(bx + 140, by + 23)
			DRAW.armTip.PointB = Vector2.new(bx + 152, by + 23)
			DRAW.armTip.PointC = Vector2.new(bx + 146, by + 30)
		end
		DRAW.armLbl.Position = Vector2.new(bx + 160, by + 7)
		DRAW.armBarBg.Position, DRAW.armBarBg.Size = Vector2.new(bx + 140, by + 40), Vector2.new(106, 3)
		DRAW.armBarFg.Position, DRAW.armBarFg.Size = Vector2.new(bx + 140, by + 40), Vector2.new(106, 3)
	end

	do
		local aw, ah = 236, 50
		local sw, sh = 164, 24
		local ax = vp.X - aw - (isMobile and 16 or 20)
		local ay = isMobile and (topInset + 102) or (vp.Y - ah - 20)

		DRAW.slot3Bg.Size = Vector2.new(sw, sh)
		DRAW.slot2Bg.Size = Vector2.new(sw, sh)
		DRAW.slot1Bg.Size = Vector2.new(sw, sh)

		DRAW.ammoBg.Position, DRAW.ammoBg.Size = Vector2.new(ax, ay), Vector2.new(aw, ah)
		DRAW.ammoLbl.Position = Vector2.new(ax + 14, ay + 6)
		DRAW.resLbl.Position = Vector2.new(ax + 54, ay + 15)
		DRAW.ammoProg.Position, DRAW.ammoProg.Size = Vector2.new(ax, ay + ah - 3), Vector2.new(0, 3)
		for i = 1, 7 do
			DRAW.ammoPips[i].Position = Vector2.new(ax + 114 + (i - 1) * 10, ay + 15)
		end
		DRAW.hintLbl.Position = Vector2.new(vp.X - 420, vp.Y - 17)
	end

	do
		local left, right, top, bot = cx - R, cx + R, cy - R, cy + R
		DRAW.scopeSquares[1].Position, DRAW.scopeSquares[1].Size = Vector2.new(0, 0), Vector2.new(left, vp.Y)
		DRAW.scopeSquares[2].Position, DRAW.scopeSquares[2].Size = Vector2.new(right, 0), Vector2.new(vp.X - right, vp.Y)
		DRAW.scopeSquares[3].Position, DRAW.scopeSquares[3].Size = Vector2.new(left, 0), Vector2.new(R * 2, top)
		DRAW.scopeSquares[4].Position, DRAW.scopeSquares[4].Size = Vector2.new(left, bot), Vector2.new(R * 2, vp.Y - bot)

		if #DRAW.scopeTris == 32 then
			local corners = {
				{ Vector2.new(right, top), -math.pi * 0.5, 0 },
				{ Vector2.new(right, bot), 0, math.pi * 0.5 },
				{ Vector2.new(left, bot),  math.pi * 0.5, math.pi },
				{ Vector2.new(left, top),  math.pi, math.pi * 1.5 },
			}
			local ti = 1
			for _, q in ipairs(corners) do
				local cPt, a0, a1 = q[1], q[2], q[3]
				for s = 0, 7 do
					local t0, t1 = a0 + (a1 - a0) * (s / 8), a0 + (a1 - a0) * ((s + 1) / 8)
					local tri = DRAW.scopeTris[ti]
					tri.PointA = cPt
					tri.PointB = Vector2.new(cx + math.cos(t0) * R, cy + math.sin(t0) * R)
					tri.PointC = Vector2.new(cx + math.cos(t1) * R, cy + math.sin(t1) * R)
					ti += 1
				end
			end
		elseif DRAW.scopeFallback then
			DRAW.scopeFallback.Position = Vector2.new(cx, cy)
			DRAW.scopeFallback.Radius = R + 450
		end

		DRAW.scopeRing.Position, DRAW.scopeRing.Radius = Vector2.new(cx, cy), R
		DRAW.scopeLineH.From, DRAW.scopeLineH.To = Vector2.new(left, cy), Vector2.new(right, cy)
		DRAW.scopeLineV.From, DRAW.scopeLineV.To = Vector2.new(cx, top), Vector2.new(cx, bot)

		local postInner = math.floor(R * 0.36)
		DRAW.scopePosts[1].From, DRAW.scopePosts[1].To = Vector2.new(left, cy), Vector2.new(cx - postInner, cy)
		DRAW.scopePosts[2].From, DRAW.scopePosts[2].To = Vector2.new(cx + postInner, cy), Vector2.new(right, cy)
		DRAW.scopePosts[3].From, DRAW.scopePosts[3].To = Vector2.new(cx, cy + postInner), Vector2.new(cx, bot)
		DRAW.scopePosts[4].From, DRAW.scopePosts[4].To = Vector2.new(cx, top), Vector2.new(cx, cy - postInner * 1.15)

		local tickStep = math.floor(R * 0.085)
		local tk = 1
		for m = -4, 4 do
			if m ~= 0 then
				local len = (math.abs(m) % 2 == 0) and 5 or 3
				local lh = DRAW.scopeTicks[tk]; lh.From, lh.To = Vector2.new(cx + m * tickStep, cy - len), Vector2.new(cx + m * tickStep, cy + len); tk += 1
				local lv = DRAW.scopeTicks[tk]; lv.From, lv.To = Vector2.new(cx - len, cy + m * tickStep), Vector2.new(cx + len, cy + m * tickStep); tk += 1
			end
		end

		DRAW.scopeZoomLbl.Position = Vector2.new(cx - math.floor(R * 0.56), cy + math.floor(R * 0.50))
		DRAW.scopeDistLbl.Position = Vector2.new(cx + math.floor(R * 0.28), cy + math.floor(R * 0.50))
		DRAW.scopeTargetLbl.Position = Vector2.new(cx, cy + math.floor(R * 0.58))
	end
end

local function updateHUD(cam)
	if not cam or #DRAW.objs == 0 then return end
	local vp = cam.ViewportSize
	if (vp - DRAW.lastVP).Magnitude > 1 then layoutStaticViewport(vp) end

	local th = THEMES[CFG.themeIdx]
	local wep = WEAPONS[CTRL.weaponId] or WEAPONS.awp
	local hudAlpha = math.clamp(tonumber(_G.WuzSniperHudAlpha) or 0.72, 0.25, 0.95)
	local active = CTRL.equipped
	local scoped = active and wep.hasScope and CTRL.aimAlpha >= 0.82
	local spd = CTRL.moveVelXZ.Magnitude
	local stanceStr = formatStanceTag()
	local cx, cy = vp.X * 0.5, vp.Y * 0.5
	local R = math.floor(math.min(vp.X, vp.Y) * 0.42)

	if (CTRL.lastDeleteAt or 0) > (DRAW.lastSeenDeleteAt or 0) and CTRL.lastDeleteNote ~= "" then
		DRAW.lastSeenDeleteAt = CTRL.lastDeleteAt
		local target, part = string.match(CTRL.lastDeleteNote, "^DELETED:%s*(.-)%s*%[(.-)%]$")
		target = target or "Target"
		part = part or "Torso"
		local isHS = (string.lower(part) == "head")
		if CTRL.hitMarkerHostile then
			DRAW.kills += 1
			DRAW.cash = math.min(16000, DRAW.cash + (isHS and 300 or 100))
		end
		table.insert(DRAW.killfeed, 1, {
			killer = plr.Name,
			victim = CTRL.hitMarkerHostile and target or (target .. " [" .. part .. "]"),
			headshot = isHS,
			at = os.clock(),
		})
		while #DRAW.killfeed > 4 do table.remove(DRAW.killfeed) end
	end

	if active then
		local hit, hitModel, hitHum = performPenetratingRaycast(cam.CFrame.Position, cam.CFrame.LookVector * 1500)
		if hit and hit.Instance then
			CTRL.currentTargetDist = math.floor((hit.Position - cam.CFrame.Position).Magnitude + 0.5)
			if hitModel and hitHum then
				local tp = Players:GetPlayerFromCharacter(hitModel)
				CTRL.currentTargetHostile = true
				CTRL.currentTargetText = string.format("%s  [%s]", tp and tp.Name or hitModel.Name, hit.Instance.Name)
			else
				CTRL.currentTargetHostile = false; CTRL.currentTargetText = ""
			end
		else
			CTRL.currentTargetDist = nil; CTRL.currentTargetHostile = false; CTRL.currentTargetText = ""
		end
	else
		CTRL.currentTargetDist = nil; CTRL.currentTargetHostile = false; CTRL.currentTargetText = ""
	end

	do
		local elapsed = math.floor(os.clock() - DRAW.sessionStart)
		local mins, secs = math.floor(elapsed / 60), elapsed % 60
		local aliveOther = math.max(0, #Players:GetPlayers() - 1)
		DRAW.matchBg.Visible = true; DRAW.matchBg.Transparency = dAlpha(hudAlpha * 0.92)
		DRAW.matchCtBar.Visible = true; DRAW.matchTBar.Visible = true
		DRAW.matchCtLbl.Visible = true; DRAW.matchCtLbl.Text = tostring(DRAW.kills)
		DRAW.matchTimeLbl.Visible = true; DRAW.matchTimeLbl.Text = string.format("%02d:%02d", mins, secs)
		DRAW.matchTLbl.Visible = true; DRAW.matchTLbl.Text = tostring(aliveOther)
	end

	do
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hp = hum and math.clamp(math.floor(hum.Health + 0.5), 0, 999) or 100
		local maxHp = hum and math.max(1, hum.MaxHealth) or 100
		local hpFrac = math.clamp(hp / maxHp, 0, 1)
		local lowHp = hp <= 25
		local hpCol = lowHp and Color3.fromRGB(235, 58, 52) or Color3.fromRGB(244, 246, 250)

		DRAW.cashBg.Visible = true; DRAW.cashBg.Transparency = dAlpha(hudAlpha * 0.9)
		DRAW.cashLbl.Visible = true; DRAW.cashLbl.Text = formatCash(DRAW.cash)
		DRAW.stanceLbl.Visible = true; DRAW.stanceLbl.Text = string.format("%s  %.0f u/s", stanceStr, spd * 12)

		DRAW.hpBg.Visible = true; DRAW.hpBg.Transparency = dAlpha(hudAlpha)
		DRAW.hpCrossH.Visible = true; DRAW.hpCrossH.Color = hpCol
		DRAW.hpCrossV.Visible = true; DRAW.hpCrossV.Color = hpCol
		DRAW.hpLbl.Visible = true; DRAW.hpLbl.Text = tostring(hp); DRAW.hpLbl.Color = hpCol
		DRAW.hpBarBg.Visible = true; DRAW.hpBarFg.Visible = true
		DRAW.hpBarFg.Size = Vector2.new(math.max(1, math.floor(104 * hpFrac)), 3)
		DRAW.hpBarFg.Color = hpCol

		DRAW.hpSep.Visible = true
		DRAW.armShield.Visible = true
		if DRAW.armTip then DRAW.armTip.Visible = true end
		DRAW.armLbl.Visible = true; DRAW.armLbl.Text = "100"
		DRAW.armBarBg.Visible = true; DRAW.armBarFg.Visible = true
		DRAW.armBarFg.Color = th.glow
	end

	do
		local isMobile = UIS.TouchEnabled or _G.WuzSniperMobile
		local aw, ah = 236, 50
		local ax = vp.X - aw - (isMobile and 16 or 20)
		local ay = isMobile and (DRAW.topInset + 102) or (vp.Y - ah - 20)
		local sw, sh = 164, 24
		local sx = vp.X - sw - (isMobile and 16 or 20)
		local slot1Active = active and wep.slot == 1
		local slot2Active = active and wep.slot == 2

		DRAW.slot1Bg.Visible = true; DRAW.slot1Bg.Transparency = dAlpha(slot1Active and hudAlpha or hudAlpha * 0.62)
		DRAW.slot1Bar.Visible = slot1Active; DRAW.slot1Bar.Color = th.glow
		DRAW.slot1Lbl.Visible = true
		DRAW.slot1Lbl.Text = "1  " .. WEAPONS[CTRL.primaryId].name
		DRAW.slot1Lbl.Color = slot1Active and Color3.fromRGB(248, 250, 255) or Color3.fromRGB(145, 152, 166)

		DRAW.slot2Bg.Visible = true; DRAW.slot2Bg.Transparency = dAlpha(slot2Active and hudAlpha or hudAlpha * 0.62)
		DRAW.slot2Bar.Visible = slot2Active; DRAW.slot2Bar.Color = th.glow
		DRAW.slot2Lbl.Visible = true
		DRAW.slot2Lbl.Color = slot2Active and Color3.fromRGB(248, 250, 255) or Color3.fromRGB(145, 152, 166)

		DRAW.slot3Bg.Visible = true; DRAW.slot3Bg.Transparency = dAlpha((not active) and hudAlpha or hudAlpha * 0.55)
		DRAW.slot3Bar.Visible = not active; DRAW.slot3Bar.Color = Color3.fromRGB(238, 242, 250)
		DRAW.slot3Lbl.Visible = true
		DRAW.slot3Lbl.Color = (not active) and Color3.fromRGB(248, 250, 255) or Color3.fromRGB(145, 152, 166)

		DRAW.ammoBg.Visible = active; DRAW.ammoBg.Transparency = dAlpha(hudAlpha)
		DRAW.ammoLbl.Visible = active
		DRAW.resLbl.Visible = active
		DRAW.stateLbl.Visible = active
		DRAW.hintLbl.Visible = true
		DRAW.hintLbl.Text = active
			and "[LMB] Fire  â€¢  [1/2] Armas  â€¢  [4/G] AWP/AK47  â€¢  [R] Reload  â€¢  [F] Holster"
			or "[1] Primary  â€¢  [2] Deagle  â€¢  [4/G] AWP/AK47  â€¢  [T] Theme  â€¢  [F6] Stop"
		local hintW = measureTextW(DRAW.hintLbl, #DRAW.hintLbl.Text)
		DRAW.hintLbl.Position = Vector2.new(vp.X - hintW - 20, vp.Y - 16)

		local pipCount = math.min(7, wep.maxAmmo)
		for i = 1, 7 do
			local pip = DRAW.ammoPips[i]
			pip.Visible = active and (i <= pipCount) and (wep.maxAmmo <= 7)
			if pip.Visible then
				local filled = i <= CTRL.ammo
				pip.Color = filled and Color3.fromRGB(244, 246, 250) or Color3.fromRGB(64, 70, 84)
				pip.Transparency = dAlpha(filled and 0.95 or 0.38)
			end
		end

		if active then
			local lowAmmo = CTRL.ammo <= math.max(1, math.floor(wep.maxAmmo * 0.2))
			DRAW.ammoLbl.Text = tostring(CTRL.ammo)
			DRAW.ammoLbl.Color = lowAmmo and Color3.fromRGB(235, 58, 52) or Color3.fromRGB(246, 248, 252)
			DRAW.resLbl.Text = "/ " .. tostring(wep.maxAmmo)

			local progFrac = 0
			if CTRL.reloading then
				local tot = CTRL.reloadFromEmpty and wep.reloadTime or (wep.reloadTime * 0.78)
				progFrac = 1 - math.clamp(CTRL.reloadTimer / math.max(0.05, tot), 0, 1)
				DRAW.stateLbl.Text = CTRL.reloadFromEmpty and "RELOADING (EMPTY)" or "TACTICAL RELOAD"
				DRAW.stateLbl.Color = Color3.fromRGB(242, 196, 78)
			elseif CTRL.boltTimer > 0 then
				progFrac = 1 - math.clamp(CTRL.boltTimer / CFG.boltTime, 0, 1)
				DRAW.stateLbl.Text = "BOLT CYCLE"; DRAW.stateLbl.Color = Color3.fromRGB(162, 208, 255)
			elseif CTRL.inspecting then
				DRAW.stateLbl.Text = "INSPECT"; DRAW.stateLbl.Color = Color3.fromRGB(172, 232, 196)
			elseif scoped then
				DRAW.stateLbl.Text = string.format("ZOOM %.1fx", CFG.baseFOV / math.max(1, CFG.scopeFOV))
				DRAW.stateLbl.Color = th.glow
			elseif (CTRL.sprintAlpha or 0) > 0.45 then
				DRAW.stateLbl.Text = "SPRINT"; DRAW.stateLbl.Color = Color3.fromRGB(236, 212, 138)
			else
				DRAW.stateLbl.Text = (CTRL.transition == "equip") and "DRAWING" or (wep.name .. " READY")
				DRAW.stateLbl.Color = Color3.fromRGB(148, 224, 168)
			end
			local stW = measureTextW(DRAW.stateLbl, #DRAW.stateLbl.Text)
			if isMobile then
				local sy = ay + ah + 6
				DRAW.slot1Bg.Position = Vector2.new(sx, sy); DRAW.slot1Bar.Position = Vector2.new(sx + sw - 3, sy); DRAW.slot1Lbl.Position = Vector2.new(sx + 12, sy + 5)
				DRAW.slot2Bg.Position = Vector2.new(sx, sy + 28); DRAW.slot2Bar.Position = Vector2.new(sx + sw - 3, sy + 28); DRAW.slot2Lbl.Position = Vector2.new(sx + 12, sy + 33)
				DRAW.slot3Bg.Position = Vector2.new(sx, sy + 56); DRAW.slot3Bar.Position = Vector2.new(sx + sw - 3, sy + 56); DRAW.slot3Lbl.Position = Vector2.new(sx + 12, sy + 61)
				DRAW.stateLbl.Position = Vector2.new(vp.X - stW - 16, sy + 86)
				DRAW.hintLbl.Visible = false
			else
				DRAW.stateLbl.Position = Vector2.new(vp.X - stW - 26, ay - 106)
				DRAW.slot1Bg.Position = Vector2.new(sx, ay - 30); DRAW.slot1Bar.Position = Vector2.new(sx + sw - 3, ay - 30); DRAW.slot1Lbl.Position = Vector2.new(sx + 12, ay - 25)
				DRAW.slot2Bg.Position = Vector2.new(sx, ay - 58); DRAW.slot2Bar.Position = Vector2.new(sx + sw - 3, ay - 58); DRAW.slot2Lbl.Position = Vector2.new(sx + 12, ay - 53)
				DRAW.slot3Bg.Position = Vector2.new(sx, ay - 86); DRAW.slot3Bar.Position = Vector2.new(sx + sw - 3, ay - 86); DRAW.slot3Lbl.Position = Vector2.new(sx + 12, ay - 81)
			end

			DRAW.ammoProg.Visible = (progFrac > 0.01)
			DRAW.ammoProg.Size = Vector2.new(math.floor(aw * progFrac), 3)
			DRAW.ammoProg.Color = CTRL.reloading and Color3.fromRGB(242, 196, 78) or th.glow
		else
			DRAW.ammoProg.Visible = false
			if isMobile then
				local sy = ay
				DRAW.slot1Bg.Position = Vector2.new(sx, sy); DRAW.slot1Bar.Position = Vector2.new(sx + sw - 3, sy); DRAW.slot1Lbl.Position = Vector2.new(sx + 12, sy + 5)
				DRAW.slot2Bg.Position = Vector2.new(sx, sy + 28); DRAW.slot2Bar.Position = Vector2.new(sx + sw - 3, sy + 28); DRAW.slot2Lbl.Position = Vector2.new(sx + 12, sy + 33)
				DRAW.slot3Bg.Position = Vector2.new(sx, sy + 56); DRAW.slot3Bar.Position = Vector2.new(sx + sw - 3, sy + 56); DRAW.slot3Lbl.Position = Vector2.new(sx + 12, sy + 61)
				DRAW.hintLbl.Visible = false
			else
				local hy = vp.Y - 24
				DRAW.slot1Bg.Position = Vector2.new(sx, hy - 30); DRAW.slot1Bar.Position = Vector2.new(sx + sw - 3, hy - 30); DRAW.slot1Lbl.Position = Vector2.new(sx + 12, hy - 25)
				DRAW.slot2Bg.Position = Vector2.new(sx, hy - 58); DRAW.slot2Bar.Position = Vector2.new(sx + sw - 3, hy - 58); DRAW.slot2Lbl.Position = Vector2.new(sx + 12, hy - 53)
				DRAW.slot3Bg.Position = Vector2.new(sx, hy - 86); DRAW.slot3Bar.Position = Vector2.new(sx + sw - 3, hy - 86); DRAW.slot3Lbl.Position = Vector2.new(sx + 12, hy - 81)
			end
		end
	end

	do
		local now = os.clock()
		local yCursor = DRAW.topInset + 14
		for i = #DRAW.killfeed, 1, -1 do
			if (now - DRAW.killfeed[i].at) > 5.5 then table.remove(DRAW.killfeed, i) end
		end
		for i = 1, 4 do
			local r = DRAW.kfRows[i]
			local entry = DRAW.killfeed[i]
			if entry then
				local age = now - entry.at
				local alpha = 1 - math.clamp((age - 4.7) / 0.8, 0, 1)
				r.killer.Text = entry.killer
				r.victim.Text = entry.victim
				local kW = measureTextW(r.killer, #entry.killer)
				local vW = measureTextW(r.victim, #entry.victim)
				local hsSpace = entry.headshot and 20 or 0
				local iconW = 36 + hsSpace
				local boxW = math.floor(kW + iconW + vW + 26)
				local boxH = 24
				local isMobile = UIS.TouchEnabled or _G.WuzSniperMobile
				local bx = isMobile and (vp.X - boxW - 290) or (vp.X - boxW - 20)
				local by = yCursor

				r.bg.Visible = true; r.bg.Position, r.bg.Size = Vector2.new(bx, by), Vector2.new(boxW, boxH)
				r.bg.Transparency = dAlpha(0.76 * alpha)
				r.border.Visible = true; r.border.Position, r.border.Size = Vector2.new(bx, by), Vector2.new(boxW, boxH)
				r.border.Transparency = dAlpha(0.95 * alpha)

				r.killer.Visible = true; r.killer.Position = Vector2.new(bx + 9, by + 4); r.killer.Transparency = dAlpha(alpha)
				local ix = bx + 15 + kW
				r.awpBody.Visible = true; r.awpBody.Position = Vector2.new(ix, by + 11); r.awpBody.Transparency = dAlpha(alpha)
				r.awpScope.Visible = true; r.awpScope.Position = Vector2.new(ix + 5, by + 8); r.awpScope.Transparency = dAlpha(alpha)
				r.awpBarl.Visible = true; r.awpBarl.From, r.awpBarl.To = Vector2.new(ix + 16, by + 12), Vector2.new(ix + 28, by + 12)
				r.awpBarl.Transparency = dAlpha(alpha)

				if entry.headshot then
					r.hsRing.Visible = true; r.hsRing.Position = Vector2.new(ix + 37, by + 12); r.hsRing.Transparency = dAlpha(alpha)
					r.hsDot.Visible = true; r.hsDot.Position = Vector2.new(ix + 37, by + 12); r.hsDot.Transparency = dAlpha(alpha)
				else
					r.hsRing.Visible = false; r.hsDot.Visible = false
				end

				r.victim.Visible = true; r.victim.Position = Vector2.new(ix + 34 + hsSpace, by + 4); r.victim.Transparency = dAlpha(alpha)
				yCursor += boxH + 5
			else
				r.bg.Visible = false; r.border.Visible = false; r.killer.Visible = false
				r.awpBody.Visible = false; r.awpScope.Visible = false; r.awpBarl.Visible = false
				r.hsRing.Visible = false; r.hsDot.Visible = false; r.victim.Visible = false
			end
		end
	end

	do
		for i = 1, 4 do
			DRAW.scopeSquares[i].Visible = scoped
			DRAW.scopePosts[i].Visible = scoped
		end
		for _, tr in ipairs(DRAW.scopeTris) do tr.Visible = scoped end
				if DRAW.scopeFallback then DRAW.scopeFallback.Visible = scoped end
		DRAW.scopeShadow.Visible = scoped
		DRAW.scopeRing.Visible = scoped
		DRAW.scopeLineH.Visible = scoped
		DRAW.scopeLineV.Visible = scoped
		for i = 1, 16 do DRAW.scopeTicks[i].Visible = scoped end

		local blur = scoped and (_G.WuzSniperScopeBlur ~= false) and math.clamp(spd / CFG.runSpeed, 0, 1) * 4.2 or 0
		local showBlur = blur > 0.25
		DRAW.scopeBlurH1.Visible = showBlur; DRAW.scopeBlurH2.Visible = showBlur
		DRAW.scopeBlurV1.Visible = showBlur; DRAW.scopeBlurV2.Visible = showBlur
		if showBlur then
			local left, right, top, bot = cx - R, cx + R, cy - R, cy + R
			DRAW.scopeBlurH1.From, DRAW.scopeBlurH1.To = Vector2.new(left, cy - blur), Vector2.new(right, cy - blur)
			DRAW.scopeBlurH2.From, DRAW.scopeBlurH2.To = Vector2.new(left, cy + blur), Vector2.new(right, cy + blur)
			DRAW.scopeBlurV1.From, DRAW.scopeBlurV1.To = Vector2.new(cx - blur, top), Vector2.new(cx - blur, bot)
			DRAW.scopeBlurV2.From, DRAW.scopeBlurV2.To = Vector2.new(cx + blur, top), Vector2.new(cx + blur, bot)
		end

		DRAW.scopeZoomLbl.Visible = scoped
		DRAW.scopeDistLbl.Visible = scoped
		DRAW.scopeTargetLbl.Visible = scoped and (CTRL.currentTargetText ~= "")
		if scoped then
			DRAW.scopeZoomLbl.Text = string.format("%.1fx  [%d]", CFG.baseFOV / math.max(1, CFG.scopeFOV), CFG.scopeFOV)
			DRAW.scopeDistLbl.Text = CTRL.currentTargetDist and (tostring(CTRL.currentTargetDist) .. "m") or "---m"
			DRAW.scopeTargetLbl.Text = CTRL.currentTargetText
		end
	end

	do
		local showCH = active and not scoped and (_G.WuzSniperCrosshair ~= false) and not wep.hasScope
		if showCH then
			local gap = math.floor(4 + (spd / CFG.runSpeed) * 9 + CTRL.recoilPos.Z * 26)
			local len = 7
			local dirs = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
			for i = 1, 4 do
				local dx, dy = dirs[i][1], dirs[i][2]
				local p0 = Vector2.new(cx + dx * gap, cy + dy * gap)
				local p1 = Vector2.new(cx + dx * (gap + len), cy + dy * (gap + len))
				DRAW.chOut[i].Visible = true; DRAW.chOut[i].From, DRAW.chOut[i].To = p0, p1
				DRAW.chFg[i].Visible = true; DRAW.chFg[i].From, DRAW.chFg[i].To = p0, p1
				DRAW.chFg[i].Color = CTRL.currentTargetHostile and Color3.fromRGB(255, 68, 68) or Color3.fromRGB(76, 255, 104)
			end
			DRAW.chDotOut.Visible = true; DRAW.chDotOut.Position = Vector2.new(cx - 2, cy - 2)
			DRAW.chDot.Visible = true; DRAW.chDot.Position = Vector2.new(cx - 1, cy - 1)
			DRAW.chDot.Color = CTRL.currentTargetHostile and Color3.fromRGB(255, 68, 68) or Color3.fromRGB(76, 255, 104)
		else
			for i = 1, 4 do DRAW.chOut[i].Visible = false; DRAW.chFg[i].Visible = false end
			DRAW.chDotOut.Visible = false; DRAW.chDot.Visible = false
		end
	end

	do
		local showHM = (CTRL.hitMarkerTimer > 0)
		local hmCol = CTRL.hitMarkerHostile and Color3.fromRGB(255, 58, 66) or Color3.fromRGB(246, 248, 252)
		local d0, d1 = 6, 13
		local diag = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
		for i = 1, 4 do
			local ln = DRAW.hitLines[i]
			ln.Visible = showHM
			if showHM then
				ln.Color = hmCol
				ln.From = Vector2.new(cx + diag[i][1] * d0, cy + diag[i][2] * d0)
				ln.To   = Vector2.new(cx + diag[i][1] * d1, cy + diag[i][2] * d1)
			end
		end
	end
end

-------------------------------------------------------------------
-- MOBILE TOUCH UI (AUTO-ENABLED ON TOUCH DEVICES OR _G.WuzSniperMobile)
-------------------------------------------------------------------
local MOBILE_GUI = nil

local function buildMobileUI()
	if MOBILE_GUI and MOBILE_GUI.Parent then MOBILE_GUI:Destroy() end
	if not (UIS.TouchEnabled or _G.WuzSniperMobile) then return end

	local pg = plr:FindFirstChildOfClass("PlayerGui")
	if not pg then return end

	local sg = Instance.new("ScreenGui")
	sg.Name = "WuzSniper_MobileUI"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.Parent = pg
	MOBILE_GUI = sg

	local function makeBtn(text, pos, size, bgCol, onDown, onUp)
		local b = Instance.new("TextButton")
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 14
		b.TextColor3 = Color3.fromRGB(244, 246, 250)
		b.BackgroundColor3 = bgCol or Color3.fromRGB(20, 24, 32)
		b.BackgroundTransparency = 0.30
		b.Position = pos
		b.Size = size
		b.AutoButtonColor = true
		b.Parent = sg
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = b
		local s = Instance.new("UIStroke")
		s.Color = Color3.fromRGB(90, 100, 120)
		s.Thickness = 1.2
		s.Parent = b
		if onDown then b.MouseButton1Down:Connect(onDown) end
		if onUp then b.MouseButton1Up:Connect(onUp) end
		return b
	end

	makeBtn("FIRE", UDim2.new(1, -110, 1, -145), UDim2.new(0, 86, 0, 86), Color3.fromRGB(190, 44, 52),
		function() CTRL.fireHeld = true; fireWeapon() end,
		function() CTRL.fireHeld = false end)
	makeBtn("AIM", UDim2.new(1, -206, 1, -135), UDim2.new(0, 74, 0, 62), Color3.fromRGB(34, 42, 58),
		function() if CTRL.equipped then CTRL.aimToggle = not CTRL.aimToggle end end)
	makeBtn("RLD", UDim2.new(1, -196, 1, -210), UDim2.new(0, 64, 0, 48), Color3.fromRGB(34, 42, 58),
		function() startReload() end)
	makeBtn("EQP", UDim2.new(1, -110, 1, -220), UDim2.new(0, 68, 0, 48), Color3.fromRGB(34, 42, 58),
		function() toggleEquip() end)
	makeBtn("SWP", UDim2.new(1, -110, 1, -278), UDim2.new(0, 68, 0, 44), Color3.fromRGB(34, 42, 58),
		function()
			local nextPrim = (CTRL.primaryId == "awp") and "ak47" or "awp"
			switchWeapon(nextPrim)
		end)
	makeBtn("CRCH", UDim2.new(0, 24, 1, -140), UDim2.new(0, 68, 0, 48), Color3.fromRGB(34, 42, 58),
		function() CTRL.crouchToggle = not CTRL.crouchToggle end)
end

-------------------------------------------------------------------
-- CLEANUP, RENDER LOOP, INPUTS & GLOBAL CONTROLS
-------------------------------------------------------------------
local function cleanup()
	if not STATE.alive then return end
	STATE.alive = false
	STATE.epoch += 1
	pcall(function() RunService:UnbindFromRenderStep(RENDER_STEP_NAME) end)

	for _, conn in ipairs(STATE.connections) do
		pcall(function() conn:Disconnect() end)
	end
	STATE.connections = {}

	for _, proj in ipairs(CTRL.projectiles) do destroyLocalBulletVisual(proj) end
	CTRL.projectiles = {}

	for _, o in ipairs(DRAW.objs) do
		pcall(function() if o.Remove then o:Remove() else o:Destroy() end end)
	end
	DRAW.objs = {}

	if MOBILE_GUI and MOBILE_GUI.Parent then pcall(function() MOBILE_GUI:Destroy() end) end
	MOBILE_GUI = nil

	if SFX.folder and SFX.folder.Parent then pcall(function() SFX.folder:Destroy() end) end
	SFX.folder = nil

	restoreCameraAndMouse()
	restoreMovement()
	hideLocalRealBody(getCharParts(getChar()), false)
	syncRealBodyVisibility(false)
end

env.WuzSniperCleanup = cleanup

initSounds()
buildHUD()
buildMobileUI()

local okScan, scanRes = pcall(buildOrScan)
if not okScan then
	warn("[WuzSniper] Init failed: " .. tostring(scanRes))
	cleanup()
	return
end

local function bindInput()
	STATE.connections[#STATE.connections + 1] = UIS.InputBegan:Connect(function(inp, gp)
		if gp or UIS:GetFocusedTextBox() or GuiService.MenuIsOpen then return end
		local kc = inp.KeyCode
		if kc == Enum.KeyCode.F6 then
			_G.WuzSniperStop = true
			cleanup()
		elseif kc == Enum.KeyCode.One or kc == Enum.KeyCode.F then
			if CTRL.equipped and WEAPONS[CTRL.weaponId].slot == 1 then
				toggleEquip()
			else
				switchWeapon(CTRL.primaryId)
			end
		elseif kc == Enum.KeyCode.Two then
			switchWeapon("deagle")
		elseif kc == Enum.KeyCode.Three then
			if CTRL.equipped or CTRL.transition == "equip" then toggleEquip() end
		elseif kc == Enum.KeyCode.Four or kc == Enum.KeyCode.G then
			local nextPrim = (CTRL.primaryId == "awp") and "ak47" or "awp"
			switchWeapon(nextPrim)
		elseif kc == Enum.KeyCode.R then
			startReload()
		elseif kc == Enum.KeyCode.V then
			if CTRL.equipped and CTRL.transition == nil and not CTRL.reloading and CTRL.boltTimer <= 0 then
				CTRL.inspecting = true
				CTRL.inspectTimer = CFG.inspectTime
				CTRL.inspectVariant = ((CTRL.inspectVariant or 0) % 3) + 1
			end
		elseif kc == Enum.KeyCode.T then
			paintAll(CFG.themeIdx + 1)
		elseif kc == Enum.KeyCode.B then
			task.spawn(function() pcall(buildOrScan) end)
		elseif kc == Enum.KeyCode.Q then
			if CTRL.equipped then CTRL.aimToggle = not CTRL.aimToggle end
		elseif kc == Enum.KeyCode.LeftControl or kc == Enum.KeyCode.C then
			CTRL.crouchHold = true
		elseif kc == Enum.KeyCode.Space then
			CTRL.jumpBuffer = 0.14
		elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
			CTRL.fireHeld = true
			fireWeapon()
		elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
			CTRL.aimHold = true
		end
	end)

	STATE.connections[#STATE.connections + 1] = UIS.InputEnded:Connect(function(inp)
		local kc = inp.KeyCode
		if kc == Enum.KeyCode.LeftControl or kc == Enum.KeyCode.C then
			CTRL.crouchHold = false
		elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
			CTRL.fireHeld = false
		elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
			CTRL.aimHold = false
		end
	end)

	STATE.connections[#STATE.connections + 1] = UIS.InputChanged:Connect(function(inp, gp)
		if gp then return end
		if inp.UserInputType == Enum.UserInputType.MouseWheel and CTRL.equipped and CTRL.weaponId == "awp" and CTRL.aimAlpha > 0.5 then
			CFG.scopeFOV = math.clamp(CFG.scopeFOV - inp.Position.Z * 3, 7, 36)
			playSFX("scope_zoom", 0.55)
		end
	end)

	STATE.connections[#STATE.connections + 1] = plr.CharacterAdded:Connect(function()
		CTRL.rayDirty = true
		CTRL.serverBodyHidden = nil
		task.delay(0.6, function()
			if STATE.alive then pcall(buildOrScan) end
		end)
	end)
end

bindInput()

-------------------------------------------------------------------
-- SCOPE AIM ASSIST TARGET FINDER
-------------------------------------------------------------------
local function getScopeAimTarget(cam, maxDeg)
	local camPos = cam.CFrame.Position
	local camLook = cam.CFrame.LookVector
	local minDot = math.cos(math.rad(maxDeg or 3.5))
	local bestDot, bestPos = minDot, nil

	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= plr and p.Character then
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			local aimPart = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and aimPart then
				local dir = aimPart.Position - camPos
				local dist = dir.Magnitude
				if dist > 2 and dist < 1500 then
					local dot = camLook:Dot(dir / dist)
					if dot > bestDot then
						bestDot = dot
						bestPos = aimPart.Position
					end
				end
			end
		end
	end
	return bestPos
end

RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not STATE.alive or _G.WuzSniperStop then cleanup(); return end
	dt = math.min(dt, 0.05)
	CTRL.timeAcc += dt

	local cam = workspace.CurrentCamera
	local parts = getCharParts(getChar())
	if not cam or not parts or not parts.hrp or not parts.hum then return end

	if CTRL.fireCooldown > 0 then CTRL.fireCooldown = math.max(0, CTRL.fireCooldown - dt) end
	if CTRL.hitMarkerTimer > 0 then CTRL.hitMarkerTimer = math.max(0, CTRL.hitMarkerTimer - dt) end
	if CTRL.fxTimer > 0 then CTRL.fxTimer = math.max(0, CTRL.fxTimer - dt) end

	local wep = WEAPONS[CTRL.weaponId] or WEAPONS.awp
	if CTRL.fireHeld and wep.auto and CTRL.equipped and CTRL.transition == nil and not CTRL.reloading and CTRL.fireCooldown <= 0 then
		fireWeapon()
	end

	if CTRL.transition == "equip" then
		CTRL.transAlpha = math.min(1, CTRL.transAlpha + dt / math.max(0.1, wep.equipTime))
		if CTRL.transAlpha >= 1 then
			CTRL.transition = nil; CTRL.equipped = true; CTRL.equipSettle = 1
			if CTRL.dolly.active then stopDolly() end
			enterFirstPerson()
		end
	elseif CTRL.transition == "holster" then
		CTRL.transAlpha = math.max(0, CTRL.transAlpha - dt / CFG.holsterTime)
		if CTRL.transAlpha <= 0 then
			CTRL.transition = nil; CTRL.equipped = false
		end
	end

	stepDolly(dt, cam)

	if CTRL.postShotHold > 0 then
		CTRL.postShotHold = math.max(0, CTRL.postShotHold - dt)
		if CTRL.postShotHold <= 0 and CTRL.weaponId == "awp" and CTRL.ammo > 0 then
			CTRL.boltTimer = CFG.boltTime
		end
	end
	if CTRL.boltTimer > 0 then
		CTRL.boltTimer = math.max(0, CTRL.boltTimer - dt)
	end
	if CTRL.reloading then
		CTRL.reloadTimer -= dt
		if CTRL.reloadTimer <= 0 then
			CTRL.reloading = false
			CTRL.ammo = wep.maxAmmo
			CTRL.ammoByWep[CTRL.weaponId] = CTRL.ammo
			if _G.WuzSniperAutoRescope and CTRL.aimHold then CTRL.aimToggle = false end
		end
	end
	if CTRL.inspecting then
		CTRL.inspectTimer -= dt
		if CTRL.inspectTimer <= 0 then CTRL.inspecting = false end
	end

	local wantAim = CTRL.equipped and CTRL.transition == nil and not CTRL.reloading and (CTRL.aimHold or CTRL.aimToggle)
	CTRL.aimAlpha += ((wantAim and 1 or 0) - CTRL.aimAlpha) * (1 - math.exp(-16 * dt))

	local nowScoped = CTRL.equipped and wep.hasScope and CTRL.aimAlpha >= 0.82
	if nowScoped ~= CTRL.prevScoped then
		CTRL.prevScoped = nowScoped
		playSFX(nowScoped and "scope_in" or "scope_out")
	end

	if CTRL.equipped then
		enterFirstPerson()
		local adsFOV = (CTRL.weaponId == "awp") and CFG.scopeFOV or wep.fovADS
		local targetFOV = CFG.baseFOV + (adsFOV - CFG.baseFOV) * CTRL.aimAlpha + CTRL.fovKick
		local fovSpeed = (CTRL.aimAlpha > 0.1) and 11 or 16
		cam.FieldOfView += (targetFOV - cam.FieldOfView) * (1 - math.exp(-fovSpeed * dt))
		CTRL.fovKick *= math.exp(-12 * dt)

		-- Sensitivity scales down with zoom so the scope stays controllable
		local baseSens = CTRL.savedSens or UIS.MouseDeltaSensitivity
		local zoomScale = math.clamp(cam.FieldOfView / CFG.baseFOV, 0.15, 1)
		UIS.MouseDeltaSensitivity = baseSens * (1 - (1 - zoomScale) * 0.75 * CTRL.aimAlpha)

		-- Scoped aim assist (cone + strength are globals)
		if _G.WuzSniperAimAssist ~= false and CTRL.aimAlpha > 0.85 then
			local lockPos = getScopeAimTarget(cam, _G.WuzSniperAimAssistCone or 3.5)
			if lockPos then
				local targetCF = CFrame.lookAt(cam.CFrame.Position, lockPos)
				local k = 1 - math.exp(-(_G.WuzSniperAimAssistStrength or 5.5) * dt)
				cam.CFrame = cam.CFrame:Lerp(targetCF, k)
			end
		end

		if CTRL.camKickPitch and math.abs(CTRL.camKickPitch) > 1e-4 then
			cam.CFrame = cam.CFrame * CFrame.Angles(CTRL.camKickPitch, CTRL.camKickYaw or 0, CTRL.camKickRoll or 0)
			local kd = math.exp(-14 * dt)
			CTRL.camKickPitch *= kd
			CTRL.camKickYaw = (CTRL.camKickYaw or 0) * kd
			CTRL.camKickRoll = (CTRL.camKickRoll or 0) * kd
		end
	end

	stepCustomMovement(dt, cam, parts)
	stepShell(dt)
	stepProjectiles(dt)

	local boneCFs = evaluateRig(dt, cam, parts)
	applyLocalVisuals(boneCFs)
	hideLocalRealBody(parts, true)
	syncRealBodyVisibility(true)
	updateHUD(cam)

	-- Batch F3X server sync
	local ep = getF3XEndpoint(true)
	if ep and STATE.inFlightBatches < CFG.maxInflightBatches and (os.clock() - STATE.lastSendAt) >= CFG.sendTick then
		local moveItems, matItems = {}, {}
		for i = 1, TOTAL do
			local b = STATE.blocks[i]
			if b and b.part and b.part.Parent and not b.inTransit then
				if (b.targetCF.Position - b.serverCF.Position).Magnitude > 0.04 or not b.targetCF.Rotation:FuzzyEq(b.serverCF.Rotation, 0.02) then
					moveItems[#moveItems + 1] = { block = b, item = { Part = b.part, CFrame = b.targetCF } }
				end
				local wantT = desiredBlockTransparency(b)
				if math.abs(wantT - (b.serverTrans or 0)) > 0.05 and not b.matInTransit then
					matItems[#matItems + 1] = { block = b, item = { Part = b.part, Material = resolveBlockMaterial(b), Transparency = wantT } }
				end
			end
			if #moveItems >= CFG.batchSize then break end
		end
		if #moveItems > 0 then
			STATE.lastSendAt = os.clock()
			STATE.inFlightBatches += 1
			local lot = {}
			for _, e in ipairs(moveItems) do e.block.inTransit = true; lot[#lot + 1] = e.item end
			task.spawn(function()
				local ok, res = pcall(function() return ep:InvokeServer("SyncMove", lot) end)
				STATE.inFlightBatches = math.max(0, STATE.inFlightBatches - 1)
				for _, e in ipairs(moveItems) do
					e.block.inTransit = false
					if ok and res ~= false then e.block.serverCF = e.item.CFrame end
				end
			end)
		end
		if #matItems > 0 then
			local lot = {}
			for _, e in ipairs(matItems) do e.block.matInTransit = true; lot[#lot + 1] = e.item end
			task.spawn(function()
				local ok, res = pcall(function() return ep:InvokeServer("SyncMaterial", lot) end)
				for _, e in ipairs(matItems) do
					e.block.matInTransit = false
					if ok and res ~= false then e.block.serverTrans = e.item.Transparency end
				end
			end)
		end
	end
end)
