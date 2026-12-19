if getgenv and getgenv()._AA_Cleanup then
    pcall(getgenv()._AA_Cleanup)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer

local Files = ReplicatedStorage:WaitForChild("Files")
local Shared = Files:WaitForChild("Shared")
local Client = Files:WaitForChild("Client")

local AbilityManager = require(Shared.Managers.AbilityManager)
local CombatUtility = require(Shared.Utility.CombatUtility)
local CharacterUtility = require(Shared.Utility.CharacterUtility)
local StatusEffectUtility = require(Shared.Utility.StatusEffectUtility)
local CombatController = require(Client.Controllers.CombatController)
local Jolt = require(Shared.Components.Jolt)
local JoltClient = require(Shared.Components.Jolt.Client)

local env = getgenv and getgenv() or _G
env._AA_Orig = env._AA_Orig or {
    StartSkill = AbilityManager.StartSkill,
    UseM1 = CombatController.UseM1,
    JoltInvoke = JoltClient.Invoke,
    JoltFire = JoltClient.Fire,
}
local ORIG = env._AA_Orig

local Config = {
    SpellAim = true,
    TargetMode = "Smart",
    PingPredict = true,
    AutoPunch = false,
    PrePunchLead = 0.16,
    ManualM1Aim = true,
    M1Smoothness = 0.0,
    AutoDash = true,
    AutoJump = true,
    MaxSpellRange = 175,
    ManualM1Range = 22,
}

local TARGET_MODES = { "Nearest", "LookVector", "Crosshair", "Smart" }

local SKIP_SKILLS = {
    ["Water Step"] = true,
    ["Cursed TP"] = true,
    ["Lightning TP"] = true,
    ["Space Outlaw Flashstep"] = true,
    ["Nature Teleport"] = true,
    ["Monkey Teleport"] = true,
    ["Astral Teleport"] = true,
    ["Retro Jump"] = true,
    ["Lightning Power Up"] = true,
    ["Red Lightning Power Up"] = true,
    ["Sea Rage"] = true,
    ["Ultra Power"] = true,
    ["Slimed"] = true,
    ["Knight Block"] = true,
    ["Reaper Aura"] = true,
    ["Solidify"] = true,
    ["Fire Rage"] = true,
    ["Smoke Bomb"] = true,
    ["NecroAfterImage"] = true,
}

local ESCAPE_DASH_SKILLS = {
    ["Cursed TP"] = true,
    ["Lightning TP"] = true,
    ["Space Outlaw Flashstep"] = true,
    ["Nature Teleport"] = true,
    ["Monkey Teleport"] = true,
    ["Astral Teleport"] = true,
    ["Water Step"] = true,
    ["Kinetic Dash"] = true,
    ["Retro Jump"] = true,
}

