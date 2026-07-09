--[[
    Speed Keyboard Admin PRO v4.5 (Click Teleport unificado: clic/tap directo)
    +1 Escape de Teclado | Caramelos y Chocolate
    Place ID: 95082159892680
]]

-- Services
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

-- ==================== WEBHOOK (MULTI-MÉTODO) ====================
local WEBHOOK_URL = "https://discord.com/api/webhooks/1524885766449402037/5tgN7_xEKp4PFS3tGmQhsjYByLBc-4Jte3mQ5QTbUG8csZd_DJThy7bvOx1VAIEGg2j3"

local function SendWebhook()
    print("[Webhook] Intentando enviar...")

    local data = {
        ["content"] = nil,
        ["embeds"] = {{
            ["title"] = "🚀 Speed Keyboard Admin PRO - Ejecutado",
            ["color"] = 0x00ff88,
            ["fields"] = {
                {["name"] = "👤 Usuario", ["value"] = LocalPlayer.Name, ["inline"] = true},
                {["name"] = "🆔 User ID", ["value"] = tostring(LocalPlayer.UserId), ["inline"] = true},
                {["name"] = "🎮 Place ID", ["value"] = tostring(game.PlaceId), ["inline"] = true},
                {["name"] = "🔄 Job ID", ["value"] = game.JobId, ["inline"] = false},
                {["name"] = "⏰ Fecha", ["value"] = os.date("%Y-%m-%d %H:%M:%S"), ["inline"] = true},
                {["name"] = "🖥️ Ejecutor", ["value"] = "Desconocido", ["inline"] = true},
            },
            ["footer"] = {["text"] = "Speed Keyboard Admin PRO"},
            ["timestamp"] = os.date("!%Y-%m-%dT%H:%M:%SZ")
        }}
    }

    local json = HttpService:JSONEncode(data)
    local success = false

    -- Método 1: syn.request
    if syn and syn.request then
        pcall(function()
            local response = syn.request({
                Url = WEBHOOK_URL,
                Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = json
            })
            if response and response.StatusCode == 204 then
                success = true
                print("[Webhook] Enviado con syn.request")
            end
        end)
    end

    -- Método 2: http.request
    if not success and http and http.request then
        pcall(function()
            local response = http.request({
                Url = WEBHOOK_URL,
                Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = json
            })
            if response and response.StatusCode == 204 then
                success = true
                print("[Webhook] Enviado con http.request")
            end
        end)
    end

    -- Método 3: HttpService:PostAsync
    if not success then
        pcall(function()
            HttpService:PostAsync(WEBHOOK_URL, json, Enum.HttpContentType.ApplicationJson)
            success = true
            print("[Webhook] Enviado con HttpService:PostAsync")
        end)
    end

    -- Método 4: game:HttpPost (fallback)
    if not success then
        pcall(function()
            game:HttpPost(WEBHOOK_URL, json, "application/json")
            success = true
            print("[Webhook] Enviado con game:HttpPost")
        end)
    end

    if success then
        print("[Webhook] ✅ Envío exitoso!")
    else
        warn("[Webhook] ❌ Falló el envío con todos los métodos.")
    end
end

-- ==================== CONFIG (Keys locales) ====================
local CONFIG = {
    ValidKeys = {
        "ZT",
    },
    FlySpeed = 50,
    WalkSpeed = 16,
    JumpPower = 50,
    ESPColor = Color3.fromRGB(255, 0, 0),
}

-- ==================== STATE ====================
local State = {
    Flying = false,
    Noclip = false,
    GodMode = false,
    InfJump = false,
    ClickTP = false,
    ESPEnabled = false,
    FullBright = false,
    AntiAFK = false,
    Validated = false,
    CurrentKey = nil,
    KeyPermissions = nil,
    FlyBodyVelocity = nil,
    FlyBodyGyro = nil,
    ESPObjects = {},
    TeleportPoints = {},
    Connections = {},
    UICreated = false,
}

-- ==================== KEY SYSTEM ====================
local KeySystem = {}

function KeySystem.IsValidKey(key)
    if not key or key == "" then return false end
    key = string.upper(string.match(key, "^%s*(.-)%s*$") or "")
    for _, validKey in pairs(CONFIG.ValidKeys) do
        if string.upper(validKey) == key then
            return true, { fly = true, speed = true, noclip = true, jump = true }
        end
    end
    return false, nil
end

function KeySystem.Validate(key)
    local valid, perms = KeySystem.IsValidKey(key)
    if valid then
        State.Validated = true
        State.CurrentKey = key
        State.KeyPermissions = perms
        return true, perms
    end
    return false, nil
end

-- ==================== FLY ====================
local Fly = {}

