local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local HttpService       = game:GetService("HttpService")
local TextService       = game:GetService("TextService")
local Players           = game:GetService("Players")

local LocalPlayer       = Players.LocalPlayer
local Mouse             = LocalPlayer:GetMouse()

local Nova = {}
Nova.__index = Nova
Nova.Version = "1.0.0"

local function _guid()
    return HttpService:GenerateGUID(false):gsub("-", ""):sub(1, 12)
end

local Signal = {}
Signal.__index = Signal

function Signal.new()
    return setmetatable({ _handlers = {}, _once = {} }, Signal)
end

function Signal:Connect(fn)
    local id = _guid()
    self._handlers[id] = fn
    local conn = { _id = id, _sig = self, Connected = true }
    function conn:Disconnect()
        self._sig._handlers[self._id] = nil
        self.Connected = false
    end
    return conn
end

function Signal:Once(fn)
    local id = _guid()
    self._once[id] = fn
end

function Signal:Fire(...)
    for _, fn in next, self._handlers do
        task.spawn(fn, ...)
    end
    for id, fn in next, self._once do
        self._once[id] = nil
        task.spawn(fn, ...)
    end
end

function Signal:Destroy()
    table.clear(self._handlers)
    table.clear(self._once)
end

local EventBus = {}
EventBus.__index = EventBus

function EventBus.new()
    return setmetatable({ _signals = {} }, EventBus)
end

function EventBus:On(event, fn)
    if not self._signals[event] then
        self._signals[event] = Signal.new()
    end
    return self._signals[event]:Connect(fn)
end

function EventBus:Emit(event, ...)
    if self._signals[event] then
        self._signals[event]:Fire(...)
    end
end

function EventBus:Destroy()
    for _, s in next, self._signals do s:Destroy() end
    table.clear(self._signals)
end

local Connections = {}
Connections.__index = Connections

function Connections.new()
    return setmetatable({ _list = {} }, Connections)
end

function Connections:Add(conn)
    table.insert(self._list, conn)
    return conn
end

function Connections:Flush()
    for _, c in ipairs(self._list) do
        if typeof(c) == "RBXScriptConnection" then
            c:Disconnect()
        elseif type(c) == "table" and c.Disconnect then
            c:Disconnect()
        end
    end
    table.clear(self._list)
end

local StateManager = {}
StateManager.__index = StateManager

function StateManager.new()
    return setmetatable({ _store = {}, _subs = {} }, StateManager)
end

function StateManager:Set(key, value)
    local prev = self._store[key]
    self._store[key] = value
    if self._subs[key] then
        for _, fn in next, self._subs[key] do
            task.spawn(fn, value, prev)
        end
    end
end

function StateManager:Get(key, default)
    local v = self._store[key]
    return v == nil and default or v
end

function StateManager:Subscribe(key, fn)
    if not self._subs[key] then self._subs[key] = {} end
    local id = _guid()
    self._subs[key][id] = fn
    return {
        Unsubscribe = function()
            if self._subs[key] then self._subs[key][id] = nil end
        end
    }
end

function StateManager:Destroy()
    table.clear(self._store)
    table.clear(self._subs)
end

local DefaultTheme = {
    Background          = Color3.fromRGB(12, 12, 18),
    Secondary           = Color3.fromRGB(18, 18, 26),
    Tertiary            = Color3.fromRGB(26, 26, 38),
    Quaternary          = Color3.fromRGB(34, 34, 50),
    Accent              = Color3.fromRGB(108, 99, 255),
    AccentDark          = Color3.fromRGB(75, 68, 200),
    AccentLight         = Color3.fromRGB(140, 133, 255),
    AccentGlow          = Color3.fromRGB(108, 99, 255),
    Text                = Color3.fromRGB(235, 235, 250),
    TextDim             = Color3.fromRGB(130, 128, 160),
    TextMuted           = Color3.fromRGB(70, 68, 95),
    Border              = Color3.fromRGB(40, 38, 60),
    BorderLight         = Color3.fromRGB(55, 52, 80),
    Success             = Color3.fromRGB(52, 211, 153),
    Warning             = Color3.fromRGB(251, 191, 36),
    Error               = Color3.fromRGB(248, 113, 113),
    Info                = Color3.fromRGB(96, 165, 250),
    SliderFill          = Color3.fromRGB(108, 99, 255),
    SliderTrack         = Color3.fromRGB(26, 26, 38),
    ToggleOn            = Color3.fromRGB(108, 99, 255),
    ToggleOff           = Color3.fromRGB(40, 38, 60),
    TabActive           = Color3.fromRGB(108, 99, 255),
    TabInactive         = Color3.fromRGB(26, 26, 38),
    InputBackground     = Color3.fromRGB(18, 18, 26),
    DropdownBg          = Color3.fromRGB(18, 18, 26),
    NotifBackground     = Color3.fromRGB(18, 18, 26),
    SectionHeader       = Color3.fromRGB(108, 99, 255),
    Font                = Enum.Font.GothamMedium,
    FontBold            = Enum.Font.GothamBold,
    FontSemiBold        = Enum.Font.GothamSemibold,
    FontSize            = 13,
    TitleSize           = 15,
    SmallSize           = 11,
    CornerRadius        = UDim.new(0, 8),
    ElementCorner       = UDim.new(0, 6),
    SmallCorner         = UDim.new(0, 4),
}

local ThemeEngine = {}
ThemeEngine.__index = ThemeEngine

function ThemeEngine.new(custom)
    local self = setmetatable({}, ThemeEngine)
    self._base = setmetatable(custom or {}, { __index = DefaultTheme })
    self._overrides = {}
    self._bus = EventBus.new()
    return self
end

function ThemeEngine:Get(key)
    return self._base[key] or DefaultTheme[key]
end

function ThemeEngine:Apply(newTheme)
    for k, v in next, newTheme do
        self._base[k] = v
    end
    self._bus:Emit("ThemeChanged")
end

function ThemeEngine:Override(id, overrides)
    self._overrides[id] = overrides
end

function ThemeEngine:Resolve(id, key)
    if self._overrides[id] and self._overrides[id][key] ~= nil then
        return self._overrides[id][key]
    end
    return self:Get(key)
end

function ThemeEngine:OnChanged(fn)
    return self._bus:On("ThemeChanged", fn)
end

local AnimEngine = {}
AnimEngine.__index = AnimEngine

local EasingPresets = {
    Default  = TweenInfo.new(0.18, Enum.EasingStyle.Quart,  Enum.EasingDirection.Out),
    Fast     = TweenInfo.new(0.10, Enum.EasingStyle.Quart,  Enum.EasingDirection.Out),
    Slow     = TweenInfo.new(0.35, Enum.EasingStyle.Quart,  Enum.EasingDirection.Out),
    Spring   = TweenInfo.new(0.25, Enum.EasingStyle.Back,   Enum.EasingDirection.Out),
    Bounce   = TweenInfo.new(0.30, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
    Linear   = TweenInfo.new(0.20, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut),
    EaseIn   = TweenInfo.new(0.18, Enum.EasingStyle.Quart,  Enum.EasingDirection.In),
    EaseOut  = TweenInfo.new(0.18, Enum.EasingStyle.Quart,  Enum.EasingDirection.Out),
    Sine     = TweenInfo.new(0.22, Enum.EasingStyle.Sine,   Enum.EasingDirection.Out),
    Cubic    = TweenInfo.new(0.20, Enum.EasingStyle.Cubic,  Enum.EasingDirection.Out),
}

function AnimEngine.new()
    return setmetatable({ _pool = {} }, AnimEngine)
end

function AnimEngine:Play(inst, props, preset, duration, callback)
    local info = EasingPresets[preset or "Default"]
    if duration then
        info = TweenInfo.new(duration, info.EasingStyle, info.EasingDirection)
    end
    local t = TweenService:Create(inst, info, props)
    if callback then t.Completed:Once(callback) end
    t:Play()
    return t
end

function AnimEngine:Cancel(tween)
    if tween then tween:Cancel() end
end

function AnimEngine:HoverBind(inst, colorIn, colorOut, theme)
    local c = Connections.new()
    c:Add(inst.MouseEnter:Connect(function()
        self:Play(inst, { BackgroundColor3 = colorIn }, "Fast")
    end))
    c:Add(inst.MouseLeave:Connect(function()
        self:Play(inst, { BackgroundColor3 = colorOut }, "Fast")
    end))
    return c
end

function AnimEngine:PressBind(inst, colorPress, colorRelease)
    local c = Connections.new()
    c:Add(inst.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            self:Play(inst, { BackgroundColor3 = colorPress }, "EaseIn")
        end
    end))
    c:Add(inst.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            self:Play(inst, { BackgroundColor3 = colorRelease }, "EaseOut")
        end
    end))
    return c
end

local ConfigManager = {}
ConfigManager.__index = ConfigManager

function ConfigManager.new(libName)
    local self = setmetatable({}, ConfigManager)
    self._name    = libName or "Nova"
    self._profile = "Default"
    self._elems   = {}
    self._bus     = EventBus.new()
    return self
end

function ConfigManager:_path(profile)
    return self._name .. "_" .. (profile or self._profile) .. ".json"
end

function ConfigManager:Register(flag, getter, setter)
    self._elems[flag] = { Get = getter, Set = setter }
end

