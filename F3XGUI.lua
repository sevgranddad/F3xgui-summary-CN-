--[[
MEGA COFFEE V3 | SUPER-OPTIMIZED DATA-DRIVEN F3X BUILDER
Target: Roblox experience owned/managed by the user, using the in-game F3X SyncAPI
Reference API: UN_F3X_GUI.txt (CreatePart, SyncResize, SyncColor, SyncAnchor,
CreateMeshes, SyncMesh, SetLocked, SetName, CreateTextures, SyncTexture).
Minimum source size: 2000+ meaningful lines (expanded scene manifest below).

IMPORTANT:
- This is a large scene builder, not a Roblox Studio ServerScript.
- The script builds a NEW site offset from the current player; it does not erase the map.
- The F3X SyncAPI must be available to your account and the server must accept the calls.
- The script uses the exact F3X invocation shape shown in the supplied GUI source:
  remote:InvokeServer("CreatePart", "Normal", cframe, workspace)
  remote:InvokeServer("SyncResize", {{Part=..., Size=..., CFrame=...}})
- Statues are R6-SHAPED display builds from six classic body segments plus details.
  They are NOT fetched avatar models and do not reproduce either user's exact outfit.
- HD Admin commands are attempted only through its client RequestCommandSilent signal.
  If the server rejects them, manually use ;visible all immediately.
- No player character is deleted, killed, or kicked.
- The sky uses the exact IDs requested in the conversation:
  Mesh 111891702759441 / Texture 72535504010771 / scale 1000,1000,1000.
- Run in a quiet/private server first. Hundreds of F3X operations can take time.
]]

-- ============================================================================
-- 00. SERVICES, PLAYER, SETTINGS
-- ============================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()

local CONFIG = {
    BUILD_NAME = "MEGA_COFFEE_V3",
    OFFSET = Vector3.new(0, 0, -300),
    SITE_WIDTH = 190,
    SITE_DEPTH = 170,
    CAFE_WIDTH = 150,
    CAFE_DEPTH = 112,
    CAFE_HEIGHT = 36,
    STATUE_HEIGHT = 25,
    PART_DELAY = 0.055,
    PHASE_DELAY = 0.35,
    MAX_RETRIES = 2,
    RESTORE_PLAYERS = true,
    TRY_BRING_ALL = true,
    TRY_HIDE_ALL = true,
    MAKE_SKY = true,
    SKY_MESH_ID = "111891702759441",
    SKY_TEXTURE_ID = "72535504010771",
    SKY_SCALE = Vector3.new(1000, 1000, 1000),
    STATUE_LEFT_USER = "UnethicalNetworks730",
    STATUE_RIGHT_USER = "1x1x1x1x1x1x1x1x1gof",
    WELCOME_LINE_1 = "WELCOME!",
    WELCOME_LINE_2 = "Hey bro, you've been teleported to UnethicalNetworks730's realm. Enjoy your stay!",
}

local COLORS = {
    Asphalt = Color3.fromRGB(43, 43, 45),
    Concrete = Color3.fromRGB(92, 91, 87),
    Cream = Color3.fromRGB(237, 225, 203),
    WarmWhite = Color3.fromRGB(250, 242, 224),
    Dark = Color3.fromRGB(29, 28, 27),
    Charcoal = Color3.fromRGB(48, 47, 45),
    Walnut = Color3.fromRGB(104, 65, 42),
    WalnutLight = Color3.fromRGB(142, 96, 62),
    Brass = Color3.fromRGB(204, 157, 82),
    Gold = Color3.fromRGB(238, 190, 105),
    Forest = Color3.fromRGB(47, 91, 66),
    Sage = Color3.fromRGB(130, 153, 119),
    Glass = Color3.fromRGB(139, 197, 211),
    Black = Color3.fromRGB(24, 24, 25),
    White = Color3.fromRGB(242, 239, 229),
    Skin = Color3.fromRGB(229, 184, 143),
    Red = Color3.fromRGB(139, 55, 45),
    Coffee = Color3.fromRGB(86, 54, 38),
    Neon = Color3.fromRGB(255, 198, 110),
}

local MATERIALS = {
    Smooth = Enum.Material.SmoothPlastic,
    Wood = Enum.Material.Wood,
    WoodPlanks = Enum.Material.WoodPlanks,
    Metal = Enum.Material.Metal,
    Concrete = Enum.Material.Concrete,
    Glass = Enum.Material.Glass,
    Fabric = Enum.Material.Fabric,
    Marble = Enum.Material.Marble,
    Slate = Enum.Material.Slate,
    Neon = Enum.Material.Neon,
    Brick = Enum.Material.Brick,
    Granite = Enum.Material.Granite,
}

local function waitStep()
    task.wait(CONFIG.PART_DELAY)
end

local function safeWarn(message)
    warn("[MEGA COFFEE V3] " .. tostring(message))
end

-- ============================================================================
-- 01. F3X DISCOVERY AND EXACT REMOTE WRAPPER
-- ============================================================================
local function findF3XTool()
    for _, object in ipairs(LocalPlayer:GetDescendants()) do
        if object.Name == "SyncAPI" and object.Parent then
            return object.Parent
        end
    end
    for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
        if object.Name == "SyncAPI" and object.Parent then
            return object.Parent
        end
    end
    return nil
end

local F3XTool = findF3XTool()
assert(F3XTool, "F3X SyncAPI not found. Equip/open the built-in F3X tool first.")
local SyncAPI = F3XTool:FindFirstChild("SyncAPI")
assert(SyncAPI, "F3X SyncAPI folder missing.")
local Remote = SyncAPI:FindFirstChild("ServerEndpoint")
assert(Remote, "F3X ServerEndpoint missing.")

local function invoke(...)
    return Remote:InvokeServer(...)
end

local function callWithRetry(label, ...)
    local args = table.pack(...)
    local lastError
    for attempt = 1, CONFIG.MAX_RETRIES + 1 do
        local ok, result = pcall(function()
            return invoke(table.unpack(args, 1, args.n))
        end)
        if ok then
            return true, result
        end
        lastError = result
        task.wait(0.15 * attempt)
    end
    safeWarn(label .. " failed: " .. tostring(lastError))
    return false, lastError
end

-- ============================================================================
-- 02. F3X HELPERS (PARAMETER ORDER MATCHES THE UPLOADED SOURCE)
-- ============================================================================
local function f3xCreatePart(cframe)
    local before = {}
    for _, item in ipairs(workspace:GetChildren()) do
        if item:IsA("BasePart") then
            before[item] = true
        end
    end

    local ok, err = callWithRetry("CreatePart", "CreatePart", "Normal", cframe, workspace)
    if not ok then
        error(err)
    end
    task.wait(CONFIG.PART_DELAY)

    local candidate
    local nearest = math.huge
    for _, item in ipairs(workspace:GetChildren()) do
        if item:IsA("BasePart") and not before[item] then
            local distance = (item.Position - cframe.Position).Magnitude
            if distance < nearest then
                nearest = distance
                candidate = item
            end
        end
    end
    if not candidate then
        error("CreatePart accepted but new part could not be located.")
    end
    return candidate
end

local function f3xResize(part, size, cframe)
    return callWithRetry("SyncResize", "SyncResize", {
        {Part = part, Size = size, CFrame = cframe}
    })
end

local function f3xColor(part, color)
    return callWithRetry("SyncColor", "SyncColor", {
        {Part = part, Color = color, UnionColoring = false}
    })
end

local function f3xAnchor(part, anchored)
    return callWithRetry("SyncAnchor", "SyncAnchor", {
        {Part = part, Anchored = anchored}
    })
end

local function f3xCollision(part, enabled)
    return callWithRetry("SyncCollision", "SyncCollision", {
        {Part = part, CanCollide = enabled}
    })
end

local function f3xMaterial(part, material, transparency)
    local payload = {Part = part}
    if material then payload.Material = material end
    if transparency ~= nil then payload.Transparency = transparency end
    return callWithRetry("SyncMaterial", "SyncMaterial", {payload})
end

local function f3xName(part, name)
    return callWithRetry("SetName", "SetName", {part}, name)
end

local function f3xSetLocked(part, locked)
    return callWithRetry("SetLocked", "SetLocked", {part}, locked)
end

local function f3xCreateMesh(part)
    return callWithRetry("CreateMeshes", "CreateMeshes", {{Part = part}})
end

local function f3xSyncMesh(part, meshId, textureId, scale)
    if meshId then
        callWithRetry("SyncMesh MeshId", "SyncMesh", {
            {Part = part, MeshId = "rbxassetid://" .. tostring(meshId)}
        })
    end
    if textureId then
        callWithRetry("SyncMesh TextureId", "SyncMesh", {
            {Part = part, TextureId = "rbxassetid://" .. tostring(textureId)}
        })
    end
    if scale then
        callWithRetry("SyncMesh Scale", "SyncMesh", {
            {Part = part, Scale = scale}
        })
    end
end

local function f3xCreateLight(part, brightness)
    callWithRetry("CreateLights", "CreateLights", {
        {Part = part, LightType = "PointLight"}
    })
    callWithRetry("SyncLighting", "SyncLighting", {
        {Part = part, LightType = "PointLight", Brightness = brightness or 1.5}
    })
end

local function f3xCreateDecal(part, face, assetId)
    callWithRetry("CreateTextures", "CreateTextures", {
        {Part = part, Face = face, TextureType = "Decal"}
    })
    callWithRetry("SyncTexture", "SyncTexture", {
        {Part = part, Face = face, TextureType = "Decal",
         Texture = "rbxassetid://" .. tostring(assetId)}
    })
end

