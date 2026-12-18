--=============================================================
--  VENICE SHOP · 99 NIGHTS · v64 · Delta
--
--  NUEVO v64 · REVISION COMPLETA DE REMOTES:
--   · Enumera TODOS los remotes con ruta, clase y carpeta.
--   · Clasificacion automatica por funcion (arrastre, dia,
--     revivir, chat, daño, spawn, plantar, ping...).
--   · PRUEBA FUNCIONAL: mueve un item real para detectar los
--     remotes de arrastre, mira el HUD para el del dia y prueba
--     contra un cuerpo para el de revivir.
--   · Asignacion manual tocando cualquier remote de la lista.
--=============================================================

print("[VS99] v64 · archivo iniciado")

if getgenv().VS99 then pcall(function() getgenv().VS99:Destroy() end) end

local Players = game:GetService("Players")
local RS      = game:GetService("ReplicatedStorage")
local UIS     = game:GetService("UserInputService")
local Run     = game:GetService("RunService")
local VU      = game:GetService("VirtualUser")
local TS      = game:GetService("TweenService")
local SS      = game:GetService("SoundService")
local lp      = Players.LocalPlayer
local CG      = nil
pcall(function() CG = game:GetService("CoreGui") end)

local S = { god = true, hambre = false, infJmp = false,
            speed = 16, cantidad = 20, revivir = true, defensa = true,
            marcoChat = true, sonido = true, negroSeg = 6,
            verificado = true, cabeza = false, dias = 100 }
local MAX_POR_FILA, ESPACIADO, DISTANCIA = 25, 2.5, 6
local TOTAL_PESTANAS = 8

local ROLES = { ini = nil, fin = nil, dia = nil, revivir = nil }
local remotesListados, seleccionado = {}, nil

local fila = { clave = nil, objetivo = 0, items = {} }
local cacheDestino, cacheItems, cacheRemotes, cacheRemotesT = {}, nil, nil, 0
local generando = { activo = false, cancelar = false }
local conexiones, botonesItems = {}, {}
local cajaCantidad, actualizarEstado, etiquetaDia, etiquetaRol
local cacheNombres = {}
local ultimoRevivir = {}
local remotesDiaBuenos = {}

local nota, registrar

local function conectar(senal, fn)
    local c = senal:Connect(fn)
    table.insert(conexiones, c)
    return c
end

local function llamar(fn, ...)
    if type(fn) ~= "function" then
        nota("Modulo no cargado todavia.")
        return
    end
    local ok, err = pcall(fn, ...)
    if not ok then
        print("[VS99] error:", err)
        nota("Error. Mira la consola (F9).")
    end
end

--------------------------------------------------------------- GUI BASE
local gui = Instance.new("ScreenGui")
gui.Name = "VS99"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
if CG then pcall(function() gui.Parent = CG end) end
if not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end
getgenv().VS99 = gui

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(272, 460)
main.Position = UDim2.new(1, -284, 0, 44)
main.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
main.BorderSizePixel = 0; main.Active = true; main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local borde = Instance.new("UIStroke", main)
borde.Color = Color3.fromRGB(60, 130, 255); borde.Thickness = 1.5

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 26); title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1; title.Font = Enum.Font.GothamBold
title.TextSize = 12; title.TextColor3 = Color3.fromRGB(120, 175, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Active = true
title.Text = "VENICE SHOP v64"; title.Parent = main

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(24, 22); close.Position = UDim2.new(1, -32, 0, 3)
close.BackgroundColor3 = Color3.fromRGB(40, 40, 48); close.Text = "X"
close.TextColor3 = Color3.fromRGB(255, 255, 255); close.Font = Enum.Font.GothamBold
close.TextSize = 11; close.Parent = main
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)
conectar(close.MouseButton1Click, function() gui:Destroy() end)

local barra = Instance.new("Frame")
barra.Size = UDim2.new(1, -16, 0, 24); barra.Position = UDim2.fromOffset(8, 28)
barra.BackgroundTransparency = 1; barra.Parent = main
local blay = Instance.new("UIListLayout", barra)
blay.FillDirection = Enum.FillDirection.Horizontal
blay.Padding = UDim.new(0, 2)

local area = Instance.new("Frame")
area.Size = UDim2.new(1, -10, 1, -112); area.Position = UDim2.fromOffset(5, 54)
area.BackgroundTransparency = 1; area.ClipsDescendants = true; area.Parent = main

local notaLabel = Instance.new("TextLabel")
notaLabel.Size = UDim2.new(1, -16, 0, 52); notaLabel.Position = UDim2.new(0, 8, 1, -54)
notaLabel.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
notaLabel.BackgroundTransparency = 0.15; notaLabel.Font = Enum.Font.Gotham
notaLabel.TextSize = 11; notaLabel.TextWrapped = true
notaLabel.TextYAlignment = Enum.TextYAlignment.Center
notaLabel.TextColor3 = Color3.fromRGB(165, 165, 175)
notaLabel.Visible = false; notaLabel.Parent = main

local notaToken = 0
local registro = {}
local etiquetaTerminal

registrar = function(t)
    t = tostring(t)
    table.insert(registro, os.date("%H:%M:%S") .. "  " .. t)
    if #registro > 60 then table.remove(registro, 1) end
    if etiquetaTerminal then etiquetaTerminal.Text = table.concat(registro, "\n") end
    print("[VS99]", t)
end

nota = function(t)
    registrar(t)
    if not gui.Parent then return end
    notaToken = notaToken + 1
    local mi = notaToken
    notaLabel.Text = t
    notaLabel.Visible = true
    task.delay(7, function()
        if notaToken == mi and notaLabel.Parent then notaLabel.Visible = false end
    end)
end

--------------------------------------------------------------- FORWARD DECLS
local carpetaItems, sueloDebajo, candidatos, contarEnMapa, buscarDestino
local fijarCantidad, posicionesFila, posicionModelo, distXZ, coincide
local remotesArrastre, refItem, limpiarClonesViejos, moverItem, llego
local traerLote, traerRapido, recogerItem, recogerLote, contarMochila
local promptDe, dispararPrompt, abrirCofresCargados
local buscarHerramienta, equiparHerramienta, danar, arbolesCargados
local modelosCerca, generarSegunTipo, ponerEnFila, ponerItems, ponerInventario
local talarTodos
local estadoJugador, buscarCuerpo, muertosDelServidor, medicinas, asegurarMedicina
local equiparMedicina, revivirUno, revivirTodos, cultistasCerca
local generarArma, defenderFogata, curar, restaurarVida, tomarTurno
local volcar, copiar, PG, cartelVisible, conexionesCliente
local mandarChat, golpeSonoro, pantallaNegra, letrasGigantes, alarma
local abrirTodosLosCofres, soltarCajas, plantarBosque, forzarCiclo
local estallidoUniversal, modoEpico, anunciar
local handlerAdmin, scriptSistema, dispararAdminEvent
local pingATodos, espantarMurcielagos, volcarAdmin, espiarScript
local instantaneaTodo, nuevosTextos, dispararManual
local mostrarSistema, canalSistema, carpetaAdmin, fuegoAdmin
local listaComandos, volcarEnums, probarComandos, enumAdmin
local barridoRemotes, forzarLocal, carpetaEnums, formatosComando
local volcarTodo, buscarNombres, ponerExacto, ponerVerificado, limpiarBadges
local probarLista, avalancha
local forzarDias, fijarDia, valoresDia, remotesTiempo, irAJugador
local actualizarListaJugadores, desatascarme, reaparecer
local leerDiaHUD, probarRemotesDia, volcarRemotes, buscarRemotePorNombre
local escanearRemotes, probarRemotesArrastre, probarRemotesRevivir
local asignarRol, pintarListaRemotes, revisarTodo

local ITEMS = {
    { k = "spear", t = "LANZA", g = "ARMAS", p = { "Spear" } },
    { k = "hacha_fuerte", t = "HACHA FUERTE", g = "ARMAS", p = { "Strong Axe" } },
    { k = "guadana", t = "GUADANA VAMPIRO", g = "ARMAS", p = { "Vampire Scythe" } },
    { k = "escudo", t = "ESCUDO ANTIMOTIN", g = "ARMAS", p = { "Riot Shield" } },
    { k = "lanza_abeja", t = "LANZA DE ABEJA", g = "ARMAS", p = { "Bee Stinger Spear" } },
    { k = "martillo", t = "MARTILLO", g = "ARMAS", p = { "Hammer" } },
    { k = "antorcha", t = "ANTORCHA", g = "ARMAS", p = { "Torch" } },
    { k = "pistola", t = "REVOLVER", g = "ARMAS", p = { "Revolver" } },
    { k = "rifle", t = "RIFLE", g = "ARMAS", p = { "Rifle" } },
    { k = "escopeta", t = "ESCOPETA", g = "ARMAS",
      p = { "Tactical Shotgun", "Shotgun" } },
    { k = "alienigena", t = "RAY GUN", g = "ARMAS", p = { "Ray Gun", "Raygun" } },
    { k = "canon", t = "CANON LASER", g = "ARMAS", p = { "Laser Cannon" } },
    { k = "espada", t = "ESPADA LASER", g = "ARMAS", p = { "Laser Sword" } },

    { k = "mun_rev", t = "MUNICION REVOLVER", g = "MUNICION",
      p = { "Revolver Ammo" } },
    { k = "mun_rifle", t = "MUNICION RIFLE", g = "MUNICION",
      p = { "Rifle Ammo" } },
    { k = "mun_esc", t = "MUNICION ESCUPETA", g = "MUNICION",
      p = { "Shotgun Ammo" } },
    { k = "mun_exp_rev", t = "BALAS EXPLOSIVAS REVOLVER", g = "MUNICION",
      p = { "EXPLOSIVE REVOLVER ROUNDS" } },
    { k = "mun_exp_rifle", t = "BALAS EXPLOSIVAS RIFLE", g = "MUNICION",
      p = { "EXPLOSIVE RIFLE ROUNDS" } },

    { k = "morsel", t = "CARNE CRUDA", g = "COMIDA", comestible = true,
      p = { "Morsel" } },
    { k = "steak", t = "FILETE", g = "COMIDA", comestible = true,
      p = { "Steak" } },
    { k = "berry", t = "BAYA", g = "COMIDA", comestible = true,
      p = { "Berry" } },
    { k = "carrot", t = "ZANAHORIA", g = "COMIDA", comestible = true,
      p = { "Carrot" } },
    { k = "mackerel", t = "CABALLA", g = "COMIDA", comestible = true,
      p = { "Mackerel" } },
    { k = "dripleaf", t = "DRIPLEAF", g = "COMIDA", comestible = true,
      p = { "Dripleaf" } },
    { k = "moonflower", t = "FLOR DE LUNA", g = "COMIDA", comestible = true,
      p = { "Moonflower" } },
    { k = "stareweed", t = "STAREWEED", g = "COMIDA", comestible = true,
      p = { "Stareweed" } },
    { k = "cavevine", t = "ENREDADERA DE CUEVA", g = "COMIDA", comestible = true,
      p = { "Cave Vine" } },
    { k = "mandrake", t = "MANDRAKE", g = "COMIDA", comestible = true,
      p = { "Mandrake" } },
    { k = "cookie", t = "GALLETA", g = "COMIDA", comestible = true,
      p = { "Cookie" } },
    { k = "milk", t = "LECHE", g = "COMIDA", comestible = true,
      p = { "Milk" } },
    { k = "apple", t = "MANZANA", g = "COMIDA", comestible = true,
      p = { "Apple" } },
    { k = "chowder", t = "SOPA DE MARISCO", g = "COMIDA", comestible = true,
      p = { "Seafood Chowder" } },
    { k = "honey", t = "TARRO DE MIEL", g = "COMIDA", comestible = true,
      p = { "Jar o' Honey" } },

    { k = "log", t = "TRONCO", g = "RECURSOS", p = { "Log" } },
    { k = "coal", t = "CARBON", g = "RECURSOS", p = { "Coal" } },
    { k = "sheet", t = "CHAPA", g = "RECURSOS", p = { "Sheet Metal" } },
    { k = "bolt", t = "PERNO", g = "RECURSOS", p = { "Bolt" } },
    { k = "fuel", t = "BIDON DE COMBUSTIBLE", g = "RECURSOS",
      p = { "Fuel Canister" } },
    { k = "radio", t = "RADIO VIEJA", g = "RECURSOS", p = { "Old Radio" } },
    { k = "engine", t = "MOTOR VIEJO", g = "RECURSOS", p = { "Old Car Engine" } },
    { k = "bone", t = "HUESO", g = "RECURSOS", p = { "Bone" } },
    { k = "bigbone", t = "HUESO GRANDE", g = "RECURSOS", p = { "Big Bones" } },
    { k = "stone", t = "PIEDRA", g = "RECURSOS", p = { "Stone" } },
    { k = "copper", t = "COBRE", g = "RECURSOS", p = { "Copper" } },
    { k = "gem", t = "GEMA", g = "RECURSOS", p = { "Gem" } },
    { k = "crystal", t = "CRISTAL", g = "RECURSOS", p = { "Light Crystal" } },
    { k = "coin", t = "MONEDA MUSGOSA", g = "RECURSOS", p = { "Mossy Coin" } },
    { k = "scrap", t = "CHATARRA", g = "RECURSOS", p = { "Scrap" } },

    { k = "sack", t = "SACO VIEJO", g = "CONTENEDORES", p = { "Old Sack" } },
    { k = "bigsack", t = "SACO GRANDE", g = "CONTENEDORES", p = { "Big Sack" } },
    { k = "crate", t = "CAJA", g = "CONTENEDORES", p = { "Crate" } },
    { k = "supply", t = "CAJA DE SUMINISTROS", g = "CONTENEDORES",
      p = { "Supply Crate" } },
    { k = "itemcrate", t = "CAJA DE OBJETOS", g = "CONTENEDORES",
      p = { "Item Crate" } },
    { k = "chest", t = "COFRE", g = "CONTENEDORES",
      p = { "Item Chest", "Item Chest4", "Item Chest5", "StoneChest1" } },

    { k = "rod", t = "CANA DE PESCAR", g = "HERRAMIENTAS", p = { "Old Rod" } },
    { k = "flute", t = "FLAUTA DE DOMAR", g = "HERRAMIENTAS",
      p = { "Old Taming Flute" } },
    { k = "flashlight", t = "LINTERNA", g = "HERRAMIENTAS",
      p = { "Old Flashlight" } },
    { k = "bandage", t = "VENDA", g = "HERRAMIENTAS", p = { "Bandage" } },
    { k = "axe", t = "HACHA", g = "HERRAMIENTAS", p = { "Axe", "Chainsaw" } },
    { k = "sapling", t = "BROTE", g = "HERRAMIENTAS", p = { "Sapling" } },

    { k = "cultgem", t = "GEMA DE CULTISTA", g = "ESPECIALES",
      p = { "Cultist Gem" } },
    { k = "trim", t = "KIT DE ARMADURA", g = "ESPECIALES",
      p = { "Armor Trim Kit" } },
    { k = "cloak", t = "CAPA VAMPIRO", g = "ESPECIALES",
      p = { "Vampire Cloak" } },
    { k = "beenade", t = "GRANADA DE ABEJAS", g = "ESPECIALES",
      p = { "Honey Beenade" } },
    { k = "poop", t = "CACA DE RENO", g = "ESPECIALES",
      p = { "Reindeer Poop" } },
}

local COMANDOS_MENSAJE = {
    "say", "announce", "announcement", "message", "msg", "m", "hint",
    "notify", "broadcast", "system", "admin", "global", "alert",
    "announceall", "sendmessage", "servermessage", "sysmsg", "chat", "all",
}

-- clasificador de remotes por funcion
local CLASES = {
    { clave = "arrastre_ini", t = "INICIO ARRASTRE",
      p = { "startdraggingitem", "requeststartdrag", "startdrag", "begindrag",
            "dragstart", "requestdrag", "startdragging", "requestcarry",
            "startcarry", "startcarrying", "grab", "pickup", "hold" } },
    { clave = "arrastre_fin", t = "FIN ARRASTRE",
      p = { "stopdraggingitem", "releasedraggingitem", "stopdrag", "enddrag",
            "dragend", "stopdragging", "releasedrag", "dropitem", "letgo",
            "stopcarry", "releasecarry" } },
    { clave = "dia", t = "DIA/NOCHE",
      p = { "skipnight", "skipday", "nightskip", "dayskip", "advance",
            "nextday", "sleep", "dormir", "cycle", "ciclo", "time", "clock",
            "night", "day" } },
    { clave = "revivir", t = "REVIVIR",
      p = { "revive", "revivir", "healplayer", "rescue", "resucitar" } },
    { clave = "chat", t = "CHAT/ANUNCIO",
      p = { "message", "chat", "announce", "broadcast", "say", "notify" } },
    { clave = "dano", t = "DAÑO",
      p = { "damage", "hit", "attack", "tool" } },
    { clave = "spawn", t = "SPAWN/CAJA",
      p = { "supply", "spawn", "crate", "drop" } },
    { clave = "plantar", t = "PLANTAR",
      p = { "plant", "seed", "sapling" } },
    { clave = "ping", t = "PING",
      p = { "ping", "marker", "waypoint" } },
    { clave = "bats", t = "MURCIELAGOS",
      p = { "bat", "murcielago" } },
    { clave = "cofre", t = "COFRE",
      p = { "chest", "cofre", "open" } },
}

local function clasificar(nombre)
    local n = (nombre or ""):lower()
    local out = {}
    for _, c in ipairs(CLASES) do
        for _, pat in ipairs(c.p) do
            if n:find(pat, 1, true) then
                table.insert(out, c.t)
                break
            end
        end
    end
    return out
end