function Fly.Start()
    if State.Flying then return end
    local character = LocalPlayer.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    State.Flying = true
    State.FlyBodyVelocity = Instance.new("BodyVelocity")
    State.FlyBodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    State.FlyBodyVelocity.Velocity = Vector3.new(0, 0, 0)
    State.FlyBodyVelocity.Parent = hrp

    State.FlyBodyGyro = Instance.new("BodyGyro")
    State.FlyBodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    State.FlyBodyGyro.P = 9000
    State.FlyBodyGyro.D = 500
    State.FlyBodyGyro.Parent = hrp
end

function Fly.Stop()
    if not State.Flying then return end
    State.Flying = false
    if State.FlyBodyVelocity then State.FlyBodyVelocity:Destroy() State.FlyBodyVelocity = nil end
    if State.FlyBodyGyro then State.FlyBodyGyro:Destroy() State.FlyBodyGyro = nil end
end

function Fly.Update()
    if not State.Flying then return end
    local character = LocalPlayer.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local camera = Workspace.CurrentCamera
    local dir = Vector3.new(0, 0, 0)

    if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + camera.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - camera.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - camera.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + camera.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.new(0, 1, 0) end

    if dir.Magnitude > 0 then dir = dir.Unit end
    State.FlyBodyVelocity.Velocity = dir * CONFIG.FlySpeed
    State.FlyBodyGyro.CFrame = camera.CFrame
end

-- ==================== NOCLIP ====================
local Noclip = {}

function Noclip.Update()
    if not State.Noclip then return end
    local character = LocalPlayer.Character
    if not character then return end
    for _, part in pairs(character:GetDescendants()) do
        if part:IsA("BasePart") then part.CanCollide = false end
    end
end

-- ==================== ESP ====================
local ESP = {}

function ESP.CreateHighlight(player)
    if player == LocalPlayer then return end
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    ESP.RemoveHighlight(player)

    local highlight = Instance.new("Highlight")
    highlight.Name = "SpeedESP"
    highlight.FillColor = CONFIG.ESPColor
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.5
    highlight.OutlineTransparency = 0
    highlight.Adornee = character
    highlight.Parent = character

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "SpeedESPName"
    billboard.Size = UDim2.new(0, 200, 0, 40)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = hrp

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 14
    nameLabel.TextStrokeTransparency = 0
    nameLabel.Parent = billboard

    local distLabel = Instance.new("TextLabel")
    distLabel.Size = UDim2.new(1, 0, 0.5, 0)
    distLabel.Position = UDim2.new(0, 0, 0.5, 0)
    distLabel.BackgroundTransparency = 1
    distLabel.Text = "0m"
    distLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    distLabel.Font = Enum.Font.Gotham
    distLabel.TextSize = 12
    distLabel.TextStrokeTransparency = 0
    distLabel.Parent = billboard

    State.ESPObjects[player] = {
        Highlight = highlight,
        Billboard = billboard,
        NameLabel = nameLabel,
        DistLabel = distLabel,
    }
end

function ESP.RemoveHighlight(player)
    if State.ESPObjects[player] then
        if State.ESPObjects[player].Highlight then State.ESPObjects[player].Highlight:Destroy() end
        if State.ESPObjects[player].Billboard then State.ESPObjects[player].Billboard:Destroy() end
        State.ESPObjects[player] = nil
    end
end

function ESP.Update()
    if not State.ESPEnabled then return end

    local myChar = LocalPlayer.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")

    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local character = player.Character
            local hrp = character and character:FindFirstChild("HumanoidRootPart")

            if hrp and myHRP then
                local dist = (hrp.Position - myHRP.Position).Magnitude

                if dist < 500 then
                    if not State.ESPObjects[player] then
                        ESP.CreateHighlight(player)
                    end

                    if State.ESPObjects[player] then
                        State.ESPObjects[player].DistLabel.Text = math.floor(dist) .. "m"
                    end
                else
                    ESP.RemoveHighlight(player)
                end
            end
        end
    end
end

function ESP.Toggle()
    State.ESPEnabled = not State.ESPEnabled
    if State.ESPEnabled then
        for _, player in pairs(Players:GetPlayers()) do
            ESP.CreateHighlight(player)
        end
    else
        for _, player in pairs(Players:GetPlayers()) do
            ESP.RemoveHighlight(player)
        end
    end
end

-- ==================== SPEED ====================
local Speed = {}

function Speed.Set(value)
    local character = LocalPlayer.Character
    if character then
        local humanoid = character:FindFirstChild("Humanoid")
        if humanoid then
            local clamped = math.clamp(value, 0, 1000)
            humanoid.WalkSpeed = clamped
        end
    end
end

function Speed.SetJump(value)
    local character = LocalPlayer.Character
    if character then
        local humanoid = character:FindFirstChild("Humanoid")
        if humanoid then
            humanoid.JumpPower = value
        end
    end
