local function pickParent()
    if gethui then
        local ok, hui = pcall(gethui)
        if ok and hui then return hui end
    end
    local ok2, cg = pcall(function() return CoreGui end)
    if ok2 and cg then return cg end
    return Player:WaitForChild("PlayerGui")
end

local function getHumanoid()
    local c = Player.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
    local c = Player.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

-- ============================================================
-- AUTO FARM (coleta todos os ovos via firetouchinterest)
-- ============================================================
local function startAutoFarm()
    if autoFarmConn then return end
    autoFarmConn = RunService.Heartbeat:Connect(function()
        if not autoFarmEnabled then return end
        local root = getRoot()
        if not root then return end
        pcall(function()
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("BasePart") and (obj.Name:lower():find("egg") or obj.Name:lower():find("ovo")) then
                    if obj:FindFirstChildOfClass("TouchTransmitter") then
                        firetouchinterest(root, obj, 0)
                        task.wait(0.02)
                        firetouchinterest(root, obj, 1)
                    end
                end
            end
        end)
    end)
end

local function stopAutoFarm()
    if autoFarmConn then autoFarmConn:Disconnect() autoFarmConn = nil end
end

-- ============================================================
-- AUTO STEAL (teleporta + toca, filtrado por raridade)
-- ============================================================
local function startAutoSteal()
    if autoStealConn then return end
    autoStealConn = RunService.Heartbeat:Connect(function()
        if not autoStealEnabled then return end
        local root = getRoot()
        if not root then return end
        pcall(function()
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("BasePart") and (obj.Name:lower():find("egg") or obj.Name:lower():find("ovo")) then
                    -- Verifica raridade (o jogo pode usar Attribute "Rarity" ou Value)
                    local raridade = obj:GetAttribute("Rarity") or obj:GetAttribute("Raridade")
                    local permitido = false
                    if raridade then
                        permitido = autoStealRarity[raridade] == true
                    else
                        permitido = true -- se não tem raridade, pega tudo
                    end
                    if permitido then
                        root.CFrame = obj.CFrame + Vector3.new(0, 3, 0)
                        task.wait(0.05)
                        firetouchinterest(root, obj, 0)
                        task.wait(0.05)
                        firetouchinterest(root, obj, 1)
                        task.wait(0.15)
                    end
                end
            end
        end)
    end)
end

local function stopAutoSteal()
    if autoStealConn then autoStealConn:Disconnect() autoStealConn = nil end
end

-- ============================================================
-- ANTI-RAGDOLL / ANTI-AFK
-- ============================================================
local function startAntiRagdoll()
    if antiRagdollConn then return end
    antiRagdollConn = RunService.Heartbeat:Connect(function()
        if not antiRagdollEnabled then return end
        local char = Player.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum:GetState() == Enum.HumanoidStateType.Physics then
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end)
end

local function stopAntiRagdoll()
    if antiRagdollConn then antiRagdollConn:Disconnect() antiRagdollConn = nil end
end

local function startAntiAfk()
    if antiAfkConn then return end
    antiAfkConn = Player.Idled:Connect(function()
        if not antiAfkEnabled then return end
        local VirtualUser = game:GetService("VirtualUser")
        VirtualUser:Button2Down(Vector2.new(0, 0), Camera.CFrame)
        task.wait(0.1)
        VirtualUser:Button2Up(Vector2.new(0, 0), Camera.CFrame)
    end)
end

local function stopAntiAfk()
    if antiAfkConn then antiAfkConn:Disconnect() antiAfkConn = nil end
end

