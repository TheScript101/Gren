local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

if getgenv and getgenv()._F3XChessCleanup then
	pcall(getgenv()._F3XChessCleanup)
end

-- 1. FIND F3X ENDPOINT
local function findF3XEndpoint()
	local char = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, container in ipairs({char, backpack}) do
		if container then
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") then
					local syncApi = tool:FindFirstChild("SyncAPI", true)
					if syncApi then
						local ep = syncApi:FindFirstChild("ServerEndpoint")
						if ep and (ep:IsA("RemoteFunction") or ep:IsA("RemoteEvent")) then
							return ep
						end
					end
					for _, desc in ipairs(tool:GetDescendants()) do
						if (desc:IsA("RemoteFunction") or desc:IsA("RemoteEvent")) and desc.Name == "ServerEndpoint" then
							return desc
						end
					end
				end
			end
		end
	end
	return nil
end

local syncEndpoint = findF3XEndpoint()

local function callF3X(...)
	syncEndpoint = (syncEndpoint and syncEndpoint.Parent) and syncEndpoint or findF3XEndpoint()
	if not syncEndpoint then
		return nil
	end
	local args = {...}
	if syncEndpoint:IsA("RemoteFunction") then
		local ok, res = pcall(function()
			return syncEndpoint:InvokeServer(table.unpack(args))
		end)
		if ok then
			return res
		end
	elseif syncEndpoint:IsA("RemoteEvent") then
		pcall(function()
			syncEndpoint:FireServer(table.unpack(args))
		end)
	end
	return nil
end

local allSpawnedParts = {}

local function f3xCreatePartFast(partType, cf, size, color, mat, name)
	local created = callF3X("CreatePart", partType or "Normal", cf, workspace)
	local part = nil
	if typeof(created) == "Instance" and created:IsA("BasePart") then
		part = created
	elseif type(created) == "table" then
		for _, v in pairs(created) do
			if typeof(v) == "Instance" and v:IsA("BasePart") then
				part = v
				break
			end
		end
	end

	if not part then
		task.wait(0.015)
		for _, desc in ipairs(workspace:GetDescendants()) do
			if desc:IsA("BasePart") and (desc.Position - cf.Position).Magnitude < 1.35 then
				part = desc
				break
			end
		end
	end

	if part then
		table.insert(allSpawnedParts, part)
		task.spawn(function()
			if name then
				callF3X("SetName", {{Part = part, Name = name}})
			end
			callF3X("SyncAnchor", {{Part = part, Anchored = true}})
			callF3X("SyncCollision", {{Part = part, CanCollide = false}})
			callF3X("SyncMaterial", {{Part = part, Material = mat or Enum.Material.SmoothPlastic}})
			callF3X("SyncColor", {{Part = part, Color = color, UnionColoring = true}})
			callF3X("SyncResize", {{Part = part, Size = size, CFrame = cf}})
			callF3X("SyncMove", {{Part = part, CFrame = cf}})
		end)
	end
	return part
end

local function removePartsList(list)
	if not list or #list == 0 then
		return
	end
	local batch = {}
	for _, p in ipairs(list) do
		if p and p.Parent then
			table.insert(batch, p)
		end
	end
	table.clear(list)
	if #batch > 0 then
		task.spawn(function()
			callF3X("Remove", batch)
		end)
	end
end

-- 2. BOARD, COLORS, PLAYERS, AI & MOVE RATINGS
local TILE_SIZE = 4.4
local BOARD_THICKNESS = 0.85
local LIGHT_TILE_COL = Color3.fromRGB(238, 226, 202)
local DARK_TILE_COL = Color3.fromRGB(88, 54, 34)
local BORDER_COL = Color3.fromRGB(42, 24, 14)

local WHITE_MAIN_COL = Color3.fromRGB(248, 245, 238)
local WHITE_SEC_COL = Color3.fromRGB(228, 218, 198)
local WHITE_TRIM_COL = Color3.fromRGB(218, 178, 88)

local BLACK_MAIN_COL = Color3.fromRGB(24, 24, 28)
local BLACK_SEC_COL = Color3.fromRGB(44, 42, 50)
local BLACK_TRIM_COL = Color3.fromRGB(218, 178, 88)

local TURN_GREEN_COL = Color3.fromRGB(45, 215, 95)
local SELECT_COL = Color3.fromRGB(65, 210, 95)
local MOVE_HINT_COL = Color3.fromRGB(70, 175, 255)
local CAPTURE_HINT_COL = Color3.fromRGB(235, 65, 65)

local FILES = {"A", "B", "C", "D", "E", "F", "G", "H"}
local RANKS = {"1", "2", "3", "4", "5", "6", "7", "8"}

local PIECE_VALUES = {
	P = 100,
	N = 320,
	B = 335,
	R = 500,
	Q = 900,
	K = 20000,
}

local RATING_ORDER = {
	"Brilliant",
	"Great",
	"Book",
	"Best",
	"Excellent",
	"Good",
	"Inaccuracy",
	"Mistake",
	"Miss",
	"Blunder",
}

local RATING_DEFS = {
	Brilliant  = {code = "BRIL", col = Color3.fromRGB(26, 188, 156)},
	Great      = {code = "GRT!", col = Color3.fromRGB(92, 138, 212)},
	Book       = {code = "BOOK", col = Color3.fromRGB(188, 138, 96)},
	Best       = {code = "BEST", col = Color3.fromRGB(122, 182, 68)},
	Excellent  = {code = "EXCL", col = Color3.fromRGB(115, 178, 66)},
	Good       = {code = "GOOD", col = Color3.fromRGB(128, 165, 92)},
	Inaccuracy = {code = "INAC", col = Color3.fromRGB(235, 195, 52)},
	Mistake    = {code = "MIST", col = Color3.fromRGB(225, 135, 52)},
	Miss       = {code = "MISS", col = Color3.fromRGB(220, 78, 68)},
	Blunder    = {code = "BLUN", col = Color3.fromRGB(198, 45, 45)},
}

local boardOrigin = nil
local tileParts = {}
local boardState = {}
local selectedCell = nil
local highlightedCells = {}
local currentTurn = "W"
local gameReady = false
local claimPhaseActive = false

local whitePlayer = nil
local blackPlayer = nil
local whiteSeatPart = nil
local blackSeatPart = nil

local aiHelpWhite = false
local aiHelpBlack = false
local aiThinking = false

local moveCounts = {
	W = {Brilliant = 0, Great = 0, Book = 0, Best = 0, Excellent = 0, Good = 0, Inaccuracy = 0, Mistake = 0, Miss = 0, Blunder = 0},
	B = {Brilliant = 0, Great = 0, Book = 0, Best = 0, Excellent = 0, Good = 0, Inaccuracy = 0, Mistake = 0, Miss = 0, Blunder = 0},
}

local statsFrameParts = {}
local statsMeterParts = {}
local badgeParts = {}
local lastMoveText = "No move yet"
local statusText = "Equip F3X & Build"
local minimized = false