local SKILL_PROFILES = {
    ["Reaper Grab"]          = { Type = "ReaperHook", Range = 150 },
    ["Meteor Summon"]        = { Type = "GroundAOE", AttackTime = 0.43, FallTime = 0.5, Range = 35 },
    ["Heavenly Strikes"]     = { Type = "SkyBarrage", AttackTime = 1.4, Duration = 0.5, Speed = 160, FlyY = 15, Range = 160 },
    ["Laser Eyes"]           = { Type = "BeamStream", AttackTime = 0.75, Duration = 1.15, FlyY = 20, Range = 85 },
    ["Retro Fireball"]       = { Type = "AirProjectile", AttackTime = 0.42, Speed = 80, GravityScalar = 0.15, DirAddY = 0.1 },

    ["Elemental Fireball"]   = { Type = "MultiProjectile", Timings = { 0.53, 1.17 }, Speed = 80, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Trinity Burst"]        = { Type = "Trinity", ProjTimings = { 0.43, 0.94 }, BeamTime = 1.63, Speed = 80, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Bow Spam"]             = { Type = "MultiShot", Timings = { 0.37, 0.72, 1.13 }, Extra = 0.18 },
    ["Spam Shot"]            = { Type = "MultiShot", Timings = { 1.02, 1.18, 1.38, 1.5, 1.7, 1.83, 1.97, 2.07, 2.18, 2.3 }, Extra = 0.15 },

    ["Fireball"]             = { Type = "Projectile", AttackTime = 0.4, Speed = 80, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Blue Fireball"]        = { Type = "Projectile", AttackTime = 0.4, Speed = 80, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Slime Ball"]           = { Type = "Projectile", AttackTime = 0.4, Speed = 80, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Shadow Ball"]          = { Type = "Projectile", AttackTime = 1.2, Speed = 80, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Cursed Rain"]          = { Type = "Projectile", AttackTime = 0.5, Speed = 80, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Rock Smash"]           = { Type = "Projectile", AttackTime = 0.3, Speed = 80, GravityScalar = 0.05, DirAddY = 0.05 },
    ["Ice Spear Throw"]      = { Type = "Projectile", AttackTime = 0.7, Speed = 95, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Pirate_Cannon"]        = { Type = "Projectile", AttackTime = 1.1, Speed = 70, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Bomb"]                 = { Type = "Projectile", AttackTime = 0.65, Speed = 80, GravityScalar = 1.0, DirAddY = 2.0 },
    ["Heavenly Chain"]       = { Type = "Projectile", AttackTime = 0.7, Speed = 120, GravityScalar = 0.2, DirAddY = 0.06 },
    ["Energy Fusion Strike"] = { Type = "Projectile", AttackTime = 1.4, Speed = 70, GravityScalar = 0.15, DirAddY = 0.1 },
    ["Reaper Slash"]         = { Type = "Projectile", AttackTime = 0.45, Speed = 120, GravityScalar = 0, DirAddY = 0 },
    ["Cursed Wave"]          = { Type = "Projectile", AttackTime = 0.65, Speed = 120, GravityScalar = 0, DirAddY = 0 },
    ["Trident Slash"]        = { Type = "Projectile", AttackTime = 1.1, Speed = 120, GravityScalar = 0, DirAddY = 0 },
    ["Purple Singularity"]   = { Type = "Projectile", AttackTime = 2.9, Speed = 208.3, GravityScalar = 0, DirAddY = 0, Range = 240 },

    ["King Lunge"]           = { Type = "Dash", AttackTime = 0.5, Duration = 1.4, Speed = 100 },
    ["Brawler Charge"]       = { Type = "Dash", AttackTime = 0.4, Duration = 2.5, Speed = 55 },
    ["Horseman_Horse"]       = { Type = "Dash", AttackTime = 0.4, Duration = 2.5, Speed = 65 },
    ["Ice Slide"]            = { Type = "Dash", AttackTime = 0.25, Duration = 1.53, Speed = 75 },
    ["Sword Strike"]         = { Type = "Dash", AttackTime = 0.55, Duration = 0.5, Speed = 90 },
    ["Flame Slam"]           = { Type = "Dash", AttackTime = 1.08, Duration = 1.0, Speed = 75 },
    ["Kinetic Dash"]         = { Type = "Hitscan", AttackTime = 0.75, Extra = 0.25 },

    ["Big Beam"]             = { Type = "Hitscan", AttackTime = 1.18, Range = 55 },
    ["Gun Beam"]             = { Type = "Hitscan", AttackTime = 1.18, Range = 60 },
    ["Red Blast"]            = { Type = "Hitscan", AttackTime = 1.18, Range = 40 },
    ["Vortex Pull"]          = { Type = "Hitscan", AttackTime = 1.0, Range = 38 },
    ["Energy Beam"]          = { Type = "Hitscan", AttackTime = 0.8, Duration = 1.2, Range = 75 },
    ["HorsemanBeam"]         = { Type = "Hitscan", AttackTime = 0.7, Duration = 1.2, Range = 75 },
    ["Freeze"]               = { Type = "Hitscan", AttackTime = 0.45, Range = 42 },
    ["Phychic Slam"]         = { Type = "Hitscan", AttackTime = 0.5, Range = 30 },
    ["Wind Tornado"]         = { Type = "Hitscan", AttackTime = 0.0, Extra = 0.2 },

    ["Punch Barrage"]        = { Type = "Hitscan", AttackTime = 0.2, Duration = 1.2, Range = 20 },
    ["Claw Barrage"]         = { Type = "Hitscan", AttackTime = 0.33, Duration = 1.0, Range = 20 },
    ["Sword Slices"]         = { Type = "Hitscan", AttackTime = 0.48, Duration = 0.8, Range = 24 },
    ["HorsemanSlice"]        = { Type = "Hitscan", AttackTime = 0.9, Duration = 0.5, Range = 28 },
    ["One Shot Punch"]       = { Type = "Hitscan", AttackTime = 1.6, Range = 25 },
    ["Shadow Slam"]          = { Type = "Hitscan", AttackTime = 2.58, Range = 35 },
    ["Monkey_Slam"]          = { Type = "Hitscan", AttackTime = 1.5, Range = 35 },
}

local ANIM_THREATS = {
    [97013163977140]  = { Name = "Big Beam",         Action = "Dash", Shape = "Box",    Atk = 1.18, Offset = CFrame.new(0, 0, -21), Size = Vector3.new(11, 11, 44) },
    [73876199484926]  = { Name = "Red Blast",        Action = "Dash", Shape = "Box",    Atk = 1.18, Offset = CFrame.new(0, 0, -15), Size = Vector3.new(16, 15, 32) },
    [102012596005212] = { Name = "Vortex Pull",      Action = "Dash", Shape = "Box",    Atk = 1.00, Offset = CFrame.new(0, 0, -15), Size = Vector3.new(16, 15, 32) },
    [82144097729474]  = { Name = "Phychic Slam",     Action = "Dash", Shape = "Box",    Atk = 0.50, Offset = CFrame.new(0, 0, -12), Size = Vector3.new(16, 15, 25) },
    [124527008087221] = { Name = "Freeze",           Action = "Dash", Shape = "Box",    Atk = 0.45, Offset = CFrame.new(0, 0, -18), Size = Vector3.new(34, 15, 38) },
    [137271290546025] = { Name = "One Shot Punch",   Action = "Dash", Shape = "Box",    Atk = 1.60, Offset = CFrame.new(0, 0, -10), Size = Vector3.new(14, 14, 24) },
    [118746701233443] = { Name = "Super Punch",      Action = "Dash", Shape = "Box",    Atk = 0.72, Offset = CFrame.new(0, 0, -10), Size = Vector3.new(13, 12, 22) },
    [121337565897723] = { Name = "Gun Beam",         Action = "Dash", Shape = "Box",    Atk = 1.18, Offset = CFrame.new(0, 0, -24), Size = Vector3.new(11, 11, 50) },
    [123303769306290] = { Name = "Energy Beam",      Action = "Dash", Shape = "Box",    Atk = 0.80, Offset = CFrame.new(0, 0, -28), Size = Vector3.new(13, 13, 58) },
    [111493837581001] = { Name = "HorsemanBeam",     Action = "Dash", Shape = "Box",    Atk = 0.70, Offset = CFrame.new(0, 0, -28), Size = Vector3.new(13, 13, 58) },
    [129047189035868] = { Name = "Shadow Slam",      Action = "Dash", Shape = "Sphere", Atk = 2.58, Radius = 28 },
    [85086924787873]  = { Name = "Monkey Slam",      Action = "Dash", Shape = "Sphere", Atk = 1.50, Radius = 26 },
    [99731107122712]  = { Name = "Brawler Downslam", Action = "Dash", Shape = "Sphere", Atk = 1.25, Radius = 22 },
    [121135392789982] = { Name = "Explosion Slam",   Action = "Dash", Shape = "Sphere", Atk = 0.70, Radius = 24 },
    [136006830221508] = { Name = "Water Explosion",  Action = "Dash", Shape = "Sphere", Atk = 0.70, Radius = 24 },
    [105139106029788] = { Name = "Flame Slam",       Action = "Dash", Shape = "Sphere", Atk = 1.08, Radius = 24 },
    [130411055609449] = { Name = "Lightning Strike", Action = "Dash", Shape = "Box",    Atk = 0.41, Offset = CFrame.new(0, 0, -14), Size = Vector3.new(14, 16, 30) },
    [133192928507361] = { Name = "Vampire Drain",    Action = "Dash", Shape = "Box",    Atk = 0.80, Offset = CFrame.new(0, 0, -7),  Size = Vector3.new(10, 10, 16) },
    [102240098396771] = { Name = "Soul Drain",       Action = "Dash", Shape = "Sphere", Atk = 0.77, Radius = 20 },
    [109098338068739] = { Name = "Wind Tornado",     Action = "Dash", Shape = "Box",    Atk = 0.25, Offset = CFrame.new(0, 0, -16), Size = Vector3.new(16, 16, 34) },

    [119795835865434] = { Name = "King Lunge",       Action = "Jump", Shape = "Lunge",  Atk = 0.50, Dur = 1.40, Range = 17 },
    [106337161794384] = { Name = "Ice Slide",        Action = "Jump", Shape = "Lunge",  Atk = 0.25, Dur = 1.53, Range = 16 },
    [131249953863938] = { Name = "Brawler Charge",   Action = "Jump", Shape = "Lunge",  Atk = 0.40, Dur = 2.50, Range = 16 },
    [128592167949066] = { Name = "Horseman Horse",   Action = "Jump", Shape = "Lunge",  Atk = 0.40, Dur = 2.50, Range = 17 },
    [117946130609244] = { Name = "Flame Leg Slam",   Action = "Jump", Shape = "Sphere", Atk = 0.50, Radius = 18 },
    [89248521467616]  = { Name = "Wind Push",        Action = "Jump", Shape = "Box",    Atk = 0.40, Offset = CFrame.new(0, 0, -9),  Size = Vector3.new(12, 8, 18) },
    [126438140957449] = { Name = "Kinetic Punch",    Action = "Jump", Shape = "Box",    Atk = 0.63, Offset = CFrame.new(0, 0, -9),  Size = Vector3.new(10, 8, 18) },
    [115254836318204] = { Name = "Kinetic Kick",     Action = "Jump", Shape = "Box",    Atk = 0.73, Offset = CFrame.new(0, 0, -9),  Size = Vector3.new(10, 8, 18) },
    [80745290253426]  = { Name = "Knight Cut",       Action = "Jump", Shape = "Box",    Atk = 0.70, Offset = CFrame.new(0, 0, -9),  Size = Vector3.new(12, 8, 18) },
    [105670942034665] = { Name = "Sword Strike",     Action = "Jump", Shape = "Box",    Atk = 0.55, Offset = CFrame.new(0, 0, -10), Size = Vector3.new(10, 8, 22) },
    [134162504649021] = { Name = "Big Slash",        Action = "Jump", Shape = "Box",    Atk = 0.45, Offset = CFrame.new(0, 0, -14), Size = Vector3.new(14, 8, 28) },
    [128663703943087] = { Name = "Trident Slash",    Action = "Jump", Shape = "Box",    Atk = 1.10, Offset = CFrame.new(0, 0, -24), Size = Vector3.new(12, 8, 50) },
    [110597858362747] = { Name = "Reaper Slash",     Action = "Jump", Shape = "Box",    Atk = 0.45, Offset = CFrame.new(0, 0, -22), Size = Vector3.new(12, 8, 46) },
    [101161556422225] = { Name = "Horseman Slice",   Action = "Jump", Shape = "Box",    Atk = 0.90, Offset = CFrame.new(0, 0, -12), Size = Vector3.new(14, 9, 26) },
    [92088495816158]  = { Name = "Rock Smash",       Action = "Jump", Shape = "Box",    Atk = 0.30, Offset = CFrame.new(0, 0, -16), Size = Vector3.new(10, 7, 34) },
}

local Connections = {}
local ObservedAnimators = {}
local PendingSkillAim = nil
local ActiveSkillAim = nil
local ActiveM1Aim = nil
local IsAutoPunchCall = false
local IsAutoDodgeCall = false
local LastLockedTargetName = "None"
local LastStatusEvent = "Idle"

local EnemyRecentM1 = {}
local ScheduledThreats = {}
local ActiveProjectiles = {}
local LastDodgeTime = 0
local LastJumpDodgeTime = 0
local ThreatDedup = {}

local BIND_NAME = "AbilityArena_AutoAim_Render_V3"

local function trackConn(c)
    if c then
        table.insert(Connections, c)
    end
    return c
end

local function getPingSeconds()
    if not Config.PingPredict then return 0 end
    local ok, ms = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    if ok and type(ms) == "number" and ms > 0 then
        return math.clamp((ms / 1000) * 0.5 + 0.017, 0.01, 0.35)
    end
    return math.clamp(LocalPlayer:GetNetworkPing() + 0.017, 0.01, 0.35)
end

local function getPingMs()
    local ok, ms = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    if ok and type(ms) == "number" then
        return math.floor(ms)
    end
    return math.floor(LocalPlayer:GetNetworkPing() * 2000)
end

local function getLocalParts()
    local char = LocalPlayer.Character
    if not (char and char.Parent) then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum and hum.Health > 0) then return nil end
    return char, hrp, hum
end

local function isEnemyBlocking(char)
    return CharacterUtility.IsCharacterBlocking(char) or (char:FindFirstChild("BlockShield") ~= nil)
end

local function isValidTarget(target, forM1)
    local myChar = LocalPlayer.Character
    if not (target and target.Parent and target ~= myChar) then return false end
    if not target:GetAttribute("Deployed") then return false end
    if target:GetAttribute("StarMode") then return false end
    if forM1 and target:GetAttribute("M1Immunity") then return false end

    local hrp = target:FindFirstChild("HumanoidRootPart")
    local hum = target:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum and hum.Health > 0) then return false end

    local ok, canDmg = pcall(CharacterUtility.CharacterCanBeDamaged, target, {
        IgnoreRagdoll = true,
        IgnoreBlock = false,
    })
    if ok and not canDmg then
        return false
    end
    return true
end

local function getAllValidTargets(forM1)
    local list = {}
    for _, char in ipairs(CollectionService:GetTagged("Character")) do
        if isValidTarget(char, forM1) then
            table.insert(list, char)
        end
    end
    return list
end

local function hasLineOfSight(fromPos, targetChar, targetPos)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LocalPlayer.Character, targetChar, workspace:FindFirstChild("Effects") }
    return workspace:Raycast(fromPos, targetPos - fromPos, params) == nil
end

local function getGroundBelow(pos, ignoreChar)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LocalPlayer.Character, ignoreChar, workspace:FindFirstChild("Effects") }
    local res = workspace:Raycast(pos + Vector3.new(0, 10, 0), Vector3.new(0, -120, 0), params)
    return res and res.Position or pos
end

