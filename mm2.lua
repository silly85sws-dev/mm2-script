-- == MM2 Ultimate Auto (Deep Scan) ==
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")

local PREFIX = "aret"
local HITBOX_SIZE = 999
local isMurderer = false
local expandedPlayers = {}

-- === دالة البحث عن السكين في كل مكان ===
local function checkIfMurderer()
    local char = LocalPlayer.Character
    if not char then return false end
    
    -- 1. البحث في الشخصية (اليد)
    if char:FindFirstChild("Knife") then return true end
    
    -- 2. البحث في الحقيبة
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack and backpack:FindFirstChild("Knife") then return true end
    
    -- 3. البحث في الواجهة (BackpackUI وغيرها)
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        local bpUI = playerGui:FindFirstChild("BackpackUI")
        if bpUI and bpUI:FindFirstChild("Knife", true) then return true end
        if playerGui:FindFirstChild("Knife", true) then return true end
    end
    
    -- 4. البحث في مساحة العمل (Workspace)
    if workspace:FindFirstChild("Knife") then return true end
    
    return false
end

-- === تطبيق الهيت بوكس ===
local function applyHitbox(plr)
    if plr == LocalPlayer then return end
    if plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower() then return end
    local char = plr.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then
        hrp.Size = Vector3.new(HITBOX_SIZE, HITBOX_SIZE, HITBOX_SIZE)
        hrp.Transparency = 0.5
        hrp.CanCollide = false
        expandedPlayers[plr] = true
    end
end

local function resetHitbox(plr)
    if expandedPlayers[plr] and plr.Character then
        local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.Size = Vector3.new(2, 2, 1)
            hrp.Transparency = 1
            hrp.CanCollide = true
        end
        expandedPlayers[plr] = nil
    end
end

-- === إعادة تعيين الشخصية ===
local function forceReset()
    print("[MM2] تم تنشيط إعادة التعيين!")
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.Health = 0 end
    end
    task.wait(0.5)
    LocalPlayer:LoadCharacter()
end

-- === الحلقة الرئيسية ===
local startTime = tick()
task.spawn(function()
    while true do
        task.wait(0.2)
        
        local amIMurderer = checkIfMurderer()
        
        -- إذا أصبحت القاتل
        if amIMurderer and not isMurderer then
            isMurderer = true
            startTime = tick() -- تصفير المؤقت
            print("[MM2] أنت القاتل! تفعيل الهيت بوكس...")
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then applyHitbox(plr) end
            end
        -- إذا كنت القاتل بالفعل (الحفاظ على الهيت بوكس)
        elseif isMurderer and amIMurderer then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and not (plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower()) then
                    if not expandedPlayers[plr] then applyHitbox(plr) end
                end
            end
        -- إذا انتهى دور القاتل (راوند جديد)
        elseif not amIMurderer and isMurderer then
            isMurderer = false
            for plr in pairs(expandedPlayers) do resetHitbox(plr) end
            expandedPlayers = {}
            startTime = tick()
        end
        
        -- إذا لم تكن القاتل، انتظر 4 دقائق ثم أعد التعيين كإجراء احتياطي (لأن الراوند ينتهي غالباً)
        if not isMurderer then
            local elapsed = tick() - startTime
            -- إذا مرت 240 ثانية (4 دقائق) أو وصلت لعدد معين من العملات
            if elapsed > 240 then 
                forceReset()
                startTime = tick()
            end
        end
    end
end)

-- === الواجهة ===
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MM2_Auto"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 220, 0, 100)
Frame.Position = UDim2.new(0, 20, 0.3, 0)
Frame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Draggable = true
Frame.Parent = ScreenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = Frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "🔪 MM2 Auto (Fixed)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = Frame

local roleLabel = Instance.new("TextLabel")
roleLabel.Size = UDim2.new(1, 0, 0, 25)
roleLabel.Position = UDim2.new(0, 0, 0, 30)
roleLabel.BackgroundTransparency = 1
roleLabel.Text = "الدور: جاري الكشف..."
roleLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
roleLabel.Font = Enum.Font.Gotham
roleLabel.TextSize = 13
roleLabel.Parent = Frame

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, 0, 0, 25)
statusLabel.Position = UDim2.new(0, 0, 0, 55)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "الحالة: ينتظر..."
statusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.Parent = Frame

task.spawn(function()
    while ScreenGui.Parent do
        task.wait(0.5)
        local amIMurderer = checkIfMurderer()
        
        if amIMurderer then
            roleLabel.Text = "الدور: Murderer"
            roleLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            statusLabel.Text = "قاتل (Hitbox ON)"
            statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
        else
            roleLabel.Text = "الدور: Innocent / Sheriff"
            roleLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
            local elapsed = math.floor(tick() - startTime)
            local remaining = math.max(0, 240 - elapsed)
            statusLabel.Text = "أعد التعيين بعد: " .. remaining .. " ثانية"
            statusLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
        end
    end
end)

print("[MM2] جاهز!")