local gui, frame, bodyFrame, btnMin, btnClose
local lblStatus, lblPlayers, lblTurn, lblLastMove, btnBuild, btnReset, btnJoinW, btnJoinB, btnAiW, btnAiB

local cleanupAll

local function getCellWorldCFrame(r, c, yOffset)
	local offsetX = (c - 4.5) * TILE_SIZE
	local offsetZ = (4.5 - r) * TILE_SIZE
	return boardOrigin * CFrame.new(offsetX, yOffset or 0, offsetZ)
end

-- 3. SHARED 3D F3X STATS BOARD & FLOATING MOVE BADGE (VISIBLE TO EVERYONE)
local function clearBadgeParts()
	removePartsList(badgeParts)
end

local function showSharedMoveBadge(r2, c2, side, ratingKey, moveNotation)
	clearBadgeParts()
	if not boardOrigin then
		return
	end

	local def = RATING_DEFS[ratingKey] or RATING_DEFS.Good
	local centerCf = getCellWorldCFrame(r2, c2, BOARD_THICKNESS * 0.5 + 5.8)

	local p1 = f3xCreatePartFast(
		"Normal",
		centerCf * CFrame.new(-0.9, 0.25, 0),
		Vector3.new(1.5, 1.5, 0.8),
		def.col,
		Enum.Material.Neon,
		"BadgeIcon_" .. ratingKey
	)
	local p2 = f3xCreatePartFast(
		"Normal",
		centerCf * CFrame.new(0.85, 0.25, 0),
		Vector3.new(1.8, 1.1, 0.8),
		(side == "W") and WHITE_MAIN_COL or BLACK_MAIN_COL,
		Enum.Material.SmoothPlastic,
		"BadgeSide_" .. side
	)
	local p3 = f3xCreatePartFast(
		"Normal",
		centerCf * CFrame.new(0, -0.75, 0),
		Vector3.new(3.6, 0.45, 0.6),
		def.col,
		Enum.Material.SmoothPlastic,
		"BadgeBar_" .. moveNotation
	)

	for _, p in ipairs({p1, p2, p3}) do
		if p then
			table.insert(badgeParts, p)
		end
	end
end

local function buildSharedStatsBoard3D()
	removePartsList(statsFrameParts)
	removePartsList(statsMeterParts)
	if not boardOrigin then
		return
	end

	local totalSpan = TILE_SIZE * 8 + 4.6
	local boardCf = boardOrigin * CFrame.new(totalSpan * 0.5 + 9.0, 7.5, 0) * CFrame.Angles(0, math.rad(-90), 0)

	local backPanel = f3xCreatePartFast(
		"Normal",
		boardCf,
		Vector3.new(16, 17.5, 0.7),
		Color3.fromRGB(26, 25, 24),
		Enum.Material.SmoothPlastic,
		"StatsBoardBack"
	)
	if backPanel then
		table.insert(statsFrameParts, backPanel)
	end

	-- Top header bars: White (left), Title (center), Black (right)
	local wHdr = f3xCreatePartFast(
		"Normal",
		boardCf * CFrame.new(-5.2, 7.4, 0.55),
		Vector3.new(3.6, 1.1, 0.4),
		WHITE_MAIN_COL,
		Enum.Material.SmoothPlastic,
		"StatsHeaderWhite"
	)
	local mHdr = f3xCreatePartFast(
		"Normal",
		boardCf * CFrame.new(0, 7.4, 0.55),
		Vector3.new(5.8, 1.1, 0.4),
		Color3.fromRGB(218, 178, 88),
		Enum.Material.SmoothPlastic,
		"StatsHeaderTitle"
	)
	local bHdr = f3xCreatePartFast(
		"Normal",
		boardCf * CFrame.new(5.2, 7.4, 0.55),
		Vector3.new(3.6, 1.1, 0.4),
		BLACK_MAIN_COL,
		Enum.Material.Granite,
		"StatsHeaderBlack"
	)
	for _, p in ipairs({wHdr, mHdr, bHdr}) do
		if p then
			table.insert(statsFrameParts, p)
		end
	end

	-- 10 rating rows built as real 3D F3X blocks so every player sees them
	for idx, key in ipairs(RATING_ORDER) do
		local def = RATING_DEFS[key]
		local y = 5.6 - (idx - 1) * 1.45

		local badgeBlock = f3xCreatePartFast(
			"Normal",
			boardCf * CFrame.new(0, y, 0.55),
			Vector3.new(4.4, 0.95, 0.4),
			def.col,
			Enum.Material.SmoothPlastic,
			"Row_" .. key
		)
		if badgeBlock then
			table.insert(statsFrameParts, badgeBlock)
		end
	end
end

local function refreshSharedStatsMeters()
	if not boardOrigin or #statsFrameParts == 0 then
		return
	end
	removePartsList(statsMeterParts)

	local totalSpan = TILE_SIZE * 8 + 4.6
	local boardCf = boardOrigin * CFrame.new(totalSpan * 0.5 + 9.0, 7.5, 0) * CFrame.Angles(0, math.rad(-90), 0)

	for idx, key in ipairs(RATING_ORDER) do
		local def = RATING_DEFS[key]
		local y = 5.6 - (idx - 1) * 1.45
		local wCount = math.min(moveCounts.W[key] or 0, 10)
		local bCount = math.min(moveCounts.B[key] or 0, 10)

		if wCount > 0 then
			local wLen = math.max(0.45, wCount * 0.45)
			local wBar = f3xCreatePartFast(
				"Normal",
				boardCf * CFrame.new(-2.6 - wLen * 0.5, y, 0.65),
				Vector3.new(wLen, 0.72, 0.45),
				def.col,
				Enum.Material.Neon,
				"W_Count_" .. key .. "_" .. tostring(moveCounts.W[key])
			)
			if wBar then
				table.insert(statsMeterParts, wBar)
			end
		end

		if bCount > 0 then
			local bLen = math.max(0.45, bCount * 0.45)
			local bBar = f3xCreatePartFast(
				"Normal",
				boardCf * CFrame.new(2.6 + bLen * 0.5, y, 0.65),
				Vector3.new(bLen, 0.72, 0.45),
				def.col,
				Enum.Material.Neon,
				"B_Count_" .. key .. "_" .. tostring(moveCounts.B[key])
			)
			if bBar then
				table.insert(statsMeterParts, bBar)
			end
		end
	end
end

local function updateTurnPadColors()
	if not whiteSeatPart or not whiteSeatPart.Parent or not blackSeatPart or not blackSeatPart.Parent then
		return
	end
	local wCol = (gameReady and currentTurn == "W") and TURN_GREEN_COL or WHITE_MAIN_COL
	local bCol = (gameReady and currentTurn == "B") and TURN_GREEN_COL or BLACK_MAIN_COL
	task.spawn(function()
		callF3X("SyncColor", {
			{Part = whiteSeatPart, Color = wCol, UnionColoring = true},
			{Part = blackSeatPart, Color = bCol, UnionColoring = true},
		})
	end)
