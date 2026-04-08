local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local HttpService       = game:GetService("HttpService")
local TextService       = game:GetService("TextService")
local CoreGui           = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Mouse       = LocalPlayer:GetMouse()

local ThemeEngine = {}

ThemeEngine.Presets = {
    Dark = {

        BG          = Color3.fromRGB(13, 13, 18),
        Surface     = Color3.fromRGB(20, 20, 27),
        SurfaceAlt  = Color3.fromRGB(28, 28, 36),
        SurfaceHov  = Color3.fromRGB(34, 34, 44),

        Border      = Color3.fromRGB(42, 42, 56),
        BorderLight = Color3.fromRGB(58, 58, 74),

        Text        = Color3.fromRGB(238, 238, 248),
        TextSub     = Color3.fromRGB(140, 140, 165),
        TextMuted   = Color3.fromRGB(82, 82, 106),
        TextDisabled= Color3.fromRGB(60, 60, 80),

        Accent      = Color3.fromRGB(99, 102, 241),
        AccentHov   = Color3.fromRGB(118, 121, 255),
        AccentDim   = Color3.fromRGB(60, 62, 160),
        AccentText  = Color3.fromRGB(255, 255, 255),

        Success     = Color3.fromRGB(52, 211, 153),
        Warning     = Color3.fromRGB(251, 191, 36),
        Error       = Color3.fromRGB(239, 68, 68),
        Info        = Color3.fromRGB(96, 165, 250),

        ToggleOff   = Color3.fromRGB(44, 44, 58),
        SliderTrack = Color3.fromRGB(36, 36, 48),
        InputBG     = Color3.fromRGB(16, 16, 22),
        TitleBar    = Color3.fromRGB(16, 16, 22),
        TabInactive = Color3.fromRGB(28, 28, 36),
        ScrollBar   = Color3.fromRGB(58, 58, 74),
        Separator   = Color3.fromRGB(38, 38, 52),

        WinClose    = Color3.fromRGB(239, 68, 68),
        WinMin      = Color3.fromRGB(234, 179, 8),
        WinMax      = Color3.fromRGB(52, 211, 153),

        Shadow      = Color3.fromRGB(0, 0, 4),
        Overlay     = Color3.fromRGB(0, 0, 8),
    },
    Light = {
        BG          = Color3.fromRGB(245, 245, 252),
        Surface     = Color3.fromRGB(255, 255, 255),
        SurfaceAlt  = Color3.fromRGB(238, 238, 248),
        SurfaceHov  = Color3.fromRGB(228, 228, 242),
        Border      = Color3.fromRGB(214, 214, 230),
        BorderLight = Color3.fromRGB(194, 194, 214),
        Text        = Color3.fromRGB(18, 18, 30),
        TextSub     = Color3.fromRGB(76, 76, 102),
        TextMuted   = Color3.fromRGB(148, 148, 172),
        TextDisabled= Color3.fromRGB(180, 180, 200),
        Accent      = Color3.fromRGB(99, 102, 241),
        AccentHov   = Color3.fromRGB(79, 82, 220),
        AccentDim   = Color3.fromRGB(199, 200, 255),
        AccentText  = Color3.fromRGB(255, 255, 255),
        Success     = Color3.fromRGB(16, 185, 129),
        Warning     = Color3.fromRGB(217, 119, 6),
        Error       = Color3.fromRGB(220, 38, 38),
        Info        = Color3.fromRGB(59, 130, 246),
        ToggleOff   = Color3.fromRGB(196, 196, 216),
        SliderTrack = Color3.fromRGB(218, 218, 234),
        InputBG     = Color3.fromRGB(248, 248, 255),
        TitleBar    = Color3.fromRGB(255, 255, 255),
        TabInactive = Color3.fromRGB(238, 238, 250),
        ScrollBar   = Color3.fromRGB(180, 180, 204),
        Separator   = Color3.fromRGB(218, 218, 234),
        WinClose    = Color3.fromRGB(239, 68, 68),
        WinMin      = Color3.fromRGB(234, 179, 8),
        WinMax      = Color3.fromRGB(52, 211, 153),
        Shadow      = Color3.fromRGB(100, 100, 140),
        Overlay     = Color3.fromRGB(80, 80, 120),
    }
}

function ThemeEngine.Build(presetName, accentOverride)
    local base = {}
    local preset = ThemeEngine.Presets[presetName] or ThemeEngine.Presets.Dark
    for k, v in pairs(preset) do base[k] = v end
    if accentOverride then
        base.Accent    = accentOverride
        base.AccentHov = Color3.new(
            math.min(1, accentOverride.R + 0.08),
            math.min(1, accentOverride.G + 0.08),
            math.min(1, accentOverride.B + 0.08)
        )
        base.AccentDim = Color3.new(
            accentOverride.R * 0.55,
            accentOverride.G * 0.55,
            accentOverride.B * 0.55
        )
    end
    return base
end

local U = {}

function U.Tween(obj, props, t, style, dir)
    if not obj or not obj.Parent then return end
    local tw = TweenService:Create(obj,
        TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out), props)
    tw:Play(); return tw
end

function U.Spring(obj, props, t)
    return U.Tween(obj, props, t or 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

function U.New(class, props, children)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then
            pcall(function() inst[k] = v end)
        end
    end
    for _, c in pairs(children or {}) do
        if c then c.Parent = inst end
    end
    if props and props.Parent then inst.Parent = props.Parent end
    return inst
end

function U.Corner(p, r)   return U.New("UICorner",   {CornerRadius=UDim.new(0,r or 8),Parent=p}) end
function U.Stroke(p,c,t)  return U.New("UIStroke",   {Color=c,Thickness=t or 1,Parent=p}) end
function U.Gradient(p,c,r) return U.New("UIGradient",{Color=c,Rotation=r or 90,Parent=p}) end

function U.Pad(p, top, bot, left, right)
    return U.New("UIPadding", {
        PaddingTop=UDim.new(0,top or 8), PaddingBottom=UDim.new(0,bot or 8),
        PaddingLeft=UDim.new(0,left or 8), PaddingRight=UDim.new(0,right or 8), Parent=p
    })
end

function U.List(p, dir, gap, ha, va)
    return U.New("UIListLayout", {
        FillDirection=dir or Enum.FillDirection.Vertical,
        SortOrder=Enum.SortOrder.LayoutOrder,
        Padding=UDim.new(0,gap or 6),
        HorizontalAlignment=ha or Enum.HorizontalAlignment.Left,
        VerticalAlignment=va or Enum.VerticalAlignment.Top,
        Parent=p
    })
end

function U.Grid(p, cellSize, cellPad)
    return U.New("UIGridLayout", {
        CellSize=cellSize or UDim2.new(0,24,0,24),
        CellPaddingUDim2=cellPad or UDim2.new(0,4,0,4),
        SortOrder=Enum.SortOrder.LayoutOrder,
        Parent=p
    })
end

function U.SizeConstraint(p, min, max)
    return U.New("UISizeConstraint", {MinSize=min or Vector2.new(0,0), MaxSize=max or Vector2.new(math.huge,math.huge), Parent=p})
end

function U.HSV2RGB(h, s, v)
    if s == 0 then return Color3.new(v,v,v) end
    h = h * 6
    local i = math.floor(h)
    local f = h - i
    local p,q,t2 = v*(1-s), v*(1-s*f), v*(1-s*(1-f))
    local r,g,b
    local m = i%6
    if m==0 then r,g,b=v,t2,p elseif m==1 then r,g,b=q,v,p
    elseif m==2 then r,g,b=p,v,t2 elseif m==3 then r,g,b=p,q,v
    elseif m==4 then r,g,b=t2,p,v else r,g,b=v,p,q end
    return Color3.new(r,g,b)
end

function U.ColorToHex(c)
    return string.format("#%02X%02X%02X",
        math.floor(c.R*255), math.floor(c.G*255), math.floor(c.B*255))
end

function U.HexToColor(hex)
    hex = hex:gsub("#","")
    if #hex ~= 6 then return Color3.new(1,1,1) end
    local r = tonumber(hex:sub(1,2),16)/255
    local g = tonumber(hex:sub(3,4),16)/255
    local b = tonumber(hex:sub(5,6),16)/255
    return Color3.new(r or 1, g or 1, b or 1)
end

function U.Draggable(frame, handle)
    handle = handle or frame
    local drag, dragInput, dragStart, startPos = false
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            drag=true; dragStart=i.Position; startPos=frame.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then drag=false end
            end)
        end
    end)
    handle.InputChanged:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseMovement then dragInput=i end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if i==dragInput and drag then
            local d = i.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset+d.X, startPos.Y.Scale, startPos.Y.Offset+d.Y)
        end
    end)
end

local ConfigSystem = {}
ConfigSystem._data = {}

function ConfigSystem.Load(key)
    local ok, data = pcall(function()
        if writefile and readfile then
            local raw = readfile("NovaUI_" .. key .. ".json")
            return HttpService:JSONDecode(raw)
        end
    end)
    if ok and data then ConfigSystem._data = data end
    return ConfigSystem._data
end

function ConfigSystem.Save(key, data)
    pcall(function()
        if writefile then
            writefile("NovaUI_" .. key .. ".json", HttpService:JSONEncode(data))
        end
    end)
end

function ConfigSystem.Get(flag, default)
    return ConfigSystem._data[flag] ~= nil and ConfigSystem._data[flag] or default
end

function ConfigSystem.Set(flag, value)
    ConfigSystem._data[flag] = value
end

local TooltipSystem = {}

function TooltipSystem.Init(screenGui)
    local tip = U.New("Frame", {
        Name="Tooltip", Visible=false, ZIndex=200,
        BackgroundColor3=Color3.fromRGB(20,20,28),
        BorderSizePixel=0, AutomaticSize=Enum.AutomaticSize.XY,
        Parent=screenGui
    })
    U.Corner(tip, 6)
    U.Stroke(tip, Color3.fromRGB(55,55,72), 1)
    U.Pad(tip, 5, 5, 9, 9)

    local label = U.New("TextLabel", {
        Text="", Font=Enum.Font.Gotham, TextSize=11,
        TextColor3=Color3.fromRGB(210,210,230),
        BackgroundTransparency=1,
        AutomaticSize=Enum.AutomaticSize.XY,
        ZIndex=201, Parent=tip
    })

    TooltipSystem._frame = tip
    TooltipSystem._label = label

    RunService.RenderStepped:Connect(function()
        if tip.Visible then
            local mx, my = Mouse.X, Mouse.Y
            local vx = workspace.CurrentCamera.ViewportSize.X
            local tw = tip.AbsoluteSize.X
            tip.Position = UDim2.new(0, mx + 14, 0, my + 18)
            if mx + 14 + tw > vx then
                tip.Position = UDim2.new(0, mx - tw - 6, 0, my + 18)
            end
        end
    end)
end

