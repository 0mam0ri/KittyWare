-- kittyware ui - yari

-- services
local cloneref = cloneref or function(o) return o end
local function service(name) return cloneref(game:GetService(name)) end

local Players          = service("Players")
local RunService       = service("RunService")
local UserInputService = service("UserInputService")
local TweenService     = service("TweenService")
local TextService      = service("TextService")
local HttpService      = service("HttpService")
local GuiService       = service("GuiService")
local CoreGui          = service("CoreGui")
local LocalPlayer      = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.KittywareUI and env.KittywareUI.Unload then
    pcall(function() env.KittywareUI:Unload() end)
end

local Library = {
    Version       = "1.0.0",
    Folder        = "kittyware",
    Flags         = {},
    Options       = {},
    Animations    = true,
    Notifications = true,
    FreeMouse     = false,
    Scale         = 1,
    BaseScale     = 1.15,
    MenuKey       = Enum.KeyCode.RightShift,
    Unloaded      = false,
    Windows       = {},
    _conns        = {},
    _onUnload     = {},
    _onTheme      = {},
    _binds        = {},
    _deps         = {},
}
env.KittywareUI = Library

-- theme
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local Theme = {
    Accent      = rgb(142, 187, 255),
    Body        = rgb(20, 20, 20),
    Header      = rgb(23, 23, 23),
    Footer      = rgb(24, 24, 24),
    Divider     = rgb(47, 47, 47),
    Panel       = rgb(28, 28, 28),
    PanelBorder = rgb(46, 46, 46),
    PanelLine   = rgb(48, 48, 48),
    Field       = rgb(36, 36, 36),
    FieldHover  = rgb(42, 42, 42),
    FieldBorder = rgb(56, 56, 56),
    Track       = rgb(48, 48, 48),
    CheckOff    = rgb(31, 31, 31),
    CheckEdge   = rgb(62, 62, 62),
    Text        = rgb(252, 252, 252),
    Label       = rgb(240, 240, 240),
    TextOff     = rgb(168, 168, 168),
    Value       = rgb(172, 172, 172),
    Note        = rgb(162, 162, 162),
    Hint        = rgb(112, 112, 112),
    Icon        = rgb(158, 158, 158),
    IconDim     = rgb(108, 108, 108),
    NavIcon     = rgb(236, 236, 236),
    TabOff      = rgb(166, 162, 165),
    Chip        = rgb(226, 226, 226),
    Danger      = rgb(232, 112, 122),
    Health      = rgb(156, 194, 162),
}
Library.Theme = Theme

Library.Accents = {
    rgb(142, 187, 255),
    rgb(244, 145, 210),
    rgb(167, 141, 251),
    rgb(50, 212, 153),
    rgb(246, 158, 12),
    rgb(228, 228, 228),
}

local function hsv(h, s, v) return Color3.fromHSV(h, math.clamp(s, 0, 1), math.clamp(v, 0, 1)) end

local function derive()
    local h, s = Theme.Accent:ToHSV()
    Theme.CheckInk  = hsv(h, math.min(1, s * 1.6), 0.09)
    Theme.Muted     = Theme.Accent:Lerp(rgb(110, 110, 110), 0.63)
end
derive()

-- a strong table on purpose: roblox can collect the lua handle of an instance nothing in lua points at
-- while the instance is still on screen, so a weak one quietly drops the logo, glow rows and so on
local painted = {}

local function paint(inst, prop, key)
    painted[inst] = painted[inst] or {}
    painted[inst][prop] = key
    inst[prop] = type(key) == "function" and key(Theme) or Theme[key]
    return inst
end

-- anything that gets destroyed has to come out of painted, or every theme change keeps repainting it
local function forget(inst)
    painted[inst] = nil
    for _, d in ipairs(inst:GetDescendants()) do painted[d] = nil end
end

local function destroy(inst)
    forget(inst)
    inst:Destroy()
end

function Library:SetTheme(changes)
    local dirty = {}
    for k, v in pairs(changes) do
        Theme[k] = v
        dirty[k] = true
    end
    if dirty.Accent then dirty.CheckInk, dirty.Muted = true, true end
    derive()
    for inst, props in pairs(painted) do
        local alive
        for prop, key in pairs(props) do
            -- functions can read any color, so those always run
            local made = type(key) == "function"
            if made or dirty[key] then
                if alive == nil then alive = inst.Parent ~= nil end
                if not alive then
                    painted[inst] = nil
                    break
                end
                pcall(function() inst[prop] = made and key(Theme) or Theme[key] end)
            end
        end
    end
    for _, fn in ipairs(self._onTheme) do pcall(fn) end
end

function Library:SetAccent(color) self:SetTheme({ Accent = color }) end
function Library:OnTheme(fn) table.insert(self._onTheme, fn) return fn end

-- helpers
local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(Library._conns, c)
    return c
end

local function safe(fn, ...)
    if type(fn) ~= "function" then return end
    task.spawn(function(...)
        local ok, err = pcall(fn, ...)
        if not ok then warn("[kittyware] callback error: " .. tostring(err)) end
    end, ...)
end

local Motion = { Fast = 0.12, Base = 0.2, Slow = 0.3 }

local tweenInfos = {}
local function tween(inst, props, t, style, dir)
    if not Library.Animations or t == 0 then
        for k, v in pairs(props) do inst[k] = v end
        return nil
    end
    t = t or Motion.Base
    style = style or Enum.EasingStyle.Quint
    dir = dir or Enum.EasingDirection.Out
    local key = t .. "_" .. tostring(style) .. "_" .. tostring(dir)
    local info = tweenInfos[key]
    if not info then
        info = TweenInfo.new(t, style, dir)
        tweenInfos[key] = info
    end
    local tw = TweenService:Create(inst, info, props)
    tw.Completed:Connect(function() tw:Destroy() end)
    tw:Play()
    return tw
end

local function new(class, props)
    local inst = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else inst[k] = v end
    end
    if parent then inst.Parent = parent end
    return inst
end

local function frame(props)
    props.BorderSizePixel = 0
    if props.BackgroundColor3 == nil and props.BackgroundTransparency == nil then
        props.BackgroundTransparency = 1
    end
    return new("Frame", props)
end

local function fill(parent, key, props)
    props.BackgroundTransparency = props.BackgroundTransparency or 0
    props.BorderSizePixel = 0
    props.Parent = parent
    local f = new("Frame", props)
    paint(f, "BackgroundColor3", key)
    return f
end

local Fonts

local function text(props)
    local class = props.Class or "TextLabel"
    props.Class = nil
    local base = {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        FontFace = Fonts.Regular, TextSize = 11, TextColor3 = Theme.Label,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
    }
    if class == "TextButton" then base.AutoButtonColor = false end
    if class == "TextBox" then base.ClearTextOnFocus = false end
    for k, v in pairs(props) do base[k] = v end
    return new(class, base)
end

local function hit(parent, props)
    props = props or {}
    props.Class = "TextButton"
    props.Text = ""
    props.Size = props.Size or UDim2.fromScale(1, 1)
    props.Parent = parent
    return text(props)
end

local FULL = UDim.new(1, 0)

local function corner(inst, r)
    return new("UICorner", { CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 4), Parent = inst })
end

local function stroke(inst, key, thickness, transparency)
    local s = new("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Thickness = thickness or 1, Transparency = transparency or 0, Parent = inst,
    })
    paint(s, "Color", key)
    return s
end

local function pad(inst, l, t, r, b)
    return new("UIPadding", {
        PaddingLeft = UDim.new(0, l or 0), PaddingTop = UDim.new(0, t or 0),
        PaddingRight = UDim.new(0, r or l or 0), PaddingBottom = UDim.new(0, b or t or 0), Parent = inst,
    })
end

local function list(inst, horizontal, gap, halign, valign)
    return new("UIListLayout", {
        FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        Padding = UDim.new(0, gap or 0), SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
        VerticalAlignment = valign or Enum.VerticalAlignment.Top, Parent = inst,
    })
end

-- a box with a 1px inside border, the way the fields and checkboxes are drawn
local function bordered(parent, props, faceKey, edgeKey, radius)
    props.Parent = parent
    local edge = fill(parent, edgeKey, props)
    corner(edge, radius)
    local face = fill(edge, faceKey, {
        Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), ZIndex = edge.ZIndex,
    })
    corner(face, math.max(radius - 1, 0))
    return edge, face
end

local function args(flag, opts)
    if type(flag) == "table" then return flag.Flag, flag end
    return flag, opts or {}
end