end

-- 4. ENGLISH CONTROL GUI WITH MINIMIZE & CLOSE ("X")
local function setMinimized(state)
	minimized = state
	if bodyFrame then
		bodyFrame.Visible = not minimized
	end
	if frame then
		frame.Size = minimized and UDim2.new(0, 325, 0, 28) or UDim2.new(0, 325, 0, 240)
	end
	if btnMin then
		btnMin.Text = minimized and "+" or "-"
	end
end

local function createGui()
	local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
	if not pg then
		return
	end
	local old = pg:FindFirstChild("F3XChessGui")
	if old then
		old:Destroy()
	end

	gui = Instance.new("ScreenGui")
	gui.Name = "F3XChessGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999999
	gui.Parent = pg

	frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 325, 0, 240)
	frame.Position = UDim2.new(0, 20, 0.28, 0)
	frame.BackgroundColor3 = Color3.fromRGB(22, 20, 18)
	frame.BorderSizePixel = 2
	frame.BorderColor3 = Color3.fromRGB(205, 165, 95)
	frame.Active = true
	frame.Draggable = true
	frame.Parent = gui

	local titleBar = Instance.new("Frame")
	titleBar.Size = UDim2.new(1, 0, 0, 26)
	titleBar.Position = UDim2.new(0, 0, 0, 0)
	titleBar.BackgroundColor3 = Color3.fromRGB(34, 30, 26)
	titleBar.BorderSizePixel = 0
	titleBar.Parent = frame

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -60, 1, 0)
	titleLbl.Position = UDim2.new(0, 8, 0, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = "F3X 3D CHESS // SMART AI"
	titleLbl.TextColor3 = Color3.fromRGB(245, 205, 130)
	titleLbl.Font = Enum.Font.Code
	titleLbl.TextSize = 13
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Parent = titleBar

	btnMin = Instance.new("TextButton")
	btnMin.Size = UDim2.new(0, 24, 0, 22)
	btnMin.Position = UDim2.new(1, -52, 0, 2)
	btnMin.BackgroundColor3 = Color3.fromRGB(55, 50, 44)
	btnMin.BorderColor3 = Color3.fromRGB(185, 155, 100)
	btnMin.Text = "-"
	btnMin.TextColor3 = Color3.fromRGB(255, 245, 220)
	btnMin.Font = Enum.Font.Code
	btnMin.TextSize = 14
	btnMin.Parent = titleBar

	btnClose = Instance.new("TextButton")
	btnClose.Size = UDim2.new(0, 24, 0, 22)
	btnClose.Position = UDim2.new(1, -26, 0, 2)
	btnClose.BackgroundColor3 = Color3.fromRGB(130, 32, 32)
	btnClose.BorderColor3 = Color3.fromRGB(220, 85, 85)
	btnClose.Text = "X"
	btnClose.TextColor3 = Color3.fromRGB(255, 235, 235)
	btnClose.Font = Enum.Font.Code
	btnClose.TextSize = 13
	btnClose.Parent = titleBar

	bodyFrame = Instance.new("Frame")
	bodyFrame.Size = UDim2.new(1, 0, 1, -26)
	bodyFrame.Position = UDim2.new(0, 0, 0, 26)
	bodyFrame.BackgroundTransparency = 1
	bodyFrame.Parent = frame

	local function makeLabel(y, text, col, size)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -12, 0, 18)
		lbl.Position = UDim2.new(0, 6, 0, y)
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextColor3 = col
		lbl.Font = Enum.Font.Code
		lbl.TextSize = size or 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = bodyFrame
		return lbl
	end

	lblStatus = makeLabel(2, "Status: " .. statusText, Color3.fromRGB(220, 220, 220), 12)
	lblPlayers = makeLabel(21, "White: [Empty] | Black: [Empty]", Color3.fromRGB(245, 220, 155), 12)
	lblTurn = makeLabel(40, "Turn: WHITE [GREEN]", Color3.fromRGB(95, 245, 130), 12)
	lblLastMove = makeLabel(59, "Last: " .. lastMoveText, Color3.fromRGB(130, 210, 255), 11)
	makeLabel(78, "Step 1: 5s White/Black pad -> Board!", Color3.fromRGB(185, 175, 160), 11)

	btnBuild = Instance.new("TextButton")
	btnBuild.Size = UDim2.new(0.5, -9, 0, 27)
	btnBuild.Position = UDim2.new(0, 6, 0, 100)
	btnBuild.BackgroundColor3 = Color3.fromRGB(70, 52, 32)
	btnBuild.BorderColor3 = Color3.fromRGB(200, 160, 105)
	btnBuild.Text = "FAST BUILD (5S)"
	btnBuild.TextColor3 = Color3.fromRGB(255, 245, 225)
	btnBuild.Font = Enum.Font.Code
	btnBuild.TextSize = 12
	btnBuild.Parent = bodyFrame

	btnReset = Instance.new("TextButton")
	btnReset.Size = UDim2.new(0.5, -9, 0, 27)
	btnReset.Position = UDim2.new(0.5, 3, 0, 100)
	btnReset.BackgroundColor3 = Color3.fromRGB(85, 28, 28)
	btnReset.BorderColor3 = Color3.fromRGB(185, 75, 75)
	btnReset.Text = "CLEAR / RESET"
	btnReset.TextColor3 = Color3.fromRGB(255, 225, 225)
	btnReset.Font = Enum.Font.Code
	btnReset.TextSize = 12
	btnReset.Parent = bodyFrame

	btnJoinW = Instance.new("TextButton")
	btnJoinW.Size = UDim2.new(0.5, -9, 0, 25)
	btnJoinW.Position = UDim2.new(0, 6, 0, 134)
	btnJoinW.BackgroundColor3 = Color3.fromRGB(225, 220, 210)
	btnJoinW.BorderColor3 = Color3.fromRGB(255, 255, 255)
	btnJoinW.Text = "JOIN WHITE"
	btnJoinW.TextColor3 = Color3.fromRGB(20, 20, 20)
	btnJoinW.Font = Enum.Font.Code
	btnJoinW.TextSize = 12
	btnJoinW.Parent = bodyFrame

	btnJoinB = Instance.new("TextButton")
	btnJoinB.Size = UDim2.new(0.5, -9, 0, 25)
	btnJoinB.Position = UDim2.new(0.5, 3, 0, 134)
	btnJoinB.BackgroundColor3 = Color3.fromRGB(32, 32, 36)
	btnJoinB.BorderColor3 = Color3.fromRGB(180, 145, 85)
	btnJoinB.Text = "JOIN BLACK"
	btnJoinB.TextColor3 = Color3.fromRGB(245, 220, 155)
	btnJoinB.Font = Enum.Font.Code
	btnJoinB.TextSize = 12
	btnJoinB.Parent = bodyFrame

	btnAiW = Instance.new("TextButton")
	btnAiW.Size = UDim2.new(0.5, -9, 0, 27)
	btnAiW.Position = UDim2.new(0, 6, 0, 166)
	btnAiW.BackgroundColor3 = Color3.fromRGB(42, 48, 56)
	btnAiW.BorderColor3 = Color3.fromRGB(115, 165, 220)
	btnAiW.Text = "AI WHITE: OFF"
	btnAiW.TextColor3 = Color3.fromRGB(210, 230, 250)
	btnAiW.Font = Enum.Font.Code
	btnAiW.TextSize = 12
	btnAiW.Parent = bodyFrame

	btnAiB = Instance.new("TextButton")
	btnAiB.Size = UDim2.new(0.5, -9, 0, 27)
	btnAiB.Position = UDim2.new(0.5, 3, 0, 166)
	btnAiB.BackgroundColor3 = Color3.fromRGB(42, 48, 56)
	btnAiB.BorderColor3 = Color3.fromRGB(115, 165, 220)
	btnAiB.Text = "AI BLACK: OFF"
	btnAiB.TextColor3 = Color3.fromRGB(210, 230, 250)
	btnAiB.Font = Enum.Font.Code
	btnAiB.TextSize = 12
	btnAiB.Parent = bodyFrame

	btnMin.MouseButton1Click:Connect(function()
		setMinimized(not minimized)
	end)

	btnClose.MouseButton1Click:Connect(function()
		if cleanupAll then
			cleanupAll()
		end
	end)
