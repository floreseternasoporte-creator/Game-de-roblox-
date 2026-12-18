--[[ 🌱 GROW A GARDEN — NEXUS HUB v8 (Delta)
     Panel propio (sin librerías externas) · detecta GaG1 / GaG2 ]]

local Players    = game:GetService("Players")
local RS         = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting   = game:GetService("Lighting")
local LP         = Players.LocalPlayer

--// Estado
local S = { harvest = true, sell = true, steal = true }
local Stats = { harvested = 0, stolen = 0, sold = 0 }

-- ============================================================
--  1) PANEL (se crea SIEMPRE y primero)
-- ============================================================
local okGui, CoreGui = pcall(function() return game:GetService("CoreGui") end)
local guiParent = okGui and CoreGui or LP:WaitForChild("PlayerGui")

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NexusHub_" .. tostring(math.random(100000, 999999))
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = guiParent

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 270, 0, 330)
Frame.Position = UDim2.new(0, 20, 0, 60)
Frame.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Draggable = true
Frame.Parent = ScreenGui
Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 14)

-- Cabecera con gradiente
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 46)
Header.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
Header.BorderSizePixel = 0
Header.Parent = Frame
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 14)

local Gradient = Instance.new("UIGradient")
Gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 130, 246)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 85, 247)),
})
Gradient.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -20, 0, 24)
Title.Position = UDim2.new(0, 12, 0, 4)
Title.BackgroundTransparency = 1
Title.Font = Enum.Font.GothamBold
Title.TextSize = 15
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Text = "⚡ NEXUS HUB v8"
Title.Parent = Header

local PhaseLabel = Instance.new("TextLabel")
PhaseLabel.Size = UDim2.new(1, -20, 0, 16)
PhaseLabel.Position = UDim2.new(0, 12, 0, 26)
PhaseLabel.BackgroundTransparency = 1
PhaseLabel.Font = Enum.Font.Gotham
PhaseLabel.TextSize = 10
PhaseLabel.TextColor3 = Color3.fromRGB(220, 230, 255)
PhaseLabel.TextXAlignment = Enum.TextXAlignment.Left
PhaseLabel.Text = "Detectando fase..."
PhaseLabel.Parent = Header

local function setPhase(t)
    PhaseLabel.Text = t
end

-- Estado / diagnóstico
local Diag = Instance.new("TextLabel")
Diag.Size = UDim2.new(1, -20, 0, 22)
Diag.Position = UDim2.new(0, 12, 0, 52)
Diag.BackgroundTransparency = 1
Diag.Font = Enum.Font.Gotham
Diag.TextSize = 11
Diag.TextColor3 = Color3.fromRGB(130, 255, 160)
Diag.TextXAlignment = Enum.TextXAlignment.Left
Diag.Text = "Cargando..."
Diag.Parent = Frame

local function setDiag(t, color)
    Diag.Text = t
    if color then Diag.TextColor3 = color end
end

-- Función para crear botones toggle
local function makeToggle(y, label, key)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 34)
    btn.Position = UDim2.new(0, 10, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = true
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = label .. ": " .. (S[key] and "ON" or "OFF")
    btn.Parent = Frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local function refresh()
        btn.Text = label .. ": " .. (S[key] and "ON" or "OFF")
        btn.BackgroundColor3 = S[key]
            and Color3.fromRGB(34, 197, 94)
            or Color3.fromRGB(70, 70, 90)
    end

    refresh()
    btn.MouseButton1Click:Connect(function()
        S[key] = not S[key]
        refresh()
    end)
end

makeToggle(80,  "☀️ Auto Harvest", "harvest")
makeToggle(120, "💰 Auto Sell",    "sell")
makeToggle(160, "🌙 Auto Steal",   "steal")

-- Stats
local StatsLabel = Instance.new("TextLabel")
StatsLabel.Size = UDim2.new(1, -20, 0, 20)
StatsLabel.Position = UDim2.new(0, 12, 0, 206)
StatsLabel.BackgroundTransparency = 1
StatsLabel.Font = Enum.Font.Gotham
StatsLabel.TextSize = 11
StatsLabel.TextColor3 = Color3.fromRGB(140, 200, 255)
StatsLabel.TextXAlignment = Enum.TextXAlignment.Left
StatsLabel.Text = "📊 Cosechadas: 0 · Robadas: 0 · Ventas: 0"
StatsLabel.Parent = Frame

local function refreshStats()
    StatsLabel.Text = ("📊 Cosechadas: %d · Robadas: %d · Ventas: %d")
        :format(Stats.harvested, Stats.stolen, Stats.sold)
end

-- Botón cerrar
local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(1, -20, 0, 26)
CloseBtn.Position = UDim2.new(0, 10, 0, 290)
CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
CloseBtn.BorderSizePixel = 0
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 11
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Text = "❌ Cerrar panel"
CloseBtn.Parent = Frame
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 8)
CloseBtn.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
end)

setDiag("✔ Panel listo", Color3.fromRGB(130, 255, 160))

-- ============================================================
--  2) AUTO-DETECCIÓN DE VERSIÓN (GaG1 / GaG2)
-- ============================================================
local Mode, World, GetPlants, IsMyPlot

