-- == Murder Mystery 2 - النسخة الذكية (تلقائية 100%) ==
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- === الإعدادات ===
local PREFIX = "aret"       -- استثناء الأسماء التي تبدأ بـ aret
local HITBOX_SIZE = 999     -- حجم الهيت بوكس
local COIN_LIMIT = 50       -- عدد العملات الذي إذا وصلته يتم إعادة التعيين (غيرها لـ 40 إذا تريد)

local isMurderer = false
local expandedPlayers = {}
local gui = nil

-- متغيرات العملات
local startCoins = 0
local currentCoins = 0

-- === 1. دالة كشف الدور (تفحص كل شيء) ===
local function getRole(plr)
    local char = plr.Character
    if not char then return "Loading..." end
    
    local backpack = plr:FindFirstChildOfClass("Backpack")
    local playerGui = plr:FindFirstChildOfClass("PlayerGui")
    
    -- دالة تبحث عن الأداة في كل مكان
    local function hasItem(itemName)
        if char:FindFirstChild(itemName) then return true end
        if backpack and backpack:FindFirstChild(itemName) then return true end
        -- البحث المتعمق في الواجهة
        if playerGui and playerGui:FindFirstChild(itemName, true) then return true end
        return false
    end
    
    if hasItem("Knife") then return "Murderer" end
    if hasItem("Gun") or hasItem("Revolver") then return "Sheriff" end
    return "Innocent"
end

-- === 2. دالة حساب العملات ===
local function getCoins()
    local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
    if leaderstats then
        -- في MM2 العملة غالباً تسمى Coins أو Money
        local coins = leaderstats:FindFirstChild("Coins") or leaderstats:FindFirstChild("Money")
        if coins then return coins.Value end
    end
    return nil
end

-- === 3. توسيع الهيت بوكس ===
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
    print("[MM2] وصلت للحد المطلوب! جاري إعادة التعيين...")
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.Health = 0 end
    end
    task.wait(0.5)
    LocalPlayer:LoadCharacter()
end

-- === 5. الحلقة الرئيسية ===
local function mainLoop()
    task.spawn(function()
        while true do
            task.wait(0.2) -- فحص سريع
            
            -- تحديث العملات
            local coinsValue = getCoins()
            if coinsValue then
                currentCoins = coinsValue
            end
            
            -- كشف الدور
            local currentRole = getRole(LocalPlayer)
            
            -- إذا تغير الدور إلى Murderer
            if currentRole == "Murderer" and not isMurderer then
                isMurderer = true
                print("[MM2] أنت القاتل الآن!")
            -- إذا تغير الدور من Murderer إلى شيء آخر (بداية راوند جديد)
            elseif currentRole ~= "Murderer" and isMurderer then
                isMurderer = false
                for plr in pairs(expandedPlayers) do resetHitbox(plr) end
                expandedPlayers = {}
                -- حفظ رصيد العملات عند بداية الراوند الجديد
                startCoins = currentCoins 
                print("[MM2] بداية راوند جديد. رصيد البداية:", startCoins)
            end

            -- إذا كنت القاتل، قم بتوسيع الهيت بوكس للجميع
            if isMurderer then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and not (plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower()) then
                        if not expandedPlayers[plr] then applyHitbox(plr) end
                    end
                end
            end
            
            -- حساب الفرق في العملات
            if not isMurderer and startCoins > 0 and currentCoins > 0 then
                local collected = currentCoins - startCoins
                if collected >= COIN_LIMIT then
                    forceReset()
                    startCoins = currentCoins -- تصفير العداد لتفادي القتل المتكرر
                end
            end
        end
    end)
end

-- === 6. الواجهة (للعرض فقط) ===
local function createGui()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "MM2_Auto"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local Frame = Instance.new("Frame")
    Frame.Size = UDim2.new(0, 220, 0, 110)
    Frame.Position = UDim2.new(0, 20, 0.3, 0)
    Frame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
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
    title.Text = "🔪 MM2 Smart Auto"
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

    local coinLabel = Instance.new("TextLabel")
    coinLabel.Size = UDim2.new(1, 0, 0, 25)
    coinLabel.Position = UDim2.new(0, 0, 0, 55)
    coinLabel.BackgroundTransparency = 1
    coinLabel.Text = "العملات: 0"
    coinLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
    coinLabel.Font = Enum.Font.Gotham
    coinLabel.TextSize = 13
    coinLabel.Parent = Frame

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(1, 0, 0, 25)
    statusLabel.Position = UDim2.new(0, 0, 0, 80)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "الحالة: ينتظر الراوند..."
    statusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.TextSize = 12
    statusLabel.Parent = Frame

    task.spawn(function()
        while gui and gui.Parent do
            task.wait(0.5)
            local role = getRole(LocalPlayer)
            roleLabel.Text = "الدور: " .. role
            roleLabel.TextColor3 = role == "Murderer" and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(100, 255, 100)
            
            coinLabel.Text = "العملات: " .. currentCoins
            
            if isMurderer then
                statusLabel.Text = "الحالة: قاتل (Hitbox ON)"
                statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            else
                local collected = currentCoins - startCoins
                if collected < 0 then collected = 0 end
                statusLabel.Text = "تم جمع: " .. collected .. " / " .. COIN_LIMIT
                statusLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
            end
        end
    end)

    return ScreenGui
end

-- === التشغيل ===
print("[MM2] بدء التشغيل...")
gui = createGui()
startCoins = getCoins() or 0
mainLoop()
print("[MM2] جاهز!")
