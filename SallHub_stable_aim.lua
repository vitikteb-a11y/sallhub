-- SALL HUB | AXIOM MONO EDITION (FULL · AIM REWRITE)
-- Silent aim: история позиций, упреждение на RTT + интерполяцию, авто-wallbang, повторные выстрелы.

-- ============================================================
-- INTRO: затухание экрана + роза + выбор
-- ============================================================
local function runIntro()
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local TweenService = game:GetService("TweenService")

    local CFG = {
        SCALE = 0.085, DOT = 0.11, CENTER_Y = 0.45, TILT = 25,
        BUD_TIME = 0.9,    -- бутон держится меньше
        BLOOM_TIME = 2.3,  -- раскрывается быстрее
        STAGGER = 0.07,    -- задержка раскрытия между слоями лепестков
        SPIN = 0.35,
        FADE_TIME = 0.8,
        SHIFT_X = 0.32,    -- куда отъезжает роза
        BUTTON_X = 0.7,    -- где стоят кнопки
        BUTTON_W = 300, BUTTON_H = 54,
    }

    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local old = playerGui:FindFirstChild("SallIntro")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "SallIntro"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 2147483647
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local back = Instance.new("Frame")
    back.Size = UDim2.fromScale(1, 1)
    back.BackgroundColor3 = Color3.new(0, 0, 0)
    back.BackgroundTransparency = 1
    back.BorderSizePixel = 0
    back.Parent = gui
    gui.Parent = playerGui

    -- Экран затухает
    TweenService:Create(back, TweenInfo.new(CFG.FADE_TIME, Enum.EasingStyle.Sine), {BackgroundTransparency = 0}):Play()

    -- Мягкое свечение за розой: три круга, растут вместе с раскрытием
    local halos = {}
    for i = 1, 3 do
        local halo = Instance.new("Frame")
        halo.AnchorPoint = Vector2.new(0.5, 0.5)
        halo.BackgroundColor3 = Color3.new(1, 1, 1)
        halo.BackgroundTransparency = 1
        halo.BorderSizePixel = 0
        halo.ZIndex = 1000
        halo.Parent = back
        Instance.new("UICorner", halo).CornerRadius = UDim.new(1, 0)
        halos[i] = halo
    end

    -- Точки создаются пачками, чтобы не подвешивать игру
    local created = 0
    local function newDot(shade, size)
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.BackgroundColor3 = Color3.fromRGB(shade, shade, shade)
        f.BorderSizePixel = 0
        Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
        f.Parent = back
        created = created + 1
        if created % 250 == 0 then task.wait() end
        return { frame = f, size = (size or CFG.DOT) }
    end

    local parts = {}
    local function add(part)
        parts[#parts + 1] = part
        return #parts
    end

    -- Слои лепестков: количество, длина, полуширина, раскрытие (градусы), поворот слоя, точек в ширину
    local LAYERS = {
        { n = 3, len = 1.5,  wid = 0.55, open = 0,  turn = 0.0, cols = 7 },
        { n = 3, len = 1.8,  wid = 0.75, open = 8,  turn = 2.1, cols = 7 },
        { n = 4, len = 2.1,  wid = 0.95, open = 20, turn = 0.7, cols = 9 },
        { n = 5, len = 2.4,  wid = 1.15, open = 36, turn = 1.3, cols = 9 },
        { n = 5, len = 2.65, wid = 1.35, open = 54, turn = 1.9, cols = 11 },
        { n = 6, len = 2.9,  wid = 1.5,  open = 62, turn = 0.4, cols = 11 },
        { n = 6, len = 3.1,  wid = 1.65, open = 78, turn = 1.0, cols = 13 },
    }
    local ROWS = 10
    local LAYER_COUNT = #LAYERS

    local rng = Random.new(7)
    local petals = {}
    for li, layer in ipairs(LAYERS) do
        for k = 1, layer.n do
            local petal = {
                layer = layer, index = li, cols = layer.cols, dots = {},
                angle = layer.turn + (k - 1) * 2 * math.pi / layer.n + rng:NextNumber(-0.08, 0.08),
                lenScale = rng:NextNumber(0.95, 1.05),
                widScale = rng:NextNumber(0.94, 1.06),
                openJit = rng:NextNumber(-4, 4),
                phase = rng:NextNumber(0, 6.28),
            }
            local veinCol = math.floor((layer.cols + 1) / 2)
            for r = 1, ROWS do
                petal.dots[r] = {}
                local t = (r - 1) / (ROWS - 1)
                for c = 1, layer.cols do
                    -- край лепестка ярче, жилка темнее, к кончику светлее
                    local edge = (r == ROWS or c == 1 or c == layer.cols)
                    local shade = 255
                    if not edge then
                        shade = math.floor((135 + 95 * t ^ 0.8) * (0.8 + 0.2 * li / LAYER_COUNT) - (c == veinCol and 22 or 0))
                    end
                    petal.dots[r][c] = add(newDot(shade, edge and CFG.DOT * 1.2 or CFG.DOT))
                end
            end
            petals[#petals + 1] = petal
        end
    end

    -- Неподвижные по форме точки: стебель, шипы, листья, чашелистики, завязь
    local static = {}
    local function addStatic(pos, shade, size)
        static[add(newDot(shade, size))] = pos
    end

    -- Стебель с лёгким изгибом
    for i = 0, 36 do
        local cx = 0.28 * math.sin(i * 0.1)
        for j = 0, 2 do
            local a = j * 2 * math.pi / 3
            addStatic(Vector3.new(cx + math.cos(a) * 0.13, -0.5 - i * 0.12, math.sin(a) * 0.13), 175, 0.10)
        end
    end

    -- Шипы
    for _, thorn in ipairs({ { 8, 0.5 }, { 17, 2.6 }, { 26, 4.4 } }) do
        local base = Vector3.new(0.28 * math.sin(thorn[1] * 0.1), -0.5 - thorn[1] * 0.12, 0)
        local dir = Vector3.new(math.cos(thorn[2]), 0, math.sin(thorn[2]))
        for q = 0, 3 do
            addStatic(base + dir * (0.12 + 0.07 * q) + Vector3.new(0, 0.04 * q, 0), 235, 0.08 - 0.012 * q)
        end
    end

    -- Листья: средняя жилка и зубчатый край
    for _, leaf in ipairs({ { -2.0, 0.9, 1.25 }, { -3.2, 3.9, 1.05 } }) do
        local yy, ang, sz = leaf[1], leaf[2], leaf[3]
        local base = Vector3.new(0.28 * math.sin(((-yy - 0.5) / 0.12) * 0.1), yy, 0)
        local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
        local side = Vector3.new(-math.sin(ang), 0, math.cos(ang))
        for i = 1, 8 do
            local t = i / 8
            local mid = base + dir * (0.15 + sz * 1.5 * t) + Vector3.new(0, 0.55 * math.sin(math.pi * t * 0.9) - 0.35 * t * t, 0)
            local w = 0.42 * sz * math.max(0, math.sin(math.pi * t)) ^ 0.8
            addStatic(mid, 215, 0.09)
            for _, j in ipairs({ -2, -1, 1, 2 }) do
                local tooth = 0
                if math.abs(j) == 2 then tooth = (i % 2 == 0) and 0.05 or -0.05 end
                addStatic(mid + side * (w * j / 2 + tooth * 0.5) + Vector3.new(0, -0.04 * math.abs(j), 0), 150 + 25 * math.abs(j), 0.085)
            end
        end
    end

    -- Чашелистики
    for k = 0, 4 do
        local a = k * 2 * math.pi / 5 + 0.3
        local dir = Vector3.new(math.cos(a), 0, math.sin(a))
        local side = Vector3.new(-math.sin(a), 0, math.cos(a))
        for i = 1, 12 do
            local t = i / 12
            local w = 0.26 * math.sin(math.pi * t) * (1 - 0.35 * t)
            local base = dir * (0.16 + 1.35 * t) + Vector3.new(0, -0.95 * t * t + 0.05, 0)
            for j = -1, 1 do
                addStatic(base + side * (w * j), j ~= 0 and 205 or 235, 0.085)
            end
        end
    end

    -- Завязь под цветком
    for i = 0, 6 do
        local t = i / 6
        local rad = 0.2 * math.sin(math.pi * (0.3 + 0.6 * t)) + 0.05
        for j = 0, 5 do
            local a = j * math.pi / 3
            addStatic(Vector3.new(math.cos(a) * rad, -0.1 - 0.4 * t, math.sin(a) * rad), 170, 0.095)
        end
    end

    -- Искры медленно поднимаются вверх
    local sparks = {}
    for _ = 1, 90 do
        sparks[#sparks + 1] = {
            index = add(newDot(255, 0.05)),
            base = Vector3.new(rng:NextNumber(-6.5, 6.5), rng:NextNumber(-4, 7), rng:NextNumber(-6.5, 6.5)),
            speed = rng:NextNumber(0.25, 0.7),
        }
    end

    local function lerp(a, b, t)
        return a + (b - a) * t
    end

    local function petalShape(petal, bloom, out)
        local layer = petal.layer
        local step = layer.len * petal.lenScale / (ROWS - 1)
        local radius, height = 0.12, (LAYER_COUNT - petal.index) * 0.04
        local openAngle = layer.open + petal.openJit
        local cols = petal.cols
        for r = 1, ROWS do
            local t = (r - 1) / (ROWS - 1)
            -- угол от вертикали: бутон загибается внутрь, цветок отгибается наружу
            local closed = 62 - 95 * t
            local openA = lerp(20, openAngle, t) + openAngle * 0.3 * t * t
            local phi = math.rad(lerp(closed, openA, bloom))
            if r > 1 then
                radius = math.max(0.07, radius + math.sin(phi) * step)
                height = height + math.cos(phi) * step
            end
            local half = layer.wid * petal.widScale * math.max(0, math.sin(math.pi * (0.08 + 0.8 * t))) ^ 0.85
            local spread = math.min(half / math.max(radius, 0.4), 1.35)
            -- волнистый край у раскрытых наружных лепестков
            local ruffle = 0
            if t > 0.7 then
                ruffle = (t - 0.7) / 0.3 * bloom * petal.index / LAYER_COUNT * 0.06
            end
            for c = 1, cols do
                local s = (c - 1) / (cols - 1) * 2 - 1
                local a = petal.angle + s * spread
                local rr = radius * (1 + 0.05 * s * s) + petal.index * 0.02
                local y = height - 0.35 * s * s * t
                if ruffle > 0 then
                    y = y + math.sin(s * math.pi * 3 + petal.phase) * ruffle
                end
                out[petal.dots[r][c]] = Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
            end
        end
    end

    local positions = {}
    for i, pos in pairs(static) do
        positions[i] = pos
    end
    for _, spark in ipairs(sparks) do
        positions[spark.index] = spark.base
    end

    local centerX = 0.5
    local roseAlpha = 0
    local started = os.clock() + CFG.FADE_TIME * 0.5
    local lastX = -1
    local bloomDone = false
    local frameIndex = 0

    local connection = RunService.RenderStepped:Connect(function()
        frameIndex = frameIndex + 1
        local time = math.max(0, os.clock() - started)
        local x = math.clamp((time - CFG.BUD_TIME) / CFG.BLOOM_TIME, 0, 1)
        if x >= 1 then bloomDone = true end

        -- Слои раскрываются по очереди: внутренние первыми
        if x ~= lastX then
            for _, petal in ipairs(petals) do
                local span = 1 - CFG.STAGGER * (LAYER_COUNT - 1)
                local lb = math.clamp((x - (petal.index - 1) * CFG.STAGGER) / span, 0, 1)
                petalShape(petal, lb * lb * (3 - 2 * lb), positions)
            end
            lastX = x
        end

        for _, spark in ipairs(sparks) do
            local py = ((spark.base.Y + 4 + time * spark.speed) % 11) - 4
            positions[spark.index] = Vector3.new(spark.base.X, py, spark.base.Z)
        end

        roseAlpha = math.min(1, roseAlpha + 0.04)
        local view = back.AbsoluteSize
        local unit = view.Y * CFG.SCALE
        local cx, cy = view.X * centerX, view.Y * CFG.CENTER_Y

        for i, halo in ipairs(halos) do
            local size = view.Y * (0.5 + 0.3 * i) * (0.85 + 0.15 * x)
            halo.Size = UDim2.fromOffset(size, size)
            halo.Position = UDim2.fromOffset(cx, cy)
            halo.BackgroundTransparency = 1 - roseAlpha * (0.03 + 0.05 * x) / i
        end

        local rotation = CFrame.Angles(math.rad(CFG.TILT), 0, 0) * CFrame.Angles(0, time * CFG.SPIN, 0)
        for i = 1, #parts do
            local p = rotation:VectorToWorldSpace(positions[i])
            local k = 18 / (18 - p.Z)
            local dot = parts[i]
            dot.frame.Position = UDim2.fromOffset(cx + p.X * unit * k, cy - p.Y * unit * k)
            -- тяжёлые свойства обновляем через кадр, половина точек за раз
            if (frameIndex + i) % 2 == 0 then
                local size = math.max(1, dot.size * unit * k)
                dot.frame.Size = UDim2.fromOffset(size, size)
                dot.frame.ZIndex = math.floor(p.Z * 100) + 2000
                -- глубина: дальние точки тусклее
                local bright = math.clamp(0.72 + 0.1 * p.Z, 0.35, 1)
                dot.frame.BackgroundTransparency = 1 - roseAlpha * bright
            end
        end
    end)

    repeat task.wait() until bloomDone

    -- Роза плавно отъезжает влево
    local shift = Instance.new("NumberValue")
    shift.Value = 0.5
    shift.Changed:Connect(function(v) centerX = v end)
    TweenService:Create(shift, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Value = CFG.SHIFT_X}):Play()
    task.wait(0.35)

    -- Кнопки-«таблетки» вырастают из центра своей позиции
    local choice = Instance.new("BindableEvent")
    local buttons = {}
    local function makePill(text, yScale, primary, delay)
        local b = Instance.new("TextButton")
        b.AnchorPoint = Vector2.new(0.5, 0.5)
        b.Size = UDim2.fromOffset(CFG.BUTTON_W, CFG.BUTTON_H)
        b.Position = UDim2.fromScale(CFG.BUTTON_X, yScale)
        b.BackgroundColor3 = Color3.new(0, 0, 0)
        b.BackgroundTransparency = 1
        b.TextColor3 = Color3.new(1, 1, 1)
        b.TextTransparency = 1
        b.Text = text
        b.Font = Enum.Font.GothamBold
        b.TextSize = 18
        b.AutoButtonColor = false
        b.ZIndex = 5000
        b.Parent = back
        Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)

        local stroke = Instance.new("UIStroke", b)
        stroke.Color = Color3.new(1, 1, 1)
        stroke.Thickness = 2
        stroke.Transparency = 1
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        -- UIScale растёт от центра кнопки: вместе с рамкой и текстом
        local scale = Instance.new("UIScale", b)
        scale.Scale = 0.01

        local state = { ready = false }
        local function tweenScale(value, time, style, direction)
            TweenService:Create(scale, TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), {Scale = value}):Play()
        end

        task.delay(delay, function()
            tweenScale(1, 0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            TweenService:Create(b, TweenInfo.new(0.3, Enum.EasingStyle.Sine), {BackgroundTransparency = 0, TextTransparency = 0}):Play()
            TweenService:Create(stroke, TweenInfo.new(0.3, Enum.EasingStyle.Sine), {Transparency = 0}):Play()
            task.wait(0.55)
            state.ready = true
        end)

        b.MouseEnter:Connect(function() if state.ready then tweenScale(1.05, 0.15) end end)
        b.MouseLeave:Connect(function() if state.ready then tweenScale(1, 0.15) end end)
        b.MouseButton1Down:Connect(function() if state.ready then tweenScale(0.96, 0.08) end end)
        b.MouseButton1Up:Connect(function() if state.ready then tweenScale(1.05, 0.08) end end)
        b.MouseButton1Click:Connect(function() if state.ready then choice:Fire(primary) end end)

        buttons[#buttons + 1] = { button = b, scale = scale, stroke = stroke, state = state }
    end
    makePill("Запустить хаб", 0.38, true, 0)
    makePill("Не запускать", 0.58, false, 0.12)

    local launch = choice.Event:Wait()

    -- Кнопки схлопываются в центр, всё гаснет
    for _, item in ipairs(buttons) do
        item.state.ready = false
        item.button.Active = false
        TweenService:Create(item.scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.01}):Play()
        TweenService:Create(item.button, TweenInfo.new(0.25, Enum.EasingStyle.Sine), {BackgroundTransparency = 1, TextTransparency = 1}):Play()
        TweenService:Create(item.stroke, TweenInfo.new(0.25, Enum.EasingStyle.Sine), {Transparency = 1}):Play()
    end
    local fade = 0
    while fade < 1 do
        fade = math.min(1, fade + task.wait() / 0.5)
        roseAlpha = 1 - fade
        back.BackgroundTransparency = fade
    end

    connection:Disconnect()
    gui:Destroy()
    choice:Destroy()
    shift:Destroy()
    return launch
end

if not runIntro() then
    return
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local DEFAULT_SPEED = 16
local DEFAULT_JUMP = 50
local OWN_SOUND_TAG = "SallHubOwnSound" -- метка наших Sound-инстансов (чтобы не глушить самих себя)

local Theme = {
    Bg          = Color3.fromRGB(0, 0, 0),
    Surface     = Color3.fromRGB(8, 8, 8),
    Card        = Color3.fromRGB(16, 16, 16),
    CardHover   = Color3.fromRGB(26, 26, 26),
    Stroke      = Color3.fromRGB(45, 45, 45),
    Accent      = Color3.fromRGB(240, 240, 240),
    AccentDark  = Color3.fromRGB(90, 90, 90),
    AccentDim   = Color3.fromRGB(165, 165, 165),
    Green       = Color3.fromRGB(80, 220, 130),
    Red         = Color3.fromRGB(230, 70, 70),
    Text        = Color3.fromRGB(240, 240, 240),
    TextDim     = Color3.fromRGB(140, 140, 140),
}

local ROLE_COLORS = {
    Innocent = Color3.fromRGB(0, 255, 80),
    Sheriff  = Color3.fromRGB(0, 0, 255),
    Hero     = Color3.fromRGB(0, 0, 255),
    Murderer = Color3.fromRGB(225, 0, 0),
    Unknown  = Color3.fromRGB(200, 200, 200),
}

local W, H = 500, 300
local SIDEBAR = 158   -- ширина левой колонки (лого + вкладки) — узкая, не половина меню
local PAD = 14
local HEADER_H = 78   -- высота блока "SH" + "sall hub"
local MIN_W, MAX_W = 380, 1000
local MIN_H, MAX_H = 300, 760
local currentW, currentH = W, H -- меняется ручкой растяжения
local function startPosFor(w, h) return UDim2.new(0.5, -w/2, 0.5, -h/2) end
local START_POS = startPosFor(W, H)

-- Флаги
local SilentAimEnabled  = true
local WallbangEnabled   = true
local PredictionEnabled = true
local SpinEnabled  = false
local SpinSpeed    = 10
local BhopEnabled  = false

-- ============================================================
-- GUI ROOT
-- ============================================================
local PlayerGui = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
for _, gui in ipairs(PlayerGui:GetChildren()) do
    if gui.Name == "SallCheatUI" or gui.Name == "SallAnim" or gui.Name == "SallCrosshair" then
        gui:Destroy()
    end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SallCheatUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 2147483647
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local BtnLayer = Instance.new("Frame")
BtnLayer.Name = "SallBtnLayer"
BtnLayer.Size = UDim2.new(1, 0, 1, 0)
BtnLayer.BackgroundTransparency = 1
BtnLayer.ZIndex = 100
BtnLayer.Parent = ScreenGui

local Trigger = Instance.new("TextButton")
Trigger.Size = UDim2.new(0, 200, 0, 4)
Trigger.Position = UDim2.new(0.5, 20, 1, -6)
Trigger.AnchorPoint = Vector2.new(0.5, 1)
Trigger.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Trigger.BackgroundTransparency = 0.15
Trigger.Text = ""
Trigger.AutoButtonColor = false
Trigger.Active = true
Trigger.ZIndex = 101
Trigger.Parent = BtnLayer
Instance.new("UICorner", Trigger).CornerRadius = UDim.new(1, 0)

local ShotBtn = Instance.new("TextButton")
ShotBtn.Size = UDim2.new(0, 200, 0, 56)
ShotBtn.Position = UDim2.new(0.5, -100, 0.5, -70)
ShotBtn.BackgroundColor3 = Theme.Surface
ShotBtn.BackgroundTransparency = 0.15
ShotBtn.Text = "SHOT MURDER"
ShotBtn.TextColor3 = Theme.Text
ShotBtn.TextSize = 16
ShotBtn.Font = Enum.Font.GothamBold
ShotBtn.AutoButtonColor = false
ShotBtn.Active = true
ShotBtn.Visible = false
ShotBtn.ZIndex = 101
ShotBtn.Parent = BtnLayer
Instance.new("UICorner", ShotBtn).CornerRadius = UDim.new(0, 8)

local KnifeBtn = Instance.new("TextButton")
KnifeBtn.Size = UDim2.new(0, 200, 0, 56)
KnifeBtn.Position = UDim2.new(0.5, -100, 0.5, 10)
KnifeBtn.BackgroundColor3 = Theme.Surface
KnifeBtn.BackgroundTransparency = 0.15
KnifeBtn.Text = "THROW KNIFE"
KnifeBtn.TextColor3 = Theme.Text
KnifeBtn.TextSize = 16
KnifeBtn.Font = Enum.Font.GothamBold
KnifeBtn.AutoButtonColor = false
KnifeBtn.Active = true
KnifeBtn.Visible = false
KnifeBtn.ZIndex = 101
KnifeBtn.Parent = BtnLayer
Instance.new("UICorner", KnifeBtn).CornerRadius = UDim.new(0, 8)

-- Снег в меню
local MenuSnowCanvas = Instance.new("Frame")
MenuSnowCanvas.Size = UDim2.new(1, 0, 1, 0)
MenuSnowCanvas.BackgroundTransparency = 1
MenuSnowCanvas.ClipsDescendants = true
MenuSnowCanvas.ZIndex = 0
MenuSnowCanvas.Parent = nil

local MenuSnowEnabled = true
local snowDots = {}
local function createSnowDot()
    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, math.random(2, 5), 0, math.random(2, 5))
    dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    dot.BackgroundTransparency = math.random(30, 85) / 100
    dot.BorderSizePixel = 0
    dot.ZIndex = 0
    dot.Position = UDim2.new(math.random(), 0, -0.05, 0)
    dot.Parent = MenuSnowCanvas
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    snowDots[#snowDots+1] = {
        frame = dot,
        speed = math.random(15, 70) / 1000,
        drift = math.random(-6, 6) / 1000,
    }
