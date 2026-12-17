--=============================================================
--  VENICE SHOP · 99 NITF · v12 · Delta
--  Sin lluvia: cantidad exacta, en fila, ya en el suelo.
--  Escribes el numero (ej. 20), tocas CARNE y salen 20 carnes
--  organizadas en fila frente a ti. Nada automatico, nada
--  ilimitado: un toque = esa cantidad, una sola vez.
--=============================================================

if getgenv().VS99 then pcall(function() getgenv().VS99:Destroy() end) end

local Players = game:GetService("Players")
local RS      = game:GetService("ReplicatedStorage")
local UIS     = game:GetService("UserInputService")
local Run     = game:GetService("RunService")
local VU      = game:GetService("VirtualUser")
local lp      = Players.LocalPlayer

local S = { clon = false, real = true, god = true, hambre = false,
            infJmp = false, speed = 16, cantidad = 20 }
local MAX_CANTIDAD = 100   -- tope por toque, nunca ilimitado
local MAX_POR_FILA = 25    -- 20 = una fila; mas de 25 sigue en filas detras
local ESPACIADO    = 2.5   -- studs entre item e item
local DISTANCIA    = 6     -- studs frente a ti donde empieza la fila

local plantillas, puestos = {}, {}
local cacheDestino, cacheItems, cacheRemotes, cacheRemotesT = {}, nil, nil, 0
local generando = { activo = false, cancelar = false }
local conexiones = {}
local bReal, bClonRef, cajaCantidad, actualizarEstado
local botonesItems = {}

local function conectar(senal, fn)
    local c = senal:Connect(fn)
    table.insert(conexiones, c)
    return c
end

local function hrp()
    local c = lp.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 then return r end
end

--------------------------------------------------------------- VIDA (base)
local origMaxHealth
local function curar()
    local c = lp.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    pcall(function()
        if h.MaxHealth < 5000 then
            if not origMaxHealth then origMaxHealth = h.MaxHealth end
            h.MaxHealth = 5000
        end
        if h.Health < h.MaxHealth then h.Health = h.MaxHealth end
        h.BreakJointsOnDeath = false
    end)
end

local function restaurarVida()
    local c = lp.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    pcall(function()
        h:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
        if origMaxHealth and h.MaxHealth >= 5000 then
            if h.Health > origMaxHealth then h.Health = origMaxHealth end
            h.MaxHealth = origMaxHealth
        end
        h.BreakJointsOnDeath = true
    end)
end

--------------------------------------------------------------- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "VS99"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end
getgenv().VS99 = gui

-- Al cerrar, se desconecta TODO: nada sigue vivo ni se duplica
-- al volver a ejecutar el script.
conectar(gui.Destroying, function()
    generando.cancelar = true
    for _, c in ipairs(conexiones) do pcall(function() c:Disconnect() end) end
    conexiones = {}
    restaurarVida()
    local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if h and S.speed > 16 then pcall(function() h.WalkSpeed = 16 end) end
    if getgenv().VS99 == gui then getgenv().VS99 = nil end
end)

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
title.Active = true
title.Text = "VENICE SHOP v12"; title.Parent = main

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(24, 22); close.Position = UDim2.new(1, -32, 0, 3)
close.BackgroundColor3 = Color3.fromRGB(40, 40, 48); close.Text = "X"
close.TextColor3 = Color3.fromRGB(255, 255, 255); close.Font = Enum.Font.GothamBold
close.TextSize = 11; close.Parent = main
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)
conectar(close.MouseButton1Click, function() gui:Destroy() end)