local function isClick(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

-- AbsolutePosition counts from under the top bar even with IgnoreGuiInset, while GetMouseLocation
-- counts from the top of the screen, so the bar's height comes off to put both in the same space
local function pointer(input)
    if input and input.UserInputType == Enum.UserInputType.Touch then
        return Vector2.new(input.Position.X, input.Position.Y)
    end
    return UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
end

local function inside(obj, p)
    if not obj or not obj.Parent or not obj.Visible then return false end
    local a, s = obj.AbsolutePosition, obj.AbsoluteSize
    return p.X >= a.X and p.Y >= a.Y and p.X <= a.X + s.X and p.Y <= a.Y + s.Y
end

local function trackDrag(onMove, onEnd)
    local move, stop
    move = UserInputService.InputChanged:Connect(function(i)
        if isMove(i) then onMove(pointer(i)) end
    end)
    stop = UserInputService.InputEnded:Connect(function(i)
        if isClick(i) then
            move:Disconnect()
            stop:Disconnect()
            if onEnd then onEnd() end
        end
    end)
end

local function round(v, step)
    if not step or step <= 0 then return v end
    return math.floor(v / step + 0.5) * step
end

local function decimals(step)
    local s = tostring(step)
    local dot = s:find("%.")
    return dot and (#s - dot) or 0
end

local function hex(c)
    return string.format("#%02X%02X%02X",
        math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

-- "Kitty" + accent "ware" as one rich-text label; two labels side by side leave a gap whenever the
-- measured width and the drawn width disagree. returns a paint function so it follows the accent
local function brandText(title, suffix)
    return function(t)
        return title .. '<font color="' .. hex(t.Accent) .. '">' .. suffix .. "</font>"
    end
end

local function fromHex(s)
    s = tostring(s):gsub("#", "")
    if #s ~= 6 then return nil end
    local r, g, b = tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16)
    if not (r and g and b) then return nil end
    return rgb(r, g, b)
end

-- files
local canFile = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"

local function ensureFolder(path)
    if not (canFile and isfolder and makefolder) then return end
    local built = ""
    for part in path:gmatch("[^/]+") do
        built = built == "" and part or (built .. "/" .. part)
        if not isfolder(built) then pcall(makefolder, built) end
    end
end

local function readJson(path)
    if not canFile or not isfile(path) then return nil end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    return ok and data or nil
end

local function writeJson(path, data)
    if not canFile then return false end
    ensureFolder(path:match("^(.*)/[^/]+$") or "")
    return (pcall(function() writefile(path, HttpService:JSONEncode(data)) end))
end

-- fonts
local getasset = getcustomasset or getsynasset
local INTER_URL = "https://cdn.jsdelivr.net/npm/inter-font@3.19.0/ttf/Inter-%s.ttf"

-- inter is what the menu is drawn in; roblox doesn't ship it, so it's fetched in the background if missing
local function interFamily()
    if not (canFile and getasset and isfolder and makefolder) then return nil end
    local dir = Library.Folder .. "/fonts"
    ensureFolder(dir)
    local faces = {}
    local missing = {}
    for _, face in ipairs({ { "Regular", 400 }, { "Medium", 500 }, { "SemiBold", 600 } }) do
        local path = dir .. "/Inter-" .. face[1] .. ".ttf"
        if not isfile(path) then
            table.insert(missing, { face = face[1], path = path })
        else
            table.insert(faces, { name = face[1], weight = face[2], style = "normal", assetId = getasset(path) })
        end
    end
    if #missing > 0 then
        task.spawn(function()
            for _, item in ipairs(missing) do
                local ok, data = pcall(function() return game:HttpGet(INTER_URL:format(item.face)) end)
                if ok and type(data) == "string" and #data >= 50000 then
                    pcall(writefile, item.path, data)
                end
            end
        end)
        return nil
    end
    local json = dir .. "/Inter.json"
    if not isfile(json) then
        writefile(json, HttpService:JSONEncode({ name = "Inter", faces = faces }))
    end
    return getasset(json)
end

local interOk, interAsset = pcall(interFamily)
local FAMILY = interOk and interAsset or "rbxasset://fonts/families/BuilderSans.json"
Fonts = {
    Regular  = Font.new(FAMILY, Enum.FontWeight.Regular),
    Medium   = Font.new(FAMILY, Enum.FontWeight.Medium),
    Semibold = Font.new(FAMILY, Enum.FontWeight.SemiBold),
}
Library.Fonts = Fonts

local measured, measuredCount = {}, 0
local function measure(str, size, font)
    font = font or Fonts.Regular
    local key = str .. "|" .. size .. "|" .. font.Family .. "|" .. font.Weight.Name
    if measured[key] then return measured[key] end
    local ok, v = pcall(function()
        local p = Instance.new("GetTextBoundsParams")
        p.Text, p.Size, p.Font, p.Width = str, size, font, 1e4
        return TextService:GetTextBoundsAsync(p)
    end)
    if not ok then v = TextService:GetTextSize(str, size, Enum.Font.BuilderSans, Vector2.new(1e4, 1e4)) end
    if measuredCount >= 512 then
        table.clear(measured)
        measuredCount = 0
    end
    measured[key] = v
    measuredCount += 1
    return v
end

-- screen guis
local function makeGui(name, order)
    local gui = new("ScreenGui", {
        Name = name, ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = order,
    })
    if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
    local ok = pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
    if not ok or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    return gui
end

local MainGui = makeGui("kittyware", 9000)
local TopGui = makeGui("kittyware.top", 9001)
local MainScale = new("UIScale", { Scale = Library.BaseScale, Parent = MainGui })
local TopScale = new("UIScale", { Scale = Library.BaseScale, Parent = TopGui })
Library.Gui, Library.TopGui = MainGui, TopGui

-- Scale is what the user picks (1 = 100%), BaseScale makes 100% a bit bigger than the layout's pixel sizes
local function pxScale() return Library.Scale * Library.BaseScale end

local function toUnits(gui, p)
    return (p - gui.AbsolutePosition) / pxScale()
end

local function viewUnits(gui)
    return gui.AbsoluteSize / pxScale()
end

function Library:SetScale(s)
    s = math.clamp(tonumber(s) or 1, 0.4, 2)
    self.Scale = s
    MainScale.Scale, TopScale.Scale = pxScale(), pxScale()
end

-- flags
function Library:_set(flag, value)
    if not flag then return end
    self.Flags[flag] = value
    self:_refreshDeps(flag)
end

function Library:_depends(row, rule)
    if not rule then return end
    -- a button, not a frame, so a disabled row really can't be clicked
    local dim = hit(row, { BackgroundTransparency = 0.4, ZIndex = 40, Visible = false })
    paint(dim, "BackgroundColor3", "Panel")
    local dep = { dim = dim, rule = rule }
    table.insert(self._deps, dep)
    self:_applyDep(dep)
end

function Library:_applyDep(d)
    local rule, on = d.rule, true
    if type(rule) == "string" then
        on = self.Flags[rule] == true
    elseif type(rule) == "table" then
        on = self.Flags[rule[1]] == rule[2]
    elseif type(rule) == "function" then
        on = rule(self.Flags) and true or false
    end
    if d.dim.Visible == on then d.dim.Visible = not on end
end

-- with a flag, only the rows that could care about it get checked
function Library:_refreshDeps(flag)
    for _, d in ipairs(self._deps) do
        local rule = d.rule
        if flag == nil or type(rule) == "function" or rule == flag or (type(rule) == "table" and rule[1] == flag) then
            self:_applyDep(d)
        end
    end
end

Library.Util = {
    new = new, frame = frame, fill = fill, text = text, corner = corner, stroke = stroke, pad = pad,
    list = list, tween = tween, connect = connect, paint = paint, measure = measure, hex = hex,
}

-- generated by tools/assets.py from the icon paths, don't edit by hand

-- assets
local ASSET_PNG = {
    ["bell"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAD4ElEQVR42u2bTUgVURTHf1nRhxR9bUKLWmmUEEZZL0gi+iKwRbQJoo9Fq1y0s40LkSwXLtzZF4SbgtoEkhaBSdinrowEc1EZ5qIPwsKIOC08j+xx7zjznHvn+Xp/uIt35s6Z//m/O+eemXtnjojwP6OI/xzzErpuObAWKNbf34F3wGC+CrAJOALsBbYB8y39fgHPgQfAHWDAOTMRcdkOi0iXZI8u9eGMoyvH5SJyV+LDXfUZO9c5DmaB08BlYG7Mfn8DZ4DruTwLNADXHASP+rym14gNcY6AJqBumj5PgA6gVzP+J7Wv1JkhBRwCdkzj5yJwPpeS4Llp7uE7IpKK4C+l5wThXK4kweoAkt9E5NgMfB9THzZU54IAfRZygyKyMQb/G9WXCX1JC2Ab+iMiUhbjdFWmPmO/FWaaBN8DpQb7fuB+zLPAPqDLYB8B1iQxDZ6wBN/iIHjUZ4vBXqpcvE+D94ADGbafwGrgi6PKfTkwCizIsHcCB32OgEWG4AGuOgwe9X3VYD+gnLwJkLLYb3t4srwdkZMTATYbbD+Bbg8CdOu1wnByJsBag20AfxgIycmZAMsNtlGPAoyG5OQ0CWbih0cBfoTk5EyAuZbndV/4HZKT1xEw4VGAiaRHwFKDbdyjAOMhOTkTYJXB9tmjAJ9DcnImQInB9tGjAB9DcnIiQAl/FzSm4q1HAUzXKs5GhGwEqLDY33gU4E1EbrEKUGVJSkMeBRiyJMIqHwLsNthe4B8vQnKLVYBSoNpgf5SAAKZrVlte0sQmwHGLvTMBATojciSON0Ijhkw7CGwgGbxmckFlKj5EGQVRRkC9ZZppJzm0W6bp+rhHQBXw1FKTl3iuAqdihf7jCw3HtgPP4hgBS4ArlmPNCQafLombLceuKHdmujbYYVmQGBKRIscbLMK0IuViQsdMV4ZuBqzL1eRA8OlWE8DzVrYCtAU4bcih4NOtIYBvW1QBUgHO2nMw+HRrD+C903SOLQnWWOwdUQsNzziuHEPHZNsmt95gewjcAI6S27ih0+KeDPu6KAKYlrf2GJzOJnyNUgc8Iv/QHbUSfA5szZPgX9piCaoET3l+y+Py7dHJbErhV0AlcEmdzKZ99QIMa5m8RWNxvk+QwvcCBQEKAhQEKAhgxmKgEbgF1Ab0q9U+jXoOs/2LkXTryXgyazX0ac3o0+ODm4/gd1keT+tEZJm2OkufXa75zUvw9mvSlih8FUK9TP8RBIaPK1L5kgTPEm0HybiekzezQD+Te3mHQ/Qd1r79+VYHPGZy/f4CMGY4PqbHKrRvXuUAEyr5u7vzna9/vPA0WCiF/8Uf6/xFm+B6C90AAAAASUVORK5CYII=",
    ["candycane"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAFS0lEQVR42u2bXYhVVRTHf2N+0PQQM04FlqlZE06CfRBpSX68VIZFgVpThElOSFDoQ5KTZR+OmIwvZTXYh6koNlY0ZlNiY4nBEGbm+BA55hj5MJRlQmM56b+XPXC57LXPOXfuvXOutuDCZZ3/2nuvdfZZe6219y6TxPlMgzjPaXDKx1cFXA1cClwI/AscB44CR85VA9wDzASmAWMDuD+APUAr0Az8llNvktLwGyRpsaQu5U5rJdUk7TsNyj/cT8WzaWWS/ssGeBVYCzxWgHa/A+YD30YBB8oAVcBWYEoB+/gHmA20pG0ZvBjYHqH8WWCz8ex95yhXR6wEw4CPHTZVTrA18P2ekbRMUqXDHjBwd2S0VxvASdLfkm5KixNcGRjo55Kqs/CzDOweT9sNgbb3pcEAUwMDbArIfWrIzPNg5yZdHYppgK+Nga2LkLvVkDsiqSyhEWoGygALjQF1RMhVSJrvghwfPWfINQSCpaIbYKSknsBbedSQe0FSb0TQc1rSFYa85Ririm2A9RFKZM+CCyRtTxD5Wf6j1sAvKKYB7o2pROYs2JJD+HuL0f9PHmxLMQ1wMKYCHTEcWIg+Mfpv9GB/L5YBlhmDtQKhuZKOGc+OStooaVfACDd7xjDTwI4ptAHGBwZ6o8G3nNbWrLbnGbilnnGMMrBTC22AFqPj5e756zGn9mlJoz3tf+nBbvbghhjt3t+HKUQy9Iir6GTTj0C9+786Zlv1QJeHf8zDK/fwel1ilU1DCpUNlgMNAWX6qBN4I6Ktb4BVxrPJHl63h3eRoeOpQhmgAbjcw9/i8v9MWh3j7ftoIXClYbBsGmO00V2IdHiy8b31SrrKkHnHkHkz0E+74SsqEuQFVYVwgl8ZnT1t4GcY+OOShhsyllN7ycBv8mA7MzH5+gSeBG43nv1g8Jcb/CWu9u+jSwz+Dg+vEpjj4e/Kd0lsREAZgAWGktd7+F8ATYG2egz+KOOl+PTblu+S2Lsx1vNJGfjqHGL6zN/PHrmDLuvsw0wx2u/Kdzp8d8yAZn2GTLOBWRWzTyuI6nGJ1LbAOBbn2wDfJ0hYxkqaE6juDI3Z54QcE6YutwOVNwMsNTraYfAbnQf2UW2eEq0QzcpnTXBcRFa235iiPvowxzG8mkD5p/JdFf4oovJal2Bw4/oxC+sCKbQk7ZV0V773Bh8CNnr4h4FrgTMZCcuIiLaeB17Mw1I82+UHI13/nUCbER/0a2doWGAnd04Wtj7izR9Iw9Z8UoFGQ5lmD7bSxegWzSw1A0wyFDkr6RpDZo0h815KDmYkMkCbocwzBn6agf8rUMsv+i9uLvCEO7Pjo90Jk5164JfUnEiKYaXLJJ0IfMsfeGQWJdjVTf0n8FaMtfy2rK2wUwZuSqkZ4M6YwUzmLNhgYF5Lm/JxAqF9wA0xv6bJwHB3LMVXg6sGTpbSSdElhvJtwHQPf5FT0nJ8qVM+5ARDRYuJknYmiPVb0zj1o5ZBq7bfCLQn2NgIlbdTOwMeiFm0iDMLGtL89n2rwGBJh2MWLWZEKH/IOMOTagOsSFi02Jm0ApNmHzDUlZKtFcFH+w1+s/uln2IcJnjWsN7EHLLDVM+AGo99TgAv55DsHCrFO0PlMffh+3Z7phuR4wpK9NLUr57n13murVRFvH1K1QB7Dcy6jJC4BtgAVHhwbwOflZoBspOhDmB8YGOy3Hh20uUB3aV+b/CViOMvoXC35JS3rsw0AXUJ2tjk9go4V26OPg6siSm/rpSVj6oJ3idptxHstEt6sFSCnf5ujY0GJjjP/6dzlJ2cIzTQ9wb/vz0+0PQfr6mBknKBkjMAAAAASUVORK5CYII=",
    ["cat"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAFo0lEQVR42u2ba4iVRRjHf7ualJmtZbSuaZqg67porLVlhhpGFw36Il0UoguERkKiSBchCCmJLrCSBEkZRVpialhSRilb4SWvmJW0pe2uVlps4bWL/z6cEZbDzJyZ932PnoP7h/fL877zzDP/mfM8zzwzp0IS5zIqOcfRRcC5TkD3iG8vBC43bY4CvwD/lcg4ugHVQE/gBNAGKAsCLgHmAncAIyzv9wLbgGbgE+CHMzTgq4BbgXFAAzA07/0pYDOwAnjBq0mS66mX1K44NEuaLqm7R2+a5yFJ6xPY1M2l09fZF0qOQ5KeklSZ0cBnS2pLYc+iWALGKRvskzQtxcDvlLQnI1t62/pwRYHxGf1WrwTeBt6IdLgATcAqYHhGtoyPcYJDLLINwOPAcaDKfDMamADUFej8fuNEpwJ/AQOAS43XPh1VfgP2GY/+DjAxYFDfAp8ZR9wC/An0BlYbGztjaIwTXGlZQks9S3WUpOcldQT4hkJoLfD+mKSXJTV47NllaTc/5idg5crzbqcJl/2Apz3f9g3o5wrPuwVADTDLzLoL/zhyheBM8IhF1jvA+OPAM0At8FGGcb/ZxPsngI6A73tZZMdiCDhkkVVHGLwXmAy8mMHgXzMJz/aINraV9kcMAe0Ojx6LOcBzKQb/CvBwZJuLTAabj4MxUeBHB6uXOVaHD08Ce0wYagd2mJS5zSzLf4GLTWSoA643ZH9uQmEshjjkP8dEgREODzyhSCluls89DturYqLAN2Zm8jGqDHa49RZZm8t5VhYIbfloKAMCrrbIdicpiGy1yBrLgIDRFtmOJARsschqTVGkVDHEEa63JiFgo0N+YwkTMCZiMgsSsNtsUPIxroQJsE3OPmB/0qJos0U2oYQJsE3Ol2mqwustspEJs8JiY5CjdtCchgBX/n1tCRJwjUPekoaAGVFp5dmFy6ZHk1aF+ztSyo9LOA1e7bC51tXGtwKmOuSLStgJujZP97oaVHhOh7+yxNXvMixSFgubLT5ql2sf41oB1Y6kYmkZpMLLYiJXZWRG9UEZEPChQ35dDAH1jjLZjjIg4HvggEVeF0PAQItsT6ABjcAUctXbrFBjdDZGkEBItdlFgK0CfDjQC28ClgOtxui0mGJ0LTe6Q8pkv2OvFQYTYKurnxcw8zPzdM/PgID5eXbODFgJPQLH5CTguEVWReFzwHwMy4CAYQkq1H1IeS7QZpENoHxgI6g1hgBbWXww/qOt/YHOKIlXD+nrNPo5nHhLzLmAK9xNBN71ZGALO/mBU8A8x7eTyN056oyj2I/T5pk+T0/WQtOXCzdH7Ww9G4uDlk3FsoANSaOkKZJqLO/6SNriOfndYr7Jb1djdDYm3BDtT3JFZonDyIEpdmsLAo7HF6TQX+fQ+WqS3eBy3Od9STE4o29cmOuQv5ekHoCk3Q5GxyacoekBK2B6Qt2THfo2+doVUjrDoXRbihtgTZ7BNyXU2ddcyLJhWhoCkLTdoXhZit9qU4aDR9I6h43rC7UNUX6LZ8aWpHSIHeZJ6vjOl7TGY19jFgQg6VlPJ2sk9TsL9b96SRs9ds0J0RPT4UpPZ+3mXP5MDf4RSSc89iwO1RW73DYU8OCrJN1QxIHfHnBXeEWMzlgDekn6NCCUrZV0t6SKDAbdU9KDgXeXox2zryrsw5vAfQHfHQHWkrtluslUZ/8u0OYCU8EdA9xk9g3dAvp6CZgdO5CkBAA8ZjqtSHCCc8BUbU6a9j3MTrN/gYuSrurPLOCtRKNIuTyHm9/c2cJiSdVpxpCVc5oU6Buywvsp0vFMfIALY4EHgLtcRcgU+NXUBV7HfoErEbImoHOlaTJwmyEl6fW6r8md768F1hXD0GIRgOXy8khyl5gGGYdX1al6e5LcPb7DwE/kbpLuJPcPsKLiTBFA1x8nuwjoIqCLgFLE/zQSx+mgkeWVAAAAAElFTkSuQmCC",
    ["check"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABdUlEQVR42u3bMU7DQBBG4WfEAaB1xRW4DGdIlZojuIYmV6DnHJwFGtqhMRIgnF3bs/Hs+h/JRYp1/D7ZkSxtOjNjz3PFzkcAAhCAAAQgAAEIQAACEEATcwsMwAtwyFlw3VB8D7wC9+PnB+AOeDy3qGvkdfhv/Pd8ADetPwJT8bv4DUjFn1InqPkRSMU/A8dW7wCX+FoB3OJrBHCNrw3APb4mgCLxtQAUi68BoGh8dIDi8ZEBLhIfFeBi8XMADuM79jC+czcRD4CZpY7Bfs+bmfUZ6+Ye/XjuqXkq8J1ZAO//XIw3wibxawA8ETaLzwUYzlzcWoRN43MBGC/EG2Hz+DkA3ggh4ucCeCGEiV8CsBYhVPxSgKUI4eLXAMxFCBm/FiAXIWy8B0AOQth4L4AUQth4T4C5CCHivQFyEcLElwBIIYSKLwUwhRAu3syKbZA4Ap8/dmmcUhsVtppO/xdAm6QEIAABCEAAAhCAAAQgAAEIQAB7my91Xb/vLtKVxAAAAABJRU5ErkJggg==",
    ["check@2.4"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABi0lEQVR42u3awW3CQBCF4UdIFZThtJEWuKGki/QBx62BNpIucoyUDiYXS+GAvbPrWTw7fitZQggL/5+9BsveiQi2PJ6w8UEAAhCAAAQgAAEIQAACxBkHAAOA/RYBzgC+AXwC+AFwyq2wC3Q1mAAc77z/AuAr+hEwFQ8Ar9GnwFx8+HOAJv4aFUAT/z43/3sG0MZfIk4Bs/geAUzjewMwj+8JoEl8LwDN4nsAaBrvHaB5vGeAh8SXAOzHa+xDpHgAgIjklpOI/Mr/OCvWqV2S5Meb5XfmPjBMbESKEK8B+JjZmNR7vIgsOgkex/na15wvPAcMij2Tetzz2imAcQNaIKwerwVogeAivgTAEsFNfCmABYKr+BqAJQju4msBahBcxosInit/PS83t6Lm/ifce/3Y33mDa4GlR4LLPb90ClghrBpvBVCLsHq8JUApgot4awAtgpv4FgA5BFfxrQCmENzFi0jTJ0SGm4cTrrm7tGuNSI/I8CkxAhCAAAQgAAEIQAACEIAABCCAcvwBUcLdmiU98DMAAAAASUVORK5CYII=",
    ["check@3.5"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABoElEQVR42u3aL1LDQBSA8a8MBs0ZcNyAC6BSyykQXa6B6Smoy6AQWG6A4wxocFtTgSDZ/8l727czVZkk/X5Nk0myG+895zwuOPNhAAZgAAZgAAZgAAZwtuOys54BuAeugS/gBficXcN738vn4P8fu7n1Np3cDI3Admb5Fnjt9RwQigd4nFqg/QiIiQf4Ba56OwJi47u8DKbGf/QEkPPL73sByIl/mroCaAPIjX/u4RzQJF4LQLN4DQBN46UDNI+XDLBIvFSAxeJjnwfcAg/ADfANvM1dVzXFxzwP2E3cYx8a3M+PPn240v3OLRwCOx+1x4cA3iO+xKg5PgTwE/llRq3xtQByEVaPr/EXyEUQEV96EsxFEBMfAuC045oIouJjAGoiiIuPBaiBIDI+BaAEQWx8KkAugtj4HIDWCG7pd4q5K7oe4ksAaiO4td4ql27AaY6vAVCK4NaeV1BrQ05jfE2AVAQnZWZJ7Q06TfEtAEIITtrcolYzRIbTtJS7P+/n9w2fJmePXiZJ2URJAzAAAzAAAzAAAzAAAzAAAzCAlHEEMiVUjXrExW8AAAAASUVORK5CYII=",
    ["chevron-down"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABNUlEQVR42u3awa3CMBCE4eGJwlLFvhPVcYIq6Gy55IAEUWATjy3lXykSQhB7PrDjGE6ZqSPXnw5eAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHCwOm947yTpMj++SnqY+75P+5lZOaZ8ryieq3LEh/anyrmqQ+Dy4bmbpDB88jG39U2f7HNAa4Sl8PXacQi0Hg6x0mZpCLTsUBjDl9satmOuNjR4B5sDj/wVtQwxDTpObfOLe6aOwSZXqcPlKkYJ3wqgGiQ6rC3kXq8vBeoSPjM33Q2u1f1leby0bNbKayTp/+Vcu9fJ8B+hLev3puFdGyL3Ochw4Z07Qr8iWMK7t8S+RbCF77EnuIZgDd9rU3QJwR7edRUYdVO1OwC/CwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPZ6Aj1HAOgYWhAJAAAAAElFTkSuQmCC",
    ["chevron-down@2.3"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABS0lEQVR42u3ZQW6DMBSE4UlW7rmy7TnhAl2Wc5Xd68aVoqStsLHHlvI/yatI2PMBBl4uEaFXrqtevAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgrFIeo+r0/NcTEy+SvvJYzBDt5o+ImrHEc31GRKo8XslIea7HWmqOd6loi6es/lttkt4l7R3P/Iek2x+/v5XO3XoTvOUFpgHhbXvALmk1IxwJv1ZdeY3vwx57Qte5pl2Ya46Zz47lKtOkl6jtFuv9bK5ZsHN/keMFpWTh1vCtAc4GsIfvAVAbZEj4XgClgYaFr/0WaPn2tt29PWrE90VPgBbv770/rrp3hPYcYJsxvKslVoNgCe/sCZYg2MK7m6JHEKzhR3SF/0Owhx/VFv9BWB+aGfbwjsfgkcekRgSfBYB/hgAAAAAAAAAAAAAAAAAAAAAAAAAAAADAW9/wyWH5eh+3MgAAAABJRU5ErkJggg==",
    ["crosshair"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAD/UlEQVR42u1bMUhcQRB9P0TEQkWQcFjI9dqIyKUQNBqr6wJJiqBFqgQUQrAXr1LwJJ2VzUkKTWsqE2LAIqJoY9BSrwghBsSkEE0xKZyD45zZ/+92/z+/9xe2+bs7O/t2dv7M7KxHRGjkcg8NXu7XYc40gC4AHQBa+NsFgDMAPwAc3yUAUgDGAAwCGADQC6DJZ8w/AAcAdgBsAdgA8DMsBr0QdEAzgAkAzwGMOqL5GcAqgAKAy9sKQArAGwCvAbSFtGF/ACwBeOdMKojIRZ0hoiuKrlzxnNa82xLIEtEh1a8cMg91AWCuCkZPiKhARFNENEJEa0KfNW6b4r4nVdCfixKAdiJaD8DUKRHliSgj0NAAqOyXYRqnAeZbZ95CBSBNRHsBdnuKiDwDnaAAlKrHNP2kYo95DAWAdIDznvNZeK0AlAORC6AX0q4BaPfZ+V1F1F0DUH40dn0kIdBxCOoLvAfQp7StsJW3HaEFu81zrijtfcyzE2doDkBWaVtkq68eLiXx3ItKe5Z5tzKEsgYxy1v8Qm2PQGXNG/jM2ugATekVLA2oZYHmsiXNgkEp1gTAjEHheZbMDgt0hy1pegbFqJrNmjOUAlBUXNeHjhTeMIDxMkW66YBmBsA3xcXuFh2oKs3cnCPnKcyaq8ZcliSgGcAvwaUtcjTntgcRPY4qdQuu9IPKeIL0G5xQ/PmFGCy+9HtcEL638dp8AyKfhEjOb0YvLiFkj6W4U4gsPTZJQEoJYxVitPiSFBSE76O8RhWAMYXgWgwj3hrPYyYABoUBxYjtfJf+QlH4PmgCYEAY8DXG9x4S7wMmAHqFATsxBkDivVcDIK1Yft9jDIDEexOv9cbNUJdC5BVXrfx1aMrWYkq31jC2q3QFVw5Ah9L5aQCCLwE8ihCEYQBfLMZ3SEegxZKp8Qh333auluR6XADgwpLWSoR82851ISnBM6XzBx9i9VCCm6xzgihBSYedSfGAtOJHj8QgBqDVEWVNaSksfsyRk8rSE+Mj3qNEh441JXjgZzrGrEi8H5hMYcl0HIoxAEN+5nElAFvCgG5cBxvjVjJCWOzGGisB2FCIPYshABrPG0lIzCcouip86wQwGaPdnxQWL64tCYsLBC5xnYomKcPZGOz+rKL8lqQcw+RqrNEvRxv+etwvHjBtCEjkLUS1NeC3oCVvCJJM26TIfAQwr7S9tQTBVckzL1KZ5zXANlfYlBhZqEEnuEiR8QxiX0qcdJYl9gLAvuE47ETsL2R4Tk3s95lnZ09mzgE8AXCktPfz7yfHhkiYRk6O5+pX+hwxr+cIIV2+oVNlk2TpJF0+eTBx957MNPyjKZcANPyzueThJGL4dLYeACB5PX6Lyn9tq4Vqlik24gAAAABJRU5ErkJggg==",
    ["download"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACDUlEQVR42u2bv07DMBCHv1aMsDF1KmuZyxxGmNuUhUfgDXgbFhoxVqx0hhmExFBmxNi1CosHBHZyJXbs0DupauXIvvt98Z+cnfbKsmSXrc+OmwJQADtuexF9Z8Cl+X0DLGME0Yu0CmTAw4+y0xgQYg2BS2HZvwVwICzTSVABKAAFoAAUgAJQAApAASgABaAAFIACSBPAAFgAG+AVmASMd2J8bIzPQeMWy7Js+lmUvy2vqVNY6hQ1dXJLnUXT+H30gDNL2RzIPd753LQp8d36EHhzlPuC4BJf5btVANcV15pCqBJf57s1AHfALACEOvEz4zuJZbDwDEEivkjtOcAXhNbEg/+jseKbWBeEZMSHehKU9IS/XPMuHsKeDeaCOy61IOJD5wJ1PSG6+DaSoaYQgoqvmwQz/JzfF8IJ0Ld4WfyOJCGzJB5Zw8TDlsy4LG/oSxx/v8Xze+lw8NHtxfH3Wz6/r4Pga8yL44+xI+SCEHzCS+klqQL4SOElqZhviS1jidZNUQWgABSAAlAACqASwNpSNuyQrqFQkxPAi6VsDFx1QPyViVWiybklNgKeHQ6egPeE7/zYce3YBqFqT/DW05ZWCjYHLrbdFD0CHoHDjov/BE6A1barwAqYmga6LH7qEi9ZBpeG3ryj3f6kLuPc5lxgBJyb7/1ERa/NRHfvmvVT+dOUPgkqAAWgAJKwL88EE7tnCLFiAAAAAElFTkSuQmCC",
    ["eye"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAC8klEQVR42u2bsWvTQRTHP1UnpZ0cmsEMoVhEAkUQ4pKhQbtJkIAuWnDNpoWM/Q/s1KngYIZoUbCdJBnqphCQQglSIR3SwQ6uOvpcTgghd7+7X36/pPp7D275ce9777539+7du/vNiQhZlgtkXJQAJUAJUAKUACVACciuXJpBm3ngGnAFuGy+/QJ+AqfA4H8i4DpwF7gN3AJuesy630AP+AJ0gQ7wLS0D51I4CywDj4CHwI2EML8Cb4DXwPF5JeAeUAfupzyr9oFtoJ0ImohMWsoi0pHpS8e0PZH9kygviMiOzF52jC2x+hF3CdSAF8ab+0gP+GQc27Hx9D+M98fsBlfNDrFsHOYd4zR95BR4BrydxhLY9ByZrog8F5GlCWbZksHoera5mfYSaHoY8U5EVhPwLaNl1WBHSTMNAi6KyF5Ewx9FpJJCx0dLxbTlkj1jc2IERHV+YwodHy0bHiQk4gRfAY8dAcpT4HOA28mZmGEFWDTfzoBDs7d/D8AqAS8dAVcTeDKJE3Q5vA8iMh8wYisi0vJYwy1T1xd33tgSyzG6gGsO0N3A6dqIsb83AtvYdWDVQglYEJGBY+RDDNuaIMjZCmzLNhMGtmDJBmSL8HqB076RQKTXCFwOPUfE6EVA2WFMKXDNu6QvIu9N6UfUDfEJJQdO2YeAdkJbXcvR8eqY+lUHEa2Etsh2FAFrFsWDQANyjs7nHXp5Bwm5QBsOLDhrLgJsAU9ohLduwal66FYtuusxIsbIAGlYoeCI7UnA8/cD9PsJ7Ag4zg6Fv3WG83NFS6y0HeO4vDjm21GA/pEnZpTYbC9qWnwMAbYRqsfAPXOx7iFFT8woqUfNsGECTkzCcVQeAJXAhg/HfCsAVQ/dqqnrg+mSirF9XFL1xHYYyvw2mPlASENhPQzpcVgTIplKiWlSNOtpcb0Y0auxjF+O6vV41h9IZP6JTOYfSekzuZT/GcrkQ8l/6qnsLAjQ1+JKgBKgBCgBSoASoAQoAedB/gBSzyKhzmldxwAAAABJRU5ErkJggg==",
    ["flame"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEjklEQVR42u2bfYhVVRDAf7vWhoviVz3BLGuDqBQhwS36gN1CCTKDdonAPiFYU6KS3MI+WIIgwZCkcBV8LVgEYRT5R5lQ2laWRv/0XI3qtSqStashwhbFNv3xTvF4nbnf59533+7AZffNmXPOnLlzZs6ZmdskIkxkaGaCw6QAJgUwweG8DOfuAO4z/+8E9mXBRFNGXuAhoFiD68xCCFlsgTWWxVOlDQ0tgIeB15S26xt9C6wAdvvQtAE/NaIGLAAGAtDd0ahbYAswJwDd3Y0ogAeAlQFpb0zbFqQhgKc9vIENHklVBUTE5dMtdnjTtH+ktF/rmK//Htca0K3gnzd/+5X2ZxtFA0Ytb7dYQ/OlogX35F0DLlUsf+1ZYKPS/2XgwjwbwbkK/tua3+8C71no5gFb8yyAKQr+Twtug4cNeSGvAjij4C+34I4A6xT654C1eRTA98C4BX+rQr8ZeFtpexXoyaMX2G+x7mUP+ukiUhIdevN2Dnhf2QKaSp8DVgG/Ke0bPa7TdakBF4nIuOVNnhCRZo9+t4jIXx6asFtEWvKgASPAKxb8fGC9R7+PgduB3z1iCx8CU+tdAxCRuSLyh+UtHg/Q9wZDp8GeetcAgF+Alyz4S4A7ffp+AdwE7FfalwOv17sGICIzlT29NcQYb3lowhNReYuzqA4R2WGejogLOBRyzjc8hLA4TQEsszDgJ4THLX1OR5j7Aw/PkJoN2BIhrn/KgpsZYe4HgZOKZ1iRxlH4GeAqC77g0+8CC248olF9TGl71LURbBKREUUFz/gcboohj8V+zy6Fj0Uut8C9HkGKWYq7A7iNSj6wFg7EcGCbFfxdLjVgl/hD0QQ1m0Vknog86UHbHdO9HrCM+VmYMcKmxkYDJjiCwNfA0phjbABetNiV8wFJ2gi2Jbh4gKcSGONzJRJ1tQsvcJmCj5LM7DEXnrhwVMHPdyGAWQq+E9gTcIxTJs63PSEtGlXw01wI4G8F/7Ox8vcDnyo0wya4eSXwTgqBV3FRIzSm4GeYe/9O8xSARcBsc5//AfjO0U1zRkheYwngJHruf6Tq968J7W8C1h2E4TXWFjim4JeQHSwJyWssAZwDhhQjmBXY5h4yvDq5DA1acCuBlgwW36IUXgy6vA3uteBalXM+KdQatgbkkSSrxE4bC18Nh43lTxNKwEL+n46b4zoeMGDBLQR6U1x8r2XxBKxEi60BbcCPStt1wEHHi28HvlLargDKrjWgTKV4wQbFAJGhOFBQymwxPJVJKSw+TUSGlTv+oIgUHITWC2ZsGwwbnlINi3d5BDpKItKe4OLbfbLGXVnkBRCRPp/oUBLp7F6fOfrijJ/E2+n3YbAkIj0hs7ktpk/JZ+z+uPwnVS3eH6CCY4xKvcAnwDfmvH626la3wJztO80Jr9VnvG3AauooO9wn6UFfUnwnbam7PLxDEjAcx+ClIYB/XeQmB4vfFNXVpWEDtBPjWiq5vNlEL7UboFIXVCbHn8x0AcuAm4FrfGiHzJV2b8Lxw7r5bG66sfgXV1n6MRPGOhYmmJHn7waZ/HS2TuAfGx1yNgWpD+0AAAAASUVORK5CYII=",
    ["folder"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACP0lEQVR42u3aO2hUQRTG8V+MKAHFSlELIRaSQrAxopWKIEoqkQRB0EYQ0cJaBS3UytbC0kLEBwTEwkpBIlFTKRZWGgTfZSBpEscit5BwZ7OY3Ozd3fPBFLszO4//zpxzZjg9KSXdrFW6XAEgAHS5Vi9Svx7HsAcb0dNkv3P4ilcYrTWBlFKuXE0pTael60tK6UyDcVpaekrc4Co8wdAys76NC+1gA+5XsHg4j+t1A7BwB5zC3YrHPITndQXwFoMl7b5hHH+a7HctjmBNSd177KqjEezPGLHHKaXe/zAw21JK7zJ93qqLEfz3w9HMZAeWMMCBBt7hRN28wDAelh2TJW6yG7iUqXuJn1VsbPwujvQoppo5AsOZf2o5SL9JrdN0EdOUzm2lQuGLLTRzfbiGp2Vuf6UAjGOkxfZ+qIhxWnYZeoTdeNZCCCNFrFMaB1RlBMs0iMPYUWzRKiLcfdhaUjdRXO6aug1WpYmiVKlePMDxEvj9+Nzp7wFzuJKpG+iWB5GPme/XxYtQAAgAASAABIAAEAACQAAIAAEgAASAABAAAkAACAABIAAEgAAQAAJANwOYzbTZ0Mbry819tgzAZKbxuTYGkJv7ZC5P8Ds2l/zgDl5oPk+wDjv7IM6W1P3AlhyARhldnaKbuJwD0IcP2N6hi/+EnZjJeYEZnNYor659NVWsbWYxNziG/eYzuzpF48WaxiySLL1QJ80nT+3FpooSplSUKfoLr81np93TZLZ4RIIBIAAEgAAQAAJA9+gv8KSw34l/TlAAAAAASUVORK5CYII=",
    ["folder-open"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADW0lEQVR42u2aS0hVQRiAP7XoYRFkL4tAXYgR1cIebrK7SZI2FdnGHtTCbJO2MCSoVhYZQrSxdkXQQ4qiTUiL1EJJjEDCRVBKVoL0gCJbVE6LMwuR+b3Hex537j3nh1ncmXPn8c3MP///z+QopYiy5BJxiQHEACIuc5KULwb2AluB5UCOy3r/AaNAL/DIagJKKSmdV0pNKO8yrJQ6OkM7aU05hmMwF3gM7PaZ9RXgVCbogDsBDB6gEThnG4DpK+AwcDPgNiuB57YC6Ae2GL77DPQBky7rnadXUZ6hbEBoI+1KsFhQYveVUnkpKJgSpdSQUOdFW5Tg1B/VQmfLPDRQNcPpsN+2U6AG6DBtE4+LrBVoEsq6gXGP9f8BRoAeoNPLFqgRZsoP0q9VODKolNozm76FZQo3hNTOBuAhcMY2X6AHqA1Rt7cAdbY5Q7eBbcDTkNprA5Z5dYb8ln6gSoPYCZQC8z3WuQioFvLrgAs2KMGg02al1HdD3/tsUYJBywBwyZC/PkoBkXdCPCOOCMUA0gBgH3AP+Kg9SBVC6hD6cjBMACXaHn8AHADW+OBLeJVb2pUvDxrAOqBLn/O2SYV2vLYHCeAGsNbi7Z6vo135QQBoxAmd2y7FwFkpJJZqPCAP5w6gUNh/T4C/aVDuCaDeUDYOrPTTFG4W/tdmgYl8WuhbuV+mcL4Q7ZlI6oSEI+1CfpFfOqAJWGrIvwx8tVgXKD8AFAiz/00DsEEqhfwPfgBoAhYKs//LEgAJQ94P7T16ArBamP0xi2YfYAfmSLRnO+Ck8N9WnKtxG6QA8w1Ulx8Aig15wzg3wDbPvm8r4Jmw97EcwBfgFT4ERa/ps7R+yu92ywAkki1/r1HhZp1slEJgY7Lln80RoYSQ3xUVAKb9/wl4E2UA3VEJihYBZW6Wf7YCcHX+ZzMAkwJ8D7yN8groxkVYXApbLcmgwZcKZrorACPCNycyCMBxt+c/wjvBMWCV4bvr2v6ftHTgc4FdwCFD2SCwyS2AFmbxviZDpAG46hbAAm0tlWTJ4F/i3Arh9m7wN3AE+JkFgx8FjpHC7fALfZT0ZfDgO7U9MMQsH0tPl1qcG6MKYIUFN72STOI86O4F7uK8FSSV1+LEDyRiADGAGEAMIAYQA4iM/AdUfZG3pewWPAAAAABJRU5ErkJggg==",
    ["gift"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAC1klEQVR42u2bsWsUQRTGf2dEclUQUylBsJWkEOXUJqQJWAWCZ6VlIGDnFVraef4RgcBZ3QmBNCF1BDUe6YRUgSARAxGbE1Kon0WGcMbdy+zN7mYv9z6Y4pZ937z3y87MZna3JIlh1gWGXBdT8hkBbgPX3O8D4DPwPSX/K8BNYNz93gPawO9gZ0khrSKpIelQ0dqU9EzSaB/eoy52M8b70PVdCakhpPi6/PVN0kIC7wUX46t63gAa6k9LHt5LfXo38gJQV5hWenivBHrXswZQUTpajvBeTsm7kiWAuEu/LWlOUlnSJUlTkl5K6vRItNblW+txXsd5TTnvsuurncZQSFL8SMxs33ZJRcVMSFrvUdyka3Fadx5R3uUYCIcu19QBxF3+cx6xaz3mg7hxv+bhOxc6DJIAmI/prOwROy5pN8E43nUxp/mWY+LnfevK61b4AKglOL/mYgr1v8BezPFZz/i3wKrHeavuXB/NJsw16Fa4n0nwZJv2uPynPb1ynwR9l8HTPDZ6FL/hWXhmy+BDSds6v9p2NR7XXOraELkKfBmCPYI/wATw9eQkeH9INkguuFr/WwVKQ7QRVLItsQRbYo8y6LfqWrdarqWtZiiAVkYA8urLdoUNgAEwAAbAAAQsg80c82kWEUA1p1yqNgTOGMDPIar7uNbSiRckPnH0mPs8qw3ciQNwGXgO3DhlbLYyGPOtjOaRbt8d4DXwgwSbolGqBr5X0IzwbAZ6VmNyLcRzAbsRMgAGwAAYAANgAAyAATAABsAAGAADYAAMwMADKOLbJKWsAOxHHJspIIAZz9wTA/gYcWwReAGMFaDwMZfLomfu/142Ht8NPgYaAzrEnwBvQgEAvAfuDljxH4B7aU2CT4HOABXfcTmntgpsAQ84erBQdO24XLfSXgbfAZPAK5/Z9Qy073KbdLn6rZ0BH0/fAq6T3ue3/eoXsOv7F08TgN0Knwf9BWzsZ/HEAwDKAAAAAElFTkSuQmCC",
    ["globe"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEcUlEQVR42u1bTWhTQRD+nlhKQYwBkVCwBK+2UAsloAWhWjx4UfDn5lkhLT16kaIieLDorTeFnKo5FXoy8SDUgyhRMKU3qSmVgIcaKRbrYTx0A+F1ZnfeTxI1b+Bdlv1mZr+d3bezPx4RoZflAHpcDnbBZhbAIIA0gAFTtgNgC8BXAOv/EwEZAFMAJgCMAxgG0OfA/AZQBfAOwAqAEoB6uxz02jAH9AO4AeA6gHMx6XwF4DmAAoBffysBGQCzAG4BONymDvsBYAHAk9iigoji+OaIaJc6J7vGZmTfoyq4SERr1D1ZMz50hYCHARz9QkT1APXrBqOVh50kIEVEywqnvhHRPBHliOipUKdqPk6eGuy80eWSZeNbWwnIElFF0dvTROQZzGVL3dPmk+Sy0eEZna6oqBgf20JAVjHe77U0vPl9EupOt9SZFup88unyjA3XvJCNm4CUo+ffm3D14/JC/ZdM3ZdC3TxTN2ds2iIhFScBtjFfYHodRHSQiDYFzChTf1Sou2l0gYmGgmNOiIUA22w/b8HNCJjHFsxjATNjwcxH+Tto/vNhGg8iWmUwP4nomAVzzNTxy6rDlo2Ei1EIWLOEvQ13RcA9UETcAwF7xYErWCbFUATMWSY8z+FMUcAOKQgYErBFB86zTIxzQQnIWNb2OYcjaQH3LMAv95mgI+3A5Sy5Q4bDSDtCs0Lefh/AW0d+dVUoXwyQoy0G1N2Ut8ZHv/SZNqmywX4iaggrPE/Re1z410IsuWshhkFzKHArxoZpmzMCbgj5/CMAms0DbhNkKUSmvqTUva9Pja9+OWza5oyAspDYaHr/jDAGL4WIgEuCrjPKKOASqLIrAjICywVl748J5eUQEVAOaMMfBQUhgjK2bfEpQeELpdOnmLIKgO0QBGwbrMZGEJ+nbARMMICaYuZvyihT9jHCjt1HpQ3pj1BjyidsBIwzgNcBHD7RAQJOBMBzvo/bCBhmAO+Uxo4ASAkRFFY4bMrY0gjn+7BEQFZY/KwqjR0XyjciELAR0JbG9z7T1n0nQ4OCkpvmCyu323A+cCcifrB5BNdKQDrk8hMhl8bd1JnmhsBADx0KDyTH4wwBOz3U7h1uEtwSKhcjjs1iG8Z7VJ+2uGQoKyQfk8rkZUTAj0U4fhsTdI4o8ZMCPsslQ+vmcoJfTnbon92OtcVJ4QLGujQJVl1LR4t8B9BgyociEMBhG8aWRjjfq7alMLd0PBvA4c8RkhdtcvU5AP6sa3nsJ2BF6IVcB7K3uLPLnBBBKzYCSoKya0qjH4QNjEMhGn9I2Pz4oMRLPpdsBNSxdyEJzD6hpzBaEcrPhyDgfEAbreKx+397bau7Lko+Z8qOAsgrDL8R1hNhboudE/7fbxTYvPHZ3bZkW3y//MLeVTRuMryrYL8k/M8vBOj9C8IaoKTA3hUmvwX2jmGvH40lh6PJ8XhyQSK5IpNckkquySUXJZOrssll6eS6fPJgojefzPT8o6k4CUCvP5tLHk7iH3w62w0Cktfjf5P8AfGBQN2Z17+XAAAAAElFTkSuQmCC",
    ["keyboard"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADFUlEQVR42u2az0sVURTHP4YELSJcJPWg0qBdBEJIRaFBCOoq8EUR5rJff0BSbgtJahGUFURQuOgH5EJ0UWCE/QCDftAiEsQ2Jq36sRBC32kx98Uw3DM9dfS9Gc+BWbzzvu/dez8z98y5954qEWE12xpWuRkAA2AADIABMAC6HQcGgRmgAEhKroLr86Abg2pVSiLUAFwH9mbkRr8GzgLvSgGwHxgG1mfsaf8NtAFjcQDWAZ+A7Rmd8pPATmBWiwE9GR48bmw9cU/AN2CT54e3gFEXXNIS3A8CJz3fzQCb/30SkeLVIH7rDmnSdnUrY2ooasJToE6h2Z/iR17re50vBlQr4p8pBqD1vdoywYQAtAHtJehyQAewpwRto9NuSbB93UIBI68EDF9wqRGR8ZDmvYjUKtoOEZkPaftjgta1SNvHEmjfZ/ni94sF0OvRXVW0nz3aAx5do0c3mUD7sQAWOwXqS/QB7PD4tpboqwfWLrH9ZYkBoyX6AEY8vpce3ytPovUU+LPE9pclBhQfwx8i8ktE+mJ0OREZcnHgi4gcjdF2uClTEJEREdmWQPuxUyCcCueBh74lc8rfdL71/hHgkeUBBsAAGICkAdQAvcADtwcXZ83AHeAucOg/2lPuPy8DG5MNkYt/Dfqu8chvryi6Zk87LSVmfR8W2KdlyQS1hcnuiO+Mou30+E7E3P2w7QIOWwyoQADDwNuI74aive/x3VO0NyOfPwJPkup0dcJAW4BzbmHyguBwxWfP3aZlp7sJA8AzRdsNTDn9V6AvyQ5bKmwxwAAYAAOwRMsBQ8D8Cp7/z7s2c5UA4DbB1vSaFb5x7a7tsgNoLeMT3FoJACbKCGCiEgD0UJ5j80L0rL9cqfBjgmOsfSuYNQrBNvp0pawFph0IywPSDGBO0WxI8fi0vs/5AEwp4tMpBqD1fcqKpBQAF4HzGZ/2l4ALViipvAVmgS6CslIyWCrbFR689hocA5oICozJULF0U7ROOK5anFC5fJ6guKk2RfuDAnwH3hDs/Q2wwHJ52xAxAAbAABgAA2AAsm9/AWBkAbQP7QoHAAAAAElFTkSuQmCC",
    ["layers"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAFh0lEQVR42u2bf2iWVRTHvyun/SGtRZDbtPJX0h/pJrHKKCpngf2yMqYzUGmZi2wWVFRUkP0YFWlWWiYoWVRQzopQDANLDZSUhNJlFM7KIjcXRGoln/7wDl4enud973l+vO877MCF8e557j33PPd+7/mec24FoJNZTtFJLoNKOPZESee6v/dL2nkyGGCEpLslzZV0duB/v0laJWmZpANF0wgoRpsIrMRf3nDvZK5b1gNcC6wjvqxzfQw4A9wObCU92QrMykLXihSPwSGS2tweH5vRjt3nMGK5pGPlggHDgaeBw4Yv+i2wAKhybYH7zVcOuzHrSrkFGoAVxqW8GZiRp88Z7hmLrADqi2mAKUCnUckPgMmGMSa7dyzS6XTLzAAtwBajUq8B4xOssvGuD4t84XRNxQCVQDvQZVDgELAIqEkRrWtcnz0GPfY63SvjGKAGeAroNQ54LzAow3O70o2x16BXT74PEjZIK/C3ccnNLJJHmdtmurF95R9gfiEDTDd0uBZoKsHEw0B5rUHvWfkM8I1HB68DE8pg4sFW73QrJD9EGeCiPC/1OkyoK8OJB1udc5Ly4deVYQa4JeLhdmDwAJh4sA0GFgLHQ+Y0u/+53IhQX4S3vETSakmXD6BAT4OkVyUtjoh6/RHGBSqBPwvsn0+Bm8v4q/vS77OiQPAJTyTdBcwro4lb6PeLhfyA1YYj5SfgEaC6BJMeAtwHfGc8ur08wTnADkPHx4DFwNgiTHw48IyRfu8B7onDBW4A1hvJyBpgUgYTb3CxQot8XoB+e7PBS4A3jYNvAG4sUVzRm35blRnjQOSIQZmvgDuKFFc00++4X6UKeBg4YFBuP/AQcHrKwHYIeDIu/U5jb7YCOw0K/wW8AIxKAdgWJKXfwR+qgQ7gvTDqWKBNAzYal+x64JO0gS2kzXdz6gge2cEHg0dfRwyrXga8TfpijSv2t45APzuiDDA1ZNC+BMtrHPCSMbiSRVyxL6TPqWFkqDKENFRJ2iRpegxC0iWpXdIwSY9JOmh4t0fSIkm1kuZL2h1j/GmSNro5BGVwGBkaVeBL7AbaEgLmXcDXGQPbPMdV8snoqNRYp7NcPvnVpaaWSToUk642SbpK0nmSKlx9wGZJG2L2V+1Scm2S6go8+5Gkm6JSY6OBbs+9+S/wMnBBCVng+cASx0V85OcgXwnrdHQM1/Nd4IoiTjzOSfOxM5i3I9RopMYAm4BbM5x4HF9jDXBpEk9wJPCcR7QobcC0AluuHHGcZUyarvBQ4AHgR4MiB4HHc0NQhlYNPOqCLr7S7ThKVdZcYA6w3aCYBTCtwNbPOFtLQYaui+HLRwFmHGBLHHMIK5FplHSOpG2SfvE8hxvdOTzbcHZ/JukdSUhqljTF8O5bzg/50vP5WkmTJHVL2p6vRGZpjnWPu1yhxaIjgeeNgJk6sIXkO3OTI0ujtkBjRMo7ztIaCjxoBMzUgC3QwlLpjWEGiMoML0yYGptrBMzEwObaqY5XhMl03xWQmxxNWpV1vSdgJgW2YS5E9nueMS6OOgX2kHFVlhv8FTfWUXfc7QWW5fPYPNqFwHLPSpbIY/A2bFVZ15RBWuxq4H2D3s2F/IA7jU7IlqzKWAu0Zmw1hcd9SmSSVGV1pQCYvsBmqSrtA551kedYZXLWqqzetMpYjcAWlH3A/cBpabnC1qqsNADTF9hyZZvLKmXGBZqMVVlxylitwAbwYZy7BUmW5QT8qrKCgNmSIrDBiZsoE0t5YaKWExVkVsBsB84EzkgAbCPK6cJEZU5kdlxGxU/f50Skj5bzpamWGICZGrCV06WpOICZGNjKyQBxAXNlsa7NpYkBvpGZ/ouTtSEZp9XFvjhZbAPkSn3O1dluSbtKoUQpDfD/7fFykP8AL1BKgsEcxQ8AAAAASUVORK5CYII=",
    ["link"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAElUlEQVR42u2bQYhVVRjHf2oWMuAwlBZSSgYJY7WwSR005BG0aBqhnEW0TKiI2UxTIy0UW5lBizLEyaULJSMER2gzJagxQ06KpYhQghM0MzaNMzCLote/xXxBXO659753z3n3jq8P7ua8e893/v93zznf993/WSKJZralNLnds8jG2wo8ACwD5oCJu52A9cDLQAXoAFZHfv8DuAKcB04D39TsQVIZr62STqp2uyJpdy2+ygZ8qaSPld/OS9qSxeeSEu0C7cAxYJPHPt8EBhfDLrDF5u8mz/0eAfYk3VCGN2ArMATcn3DPD8AZ4DtgHPjTFsQngOeArrrfhILnfKek6YS5/K2krgz9PCrpcMq60Fm2RXCbpN8TBnygjj53SrqTQGZpCNguaSYB/Ls5+t6c0PfrZSCgRdJEAvh3PPjodvR9tQwEvJQAvt+jn08dPp7/731FbIMzjvZ+4COPfj50tHeXYRf4IvKv9AXycyrmDbhUlkjwVWCdJTLnAvnoBQ5F2v62JFBlCYRC2g7gbEz7OuBWMxREphLqCk1REXLVO6rNQsBaR/t0IypCj1misxF4GGixCs4UcAMYA0YDE9AR0zYHTIYiYAXwlq3wWVLbCeBz4DPgagACXohpGwsVB7ydEt+n2aCkVR7HU3H42es7FF4vaVh+7LakXZ4IcI2p3ScBz0qakn/LmxPsc/Q75DMZqkiazwDmpqSvJJ2w0PRyYBJ6E/qs+CIgDfy0pP2SNjieb5P0mqSRFBJ6PII/6qsgkgb+iKRWT4O+7qmfa1aHyE1AGvi+HBWiyZj+qh7Az0nq8PFhJA18r4caYeqiVSP4+bh5Xw8BocH/e/XYa1818GtCgs9KQF7wawxM1cD1eCIrN/gsBPj454dinttWBvBpBHTYApL3ta/GPDtpC1894Pt8gU8ioMW2Dh9z/rqnflpti/UGPomAox4XvJ6UYGfEgqI2x/MbLKia9g3eRUAlwGrfnzH8vWzh8gkLn29meKZu8C4ChhyO9uVcuLKSUItNWUKGLwLaHY6GPW1duyzl9WHDlorjk4C9WbOoHNcqK37UazNWfPEynmjD1zEORwN9tdloeqBfMwIfs2m0wuc4oh9GZoGVkRrafuD9BkhkngYeN+XHfcA88IvVCkeAn0LXzR+MAQ9wsQHl69EGVIhTRVIujc6tZtEKL3Pc81ezEDDruGd1sxAwbp+Oo/Zk4K+37wGvFMZAZFu4FLP9nAq0DQ5E/BwvQqwRbTjk2IPXBgafqOULeUW/Dp92vCgDHl+6AeCg47e2oqcAJiWLs+6A/7wkjUtaXvQUwMSErhh8cyDwt7PK2xtBACYrjbM7Jket1dGBMoJPIqAzJTE5bALlNAddCWQWDj5NJveG6e2T7AwwDPxoyo97gUeAZ0zCnhRD/Aa8WFQOkPW8wB7gg0DqrZ1Fg88ikjpohw182vcsnAIrHHxWldigiZ0uePD3iU2Pa6VJBmpcNHbb0bRa7aQdhSvdEb16pbIVFlTX24GnrIITneMXWTgI9SXwc1mzQV9a4YesmlS11X12saTDd7tY+v/T42n2DzbsYCtukOIJAAAAAElFTkSuQmCC",
    ["music"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADKUlEQVR42u2bP2hTURTGf5VCkLZUQdCCFBEHEYqRqoMI0sEOghAogrQKHYRCJ6GUgEMnBxElm0vBxWKgWcTBIYNIN7tYKbSLVWkHKx11EFSOg6dQwr0v9+a9vLwk98CB5Lxzzr3f9+47989LekSEbpZDdLkEAgIBXS69HYjpFHDugArwAnhncu5p41mgFui+Dlj8x0wk9HYgUJvczToBSQG1yUBWakCzgWaqCN7ICtC0CTgKVIGLKWD4AWzU6DRwq5UEFJsA3gR0A/hq8J1u9Qg4nRLQtl4IpQo0CwRUgNVWAc3KCHgSNkOBgEBAICAQEAgIBAQCAgGBgEBAICAQEAgIBAQCPKUfmAVeAzvAH9Udtc2qD534bvCBap/h2knVm8Bj4E0nEXAMeAlcd/Tvw/FIvB0I6Ne7ealba8DzZoJvdAQMAeNAHjihtl1gjf9vg74l1LfJiKG8Cyxpm2hf7hzoj7uIiKvmRaQs9aUsIssG+7JHW4jIqiX/oojkDP45vWYTY/uunSlKfPEhYNSSo+IQW/Fp36UGlIBHKT/71yz2BYfYhSSLYBG434Lid9ZgWwU2HWI31Td2EczXufOfgXX9PEK8F6K1csRg2/aI3wYuxyWgGAF8DnhVYy8ATxMi4pfBNugRP+iY0/oIDAG3LeDHDOBR25j6xJUvBttVIOcQm1Nfl5xWAsYt9rk6Q3FbfeLKe4PtMDDvEDuvvi45rdNgyTCNbHlMY1sJrAP2LNPZVETMlCVmzxZjGwGmFdW6xx1cT2AUPLPYl4BF4IoO95x+XtRrPrlS3Qz99fR/qMvhM4Zr91Rd5JPm8loH7BpsIx6dH3HMGSW/gZkEiJ/RXF4ErGH+4VPBocGCZSpca6Dzb4GJBkbP/oib0Bzem6EhSzHZEpHhiCI0bCmAojlpUEdFZMVj37GiMXVzR10sR5BQMPgXIsCXY4A/qJMiUo0AXlUf55xRP5fPAx8SWgpfaPARiDopOg8c1+/fgY/Az6TPA5LYBhcTuvtNURenUgzwpSyDb/aBSDHr4H0I8D0Sy7cD+HpFsNWHoqlIO/9pKrwcDQQEAgIBseUfH0D3XAkCYOYAAAAASUVORK5CYII=",
    ["pause"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABfUlEQVR42u3aMW7CQBCF4Z8oEkqDwjlyBYpcgkhJ7ZvQWOIYSEEKl0gBDRwB7kC6mMYvzVbETuyxjBLxRtpm0I5nP2HYYgaSuOa44crDAAYwgAEMYIB4jIAcOAAloIpVABsga1E3S3uKmpplemaeeoiHpOh6kLRXu1g0qLtoWXOfegmdowvAVrGY/VBzFqy5jZ5jELwKPwOvwS/dCRgDn2f5O+AIDIN1X4DlpX4DHju8dUNgUpGfdDh8uKfb4MPGFblVWufxVpG7b5gDeKrITdP6rafeAOpi1cM/1aoGwPcAAxjAAAYwgAEMYAADGMAABjCAAQxgAAMYwAAGMIABDGAAAxjAAAYwgAEMYAADGICLzwhNe+hx+hcBjg0nt+rio2EOqqfMmvbU2yvw3gH9BKwr8uv0GZfsKQqwBHbBvXO+T4mScvNgzV1kShTwsHQXACSNJOWSDpLKmgYLSRtJWYu6WdpT1NQs0zPz1AOXHpb2PcAABjCAAQxggP8fX+SLl1uHpCVOAAAAAElFTkSuQmCC",
    ["pin"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADGElEQVR42u2aT0hUQRjAf0oQQglC0W1REMnCS2UKezFWEiyEDv2DCooOBXkWT0JXr10EIagg/1AH3RSDwEt0qI4tnrI6CCGkUCEe9OvQBLK8t85782bmxc4Hw+Iw+/357cw3M5/TICLUszRS53IgY31twHHgkCV/fwErwGreANwCHgDdjn6498Aj4ImpogbDHNAIPAeueJrBM8B1YNcXgDJwwfMyfgVc9JEEx3IQPMqHMdcz4DDwHWjKSTLfAo4BP13NgEsxwb8AOoEGS61T2aiWJuWTsyVwNqJvDbiqtilbsqJsrGn6ZA3A0Yi+d8COg+m+o2zp+GQNwO+IvoLDNV/Q9MkagEpEXzcw7CD44ZgDV8XlLnAC+FTjlLYKfAHmgLeGAReBIaBVHbXjTpsnU0EQkbRtSvRkwsDGhKaNqbQ2TAC0ici6RQi6wa8rX5wDQET6EkAoJtBbTBB8n0kMpvWAZbX/TmuMHUqgV2fstLK97Ps6vApcAx4CgypBFoBS1bjWBDqjxr4BvqlEt5A269ssiFT2ODUTteMk2Z0i+n4Ad0JJLAAIAAKAACAACAACgAAg5wBMKzbOKk42ANwHegwrNlFje5TubMXwOry39YvIYo2ra1cCXV019CwqW5n4nYWScyJS3ufePptC7+w+OsvKtjcARRGZ0yhabIhIewr97eq7+8lcwmJLJgBGNSs2m4bTtV/p0JFRVwBGNB16KSIdGSyxDqVLR0ZsA+jVcGLetE5Xo/44r2G/1yaAWolpQURKFgKvbiVlK5OEm8Rwc4zBryIy4CDw6jagbEdJs42q8KmY/nvAkodT7JKyncRXo5PgkRqO+JKlhL4aAYir6u56BLCb0FcrZfHL1MlDyU3in6rlTTZt/Hu8CdgADub8R90GWvj7cCrTHLAFjP8Hs3pcN/i0DySeAjdyGvwz4CYOXojcBW4Dp3OwJLaBj8BjYBLHT2UxeONbvXvM4uHNcSiKBgABQAAQAAQAAUAAEAAEAG7ls2afdfF1F2gBXgNn1N8fgPOq3lAXAP7JoPpc8OWAbwAhCfqWP502fK5J7VmbAAAAAElFTkSuQmCC",
    ["play"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAC9klEQVR42u3bS6hWVRQH8J+vUQiNclQmOrgJglg5MCEwHxRkEOidZTZIlCbqKK5wFdSRj5l6EURn+ShCqaAyBHuARAriY2CQDQKdNPDmRGM5uCdw8B3P+e7X+c759ncWnMne/31g/c/Z+7/3WmvPiAjDbDMNubUEtAQMuc3ucfxcvI/X8QImcRPf4MZAMBAR033GI+Jh5NvpiFjcw/v78kxn0KyI+CrK276ImJMSAaeje7sbEZtTIOCD6M0uRsTKJhHQrQp8ktP+Fz7HlYLxq3AZxzBv0BbBBTlf9VxEzHwKNxoRt0r8DZMRsXOQpsDbOY6M5ODHIuJxCSKuRsT6QSBgQ44DzxozPyJOllwfztQhm1XvBO/iQ6zBzwXYDdnmaT/mpLYV/h5vYBvuF2A/xR1sTvEscBSLcLgA9xJO4CJWpnYYeoAdeBUX6pbNOk+Dv2E9RnG7ALsFv2NnisfhM3gFu/DvM3DP4QCu4r0U4wH7sBCnCnBL8WVG3OLUAiJ9l82mRoT6JptND4n9J5uHqpLNQYgJPshW/0pkc5CCotORzY9TjAp3I5sTGEs1LF5WNvdmkesk8wJlZXN36omRp2Xz7w79S7BuGDJDR7E2p+/NYUmN/YqvO7S/3OYGh4SA1/BOh/Y/hoGArfgup+9SygSsxk84guc79F/HtypIj9dt87EHmwpwSe4DxrL9fpHzu/CFigok6rDR7IuOFOD+wXYcT0UFluE8Pivh/ER2Tjiu4hKZftjcbJ5vL4H9AeP4MZV9wFZT4a4i5//ER3irG+eb/Aeszr76ihLY/dma8EgNVWJ1yRqczRy/qcYyuf9b1vZgVgHuWjbPz2tAnWC/ZW0cBzWoULJXWduNd0tgJzLn72lYpWjjZK3px+HKZa2pf0DfZK1pBPRd1qqcApM57SM9ntaumcr3b+y382gLJWd0eWnqiqm7ATqUyv6CF7G8Tlmr+r5AcsXSbbl8e2FiyK/MdLsIJndpqlcCtKmxloCWgJaAQbYnt1QtHI3ZJpAAAAAASUVORK5CYII=",
    ["power"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEFElEQVR42u2bW4hVVRjHfyNlSJdJmSLywQyLHmbsQnSRhMZCyOghKyOioiQ0e9EiJKzMkKCb9lJKYlIJkgRiMQRFMlCKlqSllhNe8kJWg2R2gRnFfw+zHw70fXv22meds/dh9h82zPw3Z63v++211llrr3XaJDGSNYoRrqIBzEiuwnRWQfWOBT4Drk/+3w5MB/4YKS1gYU3yJH8vHEld4PKMXjUIVgAqABWACkAFoAJQAagADDOdH9NsAM8DvwDHgCUFJv8aMAD8C6zJVYKk0Gux/q85gWWsN8pYH1jGI0YZ74XmE9oC5gEvGv7tBTz9KYb3MLCsUV1gKvCWc+9IAQD6HH8BMLsRAN52/H3A6wUAWJa8U7C0ArgiJoBXgU7DPw7clwyIRegeYJvhnw28EQtAF/CMc+8xYGeB3wJ/A48CJ417dwH3xwCwyPGXAh+XYB7wI/BkYOyZAUx2KO5I5gJl0VpgndN6H6gHwFzHf7mEM8Kljv9EPQAseluAj0oI4AdglfP13ZkHwL3AhYa/ssTrghWOPysPAGt294/T18qiHcDWkJlqGoBphrcROF3y1eFGw7sZGBcCoMOZSW1qgeXxF45/TQiALsff1gIAvgEGDf/qEACXGd4gsLtFXpLsMrwJIQAuNbxjEQP8K6OXV0cNb3wIgAsMrz9igB9k9PLquOGdT8D2+GjDOxUxwF6gG3ioJvneiOUPGN45IQBOO0tMIkPobdAYkPkBel3gT8Nrp3VkNfeTIQD6s46iJdVEw/stBMB+p1lNahEAVxregRAAPzn+jS2QfKfTXfeGADgMHDL87hYAcJvjfx26GNpseHe2AADr2N333jwmDUCP4V0CzCx5359u+J/mWQ73AGcMf3aJATzu+J+Qc29wjWx159hTbPR1saRBI9bt9ewNvu/4i0v49F9yZqvvUufucI/TCuaX6OnPcGL8ebjPZil8mnzdUILkx0na58Q3LwYAJK1yKuhL+l6RALwWujnL57NW0iHpaEpF7QUlvzaldU6JCQBJd6dUtlXSxCYm3ibpw5R4ns1aVmjFz6VUekjSHU1IvkvSlpQ4go7J5AngHaXrFUmjGpT8fEkDKXV/Hlpm3kBWDwNhv6S5EROfmXSzNPVKGtMsAEharuF1RNISSZNzlD8heeLfZahng6TRefJoq/Nnc0+T/XxQH/AVQydK9gK/AyeSe+cBFyW7UZ0M7ehel7Hc5cBTuTOI0DynStqp5utXSQ/WG3/MAeoFSWealPxKSWNjxB17lB4v6U1nVRZD6yRdGzPmescAT+0MnSCbBdxE/Sc/NgCrgYOxA20UgFpNAm4FbmFoi/oqb5em5uXlHuDL5Pq2kcE1AwDOq7UO4Nyanef+5N39qWYGUhQAqh9MlET/ASl98K50YrUKAAAAAElFTkSuQmCC",
    ["radio"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAE1klEQVR42u1bW2hVRxRdV6qxRkWj4lVQMQpqI6LEDxV8fRhENNCPVkHFV6uISBErwRZ/RCoR/fFDEg0aHyj4EdFKUD80Gny3lArWxBc+a0AbhSA0Cu7+TOD2sNecmXvP1WNyNszPPmvv2bPuPPfMTYkIurJ0QxeXhICEgISAhICEgISAhICuK1944scBWA6gAMBxAFdi0o5pAL4F0A6gFsAdZ0sRcS1TRKRN/i9lHvb5KmWBmNpEZKqrvesQKAFwAkDvgP67GPz6wRh6A6gzMUcyB/QAcBBAWvlWEAMCtBjSJuaCKAioAVBKvh2NAQEshlITe05zwPfCZVMMxn9H2WSJc7XN1uZ0kIi8Jk4rY9T4jlJJYn0jIoOzIWAvcfhrSCDDRaTvJyLhFIm5xpeACRY2RxCbISLSkIHdFmHDykXkkog0icgvIeS3ktgn+RBwgDhZR/ApEWlU8FHsE0oUv9UW/FoS+yFXAoYRBzctlTLCKiIgYCPxvcVic43YjHTZCC0hC8YOol9htsea3I5gmfuH6LcCKCPfKol+icsy+KfC3F+E6S9F5Dlhe0+Ec0AjqeMPi80tBX87bAiMIxVtJpVsIfj6iGf3QWYC1GS9595ggo2ADcSomFTSomDbLXiYg0qViDSLyHtTmo3OdoiZQWK7Z1kRQjdwQaPjHt1sEangJ0sjqiRcqiz2O4lNOcHfULB1NgIeKwa7ifNjCvatiBQS/BlxlzPER5rgawl+l4J9xgjoQ5wvJs5fKth9Ofzyrj3hiIJ94dlL+2vL4CiydDQpujEABir6ekU3FcCaLJa/NcY2KKfJ8Xe0omeZoWLtOJwm4EeKbizBXlN0ywi2AcAqUxoIRrO9TLBaTE8INq3lBIsU4HuyEdHIagPwQtHPJo3P1O8HcAHALAfbpwDeAigM6Icq2NcA3pmkTqb003pAT8XBv4TBPqQya3fLkMOOumLis9UxJtaGnrmmxbVHBamPmAXyqV9r4wfto5UppbsHpYhgHyq6pY66h8Rnf8eYAKCXrVd0C+lW3QEMUPR/K7pCAMMU/QVFN8voV5qijX9mO4R09xZFN5j0gFfaYWgiWTNLlfV1NMEuIlvfbEXbGn9NsGMU7DSCHa/tAx54LC/3CePzFd1VANVZjPNqYxuUeeQXbVb0XxHfd9lx2GcrXEvYTedxK1xotttBOUbwNQr2ji0hcl1hazphsY7ofyT6uY49odpgNfmBTGonCX526GYtx+PwPYKfkYfjcLE5agelheAnk9hWRZkQWU/wTSaJEWVSpN4zN7iL4IeGJUV9UmIw+QJNGiNs/B5Sx3OTlgviu5P0+HmXrPBmUtk3jtfTmbI8gsbPt/hfQWw2uF6TRZUWZ7nBjREQUEF8HyD4ApKqazU9Iy8XIzCXFUEpycMDiI7hlfIc+9vzfTUGc23VZK6xyiOcA7ZlxNBgruE03BwSd5uIFH2sy9F8lb4m08u+DzDLqc8q1qmux0+TWH/P9n3A5/RA4rAlzpm5EABzq8pkYQwaX2GJ7+cwe5cKeojIb6SCkzEg4ByJ7WBUz+Temeysdvxtj8EjKS1rdNaSje50DyVHmK16h1wUkV6u9inPP03F9aksACwwvfWsj5EvAclr8YSAhICEgISAhICEgISAhIDOIv8B6umjm6ji4YoAAAAASUVORK5CYII=",
    ["refresh"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEu0lEQVR42u2bb2hXVRjHP4uI0jXJqchPWguWRfYieyEUBBs0m+CbSgoqy0bIYuSbst4UTXrTP4IQyf6YExF04XpjpFP4DQa9CNRetAiSTY1ENC3ntiJo317c84P145z773fP3db9PXDYeH73nnOe7z33e57nOc9tkESR5QYKLnUA6gAUXG7McawVwFqgDWgBlgKLzG/TwO/AeeAscAq4UON47cBm8/9+YNh2UYPnXaAL2ACsB+5JeO8vwHHgBHAY+Duh8eUqXYcVBElZt+WS+iSNKzuZlrRX0oMx57DH0sce27VZckAj8C5wEXgLaM2w71uALcC3wFHzhMPk1pi6zADoBsaB13Ig1kfN8j4ArJprEmwEPgeeSnDPJHDOkNwU0AAsBlYacmyK2c/TwEbgVeCzuQBgHbAXuDfGtYOG0EaA0YhrV5u+O42BS0OubQI+Be4HelNZkZLoOiVNRBDXmKRXJDXXSKqbJA3FIMpjkpaYewYsvw/Y+k9rfJhMStruYXfpkHQiYuyTkko+AVgX8eQHJbV6MH522yrpWsgcTvkCoFHSaMjAfZ4Nn93aJJUjQMgcgIMhA/bkaPzs1p/AmRqoxRHqDtnqXgJ2z1EsswXY6dsPqHh4NtmRk/El4CHjM1TLiPn7si8A3gSWWfRfAX05GL8JOOTLw4yKBpcb37568CngPhO6+pafgLsz6OdL4MmksUCv45odORkPcFdG/ShNMPS8RTcOvJ8j0X2TUT/lpAB0OULaXTkz/Vbga2Am5f3XDInvTsoBHwHbLPplwJUiJEXXO6K6/43xYQCscOTwjhclLb7WoR8pCgBtjkzOKAU5F2ix6M4tMNvaiXEu4ALAloa6sMCML1cFc9ZzAdcrsMiim1pAAGyOqXMC8JdFd3UBAWBbwTcnAWB/TN18lcUW3XQSDhg270wkicxTKcVdwWH5gOEFZvRsucOiO1+U+oA1BFmsajlTFAAeduhPFwWATuxZpUtFAKAZeNyiH0oTDr8D/EGQSkra/gGOONgYz2lyEmWVHAcOPRlVdhzJ+aBkzDKH8bB7XCugI6MnsiHHp78duNOi35cmHG7IaFI/52R8K0FZTrXMEJHD9EmCM8AbOQHwocP9/QC47KtCZGdIhkgEBU15hNB9wGMW/W/A2z5LZCpncdvmcNvrcSx9gNcJslikKZEZSMD0/XN0NB62Ux2M208SDjiN+/SojD2P6HPZf+z47UfgRTwUS58JAaEdOElwiuOb7QdDlv114IVYSz/lLrCRoJAZR8naJwS1vR342ed/cBBeRZ4AviODMrmwIqMlpiQtSoZMiVst73mzKbUbixhrwlSvJR4jDQCVtismSV6RtE/Ss5JWx5jUGkNwh2P2P2qq11KBXMs22At8b5yNpogE5XOmAUyY7MxFgkyzjBNTMpmcxgRzOGQIbzK1FTWsgEpbJemA8pXLkrqz2E6zcIV/BZ4xxHfM8y4wA7xngp4v8Hg2eD2mrjqJ2kVQzdUP/Jmh4WcJynJWxvbwqK1Iqj32JyduuclsS4+YNNXtJC+OGjLJjKO+llRYhUg72Z4LlIAHjDPTAtzGfz+aumrIseJwXcrDpfT90RT17wbrANQBqAMwn+VfBp8IAZJJaFsAAAAASUVORK5CYII=",
    ["repeat"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAC+0lEQVR42u2bMWsUQRiGnztCEELKNAcmir8gBqJYKWhjHW8JksrmQLSw8idYhBOSJkWsYpDk/AcKpgqcIf6DIDnBJqVIxOLGYufgOHZn92ZnM/vN+sEWN3s77Pvet7Pv935zDaUUdY4mNQ+JBKwCa0CrjgRsAX2gB/wA2kUnbAhaA1Y1+MmIgMM6ZMBiyvhBkUyQRMAxMHRNgiQCfgLrhvNWJEhbBA/1M++MBImvQackSBVCzkiQrASdkCBdChcmoYgQmgUeAivAEjAPNDyS8cRwLlUs2RCwDDwHngLXBGXLA+Co6CPQBb4Bz4SBB9hIGpzJefEtYB+4E1o5PJMT/CfgpnCse7YE7GeA/w2cAhcGrV6FRfAo8YxSynR0VXqcKKWijOuv4mgrc7RN15smXjZMulkB4IXBZxGwGzp4EwGzSqnLlLQPBryJgMcpE0chgVdKpQqhlZTV/sDzq6ydcQ9T+4NpBCwljJ16Bt8CPrgEbyJgPmHswjMB9wz3a+0Mp02YVNUNPRMwcA1emh/wFdie+EEKgTdJYZVz7KrjJfCeuEdwrJ1iymiNfck55isTProAb8qAHeAG0Bn7vEOA0Qh4f8CbiR/wtU01KPXoJCjEzjRK0EakrBF3cKvi/+UZc0JAm7hX3yNuX29V4dHOOVaYgJE2H5/nRYUyoVQhZCpMFiuIS7kkwAR+qEWKz1hIGPvlioCsknTdlUgpEEnl/LkLApzX4yVEBMzlLud9OTElHicJ93apbb6pTFGJ4DdT7m/XxhUOBbzSFr8VARLARylpP4qu6XpTMZS14PU8v+cX9Go/Z/heH7hrUw3er1D9bxvfgUfAmY0S3BAOvp8HfKjb5d/qtD8rUgvsCQP9B3gH3AZeuXKEqrwIKq3tz7XC+wz8LcMSkyB9Sy2Hne/NlegHBE1C09cubYmOUJAkNH3v15faGMmyxK5XwBUq1RQ1ZUKTuJcfvCtsImFQl3+OjkgY3zyxTdzBrVVztKXTfiAJfOjd4f//Hs8T/wABsZ9W/Z+F5AAAAABJRU5ErkJggg==",
    ["repeat-1"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADNElEQVR42u2bsWsUQRTGf3eEIEjQJs1BouJfEAOnpDKgTerkDpFUNgeihU3S2F8RTkiaFLEKKS7nf6BgbIQzaG0TxAg2aQIqEcE8ixvhOHZn92ZmvX17Ppgis3nDfN/Mzr33zduSiDDOVmbMTSMBVWAZqIwjAZtAF+gAX4Ca74AlRWdA1YAftDqwPw47YDamv+2zEzQR8BY4D02CJgK+Avcsz51I0HYI7pt3PhgJGn8Gg5KgNRAKRoLmSDAICdpDYW8SfAKhSeAOMA9cAaaA0gjJWLE8iw2WXAiYAx4C94ELinbLInDg+wq0gA/AA2XgAVajOidSOl8H9oCbRUuHJ1KCfwlcU45115WAvQTwP4D3wIklVs/DIXgQ+UREbK0l8XYoIvUE/3/RamK3ms3fNvCcZdCNHAD3Bp9EwE7RwdsImBSRs5htXxjwNgKWYgauFwm8iMQGQvMxp33b86ReBj4C0tdOgWZK/1rCHIbXB4d4/994rlxFRH5bVq7h6V9zmVfcDpiK6DvxXP2FhNB70cPfWRmOGzAqq/MNco4Tnpcc/dXI4u+ArYD+577gbQRIyr5h7bFJqDqe/ivAjC94GwGvU/a5rqSv/wsjk2eWDW4DV4FG39/bMF63w+vAZdPWFWJrmhjDGmcUtT6gAawBl0xb69vNmRBQMVFeNUf6X6o4IwQBNXp39R1619ebOSCglDbOKAcA3x4Y51GOdkKmgZAtMZlNSkEyijNsuCQkATbw5/Tu8m2WZZwBMB3R981FE8wyH2+KyKlpzcCawfeIeT0dVhLLXIzIqNVj5rbkS4AG8BjZbtDOjMznTIAW8Bsx89txUYWLAl6MxO9EgJZ3/tAyx5bN33Y9niRAdkYcv0wb8fai5f+6wC2XAonbgX+XR2GfgLvAkUskuKocfDcN+KKmw8/Mtj/yyQV2lYH+CTwHbgBPQlWL5/kQFBPbf6ZXm/AK+JVFuXz4qyhl6XDw2lyNekChSSiPqkpboyJUSBLKo67XH7l66lgrnCSJzRDo6iqvoqhtJ5Tp3eUXXhW2kXA8Ll+O/iWhv3hiC/8b4NyfAURcjS2YlVcDXtuXo/8/ns7C/gAiWU8oDvL5NAAAAABJRU5ErkJggg==",
    ["save"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACdklEQVR42u2bMWsUQRSAvxwpbYwpJNVdYZM0ChqQs7BIJYJYXMxfMHCCIPgTxCZFhOhPyN0VIkgqQYukMRDTJI1FUgWLnCDE1mfhFEFm9mZvZ3Zn796D4dhldmbet2/eezM3OyMiTLM0mHJRAApgymU2R91F4IH5vVLyOIfAIfAB+BG0ZREZVVoisi3pyIaINDzG7VVmRoTB+8AAmE/Mcr8Cj4Gzog1lAWiZjuYTnb7fgIdFIWQ5wVcJKw9wC/gILMSwgEXgyPHMPnB66bpjqTMIrOxN4EYUS3A4hxcOB9S11LVJJ5STulQ2MxzjgYgsjNNuIyPk2d78mwpN/llG/2NPBxcAW5w/TWDeB4dQx0wwKIS6psLBINR5LRAEQt0XQ4UhzEYcXCdQO7+BnREQALoOCO+Bu8CfPHlA3xJr+466wxIWQPsicrVAnrCRNw/II59KMPXbwMsC0+E5cD2WD9gsab63CvqER7EA7AHrJQD4nMMxfnesJ6JFgbfAPaAP/Ays+C/gNfAuxzOHlnvXYkeBPVPQTVEFoAAUgAJQAApg6gC0gR7//saSSGVo+minBuApsAusAnMRX9ic6WPX9JkEgDawVYH1boWwhEagXZkqd4QqB7BSIYCVMs8HZM3L/2U1ksJ9j75LB+CSQaJ7jJoHKAAFoAAUgAJQAApAASgABaAAnAAuLPeaNdKr6amTE8Cx5d4d7KcwUpOuGauPTrU5KuvbV9OhPMCSDULWafFt4MmETPUesDZpx+V95RxYBk7yRoETY3LnNVe+41LeJwx+MfR6NTX7ZaMD43wxktJHU75yYRzdjsvrFwGgmaACUAAKYOLkL39cJvvMhr+WAAAAAElFTkSuQmCC",
    ["search"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAD3ElEQVR42u2bMUicMRTH/7YOp0eFKvR0KJyIUBwcdLHbHQqCVMstVwsVh9KjVWqXCnYsBQehFJdiSzdB6HUoxxWqXXpiXRVcRHC4opPgFRwEucLr0AgiSb4v35fkC949yPI8k5dfkpfkvXwNRIRalmuocakDqAOocWm00EYvK10AOgC0sHbPAFQAHALYA7AN4OAqAGgEMA5gDMAQgJsK/7sHYA3AVwAlGwAaNG6DSQDPATwBcENDfTsAPgB4b5QAEYUtMSJaIHOyT0STGuzklrAVZIioTHakQERJ3QDCLIF5AK8Ufv+blQqAKoAmAAnmHFt91vEHwGPmIyJdAis+RuyYiJaI6D4RtXnU101EOSIq+pwNM1EugYKHcbusM0GN6vTpU2ajAOA18nMa12enj/ZyNgHMSwzZIqJ+Q5465wFh0AaAjMSAIhE1m9qmWEkznyLaJuMmAcQkW13RcMcvlgEiOhHYsWQSwIJk2jdbBAAiGpHMxJQJAElJg/2WO39e5gT2rJoA8NaCtw9S1nXNAtkfGwVrbjfizp87RZ4sq9YlC4iMC2517xyIY/wE8I2jfwggrisiNMbRVQB8dCSY84mjuw5gVBeAIY7ui0PRrAKAI592KwPoFURyvjsW0lvl6O7qAsCTX44B2OToegDEwgLoEtznjx0DsKNgvxKADgEA16Qs0LeHBdAi2AFck2MF+5UA8MLlVQcBVMOG+0UAzji6JgcBNCvYrwSAN90TDgJIKNivBOAwjGe1KN0K9isB2OPoWiUNRiV9HN2pZHfwDWBboE87BiDF0W3pOAkeCGbBqEOdbwMwzNFv6LoMrXF09wB0OgLgkUD/QxcAUfrpmSMAngpOqyVdAEqCs/asA7NgGsAdjn4ZmnODU4LQ00qE4bB2SY7gtomw+L6ptFTAkhfYs2gqLzApCY2nLXf+tcCOEyK6ZTI1VpCkwAcsdf6lZCCmTOcGk0RUkdAfiWjkiS0JK9nhjMXU+EWHl/doN2vzfcCMhzHrGv3CtMTba4MQ5J9mfRhUZE9jVOtuI6IXLPukKlmbj6Ry+P+Gz0uOWOh6kx2qyiyMVWXBjAS7Yfaxi81wyAPSAwB5W+8EByVnBFOSZyOtbSaEXadx9jjBtJxc2uq0QdDlrVMsP29CFgWHHC0QdG9bKZai/huy02UieuPjbB8aQlAn6CVxFjwZYrm6Ho/fn7JIzga7z6tcabMAPgd1jKYAXJYYC6q2C74XKIesPzAEWwBsiBeENG9mXaVPZvJspEUyUQvfDHlBqImPpkQQlq+6D+DlDCYudL5UawDq3w3WAdQB1AF4yj+bJyfftsVZ9gAAAABJRU5ErkJggg==",
    ["settings"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAFOUlEQVR42u1bTWhcVRT+qtFUU3Bhmh+QCCk2/jSaUkyqlqbpQtx10EUtSgomojtTfwgJSkubQouL6raNAUGJi/qzUEytCylSrFKTNJFkClMTEDqxKtgm4Gj0c9FTGIZ77nv3/c28pAcezJx3/u5579177jnnriGJ1Qy3YJVDVRl1PwDgHvn9C4CZ1eCAewH0AXgWQEPJvQUAowDeATCfmEUkk7peIlmgN/xN8uWk7Epq8AN0h4EkbFuTwCrwNICPA/I+A+CTOI1LwgGzAFoC8l4MwVsRy+AeZQB/AHhRJsIG+f27gW6jyEjtJPiB8n23G2gfVWg/jNPGuN+ARwy4YQDfG/A/ADjhU0YqPoE7ADxowI9beCYMuPsBrK00B9wJYL1HIPW6Iv8nC4/p3q0A3vAI5uoA1MQ9BzxB8jjJuZJvdJzkQZLNQldPckj5nhd86PlV4T0kskFyg/yfKKGZJ3mC5LYoA6Fqku/5DF6uedw/6EPfoZA6bsAIybVhHXA3ye8YDcyQvM2HA24nORuRznMka8M4YCwiQ66RfMzhc3vc4Ul7wamgDnglIgOmlHXf6+oQ3iigL4gDflaEfU3yeZJdJPeRnFTochFtaAZElgkmZHA7SD5H8rRCN+e6GeoE8I0BPwKgRwlZNwG4C8AigCyACxEv2Q9LWL0OwJ8ApmWvYAq0TDZ2GcekeGaf4sn1CeYPgl61iu2vmei1QKbBgPsRwJUInmQjgCcBtBXpyUsU+BWAyyHl/wbgPIAtJfh6l5TYPwbcupCGtQHol3SYDT4CcFQJi/2CydZll0jwBeU16gz4WvYHmLn7A+rqVOT1uKwC9ylCsiTbHA06FmL5Ouaoq01sNMFG12VwzJK0zMT45IO+CRmxzSkYsgnsshj1H8mtPp6GDXIkP5Mr50Hr9dZtFZs02Bk0FN5vEXrWg3fUMvCM8gQ1R4x66DprsXN/2N3gkEX4boWn0TL4JouuJosTGhWe3Rb7hqKqC3QrCk4q9HsV+ozPb9kEexX6kwp9d9SFkWGDkrzDzJ9z0JVzWBHyBtrhOJKiYwZcPYBqn5HklIOuKZ8yq5UIb+xmeTwGBzxlwC0AKBjweQOu1UFXq0+ZBbHBj62hHNCtbDG/dUhvNwPI+NCVEVo/MjUbesTmSLLCh1O8DB4OuwocWAGB0IGgDtjpEQp3VFAo3BFHKHzKshnaVYGboV1RboZaFEGzKdgOazWFFhcH9ChCtqcgIbLdJSGiLYMbDLgsgDMB442jADZLugs+UmKbhScInBFb/YxJzQma8Ishg64J6fZ4NeakqGZrlYsDTNHVFgC1knUNA5cBvC9XHFBryAhrY1IdcF7BHwHQqxRGWqUwsiSNUZMxdJsUF0amlMLIEacxWSaTOWUyOe2zNHaJ5GBEpbFLio5JsaFLbHIujdkU90VUmJz2kT/UgpvpchZHbcGQKyxJh4lLeXyx3OXxG3W2cxEZkpVuk1Q1SEDaTEZ8KrzqcX8oghaZq0ywRab42iZNUvMeTVJ18t8EV0I2SdUJTbPoGDc0SR2PuknKdNVIqbzKQvOmMpAdAep6b1l4qsSWmiQ7RZekVL5soXlbuf+Qhcd071+RpcGy2LJUaZ2iBQmITGVyWwm9FGYA/JXWbnFTNNgLoN2Ab5eu8VK4gBS3y3+h4L8saZfvFZwJPscqPjCRlWbpVJ8bHAjBO7gSDk5+GnAgg4j5vFClHpsrCC1WyqmxYmjC9YOTewzFzjyuH5x8FwkenEzaASg5CVJ8dHa2HEaU0wE3T49XAvwPHrrRznyhiQIAAAAASUVORK5CYII=",
    ["shadow"] = "iVBORw0KGgoAAAANSUhEUgAAAKAAAACgCAYAAACLz2ctAAARPUlEQVR42u2d7Y7rrA6FgWTu/4J3A+fPeaUIYXstQxLSglT1YzrTNHlmGRtjh7DGGmusscYaa6yxxhprrLHGGmusscYaa6yxxhprrPGtI67vPdUo60Ks7zXzKOtCre+woPzxi/frwH0VkPGHjzP+ADhlAfjs8cWlanODGL/suOLLzkN5ye/9DIDxovfHL1e+8lYQ4wuPI974ntlgK4PhKgvAMSoWXwpjL1DlAfX8GgB7wRv1+lPnojh/Pur1KUCME8PHgNTz2owAlsGvXWG+XwtgHAQe+7xHHdH3j3IGELDY573K+3oAvaqngeX92Wgg7wbO+7Pp1DBOrHooXOxjFM7ec+W5yChY7GMviOUbAOyFz3qMvmZBOdJR8VxYBir0NQvKxyGMk8EnPdcgY97jMdNXKCCrdIX4mQUnM1+8HMInAWRN7Oj7EYrYAyMLXe+9x0S/GsBe+Jh76fEoEEcq4AjwpMc9QD4CYZwIPgvCUY/vgHAkfKMee83zpRDuk8KHANh6br3Ho4g9/6jIXI+BT3oeHSse//1O/bva34qjIdxDeCwO6DGtEnTIz0eAqH0fVDm84CGva5CU6piLE8KpTXAcDB8CHHLzquKIc+Q1tRpszE36m9b8cMT68q0AXgFfC5gEQpdIc80CGIN/3oeoXf1aBoHLhIo+DuGdJtgLHwqY9bzHLPc6IV5ze75FA8j8/7+TBNMcDPMrmeNLx36j+kUASg9wSXgPCuRoCEfBlxUA8+l5VhTTOk4Jtgg4OENA3R+YX1pOhgZect4jithjjkeZXQnA/P/jzxU4/4F4vj+/3wLx7JiUq2G7CkBmId8Ln3afGs89MEqOyohANOpg5MbjM3ypUr94AqwF+vl3WAgR6LrB3G9QP2vVg4GvBZ72ugSlxySPUEDU5J7hqx/HCpIogNgCF40NMqb4UQWMHVB64PPcWkrJmGRtPmhd0KIooAVgC7761jruM2gMhMEJWxeY+03q11KWIACJwreBr0lAWhC2jtergBaAWVA+6XYIx9saGoRFuHaSKZ5qJSR2gqnNvyT4NuPxBsJ4JYRXwXdUyleDqP2D1/PH1spI6ADNDeZ+o/qxoRYJPu1+U4C0QDx/rtchQRyPrACowZdOEMYTfAc4Rcin75eN92rrxUNVcH84JV+CEIFvE55boLJKKClLBOJ/iNMhAXg04EuV6p0hREdufJ9bQy8jAIyD1C8YF1+CkLn1QsiYYdT8IvBt1X0S5n4H6Ay1zm0WTLFHBV3A7g+pn2WGNcfjfNvB10ZByMwBR8OXDJUOhgK34n6WEl6ugvsN670BTJlKwhxQUra9AdyuQLiRzskdAGbD9Hrhk2A8z3FrU4w4JdPmA3rLZHgVcG/c7waYCQARmQsiJhid+2ngbSGEjxM+KzWr/jueZbjH1oI94Rc2w8VyRFrw7Q0Qd3BumMiwDKqAKIA1fEc17/s0jk0Db1M+PwkQBmMueEk4Zr/B/LLZLwh8mwKfBKMEoWSKzxcccUQ0B0Ra5aghrG8fIa8RUb3NSO1iVPAyM7zfnIJvmV7LC9YA/ANARCHUElq9Jlib+x3CLZ3UTzO/ltrlxnnVTHG4K0V/v2ETUiQTEBIAnmaC/wAIW3NCFMAITvgDMff7zwR/KvXTwGNS9hOognWoxTLDU2bDIEB6gtGJgO+vAWPLQWmFZyKogswcsBV6OZSA80eYEqBzzdw4d0VIYGhdi2l3xcVB4HkcEckJaZniP0UN699FPeIeBUQ93ySY3pYiaVk0WwPCej0YUT8PiBSkV+YDMubXyuvzOCF/ijlmVJDxhNHwS0v9PsqcLwQsnSuDECIOCbv19FX5gMGRkIBC+Ceo4J9giqW5IOuIsA5IPfdLQtzP8nallZQsePUZcGpemw/IBJ4RRWTWgy0V/DNCM7UpRlZFUAWsATwvsx0VfB/D7GbB3GrwJQC+3sD0lCshyNKcxxFJQDDaMsdeM9wLYGut9yPM+xCY98bf1WKb1j6YQMYFp64NY8UCQyMrhpkLJiM080eoILIyEsgEAEmxalgiaHbPwG3V37ISGOq5oJaxftu+kKudEKQ6QnQqIGOKd8MhsYLSmlMlrYJYDsJBzPdaEG8VeMmhgJqqM17xa4oTxY4qCEhwmg1US2YYNV2MB9zKcE6Ax9tSPel2ENAh88AwU0LqyEaAlkecwASFpKgfOkfUluaiAQmigC0PuJVcGoR9vXt1nyuzi6aWJcDzHTXPg39vv6DcGrNXJDo8YXROuBsBawTABCQlBCAJwdpOac33zgqYHPmNTJ0cT7B5mk1JyE44qzIpUhPGA+Fu5A9u5IoI4gUjAFoxPhY+tB6OJQzljqzou6tjWdkxwblSkpSAspayj8wDRyvgAcAnOSsboXhM5YfHegbuF4Zd0OpScWDSajJ2yW3AHhJvLLDlhNRrsNIuthZ8B5G/mMjaieg80NqQNG02DLsiwprjRIRprG2dG+CIsBuBWhBGEL6tEaxOHfuckZAYMr24JBSzP2Bue8MzqWMvMaKOTFICAmA24nybYnpbEGr/HMkRbtGuSXlLgcrRKyVauY5IFiOylAPdtumNA0ahKNAZPum4DmL+m4jyxGwR0dcCGAkHBN3EPiJ8g0I4QgElC6DB1xNOsWptBzLT+2u9YATM4AQPCd8w5d1aNWMsLzgbRSQL+LmS+jMOxhQe70xFyhkP2lPGF62gilRU9SpgapTLTQ3vmDm+ESWHr2rK81oFRGo0R4ciIst7ESj5i+4NkSrZn2ELinecHK0oGBM7VfxvlkB0IPcZR2N1xZvgwHrd6LqptQfDmziAno+rmnG/CsBRJ4QtINnbXSkFPIBrfZdkbIVkgEP/+Ub9w5dvUEA08yIQsSok1R/pOef1utnMEKTeTM93QGOsTIZS+YU5oLfdF5rqPyK0E4k5IFsbJ5AeLOrdjup7fOlIL2yEyHpz1iZstjsnouCRVDZ2eYxdf5+2sXmaRPHiYIVkkmHZsITV+NATdmJfG6FwcQZFfBrA2YFfx7YAXGMB+D1D6om7ji38XiDac9LLgNet1wrR6h5t1Yp8DvNaGNBIegrg0w1wXQlrAfv0FqWPh9VMMCjdxgPZEdP6nAB+nnUOyuTXcto4IPpfrbUgQH7GdCpn6qMUxy0Yn6nB2oJ6lEJ+lQlGTk4BlYtRnQAqmQVGINshMJCN+g7W8QRQwW8Fdb8JvkiaB1RdAqgYnts5jaoXwDzgeNhGiB7lQ0D9GhPsPSFsN0qkoGMCQLSW3YpRvdQ6hh7TrU1NypNzvDfMATVTo819PMBJYLTamUajrG0hNiVJTajR42OgRKYanunFVwDo8ea83ca1zuMtBTz34W3BV6dUoSn5UpFy5vhKQykzqZBs9OBnFJD1bi1zpqmcdmut6ZZTXmDp2JaJfH5WTHJWvieqiNOo3p0AFqPuHWNiPSCiF/sQ5nSJSDwoRA3nugM6AiMLHmuiHwnb7A87H2hwGG13lYHC3RJ8h9FlMg5QwIOA8AC/WwbU3wp6P+aM7A+Y1kBAh4Y0rLanUlncaMCXBgBYlLZcrTZdDKiecA8SYy1vjgOWYHdeRP8bPfOpw9F5XKpYkAdURpAU8HDAd4Dqj8wHAxnYLrOW6C1C0+PSaIBnnQAmnJKJzpObUhbXKpeRLyjPdm5OY8FYv+aBD11mLJ3r768LRKPhFnQe1LpQRwd8VxWorFuyHgqQ1vfLRvgGCc+UX/CC0ZiUNa+x+q3lRr/dT8Dbnd5RorfVF/hTPf40oMyCuUbCN5Y5tpY2pwNQypNDQAyDwikofFbXSQnAq4qUSwB+BEVkIfSEbxjzOix4vQ+I6Xl+rwC1kdE5X6vDeCLbX5VqVeSONg25AdlHUcAWoAcxJ8zk/K8HrDLjHNATVC6gCdPa3aPtrzYSwJ5GNdlQQM0MH4bj4k1wQFPgXjEHbHXYYbt9a4q3KSB+HO2vslCJ9IpWXVmYLpxB/GcAKYF3gEt7lvnVUr9eEQfUwJPShQqxonE0Hluqp7W/apXDvbJZIWKG/51umhqijkn9HEl3u3ylZL94zVeKBxYy9CJBWDsasaP9ldVAcHS7Vikcg6hgC0iPAiKp/pfmEO43Jh9EYh6YFdNVB5XrFveJbH91CL3W7m5YXUP4zwDRWklhPGF2RWQaBWQ84wK2n89VddG6wd/R8HStdVqt/ZWnNjSrgF4zrJnjjxK4PsAkBcYjvkQJ95sSTyMAXd1WHoEPKZ+Gtr9KnQ4I64ggzghqjhEIM7ENQDp3jzshaLAZ8YotBbQg1FoSSMti53ALUhk/Ba4eH2KCURVszQf/GQFrBD4mpd+jemUmL1jLr0Oau2SlzxoSGG61tt8q07uBHYd6FBBZlssNqD6gGrYgZByREeBNkQ2jHTCqfueLrkGnAViUYPMG9NtlHRCvI2IF1j+B84QPMIPGs7HpEiD3G9Px6wZ3EnySEh7BTgzVPOqNaP4XgSSECAZu0WxuCcADhFADrxBJCr1OyRRhGDQuiKhgrNLmkTrNCICJ6JDeOwcs5MoImi3DOiGZXA25vJjRfnHohSnkUxpbIzUIA7jKsTXifYmY+40ywaxHnI3MGCtla1TS6qVFjPabAtCMCuYgF+4+yLIYWehAybY7DU4FDI6M7gM0yVbKlmdF5IoycI95wUXpMRuFMMn5Z5kMclsbgVDluxNAZNvmoWRQH4QTYu0rDgHbV/za4kTMhJ1psofCdxgtUC34kLamaN2aXgjZtCzWAw6zFycqRp8MRAVrtUuGOfaoXy98TB8Oq4bhCAgzsHkpA15waWTFMOo3DNY79wVHUDEy+Xc3Jbn0HHQ+wDlfApveoJvui1Izht1qqqVfefcSP1rIcr8hF9BSwVCZ3wSAWF/crdGFUspwRpWPNb+sGUaVMCv7gw/j59lR1MijflNsSmLh1JyS83owutSVhP28d8J3NYQaYAe5ZzgEfPP6ZRkxd2VE11VStflT3WM3k/M/rd29p+Gzp4mMlXGMlpjzVtaS4MuA01HuUr8n8wGtL6JBaGXRWF3II+l0jFBAxikpQL1ADcwCwlcGKeC0+YAR2D9cHBBKSQ2xAWMk4PM6HqHDIUEhLEQRy+KAz9vXZPpsmACYYhRCyRzWALbAZUyuZnZ7FbCn6qvnvqeS6i21pfeHQi8shLGCqXY6asBbtZ2TEzy0Dy9a4MdjkjWokJrTnjK+r8qGQdaCUSAtEGOjpXyrhnNp5BZeDd9oCFEgS8dGdLaI6PRrwawpjgCEpREozo2q9drzMNjsRseiPQNgcAKWHQ1yHusdd1dnba3ps3RvtbRnbqFD+eLADVqsEo5ouBM64LvcJMcbofZCyAIZOud6KHzRuVGndJrl4ARuOvieKE4UAc/YagYYBdPcq3YR+Ge5oi/KCFVkoEPSrMpbTbBHOTQANDX0Pkagi53ni53cMxB6H4cB8JW3AOiFMBBK5YXtaviugDA4IENM7aPwXQ3gCAi9QI4CL15UKWIUiD3APQ7f0wAic63oALIHujjwXHlL3CIwssAV4vO/CkAPhCgwkXxthOLFQQv0HkVkIGPaKjwG310AjoDQAxWjdPGCc+VZSy0dUHpM7KPw3Qlgz0VGQfSY13jzeWFia0xmymjwbgvF3Algr5mLnc9HAhcHXbRRQI4MJL96Ke5qNWTAYud48YF18dABIKtu06jeeWzhuRHD2KW9p8zqFQCOrFRQ7shsfpsCjgRxhLLFSSEMNxSKLG+4+DMdR7zxPW+C8fb9HN8E4GhnYPbvORqQ27ZRfjuAvccVX3Yeykt+7+cAHHV8b1W+0eCUb73Abz7O+GWQvQq8NyvEt6jam0BeF3MB+R3A/crFiwu2daHW916ArbHGGmusscYaa6yxxhprrLHGGmusscYaa6yxxhpr/PD4H/KEXY2PlwNRAAAAAElFTkSuQmCC",
    ["shuffle"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAD10lEQVR42u1bS2gUQRB9KyqI7CEnIQgmSlBE0Kjswc9BIx6WBRFMopiDEoSQaCAXPcSLH1AkKomReBBEjQc/iOLnIDHBQ4Rk1QiSiyj+I34OCorkYJ4He2Edpntnenp6d2YtaNid6aruev2p6q6aBEmUM01DmVPUAUiLok3TI6p4BYB7AFaK/48AbAIwUS4zYF+e8hC/bwOoLBcAql2e1eqAEFUAhiTPfYMQVQDOADhlAoQoW4F2EyBE3QwGBiEOjlAgEOLiCWqDECdXWAuEhOMwVCGcjPkSQZPC23oG4AGAdyUIRA+APZJ3YwAy/3iMJPNLlv5ogGS9Q0YplB5Fn7P5dfOZ0tSn+ySXRQiEdK6eqcPQegCPAewAcNGQzHoAG4WfXw0gGcqeFXAJuNHOgCPXSfITw6PfJCtz7fndBJMAFgGoKoBrHYBBn2NRB6BXyA+b6gFcc5sBXkuK5AUFyuM+5TXTLqXcNkGdspXklKSR/R5lNFlWvie//YSBS9EMgFsuz8cBLCnAuxxAVrG5/QBwXdT5AmBKUm9tAdt/RPx+A2BUtQnqlgMuSA974HuoGKmDJGcFNHdP8jc8t2IKgBkknzoabyjA06XYpTMGbH1B5U0CADFaHSQPkVxVoO5mRccbbSlvGgCvZQ7JCUnHT3iU0WJC+WIBcFXS8REfMi6bUJ6k9eNwB4AtkndtPuS88nTS03CFwywpxbRt9ymrwuG2Z/2OvEk/wCtlHcGMHF0B0BggNAYAd3U7ZQuAbnFj46T34rbma5yDow0S5QFgdzGVtwHAXACnJe+OAbhZ7PuzsJfADfyN2jppGMAaxDw/YK9Eefo0eaHmB4Rl8lYrTF6rAfnGzGAYyidcDkY56jfUxlETXmBYnmAvgKUuz18bnPolmx+wHUCrwtX9jhLLDzA59atIfpNM/cMSnm0kL5HsJllj8N6/KMfhO5LODEnqtznqfSA5zzYIppTvlHRikuRiCc+YS/1BwxEgK1diGUUHdin4xiQ8x22CEFT5BsW1+LkCvG2KTnfZAiHI2f68osHnJGd7kNOnkDHq435QGwSd0NhCiR3WDY2NAEgp3v8UgdfPwo32Gvqykh/gRs0+R62G5AuLkaFQ8gNy1KS5pBaIKW+L0qZd4QHhhfVr8r8Uy+Ck9fOwgRSZRsOHqVqSZ0n+srEEdJKkPuYlSb0NcWxmAtgAYIXIR0j6jP972gRt3gqXXoZYzPIEfSsfJwC0lI8LANrKxwGAQMpHHYDAykfZCrQA6AuqfJRnwDoTykcZAGP5AVFdAsY+nIy6JxiZ/AD8/3i6ROkPsGUS74lSbn0AAAAASUVORK5CYII=",
    ["skip-back"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACDUlEQVR42u2aP04CQRSHP4iXgMRs6Q1ItBIbPADGyoISGjyAhwBNsLSwtNVEGrAzegIoiYmcQp/NkCjK/kGYeTs7L5mGZSd5v8zvmzdvpyQiFDnKFDyCAEGAIEAQIAgQBMh3RMA98AFMgGaWl0s5L4QawA1Q+fbbJ7ALvG9rBdSMylXHyXeBx6XkFzkdbMsCl8ALcAe8ZV1uG4wB0Itb2alnEpG0oya/Y5Lh/U2MSERGkhwnaecsZ4TNcuxZ9vszUC/iLrDK7/+OnRwkPwDaRawDImCUkPy1rwKk8fs50PFRgCS/z4FjoO8jA5L8PgZawMw3BqT1+9Emk9cigDW/axTAqt+1McC637WsAGd+1yCAU7+7FsC5310yQIXfXawAVX63LYA6v9u0wKHxOzF+bwFDPG2LnyX4fV9D8uHDyBYFuI15VjdsaPgswJPZ0+crnlcMI7o+W2BovD6O+U/P1AjeMmBm9vi43l3b1AqRzxDsmD1fHRds7gJ9jVywvQ2q44KLOkAVF1wWQiq44LoSdM4FDaWwUy5oOQs444K2w5B1Lmg8DVrlgtbjsDUuaO4HpOWC9w2RJC4UoiOUxAUrAvzVtp4q48JWBXgFrvh5JfVCIReyxRqXFWsi0hSRquVLksujG3NRspl2nnBZmnzHggsPJvEpcJo2ecj/dfnwYSQIEAQIAgQBggBBgPXjC/C6GPKoSN/UAAAAAElFTkSuQmCC",
    ["skip-forward"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACC0lEQVR42u2aMU4CQRSGPwyXgMRs6Q1ItBIbPADGysISGziAhxBN8ACWWmoiDdgZPQGWaCKnkLFgCmMW2E125r3ZnUm2gNmFfV/e/7/Jm6kZY6jy2KHiIwKIACKACCACiACyjy4wA36ARyAJHUAtx0KoCXz9g7YAzoFxFTLgIOX+BvAM9IXjaNrsbLkEUNswdwWMhILv2sy8B96A61xPG2OyXidm+5gYY5Icv1nENUt5j1bW54uuAm3gFeh4zIC9lO8SyTKoxRfE1wGSvuAVwO2GuR4w0bxeKALABTBQ5gveJTAEju3CKChfKNIDxsA+MA3JF4o2wTlwFJIvuKoCwfiCyzIYhC+47geo9wUfDRHVvuCzI6TSF3y3xNT5gkRPUJUvSDVF1fiCdFdY3Bc0tMWz+sJhmfcFsvjCWdwYKTGAjtV6e8M9d2UF0Lcab6yZX1iPeHHx53Xh4Ee23K0bU1Y7T/OySSCxNb63pdd45DJ4KQBZ9D6wa4TSmWBWvQ99vVC9SnqXygA1epcAoErvvgGo07tPD1Cpdx8ZoFrvrgGo17tLAEHo3ZUHBKN3VxkQjN59l0F1evdVBoM6PFl0BkxZ9fZ8Bv9BetvdOwApvV8Cyz+fb4B3FxIwW/QuVeIegF1WR3k/8wQP8bB0Lgl8A6dWc0vgSUDvSB6XJ+4LRAARQAQQAUQAEUCpxi8VZVdeIbj0pgAAAABJRU5ErkJggg==",
    ["sliders"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACWUlEQVR42u2bvW4TQRCAP6N0EYrcukGu4AFIilRJg8RPGUPlFvkN3PAApiUNvavELRiJxqmQQHkAUkUEiZZDUcpkKG6RTNgFr3PrvWNmpGvWupmdTzuzu+O5loigWW6hXOoIYAvYAzoaAbwCPgIT4KsDkVRaNcoBW875eTkB7mlZAXc8Y3ctCRqAfABGQAFIhc/nJRLbTW0WzpeAdhHfM5B0cikiHY/NnqSVgc/X0ArYTbzqtjOs9t2YEDhNPJmzDABOYwC8BI4TTWQf+LRi54+dT3/IWuCF78Am8AhYr3AiX5Zw/ukNbV4A09CPa/94eVqDnWpi5wAlAC48Yz80AZh6Eu9rTbdBgDYwBLrATCMAuwwZAANgABoNYM/d+S+BN6yosluXXaBDWcmdh/oWeKJlBWx79D3UFAKtJuYY9Unwb9fhHaAP3E5kO7X+X3IOjIGjmCS4487iqUKjSv1E1ASPFg2BfuLJ9DOs9r7lgAgA48R2xxl8HccehJZJUr0Fc0Dtk+Ay0gMOIwDYOeB/A+BbSleaAHzwOPxOE4BvwDPKtpYrdxN8ruk6bAURA2AADIABSCQD4ICy2amtbRcYUf5fyFy3x6YmAAWwcW3sMRU1bzQhBDY8Y+uWBElfFIXqm6SIbWKKrD1E6w/lgDbwHrjP6trYHlB2py1yy6xMfygEhit0HmdrmEN/CEA3Qzh2c+gPAZhlADDLoj/QLY6IjESkkPRSOFuheSTV34SDkATaZyd2DjAAOgCc4O86VwPgBb9Xmyv93qApRdEOZQvOWdUfW1hVWHsS/AkIfYIHDe6lmwAAAABJRU5ErkJggg==",
    ["snowflake"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACkElEQVR42u1bsW7bMBB9CfIDWj2lQX8gQPsBWTJ4duRf8BKv7ieoq7r4FyyvRocu/oAY7pqhSD8hnroZ1+UMCCopkRRJ2eUdIMAmddS9B5E83p2uiAgpyzUSl6EJGPM1mNwM9NwMwA8An/j/DsAjgPdU3oBFDTz49yKlKXBn2CaLoBBwwQQUAA58FQPomwkRhbhm9K+Utf5K0V/V+ktF/yyEraHegAdF2zOA0kC35HtNxjxbP+C3pv3ZEXzbmNGnwIiINkR0JKJXIpoo7smIaE96qQzbTrLnMZvPmbANR7ZpZIvHhYCNwsBcQ1QbCaay1wDLFfduYhBw1BgaggQb8MS2BSfgtcVgnyTYgie2LTgBkw7DfZDgAp4065F3AkwM6UOCK/jcBUsfJyIECVHB9yXANwnRwfsgwNXALlc4CngbV3gGYMWHkqzRVwGYtuiuAOQOPlrOujqZ8rObkaaC9Wa+PMEiwKva9Qb4mlqFjylwCDBf2wjwua4cQhHQlwQdAb53Fi8EFAG2LdvDkOu2WvjaBcoAJNiIC/jS9zY4FAnBwLv4AbFJCAqeiHDVSI5mnKDoitE/adp/AvhlqaOTtab9I4B7S52TvAH4Ws9ANQl4aWRs/kfZAfisCouPEwB/SsONJTEiU0BNQHKLYPLboDhC4grLYUiOwxIQkZCYWcHDigfMPERvTaLCLiRkbOPKtKAi+bC4JEYkNSbJUUmPS4GElMhIkZSUyfm+io5jqo6Ass/J7pxKZT9o2r8BmLfozfkemzHPslp86wC+i4TtJdUKLwHc1qo0lgC+WOjPAfxp6C9jhMVjSaWIEq8dS2nkixEh4AIJeDNsi54aQ2ofTg5FQD0jDQDfzyU5KmtAavIX8/NBnTp/1FgAAAAASUVORK5CYII=",
    ["swords"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACw0lEQVR42u2boZLbMBCG/+uU3rRHzfoIJcEuL3R1KDxv0FdwadCRoKK4NLx9ghwNO3a01ynOqETgJiPZ3vXuSm6sGRMrknY/eVeblXTjvcc1lze48rIAWABceXnbU1cDWAO4HejjL4DvAH4Zyy4jn/c+9tSeXlyiL43HMeSrY32lTGDNmJE9AGcw8y6MRS1rig+4ZQqnDYGrfFInDSeoBWGK8iwneFl+RN596YEAAJ2R8hTZ2AAQmdk+waQgDCl/Hxmjs4oDuiCAljlwlDcPhLQgqCsv6QSlIZgo3xcIdcxgxwkES83EPlIydLHfpzrZKQgwtv1JaewdBUCtNAtj2p+VxqwpACRmktv+YAkcyp8zp30VIJyDOTSaMkr887JwjGp9Ww2kAUGkT8sBJSGI9WVNvYQ4YRKAEiCcJE0pl/PJESeIAphbnKACYC5xgiqA0uMEEwCzhmCZqy8SgvWGRXEQcuzaSEOY5BRzbV1JQai898eLunN4rwZgFShXBUA4JuoaLQDbC9IuM4RUWWkAWGVybFQIWy0f0GT07k5DeSqAquePSAkQthbLYK51vupxeGzl55IPUFN+DvkAVeXnkA9QVX4O+QD1g1na5wSHdoWHdpX1j+MYHVUr9kvIfk6PuM6LQ7BSPrk9TfT24vmCvsrWe/8SnpYggCMCoC51YyHE5B8NYDPxE3QEEzgwljqOuWwoAPYCTqgOs74bsP8zc52nmuKeAqA1XItPE4IcCoSWAuBuwC4lk5TNxVewVXDKx6ATyQlWFqHoq7EaSianJ1MVU77iLoNDEFrDOwIccz0O5S5vRlybqwAcAHyM1P0B8D7zrZcXAO8i7x8BfAbwPPWk6HPo6HFGV4FGKU85KpuC8FCAsg9c5QGMMoHX5Q7AVwAfAPwsBAAAbAB8AvAE4BuA32MbUgEs9wYXAAuABcB/Vf4BUFrRqcmuURcAAAAASUVORK5CYII=",
    ["trash"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAB6UlEQVR42u2bMW4CMRBFHwjKNKm4AzeIKMgJSJN0FCBRECUn4BjQIaWhI004QVLlBrkDFU2gQ5kUuIp2yXrXZlfwR3IDYjx+tmcGyb9mZlyy1blwa5wI8g3QAmoZf2PAGvgEfqJGZ2axRsvMpma2tfy2dT5aseKsRcoBPeAFuA7kbwMMgVXoQGMA6AFvkQ7sXWgIoQG0gK+AO590EtouP1SyCkwiLh7ne1LVMlgHBinfPQJNVwWyjKb7TZINgsYdMKN2UjL5uIDPcYrPTqi464Hvf5LNC/ice85V6hVIa3L2BXzuPedSKxyyFe4CfeCq4BzLCHHfu5HFvoEF8OHTB3SB9zPb7NskCGlXoH+Gp72vHOABYHGGa134/hdISoJJiee15IX9F1OuJJg20TJmTc7bzCZ89pB1Y5QDBEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAAOP4SA04ju8FzbosBIO2N/qhEACPPWAu9Fq8f0f+MzawRUX/0dzSOvCTfulijaIamwFPFr/UMeCaSZCa2JIZTS2p8q8Cag3qrqjb01RPlKYMrDuqtTcV2PpeiLG8fsHJHbQbsSlz4zsXQziunCyGbyyONJcDr0CDS2prU4xduv01nw7X0epptAAAAAElFTkSuQmCC",
    ["user"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADdElEQVR42u2aS0iUURTHfyO5SKZQEsJFWAqRoBBR0AsiKBIydy5s4WNVUIsCIcStES2kFgbusnQjPXYFURCZ2EiWbdIQpEJKRkpRfBCCp4V3EcO9n/PN95y8Bwb0zD3/c+5/vjlz7jk3ISJsZSlgi4slwBKwxWVbBD6PAMeA/UCp0v0CJoF3wPv/kYAi4DrQClRusnYKuA/cAVYCj0xEgn61ikha3Eta2QYaX9Cb7xbv0h1kjIkAC6EHQJNPWA+B5nzKAbey2PxH4Lv6uxw45LC2CfgJtOdDDqh1eJyXRaRdRHZr7Har95Yd7GvzIQekDMG/FZGKLOwr1FqdpOJOQL0h8A8iknSBk1Q2Oqn3M2a/K8GLBv0VYMkFzpKyceMjFjlgXvOJ9XnA69Pgzcf1CagCijX6Rx4wdbbFylfsDkPlBv2IB8wRl74iJWCHQZ/2gJl26StSAv4Y9EkPmEmXviIlYMagr/aAWe3SV6QEfDbo6zxg1rn0FSkBK8CgRn8px69BUtlmyqCffQK/C6EnGl0p0JUDVtc/HaPNfMSmECoyFEMiIp0ucDoNGPPKR6wPQ20Op7mnIlLjYFuj1pikLV8aIi+BMw7vvwDeAN/U/3uBU8A5B5tXwFm/Aw2KgD3A6ywaoNnKFHAamM6XucA0cAEY9wFrXGFNk2eDkQngBDDgAWNAYUzkc1scEWlw6BSZOj8NYcSWCHk8fhI4DxwHDmRMhr4Aw8AzYCisgBL2fgB2OmwJsARg7wf4KYeBo2zM/3cBhR7x1oDfbNwfSAGjcSRgO3ANaFEbD1ImgV7gLrAah0KoWURmJHyZUb4jLYS6MU9wwpJ7wNUoCqFeAprZk9tdhJYwc8DNLDb/SZ331zxurlD1Cw46rGkGfgAdYeQAp/n/qoh0iEhZAAeXMoW96uf9gVwCGTY4HxKRyhBOcJXKl06GgybANP8fE5GdIR2tUb7G/Lg/4LYSbMQ8/18MMektOvz6NAaZA+Y0jPeH+Mlnvvo18cwF9QRUASUa/eMIf/50vkvc3B8o8GH+n4qQgJTX+wMFPoyqZyMkYNbrSN4NAQmDfj1CAtZdxmr7AZYAS4AlIGcCljW6hRjsYSHLWD0T8FzTj+uJAQGZMYyqWANpiJQAN4B9bIy/e2LyJF9mY3z+FbgNzNvRmE2ClgBLgCUgC/kL/j/G0XFRPfcAAAAASUVORK5CYII=",
}

local ASSET_TAG = "f4fd9b37"
local SHADOW_SIZE, SHADOW_PAD = 160, 48

-- images
-- the pngs in 01b_assets go to the workspace folder once and load through getcustomasset.
-- without file access everything falls back to the frame-built shapes below
local Images = {}
do
    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for k = 1, 64 do lookup[B64:byte(k)] = k - 1 end

    local function unbase64(str)
        local out = table.create(math.ceil(#str / 4))
        for k = 1, #str, 4 do
            local a, b, c, d = str:byte(k, k + 3)
            local v = lookup[a] * 262144 + lookup[b] * 4096 + (lookup[c] or 0) * 64 + (lookup[d] or 0)
            local x, y, z = math.floor(v / 65536), math.floor(v / 256) % 256, v % 256
            if d == 61 then
                out[#out + 1] = c == 61 and string.char(x) or string.char(x, y)
            else
                out[#out + 1] = string.char(x, y, z)
            end
        end
        return table.concat(out)
    end

    -- some executors write files as utf-8 text, which mangles png bytes into a blank image.
    -- reading the file back and checking its length catches that, and the icon falls through to the raster
    if canFile and getasset then
        local dir = Library.Folder .. "/assets/" .. ASSET_TAG
        ensureFolder(dir)
        for name, data in pairs(ASSET_PNG) do
            local path = dir .. "/" .. name .. ".png"
            pcall(function()
                local bytes = unbase64(data)
                if not isfile(path) or #readfile(path) ~= #bytes then writefile(path, bytes) end
                if #readfile(path) == #bytes then Images[name] = getasset(path) end
            end)
        end
    end
end

local function image(parent, name, props)
    local picture = Images[name]
    if typeof(picture) == "Content" then props.ImageContent = picture else props.Image = picture end
    props.BackgroundTransparency = 1
    props.BorderSizePixel = 0
    props.ScaleType = props.ScaleType or Enum.ScaleType.Stretch
    props.Parent = parent
    return new("ImageLabel", props)
end

-- strokes
local function segment(parent, a, b, width, key, z, transparency)
    local d = b - a
    local f = fill(parent, key, {
        BackgroundTransparency = transparency,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
        Size = UDim2.fromOffset(d.Magnitude + width, width),
        Rotation = math.deg(math.atan2(d.Y, d.X)),
        ZIndex = z,
    })
    corner(f, FULL)
    return f
end

local function ring(parent, center, radius, width, key, z)
    local size = radius * 2 - width
    local f = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(center.X, center.Y),
        Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = parent,
    })
    corner(f, FULL)
    return f, stroke(f, key, width)
end

-- svg paths. fine is for the raster, frames want as few points as they can get
local function parsePath(src, fine)
    local CURVE_STEPS, ARC_STEP = fine and 24 or 8, fine and 0.08 or 0.45
    local shapes, cur, start, shape = {}, Vector2.zero, Vector2.zero, nil
    local i, n = 1, #src

    local function skip()
        while i <= n and src:sub(i, i):match("[%s,]") do i += 1 end
        return i <= n
    end

    -- ".5.5" is two numbers, so a second dot ends the first one
    local function number()
        skip()
        local s = i
        if src:sub(i, i):match("[%-%+]") then i += 1 end
        local dot = false
        while i <= n do
            local c = src:sub(i, i)
            if c:match("%d") then
                i += 1
            elseif c == "." and not dot then
                dot = true
                i += 1
            else
                break
            end
        end
        return tonumber(src:sub(s, i - 1)) or 0
    end

    local function flag()
        skip()
        local c = src:sub(i, i)
        i += 1
        return c == "1"
    end

    local function lineTo(p)
        table.insert(shape.points, p)
        cur = p
    end

    local function cubic(c1, c2, e)
        local a = cur
        for k = 1, CURVE_STEPS do
            local t = k / CURVE_STEPS
            local u = 1 - t
            lineTo(a * (u * u * u) + c1 * (3 * u * u * t) + c2 * (3 * u * t * t) + e * (t * t * t))
        end
    end

    local function arc(rx, ry, rotation, large, sweep, e)
        local a = cur
        local phi = math.rad(rotation)
        local cp, sp = math.cos(phi), math.sin(phi)
        local dx, dy = (a.X - e.X) / 2, (a.Y - e.Y) / 2
        local x1, y1 = cp * dx + sp * dy, -sp * dx + cp * dy
        rx, ry = math.abs(rx), math.abs(ry)
        local lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 then
            rx *= math.sqrt(lambda)
            ry *= math.sqrt(lambda)
        end
        local num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        local den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        local k = math.sqrt(math.max(num / den, 0)) * (large == sweep and -1 or 1)
        local cx1, cy1 = k * rx * y1 / ry, -k * ry * x1 / rx
        local cx = cp * cx1 - sp * cy1 + (a.X + e.X) / 2
        local cy = sp * cx1 + cp * cy1 + (a.Y + e.Y) / 2

        local function angle(ux, uy, vx, vy)
            local d = (ux * vx + uy * vy) / (math.sqrt(ux * ux + uy * uy) * math.sqrt(vx * vx + vy * vy))
            local s = (ux * vy - uy * vx) < 0 and -1 or 1
            return s * math.acos(math.clamp(d, -1, 1))
        end
        local t1 = angle(1, 0, (x1 - cx1) / rx, (y1 - cy1) / ry)
        local dt = angle((x1 - cx1) / rx, (y1 - cy1) / ry, (-x1 - cx1) / rx, (-y1 - cy1) / ry)
        if not sweep and dt > 0 then dt -= 2 * math.pi end
        if sweep and dt < 0 then dt += 2 * math.pi end

        local steps = math.max(1, math.ceil(math.abs(dt) / ARC_STEP))
        for s = 1, steps do
            local t = t1 + dt * s / steps
            lineTo(Vector2.new(
                cx + cp * rx * math.cos(t) - sp * ry * math.sin(t),
                cy + sp * rx * math.cos(t) + cp * ry * math.sin(t)))
        end
        cur = e
    end

    local command
    while skip() do
        local c = src:sub(i, i)
        if c:match("%a") then
            command = c
            i += 1
        elseif command == "M" then
            command = "L"
        elseif command == "m" then
            command = "l"
        end
        local rel = command:match("%l") ~= nil
        local o = rel and cur or Vector2.zero
        local up = command:upper()
        if up == "M" then
            local x, y = number(), number()
            cur = o + Vector2.new(x, y)
            start = cur
            shape = { points = { cur } }
            table.insert(shapes, shape)
        elseif up == "L" then
            local x, y = number(), number()
            lineTo(o + Vector2.new(x, y))
        elseif up == "H" then
            lineTo(Vector2.new(o.X + number(), cur.Y))
        elseif up == "V" then
            lineTo(Vector2.new(cur.X, o.Y + number()))
        elseif up == "C" then
            local c1 = o + Vector2.new(number(), number())
            local c2 = o + Vector2.new(number(), number())
            cubic(c1, c2, o + Vector2.new(number(), number()))
        elseif up == "A" then
            local rx, ry, rot = number(), number(), number()
            local large, sweep = flag(), flag()
            arc(rx, ry, rot, large, sweep, o + Vector2.new(number(), number()))
        elseif up == "Z" then
            shape.closed = true
            cur = start
        elseif up == "O" then
            table.insert(shapes, { circle = Vector2.new(number(), number()), radius = number() })
        else
            i += 1
        end
    end
    return shapes
end

-- drop points that sit on a straight run, fewer frames per icon
local function simplify(points, tolerance)
    if #points < 3 then return points end
    local keep = { [1] = true, [#points] = true }
    local function walk(a, b)
        local pa, pb = points[a], points[b]
        local d = pb - pa
        local len = d.Magnitude
        local best, index = 0, nil
        for k = a + 1, b - 1 do
            local p = points[k]
            local dist = len > 1e-6 and math.abs(d.X * (pa.Y - p.Y) - d.Y * (pa.X - p.X)) / len or (p - pa).Magnitude
            if dist > best then best, index = dist, k end
        end
        if index and best > tolerance then
            keep[index] = true
            walk(a, index)
            walk(index, b)
        end
    end
    walk(1, #points)
    local out = {}
    for k = 1, #points do
        if keep[k] then table.insert(out, points[k]) end
    end
    return out
end

-- icons (paths from lucide, ISC licence; "O cx cy r" is a circle)
local ICONS = {
    crosshair = "O12 12 10 M22 12h-4 M6 12H2 M12 6V2 M12 22v-4",
    eye = "M2.062 12.348a1 1 0 0 1 0-.696 10.75 10.75 0 0 1 19.876 0 1 1 0 0 1 0 .696 10.75 10.75 0 0 1-19.876 0 O12 12 3",
    globe = "O12 12 10 M12 2a14.5 14.5 0 0 0 0 20 14.5 14.5 0 0 0 0-20 M2 12h20",
    layers = "M12.83 2.18a2 2 0 0 0-1.66 0L2.6 6.08a1 1 0 0 0 0 1.83l8.58 3.91a2 2 0 0 0 1.66 0l8.58-3.9a1 1 0 0 0 0-1.83z "
        .. "M2 12a1 1 0 0 0 .58.91l8.6 3.91a2 2 0 0 0 1.65 0l8.58-3.9A1 1 0 0 0 22 12 "
        .. "M2 17a1 1 0 0 0 .58.91l8.6 3.91a2 2 0 0 0 1.65 0l8.58-3.9A1 1 0 0 0 22 17",
    folder = "M20 20a2 2 0 0 0 2-2V8a2 2 0 0 0-2-2h-7.9a2 2 0 0 1-1.69-.9L9.6 3.9A2 2 0 0 0 7.93 3H4"
        .. "a2 2 0 0 0-2 2v13a2 2 0 0 0 2 2Z",
    settings = "M9.671 4.136a2.34 2.34 0 0 1 4.659 0 2.34 2.34 0 0 0 3.319 1.915 2.34 2.34 0 0 1 2.33 4.033"
        .. " 2.34 2.34 0 0 0 0 3.831 2.34 2.34 0 0 1-2.33 4.033 2.34 2.34 0 0 0-3.319 1.915"
        .. " 2.34 2.34 0 0 1-4.659 0 2.34 2.34 0 0 0-3.32-1.915 2.34 2.34 0 0 1-2.33-4.033"
        .. " 2.34 2.34 0 0 0 0-3.831A2.34 2.34 0 0 1 6.35 6.051a2.34 2.34 0 0 0 3.319-1.915 O12 12 3",
    music = "M9 18V5l12-2v13 O6 18 3 O18 16 3",
    bell = "M10.268 21a2 2 0 0 0 3.464 0 M3.262 15.326A1 1 0 0 0 4 17h16a1 1 0 0 0 .74-1.673"
        .. "C19.41 13.956 18 12.499 18 8A6 6 0 0 0 6 8c0 4.499-1.411 5.956-2.738 7.326",
    swords = "M14.5 17.5 3 6V3h3l11.5 11.5 M13 19l6-6 M16 16l4 4 M19 21l2-2 M14.5 6.5 18 3h3v3l-3.5 3.5"
        .. " M5 14l4 4 M7 17l-3 3 M3 19l2 2",
    flame = "M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5"
        .. " 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z",
    keyboard = "M10 8h.01 M12 12h.01 M14 8h.01 M16 12h.01 M18 8h.01 M6 8h.01 M7 16h10 M8 12h.01"
        .. " M4 4h16a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z",
    play = "M5 5a2 2 0 0 1 3.008-1.728l11.997 6.998a2 2 0 0 1 .003 3.458l-12 7A2 2 0 0 1 5 19z",
    pause = "M15 4h2a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1h-2a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1z"
        .. " M7 4h2a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1z",
    ["skip-back"] = "M19 20 9 12l10-8z M5 19V5",
    ["skip-forward"] = "M5 4l10 8-10 8z M19 5v14",
    shuffle = "M18 14l4 4-4 4 M18 2l4 4-4 4 M2 18h1.973a4 4 0 0 0 3.3-1.7l5.454-7.6a4 4 0 0 1 3.3-1.7H22"
        .. " M2 6h1.972a4 4 0 0 1 3.6 2.2 M22 18h-6.041a4 4 0 0 1-3.3-1.8l-.359-.45",
    ["repeat"] = "M17 2l4 4-4 4 M3 11v-1a4 4 0 0 1 4-4h14 M7 22l-4-4 4-4 M21 13v1a4 4 0 0 1-4 4H3",
    ["repeat-1"] = "M17 2l4 4-4 4 M3 11v-1a4 4 0 0 1 4-4h14 M7 22l-4-4 4-4 M21 13v1a4 4 0 0 1-4 4H3 M11 10h1v4",
    search = "O11 11 8 M21 21l-4.3-4.3",
    link = "M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"
        .. " M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71",
    radio = "M4.9 19.1C1 15.2 1 8.8 4.9 4.9 M7.8 16.2c-2.3-2.3-2.3-6.1 0-8.5 O12 12 2"
        .. " M16.2 7.8c2.3 2.3 2.3 6.1 0 8.5 M19.1 4.9C23 8.8 23 15.1 19.1 19",
    sliders = "M21 4h-7 M10 4H3 M21 12h-9 M8 12H3 M21 20h-5 M12 20H3 M14 2v4 M8 10v4 M16 18v4",
    save = "M15.2 3a2 2 0 0 1 1.4.6l3.8 3.8a2 2 0 0 1 .6 1.4V19a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5"
        .. "a2 2 0 0 1 2-2z M17 21v-7a1 1 0 0 0-1-1H8a1 1 0 0 0-1 1v7 M7 3v4a1 1 0 0 0 1 1h7",
    download = "M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4 M7 10l5 5 5-5 M12 15V3",
    trash = "M3 6h18 M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6 M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2",
    refresh = "M3 12a9 9 0 0 1 9-9 9.75 9.75 0 0 1 6.74 2.74L21 8 M21 3v5h-5 "
        .. "M21 12a9 9 0 0 1-9 9 9.75 9.75 0 0 1-6.74-2.74L3 16 M8 16H3v5",
    ["folder-open"] = "M6 14l1.5-2.9A2 2 0 0 1 9.24 10H20a2 2 0 0 1 1.94 2.5l-1.54 6a2 2 0 0 1-1.95 1.5H4"
        .. "a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h3.9a2 2 0 0 1 1.69.9l.81 1.2a2 2 0 0 0 1.67.9H18a2 2 0 0 1 2 2v2",
    power = "M12 2v10 M18.4 6.6a9 9 0 1 1-12.77.04",
    ["chevron-down"] = "M6 9l6 6 6-6",
    check = "M20 6 9 17l-5-5",
    pin = "M12 17v5 M9 10.76a2 2 0 0 1-1.11 1.79l-1.78.9A2 2 0 0 0 5 15.24V16a1 1 0 0 0 1 1h12"
        .. "a1 1 0 0 0 1-1v-.76a2 2 0 0 0-1.11-1.79l-1.78-.9A2 2 0 0 1 15 10.76V7a1 1 0 0 1 1-1"
        .. " 2 2 0 0 0 0-4H8a2 2 0 0 0 0 4 1 1 0 0 1 1 1z",
    user = "M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2 O12 7 4",
    snowflake = "M12 2v20 M2 12h20 M5.5 5.5l13 13 M18.5 5.5l-13 13 M9 4l3 3 3-3 M9 20l3-3 3 3 M4 9l3 3-3 3 M20 9l-3 3 3 3",
    candycane = "M10.8 5l2.111 4.223 M17.75 7 15 2.1 M4.874 14.647l2.12 4.24 M5.7 21a2 2 0 0 1-3.5-2l8.6-14a6 6 0 0 1 10.4 6 2 2 0 1 1-3.464-2 2 2 0 1 0-3.464-2z M7.906 9.712l2.005 4.411",
    gift = "M20 12v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-8 M2 7h20v5H2z M12 22V7 M12 7H7.5a2.5 2.5 0 0 1 0-5C11 2 12 7 12 7z M12 7h4.5a2.5 2.5 0 0 0 0-5C13 2 12 7 12 7z",
    cat = "M12 5c.67 0 1.35.09 2 .26 1.78-2 5.03-2.84 6.42-2.26 1.4.58-.42 7-.42 7 .57 1.07 1 2.24 1 3.44"
        .. "C21 17.9 16.97 21 12 21C7.03 21 3 18 3 13.44c0-1.25.5-2.4 1-3.44 0 0-1.89-6.42-.5-7"
        .. " 1.39-.58 4.72.23 6.5 2.23A9.04 9.04 0 0 1 12 5Z M8 14v.5 M16 14v.5 M11.25 16.25h1.5L12 17l-.75-.75Z",
}
Library.Icons = ICONS

local parsed = {}
local function iconShapes(name)
    if not parsed[name] then
        local shapes = parsePath(ICONS[name] or ICONS.crosshair)
        for _, s in ipairs(shapes) do
            if s.points then s.points = simplify(s.points, 0.3) end
        end
        parsed[name] = shapes
    end
    return parsed[name]
end

-- no usable png: the path is rasterised at runtime into an EditableImage with the same coverage maths
-- as tools/assets.py, so the icon stays anti-aliased. each segment only walks its own bounding box
local rasterIcon
do
    local RASTER_PX = 48
    local AssetService = service("AssetService")
    local made = {}

    local function render(name, width)
        local px, k = RASTER_PX, RASTER_PX / 24
        local half = width * k / 2
        local cover = buffer.create(px * px * 4)

        local function plot(minX, minY, maxX, maxY, distance)
            local x0, y0 = math.max(math.floor(minX - half - 1), 0), math.max(math.floor(minY - half - 1), 0)
            local x1, y1 = math.min(math.ceil(maxX + half + 1), px - 1), math.min(math.ceil(maxY + half + 1), px - 1)
            for y = y0, y1 do
                for x = x0, x1 do
                    local c = math.clamp(half - distance(x + 0.5, y + 0.5) + 0.5, 0, 1)
                    local at = (y * px + x) * 4
                    if c > buffer.readf32(cover, at) then buffer.writef32(cover, at, c) end
                end
            end
        end

        for _, s in ipairs(parsePath(ICONS[name] or ICONS.crosshair, true)) do
            if s.circle then
                local cx, cy, r = s.circle.X * k, s.circle.Y * k, s.radius * k
                plot(cx - r, cy - r, cx + r, cy + r, function(x, y)
                    return math.abs(math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2) - r)
                end)
            else
                local pts = s.points
                local count = #pts
                for p = 1, s.closed and count or count - 1 do
                    local a, b = pts[p] * k, pts[p % count + 1] * k
                    local dx, dy = b.X - a.X, b.Y - a.Y
                    local len2 = dx * dx + dy * dy
                    plot(math.min(a.X, b.X), math.min(a.Y, b.Y), math.max(a.X, b.X), math.max(a.Y, b.Y), function(x, y)
                        local t = len2 > 1e-9 and math.clamp(((x - a.X) * dx + (y - a.Y) * dy) / len2, 0, 1) or 0
                        local qx, qy = a.X + dx * t - x, a.Y + dy * t - y
                        return math.sqrt(qx * qx + qy * qy)
                    end)
                end
            end
        end

        -- white rgba, the theme colour comes from ImageColor3 like the pngs
        local pixels = buffer.create(px * px * 4)
        for i = 0, px * px - 1 do
            buffer.writeu32(pixels, i * 4, 0x00FFFFFF + math.floor(buffer.readf32(cover, i * 4) * 255 + 0.5) * 0x1000000)
        end
        local canvas = AssetService:CreateEditableImage({ Size = Vector2.new(px, px) })
        canvas:WritePixelsBuffer(Vector2.zero, Vector2.new(px, px), pixels)
        return Content.fromObject(canvas)
    end

    function rasterIcon(name, width)
        local key = name .. "@" .. width
        if made[key] == nil then
            local ok, content = pcall(render, name, width)
            made[key] = ok and content or false
        end
        return made[key] or nil
    end
end

-- an icon is a size x size image (png, or the runtime raster), or frame-built stroke pieces when neither loads.
-- colour is a theme key or a function of the theme
local function icon(parent, name, size, key, width, z)
    local variant = width and width ~= 2 and (name .. "@" .. width) or name
    if not (Images[variant] or Images[name]) then Images[variant] = rasterIcon(name, width or 2) end
    local picture = Images[variant] or (variant ~= name and Images[name])
    if picture then
        local img = image(parent, Images[variant] and variant or name, { Size = UDim2.fromOffset(size, size), ZIndex = z })
        paint(img, "ImageColor3", key)
        local obj = { Frame = img }
        function obj:SetColor(newKey) paint(img, "ImageColor3", newKey) end
        function obj:SetTransparency(t, time) tween(img, { ImageTransparency = t }, time or 0) end
        return obj
    end

    local holder = frame({ Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = parent })
    local k = size / 24
    local w = (width or 2) * k
    local parts = {}
    for _, s in ipairs(iconShapes(name)) do
        if s.circle then
            local f, st = ring(holder, s.circle * k, s.radius * k, w, key, z)
            table.insert(parts, { stroke = st, frame = f })
        else
            local pts = s.points
            for p = 1, #pts - 1 do
                table.insert(parts, { frame = segment(holder, pts[p] * k, pts[p + 1] * k, w, key, z) })
            end
            if s.closed and (pts[#pts] - pts[1]).Magnitude > 0.01 then
                table.insert(parts, { frame = segment(holder, pts[#pts] * k, pts[1] * k, w, key, z) })
            end
        end
    end

    local obj = { Frame = holder }
    function obj:SetColor(newKey)
        for _, p in ipairs(parts) do
            if p.stroke then paint(p.stroke, "Color", newKey) else paint(p.frame, "BackgroundColor3", newKey) end
        end
    end
    function obj:SetTransparency(t, time)
        for _, p in ipairs(parts) do
            if p.stroke then
                tween(p.stroke, { Transparency = t }, time or 0)
            else
                tween(p.frame, { BackgroundTransparency = t }, time or 0)
            end
        end
    end
    return obj
end

-- soft accent glow: rasterised into one EditableImage when supported, with coarse strips as fallback
local function glow(parent, rect, center, sigma, strength, z, cornerRadius)
    local x0, y0, x1, y1 = rect[1], rect[2], rect[3], rect[4]
    local w, h = math.max(x1 - x0, 1), math.max(y1 - y0, 1)
    local okImg, single = pcall(function()
        local gw = math.clamp(math.floor(w / 3), 24, 96)
        local gh = math.clamp(math.floor(h / 2), 16, 48)
        local pixels = buffer.create(gw * gh * 4)
        local inv2sx = 1 / (2 * sigma.X * sigma.X)
        local inv2sy = 1 / (2 * sigma.Y * sigma.Y)
        for py = 0, gh - 1 do
            local y = y0 + (py + 0.5) * (h / gh)
            local gy = math.exp(-((y - center.Y) ^ 2) * inv2sy)
            local left = x0
            if cornerRadius and y < cornerRadius then
                local dy = cornerRadius - y
                left = x0 + cornerRadius - math.sqrt(math.max(cornerRadius ^ 2 - dy * dy, 0))
            end
            for px = 0, gw - 1 do
                local x = x0 + (px + 0.5) * (w / gw)
                local alpha = 0
                if x >= left then
                    alpha = math.clamp(strength * gy * math.exp(-((x - center.X) ^ 2) * inv2sx), 0, 1)
                end
                buffer.writeu32(pixels, (py * gw + px) * 4, 0x00FFFFFF + math.floor(alpha * 255 + 0.5) * 0x1000000)
            end
        end
        local canvas = service("AssetService"):CreateEditableImage({ Size = Vector2.new(gw, gh) })
        canvas:WritePixelsBuffer(Vector2.zero, Vector2.new(gw, gh), pixels)
        local img = new("ImageLabel", {
            Position = UDim2.fromOffset(x0, y0), Size = UDim2.fromOffset(w, h),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            ImageContent = Content.fromObject(canvas), ScaleType = Enum.ScaleType.Stretch,
            ZIndex = z, Parent = parent,
        })
        paint(img, "ImageColor3", "Accent")
        return img
    end)
    if okImg and single then return { single } end

    local rows = {}
    local step = 8
    for y = y0, y1 - 1, step do
        local yc = y + step / 2
        local gy = math.exp(-((yc - center.Y) ^ 2) / (2 * sigma.Y ^ 2))
        if strength * gy > 0.004 then
            local left = x0
            if cornerRadius and yc < cornerRadius then
                local dy = cornerRadius - yc
                left = x0 + cornerRadius - math.sqrt(math.max(cornerRadius ^ 2 - dy * dy, 0))
            end
            local width = x1 - left
            local keys = {}
            for k = 0, 8 do
                local t = k / 8
                local x = left + width * t
                local gx = math.exp(-((x - center.X) ^ 2) / (2 * sigma.X ^ 2))
                table.insert(keys, NumberSequenceKeypoint.new(t, 1 - gx))
            end
            local row = fill(parent, "Accent", {
                Position = UDim2.fromOffset(left, y), Size = UDim2.fromOffset(width, step),
                BackgroundTransparency = 1 - strength * gy, ZIndex = z,
            })
            new("UIGradient", { Transparency = NumberSequence.new(keys), Parent = row })
            table.insert(rows, row)
        end
    end
    return rows
end

-- checker behind colours so transparency reads. corner cells stay light so a rounded base keeps its shape
local function checker(parent, size, cell, z, radius)
    local base = new("Frame", {
        Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = rgb(205, 205, 205), BorderSizePixel = 0,
        ZIndex = z, Parent = parent,
    })
    if radius then corner(base, radius) end
    local cols, rows = math.ceil(size.X / cell), math.ceil(size.Y / cell)
    for cy = 0, rows - 1 do
        for cx = 0, cols - 1 do
            local sideX, sideY = cx == 0 or cx == cols - 1, cy == 0 or cy == rows - 1
            if (cx + cy) % 2 == 1 and not (radius and sideX and sideY) then
                new("Frame", {
                    Position = UDim2.fromOffset(cx * cell, cy * cell),
                    Size = UDim2.fromOffset(math.min(cell, size.X - cx * cell), math.min(cell, size.Y - cy * cell)),
                    BackgroundColor3 = rgb(155, 155, 155), BorderSizePixel = 0, ZIndex = z, Parent = base,
                })
            end
        end
    end
    return base
end

Library.Util.icon = icon

-- popups
-- a stack, so a popup opened from inside another one (a picker in a gear panel) keeps its parent open
local Popup = { stack = {}, current = nil }

local function isOpen(wrap)
    for _, p in ipairs(Popup.stack) do
        if p.frame == wrap then return true end
    end
    return false
end

local function closePopup(all)
    repeat
        local cur = table.remove(Popup.stack)
        if not cur then break end
        Popup.current = Popup.stack[#Popup.stack]
        if cur.onClose then pcall(cur.onClose) end
        local wrap = cur.frame
        local tw = tween(wrap, { Size = UDim2.fromOffset(wrap.Size.X.Offset, 0) }, Motion.Fast)
        if tw then
            tw.Completed:Connect(function() if not isOpen(wrap) then wrap.Visible = false end end)
        else
            wrap.Visible = false
        end
    until not all
end

local function placePopup(wrap, anchor, w, h, gap, alignRight)
    gap = gap or 4
    local a = toUnits(TopGui, anchor.AbsolutePosition)
    local as = anchor.AbsoluteSize / pxScale()
    local view = viewUnits(TopGui)
    local x = alignRight and (a.X + as.X - w) or a.X
    local y = a.Y + as.Y + gap
    if y + h > view.Y - 8 then y = a.Y - gap - h end
    x = math.clamp(x, 8, math.max(8, view.X - w - 8))
    y = math.clamp(y, 8, math.max(8, view.Y - h - 8))
    wrap.Position = UDim2.fromOffset(x, y)
end

local function openPopup(wrap, owner, height, onClose)
    while Popup.current and not owner:IsDescendantOf(Popup.current.frame) do closePopup() end
    Popup.current = { frame = wrap, owner = owner, onClose = onClose }
    table.insert(Popup.stack, Popup.current)
    wrap.Visible = true
    wrap.Size = UDim2.fromOffset(wrap.Size.X.Offset, 0)
    tween(wrap, { Size = UDim2.fromOffset(wrap.Size.X.Offset, height) }, Motion.Base)
end

local function popupOwnedBy(owner)
    return Popup.current ~= nil and Popup.current.owner == owner
end

local function shell(width)
    local wrap = frame({
        Size = UDim2.fromOffset(width, 0), ClipsDescendants = true, ZIndex = 50, Visible = false,
        Parent = TopGui,
    })
    -- popups live on the top gui and frames don't stop clicks, so without this button a click in
    -- a popup also lands on whatever row is underneath it in the window
    hit(wrap, { ZIndex = 50 })
    local edge, face = bordered(wrap, {
        Size = UDim2.fromScale(1, 1), ZIndex = 50,
    }, "Panel", "PanelBorder", 6)
    return wrap, face, edge
end

connect(UserInputService.InputBegan, function(input)
    if not isClick(input) and input.UserInputType ~= Enum.UserInputType.MouseButton2 then return end
    local p = pointer(input)
    while Popup.current and not inside(Popup.current.frame, p) and not inside(Popup.current.owner, p) do
        closePopup()
    end
end)

-- dropdown list
local ITEM_H = 26
local MAX_ITEMS = 8

-- opts: Selected(v), Pick(v), KeepOpen, Width, AlignRight, OnClose
local function openList(owner, anchor, values, opts)
    local isSelected, onPick = opts.Selected, opts.Pick
    local width = opts.Width or anchor.AbsoluteSize.X / pxScale()
    local shown = math.min(#values, MAX_ITEMS)
    local height = shown * ITEM_H + 8
    local wrap, face = shell(width)
    local scroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 1, -8), BackgroundTransparency = 1, BorderSizePixel = 0,
        CanvasSize = UDim2.fromOffset(0, #values * ITEM_H), ScrollBarThickness = #values > MAX_ITEMS and 2 or 0,
        ScrollBarImageColor3 = Theme.FieldBorder, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 51, Parent = face,
    })
    local pill = new("Frame", {
        Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, ITEM_H), BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 51, Parent = scroll,
    })
    corner(pill, 4)

    local items = {}
    local function refresh()
        for _, item in ipairs(items) do
            local on = isSelected(item.value)
            paint(item.label, "TextColor3", on and "Accent" or "Text")
            item.check:SetTransparency(on and 0 or 1, Motion.Fast)
        end
    end

    for i, value in ipairs(values) do
        local y = (i - 1) * ITEM_H
        local button = hit(scroll, {
            Position = UDim2.fromOffset(4, y), Size = UDim2.new(1, -8, 0, ITEM_H), ZIndex = 52,
        })
        local label = text({
            Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -36, 1, 0), Text = tostring(value),
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 53, Parent = button,
        })
        local check = icon(button, "check", 12, "Accent", 2.4, 53)
        check.Frame.AnchorPoint = Vector2.new(1, 0.5)
        check.Frame.Position = UDim2.new(1, -5, 0.5, 0)
        table.insert(items, { value = value, label = label, check = check })

        button.MouseEnter:Connect(function()
            tween(pill, { Position = UDim2.fromOffset(4, y), BackgroundTransparency = 0.96 }, Motion.Fast)
        end)
        button.MouseLeave:Connect(function()
            tween(pill, { BackgroundTransparency = 1 }, Motion.Fast)
        end)
        button.MouseButton1Click:Connect(function()
            onPick(value)
            if opts.KeepOpen then refresh() else closePopup() end
        end)
    end
    refresh()

    placePopup(wrap, anchor, width, height, 4, opts.AlignRight)
    openPopup(wrap, owner, height, function()
        if opts.OnClose then opts.OnClose() end
        task.delay(0.3, function() if not isOpen(wrap) then destroy(wrap) end end)
    end)
    return refresh
end

-- colour picker
local PICK_W, PICK_INNER, SV_H, BAR_H = 196, 172, 110, 8

local function pickerKnob(parent, z)
    local k = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(6, 14),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z, Parent = parent,
    })
    corner(k, FULL)
    new("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.55, Parent = k })
    return k
end

local function openPicker(owner, anchor, get, set, allowAlpha)
    local colour, alpha = get()
    local h, s, v = colour:ToHSV()
    local wrap, face = shell(PICK_W)

    -- saturation / value
    local sv = new("Frame", {
        Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(PICK_INNER, SV_H),
        BackgroundColor3 = Color3.fromHSV(h, 1, 1), BorderSizePixel = 0, ZIndex = 51, Parent = face,
    })
    corner(sv, 4)
    for _, layer in ipairs({ { Color3.new(1, 1, 1), NumberSequence.new(0, 1), 0 },
        { Color3.new(0, 0, 0), NumberSequence.new(1, 0), 90 } }) do
        local f = new("Frame", {
            Size = UDim2.fromScale(1, 1), BackgroundColor3 = layer[1], BorderSizePixel = 0, ZIndex = 52, Parent = sv,
        })
        corner(f, 4)
        new("UIGradient", { Transparency = layer[2], Rotation = layer[3], Parent = f })
    end
    -- white ring with a faint dark edge so it reads on light and dark colours alike
    local cursor = frame({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), ZIndex = 54, Parent = sv })
    corner(cursor, FULL)
    new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Parent = cursor })
    local cursorEdge = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 14),
        ZIndex = 54, Parent = cursor,
    })
    corner(cursorEdge, FULL)
    new("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.6, Parent = cursorEdge })

    -- hue
    local hueY = 12 + SV_H + 10
    local hueBar = new("Frame", {
        Position = UDim2.fromOffset(12, hueY), Size = UDim2.fromOffset(PICK_INNER, BAR_H),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 51, Parent = face,
    })
    corner(hueBar, FULL)
    local rainbow = {}
    for k = 0, 12 do
        table.insert(rainbow, ColorSequenceKeypoint.new(k / 12, Color3.fromHSV((k / 12) % 1, 1, 1)))
    end
    new("UIGradient", { Color = ColorSequence.new(rainbow), Parent = hueBar })
    local hueKnob = pickerKnob(hueBar, 52)

    -- alpha
    local alphaBar, alphaFill, alphaKnob
    local alphaY = hueY + BAR_H + 10
    if allowAlpha then
        alphaBar = frame({
            Position = UDim2.fromOffset(12, alphaY), Size = UDim2.fromOffset(PICK_INNER, BAR_H), ZIndex = 51,
            Parent = face,
        })
        checker(alphaBar, Vector2.new(PICK_INNER, BAR_H), 4, 51, BAR_H / 2)
        alphaFill = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 52, Parent = alphaBar })
        corner(alphaFill, FULL)
        new("UIGradient", { Transparency = NumberSequence.new(1, 0), Parent = alphaFill })
        alphaKnob = pickerKnob(alphaBar, 53)
    end

    -- hex and opacity fields
    local rowY = (allowAlpha and alphaY or hueY) + BAR_H + 12
    local _, hexFace = bordered(face, {
        Position = UDim2.fromOffset(12, rowY), Size = UDim2.fromOffset(allowAlpha and 110 or PICK_INNER, 22),
        ZIndex = 51,
    }, "Field", "FieldBorder", 4)
    local hexBox = text({
        Class = "TextBox", Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0),
        FontFace = Fonts.Medium, TextColor3 = Theme.Text, ZIndex = 52, Parent = hexFace,
    })
    local alphaText
    if allowAlpha then
        local _, alphaFace = bordered(face, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, rowY), Size = UDim2.fromOffset(54, 22),
            ZIndex = 51,
        }, "Field", "FieldBorder", 4)
        alphaText = text({
            Size = UDim2.fromScale(1, 1), FontFace = Fonts.Medium, TextColor3 = Theme.Value,
            TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 52, Parent = alphaFace,
        })
    end
    -- r, g, b
    local rgbY = rowY + 22 + 8
    local channels = {}
    local fieldW = (PICK_INNER - 16) / 3
    for i, name in ipairs({ "R", "G", "B" }) do
        local _, chFace = bordered(face, {
            Position = UDim2.fromOffset(12 + (i - 1) * (fieldW + 8), rgbY), Size = UDim2.fromOffset(fieldW, 22),
            ZIndex = 51,
        }, "Field", "FieldBorder", 4)
        text({
            Position = UDim2.fromOffset(7, 0), Size = UDim2.fromOffset(10, 22), Text = name, FontFace = Fonts.Medium,
            TextColor3 = Theme.Hint, ZIndex = 52, Parent = chFace,
        })
        channels[i] = text({
            Class = "TextBox", Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -24, 1, 0),
            FontFace = Fonts.Medium, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 52, Parent = chFace,
        })
    end
    local height = rgbY + 22 + 12

    -- knobs stay inside the rounded ends
    local function along(t) return UDim2.new(0, 3 + t * (PICK_INNER - 6), 0.5, 0) end

    local function push()
        colour = Color3.fromHSV(h, s, v)
        sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        cursor.Position = UDim2.fromScale(s, 1 - v)
        hueKnob.Position = along(h)
        if alphaBar then
            alphaFill.BackgroundColor3 = colour
            alphaKnob.Position = along(1 - alpha)
            alphaText.Text = math.floor((1 - alpha) * 100 + 0.5) .. "%"
        end
        if not hexBox:IsFocused() then hexBox.Text = hex(colour) end
        for i, box in ipairs(channels) do
            if not box:IsFocused() then box.Text = tostring(math.floor(({ colour.R, colour.G, colour.B })[i] * 255 + 0.5)) end
        end
        set(colour, alpha)
    end

    -- the drag zones are buttons on top, so presses land on them and nothing behind the popup
    local function dragOn(area, pad, apply)
        local zone = hit(face, {
            Position = area.Position - UDim2.fromOffset(0, pad), Size = area.Size + UDim2.fromOffset(0, pad * 2),
            ZIndex = 56,
        })
        zone.InputBegan:Connect(function(input)
            if not isClick(input) then return end
            local function at(p)
                local a, size = area.AbsolutePosition, area.AbsoluteSize
                apply(math.clamp((p.X - a.X) / size.X, 0, 1), math.clamp((p.Y - a.Y) / size.Y, 0, 1))
                push()
            end
            at(pointer(input))
            trackDrag(at)
        end)
    end
    dragOn(sv, 0, function(x, y) s, v = x, 1 - y end)
    dragOn(hueBar, 4, function(x) h = math.min(x, 0.9999) end)
    if alphaBar then dragOn(alphaBar, 4, function(x) alpha = 1 - x end) end

    local function take(c)
        local nh, ns, nv = c:ToHSV()
        if ns > 0 and nv > 0 then h = nh end
        s, v = ns, nv
    end
    hexBox.FocusLost:Connect(function()
        local c = fromHex(hexBox.Text)
        if c then take(c) end
        push()
    end)
    for i, box in ipairs(channels) do
        box.FocusLost:Connect(function()
            local n = tonumber((box.Text:gsub("%D", "")))
            if n then
                local parts = { colour.R * 255, colour.G * 255, colour.B * 255 }
                parts[i] = math.clamp(n, 0, 255)
                take(rgb(parts[1], parts[2], parts[3]))
            end
            push()
        end)
    end

    push()
    placePopup(wrap, anchor, PICK_W, height, 6, true)
    openPopup(wrap, owner, height, function()
        task.delay(0.3, function() if not isOpen(wrap) then destroy(wrap) end end)
    end)
end

-- keys
local KEY_NAMES = {
    LeftShift = "LShift", RightShift = "RShift", LeftControl = "LCtrl", RightControl = "RCtrl",
    LeftAlt = "LAlt", RightAlt = "RAlt", MouseButton1 = "M1", MouseButton2 = "M2", MouseButton3 = "M3",
    Return = "Enter", Backspace = "Back", Escape = "Esc", Delete = "Del", PageUp = "PgUp", PageDown = "PgDn",
    CapsLock = "Caps", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7",
    Eight = "8", Nine = "9", Zero = "0",
}

local function keyName(key)
    if not key then return "None" end
    return KEY_NAMES[key.Name] or key.Name
end
Library.KeyName = keyName

local function keyFromInput(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.Keyboard then return input.KeyCode end
    if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2
        or t == Enum.UserInputType.MouseButton3 then
        return t
    end
    return nil
end

local function encodeKey(key)
    if not key then return nil end
    return tostring(key):gsub("^Enum%.", "")
end

local function decodeKey(str)
    if type(str) ~= "string" then return nil end
    local kind, name = str:match("^(%w+)%.(%w+)$")
    local ok, key = pcall(function() return Enum[kind][name] end)
    return ok and key or nil
end

local Listening = nil
local swallowed = nil

connect(UserInputService.InputBegan, function(input, processed)
    if Library.Unloaded then return end
    local key = keyFromInput(input)
    if Listening then
        -- clicking the chip again cancels, that's handled by the chip itself
        if key == Enum.UserInputType.MouseButton1 and inside(Listening._chip, pointer(input)) then return end
        -- keyboard-only binds wait for a key and let mouse clicks through
        if key and Listening.KeyboardOnly and key.EnumType == Enum.UserInputType then return end
        if key then
            local bind = Listening
            Listening = nil
            swallowed = input
            if key == Enum.KeyCode.Escape or key == Enum.KeyCode.Backspace then key = nil end
            bind:SetKey(key)
        end
        return
    end
    if processed and UserInputService:GetFocusedTextBox() then return end
    if not key then return end
    for _, bind in ipairs(Library._binds) do
        if bind.Value == key then bind:_press() end
    end
end)

connect(UserInputService.InputEnded, function(input)
    local key = keyFromInput(input)
    if not key then return end
    for _, bind in ipairs(Library._binds) do
        if bind.Value == key then bind:_release() end
    end
end)

-- notifications
local toastHolder = frame({
    AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -30), Size = UDim2.fromOffset(320, 400),
    ZIndex = 80, Parent = TopGui,
})
list(toastHolder, false, 8, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom)

local toastOrder = 0

function Library:Notify(message, duration)
    if not self.Notifications or self.Unloaded then return end
    -- anything sent during the intro waits for it, otherwise it'd sit under the dim
    local left = (self._introEnds or 0) - os.clock()
    if left > 0 then
        task.delay(left, self.Notify, self, message, duration)
        return
    end
    if type(message) == "table" then
        duration = message.Duration
        message = message.Text or message.Title
    end
    message = tostring(message)
    duration = duration or 3

    toastOrder += 1
    local plain = message:gsub("<[^>]->", "")
    local width = measure(plain, 11, Fonts.Medium).X + 44
    local slot = frame({
        Size = UDim2.fromOffset(width, 36), LayoutOrder = toastOrder, ZIndex = 80, Parent = toastHolder,
    })
    local card, face = bordered(slot, {
        Position = UDim2.fromOffset(0, 10), Size = UDim2.fromScale(1, 1), ZIndex = 80,
    }, "Panel", "PanelBorder", 6)
    card.BackgroundTransparency, face.BackgroundTransparency = 1, 1
    local mark = icon(face, "cat", 14, "Accent", 2, 81).Frame
    mark.Position = UDim2.fromOffset(8, 11)
    local label = text({
        Position = UDim2.fromOffset(29, 0), Size = UDim2.new(1, -35, 1, 0), Text = message, RichText = true,
        FontFace = Fonts.Medium, TextColor3 = Theme.Text, TextTransparency = 1, ZIndex = 81, Parent = face,
    })

    tween(card, { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0 }, Motion.Base)
    tween(face, { BackgroundTransparency = 0 }, Motion.Base)
    tween(label, { TextTransparency = 0 }, Motion.Base)
    task.delay(duration, function()
        if not slot.Parent then return end
        tween(card, { Position = UDim2.fromOffset(0, 8), BackgroundTransparency = 1 }, Motion.Slow)
        tween(face, { BackgroundTransparency = 1 }, Motion.Slow)
        tween(label, { TextTransparency = 1 }, Motion.Slow)
        mark.Visible = false
        task.delay(Library.Animations and Motion.Slow or 0, function() destroy(slot) end)
    end)
end

-- a hidden menu should cost no render callbacks
local render = { hoverPeriod = 1 / 30, tipDelay = 0.35, watermarkPeriod = 0.5, bindPeriod = 0.15 }

-- watermark
local watermark = frame({
    Position = UDim2.fromOffset(20, 20), Size = UDim2.fromOffset(200, 28), Visible = false, ZIndex = 70,
    Parent = TopGui,
})
do
    local _, face = bordered(watermark, {
        Size = UDim2.fromScale(1, 1), ZIndex = 70,
    }, "Panel", "PanelBorder", 6)
    fill(face, "Accent", { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 1), ZIndex = 71 })
    local brand = text({
        Position = UDim2.fromOffset(11, 0), Size = UDim2.new(0, 120, 1, 0), RichText = true,
        FontFace = Fonts.Medium, TextColor3 = Theme.Text, ZIndex = 71, Parent = face,
    })
    paint(brand, "Text", brandText("Kitty", "ware"))
    local info = text({ Size = UDim2.fromScale(0, 1), TextColor3 = Theme.Value, ZIndex = 71, Parent = face })

    Library._watermarkUser = LocalPlayer.Name
    local lastCustom, lastWText
    local function layout()
        local bw = Library._brandW
        if not bw then
            bw = measure("Kittyware", 11, Fonts.Medium).X
            Library._brandW = bw
        end
        info.Position = UDim2.fromOffset(11 + bw + 10, 0)
        local iw = measure(info.Text, 11).X
        info.Size = UDim2.new(0, iw + 4, 1, 0)
        watermark.Size = UDim2.fromOffset(11 + bw + 10 + iw + 12, 28)
    end

    local frames, elapsed, lastFps = 0, 0, -1
    function render.resetWatermark()
        frames, elapsed, lastFps = 0, 0, -1
    end
    function render.watermark(dt)
        frames += 1
        elapsed += dt
        if elapsed < render.watermarkPeriod then return end
        local fps = math.floor(frames / elapsed + 0.5)
        frames, elapsed = 0, 0
        local custom = Library._watermarkText
        if fps == lastFps and custom == lastCustom and Library._brandW then return end
        lastFps, lastCustom = fps, custom
        local value = custom and (custom:gsub("{fps}", tostring(fps)):gsub("{user}", Library._watermarkUser))
            or Library._watermarkUser .. "   |   " .. fps .. " fps"
        if value ~= lastWText then
            lastWText = value
            info.Text = value
            layout()
        end
    end
end

function Library:SetWatermark(on) watermark.Visible = on and true or false end
function Library:SetWatermarkUser(name) self._watermarkUser = tostring(name) end
-- {fps} and {user} get filled in; nil goes back to "user | fps"
function Library:SetWatermarkText(str) self._watermarkText = str and tostring(str) or nil end

local SIDES = {
    topleft = { Vector2.new(0, 0), UDim2.fromOffset(20, 20) },
    topright = { Vector2.new(1, 0), UDim2.new(1, -20, 0, 20) },
    bottomleft = { Vector2.new(0, 1), UDim2.new(0, 20, 1, -20) },
    bottomright = { Vector2.new(1, 1), UDim2.new(1, -20, 1, -20) },
}
function Library:SetWatermarkSide(side)
    local spot = SIDES[tostring(side):lower():gsub("[%s_%-]", "")]
    if spot then watermark.AnchorPoint, watermark.Position = spot[1], spot[2] end
end

-- keybind list
local bindList = frame({
    Position = UDim2.fromOffset(20, 330), Size = UDim2.fromOffset(180, 32), Visible = false, ZIndex = 70,
    Parent = TopGui,
})
do
    local _, face = bordered(bindList, {
        Size = UDim2.fromScale(1, 1), ZIndex = 70,
    }, "Panel", "PanelBorder", 6)
    text({
        Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, 31), Text = "Keybinds",
        FontFace = Fonts.Semibold, TextSize = 12, TextColor3 = Theme.Text, ZIndex = 71, Parent = face,
    })
    fill(face, "PanelLine", { Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, 0, 0, 1), ZIndex = 71 })
    local rows = frame({
        Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), ZIndex = 71, Parent = face,
    })
    list(rows)

    local pool = {}
    local function rowAt(i)
        if pool[i] then return pool[i] end
        local r = frame({ Size = UDim2.new(1, 0, 0, 22), LayoutOrder = i, ZIndex = 71, Parent = rows })
        local name = text({
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -70, 1, 0), ZIndex = 72, Parent = r,
        })
        local key = text({
            Position = UDim2.new(1, -62, 0, 0), Size = UDim2.new(0, 50, 1, 0), FontFace = Fonts.Medium, TextSize = 10,
            TextColor3 = Theme.Value, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 72, Parent = r,
        })
        pool[i] = { frame = r, name = name, key = key }
        return pool[i]
    end

    local acc, lastShown = render.bindPeriod, -1
    function render.resetBinds()
        acc = render.bindPeriod
    end
    function render.binds(dt)
        acc += dt
        if acc < render.bindPeriod then return end
        acc = 0
        local shown = 0
        for _, bind in ipairs(Library._binds) do
            if bind.Value and bind.Text and bind.ShowInList ~= false then
                shown += 1
                local r = rowAt(shown)
                if not r._vis then r._vis = true; r.frame.Visible = true end
                if r._text ~= bind.Text then r._text = bind.Text; r.name.Text = bind.Text end
                local col = bind:GetState() and Theme.Label or Theme.TextOff
                if r._col ~= col then r._col = col; r.name.TextColor3 = col end
                local k = keyName(bind.Value)
                if r._key ~= k then r._key = k; r.key.Text = k end
            end
        end
        for i = shown + 1, #pool do
            local r = pool[i]
            if r._vis ~= false then r._vis = false; r.frame.Visible = false end
        end
        if shown ~= lastShown then
            lastShown = shown
            bindList.Size = UDim2.fromOffset(180, 42 + shown * 22)
        end
    end
end

function Library:SetKeybindList(on) bindList.Visible = on and true or false end

-- tooltips
-- polled rather than MouseEnter, so a row still gets its tip while a button covers it
local tipGroups = {}
local ungrouped = {}
do
    local tip = text({
        BackgroundTransparency = 0, TextWrapped = true, TextColor3 = Theme.Label, Visible = false, ZIndex = 95,
        AutomaticSize = Enum.AutomaticSize.Y, Parent = TopGui,
    })
    paint(tip, "BackgroundColor3", "Panel")
    corner(tip, 4)
    stroke(tip, "PanelBorder", 1)
    pad(tip, 8, 5, 8, 5)

    -- visible all the way up, and not scrolled or clipped out of view
    local function shownAt(obj, p, groupOnly, stopAt)
        local o = obj
        while o and o ~= stopAt and o:IsA("GuiObject") do
            if not o.Visible then return false end
            if (o.ClipsDescendants or (o == obj and not groupOnly)) and not inside(o, p) then return false end
            o = o.Parent
        end
        if stopAt and o == stopAt then return true end
        return o ~= nil and o:IsA("LayerCollector") and o.Enabled
    end

    -- keep the bounds test for rows covered by buttons. skip entire inactive tabs first.
    local function hitTip(p)
        local popup = Popup.current and inside(Popup.current.frame, p) and Popup.current.frame
        for group, targets in pairs(tipGroups) do
            if group ~= ungrouped and not group.Parent then
                tipGroups[group] = nil
            elseif group == ungrouped or shownAt(group, p, true) then
                local stopAt = group ~= ungrouped and group or nil
                for target, str in pairs(targets) do
                    if not target.Parent then
                        targets[target] = nil
                    elseif target.Visible and (not popup or target:IsDescendantOf(popup)) and shownAt(target, p, false, stopAt) then
                        return target, str
                    end
                end
            end
        end
        return nil
    end

    local current, since, lastP, lastScan = nil, 0, nil, 0
    function render.hideTip()
        current, since, lastP = nil, 0, nil
        tip.Visible = false
    end
    function render.hover(p, now)
        if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
            and UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
            return
        end
        if lastP and (p - lastP).Magnitude < 2 and (now - lastScan) < 0.18 then
            if current and not tip.Visible and (now - since) >= render.tipDelay then
                local found, str = hitTip(p)
                if found == current and str then
                    if tip.Text ~= str then
                        local w = measure(str, 11).X
                        tip.Text = str
                        tip.Size = UDim2.fromOffset(math.min(w, 240) + 18, 0)
                    end
                    tip.Visible = true
                end
            end
            return
        end
        lastP, lastScan = p, now
        local found, str = hitTip(p)
        if found ~= current then
            current, since = found, now
            tip.Visible = false
        end
        if not current or now - since < render.tipDelay then return end
        if not tip.Visible or tip.Text ~= str then
            local w = measure(str, 11).X
            tip.Text = str
            tip.Size = UDim2.fromOffset(math.min(w, 240) + 18, 0)
            tip.Visible = true
        end
        local q = toUnits(TopGui, p) + Vector2.new(14, 18)
        local view, size = viewUnits(TopGui), tip.AbsoluteSize / pxScale()
        tip.Position = UDim2.fromOffset(
            math.clamp(q.X, 4, math.max(4, view.X - size.X - 4)), math.clamp(q.Y, 4, math.max(4, view.Y - size.Y - 4)))
    end
end

function Library:AddTooltip(target, str)
    if typeof(target) == "Instance" and target:IsA("GuiObject") and type(str) == "string" and str ~= "" then
        local group = target:FindFirstAncestorWhichIsA("ScrollingFrame") or ungrouped
        if not tipGroups[group] then tipGroups[group] = {} end
        tipGroups[group][target] = str
    end
    return target
end

do
    local connection
    local menu, showWatermark, showBinds = false, false, false
    local elapsed, clock = 0, 0
    local iconWas
    local function syncCursor()
        if menu and not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
            and UserInputService.MouseBehavior == Enum.MouseBehavior.Default then
            if iconWas == nil then iconWas = UserInputService.MouseIconEnabled end
            if not UserInputService.MouseIconEnabled then UserInputService.MouseIconEnabled = true end
        elseif iconWas ~= nil then
            UserInputService.MouseIconEnabled = iconWas
            iconWas = nil
        end
    end

    local function stop()
        menu = false
        syncCursor()
        if connection then
            connection:Disconnect()
            connection = nil
        end
    end

    local function step(dt)
        if showWatermark then render.watermark(dt) end
        if showBinds then render.binds(dt) end
        if not menu then return end
        elapsed += dt
        clock += dt
        if elapsed < render.hoverPeriod then return end
        elapsed %= render.hoverPeriod
        syncCursor()
        local mouse = UserInputService:GetMouseLocation()
        for _, w in ipairs(Library.Windows) do
            if w.Visible and w._root.Visible then w._updateBrand(mouse) end
        end
        if TopGui.Enabled then render.hover(mouse - GuiService:GetGuiInset(), clock) end
    end

    function render.sync()
        if Library.Unloaded then return end
        menu = false
        for _, w in ipairs(Library.Windows) do
            if MainGui.Enabled and w.Visible and w._root.Visible then
                menu = true
            else
                w._updateBrand(nil)
            end
        end
        syncCursor()
        if not menu or not TopGui.Enabled then
            render.hideTip()
            elapsed, clock = 0, 0
        end
        showWatermark = TopGui.Enabled and watermark.Visible
        showBinds = TopGui.Enabled and bindList.Visible
        if not showWatermark then render.resetWatermark() end
        if not showBinds then render.resetBinds() end
        if menu or showWatermark or showBinds then
            -- only the live connection belongs here. retaining each previous one leaks on toggles.
            if not connection then connection = RunService.RenderStepped:Connect(step) end
        else
            stop()
        end
    end

    table.insert(Library._onUnload, stop)
    connect(watermark:GetPropertyChangedSignal("Visible"), render.sync)
    connect(bindList:GetPropertyChangedSignal("Visible"), render.sync)
    connect(MainGui:GetPropertyChangedSignal("Enabled"), render.sync)
    connect(TopGui:GetPropertyChangedSignal("Enabled"), render.sync)
end

-- window
local Panel = {}
Panel.__index = Panel

local Window = {}
Window.__index = Window
local Page = {}
Page.__index = Page
local Tab = {}
Tab.__index = Tab

local WIN_W, WIN_H = 860, 580
local HEADER_H = 45
local FOOTER_Y = 548
local TOP_TABS, TOP_PLAIN = 98, 62
local CLIP_BOTTOM = 536
local COL_LEFT, COL_RIGHT, COL_W = 16, 435, 409
local NAV_STEP, NAV_RIGHT, NAV_PILL = 38, 29, 34
local CANVAS_TOP = 58
local LOGO_SIZE, BRAND_X, BRAND_SLIDE, LOGO_POP = 18, 42, 7, 1.14

-- soft drop shadow, a blurred 9-slice; without images there's no shadow rather than a hard one
local function shadow(root)
    if not Images.shadow then return end
    local pad, mid = SHADOW_PAD, SHADOW_SIZE / 2
    image(root, "shadow", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6),
        Size = UDim2.new(1, pad * 2, 1, pad * 2), ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.45,
        ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(mid - 1, mid - 1, mid + 1, mid + 1),
        ZIndex = 0,
    })
end

-- intro
-- plays on the top gui while the script keeps building the window underneath, then hands over to it
local function playIntro(window, title, suffix)
    local Back, Quint, Quad = Enum.EasingStyle.Back, Enum.EasingStyle.Quint, Enum.EasingStyle.Quad
    local holder = frame({ Size = UDim2.fromScale(1, 1), ZIndex = 90, Parent = TopGui })
    local dim = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
        BorderSizePixel = 0, ZIndex = 90, Parent = holder,
    })
    local stage = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -10), Size = UDim2.fromOffset(260, 170),
        ZIndex = 91, Parent = holder,
    })

    -- the shadow image doubles as a soft glow once it's tinted
    local halo
    if Images.shadow then
        halo = image(stage, "shadow", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(130, 44),
            Size = UDim2.fromOffset(150, 150), ImageTransparency = 1, ZIndex = 91,
        })
        paint(halo, "ImageColor3", "Accent")
    end

    local mark, markScale = icon(stage, "cat", 56, "Accent", 2, 93).Frame, nil
    mark.AnchorPoint = Vector2.new(0.5, 0.5)
    mark.Position = UDim2.fromOffset(130, 44)
    if mark:IsA("ImageLabel") then
        mark.ImageTransparency, mark.Rotation = 1, -14
        markScale = new("UIScale", { Scale = 0.35, Parent = mark })
    else
        mark.Visible = false
    end

    local brand = text({
        Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 24), RichText = true,
        Text = brandText(title, suffix)(Theme),
        FontFace = Fonts.Semibold, TextSize = 20, TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Center, MaxVisibleGraphemes = 0, ZIndex = 93, Parent = stage,
    })
    local welcome = text({
        Position = UDim2.fromOffset(0, 114), Size = UDim2.new(1, 0, 0, 16), TextColor3 = Theme.Value,
        TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 93, Parent = stage,
    })
    local track = fill(stage, "Track", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(130, 146), Size = UDim2.fromOffset(150, 2),
        BackgroundTransparency = 1, ZIndex = 93,
    })
    corner(track, FULL)
    local bar = fill(track, "Accent", { Size = UDim2.fromScale(0, 1), ZIndex = 94 })
    corner(bar, FULL)

    tween(dim, { BackgroundTransparency = 0.4 }, 0.4, Quad)
    task.wait(0.12)
    if halo then tween(halo, { ImageTransparency = 0.55 }, 0.6, Quad) end
    if markScale then
        tween(markScale, { Scale = 1 }, 0.55, Back)
        tween(mark, { ImageTransparency = 0, Rotation = 0 }, 0.45, Quint)
    else
        mark.Visible = true
    end

    task.wait(0.35)
    local letters = utf8.len(title .. suffix) or #(title .. suffix)
    tween(brand, { MaxVisibleGraphemes = letters }, 0.04 * letters, Enum.EasingStyle.Linear)

    task.wait(0.3)
    welcome.Text = "welcome back, " .. tostring(Library._watermarkUser or LocalPlayer.Name)
    tween(welcome, { TextTransparency = 0 }, 0.35, Quad)
    tween(track, { BackgroundTransparency = 0 }, 0.3, Quad)
    tween(bar, { Size = UDim2.fromScale(1, 1) }, 0.9, Quad, Enum.EasingDirection.InOut)
    task.wait(1.05)

    -- out: everything lifts and fades, the window scales in behind it
    tween(stage, { Position = UDim2.new(0.5, 0, 0.5, -26) }, 0.35, Quint)
    tween(dim, { BackgroundTransparency = 1 }, 0.45, Quad)
    if halo then tween(halo, { ImageTransparency = 1 }, 0.3, Quad) end
    if markScale then
        tween(markScale, { Scale = 1.15 }, 0.35, Quint)
        tween(mark, { ImageTransparency = 1 }, 0.3, Quad)
    else
        mark.Visible = false
    end
    tween(brand, { TextTransparency = 1 }, 0.3, Quad)
    tween(welcome, { TextTransparency = 1 }, 0.3, Quad)
    tween(track, { BackgroundTransparency = 1 }, 0.3, Quad)
    tween(bar, { BackgroundTransparency = 1 }, 0.3, Quad)

    window._intro = false
    if window.Visible then window:SetVisible(true) end
    task.wait(0.5)
    destroy(holder)
end

function Library:CreateWindow(opts)
    opts = opts or {}
    local window = setmetatable({
        Pages = {},
        Visible = true,
        Title = opts.Title or "Kitty",
        Suffix = opts.Suffix or "ware",
    }, Window)

    local root = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(WIN_W, WIN_H), ZIndex = 1, Parent = MainGui,
    })
    local rootScale = new("UIScale", { Parent = root })
    shadow(root)

    local body = fill(root, "Body", { Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 1 })
    corner(body, 8)

    -- header
    local header = fill(body, "Header", { Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 1 })
    corner(header, 8)
    fill(header, "Header", { Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 1, -16), ZIndex = 1 })

    glow(body, { 1, 1, 300, HEADER_H }, Vector2.new(20, 12), Vector2.new(70, 80), 0.27, 2, 8)
    glow(body, { 1, HEADER_H + 1, 300, HEADER_H + 140 }, Vector2.new(15, 46), Vector2.new(74, 30), 0.44, 2)
    fill(body, "Divider", {
        Position = UDim2.fromOffset(1, HEADER_H), Size = UDim2.new(1, -2, 0, 1), ZIndex = 3,
    })

    local pagesFrame = frame({ Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = body })
    window._pagesFrame = pagesFrame

    local drag = hit(body, { Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 6 })
    drag.InputBegan:Connect(function(input)
        if not isClick(input) then return end
        local start, from = pointer(input), root.Position
        trackDrag(function(p)
            local d = (p - start) / pxScale()
            root.Position = UDim2.new(from.X.Scale, from.X.Offset + d.X, from.Y.Scale, from.Y.Offset + d.Y)
        end)
    end)

    local logo = icon(body, "cat", LOGO_SIZE, "Accent", 2, 7)
    logo.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
    logo.Frame.Position = UDim2.fromOffset(15 + LOGO_SIZE / 2, 14 + LOGO_SIZE / 2)
    local logoPop = new("UIScale", { Parent = logo.Frame })

    local brand = text({
        Position = UDim2.fromOffset(BRAND_X, 0), Size = UDim2.fromOffset(300, HEADER_H), RichText = true,
        FontFace = Fonts.Medium, TextSize = 13, TextColor3 = Theme.Text, ZIndex = 7, Parent = body,
    })
    paint(brand, "Text", brandText(window.Title, window.Suffix))

    -- the hover is polled against this rect: the nav strip and the drag button sit on top of the name
    -- and swallow MouseEnter, the mouse position can't be swallowed. a frame, not a button, so the header
    -- still drags from under the name
    local brandWidth = measure(window.Title .. window.Suffix, 13, Fonts.Medium).X
    local brandHover = frame({
        Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(BRAND_X + brandWidth + BRAND_SLIDE, HEADER_H - 12),
        ZIndex = 7, Parent = body,
    })
    local brandHot = false
    function window._updateBrand(m)
        local hot = false
        if m then
            local at, size = brandHover.AbsolutePosition, brandHover.AbsoluteSize
            hot = m.X >= at.X and m.X <= at.X + size.X and m.Y >= at.Y and m.Y <= at.Y + size.Y
        end
        if hot == brandHot then return end
        brandHot = hot
        if hot then
            tween(brand, { Position = UDim2.fromOffset(BRAND_X + BRAND_SLIDE, 0) }, Motion.Base, Enum.EasingStyle.Quint)
            tween(logoPop, { Scale = LOGO_POP }, Motion.Slow, Enum.EasingStyle.Back)
        else
            tween(brand, { Position = UDim2.fromOffset(BRAND_X, 0) }, Motion.Base, Enum.EasingStyle.Quint)
            tween(logoPop, { Scale = 1 }, Motion.Base)
        end
    end

    local nav = frame({ Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 7, Parent = body })
    local pill = fill(nav, "Accent", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(NAV_PILL, NAV_PILL),
        BackgroundTransparency = 0.875, Visible = false, ZIndex = 7,
    })
    corner(pill, 6)
    window._nav, window._pill = nav, pill

    -- footer
    local footer = fill(body, "Footer", {
        Position = UDim2.fromOffset(0, FOOTER_Y + 1), Size = UDim2.new(1, 0, 0, WIN_H - FOOTER_Y - 1),
        ZIndex = 8,
    })
    corner(footer, 8)
    fill(footer, "Footer", { Size = UDim2.new(1, 0, 0, 12), ZIndex = 8 })
    fill(body, "Divider", {
        Position = UDim2.fromOffset(1, FOOTER_Y), Size = UDim2.new(1, -2, 0, 1), ZIndex = 9,
    })
    local pageLabel = text({
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.5, 0, 1, 0), FontFace = Fonts.Medium,
        ZIndex = 11, Parent = footer,
    })
    paint(pageLabel, "TextColor3", "Accent")
    window._footerText = text({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0.5, 0, 1, 0),
        Text = opts.Footer or "Kittyware", FontFace = Fonts.Medium, TextColor3 = Theme.Value,
        TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 11, Parent = footer,
    })
    window._pageLabel = pageLabel

    window._root, window._rootScale, window._body = root, rootScale, body


    connect(UserInputService.InputBegan, function(input, processed)
        if Listening or swallowed == input or UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == Library.MenuKey and Library.MenuKey ~= Enum.KeyCode.Unknown then
            window:Toggle()
        end
    end)

    -- mouse: a modal button frees the cursor from shift lock and first person, which also means shift lock
    -- stops working while the menu shows, so it only does that with FreeMouse on. some games hide the cursor,
    -- so it's forced on while the menu is open, but never while the camera has the mouse locked
    local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    window._touch = touch
    window._modal = new("TextButton", {
        Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Modal = (not touch) and Library.FreeMouse or false,
        Parent = root,
    })
    table.insert(Library.Windows, window)
    connect(root:GetPropertyChangedSignal("Visible"), render.sync)
    render.sync()

    local function reveal()
        if opts.Intro == true and Library.Animations then
            window._intro = true
            Library._introEnds = os.clock() + 2.7
            root.Visible = false
            task.spawn(playIntro, window, window.Title, window.Suffix)
        elseif window.Visible then
            window:SetVisible(true)
        end
    end

    -- a key locks the window (menu key and mobile button included) until it's been entered once
    if opts.Key then
        window._locked = true
        root.Visible = false
        Library:KeySystem({
            Key = opts.Key, Discord = opts.Discord,
            Verified = function()
                window._locked = false
                reveal()
            end,
        })
    else
        reveal()
    end

    if opts.Mobile == true or (opts.Mobile == nil and touch) then
        task.defer(function()
            window:FitScreen(true)
            window:SetMobileButton(true)
        end)
    end
    return window
end

function Window:SetVisible(on)
    self.Visible = on
    render.sync()
    local root, scale = self._root, self._rootScale
    -- the intro shows the window itself when it's done
    if self._intro or self._locked then return end
    if on then
        root.Visible = true
        scale.Scale = 0.94
        tween(scale, { Scale = 1 }, Motion.Slow)
    else
        closePopup(true)
        local tw = tween(scale, { Scale = 0.96 }, Motion.Fast)
        if tw then
            tw.Completed:Connect(function() if not self.Visible then root.Visible = false end end)
        else
            root.Visible = false
        end
    end
end

function Window:Toggle()
    if self._locked then return end
    self:SetVisible(not self.Visible)
end

function Window:SetFooter(str) self._footerText.Text = tostring(str) end

function Library:SetFreeMouse(on)
    self.FreeMouse = on and true or false
    for _, window in ipairs(self.Windows) do
        if window._modal then window._modal.Modal = (not window._touch) and self.FreeMouse or false end
    end
end

function Window:_layoutNav()
    local n = #self.Pages
    for i, page in ipairs(self.Pages) do
        page._navX = WIN_W - NAV_RIGHT - NAV_STEP * (n - i)
        page._navButton.Position = UDim2.fromOffset(page._navX, HEADER_H / 2 + 1)
    end
    if self.Current then self._pill.Position = UDim2.fromOffset(self.Current._navX, HEADER_H / 2 + 1) end
end

function Window:AddPage(opts)
    if type(opts) == "string" then opts = { Name = opts } end
    local page = setmetatable({ Window = self, Name = opts.Name or "Page", Tabs = {} }, Page)

    local button = hit(self._nav, {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(NAV_PILL, NAV_PILL),
        BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 8,
    })
    corner(button, 6)
    local glyph = icon(button, opts.Icon or "layers", 17, "NavIcon", 2, 9)
    glyph.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
    glyph.Frame.Position = UDim2.fromScale(0.5, 0.5)
    page._navButton, page._glyph = button, glyph
    -- the nav is icons only, so the name shows on hover
    Library:AddTooltip(button, opts.Tooltip or page.Name)

    button.MouseEnter:Connect(function()
        if self.Current ~= page then tween(button, { BackgroundTransparency = 0.97 }, Motion.Fast) end
    end)
    button.MouseLeave:Connect(function() tween(button, { BackgroundTransparency = 1 }, Motion.Fast) end)
    button.MouseButton1Click:Connect(function() self:SelectPage(page) end)

    page.Frame = frame({
        Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 5, Parent = self._pagesFrame,
    })

    table.insert(self.Pages, page)
    self:_layoutNav()
    if not self.Current then self:SelectPage(page) end
    return page
end

function Window:SelectPage(page)
    local old = self.Current
    if old == page then return end
    self.Current = page
    closePopup(true)
    if old then
        old.Frame.Visible = false
        old._glyph:SetColor("NavIcon")
    end
    page.Frame.Visible = true
    page._glyph:SetColor("Accent")
    page._navButton.BackgroundTransparency = 1
    self._pageLabel.Text = page.Name

    local target = UDim2.fromOffset(page._navX, HEADER_H / 2 + 1)
    if self._pill.Visible then
        tween(self._pill, { Position = target }, Motion.Base)
    else
        self._pill.Position = target
        self._pill.Visible = true
    end
    if page.Current then page.Current:_reveal() end
end

-- pages and tabs
local function makeScroll(parent, top)
    local scroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(0, top - 6), Size = UDim2.new(1, 0, 0, CLIP_BOTTOM - top + 6),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
        ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false, ZIndex = 5,
        Parent = parent,
    })
    pad(scroll, 0, 6, 0, 8)
    local function column(x)
        local col = frame({
            Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(COL_W, 0),
            AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 5, Parent = scroll,
        })
        list(col, false, 12)
        return col
    end
    return scroll, column(COL_LEFT), column(COL_RIGHT)
end

local function newTab(page, name, top)
    local tab = setmetatable({ Page = page, Name = name, _order = 0 }, Tab)
    tab.Scroll, tab.Left, tab.Right = makeScroll(page.Frame, top)
    table.insert(page.Tabs, tab)
    return tab
end

function Page:_tabBar()
    if self._bar then return self._bar end
    local bar = frame({
        Position = UDim2.fromOffset(0, HEADER_H + 1), Size = UDim2.new(1, 0, 0, 50), ZIndex = 6,
        Parent = self.Frame,
    })
    self._bar = bar
    self._underline = fill(bar, "Accent", {
        Position = UDim2.fromOffset(16, 42), Size = UDim2.fromOffset(0, 2), ZIndex = 7,
    })
    corner(self._underline, 1)
    self._tabX = 18
    return bar
end

function Page:AddTab(name)
    assert(not self._plain, "kittyware: a page either has tabs or panels straight on it, not both")
    local bar = self:_tabBar()
    local tab = newTab(self, name, TOP_TABS)
    local width = measure(name, 11).X
    local label = text({
        Class = "TextButton", Position = UDim2.fromOffset(self._tabX, 22), Size = UDim2.fromOffset(width + 2, 18),
        Text = name, TextColor3 = Theme.TabOff, ZIndex = 7, Parent = bar,
    })
    tab._label, tab._x, tab._w = label, self._tabX, width
    self._tabX += width + 23

    label.MouseEnter:Connect(function()
        if self.Current ~= tab then tween(label, { TextColor3 = Theme.TabOff:Lerp(Theme.Label, 0.5) }, Motion.Fast) end
    end)
    label.MouseLeave:Connect(function()
        if self.Current ~= tab then tween(label, { TextColor3 = Theme.TabOff }, Motion.Fast) end
    end)
    label.MouseButton1Click:Connect(function() self:SelectTab(tab) end)

    if not self.Current then self:SelectTab(tab) end
    return tab
end

function Page:SelectTab(tab)
    local old = self.Current
    if old == tab then return end
    self.Current = tab
    closePopup(true)
    if old then
        old.Scroll.Visible = false
        if old._label then
            old._label.TextColor3 = Theme.TabOff
        end
    end
    if tab._label then
        tab._label.TextColor3 = Theme.Text
        local line = self._underline
        local pos, size = UDim2.fromOffset(tab._x - 2, 42), UDim2.fromOffset(tab._w + 5, 2)
        if old then
            tween(line, { Position = pos, Size = size }, Motion.Base)
        else
            line.Position, line.Size = pos, size
        end
    end
    tab:_reveal()
end

function Tab:_reveal()
    local scroll = self.Scroll
    self._home = self._home or scroll.Position
    scroll.Visible = true
    scroll.Position = self._home + UDim2.fromOffset(0, 8)
    tween(scroll, { Position = self._home }, Motion.Base)
end

function Tab:AddPanel(opts)
    if type(opts) == "string" then opts = { Title = opts } end
    opts = opts or {}
    local side = opts.Side
    local right = side == 2 or side == "Right" or side == "right"
    self._order += 1
    return Panel.new(right and self.Right or self.Left, opts, self._order)
end

-- a bare frame over the content area, for a page that draws its own ui instead of panels
function Page:AddCanvas()
    if self._canvas then return self._canvas end
    local top = self._bar and TOP_TABS or CANVAS_TOP
    self._canvas = frame({
        Position = UDim2.fromOffset(COL_LEFT, top), Size = UDim2.fromOffset(WIN_W - COL_LEFT * 2, CLIP_BOTTOM - top),
        ZIndex = 5, Parent = self.Frame,
    })
    return self._canvas
end

function Page:AddPanel(opts)
    if not self._plain then
        assert(#self.Tabs == 0, "kittyware: a page either has tabs or panels straight on it, not both")
        self._plain = newTab(self, self.Name, TOP_PLAIN)
        self.Current = self._plain
        if self.Window.Current == self then self._plain:_reveal() end
    end
    return self._plain:AddPanel(opts)
end

-- panel
function Panel.new(parent, opts, order)
    local self = setmetatable({ _order = 0 }, Panel)
    local body = fill(parent, "Panel", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order or 0, ZIndex = 5,
    })
    corner(body, 6)
    stroke(body, "PanelBorder", 1)
    text({
        Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, 35), Text = opts.Title or "",
        FontFace = Fonts.Semibold, TextSize = 12, TextColor3 = Theme.Text, ZIndex = 6, Parent = body,
    })
    fill(body, "PanelLine", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 1), ZIndex = 6 })
    local rows = frame({
        Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 6, Parent = body,
    })
    pad(rows, 0, 6, 0, 7)
    list(rows)
    self.Frame, self.Rows = body, rows
    return self
end

function Panel:_row(height, opts)
    self._order += 1
    local row = frame({
        Size = UDim2.new(1, 0, 0, height), LayoutOrder = self._order, ZIndex = 6, Parent = self.Rows,
    })
    if opts and opts.Depends then Library:_depends(row, opts.Depends) end
    if opts and opts.Tooltip then Library:AddTooltip(row, opts.Tooltip) end
    return row
end

-- multi panel: tabs in the panel header, each tab its own set of rows
function Panel.multi(parent, opts, order)
    local host = Panel.new(parent, opts, order)
    local body = host.Frame
    host.Rows:Destroy()
    -- off-tab rows wait in here, out of the panel's automatic height
    local stash = frame({ Size = UDim2.new(1, 0, 0, 0), Visible = false, ZIndex = 6, Parent = body })
    local strip = frame({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(0, 35),
        AutomaticSize = Enum.AutomaticSize.X, ZIndex = 7, Parent = body,
    })
    list(strip, true, 14, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

    local multi = { Frame = body, Sections = {} }

    function multi:Select(section)
        if self.Current == section then return end
        local old = self.Current
        self.Current = section
        closePopup(true)
        if old then
            old.Rows.Parent = stash
            old._label.TextColor3 = Theme.TabOff
            tween(old._line, { BackgroundTransparency = 1 }, Motion.Fast)
        end
        section.Rows.Parent = body
        section._label.TextColor3 = Theme.Text
        tween(section._line, { BackgroundTransparency = 0 }, Motion.Fast)
    end

    function multi:AddSection(name)
        if type(name) == "table" then name = name.Name or name.Title end
        name = tostring(name or "Section")
        local rows = frame({
            Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 6, Parent = stash,
        })
        pad(rows, 0, 6, 0, 7)
        list(rows)
        local section = setmetatable({ _order = 0, Frame = body, Rows = rows, Name = name }, Panel)

        local label = text({
            Class = "TextButton", Size = UDim2.fromOffset(measure(name, 11).X + 2, 35), Text = name,
            TextColor3 = Theme.TabOff, LayoutOrder = #self.Sections + 1, ZIndex = 7, Parent = strip,
        })
        local line = fill(label, "Accent", {
            Position = UDim2.new(0, -1, 1, -2), Size = UDim2.new(1, 2, 0, 2), BackgroundTransparency = 1, ZIndex = 8,
        })
        corner(line, 1)
        section._label, section._line = label, line
        label.MouseEnter:Connect(function()
            if self.Current ~= section then tween(label, { TextColor3 = Theme.TabOff:Lerp(Theme.Label, 0.5) }, Motion.Fast) end
        end)
        label.MouseLeave:Connect(function()
            if self.Current ~= section then tween(label, { TextColor3 = Theme.TabOff }, Motion.Fast) end
        end)
        label.MouseButton1Click:Connect(function() self:Select(section) end)

        table.insert(self.Sections, section)
        if not self.Current then self:Select(section) end
        return section
    end

    return multi
end

function Tab:AddMultiPanel(opts)
    if type(opts) == "string" then opts = { Title = opts } end
    opts = opts or {}
    local side = opts.Side
    local right = side == 2 or side == "Right" or side == "right"
    self._order += 1
    return Panel.multi(right and self.Right or self.Left, opts, self._order)
end

function Page:AddMultiPanel(opts)
    if not self._plain then
        assert(#self.Tabs == 0, "kittyware: a page either has tabs or panels straight on it, not both")
        self._plain = newTab(self, self.Name, TOP_PLAIN)
        self.Current = self._plain
        if self.Window.Current == self then self._plain:_reveal() end
    end
    return self._plain:AddMultiPanel(opts)
end

local function register(flag, obj, opts)
    obj.Flag = flag
    obj.NoSave = opts.NoSave
    obj._changed = {}
    function obj:OnChanged(fn) table.insert(self._changed, fn) return self end
    function obj:_fire(...)
        safe(opts.Callback, ...)
        for _, fn in ipairs(self._changed) do safe(fn, ...) end
    end
    if flag then Library.Options[flag] = obj end
    return obj
end

local function rowText(row, str, props)
    props = props or {}
    props.Text = str or ""
    props.Position = props.Position or UDim2.fromOffset(12, 0)
    props.Size = props.Size or UDim2.new(1, -24, 1, 0)
    props.ZIndex = props.ZIndex or 7
    props.Parent = row
    return text(props)
end

-- key chip
local function keyChip(parent, flag, opts, padding, z)
    local chip = text({
        Class = "TextButton", Size = UDim2.fromOffset(32, 20), BackgroundTransparency = 0,
        FontFace = Fonts.Medium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Center,
        LayoutOrder = opts.LayoutOrder or 0, ZIndex = z, Parent = parent,
    })
    paint(chip, "BackgroundColor3", "Field")
    corner(chip, 4)

    local bind = register(flag, {
        Type = "Keybind", Value = opts.Default, Mode = opts.Mode or "Toggle", Toggled = false,
        Text = opts.Text, ShowInList = opts.ShowInList, KeyboardOnly = opts.KeyboardOnly, _chip = chip,
    }, opts)
    local waiting = false

    local function refresh()
        local name = waiting and "..." or keyName(bind.Value)
        chip.Text = name
        chip.Size = UDim2.fromOffset(math.max(32, measure(name, 10, Fonts.Medium).X + padding), 20)
        paint(chip, "TextColor3", waiting and "Accent" or "Chip")
    end

    function bind:SetKey(key)
        waiting = false
        self.Value = key
        Library:_set(flag, key)
        refresh()
        self:_fire(key)
    end
    function bind:Set(key) self:SetKey(key) end

    function bind:SetMode(mode)
        self.Mode = mode
        if mode == "Always" then self.Toggled = true end
    end

    -- on a toggle, Toggle mode flips the toggle; Hold and Always only gate it
    function bind:GetState()
        local gate = self._linked == nil or self._linked.Value
        if self.Mode == "Always" then return gate end
        if self.Mode == "Hold" then return gate and self.Toggled end
        if self._linked then return self._linked.Value end
        return self.Toggled
    end

    function bind:_press()
        if self.Mode == "Toggle" then
            if self._linked then self._linked:Set(not self._linked.Value) else self.Toggled = not self.Toggled end
        elseif self.Mode == "Hold" then
            self.Toggled = true
        end
        safe(opts.Pressed, self:GetState())
    end

    function bind:_release()
        if self.Mode == "Hold" then self.Toggled = false end
    end

    function bind:Save() return { key = encodeKey(self.Value), mode = self.Mode } end
    function bind:Load(data)
        if type(data) ~= "table" then return end
        self:SetKey(decodeKey(data.key))
        if data.mode then self:SetMode(data.mode) end
    end

    chip.MouseEnter:Connect(function() tween(chip, { BackgroundColor3 = Theme.FieldHover }, Motion.Fast) end)
    chip.MouseLeave:Connect(function() tween(chip, { BackgroundColor3 = Theme.Field }, Motion.Fast) end)
    chip.MouseButton1Click:Connect(function()
        if waiting then
            waiting = false
            Listening = nil
        else
            waiting = true
            Listening = bind
        end
        refresh()
    end)
    if opts.Modes ~= false then
        chip.MouseButton2Click:Connect(function()
            if popupOwnedBy(chip) then closePopup() return end
            openList(chip, chip, { "Toggle", "Hold", "Always" }, {
                Width = 92, AlignRight = true,
                Selected = function(v) return bind.Mode == v end,
                Pick = function(v) bind:SetMode(v) end,
            })
        end)
    end

    table.insert(Library._binds, bind)
    if flag then Library.Flags[flag] = bind.Value end
    refresh()
    return bind, chip
end

-- swatch
local function swatch(parent, flag, opts, z)
    local box = frame({
        Size = UDim2.fromOffset(16, 16), LayoutOrder = opts.LayoutOrder or 0, ZIndex = z, Parent = parent,
    })
    checker(box, Vector2.new(16, 16), 4, z, 4)
    local face = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = opts.Default or Color3.new(1, 1, 1),
        BackgroundTransparency = opts.Transparency or 0, BorderSizePixel = 0, ZIndex = z, Parent = box,
    })
    corner(face, 4)
    local button = hit(box, { ZIndex = z + 1 })

    local obj = register(flag, {
        Type = "Color", Value = face.BackgroundColor3, Transparency = face.BackgroundTransparency,
    }, opts)

    function obj:Set(colour, transparency, silent)
        self.Value = colour or self.Value
        if transparency ~= nil then self.Transparency = transparency end
        face.BackgroundColor3, face.BackgroundTransparency = self.Value, self.Transparency
        Library:_set(flag, self.Value)
        if not silent then self:_fire(self.Value, self.Transparency) end
    end
    function obj:Save() return { hex = hex(self.Value), alpha = self.Transparency } end
    function obj:Load(data)
        if type(data) ~= "table" then return end
        self:Set(fromHex(data.hex), tonumber(data.alpha))
    end

    button.MouseButton1Click:Connect(function()
        if popupOwnedBy(box) then closePopup() return end
        openPicker(box, box,
            function() return obj.Value, obj.Transparency end,
            function(c, a) obj:Set(c, opts.Transparency ~= nil and a or nil) end,
            opts.Transparency ~= nil)
    end)

    if flag then Library.Flags[flag] = obj.Value end
    return obj, box
end

-- toggle
function Panel:AddToggle(flag, opts)
    flag, opts = args(flag, opts)
    local row = self:_row(32, opts)
    local box, face = bordered(row, {
        Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(16, 16), ZIndex = 7,
    }, "CheckOff", "CheckEdge", 3)
    local mark = icon(box, "check", 13, "CheckInk", 3.5, 9)
    mark.Frame.Position = UDim2.fromOffset(1.5, 1.5)
    local name = rowText(row, opts.Text, {
        Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -50, 1, 0),
    })
    local clicker = hit(row, { ZIndex = 8 })

    local extras = frame({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(0, 32),
        AutomaticSize = Enum.AutomaticSize.X, ZIndex = 9, Parent = row,
    })
    list(extras, true, 8, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
    local extraCount = 0

    local toggle = register(flag, { Type = "Toggle", Value = false, Text = opts.Text }, opts)
    toggle._row = row
    toggle._extras = extras

    function toggle:Set(v, silent)
        v = v and true or false
        local changed = v ~= self.Value
        self.Value = v
        Library:_set(flag, v)
        paint(box, "BackgroundColor3", v and "Accent" or "CheckEdge")
        tween(face, { BackgroundTransparency = v and 1 or 0 }, Motion.Fast)
        mark:SetTransparency(v and 0 or 1, Motion.Fast)
        paint(name, "TextColor3", v and "Label" or "TextOff")
        if changed and not silent then self:_fire(v) end
    end
    function toggle:Save() return self.Value end
    function toggle:Load(v) self:Set(v) end

    clicker.MouseButton1Click:Connect(function() toggle:Set(not toggle.Value) end)

    local function nextOrder()
        extraCount += 1
        return -extraCount
    end

    function toggle:AddKeybind(bflag, bopts)
        bflag, bopts = args(bflag, bopts)
        bopts.Text = bopts.Text or opts.Text
        bopts.LayoutOrder = nextOrder()
        local bind = keyChip(extras, bflag, bopts, 18, 10)
        bind._linked = self
        return self
    end

    function toggle:AddColor(cflag, copts)
        cflag, copts = args(cflag, copts)
        copts.LayoutOrder = nextOrder()
        swatch(extras, cflag, copts, 10)
        return self
    end

    function toggle:AddSettings(sopts)
        sopts = sopts or {}
        local gear = hit(extras, { Size = UDim2.fromOffset(18, 18), LayoutOrder = nextOrder(), ZIndex = 10 })
        local glyph = icon(gear, "settings", 13, "IconDim", 2, 11)
        glyph.Frame.Position = UDim2.fromOffset(2.5, 2.5)
        gear.MouseEnter:Connect(function() glyph:SetColor("Icon") end)
        gear.MouseLeave:Connect(function() if not popupOwnedBy(gear) then glyph:SetColor("IconDim") end end)

        local width = sopts.Width or 260
        -- kept visible at zero height so the panel inside gets measured before the first open
        local wrap = frame({
            Size = UDim2.fromOffset(width, 0), ClipsDescendants = true, ZIndex = 50, Parent = TopGui,
        })
        hit(wrap, { ZIndex = 50 })
        local inner = frame({
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 50, Parent = wrap,
        })
        local panel = Panel.new(inner, { Title = sopts.Title or opts.Text }, 0)

        gear.MouseButton1Click:Connect(function()
            if popupOwnedBy(gear) then closePopup() return end
            local height = inner.AbsoluteSize.Y / pxScale() + 2
            placePopup(wrap, gear, width, height, 6, true)
            wrap.Visible = true
            openPopup(wrap, gear, height, function() glyph:SetColor("IconDim") end)
            glyph:SetColor("Icon")
        end)
        return panel
    end

    toggle:Set(opts.Default, true)
    if opts.Default then safe(opts.Callback, true) end
    return toggle
end

-- slider
local function sliderTrack(row)
    local track = fill(row, "Track", {
        Position = UDim2.fromOffset(16, 31), Size = UDim2.new(1, -33, 0, 4), ZIndex = 7,
    })
    corner(track, FULL)
    local bar = fill(track, "Accent", { Size = UDim2.fromScale(0, 1), ZIndex = 7 })
    corner(bar, FULL)
    local function knob()
        local k = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(10, 10),
            BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8, Parent = track,
        })
        corner(k, FULL)
        return k
    end
    return track, bar, knob
end

local function formatter(opts)
    if opts.Format then return opts.Format end
    local places = decimals(opts.Step or 1)
    local suffix = opts.Suffix or ""
    return function(v) return string.format("%." .. places .. "f", v) .. suffix end
end

function Panel:AddSlider(flag, opts)
    flag, opts = args(flag, opts)
    local min, max, step = opts.Min or 0, opts.Max or 100, opts.Step or 1
    local format = formatter(opts)
    local row = self:_row(42, opts)
    rowText(row, opts.Text, { Size = UDim2.new(1, -24, 0, 26) })
    local value = rowText(row, "", {
        Size = UDim2.new(1, -24, 0, 26), TextColor3 = Theme.Value, TextXAlignment = Enum.TextXAlignment.Right,
    })
    local track, bar, makeKnob = sliderTrack(row)
    local knob = makeKnob()
    local clicker = hit(row, { ZIndex = 9 })

    local slider = register(flag, { Type = "Slider", Value = min, Min = min, Max = max }, opts)

    function slider:Set(v, silent)
        v = math.clamp(round(tonumber(v) or min, step), min, max)
        local changed = v ~= self.Value
        self.Value = v
        Library:_set(flag, v)
        local t = (v - min) / math.max(max - min, 1e-9)
        bar.Size = UDim2.fromScale(t, 1)
        knob.Position = UDim2.fromScale(t, 0.5)
        value.Text = format(v)
        if changed and not silent then self:_fire(v) end
    end
    function slider:Save() return self.Value end
    function slider:Load(v) self:Set(v) end

    local function at(p)
        local t = math.clamp((p.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        slider:Set(min + (max - min) * t)
    end
    -- right click or double click types a value in
    local entry = text({
        Class = "TextBox", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 4),
        Size = UDim2.fromOffset(64, 20), BackgroundTransparency = 0, FontFace = Fonts.Medium, TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 10, Parent = row,
    })
    paint(entry, "BackgroundColor3", "Field")
    corner(entry, 4)
    stroke(entry, "Accent", 1)
    local function typeIn()
        entry.Text = tostring(slider.Value)
        entry.Visible, value.Visible = true, false
        entry:CaptureFocus()
    end
    entry.FocusLost:Connect(function()
        local n = tonumber((entry.Text:gsub("[^%d%.%-]", "")))
        if n then slider:Set(n) end
        entry.Visible, value.Visible = false, true
    end)
    clicker.MouseButton2Click:Connect(typeIn)

    local dragging, hovered, lastClick = false, false, 0
    local function showKnob() tween(knob, { BackgroundTransparency = (dragging or hovered) and 0 or 1 }, Motion.Fast) end
    clicker.MouseEnter:Connect(function() hovered = true showKnob() end)
    clicker.MouseLeave:Connect(function() hovered = false showKnob() end)
    clicker.InputBegan:Connect(function(input)
        if not isClick(input) then return end
        if os.clock() - lastClick < 0.3 then return typeIn() end
        lastClick = os.clock()
        dragging = true
        showKnob()
        at(pointer(input))
        trackDrag(at, function() dragging = false showKnob() end)
    end)

    slider:Set(opts.Default or min, true)
    return slider
end

function Panel:AddRange(flag, opts)
    flag, opts = args(flag, opts)
    local min, max, step = opts.Min or 0, opts.Max or 100, opts.Step or 1
    local format = formatter(opts)
    local row = self:_row(42, opts)
    rowText(row, opts.Text, { Size = UDim2.new(1, -24, 0, 26) })
    local value = rowText(row, "", {
        Size = UDim2.new(1, -24, 0, 26), TextColor3 = Theme.Value, TextXAlignment = Enum.TextXAlignment.Right,
    })
    local track, bar, makeKnob = sliderTrack(row)
    local knobs = { makeKnob(), makeKnob() }
    local clicker = hit(row, { ZIndex = 9 })

    local range = register(flag, { Type = "Range", Value = { min, max }, Min = min, Max = max }, opts)

    function range:Set(v, silent)
        local a = math.clamp(round(tonumber(v[1]) or min, step), min, max)
        local b = math.clamp(round(tonumber(v[2]) or max, step), min, max)
        if a > b then a, b = b, a end
        self.Value = { a, b }
        Library:_set(flag, self.Value)
        local span = math.max(max - min, 1e-9)
        local ta, tb = (a - min) / span, (b - min) / span
        bar.Position, bar.Size = UDim2.fromScale(ta, 0), UDim2.fromScale(tb - ta, 1)
        knobs[1].Position, knobs[2].Position = UDim2.fromScale(ta, 0.5), UDim2.fromScale(tb, 0.5)
        value.Text = format(a) .. " – " .. format(b)
        if not silent then self:_fire(a, b) end
    end
    function range:Save() return self.Value end
    function range:Load(v) if type(v) == "table" then self:Set(v) end end

    local dragging, hovered, grabbed = false, false, 1
    local function showKnobs()
        for _, k in ipairs(knobs) do tween(k, { BackgroundTransparency = (dragging or hovered) and 0 or 1 }, Motion.Fast) end
    end
    local function valueAt(p)
        local t = math.clamp((p.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        return min + (max - min) * t
    end
    clicker.MouseEnter:Connect(function() hovered = true showKnobs() end)
    clicker.MouseLeave:Connect(function() hovered = false showKnobs() end)
    clicker.InputBegan:Connect(function(input)
        if not isClick(input) then return end
        local v = valueAt(pointer(input))
        grabbed = math.abs(v - range.Value[1]) <= math.abs(v - range.Value[2]) and 1 or 2
        local function move(p)
            local nv = { range.Value[1], range.Value[2] }
            nv[grabbed] = valueAt(p)
            range:Set(nv)
        end
        dragging = true
        showKnobs()
        move(pointer(input))
        trackDrag(move, function() dragging = false showKnobs() end)
    end)

    range:Set(opts.Default or { min, max }, true)
    return range
end

-- dropdown
function Panel:AddDropdown(flag, opts)
    flag, opts = args(flag, opts)
    local inline = opts.Inline
    local row = self:_row(inline and 32 or 62, opts)
    rowText(row, opts.Text, not inline and { Size = UDim2.new(1, -24, 0, 26) } or nil)

    local props = inline
        and {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 2),
            Size = UDim2.fromOffset(opts.Width or 140, 28), ZIndex = 7,
        }
        or { Position = UDim2.fromOffset(12, 31), Size = UDim2.new(1, -24, 0, 28), ZIndex = 7 }
    local box, face = bordered(row, props, "Field", "FieldBorder", 4)
    local shown = text({
        Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -34, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd,
        TextColor3 = inline and Theme.Label or Theme.Text, ZIndex = 8, Parent = face,
    })
    local chevron = icon(face, "chevron-down", 14, "Icon", 2.3, 8)
    local spin = chevron.Frame
    spin.AnchorPoint = Vector2.new(0.5, 0.5)
    spin.Position = UDim2.new(1, -12, 0.5, 0)
    local clicker = hit(box, { ZIndex = 9 })

    local dropdown = register(flag, {
        Type = "Dropdown", Values = opts.Values or {}, Multi = opts.Multi,
    }, opts)

    -- Action: a list of things to do, nothing stays picked and the box keeps its placeholder
    local action = opts.Action
    if action then dropdown.NoSave = true end

    local function selected(v)
        if action then return false end
        if dropdown.Multi then return table.find(dropdown.Value, v) ~= nil end
        return dropdown.Value == v
    end

    local function display()
        if action then return opts.Placeholder or "Select..." end
        if not dropdown.Multi then return dropdown.Value and tostring(dropdown.Value) or "None" end
        local parts = {}
        for _, v in ipairs(dropdown.Values) do
            if selected(v) then table.insert(parts, tostring(v)) end
        end
        return #parts > 0 and table.concat(parts, ", ") or "None"
    end

    function dropdown:Set(v, silent)
        if self.Multi then
            local picked = {}
            for _, item in ipairs(type(v) == "table" and v or {}) do
                if table.find(self.Values, item) then table.insert(picked, item) end
            end
            self.Value = picked
        else
            self.Value = table.find(self.Values, v) and v or nil
        end
        Library:_set(flag, self.Value)
        shown.Text = display()
        if not silent then self:_fire(self.Value) end
    end
    function dropdown:SetValues(values)
        self.Values = values
        self:Set(self.Value, true)
    end
    function dropdown:Save() return self.Value end
    function dropdown:Load(v) self:Set(v) end

    local function setOpen(open)
        tween(spin, { Rotation = open and 180 or 0 }, Motion.Base)
        paint(box, "BackgroundColor3", open and "Accent" or "FieldBorder")
    end

    clicker.MouseEnter:Connect(function() tween(face, { BackgroundColor3 = Theme.FieldHover }, Motion.Fast) end)
    clicker.MouseLeave:Connect(function() tween(face, { BackgroundColor3 = Theme.Field }, Motion.Fast) end)
    clicker.MouseButton1Click:Connect(function()
        if popupOwnedBy(box) then closePopup() return end
        if #dropdown.Values == 0 then return end
        setOpen(true)
        openList(box, box, dropdown.Values, {
            Selected = selected,
            KeepOpen = dropdown.Multi,
            OnClose = function() setOpen(false) end,
            Pick = function(v)
                if action then return dropdown:_fire(v) end
                if not dropdown.Multi then return dropdown:Set(v) end
                local picked = table.clone(dropdown.Value)
                local at = table.find(picked, v)
                if at then table.remove(picked, at) else table.insert(picked, v) end
                dropdown:Set(picked)
            end,
        })
    end)

    dropdown:Set(opts.Default or (opts.Multi and {} or dropdown.Values[1]), true)
    return dropdown
end

function Panel:AddButtonBox(flag, opts)
    flag, opts = args(flag, opts)
    opts.Action = true
    return self:AddDropdown(flag, opts)
end

-- keybind / colour rows
function Panel:AddKeybind(flag, opts)
    flag, opts = args(flag, opts)
    local row = self:_row(32, opts)
    rowText(row, opts.Text)
    local holder = frame({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(0, 32),
        AutomaticSize = Enum.AutomaticSize.X, ZIndex = 8, Parent = row,
    })
    list(holder, true, 6, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
    local bind, chip = keyChip(holder, flag, opts, 25, 8)
    bind._row = row
    bind._extras = holder
    bind._chip = chip
    return bind, chip
end

function Panel:AddColor(flag, opts)
    flag, opts = args(flag, opts)
    local row = self:_row(32, opts)
    rowText(row, opts.Text)
    local holder = frame({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(16, 32),
        ZIndex = 8, Parent = row,
    })
    list(holder, true, 0, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
    return (swatch(holder, flag, opts, 8))
end

-- buttons
local BUTTON_INK = { Field = "Label", Accent = "CheckInk", Danger = "Danger" }

local function makeButton(parent, opts, props)
    local style = opts.Style or "Field"
    local faceKey = style == "Accent" and "Accent" or "Field"
    props.Text = ""
    props.Class = "TextButton"
    props.BackgroundTransparency = 0
    props.Parent = parent
    local button = text(props)
    paint(button, "BackgroundColor3", faceKey)
    corner(button, 4)

    local ink = BUTTON_INK[style] or "Label"
    local textWidth = measure(opts.Text or "", 11, Fonts.Medium).X
    local width = textWidth + (opts.Icon and 21 or 0)
    local content = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(width, 16), ZIndex = button.ZIndex + 1, Parent = button,
    })
    local glyph
    if opts.Icon then
        glyph = icon(content, opts.Icon, 13, ink, 2, button.ZIndex + 1)
        glyph.Frame.Position = UDim2.fromOffset(1, 1.5)
    end
    local caption = text({
        Position = UDim2.fromOffset(opts.Icon and 21 or 0, 0), Size = UDim2.new(0, textWidth + 2, 1, 0),
        Text = opts.Text or "", FontFace = Fonts.Medium, ZIndex = button.ZIndex + 1, Parent = content,
    })
    paint(caption, "TextColor3", ink)

    local obj = { Frame = button, Disabled = false }
    function obj:SetDisabled(off)
        self.Disabled = off and true or false
        button.Active = not self.Disabled
        caption.TextTransparency = self.Disabled and 0.55 or 0
        if glyph then glyph:SetTransparency(self.Disabled and 0.55 or 0) end
    end
    function obj:SetText(str)
        caption.Text = tostring(str)
    end

    local hoverKey = faceKey == "Accent"
        and function(t) return t.Accent:Lerp(Color3.new(1, 1, 1), 0.12) end
        or "FieldHover"
    button.MouseEnter:Connect(function() if not obj.Disabled then paint(button, "BackgroundColor3", hoverKey) end end)
    button.MouseLeave:Connect(function() paint(button, "BackgroundColor3", faceKey) end)
    button.MouseButton1Click:Connect(function()
        if obj.Disabled then return end
        safe(opts.Callback)
    end)
    obj:SetDisabled(opts.Disabled)
    return obj
end

function Panel:AddButton(opts)
    local row = self:_row(42, opts)
    return makeButton(row, opts, {
        Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 30), ZIndex = 7,
    })
end

function Panel:AddButtons(buttons)
    local row = self:_row(42, buttons)
    local holder = frame({
        Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 30), ZIndex = 7, Parent = row,
    })
    list(holder, true, 8)
    local n, out = #buttons, {}
    for i, opts in ipairs(buttons) do
        out[i] = makeButton(holder, opts, {
            Size = UDim2.new(1 / n, -8 * (n - 1) / n, 1, 0), LayoutOrder = i, ZIndex = 7,
        })
    end
    return table.unpack(out)
end

-- input
function Panel:AddInput(flag, opts)
    flag, opts = args(flag, opts)
    local titled = opts.Text ~= nil
    local row = self:_row(titled and 62 or 46, opts)
    if titled then rowText(row, opts.Text, { Size = UDim2.new(1, -24, 0, 26) }) end
    local edge, face = bordered(row, {
        Position = UDim2.fromOffset(12, titled and 31 or 5), Size = UDim2.new(1, -24, 0, titled and 28 or 30), ZIndex = 7,
    }, "Field", "FieldBorder", 4)
    local left = 10
    if opts.Icon then
        local glyph = icon(face, opts.Icon, 13, "Hint", 2, 8)
        glyph.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
        glyph.Frame.Position = UDim2.new(0, 14.5, 0.5, 0)
        left = 29
    end
    local box = text({
        Class = "TextBox", Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -left - 10, 1, 0),
        Text = opts.Default or "", PlaceholderText = opts.Placeholder or "", PlaceholderColor3 = Theme.Hint,
        TextColor3 = Theme.Text, ClipsDescendants = true, ZIndex = 8, Parent = face,
    })

    local input = register(flag, { Type = "Input", Value = box.Text, Box = box }, opts)

    function input:Set(v, silent)
        v = tostring(v or "")
        if opts.Numeric then v = v:gsub("[^%d%.%-]", "") end
        if opts.MaxLength then v = v:sub(1, opts.MaxLength) end
        self.Value = v
        if box.Text ~= v then box.Text = v end
        Library:_set(flag, v)
        if not silent then self:_fire(v) end
    end
    function input:Save() return self.Value end
    function input:Load(v) self:Set(v) end

    box.Focused:Connect(function() paint(edge, "BackgroundColor3", "Accent") end)
    box.FocusLost:Connect(function(enter)
        paint(edge, "BackgroundColor3", "FieldBorder")
        if opts.Finished then input:Set(box.Text) end
        if enter then safe(opts.Submitted, box.Text) end
    end)
    if not opts.Finished then
        box:GetPropertyChangedSignal("Text"):Connect(function()
            if box.Text ~= input.Value then input:Set(box.Text) end
        end)
    end

    input:Set(box.Text, true)
    return input
end

-- label / custom
function Panel:AddLabel(str, opts)
    opts = opts or {}
    local row = self:_row(20, opts)
    local caption = rowText(row, str, {
        TextColor3 = opts.Color or Theme.Note, TextWrapped = opts.Wrap and true or false,
    })
    if opts.Wrap then
        row.AutomaticSize = Enum.AutomaticSize.Y
        caption.Size = UDim2.new(1, -24, 0, 0)
        caption.AutomaticSize = Enum.AutomaticSize.Y
        caption.TextYAlignment = Enum.TextYAlignment.Top
        pad(row, 0, 3, 0, 4)
    end
    local obj = { Frame = row, Label = caption }
    function obj:SetText(s) caption.Text = tostring(s) end
    function obj:SetVisible(on) row.Visible = on end
    return obj
end

function Panel:AddCustom(height)
    return self:_row(height or 32)
end

-- configs
local function configDir() return Library.Folder .. "/configs" end
local function configPath(name) return configDir() .. "/" .. name .. ".json" end

local function cleanName(name)
    name = tostring(name or ""):gsub("[^%w%s%-_]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return name
end

function Library:Snapshot()
    local data = {}
    for flag, option in pairs(self.Options) do
        if option.Save and not option.NoSave then data[flag] = option:Save() end
    end
    return data
end

function Library:Apply(data)
    if type(data) ~= "table" then return false end
    for flag, value in pairs(data) do
        local option = self.Options[flag]
        if option and option.Load and not option.NoSave then pcall(option.Load, option, value) end
    end
    return true
end

function Library:SaveConfig(name)
    name = cleanName(name)
    if name == "" then return false, "give the config a name first" end
    if not writeJson(configPath(name), self:Snapshot()) then return false, "this executor can't write files" end
    return true
end

function Library:LoadConfig(name)
    local data = readJson(configPath(cleanName(name)))
    if not data then return false, "couldn't read that config" end
    return self:Apply(data)
end

function Library:DeleteConfig(name)
    local path = configPath(cleanName(name))
    if not (canFile and delfile and isfile(path)) then return false end
    return (pcall(delfile, path))
end

function Library:ListConfigs()
    local out = {}
    if not (canFile and listfiles and isfolder and isfolder(configDir())) then return out end
    for _, file in ipairs(listfiles(configDir())) do
        local name = file:gsub("\\", "/"):match("([^/]+)%.json$")
        if name then table.insert(out, name) end
    end
    table.sort(out)
    return out
end

function Library:SetAutoload(name)
    return writeJson(self.Folder .. "/autoload.json", { name = name and cleanName(name) or nil })
end

function Library:GetAutoload()
    local data = readJson(self.Folder .. "/autoload.json")
    return data and data.name or nil
end

function Library:LoadAutoload()
    local name = self:GetAutoload()
    if name then self:LoadConfig(name) end
    return name
end

-- unload
function Library:OnUnload(fn) table.insert(self._onUnload, fn) return fn end

function Library:Unload()
    if self.Unloaded then return end
    self.Unloaded = true
    for _, fn in ipairs(self._onUnload) do pcall(fn) end
    for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
    MainGui:Destroy()
    TopGui:Destroy()
    if env.KittywareUI == self then env.KittywareUI = nil end
end

-- settings pages
local SCALES = { "90%", "100%", "110%", "125%" }

function Window:AddSettings(opts)
    opts = opts or {}
    local window = self

    -- configs
    local configs = self:AddPage({ Name = "Configs", Icon = "folder" })
    local listPanel = configs:AddPanel({ Title = "Configs", Side = 1 })
    local manage = configs:AddPanel({ Title = "Manage", Side = 2 })

    local entries = frame({
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 6,
        Parent = listPanel.Rows,
    })
    entries.LayoutOrder = 1
    list(entries)
    local empty = listPanel:AddLabel("No configs saved yet.")
    empty.Frame.LayoutOrder = 2

    local nameInput = manage:AddInput({ Placeholder = "Config name", Icon = "save", NoSave = true })
    local selectedName

    local load, delete
    local function selectName(name)
        selectedName = name
        local exists = name and table.find(Library:ListConfigs(), name) ~= nil
        load:SetDisabled(not exists)
        delete:SetDisabled(not exists)
    end

    local refresh
    local function rowFor(name, order, autoload)
        local row = hit(entries, { Size = UDim2.new(1, 0, 0, 28), LayoutOrder = order, ZIndex = 7 })
        local tint = fill(row, "Accent", {
            Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 1, -4), BackgroundTransparency = 1,
            ZIndex = 7,
        })
        corner(tint, 4)
        local caption = text({
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -60, 1, 0), Text = name, ZIndex = 8,
            Parent = row,
        })
        paint(caption, "TextColor3", name == selectedName and "Accent" or "Label")
        if name == selectedName then tint.BackgroundTransparency = 0.9 end
        if autoload then
            text({
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 60, 1, 0),
                Text = "autoload", TextSize = 10, TextColor3 = Theme.Hint, TextXAlignment = Enum.TextXAlignment.Right,
                ZIndex = 8, Parent = row,
            })
        end
        row.MouseButton1Click:Connect(function()
            nameInput:Set(name)
            selectName(name)
            refresh()
        end)
    end

    refresh = function()
        for _, child in ipairs(entries:GetChildren()) do
            if child:IsA("GuiObject") then destroy(child) end
        end
        local names, auto = Library:ListConfigs(), Library:GetAutoload()
        for i, name in ipairs(names) do rowFor(name, i, name == auto) end
        empty:SetVisible(#names == 0)
        selectName(selectedName)
    end

    manage:AddButton({ Text = "Save", Icon = "save", Style = "Accent", Callback = function()
        local ok, err = Library:SaveConfig(nameInput.Value)
        if ok then
            selectedName = cleanName(nameInput.Value)
            Library:Notify("Saved " .. selectedName)
            refresh()
        else
            Library:Notify(err)
        end
    end })
    load, delete = manage:AddButtons({
        { Text = "Load", Icon = "download", Callback = function()
            if selectedName and Library:LoadConfig(selectedName) then Library:Notify("Loaded " .. selectedName) end
        end },
        { Text = "Delete", Icon = "trash", Callback = function()
            if selectedName and Library:DeleteConfig(selectedName) then
                Library:Notify("Deleted " .. selectedName)
                selectedName = nil
                nameInput:Set("")
                refresh()
            end
        end },
    })
    manage:AddButtons({
        { Text = "Refresh", Icon = "refresh", Callback = function() refresh() end },
        { Text = "Autoload", Icon = "pin", Callback = function()
            if not selectedName then return Library:Notify("Pick a config first") end
            local current = Library:GetAutoload()
            local name = current ~= selectedName and selectedName or nil
            Library:SetAutoload(name)
            Library:Notify(name and ("Autoloading " .. name) or "Autoload cleared")
            refresh()
        end },
    })
    nameInput:OnChanged(function(v) selectName(cleanName(v)) end)
    refresh()

    -- settings
    local settings = self:AddPage({ Name = "Settings", Icon = "settings" })
    local interface = settings:AddPanel({ Title = "Interface", Side = 1 })
    local accent = settings:AddPanel({ Title = "Accent", Side = 2 })
    local about = settings:AddPanel({ Title = "About", Side = 2 })

    interface:AddKeybind("ui_menu_key", {
        Text = "Menu key", Default = Library.MenuKey, Modes = false, ShowInList = false,
        Callback = function(key) Library.MenuKey = key or Enum.KeyCode.Unknown end,
    })
    interface:AddDropdown("ui_scale", {
        Text = "UI scale", Values = SCALES, Default = "100%", Inline = true,
        Callback = function(v) Library:SetScale((tonumber(v:match("%d+")) or 100) / 100) end,
    })
    interface:AddToggle("ui_animations", {
        Text = "Animations", Default = true, Callback = function(on) Library.Animations = on end,
    })
    interface:AddToggle("ui_watermark", {
        Text = "Watermark", Default = opts.Watermark or false, Callback = function(on) Library:SetWatermark(on) end,
    })
    interface:AddToggle("ui_keybinds", {
        Text = "Keybind list", Default = opts.KeybindList or false, Callback = function(on) Library:SetKeybindList(on) end,
    })
    interface:AddToggle("ui_notifications", {
        Text = "Notifications", Default = true, Callback = function(on) Library.Notifications = on end,
    })
    interface:AddToggle("ui_free_mouse", {
        Text = "Unlock mouse", Default = Library.FreeMouse,
        Tooltip = "frees the cursor from shift lock and first person while the menu is open. off keeps shift lock working",
        Callback = function(on) Library:SetFreeMouse(on) end,
    })

    local accentColor = accent:AddColor("ui_accent", {
        Text = "Accent color", Default = Theme.Accent,
        Callback = function(c) Library:SetAccent(c) end,
    })

    -- selected dot: a thin lighter ring, a dark gap, then the dot, all solid circles so the edges stay smooth
    local dots = accent:AddCustom(30)
    local marks = {}
    local function circle(x, size, colour, z, parent)
        local c = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 14), Size = UDim2.fromOffset(size, size),
            BackgroundColor3 = colour, BorderSizePixel = 0, ZIndex = z, Parent = parent,
        })
        corner(c, FULL)
        return c
    end
    local function markDot()
        local preset = table.find(Library.Accents, Theme.Accent) ~= nil
        for i, m in ipairs(marks) do
            local on = (m.custom and not preset) or Library.Accents[i] == Theme.Accent
            if on and not m.ring.Visible then
                m.pop.Scale = 0.7
                tween(m.pop, { Scale = 1 }, Motion.Slow, Enum.EasingStyle.Back)
            end
            m.ring.Visible = on
        end
    end
    local function selectionRing(x)
        local ring = circle(x, 23, Theme.Accent, 7, dots)
        paint(ring, "BackgroundColor3", function(t) return t.Accent:Lerp(Color3.new(1, 1, 1), 0.22) end)
        ring.Visible = false
        local gap = circle(0, 20, rgb(14, 14, 14), 7, ring)
        gap.Position = UDim2.fromScale(0.5, 0.5)
        return ring
    end
    local function dotButton(x)
        return hit(dots, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 14), Size = UDim2.fromOffset(24, 24),
            ZIndex = 10,
        })
    end

    for i, colour in ipairs(Library.Accents) do
        local x = 20.5 + (i - 1) * 28
        local ring = selectionRing(x)
        circle(x, 16, colour, 8, dots)
        marks[i] = { ring = ring, pop = new("UIScale", { Parent = ring }) }
        dotButton(x).MouseButton1Click:Connect(function() accentColor:Set(colour) end)
    end

    -- custom: a hue dot with the current accent in the middle, opens the picker. it takes the ring
    -- whenever the accent isn't one of the presets
    do
        local x = 20.5 + #Library.Accents * 28
        local ring = selectionRing(x)
        local wheel = circle(x, 16, Color3.new(1, 1, 1), 8, dots)
        local hues = {}
        for k = 0, 6 do table.insert(hues, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6 % 1, 0.75, 1))) end
        new("UIGradient", { Color = ColorSequence.new(hues), Rotation = 45, Parent = wheel })
        local middle = circle(0, 7, Theme.Accent, 9, wheel)
        middle.Position = UDim2.fromScale(0.5, 0.5)
        paint(middle, "BackgroundColor3", "Accent")
        stroke(middle, "Panel", 1.5)
        table.insert(marks, { ring = ring, pop = new("UIScale", { Parent = ring }), custom = true })

        -- a drag fires many times a frame and every accent change repaints the whole ui, so batch them
        local pending = nil
        local function apply(c)
            if c == Theme.Accent then return end
            local queued = pending ~= nil
            pending = c
            if queued then return end
            task.defer(function()
                local latest = pending
                pending = nil
                accentColor:Set(latest)
            end)
        end

        local button = dotButton(x)
        button.MouseButton1Click:Connect(function()
            if popupOwnedBy(button) then closePopup() return end
            openPicker(button, button, function() return Theme.Accent, 0 end, apply, false)
        end)
    end
    Library:OnTheme(markDot)
    markDot()

    about:AddButton({ Text = opts.UnloadText or "Unload", Icon = "power", Style = "Danger", Callback = function()
        Library:Unload()
    end })

    return configs, settings