--------------------------------------------------------------- TODO PROTEGIDO
local okTodo, errTodo = pcall(function()

    local drag, inicioArrastre
    conectar(title.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.Touch
            or i.UserInputType == Enum.UserInputType.MouseButton1 then
            drag, inicioArrastre = true, i.Position
        end
    end)
    conectar(UIS.InputChanged, function(i)
        if drag and (i.UserInputType == Enum.UserInputType.Touch
            or i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - inicioArrastre
            main.Position = UDim2.new(main.Position.X.Scale,
                main.Position.X.Offset + d.X,
                main.Position.Y.Scale, main.Position.Y.Offset + d.Y)
            inicioArrastre = i.Position
        end
    end)
    conectar(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.Touch
            or i.UserInputType == Enum.UserInputType.MouseButton1 then
            drag = false
        end
    end)

    local pestanas = {}
    local activarPestana

    local function crearPestana(nombre)
        local tb = Instance.new("TextButton")
        tb.Size = UDim2.new(1 / TOTAL_PESTANAS, -3, 1, 0)
        tb.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
        tb.Text = nombre; tb.TextColor3 = Color3.fromRGB(180, 180, 190)
        tb.Font = Enum.Font.GothamBold; tb.TextSize = 8; tb.Parent = barra
        Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 6)

        local f = Instance.new("ScrollingFrame")
        f.Size = UDim2.new(1, 0, 1, 0); f.BackgroundTransparency = 1
        f.ScrollBarThickness = 6
        f.ScrollBarImageColor3 = Color3.fromRGB(70, 110, 200)
        f.ScrollingDirection = Enum.ScrollingDirection.Y
        f.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
        f.CanvasSize = UDim2.new(0, 0, 0, 0)
        f.AutomaticCanvasSize = Enum.AutomaticSize.Y
        f.ClipsDescendants = true; f.Visible = false; f.Parent = area

        local ty = 2
        local function sec(t)
            local l = Instance.new("TextLabel")
            l.Size = UDim2.new(1, -20, 0, 14); l.Position = UDim2.fromOffset(8, ty)
            l.BackgroundTransparency = 1; l.Font = Enum.Font.GothamBold
            l.TextSize = 9; l.TextXAlignment = Enum.TextXAlignment.Left
            l.TextColor3 = Color3.fromRGB(88, 88, 98); l.Text = string.upper(t)
            l.Parent = f
            ty = ty + 16
            return l
        end
        local function btn(t, h)
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(1, -22, 0, h or 28)
            b.Position = UDim2.fromOffset(8, ty)
            b.BackgroundColor3 = Color3.fromRGB(31, 31, 39); b.Text = t
            b.TextColor3 = Color3.fromRGB(225, 225, 235)
            b.Font = Enum.Font.GothamMedium
            b.TextSize = 11; b.TextWrapped = true; b.Parent = f
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
            ty = ty + (h or 28) + 5
            return b
        end
        local function caja(etiqueta, valor, tipoTexto)
            local l = Instance.new("TextLabel")
            l.Size = UDim2.new(0.55, -8, 0, 30)
            l.Position = UDim2.fromOffset(8, ty)
            l.BackgroundTransparency = 1; l.Font = Enum.Font.GothamMedium
            l.TextSize = 11; l.TextXAlignment = Enum.TextXAlignment.Left
            l.TextColor3 = Color3.fromRGB(225, 225, 235); l.Text = etiqueta
            l.Parent = f
            local box = Instance.new("TextBox")
            box.Size = UDim2.new(0.45, -14, 0, 30)
            box.Position = UDim2.new(0.55, 4, 0, ty)
            box.BackgroundColor3 = Color3.fromRGB(31, 31, 39)
            box.TextColor3 = Color3.fromRGB(255, 255, 255)
            box.Font = Enum.Font.GothamBold; box.TextSize = 14
            box.Text = valor; box.PlaceholderText = valor
            box.ClearTextOnFocus = false; box.Parent = f
            pcall(function()
                box.TextInputType = tipoTexto or Enum.TextInputType.Number
            end)
            Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)
            local b2 = Instance.new("UIStroke", box)
            b2.Color = Color3.fromRGB(60, 130, 255); b2.Thickness = 1
            ty = ty + 35
            return box
        end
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
        local function donde()
            return ty
        end
        conectar(tb.MouseButton1Click, function() activarPestana(nombre) end)
        pestanas[nombre] = { b = tb, f = f }
        return sec, btn, caja, filaBotones, donde
    end

    activarPestana = function(nombre)
        for n, p in pairs(pestanas) do
            local activa = (n == nombre)
            p.f.Visible = activa
            p.b.BackgroundColor3 = activa and Color3.fromRGB(45, 95, 190)
                or Color3.fromRGB(30, 30, 38)
            p.b.TextColor3 = activa and Color3.fromRGB(255, 255, 255)
                or Color3.fromRGB(180, 180, 190)
        end
        if nombre == "TP" and actualizarListaJugadores then
            pcall(actualizarListaJugadores)
        end
    end

    local function pintar(b, on)
        b.BackgroundColor3 = on and Color3.fromRGB(30, 105, 60)
            or Color3.fromRGB(31, 31, 39)
        b.TextColor3 = on and Color3.fromRGB(140, 255, 180)
            or Color3.fromRGB(225, 225, 235)
    end
    local function toggle(n, k, b)
        S[k] = not S[k]; pintar(b, S[k])
        b.Text = n .. ": " .. (S[k] and "ON" or "OFF")
    end

    ------------------------------------------------------------- ITEMS
    local secL, btnL, cajaL, filaL = crearPestana("Items")
    local estado = secL("arrastre: --")
    actualizarEstado = function()
        local ini, fin = remotesArrastre and remotesArrastre()
        local ok = ini ~= nil
        estado.Text = ok
            and ("ARRASTRE OK: " .. ini.Name .. (fin and (" / " .. fin.Name) or ""))
            or "SIN ARRASTRE: uso inventario"
        estado.TextColor3 = ok and Color3.fromRGB(80, 200, 120)
            or Color3.fromRGB(230, 190, 90)
        if etiquetaRol then
            etiquetaRol.Text = "Roles | ini: " .. (ROLES.ini and ROLES.ini.Name or "-")
                .. " | fin: " .. (ROLES.fin and ROLES.fin.Name or "-")
                .. " | dia: " .. (ROLES.dia and ROLES.dia.Name or "-")
                .. " | rev: " .. (ROLES.revivir and ROLES.revivir.Name or "-")
        end
    end
    local aviso = btnL("Si no hay arrastre, recoge al instante en la mochila", 40)
    pintar(aviso, true)

    secL("Cantidad exacta por toque (sin limite)")
    cajaCantidad = cajaL("Cantidad", tostring(S.cantidad))
    conectar(cajaCantidad.FocusLost, function()
        llamar(fijarCantidad, cajaCantidad.Text, true)
    end)
    filaL({ "1", "10", "20", "50", "100", "200" },
        function(et) llamar(fijarCantidad, et, true) end)

    local grupoActual
    for _, def in ipairs(ITEMS) do
        if def.g ~= grupoActual then
            grupoActual = def.g
            secL(grupoActual)
        end
        local b = btnL("PONER " .. S.cantidad .. " " .. def.t)
        botonesItems[def.k] = { boton = b, titulo = def.t }
        conectar(b.MouseButton1Click, function() llamar(ponerItems, def) end)
    end

    secL("Utilidades")
    local bCancelar = btnL("CANCELAR lo que estoy poniendo", 28)
    conectar(bCancelar.MouseButton1Click, function()
        if generando.activo then
            generando.cancelar = true
            nota("Cancelando...")
        else
            nota("No estoy poniendo nada.")
        end
    end)
    local bTalar = btnL("TALAR TODOS LOS ARBOLES (mucha madera)", 36)
    conectar(bTalar.MouseButton1Click, function() llamar(talarTodos) end)
    local bOlvidar = btnL("Olvidar fila actual (traer de cero)", 28)
    conectar(bOlvidar.MouseButton1Click, function()
        fila = { clave = nil, objetivo = 0, items = {} }
        nota("Fila olvidada.")
    end)

    ------------------------------------------------------------- VIDA
    local secS, btnS = crearPestana("Vida")
    secS("Supervivencia")
    local bGod = btnS("Nunca morir: ON")
    pintar(bGod, true)
    conectar(bGod.MouseButton1Click, function()
        toggle("Nunca morir", "god", bGod)
        local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if S.god then
            if h then
                pcall(function()
                    h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                end)
            end
            llamar(curar)
        else
            llamar(restaurarVida)
        end
    end)
    local bCurar = btnS("Curarme ya (lleno)", 28)
    conectar(bCurar.MouseButton1Click, function()
        llamar(curar); task.wait(0.1); llamar(curar)
        local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        nota(h and ("Vida: " .. math.floor(h.Health) .. "/"
            .. math.floor(h.MaxHealth)) or "Sin personaje.")
    end)
    local bHambre = btnS("Hambre congelada: OFF")
    conectar(bHambre.MouseButton1Click, function()
        toggle("Hambre congelada", "hambre", bHambre)
    end)
    local bJump = btnS("Salto infinito: OFF")
    conectar(bJump.MouseButton1Click, function()
        toggle("Salto infinito", "infJmp", bJump)
    end)

    secS("Revivir a todos los del servidor")
    local bRevAuto = btnS("Revivir si mueren: ON")
    pintar(bRevAuto, true)
    conectar(bRevAuto.MouseButton1Click, function()
        toggle("Revivir si mueren", "revivir", bRevAuto)
    end)
    local bRevAhora = btnS("Revivir a todos ahora", 32)
    conectar(bRevAhora.MouseButton1Click, function() llamar(revivirTodos, true) end)
    local bRevUno = btnS("Revivir al mas cercano", 28)
    conectar(bRevUno.MouseButton1Click, function()
        llamar(function()
            local lista = muertosDelServidor()
            if #lista == 0 then nota("Nadie muerto.") return end
            local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
            table.sort(lista, function(a, b)
                local ca = buscarCuerpo(a); local cb = buscarCuerpo(b)
                local pa = ca and ca:FindFirstChild("HumanoidRootPart")
                local pb = cb and cb:FindFirstChild("HumanoidRootPart")
                if not r or not pa or not pb then return false end
                return distXZ(pa.Position, r.Position) < distXZ(pb.Position, r.Position)
            end)
            task.spawn(function()
                nota(revivirUno(lista[1]) and ("Revivi a " .. lista[1].Name)
                    or ("No pude revivir a " .. lista[1].Name))
            end)
        end)
    end)
    local bMed = btnS("Conseguir vendas del mapa", 28)
    conectar(bMed.MouseButton1Click, function()
        llamar(function()
            local n = asegurarMedicina(3)
            nota(n > 0 and ("Vendas en inventario: " .. n)
                or "No hay vendas en el mapa.")
        end)
    end)

    secS("Defensa de la fogata (cultistas)")
    local bDefensa = btnS("Defender la fogata: ON")
    pintar(bDefensa, true)
    conectar(bDefensa.MouseButton1Click, function()
        toggle("Defender la fogata", "defensa", bDefensa)
    end)
    local bArmas = btnS("Generar armas ahora", 36)
    conectar(bArmas.MouseButton1Click, function()
        llamar(function()
            local tool, def = generarArma()
            nota(tool and ("Arma lista: " .. def.t .. ".")
                or "No salio arma. Usa PONER RAY GUN o GUADANA.")
        end)
    end)

    secS("Velocidad")
    local bSpeed = btnS("Velocidad: 16")
    conectar(bSpeed.MouseButton1Click, function()
        S.speed = (S.speed >= 800) and 16
            or (S.speed < 60 and S.speed + 44 or S.speed * 2)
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

    ------------------------------------------------------------- DIAS
    local secD, btnD, cajaD, filaD = crearPestana("Dias")
    secD("Avance instantaneo de dias")
    etiquetaDia = btnD("Dia actual: ?", 26)
    pintar(etiquetaDia, true)
    conectar(etiquetaDia.MouseButton1Click, function()
        llamar(function()
            local d = leerDiaHUD()
            nota(d and ("Dia leido en pantalla: " .. d)
                or "No encuentro el contador de dia en pantalla.")
        end)
    end)

    secD("Cuantos dias quieres avanzar")
    local cajaDias = cajaD("Dias", tostring(S.dias))
    conectar(cajaDias.FocusLost, function()
        S.dias = math.max(1, math.floor(tonumber(cajaDias.Text) or 100))
        cajaDias.Text = tostring(S.dias)
        nota("Dias a avanzar: " .. S.dias)
    end)
    filaD({ "1", "10", "50", "100", "500", "1000" }, function(et)
        cajaDias.Text = et
        S.dias = tonumber(et) or 100
        llamar(forzarDias, S.dias)
    end)

    local bAvanzar = btnD("AVANZAR esos dias AHORA (instantaneo)", 40)
    pintar(bAvanzar, true)
    conectar(bAvanzar.MouseButton1Click, function()
        llamar(forzarDias, cajaDias.Text)
    end)

    secD("Fijar el dia exacto (sin sumar)")
    local cajaFijar = cajaD("Dia exacto", "100")
    local bFijar = btnD("PONER ese dia exacto", 32)
    conectar(bFijar.MouseButton1Click, function()
        llamar(fijarDia, cajaFijar.Text)
    end)

    secD("Diagnostico del tiempo")
    local bProbarDias = btnD("PROBAR remotes hasta dar con el del dia", 40)
    pintar(bProbarDias, true)
    conectar(bProbarDias.MouseButton1Click, function()
        llamar(function()
            local ok, total = probarRemotesDia(false)
            nota(#ok > 0 and ("Encontre " .. #ok .. " remote(s) que avanzan el dia.")
                or ("Probados " .. total .. ", ninguno avanzo el dia."))
        end)
    end)
    local bVerRemotes = btnD("Revisar TODOS los remotes (Server)", 30)
    conectar(bVerRemotes.MouseButton1Click, function() activarPestana("Server") end)

    ------------------------------------------------------------- SCAN
    local secC, btnC, cajaC, filaC, dondeC = crearPestana("Scan")
    secC("Perfil verificado (insignia local)")
    local bVerif = btnC("Perfil verificado: ON", 34)
    pintar(bVerif, true)
    conectar(bVerif.MouseButton1Click, function()
        S.verificado = not S.verificado
        pintar(bVerif, S.verificado)
        bVerif.Text = "Perfil verificado: " .. (S.verificado and "ON" or "OFF")
        llamar(limpiarBadges)
        llamar(ponerVerificado)
        nota(S.verificado and "Insignia puesta en la lista de personas."
            or "Insignia quitada.")
    end)
    local bCabeza = btnC("Badge sobre mi cabeza: OFF", 28)
    conectar(bCabeza.MouseButton1Click, function()
        S.cabeza = not S.cabeza
        pintar(bCabeza, S.cabeza)
        bCabeza.Text = "Badge sobre mi cabeza: " .. (S.cabeza and "ON" or "OFF")
        llamar(limpiarBadges)
        llamar(ponerVerificado)
    end)
    local bComprobar = btnC("Comprobar lista de personas", 26)
    conectar(bComprobar.MouseButton1Click, function()
        llamar(function() nota(probarLista()) end)
    end)
    local cajaNombre = cajaC("Nombre", "ADMIN", Enum.TextInputType.Default)
    local bNombre = btnC("Aplicar ese nombre visible", 28)
    conectar(bNombre.MouseButton1Click, function()
        local n = cajaNombre.Text
        if not n or n == "" then
            nota("Escribe un nombre.")
            return
        end
        local ok = pcall(function() lp.DisplayName = n end)
        nota(ok and ("Nombre local: " .. n)
            or "Este executor no deja cambiar el nombre.")
        llamar(ponerVerificado)
    end)

    secC("Detector de nombres reales")
    local bVolcar = btnC("VOLCAR TODO (mapa + items + menus)", 46)
    pintar(bVolcar, true)
    conectar(bVolcar.MouseButton1Click, function() llamar(volcarTodo) end)
    local cajaBuscar = cajaC("Buscar", "ray", Enum.TextInputType.Default)
    local bBuscar = btnC("BUSCAR nombre real", 32)
    conectar(bBuscar.MouseButton1Click, function()
        llamar(buscarNombres, cajaBuscar.Text)
    end)
    filaC({ "ray", "scythe", "ammo", "gem", "axe", "log" }, function(et)
        cajaBuscar.Text = et
        llamar(buscarNombres, et)
    end)
    local cajaExacto = cajaC("Nombre exacto", "", Enum.TextInputType.Default)
    local bExacto = btnC("PONER la cantidad de ese nombre", 32)
    conectar(bExacto.MouseButton1Click, function()
        llamar(ponerExacto, cajaExacto.Text)
    end)

    secC("Resultados (toca uno para ponerlo)")
    local contenedor = Instance.new("Frame")
    contenedor.Position = UDim2.fromOffset(8, dondeC())
    contenedor.Size = UDim2.new(1, -22, 0, 0)
    contenedor.AutomaticSize = Enum.AutomaticSize.Y
    contenedor.BackgroundTransparency = 1
    contenedor.Parent = pestanas["Scan"].f
    Instance.new("UIListLayout", contenedor).Padding = UDim.new(0, 4)

    ------------------------------------------------------------- ADMIN
    local secA, btnA, cajaA = crearPestana("Admin")
    secA("Mensaje del anuncio")
    local cajaAnuncio = cajaA("Texto", "Un admin se ha unido al juego",
        Enum.TextInputType.Default)
    for _, atajo in ipairs({
        "Un admin se ha unido al juego",
        "Evento en la fogata, vengan todos",
        "Admin: diamantes en la fogata",
    }) do
        local bAtajo = btnA(atajo, 26)
        conectar(bAtajo.MouseButton1Click, function() cajaAnuncio.Text = atajo end)
    end

    secA("Envio real (esto es lo que lo hace global)")
    local bAvalancha = btnA("AVALANCHA MASIVA · 19 comandos al servidor + local", 46)
    pintar(bAvalancha, true)
    conectar(bAvalancha.MouseButton1Click, function()
        llamar(avalancha, cajaAnuncio.Text)
    end)
    local bGlobal = btnA("ADMIN GLOBAL simple (servidor + local)", 36)
    conectar(bGlobal.MouseButton1Click, function()
        llamar(function()
            nota(dispararAdminEvent(cajaAnuncio.Text)
                and "AdminEvent disparado." or "No encontre AdminEvent.")
        end)
    end)
    local bBarrido = btnA("BARRIDO · remotes de chat", 34)
    conectar(bBarrido.MouseButton1Click, function()
        llamar(function()
            nota("Barrido a " .. barridoRemotes(cajaAnuncio.Text) .. " remotes.")
        end)
    end)
    local bSistema = btnA("Mensaje de sistema con ADMIN (local)", 44)
    conectar(bSistema.MouseButton1Click, function()
        llamar(function()
            nota(mostrarSistema(cajaAnuncio.Text, true)
                and "Sistema enviado (solo tu pantalla)."
                or "No hay canal de sistema.")
        end)
    end)
    local bSistemaPlano = btnA("Mensaje de sistema sin color (local)", 26)
    conectar(bSistemaPlano.MouseButton1Click, function()
        llamar(function()
            nota(mostrarSistema(cajaAnuncio.Text, false)
                and "Sistema enviado." or "No hay canal de sistema.")
        end)
    end)
    local bEpico = btnA("MODO EPICO: servidor + negro + chat + mapa", 44)
    conectar(bEpico.MouseButton1Click, function()
        llamar(modoEpico, cajaAnuncio.Text, true)
    end)

    secA("EnumHandler · carpetas")
    local bEnums = btnA("VOLCAR carpetas Enums", 30)
    pintar(bEnums, true)
    conectar(bEnums.MouseButton1Click, function() llamar(volcarEnums) end)
    local bFormatos = btnA("Escanear CommandFormats", 30)
    conectar(bFormatos.MouseButton1Click, function()
        llamar(function()
            local f = formatosComando()
            nota(#f > 0 and ("Formatos: "
                .. table.concat(f, " | ", 1, math.min(#f, 4)))
                or "CommandFormats vacio.")
        end)
    end)

    secA("Fuerza bruta de argumentos (local)")
    local bMatriz = btnA("PROBAR TODAS LAS FORMAS con el handler", 44)
    pintar(bMatriz, true)
    conectar(bMatriz.MouseButton1Click, function()
        llamar(function()
            nota(probarComandos(cajaAnuncio.Text)
                and "El handler respondio. Mira el Log."
                or "Ninguna forma respondio.")
        end)
    end)
    local bLocal = btnA("Forzar el mensaje solo en mi pantalla", 28)
    conectar(bLocal.MouseButton1Click, function()
        llamar(function()
            nota(forzarLocal(cajaAnuncio.Text) and "Mostrado local."
                or "El handler no respondio.")
        end)
    end)

    secA("Diagnostico")
    local bEspiar = btnA("Espiar conexiones + upvalues de AdminEvent", 36)
    conectar(bEspiar.MouseButton1Click, function() llamar(espiarScript) end)
    local bDump = btnA("Volcar framework + handler", 28)
    conectar(bDump.MouseButton1Click, function() llamar(volcarAdmin) end)
    local bFuego = btnA("FIRE a todos los remotes del framework", 30)
    conectar(bFuego.MouseButton1Click, function()
        llamar(function()
            nota("Disparados " .. fuegoAdmin(cajaAnuncio.Text) .. " remotes.")
        end)
    end)

    secA("Prueba manual de argumentos")
    local cajaArg1 = cajaA("Arg 1", "say", Enum.TextInputType.Default)
    local cajaArg2 = cajaA("Arg 2", "Un admin se ha unido", Enum.TextInputType.Default)
    local bManual = btnA("Ejecutar AdminEvent con esos 2 args", 32)
    conectar(bManual.MouseButton1Click, function()
        llamar(function()
            nota(dispararManual(cajaArg1.Text, cajaArg2.Text)
                and "Salio el mensaje." or "Nada con esos argumentos.")
        end)
    end)

    secA("Universal (lo ve TODO el servidor)")
    local bChat = btnA("Chat a todos con marco", 30)
    conectar(bChat.MouseButton1Click, function()
        llamar(function()
            mandarChat(cajaAnuncio.Text, S.marcoChat)
            nota("Publicado en el chat de todos.")
        end)
    end)
    local bPing = btnA("PING en el mapa para todos", 30)
    conectar(bPing.MouseButton1Click, function()
        llamar(function()
            nota(pingATodos() and "Ping enviado." or "Sin RequestBroadcastPing.")
        end)
    end)
    local bBats = btnA("Espantar murcielagos a todos", 28)
    conectar(bBats.MouseButton1Click, function()
        llamar(function()
            nota(espantarMurcielagos() and "Murcielagos espantados."
                or "Sin el remote.")
        end)
    end)
    local bCofres = btnA("Abrir TODOS los cofres del mapa", 32)
    conectar(bCofres.MouseButton1Click, function()
        nota("Abriendo cofres...")
        llamar(function() task.spawn(abrirTodosLosCofres) end)
    end)
    local bCajas = btnA("Soltar cajas de suministros", 28)
    conectar(bCajas.MouseButton1Click, function()
        llamar(function()
            soltarCajas(3)
            nota("Cajas pedidas.")
        end)
    end)
    local bBosque = btnA("Plantar bosque en circulo", 28)
    conectar(bBosque.MouseButton1Click, function()
        nota("Plantando bosque...")
        llamar(function() task.spawn(plantarBosque) end)
    end)
    local bTodo = btnA("Estallido universal completo", 32)
    conectar(bTodo.MouseButton1Click, function() llamar(estallidoUniversal) end)

    secA("Solo local (tu pantalla)")
    local bNegro = btnA("Pantalla en negro", 28)
    conectar(bNegro.MouseButton1Click, function()
        llamar(function()
            pantallaNegra(S.negroSeg, cajaAnuncio.Text)
            nota("Pantalla en negro " .. S.negroSeg .. " s.")
        end)
    end)
    local bLetras = btnA("Letras gigantes", 28)
    conectar(bLetras.MouseButton1Click, function()
        llamar(letrasGigantes, cajaAnuncio.Text, 4)
    end)
    local bAlarma = btnA("Alarma roja", 26)
    conectar(bAlarma.MouseButton1Click, function() llamar(alarma, 6) end)

    secA("Ajustes")
    local bSeg = btnA("Negro: " .. S.negroSeg .. " s")
    conectar(bSeg.MouseButton1Click, function()
        S.negroSeg = (S.negroSeg >= 30) and 3 or (S.negroSeg + 3)
        bSeg.Text = "Negro: " .. S.negroSeg .. " s"
    end)
    local bMarco = btnA("Marco en el chat: ON")
    pintar(bMarco, true)
    conectar(bMarco.MouseButton1Click, function()
        toggle("Marco en el chat", "marcoChat", bMarco)
    end)

    ------------------------------------------------------------- SERVER
    local secV, btnV, cajaV, filaV, dondeV = crearPestana("Server")
    secV("Anuncio rapido")
    local bAnuncio = btnV("Anunciar: servidor + sistema + chat", 36)
    pintar(bAnuncio, true)
    conectar(bAnuncio.MouseButton1Click, function()
        llamar(anunciar, cajaAnuncio.Text, true, true)
    end)

    secV("Estado")
    etiquetaRol = secV("roles: -")
    etiquetaRol.TextSize = 9
    etiquetaRol.TextWrapped = true
    etiquetaRol.Size = UDim2.new(1, -20, 0, 30)
    etiquetaRol.TextColor3 = Color3.fromRGB(150, 190, 255)
    local bArrastre = btnV("Comprobar arrastre", 26)
    conectar(bArrastre.MouseButton1Click, function()
        llamar(function()
            local ini, fin = remotesArrastre()
            actualizarEstado()
            nota(ini and ("Arrastre OK: " .. ini.Name
                .. (fin and (" / " .. fin.Name) or " (sin fin)"))
                or "No hay remotes de arrastre. Uso inventario.")
        end)
    end)

    secV("REVISION COMPLETA")
    local bRevisar = btnV("REVISAR TODO (lista + prueba de todos)", 46)
    pintar(bRevisar, true)
    conectar(bRevisar.MouseButton1Click, function() llamar(revisarTodo) end)
    local bEscanear = btnV("Escanear y clasificar remotes", 32)
    conectar(bEscanear.MouseButton1Click, function()
        llamar(function()
            local n = escanearRemotes()
            nota(n .. " remotes listados y clasificados.")
        end)
    end)
    local bProbarDrag = btnV("Probar remotes de ARRASTRE (mueve un item)", 36)
    conectar(bProbarDrag.MouseButton1Click, function()
        llamar(function()
            local ok, msg = probarRemotesArrastre()
            nota(ok and ("Arrastre detectado: " .. ok.Name) or (msg or "Nada."))
        end)
    end)
    local bProbarRev = btnV("Probar remotes de REVIVIR", 30)
    conectar(bProbarRev.MouseButton1Click, function()
        llamar(function()
            local ok, msg = probarRemotesRevivir()
            nota(ok and ("Revivir detectado: " .. ok.Name) or (msg or "Nada."))
        end)
    end)
    local bDumpRem = btnV("Volcar TODOS los remotes al Log", 32)
    conectar(bDumpRem.MouseButton1Click, function() llamar(volcarRemotes) end)
    local bLimpiarRol = btnV("Borrar roles asignados", 26)
    conectar(bLimpiarRol.MouseButton1Click, function()
        ROLES.ini, ROLES.fin, ROLES.dia, ROLES.revivir = nil, nil, nil, nil
        remotesDiaBuenos = {}
        rIniCache, rFinCache = nil, nil
        actualizarEstado()
        pintarListaRemotes()
        nota("Roles borrados. Vuelvo al detector automatico.")
    end)

    secV("Asignar a mano (toca un remote y luego el rol)")
    local bRolIni = btnV("usar el seleccionado como INICIO de arrastre", 26)
    conectar(bRolIni.MouseButton1Click, function() llamar(asignarRol, "ini") end)
    local bRolFin = btnV("usar el seleccionado como FIN de arrastre", 26)
    conectar(bRolFin.MouseButton1Click, function() llamar(asignarRol, "fin") end)
    local bRolDia = btnV("usar el seleccionado como DIA", 26)
    conectar(bRolDia.MouseButton1Click, function() llamar(asignarRol, "dia") end)
    local bRolRev = btnV("usar el seleccionado como REVIVIR", 26)
    conectar(bRolRev.MouseButton1Click, function() llamar(asignarRol, "revivir") end)

    secV("Remotes del juego (toca para seleccionar)")
    local listaRemotes = Instance.new("Frame")
    listaRemotes.Position = UDim2.fromOffset(8, dondeV())
    listaRemotes.Size = UDim2.new(1, -22, 0, 0)
    listaRemotes.AutomaticSize = Enum.AutomaticSize.Y
    listaRemotes.BackgroundTransparency = 1
    listaRemotes.Parent = pestanas["Server"].f
    Instance.new("UIListLayout", listaRemotes).Padding = UDim.new(0, 3)

    ------------------------------------------------------------- TP
    local secT, btnT, cajaT, filaT, dondeT = crearPestana("TP")
    local guardado
    local function ir(pos)
        local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if not r then return end
        local destino = pos + Vector3.new(0, 4, 0)
        local look = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
        if look.Magnitude < 0.01 then
            look = Vector3.new(0, 0, -1)
        else
            look = look.Unit
        end
        for _ = 1, 2 do
            r.CFrame = CFrame.lookAt(destino, destino + look)
            r.AssemblyLinearVelocity = Vector3.zero
            task.wait(0.05)
        end
    end
    secT("Lugares")
    local bFogata = btnT("Ir a la fogata")
    conectar(bFogata.MouseButton1Click, function()
        llamar(function()
            local d = buscarDestino({ "campfire", "fireplace", "fogata", "fire" })
            if d then ir(d.Position) else nota("No encontre fogata.") end
        end)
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
    local bGuardar = btnT("Guardar posicion")
    conectar(bGuardar.MouseButton1Click, function()
        local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if r then guardado = r.Position; nota("Guardado.") end
    end)
    local bVolver = btnT("Volver a lo guardado")
    conectar(bVolver.MouseButton1Click, function()
        if guardado then ir(guardado) else nota("Nada guardado.") end
    end)

    secT("Yo mismo")
    local bDesatascar = btnT("DESATASCARME (subir y soltar)", 28)
    conectar(bDesatascar.MouseButton1Click, function()
        llamar(desatascarme)
    end)
    local bRespawn = btnT("Reaparecer (recargar personaje)", 28)
    conectar(bRespawn.MouseButton1Click, function()
        llamar(reaparecer)
    end)

    secT("Teletransporte a un jugador")
    local cajaJugador = cajaT("Nombre", "", Enum.TextInputType.Default)
    local bIrJugador = btnT("TELETRANSPORTARME a ese jugador", 34)
    pintar(bIrJugador, true)
    conectar(bIrJugador.MouseButton1Click, function()
        llamar(function() nota(irAJugador(cajaJugador.Text)) end)
    end)
    local bRefrescar = btnT("Refrescar lista de jugadores", 26)
    conectar(bRefrescar.MouseButton1Click, function()
        llamar(function()
            actualizarListaJugadores()
            nota("Lista refrescada.")
        end)
    end)
    secT("Jugadores (toca para ir)")
    local listaJugadores = Instance.new("Frame")
    listaJugadores.Position = UDim2.fromOffset(8, dondeT())
    listaJugadores.Size = UDim2.new(1, -22, 0, 0)
    listaJugadores.AutomaticSize = Enum.AutomaticSize.Y
    listaJugadores.BackgroundTransparency = 1
    listaJugadores.Parent = pestanas["TP"].f
    Instance.new("UIListLayout", listaJugadores).Padding = UDim.new(0, 4)

    ------------------------------------------------------------- LOG
    local secLog, btnLog = crearPestana("Log")
    local fLog = pestanas["Log"].f
    local volcado, volcadoConexiones, volcadoGuis = "", "", ""
    local cajaVolcado

    local bCopiar = btnLog("COPIAR TODO EL VOLCADO", 30)
    pintar(bCopiar, true)
    conectar(bCopiar.MouseButton1Click, function()
        llamar(function() copiar(volcado) end)
    end)
    local bLimpiar = btnLog("Limpiar terminal y volcado", 28)
    conectar(bLimpiar.MouseButton1Click, function()
        registro = {}
        volcado, volcadoConexiones, volcadoGuis = "", "", ""
        if etiquetaTerminal then etiquetaTerminal.Text = "" end
        if cajaVolcado then cajaVolcado.Text = "" end
        nota("Limpio.")
    end)
    secLog("Avisos")
    etiquetaTerminal = secLog("")
    etiquetaTerminal.TextSize = 13
    etiquetaTerminal.TextWrapped = true
    etiquetaTerminal.Size = UDim2.new(1, -20, 0, 170)
    etiquetaTerminal.TextYAlignment = Enum.TextYAlignment.Top
    etiquetaTerminal.TextColor3 = Color3.fromRGB(235, 235, 245)
    etiquetaTerminal.Text = table.concat(registro, "\n")

    cajaVolcado = Instance.new("TextBox")
    cajaVolcado.Size = UDim2.new(1, -22, 0, 500)
    cajaVolcado.Position = UDim2.fromOffset(8, 300)
    cajaVolcado.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
    cajaVolcado.BorderSizePixel = 0
    cajaVolcado.Font = Enum.Font.Code
    cajaVolcado.TextSize = 10
    cajaVolcado.TextColor3 = Color3.fromRGB(190, 230, 190)
    cajaVolcado.TextXAlignment = Enum.TextXAlignment.Left
    cajaVolcado.TextYAlignment = Enum.TextYAlignment.Top
    cajaVolcado.TextWrapped = true
    cajaVolcado.MultiLine = true
    cajaVolcado.ClearTextOnFocus = false
    cajaVolcado.Text = ""
    cajaVolcado.PlaceholderText = "Aqui sale el volcado. Toca COPIAR TODO."
    cajaVolcado.Parent = fLog
    Instance.new("UICorner", cajaVolcado).CornerRadius = UDim.new(0, 6)
    local bVolcado = Instance.new("UIStroke", cajaVolcado)
    bVolcado.Color = Color3.fromRGB(60, 130, 255); bVolcado.Thickness = 1

    activarPestana("Items")
    nota("v64 cargada. Revision de remotes disponible.")

    ------------------------------------------------------------- MODULOS
    local okMods, errMods = pcall(function()

        local reviviendo, defendiendo = false, false

        local function hrp()
            local c = lp.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            local r = c and c:FindFirstChild("HumanoidRootPart")
            if h and r and h.Health > 0 then return r end
        end

        tomarTurno = function()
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

        local origMaxHealth
        curar = function()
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

        restaurarVida = function()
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

        coincide = function(nombre, patrones)
            if not nombre then return false end
            local n = nombre:lower()
            for _, pat in ipairs(patrones) do
                local q = pat:lower()
                if n == q or n:sub(1, #q + 1) == q .. " "
                    or n:find(" " .. q, 1, true) then
                    return true
                end
            end
            return false
        end

        local function casa(def, nombre)
            if not nombre then return false end
            if def.exacto then
                local q = (def.p[1] or ""):lower()
                return q ~= "" and nombre:lower():find(q, 1, true) ~= nil
            end
            return coincide(nombre, def.p)
        end

        posicionModelo = function(o)
            if o:IsA("BasePart") then return o.Position end
            if o:IsA("Model") then
                local ok, piv = pcall(function() return o:GetPivot() end)
                if ok and piv then return piv.Position end
            end
        end

        distXZ = function(a, b)
            return (Vector2.new(a.X, a.Z) - Vector2.new(b.X, b.Z)).Magnitude
        end

        buscarDestino = function(claves)
            local cc = claves[1]
            if cacheDestino[cc] and cacheDestino[cc].Parent then
                return cacheDestino[cc]
            end
            local mapa = workspace:FindFirstChild("Map") or workspace
            local mejor, mejorP
            local function barrer(raiz)
                for _, o in ipairs(raiz:GetDescendants()) do
                    if o:IsA("BasePart") then
                        local n = o.Name:lower()
                        for p, clave in ipairs(claves) do
                            if n:find(clave, 1, true) then
                                if not mejor or p < mejorP then
                                    mejor, mejorP = o, p
                                end
                                break
                            end
                        end
                    end
                end
            end
            barrer(mapa)
            if not mejor and mapa ~= workspace then barrer(workspace) end
            if mejor then cacheDestino[cc] = mejor end
            return mejor
        end

        carpetaItems = function()
            if cacheItems and cacheItems.Parent then return cacheItems end
            cacheItems = nil
            local exacta = workspace:FindFirstChild("Items")
            if exacta and exacta:IsA("Folder") then
                cacheItems = exacta
                return exacta
            end
            for _, o in ipairs(workspace:GetChildren()) do
                if o:IsA("Folder") and o.Name:lower():find("item", 1, true) then
                    cacheItems = o
                    return o
                end
            end
        end

        sueloDebajo = function(pos, refY)
            local filtro = {}
            if lp.Character then table.insert(filtro, lp.Character) end
            local it = carpetaItems()
            if it then table.insert(filtro, it) end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = filtro
            params.IgnoreWater = false
            local origen = Vector3.new(pos.X, (refY or pos.Y) + 30, pos.Z)
            local hit = workspace:Raycast(origen, Vector3.new(0, -180, 0), params)
            if hit then return hit.Position, hit.Material end
        end

        candidatos = function(def, excluir)
            local c = carpetaItems()
            local r = hrp()
            local out = {}
            if not c then return out end
            for _, o in ipairs(c:GetChildren()) do
                if (o:IsA("Model") or o:IsA("BasePart"))
                    and casa(def, o.Name)
                    and not o:GetAttribute("VS99")
                    and not (excluir and excluir[o]) then
                    local pos = posicionModelo(o)
                    if pos then
                        local cocinado = def.comestible
                            and o.Name:lower():find("cooked", 1, true) ~= nil
                        table.insert(out, {
                            item = o, prioridad = cocinado and 0 or 1,
                            distancia = r and distXZ(pos, r.Position) or 0,
                        })
                    end
                end
            end
            table.sort(out, function(a, b)
                if a.prioridad ~= b.prioridad then
                    return a.prioridad < b.prioridad
                end
                return a.distancia < b.distancia
            end)
            local items = {}
            for _, e in ipairs(out) do table.insert(items, e.item) end
            return items
        end

        contarEnMapa = function(def) return #candidatos(def, nil) end

        fijarCantidad = function(n, avisar)
            local numero = math.max(1, math.floor(tonumber(n) or S.cantidad))
            S.cantidad = numero
            if cajaCantidad then cajaCantidad.Text = tostring(numero) end
            for _, e in pairs(botonesItems) do
                e.boton.Text = "PONER " .. numero .. " " .. e.titulo
            end
            if avisar then nota("Cantidad: " .. numero .. " por toque.") end
            return numero
        end

        local function baseFila(r)
            local cf = r.CFrame
            local frente = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
            if frente.Magnitude < 0.01 then
                frente = Vector3.new(0, 0, -1)
            else
                frente = frente.Unit
            end
            local derecha = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
            if derecha.Magnitude < 0.01 then
                derecha = Vector3.new(-frente.Z, 0, frente.X)
            else
                derecha = derecha.Unit
            end
            local pisoBase = sueloDebajo(r.Position, r.Position.Y)
            local centro = r.Position + frente * DISTANCIA
            local fogata = buscarDestino({ "mainfire", "campfire", "fireplace" })
            if fogata and distXZ(fogata.Position, r.Position) <= 400 then
                centro = fogata.Position + frente * 9
            end
            return { frente = frente, derecha = derecha, centro = centro,
                yBase = pisoBase and pisoBase.Y or (r.Position.Y - 3),
                yRef = r.Position.Y }
        end

        local function posicionPuesto(base, cantidad, puesto)
            local filaNum = math.floor((puesto - 1) / MAX_POR_FILA)
            local enFila = math.min(MAX_POR_FILA,
                cantidad - filaNum * MAX_POR_FILA)
            local indice = (puesto - 1) % MAX_POR_FILA + 1
            local centroFila = base.centro + base.frente * (filaNum * ESPACIADO)
            local p = centroFila
                + base.derecha * ((indice - (enFila + 1) / 2) * ESPACIADO)
            local piso = sueloDebajo(p, base.yRef)
            return Vector3.new(p.X, piso and piso.Y or base.yBase, p.Z)
        end

        posicionesFila = function(r, cantidad)
            local base = baseFila(r)
            local posiciones = {}
            for i = 1, cantidad do
                posiciones[i] = posicionPuesto(base, cantidad, i)
            end
            return posiciones, base.frente
        end

        local function todosRemotes()
            if cacheRemotes and (os.clock() - cacheRemotesT) < 6 then
                return cacheRemotes
            end
            local out = {}
            for _, raiz in ipairs({ RS, workspace }) do
                for _, o in ipairs(raiz:GetDescendants()) do
                    if o:IsA("RemoteEvent") or o:IsA("RemoteFunction") then
                        table.insert(out, o)
                    end
                end
            end
            cacheRemotes, cacheRemotesT = out, os.clock()
            return out
        end

        local PATRONES_INI = {
            "requeststartdraggingitem", "startdraggingitem", "requeststartdrag",
            "startdrag", "begindrag", "dragstart", "requestdrag", "startdragging",
            "requestcarry", "startcarry", "grabitem", "requestgrab",
            "pickupitem", "requestpickup", "holditem",
        }
        local PATRONES_FIN = {
            "stopdraggingitem", "releasedraggingitem", "stopdrag", "enddrag",
            "dragend", "stopdragging", "releasedrag", "dropitem", "letgo",
            "stopcarry", "releasecarry",
        }

        local function puntuar(nombre, lista)
            local n = nombre:lower()
            for i, clave in ipairs(lista) do
                if n == clave then return i end
            end
            for i, clave in ipairs(lista) do
                if n:find(clave, 1, true) then return #lista + i end
            end
            return nil
        end

        local rIniCache, rFinCache
        remotesArrastre = function()
            if ROLES.ini then
                if ROLES.ini.Parent then
                    if ROLES.fin and ROLES.fin.Parent then
                        return ROLES.ini, ROLES.fin
                    end
                    return ROLES.ini, nil
                end
                ROLES.ini = nil
            end
            if rIniCache and rIniCache.Parent then
                if rFinCache and rFinCache.Parent then return rIniCache, rFinCache end
                return rIniCache, nil
            end
            rIniCache, rFinCache = nil, nil
            local mejorI, mejorIP, mejorF, mejorFP
            for _, o in ipairs(todosRemotes()) do
                local pi = puntuar(o.Name or "", PATRONES_INI)
                local pf = puntuar(o.Name or "", PATRONES_FIN)
                if pi and (not mejorIP or pi < mejorIP) then
                    mejorI, mejorIP = o, pi
                end
                if pf and (not mejorFP or pf < mejorFP) then
                    mejorF, mejorFP = o, pf
                end
            end
            if mejorI and mejorF and mejorI == mejorF then mejorF = nil end
            rIniCache, rFinCache = mejorI, mejorF
            return rIniCache, rFinCache
        end

        buscarRemotePorNombre = function(nombre)
            if not nombre or nombre == "" then return nil end
            local q = nombre:lower()
            local lista = todosRemotes()
            for _, o in ipairs(lista) do
                if (o.Name or ""):lower() == q then return o end
            end
            for _, o in ipairs(lista) do
                if (o.Name or ""):lower():find(q, 1, true) then return o end
            end
        end

        local function dispararDrag(remote, ref)
            if not remote then return end
            if remote:IsA("RemoteEvent") then
                pcall(function() remote:FireServer(ref) end)
            else
                pcall(function() remote:InvokeServer(ref) end)
            end
        end

        refItem = function(item)
            if typeof(cloneref) == "function" then
                local ok, ref = pcall(cloneref, item)
                if ok and ref then return ref end
            end
            return item
        end

        limpiarClonesViejos = function()
            local n = 0
            for _, raiz in ipairs({ carpetaItems(), workspace }) do
                if raiz then
                    for _, o in ipairs(raiz:GetChildren()) do
                        if (o:IsA("Model") or o:IsA("BasePart"))
                            and o:GetAttribute("VS99") then
                            pcall(function() o:Destroy() end)
                            n = n + 1
                        end
                    end
                end
            end
            return n
        end

        local medidas = {}
        moverItem = function(item, pos, frente)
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
                    local piv = item:GetPivot()
                    local m = medidas[item.Name]
                    if not m then
                        local okC, cajaCf, cajaSize = pcall(function()
                            return item:GetBoundingBox()
                        end)
                        if not okC then
                            cajaCf, cajaSize = piv, Vector3.new(1, 1, 1)
                        end
                        m = { offset = piv.Position - cajaCf.Position,
                            alto = cajaSize.Y / 2 }
                        medidas[item.Name] = m
                    end
                    local look = Vector3.new(piv.LookVector.X, 0, piv.LookVector.Z)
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

        llego = function(item, pos)
            if not item or not item.Parent then return false end
            local donde = posicionModelo(item)
            return donde ~= nil and distXZ(donde, pos) <= 4
        end

        traerLote = function(lista, frente)
            if not lista or #lista == 0 then return 0 end
            local ini, fin = remotesArrastre()
            local refs = {}
            for i, e in ipairs(lista) do refs[i] = refItem(e.item) end

            if ini then
                for i = 1, #lista do dispararDrag(ini, refs[i]) end
                task.wait()
            end

            local movidos = 0
            for i, e in ipairs(lista) do
                if e.item and e.item.Parent then
                    if moverItem(e.item, e.pos, frente) then
                        movidos = movidos + 1
                    end
                end
            end

            if fin then
                task.wait()
                for i = 1, #lista do dispararDrag(fin, refs[i]) end
            end

            task.delay(0.3, function()
                for i, e in ipairs(lista) do
                    if e.item and e.item.Parent and not llego(e.item, e.pos) then
                        moverItem(e.item, e.pos, frente)
                    end
                end
            end)
            return movidos
        end

        traerRapido = function(item, pos, frente)
            return traerLote({ { item = item, pos = pos } }, frente) > 0
        end

        promptDe = function(raiz, palabras)
            local primero
            for _, d in ipairs(raiz:GetDescendants()) do
                if d:IsA("ProximityPrompt") and d.Enabled then
                    if not primero then primero = d end
                    local texto = ((d.ActionText or "") .. " "
                        .. (d.ObjectText or "")):lower()
                    for _, palabra in ipairs(palabras) do
                        if texto:find(palabra, 1, true) then return d end
                    end
                end
            end
            return primero
        end

        local function promptForzado(raiz, palabras)
            local primero
            for _, d in ipairs(raiz:GetDescendants()) do
                if d:IsA("ProximityPrompt") then
                    if not primero then primero = d end
                    local texto = ((d.ActionText or "") .. " "
                        .. (d.ObjectText or "") .. " " .. d.Name):lower()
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

        recogerItem = function(item)
            if not item or not item.Parent then return false end
            local prompt = promptForzado(item,
                { "pick", "take", "grab", "collect", "harvest", "open" })
            if not prompt then return false end
            pcall(function() prompt.Enabled = true end)
            dispararPrompt(prompt)
            return true
        end

        recogerLote = function(lista)
            local n = 0
            for _, e in ipairs(lista) do
                local item = e.item or e
                if recogerItem(item) then n = n + 1 end
            end
            return n
        end

        contarMochila = function(def)
            local n = 0
            for _, raiz in ipairs({ lp.Character, lp:FindFirstChild("Backpack"),
                lp:FindFirstChild("Inventory") }) do
                if raiz then
                    for _, o in ipairs(raiz:GetChildren()) do
                        if casa(def, o.Name) then n = n + 1 end
                    end
                end
            end
            return n
        end

        abrirCofresCargados = function(forzar)
            local r = hrp()
            local carpeta = carpetaItems()
            local function totalItems()
                return carpeta and #carpeta:GetChildren() or 0
            end
            local abiertos = 0
            local vistos = {}
            for _, o in ipairs(workspace:GetDescendants()) do
                if generando.cancelar or abiertos >= 8 then break end
                local nombre = (o.Name or ""):lower()
                if o:IsA("Model") and nombre:find("chest", 1, true)
                    and not nombre:find("frog", 1, true)
                    and not nombre:find("mother", 1, true)
                    and not o:GetAttribute("VS99Bloqueado")
                    and (not o:GetAttribute("VS99Abierto")
                        or (forzar and o:GetAttribute("VS99Productivo"))) then
                    local pos = posicionModelo(o)
                    if not r or not pos or distXZ(pos, r.Position) <= 200 then
                        local antes = totalItems()
                        local prompt = promptDe(o, { "open", "abrir" })
                        if prompt and vistos[prompt] then
                            o:SetAttribute("VS99Bloqueado", true)
                        elseif prompt then
                            vistos[prompt] = true
                            o:SetAttribute("VS99Abierto", true)
                            if dispararPrompt(prompt) then
                                abiertos = abiertos + 1
                                task.wait(0.06)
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

        buscarHerramienta = function(patrones)
            local function barrer(raiz)
                if not raiz then return nil end
                for _, o in ipairs(raiz:GetChildren()) do
                    if coincide(o.Name, patrones) then return o end
                end
            end
            return barrer(lp.Character) or barrer(lp:FindFirstChild("Inventory"))
                or barrer(lp:FindFirstChild("Backpack"))
        end

        equiparHerramienta = function(patrones)
            local tool = buscarHerramienta(patrones)
            if tool and tool.Parent ~= lp.Character then
                local hum = lp.Character
                    and lp.Character:FindFirstChildOfClass("Humanoid")
                local ok = hum and tool:IsA("Tool")
                    and pcall(function() hum:EquipTool(tool) end)
                if not ok then pcall(function() tool.Parent = lp.Character end) end
                task.wait(0.15)
            end
            return tool
        end

        local remoteDano
        danar = function(objetivo, herramienta)
            if not remoteDano then
                for _, o in ipairs(todosRemotes()) do
                    if (o.Name or ""):lower():find("damage", 1, true) then
                        remoteDano = o
                        break
                    end
                end
            end
            local r = hrp()
            if remoteDano and r then
                local ok
                if remoteDano:IsA("RemoteFunction") then
                    ok = pcall(function()
                        remoteDano:InvokeServer(objetivo, herramienta, 999, r.CFrame)
                    end)
                else
                    ok = pcall(function()
                        remoteDano:FireServer(objetivo, herramienta, 999, r.CFrame)
                    end)
                end
                if ok then return true end
            end
            if herramienta and herramienta:IsA("Tool") then
                return pcall(function() herramienta:Activate() end)
            end
            return false
        end

        arbolesCargados = function(radio)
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

        modelosCerca = function(patrones, radio)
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

        generarSegunTipo = function(def, faltan)
            local r = hrp()
            if not r then return end
            local plantar
            for _, o in ipairs(todosRemotes()) do
                if (o.Name or ""):lower():find("plant", 1, true) then
                    plantar = o
                    break
                end
            end
            if def.k == "log" or def.k == "sapling" then
                local hacha = equiparHerramienta({ "Axe", "Chainsaw" })
                local brotes = candidatos({ p = { "Sapling" } }, nil)
                if plantar and #brotes > 0 then
                    local ini, fin = remotesArrastre()
                    local brote = brotes[1]
                    if ini then dispararDrag(ini, refItem(brote)) end
                    local plantadas = faltan and math.min(150, faltan * 2) or 80
                    for i = 1, plantadas do
                        if generando.cancelar then break end
                        local ang = (i / plantadas) * math.pi * 2
                        local radio = 14 + (i % 3) * 5
                        local pos = r.Position + Vector3.new(
                            math.cos(ang) * radio, 0, math.sin(ang) * radio)
                        local piso = sueloDebajo(pos, r.Position.Y + 30)
                        if piso then
                            pcall(function()
                                plantar:InvokeServer(refItem(brote), piso)
                            end)
                        end
                        if i % 12 == 0 then task.wait() end
                    end
                    if fin then dispararDrag(fin, refItem(brote)) end
                    task.wait(0.1)
                end
                if hacha then
                    local arboles = arbolesCargados(400)
                    for _ = 1, 14 do
                        if generando.cancelar or not gui.Parent then break end
                        if faltan and #candidatos({ p = { "Log" } }, nil) >= faltan then
                            break
                        end
                        local vivos = 0
                        for _, arbol in ipairs(arboles) do
                            if arbol.modelo.Parent then
                                vivos = vivos + 1
                                task.spawn(function()
                                    danar(arbol.modelo, hacha)
                                end)
                            end
                        end
                        if vivos == 0 then break end
                        task.wait(0.12)
                    end
                end
            elseif def.comestible then
                for _, o in ipairs(workspace:GetDescendants()) do
                    if generando.cancelar or not gui.Parent then break end
                    local nombre = (o.Name or ""):lower()
                    if o:IsA("Model") and (coincide(o.Name, def.p)
                        or nombre:find("bush", 1, true)
                        or nombre:find("plot", 1, true)
                        or nombre:find("pond", 1, true)) then
                        local prompt = promptDe(o,
                            { "harvest", "pick", "take", "fish", "collect" })
                        if prompt then dispararPrompt(prompt) end
                    end
                end
                abrirCofresCargados(true)
                task.wait(0.15)
            else
                abrirCofresCargados(true)
                local herr = equiparHerramienta(
                    { "Axe", "Revolver", "Rifle", "Shotgun", "Spear" })
                local enemigos = modelosCerca(
                    { "Cultist", "Alien", "Wolf", "Bear", "Alpha" }, 600)
                if herr then
                    for _ = 1, 12 do
                        if generando.cancelar or not gui.Parent then break end
                        local vivos = 0
                        for _, en in ipairs(enemigos) do
                            local hum = en.modelo:FindFirstChildOfClass("Humanoid")
                            if en.modelo.Parent and (not hum or hum.Health > 0) then
                                vivos = vivos + 1
                                task.spawn(function()
                                    danar(en.modelo, herr)
                                end)
                            end
                        end
                        if vivos == 0 then break end
                        task.wait(0.15)
                    end
                end
                abrirCofresCargados(true)
                task.wait(0.15)
            end
        end

        ponerInventario = function(def, cantidad)
            task.spawn(function()
                tomarTurno()
                local ok, err = pcall(function()
                    nota("Modo inventario: " .. cantidad .. " " .. def.t)
                    local rondas = 0
                    local tengo = contarMochila(def)
                    while tengo < cantidad and rondas < 14
                        and not generando.cancelar and gui.Parent do
                        local antes = tengo
                        local pool = candidatos(def, nil)
                        if #pool > 0 then
                            recogerLote(pool)
                            task.wait(0.15)
                        end
                        tengo = contarMochila(def)
                        if tengo <= antes then
                            rondas = rondas + 1
                            generarSegunTipo(def, math.max(1, cantidad - tengo))
                            abrirCofresCargados(true)
                            task.wait(0.15)
                        else
                            rondas = 0
                        end
                        if tengo > 0 then
                            nota("Recogiendo " .. def.t .. ": " .. tengo
                                .. " de " .. cantidad)
                        end
                    end
                    generando.activo = false
                    if actualizarEstado then actualizarEstado() end
                    nota(tengo >= cantidad
                        and ("Listo: " .. tengo .. " " .. def.t .. " en la mochila.")
                        or ("Van " .. tengo .. " de " .. cantidad .. " " .. def.t
                            .. ". Toca otra vez y sigo."))
                end)
                if not ok then
                    generando.activo = false
                    print("[VS99] error inventario:", err)
                    nota("Error recogiendo. F9.")
                end
            end)
        end

        ponerEnFila = function(def, cantidad)
            local r = hrp()
            if not r then return 0, "Sin personaje.", 0 end
            local carpeta = carpetaItems()
            if not carpeta then return 0, "No encuentro la carpeta de items.", 0 end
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
                return tengo, "Ya tienes tus " .. cantidad .. " " .. def.t
                    .. " en fila.", 0
            end
            local base = baseFila(r)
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

            local function colocar(puestos, pool)
                local asignaciones, lote = {}, {}
                for n, puesto in ipairs(puestos) do
                    local a = { puesto = puesto, item = pool[n],
                        pos = posicionPuesto(base, cantidad, puesto) }
                    asignaciones[n] = a
                    lote[n] = { item = a.item, pos = a.pos }
                end

                if generando.cancelar then
                    motivo = "Cancelado."
                elseif not gui.Parent then
                    motivo = "Panel cerrado."
                else
                    traerLote(lote, base.frente)
                end

                local fallos = {}
                for _, a in ipairs(asignaciones) do
                    if a.item and a.item.Parent and llego(a.item, a.pos) then
                        fila.items[a.puesto] = a.item
                        enFila[a.item] = true
                        nuevos = nuevos + 1
                    else
                        intentados[a.item] = true
                        table.insert(fallos, a)
                    end
                end

                if #fallos > 0 and not generando.cancelar then
                    local lote2 = {}
                    for _, a in ipairs(fallos) do
                        table.insert(lote2, { item = a.item, pos = a.pos })
                    end
                    traerLote(lote2, base.frente)
                    for _, a in ipairs(fallos) do
                        if a.item and a.item.Parent and llego(a.item, a.pos) then
                            fila.items[a.puesto] = a.item
                            enFila[a.item] = true
                            nuevos = nuevos + 1
                        end
                    end
                    if nuevos < #asignaciones and not motivo then
                        motivo = "Algunos " .. def.t .. " no se dejaron traer."
                    end
                end
            end

            local function excluir()
                local ex = {}
                for item in pairs(enFila) do ex[item] = true end
                for item in pairs(intentados) do ex[item] = true end
                return ex
            end

            local pool = candidatos(def, excluir())
            local aTraer = math.min(cantidad - tengo, #pool)
            if aTraer > 0 then colocar(puestosLibres(aTraer), pool) end

            if tengo + nuevos < cantidad and not generando.cancelar and gui.Parent then
                nota("Generando tus " .. cantidad .. " " .. def.t
                    .. ": abriendo cofres (" .. (tengo + nuevos) .. " de "
                    .. cantidad .. ")...")
                abrirCofresCargados()
                local pool2 = candidatos(def, excluir())
                local traer = math.min(cantidad - tengo - nuevos, #pool2)
                if traer > 0 then colocar(puestosLibres(traer), pool2) end
            end

            local rondas = 0
            while tengo + nuevos < cantidad and not generando.cancelar
                and gui.Parent and rondas < 10 do
                local antes = tengo + nuevos
                nota("Generando tus " .. cantidad .. " " .. def.t
                    .. " en tu fogata: " .. antes .. " de " .. cantidad .. "...")
                generarSegunTipo(def, cantidad)
                local pool3 = candidatos(def, excluir())
                local traer = math.min(cantidad - tengo - nuevos, #pool3)
                if traer > 0 then colocar(puestosLibres(traer), pool3) end
                if tengo + nuevos <= antes then
                    rondas = rondas + 1
                    abrirCofresCargados(true)
                    local pool4 = candidatos(def, excluir())
                    local traer4 = math.min(cantidad - tengo - nuevos, #pool4)
                    if traer4 > 0 then
                        colocar(puestosLibres(traer4), pool4)
                        rondas = 0
                    end
                else
                    rondas = 0
                end
            end

            if tengo + nuevos < cantidad and not motivo then
                motivo = "Sigo generando: van " .. (tengo + nuevos) .. " de "
                    .. cantidad .. " " .. def.t .. ". Toca otra vez y sigo."
            end
            return tengo + nuevos, motivo, nuevos
        end

        ponerItems = function(def)
            local cantidad = S.cantidad
            if not remotesArrastre() then
                ponerInventario(def, cantidad)
                return
            end
            nota("Trayendo " .. cantidad .. " " .. def.t .. "...")
            task.spawn(function()
                tomarTurno()
                local ok, count, motivo, nuevos = pcall(ponerEnFila, def, cantidad)
                generando.activo = false
                if actualizarEstado then actualizarEstado() end
                if not ok then
                    print("[VS99] error trayendo:", count)
                    nota("Error trayendo " .. def.t .. ". F9.")
                    return
                end
                count = count or 0
                if count >= cantidad then
                    nota(nuevos and nuevos > 0
                        and ("Listo: " .. count .. " " .. def.t .. " en fila.")
                        or (motivo or ("Ya tienes tus " .. count .. " "
                            .. def.t .. ".")))
                elseif count > 0 then
                    nota("Tienes " .. count .. " de " .. cantidad .. ". "
                        .. (motivo or "") .. " Toca otra vez y completo.")
                else
                    nota(motivo or ("No hay " .. def.t .. " ahora."))
                end
            end)
        end

        talarTodos = function()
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
                    nota("Talando todos los arboles...")
                    local arboles = arbolesCargados(100000)
                    local function vivos()
                        local n = 0
                        for _, a in ipairs(arboles) do
                            if a.modelo.Parent then n = n + 1 end
                        end
                        return n
                    end
                    for _ = 1, 10 do
                        if not gui.Parent or generando.cancelar then break end
                        if vivos() == 0 then break end
                        for _, a in ipairs(arboles) do
                            if a.modelo.Parent then
                                task.spawn(function() danar(a.modelo, hacha) end)
                            end
                        end
                        task.wait(0.25)
                    end
                    talados = #arboles - vivos()
                end)
                local r3 = hrp()
                if r3 and origen then
                    r3.CFrame = origen
                    r3.AssemblyLinearVelocity = Vector3.zero
                end
                generando.activo = false
                if not ok then
                    print("[VS99] error talando:", err)
                    nota("Error talando. F9.")
                    return
                end
                local defMadera
                for _, d in ipairs(ITEMS) do
                    if d.k == "log" then defMadera = d end
                end
                local troncos = defMadera and candidatos(defMadera, nil) or {}
                if #troncos > 0 then
                    nota("Talados " .. talados .. ". Recogiendo " .. #troncos
                        .. " troncos...")
                    fijarCantidad(#troncos, false)
                    ponerItems(defMadera)
                else
                    nota("Talados " .. talados .. ", sin madera.")
                end
            end)
        end

        --------------------------------------------------------- revivir
        estadoJugador = function(player)
            local char = player and player.Character
            local personajes = workspace:FindFirstChild("Characters")
            local cuerpo = personajes and player
                and personajes:FindFirstChild(player.Name)
            if not char and cuerpo then char = cuerpo end
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local muerto = false
            if hum and hum.Health <= 0 then muerto = true end
            for _, nombre in ipairs({ "Dead", "Downed", "Knocked", "IsDead" }) do
                if (player and player:GetAttribute(nombre) == true)
                    or (char and char:GetAttribute(nombre) == true)
                    or (cuerpo and cuerpo:GetAttribute(nombre) == true) then
                    muerto = true
                end
            end
            return char, hum, muerto
        end

        buscarCuerpo = function(player)
            if not player then return nil end
            local candidatosCuerpo = {}
            if player.Character then
                table.insert(candidatosCuerpo, player.Character)
            end
            local personajes = workspace:FindFirstChild("Characters")
            if personajes then
                local c = personajes:FindFirstChild(player.Name)
                if c then table.insert(candidatosCuerpo, c) end
            end
            for _, char in ipairs(workspace:GetChildren()) do
                if char:IsA("Model")
                    and (char.Name == player.Name
                        or char.Name:find(player.Name, 1, true)) then
                    table.insert(candidatosCuerpo, char)
                end
            end
            local primero
            for _, char in ipairs(candidatosCuerpo) do
                if char and char.Parent then
                    if not primero then primero = char end
                    if promptForzado(char, { "reviv", "heal", "curar", "rescat" }) then
                        return char
                    end
                end
            end
            return primero
        end

        muertosDelServidor = function()
            local out = {}
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= lp then
                    local _, _, muerto = estadoJugador(player)
                    if muerto then table.insert(out, player) end
                end
            end
            return out
        end

        medicinas = function()
            local out = {}
            for _, raiz in ipairs({ lp.Character, lp:FindFirstChild("Inventory"),
                lp:FindFirstChild("Backpack") }) do
                if raiz then
                    for _, o in ipairs(raiz:GetChildren()) do
                        local n = (o.Name or ""):lower()
                        if n:find("bandage", 1, true)
                            or n:find("medkit", 1, true)
                            or n:find("med kit", 1, true) then
                            table.insert(out, o)
                        end
                    end
                end
            end
            return out
        end

        equiparMedicina = function()
            return equiparHerramienta({ "Bandage", "MedKit", "Med Kit" })
                or medicinas()[1]
        end

        asegurarMedicina = function(cuantas)
            local intentos = 0
            while #medicinas() < cuantas and intentos < cuantas + 3 do
                intentos = intentos + 1
                local pool = candidatos({ p = { "Bandage" } }, nil)
                if #pool == 0 then
                    abrirCofresCargados(true)
                    pool = candidatos({ p = { "Bandage" } }, nil)
                end
                if #pool == 0 then break end
                local r = hrp()
                if not r then break end
                local antes = #medicinas()
                if remotesArrastre() then
                    local posiciones, frente = posicionesFila(r, 1)
                    traerLote({ { item = pool[1], pos = posiciones[1] } }, frente)
                    task.wait(0.15)
                end
                recogerItem(pool[1])
                task.wait(0.25)
                if #medicinas() <= antes then
                    recogerItem(pool[1])
                    task.wait(0.25)
                    if #medicinas() <= antes then break end
                end
            end
            return #medicinas()
        end

        local VIM
        pcall(function() VIM = game:GetService("VirtualInputManager") end)

        local function remotesRevivir()
            local out = {}
            if ROLES.revivir and ROLES.revivir.Parent then
                table.insert(out, ROLES.revivir)
            end
            for _, o in ipairs(todosRemotes()) do
                local n = (o.Name or ""):lower()
                if n:find("reviv", 1, true) or n:find("healplayer", 1, true)
                    or n:find("rescue", 1, true) or n:find("resucitar", 1, true) then
                    if not (ROLES.revivir and o == ROLES.revivir) then
                        table.insert(out, o)
                    end
                end
            end
            return out
        end

        revivirUno = function(player)
            if not player or player == lp then return false end
            local _, _, muerto = estadoJugador(player)
            if not muerto then return true end

            local cuerpo = buscarCuerpo(player)
            if not cuerpo then return false end

            local listaRev = remotesRevivir()
            for _, rv in ipairs(listaRev) do
                pcall(function() rv:FireServer(player) end)
                pcall(function() rv:FireServer(cuerpo) end)
                pcall(function() rv:FireServer(player.Name) end)
            end

            local r = hrp()
            if not r then return false end
            local parte = cuerpo:FindFirstChild("HumanoidRootPart")
                or cuerpo:FindFirstChildWhichIsA("BasePart")
            if not parte then return false end

            for intento = 1, 4 do
                if not cuerpo.Parent then break end
                local _, _, sigue = estadoJugador(player)
                if not sigue then return true end

                equiparMedicina()
                local destino = parte.Position + Vector3.new(2, 2.5, 0)
                r.CFrame = CFrame.lookAt(destino, parte.Position)
                r.AssemblyLinearVelocity = Vector3.zero
                task.wait(0.12)

                local prompt = promptForzado(cuerpo,
                    { "reviv", "heal", "curar", "rescat" })
                if prompt then
                    pcall(function() prompt.Enabled = true end)
                    pcall(function() prompt:InputHoldBegin() end)
                    dispararPrompt(prompt)
                    if VIM then
                        pcall(function()
                            VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                        end)
                    end
                    local limite = os.clock() + 4
                    while os.clock() < limite do
                        local _, _, s2 = estadoJugador(player)
                        if not s2 then break end
                        task.wait(0.1)
                    end
                    if VIM then
                        pcall(function()
                            VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                        end)
                    end
                    pcall(function() prompt:InputHoldEnd() end)
                    local _, _, s3 = estadoJugador(player)
                    if not s3 then return true end
                    dispararPrompt(prompt)
                end

                for _, rv in ipairs(listaRev) do
                    pcall(function() rv:FireServer(player) end)
                    pcall(function() rv:FireServer(cuerpo) end)
                end
                task.wait(0.35)
            end

            local _, _, final = estadoJugador(player)
            return not final
        end

        revivirTodos = function(manual)
            if reviviendo then
                if manual then nota("Ya estoy reviviendo.") end
                return
            end
            local muertos = muertosDelServidor()
            if #muertos == 0 then
                if manual then nota("Nadie muerto en el servidor.") end
                return
            end
            reviviendo = true
            task.spawn(function()
                local ok, err = pcall(function()
                    local r = hrp()
                    local vuelta = r and r.CFrame
                    nota("Reviviendo a " .. #muertos .. "...")
                    local nMed = asegurarMedicina(math.min(#muertos, 5))
                    if nMed == 0 then
                        nota("No tengo vendas. Igual intento.")
                    end
                    local revividos = 0
                    for _, player in ipairs(muertos) do
                        if not gui.Parent then break end
                        ultimoRevivir[player] = os.clock()
                        if revivirUno(player) then revividos = revividos + 1 end
                    end
                    local r2 = hrp()
                    if r2 and vuelta then
                        r2.CFrame = vuelta
                        r2.AssemblyLinearVelocity = Vector3.zero
                    end
                    nota("Revividos " .. revividos .. " de " .. #muertos .. ".")
                end)
                reviviendo = false
                if not ok then
                    print("[VS99] error reviviendo:", err)
                    nota("Error reviviendo. F9.")
                end
            end)
        end

        --------------------------------------------------------- defensa
        local ARMAS = {
            { t = "RAY GUN", p = { "Ray Gun", "Raygun" } },
            { t = "GUADANA VAMPIRO", p = { "Vampire Scythe" } },
            { t = "LANZA", p = { "Spear" } },
            { t = "REVOLVER", p = { "Revolver" } },
            { t = "ESCOPETA", p = { "Tactical Shotgun", "Shotgun" } },
            { t = "RIFLE", p = { "Rifle" } },
        }

        cultistasCerca = function()
            local r = hrp()
            if not r then return {} end
            local fogata = buscarDestino({ "campfire", "fireplace", "fogata" })
            local centro = fogata and fogata.Position or r.Position
            local out = {}
            local raiz = workspace:FindFirstChild("Characters") or workspace
            for _, o in ipairs(raiz:GetDescendants()) do
                local nombre = (o.Name or ""):lower()
                if o:IsA("Model") and (nombre:find("cultist", 1, true)
                    or nombre:find("alien", 1, true)) then
                    local hum = o:FindFirstChildOfClass("Humanoid")
                    local pos = posicionModelo(o)
                    if hum and hum.Health > 0 and pos
                        and (distXZ(pos, centro) <= 220
                            or distXZ(pos, r.Position) <= 220) then
                        table.insert(out, { modelo = o, pos = pos })
                    end
                end
            end
            return out
        end

        generarArma = function()
            for _, arma in ipairs(ARMAS) do
                local tool = buscarHerramienta(arma.p)
                if tool and tool:IsA("Tool") then return tool, arma end
            end
            for _, arma in ipairs(ARMAS) do
                local pool = candidatos({ p = arma.p }, nil)
                if #pool > 0 and recogerItem(pool[1]) then
                    task.wait(0.25)
                    local tool = buscarHerramienta(arma.p)
                    if tool then return tool, arma end
                end
            end
            abrirCofresCargados(true)
            for _, arma in ipairs(ARMAS) do
                local pool = candidatos({ p = arma.p }, nil)
                if #pool > 0 and recogerItem(pool[1]) then
                    task.wait(0.25)
                    local tool = buscarHerramienta(arma.p)
                    if tool then return tool, arma end
                end
            end
            return nil
        end

        defenderFogata = function()
            if defendiendo then return end
            defendiendo = true
            task.spawn(function()
                local ok, err = pcall(function()
                    if #cultistasCerca() == 0 then return end
                    nota("Enemigos en la fogata.")
                    local tool = generarArma()
                    if not tool then
                        nota("No salio arma. Usa PONER RAY GUN o GUADANA.")
                        return
                    end
                    local hum = lp.Character
                        and lp.Character:FindFirstChildOfClass("Humanoid")
                    if hum then pcall(function() hum:EquipTool(tool) end) end
                    local limite = os.clock() + 90
                    while gui.Parent and S.defensa and os.clock() < limite do
                        local vivos = cultistasCerca()
                        if #vivos == 0 then break end
                        local r = hrp()
                        if not r then break end
                        local pos = posicionModelo(vivos[1].modelo) or vivos[1].pos
                        r.CFrame = CFrame.lookAt(r.Position,
                            Vector3.new(pos.X, r.Position.Y, pos.Z))
                        pcall(function() tool:Activate() end)
                        task.spawn(function() danar(vivos[1].modelo, tool) end)
                        task.wait(0.28)
                    end
                    nota(#cultistasCerca() == 0
                        and "Fogata defendida." or "Defensa terminada.")
                end)
                defendiendo = false
                if not ok then print("[VS99] error defendiendo:", err) end
            end)
        end

        --------------------------------------------------------- TIEMPO
        leerDiaHUD = function()
            local claves = { "day", "dia", "night", "noche", "noches" }
            local raices = {}
            if PG() then table.insert(raices, PG()) end
            if CG then table.insert(raices, CG) end
            for _, raiz in ipairs(raices) do
                for _, d in ipairs(raiz:GetDescendants()) do
                    if d:IsA("TextLabel") or d:IsA("TextButton")
                        or d:IsA("TextBox") then
                        local t = d.Text
                        if t and #t < 40 then
                            local low = t:lower()
                            for _, c in ipairs(claves) do
                                if low:find(c, 1, true) then
                                    local num = t:match("(%d+)")
                                    if num then return tonumber(num) end
                                end
                            end
                        end
                    end
                end
            end
            for _, o in ipairs({ workspace, RS }) do
                for _, clave in ipairs({ "Day", "day", "Dia", "dia",
                    "Night", "night", "Noche", "DayCount" }) do
                    local v = o:GetAttribute(clave)
                    if type(v) == "number" then return v end
                end
            end
            return nil
        end

        valoresDia = function()
            local out = {}
            local function barrer(raiz)
                if not raiz then return end
                for _, o in ipairs(raiz:GetDescendants()) do
                    if o:IsA("NumberValue") or o:IsA("IntValue")
                        or o:IsA("StringValue") then
                        local n = (o.Name or ""):lower()
                        if n:find("day", 1, true) or n:find("dia", 1, true)
                            or n:find("night", 1, true) or n:find("noche", 1, true)
                            or n:find("cycle", 1, true) or n:find("ciclo", 1, true) then
                            table.insert(out, o)
                        end
                    end
                end
            end
            barrer(RS); barrer(workspace)
            return out
        end

        remotesTiempo = function()
            if cacheTiempo and (os.clock() - cacheTiempoT) < 8 then
                return cacheTiempo
            end
            local out = {}
            if ROLES.dia and ROLES.dia.Parent then
                table.insert(out, ROLES.dia)
            end
            for _, o in ipairs(todosRemotes()) do
                local n = (o.Name or ""):lower()
                if n:find("skip", 1, true) or n:find("night", 1, true)
                    or n:find("day", 1, true) or n:find("sleep", 1, true)
                    or n:find("dormir", 1, true) or n:find("time", 1, true)
                    or n:find("clock", 1, true) or n:find("ciclo", 1, true)
                    or n:find("cycle", 1, true) or n:find("advance", 1, true)
                    or n:find("next", 1, true) then
                    if not (ROLES.dia and o == ROLES.dia) then
                        table.insert(out, o)
                    end
                end
            end
            cacheTiempo, cacheTiempoT = out, os.clock()
            return out
        end

        local function camasCerca()
            local out = {}
            for _, o in ipairs(workspace:GetDescendants()) do
                local n = (o.Name or ""):lower()
                if o:IsA("Model") and (n:find("bed", 1, true)
                    or n:find("cama", 1, true)) then
                    table.insert(out, o)
                end
            end
            return out
        end

        probarRemotesDia = function(silencioso)
            local base = leerDiaHUD()
            local candidatosR = remotesTiempo()
            local buenos = {}
            if not silencioso then
                registrar("Probando " .. #candidatosR .. " remotes de tiempo")
            end
            for _, rm in ipairs(candidatosR) do
                if not gui.Parent then break end
                local antes = leerDiaHUD() or base
                local formas = { {}, { true }, { "Night" }, { 1 } }
                for _, forma in ipairs(formas) do
                    if rm:IsA("RemoteEvent") then
                        pcall(function() rm:FireServer(table.unpack(forma)) end)
                    else
                        pcall(function() rm:InvokeServer(table.unpack(forma)) end)
                    end
                end
                task.wait(0.22)
                local despues = leerDiaHUD()
                if antes and despues and despues ~= antes then
                    table.insert(buenos, rm)
                    registrar("REMOTE DE DIA OK: " .. rm:GetFullName())
                end
            end
            remotesDiaBuenos = buenos
            if #buenos > 0 and not ROLES.dia then ROLES.dia = buenos[1] end
            if actualizarEstado then actualizarEstado() end
            return buenos, #candidatosR
        end

        forzarDias = function(n)
            n = math.max(1, math.floor(tonumber(n) or S.dias or 1))
            S.dias = n
            nota("Avanzando " .. n .. " dias...")
            task.spawn(function()
                local ok, err = pcall(function()
                    for _, v in ipairs(valoresDia()) do
                        pcall(function()
                            local actual = tonumber(v.Value) or 0
                            v.Value = actual + n
                        end)
                    end

                    if ROLES.dia and ROLES.dia.Parent then
                        remotesDiaBuenos = { ROLES.dia }
                    elseif #remotesDiaBuenos == 0 then
                        nota("Buscando el remote correcto del dia...")
                        probarRemotesDia(true)
                    end

                    local disparos = 0
                    if #remotesDiaBuenos > 0 then
                        for i = 1, n do
                            for _, rm in ipairs(remotesDiaBuenos) do
                                if rm:IsA("RemoteEvent") then
                                    pcall(function() rm:FireServer() end)
                                else
                                    pcall(function() rm:InvokeServer() end)
                                end
                                disparos = disparos + 1
                            end
                            if i % 5 == 0 then task.wait() end
                            if not gui.Parent then break end
                        end
                    else
                        local rs = remotesTiempo()
                        for i = 1, n do
                            for _, rm in ipairs(rs) do
                                if rm:IsA("RemoteEvent") then
                                    pcall(function() rm:FireServer() end)
                                    disparos = disparos + 1
                                end
                            end
                            if i % 5 == 0 then task.wait() end
                            if not gui.Parent then break end
                        end
                        if disparos == 0 then
                            local camas = camasCerca()
                            for _, cama in ipairs(camas) do
                                local prompt = promptDe(cama, { "sleep", "dormir" })
                                if prompt then
                                    for i = 1, n do
                                        dispararPrompt(prompt)
                                        disparos = disparos + 1
                                        if i % 5 == 0 then task.wait() end
                                        if not gui.Parent then break end
                                    end
                                    break
                                end
                            end
                        end
                    end

                    task.wait(0.4)
                    local d = leerDiaHUD()
                    nota("Dia ahora: " .. (d and tostring(d) or "?")
                        .. " | disparos: " .. disparos
                        .. " | remotes ok: " .. #remotesDiaBuenos)
                end)
                if not ok then
                    print("[VS99] error dias:", err)
                    nota("Error avanzando dias. F9.")
                end
            end)
        end

        fijarDia = function(n)
            n = math.max(1, math.floor(tonumber(n) or 1))
            local valores = valoresDia()
            if #valores == 0 then
                nota("No encontre valor de dia. Usa AVANZAR.")
                return
            end
            for _, v in ipairs(valores) do
                pcall(function() v.Value = n end)
            end
            nota("Dia fijado en " .. n .. " (" .. #valores .. " valores).")
        end

        --------------------------------------------------- REVISION REMOTES
        volcarRemotes = function()
            local lista = todosRemotes()
            local porCarpeta = {}
            for _, o in ipairs(lista) do
                local padre = o.Parent and o.Parent:GetFullName() or "?"
                porCarpeta[padre] = porCarpeta[padre] or {}
                table.insert(porCarpeta[padre], o)
            end
            local lineas = { "===== REMOTES DEL JUEGO (" .. #lista .. ") =====" }
            for padre, grupo in pairs(porCarpeta) do
                table.insert(lineas, "")
                table.insert(lineas, "## " .. padre .. "  (" .. #grupo .. ")")
                for _, o in ipairs(grupo) do
                    local cls = clasificar(o.Name)
                    table.insert(lineas, "  " .. o.ClassName .. " | " .. o.Name
                        .. (#cls > 0 and ("   -> " .. table.concat(cls, ", ")) or ""))
                end
            end
            table.insert(lineas, "")
            table.insert(lineas, "===== fin =====")
            volcar(table.concat(lineas, "\n"), "conexiones")
            activarPestana("Log")
            nota("Volcados " .. #lista .. " remotes. COPIAR TODO.")
        end

        pintarListaRemotes = function()
            for _, o in ipairs(listaRemotes:GetChildren()) do
                if o:IsA("TextButton") then o:Destroy() end
            end
            if #remotesListados == 0 then
                local l = Instance.new("TextLabel")
                l.Size = UDim2.new(1, 0, 0, 20)
                l.BackgroundTransparency = 1
                l.Font = Enum.Font.Gotham
                l.TextSize = 10
                l.TextColor3 = Color3.fromRGB(140, 140, 150)
                l.Text = "Toca ESCANEAR para listar los remotes."
                l.Parent = listaRemotes
                return
            end
            for i, o in ipairs(remotesListados) do
                if i > 160 then break end
                local cls = clasificar(o.Name)
                local b = Instance.new("TextButton")
                b.Size = UDim2.new(1, 0, 0, 24)
                b.BackgroundColor3 = (seleccionado == o)
                    and Color3.fromRGB(45, 95, 190)
                    or Color3.fromRGB(26, 26, 33)
                b.Text = o.Name .. (#cls > 0 and ("  [" .. cls[1] .. "]") or "")
                b.TextColor3 = Color3.fromRGB(205, 215, 235)
                b.Font = Enum.Font.GothamMedium
                b.TextSize = 10
                b.TextXAlignment = Enum.TextXAlignment.Left
                b.Parent = listaRemotes
                Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
                conectar(b.MouseButton1Click, function()
                    seleccionado = o
                    pintarListaRemotes()
                    nota("Seleccionado: " .. o.Name)
                end)
            end
        end

        escanearRemotes = function()
            remotesListados = todosRemotes()
            table.sort(remotesListados, function(a, b)
                return (a.Name or "") < (b.Name or "")
            end)
            pintarListaRemotes()
            return #remotesListados
        end

        asignarRol = function(rol)
            if not seleccionado or not seleccionado.Parent then
                nota("Toca primero un remote de la lista.")
                return
            end
            if rol == "ini" then
                ROLES.ini = seleccionado
                rIniCache, rFinCache = nil, nil
            elseif rol == "fin" then
                ROLES.fin = seleccionado
                rIniCache, rFinCache = nil, nil
            elseif rol == "dia" then
                ROLES.dia = seleccionado
                remotesDiaBuenos = { seleccionado }
                cacheTiempo = nil
            elseif rol == "revivir" then
                ROLES.revivir = seleccionado
            end
            actualizarEstado()
            nota(seleccionado.Name .. " asignado a " .. rol .. ".")
        end

        -- prueba funcional real del arrastre
        probarRemotesArrastre = function()
            local carpeta = carpetaItems()
            if not carpeta then return nil, "No encuentro la carpeta de items." end
            local r = hrp()
            if not r then return nil, "Sin personaje vivo." end
            local item
            for _, o in ipairs(carpeta:GetChildren()) do
                if (o:IsA("Model") or o:IsA("BasePart")) and not o:GetAttribute("VS99") then
                    item = o
                    break
                end
            end
            if not item then return nil, "No hay items libres en el mapa." end
            local origen = posicionModelo(item)
            if not origen then return nil, "Item sin posicion." end

            local candidatosR = {}
            for _, o in ipairs(todosRemotes()) do
                local n = (o.Name or ""):lower()
                if n:find("drag") or n:find("grab") or n:find("carry")
                    or n:find("pickup") or n:find("hold") then
                    table.insert(candidatosR, o)
                end
            end
            if #candidatosR == 0 then
                return nil, "No hay ningun remote con pinta de arrastre."
            end

            local bueno
            for _, rm in ipairs(candidatosR) do
                if not item.Parent then break end
                dispararDrag(rm, refItem(item))
                task.wait(0.08)
                moverItem(item, origen + Vector3.new(0, 4, 0), Vector3.new(0, 0, -1))
                task.wait(0.7)
                local ahora = posicionModelo(item)
                if ahora and (ahora - origen).Magnitude > 1.5 then
                    bueno = rm
                    break
                end
            end
            if item.Parent then
                moverItem(item, origen, Vector3.new(0, 0, -1))
            end
            if not bueno then
                return nil, "Ningun remote movio el item."
            end
            ROLES.ini = bueno
            rIniCache, rFinCache = nil, nil
            -- buscar el de fin
            for _, rm in ipairs(candidatosR) do
                if rm ~= bueno then
                    local n = (rm.Name or ""):lower()
                    if n:find("stop") or n:find("end") or n:find("release")
                        or n:find("drop") or n:find("letgo") then
                        ROLES.fin = rm
                        break
                    end
                end
            end
            actualizarEstado()
            return bueno
        end

        probarRemotesRevivir = function()
            local muertos = muertosDelServidor()
            if #muertos == 0 then
                return nil, "Nadie muerto ahora mismo."
            end
            local objetivo = muertos[1]
            local lista = remotesRevivir()
            if #lista == 0 then
                return nil, "No hay remotes con pinta de revivir."
            end
            local cuerpo = buscarCuerpo(objetivo)
            if not cuerpo then return nil, "No encuentro el cuerpo." end
            for _, rm in ipairs(lista) do
                pcall(function() rm:FireServer(objetivo) end)
                pcall(function() rm:FireServer(cuerpo) end)
                pcall(function() rm:FireServer(objetivo.Name) end)
                task.wait(0.4)
                local _, _, sigue = estadoJugador(objetivo)
                if not sigue then
                    ROLES.revivir = rm
                    actualizarEstado()
                    return rm
                end
            end
            return nil, "Ninguno revivio a " .. objetivo.Name .. "."
        end

        revisarTodo = function()
            task.spawn(function()
                nota("Revision completa en marcha...")
                local n = escanearRemotes()
                registrar("Listados " .. n .. " remotes.")
                volcarRemotes()
                task.wait(0.3)
                local ini, msg1 = probarRemotesArrastre()
                registrar("Arrastre: " .. (ini and ini.Name or (msg1 or "no")))
                task.wait(0.3)
                local d, total = probarRemotesDia(true)
                registrar("Dia: " .. #d .. " de " .. total .. " remotes funcionan")
                local rv, msg2 = probarRemotesRevivir()
                registrar("Revivir: " .. (rv and rv.Name or (msg2 or "no")))
                actualizarEstado()
                nota("Revision lista. Arrastre=" .. (ini and "OK" or "no")
                    .. " | dias=" .. #d .. " | revivir=" .. (rv and "OK" or "no"))
            end)
        end

        --------------------------------------------------------- TP jugadores
        irAJugador = function(nombre)
            if not nombre or nombre == "" then return "Escribe un nombre." end
            local q = nombre:lower()
            local objetivo
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= lp and (p.Name:lower():find(q, 1, true)
                    or (p.DisplayName or ""):lower():find(q, 1, true)) then
                    objetivo = p
                    break
                end
            end
            if not objetivo then return "No encontre a " .. nombre .. "." end
            local cuerpo = buscarCuerpo(objetivo)
            if not cuerpo then return objetivo.Name .. " no tiene cuerpo." end
            local parte = cuerpo:FindFirstChild("HumanoidRootPart")
                or cuerpo:FindFirstChildWhichIsA("BasePart")
            if not parte then return "Sin parte para apuntar." end
            local r = hrp()
            if not r then return "No tengo personaje." end
            local destino = parte.Position + Vector3.new(0, 4, 3)
            for _ = 1, 4 do
                r.CFrame = CFrame.lookAt(destino, parte.Position)
                r.AssemblyLinearVelocity = Vector3.zero
                task.wait(0.07)
            end
            return "Fui a " .. objetivo.Name .. "."
        end

        desatascarme = function()
            local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
            if not r then nota("Sin personaje.") return end
            local base = r.Position
            r.CFrame = CFrame.new(base + Vector3.new(0, 8, 0))
            r.AssemblyLinearVelocity = Vector3.zero
            task.wait(0.3)
            r.CFrame = CFrame.new(base + Vector3.new(0, 4, 0))
            nota("Desatascado.")
        end

        reaparecer = function()
            local ok = pcall(function() lp:LoadCharacter() end)
            if not ok then
                local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
                if h then pcall(function() h.Health = 0 end) end
            end
            nota("Reapareciendo...")
        end

        --------------------------------------------------------- bucles
        conectar(Run.Heartbeat, function()
            if S.god then curar() end
        end)

        conectar(lp.CharacterAdded, function(ch)
            task.wait(0.4)
            if not gui.Parent then return end
            local h = ch:FindFirstChildOfClass("Humanoid")
            if h and S.god then
                pcall(function()
                    h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                end)
                curar()
            end
            if S.cabeza then
                task.delay(0.6, function() llamar(ponerVerificado) end)
            end
        end)

        if lp.Character and S.god then
            local h = lp.Character:FindFirstChildOfClass("Humanoid")
            if h then
                pcall(function()
                    h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                end)
                curar()
            end
        end

        task.spawn(function()
            local valores
            while gui.Parent do
                if S.hambre then
                    if not valores then
                        valores = {}
                        for _, o in ipairs(lp:GetDescendants()) do
                            local n = (o.Name or ""):lower()
                            if (o:IsA("NumberValue") or o:IsA("IntValue"))
                                and (n:find("hunger", 1, true)
                                    or n:find("hambre", 1, true)
                                    or n:find("food", 1, true)) then
                                table.insert(valores, o)
                            end
                        end
                    end
                    for _, o in ipairs(valores) do
                        pcall(function() o.Value = 100 end)
                    end
                end
                task.wait(0.5)
            end
        end)

        task.spawn(function()
            while gui.Parent do
                local h = lp.Character
                    and lp.Character:FindFirstChildOfClass("Humanoid")
                if h and S.speed > 16 then h.WalkSpeed = S.speed end
                task.wait(0.25)
            end
        end)

        task.spawn(function()
            while gui.Parent do
                task.wait(1)
                if S.revivir and not reviviendo then
                    local muertos = muertosDelServidor()
                    local pendientes = {}
                    for _, p in ipairs(muertos) do
                        local ultimo = ultimoRevivir[p] or 0
                        if os.clock() - ultimo > 4 then
                            table.insert(pendientes, p)
                        end
                    end
                    if #pendientes > 0 then
                        generando.cancelar = true
                        revivirTodos(false)
                    end
                end
            end
        end)

        task.spawn(function()
            while gui.Parent do
                task.wait(1.5)
                if S.defensa and not defendiendo and not reviviendo
                    and not generando.activo then
                    if #cultistasCerca() > 0 then defenderFogata() end
                end
            end
        end)

        task.spawn(function()
            while gui.Parent do
                task.wait(1.2)
                if S.verificado or S.cabeza then llamar(ponerVerificado) end
            end
        end)

        task.spawn(function()
            while gui.Parent do
                task.wait(0.4)
                local d = leerDiaHUD()
                if etiquetaDia then
                    etiquetaDia.Text = "Dia actual: " .. (d and tostring(d) or "?")
                end
            end
        end)

        --------------------------------------------------------- lista TP
        actualizarListaJugadores = function()
            for _, o in ipairs(listaJugadores:GetChildren()) do
                if o:IsA("TextButton") then o:Destroy() end
            end
            local total = 0
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= lp then
                    total = total + 1
                    local _, _, muerto = estadoJugador(p)
                    local b = Instance.new("TextButton")
                    b.Size = UDim2.new(1, 0, 0, 26)
                    b.BackgroundColor3 = muerto and Color3.fromRGB(70, 28, 28)
                        or Color3.fromRGB(28, 40, 60)
                    b.Text = p.Name .. (muerto and "  [MUERTO]" or "")
                    b.TextColor3 = muerto and Color3.fromRGB(255, 175, 175)
                        or Color3.fromRGB(175, 210, 255)
                    b.Font = Enum.Font.GothamMedium
                    b.TextSize = 11
                    b.TextXAlignment = Enum.TextXAlignment.Left
                    b.Parent = listaJugadores
                    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
                    conectar(b.MouseButton1Click, function()
                        cajaJugador.Text = p.Name
                        llamar(function() nota(irAJugador(p.Name)) end)
                    end)
                end
            end
            if total == 0 then
                local l = Instance.new("TextLabel")
                l.Size = UDim2.new(1, 0, 0, 20)
                l.BackgroundTransparency = 1
                l.Font = Enum.Font.Gotham
                l.TextSize = 10
                l.TextColor3 = Color3.fromRGB(140, 140, 150)
                l.Text = "Sin otros jugadores."
                l.Parent = listaJugadores
            end
        end

        conectar(Players.PlayerAdded, function() pcall(actualizarListaJugadores) end)
        conectar(Players.PlayerRemoving, function() pcall(actualizarListaJugadores) end)
        pcall(actualizarListaJugadores)

        --------------------------------------------------------- ADMIN
        PG = function() return lp:FindFirstChild("PlayerGui") end

        local function raices()
            local r = {}
            local pg = PG()
            if pg then table.insert(r, pg) end
            if CG then table.insert(r, CG) end
            return r
        end

        local cine
        local function esNuestro(o)
            if gui and (o == gui or o:IsDescendantOf(gui)) then return true end
            if cine and (o == cine or o:IsDescendantOf(cine)) then return true end
            return false
        end

        cartelVisible = function(mensaje)
            for _, raiz in ipairs(raices()) do
                for _, d in ipairs(raiz:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Text:find(mensaje, 1, true)
                        and not esNuestro(d) then
                        return true
                    end
                end
            end
            return false
        end

        instantaneaTodo = function()
            local s = {}
            for _, raiz in ipairs(raices()) do
                for _, d in ipairs(raiz:GetDescendants()) do s[d] = true end
            end
            return s
        end

        nuevosTextos = function(antes)
            local out = {}
            for _, raiz in ipairs(raices()) do
                for _, d in ipairs(raiz:GetDescendants()) do
                    if not antes[d] and d:IsA("TextLabel") and d.Text ~= ""
                        and not esNuestro(d) then
                        table.insert(out, d.Text)
                    end
                end
            end
            return out
        end

        handlerAdmin = function()
            local pg = PG()
            if not pg then return nil end
            local h = pg:FindFirstChild("AdminClientHandler")
            if h and h:IsA("ScreenGui") then
                pcall(function() h.Enabled = true end)
            end
            return h
        end

        scriptSistema = function()
            local h = handlerAdmin()
            if not h then return nil end
            return h:FindFirstChild("SystemMessages")
        end

        carpetaAdmin = function()
            return RS:FindFirstChild("ForyxeAdmin_V3")
        end

        carpetaEnums = function()
            local c = carpetaAdmin()
            local eh = c and c:FindFirstChild("EnumHandler")
            return eh and eh:FindFirstChild("Enums")
        end

        canalSistema = function()
            local ok, tcs = pcall(function()
                return game:GetService("TextChatService")
            end)
            if not ok or not tcs then return nil end
            local canales = tcs:FindFirstChild("TextChannels")
            if not canales then return nil end
            return canales:FindFirstChild("RBXSystem")
                or canales:FindFirstChild("RBXGeneral")
        end

        mostrarSistema = function(mensaje, rico)
            local canal = canalSistema()
            if not canal then return false end
            local texto
            if rico then
                texto = '<font color="#FFD23C"><b>ADMIN</b></font>  '
                    .. '<font color="#FFFFFF">' .. mensaje .. "</font>"
            else
                texto = "ADMIN > " .. mensaje
            end
            return pcall(function() canal:DisplaySystemMessage(texto) end)
        end

        fuegoAdmin = function(mensaje)
            local carpeta = carpetaAdmin()
            if not carpeta then return 0 end
            local n = 0
            for _, o in ipairs(carpeta:GetDescendants()) do
                if o:IsA("RemoteEvent") then
                    n = n + 1
                    pcall(function() o:FireServer(mensaje) end)
                    pcall(function() o:FireServer("Admin", mensaje) end)
                    pcall(function() o:FireServer("say", mensaje) end)
                end
            end
            return n
        end

        --------------------------------------------------------- VERIFICADO
        local function crearBadge(referencia, tamano)
            local marco = Instance.new("Frame")
            marco.Name = "VS99Check"
            marco:SetAttribute("VS99Check", true)
            marco.AnchorPoint = Vector2.new(0, 0.5)
            marco.Position = UDim2.new(1, 3, 0.5, 0)
            marco.Size = UDim2.fromOffset(tamano or 13, tamano or 13)
            marco.BackgroundColor3 = Color3.fromRGB(0, 149, 246)
            marco.BorderSizePixel = 0
            marco.ZIndex = (referencia.ZIndex or 1) + 1
            marco.Parent = referencia
            Instance.new("UICorner", marco).CornerRadius = UDim.new(1, 0)
            local t = Instance.new("TextLabel")
            t.Size = UDim2.fromScale(1, 1)
            t.BackgroundTransparency = 1
            t.Font = Enum.Font.GothamBold
            t.TextScaled = true
            t.TextColor3 = Color3.new(1, 1, 1)
            t.Text = "V"
            t.ZIndex = marco.ZIndex
            t.Parent = marco
            return marco
        end

        limpiarBadges = function()
            local borrar = {}
            for _, raiz in ipairs({ CG, PG() }) do
                if raiz then
                    for _, o in ipairs(raiz:GetDescendants()) do
                        if o:GetAttribute("VS99Check") then
                            table.insert(borrar, o)
                        end
                    end
                end
            end
            for _, o in ipairs(borrar) do pcall(function() o:Destroy() end) end
        end

        local function badgeEnLista()
            local nombres = { lp.DisplayName, lp.Name }
            local puestos = 0
            for _, raiz in ipairs({ CG, PG() }) do
                if raiz then
                    local lista = raiz:FindFirstChild("PlayerList")
                    if lista then
                        local zona = lista:FindFirstChild("Players") or lista
                        for _, d in ipairs(zona:GetDescendants()) do
                            if d:IsA("TextLabel")
                                and not d:FindFirstChild("VS99Check") then
                                for _, n in ipairs(nombres) do
                                    if n and n ~= "" and d.Text == n then
                                        crearBadge(d, 12)
                                        puestos = puestos + 1
                                        break
                                    end
                                end
                            end
                        end
                    end
                end
            end
            return puestos
        end

        local function badgeCabeza()
            local char = lp.Character
            local cabeza = char and (char:FindFirstChild("Head")
                or char:FindFirstChild("HumanoidRootPart"))
            if not cabeza then return end
            if cabeza:FindFirstChild("VS99Tag") then return end
            local bb = Instance.new("BillboardGui")
            bb.Name = "VS99Tag"
            bb.Size = UDim2.fromOffset(20, 20)
            bb.StudsOffsetWorldSpace = Vector3.new(0, 1.05, 0)
            bb.AlwaysOnTop = true
            bb:SetAttribute("VS99Check", true)
            bb.Parent = cabeza
            local marco = Instance.new("Frame")
            marco.Size = UDim2.fromScale(1, 1)
            marco.BackgroundColor3 = Color3.fromRGB(0, 149, 246)
            marco.BorderSizePixel = 0
            marco.Parent = bb
            Instance.new("UICorner", marco).CornerRadius = UDim.new(1, 0)
            local t = Instance.new("TextLabel")
            t.Size = UDim2.fromScale(1, 1)
            t.BackgroundTransparency = 1
            t.Font = Enum.Font.GothamBold
            t.TextScaled = true
            t.TextColor3 = Color3.new(1, 1, 1)
            t.Text = "V"
            t.Parent = marco
        end

        ponerVerificado = function()
            if S.verificado then pcall(badgeEnLista) end
            if S.cabeza then pcall(badgeCabeza) end
        end

        probarLista = function()
            local partes = {}
            for _, raiz in ipairs({ CG, PG() }) do
                if raiz then
                    local lista = raiz:FindFirstChild("PlayerList")
                    if lista then
                        local zona = lista:FindFirstChild("Players") or lista
                        local etiquetas = 0
                        for _, d in ipairs(zona:GetDescendants()) do
                            if d:IsA("TextLabel") then etiquetas = etiquetas + 1 end
                        end
                        table.insert(partes, raiz.Name .. ": lista OK, "
                            .. etiquetas .. " etiquetas")
                    else
                        table.insert(partes, raiz.Name .. ": sin lista")
                    end
                end
            end
            local puestos = 0
            if S.verificado then puestos = badgeEnLista() end
            table.insert(partes, "insignias puestas: " .. puestos)
            return table.concat(partes, " | ")
        end

        --------------------------------------------------------- DETECTOR
        local function agregar(out, vistos, nombre, origen)
            if type(nombre) ~= "string" then return end
            nombre = nombre:gsub("^%s+", ""):gsub("%s+$", "")
            if nombre == "" or #nombre > 48 then return end
            if vistos[nombre] then return end
            vistos[nombre] = true
            table.insert(out, nombre .. (origen and ("  <" .. origen .. ">") or ""))
        end

        volcarTodo = function()
            local out, vistos = {}, {}
            table.insert(out, "===== CATALOGO =====")

            table.insert(out, "## carpeta Items")
            local carpeta = carpetaItems()
            if carpeta then
                for _, o in ipairs(carpeta:GetChildren()) do
                    agregar(out, vistos, o.Name, o.ClassName)
                end
            else
                table.insert(out, "(sin carpeta Items)")
            end

            table.insert(out, "## herramientas")
            local function herramientas(raiz, etiqueta)
                if not raiz then return end
                for _, o in ipairs(raiz:GetDescendants()) do
                    if o:IsA("Tool") then agregar(out, vistos, o.Name, etiqueta) end
                end
            end
            herramientas(workspace, "mundo")
            for _, p in ipairs(Players:GetPlayers()) do
                herramientas(p.Character, p.Name)
                herramientas(p:FindFirstChild("Backpack"), p.Name)
            end
            herramientas(RS, "RS")

            table.insert(out, "## con prompt (recogibles)")
            for _, o in ipairs(workspace:GetDescendants()) do
                if o:IsA("ProximityPrompt") and o.Parent then
                    local raiz = o.Parent
                    if raiz and raiz:IsA("BasePart") then raiz = raiz.Parent end
                    if raiz then agregar(out, vistos, raiz.Name, "prompt") end
                end
            end

            table.insert(out, "## mapa por clase")
            local conteo = {}
            for _, o in ipairs(workspace:GetDescendants()) do
                if o:IsA("Model") or o:IsA("Tool") or o:IsA("BasePart") then
                    local n = o.Name
                    if n and n ~= "" and #n < 48 then
                        local e = conteo[n]
                        if e then
                            e.n = e.n + 1
                        else
                            conteo[n] = { n = 1, c = o.ClassName }
                        end
                    end
                end
            end
            local mundo = {}
            for n, e in pairs(conteo) do
                table.insert(mundo, { n = n, c = e.c, k = e.n })
            end
            table.sort(mundo, function(a, b) return a.k > b.k end)
            for i, e in ipairs(mundo) do
                if i > 350 then
                    table.insert(out, "   ...")
                    break
                end
                agregar(out, vistos, e.n, e.c .. " x" .. e.k)
            end

            table.insert(out, "## textos de menus")
            local pg = PG()
            if pg then
                for _, d in ipairs(pg:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton"))
                        and not esNuestro(d) then
                        local t = d.Text
                        if t and #t >= 3 and #t <= 40 and not t:find("\n") then
                            agregar(out, vistos, t, d.ClassName)
                        end
                    end
                end
            end

            cacheNombres = vistos
            local total = 0
            for _ in pairs(vistos) do total = total + 1 end
            table.insert(out, "===== TOTAL: " .. total .. " =====")
            volcar(table.concat(out, "\n"), "conexiones")
            activarPestana("Log")
            nota("Catalogo: " .. total .. " nombres. COPIAR TODO.")
        end

        buscarNombres = function(texto)
            for _, o in ipairs(contenedor:GetChildren()) do
                if o:IsA("TextButton") then o:Destroy() end
            end
            local q = (texto or ""):lower()
            if q == "" then
                nota("Escribe algo en Buscar.")
                return
            end
            local encontrados = {}
            for nombre in pairs(cacheNombres) do
                if nombre:lower():find(q, 1, true) then
                    table.insert(encontrados, nombre)
                end
            end
            if #encontrados == 0 then
                nota("Nada con '" .. texto .. "'. Toca VOLCAR TODO primero.")
                return
            end
            table.sort(encontrados)
            for i = 1, math.min(#encontrados, 40) do
                local nombre = encontrados[i]
                local b = Instance.new("TextButton")
                b.Size = UDim2.new(1, 0, 0, 26)
                b.BackgroundColor3 = Color3.fromRGB(28, 46, 32)
                b.Text = nombre
                b.TextColor3 = Color3.fromRGB(170, 255, 190)
                b.Font = Enum.Font.GothamMedium
                b.TextSize = 11
                b.TextXAlignment = Enum.TextXAlignment.Left
                b.Parent = contenedor
                Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
                conectar(b.MouseButton1Click, function()
                    cajaExacto.Text = nombre
                    llamar(ponerExacto, nombre)
                end)
            end
            nota(#encontrados .. " resultados para '" .. texto .. "'. Toca uno.")
        end

        ponerExacto = function(nombre)
            if not nombre or nombre == "" then
                nota("Escribe o toca un nombre.")
                return
            end
            local def = { k = "x:" .. nombre, t = nombre, p = { nombre },
                exacto = true }
            ponerItems(def)
        end

        --------------------------------------------------------- enums
        enumAdmin = function()
            local c = carpetaAdmin()
            if not c then return nil end
            local eh = c:FindFirstChild("EnumHandler")
            if not eh then return nil end
            local ok, mod = pcall(require, eh)
            if not ok or type(mod) ~= "table" then return nil end
            if type(mod.Load) == "function" then
                pcall(function() mod.Load() end)
                pcall(function() mod:Load() end)
                task.wait(0.1)
            end
            return mod
        end

        listaComandos = function() return {} end
        formatosComando = function() return {} end

        volcarEnums = function()
            local lineas = { "===== EnumHandler CARPETAS =====" }
            local enums = carpetaEnums()
            if not enums then
                table.insert(lineas, "Sin carpeta Enums.")
            else
                for _, carpeta in ipairs(enums:GetChildren()) do
                    table.insert(lineas, "## " .. carpeta.Name .. "  ("
                        .. #carpeta:GetChildren() .. ")")
                end
            end
            table.insert(lineas, "===== fin =====")
            volcar(table.concat(lineas, "\n"), "conexiones")
            activarPestana("Log")
            nota("Carpetas volcadas.")
        end

        espiarScript = function()
            local lineas = { "===== CONEXIONES AdminEvent =====" }
            local remote = carpetaAdmin()
                and carpetaAdmin():FindFirstChild("AdminEvent")
            if not remote then
                table.insert(lineas, "Sin AdminEvent.")
            else
                table.insert(lineas, remote.ClassName .. " | " .. remote:GetFullName())
                local ok, conns = pcall(getconnections, remote.OnClientEvent)
                if not ok or type(conns) ~= "table" then
                    table.insert(lineas, "getconnections fallo.")
                else
                    table.insert(lineas, "conexiones: " .. #conns)
                    for i, c in ipairs(conns) do
                        table.insert(lineas, "--- conexion " .. i .. " ---")
                        table.insert(lineas, " enabled=" .. tostring(c.Enabled))
                        local f = c.Function
                        table.insert(lineas, " funcion=" .. tostring(f))
                        local okI, src, linea, nombre = pcall(function()
                            return debug.info(f, "s"), debug.info(f, "l"),
                                debug.info(f, "n")
                        end)
                        if okI then
                            table.insert(lineas, " origen=" .. tostring(src) .. ":"
                                .. tostring(linea) .. " (" .. tostring(nombre) .. ")")
                        end
                        for n = 1, 30 do
                            local okU, nom, val = pcall(debug.getupvalue, f, n)
                            if not okU or nom == nil then break end
                            table.insert(lineas, " up" .. n .. " " .. tostring(nom)
                                .. " = " .. tostring(val) .. " (" .. type(val) .. ")")
                        end
                    end
                end
            end
            table.insert(lineas, "===== fin =====")
            volcar(table.concat(lineas, "\n"), "conexiones")
            activarPestana("Log")
            nota("Espionaje listo. COPIAR TODO.")
        end

        local function invocar(conns, forma)
            for _, c in ipairs(conns) do
                if typeof(c.Function) == "function" then
                    pcall(function() task.spawn(c.Function, table.unpack(forma)) end)
                end
            end
        end

        local function describirForma(forma)
            local partes = {}
            for _, v in ipairs(forma) do
                if type(v) == "table" then
                    local sub = {}
                    for k, x in pairs(v) do
                        table.insert(sub, tostring(k) .. "=" .. tostring(x))
                    end
                    table.insert(partes, "{" .. table.concat(sub, ",") .. "}")
                else
                    table.insert(partes, tostring(v))
                end
            end
            return table.concat(partes, " | ")
        end

        local function matrizFormas(nombre, mensaje)
            local formas = {}
            local function add(...) table.insert(formas, { ... }) end
            add(nombre .. " " .. mensaje)
            add(":" .. nombre .. " " .. mensaje)
            add(nombre, mensaje)
            add(mensaje)
            add(mensaje, nombre)
            add({ nombre, mensaje })
            for _, autor in ipairs({ "Admin", "ADMIN", "System", lp.Name }) do
                add(nombre, autor, mensaje)
                add(autor, mensaje)
                add(autor, nombre, mensaje)
            end
            add({ Command = nombre, Args = mensaje })
            add({ Command = nombre, Message = mensaje })
            add({ Type = nombre, Message = mensaje })
            add({ Type = "say", Author = "Admin", Message = mensaje })
            add({ Author = "Admin", Message = mensaje })
            add("say", "Admin", mensaje, Color3.fromRGB(255, 210, 60))
            return formas
        end

        local function probarFormas(conns, formas, etiqueta)
            for i, forma in ipairs(formas) do
                local antes = instantaneaTodo()
                local antesCartel = cartelVisible(tostring(forma[#forma]))
                invocar(conns, forma)
                task.wait(0.22)
                local textos = nuevosTextos(antes)
                local cartel = cartelVisible(tostring(forma[#forma]))
                if #textos > 0 or (cartel and not antesCartel) then
                    registrar("ACIERTO " .. etiqueta .. " forma " .. i
                        .. " [" .. describirForma(forma) .. "] -> "
                        .. (#textos > 0 and table.concat(textos, " | ")
                            or "cartel nuevo"))
                    return true, forma
                end
            end
            return false
        end

        probarComandos = function(mensaje)
            local remote = carpetaAdmin()
                and carpetaAdmin():FindFirstChild("AdminEvent")
            if not remote then return false end
            local ok, conns = pcall(getconnections, remote.OnClientEvent)
            if not ok or type(conns) ~= "table" or #conns == 0 then
                return false
            end
            registrar("Probando " .. #COMANDOS_MENSAJE .. " comandos en local")
            for _, nombre in ipairs(COMANDOS_MENSAJE) do
                if probarFormas(conns, matrizFormas(nombre, mensaje),
                    "comando " .. nombre) then
                    return true
                end
            end
            return false
        end

        dispararManual = function(a1, a2)
            local remote = carpetaAdmin()
                and carpetaAdmin():FindFirstChild("AdminEvent")
            if not remote then return false end
            local ok, conns = pcall(getconnections, remote.OnClientEvent)
            if not ok or type(conns) ~= "table" or #conns == 0 then
                return false
            end
            return probarFormas(conns, {
                { a1, a2 }, { a1 .. " " .. a2 }, { { a1, a2 } },
                { a1, a2, "Admin" },
            }, "manual")
        end

        forzarLocal = function(mensaje)
            local remote = carpetaAdmin()
                and carpetaAdmin():FindFirstChild("AdminEvent")
            if not remote then return false end
            local ok, conns = pcall(getconnections, remote.OnClientEvent)
            if not ok or type(conns) ~= "table" or #conns == 0 then
                return false
            end
            return probarFormas(conns, matrizFormas("say", mensaje), "local")
        end

        barridoRemotes = function(mensaje)
            mensaje = (mensaje and mensaje ~= "") and mensaje
                or "Un admin se ha unido al juego"
            local n = 0
            local chat = RS:FindFirstChild("RemoteEvents")
            chat = chat and chat:FindFirstChild("RequestSendMessage")
            if chat then
                n = n + 1
                pcall(function() chat:FireServer(mensaje) end)
                pcall(function() chat:FireServer(mensaje, "All") end)
                pcall(function() chat:FireServer("All", mensaje) end)
            end
            for _, o in ipairs(todosRemotes()) do
                if o:IsA("RemoteEvent") and o ~= chat then
                    local nombre = (o.Name or ""):lower()
                    if nombre:find("say", 1, true)
                        or nombre:find("announce", 1, true)
                        or nombre:find("message", 1, true)
                        or nombre:find("chat", 1, true)
                        or nombre:find("broadcast", 1, true) then
                        n = n + 1
                        pcall(function() o:FireServer(mensaje) end)
                        pcall(function() o:FireServer("say", mensaje) end)
                    end
                end
            end
            registrar("Barrido: " .. n .. " remotes.")
            return n
        end

        dispararAdminEvent = function(mensaje)
            mensaje = (mensaje and mensaje ~= "") and mensaje
                or "Un admin se ha unido al juego"
            local remote = carpetaAdmin()
                and carpetaAdmin():FindFirstChild("AdminEvent")
            if not remote then
                registrar("No encuentro ForyxeAdmin_V3.AdminEvent.")
                return false
            end
            for _, nombre in ipairs(COMANDOS_MENSAJE) do
                pcall(function() remote:FireServer(nombre, mensaje) end)
                pcall(function() remote:FireServer(nombre .. " " .. mensaje) end)
                task.wait(0.04)
            end
            local ok, conns = pcall(getconnections, remote.OnClientEvent)
            local localOk = false
            if ok and type(conns) == "table" and #conns > 0 then
                localOk = probarFormas(conns, matrizFormas("say", mensaje), "local")
            end
            registrar("AdminEvent: " .. #COMANDOS_MENSAJE
                .. " comandos, local=" .. tostring(localOk))
            return true
        end

        avalancha = function(mensaje)
            mensaje = (mensaje and mensaje ~= "") and mensaje
                or "Un admin se ha unido al juego"
            local remote = carpetaAdmin()
                and carpetaAdmin():FindFirstChild("AdminEvent")
            task.spawn(function()
                local disparos = 0
                if remote then
                    for _, nombre in ipairs(COMANDOS_MENSAJE) do
                        pcall(function() remote:FireServer(nombre, mensaje) end)
                        disparos = disparos + 1
                        pcall(function()
                            remote:FireServer(nombre .. " " .. mensaje)
                        end)
                        disparos = disparos + 1
                        pcall(function()
                            remote:FireServer(":" .. nombre .. " " .. mensaje)
                        end)
                        disparos = disparos + 1
                        task.wait(0.03)
                    end
                    pcall(function() remote:FireServer(mensaje) end)
                    disparos = disparos + 1
                end
                registrar("Avalancha: " .. disparos .. " disparos.")
                local ok, conns = pcall(getconnections,
                    remote and remote.OnClientEvent)
                local localOk = false
                if remote and ok and type(conns) == "table" and #conns > 0 then
                    localOk = probarComandos(mensaje)
                end
                mostrarSistema(mensaje, true)
                mandarChat(mensaje, false)
                registrar("Avalancha terminada. Local=" .. tostring(localOk))
                nota(localOk and "Avalancha: el handler respondio. Mira el Log."
                    or "Avalancha lanzada. Revisa el chat y el Log.")
            end)
        end

        mandarChat = function(texto, conMarco)
            local canal
            pcall(function()
                canal = game:GetService("TextChatService").TextChannels
                    :FindFirstChild("RBXGeneral")
            end)
            local function enviar(t)
                if canal and pcall(function() canal:SendAsync(t) end) then
                    return true
                end
                return pcall(function()
                    RS:WaitForChild("DefaultChatSystemChatEvents", 2)
                        :WaitForChild("SayMessageRequest", 2)
                        :FireServer(t, "All")
                end)
            end
            if conMarco then
                enviar("-------------")
                task.wait(0.25)
                enviar("ADMIN > " .. texto)
                task.wait(0.25)
                enviar("-------------")
            else
                enviar("ADMIN > " .. texto)
            end
            return true
        end

        golpeSonoro = function()
            if not S.sonido then return end
            pcall(function()
                local s = Instance.new("Sound")
                s.SoundId = "rbxassetid://9114668021"
                s.Volume = 0.55
                SS:PlayLocalSound(s)
                task.delay(6, function() if s then s:Destroy() end end)
            end)
        end

        local function cineGui()
            if cine and cine.Parent then return cine end
            local sg = Instance.new("ScreenGui")
            sg.Name = "VS99Cine"; sg.ResetOnSpawn = false
            sg.DisplayOrder = 2000000; sg.IgnoreGuiInset = true
            if CG then pcall(function() sg.Parent = CG end) end
            if not sg.Parent then sg.Parent = PG() end
            cine = sg
            return sg
        end

        pantallaNegra = function(segundos, texto)
            segundos = math.max(1, math.min(120, tonumber(segundos) or 6))
            local sg = cineGui()
            local negro = Instance.new("Frame")
            negro.Size = UDim2.fromScale(1, 1)
            negro.BackgroundColor3 = Color3.new(0, 0, 0)
            negro.BackgroundTransparency = 1
            negro.BorderSizePixel = 0
            negro.ZIndex = 100
            negro.Parent = sg
            TS:Create(negro, TweenInfo.new(0.45),
                { BackgroundTransparency = 0 }):Play()
            local etiqueta
            if texto and texto ~= "" then
                etiqueta = Instance.new("TextLabel")
                etiqueta.AnchorPoint = Vector2.new(0.5, 0.5)
                etiqueta.Position = UDim2.fromScale(0.5, 0.5)
                etiqueta.Size = UDim2.new(0.86, 0, 0.34, 0)
                etiqueta.BackgroundTransparency = 1
                etiqueta.Font = Enum.Font.GothamBlack
                etiqueta.TextScaled = true
                etiqueta.TextWrapped = true
                etiqueta.TextColor3 = Color3.fromRGB(255, 255, 255)
                etiqueta.Text = texto
                etiqueta.TextTransparency = 1
                etiqueta.ZIndex = 101
                etiqueta.Parent = sg
                TS:Create(etiqueta, TweenInfo.new(0.7),
                    { TextTransparency = 0 }):Play()
            end
            task.delay(segundos, function()
                TS:Create(negro, TweenInfo.new(0.7),
                    { BackgroundTransparency = 1 }):Play()
                if etiqueta then
                    TS:Create(etiqueta, TweenInfo.new(0.6),
                        { TextTransparency = 1 }):Play()
                end
                task.wait(0.9)
                for _, o in ipairs({ negro, etiqueta }) do
                    if o and o.Parent then o:Destroy() end
                end
            end)
        end

        letrasGigantes = function(texto, segundos)
            local sg = cineGui()
            local marco = Instance.new("Frame")
            marco.Size = UDim2.fromScale(1, 1)
            marco.BackgroundColor3 = Color3.new(0, 0, 0)
            marco.BackgroundTransparency = 1
            marco.BorderSizePixel = 0
            marco.ZIndex = 120
            marco.Parent = sg
            local l = Instance.new("TextLabel")
            l.AnchorPoint = Vector2.new(0.5, 0.5)
            l.Position = UDim2.fromScale(0.5, 0.5)
            l.Size = UDim2.new(0.9, 0, 0.4, 0)
            l.BackgroundTransparency = 1
            l.Font = Enum.Font.GothamBlack
            l.TextScaled = true
            l.TextWrapped = true
            l.TextColor3 = Color3.fromRGB(255, 210, 60)
            l.Text = ""
            l.ZIndex = 121
            l.Parent = marco
            task.spawn(function()
                for i = 1, #texto do
                    if not l.Parent then break end
                    l.Text = texto:sub(1, i)
                    task.wait(0.03)
                end
                task.wait(math.max(1, tonumber(segundos) or 4))
                if marco.Parent then marco:Destroy() end
            end)
        end

        alarma = function(veces)
            veces = math.max(1, math.min(20, tonumber(veces) or 6))
            local sg = cineGui()
            local rojo = Instance.new("Frame")
            rojo.Size = UDim2.fromScale(1, 1)
            rojo.BackgroundColor3 = Color3.fromRGB(180, 20, 20)
            rojo.BackgroundTransparency = 1
            rojo.BorderSizePixel = 0
            rojo.ZIndex = 140
            rojo.Parent = sg
            task.spawn(function()
                for _ = 1, veces do
                    if not rojo.Parent then break end
                    TS:Create(rojo, TweenInfo.new(0.18),
                        { BackgroundTransparency = 0.55 }):Play()
                    task.wait(0.22)
                    TS:Create(rojo, TweenInfo.new(0.18),
                        { BackgroundTransparency = 1 }):Play()
                    task.wait(0.22)
                end
                if rojo.Parent then rojo:Destroy() end
            end)
        end

        --------------------------------------------------------- universal
        abrirTodosLosCofres = function()
            local abiertos = 0
            for _, o in ipairs(workspace:GetDescendants()) do
                local nombre = (o.Name or ""):lower()
                if o:IsA("Model") and nombre:find("chest", 1, true)
                    and not nombre:find("frog", 1, true) then
                    local prompt = promptDe(o, { "open", "abrir" })
                    if prompt and dispararPrompt(prompt) then
                        abiertos = abiertos + 1
                        task.wait(0.05)
                    end
                end
            end
            registrar("Cofres abiertos: " .. abiertos)
            return abiertos
        end

        soltarCajas = function(cuantas)
            local spawn
            for _, o in ipairs(todosRemotes()) do
                if (o.Name or ""):lower():find("supply", 1, true) then
                    spawn = o
                    break
                end
            end
            if not spawn then return 0 end
            for _ = 1, (tonumber(cuantas) or 3) do
                pcall(function() spawn:FireServer() end)
                task.wait(0.35)
            end
            return tonumber(cuantas) or 3
        end

        plantarBosque = function()
            local r = hrp()
            local plantar
            for _, o in ipairs(todosRemotes()) do
                if (o.Name or ""):lower():find("plant", 1, true) then
                    plantar = o
                    break
                end
            end
            if not plantar or not r then return 0 end
            local brotes = candidatos({ p = { "Sapling" } }, nil)
            if #brotes == 0 then return 0 end
            local ini, fin = remotesArrastre()
            local brote = brotes[1]
            if ini then dispararDrag(ini, refItem(brote)) end
            local n = 0
            for i = 1, 40 do
                local ang = (i / 40) * math.pi * 2
                local radio = 20 + (i % 4) * 6
                local pos = r.Position + Vector3.new(
                    math.cos(ang) * radio, 0, math.sin(ang) * radio)
                local piso = sueloDebajo(pos, r.Position.Y + 40)
                if piso then
                    n = n + 1
                    task.spawn(function()
                        pcall(function()
                            plantar:InvokeServer(refItem(brote), piso)
                        end)
                    end)
                    task.wait(0.04)
                end
            end
            if fin then dispararDrag(fin, refItem(brote)) end
            return n
        end

        pingATodos = function()
            local ping
            for _, o in ipairs(todosRemotes()) do
                if (o.Name or ""):lower():find("ping", 1, true) then
                    ping = o
                    break
                end
            end
            if not ping then return false end
            local r = hrp()
            pcall(function() ping:FireServer(r and r.Position or Vector3.zero) end)
            pcall(function() ping:FireServer() end)
            return true
        end

        espantarMurcielagos = function()
            local r
            for _, o in ipairs(todosRemotes()) do
                if (o.Name or ""):lower():find("bat", 1, true) then
                    r = o
                    break
                end
            end
            if not r then return false end
            pcall(function() r:FireServer() end)
            return true
        end

        forzarCiclo = function(cual)
            local encontrados = {}
            for _, o in ipairs(todosRemotes()) do
                local n = (o.Name or ""):lower()
                if o:IsA("RemoteEvent") and (n:find("night", 1, true)
                    or n:find("day", 1, true)) then
                    table.insert(encontrados, o)
                end
            end
            if #encontrados == 0 then return false end
            for _, o in ipairs(encontrados) do
                pcall(function() o:FireServer() end)
                pcall(function() o:FireServer(cual) end)
            end
            return true
        end

        estallidoUniversal = function()
            task.spawn(function()
                pcall(function()
                    abrirTodosLosCofres()
                    soltarCajas(3)
                    plantarBosque()
                    pingATodos()
                    espantarMurcielagos()
                    forzarCiclo("Night")
                end)
                nota("Estallido universal lanzado.")
            end)
        end

        modoEpico = function(mensaje, conNegro)
            if not mensaje or mensaje == "" then
                mensaje = "Un admin se ha unido al juego"
            end
            task.spawn(function()
                local ok = pcall(function()
                    golpeSonoro()
                    if conNegro then
                        pantallaNegra(S.negroSeg, mensaje)
                    else
                        letrasGigantes(mensaje, 4)
                    end
                    task.wait(0.3)
                    avalancha(mensaje)
                    estallidoUniversal()
                    task.wait(1)
                    alarma(3)
                end)
                if not ok then nota("Error en modo epico. F9.") end
            end)
        end

        anunciar = function(mensaje, conCartel, conChat)
            if not mensaje or mensaje == "" then
                mensaje = "Un admin se ha unido al juego"
            end
            task.spawn(function()
                pcall(function()
                    if conCartel then
                        dispararAdminEvent(mensaje)
                        mostrarSistema(mensaje, true)
                    end
                    if conChat then mandarChat(mensaje, S.marcoChat) end
                end)
            end)
        end

        volcarAdmin = function()
            local lineas = { "===== ForyxeAdmin_V3 =====" }
            local c = carpetaAdmin()
            if not c then
                table.insert(lineas, "NO EXISTE.")
            else
                for _, o in ipairs(c:GetDescendants()) do
                    table.insert(lineas, o.ClassName .. " | " .. o:GetFullName())
                end
            end
            table.insert(lineas, "===== fin =====")
            volcar(table.concat(lineas, "\n"), "conexiones")
            activarPestana("Log")
            nota("Volcado en Log.")
        end

        volcar = function(texto, cual)
            if cual == "conexiones" then
                volcadoConexiones = texto
            elseif cual == "guis" then
                volcadoGuis = texto
            end
            volcado = (volcado ~= "" and (volcado .. "\n\n") or "") .. texto
            if cajaVolcado then cajaVolcado.Text = volcado end
            print(texto)
        end

        copiar = function(texto)
            if not texto or texto == "" then
                nota("No hay nada que copiar.")
                return
            end
            local fn = nil
            if typeof(setclipboard) == "function" then
                fn = setclipboard
            elseif typeof(toclipboard) == "function" then
                fn = toclipboard
            end
            if not fn then
                nota("Sin portapapeles.")
                return
            end
            nota(pcall(fn, texto) and ("Copiado (" .. #texto .. ").")
                or "No pude copiar.")
        end

        actualizarEstado()
        escanearRemotes()
        nota("Modulos listos. Revision de remotes activa.")
    end)

    if not okMods then
        print("[VS99] FALLO al cargar modulos:", errMods)
        nota("Fallo en modulos: " .. tostring(errMods))
    end

    conectar(lp.Idled, function()
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end)

    conectar(gui.Destroying, function()
        generando.cancelar = true
        for _, c in ipairs(conexiones) do
            pcall(function() c:Disconnect() end)
        end
        conexiones = {}
        llamar(restaurarVida)
        llamar(limpiarBadges)
        local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if h and S.speed > 16 then pcall(function() h.WalkSpeed = 16 end) end
        if getgenv().VS99 == gui then getgenv().VS99 = nil end
    end)

    local borrados = 0
    llamar(function() borrados = limpiarClonesViejos() end)
    nota(borrados > 0 and ("v64 | borre " .. borrados .. " clones falsos.")
        or "v64 cargada.")
end)

if not okTodo then
    print("[VS99] ERROR DE INTERFAZ:", errTodo)
    title.Text = "FALLO AL CARGAR"
    title.TextColor3 = Color3.fromRGB(255, 120, 120)
    notaLabel.Text = "ERROR: " .. tostring(errTodo)
    notaLabel.Visible = true
    notaLabel.TextColor3 = Color3.fromRGB(255, 170, 170)
    notaLabel.TextSize = 12
end

print("[VS99] v64 terminado, interfaz " .. (okTodo and "OK" or "FALLIDA"))
