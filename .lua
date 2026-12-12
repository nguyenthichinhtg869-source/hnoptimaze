--=====================================================================
--  HNPS99 Optimaze 🚀  |  Menu tối ưu hoá cho Pet Simulator 99
--  Chạy được trên mọi executor: Delta / Xeno / Solara / Fluxus / Arceus ...
--  Phím tắt: RightShift = ẩn / hiện menu
--  v1.1: sửa lỗi mở menu không đóng được, bấm tab không hiện,
--        nút ✕ to hơn cho cảm ứng, kéo menu không tuột khỏi màn hình
--=====================================================================

--==================== CHỜ GAME LOAD ====================
if not game:IsLoaded() then
	pcall(function()
		game.Loaded:Wait()
	end)
end

--==================== SERVICES ====================
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")

local LP = Players.LocalPlayer
if not LP then
	return
end

local PlayerGui = LP:FindFirstChildOfClass("PlayerGui")
if not PlayerGui then
	PlayerGui = LP:WaitForChild("PlayerGui", 20)
end

--==================== TƯƠNG THÍCH EXECUTOR ====================
-- Executor cũ / sandbox thiếu hàm → tự bù, không để script chết giữa đường
if not table.clear then
	table.clear = function(t)
		if type(t) == "table" then
			for k in pairs(t) do
				t[k] = nil
			end
		end
	end
end
if type(task) ~= "table" then
	task = {}
end
if not task.wait then
	task.wait = function(n)
		if n and n > 0 then
			wait(n)
		else
			wait()
		end
	end
end
if not task.spawn then
	task.spawn = function(fn, ...)
		local co = coroutine.create(fn)
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			warn("[HNPS99] " .. tostring(err))
		end
		return co
	end
end
if not task.delay then
	task.delay = function(n, fn, ...)
		local args = { ... }
		local nargs = select("#", ...)
		return coroutine.wrap(function()
			wait(n or 0)
			local ok, err = pcall(function()
				fn(unpack(args, 1, nargs))
			end)
			if not ok then
				warn("[HNPS99] " .. tostring(err))
			end
		end)()
	end
end

local f_gethui = gethui
local f_setfps = setfpscap
local f_protect = protectgui or (syn and syn.protect_gui)
local f_getgenv = getgenv

local function getgenvSafe()
	if f_getgenv then
		local ok, res = pcall(f_getgenv)
		if ok and res then
			return res
		end
	end
	return _G
end

local G = getgenvSafe()
local OLD = G["HNPS99_Optimaze_Instance"]
if OLD then
	pcall(function()
		if OLD.Gui then
			OLD.Gui:Destroy()
		end
		if OLD.Conns then
			for _, c in ipairs(OLD.Conns) do
				pcall(function()
					c:Disconnect()
				end)
			end
		end
	end)
end

local CONNS = {}
local function track(conn)
	table.insert(CONNS, conn)
	return conn
end

--==================== HÀM PHỤ ====================
local function clamp(v, a, b)
	if v < a then
		return a
	elseif v > b then
		return b
	end
	return v
end

local function mk(class, props, parent)
	local inst = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			inst[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function tween(obj, time, props, style, dir)
	if not obj then
		return nil
	end
	local ok, t = pcall(function()
		local ti = TweenInfo.new(
			time or 0.2,
			style or Enum.EasingStyle.Quart,
			dir or Enum.EasingDirection.Out
		)
		return TweenService:Create(obj, ti, props)
	end)
	if ok and t then
		pcall(function()
			t:Play()
		end)
		return t
	end
	-- hiệu ứng lỗi thì áp thẳng giá trị, không để menu kẹt
	pcall(function()
		for k, v in pairs(props or {}) do
			obj[k] = v
		end
	end)
	return nil
end

-- hẹn giờ an toàn: task.delay hỏng thì chạy ngay
local function after(sec, fn)
	local ok = pcall(function()
		task.delay(sec, function()
			local ok2, err = pcall(fn)
			if not ok2 then
				pcall(function()
					warn("[HNPS99] " .. tostring(err))
				end)
			end
		end)
	end)
	if not ok then
		pcall(fn)
	end
end

-- bấm an toàn: nhận cả chuột lẫn chạm, chống bấm đôi
local function bind(btn, fn)
	if not btn then
		return
	end
	local last = nil
	local function fire()
		local now = os.clock()
		-- lần bấm đầu tiên luôn ăn (tránh bị chặn khi os.clock còn nhỏ)
		if last and (now - last) < 0.12 then
			return
		end
		last = now
		local ok, err = pcall(fn)
		if not ok then
			pcall(function()
				warn("[HNPS99] " .. tostring(err))
			end)
		end
	end
	-- 1) chuột (PC + đa số executor)
	pcall(function()
		btn.MouseButton1Click:Connect(fire)
	end)
	-- 2) cảm ứng: có executor / điện thoại không bắn MouseButton1Click,
	--    nên bắt thêm InputBegan + InputEnded cho chắc ăn
	local arming = nil
	pcall(function()
		btn.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				arming = true
			end
		end)
	end)
	pcall(function()
		btn.InputEnded:Connect(function(input)
			if not arming then
				return
			end
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				arming = nil
				fire()
			end
		end)
	end)
	pcall(function()
		btn.Activated:Connect(fire)
	end)
	pcall(function()
		btn.MouseButton1Down:Connect(function()
			tween(btn, 0.08, { BackgroundTransparency = math.min((btn.BackgroundTransparency or 0) + 0.15, 1) })
		end)
	end)
end

--==================== BẢNG MÀU ====================
local C = {
	bg = Color3.fromRGB(13, 14, 21),
	panel = Color3.fromRGB(20, 22, 33),
	panel2 = Color3.fromRGB(27, 30, 44),
	stroke = Color3.fromRGB(58, 64, 96),
	accent = Color3.fromRGB(124, 92, 255),
	accent2 = Color3.fromRGB(0, 224, 255),
	text = Color3.fromRGB(236, 239, 255),
	dim = Color3.fromRGB(146, 155, 186),
	good = Color3.fromRGB(56, 226, 142),
	bad = Color3.fromRGB(255, 92, 122),
	warn = Color3.fromRGB(255, 190, 80),
}

local FONT = Enum.Font.Gotham
local FONTB = Enum.Font.GothamBold
local FONTM = Enum.Font.GothamMedium