end

-- cards
-- the key prompt and the loader: the window's header on a small card, faded as one through a canvas group
local function makeCard(width, height, subtitle)
    local holder = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(width, height),
        Visible = false, ZIndex = 85, Parent = TopGui,
    })
    shadow(holder)
    local shade = holder:FindFirstChildWhichIsA("ImageLabel")
    local scale = new("UIScale", { Parent = holder })
    local group = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 85, Parent = holder })
    paint(group, "BackgroundColor3", "Body")
    corner(group, 8)
    hit(group, { ZIndex = 85 })
    new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Modal = true, Parent = group })

    fill(group, "Header", { Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 86 })
    fill(group, "Divider", { Position = UDim2.fromOffset(0, HEADER_H), Size = UDim2.new(1, 0, 0, 1), ZIndex = 86 })
    local logo = icon(group, "cat", 18, "Accent", 2, 87)
    logo.Frame.Position = UDim2.fromOffset(15, 14)
    local brand = text({
        Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -60, 0, HEADER_H), RichText = true,
        FontFace = Fonts.Medium, TextSize = 13, TextColor3 = Theme.Text, ZIndex = 87, Parent = group,
    })
    paint(brand, "Text", brandText("Kitty", "ware"))
    text({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0.5, 0, 0, HEADER_H),
        Text = subtitle or "", TextColor3 = Theme.Hint, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 87,
        Parent = group,
    })

    local grip = hit(group, { Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 88 })
    grip.InputBegan:Connect(function(input)
        if not isClick(input) then return end
        local start, from = pointer(input), holder.Position
        trackDrag(function(p)
            local d = (p - start) / pxScale()
            holder.Position = UDim2.new(from.X.Scale, from.X.Offset + d.X, from.Y.Scale, from.Y.Offset + d.Y)
        end)
    end)

    local obj = { Frame = holder, Group = group, Closed = false }
    function obj:Show()
        if self.Closed then return end
        holder.Visible = true
        group.GroupTransparency, scale.Scale = 1, 0.94
        tween(group, { GroupTransparency = 0 }, Motion.Slow)
        tween(scale, { Scale = 1 }, Motion.Slow)
    end
    function obj:Close(dx)
        if self.Closed then return end
        self.Closed = true
        tween(group, { GroupTransparency = 1 }, Motion.Slow)
        if shade then tween(shade, { ImageTransparency = 1 }, Motion.Slow) end
        if dx then tween(holder, { Position = holder.Position + UDim2.fromOffset(dx, 0) }, Motion.Slow) end
        task.delay(Motion.Slow + 0.05, function() destroy(holder) end)
    end
    return obj
