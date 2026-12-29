local Build = loadstring(game:HttpGet("https://raw.githubusercontent.com/SpooferedGuy/UI-Library-Spoof/main/Ui-Library.lua"))()
local UI = Build({
    Title = "Spoof Hub, by SpooferedGuy",
    ScriptName = "SpoofHub - R6Scripts",
})

-- ============================================
-- AUTO EXECUTE ON TELEPORT (injeta na aba Settings da library)
-- ============================================
local queueteleport = (type(queue_on_teleport) == "function" and queue_on_teleport)
    or (syn and syn.queue_on_teleport)
    or (fluxus and fluxus.queue_on_teleport)

local AUTO_EXECUTE_URL = "https://raw.githubusercontent.com/SpooferedGuy/R6-Scripts/refs/heads/main/Spoof-Hub.lua"

local KeepAutoExecute = true
local TeleportCheck = false

game:GetService("Players").LocalPlayer.OnTeleport:Connect(function(State)
    if not KeepAutoExecute or TeleportCheck or not queueteleport then return end
    TeleportCheck = true
    pcall(queueteleport, "loadstring(game:HttpGet('" .. AUTO_EXECUTE_URL .. "'))()")
end)

-- Localiza a página da aba Settings (a que tem o TextBox de nome de config)
local SettingsPage
local Container = UI.Main:FindFirstChildWhichIsA("Frame") -- pode não ser o Container direto
-- procura o Container real: Frame filho do Main que contém ScrollingFrames de abas
for _, child in ipairs(UI.Main:GetChildren()) do
    if child:IsA("Frame") then
        for _, sub in ipairs(child:GetChildren()) do
            if sub:IsA("ScrollingFrame") then
                -- achou o Container
                for _, page in ipairs(child:GetChildren()) do
                    if page:IsA("ScrollingFrame") then
                        local box = page:FindFirstChildWhichIsA("TextBox", true)
                        if box and box.PlaceholderText == "Enter a configuration name..." then
                            SettingsPage = page
                            break
                        end
                    end
                end
            end
        end
        if SettingsPage then break end
    end
end

if SettingsPage then
    -- Constrói o toggle manualmente no mesmo estilo da library
    local TweenService = game:GetService("TweenService")
    local THEME = {
        Secondary = Color3.fromRGB(35, 35, 42),
        Tertiary  = Color3.fromRGB(45, 45, 55),
        Accent    = Color3.fromRGB(220, 50, 50),
        Text      = Color3.fromRGB(240, 240, 245),
    }
    local FONT     = Enum.Font.GothamMedium
    local FONTBOLD = Enum.Font.GothamBold

    local state = true
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 45)
    frame.BackgroundColor3 = THEME.Secondary
    frame.BorderSizePixel = 0
    frame.Parent = SettingsPage

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 12)
    pad.PaddingBottom = UDim.new(0, 12)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)
    pad.Parent = frame

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, -90, 1, 0)
    lbl.Font = FONT
    lbl.Text = "Auto Execute on Teleport"
    lbl.TextColor3 = THEME.Text
    lbl.TextSize = 19
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame

    local switch = Instance.new("TextButton")
    switch.Size = UDim2.fromOffset(60, 30)
    switch.Position = UDim2.new(1, -60, 0.5, -15)
    switch.BackgroundColor3 = THEME.Accent
    switch.BorderSizePixel = 0
    switch.Text = ""
    switch.AutoButtonColor = false
    switch.Parent = frame

    local sCorner = Instance.new("UICorner")
    sCorner.CornerRadius = UDim.new(0, 15)
    sCorner.Parent = switch

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(21, 21)
    knob.Position = UDim2.new(1, -25, 0.5, -10)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    knob.Parent = switch

    local kCorner = Instance.new("UICorner")
    kCorner.CornerRadius = UDim.new(0, 11)
    kCorner.Parent = knob

    local function tween(o, t, p)
        TweenService:Create(o,
            TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            p):Play()
    end

    switch.MouseButton1Click:Connect(function()
        state = not state
        KeepAutoExecute = state
        if not state then TeleportCheck = false end
        tween(switch, 0.15, {
            BackgroundColor3 = state and THEME.Accent or THEME.Tertiary
        })
        tween(knob, 0.15, {
            Position = state and UDim2.new(1, -25, 0.5, -10) or UDim2.fromOffset(5, 5)
        })
    end)
end

local GenderTab    = UI.CreateTab("Gender🧬")
local CharacterTab = UI.CreateTab("Character👤")
local AnimationTab = UI.CreateTab("Animations💃")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- ============================================
-- PHYSICS (Spring original do OG-RC, adaptado para Weld do R6)
-- ============================================
local PhysicsEnabled = false
-- Multiplicadores do OG-RC: posição começa em 1 e rotação em 4.
local PositionPhysicsMultiply = 1
local RotationPhysicsMultiply = 4
local PhysicsRecords = {}
-- Pivô físico único do conjunto Mesh C (Rod, Sphere e Tip), em coordenadas
-- locais do Torso. Corresponde ao ponto de conexão usado como referência
-- pelo próprio conjunto; não altera os C0 neutros nem a posição-base dos meshes.
local MESH_C_PHYSICS_PIVOT = Vector3.new(0.0072, -0.9719, -0.5)
-- Um único estado de Spring por BasePart para o conjunto Mesh C + Mesh Cruel.
-- Isso impede que a ordem de pairs() escolha Springs diferentes a cada frame.
local PhysicsGroupStates = setmetatable({}, { __mode = "k" })
local PhysicsChildConnection
local PhysicsRemovedConnection
local PhysicsCharacter = nil

local Spring = {}
Spring.__index = Spring

function Spring.new(initial)
    local p0 = initial or Vector3.zero
    return setmetatable({
        _clock = os.clock,
        _time0 = os.clock(),
        _position0 = p0,
        _velocity0 = 0 * p0,
        _target = p0,
        _damper = 1,
        _speed = 1,
    }, Spring)
end

function Spring:Impulse(velocity)
    self.Velocity = self.Velocity + velocity
end

function Spring:SetTarget(value, doNotAnimate)
    if doNotAnimate then
        local now = self._clock()
        self._position0 = value
        self._velocity0 = 0 * value
        self._target = value
        self._time0 = now
    else
        self.Target = value
    end
end

function Spring:TimeSkip(delta)
    local now = self._clock()
    local position, velocity = self:_positionVelocity(now + delta)
    self._position0 = position
    self._velocity0 = velocity
    self._time0 = now
end

function Spring:_positionVelocity(now)
    local p0, v0, p1 = self._position0, self._velocity0, self._target
    local d, s = self._damper, self._speed
    local t = s * (now - self._time0)
    local d2 = d * d
    local h, si, co

    if d2 < 1 then
        h = math.sqrt(1 - d2)
        local ep = math.exp(-d * t) / h
        co, si = ep * math.cos(h * t), ep * math.sin(h * t)
    elseif d2 == 1 then
        h = 1
        local ep = math.exp(-d * t) / h
        co, si = ep, ep * t
    else
        h = math.sqrt(d2 - 1)
        local u = math.exp((-d + h) * t) / (2 * h)
        local v = math.exp((-d - h) * t) / (2 * h)
        co, si = u + v, u - v
    end

    local a0 = h * co + d * si
    local a1 = 1 - (h * co + d * si)
    local a2 = si / s
    local b0 = -s * si
    local b1 = s * si
    local b2 = h * co - d * si
    return a0 * p0 + a1 * p1 + a2 * v0,
        b0 * p0 + b1 * p1 + b2 * v0
end

function Spring.__index(self, key)
    if Spring[key] then return Spring[key] end
    if key == "Velocity" then
        local _, velocity = self:_positionVelocity(self._clock())
        return velocity
    elseif key == "Target" then
        return self._target
    elseif key == "Damper" then
        return self._damper
    elseif key == "Speed" then
        return self._speed
    end
end

function Spring.__newindex(self, key, value)
    local now = self._clock()
    if key == "Velocity" then
        local position = self:_positionVelocity(now)
        self._position0 = position
        self._velocity0 = value
        self._time0 = now
    elseif key == "Target" then
        local position, velocity = self:_positionVelocity(now)
        self._position0, self._velocity0 = position, velocity
        self._target, self._time0 = value, now
    elseif key == "Damper" then
        local position, velocity = self:_positionVelocity(now)
        self._position0, self._velocity0 = position, velocity
        self._damper, self._time0 = value, now
    elseif key == "Speed" then
        local position, velocity = self:_positionVelocity(now)
        self._position0, self._velocity0 = position, velocity
        self._speed, self._time0 = math.max(value, 0), now
    else
        rawset(self, key, value)
    end
end

local function physicsCFrameMultiply(cf, multiply)
    return CFrame.new(
        cf.Position.X * multiply.X,
        cf.Position.Y * multiply.Y,
        cf.Position.Z * multiply.Z
    ) * cf.Rotation
end

local function physicsVectorIsQuiet(vector, limit)
    -- O limite pode ser um número único ou um Vector3 com tolerância por eixo.
    -- A chamada do loop fornece Vector3, portanto comparar um número diretamente
    -- com `limit` causava o erro: attempt to compare number <= Vector3.
    local limitX, limitY, limitZ
    if typeof(limit) == "Vector3" then
        limitX, limitY, limitZ = limit.X, limit.Y, limit.Z
    else
        local scalarLimit = math.abs(tonumber(limit) or 0)
        limitX, limitY, limitZ = scalarLimit, scalarLimit, scalarLimit
    end

    return math.abs(vector.X) <= limitX
        and math.abs(vector.Y) <= limitY
        and math.abs(vector.Z) <= limitZ
end

local BUTT_PHYSICS_NAMES = {
    ["Left Butt Custom"] = true, ["Right Butt Custom"] = true,
    ["Left Butt Overlay"] = true, ["Right Butt Overlay"] = true,
    ["Femboy Left Butt Custom"] = true, ["Femboy Right Butt Custom"] = true,
    ["Femboy Left Butt Overlay"] = true, ["Femboy Right Butt Overlay"] = true,
    ["Trans Left Butt"] = true, ["Trans Right Butt"] = true,
    ["Trans Left Butt Overlay"] = true, ["Trans Right Butt Overlay"] = true,
}

-- Normaliza os nomes dos meshes para uma identidade única de Physics.
-- Os nomes visuais dos Instances não são alterados; somente a chave interna
-- usada para selecionar perfil e pivô é padronizada.
local PHYSICS_CANONICAL_NAMES = {
    ["Trans Left Breast"] = "Left Breast Custom",
    ["Trans Right Breast"] = "Right Breast Custom",
    ["Trans NLBreast"] = "NLBreast Custom",
    ["Trans NRBreast"] = "NRBreast Custom",
    ["Trans Clothing Breast"] = "Clothing Breast Custom",
}

local function getCanonicalPhysicsName(part)
    if not part then return nil end
    return PHYSICS_CANONICAL_NAMES[part.Name] or part.Name
end

local function getPhysicsProfile(part)
    local name = getCanonicalPhysicsName(part)
    if name == "MeshGroup_C_Rod" or name == "MeshGroup_C_Sphere"
        or name == "MeshGroup_C_Tip" then
        return "groupC"
    elseif name == "MeshGroup_C_Cruel" then
        -- O Mesh Cruel conserva física individual; não participa da correção do Mesh C.
        return "cruel"
    elseif BUTT_PHYSICS_NAMES[name] then
        return "butt"
    elseif name == "NLBreast Custom" or name == "NRBreast Custom" then
        return "breastNLNR"
    elseif name == "Clothing Breast Custom" then
        return "clothingBreast"
    elseif name == "Left Breast Custom" or name == "Right Breast Custom" then
        return "breast"
    end
    return nil
end

-- Um único offset por mesh lógico, compartilhado por Woman, Trans e Futanari.
-- Coordenadas locais do Weld.Part0/Torso, em studs.
local PHYSICS_PIVOT_OFFSETS = {
    ["Left Breast Custom"] = Vector3.new(0, 0.7, -0.3),       -- Tih Left
    ["Right Breast Custom"] = Vector3.new(0, 0.7, -0.3),      -- Tih Right
}

local function getIndividualPhysicsPivot(part)
    local canonicalName = getCanonicalPhysicsName(part)
    -- Breast Clothing tem escala variável. Usa o pivô superior calculado
    -- pelo próprio construtor do mesh, quando disponível, em vez de um
    -- deslocamento fixo que muda de posição conforme o Size/Scale.
    if canonicalName == "Clothing Breast Custom" then
        local topY = part:GetAttribute("PhysicsPivotTopY")
        if typeof(topY) == "number" and topY == topY then
            return Vector3.new(0, topY, 0)
        end
    elseif canonicalName == "NLBreast Custom" or canonicalName == "NRBreast Custom" then
        -- NL/NR também precisam girar ao redor da região de conexão,
        -- não do centro da peça. O pivô acompanha o Size atual do BasePart,
        -- evitando deslocamento fixo quando o mesh muda de escala.
        local topY = part:GetAttribute("PhysicsPivotTopY")
        if typeof(topY) ~= "number" or topY ~= topY then
            topY = part.Size.Y * 0.5
        end
        return Vector3.new(0, topY, 0)
    end
    local configured = PHYSICS_PIVOT_OFFSETS[canonicalName]
    if typeof(configured) == "Vector3" then
        return configured
    end
    return Vector3.zero
end

local function makePhysicsRecord(part)
    if not PhysicsEnabled or not part or not part:IsA("BasePart") then return false end
    if PhysicsCharacter and not part:IsDescendantOf(PhysicsCharacter) then return false end

    local profile = getPhysicsProfile(part)
    if not profile then return false end
    if PhysicsRecords[part] then return true end

    -- Os meshes R6 usam Weld (não Motor6D). O Weld já é criado antes
    -- de o mesh ser parentado ao Character; a busca recursiva também
    -- cobre variações em que a junta fique dentro de um filho.
    local weld = part:FindFirstChildWhichIsA("Weld", true)
        or part:FindFirstChildWhichIsA("Motor6D", true)
    if not weld and PhysicsCharacter then
        for _, joint in ipairs(PhysicsCharacter:GetDescendants()) do
            if (joint:IsA("Weld") or joint:IsA("Motor6D")) and joint.Part1 == part then
                weld = joint
                break
            end
        end
    end
    if not weld or not weld.Part0 or not weld.Part1 then return false end
    if weld.Part1 ~= part then return false end

    local base = weld.Part0
    local groupState
    local sharedGroupName
    if profile == "groupC" then
        sharedGroupName = "MeshC"
    elseif profile == "clothingBreast" or profile == "breastNLNR" then
        sharedGroupName = "BreastClothing"
    end
    if sharedGroupName then
        local groups = PhysicsGroupStates[base]
        if not groups then
            groups = {}
            PhysicsGroupStates[base] = groups
        end
        groupState = groups[sharedGroupName]
        if not groupState then
            groupState = {
                Spring = Spring.new(Vector3.zero),
                OriginCFrame = base.CFrame,
                -- Inicializado na criação do grupo: não depende de qual mesh
                -- (Rod/Sphere/Tip) for registrado ou processado primeiro.
                Pivot = sharedGroupName == "MeshC" and MESH_C_PHYSICS_PIVOT or nil,
                LastLocalVelocity = nil,
            }
            groups[sharedGroupName] = groupState
        end
    end
    local record = {
        Part = part,
        Base = base,
        Weld = weld,
        Spring = groupState and groupState.Spring or Spring.new(Vector3.new(0, 0, 0)),
        SharedState = groupState,
        CF = weld.C0,
        CF1 = weld.C1,
        LastAppliedC0 = weld.C0,
        LastAppliedC1 = weld.C1,
        OriginCFrame = base.CFrame,
        Size = part.Size,
        SpecialMesh = part:FindFirstChildOfClass("SpecialMesh"),
        MeshScale = nil,
        Scale = profile == "butt",
        Profile = profile,
        -- Cada mesh Woman possui seu próprio pivô configurável acima.
        PivotOffset = getIndividualPhysicsPivot(part),
    }
    if record.SpecialMesh then
        record.MeshScale = record.SpecialMesh.Scale
    end
    if groupState and sharedGroupName == "BreastClothing"
        and getCanonicalPhysicsName(part) == "Clothing Breast Custom" then
        -- Mantém a regra específica do conjunto Breast Clothing.
        groupState.Pivot = record.CF.Position + Vector3.new(0, 0.3, 0.4)
    end

    if profile == "breast" or profile == "clothingBreast" or profile == "breastNLNR" or profile == "groupC" or profile == "cruel" then
        record.Spring.Target = Vector3.new(5, 5, 5)
        if profile == "groupC" then
            record.Spring.Speed = 8
            record.Spring.Damper = 0.55
        elseif profile == "clothingBreast" or profile == "breastNLNR" then
            record.Spring.Speed = 10
            record.Spring.Damper = 0.2
        else
            record.Spring.Speed = 10
            record.Spring.Damper = 0.2
        end
        record.PositionOffset = { X = "Y", Y = "Z", Z = "X" }
        -- Ajuste de profundidade aplicado somente ao deslocamento dinâmico da Physics.
        -- Não altera property.CF, Weld.C0 original nem a posição-base dos meshes.
        -- O conjunto compartilhado usa apenas rotação dinâmica; o deslocamento
        -- de profundidade é controlado pelo pivô de conexão, não por C0/Position.
        -- Valores idênticos evitam que pairs() escolha um driver diferente por frame.
        record.Position = { X = 0, Y = 0, Z = 0 }
        if profile == "breastNLNR" then
            -- NL/NR possuem o C0 orientado aproximadamente 180 graus no eixo X.
            -- O eixo Z local fica quase horizontal; portanto, mapear a velocidade
            -- vertical para Rotation.Z produz balanço lateral. A velocidade Y do
            -- Spring deve alimentar Rotation.X para gerar o arco vertical.
            record.RotationOffset = { X = "Y", Y = "Z", Z = "X" }
        elseif profile == "clothingBreast" then
            -- Compartilha o mesmo mapeamento vertical de NL/NR, pois os três
            -- meshes pertencem ao conjunto Breast Clothing.
            record.RotationOffset = { X = "Y", Y = "Z", Z = "X" }
        elseif profile == "groupC" then
            -- Rod, Sphere e Tip: correção vertical aplicada ao mesmo transform
            -- compartilhado, para os três meshes moverem juntos.
            record.RotationOffset = { X = "Y", Y = "Z", Z = "X" }
        else
            -- NL/NR e Cruel mantêm seus mapeamentos já existentes.
            record.RotationOffset = { X = "Y", Y = "Z", Z = "X" }
        end
        -- Um único perfil angular para os três membros do conjunto.
        record.Rotation = { X = 5, Y = -5, Z = -5 }
    elseif profile == "breastUV" then
        record.Spring.Target = Vector3.new(3.2, 3.2, 3.2)
        record.Spring.Speed = 7.5
        record.Spring.Damper = 0.35
        record.PositionOffset = { X = "Y", Y = "Z", Z = "X" }
        record.Position = { X = 0, Y = 0, Z = 0 }
        record.RotationOffset = { X = "Y", Y = "Z", Z = "Z" }
        record.Rotation = { X = 5, Y = -5, Z = 5 }
    else
        record.Spring.Target = Vector3.new(5, 5, 5)
        record.Spring.Speed = 15
        record.Spring.Damper = 0.065
        record.PositionOffset = { X = "X", Y = "Y", Z = "Z" }
        record.Position = { X = 0.5 / 100, Y = 0.5 / 95, Z = 0.5 / 100 }
        record.RotationOffset = { X = "Z", Y = "Y", Z = "X" }
        record.Rotation = { X = 2.5, Y = -5, Z = -2 }
    end

    PhysicsRecords[part] = record
    return true
end

-- Também pode ser chamado diretamente pelos criadores de mesh após o Parent.
local function registerPhysicsMesh(part)
    if not part or not part:IsA("BasePart") then return false end
    -- Ignore imediatamente peças que não participam da física. Isso evita
    -- criar milhares de tasks.defer durante a varredura do Character.
    if not getPhysicsProfile(part) then return false end
    if makePhysicsRecord(part) then return true end
    -- Algumas rotinas parentam o Part antes de concluir a criação do Weld.
    task.defer(function()
        if PhysicsEnabled and part.Parent and PhysicsCharacter
            and part:IsDescendantOf(PhysicsCharacter) then
            makePhysicsRecord(part)
        end
    end)
    return false
end

local function restorePhysicsRecord(record)
    local part, weld = record.Part, record.Weld
    if weld and weld.Parent then
        weld.C0 = record.CF
        weld.C1 = record.CF1
    end
    if part and part.Parent then
        part.Size = record.Size
        if record.SpecialMesh and record.SpecialMesh.Parent then
            record.SpecialMesh.Scale = record.MeshScale
        end
    end
end

local function scanPhysicsCharacter(character)
    if not character then return end
    for _, descendant in ipairs(character:GetDescendants()) do
        if descendant:IsA("BasePart") then
            registerPhysicsMesh(descendant)
        end
    end
end

local function setPhysicsEnabled(value)
    PhysicsEnabled = value and true or false
    if not PhysicsEnabled then
        for part, record in pairs(PhysicsRecords) do
            restorePhysicsRecord(record)
            PhysicsRecords[part] = nil
        end
    else
        scanPhysicsCharacter(PhysicsCharacter)
    end
end

local function watchPhysicsCharacter(character)
    if PhysicsChildConnection then
        PhysicsChildConnection:Disconnect()
        PhysicsChildConnection = nil
    end
    if PhysicsRemovedConnection then
        PhysicsRemovedConnection:Disconnect()
        PhysicsRemovedConnection = nil
    end
    for part, record in pairs(PhysicsRecords) do
        restorePhysicsRecord(record)
        PhysicsRecords[part] = nil
    end
    PhysicsCharacter = character
    PhysicsGroupStates = setmetatable({}, { __mode = "k" })
    if not character then return end

    -- DescendantAdded, em vez de apenas ChildAdded, cobre meshes inseridos
    -- em pastas/modelos e mudanças na estrutura do Character.
    PhysicsChildConnection = character.DescendantAdded:Connect(function(descendant)
        if descendant:IsA("BasePart") and getPhysicsProfile(descendant) then
            registerPhysicsMesh(descendant)
        end
    end)
    PhysicsRemovedConnection = character.DescendantRemoving:Connect(function(descendant)
        local record = PhysicsRecords[descendant]
        if record then
            restorePhysicsRecord(record)
            PhysicsRecords[descendant] = nil
        end
    end)
    scanPhysicsCharacter(character)
end

local physicsCharacterConnection = LocalPlayer.CharacterAdded:Connect(watchPhysicsCharacter)
if LocalPlayer.Character then
    watchPhysicsCharacter(LocalPlayer.Character)
end

RunService.Stepped:Connect(function(_, deltaTime)
    if not PhysicsEnabled then return end
    local character = PhysicsCharacter
    if not character or not character.Parent then return end

    -- A física do personagem local não pode depender de WorldToScreenPoint:
    -- em primeira pessoa o Torso pode ficar fora do enquadramento e bloquear
    -- completamente a atualização dos meshes. O OG usa esse filtro para
    -- otimizar personagens distantes; aqui processamos o personagem local.
    local dt = math.max(tonumber(deltaTime) or 0, 1 / 240)
    -- Os meshes C/Cruel são partes visuais de um único conjunto: um único
    -- cálculo de Spring por frame é reutilizado por todos os Welds do grupo.
    local groupTransformByState = {}
    for part, property in pairs(PhysicsRecords) do
        local weld = property.Weld
        local base = property.Base
        if not part.Parent or not weld or not weld.Parent or not base or not base.Parent then
            PhysicsRecords[part] = nil
            continue
        end

        -- Se o sistema de escala/roupa alterou a junta fora da física,
        -- adota o novo C0/C1 como pose neutra, sem acumular deslocamento.
        if weld.C0 ~= property.LastAppliedC0 or weld.C1 ~= property.LastAppliedC1 then
            property.CF = weld.C0
            property.CF1 = weld.C1
            property.Size = part.Size
            if property.SpecialMesh and property.SpecialMesh.Parent then
                property.MeshScale = property.SpecialMesh.Scale
            end
            if property.Profile == "clothingBreast" then
                local topY = part:GetAttribute("PhysicsPivotTopY")
                if typeof(topY) == "number" and topY == topY then
                    property.PivotOffset = Vector3.new(0, topY, 0)
                end
            end
        end

        local currentCFrame = base.CFrame
        local sharedState = property.SharedState
        if sharedState and groupTransformByState[sharedState] ~= nil then
            -- Um único delta em espaço do Part0/Torso é aplicado a todos os
            -- membros, preservando os offsets relativos de cada Weld.
            local sharedPivot = sharedState.Pivot or property.CF.Position
            weld.C0 = CFrame.new(sharedPivot)
                * groupTransformByState[sharedState]
                * CFrame.new(-sharedPivot)
                * property.CF
            property.LastAppliedC0 = weld.C0
            property.LastAppliedC1 = weld.C1
            property.OriginCFrame = currentCFrame
            continue
        end
        do
            local originCFrame = (sharedState and sharedState.OriginCFrame) or property.OriginCFrame
            local positionDistance = originCFrame.Position - currentCFrame.Position
            local lookDistance = originCFrame.LookVector - currentCFrame.LookVector
            local lookAxis = Vector3.new(lookDistance.X, lookDistance.Y, 0)

            local spring = property.Spring
            -- Teleporte/morph: descarta deltas extremos e reinicia a referência.
            if positionDistance.Magnitude > 12 or lookAxis.Magnitude > 1.5 then
                spring.Velocity = Vector3.zero
                property.OriginCFrame = currentCFrame
                if sharedState then
                    sharedState.OriginCFrame = currentCFrame
                    sharedState.LastLocalVelocity = base.CFrame:VectorToObjectSpace(base.AssemblyLinearVelocity)
                end
                weld.C0 = property.CF
                property.LastAppliedC0 = weld.C0
                if sharedState then
                    groupTransformByState[sharedState] = CFrame.identity
                end
                continue
            end
            spring:TimeSkip(dt)

            -- O delta de CFrame sozinho quase não representa o salto: em R6,
            -- parte da subida/queda vem da velocidade da assembly. Convertemos
            -- a velocidade do Torso para espaço local e usamos sua variação
            -- vertical como impulso adicional, limitado para evitar trancos.
            local motionInput = base.CFrame:VectorToObjectSpace(positionDistance + lookAxis)
            if sharedState then
                local localVelocity = base.CFrame:VectorToObjectSpace(base.AssemblyLinearVelocity)
                local previousVelocity = sharedState.LastLocalVelocity
                if previousVelocity then
                    local verticalDelta = localVelocity.Y - previousVelocity.Y
                    motionInput += Vector3.new(0, math.clamp(verticalDelta * 0.01, -0.6, 0.6), 0)
                end
                sharedState.LastLocalVelocity = localVelocity
            end
            spring:Impulse(motionInput)

            local velocity = spring.Velocity
            if not physicsVectorIsQuiet(velocity, Vector3.new(0.0015, 0.0015, 0.0015)) then
                local po, ro = property.PositionOffset, property.RotationOffset
                local pp, rp = property.Position, property.Rotation
                local vx, vy, vz = velocity.X, velocity.Y, velocity.Z
                local positionX = pp.X * (po.X == "X" and vx or po.X == "Y" and vy or vz) * PositionPhysicsMultiply
                local positionY = pp.Y * (po.Y == "X" and vx or po.Y == "Y" and vy or vz) * PositionPhysicsMultiply
                local positionZ = pp.Z * (po.Z == "X" and vx or po.Z == "Y" and vy or vz) * PositionPhysicsMultiply
                -- O jitter aleatório original criava Random.new() três vezes por peça
                -- a cada frame; um fator constante mantém a intensidade sem esse custo.
                local rotationX = math.rad(rp.X * (ro.X == "X" and vx or ro.X == "Y" and vy or vz) * 1.005) * RotationPhysicsMultiply
                local rotationY = math.rad(rp.Y * (ro.Y == "X" and vx or ro.Y == "Y" and vy or vz) * 1.005) * RotationPhysicsMultiply
                local rotationZ = math.rad(rp.Z * (ro.Z == "X" and vx or ro.Z == "Y" and vy or vz) * 1.005) * RotationPhysicsMultiply

                local scaleVector = Vector3.new(1, 1, 1)
                if property.Scale then
                    scaleVector = Vector3.new(
                        math.clamp(1 + rotationX / 4, 0.8, 1.1),
                        math.clamp(1 + rotationY / 4, 0.8, 1.1),
                        math.clamp(1 + rotationZ / 4, 0.8, 1.1)
                    )
                    if property.SpecialMesh and property.SpecialMesh.Parent then
                        local meshScale = property.MeshScale
                        property.SpecialMesh.Scale = Vector3.new(
                            meshScale.X * scaleVector.X,
                            meshScale.Y * scaleVector.Y,
                            meshScale.Z * scaleVector.Z
                        )
                    else
                        local baseSize = property.Size
                        part.Size = Vector3.new(
                            baseSize.X * scaleVector.X,
                            baseSize.Y * scaleVector.Y,
                            baseSize.Z * scaleVector.Z
                        )
                    end
                end

                local physicsTransform = physicsCFrameMultiply(
                    CFrame.new(positionX, positionY, positionZ),
                    { X = scaleVector.X, Y = scaleVector.Y, Z = scaleVector.Z }
                ) * CFrame.Angles(rotationX, rotationY, -rotationZ)

                -- A transformação é aplicada ao redor do topo do mesh (ponto
                -- de conexão com o Torso), e não ao centro da peça. Para NL/NR,
                -- PivotOffset permanece zero e o comportamento anterior é mantido.
                local pivot = property.PivotOffset or Vector3.zero
                if sharedState then
                    groupTransformByState[sharedState] = physicsTransform
                    local sharedPivot = sharedState.Pivot or property.CF.Position
                    weld.C0 = CFrame.new(sharedPivot)
                        * physicsTransform
                        * CFrame.new(-sharedPivot)
                        * property.CF
                else
                    weld.C0 = property.CF
                        * CFrame.new(pivot)
                        * physicsTransform
                        * CFrame.new(-pivot)
                end
                property.LastAppliedC0 = weld.C0
                property.LastAppliedC1 = weld.C1
            else
                -- Quando a velocidade do Spring cai abaixo do limite, o OG
                -- interrompe o cálculo. Aqui também removemos o último offset
                -- aplicado para o mesh não ficar preso numa pose inclinada.
                weld.C0 = property.CF
                weld.C1 = property.CF1
                if sharedState then
                    groupTransformByState[sharedState] = CFrame.identity
                end
                property.LastAppliedC0 = weld.C0
                property.LastAppliedC1 = weld.C1
                if property.Scale then
                    if property.SpecialMesh and property.SpecialMesh.Parent then
                        property.SpecialMesh.Scale = property.MeshScale
                    else
                        part.Size = property.Size
                    end
                end
            end
        end

        -- Atualiza a referência a cada frame; a física continua ativa
        -- independentemente da posição da câmera ou do modo de visão.
        property.OriginCFrame = currentCFrame
        if property.SharedState then
            property.SharedState.OriginCFrame = currentCFrame
        end
    end
end)


