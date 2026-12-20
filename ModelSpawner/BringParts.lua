
--// MODEL BRINGER V2
--// LocalScript - StarterPlayerScripts

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

--==================================================
-- CONFIGURATION
--==================================================

local DISTANCE_MIN = 5
local DISTANCE_MAX = 100
local HEIGHT_MIN = -25
local HEIGHT_MAX = 25

local distance = 15
local heightOffset = 0
local autoFloor = true

local lastBring = nil

local COLORS = {
    Background = Color3.fromRGB(20, 20, 23),
    Panel = Color3.fromRGB(28, 28, 33),
    Element = Color3.fromRGB(40, 40, 46),
    Accent = Color3.fromRGB(85, 125, 220),
    White = Color3.fromRGB(245, 245, 245),
    Gray = Color3.fromRGB(155, 155, 165),
    Green = Color3.fromRGB(75, 200, 120),
    Red = Color3.fromRGB(225, 75, 75)
}

--==================================================
-- GUI CREATION
--==================================================

local oldGui = playerGui:FindFirstChild("ModelBringerV2")
if oldGui then
    oldGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "ModelBringerV2"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = playerGui

local function create(class, parent, properties)
    local obj = Instance.new(class)

    for property, value in pairs(properties or {}) do
        obj[property] = value
    end

    obj.Parent = parent
    return obj
end

local function corner(obj, radius)
    create("UICorner", obj, {
        CornerRadius = UDim.new(0, radius or 7)
    })
end

local function outline(obj, color)
    create("UIStroke", obj, {
        Color = color or Color3.fromRGB(65, 65, 75),
        Thickness = 1
    })
end

local function label(parent, text, size, position, fontSize)
    return create("TextLabel", parent, {
        BackgroundTransparency = 1,
        Text = text,
        Size = size,
        Position = position,
        TextColor3 = COLORS.White,
        Font = Enum.Font.Gotham,
        TextSize = fontSize or 13,
        TextXAlignment = Enum.TextXAlignment.Left
    })
end

local function button(parent, text, size, position)
    local obj = create("TextButton", parent, {
        Size = size,
        Position = position,
        BackgroundColor3 = COLORS.Element,
        Text = text,
        TextColor3 = COLORS.White,
        TextSize = 13,
        Font = Enum.Font.GothamSemibold,
        AutoButtonColor = true
    })

    corner(obj, 7)
    return obj
end

--==================================================
-- DRAGGING SYSTEM
--==================================================

local function makeDraggable(object, dragArea)
    local dragging = false
    local dragStart
    local startPosition

    dragArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            dragStart = input.Position
            startPosition = object.Position

            local connection
            connection = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    connection:Disconnect()
                end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end

        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

            local delta = input.Position - dragStart

            object.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

--==================================================
-- NOTIFICATION SYSTEM
--==================================================

local notification = create("Frame", gui, {
    Size = UDim2.fromOffset(260, 55),
    Position = UDim2.new(1, 280, 0, 20),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
    ZIndex = 10
})

corner(notification, 9)
outline(notification)

local notificationTitle = create("TextLabel", notification, {
    Size = UDim2.new(1, -20, 0, 25),
    Position = UDim2.fromOffset(10, 5),
    BackgroundTransparency = 1,
    Text = "Notification",
    TextColor3 = COLORS.White,
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 11
})

local notificationText = create("TextLabel", notification, {
    Size = UDim2.new(1, -20, 0, 20),
    Position = UDim2.fromOffset(10, 29),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = COLORS.Gray,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 11
})

local notificationId = 0

local function notify(title, message, success)
    notificationId += 1
    local currentId = notificationId

    notificationTitle.Text = title
    notificationText.Text = message

    notificationTitle.TextColor3 =
        success and COLORS.Green or COLORS.Red

    TweenService:Create(notification, TweenInfo.new(0.25), {
        Position = UDim2.new(1, -275, 0, 20)
    }):Play()

    task.delay(2.5, function()
        if currentId ~= notificationId then return end

        TweenService:Create(notification, TweenInfo.new(0.25), {
            Position = UDim2.new(1, 280, 0, 20)
        }):Play()
    end)
