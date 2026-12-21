-- Elemental Power Tycoon
-- Client-Side Beta Testing Interface (Gaming Red Edition)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

-- Custom Gaming Red Theme
local GamingRedTheme = {
    TextColor = Color3.fromRGB(245, 240, 240),
    Background = Color3.fromRGB(16, 12, 12),
    Topbar = Color3.fromRGB(28, 14, 14),
    Shadow = Color3.fromRGB(8, 4, 4),

    NotificationBackground = Color3.fromRGB(24, 14, 14),
    NotificationActionsBackground = Color3.fromRGB(210, 45, 45),

    TabBackground = Color3.fromRGB(34, 16, 16),
    TabStroke = Color3.fromRGB(75, 24, 24),
    TabBackgroundSelected = Color3.fromRGB(185, 32, 32),
    TabTextColor = Color3.fromRGB(215, 195, 195),
    SelectedTabTextColor = Color3.fromRGB(255, 255, 255),

    ElementBackground = Color3.fromRGB(26, 16, 16),
    ElementBackgroundHover = Color3.fromRGB(38, 20, 20),
    SecondaryElementBackground = Color3.fromRGB(20, 13, 13),
    ElementStroke = Color3.fromRGB(70, 25, 25),
    SecondaryElementStroke = Color3.fromRGB(52, 20, 20),

    SliderBackground = Color3.fromRGB(55, 22, 22),
    SliderProgress = Color3.fromRGB(210, 38, 38),
    SliderStroke = Color3.fromRGB(235, 65, 65),

    ToggleBackground = Color3.fromRGB(24, 14, 14),
    ToggleEnabled = Color3.fromRGB(220, 40, 40),
    ToggleDisabled = Color3.fromRGB(85, 70, 70),
    ToggleEnabledStroke = Color3.fromRGB(255, 85, 85),
    ToggleDisabledStroke = Color3.fromRGB(60, 45, 45),
    ToggleEnabledOuterStroke = Color3.fromRGB(150, 30, 30),
    ToggleDisabledOuterStroke = Color3.fromRGB(45, 35, 35),

    DropdownSelected = Color3.fromRGB(42, 18, 18),
    DropdownUnselected = Color3.fromRGB(24, 14, 14),

    InputBackground = Color3.fromRGB(22, 13, 13),
    InputStroke = Color3.fromRGB(80, 28, 28),
    PlaceholderColor = Color3.fromRGB(165, 130, 130)
}

local Window = Rayfield:CreateWindow({
    Name = "Elemental Power Tycoon | Admin",
    Icon = 0,
    LoadingTitle = "Beta Testing Tools",
    LoadingSubtitle = "Gaming Red Edition",
    ConfigurationSaving = {
        Enabled = false
    },
    Theme = GamingRedTheme
})

-- Centralized State
local State = {
    WalkSpeedEnabled = false,
    WalkSpeedValue = 16,
    JumpOverrideEnabled = false,
    JumpPowerValue = 50,
    AirJumpEnabled = false,
    InvincibilityEnabled = false,

    ESPEnabled = false,
    ESPShowBodyHighlight = true,
    ESPShowBoxFrame = true,

    AimLockEnabled = false,
    AimLockTriggerMode = "Always Active", -- "Always Active" | "Hold Shift / Right-Click"
    AimLockPart = "HumanoidRootPart",     -- "HumanoidRootPart" | "Head"
    ShiftAimRotateCharacter = true,
    LockedTargetPlayer = nil,

    CameraFOVEnabled = false,
    CameraFOVValue = 70,
    MockHudPreviewEnabled = false,
    SuppressNotifications = false,
    Destroyed = false
}

local Defaults = {
    WalkSpeed = 16,
    JumpPower = 50,
    JumpHeight = 7.2,
    FieldOfView = (Workspace.CurrentCamera and Workspace.CurrentCamera.FieldOfView) or 70
}

-- Connection & Object Registries (Prevents Duplicate Connections)
local Connections = {
    Global = {},
    Character = {},
    ESPPlayers = {},
    TargetRoster = {}
}

local StatusLabels = {}
local Controls = {}
local DropdownOptionMap = {}
local ESPContainer = nil

-- Notification Helper
local function notify(title, content, duration)
    if State.Destroyed or State.SuppressNotifications then
        return
    end
    pcall(function()
        Rayfield:Notify({
            Title = title,
            Content = content,
            Duration = duration or 3.5
        })
    end)
end

-- Safe Accessors
local function getCharacter(player)
    player = player or LocalPlayer
    if State.Destroyed or not player then
        return nil
    end
    local character = player.Character
    if character and character:IsDescendantOf(game) then
        return character
    end
    return nil
end

local function getHumanoid(character)
    character = character or getCharacter(LocalPlayer)
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
end

local function getAliveHumanoid(character)
    local humanoid = getHumanoid(character)
    if humanoid and humanoid.Health > 0 and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
        return humanoid
    end
    return nil
end

local function getCamera()
    return Workspace.CurrentCamera
end

-- Connection Management Helpers
local function clearCharacterConnections()
    for _, conn in ipairs(Connections.Character) do
        if conn and conn.Connected then
            conn:Disconnect()
        end
    end
    table.clear(Connections.Character)
end

local function addCharacterConnection(conn)
    if conn then
        table.insert(Connections.Character, conn)
    end
end

local function setGlobalConnection(key, conn)
    local existing = Connections.Global[key]
    if existing and existing.Connected then
        existing:Disconnect()
    end
    Connections.Global[key] = conn
end

local function clearESPConnections()
    for player, list in pairs(Connections.ESPPlayers) do
        for _, conn in ipairs(list) do
            if conn and conn.Connected then
                conn:Disconnect()
            end
        end
        Connections.ESPPlayers[player] = nil
    end
end

local function clearTargetRosterConnections()
    for player, list in pairs(Connections.TargetRoster) do
        for _, conn in ipairs(list) do
            if conn and conn.Connected then
                conn:Disconnect()
            end
        end
        Connections.TargetRoster[player] = nil
    end
end