--==================== GUI GỐC ====================
-- dọn bản cũ trước (chạy lại nhiều lần không bị 2 menu chồng nhau đè lên nhau)
local function cleanupOld(container)
	if not container then
		return
	end
	local ok, list = pcall(function()
		return container:GetChildren()
	end)
	if not ok or not list then
		return
	end
	for _, c in ipairs(list) do
		if c.Name == "HNPS99Optimaze" then
			pcall(function()
				c:Destroy()
			end)
		end
	end
end

cleanupOld(PlayerGui)
if f_gethui then
	local okHide, hideC = pcall(f_gethui)
	if okHide and hideC then
		cleanupOld(hideC)
	end
end

-- đặt trong PlayerGui: chắc chắn ăn chuột / chạm trên mọi executor
local guiParent = PlayerGui

local gui = mk("ScreenGui", {
	Name = "HNPS99Optimaze",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 9999,
	Parent = guiParent,
})

if f_protect then
	pcall(f_protect, gui)
end

-- scale cho điện thoại
local cam = Workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
local uiscale = mk("UIScale", { Scale = clamp(math.min(vp.X / 600, vp.Y / 470), 0.62, 1) }, gui)
cam = nil

--==================== KHUNG CHÍNH ====================
local main = mk("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(540, 400),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = C.bg,
	BackgroundTransparency = 0,
	BorderSizePixel = 0,
	Visible = true,
	Active = true,
	ClipsDescendants = false,
	Parent = gui,
})
mk("UICorner", { CornerRadius = UDim.new(0, 14) }, main)

local outerStroke = mk("UIStroke", {
	Thickness = 1.6,
	Color = Color3.fromRGB(255, 255, 255),
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, main)
local outerGrad = mk("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.accent),
		ColorSequenceKeypoint.new(0.5, C.accent2),
		ColorSequenceKeypoint.new(1, C.accent),
	}),
}, outerStroke)

--==================== HEADER ====================
local header = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 54),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Parent = main,
})
mk("UICorner", { CornerRadius = UDim.new(0, 14) }, header)

local titleGlow = mk("Frame", {
	Size = UDim2.new(0, 170, 0, 30),
	Position = UDim2.new(0, 14, 0, 12),
	BackgroundColor3 = C.accent,
	BackgroundTransparency = 0.88,
	BorderSizePixel = 0,
	Parent = header,
})
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, titleGlow)

local titleLbl = mk("TextLabel", {
	Size = UDim2.new(0, 260, 0, 30),
	Position = UDim2.new(0, 16, 0, 12),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	Text = "HNPS99 Optimaze 🚀",
	TextSize = 17,
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Center,
	Parent = header,
})
local titleGrad = mk("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(198, 176, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 240, 255)),
	}),
}, titleLbl)

local subLbl = mk("TextLabel", {
	Size = UDim2.new(0, 260, 0, 14),
	Position = UDim2.new(0, 17, 0, 36),
	BackgroundTransparency = 1,
	Font = FONTM,
	Text = "Pet Simulator 99  ·  mọi executor",
	TextSize = 11,
	TextColor3 = C.dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = header,
})

-- badge FPS
local fpsBadge = mk("Frame", {
	Size = UDim2.fromOffset(96, 26),
	Position = UDim2.new(1, -202, 0, 14),
	BackgroundColor3 = C.panel2,
	BorderSizePixel = 0,
	Parent = header,
})
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, fpsBadge)
mk("UIStroke", { Thickness = 1, Color = C.stroke, Transparency = 0.3 }, fpsBadge)

local fpsDot = mk("Frame", {
	Size = UDim2.fromOffset(7, 7),
	Position = UDim2.new(0, 10, 0.5, -3.5),
	BackgroundColor3 = C.good,
	BorderSizePixel = 0,
	Parent = fpsBadge,
})
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, fpsDot)

local fpsLbl = mk("TextLabel", {
	Size = UDim2.new(1, -28, 1, 0),
	Position = UDim2.new(0, 24, 0, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "FPS --",
	TextSize = 12,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = fpsBadge,
})

-- nút thu nhỏ / đóng
local function iconBtn(text, xoff, color)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(42, 42),
		Position = UDim2.new(1, xoff, 0, 6),
		BackgroundColor3 = C.panel2,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextSize = 20,
		TextColor3 = color or C.dim,
		AutoButtonColor = false,
		Active = true,
		Selectable = false,
		ZIndex = 6,
		Parent = header,
	})
	mk("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	mk("UIStroke", { Thickness = 1, Color = C.stroke, Transparency = 0.4 }, b)
	b.MouseEnter:Connect(function()
		tween(b, 0.12, { BackgroundColor3 = C.panel, TextColor3 = C.text })
	end)
	b.MouseLeave:Connect(function()
		tween(b, 0.12, { BackgroundColor3 = C.panel2, TextColor3 = color or C.dim })
	end)
	return b
end

local minBtn = iconBtn("—", -100)
local closeBtn = iconBtn("✕", -52, C.bad)

--==================== SIDEBAR ====================
local sidebar = mk("Frame", {
	Size = UDim2.fromOffset(140, 326),
	Position = UDim2.fromOffset(10, 62),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
	Parent = main,
})
mk("UICorner", { CornerRadius = UDim.new(0, 12) }, sidebar)
mk("UIStroke", { Thickness = 1, Color = C.stroke, Transparency = 0.45 }, sidebar)

local indicator = mk("Frame", {
	Size = UDim2.fromOffset(3, 22),
	Position = UDim2.fromOffset(6, 12),
	BackgroundColor3 = C.accent,
	BorderSizePixel = 0,
	Parent = sidebar,
})
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, indicator)

local tabList = mk("Frame", {
	Size = UDim2.new(1, 0, 1, -48),
	Position = UDim2.fromOffset(0, 8),
	BackgroundTransparency = 1,
	Parent = sidebar,
})

local tabLayout = mk("UIListLayout", {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
}, tabList)

--==================== CONTENT ====================
local content = mk("Frame", {
	Size = UDim2.fromOffset(370, 326),
	Position = UDim2.fromOffset(158, 62),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = main,
})
mk("UICorner", { CornerRadius = UDim.new(0, 12) }, content)
mk("UIStroke", { Thickness = 1, Color = C.stroke, Transparency = 0.45 }, content)

--==================== VERSION ====================
local verLbl = mk("TextLabel", {
	Size = UDim2.new(1, -14, 0, 16),
	Position = UDim2.new(0, 10, 1, -20),
	BackgroundTransparency = 1,
	Font = FONTM,
	Text = "v1.0 · HN",
	TextSize = 10,
	TextColor3 = Color3.fromRGB(96, 104, 134),
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = sidebar,
})

