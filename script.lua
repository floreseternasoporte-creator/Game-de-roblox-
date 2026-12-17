--=============================================================
--  VENICE SHOP · 99 NITF · v11 · Delta
--  Tandas apartadas · freno de zona · sin interrupciones
--=============================================================

if getgenv().VS99 then pcall(function() getgenv().VS99:Destroy() end) end

local Players = game:GetService("Players")
local RS      = game:GetService("ReplicatedStorage")
local UIS     = game:GetService("UserInputService")
local Run     = game:GetService("RunService")
local VU      = game:GetService("VirtualUser")
local lp      = Players.LocalPlayer

local S = { clon = false, real = true, autoReal = true, freno = true, altura = 0,
            god = true, hambre = false, infJmp = false, speed = 16 }
local MAX_ZONA = 30
local activa, plantillas, cayendo, llovidos = {}, {}, {}, {}
local cacheDestino, cacheItems, cacheRemotes, cacheRemotesT = nil, nil, nil, 0
local bReal, bClonRef

--------------------------------------------------------------- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "VS99"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end
getgenv().VS99 = gui

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(272, 440)
main.Position = UDim2.new(1, -284, 0, 44)
main.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
main.BorderSizePixel = 0; main.Active = true; main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local st = Instance.new("UIStroke", main)
st.Color = Color3.fromRGB(60, 130, 255); st.Thickness = 1.5

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 26); title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1; title.Font = Enum.Font.GothamBold
title.TextSize = 12; title.TextColor3 = Color3.fromRGB(120, 175, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "VENICE SHOP v11"; title.Parent = main

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(24, 22); close.Position = UDim2.new(1, -32, 0, 3)
close.BackgroundColor3 = Color3.fromRGB(40, 40, 48); close.Text = "X"
close.TextColor3 = Color3.fromRGB(255, 255, 255); close.Font = Enum.Font.GothamBold
close.TextSize = 11; close.Parent = main
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

local drag, start
title.InputBegan:Connect(function(i)
    if i.UserInputType.Name:find("Touch") or i.UserInputType.Name:find("MouseButton1") then drag, start = true, i.Position end
end)
UIS.InputChanged:Connect(function(i)
    if drag and (i.UserInputType.Name:find("Touch") or i.UserInputType.Name:find("MouseMovement")) then
        local d = i.Position - start
        main.Position = UDim2.new(main.Position.X.Scale, main.Position.X.Offset + d.X, main.Position.Y.Scale, main.Position.Y.Offset + d.Y)
        start = i.Position
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType.Name:find("Touch") or i.UserInputType.Name:find("MouseButton1") then drag = false end
end)

local barra = Instance.new("Frame")
barra.Size = UDim2.new(1, -16, 0, 24); barra.Position = UDim2.fromOffset(8, 28)
barra.BackgroundTransparency = 1; barra.Parent = main
local blay = Instance.new("UIListLayout", barra)
blay.FillDirection = Enum.FillDirection.Horizontal
blay.Padding = UDim.new(0, 3)

local area = Instance.new("Frame")
area.Size = UDim2.new(1, -10, 1, -80); area.Position = UDim2.fromOffset(5, 54)
area.BackgroundTransparency = 1; area.ClipsDescendants = true; area.Parent = main

local function nota(t)
    if not gui.Parent then return end
    local n = Instance.new("TextLabel")
    n.Size = UDim2.new(1, -16, 0, 24); n.Position = UDim2.new(0, 8, 1, -26)
    n.BackgroundTransparency = 1; n.Font = Enum.Font.Gotham; n.TextSize = 10
    n.TextWrapped = true; n.TextColor3 = Color3.fromRGB(165, 165, 175); n.Text = t
    n.Parent = main
    task.delay(3.4, function() if n.Parent then n:Destroy() end end)
end

local pestanas = {}
local function crearPestana(nombre)
    local tb = Instance.new("TextButton")
    tb.Size = UDim2.new(1 / 4, -3, 1, 0)
    tb.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
    tb.Text = nombre; tb.TextColor3 = Color3.fromRGB(180, 180, 190)
    tb.Font = Enum.Font.GothamBold; tb.TextSize = 9; tb.Parent = barra
    Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 6)

    local f = Instance.new("ScrollingFrame")
    f.Size = UDim2.new(1, 0, 1, 0); f.BackgroundTransparency = 1
    f.ScrollBarThickness = 6; f.ScrollBarImageColor3 = Color3.fromRGB(70, 110, 200)
    f.ScrollingDirection = Enum.ScrollingDirection.Y
    f.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
    f.CanvasSize = UDim2.new(0, 0, 0, 0)
    f.AutomaticCanvasSize = Enum.AutomaticSize.Y
    f.ClipsDescendants = true; f.Visible = false; f.Parent = area

    local ty = 2
    local function sec(t)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -20, 0, 14); l.Position = UDim2.fromOffset(8, ty)
        l.BackgroundTransparency = 1; l.Font = Enum.Font.GothamBold; l.TextSize = 9
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextColor3 = Color3.fromRGB(88, 88, 98); l.Text = t:upper(); l.Parent = f
        ty = ty + 16
        return l
    end
    local function btn(t, h)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -22, 0, h or 28); b.Position = UDim2.fromOffset(8, ty)
        b.BackgroundColor3 = Color3.fromRGB(31, 31, 39); b.Text = t
        b.TextColor3 = Color3.fromRGB(225, 225, 235); b.Font = Enum.Font.GothamMedium
        b.TextSize = 11; b.TextWrapped = true; b.Parent = f
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
        ty = ty + (h or 28) + 5
        return b
    end
    tb.MouseButton1Click:Connect(function()
        for _, p in pairs(pestanas) do
            p.f.Visible = false
            p.b.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
            p.b.TextColor3 = Color3.fromRGB(180, 180, 190)
        end
        f.Visible = true
        tb.BackgroundColor3 = Color3.fromRGB(45, 95, 190)
        tb.TextColor3 = Color3.fromRGB(255, 255, 255)
    end)
    pestanas[nombre] = { b = tb, f = f }
    return sec, btn
