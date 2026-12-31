local plrs = game:GetService("Players")
local cre  = game:GetService("CoreGui")
local rs   = game:GetService("RunService")
local ts   = game:GetService("TweenService") 
local uis  = game:GetService("UserInputService") 
local gs   = game:GetService("GuiService")
local hs   = game:GetService("HttpService")
local ws   = game:GetService("Workspace")
local txts = game:GetService("TextService")

local plr = plrs.LocalPlayer
local cam = ws.CurrentCamera

local library = {}
local pages = {}
local sections = {}
local multisections = {}
local mssections = {}
local toggles = {}
local buttons = {}
local sliders = {}
local dropdowns = {}
local multiboxs = {}
local buttonboxs = {}
local textboxs = {}
local keybinds = {}
local colorpickers = {}
local configloaders = {}
local watermarks = {}
local loaders = {}

local utility = {}
utility.toScaledUDim2 = function(value, parent)
	return value
end

-- // indexes
library.__index = library
pages.__index = pages
sections.__index = sections
multisections.__index = multisections
mssections.__index = mssections
toggles.__index = toggles
buttons.__index = buttons
sliders.__index = sliders
dropdowns.__index = dropdowns
multiboxs.__index = multiboxs
buttonboxs.__index = buttonboxs
textboxs.__index = textboxs
keybinds.__index = keybinds
colorpickers.__index = colorpickers
configloaders.__index = configloaders
watermarks.__index = watermarks
loaders.__index = loaders
-- // functions
local _libGetId = (type(getthreadidentity) == "function" and getthreadidentity)
	or (type(getidentity) == "function" and getidentity)
	or (type(get_thread_identity) == "function" and get_thread_identity)
	or (type(syn) == "table" and syn.get_thread_identity)
local _libSetId = (type(setthreadidentity) == "function" and setthreadidentity)
	or (type(setidentity) == "function" and setidentity)
	or (type(set_thread_identity) == "function" and set_thread_identity)
	or (type(syn) == "table" and syn.set_thread_identity)
local _libSavedId = _libGetId and select(2, pcall(_libGetId)) or nil

local function ensureExecIdentity()
	if _libSetId and _libSavedId and _libSavedId > 2 then
		local ok, cur = pcall(_libGetId)
		if not ok or type(cur) ~= "number" or cur <= 2 then
			pcall(_libSetId, _libSavedId)
		end
	end
end

utility.new = function(instance, properties)
	ensureExecIdentity()
	local props = properties or {}
	local ins = Instance.new(instance)
	for property, value in pairs(props) do
		ins[property] = value
	end
	return ins
end

utility.trackConnection = function(connections, signal, callback)
	local connection = signal:Connect(callback)
	table.insert(connections, connection)
	return connection
end

utility.dragify = function(ins,touse,connections)
	if not ins or not touse then
		return
	end

	local dragging = false
	local dragInput
	local dragStart
	local startPos
	local endConn
	local moveConn

	local function stopDrag()
		dragging = false
		dragInput = nil
		if moveConn then
			moveConn:Disconnect()
			moveConn = nil
		end
		if endConn then
			endConn:Disconnect()
			endConn = nil
		end
	end

	local function update(input)
		if not dragStart or not startPos or not touse.Parent then
			return
		end
		local delta = input.Position - dragStart
		local parentSize = touse.Parent.AbsoluteSize
		if parentSize.X <= 0 or parentSize.Y <= 0 then
			return
		end
		touse.Position = UDim2.new(startPos.X.Scale + (delta.X / parentSize.X),0,startPos.Y.Scale + (delta.Y / parentSize.Y),0)
	end

	ins.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			stopDrag()
			dragging = true
			dragStart = input.Position
			startPos = touse.Position
			dragInput = input
			endConn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					stopDrag()
				end
			end)
			moveConn = uis.InputChanged:Connect(function(mv)
				if dragging and (mv == dragInput or (dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1 and mv.UserInputType == Enum.UserInputType.MouseMovement)) then
					update(mv)
				end
			end)
			if connections then
				table.insert(connections, moveConn)
			end
		end
	end)

	ins.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			dragInput = input
		end
	end)
end

utility.round = function(n,d)
	return tonumber(string.format("%."..(d or 0).."f",n))
end

utility.zigzag = function(X)
	return math.acos(math.cos(X*math.pi))/math.pi
end

utility.capatalize = function(s)
	local l = ""
	for v in s:gmatch('%u') do
		l = l..v
	end
	return l
end

utility.splitenum = function(enum)
	local s = tostring(enum):split(".")
	return s[#s]
end

utility.from_hex = function(h)
	local r,g,b = string.match(h,"^#?(%w%w)(%w%w)(%w%w)$")
	return Color3.fromRGB(tonumber(r,16), tonumber(g,16), tonumber(b,16))
end

utility.to_hex = function(c)
	return string.format("#%02X%02X%02X",c.R *255,c.G *255,c.B *255)
end

utility.removespaces = function(s)
   return s:gsub(" ","")
end

utility.tooltip = function(window, target, text)
	if typeof(text) ~= "string" or text == "" then
		return
	end

	local tip = window._sharedTooltip
	if not tip then
		tip = utility.new("TextLabel", {
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.fromRGB(12, 12, 12),
			BorderColor3 = window.theme.accent,
			BorderSizePixel = 1,
			Font = window.font,
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(0, 260, 0, 0),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = window.textsize,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			Visible = false,
			ZIndex = 10001,
			Parent = window.screen
		})
		utility.new("UIPadding", {
			PaddingBottom = UDim.new(0, 4),
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
			PaddingTop = UDim.new(0, 4),
			Parent = tip
		})
		if window.themeitems and window.themeitems["accent"] then
			table.insert(window.themeitems["accent"]["BorderColor3"], tip)
		end
		window._sharedTooltip = tip
	end

	local function updatePosition()
		local mouse = uis:GetMouseLocation()
		local inset = gs:GetGuiInset()
		local viewport = cam.ViewportSize
		local size = tip.AbsoluteSize
		local x = mouse.X - inset.X + 14
		local y = mouse.Y - inset.Y + 18
		tip.Position = UDim2.fromOffset(
			math.clamp(x, 0, math.max(0, viewport.X - size.X)),
			math.clamp(y, 0, math.max(0, viewport.Y - size.Y))
		)
	end

	utility.trackConnection(window.connections, target.MouseEnter, function()
		window._tipOwner = target
		tip.Text = text
		tip.BorderColor3 = window.theme.accent
		tip.Visible = true
		updatePosition()
		if not window._tipMoveConn then
			window._tipMoveConn = utility.trackConnection(window.connections, uis.InputChanged, function(input)
				if input.UserInputType == Enum.UserInputType.MouseMovement and tip.Visible then
					updatePosition()
				end
			end)
		end
	end)
	utility.trackConnection(window.connections, target.MouseLeave, function()
		if window._tipOwner == target then
			window._tipOwner = nil
			tip.Visible = false
			if window._tipMoveConn then
				window._tipMoveConn:Disconnect()
				local index = table.find(window.connections, window._tipMoveConn)
				if index then
					table.remove(window.connections, index)
				end
				window._tipMoveConn = nil
			end
		end
	end)
end
-- // main
function library:new(props)
	props = props or {}
	local connections = {}
	local textsize = props.textsize or props.TextSize or props.textSize or props.Textsize or 12
	local font = props.font or props.Font or "RobotoMono"
	local name = props.name or props.Name or props.UiName or props.Uiname or props.uiName or props.username or props.Username or props.UserName or props.userName or "new ui"
	local color = props.color or props.Color or props.mainColor or props.maincolor or props.MainColor or props.Maincolor or props.Accent or props.accent or Color3.fromRGB(225, 58, 81)
	local correctKey = (typeof(props.key) == "string" and props.key) or (typeof(props.correctkey) == "string" and props.correctkey) or (typeof(props.truekey) == "string" and props.truekey) or (typeof(props.licensekey) == "string" and props.licensekey)
	local discordLink = props.discord or props.Discord or props.invite or props.Invite or props.discordlink or "discord.gg/ebKdZTmvrR"
	local window = {}
	-- // main
	local guiParent = (gethui and gethui()) or cre
	local screen = utility.new(
		"ScreenGui",
		{
			Name = tostring(math.random(0,999999))..tostring(math.random(0,999999)),
			DisplayOrder = 9999,
			ResetOnSpawn = false,
			ZIndexBehavior = "Global"
		}
	)
	if not pcall(function() screen.Parent = guiParent end) or not screen.Parent then
		pcall(function() screen.Parent = cre end)
	end
	-- 1
	local outline = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = color,
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderSizePixel = 1,
			Size = UDim2.new(0,650,0,606),
			Position = UDim2.new(0.5,0,0.5,0),
			Parent = screen
		}
	)
	-- 2
	local outline2 = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderSizePixel = 1,
			Size = UDim2.new(1,-4,1,-4),
			Position = UDim2.new(0.5,0,0.5,0),
			Parent = outline
		}
	)
	-- 3
	local indent = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0.5,0,0.5,0),
			Parent = outline2
		}
	)
	-- 4
	local main = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,1),
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,-10,1,-25),
			Position = UDim2.new(0.5,0,1,-5),
			Parent = outline2
		}
	)
	
	local title = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,20),
			Position = UDim2.new(0.5,0,0,0),
			Parent = outline2
		}
	)
	-- 5
	local outline3 = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0.5,0,0.5,0),
			Parent = main
		}
	)
	
	local titletext = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-10,1,0),
			Position = UDim2.new(0.5,0,0,0),
			Font = font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextXAlignment = "Left",
			TextSize = textsize,
			TextStrokeTransparency = 0,
			Parent = title
		}
	)
	-- 6
	local holder = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-6,1,-6),
			Position = UDim2.new(0.5,0,0.5,0),
			Parent = main
		}
	)
	-- 7
	local holder = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-6,1,-6),
			Position = UDim2.new(0.5,0,0.5,0),
			Parent = main
		}
	)
	-- 8
	local tabs = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,1),
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,-20),
			Position = UDim2.new(0.5,0,1,0),
			ClipsDescendants = true,
			Parent = holder
		}
	)
	
	local tabsbuttons = utility.new(
		"ScrollingFrame",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,0,21),
			Position = UDim2.new(0.5,0,0,0),
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.new(0,0,0,0),
			ClipsDescendants = true,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 0,
			ZIndex = 2,
			Parent = holder
		}
	)
	-- 9
	local outline4 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			ClipsDescendants = true,
			Parent = tabs
		}
	)
	
	utility.new(
		"UIListLayout",
		{
			FillDirection = "Horizontal",
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0,3),
			Parent = tabsbuttons
		}
	)
	
	utility.dragify(title,outline,connections)
	-- // window tbl
	local uiScale = utility.new(
		"UIScale",
		{
			Scale = 1,
			Parent = outline
		}
	)

	window = {
		["screen"] = screen,
		["holder"] = holder,
		["labels"] = {},
		["tabs"] = outline4,
		["tabsbuttons"] = tabsbuttons,
		["outline"] = outline,
		["uiscale"] = uiScale,
		["pages"] = {},
		["pointers"] = {},
		["dropdowns"] = {},
		["multiboxes"] = {},
		["buttonboxs"] = {},
		["colorpickers"] = {},
		["boxes"] = {},
		["x"] = true,
		["y"] = true,
		["key"] = Enum.KeyCode.RightShift,
		["textsize"] = textsize,
		["font"] = font,
		["toggled"] = true,
		["cooldown"] = false,
		["saved"] = UDim2.new(0.5,0,0.5,0),
		["theme"] = {
			["accent"] = color
		},
		["themeitems"] = {
			["accent"] = {
				["BackgroundColor3"] = {},
				["BorderColor3"] = {},
				["TextColor3"] = {},
				["ScrollBarImageColor3"] = {}
			}
		},
		["connections"] = connections,
		["destroyed"] = false
	}
	
	table.insert(window.themeitems["accent"]["BackgroundColor3"],outline)

	-- // typing boxes (slider number boxes, textboxes) sit on top of dropdown lists, so hide the ones a list is covering
	local function popupRects()
		local rects
		for _, group in ipairs({window.dropdowns, window.multiboxes, window.buttonboxs}) do
			for _, v in pairs(group) do
				local holder = v.open and v.optionsholder
				if holder and holder.Visible then
					local list = holder:FindFirstChildWhichIsA("ScrollingFrame") or holder
					rects = rects or {}
					rects[#rects+1] = {list.AbsolutePosition, list.AbsoluteSize}
				end
			end
		end

		-- color picker popups cover the number boxes of the sliders below them too
		for _, v in pairs(window.colorpickers) do
			local holder = v.open and v.cpholder
			if holder and holder.Visible then
				rects = rects or {}
				rects[#rects+1] = {holder.AbsolutePosition, holder.AbsoluteSize}
			end
		end
		return rects
	end

	local hiddenBoxes = false
	local popupConn = nil
	window._anyPopupOpen = false
	window._activeSlider = nil
	window._activeCp = nil
	window._listeningKeybind = nil
	window._kbAll = {}
	window._kbByKey = {}
	window._kbByInput = {}

	function window:_rebuildKeyMap()
		local byKey, byIn = {}, {}
		for _, kb in ipairs(self._kbAll) do
			local cur = kb.current
			if cur and cur[1] and cur[2] then
				local map = cur[1] == "KeyCode" and byKey or byIn
				local bucket = map[cur[2]]
				if not bucket then
					bucket = {}
					map[cur[2]] = bucket
				end
				bucket[#bucket + 1] = kb
			end
		end
		self._kbByKey = byKey
		self._kbByInput = byIn
	end

	local function stepPopups()
		local rects = window.toggled and popupRects() or nil
		if not rects and not hiddenBoxes then
			window._anyPopupOpen = false
			if popupConn then
				popupConn:Disconnect()
				local idx = table.find(connections, popupConn)
				if idx then table.remove(connections, idx) end
				popupConn = nil
			end
			return
		end
		hiddenBoxes = false
		for _, box in ipairs(window.boxes) do
			local target = box.target
			if target and target.Parent then
				local hide = false
				if rects then
					local p, s = box.frame.AbsolutePosition, box.frame.AbsoluteSize
					for _, r in ipairs(rects) do
						if p.X < r[1].X + r[2].X and p.X + s.X > r[1].X and p.Y < r[1].Y + r[2].Y and p.Y + s.Y > r[1].Y then
							hide = true
							break
						end
					end
				end
				if hide then hiddenBoxes = true end
				target.Visible = not hide
			end
		end
		if not rects and not hiddenBoxes then
			window._anyPopupOpen = false
			if popupConn then
				popupConn:Disconnect()
				local idx = table.find(connections, popupConn)
				if idx then table.remove(connections, idx) end
				popupConn = nil
			end
		end
	end

	function window:_syncPopupState()
		local anyOpen = false
		for _, group in ipairs({self.dropdowns, self.multiboxes, self.buttonboxs, self.colorpickers}) do
			for _, v in pairs(group) do
				if v.open then
					anyOpen = true
					break
				end
			end
			if anyOpen then break end
		end
		self._anyPopupOpen = anyOpen
		if anyOpen or hiddenBoxes then
			stepPopups()
			if not popupConn and (self._anyPopupOpen or hiddenBoxes) then
				popupConn = utility.trackConnection(connections, rs.RenderStepped, stepPopups)
			end
		else
			stepPopups()
		end
	end

	utility.trackConnection(connections, uis.InputChanged, function(Input)
		local ut = Input.UserInputType
		if ut ~= Enum.UserInputType.MouseMovement and ut ~= Enum.UserInputType.Touch then return end
		if window._activeSlider then
			window._activeSlider._slideFast()
		elseif window._activeCp then
			window._activeCp._dragStep()
		end
	end)

	utility.trackConnection(connections, uis.InputEnded, function(Input)
		local uname = Input.UserInputType.Name
		if uname == "MouseButton1" or uname == "Touch" then
			local sl = window._activeSlider
			if sl then
				window._activeSlider = nil
				sl.holding = false
				if sl._onRelease then sl._onRelease() end
			end
			local cp = window._activeCp
			if cp and uname == "MouseButton1" then
				window._activeCp = nil
				cp.cp = false
				cp.hue = false
			end
		end
	end)

	utility.trackConnection(connections, uis.InputBegan, function(Input, isChat)
		local kbListen = window._listeningKeybind
		if kbListen and kbListen.down then
			if kbListen._handleBindInput then
				kbListen._handleBindInput(Input)
			end
			return
		end
		if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode == window.key then
			if window.keyverified ~= false then
				window:toggle()
			end
		end
		if isChat then return end
		local list
		if Input.UserInputType == Enum.UserInputType.Keyboard then
			list = window._kbByKey[Input.KeyCode.Name]
			if list then
				for _, kb in ipairs(list) do
					if kb.callback then kb.callback(Input.KeyCode) end
				end
			end
		else
			list = window._kbByInput[Input.UserInputType.Name]
			if list then
				for _, kb in ipairs(list) do
					if kb.callback then kb.callback(Input) end
				end
			end
		end
	end)

	local isMobile = (uis.TouchEnabled and not uis.KeyboardEnabled) or (cam.ViewportSize.X < 900 and uis.TouchEnabled)
	window.isMobile = isMobile

	utility.trackConnection(connections, cam:GetPropertyChangedSignal("ViewportSize"), function()
		local nowMobile = (uis.TouchEnabled and not uis.KeyboardEnabled) or (cam.ViewportSize.X < 900 and uis.TouchEnabled)
		if nowMobile and not window.mobileoptimized then
			window:optimizemobile(true)
			if window.keyverified ~= false then
				window:togglemobilebutton(true)
			end
		elseif window.mobileoptimized then
			local vp = cam.ViewportSize
			local targetScale = math.clamp(math.min((vp.Y - 30) / 630, (vp.X - 30) / 680), 0.52, 1)
			if window.uiscale then
				window.uiscale.Scale = targetScale
			end
		end
	end)

	if isMobile then
		task.defer(function()
			window:optimizemobile(true)
			if window.keyverified ~= false then
				window:togglemobilebutton(true)
			end
		end)
	end

	local keyVerified = true
	if correctKey and correctKey ~= "" then
		keyVerified = false
		pcall(function()
			if isfile and readfile then
				if isfile("KittyWare/key.txt") and string.gsub(readfile("KittyWare/key.txt"), "^%s*(.-)%s*$", "%1") == correctKey then
					keyVerified = true
				elseif isfile("kittyware_key.txt") and string.gsub(readfile("kittyware_key.txt"), "^%s*(.-)%s*$", "%1") == correctKey then
					keyVerified = true
				end
			end
		end)
	end
	window.keyverified = keyVerified
	window.correctkey = correctKey
	window.discordlink = discordLink

	if not keyVerified then
		outline.Visible = false
		window.toggled = false

		local keyOutline = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = color,
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderSizePixel = 1,
				Size = UDim2.new(0, 360, 0, 205),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				ZIndex = 15000,
				Parent = screen
			}
		)

		local keyOutline2 = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderSizePixel = 1,
				Size = UDim2.new(1, -4, 1, -4),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				ZIndex = 15001,
				Parent = keyOutline
			}
		)

		local keyIndent = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(20, 20, 20),
				BorderColor3 = Color3.fromRGB(56, 56, 56),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				ZIndex = 15002,
				Parent = keyOutline2
			}
		)

		local keyTitle = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 20),
				Position = UDim2.new(0.5, 0, 0, 0),
				ZIndex = 15003,
				Parent = keyOutline2
			}
		)

		local keyTitleText = utility.new(
			"TextLabel",
			{
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -10, 1, 0),
				Position = UDim2.new(0.5, 0, 0, 0),
				Font = font,
				Text = name .. " - Key System",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextXAlignment = "Left",
				TextSize = textsize,
				TextStrokeTransparency = 0,
				ZIndex = 15004,
				Parent = keyTitle
			}
		)

		local keyMain = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0.5, 1),
				BackgroundColor3 = Color3.fromRGB(20, 20, 20),
				BorderColor3 = Color3.fromRGB(56, 56, 56),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Size = UDim2.new(1, -10, 1, -25),
				Position = UDim2.new(0.5, 0, 1, -5),
				ZIndex = 15003,
				Parent = keyOutline2
			}
		)

		local keyOutline3 = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				ZIndex = 15004,
				Parent = keyMain
			}
		)

		local keyHolder = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -16, 1, -16),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				ZIndex = 15005,
				Parent = keyOutline3
			}
		)

		local discordInfo = utility.new(
			"TextLabel",
			{
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.new(0, 0, 0, 0),
				Font = font,
				Text = "Join the Discord for key:",
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextSize = textsize,
				TextStrokeTransparency = 0,
				TextXAlignment = "Center",
				ZIndex = 15006,
				Parent = keyHolder
			}
		)

		local discordLinkText = utility.new(
			"TextLabel",
			{
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.new(0, 0, 0, 18),
				Font = font,
				Text = discordLink,
				TextColor3 = color,
				TextSize = textsize,
				TextStrokeTransparency = 0,
				TextXAlignment = "Center",
				ZIndex = 15006,
				Parent = keyHolder
			}
		)

		local inputOutline = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Size = UDim2.new(1, 0, 0, 24),
				Position = UDim2.new(0, 0, 0, 42),
				ZIndex = 15006,
				Parent = keyHolder
			}
		)

		local inputOutline2 = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(56, 56, 56),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 15007,
				Parent = inputOutline
			}
		)

		local inputBg = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 15008,
				Parent = inputOutline2
			}
		)

		utility.new(
			"UIGradient",
			{
				Color = ColorSequence.new{
					ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)),
					ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))
				},
				Rotation = 90,
				Parent = inputBg
			}
		)

		local keyTextBox = utility.new(
			"TextBox",
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -12, 1, 0),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				PlaceholderText = "Paste key here...",
				Text = "",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				PlaceholderColor3 = Color3.fromRGB(150, 150, 150),
				TextSize = textsize,
				TextStrokeTransparency = 0,
				TextTruncate = "AtEnd",
				ClearTextOnFocus = false,
				Font = font,
				ZIndex = 15009,
				Parent = inputBg
			}
		)

		local btnCheckOutline = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Size = UDim2.new(0.5, -4, 0, 24),
				Position = UDim2.new(0, 0, 0, 74),
				ZIndex = 15006,
				Parent = keyHolder
			}
		)

		local btnCheckOutline2 = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(56, 56, 56),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 15007,
				Parent = btnCheckOutline
			}
		)

		local btnCheckBg = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 15008,
				Parent = btnCheckOutline2
			}
		)

		utility.new(
			"UIGradient",
			{
				Color = ColorSequence.new{
					ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)),
					ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))
				},
				Rotation = 90,
				Parent = btnCheckBg
			}
		)

		local btnCheck = utility.new(
			"TextButton",
			{
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Text = "Check Key",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = textsize,
				TextStrokeTransparency = 0,
				Font = font,
				ZIndex = 15009,
				Parent = btnCheckBg
			}
		)

		local btnDiscordOutline = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Size = UDim2.new(0.5, -4, 0, 24),
				Position = UDim2.new(0.5, 4, 0, 74),
				ZIndex = 15006,
				Parent = keyHolder
			}
		)

		local btnDiscordOutline2 = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(56, 56, 56),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 15007,
				Parent = btnDiscordOutline
			}
		)

		local btnDiscordBg = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 15008,
				Parent = btnDiscordOutline2
			}
		)

		utility.new(
			"UIGradient",
			{
				Color = ColorSequence.new{
					ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)),
					ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))
				},
				Rotation = 90,
				Parent = btnDiscordBg
			}
		)

		local btnDiscord = utility.new(
			"TextButton",
			{
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Text = "Copy Discord",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = textsize,
				TextStrokeTransparency = 0,
				Font = font,
				ZIndex = 15009,
				Parent = btnDiscordBg
			}
		)

		local statusLabel = utility.new(
			"TextLabel",
			{
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 20),
				Position = UDim2.new(0, 0, 0, 108),
				Font = font,
				Text = "",
				TextColor3 = Color3.fromRGB(255, 80, 80),
				TextSize = textsize,
				TextStrokeTransparency = 0,
				TextXAlignment = "Center",
				ZIndex = 15006,
				Parent = keyHolder
			}
		)

		table.insert(window.themeitems["accent"]["BackgroundColor3"], keyOutline)
		table.insert(window.themeitems["accent"]["TextColor3"], discordLinkText)

		utility.dragify(keyTitle, keyOutline)

		if isMobile then
			utility.new(
				"UIScale",
				{
					Scale = math.clamp(math.min((cam.ViewportSize.Y - 20) / 400, (cam.ViewportSize.X - 20) / 380), 0.7, 1),
					Parent = keyOutline
				}
			)
		end

		btnDiscord.MouseButton1Click:Connect(function()
			local copied = false
			if setclipboard then
				pcall(function() setclipboard(discordLink) copied = true end)
			elseif toclipboard then
				pcall(function() toclipboard(discordLink) copied = true end)
			end
			if copied then
				statusLabel.TextColor3 = Color3.fromRGB(142, 187, 255)
				statusLabel.Text = "Discord copied to clipboard!"
			else
				statusLabel.TextColor3 = Color3.fromRGB(255, 200, 80)
				statusLabel.Text = "Join: " .. discordLink
			end
		end)

		local function verifyKey()
			local entered = string.gsub(keyTextBox.Text, "^%s*(.-)%s*$", "%1")
			if entered == correctKey then
				statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
				statusLabel.Text = "Key correct! Loading..."
				window.keyverified = true
				pcall(function()
					if writefile then
						writefile("kittyware_key.txt", entered)
						if isfolder and isfolder("KittyWare") then
							writefile("KittyWare/key.txt", entered)
						end
					end
				end)
				task.delay(0.4, function()
					keyOutline:Destroy()
					outline.Visible = true
					window.toggled = true
					if window.isMobile then
						window:togglemobilebutton(true)
					end
				end)
			else
				statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
				statusLabel.Text = "Invalid key! Get key in Discord"
				keyTextBox.Text = ""
			end
		end

		btnCheck.MouseButton1Click:Connect(verifyKey)
		keyTextBox.FocusLost:Connect(function(enterPressed)
			if enterPressed then
				verifyKey()
			end
		end)
	end
	window.labels[#window.labels+1] = titletext
	setmetatable(window, library)
	return window
end

function library:toggle()
	if self.destroyed then return end
	if self.keyverified == false then return end
	if self.cooldown then return end
	self.cooldown = true
	self.toggled = not self.toggled
	if self.x == false and self.y == false then
		self.screen.Enabled = self.toggled
	else
		if self.toggled then
			self.outline.Visible = true
			ts:Create(self.outline, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = self.saved or UDim2.new(0.5, 0, 0.5, 0)}):Play()
		else
			self.saved = self.outline.Position
			local xx = (self.outline.AbsolutePosition.X + (self.outline.AbsoluteSize.X / 2)) < (cam.ViewportSize.X / 2) and -3 or 3
			local yy = self.y and ((self.outline.AbsolutePosition.Y + (self.outline.AbsoluteSize.Y / 2)) < (cam.ViewportSize.Y / 2) and -3 or 3) or self.saved.Y.Scale
			local yyy = self.y and 0 or self.saved.Y.Offset
			local tw = ts:Create(self.outline, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(xx, 0, yy, yyy)})
			tw:Play()
			tw.Completed:Connect(function()
				if not self.toggled then self.outline.Visible = false end
			end)
		end
	end
	task.wait(0.45)
	self.cooldown = false
