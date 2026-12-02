-- == MM2 Auto (Coins Reset) ==
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local PREFIX = "aret"
local HITBOX_SIZE = 999
local BAG_LIMIT = 50 -- الحد الأقصى للعملات (غيرها لـ 40 إذا تريد)

local isMurderer = false
local expandedPlayers = {}
local roundStartTime = 0
local isInGame = false
local currentBagCount = 0
local lastResetTime = 0

-- === دالة البحث عن السكين ===
local function checkIfMurderer()
    local char = LocalPlayer.Character
    if not char then return false end
    if char:FindFirstChild("Knife") then return true end
    
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack and backpack:FindFirstChild("Knife") then return true end
    
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        local bpUI = playerGui:FindFirstChild("BackpackUI")
        if bpUI and bpUI:FindFirstChild("Knife", true) then return true end
        if playerGui:FindFirstChild("Knife", true) then return true end
    end
    return false
end

-- === دالة حساب العملات (تفتش في كل مكان) ===
local function getBagCount()
    local count = 0
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    
    -- 1. إذا كانت العملات تظهر كأدوات في الحقيبة (نادراً)
    if backpack then 
        for _, item in ipairs(backpack:GetChildren()) do
            -- نتجاهل أدوات اللعب Toys، ونحسب فقط العملات (Coins)
            if item.Name:lower():find("coin") or item.Name:lower():find("money") or item.Name:lower():find("cash") then
                count = count + 1
            end
        end
    end
    
    -- 2. إذا كانت العملات عبارة عن مجلد في الواجهة (شائع جداً)
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        local bpUI = playerGui:FindFirstChild("BackpackUI")
        if bpUI then 
            -- نحسب العناصر التي بداخل مجلد الحقيبة
            local items = 0
            for _, child in ipairs(bpUI:GetChildren()) do
                if child:IsA("Frame") or child:IsA("ImageLabel") then
                    items = items + 1
                end
            end
            count = count + items
        end
    end
    
    return count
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
    print("[MM2] تم الوصول للحد الأقصى من العملات! إعادة تعيين...")
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.Health = 0 end
    end
end

-- === التحقق من اللعب ===
local function checkIsInGame()
    local char = LocalPlayer.Character
    if not char then return false end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end
    
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        if playerGui:FindFirstChild("SpectateGUI") or playerGui:FindFirstChild("VotingGUI") then
            return false
        end
    end
    return true
end

-- === الحلقة الرئيسية ===
task.spawn(function()
    while true do
        task.wait(0.5) -- فحص كل نصف ثانية
        
        local currentlyInGame = checkIsInGame()
        
        if not currentlyInGame then
            if isInGame then
                isInGame = false
                isMurderer = false
                for plr in pairs(expandedPlayers) do resetHitbox(plr) end
                expandedPlayers = {}
                currentBagCount = 0
            end
        else
            if not isInGame then
                isInGame = true
                roundStartTime = tick()
                isMurderer = false
                currentBagCount = 0
            end
            
            local amIMurderer = checkIfMurderer()
            
            if amIMurderer and not isMurderer then
                isMurderer = true
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer then applyHitbox(plr) end
                end
            elseif isMurderer and amIMurderer then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and not (plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower()) then
                        if not expandedPlayers[plr] then applyHitbox(plr) end
                    end
                end
            end
            
            -- تحديث عدد العملات
            currentBagCount = getBagCount()
            
            -- إذا لم نكن القاتل والعداد وصل للحد الأقصى
            if not isMurderer and currentBagCount >= BAG_LIMIT then
                if (tick() - lastResetTime) > 3 then -- نمنع القتل المتكرر
                    print("[MM2] الحقيبة ممتلئة ("..currentBagCount..")! إعادة تعيين...")
                    forceReset()
                    lastResetTime = tick()
                    roundStartTime = tick()
                end
            end
            
            -- حل احتياطي بالمؤقت (إذا لم يكتشف العملات)
            if not isMurderer and (tick() - roundStartTime) > 240 then 
                forceReset()
                roundStartTime = tick()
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
title.Text = "🔪 MM2 Auto (Coins)"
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
bagLabel.Text = "العملات: 0 / " .. BAG_LIMIT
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
            statusLabel.Text = "الحالة: لوبي / تصويت"
        else
            bagLabel.Text = "العملات: " .. currentBagCount .. " / " .. BAG_LIMIT
            
            if isMurderer then
                roleLabel.Text = "الدور: Murderer"
                roleLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
                statusLabel.Text = "قاتل (لن يتم إعادة التعيين)"
                statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            else
                roleLabel.Text = "الدور: Innocent / Sheriff"
                roleLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
                statusLabel.Text = "سيتم إعادة التعيين عند " .. BAG_LIMIT
                statusLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
            end
        end
    end
end)

print("[MM2] جاهز! (نظام العملات مفعل)")