local WomanEnabled  = false
local MaleEnabled   = false
local FemboyEnabled = false
local TransEnabled  = false
local FutanariEnabled = false

_G.MeshsNippleColor = _G.MeshsNippleColor or Color3.fromRGB(255, 167, 169)
_G.MeshsBreastsScale = _G.MeshsBreastsScale or 1.0
_G.MeshsButtsScale   = _G.MeshsButtsScale   or 1.0
_G.MeshsLegsScale    = _G.MeshsLegsScale    or 1.0
_G.MeshsCruelScale   = _G.MeshsCruelScale   or 1.0

local OtherSetters = {}
local SelfSetters  = {}

-- ============================================
-- HELPER: força CastShadow = false no próximo frame
-- ============================================
local function killShadow(part)
    if not part then return end
    part.CastShadow = false
    task.defer(function()
        if part and part.Parent then
            part.CastShadow = false
        end
    end)
end

-- ============================================
-- CACHES GLOBAIS
-- ============================================
local CONTENT_BASE = "https://raw.githubusercontent.com/wagnerggskks-droid/Meshs/main/"
local FOLDER = ".Spoof-Hub/.Spoof Meshs"

if not isfolder(".Spoof-Hub") then
    makefolder(".Spoof-Hub")
end

if not isfolder(FOLDER) then
    makefolder(FOLDER)
end

local gca = getcustomasset or getsynasset

local _GLOBAL_ASSET_CACHE = {}
local _GLOBAL_HEIGHT_CACHE = {}

local function downloadFileShared(fileName)
    if _GLOBAL_ASSET_CACHE[fileName] then
        return _GLOBAL_ASSET_CACHE[fileName]
    end

    local safeName = fileName:gsub("%s+", "_")
    local filePath = FOLDER .. "/" .. safeName

    if not isfile(filePath) then
        local urlName = fileName:gsub("%s+", "%%20")
        local ok, data = pcall(game.HttpGet, game, CONTENT_BASE .. urlName)

        if ok and type(data) == "string" and #data > 0 then
            writefile(filePath, data)
        else
            return nil
        end
    end

    if not gca then
        return nil
    end

    local ok, asset = pcall(gca, filePath)

    if ok and type(asset) == "string" and #asset > 0 then
        _GLOBAL_ASSET_CACHE[fileName] = asset
        return asset
    end

    return nil
end

local function measureMeshHeightShared(meshUrl)
    if not meshUrl then return nil end
    if _GLOBAL_HEIGHT_CACHE[meshUrl] then return _GLOBAL_HEIGHT_CACHE[meshUrl] end

    local temp = Instance.new("Part")
    temp.Anchored = true
    temp.CanCollide = false
    temp.CanQuery = false
    temp.CanTouch = false
    temp.Transparency = 1
    temp.Size = Vector3.new(1, 1, 1)

    local sm = Instance.new("SpecialMesh")
    sm.MeshType = Enum.MeshType.FileMesh
    sm.MeshId = meshUrl
    sm.Scale = Vector3.new(1, 1, 1)
    sm.Parent = temp

    local model = Instance.new("Model")
    model.Parent = workspace
    temp.Parent = model

    RunService.Heartbeat:Wait()

    local ok, _, size = pcall(function() return model:GetBoundingBox() end)

    temp:Destroy()
    model:Destroy()

    if ok and size and size.Y > 0.01 then
        _GLOBAL_HEIGHT_CACHE[meshUrl] = size.Y
        return size.Y
    end
    return nil
end

-- ============================================
-- SCRIPT DE MESHS (WOMAN / FUTANARI)
-- ============================================
local function loadMeshsScript(targetPlayer, setterRegistry)
    local LP = targetPlayer or LocalPlayer
    local Character = LP.Character or LP.CharacterAdded:Wait()
    -- O gerenciador global precisa acompanhar explicitamente o personagem local
    -- que recebe os meshes Woman; não depender somente do CharacterAdded inicial.
    if LP == LocalPlayer then
        if PhysicsCharacter ~= Character then
            watchPhysicsCharacter(Character)
        else
            scanPhysicsCharacter(Character)
        end
    end
    local Humanoid = Character:WaitForChild("Humanoid", 5)
    if not Humanoid then return end
    if Humanoid.RigType ~= Enum.HumanoidRigType.R6 then return end

    local Torso     = Character:FindFirstChild("Torso")
    local LeftLeg   = Character:FindFirstChild("Left Leg")
    local RightLeg  = Character:FindFirstChild("Right Leg")
    local LeftArm   = Character:FindFirstChild("Left Arm")
    local RightArm  = Character:FindFirstChild("Right Arm")
    if not (Torso and LeftLeg and RightLeg and LeftArm and RightArm) then return end

    local downloadFile = downloadFileShared
    local measureMeshHeight = measureMeshHeightShared

    local clothes = _G.MeshsClothesState == nil or _G.MeshsClothesState
    local nippleColor = _G.MeshsNippleColor
    local BreastsScale = _G.MeshsBreastsScale or 1.0
    local ButtsScale   = _G.MeshsButtsScale   or 1.0
    local LegsScale    = _G.MeshsLegsScale    or 1.0

    local NIPPLE_TEX = downloadFile("Nih.png")

    local _saCMW = nil
    local function _setOrCreateSA(part, template, alphaMode, marker)
        if not template then return nil end
        if _saCMW ~= false then
            local sa = part:FindFirstChildOfClass("SurfaceAppearance")
            local created = false
            if not sa then
                sa = Instance.new("SurfaceAppearance")
                created = true
            end
            local ok = pcall(function() sa.ColorMap = template end)
            if ok then
                _saCMW = true
                if alphaMode then sa.AlphaMode = alphaMode end
                sa:SetAttribute(marker, true)
                sa.Parent = part
                return "sa", sa
            end
            _saCMW = false
            if created or sa:GetAttribute(marker) then sa:Destroy() end
        end
        local stale = part:FindFirstChildOfClass("SurfaceAppearance")
        if stale and (stale:GetAttribute("RoClothesShirt") or stale:GetAttribute("RoClothesPants")) then
            stale:Destroy()
        end
        local okT = pcall(function() part.TextureID = template end)
        if okT then
            part:SetAttribute(marker, true)
            return "tex", part
        end
        return nil
    end

    local NIPPLE_FACE = Enum.NormalId.Front

    local function applyNipple(part)
        if not part then return end
        local old = part:FindFirstChild("Areola Decal")
        if old then old:Destroy() end
        if clothes then return end
        if not NIPPLE_TEX then return end
        local decal = Instance.new("Decal")
        decal.Name = "Areola Decal"
        decal.Texture = NIPPLE_TEX
        decal.Face = NIPPLE_FACE
        decal.Color3 = nippleColor
        decal:SetAttribute("RoClothesNipple", true)
        decal.Parent = part
        killShadow(part)
    end

    local breastOffsetL = CFrame.new(0.399999976, 0.283000231, -0.644000292, -1, 0, 8.74227766e-08, 0, 1, 0, -8.74227766e-08, 0, -1)
    local breastOffsetR = CFrame.new(-0.410434932, 0.290071249, -0.643987894, -0.99984771, 0.0174524095, 9.00000003e-08, 0.0174524095, 0.99984771, 0, -9.00000074e-08, 0, -1)
    local armOffsetL = CFrame.new(0, 0, 0)
    local armOffsetR = CFrame.new(0, 0, 0)
    local legRotation = CFrame.Angles(0, math.rad(180), 0)
    local function getLegOffset(leg)
        return CFrame.new(leg.CFrame:PointToObjectSpace(leg.Position)) * legRotation
    end

    local buttOffsetL = CFrame.new(-0.545354307, -1.01682138, 0.494936466, -1, 4.42380525e-07, 2.08616882e-07, 4.42380497e-07, 1, 6.68225937e-08, -2.08616825e-07, 6.68226861e-08, -1)
    local buttOffsetR = CFrame.new(0.54468286, -1.01682186, 0.494938135, -1, 4.42380525e-07, 2.08616825e-07, 4.42380497e-07, 1, 6.68225937e-08, -2.08616825e-07, 6.68226861e-08, -1)

    local breastMeshesData = {
        { name = "NLBreast Custom", file = "NLBreast.mesh", size = Vector3.new(1.0826, 1.2581, 1.1747), offset = CFrame.new(-0.318470001, 0.35483407, -0.579986572, -0.999999821, -0.000597491977, 0.00053887604, -0.000521350768, 0.991296172, 0.131650075, -0.000612848671, 0.131649733, -0.991296291), scale = Vector3.new(1.0449, 1.0453, 0.9933), textureType = "skin" },
        { name = "NRBreast Custom", file = "NRBreast.mesh", size = Vector3.new(1.0826, 1.2581, 1.1747), offset = CFrame.new(0.334364166, 0.355530968, -0.579723358, -0.999999821, -0.000615003926, 0.00054143718, -0.000538422028, 0.991306126, 0.131574675, -0.000617648766, 0.131574348, -0.991306245), scale = Vector3.new(1.0449, 1.0453, 0.9933), textureType = "skin" },
        { name = "Clothing Breast Custom", file = "Clothing Breast.mesh", size = Vector3.new(1.3654, 1.3328, 1.7687), offset = CFrame.new(0.0108528137, 0.369761028, -0.639080048, -0.000714521739, -0.00031971492, -0.999999821, 0.0474734567, 0.998872459, -0.00035327638, 0.998872399, -0.0474737249, -0.0006985550), scale = Vector3.new(1.2675, 1.1372, 0.9313), textureType = "shirt" }
    }

    local function getActiveShirtTexture()
        local shirt = Character:FindFirstChildOfClass("Shirt")
        if shirt and shirt.ShirtTemplate ~= "" then return shirt.ShirtTemplate end
        return nil
    end

    local function getScaleFactors(scale, isLeg)
        if isLeg then
            local y = 1 + (scale - 1) * 0.2
            return scale, y, scale
        end
        return scale, scale, scale
    end

    local function adjustOffset(offset, fx, fz, pivotCompY, meshName)
        local zOffsetFactor = 1 + (fz - 1) * 0.32
        local xOffsetFactor = 1 + (fx - 1) * 0.2

        -- Tih Left/Right recebem apenas uma compensação lateral parcial
        -- conforme a escala. A intensidade reduzida evita que os meshes
        -- se afastem excessivamente quando MeshsBreastsScale aumenta.
        -- Mantém o offset original em escala 1 e preserva rotação e demais eixos.
        if meshName == "Left Breast Custom" or meshName == "Right Breast Custom" then
            local lateralCompensation = 0.70
            xOffsetFactor = 1 + (fx - 1) * lateralCompensation
        end

        return CFrame.new(offset.Position.X * xOffsetFactor, offset.Position.Y + pivotCompY, offset.Position.Z * zOffsetFactor) * offset.Rotation
    end

    local activeParts = {}

    local function applySpecialMesh(name, fileName, parentPart, offset, scale, color, isLeg)
        local meshUrl = downloadFile(fileName)
        if not meshUrl then return nil end

        local entry = activeParts[name]
        if entry and entry.meshUrl == meshUrl and entry.part and entry.part.Parent then
            local fx, fy, fz = getScaleFactors(scale or 1, isLeg)
            if name == "Left Butt Custom" or name == "Right Butt Custom" then
                fx = fx * 0.9; fy = fy * 0.9; fz = fz * 0.9
            end
            entry.sm.Scale = Vector3.new(fx, fy, fz)
            local nativeH = entry.nativeH
            local pivotCompY = 0
            if nativeH then
                if not isLeg then pivotCompY = -(fy - 1) * nativeH / 2
                else pivotCompY = (fy - 1) * nativeH / 2 end
            end
            if name == "Left Breast Custom" or name == "Right Breast Custom" then
                entry.part:SetAttribute("PhysicsPivotTopY", nativeH and (nativeH * fy / 2 + entry.sm.Offset.Y) or nil)
            end
            entry.weld.C0 = adjustOffset(offset, fx, fz, pivotCompY, name)
            registerPhysicsMesh(entry.part)
            killShadow(entry.part)
            return entry.part
        end

        local old = Character:FindFirstChild(name)
        if old then old:Destroy() end

        local fx, fy, fz = getScaleFactors(scale or 1, isLeg)
        if name == "Left Butt Custom" or name == "Right Butt Custom" then
            fx = fx * 0.9; fy = fy * 0.9; fz = fz * 0.9
        end

        local part = Instance.new("Part")
        part.Name = name
        part.Size = Vector3.new(1, 1, 1)
        part.Transparency = 0
        part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
        part.Massless = true; part.Anchored = false
        part.CastShadow = false
        part.Color = color or parentPart.Color
        part.Material = Enum.Material.SmoothPlastic
        part.CFrame = parentPart.CFrame * offset

        local sm = Instance.new("SpecialMesh")
        sm.MeshType = Enum.MeshType.FileMesh
        sm.MeshId = meshUrl
        sm.Scale = Vector3.new(fx, fy, fz)
        sm.Parent = part

        local nativeH = measureMeshHeight(meshUrl)
        if name == "Left Breast Custom" or name == "Right Breast Custom" then
            part:SetAttribute("PhysicsPivotTopY", nativeH and (nativeH * fy / 2 + sm.Offset.Y) or nil)
        end
        local pivotCompY = 0
        if nativeH then
            if not isLeg then pivotCompY = -(fy - 1) * nativeH / 2
            else pivotCompY = (fy - 1) * nativeH / 2 end
        end
        local adjustedOffset = adjustOffset(offset, fx, fz, pivotCompY, name)

        local weld = Instance.new("Weld")
        weld.Part0 = parentPart
        weld.Part1 = part
        weld.C0 = adjustedOffset
        weld.C1 = CFrame.new()
        weld.Parent = part

        part.Parent = Character
        registerPhysicsMesh(part)
        parentPart.Transparency = 1
        parentPart.LocalTransparencyModifier = 1

        killShadow(part)

        activeParts[name] = { part = part, sm = sm, weld = weld, meshUrl = meshUrl, nativeH = nativeH }
        return part
    end

    local function removeSpecialMesh(name)
        activeParts[name] = nil
        local old = Character:FindFirstChild(name)
        if old then old:Destroy() end
    end

    local function applyPuhVava()
        if clothes then return end
        for _, c in ipairs(Torso:GetChildren()) do
            if c.Name == "MeshGroup_Puh" or c.Name == "MeshGroup_Vava" then c:Destroy() end
        end

        local assets = { Puh = downloadFile("Puh.mesh"), Vava = downloadFile("Vava.mesh") }

        if assets.Puh then
            local part = Instance.new("Part")
            part.Name = "MeshGroup_Puh"
            part.Anchored = false; part.CanCollide = false; part.CanQuery = false; part.CanTouch = false
            part.Massless = true; part.CastShadow = false
            part.Transparency = 0
            part.Material = Enum.Material.SmoothPlastic
            part.CustomPhysicalProperties = PhysicalProperties.new(0.001, 0, 0)
            part.Size = Vector3.one
            part.Color = Torso.Color
            part.CFrame = Torso.CFrame
            part.Parent = Torso
            killShadow(part)

            local mesh = Instance.new("SpecialMesh")
            mesh.MeshType = Enum.MeshType.FileMesh
            mesh.MeshId = assets.Puh
            mesh.Scale = Vector3.new(0.983, 0.983, 0.982)
            mesh.Parent = part

            local weld = Instance.new("Weld")
            weld.Part0 = Torso; weld.Part1 = part
            weld.C0 = CFrame.new(0, -0.925567627, -0.0344238281) * CFrame.Angles(0, math.rad(180), 0)
            weld.C1 = CFrame.new()
            weld.Parent = part
        end

        if assets.Vava then
            local parentPart = Torso:FindFirstChild("MeshGroup_Puh") or Torso
            local part = Instance.new("Part")
            part.Name = "MeshGroup_Vava"
            part.Anchored = false; part.CanCollide = false; part.CanQuery = false; part.CanTouch = false
            part.Massless = true; part.CastShadow = false
            part.Transparency = 0
            part.Material = Enum.Material.SmoothPlastic
            part.CustomPhysicalProperties = PhysicalProperties.new(0.001, 0, 0)
            part.Size = Vector3.one
            part.Color = nippleColor
            part.CFrame = parentPart.CFrame
            part.Parent = Torso
            killShadow(part)

            local mesh = Instance.new("SpecialMesh")
            mesh.MeshType = Enum.MeshType.FileMesh
            mesh.MeshId = assets.Vava
            mesh.Scale = Vector3.new(0.0099, 0.0098, 0.0098)
            mesh.Parent = part

            local weld = Instance.new("Weld")
            weld.Part0 = parentPart; weld.Part1 = part
            weld.C0 = CFrame.new(0, -0.244104, 0.127180786) * CFrame.Angles(0, math.rad(0), 0)
            weld.C1 = CFrame.new()
            weld.Parent = part
        end
    end

    local function removePuhVava()
        for _, c in ipairs(Torso:GetChildren()) do
            if c.Name == "MeshGroup_Puh" or c.Name == "MeshGroup_Vava" then c:Destroy() end
        end
    end

    local function buildNewBreastMeshes()
        local shirtTex = getActiveShirtTexture()
        local scaleMul = BreastsScale or 1
        local clothingData = breastMeshesData[3]
        local clothingUrl = downloadFile(clothingData.file)
        local refNativeH = clothingUrl and measureMeshHeight(clothingUrl) or nil

        for _, data in ipairs(breastMeshesData) do
            if data.textureType == "shirt" and not shirtTex then
                local old = Character:FindFirstChild(data.name)
                if old then old:Destroy() end
                activeParts[data.name] = nil
                continue
            end

            local meshUrl = downloadFile(data.file)
            if not meshUrl then continue end

            local entry = activeParts[data.name]
            if entry and entry.part and entry.part.Parent then
                local fx = data.scale.X * scaleMul
                local fy = data.scale.Y * scaleMul
                local fz = data.scale.Z * scaleMul
                entry.sm.Scale = Vector3.new(fx, fy, fz)
                if data.name == "Clothing Breast Custom" then
                    entry.part:SetAttribute("PhysicsPivotTopY", refNativeH and (refNativeH * fy / 2 + entry.sm.Offset.Y) or nil)
                end
                if data.textureType == "shirt" and shirtTex then
                    pcall(function() entry.sm.TextureId = shirtTex; entry.part.Transparency = 0.011 end)
                end
                local pivotCompY = 0
                if refNativeH then
                    if data.textureType == "skin" then
                        pivotCompY = -(fy - 1) * refNativeH / 2.5 * 1.6
                    else
                        pivotCompY = -(fy - 1) * refNativeH / 2
                    end
                end
                entry.weld.C0 = CFrame.new(data.offset.Position.X, data.offset.Position.Y + pivotCompY, data.offset.Position.Z) * data.offset.Rotation
                killShadow(entry.part)
                continue
            end

            local old = Character:FindFirstChild(data.name)
            if old then old:Destroy() end

            local part = Instance.new("Part")
            part.Name = data.name
            part.Size = data.size
            part.Anchored = false; part.CanCollide = false; part.CanQuery = false; part.CanTouch = false
            part.Massless = true; part.CastShadow = false
            part.Color = data.textureType == "skin" and Torso.Color or Color3.new(1, 1, 1)
            part.Material = Enum.Material.SmoothPlastic

            local fx = data.scale.X * scaleMul
            local fy = data.scale.Y * scaleMul
            local fz = data.scale.Z * scaleMul

            local sm = Instance.new("SpecialMesh")
            sm.MeshType = Enum.MeshType.FileMesh
            sm.MeshId = meshUrl
            sm.Scale = Vector3.new(fx, fy, fz)
            sm.Parent = part
            if data.name == "Clothing Breast Custom" then
                part:SetAttribute("PhysicsPivotTopY", refNativeH and (refNativeH * fy / 2 + sm.Offset.Y) or nil)
            end

            if data.textureType == "shirt" and shirtTex then
                pcall(function() sm.TextureId = shirtTex; part.Transparency = 0.011 end)
            end

            local pivotCompY = 0
            if refNativeH then
                if data.textureType == "skin" then
                    pivotCompY = -(fy - 1) * refNativeH / 2.5 * 1.6
                else
                    pivotCompY = -(fy - 1) * refNativeH / 2
                end
            end
            local adjustedOffset = CFrame.new(data.offset.Position.X, data.offset.Position.Y + pivotCompY, data.offset.Position.Z) * data.offset.Rotation

            part.CFrame = Torso.CFrame * adjustedOffset
            local weld = Instance.new("Weld")
            weld.Part0 = Torso; weld.Part1 = part
            weld.C0 = adjustedOffset
            weld.Parent = part
            part.Parent = Character
        registerPhysicsMesh(part)

            killShadow(part)

            activeParts[data.name] = { part = part, sm = sm, weld = weld, meshUrl = meshUrl, nativeH = refNativeH }
        end
    end

    local function removeNewBreastMeshes()
        for _, data in ipairs(breastMeshesData) do
            activeParts[data.name] = nil
            local p = Character:FindFirstChild(data.name)
            if p then p:Destroy() end
        end
    end

    local function refreshBreasts()
        if clothes then buildNewBreastMeshes() else removeNewBreastMeshes() end
    end

    local function buildAllMeshes()
        if not clothes then
            local lb = applySpecialMesh("Left Breast Custom",  "Tih Left.mesh",  Torso, breastOffsetL, BreastsScale, nil, false)
            local rb = applySpecialMesh("Right Breast Custom", "Tih Right.mesh", Torso, breastOffsetR, BreastsScale, nil, false)
            if lb then applyNipple(lb) end
            if rb then applyNipple(rb) end
            applyPuhVava()
        else
            removeSpecialMesh("Left Breast Custom")
            removeSpecialMesh("Right Breast Custom")
            removePuhVava()
        end

        if clothes then buildNewBreastMeshes() else removeNewBreastMeshes() end

        local shirtTex = getActiveShirtTexture()
        if clothes and shirtTex then
            removeSpecialMesh("Torso Custom")
        else
            applySpecialMesh("Torso Custom", "WTorso.mesh", Torso, CFrame.new(), 1, nil, false)
        end

        applySpecialMesh("Left Arm Custom",  "WLeft Arm.mesh",  LeftArm,  armOffsetL, 0.95, nil, false)
        applySpecialMesh("Right Arm Custom", "WRight Arm.mesh", RightArm, armOffsetR, 0.95, nil, false)
        applySpecialMesh("Left Leg Custom",  "WLeft Leg.mesh",  LeftLeg,  getLegOffset(LeftLeg), LegsScale, nil, true)
        applySpecialMesh("Right Leg Custom", "WRight Leg.mesh", RightLeg, getLegOffset(RightLeg), LegsScale, nil, true)
        applySpecialMesh("Left Butt Custom",  "Buh Left.mesh",  Torso, buttOffsetL, ButtsScale, nil, false)
        applySpecialMesh("Right Butt Custom", "Buh Right.mesh", Torso, buttOffsetR, ButtsScale, nil, false)
    end

    local OVERLAY_NAMES = { "Torso Overlay", "Left Arm Overlay", "Right Arm Overlay", "Left Leg Overlay", "Right Leg Overlay", "Left Butt Overlay", "Right Butt Overlay" }
    local OVERLAY_INFLATE = 1.01

    local function applyClothingMesh(name, fileName, parentPart, offset, scale, marker, isLeg)
        local meshUrl = downloadFile(fileName)
        if not meshUrl then return nil end
        local old = Character:FindFirstChild(name)
        if old then old:Destroy() end

        local fx, fy, fz = getScaleFactors(scale or 1, isLeg)
        fx = fx * OVERLAY_INFLATE; fy = fy * OVERLAY_INFLATE; fz = fz * OVERLAY_INFLATE
        if name == "Left Butt Overlay" or name == "Right Butt Overlay" then
            fx = fx * 0.9; fy = fy * 0.9; fz = fz * 0.9
        end

        local mp = Instance.new("MeshPart")
        mp.Name = name
        mp.MeshId = meshUrl
        mp.Transparency = 0
        mp.CanCollide = false; mp.CanTouch = false; mp.CanQuery = false
        mp.Massless = true; mp.Anchored = false
        mp.CastShadow = false
        mp.Color = parentPart.Color
        mp.Material = Enum.Material.SmoothPlastic
        mp.CFrame = parentPart.CFrame * offset
        mp.Size = Vector3.new(fx, fy, fz)

        local nativeH = measureMeshHeight(meshUrl)
        local pivotCompY = 0
        if nativeH then
            if not isLeg then pivotCompY = -(fy - 1) * nativeH / 2
            else pivotCompY = (fy - 1) * nativeH / 2 end
        end
        local adjustedOffset = adjustOffset(offset, fx, fz, pivotCompY)

        local weld = Instance.new("Weld")
        weld.Part0 = parentPart; weld.Part1 = mp
        weld.C0 = adjustedOffset; weld.C1 = CFrame.new()
        weld.Parent = mp
        mp.Parent = Character
        registerPhysicsMesh(mp)

        killShadow(mp)

        return mp
    end

    local function getClothingTexture(kind)
        if kind == "Shirt" then
            local s = Character:FindFirstChildOfClass("Shirt")
            if s and s.ShirtTemplate ~= "" then return s.ShirtTemplate end
        elseif kind == "Pants" then
            local p = Character:FindFirstChildOfClass("Pants")
            if p and p.PantsTemplate ~= "" then return p.PantsTemplate end
        end
        return nil
    end

    local function removeOverlays()
        for _, n in ipairs(OVERLAY_NAMES) do
            local o = Character:FindFirstChild(n)
            if o then o:Destroy() end
        end
    end

    local function createOverlays()
        local shirtTex = getClothingTexture("Shirt")
        local pantsTex = getClothingTexture("Pants")
        if shirtTex then
            local mp = applyClothingMesh("Torso Overlay", "WTorso.mesh", Torso, CFrame.new(), 1, "RoClothesShirt", false)
            if mp then _setOrCreateSA(mp, shirtTex, Enum.AlphaMode.Overlay, "RoClothesShirt") end
            mp = applyClothingMesh("Left Arm Overlay", "WLeft Arm.mesh", LeftArm, armOffsetL, 0.95, "RoClothesShirt", false)
            if mp then _setOrCreateSA(mp, shirtTex, Enum.AlphaMode.Overlay, "RoClothesShirt") end
            mp = applyClothingMesh("Right Arm Overlay", "WRight Arm.mesh", RightArm, armOffsetR, 0.95, "RoClothesShirt", false)
            if mp then _setOrCreateSA(mp, shirtTex, Enum.AlphaMode.Overlay, "RoClothesShirt") end
        end
        if pantsTex then
            local mp = applyClothingMesh("Left Leg Overlay", "WLeft Leg.mesh", LeftLeg, getLegOffset(LeftLeg), LegsScale, "RoClothesPants", true)
            if mp then _setOrCreateSA(mp, pantsTex, Enum.AlphaMode.Overlay, "RoClothesPants") end
            mp = applyClothingMesh("Right Leg Overlay", "WRight Leg.mesh", RightLeg, getLegOffset(RightLeg), LegsScale, "RoClothesPants", true)
            if mp then _setOrCreateSA(mp, pantsTex, Enum.AlphaMode.Overlay, "RoClothesPants") end
            mp = applyClothingMesh("Left Butt Overlay", "Buh Left.mesh", Torso, buttOffsetL, ButtsScale, "RoClothesPants", false)
            if mp then _setOrCreateSA(mp, pantsTex, Enum.AlphaMode.Overlay, "RoClothesPants") end
            mp = applyClothingMesh("Right Butt Overlay", "Buh Right.mesh", Torso, buttOffsetR, ButtsScale, "RoClothesPants", false)
            if mp then _setOrCreateSA(mp, pantsTex, Enum.AlphaMode.Overlay, "RoClothesPants") end
        end
    end

    local function refreshClothing()
        -- Em respawn, o script pode montar Torso Custom antes de o Shirt
        -- chegar ao Character. Quando a roupa carrega, remove o mesh-base
        -- para não ficar sobreposto ao Torso Overlay da Clothing.
        local shirtTex = clothes and getActiveShirtTexture()
        if shirtTex then
            removeSpecialMesh("Torso Custom")
        end

        removeOverlays()
        if clothes then
            createOverlays()
        end
    end

    local function setClothes(value)
        clothes = value and true or false
        buildAllMeshes()
        refreshClothing()
    end

    local function _setNippleColor(color)
        if typeof(color) ~= "Color3" then return end
        nippleColor = color
        if clothes then return end
        for _, name in ipairs({ "Left Breast Custom", "Right Breast Custom" }) do
            local p = Character:FindFirstChild(name)
            if p then
                local d = p:FindFirstChild("Areola Decal")
                if d then d.Color3 = color else applyNipple(p) end
            end
        end
        local vava = Torso:FindFirstChild("MeshGroup_Vava")
        if vava then vava.Color = color end
    end

    local function _setBreastsScale(v)
        BreastsScale = math.clamp(tonumber(v) or 1, 0.5, 2.5)
        _G.MeshsBreastsScale = BreastsScale
        if clothes then
            buildNewBreastMeshes()
            refreshClothing()
        else
            local ok1 = applySpecialMesh("Left Breast Custom",  "Tih Left.mesh",  Torso, breastOffsetL, BreastsScale, nil, false)
            local ok2 = applySpecialMesh("Right Breast Custom", "Tih Right.mesh", Torso, breastOffsetR, BreastsScale, nil, false)
            if ok1 then applyNipple(ok1) end
            if ok2 then applyNipple(ok2) end
        end
    end

    local function _setButtsScale(v)
        ButtsScale = math.clamp(tonumber(v) or 1, 0.5, 2.5)
        _G.MeshsButtsScale = ButtsScale
        applySpecialMesh("Left Butt Custom",  "Buh Left.mesh",  Torso, buttOffsetL, ButtsScale, nil, false)
        applySpecialMesh("Right Butt Custom", "Buh Right.mesh", Torso, buttOffsetR, ButtsScale, nil, false)
        if clothes then refreshClothing() end
    end

    local function _setLegsScale(v)
        LegsScale = math.clamp(tonumber(v) or 1, 0.5, 2.5)
        _G.MeshsLegsScale = LegsScale
        applySpecialMesh("Left Leg Custom",  "WLeft Leg.mesh",  LeftLeg,  getLegOffset(LeftLeg), LegsScale, nil, true)
        applySpecialMesh("Right Leg Custom", "WRight Leg.mesh", RightLeg, getLegOffset(RightLeg), LegsScale, nil, true)
        if clothes then refreshClothing() end
    end

    if LP == LocalPlayer then
        _G.SetClothes = setClothes
        _G.ToggleClothes = function() _G.SetClothes(not clothes) end
        _G.SetNippleColor = _setNippleColor
        _G.SetBreastsScale = _setBreastsScale
        _G.SetButtsScale = _setButtsScale
        _G.SetLegsScale = _setLegsScale
        _G.SetScales = function(breasts, butts, legs)
            if breasts then BreastsScale = math.clamp(tonumber(breasts) or 1, 0.5, 2.5) end
            if butts   then ButtsScale   = math.clamp(tonumber(butts) or 1, 0.5, 2.5) end
            if legs    then LegsScale    = math.clamp(tonumber(legs) or 1, 0.5, 2.5) end
            buildAllMeshes()
            refreshClothing()
        end
        _G.GetScales = function() return { breasts = BreastsScale, butts = ButtsScale, legs = LegsScale } end
    end

    buildAllMeshes()
    refreshClothing()

    local colorConn = Torso:GetPropertyChangedSignal("Color"):Connect(function()
        local newColor = Torso.Color
        for _, obj in ipairs(Character:GetChildren()) do
            if obj:IsA("BasePart") and (obj.Name:find("Custom") or obj.Name:find("Breast") or obj.Name == "MeshGroup_Puh") then
                obj.Color = newColor
                killShadow(obj)
            end
        end
    end)

    local addedConn = Character.ChildAdded:Connect(function(c)
        if c:IsA("Shirt") or c:IsA("Pants") then
            task.wait(0.1); refreshBreasts(); refreshClothing()
        end
    end)
    local removedConn = Character.ChildRemoved:Connect(function(c)
        if c:IsA("Shirt") or c:IsA("Pants") then
            task.wait(0.1); refreshBreasts(); refreshClothing()
        end
    end)

    local entry = {
        type = "Woman",
        setClothes = setClothes,
        setBreastsScale = _setBreastsScale,
        setButtsScale = _setButtsScale,
        setLegsScale = _setLegsScale,
        setNippleColor = _setNippleColor,
        _conns = {colorConn, addedConn, removedConn},
    }
    if setterRegistry then setterRegistry[LP] = entry end
    if LP == LocalPlayer then SelfSetters[LP] = entry end

    return true
