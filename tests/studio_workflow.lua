-- From the repository root: lua5.4 tests/studio_workflow.lua [extracted-plugin.lua]
local F = dofile("tests/studio_fixture.lua")
assert(loadfile(arg[1] or "PosePilot.lua"))()
F.toggle.Click:fire()
local generate, prompt = F.find("Generate"), F.find("Prompt")
local feedback, stop = F.find("Feedback"), F.find("StopPreview")
local endpoint
for _, o in ipairs(F.widget:GetDescendants()) do
    if o.PlaceholderText == "Blank: presets  |  ollama: local AI" then endpoint = o end
end
assert(endpoint)
endpoint.Text = "https://worker.example"
local function response(angles)
    local frames = {}
    for i, angle in ipairs(angles) do
        frames[i] = {frame = (i-1)*15, pose = {Head = {0,angle,0}}}
    end
    return {Success = true, Body = {reviewed = true, frames = frames}}
end
local function copyJson(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, item in pairs(value) do copy[key] = copyJson(item) end
    return copy
end
local expectedLoop
function F.http:RequestAsync(req)
    assert(req.Body.timeline and req.Body.looped == expectedLoop)
    return coroutine.yield()
end
local function start(text, looped)
    prompt.Text, expectedLoop = text, looped
    local co = coroutine.create(function() generate.Activated:fire() end)
    assert(coroutine.resume(co))
    assert(coroutine.status(co) == "suspended" and not generate.Active)
    return function(angles)
        assert(coroutine.resume(co, angles.Body and copyJson(angles) or response(angles)))
        assert(coroutine.status(co) == "dead")
    end
end
for _, kind in ipairs({"R6","R15"}) do
    local rig = F.rig(kind, kind)
    F.select(rig)
    local shirt = rig:FindFirstChild("Clothing")
    local finish = start("Generate a looping nod", true)
    shirt.ShirtTemplate = "new shirt"
    F.flush()
    finish({0, 40, 0})
    local saves = assert(rig:FindFirstChild("AnimSaves"), feedback.Text)
    local sequence = saves:GetChildren()[1]
    assert(sequence.Loop == true and #sequence:GetChildren() == 3)
    local startTime = F.now
    -- Skip multiple full cycles and ensure the first interpolation segment is used.
    F.now = startTime + 2.25
    F.heartbeat:fire()
    local function previewHead() return F.find("PreviewScene"):FindFirstChild(kind):FindFirstChild("Head") end
    assert(math.abs(previewHead().CFrame.angle - math.rad(20)) < 1e-6 and stop.Visible)
    local oldHead = previewHead()
    shirt.ShirtTemplate = "another shirt"
    F.flush()
    assert(previewHead() ~= oldHead and stop.Visible)
    F.now = startTime + 3.125
    F.heartbeat:fire()
    assert(math.abs(previewHead().CFrame.angle - math.rad(10)) < 1e-6)
    stop.Activated:fire()
    assert(not stop.Visible)
    -- Same non-neutral rotation throughout must fail before saving.
    start("nod", false)({25,25})
    assert(#saves:GetChildren()==1 and feedback.Text:find("same pose",1,true))
    start("make a nod cycle, but don’t loop it", false)({0,25})
    assert(#saves:GetChildren()==2 and not saves:GetChildren()[2].Loop)
    F.now = F.now+1
    F.heartbeat:fire()
    assert(not stop.Visible)
    F.find("LoopMode").Activated:fire() -- force on
    start("nod", true)({0,25})
    local keys = saves:GetChildren()[3]:GetChildren()
    assert(#keys==3 and keys[3].Time>keys[2].Time)
    local function exportedHead(key)
        return key:FindFirstChild("HumanoidRootPart"):FindFirstChild("Head").CFrame
    end
    assert(exportedHead(keys[1]):FuzzyEq(exportedHead(keys[3]), 1e-5))
    assert(not exportedHead(keys[1]):FuzzyEq(exportedHead(keys[2]), 1e-5))
    F.find("LoopMode").Activated:fire() -- force off
    start("loop this nod", false)({0,25})
    assert(not saves:GetChildren()[4].Loop)
    F.find("LoopMode").Activated:fire() -- auto
    local cancel = start("nod", false)
    F.select()
    cancel({0,25})
    assert(#saves:GetChildren()==4 and feedback.Text:find("Selection changed",1,true))
    F.select(rig)
    cancel = start("nod", false)
    local motor = rig:FindFirstChild("HumanoidRootPart"):FindFirstChild("Neck")
    rig.DescendantRemoving:fire(motor)
    motor:Destroy()
    F.flush()
    cancel({0,25})
    assert(#saves:GetChildren()==4 and feedback.Text:find("Selection changed",1,true))
end
print("R6 and R15 workflow regression tests passed")

local rig = F.rig("TimedGesture", "R15")
local root = rig:FindFirstChild("HumanoidRootPart")
local hand = F.new("MeshPart", "RightHand", rig)
local wrist = F.new("Motor6D", "RightWrist", root)
wrist.Part0, wrist.Part1, wrist.C0, wrist.C1 = root, hand, CFrame.identity, CFrame.identity
F.select(rig)
local request = "At frame 20 rotate the hand, at frame 30 tilt the head, on the 40th frame reverse the hand."
local timeline = {Success = true, Body = {reviewed = true, frames = {
    {frame = 0, pose = {}}, {frame = 20, pose = {RightHand = {0,20,0}}},
    {frame = 30, pose = {Head = {0,10,0}}}, {frame = 40, pose = {RightHand = {0,-10,0}}}
}}}
start(request, false)(timeline)
local saves = assert(rig:FindFirstChild("AnimSaves"), feedback.Text)
local sequence = saves:GetChildren()[1]
for _, sample in ipairs({{20,20}, {30,5}, {40,-10}}) do
    local key = assert(sequence:FindFirstChild("Frame " .. sample[1]))
    assert(key.Time == sample[1]/30)
    local poses = key:FindFirstChild("HumanoidRootPart")
    assert(math.abs(poses:FindFirstChild("RightHand").CFrame.angle - math.rad(sample[2])) < 1e-6)
    if sample[1] == 40 then assert(math.abs(poses:FindFirstChild("Head").CFrame.angle - math.rad(10)) < 1e-6) end
end
timeline.Body.reviewed = false
start(request, false)(timeline)
assert(#saves:GetChildren()==1)
timeline.Body.reviewed = true
table.remove(timeline.Body.frames, 2)
start(request, false)(timeline)
assert(#saves:GetChildren()==1 and feedback.Text:find("frame 20",1,true))
print("Reviewed multi-joint timeline and missing-frame checks passed")

endpoint.Text = "ollama"
prompt.Text = request
local stages = {}
local json = F.http.JSONEncode
function F.http:JSONEncode(value)
    if value == timeline.Body.frames then return "draft-frames" end
    if value[1] == "reach" then return "storyboard" end
    return json(self, value)
end
function F.http:RequestAsync(req)
    assert(req.Url == "http://127.0.0.1:11434/api/chat")
    stages[#stages+1] = req.Body.messages[2].content
    return {Success=true,Body={message={content=tostring(#stages)}}}
end
table.insert(timeline.Body.frames, 2, {frame=20,pose={RightHand={0,20,0}}})
function F.http:JSONDecode(value)
    if value == "1" then return {beats={"reach","tilt","reverse"}} end
    if value == "2" then return {frames=timeline.Body.frames} end
    if value == "3" then return {approved=true,frames=timeline.Body.frames} end
    return value
end
generate.Activated:fire()
assert(#stages==3 and stages[2]:find("storyboard",1,true) and stages[3]:find("draft-frames",1,true))
assert(#saves:GetChildren()==2, feedback.Text)
print("Ollama storyboard, draft and review handoff passed")
