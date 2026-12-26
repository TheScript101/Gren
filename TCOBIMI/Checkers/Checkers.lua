local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

if getgenv and getgenv()._F3XCheckersCleanup then
	pcall(getgenv()._F3XCheckersCleanup)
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

-- 2. BOARD, COLORS, PLAYERS & AI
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

local PIECE_VALUES = {M = 100, K = 180}

local AI_DIFFICULTIES = {
    {name = "EASY", depth = 2},
    {name = "NORMAL", depth = 3},
    {name = "HARD", depth = 4},
}
local aiDifficultyIndex = 2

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

local lastMoveText = "No move yet"
local forcedPiece = nil
local capturedCount = {W = 0, B = 0}
local kingCount = {W = 0, B = 0}
local statusText = "Equip F3X & Build"
local minimized = false

local gui, frame, bodyFrame, btnMin, btnClose
local lblStatus, lblPlayers, lblTurn, lblLastMove, btnBuild, btnReset, btnJoinW, btnJoinB, btnAiW, btnAiB, btnDifficulty

local cleanupAll

local function getCellWorldCFrame(r, c, yOffset)
	local offsetX = (c - 4.5) * TILE_SIZE
	local offsetZ = (4.5 - r) * TILE_SIZE
	return boardOrigin * CFrame.new(offsetX, yOffset or 0, offsetZ)
end

-- 3. TURN PAD INDICATORS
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
		frame.Size = minimized and UDim2.new(0, 325, 0, 28) or UDim2.new(0, 325, 0, 274)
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
	local old = pg:FindFirstChild("F3XCheckersGui")
	if old then
		old:Destroy()
	end

	gui = Instance.new("ScreenGui")
	gui.Name = "F3XCheckersGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999999
	gui.Parent = pg

	frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 325, 0, 274)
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
	titleLbl.Text = "F3X 3D CHECKERS // MINIMAX AI"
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
	makeLabel(78, "Diagonal moves • mandatory jumps", Color3.fromRGB(185, 175, 160), 10)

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

    btnDifficulty = Instance.new("TextButton")
    btnDifficulty.Size = UDim2.new(1, -12, 0, 25)
    btnDifficulty.Position = UDim2.new(0, 6, 0, 199)
    btnDifficulty.BackgroundColor3 = Color3.fromRGB(58, 48, 34)
    btnDifficulty.BorderColor3 = Color3.fromRGB(200, 160, 105)
    btnDifficulty.Text = "AI DIFFICULTY: NORMAL"
    btnDifficulty.TextColor3 = Color3.fromRGB(255, 235, 200)
    btnDifficulty.Font = Enum.Font.Code
    btnDifficulty.TextSize = 12
    btnDifficulty.Parent = bodyFrame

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
	lblPlayers.Text = string.format("White: %s (%d caps) | Black: %s (%d caps)", wText, capturedCount.W, bText, capturedCount.B)
	lblTurn.Text = (currentTurn == "W")
		and ("Turn: WHITE (" .. wText .. ")")
		or ("Turn: BLACK (" .. bText .. ")")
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
    if btnDifficulty then btnDifficulty.Text = "AI DIFFICULTY: " .. AI_DIFFICULTIES[aiDifficultyIndex].name end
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

-- 5. CHECKERS PIECES: LOW STACKED CYLINDER DISCS
local function spawnDetailedPiece(r, c, side, kind)
    local rootCf = getCellWorldCFrame(r, c, BOARD_THICKNESS * 0.5)
    local mainCol = (side == "W") and WHITE_MAIN_COL or BLACK_MAIN_COL
    local trimCol = (side == "W") and WHITE_TRIM_COL or BLACK_TRIM_COL
    local mainMat = (side == "W") and Enum.Material.Marble or Enum.Material.Granite
    local subParts = {}

    local function addDisc(y, thickness, diameter, col, tag)
        local offset = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90))
        local p = f3xCreatePartFast(
            "Cylinder",
            rootCf * offset,
            Vector3.new(thickness, diameter, diameter),
            col,
            mainMat,
            string.format("Checkers_%s_%s_%s", side, kind, tag)
        )
        if p then
            table.insert(subParts, {part = p, offsetCf = offset})
        end
    end

    addDisc(0.18, 0.30, 3.35, mainCol, "Base")
    addDisc(0.38, 0.14, 2.85, trimCol, "Trim")
    addDisc(0.50, 0.20, 2.45, mainCol, "Top")
    if kind == "K" then
        addDisc(0.66, 0.12, 1.75, trimCol, "KingRing")
        addDisc(0.79, 0.16, 1.35, mainCol, "KingTop")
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