end

-- ============================================
-- SCRIPT DE MESHES (MALE)
-- ============================================
local function loadMaleScript(targetPlayer, setterRegistry)
    local LP = targetPlayer or LocalPlayer
    local Character = LP.Character or LP.CharacterAdded:Wait()
    local Humanoid = Character:WaitForChild("Humanoid", 5)
    if not Humanoid then return end
    if Humanoid.RigType ~= Enum.HumanoidRigType.R6 then return end

    local Torso     = Character:FindFirstChild("Torso")
    local LeftLeg   = Character:FindFirstChild("Left Leg")
    local RightLeg  = Character:FindFirstChild("Right Leg")
    local LeftArm   = Character:FindFirstChild("Left Arm")
    local RightArm  = Character:FindFirstChild("Right Arm")
    if not (Torso and LeftLeg and RightLeg and LeftArm and RightArm) then return end

    local downloadFile = downloadFileShared
    local measureMeshHeight = measureMeshHeightShared

    local maleClothes = _G.MeshsClothesState == nil or _G.MeshsClothesState
    local MaleLegsScale = _G.MeshsLegsScale or 1.0

    local function getLegOffset(leg)
        return CFrame.new(leg.CFrame:PointToObjectSpace(leg.Position))
    end

    local armOffsetL = CFrame.new(0.05, 0, 0)
    local armOffsetR = CFrame.new(-0.05, 0, 0)
    local torsoFixRotation = CFrame.Angles(0, math.rad(180), 0)
    local legFixRotation = CFrame.Angles(0, math.rad(270), 0)

    local maleMeshesData = {
        { name = "Male Torso Custom", file = "BTorso.mesh", parent = Torso, size = Vector3.new(2.035, 2.036, 1.125), offset = torsoFixRotation * CFrame.new(0, 0, -0.0405545235), scale = Vector3.new(0.01018, 0.01018, 0.01059) },
        { name = "Male Left Arm Custom", file = "BLeft Arm.mesh", parent = LeftArm, size = Vector3.new(1, 1, 1), offset = armOffsetL, scale = Vector3.new(1, 1, 1) },
        { name = "Male Right Arm Custom", file = "BRight Arm.mesh", parent = RightArm, size = Vector3.new(1, 1, 1), offset = armOffsetR, scale = Vector3.new(1, 1, 1) },
        { name = "Male Left Leg Custom", file = "BLeft Leg.mesh", parent = LeftLeg, size = Vector3.new(1.213, 2.18, 1.20), offset = getLegOffset(LeftLeg) * legFixRotation, scale = Vector3.new(0.9902057647705078, 0.9736836552619934, 1.0353415012359622) },
        { name = "Male Right Leg Custom", file = "BRight Leg.mesh", parent = RightLeg, size = Vector3.new(1.213, 2.18, 1.20), offset = getLegOffset(RightLeg) * legFixRotation, scale = Vector3.new(0.04433, 0.0436, 0.04636) }
    }

    local maleClothingMeshesData = {
        { name = "Male Torso Custom", file = "FTorso.mesh", parent = Torso, size = Vector3.new(2.0399999618530273, 2.059999942779541, 1.059999942779541), offset = CFrame.new(), scale = Vector3.new(1.1509089469909668, 1.1637628078460693, 1.155655860900879) },
        { name = "Male Left Arm Custom", file = "FLeft Arm.mesh", parent = LeftArm, size = Vector3.new(1, 1, 1), offset = armOffsetL, scale = Vector3.new(1, 1, 1) },
        { name = "Male Right Arm Custom", file = "FRight Arm.mesh", parent = RightArm, size = Vector3.new(1, 1, 1), offset = armOffsetR, scale = Vector3.new(1, 1, 1) },
        { name = "Male Left Leg Custom", file = "BLeft Leg.mesh", parent = LeftLeg, size = Vector3.new(1.213, 2.18, 1.20), offset = getLegOffset(LeftLeg) * legFixRotation, scale = Vector3.new(0.9902057647705078, 0.9736836552619934, 1.0353415012359622) },
        { name = "Male Right Leg Custom", file = "BRight Leg.mesh", parent = RightLeg, size = Vector3.new(1.213, 2.18, 1.20), offset = getLegOffset(RightLeg) * legFixRotation, scale = Vector3.new(0.04433, 0.0436, 0.04636) }
    }

    local currentBodyOffsets = {}
    local currentBodyScales = {}
    local currentBodySizes = {}

    local function applyRawMesh(data)
        local meshUrl = downloadFile(data.file)
        if not meshUrl then return nil end
        local old = Character:FindFirstChild(data.name)
        if old then old:Destroy() end

        local isLeg = (data.name == "Male Left Leg Custom" or data.name == "Male Right Leg Custom")
        local finalScale = data.scale
        local finalOffset = data.offset

        if isLeg then
            finalScale = data.scale * MaleLegsScale
            local nativeH = measureMeshHeight(meshUrl) or 1
            local growthY = (finalScale.Y - data.scale.Y) * nativeH
            local pivotCompY = growthY / 2
            if data.name == "Male Right Leg Custom" then pivotCompY = pivotCompY * 20 end
            finalOffset = data.offset * CFrame.new(0, pivotCompY, 0)
        end

        currentBodyOffsets[data.name] = finalOffset
        currentBodyScales[data.name] = finalScale
        currentBodySizes[data.name] = data.size

        local part = Instance.new("Part")
        part.Name = data.name
        part.Size = data.size
        part.Transparency = 0
        part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
        part.Massless = true; part.Anchored = false
        part.CastShadow = false
        part.Color = data.parent.Color
        part.Material = Enum.Material.SmoothPlastic
        part.CFrame = data.parent.CFrame * finalOffset

        local sm = Instance.new("SpecialMesh")
        sm.MeshType = Enum.MeshType.FileMesh
        sm.MeshId = meshUrl
        sm.Scale = finalScale
        sm.Parent = part

        local weld = Instance.new("Weld")
        weld.Part0 = data.parent; weld.Part1 = part
        weld.C0 = finalOffset; weld.C1 = CFrame.new()
        weld.Parent = part
        part.Parent = Character
        registerPhysicsMesh(part)
        killShadow(part)
        data.parent.Transparency = 1
        data.parent.LocalTransparencyModifier = 1
        return part
    end

    local function applyMaleClothing(name, data, texture)
        local meshUrl = downloadFile(data.file)
        if not meshUrl then return nil end
        local old = Character:FindFirstChild(name)
        if old then old:Destroy() end
        local baseOffset = currentBodyOffsets[data.name] or data.offset
        local baseScale = currentBodyScales[data.name] or data.scale
        local baseSize = currentBodySizes[data.name] or data.size

        local part = Instance.new("Part")
        part.Name = name
        part.Size = baseSize * 1.015
        part.Transparency = 0.011
        part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
        part.Massless = true; part.Anchored = false
        part.CastShadow = false
        part.Color = data.parent.Color
        part.Material = Enum.Material.SmoothPlastic
        part.CFrame = data.parent.CFrame * baseOffset

        local sm = Instance.new("SpecialMesh")
        sm.MeshType = Enum.MeshType.FileMesh
        sm.MeshId = meshUrl
        sm.Scale = baseScale * 1.015
        sm.TextureId = texture
        sm.Parent = part

        local weld = Instance.new("Weld")
        weld.Part0 = data.parent; weld.Part1 = part
        weld.C0 = baseOffset; weld.C1 = CFrame.new()
        weld.Parent = part
        part.Parent = Character
        registerPhysicsMesh(part)
        killShadow(part)
        return part
    end

    local function getClothingTexture(kind)
        if kind == "Shirt" then
            local s = Character:FindFirstChildOfClass("Shirt")
            if s and s.ShirtTemplate ~= "" then return s.ShirtTemplate end
        elseif kind == "Pants" then
            local p = Character:FindFirstChildOfClass("Pants")
            if p and p.PantsTemplate ~= "" then return p.PantsTemplate end
        end
        return nil
    end

    local MALE_OVERLAY_NAMES = { "Male Torso Overlay", "Male Left Arm Overlay", "Male Right Arm Overlay", "Male Left Leg Overlay", "Male Right Leg Overlay" }

    local function removeMaleOverlays()
        for _, n in ipairs(MALE_OVERLAY_NAMES) do
            local o = Character:FindFirstChild(n)
            if o then o:Destroy() end
        end
    end

    local function createMaleClothingOverlays()
        if not maleClothes then return end
        local shirtTex = getClothingTexture("Shirt")
        local pantsTex = getClothingTexture("Pants")
        if shirtTex then
            applyMaleClothing("Male Torso Overlay", maleClothingMeshesData[1], shirtTex)
            applyMaleClothing("Male Left Arm Overlay", maleClothingMeshesData[2], shirtTex)
            applyMaleClothing("Male Right Arm Overlay", maleClothingMeshesData[3], shirtTex)
        end
        if pantsTex then
            applyMaleClothing("Male Left Leg Overlay", maleClothingMeshesData[4], pantsTex)
            applyMaleClothing("Male Right Leg Overlay", maleClothingMeshesData[5], pantsTex)
        end
    end

    local function refreshMaleClothing()
        removeMaleOverlays()
        createMaleClothingOverlays()
    end

    local function rebuildMaleBody()
        local baseData = maleClothes and maleClothingMeshesData or maleMeshesData
        currentBodyOffsets = {}
        currentBodyScales = {}
        currentBodySizes = {}
        for _, data in ipairs(baseData) do applyRawMesh(data) end
        refreshMaleClothing()
    end

    local function setMaleClothes(value)
        maleClothes = value and true or false
        rebuildMaleBody()
    end
    local function setMaleLegsScale(v)
        MaleLegsScale = tonumber(v) or 1
        _G.MeshsLegsScale = MaleLegsScale
        rebuildMaleBody()
    end

    if LP == LocalPlayer then
        _G.SetMaleClothes = setMaleClothes
        _G.SetMaleLegsScale = setMaleLegsScale
    end

    rebuildMaleBody()

    local colorConn = Torso:GetPropertyChangedSignal("Color"):Connect(function()
        local newColor = Torso.Color
        for _, obj in ipairs(Character:GetChildren()) do
            if obj:IsA("BasePart") and (obj.Name:find("Male") or obj.Name:find("Overlay")) then
                obj.Color = newColor
                killShadow(obj)
            end
        end
    end)
    local addedConn = Character.ChildAdded:Connect(function(c)
        if c:IsA("Shirt") or c:IsA("Pants") then task.wait(0.1); refreshMaleClothing() end
    end)
    local removedConn = Character.ChildRemoved:Connect(function(c)
        if c:IsA("Shirt") or c:IsA("Pants") then task.wait(0.1); refreshMaleClothing() end
    end)

    local entry = {
        type = "Male",
        setClothes = setMaleClothes,
        setLegsScale = setMaleLegsScale,
        _conns = {colorConn, addedConn, removedConn},
    }
    if setterRegistry then setterRegistry[LP] = entry end
    if LP == LocalPlayer then SelfSetters[LP] = entry end
    return true
end

-- ============================================
-- SCRIPT DE MESHES (FEMBOY)
-- ============================================
local function loadFemboyScript(targetPlayer, setterRegistry)
    local LP = targetPlayer or LocalPlayer
    local Character = LP.Character or LP.CharacterAdded:Wait()
    local Humanoid = Character:WaitForChild("Humanoid", 5)
    if not Humanoid then return end
    if Humanoid.RigType ~= Enum.HumanoidRigType.R6 then return end

    local Torso     = Character:FindFirstChild("Torso")
    local LeftLeg   = Character:FindFirstChild("Left Leg")
    local RightLeg  = Character:FindFirstChild("Right Leg")
    local LeftArm   = Character:FindFirstChild("Left Arm")
    local RightArm  = Character:FindFirstChild("Right Arm")
    if not (Torso and LeftLeg and RightLeg and LeftArm and RightArm) then return end

    local downloadFile = downloadFileShared
    local measureMeshHeight = measureMeshHeightShared

    local femboyClothes = _G.MeshsClothesState == nil or _G.MeshsClothesState
    local FemboyLegsScale = _G.MeshsLegsScale or 1.0
    local FemboyButtsScale = _G.MeshsButtsScale or 1.0

    local function getLegOffset(leg)
        return CFrame.new(leg.CFrame:PointToObjectSpace(leg.Position))
    end
    local armOffsetL = CFrame.new(0.05, 0, 0)
    local armOffsetR = CFrame.new(-0.05, 0, 0)
    local torsoFixRotation = CFrame.Angles(0, math.rad(180), 0)
    local legFixRotation = CFrame.Angles(0, math.rad(270), 0)

    local buttOffsetL = CFrame.new(-0.545354307, -1.01682138, 0.494936466, -1, 4.42380525e-07, 2.08616882e-07, 4.42380497e-07, 1, 6.68225937e-08, -2.08616825e-07, 6.68226861e-08, -1)
    local buttOffsetR = CFrame.new(0.54468286, -1.01682186, 0.494938135, -1, 4.42380525e-07, 2.08616825e-07, 4.42380497e-07, 1, 6.68225937e-08, -2.08616825e-07, 6.68226861e-08, -1)

    local femboyMeshesData = {
        { name = "Femboy Torso Custom", file = "FTorso.mesh", parent = Torso, size = Vector3.new(2.0399999618530273, 2.059999942779541, 1.059999942779541), offset = CFrame.new(), scale = Vector3.new(1.1509089469909668, 1.1637628078460693, 1.155655860900879) },
        { name = "Femboy Left Arm Custom", file = "WLeft Arm.mesh", parent = LeftArm, size = Vector3.new(1, 1, 1), offset = armOffsetL, scale = Vector3.new(1, 1, 1) },
        { name = "Femboy Right Arm Custom", file = "WRight Arm.mesh", parent = RightArm, size = Vector3.new(1, 1, 1), offset = armOffsetR, scale = Vector3.new(1, 1, 1) },
        { name = "Femboy Left Leg Custom", file = "BLeft Leg.mesh", parent = LeftLeg, size = Vector3.new(1.213, 2.18, 1.20), offset = getLegOffset(LeftLeg) * legFixRotation, scale = Vector3.new(0.9902057647705078, 0.9736836552619934, 1.0353415012359622) },
        { name = "Femboy Right Leg Custom", file = "BRight Leg.mesh", parent = RightLeg, size = Vector3.new(1.213, 2.18, 1.20), offset = getLegOffset(RightLeg) * legFixRotation, scale = Vector3.new(0.04433, 0.0436, 0.04636) },
        { name = "Femboy Left Butt Custom", file = "FLeft Buh.mesh", parent = Torso, size = Vector3.new(1, 1, 1), offset = buttOffsetL, scale = Vector3.new(1, 1, 1) },
        { name = "Femboy Right Butt Custom", file = "FRight Buh.mesh", parent = Torso, size = Vector3.new(1, 1, 1), offset = buttOffsetR, scale = Vector3.new(1, 1, 1) }
    }

    local currentBodyOffsets = {}
    local currentBodyScales = {}
    local currentBodySizes = {}

    local function applyRawMesh(data)
        local meshUrl = downloadFile(data.file)
        if not meshUrl then return nil end
        local old = Character:FindFirstChild(data.name)
        if old then old:Destroy() end

        local isLeg = (data.name == "Femboy Left Leg Custom" or data.name == "Femboy Right Leg Custom")
        local isButt = (data.name == "Femboy Left Butt Custom" or data.name == "Femboy Right Butt Custom")
        local finalScale = data.scale
        local finalOffset = data.offset

        if isLeg then
            finalScale = data.scale * FemboyLegsScale
            local nativeH = measureMeshHeight(meshUrl) or 1
            local growthY = (finalScale.Y - data.scale.Y) * nativeH
            local pivotCompY = growthY / 2
            if data.name == "Femboy Right Leg Custom" then pivotCompY = pivotCompY * 20 end
            finalOffset = data.offset * CFrame.new(0, pivotCompY, 0)
        elseif isButt then
            finalScale = data.scale * FemboyButtsScale
        end

        currentBodyOffsets[data.name] = finalOffset
        currentBodyScales[data.name] = finalScale
        currentBodySizes[data.name] = data.size

        local part = Instance.new("Part")
        part.Name = data.name
        part.Size = data.size
        part.Transparency = 0
        part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
        part.Massless = true; part.Anchored = false
        part.CastShadow = false
        part.Color = data.parent.Color
        part.Material = Enum.Material.SmoothPlastic
        part.CFrame = data.parent.CFrame * finalOffset

        local sm = Instance.new("SpecialMesh")
        sm.MeshType = Enum.MeshType.FileMesh
        sm.MeshId = meshUrl
        sm.Scale = finalScale
        sm.Parent = part

        local weld = Instance.new("Weld")
        weld.Part0 = data.parent; weld.Part1 = part
        weld.C0 = finalOffset; weld.C1 = CFrame.new()
        weld.Parent = part
        part.Parent = Character
        registerPhysicsMesh(part)
        killShadow(part)
        data.parent.Transparency = 1
        data.parent.LocalTransparencyModifier = 1
        return part
    end

    local function applyFemboyClothing(name, data, texture)
        local meshUrl = downloadFile(data.file)
        if not meshUrl then return nil end
        local old = Character:FindFirstChild(name)
        if old then old:Destroy() end
        local baseOffset = currentBodyOffsets[data.name] or data.offset
        local baseScale = currentBodyScales[data.name] or data.scale
        local baseSize = currentBodySizes[data.name] or data.size

        local part = Instance.new("Part")
        part.Name = name
        part.Size = baseSize * 1.015
        part.Transparency = 0.011
        part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
        part.Massless = true; part.Anchored = false
        part.CastShadow = false
        part.Color = data.parent.Color
        part.Material = Enum.Material.SmoothPlastic
        part.CFrame = data.parent.CFrame * baseOffset

        local sm = Instance.new("SpecialMesh")
        sm.MeshType = Enum.MeshType.FileMesh
        sm.MeshId = meshUrl
        sm.Scale = baseScale * 1.015
        sm.TextureId = texture
        sm.Parent = part

        local weld = Instance.new("Weld")
        weld.Part0 = data.parent; weld.Part1 = part
        weld.C0 = baseOffset; weld.C1 = CFrame.new()
        weld.Parent = part
        part.Parent = Character
        registerPhysicsMesh(part)
        killShadow(part)
        return part
    end

    local function getClothingTexture(kind)
        if kind == "Shirt" then
            local s = Character:FindFirstChildOfClass("Shirt")
            if s and s.ShirtTemplate ~= "" then return s.ShirtTemplate end
        elseif kind == "Pants" then
            local p = Character:FindFirstChildOfClass("Pants")
            if p and p.PantsTemplate ~= "" then return p.PantsTemplate end
        end
        return nil
    end

    local FEMBOY_OVERLAY_NAMES = { "Femboy Torso Overlay", "Femboy Left Arm Overlay", "Femboy Right Arm Overlay", "Femboy Left Leg Overlay", "Femboy Right Leg Overlay", "Femboy Left Butt Overlay", "Femboy Right Butt Overlay" }

    local function removeFemboyOverlays()
        for _, n in ipairs(FEMBOY_OVERLAY_NAMES) do
            local o = Character:FindFirstChild(n)
            if o then o:Destroy() end
        end
    end

    local function createFemboyClothingOverlays()
        if not femboyClothes then return end
        local shirtTex = getClothingTexture("Shirt")
        local pantsTex = getClothingTexture("Pants")
        if shirtTex then
            applyFemboyClothing("Femboy Torso Overlay", femboyMeshesData[1], shirtTex)
            applyFemboyClothing("Femboy Left Arm Overlay", femboyMeshesData[2], shirtTex)
            applyFemboyClothing("Femboy Right Arm Overlay", femboyMeshesData[3], shirtTex)
        end
        if pantsTex then
            applyFemboyClothing("Femboy Left Leg Overlay", femboyMeshesData[4], pantsTex)
            applyFemboyClothing("Femboy Right Leg Overlay", femboyMeshesData[5], pantsTex)
            applyFemboyClothing("Femboy Left Butt Overlay", femboyMeshesData[6], pantsTex)
            applyFemboyClothing("Femboy Right Butt Overlay", femboyMeshesData[7], pantsTex)
        end
    end

    local function refreshFemboyClothing()
        removeFemboyOverlays()
        createFemboyClothingOverlays()
    end

    local function rebuildFemboyBody()
        currentBodyOffsets = {}
        currentBodyScales = {}
        currentBodySizes = {}
        for _, data in ipairs(femboyMeshesData) do applyRawMesh(data) end
        refreshFemboyClothing()
    end

    local function setFemboyClothes(value)
        femboyClothes = value and true or false
        rebuildFemboyBody()
    end
    local function setFemboyLegsScale(v)
        FemboyLegsScale = tonumber(v) or 1
        _G.MeshsLegsScale = FemboyLegsScale
        rebuildFemboyBody()
    end
    local function setFemboyButtsScale(v)
        FemboyButtsScale = tonumber(v) or 1
        _G.MeshsButtsScale = FemboyButtsScale
        rebuildFemboyBody()
    end

    if LP == LocalPlayer then
        _G.SetFemboyClothes = setFemboyClothes
        _G.SetFemboyLegsScale = setFemboyLegsScale
        _G.SetFemboyButtsScale = setFemboyButtsScale
    end

    rebuildFemboyBody()

    local colorConn = Torso:GetPropertyChangedSignal("Color"):Connect(function()
        local newColor = Torso.Color
        for _, obj in ipairs(Character:GetChildren()) do
            if obj:IsA("BasePart") and (obj.Name:find("Femboy") or obj.Name:find("Overlay")) then
                obj.Color = newColor
                killShadow(obj)
            end
        end
    end)
    local addedConn = Character.ChildAdded:Connect(function(c)
        if c:IsA("Shirt") or c:IsA("Pants") then task.wait(0.1); refreshFemboyClothing() end
    end)
    local removedConn = Character.ChildRemoved:Connect(function(c)
        if c:IsA("Shirt") or c:IsA("Pants") then task.wait(0.1); refreshFemboyClothing() end
    end)

    local entry = {
        type = "Femboy",
        setClothes = setFemboyClothes,
        setLegsScale = setFemboyLegsScale,
        setButtsScale = setFemboyButtsScale,
        _conns = {colorConn, addedConn, removedConn},
    }
    if setterRegistry then setterRegistry[LP] = entry end
    if LP == LocalPlayer then SelfSetters[LP] = entry end
    return true
end