function TooltipSystem.Attach(obj, text, T)
    if not text or text == "" then return end
    obj.MouseEnter:Connect(function()
        TooltipSystem._label.Text = text
        if T then
            TooltipSystem._frame.BackgroundColor3 = T.Surface
            TooltipSystem._label.TextColor3 = T.TextSub
            local s = TooltipSystem._frame:FindFirstChildOfClass("UIStroke")
            if s then s.Color = T.Border end
        end
        TooltipSystem._frame.Visible = true
    end)
    obj.MouseLeave:Connect(function()
        TooltipSystem._frame.Visible = false
    end)
end

local NotifSystem = {}
NotifSystem._queue = {}
NotifSystem._active = {}
NotifSystem._maxVisible = 4

function NotifSystem.Init(screenGui)
    NotifSystem._container = U.New("Frame", {
        Name="NotifContainer",
        Size=UDim2.new(0,290,1,0),
        Position=UDim2.new(1,-302,0,0),
        BackgroundTransparency=1, ZIndex=150,
        Parent=screenGui
    })
    U.List(NotifSystem._container, Enum.FillDirection.Vertical, 8,
        Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom)
    U.Pad(NotifSystem._container, 8, 16, 0, 0)
end

function NotifSystem.Push(cfg, T)
    cfg = cfg or {}
    T = T or ThemeEngine.Presets.Dark
    local typeColors = {
        info    = T.Info    or Color3.fromRGB(96,165,250),
        success = T.Success or Color3.fromRGB(52,211,153),
        warning = T.Warning or Color3.fromRGB(251,191,36),
        error   = T.Error   or Color3.fromRGB(239,68,68),
    }
    local accent = typeColors[cfg.Type or "info"]
    local duration = cfg.Duration or 4

    local card = U.New("Frame", {
        Name="Notif",
        Size=UDim2.new(1,0,0,72),
        BackgroundColor3=T.Surface,
        BorderSizePixel=0,
        ClipsDescendants=true,
        ZIndex=151,
        Parent=NotifSystem._container
    })
    U.Corner(card, 10)
    U.Stroke(card, T.Border, 1)

    card.Position = UDim2.new(0,320,0,0)
    U.Tween(card, {Position=UDim2.new(0,0,0,0)}, 0.4, Enum.EasingStyle.Quart)

    local bar = U.New("Frame", {
        Size=UDim2.new(0,3,0.65,0),
        Position=UDim2.new(0,10,0.175,0),
        BackgroundColor3=accent, BorderSizePixel=0, ZIndex=152, Parent=card
    })
    U.Corner(bar, 2)

    local typeIcons = {info="ℹ",success="✓",warning="⚠",error="✕"}
    U.New("TextLabel", {
        Text=typeIcons[cfg.Type or "info"],
        Font=Enum.Font.GothamBold, TextSize=14,
        TextColor3=accent,
        BackgroundTransparency=1,
        Position=UDim2.new(0,20,0,10),
        Size=UDim2.new(0,20,0,20),
        ZIndex=152, Parent=card
    })

    U.New("TextLabel", {
        Text=cfg.Title or "Notification",
        Font=Enum.Font.GothamBold, TextSize=13,
        TextColor3=T.Text, TextXAlignment=Enum.TextXAlignment.Left,
        BackgroundTransparency=1,
        Position=UDim2.new(0,44,0,10),
        Size=UDim2.new(1,-60,0,18),
        ZIndex=152, Parent=card
    })

    U.New("TextLabel", {
        Text=cfg.Message or "",
        Font=Enum.Font.Gotham, TextSize=11,
        TextColor3=T.TextSub, TextXAlignment=Enum.TextXAlignment.Left,
        TextWrapped=true, BackgroundTransparency=1,
        Position=UDim2.new(0,44,0,30),
        Size=UDim2.new(1,-60,0,28),
        ZIndex=152, Parent=card
    })

    local closeBtn = U.New("TextButton", {
        Text="✕", Font=Enum.Font.GothamBold, TextSize=10,
        TextColor3=T.TextMuted,
        Size=UDim2.new(0,18,0,18),
        Position=UDim2.new(1,-24,0,8),
        BackgroundTransparency=1, ZIndex=153, Parent=card
    })

    local progBG = U.New("Frame", {
        Size=UDim2.new(1,0,0,2),
        Position=UDim2.new(0,0,1,-2),
        BackgroundColor3=T.Border,
        BorderSizePixel=0, ZIndex=152, Parent=card
    })
    local prog = U.New("Frame", {
        Size=UDim2.new(1,0,1,0),
        BackgroundColor3=accent,
        BorderSizePixel=0, ZIndex=153, Parent=progBG
    })
    U.Tween(prog, {Size=UDim2.new(0,0,1,0)}, duration, Enum.EasingStyle.Linear)

    local function dismiss()
        U.Tween(card, {Position=UDim2.new(0,320,0,0), BackgroundTransparency=1}, 0.3)
        task.delay(0.3, function()
            pcall(function() card:Destroy() end)
        end)
    end

    closeBtn.MouseButton1Click:Connect(dismiss)
    task.delay(duration, dismiss)

    if cfg.Callback then
        card.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                task.spawn(cfg.Callback)
            end
        end)
    end

    return card
end

local DialogSystem = {}

function DialogSystem.Init(screenGui)
    DialogSystem._screenGui = screenGui
end

function DialogSystem.Open(cfg, T)
    cfg = cfg or {}
    T = T or ThemeEngine.Presets.Dark

    local overlay = U.New("Frame", {
        Name="DialogOverlay",
        Size=UDim2.new(1,0,1,0),
        BackgroundColor3=T.Overlay,
        BackgroundTransparency=0.45,
        ZIndex=180, Parent=DialogSystem._screenGui
    })

    local modal = U.New("Frame", {
        Name="DialogModal",
        Size=UDim2.new(0,360,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,
        Position=UDim2.new(0.5,-180,0.5,0),
        AnchorPoint=Vector2.new(0,0.5),
        BackgroundColor3=T.Surface,
        BorderSizePixel=0, ZIndex=181,
        Parent=DialogSystem._screenGui
    })
    U.Corner(modal, 14)
    U.Stroke(modal, T.Border, 1)

    modal.BackgroundTransparency = 1
    modal.Position = UDim2.new(0.5,-180,0.5,30)
    U.Tween(modal, {BackgroundTransparency=0, Position=UDim2.new(0.5,-180,0.5,0)}, 0.3, Enum.EasingStyle.Quart)
    U.Tween(overlay, {BackgroundTransparency=0.45}, 0.25)

    local inner = U.New("Frame", {
        Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1, Parent=modal
    })
    U.Pad(inner, 24, 24, 24, 24)
    U.List(inner, Enum.FillDirection.Vertical, 12)

    local iconColors = {confirm=T.Accent, alert=T.Warning, error=T.Error, prompt=T.Info}
    local iconTexts  = {confirm="?", alert="⚠", error="✕", prompt="✎"}
    local dtype = cfg.Type or "confirm"

    local iconWrap = U.New("Frame", {
        Size=UDim2.new(0,44,0,44),
        BackgroundColor3=(iconColors[dtype] or T.Accent),
        BackgroundTransparency=0.85,
        BorderSizePixel=0, LayoutOrder=1, Parent=inner
    })
    U.Corner(iconWrap, 12)
    U.New("TextLabel", {
        Text=iconTexts[dtype] or "?",
        Font=Enum.Font.GothamBold, TextSize=20,
        TextColor3=iconColors[dtype] or T.Accent,
        BackgroundTransparency=1,
        Size=UDim2.new(1,0,1,0), Parent=iconWrap
    })

    U.New("TextLabel", {
        Text=cfg.Title or "Dialog",
        Font=Enum.Font.GothamBold, TextSize=16,
        TextColor3=T.Text, TextXAlignment=Enum.TextXAlignment.Left,
        BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,22),
        LayoutOrder=2, Parent=inner
    })

    U.New("TextLabel", {
        Text=cfg.Message or "",
        Font=Enum.Font.Gotham, TextSize=12,
        TextColor3=T.TextSub, TextXAlignment=Enum.TextXAlignment.Left,
        TextWrapped=true, BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        LayoutOrder=3, Parent=inner
    })

    local inputResult = ""
    if dtype == "prompt" then
        local inputFrame = U.New("Frame", {
            Size=UDim2.new(1,0,0,36),
            BackgroundColor3=T.InputBG,
            BorderSizePixel=0, LayoutOrder=4, Parent=inner
        })
        U.Corner(inputFrame, 8)
        U.Stroke(inputFrame, T.Border, 1)
        local tb = U.New("TextBox", {
            PlaceholderText=cfg.Placeholder or "Type here...",
            Font=Enum.Font.Gotham, TextSize=13,
            TextColor3=T.Text, PlaceholderColor3=T.TextMuted,
            TextXAlignment=Enum.TextXAlignment.Left,
            BackgroundTransparency=1,
            Size=UDim2.new(1,-16,1,0),
            Position=UDim2.new(0,8,0,0),
            Parent=inputFrame
        })
        tb:GetPropertyChangedSignal("Text"):Connect(function() inputResult=tb.Text end)
    end

    local btnRow = U.New("Frame", {
        Size=UDim2.new(1,0,0,36),
        BackgroundTransparency=1,
        LayoutOrder=5, Parent=inner
    })
    U.List(btnRow, Enum.FillDirection.Horizontal, 8,
        Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

    local function closeModal()
        U.Tween(modal, {BackgroundTransparency=1, Position=UDim2.new(0.5,-180,0.5,20)}, 0.25)
        U.Tween(overlay, {BackgroundTransparency=1}, 0.2)
        task.delay(0.25, function()
            pcall(function() modal:Destroy() end)
            pcall(function() overlay:Destroy() end)
        end)
    end

    if cfg.OnCancel ~= false and dtype ~= "alert" then
        local cancelBtn = U.New("TextButton", {
            Text=cfg.CancelText or "Cancel",
            Font=Enum.Font.GothamMedium, TextSize=13,
            TextColor3=T.TextSub,
            Size=UDim2.new(0,90,1,0),
            BackgroundColor3=T.SurfaceAlt,
            BorderSizePixel=0, Parent=btnRow
        })
        U.Corner(cancelBtn, 8)
        cancelBtn.MouseButton1Click:Connect(function()
            closeModal()
            if cfg.OnCancel then task.spawn(cfg.OnCancel) end
        end)
    end

    local confirmColor = (dtype=="error") and T.Error or (iconColors[dtype] or T.Accent)
    local confirmBtn = U.New("TextButton", {
        Text=cfg.ConfirmText or (dtype=="alert" and "OK" or "Confirm"),
        Font=Enum.Font.GothamBold, TextSize=13,
        TextColor3=T.AccentText,
        Size=UDim2.new(0,100,1,0),
        BackgroundColor3=confirmColor,
        BorderSizePixel=0, Parent=btnRow
    })
    U.Corner(confirmBtn, 8)
    confirmBtn.MouseButton1Click:Connect(function()
        closeModal()
        if cfg.OnConfirm then task.spawn(cfg.OnConfirm, inputResult) end
    end)

    overlay.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            closeModal()
            if cfg.OnCancel then task.spawn(cfg.OnCancel) end
        end
    end)

    return { Close = closeModal }
