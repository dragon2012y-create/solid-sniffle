if getgenv().TwoK_MM2_Aim then pcall(getgenv().TwoK_MM2_Aim.Stop) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local CoreGui = (gethui and gethui()) or game:GetService("CoreGui")

local Hub = { Running = true, Conns = {} }
getgenv().TwoK_MM2_Aim = Hub

function Hub.Stop()
    Hub.Running = false
    for _, c in ipairs(Hub.Conns) do
        pcall(function() c:Disconnect() end)
    end
    if Hub.Gui then
        pcall(function() Hub.Gui:Destroy() end)
    end
end

-- สร้างปุ่มวงกลมลอยได้
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MM2CircleAimGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui
Hub.Gui = ScreenGui

local Btn = Instance.new("TextButton")
Btn.Name = "AimButton"
Btn.Size = UDim2.new(0, 60, 0, 60)
Btn.Position = UDim2.new(0.8, -30, 0.6, -30)
Btn.BackgroundColor3 = Color3.fromRGB(255, 40, 40)
Btn.Text = "🎯"
Btn.TextSize = 26
Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
Btn.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(1, 0)
UICorner.Parent = Btn

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(255, 255, 255)
UIStroke.Thickness = 2
UIStroke.Parent = Btn

-- ระบบลากปุ่ม
local dragging, dragInput, dragStart, startPos
Btn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Btn.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

Btn.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

table.insert(Hub.Conns, RunService.RenderStepped:Connect(function()
    if dragging and dragInput then
        local delta = dragInput.Position - dragStart
        Btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end))

-- ค้นหานักฆ่า
local function getMurderer()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local char = p.Character
            local hrp = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local hasKnife = false
                if char:FindFirstChild("Knife") or (char:FindFirstChildOfClass("Tool") and char:FindFirstChildOfClass("Tool").Name == "Knife") then
                    hasKnife = true
                elseif char:GetAttribute("IsKnife") == true then
                    hasKnife = true
                elseif p.Backpack then
                    for _, t in ipairs(p.Backpack:GetChildren()) do
                        if t.Name == "Knife" or t:GetAttribute("IsKnife") == true then
                            hasKnife = true
                            break
                        end
                    end
                end
                if hasKnife then
                    return hrp
                end
            end
        end
    end
    return nil
end

-- กดปุ่มเพื่อยิงแบบทำนายการเคลื่อนไหว + ยิงรัว 3 นัด
Btn.MouseButton1Click:Connect(function()
    pcall(function()
        local char = LocalPlayer.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        -- หยิบปืนอัตโนมัติ
        local gun = char:FindFirstChild("Gun")
        if not gun and LocalPlayer.Backpack then
            gun = LocalPlayer.Backpack:FindFirstChild("Gun")
            if gun then
                gun.Parent = char
                task.wait(0.05)
            end
        end

        if not gun then return end
        local shootRemote = gun:FindFirstChild("Shoot")
        if not shootRemote then return end

        local targetHrp = getMurderer()
        if not targetHrp then return end

        -- ยิงรัว 3 นัดซ้อน พร้อมคำนวณ Velocity (ดักจังหวะวิ่ง/กระโดด)
        for i = 1, 3 do
            pcall(function()
                local att = hrp:FindFirstChild("GunRaycastAttachment")
                local originCF = att and att.WorldCFrame or hrp.CFrame
                
                -- ทำนายตำแหน่งล่วงหน้าตามความเร็วนักฆ่า
                local predictedPos = targetHrp.Position + (targetHrp.AssemblyLinearVelocity * 0.08)
                local targetCF = CFrame.new(predictedPos)

                shootRemote:FireServer(originCF, targetCF)
            end)
            task.wait(0.04)
        end
    end)
end)