--=============================================================
--  VENICE SHOP · 99 NITF · v23 · Delta
--  Sin lluvia y sin clones falsos: trae items REALES del mapa
--  (workspace.Items) con los remotes de arrastre del juego y los
--  pone en fila frente a ti, ya en el suelo. Como son reales,
--  se pueden comer y guardar en la tienda (saco) normal.
--  Escribes el numero (ej. 20), tocas CARNE y llegan 20 carnes.
--  Sin limite de cantidad y rapido: arrastra todo seguido y
--  comprueba al final, reintentando solo lo que haya fallado.
--  Revive a todos los del servidor si mueren: venda en mano,
--  junto al cuerpo, interaccion de revivir, y de vuelta a tu sitio.
--  Si pides 200, salen 200 SIN teletransportarte: abre los cofres
--  cargados, tala y replanta en tu fogata, caza animales y genera
--  lo que falte hasta completar tu cantidad exacta.
--  Si los cultistas atacan la fogata, genera armas (pistola y
--  armas alienigenas) y defiende solo.
--=============================================================

if getgenv().VS99 then pcall(function() getgenv().VS99:Destroy() end) end

local Players = game:GetService("Players")
local RS      = game:GetService("ReplicatedStorage")
local UIS     = game:GetService("UserInputService")
local Run     = game:GetService("RunService")
local VU      = game:GetService("VirtualUser")
local lp      = Players.LocalPlayer

local S = { god = true, hambre = false, infJmp = false,
            speed = 16, cantidad = 20, revivir = true, defensa = true }
local MAX_POR_FILA = 25    -- 20 = una fila; mas de 25 sigue en filas detras
local ESPACIADO    = 2.5   -- studs entre item e item
local DISTANCIA    = 6     -- studs frente a ti donde empieza la fila

-- Fila actual: que item, cuantos en total y que item ocupa cada puesto.
-- Si comes o guardas algunos y tocas otra vez, completa solo los que faltan.
local fila = { clave = nil, objetivo = 0, items = {} }
local cacheDestino, cacheItems, cacheRemotes, cacheRemotesT = {}, nil, nil, 0
local generando = { activo = false, cancelar = false }
local function tomarTurno()
    if generando.activo then
        generando.cancelar = true
        local espera = 0
        while generando.activo and espera < 2 do
            task.wait(0.05)
            espera = espera + 0.05
        end
        generando.activo = false
    end
    generando.activo = true
    generando.cancelar = false
end
local conexiones = {}
local cajaCantidad, actualizarEstado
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
title.Text = "VENICE SHOP v23"; title.Parent = main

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
area.Size = UDim2.new(1, -10, 1, -112); area.Position = UDim2.fromOffset(5, 54)
area.BackgroundTransparency = 1; area.ClipsDescendants = true; area.Parent = main

-- Una sola nota reutilizable (antes cada aviso creaba una etiqueta
-- nueva y se apilaban unas encima de otras).
local notaLabel = Instance.new("TextLabel")
notaLabel.Size = UDim2.new(1, -16, 0, 52); notaLabel.Position = UDim2.new(0, 8, 1, -54)
notaLabel.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
notaLabel.BackgroundTransparency = 0.15; notaLabel.Font = Enum.Font.Gotham
notaLabel.TextSize = 11; notaLabel.TextWrapped = true
notaLabel.TextYAlignment = Enum.TextYAlignment.Center
notaLabel.TextColor3 = Color3.fromRGB(165, 165, 175)
notaLabel.Visible = false; notaLabel.Parent = main
local notaToken = 0
local function nota(t)
    if not gui.Parent then return end
    notaToken = notaToken + 1
    local mi = notaToken
    notaLabel.Text = t
    notaLabel.Visible = true
    task.delay(7, function()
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
    local function barrer(raiz)
    for _, o in ipairs(raiz:GetDescendants()) do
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
    end
    barrer(mapa)
    if not mejor and mapa ~= workspace then barrer(workspace) end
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
    { k = "carne", t = "CARNE", comestible = true,
      p = { "Morsel", "Steak", "Ribs", "Meat" } },
    { k = "zanahoria", t = "ZANAHORIA", comestible = true, p = { "Carrot" } },
    { k = "uvas", t = "UVAS", comestible = true, p = { "Grape" } },
    { k = "pastel", t = "PASTEL", comestible = true, p = { "Cake" } },
    { k = "bayas", t = "BAYAS", comestible = true, p = { "Berry", "Berries" } },
    { k = "pescado", t = "PESCADO", comestible = true, p = { "Fish" } },
    { k = "madera", t = "MADERA", p = { "Log" } },
    { k = "carbon", t = "CARBÓN", p = { "Coal" } },
    { k = "combustible", t = "COMBUSTIBLE",
      p = { "Fuel Canister", "Oil Barrel", "Biofuel", "Fuel", "Oil" } },
    { k = "vendas", t = "VENDAS", p = { "Bandage" } },
    { k = "botiquin", t = "BOTIQUÍN", p = { "MedKit", "Med Kit" } },
    { k = "municion", t = "MUNICIÓN", p = { "Ammo" } },
    { k = "hierro", t = "HIERRO (MOLINO)",
      p = { "Sheet Metal", "Bolt", "Broken Fan", "Old Radio",
            "Broken Microwave", "Tyre", "Tire", "UFO Scrap", "UFO Junk",
            "Metal Chair", "Old Engine", "Washing Machine", "Scrap" } },
    { k = "brotes", t = "BROTES", p = { "Sapling" } },
    { k = "pistola", t = "PISTOLA", p = { "Revolver" } },
    { k = "rifle", t = "RIFLE", p = { "Rifle" } },
    { k = "escopeta", t = "ESCOPETA", p = { "Tactical Shotgun", "Shotgun" } },
    { k = "alienigena", t = "ARMA ALIENÍGENA", p = { "Ray Gun", "Raygun" } },
    { k = "canon", t = "CAÑÓN LÁSER", p = { "Laser Cannon" } },
    { k = "espada", t = "ESPADA LÁSER", p = { "Laser Sword" } },

}

local function coincide(nombre, patrones)
    if not nombre then return false end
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

-- Items REALES de ese tipo que hay ahora en el mapa, los mas cercanos
-- primero. En comida, lo cocinado va antes que lo crudo (listo para comer).
-- Nunca devuelve clones de la v12 (atributo VS99): esos no se podian
-- ni comer ni guardar, y se borran al cargar esta version.
local function candidatos(def, excluir)
    local c = carpetaItems()
    local r = hrp()
    local out = {}
    if not c then return out end
    for _, o in ipairs(c:GetChildren()) do
        if (o:IsA("Model") or o:IsA("BasePart"))
            and coincide(o.Name, def.p)
            and not o:GetAttribute("VS99")
            and not (excluir and excluir[o]) then
            local pos = posicionModelo(o)
            if pos then
                local cocinado = def.comestible
                    and o.Name:lower():find("cooked", 1, true) ~= nil
                table.insert(out, {
                    item = o,
                    prioridad = cocinado and 0 or 1,
                    distancia = r and distXZ(pos, r.Position) or 0,
                })
            end
        end
    end
    table.sort(out, function(a, b)
        if a.prioridad ~= b.prioridad then return a.prioridad < b.prioridad end
        return a.distancia < b.distancia
    end)
    local items = {}
    for _, e in ipairs(out) do table.insert(items, e.item) end
    return items
end

local function contarEnMapa(def)
    return #candidatos(def, nil)
end

--------------------------------------------------------------- CANTIDAD
local function fijarCantidad(n, avisar)
    local numero = tonumber(n)
    if not numero then numero = S.cantidad end
    numero = math.floor(numero)
    if numero < 1 then numero = 1 end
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
-- altura real del suelo debajo. Sin caida, sin azar. Solo se calculan
-- los puestos que se van a llenar ahora.
local function baseFila(r)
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
    return {
        frente = frente,
        derecha = derecha,
        centro = r.Position + frente * DISTANCIA,
        yBase = pisoBase and pisoBase.Y or (r.Position.Y - 3),
        yRef = r.Position.Y,
    }
