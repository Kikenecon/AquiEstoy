--[[
    AquiEstoy - WoW 3.3.5a
    Autor: Kikenecon (https://github.com/Kikenecon)

    Cuando abres el mapa del mundo (grande o pequeno) o el mapa de zona
    de campo de batalla (Shift+M), dibuja sobre tu personaje:
      - Dos ondas circulares que se expanden sin parar
      - Un brillo central que late
      - Una onda gigante que se cierra sobre ti al abrir el mapa
      - (Opcional) Lineas en cruz que atraviesan todo el mapa
    Configuracion: /aquiestoy  (o /ae)
]]

local ADDON_NAME = "AquiEstoy"
local VERSION    = "1.2.0"
local DB_VERSION = 2

local DEFAULTS = {
    enabled     = true,   -- addon encendido
    intro       = true,   -- onda gigante al abrir el mapa
    lines       = false,  -- lineas en cruz (opcional)
    battlefield = true,   -- tambien en el mapa de zona (Shift+M)
    size        = 1.0,    -- tamano de los efectos
    speed       = 1.0,    -- velocidad de las ondas
    color       = { 1.0, 0.15, 0.15 },
    -- Donde se activa el addon
    zones       = { world = true, pvp = true, arena = true, party = true, raid = true },
}

-- Tipos de lugar (IsInInstance devuelve "none", "pvp", "arena", "party" o "raid")
local ZONES = {
    { key = "world", label = "Mundo abierto",     cmd = "mundo"    },
    { key = "pvp",   label = "Campos de batalla", cmd = "bg"       },
    { key = "arena", label = "Arenas",            cmd = "arena"    },
    { key = "party", label = "Mazmorras",         cmd = "mazmorra" },
    { key = "raid",  label = "Bandas (raids)",    cmd = "banda"    },
}

local function CurrentZoneKey()
    local _, instanceType = IsInInstance()
    if not instanceType or instanceType == "none" then return "world" end
    return instanceType
end

local function ZoneLabel(key)
    for _, z in ipairs(ZONES) do
        if z.key == key then return z.label end
    end
    return key
end

-- Colores rapidos: nombre, r, g, b
local PRESETS = {
    { "rojo",     1.0, 0.15, 0.15 },
    { "naranja",  1.0, 0.5,  0.0  },
    { "amarillo", 1.0, 0.9,  0.1  },
    { "verde",    0.2, 1.0,  0.2  },
    { "cian",     0.1, 1.0,  1.0  },
    { "azul",     0.2, 0.6,  1.0  },
    { "morado",   0.8, 0.3,  1.0  },
    { "rosa",     1.0, 0.4,  0.8  },
    { "blanco",   1.0, 1.0,  1.0  },
    { "negro",    0.05, 0.05, 0.05 },
}

local TEX_RING     = "Interface\\Cooldown\\ping4"
local TEX_GLOW     = "Interface\\Cooldown\\star4"
local TEX_FALLBACK = "Interface\\Buttons\\UI-ActionButton-Border"
local TEX_SOLID    = "Interface\\Buttons\\WHITE8X8"
local TEX_ARROW    = "Interface\\Minimap\\MinimapArrow"

local PERIOD     = 1.2   -- segundos que tarda cada onda (a velocidad 1)
local INTRO_TIME = 0.8   -- duracion de la onda gigante al abrir el mapa

local db
local markers = {}
local options        -- ventana de configuracion
local preview        -- marcador de la vista previa

local sin, max, min, floor = math.sin, math.max, math.min, math.floor

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffff3333Aqui|rEstoy: " .. msg)
end

-- Copia una tabla (para no compartir la de DEFAULTS con la configuracion guardada)
local function CopyValue(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = x end
    return t
end

local function FindPreset(name)
    for _, p in ipairs(PRESETS) do
        if p[1] == name then return p end
    end
end

-- ---------------------------------------------------------------
-- Marcador (el efecto visual)
-- ---------------------------------------------------------------
local function NewTexture(frame, path, blend, layer)
    local t = frame:CreateTexture(nil, layer or "OVERLAY")
    if not t:SetTexture(path) then
        t:SetTexture(TEX_FALLBACK)
    end
    t:SetBlendMode(blend or "ADD")
    t:Hide()
    return t
end

local function Place(tex, x, y, size)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", tex:GetParent(), "TOPLEFT", x, y)
    tex:SetWidth(size)
    tex:SetHeight(size)
end

local function HideAll(self)
    for _, tex in ipairs(self.textures) do
        tex:Hide()
    end
    self.visible = false
end

local function Marker_OnUpdate(self, elapsed)
    local x, y
    if self.isPreview then
        x, y = 0.5, 0.5
    else
        if not db.enabled or (self.isBattlefield and not db.battlefield)
           or db.zones[CurrentZoneKey()] == false then
            if self.visible then HideAll(self) end
            return
        end
        x, y = GetPlayerMapPosition("player")
        -- 0,0 = no estas en el mapa que se muestra (otro continente, instancia...)
        if not x or (x == 0 and y == 0) then
            if self.visible then HideAll(self) end
            return
        end
    end

    local w, h = self:GetWidth(), self:GetHeight()
    if not w or w == 0 then return end

    local px, py = x * w, -y * h
    local unit = max(w * 0.1, self.minUnit) * db.size
    local r, g, b = db.color[1], db.color[2], db.color[3]

    -- Ondas que se expanden (dos, desfasadas medio ciclo)
    local period = PERIOD / db.speed
    self.t = (self.t + elapsed) % period
    local p1 = self.t / period
    local p2 = (p1 + 0.5) % 1

    Place(self.ring1, px, py, unit * (0.3 + 1.9 * p1))
    self.ring1:SetVertexColor(r, g, b)
    self.ring1:SetAlpha(1 - p1)
    self.ring1:Show()

    Place(self.ring2, px, py, unit * (0.3 + 1.9 * p2))
    self.ring2:SetVertexColor(r, g, b)
    self.ring2:SetAlpha(1 - p2)
    self.ring2:Show()

    -- Brillo central que late
    local pulse = 0.5 + 0.5 * sin(GetTime() * 6 * db.speed)
    Place(self.glow, px, py, unit * (0.55 + 0.25 * pulse))
    self.glow:SetVertexColor(r, g, b)
    self.glow:SetAlpha(0.5 + 0.5 * pulse)
    self.glow:Show()

    -- Lineas en cruz (opcional)
    if db.lines then
        local thick = max(2, unit * 0.025)
        local a = 0.35 + 0.3 * pulse

        self.vline:ClearAllPoints()
        self.vline:SetPoint("TOP", self, "TOPLEFT", px, 0)
        self.vline:SetPoint("BOTTOM", self, "BOTTOMLEFT", px, 0)
        self.vline:SetWidth(thick)
        self.vline:SetVertexColor(r, g, b, a)
        self.vline:Show()

        self.hline:ClearAllPoints()
        self.hline:SetPoint("LEFT", self, "TOPLEFT", 0, py)
        self.hline:SetPoint("RIGHT", self, "TOPRIGHT", 0, py)
        self.hline:SetHeight(thick)
        self.hline:SetVertexColor(r, g, b, a)
        self.hline:Show()
    else
        self.vline:Hide()
        self.hline:Hide()
    end

    -- Onda gigante que se cierra sobre ti al abrir el mapa
    if self.introLeft > 0 then
        self.introLeft = self.introLeft - elapsed
        local q = max(self.introLeft, 0) / INTRO_TIME   -- 1 -> 0
        Place(self.introRing, px, py, unit * (0.6 + self.introScale * q))
        self.introRing:SetVertexColor(r, g, b)
        self.introRing:SetAlpha(min(1, 0.4 + q))
        self.introRing:Show()
    else
        self.introRing:Hide()
    end

    self.visible = true
end

local function Marker_OnShow(self)
    self.t = 0
    self.introLeft = db.intro and INTRO_TIME or 0
end

local function CreateMarker(parent, opts)
    if not parent or markers[parent] then return markers[parent] end
    opts = opts or {}

    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints(parent)
    f:SetFrameLevel(parent:GetFrameLevel() + (opts.levelOffset or 20))

    f.vline     = NewTexture(f, TEX_SOLID, "BLEND", "ARTWORK")
    f.hline     = NewTexture(f, TEX_SOLID, "BLEND", "ARTWORK")
    f.ring1     = NewTexture(f, TEX_RING)
    f.ring2     = NewTexture(f, TEX_RING)
    f.introRing = NewTexture(f, TEX_RING)
    f.glow      = NewTexture(f, TEX_GLOW)
    f.textures  = { f.vline, f.hline, f.ring1, f.ring2, f.introRing, f.glow }

    f.t = 0
    f.introLeft = 0
    f.visible = false
    f.minUnit = opts.minUnit or 40
    f.introScale = opts.introScale or 7
    f.isPreview = opts.isPreview
    f.isBattlefield = opts.isBattlefield

    f:SetScript("OnShow", Marker_OnShow)
    f:SetScript("OnUpdate", Marker_OnUpdate)

    markers[parent] = f
    return f
end

local function AttachBattlefield()
    if BattlefieldMinimap then
        CreateMarker(BattlefieldMinimap, { isBattlefield = true })
    end
end

-- ---------------------------------------------------------------
-- Ventana de configuracion
-- ---------------------------------------------------------------
local refreshing = false
local checks, swatches = {}, {}
local customSwatch, sizeSlider, speedSlider, offText, zoneStatus

local function RefreshOptions()
    if not options then return end
    refreshing = true

    for _, cb in ipairs(checks) do
        if cb.isZone then
            cb:SetChecked(db.zones[cb.key])
        else
            cb:SetChecked(db[cb.key])
        end
    end

    local here = CurrentZoneKey()
    local active = db.enabled and db.zones[here] ~= false
    zoneStatus:SetText("Ahora estás en: |cffffffff" .. ZoneLabel(here) .. "|r  -  "
        .. (active and "|cff00ff00ACTIVO|r" or "|cffff3333INACTIVO|r"))

    local r, g, b = db.color[1], db.color[2], db.color[3]
    customSwatch.fill:SetVertexColor(r, g, b)
    for _, sw in ipairs(swatches) do
        local p = sw.preset
        local same = math.abs(p[2] - r) < 0.01 and math.abs(p[3] - g) < 0.01 and math.abs(p[4] - b) < 0.01
        if same then
            sw.border:SetVertexColor(1, 1, 1)
        else
            sw.border:SetVertexColor(0, 0, 0)
        end
    end

    sizeSlider:SetValue(db.size)
    sizeSlider.UpdateLabel(db.size)
    speedSlider:SetValue(db.speed)
    speedSlider.UpdateLabel(db.speed)

    if db.enabled then offText:Hide() else offText:Show() end

    refreshing = false
end

local function SetColor(r, g, b)
    db.color[1], db.color[2], db.color[3] = r, g, b
    RefreshOptions()
end

local function OpenColorPicker()
    local r, g, b = db.color[1], db.color[2], db.color[3]
    ColorPickerFrame.func = nil
    ColorPickerFrame.opacityFunc = nil
    ColorPickerFrame.hasOpacity = false
    ColorPickerFrame.previousValues = { r, g, b }
    ColorPickerFrame:SetColorRGB(r, g, b)
    ColorPickerFrame.func = function()
        local nr, ng, nb = ColorPickerFrame:GetColorRGB()
        SetColor(nr, ng, nb)
    end
    ColorPickerFrame.cancelFunc = function(prev)
        prev = prev or ColorPickerFrame.previousValues
        SetColor(prev[1], prev[2], prev[3])
    end
    ColorPickerFrame:Hide()
    ShowUIPanel(ColorPickerFrame)
end

local function CreateSwatch(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(size)
    b:SetHeight(size)

    b.border = b:CreateTexture(nil, "BACKGROUND")
    b.border:SetTexture(TEX_SOLID)
    b.border:SetVertexColor(0, 0, 0)
    b.border:SetAllPoints()

    b.fill = b:CreateTexture(nil, "ARTWORK")
    b.fill:SetTexture(TEX_SOLID)
    b.fill:SetPoint("TOPLEFT", 2, -2)
    b.fill:SetPoint("BOTTOMRIGHT", -2, 2)

    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(TEX_SOLID)
    hl:SetVertexColor(1, 1, 1, 0.25)
    hl:SetAllPoints()

    return b
end

local function AddTooltip(frame, text)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(text)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function CreateCheck(parent, index, label, key, tip, x, y, isZone)
    local name = "AquiEstoyCheck" .. index
    local cb = CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", x, y)
    _G[name .. "Text"]:SetText(label)
    cb.key = key
    cb.isZone = isZone
    cb:SetScript("OnClick", function(self)
        local v = self:GetChecked() and true or false
        if isZone then
            db.zones[key] = v
        else
            db[key] = v
        end
        RefreshOptions()
    end)
    AddTooltip(cb, tip)
    checks[#checks + 1] = cb
    return cb
end

local function CreateSlider(parent, name, label, key, minV, maxV, y)
    local s = CreateFrame("Slider", name, parent, "OptionsSliderTemplate")
    s:SetPoint("TOPLEFT", 30, y)
    s:SetWidth(190)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(0.1)
    _G[name .. "Low"]:SetText(tostring(minV))
    _G[name .. "High"]:SetText(tostring(maxV))
    s.UpdateLabel = function(v)
        _G[name .. "Text"]:SetText(string.format("%s: %.1f", label, v))
    end
    s:SetScript("OnValueChanged", function(self, v)
        v = floor(v * 10 + 0.5) / 10
        self.UpdateLabel(v)
        if not refreshing then db[key] = v end
    end)
    return s
end

local function CreateButton(parent, name, text, width)
    local b = CreateFrame("Button", name, parent, "UIPanelButtonTemplate")
    b:SetWidth(width)
    b:SetHeight(22)
    b:SetText(text)
    return b
end

local function BuildOptions()
    if options then return options end

    local f = CreateFrame("Frame", "AquiEstoyOptions", UIParent)
    f:SetWidth(470)
    f:SetHeight(545)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    tinsert(UISpecialFrames, "AquiEstoyOptions")  -- se cierra con Escape

    local header = f:CreateTexture(nil, "ARTWORK")
    header:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
    header:SetWidth(300)
    header:SetHeight(64)
    header:SetPoint("TOP", 0, 12)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", header, "TOP", 0, -14)
    title:SetText("|cffff3333Aqui|rEstoy - Configuración")

    local close = CreateFrame("Button", "AquiEstoyOptionsClose", f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    -- Opciones (columna izquierda)
    CreateCheck(f, 1, "Activado", "enabled",
        "Enciende o apaga el efecto en el mapa.", 20, -36)
    CreateCheck(f, 2, "Onda al abrir el mapa", "intro",
        "Una onda gigante se cierra sobre ti\ncada vez que abres el mapa.", 20, -64)
    CreateCheck(f, 3, "Líneas en cruz", "lines",
        "Dos líneas (horizontal y vertical) que\natraviesan el mapa y se cruzan donde estás.", 20, -92)
    CreateCheck(f, 4, "Mapa de zona (Shift+M)", "battlefield",
        "Muestra el efecto también en el mapa\npequeño de zona / campo de batalla.", 20, -120)

    -- Color
    local colorLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    colorLabel:SetPoint("TOPLEFT", 26, -164)
    colorLabel:SetText("Color")

    customSwatch = CreateSwatch(f, 24)
    customSwatch:SetPoint("TOPLEFT", 26, -184)
    customSwatch:SetScript("OnClick", OpenColorPicker)
    AddTooltip(customSwatch, "Color actual.\nClic para elegir cualquier color.")

    local pickBtn = CreateButton(f, "AquiEstoyPickColor", "Elegir cualquier color...", 170)
    pickBtn:SetPoint("LEFT", customSwatch, "RIGHT", 8, 0)
    pickBtn:SetScript("OnClick", OpenColorPicker)

    for i, p in ipairs(PRESETS) do
        local sw = CreateSwatch(f, 24)
        local col = (i - 1) % 5
        local row = floor((i - 1) / 5)
        sw:SetPoint("TOPLEFT", 26 + col * 32, -220 - row * 30)
        sw.fill:SetVertexColor(p[2], p[3], p[4])
        sw.preset = p
        sw:SetScript("OnClick", function() SetColor(p[2], p[3], p[4]) end)
        AddTooltip(sw, p[1]:sub(1, 1):upper() .. p[1]:sub(2))
        swatches[#swatches + 1] = sw
    end

    -- Sliders
    sizeSlider  = CreateSlider(f, "AquiEstoySizeSlider",  "Tamaño",    "size",  0.5, 3, -305)
    speedSlider = CreateSlider(f, "AquiEstoySpeedSlider", "Velocidad", "speed", 0.5, 2, -355)

    -- Vista previa (columna derecha)
    local prevLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    prevLabel:SetPoint("TOPRIGHT", -95, -40)
    prevLabel:SetText("Vista previa")

    local box = CreateFrame("Frame", nil, f)
    box:SetWidth(180)
    box:SetHeight(180)
    box:SetPoint("TOPRIGHT", -30, -60)
    box:SetBackdrop({
        bgFile   = TEX_SOLID,
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    box:SetBackdropColor(0.08, 0.07, 0.05, 0.9)
    box:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)

    local arrow = box:CreateTexture(nil, "ARTWORK")
    arrow:SetTexture(TEX_ARROW)
    arrow:SetWidth(28)
    arrow:SetHeight(28)
    arrow:SetPoint("CENTER")

    offText = box:CreateFontString(nil, "OVERLAY", "GameFontRedSmall")
    offText:SetPoint("BOTTOM", 0, 8)
    offText:SetText("(addon apagado)")

    preview = CreateMarker(box, { isPreview = true, minUnit = 28, introScale = 2.5, levelOffset = 5 })

    local testBtn = CreateButton(f, "AquiEstoyTest", "Probar onda", 88)
    testBtn:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -10)
    testBtn:SetScript("OnClick", function()
        preview.introLeft = INTRO_TIME
    end)

    local mapBtn = CreateButton(f, "AquiEstoyOpenMap", "Abrir mapa", 88)
    mapBtn:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", 0, -10)
    mapBtn:SetScript("OnClick", function()
        ToggleFrame(WorldMapFrame)
    end)

    local resetBtn = CreateButton(f, "AquiEstoyReset", "Restablecer todo", 180)
    resetBtn:SetPoint("TOP", box, "BOTTOM", 0, -40)
    resetBtn:SetScript("OnClick", function()
        for k, v in pairs(DEFAULTS) do
            db[k] = CopyValue(v)
        end
        RefreshOptions()
        Print("configuración restablecida.")
    end)

    -- Donde se activa
    local sep = f:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(TEX_SOLID)
    sep:SetVertexColor(0.6, 0.6, 0.6, 0.4)
    sep:SetHeight(1)
    sep:SetPoint("TOPLEFT", 22, -392)
    sep:SetPoint("TOPRIGHT", -22, -392)

    local zoneLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    zoneLabel:SetPoint("TOPLEFT", 26, -404)
    zoneLabel:SetText("¿Dónde se activa?")

    zoneStatus = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    zoneStatus:SetPoint("TOPRIGHT", -28, -406)

    local zoneTips = {
        world = "Zonas normales del mundo, ciudades\ny Conquista del Invierno.",
        pvp   = "Garganta Grito de Guerra, Arathi, Valle de Alterac,\nOjo de la Tormenta, Playa de los Ancestros, Isla de la Conquista.",
        arena = "Partidas de arena.",
        party = "Mazmorras de 5 jugadores.\n(Algunas mazmorras antiguas no muestran\ntu posición en el mapa.)",
        raid  = "Bandas de 10 y 25 jugadores.",
    }
    for i, z in ipairs(ZONES) do
        local col = (i - 1) % 3
        local row = floor((i - 1) / 3)
        CreateCheck(f, 10 + i, z.label, z.key, zoneTips[z.key],
            20 + col * 145, -424 - row * 28, true)
    end

    local function SetZones(world, pvp, arena, party, raid)
        db.zones.world, db.zones.pvp, db.zones.arena = world, pvp, arena
        db.zones.party, db.zones.raid = party, raid
        RefreshOptions()
    end

    local allBtn = CreateButton(f, "AquiEstoyZonesAll", "Siempre", 80)
    allBtn:SetPoint("TOPLEFT", 26, -486)
    allBtn:SetScript("OnClick", function() SetZones(true, true, true, true, true) end)
    AddTooltip(allBtn, "Activo en todas partes.")

    local pvpBtn = CreateButton(f, "AquiEstoyZonesPvP", "Solo BG y arenas", 130)
    pvpBtn:SetPoint("LEFT", allBtn, "RIGHT", 6, 0)
    pvpBtn:SetScript("OnClick", function() SetZones(false, true, true, false, false) end)

    local pveBtn = CreateButton(f, "AquiEstoyZonesPvE", "Solo mazmorras y bandas", 170)
    pveBtn:SetPoint("LEFT", pvpBtn, "RIGHT", 6, 0)
    pveBtn:SetScript("OnClick", function() SetZones(false, false, false, true, true) end)

    local footer = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    footer:SetPoint("BOTTOM", 0, 18)
    footer:SetText("v" .. VERSION .. "  -  por Kikenecon  -  github.com/Kikenecon")

    f:SetScript("OnShow", RefreshOptions)

    options = f
    return f
end

local function ToggleOptions()
    BuildOptions()
    if options:IsShown() then
        options:Hide()
    else
        options:Show()
    end
end

-- Entrada en Interfaz > AddOns (menu de Blizzard)
local function CreateBlizzardPanel()
    local panel = CreateFrame("Frame")
    panel.name = ADDON_NAME

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("|cffff3333Aqui|rEstoy  v" .. VERSION)

    local desc = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetText("Marca tu posición en el mapa con una onda muy visible.\nAutor: Kikenecon - github.com/Kikenecon")
    desc:SetJustifyH("LEFT")

    local btn = CreateButton(panel, "AquiEstoyBlizzOpen", "Abrir configuración", 180)
    btn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
    btn:SetScript("OnClick", function()
        HideUIPanel(InterfaceOptionsFrame)
        HideUIPanel(GameMenuFrame)
        BuildOptions()
        options:Show()
    end)

    InterfaceOptions_AddCategory(panel)
end

-- ---------------------------------------------------------------
-- Eventos
-- ---------------------------------------------------------------
local function InitDB()
    AquiEstoyDB = AquiEstoyDB or {}
    db = AquiEstoyDB

    -- v1.0 guardaba el color como nombre ("rojo")
    if type(db.color) == "string" then
        local p = FindPreset(db.color)
        db.color = p and { p[2], p[3], p[4] } or nil
    end
    if type(db.color) ~= "table" then db.color = nil end

    -- v1.0 tenia las lineas encendidas por defecto: ahora van apagadas
    if (db.dbVersion or 1) < 2 then
        db.lines = false
    end
    db.dbVersion = DB_VERSION

    for k, v in pairs(DEFAULTS) do
        if db[k] == nil then
            db[k] = CopyValue(v)
        end
    end
    if type(db.zones) ~= "table" then db.zones = CopyValue(DEFAULTS.zones) end
    for k, v in pairs(DEFAULTS.zones) do
        if db.zones[k] == nil then db.zones[k] = v end
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:SetScript("OnEvent", function(self, event, arg1)
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        -- actualiza el "Ahora estas en..." de la ventana
        RefreshOptions()
    elseif event == "ADDON_LOADED" then
        if arg1 == ADDON_NAME then
            InitDB()
        elseif arg1 == "Blizzard_BattlefieldMinimap" and db then
            AttachBattlefield()
        end
    elseif event == "PLAYER_LOGIN" then
        CreateMarker(WorldMapDetailFrame)
        if IsAddOnLoaded("Blizzard_BattlefieldMinimap") then
            AttachBattlefield()
        end
        CreateBlizzardPanel()
        Print("cargado. Abre el mapa (M) para verte. Configuración: /ae")
    end
end)

-- ---------------------------------------------------------------
-- Comandos
-- ---------------------------------------------------------------
local function OnOff(v) return v and "|cff00ff00ON|r" or "|cffff0000OFF|r" end

local function ShowHelp()
    Print("comandos:")
    Print("  /ae  - abrir la ventana de configuración")
    Print("  /ae on | off  - encender / apagar (ahora " .. OnOff(db.enabled) .. ")")
    Print("  /ae color <nombre>  - rojo, naranja, amarillo, verde, cian, azul, morado, rosa, blanco, negro")
    Print("  /ae tam <0.5 - 3>  - tamaño (ahora " .. db.size .. ")")
    Print("  /ae lineas  - líneas en cruz " .. OnOff(db.lines))
    Print("  /ae intro  - onda al abrir el mapa " .. OnOff(db.intro))
    Print("  /ae zona  - mapa de zona Shift+M " .. OnOff(db.battlefield))
    local list = {}
    for _, z in ipairs(ZONES) do
        list[#list + 1] = z.cmd .. " " .. OnOff(db.zones[z.key])
    end
    Print("  /ae lugar <tipo>  - activar/quitar en: " .. table.concat(list, ", "))
    Print("  /ae lugar todo  - activo en todas partes")
end

SLASH_AQUIESTOY1 = "/aquiestoy"
SLASH_AQUIESTOY2 = "/ae"
SlashCmdList["AQUIESTOY"] = function(msg)
    local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()
    arg = (arg or ""):lower()

    if cmd == "" or cmd == "config" or cmd == "opciones" then
        ToggleOptions()
        return
    elseif cmd == "on" then
        db.enabled = true
        Print("encendido " .. OnOff(true))
    elseif cmd == "off" then
        db.enabled = false
        Print("apagado " .. OnOff(false))
    elseif cmd == "color" then
        local p = FindPreset(arg)
        if p then
            db.color = { p[2], p[3], p[4] }
            Print("color: " .. arg)
        else
            Print("color no válido. Usa /ae para elegir cualquier color en la ventana.")
        end
    elseif cmd == "tam" or cmd == "size" then
        local n = tonumber(arg)
        if n and n >= 0.5 and n <= 3 then
            db.size = n
            Print("tamaño: " .. n)
        else
            Print("pon un número entre 0.5 y 3. Ejemplo: /ae tam 1.5")
        end
    elseif cmd == "lineas" then
        db.lines = not db.lines
        Print("líneas en cruz " .. OnOff(db.lines))
    elseif cmd == "intro" then
        db.intro = not db.intro
        Print("onda al abrir el mapa " .. OnOff(db.intro))
    elseif cmd == "zona" then
        db.battlefield = not db.battlefield
        Print("mapa de zona (Shift+M) " .. OnOff(db.battlefield))
    elseif cmd == "lugar" then
        if arg == "todo" then
            for _, z in ipairs(ZONES) do db.zones[z.key] = true end
            Print("activo en todas partes")
        else
            local found
            for _, z in ipairs(ZONES) do
                if z.cmd == arg then found = z end
            end
            if found then
                db.zones[found.key] = not db.zones[found.key]
                Print(found.label .. " " .. OnOff(db.zones[found.key]))
            else
                Print("lugar no válido. Usa: mundo, bg, arena, mazmorra, banda o todo")
            end
        end
    else
        ShowHelp()
        return
    end
    RefreshOptions()
end
