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
        frames[i] = {t = (i-1)*0.5, pose = {Head = {0,angle,0}}}
    end
    return {Success = true, Body = {frames = frames}}
end
local expectedLoop
function F.http:RequestAsync(req)
    assert(req.Body.looped == expectedLoop)
    return coroutine.yield()
end
local function start(text, looped)
    prompt.Text, expectedLoop = text, looped
    local co = coroutine.create(function() generate.Activated:fire() end)
    assert(coroutine.resume(co))
    assert(coroutine.status(co) == "suspended" and not generate.Active)
    return function(angles)
        assert(coroutine.resume(co, response(angles)))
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