end

local function cardLine(group, y, label, value)
    text({
        Position = UDim2.fromOffset(16, y), Size = UDim2.new(0.5, -16, 0, 18), Text = label, TextColor3 = Theme.Note,
        ZIndex = 87, Parent = group,
    })
    return text({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, y), Size = UDim2.new(0.5, 0, 0, 18),
        Text = value, FontFace = Fonts.Medium, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 87, Parent = group,
    })
end

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- key system
-- Key is a string, a list of strings, or a function that gets the typed key and returns true
local function keyMatches(rule, key)
    if key == "" then return false end
    if type(rule) == "function" then
        local ok, res = pcall(rule, key)
        return ok and res == true
    end
    if type(rule) == "table" then return table.find(rule, key) ~= nil end
    return key == tostring(rule)
end

function Library:KeySystem(opts)
    opts = opts or {}
    local rule, discord = opts.Key, tostring(opts.Discord or "")
    local done = false
    local function pass(key)
        if done then return end
        done = true
        if canFile then
            pcall(function()
                ensureFolder(Library.Folder)
                writefile(Library.Folder .. "/key.txt", key)
            end)
        end
        safe(opts.Verified, key)
    end

    -- a key that worked last time skips the prompt; the old lib's files count too
    if canFile then
        for _, path in ipairs({ self.Folder .. "/key.txt", "KittyWare/key.txt", "kittyware_key.txt" }) do
            local ok, saved = pcall(function() return isfile(path) and readfile(path) end)
            if ok and type(saved) == "string" and keyMatches(rule, trim(saved)) then
                pass(trim(saved))
                return
            end
        end
    end

    local c = makeCard(320, 214, "key system")
    local g = c.Group
    text({
        Position = UDim2.fromOffset(16, 56), Size = UDim2.new(1, -32, 0, 16),
        Text = opts.Note or (discord ~= "" and "Join the Discord for a key" or "Enter your key"),
        TextColor3 = Theme.Note, ZIndex = 87, Parent = g,
    })
    local link = text({
        Class = "TextButton", Position = UDim2.fromOffset(16, 74), Size = UDim2.new(1, -32, 0, 16), Text = discord,
        FontFace = Fonts.Medium, ZIndex = 87, Parent = g,
    })
    paint(link, "TextColor3", "Accent")

    local edge, face = bordered(g, {
        Position = UDim2.fromOffset(16, 100), Size = UDim2.new(1, -32, 0, 30), ZIndex = 87,
    }, "Field", "FieldBorder", 4)
    local box = text({
        Class = "TextBox", Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0),
        PlaceholderText = "Paste your key", PlaceholderColor3 = Theme.Hint, TextColor3 = Theme.Text,
        ClipsDescendants = true, ZIndex = 88, Parent = face,
    })
    local status = text({
        Position = UDim2.fromOffset(16, 182), Size = UDim2.new(1, -32, 0, 18), TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 87, Parent = g,
    })
    local function say(str, key)
        status.Text = str
        paint(status, "TextColor3", key)
    end

    local function copy()
        local clip = setclipboard or toclipboard
        if clip and pcall(clip, discord) then
            say("Discord link copied", "Accent")
        else
            say("Join: " .. discord, "Note")
        end
    end
    local function verify()
        if done or c.Closed then return end
        local key = trim(box.Text)
        if keyMatches(rule, key) then
            say("Key accepted, loading...", "Health")
            task.delay(0.4, function()
                c:Close()
                pass(key)
            end)
        else
            say(key == "" and "Paste a key first" or "Invalid key, get one in the Discord", "Danger")
            box.Text = ""
        end
    end

    local half = (320 - 32 - 8) / 2
    makeButton(g, { Text = "Copy Discord", Callback = copy, Disabled = discord == "" }, {
        Position = UDim2.fromOffset(16, 140), Size = UDim2.fromOffset(half, 30), ZIndex = 87,
    })
    makeButton(g, { Text = "Check key", Icon = "check", Style = "Accent", Callback = verify }, {
        Position = UDim2.fromOffset(16 + half + 8, 140), Size = UDim2.fromOffset(half, 30), ZIndex = 87,
    })
    link.MouseButton1Click:Connect(copy)
    box.Focused:Connect(function() paint(edge, "BackgroundColor3", "Accent") end)
    box.FocusLost:Connect(function(enter)
        paint(edge, "BackgroundColor3", "FieldBorder")
        if enter then verify() end
    end)
    c:Show()