end

local function pintar(b, on)
    b.BackgroundColor3 = on and Color3.fromRGB(30, 105, 60) or Color3.fromRGB(31, 31, 39)
    b.TextColor3 = on and Color3.fromRGB(140, 255, 180) or Color3.fromRGB(225, 225, 235)
end
local function toggle(n, k, b)
    S[k] = not S[k]; pintar(b, S[k]); b.Text = n .. ": " .. (S[k] and "ON" or "OFF")
end
local function hrp()
    local c = lp.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 then return r end
end

--------------------------------------------------------------- BASES
local function moverModelo(m, destino)
    pcall(function() m:PivotTo(CFrame.new(destino)) end)
end

local function buscarDestino(clave)
    if cacheDestino[clave] and cacheDestino[clave].Parent then return cacheDestino[clave] end
    local mapa = workspace:FindFirstChild("Map")
    if not mapa then return end
    for _, o in ipairs(mapa:GetDescendants()) do
        if o:IsA("BasePart") and o.Name:lower():find(clave) then cacheDestino[clave] = o; return o end
    end
end

local function carpetaItems()
    if cacheItems and cacheItems.Parent then return cacheItems end
    for _, o in ipairs(workspace:GetChildren()) do
        if o:IsA("Folder") and o.Name:lower():find("item") then cacheItems = o; return o end
    end
end

local function sueloDebajo(pos)
    local filtro = {}
    if lp.Character then table.insert(filtro, lp.Character) end
    local it = carpetaItems()
    if it then table.insert(filtro, it) end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = filtro
    params.IgnoreWater = false
    local hit = workspace:Raycast(pos + Vector3.new(0, 90, 0), Vector3.new(0, -400, 0), params)
    if hit then return hit.Position, hit.Material end
end