end

--==================================================
-- MAIN WINDOW
--==================================================

local main = create("Frame", gui, {
    Size = UDim2.fromOffset(390, 180),
    Position = UDim2.new(0.5, -195, 0.5, -90),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0
})

corner(main, 10)
outline(main)

local topBar = create("Frame", main, {
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0
})

corner(topBar, 10)

local title = label(
    topBar,
    "MODEL BRINGER V2",
    UDim2.new(1, -105, 1, 0),
    UDim2.fromOffset(12, 0),
    14
)

title.Font = Enum.Font.GothamBold

local settingsButton = button(
    topBar,
    "SETTINGS",
    UDim2.fromOffset(72, 26),
    UDim2.new(1, -82, 0, 6)
)

settingsButton.TextSize = 10

makeDraggable(main, topBar)

local pathBox = create("TextBox", main, {
    Size = UDim2.new(1, -20, 0, 43),
    Position = UDim2.fromOffset(10, 50),
    BackgroundColor3 = COLORS.Element,
    TextColor3 = COLORS.White,
    PlaceholderColor3 = COLORS.Gray,
    PlaceholderText = 'Enter path (ex: workspace.Folder.Model)',
    Text = "",
    TextSize = 12,
    Font = Enum.Font.Gotham,
    ClearTextOnFocus = false,
    TextWrapped = true
})

corner(pathBox, 7)
outline(pathBox)

local bringButton = button(
    main,
    "BRING OBJECT HERE",
    UDim2.new(0.65, -12, 0, 38),
    UDim2.fromOffset(10, 105)
)

bringButton.BackgroundColor3 = COLORS.Accent

local undoButton = button(
    main,
    "UNDO",
    UDim2.new(0.35, -8, 0, 38),
    UDim2.new(0.65, 2, 0, 105)
)

local status = label(
    main,
    "Status: Ready",
    UDim2.new(1, -20, 0, 20),
    UDim2.fromOffset(10, 150),
    11
)

status.TextColor3 = COLORS.Gray

--==================================================
-- SETTINGS WINDOW
--==================================================

local settings = create("Frame", gui, {
    Size = UDim2.fromOffset(310, 300),
    Position = UDim2.new(0.5, 205, 0.5, -150),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    Visible = false
})

corner(settings, 10)
outline(settings)

local settingsTop = create("Frame", settings, {
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0
})

corner(settingsTop, 10)

local settingsTitle = label(
    settingsTop,
    "SETTINGS",
    UDim2.new(1, -50, 1, 0),
    UDim2.fromOffset(12, 0),
    14
)

settingsTitle.Font = Enum.Font.GothamBold

local closeSettings = button(
    settingsTop,
    "X",
    UDim2.fromOffset(28, 26),
    UDim2.new(1, -35, 0, 6)
)

makeDraggable(settings, settingsTop)

settingsButton.MouseButton1Click:Connect(function()
    settings.Visible = not settings.Visible
end)

closeSettings.MouseButton1Click:Connect(function()
    settings.Visible = false
end)

--==================================================
-- AUTO FLOOR TOGGLE
--==================================================

label(
    settings,
    "Auto Floor Location",
    UDim2.new(1, -100, 0, 25),
    UDim2.fromOffset(12, 53),
    12
)

local floorToggle = button(
    settings,
    "ON",
    UDim2.fromOffset(55, 25),
    UDim2.new(1, -67, 0, 53)
)

floorToggle.BackgroundColor3 = COLORS.Green

floorToggle.MouseButton1Click:Connect(function()
    autoFloor = not autoFloor

    floorToggle.Text = autoFloor and "ON" or "OFF"
    floorToggle.BackgroundColor3 =
        autoFloor and COLORS.Green or COLORS.Red
end)

