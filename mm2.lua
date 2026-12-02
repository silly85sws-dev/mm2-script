-- == MM2 Auto (Fixed Roles & Coins) ==
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local PREFIX = "aret"
local HITBOX_SIZE = 999
local COIN_LIMIT = 50 -- الحد الأقصى للعملات

local isMurderer = false
local expandedPlayers = {}
local roundStartTime = 0
local isInGame = false
local currentCoins = 0
local lastResetTime = 0

-- === 1. دالة البحث عن السكين (في اليد أو الحقيبة فقط) ===
local function checkIfMurderer()
    local char = LocalPlayer.Character
    if not char then return false end
    
    -- البحث في يد اللاعب
    if char:FindFirstChild("Knife") then return true end
    
    -- البحث في الحقيبة (أحياناً تظهر هناك)
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack and backpack:FindFirstChild("Knife") then return true end
    
    return false
end

-- === 2. دالة حساب العملات (من الواجهة فقط) ===
local function getCoins()
    local count = 0
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        local bpUI = playerGui:FindFirstChild("BackpackUI")
        if bpUI then 
            -- نحسب العناصر التي بداخل الحقيبة
            for _, child in ipairs(bpUI:GetChildren()) do
                if child:IsA("Frame") or child:IsA("ImageLabel") then
                    count = count + 1
                end
            end
        end
    end
    return count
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
    print("[MM2] جاري إعادة التعيين...")
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.Health = 0 end
    end
end

-- === 5. التحقق من اللعب (هل نحن في اللعبة أم في التصويت؟) ===
local function checkIsInGame()
    local char = LocalPlayer.Character
    if not char then return false end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end
    
    -- إذا كانت واجهة التصويت موجودة، نحن لسنا في اللعب
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        if playerGui:FindFirstChild("SpectateGUI") or playerGui:FindFirstChild("VotingGUI") then
            return false
        end
    end
    return true
end

-- === 6. الحلقة الرئيسية ===
task.spawn(function()
    while true do
        task.wait(0.2) -- فحص سريع
        
        local currentlyInGame = checkIsInGame()
        
        -- إذا كنا في اللوبي أو التصويت
        if not currentlyInGame then
            if isInGame then
                -- تنظيف كل شيء عند الخروج
                isInGame = false
                isMurderer = false
                currentCoins = 0
                for plr in pairs(expandedPlayers) do resetHitbox(plr) end
                expandedPlayers = {}
            end
        else
            -- نحن داخل اللعبة
            if not isInGame then
                -- دخلنا راوند جديد
                isInGame = true
                roundStartTime = tick()
                isMurderer = false
                currentCoins = 0
            end
            
            -- فحص إذا كنا القاتل
            local amIMurderer = checkIfMurderer()
            
            if amIMurderer and not isMurderer then
                isMurderer = true
                print("[MM2] أنت القاتل! تفعيل الهيت بوكس...")
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer then applyHitbox(plr) end
                end
            elseif isMurderer and amIMurderer then
                -- الحفاظ على الهيت بوكس
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and not (plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower()) then
                        if not expandedPlayers[plr] then applyHitbox(plr) end
                    end
                end
            end
            
            -- تحديث عدد العملات
            currentCoins = getCoins()
            
            -- إذا لم نكن القاتل والعداد وصل للحد الأقصى
            if not isMurderer and currentCoins >= COIN_LIMIT then
                if (tick() - lastResetTime) > 3 then 
                    print("[MM2] تم جمع " .. currentCoins .. " عملة! إعادة تعيين...")
                    forceReset()
                    lastResetTime = tick()
                    roundStartTime = tick()
                end
            end
            
            -- حل احتياطي إذا لم تكتشف العملات (3 دقائق و 30 ثانية)
            if not isMurderer and (tick() - roundStartTime) > 210 then 
                forceReset()
                roundStartTime = tick()
            end
        end
    end
end)

-- === 7. الواجهة ===
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MM2_Auto"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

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
title.Text = "🔪 MM2 Auto (Clean)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = Frame

local roleLabel = Instance.new("TextLabel")
roleLabel.Size = UDim2.new(1, 0, 0, 25)
roleLabel.Position = UDim2.new(0, 0, 0, 30)
roleLabel.BackgroundTransparency = 1
roleLabel.Text = "الدور: --"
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
        
        if not isInGame then
            roleLabel.Text = "الدور: --"
            roleLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
            bagLabel.Text = "العملات: 0 / " .. COIN_LIMIT
            statusLabel.Text = "الحالة: لوبي / تصويت"
            statusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
        else
            bagLabel.Text = "العملات: " .. currentCoins .. " / " .. COIN_LIMIT
            
            if isMurderer then
                roleLabel.Text = "الدور: Murderer"
                roleLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
                statusLabel.Text = "قاتل (Hitbox مفعل)"
                statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            else
                roleLabel.Text = "الدور: Innocent / Sheriff"
                roleLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
                statusLabel.Text = "سيتم إعادة التعيين عند " .. COIN_LIMIT
                statusLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
            end
        end
    end
end)

print("[MM2] جاهز!")