function ConfigManager:Save(profile)
    local data = {}
    for flag, e in next, self._elems do
        local ok, v = pcall(e.Get)
        if ok then data[flag] = v end
    end
    local ok = pcall(function()
        if writefile then
            writefile(self:_path(profile), HttpService:JSONEncode(data))
        end
    end)
    if ok then self._bus:Emit("Saved", profile or self._profile) end
    return ok
end

function ConfigManager:Load(profile)
    local ok, raw = pcall(function()
        if readfile then return readfile(self:_path(profile)) end
    end)
    if not ok or not raw then return false end
    local ok2, data = pcall(HttpService.JSONDecode, HttpService, raw)
    if not ok2 or not data then return false end
    for flag, val in next, data do
        if self._elems[flag] then
            pcall(self._elems[flag].Set, val)
        end
    end
    self._bus:Emit("Loaded", profile or self._profile)
    return true
end

function ConfigManager:SetProfile(name)
    self._profile = name
end

function ConfigManager:Profiles()
    local list = {}
    pcall(function()
        if listfiles then
            for _, f in ipairs(listfiles("")) do
                local m = f:match("^" .. self._name .. "_(.+)%.json$")
                if m then table.insert(list, m) end
            end
        end
    end)
    return list
end

function ConfigManager:OnSaved(fn)   return self._bus:On("Saved",  fn) end
function ConfigManager:OnLoaded(fn)  return self._bus:On("Loaded", fn) end

local function mkInst(class, props)
    local i = Instance.new(class)
    for k, v in next, props do
        if k ~= "Parent" then i[k] = v end
    end
    if props.Parent then i.Parent = props.Parent end
    return i
end

local function corner(p, r)
    return mkInst("UICorner", { CornerRadius = r or UDim.new(0, 8), Parent = p })
end

local function stroke(p, col, thick, trans)
    return mkInst("UIStroke", {
        Color = col or Color3.fromRGB(40, 38, 60),
        Thickness = thick or 1,
        Transparency = trans or 0,
        Parent = p
    })
end

local function padding(p, t, b, l, r)
    return mkInst("UIPadding", {
        PaddingTop    = UDim.new(0, t or 8),
        PaddingBottom = UDim.new(0, b or 8),
        PaddingLeft   = UDim.new(0, l or 8),
        PaddingRight  = UDim.new(0, r or 8),
        Parent = p
    })
end

local function listLayout(p, dir, pad, halign, valign)
    return mkInst("UIListLayout", {
        FillDirection      = dir    or Enum.FillDirection.Vertical,
        Padding            = pad    or UDim.new(0, 6),
        SortOrder          = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = halign or Enum.HorizontalAlignment.Center,
        VerticalAlignment  = valign or Enum.VerticalAlignment.Top,
        Parent = p
    })
end

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

local function round(v, dec)
    local m = 10 ^ (dec or 0)
    return math.floor(v * m + 0.5) / m
end

local function debounce(fn, delay)
    local t = 0
    return function(...)
        local n = tick()
        if n - t >= delay then t = n; fn(...) end
    end
end

local function getGui()
    local sg = Instance.new("ScreenGui")
    sg.ResetOnSpawn       = false
    sg.ZIndexBehavior     = Enum.ZIndexBehavior.Sibling
    sg.IgnoreGuiInset     = true
    local ok = pcall(function()
        sg.Parent = game:GetService("CoreGui")
    end)
    if not ok then
        sg.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    return sg
end

local SearchSystem = {}
SearchSystem.__index = SearchSystem

function SearchSystem.new()
    return setmetatable({ _reg = {} }, SearchSystem)
end

function SearchSystem:Register(id, label, getFrame)
    self._reg[id] = { label = label:lower(), getFrame = getFrame }
end

function SearchSystem:Filter(query)
    local q = query:lower():gsub("^%s*(.-)%s*$", "%1")
    for _, entry in next, self._reg do
        local f = entry.getFrame and entry.getFrame()
        if f then
            f.Visible = q == "" or entry.label:find(q, 1, true) ~= nil
        end
    end
end

function SearchSystem:Clear()
    for _, entry in next, self._reg do
        local f = entry.getFrame and entry.getFrame()
        if f then f.Visible = true end
    end
end

local TooltipSystem = {}
TooltipSystem.__index = TooltipSystem

function TooltipSystem.new(theme, screenGui)
    local self = setmetatable({}, TooltipSystem)
    self._t = theme
    self._conn = Connections.new()

    self._frame = mkInst("Frame", {
        Name                 = "NovaTooltip",
        Size                 = UDim2.new(0, 10, 0, 24),
        BackgroundColor3     = theme:Get("Quaternary"),
        BackgroundTransparency = 0,
        Visible              = false,
        ZIndex               = 9999,
        Parent               = screenGui,
    })
    corner(self._frame, UDim.new(0, 5))
    stroke(self._frame, theme:Get("BorderLight"), 1, 0)
    padding(self._frame, 4, 4, 8, 8)

    self._lbl = mkInst("TextLabel", {
        Size                 = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text                 = "",
        TextColor3           = theme:Get("TextDim"),
        Font                 = theme:Get("Font"),
        TextSize             = 11,
        TextWrapped          = true,
        ZIndex               = 10000,
        Parent               = self._frame,
    })

    self._conn:Add(UserInputService.InputChanged:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseMovement and self._frame.Visible then
            local screen = screenGui.AbsoluteSize
            local x = clamp(i.Position.X + 14, 0, screen.X - self._frame.AbsoluteSize.X - 4)
            local y = clamp(i.Position.Y + 14, 0, screen.Y - self._frame.AbsoluteSize.Y - 4)
            self._frame.Position = UDim2.new(0, x, 0, y)
        end
    end))

    return self
end

function TooltipSystem:Bind(inst, text)
    inst.MouseEnter:Connect(function()
        self._lbl.Text = text
        local ts = TextService:GetTextSize(text, 11, self._t:Get("Font"), Vector2.new(220, 80))
        self._frame.Size = UDim2.new(0, ts.X + 18, 0, ts.Y + 10)
        self._frame.Visible = true
    end)
    inst.MouseLeave:Connect(function()
        self._frame.Visible = false
    end)
end

local NotifManager = {}
NotifManager.__index = NotifManager

function NotifManager.new(theme, anim)
    local self = setmetatable({}, NotifManager)
    self._t    = theme
    self._a    = anim
    self._q    = {}
    self._live = {}
    self._max  = 5

    local sg = getGui()
    sg.Name          = "NovaNotifications"
    sg.DisplayOrder  = 9999

    self._ctr = mkInst("Frame", {
        Name               = "Container",
        Size               = UDim2.new(0, 320, 1, 0),
        Position           = UDim2.new(1, -330, 0, 0),
        BackgroundTransparency = 1,
        Parent             = sg,
    })
    listLayout(self._ctr, Enum.FillDirection.Vertical, UDim.new(0, 8), Enum.HorizontalAlignment.Right)
    padding(self._ctr, 16, 16, 0, 0)

    return self
end

function NotifManager:Push(cfg)
    table.insert(self._q, {
        Title    = cfg.Title    or "Notification",
        Content  = cfg.Content  or "",
        Duration = cfg.Duration or 4,
        Type     = cfg.Type     or "Info",
    })
    self:_next()
end

function NotifManager:_next()
    if #self._live >= self._max or #self._q == 0 then return end
    local n = table.remove(self._q, 1)
    self:_show(n)
end

function NotifManager:_show(n)
    local t, a = self._t, self._a
    local typeMap = {
        Info    = t:Get("Info"),
        Success = t:Get("Success"),
        Warning = t:Get("Warning"),
        Error   = t:Get("Error"),
    }
    local accent = typeMap[n.Type] or t:Get("Accent")

    local frame = mkInst("Frame", {
        Name                = "Notif",
        Size                = UDim2.new(1, 0, 0, 80),
        BackgroundColor3    = t:Get("NotifBackground"),
        ClipsDescendants    = true,
        Parent              = self._ctr,
    })
    corner(frame, UDim.new(0, 8))
    stroke(frame, t:Get("Border"), 1, 0)

    mkInst("Frame", {
        Size             = UDim2.new(0, 3, 1, 0),
        BackgroundColor3 = accent,
        BorderSizePixel  = 0,
        Parent           = frame,
    })

    mkInst("TextLabel", {
        Size                 = UDim2.new(1, -24, 0, 18),
        Position             = UDim2.new(0, 14, 0, 10),
        BackgroundTransparency = 1,
        Text                 = n.Title,
        TextColor3           = t:Get("Text"),
        Font                 = t:Get("FontBold"),
        TextSize             = 13,
        TextXAlignment       = Enum.TextXAlignment.Left,
        Parent               = frame,
    })

    mkInst("TextLabel", {
        Size                 = UDim2.new(1, -24, 0, 34),
        Position             = UDim2.new(0, 14, 0, 30),
        BackgroundTransparency = 1,
        Text                 = n.Content,
        TextColor3           = t:Get("TextDim"),
        Font                 = t:Get("Font"),
        TextSize             = 12,
        TextXAlignment       = Enum.TextXAlignment.Left,
        TextWrapped          = true,
        Parent               = frame,
    })

    local pgBg = mkInst("Frame", {
        Size             = UDim2.new(1, 0, 0, 2),
        Position         = UDim2.new(0, 0, 1, -2),
        BackgroundColor3 = t:Get("Border"),
        BorderSizePixel  = 0,
        Parent           = frame,
    })
    local pgFill = mkInst("Frame", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = accent,
        BorderSizePixel  = 0,
        Parent           = pgBg,
    })

    table.insert(self._live, frame)
    frame.Position = UDim2.new(1, 8, 0, 0)
    a:Play(frame, { Position = UDim2.new(0, 0, 0, 0) }, "Spring")
    a:Play(pgFill, { Size = UDim2.new(0, 0, 1, 0) }, "Linear", n.Duration, function()
        a:Play(frame, { Position = UDim2.new(1, 8, 0, 0) }, "EaseIn", nil, function()
            frame:Destroy()
            local idx = table.find(self._live, frame)
            if idx then table.remove(self._live, idx) end
            self:_next()
        end)
    end)
