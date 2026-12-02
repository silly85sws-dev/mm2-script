-- == Murder Mystery 2 - Ultimate Smart Auto ==
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Workspace = game:GetService("Workspace")

-- === الإعدادات ===
local PREFIX = "aret"
local HITBOX_SIZE = 999
local COIN_LIMIT = 40 -- عدد العملات الذي إذا وصلته يتم إعادة التعيين (40 أو 50)

local isMurderer = false
local expandedPlayers = {}
local startCoins = 0

-- === 1. كشف الدور (بحث عميق) ===
local function getRole(plr)
    local char = plr.Character
    if not char then return "None" end
    
    local backpack = plr:FindFirstChildOfClass("Backpack")
    local playerGui = plr:FindFirstChildOfClass("PlayerGui")
    
    -- بحث متعمق جداً (نفس طريقة السكريبت المشفر)
    local function hasItem(itemName)
        -- في الشخصية
        if char:FindFirstChild(itemName) then return true end
        -- في الحقيبة
        if backpack and backpack:FindFirstChild(itemName) then return true end
        -- في الواجهة (بشكل متعمق)
        if playerGui then
            local found = playerGui:FindFirstChild(itemName, true)
            if found then return true end
        end
        -- في الـ Workspace (بعض السيرفرات تضعها هنا)
        if Workspace:FindFirstChild(itemName) then return true end
        
        return false
    end
    
    if hasItem("Knife") then return "Murderer" end
    if hasItem("Gun") or hasItem("Revolver") then return "Sheriff" end
    return "Innocent"
end

-- === 2. كشف العملات (رصيد البداية) ===
local function getCoins()
    local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
    if leaderstats then
        local coins = leaderstats:FindFirstChild("Coins") or leaderstats:FindFirstChild("Money")
        if coins then return coins.Value end
    end
    return 0
end

-- === 3. تطبيق الهيت بوكس ===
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

-- === 4. إعادة تعيين الشخصية ===
local function forceReset()
    print("[MM2] الحقيبة ممتلئة (" .. COIN_LIMIT .. ")! إعادة تعيين...")
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.Health = 0 end
    end
    task.wait(0.5)
    LocalPlayer:LoadCharacter()
end

-- === 5. الحلقة الرئيسية ===
task.spawn(function()
    while true do
        task.wait(0.1)
        
        local currentRole = getRole(LocalPlayer)
        local currentCoins = getCoins()
        
        -- 1. إذا أصبحت القاتل
        if currentRole == "Murderer" and not isMurderer then
            isMurderer = true
            print("[MM2] أنت القاتل الآن! تفعيل الهيت بوكس...")
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then applyHitbox(plr) end
            end
        -- 2. إذا انتهى دور القاتل (بداية راوند جديد)
        elseif currentRole ~= "Murderer" and isMurderer then
            isMurderer = false
            for plr in pairs(expandedPlayers) do resetHitbox(plr) end
            expandedPlayers = {}
            startCoins = currentCoins -- حفظ رصيد بداية الراوند الجديد
        end
        
        -- 3. الحفاظ على الهيت بوكس إذا كنت القاتل
        if isMurderer then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and not (plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower()) then
                    if not expandedPlayers[plr] then applyHitbox(plr) end
                end
            end
        end
        
        -- 4. فحص العملات (إذا لست القاتل)
        if not isMurderer then
            -- إذا كان الرصيد الحالي أكبر من البداية بـ 40 عملة
            if currentCoins - startCoins >= COIN_LIMIT and startCoins > 0 then
                forceReset()
                startCoins = currentCoins
            end
        end
    end
end)

-- === 6. الواجهة ===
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
title.Text = "🔪 MM2 Auto (Deep)"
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
        local role = getRole(LocalPlayer)
        local coins = getCoins()
        
        roleLabel.Text = "الدور: " .. role
        roleLabel.TextColor3 = role == "Murderer" and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(100, 255, 100)
        
        if isMurderer then
            statusLabel.Text = "قاتل (Hitbox ON)"
            statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
        else
            local collected = coins - startCoins
            if collected < 0 then collected = 0 end
            statusLabel.Text = "تم جمع: " .. collected .. " / " .. COIN_LIMIT
            statusLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
        end
    end
end)

print("[MM2] بدء التشغيل...")
startCoins = getCoins()