-- ============================================
-- SCRIPT DE MESHES (TRANS)
-- ============================================
local function loadTransScript(targetPlayer, setterRegistry)
    local LP = targetPlayer or LocalPlayer
    local Character = LP.Character or LP.CharacterAdded:Wait()
    local Humanoid = Character:WaitForChild("Humanoid", 5)
    if not Humanoid then return end
    if Humanoid.RigType ~= Enum.HumanoidRigType.R6 then return end

    local Torso     = Character:FindFirstChild("Torso")
    local LeftLeg   = Character:FindFirstChild("Left Leg")
    local RightLeg  = Character:FindFirstChild("Right Leg")
    local LeftArm   = Character:FindFirstChild("Left Arm")
    local RightArm  = Character:FindFirstChild("Right Arm")
    if not (Torso and LeftLeg and RightLeg and LeftArm and RightArm) then return end

    local downloadFile = downloadFileShared
    local measureMeshHeight = measureMeshHeightShared

    local transClothes = _G.MeshsClothesState == nil or _G.MeshsClothesState
    local nippleColor = _G.MeshsNippleColor
    local TransLegsScale = _G.MeshsLegsScale or 1.0
    local TransBreastsScale = _G.MeshsBreastsScale or 1.0
    local TransButtsScale = _G.MeshsButtsScale or 1.0

    local NIPPLE_TEX = downloadFile("Nih.png")

    local legRotation = CFrame.Angles(0, math.rad(180), 0)
    local function getLegOffset(leg)
        return CFrame.new(leg.CFrame:PointToObjectSpace(leg.Position)) * legRotation
    end
    local armOffsetL = CFrame.new(0.05, 0, 0)
    local armOffsetR = CFrame.new(-0.05, 0, 0)
    local torsoFixRotation = CFrame.Angles(0, math.rad(180), 0)

    local buttOffsetL = CFrame.new(-0.545354307, -1.01682138, 0.494936466, -1, 4.42380525e-07, 2.08616882e-07, 4.42380497e-07, 1, 6.68225937e-08, -2.08616825e-07, 6.68226861e-08, -1)
    local buttOffsetR = CFrame.new(0.54468286, -1.01682186, 0.494938135, -1, 4.42380525e-07, 2.08616825e-07, 4.42380497e-07, 1, 6.68225937e-08, -2.08616825e-07, 6.68226861e-08, -1)
    local breastOffsetL = CFrame.new(0.399999976, 0.283000231, -0.644000292, -1, 0, 8.74227766e-08, 0, 1, 0, -8.74227766e-08, 0, -1)
    local breastOffsetR = CFrame.new(-0.410434932, 0.290071249, -0.643987894, -0.99984771, 0.0174524095, 9.00000003e-08, 0.0174524095, 0.99984771, 0, -9.00000074e-08, 0, -1)

    local function getClothingTexture(kind)
        if kind == "Shirt" then
            local s = Character:FindFirstChildOfClass("Shirt")
            if s and s.ShirtTemplate ~= "" then return s.ShirtTemplate end
        elseif kind == "Pants" then
            local p = Character:FindFirstChildOfClass("Pants")
            if p and p.PantsTemplate ~= "" then return p.PantsTemplate end
        end
        return nil
    end

    local function applyNipple(part)
        if not part then return end
        local old = part:FindFirstChild("Areola Decal")
        if old then old:Destroy() end
        if transClothes then return end
        if not NIPPLE_TEX then return end
        local decal = Instance.new("Decal")
        decal.Name = "Areola Decal"
        decal.Texture = NIPPLE_TEX
        decal.Face = Enum.NormalId.Front
        decal.Color3 = nippleColor
        decal:SetAttribute("RoClothesNipple", true)
        decal.Parent = part
        killShadow(part)
    end

    local transMeshesData = {
        On = {
            Torso = { file = "FTorso.mesh", parent = Torso, size = Vector3.new(2.0399999618530273, 2.059999942779541, 1.059999942779541), offset = CFrame.new(), scale = Vector3.new(1.1509089469909668, 1.1637628078460693, 1.155655860900879) },
            LArm = { file = "FLeft Arm.mesh", parent = LeftArm, size = Vector3.new(1, 1, 1), offset = armOffsetL, scale = Vector3.new(1, 1, 1) },
            RArm = { file = "FRight Arm.mesh", parent = RightArm, size = Vector3.new(1, 1, 1), offset = armOffsetR, scale = Vector3.new(1, 1, 1) },
            LLeg = { file = "WLeft Leg.mesh", parent = LeftLeg, size = Vector3.new(1.07, 1.04, 1), offset = getLegOffset(LeftLeg), scale = Vector3.new(1, 1, 1) },
            RLeg = { file = "WRight Leg.mesh", parent = RightLeg, size = Vector3.new(1.07, 1.04, 1), offset = getLegOffset(RightLeg), scale = Vector3.new(1, 1, 1) },
            LButt = { file = "FLeft Buh.mesh", parent = Torso, size = Vector3.new(1, 1, 1), offset = buttOffsetL, scale = Vector3.new(1, 1, 1) },
            RButt = { file = "FRight Buh.mesh", parent = Torso, size = Vector3.new(1, 1, 1), offset = buttOffsetR, scale = Vector3.new(1, 1, 1) },
            NLBreast = { file = "NLBreast.mesh", parent = Torso, size = Vector3.new(1.0826, 1.2581, 1.1747), offset = CFrame.new(-0.318470001, 0.35483407, -0.579986572, -0.999999821, -0.000597491977, 0.00053887604, -0.000521350768, 0.991296172, 0.131650075, -0.000612848671, 0.131649733, -0.991296291), scale = Vector3.new(1.0449, 1.0453, 0.9933) },
            NRBreast = { file = "NRBreast.mesh", parent = Torso, size = Vector3.new(1.0826, 1.2581, 1.1747), offset = CFrame.new(0.334364166, 0.355530968, -0.579723358, -0.999999821, -0.000615003926, 0.00054143718, -0.000538422028, 0.991306126, 0.131574675, -0.000617648766, 0.131574348, -0.991306245), scale = Vector3.new(1.0449, 1.0453, 0.9933) },
            ClothingBreast = { file = "Clothing Breast.mesh", parent = Torso, size = Vector3.new(1.3654, 1.3328, 1.7687), offset = CFrame.new(0.0108528137, 0.369761028, -0.639080048, -0.000714521739, -0.00031971492, -0.999999821, 0.0474734567, 0.998872459, -0.00035327638, 0.998872399, -0.0474737249, -0.0006985550), scale = Vector3.new(1.2675, 1.1372, 0.9313) }
        },
        Off = {
            Torso = { file = "BTorso.mesh", parent = Torso, size = Vector3.new(2.035, 2.036, 1.125), offset = torsoFixRotation * CFrame.new(0, 0, -0.0405545235), scale = Vector3.new(0.01018, 0.01018, 0.01059) },
            LArm = { file = "BLeft Arm.mesh", parent = LeftArm, size = Vector3.new(1, 1, 1), offset = armOffsetL, scale = Vector3.new(1, 1, 1) },
            RArm = { file = "BRight Arm.mesh", parent = RightArm, size = Vector3.new(1, 1, 1), offset = armOffsetR, scale = Vector3.new(1, 1, 1) },
            LLeg = { file = "WLeft Leg.mesh", parent = LeftLeg, size = Vector3.new(1.07, 1.04, 1), offset = getLegOffset(LeftLeg), scale = Vector3.new(1, 1, 1) },
            RLeg = { file = "WRight Leg.mesh", parent = RightLeg, size = Vector3.new(1.07, 1.04, 1), offset = getLegOffset(RightLeg), scale = Vector3.new(1, 1, 1) },
            LButt = { file = "FLeft Buh.mesh", parent = Torso, size = Vector3.new(1, 1, 1), offset = buttOffsetL, scale = Vector3.new(1, 1, 1) },
            RButt = { file = "FRight Buh.mesh", parent = Torso, size = Vector3.new(1, 1, 1), offset = buttOffsetR, scale = Vector3.new(1, 1, 1) },
            LeftBreast = { file = "Tih Left.mesh", parent = Torso, size = Vector3.new(1, 1, 1), offset = breastOffsetL, scale = Vector3.new(1, 1, 1) },
            RightBreast = { file = "Tih Right.mesh", parent = Torso, size = Vector3.new(1, 1, 1), offset = breastOffsetR, scale = Vector3.new(1, 1, 1) }
        }
    }

    local currentBodyOffsets = {}
    local currentBodyScales = {}
    local currentBodySizes = {}

    local function applyRawMesh(name, data, isBreast, isLeg, isButt)
        local meshUrl = downloadFile(data.file)
        if not meshUrl then return nil end
        local old = Character:FindFirstChild(name)
        if old then old:Destroy() end

        local fx, fy, fz = data.scale.X, data.scale.Y, data.scale.Z
        if isLeg then
            fx = fx * TransLegsScale
            fy = (1 + (TransLegsScale - 1) * 0.2) * fy
            fz = fz * TransLegsScale
        elseif isBreast then
            fx = fx * TransBreastsScale; fy = fy * TransBreastsScale; fz = fz * TransBreastsScale
        elseif isButt then
            fx = fx * TransButtsScale; fy = fy * TransButtsScale; fz = fz * TransButtsScale
        end

        local pivotCompY = 0
        local nativeH = measureMeshHeight(meshUrl)
        if nativeH then
            if isLeg then pivotCompY = (fy - 1) * nativeH / 2
            elseif isBreast then
                if name == "Trans NLBreast" or name == "Trans NRBreast" or name == "Trans Left Breast" or name == "Trans Right Breast" then
                    pivotCompY = -(fy - 1) * nativeH / 2.5 * 1.6
                else
                    pivotCompY = -(fy - 1) * nativeH / 2
                end
            elseif isButt then pivotCompY = -(fy - 1) * nativeH / 2 end
        end

        local zOffsetFactor = 1 + (fz - 1) * 0.32
        local xOffsetFactor = 1 + (fx - 1) * 0.2
        local adjustedOffset = CFrame.new(data.offset.Position.X * xOffsetFactor, data.offset.Position.Y + pivotCompY, data.offset.Position.Z * zOffsetFactor) * data.offset.Rotation

        currentBodyOffsets[name] = adjustedOffset
        currentBodyScales[name] = Vector3.new(fx, fy, fz)
        currentBodySizes[name] = data.size

        local part = Instance.new("Part")
        part.Name = name
        part.Size = data.size
        part.Transparency = 0
        part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
        part.Massless = true; part.Anchored = false
        part.CastShadow = false
        part.Color = data.parent.Color
        part.Material = Enum.Material.SmoothPlastic
        part.CFrame = data.parent.CFrame * adjustedOffset

        local sm = Instance.new("SpecialMesh")
        sm.MeshType = Enum.MeshType.FileMesh
        sm.MeshId = meshUrl
        sm.Scale = Vector3.new(fx, fy, fz)
        sm.Parent = part

        if name == "Trans Clothing Breast" and transClothes then
            local shirtTex = getClothingTexture("Shirt")
            if shirtTex then pcall(function() sm.TextureId = shirtTex; part.Transparency = 0.011 end) end
        elseif name == "Trans Left Breast" or name == "Trans Right Breast" then
            applyNipple(part)
        end

        local weld = Instance.new("Weld")
        weld.Part0 = data.parent; weld.Part1 = part
        weld.C0 = adjustedOffset; weld.C1 = CFrame.new()
        weld.Parent = part
        part.Parent = Character
        registerPhysicsMesh(part)
        killShadow(part)
        data.parent.Transparency = 1
        data.parent.LocalTransparencyModifier = 1
        return part
    end

    local function applyTransClothing(name, baseName, data, texture)
        local meshUrl = downloadFile(data.file)
        if not meshUrl then return nil end
        local old = Character:FindFirstChild(name)
        if old then old:Destroy() end
        local baseOffset = currentBodyOffsets[baseName] or data.offset
        local baseScale = currentBodyScales[baseName] or data.scale
        local baseSize = currentBodySizes[baseName] or data.size

        local part = Instance.new("Part")
        part.Name = name
        part.Size = baseSize * 1.015
        part.Transparency = 0.011
        part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
        part.Massless = true; part.Anchored = false
        part.CastShadow = false
        part.Color = data.parent.Color
        part.Material = Enum.Material.SmoothPlastic
        part.CFrame = data.parent.CFrame * baseOffset

        local sm = Instance.new("SpecialMesh")
        sm.MeshType = Enum.MeshType.FileMesh
        sm.MeshId = meshUrl
        sm.Scale = baseScale * 1.015
        sm.TextureId = texture
        sm.Parent = part

        local weld = Instance.new("Weld")
        weld.Part0 = data.parent; weld.Part1 = part
        weld.C0 = baseOffset; weld.C1 = CFrame.new()
        weld.Parent = part
        part.Parent = Character
        registerPhysicsMesh(part)
        killShadow(part)
        return part
    end

    local TRANS_OVERLAY_NAMES = { "Trans Torso Overlay", "Trans Left Arm Overlay", "Trans Right Arm Overlay", "Trans Left Leg Overlay", "Trans Right Leg Overlay", "Trans Left Butt Overlay", "Trans Right Butt Overlay" }

    local function removeTransOverlays()
        for _, n in ipairs(TRANS_OVERLAY_NAMES) do
            local o = Character:FindFirstChild(n)
            if o then o:Destroy() end
        end
    end

    local function createTransClothingOverlays()
        if not transClothes then return end
        local shirtTex = getClothingTexture("Shirt")
        local pantsTex = getClothingTexture("Pants")
        if shirtTex then
            applyTransClothing("Trans Torso Overlay", "Trans Torso", transMeshesData.On.Torso, shirtTex)
            applyTransClothing("Trans Left Arm Overlay", "Trans Left Arm", transMeshesData.On.LArm, shirtTex)
            applyTransClothing("Trans Right Arm Overlay", "Trans Right Arm", transMeshesData.On.RArm, shirtTex)
        end
        if pantsTex then
            applyTransClothing("Trans Left Leg Overlay", "Trans Left Leg", transMeshesData.On.LLeg, pantsTex)
            applyTransClothing("Trans Right Leg Overlay", "Trans Right Leg", transMeshesData.On.RLeg, pantsTex)
            applyTransClothing("Trans Left Butt Overlay", "Trans Left Butt", transMeshesData.On.LButt, pantsTex)
            applyTransClothing("Trans Right Butt Overlay", "Trans Right Butt", transMeshesData.On.RButt, pantsTex)
        end
    end

    local function refreshTransClothing()
        removeTransOverlays()
        createTransClothingOverlays()
    end

    local function rebuildTransBody()
        currentBodyOffsets = {}
        currentBodyScales = {}
        currentBodySizes = {}
        local toClear = { "Trans Torso", "Trans Left Arm", "Trans Right Arm", "Trans Left Leg", "Trans Right Leg", "Trans Left Butt", "Trans Right Butt", "Trans NLBreast", "Trans NRBreast", "Trans Clothing Breast", "Trans Left Breast", "Trans Right Breast" }
        for _, n in ipairs(toClear) do
            local o = Character:FindFirstChild(n)
            if o then o:Destroy() end
        end
        local baseData = transClothes and transMeshesData.On or transMeshesData.Off
        applyRawMesh("Trans Torso", baseData.Torso, false, false, false)
        applyRawMesh("Trans Left Arm", baseData.LArm, false, false, false)
        applyRawMesh("Trans Right Arm", baseData.RArm, false, false, false)
        applyRawMesh("Trans Left Leg", baseData.LLeg, false, true, false)
        applyRawMesh("Trans Right Leg", baseData.RLeg, false, true, false)
        applyRawMesh("Trans Left Butt", baseData.LButt, false, false, true)
        applyRawMesh("Trans Right Butt", baseData.RButt, false, false, true)
        if transClothes then
            applyRawMesh("Trans NLBreast", baseData.NLBreast, true, false, false)
            applyRawMesh("Trans NRBreast", baseData.NRBreast, true, false, false)
            applyRawMesh("Trans Clothing Breast", baseData.ClothingBreast, true, false, false)
        else
            applyRawMesh("Trans Left Breast", baseData.LeftBreast, true, false, false)
            applyRawMesh("Trans Right Breast", baseData.RightBreast, true, false, false)
        end
        refreshTransClothing()
    end

    local function setTransClothes(value)
        transClothes = value and true or false
        rebuildTransBody()
    end
    local function setTransLegsScale(v)
        TransLegsScale = tonumber(v) or 1.0
        _G.MeshsLegsScale = TransLegsScale
        rebuildTransBody()
    end
    local function setTransBreastsScale(v)
        TransBreastsScale = tonumber(v) or 1.0
        _G.MeshsBreastsScale = TransBreastsScale
        rebuildTransBody()
    end
    local function setTransButtsScale(v)
        TransButtsScale = tonumber(v) or 1.0
        _G.MeshsButtsScale = TransButtsScale
        rebuildTransBody()
    end
    local function setTransNippleColor(color)
        nippleColor = color
        if not transClothes then
            for _, name in ipairs({ "Trans Left Breast", "Trans Right Breast" }) do
                local p = Character:FindFirstChild(name)
                if p then
                    local d = p:FindFirstChild("Areola Decal")
                    if d then d.Color3 = color else applyNipple(p) end
                end
            end
        end
    end

    if LP == LocalPlayer then
        _G.SetTransClothes = setTransClothes
        _G.SetTransLegsScale = setTransLegsScale
        _G.SetTransBreastsScale = setTransBreastsScale
        _G.SetTransButtsScale = setTransButtsScale
        _G.SetTransNippleColor = setTransNippleColor
    end

    rebuildTransBody()

    local colorConn = Torso:GetPropertyChangedSignal("Color"):Connect(function()
        local newColor = Torso.Color
        for _, obj in ipairs(Character:GetChildren()) do
            if obj:IsA("BasePart") and (obj.Name:find("Trans") or obj.Name:find("Overlay")) then
                obj.Color = newColor
                killShadow(obj)
            end
        end
    end)
    local addedConn = Character.ChildAdded:Connect(function(c)
        if c:IsA("Shirt") or c:IsA("Pants") then
            task.wait(0.1); refreshTransClothing()
            local chest = Character:FindFirstChild("Trans Clothing Breast")
            if chest and transClothes then
                local shirtTex = getClothingTexture("Shirt")
                if shirtTex then
                    local sm = chest:FindFirstChildOfClass("SpecialMesh")
                    if sm then sm.TextureId = shirtTex; chest.Transparency = 0.011 end
                end
            end
        end
    end)
    local removedConn = Character.ChildRemoved:Connect(function(c)
        if c:IsA("Shirt") or c:IsA("Pants") then task.wait(0.1); refreshTransClothing() end
    end)

    local entry = {
        type = "Trans",
        setClothes = setTransClothes,
        setLegsScale = setTransLegsScale,
        setBreastsScale = setTransBreastsScale,
        setButtsScale = setTransButtsScale,
        setNippleColor = setTransNippleColor,
        _conns = {colorConn, addedConn, removedConn},
    }
    if setterRegistry then setterRegistry[LP] = entry end
    if LP == LocalPlayer then SelfSetters[LP] = entry end
    return true
end

-- ============================================
-- SCRIPT DE MESHES (CRUEL & C) — SÓ R6
-- ============================================
local function loadCruelScript(targetPlayer, setterRegistry)
    local LP = targetPlayer or LocalPlayer
    local Character = LP.Character or LP.CharacterAdded:Wait()
    local Humanoid = Character:WaitForChild("Humanoid", 5)
    if not Humanoid then return end
    if Humanoid.RigType ~= Enum.HumanoidRigType.R6 then return end

    local Torso = Character:FindFirstChild("Torso")
    if not Torso then return end

    local downloadFile = downloadFileShared

    local clothes = _G.MeshsClothesState == nil or _G.MeshsClothesState
    local CruelScale = _G.MeshsCruelScale or 1.0
    local nippleColor = _G.MeshsNippleColor

    local FILES = { Rod = "C1Rod.mesh", Sphere = "C2Sphere.mesh", Tip = "C3Tip.mesh", Cruel = "Cruel.mesh" }

    local PARTS = {
        { name="Rod",    off=Vector3.new(0.0072,-0.9719,-1.0716), rot=CFrame.Angles(0,math.rad(-90),0), extraScale=1.0, extraZ=0 },
        { name="Sphere", off=Vector3.new(-0.0005,-1.2641,-0.5228), rot=CFrame.Angles(0,math.rad(90),0), extraScale=1.0, extraZ=0 },
        { name="Tip",    off=Vector3.new(0.0021,-0.9556,-1.6934),  rot=CFrame.Angles(0,math.rad(90),0), extraScale=1.10, extraZ=0 },
    }

    local CRUEL_OFF = Vector3.new(0, -1.20078146, -0.534057617)
    local CRUEL_SCALE_BASE = 0.6499955058097839
    local CRUEL_ROT = CFrame.Angles(0, math.rad(0), 0)
    local PIVOT = Vector3.new(0.0072, -0.9719, -0.5)
    local SHIFT_Z = -0.08

    local currentParts = {}

    local function applyClothesTexture(part, textureId)
        if not textureId or textureId == "" then return end
        if not part or not part:IsA("BasePart") then return end
        local mesh = part:FindFirstChildOfClass("SpecialMesh")
        if mesh then
            local ok = pcall(function() mesh.TextureId = textureId end)
            if ok then part.Transparency = 0 end
        end
    end

    local function getSkinColor()
        local torso = Character:FindFirstChild("Torso")
        if torso then return torso.Color end
        return Color3.new(1, 1, 1)
    end

    local function getCurrentTexture()
        local pants = Character:FindFirstChildOfClass("Pants")
        if pants and pants.PantsTemplate ~= "" then return pants.PantsTemplate end
        local shirt = Character:FindFirstChildOfClass("Shirt")
        if shirt and shirt.ShirtTemplate ~= "" then return shirt.ShirtTemplate end
        return ""
    end

    local function applyGroup()
        local torso = Character:FindFirstChild("Torso")
        if not torso then return end
        for _, c in ipairs(torso:GetChildren()) do
            if c.Name:sub(1,12) == "MeshGroup_C_" then c:Destroy() end
        end
        currentParts = {}
        local finalTexture = getCurrentTexture()
        local skinColor = getSkinColor()
        local s = CruelScale

        if clothes then
            local url = downloadFile(FILES.Cruel)
            if url then
                local novoOff = PIVOT + (CRUEL_OFF - PIVOT) * s + Vector3.new(0, 0, SHIFT_Z)
                local part = Instance.new("Part")
                part.Name = "MeshGroup_C_Cruel"
                part.Anchored=false; part.CanCollide=false; part.CanQuery=false; part.CanTouch=false; part.Massless=true
                part.CastShadow = false
                part.Transparency=0.011
                part.Material=Enum.Material.SmoothPlastic
                part.CustomPhysicalProperties=PhysicalProperties.new(0.001,0,0)
                part.Size = Vector3.one
                part.CFrame = torso.CFrame
                part.Parent = torso
                killShadow(part)
                local mesh = Instance.new("SpecialMesh")
                mesh.MeshType = Enum.MeshType.FileMesh
                mesh.MeshId = url
                local finalScale = s * CRUEL_SCALE_BASE
                mesh.Scale = Vector3.new(finalScale, finalScale, finalScale)
                mesh.Parent = part
                applyClothesTexture(part, finalTexture)
                local weld = Instance.new("Weld")
                weld.Part0 = torso; weld.Part1 = part
                weld.C0 = CFrame.new(novoOff) * CRUEL_ROT
                weld.C1 = CFrame.new()
                weld.Parent = part
                if LP == LocalPlayer then registerPhysicsMesh(part) end
                table.insert(currentParts, part)
            end
        else
            for _, p in ipairs(PARTS) do
                local url = downloadFile(FILES[p.name])
                if url then
                    local novoOff = PIVOT + (p.off - PIVOT) * s + Vector3.new(0, 0, SHIFT_Z + p.extraZ)
                    local part = Instance.new("Part")
                    part.Name = "MeshGroup_C_"..p.name
                    part.Anchored=false; part.CanCollide=false; part.CanQuery=false; part.CanTouch=false; part.Massless=true
                    part.CastShadow = false
                    part.Transparency=0
                    part.Material=Enum.Material.SmoothPlastic
                    part.CustomPhysicalProperties=PhysicalProperties.new(0.001,0,0)
                    part.Size = Vector3.one
                    part.CFrame = torso.CFrame
                    part.Color = (p.name == "Tip") and nippleColor or skinColor
                    part.Parent = torso
                    killShadow(part)
                    local mesh = Instance.new("SpecialMesh")
                    mesh.MeshType = Enum.MeshType.FileMesh
                    mesh.MeshId = url
                    local finalScale = s * p.extraScale
                    mesh.Scale = Vector3.new(finalScale, finalScale, finalScale)
                    mesh.Parent = part
                    local weld = Instance.new("Weld")
                    weld.Part0 = torso; weld.Part1 = part
                    weld.C0 = CFrame.new(novoOff) * p.rot
                    weld.C1 = CFrame.new()
                    weld.Parent = part
                    if LP == LocalPlayer then registerPhysicsMesh(part) end
                    table.insert(currentParts, part)
                end
            end
        end
    end

    local function setCruelClothes(value)
        clothes = value and true or false
        applyGroup()
    end
    local function setCruelScale(v)
        CruelScale = tonumber(v) or 1.0
        _G.MeshsCruelScale = CruelScale
        applyGroup()
    end
    local function setCruelNippleColor(color)
        nippleColor = color
        if not clothes then
            for _, p in ipairs(currentParts) do
                if p.Name == "MeshGroup_C_Tip" then p.Color = nippleColor end
            end
        end
    end

    if LP == LocalPlayer then
        _G.SetCruelClothes = setCruelClothes
        _G.SetCruelScale = setCruelScale
        _G.SetCruelNippleColor = setCruelNippleColor
    end

    task.spawn(applyGroup)

    local addedConn = Character.ChildAdded:Connect(function(c)
        if (c:IsA("Pants") or c:IsA("Shirt")) and clothes then
            task.wait(0.5); applyGroup()
        end
    end)
    local removedConn = Character.ChildRemoved:Connect(function(c)
        if (c:IsA("Pants") or c:IsA("Shirt")) and clothes then
            task.wait(0.5); applyGroup()
        end
    end)

    local torso = Character:FindFirstChild("Torso")
    local colorConn = torso and torso:GetPropertyChangedSignal("Color"):Connect(function()
        local newSkin = torso.Color
        for _, part in ipairs(currentParts) do
            if part.Name ~= "MeshGroup_C_Tip" and part.Name ~= "MeshGroup_C_Cruel" then
                part.Color = newSkin
                killShadow(part)
            end
        end
    end) or nil

    if setterRegistry and setterRegistry[LP] then
        setterRegistry[LP].setCruelClothes = setCruelClothes
        setterRegistry[LP].setCruelScale = setCruelScale
        setterRegistry[LP].setCruelNippleColor = setCruelNippleColor
        setterRegistry[LP]._conns = setterRegistry[LP]._conns or {}
        table.insert(setterRegistry[LP]._conns, addedConn)
        table.insert(setterRegistry[LP]._conns, removedConn)
        if colorConn then table.insert(setterRegistry[LP]._conns, colorConn) end
        if LP == LocalPlayer then SelfSetters[LP] = setterRegistry[LP] end
    end
    return true
end

-- ============================================
-- HELPER: scrub MeshGroup_C_* / MeshGroup_Puh / MeshGroup_Vava
-- ============================================
local function scrubMeshGroupsLocal()
    local Character = LocalPlayer.Character
    if not Character then return end
    local torso = Character:FindFirstChild("Torso")
    local function scrub(root)
        if not root then return end
        for _, c in ipairs(root:GetChildren()) do
            if c.Name:sub(1,12) == "MeshGroup_C_"
                or c.Name == "MeshGroup_Puh"
                or c.Name == "MeshGroup_Vava" then
                c:Destroy()
            end
        end
    end
    scrub(Character)
    scrub(torso)
end

-- ============================================
-- DESTRUIR MESHES (LocalPlayer)
-- ============================================
local function clearWomanMeshes()
    local Character = LocalPlayer.Character
    if Character then
        local names = {
            "NLBreast Custom", "NRBreast Custom", "Clothing Breast Custom",
            "Left Breast Custom", "Right Breast Custom", "Torso Custom",
            "Left Arm Custom", "Right Arm Custom", "Left Leg Custom", "Right Leg Custom",
            "Left Butt Custom", "Right Butt Custom",
            "Torso Overlay", "Left Arm Overlay", "Right Arm Overlay",
            "Left Leg Overlay", "Right Leg Overlay", "Left Butt Overlay", "Right Butt Overlay",
            "MeshGroup_Puh", "MeshGroup_Vava"
        }
        for _, name in ipairs(names) do
            local obj = Character:FindFirstChild(name)
            if obj then obj:Destroy() end
        end
    end
    scrubMeshGroupsLocal()
end

local function clearMaleMeshes()
    local Character = LocalPlayer.Character
    if Character then
        local maleNames = {
            "Male Torso Custom", "Male Left Arm Custom", "Male Right Arm Custom",
            "Male Left Leg Custom", "Male Right Leg Custom",
            "Male Torso Overlay", "Male Left Arm Overlay", "Male Right Arm Overlay",
            "Male Left Leg Overlay", "Male Right Leg Overlay",
        }
        for _, name in ipairs(maleNames) do
            local obj = Character:FindFirstChild(name)
            if obj then obj:Destroy() end
        end
    end
    scrubMeshGroupsLocal()
end

local function clearFemboyMeshes()
    local Character = LocalPlayer.Character
    if Character then
        local femboyNames = {
            "Femboy Torso Custom", "Femboy Left Arm Custom", "Femboy Right Arm Custom",
            "Femboy Left Leg Custom", "Femboy Right Leg Custom",
            "Femboy Left Butt Custom", "Femboy Right Butt Custom",
            "Femboy Torso Overlay", "Femboy Left Arm Overlay", "Femboy Right Arm Overlay",
            "Femboy Left Leg Overlay", "Femboy Right Leg Overlay",
            "Femboy Left Butt Overlay", "Femboy Right Butt Overlay",
        }
        for _, name in ipairs(femboyNames) do
            local obj = Character:FindFirstChild(name)
            if obj then obj:Destroy() end
        end
    end
    scrubMeshGroupsLocal()
end

local function clearTransMeshes()
    local Character = LocalPlayer.Character
    if Character then
        local transNames = {
            "Trans Torso", "Trans Left Arm", "Trans Right Arm", "Trans Left Leg", "Trans Right Leg",
            "Trans Left Butt", "Trans Right Butt",
            "Trans Torso Overlay", "Trans Left Arm Overlay", "Trans Right Arm Overlay",
            "Trans Left Leg Overlay", "Trans Right Leg Overlay",
            "Trans Left Butt Overlay", "Trans Right Butt Overlay",
            "Trans NLBreast", "Trans NRBreast", "Trans Clothing Breast", "Trans Left Breast", "Trans Right Breast"
        }
        for _, name in ipairs(transNames) do
            local obj = Character:FindFirstChild(name)
            if obj then obj:Destroy() end
        end
    end
    scrubMeshGroupsLocal()
end

local function clearCruelMeshes()
    scrubMeshGroupsLocal()
end

