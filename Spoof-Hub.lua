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

    local function adjustOffset(offset, fx, fz, pivotCompY)
        local zOffsetFactor = 1 + (fz - 1) * 0.32
        local xOffsetFactor = 1 + (fx - 1) * 0.2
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
            entry.weld.C0 = adjustOffset(offset, fx, fz, pivotCompY)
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
        local pivotCompY = 0
        if nativeH then
            if not isLeg then pivotCompY = -(fy - 1) * nativeH / 2
            else pivotCompY = (fy - 1) * nativeH / 2 end
        end
        local adjustedOffset = adjustOffset(offset, fx, fz, pivotCompY)

        local weld = Instance.new("Weld")
        weld.Part0 = parentPart
        weld.Part1 = part
        weld.C0 = adjustedOffset
        weld.C1 = CFrame.new()
        weld.Parent = part

        part.Parent = Character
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
        removeOverlays()
        if clothes then createOverlays() end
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

    local ok, err = pcall(function()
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
    if not ok and err then
        warn("[Others] erro ao aplicar em " .. tostring(plr) .. ": " .. tostring(err))
    end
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
        local c = Instance.new("UICorner", btn); c.CornerRadius = UDim.new(1, 0)
        local s = Instance.new("UIStroke", btn)
        s.Color = Color3.fromRGB(255, 255, 255); s.Thickness = 1.5; s.Transparency = 0.5
        local TweenService = game:GetService("TweenService")
        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0 }):Play()
            TweenService:Create(s, TweenInfo.new(0.15), { Transparency = 0 }):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.15 }):Play()
            TweenService:Create(s, TweenInfo.new(0.15), { Transparency = 0.5 }):Play()
        end)
        return btn
    end

    local greenBtn = makeCircleButton("🟢", Color3.fromRGB(40, 170, 90), 1)
    local redBtn   = makeCircleButton("🔴", Color3.fromRGB(200, 55, 60), 2)

    local SMOKE_DURATION = 3
    local smokeTokens = {}
    local function playSmoke(targetChar)
        pcall(function()
            local char = targetChar or LocalPlayer.Character
            if not char then return end
            local hrp = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            smokeTokens[char] = (smokeTokens[char] or 0) + 1
            local myToken = smokeTokens[char]
            local oldFolder = hrp:FindFirstChild("ClothingSmokeFX")
            if oldFolder then oldFolder:Destroy() end
            local oldAttach = hrp:FindFirstChild("SmokeAttach")
            if oldAttach then oldAttach:Destroy() end
            local folder = Instance.new("Folder"); folder.Name = "ClothingSmokeFX"; folder.Parent = hrp
            local attach = Instance.new("Attachment"); attach.Name = "SmokeAttach"; attach.Parent = hrp
            local pe = Instance.new("ParticleEmitter")
            pe.Name = "ClothingSmoke"
            pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
            pe.Rate = 30
            pe.Lifetime = NumberRange.new(0.5, 1)
            pe.Speed = NumberRange.new(2, 4)
            pe.SpreadAngle = Vector2.new(180, 180)
            pe.Rotation = NumberRange.new(0, 360)
            pe.RotSpeed = NumberRange.new(-30, 30)
            pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(0.4, 3), NumberSequenceKeypoint.new(1, 3) })
            pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.3), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) })
            pe.Color = ColorSequence.new(Color3.fromRGB(230, 230, 230))
            pe.LightEmission = 0.3
            pe.Acceleration = Vector3.new(0, 1, 0)
            pe.Drag = 2
            pe.Parent = attach
            pe:Emit(15)
            task.delay(SMOKE_DURATION - 1, function()
                if smokeTokens[char] ~= myToken then return end
                if pe and pe.Parent then pe.Enabled = false end
            end)
            task.delay(SMOKE_DURATION, function()
                if smokeTokens[char] ~= myToken then return end
                if folder and folder.Parent then folder:Destroy() end
                if attach and attach.Parent then attach:Destroy() end
                if smokeTokens[char] == myToken then smokeTokens[char] = nil end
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
            if WomanEnabled and _G.SetClothes then _G.SetClothes(value) end
            if MaleEnabled and _G.SetMaleClothes then _G.SetMaleClothes(value) end
            if FemboyEnabled and _G.SetFemboyClothes then _G.SetFemboyClothes(value) end
            if TransEnabled and _G.SetTransClothes then _G.SetTransClothes(value) end
            if FutanariEnabled and _G.SetClothes then _G.SetClothes(value) end
            if _G.SetCruelClothes then _G.SetCruelClothes(value) end
            applyAllCurrentScalesToSelf()
        else
            if WomanEnabled then pcall(loadMeshsScript, LocalPlayer)
            elseif MaleEnabled then pcall(loadMaleScript, LocalPlayer); pcall(loadCruelScript, LocalPlayer)
            elseif FemboyEnabled then pcall(loadFemboyScript, LocalPlayer); pcall(loadCruelScript, LocalPlayer)
            elseif TransEnabled then pcall(loadTransScript, LocalPlayer); pcall(loadCruelScript, LocalPlayer)
            elseif FutanariEnabled then pcall(loadMeshsScript, LocalPlayer); pcall(loadCruelScript, LocalPlayer) end
            applyAllCurrentScalesToSelf()
        end
    end

    local function applyToOthers(value)
        if not (OtherWomanEnabled or OtherMaleEnabled or OtherFemboyEnabled or OtherTransEnabled or OtherFutanariEnabled) then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then playSmoke(plr.Character) end
        end
        applyMeshesToAllOthers()
    end

    greenBtn.MouseButton1Click:Connect(function()
        applyToSelf(true); applyToOthers(true)
    end)
    redBtn.MouseButton1Click:Connect(function()
        applyToSelf(false); applyToOthers(false)
    end)

    local conn1, conn2
    conn1 = player.CharacterRemoving:Connect(function()
        local char = player.Character
        if char then
            local hrp = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local f = hrp:FindFirstChild("ClothingSmokeFX"); if f then f:Destroy() end
                local a = hrp:FindFirstChild("SmokeAttach"); if a then a:Destroy() end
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