end

local ElementBase = {}
ElementBase.__index = ElementBase

function ElementBase.new(cfg, ctx)
    local self = setmetatable({}, ElementBase)
    self.Id       = _guid()
    self.Config   = cfg or {}
    self.Ctx      = ctx
    self.Frame    = nil
    self._conn    = Connections.new()
    self._bus     = EventBus.new()
    return self
end

function ElementBase:On(event, fn)
    return self._bus:On(event, fn)
end

function ElementBase:Destroy()
    self._conn:Flush()
    self._bus:Destroy()
    if self.Frame then self.Frame:Destroy() end
end

local function makeButton(cfg, parent, ctx)
    local t, a = ctx.Theme, ctx.Anim
    local e = ElementBase.new(cfg, ctx)

    local frame = mkInst("Frame", {
        Name                  = "Button",
        Size                  = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Parent                = parent,
    })

    local btn = mkInst("TextButton", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = t:Get("Tertiary"),
        Text             = "",
        AutoButtonColor  = false,
        Parent           = frame,
    })
    corner(btn, t:Get("ElementCorner"))
    stroke(btn, t:Get("Border"), 1, 0)

    mkInst("TextLabel", {
        Size                 = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text                 = cfg.Title or "Button",
        TextColor3           = t:Get("Text"),
        Font                 = t:Get("Font"),
        TextSize             = t:Get("FontSize"),
        Parent               = btn,
    })

    e.Frame = frame
    e.Button = btn

    e._conn:Add(btn.MouseEnter:Connect(function()
        a:Play(btn, { BackgroundColor3 = t:Get("Quaternary") }, "Fast")
    end))
    e._conn:Add(btn.MouseLeave:Connect(function()
        a:Play(btn, { BackgroundColor3 = t:Get("Tertiary") }, "Fast")
    end))
    e._conn:Add(btn.MouseButton1Down:Connect(function()
        a:Play(btn, { BackgroundColor3 = t:Get("AccentDark") }, "EaseIn")
    end))
    e._conn:Add(btn.MouseButton1Up:Connect(function()
        a:Play(btn, { BackgroundColor3 = t:Get("Quaternary") }, "EaseOut")
    end))
    e._conn:Add(btn.MouseButton1Click:Connect(function()
        e._bus:Emit("Clicked")
        if cfg.Callback then task.spawn(cfg.Callback) end
    end))

    if cfg.Tooltip then ctx.Tooltip:Bind(btn, cfg.Tooltip) end
    if ctx.Search and cfg.Title then
        ctx.Search:Register(e.Id, cfg.Title, function() return frame end)
    end

    function e:SetText(v)    btn:FindFirstChildOfClass("TextLabel").Text = v end
    function e:SetEnabled(v)
        btn.Active = v
        a:Play(btn, { BackgroundTransparency = v and 0 or 0.5 }, "Fast")
    end

    return e
end

local function makeToggle(cfg, parent, ctx)
    local t, a, s = ctx.Theme, ctx.Anim, ctx.State
    local e    = ElementBase.new(cfg, ctx)
    local val  = cfg.Default == true

    local frame = mkInst("Frame", {
        Name                  = "Toggle",
        Size                  = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Parent                = parent,
    })

    local bg = mkInst("Frame", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = t:Get("Tertiary"),
        Parent           = frame,
    })
    corner(bg, t:Get("ElementCorner"))
    stroke(bg, t:Get("Border"), 1, 0)
    padding(bg, 0, 0, 10, 10)

    mkInst("TextLabel", {
        Size                 = UDim2.new(1, -54, 1, 0),
        BackgroundTransparency = 1,
        Text                 = cfg.Title or "Toggle",
        TextColor3           = t:Get("Text"),
        Font                 = t:Get("Font"),
        TextSize             = t:Get("FontSize"),
        TextXAlignment       = Enum.TextXAlignment.Left,
        Parent               = bg,
    })

    local track = mkInst("Frame", {
        Size             = UDim2.new(0, 42, 0, 22),
        Position         = UDim2.new(1, -42, 0.5, -11),
        BackgroundColor3 = val and t:Get("ToggleOn") or t:Get("ToggleOff"),
        Parent           = bg,
    })
    corner(track, UDim.new(1, 0))

    local thumb = mkInst("Frame", {
        Size             = UDim2.new(0, 16, 0, 16),
        Position         = val and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        Parent           = track,
    })
    corner(thumb, UDim.new(1, 0))

    local clickArea = mkInst("TextButton", {
        Size                 = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text                 = "",
        ZIndex               = 5,
        Parent               = bg,
    })

    e.Frame = frame

    local function apply(v, silent)
        val = v
        a:Play(track, { BackgroundColor3 = v and t:Get("ToggleOn") or t:Get("ToggleOff") }, "Default")
        a:Play(thumb, { Position = v and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8) }, "Spring")
        if not silent then
            e._bus:Emit("Changed", v)
            if cfg.Callback then task.spawn(cfg.Callback, v) end
            if s then s:Set(e.Id, v) end
        end
    end

    e._conn:Add(clickArea.MouseButton1Click:Connect(function() apply(not val) end))
    e._conn:Add(bg.MouseEnter:Connect(function()
        a:Play(bg, { BackgroundColor3 = t:Get("Quaternary") }, "Fast")
    end))
    e._conn:Add(bg.MouseLeave:Connect(function()
        a:Play(bg, { BackgroundColor3 = t:Get("Tertiary") }, "Fast")
    end))

    if cfg.Tooltip then ctx.Tooltip:Bind(bg, cfg.Tooltip) end
    if cfg.Flag and ctx.Config then
        ctx.Config:Register(cfg.Flag, function() return val end, function(v) apply(v, true) end)
    end
    if ctx.Search and cfg.Title then
        ctx.Search:Register(e.Id, cfg.Title, function() return frame end)
    end

    function e:SetValue(v) apply(v, true) end
    function e:GetValue() return val end

    apply(val, true)
    return e
end

local function makeSlider(cfg, parent, ctx)
    local t, a, s = ctx.Theme, ctx.Anim, ctx.State
    local e      = ElementBase.new(cfg, ctx)
    local minV   = cfg.Min     or 0
    local maxV   = cfg.Max     or 100
    local step   = cfg.Step    or 1
    local suffix = cfg.Suffix  or ""
    local val    = clamp(cfg.Default or minV, minV, maxV)
    local dragging = false

    local frame = mkInst("Frame", {
        Name                  = "Slider",
        Size                  = UDim2.new(1, 0, 0, 54),
        BackgroundTransparency = 1,
        Parent                = parent,
    })

    local bg = mkInst("Frame", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = t:Get("Tertiary"),
        Parent           = frame,
    })
    corner(bg, t:Get("ElementCorner"))
    stroke(bg, t:Get("Border"), 1, 0)
    padding(bg, 8, 10, 10, 10)

    local hdr = mkInst("Frame", {
        Size                 = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Parent               = bg,
    })

    mkInst("TextLabel", {
        Size                 = UDim2.new(0.65, 0, 1, 0),
        BackgroundTransparency = 1,
        Text                 = cfg.Title or "Slider",
        TextColor3           = t:Get("Text"),
        Font                 = t:Get("Font"),
        TextSize             = t:Get("FontSize"),
        TextXAlignment       = Enum.TextXAlignment.Left,
        Parent               = hdr,
    })

    local valLbl = mkInst("TextLabel", {
        Size                 = UDim2.new(0.35, 0, 1, 0),
        Position             = UDim2.new(0.65, 0, 0, 0),
        BackgroundTransparency = 1,
        Text                 = tostring(val) .. suffix,
        TextColor3           = t:Get("Accent"),
        Font                 = t:Get("FontBold"),
        TextSize             = t:Get("FontSize"),
        TextXAlignment       = Enum.TextXAlignment.Right,
        Parent               = hdr,
    })

    local trackOuter = mkInst("Frame", {
        Size             = UDim2.new(1, 0, 0, 6),
        Position         = UDim2.new(0, 0, 0, 26),
        BackgroundColor3 = t:Get("SliderTrack"),
        Parent           = bg,
    })
    corner(trackOuter, UDim.new(1, 0))

    local fill = mkInst("Frame", {
        Size             = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = t:Get("SliderFill"),
        Parent           = trackOuter,
    })
    corner(fill, UDim.new(1, 0))

    local thumb = mkInst("Frame", {
        Size             = UDim2.new(0, 14, 0, 14),
        Position         = UDim2.new(0, -7, 0.5, -7),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        ZIndex           = 3,
        Parent           = trackOuter,
    })
    corner(thumb, UDim.new(1, 0))
    local thumbStroke = stroke(thumb, t:Get("Accent"), 2, 0)

    local hitbox = mkInst("TextButton", {
        Size                 = UDim2.new(1, 0, 0, 22),
        Position             = UDim2.new(0, 0, 0, 18),
        BackgroundTransparency = 1,
        Text                 = "",
        ZIndex               = 4,
        Parent               = bg,
    })

    e.Frame = frame

    local function snap(v)
        if step > 0 then
            v = math.floor((v - minV) / step + 0.5) * step + minV
        end
        return round(clamp(v, minV, maxV), 6)
    end

    local function pct(v)
        return (snap(v) - minV) / (maxV - minV)
    end

    local function updateViz(v, animate)
        local p = pct(v)
        if animate then
            a:Play(fill,  { Size     = UDim2.new(p, 0, 1, 0)          }, "Cubic")
            a:Play(thumb, { Position = UDim2.new(p, -7, 0.5, -7)      }, "Cubic")
        else
            fill.Size     = UDim2.new(p, 0, 1, 0)
            thumb.Position = UDim2.new(p, -7, 0.5, -7)
        end
        valLbl.Text = tostring(snap(v)) .. suffix
    end

    local function apply(v, silent, animate)
        val = snap(v)
        updateViz(val, animate)
        if not silent then
            e._bus:Emit("Changed", val)
            if cfg.Callback then task.spawn(cfg.Callback, val) end
            if s then s:Set(e.Id, val) end
        end
    end

    local function fromMouse(mx)
        local p  = trackOuter.AbsolutePosition
        local sz = trackOuter.AbsoluteSize
        local r  = clamp((mx - p.X) / sz.X, 0, 1)
        apply(minV + r * (maxV - minV), false, false)
    end

    e._conn:Add(hitbox.MouseButton1Down:Connect(function(x)
        dragging = true
        fromMouse(x)
        a:Play(thumb, { Size = UDim2.new(0, 18, 0, 18) }, "Spring")
        a:Play(thumbStroke, { Thickness = 2.5 }, "Fast")
    end))

    e._conn:Add(UserInputService.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            fromMouse(i.Position.X)
        end
    end))

    e._conn:Add(UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
            dragging = false
            a:Play(thumb, { Size = UDim2.new(0, 14, 0, 14) }, "Spring")
            a:Play(thumbStroke, { Thickness = 2 }, "Fast")
        end
    end))

    if cfg.Tooltip then ctx.Tooltip:Bind(bg, cfg.Tooltip) end
    if cfg.Flag and ctx.Config then
        ctx.Config:Register(cfg.Flag,
            function() return val end,
            function(v) apply(v, true, true) end
        )
    end
    if ctx.Search and cfg.Title then
        ctx.Search:Register(e.Id, cfg.Title, function() return frame end)
    end

    function e:SetValue(v) apply(v, true, true) end
    function e:GetValue() return val end
    function e:SetRange(lo, hi) minV = lo; maxV = hi; apply(clamp(val, lo, hi), true, true) end

    apply(val, true, false)
    return e
