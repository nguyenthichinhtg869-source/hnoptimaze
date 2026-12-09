--[[
    Tên: HNPS99 Optimaze🚀
    Chức năng: Tối ưu hóa toàn diện cho Pet Simulator 99
]]

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/ la-tuan/Library/main/Library.lua"))() -- Giả định dùng Library phổ biến hoặc tự định nghĩa
local Window = Library.CreateLib("HNPS99 Optimaze🚀", 15)

local Tab = Window.CurrentTab = Window:CreateTab("Main Optimaze")

-- 1. Super Optimize (Tối ưu tổng thể)
Tab:CreateToggle(function(state)
    if state then
        game.Lighting.GlobalShadows = false
        game.Lighting.FogEnd = 100000
    else
        game.Lighting.GlobalShadows = true
        game.Lighting.FogEnd = 1000
    end
end, "Super Optimize", "Tối ưu hóa ánh sáng và bóng đổ tổng thể")

-- 2. Giảm lag (Reduce Lag)
Tab:CreateButton(function()
    local parts = game.Workspace:GetDescendants()
    for _, v in pairs(parts) do
        if v:IsA("BasePart") and v.CanCollide == false then
            v.CanTouch = false
        end
    end
end, "Giảm Lag", "Tắt va chạm không cần thiết để giảm lag")

-- 3. Boost FPS (Tăng khung hình)
Tab:CreateToggle(function(state)
    if state then
        game.Workspace.CurrentCamera.FieldOfVoir = 70
        -- Xoá các vật phẩm trang trí không cần thiết
        for _, v in pairs(game.Workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") then v.Enabled = false end
        end
    else
        for _, v in pairs(game.Workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") then v.Enabled = true end
        end
    end
end, "Boost FPS", "Tăng tốc độ khung hình bằng cách giảm chi tiết")

-- 4. Ít tiêu thụ RAM (Low RAM)
Tab:CreateToggle(function(state)
    if state then
        game.Workspace.Terrain.WaterWaveSize = 0
        game.Workspace.Terrain.WaterWaveSpeed = 0
    else
        game.Workspace.Terrain.WaterWaveSize = 1
        game.Workspace.Terrain.WaterWaveSpeed = 1
    end
end, "Low RAM", "Giảm tải RAM cho máy yếu")

-- 5. Bật/Tắt màn hình trắng (White Screen)
Tab:CreateToggle(function(state)
    local whiteScreen = game.CoreGui:FindFirstChild("WhiteScreen") or Instance.new("ScreenGui", game.CoreGui)
    whiteScreen.Enabled = state
end, "Bật/Tắt màn hình trắng", "Ẩn/Hiện lớp phủ trắng khi AFK")

-- 6. Xoá hiệu ứng (Clear Effects)
Tab:CreateButton(function()
    for _, v in pairs(game.Workspace:GetDescendants()) do
        if v:IsA("ParticleEmitter") or v:IsA("Smoke") or v:IsA("Fire") then
            v:Destroy()
        end
    end
end, "Xoá Hiệu Ứng", "Xoá sạch các hạt hiệu ứng gây nặng máy")

-- 7. Ẩn Player (Visual Only)
Tab:CreateToggle(function(state)
    for _, player in pairs(game.Players:GetPlayers()) do
        if player.Character then
            for _, v in pairs(player.Character:GetDescendants()) do
                if v:IsA("BasePart") or v:IsA("Decal") then
                    v.Transparency = state and 1 or 0
                end
            end
        end
    end
end, "Ẩn Player", "Chỉ ẩn hình ảnh người chơi, không ảnh hưởng logic")

-- 8. Delete Map (Keep Items)
Tab:CreateButton(function()
    local mapFolder = game.Workspace:FindFirstChild("Map") or game.Workspace
    for _, v in pairs(mapFolder:GetDescendants()) do
        if v:IsA("Part") and v.Name ~= "Item" and v.Name ~= "Coin" and v.Name ~= "Chest" then
            v:Destroy()
        end
    end
end, "Delete Map", "Xoá map nhưng giữ lại vật phẩm (Coin, Chest...)")