-- 6. AMERICAN CHECKERS RULES
local function inBounds(r,c) return r>=1 and r<=8 and c>=1 and c<=8 end
local function getCaptureMovesFor(r,c)
    local moves={}
    local p=boardState[r] and boardState[r][c]
    if not p then return moves end
    local dirs=p.kind=="K" and {{1,-1},{1,1},{-1,-1},{-1,1}} or { {(p.side=="W") and 1 or -1,-1}, {(p.side=="W") and 1 or -1,1} }
    for _,d in ipairs(dirs) do
        local mr,mc=r+d[1],c+d[2]
        local tr,tc=r+d[1]*2,c+d[2]*2
        if inBounds(mr,mc) and inBounds(tr,tc) then
            local mid=boardState[mr] and boardState[mr][mc]
            if mid and mid.side~=p.side and not boardState[tr][tc] then
                table.insert(moves,{r=tr,c=tc,isCapture=true,capR=mr,capC=mc})
            end
        end
    end
    return moves
end
local function hasAnyCapture(side)
    for r=1,8 do for c=1,8 do local p=boardState[r] and boardState[r][c]; if p and p.side==side and #getCaptureMovesFor(r,c)>0 then return true end end end
    return false
end
local function getLegalMovesFor(r,c)
    local p=boardState[r] and boardState[r][c]
    if not p then return {} end
    local caps=getCaptureMovesFor(r,c)
    if #caps>0 then return caps end
    if hasAnyCapture(p.side) then return {} end
    local moves={}
    local dirs=p.kind=="K" and {{1,-1},{1,1},{-1,-1},{-1,1}} or { {(p.side=="W") and 1 or -1,-1}, {(p.side=="W") and 1 or -1,1} }
    for _,d in ipairs(dirs) do
        local tr,tc=r+d[1],c+d[2]
        if inBounds(tr,tc) and not boardState[tr][tc] then table.insert(moves,{r=tr,c=tc,isCapture=false}) end
    end
    return moves
end
local function cloneBoard(board)
    local copy={}
    for r=1,8 do copy[r]={}; for c=1,8 do local p=board[r] and board[r][c]; if p then copy[r][c]={side=p.side,kind=p.kind} end end end
    return copy