end

task.spawn(function()
    while true do
        task.wait(0.12)
        if MenuSnowEnabled then
            if #snowDots < 80 then createSnowDot() end
            if #snowDots < 80 then createSnowDot() end
        end
    end
end)

RunService.RenderStepped:Connect(function()
    if not MenuSnowEnabled then return end
    for i = #snowDots, 1, -1 do
        local d = snowDots[i]
        if not d.frame or not d.frame.Parent then
            table.remove(snowDots, i)
        else
            local pos = d.frame.Position
            local newY = pos.Y.Scale + d.speed
            local newX = pos.X.Scale + d.drift
            if newY > 1.05 then
                d.frame:Destroy()
                table.remove(snowDots, i)
            else
                d.frame.Position = UDim2.new(newX, 0, newY, 0)
            end
        end
    end
end)

local function setMenuSnowEnabled(state)
    MenuSnowEnabled = state
    MenuSnowCanvas.Visible = state
    if not state then
        for i = #snowDots, 1, -1 do
            local d = snowDots[i]
            if d.frame then d.frame:Destroy() end
            table.remove(snowDots, i)
        end
    end
end

-- ============================================================
-- ГЛАВНОЕ МЕНЮ
-- ============================================================
local Menu = Instance.new("Frame")
Menu.Size = UDim2.new(0, W, 0, H)
Menu.Position = START_POS
Menu.Visible = false
Menu.Active = true
Menu.Draggable = true
Menu.ClipsDescendants = true
Menu.Parent = ScreenGui
Menu.BackgroundColor3 = Theme.Bg
Menu.BorderSizePixel = 0
Menu.ZIndex = 200
Instance.new("UICorner", Menu).CornerRadius = UDim.new(0, 20)
local menuStroke = Instance.new("UIStroke", Menu)
menuStroke.Color = Theme.Stroke
menuStroke.Thickness = 1
menuStroke.Transparency = 0.4

MenuSnowCanvas.Parent = Menu
MenuSnowCanvas.ZIndex = 0

local Header = Instance.new("Frame")
Header.Size = UDim2.new(0, SIDEBAR, 0, HEADER_H)
Header.Position = UDim2.new(0, PAD, 0, PAD)
Header.BackgroundTransparency = 1
Header.Active = true
Header.ZIndex = 202
Header.Parent = Menu

-- "SH" — обычный градиентный текст (без плашки/бейджа) с мягким
-- свечением (вторая, более крупная и прозрачная копия текста позади) —
-- в do...end, переменные нужны только тут.
do
    -- Примечание: Roblox TextLabel не поддерживает наклон (italic-skew) как
    -- CSS — есть только Rotation, который крутит всю надпись целиком, а не
    -- скашивает буквы. Поэтому слово "SH" собрано из двух прямых, жирных
    -- букв разного цвета (бело-серая "S" + фиолетовая "H"), как ближайшая
    -- точная замена макету без наклона.
    local LogoGlow = Instance.new("TextLabel")
    LogoGlow.Size = UDim2.new(0, 150, 0, 48)
    LogoGlow.Position = UDim2.new(0, -2, 0, -2)
    LogoGlow.BackgroundTransparency = 1
    LogoGlow.Text = "SH"
    LogoGlow.TextColor3 = Theme.Accent
    LogoGlow.TextTransparency = 0.55
    LogoGlow.Font = Enum.Font.GothamBlack
    LogoGlow.TextSize = 46
    LogoGlow.TextXAlignment = Enum.TextXAlignment.Left
    LogoGlow.ZIndex = 202
    LogoGlow.Parent = Header

    local LogoS = Instance.new("TextLabel")
    LogoS.Size = UDim2.new(0, 48, 0, 44)
    LogoS.BackgroundTransparency = 1
    LogoS.Text = "S"
    LogoS.TextColor3 = Color3.fromRGB(240, 240, 240)
    LogoS.Font = Enum.Font.GothamBlack
    LogoS.TextSize = 40
    LogoS.TextXAlignment = Enum.TextXAlignment.Left
    LogoS.ZIndex = 203
    LogoS.Parent = Header
    local sGradient = Instance.new("UIGradient", LogoS)
    sGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 165, 165)),
    })
    sGradient.Rotation = 60

    local LogoH = Instance.new("TextLabel")
    LogoH.Size = UDim2.new(0, 48, 0, 44)
    LogoH.Position = UDim2.new(0, 24, 0, 0)
    LogoH.BackgroundTransparency = 1
    LogoH.Text = "H"
    LogoH.TextColor3 = Theme.Accent
    LogoH.Font = Enum.Font.GothamBlack
    LogoH.TextSize = 40
    LogoH.TextXAlignment = Enum.TextXAlignment.Left
    LogoH.ZIndex = 203
    LogoH.Parent = Header
    local hGradient = Instance.new("UIGradient", LogoH)
    hGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.Accent),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 170, 170)),
    })
    hGradient.Rotation = 60

    -- Тонкая вертикальная чёрточка справа от лого (как в макете)
    local HeaderTick = Instance.new("Frame")
    HeaderTick.Size = UDim2.new(0, 1, 0, 40)
    HeaderTick.Position = UDim2.new(0, SIDEBAR - 2, 0, 10)
    HeaderTick.BackgroundColor3 = Theme.Stroke
    HeaderTick.BackgroundTransparency = 0.25
    HeaderTick.BorderSizePixel = 0
    HeaderTick.ZIndex = 202
    HeaderTick.Parent = Header

    -- Тихая "дышащая" подсветка — одна из мелких анимаций меню
    task.spawn(function()
        while LogoGlow.Parent do
            TweenService:Create(LogoGlow, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {TextTransparency = 0.85}):Play()
            task.wait(1.6)
            TweenService:Create(LogoGlow, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {TextTransparency = 0.35}):Play()
            task.wait(1.6)
        end
    end)
end

local SubTitle = Instance.new("TextLabel")
SubTitle.Size = UDim2.new(1, 0, 0, 20)
SubTitle.Position = UDim2.new(0, 3, 0, 50)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "sall hub"
SubTitle.TextColor3 = Theme.TextDim
SubTitle.Font = Enum.Font.Gotham
SubTitle.TextSize = 16
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.ZIndex = 203
SubTitle.Parent = Header

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 36, 0, 36)
CloseBtn.Position = UDim2.new(1, -50, 0, 14)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Theme.Text
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 22
CloseBtn.AutoButtonColor = false
CloseBtn.BackgroundColor3 = Theme.Card
CloseBtn.BackgroundTransparency = 0.25
CloseBtn.ZIndex = 203
CloseBtn.Parent = Menu
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 10)
local closeStroke = Instance.new("UIStroke", CloseBtn)
closeStroke.Color = Theme.Stroke
closeStroke.Thickness = 1
closeStroke.Transparency = 0.4
CloseBtn.MouseEnter:Connect(function()
    TweenService:Create(CloseBtn, TweenInfo.new(0.12), {BackgroundColor3 = Theme.CardHover, BackgroundTransparency = 0}):Play()
end)
CloseBtn.MouseLeave:Connect(function()
    TweenService:Create(CloseBtn, TweenInfo.new(0.12), {BackgroundColor3 = Theme.Card, BackgroundTransparency = 0.25}):Play()
end)

-- Вертикальный разделитель между левой колонкой (лого+вкладки) и
-- контентом справа — как в макете (а не горизонтальная линия под шапкой)
local Divider = Instance.new("Frame")
Divider.Size = UDim2.new(0, 1, 1, -PAD*2)
Divider.Position = UDim2.new(0, PAD + SIDEBAR + 14, 0, PAD)
Divider.BackgroundColor3 = Theme.Stroke
Divider.BackgroundTransparency = 0.3
Divider.BorderSizePixel = 0
Divider.ZIndex = 202
Divider.Parent = Menu

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, SIDEBAR, 1, -(PAD + HEADER_H + 10 + PAD))
Sidebar.Position = UDim2.new(0, PAD, 0, PAD + HEADER_H + 10)
Sidebar.BackgroundTransparency = 1
Sidebar.ZIndex = 202
Sidebar.Parent = Menu

local SidebarLayout = Instance.new("UIListLayout")
SidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
SidebarLayout.Padding = UDim.new(0, 6)
SidebarLayout.Parent = Sidebar

-- Фоновый водяной знак "SH" + дугообразный "свуш" справа — чисто
-- декоративный слой позади контента, не кликабелен (Active не ставим).
do
    local Watermark = Instance.new("Frame")
    Watermark.Size = UDim2.new(1, 0, 1, 0)
    Watermark.BackgroundTransparency = 1
    Watermark.ClipsDescendants = true
    Watermark.ZIndex = 201
    Watermark.Parent = Menu

    local WatermarkText = Instance.new("TextLabel")
    WatermarkText.AnchorPoint = Vector2.new(0.5, 0.5)
    WatermarkText.Position = UDim2.new(0.74, 0, 0.5, 0)
    WatermarkText.Size = UDim2.new(0, 560, 0, 280)
    WatermarkText.BackgroundTransparency = 1
    WatermarkText.Text = "SH"
    WatermarkText.Font = Enum.Font.GothamBlack
    WatermarkText.TextScaled = true
    WatermarkText.TextColor3 = Theme.Accent
    WatermarkText.TextTransparency = 0.94
    WatermarkText.ZIndex = 201
    WatermarkText.Parent = Watermark

    local Swoosh = Instance.new("Frame")
    Swoosh.AnchorPoint = Vector2.new(0.5, 0.5)
    Swoosh.Position = UDim2.new(0.78, 0, 0.6, 0)
    Swoosh.Size = UDim2.new(0, 520, 0, 190)
    Swoosh.Rotation = -8
    Swoosh.BackgroundTransparency = 1
    Swoosh.ZIndex = 201
    Swoosh.Parent = Watermark
    Instance.new("UICorner", Swoosh).CornerRadius = UDim.new(1, 0)
    local swooshStroke = Instance.new("UIStroke", Swoosh)
    swooshStroke.Color = Theme.Accent
    swooshStroke.Thickness = 1.4
    swooshStroke.Transparency = 0.85
    local swooshGradient = Instance.new("UIGradient", swooshStroke)
    swooshGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.25),
        NumberSequenceKeypoint.new(1, 1),
    })
