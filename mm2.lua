-- == Murder Mystery 2 - Ultimate Auto Script ==
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- === الإعدادات ===
local PREFIX = "aret"
local HITBOX_SIZE = 999
local MAX_COINS = 50 -- ضع 40 إذا كانت الحقيبة تمتلئ عند 40

local isMurderer = false
local expandedPlayers = {}
local gui = nil
local startCoins = 0
local currentCoins = 0
local lastRole = "Innocent"

-- === 1. كشف الدور (البحث في كل مكان) ===
local function getRole(plr)
    local char = plr.Character
    if not char then return "Loading..." end
    
    local backpack = plr:FindFirstChildOfClass("Backpack")
    local playerGui = plr:FindFirstChildOfClass("PlayerGui")
    
    local function hasItem(itemName)
        if char:FindFirstChild(itemName) then return true end
        if backpack and backpack:FindFirstChild(itemName) then return true end
        if playerGui and playerGui:FindFirstChild(itemName, true) then return true end
        -- أحياناً توضع في workspace
        if workspace:FindFirstChild(itemName) then return true end
        return false
    end
    
    if hasItem("Knife") then return "Murderer" end
    if hasItem("Gun") or hasItem("Revolver") then return "Sheriff" end
    return "Innocent"
end

-- === 2. كشف العملات ===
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

-- === 4. إعادة التعيين ===
local function forceReset()
    print("[MM2] تم الوصول للحد الأقصى! إعادة تعيين...")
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
            task.wait(0.1) -- فحص سريع جداً
            
            local currentRole = getRole(LocalPlayer)
            currentCoins = getCoins()
            
            -- إذا كنت القاتل
            if currentRole == "Murderer" and not isMurderer then
                isMurderer = true
                print("[MM2] أنت القاتل الآن! تفعيل الهيت بوكس...")
                -- تطبيق الهيت بوكس فوراً على الجميع
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer then applyHitbox(plr) end
                end
            -- إذا انتهى دور القاتل (بداية راوند جديد)
            elseif currentRole ~= "Murderer" and isMurderer then
                isMurderer = false
                for plr in pairs(expandedPlayers) do resetHitbox(plr) end
                expandedPlayers = {}
                -- حفظ رصيد العملات عند بداية الراوند الجديد
                startCoins = currentCoins
                print("[MM2] راوند جديد. رصيد البداية:", startCoins)
            end
            
            -- الحفاظ على الهيت بوكس إذا كنت القاتل
            if isMurderer then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and not (plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower()) then
                        if not expandedPlayers[plr] then applyHitbox(plr) end
                    end
                end
            end
            
            -- حساب العملات وإعادة التعيين
            if not isMurderer and startCoins > 0 then
                local collected = currentCoins - startCoins
                if collected >= MAX_COINS then
                    forceReset()
                    startCoins = currentCoins -- تصفير الحساب
                end
            end
        end
    end)
end

-- === 6. الواجهة ===
local function createGui()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "MM2_Ultimate"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local Frame = Instance.new("Frame")
    Frame.Size = UDim2.new(0, 240, 0, 130)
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
    title.Text = "🔪 MM2 Ultimate"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 15
    title.Parent = Frame

    local roleLabel = Instance.new("TextLabel")
    roleLabel.Size = UDim2.new(1, 0, 0, 25)
    roleLabel.Position = UDim2.new(0, 0, 0, 30)
    roleLabel.BackgroundTransparency = 1
    roleLabel.Text = "الدور: ..."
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
    statusLabel.Text = "الحالة: ينتظر..."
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
                statusLabel.Text = "الحالة: قاتل (Hitbox 999)"
                statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            else
                local collected = currentCoins - startCoins
                if collected < 0 then collected = 0 end
                statusLabel.Text = "تم جمع: " .. collected .. " / " .. MAX_COINS
                statusLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
            end
        end
    end)
    return ScreenGui
end

-- === التشغيل ===
print("[MM2] بدء التشغيل...")
gui = createGui()
startCoins = getCoins()
mainLoop()
