-- MEGA COFFEE | Auto Builder
-- Install as a Script in ServerScriptService in YOUR Roblox Studio experience.
-- Run once in Studio. The build is created around CONFIG.Origin.
-- Requires Roblox Studio/server execution; this is not an Android-client executor script.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CONFIG = {
    Origin = Vector3.new(0, 0, 0), -- Change this to move the whole build.
    BuildName = "MEGA_COFFEE_AUTO_BUILD",
    StatueHeight = 25, -- studs, measured from pedestal top to avatar head
    Usernames = {
        "UnethicalNetworks730",
        "1x1x1x1x1x1x1x1x1gof",
    },
}

-- Remove the previous copy so rerunning the script does not duplicate the build.
local previous = Workspace:FindFirstChild(CONFIG.BuildName)
if previous then
    previous:Destroy()
end

local build = Instance.new("Model")
build.Name = CONFIG.BuildName
build.Parent = Workspace

local function part(name, size, cf, color, material, parent)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = cf
    p.Anchored = true
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Color = color or Color3.fromRGB(70, 70, 70)
    p.Material = material or Enum.Material.SmoothPlastic
    p.Parent = parent or build
    return p
end

local function textOnFace(target, face, title, body, color)
    local gui = Instance.new("SurfaceGui")
    gui.Name = "SignGui"
    gui.Face = face
    gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud = 45
    gui.Parent = target

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromScale(1, 1)
    frame.BackgroundColor3 = Color3.fromRGB(25, 24, 22)
    frame.BackgroundTransparency = 0.08
    frame.Parent = gui

    local top = Instance.new("TextLabel")
    top.BackgroundTransparency = 1
    top.Size = UDim2.fromScale(0.94, 0.43)
    top.Position = UDim2.fromScale(0.03, 0.04)
    top.Font = Enum.Font.GothamBlack
    top.Text = title
    top.TextScaled = true
    top.TextColor3 = color or Color3.fromRGB(238, 178, 92)
    top.Parent = frame

    local lower = Instance.new("TextLabel")
    lower.BackgroundTransparency = 1
    lower.Size = UDim2.fromScale(0.92, 0.48)
    lower.Position = UDim2.fromScale(0.04, 0.48)
    lower.Font = Enum.Font.GothamMedium
    lower.Text = body
    lower.TextWrapped = true
    lower.TextScaled = true
    lower.TextColor3 = Color3.fromRGB(255, 255, 255)
    lower.Parent = frame
end

local O = CONFIG.Origin
local function cf(x, y, z, yaw)
    return CFrame.new(O + Vector3.new(x, y, z)) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

-- Site and floor
part("Foundation", Vector3.new(92, 1, 76), cf(0, -0.5, -4), Color3.fromRGB(45, 45, 45), Enum.Material.Concrete)
part("FrontWalkway", Vector3.new(92, 0.35, 18), cf(0, 0.18, -49), Color3.fromRGB(165, 159, 148), Enum.Material.Concrete)
part("CafeFloor", Vector3.new(66, 1, 42), cf(0, 0.5, 0), Color3.fromRGB(218, 207, 187), Enum.Material.WoodPlanks)

-- Main cafe shell: front is toward negative Z.
part("BackWall", Vector3.new(66, 18, 1), cf(0, 9.5, 21), Color3.fromRGB(48, 42, 36), Enum.Material.Brick)
part("LeftWall", Vector3.new(1, 18, 42), cf(-33, 9.5, 0), Color3.fromRGB(48, 42, 36), Enum.Material.Brick)
part("RightWall", Vector3.new(1, 18, 42), cf(33, 9.5, 0), Color3.fromRGB(48, 42, 36), Enum.Material.Brick)
part("Roof", Vector3.new(68, 1.2, 44), cf(0, 18.8, 0), Color3.fromRGB(35, 35, 35), Enum.Material.Metal)