local LLUVIA = {
    { k = "carne", t = "CARNE", p = { "Meat", "Morsel" } },
    { k = "zanahoria", t = "ZANAHORIA", p = { "Carrot" } },
    { k = "uvas", t = "UVAS", p = { "Grape" } },
    { k = "pastel", t = "PASTEL", p = { "Cake" } },
    { k = "bayas", t = "BAYAS", p = { "Berry" } },
    { k = "pescado", t = "PESCADO", p = { "Fish" } },
    { k = "madera", t = "MADERA", p = { "Log" } },
    { k = "carbon", t = "CARBON", p = { "Coal" } },
    { k = "combustible", t = "COMBUSTIBLE", p = { "Fuel", "Oil" } },
    { k = "vendas", t = "VENDAS", p = { "Bandage" } },
    { k = "botiquin", t = "BOTIQUIN", p = { "MedKit", "Med Kit" } },
    { k = "municion", t = "MUNICION", p = { "Ammo" } },
}

local function coincide(nombre, patrones)
    for _, pat in ipairs(patrones) do
        if nombre:lower():find(pat:lower(), 1, true) then return true end
    end
    return false
end

--------------------------------------------------------------- MODO LOCAL
local function limpiarViejos()
    while #llovidos > 300 do
        local v = table.remove(llovidos, 1)
        pcall(function() if v then v:Destroy() end end)
    end
end

local function buscarPlantilla(def, itens)
    if plantillas[def.k] and plantillas[def.k].Parent then return plantillas[def.k] end
    for _, o in ipairs(itens:GetChildren()) do
        if o:IsA("Model") and o.PrimaryPart and coincide(o.Name, def.p) and not o:GetAttribute("VS99") then
            plantillas[def.k] = o
            return o
        end
    end
end

local function soltarLocal(r, def, itens)
    local base = r.Position
    local puestos = 0
    for _, o in ipairs(itens:GetChildren()) do
        if puestos >= 5 then break end
        if o:IsA("Model") and o.PrimaryPart and coincide(o.Name, def.p) then
            if math.abs(o.PrimaryPart.Position.Y - base.Y) < 14 then
                moverModelo(o, Vector3.new(base.X + math.random(-26, 26), base.Y + 40,
                    base.Z + math.random(-26, 26)))
                table.insert(cayendo, { m = o, y = base.Y + 1.2 })
                puestos = puestos + 1
            end
        end
    end
    if puestos < 5 and S.clon then
        local tpl = buscarPlantilla(def, itens)
        if tpl then
            for _ = 1, (5 - puestos) do
                local c = tpl:Clone()
                c:SetAttribute("VS99", true)
                pcall(function() c:PivotTo(CFrame.new(base.X + math.random(-26, 26),
                    base.Y + 40, base.Z + math.random(-26, 26))) end)
                c.Parent = itens
                table.insert(llovidos, c)
                table.insert(cayendo, { m = c, y = base.Y + 1.2 })
            end
            limpiarViejos()
        end
    end
end

task.spawn(function()
    while gui.Parent do
        local r = hrp()
        local itens = carpetaItems()
        if r and itens and not S.real then
            for _, def in ipairs(LLUVIA) do
                if activa[def.k] then pcall(soltarLocal, r, def, itens) end
            end
        end
        task.wait(0.3)
    end
end)

task.spawn(function()
    while gui.Parent do
        local i = 1
        while i <= #cayendo do
            local e = cayendo[i]
            local m = e.m
            if m and m.Parent and m.PrimaryPart then
                local pos = m.PrimaryPart.Position
                if pos.Y <= e.y then
                    pcall(function() m:PivotTo(CFrame.new(pos.X, e.y, pos.Z)) end)
                    table.remove(cayendo, i)
                else
                    pcall(function() m:PivotTo(CFrame.new(pos.X, pos.Y - 3.5, pos.Z)) end)
                    i = i + 1
                end
            else
                table.remove(cayendo, i)
            end
        end
        task.wait(0.03)
    end
end)