end

local function makeDropdown(cfg, parent, ctx)
    local t, a = ctx.Theme, ctx.Anim
    local e         = ElementBase.new(cfg, ctx)
    local multi     = cfg.MultiSelect or false
    local options   = cfg.Options or {}
    local selected  = {}
    local open      = false
    local optFrames = {}

    if cfg.Default then
        if multi then
            if type(cfg.Default) == "table" then
                for _, v in ipairs(cfg.Default) do selected[v] = true end
            end
        else
            selected[cfg.Default] = true
        end
    end

    local frame = mkInst("Frame", {
        Name                  = "Dropdown",
        Size                  = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        ClipsDescendants      = false,
        Parent                = parent,
    })

    local mainBg = mkInst("Frame", {
        Size             = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = t:Get("Tertiary"),
        Parent           = frame,
    })
    corner(mainBg, t:Get("ElementCorner"))
    stroke(mainBg, t:Get("Border"), 1, 0)
    padding(mainBg, 0, 0, 10, 10)

    mkInst("TextLabel", {
        Size                 = UDim2.new(0.55, 0, 1, 0),
        BackgroundTransparency = 1,
        Text                 = cfg.Title or "Dropdown",
        TextColor3           = t:Get("Text"),
        Font                 = t:Get("Font"),
        TextSize             = t:Get("FontSize"),
        TextXAlignment       = Enum.TextXAlignment.Left,
        Parent               = mainBg,
    })

    local selLbl = mkInst("TextLabel", {
        Size                 = UDim2.new(0.35, 0, 1, 0),
        Position             = UDim2.new(0.55, 0, 0, 0),
        BackgroundTransparency = 1,
        Text                 = "None",
        TextColor3           = t:Get("TextDim"),
        Font                 = t:Get("Font"),
        TextSize             = 12,
        TextXAlignment       = Enum.TextXAlignment.Right,
        TextTruncate         = Enum.TextTruncate.AtEnd,
        Parent               = mainBg,
    })

    local arrow = mkInst("TextLabel", {
        Size                 = UDim2.new(0, 18, 1, 0),
        Position             = UDim2.new(1, -18, 0, 0),
        BackgroundTransparency = 1,
        Text                 = "⌄",
        TextColor3           = t:Get("TextDim"),
        Font                 = t:Get("Font"),
        TextSize             = 14,
        Parent               = mainBg,
    })

    local dropPanel = mkInst("Frame", {
        Name             = "DropPanel",
        Size             = UDim2.new(1, 0, 0, 0),
        Position         = UDim2.new(0, 0, 0, 40),
        BackgroundColor3 = t:Get("DropdownBg"),
        ClipsDescendants = true,
        ZIndex           = 50,
        Parent           = frame,
    })
    corner(dropPanel, t:Get("ElementCorner"))
    stroke(dropPanel, t:Get("Border"), 1, 0)

    local searchBg = mkInst("Frame", {
        Size             = UDim2.new(1, -12, 0, 28),
        Position         = UDim2.new(0, 6, 0, 5),
        BackgroundColor3 = t:Get("Secondary"),
        ZIndex           = 51,
        Parent           = dropPanel,
    })
    corner(searchBg, t:Get("SmallCorner"))
    stroke(searchBg, t:Get("Border"), 1, 0)

    local searchBox = mkInst("TextBox", {
        Size                 = UDim2.new(1, -12, 1, 0),
        Position             = UDim2.new(0, 6, 0, 0),
        BackgroundTransparency = 1,
        Text                 = "",
        PlaceholderText      = "Search...",
        TextColor3           = t:Get("Text"),
        PlaceholderColor3    = t:Get("TextMuted"),
        Font                 = t:Get("Font"),
        TextSize             = 11,
        ClearTextOnFocus     = false,
        ZIndex               = 52,
        Parent               = searchBg,
    })

    local scroll = mkInst("ScrollingFrame", {
        Size                  = UDim2.new(1, 0, 1, -40),
        Position              = UDim2.new(0, 0, 0, 38),
        BackgroundTransparency = 1,
        ScrollBarThickness    = 3,
        ScrollBarImageColor3  = t:Get("Accent"),
        CanvasSize            = UDim2.new(0, 0, 0, 0),
        ZIndex                = 51,
        Parent                = dropPanel,
    })
    listLayout(scroll, Enum.FillDirection.Vertical, UDim.new(0, 3), Enum.HorizontalAlignment.Center)
    padding(scroll, 4, 6, 5, 5)

    e.Frame = frame

    local function selText()
        local keys = {}
        for k, v in next, selected do if v then table.insert(keys, k) end end
        table.sort(keys)
        if #keys == 0 then return "None" end
        return #keys == 1 and keys[1] or (keys[1] .. " +" .. (#keys - 1))
    end

    local function notify()
        selLbl.Text = selText()
        e._bus:Emit("Changed", selected)
        if cfg.Callback then
            task.spawn(cfg.Callback, multi and selected or (next(selected)))
        end
    end

    local function rebuild(filter)
        for _, f in ipairs(optFrames) do f:Destroy() end
        optFrames = {}
        local f = (filter or ""):lower()
        local count = 0
        for _, opt in ipairs(options) do
            if f == "" or opt:lower():find(f, 1, true) then
                count = count + 1
                local isSel = selected[opt] == true
                local ob = mkInst("TextButton", {
                    Size             = UDim2.new(1, -8, 0, 28),
                    BackgroundColor3 = isSel and t:Get("Accent") or t:Get("Tertiary"),
                    Text             = "",
                    AutoButtonColor  = false,
                    ZIndex           = 55,
                    Parent           = scroll,
                })
                corner(ob, t:Get("SmallCorner"))
                padding(ob, 0, 0, 8, 8)

                mkInst("TextLabel", {
                    Size                 = UDim2.new(1, 0, 1, 0),
                    BackgroundTransparency = 1,
                    Text                 = opt,
                    TextColor3           = isSel and Color3.fromRGB(255, 255, 255) or t:Get("Text"),
                    Font                 = t:Get("Font"),
                    TextSize             = 12,
                    TextXAlignment       = Enum.TextXAlignment.Left,
                    ZIndex               = 56,
                    Parent               = ob,
                })

                ob.MouseButton1Click:Connect(function()
                    if multi then
                        selected[opt] = selected[opt] and nil or true
                    else
                        table.clear(selected)
                        selected[opt] = true
                        open = false
                        a:Play(dropPanel, { Size = UDim2.new(1, 0, 0, 0) }, "Default")
                        a:Play(arrow, { Rotation = 0 }, "Default")
                        frame.Size = UDim2.new(1, 0, 0, 36)
                    end
                    notify()
                    rebuild(searchBox.Text)
                end)

                ob.MouseEnter:Connect(function()
                    if not selected[opt] then
                        a:Play(ob, { BackgroundColor3 = t:Get("Quaternary") }, "Fast")
                    end
                end)
                ob.MouseLeave:Connect(function()
                    a:Play(ob, { BackgroundColor3 = selected[opt] and t:Get("Accent") or t:Get("Tertiary") }, "Fast")
                end)

                table.insert(optFrames, ob)
            end
        end
        local h = math.min(count * 31 + count * 3 + 12, 160)
        scroll.CanvasSize = UDim2.new(0, 0, 0, count * 31 + count * 3 + 12)
        if open then
            a:Play(dropPanel, { Size = UDim2.new(1, 0, 0, h + 42) }, "Default")
            frame.Size = UDim2.new(1, 0, 0, 36 + h + 46)
        end
    end

    local openBtn = mkInst("TextButton", {
        Size                 = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text                 = "",
        ZIndex               = 10,
        Parent               = mainBg,
    })

    openBtn.MouseButton1Click:Connect(function()
        open = not open
        if open then
            rebuild("")
            a:Play(arrow, { Rotation = 180 }, "Default")
        else
            a:Play(dropPanel, { Size = UDim2.new(1, 0, 0, 0) }, "Default", nil, function()
                if not open then frame.Size = UDim2.new(1, 0, 0, 36) end
            end)
            a:Play(arrow, { Rotation = 0 }, "Default")
        end
    end)

    e._conn:Add(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        rebuild(searchBox.Text)
    end))

    if cfg.Tooltip then ctx.Tooltip:Bind(mainBg, cfg.Tooltip) end
    if cfg.Flag and ctx.Config then
        ctx.Config:Register(cfg.Flag,
            function()
                if multi then return selected else return next(selected) end
            end,
            function(v)
                table.clear(selected)
                if multi and type(v) == "table" then
                    for _, k in ipairs(v) do selected[k] = true end
                elseif v then
                    selected[v] = true
                end
                notify()
            end
        )
    end
    if ctx.Search and cfg.Title then
        ctx.Search:Register(e.Id, cfg.Title, function() return frame end)
    end

    function e:SetOptions(opts)
        options = opts
        rebuild(searchBox.Text)
    end

    function e:SetValue(v)
        table.clear(selected)
        if multi and type(v) == "table" then
            for _, k in ipairs(v) do selected[k] = true end
        elseif v then selected[v] = true end
        notify()
    end

    function e:GetValue()
        return multi and selected or next(selected)
    end

    notify()
    return e
