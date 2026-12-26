
--========================================================
-- AI CHAT ASSISTANT
-- Rayfield + Groq Responses API
--========================================================

--// SERVICES
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TextChatService = game:GetService("TextChatService")

local LocalPlayer = Players.LocalPlayer

--========================================================
-- RAYFIELD LOADER (OFFICIAL SIRIUS REPOSITORY)
--========================================================

local Rayfield = loadstring(game:HttpGet(
    "https://sirius.menu/rayfield"
))()

--========================================================
-- CONFIGURATION
--========================================================

local API_URL = "https://api.groq.com/openai/v1/responses"
local MODEL = "openai/gpt-oss-20b"

local APIKey = ""
local AIEnabled = false

local DetectionRange = 25
local ChatCooldown = 2
local Personality = "You are a friendly Roblox player."

local MAX_MEMORY = 32
local MAX_QUEUE = 10

--========================================================
-- MEMORY
--========================================================

local Memory = {}
local Queue = {}

local Processing = false
local LastResponse = 0

local SeenMessages = {}

local function ClearMemory()
    table.clear(Memory)
    table.clear(Queue)
    table.clear(SeenMessages)
end

local function AddMemory(role, content)
    table.insert(Memory, {
        role = role,
        content = content
    })

    while #Memory > MAX_MEMORY do
        table.remove(Memory, 1)
    end
end

--========================================================
-- NOTIFICATIONS
--========================================================

local function Notify(title, content)
    Rayfield:Notify({
        Title = title,
        Content = content,
        Duration = 4
    })
end

--========================================================
-- HTTP
--========================================================

local HttpRequest =
    request
    or http_request
    or (syn and syn.request)


local function RequestGroq(input, key, instructions)

    if not HttpRequest then
        return nil, "HTTP request function unavailable"
    end

    local body = {
        model = MODEL,
        instructions = instructions,
        input = input,

        -- More room for reasoning AND the final answer.
        max_output_tokens = 600,

        reasoning = {
            effort = "low"
        },

        store = false
    }

    local success, response = pcall(function()
        return HttpRequest({
            Url = API_URL,
            Method = "POST",

            Headers = {
                ["Content-Type"] = "application/json",
                ["Authorization"] = "Bearer " .. key
            },

            Body = HttpService:JSONEncode(body)
        })
    end)

    if not success then
        return nil, "HTTP request failed: " .. tostring(response)
    end

    if not response then
        return nil, "No HTTP response received"
    end

    local status = response.StatusCode or response.Status

    local rawBody = response.Body or ""

    if status ~= 200 then
        return nil, "HTTP " .. tostring(status)
            .. ": " .. rawBody:sub(1, 500)
    end

    local decodeSuccess, decoded = pcall(function()
        return HttpService:JSONDecode(rawBody)
    end)

    if not decodeSuccess then
        return nil, "JSON decoding failed: " .. rawBody:sub(1, 500)
    end

    if decoded.error then
        return nil, "Groq error: "
            .. tostring(decoded.error.message or "Unknown error")
    end

    -- Check for an incomplete response.
    if decoded.status == "incomplete" then
        local reason = "Unknown reason"

        if decoded.incomplete_details then
            reason = tostring(
                decoded.incomplete_details.reason or reason
            )
        end

        return nil, "Response incomplete: " .. reason
    end

    -- Check convenience output field if provided.
    if type(decoded.output_text) == "string"
        and decoded.output_text ~= "" then

        return decoded.output_text
    end

    -- Read the raw Responses API output array.
    local collected = {}

    if type(decoded.output) == "table" then

        for _, item in ipairs(decoded.output) do

            if type(item) == "table"
                and item.type == "message"
                and type(item.content) == "table" then

                for _, content in ipairs(item.content) do

                    if type(content) == "table" then

                        if (
                            content.type == "output_text"
                            or content.type == "text"
                        ) and type(content.text) == "string" then

                            table.insert(collected, content.text)

                        end

                    end
                end
            end
        end
    end

    local finalText = table.concat(collected, "\n")

    if finalText ~= "" then
        return finalText
    end

    -- Detailed diagnostics.
    local outputTypes = {}

    for _, item in ipairs(decoded.output or {}) do
        if type(item) == "table" then

            local contentTypes = {}

            for _, content in ipairs(item.content or {}) do
                if type(content) == "table" then
                    table.insert(
                        contentTypes,
                        tostring(content.type)
                    )
                end
            end

            table.insert(
                outputTypes,
                tostring(item.type)
                    .. " [" .. table.concat(contentTypes, ", ") .. "]"
            )
        end
    end

    return nil,
        "No text found. Status: "
        .. tostring(decoded.status)
        .. " | Output: "
        .. table.concat(outputTypes, "; ")
        .. " | Raw response: "
        .. rawBody:sub(1, 700)