end

local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -(PAD + SIDEBAR + 29 + PAD), 1, -PAD*2)
Content.Position = UDim2.new(0, PAD + SIDEBAR + 29, 0, PAD)
Content.BackgroundTransparency = 1
Content.ZIndex = 202
Content.Parent = Menu

-- ============================================================
-- РАСТЯЖЕНИЕ ОКНА (ручка в углу)
-- ============================================================
local ResizeHandle = Instance.new("Frame")
ResizeHandle.Size = UDim2.new(0, 18, 0, 18)
ResizeHandle.Position = UDim2.new(1, -20, 1, -20)
ResizeHandle.BackgroundTransparency = 1
ResizeHandle.Active = true
ResizeHandle.ZIndex = 210
ResizeHandle.Parent = Menu

local grip = Instance.new("TextLabel")
grip.Size = UDim2.new(1, 0, 1, 0)
grip.BackgroundTransparency = 1
grip.Text = "⋰"
grip.Rotation = 90
grip.TextColor3 = Theme.TextDim
grip.Font = Enum.Font.GothamBold
grip.TextSize = 16
grip.ZIndex = 210
grip.Parent = ResizeHandle
ResizeHandle.MouseEnter:Connect(function() grip.TextColor3 = Theme.Accent end)
ResizeHandle.MouseLeave:Connect(function() grip.TextColor3 = Theme.TextDim end)

local resizing = false
local resizeStart, sizeStart
ResizeHandle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = true
        resizeStart = input.Position
        sizeStart = Vector2.new(currentW, currentH)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - resizeStart
        currentW = math.clamp(sizeStart.X + delta.X, MIN_W, MAX_W)
        currentH = math.clamp(sizeStart.Y + delta.Y, MIN_H, MAX_H)
        Menu.Size = UDim2.new(0, currentW, 0, currentH)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = false
    end
end)

-- ============================================================
-- ПЕРЕТАСКИВАНИЕ
-- ============================================================
local dragging = false
local dragStart, startPos
Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = input.Position; startPos = Menu.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        Menu.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- ============================================================
-- ХЕЛПЕРЫ
-- ============================================================
local function makeCard(parent, title)
    local Card = Instance.new("Frame")
    Card.Size = UDim2.new(1, 0, 0, 0)
    Card.AutomaticSize = Enum.AutomaticSize.Y
    Card.BackgroundColor3 = Theme.Surface
    Card.BorderSizePixel = 0
    Card.ZIndex = 203
    Card.Parent = parent
    Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 7)
    local stroke = Instance.new("UIStroke", Card); stroke.Color = Theme.Stroke; stroke.Thickness = 1
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Padding = UDim.new(0, 5); layout.Parent = Card
    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 8); padding.PaddingBottom = UDim.new(0, 8)
    padding.PaddingLeft = UDim.new(0, 10); padding.PaddingRight = UDim.new(0, 10)
    padding.Parent = Card
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 14); lbl.BackgroundTransparency = 1
    lbl.Text = title; lbl.TextColor3 = Theme.TextDim
    lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 8
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 204; lbl.Parent = Card
    return Card
end

-- Звук клика интерфейса (6895079853). Помечен как свой, чтобы не глушиться опцией «глушить звук выстрела».
local uiClickSound = Instance.new("Sound")
uiClickSound.Name = "SallHubUiClick"
uiClickSound.SoundId = "rbxassetid://6895079853"
uiClickSound.Volume = 0.7
uiClickSound:SetAttribute(OWN_SOUND_TAG, true)
uiClickSound.Parent = ScreenGui
task.spawn(function()
    pcall(function() game:GetService("ContentProvider"):PreloadAsync({uiClickSound}) end)
end)

---Проиграть звук клика интерфейса.
local function playUiClick()
    uiClickSound.TimePosition = 0
    uiClickSound:Play()
end

local function makeToggle(parent, text, default, callback)
    local Row = Instance.new("Frame")
    Row.Size = UDim2.new(1, 0, 0, 22); Row.BackgroundTransparency = 1; Row.ZIndex = 204; Row.Parent = parent
    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -40, 1, 0); Label.BackgroundTransparency = 1
    Label.Text = text; Label.TextColor3 = Theme.Text; Label.Font = Enum.Font.GothamBold
    Label.TextSize = 10; Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.ZIndex = 204; Label.Parent = Row
    local state = default
    local Switch = Instance.new("TextButton")
    Switch.Size = UDim2.new(0, 26, 0, 14); Switch.Position = UDim2.new(1, -26, 0.5, -7)
    Switch.BackgroundColor3 = state and Theme.Accent or Theme.Stroke
    Switch.Text = ""; Switch.AutoButtonColor = false; Switch.ZIndex = 204; Switch.Parent = Row
    Instance.new("UICorner", Switch).CornerRadius = UDim.new(1, 0)
    local Knob = Instance.new("Frame")
    Knob.Size = UDim2.new(0, 10, 0, 10)
    Knob.Position = state and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
    Knob.BackgroundColor3 = Theme.Bg; Knob.ZIndex = 205; Knob.Parent = Switch
    Instance.new("UICorner", Knob).CornerRadius = UDim.new(1, 0)
    Switch.MouseButton1Click:Connect(function()
        state = not state
        playUiClick()
        TweenService:Create(Switch, TweenInfo.new(0.15), {BackgroundColor3 = state and Theme.Accent or Theme.Stroke}):Play()
        TweenService:Create(Knob, TweenInfo.new(0.15), {Position = state and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)}):Play()
        callback(state)
    end)
    return Row
end

---Шторка настроек под строкой функции: справа появляется стрелка, настройки выезжают вниз.
---@param row Frame строка функции, которую вернул makeToggle
---@return Frame контейнер, в который кладутся слайдеры, селекторы и вложенные переключатели
local function makeDrawer(row)
    -- Освобождаем место под стрелку между названием и переключателем.
    local label = row:FindFirstChildOfClass("TextLabel")
    if label then label.Size = UDim2.new(1, -66, 1, 0) end

    local arrow = Instance.new("TextButton")
    arrow.AnchorPoint = Vector2.new(0.5, 0.5)
    arrow.Size = UDim2.new(0, 20, 0, 20); arrow.Position = UDim2.new(1, -45, 0.5, 0)
    arrow.BackgroundTransparency = 1; arrow.Text = "›"; arrow.Font = Enum.Font.GothamBold
    arrow.TextSize = 20; arrow.TextColor3 = Theme.TextDim; arrow.AutoButtonColor = false
    arrow.ZIndex = 205; arrow.Parent = row

    local drawer = Instance.new("Frame")
    drawer.Size = UDim2.new(1, 0, 0, 0); drawer.BackgroundColor3 = Theme.Card
    drawer.BorderSizePixel = 0; drawer.ClipsDescendants = true; drawer.Visible = false
    drawer.ZIndex = 204; drawer.Parent = row.Parent
    Instance.new("UICorner", drawer).CornerRadius = UDim.new(0, 5)

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, 0, 1, 0); content.BackgroundTransparency = 1
    content.ZIndex = 204; content.Parent = drawer
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Padding = UDim.new(0, 6); layout.Parent = content
    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 7); padding.PaddingBottom = UDim.new(0, 7)
    padding.PaddingLeft = UDim.new(0, 8); padding.PaddingRight = UDim.new(0, 8)
    padding.Parent = content

    -- Высота считается по строкам внутри: у всех фиксированная высота в пикселях.
    local function measure()
        local total, count = 0, 0
        for _, child in ipairs(content:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible then
                total = total + child.Size.Y.Offset
                count = count + 1
            end
        end
        return total + math.max(0, count - 1) * 6 + 14
    end

    local open = false
    arrow.MouseButton1Click:Connect(function()
        playUiClick()
        open = not open
        if open then drawer.Visible = true end
        TweenService:Create(arrow, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
            Rotation = open and 90 or 0,
            TextColor3 = open and Theme.Accent or Theme.TextDim,
        }):Play()
        local tween = TweenService:Create(drawer, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, 0, 0, open and measure() or 0),
        })
        tween:Play()
        if not open then
            tween.Completed:Connect(function()
                if not open then drawer.Visible = false end
            end)
        end
    end)

    return content
end

local function makeSlider(parent, text, min, max, default, callback, divisor)
    divisor = divisor or 1
    local function fmt(v)
        if divisor == 1 then return tostring(v) end
        return string.format("%.1f", v / divisor)
    end
    local Row = Instance.new("Frame")
    Row.Size = UDim2.new(1, 0, 0, 30); Row.BackgroundTransparency = 1; Row.ZIndex = 204; Row.Parent = parent
    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -44, 0, 11); Label.BackgroundTransparency = 1
    Label.Text = text; Label.TextColor3 = Theme.Text; Label.Font = Enum.Font.GothamBold
    Label.TextSize = 10; Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.ZIndex = 204; Label.Parent = Row
    local ValueLbl = Instance.new("TextLabel")
    ValueLbl.Size = UDim2.new(0, 40, 0, 11); ValueLbl.Position = UDim2.new(1, -40, 0, 0)
    ValueLbl.BackgroundTransparency = 1; ValueLbl.Text = fmt(default)
    ValueLbl.TextColor3 = Theme.Accent; ValueLbl.Font = Enum.Font.GothamBold
    ValueLbl.TextSize = 10; ValueLbl.TextXAlignment = Enum.TextXAlignment.Right
    ValueLbl.ZIndex = 204; ValueLbl.Parent = Row
    local Track = Instance.new("Frame")
    Track.Size = UDim2.new(1, 0, 0, 2); Track.Position = UDim2.new(0, 0, 0, 20)
    Track.BackgroundColor3 = Theme.Stroke; Track.ZIndex = 204; Track.Parent = Row
    Instance.new("UICorner", Track).CornerRadius = UDim.new(1, 0)
    local Fill = Instance.new("Frame")
    Fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    Fill.BackgroundColor3 = Theme.Accent; Fill.ZIndex = 204; Fill.Parent = Track
    Instance.new("UICorner", Fill).CornerRadius = UDim.new(1, 0)
    local SliderKnob = Instance.new("Frame")
    SliderKnob.Size = UDim2.new(0, 8, 0, 8); SliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
    SliderKnob.Position = UDim2.new((default - min) / (max - min), 0, 0.5, 0)
    SliderKnob.BackgroundColor3 = Theme.Accent; SliderKnob.ZIndex = 205; SliderKnob.Parent = Track
    Instance.new("UICorner", SliderKnob).CornerRadius = UDim.new(1, 0)
    local sliderDragging = false
    local function updateFromX(x)
        local rel = math.clamp((x - Track.AbsolutePosition.X) / Track.AbsoluteSize.X, 0, 1)
        local val = math.floor(min + (max - min) * rel + 0.5)
        Fill.Size = UDim2.new(rel, 0, 1, 0)
        SliderKnob.Position = UDim2.new(rel, 0, 0.5, 0)
        ValueLbl.Text = fmt(val)
        callback(val / divisor)
    end
    Track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliderDragging = true; updateFromX(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if sliderDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliderDragging = false
        end
    end)
    return Row
end

local function makeButton(parent, text, color, callback)
    local Btn = Instance.new("TextButton")
    Btn.Size = UDim2.new(1, 0, 0, 24); Btn.BackgroundColor3 = color or Theme.Card
    Btn.BorderSizePixel = 0; Btn.Text = text; Btn.TextColor3 = Theme.Text
    Btn.Font = Enum.Font.GothamBold; Btn.TextSize = 9
    Btn.AutoButtonColor = false; Btn.ZIndex = 204; Btn.Parent = parent
    Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 5)
    Btn.MouseEnter:Connect(function() TweenService:Create(Btn, TweenInfo.new(0.12), {BackgroundColor3 = Theme.CardHover}):Play() end)
    Btn.MouseLeave:Connect(function() TweenService:Create(Btn, TweenInfo.new(0.12), {BackgroundColor3 = color or Theme.Card}):Play() end)
    Btn.MouseButton1Click:Connect(function() playUiClick(); callback() end)
    return Btn
end

local function makeInput(parent, placeholder)
    local Box = Instance.new("TextBox")
    Box.Size = UDim2.new(1, 0, 0, 24); Box.BackgroundColor3 = Theme.Card
    Box.BorderSizePixel = 0; Box.Text = ""; Box.PlaceholderText = placeholder
    Box.TextColor3 = Theme.Text; Box.PlaceholderColor3 = Theme.TextDim
    Box.Font = Enum.Font.Gotham; Box.TextSize = 9; Box.ClearTextOnFocus = false
    Box.ZIndex = 204; Box.Parent = parent
    Instance.new("UICorner", Box).CornerRadius = UDim.new(0, 5)
    local stroke = Instance.new("UIStroke", Box); stroke.Color = Theme.Stroke; stroke.Thickness = 1
    return Box
end

local function makeFlingBtn(parent, text, color, callback)
    local Btn = Instance.new("TextButton")
    Btn.Size = UDim2.new(1, 0, 0, 32); Btn.BackgroundColor3 = color
    Btn.BorderSizePixel = 0; Btn.Text = text; Btn.TextColor3 = Theme.Text
    Btn.Font = Enum.Font.GothamBold; Btn.TextSize = 11
    Btn.AutoButtonColor = false; Btn.ZIndex = 204; Btn.Parent = parent
    Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 6)
    Btn.MouseButton1Click:Connect(function()
        playUiClick()
        TweenService:Create(Btn, TweenInfo.new(0.08), {BackgroundColor3 = Theme.Accent, TextColor3 = Theme.Bg}):Play()
        task.delay(0.2, function()
            TweenService:Create(Btn, TweenInfo.new(0.15), {BackgroundColor3 = color, TextColor3 = Theme.Text}):Play()
        end)
        callback()
    end)
    return Btn
end

-- ТАБЫ
local Tabs = {}
local ActiveTab = nil

