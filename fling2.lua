local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Player = Players.LocalPlayer

local enabled = false
local manual = false
local flinging = false
local OldPos
local FPDH = workspace.FallenPartsDestroyHeight
local spamConn
local statusLabel
local btn
local stroke

local function notify(text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification",
            {Title = "Fling", Text = text, Duration = 1.5})
    end)
end

local function setStatus(text)
    if statusLabel then statusLabel.Text = text end
end

local function setEnabled(v)
    enabled = v
    if btn then
        btn.Text = enabled and "FLING ALL: ON" or "FLING ALL: OFF"
        btn.BackgroundColor3 = enabled and Color3.fromRGB(0, 135, 60) or Color3.fromRGB(32, 32, 32)
    end
    if stroke then
        stroke.Color = enabled and Color3.fromRGB(0, 255, 110) or Color3.fromRGB(0, 200, 90)
    end
end

local function restoreStates(hum)
    pcall(function()
        hum.PlatformStand = false
        hum.AutoRotate = true
        for _, s in ipairs({
            Enum.HumanoidStateType.Seated,
            Enum.HumanoidStateType.PlatformStanding,
            Enum.HumanoidStateType.Physics,
            Enum.HumanoidStateType.FallingDown,
        }) do hum:SetStateEnabled(s, true) end
    end)
end

local function stripAntiFling(tchar, humanoid)
    for _, d in ipairs(tchar:GetDescendants()) do
        if d:IsA("BasePart") then
            d.Anchored = false
            d.CanCollide = false
            d.Massless = false
            d.AssemblyLinearVelocity = Vector3.new(9e7, 9e8, 9e7)
            d.AssemblyAngularVelocity = Vector3.new(9e8, 9e8, 9e8)
        end
    end
    for _, d in ipairs(tchar:GetDescendants()) do
        if d:IsA("AlignPosition") or d:IsA("AlignOrientation")
        or d:IsA("BodyPosition") or d:IsA("BodyGyro")
        or d:IsA("BodyVelocity") or d:IsA("BodyAngularVelocity")
        or d:IsA("LinearVelocity") or d:IsA("AngularVelocity")
        or d:IsA("VectorForce")
        or (d:IsA("Attachment") and d.Name:lower():find("antifling"))
        then pcall(function() d:Destroy() end) end
    end
    humanoid.PlatformStand = false
    humanoid.AutoRotate = false
    for _, s in ipairs({
        Enum.HumanoidStateType.Seated,
        Enum.HumanoidStateType.PlatformStanding,
        Enum.HumanoidStateType.Physics,
        Enum.HumanoidStateType.FallingDown,
    }) do pcall(function() humanoid:SetStateEnabled(s, false) end) end
end

local function startSpam(tchar, humanoid)
    local root = humanoid.RootPart
    local cache = {}
    for _, d in ipairs(tchar:GetDescendants()) do
        if d:IsA("AlignPosition") or d:IsA("AlignOrientation") then
            table.insert(cache, d)
        end
    end
    spamConn = RunService.RenderStepped:Connect(function()
        if not (root and root.Parent and humanoid.Parent) then return end
        root.Anchored = false
        root.AssemblyLinearVelocity = Vector3.new(9e7, 9e8, 9e7)
        root.AssemblyAngularVelocity = Vector3.new(9e8, 9e8, 9e8)
        humanoid.PlatformStand = false
        for _, d in ipairs(cache) do
            if d.Parent then pcall(function() d.Enabled = false end) end
        end
    end)
end