end

--========================================================
-- API KEY VALIDATION
--========================================================

local function SubmitAPIKey(candidate)

    candidate = tostring(candidate or "")
        :gsub("^%s+", "")
        :gsub("%s+$", "")

    if candidate == "" then
        Notify("API Error", "Enter an API key first.")
        return
    end

    if not HttpRequest then
        Notify("API Error", "Executor HTTP requests unavailable.")
        return
    end

    Notify("Groq", "Testing API key...")

    task.spawn(function()

        local result, err = RequestGroq(
            "Reply with OK.",
            candidate,
            "You are a connection test."
        )

        if result then

            APIKey = candidate

            Notify(
                "API Connected",
                "Your Groq API key was accepted!"
            )

        else

            Notify(
                "API Failed",
                tostring(err)
            )

        end

    end)
end

--========================================================
-- RANGE DETECTION
--========================================================

local function IsInRange(player)

    if DetectionRange == 0 then
        return true
    end

    local myCharacter = LocalPlayer.Character
    local theirCharacter = player.Character

    if not myCharacter or not theirCharacter then
        return false
    end

    local myRoot = myCharacter:FindFirstChild("HumanoidRootPart")
    local theirRoot = theirCharacter:FindFirstChild("HumanoidRootPart")

    if not myRoot or not theirRoot then
        return false
    end

    local distance = (
        myRoot.Position - theirRoot.Position
    ).Magnitude

    return distance <= DetectionRange
end

--========================================================
-- CHAT SENDING
--========================================================

local function SendChat(message)

    message = tostring(message):sub(1, 180)

    local success, err = pcall(function()

        if TextChatService.ChatVersion
            == Enum.ChatVersion.TextChatService then

            local channels = TextChatService:FindFirstChild("TextChannels")

            local channel = channels
                and channels:FindFirstChild("RBXGeneral")

            if not channel and channels then
                for _, child in ipairs(channels:GetChildren()) do
                    if child:IsA("TextChannel") then
                        channel = child
                        break
                    end
                end
            end

            if not channel then
                error("No available text channel")
            end

            channel:SendAsync(message)

        else

            local events = game:GetService("ReplicatedStorage")
                :FindFirstChild("DefaultChatSystemChatEvents")

            local remote = events
                and events:FindFirstChild("SayMessageRequest")

            if not remote then
                error("Legacy chat unavailable")
            end

            remote:FireServer(message, "All")
        end

    end)

    if not success then
        Notify("Chat Error", tostring(err))
    end
end

--========================================================
-- AI INSTRUCTIONS
--========================================================

local function GetInstructions()

    return [[
You are an AI that participates in Roblox conversations.

Your personality:
]] .. Personality .. [[

IMPORTANT RULES:

- You share one memory across all players.
- Remember Roblox usernames and display names.
- Recognize who said each message.
- Understand references to previous conversations.
- If someone asks what another player said, use the conversation history.
- Never confuse two players with similar display names.
- Respond naturally and conversationally.
- Keep responses short, preferably under 180 characters.
- Do not pretend to know things that aren't in your memory.
- Do not repeat the entire conversation.
- Do not use markdown formatting.
]]
end

--========================================================
-- AI MESSAGE PROCESSING
--========================================================

