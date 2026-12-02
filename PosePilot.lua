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
local viewport = make("ViewportFrame", stage, {Name = "RigViewport", BackgroundTransparency = 1,
    Position = at(0, 31), Size = wide(0, 166), Ambient = color("CCCCCC"), LightColor = color("FFFFFF"),
    LightDirection = Vector3.new(-1, -1, 0.5)})
local camera = make("Camera", viewport, {FieldOfView = 32})
viewport.CurrentCamera = camera
local worldModel = make("WorldModel", viewport, {Name = "PreviewWorld"})
local model = make("Model", worldModel, {Name = "PreviewScene"})
label(stage, "PreviewLabel", "RIG PREVIEW", at(14, 9), wide(96, 17), mono, 12, ink)
local badge = label(stage, "RigType", "STUDY", UDim2.new(1, -76, 0, 9), at(61, 17), mono, 12, accent)
badge.TextXAlignment = Enum.TextXAlignment.Right
local rigName = label(stage, "RigName", "Pose study", at(14, 201), wide(177, 22), bold, 16, ink)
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
    BackgroundTransparency = 1, Text = "", PlaceholderText = "Try: slowly wave your left arm twice",
    PlaceholderColor3 = muted, TextColor3 = ink, Font = plain, TextSize = 14, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    MultiLine = true, TextEditable = true, ClearTextOnFocus = false})
prompt.Focused:Connect(function() animate(fieldBorder, 0.18, {Color = accent}) end)
prompt.FocusLost:Connect(function() animate(fieldBorder, 0.18, {Color = line}) end)
local http = game:GetService("HttpService")
local history = game:GetService("ChangeHistoryService")
local runService = game:GetService("RunService")
local busy, activeRig, revision = false, nil, 0
local proxies, followers = {}, {}
local playback
local stopPreview = make("TextButton", stage, {Name = "StopPreview", Text = "Stop", Visible = false,
    Position = UDim2.new(1, -148, 0, 198), Size = at(55, 26), BackgroundColor3 = panel,
    BorderSizePixel = 0, Font = plain, TextSize = 12, TextColor3 = ink})
round(stopPreview, 7)

local loopMode = "Auto"
local loopButton = make("TextButton", sheet, {Name = "LoopMode", Text = "Loop: Auto",
    Position = UDim2.new(1, -116, 0, 369), Size = at(100, 25), BackgroundColor3 = panel,
    BorderSizePixel = 0, Font = plain, TextSize = 12, TextColor3 = ink})
round(loopButton, 7)
local nextLoopMode = {Auto = "On", On = "Off", Off = "Auto"}
loopButton.Activated:Connect(function()
    loopMode = nextLoopMode[loopMode]
    loopButton.Text = "Loop: " .. loopMode
end)

