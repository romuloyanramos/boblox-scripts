-- BOBLOX | v0.6
-- Roube um Ovo
-- Compatível com Delta Executor

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui          = game:GetService("CoreGui")

local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local autoFarmEnabled    = false
local autoStealEnabled   = false
local multiJumpEnabled   = false
local antiRagdollEnabled = false
local antiAfkEnabled     = false
local autoStealRarity    = {}
local savedCFrame        = nil

local currentSpeed    = 16
local currentJump     = 50
local multiJumpCount  = 0
local MAX_MULTI_JUMPS = 100

local autoFarmConn    = nil
local autoStealConn   = nil
local multiJumpConn   = nil
local antiRagdollConn = nil
local antiAfkConn     = nil

local AREAS = {
    { nome = "Forest",          pos = Vector3.new(0, 5, 0) },
    { nome = "Lake",            pos = Vector3.new(200, 5, 0) },
    { nome = "Desert",          pos = Vector3.new(400, 5, 0) },
    { nome = "Jungle",          pos = Vector3.new(600, 5, 0) },
    { nome = "Snow",            pos = Vector3.new(800, 5, 0) },
    { nome = "Volcano",         pos = Vector3.new(1000, 5, 0) },
    { nome = "Abyss Ocean",     pos = Vector3.new(1200, 5, 0) },
    { nome = "Prehistoric",     pos = Vector3.new(1400, 5, 0) },
    { nome = "Stormlands",      pos = Vector3.new(1600, 5, 0) },
    { nome = "Cosmic",          pos = Vector3.new(1800, 5, 0) },
    { nome = "Cherry Blossom",  pos = Vector3.new(2000, 5, 0) },
    { nome = "Titan Temple",    pos = Vector3.new(2200, 5, 0) },
}

local RARIDADES = {
    "Comum", "Incomum", "Raro", "Épico", "Lendário",
    "Mítico", "Cósmico", "Secreto", "Eterno", "Divino"
}

local gui, orb, win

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

local function findAreaInWorkspace(areaNome)
    local nomeLower = areaNome:lower()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            local n = obj.Name:lower()
            if n == nomeLower or n:find(nomeLower) then
                if obj:IsA("Model") then
                    local rp = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart")
                    if rp then return rp.Position end
                else
                    return obj.Position
                end
            end
        end
    end
    return nil