--==================== TOAST ====================
local toastHolder = mk("Frame", {
	Size = UDim2.fromOffset(230, 34),
	Position = UDim2.new(0.5, 0, 1, -52),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	Parent = main,
})

local toast = mk("Frame", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = C.panel2,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Parent = toastHolder,
})
mk("UICorner", { CornerRadius = UDim.new(0, 9) }, toast)
local toastStroke = mk("UIStroke", { Thickness = 1, Color = C.accent, Transparency = 1 }, toast)
local toastBar = mk("Frame", {
	Size = UDim2.new(0, 3, 1, -10),
	Position = UDim2.new(0, 0, 0, 5),
	BackgroundColor3 = C.accent,
	BorderSizePixel = 0,
	BackgroundTransparency = 1,
	Parent = toast,
})
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, toastBar)

local toastLbl = mk("TextLabel", {
	Size = UDim2.new(1, -20, 1, 0),
	Position = UDim2.new(0, 12, 0, 0),
	BackgroundTransparency = 1,
	Font = FONTM,
	Text = "",
	TextSize = 12,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTransparency = 1,
	Parent = toast,
})

local toastToken = 0
local function notify(text, color)
	toastToken = toastToken + 1
	local token = toastToken
	toastLbl.Text = text
	toastBar.BackgroundColor3 = color or C.accent
	toastStroke.Color = color or C.accent
	tween(toast, 0.16, { BackgroundTransparency = 0.05 })
	tween(toastStroke, 0.16, { Transparency = 0.35 })
	tween(toastLbl, 0.16, { TextTransparency = 0 })
	tween(toastBar, 0.16, { BackgroundTransparency = 0 })
	task.delay(2.0, function()
		if toastToken ~= token then
			return
		end
		tween(toast, 0.25, { BackgroundTransparency = 1 })
		tween(toastStroke, 0.25, { Transparency = 1 })
		tween(toastLbl, 0.25, { TextTransparency = 1 })
		tween(toastBar, 0.25, { BackgroundTransparency = 1 })
	end)
end

--==================== NÚT NỔI ====================
local bubble = mk("TextButton", {
	Size = UDim2.fromOffset(52, 52),
	Position = UDim2.new(1, -74, 1, -110),
	AnchorPoint = Vector2.new(0, 0),
	BackgroundColor3 = C.accent,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Font = Enum.Font.GothamBold,
	Text = "🚀",
	TextSize = 22,
	TextTransparency = 0,
	Visible = false,
	Parent = gui,
})
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, bubble)
local bubbleStroke = mk("UIStroke", { Thickness = 2, Color = C.accent2, Transparency = 0.4 }, bubble)

--==================== KÉO THẢ ====================
local function makeDraggable(frame, handle)
	if not frame or not handle then
		return
	end
	local dragging = false
	local dragStart
	local startPos

	local function stop()
		dragging = false
		dragStart = nil
		startPos = nil
	end

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
		end
	end)

	track(UIS.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if not dragStart or not startPos then
			return
		end
		local delta = input.Position - dragStart
		local px = startPos.X.Offset + delta.X
		local py = startPos.Y.Offset + delta.Y
		-- giữ menu luôn thấy được trên màn hình (tránh kéo tuột ra ngoài rồi mất menu)
		local sz = frame.AbsoluteSize
		local fw = (sz and sz.X and sz.X > 0) and sz.X or 540
		local fh = (sz and sz.Y and sz.Y > 0) and sz.Y or 400
		local vw = (vp and vp.X and vp.X > 0) and vp.X or 1280
		local vh = (vp and vp.Y and vp.Y > 0) and vp.Y or 720
		local keep = 76
		local cx = startPos.X.Scale * vw + px
		local cy = startPos.Y.Scale * vh + py
		cx = math.max(keep - fw / 2, math.min(vw - keep + fw / 2, cx))
		cy = math.max(keep - fh / 2, math.min(vh - keep + fh / 2, cy))
		px = cx - startPos.X.Scale * vw
		py = cy - startPos.Y.Scale * vh
		frame.Position = UDim2.new(
			startPos.X.Scale,
			px,
			startPos.Y.Scale,
			py
		)
	end))

	-- nhấc tay là dừng kéo, tránh kẹt trạng thái kéo (menu bay theo tay, bấm không ăn)
	track(UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			stop()
		end
	end))
	handle.InputEnded:Connect(function()
		stop()
	end)
end

makeDraggable(main, header)

--==================== ANIMATION MỞ / ĐÓNG ====================
local isOpen = true
local openToken = 0
local openPos = UDim2.new(0.5, 0, 0.5, 0)
local lastPos = UDim2.new(0.5, 0, 0.5, 0)

local function setOpen(state)
	state = state and true or false
	if state == isOpen then
		return
	end
	isOpen = state
	openToken = openToken + 1
	local token = openToken

	if state then
		main.Visible = true
		main.GroupTransparency = 0
		bubble.Visible = false
		main.Position = UDim2.new(lastPos.X.Scale, lastPos.X.Offset, lastPos.Y.Scale, lastPos.Y.Offset + 26)
		main.Size = UDim2.fromOffset(520, 388)
		tween(main, 0.26, {
			Position = lastPos,
			Size = UDim2.fromOffset(540, 400),
		}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		after(0.26, function()
			if token ~= openToken then
				return
			end
			main.Position = lastPos
			main.Size = UDim2.fromOffset(540, 400)
		end)
	else
		-- nhớ chỗ đang đứng để mở lại đúng chỗ đó (không nhảy về giữa)
		lastPos = main.Position
		tween(main, 0.16, {
			Position = UDim2.new(0.5, 0, 0.5, 22),
			Size = UDim2.fromOffset(516, 384),
		})
		local done = false
		local function finishClosed()
			if done then
				return
			end
			done = true
			if token ~= openToken then
				return
			end
			main.Visible = false
			main.GroupTransparency = 0
			main.Position = lastPos
			main.Size = UDim2.fromOffset(540, 400)
			bubble.Visible = true
			bubble.Size = UDim2.fromOffset(52, 52)
			tween(bubble, 0.24, { Size = UDim2.fromOffset(52, 52) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
		-- luôn ẩn sau 0.16s dù hiệu ứng có chạy hay không
		after(0.16, finishClosed)
		-- chốt hạ lần 2 bằng Heartbeat: có executor task.delay không chạy, phải chắc chắn đóng được
		local t0 = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if done or token ~= openToken or (os.clock() - t0) > 0.45 then
				pcall(function()
					conn:Disconnect()
				end)
				finishClosed()
			end
		end)
	end
end

bind(minBtn, function()
	setOpen(false)
	notify("Thu nhỏ menu — bấm 🚀 để mở lại", C.dim)
end)

bind(closeBtn, function()
	setOpen(false)
	notify("Đã đóng menu — bấm 🚀 để mở lại", C.dim)
end)

--==================== BONG BÓNG KÉO THẢ ====================
do
	local dragging = false
	local dragStart
	local startPos
	local moved = 0

	bubble.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = 0
			dragStart = input.Position
			startPos = bubble.Position
		end
	end)

	bubble.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			if moved < 8 then
				setOpen(true)
			end
		end
	end)

	bubble.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			if dragging then
				local delta = input.Position - dragStart
				moved = moved + math.abs(delta.X) + math.abs(delta.Y)
				local vw = (vp and vp.X) or 1280
				local vh = (vp and vp.Y) or 720
				local bx = startPos.X.Scale * vw + startPos.X.Offset + delta.X
				local by = startPos.Y.Scale * vh + startPos.Y.Offset + delta.Y
				bx = math.max(2, math.min(vw - 54, bx))
				by = math.max(2, math.min(vh - 54, by))
				bubble.Position = UDim2.new(
					startPos.X.Scale,
					bx - startPos.X.Scale * vw,
					startPos.Y.Scale,
					by - startPos.Y.Scale * vh
				)
			end
		end
	end)