local drag, start
conectar(title.InputBegan, function(i)
    if i.UserInputType == Enum.UserInputType.Touch
        or i.UserInputType == Enum.UserInputType.MouseButton1 then
        drag, start = true, i.Position
    end
end)
conectar(UIS.InputChanged, function(i)
    if drag and (i.UserInputType == Enum.UserInputType.Touch
        or i.UserInputType == Enum.UserInputType.MouseMovement) then
        local d = i.Position - start
        main.Position = UDim2.new(main.Position.X.Scale, main.Position.X.Offset + d.X,
            main.Position.Y.Scale, main.Position.Y.Offset + d.Y)
        start = i.Position
    end
end)
conectar(UIS.InputEnded, function(i)
    if i.UserInputType == Enum.UserInputType.Touch
        or i.UserInputType == Enum.UserInputType.MouseButton1 then
        drag = false
    end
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

-- Una sola nota reutilizable (antes cada aviso creaba una etiqueta
-- nueva y se apilaban unas encima de otras).
local notaLabel = Instance.new("TextLabel")
notaLabel.Size = UDim2.new(1, -16, 0, 24); notaLabel.Position = UDim2.new(0, 8, 1, -26)
notaLabel.BackgroundTransparency = 1; notaLabel.Font = Enum.Font.Gotham
notaLabel.TextSize = 10; notaLabel.TextWrapped = true
notaLabel.TextColor3 = Color3.fromRGB(165, 165, 175)
notaLabel.Visible = false; notaLabel.Parent = main
local notaToken = 0
local function nota(t)
    if not gui.Parent then return end
    notaToken = notaToken + 1
    local mi = notaToken
    notaLabel.Text = t
    notaLabel.Visible = true
    task.delay(4, function()
        if notaToken == mi and notaLabel.Parent then notaLabel.Visible = false end
    end)
end

local pestanas = {}
local activarPestana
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
    -- Fila con etiqueta y caja editable (para escribir la cantidad).
    local function caja(etiqueta, valor)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(0.55, -8, 0, 30); l.Position = UDim2.fromOffset(8, ty)
        l.BackgroundTransparency = 1; l.Font = Enum.Font.GothamMedium; l.TextSize = 11
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextColor3 = Color3.fromRGB(225, 225, 235); l.Text = etiqueta; l.Parent = f
        local box = Instance.new("TextBox")
        box.Size = UDim2.new(0.45, -14, 0, 30); box.Position = UDim2.new(0.55, 4, 0, ty)
        box.BackgroundColor3 = Color3.fromRGB(31, 31, 39)
        box.TextColor3 = Color3.fromRGB(255, 255, 255)
        box.Font = Enum.Font.GothamBold; box.TextSize = 14
        box.Text = valor; box.PlaceholderText = valor
        box.ClearTextOnFocus = false; box.Parent = f
        pcall(function() box.TextInputType = Enum.TextInputType.Number end)
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)
        local borde = Instance.new("UIStroke", box)
        borde.Color = Color3.fromRGB(60, 130, 255); borde.Thickness = 1
        ty = ty + 35
        return box
    end
    -- Fila de botones cortos (atajos de cantidad: 1, 5, 10, 20, 50).
    local function filaBotones(etiquetas, alTocar)
        local botones = {}
        local ancho = 1 / #etiquetas
        for i, et in ipairs(etiquetas) do
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(ancho, -10, 0, 26)
            b.Position = UDim2.new((i - 1) * ancho, 5, 0, ty)
            b.BackgroundColor3 = Color3.fromRGB(31, 31, 39); b.Text = et
            b.TextColor3 = Color3.fromRGB(225, 225, 235)
            b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.Parent = f
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
            conectar(b.MouseButton1Click, function() alTocar(et, i) end)
            botones[i] = b
        end
        ty = ty + 31
        return botones
    end
    conectar(tb.MouseButton1Click, function() activarPestana(nombre) end)
    pestanas[nombre] = { b = tb, f = f }
    return sec, btn, caja, filaBotones
end

activarPestana = function(nombre)
    for n, p in pairs(pestanas) do
        local activaTab = (n == nombre)
        p.f.Visible = activaTab
        p.b.BackgroundColor3 = activaTab and Color3.fromRGB(45, 95, 190)
            or Color3.fromRGB(30, 30, 38)
        p.b.TextColor3 = activaTab and Color3.fromRGB(255, 255, 255)
            or Color3.fromRGB(180, 180, 190)
    end
end

local function pintar(b, on)
    b.BackgroundColor3 = on and Color3.fromRGB(30, 105, 60) or Color3.fromRGB(31, 31, 39)
    b.TextColor3 = on and Color3.fromRGB(140, 255, 180) or Color3.fromRGB(225, 225, 235)
end
local function toggle(n, k, b)
    S[k] = not S[k]; pintar(b, S[k]); b.Text = n .. ": " .. (S[k] and "ON" or "OFF")
end

--------------------------------------------------------------- BASES
local function buscarDestino(claves)
    local claveCache = claves[1]
    if cacheDestino[claveCache] and cacheDestino[claveCache].Parent then
        return cacheDestino[claveCache]
    end
    local mapa = workspace:FindFirstChild("Map") or workspace
    local mejor, mejorPrioridad
    for _, o in ipairs(mapa:GetDescendants()) do
        if o:IsA("BasePart") then
            local n = o.Name:lower()
            for prioridad, clave in ipairs(claves) do
                if n:find(clave, 1, true) then
                    if not mejor or prioridad < mejorPrioridad then
                        mejor, mejorPrioridad = o, prioridad
                    end
                    break
                end
            end
        end
    end
    if mejor then cacheDestino[claveCache] = mejor end
    return mejor
end