end

local function syncGui()
	if not lblStatus then
		return
	end
	local wText = aiHelpWhite and "SMART AI" or (whitePlayer and whitePlayer.Name or "[Empty]")
	local bText = aiHelpBlack and "SMART AI" or (blackPlayer and blackPlayer.Name or "[Empty]")
	lblStatus.Text = "Status: " .. statusText
	lblPlayers.Text = string.format("White: %s | Black: %s", wText, bText)
	lblTurn.Text = (currentTurn == "W")
		and ("Turn: WHITE [GREEN] (" .. wText .. ")")
		or ("Turn: BLACK [GREEN] (" .. bText .. ")")
	lblTurn.TextColor3 = Color3.fromRGB(95, 245, 130)
	if lblLastMove then
		lblLastMove.Text = "Last: " .. lastMoveText
	end
	if btnAiW then
		btnAiW.Text = aiHelpWhite and "AI WHITE: ON" or "AI WHITE: OFF"
		btnAiW.BackgroundColor3 = aiHelpWhite and Color3.fromRGB(38, 115, 65) or Color3.fromRGB(42, 48, 56)
	end
	if btnAiB then
		btnAiB.Text = aiHelpBlack and "AI BLACK: ON" or "AI BLACK: OFF"
		btnAiB.BackgroundColor3 = aiHelpBlack and Color3.fromRGB(38, 115, 65) or Color3.fromRGB(42, 48, 56)
	end
	updateTurnPadColors()
end

local function assignSide(plr, side)
	if not plr then
		return
	end
	if side == "W" then
		if blackPlayer == plr then
			blackPlayer = nil
		end
		whitePlayer = plr
		statusText = plr.Name .. " = WHITE"
	elseif side == "B" then
		if whitePlayer == plr then
			whitePlayer = nil
		end
		blackPlayer = plr
		statusText = plr.Name .. " = BLACK"
	end
	syncGui()
end