local function restoreOriginalTransparency()
    local Character = LocalPlayer.Character
    if Character then
        for _, partName in ipairs({ "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
            local p = Character:FindFirstChild(partName)
            if p then p.Transparency = 0; p.LocalTransparencyModifier = 0 end
        end
    end
end

local function applyAllCurrentScalesToSelf()
    local bScale = _G.MeshsBreastsScale or 1
    local buScale = _G.MeshsButtsScale or 1
    local lScale = _G.MeshsLegsScale or 1
    local cScale = _G.MeshsCruelScale or 1
    local nColor = _G.MeshsNippleColor

    if WomanEnabled then
        if _G.SetBreastsScale then _G.SetBreastsScale(bScale) end
        if _G.SetButtsScale then _G.SetButtsScale(buScale) end
        if _G.SetLegsScale then _G.SetLegsScale(lScale) end
        if _G.SetNippleColor and nColor then _G.SetNippleColor(nColor) end
    elseif MaleEnabled then
        if _G.SetMaleLegsScale then _G.SetMaleLegsScale(lScale) end
    elseif FemboyEnabled then
        if _G.SetFemboyLegsScale then _G.SetFemboyLegsScale(lScale) end
        if _G.SetFemboyButtsScale then _G.SetFemboyButtsScale(buScale) end
    elseif TransEnabled then
        if _G.SetTransLegsScale then _G.SetTransLegsScale(lScale) end
        if _G.SetTransBreastsScale then _G.SetTransBreastsScale(bScale) end
        if _G.SetTransButtsScale then _G.SetTransButtsScale(buScale) end
        if _G.SetTransNippleColor and nColor then _G.SetTransNippleColor(nColor) end
    elseif FutanariEnabled then
        if _G.SetBreastsScale then _G.SetBreastsScale(bScale) end
        if _G.SetButtsScale then _G.SetButtsScale(buScale) end
        if _G.SetLegsScale then _G.SetLegsScale(lScale) end
        if _G.SetNippleColor and nColor then _G.SetNippleColor(nColor) end
    end
    if _G.SetCruelScale then _G.SetCruelScale(cScale) end
    if _G.SetCruelNippleColor and nColor then _G.SetCruelNippleColor(nColor) end
end

-- ============================================
-- TOGGLES (LocalPlayer)
-- ============================================
GenderTab.AddToggle("Woman", false, function(Value)
    WomanEnabled = Value
    if Value then
        if MaleEnabled then MaleEnabled = false; _G.SetMaleClothes = nil; _G.SetMaleLegsScale = nil; clearMaleMeshes(); restoreOriginalTransparency() end
        if FemboyEnabled then FemboyEnabled = false; _G.SetFemboyClothes = nil; _G.SetFemboyLegsScale = nil; _G.SetFemboyButtsScale = nil; clearFemboyMeshes(); restoreOriginalTransparency() end
        if TransEnabled then TransEnabled = false; _G.SetTransClothes = nil; clearTransMeshes(); restoreOriginalTransparency() end
        if FutanariEnabled then FutanariEnabled = false; _G.SetClothes = nil; clearWomanMeshes(); _G.SetCruelClothes = nil; _G.SetCruelScale = nil; restoreOriginalTransparency() end
        pcall(loadMeshsScript)
        if _G.SetClothes then _G.SetClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        applyAllCurrentScalesToSelf()
    else
        if _G.SetClothes then _G.SetClothes(false); _G.SetClothes = nil end
        clearWomanMeshes(); restoreOriginalTransparency()
    end
end)

GenderTab.AddToggle("Male", false, function(Value)
    MaleEnabled = Value
    if Value then
        if WomanEnabled then WomanEnabled = false; _G.SetClothes = nil; clearWomanMeshes(); restoreOriginalTransparency() end
        if FemboyEnabled then FemboyEnabled = false; _G.SetFemboyClothes = nil; _G.SetFemboyLegsScale = nil; _G.SetFemboyButtsScale = nil; clearFemboyMeshes(); restoreOriginalTransparency() end
        if TransEnabled then TransEnabled = false; _G.SetTransClothes = nil; clearTransMeshes(); restoreOriginalTransparency() end
        if FutanariEnabled then FutanariEnabled = false; _G.SetClothes = nil; clearWomanMeshes(); _G.SetCruelClothes = nil; _G.SetCruelScale = nil; restoreOriginalTransparency() end
        pcall(loadMaleScript); pcall(loadCruelScript)
        if _G.SetMaleClothes then _G.SetMaleClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        applyAllCurrentScalesToSelf()
    else
        if _G.SetMaleClothes then _G.SetMaleClothes(false); _G.SetMaleClothes = nil end
        _G.SetCruelScale = nil; _G.SetCruelClothes = nil
        clearMaleMeshes(); restoreOriginalTransparency()
    end
end)

GenderTab.AddToggle("Femboy", false, function(Value)
    FemboyEnabled = Value
    if Value then
        if WomanEnabled then WomanEnabled = false; _G.SetClothes = nil; clearWomanMeshes(); restoreOriginalTransparency() end
        if MaleEnabled then MaleEnabled = false; _G.SetMaleClothes = nil; clearMaleMeshes(); restoreOriginalTransparency() end
        if TransEnabled then TransEnabled = false; _G.SetTransClothes = nil; clearTransMeshes(); restoreOriginalTransparency() end
        if FutanariEnabled then FutanariEnabled = false; _G.SetClothes = nil; clearWomanMeshes(); _G.SetCruelClothes = nil; _G.SetCruelScale = nil; restoreOriginalTransparency() end
        pcall(loadFemboyScript); pcall(loadCruelScript)
        if _G.SetFemboyClothes then _G.SetFemboyClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        applyAllCurrentScalesToSelf()
    else
        if _G.SetFemboyClothes then _G.SetFemboyClothes(false); _G.SetFemboyClothes = nil end
        _G.SetCruelScale = nil; _G.SetCruelClothes = nil
        clearFemboyMeshes(); restoreOriginalTransparency()
    end
end)

GenderTab.AddToggle("Trans", false, function(Value)
    TransEnabled = Value
    if Value then
        if WomanEnabled then WomanEnabled = false; _G.SetClothes = nil; clearWomanMeshes(); restoreOriginalTransparency() end
        if MaleEnabled then MaleEnabled = false; _G.SetMaleClothes = nil; clearMaleMeshes(); restoreOriginalTransparency() end
        if FemboyEnabled then FemboyEnabled = false; _G.SetFemboyClothes = nil; clearFemboyMeshes(); restoreOriginalTransparency() end
        if FutanariEnabled then FutanariEnabled = false; _G.SetClothes = nil; clearWomanMeshes(); _G.SetCruelClothes = nil; _G.SetCruelScale = nil; restoreOriginalTransparency() end
        pcall(loadTransScript); pcall(loadCruelScript)
        if _G.SetTransClothes then _G.SetTransClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        applyAllCurrentScalesToSelf()
    else
        if _G.SetTransClothes then _G.SetTransClothes(false); _G.SetTransClothes = nil end
        _G.SetCruelScale = nil; _G.SetCruelClothes = nil
        clearTransMeshes(); restoreOriginalTransparency()
    end
end)

GenderTab.AddToggle("Futanari", false, function(Value)
    FutanariEnabled = Value
    if Value then
        if WomanEnabled then WomanEnabled = false; _G.SetClothes = nil; clearWomanMeshes(); restoreOriginalTransparency() end
        if MaleEnabled then MaleEnabled = false; _G.SetMaleClothes = nil; clearMaleMeshes(); restoreOriginalTransparency() end
        if FemboyEnabled then FemboyEnabled = false; _G.SetFemboyClothes = nil; clearFemboyMeshes(); restoreOriginalTransparency() end
        if TransEnabled then TransEnabled = false; _G.SetTransClothes = nil; clearTransMeshes(); restoreOriginalTransparency() end
        pcall(loadMeshsScript); pcall(loadCruelScript)
        if _G.SetClothes then _G.SetClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        applyAllCurrentScalesToSelf()
    else
        if _G.SetClothes then _G.SetClothes(false); _G.SetClothes = nil end
        _G.SetCruelScale = nil; _G.SetCruelClothes = nil
        clearWomanMeshes(); clearCruelMeshes(); restoreOriginalTransparency()
    end
end)

LocalPlayer.CharacterAdded:Connect(function(newCharacter)
    newCharacter:WaitForChild("Torso", 5)
    task.wait(0.05)
    if WomanEnabled then
        pcall(loadMeshsScript)
        if _G.SetClothes then _G.SetClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        task.wait(0.05); applyAllCurrentScalesToSelf()
    elseif MaleEnabled then
        pcall(loadMaleScript); pcall(loadCruelScript)
        if _G.SetMaleClothes then _G.SetMaleClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        task.wait(0.05); applyAllCurrentScalesToSelf()
    elseif FemboyEnabled then
        pcall(loadFemboyScript); pcall(loadCruelScript)
        if _G.SetFemboyClothes then _G.SetFemboyClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        task.wait(0.05); applyAllCurrentScalesToSelf()
    elseif TransEnabled then
        pcall(loadTransScript); pcall(loadCruelScript)
        if _G.SetTransClothes then _G.SetTransClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        task.wait(0.05); applyAllCurrentScalesToSelf()
    elseif FutanariEnabled then
        pcall(loadMeshsScript); pcall(loadCruelScript)
        if _G.SetClothes then _G.SetClothes(_G.MeshsClothesState == nil or _G.MeshsClothesState) end
        task.wait(0.05); applyAllCurrentScalesToSelf()
    end
end)

-- ============================================
-- OTHERS
-- ============================================
GenderTab.AddParagraph("Others", "Others Gender")

local OtherWomanEnabled    = false
local OtherMaleEnabled     = false
local OtherFemboyEnabled   = false
local OtherTransEnabled    = false
local OtherFutanariEnabled = false

local othersApplying = {}
local othersApplied = {}
local applyCooldowns = {}

local function getOthers()
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then table.insert(list, plr) end
    end
    return list
end

local function clearAllMeshesOn(char)
    if not char then return end
    local names = {
        "NLBreast Custom", "NRBreast Custom", "Clothing Breast Custom",
        "Left Breast Custom", "Right Breast Custom", "Torso Custom",
        "Left Arm Custom", "Right Arm Custom", "Left Leg Custom", "Right Leg Custom",
        "Left Butt Custom", "Right Butt Custom",
        "Torso Overlay", "Left Arm Overlay", "Right Arm Overlay",
        "Left Leg Overlay", "Right Leg Overlay", "Left Butt Overlay", "Right Butt Overlay",
        "MeshGroup_Puh", "MeshGroup_Vava",
        "Male Torso Custom", "Male Left Arm Custom", "Male Right Arm Custom",
        "Male Left Leg Custom", "Male Right Leg Custom",
        "Male Torso Overlay", "Male Left Arm Overlay", "Male Right Arm Overlay",
        "Male Left Leg Overlay", "Male Right Leg Overlay",
        "Femboy Torso Custom", "Femboy Left Arm Custom", "Femboy Right Arm Custom",
        "Femboy Left Leg Custom", "Femboy Right Leg Custom",
        "Femboy Left Butt Custom", "Femboy Right Butt Custom",
        "Femboy Torso Overlay", "Femboy Left Arm Overlay", "Femboy Right Arm Overlay",
        "Femboy Left Leg Overlay", "Femboy Right Leg Overlay",
        "Femboy Left Butt Overlay", "Femboy Right Butt Overlay",
        "Trans Torso", "Trans Left Arm", "Trans Right Arm", "Trans Left Leg", "Trans Right Leg",
        "Trans Left Butt", "Trans Right Butt",
        "Trans Torso Overlay", "Trans Left Arm Overlay", "Trans Right Arm Overlay",
        "Trans Left Leg Overlay", "Trans Right Leg Overlay",
        "Trans Left Butt Overlay", "Trans Right Butt Overlay",
        "Trans NLBreast", "Trans NRBreast", "Trans Clothing Breast",
        "Trans Left Breast", "Trans Right Breast",
    }
    for _, name in ipairs(names) do
        local obj = char:FindFirstChild(name)
        if obj then obj:Destroy() end
    end
    local function scrubMeshGroups(root)
        if not root then return end
        for _, c in ipairs(root:GetChildren()) do
            if c.Name:sub(1,12) == "MeshGroup_C_" or c.Name == "MeshGroup_Puh" or c.Name == "MeshGroup_Vava" then
                c:Destroy()
            end
        end
    end
    scrubMeshGroups(char)
    scrubMeshGroups(char:FindFirstChild("Torso"))
    scrubMeshGroups(char:FindFirstChild("HumanoidRootPart"))
    for _, partName in ipairs({ "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
        local p = char:FindFirstChild(partName)
        if p then p.Transparency = 0; p.LocalTransparencyModifier = 0 end
    end
end

local function resetOtherToggles(except)
    if except ~= "Woman"    and OtherWomanEnabled    then OtherWomanEnabled    = false end
    if except ~= "Male"     and OtherMaleEnabled     then OtherMaleEnabled     = false end
    if except ~= "Femboy"   and OtherFemboyEnabled   then OtherFemboyEnabled   = false end
    if except ~= "Trans"    and OtherTransEnabled    then OtherTransEnabled    = false end
    if except ~= "Futanari" and OtherFutanariEnabled then OtherFutanariEnabled = false end
end

local function unregisterSetter(plr)
    local s = OtherSetters[plr]
    if s and s._conns then
        for _, c in ipairs(s._conns) do pcall(function() c:Disconnect() end) end
    end
    OtherSetters[plr] = nil
end

local function applyAllCurrentScalesToSetter(setter, plr)
    if not setter then return end
    if plr == LocalPlayer then return end
    local bScale = _G.MeshsBreastsScale or 1
    local buScale = _G.MeshsButtsScale or 1
    local lScale = _G.MeshsLegsScale or 1
    local cScale = _G.MeshsCruelScale or 1
    local nColor = _G.MeshsNippleColor

    if setter.setBreastsScale then pcall(setter.setBreastsScale, bScale) end
    if setter.setButtsScale then pcall(setter.setButtsScale, buScale) end
    if setter.setLegsScale then pcall(setter.setLegsScale, lScale) end
    if setter.setCruelScale then pcall(setter.setCruelScale, cScale) end
    if setter.setNippleColor and nColor then pcall(setter.setNippleColor, nColor) end
    if setter.setCruelNippleColor and nColor then pcall(setter.setCruelNippleColor, nColor) end
end

local function applyMeshesToPlayer(plr)
    if not plr or plr == LocalPlayer then return end
    if othersApplying[plr] then return end
    othersApplying[plr] = true

    pcall(function()
        local char = plr.Character
        if not char then return end
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R6 then
            if othersApplied[plr] then
                clearAllMeshesOn(char)
                unregisterSetter(plr)
                othersApplied[plr] = nil
            end
            return
        end

        local targetType = OtherWomanEnabled and "Woman"
                        or OtherMaleEnabled and "Male"
                        or OtherFemboyEnabled and "Femboy"
                        or OtherTransEnabled and "Trans"
                        or OtherFutanariEnabled and "Futanari"
                        or nil

        unregisterSetter(plr)

        if not targetType then
            clearAllMeshesOn(char)
            othersApplied[plr] = nil
            return
        end

        if othersApplied[plr] == targetType and OtherSetters[plr] then
            local setter = OtherSetters[plr]
            local clothesState = _G.MeshsClothesState == nil or _G.MeshsClothesState
            if setter.setClothes then pcall(setter.setClothes, clothesState) end
            if setter.setCruelClothes then pcall(setter.setCruelClothes, clothesState) end
            applyAllCurrentScalesToSetter(setter, plr)
            return
        end

        clearAllMeshesOn(char)

        if targetType == "Woman" then
            pcall(loadMeshsScript, plr, OtherSetters)
        elseif targetType == "Male" then
            pcall(loadMaleScript, plr, OtherSetters)
            pcall(loadCruelScript, plr, OtherSetters)
        elseif targetType == "Femboy" then
            pcall(loadFemboyScript, plr, OtherSetters)
            pcall(loadCruelScript, plr, OtherSetters)
        elseif targetType == "Trans" then
            pcall(loadTransScript, plr, OtherSetters)
            pcall(loadCruelScript, plr, OtherSetters)
        elseif targetType == "Futanari" then
            pcall(loadMeshsScript, plr, OtherSetters)
            pcall(loadCruelScript, plr, OtherSetters)
        end

        othersApplied[plr] = targetType

        local setter = OtherSetters[plr]
        if setter then
            local clothesState = _G.MeshsClothesState == nil or _G.MeshsClothesState
            if setter.setClothes then pcall(setter.setClothes, clothesState) end
            if setter.setCruelClothes then pcall(setter.setCruelClothes, clothesState) end
            applyAllCurrentScalesToSetter(setter, plr)
        end
    end)

    othersApplying[plr] = false
end

local applyAllDebounce = nil
local function applyMeshesToAllOthers()
    if applyAllDebounce then task.cancel(applyAllDebounce) end
    applyAllDebounce = task.delay(0.15, function()
        applyAllDebounce = nil
        local now = tick()
        local list = getOthers()
        for i, plr in ipairs(list) do
            if (applyCooldowns[plr] or 0) + 0.2 < now then
                applyCooldowns[plr] = now
                task.spawn(function() applyMeshesToPlayer(plr) end)
            end
            if i % 2 == 0 then task.wait() end
        end
    end)
end

local function broadcastToSetters(key, value)
    local setters = {}
    for plr, s in pairs(OtherSetters) do
        if plr and plr.Parent and plr ~= LocalPlayer and s[key] then
            table.insert(setters, s)
        end
    end
    task.spawn(function()
        for i, s in ipairs(setters) do
            pcall(s[key], value)
            if i % 3 == 0 then task.wait() end
        end
    end)
end

local function updateClothesOnAllOthers(clothingValue)
    local setters = {}
    for plr, s in pairs(OtherSetters) do
        if plr and plr.Parent and plr ~= LocalPlayer then
            table.insert(setters, {plr = plr, s = s})
        else
            OtherSetters[plr] = nil
        end
    end
    task.spawn(function()
        for i, pair in ipairs(setters) do
            local s = pair.s
            if s.setClothes then pcall(s.setClothes, clothingValue) end
            if s.setCruelClothes then pcall(s.setCruelClothes, clothingValue) end
            applyAllCurrentScalesToSetter(s, pair.plr)
            if i % 2 == 0 then task.wait() end
        end
    end)
end

local otherRespawnConns = {}
local function watchPlayer(plr)
    if plr == LocalPlayer then return end
    if otherRespawnConns[plr] then return end
    otherRespawnConns[plr] = plr.CharacterAdded:Connect(function(char)
        local humanoid = char:WaitForChild("Humanoid", 10)
        if not humanoid then return end

        if humanoid.RigType ~= Enum.HumanoidRigType.R6 then
            if othersApplied[plr] then
                clearAllMeshesOn(char)
                unregisterSetter(plr)
                othersApplied[plr] = nil
            end
            return
        end

        char:WaitForChild("Torso", 5)
        task.wait(0.2)

        unregisterSetter(plr)
        othersApplied[plr] = nil
        if OtherWomanEnabled or OtherMaleEnabled or OtherFemboyEnabled or OtherTransEnabled or OtherFutanariEnabled then
            applyMeshesToPlayer(plr)
        end
    end)
end

for _, plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end

Players.PlayerAdded:Connect(function(plr)
    watchPlayer(plr)
    if OtherWomanEnabled or OtherMaleEnabled or OtherFemboyEnabled or OtherTransEnabled or OtherFutanariEnabled then
        task.spawn(function()
            local char = plr.Character or plr.CharacterAdded:Wait()
            local humanoid = char:WaitForChild("Humanoid", 10)
            if humanoid and humanoid.RigType == Enum.HumanoidRigType.R6 then
                task.wait(0.3)
                applyMeshesToPlayer(plr)
            end
        end)
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    if otherRespawnConns[plr] then
        otherRespawnConns[plr]:Disconnect()
        otherRespawnConns[plr] = nil
    end
    unregisterSetter(plr)
    othersApplied[plr] = nil
    othersApplying[plr] = nil
    applyCooldowns[plr] = nil
end)

GenderTab.AddToggle("Others: Woman", false, function(Value)
    resetOtherToggles("Woman")
    OtherWomanEnabled = Value
    if not Value then
        for plr, setter in pairs(OtherSetters) do
            if setter.type == "Woman" then OtherSetters[plr] = nil end
        end
        for plr in pairs(othersApplied) do othersApplied[plr] = nil end
    end
    applyMeshesToAllOthers()
end)

GenderTab.AddToggle("Others: Male", false, function(Value)
    resetOtherToggles("Male")
    OtherMaleEnabled = Value
    if not Value then
        for plr, setter in pairs(OtherSetters) do
            if setter.type == "Male" then OtherSetters[plr] = nil end
        end
        for plr in pairs(othersApplied) do othersApplied[plr] = nil end
    end
    applyMeshesToAllOthers()
end)

GenderTab.AddToggle("Others: Femboy", false, function(Value)
    resetOtherToggles("Femboy")
    OtherFemboyEnabled = Value
    if not Value then
        for plr, setter in pairs(OtherSetters) do
            if setter.type == "Femboy" then OtherSetters[plr] = nil end
        end
        for plr in pairs(othersApplied) do othersApplied[plr] = nil end
    end
    applyMeshesToAllOthers()
end)

GenderTab.AddToggle("Others: Trans", false, function(Value)
    resetOtherToggles("Trans")
    OtherTransEnabled = Value
    if not Value then
        for plr, setter in pairs(OtherSetters) do
            if setter.type == "Trans" then OtherSetters[plr] = nil end
        end
        for plr in pairs(othersApplied) do othersApplied[plr] = nil end
    end
    applyMeshesToAllOthers()
end)

GenderTab.AddToggle("Others: Futanari", false, function(Value)
    resetOtherToggles("Futanari")
    OtherFutanariEnabled = Value
    if not Value then
        for plr, setter in pairs(OtherSetters) do
            if setter.type == "Futanari" then OtherSetters[plr] = nil end
        end
        for plr in pairs(othersApplied) do othersApplied[plr] = nil end
    end
    applyMeshesToAllOthers()
end)

-- ============================================
-- TAB CHARACTER
-- ============================================
CharacterTab.AddToggle("Clothing", true, function(Value)
    _G.MeshsClothesState = Value
    if WomanEnabled and _G.SetClothes then _G.SetClothes(Value)
    elseif MaleEnabled and _G.SetMaleClothes then _G.SetMaleClothes(Value)
    elseif FemboyEnabled and _G.SetFemboyClothes then _G.SetFemboyClothes(Value)
    elseif TransEnabled and _G.SetTransClothes then _G.SetTransClothes(Value)
    elseif FutanariEnabled and _G.SetClothes then _G.SetClothes(Value) end
    if _G.SetCruelClothes then _G.SetCruelClothes(Value) end
    updateClothesOnAllOthers(Value)
end)

CharacterTab.AddToggle("Physics", false, function(Value)
    setPhysicsEnabled(Value)
end)


CharacterTab.AddSlider("Physics Rotation", 0, 100, 40, function(value)
    RotationPhysicsMultiply = value / 10
end)

-- =============== TAIL PHYSICS (otimizado) ===============

local DEFAULT_LINEARAMP  = Vector3.new(6.4, 2.5333333, 6.4)
local DEFAULT_ANGULARAMP = Vector3.new(0, 18, 0)

local config = {
    stiffness = 96,
    damping = 9,
    linearamp = DEFAULT_LINEARAMP,
    angularamp = DEFAULT_ANGULARAMP,
    wagenabled = true,
    wagdrop = 0.2,
    wagsway = 0.4,
    wagroll = 0.5,
    wagblendin = 0.008,
    wagblendout = 0.02,
    wagspeed = 1,
    timescale = 1,
    windenabled = false,
    gravityenabled = false,
    customwind = Vector3.zero,
    customforce = Vector3.zero,
    maxdistance = 900,
    maxtails = 5,
    movethreshold = 15,
    includednames = {},
}

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local cam = workspace.CurrentCamera

local sin, cos = math.sin, math.cos
local min, max = math.min, math.max
local insert, find, remove, sort = table.insert, table.find, table.remove, table.sort

local TIMESTEP = 1 / 120
local INV_TIMESTEP = 120

-- Constantes locais (evita property access do Vector3.zero / CFrame.identity)
local ZERO = Vector3.new(0, 0, 0)
local IDENTITY = CFrame.new()

-- Cache de GetScale por personagem (weak keys = auto cleanup)
local scaleCache = setmetatable({}, { __mode = "k" })
local function getCharScale(c)
    local s = scaleCache[c]
    if s == nil then
        s = c:GetScale()
        scaleCache[c] = s
    end
    return s
end

local tails = {}
local tracked = {}
local wagTime = 0
local windTime = 0
local accum = 0

local windDir = ZERO
local windAlpha = 0
local windAlpha04 = 0
local windAlpha006 = 0
local hasWind = false

local gravForce = ZERO
local linearForce = ZERO
local hasLinear = false

local character = nil
local connections = {}
local characterCleanup = {}
local running = false

local function springCalc(pos, vel, stiff, damp)
    local accel = stiff * pos + damp * vel
    local newVel = vel - accel * TIMESTEP
    return pos + newVel * TIMESTEP, newVel
end

local function vecToAngles(v)
    return CFrame.fromEulerAngles(v.X, v.Y, v.Z)
end

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function updateWind()
    local wf = config.windenabled and (workspace.GlobalWind + config.customwind) or config.customwind
    if wf.Magnitude > 0 then
        windDir = wf.Unit
    else
        windDir = ZERO
    end
    windAlpha = wf.Magnitude * 0.5
    windAlpha04 = windAlpha * 0.4
    windAlpha006 = windAlpha * windAlpha * 0.06
    hasWind = windAlpha > 0
end

local function updateLinear()
    linearForce = config.gravityenabled and (gravForce + config.customforce) or config.customforce
    hasLinear = linearForce.Magnitude > 0
end

local function updateGravity()
    gravForce = Vector3.new(0, max((196.2 - workspace.Gravity) * 0.004, -1))
    updateLinear()
end

local function getWagOffset(tail)
    local blend = tail.wagblend
    if tail.angvel.Magnitude > 0.3 then
        blend = blend < 0.01 and 0 or blend * (1 - config.wagblendout)
    else
        blend = blend > 0.99 and 1 or lerp(blend, 1, config.wagblendin)
    end
    tail.wagblend = blend
    if blend <= 0 then
        return ZERO
    end
    local wt = wagTime + tail.seed
    local ft = wt + sin(wt) * sin(wt * 0.22727272727272727) * 0.9
    return Vector3.new(
        (sin(ft * 2) + 0.8) * config.wagdrop * blend,
        cos(ft) * config.wagsway * blend,
        sin(ft) * -config.wagroll * blend
    )
end

local function updateInterp(tail, alpha)
    local scale = tail.invscale * getCharScale(tail.char)
    local cf = tail.prevweld:Lerp(tail.curweld, alpha)
    if config.wagenabled then
        cf = cf * (cf:ToObjectSpace(tail.pivot * vecToAngles(getWagOffset(tail)) * tail.invpivot)):Inverse()
    end
    tail.weld.C0 = cf.Rotation + cf.Position * scale
end

local function resetTail(tail)
    tail.prevroot = tail.root.CFrame
    tail.prevdelta = IDENTITY
    tail.prevweld = tail.origcf
    tail.curweld = tail.origcf
    tail.angle = ZERO
    tail.angvel = ZERO
    tail.wagblend = 0
    tail.rendering = true
end

local function restoreTail(tail)
    tail.rendering = false
    local scale = tail.invscale * getCharScale(tail.char)
    tail.weld.C0 = tail.origcf.Rotation + tail.origcf.Position * scale
end

local function updateTail(tail, doWeld, alpha)
    local rootcf = tail.root.CFrame
    local delta = tail.prevroot:ToObjectSpace(rootcf)
    if delta.Position.Magnitude > config.movethreshold then
        delta = delta.Rotation
    end
    local accel = tail.prevdelta:ToObjectSpace(delta)
    local force = accel.Position * config.linearamp
    if hasWind then
        local s4 = sin(windTime * 4)
        local unstable = sin(windTime * 2 * s4) * windAlpha04
        local stable = sin(windTime * 2) * s4
        local wf = windDir * windAlpha006 * (1 + (stable + unstable) * 0.4)
        force -= rootcf:VectorToObjectSpace(wf)
    end
    if hasLinear then
        force -= rootcf:VectorToObjectSpace(linearForce)
    end
    local pivot = tail.pivot
    local disp = pivot.Position - tail.prevweld.Position
    local torque = disp:Cross(force)
    local x, y, z = accel:ToEulerAnglesXYZ()
    local angaccel = Vector3.new(x, y, z) * config.angularamp
    local newangle, newangvel = springCalc(tail.angle, tail.angvel, config.stiffness, config.damping)
    tail.angle = newangle
    local scale = tail.invscale * getCharScale(tail.char)
    tail.angvel = newangvel + torque / scale - angaccel
    local newcur = pivot * vecToAngles(newangle) * tail.invpivot
    local newprev = tail.curweld
    if doWeld then
        local cf = newprev:Lerp(newcur, alpha)
        if config.wagenabled then
            cf = cf * (cf:ToObjectSpace(pivot * vecToAngles(getWagOffset(tail)) * tail.invpivot)):Inverse()
        end
        tail.weld.C0 = cf.Rotation + cf.Position * scale
    end
    tail.prevroot = rootcf
    tail.prevdelta = delta
    tail.prevweld = newprev
    tail.curweld = newcur
end

local function getPivot(root)
    local waistrig = root:FindFirstChild("WaistRigAttachment")
    if waistrig and waistrig:IsA("Attachment") then
        return waistrig.CFrame * CFrame.new(0, 0, root.Size.Z * 0.5)
    end
    local waistback = root:FindFirstChild("WaistBackAttachment")
    if waistback and waistback:IsA("Attachment") then
        return waistback.CFrame * CFrame.new(0, 0.3, 0)
    end
    return nil
end

local function nameToSeed(name)
    local seed = 0
    for i = 1, #name do
        seed += string.byte(name, i) ^ 2
    end
    return seed
end

local function removeTail(tail)
    local idx = find(tails, tail)
    if idx then
        remove(tails, idx)
    end
end

local function setupWeld(characterModel, weld, tailPart, customPivot)
    local flipped = false
    local root = weld.Part0
    if not root then return end
    if root == tailPart then
        root = weld.Part1
        if not root then return end
        flipped = true
    end
    local pivot
    if customPivot then
        pivot = typeof(customPivot) == "CFrame" and customPivot or customPivot.CFrame
    else
        pivot = getPivot(root)
    end
    if not pivot then return end
    local origcf
    if flipped then
        origcf = weld.C1 * weld.C0:Inverse()
        weld.Part0, weld.Part1 = root, tailPart
    else
        origcf = weld.C0 * weld.C1:Inverse()
    end
    weld.C0 = origcf
    weld.C1 = IDENTITY
    local localPivot = origcf:ToObjectSpace(CFrame.new(pivot.Position))
    local seed = nameToSeed(characterModel.Name)
    local plr = Players:GetPlayerFromCharacter(characterModel)
    if plr then
        seed += plr.UserId
    end
    local tail = {
        root = root,
        prevroot = root.CFrame,
        prevdelta = IDENTITY,
        weld = weld,
        origcf = origcf,
        prevweld = origcf,
        curweld = origcf,
        angle = ZERO,
        angvel = ZERO,
        wagblend = 0,
        seed = seed,
        pivot = origcf * localPivot,
        invpivot = localPivot:Inverse(),
        char = characterModel,
        invscale = 1 / characterModel:GetScale(),
        dist = 0,
        rendering = false,
    }
    insert(tails, tail)
    local ancConn
    ancConn = weld.AncestryChanged:Connect(function()
        if not weld.Parent then
            removeTail(tail)
            ancConn:Disconnect()
        end
    end)
end

local function setupAccessory(characterModel, accessory)
    local handle = accessory:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then
        accessory.ChildAdded:Once(function()
            setupAccessory(characterModel, accessory)
        end)
        return
    end
    local weld = handle:FindFirstChild("AccessoryWeld")
    if weld and weld:IsA("Weld") then
        setupWeld(characterModel, weld, handle, nil)
    end
end

local function isTail(accessory)
    local acctype = accessory.AccessoryType
    local accname = accessory.Name:lower()
    if acctype == Enum.AccessoryType.Back or acctype == Enum.AccessoryType.Waist then
        if accname:find("tail", 1, true) then
            return true
        end
        for i = 1, #config.includednames do
            if accessory.Name == config.includednames[i] then
                return true
            end
        end
    end
    return false
end

local function setupChar(characterModel)
    if tracked[characterModel] then return end
    tracked[characterModel] = true

    local childConn = characterModel.ChildAdded:Connect(function(child)
        if child:IsA("Accessory") and isTail(child) then
            setupAccessory(characterModel, child)
        end
    end)

    for _, child in characterModel:GetChildren() do
        if child:IsA("Accessory") and isTail(child) then
            setupAccessory(characterModel, child)
        end
    end

    local parentConn
    parentConn = characterModel:GetPropertyChangedSignal("Parent"):Connect(function()
        if not characterModel.Parent then
            tracked[characterModel] = nil
            childConn:Disconnect()
            parentConn:Disconnect()
        end
    end)

    insert(characterCleanup, function()
        childConn:Disconnect()
        parentConn:Disconnect()
    end)
end

local function sortByDist(a, b)
    return a.dist < b.dist
end

local function onPreRender(dt)
    if #tails == 0 then return end

    dt = min(dt, 0.1) * config.timescale
    wagTime += dt * config.wagspeed
    windTime += dt
    accum += dt
    local steps = 0
    while accum >= TIMESTEP do
        accum -= TIMESTEP
        steps += 1
    end

    local campos = cam.CFrame.Position
    local rendering = {}
    local renderingCount = 0

    for _, tail in tails do
        local dist = (tail.root.CFrame.Position - campos).Magnitude
        if dist <= config.maxdistance then
            tail.dist = dist
            renderingCount += 1
            rendering[renderingCount] = tail
        elseif tail.rendering then
            restoreTail(tail)
        end
    end

    if renderingCount == 0 then return end
    if renderingCount > 1 then
        sort(rendering, sortByDist)
    end

    local interp = steps == 0
    local alpha = accum * INV_TIMESTEP
    local updated = 0

    for i = 1, renderingCount do
        local tail = rendering[i]
        if updated >= config.maxtails then
            if tail.rendering then
                restoreTail(tail)
            end
            continue
        end
        if interp then
            if tail.rendering then
                updateInterp(tail, alpha)
            end
        else
            if not tail.rendering then
                resetTail(tail)
            end
            for j = 1, steps do
                updateTail(tail, j == steps, alpha)
            end
        end
        updated += 1
    end
end

local function start()
    if running then return end
    running = true

    character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()

    updateWind()
    updateGravity()

    insert(connections, workspace:GetPropertyChangedSignal("GlobalWind"):Connect(updateWind))
    insert(connections, workspace:GetPropertyChangedSignal("Gravity"):Connect(updateGravity))

    setupChar(character)

    insert(connections, LocalPlayer.CharacterAdded:Connect(function(newChar)
        for _, fn in characterCleanup do fn() end
        characterCleanup = {}

        character = newChar
        tails = {}
        tracked = {}
        wagTime = 0
        windTime = 0
        accum = 0
        task.wait(0.5)
        if running then
            setupChar(newChar)
        end
    end))

    insert(connections, RunService.PreRender:Connect(onPreRender))
end

local function stop()
    if not running then return end
    running = false

    for _, conn in connections do
        conn:Disconnect()
    end
    connections = {}

    for _, fn in characterCleanup do fn() end
    characterCleanup = {}

    for _, tail in tails do
        restoreTail(tail)
    end
    tails = {}
    tracked = {}
end

-- =============== UI (Library existente) ===============

CharacterTab.AddToggle("Tail physics", false, function(Value)
    if Value then
        start()
    else
        stop()
    end
end)

-- Slider 0..100, default 10 -> mult 1 = força padrão original
-- max 100 -> mult até 10x a força original
CharacterTab.AddSlider("Physics force", 0, 100, 10, function(value)
    local mult = value / 10
    config.linearamp  = DEFAULT_LINEARAMP  * mult
    config.angularamp = DEFAULT_ANGULARAMP * mult
end)

-- ============================================
-- BOTÕES CLOTHING
-- ============================================
CharacterTab.AddButton("Clothing Buttons", function()
    local player = LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")
    local old = playerGui:FindFirstChild("ClothingToggleButtons")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "ClothingToggleButtons"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 30
    gui.IgnoreGuiInset = true
    gui.Parent = playerGui

    local holder = Instance.new("Frame")
    holder.Name = "Holder"
    holder.AnchorPoint = Vector2.new(1, 0.5)
    holder.Position = UDim2.new(1, -20, 0.5, 0)
    holder.Size = UDim2.new(0, 56, 0, 124)
    holder.BackgroundTransparency = 1
    holder.Parent = gui

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 12)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = holder

    local TweenService = game:GetService("TweenService")

    local function makeCircleButton(text, color, order)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(56, 56)
        btn.BackgroundColor3 = color
        btn.BackgroundTransparency = 0.15
        btn.AutoButtonColor = false
        btn.Text = text
        btn.TextScaled = true
        btn.Font = Enum.Font.GothamBold
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.LayoutOrder = order
        btn.Parent = holder

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(1, 0)
        c.Parent = btn

        local s = Instance.new("UIStroke")
        s.Color = Color3.fromRGB(255, 255, 255)
        s.Thickness = 1.5
        s.Transparency = 0.5
        s.Parent = btn

        -- SOM DE CLIQUE
        local clickSound = Instance.new("Sound")
        clickSound.Name = "ClothingButtonSound"
        clickSound.SoundId = "rbxassetid://87102506273005"
        clickSound.Volume = 1
        clickSound.Parent = btn

        btn.MouseButton1Click:Connect(function()
            clickSound:Play()
        end)

        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), {
                BackgroundTransparency = 0
            }):Play()

            TweenService:Create(s, TweenInfo.new(0.15), {
                Transparency = 0
            }):Play()
        end)

        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), {
                BackgroundTransparency = 0.15
            }):Play()

            TweenService:Create(s, TweenInfo.new(0.15), {
                Transparency = 0.5
            }):Play()
        end)

        return btn
    end

    local greenBtn = makeCircleButton("🟢", Color3.fromRGB(40, 170, 90), 1)
    local redBtn = makeCircleButton("🔴", Color3.fromRGB(200, 55, 60), 2)

    local SMOKE_DURATION = 2
    local smokeTokens = {}

    local function playSmoke(targetChar)
        pcall(function()
            local char = targetChar or LocalPlayer.Character
            if not char then return end

            local hrp = char:FindFirstChild("UpperTorso")
                or char:FindFirstChild("Torso")
                or char:FindFirstChild("HumanoidRootPart")

            if not hrp then return end

            smokeTokens[char] = (smokeTokens[char] or 0) + 1
            local myToken = smokeTokens[char]

            local oldFolder = hrp:FindFirstChild("ClothingSmokeFX")
            if oldFolder then oldFolder:Destroy() end

            local oldAttach = hrp:FindFirstChild("SmokeAttach")
            if oldAttach then oldAttach:Destroy() end

            local folder = Instance.new("Folder")
            folder.Name = "ClothingSmokeFX"
            folder.Parent = hrp

            local attach = Instance.new("Attachment")
            attach.Name = "SmokeAttach"
            attach.Parent = hrp

            local pe = Instance.new("ParticleEmitter")
            pe.Name = "ClothingSmoke"
            pe.Texture = "rbxassetid://244221440"
            pe.Rate = 10
            pe.Lifetime = NumberRange.new(0.5, 1)
            pe.Speed = NumberRange.new(2, 4)
            pe.SpreadAngle = Vector2.new(180, 180)
            pe.Rotation = NumberRange.new(0, 360)
            pe.RotSpeed = NumberRange.new(-30, 30)
            pe.Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 2),
                NumberSequenceKeypoint.new(0.4, 3),
                NumberSequenceKeypoint.new(1, 3)
            })
            pe.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.2, 0.3),
                NumberSequenceKeypoint.new(0.8, 0.3),
                NumberSequenceKeypoint.new(1, 1)
            })
            pe.Color = ColorSequence.new(Color3.fromRGB(230, 230, 230))
            pe.LightEmission = 0.3
            pe.Acceleration = Vector3.new(0, 1, 0)
            pe.Drag = 2
            pe.Parent = attach
            pe:Emit(15)

            task.delay(SMOKE_DURATION - 1, function()
                if smokeTokens[char] ~= myToken then return end
                if pe and pe.Parent then
                    pe.Enabled = false
                end
            end)

            task.delay(SMOKE_DURATION, function()
                if smokeTokens[char] ~= myToken then return end

                if folder and folder.Parent then
                    folder:Destroy()
                end

                if attach and attach.Parent then
                    attach:Destroy()
                end

                if smokeTokens[char] == myToken then
                    smokeTokens[char] = nil
                end
            end)
        end)
    end

    local function applyToSelf(value)
        _G.MeshsClothesState = value
        playSmoke(LocalPlayer.Character)

        local hasActive =
            (WomanEnabled and _G.SetClothes) or
            (MaleEnabled and _G.SetMaleClothes) or
            (FemboyEnabled and _G.SetFemboyClothes) or
            (TransEnabled and _G.SetTransClothes) or
            (FutanariEnabled and _G.SetClothes)

        if hasActive then
            if WomanEnabled and _G.SetClothes then
                _G.SetClothes(value)
            end

            if MaleEnabled and _G.SetMaleClothes then
                _G.SetMaleClothes(value)
            end

            if FemboyEnabled and _G.SetFemboyClothes then
                _G.SetFemboyClothes(value)
            end

            if TransEnabled and _G.SetTransClothes then
                _G.SetTransClothes(value)
            end

            if FutanariEnabled and _G.SetClothes then
                _G.SetClothes(value)
            end

            if _G.SetCruelClothes then
                _G.SetCruelClothes(value)
            end

            applyAllCurrentScalesToSelf()
        else
            if WomanEnabled then
                pcall(loadMeshsScript, LocalPlayer)
            elseif MaleEnabled then
                pcall(loadMaleScript, LocalPlayer)
                pcall(loadCruelScript, LocalPlayer)
            elseif FemboyEnabled then
                pcall(loadFemboyScript, LocalPlayer)
                pcall(loadCruelScript, LocalPlayer)
            elseif TransEnabled then
                pcall(loadTransScript, LocalPlayer)
                pcall(loadCruelScript, LocalPlayer)
            elseif FutanariEnabled then
                pcall(loadMeshsScript, LocalPlayer)
                pcall(loadCruelScript, LocalPlayer)
            end

            applyAllCurrentScalesToSelf()
        end
    end

    local function applyToOthers(value)
        if not (
            OtherWomanEnabled or
            OtherMaleEnabled or
            OtherFemboyEnabled or
            OtherTransEnabled or
            OtherFutanariEnabled
        ) then
            return
        end

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                playSmoke(plr.Character)
            end
        end

        applyMeshesToAllOthers()
    end

    greenBtn.MouseButton1Click:Connect(function()
        applyToSelf(true)
        applyToOthers(true)
    end)

    redBtn.MouseButton1Click:Connect(function()
        applyToSelf(false)
        applyToOthers(false)
    end)

    local conn1, conn2

    conn1 = player.CharacterRemoving:Connect(function()
        local char = player.Character

        if char then
            local hrp = char:FindFirstChild("UpperTorso")
                or char:FindFirstChild("Torso")
                or char:FindFirstChild("HumanoidRootPart")

            if hrp then
                local f = hrp:FindFirstChild("ClothingSmokeFX")
                if f then f:Destroy() end

                local a = hrp:FindFirstChild("SmokeAttach")
                if a then a:Destroy() end
            end
        end

        smokeTokens = {}

        if gui then gui:Destroy() end
        if conn1 then conn1:Disconnect() end
        if conn2 then conn2:Disconnect() end
    end)

    conn2 = player.CharacterAdded:Connect(function()
        smokeTokens = {}

        if gui then gui:Destroy() end
        if conn1 then conn1:Disconnect() end
        if conn2 then conn2:Disconnect() end
    end)