end

--==================== HÀM DÙNG CHUNG ====================
local function eachDesc(root, classes, fn)
	local set = {}
	for _, c in ipairs(classes) do
		set[c] = true
	end
	local n = 0
	local ok, list = pcall(function()
		return root:GetDescendants()
	end)
	if not ok then
		return 0
	end
	for _, d in ipairs(list) do
		if set[d.ClassName] then
			n = n + 1
			if n > 6000 then
				break
			end
			pcall(fn, d)
		end
	end
	return n
end

local function isCharPart(inst)
	local model = inst:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then
		return true
	end
	return false
end

--=====================================================================
--  TÍNH NĂNG
--=====================================================================

--========== XOÁ HIỆU ỨNG ==========
local fxStore = {}
local fxOn = false

local function applyEffects(on)
	fxOn = on
	if on then
		table.clear(fxStore)
		eachDesc(Workspace, {
			"ParticleEmitter", "Beam", "Trail", "Smoke", "Fire", "Sparkles",
			"PointLight", "SpotLight", "SurfaceLight", "Explosion", "Firework",
		}, function(d)
			if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then
				pcall(function()
					if d.Enabled then
						table.insert(fxStore, { inst = d, prop = "Enabled" })
						d.Enabled = false
					end
				end)
			else
				pcall(function()
					table.insert(fxStore, { inst = d, parent = d.Parent })
					d.Parent = nil
				end)
			end
		end)

		-- hiệu ứng ánh sáng
		for _, c in ipairs(Lighting:GetChildren()) do
			if c:IsA("PostEffect") then
				pcall(function()
					if c.Enabled then
						table.insert(fxStore, { inst = c, prop = "Enabled" })
						c.Enabled = false
					end
				end)
			elseif c:IsA("Atmosphere") or c:IsA("Clouds") then
				pcall(function()
					table.insert(fxStore, { inst = c, parent = Lighting })
					c.Parent = nil
				end)
			end
		end
	else
		for _, item in ipairs(fxStore) do
			pcall(function()
				if item.prop == "Enabled" then
					item.inst[item.prop] = true
				elseif item.parent then
					item.inst.Parent = item.parent
				end
			end)
		end
		table.clear(fxStore)
	end
end

--========== ẨN NGƯỜI CHƠI (chỉ hiển thị) ==========
local hideOn = false
local hideConns = {}

local function setCharHidden(char, on)
	if not char then
		return
	end
	local ok, list = pcall(function()
		return char:GetDescendants()
	end)
	if not ok then
		return
	end
	for _, d in ipairs(list) do
		if d:IsA("BasePart") then
			pcall(function()
				if on then
					d.LocalTransparencyModifier = 1
				else
					d.LocalTransparencyModifier = 0
				end
			end)
		end
	end
end

local function applyHidePlayers(on)
	hideOn = on

	if on then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then
				setCharHidden(p.Character, true)
				table.insert(hideConns, p.CharacterAdded:Connect(function(ch)
					task.wait(0.4)
					if hideOn then
						setCharHidden(ch, true)
					end
				end))
			end
		end
		table.insert(hideConns, Players.PlayerAdded:Connect(function(p)
			p.CharacterAdded:Connect(function(ch)
				task.wait(0.4)
				if hideOn then
					setCharHidden(ch, true)
				end
			end)
		end))
	else
		for _, c in ipairs(hideConns) do
			pcall(function()
				c:Disconnect()
			end)
		end
		table.clear(hideConns)
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then
				setCharHidden(p.Character, false)
			end
		end
	end
end

--========== TẮT BÓNG ĐỔ ==========
local shadowStore = {}
local shadowOn = false

local function applyShadow(on)
	shadowOn = on
	if on then
		if Lighting.GlobalShadows then
			Lighting.GlobalShadows = false
		end
		table.clear(shadowStore)
		eachDesc(Workspace, { "Part", "MeshPart", "UnionOperation", "WedgePart", "TrussPart", "CornerWedgePart" }, function(d)
			pcall(function()
				if d.CastShadow then
					table.insert(shadowStore, d)
					d.CastShadow = false
				end
			end)
		end)
	else
		Lighting.GlobalShadows = true
		for _, d in ipairs(shadowStore) do
			pcall(function()
				d.CastShadow = true
			end)
		end
		table.clear(shadowStore)
	end
end

--========== TẮT TEXTURE / DECAL ==========
local texStore = {}
local function applyTexture(on)
	if on then
		table.clear(texStore)
		eachDesc(Workspace, { "Texture", "Decal" }, function(d)
			pcall(function()
				if d.Transparency < 1 then
					table.insert(texStore, { inst = d, t = d.Transparency })
					d.Transparency = 1
				end
			end)
		end)
	else
		for _, item in ipairs(texStore) do
			pcall(function()
				item.inst.Transparency = item.t
			end)
		end
		table.clear(texStore)
	end
