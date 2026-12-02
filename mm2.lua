-- == Murder Mystery 2 - النسخة التلقائية 100% ==
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- === الإعدادات ===
local PREFIX = "aret"       -- البادئة التي لا نريد قتل أصحابها
local HITBOX_SIZE = 999     -- حجم الهيت بوكس
local BAG_FULL_THRESHOLD = 40 -- (جعلتها 40 لضمان الأمان، لأنك قلت أنها تمتلئ أحياناً عند 40)

local isMurderer = false
local expandedPlayers = {}
local gui = nil
local currentBagCount = 0

-- === دالة كشف الدور الخارقة (تفتش في كل مكان) ===
local function getRole(plr)
    local char = plr.Character
    if not char then return "Loading..." end
    
    local backpack = plr:FindFirstChildOfClass("Backpack")
    local playerGui = plr:FindFirstChildOfClass("PlayerGui")
    
    -- دالة بحث متعمقة
    local function hasItem(itemName)
        if char:FindFirstChild(itemName) then return true end
        if backpack and backpack:FindFirstChild(itemName) then return true end
        if playerGui and playerGui:FindFirstChild(itemName, true) then return true end
        return false
    end
    
    if hasItem("Knife") then return "Murderer" end
    if hasItem("Gun") or hasItem("Revolver") then return "Sheriff" end
    return "Innocent"
end

-- === دالة عد العناصر (تفتش في واجهة اللعبة) ===
local function getBagCount()
    local count = 0
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then count = count + #backpack:GetChildren() end
    
    -- البحث في واجهة اللعبة عن مجلد الجرد
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        local inv = playerGui:FindFirstChild("Inventory", true)
        if inv then count = count + #inv:GetChildren() end
    end
    return count
end

-- === توسيع الهيت بوكس ===
local function applyHitbox(plr)
    if plr == LocalPlayer then return end
    if plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower() then return end -- استثناء بادئة aret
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

-- === إعادة تعيين الشخصية (تلقائي) ===
local function forceReset()
    print("[MM2] الحقيبة ممتلئة! جاري إعادة التعيين تلقائياً...")
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.Health = 0 end
    end
    task.wait(0.5)
    LocalPlayer:LoadCharacter()
end

-- === الحلقة الرئيسية (تعمل في الخلفية دائماً) ===
local function mainLoop()
    task.spawn(function()
        while true do
            task.wait(0.2) -- فحص سريع جداً
            
            currentBagCount = getBagCount()
            local currentRole = getRole(LocalPlayer)
            
            -- التحقق من الدور
            if currentRole == "Murderer" and not isMurderer then
                isMurderer = true
                print("[MM2] أنت القاتل الآن!")
            elseif currentRole ~= "Murderer" and isMurderer then
                isMurderer = false
                for plr in pairs(expandedPlayers) do resetHitbox(plr) end
                expandedPlayers = {}
            end

            -- إذا كنت القاتل، طبق الهيت بوكس على الجميع
            if isMurderer then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and not (plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower()) then
                        if not expandedPlayers[plr] then applyHitbox(plr) end
                    end
                end
            end
            
            -- إذا لم تكن القاتل، وقامت الحقيبة بالامتلاء، أعد التعيين
            if not isMurderer and currentBagCount >= BAG_FULL_THRESHOLD then
                forceReset()
            end
        end
    end)
end

-- === واجهة العرض فقط (بدون أزرار) ===
local function createGui()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "MM2_Auto"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local Frame = Instance.new("Frame")
    Frame.Size = UDim2.new(0, 220, 0, 100)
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
    title.Text = "🔪 MM2 Auto"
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
    bagLabel.Text = "العناصر: 0"
    bagLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    bagLabel.Font = Enum.Font.Gotham
    bagLabel.TextSize = 13
    bagLabel.Parent = Frame

    task.spawn(function()
        while gui and gui.Parent do
            task.wait(0.5)
            local role = getRole(LocalPlayer)
            roleLabel.Text = "الدور: " .. role
            roleLabel.TextColor3 = role == "Murderer" and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(100, 255, 100)
            bagLabel.Text = "العناصر: " .. currentBagCount
        end
    end)

    return ScreenGui
end

-- === التشغيل ===
print("[MM2] بدء التشغيل التلقائي...")
gui = createGui()
mainLoop()
print("[MM2] جاهز!")
