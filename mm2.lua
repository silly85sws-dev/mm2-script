-- == MM2 Ultimate Brute Force (Fixed Prefix) ==
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local PREFIX = "aret" -- البادئة المستثناة
local HITBOX_SIZE = 999
local COIN_LIMIT = 50

local isMurderer = false
local expandedPlayers = {}
local currentCoins = 0

-- === 1. دالة التحقق من البادئة (محدثة) ===
local function isPrefixExcluded(name)
    local lowerName = string.lower(name)
    local lowerPrefix = string.lower(PREFIX)
    -- نتحقق إذا كانت أول 4 حروف من الاسم تطابق كلمة aret
    return string.sub(lowerName, 1, #lowerPrefix) == lowerPrefix
end

-- === 2. كشف القاتل ===
local function checkIfMurderer()
    local char = LocalPlayer.Character
    if not char then return false end
    
    if char:FindFirstChild("Knife") or char:FindFirstChild("KnifeTool") or char:FindFirstChild("EliteKnife") then return true end
    
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack and (backpack:FindFirstChild("Knife") or backpack:FindFirstChild("KnifeTool")) then 
        return true 
    end
    
    local knifeImage = PlayerGui:FindFirstChild("KnifeIcon", true)
    if knifeImage and knifeImage.Visible then return true end
    
    return false
end

-- === 3. كشف العملات ===
local function getCoins()
    local coinsLabel = PlayerGui:FindFirstChild("Coins", true)
    if coinsLabel and coinsLabel:IsA("TextLabel") then
        local numText = string.gsub(coinsLabel.Text, "[^%d]", "")
        local num = tonumber(numText)
        if num then return num end
    end
    return 0
end

-- === 4. تطبيق الهيت بوكس (مع استثناء aret) ===
local function applyHitbox(plr)
    if plr == LocalPlayer then return end
    -- التحقق الدقيق من الاسم
    if isPrefixExcluded(plr.Name) then 
        print("[MM2] تم استثناء اللاعب: " .. plr.Name .. " (يبدأ بـ aret)")
        return 
    end
    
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

-- === 5. إعادة التعيين ===
local function forceReset()
    print("[MM2] إعادة تعيين (Reset)...")
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.Health = 0 end
    end
end

-- === 6. الحلقة الرئيسية ===
task.spawn(function()
    while true do
        task.wait(0.2)
        
        local amIMurderer = checkIfMurderer()
        
        if amIMurderer and not isMurderer then
            isMurderer = true
            print("[MM2] أنت القاتل! تفعيل الهيت بوكس...")
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then applyHitbox(plr) end
            end
        elseif isMurderer and amIMurderer then
            for _, plr in ipairs(Players:GetPlayers()) do
                -- نستخدم دالة isPrefixExcluded هنا أيضاً
                if plr ~= LocalPlayer and not isPrefixExcluded(plr.Name) then
                    if not expandedPlayers[plr] then applyHitbox(plr) end
                end
            end
        elseif isMurderer and not amIMurderer then
            isMurderer = false
            print("[MM2] انتهى دور القاتل. إزالة الهيت بوكس.")
            for plr in pairs(expandedPlayers) do resetHitbox(plr) end
            expandedPlayers = {}
        end
        
        -- العملات
        if not isMurderer then
            local newCoins = getCoins()
            if newCoins > 0 then
                currentCoins = newCoins
            end
            
            if currentCoins >= COIN_LIMIT then
                forceReset()
                currentCoins = 0
            end
        end
    end
end)

-- === 7. الواجهة ===
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MM2_Auto"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 240, 0, 110)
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
title.Text = "🔪 MM2 Auto (Prefix Fixed)"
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

local bagLabel = Instance.new("TextLabel")
bagLabel.Size = UDim2.new(1, 0, 0, 25)
bagLabel.Position = UDim2.new(0, 0, 0, 55)
bagLabel.BackgroundTransparency = 1
bagLabel.Text = "العملات: 0 / " .. COIN_LIMIT
bagLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
bagLabel.Font = Enum.Font.Gotham
bagLabel.TextSize = 13
bagLabel.Parent = Frame

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, 0, 0, 25)
statusLabel.Position = UDim2.new(0, 0, 0, 80)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "الحالة: ينتظر..."
statusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.Parent = Frame

task.spawn(function()
    while ScreenGui.Parent do
        task.wait(0.5)
        
        bagLabel.Text = "العملات: " .. currentCoins .. " / " .. COIN_LIMIT
        
        if isMurderer then
            roleLabel.Text = "الدور: Murderer"
            roleLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            statusLabel.Text = "قاتل (Hitbox 999 مفعل)"
            statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
        else
            roleLabel.Text = "الدور: Innocent / Sheriff"
            roleLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
            statusLabel.Text = "سيتم إعادة التعيين عند " .. COIN_LIMIT
            statusLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
        end
    end
end)

print("[MM2] جاهز! (تم إصلاح استثناء aret)")
