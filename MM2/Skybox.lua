-- Skybox Changer GUI (skybox only + draggable open button)
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("SkyboxChangerGui")
if old then old:Destroy() end

local PRESETS = {
	{
		Name = "Purple Nebula",
		Bk = "rbxassetid://159454299",
		Dn = "rbxassetid://159454296",
		Ft = "rbxassetid://159454293",
		Lf = "rbxassetid://159454286",
		Rt = "rbxassetid://159454300",
		Up = "rbxassetid://159454288",
	},
	{
		Name = "Purple Galaxy",
		Bk = "http://www.roblox.com/asset/?id=171410628",
		Dn = "http://www.roblox.com/asset/?id=171410649",
		Ft = "http://www.roblox.com/asset/?id=171410620",
		Lf = "http://www.roblox.com/asset/?id=171410666",
		Rt = "http://www.roblox.com/asset/?id=171410657",
		Up = "http://www.roblox.com/asset/?id=171410636",
	},
	{
		Name = "Vaporwave",
		Bk = "rbxassetid://1417494030",
		Dn = "rbxassetid://1417494146",
		Ft = "rbxassetid://1417494253",
		Lf = "rbxassetid://1417494402",
		Rt = "rbxassetid://1417494499",
		Up = "rbxassetid://1417494643",
	},
	{
		Name = "Twilight",
		Bk = "rbxassetid://264908339",
		Dn = "rbxassetid://264907909",
		Ft = "rbxassetid://264909420",
		Lf = "rbxassetid://264909758",
		Rt = "rbxassetid://264908886",
		Up = "rbxassetid://264907379",
	},
	{
		Name = "Dark Night",
		Bk = "rbxassetid://570555736",
		Dn = "rbxassetid://570555964",
		Ft = "rbxassetid://570555800",
		Lf = "rbxassetid://570555840",
		Rt = "rbxassetid://570555882",
		Up = "rbxassetid://570555929",
	},
}

local function applySky(faces)
	for _, child in ipairs(Lighting:GetChildren()) do
		if child:IsA("Sky") then
			child:Destroy()
		end
	end

	local sky = Instance.new("Sky")
	sky.Name = "CustomSkybox"
	sky.SkyboxBk = faces.Bk
	sky.SkyboxDn = faces.Dn
	sky.SkyboxFt = faces.Ft
	sky.SkyboxLf = faces.Lf
	sky.SkyboxRt = faces.Rt
	sky.SkyboxUp = faces.Up
	sky.Parent = Lighting
	-- lighting left untouched on purpose
end

local gui = Instance.new("ScreenGui")
gui.Name = "SkyboxChangerGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local openBtn = Instance.new("TextButton")
openBtn.Name = "OpenButton"
openBtn.Size = UDim2.new(0, 140, 0, 36)
openBtn.Position = UDim2.new(1, -156, 0.5, -18)
openBtn.AnchorPoint = Vector2.new(0, 0)
openBtn.BackgroundColor3 = Color3.fromRGB(28, 18, 48)
openBtn.BorderSizePixel = 0
openBtn.Text = "Skyboxes"
openBtn.TextColor3 = Color3.fromRGB(230, 210, 255)
openBtn.Font = Enum.Font.GothamBold
openBtn.TextSize = 14
openBtn.Active = true
openBtn.Parent = gui

local openCorner = Instance.new("UICorner")
openCorner.CornerRadius = UDim.new(0, 8)
openCorner.Parent = openBtn

local openStroke = Instance.new("UIStroke")
openStroke.Color = Color3.fromRGB(140, 90, 220)
openStroke.Thickness = 1.5
openStroke.Parent = openBtn

-- drag the small button (click without drag still opens)
local dragging = false
local dragMoved = false
local dragStart = nil
local startPos = nil
local DRAG_THRESHOLD = 6

local function clampOpenBtn(pos)
	local cam = workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1920, 1080)
	local x = math.clamp(pos.X.Offset, 0, math.max(0, vs.X - openBtn.AbsoluteSize.X))
	local y = math.clamp(pos.Y.Offset, 0, math.max(0, vs.Y - openBtn.AbsoluteSize.Y))
	return UDim2.new(0, x, 0, y)
end

openBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragMoved = false
		dragStart = input.Position
		startPos = openBtn.Position
	end
end)

openBtn.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging then return end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end

	local delta = input.Position - dragStart
	if delta.Magnitude >= DRAG_THRESHOLD then
		dragMoved = true
	end
	if not dragMoved then return end

	openBtn.Position = clampOpenBtn(UDim2.new(
		0,
		startPos.X.Offset + delta.X,
		0,
		startPos.Y.Offset + delta.Y
	))
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 320, 0, 420)
panel.Position = UDim2.new(1, -340, 0.5, -210)
panel.BackgroundColor3 = Color3.fromRGB(18, 12, 32)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(120, 70, 200)
panelStroke.Thickness = 1.5
panelStroke.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -48, 0, 40)
title.Position = UDim2.new(0, 14, 0, 6)
title.BackgroundTransparency = 1
title.Text = "Skybox Changer"
title.TextColor3 = Color3.fromRGB(235, 220, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 32, 0, 32)
closeBtn.Position = UDim2.new(1, -40, 0, 8)
closeBtn.BackgroundColor3 = Color3.fromRGB(40, 24, 60)
closeBtn.BorderSizePixel = 0
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 200, 220)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Parent = panel

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = closeBtn

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -24, 0, 210)
list.Position = UDim2.new(0, 12, 0, 50)
list.BackgroundColor3 = Color3.fromRGB(24, 16, 40)
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = panel

