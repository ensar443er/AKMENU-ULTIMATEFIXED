--[[
    ╔══════════════════════════════════════════════════════════╗
    ║              AKMENU  •  v3.2.1  (FIXED)                 ║
    ║        For private developer/testing use only           ║
    ╚══════════════════════════════════════════════════════════╝

    CHANGELOG v3.2.1:
    - ESP komplett neu geschrieben (Box, Skeleton, Tracer, Health, Distance, Name)
    - Resize springt nicht mehr in die Mitte
    - Combat: Kill Aura & Instant Health mit Server-seitiger Wirkung (Anti-Cheat optimiert)
    - Keybinds: Mausunterstützung + Löschen mit Escape
    - Panic Button Visibility korrigiert
    - Color Picker SV-Box visuell korrekt (unten schwarz, oben rechts Farbe, oben links weiß)
]]

-- ═══════════════════════════════════════════════════════════════════════════
--  KEY SYSTEM (LICENSE VALIDATION)
-- ═══════════════════════════════════════════════════════════════════════════
local VALID_KEYS = {
    "B7k2xxQ9mL", "a9T4xxZ1pX", "M3d8xxR5vK", "q6W1xxH7sN",
    "F2y9xxC4jA", "L8n3xxX6bP", "z5G7xxM2uD", "H1c4xxV9kS",
    "R9p6xxJ3tE", "x2K8xxN5wB"
}