end

local function makeTextbox(cfg, parent, ctx)
    local t, a = ctx.Theme, ctx.Anim
    local e   = ElementBase.new(cfg, ctx)
    local val = cfg.Default or ""

    local frame = mkInst("Frame", {
        Name                  = "Textbox",
        Size                  = UDim2.new(1, 0, 0, 56),
        BackgroundTransparency = 1,
        Parent                = parent,
    })

    local bg = mkInst("Frame", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = t:Get("Tertiary"),
        Parent           = frame,
    })
    corner(bg, t:Get("ElementCorner"))
    stroke(bg, t:Get("Border"), 1, 0)
    padding(bg, 7, 7, 10, 10)

    mkInst("TextLabel", {
        Size                 = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Text                 = cfg.Title or "Input",
        TextColor3           = t:Get("TextDim"),
        Font                 = t:Get("Font"),
        TextSize             = t:Get("SmallSize"),
        TextXAlignment       = Enum.TextXAlignment.Left,
        Parent               = bg,
    })

    local inputBg = mkInst("Frame", {
        Size             = UDim2.new(1, 0, 0, 24),
        Position         = UDim2.new(0, 0, 0, 18),
        BackgroundColor3 = t:Get("InputBackground"),
        Parent           = bg,
    })
    corner(inputBg, t:Get("SmallCorner"))
    local inputStroke = stroke(inputBg, t:Get("Border"), 1, 0)

    local box = mkInst("TextBox", {
        Size                 = UDim2.new(1, -16, 1, 0),
        Position             = UDim2.new(0, 8, 0, 0),
        BackgroundTransparency = 1,
        Text                 = val,
        PlaceholderText      = cfg.Placeholder or "",
        TextColor3           = t:Get("Text"),
        PlaceholderColor3    = t:Get("TextMuted"),
        Font                 = t:Get("Font"),
        TextSize             = 12,
        ClearTextOnFocus     = cfg.ClearOnFocus ~= false,
        Parent               = inputBg,
    })

    e.Frame = frame

    e._conn:Add(box.Focused:Connect(function()
        a:Play(inputStroke, { Color = t:Get("Accent") }, "Fast")
        a:Play(inputBg, { BackgroundColor3 = t:Get("Secondary") }, "Fast")
    end))

    e._conn:Add(box.FocusLost:Connect(function(enter)
        a:Play(inputStroke, { Color = t:Get("Border") }, "Fast")
        a:Play(inputBg, { BackgroundColor3 = t:Get("InputBackground") }, "Fast")
        val = box.Text
        e._bus:Emit("FocusLost", box.Text, enter)
        if cfg.Callback then task.spawn(cfg.Callback, box.Text, enter) end
    end))

    e._conn:Add(box:GetPropertyChangedSignal("Text"):Connect(function()
        e._bus:Emit("Changed", box.Text)
        if cfg.OnChanged then task.spawn(cfg.OnChanged, box.Text) end
    end))

    if cfg.Tooltip then ctx.Tooltip:Bind(bg, cfg.Tooltip) end
    if cfg.Flag and ctx.Config then
        ctx.Config:Register(cfg.Flag,
            function() return box.Text end,
            function(v) box.Text = v or "" end
        )
    end
    if ctx.Search and cfg.Title then
        ctx.Search:Register(e.Id, cfg.Title, function() return frame end)
    end

    function e:SetValue(v) box.Text = v or ""; val = box.Text end
    function e:GetValue() return box.Text end

    return e
end

local function makeKeybind(cfg, parent, ctx)
    local t, a = ctx.Theme, ctx.Anim
    local e          = ElementBase.new(cfg, ctx)
    local key        = cfg.Default or Enum.KeyCode.Unknown
    local mode       = cfg.Mode or "Press"
    local listening  = false
    local toggled    = false
    local held       = false

    local frame = mkInst("Frame", {
        Name                  = "Keybind",
        Size                  = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Parent                = parent,
    })

    local bg = mkInst("Frame", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = t:Get("Tertiary"),
        Parent           = frame,
    })
    corner(bg, t:Get("ElementCorner"))
    stroke(bg, t:Get("Border"), 1, 0)
    padding(bg, 0, 0, 10, 10)

    mkInst("TextLabel", {
        Size                 = UDim2.new(0.62, 0, 1, 0),
        BackgroundTransparency = 1,
        Text                 = cfg.Title or "Keybind",
        TextColor3           = t:Get("Text"),
        Font                 = t:Get("Font"),
        TextSize             = t:Get("FontSize"),
        TextXAlignment       = Enum.TextXAlignment.Left,
        Parent               = bg,
    })

    local keyBtn = mkInst("TextButton", {
        Size             = UDim2.new(0, 84, 0, 22),
        Position         = UDim2.new(1, -84, 0.5, -11),
        BackgroundColor3 = t:Get("Secondary"),
        Text             = key == Enum.KeyCode.Unknown and "None" or key.Name,
        TextColor3       = t:Get("TextDim"),
        Font             = t:Get("Font"),
        TextSize         = 11,
        AutoButtonColor  = false,
        Parent           = bg,
    })
    corner(keyBtn, t:Get("SmallCorner"))
    stroke(keyBtn, t:Get("Border"), 1, 0)

    e.Frame = frame

    keyBtn.MouseButton1Click:Connect(function()
        listening = true
        keyBtn.Text = "..."
        a:Play(keyBtn, { BackgroundColor3 = t:Get("Accent") }, "Fast")
        a:Play(keyBtn, { TextColor3 = Color3.fromRGB(255, 255, 255) }, "Fast")
    end)

    e._conn:Add(UserInputService.InputBegan:Connect(function(i, gp)
        if listening then
            if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
            if i.KeyCode == Enum.KeyCode.Escape then
                key = Enum.KeyCode.Unknown
            else
                key = i.KeyCode
            end
            listening = false
            keyBtn.Text = key == Enum.KeyCode.Unknown and "None" or key.Name
            a:Play(keyBtn, { BackgroundColor3 = t:Get("Secondary") }, "Fast")
            a:Play(keyBtn, { TextColor3 = t:Get("TextDim") }, "Fast")
            e._bus:Emit("KeyChanged", key)
            if cfg.OnChanged then task.spawn(cfg.OnChanged, key) end
            return
        end

        if not gp and i.KeyCode == key and key ~= Enum.KeyCode.Unknown then
            if mode == "Press" then
                e._bus:Emit("Triggered")
                if cfg.Callback then task.spawn(cfg.Callback) end
            elseif mode == "Toggle" then
                toggled = not toggled
                e._bus:Emit("Triggered", toggled)
                if cfg.Callback then task.spawn(cfg.Callback, toggled) end
            elseif mode == "Hold" then
                held = true
                e._bus:Emit("Triggered", true)
                if cfg.Callback then task.spawn(cfg.Callback, true) end
            end
        end
    end))

    e._conn:Add(UserInputService.InputEnded:Connect(function(i)
        if mode == "Hold" and i.KeyCode == key and held then
            held = false
            e._bus:Emit("Triggered", false)
            if cfg.Callback then task.spawn(cfg.Callback, false) end
        end
    end))

    if cfg.Tooltip then ctx.Tooltip:Bind(bg, cfg.Tooltip) end
    if cfg.Flag and ctx.Config then
        ctx.Config:Register(cfg.Flag,
            function() return key.Name end,
            function(v)
                local kc = Enum.KeyCode[v]
                if kc then key = kc; keyBtn.Text = kc.Name end
            end
        )
    end
    if ctx.Search and cfg.Title then
        ctx.Search:Register(e.Id, cfg.Title, function() return frame end)
    end

    function e:SetKey(kc) key = kc; keyBtn.Text = kc.Name end
    function e:GetKey() return key end

    return e