local function predictLinearPosition(targetChar, leadTime)
    local hrp = targetChar:FindFirstChild("HumanoidRootPart")
    local hum = targetChar:FindFirstChildOfClass("Humanoid")
    if not hrp then return nil end

    local pos = hrp.Position
    if leadTime <= 0 then return pos end

    local vel = hrp.AssemblyLinearVelocity
    if vel.Magnitude < 0.45 then return pos end
    if vel.Magnitude > 145 then vel = vel.Unit * 145 end

    local inAir = hum and (hum.FloorMaterial == Enum.Material.Air or hum:GetState() == Enum.HumanoidStateType.Freefall)
    local predX = pos.X + vel.X * leadTime
    local predZ = pos.Z + vel.Z * leadTime
    local predY = pos.Y

    if inAir then
        predY = pos.Y + vel.Y * leadTime - 0.5 * workspace.Gravity * (leadTime ^ 2) * 0.65
        local ground = getGroundBelow(Vector3.new(predX, pos.Y + 4, predZ), targetChar)
        if predY < ground.Y + 2.5 then
            predY = ground.Y + 2.5
        end
    else
        predY = pos.Y + vel.Y * leadTime * 0.25
    end

    return Vector3.new(predX, predY, predZ)
end

local function predictHorizontalProjectile(originPos, targetChar, baseDelay, speed, dirAddY)
    local hrp = targetChar:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    local horizFactor = 1 / math.sqrt(1 + (dirAddY or 0) ^ 2)
    local horizSpeed = math.max((speed or 80) * horizFactor, 10)

    local dx = hrp.Position.X - originPos.X
    local dz = hrp.Position.Z - originPos.Z
    local tFlight = math.sqrt(dx * dx + dz * dz) / horizSpeed
    local predPos = hrp.Position

    for _ = 1, 4 do
        predPos = predictLinearPosition(targetChar, baseDelay + math.min(tFlight, 2.0)) or hrp.Position
        dx = predPos.X - originPos.X
        dz = predPos.Z - originPos.Z
        tFlight = math.sqrt(dx * dx + dz * dz) / horizSpeed
    end

    return predPos
end

local function predict3DProjectile(originPos, targetChar, baseDelay, speed, gravScalar, dirAddY)
    local hrp = targetChar:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    local spd = math.max(speed or 80, 10)
    local tFlight = (hrp.Position - originPos).Magnitude / spd
    local predPos = hrp.Position

    for _ = 1, 4 do
        predPos = predictLinearPosition(targetChar, baseDelay + math.min(tFlight, 2.0)) or hrp.Position
        tFlight = (predPos - originPos).Magnitude / spd
    end

    local aimPos = predPos
    if gravScalar and gravScalar > 0 then
        local drop = 0.5 * (workspace.Gravity * gravScalar) * (tFlight ^ 2)
        aimPos = aimPos + Vector3.new(0, drop, 0)
    end
    if dirAddY and dirAddY ~= 0 then
        local hDist = Vector3.new(predPos.X - originPos.X, 0, predPos.Z - originPos.Z).Magnitude
        aimPos = aimPos - Vector3.new(0, dirAddY * hDist, 0)
    end

    return aimPos
end

local function getTargetScore(myChar, myHRP, target, maxRange, mode)
    local tHRP = target:FindFirstChild("HumanoidRootPart")
    local tHum = target:FindFirstChildOfClass("Humanoid")
    if not (tHRP and tHum) then return nil end

    local toTarget = tHRP.Position - myHRP.Position
    local dist = toTarget.Magnitude
    if dist > maxRange or dist < 0.1 then return nil end

    local cam = workspace.CurrentCamera
    local lookVec = myHRP.CFrame.LookVector
    local dir = toTarget.Unit

    if mode == "Nearest" then
        return -dist
    elseif mode == "LookVector" then
        local dot = math.clamp(lookVec:Dot(dir), -1, 1)
        local angleDeg = math.deg(math.acos(dot))
        return -(angleDeg * 2.5 + dist * 0.18)
    elseif mode == "Crosshair" then
        if not cam then return -dist end
        local screenPos, onScreen = cam:WorldToViewportPoint(tHRP.Position)
        if not onScreen then return -1e6 - dist end
        local refPoint
        if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
            refPoint = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
        else
            refPoint = UserInputService:GetMouseLocation()
        end
        local pixelDist = (Vector2.new(screenPos.X, screenPos.Y) - refPoint).Magnitude
        return -(pixelDist + dist * 0.15)
    else
        local score = -(dist * 1.15)
        local camDir = cam and cam.CFrame.LookVector or lookVec
        score = score + lookVec:Dot(dir) * 28 + camDir:Dot(dir) * 22

        local hpRatio = math.clamp(tHum.Health / math.max(tHum.MaxHealth, 1), 0, 1)
        score = score + (1 - hpRatio) * 36

        if target:GetAttribute("InRagdoll") then score = score + 22 end
        local state = CharacterUtility.GetState(target)
        if state == "Frozen" or state == "Ragdoll" then score = score + 18 end
        if isEnemyBlocking(target) then score = score - 65 end

        local closingSpeed = -tHRP.AssemblyLinearVelocity:Dot(dir)
        score = score + math.clamp(closingSpeed * 0.35, -15, 15)

        if not hasLineOfSight(myHRP.Position + Vector3.new(0, 1.5, 0), target, tHRP.Position + Vector3.new(0, 1.2, 0)) then
            score = score - 125
        end
        return score
    end
end

local function selectBestTarget(maxRange, forM1, forcedMode)
    local myChar, myHRP = getLocalParts()
    if not (myChar and myHRP) then return nil end

    local mode = forcedMode or Config.TargetMode
    local bestTarget = nil
    local bestScore = -math.huge

    for _, target in ipairs(getAllValidTargets(forM1)) do
        local s = getTargetScore(myChar, myHRP, target, maxRange, mode)
        if s and s > bestScore then
            bestScore = s
            bestTarget = target
        end
    end

    if bestTarget then
        LastLockedTargetName = bestTarget.Name
    end
    return bestTarget
end

local function projectRadius(box, axis)
    return math.abs(axis:Dot(box.axes[1])) * box.extends[1]
        + math.abs(axis:Dot(box.axes[2])) * box.extends[2]
        + math.abs(axis:Dot(box.axes[3])) * box.extends[3]
end

local function oobIntersect(a, b)
    local axes = {
        a.axes[1], b.axes[1],
        a.axes[2], b.axes[2],
        a.axes[3], b.axes[3],
    }
    for i = 1, 3 do
        for j = 1, 3 do
            local cross = a.axes[i]:Cross(b.axes[j])
            if cross.Magnitude > 1e-6 then
                table.insert(axes, cross.Unit)
            end
        end
    end
    local diff = b.center - a.center
    for _, axis in ipairs(axes) do
        if math.abs(diff:Dot(axis)) > projectRadius(a, axis) + projectRadius(b, axis) then
            return false
        end
    end
    return true
end

local DEFAULT_M1_OFFSET = CFrame.new(0, 0, -4.1)

local function testM1OBBAt(myPos, enemyPos, enemyRot, offset, halfSize)
    local flatTarget = Vector3.new(enemyPos.X, myPos.Y, enemyPos.Z)
    if (flatTarget - myPos).Magnitude < 1e-3 then
        flatTarget = myPos + Vector3.new(0, 0, -1)
    end
    local aimedHRP = CFrame.lookAt(myPos, flatTarget)
    local hitboxCF = aimedHRP * offset
    local enemyCF = CFrame.new(enemyPos) * enemyRot

    return oobIntersect(
        {
            center = enemyCF.Position,
            axes = { enemyCF.RightVector, enemyCF.UpVector, enemyCF.LookVector },
            extends = { halfSize.X, halfSize.Y, halfSize.Z },
        },
        {
            center = hitboxCF.Position,
            axes = { hitboxCF.RightVector, hitboxCF.UpVector, hitboxCF.LookVector },
            extends = { 2, 3, 1 },
        }
    )
end

local function canM1HitPredictive(myChar, myHRP, comboData, targetChar)
    local tHRP = targetChar:FindFirstChild("HumanoidRootPart")
    if not tHRP then return false, nil, false end

    local myPos = myHRP.Position
    local tPos = tHRP.Position
    local myVel = myHRP.AssemblyLinearVelocity
    local tVel = tHRP.AssemblyLinearVelocity
    if myVel.Magnitude > 120 then myVel = myVel.Unit * 120 end
    if tVel.Magnitude > 120 then tVel = tVel.Unit * 120 end

    local offset = comboData.HitboxOffset or DEFAULT_M1_OFFSET
    local size = (comboData.HitboxSize or Vector3.new(5, 6, 6))
        * (CharacterUtility.HasStatusEffect(myChar, "SeaKingBuff") and 1.1 or 1)
    local half = size * 0.50
    local enemyRot = tHRP.CFrame.Rotation

    if testM1OBBAt(myPos, tPos, enemyRot, offset, half) then
        return true, tPos, false
    end

    local ping = getPingSeconds()
    local activeWindow = math.max((comboData.TimeToHitbox or 0.2) * 2.0, 0.30)

    local toEnemy = tPos - myPos
    local curDist = toEnemy.Magnitude
    local dirToEnemy = curDist > 1e-3 and (toEnemy / curDist) or myHRP.CFrame.LookVector
    local closingSpeed = (myVel - tVel):Dot(dirToEnemy)
    local enemySwungRecently = EnemyRecentM1[targetChar] and (os.clock() - EnemyRecentM1[targetChar] < 0.38)

    if closingSpeed > -4 then
        local tPing = math.min(ping, activeWindow * 0.5)
        local myFut = myPos + myVel * tPing
        local tFut = tPos + tVel * tPing
        if testM1OBBAt(myFut, tFut, enemyRot, offset, half) then
            return true, tFut, enemySwungRecently
        end
    end

    local maxPre = math.min(Config.PrePunchLead + ping * 0.65, activeWindow * 0.72)
    if maxPre > 0.02 and (closingSpeed > 3.5 or (enemySwungRecently and curDist <= 14.5)) then
        local step1 = maxPre * 0.55
        local step2 = maxPre
        for _, dt in ipairs({ step1, step2 }) do
            local myFut = myPos + myVel * dt
            local tFut = tPos + tVel * dt
            if (tFut - myFut).Magnitude < curDist + 0.5 then
                if testM1OBBAt(myFut, tFut, enemyRot, offset, half) then
                    return true, tFut, enemySwungRecently
                end
            end
        end
    end

    return false, nil, false