end
local function getTurnSequencesForBoard(board,side)
    local sequences={}
    local function capturesFrom(r,c,path,current)
        local p=current[r][c]
        local dirs=p.kind=="K" and {{1,-1},{1,1},{-1,-1},{-1,1}} or { {(side=="W") and 1 or -1,-1}, {(side=="W") and 1 or -1,1} }
        local found=false
        for _,d in ipairs(dirs) do
            local mr,mc=r+d[1],c+d[2]
            local tr,tc=r+d[1]*2,c+d[2]*2
            if inBounds(mr,mc) and inBounds(tr,tc) then
                local mid=current[mr][mc]
                if mid and mid.side~=side and not current[tr][tc] then
                    found=true
                    local nextBoard=cloneBoard(current)
                    local moving=nextBoard[r][c]
                    nextBoard[r][c]=nil; nextBoard[mr][mc]=nil; nextBoard[tr][tc]=moving
                    local promoted=moving.kind=="M" and ((side=="W" and tr==8) or (side=="B" and tr==1))
                    if promoted then moving.kind="K" end
                    local nextPath={}
                    for i,v in ipairs(path) do nextPath[i]=v end
                    table.insert(nextPath,{r1=r,c1=c,r2=tr,c2=tc,capR=mr,capC=mc,isCapture=true,promotes=promoted})
                    if promoted then
                        table.insert(sequences,nextPath)
                    else
                        local before=#sequences
                        capturesFrom(tr,tc,nextPath,nextBoard)
                        if #sequences==before then table.insert(sequences,nextPath) end
                    end
                end
            end
        end
        return found
    end
    local any=false
    for r=1,8 do for c=1,8 do local p=board[r] and board[r][c]; if p and p.side==side then
        -- Generate capture branches using this simulated board, not the live board.
        local dirs=p.kind=="K" and {{1,-1},{1,1},{-1,-1},{-1,1}} or { {(side=="W") and 1 or -1,-1}, {(side=="W") and 1 or -1,1} }
        for _,d in ipairs(dirs) do
            local mr,mc=r+d[1],c+d[2]; local tr,tc=r+d[1]*2,c+d[2]*2
            if inBounds(mr,mc) and inBounds(tr,tc) and board[mr][mc] and board[mr][mc].side~=side and not board[tr][tc] then any=true end
        end
    end end end
    if any then
        for r=1,8 do for c=1,8 do local p=board[r] and board[r][c]; if p and p.side==side then
            local dirs=p.kind=="K" and {{1,-1},{1,1},{-1,-1},{-1,1}} or { {(side=="W") and 1 or -1,-1}, {(side=="W") and 1 or -1,1} }
            local can=false
            for _,d in ipairs(dirs) do local mr,mc=r+d[1],c+d[2]; local tr,tc=r+d[1]*2,c+d[2]*2
                if inBounds(mr,mc) and inBounds(tr,tc) and board[mr][mc] and board[mr][mc].side~=side and not board[tr][tc] then can=true end
            end
            if can then capturesFrom(r,c,{},board) end
        end end end
        return sequences
    end
    for r=1,8 do for c=1,8 do local p=board[r] and board[r][c]; if p and p.side==side then
        local dirs=p.kind=="K" and {{1,-1},{1,1},{-1,-1},{-1,1}} or { {(side=="W") and 1 or -1,-1}, {(side=="W") and 1 or -1,1} }
        for _,d in ipairs(dirs) do local tr,tc=r+d[1],c+d[2]; if inBounds(tr,tc) and not board[tr][tc] then table.insert(sequences,{{r1=r,c1=c,r2=tr,c2=tc,isCapture=false}}) end end
    end end end
    return sequences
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

-- 7. MINIMAX CHECKERS AI WITH ALPHA-BETA PRUNING
local function applySequenceToBoard(board,sequence)
    local result=cloneBoard(board)
    for _,m in ipairs(sequence) do
        local p=result[m.r1][m.c1]
        if not p then break end
        result[m.r1][m.c1]=nil
        if m.isCapture and m.capR then result[m.capR][m.capC]=nil end
        result[m.r2][m.c2]=p
        if p.kind=="M" and ((p.side=="W" and m.r2==8) or (p.side=="B" and m.r2==1)) then p.kind="K" end
    end
    return result
end
local function sequencesForBoard(board,side)
    local live=boardState
    boardState=board
    local result=getTurnSequencesForBoard(board,side)
    boardState=live
    return result
end
local function evaluateBoard(board,perspective)
    local score,counts=0,{W=0,B=0}
    for r=1,8 do for c=1,8 do local p=board[r][c]; if p then
        counts[p.side]+=1
        local value=p.kind=="K" and 185 or 100
        local advance=p.side=="W" and (r-1) or (8-r)
        local center=3.5-(math.abs(c-4.5)+math.abs(r-4.5))*0.35
        local pos=(p.kind=="M" and advance*5 or 0)+center*3
        if c==1 or c==8 then pos+=3 end
        score += (p.side==perspective and 1 or -1)*(value+pos)
    end end end
    if counts[perspective]==0 then return -100000 end
    local enemy=perspective=="W" and "B" or "W"
    if counts[enemy]==0 then return 100000 end
    return score
