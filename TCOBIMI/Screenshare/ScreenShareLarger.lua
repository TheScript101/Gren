local Players = game:GetService("Players")
local player = Players.LocalPlayer

if getgenv and getgenv()._F3XPhoneScreenCleanup then
    pcall(getgenv()._F3XPhoneScreenCleanup)
end

local STREAM_URL = "http://192.168.1.6:8765/frame?w=128&h=64"
local SCREEN_WIDTH = 128
local SCREEN_HEIGHT = 64
local PIXEL_SIZE = 0.45
local PIXEL_DEPTH = 0.12
local FPS_OPTIONS = {5, 8, 10, 100}
local fpsIndex = 1

local screenParts = {}
local screenBuilt = false
local previousColors = {}
local screenOrigin
local running = false
local building = false
local alive = true
local lastFrame = -1
local statusText = "Equip F3X, then Build"
local gui
local frame
local bodyFrame
local lblStatus
local lblInfo
local btnMin
local btnClose
local btnBuild
local btnClear
local btnStart
local btnFps
local minimized = false

local function findF3XEndpoint()
    local character = player.Character
    local backpack = player:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({character, backpack}) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") then
                    local api = tool:FindFirstChild("SyncAPI", true)
                    local endpoint = api and api:FindFirstChild("ServerEndpoint")
                    if endpoint and (endpoint:IsA("RemoteFunction") or endpoint:IsA("RemoteEvent")) then
                        return endpoint
                    end
                    for _, descendant in ipairs(tool:GetDescendants()) do
                        if descendant.Name == "ServerEndpoint" and (descendant:IsA("RemoteFunction") or descendant:IsA("RemoteEvent")) then
                            return descendant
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
        return false, "F3X endpoint not found"
    end
    local args = {...}
    if syncEndpoint:IsA("RemoteFunction") then
        local ok, result = pcall(function()
            return syncEndpoint:InvokeServer(table.unpack(args))
        end)
        return ok and result ~= false, result
    end
    local ok, result = pcall(function()
        syncEndpoint:FireServer(table.unpack(args))
    end)
    return ok, result
end

