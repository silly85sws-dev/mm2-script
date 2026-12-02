-- == Murder Mystery 2 - سكريبت مخصص (نسخة محسنة) ==
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local UserInputService = game:GetService("UserInputService")

-- === الإعدادات ===
local PREFIX = "aret"
local HITBOX_SIZE = 999
local BAG_FULL_THRESHOLD = 50 -- عتبة إعادة التعيين

local isMurderer = false
local expandedPlayers = {}
local gui = nil

-- === 1. اكتشاف الدور (محسن) ===
local function getRole(plr)
    local char = plr.Character
    if not char then return "None" end
    
    local backpack = plr:FindFirstChildOfClass("Backpack")
    local function hasTool(name)
        -- البحث في الشخصية
        if char:FindFirstChild(name) then return true end
        -- البحث في الحقيبة
        if backpack and backpack:FindFirstChild(name) then return true end
        -- البحث في PlayerGui (بعض السيرفرات تخفي الأسلحة هنا)
        local pg = plr:FindFirstChildOfClass("PlayerGui")
        if pg and pg:FindFirstChild(name) then return true end
        
        return false
    end
    
    if hasTool("Knife") then return "Murderer" end
    if hasTool("Gun") or hasTool("Revolver") then return "Sheriff" end
    return "Innocent"
end

-- === 2. إعادة تعيين الشخصية عند امتلاء الحقيبة ===
local lastPrintedCount = 0
local function checkInventoryReset()
    if isMurderer then return end
    
    local char = LocalPlayer.Character
    if not char then return end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    
    if backpack then
        local itemCount = #backpack:GetChildren()
        
        -- طباعة العدد في الكونسول كل مرة يتغير فيها (لمعرفة الرقم الحقيقي)
        if itemCount ~= lastPrintedCount and itemCount > 10 then
            print("[MM2] عدد عناصر الحقيبة الحالي:", itemCount)
            lastPrintedCount = itemCount
        end
        
        if itemCount >= BAG_FULL_THRESHOLD then
            print("[MM2] الحقيبة وصلت لـ " .. itemCount .. "، جاري القتل...")
            -- محاولة إعادة التعيين بطريقتين
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            if humanoid then
                humanoid.Health = 0
                char:BreakJoints()
            end
            LocalPlayer:LoadCharacter() -- طريقة بديلة
        end
    end
end

-- === 3. توسيع منطقة الاصطدام ===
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

-- === 4. مراقبة بداية الجولة ===
local function onRoundStart()
    print("[MM2] بدأت جولة جديدة (مراقبة...).")
    for plr in pairs(expandedPlayers) do resetHitbox(plr) end
    expandedPlayers = {}
    isMurderer = false
    
    task.wait(3) -- ننتظر 3 ثواني حتى تظهر الأسلحة
    
    local myRole = getRole(LocalPlayer)
    isMurderer = (myRole == "Murderer")
    print("[MM2] دوري الحالي هو:", myRole)
    
    if isMurderer then
        for _, plr in ipairs(Players:GetPlayers()) do
            applyHitbox(plr)
        end
    end
end

-- === 5. مراقبة اللاعبين الجدد ===
local function onPlayerAdded(plr)
    plr.CharacterAdded:Connect(function()
        task.wait(1)
        if isMurderer then applyHitbox(plr) end
    end)
end

-- === 6. الحلقة الرئيسية ===
local function mainLoop()
    task.spawn(function()
        while true do
            task.wait(0.5)
            
            -- كشف دوري مستمر (لأن الراوند قد يبدأ بدون إشعار)
            local currentRole = getRole(LocalPlayer)
            if currentRole == "Murderer" and not isMurderer then
                onRoundStart()
            elseif currentRole ~= "Murderer" and isMurderer then
                isMurderer = false
                for plr in pairs(expandedPlayers) do resetHitbox(plr) end
                expandedPlayers = {}
            end

            if isMurderer then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and not (plr.Name:sub(1, #PREFIX):lower() == PREFIX:lower()) then
                        if not expandedPlayers[plr] then applyHitbox(plr) end
                    end
                end
            end
            
            checkInventoryReset()
        end
    end)
end

-- === 7. إنشاء الواجهة القابلة للسحب ===
local function createGui()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "MM2_Control"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local Frame = Instance.new("Frame")
    Frame.Size = UDim2.new(0, 250, 0, 120)
    Frame.Position = UDim2.new(0, 20, 0.3, 0)
    Frame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    Frame.BorderSizePixel = 0
    Frame.Active = true -- مهم للسحب
    Frame.Draggable = true -- ميزة السحب المدمجة في روبلوكس
    Frame.Parent = ScreenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = Frame

    -- العنوان (مكان السحب)
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 35)
    title.BackgroundTransparency = 1
    title.Text = "🔪 MM2 Control (اسحبني)"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 16
    title.Parent = Frame

    local roleLabel = Instance.new("TextLabel")
    roleLabel.Size = UDim2.new(1, 0, 0, 25)
    roleLabel.Position = UDim2.new(0, 0, 0, 40)
    roleLabel.BackgroundTransparency = 1
    roleLabel.Text = "الدور: جاري الكشف..."
    roleLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    roleLabel.Font = Enum.Font.Gotham
    roleLabel.TextSize = 14
    roleLabel.Parent = Frame

    local bagLabel = Instance.new("TextLabel")
    bagLabel.Size = UDim2.new(1, 0, 0, 25)
    bagLabel.Position = UDim2.new(0, 0, 0, 70)
    bagLabel.BackgroundTransparency = 1
    bagLabel.Text = "الحقيبة: 0"
    bagLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    bagLabel.Font = Enum.Font.Gotham
    bagLabel.TextSize = 14
    bagLabel.Parent = Frame

    -- تحديث الواجهة
    task.spawn(function()
        while gui and gui.Parent do
            task.wait(0.5)
            local role = getRole(LocalPlayer)
            roleLabel.Text = "الدور: " .. role
            roleLabel.TextColor3 = role == "Murderer" and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(100, 255, 100)
            
            local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
            if bp then
                bagLabel.Text = "الحقيبة: " .. #bp:GetChildren()
            end
        end
    end)

    return ScreenGui
end

-- === التشغيل ===
print("[MM2] بدء تشغيل السكريبت...")
gui = createGui()
Players.PlayerAdded:Connect(onPlayerAdded)
mainLoop()
print("[MM2] السكريبت جاهز")