--==================================================
-- SLIDER SYSTEM
--==================================================

local function createSlider(parent, titleText, y, minValue, maxValue, initial, callback)
    local titleLabel = label(
        parent,
        titleText,
        UDim2.new(0.7, 0, 0, 22),
        UDim2.fromOffset(12, y),
        12
    )

    local valueLabel = label(
        parent,
        tostring(initial),
        UDim2.new(0, 65, 0, 22),
        UDim2.new(1, -77, 0, y),
        12
    )

    valueLabel.TextXAlignment = Enum.TextXAlignment.Right

    local track = create("TextButton", parent, {
        Size = UDim2.new(1, -24, 0, 8),
        Position = UDim2.fromOffset(12, y + 30),
        BackgroundColor3 = COLORS.Element,
        Text = "",
        AutoButtonColor = false
    })

    corner(track, 5)

    local fill = create("Frame", track, {
        Size = UDim2.new(
            (initial - minValue) / (maxValue - minValue),
            0, 1, 0
        ),
        BackgroundColor3 = COLORS.Accent,
        BorderSizePixel = 0
    })

    corner(fill, 5)

    local knob = create("Frame", track, {
        Size = UDim2.fromOffset(14, 14),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(fill.Size.X.Scale, 0, 0.5, 0),
        BackgroundColor3 = COLORS.White,
        BorderSizePixel = 0
    })

    corner(knob, 10)

    local dragging = false

    local function update(input)
        local relativeX = math.clamp(
            (input.Position.X - track.AbsolutePosition.X)
            / track.AbsoluteSize.X,
            0, 1
        )

        local value = math.floor(
            minValue + relativeX * (maxValue - minValue) + 0.5
        )

        fill.Size = UDim2.new(relativeX, 0, 1, 0)
        knob.Position = UDim2.new(relativeX, 0, 0.5, 0)

        valueLabel.Text = tostring(value)
        callback(value)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            update(input)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        ) then
            update(input)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

createSlider(
    settings,
    "Bring Distance",
    100,
    DISTANCE_MIN,
    DISTANCE_MAX,
    distance,
    function(value)
        distance = value
    end
)

createSlider(
    settings,
    "Height Offset",
    165,
    HEIGHT_MIN,
    HEIGHT_MAX,
    heightOffset,
    function(value)
        heightOffset = value
    end
)

label(
    settings,
    "Placement distance: 5 - 100 studs",
    UDim2.new(1, -20, 0, 18),
    UDim2.fromOffset(12, 218),
    10
).TextColor3 = COLORS.Gray

label(
    settings,
    "Height offset: -25 to +25 studs",
    UDim2.new(1, -20, 0, 18),
    UDim2.fromOffset(12, 238),
    10
).TextColor3 = COLORS.Gray

label(
    settings,
    "Auto Floor: detects surfaces below the model",
    UDim2.new(1, -20, 0, 30),
    UDim2.fromOffset(12, 260),
    9
).TextColor3 = COLORS.Gray

--==================================================
-- PATH PARSER
--==================================================

local function trim(s)
    return s:match("^%s*(.-)%s*$")
end