end)


CharacterTab.AddButton("R15 to R6", function()
    local ok, src = pcall(function() return game:HttpGet("https://pastebin.com/raw/8ip9b7HS") end)
    if not ok or type(src) ~= "string" or #src < 100 then return end
    local fn = loadstring(src); if not fn then return end
    pcall(fn)
end)

CharacterTab.AddSection("Body Scales")

local function pctToScale(v, maxPct)
    maxPct = maxPct or 150
    local pct = math.clamp(tonumber(v) or 100, 50, maxPct)
    return pct / 100
end

local DebounceTimers = {}
local function debounce(key, delay, fn)
    if DebounceTimers[key] then task.cancel(DebounceTimers[key]) end
    DebounceTimers[key] = task.delay(delay or 0.15, function()
        DebounceTimers[key] = nil
        fn()
    end)
end

CharacterTab.AddSlider("Breasts Scale", 50, 200, 100, function(value)
    local scale = pctToScale(value, 200)
    _G.MeshsBreastsScale = scale
    debounce("breasts", 0.15, function()
        if WomanEnabled and _G.SetBreastsScale then _G.SetBreastsScale(scale) end
        if TransEnabled and _G.SetTransBreastsScale then _G.SetTransBreastsScale(scale) end
        if FutanariEnabled and _G.SetBreastsScale then _G.SetBreastsScale(scale) end
        broadcastToSetters("setBreastsScale", scale)
    end)
end)

CharacterTab.AddSlider("Butts Scale", 50, 200, 100, function(value)
    local scale = pctToScale(value, 200)
    _G.MeshsButtsScale = scale
    debounce("butts", 0.15, function()
        if WomanEnabled and _G.SetButtsScale then _G.SetButtsScale(scale) end
        if FemboyEnabled and _G.SetFemboyButtsScale then _G.SetFemboyButtsScale(scale) end
        if TransEnabled and _G.SetTransButtsScale then _G.SetTransButtsScale(scale) end
        if FutanariEnabled and _G.SetButtsScale then _G.SetButtsScale(scale) end
        broadcastToSetters("setButtsScale", scale)
    end)
end)

CharacterTab.AddSlider("Legs Scale", 50, 200, 100, function(value)
    local scale = pctToScale(value, 200)
    _G.MeshsLegsScale = scale
    debounce("legs", 0.15, function()
        if WomanEnabled and _G.SetLegsScale then _G.SetLegsScale(scale) end
        if MaleEnabled and _G.SetMaleLegsScale then _G.SetMaleLegsScale(scale) end
        if FemboyEnabled and _G.SetFemboyLegsScale then _G.SetFemboyLegsScale(scale) end
        if TransEnabled and _G.SetTransLegsScale then _G.SetTransLegsScale(scale) end
        if FutanariEnabled and _G.SetLegsScale then _G.SetLegsScale(scale) end
        broadcastToSetters("setLegsScale", scale)
    end)
end)

CharacterTab.AddSlider("Cock Scale", 50, 200, 100, function(value)
    local scale = pctToScale(value, 200)
    _G.MeshsCruelScale = scale
    debounce("cruel", 0.15, function()
        if _G.SetCruelScale then _G.SetCruelScale(scale) end
        broadcastToSetters("setCruelScale", scale)
    end)
end)

CharacterTab.AddParagraph("Colors", "Sensible parts Colors")

CharacterTab.AddInput("(RGB)", "255, 167, 169", function(Value)
    local r, g, b = Value:match("(%d+),%s*(%d+),%s*(%d+)")
    if r and g and b then
        r, g, b = tonumber(r), tonumber(g), tonumber(b)
        if r <= 255 and g <= 255 and b <= 255 then
            local newColor = Color3.fromRGB(r, g, b)
            _G.MeshsNippleColor = newColor
            if WomanEnabled and _G.SetNippleColor then _G.SetNippleColor(newColor) end
            if FutanariEnabled and _G.SetNippleColor then _G.SetNippleColor(newColor) end
            if _G.SetCruelNippleColor then _G.SetCruelNippleColor(newColor) end
            if TransEnabled and _G.SetTransNippleColor then _G.SetTransNippleColor(newColor) end
            broadcastToSetters("setNippleColor", newColor)
            broadcastToSetters("setCruelNippleColor", newColor)
        end
    end
end)

-- ============================================
-- ANIMATIONS
-- ============================================
AnimationTab.AddButton("Neko animation", function()
    local ok, src = pcall(function() return game:HttpGet("https://pastebin.com/raw/1j1dRkp7") end)
    if not ok or type(src) ~= "string" or #src < 100 then return end
    local fn = loadstring(src); if not fn then return end
    pcall(fn)
end)

AnimationTab.AddButton("Tool animation", function()
    local ok, src = pcall(function() return game:HttpGet("https://pastebin.com/raw/FPjidmqx") end)
    if not ok or type(src) ~= "string" or #src < 100 then return end
    local fn = loadstring(src); if not fn then return end
    pcall(fn)
end)

AnimationTab.AddButton("Better R6 animation", function()
    local ok, src = pcall(function() return game:HttpGet("https://pastebin.com/raw/yfKs2d92") end)
    if not ok or type(src) ~= "string" or #src < 100 then return end
    local fn = loadstring(src); if not fn then return end
    pcall(fn)
end)

AnimationTab.AddSection("Tools")

AnimationTab.AddButton("Dances", function()
    local Players = game:GetService("Players")
    local Player = Players.LocalPlayer
    local Backpack = Player:WaitForChild("Backpack")

    --// Carrega o Animator6D corrigido //--
    if not getgenv().Animator6D or not getgenv().Animator6DStop then
        getgenv().Animator6DLoadedPro = nil
        loadstring(game:HttpGet("https://pastebin.com/raw/kHWDrifT"))()
    end

    --// Guarda a track nativa ativa globalmente (para parar ao trocar) //--
    if getgenv().CurrentNativeTrack then
        pcall(function()
            getgenv().CurrentNativeTrack:Stop(0)
            getgenv().CurrentNativeTrack:Destroy()
        end)
        getgenv().CurrentNativeTrack = nil
    end

    --// Função para parar qualquer dança nativa ativa //--
    local function StopNativeDance()
        local t = getgenv().CurrentNativeTrack
        if t then
            pcall(function()
                t:Stop(0.2)
                t:Destroy()
            end)
            getgenv().CurrentNativeTrack = nil
        end
    end

    --// Função para criar tool via Animator6D //--
    local function CreateDanceTool(toolName, animObj, animSpeed)
        local tool = Instance.new("Tool")
        tool.Name = toolName
        tool.RequiresHandle = false
        tool.CanBeDropped = false
        tool.Parent = Backpack

        tool.Equipped:Connect(function()
            local char = Player.Character
            if not (char and char:FindFirstChildOfClass("Humanoid")) then return end

            -- Para qualquer track nativa ativa antes de tocar Animator6D
            StopNativeDance()

            getgenv().jumping = nil
            getgenv().moving = nil

            getgenv().Animator6D(animObj, animSpeed or 1, true)
        end)

        tool.Unequipped:Connect(function()
            if getgenv().Animator6DStop then
                pcall(getgenv().Animator6DStop)
            end
        end)
    end

    --// Função para criar tool via Animator nativo //--
    local function CreateNativeDanceTool(toolName, animationId)
        local tool = Instance.new("Tool")
        tool.Name = toolName
        tool.RequiresHandle = false
        tool.CanBeDropped = false
        tool.Parent = Backpack

        local track

        local function stopDance()
            if track then
                pcall(function()
                    track:Stop(0.2)
                    track:Destroy()
                end)
                track = nil
            end
            if getgenv().CurrentNativeTrack == track then
                getgenv().CurrentNativeTrack = nil
            end
        end

        tool.Equipped:Connect(function()
            stopDance()

            local char = Player.Character
            if not char then return end
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            if not humanoid then return end

            -- 1. Para qualquer dança do Animator6D e restaura o Animate padrão
            if getgenv().Animator6DStop then
                pcall(getgenv().Animator6DStop)
            end

            -- 2. Garante que o Animator existe
            local animator = humanoid:FindFirstChildOfClass("Animator")
            if not animator then
                animator = Instance.new("Animator")
                animator.Parent = humanoid
            end

            -- 3. Reativa o script Animate (o Animator6D desativa ele)
            local animate = char:FindFirstChild("Animate")
            if animate then animate.Disabled = false end

            -- 4. Para tracks residuais que possam estar travando o Animator
            for _, t in ipairs(humanoid:GetPlayingAnimationTracks()) do
                pcall(function() t:Stop(0) end)
            end

            -- 5. Pequeno delay para o Animator "acordar"
            task.wait()

            -- 6. Carrega e toca a animação nativa
            local animation = Instance.new("Animation")
            animation.AnimationId = animationId

            local success, result = pcall(function()
                return animator:LoadAnimation(animation)
            end)
            animation:Destroy()

            if not success or not result then return end

            track = result
            track.Looped = true
            track.Priority = Enum.AnimationPriority.Action
            track:Play(0.1, 1, 1)
            getgenv().CurrentNativeTrack = track
        end)

        tool.Unequipped:Connect(stopDance)
        tool.Destroying:Connect(stopDance)
    end

    --// Remove tools antigas para evitar duplicar //--
    local toolNames = {
        "Smug", "Fresh", "Take The L", "Left Right", "Boogie",
        "Rakuten Lemonade", "Egypt", "Arona Dance", "Kazotsky Kick",
        "Premissas", "Rat Dance", "C14", "Caramelldansen", "Spooky Month",
        "Lemon Melon Cookie", "Fright Funk", "Liar Dance", "Internet Yamero",
        "Mannrobics", "Robot", "It's a Secret", "Monoko", "Moon Gazer",
        "Static", "Hop", "Dia Delicia"
    }
    for _, name in ipairs(toolNames) do
        local old = Backpack:FindFirstChild(name)
        if old then old:Destroy() end
    end

    --// Carrega pacotes //--
    local megaPack1 = game:GetObjects("rbxassetid://5337215274")[1].AnimSaves
    local megaPack2 = game:GetObjects("rbxassetid://75515993534839")[1].AnimSaves
    local anims8903 = game:GetObjects("rbxassetid://8903870018")[1].AnimSaves
    local pack69299 = game:GetObjects("rbxassetid://6929983041")[1].AnimSaves
    local pack11512 = game:GetObjects("rbxassetid://11512762330")[1].AnimSaves
    local pack16621 = game:GetObjects("rbxassetid://16621824519")[1].AnimSaves
    local pack93309 = game:GetObjects("rbxassetid://93309532260574")[1].Emotes.AnimSaves
    local pack93824 = game:GetObjects("rbxassetid://9382474754")[1].AnimSaves
    local pack17767 = game:GetObjects("rbxassetid://17767173972")[1].AnimSaves

    --// Cria todas as tools //--
    CreateDanceTool("Smug", 6512463532, 1)
    CreateDanceTool("Fresh", pack93309:FindFirstChild("Fresh"), 1)
    CreateDanceTool("Take The L", anims8903:FindFirstChild("Take The L"), 1)
    CreateDanceTool("Left Right", megaPack2:WaitForChild("Two"), 1)
    CreateDanceTool("Boogie", pack16621:FindFirstChild("Boogie Down"), 1.1)
    CreateDanceTool("Rakuten Lemonade", megaPack2:WaitForChild("rakuten"), 1)
    CreateDanceTool("Egypt", megaPack2:WaitForChild("Egypt R6"), 1)
    CreateDanceTool("Arona Dance", megaPack2:WaitForChild("The One Arona Dance"), 1)
    CreateDanceTool("Kazotsky Kick", anims8903:FindFirstChild("Kazotsky Kick"), 1)
    CreateDanceTool("Premissas", megaPack2:WaitForChild("Blue Shirt"), 1)
    CreateDanceTool("Rat Dance", 117971041844492, 1)
    CreateDanceTool("C14", megaPack2:WaitForChild("ClassC14"), 1)
    CreateDanceTool("Caramelldansen", pack69299:FindFirstChild("Imported Animation Clip"), 1)
    CreateDanceTool("Spooky Month", pack11512:FindFirstChild("Pump Idle"), 1)
    CreateDanceTool("Lemon Melon Cookie", megaPack2:WaitForChild("Lemon Melon Cookie"), 1)
    CreateDanceTool("Fright Funk", megaPack1:FindFirstChild("Power Dance"), 1.2)
    CreateDanceTool("Liar Dance", megaPack2:WaitForChild("LIARDANCER4"), 1)
    CreateDanceTool("Internet Yamero", megaPack2:WaitForChild("internet yamero"), 1)
    CreateDanceTool("Mannrobics", 3678753938, 1)
    CreateDanceTool("Robot", pack93824:FindFirstChild("Reanimated"), 1)
    CreateDanceTool("It's a Secret", pack17767:FindFirstChild("StockDance One"), 1)
    CreateDanceTool("Monoko", megaPack2:WaitForChild("monoko working"), 1)
    CreateDanceTool("Moon Gazer", 80947480089411, 1)
    CreateDanceTool("Static", megaPack2:WaitForChild("Imported Animation Clip"), 1)
    CreateDanceTool("Hop", megaPack2:WaitForChild("number"), 1)
    CreateNativeDanceTool("Dia Delicia", "rbxassetid://115314801778772")
end)

AnimationTab.AddButton("Bang/Banged", function()
    local ok, src = pcall(function() return game:HttpGet("https://pastebin.com/raw/LuCrQPZp") end)
    if not ok or type(src) ~= "string" or #src < 100 then return end
    local fn = loadstring(src); if not fn then return end
    pcall(fn)
end)

AnimationTab.AddButton("Suck/Sucked", function()
    local ok, src = pcall(function() return game:HttpGet("https://pastebin.com/raw/QBUjCXxj") end)
    if not ok or type(src) ~= "string" or #src < 100 then return end
    local fn = loadstring(src); if not fn then return end
    pcall(fn)
end)

