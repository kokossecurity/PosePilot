-- Lua 5.4 doubles for plugin event tests. Rendering and joint physics require Studio.
local F = {now = 0, selection = {}, deferred = {}}
local objects = {}
local function signal()
    local slots = {}
    local event = {}
    function event:Connect(fn)
        local slot = {callback = fn}
        function slot:Disconnect() self.callback = nil end
        slots[#slots + 1] = slot
        return slot
    end
    function event:fire(...)
        for i = 1, #slots do
            if slots[i].callback then slots[i].callback(...) end
        end
    end
    return event
end

-- Fixtures animate the test rig about one axis. Translation is irrelevant to these assertions.
local transform = {}
transform.__index = transform
local function pose(n) return setmetatable({angle = n or 0}, transform) end
function transform:Inverse() return pose(-self.angle) end
function transform:ToObjectSpace(other) return self:Inverse() * other end
function transform:Lerp(other, alpha) return pose(self.angle + (other.angle - self.angle) * alpha) end
function transform:FuzzyEq(other, epsilon) return math.abs(self.angle - other.angle) < epsilon end
function transform.__mul(a, b) return pose(a.angle + b.angle) end
transform.Rotation = pose()
local vector = {Magnitude = 5, X = 100, Y = 100}
vector.Unit = vector
setmetatable(vector, {__mul = function() return vector end, __add = function() return vector end})
transform.Position = vector
CFrame = {identity = pose(), Angles = function(x, y, z) return pose(x+y+z) end,
    new = function() return pose() end, lookAt = function() return pose() end}
Vector3 = {new = function() return vector end, zero = vector}
for _, key in ipairs({"UDim", "UDim2", "Color3", "ColorSequence", "TweenInfo", "DockWidgetPluginGuiInfo"}) do
    _G[key] = setmetatable({}, {__index = function() return function() return {} end end})
end
Enum = setmetatable({}, {__index = function() return setmetatable({}, {__index = function(_, k) return k end}) end})
local bases = {Part = "BasePart", MeshPart = "BasePart", Shirt = "Clothing", Motor6D = "JointInstance"}

local methods = {}
function methods:IsA(name) return self._class == name or bases[self._class] == name end
function methods:GetPropertyChangedSignal(n)
    self._signals[n] = self._signals[n] or signal()
    return self._signals[n]
end
function methods:GetChildren()
    local children = {}
    for _, o in ipairs(objects) do if o.Parent == self then children[#children+1] = o end end
    return children
end
function methods:GetDescendants()
    local out = self:GetChildren()
    local i = 1
    while i <= #out do
        for _, ch in ipairs(out[i]:GetChildren()) do out[#out+1] = ch end
        i = i+1
    end
    return out
end
function methods:FindFirstChild(n)
    for _, ch in ipairs(self:GetChildren()) do if ch.Name == n then return ch end end
end
function methods:FindFirstChildOfClass(c)
    for _, ch in ipairs(self:GetChildren()) do if ch:IsA(c) then return ch end end
end
function methods:IsDescendantOf(o)
    local p = self.Parent
    while p do if p == o then return true end p = p.Parent end
    return false
end
function methods:FindFirstAncestorWhichIsA(c)
    local p = self.Parent
    while p do if p:IsA(c) then return p end p = p.Parent end
end
function methods:ClearAllChildren() for _, ch in ipairs(self:GetChildren()) do ch:Destroy() end end
function methods:Destroy() self:ClearAllChildren() self.Parent = nil end
function methods:GetPivot() return pose() end
function methods:PivotTo(_) end
function methods:GetBoundingBox() return pose(), vector end

function F.new(class, name, parent)
    local props = {Name = name or class, Size = vector, AbsoluteSize = vector,
        Archivable = true, Parent = parent, CFrame = pose(), Transparency = 0}
    local signals = {}
    for _, event in ipairs({"Activated","Changed","MouseEnter","MouseLeave","FocusLost","Focused","Click",
        "Unloading","ChildRemoved","ChildAdded","DescendantAdded","DescendantRemoving"}) do props[event] = signal() end
    local obj = setmetatable({_class = class, _props = props, _signals = signals}, {
        __index = function(_, k) if props[k] ~= nil then return props[k] end return methods[k] end,
        __newindex = function(_, k, v)
            if props[k] == v then return end
            props[k] = v
            if signals[k] then signals[k]:fire() end
            props.Changed:fire(k)
        end})
    objects[#objects+1] = obj
    return obj
end
function methods:Clone()
    local copies = {}
    local function copy(o, parent)
        local n = F.new(o._class, o.Name, parent)
        copies[o] = n
        for k,v in pairs(o._props) do
            if k ~= "Parent" and not (type(v) == "table" and v.Connect) then n[k] = v end
        end
        for _, ch in ipairs(o:GetChildren()) do copy(ch, n) end
        return n
    end
    local root = copy(self)
    for _, n in pairs(copies) do n.Part0, n.Part1 = copies[n.Part0], copies[n.Part1] end
    return root
end
function F.find(name)
    for _, o in ipairs(objects) do if o.Name == name and o.Parent then return o end end
    error("Missing " .. name)
end
function F.select(...)
    F.selection = {...}
    F.selectionChanged:fire()
end
function F.flush()
    while #F.deferred > 0 do table.remove(F.deferred, 1)() end
end
function F.rig(name, kind)
    local r = F.new("Model", name, workspace)
    local h = F.new("Humanoid","Humanoid",r)
    h.RigType = {Name = kind}
    local root = F.new("Part","HumanoidRootPart",r)
    local head = F.new("Part","Head",r)
    local m = F.new("Motor6D","Neck",root)
    m.Part0, m.Part1, m.C0, m.C1 = root, head, pose(), pose()
    F.new("Shirt","Clothing",r)
    return r
end
table.clear = function(t) for k in pairs(t) do t[k] = nil end end
table.clone = function(t) local v = {} for k,x in pairs(t) do v[k] = x end return v end
Instance = {new = F.new}
plugin = F.new("Plugin")
workspace = F.new("Workspace")
F.toggle = F.new("ToolbarButton")
function F.toggle:SetActive(active) self.pressed = active end
function plugin:CreateToolbar() return {CreateButton = function() return F.toggle end} end
F.widget = F.new("Widget")
function plugin:CreateDockWidgetPluginGuiAsync() return F.widget end
function plugin:GetSetting() return nil end
F.selectionChanged, F.heartbeat = signal(), signal()
F.http = {JSONEncode = function(_, v) return v end, JSONDecode = function(_, v) return v end}
local services = {
    Selection = {Get = function() return F.selection end, SelectionChanged = F.selectionChanged},
    TweenService = {Create = function(_, o, _, goal) return {Play = function() for k,v in pairs(goal) do o[k] = v end end} end},
    ChangeHistoryService = {TryBeginRecording = function() return "rec" end, FinishRecording = function() end},
    HttpService = F.http, RunService = {Heartbeat = F.heartbeat}
}
game = {GetService = function(_, name) return assert(services[name]) end}
task = {defer = function(fn) F.deferred[#F.deferred+1] = fn end}
os.clock = function() return F.now end
warn = function(msg) error(msg) end
return F