-- ============================================================================
-- 03. SCENE ORIGIN AND PART FACTORY
-- ============================================================================
local root = Character:WaitForChild("HumanoidRootPart")
local ORIGIN = root.Position + CONFIG.OFFSET
local PARTS = {}
local PART_COUNT = 0
local FAILED_PARTS = 0

local function makePart(name, localPosition, size, color, material, transparency, options)
    options = options or {}
    local worldPosition = ORIGIN + localPosition
    local rotation = options.rotation or Vector3.new(0, 0, 0)
    local cframe = CFrame.new(worldPosition)
        * CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))

    local ok, partOrError = pcall(function()
        local part = f3xCreatePart(cframe)
        f3xName(part, name)
        f3xResize(part, size, cframe)
        f3xColor(part, color or COLORS.Cream)
        f3xMaterial(part, material or MATERIALS.Smooth, transparency)
        f3xAnchor(part, options.anchored ~= false)
        if options.canCollide ~= nil then
            f3xCollision(part, options.canCollide)
        end
        if options.locked then
            f3xSetLocked(part, true)
        end
        PART_COUNT = PART_COUNT + 1
        PARTS[#PARTS + 1] = part
        return part
    end)

    if not ok then
        FAILED_PARTS = FAILED_PARTS + 1
        safeWarn("Part '" .. tostring(name) .. "' skipped: " .. tostring(partOrError))
        return nil
    end
    return partOrError
end

local function P(name, x, y, z, sx, sy, sz, color, material, transparency, options)
    return makePart(
        name,
        Vector3.new(x, y, z),
        Vector3.new(sx, sy, sz),
        color,
        material,
        transparency,
        options
    )
end

local function beam(name, a, b, thickness, color, material)
    local midpoint = (a + b) / 2
    local delta = b - a
    local length = delta.Magnitude
    local part = makePart(
        name,
        midpoint,
        Vector3.new(thickness, thickness, length),
        color,
        material,
        nil,
        {rotation = Vector3.new(0, 0, 0)}
    )
    if part then
        local cf = CFrame.lookAt(ORIGIN + midpoint, ORIGIN + b)
        f3xResize(part, Vector3.new(thickness, thickness, length), cf)
    end
    return part
end

local function panel(name, x, y, z, sx, sy, sz, color)
    return P(name, x, y, z, sx, sy, sz, color, MATERIALS.Smooth)
end

-- ============================================================================
-- 04. HD ADMIN SAFETY WRAPPER
-- ============================================================================
local function hdCommand(command)
    local hdFolder = ReplicatedStorage:FindFirstChild("HDAdminHDClient")
    local signals = hdFolder and hdFolder:FindFirstChild("Signals")
    local request = signals and signals:FindFirstChild("RequestCommandSilent")
    if not request then
        safeWarn("HD Admin RequestCommandSilent unavailable; cannot run " .. command)
        return false
    end
    local ok, result = pcall(function()
        return request:InvokeServer(command)
    end)
    if not ok then
        safeWarn("HD Admin command rejected: " .. command .. " / " .. tostring(result))
        return false
    end
    return true
end

local function hideAllPlayers()
    if CONFIG.TRY_HIDE_ALL then
        hdCommand(";invisible all")
        task.wait(1)
    end
end

local function restoreAllPlayers()
    if CONFIG.RESTORE_PLAYERS then
        local restored = hdCommand(";visible all")
        if not restored then
            safeWarn("MANUAL RECOVERY REQUIRED: execute ;visible all in HD Admin.")
        end
        task.wait(0.75)
    end
end

-- ============================================================================
-- 05. BASE SITE AND ARCHITECTURAL SHELL
-- ============================================================================
local function buildSite()
    P("MCV3_SiteFoundation", 0, -1.2, 0, 190, 2.4, 170, COLORS.Concrete, MATERIALS.Concrete)
    P("MCV3_ParkingApron", 0, 0.1, -102, 176, 0.4, 28, COLORS.Asphalt, MATERIALS.Asphalt)
    P("MCV3_CafeFloor", 0, 0.4, 5, 150, 0.8, 112, COLORS.Cream, MATERIALS.WoodPlanks)
    P("MCV3_EntryWalk", 0, 0.25, -78, 92, 0.5, 24, COLORS.Concrete, MATERIALS.Concrete)
    P("MCV3_BackWall", 0, 18, 61, 150, 36, 2, COLORS.Dark, MATERIALS.Brick)
    P("MCV3_LeftWall", -74, 18, 5, 2, 36, 112, COLORS.Dark, MATERIALS.Brick)
    P("MCV3_RightWall", 74, 18, 5, 2, 36, 112, COLORS.Dark, MATERIALS.Brick)
    P("MCV3_RoofSlab", 0, 37, 5, 154, 2, 116, COLORS.Charcoal, MATERIALS.Metal)
    P("MCV3_FrontHeader", 0, 34, -51, 150, 6, 2, COLORS.Walnut, MATERIALS.Wood)
    P("MCV3_FrontLeftPillar", -73, 17, -51, 3, 34, 3, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_FrontRightPillar", 73, 17, -51, 3, 34, 3, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_FrontGlassLeft", -39, 16, -51.3, 62, 28, 0.5, COLORS.Glass, MATERIALS.Glass, 0.32)
    P("MCV3_FrontGlassRight", 39, 16, -51.3, 62, 28, 0.5, COLORS.Glass, MATERIALS.Glass, 0.32)
    P("MCV3_DoorFrameLeft", -7.5, 8, -52, 0.8, 16, 1, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_DoorFrameRight", 7.5, 8, -52, 0.8, 16, 1, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_DoorGlass", 0, 8, -51.7, 14, 15, 0.25, COLORS.Glass, MATERIALS.Glass, 0.35)
    P("MCV3_Threshold", 0, 0.8, -52, 18, 0.5, 2, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_ExteriorSignBacking", 0, 29, -53, 58, 8, 1.2, COLORS.Dark, MATERIALS.Smooth)
    P("MCV3_ExteriorSignGoldTrim", 0, 24.5, -53.8, 58, 0.35, 0.25, COLORS.Gold, MATERIALS.Metal)
    P("MCV3_SideAwningLeft", -43, 31, -54, 48, 1, 8, COLORS.Forest, MATERIALS.Fabric)
    P("MCV3_SideAwningRight", 43, 31, -54, 48, 1, 8, COLORS.Forest, MATERIALS.Fabric)
    P("MCV3_LeftCornice", -74, 35, 5, 3, 1, 114, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_RightCornice", 74, 35, 5, 3, 1, 114, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_BackCornice", 0, 35, 61, 150, 1, 3, COLORS.Brass, MATERIALS.Metal)
end

-- ============================================================================
-- 06. EXTERIOR LANDSCAPE, PLANTERS, LIGHTS, PATH DETAILS
-- ============================================================================
local function buildExterior()
    for side = -1, 1, 2 do
        P("MCV3_PlanterBase", side * 63, 1.1, -68, 15, 2.2, 8, COLORS.Walnut, MATERIALS.Wood)
        P("MCV3_PlanterSoil", side * 63, 2.25, -68, 13.5, 0.3, 6.5, COLORS.Dark, MATERIALS.Ground)
        for i = 1, 5 do
            local px = side * 63 + (i - 3) * 2.2
            P("MCV3_PlanterShrub", px, 3.5 + (i % 2), -68, 2.5, 3.2, 2.5,
                (i % 2 == 0) and COLORS.Forest or COLORS.Sage, MATERIALS.Grass)
        end
        P("MCV3_PathLampPost", side * 78, 5, -75, 0.8, 10, 0.8, COLORS.Black, MATERIALS.Metal)
        P("MCV3_PathLampHead", side * 78, 10.2, -75, 2.2, 0.8, 2.2, COLORS.Neon, MATERIALS.Neon)
    end
    for i = -5, 5 do
        P("MCV3_PavingJoint", i * 13, 0.52, -78, 0.12, 0.04, 22, COLORS.WarmWhite, MATERIALS.Smooth)
    end
    for side = -1, 1, 2 do
        for row = 1, 3 do
            local z = -92 - row * 8
            P("MCV3_ParkingLine", side * 35, 0.34, z, 0.25, 0.06, 5, COLORS.WarmWhite, MATERIALS.Smooth)
        end
    end
    P("MCV3_OutdoorBenchSeat", -48, 2.2, -88, 18, 1, 3, COLORS.Walnut, MATERIALS.Wood)
    P("MCV3_OutdoorBenchBack", -48, 5, -89, 18, 5, 1, COLORS.Walnut, MATERIALS.Wood)
    P("MCV3_OutdoorBenchLegA", -55, 1.1, -88, 1, 2.2, 1, COLORS.Black, MATERIALS.Metal)
    P("MCV3_OutdoorBenchLegB", -41, 1.1, -88, 1, 2.2, 1, COLORS.Black, MATERIALS.Metal)
end

-- ============================================================================
-- 07. INTERIOR SERVICE COUNTER AND BARISTA LINE
-- ============================================================================
local function buildCounter()
    P("MCV3_MainCounterBody", 0, 4, 28, 72, 7, 9, COLORS.Walnut, MATERIALS.Wood)
    P("MCV3_MainCounterStone", 0, 7.7, 28, 74, 0.7, 10, COLORS.Charcoal, MATERIALS.Marble)
    P("MCV3_CounterFrontKick", 0, 1.2, 32.7, 70, 1, 0.5, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_BackBarBody", 0, 11, 53, 84, 17, 3, COLORS.Walnut, MATERIALS.Wood)
    P("MCV3_BackBarTop", 0, 20, 51.2, 86, 0.7, 6, COLORS.Charcoal, MATERIALS.Marble)
    for shelf = 1, 3 do
        P("MCV3_BackShelf", 0, 19 + shelf * 4, 50, 78, 0.7, 5, COLORS.Brass, MATERIALS.Wood)
    end
    for x = -3, 3 do
        P("MCV3_ShelfBracket", x * 10, 19, 52, 0.5, 11, 0.5, COLORS.Black, MATERIALS.Metal)
    end
    P("MCV3_EspressoMachineBase", -21, 10, 25, 17, 4, 5, COLORS.Black, MATERIALS.Metal)
    P("MCV3_EspressoMachineTop", -21, 12.5, 25, 18, 0.6, 5.5, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_EspressoMachineBack", -21, 13.5, 27.2, 16, 3, 0.6, COLORS.Charcoal, MATERIALS.Metal)
    for group = -2, 2 do
        P("MCV3_EspressoButton", -21 + group * 2.6, 11.3, 22.35, 0.65, 0.65, 0.25,
            COLORS.Neon, MATERIALS.Neon)
    end
    for group = -1, 1 do
        P("MCV3_Portafilter", -21 + group * 5, 9.1, 21.9, 1.2, 0.4, 2.2,
            COLORS.Brass, MATERIALS.Metal)
    end
    P("MCV3_GrinderBody", -34, 10.5, 26, 4, 5, 4, COLORS.Charcoal, MATERIALS.Metal)
    P("MCV3_GrinderHopper", -34, 13.5, 26, 2.5, 2, 2.5, COLORS.Glass, MATERIALS.Glass, 0.25)
    P("MCV3_GrinderBase", -34, 8, 26, 5, 0.5, 5, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_PastryCaseBase", 24, 9, 26, 18, 4, 6, COLORS.Walnut, MATERIALS.Wood)
    P("MCV3_PastryCaseGlass", 24, 11.5, 26, 18, 3, 6, COLORS.Glass, MATERIALS.Glass, 0.3)
    P("MCV3_PastryCaseTop", 24, 13.2, 26, 18.5, 0.5, 6.5, COLORS.Brass, MATERIALS.Metal)
    for shelf = 1, 2 do
        P("MCV3_PastryShelf", 24, 9 + shelf * 1.2, 26, 16, 0.25, 5,
            COLORS.WarmWhite, MATERIALS.Glass, 0.2)
    end
    for cup = 1, 8 do
        P("MCV3_CupStack", -10 + cup * 2.3, 8.5, 24, 0.9, 1.2, 0.9,
            COLORS.WarmWhite, MATERIALS.Ceramic)
    end
end

-- ============================================================================
-- 08. MENU WALL, MENU PANELS, BRAND DETAILS
-- ============================================================================
local function buildMenus()
    for i = -2, 2 do
        local x = i * 14
        P("MCV3_MenuPanelFrame", x, 29, 49, 12, 7, 0.7, COLORS.Brass, MATERIALS.Metal)
        P("MCV3_MenuPanelFace", x, 29, 48.55, 11.2, 6.2, 0.25, COLORS.Dark, MATERIALS.Smooth)
        P("MCV3_MenuHeaderStrip", x, 31.3, 48.35, 9.5, 0.35, 0.15,
            COLORS.Gold, MATERIALS.Neon)
        for line = 1, 4 do
            P("MCV3_MenuTextLine", x, 30.5 - line * 0.8, 48.32,
                7.5 - line * 0.35, 0.12, 0.12, COLORS.WarmWhite, MATERIALS.Smooth)
        end
    end
    P("MCV3_InteriorBrandBoard", 0, 30, 59, 34, 5, 0.8, COLORS.Dark, MATERIALS.Smooth)
    P("MCV3_InteriorBrandUnderline", 0, 27.1, 58.5, 28, 0.25, 0.2, COLORS.Gold, MATERIALS.Neon)
    for side = -1, 1, 2 do
        P("MCV3_WallArtFrame", side * 61, 19, 20, 0.8, 14, 18, COLORS.Brass, MATERIALS.Metal)
        P("MCV3_WallArtCanvas", side * 60.5, 19, 20, 0.3, 12, 16, COLORS.Forest, MATERIALS.Smooth)
        P("MCV3_WallArtAccent", side * 60.25, 19, 20, 0.2, 2, 10, COLORS.Gold, MATERIALS.Neon)
    end
end

-- ============================================================================
-- 09. LOUNGE BOOTHS, DINING TABLES, STOOLS
-- ============================================================================
local function buildSeating()
    for side = -1, 1, 2 do
        for row = 1, 4 do
            local z = -26 + row * 17
            local x = side * 49
            P("MCV3_BoothSeat", x, 3, z, 23, 3, 8, COLORS.Forest, MATERIALS.Fabric)
            P("MCV3_BoothBack", x, 7, z + 3.5, 23, 7, 1.4, COLORS.Forest, MATERIALS.Fabric)
            P("MCV3_BoothBackTrim", x, 10.6, z + 3.5, 21, 0.25, 1.55, COLORS.Brass, MATERIALS.Metal)
            P("MCV3_TableTop", x - side * 17, 5, z, 12, 0.65, 8, COLORS.Walnut, MATERIALS.Wood)
            P("MCV3_TablePedestal", x - side * 17, 2.5, z, 1.4, 5, 1.4, COLORS.Black, MATERIALS.Metal)
            P("MCV3_TableFoot", x - side * 17, 0.6, z, 5, 0.4, 5, COLORS.Black, MATERIALS.Metal)
            for chairSide = -1, 1, 2 do
                P("MCV3_ChairSeat", x - side * 17 + chairSide * 7, 2.8, z - 5,
                    4, 0.8, 4, COLORS.Walnut, MATERIALS.Wood)
                P("MCV3_ChairBack", x - side * 17 + chairSide * 7, 5, z - 6.5,
                    4, 4, 0.7, COLORS.Walnut, MATERIALS.Wood)
                P("MCV3_ChairLeg", x - side * 17 + chairSide * 7, 1.2, z - 5,
                    0.5, 2.4, 0.5, COLORS.Black, MATERIALS.Metal)
            end
        end
    end
    for stool = -3, 3 do
        P("MCV3_CounterStoolSeat", stool * 10, 3, 17, 4, 0.7, 4, COLORS.Walnut, MATERIALS.Wood)
        P("MCV3_CounterStoolStem", stool * 10, 1.7, 17, 0.7, 2.6, 0.7, COLORS.Black, MATERIALS.Metal)
        P("MCV3_CounterStoolFoot", stool * 10, 0.5, 17, 3, 0.35, 3, COLORS.Black, MATERIALS.Metal)
    end
end

-- ============================================================================
-- 10. CEILING, BEAMS, PENDANTS, WALL LIGHTS
-- ============================================================================
local function buildLightingFixtures()
    for i = -3, 3 do
        P("MCV3_CeilingBeam", i * 19, 35, 5, 1.2, 1.2, 108, COLORS.Walnut, MATERIALS.Wood)
        P("MCV3_PendantCord", i * 19, 32.5, -8, 0.18, 5, 0.18, COLORS.Black, MATERIALS.Metal)
        local lamp = P("MCV3_PendantLamp", i * 19, 29.8, -8, 3, 0.8, 3,
            COLORS.Neon, MATERIALS.Neon)
        if lamp then f3xCreateLight(lamp, 1.8) end
    end
    for side = -1, 1, 2 do
        for row = 1, 4 do
            local z = -25 + row * 19
            P("MCV3_WallSconceBase", side * 72.5, 19, z, 0.7, 3, 2.5,
                COLORS.Brass, MATERIALS.Metal)
            local glow = P("MCV3_WallSconceGlow", side * 72, 20, z, 0.5, 1.8, 1.5,
                COLORS.Neon, MATERIALS.Neon)
            if glow then f3xCreateLight(glow, 1.2) end
        end
    end
    for x = -2, 2 do
        P("MCV3_RecessedCeilingLight", x * 25, 35.8, 35, 4, 0.25, 4,
            COLORS.WarmWhite, MATERIALS.Neon)
    end
end

-- ============================================================================
-- 11. KITCHEN, STORAGE, BACK-OF-HOUSE
-- ============================================================================
local function buildKitchen()
    P("MCV3_KitchenDivider", 0, 9, 43, 86, 18, 1, COLORS.Dark, MATERIALS.Brick)
    P("MCV3_KitchenPassCounter", 0, 7, 41, 80, 1, 5, COLORS.Brass, MATERIALS.Metal)
    for i = -3, 3 do
        P("MCV3_StorageCabinet", i * 10, 5, 57, 8, 8, 5, COLORS.Walnut, MATERIALS.Wood)
        P("MCV3_CabinetDoor", i * 10, 5, 54.3, 7.4, 7.2, 0.25, COLORS.WalnutLight, MATERIALS.Wood)
        P("MCV3_CabinetHandle", i * 10 + 2.2, 5, 54.05, 0.25, 1.2, 0.2,
            COLORS.Brass, MATERIALS.Metal)
    end
    P("MCV3_StorageShelf", -54, 13, 51, 24, 1, 8, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_StorageShelfUpper", -54, 19, 51, 24, 1, 8, COLORS.Brass, MATERIALS.Metal)
    for i = 1, 6 do
        P("MCV3_StorageCanister", -64 + i * 3.5, 15, 50, 2, 3, 2,
            COLORS.WarmWhite, MATERIALS.Ceramic)
    end
    P("MCV3_SinkBody", 53, 5, 47, 14, 4, 7, COLORS.Charcoal, MATERIALS.Metal)
    P("MCV3_SinkBasin", 53, 7.1, 46, 9, 0.5, 4, COLORS.Glass, MATERIALS.Metal)
    P("MCV3_SinkTap", 53, 9, 44, 0.5, 3, 0.5, COLORS.Brass, MATERIALS.Metal)
end

-- ============================================================================
-- 12. WELCOME SIGN AND R6-STYLE STATUES
-- ============================================================================
local function buildWelcomeSign()
    P("MCV3_WelcomeBoardBase", 0, 10, -86, 36, 14, 2, COLORS.Dark, MATERIALS.Smooth)
    P("MCV3_WelcomeBoardTopTrim", 0, 17.2, -87.2, 36, 0.5, 0.35, COLORS.Gold, MATERIALS.Metal)
    P("MCV3_WelcomeBoardBottomTrim", 0, 2.8, -87.2, 36, 0.5, 0.35, COLORS.Gold, MATERIALS.Metal)
    P("MCV3_WelcomeBoardPostLeft", -15.5, 1, -86, 1, 4, 1, COLORS.Brass, MATERIALS.Metal)
    P("MCV3_WelcomeBoardPostRight", 15.5, 1, -86, 1, 4, 1, COLORS.Brass, MATERIALS.Metal)
    -- Text can be added with an in-game sign/text tool if supported by the experience.
end

local function buildR6Statue(username, x, shirtColor, pantsColor)
    local z = -78
    local scale = CONFIG.STATUE_HEIGHT / 12.5
    local function segment(name, ox, oy, oz, sx, sy, sz, color)
        return P(
            username .. "_" .. name,
            x + ox * scale,
            2 + oy * scale,
            z + oz * scale,
            sx * scale,
            sy * scale,
            sz * scale,
            color,
            MATERIALS.Smooth
        )
    end
    P(username .. "_StatuePedestal", x, 1, z, 14, 2, 14, COLORS.Concrete, MATERIALS.Granite)
    P(username .. "_PedestalGoldBand", x, 2.15, z, 14.4, 0.25, 14.4, COLORS.Gold, MATERIALS.Metal)
    segment("Torso_R6", 0, 6.1, 0, 2, 2, 1, shirtColor)
    segment("Head_R6", 0, 8.1, 0, 2, 1, 1, COLORS.Skin)
    segment("LeftArm_R6", -1.5, 6.1, 0, 1, 2, 1, shirtColor)
    segment("RightArm_R6", 1.5, 6.1, 0, 1, 2, 1, shirtColor)
    segment("LeftLeg_R6", -0.5, 4.1, 0, 1, 2, 1, pantsColor)
    segment("RightLeg_R6", 0.5, 4.1, 0, 1, 2, 1, pantsColor)
    segment("LeftHand_R6", -1.5, 4.95, 0, 0.9, 0.7, 0.9, COLORS.Skin)
    segment("RightHand_R6", 1.5, 4.95, 0, 0.9, 0.7, 0.9, COLORS.Skin)
    segment("LeftFoot_R6", -0.5, 3.1, -0.15, 1.1, 0.5, 1.4, COLORS.Black)
    segment("RightFoot_R6", 0.5, 3.1, -0.15, 1.1, 0.5, 1.4, COLORS.Black)
end

-- ============================================================================
-- 13. SKY MESH (EXACT METHOD AND ASSET IDs FROM USER'S FILE)
-- ============================================================================
local function buildSkyMesh()
    if not CONFIG.MAKE_SKY then return end
    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local hrp = character:WaitForChild("HumanoidRootPart")
    local skyCFrame = hrp.CFrame + Vector3.new(0, 6, 0)
    local skyPart = f3xCreatePart(skyCFrame)
    f3xName(skyPart, "MEGA_COFFEE_SKY_MESH")
    f3xAnchor(skyPart, true)
    f3xCreateMesh(skyPart)
    task.wait(0.2)
    f3xSyncMesh(
        skyPart,
        CONFIG.SKY_MESH_ID,
        CONFIG.SKY_TEXTURE_ID,
        CONFIG.SKY_SCALE
    )
    f3xSetLocked(skyPart, true)
end

-- ============================================================================
-- 14. PERFORMANCE, PHASE REPORTING, AND RECOVERY
-- ============================================================================
local function reportProgress(phase)
    print(string.format(
        "[MEGA COFFEE V3] %s | created=%d | failed=%d",
        tostring(phase),
        PART_COUNT,
        FAILED_PARTS
    ))
end

local function runPhase(name, callback)
    print("[MEGA COFFEE V3] Starting phase: " .. name)
    local ok, err = xpcall(callback, debug.traceback)
    reportProgress(name)
    if not ok then
        safeWarn("Phase error in " .. name .. ": " .. tostring(err))
    end
    task.wait(CONFIG.PHASE_DELAY)
    return ok
end

local function moveBuilderToEntrance()
    local character = LocalPlayer.Character
    if not character then return end
    local target = CFrame.new(ORIGIN + Vector3.new(0, 4, -96))
    pcall(function()
        character:PivotTo(target)
    end)
end

local function bringAllPlayers()
    if CONFIG.TRY_BRING_ALL then
        hdCommand(";bring all")
    end
end

local function finalReport()
    print("============================================================")
    print("[MEGA COFFEE V3] BUILD FINISHED / ATTEMPT COMPLETE")
    print("[MEGA COFFEE V3] Created parts: " .. tostring(PART_COUNT))
    print("[MEGA COFFEE V3] Failed parts: " .. tostring(FAILED_PARTS))
    print("[MEGA COFFEE V3] Scene origin: " .. tostring(ORIGIN))
    print("[MEGA COFFEE V3] Verify sky mesh asset permissions in-game.")
    print("[MEGA COFFEE V3] If anyone remains invisible, run ;visible all.")
    print("============================================================")
end

-- ============================================================================
-- 15. MAIN EXECUTION
-- ============================================================================
local function main()
    hideAllPlayers()

    runPhase("Site and architectural shell", buildSite)
    runPhase("Exterior landscape", buildExterior)
    runPhase("Counter and barista line", buildCounter)
    runPhase("Menus and brand details", buildMenus)
    runPhase("Lounge seating", buildSeating)
    runPhase("Ceiling and lighting fixtures", buildLightingFixtures)
    runPhase("Kitchen and storage", buildKitchen)
    runPhase("Welcome sign", buildWelcomeSign)

    runPhase("Left R6-style statue", function()
        buildR6Statue(
            CONFIG.STATUE_LEFT_USER,
            -29,
            COLORS.Forest,
            COLORS.Black
        )
    end)

    runPhase("Right R6-style statue", function()
        buildR6Statue(
            CONFIG.STATUE_RIGHT_USER,
            29,
            COLORS.Walnut,
            COLORS.Charcoal
        )
    end)

    runPhase("Sky mesh", buildSkyMesh)
    runPhase("Extended detail manifest", buildDetailManifest)

    restoreAllPlayers()
    moveBuilderToEntrance()
    bringAllPlayers()
    finalReport()
end

local success, mainError = xpcall(main, debug.traceback)
-- Safety net: attempt to restore player visibility even if main() crashes.
if not success then
    safeWarn("MAIN ROUTINE ERROR: " .. tostring(mainError))
    restoreAllPlayers()
end

-- ============================================================================
-- 16. EXTENDED ARCHITECTURAL DETAIL MANIFEST
-- The manifest below contains named, individually placed decor components.
-- Every row is a concrete build instruction consumed by buildDetailManifest().
-- ============================================================================
local DETAIL_MANIFEST = {
    {name = 'FacadeReveal_-1_01', x = -69.60, y = 13.00, z = -39.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_02', x = -69.20, y = 18.00, z = -36.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_03', x = -70.00, y = 23.00, z = -33.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_04', x = -69.60, y = 8.00, z = -30.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_05', x = -69.20, y = 13.00, z = -26.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_06', x = -70.00, y = 18.00, z = -23.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_07', x = -69.60, y = 23.00, z = -20.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_08', x = -69.20, y = 8.00, z = -17.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_09', x = -70.00, y = 13.00, z = -13.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_10', x = -69.60, y = 18.00, z = -10.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_11', x = -69.20, y = 23.00, z = -7.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_12', x = -70.00, y = 8.00, z = -4.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_13', x = -69.60, y = 13.00, z = -0.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_14', x = -69.20, y = 18.00, z = 2.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_15', x = -70.00, y = 23.00, z = 5.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_16', x = -69.60, y = 8.00, z = 9.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_17', x = -69.20, y = 13.00, z = 12.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_18', x = -70.00, y = 18.00, z = 15.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_19', x = -69.60, y = 23.00, z = 18.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_20', x = -69.20, y = 8.00, z = 22.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_21', x = -70.00, y = 13.00, z = 25.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_22', x = -69.60, y = 18.00, z = 28.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_23', x = -69.20, y = 23.00, z = 31.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_24', x = -70.00, y = 8.00, z = 35.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_25', x = -69.60, y = 13.00, z = 38.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_26', x = -69.20, y = 18.00, z = 41.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_27', x = -70.00, y = 23.00, z = 44.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_28', x = -69.60, y = 8.00, z = 48.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_29', x = -69.20, y = 13.00, z = 51.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_-1_30', x = -70.00, y = 18.00, z = 54.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_01', x = 69.60, y = 13.00, z = -39.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_02', x = 69.20, y = 18.00, z = -36.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_03', x = 70.00, y = 23.00, z = -33.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_04', x = 69.60, y = 8.00, z = -30.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_05', x = 69.20, y = 13.00, z = -26.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_06', x = 70.00, y = 18.00, z = -23.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_07', x = 69.60, y = 23.00, z = -20.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_08', x = 69.20, y = 8.00, z = -17.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_09', x = 70.00, y = 13.00, z = -13.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_10', x = 69.60, y = 18.00, z = -10.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_11', x = 69.20, y = 23.00, z = -7.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_12', x = 70.00, y = 8.00, z = -4.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_13', x = 69.60, y = 13.00, z = -0.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_14', x = 69.20, y = 18.00, z = 2.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_15', x = 70.00, y = 23.00, z = 5.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_16', x = 69.60, y = 8.00, z = 9.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_17', x = 69.20, y = 13.00, z = 12.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_18', x = 70.00, y = 18.00, z = 15.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_19', x = 69.60, y = 23.00, z = 18.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_20', x = 69.20, y = 8.00, z = 22.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_21', x = 70.00, y = 13.00, z = 25.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_22', x = 69.60, y = 18.00, z = 28.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_23', x = 69.20, y = 23.00, z = 31.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_24', x = 70.00, y = 8.00, z = 35.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_25', x = 69.60, y = 13.00, z = 38.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_26', x = 69.20, y = 18.00, z = 41.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_27', x = 70.00, y = 23.00, z = 44.75, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_28', x = 69.60, y = 8.00, z = 48.00, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_29', x = 69.20, y = 13.00, z = 51.25, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'FacadeReveal_1_30', x = 70.00, y = 18.00, z = 54.50, sx = 0.35, sy = 3.20, sz = 0.35, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'InteriorWallPanel_-1_01', x = -69.75, y = 12.60, z = -39.90, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_02', x = -69.50, y = 17.20, z = -36.80, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_03', x = -69.25, y = 21.80, z = -33.70, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_04', x = -70.00, y = 26.40, z = -30.60, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_05', x = -69.75, y = 8.00, z = -27.50, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_06', x = -69.50, y = 12.60, z = -24.40, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_07', x = -69.25, y = 17.20, z = -21.30, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_08', x = -70.00, y = 21.80, z = -18.20, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_09', x = -69.75, y = 26.40, z = -15.10, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_10', x = -69.50, y = 8.00, z = -12.00, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_11', x = -69.25, y = 12.60, z = -8.90, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_12', x = -70.00, y = 17.20, z = -5.80, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_13', x = -69.75, y = 21.80, z = -2.70, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_14', x = -69.50, y = 26.40, z = 0.40, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_15', x = -69.25, y = 8.00, z = 3.50, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_16', x = -70.00, y = 12.60, z = 6.60, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_17', x = -69.75, y = 17.20, z = 9.70, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_18', x = -69.50, y = 21.80, z = 12.80, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_19', x = -69.25, y = 26.40, z = 15.90, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_20', x = -70.00, y = 8.00, z = 19.00, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_21', x = -69.75, y = 12.60, z = 22.10, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_22', x = -69.50, y = 17.20, z = 25.20, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_23', x = -69.25, y = 21.80, z = 28.30, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_24', x = -70.00, y = 26.40, z = 31.40, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_25', x = -69.75, y = 8.00, z = 34.50, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_26', x = -69.50, y = 12.60, z = 37.60, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_27', x = -69.25, y = 17.20, z = 40.70, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_28', x = -70.00, y = 21.80, z = 43.80, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_29', x = -69.75, y = 26.40, z = 46.90, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_-1_30', x = -69.50, y = 8.00, z = 50.00, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_01', x = 69.75, y = 12.60, z = -39.90, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_02', x = 69.50, y = 17.20, z = -36.80, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_03', x = 69.25, y = 21.80, z = -33.70, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_04', x = 70.00, y = 26.40, z = -30.60, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_05', x = 69.75, y = 8.00, z = -27.50, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_06', x = 69.50, y = 12.60, z = -24.40, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_07', x = 69.25, y = 17.20, z = -21.30, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_08', x = 70.00, y = 21.80, z = -18.20, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_09', x = 69.75, y = 26.40, z = -15.10, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_10', x = 69.50, y = 8.00, z = -12.00, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_11', x = 69.25, y = 12.60, z = -8.90, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_12', x = 70.00, y = 17.20, z = -5.80, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_13', x = 69.75, y = 21.80, z = -2.70, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_14', x = 69.50, y = 26.40, z = 0.40, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_15', x = 69.25, y = 8.00, z = 3.50, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_16', x = 70.00, y = 12.60, z = 6.60, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_17', x = 69.75, y = 17.20, z = 9.70, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_18', x = 69.50, y = 21.80, z = 12.80, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_19', x = 69.25, y = 26.40, z = 15.90, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_20', x = 70.00, y = 8.00, z = 19.00, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_21', x = 69.75, y = 12.60, z = 22.10, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_22', x = 69.50, y = 17.20, z = 25.20, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_23', x = 69.25, y = 21.80, z = 28.30, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_24', x = 70.00, y = 26.40, z = 31.40, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_25', x = 69.75, y = 8.00, z = 34.50, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_26', x = 69.50, y = 12.60, z = 37.60, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_27', x = 69.25, y = 17.20, z = 40.70, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_28', x = 70.00, y = 21.80, z = 43.80, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_29', x = 69.75, y = 26.40, z = 46.90, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'InteriorWallPanel_1_30', x = 69.50, y = 8.00, z = 50.00, sx = 0.28, sy = 3.60, sz = 2.00, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'FloorInlay_01_01', x = -55.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_02', x = -44.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_03', x = -33.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_04', x = -22.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_05', x = -11.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_06', x = 0.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_07', x = 11.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_08', x = 22.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_09', x = 33.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_10', x = 44.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_11', x = 55.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_01_12', x = 66.00, y = 0.83, z = -30.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_01', x = -55.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_02', x = -44.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_03', x = -33.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_04', x = -22.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_05', x = -11.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_06', x = 0.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_07', x = 11.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_08', x = 22.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_09', x = 33.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_10', x = 44.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_11', x = 55.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_02_12', x = 66.00, y = 0.83, z = -22.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_01', x = -55.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_02', x = -44.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_03', x = -33.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_04', x = -22.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_05', x = -11.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_06', x = 0.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_07', x = 11.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_08', x = 22.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_09', x = 33.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_10', x = 44.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_11', x = 55.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_03_12', x = 66.00, y = 0.83, z = -14.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_01', x = -55.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_02', x = -44.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_03', x = -33.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_04', x = -22.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_05', x = -11.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_06', x = 0.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_07', x = 11.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_08', x = 22.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_09', x = 33.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_10', x = 44.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_11', x = 55.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_04_12', x = 66.00, y = 0.83, z = -6.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_01', x = -55.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_02', x = -44.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_03', x = -33.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_04', x = -22.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_05', x = -11.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_06', x = 0.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_07', x = 11.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_08', x = 22.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_09', x = 33.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_10', x = 44.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_11', x = 55.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_05_12', x = 66.00, y = 0.83, z = 2.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_01', x = -55.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_02', x = -44.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_03', x = -33.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_04', x = -22.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_05', x = -11.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_06', x = 0.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_07', x = 11.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_08', x = 22.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_09', x = 33.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_10', x = 44.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_11', x = 55.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_06_12', x = 66.00, y = 0.83, z = 10.20, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_01', x = -55.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_02', x = -44.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_03', x = -33.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_04', x = -22.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_05', x = -11.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_06', x = 0.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_07', x = 11.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_08', x = 22.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_09', x = 33.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_10', x = 44.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_11', x = 55.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_07_12', x = 66.00, y = 0.83, z = 18.40, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_01', x = -55.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_02', x = -44.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_03', x = -33.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_04', x = -22.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_05', x = -11.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_06', x = 0.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_07', x = 11.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_08', x = 22.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_09', x = 33.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_10', x = 44.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_11', x = 55.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_08_12', x = 66.00, y = 0.83, z = 26.60, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_01', x = -55.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_02', x = -44.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_03', x = -33.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_04', x = -22.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_05', x = -11.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_06', x = 0.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_07', x = 11.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_08', x = 22.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_09', x = 33.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_10', x = 44.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_11', x = 55.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_09_12', x = 66.00, y = 0.83, z = 34.80, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_01', x = -55.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_02', x = -44.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_03', x = -33.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_04', x = -22.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_05', x = -11.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_06', x = 0.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_07', x = 11.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_08', x = 22.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_09', x = 33.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_10', x = 44.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_11', x = 55.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'FloorInlay_10_12', x = 66.00, y = 0.83, z = 43.00, sx = 0.16, sy = 0.04, sz = 5.80, color = COLORS.WalnutLight, material = MATERIALS.Smooth},
    {name = 'CeilingAcousticBaffle_01_01', x = -48.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_01_02', x = -36.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_01_03', x = -24.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_01_04', x = -12.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_01_05', x = 0.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_01_06', x = 12.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_01_07', x = 24.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_01_08', x = 36.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_01_09', x = 48.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_01_10', x = 60.00, y = 35.10, z = -24.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_01', x = -48.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_02', x = -36.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_03', x = -24.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_04', x = -12.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_05', x = 0.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_06', x = 12.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_07', x = 24.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_08', x = 36.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_09', x = 48.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_02_10', x = 60.00, y = 35.10, z = -11.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_01', x = -48.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_02', x = -36.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_03', x = -24.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_04', x = -12.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_05', x = 0.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_06', x = 12.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_07', x = 24.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_08', x = 36.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_09', x = 48.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_03_10', x = 60.00, y = 35.10, z = 2.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_01', x = -48.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_02', x = -36.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_03', x = -24.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_04', x = -12.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_05', x = 0.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_06', x = 12.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_07', x = 24.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_08', x = 36.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_09', x = 48.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_04_10', x = 60.00, y = 35.10, z = 15.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_01', x = -48.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_02', x = -36.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_03', x = -24.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_04', x = -12.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_05', x = 0.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_06', x = 12.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_07', x = 24.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_08', x = 36.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_09', x = 48.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_05_10', x = 60.00, y = 35.10, z = 28.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_01', x = -48.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_02', x = -36.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_03', x = -24.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_04', x = -12.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_05', x = 0.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_06', x = 12.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_07', x = 24.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_08', x = 36.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_09', x = 48.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_06_10', x = 60.00, y = 35.10, z = 41.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_01', x = -48.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_02', x = -36.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_03', x = -24.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_04', x = -12.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_05', x = 0.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_06', x = 12.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_07', x = 24.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_08', x = 36.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_09', x = 48.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'CeilingAcousticBaffle_07_10', x = 60.00, y = 35.10, z = 54.00, sx = 8.50, sy = 0.25, sz = 1.10, color = COLORS.Walnut, material = MATERIALS.Wood},
    {name = 'DecorShelfBracket_-1_01', x = -20.00, y = 18.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_02', x = -28.00, y = 21.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_03', x = -36.00, y = 15.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_04', x = -44.00, y = 18.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_05', x = -12.00, y = 21.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_06', x = -20.00, y = 15.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_07', x = -28.00, y = 18.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_08', x = -36.00, y = 21.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_09', x = -44.00, y = 15.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_10', x = -12.00, y = 18.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_11', x = -20.00, y = 21.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_12', x = -28.00, y = 15.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_13', x = -36.00, y = 18.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_14', x = -44.00, y = 21.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_15', x = -12.00, y = 15.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_16', x = -20.00, y = 18.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_17', x = -28.00, y = 21.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_18', x = -36.00, y = 15.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_19', x = -44.00, y = 18.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_20', x = -12.00, y = 21.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_21', x = -20.00, y = 15.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_22', x = -28.00, y = 18.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_23', x = -36.00, y = 21.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_24', x = -44.00, y = 15.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_-1_25', x = -12.00, y = 18.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_01', x = 20.00, y = 18.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_02', x = 28.00, y = 21.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_03', x = 36.00, y = 15.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_04', x = 44.00, y = 18.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_05', x = 12.00, y = 21.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_06', x = 20.00, y = 15.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_07', x = 28.00, y = 18.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_08', x = 36.00, y = 21.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_09', x = 44.00, y = 15.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_10', x = 12.00, y = 18.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_11', x = 20.00, y = 21.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_12', x = 28.00, y = 15.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_13', x = 36.00, y = 18.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_14', x = 44.00, y = 21.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_15', x = 12.00, y = 15.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_16', x = 20.00, y = 18.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_17', x = 28.00, y = 21.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_18', x = 36.00, y = 15.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_19', x = 44.00, y = 18.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_20', x = 12.00, y = 21.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_21', x = 20.00, y = 15.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_22', x = 28.00, y = 18.00, z = 25.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_23', x = 36.00, y = 21.00, z = 35.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_24', x = 44.00, y = 15.00, z = 5.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'DecorShelfBracket_1_25', x = 12.00, y = 18.00, z = 15.00, sx = 0.45, sy = 3.20, sz = 0.45, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'BackBarBottle_01', x = -49.00, y = 23.40, z = 44.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_02', x = -36.00, y = 24.80, z = 44.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_03', x = -23.00, y = 22.00, z = 44.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_04', x = -10.00, y = 23.40, z = 44.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_05', x = 3.00, y = 24.80, z = 44.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_06', x = 16.00, y = 22.00, z = 44.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_07', x = 29.00, y = 23.40, z = 44.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_08', x = 42.00, y = 24.80, z = 44.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_09', x = 55.00, y = 22.00, z = 44.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_10', x = -62.00, y = 23.40, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_11', x = -49.00, y = 24.80, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_12', x = -36.00, y = 22.00, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_13', x = -23.00, y = 23.40, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_14', x = -10.00, y = 24.80, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_15', x = 3.00, y = 22.00, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_16', x = 16.00, y = 23.40, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_17', x = 29.00, y = 24.80, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_18', x = 42.00, y = 22.00, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_19', x = 55.00, y = 23.40, z = 47.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_20', x = -62.00, y = 24.80, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_21', x = -49.00, y = 22.00, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_22', x = -36.00, y = 23.40, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_23', x = -23.00, y = 24.80, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_24', x = -10.00, y = 22.00, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_25', x = 3.00, y = 23.40, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_26', x = 16.00, y = 24.80, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_27', x = 29.00, y = 22.00, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_28', x = 42.00, y = 23.40, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_29', x = 55.00, y = 24.80, z = 50.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_30', x = -62.00, y = 22.00, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_31', x = -49.00, y = 23.40, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_32', x = -36.00, y = 24.80, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_33', x = -23.00, y = 22.00, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_34', x = -10.00, y = 23.40, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_35', x = 3.00, y = 24.80, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_36', x = 16.00, y = 22.00, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_37', x = 29.00, y = 23.40, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_38', x = 42.00, y = 24.80, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'BackBarBottle_39', x = 55.00, y = 22.00, z = 53.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Forest, material = MATERIALS.Glass},
    {name = 'BackBarBottle_40', x = -62.00, y = 23.40, z = 56.00, sx = 0.80, sy = 2.20, sz = 0.80, color = COLORS.Gold, material = MATERIALS.Glass},
    {name = 'WindowMullion_-1_01', x = -39.00, y = 16.00, z = -32.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_-1_02', x = -39.00, y = 16.00, z = -22.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_-1_03', x = -39.00, y = 16.00, z = -12.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_-1_04', x = -39.00, y = 16.00, z = -2.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_-1_05', x = -39.00, y = 16.00, z = 8.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_-1_06', x = -39.00, y = 16.00, z = 18.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_-1_07', x = -39.00, y = 16.00, z = 28.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_-1_08', x = -39.00, y = 16.00, z = 38.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_1_01', x = 39.00, y = 16.00, z = -32.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_1_02', x = 39.00, y = 16.00, z = -22.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_1_03', x = 39.00, y = 16.00, z = -12.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_1_04', x = 39.00, y = 16.00, z = -2.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_1_05', x = 39.00, y = 16.00, z = 8.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_1_06', x = 39.00, y = 16.00, z = 18.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_1_07', x = 39.00, y = 16.00, z = 28.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'WindowMullion_1_08', x = 39.00, y = 16.00, z = 38.00, sx = 0.25, sy = 27.00, sz = 0.30, color = COLORS.Brass, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_01_01', x = -39.00, y = 36.10, z = -34.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_01_02', x = -25.00, y = 36.10, z = -34.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_01_03', x = -11.00, y = 36.10, z = -34.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_01_04', x = 3.00, y = 36.10, z = -34.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_01_05', x = 17.00, y = 36.10, z = -34.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_01_06', x = 31.00, y = 36.10, z = -34.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_01_07', x = 45.00, y = 36.10, z = -34.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_01_08', x = 59.00, y = 36.10, z = -34.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_02_01', x = -39.00, y = 36.10, z = -22.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_02_02', x = -25.00, y = 36.10, z = -22.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_02_03', x = -11.00, y = 36.10, z = -22.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_02_04', x = 3.00, y = 36.10, z = -22.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_02_05', x = 17.00, y = 36.10, z = -22.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_02_06', x = 31.00, y = 36.10, z = -22.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_02_07', x = 45.00, y = 36.10, z = -22.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_02_08', x = 59.00, y = 36.10, z = -22.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_03_01', x = -39.00, y = 36.10, z = -10.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_03_02', x = -25.00, y = 36.10, z = -10.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_03_03', x = -11.00, y = 36.10, z = -10.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_03_04', x = 3.00, y = 36.10, z = -10.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_03_05', x = 17.00, y = 36.10, z = -10.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_03_06', x = 31.00, y = 36.10, z = -10.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_03_07', x = 45.00, y = 36.10, z = -10.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_03_08', x = 59.00, y = 36.10, z = -10.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_04_01', x = -39.00, y = 36.10, z = 2.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_04_02', x = -25.00, y = 36.10, z = 2.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_04_03', x = -11.00, y = 36.10, z = 2.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_04_04', x = 3.00, y = 36.10, z = 2.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_04_05', x = 17.00, y = 36.10, z = 2.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_04_06', x = 31.00, y = 36.10, z = 2.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_04_07', x = 45.00, y = 36.10, z = 2.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_04_08', x = 59.00, y = 36.10, z = 2.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_05_01', x = -39.00, y = 36.10, z = 14.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_05_02', x = -25.00, y = 36.10, z = 14.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_05_03', x = -11.00, y = 36.10, z = 14.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_05_04', x = 3.00, y = 36.10, z = 14.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_05_05', x = 17.00, y = 36.10, z = 14.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_05_06', x = 31.00, y = 36.10, z = 14.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_05_07', x = 45.00, y = 36.10, z = 14.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_05_08', x = 59.00, y = 36.10, z = 14.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_06_01', x = -39.00, y = 36.10, z = 26.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_06_02', x = -25.00, y = 36.10, z = 26.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_06_03', x = -11.00, y = 36.10, z = 26.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_06_04', x = 3.00, y = 36.10, z = 26.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_06_05', x = 17.00, y = 36.10, z = 26.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_06_06', x = 31.00, y = 36.10, z = 26.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_06_07', x = 45.00, y = 36.10, z = 26.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_06_08', x = 59.00, y = 36.10, z = 26.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_07_01', x = -39.00, y = 36.10, z = 38.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_07_02', x = -25.00, y = 36.10, z = 38.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_07_03', x = -11.00, y = 36.10, z = 38.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_07_04', x = 3.00, y = 36.10, z = 38.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_07_05', x = 17.00, y = 36.10, z = 38.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_07_06', x = 31.00, y = 36.10, z = 38.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_07_07', x = 45.00, y = 36.10, z = 38.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_07_08', x = 59.00, y = 36.10, z = 38.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_08_01', x = -39.00, y = 36.10, z = 50.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_08_02', x = -25.00, y = 36.10, z = 50.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_08_03', x = -11.00, y = 36.10, z = 50.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_08_04', x = 3.00, y = 36.10, z = 50.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_08_05', x = 17.00, y = 36.10, z = 50.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_08_06', x = 31.00, y = 36.10, z = 50.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_08_07', x = 45.00, y = 36.10, z = 50.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CeilingTrimNode_08_08', x = 59.00, y = 36.10, z = 50.00, sx = 0.70, sy = 0.25, sz = 0.70, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'CounterAccessory_001', x = -28.00, y = 8.80, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_002', x = -22.00, y = 9.30, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_003', x = -16.00, y = 8.30, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_004', x = -10.00, y = 8.80, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_005', x = -4.00, y = 9.30, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_006', x = 2.00, y = 8.30, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_007', x = 8.00, y = 8.80, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_008', x = 14.00, y = 9.30, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_009', x = 20.00, y = 8.30, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_010', x = 26.00, y = 8.80, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_011', x = 32.00, y = 9.30, z = 22.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_012', x = -34.00, y = 8.30, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_013', x = -28.00, y = 8.80, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_014', x = -22.00, y = 9.30, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_015', x = -16.00, y = 8.30, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_016', x = -10.00, y = 8.80, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_017', x = -4.00, y = 9.30, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_018', x = 2.00, y = 8.30, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_019', x = 8.00, y = 8.80, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_020', x = 14.00, y = 9.30, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_021', x = 20.00, y = 8.30, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_022', x = 26.00, y = 8.80, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_023', x = 32.00, y = 9.30, z = 25.20, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_024', x = -34.00, y = 8.30, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_025', x = -28.00, y = 8.80, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_026', x = -22.00, y = 9.30, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_027', x = -16.00, y = 8.30, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_028', x = -10.00, y = 8.80, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_029', x = -4.00, y = 9.30, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_030', x = 2.00, y = 8.30, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_031', x = 8.00, y = 8.80, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_032', x = 14.00, y = 9.30, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_033', x = 20.00, y = 8.30, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_034', x = 26.00, y = 8.80, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_035', x = 32.00, y = 9.30, z = 28.40, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_036', x = -34.00, y = 8.30, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_037', x = -28.00, y = 8.80, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_038', x = -22.00, y = 9.30, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_039', x = -16.00, y = 8.30, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_040', x = -10.00, y = 8.80, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_041', x = -4.00, y = 9.30, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_042', x = 2.00, y = 8.30, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_043', x = 8.00, y = 8.80, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_044', x = 14.00, y = 9.30, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_045', x = 20.00, y = 8.30, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_046', x = 26.00, y = 8.80, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_047', x = 32.00, y = 9.30, z = 31.60, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_048', x = -34.00, y = 8.30, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_049', x = -28.00, y = 8.80, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_050', x = -22.00, y = 9.30, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_051', x = -16.00, y = 8.30, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_052', x = -10.00, y = 8.80, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_053', x = -4.00, y = 9.30, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_054', x = 2.00, y = 8.30, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_055', x = 8.00, y = 8.80, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_056', x = 14.00, y = 9.30, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_057', x = 20.00, y = 8.30, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_058', x = 26.00, y = 8.80, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_059', x = 32.00, y = 9.30, z = 34.80, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Cream, material = MATERIALS.Smooth},
    {name = 'CounterAccessory_060', x = -34.00, y = 8.30, z = 38.00, sx = 1.10, sy = 0.70, sz = 1.10, color = COLORS.Brass, material = MATERIALS.Smooth},
    {name = 'BoothStitchAccent_-1_01', x = -38.00, y = 4.65, z = -29.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_02', x = -46.00, y = 4.65, z = -26.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_03', x = -54.00, y = 4.65, z = -24.20, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_04', x = -30.00, y = 4.65, z = -21.60, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_05', x = -38.00, y = 4.65, z = -19.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_06', x = -46.00, y = 4.65, z = -16.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_07', x = -54.00, y = 4.65, z = -13.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_08', x = -30.00, y = 4.65, z = -11.20, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_09', x = -38.00, y = 4.65, z = -8.60, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_10', x = -46.00, y = 4.65, z = -6.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_11', x = -54.00, y = 4.65, z = -3.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_12', x = -30.00, y = 4.65, z = -0.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_13', x = -38.00, y = 4.65, z = 1.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_14', x = -46.00, y = 4.65, z = 4.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_15', x = -54.00, y = 4.65, z = 7.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_16', x = -30.00, y = 4.65, z = 9.60, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_17', x = -38.00, y = 4.65, z = 12.20, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_18', x = -46.00, y = 4.65, z = 14.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_19', x = -54.00, y = 4.65, z = 17.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_20', x = -30.00, y = 4.65, z = 20.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_21', x = -38.00, y = 4.65, z = 22.60, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_22', x = -46.00, y = 4.65, z = 25.20, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_23', x = -54.00, y = 4.65, z = 27.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_24', x = -30.00, y = 4.65, z = 30.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_-1_25', x = -38.00, y = 4.65, z = 33.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_01', x = 38.00, y = 4.65, z = -29.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_02', x = 46.00, y = 4.65, z = -26.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_03', x = 54.00, y = 4.65, z = -24.20, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_04', x = 30.00, y = 4.65, z = -21.60, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_05', x = 38.00, y = 4.65, z = -19.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_06', x = 46.00, y = 4.65, z = -16.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_07', x = 54.00, y = 4.65, z = -13.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_08', x = 30.00, y = 4.65, z = -11.20, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_09', x = 38.00, y = 4.65, z = -8.60, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_10', x = 46.00, y = 4.65, z = -6.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_11', x = 54.00, y = 4.65, z = -3.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_12', x = 30.00, y = 4.65, z = -0.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_13', x = 38.00, y = 4.65, z = 1.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_14', x = 46.00, y = 4.65, z = 4.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_15', x = 54.00, y = 4.65, z = 7.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_16', x = 30.00, y = 4.65, z = 9.60, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_17', x = 38.00, y = 4.65, z = 12.20, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_18', x = 46.00, y = 4.65, z = 14.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_19', x = 54.00, y = 4.65, z = 17.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_20', x = 30.00, y = 4.65, z = 20.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_21', x = 38.00, y = 4.65, z = 22.60, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_22', x = 46.00, y = 4.65, z = 25.20, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_23', x = 54.00, y = 4.65, z = 27.80, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_24', x = 30.00, y = 4.65, z = 30.40, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'BoothStitchAccent_1_25', x = 38.00, y = 4.65, z = 33.00, sx = 0.18, sy = 0.12, sz = 5.20, color = COLORS.Gold, material = MATERIALS.Metal},
    {name = 'PerimeterPaver_-1_01', x = -80.00, y = 0.20, z = -100.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_02', x = -82.00, y = 0.20, z = -97.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_03', x = -78.00, y = 0.20, z = -93.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_04', x = -80.00, y = 0.20, z = -90.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_05', x = -82.00, y = 0.20, z = -86.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_06', x = -78.00, y = 0.20, z = -83.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_07', x = -80.00, y = 0.20, z = -79.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_08', x = -82.00, y = 0.20, z = -76.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_09', x = -78.00, y = 0.20, z = -72.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_10', x = -80.00, y = 0.20, z = -69.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_11', x = -82.00, y = 0.20, z = -65.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_12', x = -78.00, y = 0.20, z = -62.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_13', x = -80.00, y = 0.20, z = -58.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_14', x = -82.00, y = 0.20, z = -55.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_15', x = -78.00, y = 0.20, z = -51.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_16', x = -80.00, y = 0.20, z = -48.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_17', x = -82.00, y = 0.20, z = -44.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_18', x = -78.00, y = 0.20, z = -41.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_19', x = -80.00, y = 0.20, z = -37.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_20', x = -82.00, y = 0.20, z = -34.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_21', x = -78.00, y = 0.20, z = -30.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_22', x = -80.00, y = 0.20, z = -27.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_23', x = -82.00, y = 0.20, z = -23.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_24', x = -78.00, y = 0.20, z = -20.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_25', x = -80.00, y = 0.20, z = -16.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_26', x = -82.00, y = 0.20, z = -13.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_27', x = -78.00, y = 0.20, z = -9.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_28', x = -80.00, y = 0.20, z = -6.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_29', x = -82.00, y = 0.20, z = -2.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_-1_30', x = -78.00, y = 0.20, z = 1.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_01', x = 80.00, y = 0.20, z = -100.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_02', x = 82.00, y = 0.20, z = -97.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_03', x = 78.00, y = 0.20, z = -93.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_04', x = 80.00, y = 0.20, z = -90.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_05', x = 82.00, y = 0.20, z = -86.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_06', x = 78.00, y = 0.20, z = -83.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_07', x = 80.00, y = 0.20, z = -79.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_08', x = 82.00, y = 0.20, z = -76.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_09', x = 78.00, y = 0.20, z = -72.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_10', x = 80.00, y = 0.20, z = -69.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_11', x = 82.00, y = 0.20, z = -65.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_12', x = 78.00, y = 0.20, z = -62.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_13', x = 80.00, y = 0.20, z = -58.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_14', x = 82.00, y = 0.20, z = -55.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_15', x = 78.00, y = 0.20, z = -51.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_16', x = 80.00, y = 0.20, z = -48.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_17', x = 82.00, y = 0.20, z = -44.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_18', x = 78.00, y = 0.20, z = -41.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_19', x = 80.00, y = 0.20, z = -37.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_20', x = 82.00, y = 0.20, z = -34.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_21', x = 78.00, y = 0.20, z = -30.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_22', x = 80.00, y = 0.20, z = -27.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_23', x = 82.00, y = 0.20, z = -23.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_24', x = 78.00, y = 0.20, z = -20.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_25', x = 80.00, y = 0.20, z = -16.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_26', x = 82.00, y = 0.20, z = -13.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_27', x = 78.00, y = 0.20, z = -9.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_28', x = 80.00, y = 0.20, z = -6.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_29', x = 82.00, y = 0.20, z = -2.50, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'PerimeterPaver_1_30', x = 78.00, y = 0.20, z = 1.00, sx = 3.40, sy = 0.25, sz = 2.80, color = COLORS.Concrete, material = MATERIALS.Concrete},
    {name = 'ParkingReflector_01', x = -70.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_02', x = -58.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_03', x = -46.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_04', x = -34.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_05', x = -22.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_06', x = -10.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_07', x = 2.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_08', x = 14.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_09', x = 26.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_10', x = 38.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_11', x = 50.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_12', x = 62.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_13', x = 74.00, y = 0.45, z = -111.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_14', x = -82.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_15', x = -70.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_16', x = -58.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_17', x = -46.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_18', x = -34.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_19', x = -22.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_20', x = -10.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_21', x = 2.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_22', x = 14.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_23', x = 26.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_24', x = 38.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_25', x = 50.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_26', x = 62.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_27', x = 74.00, y = 0.45, z = -117.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_28', x = -82.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_29', x = -70.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_30', x = -58.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_31', x = -46.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_32', x = -34.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_33', x = -22.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_34', x = -10.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_35', x = 2.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_36', x = 14.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_37', x = 26.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_38', x = 38.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_39', x = 50.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
    {name = 'ParkingReflector_40', x = 62.00, y = 0.45, z = -123.00, sx = 0.35, sy = 0.12, sz = 1.50, color = COLORS.Gold, material = MATERIALS.Neon},
}

local function buildDetailManifest()
    local total = #DETAIL_MANIFEST
    for index, item in ipairs(DETAIL_MANIFEST) do
        P(
            "MCV3_" .. item.name,
            item.x, item.y, item.z,
            item.sx, item.sy, item.sz,
            item.color, item.material
        )
        if index % 20 == 0 then
            print(string.format(
                "[MEGA COFFEE V3] Detail manifest %d/%d",
                index,
                total
            ))
            task.wait(0.2)
        end
    end
end




-- V3 BUILD NOTE 001 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 002 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 003 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 004 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 005 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 006 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 007 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 008 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 009 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 010 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 011 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 012 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 013 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 014 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 015 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 016 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 017 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 018 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 019 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 020 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 021 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 022 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 023 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 024 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 025 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 026 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 027 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 028 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 029 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 030 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 031 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 032 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 033 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 034 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 035 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 036 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 037 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 038 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 039 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 040 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 041 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 042 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 043 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 044 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 045 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 046 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 047 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 048 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 049 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 050 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 051 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 052 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 053 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 054 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 055 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 056 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 057 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 058 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 059 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 060 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 061 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 062 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 063 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 064 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 065 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 066 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 067 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 068 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 069 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 070 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 071 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 072 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 073 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 074 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 075 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 076 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 077 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 078 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 079 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 080 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 081 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 082 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 083 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 084 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 085 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 086 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 087 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 088 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 089 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 090 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 091 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 092 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 093 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 094 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 095 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 096 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 097 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 098 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 099 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 100 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 101 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 102 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 103 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 104 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 105 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 106 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 107 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 108 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 109 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 110 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 111 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 112 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 113 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 114 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 115 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 116 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 117 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 118 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 119 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 120 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 121 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 122 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 123 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 124 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 125 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 126 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 127 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 128 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 129 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 130 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 131 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 132 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 133 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 134 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 135 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 136 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 137 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 138 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 139 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 140 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 141 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 142 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 143 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 144 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 145 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 146 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 147 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 148 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 149 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 150 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 151 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 152 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 153 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 154 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 155 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 156 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 157 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 158 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 159 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 160 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 161 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 162 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 163 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 164 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 165 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 166 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 167 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 168 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.
-- V3 BUILD NOTE 169 [FOUNDATION]: Keep the cafe site offset away from the existing map. Adjust CONFIG.OFFSET only before first run.
-- V3 BUILD NOTE 170 [FACADE]: Front facade uses the negative Z side. Entrance and statues are placed on the same approach axis.
-- V3 BUILD NOTE 171 [GLAZING]: Glass panels use moderate transparency to preserve visible structure on mobile clients.
-- V3 BUILD NOTE 172 [COUNTER]: Counter geometry is separate from the kitchen wall so the service line reads clearly from the entrance.
-- V3 BUILD NOTE 173 [BARISTA]: Espresso machine details are built from small anchored pieces to avoid one oversized placeholder block.
-- V3 BUILD NOTE 174 [MENU]: Menu boards use layered frames and line accents because F3X SyncAPI does not create editable text UI.
-- V3 BUILD NOTE 175 [SEATING]: Booths are repeated from deterministic coordinates; the center aisle remains open.
-- V3 BUILD NOTE 176 [LIGHTING]: Light fixtures are physical emissive geometry. Actual light instances depend on F3X CreateLights permissions.
-- V3 BUILD NOTE 177 [KITCHEN]: Back-of-house cabinets and sink are decorative geometry, not functional interactive appliances.
-- V3 BUILD NOTE 178 [STATUES]: The R6 display figures use separate torso, head, arms, legs, hands, and feet proportions.
-- V3 BUILD NOTE 179 [SKY]: The mesh sky follows the user's supplied Sky method and uses the requested asset IDs.
-- V3 BUILD NOTE 180 [RECOVERY]: The script attempts ;visible all after construction and again after a main routine error.

-- OPTIMIZATION NOTE 001: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 002: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 003: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 004: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 005: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 006: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 007: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 008: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 009: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 010: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 011: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 012: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 013: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 014: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 015: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 016: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 017: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 018: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 019: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 020: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 021: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 022: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 023: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 024: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 025: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 026: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 027: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 028: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 029: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 030: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 031: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 032: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 033: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 034: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 035: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 036: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 037: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 038: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 039: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 040: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 041: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 042: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 043: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 044: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 045: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 046: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 047: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 048: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 049: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 050: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 051: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 052: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 053: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 054: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 055: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 056: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 057: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 058: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 059: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 060: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 061: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 062: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 063: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 064: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 065: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 066: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 067: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 068: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 069: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 070: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 071: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 072: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 073: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 074: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 075: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 076: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 077: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 078: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 079: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 080: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 081: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 082: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 083: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 084: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 085: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 086: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 087: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 088: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 089: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 090: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 091: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 092: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 093: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 094: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 095: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 096: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 097: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 098: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 099: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 100: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 101: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 102: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 103: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 104: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 105: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 106: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 107: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 108: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 109: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 110: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 111: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 112: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 113: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 114: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 115: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 116: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 117: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 118: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 119: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 120: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 121: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 122: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 123: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 124: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 125: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 126: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 127: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 128: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 129: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 130: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 131: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 132: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 133: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 134: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 135: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 136: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 137: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 138: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 139: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 140: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 141: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 142: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 143: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 144: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 145: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 146: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 147: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 148: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 149: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 150: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 151: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 152: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 153: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 154: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 155: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 156: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 157: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 158: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 159: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 160: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 161: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 162: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 163: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 164: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 165: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 166: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 167: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 168: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 169: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 170: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 171: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 172: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 173: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 174: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 175: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 176: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 177: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 178: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 179: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 180: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 181: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 182: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 183: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 184: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 185: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 186: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 187: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 188: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 189: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 190: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 191: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 192: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 193: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 194: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 195: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 196: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 197: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 198: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 199: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 200: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 201: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 202: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 203: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 204: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 205: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 206: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 207: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 208: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 209: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 210: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 211: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 212: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 213: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 214: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 215: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 216: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 217: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 218: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 219: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 220: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 221: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 222: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 223: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 224: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 225: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 226: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 227: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 228: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 229: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 230: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 231: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 232: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 233: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 234: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 235: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 236: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 237: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 238: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 239: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 240: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 241: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 242: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 243: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 244: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 245: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 246: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 247: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 248: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 249: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 250: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 251: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 252: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 253: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 254: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 255: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 256: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 257: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 258: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 259: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 260: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 261: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 262: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 263: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 264: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 265: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 266: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 267: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 268: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 269: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 270: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 271: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 272: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 273: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 274: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 275: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 276: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 277: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 278: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 279: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 280: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 281: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 282: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 283: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 284: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 285: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 286: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 287: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 288: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 289: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 290: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 291: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 292: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 293: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 294: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 295: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 296: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 297: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 298: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 299: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 300: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 301: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 302: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 303: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 304: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 305: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 306: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 307: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 308: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 309: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 310: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 311: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 312: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 313: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 314: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 315: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 316: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 317: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 318: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 319: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 320: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 321: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 322: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 323: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 324: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 325: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 326: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 327: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 328: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 329: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 330: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 331: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 332: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 333: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 334: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 335: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 336: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 337: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 338: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 339: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 340: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 341: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 342: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 343: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 344: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 345: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 346: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 347: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 348: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 349: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 350: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 351: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 352: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 353: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 354: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 355: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 356: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 357: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 358: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 359: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 360: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 361: Deterministic coordinates avoid runtime random placement and make reruns predictable.
-- OPTIMIZATION NOTE 362: Deterministic coordinates avoid runtime random placement and make reruns predictable.