AnimationTab.AddButton("Jerk", function()
    local old = LocalPlayer:FindFirstChild("Jerk Off")
        or (LocalPlayer.Backpack and LocalPlayer.Backpack:FindFirstChild("Jerk Off"))
    if old then old:Destroy() end

    ----------------------------------------------------------------
    -- GUI de velocidade
    ----------------------------------------------------------------
    local parent = (typeof(gethui) == "function" and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

    local oldGui = parent:FindFirstChild("JerkGUI")
    if oldGui then oldGui:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "JerkGUI"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.Parent = parent

    local RED      = Color3.fromRGB(230, 50, 50)
    local RED_DARK = Color3.fromRGB(90, 25, 25)
    local BLACK    = Color3.fromRGB(20, 15, 15)

    local panel = Instance.new("Frame")
    panel.Size = UDim2.fromOffset(64, 200)
    panel.Position = UDim2.new(0, 16, 0.5, -100)
    panel.BackgroundColor3 = BLACK
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.Parent = gui
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
    local stroke = Instance.new("UIStroke", panel)
    stroke.Color = RED
    stroke.Thickness = 1.5

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Parent = panel

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 22)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = 11
    label.TextColor3 = RED
    label.Text = "VEL: 1.0x"
    label.Parent = panel

    local function mkBtn(txt, bg, fg)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(40, 34)
        b.BackgroundColor3 = bg
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = 18
        b.TextColor3 = fg
        b.Text = txt
        b.Parent = panel
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        return b
    end

    local minus = mkBtn("-", RED_DARK, RED)
    local plus  = mkBtn("+", RED, BLACK)

    ----------------------------------------------------------------
    -- Tool
    ----------------------------------------------------------------
    local tool = Instance.new("Tool")
    tool.Name = "Jerk Off"
    tool.ToolTip = "straight up \"jorking it\""
    tool.RequiresHandle = false
    tool.CanBeDropped = false
    tool.Parent = LocalPlayer.Backpack

    local ANIM_R6, ANIM_R15 = "rbxassetid://72042024", "rbxassetid://698251653"
    local CUT_R6, CUT_R15   = 0.65, 0.7
    local SPD_R6, SPD_R15   = 0.65, 0.7

    local jorkin, track, speed = false, nil, 1.0

    local function isR15()
        local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        return h and h.RigType == Enum.HumanoidRigType.R15
    end
    local function baseSpd() return isR15() and SPD_R15 or SPD_R6 end
    local function upd() label.Text = string.format("VEL: %.1fx", speed) end

    local function adj(d)
        speed = math.clamp(speed + d, 0.1, 20)
        if track then pcall(function() track:AdjustSpeed(baseSpd() * speed) end) end
        upd()
    end
    plus.MouseButton1Click:Connect(function() adj(0.1) end)
    minus.MouseButton1Click:Connect(function() adj(-0.1) end)

    local function stop()
        jorkin = false
        if track then pcall(function() track:Stop() end); track = nil end
        panel.Visible = false
    end

    tool.Equipped:Connect(function() jorkin = true; upd(); panel.Visible = true end)
    tool.Unequipped:Connect(stop)

    LocalPlayer.CharacterAdded:Connect(function(c)
        task.wait(1)
        if not tool.Parent and c then tool.Parent = c end
    end)

    task.spawn(function()
        while task.wait() do
            if not jorkin then continue end
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if not hum then continue end
            local r = isR15()
            if not track then
                local a = Instance.new("Animation")
                a.AnimationId = r and ANIM_R15 or ANIM_R6
                local ok, t = pcall(function() return hum:LoadAnimation(a) end)
                if not ok or not t then continue end
                track = t
            end
            track:Play()
            track:AdjustSpeed(baseSpd() * speed)
            track.TimePosition = 0.6
            task.wait(0.1)
            local cut = r and CUT_R15 or CUT_R6
            while track and track.TimePosition < cut do task.wait(0.1) end
            if track then track:Stop(); track = nil end
        end
    end)
end)
--==============================================================
--  Tool Selector — Executa SOMENTE ao clicar no botão da sua UI
--==============================================================

-- Esta é a função que contém o script inteiro da Backpack
local function iniciarBackpackScript()
    local Players          = game:GetService("Players")
    local TweenService     = game:GetService("TweenService")

    local LocalPlayer = Players.LocalPlayer
    local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

    local RED      = Color3.fromRGB(230, 50, 50)
    local RED_DARK = Color3.fromRGB(90, 25, 25)
    local BLACK_BG = Color3.fromRGB(20, 15, 15)

    local parent = (typeof(gethui) == "function" and gethui()) or PlayerGui

    local gui = Instance.new("ScreenGui")
    gui.Name = "ToolSelectorGUI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 998
    gui.Parent = parent

    -- O botão 🎒 original
    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Size = UDim2.fromOffset(50, 50)
    toggleBtn.Position = UDim2.new(0, 80, 0, 10) 
    toggleBtn.BackgroundColor3 = RED
    toggleBtn.BorderSizePixel = 0
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 24
    toggleBtn.TextColor3 = Color3.fromRGB(20, 15, 15)
    toggleBtn.Text = "🎒"
    toggleBtn.Parent = gui
    Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 10)

    -- Painel de Tools
    local panel = Instance.new("Frame")
    panel.Size = UDim2.fromOffset(200, 300)
    panel.Position = UDim2.new(0, 140, 0, 10) 
    panel.BackgroundColor3 = BLACK_BG
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.Parent = gui
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 34)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextColor3 = RED
    title.Text = "TOOLS"
    title.Parent = panel

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -12, 1, -40)
    scroll.Position = UDim2.fromOffset(6, 36)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = RED
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = panel

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 6)
    listLayout.Parent = scroll

    local buttons = {}

    local function refreshSelection()
        for tool, data in pairs(buttons) do
            if data.button and data.button.Parent then
                local char = LocalPlayer.Character
                local equipped = char and tool.Parent == char
                data.button.BackgroundColor3 = equipped and RED or RED_DARK
                data.button.TextColor3 = equipped and Color3.fromRGB(20, 15, 15) or RED
            end
        end
    end

    local function removeButton(tool)
        local data = buttons[tool]
        if not data then return end
        if data.conn then data.conn:Disconnect() end
        if data.button then data.button:Destroy() end
        buttons[tool] = nil
    end

    local function addButton(tool)
        if buttons[tool] then return end

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -4, 0, 36)
        btn.BackgroundColor3 = RED_DARK
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.TextColor3 = RED
        btn.TextTruncate = Enum.TextTruncate.AtEnd
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Text = "  " .. tool.Name
        btn.Parent = scroll
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

        local data = { button = btn, conn = nil }
        buttons[tool] = data

        data.conn = btn.MouseButton1Click:Connect(function()
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not hum then return end

            if tool.Parent == char then
                hum:UnequipTools()
            else
                hum:UnequipTools()
                task.wait(0.1)
                local bp = LocalPlayer:FindFirstChild("Backpack") or char:FindFirstChild("Backpack")
                if bp and tool.Parent == bp then
                    hum:EquipTool(tool)
                elseif tool.Parent ~= char then
                    if bp then tool.Parent = bp end
                    task.wait(0.1)
                    hum:EquipTool(tool)
                end
            end
            task.wait(0.1)
            refreshSelection()
        end)

        tool.Changed:Connect(function(prop)
            if prop == "Name" and data.button then
                data.button.Text = "  " .. tool.Name
            end
        end)

        tool.AncestryChanged:Connect(function()
            if not tool:IsDescendantOf(game) then
                removeButton(tool)
            end
        end)
    end

    local function scanBackpack()
        local backpack = LocalPlayer:FindFirstChild("Backpack")
        if backpack then
            for _, child in ipairs(backpack:GetChildren()) do
                if child:IsA("Tool") then addButton(child) end
            end
        end
    end

    local function watchContainer(container)
        container.ChildAdded:Connect(function(child)
            if child:IsA("Tool") then
                task.wait(0.1)
                addButton(child)
            end
        end)

        container.ChildRemoved:Connect(function(child)
            if child:IsA("Tool") and buttons[child] then
                task.wait(0.1)
                if not child:IsDescendantOf(game) then
                    removeButton(child)
                end
            end
        end)
    end

    local function watchPlayer(plr)
        local bp = plr:FindFirstChild("Backpack")
        if bp then watchContainer(bp) end
        if plr.Character then watchContainer(plr.Character) end

        plr.ChildAdded:Connect(function(c)
            if c.Name == "Backpack" then watchContainer(c) end
        end)

        if plr.Character then
            plr.Character.ChildAdded:Connect(function(c)
                if c:IsA("Tool") then addButton(c) end
            end)
        end
    end

    watchPlayer(LocalPlayer)

    LocalPlayer.CharacterAdded:Connect(function(char)
        task.wait(1)
        scanBackpack()
        watchContainer(char)
        char.ChildAdded:Connect(function(c)
            if c:IsA("Tool") then addButton(c) end
        end)
    end)

    scanBackpack()

    -- Lógica de abrir/fechar o painel
    local panelOpen = false
    local function togglePanel()
        panelOpen = not panelOpen
        panel.Visible = panelOpen
        if panelOpen then
            refreshSelection()
        end
    end

    -- O botão 🎒 também ativa a função
    toggleBtn.MouseButton1Click:Connect(togglePanel)
end

--==============================================================
-- SUA UI CHAMA O SCRIPT AQUI
--==============================================================
AnimationTab.AddButton("Custom Backpack", function()
    iniciarBackpackScript()
end)

--==================================================
-- CHAR SYSTEM OTIMIZADO
-- SOMENTE BOTÕES
-- CharTab já deve existir
--==================================================

local Players = game:GetService("Players")

local selff = Players.LocalPlayer

local IsA = game.IsA
local Destroy = game.Destroy
local GetChildren = game.GetChildren
local FindFirstChild = game.FindFirstChild

local ServerStorage = game:GetService("ServerStorage")

--==================================================
-- CACHE
--==================================================

local UserIdCache = {}
local DescriptionCache = {}
local ActiveTasks = {}

--==================================================
-- OBTER USER ID
--==================================================

local function GetUserIdFromName(name)
local player = Players:FindFirstChild(name)

if player then  
    return player.UserId  
end  

local key = string.lower(name)  

if UserIdCache[key] then  
    return UserIdCache[key]  
end  

local success, id = pcall(function()  
    return Players:GetUserIdFromNameAsync(name)  
end)  

if success and id then  
    UserIdCache[key] = id  
    return id  
end  

return nil

end

--==================================================
-- OBTER DESCRIÇÃO
--==================================================

local function GetDescription(UserId)
if DescriptionCache[UserId] then
return DescriptionCache[UserId]
end

local success, Desc = pcall(function()  
    return Players:GetHumanoidDescriptionFromUserIdAsync(UserId)  
end)  

if success and Desc then  
    DescriptionCache[UserId] = Desc  
    return Desc  
end  

return nil

end

--==================================================
-- APLICAR APARÊNCIA
--==================================================

local function ApplyCharacter(UserId, targetPlayer)
targetPlayer = targetPlayer or selff

if ActiveTasks[targetPlayer] then  
    return  
end  

ActiveTasks[targetPlayer] = true  

task.spawn(function()  
    pcall(function()  
        local Desc = GetDescription(UserId)  
        if not Desc then return end  

        local character = targetPlayer.Character  
        if not character then return end  

        local humanoid = FindFirstChild(character, "Humanoid")  
        if not humanoid then return end  

        local created, Data = pcall(function()  
            return Players:CreateHumanoidModelFromDescriptionAsync(  
                Desc,  
                humanoid.RigType,  
                Enum.AssetTypeVerification.ClientOnly  
            )  
        end)  

        if not created or not Data then  
            return  
        end  

        local NewItems = {}  

        for _, v in ipairs(GetChildren(Data)) do  
            if IsA(v, "Shirt")  
                or IsA(v, "Pants")  
                or IsA(v, "BodyColors")  
                or IsA(v, "Accessory")  
                or IsA(v, "CharacterMesh") then  

                local cloneSuccess, Clone = pcall(function()  
                    return v:Clone()  
                end)  

                if cloneSuccess and Clone then  
                    if IsA(Clone, "Accessory") then  
                        local weld = FindFirstChild(Clone, "AccessoryWeld", true)  

                        if weld and weld.Part1 then  
                            local part = FindFirstChild(character, weld.Part1.Name)  

                            if part then  
                                weld.Part1 = part  
                            end  
                        end  
                    end  

                    table.insert(NewItems, Clone)  
                end  
            end  
        end  

        if targetPlayer.Character ~= character then  
            for _, item in ipairs(NewItems) do  
                Destroy(item)  
            end  

            Destroy(Data)  
            return  
        end  

        -- Remove aparência antiga  
        for _, v in ipairs(GetChildren(character)) do  
            if IsA(v, "Shirt")  
                or IsA(v, "Pants")  
                or IsA(v, "BodyColors")  
                or IsA(v, "Accessory")  
                or IsA(v, "CharacterMesh")  
                or IsA(v, "CharacterAppearance") then  

                Destroy(v)  
            end  
        end  

        -- Aplica nova aparência  
        for _, item in ipairs(NewItems) do  
            item.Parent = character  
        end  

        Destroy(Data)  
    end)  

    ActiveTasks[targetPlayer] = nil  
end)

end

--==================================================
-- INPUTS
--==================================================
CharacterTab.AddSection("Char")

local AvatarNameInput = CharacterTab.AddInput(
"Char Player",
"Username do avatar..."
)

local PlayerNameInput = CharacterTab.AddInput(
"Other name",
"Username de quem receberá o char..."
)

--==================================================
-- BOTÃO: CHAR EM MIM
--==================================================

CharacterTab.AddButton("Char Me", function()
local name = AvatarNameInput.Text

if not name or name == "" then return end  

task.spawn(function()  
    local UserId = GetUserIdFromName(name)  

    if UserId then  
        ApplyCharacter(UserId, selff)  
    end  
end)

end)

--==================================================
-- BOTÃO: CHAR EM OUTRO JOGADOR
--==================================================

CharacterTab.AddButton("Char Other", function()
local avatarName = AvatarNameInput.Text
local playerName = PlayerNameInput.Text

if not avatarName or avatarName == "" then return end  
if not playerName or playerName == "" then return end  

local targetPlayer  

for _, player in ipairs(Players:GetPlayers()) do  
    if string.lower(player.Name) == string.lower(playerName)  
        or string.lower(player.DisplayName) == string.lower(playerName) then  

        targetPlayer = player  
        break  
    end  
end  

if not targetPlayer then return end  

task.spawn(function()  
    local UserId = GetUserIdFromName(avatarName)  

    if UserId then  
        ApplyCharacter(UserId, targetPlayer)  
    end  
end)

end)


--==================================================
-- BOTÃO: CHAR ALL (MENOS VOCÊ)
--==================================================

CharacterTab.AddButton("Char all", function()
    local avatarName = AvatarNameInput.Text

    if not avatarName or avatarName == "" then return end

    task.spawn(function()
        local UserId = GetUserIdFromName(avatarName)

        if not UserId then return end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= selff then
                ApplyCharacter(UserId, player)
            end
        end
    end)
end)


-- ============================================================
-- SHADERS TAB + OC_ENGINE (inicialização sob demanda)
-- ============================================================
local ShadersTab = UI.CreateTab("Shaders Tab 🎨")