local function carpetaItems()
    if cacheItems and cacheItems.Parent then return cacheItems end
    cacheItems = nil
    local exacta = workspace:FindFirstChild("Items")
    if exacta and exacta:IsA("Folder") then cacheItems = exacta; return exacta end
    for _, o in ipairs(workspace:GetChildren()) do
        if o:IsA("Folder") and o.Name:lower():find("item", 1, true) then
            cacheItems = o; return o
        end
    end
end

-- Suelo bajo un punto. referenciaY es tu altura: el rayo sale un poco
-- por encima de ti, no 90 studs arriba (antes pegaba en copas de arbol).
local function sueloDebajo(pos, referenciaY)
    local filtro = {}
    if lp.Character then table.insert(filtro, lp.Character) end
    local it = carpetaItems()
    if it then table.insert(filtro, it) end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = filtro
    params.IgnoreWater = false
    local origen = Vector3.new(pos.X, (referenciaY or pos.Y) + 30, pos.Z)
    local hit = workspace:Raycast(origen, Vector3.new(0, -180, 0), params)
    if hit then return hit.Position, hit.Material end
end

local ITEMS = {
    { k = "carne", t = "CARNE", p = { "Meat", "Morsel" } },
    { k = "zanahoria", t = "ZANAHORIA", p = { "Carrot" } },
    { k = "uvas", t = "UVAS", p = { "Grape" } },
    { k = "pastel", t = "PASTEL", p = { "Cake" } },
    { k = "bayas", t = "BAYAS", p = { "Berry" } },
    { k = "pescado", t = "PESCADO", p = { "Fish" } },
    { k = "madera", t = "MADERA", p = { "Log" } },
    { k = "carbon", t = "CARBÓN", p = { "Coal" } },
    { k = "combustible", t = "COMBUSTIBLE", p = { "Fuel", "Oil" } },
    { k = "vendas", t = "VENDAS", p = { "Bandage" } },
    { k = "botiquin", t = "BOTIQUÍN", p = { "MedKit", "Med Kit" } },
    { k = "municion", t = "MUNICIÓN", p = { "Ammo" } },
}

local function coincide(nombre, patrones)
    for _, pat in ipairs(patrones) do
        if nombre:lower():find(pat:lower(), 1, true) then return true end
    end
    return false
end

local function posicionModelo(o)
    if o:IsA("BasePart") then return o.Position end
    if o:IsA("Model") then
        local ok, pivote = pcall(function() return o:GetPivot() end)
        if ok and pivote then return pivote.Position end
    end
end

local function distXZ(a, b)
    return (Vector2.new(a.X, a.Z) - Vector2.new(b.X, b.Z)).Magnitude
end

-- Cuenta items reales cerca de un punto (sin contar mis clones locales).
local function contarCerca(pos, radio)
    local c = carpetaItems()
    if not c then return 0 end
    local n = 0
    for _, o in ipairs(c:GetChildren()) do
        if not o:GetAttribute("VS99") then
            local p = posicionModelo(o)
            if p and distXZ(p, pos) <= radio then n = n + 1 end
        end
    end
    return n
end

--------------------------------------------------------------- CANTIDAD
local function fijarCantidad(n, avisar)
    local numero = tonumber(n)
    if not numero then numero = S.cantidad end
    numero = math.floor(numero)
    if numero < 1 then numero = 1 end
    if numero > MAX_CANTIDAD then numero = MAX_CANTIDAD end
    S.cantidad = numero
    if cajaCantidad then cajaCantidad.Text = tostring(numero) end
    for _, entrada in pairs(botonesItems) do
        entrada.boton.Text = "PONER " .. numero .. " " .. entrada.titulo
    end
    if avisar then nota("Cantidad: " .. numero .. " por toque.") end
    return numero
end

--------------------------------------------------------------- FILA EN EL SUELO
-- Posiciones exactas: fila centrada frente a ti, cada punto ya con la
-- altura real del suelo debajo. Sin caida, sin azar.
local function posicionesFila(r, cantidad)
    local cf = r.CFrame
    local frente = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
    if frente.Magnitude < 0.01 then frente = Vector3.new(0, 0, -1) else frente = frente.Unit end
    local derecha = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
    if derecha.Magnitude < 0.01 then
        derecha = Vector3.new(-frente.Z, 0, frente.X)
    else
        derecha = derecha.Unit
    end
    local pisoBase = sueloDebajo(r.Position, r.Position.Y)
    local yBase = pisoBase and pisoBase.Y or (r.Position.Y - 3)
    local centro = r.Position + frente * DISTANCIA
    local posiciones = {}
    for i = 1, cantidad do
        local fila = math.floor((i - 1) / MAX_POR_FILA)
        local enEstaFila = math.min(MAX_POR_FILA, cantidad - fila * MAX_POR_FILA)
        local indice = (i - 1) % MAX_POR_FILA + 1
        local centroFila = centro + frente * (fila * ESPACIADO)
        local p = centroFila + derecha * ((indice - (enEstaFila + 1) / 2) * ESPACIADO)
        local piso = sueloDebajo(p, r.Position.Y)
        posiciones[i] = Vector3.new(p.X, piso and piso.Y or yBase, p.Z)
    end
    return posiciones, frente