end

local function makeLabel(cfg, parent, ctx)
    local t = ctx.Theme
    local e = ElementBase.new(cfg, ctx)

    local frame = mkInst("Frame", {
        Name                  = "Label",
        Size                  = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        Parent                = parent,
    })

    local lbl = mkInst("TextLabel", {
        Size                 = UDim2.new(1, -20, 1, 0),
        Position             = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text                 = cfg.Text or "",
        TextColor3           = cfg.Color or t:Get("TextDim"),
        Font                 = cfg.Bold and t:Get("FontBold") or t:Get("Font"),
        TextSize             = cfg.Size or 12,
        TextXAlignment       = cfg.Align or Enum.TextXAlignment.Left,
        TextWrapped          = true,
        Parent               = frame,
    })

    e.Frame = frame

    function e:SetText(v)  lbl.Text       = v end
    function e:SetColor(v) lbl.TextColor3 = v end

    return e
end

local function makeParagraph(cfg, parent, ctx)
    local t = ctx.Theme
    local e = ElementBase.new(cfg, ctx)

    local frame = mkInst("Frame", {
        Name                  = "Paragraph",
        Size                  = UDim2.new(1, 0, 0, 10),
        AutomaticSize         = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent                = parent,
    })

    local bg = mkInst("Frame", {
        Size                 = UDim2.new(1, 0, 0, 0),
        AutomaticSize        = Enum.AutomaticSize.Y,
        BackgroundColor3     = t:Get("Tertiary"),
        Parent               = frame,
    })
    corner(bg, t:Get("ElementCorner"))
    stroke(bg, t:Get("Border"), 1, 0)
    padding(bg, 8, 10, 10, 10)

    local layout = listLayout(bg, Enum.FillDirection.Vertical, UDim.new(0, 4), Enum.HorizontalAlignment.Left)

    if cfg.Title then
        mkInst("TextLabel", {
            Size                 = UDim2.new(1, 0, 0, 16),
            AutomaticSize        = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text                 = cfg.Title,
            TextColor3           = t:Get("Text"),
            Font                 = t:Get("FontBold"),
            TextSize             = 13,
            TextXAlignment       = Enum.TextXAlignment.Left,
            TextWrapped          = true,
            Parent               = bg,
        })
    end

    local body = mkInst("TextLabel", {
        Size                 = UDim2.new(1, 0, 0, 0),
        AutomaticSize        = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text                 = cfg.Content or "",
        TextColor3           = t:Get("TextDim"),
        Font                 = t:Get("Font"),
        TextSize             = 12,
        TextXAlignment       = Enum.TextXAlignment.Left,
        TextWrapped          = true,
        Parent               = bg,
    })

    e.Frame = frame

    function e:SetContent(v) body.Text = v end
    function e:SetTitle(v)
        if cfg.Title then
            bg:FindFirstChildOfClass("TextLabel").Text = v
        end
    end

    return e
end

local function makeDivider(cfg, parent, ctx)
    local t = ctx.Theme
    local e = ElementBase.new(cfg, ctx)

    local frame = mkInst("Frame", {
        Name                  = "Divider",
        Size                  = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Parent                = parent,
    })

    local line = mkInst("Frame", {
        Size             = UDim2.new(1, -20, 0, 1),
        Position         = UDim2.new(0, 10, 0.5, 0),
        BackgroundColor3 = t:Get("Border"),
        BorderSizePixel  = 0,
        Parent           = frame,
    })

    if cfg.Text then
        local lblFrame = mkInst("Frame", {
            Size             = UDim2.new(0, 0, 1, 0),
            Position         = UDim2.new(0.5, 0, 0, 0),
            AutomaticSize    = Enum.AutomaticSize.X,
            BackgroundColor3 = t:Get("Secondary"),
            AnchorPoint      = Vector2.new(0.5, 0),
            BorderSizePixel  = 0,
            Parent           = frame,
        })
        padding(lblFrame, 0, 0, 6, 6)

        mkInst("TextLabel", {
            Size                 = UDim2.new(0, 0, 1, 0),
            AutomaticSize        = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text                 = cfg.Text,
            TextColor3           = t:Get("TextMuted"),
            Font                 = t:Get("Font"),
            TextSize             = 10,
            Parent               = lblFrame,
        })
    end

    e.Frame = frame
    return e
end

local ElementRegistry = {}
ElementRegistry.__index = ElementRegistry

function ElementRegistry.new()
    return setmetatable({ _types = {}, _insts = {} }, ElementRegistry)
end

function ElementRegistry:RegisterType(name, ctor)
    self._types[name] = ctor
end

function ElementRegistry:Create(typeName, cfg, parent, ctx)
    local ctor = self._types[typeName]
    assert(ctor, "[Nova] Unknown element type: " .. tostring(typeName))
    local elem = ctor(cfg, parent, ctx)
    if elem then self._insts[elem.Id] = elem end
    return elem
end

function ElementRegistry:Get(id) return self._insts[id] end

function ElementRegistry:Remove(id)
    local e = self._insts[id]
    if e and e.Destroy then e:Destroy() end
    self._insts[id] = nil
end

local Section = {}
Section.__index = Section

function Section.new(cfg, contentParent, ctx)
    local self  = setmetatable({}, Section)
    self.Id     = _guid()
    self.Config = cfg or {}
    self.Ctx    = ctx
    self._elems = {}
    self._conn  = Connections.new()
    self._collapsed = false

    local t, a = ctx.Theme, ctx.Anim

    self.Frame = mkInst("Frame", {
        Name                  = "Section_" .. (cfg.Title or "unnamed"),
        Size                  = UDim2.new(1, 0, 0, 0),
        AutomaticSize         = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent                = contentParent,
    })

    if cfg.Title then
        local hdr = mkInst("Frame", {
            Name                  = "SectionHeader",
            Size                  = UDim2.new(1, 0, 0, 26),
            BackgroundTransparency = 1,
            Parent                = self.Frame,
        })

        mkInst("TextLabel", {
            Size                 = UDim2.new(1, -26, 1, 0),
            BackgroundTransparency = 1,
            Text                 = cfg.Title:upper(),
            TextColor3           = t:Get("SectionHeader"),
            Font                 = t:Get("FontBold"),
            TextSize             = 10,
            TextXAlignment       = Enum.TextXAlignment.Left,
            LetterSpacingEm      = 0.05,
            Parent               = hdr,
        })

        local underline = mkInst("Frame", {
            Size             = UDim2.new(1, 0, 0, 1),
            Position         = UDim2.new(0, 0, 1, -1),
            BackgroundColor3 = t:Get("Border"),
            BorderSizePixel  = 0,
            Parent           = hdr,
        })

        if cfg.Collapsible ~= false then
            local colBtn = mkInst("TextButton", {
                Size                 = UDim2.new(0, 22, 0, 22),
                Position             = UDim2.new(1, -22, 0.5, -11),
                BackgroundTransparency = 1,
                Text                 = "⌄",
                TextColor3           = t:Get("TextMuted"),
                Font                 = t:Get("Font"),
                TextSize             = 13,
                Parent               = hdr,
            })

            self._conn:Add(colBtn.MouseButton1Click:Connect(function()
                self._collapsed = not self._collapsed
                if self._collapsed then
                    a:Play(colBtn, { Rotation = -90 }, "Default")
                    self.Content.Visible = false
                else
                    a:Play(colBtn, { Rotation = 0 }, "Default")
                    self.Content.Visible = true
                end
            end))

            self._conn:Add(colBtn.MouseEnter:Connect(function()
                a:Play(colBtn, { TextColor3 = t:Get("TextDim") }, "Fast")
            end))
            self._conn:Add(colBtn.MouseLeave:Connect(function()
                a:Play(colBtn, { TextColor3 = t:Get("TextMuted") }, "Fast")
            end))
        end
    end

    self.Content = mkInst("Frame", {
        Name                  = "SectionContent",
        Size                  = UDim2.new(1, 0, 0, 0),
        AutomaticSize         = Enum.AutomaticSize.Y,
        Position              = UDim2.new(0, 0, 0, cfg.Title and 30 or 0),
        BackgroundTransparency = 1,
        Parent                = self.Frame,
    })
    listLayout(self.Content, Enum.FillDirection.Vertical, UDim.new(0, 5), Enum.HorizontalAlignment.Center)
    padding(self.Content, 4, 6, 0, 0)

    return self
end

local function sectionAdd(typeName)
    return function(self, cfg)
        local elem = self.Ctx.Registry:Create(typeName, cfg, self.Content, self.Ctx)
        if elem then table.insert(self._elems, elem) end
        return self
    end
end

Section.AddButton    = sectionAdd("Button")
Section.AddToggle    = sectionAdd("Toggle")
Section.AddSlider    = sectionAdd("Slider")
Section.AddDropdown  = sectionAdd("Dropdown")
Section.AddTextbox   = sectionAdd("Textbox")
Section.AddKeybind   = sectionAdd("Keybind")
Section.AddLabel     = sectionAdd("Label")
Section.AddParagraph = sectionAdd("Paragraph")
Section.AddDivider   = sectionAdd("Divider")