end

--========== FPS CAP ==========
local function applyFpsCap(on)
	if f_setfps then
		pcall(f_setfps, on and 999 or 60)
	else
		pcall(function()
			setfpscap = function() end
		end)
	end
	pcall(function()
		settings().Rendering.QualityLevel = on and 3 or 6
	end)
end

--========== GIẢM LAG ==========
local lagOn = false
local lagStore = {}
local function applyReduceLag(on)
	lagOn = on
	pcall(function()
		Lighting.EnvironmentDiffuseScale = on and 0 or 0.5
		Lighting.EnvironmentSpecularScale = on and 0 or 0.5
		Lighting.Brightness = on and 1.5 or 2
		Lighting.ExposureCompensation = on and 0 or 0
	end)
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		pcall(function()
			terrain.Decoration = not on
		end)
	end
	if on then
		table.clear(lagStore)
		for _, c in ipairs(Lighting:GetChildren()) do
			if c:IsA("PostEffect") and c.Enabled then
				table.insert(lagStore, c)
				pcall(function()
					c.Enabled = false
				end)
			end
		end
	else
		for _, c in ipairs(lagStore) do
			pcall(function()
				c.Enabled = true
			end)
		end
		table.clear(lagStore)
	end
end

--========== ÍT RAM ==========
local ramOn = false
local ramThread = nil

local function cleanRAM()
	local freed = 0
	eachDesc(Workspace, { "Sound" }, function(s)
		pcall(function()
			if not s.IsPlaying and s.SoundId ~= "" then
				s.SoundId = ""
				freed = freed + 1
			end
		end)
	end)
	eachDesc(Workspace, { "Decal", "Texture" }, function(t)
		pcall(function()
			if t.Transparency >= 1 and t.Texture ~= "" then
				t.Texture = ""
				freed = freed + 1
			end
		end)
	end)
	pcall(function()
		collectgarbage()
	end)
	return freed
end

local function applyLowRam(on)
	ramOn = on
	if on then
		cleanRAM()
		if ramThread then
			pcall(function()
				task.cancel(ramThread)
			end)
		end
		ramThread = task.spawn(function()
			while ramOn do
				task.wait(60)
				if not ramOn then
					break
				end
				cleanRAM()
			end
		end)
	else
		if ramThread then
			pcall(function()
				task.cancel(ramThread)
			end)
			ramThread = nil
		end
	end
end

--========== MÀN HÌNH TRẮNG ==========
local whiteScreen = mk("Frame", {
	Name = "WhiteScreen",
	Size = UDim2.fromScale(1, 1),
	Position = UDim2.fromScale(0, 0),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	Visible = false,
	Active = false,
	ZIndex = 0,
	Parent = gui,
})
whiteScreen.InputBegan:Connect(function() end)

local function applyWhiteScreen(on)
	whiteScreen.ZIndex = 0
	whiteScreen.Visible = on
end

--========== XOÁ MAP (GIỮ VẬT PHẨM) ==========
local mapStore = {}
local mapDeleted = 0

local KEEP = {
	"breakable", "coin", "chest", "egg", "gift", "event", "boss", "token",
	"spin", "machine", "gumball", "rainbow", "party", "collector", "shop",
	"booth", "pet", "huge", "titanic", "vending", "upgrade", "slot",
	"enchant", "magnet", "balloon", "present", "zone", "door", "portal",
	"prompt", "spawn", "item", "reward", "button", "lever", "wheel",
	"huges", "exclusive", "merchant", "trader", "bank", "storage", "trade",
}

local function nameKeep(name)
	local low = string.lower(name)
	for _, k in ipairs(KEEP) do
		if string.find(low, k, 1, true) then
			return true
		end
	end
	return false
end

local function hasInteraction(part)
	local ok, res = pcall(function()
		if part:FindFirstChildOfClass("ProximityPrompt") then
			return true
		end
		if part:FindFirstChildOfClass("ClickDetector") then
			return true
		end
		if part:FindFirstChildOfClass("SurfaceGui") then
			return true
		end
		if part:FindFirstChildOfClass("BillboardGui") then
			return true
		end
		for _, d in ipairs(part:GetChildren()) do
			if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("SurfaceGui") then
				return true
			end
		end
		return false
	end)
	if ok and res then
		return true
	end
	return false
end

local nameMemo = {}

local function keepByName(name)
	local m = nameMemo[name]
	if m == nil then
		m = nameKeep(name)
		nameMemo[name] = m
	end
	return m
end

local function ancestorKeep(part)
	local p = part.Parent
	local depth = 0
	while p and p ~= Workspace and depth < 6 do
		if keepByName(p.Name) then
			return true
		end
		p = p.Parent
		depth = depth + 1
	end
	return false
end

local function applyDeleteMap(on)
	if on then
		table.clear(mapStore)
		table.clear(nameMemo)
		mapDeleted = 0
		local ok, list = pcall(function()
			return Workspace:GetDescendants()
		end)
		if not ok then
			return 0
		end
		local maxDel = 7000
		for _, d in ipairs(list) do
			if d:IsA("BasePart") and not d:IsA("Terrain") then
				if mapDeleted < maxDel then
					if mapDeleted > 0 and mapDeleted % 250 == 0 then
						task.wait()
					end
					if not isCharPart(d)
						and not keepByName(d.Name)
						and not ancestorKeep(d)
						and not hasInteraction(d)
						and not d:IsDescendantOf(Workspace.CurrentCamera) then
						pcall(function()
							table.insert(mapStore, { inst = d, parent = d.Parent })
							d.Parent = nil
							mapDeleted = mapDeleted + 1
						end)
					end
				end
			end
		end
		return mapDeleted
	else
		local restored = 0
		for _, item in ipairs(mapStore) do
			pcall(function()
				if item.parent and item.parent.Parent ~= nil then
					item.inst.Parent = item.parent
					restored = restored + 1
				end
			end)
		end
		table.clear(mapStore)
		mapDeleted = 0
		return restored
	end
end

--=====================================================================
--  COMPONENT
--=====================================================================

local SW = {}