-- buildTabIcon/createTab нужны только здесь, в do...end — чтобы не
-- занимать регистр в главной функции скрипта до конца файла.
do
-- Стилизованные векторные иконки из простых Frame (без картинок-ассетов).
-- container — квадрат 22x22, kind: "swords" | "monitor" | "wrench" | "gear"
local function buildTabIcon(container, kind, color)
    if kind == "swords" then
        for _, rot in ipairs({45, -45}) do
            local blade = Instance.new("Frame")
            blade.AnchorPoint = Vector2.new(0.5, 0.5)
            blade.Position = UDim2.new(0.5, 0, 0.5, 0)
            blade.Size = UDim2.new(0, 3, 0, 20)
            blade.Rotation = rot
            blade.BackgroundColor3 = color
            blade.BorderSizePixel = 0
            blade.ZIndex = 205
            blade.Parent = container
            Instance.new("UICorner", blade).CornerRadius = UDim.new(1, 0)
        end
    elseif kind == "monitor" then
        local screen = Instance.new("Frame")
        screen.Position = UDim2.new(0, 1, 0, 2)
        screen.Size = UDim2.new(0, 20, 0, 13)
        screen.BackgroundTransparency = 1
        screen.ZIndex = 205
        screen.Parent = container
        Instance.new("UICorner", screen).CornerRadius = UDim.new(0, 3)
        local stroke = Instance.new("UIStroke", screen)
        stroke.Color = color; stroke.Thickness = 1.6
        local stand = Instance.new("Frame")
        stand.Position = UDim2.new(0, 10, 0, 15)
        stand.Size = UDim2.new(0, 2, 0, 4)
        stand.BackgroundColor3 = color; stand.BorderSizePixel = 0
        stand.ZIndex = 205; stand.Parent = container
        local base = Instance.new("Frame")
        base.Position = UDim2.new(0, 6, 0, 19)
        base.Size = UDim2.new(0, 10, 0, 2)
        base.BackgroundColor3 = color; base.BorderSizePixel = 0
        base.ZIndex = 205; base.Parent = container
        Instance.new("UICorner", base).CornerRadius = UDim.new(1, 0)
    elseif kind == "wrench" then
        local rotator = Instance.new("Frame")
        rotator.AnchorPoint = Vector2.new(0.5, 0.5)
        rotator.Position = UDim2.new(0.5, 0, 0.5, 0)
        rotator.Size = UDim2.new(0, 20, 0, 9)
        rotator.Rotation = 45
        rotator.BackgroundTransparency = 1
        rotator.ZIndex = 205
        rotator.Parent = container
        local bar = Instance.new("Frame")
        bar.Position = UDim2.new(0, 5, 0, 3); bar.Size = UDim2.new(0, 10, 0, 3)
        bar.BackgroundColor3 = color; bar.BorderSizePixel = 0
        bar.ZIndex = 205; bar.Parent = rotator
        Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 1)
        for _, x in ipairs({0, 11}) do
            local cap = Instance.new("Frame")
            cap.Position = UDim2.new(0, x, 0, 0); cap.Size = UDim2.new(0, 9, 0, 9)
            cap.BackgroundColor3 = color; cap.BorderSizePixel = 0
            cap.ZIndex = 205; cap.Parent = rotator
            Instance.new("UICorner", cap).CornerRadius = UDim.new(1, 0)
        end
    elseif kind == "eye" then
        local outline = Instance.new("Frame")
        outline.AnchorPoint = Vector2.new(0.5, 0.5)
        outline.Position = UDim2.new(0.5, 0, 0.5, 0)
        outline.Size = UDim2.new(0, 20, 0, 12)
        outline.BackgroundTransparency = 1
        outline.ZIndex = 205
        outline.Parent = container
        Instance.new("UICorner", outline).CornerRadius = UDim.new(1, 0)
        local outlineStroke = Instance.new("UIStroke", outline)
        outlineStroke.Color = color
        outlineStroke.Thickness = 1.6
        local pupil = Instance.new("Frame")
        pupil.AnchorPoint = Vector2.new(0.5, 0.5)
        pupil.Position = UDim2.new(0.5, 0, 0.5, 0)
        pupil.Size = UDim2.new(0, 7, 0, 7)
        pupil.BackgroundColor3 = color
        pupil.BorderSizePixel = 0
        pupil.ZIndex = 205
        pupil.Parent = container
        Instance.new("UICorner", pupil).CornerRadius = UDim.new(1, 0)
    elseif kind == "gear" then
        local ring = Instance.new("Frame")
        ring.AnchorPoint = Vector2.new(0.5, 0.5)
        ring.Position = UDim2.new(0.5, 0, 0.5, 0)
        ring.Size = UDim2.new(0, 15, 0, 15)
        ring.BackgroundTransparency = 1
        ring.ZIndex = 205
        ring.Parent = container
        Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
        local ringStroke = Instance.new("UIStroke", ring)
        ringStroke.Color = color; ringStroke.Thickness = 3
        for i = 0, 5 do
            local rotator = Instance.new("Frame")
            rotator.AnchorPoint = Vector2.new(0.5, 0.5)
            rotator.Position = UDim2.new(0.5, 0, 0.5, 0)
            rotator.Size = UDim2.new(0, 22, 0, 22)
            rotator.Rotation = i * 60
            rotator.BackgroundTransparency = 1
            rotator.ZIndex = 205
            rotator.Parent = container
            local tooth = Instance.new("Frame")
            tooth.Position = UDim2.new(0, 9, 0, -1)
            tooth.Size = UDim2.new(0, 4, 0, 5)
            tooth.BackgroundColor3 = color; tooth.BorderSizePixel = 0
            tooth.ZIndex = 205; tooth.Parent = rotator
        end
    end
end

local function createTab(id, label, iconKind)
    local Btn = Instance.new("TextButton")
    Btn.Size = UDim2.new(1, 0, 0, 42); Btn.Text = ""
    Btn.AutoButtonColor = false; Btn.ZIndex = 204; Btn.Parent = Sidebar
    Btn.BackgroundColor3 = Theme.Accent; Btn.BackgroundTransparency = 1
    Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 14)
    local fillGradient = Instance.new("UIGradient", Btn)
    fillGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.AccentDark),
        ColorSequenceKeypoint.new(1, Theme.Accent),
    })
    fillGradient.Rotation = 20
    local glowStroke = Instance.new("UIStroke", Btn)
    glowStroke.Color = Theme.Accent
    glowStroke.Thickness = 1.2
    glowStroke.Transparency = 1

    -- Яркая полоса слева, видна только на активной вкладке (как в макете)
    local accentBar = Instance.new("Frame")
    accentBar.Size = UDim2.new(0, 4, 1, -12)
    accentBar.Position = UDim2.new(0, 0, 0, 6)
    accentBar.BackgroundColor3 = Color3.fromRGB(230, 230, 230)
    accentBar.BorderSizePixel = 0
    accentBar.ZIndex = 206
    accentBar.Visible = false
    accentBar.Parent = Btn
    Instance.new("UICorner", accentBar).CornerRadius = UDim.new(1, 0)
    local accentGlow = Instance.new("UIStroke", accentBar)
    accentGlow.Color = Theme.Accent
    accentGlow.Thickness = 2
    accentGlow.Transparency = 0.2

    local iconBox = Instance.new("Frame")
    iconBox.Size = UDim2.new(0, 22, 0, 22)
    iconBox.Position = UDim2.new(0, 14, 0.5, -11)
    iconBox.BackgroundTransparency = 1
    iconBox.ZIndex = 205
    iconBox.Parent = Btn
    buildTabIcon(iconBox, iconKind, Theme.TextDim)

    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -50, 1, 0)
    Label.Position = UDim2.new(0, 46, 0, 0)
    Label.BackgroundTransparency = 1
    Label.Text = label
    Label.Font = Enum.Font.GothamBold
    Label.TextSize = 15
    Label.TextColor3 = Theme.TextDim
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.ZIndex = 205
    Label.Parent = Btn

    local Page = Instance.new("ScrollingFrame")
    Page.Size = UDim2.new(1, 0, 1, 0); Page.BackgroundTransparency = 1
    Page.ScrollBarThickness = 2; Page.ScrollBarImageColor3 = Theme.Accent
    Page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Page.CanvasSize = UDim2.new(0, 0, 0, 0)
    Page.Visible = false; Page.ZIndex = 203; Page.Parent = Content
    local PageLayout = Instance.new("UIListLayout")
    PageLayout.SortOrder = Enum.SortOrder.LayoutOrder
    PageLayout.Padding = UDim.new(0, 6); PageLayout.Parent = Page
    Tabs[id] = { Button = Btn, Page = Page, Icon = iconBox, Label = Label, Stroke = glowStroke, Accent = accentBar }
    Btn.MouseEnter:Connect(function() if ActiveTab ~= id then Btn.BackgroundTransparency = 0.88 end end)
    Btn.MouseLeave:Connect(function() if ActiveTab ~= id then Btn.BackgroundTransparency = 1 end end)
end

createTab("Combat", "Бой", "swords")
createTab("Visuals", "Визуалы", "eye")
createTab("Utility", "Утилиты", "wrench")
createTab("Settings", "Настройки", "gear")
end -- конец do: buildTabIcon/createTab больше не нужны

local function setIconColor(iconBox, color)
    for _, d in ipairs(iconBox:GetDescendants()) do
        if d:IsA("Frame") and d.BackgroundTransparency < 1 then
            d.BackgroundColor3 = color
        elseif d:IsA("UIStroke") then
            d.Color = color
        end
    end
end

local function selectTab(id)
    if ActiveTab == id then return end
    if ActiveTab and Tabs[ActiveTab] then
        local prev = Tabs[ActiveTab]
        prev.Page.Visible = false
        prev.Button.BackgroundTransparency = 1
        prev.Label.TextColor3 = Theme.TextDim
        prev.Stroke.Transparency = 1
        prev.Accent.Visible = false
        setIconColor(prev.Icon, Theme.TextDim)
    end
    ActiveTab = id
    local tab = Tabs[id]
    tab.Page.Visible = true
    tab.Button.BackgroundTransparency = 0
    tab.Label.TextColor3 = Theme.Text
    tab.Stroke.Transparency = 0.5
    tab.Accent.Visible = true
    setIconColor(tab.Icon, Theme.Text)
end

for id, tab in pairs(Tabs) do
    tab.Button.MouseButton1Click:Connect(function() selectTab(id) end)
end

-- Футер "— sall hub —" внизу левой колонки, как в макете
do
    local SidebarFooter = Instance.new("Frame")
    SidebarFooter.Size = UDim2.new(0, SIDEBAR, 0, 20)
    SidebarFooter.Position = UDim2.new(0, PAD, 1, -34)
    SidebarFooter.BackgroundTransparency = 1
    SidebarFooter.ZIndex = 202
    SidebarFooter.Parent = Menu

    local footerLayout = Instance.new("UIListLayout")
    footerLayout.FillDirection = Enum.FillDirection.Horizontal
    footerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    footerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    footerLayout.Padding = UDim.new(0, 8)
    footerLayout.Parent = SidebarFooter

    local function footerLine(order)
        local line = Instance.new("Frame")
        line.Size = UDim2.new(0, 24, 0, 1)
        line.BackgroundColor3 = Theme.Accent
        line.BackgroundTransparency = 0.3
        line.BorderSizePixel = 0
        line.LayoutOrder = order
        line.ZIndex = 202
        line.Parent = SidebarFooter
    end
    footerLine(1)

    local footerLabel = Instance.new("TextLabel")
    footerLabel.Size = UDim2.new(0, 70, 1, 0)
    footerLabel.BackgroundTransparency = 1
    footerLabel.Text = "sall hub"
    footerLabel.Font = Enum.Font.GothamBold
    footerLabel.TextSize = 13
    footerLabel.TextColor3 = Theme.Accent
    footerLabel.LayoutOrder = 2
    footerLabel.ZIndex = 202
    footerLabel.Parent = SidebarFooter

    footerLine(3)
end

-- ============================================================
-- НАСТРОЙКИ
-- ============================================================
do
    local appearanceCard = makeCard(Tabs["Settings"].Page, "ВНЕШНИЙ ВИД")
    makeToggle(appearanceCard, "Снег в меню", true, function(state) setMenuSnowEnabled(state) end)
end

-- РОЛИ
local roles = {}
local Murder, Sheriff, Hero

local function IsAlive(Player)
    if not Player then return false end
    for i, v in pairs(roles) do
        if Player.Name == i then return not v.Killed and not v.Dead end
    end
    return false
end

local function GetRoles()
    local ok, result = pcall(function()
        return ReplicatedStorage:FindFirstChild("GetPlayerData", true):InvokeServer()
    end)
    if ok and result then
        roles = result
        Murder, Sheriff, Hero = nil, nil, nil
        for i, v in pairs(roles) do
            if v.Role == "Murderer" then Murder = i
            elseif v.Role == "Sheriff" then Sheriff = i
            elseif v.Role == "Hero" then Hero = i end
        end
    end
end

local function getMurderer()
    if Murder then
        local p = Players:FindFirstChild(Murder)
        if p and p.Character then return p end
    end
    return nil
end

local function getSheriff()
    if Sheriff then
        local p = Players:FindFirstChild(Sheriff)
        if p and p.Character then return p end
    end
    return nil
end

task.spawn(function() while true do GetRoles(); task.wait(1) end end)

-- ============================================================
-- ВИЗУАЛЫ
-- ============================================================
local VisualsPage = Tabs["Visuals"].Page
local ESPEnabled = false

local espCard = makeCard(VisualsPage, "ESP")
makeToggle(espCard, "ESP (Роли)", false, function(state)
    ESPEnabled = state
    if not state then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then
                local hl = plr.Character:FindFirstChild("Highlight")
                if hl then hl:Destroy() end
            end
        end
    end
end)

local function HighlightPlayer(player)
    if not (player and player:IsA("Player") and player.Character) then return end
    local color = ROLE_COLORS.Innocent
    if Sheriff and player.Name == Sheriff and IsAlive(player) then color = ROLE_COLORS.Sheriff
    elseif Murder and player.Name == Murder and IsAlive(player) then color = ROLE_COLORS.Murderer
    elseif Hero and player.Name == Hero and IsAlive(player) then color = ROLE_COLORS.Hero end
    local HL = player.Character:FindFirstChild("Highlight")
    if not HL then
        HL = Instance.new("Highlight", player.Character)
        HL.OutlineTransparency = 1
        HL.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    end
    HL.FillColor = color; HL.OutlineColor = color
end

RunService.RenderStepped:Connect(function()
    if not ESPEnabled then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then HighlightPlayer(plr) end
    end
end)

-- ============================================================
-- СТРЕТЧ ЭКРАНА (рабочий)
-- Честно: Roblox не даёт растянуть реальный 3D-рендер напрямую —
-- Camera.ViewportSize только для чтения, движок всегда рисует в
-- реальном разрешении окна. Поэтому "stretch" сделан так, как это
-- реально работает в таких скриптах: поверх экрана рисуются
-- Neon-билборды силуэтов игроков (цвет — по роли), растянутые по
-- горизонтали относительно камеры. Цель становится шире и заметнее
-- на любом расстоянии и ракурсе — сама геометрия мира не трогается.
-- ============================================================
-- Всё завёрнуто в do...end: эти переменные/функции нужны только здесь,
-- так регистры главной функции скрипта освобождаются после блока
-- (иначе на таком большом файле упираемся в лимит Luau "too many locals").
do
    local StretchEnabled = false
    local StretchFactor  = 1.0 -- 1.0 = без растяжения, больше = шире силуэт

    local function GetPlayerRoleColor(player)
        local color = ROLE_COLORS.Innocent
        if Sheriff and player.Name == Sheriff and IsAlive(player) then color = ROLE_COLORS.Sheriff
        elseif Murder and player.Name == Murder and IsAlive(player) then color = ROLE_COLORS.Murderer
        elseif Hero and player.Name == Hero and IsAlive(player) then color = ROLE_COLORS.Hero end
        return color
    end

    local StretchGui = Instance.new("ScreenGui")
    StretchGui.Name = "SallStretch"
    StretchGui.ResetOnSpawn = false
    StretchGui.IgnoreGuiInset = true
    StretchGui.DisplayOrder = 50
    StretchGui.Parent = PlayerGui

    local StretchViewport = Instance.new("ViewportFrame")
    StretchViewport.Size = UDim2.new(1, 0, 1, 0)
    StretchViewport.BackgroundTransparency = 1
    StretchViewport.Ambient = Color3.fromRGB(255, 255, 255)
    StretchViewport.LightColor = Color3.fromRGB(255, 255, 255)
    StretchViewport.ZIndex = 1
    StretchViewport.Parent = StretchGui

    local StretchCam = Instance.new("Camera")
    StretchCam.Parent = StretchViewport
    StretchViewport.CurrentCamera = StretchCam

    local stretchBillboards = {} -- [Player] = Part

    local function getStretchBillboard(player)
        local part = stretchBillboards[player]
        if part and part.Parent then return part end
        part = Instance.new("Part")
        part.Name = "StretchSilhouette_" .. player.Name
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CastShadow = false
        part.Material = Enum.Material.Neon
        part.Transparency = 0.35
        part.Parent = StretchViewport
        stretchBillboards[player] = part
        return part
    end

    local function clearStretchBillboard(player)
        local part = stretchBillboards[player]
        if part then part:Destroy() end
        stretchBillboards[player] = nil
    end

    Players.PlayerRemoving:Connect(clearStretchBillboard)

    RunService.RenderStepped:Connect(function()
        local realCam = workspace.CurrentCamera
        if not realCam then return end
        StretchCam.CFrame = realCam.CFrame
        StretchCam.FieldOfView = realCam.FieldOfView

        if not StretchEnabled then
            for plr in pairs(stretchBillboards) do clearStretchBillboard(plr) end
            return
        end

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LocalPlayer or not plr.Character then
                clearStretchBillboard(plr)
            else
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if not hrp or not hum or hum.Health <= 0 then
                    clearStretchBillboard(plr)
                else
                    local part = getStretchBillboard(plr)
                    part.Color = GetPlayerRoleColor(plr)
                    part.Size = Vector3.new(4 * StretchFactor, 6, 0.2)
                    part.CFrame = CFrame.lookAt(hrp.Position, realCam.CFrame.Position)
                end
            end
        end
    end)

    local stretchCard = makeCard(VisualsPage, "СТРЕТЧ ЭКРАНА")
    local stretchSet = makeDrawer(makeToggle(stretchCard, "Stretch Screen", false, function(state) StretchEnabled = state end))
    makeSlider(stretchSet, "Сила растяжения ×10", 10, 50, 10, function(v) StretchFactor = v / 10 end)