local function parsePathSegments(path)
    local segments = {}
    local i = 1
    local n = #path

    while i <= n do
        local c = path:sub(i, i)

        if c:match("%s") or c == "." then
            i += 1

        elseif c == "[" then
            i += 1

            while i <= n and path:sub(i, i):match("%s") do
                i += 1
            end

            local q = path:sub(i, i)

            if q == '"' or q == "'" then
                i += 1
                local seg = ""

                while i <= n do
                    local ch = path:sub(i, i)

                    if ch == "\\" then
                        local nextChar = path:sub(i + 1, i + 1)
                        if nextChar ~= "" then
                            seg ..= nextChar
                            i += 2
                        else
                            i += 1
                        end

                    elseif ch == q then
                        break
                    else
                        seg ..= ch
                        i += 1
                    end
                end

                if path:sub(i, i) ~= q then
                    return {}
                end

                i += 1

                while i <= n and path:sub(i, i):match("%s") do
                    i += 1
                end

                if path:sub(i, i) ~= "]" then
                    return {}
                end

                table.insert(segments, seg)
                i += 1

            else
                local j = i

                while j <= n and path:sub(j, j) ~= "]" do
                    j += 1
                end

                if j > n then return {} end

                local token = trim(path:sub(i, j - 1))

                if token ~= "" then
                    table.insert(segments, token)
                end

                i = j + 1
            end

        else
            local j = i

            while j <= n do
                local ch = path:sub(j, j)
                if ch == "." or ch == "[" then break end
                j += 1
            end

            local token = trim(path:sub(i, j - 1))

            if token ~= "" then
                table.insert(segments, token)
            end

            i = j
        end
    end

    return segments
end

local function getObjectFromPath(path)
    local segments = parsePathSegments(path)

    if #segments == 0 then return nil end

    local first = tostring(segments[1]):lower()
    local current

    if first == "workspace" or first == "work" then
        current = workspace

    elseif first == "game" then
        current = game

    else
        current = game:FindFirstChild(segments[1])
            or workspace:FindFirstChild(segments[1])
    end

    if not current then return nil end

    for i = 2, #segments do
        if typeof(current) ~= "Instance" then
            return nil
        end

        current = current:FindFirstChild(segments[i])

        if not current then
            return nil
        end
    end

    if typeof(current) ~= "Instance" then
        return nil
    end

    return current
end

--==================================================
-- MODEL PART COLLECTION
--==================================================

local function getParts(inst)
    local parts = {}

    if inst:IsA("BasePart") then
        table.insert(parts, inst)

    else
        for _, descendant in ipairs(inst:GetDescendants()) do
            if descendant:IsA("BasePart") then
                table.insert(parts, descendant)
            end
        end
    end

    return parts
end

--==================================================
-- WORLD BOUNDING BOX
--==================================================

local function getBounds(parts)
    local minX, minY, minZ = math.huge, math.huge, math.huge
    local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge

    for _, part in ipairs(parts) do
        local half = part.Size / 2

        for x = -1, 1, 2 do
            for y = -1, 1, 2 do
                for z = -1, 1, 2 do
                    local cornerPosition = part.CFrame:PointToWorldSpace(
                        Vector3.new(
                            half.X * x,
                            half.Y * y,
                            half.Z * z
                        )
                    )

                    minX = math.min(minX, cornerPosition.X)
                    minY = math.min(minY, cornerPosition.Y)
                    minZ = math.min(minZ, cornerPosition.Z)

                    maxX = math.max(maxX, cornerPosition.X)
                    maxY = math.max(maxY, cornerPosition.Y)
                    maxZ = math.max(maxZ, cornerPosition.Z)
                end
            end
        end
    end

    if minX == math.huge then
        return nil
    end

    local center = Vector3.new(
        (minX + maxX) / 2,
        (minY + maxY) / 2,
        (minZ + maxZ) / 2
    )

    local size = Vector3.new(
        maxX - minX,
        maxY - minY,
        maxZ - minZ
    )

    return center, size, minY
end

--==================================================
-- BRING OBJECT LOGIC
--==================================================