function Section:GetElement(id)
    return self.Ctx.Registry:Get(id)
end

function Section:Destroy()
    self._conn:Flush()
    for _, e in ipairs(self._elems) do
        if e.Destroy then e:Destroy() end
    end
    self.Frame:Destroy()
end

local Tab = {}
Tab.__index = Tab

function Tab.new(cfg, tabBar, contentArea, ctx)
    local self  = setmetatable({}, Tab)
    self.Id     = _guid()
    self.Config = cfg or {}
    self.Ctx    = ctx
    self._sections = {}
    self._active = false
    self._conn = Connections.new()

    local t, a = ctx.Theme, ctx.Anim

    self.Button = mkInst("TextButton", {
        Name                = "Tab_" .. (cfg.Title or "Tab"),
        Size                = UDim2.new(1, -8, 0, 34),
        BackgroundColor3    = t:Get("TabInactive"),
        Text                = "",
        AutoButtonColor     = false,
        Parent              = tabBar,
    })
    corner(self.Button, t:Get("ElementCorner"))

    if cfg.Icon then
        mkInst("TextLabel", {
            Size                 = UDim2.new(0, 22, 1, 0),
            Position             = UDim2.new(0, 8, 0, 0),
            BackgroundTransparency = 1,
            Text                 = cfg.Icon,
            Font                 = Enum.Font.GothamBold,
            TextSize             = 14,
            TextColor3           = t:Get("TextDim"),
            Name                 = "Icon",
            Parent               = self.Button,
        })
    end

    self.ButtonLabel = mkInst("TextLabel", {
        Size                 = UDim2.new(1, cfg.Icon and -34 or -16, 1, 0),
        Position             = UDim2.new(0, cfg.Icon and 30 or 8, 0, 0),
        BackgroundTransparency = 1,
        Text                 = cfg.Title or "Tab",
        TextColor3           = t:Get("TextDim"),
        Font                 = t:Get("Font"),
        TextSize             = 12,
        TextXAlignment       = Enum.TextXAlignment.Left,
        Parent               = self.Button,
    })

    self.ActiveBar = mkInst("Frame", {
        Size             = UDim2.new(0, 3, 0.6, 0),
        Position         = UDim2.new(0, 0, 0.2, 0),
        BackgroundColor3 = t:Get("Accent"),
        BackgroundTransparency = 1,
        BorderSizePixel  = 0,
        Parent           = self.Button,
    })
    corner(self.ActiveBar, UDim.new(0, 2))

    self.Content = mkInst("ScrollingFrame", {
        Name                  = "TabContent_" .. (cfg.Title or "Tab"),
        Size                  = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        ScrollBarThickness    = 3,
        ScrollBarImageColor3  = t:Get("Accent"),
        ScrollBarImageTransparency = 0.4,
        CanvasSize            = UDim2.new(0, 0, 0, 0),
        Visible               = false,
        Parent                = contentArea,
    })
    listLayout(self.Content, Enum.FillDirection.Vertical, UDim.new(0, 8), Enum.HorizontalAlignment.Center)
    padding(self.Content, 8, 14, 8, 8)

    self._conn:Add(self.Content:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
        self.Content.CanvasSize = UDim2.new(0, 0, 0, self.Content.AbsoluteCanvasSize.Y)
    end))

    self._conn:Add(self.Button.MouseEnter:Connect(function()
        if not self._active then
            a:Play(self.Button, { BackgroundColor3 = t:Get("Quaternary") }, "Fast")
        end
    end))
    self._conn:Add(self.Button.MouseLeave:Connect(function()
        if not self._active then
            a:Play(self.Button, { BackgroundColor3 = t:Get("TabInactive") }, "Fast")
        end
    end))

    return self
end

function Tab:Activate()
    local t, a = self.Ctx.Theme, self.Ctx.Anim
    self._active       = true
    self.Content.Visible = true
    a:Play(self.Button, { BackgroundColor3 = t:Get("Secondary") }, "Default")
    a:Play(self.ButtonLabel, { TextColor3 = t:Get("Text"), Font = t:Get("FontSemiBold") }, "Default")
    a:Play(self.ActiveBar, { BackgroundTransparency = 0 }, "Default")

    local icon = self.Button:FindFirstChild("Icon")
    if icon then a:Play(icon, { TextColor3 = t:Get("Accent") }, "Default") end
end

function Tab:Deactivate()
    local t, a = self.Ctx.Theme, self.Ctx.Anim
    self._active        = false
    self.Content.Visible = false
    a:Play(self.Button, { BackgroundColor3 = t:Get("TabInactive") }, "Default")
    a:Play(self.ButtonLabel, { TextColor3 = t:Get("TextDim") }, "Default")
    a:Play(self.ActiveBar, { BackgroundTransparency = 1 }, "Default")

    local icon = self.Button:FindFirstChild("Icon")
    if icon then a:Play(icon, { TextColor3 = t:Get("TextDim") }, "Default") end
end

function Tab:CreateSection(cfg)
    local section = Section.new(cfg or {}, self.Content, self.Ctx)
    table.insert(self._sections, section)
    return section
end

function Tab:Destroy()
    self._conn:Flush()
    for _, s in ipairs(self._sections) do s:Destroy() end
    self.Button:Destroy()
    self.Content:Destroy()
end

local Window = {}
Window.__index = Window

function Window.new(cfg, ctx)
    local self  = setmetatable({}, Window)
    self.Id     = _guid()
    self.Config = cfg or {}
    self.Ctx    = ctx
    self._tabs  = {}
    self._active = nil
    self._visible = true
    self._dragging = false
    self._dragStart = nil
    self._frameStart = nil
    self._conn  = Connections.new()

    self:_build()
    self:_drag()
    self:_keybind()

    return self
end