local function updateGui()
    if lblStatus then
        lblStatus.Text = "Status: " .. statusText
    end
    if lblInfo then
        lblInfo.Text = string.format("Screen: %dx%d  |  FPS: %d  |  Pixels: %d", SCREEN_WIDTH, SCREEN_HEIGHT, FPS_OPTIONS[fpsIndex], #screenParts)
    end
    if btnStart then
        btnStart.Text = running and "STOP STREAM" or "START STREAM"
        btnStart.BackgroundColor3 = running and Color3.fromRGB(125, 48, 38) or Color3.fromRGB(42, 105, 62)
    end
    if btnFps then
        btnFps.Text = "FPS: " .. FPS_OPTIONS[fpsIndex]
    end
end

local function setMinimized(value)
    minimized = value
    bodyFrame.Visible = not value
    frame.Size = value and UDim2.new(0, 325, 0, 28) or UDim2.new(0, 325, 0, 220)
    btnMin.Text = value and "+" or "-"
end

local function createGui()
    local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
    if not playerGui then
        return
    end
    local old = playerGui:FindFirstChild("F3XPhoneScreenGui")
    if old then
        old:Destroy()
    end

    gui = Instance.new("ScreenGui")
    gui.Name = "F3XPhoneScreenGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999999
    gui.Parent = playerGui

    frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 325, 0, 220)
    frame.Position = UDim2.new(0, 20, 0.28, 0)
    frame.BackgroundColor3 = Color3.fromRGB(22, 20, 18)
    frame.BorderSizePixel = 2
    frame.BorderColor3 = Color3.fromRGB(205, 165, 95)
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local titleBar = Instance.new("Frame")
    titleBar.Size = UDim2.new(1, 0, 0, 26)
    titleBar.BackgroundColor3 = Color3.fromRGB(34, 30, 26)
    titleBar.BorderSizePixel = 0
    titleBar.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -60, 1, 0)
    title.Position = UDim2.new(0, 8, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "F3X PHONE SCREEN // LIVE"
    title.TextColor3 = Color3.fromRGB(245, 205, 130)
    title.Font = Enum.Font.Code
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = titleBar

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

    local function makeLabel(y, text, color, size)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -12, 0, 20)
        label.Position = UDim2.new(0, 6, 0, y)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = color
        label.Font = Enum.Font.Code
        label.TextSize = size or 12
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = bodyFrame
        return label
    end

    lblStatus = makeLabel(4, "Status: " .. statusText, Color3.fromRGB(225, 225, 225), 12)
    lblInfo = makeLabel(25, "", Color3.fromRGB(245, 220, 155), 11)
    makeLabel(47, "Build a 64x36 screen in front of your character.", Color3.fromRGB(185, 175, 160), 10)

    btnBuild = Instance.new("TextButton")
    btnBuild.Size = UDim2.new(0.5, -9, 0, 30)
    btnBuild.Position = UDim2.new(0, 6, 0, 72)
    btnBuild.BackgroundColor3 = Color3.fromRGB(70, 52, 32)
    btnBuild.BorderColor3 = Color3.fromRGB(200, 160, 105)
    btnBuild.Text = "BUILD SCREEN"
    btnBuild.TextColor3 = Color3.fromRGB(255, 245, 225)
    btnBuild.Font = Enum.Font.Code
    btnBuild.TextSize = 12
    btnBuild.Parent = bodyFrame

    btnClear = Instance.new("TextButton")
    btnClear.Size = UDim2.new(0.5, -9, 0, 30)
    btnClear.Position = UDim2.new(0.5, 3, 0, 72)
    btnClear.BackgroundColor3 = Color3.fromRGB(85, 28, 28)
    btnClear.BorderColor3 = Color3.fromRGB(185, 75, 75)
    btnClear.Text = "CLEAR SCREEN"
    btnClear.TextColor3 = Color3.fromRGB(255, 225, 225)
    btnClear.Font = Enum.Font.Code
    btnClear.TextSize = 12
    btnClear.Parent = bodyFrame

    btnStart = Instance.new("TextButton")
    btnStart.Size = UDim2.new(0.5, -9, 0, 30)
    btnStart.Position = UDim2.new(0, 6, 0, 110)
    btnStart.BackgroundColor3 = Color3.fromRGB(42, 105, 62)
    btnStart.BorderColor3 = Color3.fromRGB(95, 190, 115)
    btnStart.Text = "START STREAM"
    btnStart.TextColor3 = Color3.fromRGB(235, 255, 235)
    btnStart.Font = Enum.Font.Code
    btnStart.TextSize = 12
    btnStart.Parent = bodyFrame

    btnFps = Instance.new("TextButton")
    btnFps.Size = UDim2.new(0.5, -9, 0, 30)
    btnFps.Position = UDim2.new(0.5, 3, 0, 110)
    btnFps.BackgroundColor3 = Color3.fromRGB(42, 48, 56)
    btnFps.BorderColor3 = Color3.fromRGB(115, 165, 220)
    btnFps.Text = "FPS: 5"
    btnFps.TextColor3 = Color3.fromRGB(210, 230, 250)
    btnFps.Font = Enum.Font.Code
    btnFps.TextSize = 12
    btnFps.Parent = bodyFrame

    btnMin.MouseButton1Click:Connect(function()
        setMinimized(not minimized)
    end)

    btnClose.MouseButton1Click:Connect(function()
        if getgenv then
            getgenv()._F3XPhoneScreenCleanup()
        end
    end)

    btnBuild.MouseButton1Click:Connect(function()
        if building then
            return
        end
        task.spawn(function()
            _G.F3XPhoneBuild()
        end)
    end)

    btnClear.MouseButton1Click:Connect(function()
        _G.F3XPhoneClear()
    end)

    btnStart.MouseButton1Click:Connect(function()
        if running then
            running = false
            statusText = "Stream stopped"
        elseif screenBuilt and #screenParts == SCREEN_WIDTH * SCREEN_HEIGHT then
            running = true
            statusText = "Connecting to phone..."
        else
            running = false
            statusText = "Build incomplete: " .. #screenParts .. "/" .. (SCREEN_WIDTH * SCREEN_HEIGHT)
        end
        updateGui()
    end)

    btnFps.MouseButton1Click:Connect(function()
        fpsIndex = fpsIndex % #FPS_OPTIONS + 1
        updateGui()
    end)

    updateGui()