-- Warm wood fascia and front glazing, with a clear central doorway.
part("FrontHeader", Vector3.new(66, 3, 1.2), cf(0, 17.2, -21), Color3.fromRGB(80, 48, 29), Enum.Material.Wood)
part("FrontLeftPier", Vector3.new(2, 14, 1.2), cf(-32, 8.5, -21), Color3.fromRGB(65, 48, 37), Enum.Material.Wood)
part("FrontRightPier", Vector3.new(2, 14, 1.2), cf(32, 8.5, -21), Color3.fromRGB(65, 48, 37), Enum.Material.Wood)
part("LeftGlass", Vector3.new(27, 13, 0.35), cf(-17, 8.5, -21.15), Color3.fromRGB(133, 190, 202), Enum.Material.Glass)
part("RightGlass", Vector3.new(27, 13, 0.35), cf(17, 8.5, -21.15), Color3.fromRGB(133, 190, 202), Enum.Material.Glass)
part("DoorFrameLeft", Vector3.new(0.5, 12, 0.7), cf(-3.1, 6.5, -21), Color3.fromRGB(37, 31, 27), Enum.Material.Metal)
part("DoorFrameRight", Vector3.new(0.5, 12, 0.7), cf(3.1, 6.5, -21), Color3.fromRGB(37, 31, 27), Enum.Material.Metal)
part("DoorTop", Vector3.new(6.7, 0.5, 0.7), cf(0, 12.5, -21), Color3.fromRGB(37, 31, 27), Enum.Material.Metal)
part("DoorGlass", Vector3.new(5.8, 11.5, 0.2), cf(0, 6.5, -21.2), Color3.fromRGB(111, 174, 190), Enum.Material.Glass)
part("DoorHandle", Vector3.new(0.18, 2, 0.18), cf(2.25, 6.2, -21.55), Color3.fromRGB(220, 180, 100), Enum.Material.Metal)

-- Brand sign
local brand = part("MEGA_COFFEE_Sign", Vector3.new(28, 4.2, 0.6), cf(0, 15.1, -21.9), Color3.fromRGB(28, 25, 22), Enum.Material.SmoothPlastic)
textOnFace(brand, Enum.NormalId.Front, "MEGA COFFEE", "FRESH COFFEE  •  GOOD VIBES", Color3.fromRGB(238, 178, 92))

-- Interior counter, menu boards, seating, lights
part("ServiceCounter", Vector3.new(25, 3.2, 4), cf(0, 2.1, 9), Color3.fromRGB(94, 58, 36), Enum.Material.Wood)
part("CounterTop", Vector3.new(26, 0.45, 4.4), cf(0, 3.9, 9), Color3.fromRGB(48, 43, 39), Enum.Material.Marble)
for i = -1, 1 do
    local menu = part("MenuBoard", Vector3.new(7, 4, 0.35), cf(i * 8, 14.2, 20.25), Color3.fromRGB(29, 27, 25), Enum.Material.SmoothPlastic)
    textOnFace(menu, Enum.NormalId.Front, "COFFEE", "LATTE  •  MOCHA\nCAPPUCCINO  •  TEA", Color3.fromRGB(238, 178, 92))
end

local function tableSet(x, z)
    part("CafeTableTop", Vector3.new(7, 0.45, 7), cf(x, 3, z), Color3.fromRGB(116, 75, 48), Enum.Material.Wood)
    part("CafeTableBase", Vector3.new(0.8, 2.5, 0.8), cf(x, 1.5, z), Color3.fromRGB(45, 43, 40), Enum.Material.Metal)
    for _, dx in ipairs({-4.7, 4.7}) do
        part("CafeChairSeat", Vector3.new(3.2, 0.5, 3.2), cf(x + dx, 2.2, z), Color3.fromRGB(65, 48, 38), Enum.Material.Wood)
        part("CafeChairBack", Vector3.new(3.2, 3, 0.45), cf(x + dx, 3.7, z + 1.35), Color3.fromRGB(65, 48, 38), Enum.Material.Wood)
    end
end
tableSet(-20, -5)
tableSet(20, -5)
tableSet(-20, 10)
tableSet(20, 10)