--------------------------------------------------------------- REMOTES
local function todosRemotes()
    if cacheRemotes and (os.clock() - cacheRemotesT) < 6 then return cacheRemotes end
    local out = {}
    for _, o in ipairs(RS:GetDescendants()) do
        if o:IsA("RemoteEvent") or o:IsA("RemoteFunction") then table.insert(out, o) end
    end
    cacheRemotes, cacheRemotesT = out, os.clock()
    return out
end

local function filtrarRemotes(claves, limite)
    local out = {}
    for _, o in ipairs(todosRemotes()) do
        if limite and #out >= limite then break end
        local nome = o.Name:lower()
        for _, k in ipairs(claves) do
            if nome:find(k, 1, true) then table.insert(out, o); break end
        end
    end
    return out
end

local function buscarInventario(def)
    for _, raiz in ipairs({ lp:FindFirstChild("Inventory"), lp:FindFirstChild("Backpack"), lp.Character }) do
        if raiz then
            for _, o in ipairs(raiz:GetChildren()) do
                if (o:IsA("Tool") or o:IsA("Model")) and coincide(o.Name, def.p) then return o end
            end
        end
    end
end

local function distXZ(a, b)
    return (Vector2.new(a.X, a.Z) - Vector2.new(b.X, b.Z)).Magnitude
end

local function contarCerca(pos, radio)
    local c = carpetaItems()
    if not c then return 0 end
    local n = 0
    for _, o in ipairs(c:GetChildren()) do
        local p = o:IsA("Model") and o.PrimaryPart and o.PrimaryPart.Position
        if p and distXZ(p, pos) <= radio then n = n + 1 end
    end
    return n
end

local function contarEnSuelo(piso, radio)
    local c = carpetaItems()
    if not c then return 0 end
    local n = 0
    for _, o in ipairs(c:GetChildren()) do
        local p = o:IsA("Model") and o.PrimaryPart and o.PrimaryPart.Position
        if p and distXZ(p, piso) <= radio and math.abs(p.Y - piso.Y) <= 15 then n = n + 1 end
    end
    return n
end

local dropRem, dropModo, giveRem
local MODOS = { "inst", "nombre", "inst1", "ingles" }

local function argsDe(modo, inst, def)
    if modo == "inst" then return { inst }
    elseif modo == "nombre" then return { inst.Name }
    elseif modo == "inst1" then return { inst, 1 }
    elseif modo == "ingles" then return { def.p[1] }
    elseif modo == "clave" then return { def.k } end
end

local function dispararRem(rem, args)
    pcall(function()
        if rem:IsA("RemoteFunction") then rem:InvokeServer(unpack(args))
        else rem:FireServer(unpack(args)) end
    end)
end

local function descubrirDrop()
    local r = hrp(); if not r then return end
    local rems = filtrarRemotes({ "drop", "soltar", "tirar", "place", "colocar", "discard" }, 12)
    if #rems == 0 then rems = filtrarRemotes({ "item" }, 12) end
    if #rems == 0 then return end
    local probados = 0
    for _, def in ipairs(LLUVIA) do
        if probados >= 2 then break end
        local inst = buscarInventario(def)
        if inst then
            probados = probados + 1
            for _, rem in ipairs(rems) do
                for _, modo in ipairs(MODOS) do
                    local antes = contarCerca(r.Position, 22)
                    dispararRem(rem, argsDe(modo, inst, def))
                    task.wait(0.1)
                    if contarCerca(r.Position, 22) > antes then
                        dropRem, dropModo = rem, modo
                        nota("DROP OK: " .. rem.Name .. " (" .. modo .. ")")
                        return
                    end
                end
            end
        end
    end
end