end

local TracersEnabled = false
local TracersCache = {}
local tracersCard = makeCard(VisualsPage, "ТРЕЙСЕРЫ")
makeToggle(tracersCard, "Tracers (Постоянные)", false, function(state)
    TracersEnabled = state
    if not state then
        for _, t in pairs(TracersCache) do if t and t.Remove then t:Remove() end end
        TracersCache = {}
    end
end)
RunService.RenderStepped:Connect(function()
    if not TracersEnabled then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                if onScreen then
                    if not TracersCache[plr] then
                        local t = Drawing.new("Line")
                        t.Thickness = 1.5; t.Color = Color3.fromRGB(200, 200, 200); t.Transparency = 1
                        TracersCache[plr] = t
                    end
                    TracersCache[plr].From = Vector2.new(Camera.ViewportSize.X / 2, 0)
                    TracersCache[plr].To = Vector2.new(pos.X, pos.Y)
                    TracersCache[plr].Visible = true
                elseif TracersCache[plr] then TracersCache[plr].Visible = false end
            end
        end
    end
end)

-- ============================================================
-- НЕОНОВЫЕ ОРБЫ ВОКРУГ ИГРОКА (локально, видишь только ты)
-- ============================================================
local ORB_MAX = 4
local OrbsEnabled = true
local OrbCount = 2
local OrbRadius = 4.5
local OrbSpeed = 2.5
local OrbFolder = Instance.new("Folder")
OrbFolder.Name = "SallOrbs"
OrbFolder.Parent = workspace
local OrbList = {}
local orbAngle = 0

local function clearOrbs()
    for _, part in ipairs(OrbList) do
        if part and part.Parent then part:Destroy() end
    end
    OrbList = {}
end

local function rebuildOrbs()
    clearOrbs()
    if not OrbsEnabled then return end
    if not OrbFolder.Parent then OrbFolder.Parent = workspace end
    local count = math.clamp(OrbCount, 0, ORB_MAX)
    for i = 1, count do
        local orb = Instance.new("Part")
        orb.Name = "SallOrb_" .. i
        orb.Shape = Enum.PartType.Ball
        orb.Material = Enum.Material.Neon
        orb.Color = Color3.fromRGB(255, 255, 255)
        orb.Transparency = 0.05
        orb.Size = Vector3.new(1.2, 1.2, 1.2)
        orb.Anchored = true
        orb.CanCollide = false
        orb.CanTouch = false
        orb.CanQuery = false
        orb.CastShadow = false
        orb.Massless = true
        orb.TopSurface = Enum.SurfaceType.Smooth
        orb.BottomSurface = Enum.SurfaceType.Smooth
        orb.CFrame = CFrame.new(0, -1000, 0)
        orb.Parent = OrbFolder
        OrbList[i] = orb
    end
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if not OrbFolder.Parent then OrbFolder.Parent = workspace end
end)

RunService.RenderStepped:Connect(function(dt)
    if not OrbsEnabled or #OrbList == 0 then return end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then
        for _, orb in ipairs(OrbList) do
            if orb and orb.Parent then orb.CFrame = CFrame.new(0, -1000, 0) end
        end
        return
    end
    orbAngle = orbAngle + dt * OrbSpeed
    local center = hrp.Position + Vector3.new(0, 2.6, 0)
    local n = #OrbList
    for i, orb in ipairs(OrbList) do
        if orb and orb.Parent then
            local a = orbAngle + (i - 1) * (math.pi * 2 / n)
            local bob = math.sin(orbAngle * 2 + i * 1.7) * 0.35
            orb.CFrame = CFrame.new(center + Vector3.new(math.cos(a) * OrbRadius, bob, math.sin(a) * OrbRadius))
        end
    end
end)

local orbCard = makeCard(VisualsPage, "ОРБЫ")
do
    local orbSet = makeDrawer(makeToggle(orbCard, "Неоновые орбы", true, function(state) OrbsEnabled = state; rebuildOrbs() end))
    makeSlider(orbSet, "Количество орбов (макс " .. ORB_MAX .. ")", 1, ORB_MAX, 2, function(v) OrbCount = v; rebuildOrbs() end)
    makeSlider(orbSet, "Радиус орбиты", 2, 10, 4, function(v) OrbRadius = v end)
    makeSlider(orbSet, "Скорость вращения ×10", 5, 60, 25, function(v) OrbSpeed = v / 10 end)
end
rebuildOrbs()

local worldCard = makeCard(VisualsPage, "МИР")
local originalFog = Lighting.FogEnd
makeToggle(worldCard, "No Fog", false, function(s) Lighting.FogEnd = s and 9e9 or originalFog end)
makeSlider(worldCard, "Time of Day", 0, 24, 14, function(v) Lighting.TimeOfDay = string.format("%02d:00:00", v) end)

do
    local DesiredFOV = 70
    local function applyCamera()
        local cam = workspace.CurrentCamera
        if not cam then return end
        cam.FieldOfViewMode = Enum.FieldOfViewMode.Vertical
        cam.FieldOfView = math.clamp(DesiredFOV, 1, 120)
    end
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(applyCamera)
    makeSlider(worldCard, "FOV / Обзор", 30, 120, 70, function(v) DesiredFOV = v; applyCamera() end)
end

local CrosshairEnabled = false
local CrosshairGui = Instance.new("ScreenGui", PlayerGui)
CrosshairGui.Name = "SallCrosshair"; CrosshairGui.ResetOnSpawn = false; CrosshairGui.IgnoreGuiInset = true
local CrosshairDot = Instance.new("Frame", CrosshairGui)
CrosshairDot.Size = UDim2.new(0, 4, 0, 4); CrosshairDot.Position = UDim2.new(0.5, -2, 0.5, -2)
CrosshairDot.BackgroundColor3 = Theme.Accent; CrosshairDot.BorderSizePixel = 0; CrosshairDot.Visible = false
Instance.new("UICorner", CrosshairDot).CornerRadius = UDim.new(1, 0)
makeToggle(worldCard, "Custom Crosshair", false, function(s) CrosshairEnabled = s; CrosshairDot.Visible = s end)

-- Снег в мире
local SnowEnabled = false
local SnowParticles = 200
local SnowSpeed = 1
local SnowSizeMultiplier = 1
local SnowFolder = Instance.new("Folder"); SnowFolder.Name = "SallSnowFX"; SnowFolder.Parent = workspace

local function spawnSnowflake()
    if not SnowEnabled then return end
    local cam = workspace.CurrentCamera
    local pos = cam.CFrame.Position + Vector3.new(math.random(-60,60), math.random(20,60), math.random(-60,60))
    local finalSize = (math.random(4,10)/10) * SnowSizeMultiplier
    local flake = Instance.new("Part")
    flake.Size = Vector3.new(finalSize, finalSize, finalSize)
    flake.Shape = Enum.PartType.Ball; flake.Material = Enum.Material.SmoothPlastic
    flake.Color = Color3.fromRGB(255,255,255); flake.Transparency = math.random(10,40)/100
    flake.CanCollide = false; flake.Anchored = true
    flake.CFrame = CFrame.new(pos) * CFrame.Angles(math.random()*math.pi, math.random()*math.pi, math.random()*math.pi)
    flake.Parent = SnowFolder
    local fallDist = math.random(40,80)
    local fallTime = math.random(30,60)/10/SnowSpeed
    local driftX = math.random(-5,5); local driftZ = math.random(-5,5); local spin = math.random(-2,2)
    local startCF = flake.CFrame; local startTime = tick()
    local conn
    conn = RunService.Heartbeat:Connect(function()
        if not SnowEnabled or not flake or not flake.Parent then
            if conn then conn:Disconnect() end; return
        end
        local t = (tick()-startTime)/fallTime
        if t >= 1 then conn:Disconnect(); if flake then flake:Destroy() end; return end
        flake.CFrame = CFrame.new(startCF.Position + Vector3.new(driftX*t, -fallDist*t, driftZ*t)) * (startCF - startCF.Position) * CFrame.Angles(0, spin*t, 0)
        if t > 0.6 then flake.Transparency = math.clamp((t-0.6)/0.4, 0, 1) end
    end)
end
task.spawn(function()
    while true do
        task.wait(0.05)
        if SnowEnabled then
            local cur = #SnowFolder:GetChildren()
            if cur < SnowParticles then for _ = 1, math.min(5, SnowParticles - cur) do spawnSnowflake() end end
        end
    end
end)

local snowCard = makeCard(VisualsPage, "СНЕГ")
do
    local snowSet = makeDrawer(makeToggle(snowCard, "Snow Effect", false, function(state)
        SnowEnabled = state
        if not state then for _, f in ipairs(SnowFolder:GetChildren()) do f:Destroy() end end
    end))
    makeSlider(snowSet, "Количество снежинок", 50, 1000, 200, function(v) SnowParticles = v end)
    makeSlider(snowSet, "Скорость снега ×10", 5, 30, 10, function(v) SnowSpeed = v/10 end)
    makeSlider(snowSet, "Размер снега ×10", 5, 50, 10, function(v) SnowSizeMultiplier = v/10 end)
end

-- Шлейфы
local LegTrailsEnabled = false
local legTrails = {}
local function setupLegTrails(character)
    if not character then return end
    local leftLeg  = character:FindFirstChild("Left Leg")  or character:FindFirstChild("LeftFoot")
    local rightLeg = character:FindFirstChild("Right Leg") or character:FindFirstChild("RightFoot")
    if not leftLeg or not rightLeg then return end
    for _, t in ipairs(character:GetDescendants()) do
        if t:IsA("Trail") and t.Name:find("SallLegTrail") then t:Destroy() end
        if t:IsA("Attachment") and t.Name:find("SallLegAtt") then t:Destroy() end
    end
    local function makeTrail(part, side)
        local a0 = Instance.new("Attachment"); a0.Name="SallLegAtt0_"..side; a0.Position=Vector3.new(0,0.45,0); a0.Parent=part
        local a1 = Instance.new("Attachment"); a1.Name="SallLegAtt1_"..side; a1.Position=Vector3.new(0,-0.45,0); a1.Parent=part
        local trail = Instance.new("Trail")
        trail.Name="SallLegTrail_"..side; trail.Attachment0=a0; trail.Attachment1=a1
        trail.Lifetime=0.45; trail.MinLength=0.1
        trail.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0.6),NumberSequenceKeypoint.new(1,0)})
        trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.1),NumberSequenceKeypoint.new(0.4,0.35),NumberSequenceKeypoint.new(1,1)})
        trail.Color=ColorSequence.new(Color3.fromRGB(255,255,255))
        trail.LightEmission=1; trail.LightInfluence=0; trail.FaceCamera=true
        trail.Parent=part
        return trail
    end
    legTrails[character] = { left=makeTrail(leftLeg,"L"), right=makeTrail(rightLeg,"R") }
end
local function removeLegTrails(character)
    if not character then return end
    for _, t in ipairs(character:GetDescendants()) do
        if t:IsA("Trail") and t.Name:find("SallLegTrail") then t:Destroy() end
        if t:IsA("Attachment") and t.Name:find("SallLegAtt") then t:Destroy() end
    end
    legTrails[character] = nil
end
local legTrailCard = makeCard(VisualsPage, "ШЛЕЙФЫ ЗА НОГАМИ")
makeToggle(legTrailCard, "Неоновые шлейфы (только на меня)", false, function(state)
    LegTrailsEnabled = state
    if state then
        if LocalPlayer.Character then setupLegTrails(LocalPlayer.Character) end
    else
        for char in pairs(legTrails) do removeLegTrails(char) end
    end
end)
LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    if LegTrailsEnabled then setupLegTrails(char) end
end)

-- Дезинтеграция
local DisintegrationEnabled = false
local DisintegrationParticles = 150
local DisintegrationColor = Color3.fromRGB(255,255,255)
local function spawnDisintegration(character)
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local originCFrame = hrp.CFrame
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then part.Transparency=1; part.CanCollide=false
        elseif part:IsA("Decal") or part:IsA("Texture") then part.Transparency=1
        elseif part:IsA("BillboardGui") then part.Enabled=false end
    end
    local folder = Instance.new("Folder"); folder.Name="DisintegrationFX"; folder.Parent=workspace
    for _ = 1, DisintegrationParticles do
        local size = math.random(3,8)/10
        local particle = Instance.new("Part")
        particle.Size=Vector3.new(size,size,size); particle.Material=Enum.Material.Neon
        particle.Color=DisintegrationColor; particle.Transparency=0.1
        particle.CanCollide=false; particle.Anchored=false; particle.Massless=true
        particle.CFrame=originCFrame*CFrame.new(math.random(-15,15)/10,math.random(-25,25)/10,math.random(-15,15)/10)
        particle.Shape=Enum.PartType.Ball; particle.Parent=folder
        local dir=Vector3.new(math.random(-100,100)/100,math.random(-50,150)/100,math.random(-100,100)/100).Unit
        local vel=Instance.new("BodyVelocity"); vel.Velocity=dir*math.random(15,45); vel.MaxForce=Vector3.new(math.huge,math.huge,math.huge); vel.Parent=particle
        local ang=Instance.new("BodyAngularVelocity"); ang.AngularVelocity=Vector3.new(math.random(-10,10),math.random(-10,10),math.random(-10,10)); ang.MaxTorque=Vector3.new(math.huge,math.huge,math.huge); ang.Parent=particle
        task.delay(0.15, function() if vel then vel:Destroy() end; if particle then particle.CanCollide=true end end)
        local ft=math.random(80,150)/100
        TweenService:Create(particle,TweenInfo.new(ft,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Transparency=1,Size=Vector3.new(0.05,0.05,0.05)}):Play()
        task.delay(ft+0.1, function() if particle then particle:Destroy() end end)
    end
    local flash=Instance.new("Part"); flash.Size=Vector3.new(1,1,1); flash.CFrame=originCFrame; flash.Material=Enum.Material.Neon; flash.Color=DisintegrationColor; flash.Transparency=0; flash.CanCollide=false; flash.Anchored=true; flash.Shape=Enum.PartType.Ball; flash.Parent=folder
    TweenService:Create(flash,TweenInfo.new(0.4,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=Vector3.new(15,15,15),Transparency=1}):Play()
    task.delay(0.5, function() if flash then flash:Destroy() end end)
    local snd=Instance.new("Sound"); snd.SoundId="rbxassetid://9118823109"; snd.Volume=3; snd.PlaybackSpeed=math.random(90,110)/100; snd.Parent=folder
    snd:SetAttribute(OWN_SOUND_TAG, true)
    snd:Play()
    task.delay(3, function() if snd then snd:Destroy() end end)
    local lt=Instance.new("PointLight"); lt.Color=DisintegrationColor; lt.Brightness=5; lt.Range=25; lt.Parent=flash
    TweenService:Create(lt,TweenInfo.new(0.5),{Brightness=0}):Play()
    task.delay(4, function() if folder then folder:Destroy() end end)
end
local disCard = makeCard(VisualsPage, "ДЕЗИНТЕГРАЦИЯ")
do
    local disSet = makeDrawer(makeToggle(disCard, "Murderer Disintegration", false, function(state) DisintegrationEnabled = state end))
    makeSlider(disSet, "Количество частиц", 50, 300, 150, function(v) DisintegrationParticles = v end)
end

-- ============================================================
-- МАГИЧЕСКИЕ ТРЕЙСЕРЫ ВЫСТРЕЛА (4 стиля на Beam, не на коробках)
-- ============================================================
local ShotTracersEnabled = false
local ShotSoundEnabled   = false
local SHOT_SOUND_IDS     = {"rbxassetid://99906252350143", "rbxassetid://104673402060812"}
local ShotSoundId        = SHOT_SOUND_IDS[1]
local TracerStyle        = 1    -- 1 Огонь, 2 Лёд, 3 Молния, 4 Арканa
local TracerLifeScale    = 1.0  -- множитель времени жизни (слайдер ×10)