end

local function removeScreen()
    running = false
    local toRemove = {}
    local seen = {}

    for _, part in ipairs(screenParts) do
        if typeof(part) == "Instance" and part:IsA("BasePart") and not seen[part] then
            seen[part] = true
            toRemove[#toRemove + 1] = part
        end
    end

    for _, part in ipairs(workspace:GetDescendants()) do
        if part:IsA("BasePart") and part.Name:match("^PhoneScreenPixel_") and not seen[part] then
            seen[part] = true
            toRemove[#toRemove + 1] = part
        end
    end

    table.clear(screenParts)
    table.clear(previousColors)
    lastFrame = -1
    screenBuilt = false

    local removed = 0
    for first = 1, #toRemove, 80 do
        local batch = {}
        for i = first, math.min(first + 79, #toRemove) do
            batch[#batch + 1] = toRemove[i]
        end
        local ok = callF3X("Remove", batch)
        if ok then
            removed += #batch
        end
    end

    statusText = "Cleared " .. tostring(removed) .. " pixels"
    updateGui()
end


local function buildScreen()
    if building then return end

    building = true
    running = false
    screenBuilt = false
    updateGui()

    syncEndpoint = findF3XEndpoint()

    if not syncEndpoint then
        statusText = "Equip F3X first!"
        building = false
        updateGui()
        return
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not root then
        statusText = "Character not ready"
        building = false
        updateGui()
        return
    end

    if #screenParts > 0 then
        removeScreen()
        building = true
    end

    local forward = Vector3.new(
        root.CFrame.LookVector.X,
        0,
        root.CFrame.LookVector.Z
    )

    if forward.Magnitude < 0.01 then
        forward = Vector3.new(0, 0, -1)
    else
        forward = forward.Unit
    end

    local center = root.Position + forward * 22 + Vector3.new(0, 7, 0)
    screenOrigin = CFrame.lookAt(center, center + forward)

    local startedAt = os.clock()
    local total = SCREEN_WIDTH * SCREEN_HEIGHT

    -- GLOBAL BUILD SETTINGS
    local CONCURRENT_BUILDS = 64

    local entries = table.create(total)
    local createdParts = table.create(total)

    local completed = 0
    local createdCount = 0
    local failed = 0

    statusText = "Preparing " .. total .. " pixels..."
    updateGui()

    -- PREPARE EVERY PIXEL BEFORE BUILDING
    for y = 1, SCREEN_HEIGHT do
        for x = 1, SCREEN_WIDTH do
            local index = (y - 1) * SCREEN_WIDTH + x

            local offsetX =
                (x - (SCREEN_WIDTH + 1) / 2) * PIXEL_SIZE

            local offsetY =
                ((SCREEN_HEIGHT + 1) / 2 - y) * PIXEL_SIZE

            local cf = screenOrigin * CFrame.new(offsetX, offsetY, 0)

            entries[index] = {
                Index = index,
                CFrame = cf,
                Part = nil,
                CapturedPart = nil
            }
        end
    end

    -- ONE LISTENER FOR THE ENTIRE SCREEN
    local captureConnection

    captureConnection = workspace.DescendantAdded:Connect(function(object)
        if not object:IsA("BasePart") then
            return
        end

        local localPosition =
            screenOrigin:PointToObjectSpace(object.Position)

        local x = math.floor(
            localPosition.X / PIXEL_SIZE
            + (SCREEN_WIDTH + 1) / 2 + 0.5
        )

        local y = math.floor(
            (SCREEN_HEIGHT + 1) / 2
            - localPosition.Y / PIXEL_SIZE + 0.5
        )

        if x < 1 or x > SCREEN_WIDTH
            or y < 1 or y > SCREEN_HEIGHT then
            return
        end

        local index = (y - 1) * SCREEN_WIDTH + x
        local entry = entries[index]

        if entry and not entry.Part and not entry.CapturedPart then
            if (object.Position - entry.CFrame.Position).Magnitude < 0.2 then
                entry.CapturedPart = object
            end
        end
    end)

    -- GLOBAL CONCURRENT WORKER POOL
    -- Workers continue across ALL rows without restarting.

    statusText = "Building all pixels concurrently..."
    updateGui()

    for worker = 1, CONCURRENT_BUILDS do
        task.spawn(function()

            for index = worker, total, CONCURRENT_BUILDS do
                if not alive then
                    break
                end

                local entry = entries[index]

                local _, result = callF3X(
                    "CreatePart",
                    "Normal",
                    entry.CFrame,
                    workspace
                )

                local part

                if typeof(result) == "Instance"
                    and result:IsA("BasePart") then

                    part = result

                elseif type(result) == "table" then

                    for _, value in pairs(result) do
                        if typeof(value) == "Instance"
                            and value:IsA("BasePart") then

                            part = value
                            break
                        end
                    end
                end

                entry.Part = part or entry.CapturedPart

                completed += 1
            end
        end)
    end

    -- WAIT FOR THE ENTIRE SCREEN, NOT INDIVIDUAL ROWS
    while completed < total and alive do
        statusText = string.format(
            "Concurrent building: %d/%d",
            completed,
            total
        )
        updateGui()

        task.wait(0.05)
    end

    if not alive then
        if captureConnection then
            captureConnection:Disconnect()
        end

        building = false
        return
    end

    -- Allow remaining replicated parts to arrive
    task.wait(0.2)

    if captureConnection then
        captureConnection:Disconnect()
    end

    -- CONFIGURE PIXELS AFTER ALL CREATION REQUESTS FINISH
    for y = 1, SCREEN_HEIGHT do
        if not alive then
            building = false
            return
        end

        local anchorBatch = {}
        local collisionBatch = {}
        local resizeBatch = {}
        local colorBatch = {}

        for x = 1, SCREEN_WIDTH do
            local index = (y - 1) * SCREEN_WIDTH + x
            local entry = entries[index]

            local part = entry.Part or entry.CapturedPart

            if part and part.Parent then
                part.Name = "PhoneScreenPixel_" .. index

                createdParts[index] = part
                createdCount += 1

                anchorBatch[#anchorBatch + 1] = {
                    Part = part,
                    Anchored = true
                }

                collisionBatch[#collisionBatch + 1] = {
                    Part = part,
                    CanCollide = false
                }

                resizeBatch[#resizeBatch + 1] = {
                    Part = part,
                    Size = Vector3.new(
                        PIXEL_SIZE,
                        PIXEL_SIZE,
                        PIXEL_DEPTH
                    ),
                    CFrame = entry.CFrame
                }

                colorBatch[#colorBatch + 1] = {
                    Part = part,
                    Color = Color3.new(0, 0, 0),
                    UnionColoring = true
                }
            else
                failed += 1
            end
        end

        if #anchorBatch > 0 then
            callF3X("SyncAnchor", anchorBatch)
            callF3X("SyncCollision", collisionBatch)
            callF3X("SyncResize", resizeBatch)
            callF3X("SyncColor", colorBatch)
        end

        screenParts = createdParts

        statusText = string.format(
            "Configuring row %d/%d | %d/%d pixels",
            y,
            SCREEN_HEIGHT,
            createdCount,
            total
        )

        updateGui()
    end

    screenParts = createdParts

    screenBuilt = createdCount == total
    building = false

    if screenBuilt then
        statusText = string.format(
            "Built %d pixels in %.1fs",
            createdCount,
            os.clock() - startedAt
        )
    else
        statusText = string.format(
            "Partial build: %d/%d | %d failed",
            createdCount,
            total,
            failed
        )
    end

    updateGui()
end

local function getFrame()
    local httpRequest = request or http_request
    if type(httpRequest) ~= "function" then
        return nil, "HTTP request function unavailable"
    end

    local ok, response = pcall(function()
        return httpRequest({
            Url = STREAM_URL,
            Method = "GET",
            Headers = {["Cache-Control"] = "no-cache"}
        })
    end)

    if not ok then
        return nil, tostring(response)
    end
    if not response or (response.StatusCode and response.StatusCode ~= 200) then
        return nil, "HTTP status " .. tostring(response and response.StatusCode)
    end

    local decodedOk, data = pcall(function()
        return game:GetService("HttpService"):JSONDecode(response.Body)
    end)
    if not decodedOk then
        return nil, "Invalid frame JSON"
    end
    if type(data) ~= "table" or type(data.rgb) ~= "table" then
        return nil, data.error or "Frame data missing RGB pixels"
    end
    if #data.rgb ~= SCREEN_WIDTH * SCREEN_HEIGHT * 3 then
        return nil, "Wrong pixel count: " .. tostring(#data.rgb)
    end
    return data
end

local function updatePixels(data)
    local colorChanges = {}
    local pixelIndex = 0
    for y = 1, SCREEN_HEIGHT do
        for x = 1, SCREEN_WIDTH do
            pixelIndex += 1
            local part = screenParts[pixelIndex]
            local base = (pixelIndex - 1) * 3
            local r = math.clamp(tonumber(data.rgb[base + 1]) or 0, 0, 255)
            local g = math.clamp(tonumber(data.rgb[base + 2]) or 0, 0, 255)
            local b = math.clamp(tonumber(data.rgb[base + 3]) or 0, 0, 255)
            local colorKey = string.char(math.floor(r), math.floor(g), math.floor(b))
            if part and part.Parent and previousColors[pixelIndex] ~= colorKey then
                previousColors[pixelIndex] = colorKey
                colorChanges[#colorChanges + 1] = {
                    Part = part,
                    Color = Color3.fromRGB(math.floor(r), math.floor(g), math.floor(b)),
                    UnionColoring = true
                }
            end
        end
    end

    if #colorChanges > 0 then
        for first = 1, #colorChanges, 576 do
            local batch = {}
            for i = first, math.min(first + 575, #colorChanges) do
                batch[#batch + 1] = colorChanges[i]
            end
            callF3X("SyncColor", batch)
        end
    end
    lastFrame = tonumber(data.frame) or lastFrame
    statusText = string.format("Live | Frame %s | Changed %d pixels", tostring(lastFrame), #colorChanges)
    updateGui()
end

_G.F3XPhoneBuild = buildScreen
_G.F3XPhoneClear = removeScreen

local function cleanup()
    alive = false
    running = false
    removeScreen()
    if gui and gui.Parent then
        gui:Destroy()
    end
    if getgenv and getgenv()._F3XPhoneScreenCleanup == cleanup then
        getgenv()._F3XPhoneScreenCleanup = nil
    end
end

if getgenv then
    getgenv()._F3XPhoneScreenCleanup = cleanup
end

createGui()

task.spawn(function()
    while alive do
        if running then
            if not screenBuilt or #screenParts ~= SCREEN_WIDTH * SCREEN_HEIGHT then
                statusText = "Build incomplete: " .. #screenParts .. "/" .. (SCREEN_WIDTH * SCREEN_HEIGHT)
                running = false
                updateGui()
            else
                local started = os.clock()
                local data, err = getFrame()
                if data then
                    if tonumber(data.frame) ~= lastFrame then
                        updatePixels(data)
                    end
                else
                    statusText = "Stream error: " .. tostring(err)
                    updateGui()
                end
                local interval = 1 / FPS_OPTIONS[fpsIndex]
                task.wait(math.max(0, interval - (os.clock() - started)))
            end
        else
            task.wait(0)
        end
    end
end)

statusText = syncEndpoint and "Ready | Equip F3X" or "F3X not found"
updateGui()