end

function library:optimizemobile(enabled)
	if self.destroyed then return end
	if enabled == nil then enabled = true end
	self.mobileoptimized = enabled
	if not self.uiscale then
		local s = utility.new("UIScale", {
			Scale = 1,
			Parent = self.outline
		})
		self.uiscale = s
	end
	if enabled then
		local vp = cam.ViewportSize
		local targetScale = math.clamp(math.min((vp.Y - 30) / 630, (vp.X - 30) / 680), 0.52, 1)
		self.uiscale.Scale = targetScale
		self.outline.Position = UDim2.new(0.5, 0, 0.5, 0)
		if self.keyverified ~= false then
			self:togglemobilebutton(true)
		end
	else
		self.uiscale.Scale = 1
		self.outline.Position = UDim2.new(0.5, 0, 0.5, 0)
	end
end

function library:togglemobilebutton(visible)
	if self.mobilebutton then
		if self.keyverified == false and visible then
			return
		end
		self.mobilebutton.Visible = visible
		return
	end
	if not visible or self.keyverified == false then return end

	local accentColor = (self.theme and self.theme.accent) or Color3.fromRGB(142, 187, 255)

	local mobilebtn = utility.new(
		"TextButton",
		{
			Name = "KittyMobileToggle",
			Size = UDim2.new(0, 48, 0, 48),
			Position = UDim2.new(0, 16, 0.45, 0),
			BackgroundColor3 = Color3.fromRGB(20, 20, 24),
			BorderColor3 = accentColor,
			BorderSizePixel = 2,
			Text = "KW",
			TextColor3 = accentColor,
			TextSize = 16,
			Font = "RobotoMono",
			ZIndex = 10000,
			Active = true,
			Parent = self.screen
		}
	)

	utility.new("UICorner", {
		CornerRadius = UDim.new(0, 24),
		Parent = mobilebtn
	})

	local mobDragStart = nil
	local mobMoved = false
	mobilebtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			mobDragStart = input.Position
			mobMoved = false
		end
	end)
	mobilebtn.InputChanged:Connect(function(input)
		if mobDragStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			if (input.Position - mobDragStart).Magnitude > 8 then
				mobMoved = true
			end
		end
	end)
	utility.dragify(mobilebtn, mobilebtn, self.connections)

	mobilebtn.MouseButton1Click:Connect(function()
		if mobMoved then
			mobMoved = false
			mobDragStart = nil
			return
		end
		if self.keyverified ~= false then
			self:toggle()
		end
	end)

	if self.themeitems and self.themeitems["accent"] then
		table.insert(self.themeitems["accent"]["TextColor3"], mobilebtn)
		table.insert(self.themeitems["accent"]["BorderColor3"], mobilebtn)
	end

	self.mobilebutton = mobilebtn
end

function library:destroy()
	if self.destroyed then return end
	self.destroyed = true
	for _, connection in ipairs(self.connections) do
		connection:Disconnect()
	end
	table.clear(self.connections)
	if self.screen then
		self.screen:Destroy()
	end
end