local function wantsLoop(description, mode)
    if mode ~= "Auto" then return mode == "On" end
    local text = description:lower():gsub("’", ""):gsub("'", "")
    local words, requested = {}, false
    for word in text:gmatch("%a+") do words[#words + 1] = word end
    for i, word in ipairs(words) do
        if word == "loop" or word == "loops" or word == "looping" or word == "looped" or word == "cycle" then
            local prefix = " " .. table.concat(words, " ", math.max(1, i - 4), i - 1) .. " "
            for _, negative in ipairs({" no ", " non ", " not ", " never ", " without ", " dont ", " avoid "}) do
                if prefix:find(negative, 1, true) then return false end
            end
            requested = true
        end
    end
    return requested
end

local generate = make("TextButton", sheet, {Name = "Generate", Position = at(16, 505), Size = wide(32, 39),
    BackgroundColor3 = line, BorderSizePixel = 0, Text = "Generate animation", Font = bold,
    TextSize = 14, TextColor3 = ink, AutoButtonColor = false})
round(generate, 8)
local feedback = label(sheet, "Feedback", "", at(17, 548), wide(34, 40), plain, 12, muted)
feedback.TextWrapped = true
feedback.TextTruncate = Enum.TextTruncate.None
local releaseOrigin = "" -- Set by package_plugin.py for distribution.
local endpointLabel = label(sheet, "EndpointLabel", "Generator: ollama or Worker URL", at(17, 601), wide(34, 20), plain, 13, muted)
local endpoint = make("TextBox", sheet, {Position = at(16, 626), Size = wide(32, 33),
    BackgroundColor3 = panel, BorderSizePixel = 0, TextColor3 = ink, Font = mono, TextSize = 12,
    Text = releaseOrigin ~= "" and releaseOrigin or plugin:GetSetting("WorkerUrl") or "", PlaceholderText = "Blank: presets  |  ollama: local AI",
    ClearTextOnFocus = false})
round(endpoint, 6)
local selfHosted = releaseOrigin == ""
endpoint.Visible = selfHosted
endpointLabel.Visible = selfHosted
local contentHeight = selfHosted and 675 or 598
scroll.CanvasSize = at(0, contentHeight)
sheet.Size = wide(0, contentHeight)
local function updateButton()
    local ready = activeRig and prompt.Text:find("%S") and not busy
    generate.Active = ready and true or false
    generate.BackgroundColor3 = ready and accent or line
    generate.TextColor3 = ready and base or muted
    local provider = endpoint.Text:match("^%s*(.-)%s*$")
    if busy then
        generate.Text = "Generating..."
    elseif provider == "" then
        generate.Text = "Generate preset"
    elseif provider:lower() == "ollama" then
        generate.Text = "Generate with Ollama"
    else
        generate.Text = "Generate with hosted AI"
    end
end
endpoint.FocusLost:Connect(function() plugin:SetSetting("WorkerUrl", endpoint.Text) end)
endpoint:GetPropertyChangedSignal("Text"):Connect(updateButton)
prompt:GetPropertyChangedSignal("Text"):Connect(updateButton)

local function stopPlayback()
    if playback then playback:Disconnect() playback = nil end
    stopPreview.Visible = false
end
stopPreview.Activated:Connect(stopPlayback)

-- Visit parent joints first so both Studio poses and the viewport use the real rig hierarchy.
local function skeleton(rig)
    local root = rig:FindFirstChild("HumanoidRootPart")
    assert(root and root:IsA("BasePart"), "Missing HumanoidRootPart.")
    local children, joints, seen = {}, {}, {[root.Name] = true}
    for _, item in ipairs(rig:GetDescendants()) do
        local joint
        if item:IsA("Motor6D") then
            joint = item
        elseif item:IsA("AnimationConstraint") then
            local a, b = item.Attachment0, item.Attachment1
            if a and b and a.Parent and b.Parent and a.Parent:IsA("BasePart") and b.Parent:IsA("BasePart") then
                joint = {Part0 = a.Parent, Part1 = b.Parent, C0 = a.CFrame, C1 = b.CFrame}
            end
        end
        if joint and joint.Part0 and joint.Part1 and joint.Part0.Parent == rig and joint.Part1.Parent == rig then
            local parent = joint.Part0
            children[parent] = children[parent] or {}
            table.insert(children[parent], joint)
        end
    end
    local function visit(parent)
        for _, motor in ipairs(children[parent] or {}) do
            assert(not seen[motor.Part1.Name], "Rig contains duplicate joint targets.")
            seen[motor.Part1.Name] = true
            table.insert(joints, motor)
            visit(motor.Part1)
        end
    end
    visit(root)
    assert(#joints > 0, "No motor or animation constraint connects HumanoidRootPart to this rig. Try a Studio Rig Generator character.")
    return root, joints, seen
end

local function samePose(first, second, names)
    for name in pairs(names) do
        local a = first[name] or CFrame.identity
        local b = second[name] or CFrame.identity
        if not a:FuzzyEq(b, 0.00001) then return false end
    end
    return true
end

local FPS = 30
local timelineInstructions = "Create sparse joint tracks at 30 FPS. Return JSON {frames:[{frame:0,pose:{}},...]}. " ..
    "Supply 2-64 sorted distinct integer frame numbers from 0 to 300 starting at 0. Honor requested frames exactly. " ..
    "Pose maps part names to limb-local XYZ rotation degrees from rest. Each joint interpolates between its own keys and holds its last pose. " ..
    "For hand position use the shoulder and elbow as well as wrist rotation. On R6 use the whole arm."

local function requestedFrames(text)
    local result = {}
    local function record(index) result[tonumber(index)] = true end
    text = text:lower()
    for n in text:gmatch("%f[%a]frame%s*#?%s*(%d+)") do record(n) end
    for _, suffix in ipairs({"st", "nd", "rd", "th"}) do
        for n in text:gmatch("(%d+)" .. suffix .. "%s+frame%f[%A]") do record(n) end
    end
    for n in text:gmatch("at%s+(%d+)%s+frames?%f[%A]") do record(n) end
    return result
end

local function timedFrames(keys, description)
    assert(type(keys) == "table" and #keys >= 2 and #keys <= 64, "Invalid reviewed key count.")
    local required = requestedFrames(description)
    local frames, last = {}, -1
    for i, key in ipairs(keys) do
        local n = key.frame
        assert(type(n) == "number" and n % 1 == 0 and n > last and n <= 300 and (i > 1 or n == 0),
            "Use increasing whole frames from 0 to 300 at 30 FPS.")
        required[n] = nil
        frames[i] = {t = n / FPS, pose = key.pose}
        last = n
    end
    local missing = next(required)
    assert(not missing, "Timeline omitted requested frame " .. tostring(missing))
    return frames
end

local function fillTracks(frames, names)
    -- Only authored keys drive a joint. Other joints' key times sample that same curve.
    for name in pairs(names) do
        local from = 1
        local pose = frames[1].pose[name] or CFrame.identity
        for i = 2, #frames do
            local dest = frames[i].pose[name]
            if dest then
                for j = from + 1, i - 1 do
                    local alpha = (frames[j].t - frames[from].t) / (frames[i].t - frames[from].t)
                    frames[j].pose[name] = pose:Lerp(dest, alpha)
                end
                from, pose = i, dest
            end
        end
        if frames[from].pose[name] then
            for j = from + 1, #frames do frames[j].pose[name] = pose end
        end
    end
end

local function rotations(frames, seen, rootName, limit, sparse)
    assert(type(frames) == "table" and #frames >= 2 and #frames <= limit, "Invalid frame count.")
    local last = -1
    local moved = false
    for _, frameData in ipairs(frames) do
        local t = frameData.t
        assert(type(t) == "number" and t > last and t <= 10 and (last >= 0 or t == 0), "Invalid timing.")
        last = t
        assert(type(frameData.pose) == "table", "Missing pose.")
        for name, a in pairs(frameData.pose) do
            assert(seen[name] and name ~= rootName and type(a) == "table" and #a == 3, "Pose does not match rig.")
            for i = 1, 3 do
                assert(type(a[i]) == "number" and math.abs(a[i]) <= 180, "Invalid joint angle.")
            end
            frameData.pose[name] = CFrame.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3]))
        end
    end
    if sparse then fillTracks(frames, seen) end
    for i = 2, #frames do
        if not samePose(frames[1].pose, frames[i].pose, seen) then moved = true break end
    end
    assert(moved, "All keyframes have the same pose. Try a prompt with a distinct movement.")
end

local function closeLoop(frames, names, exactTiming)
    local first, last = frames[1], frames[#frames]
    if samePose(first.pose, last.pose, names) then return end
    local gap = math.min(last.t / (#frames - 1), 0.25)
    local duration = last.t + gap
    if duration > 10 and not exactTiming then
        for _, frame in ipairs(frames) do frame.t = frame.t * (10 / duration) end
        duration = 10
    end
    table.insert(frames, {t = duration, pose = first.pose})
end

local function saveClip(rig, root, joints, frames, name, looped)
    local sequence = Instance.new("KeyframeSequence")
    sequence.Name = name
    sequence.Loop = looped
    for _, data in ipairs(frames) do
        local frame = make("Keyframe", sequence, {Time = data.t})
        frame.Name = "Frame " .. math.floor(data.t * FPS + 0.5)
        local poses = {[root] = make("Pose", frame, {Name = root.Name})}
        for _, joint in ipairs(joints) do
            local part = joint.Part1
            poses[part] = make("Pose", poses[joint.Part0], {Name = part.Name,
                CFrame = data.pose[part.Name] or CFrame.identity, EasingStyle = Enum.PoseEasingStyle.Linear})
        end
    end
    local folder = rig:FindFirstChild("AnimSaves")
    assert(not folder or folder:IsA("Folder") or folder:IsA("ObjectValue"), "AnimSaves name is already in use.")
    local rec = history:TryBeginRecording("PosePilotGenerate")
    assert(rec, "Finish the current Studio edit and try again.")
    if not folder then folder = make("Folder", rig, {Name = "AnimSaves"}) end
    sequence.Parent = folder
    history:FinishRecording(rec, Enum.FinishRecordingOperation.Commit)
end

local function playClip(rig, root, joints, frames, looped)
    stopPlayback()
    local rootCF = rig:GetPivot():ToObjectSpace(root.CFrame)
    local start = os.clock()
    local duration = frames[#frames].t
    stopPreview.Visible = true
    playback = runService.Heartbeat:Connect(function()
        local elapsed = os.clock() - start
        local t = looped and (elapsed % duration) or math.min(elapsed, duration)
        local i = 1
        while i < #frames - 1 and t > frames[i+1].t do i = i + 1 end
        local a, b = frames[i], frames[i+1]
        local alpha = (t - a.t) / (b.t - a.t)
        local world = {[root] = rootCF}
        for _, joint in ipairs(joints) do
            local part = joint.Part1
            if not part or not world[joint.Part0] then stopPlayback() return end
            local first = a.pose[part.Name] or CFrame.identity
            local second = b.pose[part.Name] or CFrame.identity
            world[part] = world[joint.Part0] * joint.C0 * first:Lerp(second, alpha) * joint.C1:Inverse()
            if proxies[part] then proxies[part].CFrame = world[part] end
        end
        for _, follower in ipairs(followers) do
            local ownerPose = world[follower.owner]
            if ownerPose then follower.part.CFrame = ownerPose * follower.offset end
        end
        if not looped and elapsed >= duration then stopPlayback() end
    end)
end

-- Train a tiny bag-of-words intent model from labeled phrases at startup.
-- Ignore terms shared by all intents and require meaningful evidence for a match.
local examples = {
    wave = {"wave waves waving hello", "greet a friend with a hand gesture", "wave goodbye in greeting"},
    punch = {"punch punches punching jab jabs uppercut", "throw a boxing strike", "strike forward with a fist"},
    nod = {"nod nods nodding yes", "dip your chin in agreement", "agree with a head bob"},
    bow = {"bow bows bowing curtsy", "bend at the waist", "lean forward respectfully"},
    walk = {"walk walks walking stride", "march marching on the spot", "take relaxed footsteps"},
    run = {"run runs running sprint sprinting", "jog jogging at speed", "dash at a racing pace"},
    kick = {"kick kicks kicking", "strike with a foot", "extend a leg forward"},
}
local stopWords = {a=true, an=true, the=true, at=true, with=true, your=true, on=true, of=true, forward=true}
stopWords["in"] = true
local profiles, frequency, classes = {}, {}, 0
for motion, phrases in pairs(examples) do
    local counts = {}
    for _, phrase in ipairs(phrases) do
        for word in phrase:gmatch("%a+") do
            if not stopWords[word] then counts[word] = (counts[word] or 0) + 1 end
        end
    end
    profiles[motion] = counts
    classes = classes + 1
    for word in pairs(counts) do frequency[word] = (frequency[word] or 0) + 1 end
end

-- One half-stride in limb-local degrees. Mirror it for the other foot.
local runPhases = {
    -- forward thigh, forward shin, trailing thigh, trailing shin, forward ankle, trailing ankle
    {42, -12, -30, -58, -10, 22}, -- contact
    {24, -45, -35, -86, 10, 28},  -- compression
    {-4, -26, 19, -94, 8, 16},    -- passing
    {-28, -8, 47, -38, 22, -6},   -- flight
}

local function runFrames(modern, tempo, cycles)
    local frames = {}
    local function phase(data, side, t)
        local other = side == "Left" and "Right" or "Left"
        local sign = side == "Left" and -1 or 1
        local pose = {}
        if modern then
            pose[side .. "UpperLeg"] = {data[1], 0, 0}
            pose[side .. "LowerLeg"] = {data[2], 0, 0}
            pose[side .. "Foot"] = {data[5], 0, 0}
            pose[other .. "UpperLeg"] = {data[3], 0, 0}
            pose[other .. "LowerLeg"] = {data[4], 0, 0}
            pose[other .. "Foot"] = {data[6], 0, 0}
            pose[side .. "UpperArm"] = {-data[1] * 0.75, 0, 0}
            pose[other .. "UpperArm"] = {-data[3] * 0.75, 0, 0}
            pose[side .. "LowerArm"] = {58 - data[1] * 0.2, 0, 0}
            pose[other .. "LowerArm"] = {58 - data[3] * 0.2, 0, 0}
            pose.LowerTorso = {-5, sign * data[1] * 0.1, 0}
            pose.UpperTorso = {-8, -sign * data[1] * 0.2, 0}
        else
            pose[side .. " Leg"] = {data[1], 0, 0}
            pose[other .. " Leg"] = {data[3], 0, 0}
            pose[side .. " Arm"] = {-data[1] * 0.8, 0, 0}
            pose[other .. " Arm"] = {-data[3] * 0.8, 0, 0}
            pose.Torso = {-9, -sign * data[1] * 0.1, 0}
        end
        pose.Head = {5, 0, 0}
        table.insert(frames, {t = t, pose = pose})
    end
    for _ = 1, cycles do
        for _, side in ipairs({"Left", "Right"}) do
            for _, data in ipairs(runPhases) do phase(data, side, #frames * 0.085 * tempo) end
        end
    end
    phase(runPhases[1], "Left", #frames * 0.085 * tempo)
    return frames
end

local function localFrames(description, rigType)
    local words = {}
    for word in description:lower():gmatch("%a+") do words[word] = true end
    local motion, best, second = nil, 0, 0
    for name, profile in pairs(profiles) do
        local score = 0
        for word in pairs(words) do
            if profile[word] then
                score = score + math.log(classes / frequency[word]) * (1 + math.log(profile[word]))
            end
        end
        if score > best then
            motion, best, second = name, score, best
        else
            second = math.max(second, score)
        end
    end
    assert(best >= math.log(classes), "Try wave, punch, nod, bow, walk, run, or kick in offline mode.")
    assert(best > second * 1.15, "Describe one motion at a time in offline mode.")
    local side = words.left and "Left" or "Right"
    local mirror = side == "Left" and -1 or 1
    local modern = rigType == "R15"
    local function limb(which, arm)
        if modern then return which .. (arm and "UpperArm" or "UpperLeg") end
        return which .. (arm and " Arm" or " Leg")
    end
    local arm, leg = limb(side, true), limb(side, false)
    local spine = modern and "UpperTorso" or "Torso"
    local tempo = (words.quick or words.quickly or words.fast) and 0.65
        or ((words.slow or words.slowly) and 1.65 or 1)
    local count = words.twice and 2 or (words.thrice and 3 or 1)
    if motion == "run" then return runFrames(modern, tempo, count) end
    local frames = {{t = 0, pose = {}}}
    local elapsed = 0
    local function key(delta, pose)
        elapsed = elapsed + delta * tempo
        table.insert(frames, {t = elapsed, pose = pose})
    end
    for _ = 1, count do
        if motion == "wave" then
            for _, tilt in ipairs({115, 150, 115}) do
                local pose = {[arm] = {12, 0, mirror * tilt}}
                if modern then pose[side .. "LowerArm"] = {18, 0, 0} end
                key(0.23, pose)
            end
        elseif motion == "punch" then
            key(0.26, {[arm] = {-18, 0, mirror * 12}, [spine] = {0, mirror * 18, 0}})
            key(0.11, {[arm] = {88, 0, 0}, [spine] = {0, -mirror * 15, 0}})
        elseif motion == "kick" then
            key(0.22, {[leg] = {28, 0, 0}, [spine] = {-7, 0, 0}})
            key(0.14, {[leg] = {77, 0, 0}, [spine] = {12, 0, 0}})
        elseif motion == "bow" or motion == "nod" then
            local pose = motion == "bow" and {[spine] = {-38, 0, 0}, Head = {-8, 0, 0}} or {Head = {-24, 0, 0}}
            key(0.26, pose)
            key(0.1, table.clone(pose))
        else
            local swing = 26
            for _, direction in ipairs({1, -1}) do
                local a = direction * swing
                key(0.29, {
                    [limb("Left", true)] = {a, 0, 0}, [limb("Right", true)] = {-a, 0, 0},
                    [limb("Left", false)] = {-a, 0, 0}, [limb("Right", false)] = {a, 0, 0},
                })
            end
        end
        key(0.24, {})
    end
    return frames
end

local function ollamaChat(systemMessage, request, tokenBudget)
    local response = http:RequestAsync({
        Url = "http://127.0.0.1:11434/api/chat", Method = "POST",
        Headers = {["Content-Type"] = "application/json"},
        Body = http:JSONEncode({model = "qwen2.5-coder:7b", stream = false, format = "json",
            options = {num_predict = tokenBudget, temperature = 0.35},
            messages = {{role = "system", content = systemMessage}, {role = "user", content = request}}}),
    })
    local data = http:JSONDecode(response.Body)
    assert(response.Success, data.error or "Ollama request failed.")
    assert(data.message and type(data.message.content) == "string", "Ollama returned no animation data.")
    return http:JSONDecode(data.message.content)
end

local function plannedLocalClip(rig, rigType, description, originalRevision, looped)
    local _, joints = skeleton(rig)
    local names = {}
    for _, joint in ipairs(joints) do table.insert(names, joint.Part1.Name) end
    local brief = rigType .. " rig. Available parts: " .. table.concat(names, ", ") .. ". Motion: " .. description
    brief = brief .. (looped and " Make a seamless loop." or " Output a one-shot clip.")
    feedback.Text = "Ollama: planning timing and poses (1/3)..."
    local plan = ollamaChat("Storyboard a short Roblox animation. Return JSON with a beats array of 3-10 concise strings. " ..
        "Each beat specifies time, weight shift, leading joints and follow-through. For a run, use alternating " ..
        "contact, compression, passing and flight. Match requested tempo, style and repetition.", brief, 900)
    assert(type(plan.beats) == "table" and #plan.beats >= 3 and #plan.beats <= 10, "Ollama returned an incomplete motion plan.")
    for _, beat in ipairs(plan.beats) do
        assert(type(beat) == "string" and #beat > 0 and #beat <= 650, "Invalid storyboard beat.")
    end
    assert(revision == originalRevision and widget.Enabled, "Selection changed. Result discarded.")
    feedback.Text = "Ollama: drafting joint tracks (2/3)..."
    local draft = ollamaChat(timelineInstructions, brief .. "\nStoryboard: " .. http:JSONEncode(plan.beats), 4000)
    assert(type(draft.frames) == "table" and #draft.frames <= 64, "Ollama returned an invalid draft.")
    assert(revision == originalRevision and widget.Enabled, "Selection changed. Result discarded.")
    feedback.Text = "Ollama: checking timing and joint poses (3/3)..."
    local review = ollamaChat(timelineInstructions .. " Review the draft against the original brief. Check requested " ..
        "joint positions, exact frame numbers, simultaneous motion and continuity. Correct errors and recheck. " ..
        "Return {approved:true,frames:[...complete reviewed timeline...]} if it meets the request, or {approved:false}.",
        brief .. "\nDraft: " .. http:JSONEncode(draft.frames), 4000)
    assert(review.approved == true, "AI review did not approve this animation.")
    return timedFrames(review.frames, description)
end

local function selectedRig(items)
    if #items ~= 1 then return nil end
    local item = items[1]
    local firstModel
    while item and item ~= workspace and item ~= game do
        if item:IsA("Model") then
            firstModel = firstModel or item
            if item:FindFirstChildOfClass("Humanoid") then return item end
        end
        item = item.Parent
    end
    return firstModel
end

local refresh
generate.Activated:Connect(function()
    if busy or not activeRig or not prompt.Text:find("%S") then return end
    local url = endpoint.Text:match("^%s*(https://[%w%.%-]+)/*%s*$")
    local useOllama = endpoint.Text:lower():match("^%s*ollama%s*$") ~= nil
    if endpoint.Text:find("%S") and not url and not useOllama then
        feedback.Text = "Enter ollama, an HTTPS Worker URL, or leave blank for presets."
        return
    end
    local description = prompt.Text:match("^%s*(.-)%s*$")
    if #description > 800 then feedback.Text = "Shorten the prompt to 800 bytes." return end
    local looped = wantsLoop(description, loopMode)
    local rig, originalRevision = activeRig, revision
    local items = Selection:Get()
    local human = rig:FindFirstChildOfClass("Humanoid")
    if not widget.Enabled or selectedRig(items) ~= rig or not human or not rig.Parent then
        refresh()
        return
    end
    local rigType = human.RigType.Name
    busy = true
    updateButton()
    feedback.Text = "Building keyframes..."
    local ok, err = pcall(function()
        local frames
        if useOllama then
            frames = plannedLocalClip(rig, rigType, description, originalRevision, looped)
        elseif url then
            feedback.Text = "Hosted AI: designing the motion..."
            local response = http:RequestAsync({Url = url .. "/generate", Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = http:JSONEncode({rig = rigType, prompt = description, looped = looped, timeline = true})})
            local data = http:JSONDecode(response.Body)
            assert(response.Success, data.error or "AI request failed.")
            assert(data.reviewed == true, "Update the PosePilot Worker to enable reviewed timelines.")
            frames = timedFrames(data.frames, description)
        else
            assert(not next(requestedFrames(description)), "For frame-specific prompts, choose Ollama or a hosted AI Worker.")
            frames = localFrames(description, rigType)
        end
        assert(revision == originalRevision and widget.Enabled and rig.Parent
            and selectedRig(Selection:Get()) == rig and rig:FindFirstChildOfClass("Humanoid") == human
            and human.RigType.Name == rigType, "Selection changed. Result discarded.")
        local root, joints, seen = skeleton(rig)
        local sparse = useOllama or url ~= nil
        rotations(frames, seen, root.Name, sparse and 64 or 25, sparse)
        do
            for _, frame in ipairs(frames) do
                for _, joint in ipairs(joints) do
                    local name = joint.Part1.Name
                    if frame.pose[name] then
                        local basis = joint.C1.Rotation
                        frame.pose[name] = basis:Inverse() * frame.pose[name] * basis
                    end
                end
            end
        end
        if looped then closeLoop(frames, seen, sparse) end
        local lastByte = utf8.offset(description, 41)
        local name = description:sub(1, lastByte and lastByte - 1 or -1):gsub("%s+", " ")
        saveClip(rig, root, joints, frames, name, looped)
        feedback.Text = "Saved to " .. rig.Name .. " / AnimSaves."
        playClip(rig, root, joints, frames, looped)
    end)
    busy = false
    if not ok then feedback.Text = tostring(err):gsub("^.-:%d+: ", "") end
    updateButton()
end)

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

-- The sample is only displayed when the selection has no character.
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
-- Build the display character offscreen. Copy visual instances individually so scripts,
-- saved animation data and references into Workspace never become preview joints.
local function isAppearance(item)
    return item:IsA("BasePart") or item:IsA("DataModelMesh") or item:IsA("Decal")
        or item:IsA("SurfaceAppearance") or item:IsA("Clothing") or item:IsA("ShirtGraphic")
        or item:IsA("BodyColors") or item:IsA("CharacterMesh") or item:IsA("Accoutrement")
        or item:IsA("Attachment") or item:IsA("BaseWrap") or item:IsA("FaceControls")
end

local function buildAvatar(rig)
    -- Clone the assembled character in one operation so Studio remaps internal
    -- references, including skinned meshes, wrap cages and accessory welds.
    local archivable = rig.Archivable
    if not archivable then rig.Archivable = true end
    local ok, avatar = pcall(function() return rig:Clone() end)
    if not archivable then rig.Archivable = false end
    assert(ok and avatar, "Could not copy the selected character.")

    local bodyByCopy, neighbors = {}, {}
    local okBuild, reason = pcall(function()
        for _, item in ipairs(avatar:GetDescendants()) do
            if item:IsA("LuaSourceContainer") or item:IsA("Tool") or item.Name == "AnimSaves" then
                item:Destroy()
            elseif item:IsA("BasePart") then
                item.Anchored = true
                item.CanCollide = false
                item.LocalTransparencyModifier = 0
            end
        end
        local hum = avatar:FindFirstChildOfClass("Humanoid")
        if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
        for _, part in ipairs(avatar:GetChildren()) do
            if part:IsA("BasePart") then
                local source = rig:FindFirstChild(part.Name)
                if source and source:IsA("BasePart") then
                    proxies[source] = part
                    bodyByCopy[part] = source
                end
            end
        end
        assert(next(bodyByCopy), "Preview copy contains no body parts.")
        for _, link in ipairs(avatar:GetDescendants()) do
            local a, b
            if link:IsA("JointInstance") or link:IsA("WeldConstraint") then
                a, b = link.Part0, link.Part1
            elseif link:IsA("Constraint") then
                local first, second = link.Attachment0, link.Attachment1
                a, b = first and first.Parent, second and second.Parent
            end
            if (a and not a:IsDescendantOf(avatar)) or (b and not b:IsDescendantOf(avatar)) then
                link:Destroy()
            elseif a and b and a:IsA("BasePart") and b:IsA("BasePart") then
                neighbors[a] = neighbors[a] or {}
                neighbors[b] = neighbors[b] or {}
                table.insert(neighbors[a], b)
                table.insert(neighbors[b], a)
            end
        end
        local visited = {}
        local function bind(owner, part)
            for _, other in ipairs(neighbors[part] or {}) do
                if not visited[other] and not bodyByCopy[other] then
                    visited[other] = true
                    table.insert(followers, {owner = bodyByCopy[owner], part = other,
                        offset = owner.CFrame:ToObjectSpace(other.CFrame)})
                    bind(owner, other)
                end
            end
        end
        for part in pairs(bodyByCopy) do bind(part, part) end
        -- Use exactly the coordinate system used by playClip, even when the
        -- character has a custom pivot or Studio has placed it far from origin.
        avatar:PivotTo(rig:GetPivot():Inverse() * avatar:GetPivot())
        avatar.Parent = model
    end)
    if not okBuild then avatar:Destroy() error(reason, 0) end
end

local simplifiedNotice = "Showing a simplified preview. See Output for details."
local function drawRig(rig)
    local ok, reason = pcall(buildAvatar, rig)
    if ok then
        if feedback.Text == simplifiedNotice then feedback.Text = "" end
        return
    end
    warn("PosePilot detailed preview: " .. tostring(reason))
    proxies, followers = {}, {}
    local origin = rig:GetPivot()
    for _, part in ipairs(rig:GetChildren()) do
        if part:IsA("BasePart") and part.Transparency < 1 and part.Name ~= "HumanoidRootPart" then
            proxies[part] = block(part.Size, origin:ToObjectSpace(part.CFrame), part.Color)
        end
    end
    feedback.Text = simplifiedNotice
end

local rigTypeConnection
local activeHuman, activeType
local childAddedConnection, childRemovedConnection
local appearanceConnections = {}
local appearanceVersion = 0
local function stopWatchingRig()
    appearanceVersion = appearanceVersion + 1
    for _, connection in ipairs(appearanceConnections) do connection:Disconnect() end
    table.clear(appearanceConnections)
    if childAddedConnection then childAddedConnection:Disconnect() childAddedConnection = nil end
    if childRemovedConnection then childRemovedConnection:Disconnect() childRemovedConnection = nil end
    if rigTypeConnection then
        rigTypeConnection:Disconnect()
        rigTypeConnection = nil
    end
end

refresh = function(skeletonChanged)
    stopWatchingRig()
    local items = Selection:Get()
    local rig = selectedRig(items)
    if rig and rig.Parent and rig:IsA("Model") then
        local function humanoidChanged(child)
            if child:IsA("Humanoid") then refresh() end
        end
        childAddedConnection = rig.ChildAdded:Connect(humanoidChanged)
        childRemovedConnection = rig.ChildRemoved:Connect(humanoidChanged)
    end
    local human = rig and rig.Parent and rig:IsA("Model") and rig:FindFirstChildOfClass("Humanoid")
    local nextRig = human and rig or nil
    local nextHuman = human or nil
    local nextType = nextHuman and nextHuman.RigType.Name
    if skeletonChanged or activeRig ~= nextRig or activeHuman ~= nextHuman or activeType ~= nextType then
        revision = revision + 1
        stopPlayback()
    end
    proxies, followers = {}, {}
    activeRig, activeHuman, activeType = nextRig, nextHuman, nextType
    updateButton()
    rigName.Text = human and rig.Name or "Pose study"
    if human then
        badge.Text = activeType
        status.Text = "Detected " .. activeType .. " rig"
        rigTypeConnection = human:GetPropertyChangedSignal("RigType"):Connect(refresh)
    else
        badge.Text = "STUDY"
        status.Text = #items > 1 and "Select a single rig to animate" or "Select an R6 or R15 rig to animate"
    end
    animate(lamp, 0.2, {BackgroundColor3 = human and aqua or muted})
    model:ClearAllChildren()
    if human then
        drawRig(rig)
        local version = appearanceVersion
        local scheduled = false
        local topologyChanged = false
        local function queueAppearance(changed)
            topologyChanged = topologyChanged or changed
            if scheduled then return end
            scheduled = true
            task.defer(function()
                if appearanceVersion == version and widget.Enabled then refresh(topologyChanged) end
            end)
        end
        local function treeChanged(item)
            if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
                local bodyJoint = item:FindFirstAncestorWhichIsA("Accoutrement") == nil
                queueAppearance(bodyJoint)
            elseif isAppearance(item) or item:IsA("JointInstance") or item:IsA("WeldConstraint") then
                queueAppearance(item:IsA("BasePart") and item.Parent == rig)
            end
        end
        table.insert(appearanceConnections, rig.DescendantAdded:Connect(treeChanged))
        table.insert(appearanceConnections, rig.DescendantRemoving:Connect(treeChanged))
        for _, item in ipairs(rig:GetDescendants()) do
            if isAppearance(item) then
                table.insert(appearanceConnections, item.Changed:Connect(function(property)
                    if property ~= "CFrame" and property ~= "Position" and property ~= "Orientation"
                        and property ~= "Transform" and property ~= "Parent" then
                        queueAppearance()
                    end
                end))
            end
        end
    else
        study()
    end
    local bounds, size = model:GetBoundingBox()
    focus, radius = bounds.Position, math.max(0.5, size.Magnitude * 0.51)
    aim()
    viewport.ImageTransparency = 0.65
    animate(viewport, 0.35, {ImageTransparency = 0})
end

local selectionConnection = Selection.SelectionChanged:Connect(function()
    if widget.Enabled then refresh() end
end)
local function sync()
    toggle:SetActive(widget.Enabled)
    if widget.Enabled then refresh() else
        revision = revision + 1
        stopPlayback()
        stopWatchingRig()
        model:ClearAllChildren()
        proxies, followers = {}, {}
    end
end
toggle.Click:Connect(function() widget.Enabled = not widget.Enabled end)
widget:GetPropertyChangedSignal("Enabled"):Connect(sync)
plugin.Unloading:Connect(function()
    stopPlayback()
    selectionConnection:Disconnect()
    stopWatchingRig()
end)
sync()