end

local ContextMenu = {}

function ContextMenu.Init(screenGui)
    ContextMenu._screenGui = screenGui
    ContextMenu._active = nil
end

function ContextMenu.Attach(obj, items, T)
    T = T or ThemeEngine.Presets.Dark
    obj.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton2 then
            if ContextMenu._active then
                pcall(function() ContextMenu._active:Destroy() end)
            end

            local mx, my = Mouse.X, Mouse.Y
            local menu = U.New("Frame", {
                Name="ContextMenu",
                Size=UDim2.new(0,180,0,0),
                AutomaticSize=Enum.AutomaticSize.Y,
                Position=UDim2.new(0,mx,0,my),
                BackgroundColor3=T.Surface,
                BorderSizePixel=0, ZIndex=200,
                Parent=ContextMenu._screenGui
            })
            U.Corner(menu, 9)
            U.Stroke(menu, T.Border, 1)
            U.Pad(menu, 5, 5, 0, 0)
            U.List(menu, Enum.FillDirection.Vertical, 2)
            ContextMenu._active = menu

            menu.BackgroundTransparency = 1
            U.Tween(menu, {BackgroundTransparency=0}, 0.15)

            for _, item in pairs(items) do
                if item == "separator" then
                    U.New("Frame", {
                        Size=UDim2.new(1,-16,0,1),
                        BackgroundColor3=T.Border,
                        BorderSizePixel=0,
                        LayoutOrder=99, Parent=menu
                    })
                else
                    local btn = U.New("TextButton", {
                        Text=(item.Icon and item.Icon.."  " or "") .. (item.Name or ""),
                        Font=Enum.Font.Gotham, TextSize=12,
                        TextColor3=item.Danger and T.Error or T.Text,
                        TextXAlignment=Enum.TextXAlignment.Left,
                        Size=UDim2.new(1,0,0,30),
                        BackgroundColor3=T.Surface,
                        BackgroundTransparency=1,
                        BorderSizePixel=0, Parent=menu
                    })
                    U.Corner(btn, 6)
                    U.Pad(btn, 0,0,12,12)

                    btn.MouseEnter:Connect(function()
                        U.Tween(btn, {BackgroundColor3=T.SurfaceHov, BackgroundTransparency=0}, 0.1)
                    end)
                    btn.MouseLeave:Connect(function()
                        U.Tween(btn, {BackgroundTransparency=1}, 0.1)
                    end)
                    btn.MouseButton1Click:Connect(function()
                        pcall(function() menu:Destroy() end)
                        ContextMenu._active = nil
                        if item.Callback then task.spawn(item.Callback) end
                    end)
                end
            end

            local conn
            conn = UserInputService.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                    task.delay(0.05, function()
                        pcall(function() menu:Destroy() end)
                        ContextMenu._active = nil
                        conn:Disconnect()
                    end)
                end
            end)
        end
    end)
end

local WatermarkSystem = {}

function WatermarkSystem.Create(cfg, screenGui, T)
    cfg = cfg or {}
    if not cfg.Enabled then return end
    T = T or ThemeEngine.Presets.Dark

    local positions = {
        TopLeft     = UDim2.new(0,12,0,12),
        TopRight    = UDim2.new(1,-12,0,12),
        BottomLeft  = UDim2.new(0,12,1,-12),
        BottomRight = UDim2.new(1,-12,1,-12),
    }
    local anchors = {
        TopLeft=Vector2.new(0,0), TopRight=Vector2.new(1,0),
        BottomLeft=Vector2.new(0,1), BottomRight=Vector2.new(1,1),
    }
    local pos = cfg.Position or "TopRight"

    local wm = U.New("Frame", {
        Name="Watermark",
        Size=UDim2.new(0,0,0,28),
        AutomaticSize=Enum.AutomaticSize.X,
        Position=positions[pos] or positions.TopRight,
        AnchorPoint=anchors[pos] or Vector2.new(1,0),
        BackgroundColor3=T.Surface,
        BackgroundTransparency=0.2,
        BorderSizePixel=0, ZIndex=120,
        Parent=screenGui
    })
    U.Corner(wm, 7)
    U.Stroke(wm, T.Border, 1)
    U.Pad(wm, 0,0,10,10)
    U.List(wm, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)

    U.New("Frame", {
        Size=UDim2.new(0,6,0,6),
        BackgroundColor3=T.Accent,
        BorderSizePixel=0, Parent=wm
    }):CFrame = CFrame.new()
    local dot = U.New("Frame", {
        Size=UDim2.new(0,6,0,6),
        BackgroundColor3=T.Success,
        BorderSizePixel=0, Parent=wm
    })
    U.Corner(dot, 3)

    local label = U.New("TextLabel", {
        Text=cfg.Text or "NovaUI",
        Font=Enum.Font.GothamMedium, TextSize=12,
        TextColor3=T.TextSub, BackgroundTransparency=1,
        AutomaticSize=Enum.AutomaticSize.X,
        Size=UDim2.new(0,0,1,0), Parent=wm
    })

    if cfg.ShowFPS then
        local fpsLabel = U.New("TextLabel", {
            Text="FPS: --", Font=Enum.Font.GothamMedium, TextSize=12,
            TextColor3=T.Accent, BackgroundTransparency=1,
            AutomaticSize=Enum.AutomaticSize.X,
            Size=UDim2.new(0,0,1,0), Parent=wm
        })
        local frames, last = 0, tick()
        RunService.RenderStepped:Connect(function()
            frames += 1
            if tick()-last >= 0.5 then
                local fps = math.round(frames/(tick()-last))
                fpsLabel.Text = "FPS: "..fps
                fpsLabel.TextColor3 = fps>=55 and T.Success or fps>=30 and T.Warning or T.Error
                frames, last = 0, tick()
            end
        end)
    end

    WatermarkSystem._frame = wm
    return wm
end

local function CreateSplash(cfg, screenGui)
    cfg = cfg or {}
    local splash = U.New("Frame", {
        Name="Splash", Size=UDim2.new(1,0,1,0),
        BackgroundColor3=Color3.fromRGB(10,10,15),
        ZIndex=999, Parent=screenGui
    })

    local center = U.New("Frame", {
        Size=UDim2.new(0,280,0,120),
        Position=UDim2.new(0.5,-140,0.5,-60),
        BackgroundTransparency=1,
        ZIndex=1000, Parent=splash
    })
    U.List(center, Enum.FillDirection.Vertical, 16, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)

    local nameLabel = U.New("TextLabel", {
        Text=cfg.Name or "NovaUI",
        Font=Enum.Font.GothamBold, TextSize=28,
        TextColor3=Color3.fromRGB(240,240,255),
        BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,36),
        TextXAlignment=Enum.TextXAlignment.Center,
        ZIndex=1001, Parent=center
    })

    if cfg.Version then
        U.New("TextLabel", {
            Text="Version " .. cfg.Version,
            Font=Enum.Font.Gotham, TextSize=12,
            TextColor3=Color3.fromRGB(99,102,241),
            BackgroundTransparency=1,
            Size=UDim2.new(1,0,0,16),
            TextXAlignment=Enum.TextXAlignment.Center,
            ZIndex=1001, Parent=center
        })
    end

    local pbg = U.New("Frame", {
        Size=UDim2.new(0,200,0,3),
        BackgroundColor3=Color3.fromRGB(35,35,50),
        BorderSizePixel=0, ZIndex=1001, Parent=center
    })
    U.Corner(pbg, 2)
    local pfill = U.New("Frame", {
        Size=UDim2.new(0,0,1,0),
        BackgroundColor3=Color3.fromRGB(99,102,241),
        BorderSizePixel=0, ZIndex=1002, Parent=pbg
    })
    U.Corner(pfill, 2)

    local statusLabel = U.New("TextLabel", {
        Text=cfg.Status or "Initializing...",
        Font=Enum.Font.Gotham, TextSize=11,
        TextColor3=Color3.fromRGB(100,100,130),
        BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,14),
        TextXAlignment=Enum.TextXAlignment.Center,
        ZIndex=1001, Parent=center
    })

    local duration = cfg.Duration or 2
    U.Tween(pfill, {Size=UDim2.new(1,0,1,0)}, duration*0.85, Enum.EasingStyle.Quart)

    task.delay(duration, function()
        U.Tween(splash, {BackgroundTransparency=1}, 0.4)
        task.delay(0.4, function()
            pcall(function() splash:Destroy() end)
        end)
    end)

    return {
        SetStatus = function(text)
            statusLabel.Text = text
        end
    }
end

local NovaUI = {}
NovaUI.__index = NovaUI
NovaUI._windows = {}
NovaUI._windowCount = 0
NovaUI._configData = {}

local ScreenGui = U.New("ScreenGui", {
    Name="NovaUI_v2", ResetOnSpawn=false,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset=true,
    Parent = (pcall(function() return CoreGui end)) and CoreGui or LocalPlayer.PlayerGui
})

TooltipSystem.Init(ScreenGui)
NotifSystem.Init(ScreenGui)
DialogSystem.Init(ScreenGui)
ContextMenu.Init(ScreenGui)

function NovaUI:Splash(cfg)
    return CreateSplash(cfg, ScreenGui)
end

function NovaUI:Notify(cfg)
    return NotifSystem.Push(cfg, self._activeTheme or ThemeEngine.Presets.Dark)
end

function NovaUI:Dialog(cfg)
    return DialogSystem.Open(cfg, self._activeTheme or ThemeEngine.Presets.Dark)
end