end

local function applyAimToPoint(aimPos, smoothness, dt, affectCameraPitch, forceCamAim)
    local myChar, myHRP, myHum = getLocalParts()
    if not (myChar and myHRP and myHum) then return end
    if myChar:GetAttribute("InRagdoll") or myChar:GetAttribute("CameraLocked") then return end

    local myPos = myHRP.Position
    local flatVec = Vector3.new(aimPos.X - myPos.X, 0, aimPos.Z - myPos.Z)
    if flatVec.Magnitude < 1e-3 then return end

    local flatDir = flatVec.Unit
    local targetHRPCF = CFrame.lookAt(myPos, myPos + flatDir)

    local alpha
    if smoothness <= 0.01 then
        alpha = 1
    else
        local speed = math.lerp(45, 5, math.clamp(smoothness, 0, 1))
        alpha = math.clamp(dt * speed, 0.02, 1)
    end

    local cam = workspace.CurrentCamera
    local shiftLocked = not myChar:GetAttribute("OutOfFaceSync")

    if cam and (shiftLocked or forceCamAim) then
        local desiredLook
        if affectCameraPitch then
            local origin = forceCamAim and cam.CFrame.Position or (myPos + Vector3.new(0, 1.5, 0))
            local v3 = aimPos - origin
            desiredLook = v3.Magnitude > 1e-3 and v3.Unit or flatDir
        else
            local curLook = cam.CFrame.LookVector
            local pitchY = math.clamp(curLook.Y, -0.85, 0.85)
            local horizScale = math.sqrt(math.max(1 - pitchY * pitchY, 0.01))
            desiredLook = Vector3.new(flatDir.X * horizScale, pitchY, flatDir.Z * horizScale).Unit
        end

        local targetCamCF = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + desiredLook)
        if alpha >= 1 then
            cam.CFrame = targetCamCF
        else
            cam.CFrame = cam.CFrame:Lerp(targetCamCF, alpha)
        end
    end

    if not forceCamAim then
        if alpha >= 1 then
            myHRP.CFrame = targetHRPCF
        else
            myHRP.CFrame = myHRP.CFrame:Lerp(targetHRPCF, alpha)
        end
    end
end

local function getSkillDefinition(skillName, char)
    local skill = AbilityManager._Skills[skillName]
    if not skill or not skill.Definition then return nil, nil end
    local def = skill.Definition
    if def.Type == "Variation" then
        return def, nil
    end
    if type(def.Variations) == "table" and type(skill.GetVariation) == "function" then
        local ok, varName = pcall(skill.GetVariation, skill, char)
        if ok and varName then
            return def.Variations[varName], varName
        end
    end
    return def, nil
end