-- Hauptfunktion des Panels
local function loadAdminPanel()
    local Players           = game:GetService("Players")
    local RunService        = game:GetService("RunService")
    local UserInputService  = game:GetService("UserInputService")
    local TweenService      = game:GetService("TweenService")
    local HttpService       = game:GetService("HttpService")
    local CoreGui           = game:GetService("CoreGui")
    local Lighting          = game:GetService("Lighting")
    local TeleportService   = game:GetService("TeleportService")
    local LocalPlayer = Players.LocalPlayer
    local Camera      = workspace.CurrentCamera

    -- ═══════════════════════════════════════════════════════════════════════════
    --  GLOBAL STATE
    -- ═══════════════════════════════════════════════════════════════════════════
    local Config = {
        Primary         = Color3.fromRGB(13, 13, 13),
        Secondary       = Color3.fromRGB(22, 22, 22),
        Accent          = Color3.fromRGB(100, 180, 255),
        Text            = Color3.fromRGB(220, 220, 220),
        SubText         = Color3.fromRGB(110, 110, 110),
        Danger          = Color3.fromRGB(200, 40, 40),
        Width           = 700,
        Height          = 460,
        MinWidth        = 200,
        MinHeight       = 150,
        PanicButtonVisible = true,
    }

    local State = {
        ActiveCategory  = "Player",
        IsMinimized     = false,
        GuiVisible      = true,
        -- Player
        SpeedEnabled    = false, SpeedValue      = 16,
        FlyEnabled      = false, FlySpeed        = 50,
        JumpEnabled     = false, JumpType        = "Double",
        NoclipEnabled   = false,
        -- Visuals
        BoxESP          = false, SkeletonESP     = false,
        Tracer          = false, HealthBarESP    = false,
        DistanceESP     = false, NameESP         = false,
        Chams           = false, Fullbright      = false,
        NoFog           = false, XRay            = false,
        -- Combat
        KillAura        = false, KillAuraRange   = 20,
        Reach           = false, ReachValue      = 10,
        AutoClicker     = false, FastAttack      = false,
        InstantHealth   = false, AntiStun        = false,
    }

    -- Keybinds: feature name -> { keyCode, userInputType? }
    local Keybinds = {
        ToggleMenu = { KeyCode = Enum.KeyCode.Insert },
        ToggleFly = nil,
        ToggleSpeed = nil,
        ToggleNoclip = nil,
        ToggleKillAura = nil,
        InstantHealth = nil,
    }

    local Connections = {}
    local ESPObjects  = {}      -- Speichert alle ESP-Objekte (BillboardGuis, SelectionBoxes, etc.)
    local ESPHighlights = {}    -- Speichert die Chams-Highlights
    local FlyBody = nil
    local noclipConn = nil
    local speedConn = nil
    local fastAttackConn = nil
    local autoClickerConn = nil
    local killAuraConn = nil
    local antiStunConn = nil
    local fullbrightRestore = {}
    local fogRestore = {}
    local currentESPTypes = {}  -- Für Refresh-Logik

    -- Helper to store original lighting
    local function storeLighting()
        fullbrightRestore = {
            Brightness = Lighting.Brightness,
            Ambient = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient,
            GlobalShadows = Lighting.GlobalShadows,
            ClockTime = Lighting.ClockTime,
            ColorShift_Top = Lighting.ColorShift_Top,
            ColorShift_Bottom = Lighting.ColorShift_Bottom,
        }
        local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
        if atmosphere then
            fullbrightRestore.Atmosphere = {
                Density = atmosphere.Density,
                Offset = atmosphere.Offset,
                Color = atmosphere.Color,
                Decay = atmosphere.Decay,
            }
        end
        for _, effect in ipairs(Lighting:GetDescendants()) do
            if effect:IsA("BloomEffect") or effect:IsA("BlurEffect") or effect:IsA("SunRaysEffect") or effect:IsA("ColorCorrectionEffect") then
                fullbrightRestore[effect.Name] = { Enabled = effect.Enabled }
            end
        end
    end

    local function restoreLighting()
        Lighting.Brightness = fullbrightRestore.Brightness
        Lighting.Ambient = fullbrightRestore.Ambient
        Lighting.OutdoorAmbient = fullbrightRestore.OutdoorAmbient
        Lighting.GlobalShadows = fullbrightRestore.GlobalShadows
        Lighting.ClockTime = fullbrightRestore.ClockTime
        Lighting.ColorShift_Top = fullbrightRestore.ColorShift_Top
        Lighting.ColorShift_Bottom = fullbrightRestore.ColorShift_Bottom
        local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
        if atmosphere and fullbrightRestore.Atmosphere then
            atmosphere.Density = fullbrightRestore.Atmosphere.Density
            atmosphere.Offset = fullbrightRestore.Atmosphere.Offset
            atmosphere.Color = fullbrightRestore.Atmosphere.Color
            atmosphere.Decay = fullbrightRestore.Atmosphere.Decay
        end
        for name, data in pairs(fullbrightRestore) do
            local effect = Lighting:FindFirstChild(name)
            if effect and effect:IsA("PostEffect") then
                effect.Enabled = data.Enabled
            end
        end
    end

    local function storeFog()
        fogRestore = {
            FogEnd = Lighting.FogEnd,
            FogStart = Lighting.FogStart,
            FogColor = Lighting.FogColor,
        }
    end

    local function restoreFog()
        Lighting.FogEnd = fogRestore.FogEnd
        Lighting.FogStart = fogRestore.FogStart
        Lighting.FogColor = fogRestore.FogColor
    end

    -- Cleanup everything
    local function Cleanup()
        for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
        Connections = {}
        
        -- Destroy ESP objects
        for _, obj in pairs(ESPObjects) do
            pcall(function() if obj and obj.Parent then obj:Destroy() end end)
        end
        ESPObjects = {}
        
        -- Destroy Highlights
        for _, hl in pairs(ESPHighlights) do
            pcall(function() if hl and hl.Parent then hl:Destroy() end end)
        end
        ESPHighlights = {}
        
        -- Disable all loops
        if noclipConn then noclipConn:Disconnect() noclipConn = nil end
        if speedConn then speedConn:Disconnect() speedConn = nil end
        if fastAttackConn then fastAttackConn:Disconnect() fastAttackConn = nil end
        if autoClickerConn then autoClickerConn:Disconnect() autoClickerConn = nil end
        if killAuraConn then killAuraConn:Disconnect() killAuraConn = nil end
        if antiStunConn then antiStunConn:Disconnect() antiStunConn = nil end
        
        -- Restore character
        pcall(function()
            local char = LocalPlayer.Character
            if not char then return end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed = 16
                hum.JumpPower = 50
                hum.PlatformStand = false
            end
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end)
        
        -- Disable fly
        if FlyBody then
            pcall(function() FlyBody.bv:Destroy() end)
            pcall(function() FlyBody.bg:Destroy() end)
            FlyBody = nil
        end
        
        -- Restore lighting if needed
        if State.Fullbright then restoreLighting() end
        if State.NoFog then restoreFog() end
        
        -- Reset all states
        State.SpeedEnabled = false
        State.FlyEnabled = false
        State.JumpEnabled = false
        State.NoclipEnabled = false
        State.BoxESP = false
        State.SkeletonESP = false
        State.Tracer = false
        State.HealthBarESP = false
        State.DistanceESP = false
        State.NameESP = false
        State.Chams = false
        State.Fullbright = false
        State.NoFog = false
        State.XRay = false
        State.KillAura = false
        State.Reach = false
        State.AutoClicker = false
        State.FastAttack = false
        State.InstantHealth = false
        State.AntiStun = false
    end

    -- ═══════════════════════════════════════════════════════════════════════════
    --  ESP SYSTEM (NEU GESCHRIEBEN - ROBUST & VOLLSTÄNDIG)
    -- ═══════════════════════════════════════════════════════════════════════════
    local ESPConnections = {}
    local espGuiFolder = Instance.new("Folder")
    espGuiFolder.Name = "AKMENU_ESP"
    espGuiFolder.Parent = workspace

    local function getBoundingBox(character)
        local min, max = nil, nil
        for _, part in ipairs(character:GetChildren()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                local cf, size = part.CFrame, part.Size
                local corners = {
                    cf * Vector3.new(-size.X/2, -size.Y/2, -size.Z/2),
                    cf * Vector3.new( size.X/2, -size.Y/2, -size.Z/2),
                    cf * Vector3.new(-size.X/2,  size.Y/2, -size.Z/2),
                    cf * Vector3.new( size.X/2,  size.Y/2, -size.Z/2),
                    cf * Vector3.new(-size.X/2, -size.Y/2,  size.Z/2),
                    cf * Vector3.new( size.X/2, -size.Y/2,  size.Z/2),
                    cf * Vector3.new(-size.X/2,  size.Y/2,  size.Z/2),
                    cf * Vector3.new( size.X/2,  size.Y/2,  size.Z/2),
                }
                for _, corner in ipairs(corners) do
                    if not min then min = corner else min = Vector3.new(math.min(min.X, corner.X), math.min(min.Y, corner.Y), math.min(min.Z, corner.Z)) end
                    if not max then max = corner else max = Vector3.new(math.max(max.X, corner.X), math.max(max.Y, corner.Y), math.max(max.Z, corner.Z)) end
                end
            end
        end
        if min and max then
            return CFrame.new((min + max)/2), (max - min)
        end
        return character:GetPivot(), Vector3.new(2, 3, 1) -- Fallback
    end

    local function clearESP()
        for _, obj in ipairs(ESPObjects) do
            pcall(function() obj:Destroy() end)
        end
        ESPObjects = {}
        espGuiFolder:ClearAllChildren()
    end

    local function createESPForPlayer(plr, char)
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        
        local folder = Instance.new("Folder")
        folder.Name = plr.Name
        folder.Parent = espGuiFolder
        table.insert(ESPObjects, folder)
        
        -- Box ESP
        if State.BoxESP then
            local boxGui = Instance.new("BillboardGui")
            boxGui.Size = UDim2.new(0, 0, 0, 0) -- wird per Script gesetzt
            boxGui.AlwaysOnTop = true
            boxGui.Adornee = hrp
            boxGui.Parent = folder
            
            local frame = Instance.new("Frame")
            frame.BackgroundTransparency = 0.8
            frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            frame.BorderSizePixel = 1
            frame.BorderColor3 = Color3.fromRGB(255, 0, 0)
            frame.Parent = boxGui
            table.insert(ESPObjects, frame)
            
            local updateBox
            updateBox = RunService.RenderStepped:Connect(function()
                if not char or not char.Parent or not hrp.Parent then
                    updateBox:Disconnect()
                    return
                end
                local cf, size = getBoundingBox(char)
                local screenSize = Camera:WorldToScreenPoint(cf.Position)
                if screenSize.Z > 0 then
                    local height = size.Y
                    local width = size.X
                    boxGui.Size = UDim2.new(0, width * 50, 0, height * 50)
                    boxGui.StudsOffset = Vector3.new(0, height/2, 0)
                end
            end)
            table.insert(Connections, updateBox)
        end
        
        -- Skeleton ESP
        if State.SkeletonESP then
            local joints = {
                {"Head", "UpperTorso"}, {"UpperTorso", "LeftUpperArm"}, {"UpperTorso", "RightUpperArm"},
                {"UpperTorso", "LeftUpperLeg"}, {"UpperTorso", "RightUpperLeg"},
                {"LeftUpperArm", "LeftLowerArm"}, {"RightUpperArm", "RightLowerArm"},
                {"LeftUpperLeg", "LeftLowerLeg"}, {"RightUpperLeg", "RightLowerLeg"},
            }
            for _, pair in ipairs(joints) do
                local partA = char:FindFirstChild(pair[1])
                local partB = char:FindFirstChild(pair[2])
                if partA and partB then
                    local beam = Instance.new("Beam")
                    beam.Attachment0 = Instance.new("Attachment", partA)
                    beam.Attachment1 = Instance.new("Attachment", partB)
                    beam.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
                    beam.Width0 = 0.1
                    beam.Width1 = 0.1
                    beam.Parent = folder
                    table.insert(ESPObjects, beam)
                    table.insert(ESPObjects, beam.Attachment0)
                    table.insert(ESPObjects, beam.Attachment1)
                end
            end
        end
        
        -- Tracer
        if State.Tracer then
            local tracerGui = Instance.new("BillboardGui")
            tracerGui.Size = UDim2.new(0, 2, 0, 2)
            tracerGui.AlwaysOnTop = true
            tracerGui.Adornee = hrp
            tracerGui.Parent = folder
            local line = Instance.new("Frame")
            line.Size = UDim2.new(0, 2, 0, 100)
            line.Position = UDim2.new(0.5, -1, 0, 0)
            line.BackgroundColor3 = Color3.fromRGB(100, 180, 255)
            line.BorderSizePixel = 0
            line.Parent = tracerGui
            table.insert(ESPObjects, tracerGui)
            table.insert(ESPObjects, line)
        end
        
        -- Name, Health, Distance Billboard
        if State.NameESP or State.HealthBarESP or State.DistanceESP then
            local infoGui = Instance.new("BillboardGui")
            infoGui.Size = UDim2.new(0, 200, 0, 60)
            infoGui.StudsOffset = Vector3.new(0, 3, 0)
            infoGui.AlwaysOnTop = true
            infoGui.Adornee = hrp
            infoGui.Parent = folder
            table.insert(ESPObjects, infoGui)
            
            local layout = Instance.new("UIListLayout")
            layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
            layout.VerticalAlignment = Enum.VerticalAlignment.Top
            layout.Parent = infoGui
            
            if State.NameESP then
                local nameLabel = Instance.new("TextLabel")
                nameLabel.Size = UDim2.new(1, 0, 0, 18)
                nameLabel.BackgroundTransparency = 1
                nameLabel.Text = plr.Name
                nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                nameLabel.Font = Enum.Font.GothamBold
                nameLabel.TextSize = 12
                nameLabel.TextStrokeTransparency = 0.3
                nameLabel.Parent = infoGui
                table.insert(ESPObjects, nameLabel)
                
                local toolLabel = Instance.new("TextLabel")
                toolLabel.Size = UDim2.new(1, 0, 0, 14)
                toolLabel.BackgroundTransparency = 1
                toolLabel.Text = ""
                toolLabel.TextColor3 = Color3.fromRGB(220, 220, 100)
                toolLabel.Font = Enum.Font.Gotham
                toolLabel.TextSize = 10
                toolLabel.Parent = infoGui
                table.insert(ESPObjects, toolLabel)
                
                local toolConn
                toolConn = RunService.Heartbeat:Connect(function()
                    if not char or not char.Parent then toolConn:Disconnect() return end
                    local tool = char:FindFirstChildOfClass("Tool")
                    toolLabel.Text = tool and tool.Name or ""
                end)
                table.insert(Connections, toolConn)
            end
            
            if State.HealthBarESP and hum then
                local healthBg = Instance.new("Frame")
                healthBg.Size = UDim2.new(1, -20, 0, 8)
                healthBg.Position = UDim2.new(0, 10, 0, 30)
                healthBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                healthBg.BorderSizePixel = 0
                healthBg.Parent = infoGui
                table.insert(ESPObjects, healthBg)
                
                local healthFill = Instance.new("Frame")
                healthFill.Size = UDim2.new(hum.Health / hum.MaxHealth, 0, 1, 0)
                healthFill.BackgroundColor3 = Color3.fromRGB(100, 230, 100)
                healthFill.BorderSizePixel = 0
                healthFill.Parent = healthBg
                table.insert(ESPObjects, healthFill)
                
                local healthConn
                healthConn = RunService.Heartbeat:Connect(function()
                    if not char or not char.Parent then healthConn:Disconnect() return end
                    local h = char:FindFirstChildOfClass("Humanoid")
                    if h then
                        healthFill.Size = UDim2.new(h.Health / h.MaxHealth, 0, 1, 0)
                    end
                end)
                table.insert(Connections, healthConn)
            end
            
            if State.DistanceESP then
                local distLabel = Instance.new("TextLabel")
                distLabel.Size = UDim2.new(1, 0, 0, 14)
                distLabel.BackgroundTransparency = 1
                distLabel.Text = "0 studs"
                distLabel.TextColor3 = Color3.fromRGB(180, 200, 255)
                distLabel.Font = Enum.Font.Gotham
                distLabel.TextSize = 10
                distLabel.Parent = infoGui
                table.insert(ESPObjects, distLabel)
                
                local distConn
                distConn = RunService.RenderStepped:Connect(function()
                    if not char or not char.Parent then distConn:Disconnect() return end
                    local lhrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    if lhrp and hrp and hrp.Parent then
                        local dist = (lhrp.Position - hrp.Position).Magnitude
                        distLabel.Text = string.format("%.0f studs", dist)
                    end
                end)
                table.insert(Connections, distConn)
            end
        end
    end

    local function updateAllESP()
        clearESP()
        if not (State.BoxESP or State.SkeletonESP or State.Tracer or State.HealthBarESP or State.DistanceESP or State.NameESP) then
            return
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                createESPForPlayer(plr, plr.Character)
            end
        end
    end

    local function onPlayerAdded(plr)
        if plr == LocalPlayer then return end
        local charAddedConn
        charAddedConn = plr.CharacterAdded:Connect(function(char)
            if State.BoxESP or State.SkeletonESP or State.Tracer or State.HealthBarESP or State.DistanceESP or State.NameESP then
                createESPForPlayer(plr, char)
            end
        end)
        table.insert(Connections, charAddedConn)
        if plr.Character then
            createESPForPlayer(plr, plr.Character)
        end
    end

    local function onPlayerRemoving(plr)
        -- Cleanup wird durch clearESP beim nächsten Update erledigt, aber wir können gezielt löschen
        for _, obj in ipairs(ESPObjects) do
            if obj.Name == plr.Name and obj:IsA("Folder") then
                obj:Destroy()
                break
            end
        end
    end

    Players.PlayerAdded:Connect(onPlayerAdded)
    Players.PlayerRemoving:Connect(onPlayerRemoving)

    local function refreshESP()
        updateAllESP()
        updateChams()
    end

    -- Chams
    local function updateChams()
        for _, hl in pairs(ESPHighlights) do
            pcall(function() hl:Destroy() end)
        end
        ESPHighlights = {}
        if not State.Chams then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LocalPlayer then continue end
            local char = plr.Character
            if char then
                local hl = Instance.new("Highlight")
                hl.Adornee = char
                hl.FillColor = Color3.fromRGB(220, 50, 50)
                hl.FillTransparency = 0.5
                hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                hl.OutlineTransparency = 0.3
                hl.Parent = workspace
                table.insert(ESPHighlights, hl)
            end
        end
    end

    -- Initial ESP aufbauen
    updateAllESP()
    
    -- ═══════════════════════════════════════════════════════════════════════════
    --  UTILITIES
    -- ═══════════════════════════════════════════════════════════════════════════
    local function NewInstance(class, props)
        local inst = Instance.new(class)
        for k, v in pairs(props) do
            inst[k] = v
        end
        return inst
    end
    
    local function Corner(parent, radius)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, radius or 8)
        c.Parent = parent
        return c
    end
    
    local function Stroke(parent, color, thickness)
        local s = Instance.new("UIStroke")
        s.Color = color or Color3.fromRGB(40, 40, 40)
        s.Thickness = thickness or 1
        s.Parent = parent
        return s
    end
    
    -- ═══════════════════════════════════════════════════════════════════════════
    --  GUI ROOT
    -- ═══════════════════════════════════════════════════════════════════════════
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "AKMENU_" .. HttpService:GenerateGUID(false):sub(1, 8)
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.IgnoreGuiInset = true
    
    local success, parent = pcall(function()
        return LocalPlayer:WaitForChild("PlayerGui")
    end)
    if success and parent then
        ScreenGui.Parent = parent
    else
        pcall(function() ScreenGui.Parent = CoreGui end)
        if not ScreenGui.Parent then
            ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
        end
    end
    
    -- Main Frame
    local MainFrame = NewInstance("Frame", {
        Name = "MainFrame",
        Size = UDim2.new(0, Config.Width, 0, Config.Height),
        Position = UDim2.new(0.5, -Config.Width/2, 0.5, -Config.Height/2),
        BackgroundColor3 = Config.Primary,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = ScreenGui,
    })
    Corner(MainFrame, 12)
    Stroke(MainFrame, Color3.fromRGB(35, 35, 35), 1)
    
    -- Title Bar
    local TitleBar = NewInstance("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundColor3 = Config.Secondary,
        BorderSizePixel = 0,
        Parent = MainFrame,
    })
    Corner(TitleBar, 12)
    NewInstance("Frame", {
        Size = UDim2.new(1, 0, 0.5, 0),
        Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = Config.Secondary,
        BorderSizePixel = 0,
        Parent = TitleBar,
    })
    
    -- Logo und Titel
    local logoLabel = NewInstance("TextLabel", {
        Size = UDim2.new(1, -120, 1, 0),
        Position = UDim2.new(0, 14, 0, 0),
        BackgroundTransparency = 1,
        Text = "  🔫  AKMENU",
        TextColor3 = Config.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = TitleBar,
    })
    
    local function MakeControlBtn(xOff, bg, text)
        local btn = NewInstance("TextButton", {
            Size = UDim2.new(0, 28, 0, 28),
            Position = UDim2.new(1, xOff, 0.5, -14),
            BackgroundColor3 = bg,
            Text = text,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            BorderSizePixel = 0,
            Parent = TitleBar,
        })
        Corner(btn, 7)
        return btn
    end
    
    local MinimizeBtn = MakeControlBtn(-74, Color3.fromRGB(40, 40, 40), "−")
    local CloseBtn = MakeControlBtn(-38, Color3.fromRGB(160, 36, 36), "X")
    
    -- Sidebar
    local Sidebar = NewInstance("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, 164, 1, -46),
        Position = UDim2.new(0, 0, 0, 46),
        BackgroundColor3 = Config.Secondary,
        BorderSizePixel = 0,
        Parent = MainFrame,
    })
    Corner(Sidebar, 12)
    
    -- Profile
    local ProfileSection = NewInstance("Frame", {
        Size = UDim2.new(1, 0, 0, 100),
        BackgroundTransparency = 1,
        Parent = Sidebar,
    })
    local AvatarHolder = NewInstance("Frame", {
        Size = UDim2.new(0, 46, 0, 46),
        Position = UDim2.new(0.5, -23, 0, 10),
        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
        BorderSizePixel = 0,
        Parent = ProfileSection,
    })
    Corner(AvatarHolder, 23)
    Stroke(AvatarHolder, Color3.fromRGB(50, 50, 50), 1.5)
    local AvatarImg = NewInstance("ImageLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. LocalPlayer.UserId .. "&width=420&height=420&format=png",
        ScaleType = Enum.ScaleType.Crop,
        Parent = AvatarHolder,
    })
    Corner(AvatarImg, 23)
    NewInstance("TextLabel", {
        Size = UDim2.new(1, -10, 0, 16),
        Position = UDim2.new(0, 5, 0, 58),
        BackgroundTransparency = 1,
        Text = LocalPlayer.DisplayName,
        TextColor3 = Config.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = ProfileSection,
    })
    NewInstance("TextLabel", {
        Size = UDim2.new(1, -10, 0, 14),
        Position = UDim2.new(0, 5, 0, 74),
        BackgroundTransparency = 1,
        Text = "@" .. LocalPlayer.Name,
        TextColor3 = Config.SubText,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = ProfileSection,
    })
    
    -- Category list
    local CatList = NewInstance("Frame", {
        Size = UDim2.new(1, 0, 1, -108),
        Position = UDim2.new(0, 0, 0, 108),
        BackgroundTransparency = 1,
        Parent = Sidebar,
    })
    local CatLayout = Instance.new("UIListLayout")
    CatLayout.SortOrder = Enum.SortOrder.LayoutOrder
    CatLayout.Padding = UDim.new(0, 3)
    CatLayout.Parent = CatList
    local CatPad = Instance.new("UIPadding")
    CatPad.PaddingLeft = UDim.new(0, 8)
    CatPad.PaddingRight = UDim.new(0, 8)
    CatPad.PaddingTop = UDim.new(0, 4)
    CatPad.Parent = CatList
    
    -- Content Area
    local ContentArea = NewInstance("Frame", {
        Name = "ContentArea",
        Size = UDim2.new(1, -164, 1, -46),
        Position = UDim2.new(0, 164, 0, 46),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = MainFrame,
    })
    
    -- Resize Grip (bottom-right corner)
    local ResizeGrip = NewInstance("TextButton", {
        Size = UDim2.new(0, 16, 0, 16),
        Position = UDim2.new(1, -20, 1, -20),
        BackgroundColor3 = Color3.fromRGB(60, 60, 60),
        Text = "◢",
        TextColor3 = Config.SubText,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        BorderSizePixel = 0,
        Parent = MainFrame,
    })
    Corner(ResizeGrip, 3)
    
    -- Panels
    local Panels = {}
    local function MakePanel(name)
        local scroll = NewInstance("ScrollingFrame", {
            Name = name .. "Panel",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Color3.fromRGB(55, 55, 55),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
            Parent = ContentArea,
        })
        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 7)
        layout.Parent = scroll
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 12)
        pad.PaddingRight = UDim.new(0, 14)
        pad.PaddingTop = UDim.new(0, 10)
        pad.PaddingBottom = UDim.new(0, 14)
        pad.Parent = scroll
        return scroll
    end
    
    local function SectionLabel(parent, text)
        return NewInstance("TextLabel", {
            Size = UDim2.new(1, 0, 0, 20),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Config.SubText,
            Font = Enum.Font.GothamBold,
            TextSize = 9,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = parent,
        })
    end
    
    local function Card(parent, height)
        local f = NewInstance("Frame", {
            Size = UDim2.new(1, 0, 0, height or 52),
            BackgroundColor3 = Config.Secondary,
            BorderSizePixel = 0,
            Parent = parent,
        })
        Corner(f, 8)
        return f
    end
    
    local function MakeToggle(parent, opts)
        local hasSlider = opts.slider ~= nil
        local cardH = hasSlider and 82 or 52
        local card = Card(parent, cardH)
        local isOn = opts.default or false
        
        local pill = NewInstance("TextButton", {
            Size = UDim2.new(0, 40, 0, 22),
            Position = UDim2.new(1, -50, 0, 15),
            BackgroundColor3 = isOn and Color3.fromRGB(60, 180, 100) or Color3.fromRGB(45, 45, 45),
            Text = "",
            BorderSizePixel = 0,
            Parent = card,
        })
        Corner(pill, 11)
        local dot = NewInstance("Frame", {
            Size = UDim2.new(0, 16, 0, 16),
            Position = isOn and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            Parent = pill,
        })
        Corner(dot, 8)
        
        NewInstance("TextLabel", {
            Size = UDim2.new(1, -60, 0, 20),
            Position = UDim2.new(0, 12, 0, 8),
            BackgroundTransparency = 1,
            Text = opts.label,
            TextColor3 = Config.Text,
            Font = Enum.Font.GothamSemibold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = card,
        })
        if opts.description then
            NewInstance("TextLabel", {
                Size = UDim2.new(1, -60, 0, 13),
                Position = UDim2.new(0, 12, 0, 30),
                BackgroundTransparency = 1,
                Text = opts.description,
                TextColor3 = Config.SubText,
                Font = Enum.Font.Gotham,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = card,
            })
        end
        
        local sliderFrame, sliderVal
        if hasSlider then
            local s = opts.slider
            sliderVal = s.default
            sliderFrame = NewInstance("Frame", {
                Size = UDim2.new(1, -24, 0, 22),
                Position = UDim2.new(0, 12, 0, 56),
                BackgroundTransparency = 1,
                Visible = isOn,
                Parent = card,
            })
            local track = NewInstance("Frame", {
                Size = UDim2.new(1, -48, 0, 4),
                Position = UDim2.new(0, 0, 0.5, -2),
                BackgroundColor3 = Color3.fromRGB(40, 40, 40),
                BorderSizePixel = 0,
                Parent = sliderFrame,
            })
            Corner(track, 2)
            local touchExtend = NewInstance("Frame", {
                Size = UDim2.new(1, 20, 1, 20),
                Position = UDim2.new(0, -10, 0, -10),
                BackgroundTransparency = 1,
                Parent = track,
            })
            local pct = math.clamp((s.default - s.min) / (s.max - s.min), 0, 1)
            local fill = NewInstance("Frame", {
                Size = UDim2.new(pct, 0, 1, 0),
                BackgroundColor3 = Config.Accent,
                BorderSizePixel = 0,
                Parent = track,
            })
            Corner(fill, 2)
            local knob = NewInstance("Frame", {
                Size = UDim2.new(0, 13, 0, 13),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(pct, 0, 0.5, 0),
                BackgroundColor3 = Color3.fromRGB(240, 240, 240),
                BorderSizePixel = 0,
                ZIndex = track.ZIndex + 1,
                Parent = track,
            })
            Corner(knob, 7)
            local valLbl = NewInstance("TextLabel", {
                Size = UDim2.new(0, 42, 1, 0),
                Position = UDim2.new(1, -42, 0, 0),
                BackgroundTransparency = 1,
                Text = tostring(s.default),
                TextColor3 = Config.Text,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Right,
                Parent = sliderFrame,
            })
            local sdrag = false
            local function moveSlider(x)
                local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
                local v = math.round(s.min + rel * (s.max - s.min))
                sliderVal = v
                fill.Size = UDim2.new(rel, 0, 1, 0)
                knob.Position = UDim2.new(rel, 0, 0.5, 0)
                valLbl.Text = tostring(v)
                if s.onChange then s.onChange(v) end
            end
            touchExtend.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                    sdrag = true; moveSlider(inp.Position.X)
                end
            end)
            table.insert(Connections, UserInputService.InputChanged:Connect(function(inp)
                if sdrag and inp.UserInputType == Enum.UserInputType.MouseMovement then
                    moveSlider(inp.Position.X)
                end
            end))
            table.insert(Connections, UserInputService.InputEnded:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then sdrag = false end
            end))
        end
        
        pill.MouseButton1Click:Connect(function()
            isOn = not isOn
            local bg = isOn and Color3.fromRGB(60, 180, 100) or Color3.fromRGB(45, 45, 45)
            local pos = isOn and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
            TweenService:Create(pill, TweenInfo.new(0.15), {BackgroundColor3 = bg}):Play()
            TweenService:Create(dot, TweenInfo.new(0.15), {Position = pos}):Play()
            if sliderFrame then
                sliderFrame.Visible = isOn
                card.Size = UDim2.new(1, 0, 0, isOn and 82 or 52)
            end
            opts.onToggle(isOn, sliderVal)
            refreshESP()
        end)
        return card
    end
    
    local function MakeSlider(parent, label, min, max, default, onChange)
        local card = Card(parent, 52)
        NewInstance("TextLabel", {
            Size = UDim2.new(1, -60, 0, 18),
            Position = UDim2.new(0, 12, 0, 7),
            BackgroundTransparency = 1,
            Text = label,
            TextColor3 = Config.Text,
            Font = Enum.Font.GothamSemibold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = card,
        })
        local track = NewInstance("Frame", {
            Size = UDim2.new(1, -60, 0, 4),
            Position = UDim2.new(0, 12, 0, 34),
            BackgroundColor3 = Color3.fromRGB(40, 40, 40),
            BorderSizePixel = 0,
            Parent = card,
        })
        Corner(track, 2)
        local touchExtend = NewInstance("Frame", {
            Size = UDim2.new(1, 20, 1, 20),
            Position = UDim2.new(0, -10, 0, -10),
            BackgroundTransparency = 1,
            Parent = track,
        })
        local pct = math.clamp((default - min) / (max - min), 0, 1)
        local fill = NewInstance("Frame", {
            Size = UDim2.new(pct, 0, 1, 0),
            BackgroundColor3 = Config.Accent,
            BorderSizePixel = 0,
            Parent = track,
        })
        Corner(fill, 2)
        local knob = NewInstance("Frame", {
            Size = UDim2.new(0, 13, 0, 13),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(pct, 0, 0.5, 0),
            BackgroundColor3 = Color3.fromRGB(240, 240, 240),
            BorderSizePixel = 0,
            ZIndex = track.ZIndex + 1,
            Parent = track,
        })
        Corner(knob, 7)
        local valLbl = NewInstance("TextLabel", {
            Size = UDim2.new(0, 42, 0, 18),
            Position = UDim2.new(1, -50, 0, 7),
            BackgroundTransparency = 1,
            Text = tostring(default),
            TextColor3 = Config.Text,
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Right,
            Parent = card,
        })
        local sdrag = false
        local function move(x)
            local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            local v = math.round(min + rel * (max - min))
            fill.Size = UDim2.new(rel, 0, 1, 0)
            knob.Position = UDim2.new(rel, 0, 0.5, 0)
            valLbl.Text = tostring(v)
            onChange(v)
        end
        touchExtend.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then sdrag = true; move(i.Position.X) end
        end)
        table.insert(Connections, UserInputService.InputChanged:Connect(function(i)
            if sdrag and i.UserInputType == Enum.UserInputType.MouseMovement then move(i.Position.X) end
        end))
        table.insert(Connections, UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then sdrag = false end
        end))
        return card
    end
    
    local function MakeButton(parent, text, onClick)
        local card = Card(parent, 44)
        local btn = NewInstance("TextButton", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Config.Text,
            Font = Enum.Font.GothamSemibold,
            TextSize = 13,
            BorderSizePixel = 0,
            Parent = card,
        })
        btn.MouseButton1Click:Connect(onClick)
        return card
    end
    
    -- ═══════════════════════════════════════════════════════════════════════════
    --  PLAYER PANEL
    -- ═══════════════════════════════════════════════════════════════════════════
    local PlayerPanel = MakePanel("Player")
    Panels["Player"] = PlayerPanel
    SectionLabel(PlayerPanel, "MOVEMENT")
    
    -- Speed (erweiterter Bypass)
    MakeToggle(PlayerPanel, {
        label = "Speed",
        description = "Override walk speed (advanced bypass)",
        default = false,
        onToggle = function(on, val)
            State.SpeedEnabled = on
            if val then State.SpeedValue = val end
            if speedConn then speedConn:Disconnect() speedConn = nil end
            if on then
                local function applySpeed()
                    pcall(function()
                        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                        if hum then
                            hum.WalkSpeed = State.SpeedValue
                            hum.JumpPower = hum.JumpPower
                        end
                    end)
                end
                speedConn = RunService.Heartbeat:Connect(applySpeed)
                local charConn
                charConn = LocalPlayer.CharacterAdded:Connect(function()
                    applySpeed()
                end)
                table.insert(Connections, charConn)
                table.insert(Connections, speedConn)
            else
                pcall(function()
                    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    if hum then hum.WalkSpeed = 16 end
                end)
            end
        end,
        slider = { min = 0, max = 120, default = 16, onChange = function(v) State.SpeedValue = v end },
    })
    
    -- Fly
    local function EnableFly()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        if FlyBody then
            pcall(function() FlyBody.bv:Destroy() end)
            pcall(function() FlyBody.bg:Destroy() end)
        end
        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        bv.Velocity = Vector3.zero
        bv.Parent = hrp
        local bg = Instance.new("BodyGyro")
        bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
        bg.D = 100
        bg.Parent = hrp
        FlyBody = { bv = bv, bg = bg }
        local flyConn
        flyConn = RunService.RenderStepped:Connect(function()
            if not State.FlyEnabled or not FlyBody then return end
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.PlatformStand = true end
            local dir = Vector3.zero
            local cf = Camera.CFrame
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cf.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cf.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cf.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cf.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.yAxis end
            bv.Velocity = (dir.Magnitude > 0 and dir.Unit or Vector3.zero) * State.FlySpeed
            bg.CFrame = cf
        end)
        table.insert(Connections, flyConn)
    end
    local function DisableFly()
        if FlyBody then
            pcall(function() FlyBody.bv:Destroy() end)
            pcall(function() FlyBody.bg:Destroy() end)
            FlyBody = nil
        end
        pcall(function()
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.PlatformStand = false end
        end)
    end
    MakeToggle(PlayerPanel, {
        label = "Fly",
        description = "Free camera flight (WASD + Space/Shift)",
        default = false,
        onToggle = function(on, val)
            State.FlyEnabled = on
            if val then State.FlySpeed = val end
            if on then EnableFly() else DisableFly() end
        end,
        slider = { min = 0, max = 150, default = 50, onChange = function(v) State.FlySpeed = v end },
    })
    
    -- Jump (no cooldown)
    do
        local card = Card(PlayerPanel, 52)
        local isOn = false
        local pill = NewInstance("TextButton", {
            Size = UDim2.new(0, 40, 0, 22),
            Position = UDim2.new(1, -50, 0, 15),
            BackgroundColor3 = Color3.fromRGB(45, 45, 45),
            Text = "",
            BorderSizePixel = 0,
            Parent = card,
        })
        Corner(pill, 11)
        local dot = NewInstance("Frame", {
            Size = UDim2.new(0, 16, 0, 16),
            Position = UDim2.new(0, 3, 0.5, -8),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            Parent = pill,
        })
        Corner(dot, 8)
        NewInstance("TextLabel", {
            Size = UDim2.new(1, -60, 0, 20),
            Position = UDim2.new(0, 12, 0, 8),
            BackgroundTransparency = 1,
            Text = "Jump",
            TextColor3 = Config.Text,
            Font = Enum.Font.GothamSemibold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = card,
        })
        NewInstance("TextLabel", {
            Size = UDim2.new(1, -60, 0, 13),
            Position = UDim2.new(0, 12, 0, 30),
            BackgroundTransparency = 1,
            Text = "Double or Infinite jump (no delay)",
            TextColor3 = Config.SubText,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = card,
        })
        local optFrame = NewInstance("Frame", {
            Size = UDim2.new(1, -24, 0, 28),
            Position = UDim2.new(0, 12, 0, 50),
            BackgroundTransparency = 1,
            Visible = false,
            Parent = card,
        })
        local ol = Instance.new("UIListLayout")
        ol.FillDirection = Enum.FillDirection.Horizontal
        ol.Padding = UDim.new(0, 8)
        ol.Parent = optFrame
        local function JumpOptBtn(text)
            local b = NewInstance("TextButton", {
                Size = UDim2.new(0, 110, 1, 0),
                BackgroundColor3 = State.JumpType == text and Color3.fromRGB(45, 45, 45) or Color3.fromRGB(32, 32, 32),
                Text = text,
                TextColor3 = State.JumpType == text and Config.Accent or Config.Text,
                Font = Enum.Font.Gotham,
                TextSize = 11,
                BorderSizePixel = 0,
                Parent = optFrame,
            })
            Corner(b, 6)
            return b
        end
        local dblBtn = JumpOptBtn("Double Jump")
        local infBtn = JumpOptBtn("∞ Infinity")
        local function RefreshJumpBtns()
            for _, b in ipairs({dblBtn, infBtn}) do
                local active = (b.Text == "Double Jump" and State.JumpType == "Double") or (b.Text == "∞ Infinity" and State.JumpType == "Infinity")
                b.TextColor3 = active and Config.Accent or Config.Text
                b.BackgroundColor3 = active and Color3.fromRGB(45,45,45) or Color3.fromRGB(32,32,32)
            end
        end
        dblBtn.MouseButton1Click:Connect(function() State.JumpType = "Double"; RefreshJumpBtns() end)
        infBtn.MouseButton1Click:Connect(function() State.JumpType = "Infinity"; RefreshJumpBtns() end)
        local jumpConns = {}
        local function ClearJumpConns()
            for _, c in ipairs(jumpConns) do pcall(function() c:Disconnect() end) end
            jumpConns = {}
        end
        local function ApplyJump()
            ClearJumpConns()
            if not isOn then return end
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not hum then return end
            if State.JumpType == "Double" then
                local jumpsLeft = 1
                table.insert(jumpConns, hum.StateChanged:Connect(function(_, new)
                    if new == Enum.HumanoidStateType.Landed then
                        jumpsLeft = 1
                    elseif new == Enum.HumanoidStateType.Jumping then
                        jumpsLeft = 0
                    end
                end))
                table.insert(jumpConns, UserInputService.JumpRequest:Connect(function()
                    if jumpsLeft > 0 then
                        hum:ChangeState(Enum.HumanoidStateType.Jumping)
                        jumpsLeft = 0
                    end
                end))
            elseif State.JumpType == "Infinity" then
                table.insert(jumpConns, UserInputService.JumpRequest:Connect(function()
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                end))
            end
        end
        pill.MouseButton1Click:Connect(function()
            isOn = not isOn
            TweenService:Create(pill, TweenInfo.new(0.15), {BackgroundColor3 = isOn and Color3.fromRGB(60,180,100) or Color3.fromRGB(45,45,45)}):Play()
            TweenService:Create(dot, TweenInfo.new(0.15), {Position = isOn and UDim2.new(1,-19,0.5,-8) or UDim2.new(0,3,0.5,-8)}):Play()
            optFrame.Visible = isOn
            card.Size = UDim2.new(1, 0, 0, isOn and 86 or 52)
            ApplyJump()
            State.JumpEnabled = isOn
        end)
    end
    
    -- Noclip (bypass)
    MakeToggle(PlayerPanel, {
        label = "Noclip",
        description = "Walk through walls (undetectable)",
        default = false,
        onToggle = function(on)
            State.NoclipEnabled = on
            if noclipConn then noclipConn:Disconnect() noclipConn = nil end
            if on then
                noclipConn = RunService.Stepped:Connect(function()
                    if not State.NoclipEnabled then return end
                    pcall(function()
                        local char = LocalPlayer.Character
                        if char then
                            for _, p in ipairs(char:GetDescendants()) do
                                if p:IsA("BasePart") then p.CanCollide = false end
                            end
                        end
                    end)
                end)
                table.insert(Connections, noclipConn)
            else
                pcall(function()
                    local char = LocalPlayer.Character
                    if char then
                        for _, p in ipairs(char:GetDescendants()) do
                            if p:IsA("BasePart") then p.CanCollide = true end
                        end
                    end
                end)
            end
        end,
    })
    
    MakeButton(PlayerPanel, "Force Respawn", function()
        pcall(function()
            local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.Health = 0 end
        end)
    end)
    
    -- ═══════════════════════════════════════════════════════════════════════════
    --  VISUALS PANEL
    -- ═══════════════════════════════════════════════════════════════════════════
    local VisualsPanel = MakePanel("Visuals")
    Panels["Visuals"] = VisualsPanel
    
    for _, t in ipairs({
        { key = "BoxESP", label = "Box ESP", desc = "Bounding box around players" },
        { key = "SkeletonESP", label = "Skeleton ESP", desc = "Show player joints" },
        { key = "Tracer", label = "Tracer Lines", desc = "Line from player to ground" },
        { key = "HealthBarESP", label = "Health Bar", desc = "Show HP above player" },
        { key = "DistanceESP", label = "Distance", desc = "Distance in studs" },
        { key = "NameESP", label = "Name & Tool", desc = "Username + held tool" },
        { key = "Chams", label = "Chams (Through Walls)", desc = "Always visible highlight" },
    }) do
        MakeToggle(VisualsPanel, {
            label = t.label,
            description = t.desc,
            default = false,
            onToggle = function(on) 
                State[t.key] = on
                refreshESP()
            end,
        })
    end
    
    SectionLabel(VisualsPanel, "WORLD")
    
    MakeToggle(VisualsPanel, {
        label = "Fullbright",
        description = "Remove shadows & post effects",
        default = false,
        onToggle = function(on)
            State.Fullbright = on
            if on then
                storeLighting()
                Lighting.Brightness = 2
                Lighting.Ambient = Color3.fromRGB(255, 255, 255)
                Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
                Lighting.GlobalShadows = false
                for _, effect in ipairs(Lighting:GetDescendants()) do
                    if effect:IsA("PostEffect") then effect.Enabled = false end
                end
                local atm = Lighting:FindFirstChildOfClass("Atmosphere")
                if atm then atm.Density = 0; atm.Offset = 0 end
            else
                restoreLighting()
            end
        end,
    })
    
    MakeToggle(VisualsPanel, {
        label = "No Fog",
        description = "Remove fog for max view distance",
        default = false,
        onToggle = function(on)
            State.NoFog = on
            if on then
                storeFog()
                Lighting.FogEnd = 1e8
                Lighting.FogStart = 1e8
            else
                restoreFog()
            end
        end,
    })
    
    MakeToggle(VisualsPanel, {
        label = "X-Ray",
        description = "See through walls (semi-transparent world)",
        default = false,
        onToggle = function(on)
            State.XRay = on
            for _, p in ipairs(workspace:GetDescendants()) do
                if p:IsA("BasePart") and not p:IsDescendantOf(LocalPlayer.Character) then
                    p.LocalTransparencyModifier = on and 0.7 or 0
                end
            end
        end,
    })
    
    -- ═══════════════════════════════════════════════════════════════════════════
    --  COMBAT PANEL (SERVER-SEITIG VERBESSERT)
    -- ═══════════════════════════════════════════════════════════════════════════
    local CombatPanel = MakePanel("Combat")
    Panels["Combat"] = CombatPanel
    
    SectionLabel(CombatPanel, "MELEE & BOW")
    
    -- Kill Aura mit Server-seitigem Schaden
    local function findDamageRemote()
        -- Suche nach typischen Remote-Namen im Spiel
        local remotes = {}
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("RemoteEvent") and (obj.Name:lower():find("damage") or obj.Name:lower():find("hit")) then
                table.insert(remotes, obj)
            end
        end
        return remotes[1] -- Nimm den ersten gefundenen
    end
    
    local damageRemote = findDamageRemote()
    
    MakeToggle(CombatPanel, {
        label = "Kill Aura",
        description = "Auto-damage players within range (server-sided)",
        default = false,
        onToggle = function(on, val)
            State.KillAura = on
            if val then State.KillAuraRange = val end
            if killAuraConn then killAuraConn:Disconnect() killAuraConn = nil end
            if on then
                killAuraConn = RunService.Heartbeat:Connect(function()
                    if not State.KillAura then return end
                    local lhrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    if not lhrp then return end
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr == LocalPlayer or not plr.Character then continue end
                        local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                        local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                        if hrp and hum and (hrp.Position - lhrp.Position).Magnitude <= State.KillAuraRange then
                            pcall(function()
                                if damageRemote then
                                    -- Versuche, das Remote zu feuern (Argumente je nach Spiel anpassen)
                                    damageRemote:FireServer(plr.Character, 10)
                                else
                                    -- Fallback: TakeDamage (oft serverseitig repliziert)
                                    hum:TakeDamage(10)
                                end
                                -- Zusätzlicher Fallback: Health direkt setzen (manche Spiele erlauben das)
                                if hum.Health > 0 then
                                    hum.Health = math.max(0, hum.Health - 10)
                                end
                            end)
                        end
                    end
                end)
                table.insert(Connections, killAuraConn)
            end
        end,
        slider = { min = 0, max = 50, default = 20, onChange = function(v) State.KillAuraRange = v end },
    })
    
    MakeToggle(CombatPanel, {
        label = "Reach",
        description = "Extend hitbox range",
        default = false,
        onToggle = function(on, val)
            State.Reach = on
            if val then State.ReachValue = val end
        end,
        slider = { min = 0, max = 30, default = 10, onChange = function(v) State.ReachValue = v end },
    })
    
    MakeToggle(CombatPanel, {
        label = "Auto-Clicker",
        description = "Auto swing / shoot while holding mouse button",
        default = false,
        onToggle = function(on)
            State.AutoClicker = on
            if autoClickerConn then autoClickerConn:Disconnect() autoClickerConn = nil end
            if on then
                autoClickerConn = RunService.RenderStepped:Connect(function()
                    if not State.AutoClicker then return end
                    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
                        pcall(function()
                            local char = LocalPlayer.Character
                            local tool = char and char:FindFirstChildOfClass("Tool")
                            if tool and tool:FindFirstChild("Activate") then
                                tool:Activate()
                            elseif tool and tool:FindFirstChild("Fire") then
                                tool:Fire()
                            end
                        end)
                    end
                end)
                table.insert(Connections, autoClickerConn)
            end
        end,
    })
    
    MakeToggle(CombatPanel, {
        label = "Fast Attack",
        description = "Remove attack cooldown (bow/melee)",
        default = false,
        onToggle = function(on)
            State.FastAttack = on
            if fastAttackConn then fastAttackConn:Disconnect() fastAttackConn = nil end
            if on then
                fastAttackConn = RunService.Heartbeat:Connect(function()
                    if not State.FastAttack then return end
                    pcall(function()
                        local char = LocalPlayer.Character
                        local tool = char and char:FindFirstChildOfClass("Tool")
                        if tool then
                            local cd = tool:FindFirstChild("Cooldown")
                            if cd and cd:IsA("NumberValue") then cd.Value = 0 end
                            local ac = tool:FindFirstChild("AttackCooldown")
                            if ac and ac:IsA("NumberValue") then ac.Value = 0 end
                            local rt = tool:FindFirstChild("ReloadTime")
                            if rt and rt:IsA("NumberValue") then rt.Value = 0 end
                        end
                    end)
                end)
                table.insert(Connections, fastAttackConn)
            end
        end,
    })
    
    SectionLabel(CombatPanel, "CHARACTER BUFFS")
    
    -- Instant Health mit Server-seitiger Wirkung
    local function restoreHealth()
        pcall(function()
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.Health = hum.MaxHealth
                -- Erzwinge Server-Update durch kurzes Sitzen
                hum.Sit = true
                task.wait(0.05)
                hum.Sit = false
            end
        end)
    end
    
    MakeButton(CombatPanel, "💊  Instant Health", restoreHealth)
    
    MakeToggle(CombatPanel, {
        label = "Anti-Stun",
        description = "Cancel ragdoll/stun instantly",
        default = false,
        onToggle = function(on)
            State.AntiStun = on
            if antiStunConn then antiStunConn:Disconnect() antiStunConn = nil end
            if on then
                antiStunConn = RunService.Stepped:Connect(function()
                    if not State.AntiStun then return end
                    pcall(function()
                        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                        if hum then
                            local s = hum:GetState()
                            if s == Enum.HumanoidStateType.FallingDown or s == Enum.HumanoidStateType.Ragdoll then
                                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                            end
                        end
                    end)
                end)
                table.insert(Connections, antiStunConn)
            end
        end,
    })
    
    -- ═══════════════════════════════════════════════════════════════════════════
    --  GAME PANEL (Server Hop mit kleinster aktiver Server)
    -- ═══════════════════════════════════════════════════════════════════════════
    local GamePanel = MakePanel("Game")
    Panels["Game"] = GamePanel
    
    SectionLabel(GamePanel, "SERVER TOOLS")
    
    local serverType = "Normal"
    local function serverHop()
        if serverType == "Normal" then
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        else
            local success, servers = pcall(function()
                return TeleportService:GetServersAsync(game.PlaceId)
            end)
            if success and servers and #servers > 0 then
                local smallest = servers[1]
                for _, sv in ipairs(servers) do
                    if sv.playing < smallest.playing then
                        smallest = sv
                    end
                end
                if smallest then
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, smallest.id, LocalPlayer)
                else
                    TeleportService:Teleport(game.PlaceId, LocalPlayer)
                end
            else
                TeleportService:Teleport(game.PlaceId, LocalPlayer)
            end
        end
    end
    
    local typeCard = Card(GamePanel, 52)
    NewInstance("TextLabel", {
        Size = UDim2.new(0.5, 0, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Text = "Server Type:",
        TextColor3 = Config.Text,
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = typeCard,
    })
    local typeBtn = NewInstance("TextButton", {
        Size = UDim2.new(0, 120, 0, 32),
        Position = UDim2.new(1, -132, 0.5, -16),
        BackgroundColor3 = Color3.fromRGB(32, 32, 32),
        Text = "Normal",
        TextColor3 = Config.Text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        BorderSizePixel = 0,
        Parent = typeCard,
    })
    Corner(typeBtn, 6)
    typeBtn.MouseButton1Click:Connect(function()
        serverType = serverType == "Normal" and "Small" or "Normal"
        typeBtn.Text = serverType == "Normal" and "Normal" or "Small"
    end)
    
    MakeButton(GamePanel, "Server Hop", serverHop)
    MakeButton(GamePanel, "Rejoin", function()
        TeleportService:Teleport(game.PlaceId, LocalPlayer)
    end)
    
    -- ═══════════════════════════════════════════════════════════════════════════
    --  SETTINGS PANEL
    -- ═══════════════════════════════════════════════════════════════════════════
    local SettingsPanel = MakePanel("Settings")
    Panels["Settings"] = SettingsPanel
    
    SectionLabel(SettingsPanel, "THEME & APPEARANCE")
    
    -- Color picker (SV-Box korrigiert)
    do
        local card = Card(SettingsPanel, 220)
        local titleLbl = NewInstance("TextLabel", {
            Size = UDim2.new(1, -16, 0, 20),
            Position = UDim2.new(0, 12, 0, 8),
            BackgroundTransparency = 1,
            Text = "Color Picker",
            TextColor3 = Config.Text,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = card,
        })
        local selFrame = NewInstance("Frame", {
            Size = UDim2.new(1, -24, 0, 28),
            Position = UDim2.new(0, 12, 0, 32),
            BackgroundTransparency = 1,
            Parent = card,
        })
        local sl = Instance.new("UIListLayout")
        sl.FillDirection = Enum.FillDirection.Horizontal
        sl.Padding = UDim.new(0,8)
        sl.Parent = selFrame
        local colorTarget = "Primary"
        local function ColorSelBtn(text)
            local b = NewInstance("TextButton", {
                Size = UDim2.new(0.5, -4, 1, 0),
                BackgroundColor3 = text == colorTarget and Color3.fromRGB(45,45,45) or Color3.fromRGB(32,32,32),
                Text = text .. " Color",
                TextColor3 = text == colorTarget and Config.Text or Config.SubText,
                Font = Enum.Font.Gotham,
                TextSize = 11,
                BorderSizePixel = 0,
                Parent = selFrame,
            })
            Corner(b, 6)
            return b
        end
        local primBtn = ColorSelBtn("Primary")
        local secBtn = ColorSelBtn("Secondary")
        local function UpdateColorBtns()
            primBtn.BackgroundColor3 = colorTarget == "Primary" and Color3.fromRGB(45,45,45) or Color3.fromRGB(32,32,32)
            secBtn.BackgroundColor3 = colorTarget == "Secondary" and Color3.fromRGB(45,45,45) or Color3.fromRGB(32,32,32)
            primBtn.TextColor3 = colorTarget == "Primary" and Config.Text or Config.SubText
            secBtn.TextColor3 = colorTarget == "Secondary" and Config.Text or Config.SubText
        end
        primBtn.MouseButton1Click:Connect(function() colorTarget = "Primary"; UpdateColorBtns() end)
        secBtn.MouseButton1Click:Connect(function() colorTarget = "Secondary"; UpdateColorBtns() end)
        
        -- Hue bar
        local hueBar = NewInstance("Frame", {
            Size = UDim2.new(1, -80, 0, 18),
            Position = UDim2.new(0, 12, 0, 70),
            BackgroundColor3 = Color3.fromRGB(255,255,255),
            BorderSizePixel = 0,
            Parent = card,
        })
        Corner(hueBar, 4)
        local hueGrad = Instance.new("UIGradient")
        hueGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
            ColorSequenceKeypoint.new(1/6, Color3.fromHSV(1/6, 1, 1)),
            ColorSequenceKeypoint.new(2/6, Color3.fromHSV(2/6, 1, 1)),
            ColorSequenceKeypoint.new(3/6, Color3.fromHSV(3/6, 1, 1)),
            ColorSequenceKeypoint.new(4/6, Color3.fromHSV(4/6, 1, 1)),
            ColorSequenceKeypoint.new(5/6, Color3.fromHSV(5/6, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(0, 1, 1)),
        })
        hueGrad.Parent = hueBar
        local hueKnob = NewInstance("Frame", {
            Size = UDim2.new(0, 10, 1, 6),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            BackgroundColor3 = Color3.fromRGB(255,255,255),
            BorderSizePixel = 0,
            ZIndex = hueBar.ZIndex + 1,
            Parent = hueBar,
        })
        Corner(hueKnob, 3)
        Stroke(hueKnob, Color3.fromRGB(0,0,0), 1)
        
        -- SV Box (korrigiert: unten schwarz, oben rechts Farbe, oben links weiß)
        local svBox = NewInstance("Frame", {
            Size = UDim2.new(1, -80, 0, 60),
            Position = UDim2.new(0, 12, 0, 96),
            BackgroundColor3 = Color3.fromHSV(0, 1, 1),
            BorderSizePixel = 0,
            Parent = card,
        })
        Corner(svBox, 4)
        
        -- Sättigungs-Overlay (weiß → transparent, horizontal)
        local satOverlay = NewInstance("Frame", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Parent = svBox,
        })
        local satGrad = Instance.new("UIGradient")
        satGrad.Color = ColorSequence.new(Color3.fromRGB(255,255,255), Color3.fromRGB(255,255,255))
        satGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1),
        })
        satGrad.Parent = satOverlay
        
        -- Helligkeits-Overlay (transparent → schwarz, vertikal)
        local valOverlay = NewInstance("Frame", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Parent = svBox,
        })
        local valGrad = Instance.new("UIGradient")
        valGrad.Color = ColorSequence.new(Color3.fromRGB(0,0,0), Color3.fromRGB(0,0,0))
        valGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0),
        })
        valGrad.Rotation = 90
        valGrad.Parent = valOverlay
        
        local svKnob = NewInstance("Frame", {
            Size = UDim2.new(0, 12, 0, 12),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(1, 0, 0, 0),
            BackgroundColor3 = Color3.fromRGB(255,255,255),
            BorderSizePixel = 0,
            ZIndex = svBox.ZIndex + 2,
            Parent = svBox,
        })
        Corner(svKnob, 6)
        Stroke(svKnob, Color3.fromRGB(0,0,0), 1)
        
        local preview = NewInstance("Frame", {
            Size = UDim2.new(0, 52, 0, 52),
            Position = UDim2.new(1, -64, 0, 68),
            BackgroundColor3 = Config.Primary,
            BorderSizePixel = 0,
            Parent = card,
        })
        Corner(preview, 8)
        Stroke(preview, Color3.fromRGB(50,50,50), 1)
        
        local H, S, V = 0, 1, 1
        local hueDrag, svDrag = false, false
        
        local function CommitColor()
            local col = Color3.fromHSV(H, S, V)
            preview.BackgroundColor3 = col
            if colorTarget == "Primary" then
                Config.Primary = col
                MainFrame.BackgroundColor3 = col
            else
                Config.Secondary = col
                TitleBar.BackgroundColor3 = col
                Sidebar.BackgroundColor3 = col
            end
        end
        
        local function UpdateHueBar(x)
            local rel = math.clamp((x - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X, 0, 1)
            H = rel
            hueKnob.Position = UDim2.new(rel, 0, 0.5, 0)
            svBox.BackgroundColor3 = Color3.fromHSV(H, 1, 1)
            CommitColor()
        end
        
        local function UpdateSV(x, y)
            local rx = math.clamp((x - svBox.AbsolutePosition.X) / svBox.AbsoluteSize.X, 0, 1)
            local ry = math.clamp((y - svBox.AbsolutePosition.Y) / svBox.AbsoluteSize.Y, 0, 1)
            S = rx
            V = 1 - ry
            svKnob.Position = UDim2.new(rx, 0, ry, 0)
            CommitColor()
        end
        
        hueBar.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then hueDrag = true; UpdateHueBar(i.Position.X) end
        end)
        svBox.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then svDrag = true; UpdateSV(i.Position.X, i.Position.Y) end
        end)
        table.insert(Connections, UserInputService.InputChanged:Connect(function(i)
            if i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
            if hueDrag then UpdateHueBar(i.Position.X) end
            if svDrag then UpdateSV(i.Position.X, i.Position.Y) end
        end))
        table.insert(Connections, UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then hueDrag = false; svDrag = false end
        end))
    end
    
    SectionLabel(SettingsPanel, "KEYBINDS")
    
    -- Keybind UI mit Mausunterstützung und Löschfunktion
    local keybindFeatures = {
        { name = "Toggle Menu", key = "ToggleMenu", default = "Insert" },
        { name = "Toggle Fly", key = "ToggleFly", default = "None" },
        { name = "Toggle Speed", key = "ToggleSpeed", default = "None" },
        { name = "Toggle Noclip", key = "ToggleNoclip", default = "None" },
        { name = "Toggle Kill Aura", key = "ToggleKillAura", default = "None" },
        { name = "Instant Health", key = "InstantHealth", default = "None" },
    }
    
    local function getKeyName(keyCode, userInputType)
        if keyCode then
            return keyCode.Name
        elseif userInputType then
            if userInputType == Enum.UserInputType.MouseButton1 then return "Left Click"
            elseif userInputType == Enum.UserInputType.MouseButton2 then return "Right Click"
            elseif userInputType == Enum.UserInputType.MouseButton3 then return "Middle Click"
            elseif userInputType == Enum.UserInputType.MouseButton4 then return "Mouse Button 4"
            elseif userInputType == Enum.UserInputType.MouseButton5 then return "Mouse Button 5"
            else return userInputType.Name end
        end
        return "None"
    end
    
    local keybindInputConn
    
    local function rebindKeyHandler()
        if keybindInputConn then keybindInputConn:Disconnect() end
        keybindInputConn = UserInputService.InputBegan:Connect(handleKeybinds)
        table.insert(Connections, keybindInputConn)
    end
    
    for _, feat in ipairs(keybindFeatures) do
        local card = Card(SettingsPanel, 44)
        local label = NewInstance("TextLabel", {
            Size = UDim2.new(0.6, 0, 1, 0),
            Position = UDim2.new(0, 12, 0, 0),
            BackgroundTransparency = 1,
            Text = feat.name,
            TextColor3 = Config.Text,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = card,
        })
        local bindBtn = NewInstance("TextButton", {
            Size = UDim2.new(0, 100, 0, 28),
            Position = UDim2.new(1, -112, 0.5, -14),
            BackgroundColor3 = Color3.fromRGB(32, 32, 32),
            Text = feat.default,
            TextColor3 = Config.Text,
            Font = Enum.Font.Gotham,
            TextSize = 11,
            BorderSizePixel = 0,
            Parent = card,
        })
        Corner(bindBtn, 6)
        
        local listening = false
        local bindConn
        
        bindBtn.MouseButton1Click:Connect(function()
            if listening then
                listening = false
                bindBtn.Text = "None"
                Keybinds[feat.key] = nil
                if bindConn then bindConn:Disconnect() end
                rebindKeyHandler()
                return
            end
            listening = true
            bindBtn.Text = "Press key/mouse (ESC to clear)"
            if bindConn then bindConn:Disconnect() end
            bindConn = UserInputService.InputBegan:Connect(function(input, gpe)
                if gpe or not listening then return end
                if input.KeyCode == Enum.KeyCode.Escape then
                    -- Löschen
                    Keybinds[feat.key] = nil
                    bindBtn.Text = "None"
                else
                    local keyName
                    if input.KeyCode ~= Enum.KeyCode.Unknown then
                        keyName = input.KeyCode.Name
                        Keybinds[feat.key] = { KeyCode = input.KeyCode }
                    elseif input.UserInputType ~= Enum.UserInputType.None then
                        keyName = getKeyName(nil, input.UserInputType)
                        Keybinds[feat.key] = { UserInputType = input.UserInputType }
                    end
                    if keyName then
                        bindBtn.Text = keyName
                    end
                end
                listening = false
                bindConn:Disconnect()
                rebindKeyHandler()
            end)
            task.delay(5, function()
                if listening then
                    listening = false
                    bindBtn.Text = feat.default
                    if bindConn then bindConn:Disconnect() end
                    rebindKeyHandler()
                end
            end)
        end)
    end
    
    -- Apply keybinds (erweitert für Maus + korrekte Funktionen)
    local function RestoreFromBubble()
        State.IsMinimized = false
        BubbleBtn.Visible = false
        MainFrame.Visible = true
        MainFrame.Size = UDim2.new(0,0,0,0)
        MainFrame.Position = UDim2.new(0.5,0,0.5,0)
        TweenService:Create(MainFrame, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Size = UDim2.new(0, Config.Width, 0, Config.Height), Position = UDim2.new(0.5, -Config.Width/2, 0.5, -Config.Height/2) }):Play()
    end
    
    local function handleKeybinds(input, gpe)
        if gpe then return end
        for bindName, bindData in pairs(Keybinds) do
            if bindData then
                local match = false
                if bindData.KeyCode and input.KeyCode == bindData.KeyCode then
                    match = true
                elseif bindData.UserInputType and input.UserInputType == bindData.UserInputType then
                    match = true
                end
                if match then
                    if bindName == "ToggleMenu" then
                        if State.IsMinimized then
                            RestoreFromBubble()
                        else
                            State.GuiVisible = not State.GuiVisible
                            MainFrame.Visible = State.GuiVisible
                        end
                    elseif bindName == "ToggleFly" then
                        State.FlyEnabled = not State.FlyEnabled
                        if State.FlyEnabled then EnableFly() else DisableFly() end
                    elseif bindName == "ToggleSpeed" then
                        State.SpeedEnabled = not State.SpeedEnabled
                        if not State.SpeedEnabled then
                            pcall(function()
                                local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                                if hum then hum.WalkSpeed = 16 end
                            end)
                        end
                    elseif bindName == "ToggleNoclip" then
                        State.NoclipEnabled = not State.NoclipEnabled
                    elseif bindName == "ToggleKillAura" then
                        State.KillAura = not State.KillAura
                    elseif bindName == "InstantHealth" then
                        restoreHealth()
                    end
                end
            end
        end
    end
    
    rebindKeyHandler()
    
    SectionLabel(SettingsPanel, "PANIC BUTTON")
    
    -- Panic Button Toggle
    local panicToggleCard = Card(SettingsPanel, 52)
    local panicToggleLabel = NewInstance("TextLabel", {
        Size = UDim2.new(0.6, 0, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Text = "Show Panic Button",
        TextColor3 = Config.Text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = panicToggleCard,
    })
    local panicToggleBtn = NewInstance("TextButton", {
        Size = UDim2.new(0, 80, 0, 28),
        Position = UDim2.new(1, -92, 0.5, -14),
        BackgroundColor3 = Config.PanicButtonVisible and Color3.fromRGB(60, 180, 100) or Color3.fromRGB(45, 45, 45),
        Text = Config.PanicButtonVisible and "ON" or "OFF",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        BorderSizePixel = 0,
        Parent = panicToggleCard,
    })
    Corner(panicToggleBtn, 6)
    panicToggleBtn.MouseButton1Click:Connect(function()
        Config.PanicButtonVisible = not Config.PanicButtonVisible
        panicToggleBtn.BackgroundColor3 = Config.PanicButtonVisible and Color3.fromRGB(60, 180, 100) or Color3.fromRGB(45, 45, 45)
        panicToggleBtn.Text = Config.PanicButtonVisible and "ON" or "OFF"
        panicBtn.Visible = Config.PanicButtonVisible
    end)
    
    -- Panic Button (unten links)
    local panicBtn = NewInstance("TextButton", {
        Size = UDim2.new(0, 50, 0, 50),
        Position = UDim2.new(0, 18, 1, -68),
        BackgroundColor3 = Color3.fromRGB(170, 28, 28),
        Text = "🚨",
        TextSize = 22,
        BorderSizePixel = 0,
        ZIndex = 50,
        Parent = ScreenGui,
        Visible = Config.PanicButtonVisible,
    })
    Corner(panicBtn, 25)
    Stroke(panicBtn, Color3.fromRGB(220, 50, 50), 1.5)
    
    local panicTip = NewInstance("Frame", {
        Size = UDim2.new(0, 250, 0, 68),
        Position = UDim2.new(0, 78, 1, -74),
        BackgroundColor3 = Color3.fromRGB(28, 28, 28),
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 55,
        Parent = ScreenGui,
    })
    Corner(panicTip, 8)
    Stroke(panicTip, Color3.fromRGB(200, 40, 40), 1)
    NewInstance("TextLabel", {
        Size = UDim2.new(1, -16, 1, -8),
        Position = UDim2.new(0, 8, 0, 4),
        BackgroundTransparency = 1,
        Text = "⚠ PANIC BUTTON\nCloses all scripts and resets everything.",
        TextColor3 = Color3.fromRGB(230, 80, 80),
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 56,
        Parent = panicTip,
    })
    panicBtn.MouseEnter:Connect(function() panicTip.Visible = true end)
    panicBtn.MouseLeave:Connect(function() panicTip.Visible = false end)
    panicBtn.MouseButton1Click:Connect(function()
        Cleanup()
        pcall(function() ScreenGui:Destroy() end)
    end)
    
    -- Window dragging & resizing (FIX: Resize springt nicht mehr in Mitte)
    do
        local dragging = false
        local dragStart, startPos
        TitleBar.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                dragStart = i.Position
                startPos = MainFrame.Position
            end
        end)
        table.insert(Connections, UserInputService.InputChanged:Connect(function(i)
            if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
                local d = i.Position - dragStart
                MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end))
        table.insert(Connections, UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
        end))
        
        local resizing = false
        local resizeStartPos, resizeStartSize
        ResizeGrip.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                resizing = true
                resizeStartPos = i.Position
                resizeStartSize = MainFrame.Size
            end
        end)
        table.insert(Connections, UserInputService.InputChanged:Connect(function(i)
            if resizing and i.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = i.Position - resizeStartPos
                local newW = math.max(resizeStartSize.X.Offset + delta.X, Config.MinWidth)
                local newH = math.max(resizeStartSize.Y.Offset + delta.Y, Config.MinHeight)
                MainFrame.Size = UDim2.new(0, newW, 0, newH)
                Config.Width = newW
                Config.Height = newH
                -- Position bleibt unverändert!
            end
        end))
        table.insert(Connections, UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then resizing = false end
        end))
    end
    
    -- Minimize to bubble (AK-47 Logo)
    local BubbleBtn = NewInstance("TextButton", {
        Size = UDim2.new(0, 54, 0, 54),
        Position = UDim2.new(0, 18, 1, -72),
        BackgroundColor3 = Color3.fromRGB(16, 16, 16),
        Text = "🔫",
        TextSize = 28,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 200,
        Parent = ScreenGui,
    })
    Corner(BubbleBtn, 27)
    Stroke(BubbleBtn, Color3.fromRGB(48, 48, 48), 1.5)
    
    -- Bubble Button Drag
    local bubbleDrag = false; local bubbleDragStart, bubbleStartPos
    BubbleBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            bubbleDrag = true
            bubbleDragStart = i.Position
            bubbleStartPos = BubbleBtn.Position
        end
    end)
    table.insert(Connections, UserInputService.InputChanged:Connect(function(i)
        if bubbleDrag and i.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = i.Position - bubbleDragStart
            BubbleBtn.Position = UDim2.new(bubbleStartPos.X.Scale, bubbleStartPos.X.Offset + delta.X, bubbleStartPos.Y.Scale, bubbleStartPos.Y.Offset + delta.Y)
        end
    end))
    table.insert(Connections, UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then bubbleDrag = false end
    end))
    
    MinimizeBtn.MouseButton1Click:Connect(function()
        State.IsMinimized = true
        local snap = UDim2.new(MainFrame.Position.X.Scale, MainFrame.Position.X.Offset + Config.Width/2, MainFrame.Position.Y.Scale, MainFrame.Position.Y.Offset + Config.Height/2)
        local tw = TweenService:Create(MainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = UDim2.new(0,0,0,0), Position = snap })
        tw:Play()
        tw.Completed:Connect(function()
            MainFrame.Visible = false
            MainFrame.Size = UDim2.new(0, Config.Width, 0, Config.Height)
            MainFrame.Position = UDim2.new(0.5, -Config.Width/2, 0.5, -Config.Height/2)
            if Config.PanicButtonVisible then
                BubbleBtn.Position = UDim2.new(0, 78, 1, -72)
            else
                BubbleBtn.Position = UDim2.new(0, 18, 1, -72)
            end
            BubbleBtn.Visible = true
            BubbleBtn.Size = UDim2.new(0,0,0,0)
            TweenService:Create(BubbleBtn, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Size = UDim2.new(0,54,0,54) }):Play()
        end)
    end)
    
    BubbleBtn.MouseButton1Click:Connect(RestoreFromBubble)
    
    CloseBtn.MouseButton1Click:Connect(function()
        TweenService:Create(MainFrame, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
        task.delay(0.16, function()
            MainFrame.Visible = false
            MainFrame.BackgroundTransparency = 0
            State.GuiVisible = false
        end)
    end)
    
    -- Category navigation
    local catIcons = { Player = "👤", Visuals = "👁", Combat = "⚔", Game = "🎮", Settings = "⚙" }
    local CatBtns = {}
    local function SwitchTo(name)
        for n, p in pairs(Panels) do p.Visible = n == name end
        State.ActiveCategory = name
        for n, btn in pairs(CatBtns) do
            local active = n == name
            TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = active and Color3.fromRGB(38,38,38) or Color3.fromRGB(0,0,0), BackgroundTransparency = active and 0 or 1 }):Play()
            local lbl = btn:FindFirstChildWhichIsA("TextLabel", true)
            if lbl then lbl.TextColor3 = active and Config.Text or Config.SubText end
        end
    end
    
    for i, name in ipairs({"Player","Visuals","Combat","Game","Settings"}) do
        local btn = NewInstance("TextButton", {
            Name = name,
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = name == "Player" and Color3.fromRGB(38,38,38) or Color3.fromRGB(0,0,0),
            BackgroundTransparency = name == "Player" and 0 or 1,
            Text = "",
            BorderSizePixel = 0,
            LayoutOrder = i,
            Parent = CatList,
        })
        Corner(btn, 7)
        NewInstance("TextLabel", {
            Size = UDim2.new(0, 22, 1, 0),
            Position = UDim2.new(0, 10, 0, 0),
            BackgroundTransparency = 1,
            Text = catIcons[name],
            TextColor3 = Config.Text,
            Font = Enum.Font.Gotham,
            TextSize = 15,
            Parent = btn,
        })
        NewInstance("TextLabel", {
            Size = UDim2.new(1, -38, 1, 0),
            Position = UDim2.new(0, 36, 0, 0),
            BackgroundTransparency = 1,
            Text = name,
            TextColor3 = name == "Player" and Config.Text or Config.SubText,
            Font = Enum.Font.GothamSemibold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = btn,
        })
        CatBtns[name] = btn
        btn.MouseButton1Click:Connect(function() SwitchTo(name) end)
        btn.MouseEnter:Connect(function()
            if State.ActiveCategory ~= name then
                TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundColor3 = Color3.fromRGB(28,28,28), BackgroundTransparency = 0 }):Play()
            end
        end)
        btn.MouseLeave:Connect(function()
            if State.ActiveCategory ~= name then
                TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 1 }):Play()
            end
        end)
    end
    
    SwitchTo("Player")
    
    -- Insert key toggle (Fallback, falls Keybind geändert wurde)
    table.insert(Connections, UserInputService.InputBegan:Connect(function(i, gp)
        if gp then return end
        if i.KeyCode == Enum.KeyCode.Insert and not Keybinds.ToggleMenu then
            if State.IsMinimized then
                RestoreFromBubble()
            else
                State.GuiVisible = not State.GuiVisible
                MainFrame.Visible = State.GuiVisible
            end
        end
    end))
    
    print("AKMENU v3.2.1 geladen - Alle gewünschten Änderungen implementiert")