for _, x in ipairs({-22, -11, 0, 11, 22}) do
    local lamp = part("CeilingLamp", Vector3.new(1.2, 0.35, 1.2), cf(x, 17.8, -4), Color3.fromRGB(255, 220, 160), Enum.Material.Neon)
    local light = Instance.new("PointLight")
    light.Color = Color3.fromRGB(255, 211, 151)
    light.Brightness = 1.4
    light.Range = 22
    light.Parent = lamp
end

-- Statue plinths and welcome sign. Statues are positioned to flank the entrance.
local function makePedestal(x, label)
    part(label .. "_Pedestal", Vector3.new(11, 2, 11), cf(x, 1.5, -42), Color3.fromRGB(49, 48, 47), Enum.Material.Granite)
    part(label .. "_GoldTrim", Vector3.new(11.3, 0.25, 11.3), cf(x, 2.65, -42), Color3.fromRGB(204, 153, 73), Enum.Material.Metal)
end
makePedestal(-24, "LeftStatue")
makePedestal(24, "RightStatue")

local welcome = part("RealmWelcomeSign", Vector3.new(18, 7, 0.8), cf(0, 5.8, -43), Color3.fromRGB(27, 25, 23), Enum.Material.SmoothPlastic)
textOnFace(welcome, Enum.NormalId.Front, "WELCOME!", "Hey bro, you've been teleported to\nUnethicalNetworks730's realm.\nEnjoy your stay!", Color3.fromRGB(238, 178, 92))

local function anchorModel(model)
    for _, descendant in ipairs(model:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Anchored = true
            descendant.CanCollide = true
        elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
            descendant:Destroy()
        end
    end
end

local function createStatue(username, x, pedestalTopY)
    local ok, userIdOrError = pcall(function()
        return Players:GetUserIdFromNameAsync(username)
    end)
    if not ok then
        warn("[MEGA COFFEE] Could not find Roblox user " .. username .. ": " .. tostring(userIdOrError))
        return
    end

    local descOk, descriptionOrError = pcall(function()
        return Players:GetHumanoidDescriptionFromUserIdAsync(userIdOrError)
    end)
    if not descOk then
        warn("[MEGA COFFEE] Could not load avatar description for " .. username .. ": " .. tostring(descriptionOrError))
        return
    end

    local modelOk, modelOrError = pcall(function()
        return Players:CreateHumanoidModelFromDescriptionAsync(descriptionOrError, Enum.HumanoidRigType.R15)
    end)
    if not modelOk then
        warn("[MEGA COFFEE] Could not create avatar model for " .. username .. ": " .. tostring(modelOrError))
        return
    end

    local avatar = modelOrError
    avatar.Name = username .. "_25_Stud_Statue"
    avatar.Parent = build

    local humanoid = avatar:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        humanoid.AutoRotate = false
        humanoid.BreakJointsOnDeath = false
    end

    -- Face toward the cafe/front approach (-Z). Scale the complete avatar to 25 studs tall.
    avatar:PivotTo(CFrame.new(O + Vector3.new(x, pedestalTopY, -42)))
    local _, initialSize = avatar:GetBoundingBox()
    if initialSize.Y <= 0 then
        avatar:Destroy()
        warn("[MEGA COFFEE] Avatar has an invalid bounding-box height: " .. username)
        return
    end
    avatar:ScaleTo(CONFIG.StatueHeight / initialSize.Y)

    -- Re-seat the scaled avatar so its feet sit exactly on the pedestal.
    local boxCFrame, boxSize = avatar:GetBoundingBox()
    local bottomY = boxCFrame.Position.Y - boxSize.Y / 2
    avatar:PivotTo(avatar:GetPivot() + Vector3.new(0, pedestalTopY - bottomY, 0))
    anchorModel(avatar)
end

createStatue(CONFIG.Usernames[1], -24, O.Y + 2.78)
createStatue(CONFIG.Usernames[2], 24, O.Y + 2.78)

print("[MEGA COFFEE] Build created. Check Output for avatar-loading warnings.")
print("[MEGA COFFEE] If the avatars do not load, verify the usernames and retry in Studio with internet access.")