end
local function minimax(board,side,perspective,depth,alpha,beta)
    local moves=sequencesForBoard(board,side)
    local enemy=side=="W" and "B" or "W"
    if depth<=0 or #moves==0 then
        local score=evaluateBoard(board,perspective)
        if #moves==0 then score += (side==perspective) and -50000 or 50000 end
        return score
    end
    local maximizing=side==perspective
    local best=maximizing and -math.huge or math.huge
    for _,seq in ipairs(moves) do
        local score=minimax(applySequenceToBoard(board,seq),enemy,perspective,depth-1,alpha,beta)
        if maximizing then best=math.max(best,score); alpha=math.max(alpha,best)
        else best=math.min(best,score); beta=math.min(beta,best) end
        if beta<=alpha then break end
    end
    return best
end
local function chooseBestAiMove(side)
    local moves=sequencesForBoard(boardState,side)
    local best,bestScore=nil,-math.huge
    local depth=AI_DIFFICULTIES[aiDifficultyIndex].depth
    for _,seq in ipairs(moves) do
        local enemy=side=="W" and "B" or "W"
        local score=minimax(applySequenceToBoard(boardState,seq),enemy,side,depth-1,-math.huge,math.huge)
        score+=math.random()*0.05
        if score>bestScore then bestScore=score; best=seq end
    end
    return best
end

-- 8. MOVE EXECUTION, FORCED MULTI-JUMPS & AI
local executeMove
local triggerAiTurnIfNeeded
local function finishTurn(actor)
    forcedPiece=nil; selectedCell=nil; clearHighlights()
    currentTurn=currentTurn=="W" and "B" or "W"
    local count=0
    for r=1,8 do for c=1,8 do local p=boardState[r][c]; if p and p.side==currentTurn then count+=1 end end end
    if count==0 or #sequencesForBoard(boardState,currentTurn)==0 then
        gameReady=false
        statusText=(currentTurn=="W" and "BLACK" or "WHITE").." WINS! ("..actor..")"
    end
    syncGui()
    triggerAiTurnIfNeeded()
end
executeMove=function(r1,c1,r2,c2,actor)
    local piece=boardState[r1] and boardState[r1][c1]
    if not piece then return false end
    local chosen
    for _,m in ipairs(getLegalMovesFor(r1,c1)) do if m.r==r2 and m.c==c2 then chosen=m; break end end
    if not chosen then return false end
    local wasMan=piece.kind=="M"
    boardState[r1][c1]=nil
    if chosen.isCapture then
        local victim=boardState[chosen.capR][chosen.capC]
        if victim then removePieceParts(victim); capturedCount[piece.side]+=1 end
        boardState[chosen.capR][chosen.capC]=nil
    end
    boardState[r2][c2]=piece
    local promoted=wasMan and ((piece.side=="W" and r2==8) or (piece.side=="B" and r2==1))
    if promoted then
        removePieceParts(piece)
        boardState[r2][c2]=spawnDetailedPiece(r2,c2,piece.side,"K")
        kingCount[piece.side]+=1
        piece=boardState[r2][c2]
    else
        movePieceParts(piece,r2,c2)
    end
    local notation=string.format("%s%s-%s%s",FILES[c1],RANKS[r1],FILES[c2],RANKS[r2])
    if chosen.isCapture then notation=notation.." x" end
    if promoted then notation=notation.." KING" end
    lastMoveText=notation
    statusText=actor..": "..notation
    if chosen.isCapture and not promoted then
        local more=getCaptureMovesFor(r2,c2)
        if #more>0 then
            forcedPiece={r=r2,c=c2}; selectedCell={r=r2,c=c2}
            statusText=statusText.." — JUMP AGAIN"
            showSelectionAndMoves(r2,c2); syncGui()
            return true
        end
    end
    finishTurn(actor)
    return true