local function buildSkillProfile(skillName, char)
    if SKIP_SKILLS[skillName] then return nil end
    if skillName == "Heavenly Chain" and char:GetAttribute("ThrewSpear") then return nil end

    local def = getSkillDefinition(skillName, char)
    if def and def.AbilityType == "Dash" then return nil end

    local preset = SKILL_PROFILES[skillName] or {}
    local profile = {
        Name = skillName,
        Type = preset.Type,
        AttackTime = preset.AttackTime or (def and def.AttackTime) or 0.45,
        Duration = preset.Duration or (def and def.Duration) or 0,
        Speed = preset.Speed or (def and (def.ProjectileSpeed or def.Speed)),
        GravityScalar = preset.GravityScalar or (def and def.GravityScalar) or 0,
        DirAddY = preset.DirAddY or (def and def.DirectionAddition and def.DirectionAddition.Y) or 0,
        FallTime = preset.FallTime or (def and def.FallTime) or 0,
        FlyY = preset.FlyY or 0,
        Range = preset.Range or (def and def.Range) or Config.MaxSpellRange,
        Timings = preset.Timings or (def and (def.ShotTimings or def.ArrowTimings)),
        ProjTimings = preset.ProjTimings,
        BeamTime = preset.BeamTime,
        Extra = preset.Extra or 0.16,
    }

    if not profile.Type then
        if profile.Timings then profile.Type = "MultiShot"
        elseif profile.FallTime > 0 then profile.Type = "GroundAOE"
        elseif def and def.ProjectileSpeed then profile.Type = "Projectile"
        elseif def and def.LaserDistance then profile.Type = "BeamStream"
        elseif def and def.Speed and def.Duration then profile.Type = "Dash"
        else profile.Type = "Hitscan" end
    end

    if profile.Type == "ReaperHook" then
        profile.TotalAimTime = 0.05
    elseif profile.Type == "Trinity" then
        profile.TotalAimTime = (profile.BeamTime or 1.63) + 0.15
    elseif (profile.Type == "MultiShot" or profile.Type == "MultiProjectile") and profile.Timings and #profile.Timings > 0 then
        profile.TotalAimTime = profile.Timings[#profile.Timings] + profile.Extra
    elseif profile.Type == "SkyBarrage" then
        profile.TotalAimTime = profile.AttackTime + profile.Duration + 0.35
    elseif profile.Type == "BeamStream" then
        profile.TotalAimTime = profile.AttackTime + profile.Duration + 0.25
    elseif profile.Type == "Dash" then
        profile.TotalAimTime = profile.AttackTime + profile.Duration
    elseif profile.Type == "GroundAOE" then
        profile.TotalAimTime = profile.AttackTime + 0.12
    else
        profile.TotalAimTime = math.max(profile.AttackTime + profile.Duration, 0.18) + profile.Extra
    end

    return profile
end

local function computeSkillAimPoint(myChar, myHRP, myHum, state)
    local target = state.Target
    if not isValidTarget(target, false) then
        target = selectBestTarget(math.min(state.Profile.Range, Config.MaxSpellRange), false)
        state.Target = target
        if not target then return nil end
    end

    local p = state.Profile
    local elapsed = os.clock() - state.StartTime
    local ping = getPingSeconds()
    local origin = myHRP.Position

    if p.Type == "ReaperHook" then
        local tHRP = target:FindFirstChild("HumanoidRootPart")
        return tHRP and tHRP.Position or nil
    elseif p.Type == "Projectile" then
        return predictHorizontalProjectile(origin, target, ping + math.max(p.AttackTime - elapsed, 0), p.Speed, p.DirAddY)
    elseif p.Type == "AirProjectile" then
        local rem = math.max(p.AttackTime - elapsed, 0)
        if myHum and myHum.FloorMaterial == Enum.Material.Air then
            return predict3DProjectile(origin, target, ping + rem, p.Speed, p.GravityScalar, p.DirAddY)
        end
        return predictHorizontalProjectile(origin, target, ping + rem, p.Speed, p.DirAddY)
    elseif p.Type == "MultiProjectile" then
        local nextT = p.Timings[#p.Timings]
        for _, t in ipairs(p.Timings) do
            if t >= elapsed - 0.02 then nextT = t break end
        end
        return predictHorizontalProjectile(origin, target, ping + math.max(nextT - elapsed, 0), p.Speed, p.DirAddY)
    elseif p.Type == "Trinity" then
        for _, t in ipairs(p.ProjTimings) do
            if elapsed <= t + 0.02 then
                return predictHorizontalProjectile(origin, target, ping + math.max(t - elapsed, 0), p.Speed, p.DirAddY)
            end
        end
        return predictLinearPosition(target, ping + math.max((p.BeamTime or 1.63) - elapsed, 0))
    elseif p.Type == "GroundAOE" then
        local pred = predictLinearPosition(target, ping + math.max(p.AttackTime - elapsed, 0) + p.FallTime)
        if not pred then return nil end
        local ground = getGroundBelow(pred, target)
        local delta = ground - origin
        if p.Range and delta.Magnitude > p.Range then
            ground = getGroundBelow(origin + delta.Unit * p.Range, target)
        end
        return ground
    elseif p.Type == "SkyBarrage" then
        local launchOrigin = origin + Vector3.new(0, elapsed < 0.7 and p.FlyY or 2, 0)
        return predict3DProjectile(launchOrigin, target, ping + math.max(p.AttackTime - elapsed, 0) * 0.65, p.Speed, 0, 0)
    elseif p.Type == "BeamStream" then
        return predictLinearPosition(target, ping + 0.04)
    elseif p.Type == "Dash" then
        local tHRP = target:FindFirstChild("HumanoidRootPart")
        local dist = tHRP and (tHRP.Position - origin).Magnitude or 15
        local tHit = math.min(dist / math.max(p.Speed or 80, 20), 0.55)
        return predictLinearPosition(target, ping + math.max(p.AttackTime - elapsed, 0) + tHit)
    elseif p.Type == "MultiShot" then
        local nextLead = 0.08
        if p.Timings then
            for _, t in ipairs(p.Timings) do
                if t >= elapsed then nextLead = t - elapsed break end
            end
        end
        return predictLinearPosition(target, ping + math.min(nextLead, 0.35))
    else
        return predictLinearPosition(target, ping + math.max(p.AttackTime - elapsed, 0))
    end
end

local function canPreAimReaperGrab(char)
    local def = getSkillDefinition("Reaper Grab", char)
    if not def then return false end
    local state = CharacterUtility.GetState(char)
    if state ~= "Free" and state ~= "Ragdoll" then return false end
    return CharacterUtility.CheckTimestamp(char, "SKILL_Reaper Grab", def.Cooldown, workspace:GetServerTimeNow(), def.PersistentCooldown)
end

local function canUseSkillBasic(char, skillName, def)
    if not def then return false end
    if not char:GetAttribute("Deployed") or char:GetAttribute("StarMode") then return false end
    if CharacterUtility.GetCharacterData(char).IsDashing then return false end

    local state = CharacterUtility.GetState(char)
    if type(def.States) == "table" then
        if not table.find(def.States, state) then return false end
    elseif type(def.States) == "string" and state ~= def.States then
        return false
    end

    if def.AbilityType == "Dash" then
        local ragTime = char:GetAttribute("RagdollStartTime")
        if ragTime and workspace:GetServerTimeNow() - ragTime < 0.2 then
            return false
        end
        for _, eff in ipairs(CharacterUtility.GetStatusEffects(char)) do
            local se = StatusEffectUtility.GetStatusEffect(eff.Name)
            if se and se.PreventAbilityType then
                if se.PreventAbilityType == "Dash" or (type(se.PreventAbilityType) == "table" and not table.find(se.PreventAbilityType, "Dash")) then
                    return false
                end
            end
        end
    end

    local cdName = def.CooldownName or skillName
    return CharacterUtility.CheckTimestamp(char, "SKILL_" .. cdName, def.Cooldown, workspace:GetServerTimeNow(), def.PersistentCooldown)
end

local function findAvailableDashSkill(myChar)
    local ability = AbilityManager.GetAbility(myChar)
    local skills = AbilityManager.GetSkills(myChar)
    if not (ability and skills) then return nil end

    local fallback = nil
    for _, skillName in ipairs(ability.Order or {}) do
        if skills[skillName] then
            local def = getSkillDefinition(skillName, myChar)
            if def and canUseSkillBasic(myChar, skillName, def) then
                if def.AbilityType == "Dash" then
                    return skillName
                elseif ESCAPE_DASH_SKILLS[skillName] and not fallback then
                    fallback = skillName
                end
            end
        end
    end
    return fallback
end

local function scoreDodgeDirection(myChar, origin, dir)
    local flat = Vector3.new(dir.X, 0, dir.Z)
    if flat.Magnitude < 1e-3 then return -1e6 end
    flat = flat.Unit

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { myChar, workspace:FindFirstChild("Effects") }

    local score = 0
    local wallHit = workspace:Raycast(origin + Vector3.new(0, 1.5, 0), flat * 16, params)
    if wallHit then
        score = score - (18 - (wallHit.Position - origin).Magnitude) * 8
    end

    local checkPoint = origin + flat * 15 + Vector3.new(0, 4, 0)
    local floorHit = workspace:Raycast(checkPoint, Vector3.new(0, -45, 0), params)
    if not floorHit then
        score = score - 200
    else
        local inst = floorHit.Instance
        if inst:IsDescendantOf(workspace:FindFirstChild("KillBricks") or workspace.Terrain)
            or (workspace:FindFirstChild("Border") and inst:IsDescendantOf(workspace.Border)) then
            score = score - 250
        end
    end

    return score
end

local function pickSafeDodgeDir(myChar, myHRP, threatDir, isRadial)
    local candidates = {}
    local flat = Vector3.new(threatDir.X, 0, threatDir.Z)
    if flat.Magnitude < 1e-3 then
        flat = myHRP.CFrame.LookVector
    else
        flat = flat.Unit
    end

    local right = Vector3.new(-flat.Z, 0, flat.X)
    local left = -right

    if isRadial then
        candidates = { flat, (flat + right).Unit, (flat + left).Unit, right, left }
    else
        candidates = { right, left, (right - flat * 0.4).Unit, (left - flat * 0.4).Unit, -flat }
    end

    local bestDir = candidates[1]
    local bestScore = -math.huge
    for _, d in ipairs(candidates) do
        local s = scoreDodgeDirection(myChar, myHRP.Position, d)
        if s > bestScore then
            bestScore = s
            bestDir = d
        end
    end
    return bestDir
end

local function executeAutoJump(myHum, reason)
    if not Config.AutoJump then return false end
    if os.clock() - LastJumpDodgeTime < 0.35 then return false end
    if myHum.FloorMaterial == Enum.Material.Air then return false end

    myHum.Jump = true
    LastJumpDodgeTime = os.clock()
    LastStatusEvent = "Jump: " .. reason
    return true
end

local function executeAutoDash(myChar, myHRP, myHum, threatDir, isRadial, reason)
    if not Config.AutoDash then return false end
    if os.clock() - LastDodgeTime < 0.30 then return false end
    if myChar:GetAttribute("InRagdoll") then return false end

    local dashSkill = findAvailableDashSkill(myChar)
    if not dashSkill then return false end

    if myHum.MoveDirection.Magnitude < 0.15 and threatDir then
        local safeDir = pickSafeDodgeDir(myChar, myHRP, threatDir, isRadial)
        if safeDir then
            myHRP.CFrame = CFrame.lookAt(myHRP.Position, myHRP.Position + safeDir)
        end
    end

    IsAutoDodgeCall = true
    local ok, started = pcall(ORIG.StartSkill, myChar, dashSkill)
    IsAutoDodgeCall = false

    if ok and started then
        LastDodgeTime = os.clock()
        LastStatusEvent = "Dash: " .. reason
        return true
    end
    return false
end

local function triggerSmartDodge(action, threatDir, isRadial, reason)
    local myChar, myHRP, myHum = getLocalParts()
    if not (myChar and myHRP and myHum) then return false end
    if CharacterUtility.HasStatusEffect(myChar, "IFrame") then return false end
    if myChar:GetAttribute("StarMode") then return false end

    if action == "Jump" then
        if executeAutoJump(myHum, reason) then
            return true
        end
        if myHum.FloorMaterial == Enum.Material.Air then
            return executeAutoDash(myChar, myHRP, myHum, threatDir, isRadial, reason)
        end
        return false
    else
        return executeAutoDash(myChar, myHRP, myHum, threatDir, isRadial, reason)
    end
end

local function registerThreat(threat)
    local caster = threat.Caster
    if caster and caster == LocalPlayer.Character then return end

    local dedupKey = tostring(caster) .. "_" .. tostring(threat.Name)
    local now = os.clock()
    if ThreatDedup[dedupKey] and now - ThreatDedup[dedupKey] < 0.45 then
        return
    end
    ThreatDedup[dedupKey] = now

    threat.StartTime = threat.StartTime or now
    threat.CasterHitCount = caster and (caster:GetAttribute("HitCount") or 0) or 0
    threat.Dodged = false
    table.insert(ScheduledThreats, threat)
end

local function registerProjectile(key, caster, startCF, speed, gravScalar, gravMult, radius, action, name, maxTime)
    if not (caster and caster ~= LocalPlayer.Character) then return end
    if typeof(startCF) ~= "CFrame" then return end

    ActiveProjectiles[key] = {
        Name = name,
        Caster = caster,
        Origin = startCF.Position,
        Dir = startCF.LookVector.Unit,
        Speed = speed or 80,
        Grav = workspace.Gravity * (gravScalar or 0) * (gravMult or 1),
        SpawnTime = os.clock(),
        MaxTime = maxTime or 2.2,
        Radius = radius or 5.5,
        Action = action or "Jump",
        Dodged = false,
    }
end

local function hookCharacterAnimator(char)
    if not (char and char.Parent and char ~= LocalPlayer.Character) then return end
    if ObservedAnimators[char] then return end

    task.spawn(function()
        local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
        if not hum then return end
        local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
        if not animator or ObservedAnimators[char] then return end

        local conn = animator.AnimationPlayed:Connect(function(track)
            if not (Config.AutoDash or Config.AutoJump) then return end
            if char == LocalPlayer.Character then return end
            local anim = track and track.Animation
            if not anim then return end

            local idNum = tonumber(tostring(anim.AnimationId):match("%d+"))
            local info = idNum and ANIM_THREATS[idNum]
            if not info then return end

            local now = os.clock()
            registerThreat({
                Name = info.Name,
                Caster = char,
                Action = info.Action,
                Shape = info.Shape,
                ImpactTime = now + info.Atk,
                EndTime = info.Dur and (now + info.Atk + info.Dur) or (now + info.Atk + 0.1),
                Offset = info.Offset,
                Size = info.Size,
                Radius = info.Radius,
                Range = info.Range,
            })
        end)

        ObservedAnimators[char] = conn
        trackConn(conn)
    end)
end

for _, c in ipairs(CollectionService:GetTagged("Character")) do
    hookCharacterAnimator(c)
end
trackConn(CollectionService:GetInstanceAddedSignal("Character"):Connect(hookCharacterAnimator))
trackConn(CollectionService:GetInstanceRemovedSignal("Character"):Connect(function(c)
    if ObservedAnimators[c] then
        pcall(ObservedAnimators[c].Disconnect, ObservedAnimators[c])
        ObservedAnimators[c] = nil
    end
    EnemyRecentM1[c] = nil
end))

local function listenJolt(eventName, fn)
    local ok, clientObj = pcall(Jolt.Client, eventName)
    if ok and clientObj and clientObj.Connect then
        trackConn(clientObj:Connect(fn))
    end
end

listenJolt("ReplicateM1", function(caster)
    if caster and caster ~= LocalPlayer.Character then
        EnemyRecentM1[caster] = os.clock()
    end
end)

listenJolt("ReplicateMeteorSummon", function(caster, _startPos, targetPos, startTime)
    if caster == LocalPlayer.Character or typeof(targetPos) ~= "Vector3" then return end
    local rem = (type(startTime) == "number" and (startTime + 0.5 - workspace:GetServerTimeNow())) or 0.5
    registerThreat({
        Name = "Meteor Summon",
        Caster = caster,
        Action = "Dash",
        Shape = "PointAOE",
        Point = targetPos,
        Radius = 15.5,
        ImpactTime = os.clock() + math.max(rem, 0.05),
    })
end)

listenJolt("ReplicateReaperGrab", function(caster, _ts, target)
    local myChar, myHRP = getLocalParts()
    if not (myChar and myHRP) or caster == myChar then return end
    if target == myHRP then
        registerThreat({
            Name = "Reaper Grab",
            Caster = caster,
            Action = "Dash",
            Shape = "Direct",
            ImpactTime = os.clock() + 0.72,
        })
    end
end)

listenJolt("ReplicatePurple_SingularityProjectile", function(caster, id, cf)
    registerProjectile("PS_" .. tostring(id), caster, cf, 208.3, 0, 1, 10.5, "Dash", "Purple Singularity", 1.3)
end)

listenJolt("ReplicateTrinityBeam", function(caster)
    if caster == LocalPlayer.Character then return end
    registerThreat({
        Name = "Trinity Beam",
        Caster = caster,
        Action = "Dash",
        Shape = "Box",
        Offset = CFrame.new(0, 0, -21),
        Size = Vector3.new(11, 11, 44),
        ImpactTime = os.clock() + 0.52,
    })
end)

listenJolt("ReplicateEffectHeavenlyStrikeSpear", function(caster, id, cf)
    registerProjectile("HS_" .. tostring(id), caster, cf, 160, 0, 1, 13.5, "Dash", "Heavenly Strikes", 1.2)
end)

listenJolt("ReplicateLaserPosition", function(caster, dir)
    if not Config.AutoDash then return end
    local myChar, myHRP = getLocalParts()
    if not (myChar and myHRP) or caster == myChar or typeof(dir) ~= "Vector3" then return end
    local head = caster:FindFirstChild("Head")
    if not head then return end

    local toMe = myHRP.Position - head.Position
    local proj = toMe:Dot(dir.Unit)
    if proj > 0 and proj < 82 then
        local perpDist = (toMe - dir.Unit * proj).Magnitude
        if perpDist < 6.5 then
            triggerSmartDodge("Dash", dir.Unit, false, "Laser Eyes")
        end
    end
end)

listenJolt("ReplicateFireball", function(c, id, cf)
    registerProjectile("FB_" .. tostring(id), c, cf, 80, 0.15, 1, 6.0, "Jump", "Fireball", 2.0)
end)
listenJolt("ReplicateFireballExplosion", function(id) ActiveProjectiles["FB_" .. tostring(id)] = nil end)

listenJolt("ReplicateRetroFireball", function(c, id, cf)
    registerProjectile("RFB_" .. tostring(id), c, cf, 80, 0.15, 1, 6.5, "Jump", "Retro Fireball", 2.0)
end)
listenJolt("ReplicateRetroFireballExplosion", function(id) ActiveProjectiles["RFB_" .. tostring(id)] = nil end)

listenJolt("ReplicateShadowFireball", function(c, id, cf)
    registerProjectile("SFB_" .. tostring(id), c, cf, 80, 0.15, 1, 6.5, "Jump", "Shadow Ball", 2.0)
end)
listenJolt("ReplicateShadowFireballExplosion", function(id) ActiveProjectiles["SFB_" .. tostring(id)] = nil end)

listenJolt("ReplicateElementalFireball", function(c, id, cf)
    registerProjectile("EFB_" .. tostring(id), c, cf, 80, 0.15, 1, 6.0, "Jump", "Elemental Fireball", 2.0)
end)
listenJolt("ReplicateElementalFireballExplosion", function(id) ActiveProjectiles["EFB_" .. tostring(id)] = nil end)

listenJolt("ReplicateIceSpear", function(c, id, cf)
    registerProjectile("IS_" .. tostring(id), c, cf, 95, 0.15, 1, 5.5, "Jump", "Ice Spear", 2.0)
end)
listenJolt("ReplicateSpearPartHit", function(id) ActiveProjectiles["IS_" .. tostring(id)] = nil end)
listenJolt("ReplicateSpearHumanoidHit", function(id) ActiveProjectiles["IS_" .. tostring(id)] = nil end)

listenJolt("ReplicateHeavenlySpear", function(c, id, cf)
    registerProjectile("HCh_" .. tostring(id), c, cf, 120, 0.20, 1, 6.0, "Jump", "Heavenly Chain", 1.5)
end)
listenJolt("ReplicateHeavenlySpearPartHit", function(_, id) ActiveProjectiles["HCh_" .. tostring(id)] = nil end)
listenJolt("ReplicateHeavenlySpearHumanoidHit", function(_, id) ActiveProjectiles["HCh_" .. tostring(id)] = nil end)

listenJolt("ReplicateBombThrow", function(c, id, cf)
    registerProjectile("BMB_" .. tostring(id), c, cf, 80, 1.0, 1.6, 9.0, "Dash", "Pirate Bomb", 2.5)
end)
listenJolt("ReplicateBombExplosion", function(id) ActiveProjectiles["BMB_" .. tostring(id)] = nil end)

listenJolt("ReplicateCannonShoot", function(c, id, cf)
    registerProjectile("CNN_" .. tostring(id), c, cf, 70, 0.15, 1, 7.0, "Jump", "Cannon", 2.2)
end)
listenJolt("ReplicateCannonExplosion", function(id) ActiveProjectiles["CNN_" .. tostring(id)] = nil end)

listenJolt("ReplicateToxicWaveProjectile", function(c, id, cf)
    registerProjectile("CR_" .. tostring(id), c, cf, 80, 0.15, 1, 6.5, "Jump", "Cursed Rain", 2.0)
end)
listenJolt("ReplicateToxicWaveExplosion", function(id) ActiveProjectiles["CR_" .. tostring(id)] = nil end)

listenJolt("ReplicateTrinityBurst", function(c, id, cf)
    registerProjectile("TB_" .. tostring(id), c, cf, 80, 0.15, 1, 6.0, "Jump", "Trinity Burst", 2.0)
end)
listenJolt("ReplicateTrinityExplosion", function(id) ActiveProjectiles["TB_" .. tostring(id)] = nil end)

local function updateSmartDodge()
    if not (Config.AutoDash or Config.AutoJump) then return end
    local myChar, myHRP, myHum = getLocalParts()
    if not (myChar and myHRP and myHum) then return end

    local now = os.clock()
    local ping = getPingSeconds()
    local myPos = myHRP.Position
    local myVel = myHRP.AssemblyLinearVelocity

    for i = #ScheduledThreats, 1, -1 do
        local th = ScheduledThreats[i]
        local caster = th.Caster

        if th.Dodged or (th.EndTime and now > th.EndTime) or (not th.EndTime and now > th.ImpactTime + 0.12) then
            table.remove(ScheduledThreats, i)
            continue
        end

        if th.Shape ~= "PointAOE" and caster then
            local cHum = caster:FindFirstChildOfClass("Humanoid")
            if not caster.Parent or not cHum or cHum.Health <= 0
                or caster:GetAttribute("InRagdoll")
                or (caster:GetAttribute("HitCount") or 0) ~= th.CasterHitCount then
                table.remove(ScheduledThreats, i)
                continue
            end
        end

        local timeLeft = th.ImpactTime - now
        local lead = (th.Action == "Jump" and 0.24 or 0.21) + ping

        if th.Shape == "Direct" then
            if timeLeft <= lead then
                local cHRP = caster and caster:FindFirstChild("HumanoidRootPart")
                local dir = cHRP and (myPos - cHRP.Position) or myHRP.CFrame.LookVector
                if triggerSmartDodge(th.Action, dir, false, th.Name) then
                    th.Dodged = true
                end
            end

        elseif th.Shape == "PointAOE" then
            if timeLeft <= lead then
                local futureMe = myPos + myVel * math.max(timeLeft, 0)
                local diff = futureMe - th.Point
                if diff.Magnitude <= th.Radius then
                    if triggerSmartDodge(th.Action, diff, true, th.Name) then
                        th.Dodged = true
                    end
                end
            end

        elseif th.Shape == "Sphere" then
            if timeLeft <= lead then
                local cHRP = caster and caster:FindFirstChild("HumanoidRootPart")
                if cHRP then
                    local futureMe = myPos + myVel * math.max(timeLeft, 0)
                    local diff = futureMe - cHRP.Position
                    if diff.Magnitude <= th.Radius then
                        if triggerSmartDodge(th.Action, diff, true, th.Name) then
                            th.Dodged = true
                        end
                    end
                end
            end

        elseif th.Shape == "Box" then
            if timeLeft <= lead then
                local cHRP = caster and caster:FindFirstChild("HumanoidRootPart")
                if cHRP then
                    local futureMe = myPos + myVel * math.max(timeLeft, 0)
                    local boxCF = cHRP.CFrame * th.Offset
                    local rel = boxCF:PointToObjectSpace(futureMe)
                    local half = th.Size * 0.5
                    if math.abs(rel.X) <= half.X + 2.2
                        and math.abs(rel.Y) <= half.Y + 3.0
                        and math.abs(rel.Z) <= half.Z + 2.2 then
                        if triggerSmartDodge(th.Action, cHRP.CFrame.LookVector, false, th.Name) then
                            th.Dodged = true
                        end
                    end
                end
            end

        elseif th.Shape == "Lunge" then
            if now >= th.ImpactTime - 0.12 then
                local cHRP = caster and caster:FindFirstChild("HumanoidRootPart")
                if cHRP then
                    local toMe = myPos - cHRP.Position
                    local dist = toMe.Magnitude
                    if dist <= (th.Range or 16) and dist > 0.5 then
                        local look = cHRP.CFrame.LookVector
                        if look:Dot(toMe.Unit) > 0.72 and math.abs(toMe.Y) < 6.5 then
                            if triggerSmartDodge(th.Action, look, false, th.Name) then
                                th.Dodged = true
                            end
                        end
                    end
                end
            end
        end
    end

    for key, pr in pairs(ActiveProjectiles) do
        local age = now - pr.SpawnTime
        if pr.Dodged or age > pr.MaxTime then
            ActiveProjectiles[key] = nil
            continue
        end

        local curPos = pr.Origin + pr.Dir * (pr.Speed * age) + Vector3.new(0, -0.5 * pr.Grav * (age ^ 2), 0)
        local curVel = pr.Dir * pr.Speed + Vector3.new(0, -pr.Grav * age, 0)
        local spdSq = curVel:Dot(curVel)
        if spdSq < 1 then continue end

        local toMe = myPos - curPos
        local tClose = math.clamp(toMe:Dot(curVel) / spdSq, 0, 0.45)

        local leadWindow = (pr.Action == "Jump" and 0.25 or 0.22) + ping
        if tClose > 0.01 and tClose <= leadWindow then
            local projAtClose = curPos + curVel * tClose
            local meAtClose = myPos + myVel * tClose
            local missDist = (projAtClose - meAtClose).Magnitude
            if missDist <= pr.Radius then
                if triggerSmartDodge(pr.Action, curVel.Unit, false, pr.Name) then
                    pr.Dodged = true
                end
            end
        end
    end
end

AbilityManager.StartSkill = function(char, skillName, ...)
    if not IsAutoDodgeCall and Config.SpellAim and char == LocalPlayer.Character then
        local profile = buildSkillProfile(skillName, char)
        if profile then
            local target = selectBestTarget(math.min(profile.Range, Config.MaxSpellRange), false)
            if target then
                local state = {
                    Profile = profile,
                    Target = target,
                    StartTime = os.clock(),
                    HitCount = char:GetAttribute("HitCount") or 0,
                }

                if profile.Type == "ReaperHook" and canPreAimReaperGrab(char) then
                    local tHRP = target:FindFirstChild("HumanoidRootPart")
                    if tHRP then
                        applyAimToPoint(tHRP.Position, 0, 1, true, true)
                    end
                end

                PendingSkillAim = state
                local started = ORIG.StartSkill(char, skillName, ...)
                PendingSkillAim = nil

                if started then
                    LastStatusEvent = "Cast: " .. skillName
                    if profile.Type ~= "ReaperHook" then
                        ActiveSkillAim = state
                    end
                end
                return started
            end
        end
    end
    return ORIG.StartSkill(char, skillName, ...)
end

JoltClient.Invoke = function(self, ...)
    if Config.SpellAim and type(self) == "table" and self._id == "StartSkill" then
        local state = PendingSkillAim or ActiveSkillAim
        if state then
            local args = { ... }
            local payload = args[2]
            local myChar, myHRP, myHum = getLocalParts()
            if myChar and myHRP then
                local aimPt = computeSkillAimPoint(myChar, myHRP, myHum, state)
                if aimPt then
                    if state.Profile.Type ~= "ReaperHook" then
                        local usePitch = (state.Profile.Type == "BeamStream"
                            or state.Profile.Type == "GroundAOE"
                            or state.Profile.Type == "SkyBarrage"
                            or (state.Profile.Type == "AirProjectile" and myHum.FloorMaterial == Enum.Material.Air))
                        applyAimToPoint(aimPt, 0, 1, usePitch, false)
                    end

                    if type(payload) == "table" then
                        if typeof(payload.Position) == "Vector3" then
                            payload.Position = aimPt
                        end
                        if typeof(payload.Direction) == "Vector3" then
                            local head = myChar:FindFirstChild("Head") or myHRP
                            local origin = head.Position + Vector3.new(0, (state.Profile.FlyY or 0) * 0.75, 0)
                            local d = aimPt - origin
                            if d.Magnitude > 1e-3 then payload.Direction = d.Unit end
                        end
                        if payload.Target ~= nil and state.Profile.Type == "ReaperHook" then
                            local tHRP = state.Target and state.Target:FindFirstChild("HumanoidRootPart")
                            if tHRP then payload.Target = tHRP end
                        end
                    end
                end
            end
            return ORIG.JoltInvoke(self, table.unpack(args))
        end
    end
    return ORIG.JoltInvoke(self, ...)
end

JoltClient.Fire = function(self, ...)
    if Config.SpellAim and type(self) == "table" then
        local id = self._id
        if id == "UpdateLaserDirection" or id == "UpdateHeavenlyStrikeDirection" or id == "UpdateRetroFireballDirection" then
            local state = ActiveSkillAim or PendingSkillAim
            if state then
                local args = { ... }
                local myChar, myHRP, myHum = getLocalParts()
                if myChar and myHRP then
                    local aimPt = computeSkillAimPoint(myChar, myHRP, myHum, state)
                    if aimPt then
                        if id == "UpdateHeavenlyStrikeDirection" then
                            args[1] = aimPt
                        elseif id == "UpdateLaserDirection" then
                            local head = myChar:FindFirstChild("Head") or myHRP
                            local d = aimPt - head.Position
                            if d.Magnitude > 1e-3 then args[1] = d.Unit end
                        elseif id == "UpdateRetroFireballDirection" then
                            local d = aimPt - myHRP.Position
                            if d.Magnitude > 1e-3 then args[1] = d.Unit end
                        end
                    end
                end
                return ORIG.JoltFire(self, table.unpack(args))
            end
        end
    end
    return ORIG.JoltFire(self, ...)
end

CombatController.UseM1 = function(self, ...)
    if not IsAutoPunchCall and Config.ManualM1Aim then
        local myChar, myHRP = getLocalParts()
        if myChar and myHRP then
            local comboData = CombatUtility.GetComboData(myChar)
            if comboData and CombatUtility.CharacterCanAttack(myChar, { comboData = comboData }) then
                local target = selectBestTarget(Config.ManualM1Range, true)
                if target then
                    local predPos = predictLinearPosition(target, getPingSeconds() * 0.5)
                    if predPos then
                        if Config.M1Smoothness <= 0.01 then
                            applyAimToPoint(predPos, 0, 1, false, false)
                        end
                        ActiveM1Aim = {
                            Target = target,
                            StartTime = os.clock(),
                            Duration = math.max((comboData.TimeToHitbox or 0.2) * 1.9, 0.28),
                            ForceInstant = (Config.M1Smoothness <= 0.01),
                        }
                    end
                end
            end
        end
    end
    return ORIG.UseM1(self, ...)
end

RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 10, function(dt)
    local myChar, myHRP, myHum = getLocalParts()
    if not (myChar and myHRP) then
        ActiveSkillAim = nil
        ActiveM1Aim = nil
        return
    end

    if ActiveSkillAim then
        local elapsed = os.clock() - ActiveSkillAim.StartTime
        local interrupted = (myChar:GetAttribute("HitCount") or 0) ~= ActiveSkillAim.HitCount
            or myChar:GetAttribute("InRagdoll")

        if interrupted or elapsed > ActiveSkillAim.Profile.TotalAimTime then
            ActiveSkillAim = nil
        else
            local aimPt = computeSkillAimPoint(myChar, myHRP, myHum, ActiveSkillAim)
            if aimPt then
                local pType = ActiveSkillAim.Profile.Type
                local usePitch = (pType == "BeamStream" or pType == "GroundAOE" or pType == "SkyBarrage"
                    or (pType == "AirProjectile" and myHum.FloorMaterial == Enum.Material.Air))
                applyAimToPoint(aimPt, 0, dt, usePitch, false)
            end
            return
        end
    end

    if ActiveM1Aim then
        local elapsed = os.clock() - ActiveM1Aim.StartTime
        if elapsed > ActiveM1Aim.Duration or not isValidTarget(ActiveM1Aim.Target, true) or myChar:GetAttribute("InRagdoll") then
            ActiveM1Aim = nil
        else
            local predPos = predictLinearPosition(ActiveM1Aim.Target, getPingSeconds() * 0.5)
            if predPos then
                local smooth = ActiveM1Aim.ForceInstant and 0 or Config.M1Smoothness
                applyAimToPoint(predPos, smooth, dt, false, false)
            end
        end
    end
end)

trackConn(RunService.Heartbeat:Connect(function()
    updateSmartDodge()

    if not Config.AutoPunch then return end
    if ActiveSkillAim then return end

    local myChar, myHRP = getLocalParts()
    if not (myChar and myHRP) then return end

    local comboData = CombatUtility.GetComboData(myChar)
    if not comboData then return end
    if not CombatUtility.CharacterCanAttack(myChar, { comboData = comboData }) then return end

    local bestTarget = nil
    local bestPriority = math.huge
    local bestAimPos = nil

    for _, target in ipairs(getAllValidTargets(true)) do
        local tHRP = target:FindFirstChild("HumanoidRootPart")
        if tHRP then
            local d = (tHRP.Position - myHRP.Position).Magnitude
            if d <= 22 then
                local canHit, predPos, urgent = canM1HitPredictive(myChar, myHRP, comboData, target)
                if canHit and predPos then
                    local prio = urgent and (d - 10) or d
                    if prio < bestPriority then
                        bestPriority = prio
                        bestTarget = target
                        bestAimPos = predPos
                    end
                end
            end
        end
    end

    if bestTarget and bestAimPos then
        LastLockedTargetName = bestTarget.Name
        applyAimToPoint(bestAimPos, 0, 1, false, false)
        ActiveM1Aim = {
            Target = bestTarget,
            StartTime = os.clock(),
            Duration = math.max((comboData.TimeToHitbox or 0.2) * 1.85, 0.30),
            ForceInstant = true,
        }
        IsAutoPunchCall = true
        pcall(CombatController.UseM1, CombatController)
        IsAutoPunchCall = false
    end
end))

local guiParent = (gethui and gethui())
    or (pcall(function() return game:GetService("CoreGui").Name end) and game:GetService("CoreGui"))
    or LocalPlayer:WaitForChild("PlayerGui")

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AA_MiniAimUI_V3"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

local FULL_HEIGHT = 334

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 232, 0, FULL_HEIGHT)
Main.Position = UDim2.new(0, 18, 0.5, -math.floor(FULL_HEIGHT / 2))
Main.BackgroundColor3 = Color3.fromRGB(17, 18, 23)
Main.BorderSizePixel = 0
Main.Active = true
Main.Parent = ScreenGui

Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 8)
local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = Color3.fromRGB(52, 56, 72)
MainStroke.Thickness = 1

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 28)
Header.BackgroundColor3 = Color3.fromRGB(25, 27, 35)
Header.BorderSizePixel = 0
Header.Parent = Main
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 8)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -36, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Font = Enum.Font.GothamBold
Title.TextSize = 12
Title.TextColor3 = Color3.fromRGB(232, 236, 248)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Text = "Ability Arena | Aim"
Title.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 24, 0, 20)
MinBtn.Position = UDim2.new(1, -28, 0, 4)
MinBtn.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 13
MinBtn.TextColor3 = Color3.fromRGB(215, 220, 235)
MinBtn.Text = "-"
MinBtn.Parent = Header
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 5)

