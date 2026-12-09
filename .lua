--[[ 
    Tên: HNPS99 Optimaze🚀
    Chạy trên: Fluxus, Delta, Hydrogen, Wave, v.v.
]]

-- Tải thư viện Menu (Nếu bạn dùng Library khác, hãy thay link này)
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/x symmetric/UI-Library/main/source.lua"))() 
local Window = Library.CreateLib("HNPS99 Optimaze🚀", 15)

local Tab = Window:CreateTab("Main Optimaze")

-- 1. Super Optimize
Tab:CreateToggle(function(state)
    if state then
        game.Lighting.GlobalShadows = false
        game.Lighting.FogEnd = 100000
    else
        game.Lighting.GlobalShadows = true
        game.Lighting.FogEnd = 1000
    end
end, "Super Optimize", "Tối ưu ánh sáng & bóng đổ")

-- 2. Gi lảm Lag
Tab:CreateButton(function()
    for _, v in pairs(game.Workspace:GetDescendants()) do
        if v:IsA("BasePart") and v.CanCollide == false then v.CanTouch = false end
    end
end, "Giảm Lag", "Tắt va chạm không cần thiết")

-- 3. Boost FPS
Tab:CreateToggle(function(state)
    if state then
        for _, v in pairs(game.Workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") then v.Enabled = false end
        end
    else
        for _, v in pairs(game.Workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") then v.Enabled = true end
        end
    end
end, "Boost FPS", "Tắt hiệu ứng hạt & vệt sáng")

-- 4. Low RAM
Tab:CreateToggle(function(state)
    game.Workspace.Terrain.WaterWaveSize = state and 0 or 1
    game.Workspace.Terrain.WaterWaveSpeed = state and 0 or 1
end, "Low RAM", "Giảm tải RAM cho máy yếu")

-- 5. Màn hình trắng
Tab:CreateToggle(function(state)
    local white = game.CoreGui:FindFirstChild("WhiteScreen") or Instance.new("ScreenGui", game.CoreGui)
    white.Name = "WhiteScreen"
    white.Enabled = state
end, "Bật/Tắt Màn Trình Trắng", "Ẩn/Hiện lớp phủ trắng khi AFK")

-- 6. Xoá hiệu ứng
Tab:CreateButton(function()
    for _, v in pairs(game.Workspace:GetDescendants()) do
        if v:IsA("ParticleEmitter") or v:IsA("Smoke") or v:IsA("Fire") then v:Destroy() end
    end
end, "Xoá Hiệu Ứng", "Xoá sạch các hạt gây nặng máy")

-- 7. Ẩn Player (Visual)
Tab:CreateToggle(function(state)
    for _, p in pairs(game.Players:GetPlayers()) do
        if p.Character then
            for _, v in pairs(p.Character:GetDescendants()) do
                if v:IsA("BasePart") or v:IsA("Decal") then v.Transparency = state and 1 or 0 end
            end
        end
    end
end, "Ẩn Player", "Chỉ ẩn hình ảnh người chơi")

-- 8. Delete Map (Keep Items)
Tab:CreateButton(function()
    for _, v in pairs(game.Workspace:GetDescendants()) do
        if v:IsA("Part") and v.Name ~= "Item" and v.Name ~= "Coin" and v.Name ~= "Chest" then
            v:Destroy()
        end
    end
end, "Delete Map", "Xoá map nhưng giữ lại vật phẩm")