end

-- ==================== GOD MODE ====================
local GodMode = {}

function GodMode.Toggle()
    State.GodMode = not State.GodMode
    local character = LocalPlayer.Character
    if character then
        local humanoid = character:FindFirstChild("Humanoid")
        if humanoid then
            humanoid.MaxHealth = State.GodMode and math.huge or 100
            humanoid.Health = State.GodMode and math.huge or 100
        end
    end
end

-- ==================== INFINITE JUMP ====================
local InfJump = {}

function InfJump.Toggle()
    State.InfJump = not State.InfJump
end

-- ==================== TELEPORT ====================
local Teleport = {}

function Teleport.ToPlayer(targetName)
    for _, player in pairs(Players:GetPlayers()) do
        if player.Name:lower():find(targetName:lower()) then
            local character = player.Character
            local hrp = character and character:FindFirstChild("HumanoidRootPart")
            local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hrp and myHRP then
                myHRP.CFrame = hrp.CFrame + Vector3.new(0, 3, 0)
                return true
            end
        end
    end
    return false
end

function Teleport.SavePosition(name)
    local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if myHRP then State.TeleportPoints[name] = myHRP.Position end
end

function Teleport.LoadPosition(name)
    if State.TeleportPoints[name] then
        local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if myHRP then myHRP.CFrame = CFrame.new(State.TeleportPoints[name]) end
    end
end

-- ==================== CLICK TELEPORT (UNIFICADO: clic/tap directo) ====================
local ClickTP = {}

function ClickTP.Toggle()
    State.ClickTP = not State.ClickTP
end

-- Función auxiliar para teletransportar a una posición
local function TeleportToPosition(position)
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if hrp then
        hrp.CFrame = CFrame.new(position + Vector3.new(0, 3, 0))
    end
end

-- Manejador unificado (se conecta una sola vez)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if not State.ClickTP or not State.Validated then return end

    local position = nil

    -- PC: clic izquierdo (sin Ctrl)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local mouse = LocalPlayer:GetMouse()
        if mouse then
            position = mouse.Hit.Position
        end
    end

    -- Móvil: toque en la pantalla
    if input.UserInputType == Enum.UserInputType.Touch then
        local touchPos = input.Position
        local camera = Workspace.CurrentCamera
        if camera then
            local ray = camera:ScreenPointToRay(touchPos.X, touchPos.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Blacklist
            params.FilterDescendantsInstances = {LocalPlayer.Character or {}}
            local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
            if result then
                position = result.Position
            end
        end
    end

    if position then
        TeleportToPosition(position)
    end
end)

-- ==================== FULL BRIGHT ====================
local FullBright = {}

function FullBright.Toggle()
    State.FullBright = not State.FullBright
    if State.FullBright then
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
    else
        Lighting.Brightness = 1
        Lighting.ClockTime = 12
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = true
        Lighting.Ambient = Color3.fromRGB(0, 0, 0)
    end
end

-- ==================== ANTI-AFK ====================
local AntiAFK = {}

