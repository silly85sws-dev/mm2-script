-- == MM2 Simple 3-Minute Reset Timer ==
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- وقت الانتظار (بالثواني)
local WAIT_TIME = 180 -- 180 ثانية = 3 دقائق
local timeLeft = WAIT_TIME

-- === دالة إعادة تعيين الشخصية ===
local function resetCharacter()
    print("[MM2] انتهى الوقت! جاري إعادة تعيين الشخصية...")
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then 
            humanoid.Health = 0 
        end
    end
end

-- === الحلقة الرئيسية (المؤقت) ===
task.spawn(function()
    while true do
        task.wait(1) -- ننتظر ثانية واحدة كل دورة
        
        -- إذا وصلنا للصفر، نعيد التعيين ونصفّر المؤقت
        if timeLeft <= 0 then
            resetCharacter()
            timeLeft = WAIT_TIME -- إعادة ضبط المؤقت فوراً
            task.wait(3) -- ننتظر 3 ثواني حتى يظهر اللاعب من جديد
        else
            timeLeft = timeLeft - 1
        end
    end
end)

-- === الواجهة (شاشة المؤقت) ===
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MM2_Timer"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 200, 0, 90)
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
title.Text = "⏱️ مؤقت الريسيت"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = Frame

local timerLabel = Instance.new("TextLabel")
timerLabel.Size = UDim2.new(1, 0, 0, 50)
timerLabel.Position = UDim2.new(0, 0, 0, 30)
timerLabel.BackgroundTransparency = 1
timerLabel.Text = "03:00"
timerLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
timerLabel.Font = Enum.Font.GothamBold
timerLabel.TextSize = 26
timerLabel.Parent = Frame

-- === تحديث الواجهة كل ثانية ===
task.spawn(function()
    while ScreenGui.Parent do
        task.wait(0.5) -- نحدث الشاشة بنصف ثانية لضمان الدقة
        
        -- تحويل الثواني إلى دقائق وثواني (مثلاً 180 -> 03:00)
        local minutes = math.floor(timeLeft / 60)
        local seconds = timeLeft % 60
        
        -- تنسيق النص ليظهر بشكل جميل (03:00)
        timerLabel.Text = string.format("%02d:%02d", minutes, seconds)
        
        -- تغيير اللون إلى الأحمر عندما يقل الوقت عن دقيقة
        if timeLeft <= 60 then
            timerLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
        else
            timerLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
        end
    end
end)

print("[MM2] السكريبت عمل! المؤقت يبدأ من 3 دقائق.")