end

-- loader
function Library:Loader(opts)
    opts = opts or {}
    local c = makeCard(300, 160, opts.Title or "loader")
    local g = c.Group
    cardLine(g, 58, "Script", tostring(opts.Script or "Universal"))
    cardLine(g, 80, "User", LocalPlayer.Name)

    local half = (300 - 32 - 8) / 2
    makeButton(g, { Text = "Close", Callback = function()
        c:Close(-60)
        safe(opts.OnClose)
    end }, { Position = UDim2.fromOffset(16, 112), Size = UDim2.fromOffset(half, 30), ZIndex = 87 })
    makeButton(g, { Text = "Login", Icon = "check", Style = "Accent", Callback = function()
        c:Close(60)
        safe(opts.OnLogin)
    end }, { Position = UDim2.fromOffset(16 + half + 8, 112), Size = UDim2.fromOffset(half, 30), ZIndex = 87 })

    if not opts.Hidden then c:Show() end
    return c
end

-- mobile
function Window:FitScreen(on)
    self._fit = on ~= false
    if not self._fit then
        Library:SetScale(1)
        self._root.Position = UDim2.fromScale(0.5, 0.5)
        return
    end
    local view = MainGui.AbsoluteSize
    if view.X < 1 then return end
    local s = math.min((view.X - 30) / WIN_W, (view.Y - 30) / WIN_H) / Library.BaseScale
    Library:SetScale(math.min(s, 1))
    self._root.Position = UDim2.fromScale(0.5, 0.5)
    if not self._fitHooked then
        self._fitHooked = true
        connect(MainGui:GetPropertyChangedSignal("AbsoluteSize"), function()
            if self._fit then self:FitScreen(true) end
        end)
    end