end
triggerAiTurnIfNeeded=function()
    if not gameReady or aiThinking then return end
    if not ((currentTurn=="W" and aiHelpWhite) or (currentTurn=="B" and aiHelpBlack)) then return end
    aiThinking=true
    task.spawn(function()
        task.wait(0.35)
        if not gameReady then aiThinking=false; return end
        local side=currentTurn
        local seq=chooseBestAiMove(side)
        if not seq or #seq==0 then
            aiThinking=false; gameReady=false
            statusText=(side=="W" and "BLACK" or "WHITE").." WINS! (no legal moves)"
            syncGui(); return
        end
        local actor=side=="W" and "White AI" or "Black AI"
        for _,step in ipairs(seq) do
            if not gameReady or currentTurn~=side then break end
            if not executeMove(step.r1,step.c1,step.r2,step.c2,actor) then break end
            task.wait(0.18)
        end
        aiThinking=false
        if gameReady then triggerAiTurnIfNeeded() end
    end)
end
local function canPlayerControlSide(plr,side)
    if not plr then return false end
    return side=="W" and whitePlayer==plr or side=="B" and blackPlayer==plr
end
local function handleCellInteract(r,c,actor)
    if not gameReady or not actor or aiThinking or not canPlayerControlSide(actor,currentTurn) then return end
    local clicked=boardState[r] and boardState[r][c]
    if forcedPiece then
        if r==forcedPiece.r and c==forcedPiece.c then selectedCell={r=r,c=c}; showSelectionAndMoves(r,c); return end
        if selectedCell and selectedCell.r==forcedPiece.r and selectedCell.c==forcedPiece.c then
            executeMove(forcedPiece.r,forcedPiece.c,r,c,actor.Name)
        end
        return
    end
    if selectedCell then
        local sr,sc=selectedCell.r,selectedCell.c
        if sr==r and sc==c then clearHighlights(); selectedCell=nil; syncGui(); return end
        if clicked and clicked.side==currentTurn then selectedCell={r=r,c=c}; showSelectionAndMoves(r,c); return end
        if not executeMove(sr,sc,r,c,actor.Name) then statusText="Illegal move — captures are mandatory"; syncGui() end
    elseif clicked and clicked.side==currentTurn then
        selectedCell={r=r,c=c}; showSelectionAndMoves(r,c)
    end
end

-- 9. STEP 1: WHITE & BLACK PADS FOR 5 SECONDS -> FAST BOARD & PIECES
local function clearBoard()
	gameReady = false
	claimPhaseActive = false
	aiThinking = false
	selectedCell = nil
	table.clear(highlightedCells)
	forcedPiece = nil
	capturedCount = {W = 0, B = 0}
	kingCount = {W = 0, B = 0}
	currentTurn = "W"
	whitePlayer = nil
	blackPlayer = nil
	whiteSeatPart = nil
	blackSeatPart = nil
	lastMoveText = "No move yet"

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
		statusText = string.format("Step 1: Stand on side pad! (%ds)", sec)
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
		"CheckersBoardBase"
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
					"CheckersTile"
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

    -- 12 men per side, placed only on dark squares.
    for r = 1, 3 do
        for c = 1, 8 do
            if (r + c) % 2 == 0 then
                local rr, cc = r, c
                task.spawn(function() boardState[rr][cc] = spawnDetailedPiece(rr,cc,"W","M") end)
            end
        end
    end
    for r = 6, 8 do
        for c = 1, 8 do
            if (r + c) % 2 == 0 then
                local rr, cc = r, c
                task.spawn(function() boardState[rr][cc] = spawnDetailedPiece(rr,cc,"B","M") end)
            end
        end
    end

	task.wait(0.8)
	gameReady = true
	currentTurn = "W"
	statusText = "Ready! Mandatory captures are on"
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
if btnDifficulty then
    btnDifficulty.MouseButton1Click:Connect(function()
        aiDifficultyIndex = (aiDifficultyIndex % #AI_DIFFICULTIES) + 1
        syncGui()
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
	getgenv()._F3XCheckersCleanup = cleanupAll
end