local function disconnectAllConnections()
    clearCharacterConnections()
    clearESPConnections()
    clearTargetRosterConnections()
    for key, conn in pairs(Connections.Global) do
        if conn and conn.Connected then
            conn:Disconnect()
        end
        Connections.Global[key] = nil
    end
    pcall(function()
        RunService:UnbindFromRenderStep("EPT_AimLock")
    end)
end

-- Safe Label Updater
local function setLabelText(label, text)
    if State.Destroyed or not label then
        return
    end
    pcall(function()
        label:Set(text)
    end)
end

-- ============================================================================
-- Tycoon / Elemental Power Detection
-- ============================================================================

local function getPlayerTycoonPower(player)
    if not player then
        return "Unknown"
    end

    -- 1. Check player Attributes (Element, Power, Tycoon, etc.)
    for _, attrName in ipairs({ "Element", "Power", "Tycoon", "ElementalPower", "Class" }) do
        local val = player:GetAttribute(attrName)
        if val ~= nil and tostring(val) ~= "" then
            return tostring(val)
        end
    end

    -- 2. Check leaderstats or common player data folders
    for _, folderName in ipairs({ "leaderstats", "Stats", "Data", "PlayerData" }) do
        local folder = player:FindFirstChild(folderName)
        if folder then
            for _, statName in ipairs({ "Element", "Power", "Tycoon", "ElementalPower", "Class" }) do
                local stat = folder:FindFirstChild(statName)
                if stat and stat:IsA("ValueBase") and tostring(stat.Value) ~= "" then
                    return tostring(stat.Value)
                end
            end
        end
    end

    -- 3. Check Workspace Tycoons / Bases / Plots for ownership
    local tycoonContainers = {
        Workspace:FindFirstChild("Tycoons"),
        Workspace:FindFirstChild("Bases"),
        Workspace:FindFirstChild("Plots"),
        Workspace
    }

    for _, container in ipairs(tycoonContainers) do
        if container then
            for _, model in ipairs(container:GetChildren()) do
                if model:IsA("Model") or model:IsA("Folder") then
                    local ownerObj = model:FindFirstChild("Owner")
                        or model:FindFirstChild("OwnerValue")
                        or model:FindFirstChild("Player")
                    local matched = false

                    if ownerObj and ownerObj:IsA("ObjectValue") and ownerObj.Value == player then
                        matched = true
                    elseif ownerObj and ownerObj:IsA("StringValue")
                        and (ownerObj.Value == player.Name or ownerObj.Value == tostring(player.UserId)) then
                        matched = true
                    elseif ownerObj and ownerObj:IsA("IntValue") and ownerObj.Value == player.UserId then
                        matched = true
                    end

                    local attrOwner = model:GetAttribute("Owner") or model:GetAttribute("OwnerUserId")
                    if attrOwner == player.Name or attrOwner == player.UserId then
                        matched = true
                    end

                    if matched then
                        local elemAttr = model:GetAttribute("Element") or model:GetAttribute("Power")
                        if elemAttr and tostring(elemAttr) ~= "" then
                            return tostring(elemAttr)
                        end
                        return model.Name
                    end
                end
            end
        end
    end

    -- 4. Check Team name (many Elemental Tycoon places assign teams per element)
    if player.Team and player.Team.Name ~= "" then
        local tName = player.Team.Name
        local lower = string.lower(tName)
        if lower ~= "neutral" and lower ~= "lobby" and lower ~= "choosing" and lower ~= "spectators" then
            return tName
        end
    end

    return "Unclaimed / None"
end

local function formatPlayerOption(player)
    local power = getPlayerTycoonPower(player)
    return string.format("%s [%s]", player.Name, power)
end

-- ============================================================================
-- Live Status Indicators
-- ============================================================================

local function refreshStatusIndicators()
    if State.Destroyed then
        return
    end

    local character = getCharacter(LocalPlayer)
    local humanoid = getHumanoid(character)

    if not character then
        setLabelText(StatusLabels.Character, "Character: [UNAVAILABLE / RESPAWNING]")
        setLabelText(StatusLabels.Health, "Health: Unavailable")
    elseif not humanoid then
        setLabelText(StatusLabels.Character, "Character: Loaded (Waiting for Humanoid)")
        setLabelText(StatusLabels.Health, "Health: Unavailable")
    elseif humanoid.Health <= 0 then
        setLabelText(StatusLabels.Character, "Character: [DEAD / RESPAWNING]")
        setLabelText(StatusLabels.Health, "Health: 0 / " .. string.format("%.0f", humanoid.MaxHealth))
    else
        setLabelText(StatusLabels.Character, "Character: [READY]")
        setLabelText(
            StatusLabels.Health,
            string.format("Health: %.0f / %.0f", humanoid.Health, humanoid.MaxHealth)
        )
    end

    setLabelText(
        StatusLabels.Invincibility,
        State.InvincibilityEnabled
            and "Invincibility (Client Guard): [ON]"
            or "Invincibility (Client Guard): [OFF]"
    )

    local espCount = 0
    if ESPContainer then
        for _, child in ipairs(ESPContainer:GetChildren()) do
            if child:IsA("Folder") then
                espCount += 1
            end
        end
    end
    setLabelText(
        StatusLabels.ESP,
        State.ESPEnabled
            and string.format("Player Box ESP: [ON] (%d Tracked)", espCount)
            or "Player Box ESP: [OFF]"
    )

    local targetName = (State.LockedTargetPlayer and State.LockedTargetPlayer.Parent)
        and formatPlayerOption(State.LockedTargetPlayer)
        or "None"
    setLabelText(
        StatusLabels.AimLock,
        State.AimLockEnabled
            and string.format("Camera Aim Lock: [ON] -> %s", targetName)
            or string.format("Camera Aim Lock: [OFF] (Target: %s)", targetName)
    )

    setLabelText(
        StatusLabels.WalkSpeed,
        State.WalkSpeedEnabled
            and ("WalkSpeed Override: [ON] (" .. tostring(State.WalkSpeedValue) .. " Studs/s)")
            or "WalkSpeed Override: [OFF]"
    )

    setLabelText(
        StatusLabels.Jump,
        State.JumpOverrideEnabled
            and ("Jump Override: [ON] (" .. tostring(State.JumpPowerValue) .. " Power)")
            or "Jump Override: [OFF]"
    )

    setLabelText(
        StatusLabels.AirJump,
        State.AirJumpEnabled
            and "Air-Jump Test (Client): [ON]"
            or "Air-Jump Test (Client): [OFF]"
    )

    setLabelText(
        StatusLabels.CameraFOV,
        State.CameraFOVEnabled
            and ("Camera FOV Override: [ON] (" .. tostring(State.CameraFOVValue) .. " deg)")
            or "Camera FOV Override: [OFF]"
    )