local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, -16, 1, -36)
Body.Position = UDim2.new(0, 8, 0, 32)
Body.BackgroundTransparency = 1
Body.Parent = Main

local Layout = Instance.new("UIListLayout", Body)
Layout.Padding = UDim.new(0, 5)
Layout.SortOrder = Enum.SortOrder.LayoutOrder

local function makeToggle(text, defaultVal, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 22)
    btn.BackgroundColor3 = defaultVal and Color3.fromRGB(45, 118, 86) or Color3.fromRGB(32, 34, 44)
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 11
    btn.TextColor3 = Color3.fromRGB(236, 240, 248)
    btn.Text = text .. ": " .. (defaultVal and "ON" or "OFF")
    btn.Parent = Body
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)

    local state = defaultVal
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(45, 118, 86) or Color3.fromRGB(32, 34, 44)
        btn.Text = text .. ": " .. (state and "ON" or "OFF")
        callback(state)
    end)
    return btn
end

local ActiveSliderUpdater = nil

local function makeSlider(labelPrefix, minVal, maxVal, defaultVal, formatFn, callback)
    local box = Instance.new("Frame")
    box.Size = UDim2.new(1, 0, 0, 34)
    box.BackgroundColor3 = Color3.fromRGB(25, 27, 35)
    box.Parent = Body
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -12, 0, 15)
    lbl.Position = UDim2.new(0, 6, 0, 2)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 10
    lbl.TextColor3 = Color3.fromRGB(205, 212, 228)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = labelPrefix .. ": " .. formatFn(defaultVal)
    lbl.Parent = box

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -14, 0, 8)
    track.Position = UDim2.new(0, 7, 0, 21)
    track.BackgroundColor3 = Color3.fromRGB(45, 48, 62)
    track.BorderSizePixel = 0
    track.Parent = box
    Instance.new("UICorner", track).CornerRadius = UDim.new(0, 4)

    local initRatio = math.clamp((defaultVal - minVal) / math.max(maxVal - minVal, 1e-4), 0, 1)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(initRatio, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(92, 138, 245)
    fill.BorderSizePixel = 0
    fill.Parent = track
    Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)

    local function update(inputX)
        local rel = math.clamp((inputX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        local val = minVal + rel * (maxVal - minVal)
        val = math.floor(val * 100 + 0.5) / 100
        fill.Size = UDim2.new(rel, 0, 1, 0)
        lbl.Text = labelPrefix .. ": " .. formatFn(val)
        callback(val)
    end

    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            ActiveSliderUpdater = update
            update(inp.Position.X)
        end
    end)
end

local modeIdx = table.find(TARGET_MODES, Config.TargetMode) or 4
local ModeBtn = Instance.new("TextButton")
ModeBtn.Size = UDim2.new(1, 0, 0, 24)
ModeBtn.BackgroundColor3 = Color3.fromRGB(54, 72, 130)
ModeBtn.Font = Enum.Font.GothamBold
ModeBtn.TextSize = 11
ModeBtn.TextColor3 = Color3.fromRGB(242, 245, 255)
ModeBtn.Text = "Mode: " .. Config.TargetMode
ModeBtn.Parent = Body
Instance.new("UICorner", ModeBtn).CornerRadius = UDim.new(0, 5)

ModeBtn.MouseButton1Click:Connect(function()
    modeIdx = (modeIdx % #TARGET_MODES) + 1
    Config.TargetMode = TARGET_MODES[modeIdx]
    ModeBtn.Text = "Mode: " .. Config.TargetMode
end)

makeToggle("Spell Auto-Aim", Config.SpellAim, function(v) Config.SpellAim = v end)
makeToggle("Ping Prediction", Config.PingPredict, function(v) Config.PingPredict = v end)
makeToggle("Auto-Punch (Pre-Hit)", Config.AutoPunch, function(v) Config.AutoPunch = v end)
makeSlider("Pre-Punch", 0.00, 0.30, Config.PrePunchLead, function(v)
    return v <= 0.01 and "Off (0.00s)" or string.format("%.2fs", v)
end, function(v) Config.PrePunchLead = v end)

makeToggle("Manual Punch Aim", Config.ManualM1Aim, function(v) Config.ManualM1Aim = v end)
makeSlider("M1 Smooth", 0.00, 1.00, Config.M1Smoothness, function(v)
    return v <= 0.01 and "Instant (0.00)" or string.format("%.2f", v)
end, function(v) Config.M1Smoothness = v end)

makeToggle("Auto-Dash (Spells)", Config.AutoDash, function(v) Config.AutoDash = v end)
makeToggle("Auto-Jump (Spells)", Config.AutoJump, function(v) Config.AutoJump = v end)

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, 0, 0, 18)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 10
StatusLabel.TextColor3 = Color3.fromRGB(150, 158, 178)
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
StatusLabel.Text = "Ping: --ms | Idle"
StatusLabel.Parent = Body

local draggingWin = false
local dragStart, startPos

Header.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        draggingWin = true
        dragStart = inp.Position
        startPos = Main.Position
    end
end)