end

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
    for _, raiz in ipairs({ lp:FindFirstChild("Inventory"),
        lp:FindFirstChild("Backpack"), lp.Character }) do
        if raiz then
            for _, o in ipairs(raiz:GetChildren()) do
                if (o:IsA("Tool") or o:IsA("Model")) and coincide(o.Name, def.p) then
                    return o
                end
            end
        end
    end
end

local dropRem, dropModo, giveRem
local buscadoDrop, buscadoGive = false, false
local MODOS = { "inst", "nombre", "inst1", "ingles" }

local function argsDe(modo, inst, def)
    if modo == "inst" then return { inst }
    elseif modo == "nombre" then return { inst.Name }
    elseif modo == "inst1" then return { inst, 1 }
    elseif modo == "ingles" then return { def.p[1] } end
end

local function dispararRem(rem, args)
    pcall(function()
        if rem:IsA("RemoteFunction") then rem:InvokeServer(table.unpack(args))
        else rem:FireServer(table.unpack(args)) end
    end)
end

-- Prueba remotes de soltar con UN item concreto. Ojo: si acierta,
-- ese item de prueba queda soltado donde estas parado, por eso al
-- poner en fila se le llama ya parado en el primer puesto de la fila
-- y esa prueba cuenta como el primero, no como uno extra tirado.
local function descubrirDrop(def)
    buscadoDrop = true
    local r = hrp()
    local inst = def and buscarInventario(def)
    if not r or not inst then
        if actualizarEstado then actualizarEstado() end
        return false
    end
    local rems = filtrarRemotes({ "drop", "soltar", "tirar", "place", "colocar", "discard" }, 12)
    if #rems == 0 then rems = filtrarRemotes({ "item" }, 12) end
    for _, rem in ipairs(rems) do
        for _, modo in ipairs(MODOS) do
            if generando.cancelar or not gui.Parent then return false end
            local antes = contarCerca(r.Position, 10)
            dispararRem(rem, argsDe(modo, inst, def))
            task.wait(0.15)
            if contarCerca(r.Position, 10) > antes then
                dropRem, dropModo = rem, modo
                nota("DROP OK: " .. rem.Name .. " (" .. modo .. ")")
                if actualizarEstado then actualizarEstado() end
                return true
            end
            -- el item pudo consumirse en un intento fallido: rebuscar
            inst = buscarInventario(def)
            if not inst then
                if actualizarEstado then actualizarEstado() end
                return false
            end
        end
    end
    if actualizarEstado then actualizarEstado() end
    return false
end

local function descubrirGive(def)
    buscadoGive = true
    if not def or buscarInventario(def) then
        if actualizarEstado then actualizarEstado() end
        return giveRem ~= nil
    end
    local rems = filtrarRemotes({ "give", "add", "obtener", "receive",
        "grant", "craft", "recoger", "pickup" }, 12)
    for _, rem in ipairs(rems) do
        for _, args in ipairs({ { def.p[1] }, { def.k }, { def.t } }) do
            if generando.cancelar or not gui.Parent then return false end
            dispararRem(rem, args)
            task.wait(0.15)
            if buscarInventario(def) then
                giveRem = rem
                nota("GIVE OK: " .. rem.Name)
                if actualizarEstado then actualizarEstado() end
                return true
            end
        end
    end
    if actualizarEstado then actualizarEstado() end
    return false
end

local function rellenar(def)
    if buscarInventario(def) then return true end
    if not giveRem then descubrirGive(def) end
    if buscarInventario(def) then return true end
    if not giveRem then return false end
    for _, args in ipairs({ { def.p[1] }, { def.k }, { def.t } }) do
        dispararRem(giveRem, args)
        task.wait(0.15)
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

--------------------------------------------------------------- PONER EN FILA
local function buscarPlantilla(def, raiz)
    if plantillas[def.k] and plantillas[def.k].Parent
        and not plantillas[def.k]:GetAttribute("VS99") then
        return plantillas[def.k]
    end
    plantillas[def.k] = nil
    for _, o in ipairs(raiz:GetChildren()) do
        if o:IsA("Model") and coincide(o.Name, def.p) and not o:GetAttribute("VS99") then
            plantillas[def.k] = o
            return o
        end
    end