end

-- ============================================================================
-- Client Character Controls (WalkSpeed, Jump, Invincibility, Camera FOV)
-- ============================================================================

local function captureHumanoidDefaults(humanoid)
    if not humanoid then
        return
    end
    Defaults.WalkSpeed = humanoid.WalkSpeed
    Defaults.JumpPower = humanoid.JumpPower
    Defaults.JumpHeight = humanoid.JumpHeight
end

local function applyWalkSpeed(targetHumanoid)
    local humanoid = targetHumanoid or getAliveHumanoid()
    if not humanoid then
        return false
    end
    humanoid.WalkSpeed = State.WalkSpeedEnabled and State.WalkSpeedValue or Defaults.WalkSpeed
    return true
end

local function applyJumpOverride(targetHumanoid)
    local humanoid = targetHumanoid or getAliveHumanoid()
    if not humanoid then
        return false
    end

    if State.JumpOverrideEnabled then
        if humanoid.UseJumpPower then
            humanoid.JumpPower = State.JumpPowerValue
        else
            humanoid.JumpHeight = math.max(0, Defaults.JumpHeight * (State.JumpPowerValue / 50))
        end
    else
        if humanoid.UseJumpPower then
            humanoid.JumpPower = Defaults.JumpPower
        else
            humanoid.JumpHeight = Defaults.JumpHeight
        end
    end
    return true
end

local function applyInvincibility(targetCharacter, targetHumanoid)
    local character = targetCharacter or getCharacter(LocalPlayer)
    local humanoid = targetHumanoid or getHumanoid(character)
    if not character or not humanoid then
        return false
    end

    local existingFF = character:FindFirstChild("EPT_ClientForceField")

    if State.InvincibilityEnabled then
        if not existingFF then
            local ff = Instance.new("ForceField")
            ff.Name = "EPT_ClientForceField"
            ff.Visible = true
            ff.Parent = character
        end
        pcall(function()
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
        end)
        if humanoid.Health < humanoid.MaxHealth and humanoid.MaxHealth > 0 then
            humanoid.Health = humanoid.MaxHealth
        end
    else
        if existingFF then
            existingFF:Destroy()
        end
        pcall(function()
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
        end)
    end

    return true
end

local function applyCameraFOV()
    local camera = getCamera()
    if not camera then
        return false
    end
    camera.FieldOfView = State.CameraFOVEnabled and State.CameraFOVValue or Defaults.FieldOfView
    return true
end

-- ============================================================================
-- Player Box ESP System (Body Highlight + 3D Box, Zero Tracer Lines)
-- ============================================================================

local function ensureESPContainer()
    if ESPContainer and ESPContainer.Parent then
        return ESPContainer
    end

    local folder = Instance.new("Folder")
    folder.Name = "EPT_ESP_Container"

    local okCore = pcall(function()
        folder.Parent = game:GetService("CoreGui")
    end)

    if not okCore or not folder.Parent then
        local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            or LocalPlayer:WaitForChild("PlayerGui", 5)
        if playerGui then
            local gui = playerGui:FindFirstChild("EPT_ESP_Gui")
            if not gui then
                gui = Instance.new("ScreenGui")
                gui.Name = "EPT_ESP_Gui"
                gui.ResetOnSpawn = false
                gui.IgnoreGuiInset = true
                gui.Parent = playerGui
            end
            folder.Parent = gui
        end
    end

    ESPContainer = folder
    return ESPContainer
end

local function removePlayerESP(player)
    if ESPContainer then
        local entry = ESPContainer:FindFirstChild(player.Name)
        if entry then
            entry:Destroy()
        end
    end
end

local function applyPlayerESP(player, character)
    if State.Destroyed or not State.ESPEnabled or not player or player == LocalPlayer then
        return
    end

    local container = ensureESPContainer()
    if not container then
        return
    end

    removePlayerESP(player)

    if not character or not character:IsDescendantOf(game) then
        return
    end

    local playerFolder = Instance.new("Folder")
    playerFolder.Name = player.Name
    playerFolder.Parent = container

    -- Body Highlight (AlwaysOnTop, no lines)
    if State.ESPShowBodyHighlight then
        local highlight = Instance.new("Highlight")
        highlight.Name = "BodyHighlight"
        highlight.Adornee = character
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.FillColor = Color3.fromRGB(220, 40, 40)
        highlight.FillTransparency = 0.65
        highlight.OutlineColor = Color3.fromRGB(255, 95, 95)
        highlight.OutlineTransparency = 0
        highlight.Parent = playerFolder
    end

    -- 3D Box Around Body (No tracer lines)
    if State.ESPShowBoxFrame then
        local box = Instance.new("SelectionBox")
        box.Name = "BodyBox"
        box.Adornee = character
        box.Color3 = Color3.fromRGB(255, 65, 65)
        box.LineThickness = 0.045
        box.SurfaceColor3 = Color3.fromRGB(220, 40, 40)
        box.SurfaceTransparency = 0.9
        box.Parent = playerFolder
    end
end