local function fling(TargetPlayer)
    if flinging then return end
    local Character = Player.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    local RootPart = Humanoid and Humanoid.RootPart
    if not (Character and Humanoid and RootPart) then return end

    local TCharacter = TargetPlayer.Character
    if not TCharacter then return end
    local THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
    local TRootPart = THumanoid and THumanoid.RootPart
    local THead = TCharacter:FindFirstChild("Head")
    local Acc = TCharacter:FindFirstChildOfClass("Accessory")
    local Handle = Acc and Acc:FindFirstChild("Handle")
    if not TCharacter:FindFirstChildWhichIsA("BasePart") then return end

    flinging = true
    setStatus(">> " .. TargetPlayer.Name)
    notify("Fling: " .. TargetPlayer.Name)

    if RootPart.Velocity.Magnitude < 50 then OldPos = RootPart.CFrame end

    stripAntiFling(TCharacter, THumanoid)
    startSpam(TCharacter, THumanoid)

    local Camera = workspace.CurrentCamera
    local oldSubject = Camera and Camera.CameraSubject
    if Camera then pcall(function() Camera.CameraSubject = TRootPart or THead end) end

    local FPos = function(B, Pos, Ang)
        RootPart.CFrame = CFrame.new(B.Position) * Pos * Ang
        Character:PivotTo(CFrame.new(B.Position) * Pos * Ang)
        RootPart.Velocity = Vector3.new(9e7, 9e8, 9e7)
        RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
    end

    local spin = function(B)
        local t, a = tick(), 0
        repeat
            if not (RootPart and THumanoid) then break end
            if B.Velocity.Magnitude < 50 then
                a += 100
                for _, off in ipairs({
                    CFrame.new(0, 1.5, 0), CFrame.new(0, -1.5, 0),
                    CFrame.new(2.25, 1.5, -2.25), CFrame.new(-2.25, -1.5, 2.25),
                    CFrame.new(0, 1.5, 0), CFrame.new(0, -1.5, 0),
                }) do
                    FPos(B, off + THumanoid.MoveDirection * B.Velocity.Magnitude / 1.25,
                        CFrame.Angles(math.rad(a), 0, 0))
                    task.wait()
                end
            else
                local rv = (TRootPart and TRootPart.Velocity.Magnitude) or B.Velocity.Magnitude
                for _, p in ipairs({
                    {CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0)},
                    {CFrame.new(0, -1.5, -THumanoid.WalkSpeed), CFrame.Angles(0, 0, 0)},
                    {CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0)},
                    {CFrame.new(0, 1.5, rv / 1.25), CFrame.Angles(math.rad(90), 0, 0)},
                    {CFrame.new(0, -1.5, -rv / 1.25), CFrame.Angles(0, 0, 0)},
                    {CFrame.new(0, 1.5, rv / 1.25), CFrame.Angles(math.rad(90), 0, 0)},
                    {CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0)},
                    {CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0)},
                    {CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(-90), 0, 0)},
                    {CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0)},
                }) do
                    FPos(B, p[1], p[2])
                    task.wait()
                end
            end
        until B.Velocity.Magnitude > 500
            or B.Parent ~= TargetPlayer.Character
            or TargetPlayer.Parent ~= Players
            or THumanoid.Sit
            or Humanoid.Health <= 0
            or tick() > t + 2
            or not (enabled or manual)
    end

    workspace.FallenPartsDestroyHeight = 0/0
    local BV = Instance.new("BodyVelocity")
    BV.Parent = RootPart
    BV.Velocity = Vector3.new(9e8, 9e8, 9e8)
    BV.MaxForce = Vector3.new(1/0, 1/0, 1/0)

    if TRootPart and THead and (TRootPart.CFrame.p - THead.CFrame.p).Magnitude > 5 then
        spin(THead)
    elseif TRootPart then spin(TRootPart)
    elseif THead then spin(THead)
    elseif Handle then spin(Handle) end

    BV:Destroy()
    if spamConn then spamConn:Disconnect(); spamConn = nil end
    restoreStates(THumanoid)

    local home = OldPos or RootPart.CFrame
    repeat
        RootPart.CFrame = home * CFrame.new(0, 0.5, 0)
        Character:PivotTo(home * CFrame.new(0, 0.5, 0))
        Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        task.wait()
    until (RootPart.Position - home.p).Magnitude < 25 or not (enabled or manual)

    if Camera and oldSubject then pcall(function() Camera.CameraSubject = oldSubject end) end
    workspace.FallenPartsDestroyHeight = FPDH or -500
    setStatus("idle")
    flinging = false
end

local function flingManual(p)
    if flinging then return end
    if enabled then setEnabled(false) end
    manual = true
    task.spawn(fling, p)
    task.spawn(function()
        while flinging do task.wait(0.1) end
        manual = false
    end)
end

task.spawn(function()
    while true do
        if enabled then
            for _, p in ipairs(Players:GetPlayers()) do
                if not enabled then break end
                if p ~= Player and p.Character
                and p.Character:FindFirstChildWhichIsA("BasePart") then
                    pcall(fling, p)
                    task.wait(0.3)
                end
            end
            task.wait(0.5)
        else
            task.wait(0.1)
        end
    end
end)

local parent = gethui and gethui() or game:GetService("CoreGui")
local gui = Instance.new("ScreenGui")
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = parent

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(220, 340)
frame.Position = UDim2.new(0, 8, 0, 8)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.BackgroundTransparency = 0.15
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(0, 200, 90)
stroke.Thickness = 1.5
stroke.Transparency = 0.3
stroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 20)
title.Position = UDim2.new(0, 8, 0, 6)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(0, 220, 110)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "PLAYERS"
title.Parent = frame

btn = Instance.new("TextButton")
btn.Size = UDim2.new(1, -16, 0, 38)
btn.Position = UDim2.new(0, 8, 0, 28)
btn.BackgroundColor3 = Color3.fromRGB(32, 32, 32)
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 15
btn.Text = "FLING ALL: OFF"
btn.Parent = frame
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 16)
statusLabel.Position = UDim2.new(0, 8, 0, 70)
statusLabel.BackgroundTransparency = 1
statusLabel.TextColor3 = Color3.fromRGB(170, 170, 170)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 11
statusLabel.Text = "idle"
statusLabel.Parent = frame

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -16, 1, -96)
list.Position = UDim2.new(0, 8, 0, 90)
list.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = frame
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 8)

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function refresh()
    for _, c in ipairs(list:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    local i = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= Player then
            i += 1
            local row = Instance.new("TextButton")
            row.Size = UDim2.new(1, -8, 0, 30)
            row.Position = UDim2.new(0, 4, 0, 0)
            row.LayoutOrder = i
            row.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
            row.TextColor3 = Color3.new(1, 1, 1)
            row.Font = Enum.Font.Gotham
            row.TextSize = 13
            row.Text = p.DisplayName .. "  (@" .. p.Name .. ")"
            row.Parent = list
            Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
            row.MouseButton1Click:Connect(function()
                if p.Parent == Players then flingManual(p) end
            end)
        end
    end
    if i == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, -8, 0, 30)
        empty.Position = UDim2.new(0, 4, 0, 0)
        empty.LayoutOrder = 0
        empty.BackgroundTransparency = 1
        empty.TextColor3 = Color3.fromRGB(120, 120, 120)
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 12
        empty.Text = "никого нет"
        empty.Parent = list
    end
end

refresh()
Players.PlayerAdded:Connect(function() task.wait(0.2) refresh() end)
Players.PlayerRemoving:Connect(function() task.wait(0.2) refresh() end)

btn.MouseButton1Click:Connect(function() setEnabled(not enabled) end)