end

local function limpiarPuestos()
    while #puestos > 300 do
        local v = table.remove(puestos, 1)
        pcall(function() if v then v:Destroy() end end)
    end
end

-- Modo local: clona exactamente la cantidad pedida, ya puesta en el
-- suelo en fila. No mueve items reales del mapa (antes los robaba
-- de donde estuvieran y los dejaba caer al azar).
local function ponerLocal(def, cantidad)
    local r = hrp()
    if not r then return 0, "Sin personaje." end
    local itens = carpetaItems()
    local tpl = buscarPlantilla(def, itens or workspace)
    if not tpl and itens then tpl = buscarPlantilla(def, workspace) end
    if not tpl then
        return 0, "No hay " .. def.t .. " en el mapa para copiar en modo local. "
            .. "Acércate a uno que esté en el suelo y reintenta."
    end
    local posiciones, frente = posicionesFila(r, cantidad)
    local pivoteTpl = tpl:GetPivot()
    local okCaja, cajaCf, cajaSize = pcall(function() return tpl:GetBoundingBox() end)
    if not okCaja then cajaCf, cajaSize = pivoteTpl, Vector3.new(1, 1, 1) end
    local offset = pivoteTpl.Position - cajaCf.Position
    local look = Vector3.new(pivoteTpl.LookVector.X, 0, pivoteTpl.LookVector.Z)
    if look.Magnitude < 0.01 then look = frente else look = look.Unit end
    local count = 0
    for i, pos in ipairs(posiciones) do
        if generando.cancelar or not gui.Parent then break end
        local ok = pcall(function()
            local c = tpl:Clone()
            c:SetAttribute("VS99", true)
            for _, d in ipairs(c:GetDescendants()) do
                if d:IsA("BasePart") then
                    d.Anchored = true
                    d.CanCollide = false
                elseif d:IsA("ProximityPrompt") then
                    d.Enabled = false
                end
            end
            local destino = Vector3.new(pos.X + offset.X,
                pos.Y + cajaSize.Y / 2 + offset.Y + 0.05, pos.Z + offset.Z)
            c:PivotTo(CFrame.lookAt(destino, destino + look))
            c.Parent = itens or workspace
            table.insert(puestos, c)
        end)
        if ok then count = count + 1 end
        if i % 10 == 0 then task.wait() end
    end
    limpiarPuestos()
    if count < cantidad and generando.cancelar then return count, "Cancelado." end
    return count
end

-- Modo real: suelta exactamente la cantidad pedida, puesto por
-- puesto de la fila, y te devuelve a donde estabas. Si el servidor
-- deja de confirmar, para y dice cuantos salieron de verdad.
local function ponerReal(def, cantidad)
    local r = hrp()
    if not r then return 0, "Sin personaje." end
    if not buscarInventario(def) and not rellenar(def) then
        return 0, "No tienes " .. def.t .. " y no pude rellenar el inventario."
    end
    local baseCF = r.CFrame
    local posiciones, frente = posicionesFila(r, cantidad)
    local count, inicio, motivo = 0, 1, nil

    local function volver()
        local rr = hrp()
        if rr then
            pcall(function()
                rr.CFrame = baseCF
                rr.AssemblyLinearVelocity = Vector3.zero
                rr.AssemblyAngularVelocity = Vector3.zero
            end)
        end
    end
    local function irAPuesto(pos)
        local rr = hrp()
        if not rr then return false end
        local destino = pos + Vector3.new(0, 3.2, 0)
        pcall(function()
            rr.CFrame = CFrame.lookAt(destino, destino + frente)
            rr.AssemblyLinearVelocity = Vector3.zero
            rr.AssemblyAngularVelocity = Vector3.zero
        end)
        return true
    end

    if not dropRem then
        -- La prueba del remote se hace ya en el primer puesto:
        -- si acierta, ese item ES el primero de la fila.
        if not irAPuesto(posiciones[1]) then return 0, "Sin personaje." end
        task.wait(0.12)
        if not descubrirDrop(def) then
            volver()
            return 0, "No encontré el remote de soltar. Prueba el modo local."
        end
        count, inicio = 1, 2
    end

    for i = inicio, cantidad do
        if generando.cancelar then motivo = "Cancelado."; break end
        if not gui.Parent then motivo = "Panel cerrado."; break end
        if not buscarInventario(def) and not rellenar(def) then
            motivo = "Se acabó " .. def.t .. " en el inventario."
            break
        end
        local pos = posiciones[i]
        local hayCarpeta = carpetaItems() ~= nil
        local antes = hayCarpeta and contarCerca(pos, 8) or nil
        if not irAPuesto(pos) then motivo = "Sin personaje."; break end
        task.wait(0.12)
        if not soltarUno(def) then
            motivo = "No pude soltar " .. def.t .. "."
            break
        end
        if antes ~= nil then
            local verificado = false
            for _ = 1, 10 do
                task.wait(0.05)
                if contarCerca(pos, 8) > antes then verificado = true; break end
            end
            if not verificado then
                motivo = "El servidor no confirmó la puesta."
                break
            end
        else
            task.wait(0.15)
        end
        count = count + 1
    end
    volver()
    return count, motivo