local function descubrirGive()
    local rems = filtrarRemotes({ "give", "add", "obtener", "receive", "grant", "craft", "recoger", "pickup" }, 12)
    if #rems == 0 then return end
    local function cuentaInv()
        local inv = lp:FindFirstChild("Inventory")
        return inv and #inv:GetChildren() or 0
    end
    for _, def in ipairs(LLUVIA) do
        local antes = cuentaInv()
        for _, rem in ipairs(rems) do
            for _, args in ipairs({ { def.p[1] }, { def.k }, { def.t } }) do
                dispararRem(rem, args)
                task.wait(0.1)
                if cuentaInv() > antes then
                    giveRem = rem
                    nota("GIVE OK: " .. rem.Name)
                    return
                end
            end
        end
    end
end

local function rellenar(def)
    if not giveRem then return false end
    if buscarInventario(def) then return true end
    for _, args in ipairs({ { def.p[1] }, { def.k }, { def.t } }) do
        dispararRem(giveRem, args)
        task.wait(0.1)
        if buscarInventario(def) then return true end
    end
    return false
end

local function soltarUno(def)
    if not dropRem then return false end
    local inst = buscarInventario(def)
    if not inst then return false end
    local args = argsDe(dropModo, inst, def)
    if not args then return false end
    dispararRem(dropRem, args)
    return true
end

local function hayActivos()
    for _, def in ipairs(LLUVIA) do if activa[def.k] then return true end end
    return false
end

-- suelta una tanda en un punto aparte, UNA sola vez, y vuelve
local function tanda()
    local r = hrp(); if not r then return 0 end
    local base = r.Position
    local piso = sueloDebajo(base)
    if not piso then nota("Sin piso debajo.") return 0 end
    local destino = piso + Vector3.new(math.random(-10, 10), 0, math.random(-10, 10))
    local pisoDestino = sueloDebajo(destino) or piso
    pcall(function()
        r.CFrame = CFrame.new(pisoDestino + Vector3.new(0, math.max(S.altura, 0) + 3, 0))
        r.AssemblyLinearVelocity = Vector3.zero
    end)
    task.wait(0.08)
    pcall(function() r.AssemblyLinearVelocity = Vector3.zero end)
    local n = 0
    for _, def in ipairs(LLUVIA) do
        if activa[def.k] then
            if buscarInventario(def) or rellenar(def) then
                if soltarUno(def) then n = n + 1 end
                task.wait(0.13)
            end
        end
    end
    pcall(function()
        r.CFrame = CFrame.new(base + Vector3.new(0, 3, 0))
        r.AssemblyLinearVelocity = Vector3.zero
    end)
    return n
end

local function lluviaReal()
    if not dropRem then return end
    local r = hrp(); if not r then return end
    if S.freno then
        local cerca = contarCerca(r.Position, 32)
        if cerca >= MAX_ZONA then nota("Zona llena (" .. cerca .. "). Agarra antes de seguir.") return end
    end
    local n = tanda()
    if n > 0 then nota("Tanda de " .. n .. " a un lado. Agárralas.") end
end

local intentos = 0
task.spawn(function()
    while gui.Parent do
        if S.real and S.autoReal and hayActivos() then
            if not dropRem then
                intentos = intentos + 1
                pcall(descubrirDrop)
                if not giveRem and intentos == 1 then pcall(descubrirGive) end
                if not dropRem and intentos >= 2 then
                    S.real = false; S.clon = true
                    if bReal then pintar(bReal, false); bReal.Text = "MODO REAL: OFF (sin remote)" end
                    if bClonRef then pintar(bClonRef, true); bClonRef.Text = "Modo local: ON" end
                    nota("Sin remote de drop: pasé a modo local automático.")
                end
            else
                pcall(lluviaReal)
            end
        end
        task.wait(7)
    end
end)

--------------------------------------------------------------- VIDA
local function curar()
    local c = lp.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    pcall(function()
        if h.MaxHealth < 5000 then h.MaxHealth = 5000 end
        if h.Health < h.MaxHealth then h.Health = h.MaxHealth end
        h.BreakJointsOnDeath = false
    end)
end

Run.Heartbeat:Connect(function()
    if S.god then curar() end
end)