function NovaUI:CreateWindow(cfg)
    cfg = cfg or {}

    local T = ThemeEngine.Build(cfg.Theme or "Dark", cfg.AccentColor)
    NovaUI._activeTheme = T

    if cfg.SaveConfig and cfg.ConfigKey then
        ConfigSystem.Load(cfg.ConfigKey)
    end

    NovaUI._windowCount += 1
    local wOffset = (NovaUI._windowCount - 1) * 28

    local WIN_SIZE = cfg.Size or UDim2.new(0, 580, 0, 460)
    local WIN_POS  = cfg.Position or UDim2.new(0.5, -290 + wOffset, 0.5, -230 + wOffset)

    local Window = {
        _theme      = T,
        _themeName  = cfg.Theme or "Dark",
        _accent     = cfg.AccentColor or T.Accent,
        _tabs       = {},
        _activeTab  = nil,
        _callbacks  = {},
        _flags      = {},
        _configKey  = cfg.ConfigKey,
        _saveConfig = cfg.SaveConfig,
        _minimized  = false,
        _hidden     = false,
    }

    local MainFrame = U.New("Frame", {
        Name="NovaWindow_"..NovaUI._windowCount,
        Size=WIN_SIZE, Position=WIN_POS,
        BackgroundColor3=T.BG,
        BorderSizePixel=0, ClipsDescendants=false,
        Parent=ScreenGui
    })
    U.Corner(MainFrame, 13)
    U.Stroke(MainFrame, T.Border, 1)
    U.SizeConstraint(MainFrame, cfg.MinSize and Vector2.new(cfg.MinSize.X, cfg.MinSize.Y) or Vector2.new(360,280))

    U.New("ImageLabel", {
        AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new(0.5,0,0.5,10),
        Size=UDim2.new(1,40,1,40),
        BackgroundTransparency=1,
        Image="rbxassetid://6015897843",
        ImageColor3=T.Shadow,
        ImageTransparency=0.5,
        ScaleType=Enum.ScaleType.Slice,
        SliceCenter=Rect.new(49,49,450,450),
        ZIndex=-1, Parent=MainFrame
    })

    Window._frame = MainFrame

    local TitleBar = U.New("Frame", {
        Name="TitleBar",
        Size=UDim2.new(1,0,0,52),
        BackgroundColor3=T.TitleBar,
        BorderSizePixel=0, Parent=MainFrame
    })
    U.Corner(TitleBar, 13)

    U.New("Frame", {
        Size=UDim2.new(1,0,0,13),
        Position=UDim2.new(0,0,1,-13),
        BackgroundColor3=T.TitleBar,
        BorderSizePixel=0, Parent=TitleBar
    })
    U.Stroke(TitleBar, Color3.fromRGB(0,0,0,0), 0)

    local accentBar = U.New("Frame", {
        Size=UDim2.new(0,3,0,24),
        Position=UDim2.new(0,15,0.5,-12),
        BackgroundColor3=T.Accent, BorderSizePixel=0, Parent=TitleBar
    })
    U.Corner(accentBar, 2)

    local TitleLabel = U.New("TextLabel", {
        Text=cfg.Title or "NovaUI",
        Font=Enum.Font.GothamBold, TextSize=15,
        TextColor3=T.Text, TextXAlignment=Enum.TextXAlignment.Left,
        BackgroundTransparency=1,
        Position=UDim2.new(0,26,0,7),
        Size=UDim2.new(0.5,0,0,20),
        Parent=TitleBar
    })

    local SubLabel = U.New("TextLabel", {
        Text=cfg.SubTitle or "",
        Font=Enum.Font.Gotham, TextSize=10,
        TextColor3=T.TextMuted, TextXAlignment=Enum.TextXAlignment.Left,
        BackgroundTransparency=1,
        Position=UDim2.new(0,26,0,28),
        Size=UDim2.new(0.5,0,0,14),
        Parent=TitleBar
    })

    local BtnFrame = U.New("Frame", {
        Size=UDim2.new(0,80,0,24),
        Position=UDim2.new(1,-92,0.5,-12),
        BackgroundTransparency=1, Parent=TitleBar
    })
    U.List(BtnFrame, Enum.FillDirection.Horizontal, 6,
        Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

    local themeToggleBtn = U.New("TextButton", {
        Text=T == ThemeEngine.Build("Dark") and "☀" or "🌙",
        Font=Enum.Font.Gotham, TextSize=13,
        TextColor3=T.TextSub,
        Size=UDim2.new(0,26,0,26),
        BackgroundColor3=T.SurfaceAlt,
        BorderSizePixel=0, Parent=BtnFrame
    })
    U.Corner(themeToggleBtn, 7)

    local minBtn = U.New("TextButton", {
        Text="", Size=UDim2.new(0,12,0,12),
        BackgroundColor3=T.WinMin,
        BorderSizePixel=0, Parent=BtnFrame
    })
    U.Corner(minBtn, 6)

    local closeBtn = U.New("TextButton", {
        Text="", Size=UDim2.new(0,12,0,12),
        BackgroundColor3=T.WinClose,
        BorderSizePixel=0, Parent=BtnFrame
    })
    U.Corner(closeBtn, 6)

    U.Draggable(MainFrame, TitleBar)

    local SearchBar = U.New("Frame", {
        Name="SearchBar",
        Size=UDim2.new(1,-24,0,32),
        Position=UDim2.new(0,12,0,56),
        BackgroundColor3=T.InputBG,
        BorderSizePixel=0, Visible=false,
        Parent=MainFrame
    })
    U.Corner(SearchBar, 9)
    U.Stroke(SearchBar, T.Border, 1)

    local searchIcon = U.New("TextLabel", {
        Text="🔍", Font=Enum.Font.Gotham, TextSize=12,
        BackgroundTransparency=1,
        Position=UDim2.new(0,8,0,0),
        Size=UDim2.new(0,20,1,0),
        Parent=SearchBar
    })

    local searchBox = U.New("TextBox", {
        PlaceholderText="Search components...",
        Font=Enum.Font.Gotham, TextSize=12,
        TextColor3=T.Text, PlaceholderColor3=T.TextMuted,
        TextXAlignment=Enum.TextXAlignment.Left,
        BackgroundTransparency=1, ClearTextOnFocus=false,
        Position=UDim2.new(0,32,0,0),
        Size=UDim2.new(1,-40,1,0),
        Parent=SearchBar
    })
    Window._searchBox = searchBox

    UserInputService.InputBegan:Connect(function(i, gp)
        if gp then return end
        if i.KeyCode == Enum.KeyCode.F
        and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
            SearchBar.Visible = not SearchBar.Visible
            if SearchBar.Visible then searchBox:CaptureFocus() end
        end
    end)

    local TabBar = U.New("ScrollingFrame", {
        Name="TabBar",
        Size=UDim2.new(1,-24,0,32),
        Position=UDim2.new(0,12,0,58),
        BackgroundTransparency=1,
        BorderSizePixel=0,
        ScrollBarThickness=0,
        CanvasSize=UDim2.new(0,0,0,0),
        AutomaticCanvasSize=Enum.AutomaticSize.X,
        ScrollingDirection=Enum.ScrollingDirection.X,
        Parent=MainFrame
    })
    local TabLayout = U.List(TabBar, Enum.FillDirection.Horizontal, 5,
        Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
    Window._tabBar = TabBar
    Window._tabBarPos = UDim2.new(0,12,0,58)

    local Divider = U.New("Frame", {
        Size=UDim2.new(1,-24,0,1),
        Position=UDim2.new(0,12,0,96),
        BackgroundColor3=T.Border,
        BorderSizePixel=0, Parent=MainFrame
    })
    Window._divider = Divider
    Window._dividerPos = UDim2.new(0,12,0,96)

    local ContentArea = U.New("Frame", {
        Name="ContentArea",
        Size=UDim2.new(1,-24,1,-112),
        Position=UDim2.new(0,12,0,100),
        BackgroundTransparency=1,
        ClipsDescendants=true,
        Parent=MainFrame
    })
    Window._contentArea = ContentArea
    Window._contentPos  = UDim2.new(0,12,0,100)

    local TrayBar = U.New("Frame", {
        Name="TrayBar",
        Size=UDim2.new(0,200,0,36),
        Position=UDim2.new(0.5,-100,1,-48),
        BackgroundColor3=T.TitleBar,
        BorderSizePixel=0,
        Visible=false, ZIndex=50,
        Parent=ScreenGui
    })
    U.Corner(TrayBar, 18)
    U.Stroke(TrayBar, T.Border, 1)
    U.List(TrayBar, Enum.FillDirection.Horizontal, 10,
        Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)

    U.New("TextLabel", {
        Text=cfg.Title or "NovaUI",
        Font=Enum.Font.GothamBold, TextSize=12,
        TextColor3=T.Text, BackgroundTransparency=1,
        Size=UDim2.new(0,0,1,0), AutomaticSize=Enum.AutomaticSize.X,
        Parent=TrayBar
    })

    local trayExpand = U.New("TextButton", {
        Text="⬆", Font=Enum.Font.Gotham, TextSize=11,
        TextColor3=T.Accent,
        Size=UDim2.new(0,24,0,24),
        BackgroundColor3=T.SurfaceAlt,
        BorderSizePixel=0, Parent=TrayBar
    })
    U.Corner(trayExpand, 12)

    U.Draggable(TrayBar, TrayBar)
    Window._tray = TrayBar

    local function ApplyTheme(newName, newAccent)
        T = ThemeEngine.Build(newName, newAccent or Window._accent)
        Window._theme = T
        Window._themeName = newName
        NovaUI._activeTheme = T

        U.Tween(MainFrame, {BackgroundColor3=T.BG}, 0.3)
        U.Tween(TitleBar,  {BackgroundColor3=T.TitleBar}, 0.3)
        U.Tween(Divider,   {BackgroundColor3=T.Border}, 0.3)
        U.Tween(accentBar, {BackgroundColor3=T.Accent}, 0.3)
        TitleLabel.TextColor3 = T.Text
        SubLabel.TextColor3   = T.TextMuted
        themeToggleBtn.TextColor3 = T.TextSub
        U.Tween(themeToggleBtn, {BackgroundColor3=T.SurfaceAlt}, 0.3)
        themeToggleBtn.Text = newName == "Dark" and "☀" or "🌙"

        for _, c in pairs(MainFrame:GetDescendants()) do
            if c:IsA("UIStroke") and c.Parent == MainFrame then
                U.Tween(c, {Color=T.Border}, 0.3)
            end
        end
        U.Tween(SearchBar, {BackgroundColor3=T.InputBG}, 0.3)
        searchBox.TextColor3 = T.Text
        searchBox.PlaceholderColor3 = T.TextMuted

        for _, cb in pairs(Window._callbacks) do
            pcall(cb, T)
        end
    end
    Window._applyTheme = ApplyTheme

    themeToggleBtn.MouseButton1Click:Connect(function()
        local next = Window._themeName == "Dark" and "Light" or "Dark"
        ApplyTheme(next, Window._accent)
    end)

    local full_size = WIN_SIZE
    minBtn.MouseButton1Click:Connect(function()
        Window._minimized = not Window._minimized
        if Window._minimized then
            U.Tween(MainFrame, {Size=UDim2.new(WIN_SIZE.X.Scale,WIN_SIZE.X.Offset,0,0),
                BackgroundTransparency=1}, 0.3, Enum.EasingStyle.Quart)
            task.delay(0.3, function()
                MainFrame.Visible = false
                TrayBar.Visible = true
                U.Tween(TrayBar, {BackgroundTransparency=0}, 0.2)
            end)
        else
            TrayBar.Visible = false
            MainFrame.Visible = true
            MainFrame.BackgroundTransparency = 1
            MainFrame.Size = UDim2.new(WIN_SIZE.X.Scale,WIN_SIZE.X.Offset,0,0)
            U.Tween(MainFrame, {Size=WIN_SIZE, BackgroundTransparency=0}, 0.4, Enum.EasingStyle.Back)
        end
    end)

    trayExpand.MouseButton1Click:Connect(function()
        minBtn.MouseButton1Click:Fire()
    end)

    closeBtn.MouseButton1Click:Connect(function()
        if Window._saveConfig and Window._configKey then
            ConfigSystem.Save(Window._configKey, Window._flags)
        end
        U.Tween(MainFrame, {Size=UDim2.new(WIN_SIZE.X.Scale,WIN_SIZE.X.Offset,0,0),
            BackgroundTransparency=1}, 0.3)
        task.delay(0.3, function()
            pcall(function() MainFrame:Destroy() end)
            pcall(function() TrayBar:Destroy() end)
        end)
    end)

    if cfg.Keybind then
        UserInputService.InputBegan:Connect(function(i, gp)
            if gp then return end
            if i.KeyCode == cfg.Keybind then
                Window._hidden = not Window._hidden
                MainFrame.Visible = not Window._hidden
            end
        end)
    end

    if cfg.Watermark then
        WatermarkSystem.Create(cfg.Watermark, ScreenGui, T)
    end

    MainFrame.Size = UDim2.new(WIN_SIZE.X.Scale, WIN_SIZE.X.Offset, 0, 0)
    MainFrame.BackgroundTransparency = 1
    U.Tween(MainFrame, {Size=WIN_SIZE, BackgroundTransparency=0}, 0.45, Enum.EasingStyle.Back)

    ContextMenu.Attach(TitleBar, {
        {Icon="🌙", Name="Toggle Theme", Callback=function()
            local next = Window._themeName=="Dark" and "Light" or "Dark"
            ApplyTheme(next, Window._accent)
        end},
        {Icon="🔍", Name="Toggle Search (Ctrl+F)", Callback=function()
            SearchBar.Visible = not SearchBar.Visible
        end},
        "separator",
        {Icon="✕", Name="Close Window", Danger=true, Callback=function()
            closeBtn.MouseButton1Click:Fire()
        end},
    }, T)

    function Window:AddTab(tabCfg)
        tabCfg = tabCfg or {}
        local T    = self._theme
        local name = tabCfg.Name or "Tab"
        local icon = tabCfg.Icon or ""
        local badge= tabCfg.Badge
        local tip  = tabCfg.Tooltip

        local Tab = { _sections={}, _components={} }

        local TabBtn = U.New("TextButton", {
            Name="Tab_"..name,
            Text="",
            Size=UDim2.new(0,0,1,0),
            AutomaticSize=Enum.AutomaticSize.X,
            BackgroundColor3=T.TabInactive,
            BorderSizePixel=0, Parent=TabBar
        })
        U.Corner(TabBtn, 7)
        U.Pad(TabBtn, 0,0,10,10)

        local tabInner = U.New("Frame", {
            Size=UDim2.new(1,0,1,0),
            BackgroundTransparency=1, Parent=TabBtn
        })
        U.List(tabInner, Enum.FillDirection.Horizontal, 5,
            Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
        U.Pad(tabInner, 0,0,0,0)

        if icon ~= "" then
            U.New("TextLabel", {
                Text=icon, Font=Enum.Font.Gotham, TextSize=12,
                TextColor3=T.TextSub, BackgroundTransparency=1,
                Size=UDim2.new(0,16,1,0), Parent=tabInner
            })
        end

        local tabTextLabel = U.New("TextLabel", {
            Text=name, Font=Enum.Font.GothamMedium, TextSize=11,
            TextColor3=T.TextSub, BackgroundTransparency=1,
            Size=UDim2.new(0,0,1,0), AutomaticSize=Enum.AutomaticSize.X,
            Parent=tabInner
        })

        if badge then
            local badgeFrame = U.New("Frame", {
                Size=UDim2.new(0,0,0,14),
                AutomaticSize=Enum.AutomaticSize.X,
                BackgroundColor3=T.Accent,
                BorderSizePixel=0, Parent=tabInner
            })
            U.Corner(badgeFrame, 4)
            U.Pad(badgeFrame, 0,0,4,4)
            U.New("TextLabel", {
                Text=badge, Font=Enum.Font.GothamBold, TextSize=8,
                TextColor3=Color3.new(1,1,1), BackgroundTransparency=1,
                Size=UDim2.new(0,0,1,0), AutomaticSize=Enum.AutomaticSize.X,
                Parent=badgeFrame
            })
        end

        if tip then TooltipSystem.Attach(TabBtn, tip, T) end

        local TabContent = U.New("ScrollingFrame", {
            Name=name.."_Content",
            Size=UDim2.new(1,0,1,0),
            BackgroundTransparency=1,
            BorderSizePixel=0,
            ScrollBarThickness=3,
            ScrollBarImageColor3=T.ScrollBar,
            CanvasSize=UDim2.new(0,0,0,0),
            AutomaticCanvasSize=Enum.AutomaticSize.Y,
            Visible=false, Parent=ContentArea
        })
        local contentLayout = U.List(TabContent, Enum.FillDirection.Vertical, 8)
        U.Pad(TabContent, 4,14,0,4)
        Tab._content = TabContent

        searchBox:GetPropertyChangedSignal("Text"):Connect(function()
            local q = searchBox.Text:lower()
            if q == "" then
                for _, c in pairs(Tab._components) do
                    if c._row then c._row.Visible = true end
                end
                return
            end
            for _, c in pairs(Tab._components) do
                if c._row and c._name then
                    c._row.Visible = c._name:lower():find(q, 1, true) ~= nil
                end
            end
        end)

        table.insert(Window._callbacks, function(NT)
            local isActive = Window._activeTab == Tab
            U.Tween(TabBtn, {BackgroundColor3 = isActive and NT.Accent or NT.TabInactive}, 0.2)
            tabTextLabel.TextColor3 = isActive and Color3.new(1,1,1) or NT.TextSub
            TabContent.ScrollBarImageColor3 = NT.ScrollBar
            if icon ~= "" then
                local ic = tabInner:GetChildren()[1]
                if ic and ic:IsA("TextLabel") then ic.TextColor3 = isActive and Color3.new(1,1,1) or NT.TextSub end
            end
        end)

        local function Activate()

            if Window._activeTab and Window._activeTab ~= Tab then
                local prev = Window._activeTab
                U.Tween(prev._btn, {BackgroundColor3=T.TabInactive}, 0.2)
                prev._btnText.TextColor3 = T.TextSub
                if prev._btnIcon then prev._btnIcon.TextColor3 = T.TextSub end
                prev._content.Visible = false
            end
            Window._activeTab = Tab
            U.Tween(TabBtn, {BackgroundColor3=T.Accent}, 0.2)
            tabTextLabel.TextColor3 = Color3.new(1,1,1)
            if icon ~= "" then
                local ic = tabInner:GetChildren()[1]
                if ic and ic:IsA("TextLabel") then ic.TextColor3 = Color3.new(1,1,1) end
            end
            TabContent.Visible = true
        end

        Tab._btn     = TabBtn
        Tab._btnText = tabTextLabel
        Tab._btnIcon = icon ~= "" and tabInner:GetChildren()[1] or nil
        TabBtn.MouseButton1Click:Connect(Activate)
        table.insert(self._tabs, Tab)
        if #self._tabs == 1 then Activate() end

        function Tab:AddSection(secCfg)
            secCfg = secCfg or {}
            local T = Window._theme
            local sName = secCfg.Name or "Section"
            local collapsible = secCfg.Collapsible ~= false
            local collapsed = secCfg.DefaultCollapsed or false

            local Section = { _components={} }

            local Card = U.New("Frame", {
                Name=sName.."_Card",
                Size=UDim2.new(1,0,0,0),
                AutomaticSize=Enum.AutomaticSize.Y,
                BackgroundColor3=T.Surface,
                BorderSizePixel=0, Parent=TabContent
            })
            U.Corner(Card, 10)
            U.Stroke(Card, T.Border, 1)

            local CardInner = U.New("Frame", {
                Size=UDim2.new(1,0,0,0),
                AutomaticSize=Enum.AutomaticSize.Y,
                BackgroundTransparency=1, Parent=Card
            })
            U.Pad(CardInner, 10, 10, 12, 12)
            U.List(CardInner, Enum.FillDirection.Vertical, 8)

            local Header = U.New("Frame", {
                Size=UDim2.new(1,0,0,24),
                BackgroundTransparency=1,
                LayoutOrder=0, Parent=CardInner
            })
            U.List(Header, Enum.FillDirection.Horizontal, 6,
                Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

            if secCfg.Icon then
                U.New("TextLabel", {
                    Text=secCfg.Icon, Font=Enum.Font.Gotham, TextSize=12,
                    TextColor3=T.Accent, BackgroundTransparency=1,
                    Size=UDim2.new(0,16,1,0), Parent=Header
                })
            end

            local secTitleLbl = U.New("TextLabel", {
                Text=sName:upper(),
                Font=Enum.Font.GothamBold, TextSize=10,
                TextColor3=T.Accent,
                TextXAlignment=Enum.TextXAlignment.Left,
                BackgroundTransparency=1,
                Size=UDim2.new(1,-30,1,0), Parent=Header
            })

            local collapseBtn
            if collapsible then
                collapseBtn = U.New("TextButton", {
                    Text=collapsed and "▶" or "▼",
                    Font=Enum.Font.Gotham, TextSize=9,
                    TextColor3=T.TextMuted,
                    Size=UDim2.new(0,18,0,18),
                    BackgroundTransparency=1,
                    Parent=Header
                })
            end

            U.New("Frame", {
                Size=UDim2.new(1,0,0,1),
                Position=UDim2.new(0,0,1,-1),
                BackgroundColor3=T.Border,
                BorderSizePixel=0, Parent=Header
            })

            local ContentWrapper = U.New("Frame", {
                Name="ContentWrapper",
                Size=UDim2.new(1,0,0,0),
                AutomaticSize=Enum.AutomaticSize.Y,
                BackgroundTransparency=1,
                LayoutOrder=1, Visible=not collapsed,
                Parent=CardInner
            })
            U.List(ContentWrapper, Enum.FillDirection.Vertical, 8)

            if collapsible and collapseBtn then
                collapseBtn.MouseButton1Click:Connect(function()
                    collapsed = not collapsed
                    collapseBtn.Text = collapsed and "▶" or "▼"
                    ContentWrapper.Visible = not collapsed
                end)
            end

            table.insert(Window._callbacks, function(NT)
                U.Tween(Card, {BackgroundColor3=NT.Surface}, 0.3)
                secTitleLbl.TextColor3 = NT.Accent
                for _, s in pairs(Card:GetDescendants()) do
                    if s:IsA("UIStroke") and s.Parent == Card then
                        U.Tween(s, {Color=NT.Border}, 0.3)
                    end
                end
            end)

            local lo = 1

            local function MakeRow(h)
                local row = U.New("Frame", {
                    Size=UDim2.new(1,0,0,h or 34),
                    BackgroundTransparency=1,
                    LayoutOrder=lo, Parent=ContentWrapper
                })
                lo += 1
                return row
            end

            local function MakeLbl(parent, text, sub)
                local wrap = U.New("Frame", {
                    Size=UDim2.new(0.55,0,1,0),
                    BackgroundTransparency=1, Parent=parent
                })
                U.New("TextLabel", {
                    Text=text, Font=Enum.Font.Gotham, TextSize=13,
                    TextColor3=Window._theme.Text,
                    TextXAlignment=Enum.TextXAlignment.Left,
                    BackgroundTransparency=1,
                    Size=UDim2.new(1,0,sub and 0 or 1,0),
                    Size=UDim2.new(1,0,0,sub and 18 or 34),
                    Parent=wrap
                })
                if sub then
                    U.New("TextLabel", {
                        Text=sub, Font=Enum.Font.Gotham, TextSize=10,
                        TextColor3=Window._theme.TextMuted,
                        TextXAlignment=Enum.TextXAlignment.Left,
                        BackgroundTransparency=1,
                        Position=UDim2.new(0,0,0,18),
                        Size=UDim2.new(1,0,0,14),
                        Parent=wrap
                    })
                end
                return wrap
            end

            function Section:AddButton(c)
                c = c or {}
                local T = Window._theme
                local row = MakeRow(36)
                local disabled = c.Disabled or false

                local btnColors = {
                    primary = T.Accent,
                    secondary = T.SurfaceAlt,
                    danger = T.Error,
                }
                local btnStyle = c.Style or "primary"
                local btnColor = btnColors[btnStyle] or T.Accent
                local textColor = (btnStyle=="secondary") and T.Text or Color3.new(1,1,1)

                local btn = U.New("TextButton", {
                    Text=(c.Icon and c.Icon.."  " or "") .. (c.Name or "Button"),
                    Font=Enum.Font.GothamMedium, TextSize=13,
                    TextColor3=disabled and T.TextDisabled or textColor,
                    Size=UDim2.new(1,0,1,0),
                    BackgroundColor3=disabled and T.SurfaceAlt or btnColor,
                    BorderSizePixel=0,
                    AutoButtonColor=false, Parent=row
                })
                U.Corner(btn, 8)
                if btnStyle=="secondary" then U.Stroke(btn, T.Border, 1) end

                if not disabled then
                    btn.MouseEnter:Connect(function()
                        U.Tween(btn, {BackgroundColor3=
                            btnStyle=="secondary" and T.SurfaceHov or
                            (btnStyle=="danger" and Color3.new(0.95,0.2,0.2) or T.AccentHov)
                        }, 0.15)
                    end)
                    btn.MouseLeave:Connect(function()
                        U.Tween(btn, {BackgroundColor3=btnColor}, 0.15)
                    end)
                    btn.MouseButton1Down:Connect(function()
                        U.Tween(btn, {Size=UDim2.new(0.97,0,0.92,0)}, 0.08)
                    end)
                    btn.MouseButton1Up:Connect(function()
                        U.Spring(btn, {Size=UDim2.new(1,0,1,0)}, 0.25)
                    end)
                    btn.MouseButton1Click:Connect(function()
                        if c.Callback then task.spawn(c.Callback) end
                    end)
                end

                if c.Tooltip then TooltipSystem.Attach(btn, c.Tooltip, T) end

                local obj = {_row=row, _name=c.Name}
                table.insert(Tab._components, obj)
                table.insert(Section._components, obj)

                table.insert(Window._callbacks, function(NT)
                    if not disabled then
                        local nc = btnColors
                        nc.primary=NT.Accent; nc.secondary=NT.SurfaceAlt; nc.danger=NT.Error
                        U.Tween(btn, {BackgroundColor3=nc[btnStyle] or NT.Accent}, 0.3)
                    end
                    if btnStyle=="secondary" then
                        for _,s in pairs(btn:GetDescendants()) do
                            if s:IsA("UIStroke") then s.Color=NT.Border end
                        end
                    end
                end)

                local btnObj = {}
                function btnObj:SetDisabled(v)
                    disabled = v
                    btn.BackgroundColor3 = v and T.SurfaceAlt or btnColor
                    btn.TextColor3 = v and T.TextDisabled or textColor
                end
                return btnObj
            end

            function Section:AddToggle(c)
                c = c or {}
                local T = Window._theme
                local disabled = c.Disabled or false
                local flag = c.Flag
                local toggled = flag and ConfigSystem.Get(flag, c.Default or false) or (c.Default or false)
                local row = MakeRow(c.Description and 44 or 34)

                MakeLbl(row, (c.Icon and c.Icon.."  " or "") .. (c.Name or "Toggle"), c.Description)

                local track = U.New("Frame", {
                    Size=UDim2.new(0,44,0,24),
                    Position=UDim2.new(1,-44,0.5,-12),
                    BackgroundColor3=toggled and T.Accent or T.ToggleOff,
                    BorderSizePixel=0, Parent=row
                })
                U.Corner(track, 12)
                if disabled then track.BackgroundTransparency = 0.5 end

                local knob = U.New("Frame", {
                    Size=UDim2.new(0,18,0,18),
                    Position=toggled and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9),
                    BackgroundColor3=Color3.new(1,1,1),
                    Parent=track
                })
                U.Corner(knob, 9)

                local function SetToggle(v, silent)
                    toggled = v
                    local nt = Window._theme
                    U.Tween(track, {BackgroundColor3=v and nt.Accent or nt.ToggleOff}, 0.22)
                    U.Spring(knob, {Position=v and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)}, 0.28)
                    if flag then ConfigSystem.Set(flag, v) end
                    if not silent and c.Callback then task.spawn(c.Callback, v) end
                end

                if not disabled then
                    local clickBtn = U.New("TextButton", {
                        Text="", Size=UDim2.new(1,0,1,0),
                        BackgroundTransparency=1, Parent=row
                    })
                    clickBtn.MouseButton1Click:Connect(function() SetToggle(not toggled) end)
                end

                if c.Tooltip then TooltipSystem.Attach(row, c.Tooltip, T) end

                table.insert(Window._callbacks, function(NT)
                    U.Tween(track, {BackgroundColor3=toggled and NT.Accent or NT.ToggleOff}, 0.3)
                    for _, lbl in pairs(row:GetDescendants()) do
                        if lbl:IsA("TextLabel") then
                            lbl.TextColor3 = lbl.TextSize >= 12 and NT.Text or NT.TextMuted
                        end
                    end
                end)

                local obj = {_row=row, _name=c.Name}
                function obj:Set(v) SetToggle(v, false) end
                function obj:Get() return toggled end
                table.insert(Tab._components, obj)
                table.insert(Section._components, obj)
                return obj
            end

            function Section:AddSlider(c)
                c = c or {}
                local T = Window._theme
                local min = c.Min or 0
                local max = c.Max or 100
                local step = c.Step or 1
                local flag = c.Flag
                local val = flag and ConfigSystem.Get(flag, c.Default or min) or (c.Default or min)
                val = math.clamp(val, min, max)
                local suffix = c.Suffix or ""
                local disabled = c.Disabled or false
                local row = MakeRow(54)

                local topRow = U.New("Frame", {
                    Size=UDim2.new(1,0,0,20),
                    BackgroundTransparency=1, Parent=row
                })
                local nameLbl = U.New("TextLabel", {
                    Text=(c.Icon and c.Icon.."  " or "") .. (c.Name or "Slider"),
                    Font=Enum.Font.Gotham, TextSize=13,
                    TextColor3=T.Text, TextXAlignment=Enum.TextXAlignment.Left,
                    BackgroundTransparency=1,
                    Size=UDim2.new(0.65,0,1,0), Parent=topRow
                })
                local valLbl = U.New("TextLabel", {
                    Text=tostring(val)..suffix,
                    Font=Enum.Font.GothamMedium, TextSize=12,
                    TextColor3=T.Accent, TextXAlignment=Enum.TextXAlignment.Right,
                    BackgroundTransparency=1,
                    Size=UDim2.new(0.35,0,1,0),
                    Position=UDim2.new(0.65,0,0,0),
                    Parent=topRow
                })

                local trackBG = U.New("Frame", {
                    Size=UDim2.new(1,0,0,6),
                    Position=UDim2.new(0,0,0,28),
                    BackgroundColor3=T.SliderTrack,
                    BorderSizePixel=0, Parent=row
                })
                U.Corner(trackBG, 3)

                local pct = (val-min)/(max-min)
                local fill = U.New("Frame", {
                    Size=UDim2.new(pct,0,1,0),
                    BackgroundColor3=T.Accent,
                    BorderSizePixel=0, Parent=trackBG
                })
                U.Corner(fill, 3)

                local sknob = U.New("Frame", {
                    Size=UDim2.new(0,14,0,14),
                    Position=UDim2.new(pct,-7,0.5,-7),
                    BackgroundColor3=Color3.new(1,1,1),
                    BorderSizePixel=0, Parent=trackBG
                })
                U.Corner(sknob, 7)
                U.Stroke(sknob, T.Accent, 2)

                local function SetVal(v)
                    v = math.clamp(math.round(v/step)*step, min, max)
                    val = v
                    local p = (v-min)/(max-min)
                    fill.Size = UDim2.new(p,0,1,0)
                    sknob.Position = UDim2.new(p,-7,0.5,-7)
                    valLbl.Text = tostring(v)..suffix
                    if flag then ConfigSystem.Set(flag, v) end
                    if c.Callback then task.spawn(c.Callback, v) end
                end

                if not disabled then
                    local sliding = false
                    local function Update(x)
                        local ap = trackBG.AbsolutePosition.X
                        local as = trackBG.AbsoluteSize.X
                        local rel = math.clamp((x-ap)/as, 0, 1)
                        SetVal(min+(max-min)*rel)
                    end

                    local inputBtn = U.New("TextButton", {
                        Text="", Size=UDim2.new(1,0,0,20),
                        Position=UDim2.new(0,0,0,-7),
                        BackgroundTransparency=1, Parent=trackBG
                    })
                    inputBtn.MouseButton1Down:Connect(function() sliding=true; Update(Mouse.X) end)
                    UserInputService.InputEnded:Connect(function(i)
                        if i.UserInputType==Enum.UserInputType.MouseButton1 then sliding=false end
                    end)
                    RunService.RenderStepped:Connect(function()
                        if sliding then Update(Mouse.X) end
                    end)
                end

                if c.Tooltip then TooltipSystem.Attach(row, c.Tooltip, T) end

                table.insert(Window._callbacks, function(NT)
                    nameLbl.TextColor3 = NT.Text
                    valLbl.TextColor3  = NT.Accent
                    U.Tween(trackBG, {BackgroundColor3=NT.SliderTrack}, 0.3)
                    U.Tween(fill, {BackgroundColor3=NT.Accent}, 0.3)
                    for _,s in pairs(sknob:GetDescendants()) do
                        if s:IsA("UIStroke") then s.Color=NT.Accent end
                    end
                end)

                local obj = {_row=row, _name=c.Name}
                function obj:Set(v) SetVal(v) end
                function obj:Get() return val end
                table.insert(Tab._components, obj)
                table.insert(Section._components, obj)
                return obj
            end

            function Section:AddDropdown(c)
                c = c or {}
                local T = Window._theme
                local options = c.Options or {}
                local flag = c.Flag
                local selected = flag and ConfigSystem.Get(flag, c.Default or options[1] or "") or (c.Default or options[1] or "")
                local isOpen = false
                local disabled = c.Disabled or false
                local row = MakeRow(34)

                MakeLbl(row, (c.Icon and c.Icon.."  " or "") .. (c.Name or "Dropdown"))

                local dropBtn = U.New("TextButton", {
                    Text=tostring(selected).."  ▾",
                    Font=Enum.Font.Gotham, TextSize=12,
                    TextColor3=T.Text,
                    Size=UDim2.new(0,154,0,28),
                    Position=UDim2.new(1,-154,0.5,-14),
                    BackgroundColor3=T.SurfaceAlt,
                    BorderSizePixel=0, Parent=row
                })
                U.Corner(dropBtn, 7)
                U.Stroke(dropBtn, T.Border, 1)

                local listFrame = U.New("Frame", {
                    Name="DropList",
                    Size=UDim2.new(0,154,0,0),
                    Position=UDim2.new(1,-154,1,4),
                    BackgroundColor3=T.Surface,
                    BorderSizePixel=0,
                    ClipsDescendants=true,
                    ZIndex=20, Visible=false, Parent=row
                })
                U.Corner(listFrame, 8)
                U.Stroke(listFrame, T.Border, 1)

                local searchField, searchVal = nil, ""
                if c.Searchable then
                    local sf = U.New("Frame", {
                        Size=UDim2.new(1,0,0,28),
                        BackgroundColor3=T.InputBG,
                        BorderSizePixel=0, ZIndex=21, Parent=listFrame
                    })
                    local stb = U.New("TextBox", {
                        PlaceholderText="Search...",
                        Font=Enum.Font.Gotham, TextSize=11,
                        TextColor3=T.Text, PlaceholderColor3=T.TextMuted,
                        BackgroundTransparency=1,
                        Size=UDim2.new(1,-16,1,0),
                        Position=UDim2.new(0,8,0,0),
                        ClearTextOnFocus=false, ZIndex=22, Parent=sf
                    })
                    stb:GetPropertyChangedSignal("Text"):Connect(function()
                        searchVal = stb.Text:lower()
                        for _, child in pairs(listFrame:GetChildren()) do
                            if child:IsA("TextButton") then
                                child.Visible = child.Text:lower():find(searchVal,1,true) ~= nil
                            end
                        end
                    end)
                    searchField = stb
                end

                local scrollList = U.New("ScrollingFrame", {
                    Size=UDim2.new(1,0,1,c.Searchable and -28 or 0),
                    Position=UDim2.new(0,0,0,c.Searchable and 28 or 0),
                    BackgroundTransparency=1,
                    BorderSizePixel=0,
                    ScrollBarThickness=3,
                    ScrollBarImageColor3=T.ScrollBar,
                    CanvasSize=UDim2.new(0,0,0,0),
                    AutomaticCanvasSize=Enum.AutomaticSize.Y,
                    ZIndex=21, Parent=listFrame
                })
                U.List(scrollList, Enum.FillDirection.Vertical, 0)
                U.Pad(scrollList, 4,4,0,0)

                local optH = math.min(#options, 5) * 28 + (c.Searchable and 28 or 0) + 8
                local fullSize = UDim2.new(0,154,0,optH)

                for i, opt in ipairs(options) do
                    local optBtn = U.New("TextButton", {
                        Text=tostring(opt),
                        Font=Enum.Font.Gotham, TextSize=12,
                        TextColor3=tostring(opt)==tostring(selected) and T.Accent or T.Text,
                        TextXAlignment=Enum.TextXAlignment.Left,
                        Size=UDim2.new(1,0,0,28),
                        BackgroundTransparency=1,
                        LayoutOrder=i, ZIndex=22, Parent=scrollList
                    })
                    U.Pad(optBtn, 0,0,10,10)

                    optBtn.MouseEnter:Connect(function()
                        U.Tween(optBtn, {BackgroundColor3=T.SurfaceHov, BackgroundTransparency=0}, 0.1)
                    end)
                    optBtn.MouseLeave:Connect(function()
                        U.Tween(optBtn, {BackgroundTransparency=1}, 0.1)
                    end)
                    optBtn.MouseButton1Click:Connect(function()
                        selected = opt
                        dropBtn.Text = tostring(opt).."  ▾"
                        for _, b in pairs(scrollList:GetChildren()) do
                            if b:IsA("TextButton") then
                                b.TextColor3 = tostring(b.Text)==tostring(opt) and Window._theme.Accent or Window._theme.Text
                            end
                        end

                        isOpen = false
                        U.Tween(listFrame, {Size=UDim2.new(0,154,0,0)}, 0.2)
                        task.delay(0.2, function() listFrame.Visible=false end)
                        if flag then ConfigSystem.Set(flag, opt) end
                        if c.Callback then task.spawn(c.Callback, opt) end
                    end)
                end

                if not disabled then
                    dropBtn.MouseButton1Click:Connect(function()
                        isOpen = not isOpen
                        if isOpen then
                            listFrame.Visible = true
                            listFrame.Size = UDim2.new(0,154,0,0)
                            U.Tween(listFrame, {Size=fullSize}, 0.25, Enum.EasingStyle.Quart)
                            if searchField then searchField:CaptureFocus() end
                        else
                            U.Tween(listFrame, {Size=UDim2.new(0,154,0,0)}, 0.2)
                            task.delay(0.2, function() listFrame.Visible=false end)
                        end
                    end)
                end

                if c.Tooltip then TooltipSystem.Attach(row, c.Tooltip, T) end

                table.insert(Window._callbacks, function(NT)
                    U.Tween(dropBtn, {BackgroundColor3=NT.SurfaceAlt}, 0.3)
                    dropBtn.TextColor3 = NT.Text
                    U.Tween(listFrame, {BackgroundColor3=NT.Surface}, 0.3)
                    for _,s in pairs(dropBtn:GetDescendants()) do
                        if s:IsA("UIStroke") then s.Color=NT.Border end
                    end
                end)

                local obj = {_row=row, _name=c.Name}
                function obj:Set(v) selected=v; dropBtn.Text=tostring(v).."  ▾" end
                function obj:Get() return selected end
                table.insert(Tab._components, obj)
                table.insert(Section._components, obj)
                return obj
            end

            function Section:AddTextBox(c)
                c = c or {}
                local T = Window._theme
                local disabled = c.Disabled or false
                local flag = c.Flag
                local row = MakeRow(c.Description and 54 or 34)

                MakeLbl(row, (c.Icon and c.Icon.."  " or "") .. (c.Name or "Input"), c.Description)

                local boxWrap = U.New("Frame", {
                    Size=UDim2.new(0,154,0,28),
                    Position=UDim2.new(1,-154,0.5,-14),
                    BackgroundColor3=T.InputBG,
                    BorderSizePixel=0, Parent=row
                })
                U.Corner(boxWrap, 7)
                local stroke = U.Stroke(boxWrap, T.Border, 1)

                local tb = U.New("TextBox", {
                    Text=flag and ConfigSystem.Get(flag, c.Default or "") or (c.Default or ""),
                    PlaceholderText=c.Placeholder or "Type here...",
                    Font=Enum.Font.Gotham, TextSize=12,
                    TextColor3=T.Text, PlaceholderColor3=T.TextMuted,
                    TextXAlignment=Enum.TextXAlignment.Left,
                    BackgroundTransparency=1,
                    Size=UDim2.new(1,-16,1,0),
                    Position=UDim2.new(0,8,0,0),
                    ClearTextOnFocus=c.ClearOnFocus ~= false,
                    TextEditable=not disabled,
                    Parent=boxWrap
                })

                if c.Password then tb.TextEditable = true end

                if c.MaxLength then
                    tb:GetPropertyChangedSignal("Text"):Connect(function()
                        if #tb.Text > c.MaxLength then
                            tb.Text = tb.Text:sub(1, c.MaxLength)
                        end
                    end)
                end

                tb.Focused:Connect(function()
                    U.Tween(stroke, {Color=Window._theme.Accent, Thickness=1.5}, 0.15)
                end)
                tb.FocusLost:Connect(function(enter)
                    U.Tween(stroke, {Color=Window._theme.Border, Thickness=1}, 0.15)
                    if flag then ConfigSystem.Set(flag, tb.Text) end
                    if c.Callback then task.spawn(c.Callback, tb.Text, enter) end
                end)

                if c.Tooltip then TooltipSystem.Attach(row, c.Tooltip, T) end

                table.insert(Window._callbacks, function(NT)
                    U.Tween(boxWrap, {BackgroundColor3=NT.InputBG}, 0.3)
                    stroke.Color = NT.Border
                    tb.TextColor3 = NT.Text
                    tb.PlaceholderColor3 = NT.TextMuted
                    for _, lbl in pairs(row:GetDescendants()) do
                        if lbl:IsA("TextLabel") then
                            lbl.TextColor3 = lbl.TextSize>=12 and NT.Text or NT.TextMuted
                        end
                    end
                end)

                local obj = {_row=row, _name=c.Name}
                function obj:Set(v) tb.Text=v end
                function obj:Get() return tb.Text end
                table.insert(Tab._components, obj)
                table.insert(Section._components, obj)
                return obj
            end

            function Section:AddColorPicker(c)
                c = c or {}
                local T = Window._theme
                local flag = c.Flag
                local currentColor = flag and ConfigSystem.Get(flag, c.Default or Color3.new(1,0,0)) or (c.Default or Color3.new(1,0,0))
                local isOpen = false
                local row = MakeRow(34)

                MakeLbl(row, (c.Icon and c.Icon.."  " or "") .. (c.Name or "Color"))

                local previewBtn = U.New("TextButton", {
                    Text="",
                    Size=UDim2.new(0,60,0,26),
                    Position=UDim2.new(1,-60,0.5,-13),
                    BackgroundColor3=currentColor,
                    BorderSizePixel=0, Parent=row
                })
                U.Corner(previewBtn, 7)
                U.Stroke(previewBtn, T.Border, 1)
                U.New("TextLabel", {
                    Text=U.ColorToHex(currentColor),
                    Font=Enum.Font.GothamMedium, TextSize=9,
                    TextColor3=Color3.new(1,1,1),
                    BackgroundTransparency=1,
                    Size=UDim2.new(1,0,1,0),
                    Parent=previewBtn
                })

                local panel = U.New("Frame", {
                    Name="ColorPanel",
                    Size=UDim2.new(0,200,0,0),
                    Position=UDim2.new(1,-200,1,4),
                    BackgroundColor3=T.Surface,
                    BorderSizePixel=0,
                    ClipsDescendants=false,
                    ZIndex=30, Visible=false, Parent=row
                })
                U.Corner(panel, 10)
                U.Stroke(panel, T.Border, 1)
                U.Pad(panel, 12,12,12,12)
                U.List(panel, Enum.FillDirection.Vertical, 10)

                local function BuildSlider(parent, label, colKey, lo2, hi2)
                    local srow = U.New("Frame", {
                        Size=UDim2.new(1,0,0,40),
                        BackgroundTransparency=1, Parent=parent
                    })
                    U.New("TextLabel", {
                        Text=label, Font=Enum.Font.GothamBold, TextSize=9,
                        TextColor3=T.TextMuted,
                        BackgroundTransparency=1,
                        Size=UDim2.new(1,0,0,14), Parent=srow
                    })
                    local track2 = U.New("Frame", {
                        Size=UDim2.new(1,0,0,6),
                        Position=UDim2.new(0,0,0,20),
                        BackgroundColor3=T.SliderTrack,
                        BorderSizePixel=0, Parent=srow
                    })
                    U.Corner(track2, 3)
                    local fill2 = U.New("Frame", {
                        Size=UDim2.new(0,0,1,0),
                        BackgroundColor3=T.Accent,
                        BorderSizePixel=0, Parent=track2
                    })
                    U.Corner(fill2, 3)
                    local knob2 = U.New("Frame", {
                        Size=UDim2.new(0,12,0,12),
                        Position=UDim2.new(0,-6,0.5,-6),
                        BackgroundColor3=Color3.new(1,1,1),
                        BorderSizePixel=0, Parent=track2
                    })
                    U.Corner(knob2, 6)
                    U.Stroke(knob2, T.Accent, 1.5)
                    local valLbl2 = U.New("TextLabel", {
                        Text="0", Font=Enum.Font.GothamMedium, TextSize=9,
                        TextColor3=T.Accent, TextXAlignment=Enum.TextXAlignment.Right,
                        BackgroundTransparency=1,
                        Position=UDim2.new(1,-28,0,0),
                        Size=UDim2.new(0,28,0,14),
                        Parent=srow
                    })
                    return track2, fill2, knob2, valLbl2
                end

                local rTrack, rFill, rKnob, rLbl = BuildSlider(panel, "R", "R", 0, 255)
                local gTrack, gFill, gKnob, gLbl = BuildSlider(panel, "G", "G", 0, 255)
                local bTrack, bFill, bKnob, bLbl = BuildSlider(panel, "B", "B", 0, 255)

                local hexFrame = U.New("Frame", {
                    Size=UDim2.new(1,0,0,28),
                    BackgroundColor3=T.InputBG,
                    BorderSizePixel=0, Parent=panel
                })
                U.Corner(hexFrame, 6)
                U.Stroke(hexFrame, T.Border, 1)
                local hexBox = U.New("TextBox", {
                    Text=U.ColorToHex(currentColor),
                    Font=Enum.Font.GothamMedium, TextSize=11,
                    TextColor3=T.Text,
                    BackgroundTransparency=1,
                    Size=UDim2.new(1,-12,1,0),
                    Position=UDim2.new(0,6,0,0),
                    ClearTextOnFocus=false,
                    Parent=hexFrame
                })

                local function UpdateAll(color)
                    currentColor = color
                    local r,g,b = math.floor(color.R*255), math.floor(color.G*255), math.floor(color.B*255)

                    local function updSlider(track,fill,knob,lbl,v,max2)
                        local p = v/max2
                        fill.Size = UDim2.new(p,0,1,0)
                        knob.Position = UDim2.new(p,-6,0.5,-6)
                        lbl.Text = tostring(v)
                    end
                    updSlider(rTrack,rFill,rKnob,rLbl,r,255)
                    updSlider(gTrack,gFill,gKnob,gLbl,g,255)
                    updSlider(bTrack,bFill,bKnob,bLbl,b,255)
                    hexBox.Text = U.ColorToHex(color)
                    previewBtn.BackgroundColor3 = color
                    previewBtn:FindFirstChildWhichIsA("TextLabel").Text = U.ColorToHex(color)
                    if flag then ConfigSystem.Set(flag, color) end
                    if c.Callback then task.spawn(c.Callback, color) end
                end

                UpdateAll(currentColor)

                local function MakeSliderDrag(track, channel)
                    local sliding = false
                    local inputBtn = U.New("TextButton", {
                        Text="", Size=UDim2.new(1,0,0,20),
                        Position=UDim2.new(0,0,0,-7),
                        BackgroundTransparency=1, ZIndex=31, Parent=track
                    })
                    inputBtn.MouseButton1Down:Connect(function() sliding=true end)
                    UserInputService.InputEnded:Connect(function(i)
                        if i.UserInputType==Enum.UserInputType.MouseButton1 then sliding=false end
                    end)
                    RunService.RenderStepped:Connect(function()
                        if not sliding then return end
                        local ap = track.AbsolutePosition.X
                        local as = track.AbsoluteSize.X
                        local p = math.clamp((Mouse.X-ap)/as, 0, 1)
                        local v = math.floor(p*255)
                        local r,g,b = currentColor.R, currentColor.G, currentColor.B
                        if channel=="R" then r=v/255
                        elseif channel=="G" then g=v/255
                        else b=v/255 end
                        UpdateAll(Color3.new(r,g,b))
                    end)
                end
                MakeSliderDrag(rTrack, "R")
                MakeSliderDrag(gTrack, "G")
                MakeSliderDrag(bTrack, "B")

                hexBox.FocusLost:Connect(function()
                    local ok, c2 = pcall(U.HexToColor, hexBox.Text)
                    if ok then UpdateAll(c2) end
                end)

                previewBtn.MouseButton1Click:Connect(function()
                    isOpen = not isOpen
                    if isOpen then
                        panel.Visible = true
                        panel.Size = UDim2.new(0,200,0,0)
                        U.Tween(panel, {Size=UDim2.new(0,200,0,200)}, 0.3, Enum.EasingStyle.Quart)
                    else
                        U.Tween(panel, {Size=UDim2.new(0,200,0,0)}, 0.25)
                        task.delay(0.25, function() panel.Visible=false end)
                    end
                end)

                local obj = {_row=row, _name=c.Name}
                function obj:Set(color) UpdateAll(color) end
                function obj:Get() return currentColor end
                table.insert(Tab._components, obj)
                table.insert(Section._components, obj)
                return obj
            end

            function Section:AddKeybind(c)
                c = c or {}
                local T = Window._theme
                local flag = c.Flag
                local currentKey = flag and ConfigSystem.Get(flag, c.Default) or c.Default
                local listening = false
                local row = MakeRow(34)

                MakeLbl(row, (c.Icon and c.Icon.."  " or "") .. (c.Name or "Keybind"))

                local keyBtn = U.New("TextButton", {
                    Text=currentKey and currentKey.Name or "None",
                    Font=Enum.Font.GothamMedium, TextSize=11,
                    TextColor3=T.Text,
                    Size=UDim2.new(0,100,0,26),
                    Position=UDim2.new(1,-100,0.5,-13),
                    BackgroundColor3=T.SurfaceAlt,
                    BorderSizePixel=0, Parent=row
                })
                U.Corner(keyBtn, 7)
                U.Stroke(keyBtn, T.Border, 1)

                local conn
                keyBtn.MouseButton1Click:Connect(function()
                    if listening then return end
                    listening = true
                    keyBtn.Text = "Press key..."
                    keyBtn.TextColor3 = T.Accent
                    U.Tween(keyBtn, {BackgroundColor3=T.AccentDim}, 0.15)

                    conn = UserInputService.InputBegan:Connect(function(i, gp)
                        if gp then return end
                        if i.UserInputType == Enum.UserInputType.Keyboard then
                            currentKey = i.KeyCode
                            keyBtn.Text = i.KeyCode.Name
                            keyBtn.TextColor3 = Window._theme.Text
                            U.Tween(keyBtn, {BackgroundColor3=Window._theme.SurfaceAlt}, 0.15)
                            listening = false
                            conn:Disconnect()
                            if flag then ConfigSystem.Set(flag, i.KeyCode) end
                            if c.Callback then task.spawn(c.Callback, i.KeyCode) end
                        end
                    end)
                end)

                if c.Callback then
                    UserInputService.InputBegan:Connect(function(i, gp)
                        if gp or listening then return end
                        if currentKey and i.KeyCode == currentKey then
                            task.spawn(c.OnPress or function() end)
                        end
                    end)
                end

                if c.Tooltip then TooltipSystem.Attach(row, c.Tooltip, T) end

                table.insert(Window._callbacks, function(NT)
                    U.Tween(keyBtn, {BackgroundColor3=NT.SurfaceAlt}, 0.3)
                    keyBtn.TextColor3 = NT.Text
                    for _,s in pairs(keyBtn:GetDescendants()) do
                        if s:IsA("UIStroke") then s.Color=NT.Border end
                    end
                    for _, lbl in pairs(row:GetDescendants()) do
                        if lbl:IsA("TextLabel") then lbl.TextColor3=NT.Text end
                    end
                end)

                local obj = {_row=row, _name=c.Name}
                function obj:Set(key) currentKey=key; keyBtn.Text=key and key.Name or "None" end
                function obj:Get() return currentKey end
                table.insert(Tab._components, obj)
                table.insert(Section._components, obj)
                return obj
            end

            function Section:AddLabel(c)
                c = c or {}
                local T = Window._theme
                local row = MakeRow(c.Size or 20)

                local lbl = U.New("TextLabel", {
                    Text=c.Text or "",
                    Font=c.Bold and Enum.Font.GothamBold or Enum.Font.Gotham,
                    TextSize=c.TextSize or 12,
                    TextColor3=c.Color and c.Color or T.TextSub,
                    TextXAlignment=Enum.TextXAlignment.Left,
                    TextWrapped=true,
                    BackgroundTransparency=1,
                    Size=UDim2.new(1,0,1,0), Parent=row
                })

                table.insert(Window._callbacks, function(NT)
                    if not c.Color then lbl.TextColor3 = NT.TextSub end
                end)

                local obj = {_row=row, _name=c.Text}
                function obj:Set(t) lbl.Text=t end
                return obj
            end

            function Section:AddSeparator()
                local T = Window._theme
                local row = MakeRow(12)
                local sep = U.New("Frame", {
                    Size=UDim2.new(1,0,0,1),
                    Position=UDim2.new(0,0,0.5,0),
                    BackgroundColor3=T.Separator,
                    BorderSizePixel=0, Parent=row
                })
                table.insert(Window._callbacks, function(NT)
                    sep.BackgroundColor3 = NT.Separator
                end)
            end

            function Section:AddImage(c)
                c = c or {}
                local row = MakeRow(c.Height or 80)
                U.New("ImageLabel", {
                    Image=c.Image or "",
                    Size=UDim2.new(1,0,1,0),
                    BackgroundTransparency=1,
                    ScaleType=c.ScaleType or Enum.ScaleType.Fit,
                    Parent=row
                })
            end

            table.insert(Tab._sections, Section)
            return Section
        end

        return Tab
    end

    function Window:Notify(cfg2)
        return NotifSystem.Push(cfg2, self._theme)
    end

    function Window:Dialog(cfg2)
        return DialogSystem.Open(cfg2, self._theme)
    end

    function Window:SetAccent(color)
        self._accent = color
        self:_applyTheme(self._themeName, color)
    end

    function Window:SaveConfig()
        if self._configKey then
            ConfigSystem.Save(self._configKey, self._flags)
        end
    end

    table.insert(NovaUI._windows, Window)
    return Window
end

function NovaUI:Destroy()
    pcall(function() ScreenGui:Destroy() end)
end

return NovaUI