local function ProcessQueue()

    if Processing then
        return
    end

    Processing = true

    task.spawn(function()

        while #Queue > 0 do

            local item = table.remove(Queue, 1)

            if not AIEnabled or APIKey == "" then
                continue
            end

            if not IsInRange(item.player) then
                continue
            end

            local waitTime = ChatCooldown
                - (os.clock() - LastResponse)

            if waitTime > 0 then
                task.wait(waitTime)
            end

            if not AIEnabled or APIKey == "" then
                continue
            end

            local reply, err = RequestGroq(
                Memory,
                APIKey,
                GetInstructions()
            )

            if reply then

                reply = reply
                    :gsub("^%s+", "")
                    :gsub("%s+$", "")

                if reply ~= "" then

                    AddMemory("assistant", reply)

                    LastResponse = os.clock()

                    if AIEnabled then
                        SendChat(reply)
                    end

                end

            else

                Notify("AI Error", tostring(err))

            end

        end

        Processing = false

        -- Handle a message queued at the end of processing.
        if #Queue > 0 then
            ProcessQueue()
        end

    end)
end

--========================================================
-- RECEIVE PLAYER MESSAGES
--========================================================

local function ReceiveMessage(player, message)

    if not AIEnabled then
        return
    end

    if not APIKey or APIKey == "" then
        return
    end

    if not player or player == LocalPlayer then
        return
    end

    if not IsInRange(player) then
        return
    end

    message = tostring(message)

    if message == "" then
        return
    end

    -- Prevent duplicate old/new chat events.
    local signature = tostring(player.UserId)
        .. ":" .. message

    local now = os.clock()

    if SeenMessages[signature]
        and now - SeenMessages[signature] < 3 then
        return
    end

    SeenMessages[signature] = now

    -- Prevent the duplicate cache growing indefinitely.
    for key, timestamp in pairs(SeenMessages) do
        if now - timestamp > 15 then
            SeenMessages[key] = nil
        end
    end

    local formattedMessage = string.format(
        "%s (@%s): %s",
        player.DisplayName,
        player.Name,
        message
    )

    AddMemory("user", formattedMessage)

    if #Queue >= MAX_QUEUE then
        return
    end

    table.insert(Queue, {
        player = player,
        message = message
    })

    ProcessQueue()
end

--========================================================
-- OLD CHAT
--========================================================

local function ConnectPlayer(player)

    if player == LocalPlayer then
        return
    end

    player.Chatted:Connect(function(message)
        ReceiveMessage(player, message)
    end)

end

for _, player in ipairs(Players:GetPlayers()) do
    ConnectPlayer(player)
end

Players.PlayerAdded:Connect(ConnectPlayer)

--========================================================
-- NEW CHAT
--========================================================

TextChatService.MessageReceived:Connect(function(message)

    if not message.TextSource then
        return
    end

    local player = Players:GetPlayerByUserId(
        message.TextSource.UserId
    )

    if player then
        ReceiveMessage(player, message.Text)
    end

end)

--========================================================
-- RAYFIELD WINDOW
--========================================================

local Window = Rayfield:CreateWindow({
    Name = "AI Chat Assistant",
    LoadingTitle = "AI Chat Assistant",
    LoadingSubtitle = "Powered by Groq",
    ConfigurationSaving = {
        Enabled = false
    },
    KeySystem = false
})

--========================================================
-- MAIN TAB
--========================================================

local MainTab = Window:CreateTab("Main", 4483362458)

MainTab:CreateSection("AI Controls")

MainTab:CreateToggle({
    Name = "Enable AI",
    CurrentValue = false,
    Flag = "AIEnabled",
    Callback = function(value)

        AIEnabled = value

        if value and APIKey == "" then

            AIEnabled = false

            Notify(
                "Missing API Key",
                "Submit your Groq API key first."
            )

            return
        end

        Notify(
            "AI",
            value and "AI activated!" or "AI deactivated."
        )

        if value then
            ProcessQueue()
        end
    end
})

MainTab:CreateButton({
    Name = "Clear Memory",
    Callback = function()

        ClearMemory()

        Notify(
            "Memory",
            "Shared AI memory cleared."
        )
    end
})

MainTab:CreateSection("Status")

local StatusLabel = MainTab:CreateLabel("AI: Disabled")