local function bindPlayerESP(player)
    if State.Destroyed or not State.ESPEnabled or player == LocalPlayer then
        return
    end

    if Connections.ESPPlayers[player] then
        for _, conn in ipairs(Connections.ESPPlayers[player]) do
            if conn and conn.Connected then
                conn:Disconnect()
            end
        end
    end
    Connections.ESPPlayers[player] = {}

    local function addConn(conn)
        table.insert(Connections.ESPPlayers[player], conn)
    end

    if player.Character then
        applyPlayerESP(player, player.Character)
    end

    addConn(player.CharacterAdded:Connect(function(newChar)
        if State.Destroyed or not State.ESPEnabled then
            return
        end
        newChar:WaitForChild("HumanoidRootPart", 5)
        if State.Destroyed or not State.ESPEnabled then
            return
        end
        applyPlayerESP(player, newChar)
        refreshStatusIndicators()
    end))

    addConn(player.CharacterRemoving:Connect(function()
        removePlayerESP(player)
        refreshStatusIndicators()
    end))
end

local function setESPEnabled(enabled)
    State.ESPEnabled = enabled
    clearESPConnections()

    if enabled then
        ensureESPContainer()
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                bindPlayerESP(player)
            end
        end
    else
        if ESPContainer then
            ESPContainer:Destroy()
            ESPContainer = nil
        end
    end

    refreshStatusIndicators()
end

-- ============================================================================
-- Target Roster & Dropdown Refresh + Aim Lock-On
-- ============================================================================

local function refreshTargetDropdown()
    if State.Destroyed then
        return
    end

    table.clear(DropdownOptionMap)
    local options = { "None (Cleared)" }
    local activeOptionText = "None (Cleared)"

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local optionText = formatPlayerOption(player)
            table.insert(options, optionText)
            DropdownOptionMap[optionText] = player
            if State.LockedTargetPlayer == player then
                activeOptionText = optionText
            end
        end
    end

    if State.LockedTargetPlayer and not State.LockedTargetPlayer:IsDescendantOf(Players) then
        State.LockedTargetPlayer = nil
        activeOptionText = "None (Cleared)"
    end

    if Controls.TargetDropdown then
        pcall(function()
            Controls.TargetDropdown:Refresh(options)
        end)
        pcall(function()
            Controls.TargetDropdown:Set({ activeOptionText })
        end)
    end

    refreshStatusIndicators()
end

local function trackPlayerForRoster(player)
    if player == LocalPlayer then
        return
    end

    if Connections.TargetRoster[player] then
        for _, conn in ipairs(Connections.TargetRoster[player]) do
            if conn and conn.Connected then
                conn:Disconnect()
            end
        end
    end
    Connections.TargetRoster[player] = {}

    table.insert(
        Connections.TargetRoster[player],
        player:GetPropertyChangedSignal("Team"):Connect(function()
            if not State.Destroyed then
                refreshTargetDropdown()
            end
        end)
    )
end

local function isAimLockTriggerActive()
    if State.AimLockTriggerMode == "Always Active" then
        return true
    end
    return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
        or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
        or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
end

local function bindAimLockStep()
    pcall(function()
        RunService:UnbindFromRenderStep("EPT_AimLock")
    end)

    RunService:BindToRenderStep("EPT_AimLock", Enum.RenderPriority.Camera.Value + 1, function()
        if State.Destroyed or not State.AimLockEnabled then
            return
        end

        if not isAimLockTriggerActive() then
            return
        end

        local targetPlayer = State.LockedTargetPlayer
        if not targetPlayer or not targetPlayer:IsDescendantOf(Players) then
            return
        end

        local targetChar = getCharacter(targetPlayer)
        local targetHumanoid = getAliveHumanoid(targetChar)
        if not targetChar or not targetHumanoid then
            return
        end

        local targetPart = targetChar:FindFirstChild(State.AimLockPart)
            or targetChar:FindFirstChild("HumanoidRootPart")
            or targetChar:FindFirstChild("Head")

        if not targetPart or not targetPart:IsA("BasePart") then
            return
        end

        local camera = getCamera()
        if not camera then
            return
        end

        local camPos = camera.CFrame.Position
        local targetPos = targetPart.Position
        if (targetPos - camPos).Magnitude > 0.05 then
            camera.CFrame = CFrame.lookAt(camPos, targetPos)
        end

        -- Shift-Aim Character Facing
        if State.ShiftAimRotateCharacter then
            local myChar = getCharacter(LocalPlayer)
            local myHumanoid = getAliveHumanoid(myChar)
            local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
            if myHumanoid and myRoot and myRoot:IsA("BasePart") then
                local flatTarget = Vector3.new(targetPos.X, myRoot.Position.Y, targetPos.Z)
                if (flatTarget - myRoot.Position).Magnitude > 0.1 then
                    myRoot.CFrame = CFrame.lookAt(myRoot.Position, flatTarget)
                end
            end
        end
    end)
end

-- ============================================================================
-- Local Character Lifecycle (Zero Duplicate Connections on Respawn)
-- ============================================================================

local function bindCharacter(character, isInitialSync)
    if State.Destroyed or not character then
        return
    end

    clearCharacterConnections()
    refreshStatusIndicators()

    local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
    if State.Destroyed or not character:IsDescendantOf(game) or character ~= LocalPlayer.Character then
        return
    end

    if not humanoid then
        refreshStatusIndicators()
        notify("Character Warning", "Humanoid did not load within timeout.", 4)
        return
    end

    captureHumanoidDefaults(humanoid)

    local reapplied = {}
    if State.WalkSpeedEnabled and applyWalkSpeed(humanoid) then
        table.insert(reapplied, "WalkSpeed (" .. tostring(State.WalkSpeedValue) .. ")")
    end
    if State.JumpOverrideEnabled and applyJumpOverride(humanoid) then
        table.insert(reapplied, "Jump (" .. tostring(State.JumpPowerValue) .. ")")
    end
    if State.InvincibilityEnabled and applyInvincibility(character, humanoid) then
        table.insert(reapplied, "Invincibility (Client)")
    end

    addCharacterConnection(humanoid.HealthChanged:Connect(function()
        if State.InvincibilityEnabled and humanoid.MaxHealth > 0 and humanoid.Health < humanoid.MaxHealth then
            humanoid.Health = humanoid.MaxHealth
        end
        refreshStatusIndicators()
    end))

    addCharacterConnection(humanoid.Died:Connect(function()
        refreshStatusIndicators()
        notify("Character Died", "Active client overrides will refresh after respawn.", 3)
    end))

    refreshStatusIndicators()

    if not isInitialSync then
        if #reapplied > 0 then
            notify(
                "Character Respawned",
                "Refreshed active controls: " .. table.concat(reapplied, ", "),
                4
            )
        else
            notify("Character Respawned", "Character and Humanoid ready.", 3)
        end
    end