function library:watermark()
	local watermark = {}
	
	local outline = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(1,0),
			BackgroundColor3 = self.theme.accent,
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderSizePixel = 1,
			Size = UDim2.new(0,300,0,26),
			Position = UDim2.new(1,-10,0,10),
			ZIndex = 9900,
			Visible = false,
			Parent = self.screen
		}
	)
	
	table.insert(self.themeitems["accent"]["BackgroundColor3"],outline)
	
	local outline2 = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderSizePixel = 1,
			Size = UDim2.new(1,-4,1,-4),
			Position = UDim2.new(0.5,0,0.5,0),
			ZIndex = 9901,
			Parent = outline
		}
	)
	
	local indent = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0.5,0,0.5,0),
			ZIndex = 9902,
			Parent = outline2
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-10,1,0),
			Position = UDim2.new(0.5,0,0,0),
			Font = self.font,
			Text = "",
			TextColor3 = Color3.fromRGB(255,255,255),
			TextXAlignment = "Left",
			TextSize = self.textsize,
			TextStrokeTransparency = 0,
			ZIndex = 9903,
			Parent = indent
		}
	)
	
	local con
	con = title:GetPropertyChangedSignal("TextBounds"):Connect(function()
		outline.Size = utility.toScaledUDim2(UDim2.new(0,title.TextBounds.X+20,0,26),outline.Parent)
	end)
	
	watermark = {
		["outline"] = outline,
		["outline2"] = outline2,
		["indent"] = indent,
		["title"] = title,
		["connection"] = con
	}
	
	self.labels[#self.labels+1] = title
	
	setmetatable(watermark,watermarks)
	return watermark
end

function watermarks:update(content)
	local content = content or {}
	local watermark = self
	
	local text = ""
	
	for i,v in pairs(content) do
		text = text..i..": "..v.."  "
	end
	
	text = text:sub(0, -3)
	
	watermark.title.Text = text
end

function watermarks:updateside(side)
	side = utility.removespaces(tostring(side):lower())
	
	local sides = {
		topright = {
			AnchorPoint = Vector2.new(1,0),
			Position = UDim2.new(1,-10,0,10)
		},
		topleft = {
			AnchorPoint = Vector2.new(0,0),
			Position = UDim2.new(0,10,0,10)
		},
		bottomright = {
			AnchorPoint = Vector2.new(1,1),
			Position = UDim2.new(1,-10,1,-10)
		},
		bottomleft = {
			AnchorPoint = Vector2.new(0,1),
			Position = UDim2.new(0,10,1,-10)
		}
	}
	
	if sides[side] then
		self.outline.AnchorPoint = sides[side].AnchorPoint
		self.outline.Position = utility.toScaledUDim2(sides[side].Position,self.outline.Parent)
	end
end

function library:loader(props)
	props = props or {}
	local name = props.name or props.Name or props.LoaderName or props.Loadername or props.loaderName or props.loadername or "Loader"
	local scriptname = props.scriptname or props.Scriptname or props.ScriptName or props.scriptName or "Universal"
	local closed = props.close or props.Close or props.closecallback or props.Closecallback or props.CloseCallback or props.closeCallback or function()end
	local logedin = props.login or props.Login or props.logincallback or props.Logincallback or props.LoginCallback or props.loginCallback or function()end
	local loader = {}
	
	local guiParent = (gethui and gethui()) or cre
	local screen = utility.new(
		"ScreenGui",
		{
			Name = tostring(math.random(0,999999))..tostring(math.random(0,999999)),
			DisplayOrder = 9999,
			ResetOnSpawn = false,
			ZIndexBehavior = "Global"
		}
	)
	if not pcall(function() screen.Parent = guiParent end) or not screen.Parent then
		pcall(function() screen.Parent = cre end)
	end
	
	local outline = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = Color3.fromRGB(168, 52, 235),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderSizePixel = 1,
			Size = UDim2.new(0,300,0,90),
			Position = UDim2.new(0.5,0,0.5,0),
			ZIndex = 9900,
			Visible = false,
			Parent = screen
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderSizePixel = 1,
			Size = UDim2.new(1,-4,1,-4),
			Position = UDim2.new(0.5,0,0.5,0),
			ZIndex = 9901,
			Parent = outline
		}
	)
	
	local indent = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0.5,0,0.5,0),
			ZIndex = 9902,
			Parent = outline2
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-10,0,20),
			Position = UDim2.new(0.5,0,0,0),
			Font = "RobotoMono",
			Text = name,
			TextColor3 = Color3.fromRGB(168, 52, 235),
			TextXAlignment = "Center",
			TextSize = 12,
			TextStrokeTransparency = 0,
			ZIndex = 9903,
			Parent = indent
		}
	)
	
	local scripttitle = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-10,0,20),
			Position = UDim2.new(0.5,0,0,20),
			Font = "RobotoMono",
			Text = "Script: "..scriptname,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextXAlignment = "Center",
			TextSize = 12,
			TextStrokeTransparency = 0,
			ZIndex = 9903,
			Parent = indent
		}
	)
	
	local makebutton = function(name,parent)
		local button_holder = utility.new(
			"Frame",
			{
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 9904,
				Parent = parent
			}
		)
		
		local button_outline = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Position = UDim2.new(0,0,0,0),
				Size = UDim2.new(1,0,1,0),
				ZIndex = 9905,
				Parent = button_holder
			}
		)
		
		local button_outline2 = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(56, 56, 56),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Position = UDim2.new(0,0,0,0),
				Size = UDim2.new(1,0,1,0),
				ZIndex = 9906,
				Parent = button_outline
			}
		)
		
		local button_color = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 0,
				Size = UDim2.new(1,0,0,0),
				Position = UDim2.new(0,0,0,0),
				ZIndex = 9907,
				Parent = button_outline2
			}
		)
		
		utility.new(
			"UIGradient",
			{
				Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
				Rotation = 90,
				Parent = button_color
			}
		)
		
		local button_button = utility.new(
			"TextButton",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,0,1,0),
				Position = UDim2.new(0,0,0,0),
				Text = name,
				TextColor3 = Color3.fromRGB(255,255,255),
				TextSize = 12,
				TextStrokeTransparency = 0,
				Font = "RobotoMono",
				ZIndex = 9908,
				Parent = button_holder
			}
		)
		
		return {button_holder,button_outline,button_button}
	end
	
	local close = makebutton("close",indent)
	local login = makebutton("login",indent)
	
	close[1].AnchorPoint = Vector2.new(0.5,0)
	close[1].Size = UDim2.new(0.5,0,0,20)
	close[1].Position = UDim2.new(0.5,0,0,40)
	
	login[1].AnchorPoint = Vector2.new(0.5,0)
	login[1].Size = UDim2.new(0.5,0,0,20)
	login[1].Position = UDim2.new(0.5,0,0,62)
	
	close[3].MouseButton1Down:Connect(function()
		close[2].BorderColor3 = Color3.fromRGB(168, 52, 235)
		outline:TweenPosition(UDim2.new(-1.5,0,0.5,0),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,0.75,true)
		closed()
		task.wait(0.05)
		close[2].BorderColor3 = Color3.fromRGB(12,12,12)
		task.wait(0.7)
		screen:Remove()
	end)
	
	login[3].MouseButton1Down:Connect(function()
		login[2].BorderColor3 = Color3.fromRGB(168, 52, 235)
		outline:TweenPosition(UDim2.new(1.5,0,0.5,0),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,0.75,true)
		logedin()
		task.wait(0.05)
		login[2].BorderColor3 = Color3.fromRGB(12,12,12)
		task.wait(0.7)
		screen:Remove()
	end)
	
	loader = {
		["outline"] = outline,
		["outline2"] = outline2,
		["indent"] = indent,
		["title"] = title
	}
	
	setmetatable(loader,loaders)
	return loader
end

function loaders:toggle()
	self.outline.Visible = true
end

function watermarks:toggle(bool)
	local watermark = self
	
	watermark.outline.Visible = bool
end

function library:saveconfig()
	local cfg = {}
	
	for i,v in pairs(self.pointers) do
		cfg[i] = {}
		for c,d in pairs(v) do
			cfg[i][c] = {}
			for x,z in pairs(d) do
				if typeof(z.current) == "Color3" then
					cfg[i][c][x] = {z.current.R,z.current.G,z.current.B}
				else
					cfg[i][c][x] = z.current
				end
			end
		end
	end
	
	return hs:JSONEncode(cfg)
end

function library:loadconfig(cfg)
	if typeof(cfg) ~= "string" or cfg == "" then
		return false, "Config path is empty"
	end

	local readSuccess, contents = pcall(readfile, cfg)
	if not readSuccess or typeof(contents) ~= "string" or contents == "" then
		return false, "Config file is missing or empty"
	end

	local decodeSuccess, decoded = pcall(hs.JSONDecode, hs, contents)
	if not decodeSuccess or typeof(decoded) ~= "table" then
		return false, "Config file contains invalid JSON"
	end

	for _, sections in pairs(decoded) do
		if typeof(sections) ~= "table" then
			return false, "Config file has an invalid structure"
		end
		for _, settings in pairs(sections) do
			if typeof(settings) ~= "table" then
				return false, "Config file has an invalid structure"
			end
		end
	end

	for i,v in pairs(decoded) do
		for c,d in pairs(v) do
			for x,z in pairs(d) do
				if z ~= nil then
					if self.pointers[i] ~= nil and self.pointers[i][c] ~= nil and self.pointers[i][c][x] ~= nil then
						self.pointers[i][c][x]:set(z)
					end
				end
			end
		end
	end
	return true, contents
end

function library:settheme(theme,color)
	local window = self
	
	if window.theme[theme] then
		window.theme[theme] = color
	end
	
	if window.themeitems[theme] then
		for i,v in pairs(window.themeitems[theme]) do
			for z,x in pairs(v) do
				if x[i] ~= color then
					x[i] = color
				end
			end
		end
	end
end

function library:setkey(key)
	if typeof(key) == "table" and key[1] and key[2] then
		key = Enum[key[1]][key[2]]
	end
	if typeof(key) == "EnumItem" and (key.EnumType == Enum.KeyCode or key.EnumType == Enum.UserInputType) then
		self.key = key
	end
end

function library:settoggle(side,bool)
	if side == "x" then
		self.x = bool
	else
		self.y = bool
	end
end

function library:setfont(font)
	if font ~= nil then
		local window = self
		for i,v in pairs(window.labels) do
			if v ~= nil then
				v.Font = font
			end
		end
	end
end

function library:settextsize(size)
	if size ~= nil then
		local window = self
		for i,v in pairs(window.labels) do
			if v ~= nil then
				v.TextSize = size
			end
		end
	end
end