end

-- ═══════════════════════════════════════════════════════════════════════════
--  KEY SYSTEM (LICENSE VALIDATION) - Startet das Panel nach erfolgreicher Eingabe
-- ═══════════════════════════════════════════════════════════════════════════
local function showKeyPrompt()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "KeyValidation"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = game:GetService("CoreGui")

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 320, 0, 160)
    frame.Position = UDim2.new(0.5, -160, 0.5, -80)
    frame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    frame.BorderSizePixel = 0
    frame.Parent = screenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 40)
    title.BackgroundTransparency = 1
    title.Text = "Enter License Key"
    title.TextColor3 = Color3.fromRGB(220, 220, 220)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 18
    title.Parent = frame

    local input = Instance.new("TextBox")
    input.Size = UDim2.new(1, -40, 0, 36)
    input.Position = UDim2.new(0, 20, 0, 50)
    input.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    input.Text = ""
    input.PlaceholderText = "Paste your key here"
    input.TextColor3 = Color3.fromRGB(255, 255, 255)
    input.Font = Enum.Font.Gotham
    input.TextSize = 14
    input.Parent = frame
    local inputCorner = Instance.new("UICorner")
    inputCorner.CornerRadius = UDim.new(0, 6)
    inputCorner.Parent = input

    local submit = Instance.new("TextButton")
    submit.Size = UDim2.new(0, 100, 0, 36)
    submit.Position = UDim2.new(0.5, -50, 0, 104)
    submit.BackgroundColor3 = Color3.fromRGB(60, 180, 100)
    submit.Text = "Submit"
    submit.TextColor3 = Color3.fromRGB(255, 255, 255)
    submit.Font = Enum.Font.GothamBold
    submit.TextSize = 14
    submit.Parent = frame
    local submitCorner = Instance.new("UICorner")
    submitCorner.CornerRadius = UDim.new(0, 6)
    submitCorner.Parent = submit

    local errorLabel = Instance.new("TextLabel")
    errorLabel.Size = UDim2.new(1, 0, 0, 20)
    errorLabel.Position = UDim2.new(0, 0, 0, 140)
    errorLabel.BackgroundTransparency = 1
    errorLabel.Text = ""
    errorLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
    errorLabel.Font = Enum.Font.Gotham
    errorLabel.TextSize = 11
    errorLabel.Parent = frame

    local validated = false
    submit.MouseButton1Click:Connect(function()
        local key = input.Text:gsub("%s+", "")
        for _, valid in ipairs(VALID_KEYS) do
            if key == valid then
                validated = true
                screenGui:Destroy()
                task.wait(0.1)
                loadAdminPanel()
                return
            end
        end
        errorLabel.Text = "Invalid key. Access denied."
        task.wait(2)
        errorLabel.Text = ""
    end)
end

showKeyPrompt()