lp.CharacterAdded:Connect(function(ch)
    task.wait(0.4)
    local h = ch:FindFirstChildOfClass("Humanoid")
    if h then
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
        if S.god then curar() end
    end
end)

if lp.Character then
    local h = lp.Character:FindFirstChildOfClass("Humanoid")
    if h then pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end) end
end

task.spawn(function()
    while gui.Parent do
        if S.hambre then
            pcall(function()
                for _, raiz in ipairs({ lp, lp:FindFirstChildOfClass("PlayerGui") }) do
                    if raiz then
                        for _, o in ipairs(raiz:GetDescendants()) do
                            if o:IsA("NumberValue") or o:IsA("IntValue") then
                                local n = o.Name:lower()
                                if n:find("hunger") or n:find("hambre") or n:find("food") then o.Value = 100 end
                            end
                        end
                    end
                end
            end)
        end
        task.wait(0.3)
    end
end)

task.spawn(function()
    while gui.Parent do
        local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if h and S.speed > 16 then h.WalkSpeed = S.speed end
        task.wait(0.25)
    end
end)

--------------------------------------------------------------- PESTAÑA LLUVIA
local secL, btnL = crearPestana("Lluvia")
local estado = secL("drop: -- · give: --")

bReal = btnL("MODO REAL (todos ven): ON", 34)
pintar(bReal, true)
bReal.MouseButton1Click:Connect(function()
    S.real = not S.real
    pintar(bReal, S.real)
    bReal.Text = "MODO REAL (todos ven): " .. (S.real and "ON" or "OFF")
    if S.real then
        S.clon = false
        if bClonRef then pintar(bClonRef, false); bClonRef.Text = "Modo local: OFF" end
        if not dropRem then task.spawn(descubrirDrop) end
    end
end)

local bAuto = btnL("Auto lluvia (7s): ON", 26)
pintar(bAuto, true)
bAuto.MouseButton1Click:Connect(function() toggle("Auto lluvia", "autoReal", bAuto) end)
local bTanda = btnL("SOLTAR UNA TANDA AHORA", 30)
bTanda.MouseButton1Click:Connect(function()
    if not dropRem then nota("Sin remote de drop.") return end
    if not hayActivos() then nota("No hay ítems activos.") return end
    local n = tanda()
    nota(n > 0 and ("Tanda de " .. n .. " a un lado.") or "No salió nada.")
end)
local bFreno = btnL("Freno de zona (30): ON", 26)
pintar(bFreno, true)
bFreno.MouseButton1Click:Connect(function() toggle("Freno de zona", "freno", bFreno) end)