-- ============================================================
-- ГЛУШЕНИЕ ОРИГИНАЛЬНОГО ЗВУКА ВЫСТРЕЛА
-- Помечаем свои Sound-инстансы атрибутом, всё остальное, что появляется
-- и начинает играть в workspace/у игрока, глушим, если опция включена.
-- ============================================================
local MuteOriginalShotSoundEnabled = false

-- Глушим ТОЛЬКО звуки, лежащие внутри тула "Gun" (неважно, в руке он
-- сейчас или в Backpack) — это и есть оригинальный звук выстрела.
-- Все прочие звуки игры (шаги, голоса, музыка, звуки других тулов
-- и т.п.) не трогаем. Завёрнуто в do...end, чтобы вспомогательные
-- функции не занимали регистр до конца скрипта.
do
    local function isInsideGunTool(instance)
        local p = instance
        while p do
            if p:IsA("Tool") and p.Name == "Gun" then return true end
            p = p.Parent
        end
        return false
    end

    local function muteSoundIfNeeded(snd)
        if not MuteOriginalShotSoundEnabled then return end
        if not snd or not snd:IsA("Sound") then return end
        if snd:GetAttribute(OWN_SOUND_TAG) then return end
        if not isInsideGunTool(snd) then return end
        snd.Volume = 0
    end

    local function watchSoundsUnder(root)
        for _, desc in ipairs(root:GetDescendants()) do
            if desc:IsA("Sound") then
                muteSoundIfNeeded(desc)
                desc:GetPropertyChangedSignal("Volume"):Connect(function() muteSoundIfNeeded(desc) end)
                desc:GetPropertyChangedSignal("IsPlaying"):Connect(function()
                    if desc.IsPlaying then muteSoundIfNeeded(desc) end
                end)
            end
        end
        root.DescendantAdded:Connect(function(desc)
            if desc:IsA("Sound") then
                task.defer(muteSoundIfNeeded, desc)
                desc:GetPropertyChangedSignal("Volume"):Connect(function() muteSoundIfNeeded(desc) end)
                desc:GetPropertyChangedSignal("IsPlaying"):Connect(function()
                    if desc.IsPlaying then muteSoundIfNeeded(desc) end
                end)
            end
        end)
    end

    -- Смотрим только за LocalPlayer (Character + Backpack) — этого
    -- достаточно, т.к. тул "Gun" всегда лежит в одном из них.
    watchSoundsUnder(LocalPlayer)
end

local TRACER_STYLES = {
    [1] = { -- Огонь
        colors = {Color3.fromRGB(255,235,170), Color3.fromRGB(255,120,30), Color3.fromRGB(120,20,0)},
        width = 0.32, life = 0.32, light = Color3.fromRGB(255,140,40), spark = true,
    },
    [2] = { -- Лёд
        colors = {Color3.fromRGB(255,255,255), Color3.fromRGB(150,220,255), Color3.fromRGB(60,140,255)},
        width = 0.22, life = 0.5,  light = Color3.fromRGB(170,220,255), frost = true,
    },
    [3] = { -- Молния
        colors = {Color3.fromRGB(255,255,255), Color3.fromRGB(190,150,255), Color3.fromRGB(90,40,200)},
        width = 0.16, life = 0.18, light = Color3.fromRGB(190,150,255), jagged = true,
    },
    [4] = { -- Арканa
        colors = {Color3.fromRGB(255,80,200), Color3.fromRGB(150,80,255), Color3.fromRGB(80,200,255)},
        width = 0.3,  life = 0.45, light = Color3.fromRGB(200,120,255), rings = true,
    },
}

local function makeAnchor(pos)
    local p = Instance.new("Part")
    p.Size = Vector3.new(0.05,0.05,0.05)
    p.Transparency = 1
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CFrame = CFrame.new(pos)
    p.Parent = workspace
    local att = Instance.new("Attachment")
    att.Parent = p
    return p, att
end

local function spawnSparks(pos, color, count, speedMin, speedMax)
    for _ = 1, count do
        local s = Instance.new("Part")
        s.Size = Vector3.new(0.12,0.12,0.12)
        s.Shape = Enum.PartType.Ball
        s.Material = Enum.Material.Neon
        s.Color = color
        s.CanCollide = false
        s.Anchored = false
        s.Massless = true
        s.CFrame = CFrame.new(pos)
        s.Parent = workspace
        local dir = Vector3.new(math.random(-100,100), math.random(-100,100), math.random(-100,100))
        if dir.Magnitude < 0.01 then dir = Vector3.new(0,1,0) end
        dir = dir.Unit
        local bv = Instance.new("BodyVelocity")
        bv.Velocity = dir * math.random(speedMin, speedMax)
        bv.MaxForce = Vector3.new(1e5,1e5,1e5)
        bv.Parent = s
        task.delay(0.08, function() if bv then bv:Destroy() end end)
        local ft = math.random(15,30)/100
        TweenService:Create(s, TweenInfo.new(ft,Enum.EasingStyle.Quad,Enum.EasingDirection.In), {Transparency=1, Size=Vector3.new(0.02,0.02,0.02)}):Play()
        task.delay(ft+0.05, function() if s then s:Destroy() end end)
    end
end

local function spawnRing(pos, color)
    local ring = Instance.new("Part")
    ring.Shape = Enum.PartType.Cylinder
    ring.Size = Vector3.new(0.05, 1, 1)
    ring.CFrame = CFrame.lookAt(pos, Camera.CFrame.Position) * CFrame.Angles(0, math.rad(90), 0)
    ring.Material = Enum.Material.Neon
    ring.Color = color
    ring.Transparency = 0.2
    ring.Anchored = true
    ring.CanCollide = false
    ring.Parent = workspace
    TweenService:Create(ring, TweenInfo.new(0.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out), {Size=Vector3.new(0.05,4,4), Transparency=1}):Play()
    task.delay(0.4, function() if ring then ring:Destroy() end end)
end

local function createShotTracer(startPos, endPos)
    local distance = (startPos - endPos).Magnitude
    if distance < 0.5 then return end
    local style = TRACER_STYLES[TracerStyle] or TRACER_STYLES[1]
    local life = style.life * TracerLifeScale

    local anchor0, a0 = makeAnchor(startPos)
    local anchor1, a1 = makeAnchor(endPos)

    local beam = Instance.new("Beam")
    beam.Attachment0 = a0
    beam.Attachment1 = a1
    beam.Width0 = style.width
    beam.Width1 = style.width * 0.25
    beam.FaceCamera = true
    beam.LightEmission = 1
    beam.LightInfluence = 0
    beam.Segments = style.jagged and 12 or 1
    beam.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, style.colors[1]),
        ColorSequenceKeypoint.new(0.5, style.colors[2]),
        ColorSequenceKeypoint.new(1, style.colors[3]),
    })
    beam.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05),
        NumberSequenceKeypoint.new(0.85, 0.3),
        NumberSequenceKeypoint.new(1, 1),
    })
    if style.jagged then
        beam.CurveSize0 = math.random(-4, 4)
        beam.CurveSize1 = math.random(-4, 4)
    end
    beam.Parent = anchor0

    local light = Instance.new("PointLight")
    light.Color = style.light
    light.Brightness = 4
    light.Range = 14
    light.Parent = anchor1
    TweenService:Create(light, TweenInfo.new(life), {Brightness = 0}):Play()

    if style.spark then spawnSparks(endPos, style.colors[2], 6, 8, 20) end
    if style.frost then spawnSparks(endPos, style.colors[1], 4, 4, 10) end
    if style.rings then spawnRing(endPos, style.colors[1]) end

    TweenService:Create(beam, TweenInfo.new(life,Enum.EasingStyle.Quad,Enum.EasingDirection.Out), {Width0=0, Width1=0}):Play()

    task.delay(life + 0.08, function()
        if anchor0 then anchor0:Destroy() end
        if anchor1 then anchor1:Destroy() end
    end)
end

local function playShotSound()
    if not ShotSoundEnabled then return end
    local s=Instance.new("Sound"); s.SoundId=ShotSoundId; s.Volume=3; s.Parent=ScreenGui
    s:SetAttribute(OWN_SOUND_TAG, true)
    s:Play()
    task.delay(2, function() if s then s:Destroy() end end)
end

local function makeStyleSelector(parent, options, default, callback)
    local Row = Instance.new("Frame")
    Row.Size = UDim2.new(1, 0, 0, 24); Row.BackgroundTransparency = 1; Row.ZIndex = 204; Row.Parent = parent
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.Padding = UDim.new(0, 4)
    layout.Parent = Row
    local buttons = {}
    local selected = default
    local function refresh()
        for j, b in ipairs(buttons) do
            b.BackgroundColor3 = (j == selected) and Theme.Accent or Theme.Card
            b.TextColor3 = (j == selected) and Theme.Bg or Theme.Text
        end
    end
    for i, label in ipairs(options) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.25, -3, 1, 0)
        btn.Text = label; btn.Font = Enum.Font.GothamBold; btn.TextSize = 8
        btn.AutoButtonColor = false; btn.BorderSizePixel = 0; btn.ZIndex = 204
        btn.Parent = Row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
        buttons[i] = btn
        btn.MouseButton1Click:Connect(function() playUiClick(); selected = i; refresh(); callback(selected) end)
    end
    refresh()
    return Row
end

local shotFxCard = makeCard(VisualsPage, "ЭФФЕКТЫ ВЫСТРЕЛА")
do
    local tracerSet = makeDrawer(makeToggle(shotFxCard, "Трейсеры при выстреле", false, function(state) ShotTracersEnabled=state end))
    makeStyleSelector(tracerSet, {"Огонь","Лёд","Молния","Арканa"}, 1, function(i) TracerStyle = i end)
    makeSlider(tracerSet, "Время жизни трейсера ×10", 5, 50, 10, function(v) TracerLifeScale=v/10 end)
    local soundSet = makeDrawer(makeToggle(shotFxCard, "Shot Sound", false, function(state) ShotSoundEnabled=state end))
    makeStyleSelector(soundSet, {"Звук 1","Звук 2"}, 1, function(i) ShotSoundId = SHOT_SOUND_IDS[i] end)
    makeToggle(shotFxCard, "Глушить оригинальный звук выстрела", false, function(state) MuteOriginalShotSoundEnabled=state end)
end

-- ============================================================
-- БОЙ
-- ============================================================
local CombatPage = Tabs["Combat"].Page
local ShotBtnDraggable = false
local KnifeBtnDraggable = false

local function EquipGun()
    local char = LocalPlayer.Character
    if not char then return nil end
    local gun = char:FindFirstChild("Gun")
    if gun then return gun end
    local bg = LocalPlayer.Backpack:FindFirstChild("Gun")
    if bg then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum:EquipTool(bg); task.wait(0.1) end
        return char:FindFirstChild("Gun")
    end
    return nil
end

local lastShotTime = 0
local SHOT_COOLDOWN = 0.5

local function FindShootRemote(gun)
    local d = gun:FindFirstChild("Shoot")
    if d and d:IsA("RemoteEvent") then return d end
    for _, v in ipairs(gun:GetDescendants()) do
        if v:IsA("RemoteEvent") then return v end
    end
    return nil
end

local function GetGunMuzzlePosition()
    local char = LocalPlayer.Character
    if not char then return nil end
    local gun = char:FindFirstChildWhichIsA("Tool")
    if gun then
        local handle = gun:FindFirstChild("Handle")
        if handle then return handle.CFrame * CFrame.new(0,0,-handle.Size.Z/2) end
    end
    local rh = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    if rh then return rh.CFrame end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    return hrp and hrp.CFrame or nil
end

-- ============================================================
-- AIM CORE: предикция по скорости (с зажатой вертикалью) + хук реальных
-- выстрелов пушки. Wallbang — старый: origin за целью (GetShotOrigin). Одна и та же функция
-- предсказания используется и кнопкой, и хуком.
-- ============================================================
local AIM_CONFIG = {
    pingMultiplier  = 1.0,   -- множитель всего упреждения (крутится слайдером в меню)
    extraDelayMs    = 60,    -- добавка к пингу: задержка показа чужих игроков на твоём экране (подбирается в игре)
    defaultPingMs   = 100,   -- пинг по умолчанию, если Stats недоступен
    velocityWindow  = 0.12,  -- окно (секунды), по которому усредняется скорость цели
    maxLeadStuds    = 14,    -- потолок упреждения: защита от скачков скорости и телепортов
    clampLeadToWalls = true, -- не уводить точку упреждения за стену (цель сквозь стену не пройдёт)
    debugAim        = false, -- печатать пинг, скорость и упреждение на каждом выстреле
    verticalClamp   = 25,    -- ограничение вертикальной скорости, чтобы прыжки не давали перелёт
    fallbackClosest = true,  -- если убийцы нет: целиться в ближайшего к курсору игрока в FOV
    fovRadius       = 400,   -- радиус FOV для запасной цели (пиксели)
    knifeSpeed      = 120,   -- скорость полёта ножа (студ/с)
    wallbangClearance = 0.6, -- на сколько студов origin отступает за последнюю стену в сторону цели
    wallbangMaxPasses = 6,   -- максимум проходов, чтобы пройти несколько стен подряд
    debugWallbang     = false, -- печатать в консоль: чисто / за стеной, сдвиг origin
    aimPartName     = "HumanoidRootPart", -- корпус попадается стабильнее головы; "Head" — голова
    hookEnabled     = true,  -- ставить ли хук на реальные выстрелы пушки
    debugGunArgs       = false, -- один раз печатает типы аргументов ремоута пушки
}
local GetPredictedPosition, GetAimPart, GetShotOrigin, FireInstant