local listCorner = Instance.new("UICorner")
listCorner.CornerRadius = UDim.new(0, 8)
listCorner.Parent = list

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingBottom = UDim.new(0, 8)
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = list

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -24, 0, 20)
status.Position = UDim2.new(0, 12, 0, 268)
status.BackgroundTransparency = 1
status.Text = "Pick a sky, or paste custom IDs below."
status.TextColor3 = Color3.fromRGB(180, 160, 210)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local faceBoxes = {}
local facesOrder = { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }
for i, face in ipairs(facesOrder) do
	local col = ((i - 1) % 2)
	local row = math.floor((i - 1) / 2)
	local x = 12 + col * 154
	local y = 292 + row * 28

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0, 24, 0, 24)
	label.Position = UDim2.new(0, x, 0, y)
	label.BackgroundTransparency = 1
	label.Text = face
	label.TextColor3 = Color3.fromRGB(200, 180, 240)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 11
	label.Parent = panel

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0, 120, 0, 24)
	box.Position = UDim2.new(0, x + 26, 0, y)
	box.BackgroundColor3 = Color3.fromRGB(30, 20, 48)
	box.BorderSizePixel = 0
	box.PlaceholderText = "id"
	box.Text = ""
	box.TextColor3 = Color3.fromRGB(230, 220, 255)
	box.PlaceholderColor3 = Color3.fromRGB(120, 100, 150)
	box.Font = Enum.Font.Gotham
	box.TextSize = 11
	box.ClearTextOnFocus = false
	box.Parent = panel

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = box
	faceBoxes[face] = box
end

local applyCustom = Instance.new("TextButton")
applyCustom.Size = UDim2.new(1, -24, 0, 32)
applyCustom.Position = UDim2.new(0, 12, 1, -40)
applyCustom.BackgroundColor3 = Color3.fromRGB(110, 60, 200)
applyCustom.BorderSizePixel = 0
applyCustom.Text = "Apply Custom IDs"
applyCustom.TextColor3 = Color3.fromRGB(255, 255, 255)
applyCustom.Font = Enum.Font.GothamBold
applyCustom.TextSize = 13
applyCustom.Parent = panel

local applyCorner = Instance.new("UICorner")
applyCorner.CornerRadius = UDim.new(0, 8)
applyCorner.Parent = applyCustom

local function normalizeId(text)
	text = tostring(text or ""):gsub("%s+", "")
	if text == "" then return nil end
	if text:find("rbxassetid://") or text:find("roblox.com/asset") then
		return text
	end
	if text:match("^%d+$") then
		return "rbxassetid://" .. text
	end
	return text
end

local function addPresetButton(preset, order)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.BackgroundColor3 = Color3.fromRGB(40, 26, 70)
	btn.BorderSizePixel = 0
	btn.Text = preset.Name
	btn.TextColor3 = Color3.fromRGB(235, 220, 255)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 13
	btn.LayoutOrder = order
	btn.Parent = list

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = btn

	btn.MouseButton1Click:Connect(function()
		applySky(preset)
		status.Text = "Applied: " .. preset.Name
		faceBoxes.Bk.Text = preset.Bk
		faceBoxes.Dn.Text = preset.Dn
		faceBoxes.Ft.Text = preset.Ft
		faceBoxes.Lf.Text = preset.Lf
		faceBoxes.Rt.Text = preset.Rt
		faceBoxes.Up.Text = preset.Up
	end)
end

for i, preset in ipairs(PRESETS) do
	addPresetButton(preset, i)
end

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	list.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 16)
end)
list.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 16)

local function setOpen(open)
	panel.Visible = open
	openBtn.Visible = not open
end

openBtn.MouseButton1Click:Connect(function()
	if dragMoved then
		dragMoved = false
		return
	end
	setOpen(true)
end)

closeBtn.MouseButton1Click:Connect(function()
	setOpen(false)
end)

applyCustom.MouseButton1Click:Connect(function()
	local faces = {
		Bk = normalizeId(faceBoxes.Bk.Text),
		Dn = normalizeId(faceBoxes.Dn.Text),
		Ft = normalizeId(faceBoxes.Ft.Text),
		Lf = normalizeId(faceBoxes.Lf.Text),
		Rt = normalizeId(faceBoxes.Rt.Text),
		Up = normalizeId(faceBoxes.Up.Text),
	}
	for _, id in pairs(faces) do
		if not id then
			status.Text = "Fill all 6 face IDs first."
			return
		end
	end
	applySky(faces)
	status.Text = "Applied custom skybox."
end)

-- no auto-apply on inject (won't touch lighting or sky until you pick)
status.Text = "Drag the Skyboxes button to move it."
setOpen(false)

print("[Skybox Changer] ready — skybox only, open button draggable")