local function sectionLabel(parent, text)
	local l = mk("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Font = FONTB,
		Text = text,
		TextSize = 11,
		TextColor3 = C.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
	local line = mk("Frame", {
		Size = UDim2.new(0, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -2),
		BackgroundColor3 = C.stroke,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Parent = l,
	})
	line.Size = UDim2.new(1, 0, 0, 1)
	return l
end

local function makeSwitch(parent, id, label, desc, default, applyFn)
	local row = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = C.panel2,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = parent,
	})
	mk("UICorner", { CornerRadius = UDim.new(0, 9) }, row)

	local lbl = mk("TextLabel", {
		Size = UDim2.new(1, -70, 0, 16),
		Position = UDim2.new(0, 12, 0, 8),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = label,
		TextSize = 13,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})

	local sub
	if desc and desc ~= "" then
		sub = mk("TextLabel", {
			Size = UDim2.new(1, -70, 0, 13),
			Position = UDim2.new(0, 12, 0, 25),
			BackgroundTransparency = 1,
			Font = FONTM,
			Text = desc,
			TextSize = 10,
			TextColor3 = C.dim,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = row,
		})
	end

	local track = mk("Frame", {
		Size = UDim2.fromOffset(42, 22),
		Position = UDim2.new(1, -54, 0.5, -11),
		BackgroundColor3 = Color3.fromRGB(52, 56, 76),
		BorderSizePixel = 0,
		Parent = row,
	})
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, track)

	local knob = mk("Frame", {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 3, 0.5, -8),
		BackgroundColor3 = Color3.fromRGB(180, 186, 210),
		BorderSizePixel = 0,
		Parent = track,
	})
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

	local click = mk("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Parent = row,
	})

	local value = false
	local api = {}

	local function render(animate)
		if value then
			-- áp thẳng trước (tween hỏng vẫn thấy công tắc đổi trạng thái)
			track.BackgroundColor3 = C.accent
			knob.Position = UDim2.new(1, -19, 0.5, -8)
			knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			if lbl then
				lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			end
			if animate then
				tween(knob, 0.18, { Position = UDim2.new(1, -19, 0.5, -8) })
			end
		else
			track.BackgroundColor3 = Color3.fromRGB(52, 56, 76)
			knob.Position = UDim2.new(0, 3, 0.5, -8)
			knob.BackgroundColor3 = Color3.fromRGB(180, 186, 210)
			if lbl then
				lbl.TextColor3 = C.text
			end
			if animate then
				tween(knob, 0.18, { Position = UDim2.new(0, 3, 0.5, -8) })
			end
		end
	end

	function api.set(v, silent)
		v = v and true or false
		if v == value and silent then
			return
		end
		value = v
		render(true)
		if applyFn then
			local ok, err = pcall(applyFn, value)
			if not ok then
				notify("Lỗi: " .. tostring(err), C.bad)
			end
		end
		if not silent then
			notify((value and "BẬT · " or "TẮT · ") .. label, value and C.good or C.dim)
		end
	end

	function api.get()
		return value
	end

	api.row = row

	bind(click, function()
		api.set(not value)
	end)

	row.MouseEnter:Connect(function()
		tween(row, 0.15, { BackgroundTransparency = 0.1 })
	end)
	row.MouseLeave:Connect(function()
		tween(row, 0.15, { BackgroundTransparency = 0.35 })
	end)

	render(false)
	SW[id] = api
	return api
end

local function makeButton(parent, text, color, onClick, height)
	local b = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, height or 40),
		BackgroundColor3 = color or C.accent,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Parent = parent,
	})
	mk("UICorner", { CornerRadius = UDim.new(0, 10) }, b)

	local orig = color or C.accent

	b.MouseEnter:Connect(function()
		tween(b, 0.14, { Size = UDim2.new(1, 0, 0, (height or 40) + 2) })
	end)
	b.MouseLeave:Connect(function()
		tween(b, 0.14, { Size = UDim2.new(1, 0, 0, height or 40) })
	end)

	bind(b, function()
		b.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		after(0.1, function()
			b.BackgroundColor3 = orig
		end)
		onClick()
	end)

	return b
end

local function makeInfo(parent, text)
	local l = mk("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.panel2,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Font = FONTM,
		Text = text,
		TextSize = 11,
		TextColor3 = C.dim,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = parent,
	})
	mk("UICorner", { CornerRadius = UDim.new(0, 8) }, l)
	mk("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
	}, l)
	return l
end

--=====================================================================
--  TẠO TAB
--=====================================================================

local TABS = {
	{ id = "opt", icon = "⚡", label = "Tối ưu" },
	{ id = "vis", icon = "🎨", label = "Hình ảnh" },
	{ id = "map", icon = "🗺", label = "Map" },
	{ id = "cfg", icon = "⚙", label = "Khác" },
}

local pages = {}
local tabButtons = {}
local tabLabels = {}
local tabIcons = {}
local currentTab = nil