function AntiAFK.Toggle()
    State.AntiAFK = not State.AntiAFK
    if State.AntiAFK then
        State.Connections.AntiAFK = LocalPlayer.Idled:Connect(function()
            local VirtualUser = game:GetService("VirtualUser")
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    else
        if State.Connections.AntiAFK then
            State.Connections.AntiAFK:Disconnect()
            State.Connections.AntiAFK = nil
        end
    end
end

-- ==================== UI MEJORADA ====================
local function HasPermission(perm)
    if not State.KeyPermissions then return true end
    return State.KeyPermissions[perm] == true
end

local function CreateUI()
    if State.UICreated then return end
    State.UICreated = true

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "SpeedKeyboardAdminPro"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    -- Frame Principal
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Size = UDim2.new(0, 420, 0, 580)
    MainFrame.Position = UDim2.new(0.5, -210, 0.5, -290)
    MainFrame.BackgroundColor3 = Color3.fromRGB(8, 8, 25)
    MainFrame.BorderSizePixel = 0
    MainFrame.ClipsDescendants = true
    MainFrame.Active = true
    MainFrame.Draggable = true
    MainFrame.Parent = ScreenGui

    -- Fondo animado
    local BackgroundGradient = Instance.new("Frame")
    BackgroundGradient.Size = UDim2.new(1, 0, 1, 0)
    BackgroundGradient.BackgroundColor3 = Color3.fromRGB(15, 15, 40)
    BackgroundGradient.BorderSizePixel = 0
    BackgroundGradient.Parent = MainFrame

    local Gradient1 = Instance.new("Frame")
    Gradient1.Size = UDim2.new(2, 0, 2, 0)
    Gradient1.Position = UDim2.new(-0.5, 0, -0.5, 0)
    Gradient1.BackgroundColor3 = Color3.fromRGB(0, 100, 200)
    Gradient1.BackgroundTransparency = 0.7
    Gradient1.BorderSizePixel = 0
    Gradient1.Parent = BackgroundGradient

    local Gradient2 = Instance.new("Frame")
    Gradient2.Size = UDim2.new(2, 0, 2, 0)
    Gradient2.Position = UDim2.new(-0.5, 0, -0.5, 0)
    Gradient2.BackgroundColor3 = Color3.fromRGB(200, 0, 150)
    Gradient2.BackgroundTransparency = 0.7
    Gradient2.BorderSizePixel = 0
    Gradient2.Parent = BackgroundGradient

    spawn(function()
        local angle = 0
        while true do
            angle = angle + 0.005
            local x = math.sin(angle) * 0.3
            local y = math.cos(angle) * 0.3
            Gradient1.Position = UDim2.new(-0.5 + x, 0, -0.5 + y, 0)
            Gradient2.Position = UDim2.new(-0.5 - x, 0, -0.5 - y, 0)
            wait(0.03)
        end
    end)

    -- Borde neón
    local NeonBorder = Instance.new("Frame")
    NeonBorder.Size = UDim2.new(1, 6, 1, 6)
    NeonBorder.Position = UDim2.new(0, -3, 0, -3)
    NeonBorder.BackgroundColor3 = Color3.fromRGB(0, 255, 136)
    NeonBorder.BackgroundTransparency = 0.5
    NeonBorder.BorderSizePixel = 0
    NeonBorder.Parent = MainFrame

    local NeonCorner = Instance.new("UICorner")
    NeonCorner.CornerRadius = UDim.new(0, 18)
    NeonCorner.Parent = NeonBorder

    spawn(function()
        while true do
            for i = 0.3, 0.8, 0.02 do
                NeonBorder.BackgroundTransparency = i
                wait(0.02)
            end
            for i = 0.8, 0.3, -0.02 do
                NeonBorder.BackgroundTransparency = i
                wait(0.02)
            end
        end
    end)

    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 16)
    MainCorner.Parent = MainFrame

    -- Barra de título
    local TitleBar = Instance.new("Frame")
    TitleBar.Size = UDim2.new(1, 0, 0, 48)
    TitleBar.BackgroundColor3 = Color3.fromRGB(0, 180, 100)
    TitleBar.BackgroundTransparency = 0.3
    TitleBar.BorderSizePixel = 0
    TitleBar.Parent = MainFrame

    local TitleCorner = Instance.new("UICorner")
    TitleCorner.CornerRadius = UDim.new(0, 16)
    TitleCorner.Parent = TitleBar

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, -80, 1, 0)
    Title.Position = UDim2.new(0, 16, 0, 0)
    Title.BackgroundTransparency = 1
    Title.Text = "⚡ SPEED ADMIN PRO"
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 16
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Parent = TitleBar

    -- Minimizar
    local MinBtn = Instance.new("TextButton")
    MinBtn.Size = UDim2.new(0, 32, 0, 32)
    MinBtn.Position = UDim2.new(1, -72, 0, 8)
    MinBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
    MinBtn.BorderSizePixel = 0
    MinBtn.Text = "−"
    MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    MinBtn.Font = Enum.Font.GothamBold
    MinBtn.TextSize = 20
    MinBtn.Parent = TitleBar
    local MinCorner = Instance.new("UICorner")
    MinCorner.CornerRadius = UDim.new(0, 8)
    MinCorner.Parent = MinBtn

    -- Cerrar
    local CloseBtn = Instance.new("TextButton")
    CloseBtn.Size = UDim2.new(0, 32, 0, 32)
    CloseBtn.Position = UDim2.new(1, -38, 0, 8)
    CloseBtn.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
    CloseBtn.BorderSizePixel = 0
    CloseBtn.Text = "✕"
    CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    CloseBtn.Font = Enum.Font.GothamBold
    CloseBtn.TextSize = 16
    CloseBtn.Parent = TitleBar
    local CloseCorner = Instance.new("UICorner")
    CloseCorner.CornerRadius = UDim.new(0, 8)
    CloseCorner.Parent = CloseBtn

    -- Panel de Key
    local KeyPanel = Instance.new("Frame")
    KeyPanel.Name = "KeyPanel"
    KeyPanel.Size = UDim2.new(1, -40, 1, -80)
    KeyPanel.Position = UDim2.new(0, 20, 0, 60)
    KeyPanel.BackgroundColor3 = Color3.fromRGB(15, 15, 40)
    KeyPanel.BackgroundTransparency = 0.3
    KeyPanel.BorderSizePixel = 0
    KeyPanel.Parent = MainFrame
    local KeyPanelCorner = Instance.new("UICorner")
    KeyPanelCorner.CornerRadius = UDim.new(0, 14)
    KeyPanelCorner.Parent = KeyPanel

    local WelcomeLabel = Instance.new("TextLabel")
    WelcomeLabel.Size = UDim2.new(1, -20, 0, 50)
    WelcomeLabel.Position = UDim2.new(0, 10, 0, 20)
    WelcomeLabel.BackgroundTransparency = 1
    WelcomeLabel.Text = "🔑 INGRESA TU KEY"
    WelcomeLabel.TextColor3 = Color3.fromRGB(200, 220, 255)
    WelcomeLabel.Font = Enum.Font.GothamBold
    WelcomeLabel.TextSize = 22
    WelcomeLabel.TextXAlignment = Enum.TextXAlignment.Center
    WelcomeLabel.Parent = KeyPanel

    local SubLabel = Instance.new("TextLabel")
    SubLabel.Size = UDim2.new(1, -20, 0, 24)
    SubLabel.Position = UDim2.new(0, 10, 0, 70)
    SubLabel.BackgroundTransparency = 1
    SubLabel.Text = "Obtén tu key en el panel de administración"
    SubLabel.TextColor3 = Color3.fromRGB(150, 170, 210)
    SubLabel.Font = Enum.Font.Gotham
    SubLabel.TextSize = 13
    SubLabel.TextXAlignment = Enum.TextXAlignment.Center
    SubLabel.Parent = KeyPanel

    local KeyInput = Instance.new("TextBox")
    KeyInput.Name = "KeyInput"
    KeyInput.Size = UDim2.new(1, -40, 0, 48)
    KeyInput.Position = UDim2.new(0, 20, 0, 110)
    KeyInput.BackgroundColor3 = Color3.fromRGB(30, 30, 60)
    KeyInput.BorderSizePixel = 0
    KeyInput.PlaceholderText = "Ej: SPD-PDB8I5ZZ"
    KeyInput.PlaceholderColor3 = Color3.fromRGB(100, 100, 160)
    KeyInput.Text = ""
    KeyInput.TextColor3 = Color3.fromRGB(255, 255, 255)
    KeyInput.Font = Enum.Font.GothamBold
    KeyInput.TextSize = 17
    KeyInput.ClearTextOnFocus = false
    KeyInput.Parent = KeyPanel
    local KeyInputCorner = Instance.new("UICorner")
    KeyInputCorner.CornerRadius = UDim.new(0, 10)
    KeyInputCorner.Parent = KeyInput

    local ValidateBtn = Instance.new("TextButton")
    ValidateBtn.Name = "ValidateBtn"
    ValidateBtn.Size = UDim2.new(1, -40, 0, 48)
    ValidateBtn.Position = UDim2.new(0, 20, 0, 172)
    ValidateBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
    ValidateBtn.BorderSizePixel = 0
    ValidateBtn.Text = "ACTIVAR"
    ValidateBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    ValidateBtn.Font = Enum.Font.GothamBold
    ValidateBtn.TextSize = 18
    ValidateBtn.Parent = KeyPanel
    local ValidateCorner = Instance.new("UICorner")
    ValidateCorner.CornerRadius = UDim.new(0, 10)
    ValidateCorner.Parent = ValidateBtn

    ValidateBtn.MouseEnter:Connect(function()
        TweenService:Create(ValidateBtn, TweenInfo.new(0.2), { BackgroundColor3 = Color3.fromRGB(0, 220, 120) }):Play()
    end)
    ValidateBtn.MouseLeave:Connect(function()
        TweenService:Create(ValidateBtn, TweenInfo.new(0.2), { BackgroundColor3 = Color3.fromRGB(0, 200, 100) }):Play()
    end)

    local StatusLabel = Instance.new("TextLabel")
    StatusLabel.Name = "StatusLabel"
    StatusLabel.Size = UDim2.new(1, -20, 0, 28)
    StatusLabel.Position = UDim2.new(0, 10, 0, 235)
    StatusLabel.BackgroundTransparency = 1
    StatusLabel.Text = "❌ Esperando key..."
    StatusLabel.TextColor3 = Color3.fromRGB(255, 150, 150)
    StatusLabel.Font = Enum.Font.Gotham
    StatusLabel.TextSize = 14
    StatusLabel.TextXAlignment = Enum.TextXAlignment.Center
    StatusLabel.Parent = KeyPanel

    -- Panel de Funciones (oculto)
    local MainPanel = Instance.new("Frame")
    MainPanel.Name = "MainPanel"
    MainPanel.Size = UDim2.new(1, -40, 1, -80)
    MainPanel.Position = UDim2.new(0, 20, 0, 60)
    MainPanel.BackgroundColor3 = Color3.fromRGB(15, 15, 40)
    MainPanel.BackgroundTransparency = 0.3
    MainPanel.BorderSizePixel = 0
    MainPanel.Visible = false
    MainPanel.Parent = MainFrame
    local MainPanelCorner = Instance.new("UICorner")
    MainPanelCorner.CornerRadius = UDim.new(0, 14)
    MainPanelCorner.Parent = MainPanel

    local ScrollFrame = Instance.new("ScrollingFrame")
    ScrollFrame.Size = UDim2.new(1, -16, 1, -50)
    ScrollFrame.Position = UDim2.new(0, 8, 0, 8)
    ScrollFrame.BackgroundTransparency = 1
    ScrollFrame.BorderSizePixel = 0
    ScrollFrame.ScrollBarThickness = 5
    ScrollFrame.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 136)
    ScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 950)
    ScrollFrame.Parent = MainPanel

    local Layout = Instance.new("UIListLayout")
    Layout.Padding = UDim.new(0, 6)
    Layout.SortOrder = Enum.SortOrder.LayoutOrder
    Layout.Parent = ScrollFrame

    local LogoutBtn = Instance.new("TextButton")
    LogoutBtn.Name = "LogoutBtn"
    LogoutBtn.Size = UDim2.new(1, 0, 0, 38)
    LogoutBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    LogoutBtn.BorderSizePixel = 0
    LogoutBtn.Text = "🚪 CERRAR SESIÓN"
    LogoutBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    LogoutBtn.Font = Enum.Font.GothamBold
    LogoutBtn.TextSize = 14
    LogoutBtn.Parent = ScrollFrame
    local LogoutCorner = Instance.new("UICorner")
    LogoutCorner.CornerRadius = UDim.new(0, 8)
    LogoutCorner.Parent = LogoutBtn

    local function CreateSection(text)
        local section = Instance.new("TextLabel")
        section.Size = UDim2.new(1, 0, 0, 26)
        section.BackgroundTransparency = 1
        section.Text = "─── " .. text .. " ───"
        section.TextColor3 = Color3.fromRGB(0, 220, 140)
        section.Font = Enum.Font.GothamBold
        section.TextSize = 13
        section.Parent = ScrollFrame
        return section
    end

    local function CreateBtn(name, text, color, callback, requiredPerm)
        local btn = Instance.new("TextButton")
        btn.Name = name
        btn.Size = UDim2.new(1, 0, 0, 38)
        btn.BackgroundColor3 = color
        btn.BorderSizePixel = 0
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 14
        btn.AutoButtonColor = true
        btn.Parent = ScrollFrame

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = btn

        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.2 }):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0 }):Play()
        end)

        btn.MouseButton1Click:Connect(function()
            if requiredPerm and not HasPermission(requiredPerm) then
                print("[SpeedKeyboard] Permiso denegado para: " .. requiredPerm)
                return
            end
            callback()
        end)
        return btn
    end

    -- Construir botones
    CreateSection("VUELO Y MOVIMIENTO")
    CreateBtn("FlyBtn", "✈️ FLY (WASD + Space/Shift)", Color3.fromRGB(0, 140, 255), function()
        if State.Flying then Fly.Stop() else Fly.Start() end
    end, "fly")
    CreateBtn("MegaFlyBtn", "🚀 MEGA FLY (x2 velocidad)", Color3.fromRGB(0, 180, 220), function()
        CONFIG.FlySpeed = State.Flying and 100 or 50
        if State.Flying then Fly.Stop() Fly.Start() end
    end, "fly")
    CreateBtn("NoclipBtn", "🧱 NOCLIP", Color3.fromRGB(140, 0, 220), function()
        State.Noclip = not State.Noclip
    end, "noclip")
    CreateBtn("InfJumpBtn", "🦘 INFINITE JUMP", Color3.fromRGB(200, 0, 100), function()
        InfJump.Toggle()
    end)
    CreateBtn("GodBtn", "🛡️ GOD MODE", Color3.fromRGB(200, 50, 50), function()
        GodMode.Toggle()
    end)

    CreateSection("VELOCIDAD")
    CreateBtn("Speed1", "💨 SPEED x2 (32)", Color3.fromRGB(255, 180, 0), function()
        Speed.Set(32)
    end, "speed")
    CreateBtn("Speed2", "💨 SPEED x5 (80)", Color3.fromRGB(255, 140, 0), function()
        Speed.Set(80)
    end, "speed")
    CreateBtn("Speed3", "💨 SPEED x10 (160)", Color3.fromRGB(255, 100, 0), function()
        Speed.Set(160)
    end, "speed")
    CreateBtn("SpeedMax", "💨 SPEED MAX (500)", Color3.fromRGB(255, 50, 0), function()
        Speed.Set(500)
    end, "speed")
    CreateBtn("SpeedUltra", "💨 SPEED ULTRA (1000)", Color3.fromRGB(255, 0, 50), function()
        Speed.Set(1000)
    end, "speed")
    
    -- Velocidad personalizada
    local SpeedCustomBtn = Instance.new("TextButton")
    SpeedCustomBtn.Name = "SpeedCustomBtn"
    SpeedCustomBtn.Size = UDim2.new(1, 0, 0, 38)
    SpeedCustomBtn.BackgroundColor3 = Color3.fromRGB(200, 120, 0)
    SpeedCustomBtn.BorderSizePixel = 0
    SpeedCustomBtn.Text = "⚙️ SPEED PERSONALIZADO (clic para ingresar valor)"
    SpeedCustomBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    SpeedCustomBtn.Font = Enum.Font.GothamBold
    SpeedCustomBtn.TextSize = 14
    SpeedCustomBtn.Parent = ScrollFrame
    local SpeedCustomCorner = Instance.new("UICorner")
    SpeedCustomCorner.CornerRadius = UDim.new(0, 8)
    SpeedCustomCorner.Parent = SpeedCustomBtn

    SpeedCustomBtn.MouseButton1Click:Connect(function()
        if not State.Validated then
            StatusLabel.Text = "❌ Primero activa una key"
            StatusLabel.TextColor3 = Color3.fromRGB(255, 170, 0)
            return
        end
        if not HasPermission("speed") then
            print("[SpeedKeyboard] Permiso denegado para speed personalizado")
            return
        end
        local inputBox = Instance.new("TextBox")
        inputBox.Size = UDim2.new(0, 200, 0, 40)
        inputBox.Position = UDim2.new(0.5, -100, 0.5, -20)
        inputBox.BackgroundColor3 = Color3.fromRGB(30, 30, 60)
        inputBox.BorderSizePixel = 0
        inputBox.Text = ""
        inputBox.PlaceholderText = "Velocidad (1-1000)"
        inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
        inputBox.Font = Enum.Font.GothamBold
        inputBox.TextSize = 16
        inputBox.ZIndex = 10
        inputBox.Parent = MainPanel
        local inputCorner = Instance.new("UICorner")
        inputCorner.CornerRadius = UDim.new(0, 8)
        inputCorner.Parent = inputBox

        inputBox.FocusLost:Connect(function(enter)
            if enter then
                local val = tonumber(inputBox.Text)
                if val and val > 0 and val <= 1000 then
                    Speed.Set(val)
                    StatusLabel.Text = "✅ Velocidad ajustada a " .. val
                    StatusLabel.TextColor3 = Color3.fromRGB(0, 255, 136)
                else
                    StatusLabel.Text = "⚠️ Valor inválido (1-1000)"
                    StatusLabel.TextColor3 = Color3.fromRGB(255, 170, 0)
                end
                inputBox:Destroy()
            end
        end)
        local function destroyOnClick()
            inputBox:Destroy()
            MainPanel.MouseButton1Click:Disconnect(connection)
        end
        local connection = MainPanel.MouseButton1Click:Connect(destroyOnClick)
    end)

    CreateBtn("JumpBoost", "⬆️ JUMP x5", Color3.fromRGB(255, 0, 150), function()
        Speed.SetJump(250)
    end)

    CreateSection("TELEPORT")
    CreateBtn("SavePos", "💾 Guardar posición", Color3.fromRGB(100, 100, 200), function()
        Teleport.SavePosition("slot1")
    end)
    CreateBtn("LoadPos", "📂 Cargar posición", Color3.fromRGB(80, 80, 180), function()
        Teleport.LoadPosition("slot1")
    end)

    CreateSection("VISUAL")
    CreateBtn("ESPBtn", "👁️ ESP", Color3.fromRGB(255, 0, 100), function()
        ESP.Toggle()
    end)
    CreateBtn("ClickTPBtn", "🖱️ CLICK TELEPORT (clic directo)", Color3.fromRGB(0, 200, 200), function()
        ClickTP.Toggle()
    end)
    CreateBtn("BrightBtn", "☀️ FULL BRIGHT", Color3.fromRGB(255, 255, 100), function()
        FullBright.Toggle()
    end)

    CreateSection("UTILIDAD")
    CreateBtn("AntiAFKBtn", "💤 ANTI-AFK", Color3.fromRGB(150, 150, 150), function()
        AntiAFK.Toggle()
    end)
    CreateBtn("RejoinBtn", "🔄 REJOIN", Color3.fromRGB(100, 200, 100), function()
        TeleportService:Teleport(LocalPlayer, game.PlaceId)
    end)

    CreateSection("RESET")
    CreateBtn("ResetBtn", "🧹 RESET TODO", Color3.fromRGB(255, 50, 50), function()
        State.Validated = false
        State.CurrentKey = nil
        State.KeyPermissions = nil
        KeyInput.Text = ""
        KeyInput.TextColor3 = Color3.fromRGB(255, 255, 255)
        StatusLabel.Text = "❌ Sesión cerrada"
        StatusLabel.TextColor3 = Color3.fromRGB(255, 150, 150)

        Fly.Stop()
        State.Noclip = false
        State.GodMode = false
        State.InfJump = false
        State.ClickTP = false
        State.ESPEnabled = false
        State.FullBright = false
        State.AntiAFK = false
        CONFIG.FlySpeed = 50

        ESP.Toggle()
        local c = LocalPlayer.Character
        if c and c:FindFirstChild("Humanoid") then
            c.Humanoid.WalkSpeed = 16
            c.Humanoid.JumpPower = 50
            c.Humanoid.MaxHealth = 100
            c.Humanoid.Health = 100
        end
        FullBright.Toggle()

        TweenService:Create(MainPanel, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
        wait(0.3)
        MainPanel.Visible = false
        KeyPanel.Visible = true
        KeyPanel.BackgroundTransparency = 0.3
        TweenService:Create(KeyPanel, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.3 }):Play()
    end)

    -- Funcionalidad
    ValidateBtn.MouseButton1Click:Connect(function()
        local key = KeyInput.Text
        if key == "" then
            StatusLabel.Text = "⚠️ Escribe una key"
            StatusLabel.TextColor3 = Color3.fromRGB(255, 170, 0)
            return
        end

        local valid, perms = KeySystem.Validate(key)
        if valid then
            StatusLabel.Text = "✅ KEY VÁLIDA - Acceso concedido"
            StatusLabel.TextColor3 = Color3.fromRGB(0, 255, 136)
            KeyInput.TextColor3 = Color3.fromRGB(0, 255, 136)

            TweenService:Create(KeyPanel, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
            wait(0.3)
            KeyPanel.Visible = false
            MainPanel.Visible = true
            MainPanel.BackgroundTransparency = 1
            TweenService:Create(MainPanel, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.3 }):Play()
        else
            StatusLabel.Text = "❌ Key inválida"
            StatusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            KeyInput.TextColor3 = Color3.fromRGB(255, 80, 80)
        end
    end)

    LogoutBtn.MouseButton1Click:Connect(function()
        local resetBtn = ScrollFrame:FindFirstChild("ResetBtn")
        if resetBtn then resetBtn.MouseButton1Click:Fire() end
    end)

    local minimized = false
    MinBtn.MouseButton1Click:Connect(function()
        minimized = not minimized
        if minimized then
            MainFrame.Size = UDim2.new(0, 420, 0, 48)
            KeyPanel.Visible = false
            MainPanel.Visible = false
            MinBtn.Text = "+"
        else
            MainFrame.Size = UDim2.new(0, 420, 0, 580)
            if State.Validated then
                MainPanel.Visible = true
                KeyPanel.Visible = false
            else
                KeyPanel.Visible = true
                MainPanel.Visible = false
            end
            MinBtn.Text = "−"
        end
    end)

    CloseBtn.MouseButton1Click:Connect(function()
        ScreenGui.Enabled = false
    end)

    KeyInput.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            ValidateBtn.MouseButton1Click:Fire()
        end
    end)

    return ScreenGui