end

local function resetAllControls()
    State.SuppressNotifications = true

    if Controls.InvincibilityToggle then Controls.InvincibilityToggle:Set(false) end
    if Controls.ESPToggle then Controls.ESPToggle:Set(false) end
    if Controls.AimLockToggle then Controls.AimLockToggle:Set(false) end
    if Controls.WalkSpeedToggle then Controls.WalkSpeedToggle:Set(false) end
    if Controls.JumpToggle then Controls.JumpToggle:Set(false) end
    if Controls.AirJumpToggle then Controls.AirJumpToggle:Set(false) end
    if Controls.FOVToggle then Controls.FOVToggle:Set(false) end
    if Controls.MockToggle then Controls.MockToggle:Set(false) end

    State.LockedTargetPlayer = nil
    refreshTargetDropdown()

    State.SuppressNotifications = false
    refreshStatusIndicators()
    notify("Defaults Restored", "All toggles are now OFF and defaults restored.", 4)
end

-- ============================================================================
-- Rayfield UI Tabs & Controls (Preserving Original PlayerTab Structure)
-- ============================================================================

local PlayerTab = Window:CreateTab("Player", "user")
local TestingSection = PlayerTab:CreateSection("Player Testing")

PlayerTab:CreateButton({
    Name = "Refresh Character Status",
    Callback = function()
        if State.Destroyed then return end
        local character = getCharacter(LocalPlayer)
        local humanoid = getHumanoid(character)
        refreshStatusIndicators()

        if character and humanoid and humanoid.Health > 0 then
            notify("Character Status", "Character and Humanoid are loaded and alive.", 3)
        elseif character and humanoid then
            notify("Character Status", "Character loaded, but Humanoid is currently dead.", 3)
        elseif character then
            notify("Character Status", "Character model exists, waiting for Humanoid.", 3)
        else
            notify("Character Status", "Character is not loaded.", 3)
        end
    end
})

PlayerTab:CreateButton({
    Name = "Show Player Information",
    Callback = function()
        if State.Destroyed then return end
        local ok, pingSec = pcall(function()
            return LocalPlayer:GetNetworkPing()
        end)
        local pingText = ok and (tostring(math.floor(pingSec * 1000)) .. " ms") or "N/A"
        local powerText = getPlayerTycoonPower(LocalPlayer)

        notify(
            "Player Information",
            string.format(
                "Username: %s\nDisplay: %s\nTycoon/Power: %s\nPing: %s",
                LocalPlayer.Name,
                LocalPlayer.DisplayName,
                powerText,
                pingText
            ),
            4.5
        )
    end
})

PlayerTab:CreateButton({
    Name = "Recheck Character",
    Callback = function()
        if State.Destroyed then return end
        local character = getCharacter(LocalPlayer)
        if not character then
            refreshStatusIndicators()
            notify("Character Unavailable", "Cannot check health: character is not spawned.", 3.5)
            return
        end

        local humanoid = getHumanoid(character)
        if not humanoid then
            refreshStatusIndicators()
            notify("Humanoid Unavailable", "Character has no Humanoid right now.", 3.5)
            return
        end

        refreshStatusIndicators()
        notify(
            "Health Information",
            string.format(
                "Health: %.1f / %.1f\nState: %s",
                humanoid.Health,
                humanoid.MaxHealth,
                humanoid:GetState().Name
            ),
            4
        )
    end
})

local StatusSection = PlayerTab:CreateSection("Live ON/OFF Indicators")

StatusLabels.Character = PlayerTab:CreateLabel("Character: Checking...")
StatusLabels.Health = PlayerTab:CreateLabel("Health: Checking...")
StatusLabels.Invincibility = PlayerTab:CreateLabel("Invincibility (Client Guard): [OFF]")
StatusLabels.ESP = PlayerTab:CreateLabel("Player Box ESP: [OFF]")
StatusLabels.AimLock = PlayerTab:CreateLabel("Camera Aim Lock: [OFF] (Target: None)")
StatusLabels.WalkSpeed = PlayerTab:CreateLabel("WalkSpeed Override: [OFF]")
StatusLabels.Jump = PlayerTab:CreateLabel("Jump Override: [OFF]")
StatusLabels.AirJump = PlayerTab:CreateLabel("Air-Jump Test (Client): [OFF]")
StatusLabels.CameraFOV = PlayerTab:CreateLabel("Camera FOV Override: [OFF]")

local ProtectionSection = PlayerTab:CreateSection("Invincibility Toggle")

Controls.InvincibilityToggle = PlayerTab:CreateToggle({
    Name = "Invincibility (Client Guard)",
    CurrentValue = false,
    Flag = "InvincibilityToggle",
    Callback = function(Value)
        if State.Destroyed then return end
        State.InvincibilityEnabled = Value
        local applied = applyInvincibility()
        refreshStatusIndicators()

        if Value then
            if applied then
                notify(
                    "Invincibility: ON (Client)",
                    "Local ForceField + health lock active. Note: Server-authoritative damage checks remain server-controlled.",
                    4.5
                )
            else
                notify(
                    "Invincibility: ON (Queued)",
                    "Character/Humanoid unavailable; will apply automatically upon respawn.",
                    3.5
                )
            end
        else
            notify("Invincibility: OFF", "Local ForceField and health lock removed.", 3)
        end
    end
})

local MovementSection = PlayerTab:CreateSection("Client-Side Movement Testing")