end

-- a round button to open and close the menu on touch screens; drag it to move it
function Window:SetMobileButton(on)
    if self._mobile then
        self._mobile.Visible = on and true or false
        return
    end
    if not on then return end
    local button = hit(TopGui, {
        Position = UDim2.new(0, 16, 0.45, 0), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 0, ZIndex = 75,
    })
    paint(button, "BackgroundColor3", "Panel")
    corner(button, FULL)
    stroke(button, "PanelBorder", 1)
    local mark = icon(button, "cat", 20, "Accent", 2, 76).Frame
    mark.AnchorPoint = Vector2.new(0.5, 0.5)
    mark.Position = UDim2.fromScale(0.5, 0.5)

    button.InputBegan:Connect(function(input)
        if not isClick(input) then return end
        local start, from, moved = pointer(input), button.Position, false
        trackDrag(function(p)
            local d = (p - start) / pxScale()
            if d.Magnitude > 6 then moved = true end
            if moved then
                button.Position = UDim2.new(from.X.Scale, from.X.Offset + d.X, from.Y.Scale, from.Y.Offset + d.Y)
            end
        end, function()
            if not moved then self:Toggle() end
        end)
    end)
    self._mobile = button
end

-- font and text size, for everything on screen and everything made after
do
    local family, shift = FAMILY, 0

    local function restyle(d)
        if not (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) then return end
        local f = d.FontFace
        if f.Family ~= family then d.FontFace = Font.new(family, f.Weight, f.Style) end
        local base = d:GetAttribute("kwSize")
        if shift ~= 0 or base then
            base = base or d.TextSize
            d:SetAttribute("kwSize", base)
            d.TextSize = base + shift
        end
    end
    local function all()
        for _, gui in ipairs({ MainGui, TopGui }) do
            for _, d in ipairs(gui:GetDescendants()) do restyle(d) end
        end
    end
    for _, gui in ipairs({ MainGui, TopGui }) do
        connect(gui.DescendantAdded, function(d)
            if family ~= FAMILY or shift ~= 0 then restyle(d) end
        end)
    end

    -- an Enum.Font, a font name, a Font, or nil for inter again
    function Library:SetFont(font)
        local ok, f = pcall(function()
            if font == nil then return Font.new(FAMILY) end
            if typeof(font) == "Font" then return font end
            if typeof(font) == "EnumItem" then return Font.fromEnum(font) end
            local found, enum = pcall(function() return Enum.Font[font] end)
            if found and enum then return Font.fromEnum(enum) end
            return Font.new(tostring(font))
        end)
        if not ok or not f then return end
        family = f.Family
        Fonts.Regular = Font.new(family, Enum.FontWeight.Regular)
        Fonts.Medium = Font.new(family, Enum.FontWeight.Medium)
        Fonts.Semibold = Font.new(family, Enum.FontWeight.SemiBold)
        Library._brandW = nil
        all()
    end

    -- 12 is the stock size; everything moves up or down by the difference
    function Library:SetTextSize(size)
        shift = math.floor((tonumber(size) or 12) - 12 + 0.5)
        Library._brandW = nil
        all()
    end