end

local function posicionPuesto(base, cantidad, puesto)
    local filaNum = math.floor((puesto - 1) / MAX_POR_FILA)
    local enEstaFila = math.min(MAX_POR_FILA, cantidad - filaNum * MAX_POR_FILA)
    local indice = (puesto - 1) % MAX_POR_FILA + 1
    local centroFila = base.centro + base.frente * (filaNum * ESPACIADO)
    local p = centroFila + base.derecha * ((indice - (enEstaFila + 1) / 2) * ESPACIADO)
    local piso = sueloDebajo(p, base.yRef)
    return Vector3.new(p.X, piso and piso.Y or base.yBase, p.Z)
end

local function posicionesFila(r, cantidad)
    local base = baseFila(r)
    local posiciones = {}
    for i = 1, cantidad do
        posiciones[i] = posicionPuesto(base, cantidad, i)
    end
    return posiciones, base.frente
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

-- Los remotes con los que el propio juego arrastra items por el suelo.
-- Al pedir el arrastre, el servidor te da el control fisico del item;
-- lo mueves a su puesto y sueltas. El item sigue siendo del servidor,
-- con su prompt vivo: comer y guardar en la tienda funcionan normal.
local dragInicio, dragFin
local function remotesArrastre()
    if dragInicio and dragFin then return dragInicio, dragFin end
    local carpeta = RS:FindFirstChild("RemoteEvents")
    if carpeta then
        dragInicio = carpeta:FindFirstChild("RequestStartDraggingItem")
        dragFin = carpeta:FindFirstChild("StopDraggingItem")
    end
    if not (dragInicio and dragFin) then
        for _, o in ipairs(todosRemotes()) do
            if o.Name == "RequestStartDraggingItem" then dragInicio = o end
            if o.Name == "StopDraggingItem" then dragFin = o end
        end
    end
    return dragInicio, dragFin
end

local function refItem(item)
    if typeof(cloneref) == "function" then
        local ok, ref = pcall(cloneref, item)
        if ok and ref then return ref end
    end
    return item
end

-- Borra los clones falsos que dejo la v12 en esta misma sesion:
-- eran decoracion anclada, sin prompt, imposibles de comer o guardar.
local function limpiarClonesViejos()
    local n = 0
    local function barrer(raiz)
        if not raiz then return end
        for _, o in ipairs(raiz:GetChildren()) do
            if (o:IsA("Model") or o:IsA("BasePart")) and o:GetAttribute("VS99") then
                pcall(function() o:Destroy() end)
                n = n + 1
            end
        end
    end
    barrer(carpetaItems())
    barrer(workspace)
    return n
end

-- Mueve un item real a su puesto, sin esperas: eso es lo que lo hace
-- rapido. Las medidas de cada tipo de item se guardan para no
-- recalcularlas en cada uno.
local medidas = {}
local function moverItem(item, pos, frente)
    return pcall(function()
        if item:IsA("BasePart") then
            local destino = pos + Vector3.new(0, item.Size.Y / 2 + 0.05, 0)
            local look = Vector3.new(item.CFrame.LookVector.X, 0,
                item.CFrame.LookVector.Z)
            if look.Magnitude < 0.01 then look = frente else look = look.Unit end
            item.CFrame = CFrame.lookAt(destino, destino + look)
            item.AssemblyLinearVelocity = Vector3.zero
            item.AssemblyAngularVelocity = Vector3.zero
        else
            local pivote = item:GetPivot()
            local m = medidas[item.Name]
            if not m then
                local okCaja, cajaCf, cajaSize = pcall(function()
                    return item:GetBoundingBox()
                end)
                if not okCaja then cajaCf, cajaSize = pivote, Vector3.new(1, 1, 1) end
                m = {
                    offset = pivote.Position - cajaCf.Position,
                    alto = cajaSize.Y / 2,
                }
                medidas[item.Name] = m
            end
            local look = Vector3.new(pivote.LookVector.X, 0, pivote.LookVector.Z)
            if look.Magnitude < 0.01 then look = frente else look = look.Unit end
            local destino = Vector3.new(pos.X + m.offset.X,
                pos.Y + m.alto + m.offset.Y + 0.05, pos.Z + m.offset.Z)
            item:PivotTo(CFrame.lookAt(destino, destino + look))
            local parte = item.PrimaryPart
            if parte then
                parte.AssemblyLinearVelocity = Vector3.zero
                parte.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end)
end

local function llego(item, pos)
    if not item or not item.Parent then return false end
    local donde = posicionModelo(item)
    return donde ~= nil and distXZ(donde, pos) <= 4
end

-- Arrastre rapido de un item: pedir, mover y soltar seguidos, sin
-- esperar a comprobar. La comprobacion se hace una sola vez al final
-- para todos, y solo se reintenta lo que haya fallado.
local function traerRapido(item, pos, frente)
    if not item or not item.Parent then return false end
    local inicio, fin = remotesArrastre()
    local ref = refItem(item)
    if inicio then pcall(function() inicio:FireServer(ref) end) end
    local ok = moverItem(item, pos, frente)
    if fin then pcall(function() fin:FireServer(ref) end) end
    return ok
end

-- Arrastre con calma y comprobacion, para reintentos y para la
-- prueba de la pestana Server.
local function traerItem(item, pos, frente)
    if not item or not item.Parent then return false end
    local inicio, fin = remotesArrastre()
    local ref = refItem(item)
    if inicio then pcall(function() inicio:FireServer(ref) end) end
    task.wait(0.02)
    local ok = moverItem(item, pos, frente)
    for _, d in ipairs(item:GetDescendants()) do
        if d:IsA("ProximityPrompt") then d.Enabled = true end
    end
    task.wait(0.03)
    if fin then pcall(function() fin:FireServer(ref) end) end
    if not ok then return false end
    task.wait(0.08)
    return llego(item, pos)
end

local promptDe, dispararPrompt

--------------------------------------------------------------- PONER EN FILA
-- Trae exactamente la cantidad pedida desde el mapa a la fila.
-- Si en el mapa hay menos, pone los que haya y lo dice: nunca rellena
-- con clones falsos. Si ya tenias la fila y comiste/guardaste algunos,
-- tocar otra vez completa solo los puestos que faltan.
local abrirCofresCargados, generarSegunTipo

-- Abrir cofres ya cargados disparando su prompt desde donde estas
abrirCofresCargados = function(forzar)
    -- Cofre que no suelta botin (bloqueado: arbol madre, cueva de
    -- ranas...) queda marcado y NO se vuelve a tocar: nada de
    -- llenar la pantalla de mensajes rojos. Solo se reabren los
    -- cofres que ya soltaron botin alguna vez.
    local r = hrp()
    local carpeta = carpetaItems()
    local function totalItems()
        return carpeta and #carpeta:GetChildren() or 0
    end
    local abiertos = 0
    local promptsVistos = {}
    for _, o in ipairs(workspace:GetDescendants()) do
        if generando.cancelar or abiertos >= 4 then break end
        local nombreBajo = (o.Name or ""):lower()
        if o:IsA("Model")
            and nombreBajo:find("chest", 1, true)
            and not nombreBajo:find("frog", 1, true)
            and not nombreBajo:find("mother", 1, true)
            and not o:GetAttribute("VS99Bloqueado")
            and (not o:GetAttribute("VS99Abierto")
                or (forzar and o:GetAttribute("VS99Productivo"))) then
            local pos = posicionModelo(o)
            if not r or not pos or distXZ(pos, r.Position) <= 200 then
                local antes = totalItems()
                local prompt = promptDe(o, { "open", "abrir" })
                if prompt and promptsVistos[prompt] then
                    o:SetAttribute("VS99Bloqueado", true)
                elseif prompt then
                    promptsVistos[prompt] = true
                    o:SetAttribute("VS99Abierto", true)
                    if dispararPrompt(prompt) then
                    abiertos = abiertos + 1
                    task.wait(0.25)
                    if totalItems() > antes then
                        o:SetAttribute("VS99Productivo", true)
                    elseif not o:GetAttribute("VS99Productivo") then
                        o:SetAttribute("VS99Bloqueado", true)
                    end
                    else
                        o:SetAttribute("VS99Bloqueado", true)
                    end
                else
                    o:SetAttribute("VS99Bloqueado", true)
                end
            end
        end
    end
    return abiertos
