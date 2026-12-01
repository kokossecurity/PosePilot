-- PosePilot | Roblox Studio plugin
local Selection = game:GetService("Selection")
local TweenService = game:GetService("TweenService")

local toolbar = plugin:CreateToolbar("PosePilot")
local toggle = toolbar:CreateButton("PosePilot", "Open the PosePilot animation workspace", "", "PosePilot")
toggle.ClickableWhenViewportHidden = true
local widget = plugin:CreateDockWidgetPluginGuiAsync("PosePilot.Workspace",
    DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right, false, false, 410, 640, 310, 340))
widget.Title = "PosePilot"

local function make(className, parent, props)
    local object = Instance.new(className)
    for name, value in pairs(props) do object[name] = value end
    object.Parent = parent
    return object
end

local function color(hex) return Color3.fromHex(hex) end
local ink, muted = color("F0EEF9"), color("B1ABBF")
local base, panel, line = color("141219"), color("201D28"), color("393442")
local accent, aqua = color("C0A2FF"), color("89DFC9")
local function at(x, y) return UDim2.fromOffset(x, y) end
local function wide(inset, height) return UDim2.new(1, -inset, 0, height) end
local function round(gui, radius)
    return make("UICorner", gui, {CornerRadius = UDim.new(0, radius)})
end
local function border(gui, tint)
    return make("UIStroke", gui, {Color = tint, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function animate(gui, duration, goal)
    local tween = TweenService:Create(gui, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), goal)
    tween:Play()
    return tween
end
local function frame(parent, name, position, size, tint)
    return make("Frame", parent, {Name = name, Position = position, Size = size,
        BorderSizePixel = 0, BackgroundColor3 = tint})
end
local function label(parent, name, value, position, size, font, pixels, tint)
    return make("TextLabel", parent, {Name = name, Text = value, Position = position, Size = size,
        BackgroundTransparency = 1, Font = font, TextSize = pixels, TextColor3 = tint,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
end
local bold, plain, mono = Enum.Font.GothamBold, Enum.Font.Gotham, Enum.Font.Code
local scroll = make("ScrollingFrame", widget, {Name = "Workspace", Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = base, BorderSizePixel = 0, ScrollBarThickness = 4,
    ScrollBarImageColor3 = line, CanvasSize = at(0, 568), ScrollingDirection = Enum.ScrollingDirection.Y})
local sheet = frame(scroll, "Sheet", at(0, 0), wide(0, 568), base)
local mark = frame(sheet, "Mark", at(18, 19), at(35, 35), accent)
round(mark, 9)
for i = 0, 2 do
    local blade = frame(mark, "Fin", at(8 + i * 6, 16 - i * 3), at(4, 12), base)
    blade.Rotation = 19
    round(blade, 2)
end
label(sheet, "Title", "PosePilot", at(64, 15), wide(84, 26), bold, 23, ink)
label(sheet, "Subtitle", "Animation workspace", at(65, 41), wide(86, 17), plain, 12, muted)

local stage = frame(sheet, "PreviewCard", at(16, 76), wide(32, 235), panel)
round(stage, 12)
border(stage, line)
make("UIGradient", stage, {Color = ColorSequence.new(color("514361"), color("252934")), Rotation = 32})
local viewport = make("ViewportFrame", stage, {Name = "RigSilhouette", BackgroundTransparency = 1,
    Position = at(0, 31), Size = wide(0, 166), Ambient = color("B9ACC9"), LightColor = color("FFF6FF"),
    LightDirection = Vector3.new(-1, -1, -0.5)})
local camera = make("Camera", viewport, {FieldOfView = 32})
viewport.CurrentCamera = camera
local model = make("Model", viewport, {Name = "Silhouette"})
label(stage, "PreviewLabel", "RIG PREVIEW", at(14, 9), wide(96, 17), mono, 12, ink)
local badge = label(stage, "RigType", "STUDY", UDim2.new(1, -76, 0, 9), at(61, 17), mono, 12, accent)
badge.TextXAlignment = Enum.TextXAlignment.Right
local rigName = label(stage, "RigName", "Pose study", at(14, 201), wide(119, 22), bold, 16, ink)
local orbit = make("TextButton", stage, {Name = "Orbit", Position = UDim2.new(1, -86, 0, 198),
    Size = at(72, 26), BackgroundColor3 = panel, BorderSizePixel = 0, Text = "Rotate", Font = plain,
    TextSize = 12, TextColor3 = ink, AutoButtonColor = false})
round(orbit, 7)
orbit.MouseEnter:Connect(function() animate(orbit, 0.15, {BackgroundColor3 = line}) end)
orbit.MouseLeave:Connect(function() animate(orbit, 0.15, {BackgroundColor3 = panel}) end)

local lamp = frame(sheet, "SelectionLamp", at(18, 332), at(7, 7), muted)
round(lamp, 4)
local status = label(sheet, "SelectionStatus", "", at(34, 323), wide(50, 25), plain, 13, muted)
label(sheet, "PromptTitle", "Motion prompt", at(17, 369), wide(34, 24), bold, 16, ink)
local field = frame(sheet, "PromptField", at(16, 402), wide(32, 89), panel)
round(field, 9)
local fieldBorder = border(field, line)
local prompt = make("TextBox", field, {Name = "Prompt", Position = at(12, 10), Size = UDim2.new(1, -24, 1, -20),
    BackgroundTransparency = 1, Text = "", PlaceholderText = "Describe a motion for the selected rig...",
    PlaceholderColor3 = muted, TextColor3 = ink, Font = plain, TextSize = 14, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    MultiLine = true, ClearTextOnFocus = false})
prompt.Focused:Connect(function() animate(fieldBorder, 0.18, {Color = accent}) end)
prompt.FocusLost:Connect(function() animate(fieldBorder, 0.18, {Color = line}) end)
local generate = label(sheet, "GenerateUnavailable", "Generate animation", at(16, 505), wide(32, 39), bold, 14, muted)
generate.BackgroundTransparency = 0
generate.BackgroundColor3 = line
generate.TextXAlignment = Enum.TextXAlignment.Center
round(generate, 8)
label(sheet, "Availability", "Generation unavailable in this design preview", at(17, 548), wide(34, 17), plain, 11, muted)

local focus, radius = Vector3.zero, 4
local angle = make("NumberValue", widget, {Value = 30})
local function aim()
    local yaw = math.rad(angle.Value)
    local aspect = viewport.AbsoluteSize.X / math.max(1, viewport.AbsoluteSize.Y)
    local distance = radius / (math.sin(math.rad(16)) * math.min(1, math.max(0.1, aspect)))
    local eye = Vector3.new(math.sin(yaw), 0.22, -math.cos(yaw)).Unit
    camera.CFrame = CFrame.lookAt(focus + eye * distance, focus)
end
angle.Changed:Connect(aim)
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(aim)
local targetAngle = 30
orbit.Activated:Connect(function()
    targetAngle = targetAngle + 45
    animate(angle, 0.38, {Value = targetAngle})
end)

-- Geometry-only proxies keep the preview independent of scripts and live characters.
local function block(size, pose, tint)
    local part = make("Part", model, {Size = size, CFrame = pose, Color = tint, Anchored = true,
        Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false})
    return part
end
local function study()
    local p, v = CFrame.new, Vector3.new
    block(v(1.35, 1.65, 0.8), p(0, 1, 0), accent)
    block(v(0.94, 0.94, 0.94), p(0, 2.34, 0), ink)
    for _, sign in ipairs({-1, 1}) do
        block(v(0.58, 1.57, 0.65), p(sign * 1.05, 1, 0) * CFrame.Angles(sign * 0.26, 0, sign * 0.14), accent)
        block(v(0.61, 1.67, 0.7), p(sign * 0.38, -0.65, sign * 0.14) * CFrame.Angles(sign * 0.15, 0, 0), aqua)
    end
end
local rigTypeConnection
local function stopWatchingRig()
    if rigTypeConnection then
        rigTypeConnection:Disconnect()
        rigTypeConnection = nil
    end
end

local function refresh()
    stopWatchingRig()
    local items = Selection:Get()
    local rig = #items == 1 and items[1]
    local human = rig and rig:IsA("Model") and rig:FindFirstChildOfClass("Humanoid")
    model:ClearAllChildren()
    if human then
        local origin = rig:GetPivot()
        for _, limb in ipairs(rig:GetChildren()) do
            if limb:IsA("BasePart") and limb.Name ~= "HumanoidRootPart" and limb.Transparency < 1 then
                block(limb.Size, origin:ToObjectSpace(limb.CFrame), limb.Name == "Head" and ink or accent)
            end
        end
    end
    if #model:GetChildren() == 0 then study() end
    local bounds, size = model:GetBoundingBox()
    focus, radius = bounds.Position, math.max(0.5, size.Magnitude * 0.51)
    aim()
    rigName.Text = human and rig.Name or "Pose study"
    if human then
        local function showType()
            local rigType = human.RigType.Name
            badge.Text = rigType
            status.Text = "Detected " .. rigType .. " rig"
        end
        showType()
        rigTypeConnection = human:GetPropertyChangedSignal("RigType"):Connect(showType)
    else
        badge.Text = "STUDY"
        status.Text = #items > 1 and "Select a single rig to animate" or "Select an R6 or R15 rig to animate"
    end
    animate(lamp, 0.2, {BackgroundColor3 = human and aqua or muted})
    prompt.TextEditable = human ~= nil and human ~= false
    if not human then prompt:ReleaseFocus() end
    viewport.ImageTransparency = 0.65
    animate(viewport, 0.35, {ImageTransparency = 0})
end

local selectionConnection = Selection.SelectionChanged:Connect(function()
    if widget.Enabled then refresh() end
end)
local function sync()
    toggle:SetActive(widget.Enabled)
    if widget.Enabled then refresh() else stopWatchingRig() end
end
toggle.Click:Connect(function() widget.Enabled = not widget.Enabled end)
widget:GetPropertyChangedSignal("Enabled"):Connect(sync)
plugin.Unloading:Connect(function()
    selectionConnection:Disconnect()
    stopWatchingRig()
end)
sync()