-- ============================================================
-- GUI
-- ============================================================
local function buildGUI()
    local parent = pickParent()
    local old = parent:FindFirstChild("BOBLOX")
    if old then old:Destroy() end

    gui = Instance.new("ScreenGui")
    gui.Name = "BOBLOX"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = parent

    local function corner(obj, radius)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, radius or 8)
        c.Parent = obj
    end

    -- Botão flutuante
    orb = Instance.new("TextButton")
    orb.Name = "BOBLOX_ORB"
    orb.Size = UDim2.fromOffset(55, 55)
    orb.Position = UDim2.new(0, 20, 0.4, 0)
    orb.BackgroundColor3 = Color3.fromRGB(10, 13, 11)
    orb.Text = "B"
    orb.TextColor3 = Color3.fromRGB(45, 255, 110)
    orb.TextSize = 27
    orb.Font = Enum.Font.GothamBold
    orb.Active = true
    orb.Draggable = false
    orb.ZIndex = 50
    orb.Parent = gui
    corner(orb, 10)

    local orbStroke = Instance.new("UIStroke")
    orbStroke.Color = Color3.fromRGB(45, 255, 110)
    orbStroke.Thickness = 2
    orbStroke.Parent = orb

    local orbDragging, orbDragStart, orbStartPos
    local function clampOrb()
        local vp = Camera.ViewportSize
        local x = math.clamp(orb.Position.X.Offset, 0, vp.X - 55)
        local y = math.clamp(orb.Position.Y.Offset, 0, vp.Y - 55)
        orb.Position = UDim2.new(0, x, 0, y)
    end
    orb.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            orbDragging = true
            orbDragStart = Vector2.new(input.Position.X, input.Position.Y)
            orbStartPos = Vector2.new(orb.Position.X.Offset, orb.Position.Y.Offset)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not orbDragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = Vector2.new(input.Position.X, input.Position.Y) - orbDragStart
        if delta.Magnitude > 6 then
            orb.Position = UDim2.new(0, orbStartPos.X + delta.X, 0, orbStartPos.Y + delta.Y)
            clampOrb()
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            orbDragging = false
        end
    end)

    -- Janela principal
    win = Instance.new("Frame")
    win.Name = "BOBLOX_WIN"
    win.Size = UDim2.fromOffset(300, 400)
    win.Position = UDim2.new(0.5, -150, 0.5, -200)
    win.BackgroundColor3 = Color3.fromRGB(10, 13, 11)
    win.Active = true
    win.ClipsDescendants = true
    win.ZIndex = 40
    win.Parent = gui
    corner(win, 12)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(45, 255, 110)
    stroke.Thickness = 2
    stroke.Parent = win

    local titleBar = Instance.new("Frame")
    titleBar.Size = UDim2.new(1, 0, 0, 42)
    titleBar.BackgroundTransparency = 1
    titleBar.Active = true
    titleBar.ZIndex = 41
    titleBar.Parent = win

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -45, 1, 0)
    title.Position = UDim2.fromOffset(14, 0)
    title.BackgroundTransparency = 1
    title.Text = "BOBLOX | v0.2"
    title.TextColor3 = Color3.fromRGB(45, 255, 110)
    title.TextSize = 19
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.ZIndex = 42
    title.Parent = titleBar

    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.new(1, -45, 0, 16)
    subtitle.Position = UDim2.fromOffset(14, 26)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "Roube um Ovo"
    subtitle.TextColor3 = Color3.fromRGB(120, 180, 140)
    subtitle.TextSize = 11
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.ZIndex = 42
    subtitle.Parent = titleBar

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.fromOffset(32, 32)
    closeBtn.Position = UDim2.new(1, -40, 0, 5)
    closeBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 20)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
    closeBtn.TextSize = 16
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Active = true
    closeBtn.ZIndex = 43
    closeBtn.Parent = titleBar
    corner(closeBtn, 6)

    closeBtn.MouseButton1Click:Connect(function() win.Visible = false end)
    orb.MouseButton1Click:Connect(function() win.Visible = not win.Visible end)

    local draggingWindow, dragStart, startPos
    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingWindow = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = win.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not draggingWindow then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
        win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingWindow = false
        end
    end)

    -- Rodapé
    local footer = Instance.new("TextLabel")
    footer.Size = UDim2.new(1, 0, 0, 20)
    footer.Position = UDim2.new(0, 0, 1, -22)
    footer.BackgroundTransparency = 1
    footer.Text = "Desenvolvedor Tom"
    footer.TextColor3 = Color3.fromRGB(45, 255, 110)
    footer.TextSize = 11
    footer.Font = Enum.Font.Gotham
    footer.ZIndex = 42
    footer.Parent = win

    -- Viewport
    local viewport = Instance.new("Frame")
    viewport.Size = UDim2.new(1, -26, 1, -72)
    viewport.Position = UDim2.fromOffset(10, 46)
    viewport.BackgroundTransparency = 1
    viewport.ClipsDescendants = true
    viewport.Active = true
    viewport.ZIndex = 41
    viewport.Parent = win

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, 0, 0, 0)
    content.BackgroundTransparency = 1
    content.ZIndex = 41
    content.Parent = viewport

    local currentY = 0
    local function nextPosition(h)
        local y = currentY
        currentY = currentY + h + 8
        content.Size = UDim2.new(1, 0, 0, math.max(currentY, 1))
        return y
    end

    local function makeButton(text, callback)
        local y = nextPosition(42)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 42)
        b.Position = UDim2.fromOffset(0, y)
        b.BackgroundColor3 = Color3.fromRGB(20, 45, 28)
        b.Text = text
        b.TextColor3 = Color3.fromRGB(45, 255, 110)
        b.TextSize = 14
        b.Font = Enum.Font.GothamBold
        b.Active = true
        b.ZIndex = 41
        b.Parent = content
        corner(b, 8)
        if callback then b.MouseButton1Click:Connect(callback) end
        return b
    end

    local function makeSlider(labelText, minVal, maxVal, startVal, onChange)
        local y = nextPosition(64)
        local container = Instance.new("Frame")
        container.Size = UDim2.new(1, 0, 0, 64)
        container.Position = UDim2.fromOffset(0, y)
        container.BackgroundColor3 = Color3.fromRGB(20, 45, 28)
        container.ZIndex = 41
        container.Parent = content
        corner(container, 8)

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -16, 0, 22)
        label.Position = UDim2.fromOffset(8, 4)
        label.BackgroundTransparency = 1
        label.Text = labelText .. " " .. tostring(startVal)
        label.TextColor3 = Color3.fromRGB(45, 255, 110)
        label.TextSize = 13
        label.Font = Enum.Font.GothamBold
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 42
        label.Parent = container

        local track = Instance.new("Frame")
        track.Size = UDim2.new(1, -16, 0, 14)
        track.Position = UDim2.new(0, 8, 0, 36)
        track.BackgroundColor3 = Color3.fromRGB(35, 45, 40)
        track.Active = true
        track.ZIndex = 42
        track.Parent = container
        corner(track, 7)

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(0, 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(45, 255, 110)
        fill.Active = false
        fill.ZIndex = 43
        fill.Parent = track
        corner(fill, 7)

        local current = startVal
        local function apply(v)
            v = math.clamp(math.floor(v + 0.5), minVal, maxVal)
            current = v
            local t = (v - minVal) / (maxVal - minVal)
            fill.Size = UDim2.new(t, 0, 1, 0)
            label.Text = labelText .. " " .. tostring(v)
            if onChange then onChange(v) end
        end

        local dragging = false
        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                local t = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
                apply(minVal + (maxVal - minVal) * t)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
            local t = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            apply(minVal + (maxVal - minVal) * t)
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
        apply(startVal)
        return container
    end

    -- ========================================================
    -- JANELA DE RARIDADES (abre ao clicar em AUTO STEAL)
    -- ========================================================
    local rarityWindow = Instance.new("Frame")
    rarityWindow.Name = "RarityWindow"
    rarityWindow.Size = UDim2.fromOffset(260, 360)
    rarityWindow.Position = UDim2.new(0.5, -130, 0.5, -180)
    rarityWindow.BackgroundColor3 = Color3.fromRGB(10, 13, 11)
    rarityWindow.Active = true
    rarityWindow.Visible = false
    rarityWindow.ZIndex = 60
    rarityWindow.Parent = gui
    corner(rarityWindow, 12)

    local rStroke = Instance.new("UIStroke")
    rStroke.Color = Color3.fromRGB(45, 255, 110)
    rStroke.Thickness = 2
    rStroke.Parent = rarityWindow

    local rTitle = Instance.new("TextLabel")
    rTitle.Size = UDim2.new(1, -40, 0, 40)
    rTitle.Position = UDim2.fromOffset(12, 0)
    rTitle.BackgroundTransparency = 1
    rTitle.Text = "Escolher Raridade"
    rTitle.TextColor3 = Color3.fromRGB(45, 255, 110)
    rTitle.TextSize = 17
    rTitle.Font = Enum.Font.GothamBold
    rTitle.TextXAlignment = Enum.TextXAlignment.Left
    rTitle.ZIndex = 61
    rTitle.Parent = rarityWindow

    local rClose = Instance.new("TextButton")
    rClose.Size = UDim2.fromOffset(30, 30)
    rClose.Position = UDim2.new(1, -36, 0, 5)
    rClose.BackgroundColor3 = Color3.fromRGB(35, 20, 20)
    rClose.Text = "X"
    rClose.TextColor3 = Color3.fromRGB(255, 100, 100)
    rClose.TextSize = 14
    rClose.Font = Enum.Font.GothamBold
    rClose.Active = true
    rClose.ZIndex = 62
    rClose.Parent = rarityWindow
    corner(rClose, 6)
    rClose.MouseButton1Click:Connect(function() rarityWindow.Visible = false end)

    local rScroll = Instance.new("ScrollingFrame")
    rScroll.Size = UDim2.new(1, -20, 1, -100)
    rScroll.Position = UDim2.fromOffset(10, 44)
    rScroll.BackgroundTransparency = 1
    rScroll.BorderSizePixel = 0
    rScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    rScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    rScroll.ScrollBarThickness = 6
    rScroll.ScrollBarImageColor3 = Color3.fromRGB(45, 255, 110)
    rScroll.ZIndex = 61
    rScroll.Parent = rarityWindow

    local rLayout = Instance.new("UIListLayout")
    rLayout.Padding = UDim.new(0, 6)
    rLayout.Parent = rScroll

    for _, nome in ipairs(RARIDADES) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 34)
        btn.BackgroundColor3 = Color3.fromRGB(20, 45, 28)
        btn.Text = nome .. ": OFF"
        btn.TextColor3 = Color3.fromRGB(45, 255, 110)
        btn.TextSize = 13
        btn.Font = Enum.Font.GothamBold
        btn.Active = true
        btn.ZIndex = 62
        btn.Parent = rScroll
        corner(btn, 6)
        btn.MouseButton1Click:Connect(function()
            autoStealRarity[nome] = not autoStealRarity[nome]
            btn.Text = nome .. ": " .. (autoStealRarity[nome] and "ON" or "OFF")
        end)
    end

    local rConfirm = Instance.new("TextButton")
    rConfirm.Size = UDim2.new(1, -20, 0, 38)
    rConfirm.Position = UDim2.new(0, 10, 1, -44)
    rConfirm.BackgroundColor3 = Color3.fromRGB(30, 80, 45)
    rConfirm.Text = "CONFIRMAR"
    rConfirm.TextColor3 = Color3.fromRGB(45, 255, 110)
    rConfirm.TextSize = 14
    rConfirm.Font = Enum.Font.GothamBold
    rConfirm.Active = true
    rConfirm.ZIndex = 62
    rConfirm.Parent = rarityWindow
    corner(rConfirm, 8)
    rConfirm.MouseButton1Click:Connect(function()
        rarityWindow.Visible = false
        autoStealEnabled = true
        startAutoSteal()
    end)

    -- ========================================================
    -- PAINEL PRINCIPAL
    -- ========================================================
    makeButton("AUTO FARM: OFF", function()
        autoFarmEnabled = not autoFarmEnabled
        if autoFarmEnabled then startAutoFarm() else stopAutoFarm() end
    end)

    makeButton("AUTO STEAL: ESCOLHER", function()
        rarityWindow.Visible = true
    end)

    makeSlider("VELOCIDADE:", 16, 200, currentSpeed, function(v)
        currentSpeed = v
        local h = getHumanoid()
        if h then h.WalkSpeed = v end
    end)

    makeSlider("PULO:", 50, 300, currentJump, function(v)
        currentJump = v
        local h = getHumanoid()
        if h then h.UseJumpPower = true h.JumpPower = v end
    end)

    makeButton("PULO MÚLTIPLO: OFF", function()
        multiJumpEnabled = not multiJumpEnabled
        if multiJumpEnabled and not multiJumpConn then
            multiJumpConn = RunService.Heartbeat:Connect(function()
                if not multiJumpEnabled then return end
                local char = Player.Character
                if not char then return end
                local hum = char:FindFirstChildOfClass("Humanoid")
                if not hum then return end
                local state = hum:GetState()
                local inAir = (state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping)
                                if not inAir then multiJumpCount = 0 end
            end)

            UserInputService.InputBegan:Connect(function(input, gp)
                if gp or not multiJumpEnabled then return end
                if input.KeyCode ~= Enum.KeyCode.Space then return end

                local char = Player.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local hum  = char and char:FindFirstChildOfClass("Humanoid")
                if not root or not hum then return end

                local state = hum:GetState()
                local inAir = (state == Enum.HumanoidStateType.Freefall
                            or state == Enum.HumanoidStateType.Jumping)

                if inAir and multiJumpCount < MAX_MULTI_JUMPS then
                    multiJumpCount = multiJumpCount + 1
                    local oldVel = root.AssemblyLinearVelocity
                    root.AssemblyLinearVelocity = Vector3.new(oldVel.X, currentJump, oldVel.Z)
                end
            end)
        end
    end)

    makeButton("ANTI-RAGDOLL: OFF", function()
        antiRagdollEnabled = not antiRagdollEnabled
        if antiRagdollEnabled then startAntiRagdoll() else stopAntiRagdoll() end
    end)

    makeButton("ANTI-AFK: OFF", function()
        antiAfkEnabled = not antiAfkEnabled
        if antiAfkEnabled then startAntiAfk() else stopAntiAfk() end
    end)

    -- ========================================================
    -- TELEPORTES PARA ÁREAS
    -- ========================================================
    local areaLabel = Instance.new("TextLabel")
    areaLabel.Size = UDim2.new(1, 0, 0, 24)
    areaLabel.Position = UDim2.fromOffset(0, nextPosition(24))
    areaLabel.BackgroundTransparency = 1
    areaLabel.Text = "TELEPORTE PARA ÁREAS:"
    areaLabel.TextColor3 = Color3.fromRGB(200, 200, 120)
    areaLabel.TextSize = 12
    areaLabel.Font = Enum.Font.GothamBold
    areaLabel.ZIndex = 41
    areaLabel.Parent = content

    for _, area in ipairs(AREAS) do
        makeButton("TP: " .. area.nome, function()
            local root = getRoot()
            if root then
                root.CFrame = CFrame.new(area.pos)
            end
        end)
    end
end

-- ============================================================
-- INIT
-- ============================================================
buildGUI()

task.spawn(function()
    while true do
        task.wait(1)
        if not gui or not gui.Parent then
            pcall(buildGUI)
        end
    end
end)

print("[BOBLOX] v0.2 Roube um Ovo carregado | Desenvolvedor Tom")