do
    local ZERO = Vector3.new(0, 0, 0)

    local RunServiceAim = game:GetService("RunService")

    -- Фильтр для проверки стен: свои и чужие персонажи не считаются стеной.
    local function buildWallParams()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ignore = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then ignore[#ignore + 1] = plr.Character end
        end
        if workspace.CurrentCamera then ignore[#ignore + 1] = workspace.CurrentCamera end
        params.FilterDescendantsInstances = ignore
        return params
    end

    -- Пинг сглаживается: Data Ping скачет, а упреждение от этого дёргается.
    local smoothedPing, lastPingSample = nil, 0
    local function getLatency()
        local now = os.clock()
        if not smoothedPing or now - lastPingSample > 0.2 then
            lastPingSample = now
            local ok, ping = pcall(function()
                return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
            ping = (ok and ping) or AIM_CONFIG.defaultPingMs
            smoothedPing = smoothedPing and (smoothedPing * 0.8 + ping * 0.2) or ping
        end
        return smoothedPing / 2000
    end

    -- Скорость цели меряется по смещению позиции за короткое окно: это ровно то,
    -- что видно на экране, и не зависит от того, отдаёт ли игра AssemblyLinearVelocity.
    local positionHistory = {}
    local sampleGeneration = (getgenv().SallHubSampleGen or 0) + 1
    getgenv().SallHubSampleGen = sampleGeneration
    local sampleConnection
    sampleConnection = RunServiceAim.Heartbeat:Connect(function()
        if sampleGeneration ~= getgenv().SallHubSampleGen then
            sampleConnection:Disconnect()
            return
        end
        local now = os.clock()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local history = positionHistory[plr]
                    if not history then
                        history = {}
                        positionHistory[plr] = history
                    end
                    history[#history + 1] = { t = now, pos = hrp.Position }
                    while #history > 2 and now - history[1].t > AIM_CONFIG.velocityWindow do
                        table.remove(history, 1)
                    end
                end
            end
        end
    end)
    Players.PlayerRemoving:Connect(function(plr) positionHistory[plr] = nil end)

    local function getMeasuredVelocity(plr, hrp)
        local history = positionHistory[plr]
        if history and #history >= 2 then
            local first, last = history[1], history[#history]
            local dt = last.t - first.t
            if dt > 0.03 then
                return (last.pos - first.pos) / dt
            end
        end
        return hrp.AssemblyLinearVelocity
    end

    -- Упреждение: скорость цели (усреднённая) * (пинг + добавка) * множитель,
    -- вертикаль зажата, длина ограничена, точка не уходит за стену.
    GetPredictedPosition = function(target, part)
        if not PredictionEnabled then return part.Position, ZERO end
        local char = target.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return part.Position, ZERO end

        local measured = getMeasuredVelocity(target, hrp)
        local clamp = AIM_CONFIG.verticalClamp
        local velocity = Vector3.new(measured.X, math.clamp(measured.Y, -clamp, clamp), measured.Z)
        local leadTime = (getLatency() + AIM_CONFIG.extraDelayMs / 1000) * AIM_CONFIG.pingMultiplier
        local lead = velocity * leadTime

        if lead.Magnitude > AIM_CONFIG.maxLeadStuds then
            lead = lead.Unit * AIM_CONFIG.maxLeadStuds
        end
        if AIM_CONFIG.clampLeadToWalls and lead.Magnitude > 0.5 then
            local hit = workspace:Raycast(part.Position, lead, buildWallParams())
            if hit then
                lead = lead.Unit * math.max(0, (hit.Position - part.Position).Magnitude - 0.6)
            end
        end

        if AIM_CONFIG.debugAim then
            print(string.format("[SALL HUB] Aim: пинг %.0f мс, скорость %.1f, упреждение %.2f студ",
                (getLatency() * 2000), velocity.Magnitude, lead.Magnitude))
        end
        return part.Position + lead, velocity
    end

    local function isTargetValid(target)
        local char = target and target.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return false end
        local info = roles[target.Name]
        if info and (info.Killed or info.Dead) then return false end
        return true
    end

    GetAimPart = function(char)
        for _, name in ipairs({"HumanoidRootPart", "Torso", "UpperTorso", "Head"}) do
            local part = char:FindFirstChild(name)
            if part then return part end
        end
        return nil
    end

    -- Для выстрела: часть из конфига, с откатом на тело
    local function GetHeadPart(char)
        return char:FindFirstChild(AIM_CONFIG.aimPartName) or GetAimPart(char)
    end

    -- Запасной поиск убийцы по ножу: роли обновляются раз в секунду, нож виден сразу.
    local function findMurdererByKnife()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local char = plr.Character
                local backpack = plr:FindFirstChild("Backpack")
                if (char and char:FindFirstChild("Knife")) or (backpack and backpack:FindFirstChild("Knife")) then
                    return plr
                end
            end
        end
        return nil
    end

    -- Ближайший к курсору живой игрок в FOV (запасная цель, если убийцы нет).
    local function findClosestInFov()
        local camera = workspace.CurrentCamera
        if not camera then return nil end
        local mousePos = game:GetService("UserInputService"):GetMouseLocation()
        local closest, closestDist = nil, math.huge

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and isTargetValid(plr) then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local screenPos, onScreen = camera:WorldToViewportPoint(hrp.Position)
                    if onScreen then
                        local dist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                        if dist <= AIM_CONFIG.fovRadius and dist < closestDist then
                            closest, closestDist = plr, dist
                        end
                    end
                end
            end
        end
        return closest
    end

    -- Убийца всегда в приоритете; иначе (по конфигу) ближайший к курсору.
    local function getAimTarget()
        local plr = getMurderer() or findMurdererByKnife()
        if plr and isTargetValid(plr) then return plr end
        if AIM_CONFIG.fallbackClosest then return findClosestInFov() end
        return nil
    end

    -- Origin для выстрела. Если между стволом и целью нет стен, origin остаётся родным
    -- (выстрел идентичен обычному сайленту). Если стена есть, origin ставится сразу за
    -- последней стеной на линии ствол -> цель: минимальный сдвиг, луч origin -> цель чистый.
    GetShotOrigin = function(targetPos, muzzleCF, targetChar)
        local camera = workspace.CurrentCamera
        local startPos = (muzzleCF and muzzleCF.Position) or (camera and camera.CFrame.Position) or targetPos
        if not WallbangEnabled then return startPos end

        local params = buildWallParams()
        local origin = startPos
        local blocked = false

        for _ = 1, AIM_CONFIG.wallbangMaxPasses do
            local toOrigin = origin - targetPos
            if toOrigin.Magnitude < 0.5 then break end
            -- Луч идёт от цели назад к origin: первое попадание = дальняя от нас грань стены.
            local hit = workspace:Raycast(targetPos, toOrigin, params)
            if not hit then break end
            blocked = true
            local forward = (targetPos - origin).Unit
            origin = hit.Position + forward * AIM_CONFIG.wallbangClearance
            -- Не заходим за цель.
            if (targetPos - origin):Dot(forward) < 0.3 then
                origin = targetPos - forward * 0.3
                break
            end
        end

        if AIM_CONFIG.debugWallbang then
            print(string.format("[SALL HUB] Wallbang: %s, сдвиг origin %.1f студ",
                blocked and "за стеной" or "чисто", (origin - startPos).Magnitude))
        end
        return origin
    end

    -- Один клик = один выстрел. Жмёшь — стреляет, не жмёшь — тишина.
    FireInstant = function(target)
        if not SilentAimEnabled then return false end
        if tick() - lastShotTime < SHOT_COOLDOWN then return false end
        if not isTargetValid(target) then return false end

        local part = GetHeadPart(target.Character)
        if not part then return false end

        local gun = EquipGun()
        if not gun then return false end
        local shoot = FindShootRemote(gun)
        if not shoot then return false end

        local targetPos = GetPredictedPosition(target, part)
        local muzzleCF = GetGunMuzzlePosition()
        local originPos = GetShotOrigin(targetPos, muzzleCF, target.Character)

        lastShotTime = tick()
        pcall(function() shoot:FireServer(CFrame.new(originPos), CFrame.new(targetPos)) end)

        if ShotTracersEnabled then
            createShotTracer(muzzleCF and muzzleCF.Position or originPos, targetPos)
        end
        if ShotSoundEnabled then playShotSound() end
        return true
    end

    -- ========================================================
    -- ХУК: реальные выстрелы из пушки (клик по экрану) + wallbang
    -- ========================================================
    local function getEquippedGun()
        local char = LocalPlayer.Character
        return char and char:FindFirstChild("Gun")
    end

    -- Предсказанная точка попадания по убийце, nil если цели нет.
    local function getHookTarget()
        local plr = getAimTarget()
        if not plr then return nil end
        local part = GetHeadPart(plr.Character)
        if not part then return nil end
        local pos = GetPredictedPosition(plr, part)
        return pos, plr
    end

    if AIM_CONFIG.hookEnabled and hookmetamethod and newcclosure and checkcaller and getnamecallmethod then
        -- Поколение хука: при повторном запуске скрипта старый хук становится прозрачным.
        local env = getgenv()
        env.SallHubAimGeneration = (env.SallHubAimGeneration or 0) + 1
        local myGeneration = env.SallHubAimGeneration

        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            if checkcaller() or myGeneration ~= getgenv().SallHubAimGeneration then
                return oldNamecall(self, ...)
            end

            local method = getnamecallmethod()
            if not SilentAimEnabled then return oldNamecall(self, ...) end

            if method == "FireServer" or method == "InvokeServer" then
                local gun = getEquippedGun()
                if gun and typeof(self) == "Instance" and self:IsDescendantOf(gun) then
                    local targetPos, aimPlr = getHookTarget()
                    if targetPos then
                        local count = select("#", ...)
                        local args = { ... }

                        if AIM_CONFIG.debugGunArgs then
                            AIM_CONFIG.debugGunArgs = false
                            local types = {}
                            for i = 1, count do types[i] = typeof(args[i]) end
                            print("[SALL HUB] Аргументы ремоута пушки:", self:GetFullName(), table.concat(types, ", "))
                        end

                        -- Порядок аргументов взят из FireInstant: 1-й CFrame = origin, 2-й CFrame = цель.
                        local cframeIndexes = {}
                        for i = 1, count do
                            if typeof(args[i]) == "CFrame" then cframeIndexes[#cframeIndexes + 1] = i end
                        end

                        if #cframeIndexes >= 2 then
                            args[cframeIndexes[2]] = CFrame.new(targetPos)
                            if WallbangEnabled then
                                args[cframeIndexes[1]] = CFrame.new(GetShotOrigin(targetPos, args[cframeIndexes[1]], aimPlr.Character))
                            end
                        elseif #cframeIndexes == 1 then
                            args[cframeIndexes[1]] = CFrame.new(targetPos)
                        else
                            for i = 1, count do
                                if typeof(args[i]) == "Vector3" then args[i] = targetPos end
                            end
                        end
                        return oldNamecall(self, table.unpack(args, 1, count))
                    end
                end
            end

            return oldNamecall(self, ...)
        end))
    end
end

-- ============================================================
-- THROW KNIFE
-- ============================================================
local lastKnifeTime = 0
local KNIFE_COOLDOWN = 0.6

local function FindKnifeTool()
    local char = LocalPlayer.Character
    if char then
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                local ln = tool.Name:lower()
                if ln:find("knife") or ln:find("saw") or ln:find("serial") then return tool end
            end
        end
    end
    for _, tool in ipairs(LocalPlayer.Backpack:GetChildren()) do
        if tool:IsA("Tool") then
            local ln = tool.Name:lower()
            if ln:find("knife") or ln:find("saw") or ln:find("serial") then return tool end
        end
    end
    return nil
end

local function EquipKnifeTool(tool)
    local char = LocalPlayer.Character
    if not char then return nil end
    if tool.Parent == char then return tool end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then hum:EquipTool(tool); task.wait(0.12) end
    return char:FindFirstChildWhichIsA("Tool") or tool
end

local function FindThrowRemote(tool)
    for _, name in ipairs({"KnifeStabbed","Throw","ThrowKnife","Fire","Shoot"}) do
        local re = tool:FindFirstChild(name)
        if re and re:IsA("RemoteEvent") then return re end
    end
    for _, v in ipairs(tool:GetDescendants()) do
        if v:IsA("RemoteEvent") then return v end
    end
    return nil
end

local function GetNearestAlivePlayer()
    local char = LocalPlayer.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local myPos = hrp.Position
    local target, bestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
            if tHrp and tHum and tHum.Health > 0 then
                local dist = (tHrp.Position - myPos).Magnitude
                if dist < bestDist then target=plr; bestDist=dist end
            end
        end
    end
    return target
end

local function ThrowKnife()
    local char = LocalPlayer.Character
    if not char then return false end
    local now = tick()
    if now - lastKnifeTime < KNIFE_COOLDOWN then return false end
    lastKnifeTime = now
    local target = GetNearestAlivePlayer()
    if not target then return false end
    local targetChar = target.Character
    local targetPart = GetAimPart(targetChar)
    if not targetPart then return false end
    local knifeTool = FindKnifeTool()
    if not knifeTool then return false end
    task.spawn(function()
        local equipped = EquipKnifeTool(knifeTool)
        if not equipped then return end

        local targetPos = GetPredictedPosition(target, targetPart)
        local muzzleCF = GetGunMuzzlePosition()
        local originPos = GetShotOrigin(targetPos, muzzleCF, targetChar)

        -- Если у тула есть свой явный ремоут броска — пробуем и его
        -- (не мешает, но и не единственный способ, см. ниже).
        local throwRE = FindThrowRemote(equipped)
        if throwRE then
            pcall(function() throwRE:FireServer(CFrame.new(originPos), CFrame.new(targetPos)) end)
        end

        -- Активируем тул как обычный клик, без трогания камеры (раньше камера
        -- рывком разворачивалась на цель и возвращалась — это и давало дёрганье).
        pcall(function() equipped:Activate() end)

        if ShotTracersEnabled then
            local rp = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm") or char:FindFirstChild("HumanoidRootPart")
            createShotTracer(rp and rp.Position or originPos, targetPos)
        end
    end)
    return true
end

-- ============================================================
-- ФЛИНГ (техника "SkidFling")
-- Каждый кадр силой телепортируем своё тело в точку цели (с
-- осциллирующим смещением вверх/вниз и вращением) и одновременно
-- ставим огромные Velocity/RotVelocity — из-за постоянного жёсткого
-- пересечения тел на бешеной скорости физика расталкивает именно
-- ЦЕЛЬ, а не только нас (в отличие от простого "наезда" одной
-- BodyVelocity). Камеру на время переключаем на цель, чтобы было
-- видно, как её фляет. На время флинга убираем высоту уничтожения
-- упавших частей (FallenPartsDestroyHeight = NaN), иначе наше тело
-- может удалить как "упавшее в бездну" — мы улетаем на безумные
-- скорости вместе с целью. В конце — возврат на исходную позицию.
-- ============================================================
local SavedFallenPartsDestroyHeight = nil
local function FlingPlayer(target)
    if not target or not target.Character then return end
    local Character = LocalPlayer.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    local RootPart = Humanoid and Humanoid.RootPart
    if not (Character and Humanoid and RootPart) then return end

    local TCharacter = target.Character
    local THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
    local TRootPart = THumanoid and THumanoid.RootPart
    local THead = TCharacter:FindFirstChild("Head")
    local Accessory = TCharacter:FindFirstChildOfClass("Accessory")
    local Handle = Accessory and Accessory:FindFirstChild("Handle")
    if THumanoid and THumanoid.Sit then return end
    if not TCharacter:FindFirstChildWhichIsA("BasePart") then return end

    task.spawn(function()
        local cam = workspace.CurrentCamera
        local OldCamSubject = cam and cam.CameraSubject
        local OldPos = nil
        pcall(function() if RootPart.Velocity.Magnitude < 50 then OldPos = RootPart.CFrame end end)

        if cam then
            if THead then cam.CameraSubject = THead
            elseif Handle then cam.CameraSubject = Handle
            elseif THumanoid then cam.CameraSubject = THumanoid end
        end

        if SavedFallenPartsDestroyHeight == nil then
            SavedFallenPartsDestroyHeight = workspace.FallenPartsDestroyHeight
        end
        workspace.FallenPartsDestroyHeight = 0 / 0 -- NaN: наше тело не удалится за "падение в бездну"

        local BV = Instance.new("BodyVelocity")
        BV.Parent = RootPart
        BV.Velocity = Vector3.new(0, 0, 0)
        BV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        pcall(function() Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false) end)

        local function FPos(BasePart, Pos, Ang)
            RootPart.CFrame = CFrame.new(BasePart.Position) * Pos * Ang
            pcall(function() Character:PivotTo(CFrame.new(BasePart.Position) * Pos * Ang) end)
            pcall(function() RootPart.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7) end)
            pcall(function() RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8) end)
        end

        local function SkidBasePart(BasePart)
            local startTime = tick()
            local angle = 0
            repeat
                if not (RootPart and THumanoid and BasePart.Parent) then break end
                if BasePart.Velocity.Magnitude < 50 then
                    angle = angle + 100
                    local moveOffset = THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25
                    FPos(BasePart, CFrame.new(0, 1.5, 0) + moveOffset, CFrame.Angles(math.rad(angle), 0, 0)); task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0) + moveOffset, CFrame.Angles(math.rad(angle), 0, 0)); task.wait()
                    FPos(BasePart, CFrame.new(0, 1.5, 0) + moveOffset, CFrame.Angles(math.rad(angle), 0, 0)); task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0) + moveOffset, CFrame.Angles(math.rad(angle), 0, 0)); task.wait()
                else
                    FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0)); task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, -THumanoid.WalkSpeed), CFrame.Angles(0, 0, 0)); task.wait()
                    FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0)); task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0)); task.wait()
                end
            until tick() - startTime > 2
        end

        if TRootPart then SkidBasePart(TRootPart)
        elseif THead then SkidBasePart(THead)
        elseif Handle then SkidBasePart(Handle) end

        BV:Destroy()
        pcall(function() Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end)
        if cam then cam.CameraSubject = OldCamSubject or Humanoid end

        -- Возврат на исходную позицию
        if OldPos then
            local settleStart = tick()
            repeat
                RootPart.CFrame = OldPos * CFrame.new(0, 0.5, 0)
                pcall(function() Character:PivotTo(OldPos * CFrame.new(0, 0.5, 0)) end)
                pcall(function() Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
                for _, part in ipairs(Character:GetChildren()) do
                    if part:IsA("BasePart") then
                        pcall(function() part.Velocity = Vector3.new(); part.RotVelocity = Vector3.new() end)
                    end
                end
                task.wait()
            until (RootPart.Position - OldPos.Position).Magnitude < 25 or tick() - settleStart > 3
        end

        if SavedFallenPartsDestroyHeight ~= nil then
            workspace.FallenPartsDestroyHeight = SavedFallenPartsDestroyHeight
        end
    end)