Controls.WalkSpeedToggle = PlayerTab:CreateToggle({
    Name = "Custom WalkSpeed Override",
    CurrentValue = false,
    Flag = "WalkSpeedToggle",
    Callback = function(Value)
        if State.Destroyed then return end
        State.WalkSpeedEnabled = Value
        local applied = applyWalkSpeed()
        refreshStatusIndicators()

        if Value then
            if applied then
                notify("WalkSpeed: ON", "WalkSpeed set to " .. tostring(State.WalkSpeedValue) .. " Studs/s.", 3)
            else
                notify("WalkSpeed: ON (Queued)", "Humanoid unavailable; will apply on respawn.", 3.5)
            end
        else
            notify("WalkSpeed: OFF", applied and "Restored baseline WalkSpeed." or "Override disabled.", 3)
        end
    end
})

PlayerTab:CreateSlider({
    Name = "WalkSpeed Value",
    Range = {16, 120},
    Increment = 1,
    Suffix = " Studs/s",
    CurrentValue = 16,
    Flag = "WalkSpeedSlider",
    Callback = function(Value)
        if State.Destroyed then return end
        State.WalkSpeedValue = Value
        if State.WalkSpeedEnabled then
            applyWalkSpeed()
            refreshStatusIndicators()
        end
    end
})

Controls.JumpToggle = PlayerTab:CreateToggle({
    Name = "Custom Jump Power Override",
    CurrentValue = false,
    Flag = "JumpToggle",
    Callback = function(Value)
        if State.Destroyed then return end
        State.JumpOverrideEnabled = Value
        local applied = applyJumpOverride()
        refreshStatusIndicators()

        if Value then
            if applied then
                notify("Jump Override: ON", "Jump power set to " .. tostring(State.JumpPowerValue) .. ".", 3)
            else
                notify("Jump Override: ON (Queued)", "Humanoid unavailable; will apply on respawn.", 3.5)
            end
        else
            notify("Jump Override: OFF", applied and "Restored baseline jump settings." or "Override disabled.", 3)
        end
    end
})

PlayerTab:CreateSlider({
    Name = "Jump Power Value",
    Range = {50, 200},
    Increment = 5,
    Suffix = " Power",
    CurrentValue = 50,
    Flag = "JumpPowerSlider",
    Callback = function(Value)
        if State.Destroyed then return end
        State.JumpPowerValue = Value
        if State.JumpOverrideEnabled then
            applyJumpOverride()
            refreshStatusIndicators()
        end
    end
})

Controls.AirJumpToggle = PlayerTab:CreateToggle({
    Name = "Air-Jump Testing (Client-Side)",
    CurrentValue = false,
    Flag = "AirJumpToggle",
    Callback = function(Value)
        if State.Destroyed then return end
        State.AirJumpEnabled = Value
        refreshStatusIndicators()
        notify(
            Value and "Air-Jump: ON" or "Air-Jump: OFF",
            Value and "Client-side multi-jump test enabled." or "Client-side multi-jump test disabled.",
            3
        )
    end
})

-- ============================================================================
-- Tab 2: ESP & Target Lock-On (Box ESP + Tycoon/Power Player Dropdown)
-- ============================================================================

local CombatTab = Window:CreateTab("ESP & Target", "crosshair")
local ESPSection = CombatTab:CreateSection("Player Body Box ESP (No Lines)")

Controls.ESPToggle = CombatTab:CreateToggle({
    Name = "Player Box ESP",
    CurrentValue = false,
    Flag = "PlayerBoxESPToggle",
    Callback = function(Value)
        if State.Destroyed then return end
        setESPEnabled(Value)
        notify(
            Value and "Player Box ESP: ON" or "Player Box ESP: OFF",
            Value and "Highlighting player bodies with 3D boxes (no tracer lines)." or "All ESP highlights removed.",
            3.5
        )
    end
})

CombatTab:CreateDropdown({
    Name = "ESP Box Display Style",
    Options = { "Body Highlight + 3D Box", "3D Box Only", "Body Highlight Only" },
    CurrentOption = { "Body Highlight + 3D Box" },
    MultipleOptions = false,
    Flag = "ESPStyleDropdown",
    Callback = function(Option)
        if State.Destroyed then return end
        local choice = type(Option) == "table" and Option[1] or Option
        if choice == "3D Box Only" then
            State.ESPShowBodyHighlight = false
            State.ESPShowBoxFrame = true
        elseif choice == "Body Highlight Only" then
            State.ESPShowBodyHighlight = true
            State.ESPShowBoxFrame = false
        else
            State.ESPShowBodyHighlight = true
            State.ESPShowBoxFrame = true
        end

        if State.ESPEnabled then
            setESPEnabled(true)
        end
    end
})

local RosterSection = CombatTab:CreateSection("Players & Tycoon/Power Roster")

CombatTab:CreateButton({
    Name = "Show All Players & Powers",
    Callback = function()
        if State.Destroyed then return end
        local lines = {}
        for _, player in ipairs(Players:GetPlayers()) do
            local tag = (player == LocalPlayer) and " (You)" or ""
            table.insert(lines, string.format("%s%s: %s", player.Name, tag, getPlayerTycoonPower(player)))
        end
        notify(
            "Server Players & Tycoon/Powers",
            #lines > 0 and table.concat(lines, "\n") or "No players found.",
            6
        )
    end
})

Controls.TargetDropdown = CombatTab:CreateDropdown({
    Name = "Select Player (Name [Tycoon/Power])",
    Options = { "None (Cleared)" },
    CurrentOption = { "None (Cleared)" },
    MultipleOptions = false,
    Flag = "TargetPlayerDropdown",
    Callback = function(Option)
        if State.Destroyed then return end
        local selected = type(Option) == "table" and Option[1] or Option
        local target = DropdownOptionMap[selected]
        State.LockedTargetPlayer = target
        refreshStatusIndicators()

        if target then
            notify(
                "Target Selected",
                string.format("Locked target set to %s [%s].", target.Name, getPlayerTycoonPower(target)),
                3.5
            )
        else
            notify("Target Cleared", "No player selected for camera lock-on.", 3)
        end
    end
})