-- A interface aparece imediatamente. OC_engine só é criado no primeiro clique.
local __ocApplyPreset = nil
local function __ensureOCAndApply(name, ...)
    if not __ocApplyPreset then
        local ok, result = pcall(function()
            return (function()

-- Evita deixar superfícies antigas caso o hub seja executado novamente.
pcall(function()
    local cam = workspace.CurrentCamera
    if cam then
        local oldSurface = cam:FindFirstChild("ReflectionSurface")
        if oldSurface then oldSurface:Destroy() end
    end
    local guiRoot = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
    local oldGui = guiRoot:FindFirstChild("Reflection")
    if oldGui then oldGui:Destroy() end
end)

-- ============================================================
-- REFLECTION / REALISM + VISUAL PACK (merged)
-- ============================================================

local Instance_new       = Instance.new
local Vector3_new        = Vector3.new
local Color3_new         = Color3.new
local Vector2_new        = Vector2.new
local CFrame_new         = CFrame.new
local NumberSequence_new = NumberSequence.new
local NumberSequenceKeypoint_new = NumberSequenceKeypoint.new
local UDim2_fromScale    = UDim2.fromScale

-- Serviços seguros (cloneref para evitar detecção)
-- Compatibilidade: cloneref existe em alguns executores, mas não em todos.
local cloneServiceRef = (type(cloneref) == "function") and cloneref or function(service)
    return service
end
local Services = setmetatable({}, {
    __index = function(t, name)
        local svc = cloneServiceRef(game:GetService(name))
        t[name] = svc
        return svc
    end
})

local clock  = os.clock
local floor  = math.floor
local ceil   = math.ceil
local abs    = math.abs
local max    = math.max
local min    = math.min
local rand   = math.random
local rad    = math.rad
local deg    = math.deg
local tan    = math.tan
local atan   = math.atan
local exp    = math.exp
local clamp  = math.clamp
local huge   = math.huge

local AIR = Enum.Material.Air
local R6  = Enum.HumanoidRigType.R6

-- ============================================================
-- VISUAL CONFIG (do OC Engine)
-- ============================================================
local VisualConfig = {
    Bloom                  = true,
    ColorCorrection        = true,
    ColorGrading           = true,
    DepthOfField           = true,
    Vignette               = true,
    ChromaticAberration    = true,
    DynamicFog             = true,
    GlobalReflection       = true,
    RayAdapt               = true,
    Shadows                = true,

    Brightness             = 0.02,
    Exposure               = 0.2,
    Contrast               = 0.3,
    Saturation             = 0.05,

    BloomIntensity         = 0.20,
    BloomSize              = 25,
    BloomThreshold         = 0.8,

    DOFFocus               = 80,
    DOFRadius              = 50,
    DOFNear                = 0.1,
    DOFFar                 = 0.25,

    RayClosedExposure      = 0.48,
    RayOpenExposure        = -0.28,
    RayClosedDiffuse       = 1,
    RayOpenDiffuse         = 0.55,

    VignetteClosed         = 0.52,
    VignetteOpen           = 0.94,

    FogStart               = 80,
    FogEnd                 = 2000,

    TonemapperPreset       = "Default",
}

-- ============================================================
-- Estado global (reflexo)
-- ============================================================
local characterRefs   = {}
local frameCount      = 0
local slotCounter     = 0
local isVisible       = true
local mirrorCount     = 0
local blockerCount    = 0
local mirrors         = {}
local blockers        = {}
local partCandidates  = {}
local trackedPlayers  = {}

local WATCH_TYPES = {
    "BasePart", "Accessory", "Clothing", "ShirtGraphic",
    "BodyColors", "CharacterMesh", "SurfaceAppearance",
    "WrapLayer", "Humanoid"
}

local OCCLUSION_OFFSETS = {
    Vector3_new(0, 0, 0),
    Vector3_new(0.35, 0, 0),
    Vector3_new(-0.35, 0, 0),
    Vector3_new(0, 0.35, 0),
    Vector3_new(0, -0.35, 0),
    Vector3_new(0, 0, 0.35),
    Vector3_new(0, 0, -0.35)
}
local OCCLUSION_OFFSET_COUNT = #OCCLUSION_OFFSETS

local CULL_DISTANCE     = 150
local BLOCK_DISTANCE    = 60
local STEP2_DISTANCE    = 110
local ALPHA_RATE        = 12
local SLOW_INTERVAL     = 0.25
local DIRTY_DELAY       = 0.1
local FADE_TIME         = 0.1

local AIR_STATES = {
    [Enum.HumanoidStateType.Jumping]  = true,
    [Enum.HumanoidStateType.Freefall] = true
}

local OWN_PARTS = {
    LeftFoot       = true,
    RightFoot      = true,
    ["Left Leg"]   = true,
    ["Right Leg"]  = true,
    LeftLowerLeg   = true,
    RightLowerLeg  = true
}

local reflectionPart, surfaceGui, viewportFrame, viewportCamera
local lastViewportSize, lastFov, lastImageTransparency
local renderConnection

-- ============================================================
-- VISUAL: ILUMINAÇÃO GLOBAL
-- ============================================================
local Lighting = Services.Lighting
Lighting.Technology           = Enum.Technology.Future
Lighting.GlobalShadows        = VisualConfig.Shadows
Lighting.Brightness           = math.max(VisualConfig.Brightness, 0)
Lighting.ExposureCompensation = VisualConfig.Exposure
Lighting.FogStart             = VisualConfig.FogStart
Lighting.FogEnd               = VisualConfig.FogEnd

-- ============================================================
-- VISUAL: SKYBOX (RayBloxSky)
-- ============================================================
local sky = Lighting:FindFirstChild("RayBloxSky") or Instance_new("Sky")
sky.Name     = "RayBloxSky"
sky.SkyboxBk = "rbxassetid://91458024"
sky.SkyboxDn = "rbxassetid://91457980"
sky.SkyboxFt = "rbxassetid://91458024"
sky.SkyboxLf = "rbxassetid://91458024"
sky.SkyboxRt = "rbxassetid://91458024"
sky.SkyboxUp = "rbxassetid://91458002"
-- Exibe os corpos celestes reais do Roblox (disco solar e lua).
sky.CelestialBodiesShown = true
sky.SunAngularSize = 21
sky.MoonAngularSize = 11
sky.StarCount = 3000
sky.Parent   = Lighting

-- ============================================================
-- SOL VISÍVEL + LENS FLARE / BOKEH (PORTADO DO back.txt)
-- Elementos criados uma única vez e atualizados no loop ReflectionStep.
-- ============================================================
local sunFlareGui = Instance_new("ScreenGui")
sunFlareGui.Name = "RayBloxSunFlare"
sunFlareGui.IgnoreGuiInset = true
sunFlareGui.ResetOnSpawn = false
sunFlareGui.DisplayOrder = 20
sunFlareGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sunFlareGui.Parent = Services.Players.LocalPlayer:WaitForChild("PlayerGui")

local sunGlareOverlay = Instance_new("Frame")
sunGlareOverlay.Name = "SunGlareOverlay"
sunGlareOverlay.Size = UDim2.new(1, 0, 1, 0)
sunGlareOverlay.BackgroundColor3 = Color3.fromRGB(255, 228, 200)
sunGlareOverlay.BackgroundTransparency = 1
sunGlareOverlay.BorderSizePixel = 0
sunGlareOverlay.ZIndex = 1
sunGlareOverlay.Parent = sunFlareGui

local bokehData = {
    { scale = -0.35, size = 125, col = Color3.fromRGB(255, 215, 175), maxAlpha = 0.85 },
    { scale = 0.18,  size = 68,  col = Color3.fromRGB(255, 235, 195), maxAlpha = 0.82 },
    { scale = 0.52,  size = 100, col = Color3.fromRGB(245, 195, 165), maxAlpha = 0.85 },
    { scale = 0.82,  size = 50,  col = Color3.fromRGB(235, 240, 255), maxAlpha = 0.80 },
}
local bokehCircles = {}
for _, data in ipairs(bokehData) do
    local f = Instance_new("Frame")
    f.Name = "SunBokeh"
    f.Size = UDim2.new(0, data.size, 0, data.size)
    f.AnchorPoint = Vector2_new(0.5, 0.5)
    f.BackgroundColor3 = data.col
    f.BackgroundTransparency = 1
    f.BorderSizePixel = 0
    f.ZIndex = 2
    f.Parent = sunFlareGui
    local corner = Instance_new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = f
    local stroke = Instance_new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 245, 225)
    stroke.Thickness = 1.5
    stroke.Transparency = 1
    stroke.Parent = f
    table.insert(bokehCircles, { frame = f, stroke = stroke, data = data })
end

local smoothGlare = 0
local flareRayParams = RaycastParams.new()
flareRayParams.FilterType = Enum.RaycastFilterType.Exclude
flareRayParams.IgnoreWater = true

local function updateSunFlare(camera, dt)
    local camPos = camera.CFrame.Position
    local sunDir = Lighting:GetSunDirection()
    if sunDir.Y > -0.04 then
        local lookDot = math.clamp(camera.CFrame.LookVector:Dot(sunDir), 0, 1)
        local ignore = {}
        local character = Services.Players.LocalPlayer.Character
        if character then table.insert(ignore, character) end
        flareRayParams.FilterDescendantsInstances = ignore
        local sunHit = Services.Workspace:Raycast(camPos, sunDir * 700, flareRayParams)
        local sunVisible = (sunHit == nil) and 1 or 0
        local targetGlare = (lookDot ^ 3.0) * sunVisible
        smoothGlare = smoothGlare + (targetGlare - smoothGlare) * math.min(1, dt * 8)

        sunGlareOverlay.BackgroundTransparency = math.clamp(1 - smoothGlare * 0.10, 0.88, 1)
        local sunScreenPos, onScreen = camera:WorldToViewportPoint(camPos + sunDir * 1000)
        local vpCenter = camera.ViewportSize * 0.5
        local sun2D = Vector2_new(sunScreenPos.X, sunScreenPos.Y)
        local delta = vpCenter - sun2D
        for _, item in ipairs(bokehCircles) do
            if smoothGlare > 0.05 and onScreen and sunScreenPos.Z > 0 then
                local pos = vpCenter + delta * item.data.scale
                item.frame.Position = UDim2.new(0, pos.X, 0, pos.Y)
                local vis = math.clamp(smoothGlare, 0, 1)
                item.frame.BackgroundTransparency = 1 + (item.data.maxAlpha - 1) * vis
                item.stroke.Transparency = 1 + ((item.data.maxAlpha - 0.08) - 1) * vis
            else
                item.frame.BackgroundTransparency = 1
                item.stroke.Transparency = 1
            end
        end
    else
        smoothGlare = smoothGlare + (0 - smoothGlare) * math.min(1, dt * 6)
        sunGlareOverlay.BackgroundTransparency = 1
        for _, item in ipairs(bokehCircles) do
            item.frame.BackgroundTransparency = 1
            item.stroke.Transparency = 1
        end
    end
    return smoothGlare
end

-- ============================================================
-- VISUAL: BLOOM
-- ============================================================
local bloom = Lighting:FindFirstChild("RayBloxBloom") or Instance_new("BloomEffect")
bloom.Name      = "RayBloxBloom"
bloom.Intensity = VisualConfig.BloomIntensity
bloom.Size      = VisualConfig.BloomSize
bloom.Threshold = VisualConfig.BloomThreshold
bloom.Enabled   = VisualConfig.Bloom
bloom.Parent    = Lighting

-- ============================================================
-- VISUAL: SUN RAYS / GODRAYS
-- ============================================================
local sunRays = Lighting:FindFirstChild("RayBloxSunRays") or Instance_new("SunRaysEffect")
sunRays.Name = "RayBloxSunRays"
sunRays.Intensity = 0.16
sunRays.Spread = 0.45
sunRays.Enabled = true
sunRays.Parent = Lighting

-- ============================================================
-- VISUAL: COLOR CORRECTION
-- ============================================================
local color = Lighting:FindFirstChild("RayBloxColor") or Instance_new("ColorCorrectionEffect")
color.Name       = "RayBloxColor"
color.Contrast   = VisualConfig.Contrast
color.Brightness = VisualConfig.Brightness
color.Saturation = VisualConfig.Saturation
color.Enabled    = VisualConfig.ColorCorrection
color.Parent     = Lighting

-- ============================================================
-- VISUAL: COLOR GRADING
-- ============================================================
local colorGrading = Lighting:FindFirstChild("RayBloxColorGrading") or Instance_new("ColorGradingEffect")
colorGrading.Name             = "RayBloxColorGrading"
colorGrading.TonemapperPreset = Enum.TonemapperPreset.Default
colorGrading.Enabled          = VisualConfig.ColorGrading
colorGrading.Parent           = Lighting

-- ============================================================
-- VISUAL: DEPTH OF FIELD
-- ============================================================
local dof = Lighting:FindFirstChild("RayBloxDOF") or Instance_new("DepthOfFieldEffect")
dof.Name          = "RayBloxDOF"
dof.FocusDistance = VisualConfig.DOFFocus
dof.InFocusRadius = VisualConfig.DOFRadius
dof.NearIntensity = VisualConfig.DOFNear
dof.FarIntensity  = VisualConfig.DOFFar
dof.Enabled       = VisualConfig.DepthOfField
dof.Parent        = Lighting

-- ============================================================
-- VISUAL: VIGNETTE
-- ============================================================
local playerGui = Services.Players.LocalPlayer:WaitForChild("PlayerGui")

local vignetteGui = Instance_new("ScreenGui")
vignetteGui.Name           = "RayBloxVignetteGUI"
vignetteGui.IgnoreGuiInset = true
vignetteGui.ResetOnSpawn   = false
vignetteGui.Parent         = playerGui

local vignette = Instance_new("ImageLabel")
vignette.Name                   = "AdaptiveVignette"
vignette.Size                   = UDim2_fromScale(1, 1)
vignette.BackgroundTransparency = 1
vignette.Image                  = "rbxassetid://4576475446"
vignette.ImageTransparency      = 0.92
vignette.Visible                = VisualConfig.Vignette
vignette.Parent                 = vignetteGui

-- ============================================================
-- VISUAL: CHROMATIC ABERRATION
-- ============================================================
local caGui = Instance_new("ScreenGui")
caGui.Name           = "RayBloxCA"
caGui.IgnoreGuiInset = true
caGui.ResetOnSpawn   = false
caGui.Parent         = playerGui

local ca = Instance_new("ImageLabel")
ca.Name                   = "ChromaticAberration"
ca.Size                   = UDim2_fromScale(1, 1)
ca.BackgroundTransparency = 1
ca.Image                  = "rbxassetid://4576475446"
ca.ImageTransparency      = 0.92
ca.ImageColor3            = Color3.fromRGB(255, 180, 180)
ca.Visible                = VisualConfig.ChromaticAberration
ca.Parent                 = caGui

-- ============================================================
-- VISUAL: REFLEXO EM PARTES DO CENÁRIO
-- ============================================================
local function setupReflection(obj)
    if not VisualConfig.GlobalReflection then return end
    if obj:IsA("BasePart") then
        obj.Reflectance = 0.05
        if obj.Material == Enum.Material.Plastic then
            obj.Material = Enum.Material.SmoothPlastic
        end
    end
end

for _, obj in ipairs(Services.Workspace:GetDescendants()) do
    setupReflection(obj)
end
Services.Workspace.DescendantAdded:Connect(setupReflection)

-- ============================================================
-- VISUAL: FOG DINÂMICO
-- ============================================================
local function updateFog()
    local time = Lighting.ClockTime
    local fogColor

    if time >= 6 and time <= 18 then
        fogColor = Color3.fromRGB(170, 200, 255)
    elseif time > 18 and time <= 20 then
        fogColor = Color3.fromRGB(255, 170, 100)
    elseif time > 4 and time < 6 then
        fogColor = Color3.fromRGB(120, 200, 255)
    else
        fogColor = Color3.fromRGB(40, 40, 60)
    end

    Lighting.FogColor = Lighting.FogColor:Lerp(fogColor, 0.08)
    Lighting.FogStart = VisualConfig.FogStart
    Lighting.FogEnd   = VisualConfig.FogEnd
end

-- ============================================================
-- VISUAL: RAY ADAPT
-- ============================================================
local rayParams = RaycastParams.new()
rayParams.FilterType  = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

-- Oclusão real do cenário: impede que o espelho mostre jogadores atrás de paredes.
local worldOcclusionParams = RaycastParams.new()
worldOcclusionParams.FilterType = Enum.RaycastFilterType.Exclude
worldOcclusionParams.IgnoreWater = true
local function isBlockedByWorld(character, cameraPos, targetPos)
    local excluded = {}
    for _, plr in ipairs(Services.Players:GetPlayers()) do
        if plr.Character then table.insert(excluded, plr.Character) end
    end
    if reflectionPart then table.insert(excluded, reflectionPart) end
    worldOcclusionParams.FilterDescendantsInstances = excluded
    local direction = targetPos - cameraPos
    if direction.Magnitude <= 0.01 then return false end
    local hit = Services.Workspace:Raycast(cameraPos, direction, worldOcclusionParams)
    return hit ~= nil
end

local rayAdaptValue = Lighting.ExposureCompensation
local vignetteValue = vignette.ImageTransparency

local function getCameraRay()
    local camera = Services.Workspace.CurrentCamera
    if not camera then return nil end
    rayParams.FilterDescendantsInstances = { Services.Players.LocalPlayer.Character }
    return Services.Workspace:Raycast(camera.CFrame.Position, Vector3_new(0, 60, 0), rayParams)
end

local function updateRayAdapt(dt)
    if not VisualConfig.RayAdapt then return end

    local ray = getCameraRay()
    local targetExposure, targetDiffuse, targetVignette

    if ray then
        targetExposure = VisualConfig.RayClosedExposure
        targetDiffuse  = VisualConfig.RayClosedDiffuse
        targetVignette = VisualConfig.VignetteClosed
    else
        targetExposure = VisualConfig.RayOpenExposure
        targetDiffuse  = VisualConfig.RayOpenDiffuse
        targetVignette = VisualConfig.VignetteOpen
    end

    local alpha = 1 - exp(-dt * 4)
    rayAdaptValue = rayAdaptValue + (targetExposure - rayAdaptValue) * alpha
    Lighting.ExposureCompensation = rayAdaptValue
    Lighting.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
        + (targetDiffuse - Lighting.EnvironmentDiffuseScale) * alpha

    vignetteValue = vignetteValue + (targetVignette - vignetteValue) * (1 - exp(-dt * 3.5))
    vignette.ImageTransparency = clamp(vignetteValue, 0.45, 1)
end

-- ============================================================
-- VISUAL: CHROMATIC POR VELOCIDADE
-- ============================================================
local function updateChromatic(dt)
    if not VisualConfig.ChromaticAberration then return end

    local character = Services.Players.LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local speed = 0
    if root then
        speed = root.AssemblyLinearVelocity.Magnitude
    end

    local intensity = clamp(speed / 180, 0, 0.18)
    local targetTransparency = 1 - intensity
    ca.ImageTransparency = ca.ImageTransparency
        + (targetTransparency - ca.ImageTransparency) * (1 - exp(-dt * 6))
end

-- ============================================================
-- VISUAL: ILUMINAÇÃO AMBIENTE
-- ============================================================
local lightSources = {}

local function registerLight(obj)
    if obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
        lightSources[obj] = true
    end
end

for _, obj in ipairs(Services.Workspace:GetDescendants()) do
    registerLight(obj)
end
Services.Workspace.DescendantAdded:Connect(registerLight)
Services.Workspace.DescendantRemoving:Connect(function(obj)
    lightSources[obj] = nil
end)

local function getNearbyLight(position)
    for light in pairs(lightSources) do
        if not light.Parent or not light.Parent:IsA("BasePart") then
            lightSources[light] = nil
        elseif light.Enabled then
            if (light.Parent.Position - position).Magnitude <= 18 then
                return true
            end
        end
    end
    return false
end

local ambientTarget = 1

local function updateAmbient(dt)
    local character = Services.Players.LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local time = Lighting.ClockTime
    local day = time > 6 and time < 18
    local nearbyLight = getNearbyLight(root.Position)

    if day or nearbyLight then
        ambientTarget = 1
    else
        ambientTarget = 0.45
    end

    Lighting.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
        + (ambientTarget - Lighting.EnvironmentSpecularScale) * (1 - exp(-dt * 2))
end

-- ============================================================
-- REFLEXO: utilitários
-- ============================================================
function removeReference(key)
    local ref = characterRefs[key]
    if not ref then return end
    characterRefs[key] = nil
    for _, conn in ipairs(ref.connections) do
        conn:Disconnect()
    end
    if ref.clone then
        ref.clone:Destroy()
    end
end

function makeMirroredCFrame(originalCFrame)
    local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 =
        originalCFrame:GetComponents()
    return CFrame_new(
        x, -y, z,
        r00, -r01, -r02,
        -r10, r11, r12,
        -r20, r21, r22
    )
end

function makeMirroredCFrameAtFloor(originalCFrame, floorY)
    local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 =
        originalCFrame:GetComponents()
    return CFrame_new(
        x, (2 * floorY) - y, z,
        -r00, r01, r02,
        r10, -r11, -r12,
        -r20, r21, r22
    )
end

function pairTree(original, clone, out, pool, used, key, match)
    pool = {}
    for _, child in ipairs(clone:GetChildren()) do
        pool[child.Name] = pool[child.Name] or {}
        table.insert(pool[child.Name], child)
    end
    used = {}
    for _, child in ipairs(original:GetChildren()) do
        key = child.Name
        used[key] = (used[key] or 0) + 1
        match = pool[key] and pool[key][used[key]]
        if match and match.ClassName == child.ClassName then
            if child:IsA("BasePart") then
                table.insert(out, {
                    original = child,
                    clone    = match,
                    fade     = 0,
                    target   = 0,
                    raycastOn = false,
                    visible  = true
                })
            end
            pairTree(child, match, out)
        end
    end
end

function calculateRadius(ref, radius, dist)
    radius = 4
    for _, pair in ipairs(ref.pairs) do
        if pair.original.Parent then
            dist = (pair.original.Position - ref.hrp.Position).Magnitude + pair.radius
            if dist > radius then radius = dist end
        end
    end
    ref.maxRadius = radius + 2
end

function calculateHipHeight(ref, humanoid, height, leg)
    humanoid = ref.humanoid
    if not humanoid then return end
    height = humanoid.HipHeight + ref.hrp.Size.Y * 0.5
    if humanoid.RigType == R6 then
        leg = ref.character:FindFirstChild("Left Leg")
        if leg then height = height + leg.Size.Y end
    end
    ref.hipHeight = height
end

function findLowestPart(ref, lowest, y)
    lowest = huge
    for _, pair in ipairs(ref.pairs) do
        if pair.original.Parent then
            y = pair.original.Position.Y - pair.halfHeight
            if y < lowest then lowest = y end
        end
    end
    return lowest ~= huge and lowest or nil
end

function rebuildClone(ref, clone, pairs)
    if ref.clone then
        ref.clone:Destroy()
        ref.clone = nil
    end
    ref.pairs = {}
    ref.character.Archivable = true
    clone = ref.character:Clone()
    if not clone then return end

    pairs = {}
    pairTree(ref.character, clone, pairs)

    for _, descendant in ipairs(clone:GetDescendants()) do
        if descendant:IsA("LuaSourceContainer")
            or descendant:IsA("Sound")
            or descendant:IsA("BillboardGui")
            or descendant:IsA("ParticleEmitter")
            or descendant:IsA("Trail")
            or descendant:IsA("Beam")
            or descendant:IsA("Light")
            or descendant:IsA("Fire")
            or descendant:IsA("Smoke")
            or descendant:IsA("Sparkles")
            or descendant:IsA("ForceField")
            or descendant:IsA("Highlight") then
            descendant:Destroy()
        elseif descendant:IsA("Humanoid") then
            descendant.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            descendant.HealthDisplayType    = Enum.HumanoidHealthDisplayType.AlwaysOff
        end
    end

    for _, pair in ipairs(pairs) do
        pair.clone.Anchored   = true
        pair.clone.CanCollide = false
        pair.clone.CastShadow = false
        pair.clone.Material   = Enum.Material.SmoothPlastic

        pair.size       = pair.original.Size
        pair.halfWidth  = pair.size.X * 0.5
        pair.halfHeight = pair.size.Y * 0.5
        pair.halfDepth  = pair.size.Z * 0.5
        pair.radius     = pair.size.Magnitude * 0.5
        pair.isOwn      = (ref.isLocal and OWN_PARTS[pair.original.Name]) and true or false

        if pair.original == ref.hrp and ref.hrp.Name == "HumanoidRootPart" then
            pair.isRoot = true
            pair.clone.Transparency = 1
        end
    end

    ref.clone     = clone
    ref.pairs     = pairs
    ref.scale     = ref.character:GetScale()
    ref.lastFloorY = nil
    ref.humanoid  = ref.character:FindFirstChildOfClass("Humanoid")
    calculateHipHeight(ref)
    calculateRadius(ref)
end

function slowTick(ref)
    if ref.scale ~= ref.character:GetScale() then
        rebuildClone(ref)
        return
    end
    for _, pair in ipairs(ref.pairs) do
        if pair.original.Parent and pair.original.Size ~= pair.size then
            pair.size       = pair.original.Size
            pair.clone.Size = pair.size
            pair.halfWidth  = pair.size.X * 0.5
            pair.halfHeight = pair.size.Y * 0.5
            pair.halfDepth  = pair.size.Z * 0.5
            pair.radius     = pair.size.Magnitude * 0.5
        end
    end
    calculateHipHeight(ref)
    calculateRadius(ref)
end

function addReference(key, character, hrp, ref, onDirty)
    if characterRefs[key] and characterRefs[key].character == character then
        return
    end
    removeReference(key)

    hrp = character:WaitForChild("HumanoidRootPart", 5)
    if not hrp or not viewportFrame then return end
    if not key.Parent or key.Character ~= character then return end
    if characterRefs[key] then return end

    slotCounter = slotCounter + 1
    ref = {
        character     = character,
        hrp           = hrp,
        pairs         = {},
        connections   = {},
        dirty         = false,
        dirtyAt       = 0,
        isLocal       = (key == Services.Players.LocalPlayer),
        maxRadius     = 6,
        slot          = slotCounter,
        distance      = 0,
        slowNext      = clock() + rand() * SLOW_INTERVAL,
        candidates    = {},
        isBlocker     = false,
        step          = 1,
        needsUpdate   = true,
        needsOcclusion = false,
        hipHeight     = 3,
        floorYTimer   = 0
    }
    characterRefs[key] = ref

    onDirty = function(instance)
        for _, className in ipairs(WATCH_TYPES) do
            if instance:IsA(className) then
                ref.dirty   = true
                ref.dirtyAt = clock() + DIRTY_DELAY
                return
            end
        end
    end

    table.insert(ref.connections, character.DescendantAdded:Connect(onDirty))
    table.insert(ref.connections, character.DescendantRemoving:Connect(onDirty))

    rebuildClone(ref)
end

function trackPlayer(player)
    if trackedPlayers[player] then return end
    trackedPlayers[player] = true

    player.CharacterAdded:Connect(function(character)
        task.wait(0.25)
        addReference(player, character)
    end)
    player.CharacterRemoving:Connect(function()
        removeReference(player)
    end)

    if player.Character then
        task.spawn(addReference, player, player.Character)
    end
end

function stop()
    if renderConnection then
        renderConnection:Disconnect()
        renderConnection = nil
    end
    pcall(function()
        Services.RunService:UnbindFromRenderStep("ReflectionStep")
    end)
    for key in pairs(characterRefs) do
        removeReference(key)
    end
    if surfaceGui then surfaceGui:Destroy() end
    if reflectionPart then reflectionPart:Destroy() end
    surfaceGui, viewportFrame, viewportCamera = nil, nil, nil
    reflectionPart = nil
end

function testBoxIntersection(box, worldPos, localPos, tMin, tMax, dir, t1, t2)
    localPos = box.cframe:PointToObjectSpace(worldPos)
    tMin, tMax = 0, 1

    dir = localPos.X - box.origin.X
    if abs(dir) < 1e-8 then
        if abs(box.origin.X) > box.halfWidth then return false end
    else
        t1 = (-box.halfWidth - box.origin.X) / dir
        t2 = ( box.halfWidth - box.origin.X) / dir
        if t1 > t2 then t1, t2 = t2, t1 end
        if t1 > tMin then tMin = t1 end
        if t2 < tMax then tMax = t2 end
        if tMin > tMax then return false end
    end

    dir = localPos.Y - box.origin.Y
    if abs(dir) < 1e-8 then
        if abs(box.origin.Y) > box.halfHeight then return false end
    else
        t1 = (-box.halfHeight - box.origin.Y) / dir
        t2 = ( box.halfHeight - box.origin.Y) / dir
        if t1 > t2 then t1, t2 = t2, t1 end
        if t1 > tMin then tMin = t1 end
        if t2 < tMax then tMax = t2 end
        if tMin > tMax then return false end
    end

    dir = localPos.Z - box.origin.Z
    if abs(dir) < 1e-8 then
        if abs(box.origin.Z) > box.halfDepth then return false end
    else
        t1 = (-box.halfDepth - box.origin.Z) / dir
        t2 = ( box.halfDepth - box.origin.Z) / dir
        if t1 > t2 then t1, t2 = t2, t1 end
        if t1 > tMin then tMin = t1 end
        if t2 < tMax then tMax = t2 end
        if tMin > tMax then return false end
    end

    return tMin < 0.999
end

function detachClone(ref)
    if ref.clone.Parent then
        ref.clone.Parent = nil
    end
end

function collectCharacter(player, ref, now, cameraPos, lookVector)
    ref.isBlocker = false

    local valid = player.Parent and player.Character == ref.character
    if not valid or not ref.character.Parent or not ref.hrp.Parent then
        removeReference(player)
        return
    end

    if ref.dirty and now >= ref.dirtyAt then
        ref.dirty = false
        rebuildClone(ref)
    elseif now >= ref.slowNext then
        ref.slowNext = now + SLOW_INTERVAL
        slowTick(ref)
    end

    if not ref.clone then return end

    local hrpPos  = ref.hrp.Position
    local distance = (hrpPos - cameraPos).Magnitude
    if distance > CULL_DISTANCE then
        detachClone(ref)
        return
    end

    -- O espelho é renderizado em uma SurfaceGui AlwaysOnTop; por isso a
    -- visibilidade precisa respeitar a geometria do mapa via raycast próprio.
    if isBlockedByWorld(ref.character, cameraPos, hrpPos) then
        detachClone(ref)
        return
    end

    local humanoid = ref.humanoid
    if humanoid then
        if not ref.floorY or (humanoid.FloorMaterial ~= AIR and not AIR_STATES[humanoid:GetState()]) then
            ref.floorY = hrpPos.Y - ref.hipHeight
        end
    elseif now >= ref.floorYTimer then
        ref.floorYTimer = now + 0.1
        ref.floorY = findLowestPart(ref) or ref.floorY
    end

    if not ref.floorY or cameraPos.Y <= ref.floorY then
        detachClone(ref)
        return
    end

    if ref.clone.Parent ~= viewportFrame then
        ref.clone.Parent = viewportFrame
    end

    ref.mirrorCenter = Vector3_new(hrpPos.X, 2 * ref.floorY - hrpPos.Y, hrpPos.Z)
    ref.distance     = distance
    ref.center       = hrpPos

    if (ref.mirrorCenter - cameraPos):Dot(lookVector) < -ref.maxRadius then
        return
    end

    local isCloseEnough = ref.isLocal or distance <= BLOCK_DISTANCE
    ref.step = (isCloseEnough or distance < STEP2_DISTANCE) and 1 or 2
    ref.needsUpdate = (ref.step == 1) or (ref.lastFloorY == nil)
        or ((frameCount + ref.slot) % ref.step == 0)
    ref.needsOcclusion = ref.needsUpdate

    if ref.needsUpdate then
        local floorChanged = (ref.floorY ~= ref.lastFloorY)

        for i = 1, #ref.pairs do
            local pair = ref.pairs[i]
            if pair.original.Parent then
                local cf = pair.original.CFrame
                if floorChanged or cf ~= pair.lastCFrame then
                    pair.lastCFrame    = cf
                    pair.mirroredCFrame = makeMirroredCFrameAtFloor(cf, ref.floorY)
                    pair.clone.CFrame  = pair.mirroredCFrame
                end

                if not pair.isRoot then
                    pair.baseTransparency = pair.original.Transparency
                    pair.visible = true
                    if isCloseEnough and max(pair.baseTransparency, pair.original.LocalTransparencyModifier) < 0.9 then
                        pair.cframe     = cf
                        pair.worldPos   = cf.Position
                        pair.origin     = cf:PointToObjectSpace(cameraPos)
                        pair.raycastOn  = true
                    else
                        pair.raycastOn = false
                    end
                end
            else
                pair.visible   = false
                pair.raycastOn = false
            end
        end

        ref.lastFloorY = ref.floorY

        if isCloseEnough then
            ref.isBlocker = true
            blockerCount = blockerCount + 1
            blockers[blockerCount] = ref
        end
    end

    mirrorCount = mirrorCount + 1
    mirrors[mirrorCount] = ref
end

function computeOcclusion(ref, cameraPos)
    local candidateCount = 0
    local v  = ref.mirrorCenter - cameraPos
    local vv = v:Dot(v)

    for k = 1, blockerCount do
        local blocker = blockers[k]
        local w = blocker.center - cameraPos
        local t = vv > 1e-6 and w:Dot(v) / vv or 0
        if t < 0 then t = 0 elseif t > 1 then t = 1 end
        local d = v * t - w
        local lm = blocker.maxRadius + ref.maxRadius
        if d:Dot(d) < lm * lm then
            candidateCount = candidateCount + 1
            ref.candidates[candidateCount] = blocker
        end
    end

    for i = 1, #ref.pairs do
        local pair = ref.pairs[i]
        if not pair.isRoot and pair.visible then
            local target = 0

            if candidateCount > 0 then
                local v2  = pair.mirroredCFrame.Position - cameraPos
                local vv2 = v2:Dot(v2)

                for k = 1, candidateCount do
                    local blocker = ref.candidates[k]
                    if not (pair.isOwn and blocker.isLocal) then
                        for m = 1, #blocker.pairs do
                            local bpair = blocker.pairs[m]
                            if bpair.raycastOn then
                                local w = bpair.worldPos - cameraPos
                                local t = vv2 > 1e-6 and w:Dot(v2) / vv2 or 0
                                if t < 0 then t = 0 elseif t > 1 then t = 1 end
                                local d = v2 * t - w
                                local lm = bpair.radius + pair.radius
                                if d:Dot(d) < lm * lm then
                                    if testBoxIntersection(bpair, pair.mirroredCFrame:PointToWorldSpace(Vector3_new(0, 0, 0))) then
                                        target = pair.isOwn and 0.35 or 0.95
                                        break
                                    end
                                end
                            end
                        end
                    end
                    if target > 0 then break end
                end
            end

            pair.target = target
        end
    end
end

function applyFade(ref, now)
    for i = 1, #ref.pairs do
        local pair = ref.pairs[i]
        if not pair.isRoot then
            local transparency
            if pair.visible then
                local current = pair.fade
                local target  = pair.target
                local speed   = min((now - (pair.fadeTime or now)) / FADE_TIME, 1)
                pair.fadeTime = now

                if current ~= target then
                    if current < target then
                        current = current + speed
                        if current > target then current = target end
                    else
                        current = current - speed
                        if current < target then current = target end
                    end
                    pair.fade = current
                end

                transparency = pair.baseTransparency + (1 - pair.baseTransparency) * current
            else
                transparency = 1
            end

            if transparency ~= pair.lastTransparency then
                pair.clone.Transparency = transparency
                pair.lastTransparency   = transparency
            end
        end
    end
end

-- ============================================================
-- LOOP PRINCIPAL (render step)
-- ============================================================
local fogTimer = 0

function onRenderStep(dt)
    frameCount = frameCount + 1
    local now = clock()

    local camera = Services.Workspace.CurrentCamera
    if camera then
        local glare = updateSunFlare(camera, dt)
        sunRays.Intensity = (VisualConfig.SunRaysIntensity or 0.16) + glare * 0.28
        bloom.Intensity = VisualConfig.BloomIntensity + glare * 0.45
    end
    if reflectionPart.Parent ~= camera then
        reflectionPart.Parent = camera
    end

    local viewportSize = camera.ViewportSize
    local camCFrame    = camera.CFrame
    local camPos       = camCFrame.Position
    local fov          = camera.FieldOfView

    if viewportSize ~= lastViewportSize or fov ~= lastFov then
        lastViewportSize = viewportSize
        lastFov = fov

        local fovRad = rad(fov)
        local height = 2 * tan(fovRad / 2) * 1.05
        reflectionPart.Size = Vector3_new(height * (viewportSize.X / viewportSize.Y), height, 0.05)
        surfaceGui.CanvasSize = viewportSize
        viewportCamera.FieldOfView = min(120, deg(2 * atan(tan(fovRad / 2) * 1.05)))
    end

    reflectionPart.CFrame = camCFrame * CFrame_new(0, 0, -(1 + 0.05 / 2))
    viewportCamera.CFrame = camCFrame

    local lookVector = camCFrame.LookVector
    local imageTransparency = 0.55 + (1 - 0.55) *
        clamp((-lookVector.Y - 0.35) / (0.75 - 0.35), 0, 1)

    if imageTransparency ~= lastImageTransparency then
        viewportFrame.ImageTransparency = imageTransparency
        lastImageTransparency = imageTransparency
    end

    local fullyHidden = imageTransparency >= 0.995
    if fullyHidden == isVisible then
        isVisible = not fullyHidden
        viewportFrame.Visible = isVisible
    end

    -- Visuais (rodam mesmo quando o reflexo está escondido)
    updateRayAdapt(dt)
    updateChromatic(dt)
    updateAmbient(dt)

    fogTimer = fogTimer + dt
    if fogTimer >= 0.5 then
        fogTimer = 0
        if VisualConfig.DynamicFog then
            updateFog()
        else
            Lighting.FogEnd = 100000
        end
    end

    if fullyHidden then return end

    mirrorCount, blockerCount = 0, 0
    for player, ref in pairs(characterRefs) do
        collectCharacter(player, ref, now, camPos, lookVector)
    end

    local offset = mirrorCount > 0 and (frameCount % mirrorCount) or 0
    for j = 1, mirrorCount do
        local ref = mirrors[(j + offset - 1) % mirrorCount + 1]
        if ref.needsOcclusion then computeOcclusion(ref, camPos) end
        if ref.needsUpdate then applyFade(ref, now) end
    end
end

-- ============================================================
-- SETUP INICIAL DO REFLEXO
-- ============================================================
reflectionPart = Instance_new("Part")
reflectionPart.Name        = "ReflectionSurface"
reflectionPart.Anchored    = true
reflectionPart.CanCollide  = false
reflectionPart.CanTouch    = false
reflectionPart.CanQuery    = false
reflectionPart.CastShadow  = false
reflectionPart.Transparency = 1
reflectionPart.Size        = Vector3_new(1, 1, 0.05)
reflectionPart.Parent      = Services.Workspace.CurrentCamera

surfaceGui = Instance_new("SurfaceGui")
surfaceGui.Name            = "Reflection"
surfaceGui.Adornee         = reflectionPart
surfaceGui.Face            = Enum.NormalId.Back
surfaceGui.AlwaysOnTop     = true
surfaceGui.LightInfluence  = 0
surfaceGui.ResetOnSpawn    = false
surfaceGui.ClipsDescendants = true
surfaceGui.SizingMode      = Enum.SurfaceGuiSizingMode.FixedSize
surfaceGui.CanvasSize      = Services.Workspace.CurrentCamera.ViewportSize
-- gethui() não está disponível em todos os ambientes; PlayerGui é o fallback.
local reflectionGuiParent = (type(gethui) == "function" and gethui())
    or Services.Players.LocalPlayer:WaitForChild("PlayerGui")
surfaceGui.Parent          = reflectionGuiParent

viewportFrame = Instance_new("ViewportFrame")
viewportFrame.AnchorPoint          = Vector2_new(0.5, 0.5)
viewportFrame.Position             = UDim2_fromScale(0.5, 0.5)
viewportFrame.Size                 = UDim2_fromScale(1, 1)
viewportFrame.BackgroundTransparency = 1
viewportFrame.BorderSizePixel      = 0
viewportFrame.Ambient              = Color3_new(0.7, 0.7, 0.7)
viewportFrame.LightColor           = Color3_new(1, 1, 1)
viewportFrame.LightDirection       = Vector3_new(0, 1, 0)
viewportFrame.Parent               = surfaceGui

viewportCamera = Instance_new("Camera")
viewportCamera.Name       = "ReflectionCam"
viewportCamera.CFrame     = Services.Workspace.CurrentCamera.CFrame
viewportCamera.FieldOfView = Services.Workspace.CurrentCamera.FieldOfView
viewportCamera.Parent     = viewportFrame
viewportFrame.CurrentCamera = viewportCamera

local gradient = Instance_new("UIGradient")
gradient.Transparency = NumberSequence_new({
    NumberSequenceKeypoint_new(0, 0.2),
    NumberSequenceKeypoint_new(0.6, 0.4),
    NumberSequenceKeypoint_new(1, 0.8)
})
gradient.Rotation = 90
gradient.Parent   = viewportFrame

renderConnection = Services.RunService:BindToRenderStep(
    "ReflectionStep",
    Enum.RenderPriority.Last.Value,
    onRenderStep
)

for _, player in ipairs(Services.Players:GetPlayers()) do
    trackPlayer(player)
end

Services.Players.PlayerAdded:Connect(function(player)
    if viewportFrame then trackPlayer(player) end
end)

Services.Players.PlayerRemoving:Connect(function(player)
    removeReference(player)
    trackedPlayers[player] = nil
end)

-- ============================================================

local function applyOCShaderPreset(name, sat, cont, tint, brightness, exposure, bloomIntensity, bloomSize, bloomThreshold, dofFocus, dofRadius, raysIntensity, raysSpread)
    -- Atualiza a configuração compartilhada e as instâncias já criadas pelo motor.
    VisualConfig.ColorCorrection = true
    VisualConfig.Bloom = true
    VisualConfig.DepthOfField = true
    VisualConfig.Brightness = brightness
    VisualConfig.Exposure = exposure
    VisualConfig.Contrast = cont
    VisualConfig.Saturation = sat
    VisualConfig.BloomIntensity = bloomIntensity
    VisualConfig.BloomSize = bloomSize
    VisualConfig.BloomThreshold = bloomThreshold
    VisualConfig.DOFFocus = dofFocus
    VisualConfig.DOFRadius = dofRadius

    Lighting.Brightness = math.max(brightness, 0)
    Lighting.ExposureCompensation = exposure
    color.Enabled = true
    color.Brightness = brightness
    color.Contrast = cont
    color.Saturation = sat
    color.TintColor = tint
    bloom.Enabled = true
    bloom.Intensity = bloomIntensity
    bloom.Size = bloomSize
    bloom.Threshold = bloomThreshold
    dof.Enabled = true
    dof.FocusDistance = dofFocus
    dof.InFocusRadius = dofRadius
    colorGrading.Enabled = true
    sunRays.Enabled = true
    sunRays.Intensity = raysIntensity or 0.16
    sunRays.Spread = raysSpread or 0.45
    print("[Shaders Tab] Preset aplicado: " .. name)
end

return applyOCShaderPreset
            end)()
        end)
        if not ok then
            warn("[Shaders Tab] Não foi possível iniciar OC_engine: " .. tostring(result))
            return
        end
        __ocApplyPreset = result
    end
    local ok, err = pcall(__ocApplyPreset, name, ...)
    if not ok then warn("[Shaders Tab] Erro ao aplicar preset: " .. tostring(err)) end
end

ShadersTab.AddButton("Neon cyber", function()
    __ensureOCAndApply("Neon cyber", 0.32, 0.24, Color3.fromRGB(250, 230, 255), 0.035, 0.28, 0.34, 32, 0.72, 72, 38, 0.22, 0.58)
end)
ShadersTab.AddButton("Pastel vintage", function()
    __ensureOCAndApply("Pastel vintage", -0.14, 0.08, Color3.fromRGB(255, 240, 225), 0.015, 0.12, 0.16, 24, 0.88, 95, 55, 0.10, 0.38)
end)
ShadersTab.AddButton("Nordic Cold", function()
    __ensureOCAndApply("Nordic Cold", -0.25, 0.16, Color3.fromRGB(215, 235, 255), 0.02, 0.18, 0.18, 26, 0.82, 90, 48, 0.14, 0.46)
end)
ShadersTab.AddButton("Blockbuster", function()
    __ensureOCAndApply("Blockbuster", 0.08, 0.20, Color3.fromRGB(242, 248, 255), 0.025, 0.22, 0.30, 30, 0.76, 78, 42, 0.24, 0.62)
end)
ShadersTab.AddButton("Soft Filme", function()
    __ensureOCAndApply("Soft Filme", -0.05, 0.12, Color3.fromRGB(248, 246, 240), 0.01, 0.10, 0.12, 22, 0.92, 105, 60, 0.08, 0.34)
end)
ShadersTab.AddButton("Clean Neutral", function()
    __ensureOCAndApply("Clean Neutral", -0.08, 0.04, Color3.fromRGB(255, 255, 255), 0.02, 0.14, 0.10, 20, 0.95, 110, 65, 0.12, 0.40)
end)