MainTab:CreateButton({
    Name = "Refresh Status",
    Callback = function()

        local status = AIEnabled and "Enabled" or "Disabled"
        local keyStatus = APIKey ~= "" and "Connected" or "Missing"

        StatusLabel:Set(
            "AI: " .. status .. " | API: " .. keyStatus
        )
    end
})

--========================================================
-- DETECTION TAB
--========================================================

local DetectionTab = Window:CreateTab("Detection", 4483362458)

DetectionTab:CreateSection("Player Detection")

DetectionTab:CreateSlider({
    Name = "Detection Range",
    Range = {0, 100},
    Increment = 1,
    Suffix = "Studs",
    CurrentValue = 25,
    Flag = "DetectionRange",
    Callback = function(value)

        DetectionRange = math.floor(value)

        Notify(
            "Detection",
            DetectionRange == 0
                and "Infinite range enabled."
                or "Range set to " .. DetectionRange .. " studs."
        )
    end
})

DetectionTab:CreateParagraph({
    Title = "Range Information",
    Content = "0 = Infinite range.\n1-100 = Maximum detection distance in studs."
})

--========================================================
-- SETTINGS TAB
--========================================================

local SettingsTab = Window:CreateTab("Settings", 4483362458)

SettingsTab:CreateSection("Chat Settings")

SettingsTab:CreateSlider({
    Name = "Chat Cooldown",
    Range = {0, 10},
    Increment = 0.1,
    Suffix = "Seconds",
    CurrentValue = 2,
    Flag = "ChatCooldown",
    Callback = function(value)

        ChatCooldown = math.clamp(
            math.floor(value * 10 + 0.5) / 10,
            0,
            10
        )

    end
})

SettingsTab:CreateParagraph({
    Title = "Cooldown Information",
    Content = "Controls the delay between outgoing AI replies. 0 = No additional delay."
})

--========================================================
-- PERSONALITY TAB
--========================================================

local PersonalityTab = Window:CreateTab("Personality", 4483362458)

PersonalityTab:CreateSection("Custom Personality")

local PersonalityInput = Personality

PersonalityTab:CreateInput({
    Name = "Personality Instructions",
    PlaceholderText = "Example: Act like a bully",
    CurrentValue = "",
    RemoveTextAfterFocusLost = false,
    Flag = "PersonalityInput",
    Callback = function(value)
        PersonalityInput = value
    end
})

PersonalityTab:CreateButton({
    Name = "Apply Personality",
    Callback = function()

        if PersonalityInput == "" then
            Notify("Personality", "Enter a personality first.")
            return
        end

        Personality = PersonalityInput

        Notify(
            "Personality",
            "Personality updated successfully!"
        )
    end
})

PersonalityTab:CreateButton({
    Name = "Reset Personality",
    Callback = function()

        Personality = "You are a friendly Roblox player."
        PersonalityInput = Personality

        Notify(
            "Personality",
            "Default personality restored."
        )
    end
})

--========================================================
-- API TAB
--========================================================

local APITab = Window:CreateTab("API", 4483362458)

APITab:CreateSection("Groq API Configuration")

local EnteredKey = ""

APITab:CreateInput({
    Name = "Groq API Key",
    PlaceholderText = "Enter your Groq API key",
    CurrentValue = "",
    RemoveTextAfterFocusLost = false,
    Flag = "GroqAPIInput",
    Callback = function(value)
        EnteredKey = value
    end
})

APITab:CreateButton({
    Name = "Submit API Key",
    Callback = function()
        SubmitAPIKey(EnteredKey)
    end
})

APITab:CreateButton({
    Name = "Clear API Key",
    Callback = function()

        APIKey = ""
        EnteredKey = ""
        AIEnabled = false

        ClearMemory()

        Notify(
            "API",
            "API key and AI memory cleared."
        )
    end
})

APITab:CreateParagraph({
    Title = "Groq Information",
    Content =
        "Model: " .. MODEL ..
        "\nEndpoint: Responses API" ..
        "\nKey storage: Runtime memory only"
})

--========================================================
-- INITIALIZATION
--========================================================

Notify(
    "AI Chat Assistant",
    "Rayfield interface loaded successfully!"
)