-- 5. DETAILED STAUNTON PIECES
local function spawnDetailedPiece(r, c, side, kind)
	local baseGroundY = BOARD_THICKNESS * 0.5
	local rootCf = getCellWorldCFrame(r, c, baseGroundY)
	local mainCol = (side == "W") and WHITE_MAIN_COL or BLACK_MAIN_COL
	local secCol = (side == "W") and WHITE_SEC_COL or BLACK_SEC_COL
	local trimCol = (side == "W") and WHITE_TRIM_COL or BLACK_TRIM_COL
	local mainMat = (side == "W") and Enum.Material.Marble or Enum.Material.Granite
	local trimMat = Enum.Material.Metal

	local subParts = {}

	local function addPart(shape, localOffsetCf, size, col, mat, tag)
		local worldCf = rootCf * localOffsetCf
		local p = f3xCreatePartFast(shape, worldCf, size, col, mat, string.format("Chess_%s_%s_%s", side, kind, tag))
		if p then
			table.insert(subParts, {part = p, offsetCf = localOffsetCf})
		end
		return p
	end

	addPart("Cylinder", CFrame.new(0, 0.14, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.28, 2.55, 2.55), mainCol, mainMat, "Foot1")
	addPart("Cylinder", CFrame.new(0, 0.34, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.18, 2.2, 2.2), trimCol, trimMat, "FootTrim")
	addPart("Cylinder", CFrame.new(0, 0.52, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.22, 1.85, 1.85), secCol, mainMat, "Foot2")

	if kind == "P" then
		addPart("Cylinder", CFrame.new(0, 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.75, 1.35, 1.35), mainCol, mainMat, "LowerBody")
		addPart("Cylinder", CFrame.new(0, 1.45, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.45, 0.95, 0.95), secCol, mainMat, "Waist")
		addPart("Cylinder", CFrame.new(0, 1.72, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.14, 1.32, 1.32), trimCol, trimMat, "Collar")
		addPart("Ball", CFrame.new(0, 2.18, 0), Vector3.new(1.15, 1.15, 1.15), mainCol, mainMat, "Head")
	elseif kind == "R" then
		addPart("Cylinder", CFrame.new(0, 1.15, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(1.1, 1.65, 1.65), mainCol, mainMat, "TowerLow")
		addPart("Cylinder", CFrame.new(0, 1.95, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.75, 1.42, 1.42), secCol, mainMat, "TowerHigh")
		addPart("Cylinder", CFrame.new(0, 2.42, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.22, 1.85, 1.85), trimCol, trimMat, "Deck")
		for _, ox in ipairs({-0.62, 0.62}) do
			for _, oz in ipairs({-0.62, 0.62}) do
				addPart("Normal", CFrame.new(ox, 2.72, oz), Vector3.new(0.42, 0.42, 0.42), mainCol, mainMat, "Battlement")
			end
		end
	elseif kind == "N" then
		local dirSign = (side == "W") and -1 or 1
		local faceRot = (side == "W") and 0 or math.rad(180)
		addPart("Cylinder", CFrame.new(0, 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.7, 1.55, 1.55), mainCol, mainMat, "Chest")
		addPart("Wedge", CFrame.new(0, 1.65, 0.1 * -dirSign) * CFrame.Angles(0, faceRot, 0), Vector3.new(1.15, 1.35, 1.45), mainCol, mainMat, "Neck")
		addPart("Normal", CFrame.new(0, 2.38, 0.25 * dirSign) * CFrame.Angles(math.rad(18 * dirSign), 0, 0), Vector3.new(0.95, 0.85, 1.45), secCol, mainMat, "Snout")
		addPart("Normal", CFrame.new(0, 2.15, -0.45 * dirSign), Vector3.new(0.32, 1.35, 0.35), trimCol, trimMat, "Mane")
		addPart("Wedge", CFrame.new(-0.28, 2.92, -0.15 * dirSign) * CFrame.Angles(0, faceRot, 0), Vector3.new(0.24, 0.45, 0.35), trimCol, trimMat, "EarL")
		addPart("Wedge", CFrame.new(0.28, 2.92, -0.15 * dirSign) * CFrame.Angles(0, faceRot, 0), Vector3.new(0.24, 0.45, 0.35), trimCol, trimMat, "EarR")
	elseif kind == "B" then
		addPart("Cylinder", CFrame.new(0, 1.15, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(1.1, 1.48, 1.48), mainCol, mainMat, "BodyLow")
		addPart("Cylinder", CFrame.new(0, 1.95, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.65, 1.12, 1.12), secCol, mainMat, "BodyHigh")
		addPart("Cylinder", CFrame.new(0, 2.34, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.16, 1.48, 1.48), trimCol, trimMat, "Collar")
		addPart("Ball", CFrame.new(0, 2.95, 0), Vector3.new(1.32, 1.55, 1.32), mainCol, mainMat, "Mitre")
		addPart("Ball", CFrame.new(0, 3.82, 0), Vector3.new(0.45, 0.45, 0.45), trimCol, trimMat, "Finial")
	elseif kind == "Q" then
		addPart("Cylinder", CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(1.4, 1.58, 1.58), mainCol, mainMat, "BodyLow")
		addPart("Cylinder", CFrame.new(0, 2.35, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.85, 1.18, 1.18), secCol, mainMat, "BodyHigh")
		addPart("Cylinder", CFrame.new(0, 2.86, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.18, 1.68, 1.68), trimCol, trimMat, "Collar")
		addPart("Cylinder", CFrame.new(0, 3.22, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.48, 1.85, 1.85), trimCol, trimMat, "CrownBase")
		for _, angle in ipairs({0, 90, 180, 270}) do
			local rad = math.rad(angle)
			addPart("Ball", CFrame.new(math.cos(rad) * 0.72, 3.55, math.sin(rad) * 0.72), Vector3.new(0.36, 0.36, 0.36), trimCol, trimMat, "Pearl")
		end
		addPart("Ball", CFrame.new(0, 3.72, 0), Vector3.new(0.75, 0.75, 0.75), mainCol, mainMat, "RoyalOrb")
	elseif kind == "K" then
		addPart("Cylinder", CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(1.6, 1.72, 1.72), mainCol, mainMat, "BodyLow")
		addPart("Cylinder", CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.95, 1.28, 1.28), secCol, mainMat, "BodyHigh")
		addPart("Cylinder", CFrame.new(0, 3.16, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.22, 1.82, 1.82), trimCol, trimMat, "Collar")
		addPart("Cylinder", CFrame.new(0, 3.58, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.55, 1.95, 1.95), mainCol, mainMat, "Crown")
		addPart("Normal", CFrame.new(0, 4.25, 0), Vector3.new(0.32, 0.95, 0.32), trimCol, trimMat, "CrossV")
		addPart("Normal", CFrame.new(0, 4.35, 0), Vector3.new(0.95, 0.3, 0.32), trimCol, trimMat, "CrossH")
	end

	return {side = side, kind = kind, subParts = subParts}
end

local function removePieceParts(pieceObj)
	if not pieceObj or not pieceObj.subParts then
		return
	end
	local list = {}
	for _, item in ipairs(pieceObj.subParts) do
		if item.part and item.part.Parent then
			table.insert(list, item.part)
		end
	end
	table.clear(pieceObj.subParts)
	removePartsList(list)
end

local function movePieceParts(pieceObj, r2, c2)
	if not pieceObj or not pieceObj.subParts then
		return
	end
	local rootCf = getCellWorldCFrame(r2, c2, BOARD_THICKNESS * 0.5)
	local moveBatch = {}
	for _, item in ipairs(pieceObj.subParts) do
		if item.part and item.part.Parent then
			table.insert(moveBatch, {Part = item.part, CFrame = rootCf * item.offsetCf})
		end
	end
	if #moveBatch > 0 then
		task.spawn(function()
			callF3X("SyncMove", moveBatch)
		end)
	end
end

-- 6. CHESS RULES & MOVE EVALUATION
local function isPathClear(r1, c1, r2, c2)
	local dr = math.sign(r2 - r1)
	local dc = math.sign(c2 - c1)
	local r, c = r1 + dr, c1 + dc
	while r ~= r2 or c ~= c2 do
		if boardState[r] and boardState[r][c] then
			return false
		end
		r += dr
		c += dc
	end
	return true
end

local function isValidMove(r1, c1, r2, c2)
	if r1 == r2 and c1 == c2 then
		return false
	end
	local piece = boardState[r1] and boardState[r1][c1]
	if not piece then
		return false
	end
	local target = boardState[r2] and boardState[r2][c2]
	if target and target.side == piece.side then
		return false
	end

	local dr = r2 - r1
	local dc = c2 - c1
	local adr = math.abs(dr)
	local adc = math.abs(dc)
	local k = piece.kind

	if k == "P" then
		local dir = (piece.side == "W") and 1 or -1
		local startRow = (piece.side == "W") and 2 or 7
		if dc == 0 and not target then
			if dr == dir then
				return true
			end
			if r1 == startRow and dr == 2 * dir and not (boardState[r1 + dir] and boardState[r1 + dir][c1]) then
				return true
			end
		elseif adc == 1 and dr == dir and target and target.side ~= piece.side then
			return true
		end
		return false
	elseif k == "R" then
		return (dr == 0 or dc == 0) and isPathClear(r1, c1, r2, c2)
	elseif k == "B" then
		return (adr == adc) and isPathClear(r1, c1, r2, c2)
	elseif k == "Q" then
		return (dr == 0 or dc == 0 or adr == adc) and isPathClear(r1, c1, r2, c2)
	elseif k == "N" then
		return (adr == 2 and adc == 1) or (adr == 1 and adc == 2)
	elseif k == "K" then
		return adr <= 1 and adc <= 1
	end
	return false
end

local function getLegalMovesFor(r1, c1)
	local moves = {}
	for r2 = 1, 8 do
		for c2 = 1, 8 do
			if isValidMove(r1, c1, r2, c2) then
				local target = boardState[r2] and boardState[r2][c2]
				table.insert(moves, {r = r2, c = c2, isCapture = (target ~= nil), captured = target})
			end
		end
	end
	return moves
end

local function isSquareAttackedBy(r, c, attackerSide)
	for ar = 1, 8 do
		for ac = 1, 8 do
			local p = boardState[ar] and boardState[ar][ac]
			if p and p.side == attackerSide then
				if isValidMove(ar, ac, r, c) then
					return true
				end
			end
		end
	end
	return false
end

local function classifyMove(piece, r1, c1, r2, c2, captured)
	local enemySide = (piece.side == "W") and "B" or "W"
	local pVal = PIECE_VALUES[piece.kind] or 100
	local cVal = captured and (PIECE_VALUES[captured.kind] or 100) or 0
	local safeTarget = not isSquareAttackedBy(r2, c2, enemySide)
	local wasThreatened = isSquareAttackedBy(r1, c1, enemySide)

	if cVal >= pVal and safeTarget and (cVal >= 300 or wasThreatened) then
		return "Brilliant"
	elseif cVal >= pVal and safeTarget then
		return "Great"
	elseif piece.kind == "P" and (r1 == 2 or r1 == 7) then
		return "Book"
	elseif captured and cVal >= 300 then
		return "Best"
	elseif safeTarget and ((r2 == 4 or r2 == 5) and (c2 == 4 or c2 == 5) or captured) then
		return "Excellent"
	elseif not safeTarget and cVal < pVal then
		return "Blunder"
	elseif not safeTarget and cVal == 0 then
		return "Mistake"
	elseif not captured and wasThreatened and safeTarget then
		return "Good"
	elseif captured and not safeTarget then
		return "Inaccuracy"
	else
		return "Good"
	end
end

local function clearHighlights()
	if #highlightedCells == 0 then
		return
	end
	local batch = {}
	for _, cell in ipairs(highlightedCells) do
		local tile = tileParts[cell.r] and tileParts[cell.r][cell.c]
		if tile and tile.Parent then
			local isLight = ((cell.r + cell.c) % 2 == 1)
			local origCol = isLight and LIGHT_TILE_COL or DARK_TILE_COL
			table.insert(batch, {Part = tile, Color = origCol, UnionColoring = true})
		end
	end
	table.clear(highlightedCells)
	if #batch > 0 then
		task.spawn(function()
			callF3X("SyncColor", batch)
		end)
	end
end

local function showSelectionAndMoves(r1, c1)
	clearHighlights()
	local batch = {}

	local selTile = tileParts[r1] and tileParts[r1][c1]
	if selTile and selTile.Parent then
		table.insert(batch, {Part = selTile, Color = SELECT_COL, UnionColoring = true})
		table.insert(highlightedCells, {r = r1, c = c1})
	end

	for _, mv in ipairs(getLegalMovesFor(r1, c1)) do
		local tPart = tileParts[mv.r] and tileParts[mv.r][mv.c]
		if tPart and tPart.Parent then
			local col = mv.isCapture and CAPTURE_HINT_COL or MOVE_HINT_COL
			table.insert(batch, {Part = tPart, Color = col, UnionColoring = true})
			table.insert(highlightedCells, {r = mv.r, c = mv.c})
		end
	end

	if #batch > 0 then
		task.spawn(function()
			callF3X("SyncColor", batch)
		end)
	end
end

-- 7. SMARTER AI BOT
local function positionalBonus(side, kind, r, c)
	local adv = (side == "W") and (r - 1) or (8 - r)
	local centerDist = math.abs(c - 4.5) + math.abs(r - 4.5)
	local score = 0

	if kind == "P" then
		score += adv * 14
		if c == 4 or c == 5 then
			score += 18
		elseif c == 3 or c == 6 then
			score += 10
		end
	elseif kind == "N" or kind == "B" then
		score += (7.5 - centerDist) * 11
		if adv >= 1 and adv <= 5 then
			score += 14
		end
	elseif kind == "R" then
		if r == 7 or r == 2 then
			score += 16
		end
		if c == 4 or c == 5 then
			score += 10
		end
	elseif kind == "Q" then
		score += (7.5 - centerDist) * 5
	elseif kind == "K" then
		if adv == 0 and (c <= 3 or c >= 6) then
			score += 16
		elseif centerDist < 2.5 then
			score -= 22
		end
	end
	return score
end

local function evaluateSimulatedBoard(side)
	local total = 0
	for r = 1, 8 do
		for c = 1, 8 do
			local p = boardState[r] and boardState[r][c]
			if p then
				local val = PIECE_VALUES[p.kind] or 100
				local pos = positionalBonus(p.side, p.kind, r, c)
				local attacked = isSquareAttackedBy(r, c, p.side == "W" and "B" or "W")
				local risk = attacked and (val * 0.45) or 0

				if p.side == side then
					total += val + pos - risk
				else
					total -= (val + pos - risk)
				end
			end
		end
	end
	return total
end

local function chooseBestAiMove(side)
	local enemySide = (side == "W") and "B" or "W"
	local bestMove = nil
	local bestScore = -1e9

	for r1 = 1, 8 do
		for c1 = 1, 8 do
			local piece = boardState[r1] and boardState[r1][c1]
			if piece and piece.side == side then
				for _, mv in ipairs(getLegalMovesFor(r1, c1)) do
					local r2, c2 = mv.r, mv.c
					local origFrom = boardState[r1][c1]
					local origTo = boardState[r2][c2]
					local isPromo = (piece.kind == "P" and ((side == "W" and r2 == 8) or (side == "B" and r2 == 1)))

					boardState[r1][c1] = nil
					boardState[r2][c2] = isPromo and {side = side, kind = "Q"} or origFrom

					local score = evaluateSimulatedBoard(side)
					if origTo then
						score += (PIECE_VALUES[origTo.kind] or 100) * 0.35
					end

					local worstEnemyReply = 0
					for er1 = 1, 8 do
						for ec1 = 1, 8 do
							local ep = boardState[er1] and boardState[er1][ec1]
							if ep and ep.side == enemySide then
								for _, emv in ipairs(getLegalMovesFor(er1, ec1)) do
									if emv.captured then
										local capVal = PIECE_VALUES[emv.captured.kind] or 100
										if capVal > worstEnemyReply then
											worstEnemyReply = capVal
										end
									end
								end
							end
						end
					end
					score -= worstEnemyReply * 0.85
					score += math.random(-4, 4)

					boardState[r1][c1] = origFrom
					boardState[r2][c2] = origTo

					if score > bestScore then
						bestScore = score
						bestMove = {r1 = r1, c1 = c1, r2 = r2, c2 = c2}
					end
				end
			end
		end
	end

	return bestMove
end

-- 8. MOVE EXECUTION & AI TURN TRIGGER
local executeMove
local triggerAiTurnIfNeeded

executeMove = function(r1, c1, r2, c2, actorName)
	local piece = boardState[r1] and boardState[r1][c1]
	if not piece then
		return
	end

	clearHighlights()
	selectedCell = nil

	local captured = boardState[r2] and boardState[r2][c2]
	local ratingKey = classifyMove(piece, r1, c1, r2, c2, captured)
	moveCounts[piece.side][ratingKey] = (moveCounts[piece.side][ratingKey] or 0) + 1

	if captured then
		removePieceParts(captured)
		if captured.kind == "K" then
			gameReady = false
			statusText = (piece.side == "W" and "WHITE" or "BLACK") .. " WINS! (" .. actorName .. ")"
		end
	end

	local promoted = false
	if piece.kind == "P" and ((piece.side == "W" and r2 == 8) or (piece.side == "B" and r2 == 1)) then
		promoted = true
	end

	boardState[r1][c1] = nil
	if promoted then
		removePieceParts(piece)
		boardState[r2][c2] = spawnDetailedPiece(r2, c2, piece.side, "Q")
	else
		boardState[r2][c2] = piece
		movePieceParts(piece, r2, c2)
	end

	local notation = string.format("%s %s%s->%s%s", piece.kind, FILES[c1], RANKS[r1], FILES[c2], RANKS[r2])
	if captured then
		notation = notation .. " x" .. captured.kind
	end
	lastMoveText = notation .. " [" .. ratingKey .. "]"
	showSharedMoveBadge(r2, c2, piece.side, ratingKey, notation)
	refreshSharedStatsMeters()

	if not string.find(statusText, "WINS") then
		statusText = actorName .. ": " .. notation
	end

	currentTurn = (currentTurn == "W") and "B" or "W"
	syncGui()
	triggerAiTurnIfNeeded()
end

triggerAiTurnIfNeeded = function()
	if not gameReady or aiThinking or string.find(statusText, "WINS") then
		return
	end
	local isAiTurn = (currentTurn == "W" and aiHelpWhite) or (currentTurn == "B" and aiHelpBlack)
	if not isAiTurn then
		return
	end

	aiThinking = true
	task.spawn(function()
		task.wait(0.45)
		if not gameReady or string.find(statusText, "WINS") then
			aiThinking = false
			return
		end
		local stillAi = (currentTurn == "W" and aiHelpWhite) or (currentTurn == "B" and aiHelpBlack)
		if not stillAi then
			aiThinking = false
			return
		end

		local best = chooseBestAiMove(currentTurn)
		if best then
			showSelectionAndMoves(best.r1, best.c1)
			task.wait(0.3)
			local label = (currentTurn == "W") and "White AI" or "Black AI"
			aiThinking = false
			executeMove(best.r1, best.c1, best.r2, best.c2, label)
		else
			statusText = (currentTurn == "W" and "WHITE" or "BLACK") .. " has no moves!"
			syncGui()
			aiThinking = false
		end
	end)
end

local function canPlayerControlSide(actorPlr, side)
	if not actorPlr then
		return false
	end
	if side == "W" then
		return whitePlayer == actorPlr
	elseif side == "B" then
		return blackPlayer == actorPlr
	end
	return false
end

local function handleCellInteract(r, c, actorPlr)
	if not gameReady or not actorPlr or aiThinking then
		return
	end
	if not canPlayerControlSide(actorPlr, currentTurn) then
		return
	end

	local clickedPiece = boardState[r] and boardState[r][c]

	if selectedCell then
		local sr, sc = selectedCell.r, selectedCell.c
		if sr == r and sc == c then
			clearHighlights()
			selectedCell = nil
			statusText = actorPlr.Name .. " deselected"
			syncGui()
			return
		end

		if clickedPiece and clickedPiece.side == currentTurn then
			selectedCell = {r = r, c = c}
			statusText = string.format("%s selected %s%s", actorPlr.Name, FILES[c], RANKS[r])
			showSelectionAndMoves(r, c)
			return
		end

		if isValidMove(sr, sc, r, c) then
			executeMove(sr, sc, r, c, actorPlr.Name)
			return
		else
			statusText = string.format("Illegal move: %s%s->%s%s", FILES[sc], RANKS[sr], FILES[c], RANKS[r])
			syncGui()
			return
		end
	else
		if clickedPiece and clickedPiece.side == currentTurn then
			selectedCell = {r = r, c = c}
			statusText = string.format("%s selected %s%s", actorPlr.Name, FILES[c], RANKS[r])
			showSelectionAndMoves(r, c)
		end
	end
end

-- 9. STEP 1: WHITE & BLACK PADS FOR 5 SECONDS -> FAST BOARD & PIECES
local function clearBoard()
	gameReady = false
	claimPhaseActive = false
	aiThinking = false
	selectedCell = nil
	table.clear(highlightedCells)
	currentTurn = "W"
	whitePlayer = nil
	blackPlayer = nil
	whiteSeatPart = nil
	blackSeatPart = nil
	table.clear(statsFrameParts)
	table.clear(statsMeterParts)
	table.clear(badgeParts)
	lastMoveText = "No move yet"

	for sideKey, tbl in pairs(moveCounts) do
		for k in pairs(tbl) do
			moveCounts[sideKey][k] = 0
		end
	end

	removePartsList(allSpawnedParts)
	table.clear(tileParts)
	table.clear(boardState)
	statusText = "Cleared"
	syncGui()
end

local function buildBoardFast()
	syncEndpoint = (syncEndpoint and syncEndpoint.Parent) and syncEndpoint or findF3XEndpoint()
	if not syncEndpoint then
		statusText = "Equip F3X first!"
		syncGui()
		return
	end

	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end

	clearBoard()

	local forward = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z).Unit
	local centerPos = hrp.Position + forward * 25 - Vector3.new(0, 2.6, 0)
	boardOrigin = CFrame.lookAt(centerPos, centerPos + forward)

	local seatDist = TILE_SIZE * 4 + 5.6
	whiteSeatPart = f3xCreatePartFast(
		"Normal",
		boardOrigin * CFrame.new(-10.5, 0.15, 0),
		Vector3.new(8.5, 1.0, 12),
		WHITE_MAIN_COL,
		Enum.Material.Marble,
		"ClaimWhitePad"
	)
	blackSeatPart = f3xCreatePartFast(
		"Normal",
		boardOrigin * CFrame.new(10.5, 0.15, 0),
		Vector3.new(8.5, 1.0, 12),
		BLACK_MAIN_COL,
		Enum.Material.Granite,
		"ClaimBlackPad"
	)

	claimPhaseActive = true
	for sec = 5, 1, -1 do
		if not claimPhaseActive then
			return
		end
		statusText = string.format("Step 1: Stand on pad! (%ds)", sec)
		syncGui()
		task.wait(1)
	end
	claimPhaseActive = false

	statusText = "Building board fast..."
	syncGui()

	local totalSpan = TILE_SIZE * 8 + 4.6
	f3xCreatePartFast(
		"Normal",
		boardOrigin * CFrame.new(0, -0.15, 0),
		Vector3.new(totalSpan, BOARD_THICKNESS, totalSpan),
		BORDER_COL,
		Enum.Material.WoodPlanks,
		"ChessBoardBase"
	)

	if whiteSeatPart and blackSeatPart then
		local wCf = boardOrigin * CFrame.new(0, 0.15, seatDist)
		local bCf = boardOrigin * CFrame.new(0, 0.15, -seatDist)
		task.spawn(function()
			callF3X("SyncResize", {
				{Part = whiteSeatPart, Size = Vector3.new(18, 0.85, 4.4), CFrame = wCf},
				{Part = blackSeatPart, Size = Vector3.new(18, 0.85, 4.4), CFrame = bCf},
			})
			callF3X("SyncMove", {
				{Part = whiteSeatPart, CFrame = wCf},
				{Part = blackSeatPart, CFrame = bCf},
			})
		end)
	end

	buildSharedStatsBoard3D()

	for r = 1, 8 do
		tileParts[r] = {}
		boardState[r] = {}
		for c = 1, 8 do
			local isLight = ((r + c) % 2 == 1)
			local col = isLight and LIGHT_TILE_COL or DARK_TILE_COL
			local cf = getCellWorldCFrame(r, c, 0)
			task.spawn(function()
				tileParts[r][c] = f3xCreatePartFast(
					"Normal",
					cf,
					Vector3.new(TILE_SIZE, BOARD_THICKNESS, TILE_SIZE),
					col,
					Enum.Material.SmoothPlastic,
					"ChessTile"
				)
			end)
		end
	end

	for i = 1, 8 do
		for _, rPos in ipairs({0, 9}) do
			task.spawn(function()
				f3xCreatePartFast(
					"Normal",
					getCellWorldCFrame(rPos, i, 0.05),
					Vector3.new(TILE_SIZE * 0.85, BOARD_THICKNESS, 1.8),
					BORDER_COL,
					Enum.Material.Wood,
					"BorderFile_" .. FILES[i]
				)
			end)
		end
		for _, cPos in ipairs({0, 9}) do
			task.spawn(function()
				f3xCreatePartFast(
					"Normal",
					getCellWorldCFrame(i, cPos, 0.05),
					Vector3.new(1.8, BOARD_THICKNESS, TILE_SIZE * 0.85),
					BORDER_COL,
					Enum.Material.Wood,
					"BorderRank_" .. RANKS[i]
				)
			end)
		end
	end

	local backRank = {"R", "N", "B", "Q", "K", "B", "N", "R"}
	for c = 1, 8 do
		task.spawn(function()
			boardState[1][c] = spawnDetailedPiece(1, c, "W", backRank[c])
		end)
		task.spawn(function()
			boardState[2][c] = spawnDetailedPiece(2, c, "W", "P")
		end)
		task.spawn(function()
			boardState[8][c] = spawnDetailedPiece(8, c, "B", backRank[c])
		end)
		task.spawn(function()
			boardState[7][c] = spawnDetailedPiece(7, c, "B", "P")
		end)
	end

	task.wait(0.35)
	gameReady = true
	currentTurn = "W"
	statusText = "Ready! GREEN = Active Turn"
	syncGui()
	triggerAiTurnIfNeeded()