local ALTURAS = { 0, 8, 30 }
local idxAlt = 1
local bAltura = btnL("Caída: al ras del piso", 28)
bAltura.MouseButton1Click:Connect(function()
    idxAlt = (idxAlt % #ALTURAS) + 1
    S.altura = ALTURAS[idxAlt]
    bAltura.Text = "Caída: " .. (S.altura == 0 and "al ras del piso" or (S.altura .. " studs"))
end)

secL("Qué cae")
local botonesLluvia = {}
for i, def in ipairs(LLUVIA) do
    local b = btnL(def.t .. ": OFF")
    botonesLluvia[def.k] = b
    if i <= 3 then activa[def.k] = true; pintar(b, true); b.Text = def.t .. ": ON" end
    b.MouseButton1Click:Connect(function()
        activa[def.k] = not activa[def.k]
        pintar(b, activa[def.k])
        b.Text = def.t .. ": " .. (activa[def.k] and "ON" or "OFF")
    end)
end
local bQuitar = btnL("Apagar TODA la lluvia", 28)
bQuitar.MouseButton1Click:Connect(function()
    for k in pairs(activa) do activa[k] = false end
    for k, b in pairs(botonesLluvia) do pintar(b, false); b.Text = k:upper() .. ": OFF" end
    for _, o in ipairs(llovidos) do pcall(function() o:Destroy() end) end
    llovidos, cayendo = {}, {}
    nota("Lluvia apagada.")
end)
local bLimpiar = btnL("Borrar items lejanos (local)", 28)
bLimpiar.MouseButton1Click:Connect(function()
    local r = hrp(); local c = carpetaItems()
    if not r or not c then return end
    local n = 0
    for _, o in ipairs(c:GetChildren()) do
        local p = o:IsA("Model") and o.PrimaryPart and o.PrimaryPart.Position
        if p and distXZ(p, r.Position) > 45 then o:Destroy(); n = n + 1 end
    end
    nota("Borrados " .. n .. " lejanos.")
end)
bClonRef = btnL("Modo local: OFF", 26)
bClonRef.MouseButton1Click:Connect(function()
    toggle("Modo local", "clon", bClonRef)
    if S.clon and S.real then
        S.real = false; pintar(bReal, false); bReal.Text = "MODO REAL (todos ven): OFF"
    end
end)

task.spawn(function()
    while gui.Parent do
        estado.Text = "drop: " .. (dropRem and "OK" or "NO") .. " · give: " .. (giveRem and "OK" or "NO")
        estado.TextColor3 = (dropRem and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(200, 90, 90))
        task.wait(1)
    end
end)

--------------------------------------------------------------- PESTAÑA VIDA
local secS, btnS = crearPestana("Vida")
secS("Supervivencia")
local bGod = btnS("Nunca morir: ON")
pintar(bGod, true)
bGod.MouseButton1Click:Connect(function() toggle("Nunca morir", "god", bGod) end)
local bCurar = btnS("Curarme ya (lleno)", 28)
bCurar.MouseButton1Click:Connect(function()
    curar(); task.wait(0.1); curar()
    local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    nota(h and ("Vida: " .. math.floor(h.Health) .. "/" .. math.floor(h.MaxHealth)) or "Sin personaje.")
end)
local bHambre = btnS("Hambre congelada: OFF")
bHambre.MouseButton1Click:Connect(function() toggle("Hambre congelada", "hambre", bHambre) end)
local bJump = btnS("Salto infinito: OFF")
bJump.MouseButton1Click:Connect(function() toggle("Salto infinito", "infJmp", bJump) end)

secS("Velocidad")
local bSpeed = btnS("Velocidad: 16")
bSpeed.MouseButton1Click:Connect(function()
    S.speed = (S.speed >= 800) and 16 or (S.speed < 60 and S.speed + 44 or S.speed * 2)
    if S.speed > 800 then S.speed = 800 end
    bSpeed.Text = "Velocidad: " .. S.speed
    local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if h then h.WalkSpeed = S.speed end
end)

UIS.JumpRequest:Connect(function()
    if not S.infJmp then return end
    local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

--------------------------------------------------------------- PESTAÑA SERVER
local secV, btnV = crearPestana("Server")
secV("Estado")
local bDiag = btnV("Diagnóstico remotes (F9)", 28)
bDiag.MouseButton1Click:Connect(function()
    print("===== [VS99] REMOTES =====")
    for _, o in ipairs(todosRemotes()) do print(o.ClassName, o.Name) end
    print("===== fin =====")
    nota("Lista impresa en la consola (F9).")
end)
local bDrop = btnV("Buscar remote de DROP", 28)
bDrop.MouseButton1Click:Connect(function() task.spawn(descubrirDrop) end)
local bGive = btnV("Buscar remote de GIVE", 28)
bGive.MouseButton1Click:Connect(function() task.spawn(descubrirGive) end)
local bPiso = btnV("Comprobar piso debajo de mí", 28)
bPiso.MouseButton1Click:Connect(function()
    local r = hrp(); if not r then return end
    local p, mat = sueloDebajo(r.Position)
    if p then nota("Piso a " .. math.floor(r.Position.Y - p.Y) .. " studs · " .. tostring(mat))
    else nota("NO hay piso debajo: aquí se pierden los items.") end
end)

secV("Pruebas")
local idxPrueba = 1
local bElegir = btnV("Ítem: " .. LLUVIA[1].t, 26)
bElegir.MouseButton1Click:Connect(function()
    idxPrueba = (idxPrueba % #LLUVIA) + 1
    bElegir.Text = "Ítem: " .. LLUVIA[idxPrueba].t
end)
local bProbar = btnV("Soltar 1 al piso y revisar agarre", 32)
bProbar.MouseButton1Click:Connect(function()
    local def = LLUVIA[idxPrueba]
    if not dropRem then nota("Primero busca el remote de DROP.") return end
    local r = hrp(); if not r then return end
    local piso = sueloDebajo(r.Position)
    if not piso then nota("No hay piso debajo.") return end
    if not (buscarInventario(def) or rellenar(def)) then nota("No tengo " .. def.t .. ".") return end
    local c = carpetaItems(); local previos = {}
    if c then for _, o in ipairs(c:GetChildren()) do previos[o] = true end end
    pcall(function() r.CFrame = CFrame.new(piso + Vector3.new(2, 3, 2)) end)
    task.wait(0.1)
    soltarUno(def)
    task.wait(0.6)
    pcall(function() r.CFrame = CFrame.new(piso + Vector3.new(0, 3, 0)) end)
    local nuevos = {}
    if c then for _, o in ipairs(c:GetChildren()) do if not previos[o] then table.insert(nuevos, o) end end end
    if #nuevos == 0 then nota("No apareció nada: remote incorrecto.") return end
    local o = nuevos[1]
    local prompts = 0
    for _, d in ipairs(o:GetDescendants()) do if d:IsA("ProximityPrompt") then prompts = prompts + 1 end end
    local attrs = {}
    pcall(function() for k, v in pairs(o:GetAttributes()) do table.insert(attrs, k .. "=" .. tostring(v)) end end)
    print("[VS99] soltado:", o.Name, "prompts:", prompts, "attrs:", table.concat(attrs, ", "))
    nota("Salió " .. o.Name .. " · prompts: " .. prompts .. (#attrs > 0 and (" · " .. table.concat(attrs, ", ")) or ""))
end)
local bRellenar = btnV("Rellenar inventario", 26)
bRellenar.MouseButton1Click:Connect(function()
    if not giveRem then nota("Primero busca el remote de GIVE.") return end
    local n = 0
    for _, def in ipairs(LLUVIA) do if rellenar(def) then n = n + 1 end end
    nota("Rellenados " .. n .. ".")
end)

--------------------------------------------------------------- PESTAÑA TP
local secT, btnT = crearPestana("TP")
local function ir(pos)
    local r = hrp(); if not r then return end
    r.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
end
local guardado
secT("Lugares")
local bFuego = btnT("Ir a la fogata")
bFuego.MouseButton1Click:Connect(function()
    local d = buscarDestino("fire")
    if d then ir(d.Position) else nota("No encontré fogata.") end
end)
local bSpawn = btnT("Ir al spawn")
bSpawn.MouseButton1Click:Connect(function()
    local sp = workspace:FindFirstChild("SpawnLocation")
    if sp and sp:IsA("BasePart") then ir(sp.Position) else nota("No encontré spawn.") end
end)
local bGuardar = btnT("Guardar posición")
bGuardar.MouseButton1Click:Connect(function()
    local r = hrp(); if r then guardado = r.Position; nota("Guardado.") end
end)
local bVolver = btnT("Volver a lo guardado")
bVolver.MouseButton1Click:Connect(function()
    if guardado then ir(guardado) else nota("Nada guardado.") end
end)

--------------------------------------------------------------- arranque
pestanas["Lluvia"].b.MouseButton1Click:Fire()
lp.Idled:Connect(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end)
task.spawn(function()
    task.wait(1.5)
    pcall(descubrirDrop)
    pcall(descubrirGive)
end)
nota("v11 cargado · tanda aparte, sin interrupciones.")
print("[VS99] v11 cargado")