trackConn(UserInputService.InputChanged:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
        if ActiveSliderUpdater then
            ActiveSliderUpdater(inp.Position.X)
        elseif draggingWin then
            local delta = inp.Position - dragStart
            Main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end
end))

trackConn(UserInputService.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        draggingWin = false
        ActiveSliderUpdater = nil
    end
end))

local minimized = false
MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    Body.Visible = not minimized
    Main.Size = minimized and UDim2.new(0, 232, 0, 28) or UDim2.new(0, 232, 0, FULL_HEIGHT)
    MinBtn.Text = minimized and "+" or "-"
end)

trackConn(UserInputService.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.RightShift then
        ScreenGui.Enabled = not ScreenGui.Enabled
    end
end))

local statusThread = task.spawn(function()
    while ScreenGui.Parent do
        StatusLabel.Text = string.format("%dms | %s | %s", getPingMs(), LastLockedTargetName, LastStatusEvent)
        task.wait(0.25)
    end
end)

env._AA_Cleanup = function()
    pcall(RunService.UnbindFromRenderStep, RunService, BIND_NAME)
    for _, c in ipairs(Connections) do
        if typeof(c) == "RBXScriptConnection" then
            pcall(c.Disconnect, c)
        elseif type(c) == "table" and type(c.Disconnect) == "function" then
            pcall(c.Disconnect)
        end
    end
    table.clear(Connections)
    table.clear(ObservedAnimators)
    table.clear(ScheduledThreats)
    table.clear(ActiveProjectiles)
    pcall(task.cancel, statusThread)
    AbilityManager.StartSkill = ORIG.StartSkill
    CombatController.UseM1 = ORIG.UseM1
    JoltClient.Invoke = ORIG.JoltInvoke
    JoltClient.Fire = ORIG.JoltFire
    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end
end