end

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
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            orbDragging = true
            orbDragStart = Vector2.new(input.Position.X, input.Position.Y)
            orbStartPos  = Vector2.new(orb.Position.X.Offset, orb.Position.Y.Offset)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not orbDragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = Vector2.new(input.Position.X, input.Position.Y) - orbDragStart
        if delta.Magnitude > 6 then
            orb.Position = UDim2.new(0, orbStartPos.X + delta.X, 0, orbStartPos.Y + delta.Y)
            clampOrb()
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            orbDragging = false
        end
    end)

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
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0, 42)
    titleBar.Position = UDim2.new(0, 0, 0, 0)
    titleBar.BackgroundTransparency = 1
    titleBar.Active = true
    titleBar.ZIndex = 41
    titleBar.Parent = win

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -45, 1, 0)
    title.Position = UDim2.fromOffset(14, 0)
    title.BackgroundTransparency = 1
    title.Text = "BOBLOX | v0.6"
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

    local footer = Instance.new("TextLabel")
    footer.Name = "Footer"
    footer.Size = UDim2.new(1, 0, 0, 20)
    footer.Position = UDim2.new(0, 0, 1, -22)
    footer.BackgroundTransparency = 1
    footer.Text = "Desenvolvedor Tom"
    footer.TextColor3 = Color3.fromRGB(45, 255, 110)
    footer.TextSize = 11
    footer.Font = Enum.Font.Gotham
    footer.Active = true
    footer.ZIndex = 42
    footer.Parent = win

    local draggingWindow, dragStart, startPos
    local function attachDrag(area)
        area.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                draggingWindow = true
                dragStart = Vector2.new(input.Position.X, input.Position.Y)
                startPos  = win.Position
            end
        end)
    end
    attachDrag(titleBar)
    attachDrag(footer)

    UserInputService.InputChanged:Connect(function(input)
        if not draggingWindow then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
        win.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            draggingWindow = false
        end
    end)

    local viewport = Instance.new("Frame")
    viewport.Name = "Viewport"
    viewport.Size = UDim2.new(1, -26, 1, -72)
    viewport.Position = UDim2.fromOffset(10, 46)
    viewport.BackgroundTransparency = 1
    viewport.ClipsDescendants = true
    viewport.Active = true
    viewport.ZIndex = 41
    viewport.Parent = win

    local content = Instance.new("Frame")
    content.Name = "Content"
    content.Size = UDim2.new(1, 0, 0, 0)
    content.Position = UDim2.new(0, 0, 0, 0)
    content.BackgroundTransparency = 1
    content.ZIndex = 41
    content.Parent = viewport

    local scrollTrack = Instance.new("Frame")
    scrollTrack.Name = "ScrollTrack"
    scrollTrack.Size = UDim2.new(0, 10, 1, 0)
    scrollTrack.Position = UDim2.new(1, -12, 0, 0)
    scrollTrack.BackgroundColor3 = Color3.fromRGB(25, 30, 27)
    scrollTrack.BorderSizePixel = 0
    scrollTrack.Active = true
    scrollTrack.ZIndex = 44
    scrollTrack.Parent = win
    corner(scrollTrack, 5)

    local scrollThumb = Instance.new("TextButton")
    scrollThumb.Name = "ScrollThumb"
    scrollThumb.Size = UDim2.new(1, 0, 0, 40)
    scrollThumb.Position = UDim2.new(0, 0, 0, 0)
    scrollThumb.BackgroundColor3 = Color3.fromRGB(45, 255, 110)
    scrollThumb.Text = ""
    scrollThumb.AutoButtonColor = false
    scrollThumb.Active = true
    scrollThumb.ZIndex = 45
    scrollThumb.Parent = scrollTrack
    corner(scrollThumb, 5)

    local currentY = 0
    local rowGap = 8

    local function nextPosition(h)
        local y = currentY
        currentY = currentY + h + rowGap
        content.Size = UDim2.new(1, 0, 0, math.max(currentY, 1))
        return y
    end

    local function makeLabel(text, color, size)
        local h = 28
        local y = nextPosition(h)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 0, h)
        l.Position = UDim2.fromOffset(0, y)
        l.BackgroundTransparency = 1
        l.Text = text
        l.TextColor3 = color or Color3.fromRGB(45, 255, 110)
        l.TextSize = size or 14
        l.Font = Enum.Font.Gotham
        l.ZIndex = 41
        l.Parent = content
        return l
    end

    local function makeButton(text, callback)
        local h = 42
        local y = nextPosition(h)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, h)
        b.Position = UDim2.fromOffset(0, y)
        b.BackgroundColor3 = Color3.fromRGB(20, 45, 28)
        b.Text = text
        b.TextColor3 = Color3.fromRGB(45, 255, 110)
        b.TextSize = 14
        b.Font = Enum.Font.GothamBold
        b.Active = true
        b.AutoButtonColor = true
        b.ZIndex = 41
        b.Parent = content
        corner(b, 8)
        if callback then
            b.MouseButton1Click:Connect(function()
                callback(b)
            end)
        end
        return b
    end

    local function makeSlider(labelText, minVal, maxVal, startVal, onChange)
        local h = 64
        local y = nextPosition(h)
        local container = Instance.new("Frame")
        container.Size = UDim2.new(1, 0, 0, h)
        container.Position = UDim2.fromOffset(0, y)
        container.BackgroundColor3 = Color3.fromRGB(20, 45, 28)
        container.ZIndex = 41
        container.Parent = content
        corner(container, 8)

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -70, 0, 22)
        label.Position = UDim2.fromOffset(8, 4)
        label.BackgroundTransparency = 1
        label.Text = labelText .. " " .. tostring(startVal)
        label.TextColor3 = Color3.fromRGB(45, 255, 110)
        label.TextSize = 13
        label.Font = Enum.Font.GothamBold
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 42
        label.Parent = container

        local minusBtn = Instance.new("TextButton")
        minusBtn.Size = UDim2.fromOffset(26, 22)
        minusBtn.Position = UDim2.new(1, -60, 0, 4)
        minusBtn.BackgroundColor3 = Color3.fromRGB(35, 45, 40)
        minusBtn.Text = "-"
        minusBtn.TextColor3 = Color3.fromRGB(45, 255, 110)
        minusBtn.TextSize = 16
        minusBtn.Font = Enum.Font.GothamBold
        minusBtn.Active = true
        minusBtn.ZIndex = 43
        minusBtn.Parent = container
        corner(minusBtn, 4)

        local plusBtn = Instance.new("TextButton")
        plusBtn.Size = UDim2.fromOffset(26, 22)
        plusBtn.Position = UDim2.new(1, -30, 0, 4)
        plusBtn.BackgroundColor3 = Color3.fromRGB(35, 45, 40)
        plusBtn.Text = "+"
        plusBtn.TextColor3 = Color3.fromRGB(45, 255, 110)
        plusBtn.TextSize = 16
        plusBtn.Font = Enum.Font.GothamBold
        plusBtn.Active = true
        plusBtn.ZIndex = 43
        plusBtn.Parent = container
        corner(plusBtn, 4)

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
            if input.UserInputType == Enum.UserInputType.Touch
                or input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                local t = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
                apply(minVal + (maxVal - minVal) * t)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input.UserInputType ~= Enum.UserInputType.Touch
                and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
            local t = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            apply(minVal + (maxVal - minVal) * t)
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch
                or input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)

        minusBtn.MouseButton1Click:Connect(function() apply(current - 2) end)
        plusBtn.MouseButton1Click:Connect(function() apply(current + 2) end)
        apply(startVal)
        return container
    end

    local scrollY = 0
    local function clampScroll()
        local contentH = content.AbsoluteSize.Y
        local viewH = viewport.AbsoluteSize.Y
        local minY = math.min(0, viewH - contentH)
        scrollY = math.clamp(scrollY, minY, 0)
        content.Position = UDim2.new(0, 0, 0, scrollY)

        local barH = math.clamp(viewH * (viewH / math.max(contentH, 1)), 24, viewH)
        local barY = 0
        if minY < 0 then
            barY = (viewH - barH) * (scrollY / minY)
        end
        scrollThumb.Size = UDim2.new(1, 0, 0, barH)
        scrollThumb.Position = UDim2.new(0, 0, 0, barY)
    end

    local scrollingTouch, scrollStartY, scrollStartOffset
    viewport.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            scrollingTouch = true
            scrollStartY = input.Position.Y
            scrollStartOffset = scrollY
        end
    end)

    local thumbDragging, thumbStartY, thumbStartScroll
    scrollThumb.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            thumbDragging = true
            thumbStartY = input.Position.Y
            thumbStartScroll = scrollY
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch
            and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        if thumbDragging then
            local viewH = viewport.AbsoluteSize.Y
            local contentH = content.AbsoluteSize.Y
            local minY = math.min(0, viewH - contentH)
            if minY >= 0 then return end
            local totalTravel = viewH - scrollThumb.AbsoluteSize.Y
            if totalTravel <= 0 then return end
            local dy = input.Position.Y - thumbStartY
            scrollY = thumbStartScroll + (dy / totalTravel) * minY
            clampScroll()
        elseif scrollingTouch then
            local deltaY = input.Position.Y - scrollStartY
            scrollY = scrollStartOffset + deltaY
            clampScroll()
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            scrollingTouch = false
            thumbDragging = false
        end
    end)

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

    local function startAutoSteal()
        if autoStealConn then return end
                autoStealConn = RunService.Heartbeat:Connect(function()
            if not autoStealEnabled then return end
            local root = getRoot()
            if not root then return end
            pcall(function()
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("BasePart") and (obj.Name:lower():find("egg") or obj.Name:lower():find("ovo")) then
                        local raridade = obj:GetAttribute("Rarity") or obj:GetAttribute("Raridade")
                        local permitido = raridade == nil or autoStealRarity[raridade] == true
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

    local rarityWindow = Instance.new("Frame")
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

    local autoStealBtn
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
        if autoStealBtn then autoStealBtn.Text = "AUTO STEAL: ON" end
    end)

    makeButton("AUTO FARM: OFF", function(b)
        autoFarmEnabled = not autoFarmEnabled
        if autoFarmEnabled then
            startAutoFarm()
            b.Text = "AUTO FARM: ON"
        else
            stopAutoFarm()
            b.Text = "AUTO FARM: OFF"
        end
    end)

    autoStealBtn = makeButton("AUTO STEAL: OFF", function(b)
        autoStealEnabled = not autoStealEnabled
        if autoStealEnabled then
            startAutoSteal()
            b.Text = "AUTO STEAL: ON"
        else
            stopAutoSteal()
            b.Text = "AUTO STEAL: OFF"
        end
    end)

    makeButton("ESCOLHER RARIDADES", function()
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
        if h then
            h.UseJumpPower = true
            h.JumpPower = v
        end
    end)

    makeButton("PULO MÚLTIPLO: OFF", function(b)
        multiJumpEnabled = not multiJumpEnabled
        if multiJumpEnabled and not multiJumpConn then
            multiJumpConn = RunService.Heartbeat:Connect(function()
                if not multiJumpEnabled then return end
                local char = Player.Character
                if not char then return end
                local hum = char:FindFirstChildOfClass("Humanoid")
                if not hum then return end
                local state = hum:GetState()
                local inAir = (state == Enum.HumanoidStateType.Freefall
                            or state == Enum.HumanoidStateType.Jumping)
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
        if multiJumpEnabled then
            b.Text = "PULO MÚLTIPLO: ON"
        else
            b.Text = "PULO MÚLTIPLO: OFF"
        end
    end)

    makeButton("ANTI-RAGDOLL: OFF", function(b)
        antiRagdollEnabled = not antiRagdollEnabled
        if antiRagdollEnabled then
            startAntiRagdoll()
            b.Text = "ANTI-RAGDOLL: ON"
        else
            stopAntiRagdoll()
            b.Text = "ANTI-RAGDOLL: OFF"
        end
    end)

    makeButton("ANTI-AFK: OFF", function(b)
        antiAfkEnabled = not antiAfkEnabled
        if antiAfkEnabled then
            startAntiAfk()
            b.Text = "ANTI-AFK: ON"
        else
            stopAntiAfk()
            b.Text = "ANTI-AFK: OFF"
        end
    end)

    makeButton("SALVAR LOCAL", function(b)
        local root = getRoot()
        if root then
            savedCFrame = root.CFrame
            b.Text = "LOCAL SALVO ✓"
        else
            b.Text = "SALVAR LOCAL (sem personagem)"
        end
    end)

    makeButton("TELEPORTAR", function(b)
        if not savedCFrame then
            b.Text = "TELEPORTAR (nada salvo)"
            return
        end
        local char = Player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root then
            char:PivotTo(savedCFrame)
            b.Text = "TELEPORTADO ✓"
        else
            b.Text = "TELEPORTAR (sem personagem)"
        end
    end)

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
        makeButton("TP: " .. area.nome, function(b)
            local pos = findAreaInWorkspace(area.nome)
            if pos then
                local root = getRoot()
                if root then
                    root.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0))
                    b.Text = "TP: " .. area.nome .. " ✓"
                end
            else
                b.Text = "TP: " .. area.nome .. " (não achou)"
            end
        end)
    end
end

buildGUI()

task.spawn(function()
    while true do
        task.wait(1)
        if not gui or not gui.Parent then
            pcall(buildGUI)
        end
    end
end)

print("[BOBLOX] v0.6 Roube um Ovo carregado | Desenvolvedor Tom")