end

-- СПИН
local spinConn = nil
local function startSpin()
    if spinConn then spinConn:Disconnect(); spinConn=nil end
    spinConn = RunService.RenderStepped:Connect(function(dt)
        local char = LocalPlayer.Character
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(SpinSpeed * dt * 60), 0) end
    end)
end
local function stopSpin() if spinConn then spinConn:Disconnect(); spinConn=nil end end

-- БАНИХОП
local bhopConn = nil
local function startBhop()
    if bhopConn then bhopConn:Disconnect(); bhopConn=nil end
    bhopConn = RunService.Heartbeat:Connect(function()
        local char = LocalPlayer.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        if hum:GetState() == Enum.HumanoidStateType.Landed or hum:GetState() == Enum.HumanoidStateType.Running then
            hum.Jump = true
        end
    end)
end
local function stopBhop() if bhopConn then bhopConn:Disconnect(); bhopConn=nil end end

-- UI: SILENT AIM
local aimCard = makeCard(CombatPage, "SILENT AIM")
do
    local silentSet = makeDrawer(makeToggle(aimCard, "Silent Aim", true, function(state) SilentAimEnabled=state end))
    makeStyleSelector(silentSet, {"Корпус","Голова"}, 1, function(i)
        AIM_CONFIG.aimPartName = (i == 1) and "HumanoidRootPart" or "Head"
    end)
    local predictionSet = makeDrawer(makeToggle(aimCard, "Prediction (упреждение движения)", true, function(state) PredictionEnabled=state end))
    makeSlider(predictionSet, "Множитель упреждения ×10", 5, 30, 10, function(v) AIM_CONFIG.pingMultiplier = v / 10 end)
    makeSlider(predictionSet, "Добавка к пингу (мс)", 0, 200, AIM_CONFIG.extraDelayMs, function(v) AIM_CONFIG.extraDelayMs = v end)
end
do
    local shotBtnSet = makeDrawer(makeToggle(aimCard, "Shot Murder (Кнопка)", false, function(state) ShotBtn.Visible=state end))
    makeToggle(shotBtnSet, "Двигать кнопку", false, function(state) ShotBtnDraggable=state end)
end

-- UI: WALLBANG
local wallbangCard = makeCard(CombatPage, "WALLBANG")
makeToggle(wallbangCard, "Wallbang", true, function(state) WallbangEnabled=state end)

-- UI: THROW KNIFE
local knifeCard = makeCard(CombatPage, "THROW KNIFE")
do
    local knifeBtnSet = makeDrawer(makeToggle(knifeCard, "Throw Knife (Кнопка)", false, function(state) KnifeBtn.Visible=state end))
    makeToggle(knifeBtnSet, "Двигать кнопку", false, function(state) KnifeBtnDraggable=state end)
end

-- UI: ФЛИНГ
local flingCard = makeCard(CombatPage, "ФЛИНГ")
makeFlingBtn(flingCard, "FLING SHERIFF", Color3.fromRGB(0,0,180), function() FlingPlayer(getSheriff()) end)
makeFlingBtn(flingCard, "FLING MURDERER", Color3.fromRGB(180,0,0), function() FlingPlayer(getMurderer()) end)

-- ХОТКЕИ
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.E then local m=getMurderer(); if m then FireInstant(m) end end
    if input.KeyCode == Enum.KeyCode.Q then ThrowKnife() end
end)

-- ПУЛЬС
local function pulseBtn(btn, baseSize)
    TweenService:Create(btn, TweenInfo.new(0.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out), {
        Size=UDim2.new(0,baseSize.X.Offset+20,0,baseSize.Y.Offset+6),
        BackgroundColor3=Theme.Accent, TextColor3=Theme.Bg
    }):Play()
    task.delay(0.12, function()
        TweenService:Create(btn, TweenInfo.new(0.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out), {
            Size=baseSize, BackgroundColor3=Theme.Surface, TextColor3=Theme.Text
        }):Play()
    end)
end

local sDragging,sDragStart,sStartPos,sMoved,sPressed=false,nil,nil,false,false
ShotBtn.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        sPressed=true; sMoved=false
        if ShotBtnDraggable then sDragging=true; sDragStart=input.Position; sStartPos=ShotBtn.Position end
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if sDragging and ShotBtnDraggable and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
        local d=input.Position-sDragStart
        if math.abs(d.X)>5 or math.abs(d.Y)>5 then sMoved=true; ShotBtn.Position=UDim2.new(sStartPos.X.Scale,sStartPos.X.Offset+d.X,sStartPos.Y.Scale,sStartPos.Y.Offset+d.Y) end
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        sDragging=false
        if sPressed and not sMoved then pulseBtn(ShotBtn,UDim2.new(0,200,0,56)); local m=getMurderer(); if m then FireInstant(m) end end
        sPressed=false
    end
end)

local kDragging,kDragStart,kStartPos,kMoved,kPressed=false,nil,nil,false,false
KnifeBtn.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        kPressed=true; kMoved=false
        if KnifeBtnDraggable then kDragging=true; kDragStart=input.Position; kStartPos=KnifeBtn.Position end
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if kDragging and KnifeBtnDraggable and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
        local d=input.Position-kDragStart
        if math.abs(d.X)>5 or math.abs(d.Y)>5 then kMoved=true; KnifeBtn.Position=UDim2.new(kStartPos.X.Scale,kStartPos.X.Offset+d.X,kStartPos.Y.Scale,kStartPos.Y.Offset+d.Y) end
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        kDragging=false
        if kPressed and not kMoved then pulseBtn(KnifeBtn,UDim2.new(0,200,0,56)); ThrowKnife() end
        kPressed=false
    end
end)

-- ============================================================
-- УТИЛИТЫ
-- ============================================================
local UtilityPage = Tabs["Utility"].Page
local NoclipEnabled = false
local SlideEnabled  = false
local SlideSpeed    = 45
local AutoGunEnabled= false
local SpeedEnabled, SpeedValue = false, DEFAULT_SPEED
local JumpEnabled,  JumpValue  = false, DEFAULT_JUMP

local moveCard = makeCard(UtilityPage, "ДВИЖЕНИЕ")
do
    local speedSet = makeDrawer(makeToggle(moveCard, "Speed Hack", false, function(s) SpeedEnabled=s end))
    makeSlider(speedSet, "Speed", 16, 200, 16, function(v) SpeedValue=v end)
    local jumpSet = makeDrawer(makeToggle(moveCard, "Jump Hack", false, function(s) JumpEnabled=s end))
    makeSlider(jumpSet, "Jump", 50, 500, 50, function(v) JumpValue=v end)
    makeToggle(moveCard, "Noclip", false, function(s) NoclipEnabled=s end)
    local slideSet = makeDrawer(makeToggle(moveCard, "Slide Glitch", false, function(s) SlideEnabled=s end))
    makeSlider(slideSet, "Скорость слайда", 10, 150, 45, function(v) SlideSpeed=v end)
end

local spinCard = makeCard(UtilityPage, "СПИН")
do
    local spinSet = makeDrawer(makeToggle(spinCard, "Крутилка", false, function(state)
        SpinEnabled = state
        if state then startSpin() else stopSpin() end
    end))
    makeSlider(spinSet, "Скорость спина", 1, 50, 10, function(v) SpinSpeed=v end)
end

local bhopCard = makeCard(UtilityPage, "БАНИХОП")
makeToggle(bhopCard, "Bunny Hop", false, function(state)
    BhopEnabled = state
    if state then startBhop() else stopBhop() end
end)

RunService.Stepped:Connect(function()
    if not NoclipEnabled then return end
    local char = LocalPlayer.Character
    if char then for _,p in ipairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end end
end)
RunService.Heartbeat:Connect(function(dt)
    if not SlideEnabled then return end
    local char=LocalPlayer.Character
    local hrp=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if hrp and hum and hum.MoveDirection.Magnitude>0 then hrp.CFrame=hrp.CFrame+hum.MoveDirection*(SlideSpeed*dt) end
end)
RunService.Heartbeat:Connect(function()
    local char=LocalPlayer.Character
    if not char then return end
    local hum=char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    hum.WalkSpeed = SpeedEnabled and SpeedValue or DEFAULT_SPEED
    if not hum.UseJumpPower then hum.UseJumpPower=true end
    hum.JumpPower = JumpEnabled and JumpValue or DEFAULT_JUMP
end)

makeToggle(UtilityPage, "Auto Gun Grab", false, function(state)
    AutoGunEnabled=state
    if state then
        task.spawn(function()
            while AutoGunEnabled do
                task.wait(0.5)
                local function getGunDrop()
                    for _,v in pairs(workspace:GetDescendants()) do
                        if v.Name=="GunDrop" then return v:IsA("Model") and v:FindFirstChild("Handle") or v end
                    end
                end
                local gp=getGunDrop()
                local ch=LocalPlayer.Character
                local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
                if gp and hrp then
                    local t0=tick()
                    repeat
                        if not gp or not gp.Parent or not ch or not ch.Parent then break end
                        if gp:IsA("BasePart") then gp.CFrame=hrp.CFrame else gp:PivotTo(hrp.CFrame) end
                        if firetouchinterest then pcall(function() firetouchinterest(hrp,gp,0); firetouchinterest(hrp,gp,1) end) end
                        task.wait(0.05)
                    until LocalPlayer.Backpack:FindFirstChild("Gun") or tick()-t0>3
                end
            end
        end)
    end
end)

local grabCard = makeCard(UtilityPage, "ПУШКИ")
makeButton(grabCard, "🚀 Притянуть GunDrop сейчас", Theme.Card, function()
    local function getGunDrop()
        for _,v in pairs(workspace:GetDescendants()) do
            if v.Name=="GunDrop" then return v:IsA("Model") and v:FindFirstChild("Handle") or v end
        end
    end
    local gp=getGunDrop()
    local ch=LocalPlayer.Character
    local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
    if gp and hrp then
        if gp:IsA("BasePart") then gp.CFrame=hrp.CFrame else gp:PivotTo(hrp.CFrame) end
        if firetouchinterest then pcall(function() firetouchinterest(hrp,gp,0); firetouchinterest(hrp,gp,1) end) end
    end
end)

local skinCard = makeCard(UtilityPage, "СКИНЫ")
local SkinInput = makeInput(skinCard, "Введи ник игрока...")
local function copySkin(targetName)
    local targetPlr
    for _,p in ipairs(Players:GetPlayers()) do
        if p.Name:lower():find(targetName:lower()) then targetPlr=p; break end
    end
    if not targetPlr or not targetPlr.Character then return end
    local myChar=LocalPlayer.Character
    if not myChar then return end
    for _,obj in ipairs(targetPlr.Character:GetDescendants()) do
        if obj:IsA("Shirt") then
            local s=myChar:FindFirstChildOfClass("Shirt") or Instance.new("Shirt",myChar)
            s.ShirtTemplate=obj.ShirtTemplate
        elseif obj:IsA("Pants") then
            local p=myChar:FindFirstChildOfClass("Pants") or Instance.new("Pants",myChar)
            p.PantsTemplate=obj.PantsTemplate
        elseif obj:IsA("Accessory") then
            if not myChar:FindFirstChild(obj.Name) then obj:Clone().Parent=myChar end
        elseif obj:IsA("BodyColors") then
            local bc=myChar:FindFirstChildOfClass("BodyColors")
            if bc then
                bc.HeadColor3=obj.HeadColor3; bc.TorsoColor3=obj.TorsoColor3
                bc.LeftArmColor3=obj.LeftArmColor3; bc.RightArmColor3=obj.RightArmColor3
                bc.LeftLegColor3=obj.LeftLegColor3; bc.RightLegColor3=obj.RightLegColor3
            end
        end
    end
end
makeButton(skinCard, "👕 Применить скин", Theme.Accent, function()
    if SkinInput.Text~="" then copySkin(SkinInput.Text) end
end)

-- ============================================================
-- ОСКОЛКИ ПРИ ЗАКРЫТИИ
-- ============================================================
local function spawnShards()
    local absPos  = Menu.AbsolutePosition
    local absSize = Menu.AbsoluteSize
    for _ = 1, 14 do
        local sw = math.random(30,90); local sh = math.random(20,60)
        local sx = absPos.X + math.random(0, math.max(1, absSize.X-sw))
        local sy = absPos.Y + math.random(0, math.max(1, absSize.Y-sh))
        local shard = Instance.new("Frame")
        shard.Size = UDim2.new(0,sw,0,sh); shard.Position = UDim2.new(0,sx,0,sy)
        shard.BackgroundColor3 = math.random()>0.5 and Theme.Surface or Theme.Card
        shard.BackgroundTransparency = 0.1; shard.BorderSizePixel = 0; shard.ZIndex = 300
        shard.Parent = ScreenGui
        Instance.new("UICorner", shard).CornerRadius = UDim.new(0,4)
        local shine = Instance.new("Frame")
        shine.Size = UDim2.new(1,0,0,1); shine.Position = UDim2.new(0,0,0.3,0)
        shine.BackgroundColor3 = Theme.Accent; shine.BackgroundTransparency = 0.6
        shine.BorderSizePixel = 0; shine.ZIndex = 301; shine.Parent = shard
        local cx = absPos.X + absSize.X/2; local cy = absPos.Y + absSize.Y/2
        local dx = (sx+sw/2)-cx; local dy = (sy+sh/2)-cy
        local len = math.sqrt(dx*dx+dy*dy); if len < 1 then len=1 end
        local nx,ny = dx/len, dy/len
        local speed = math.random(80,220); local spread = math.random(-40,40)
        local targetX = sx + nx*speed + spread
        local targetY = sy + ny*speed + spread + math.random(30,80)
        local duration = math.random(28,55)/100
        TweenService:Create(shard, TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out), {
            Position=UDim2.new(0,targetX,0,targetY),
            BackgroundTransparency=1,
            Size=UDim2.new(0,sw*math.random(60,110)/100,0,sh*math.random(60,110)/100),
        }):Play()
        TweenService:Create(shine, TweenInfo.new(duration), {BackgroundTransparency=1}):Play()
        task.delay(duration+0.05, function() if shard then shard:Destroy() end end)
    end
end

-- ============================================================
-- ОТКРЫТИЕ / ЗАКРЫТИЕ
-- ============================================================
local isOpen = false
local function openMenu()
    isOpen = true
    Menu.Visible = true
    Menu.Size = UDim2.new(0,currentW,0,0)
    Menu.Position = UDim2.new(0.5,-currentW/2,0.5,0)
    TweenService:Create(Menu, TweenInfo.new(0.22,Enum.EasingStyle.Quart,Enum.EasingDirection.Out), {
        Size=UDim2.new(0,currentW,0,currentH), Position=startPosFor(currentW, currentH)
    }):Play()
end
local function closeMenu()
    if not isOpen then return end
    isOpen = false
    spawnShards()
    local tween = TweenService:Create(Menu, TweenInfo.new(0.13,Enum.EasingStyle.Quad,Enum.EasingDirection.In), {
        Size=UDim2.new(0,currentW,0,0), Position=UDim2.new(0.5,-currentW/2,0.5,0), BackgroundTransparency=0.6,
    })
    tween:Play()
    tween.Completed:Connect(function()
        Menu.Visible=false; Menu.BackgroundTransparency=0
        Menu.Size=UDim2.new(0,currentW,0,currentH); Menu.Position=startPosFor(currentW, currentH)
    end)
end
Trigger.MouseButton1Click:Connect(function() if isOpen then closeMenu() else openMenu() end end)
Trigger.MouseEnter:Connect(function() TweenService:Create(Trigger,TweenInfo.new(0.15),{BackgroundTransparency=0.0}):Play() end)
Trigger.MouseLeave:Connect(function() TweenService:Create(Trigger,TweenInfo.new(0.15),{BackgroundTransparency=0.15}):Play() end)
CloseBtn.MouseButton1Click:Connect(closeMenu)

selectTab("Combat")
openMenu()
print("[SALL HUB · AXIOM MONO] Загружено. Точный выстрел по реальной позиции + 4 магических трейсера.")