end

local function ponerItems(def)
    if generando.activo then
        nota("Ya estoy poniendo ítems. Espera o toca CANCELAR.")
        return
    end
    local cantidad = S.cantidad
    generando.activo = true
    generando.cancelar = false
    nota("Poniendo " .. cantidad .. " " .. def.t .. " en fila...")
    task.spawn(function()
        local ok, count, motivo = pcall(function()
            if S.real then return ponerReal(def, cantidad) end
            return ponerLocal(def, cantidad)
        end)
        generando.activo = false
        if not ok then
            print("[VS99] error poniendo " .. def.t .. ":", count)
            nota("Error poniendo " .. def.t .. ". Mira la consola (F9).")
            return
        end
        count = count or 0
        if count >= cantidad then
            nota("Listo: " .. count .. " " .. def.t .. " en fila en el suelo."
                .. (S.real and "" or " (solo tú los ves)"))
        elseif count > 0 then
            local resto = cantidad - count
            local extra = ""
            if not generando.cancelar then
                fijarCantidad(resto, false)
                extra = " Dejé la cantidad en " .. resto .. " para completar."
            end
            nota("Puse " .. count .. " de " .. cantidad .. " " .. def.t .. ". "
                .. (motivo or "") .. extra)
        else
            nota(motivo or ("No salió ningún " .. def.t .. "."))
        end
    end)
end

--------------------------------------------------------------- VIDA (bucles)
conectar(Run.Heartbeat, function()
    if S.god then curar() end
end)

conectar(lp.CharacterAdded, function(ch)
    task.wait(0.4)
    if not gui.Parent then return end
    local h = ch:FindFirstChildOfClass("Humanoid")
    if h and S.god then
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
        curar()
    end
end)

if lp.Character and S.god then
    local h = lp.Character:FindFirstChildOfClass("Humanoid")
    if h then
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
        curar()
    end
end

task.spawn(function()
    while gui.Parent do
        if S.hambre then
            pcall(function()
                for _, o in ipairs(lp:GetDescendants()) do
                    if o:IsA("NumberValue") or o:IsA("IntValue") then
                        local n = o.Name:lower()
                        if n:find("hunger", 1, true) or n:find("hambre", 1, true)
                            or n:find("food", 1, true) then
                            o.Value = 100
                        end
                    end
                end
            end)
        end
        task.wait(0.5)
    end
end)

task.spawn(function()
    while gui.Parent do
        local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if h and S.speed > 16 then h.WalkSpeed = S.speed end
        task.wait(0.25)
    end
end)

--------------------------------------------------------------- PESTANA ITEMS
local secL, btnL, cajaL, filaL = crearPestana("Items")
local estado = secL("drop: sin buscar · give: sin buscar")
actualizarEstado = function()
    estado.Text = "DROP: " .. (dropRem and "OK" or (buscadoDrop and "NO" or "sin buscar"))
        .. " · GIVE: " .. (giveRem and "OK" or (buscadoGive and "NO" or "sin buscar"))
    estado.TextColor3 = dropRem and Color3.fromRGB(80, 200, 120)
        or Color3.fromRGB(200, 90, 90)
end

local function pintarModos()
    pintar(bReal, S.real)
    bReal.Text = "MODO REAL (todos ven): " .. (S.real and "ON" or "OFF")
    pintar(bClonRef, S.clon)
    bClonRef.Text = "Modo local (solo tú): " .. (S.clon and "ON" or "OFF")
end

bReal = btnL("MODO REAL (todos ven): ON", 34)
bClonRef = btnL("Modo local (solo tú): OFF", 26)
pintarModos()
conectar(bReal.MouseButton1Click, function()
    S.real = true; S.clon = false; pintarModos()
end)
conectar(bClonRef.MouseButton1Click, function()
    S.clon = true; S.real = false; pintarModos()
end)

