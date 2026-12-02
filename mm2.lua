-- == Murder Mystery 2 - سكريبت مخصص (إصدار تعليمي) ==
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- === الإعدادات ===
local PREFIX = "aret"        -- بادئة الاسم المستثناة
local HITBOX_SIZE = 999      -- حجم منطقة الاصطدام
local BAG_FULL_THRESHOLD = 50 -- عتبة إعادة تعيين الحقيبة

-- === الحالة ===
local isMurderer = false
local expandedPlayers = {}
local gui = nil

-- === 1. اكتشاف الدور ===
local function getRole(plr)
    local char = plr.Character
    if not char then return "None" end
    local backpack = plr:FindFirstChildOfClass("Backpack")
    local function hasTool(name)
        return (char:FindFirstChild(name)) or (backpack and backpack:FindFirstChild(name))
    end
    if hasTool("Knife") then return "Murderer" end
    if hasTool("Gun") or hasTool("Revolver") then return "Sheriff" end
    return "Innocent"
end

-- === 2. إعادة تعيين الشخصية عند امتلاء الحقيبة (لغير القاتل) ===
local function checkInventoryReset()
    if isMurderer then return end
    local char = LocalPlayer.Character
    if not char then return end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if backpack and humanoid then
        local itemCount = #backpack:GetChildren()
        if itemCount >= BAG_FULL_THRESHOLD then
            humanoid.Health = 0
            print("[MM2] الحقيبة وصلت لـ " .. itemCount .. "، تمت إعادة تعيين الشخصية")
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
    print("[MM2] بدأت جولة جديدة")
    for plr in pairs(expandedPlayers) do resetHitbox(plr) end
    expandedPlayers = {}
    task.wait(1)
    local myRole = getRole(LocalPlayer)
    isMurderer = (myRole == "Murderer")
    print("[MM2] دوري:", myRole)
    if isMurderer then
        for _, plr in ipairs(Players:GetPlayers()) do
            applyHitbox(plr)
        end
    end
end

local function hookRoundStart()
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if Remotes then
        local Gameplay = Remotes:FindFirstChild("Gameplay")
        if Gameplay then
            local RoundStart = Gameplay:FindFirstChild("RoundStart")
            if RoundStart then
                RoundStart.OnClientEvent:Connect(onRoundStart)
                print("[MM2] تم الاتصال بحدث بداية الجولة")
                return
            end
        end
    end
    print("[MM2] لم يتم العثور على الحدث، سيتم استخدام المراقبة الدورية")
    task.spawn(function()
        while true do
            task.wait(5)
            local role = getRole(LocalPlayer)
            if role == "Murderer" and not isMurderer then onRoundStart()
            elseif role ~= "Murderer" and isMurderer then onRoundStart() end
        end
    end)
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

-- === 7. إنشاء الواجهة ===
local function createGui()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "MM2_Control"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local Frame = Instance.new("Frame")
    Frame.Size = UDim2.new(0, 250, 0, 160)
    Frame.Position = UDim2.new(0, 20, 0.5, -80)
    Frame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    Frame.BorderSizePixel = 0
    Frame.Parent = ScreenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = Frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 35)
    title.BackgroundTransparency = 1
    title.Text = "🔪 MM2 Control"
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

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(1, 0, 0, 25)
    statusLabel.Position = UDim2.new(0, 0, 0, 70)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "الحالة: يعمل"
    statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.TextSize = 14
    statusLabel.Parent = Frame

    task.spawn(function()
        while gui and gui.Parent do
            task.wait(0.5)
            local role = getRole(LocalPlayer)
            roleLabel.Text = "الدور: " .. role
            roleLabel.TextColor3 = role == "Murderer" and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(200, 200, 200)
        end
    end)

    return ScreenGui
end

-- === التشغيل ===
print("[MM2] بدء تشغيل السكريبت...")
gui = createGui()
hookRoundStart()
Players.PlayerAdded:Connect(onPlayerAdded)
mainLoop()
print("[MM2] السكريبت جاهز")