CombatTab:CreateButton({
    Name = "Refresh Players & Powers",
    Callback = function()
        if State.Destroyed then return end
        refreshTargetDropdown()
        notify("Roster Refreshed", "Updated player list and Tycoon/Power labels.", 3)
    end
})

local AimSection = CombatTab:CreateSection("Aim / Shift-Aim Camera Lock-On")

Controls.AimLockToggle = CombatTab:CreateToggle({
    Name = "Camera Aim Lock-On",
    CurrentValue = false,
    Flag = "AimLockToggle",
    Callback = function(Value)
        if State.Destroyed then return end
        State.AimLockEnabled = Value
        refreshStatusIndicators()

        if Value then
            if State.LockedTargetPlayer then
                notify(
                    "Camera Aim Lock: ON",
                    string.format(
                        "Tracking %s (%s).",
                        State.LockedTargetPlayer.Name,
                        State.AimLockTriggerMode
                    ),
                    3.5
                )
            else
                notify(
                    "Camera Aim Lock: ON (Waiting)",
                    "Select a player from the dropdown above to lock onto them.",
                    3.5
                )
            end
        else
            notify("Camera Aim Lock: OFF", "Camera unlocked.", 3)
        end
    end
})

CombatTab:CreateDropdown({
    Name = "Lock-On Trigger Mode",
    Options = { "Always Active", "Hold Shift / Right-Click" },
    CurrentOption = { "Always Active" },
    MultipleOptions = false,
    Flag = "AimLockTriggerDropdown",
    Callback = function(Option)
        if State.Destroyed then return end
        local choice = type(Option) == "table" and Option[1] or Option
        State.AimLockTriggerMode = choice
        notify("Aim Lock Mode", "Trigger set to: " .. tostring(choice), 3)
    end
})

CombatTab:CreateDropdown({
    Name = "Target Body Part",
    Options = { "HumanoidRootPart", "Head" },
    CurrentOption = { "HumanoidRootPart" },
    MultipleOptions = false,
    Flag = "AimLockPartDropdown",
    Callback = function(Option)
        if State.Destroyed then return end
        local choice = type(Option) == "table" and Option[1] or Option
        State.AimLockPart = choice
    end
})

Controls.ShiftRotateToggle = CombatTab:CreateToggle({
    Name = "Shift-Aim Character Facing",
    CurrentValue = true,
    Flag = "ShiftAimRotateToggle",
    Callback = function(Value)
        if State.Destroyed then return end
        State.ShiftAimRotateCharacter = Value
        notify(
            "Shift-Aim Facing",
            Value and "Character will face the locked target while aiming." or "Camera-only lock enabled.",
            3
        )
    end
})

-- ============================================================================
-- Tab 3: Client Visuals & Diagnostics
-- ============================================================================

local ClientTab = Window:CreateTab("Client Tools", "activity")
local CameraSection = ClientTab:CreateSection("Camera & Visual Testing")

Controls.FOVToggle = ClientTab:CreateToggle({
    Name = "Custom Camera FOV",
    CurrentValue = false,
    Flag = "CameraFOVToggle",
    Callback = function(Value)
        if State.Destroyed then return end
        State.CameraFOVEnabled = Value
        local applied = applyCameraFOV()
        refreshStatusIndicators()

        if Value then
            notify(
                "Camera FOV: ON",
                applied and ("FOV set to " .. tostring(State.CameraFOVValue) .. " deg.")
                    or "CurrentCamera unavailable; queued for next camera update.",
                3
            )
        else
            notify("Camera FOV: OFF", "Restored default camera FOV.", 3)
        end
    end
})

ClientTab:CreateSlider({
    Name = "Camera Field of View",
    Range = {40, 120},
    Increment = 1,
    Suffix = " deg",
    CurrentValue = math.clamp(math.floor(Defaults.FieldOfView + 0.5), 40, 120),
    Flag = "CameraFOVSlider",
    Callback = function(Value)
        if State.Destroyed then return end
        State.CameraFOVValue = Value
        if State.CameraFOVEnabled then
            applyCameraFOV()
            refreshStatusIndicators()
        end
    end
})

local DiagnosticsSection = ClientTab:CreateSection("Client Diagnostics")

ClientTab:CreateButton({
    Name = "Run Full Client Diagnostics",
    Callback = function()
        if State.Destroyed then return end
        local character = getCharacter(LocalPlayer)
        local humanoid = getHumanoid(character)
        local root = character and character:FindFirstChild("HumanoidRootPart")

        local posText = "Unavailable"
        if root and root:IsA("BasePart") then
            local p = root.Position
            posText = string.format("(%.1f, %.1f, %.1f)", p.X, p.Y, p.Z)
        end

        local healthText = humanoid
            and string.format("%.0f / %.0f (%s)", humanoid.Health, humanoid.MaxHealth, humanoid:GetState().Name)
            or "Unavailable"

        local fpsText = "N/A"
        local okFps, fps = pcall(function()
            return Workspace:GetRealPhysicsFPS()
        end)
        if okFps and type(fps) == "number" then
            fpsText = string.format("%.0f", fps)
        end

        refreshStatusIndicators()
        notify(
            "Client Diagnostics",
            string.format(
                "Health: %s\nPosition: %s\nPhysics FPS: %s",
                healthText,
                posText,
                fpsText
            ),
            5
        )
    end
})

-- ============================================================================
-- Tab 4: Scope & Server-Authoritative Boundary
-- ============================================================================

local ScopeTab = Window:CreateTab("Scope & Server", "shield")
local ScopeNoticeSection = ScopeTab:CreateSection("Client vs. Server-Authoritative Scope")

ScopeTab:CreateParagraph({
    Title = "Testing Authority Boundary",
    Content = "CLIENT-SIDE (Supported): Local WalkSpeed/Jump overrides, local ForceField/health clamp (client guard only), Box ESP visuals, Camera/Shift-Aim lock-on, Camera FOV, and read-only player/tycoon inspection.\n\nSERVER-AUTHORITATIVE (Not Modifiable Here): Tycoon Cash/Currency, Dropper income, Pad purchases, Rebirths, Ability damage validation, and genuine server-side invulnerability."
})