end

-- 10. PLAYER TOUCH & CLICK INTERACTION
local function findCellFromPart(hitPart)
	if not hitPart then
		return nil, nil
	end
	for r = 1, 8 do
		for c = 1, 8 do
			if tileParts[r] and tileParts[r][c] == hitPart then
				return r, c
			end
			local pObj = boardState[r] and boardState[r][c]
			if pObj and pObj.subParts then
				for _, item in ipairs(pObj.subParts) do
					if item.part == hitPart then
						return r, c
					end
				end
			end
		end
	end
	return nil, nil
end

local clickConn = mouse.Button1Down:Connect(function()
	if not boardOrigin then
		return
	end
	local target = mouse.Target
	if target == whiteSeatPart then
		assignSide(player, "W")
		return
	elseif target == blackSeatPart then
		assignSide(player, "B")
		return
	end
	if gameReady then
		local r, c = findCellFromPart(target)
		if r and c then
			handleCellInteract(r, c, player)
		end
	end
end)

local lastStepCooldown = {}
local stepCheckAccum = 0
local hbConn = RunService.Heartbeat:Connect(function(dt)
	if not boardOrigin then
		return
	end
	stepCheckAccum += dt
	if stepCheckAccum < 0.2 then
		return
	end
	stepCheckAccum = 0

	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local rel = boardOrigin:PointToObjectSpace(hrp.Position)
			if math.abs(rel.Y) < 5.5 then
				if claimPhaseActive then
					if math.abs(rel.X + 10.5) <= 4.6 and math.abs(rel.Z) <= 6.4 then
						if whitePlayer ~= plr then
							assignSide(plr, "W")
						end
					elseif math.abs(rel.X - 10.5) <= 4.6 and math.abs(rel.Z) <= 6.4 then
						if blackPlayer ~= plr then
							assignSide(plr, "B")
						end
					end
				elseif gameReady then
					local seatDist = TILE_SIZE * 4 + 5.6
					if math.abs(rel.X) <= 9.2 and math.abs(rel.Z - seatDist) <= 2.4 then
						if whitePlayer ~= plr then
							assignSide(plr, "W")
						end
					elseif math.abs(rel.X) <= 9.2 and math.abs(rel.Z + seatDist) <= 2.4 then
						if blackPlayer ~= plr then
							assignSide(plr, "B")
						end
					else
						local c = math.floor((rel.X / TILE_SIZE) + 4.5 + 0.5)
						local r = math.floor(4.5 - (rel.Z / TILE_SIZE) + 0.5)
						if r >= 1 and r <= 8 and c >= 1 and c <= 8 then
							local key = plr.UserId
							local last = lastStepCooldown[key]
							if not last or last.r ~= r or last.c ~= c then
								lastStepCooldown[key] = {r = r, c = c}
								handleCellInteract(r, c, plr)
							end
						else
							lastStepCooldown[plr.UserId] = nil
						end
					end
				end
			end
		end
	end
end)

createGui()
syncGui()

if btnBuild then
	btnBuild.MouseButton1Click:Connect(function()
		task.spawn(buildBoardFast)
	end)
end
if btnReset then
	btnReset.MouseButton1Click:Connect(clearBoard)
end
if btnJoinW then
	btnJoinW.MouseButton1Click:Connect(function()
		assignSide(player, "W")
	end)
end
if btnJoinB then
	btnJoinB.MouseButton1Click:Connect(function()
		assignSide(player, "B")
	end)
end
if btnAiW then
	btnAiW.MouseButton1Click:Connect(function()
		aiHelpWhite = not aiHelpWhite
		syncGui()
		triggerAiTurnIfNeeded()
	end)
end
if btnAiB then
	btnAiB.MouseButton1Click:Connect(function()
		aiHelpBlack = not aiHelpBlack
		syncGui()
		triggerAiTurnIfNeeded()
	end)
end

cleanupAll = function()
	if clickConn then
		clickConn:Disconnect()
	end
	if hbConn then
		hbConn:Disconnect()
	end
	clearBoard()
	if gui then
		pcall(function()
			gui:Destroy()
		end)
	end
end

if getgenv then
	getgenv()._F3XChessCleanup = cleanupAll
end