secL("Cantidad exacta por toque")
cajaCantidad = cajaL("Cantidad", tostring(S.cantidad))
conectar(cajaCantidad.FocusLost, function() fijarCantidad(cajaCantidad.Text, true) end)
filaL({ "1", "5", "10", "20", "50" }, function(et) fijarCantidad(et, true) end)

secL("Toca y salen en fila frente a ti")
for _, def in ipairs(ITEMS) do
    local b = btnL("PONER " .. S.cantidad .. " " .. def.t)
    botonesItems[def.k] = { boton = b, titulo = def.t }
    conectar(b.MouseButton1Click, function() ponerItems(def) end)
end

local bCancelar = btnL("CANCELAR lo que estoy poniendo", 28)
conectar(bCancelar.MouseButton1Click, function()
    if generando.activo then
        generando.cancelar = true
        nota("Cancelando...")
    else
        nota("No estoy poniendo nada.")
    end
end)
local bBorrar = btnL("Borrar los que puse en local", 28)
conectar(bBorrar.MouseButton1Click, function()
    local n = 0
    for _, o in ipairs(puestos) do
        pcall(function() o:Destroy() end)
        n = n + 1
    end
    puestos = {}
    nota(n > 0 and ("Borrados " .. n .. " locales.")
        or "No hay ítems locales puestos. Los reales se recogen a mano.")
end)

--------------------------------------------------------------- PESTANA VIDA
local secS, btnS = crearPestana("Vida")
secS("Supervivencia")
local bGod = btnS("Nunca morir: ON")
pintar(bGod, true)
conectar(bGod.MouseButton1Click, function()
    toggle("Nunca morir", "god", bGod)
    if S.god then
        local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if h then
            pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
        end
        curar()
    else
        restaurarVida()
    end
end)
local bCurar = btnS("Curarme ya (lleno)", 28)
conectar(bCurar.MouseButton1Click, function()
    curar(); task.wait(0.1); curar()
    local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    nota(h and ("Vida: " .. math.floor(h.Health) .. "/" .. math.floor(h.MaxHealth))
        or "Sin personaje.")
end)
local bHambre = btnS("Hambre congelada: OFF")
conectar(bHambre.MouseButton1Click, function()
    toggle("Hambre congelada", "hambre", bHambre)
end)
local bJump = btnS("Salto infinito: OFF")
conectar(bJump.MouseButton1Click, function() toggle("Salto infinito", "infJmp", bJump) end)

secS("Velocidad")
local bSpeed = btnS("Velocidad: 16")
conectar(bSpeed.MouseButton1Click, function()
    S.speed = (S.speed >= 800) and 16 or (S.speed < 60 and S.speed + 44 or S.speed * 2)
    if S.speed > 800 then S.speed = 800 end
    bSpeed.Text = "Velocidad: " .. S.speed
    local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if h then h.WalkSpeed = S.speed end
end)