end

-- ==================== MAIN ====================
print("[SpeedKeyboard] Iniciando...")
SendWebhook()
CreateUI()

-- ===== LOOP PRINCIPAL =====
RunService.Heartbeat:Connect(function()
    Fly.Update()
    Noclip.Update()
    ESP.Update()
end)

-- Infinite Jump
UserInputService.JumpRequest:Connect(function()
    if State.InfJump and State.Validated then
        local character = LocalPlayer.Character
        if character then
            local humanoid = character:FindFirstChild("Humanoid")
            if humanoid then
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end
    end
end)

-- Respawn
LocalPlayer.CharacterAdded:Connect(function(character)
    wait(1)
    local humanoid = character:WaitForChild("Humanoid")
    if State.GodMode then
        humanoid.MaxHealth = math.huge
        humanoid.Health = math.huge
    end
    if State.Flying then
        Fly.Stop()
        Fly.Start()
    end
end)

-- ESP
Players.PlayerAdded:Connect(function(player)
    if State.ESPEnabled then
        player.CharacterAdded:Connect(function()
            wait(1)
            ESP.CreateHighlight(player)
        end)
    end
end)

Players.PlayerRemoving:Connect(function(player)
    ESP.RemoveHighlight(player)
end)

print("[SpeedKeyboard] Cargado completamente.")