end

local function buscarHerramienta(patrones)
    local function barrer(raiz)
        if not raiz then return nil end
        for _, o in ipairs(raiz:GetChildren()) do
            if coincide(o.Name, patrones) then return o end
        end
    end
    return barrer(lp.Character)
        or barrer(lp:FindFirstChild("Inventory"))
        or barrer(lp:FindFirstChild("Backpack"))
end

local function equiparHerramienta(patrones)
    local tool = buscarHerramienta(patrones)
    if tool and tool.Parent ~= lp.Character then
        local hum = lp.Character
            and lp.Character:FindFirstChildOfClass("Humanoid")
        local ok = hum and tool:IsA("Tool")
            and pcall(function() hum:EquipTool(tool) end)
        if not ok then
            local carpetaRemotes = RS:FindFirstChild("RemoteEvents")
            local equipar = carpetaRemotes
                and carpetaRemotes:FindFirstChild("EquipItemHandle")
            if equipar then
                pcall(function()
                    equipar:FireServer("FireAllClients", tool)
                end)
            end
            pcall(function() tool.Parent = lp.Character end)
        end
        task.wait(0.25)
    end
    return tool
end

-- El dano real a arboles y enemigos lo hace este remote del juego:
-- ToolDamageObject:InvokeServer(objetivo, herramienta, 999, tuCFrame).
-- Con el se tala en paralelo sin moverte de tu sitio.
local remoteDano
local function danar(objetivo, herramienta)
    if not remoteDano then
        local carpetaRemotes = RS:FindFirstChild("RemoteEvents")
        remoteDano = carpetaRemotes
            and carpetaRemotes:FindFirstChild("ToolDamageObject")
    end
    local r = hrp()
    if remoteDano and r then
        local ok = pcall(function()
            remoteDano:InvokeServer(objetivo, herramienta, 999, r.CFrame)
        end)
        if ok then return true end
    end
    if herramienta and herramienta:IsA("Tool") then
        return pcall(function() herramienta:Activate() end)
    end
    return false
end

local function arbolesCargados(radio)
    local r = hrp()
    if not r then return {} end
    local out = {}
    local raices = {}
    local mapa = workspace:FindFirstChild("Map")
    if mapa then
        for _, nombre in ipairs({ "Foliage", "Landmarks" }) do
            local carpeta = mapa:FindFirstChild(nombre)
            if carpeta then table.insert(raices, carpeta) end
        end
    end
    if #raices == 0 then raices = { workspace } end
    for _, raiz in ipairs(raices) do
        for _, o in ipairs(raiz:GetDescendants()) do
            if o:IsA("Model") and coincide(o.Name,
                { "Small Tree", "TreeBig", "Tree", "Pine" }) then
                local pos = posicionModelo(o)
                if pos and distXZ(pos, r.Position) <= radio then
                    table.insert(out, { modelo = o, pos = pos })
                end
            end
        end
    end
    table.sort(out, function(a, b)
        return distXZ(a.pos, r.Position) < distXZ(b.pos, r.Position)
    end)
    return out
end

local function modelosCerca(patrones, radio)
    local r = hrp()
    if not r then return {} end
    local out = {}
    for _, o in ipairs(workspace:GetDescendants()) do
        if o:IsA("Model") and coincide(o.Name, patrones) then
            local pos = posicionModelo(o)
            if pos and distXZ(pos, r.Position) <= radio then
                table.insert(out, { modelo = o, pos = pos })
            end
        end
    end
    table.sort(out, function(a, b)
        return distXZ(a.pos, r.Position) < distXZ(b.pos, r.Position)
    end)
    return out
end

-- Genera items de verdad en tu fogata, sin teletransportarte:
-- madera talando arboles y replantando brotes en circulo,
-- carne trayendo animales y cazandolos con el hacha.
generarSegunTipo = function(def, faltan)
    local r = hrp()
    if not r then return end
    if def.k == "madera" or def.k == "brotes" then
        local hacha = equiparHerramienta({ "Axe", "Chainsaw" })
        -- Plantar brotes en circulo junto a la fogata: cada brote
        -- plantado es un arbol nuevo que luego se tala
        local brotes = candidatos({ p = { "Sapling" } }, nil)
        local carpetaRemotes = RS:FindFirstChild("RemoteEvents")
        local plantar = carpetaRemotes
            and carpetaRemotes:FindFirstChild("RequestPlantItem")
        if plantar and #brotes > 0 then
            local inicio, fin = remotesArrastre()
            local brote = brotes[1]
            if inicio then
                pcall(function() inicio:FireServer(refItem(brote)) end)
            end
            task.wait(0.1)
            -- El mismo brote plantado una y otra vez en circulo:
            -- el juego genera un arbol nuevo por cada plantada
            local plantadas = faltan and math.min(60, faltan * 2) or 40
            for i = 1, plantadas do
                if generando.cancelar then break end
                local angulo = (i / plantadas) * math.pi * 2
                local radio = 14 + (i % 3) * 5
                local pos = r.Position + Vector3.new(
                    math.cos(angulo) * radio, 0, math.sin(angulo) * radio)
                local piso = sueloDebajo(pos, r.Position.Y + 30)
                if piso then
                    pcall(function()
                        plantar:InvokeServer(refItem(brote), piso)
                    end)
                end
                task.wait(0.02)
            end
            if fin then
                pcall(function() fin:FireServer(refItem(brote)) end)
            end
            task.wait(0.2)
        end
        -- Talar con el remote de dano, todos a la vez, sin moverte
        if hacha then
            for _ = 1, 30 do
                if generando.cancelar or not gui.Parent then break end
                if faltan and #candidatos({ p = { "Log" } }, nil) >= faltan then
                    break
                end
                local arboles = arbolesCargados(220)
                if #arboles == 0 then break end
                for _, arbol in ipairs(arboles) do
                    task.spawn(function()
                        danar(arbol.modelo, hacha)
                    end)
                end
                task.wait(0.2)
            end
        end
    elseif def.k == "carne" then
        local hacha = equiparHerramienta({ "Axe", "Chainsaw", "Spear" })
        local animales = modelosCerca(
            { "Wolf", "Bunny", "Rabbit", "Bear", "Alpha" }, 220)
        for _, animal in ipairs(animales) do
            if generando.cancelar or not gui.Parent then break end
            local hum = animal.modelo:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                -- Traer el animal frente a ti y cazarlo ahi
                local posiciones, frente = posicionesFila(r, 1)
                traerRapido(animal.modelo, posiciones[1], frente)
                task.wait(0.3)
                if hacha then
                    for _ = 1, 12 do
                        if hum.Health <= 0 then break end
                        local pos = posicionModelo(animal.modelo)
                        if pos then
                            local plano = Vector3.new(pos.X, r.Position.Y, pos.Z)
                            r.CFrame = CFrame.lookAt(r.Position, plano)
                        end
                        danar(animal.modelo, hacha)
                        task.wait(0.3)
                    end
                end
            end
        end
        task.wait(0.4)
    else
        -- Armas, vendas, municion, hierro...: cofres en bucle,
        -- enemigos que sueltan botin al morir y crafteo del juego
        abrirCofresCargados(true)
        local herramienta = equiparHerramienta(
            { "Axe", "Chainsaw", "Revolver", "Rifle", "Shotgun" })
        local enemigos = modelosCerca(
            { "Cultist", "Alien", "Wolf", "Bear", "Alpha" }, 400)
        for _, enemigo in ipairs(enemigos) do
            if generando.cancelar or not gui.Parent then break end
            local hum = enemigo.modelo:FindFirstChildOfClass("Humanoid")
            if herramienta and (not hum or hum.Health > 0) then
                for _ = 1, 10 do
                    if hum and hum.Health <= 0 then break end
                    if not enemigo.modelo.Parent then break end
                    danar(enemigo.modelo, herramienta)
                    task.wait(0.15)
                end
            end
        end
        -- Craftear con el remote del juego si existe
        for _, o in ipairs(todosRemotes()) do
            local n = o.Name:lower()
            if n:find("craft", 1, true) then
                for _, nombre in ipairs(def.p) do
                    pcall(function() o:FireServer(nombre) end)
                    pcall(function() o:InvokeServer(nombre) end)
                end
            end
        end
        -- Comprar/craftear desde la interfaz si esta abierta
        local guiJugador = lp:FindFirstChild("PlayerGui")
        if guiJugador then
            for _, o in ipairs(guiJugador:GetDescendants()) do
                local texto = ""
                pcall(function() texto = o.Text or "" end)
                if o:IsA("GuiButton") and coincide(texto, def.p) then
                    if firesignal then
                        pcall(function()
                            firesignal(o.MouseButton1Click)
                        end)
                    end
                    pcall(function() o:Activate() end)
                end
            end
        end
        abrirCofresCargados(true)
        task.wait(0.3)
    end