conectar(UIS.JumpRequest, function()
    if not S.infJmp then return end
    local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

--------------------------------------------------------------- PESTANA SERVER
local secV, btnV = crearPestana("Server")
secV("Estado")
local bDiag = btnV("Diagnóstico remotes (F9)", 28)
conectar(bDiag.MouseButton1Click, function()
    print("===== [VS99] REMOTES =====")
    for _, o in ipairs(todosRemotes()) do print(o.ClassName, o.Name) end
    print("===== fin =====")
    nota("Lista impresa en la consola (F9).")
end)
local bDrop = btnV("Buscar remote de DROP (suelta 1)", 28)
conectar(bDrop.MouseButton1Click, function()
    if generando.activo then nota("Espera a que termine lo que estoy poniendo.") return end
    local def
    for _, d in ipairs(ITEMS) do
        if buscarInventario(d) then def = d; break end
    end
    if not def then
        nota("Ten un ítem en el inventario para probar el drop.")
        return
    end
    nota("Probando drop con " .. def.t .. " (suelta 1 aquí)...")
    task.spawn(function()
        local ok = descubrirDrop(def)
        nota(ok and "DROP encontrado." or "No encontré el remote de drop.")
    end)
end)
local idxPrueba = 1
local bGive = btnV("Buscar remote de GIVE", 28)
conectar(bGive.MouseButton1Click, function()
    local def = ITEMS[idxPrueba]
    if buscarInventario(def) then
        nota("Ya tienes " .. def.t .. ". Elige abajo un ítem que no tengas.")
        return
    end
    nota("Probando give de " .. def.t .. "...")
    task.spawn(function()
        local ok = descubrirGive(def)
        nota(ok and "GIVE encontrado." or "No encontré el remote de give.")
    end)
end)
local bPiso = btnV("Comprobar piso debajo de mí", 28)
conectar(bPiso.MouseButton1Click, function()
    local r = hrp(); if not r then return end
    local p, mat = sueloDebajo(r.Position, r.Position.Y)
    if p then
        nota("Piso a " .. math.floor(r.Position.Y - p.Y) .. " studs · " .. tostring(mat))
    else
        nota("NO hay piso debajo: aquí se pierden los items.")
    end
end)

secV("Pruebas")
local bElegir = btnV("Ítem: " .. ITEMS[1].t, 26)
conectar(bElegir.MouseButton1Click, function()
    idxPrueba = (idxPrueba % #ITEMS) + 1
    bElegir.Text = "Ítem: " .. ITEMS[idxPrueba].t
end)
local bProbar = btnV("Soltar 1 aquí y revisar agarre", 32)
conectar(bProbar.MouseButton1Click, function()
    local def = ITEMS[idxPrueba]
    if not dropRem then nota("Primero busca el remote de DROP.") return end
    if not hrp() then return end
    if not (buscarInventario(def) or rellenar(def)) then
        nota("No tengo " .. def.t .. ".")
        return
    end
    local c = carpetaItems()
    local previos = {}
    if c then for _, o in ipairs(c:GetChildren()) do previos[o] = true end end
    soltarUno(def)
    task.wait(0.6)
    local nuevos = {}
    if c then
        for _, o in ipairs(c:GetChildren()) do
            if not previos[o] then table.insert(nuevos, o) end
        end
    end
    if #nuevos == 0 then nota("No apareció nada: remote incorrecto.") return end
    local o = nuevos[1]
    local prompts = 0
    for _, d in ipairs(o:GetDescendants()) do
        if d:IsA("ProximityPrompt") then prompts = prompts + 1 end
    end
    local attrs = {}
    pcall(function()
        for k, v in pairs(o:GetAttributes()) do
            table.insert(attrs, k .. "=" .. tostring(v))
        end
    end)
    print("[VS99] soltado:", o.Name, "prompts:", prompts,
        "attrs:", table.concat(attrs, ", "))
    nota("Salió " .. o.Name .. " · prompts: " .. prompts
        .. (#attrs > 0 and (" · " .. table.concat(attrs, ", ")) or ""))
end)
local bRellenar = btnV("Rellenar ítem elegido", 26)
conectar(bRellenar.MouseButton1Click, function()
    local def = ITEMS[idxPrueba]
    task.spawn(function()
        nota(rellenar(def) and ("Tienes " .. def.t .. ".")
            or ("No pude rellenar " .. def.t .. "."))
    end)
end)

--------------------------------------------------------------- PESTANA TP
local secT, btnT = crearPestana("TP")
local function ir(pos)
    local r = hrp(); if not r then return end
    local destino = pos + Vector3.new(0, 4, 0)
    local look = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
    if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) else look = look.Unit end
    r.CFrame = CFrame.lookAt(destino, destino + look)
    r.AssemblyLinearVelocity = Vector3.zero
end
local guardado
secT("Lugares")
local bFuego = btnT("Ir a la fogata")
conectar(bFuego.MouseButton1Click, function()
    local d = buscarDestino({ "campfire", "fireplace", "fogata", "fire" })
    if d then ir(d.Position) else nota("No encontré fogata.") end
end)
local bSpawn = btnT("Ir al spawn")
conectar(bSpawn.MouseButton1Click, function()
    local sp = workspace:FindFirstChildOfClass("SpawnLocation")
    if not sp then
        for _, o in ipairs(workspace:GetDescendants()) do
            if o:IsA("SpawnLocation") then sp = o; break end
        end
    end
    if sp then ir(sp.Position) else nota("No encontre spawn.") end
end)
local bGuardar = btnT("Guardar posición")
conectar(bGuardar.MouseButton1Click, function()
    local r = hrp()
    if r then guardado = r.Position; nota("Guardado.") end
end)
local bVolver = btnT("Volver a lo guardado")
conectar(bVolver.MouseButton1Click, function()
    if guardado then ir(guardado) else nota("Nada guardado.") end
end)

--------------------------------------------------------------- arranque
-- Antes esto era MouseButton1Click:Fire(), que en Roblox da error y
-- mataba el script justo aqui: ninguna pestana se veia.
activarPestana("Items")
actualizarEstado()
conectar(lp.Idled, function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end)
-- Ya no se buscan remotes solos al cargar (soltaba items de prueba
-- sin pedirlo): se buscan la primera vez que pones algo en modo real.
nota("v12 · escribe la cantidad y toca el ítem. Sin lluvia.")
print("[VS99] v12 cargado")