function library:page(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	-- // variables
	local page = {}
	-- // main
	local tabbutton = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			LayoutOrder = #self.pages + 1,
			Size = UDim2.new(0,58,1,0),
			Parent = self.tabsbuttons
		}
	)
	utility.tooltip(self, tabbutton, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = tabbutton
		}
	)
	
	local button = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			Parent = tabbutton
		}
	)
	
	local r_line = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(56, 56, 56),
			BorderSizePixel = 0,
			Size = UDim2.new(0,1,0,1),
			Position = UDim2.new(1,0,1,1),
			ZIndex = 2,
			Parent = outline
		}
	)
	
	local l_line = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(1,0),
			BackgroundColor3 = Color3.fromRGB(56, 56, 56),
			BorderSizePixel = 0,
			Size = UDim2.new(0,1,0,1),
			Position = UDim2.new(0,0,1,1),
			ZIndex = 2,
			Parent = outline
		}
	)
	
	local line = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,0,2),
			Position = UDim2.new(0,0,1,0),
			ZIndex = 2,
			Parent = outline
		}
	)
	
	local label = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Size = UDim2.new(0,0,0,20),
			Position = UDim2.new(0.5,0,0,0),
			Font = self.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = false,
			ClipsDescendants = false,
			Parent = outline
		}
	)
	local function updateTabWidth()
		local txt = label.Text
		local sz = label.TextSize
		local scale = (self.uiscale and self.uiscale.Scale) or 1
		if scale < 0.01 then scale = 1 end
		local boundsW = math.max(label.TextBounds.X, label.AbsoluteSize.X / scale, #txt * (sz * 0.65))
		local ok, tsSz = pcall(function()
			return txts:GetTextSize(txt, sz, label.Font, Vector2.new(2000, 20))
		end)
		if ok and tsSz and tsSz.X > boundsW then
			boundsW = tsSz.X
		end
		tabbutton.Size = UDim2.new(0, math.max(30, math.ceil(boundsW) + 18), 1, 0)
	end
	updateTabWidth()
	task.defer(updateTabWidth)
	task.spawn(function()
		pcall(function()
			local p = Instance.new("GetTextBoundsParams")
			p.Text = label.Text
			p.Font = label.FontFace
			p.Size = label.TextSize
			p.Width = 2000
			local b = txts:GetTextBoundsAsync(p)
			if b and b.X > 0 and label.Parent then
				local w = math.max(b.X, label.TextBounds.X, #label.Text * (label.TextSize * 0.65))
				tabbutton.Size = UDim2.new(0, math.max(30, math.ceil(w) + 18), 1, 0)
			end
		end)
	end)
	utility.trackConnection(self.connections, label:GetPropertyChangedSignal("TextBounds"), updateTabWidth)
	utility.trackConnection(self.connections, label:GetPropertyChangedSignal("AbsoluteSize"), updateTabWidth)
	
	local pageholder = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-20,1,-20),
			Position = UDim2.new(0.5,0,0.5,0),
			Visible = false,
			Parent = self.tabs
		}
	)
	
	local left = utility.new(
		"ScrollingFrame",
		{
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(0.5,-5,1,0),
			Position = UDim2.new(0,0,0,0),
			AutomaticCanvasSize = "Y",
			CanvasSize = UDim2.new(0,0,0,0),
			ScrollBarImageTransparency = 0.35,
			ScrollBarImageColor3 = self.theme.accent or Color3.fromRGB(142, 187, 255),
			ScrollBarThickness = 3,
			ClipsDescendants = true,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollingEnabled = true,
			VerticalScrollBarInset = Enum.ScrollBarInset.None,
			VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Right,
			Selectable = false,
			Parent = pageholder
		}
	)
	
	table.insert(self.themeitems["accent"]["ScrollBarImageColor3"], left)
	
	utility.new(
		"UIListLayout",
		{
			FillDirection = "Vertical",
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0,12),
			Parent = left
		}
	)
	
	utility.new(
		"UIPadding",
		{
			PaddingBottom = UDim.new(0, 16),
			PaddingTop = UDim.new(0, 4),
			PaddingLeft = UDim.new(0, 2),
			PaddingRight = UDim.new(0, 6),
			Parent = left
		}
	)
	
	local right = utility.new(
		"ScrollingFrame",
		{
			AnchorPoint = Vector2.new(1,0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(0.5,-5,1,0),
			Position = UDim2.new(1,0,0,0),
			AutomaticCanvasSize = "Y",
			CanvasSize = UDim2.new(0,0,0,0),
			ScrollBarImageTransparency = 0.35,
			ScrollBarImageColor3 = self.theme.accent or Color3.fromRGB(142, 187, 255),
			ScrollBarThickness = 3,
			ClipsDescendants = true,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollingEnabled = true,
			VerticalScrollBarInset = Enum.ScrollBarInset.None,
			VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Right,
			Selectable = false,
			Parent = pageholder
		}
	)
	
	table.insert(self.themeitems["accent"]["ScrollBarImageColor3"], right)
	
	utility.new(
		"UIListLayout",
		{
			FillDirection = "Vertical",
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0,12),
			Parent = right
		}
	)
	
	utility.new(
		"UIPadding",
		{
			PaddingBottom = UDim.new(0, 16),
			PaddingTop = UDim.new(0, 4),
			PaddingLeft = UDim.new(0, 2),
			PaddingRight = UDim.new(0, 6),
			Parent = right
		}
	)
	-- // page tbl
	page = {
		["library"] = self,
		["outline"] = outline,
		["r_line"] = r_line,
		["l_line"] = l_line,
		["line"] = line,
		["page"] = pageholder,
		["left"] = left,
		["right"] = right,
		["open"] = false,
		["pointers"] = {}
	}
	
	table.insert(self.pages,page)
	
	button.MouseButton1Down:Connect(function()
		if page.open == false then
			for i,v in pairs(self.pages) do
				if v ~= page then
					if v.open then
						v.page.Visible = false
						v.open = false
						v.outline.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
						v.line.Size = utility.toScaledUDim2(UDim2.new(1,0,0,2),v.line.Parent)
						v.line.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
					end
				end
			end
			
			self:closewindows()
			
			page.page.Visible = true
			page.open = true
			page.outline.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
			page.line.Size = utility.toScaledUDim2(UDim2.new(1,0,0,3),page.line.Parent)
			page.line.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
		end
	end)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		self.pointers[tostring(pointer)] = page.pointers
	end
	
	self.labels[#self.labels+1] = label
	-- // metatable indexing + return
	setmetatable(page, pages)
	return page
end

function pages:openpage()
	local page = self
	
	if page.open == false then
		for i,v in pairs(page.library.pages) do
			if v ~= page then
				if v.open then
					v.page.Visible = false
					v.open = false
					v.outline.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
					v.line.Size = utility.toScaledUDim2(UDim2.new(1,0,0,2),v.line.Parent)
					v.line.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
				end
			end
		end
		
		page.page.Visible = true
		page.open = true
		page.outline.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
		page.line.Size = utility.toScaledUDim2(UDim2.new(1,0,0,3),page.line.Parent)
		page.line.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	end
end

function pages:section(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	local side = props.side or props.Side or props.sectionside or props.Sectionside or props.SectionSide or props.sectionSide or "left"
	local size = props.size or props.Size or props.yaxis or props.yAxis or props.YAxis or props.Yaxis or 200
	side = side:lower()
	-- // variables
	local section = {}
	-- // main
	local colParent = self[side] or self.left
	local sectionholder = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,size),
			Parent = colParent
		}
	)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = sectionholder
		}
	)
	
	local color = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundColor3 = self.library.theme.accent,
			BorderSizePixel = 0,
			Size = UDim2.new(1,-2,0,1),
			Position = UDim2.new(0.5,0,0,0),
			Parent = outline
		}
	)
	
	table.insert(self.library.themeitems["accent"]["BackgroundColor3"],color)
	
	local content = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1,-12,1,-25),
			Position = UDim2.new(0.5,0,1,-5),
			Parent = outline
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-5,0,20),
			Position = UDim2.new(0,5,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = outline
		}
	)
	
	local contentLayout = utility.new(
		"UIListLayout",
		{
			FillDirection = "Vertical",
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0,5),
			Parent = content
		}
	)
	-- // section tbl
	section = {
		["library"] = self.library,
		["sectionholder"] = sectionholder,
		["color"] = color,
		["content"] = content,
		["pointers"] = {},
		["_autoFit"] = true
	}
	section.native = section

	local nextItemOrder = 0
	local fitScheduled = false
	local function fitSectionNow()
		if not (sectionholder.Parent and content.Parent) then return end
		local scale = (section.library and section.library.uiscale and section.library.uiscale.Scale) or 1
		if scale < 0.01 then scale = 1 end
		local cH = contentLayout.AbsoluteContentSize.Y / scale
		if cH > 2 then
			sectionholder.Size = UDim2.new(1, 0, 0, math.ceil(cH) + 30)
			return
		end
		local total, count = 0, 0
		for _, child in ipairs(content:GetChildren()) do
			if child:IsA("GuiObject") and child.Visible then
				local h = child.Size.Y.Offset
				local absH = child.AbsoluteSize.Y / scale
				if absH > h then h = absH end
				if h > 0 then
					total = total + h
					count = count + 1
				end
			end
		end
		if count > 0 then
			sectionholder.Size = UDim2.new(1, 0, 0, math.ceil(total + 5 * (count - 1)) + 30)
		end
	end
	local function scheduleSectionFit()
		if fitScheduled then return end
		fitScheduled = true
		task.defer(function()
			fitScheduled = false
			fitSectionNow()
		end)
	end
	utility.trackConnection(self.library.connections, content.ChildAdded, function(child)
		if child:IsA("GuiObject") then
			if child.LayoutOrder == 0 then
				nextItemOrder = nextItemOrder + 1
				child.LayoutOrder = nextItemOrder
			end
			scheduleSectionFit()
		end
	end)
	utility.trackConnection(self.library.connections, content.ChildRemoved, scheduleSectionFit)
	utility.trackConnection(self.library.connections, contentLayout:GetPropertyChangedSignal("AbsoluteContentSize"), scheduleSectionFit)
	task.defer(fitSectionNow)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = section.pointers
		end
	end
	
	self.library.labels[#self.library.labels+1] = title
	-- // metatable indexing + return
	setmetatable(section, sections)
	return section
end

function pages:multisection(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	local side = props.side or props.Side or props.sectionside or props.Sectionside or props.SectionSide or props.sectionSide or "left"
	local size = props.size or props.Size or props.yaxis or props.yAxis or props.YAxis or props.Yaxis or 200
	side = side:lower()
	-- // variables
	local multisection = {}
	-- // main
	local colParent = self[side] or self.left
	local sectionholder = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,size),
			Parent = colParent
		}
	)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = sectionholder
		}
	)
	
	local color = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundColor3 = self.library.theme.accent,
			BorderSizePixel = 0,
			Size = UDim2.new(1,-2,0,1),
			Position = UDim2.new(0.5,0,0,0),
			Parent = outline
		}
	)
	
	table.insert(self.library.themeitems["accent"]["BackgroundColor3"],color)
	
	local tabsholder = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0,1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,-15),
			Position = UDim2.new(0,0,1,0),
			Parent = outline
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-5,0,20),
			Position = UDim2.new(0,5,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = outline
		}
	)
	
	local buttons = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1,-6,0,20),
			Position = UDim2.new(0.5,0,0,5),
			Parent = tabsholder
		}
	)
	
	local tabs = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,1),
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,-6,1,-27),
			Position = UDim2.new(0.5,0,1,-3),
			Parent = tabsholder
		}
	)
	
	utility.new(
		"UIListLayout",
		{
			FillDirection = "Horizontal",
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0,3),
			Parent = buttons
		}
	)
	
	local tabs_outline = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = tabs
		}
	)
	-- // section tbl
	multisection = {
		["library"] = self.library,
		["sectionholder"] = sectionholder,
		["color"] = color,
		["tabsholder"] = tabsholder,
		["mssections"] = {},
		["buttons"] = buttons,
		["tabs"] = tabs,
		["tabs_outline"] = tabs_outline,
		["pointers"] = {}
	}
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = multisection.pointers
		end
	end
	
	self.library.labels[#self.library.labels+1] = title
	-- // metatable indexing + return
	setmetatable(multisection,multisections)
	return multisection
end

function multisections:section(props)
	props = props or {}
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	-- // variables
	local mssection = {}
	-- // main
	local tabbutton = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			LayoutOrder = #self.mssections + 1,
			Size = UDim2.new(0,60,0,20),
			Parent = self.buttons
		}
	)
	utility.tooltip(self.library, tabbutton, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = tabbutton
		}
	)
	
	local button = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			Parent = tabbutton
		}
	)
	
	local r_line = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(56, 56, 56),
			BorderSizePixel = 0,
			Size = UDim2.new(0,1,0,1),
			Position = UDim2.new(1,0,1,1),
			ZIndex = 2,
			Parent = outline
		}
	)
	
	local l_line = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(1,0),
			BackgroundColor3 = Color3.fromRGB(56, 56, 56),
			BorderSizePixel = 0,
			Size = UDim2.new(0,1,0,1),
			Position = UDim2.new(0,0,1,1),
			ZIndex = 2,
			Parent = outline
		}
	)
	
	local line = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(20, 20, 20),
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,0,2),
			Position = UDim2.new(0,0,1,0),
			ZIndex = 2,
			Parent = outline
		}
	)
	
	local label = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Size = UDim2.new(0,0,0,20),
			Position = UDim2.new(0.5,0,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = false,
			ClipsDescendants = false,
			Parent = outline
		}
	)
	local function updateSubTabWidth()
		local txt = label.Text
		local sz = label.TextSize
		local scale = (self.library.uiscale and self.library.uiscale.Scale) or 1
		if scale < 0.01 then scale = 1 end
		local boundsW = math.max(label.TextBounds.X, label.AbsoluteSize.X / scale, #txt * (sz * 0.65))
		local ok, tsSz = pcall(function()
			return txts:GetTextSize(txt, sz, label.Font, Vector2.new(2000, 20))
		end)
		if ok and tsSz and tsSz.X > boundsW then
			boundsW = tsSz.X
		end
		tabbutton.Size = UDim2.new(0, math.max(30, math.ceil(boundsW) + 18), 0, 20)
	end
	updateSubTabWidth()
	task.defer(updateSubTabWidth)
	utility.trackConnection(self.library.connections, label:GetPropertyChangedSignal("TextBounds"), updateSubTabWidth)
	utility.trackConnection(self.library.connections, label:GetPropertyChangedSignal("AbsoluteSize"), updateSubTabWidth)
	
	local content = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1,-6,1,-27),
			Position = UDim2.new(0.5,0,1,-3),
			Parent = self.tabs_outline
		}
	)
	
	utility.new(
		"UIListLayout",
		{
			FillDirection = "Vertical",
			Padding = UDim.new(0,5),
			Parent = content
		}
	)
	-- // mssection tbl
	mssection = {
		["library"] = self.library,
		["outline"] = outline,
		["r_line"] = r_line,
		["l_line"] = l_line,
		["line"] = line,
		["content"] = content,
		["open"] = false,
		["pointers"] = {}
	}
	
	table.insert(self.mssections,mssection)
	
	button.MouseButton1Down:Connect(function()
		if mssection.open == false then
			for i,v in pairs(self.mssections) do
				if v ~= mssection then
					if v.open then
						if v.content then
							v.content.Visible = false
						end
						v.open = false
						v.outline.BackgroundColor3 = Color3.fromRGB(31, 31 ,31)
						v.line.Size = utility.toScaledUDim2(UDim2.new(1,0,0,2),v.line.Parent)
						v.line.BackgroundColor3 = Color3.fromRGB(31, 31 ,31)
					end
				end
			end
			
			mssection.library:closewindows()
			
			mssection.content.Visible = true
			mssection.open = true
			mssection.outline.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
			mssection.line.Size = utility.toScaledUDim2(UDim2.new(1,0,0,3),mssection.line.Parent)
			mssection.line.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
		end
	end)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = mssection.pointers
		end
	end
	
	self.library.labels[#self.library.labels+1] = label
	-- // metatable indexing + return
	setmetatable(mssection,mssections)
	return mssection
end

function sections:toggle(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	local def = props.def or props.Def or props.default or props.Default or props.toggle or props.Toggle or props.toggled or props.Toggled or false
	local callback = props.callback or props.callBack or props.CallBack or props.Callback or function()end
	-- // variables
	local toggle = {}
	-- // main
	local toggleholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,15),
			Parent = self.content
		}
	)
	utility.tooltip(self.library, toggleholder, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(0,15,0,15),
			Parent = toggleholder
		}
	)
	
	local button = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			Parent = toggleholder
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-20,1,0),
			Position = UDim2.new(0,20,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = toggleholder
		}
	)
	
	local col = Color3.fromRGB(20, 20, 20)
	if def then
		col = self.library.theme.accent
	end
	
	local color = utility.new(
		"Frame",
		{
			BackgroundColor3 = col,
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = outline
		}
	)
	if def then
		table.insert(self.library.themeitems["accent"]["BackgroundColor3"],color)
	end
	
	utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = color
		}
	)
	-- // toggle tbl
	toggle = {
		["library"] = self.library,
		["name"] = name,
		["toggleholder"] = toggleholder,
		["holder"] = toggleholder,
		["title"] = title,
		["color"] = color,
		["callback"] = callback,
		["current"] = def
	}
	
	button.MouseButton1Down:Connect(function()
		if toggle.current then
			toggle.callback(false)
			toggle.color.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
			local find = table.find(self.library.themeitems["accent"]["BackgroundColor3"],toggle.color)
			if find then
				table.remove(self.library.themeitems["accent"]["BackgroundColor3"],find)
			end
			toggle.current = false
		else
			toggle.callback(true)
			toggle.color.BackgroundColor3 = self.library.theme.accent
			table.insert(self.library.themeitems["accent"]["BackgroundColor3"],toggle.color)
			toggle.current = true
		end
	end)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = toggle
		end
	end
	
	self.library.labels[#self.library.labels+1] = title
	-- // metatable indexing + return
	setmetatable(toggle, toggles)
	return toggle
end

function toggles:set(bool)
	if bool ~= nil then
		local toggle = self
		toggle.callback(bool)
		toggle.current = bool
		local accList = self.library.themeitems["accent"]["BackgroundColor3"]
		if bool then
			toggle.color.BackgroundColor3 = self.library.theme.accent
			if not table.find(accList, toggle.color) then
				table.insert(accList, toggle.color)
			end
		else
			toggle.color.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
			local find = table.find(accList, toggle.color)
			if find then
				table.remove(accList, find)
			end
		end
	end
end

function sections:label(props, opts)
	local textStr, wrap, col
	if type(props) == "table" then
		textStr = tostring(props.name or props.Name or props.text or props.Text or "")
		wrap = (props.wrap or props.Wrap) and true or false
		col = props.color or props.Color
	else
		opts = type(opts) == "table" and opts or {}
		textStr = tostring(props or "")
		wrap = (opts.wrap or opts.Wrap) and true or false
		col = opts.color or opts.Color
	end
	local labelholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			AutomaticSize = wrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
			Size = UDim2.new(1,0,0,wrap and 0 or 16),
			Parent = self.content
		}
	)
	local lbl = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			AutomaticSize = wrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
			Size = UDim2.new(1,0,wrap and 0 or 1,0),
			Font = self.library.font,
			Text = textStr,
			TextColor3 = col or Color3.fromRGB(210,210,215),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextWrapped = wrap,
			TextXAlignment = "Left",
			TextYAlignment = wrap and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
			Parent = labelholder
		}
	)
	self.library.labels[#self.library.labels+1] = lbl
	local obj = {
		library = self.library,
		frame = labelholder,
		label = lbl,
		current = textStr,
	}
	function obj:set(s)
		ensureExecIdentity()
		local val = tostring(s or "")
		self.current = val
		lbl.Text = val
	end
	obj.SetText = obj.set
	function obj:SetVisible(on)
		ensureExecIdentity()
		labelholder.Visible = on and true or false
	end
	return obj
end

function sections:AddLabel(str, opts)
	return self:label(str, opts)
end

function sections:button(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or "new button"
	local callback = props.callback or props.callBack or props.CallBack or props.Callback or function()end
	-- // variables
	local button = {}
	-- // main
	local buttonholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,20),
			Parent = self.content
		}
	)
	utility.tooltip(self.library, buttonholder, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = buttonholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = outline
		}
	)
	
	local color = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(30, 30, 30),
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			Parent = outline2
		}
	)
	
	local gradient = utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = color
		}
	)
	
	local buttonpress = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			Font = self.library.font,
			Parent = buttonholder
		}
	)
	
	buttonpress.MouseButton1Down:Connect(function()
		callback()
		outline.BorderColor3 = self.library.theme.accent
		table.insert(self.library.themeitems["accent"]["BorderColor3"],outline)
		task.wait(0.05)
		outline.BorderColor3 = Color3.fromRGB(12, 12, 12)
		local find = table.find(self.library.themeitems["accent"]["BorderColor3"],outline)
		if find then
			table.remove(self.library.themeitems["accent"]["BorderColor3"],find)
		end
	end)
	-- // button tbl
	button = {
		["library"] = self.library
	}
	
	self.library.labels[#self.library.labels+1] = buttonpress
	-- // metatable indexing + return
	setmetatable(button, buttons)
	return button
end

function sections:slider(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	local def = props.def or props.Def or props.default or props.Default or 0
	local max = props.max or props.Max or props.maximum or props.Maximum or 100
	local min = props.min or props.Min or props.minimum or props.Minimum or 0
	local rounding = props.rounding or props.Rounding or props.round or props.Round or props.decimals or props.Decimals or false
	local ticking = props.tick or props.Tick or props.ticking or props.Ticking or false
	local measurement = props.measurement or props.Measurement or props.digit or props.Digit or props.calc or props.Calc or ""
	local callback = props.callback or props.callBack or props.CallBack or props.Callback or function()end
	if type(rounding) == "number" and rounding > 0 then
		local mult = 10 ^ rounding
		def = math.clamp(math.floor(def * mult + 0.5) / mult, min, max)
	else
		def = math.clamp(math.floor(def + 0.5), min, max)
	end
	-- // variables
	local slider = {}
	-- // main
	local sliderholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,27),
			Parent = self.content
		}
	)
	utility.tooltip(self.library, sliderholder, props.tooltip or props.Tooltip or "Drag or click box / right-click to type number")
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,12),
			Position = UDim2.new(0,0,0,15),
			Parent = sliderholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(30, 30, 30),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = outline
		}
	)	
	
	local value = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,2),
			Position = UDim2.new(0,0,0.5,0),
			Font = self.library.font,
			Text = def..measurement.."/"..max..measurement,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			ZIndex = 3,
			Parent = outline
		}
	)
	
	local color = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(30, 30, 30),
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			Parent = outline2
		}
	)
	
	utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = color
		}
	)
	
	local initRatio = (max - min) ~= 0 and math.clamp((def - min) / (max - min), 0, 1) or 0
	local slide = utility.new(
		"Frame",
		{
			BackgroundColor3 = self.library.theme.accent,
			BorderSizePixel = 0,
			Size = UDim2.new(initRatio, 0, 1, 0),
			ZIndex = 2,
			Parent = outline
		}
	)
	table.insert(self.library.themeitems["accent"]["BackgroundColor3"],slide)
	
	utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = slide
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-54,0,15),
			Position = UDim2.new(0,0,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = sliderholder
		}
	)

	-- // numbox outline
	local numbox_outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			ClipsDescendants = true,
			Size = UDim2.new(0, 48, 0, 13),
			Position = UDim2.new(1, -48, 0, 0),
			ZIndex = 5,
			Parent = sliderholder
		}
	)

	-- // numbox
	local numbox = utility.new(
		"TextBox",
		{
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Size = UDim2.new(1, 0, 1, 0),
			Position = UDim2.new(0, 0, 0, 0),
			Font = self.library.font,
			Text = tostring(def),
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Center",
			TextWrapped = false,
			ClearTextOnFocus = false,
			ZIndex = 6,
			Parent = numbox_outline
		}
	)

	-- // slider button
	local sliderbutton = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 14),
			Position = UDim2.new(0, 0, 0, 14),
			Text = "",
			ZIndex = 4,
			Parent = sliderholder
		}
	)

	table.insert(self.library.boxes, {frame = numbox_outline, target = numbox_outline})
	-- // slider tbl
	slider = {
		["library"] = self.library,
		["outline"] = outline,
		["sliderbutton"] = sliderbutton,
		["title"] = title,
		["value"] = value,
		["numbox"] = numbox,
		["numbox_outline"] = numbox_outline,
		["slide"] = slide,
		["color"] = color,
		["max"] = max,
		["min"] = min,
		["current"] = def,
		["measurement"] = measurement,
		["tick"] = ticking,
		["rounding"] = rounding,
		["callback"] = callback
	}

	local function updateDisplay(newres)
		value.Text = newres .. slider.measurement .. "/" .. slider.max .. slider.measurement
		if not numbox:IsFocused() then
			numbox.Text = tostring(newres)
		end
	end

	local function slide(direct)
		local colWidth = slider.color.AbsoluteSize.X
		local mouseX = uis:GetMouseLocation().X
		local size = math.clamp(mouseX - slider.color.AbsolutePosition.X, 0, colWidth)
		local ratio = colWidth > 0 and (size / colWidth) or 0
		local result = (slider.max - slider.min) * ratio + slider.min
		local newres
		if type(slider.rounding) == "number" and slider.rounding > 0 then
			local mult = 10 ^ slider.rounding
			newres = math.clamp(math.floor(result * mult + 0.5) / mult, slider.min, slider.max)
		else
			newres = math.clamp(math.floor(result + 0.5), slider.min, slider.max)
		end
		if slider.current ~= newres then
			slider.current = newres
			updateDisplay(newres)
			slider.callback(newres)
		end

		local fillRatio = (slider.max - slider.min) ~= 0 and math.clamp((newres - slider.min) / (slider.max - slider.min), 0, 1) or 0
		local targetRatio = slider.tick and fillRatio or (colWidth > 0 and (size / colWidth) or fillRatio)
		if direct then
			slider.slide.Size = UDim2.new(targetRatio, 0, 1, 0)
		else
			slider.slide:TweenSize(UDim2.new(targetRatio, 0, 1, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.15, true)
		end
	end
	slider._slideFast = function() slide(true) end
	slider._onRelease = function()
		outline.BorderColor3 = Color3.fromRGB(12, 12, 12)
		local find = table.find(self.library.themeitems["accent"]["BorderColor3"], outline)
		if find then
			table.remove(self.library.themeitems["accent"]["BorderColor3"], find)
		end
	end
	
	local lastClick = 0
	sliderbutton.MouseButton1Down:Connect(function()
		local now = os.clock()
		if now - lastClick < 0.35 then
			numbox:CaptureFocus()
			return
		end
		lastClick = now
		slider.holding = true
		self.library._activeSlider = slider
		slide(true)
		local borderList = self.library.themeitems["accent"]["BorderColor3"]
		if not table.find(borderList, outline) then
			table.insert(borderList, outline)
		end
		outline.BorderColor3 = self.library.theme.accent
	end)

	sliderbutton.MouseButton2Down:Connect(function()
		numbox:CaptureFocus()
	end)

	-- // text filtering (supports decimals when rounding > 0)
	local allowDec = type(slider.rounding) == "number" and slider.rounding > 0
	local maxDigits = math.max(#tostring(slider.max), #tostring(slider.min)) + (allowDec and (slider.rounding + 1) or 0)
	local maxChars = slider.min < 0 and (maxDigits + 1) or maxDigits

	numbox:GetPropertyChangedSignal("Text"):Connect(function()
		local text = numbox.Text
		local isNeg = slider.min < 0 and text:sub(1, 1) == "-"
		local body = isNeg and text:sub(2) or text
		local cleanBody
		if allowDec then
			local dotSeen = false
			cleanBody = body:gsub("[^%d%.]", ""):gsub("%.", function()
				if dotSeen then return "" end
				dotSeen = true
				return "."
			end)
		else
			cleanBody = body:gsub("%D", "")
		end
		local clean = (isNeg and "-" or "") .. cleanBody

		if #clean > maxChars then
			clean = clean:sub(1, maxChars)
		end

		local num = tonumber(clean)
		if num then
			if num > slider.max then
				clean = tostring(slider.max)
			elseif num < slider.min and #clean >= maxChars then
				clean = tostring(slider.min)
			end
		end

		if clean ~= text then
			numbox.Text = clean
		end
	end)

	numbox.Focused:Connect(function()
		numbox_outline.BorderColor3 = self.library.theme.accent
		local borderList = self.library.themeitems["accent"]["BorderColor3"]
		if not table.find(borderList, numbox_outline) then
			table.insert(borderList, numbox_outline)
		end
		numbox.Text = tostring(slider.current)
	end)

	numbox.FocusLost:Connect(function(enterPressed)
		numbox_outline.BorderColor3 = Color3.fromRGB(56, 56, 56)
		local find = table.find(self.library.themeitems["accent"]["BorderColor3"], numbox_outline)
		if find then
			table.remove(self.library.themeitems["accent"]["BorderColor3"], find)
		end

		local rawText = numbox.Text
		local num = tonumber(rawText)
		if num ~= nil then
			if allowDec then
				local mult = 10 ^ slider.rounding
				num = math.clamp(math.floor(num * mult + 0.5) / mult, slider.min, slider.max)
			else
				num = math.clamp(math.floor(num + 0.5), slider.min, slider.max)
			end
			slider:set(num)
		else
			numbox.Text = tostring(slider.current)
		end
	end)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = slider
		end
	end
	
	self.library.labels[#self.library.labels+1] = title
	self.library.labels[#self.library.labels+1] = value
	self.library.labels[#self.library.labels+1] = numbox
	-- // metatable indexing + return
	setmetatable(slider, sliders)
	return slider
end

function sliders:set(value)
	local num = tonumber(value) or self.min
	if type(self.rounding) == "number" and self.rounding > 0 then
		local mult = 10 ^ self.rounding
		num = math.clamp(math.floor(num * mult + 0.5) / mult, self.min, self.max)
	else
		num = math.clamp(math.floor(num + 0.5), self.min, self.max)
	end
	self.value.Text = num .. self.measurement .. "/" .. self.max .. self.measurement
	self.current = num
	if self.numbox and not self.numbox:IsFocused() then
		self.numbox.Text = tostring(num)
	end
	self.callback(num)
	local fillRatio = (self.max - self.min) ~= 0 and math.clamp((num - self.min) / (self.max - self.min), 0, 1) or 0
	self.slide:TweenSize(UDim2.new(fillRatio, 0, 1, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.15, true)
end

function library:closewindows(ignore)
	local window = self
	
	for i,v in pairs(window.dropdowns) do
		if v ~= ignore then
			if v.open then
				v.optionsholder.Visible = false
				v.indicator.Text = "+"
				v.open = false
			end
		end
	end
	
	for i,v in pairs(window.multiboxes) do
		if v ~= ignore then
			if v.open then
				v.optionsholder.Visible = false
				v.indicator.Text = "+"
				v.open = false
			end
		end
	end
	
	for i,v in pairs(window.buttonboxs) do
		if v ~= ignore then
			if v.open then
				v.optionsholder.Visible = false
				v.indicator.Text = "+"
				v.open = false
			end
		end
	end
	
	for i,v in pairs(window.colorpickers) do
		if v ~= ignore then
			if v.open then
				v.cpholder.Visible = false
				v.open = false
			end
		end
	end
	if window._syncPopupState then window:_syncPopupState() end
end

function sections:dropdown(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	local def = props.def or props.Def or props.default or props.Default or ""
	local max = props.max or props.Max or props.maximum or props.Maximum or 4
	local options = props.options or props.Options or props.Settings or props.settings or {}
	local callback = props.callback or props.callBack or props.CallBack or props.Callback or function()end
	-- // variables
	local dropdown = {}
	-- // main
	local dropdownholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,35),
			ZIndex = 2,
			Parent = self.content
		}
	)
	utility.tooltip(self.library, dropdownholder, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,20),
			Position = UDim2.new(0,0,0,15),
			Parent = dropdownholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = outline
		}
	)
	
	local color = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(30, 30, 30),
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = outline2
		}
	)
	
	utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = color
		}
	)
	
	local value = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-20,1,0),
			Position = UDim2.new(0,5,0,0),
			Font = self.library.font,
			Text = def,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			ClipsDescendants = true,
			Parent = outline
		}
	)
	
	local indicator = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-10,1,0),
			Position = UDim2.new(0.5,0,0,0),
			Font = self.library.font,
			Text = "+",
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Right",
			ClipsDescendants = true,
			Parent = outline
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,15),
			Position = UDim2.new(0,0,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = dropdownholder
		}
	)
	
	local dropdownbutton = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			Parent = dropdownholder
		}
	)
	
	local optionsholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,20),
			Position = UDim2.new(0,0,0,34),
			Visible = false,
			Parent = dropdownholder
		}
	)
	
	local size = #options
	
	size = math.clamp(size,1,max)
	
	local optionsoutline = utility.new(
		"ScrollingFrame",
		{
			BackgroundColor3 = Color3.fromRGB(56, 56, 56),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,size,2),
			Position = UDim2.new(0,0,0,0),
			ClipsDescendants = true,
			CanvasSize = UDim2.new(0,0,0,18*#options),
			ScrollBarImageTransparency = 0.25,
			ScrollBarImageColor3 = Color3.fromRGB(0,0,0),
			ScrollBarThickness = 5,
			VerticalScrollBarInset = "ScrollBar",
			VerticalScrollBarPosition = "Right",
			ZIndex = 12,
			Parent = optionsholder
		}
	)
	
	utility.new(
		"UIListLayout",
		{
			FillDirection = "Vertical",
			Parent = optionsoutline
		}
	)
	-- // dropdown tbl
	dropdown = {
		["library"] = self.library,
		["optionsholder"] = optionsholder,
		["optionsoutline"] = optionsoutline,
		["indicator"] = indicator,
		["options"] = options,
		["max"] = max,
		["title"] = title,
		["value"] = value,
		["open"] = false,
		["titles"] = {},
		["current"] = def,
		["callback"] = callback
	}
	dropdown.native = dropdown
	
	table.insert(dropdown.library.dropdowns,dropdown)

	local function buildOptions(optsList)
		for _, child in ipairs(optionsoutline:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		table.clear(dropdown.titles)
		dropdown.options = optsList or {}
		local visCount = math.clamp(#dropdown.options, 1, max)
		optionsoutline.Size = UDim2.new(1, 0, visCount, 2)
		optionsoutline.CanvasSize = UDim2.new(0, 0, 0, 18 * #dropdown.options)

		for _, v in pairs(dropdown.options) do
			local vStr = tostring(v)
			local ddoptionbutton = utility.new(
				"TextButton",
				{
					AnchorPoint = Vector2.new(0,0),
					BackgroundTransparency = 1,
					Size = UDim2.new(1,0,0,18),
					Text = "",
					ZIndex = 13,
					Parent = optionsoutline
				}
			)
			
			local ddoptiontitle = utility.new(
				"TextLabel",
				{
					AnchorPoint = Vector2.new(0.5,0),
					BackgroundTransparency = 1,
					Size = UDim2.new(1,-10,1,0),
					Position = UDim2.new(0.5,0,0,0),
					Font = self.library.font,
					Text = vStr,
					TextColor3 = Color3.fromRGB(255,255,255),
					TextSize = self.library.textsize,
					TextStrokeTransparency = 0,
					TextXAlignment = "Left",
					ClipsDescendants = true,
					ZIndex = 13,
					Parent = ddoptionbutton
				}
			)
			
			self.library.labels[#self.library.labels+1] = ddoptiontitle
			table.insert(dropdown.titles,ddoptiontitle)
			if vStr == tostring(dropdown.current) then ddoptiontitle.TextColor3 = self.library.theme.accent end
			
			ddoptionbutton.MouseButton1Down:Connect(function()
				optionsholder.Visible = false
				dropdown.open = false
				indicator.Text = "+"
				if dropdown.library._syncPopupState then dropdown.library:_syncPopupState() end
				for _, x in pairs(dropdown.titles) do
					x.TextColor3 = Color3.fromRGB(255,255,255)
				end
				dropdown.current = v
				dropdown.value.Text = vStr
				ddoptiontitle.TextColor3 = self.library.theme.accent
				dropdown.callback(v)
			end)
		end
	end
	buildOptions(options)
	dropdown._rebuild = buildOptions
	
	dropdownbutton.MouseButton1Down:Connect(function()
		dropdown.library:closewindows(dropdown)
		for _, v in pairs(dropdown.titles) do
			if v.Text == tostring(dropdown.current) then
				v.TextColor3 = dropdown.library.theme.accent
			else
				v.TextColor3 = Color3.fromRGB(255,255,255)
			end
		end
		optionsholder.Visible = not dropdown.open
		dropdown.open = not dropdown.open
		if dropdown.library._syncPopupState then dropdown.library:_syncPopupState() end
		if dropdown.open then
			indicator.Text = "-"
		else
			indicator.Text = "+"
		end
	end)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = dropdown
		end
	end
	
	self.library.labels[#self.library.labels+1] = title
	self.library.labels[#self.library.labels+1] = value
	-- // metatable indexing + return
	setmetatable(dropdown, dropdowns)
	return dropdown
end

function sections:buttonbox(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	local def = props.def or props.Def or props.default or props.Default or ""
	local max = props.max or props.Max or props.maximum or props.Maximum or 4
	local options = props.options or props.Options or props.Settings or props.settings or {}
	local callback = props.callback or props.callBack or props.CallBack or props.Callback or function()end
	-- // variables
	local buttonbox = {}
	-- // main
	local buttonboxholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,35),
			ZIndex = 2,
			Parent = self.content
		}
	)
	utility.tooltip(self.library, buttonboxholder, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,20),
			Position = UDim2.new(0,0,0,15),
			Parent = buttonboxholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = outline
		}
	)
	
	local color = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(30, 30, 30),
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = outline2
		}
	)
	
	utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = color
		}
	)
	
	local indicator = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-10,1,0),
			Position = UDim2.new(0.5,0,0,0),
			Font = self.library.font,
			Text = "+",
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Right",
			ClipsDescendants = true,
			Parent = outline
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,15),
			Position = UDim2.new(0,0,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = buttonboxholder
		}
	)
	
	local buttonboxbutton = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			Parent = buttonboxholder
		}
	)
	
	local optionsholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,20),
			Position = UDim2.new(0,0,0,34),
			Visible = false,
			Parent = buttonboxholder
		}
	)
	
	local size = #options
	
	size = math.clamp(size,1,max)
	
	local optionsoutline = utility.new(
		"ScrollingFrame",
		{
			BackgroundColor3 = Color3.fromRGB(56, 56, 56),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,size,2),
			Position = UDim2.new(0,0,0,0),
			ClipsDescendants = true,
			CanvasSize = UDim2.new(0,0,0,18*#options),
			ScrollBarImageTransparency = 0.25,
			ScrollBarImageColor3 = Color3.fromRGB(0,0,0),
			ScrollBarThickness = 5,
			VerticalScrollBarInset = "ScrollBar",
			VerticalScrollBarPosition = "Right",
			ZIndex = 12,
			Parent = optionsholder
		}
	)
	
	utility.new(
		"UIListLayout",
		{
			FillDirection = "Vertical",
			Parent = optionsoutline
		}
	)
	-- // buttonbox tbl
	buttonbox = {
		["library"] = self.library,
		["optionsholder"] = optionsholder,
		["indicator"] = indicator,
		["options"] = options,
		["title"] = title,
		["open"] = false,
		["titles"] = {},
		["current"] = def,
		["callback"] = callback
	}
	
	table.insert(buttonbox.library.buttonboxs,buttonbox)
	
	for i,v in pairs(options) do
		local bboptionbutton = utility.new(
			"TextButton",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,0,0,18),
				Text = "",
				ZIndex = 6,
				Parent = optionsoutline
			}
		)
		
		local bboptiontitle = utility.new(
			"TextLabel",
			{
				AnchorPoint = Vector2.new(0.5,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,-10,1,0),
				Position = UDim2.new(0.5,0,0,0),
				Font = self.library.font,
				Text = v,
				TextColor3 = Color3.fromRGB(255,255,255),
				TextSize = self.library.textsize,
				TextStrokeTransparency = 0,
				TextXAlignment = "Left",
				ClipsDescendants = true,
				ZIndex = 6,
				Parent = bboptionbutton
			}
		)
		
		self.library.labels[#self.library.labels+1] = bboptiontitle
		
		table.insert(buttonbox.titles,bboptiontitle)
		
		bboptionbutton.MouseButton1Down:Connect(function()
			optionsholder.Visible = false
			buttonbox.open = false
			if buttonbox.library._syncPopupState then buttonbox.library:_syncPopupState() end
			indicator.Text = "+"
			buttonbox.current = v
			buttonbox.callback(v)
		end)
	end
	
	buttonboxbutton.MouseButton1Down:Connect(function()
		buttonbox.library:closewindows(buttonbox)
		optionsholder.Visible = not buttonbox.open
		buttonbox.open = not buttonbox.open
		if buttonbox.library._syncPopupState then buttonbox.library:_syncPopupState() end
		if buttonbox.open then
			indicator.Text = "-"
		else
			indicator.Text = "+"
		end
	end)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = buttonbox
		end
	end
	
	self.library.labels[#self.library.labels+1] = title
	-- // metatable indexing + return
	setmetatable(buttonbox, buttonboxs)
	return buttonbox
end

function dropdowns:set(value)
	if value ~= nil then
		local dropdown = self
		local valStr = tostring(value)
		if table.find(dropdown.options, value) or table.find(dropdown.options, valStr) then
			self.current = valStr
			self.value.Text = valStr
			self.callback(valStr)
			for _, x in pairs(dropdown.titles) do
				if x.Text == valStr then
					x.TextColor3 = dropdown.library.theme.accent
				else
					x.TextColor3 = Color3.fromRGB(255,255,255)
				end
			end
		end
	end
end

function dropdowns:setoptions(newOptions)
	if type(newOptions) ~= "table" or not self._rebuild then return end
	self._rebuild(newOptions)
	if self.current ~= nil and not table.find(self.options, self.current) and #self.options > 0 then
		self.current = tostring(self.options[1])
		self.value.Text = self.current
	end
end
dropdowns.SetValues = dropdowns.setoptions

function sections:multibox(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	local def = props.def or props.Def or props.default or props.Default or {}
	local max = props.max or props.Max or props.maximum or props.Maximum or 4
	local options = props.options or props.Options or props.Settings or props.settings or {}
	local callback = props.callback or props.callBack or props.CallBack or props.Callback or function()end
	local defstr = ""
	if #def > 1 then
		for i,v in pairs(def) do
			if i == #def then
				defstr = defstr..v
			else
				defstr = defstr..v..", "
			end
		end
	else
		for i,v in pairs(def) do
			defstr = defstr..v
		end
	end
	-- // variables
	local multibox = {}
	-- // main
	local multiboxholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,35),
			ZIndex = 2,
			Parent = self.content
		}
	)
	utility.tooltip(self.library, multiboxholder, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,20),
			Position = UDim2.new(0,0,0,15),
			Parent = multiboxholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = outline
		}
	)
	
	local color = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(30, 30, 30),
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = outline2
		}
	)
	
	utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = color
		}
	)
	
	local value = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-20,1,0),
			Position = UDim2.new(0,5,0,0),
			Font = self.library.font,
			Text = defstr,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			ClipsDescendants = true,
			Parent = outline
		}
	)
	
	local indicator = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-10,1,0),
			Position = UDim2.new(0.5,0,0,0),
			Font = self.library.font,
			Text = "+",
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Right",
			ClipsDescendants = true,
			Parent = outline
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,15),
			Position = UDim2.new(0,0,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = multiboxholder
		}
	)
	
	local dropdownbutton = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			Parent = multiboxholder
		}
	)
	
	local optionsholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,20),
			Position = UDim2.new(0,0,0,34),
			Visible = false,
			Parent = multiboxholder
		}
	)
	
	local size = #options
	
	size = math.clamp(size,1,max)
	
	local optionsoutline = utility.new(
		"ScrollingFrame",
		{
			BackgroundColor3 = Color3.fromRGB(56, 56, 56),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,size,2),
			Position = UDim2.new(0,0,0,0),
			ClipsDescendants = true,
			CanvasSize = UDim2.new(0,0,0,18*#options),
			ScrollBarImageTransparency = 0.25,
			ScrollBarImageColor3 = Color3.fromRGB(0,0,0),
			ScrollBarThickness = 5,
			VerticalScrollBarInset = "ScrollBar",
			VerticalScrollBarPosition = "Right",
			ZIndex = 12,
			Parent = optionsholder
		}
	)
	
	utility.new(
		"UIListLayout",
		{
			FillDirection = "Vertical",
			Parent = optionsoutline
		}
	)
	-- // dropdown tbl
	multibox = {
		["library"] = self.library,
		["indicator"] = indicator,
		["optionsholder"] = optionsholder,
		["options"] = options,
		["value"] = value,
		["open"] = false,
		["titles"] = {},
		["current"] = def,
		["callback"] = callback
	}
	
	table.insert(multibox.library.multiboxes,multibox)
	
	for i,v in pairs(options) do
		local ddoptionbutton = utility.new(
			"TextButton",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,0,0,18),
				Text = "",
				ZIndex = 6,
				Parent = optionsoutline
			}
		)
		
		local ddoptiontitle = utility.new(
			"TextLabel",
			{
				AnchorPoint = Vector2.new(0.5,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,-10,1,0),
				Position = UDim2.new(0.5,0,0,0),
				Font = self.library.font,
				Text = v,
				TextColor3 = Color3.fromRGB(255,255,255),
				TextSize = self.library.textsize,
				TextStrokeTransparency = 0,
				TextXAlignment = "Left",
				ClipsDescendants = true,
				ZIndex = 6,
				Parent = ddoptionbutton
			}
		)
		
		self.library.labels[#self.library.labels+1] = ddoptiontitle
		
		table.insert(multibox.titles,ddoptiontitle)
		
		for c,b in pairs(def) do if v == b then ddoptiontitle.TextColor3 = self.library.theme.accent end end
		
		ddoptionbutton.MouseButton1Down:Connect(function()
			local find = table.find(multibox.current,v)
			if find == nil then
				table.insert(multibox.current,v)
				local str = ""
				if #multibox.current > 1 then
					for i,v in pairs(multibox.current) do
						if i == #multibox.current then
							str = str..v
						else
							str = str..v..", "
						end
					end
				else
					for i,v in pairs(multibox.current) do
						str = str..v
					end
				end
				value.Text = str
				ddoptiontitle.TextColor3 = self.library.theme.accent
				table.insert(self.library.themeitems["accent"]["TextColor3"],ddoptiontitle)
				multibox.callback(multibox.current)
			else
				table.remove(multibox.current,find)
				local str = ""
				if #multibox.current > 1 then
					for i,v in pairs(multibox.current) do
						if i == #multibox.current then
							str = str..v
						else
							str = str..v..", "
						end
					end
				else
					for i,v in pairs(multibox.current) do
						str = str..v
					end
				end
				value.Text = str
				ddoptiontitle.TextColor3 = Color3.fromRGB(255,255,255)
				multibox.callback(multibox.current)
			end
		end)
	end
	
	dropdownbutton.MouseButton1Down:Connect(function()
		multibox.library:closewindows(multibox)
		for i,v in pairs(multibox.titles) do
			if v.TextColor3 ~= Color3.fromRGB(255,255,255) then
				v.TextColor3 = self.library.theme.accent
			end
		end
		optionsholder.Visible = not multibox.open
		multibox.open = not multibox.open
		if multibox.library._syncPopupState then multibox.library:_syncPopupState() end
		if multibox.open then
			indicator.Text = "-"
		else
			indicator.Text = "+"
		end
	end)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = multibox
		end
	end
	
	self.library.labels[#self.library.labels+1] = value
	self.library.labels[#self.library.labels+1] = title
	-- // metatable indexing + return
	setmetatable(multibox, multiboxs)
	return multibox
end

function buttonboxs:set(value)
	if value ~= nil then
		local dropdown = self
		if table.find(dropdown.options,value) then
			self.current = tostring(value)
			self.callback(tostring(value))
		end
	end
end

function multiboxs:set(tbl)
	if tbl then
		local multibox = self
		if typeof(tbl) == "table" then
			multibox.current = {}
			for i,v in pairs(tbl) do
				if table.find(multibox.options,v) then
					table.insert(multibox.current,v)
				end
			end
			
			for i,v in pairs(multibox.titles) do
				if v.TextColor3 == multibox.library.theme.accent then
					v.TextColor3 = Color3.fromRGB(255,255,255)
				end
				if table.find(tbl,v.Text) then
					v.TextColor3 = multibox.library.theme.accent
				end
			end
			
			local str = ""
			if #multibox.current > 1 then
				for i,v in pairs(multibox.current) do
					if i == #multibox.current then
						str = str..v
					else
						str = str..v..", "
					end
				end
			else
				for i,v in pairs(multibox.current) do
					str = str..v
				end
			end
			
			multibox.value.Text = str
		end
	end
end

function sections:textbox(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	local def = props.def or props.Def or props.default or props.Default or ""
	local placeholder = props.placeholder or props.Placeholder or props.placeHolder or props.PlaceHolder or props.placeholdertext or props.PlaceHolderText or props.PlaceHoldertext or props.placeHolderText or props.placeHoldertext or props.Placeholdertext or props.PlaceholderText or props.placeholderText or ""
	local callback = props.callback or props.callBack or props.CallBack or props.Callback or function()end
	-- // variables
	local textbox = {}
	-- // main
	local textboxholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,35),
			ZIndex = 2,
			Parent = self.content
		}
	)
	utility.tooltip(self.library, textboxholder, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,20),
			Position = UDim2.new(0,0,0,15),
			Parent = textboxholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = outline
		}
	)
	
	local color = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(30, 30, 30),
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			Parent = outline2
		}
	)
	
	local gradient = utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = color
		}
	)
	
	local button = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			Font = self.library.font,
			Parent = textboxholder
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,15),
			Position = UDim2.new(0,0,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = textboxholder
		}
	)
	
	local tbox = utility.new(
		"TextBox",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-10,0,20),
			Position = UDim2.new(0.5,0,0,15),
			PlaceholderText = placeholder,
			Text = def,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextTruncate = "AtEnd",
			Font = self.library.font,
			Parent = textboxholder
		}
	)
	table.insert(self.library.boxes, {frame = outline, target = tbox})
	-- // textbox tbl
	textbox = {
		["library"] = self.library,
		["tbox"] = tbox,
		["current"] = def,
		["callback"] = callback
	}
	
	button.MouseButton1Down:Connect(function()
		tbox:CaptureFocus()
	end)
	
	tbox.Focused:Connect(function()
		outline.BorderColor3 = self.library.theme.accent
		table.insert(self.library.themeitems["accent"]["BorderColor3"],outline)
	end)
	
	tbox.FocusLost:Connect(function(enterPressed)
		textbox.current = tbox.Text
		callback(tbox.Text)
		outline.BorderColor3 = Color3.fromRGB(12, 12, 12)
		local find = table.find(self.library.themeitems["accent"]["BorderColor3"],outline)
		if find then
			table.remove(self.library.themeitems["accent"]["BorderColor3"],find)
		end
	end)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = textbox
		end
	end
	
	self.library.labels[#self.library.labels+1] = title
	self.library.labels[#self.library.labels+1] = tbox
	-- // metatable indexing + return
	setmetatable(textbox, textboxs)
	return textbox
end

function textboxs:set(value)
	self.tbox.Text = value
	self.current = value
	self.callback(value)
end

function sections:keybind(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or props.page or props.Page or props.pagename or props.Pagename or props.PageName or props.pageName or "new ui"
	local def = props.def or props.Def or props.default or props.Default or nil
	local callback = props.callback or props.callBack or props.CallBack or props.Callback or function()end
	local changeCallback = props.changeCallback or props.ChangeCallback or function()end
	local allowed = props.allowed or props.Allowed or 1
	
	local default = ".."
	local typeis = nil
	local run
	
	if typeof(def) == "EnumItem" then
		if def == Enum.UserInputType.MouseButton1 then
			if allowed == 1 then
				default = "MB1"
				typeis = "UserInputType"
			end
		elseif def == Enum.UserInputType.MouseButton2 then
			if allowed == 1 then
				default = "MB2"
				typeis = "UserInputType"
			end
		elseif def == Enum.UserInputType.MouseButton3 then
			if allowed == 1 then
				default = "MB3"
				typeis = "UserInputType"
			end
		else
			local capd = utility.capatalize(def.Name)
			if #capd > 1 then
				default = capd
			else
				default = def.Name
			end
			typeis = "KeyCode"
		end
	end
	-- // variables
	local keybind = {}
	-- // main
	local keybindholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,17),
			Parent = self.content
		}
	)
	utility.tooltip(self.library, keybindholder, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(1,0),
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(0,40,1,0),
			Position = UDim2.new(1,0,0,0),
			Parent = keybindholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = outline
		}
	)
	
	local value = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Font = self.library.font,
			Text = default,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Center",
			Parent = outline
		}
	)
	
	outline.Size = utility.toScaledUDim2(UDim2.new(0,value.TextBounds.X+20,1,0),outline.Parent)
	
	local color = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(30, 30, 30),
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = outline2
		}
	)
	
	utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = color
		}
	)
	
	local button = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			Font = self.library.font,
			Parent = keybindholder
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = keybindholder
		}
	)
	-- // keybind tbl
	keybind = {
		["library"] = self.library,
		["name"] = name,
		["holder"] = keybindholder,
		["title"] = title,
		["down"] = false,
		["outline"] = outline,
		["value"] = value,
		["allowed"] = allowed,
		["current"] = {typeis,utility.splitenum(def)},
		["pressed"] = false,
		["callback"] = callback,
		["changeCallback"] = changeCallback,
		["cancel"] = function()
			if keybind.down then
				keybind.down = false
				if self.library._listeningKeybind == keybind then
					self.library._listeningKeybind = nil
				end
				outline.BorderColor3 = Color3.fromRGB(12, 12, 12)
				local borderList = self.library.themeitems["accent"]["BorderColor3"]
				local find = table.find(borderList, outline)
				if find then table.remove(borderList, find) end
			end
		end
	}
	table.insert(self.library._kbAll, keybind)
	self.library:_rebuildKeyMap()

	button.MouseButton1Down:Connect(function()
		if self.library.connections and uis:GetLastInputType() == Enum.UserInputType.Touch and type(keybind.onMobileTap) == "function" then
			keybind.onMobileTap()
			return
		end
		if keybind.down == false then
			outline.BorderColor3 = self.library.theme.accent
			local borderList = self.library.themeitems["accent"]["BorderColor3"]
			if not table.find(borderList, outline) then
				table.insert(borderList, outline)
			end
			task.wait()
			keybind.down = true
			self.library._listeningKeybind = keybind
		end
	end)
	
	-- right click clears the current key and waits for the next one
	button.MouseButton2Down:Connect(function()
		keybind.current = {nil,nil}
		self.library:_rebuildKeyMap()
		value.Text = ".."
		outline.Size = utility.toScaledUDim2(UDim2.new(0,value.TextBounds.X+20,1,0),outline.Parent)

		if keybind.down == false then
			outline.BorderColor3 = self.library.theme.accent
			table.insert(self.library.themeitems["accent"]["BorderColor3"],outline)
			task.wait() -- so this same right click isn't picked up as the key
			keybind.down = true
			self.library._listeningKeybind = keybind
		end
	end)
	
	local function turn(typeis,current)
		outline.Size = utility.toScaledUDim2(UDim2.new(0,value.TextBounds.X+20,1,0),outline.Parent)
		keybind.down = false
		if self.library._listeningKeybind == keybind then
			self.library._listeningKeybind = nil
		end
		keybind.current = {typeis,utility.splitenum(current)}
		self.library:_rebuildKeyMap()
		keybind.changeCallback(current)
		outline.BorderColor3 = Color3.fromRGB(12, 12, 12)
		local find = table.find(self.library.themeitems["accent"]["BorderColor3"],outline)
		if find then
			table.remove(self.library.themeitems["accent"]["BorderColor3"],find)
		end
	end

	keybind._handleBindInput = function(Input)
		if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode == Enum.KeyCode.Escape then
			keybind.down = false
			if self.library._listeningKeybind == keybind then
				self.library._listeningKeybind = nil
			end
			keybind.current = {nil,nil}
			self.library:_rebuildKeyMap()
			value.Text = ".."
			outline.Size = utility.toScaledUDim2(UDim2.new(0,value.TextBounds.X+20,1,0),outline.Parent)
			outline.BorderColor3 = Color3.fromRGB(12, 12, 12)
			local find = table.find(self.library.themeitems["accent"]["BorderColor3"],outline)
			if find then
				table.remove(self.library.themeitems["accent"]["BorderColor3"],find)
			end
			return
		end
		if Input.UserInputType == Enum.UserInputType.Keyboard then
			local capd = utility.capatalize(Input.KeyCode.Name)
			if #capd > 1 then
				value.Text = capd
			else
				value.Text = Input.KeyCode.Name
			end
			turn("KeyCode",Input.KeyCode)
		end
		if allowed == 1 then
			if Input.UserInputType == Enum.UserInputType.MouseButton1 then
				value.Text = "MB1"
				turn("UserInputType",Input.UserInputType)
			elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
				value.Text = "MB2"
				turn("UserInputType",Input.UserInputType)
			elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
				value.Text = "MB3"
				turn("UserInputType",Input.UserInputType)
			end
		end
	end
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = keybind
		end
	end
	
	self.library.labels[#self.library.labels+1] = title
	self.library.labels[#self.library.labels+1] = value
	-- // metatable indexing + return
	setmetatable(keybind, keybinds)
	return keybind
end

function keybinds:set(key)
	if key then
		if typeof(key) == "EnumItem" or typeof(key) == "table" then
			if typeof(key) == "table" then
				if key[1] and key[2] then
					key = Enum[key[1]][key[2]]
				else
					return
				end
			end
			local keybind = self
			local typeis = ""
			
			local default = ".."
			
			if key == Enum.UserInputType.MouseButton1 then
				if keybind.allowed == 1 then
					default = "MB1"
					typeis = "UserInputType"
				end
			elseif key == Enum.UserInputType.MouseButton2 then
				if keybind.allowed == 1 then
					default = "MB2"
					typeis = "UserInputType"
				end
			elseif key == Enum.UserInputType.MouseButton3 then
				if keybind.allowed == 1 then
					default = "MB3"
					typeis = "UserInputType"
				end
			else
				local capd = utility.capatalize(key.Name)
				if #capd > 1 then
					default = capd
				else
					default = key.Name
				end
				typeis = "KeyCode"
			end
			
			keybind.value.Text = default
			keybind.current = {typeis,utility.splitenum(key)}
			if keybind.library and keybind.library._rebuildKeyMap then
				keybind.library:_rebuildKeyMap()
			end
			keybind.changeCallback(key)
			keybind.outline.Size = utility.toScaledUDim2(UDim2.new(0,keybind.value.TextBounds.X+20,1,0),keybind.outline.Parent)
			
			if keybind.down then
				keybind.down = false
				if keybind.library and keybind.library._listeningKeybind == keybind then
					keybind.library._listeningKeybind = nil
				end
				keybind.outline.BorderColor3 = Color3.fromRGB(12, 12, 12)
				local find = table.find(self.library.themeitems["accent"]["BorderColor3"],keybind.outline)
				if find then
					table.remove(self.library.themeitems["accent"]["BorderColor3"],find)
				end
			end
		end
	end
end

function sections:colorpicker(props)
	props = props or {}
	-- // properties
	local name = props.name or props.Name or "new colorpicker"
	local cpname = props.cpname or props.Cpname or props.CPname or props.CPName or props.cPname or props.cpName or props.colorpickername or nil
	local def = props.def or props.Def or props.default or props.Default or Color3.fromRGB(255,255,255)
	local callback = props.callback or props.callBack or props.CallBack or props.Callback or function()end
	--
	local h,s,v = def:ToHSV()
	-- // variables
	local colorpicker = {}
	-- // main
	local colorpickerholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,15),
			ZIndex = 2,
			Parent = self.content
		}
	)
	utility.tooltip(self.library, colorpickerholder, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(1,0),
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(0,30,1,0),
			Position = UDim2.new(1,0,0,0),
			Parent = colorpickerholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = outline
		}
	)
	
	local cpcolor = utility.new(
		"Frame",
		{
			BackgroundColor3 = def,
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			Parent = outline2
		}
	)
	
	utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
			Rotation = 90,
			Parent = cpcolor
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Font = self.library.font,
			Text = name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			Parent = colorpickerholder
		}
	)
	
	local button = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			Font = self.library.font,
			Parent = colorpickerholder
		}
	)
	
	local cpholder = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,0,230),
			Position = UDim2.new(0,0,1,5),
			Visible = false,
			ZIndex = 5,
			Parent = colorpickerholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			ZIndex = 5,
			Parent = cpholder
		}
	)
	
	local color = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundColor3 = self.library.theme.accent,
			BorderSizePixel = 0,
			Size = UDim2.new(1,-2,0,1),
			Position = UDim2.new(0.5,0,0,0),
			ZIndex = 5,
			Parent = outline2
		}
	)
	
	table.insert(self.library.themeitems["accent"]["BackgroundColor3"],color)
	
	local cptitle = utility.new(
		"TextLabel",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,-10,0,20),
			Position = UDim2.new(0.5,0,0,0),
			Font = self.library.font,
			Text = cpname or name,
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Left",
			ZIndex = 5,
			Parent = outline2
		}
	)
	
	local cpholder2 = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(0.875,0,0,150),
			Position = UDim2.new(0,5,0,20),
			ZIndex = 5,
			Parent = outline2
		}
	)
	
	local outline3 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromHSV(h,1,1),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			ZIndex = 5,
			Parent = cpholder2
		}
	)
	
	local cpimage = utility.new(
		"ImageButton",
		{
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			ZIndex = 5,
			Image = "rbxassetid://7074305282",
			Parent = outline3
		}
	)
	
	local cpcursor = utility.new(
		"ImageLabel",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(0,6,0,6),
			Position = UDim2.new(s,0,1-v,0),
			ZIndex = 5,
			Image = "rbxassetid://7074391319",
			Parent = cpimage
		}
	)
	
	local huepicker = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(1,0),
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(0.05,0,0,150),
			Position = UDim2.new(1,-5,0,20),
			ZIndex = 5,
			Parent = outline2
		}
	)
	
	local outline4 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			ZIndex = 5,
			Parent = huepicker
		}
	)
	
	local huebutton = utility.new(
		"TextButton",
		{
			AnchorPoint = Vector2.new(0,0),
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Text = "",
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			Font = self.library.font,
			ZIndex = 5,
			Parent = huepicker
		}
	)
	
	utility.new(
		"UIGradient",
		{
			Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 4)), ColorSequenceKeypoint.new(0.10, Color3.fromRGB(255, 153, 0)), ColorSequenceKeypoint.new(0.20, Color3.fromRGB(209, 255, 0)), ColorSequenceKeypoint.new(0.30, Color3.fromRGB(55, 255, 0)), ColorSequenceKeypoint.new(0.40, Color3.fromRGB(0, 255, 102)), ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)), ColorSequenceKeypoint.new(0.60, Color3.fromRGB(0, 102, 255)), ColorSequenceKeypoint.new(0.70, Color3.fromRGB(51, 0, 255)), ColorSequenceKeypoint.new(0.80, Color3.fromRGB(204, 0, 255)), ColorSequenceKeypoint.new(0.90, Color3.fromRGB(255, 0, 153)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 4))},
			Rotation = 90,
			Parent = outline4
		}
	)
	
	local huecursor = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0.5),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(0,12,0,6),
			Position = UDim2.new(0.5,0,h,0),
			ZIndex = 5,
			Parent = outline4
		}
	)
	
	local huecursor_inline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromHSV(h,1,1),
			BorderColor3 = Color3.fromRGB(255, 255, 255),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			ZIndex = 5,
			Parent = huecursor
		}
	)
	
	local function textbox(parent,size,position)
		local textbox_holder = utility.new(
			"Frame",
			{
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = position,
				Size = size,
				ZIndex = 5,
				Parent = parent
			}
		)
		
		local outline5 = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Position = UDim2.new(0,0,0,0),
				Size = UDim2.new(1,0,1,0),
				ZIndex = 5,
				Parent = textbox_holder
			}
		)
		
		local outline6 = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(56, 56, 56),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Position = UDim2.new(0,0,0,0),
				Size = UDim2.new(1,0,1,0),
				ZIndex = 5,
				Parent = outline5
			}
		)
		
		local color2 = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 0,
				Size = UDim2.new(1,0,0,0),
				Position = UDim2.new(0,0,0,0),
				ZIndex = 5,
				Parent = outline6
			}
		)
		
		utility.new(
			"UIGradient",
			{
				Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
				Rotation = 90,
				Parent = color2
			}
		)
		
		local tbox = utility.new(
			"TextBox",
			{
				AnchorPoint = Vector2.new(0.5,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,0,1,0),
				Position = UDim2.new(0.5,0,0,0),
				PlaceholderColor3 = Color3.fromRGB(255,255,255),
				PlaceholderText = "",
				Text = "",
				TextColor3 = Color3.fromRGB(255,255,255),
				TextSize = self.library.textsize,
				TextStrokeTransparency = 0,
				Font = self.library.font,
				ZIndex = 5,
				Parent = textbox_holder
			}
		)
		
		local tbox_button = utility.new(
			"TextButton",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,0,1,0),
				Position = UDim2.new(0,0,0,0),
				Text = "",
				TextColor3 = Color3.fromRGB(255,255,255),
				TextSize = self.library.textsize,
				TextStrokeTransparency = 0,
				Font = self.library.font,
				ZIndex = 5,
				Parent = textbox_holder
			}
		)
		
		tbox_button.MouseButton1Down:Connect(function()
			tbox:CaptureFocus()
		end)
		
		return {textbox_holder,tbox,outline5}
	end
	
	local red = textbox(outline2,UDim2.new(0,62,0,20),UDim2.new(0,5,0,175))
	local green = textbox(outline2,UDim2.new(0,62,0,20),UDim2.new(0,5,0,175))
	green[1].AnchorPoint = Vector2.new(0.5,0)
	green[1].Position = UDim2.new(0.5,0,0,175)
	local blue = textbox(outline2,UDim2.new(0,62,0,20),UDim2.new(0,5,0,175))
	blue[1].AnchorPoint = Vector2.new(1,0)
	blue[1].Position = UDim2.new(1,-5,0,175)
	local hex = textbox(outline2,UDim2.new(1,-10,0,20),UDim2.new(0,5,0,200))
	hex[2].Size = UDim2.new(1,-12,1,0)
	hex[2].TextXAlignment = "Left"
	-- // colorpicker tbl
	colorpicker = {
		["library"] = self.library,
		["cpholder"] = cpholder,
		["cpcolor"] = cpcolor,
		["huecursor"] = huecursor,
		["outline3"] = outline3,
		["huecursor_inline"] = huecursor_inline,
		["cpcursor"] = cpcursor,
		["current"] = def,
		["open"] = false,
		["cp"] = false,
		["hue"] = false,
		["hsv"] = {h,s,v},
		["red"] = red[2],
		["green"] = green[2],
		["blue"] = blue[2],
		["hex"] = hex[2],
		["callback"] = callback
	}
	
	table.insert(self.library.colorpickers,colorpicker)
	
	local function updateboxes()
		colorpicker.red.PlaceholderText = "R: "..tostring(math.floor(colorpicker.current.R*255))
		colorpicker.green.PlaceholderText = "G: "..tostring(math.floor(colorpicker.current.G*255))
		colorpicker.blue.PlaceholderText = "B: "..tostring(math.floor(colorpicker.current.B*255))
		colorpicker.hex.PlaceholderText = "Hex: "..utility.to_hex(colorpicker.current)
	end
	
	updateboxes()
	
	local function movehue(direct)
		local posy = math.clamp(plr:GetMouse().Y-outline3.AbsolutePosition.Y,0,outline3.AbsoluteSize.Y)
		local resy = (1/outline3.AbsoluteSize.Y)*posy
		outline3.BackgroundColor3 = Color3.fromHSV(resy,1,1)
		huecursor_inline.BackgroundColor3 = Color3.fromHSV(resy,1,1)
		colorpicker.hsv[1] = resy
		colorpicker.current = Color3.fromHSV(colorpicker.hsv[1],colorpicker.hsv[2],colorpicker.hsv[3])
		cpcolor.BackgroundColor3 = colorpicker.current
		updateboxes()
		colorpicker.callback(colorpicker.current)
		if direct then
			huecursor.Position = UDim2.new(0.5,0,resy,0)
		else
			huecursor:TweenPosition(UDim2.new(0.5,0,resy,0),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,0.15,true)
		end
	end
	
	local function movecp(direct)
		local posx,posy = math.clamp(plr:GetMouse().X-outline3.AbsolutePosition.X,0,outline3.AbsoluteSize.X),math.clamp(plr:GetMouse().Y-outline3.AbsolutePosition.Y,0,outline3.AbsoluteSize.Y)
		local resx,resy = (1/outline3.AbsoluteSize.X)*posx,(1/outline3.AbsoluteSize.Y)*posy
		colorpicker.hsv[2] = resx
		colorpicker.hsv[3] = 1-resy
		colorpicker.current = Color3.fromHSV(colorpicker.hsv[1],colorpicker.hsv[2],colorpicker.hsv[3])
		cpcolor.BackgroundColor3 = colorpicker.current
		updateboxes()
		colorpicker.callback(colorpicker.current)
		if direct then
			cpcursor.Position = UDim2.new(resx,0,resy,0)
		else
			cpcursor:TweenPosition(UDim2.new(resx,0,resy,0),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,0.15,true)
		end
	end

	colorpicker._dragStep = function()
		if colorpicker.cp then
			movecp(true)
		end
		if colorpicker.hue then
			movehue(true)
		end
	end
	
	button.MouseButton1Down:Connect(function()
		self.library:closewindows(colorpicker)
		cpholder.Visible = not colorpicker.open
		colorpicker.open = not colorpicker.open
		if self.library._syncPopupState then self.library:_syncPopupState() end
	end)
	
	huebutton.MouseButton1Down:Connect(function()
		colorpicker.hue = true
		self.library._activeCp = colorpicker
		movehue(true)
	end)
	
	cpimage.MouseButton1Down:Connect(function()
		colorpicker.cp = true
		self.library._activeCp = colorpicker
		movecp(true)
	end)
	
	red[2].Focused:Connect(function()
		red[3].BorderColor3 = self.library.theme.accent
	end)
	
	red[2].FocusLost:Connect(function()
		local saved = red[2].Text
		local num = tonumber(saved)
		if num then
			saved = tostring(math.clamp(tonumber(saved),0,255))
			red[2].Text = ""
			if saved then
				if #saved >= 1 and #saved <= 3 then
					red[2].PlaceholderText = "R: "..tostring(saved)
				end
				colorpicker:set(Color3.fromRGB(tonumber(saved),colorpicker.current.G*255,colorpicker.current.B*255))
				red[3].BorderColor3 = Color3.fromRGB(12,12,12)
			else
				red[3].BorderColor3 = Color3.fromRGB(12,12,12)
			end
		else
			red[2].Text = ""
			red[3].BorderColor3 = Color3.fromRGB(12,12,12)
		end
	end)
	
	green[2].Focused:Connect(function()
		green[3].BorderColor3 = self.library.theme.accent
	end)
	
	green[2].FocusLost:Connect(function()
		local saved = green[2].Text
		local num = tonumber(saved)
		if num then
			saved = tostring(math.clamp(tonumber(saved),0,255))
			green[2].Text = ""
			if saved then
				if #saved >= 1 and #saved <= 3 then
					green[2].PlaceholderText = "G: "..tostring(saved)
				end
				colorpicker:set(Color3.fromRGB(colorpicker.current.R*255,tonumber(saved),colorpicker.current.B*255))
				green[3].BorderColor3 = Color3.fromRGB(12,12,12)
			else
				green[3].BorderColor3 = Color3.fromRGB(12,12,12)
			end
		else
			green[2].Text = ""
			green[3].BorderColor3 = Color3.fromRGB(12,12,12)
		end
	end)
	
	blue[2].Focused:Connect(function()
		blue[3].BorderColor3 = self.library.theme.accent
	end)
	
	blue[2].FocusLost:Connect(function()
		local saved = blue[2].Text
		local num = tonumber(saved)
		if num then
			saved = tostring(math.clamp(tonumber(saved),0,255))
			blue[2].Text = ""
			if saved then
				if #saved >= 1 and #saved <= 3 then
					blue[2].PlaceholderText = "B: "..tostring(saved)
				end
				colorpicker:set(Color3.fromRGB(colorpicker.current.R*255,colorpicker.current.G*255,tonumber(saved)))
				blue[3].BorderColor3 = Color3.fromRGB(12,12,12)
			else
				blue[3].BorderColor3 = Color3.fromRGB(12,12,12)
			end
		else
			blue[2].Text = ""
			blue[3].BorderColor3 = Color3.fromRGB(12,12,12)
		end
	end)
	
	hex[2].Focused:Connect(function()
		hex[3].BorderColor3 = self.library.theme.accent
	end)
	
	hex[2].FocusLost:Connect(function()
		local saved = hex[2].Text
		if #saved >= 6 and #saved <= 7 then
			local e,s = pcall(function()
				utility.from_hex(saved)
			end)
			if e == true then
				local hexcolor = utility.from_hex(saved)
				if hexcolor then
					colorpicker:set(hexcolor)
					hex[2].Text = ""
					hex[3].BorderColor3 = Color3.fromRGB(12,12,12)
				else
					hex[2].Text = ""
					hex[3].BorderColor3 = Color3.fromRGB(12,12,12)
				end
			else
				hex[2].Text = ""
				hex[3].BorderColor3 = Color3.fromRGB(12,12,12)
			end
		else
			hex[2].Text = ""
			hex[3].BorderColor3 = Color3.fromRGB(12,12,12)
		end
	end)
	
	local pointer = props.pointer or props.Pointer or props.pointername or props.Pointername or props.PointerName or props.pointerName or nil
	
	if pointer then
		if self.pointers then
			self.pointers[tostring(pointer)] = colorpicker
		end
	end
	
	self.library.labels[#self.library.labels+1] = title
	self.library.labels[#self.library.labels+1] = hex[2]
	self.library.labels[#self.library.labels+1] = red[2]
	self.library.labels[#self.library.labels+1] = green[2]
	self.library.labels[#self.library.labels+1] = blue[2]
	self.library.labels[#self.library.labels+1] = cptitle
	-- // metatable indexing + return
	setmetatable(colorpicker, colorpickers)
	return colorpicker
end

function colorpickers:set(color)
	if color then
		if typeof(color) == "table" then
			color = Color3.fromRGB(color[1]*255,color[2]*255,color[3]*255)
		end
		local colorpicker = self
		local h,s,v = color:ToHSV()
		
		local function updateboxes()
			colorpicker.red.PlaceholderText = "R: "..tostring(math.floor(colorpicker.current.R*255))
			colorpicker.green.PlaceholderText = "G: "..tostring(math.floor(colorpicker.current.G*255))
			colorpicker.blue.PlaceholderText = "B: "..tostring(math.floor(colorpicker.current.B*255))
			colorpicker.hex.PlaceholderText = "Hex: "..utility.to_hex(colorpicker.current)
		end
		
		local function movehue()
			colorpicker.outline3.BackgroundColor3 = Color3.fromHSV(h,1,1)
			colorpicker.huecursor_inline.BackgroundColor3 = Color3.fromHSV(h,1,1)
			colorpicker.hsv[1] = h
			colorpicker.current = Color3.fromHSV(colorpicker.hsv[1],colorpicker.hsv[2],colorpicker.hsv[3])
			colorpicker.cpcolor.BackgroundColor3 = colorpicker.current
			colorpicker.huecursor:TweenPosition(UDim2.new(0.5,0,h,0),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,0.15,true)
		end
		
		local function movecp()
			colorpicker.hsv[2] = s
			colorpicker.hsv[3] = v
			colorpicker.current = Color3.fromHSV(colorpicker.hsv[1],colorpicker.hsv[2],colorpicker.hsv[3])
			colorpicker.cpcolor.BackgroundColor3 = colorpicker.current
			colorpicker.cpcursor:TweenPosition(UDim2.new(s,0,1-v,0),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,0.15,true)
		end
		
		movehue()
		movecp()
		updateboxes()
		colorpicker.callback(colorpicker.current)
	end
end

function sections:configloader(props)
	props = props or {}
	-- // properties
	local folder = props.folder or props.Folder
	local callback = props.callback or props.Callback
	-- // variables
	local configloader = {}
	-- // main
	local clholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,222),
			Parent = self.content
		}
	)
	utility.tooltip(self.library, clholder, props.tooltip or props.Tooltip)
	
	local outline = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = clholder
		}
	)
	
	local outline2 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Parent = outline
		}
	)
	
	local title = utility.new(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			Size = UDim2.new(1,0,0,15),
			Position = UDim2.new(0,0,0,3),
			Font = self.library.font,
			Text = "configs",
			TextColor3 = Color3.fromRGB(255,255,255),
			TextSize = self.library.textsize,
			TextStrokeTransparency = 0,
			TextXAlignment = "Center",
			Parent = outline
		}
	)
	
	self.library.labels[#self.library.labels+1] = title
	
	local color = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundColor3 = self.library.theme.accent,
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,-6,0,1),
			Position = UDim2.new(0.5,0,0,19),
			Parent = outline
		}
	)
	
	table.insert(self.library.themeitems["accent"]["BackgroundColor3"],color)
	
	local buttonsholder = utility.new(
		"Frame",
		{
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,0,64),
			Position = UDim2.new(0,0,0,150),
			Parent = outline
		}
	)
	
	local configsholder = utility.new(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5,0),
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(12, 12, 12),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,-10,0,120),
			Position = UDim2.new(0.5,0,0,25),
			Parent = outline
		}
	)
	
	local outline3 = utility.new(
		"Frame",
		{
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BorderColor3 = Color3.fromRGB(56, 56, 56),
			BorderMode = "Inset",
			BorderSizePixel = 1,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			Parent = configsholder
		}
	)
	
	local outline4 = utility.new(
		"ScrollingFrame",
		{
			BackgroundColor3 = Color3.fromRGB(56, 56, 56),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1,0,1,0),
			Position = UDim2.new(0,0,0,0),
			ClipsDescendants = true,
			AutomaticCanvasSize = "Y",
			CanvasSize = UDim2.new(0,0,0,0),
			ScrollBarImageTransparency = 0.25,
			ScrollBarImageColor3 = Color3.fromRGB(0,0,0),
			ScrollBarThickness = 5,
			VerticalScrollBarInset = "ScrollBar",
			VerticalScrollBarPosition = "Right",
			Parent = outline3
		}
	)
	
	utility.new(
		"UIListLayout",
		{
			FillDirection = "Vertical",
			Padding = UDim.new(0,0),
			Parent = outline4
		}
	)
	
	local createdbuttons = {}
	local selected
	
	local makebutton = function(name,toggled)
		local createdbutton = utility.new(
			"TextButton",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,0,0,18),
				Position = UDim2.new(0,0,0,0),
				Text = "",
				Parent = outline4
			}
		)
		
		local grey = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0.5,0),
				BackgroundColor3 = Color3.fromRGB(125, 125, 125),
				BackgroundTransparency = 0.9,
				BorderSizePixel = 0,
				Size = UDim2.new(1,-4,1,0),
				Position = UDim2.new(0.5,0,0,0),
				Visible = false,
				Parent = createdbutton
			}
		)
		
		local createdtitle = utility.new(
			"TextLabel",
			{
				AnchorPoint = Vector2.new(0.5,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,-10,1,0),
				Position = UDim2.new(0.5,0,0,0),
				Font = self.library.font,	
				Text = name,
				TextColor3 = Color3.fromRGB(255,255,255),
				TextSize = self.library.textsize,
				TextStrokeTransparency = 0,
				TextXAlignment = "Left",
				Parent = createdbutton
			}
		)
		
		self.library.labels[#self.library.labels+1] = createdtitle
		
		local createdb = {
			["button"] = createdbutton,
			["grey"] = grey,
			["title"] = createdtitle,
			["name"] = name
		}
		
		table.insert(createdbuttons,createdb)
		
		if toggled then
			createdb.grey.Visible = true
			createdb.title.TextColor3 = self.library.theme.accent
			table.insert(self.library.themeitems["accent"]["TextColor3"],createdb.title)
			selected = createdb
		end
		
		createdbutton.MouseButton1Down:Connect(function()
			for i,v in pairs(createdbuttons) do
				if v ~= createdb then
					v.grey.Visible = false
					v.title.TextColor3 = Color3.fromRGB(255,255,255)
					local find = table.find(self.library.themeitems["accent"]["TextColor3"],v.title)
					if find then
						table.remove(self.library.themeitems["accent"]["TextColor3"],find)
					end
				end
			end
			
			createdb.grey.Visible = true
			createdb.title.TextColor3 = self.library.theme.accent
			table.insert(self.library.themeitems["accent"]["TextColor3"],createdb.title)
			selected = createdb
		end)
	end
	
	local newbutton = function(parent,name)
		local button_holder = utility.new(
			"Frame",
			{
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 5,
				Parent = parent
			}
		)
		
		local button_outline = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Position = UDim2.new(0,0,0,0),
				Size = UDim2.new(1,0,1,0),
				ZIndex = 5,
				Parent = button_holder
			}
		)
		
		local button_outline2 = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(56, 56, 56),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Position = UDim2.new(0,0,0,0),
				Size = UDim2.new(1,0,1,0),
				ZIndex = 5,
				Parent = button_outline
			}
		)
		
		local button_color = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 0,
				Size = UDim2.new(1,0,0,0),
				Position = UDim2.new(0,0,0,0),
				ZIndex = 5,
				Parent = button_outline2
			}
		)
		
		utility.new(
			"UIGradient",
			{
				Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
				Rotation = 90,
				Parent = button_color
			}
		)
		
		local button_button = utility.new(
			"TextButton",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,0,1,0),
				Position = UDim2.new(0,0,0,0),
				Text = name,
				TextColor3 = Color3.fromRGB(255,255,255),
				TextSize = self.library.textsize,
				TextStrokeTransparency = 0,
				Font = self.library.font,
				ZIndex = 5,
				Parent = button_holder
			}
		)
		
		self.library.labels[#self.library.labels+1] = button_button
		
		return {button_holder,button_outline,button_button}
	end
	
	local function textbox(parent)
		local textbox_holder = utility.new(
			"Frame",
			{
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 5,
				Parent = parent
			}
		)
		
		local outline5 = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(12, 12, 12),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Position = UDim2.new(0,0,0,0),
				Size = UDim2.new(1,0,1,0),
				ZIndex = 5,
				Parent = textbox_holder
			}
		)
		
		local outline6 = utility.new(
			"Frame",
			{
				BackgroundColor3 = Color3.fromRGB(24, 24, 24),
				BorderColor3 = Color3.fromRGB(56, 56, 56),
				BorderMode = "Inset",
				BorderSizePixel = 1,
				Position = UDim2.new(0,0,0,0),
				Size = UDim2.new(1,0,1,0),
				ZIndex = 5,
				Parent = outline5
			}
		)
		
		local color2 = utility.new(
			"Frame",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundColor3 = Color3.fromRGB(30, 30, 30),
				BorderSizePixel = 0,
				Size = UDim2.new(1,0,0,0),
				Position = UDim2.new(0,0,0,0),
				ZIndex = 5,
				Parent = outline6
			}
		)
		
		utility.new(
			"UIGradient",
			{
				Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(199, 191, 204)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))},
				Rotation = 90,
				Parent = color2
			}
		)
		
		local tbox = utility.new(
			"TextBox",
			{
				AnchorPoint = Vector2.new(0.5,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,0,1,0),
				Position = UDim2.new(0.5,0,0,0),
				PlaceholderColor3 = Color3.fromRGB(178, 178, 178),
				PlaceholderText = "",
				Text = "",
				TextColor3 = Color3.fromRGB(255,255,255),
				TextSize = self.library.textsize,
				TextStrokeTransparency = 0,
				Font = self.library.font,
				ZIndex = 5,
				Parent = textbox_holder
			}
		)
		
		local tbox_button = utility.new(
			"TextButton",
			{
				AnchorPoint = Vector2.new(0,0),
				BackgroundTransparency = 1,
				Size = UDim2.new(1,0,1,0),
				Position = UDim2.new(0,0,0,0),
				Text = "",
				TextColor3 = Color3.fromRGB(255,255,255),
				TextSize = self.library.textsize,
				TextStrokeTransparency = 0,
				Font = self.library.font,
				ZIndex = 5,
				Parent = textbox_holder
			}
		)
		
		tbox_button.MouseButton1Down:Connect(function()
			tbox:CaptureFocus()
		end)
		
		table.insert(self.library.boxes, {frame = textbox_holder, target = textbox_holder}) -- hide it while a popup is open over it
		return {textbox_holder,tbox,outline5}
	end
	
	local refresh = function()
		for i,v in pairs(createdbuttons) do
			v.button:Destroy()
		end
		createdbuttons = {}
		selected = nil
		if typeof(folder) ~= "string" or folder == "" or not listfiles then
			warn("Config loader: folder is empty or listfiles is unavailable")
			return
		end
		if makefolder and isfolder and not isfolder(folder) then
			pcall(makefolder, folder)
		end

		local success, files = pcall(listfiles, folder)
		if not success or typeof(files) ~= "table" then
			warn("Config loader: unable to list config folder")
			return
		end

		for _, path in ipairs(files) do
			local configName = path:match("([^/\\]+)%.cfg$")
			if configName then
				makebutton(configName, selected == nil)
			end
		end
	end
	
	refresh()
	
	local name = textbox(buttonsholder)
	local load = newbutton(buttonsholder,"Load")
	local delete = newbutton(buttonsholder,"Delete")
	local save = newbutton(buttonsholder,"Save")
	local create = newbutton(buttonsholder,"Create")
	
	name[1].Size = UDim2.new(1,-10,0,20)
	load[1].Size = UDim2.new(0.5,-6,0,20)
	delete[1].Size = UDim2.new(0.5,-6,0,20)
	save[1].Size = UDim2.new(0.5,-6,0,20)
	create[1].Size = UDim2.new(0.5,-6,0,20)
	
	name[1].Position = UDim2.new(0.5,0,0,0)
	name[1].AnchorPoint = Vector2.new(0.5,0)
	
	load[1].Position = UDim2.new(0,5,0,22)
	load[1].AnchorPoint = Vector2.new(0,0)
	
	delete[1].Position = UDim2.new(1,-5,0,22)
	delete[1].AnchorPoint = Vector2.new(1,0)
	
	save[1].Position = UDim2.new(0,5,0,44)
	save[1].AnchorPoint = Vector2.new(0,0)
	
	create[1].Position = UDim2.new(1,-5,0,44)
	create[1].AnchorPoint = Vector2.new(1,0)
	
	name[2].PlaceholderText = "Name"
	
	local currentname = nil
	
	name[2].Focused:Connect(function()
		name[3].BorderColor3 = self.library.theme.accent
	end)
	
	name[2].FocusLost:Connect(function()
		local saved = name[2].Text:match("^%s*(.-)%s*$")
		if #saved >= 3 and #saved <= 15 and saved:match("^[%w _-]+$") then
			currentname = saved
			name[2].Text = saved
		else
			name[2].Text = ""
			currentname = nil
		end
		name[3].BorderColor3 = Color3.fromRGB(12,12,12)
	end)
	
	load[3].MouseButton1Down:Connect(function()
		if not selected then
			warn("Config loader: select a config to load")
			return
		end
		local path = folder .. "/" .. selected.name .. ".cfg"
		local success, contents = self.library:loadconfig(path)
		if not success then
			warn("Config loader: " .. tostring(contents))
			return
		end
		load[2].BorderColor3 = self.library.theme.accent
		task.wait(0.05)
		load[2].BorderColor3 = Color3.fromRGB(12,12,12)
		if typeof(callback) == "function" then
			callback(contents)
		end
	end)
	
	delete[3].MouseButton1Down:Connect(function()
		if not selected then
			warn("Config loader: select a config to delete")
			return
		end
		local success, message = pcall(delfile, folder .. "/" .. selected.name .. ".cfg")
		if not success then
			warn("Config loader: unable to delete config: " .. tostring(message))
			return
		end
		delete[2].BorderColor3 = self.library.theme.accent
		task.wait(0.05)
		delete[2].BorderColor3 = Color3.fromRGB(12,12,12)
		task.wait()
		refresh()
	end)
	
	save[3].MouseButton1Down:Connect(function()
		if not selected then
			warn("Config loader: select a config to save")
			return
		end
		local success, message = pcall(writefile, folder .. "/" .. selected.name .. ".cfg", self.library:saveconfig())
		if not success then
			warn("Config loader: unable to save config: " .. tostring(message))
			return
		end
		save[2].BorderColor3 = self.library.theme.accent
		task.wait(0.05)
		save[2].BorderColor3 = Color3.fromRGB(12,12,12)
		task.wait()
		refresh()
	end)
	
	create[3].MouseButton1Down:Connect(function()
		local configName = name[2].Text:match("^%s*(.-)%s*$")
		if #configName < 3 or #configName > 15 or not configName:match("^[%w _-]+$") then
			currentname = nil
			warn("Config loader: enter a config name using 3-15 letters, numbers, spaces, _ or -")
			return
		end
		currentname = configName
		local success, message = pcall(writefile, folder .. "/" .. currentname .. ".cfg", self.library:saveconfig())
		if not success then
			warn("Config loader: unable to create config: " .. tostring(message))
			return
		end
		create[2].BorderColor3 = self.library.theme.accent
		task.wait(0.05)
		create[2].BorderColor3 = Color3.fromRGB(12,12,12)
		task.wait()
		refresh()
	end)
	-- // button tbl
	configloader = {
		["library"] = self.library
	}
	-- // metatable indexing + return
	setmetatable(configloader, configloaders)
	return configloader 
end

library._kwVer = 2
return library