-- Intentar GaG1 (workspace.Farm → Farming)
do
    local farm = workspace:FindFirstChild("Farm")
    if farm then
        for _, farmObj in ipairs(farm:GetChildren()) do
            local imp = farmObj:FindFirstChild("Important")
            local plants = imp and imp:FindFirstChild("Plants_Physical")
            local data = imp and imp:FindFirstChild("Data")
            local owner = data and data:FindFirstChild("Owner")
            if plants and owner then
                Mode = "GAG1"
                World = farm
                GetPlants = function(p)
                    local i = p:FindFirstChild("Important")
                    return i and i:FindFirstChild("Plants_Physical")
                end
                IsMyPlot = function(p)
                    local i = p:FindFirstChild("Important")
                    local d = i and i:FindFirstChild("Data")
                    local o = d and d:FindFirstChild("Owner")
                    return o and o.Value == LP.Name
                end
                break
            end
        end
    end
end

-- Intentar GaG2 (workspace.Gardens)
if not Mode then
    local gardens = workspace:FindFirstChild("Gardens")
    if gardens then
        Mode = "GAG2"
        World = gardens
        GetPlants = function(p) return p:FindFirstChild("Plants") end
        IsMyPlot = function(p)
            local pl = p:FindFirstChild("Plants")
            if not pl then return false end
            local uid = tostring(LP.UserId)
            for _, x in ipairs(pl:GetChildren()) do
                if x.Name:sub(1, #uid) == uid then return true end
            end
            return false
        end
    end
end

if Mode then
    setDiag("✔ Modo detectado: " .. Mode, Color3.fromRGB(130, 255, 160))
else
    setDiag("⚠ No reconocí el mundo — corre el PROBE", Color3.fromRGB(255, 200, 90))
end

-- ============================================================
--  3) HELPERS
-- ============================================================
local function getHRP()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getMyPlot()
    if not World then return nil end
    for _, p in ipairs(World:GetChildren()) do
        if IsMyPlot(p) then return p end
    end
    return nil
end

local function getPhase()
    local t = Lighting.ClockTime
    if t >= 17.5 and t < 18 then return "Dusk"
    elseif t >= 18 or t < 5.5 then return "Night"
    else return "Day" end
end

local function goHome()
    local myPlot = getMyPlot()
    local sp = myPlot and myPlot:FindFirstChild("SpawnPoint")
    local h = getHRP()
    if sp and h then
        h.CFrame = CFrame.new(sp.Position + Vector3.new(0, 3, 0))
    end
end

-- ============================================================
--  4) BUCLE HARVEST (cosecha tu jardín)
-- ============================================================
task.spawn(function()
    while true do
        if S.harvest and Mode then
            pcall(function()
                local h = getHRP()
                local myPlot = getMyPlot()
                local plants = myPlot and GetPlants(myPlot)
                if h and plants then
                    for _, plant in ipairs(plants:GetChildren()) do
                        local fruits = plant:FindFirstChild("Fruits")
                        local cands = fruits and fruits:GetChildren() or {plant}
                        for _, fr in ipairs(cands) do
                            local pr = fr:FindFirstChildWhichIsA("ProximityPrompt", true)
                            if pr and pr.Enabled then
                                local age = fr:GetAttribute("Age")
                                local maxAge = fr:GetAttribute("MaxAge")
                                if not age or not maxAge or age >= maxAge then
                                    local okPivot, pivot = pcall(function()
                                        return fr:GetPivot()
                                    end)
                                    if okPivot then
                                        h.CFrame = pivot * CFrame.new(0, 3, 0)
                                    end
                                    task.wait(0.05)
                                    fireproximityprompt(pr)
                                    Stats.harvested += 1
                                    refreshStats()
                                end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.7)
    end
end)

-- ============================================================
--  5) BUCLE SELL (vender)
-- ============================================================
task.spawn(function()
    while true do
        if S.sell and Mode then
            pcall(function()
                if Mode == "GAG1" and RS:FindFirstChild("GameEvents") then
                    RS.GameEvents.Sell_Inventory:FireServer()
                elseif Mode == "GAG2" then
                    local okNet, Net = pcall(function()
                        return require(RS.SharedModules.Networking)
                    end)
                    if okNet and Net.Sell then
                        Net.Sell.SellAll:Fire()
                    end
                end
                Stats.sold += 1
                refreshStats()
            end)
        end
        task.wait(2.5)
    end
end)

-- ============================================================
--  6) BUCLE STEAL (robo nocturno)
-- ============================================================
task.spawn(function()
    while true do
        if S.steal and Mode and getPhase() == "Night" then
            pcall(function()
                local h = getHRP()
                if h then
                    for _, plot in ipairs(World:GetChildren()) do
                        if not S.steal or getPhase() ~= "Night" then break end
                        if not IsMyPlot(plot) then
                            local plants = GetPlants(plot)
                            if plants then
                                for _, plant in ipairs(plants:GetChildren()) do
                                    if not S.steal or getPhase() ~= "Night" then break end
                                    local pr = plant:FindFirstChildWhichIsA("ProximityPrompt", true)
                                    if pr and pr.Enabled then
                                        local okPivot, pivot = pcall(function()
                                            return plant:GetPivot()
                                        end)
                                        if okPivot then h.CFrame = pivot * CFrame.new(0, 3, 0) end
                                        task.wait(0.1)
                                        fireproximityprompt(pr)
                                        goHome()
                                        Stats.stolen += 1
                                        refreshStats()
                                        task.wait(0.3)
                                    end
                                end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.8)
    end
end)

-- ============================================================
--  7) INDICADOR DE FASE
-- ============================================================
task.spawn(function()
    while true do
        local ok, phase = pcall(getPhase)
        if ok then
            local emoji = phase == "Night" and "🌙 NOCHE" or phase == "Dusk" and "🌆 ATARDECER" or "☀️ DÍA"
            setPhase(emoji .. " · ClockTime " .. string.format("%.1f", Lighting.ClockTime))
        end
        task.wait(1)
    end
end)

print("[NEXUS HUB] v8 cargado ✔")