end

local function ponerEnFila(def, cantidad)
    local r = hrp()
    if not r then return 0, "Sin personaje.", 0 end
    local carpeta = carpetaItems()
    if not carpeta then
        return 0, "No encuentro la carpeta de ítems del mapa.", 0
    end
    if fila.clave ~= def.k or fila.objetivo ~= cantidad then
        fila = { clave = def.k, objetivo = cantidad, items = {} }
    end
    local enFila, tengo = {}, 0
    for puesto, item in pairs(fila.items) do
        if item and item.Parent == carpeta then
            enFila[item] = true
            tengo = tengo + 1
        else
            fila.items[puesto] = nil
        end
    end
    if tengo >= cantidad then
        return tengo, "Ya tienes tus " .. cantidad .. " " .. def.t .. " en fila.", 0
    end
    local base = baseFila(r)
    local origen = r.CFrame
    local nuevos, motivo = 0, nil
    local intentados = {}

    local function puestosLibres(cuantos)
        local puestos, i = {}, 1
        while #puestos < cuantos do
            if not fila.items[i] then table.insert(puestos, i) end
            i = i + 1
        end
        return puestos
    end

    -- Coloca items del pool en puestos libres: pasada rapida,
    -- comprobacion unica y reintento solo de fallos
    local function colocar(puestos, pool)
        local asignaciones = {}
        for n, puesto in ipairs(puestos) do
            asignaciones[n] = {
                puesto = puesto,
                item = pool[n],
                pos = posicionPuesto(base, cantidad, puesto),
            }
        end
        local siguiente = #puestos + 1
        if generando.cancelar then
            motivo = "Cancelado."
        elseif not gui.Parent then
            motivo = "Panel cerrado."
        else
            local pendientes = #asignaciones
            for _, a in ipairs(asignaciones) do
                task.spawn(function()
                    traerRapido(a.item, a.pos, base.frente)
                    pendientes = pendientes - 1
                end)
            end
            local espera = 0
            while pendientes > 0 and espera < 3 do
                task.wait(0.02)
                espera = espera + 0.02
            end
        end
        task.wait(0.12)
        local puestos = 0
        for _, a in ipairs(asignaciones) do
            if generando.cancelar then motivo = motivo or "Cancelado."; break end
            if llego(a.item, a.pos) then
                fila.items[a.puesto] = a.item
                enFila[a.item] = true
                puestos = puestos + 1
            else
                intentados[a.item] = true
                local puestoOk = false
                for _ = 1, 2 do
                    if traerItem(a.item, a.pos, base.frente) then
                        fila.items[a.puesto] = a.item
                        enFila[a.item] = true
                        puestoOk = true
                        puestos = puestos + 1
                        break
                    end
                    if siguiente <= #pool then
                        a.item = pool[siguiente]
                        intentados[a.item] = true
                        siguiente = siguiente + 1
                    else
                        break
                    end
                end
                if not puestoOk and not motivo then
                    motivo = "Algunos " .. def.t .. " no se dejaron traer."
                end
            end
        end
        nuevos = nuevos + puestos
        return puestos
    end

    local function excluir()
        local ex = {}
        for item in pairs(enFila) do ex[item] = true end
        for item in pairs(intentados) do ex[item] = true end
        return ex
    end

    -- 1) Lo que ya esta cargado en tu zona
    local pool = candidatos(def, excluir())
    local aTraer = math.min(cantidad - tengo, #pool)
    if aTraer > 0 then colocar(puestosLibres(aTraer), pool) end

    -- 2) Abrir TODOS los cofres ya cargados sin moverte de tu sitio:
    -- su botin (armas alienigenas, vendas, hierro, comida) entra al
    -- mapa y se trae a tu fila. Nada de teletransportarte por ahi.
    if tengo + nuevos < cantidad and not generando.cancelar and gui.Parent then
        nota("Generando tus " .. cantidad .. " " .. def.t
            .. ": abriendo cofres (" .. (tengo + nuevos)
            .. " de " .. cantidad .. ")...")
        abrirCofresCargados()
        local pool2 = candidatos(def, excluir())
        local traer = math.min(cantidad - tengo - nuevos, #pool2)
        if traer > 0 then colocar(puestosLibres(traer), pool2) end
    end

    -- 3) Generar lo que falte en tu propia fogata, sin moverte:
    -- madera talando y replantando brotes, carne cazando animales.
    local rondasSinProgreso = 0
    while tengo + nuevos < cantidad and not generando.cancelar and gui.Parent
        and rondasSinProgreso < 10 do
        local antes = tengo + nuevos
        nota("Generando tus " .. cantidad .. " " .. def.t
            .. " en tu fogata: " .. antes .. " de " .. cantidad .. "...")
        generarSegunTipo(def, cantidad)
        local pool3 = candidatos(def, excluir())
        local traer = math.min(cantidad - tengo - nuevos, #pool3)
        if traer > 0 then colocar(puestosLibres(traer), pool3) end
        if tengo + nuevos <= antes then
            rondasSinProgreso = rondasSinProgreso + 1
            abrirCofresCargados(true)
            local pool4 = candidatos(def, excluir())
            local traer4 = math.min(cantidad - tengo - nuevos, #pool4)
            if traer4 > 0 then
                colocar(puestosLibres(traer4), pool4)
                rondasSinProgreso = 0
            end
        else
            rondasSinProgreso = 0
        end
    end

    if tengo + nuevos < cantidad and not motivo then
        motivo = "Sigo generando: van " .. (tengo + nuevos) .. " de "
            .. cantidad .. " " .. def.t
            .. ". Toca otra vez y sigo hasta completar."
    end
    return tengo + nuevos, motivo, nuevos
end


local ponerItems

-- Talar TODOS los arboles cargados del mapa para mucha madera:
-- primero a hachazos desde tu sitio, y si un arbol no cae de lejos,
-- va a el, lo tala y sigue con el siguiente. Al final vuelves a tu
-- sitio y toda la madera queda en fila frente a ti.
local function talarTodos()
    task.spawn(function()
        tomarTurno()
        local r = hrp()
        local origen = r and r.CFrame
        local talados = 0
        local ok, err = pcall(function()
            local hacha = equiparHerramienta({ "Axe", "Chainsaw" })
            if not hacha then
                nota("No tienes hacha para talar.")
                return
            end
            nota("Talando todos los árboles del mapa...")
            local sinProgreso = 0
            while gui.Parent and not generando.cancelar
                and sinProgreso < 4 do
                local arboles = arbolesCargados(100000)
                if #arboles == 0 then break end
                local antes = #arboles
                -- Todos a la vez con el remote de dano, sin moverte
                for _, arbol in ipairs(arboles) do
                    task.spawn(function()
                        danar(arbol.modelo, hacha)
                    end)
                end
                task.wait(0.6)
                local quedan = arbolesCargados(100000)
                talados = talados + math.max(0, antes - #quedan)
                if talados > 0 and talados % 10 < antes - #quedan then
                    nota("Talando... " .. talados .. " árboles caídos.")
                end
                if #quedan >= antes then
                    -- De lejos no caen: ir a cada uno y talarlo ahi
                    for _, arbol in ipairs(quedan) do
                        if generando.cancelar or not gui.Parent then break end
                        local r2 = hrp()
                        if not r2 then break end
                        local pos = posicionModelo(arbol.modelo) or arbol.pos
                        local piso = sueloDebajo(pos, pos.Y + 60)
                        local destino = (piso or pos) + Vector3.new(3, 3, 0)
                        r2.CFrame = CFrame.lookAt(destino,
                            Vector3.new(pos.X, destino.Y, pos.Z))
                        r2.AssemblyLinearVelocity = Vector3.zero
                        task.wait(0.2)
                        for _ = 1, 16 do
                            if not arbol.modelo.Parent then break end
                            if generando.cancelar then break end
                            danar(arbol.modelo, hacha)
                            task.wait(0.25)
                        end
                        if not arbol.modelo.Parent then
                            talados = talados + 1
                        end
                    end
                    local despues = #arbolesCargados(100000)
                    if despues >= antes then
                        sinProgreso = sinProgreso + 1
                    else
                        sinProgreso = 0
                    end
                else
                    sinProgreso = 0
                end
            end
        end)
        local r3 = hrp()
        if r3 and origen then
            r3.CFrame = origen
            r3.AssemblyLinearVelocity = Vector3.zero
        end
        generando.activo = false
        if not ok then
            print("[VS99] error talando:", err)
            nota("Error talando. Mira la consola (F9).")
            return
        end
        local defMadera
        for _, d in ipairs(ITEMS) do
            if d.k == "madera" then defMadera = d end
        end
        local troncos = defMadera and candidatos(defMadera, nil) or {}
        if #troncos > 0 then
            nota("Talados " .. talados .. " árboles. Trayendo "
                .. #troncos .. " de madera a tu fila...")
            fijarCantidad(#troncos, false)
            ponerItems(defMadera)
        else
            nota("Talados " .. talados .. " árboles, pero no salió madera.")
        end
    end)
end

ponerItems = function(def)
    local cantidad = S.cantidad
    nota("Trayendo " .. cantidad .. " " .. def.t .. " reales a tu fila...")
    task.spawn(function()
        tomarTurno()
        local ok, count, motivo, nuevos = pcall(ponerEnFila, def, cantidad)
        generando.activo = false
        if actualizarEstado then actualizarEstado() end
        if not ok then
            print("[VS99] error trayendo " .. def.t .. ":", count)
            nota("Error trayendo " .. def.t .. ". Mira la consola (F9).")
            return
        end
        count = count or 0
        if count >= cantidad then
            if nuevos and nuevos > 0 then
                nota("Listo: " .. count .. " " .. def.t
                    .. " reales en fila. Tócalos para comer o guárdalos en la tienda.")
            else
                nota(motivo or ("Ya tienes tus " .. count .. " " .. def.t .. " en fila."))
            end
        elseif count > 0 then
            nota("Tienes " .. count .. " de " .. cantidad .. " " .. def.t .. ". "
                .. (motivo or "")
                .. " Toca otra vez cuando haya más y completo la fila.")
        else
            nota(motivo or ("No hay " .. def.t .. " reales en el mapa ahora."))
        end
    end)
end


--------------------------------------------------------------- REVIVIR A TODOS
-- En 99 Noches se revive con venda o botiquin en la mano, junto al
-- cuerpo, manteniendo la interaccion. Esto lo hace solo por cada
-- muerto del servidor: busca vendas (las trae del mapa si te faltan),
-- va al cuerpo, revive y al final vuelves a donde estabas.
local reviviendo = false
local defendiendo = false
local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local function estadoJugador(player)
    local char = player and player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return nil, nil, false end
    local muerto = hum.Health <= 0
        or player:GetAttribute("Dead") == true
        or player:GetAttribute("Downed") == true
        or char:GetAttribute("Dead") == true
        or char:GetAttribute("Downed") == true
    return char, hum, muerto
end

local function muertosDelServidor()
    local out = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= lp then
            local _, _, muerto = estadoJugador(player)
            if muerto then table.insert(out, player) end
        end
    end
    return out
end

local function esMedicina(nombre)
    local n = nombre:lower()
    return n:find("bandage", 1, true) ~= nil
        or n:find("medkit", 1, true) ~= nil
        or n:find("med kit", 1, true) ~= nil
end

local function medicinas()
    local out = {}
    local function barrer(raiz)
        if not raiz then return end
        for _, o in ipairs(raiz:GetChildren()) do
            if o:IsA("Tool") and esMedicina(o.Name) then
                table.insert(out, o)
            end
        end
    end
    barrer(lp.Character)
    barrer(lp:FindFirstChild("Backpack"))
    return out
end

promptDe = function(raiz, palabras)
    local primero
    for _, d in ipairs(raiz:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Enabled then
            if not primero then primero = d end
            local texto = ((d.ActionText or "") .. " " .. (d.ObjectText or "")):lower()
            for _, palabra in ipairs(palabras) do
                if texto:find(palabra, 1, true) then return d end
            end
        end
    end
    return primero
end

dispararPrompt = function(prompt)
    if not prompt then return false end
    if typeof(fireproximityprompt) == "function" then
        return pcall(fireproximityprompt, prompt)
    end
    return false
end

-- Si te faltan vendas, trae vendas reales del mapa y las recoge
local function asegurarMedicina(cuantas)
    local intentos = 0
    while #medicinas() < cuantas and intentos < cuantas + 2 do
        intentos = intentos + 1
        local def
        for _, d in ipairs(ITEMS) do
            if d.k == "vendas" then def = d end
        end
        local pool = def and candidatos(def, nil) or {}
        if #pool == 0 then
            for _, d in ipairs(ITEMS) do
                if d.k == "botiquin" then def = d end
            end
            pool = def and candidatos(def, nil) or {}
        end
        if #pool == 0 then break end
        local r = hrp()
        if not r then break end
        local posiciones, frente = posicionesFila(r, 1)
        local item = pool[1]
        traerRapido(item, posiciones[1], frente)
        task.wait(0.3)
        local antes = #medicinas()
        dispararPrompt(promptDe(item, { "pick", "take", "grab", "agarr" }))
        task.wait(0.5)
        if #medicinas() <= antes then break end
    end
    return #medicinas()
end

local function equiparMedicina()
    local lista = medicinas()
    if #lista == 0 then return nil end
    local tool = lista[1]
    if tool.Parent ~= lp.Character then
        local hum = lp.Character
            and lp.Character:FindFirstChildOfClass("Humanoid")
        local ok = hum and pcall(function() hum:EquipTool(tool) end)
        if not ok then pcall(function() tool.Parent = lp.Character end) end
        task.wait(0.25)
    end
    return tool
end

-- Si el juego expone un remote de revivir, se prueba primero:
-- revivir sin moverte de tu sitio
local remotesRevivir
local function intentarRemoteRevivir(player)
    if not remotesRevivir then
        remotesRevivir = {}
        for _, o in ipairs(todosRemotes()) do
            local n = o.Name:lower()
            if n:find("revive", 1, true) or n:find("resurrect", 1, true) then
                table.insert(remotesRevivir, o)
            end
        end
    end
    for _, remote in ipairs(remotesRevivir) do
        if remote:IsA("RemoteEvent") then
            pcall(function() remote:FireServer(player) end)
            task.wait(0.4)
            local _, _, muerto = estadoJugador(player)
            if not muerto then return true end
            pcall(function() remote:FireServer(player.Character) end)
            task.wait(0.4)
            local _, _, sigue = estadoJugador(player)
            if not sigue then return true end
        end
    end
    return false
end

local function esperarReviva(player, segundos)
    local limite = os.clock() + segundos
    while os.clock() < limite do
        local _, _, muerto = estadoJugador(player)
        if not muerto then return true end
        task.wait(0.15)
    end
    local _, _, muerto = estadoJugador(player)
    return not muerto
end

local function revivirUno(player)
    local char, _, muerto = estadoJugador(player)
    if not muerto then return true end
    if intentarRemoteRevivir(player) then return true end
    if player == lp then return false end
    local r = hrp()
    if not r or not char then return false end
    if not equiparMedicina() then return false end
    local cuerpo = char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChildOfClass("BasePart")
    if not cuerpo then return false end
    local destino = cuerpo.Position + Vector3.new(2.5, 2, 0)
    r.CFrame = CFrame.lookAt(destino, cuerpo.Position)
    r.AssemblyLinearVelocity = Vector3.zero
    task.wait(0.35)
    equiparMedicina()
    local prompt = promptDe(char, { "reviv", "heal", "curar" })
    if dispararPrompt(prompt) and esperarReviva(player, 1.2) then
        return true
    end
    -- Mantener E junto al cuerpo, como se hace a mano
    if VIM then
        pcall(function()
            VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game)
        end)
        local ok = esperarReviva(player, 4)
        pcall(function()
            VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
        end)
        if ok then return true end
    end
    if prompt and dispararPrompt(prompt) then
        return esperarReviva(player, 1.5)
    end
    return false
end

local function revivirTodos(manual)
    if reviviendo then
        if manual then nota("Ya estoy reviviendo.") end
        return
    end
    local muertos = muertosDelServidor()
    local _, _, yoMuerto = estadoJugador(lp)
    if #muertos == 0 and not yoMuerto then
        if manual then nota("Nadie muerto en el servidor.") end
        return
    end
    reviviendo = true
    task.spawn(function()
        local ok, err = pcall(function()
            if yoMuerto then intentarRemoteRevivir(lp) end
            local r = hrp()
            local vuelta = r and r.CFrame
            if #muertos > 0 then
                nota("Reviviendo a " .. #muertos .. " del servidor...")
                asegurarMedicina(#muertos)
            end
            local revividos = 0
            for _, player in ipairs(muertos) do
                if not gui.Parent then break end
                if revivirUno(player) then revividos = revividos + 1 end
            end
            local r2 = hrp()
            if r2 and vuelta then
                r2.CFrame = vuelta
                r2.AssemblyLinearVelocity = Vector3.zero
            end
            if #muertos > 0 then
                if revividos == #muertos then
                    nota("Revividos todos: " .. revividos .. " de " .. #muertos .. ".")
                elseif #medicinas() == 0 then
                    nota("Revividos " .. revividos .. " de " .. #muertos
                        .. ". Faltan vendas en el mapa.")
                else
                    nota("Revividos " .. revividos .. " de " .. #muertos .. ".")
                end
            end
        end)
        reviviendo = false
        if not ok then
            print("[VS99] error reviviendo:", err)
            nota("Error reviviendo. Mira la consola (F9).")
        end
    end)
end

-- Vigilante: en cuanto alguien muere, lo revive solo
task.spawn(function()
    while gui.Parent do
        task.wait(2)
        if S.revivir and not reviviendo and not defendiendo and not generando.activo
            and gui.Parent then
            if #muertosDelServidor() > 0 then
                revivirTodos(false)
            end
        end
    end
end)


--------------------------------------------------------------- DEFENSA FOGATA
-- Si los cultistas atacan cerca de la fogata: genera el arma
-- (alienigena primero, pistola despues), recoge municion, la equipa
-- y dispara solo hasta que no quede ninguno.
local ARMAS = {
    { t = "ARMA ALIENÍGENA", p = { "Ray Gun", "Raygun" } },
    { t = "CAÑÓN LÁSER", p = { "Laser Cannon" } },
    { t = "ESCOPETA LÁSER", p = { "Laser Shotgun" } },
    { t = "PISTOLA", p = { "Revolver" } },
    { t = "ESCOPETA", p = { "Tactical Shotgun", "Shotgun" } },
    { t = "RIFLE", p = { "Rifle" } },
    { t = "ESPADA LÁSER", p = { "Laser Sword" } },
}

local function herramientaArma()
    for _, arma in ipairs(ARMAS) do
        local function barrer(raiz)
            if not raiz then return nil end
            for _, o in ipairs(raiz:GetChildren()) do
                if o:IsA("Tool") and coincide(o.Name, arma.p) then
                    return o, arma
                end
            end
        end
        local tool, def = barrer(lp.Character)
        if tool then return tool, def end
        tool, def = barrer(lp:FindFirstChild("Backpack"))
        if tool then return tool, def end
    end
    return nil
end

local function recogerItem(item)
    local r = hrp()
    if not r or not item then return false end
    local posiciones, frente = posicionesFila(r, 1)
    traerRapido(item, posiciones[1], frente)
    task.wait(0.3)
    dispararPrompt(promptDe(item, { "pick", "take", "grab", "agarr" }))
    task.wait(0.4)
    return item.Parent ~= carpetaItems()
end

local function generarArma()
    abrirCofresCargados()
    local tool, def = herramientaArma()
    if not tool then
        for _, arma in ipairs(ARMAS) do
            local pool = candidatos({ p = arma.p }, nil)
            if #pool > 0 and recogerItem(pool[1]) then
                tool, def = herramientaArma()
                if tool then break end
            end
        end
    end
    -- Municion para el arma, si hay en la zona
    local defMunicion
    for _, d in ipairs(ITEMS) do
        if d.k == "municion" then defMunicion = d end
    end
    if defMunicion then
        local pool = candidatos(defMunicion, nil)
        for i = 1, math.min(3, #pool) do
            recogerItem(pool[i])
        end
    end
    if tool and tool.Parent ~= lp.Character then
        local hum = lp.Character
            and lp.Character:FindFirstChildOfClass("Humanoid")
        local ok = hum and pcall(function() hum:EquipTool(tool) end)
        if not ok then pcall(function() tool.Parent = lp.Character end) end
        task.wait(0.25)
    end
    return tool, def
end

local function cultistasCerca()
    local r = hrp()
    if not r then return {} end
    local fogata = buscarDestino({ "campfire", "fireplace", "fogata", "fire" })
    local centro = fogata and fogata.Position or r.Position
    local out = {}
    for _, o in ipairs(workspace:GetDescendants()) do
        if o:IsA("Model") and o.Name:lower():find("cultist", 1, true) then
            local hum = o:FindFirstChildOfClass("Humanoid")
            local pos = posicionModelo(o)
            if hum and hum.Health > 0 and pos
                and (distXZ(pos, centro) <= 140 or distXZ(pos, r.Position) <= 140) then
                table.insert(out, { modelo = o, hum = hum, pos = pos })
            end
        end
    end
    table.sort(out, function(a, b)
        return distXZ(a.pos, r.Position) < distXZ(b.pos, r.Position)
    end)
    return out
end

local function defenderFogata()
    if defendiendo then return end
    defendiendo = true
    task.spawn(function()
        local ok, err = pcall(function()
            local cultistas = cultistasCerca()
            if #cultistas == 0 then return end
            nota("¡Cultistas en la fogata! Generando arma y defendiendo...")
            local tool, def = generarArma()
            if not tool then
                nota("Cultistas cerca y no salió ningún arma de los cofres. "
                    .. "Toca PONER 1 ARMA ALIENÍGENA.")
                return
            end
            nota("Defendiendo con " .. def.t .. " contra "
                .. #cultistas .. " cultistas...")
            local disparos, limite = 0, os.clock() + 90
            while gui.Parent and S.defensa and os.clock() < limite do
                local vivos = cultistasCerca()
                if #vivos == 0 then break end
                local objetivo = vivos[1]
                local r = hrp()
                if not r then break end
                local pos = posicionModelo(objetivo.modelo) or objetivo.pos
                local plano = Vector3.new(pos.X, r.Position.Y, pos.Z)
                r.CFrame = CFrame.lookAt(r.Position, plano)
                pcall(function()
                    local camara = workspace.CurrentCamera
                    if camara then
                        camara.CFrame = CFrame.lookAt(camara.CFrame.Position, pos)
                    end
                end)
                if tool.Parent ~= lp.Character then
                    local hum = lp.Character
                        and lp.Character:FindFirstChildOfClass("Humanoid")
                    if hum then pcall(function() hum:EquipTool(tool) end) end
                    task.wait(0.2)
                end
                pcall(function() tool:Activate() end)
                disparos = disparos + 1
                if disparos % 6 == 0 and VIM then
                    pcall(function()
                        VIM:SendKeyEvent(true, Enum.KeyCode.R, false, game)
                        task.wait(0.1)
                        VIM:SendKeyEvent(false, Enum.KeyCode.R, false, game)
                    end)
                    task.wait(1)
                end
                task.wait(0.35)
            end
            if #cultistasCerca() == 0 then
                nota("Fogata defendida: no quedan cultistas.")
            end
        end)
        defendiendo = false
        if not ok then
            print("[VS99] error defendiendo:", err)
        end
    end)
end

task.spawn(function()
    while gui.Parent do
        task.wait(1.5)
        if S.defensa and not defendiendo and not reviviendo
            and not generando.activo and gui.Parent then
            if #cultistasCerca() > 0 then
                defenderFogata()
            end
        end
    end
end)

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
local estado = secL("arrastre: --")
actualizarEstado = function()
    local inicio, fin = remotesArrastre()
    local ok = inicio ~= nil and fin ~= nil
    estado.Text = "ARRASTRE DEL JUEGO: " .. (ok and "OK" or "NO ENCONTRADO")
    estado.TextColor3 = ok and Color3.fromRGB(80, 200, 120)
        or Color3.fromRGB(200, 90, 90)
end
local aviso = btnL("Ítems REALES del mapa, sin límite: se pueden comer y guardar en la tienda", 44)
pintar(aviso, true)
conectar(aviso.MouseButton1Click, function()
    nota("Traigo ítems reales del mapa a tu fila. Como son del servidor, "
        .. "puedes comerlos y guardarlos en la tienda normal.")
end)

secL("Cantidad exacta por toque (sin límite)")
cajaCantidad = cajaL("Cantidad", tostring(S.cantidad))
conectar(cajaCantidad.FocusLost, function() fijarCantidad(cajaCantidad.Text, true) end)
filaL({ "1", "10", "20", "50", "100", "200" }, function(et) fijarCantidad(et, true) end)

secL("Toca y llegan en fila frente a ti")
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
local bMolino = btnL("Meter todo el hierro al molino", 32)
conectar(bMolino.MouseButton1Click, function()
    task.spawn(function()
        tomarTurno()
        abrirCofresCargados()
        local defHierro, defMadera
        for _, d in ipairs(ITEMS) do
            if d.k == "hierro" then defHierro = d end
            if d.k == "madera" then defMadera = d end
        end
        local molino = buscarDestino(
            { "grinder", "molino", "crafting", "bench" })
        local destino = molino and molino.Position
        if not destino then
            local r = hrp()
            destino = r and (r.Position + Vector3.new(0, 6, -8))
        end
        local metidos = 0
        if destino then
            local pendientes = 0
            for _, def in ipairs({ defHierro, defMadera }) do
                if def then
                    for _, item in ipairs(candidatos(def, nil)) do
                        if generando.cancelar then break end
                        pendientes = pendientes + 1
                        task.spawn(function()
                            if traerRapido(item, destino,
                                Vector3.new(0, 0, -1)) then
                                metidos = metidos + 1
                            end
                            pendientes = pendientes - 1
                        end)
                    end
                end
            end
            local espera = 0
            while pendientes > 0 and espera < 3 do
                task.wait(0.02)
                espera = espera + 0.02
            end
        end
        generando.activo = false
        nota(metidos > 0
            and ("Metí " .. metidos .. " de hierro y madera al molino.")
            or "No hay hierro ni madera cargados para el molino.")
    end)
end)
local bTalar = btnL("TALAR TODOS LOS ÁRBOLES (mucha madera)", 36)
conectar(bTalar.MouseButton1Click, function() talarTodos() end)
local bOlvidar = btnL("Olvidar fila actual (traer de cero)", 28)
conectar(bOlvidar.MouseButton1Click, function()
    fila = { clave = nil, objetivo = 0, items = {} }
    nota("Fila olvidada. El próximo toque trae ítems nuevos.")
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

secS("Revivir a todos los del servidor")
local bRevivirAuto = btnS("Revivir si mueren: ON")
pintar(bRevivirAuto, true)
conectar(bRevivirAuto.MouseButton1Click, function()
    toggle("Revivir si mueren", "revivir", bRevivirAuto)
end)
local bRevivirAhora = btnS("Revivir a todos ahora", 32)
conectar(bRevivirAhora.MouseButton1Click, function() revivirTodos(true) end)

secS("Defensa de la fogata (cultistas)")
local bDefensa = btnS("Defender la fogata: ON")
pintar(bDefensa, true)
conectar(bDefensa.MouseButton1Click, function()
    toggle("Defender la fogata", "defensa", bDefensa)
end)
local bArmas = btnS("Generar armas ahora (pistola y alienígenas)", 36)
conectar(bArmas.MouseButton1Click, function()
    if defendiendo or generando.activo then
        nota("Cancelé lo anterior. Generando armas...")
        return
    end
    defendiendo = true
    task.spawn(function()
        local tool, def = generarArma()
        defendiendo = false
        nota(tool and ("Arma lista en tu mano: " .. def.t .. ".")
            or "No salió ningún arma de los cofres cargados. Toca PONER 1 ARMA ALIENÍGENA.")
    end)
end)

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
local idxPrueba = 1
local bArrastre = btnV("Comprobar remotes de arrastre", 28)
conectar(bArrastre.MouseButton1Click, function()
    local inicio, fin = remotesArrastre()
    actualizarEstado()
    if inicio and fin then
        nota("Arrastre OK: " .. inicio.Name .. " + " .. fin.Name)
    else
        nota("No encontré los remotes de arrastre del juego.")
    end
end)
local bPiso = btnV("Comprobar piso debajo de mí", 28)
conectar(bPiso.MouseButton1Click, function()
    local r = hrp(); if not r then return end
    local p, mat = sueloDebajo(r.Position, r.Position.Y)
    if p then
        nota("Piso a " .. math.floor(r.Position.Y - p.Y) .. " studs · " .. tostring(mat))
    else
        nota("NO hay piso debajo: aquí se pierden los ítems.")
    end
end)


secV("Eventos del servidor (día 1, salen la noche 3)")
-- Los eventos los decide el servidor: no hay remote para activarlos
-- al instante. La via real son las Modifier Flames el dia 1 con la
-- fogata a medias y una Supply Crate: eliges la flame, la usas y
-- llenas la fogata. El evento sale la noche 3 para TODOS.
local function activarEvento(nombreFlame, nombreEvento)
    task.spawn(function()
        nota("Activando " .. nombreEvento .. ": buscando tu flame...")
        -- 1) AdminEvent, el remote de eventos del propio juego
        local intentoRemote = false
        for _, o in ipairs(todosRemotes()) do
            if o.Name == "AdminEvent" then
                intentoRemote = true
                local claves = {
                    nombreFlame, nombreEvento,
                    nombreFlame:gsub(" Flame", ""),
                    nombreFlame:gsub(" Carnival Flame", ""),
                }
                for _, clave in ipairs(claves) do
                    print("[VS99] AdminEvent:", clave)
                    pcall(function() o:FireServer(clave) end)
                    pcall(function() o:InvokeServer(clave) end)
                    task.wait(0.15)
                end
            end
        end
        -- 2) Remote directo si el juego lo expone con nombre claro
        for _, o in ipairs(todosRemotes()) do
            local n = o.Name:lower()
            if (n:find("flame", 1, true) or n:find("modifier", 1, true)
                or n:find("supply", 1, true))
                and (n:find("use", 1, true) or n:find("apply", 1, true)
                    or n:find("activate", 1, true) or n:find("set", 1, true)) then
                intentoRemote = true
                print("[VS99] probando remote de evento:", o.Name)
                pcall(function() o:FireServer(nombreFlame) end)
                pcall(function() o:FireServer() end)
            end
        end
        -- 3) Abrir la Supply Crate si ya esta colocada
        for _, o in ipairs(workspace:GetDescendants()) do
            if (o:IsA("Model") or o:IsA("BasePart"))
                and o.Name:lower():find("supply", 1, true) then
                dispararPrompt(promptDe(o, { "open", "use", "abrir" }))
                break
            end
        end
        task.wait(0.8)
        -- 4) Pulsar el boton de la flame en la interfaz del juego
        local pulsado = false
        local guiJugador = lp:FindFirstChild("PlayerGui")
        if guiJugador then
            for _, o in ipairs(guiJugador:GetDescendants()) do
                local texto = ""
                pcall(function() texto = o.Text or "" end)
                if o:IsA("GuiButton")
                    and texto:lower():find(nombreFlame:lower(), 1, true) then
                    if firesignal then
                        pcall(function()
                            firesignal(o.MouseButton1Click)
                        end)
                    end
                    pcall(function() o:Activate() end)
                    pulsado = true
                    break
                end
            end
        end
        if pulsado then
            task.wait(0.5)
            nota(nombreEvento .. " elegido. Ahora llena la fogata al "
                .. "máximo y el evento sale la noche 3 para todos.")
        elseif intentoRemote then
            nota("Probé el remote de flames. Si tienes la " .. nombreFlame
                .. " y es día 1, llena la fogata y sale la noche 3.")
        else
            nota("Para " .. nombreEvento .. " necesitas la " .. nombreFlame
                .. ": día 1, fogata a medias, Supply Crate (3 madera), "
                .. "eliges la flame y llenas la fogata. Sale la noche 3 "
                .. "para todo el servidor.")
        end
    end)
end
for _, evento in ipairs({
    { "Alien Flame", "Evento alienígena" },
    { "Halloween Carnival Flame", "Evento de Halloween" },
    { "Meteor Flame", "Lluvia de meteoros" },
    { "Frog Flame", "Invasión de ranas" },
}) do
    local bEvento = btnV("Activar: " .. evento[2], 32)
    conectar(bEvento.MouseButton1Click, function()
        activarEvento(evento[1], evento[2])
    end)
end
local bRemotesEvento = btnV("Buscar remotes de evento (F9)", 28)
conectar(bRemotesEvento.MouseButton1Click, function()
    local encontrados = {}
    for _, o in ipairs(todosRemotes()) do
        local n = o.Name:lower()
        for _, clave in ipairs({ "flame", "event", "supply", "crate",
            "carnival", "meteor", "alien", "modifier", "halloween" }) do
            if n:find(clave, 1, true) then
                table.insert(encontrados, o.Name)
                break
            end
        end
    end
    print("===== [VS99] REMOTES DE EVENTO =====")
    for _, nombre in ipairs(encontrados) do print(nombre) end
    print("===== fin =====")
    nota(#encontrados > 0
        and ("Remotes de evento: " .. table.concat(encontrados, ", "))
        or "No hay remotes de evento visibles en esta partida.")
end)
local bCaramelos = btnV("Farmear caramelos del carnaval", 32)
conectar(bCaramelos.MouseButton1Click, function()
    local carpetaRemotes = RS:FindFirstChild("RemoteEvents")
    local remote = carpetaRemotes
        and carpetaRemotes:FindFirstChild("CarnivalCompleteShootingGallery")
    if not remote then
        nota("El carnaval de Halloween no está activo en esta partida.")
        return
    end
    local objetivo
    for _, o in ipairs(workspace:GetDescendants()) do
        if o.Name:lower():find("shooting", 1, true)
            or o.Name:lower():find("gallery", 1, true)
            or o.Name:lower():find("carnival", 1, true) then
            objetivo = o
            break
        end
    end
    task.spawn(function()
        for _ = 1, 60 do
            if not gui.Parent then break end
            pcall(function() remote:FireServer(objetivo) end)
            task.wait(0.25)
        end
        nota("Farmeo de caramelos terminado.")
    end)
    nota("Farmeando caramelos del carnaval...")
end)

secV("Pruebas")
local bElegir = btnV("Ítem: " .. ITEMS[1].t, 26)
conectar(bElegir.MouseButton1Click, function()
    idxPrueba = (idxPrueba % #ITEMS) + 1
    bElegir.Text = "Ítem: " .. ITEMS[idxPrueba].t
end)
local bContar = btnV("Contar en el mapa el ítem elegido", 28)
conectar(bContar.MouseButton1Click, function()
    local def = ITEMS[idxPrueba]
    nota("En el mapa hay " .. contarEnMapa(def) .. " " .. def.t .. " reales ahora.")
end)
local bProbar = btnV("Traer 1 aquí y revisar su prompt", 32)
conectar(bProbar.MouseButton1Click, function()
    if generando.activo then generando.cancelar = true end
    local def = ITEMS[idxPrueba]
    local r = hrp()
    if not r then return end
    local pool = candidatos(def, nil)
    if #pool == 0 then
        nota("No hay " .. def.t .. " reales en el mapa ahora.")
        return
    end
    local item = pool[1]
    local posiciones, frente = posicionesFila(r, 1)
    nota("Trayendo 1 " .. item.Name .. "...")
    task.spawn(function()
        local ok = traerItem(item, posiciones[1], frente)
        local prompts = 0
        for _, d in ipairs(item:GetDescendants()) do
            if d:IsA("ProximityPrompt") and d.Enabled then prompts = prompts + 1 end
        end
        print("[VS99] traido:", item.Name, "ok:", ok, "prompts activos:", prompts)
        nota(ok and ("Llegó " .. item.Name .. " · prompts activos: " .. prompts
            .. ". Tócalo para comer/guardar.")
            or ("No pude traer " .. item.Name .. "."))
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
    if sp then ir(sp.Position) else nota("No encontré spawn.") end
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
local clonesBorrados = limpiarClonesViejos()
if clonesBorrados > 0 then
    nota("v23 · borré " .. clonesBorrados
        .. " clones falsos de la v12. Ahora todo es real: escribe la cantidad y toca el ítem.")
else
    nota("v23 · sin spam rojo, aviso completo y todo en paralelo.")
end
print("[VS99] v23 cargado")