local function bringInstanceToPlayer(inst)
    if not inst or not inst.Parent then
        return false, "Object no longer exists"
    end

    local character = player.Character

    if not character then
        return false, "Character not found"
    end

    local hrp = character:FindFirstChild("HumanoidRootPart")

    if not hrp then
        return false, "HumanoidRootPart not found"
    end

    local parts = getParts(inst)

    if #parts == 0 then
        return false, "Object contains no BaseParts"
    end

    local center, size, bottomY = getBounds(parts)

    if not center then
        return false, "Could not calculate model bounds"
    end

    local targetPosition =
        hrp.Position + hrp.CFrame.LookVector * distance

    local newX = targetPosition.X
    local newZ = targetPosition.Z
    local newY

    if autoFloor then
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {
            character,
            inst
        }
        params.IgnoreWater = true

        local rayOrigin = Vector3.new(
            newX,
            targetPosition.Y + 5000,
            newZ
        )

        local rayDirection = Vector3.new(0, -10000, 0)

        local result = workspace:Raycast(
            rayOrigin,
            rayDirection,
            params
        )

        if not result then
            return false, "No floor found below placement location"
        end

        newY = result.Position.Y + (center.Y - bottomY) + heightOffset

    else
        newY = targetPosition.Y + heightOffset
            + (center.Y - bottomY)
    end

    local delta = Vector3.new(
        newX - center.X,
        newY - center.Y,
        newZ - center.Z
    )

    -- Save previous positions for Undo
    local previousPositions = {}

    for _, part in ipairs(parts) do
        table.insert(previousPositions, {
            Part = part,
            CFrame = part.CFrame
        })
    end

    -- Move all parts while preserving their rotations
    local success, err = pcall(function()
        for _, data in ipairs(previousPositions) do
            if data.Part.Parent then
                data.Part.CFrame = data.CFrame + delta
            else
                error("A model part was removed")
            end
        end
    end)

    if not success then
        -- Attempt to restore if movement partially failed
        for _, data in ipairs(previousPositions) do
            if data.Part.Parent then
                pcall(function()
                    data.Part.CFrame = data.CFrame
                end)
            end
        end

        return false, tostring(err)
    end

    lastBring = previousPositions

    return true, "Object brought successfully"
end

--==================================================
-- UNDO SYSTEM
--==================================================

local function undoBring()
    if not lastBring then
        return false, "Nothing to undo"
    end

    local success, err = pcall(function()
        for _, data in ipairs(lastBring) do
            if data.Part.Parent then
                data.Part.CFrame = data.CFrame
            end
        end
    end)

    if not success then
        return false, tostring(err)
    end

    lastBring = nil

    return true, "Previous position restored"
end

--==================================================
-- BUTTON CONNECTIONS
--==================================================

bringButton.MouseButton1Click:Connect(function()
    local path = trim(pathBox.Text)

    if path == "" then
        status.Text = "Status: Enter a path first"
        notify("Bring Failed", "Please enter an object path", false)
        return
    end

    status.Text = "Status: Bringing..."

    local target = getObjectFromPath(path)

    if not target then
        status.Text = "Status: Object not found"
        notify("Bring Failed", "Could not find the specified object", false)
        return
    end

    local success, message = bringInstanceToPlayer(target)

    if success then
        status.Text = "Status: Successfully brought!"
        notify("Success!", target.Name .. " was brought", true)
    else
        status.Text = "Status: Failed"
        notify("Bring Failed", message, false)
    end
end)

undoButton.MouseButton1Click:Connect(function()
    local success, message = undoBring()

    if success then
        status.Text = "Status: Undo successful"
        notify("Undo Successful", message, true)
    else
        status.Text = "Status: Nothing to undo"
        notify("Undo Failed", message, false)
    end
end)

--==================================================
-- GUI TOGGLE BUTTON
--==================================================

local toggleButton = button(
    gui,
    "MODEL BRINGER",
    UDim2.fromOffset(125, 34),
    UDim2.fromOffset(10, 10)
)

toggleButton.BackgroundColor3 = COLORS.Panel
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 11
toggleButton.Name = "ToggleButton"

outline(toggleButton)

toggleButton.MouseButton1Click:Connect(function()
    main.Visible = not main.Visible

    if not main.Visible then
        settings.Visible = false
    end
end)

notify("Model Bringer V2", "Ready to bring objects!", true)