end

-- config loader
-- the configs in one folder as a list, with load / delete / save / create under it
function Panel:AddConfigLoader(opts)
    opts = opts or {}
    local folder = opts.Folder or (Library.Folder .. "/configs")
    local ext = opts.Extension or ".json"
    local save = opts.Save or function(path) return writeJson(path, Library:Snapshot()) end
    local load = opts.Load or function(path) return Library:Apply(readJson(path)) end
    local function pathOf(name) return folder .. "/" .. name .. ext end

    local function names()
        local out = {}
        if not (canFile and listfiles and isfolder and isfolder(folder)) then return out end
        local pattern = "([^/]+)" .. ext:gsub("%p", "%%%0") .. "$"
        for _, file in ipairs(listfiles(folder)) do
            local name = file:gsub("\\", "/"):match(pattern)
            if name then table.insert(out, name) end
        end
        table.sort(out)
        return out
    end

    local entries = self:_row(0, opts)
    entries.AutomaticSize = Enum.AutomaticSize.Y
    list(entries)
    local empty = self:AddLabel("No configs yet.")
    local nameInput = self:AddInput({ Placeholder = "Config name", Icon = "save", NoSave = true })
    local selected

    local refresh
    local function rowFor(name, order)
        local row = hit(entries, { Size = UDim2.new(1, 0, 0, 28), LayoutOrder = order, ZIndex = 7 })
        local tint = fill(row, "Accent", {
            Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 1, -4),
            BackgroundTransparency = name == selected and 0.9 or 1, ZIndex = 7,
        })
        corner(tint, 4)
        local caption = text({
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Text = name, ZIndex = 8, Parent = row,
        })
        paint(caption, "TextColor3", name == selected and "Accent" or "Label")
        row.MouseButton1Click:Connect(function()
            selected = name
            nameInput:Set(name, true)
            refresh()
        end)
    end

    refresh = function()
        for _, child in ipairs(entries:GetChildren()) do
            if child:IsA("GuiObject") then destroy(child) end
        end
        local found = names()
        if selected and not table.find(found, selected) then selected = nil end
        for i, name in ipairs(found) do rowFor(name, i) end
        empty:SetVisible(#found == 0)
    end

    local function write(name)
        ensureFolder(folder)
        local ok, err = pcall(save, pathOf(name))
        if ok and err ~= false then
            selected = name
            Library:Notify("Saved " .. name)
        else
            Library:Notify("Couldn't save " .. name)
        end
        refresh()
    end

    self:AddButtons({
        { Text = "Load", Icon = "download", Callback = function()
            if not selected then return Library:Notify("Pick a config first") end
            local ok, res = pcall(load, pathOf(selected))
            if ok and res ~= false then
                Library:Notify("Loaded " .. selected)
                safe(opts.Callback, selected)
            else
                Library:Notify("Couldn't load " .. selected)
            end
        end },
        { Text = "Delete", Icon = "trash", Callback = function()
            if not selected then return Library:Notify("Pick a config first") end
            if canFile and delfile and pcall(delfile, pathOf(selected)) then
                Library:Notify("Deleted " .. selected)
                selected = nil
                nameInput:Set("", true)
            end
            refresh()
        end },
    })
    self:AddButtons({
        { Text = "Save", Icon = "save", Callback = function()
            if not selected then return Library:Notify("Pick a config to save over") end
            write(selected)
        end },
        { Text = "Create", Icon = "folder", Style = "Accent", Callback = function()
            local name = cleanName(nameInput.Value)
            if #name < 1 or #name > 30 then return Library:Notify("Name it first, up to 30 letters") end
            write(name)
        end },
    })
    self:AddButton({ Text = "Refresh", Icon = "refresh", Callback = function() refresh() end })
    refresh()
    return { Refresh = refresh }
end

-- old api
-- the lowercase calls from the first kittyware lib (library:new, window:page, page:section,
-- section:toggle and the rest) built on this one, so scripts written for it run as they are
do
    local Old, OldPage, OldMulti, OldSection = {}, {}, {}, {}
    OldMulti.__index, OldSection.__index = OldMulti, OldSection

    -- scripts that drew their own page reached into the old page's frames: page is the content area,
    -- left and right the two columns. read lazily so pages that never ask don't get a canvas
    local PAGE_FIELDS = {
        page = function(self) return self.native:AddCanvas() end,
        left = function(self) return self.native._plain and self.native._plain.Left or nil end,
        right = function(self) return self.native._plain and self.native._plain.Right or nil end,
    }
    OldPage.__index = function(self, k)
        local field = PAGE_FIELDS[k]
        if field then return field(self) end
        return OldPage[k]
    end

    -- the old lib took every spelling of every option (name, Name, pagename, PageName...), so match on lowercase
    local function lower(props)
        local out = {}
        for k, v in pairs(type(props) == "table" and props or {}) do out[tostring(k):lower()] = v end
        return out
    end
    local function pick(p, ...)
        for _, k in ipairs({ ... }) do
            if p[k] ~= nil then return p[k] end
        end
        return nil
    end
    local function nameOf(p, fallback)
        return tostring(pick(p, "name", "page", "pagename") or fallback)
    end
    local function callbackOf(p, ...)
        local fn = pick(p, "callback", ...)
        return type(fn) == "function" and fn or function() end
    end
    local function sideOf(p)
        local side = tostring(pick(p, "side", "sectionside") or "left"):lower()
        return side == "right" and 2 or 1
    end
    local function toKey(key)
        if type(key) == "table" and key[1] and key[2] then
            local ok, enum = pcall(function() return Enum[key[1]][key[2]] end)
            return ok and enum or nil
        end
        return typeof(key) == "EnumItem" and key or nil
    end
    local function keyInfo(key)
        if not key then return { nil, nil } end
        return { key.EnumType == Enum.KeyCode and "KeyCode" or "UserInputType", key.Name }
    end

    -- pages without an icon get one from their name
    local NAME_ICONS = {
        { "aim", "crosshair" }, { "legit", "crosshair" }, { "combat", "swords" }, { "fight", "swords" },
        { "rage", "flame" }, { "macro", "keyboard" }, { "bind", "keyboard" }, { "music", "music" },
        { "song", "music" }, { "notif", "bell" }, { "alert", "bell" },
        { "visual", "eye" }, { "esp", "eye" }, { "render", "eye" }, { "world", "globe" }, { "player", "user" },
        { "local", "user" }, { "move", "sliders" }, { "config", "folder" }, { "setting", "settings" },
        { "christ", "candycane" }, { "xmas", "candycane" }, { "winter", "snowflake" },
        { "home", "cat" }, { "main", "cat" }, { "misc", "layers" },
    }
    local function iconFor(name)
        local n = name:lower()
        for _, pair in ipairs(NAME_ICONS) do
            if n:find(pair[1], 1, true) then return pair[2] end
        end
        return "layers"
    end

    -- window
    local LIVE = {
        toggled = function(self) return self.window.Visible end,
        key = function() return Library.MenuKey end,
        destroyed = function() return Library.Unloaded end,
        keyverified = function(self) return not self.window._locked end,
        theme = function() return { accent = Theme.Accent } end,
    }
    Old.__index = function(self, k)
        if LIVE[k] then return LIVE[k](self) end
        return Old[k]
    end

    function Library:new(props)
        local p = lower(props)
        local name = tostring(pick(p, "name", "uiname", "username") or "Kittyware")
        local accent = pick(p, "color", "maincolor", "accent")
        if typeof(accent) == "Color3" then Library:SetAccent(accent) end
        local key = pick(p, "key", "correctkey", "truekey", "licensekey")

        -- "kittyware ..." keeps the two-tone name, anything else is shown as it is
        local title, suffix = name, ""
        if name:lower():sub(1, 9) == "kittyware" then title, suffix = name:sub(1, 5), name:sub(6) end

        local window = Library:CreateWindow({
            Title = title, Suffix = suffix, Footer = pick(p, "footer"), Intro = pick(p, "intro"),
            Key = type(key) == "string" and key ~= "" and key or nil,
            Discord = pick(p, "discord", "invite", "discordlink") or "",
        })
        local font, size = pick(p, "font"), pick(p, "textsize")
        if font then Library:SetFont(font) end
        if size then Library:SetTextSize(size) end

        return setmetatable({
            window = window, screen = MainGui, pages = {}, pointers = {}, labels = {},
            connections = Library._conns, x = true, y = true,
            isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
        }, Old)
    end

    function Old:toggle()
        local window = self.window
        if self.x == false and self.y == false and not window._locked and not window._intro then
            window.Visible = not window.Visible
            window._root.Visible = window.Visible
            render.sync()
            if not window.Visible then closePopup(true) end
            return
        end
        window:Toggle()
    end

    function Old:optimizemobile(on) self.window:FitScreen(on ~= false) end
    function Old:togglemobilebutton(on) self.window:SetMobileButton(on) end
    function Old:destroy() Library:Unload() end
    function Old:closewindows() closePopup(true) end
    function Old:settoggle(side, on) if side == "x" then self.x = on else self.y = on end end
    function Old:setfont(font) Library:SetFont(font) end
    function Old:settextsize(size) Library:SetTextSize(size) end

    function Old:settheme(name, color)
        if tostring(name):lower() == "accent" then return Library:SetAccent(color) end
        if Theme[name] ~= nil then Library:SetTheme({ [name] = color }) end
    end

    function Old:setkey(key)
        key = toKey(key)
        if not key then return end
        local chip = Library.Options.ui_menu_key
        if chip then chip:SetKey(key) else Library.MenuKey = key end
    end

    function Old:watermark()
        local wm = {}
        function wm:update(content)
            local parts = {}
            for k, v in pairs(content or {}) do table.insert(parts, tostring(k) .. ": " .. tostring(v)) end
            Library:SetWatermarkText(table.concat(parts, "   "))
        end
        function wm:updateside(side) Library:SetWatermarkSide(side) end
        function wm:toggle(on) Library:SetWatermark(on) end
        return wm
    end

    function Old:loader(props)
        local p = lower(props)
        local c = Library:Loader({
            Title = pick(p, "name", "loadername"), Script = pick(p, "scriptname"), Hidden = true,
            OnClose = callbackOf(p, "close", "closecallback"), OnLogin = callbackOf(p, "login", "logincallback"),
        })
        return { outline = c.Frame, toggle = function() c:Show() end }
    end

    -- configs: page pointer -> section pointer -> element pointer -> value, same as the old files.
    -- multi sections nest one level deeper, which the old lib dropped on the floor
    local function collect(tree)
        local out = {}
        for k, v in pairs(tree) do
            if type(v) == "table" and type(v.set) == "function" then
                local cur = v.current
                if typeof(cur) == "Color3" then cur = { cur.R, cur.G, cur.B } end
                out[k] = cur
            elseif type(v) == "table" then
                out[k] = collect(v)
            end
        end
        return out
    end
    local function spread(tree, data)
        for k, v in pairs(data) do
            local node = tree[k]
            if type(node) == "table" and type(node.set) == "function" then
                if v ~= nil then pcall(node.set, node, v) end
            elseif type(node) == "table" and type(v) == "table" then
                spread(node, v)
            end
        end
    end

    function Old:saveconfig() return HttpService:JSONEncode(collect(self.pointers)) end

    function Old:loadconfig(path)
        if type(path) ~= "string" or path == "" then return false, "Config path is empty" end
        local ok, contents = pcall(readfile, path)
        if not ok or type(contents) ~= "string" or contents == "" then return false, "Config file is missing or empty" end
        local decoded
        ok, decoded = pcall(HttpService.JSONDecode, HttpService, contents)
        if not ok or type(decoded) ~= "table" then return false, "Config file contains invalid JSON" end
        spread(self.pointers, decoded)
        return true, contents
    end

    -- pages and sections
    local function point(owner, p, obj)
        local ptr = pick(p, "pointer", "pointername")
        if ptr and owner.pointers then owner.pointers[tostring(ptr)] = obj end
        return obj
    end

    function Old:page(props)
        local p = lower(props)
        local name = nameOf(p, "page")
        local page = self.window:AddPage({ Name = name, Icon = pick(p, "icon") or iconFor(name), Tooltip = pick(p, "tooltip") })
        local op = setmetatable({ library = self, native = page, name = name, pointers = {} }, OldPage)
        table.insert(self.pages, op)
        point(self, p, op.pointers)
        return op
    end

    function OldPage:openpage() self.library.window:SelectPage(self.native) end

    function OldPage:section(props)
        local p = lower(props)
        local panel = self.native:AddPanel({ Title = nameOf(p, "section"), Side = sideOf(p) })
        local sec = setmetatable({ library = self.library, native = panel, pointers = {} }, OldSection)
        point(self, p, sec.pointers)
        return sec
    end

    function OldPage:multisection(props)
        local p = lower(props)
        local multi = self.native:AddMultiPanel({ Title = nameOf(p, "section"), Side = sideOf(p) })
        local om = setmetatable({ library = self.library, native = multi, pointers = {} }, OldMulti)
        point(self, p, om.pointers)
        return om
    end

    function OldMulti:section(props)
        local p = lower(props)
        local section = self.native:AddSection(nameOf(p, "section"))
        Library:AddTooltip(section._label, pick(p, "tooltip"))
        local sec = setmetatable({ library = self.library, native = section, pointers = {} }, OldSection)
        point(self, p, sec.pointers)
        return sec
    end

    -- elements: each one keeps .current and :set like before
    local function element(section, p, current)
        return point(section, p, { library = section.library, current = current })
    end

    function OldSection:toggle(props)
        local p = lower(props)
        local cb = callbackOf(p)
        local def = pick(p, "def", "default", "toggle", "toggled") and true or false
        local e = element(self, p, def)
        local nm = nameOf(p, "toggle")
        local native = self.native:AddToggle({
            Text = nm, Tooltip = pick(p, "tooltip"),
            Callback = function(v) e.current = v cb(v) end,
        })
        native:Set(def, true)
        e.native = native
        e.name = nm
        e.callback = cb
        e.row = native._row
        e.extras = native._extras
        function e:set(v) if v ~= nil then native:Set(v) end end
        return e
    end

    function OldSection:button(props)
        local p = lower(props)
        local native = self.native:AddButton({
            Text = tostring(pick(p, "name") or "button"), Tooltip = pick(p, "tooltip"), Callback = callbackOf(p),
        })
        return { library = self.library, native = native }
    end

    function OldSection:slider(props)
        local p = lower(props)
        local cb = callbackOf(p)
        local min, max = tonumber(pick(p, "min", "minimum")) or 0, tonumber(pick(p, "max", "maximum")) or 100
        local places = tonumber(pick(p, "rounding", "round", "decimals"))
        local step = places and places > 0 and 10 ^ -places or 1
        local def = math.clamp(tonumber(pick(p, "def", "default")) or 0, min, max)
        local e = element(self, p, def)
        e.min, e.max = min, max
        local native = self.native:AddSlider({
            Text = nameOf(p, "slider"), Min = min, Max = max, Step = step, Default = def,
            Suffix = tostring(pick(p, "measurement", "digit", "calc") or ""), Tooltip = pick(p, "tooltip"),
            Callback = function(v) e.current = v cb(v) end,
        })
        e.current, e.native = native.Value, native
        function e:set(v) native:Set(tonumber(v) or min) end
        return e
    end

    function OldSection:dropdown(props)
        local p = lower(props)
        local cb = callbackOf(p)
        local options = pick(p, "options", "settings") or {}
        local def = pick(p, "def", "default")
        local e = element(self, p, def)
        e.options = options
        local native = self.native:AddDropdown({
            Text = nameOf(p, "dropdown"), Values = options, Default = def ~= "" and def or nil,
            Tooltip = pick(p, "tooltip"), Callback = function(v) e.current = v cb(v) end,
        })
        e.current, e.native = native.Value, native
        function e:set(v) if table.find(options, v) then native:Set(v) end end
        return e
    end

    function OldSection:buttonbox(props)
        local p = lower(props)
        local cb = callbackOf(p)
        local options = pick(p, "options", "settings") or {}
        local e = element(self, p, pick(p, "def", "default") or "")
        e.options = options
        e.native = self.native:AddButtonBox({
            Text = nameOf(p, "buttonbox"), Values = options, Tooltip = pick(p, "tooltip"),
            Callback = function(v) e.current = v cb(v) end,
        })
        function e:set(v)
            if not table.find(options, v) then return end
            e.current = tostring(v)
            cb(e.current)
        end
        return e
    end

    function OldSection:multibox(props)
        local p = lower(props)
        local cb = callbackOf(p)
        local options = pick(p, "options", "settings") or {}
        local def = pick(p, "def", "default") or {}
        local e = element(self, p, def)
        e.options = options
        local native = self.native:AddDropdown({
            Text = nameOf(p, "multibox"), Values = options, Multi = true, Default = def, Tooltip = pick(p, "tooltip"),
            Callback = function(v) e.current = v cb(v) end,
        })
        e.current, e.native = native.Value, native
        function e:set(v) if type(v) == "table" then native:Set(v) end end
        return e
    end

    function OldSection:textbox(props)
        local p = lower(props)
        local cb = callbackOf(p)
        local def = tostring(pick(p, "def", "default") or "")
        local e = element(self, p, def)
        local native = self.native:AddInput({
            Text = nameOf(p, "textbox"), Default = def, Placeholder = pick(p, "placeholder", "placeholdertext") or "",
            Finished = true, Tooltip = pick(p, "tooltip"), Callback = function(v) e.current = v cb(v) end,
        })
        e.native, e.tbox = native, native.Box
        function e:set(v) native:Set(v) end
        return e
    end

    function OldSection:keybind(props)
        local p = lower(props)
        local cb = callbackOf(p)
        local changed = pick(p, "changecallback")
        local def = toKey(pick(p, "def", "default"))
        local e = element(self, p, keyInfo(def))
        local nm = nameOf(p, "keybind")
        local allowed = pick(p, "allowed") or 1
        local native
        native = self.native:AddKeybind({
            Text = nm, Default = def, Modes = false, Tooltip = pick(p, "tooltip"),
            KeyboardOnly = allowed ~= 1,
            Pressed = function() cb(native.Value) end,
            Callback = function(key)
                e.current = keyInfo(key)
                if type(changed) == "function" then changed(key) end
            end,
        })
        e.native = native
        e.name = nm
        e.callback = cb
        e.changeCallback = changed
        e.allowed = allowed
        e.row = native._row
        e.extras = native._extras
        e.value = native._chip
        function e:set(key)
            key = toKey(key)
            if key then native:SetKey(key) end
        end
        return e
    end

    function OldSection:colorpicker(props)
        local p = lower(props)
        local cb = callbackOf(p)
        local def = pick(p, "def", "default")
        def = typeof(def) == "Color3" and def or Color3.new(1, 1, 1)
        local e = element(self, p, def)
        local native = self.native:AddColor({
            Text = tostring(pick(p, "name") or "colorpicker"), Default = def, Tooltip = pick(p, "tooltip"),
            Callback = function(c) e.current = c cb(c) end,
        })
        e.native = native
        function e:set(c)
            if type(c) == "table" then c = Color3.new(tonumber(c[1]) or 0, tonumber(c[2]) or 0, tonumber(c[3]) or 0) end
            if typeof(c) == "Color3" then native:Set(c) end
        end
        return e
    end

    function OldSection:configloader(props)
        local p = lower(props)
        local lib, cb = self.library, pick(p, "callback")
        local native = self.native:AddConfigLoader({
            Folder = tostring(pick(p, "folder") or (Library.Folder .. "/configs")), Extension = ".cfg",
            Save = function(path)
                writefile(path, lib:saveconfig())
                return true
            end,
            Load = function(path)
                local ok, contents = lib:loadconfig(path)
                if ok and type(cb) == "function" then cb(contents) end
                return ok
            end,
        })
        return { library = lib, native = native }
    end
end

return Library