local function switchTab(id)
	local np = pages[id]
	if not np then
		return
	end
	local oldId = currentTab
	if oldId == id and np.Visible and np.GroupTransparency == 0 then
		return
	end
	currentTab = id

	-- Ẩn NGAY trang cũ. Không chờ hiệu ứng: nếu tween không chạy thì trang cũ
	-- nằm đè lên trang mới, bấm vào là "không hiện gì".
	local op = pages[oldId]
	if op and op ~= np then
		op.Visible = false
		op.GroupTransparency = 0
		op.Position = UDim2.new(0, 0, 0, 0)
	end

	-- Hiện NGAY trang mới, độ đục = 0 luôn. Hiệu ứng chỉ là phụ, hỏng vẫn dùng được.
	np.Visible = true
	np.GroupTransparency = 0
	np.Position = UDim2.new(0, 12, 0, 0)
	after(0.22, function()
		if currentTab == id then
			np.Position = UDim2.new(0, 0, 0, 0)
		end
	end)
	tween(np, 0.22, { Position = UDim2.new(0, 0, 0, 0) })

	local btn = tabButtons[id]
	if btn and indicator then
		local okY, by = pcall(function()
			return btn.AbsolutePosition.Y
		end)
		local okS, sy = pcall(function()
			return sidebar.AbsolutePosition.Y
		end)
		local y = ((okY and by) or 0) - ((okS and sy) or 0)
		indicator.Position = UDim2.fromOffset(6, y)
		tween(indicator, 0.2, { Position = UDim2.fromOffset(6, y) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	end

	for tid, b in pairs(tabButtons) do
		if tid == id then
			tween(b, 0.18, { BackgroundTransparency = 0.25, BackgroundColor3 = C.panel2 })
		else
			tween(b, 0.18, { BackgroundTransparency = 1, BackgroundColor3 = C.panel2 })
		end
	end

	for tid, lbl in pairs(tabLabels) do
		if tid == id then
			tween(lbl, 0.18, { TextColor3 = Color3.fromRGB(255, 255, 255) })
		else
			tween(lbl, 0.18, { TextColor3 = C.dim })
		end
	end

	for tid, ic in pairs(tabIcons) do
		if tid == id then
			tween(ic, 0.18, { TextTransparency = 0 })
		else
			tween(ic, 0.18, { TextTransparency = 0.35 })
		end
	end

	local btn2 = tabButtons[id]
	if btn2 then
		tween(btn2, 0.2, { BackgroundTransparency = 0.25 })
	end
end

-- tạo nút tab + page
for i, t in ipairs(TABS) do
	local btn = mk("TextButton", {
		Size = UDim2.new(1, -12, 0, 40),
		BackgroundColor3 = C.panel2,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = i,
		Parent = tabList,
	})
	mk("UICorner", { CornerRadius = UDim.new(0, 9) }, btn)

	local icon = mk("TextLabel", {
		Size = UDim2.fromOffset(22, 22),
		Position = UDim2.new(0, 10, 0.5, -11),
		BackgroundTransparency = 1,
		Font = FONT,
		Text = t.icon,
		TextSize = 14,
		Parent = btn,
	})

	local txt = mk("TextLabel", {
		Size = UDim2.new(1, -44, 1, 0),
		Position = UDim2.new(0, 38, 0, 0),
		BackgroundTransparency = 1,
		Font = FONTB,
		Text = t.label,
		TextSize = 12,
		TextColor3 = C.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = btn,
	})

	local page = mk("ScrollingFrame", {
		Name = "Page_" .. t.id,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
		Parent = content,
	})
	mk("UIPadding", {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
	}, page)
	mk("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, page)

	bind(btn, function()
		switchTab(t.id)
	end)
	btn.MouseEnter:Connect(function()
		if currentTab ~= t.id then
			tween(btn, 0.15, { BackgroundTransparency = 0.6 })
			tween(txt, 0.15, { TextColor3 = C.text })
		end
	end)
	btn.MouseLeave:Connect(function()
		if currentTab ~= t.id then
			tween(btn, 0.15, { BackgroundTransparency = 1 })
			tween(txt, 0.15, { TextColor3 = C.dim })
		end
	end)

	pages[t.id] = page
	tabButtons[t.id] = btn
	tabLabels[t.id] = txt
	tabIcons[t.id] = icon
end

--=====================================================================
--  TAB 1: TỐI ƯU
--=====================================================================
do
	local p = pages["opt"]
	local idx = 1
	local function order()
		idx = idx + 1
		return idx
	end

	sectionLabel(p, "TỐI ƯU TỔNG").LayoutOrder = order()

	local comboBtn = makeButton(p, "⚡  FULL COMBO TỐI ƯU", C.accent, function()
		local want = not (SW["super"] and SW["super"].get())
		if SW["super"] then
			SW["super"].set(want, true)
		end
		if want then
			notify("⚡ Đã bật full combo tối ưu", C.good)
		else
			notify("Đã tắt full combo", C.dim)
		end
	end, 46)
	comboBtn.LayoutOrder = order()

	makeSwitch(p, "super", "Super Optimaze", "Bật tất cả tối ưu cùng lúc", false, function(on)
		local names = { "lag", "fps", "ram", "fx", "shadow", "hide" }
		for _, n in ipairs(names) do
			if SW[n] and SW[n].get() ~= on then
				SW[n].set(on, true)
			end
		end
	end).row.LayoutOrder = order()

	makeSwitch(p, "lag", "Giảm lag", "Xoá hiệu ứng + hạ ánh sáng + tắt cỏ", false, applyReduceLag).row.LayoutOrder = order()
	makeSwitch(p, "fps", "Boost FPS", "Mở khoá FPS + hạ chất lượng render", false, applyFpsCap).row.LayoutOrder = order()
	makeSwitch(p, "ram", "Ít tiêu thụ RAM", "Dọn âm thanh / texture thừa mỗi 60s", false, applyLowRam).row.LayoutOrder = order()

	sectionLabel(p, "DỌN RÁC").LayoutOrder = order()

	local cleanBtn = makeButton(p, "🧹  Dọn rác ngay", C.panel2, function()
		local n = cleanRAM()
		pcall(function()
			collectgarbage()
		end)
		notify("Đã dọn " .. tostring(n) .. " mục rác", C.good)
	end, 38)
	cleanBtn.LayoutOrder = order()
	cleanBtn.TextColor3 = C.text

	makeInfo(p, "Tip: FPS thấp thì bật Super Optimaze trước, sau đó vào tab Hình ảnh bật Ẩn người chơi để nhẹ thêm.").LayoutOrder = order()
end

--=====================================================================
--  TAB 2: HÌNH ẢNH
--=====================================================================
do
	local p = pages["vis"]
	local idx = 100
	local function order()
		idx = idx + 1
		return idx
	end

	sectionLabel(p, "HIỆU ỨNG & HIỂN THỊ").LayoutOrder = order()

	makeSwitch(p, "fx", "Xoá hiệu ứng", "Tắt particle / beam / trail / đèn", false, applyEffects).row.LayoutOrder = order()
	makeSwitch(p, "shadow", "Tắt bóng đổ", "Tắt shadow toàn map", false, applyShadow).row.LayoutOrder = order()
	makeSwitch(p, "textures", "Tắt texture / decal", "Giảm tải GPU (map sẽ trơn hơn)", false, applyTexture).row.LayoutOrder = order()
	makeSwitch(p, "hide", "Ẩn người chơi", "Chỉ ẩn phía bạn, không ảnh hưởng ai", false, applyHidePlayers).row.LayoutOrder = order()
	makeSwitch(p, "white", "Màn hình trắng", "Phủ trắng màn hình để giảm render", false, applyWhiteScreen).row.LayoutOrder = order()

	makeInfo(p, "Ẩn người chơi là visual only: người khác vẫn thấy bạn bình thường, chỉ máy bạn không phải vẽ họ.").LayoutOrder = order()
end

--=====================================================================
--  TAB 3: MAP
--=====================================================================
do
	local p = pages["map"]
	local idx = 200
	local function order()
		idx = idx + 1
		return idx
	end

	sectionLabel(p, "XOÁ MAP / GIỮ VẬT PHẨM").LayoutOrder = order()

	local mapSwitch = makeSwitch(p, "delmap", "Xoá map (giữ vật phẩm)", "Chỉ xoá phần trang trí, chừa breakable/chest/egg/shop", false, function(on)
		if on then
			local n = applyDeleteMap(true)
			notify("Đã xoá " .. tostring(n) .. " phần trang trí", C.warn)
		else
			local n = applyDeleteMap(false)
			notify("Đã khôi phục " .. tostring(n) .. " phần", C.good)
		end
	end)
	mapSwitch.row.LayoutOrder = order()

	local undoBtn = makeButton(p, "↩  Hoàn tác map (khôi phục)", C.panel2, function()
		local n = applyDeleteMap(false)
		if SW["delmap"] then
			SW["delmap"].set(false, true)
		end
		notify("Đã khôi phục " .. tostring(n) .. " phần", C.good)
	end, 38)
	undoBtn.TextColor3 = C.text
	undoBtn.LayoutOrder = order()

	sectionLabel(p, "XOÁ SÂU (KHÔNG HOÀN TÁC)").LayoutOrder = order()

	local confirmTerrain = 0
	local terrainBtn
	terrainBtn = makeButton(p, "⛏  Xoá Terrain (đất / cỏ)", Color3.fromRGB(120, 52, 62), function()
		if confirmTerrain == 0 then
			confirmTerrain = 1
			terrainBtn.Text = "⚠  Bấm lần nữa để xoá Terrain"
			notify("Bấm lần nữa để xác nhận xoá Terrain", C.warn)
			task.delay(4, function()
				confirmTerrain = 0
				terrainBtn.Text = "⛏  Xoá Terrain (đất / cỏ)"
			end)
			return
		end
		confirmTerrain = 0
		terrainBtn.Text = "⛏  Xoá Terrain (đất / cỏ)"
		local terrain = Workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			pcall(function()
				terrain:Clear()
			end)
			notify("Đã xoá Terrain", C.warn)
		else
			notify("Không tìm thấy Terrain", C.dim)
		end
	end, 38)
	terrainBtn.LayoutOrder = order()

	makeInfo(p, "Xoá map chỉ chạy phía client của bạn (không ảnh hưởng server). Nhưng nếu đang chạy script farm khác thì nên tắt nó trước, rồi bật lại sau khi xoá xong.").LayoutOrder = order()
	makeInfo(p, "Giữ lại: breakable, coin, chest, egg, gift, event, boss, shop, booth, pet, zone, item... và mọi thứ có ProximityPrompt / ClickDetector / SurfaceGui.").LayoutOrder = order()
end

--=====================================================================
--  TAB 4: KHÁC
--=====================================================================
do
	local p = pages["cfg"]
	local idx = 300
	local function order()
		idx = idx + 1
		return idx
	end

	sectionLabel(p, "MENU").LayoutOrder = order()

	local hint = makeInfo(p, "Phím tắt: RightShift = ẩn / hiện menu\nKéo thanh tiêu đề để di chuyển menu\nBấm 🚀 khi menu đã thu nhỏ để mở lại")
	hint.LayoutOrder = order()

	sectionLabel(p, "RESET").LayoutOrder = order()

	local closeMenuBtn = makeButton(p, "⏹  Đóng menu (mở lại bằng 🚀)", Color3.fromRGB(58, 44, 78), function()
		setOpen(false)
		notify("Đã đóng menu — bấm nút 🚀 để mở lại", C.dim)
	end, 40)
	closeMenuBtn.LayoutOrder = order()
	closeMenuBtn.TextColor3 = C.text

	local resetBtn = makeButton(p, "♻  Tắt toàn bộ tính năng", Color3.fromRGB(70, 40, 52), function()
		for _, name in ipairs({ "super", "lag", "fps", "ram", "fx", "shadow", "textures", "hide", "white", "delmap" }) do
			if SW[name] and SW[name].get() then
				SW[name].set(false, true)
			end
		end
		notify("Đã tắt toàn bộ và khôi phục map", C.good)
	end, 40)
	resetBtn.LayoutOrder = order()

	local status = makeInfo(p, "Trạng thái: đang chạy · FPS --")
	status.LayoutOrder = order()

	task.spawn(function()
		while true do
			task.wait(1)
			local ok, txt = pcall(function()
				return "HNPS99 Optimaze 🚀 v1.0\nĐang chạy · " .. tostring(fpsLbl.Text) .. "\nPhím tắt: RightShift"
			end)
			if ok then
				status.Text = txt
			end
		end
	end)
end

--=====================================================================
--  KHỞI ĐỘNG TAB ĐẦU
--=====================================================================
switchTab("opt")
tabButtons["opt"].BackgroundTransparency = 0.25
indicator.Position = UDim2.fromOffset(6, 12)

--=====================================================================
--  VÒNG LẶP: FPS + VIỀN GRADIENT
--=====================================================================
local frames = 0
local acc = 0
local fpsText = "FPS --"

track(RunService.RenderStepped:Connect(function(dt)
	frames = frames + 1
	acc = acc + dt
	if acc >= 1 then
		local fps = math.floor(frames / acc)
		frames = 0
		acc = 0
		fpsText = "FPS " .. tostring(fps)
		fpsLbl.Text = fpsText
		if fps >= 50 then
			fpsDot.BackgroundColor3 = C.good
		elseif fps >= 25 then
			fpsDot.BackgroundColor3 = C.warn
		else
			fpsDot.BackgroundColor3 = C.bad
		end
	end
	if not isOpen then
		return
	end
	outerGrad.Rotation = (tick() * 45) % 360
	local pulse = 0.5 + math.sin(tick() * 2) * 0.25
	bubbleStroke.Transparency = pulse
end))

--=====================================================================
--  PHÍM TẮT
--=====================================================================
track(UIS.InputBegan:Connect(function(input, gpe)
	if gpe then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setOpen(not isOpen)
	end
end))

--=====================================================================
--  LƯU INSTANCE (để lần sau chạy lại tự dọn bản cũ)
--=====================================================================
G["HNPS99_Optimaze_Instance"] = { Gui = gui, Conns = CONNS }

-- animation mở menu lần đầu
main.GroupTransparency = 1
main.Position = UDim2.new(0.5, 0, 0.5, 30)
main.Size = UDim2.fromOffset(516, 384)
tween(main, 0.34, {
	GroupTransparency = 0,
	Position = openPos,
	Size = UDim2.fromOffset(540, 400),
}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

task.delay(1.2, function()
	notify("HNPS99 Optimaze 🚀 đã sẵn sàng · RightShift ẩn/hiện", C.good)
end)