local ServerReadOnlySection = ScopeTab:CreateSection("Read-Only Server State Inspector")

ScopeTab:CreateButton({
    Name = "Inspect Replicated Leaderstats (Read-Only)",
    Callback = function()
        if State.Destroyed then return end
        local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
        if not leaderstats then
            notify("Server State (Read-Only)", "No 'leaderstats' folder replicated for this player.", 4)
            return
        end

        local lines = {}
        for _, child in ipairs(leaderstats:GetChildren()) do
            if child:IsA("ValueBase") then
                table.insert(lines, child.Name .. ": " .. tostring(child.Value))
            end
        end

        notify(
            "Replicated Leaderstats (Read-Only)",
            #lines > 0 and table.concat(lines, "\n") or "Leaderstats folder is empty.",
            5
        )
    end
})

local LocalMockSection = ScopeTab:CreateSection("Local Simulation Only (Non-Authoritative)")

Controls.MockToggle = ScopeTab:CreateToggle({
    Name = "Client-Only Mock HUD Mode [LOCAL ONLY]",
    CurrentValue = false,
    Flag = "MockHudToggle",
    Callback = function(Value)
        if State.Destroyed then return end
        State.MockHudPreviewEnabled = Value
        refreshStatusIndicators()
        notify(
            Value and "Mock Mode: ON [LOCAL ONLY]" or "Mock Mode: OFF",
            Value
                and "Local UI test state enabled. Server currency and ownership remain untouched."
                or "Local UI mock mode disabled.",
            4
        )
    end
})

ScopeTab:CreateButton({
    Name = "Test Currency Grant (Authority Check)",
    Callback = function()
        if State.Destroyed then return end
        notify(
            "Server Authorization Required",
            "Blocked / Local-Only: Client scripts cannot authorize genuine Tycoon Cash or purchases. Real economy updates must run on the server.",
            5
        )
    end
})

-- ============================================================================
-- Tab 5: System & Cleanup
-- ============================================================================

local SystemTab = Window:CreateTab("System", "settings")
local SessionSection = SystemTab:CreateSection("Session & Cleanup")

SystemTab:CreateButton({
    Name = "Force Refresh Character Bindings",
    Callback = function()
        if State.Destroyed then return end
        local character = getCharacter(LocalPlayer)
        if character then
            task.spawn(bindCharacter, character, false)
        else
            clearCharacterConnections()
            refreshStatusIndicators()
            notify("Refresh Pending", "No character spawned yet; waiting for next respawn.", 3.5)
        end
    end
})

SystemTab:CreateButton({
    Name = "Reset All Active Toggles",
    Callback = function()
        if State.Destroyed then return end
        resetAllControls()
    end
})

SystemTab:CreateButton({
    Name = "Unload Admin Interface",
    Callback = function()
        if State.Destroyed then return end
        State.SuppressNotifications = true
        State.WalkSpeedEnabled = false
        State.JumpOverrideEnabled = false
        State.AirJumpEnabled = false
        State.InvincibilityEnabled = false
        State.AimLockEnabled = false
        State.CameraFOVEnabled = false
        State.MockHudPreviewEnabled = false

        setESPEnabled(false)
        applyWalkSpeed()
        applyJumpOverride()
        applyInvincibility()
        applyCameraFOV()

        State.Destroyed = true
        disconnectAllConnections()

        pcall(function()
            Rayfield:Destroy()
        end)
    end
})

-- ============================================================================
-- Global Event Bindings (Registered Exactly Once)
-- ============================================================================

setGlobalConnection("CharacterAdded", LocalPlayer.CharacterAdded:Connect(function(character)
    if State.Destroyed then return end
    bindCharacter(character, false)
end))

setGlobalConnection("CharacterRemoving", LocalPlayer.CharacterRemoving:Connect(function()
    if State.Destroyed then return end
    clearCharacterConnections()
    refreshStatusIndicators()
end))

setGlobalConnection("JumpRequest", UserInputService.JumpRequest:Connect(function()
    if State.Destroyed or not State.AirJumpEnabled then
        return
    end
    local humanoid = getAliveHumanoid()
    if humanoid then
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

setGlobalConnection("CameraChanged", Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if State.Destroyed then return end
    local camera = getCamera()
    if camera and not State.CameraFOVEnabled then
        Defaults.FieldOfView = camera.FieldOfView
    elseif camera and State.CameraFOVEnabled then
        applyCameraFOV()
    end
end))

setGlobalConnection("PlayerAdded", Players.PlayerAdded:Connect(function(player)
    if State.Destroyed then return end
    trackPlayerForRoster(player)
    if State.ESPEnabled then
        bindPlayerESP(player)
    end
    task.delay(0.5, refreshTargetDropdown)
end))

setGlobalConnection("PlayerRemoving", Players.PlayerRemoving:Connect(function(player)
    if State.Destroyed then return end
    if Connections.ESPPlayers[player] then
        for _, conn in ipairs(Connections.ESPPlayers[player]) do
            if conn and conn.Connected then conn:Disconnect() end
        end
        Connections.ESPPlayers[player] = nil
    end
    if Connections.TargetRoster[player] then
        for _, conn in ipairs(Connections.TargetRoster[player]) do
            if conn and conn.Connected then conn:Disconnect() end
        end
        Connections.TargetRoster[player] = nil
    end
    removePlayerESP(player)

    if State.LockedTargetPlayer == player then
        State.LockedTargetPlayer = nil
        notify("Target Left", player.Name .. " left the server. Aim target cleared.", 3.5)
    end
    refreshTargetDropdown()
end))

-- Initialize Roster, AimLock Step & Initial Character
for _, player in ipairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        trackPlayerForRoster(player)
    end
end

refreshTargetDropdown()
bindAimLockStep()

local existingCharacter = getCharacter(LocalPlayer)
if existingCharacter then
    task.spawn(bindCharacter, existingCharacter, true)
else
    refreshStatusIndicators()
end

notify(
    "Admin Interface",
    "Gaming Red interface initialized with Invincibility toggle, Box ESP, and Target Aim Lock.",
    5
)