function Window:_build()
    local cfg  = self.Config
    local t, a = self.Ctx.Theme, self.Ctx.Anim

    self.ScreenGui = getGui()
    self.ScreenGui.Name         = "NovaUI"
    self.ScreenGui.DisplayOrder = 500

    local W = cfg.Width  or 580
    local H = cfg.Height or 420

    self.Main = mkInst("Frame", {
        Name                = "NovaWindow",
        Size                = UDim2.new(0, W, 0, H),
        Position            = UDim2.new(0.5, -W/2, 0.5, -H/2),
        BackgroundColor3    = t:Get("Background"),
        BorderSizePixel     = 0,
        Parent              = self.ScreenGui,
    })
    corner(self.Main, UDim.new(0, 12))
    stroke(self.Main, t:Get("Border"), 1, 0)

    mkInst("ImageLabel", {
        Name                = "Shadow",
        Size                = UDim2.new(1, 60, 1, 60),
        Position            = UDim2.new(0, -30, 0, -20),
        BackgroundTransparency = 1,
        Image               = "rbxassetid://5554236805",
        ImageColor3         = Color3.fromRGB(0, 0, 0),
        ImageTransparency   = 0.55,
        ScaleType           = Enum.ScaleType.Slice,
        SliceCenter         = Rect.new(23, 23, 277, 277),
        ZIndex              = -1,
        Parent              = self.Main,
    })

    self.Titlebar = mkInst("Frame", {
        Name             = "Titlebar",
        Size             = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = t:Get("Secondary"),
        BorderSizePixel  = 0,
        Parent           = self.Main,
    })
    corner(self.Titlebar, UDim.new(0, 12))
    mkInst("Frame", {
        Size             = UDim2.new(1, 0, 0.5, 0),
        Position         = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = t:Get("Secondary"),
        BorderSizePixel  = 0,
        Parent           = self.Titlebar,
    })

    local dot = mkInst("Frame", {
        Size             = UDim2.new(0, 32, 0, 3),
        Position         = UDim2.new(0, 16, 1, -1),
        BackgroundColor3 = t:Get("Accent"),
        BorderSizePixel  = 0,
        Parent           = self.Titlebar,
    })
    corner(dot, UDim.new(1, 0))

    mkInst("TextLabel", {
        Size                 = UDim2.new(0.55, 0, 0, 22),
        Position             = UDim2.new(0, 16, 0, 8),
        BackgroundTransparency = 1,
        Text                 = cfg.Title or "Nova",
        TextColor3           = t:Get("Text"),
        Font                 = t:Get("FontBold"),
        TextSize             = t:Get("TitleSize"),
        TextXAlignment       = Enum.TextXAlignment.Left,
        Parent               = self.Titlebar,
    })

    if cfg.SubTitle then
        mkInst("TextLabel", {
            Size                 = UDim2.new(0.55, 0, 0, 14),
            Position             = UDim2.new(0, 16, 0, 30),
            BackgroundTransparency = 1,
            Text                 = cfg.SubTitle,
            TextColor3           = t:Get("TextDim"),
            Font                 = t:Get("Font"),
            TextSize             = t:Get("SmallSize"),
            TextXAlignment       = Enum.TextXAlignment.Left,
            Parent               = self.Titlebar,
        })
    end

    local function mkWinBtn(xOff, icon, hoverCol)
        local btn = mkInst("TextButton", {
            Size             = UDim2.new(0, 28, 0, 28),
            Position         = UDim2.new(1, xOff, 0.5, -14),
            BackgroundColor3 = t:Get("Tertiary"),
            Text             = icon,
            TextColor3       = t:Get("TextDim"),
            Font             = t:Get("Font"),
            TextSize         = 13,
            AutoButtonColor  = false,
            Parent           = self.Titlebar,
        })
        corner(btn, UDim.new(1, 0))
        self._conn:Add(btn.MouseEnter:Connect(function()
            a:Play(btn, { BackgroundColor3 = hoverCol }, "Fast")
        end))
        self._conn:Add(btn.MouseLeave:Connect(function()
            a:Play(btn, { BackgroundColor3 = t:Get("Tertiary") }, "Fast")
        end))
        return btn
    end

    self.CloseBtn = mkWinBtn(-38, "✕", t:Get("Error"))
    self.MinBtn   = mkWinBtn(-72, "—", t:Get("Quaternary"))

    self._conn:Add(self.CloseBtn.MouseButton1Click:Connect(function()
        self:Toggle()
    end))

    local minimized = false
    self._conn:Add(self.MinBtn.MouseButton1Click:Connect(function()
        minimized = not minimized
        local bodyVis = not minimized
        self.Sidebar.Visible = bodyVis
        self.ContentArea.Visible = bodyVis
        a:Play(self.Main, {
            Size = minimized
                and UDim2.new(0, W, 0, 52)
                or  UDim2.new(0, W, 0, H)
        }, "Spring")
    end))

    self.Sidebar = mkInst("Frame", {
        Name             = "Sidebar",
        Size             = UDim2.new(0, 140, 1, -52),
        Position         = UDim2.new(0, 0, 0, 52),
        BackgroundColor3 = t:Get("Secondary"),
        BorderSizePixel  = 0,
        Parent           = self.Main,
    })
    mkInst("Frame", {
        Size             = UDim2.new(0, 10, 1, 0),
        Position         = UDim2.new(1, -10, 0, 0),
        BackgroundColor3 = t:Get("Secondary"),
        BorderSizePixel  = 0,
        Parent           = self.Sidebar,
    })
    corner(self.Sidebar, UDim.new(0, 12))
    mkInst("Frame", {
        Size             = UDim2.new(1, 0, 0, 12),
        BackgroundColor3 = t:Get("Secondary"),
        BorderSizePixel  = 0,
        Parent           = self.Sidebar,
    })

    local searchCtr = mkInst("Frame", {
        Size             = UDim2.new(1, -16, 0, 28),
        Position         = UDim2.new(0, 8, 0, 10),
        BackgroundColor3 = t:Get("Tertiary"),
        Parent           = self.Sidebar,
    })
    corner(searchCtr, t:Get("ElementCorner"))
    stroke(searchCtr, t:Get("Border"), 1, 0)
    padding(searchCtr, 0, 0, 8, 8)

    local searchIcon = mkInst("TextLabel", {
        Size                 = UDim2.new(0, 16, 1, 0),
        BackgroundTransparency = 1,
        Text                 = "🔍",
        TextSize             = 10,
        Font                 = t:Get("Font"),
        TextColor3           = t:Get("TextMuted"),
        Parent               = searchCtr,
    })

    self.SearchBox = mkInst("TextBox", {
        Size                 = UDim2.new(1, -18, 1, 0),
        Position             = UDim2.new(0, 18, 0, 0),
        BackgroundTransparency = 1,
        Text                 = "",
        PlaceholderText      = "Search...",
        TextColor3           = t:Get("Text"),
        PlaceholderColor3    = t:Get("TextMuted"),
        Font                 = t:Get("Font"),
        TextSize             = 11,
        ClearTextOnFocus     = false,
        Parent               = searchCtr,
    })

    self._conn:Add(self.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        self.Ctx.Search:Filter(self.SearchBox.Text)
    end))

    self.TabBar = mkInst("Frame", {
        Name                  = "TabBar",
        Size                  = UDim2.new(1, -8, 1, -50),
        Position              = UDim2.new(0, 4, 0, 46),
        BackgroundTransparency = 1,
        Parent                = self.Sidebar,
    })
    listLayout(self.TabBar, Enum.FillDirection.Vertical, UDim.new(0, 4), Enum.HorizontalAlignment.Center)
    padding(self.TabBar, 4, 4, 0, 0)

    self.ContentArea = mkInst("Frame", {
        Name                  = "ContentArea",
        Size                  = UDim2.new(1, -148, 1, -60),
        Position              = UDim2.new(0, 144, 0, 56),
        BackgroundTransparency = 1,
        Parent                = self.Main,
    })

    self.Ctx.Tooltip = TooltipSystem.new(t, self.ScreenGui)

    self.Main.BackgroundTransparency = 1
    self.Main.Size = UDim2.new(0, W * 0.85, 0, H * 0.85)
    a:Play(self.Main, {
        BackgroundTransparency = 0,
        Size = UDim2.new(0, W, 0, H),
    }, "Spring", 0.35)
end

function Window:_drag()
    local drag = false
    local startPos, startFrame

    self._conn:Add(self.Titlebar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            drag       = true
            startPos   = i.Position
            startFrame = self.Main.Position
        end
    end))

    self._conn:Add(UserInputService.InputChanged:Connect(function(i)
        if drag and i.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = i.Position - startPos
            local screen = self.ScreenGui.AbsoluteSize
            local sz     = self.Main.AbsoluteSize
            local nx = clamp(startFrame.X.Offset + delta.X, 0, screen.X - sz.X)
            local ny = clamp(startFrame.Y.Offset + delta.Y, 0, screen.Y - sz.Y)
            self.Main.Position = UDim2.new(0, nx, 0, ny)
        end
    end))

    self._conn:Add(UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            drag = false
        end
    end))
end

function Window:_keybind()
    local kb = self.Config.Keybind
    if not kb then return end
    self._conn:Add(UserInputService.InputBegan:Connect(function(i, gp)
        if not gp and i.KeyCode == kb then self:Toggle() end
    end))
end

function Window:Toggle()
    local a = self.Ctx.Anim
    self._visible = not self._visible
    if self._visible then
        self.Main.Visible = true
        a:Play(self.Main, { BackgroundTransparency = 0 }, "Spring", 0.25)
    else
        a:Play(self.Main, { BackgroundTransparency = 1 }, "EaseIn", 0.2, function()
            self.Main.Visible = false
        end)
    end
end

function Window:CreateTab(cfg)
    local tab = Tab.new(cfg or {}, self.TabBar, self.ContentArea, self.Ctx)
    table.insert(self._tabs, tab)

    self._conn:Add(tab.Button.MouseButton1Click:Connect(function()
        self:_switchTab(tab)
    end))

    if #self._tabs == 1 then
        self:_switchTab(tab)
    end

    return tab
end

function Window:_switchTab(target)
    for _, tab in ipairs(self._tabs) do
        if tab == target then tab:Activate()
        else tab:Deactivate() end
    end
    self._active = target
end

function Window:Notify(cfg)
    self.Ctx.Notif:Push(cfg)
end

function Window:SetTheme(theme)
    self.Ctx.Theme:Apply(theme)
end

function Window:SaveConfig(profile)
    return self.Ctx.Config:Save(profile)
end

function Window:LoadConfig(profile)
    return self.Ctx.Config:Load(profile)
end

function Window:Destroy()
    self._conn:Flush()
    for _, tab in ipairs(self._tabs) do tab:Destroy() end
    self.ScreenGui:Destroy()
end

function Nova:Init(cfg)
    cfg = cfg or {}

    local theme    = ThemeEngine.new(cfg.Theme)
    local anim     = AnimEngine.new()
    local state    = StateManager.new()
    local cfgMgr   = ConfigManager.new(cfg.Name or "Nova")
    local registry = ElementRegistry.new()
    local search   = SearchSystem.new()
    local notif    = NotifManager.new(theme, anim)

    registry:RegisterType("Button",    makeButton)
    registry:RegisterType("Toggle",    makeToggle)
    registry:RegisterType("Slider",    makeSlider)
    registry:RegisterType("Dropdown",  makeDropdown)
    registry:RegisterType("Textbox",   makeTextbox)
    registry:RegisterType("Keybind",   makeKeybind)
    registry:RegisterType("Label",     makeLabel)
    registry:RegisterType("Paragraph", makeParagraph)
    registry:RegisterType("Divider",   makeDivider)

    self._ctx = {
        Theme    = theme,
        Anim     = anim,
        State    = state,
        Config   = cfgMgr,
        Registry = registry,
        Search   = search,
        Notif    = notif,
        Tooltip  = nil,
    }

    self._windows = {}

    if cfg.AutoLoad then
        task.defer(function() cfgMgr:Load() end)
    end

    return self
end

function Nova:CreateWindow(cfg)
    if not self._ctx then self:Init() end
    local win = Window.new(cfg or {}, self._ctx)
    table.insert(self._windows, win)
    return win
end

function Nova:Notify(cfg)
    if self._ctx then self._ctx.Notif:Push(cfg) end
end

function Nova:SetTheme(theme)
    if self._ctx then self._ctx.Theme:Apply(theme) end
end

function Nova:SaveConfig(profile)
    if self._ctx then return self._ctx.Config:Save(profile) end
end

function Nova:LoadConfig(profile)
    if self._ctx then return self._ctx.Config:Load(profile) end
end

function Nova:Destroy()
    for _, w in ipairs(self._windows or {}) do w:Destroy() end
    if self._ctx then
        self._ctx.State:Destroy()
        self._ctx.Theme._bus:Destroy()
    end
    self._windows = {}
    self._ctx     = nil
end

return Nova
