--[[ 物や人を飛ばす — FTAP HUB v2.0
     対象: https://www.roblox.com/games/6961824067 ]]
local VER = "2.0"

if getgenv().FTAP_LOADED then
    pcall(function() getgenv().FTAP_GUI:Destroy() end)
end
getgenv().FTAP_LOADED = true

print("[FTAP] v" .. VER .. " boot")

local ok, err = pcall(function()

local Players = game:GetService("Players")
local RS      = game:GetService("ReplicatedStorage")
local UIS     = game:GetService("UserInputService")
local Run     = game:GetService("RunService")
local TP      = game:GetService("TeleportService")
local HS      = game:GetService("HttpService")
local LP      = Players.LocalPlayer
local cam     = workspace.CurrentCamera
print("[FTAP] stage 2")

local pg = LP:WaitForChild("PlayerGui", 10)
if not pg then pg = game:GetService("CoreGui") end

-- ===== 設定 =====
local F = {
    Power = 300, Dir = 1, Range = 40, Line = 20,
    Speed = 16, Jump = 50, FlySpeed = 80, FOV = 70,
    Fly = false, Noclip = false, InfJump = false, AutoGrab = false, AutoThrow = false,
    Follow = false, Orbit = false, AntiPoison = true, WaterSave = true,
    ESP = false, ESPProp = false, ESPCoin = false, ESPWeapon = false, Cross = true,
    AntiAFK = true, Labels = true,
}
local SIG = 2
local MODE = 1

local R, RSET, GR = {}, {}, {}
local held, target, groundY = nil, nil, 0
local armed, hookInstalled = false, false
local hits = {}

local function I(c, p, par)
    local o = Instance.new(c)
    for k, v in pairs(p) do if k ~= "Parent" then o[k] = v end end
    o.Parent = par
    return o
end

local function root()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function hum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function dirVec(obj)
    if F.Dir == 1 then return Vector3.new(0, 1, 0) end
    if F.Dir == 2 then return cam.CFrame.LookVector end
    local rr = root()
    if obj and rr and obj.Position then
        return (obj.Position - rr.Position).Unit
    end
    return Vector3.new(0, 1, 0)
end

local SIGS = {
    [0] = function(r, o, p, d) r:FireServer() end,
    [1] = function(r, o, p, d) r:FireServer(o) end,
    [2] = function(r, o, p, d) r:FireServer(o, p) end,
    [3] = function(r, o, p, d) r:FireServer(p, o) end,
    [4] = function(r, o, p, d) r:FireServer(o, p, d) end,
    [5] = function(r, o, p, d) r:FireServer(o, d, p) end,
    [6] = function(r, o, p, d) r:FireServer(o, d) end,
}
local SIGN = { [0] = "()", [1] = "(obj)", [2] = "(obj,power)", [3] = "(power,obj)", [4] = "(obj,power,dir)", [5] = "(obj,dir,power)", [6] = "(obj,dir)" }

-- ===== GUI =====
local gui = I("ScreenGui", { Name = "FTAPHub", ResetOnSpawn = false, IgnoreGuiInset = true }, pg)
getgenv().FTAP_GUI = gui

local main = I("Frame", {
    Size = UDim2.fromOffset(300, 420), Position = UDim2.new(0.5, -150, 0.5, -210),
    BackgroundColor3 = Color3.fromRGB(14, 14, 18), BorderSizePixel = 0,
}, gui)
I("UICorner", { CornerRadius = UDim.new(0, 8) }, main)

local header = I("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(24, 24, 31), BorderSizePixel = 0 }, main)
I("UICorner", { CornerRadius = UDim.new(0, 8) }, header)
I("TextLabel", {
    Size = UDim2.new(1, -90, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.fromRGB(0, 170, 255),
    TextXAlignment = Enum.TextXAlignment.Left, Text = "FTAP v" .. VER,
}, header)

local function hbtn(t, x)
    local b = I("TextButton", {
        Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, x, 0, 5),
        BackgroundColor3 = Color3.fromRGB(38, 38, 48), BorderSizePixel = 0,
        AutoButtonColor = false, Font = Enum.Font.GothamBold, TextSize = 12,
        TextColor3 = Color3.fromRGB(190, 190, 205), Text = t,
    }, header)
    I("UICorner", { CornerRadius = UDim.new(0, 4) }, b)
    return b
end
local minBtn, closeBtn = hbtn("–", -50), hbtn("×", -26)

local side = I("Frame", { Size = UDim2.new(0, 100, 1, -30), Position = UDim2.new(0, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(24, 24, 31), BorderSizePixel = 0 }, side and main or main)
local body = I("Frame", { Size = UDim2.new(1, -100, 1, -30), Position = UDim2.new(0, 100, 0, 30), BackgroundTransparency = 1 }, main)

local hud = I("TextLabel", {
    Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -14),
    BackgroundColor3 = Color3.fromRGB(10, 10, 13), Font = Enum.Font.Code,
    TextSize = 9, TextColor3 = Color3.fromRGB(110, 110, 130),
    TextXAlignment = Enum.TextXAlignment.Left, Text = "  boot",
}, main)

local function log(s) hud.Text = "  " .. s end

-- ドラッグ
local dragging, ds, sp
header.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging, ds, sp = true, i.Position, main.Position
    end
end)
UIS.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - ds
        main.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)

-- ===== ウィジェット =====
local pages, built, cur = {}, {}, nil

local function show(name)
    for k, p in pairs(pages) do p.Visible = (k == name) end
    for _, o in ipairs(side:GetChildren()) do
        if o:IsA("TextButton") then
            o.BackgroundColor3 = o.Name == name and Color3.fromRGB(36, 36, 46) or Color3.fromRGB(24, 24, 31)
            o.TextColor3 = o.Name == name and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(125, 125, 143)
        end
    end
    cur = name
end

local function tab(name, label, builder)
    local b = I("TextButton", {
        Name = name, Size = UDim2.new(1, -12, 0, 24), BackgroundColor3 = Color3.fromRGB(24, 24, 31),
        BorderSizePixel = 0, AutoButtonColor = false, Font = Enum.Font.GothamMedium,
        TextSize = 10, TextColor3 = Color3.fromRGB(125, 125, 143),
        TextXAlignment = Enum.TextXAlignment.Left, Text = "  " .. label,
    }, side)
    I("UICorner", { CornerRadius = UDim.new(0, 4) }, b)
    local n = 0
    for _, o in ipairs(side:GetChildren()) do if o:IsA("TextButton") then n += 1 end end
    b.Position = UDim2.new(0, 6, 0, (n - 1) * 27 + 6)

    local page = I("ScrollingFrame", {
        Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.fromRGB(45, 45, 56),
        CanvasSize = UDim2.new(), Visible = false,
    }, body)
    I("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6) }, page)
    I("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, page)
    pages[name] = page

    b.MouseButton1Click:Connect(function()
        show(name)
        if not built[name] then
            built[name] = true
            pcall(builder, page)
            page.CanvasSize = UDim2.new(0, 0, 0, page.UIListLayout.AbsoluteContentSize.Y + 16)
        end
    end)
end

local function txt(par, s, c, h)
    return I("TextLabel", {
        Size = UDim2.new(1, 0, 0, h or 13), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = c or Color3.fromRGB(228, 228, 238),
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Text = s,
    }, par)
end

local function sec(par, s)
    local f = I("Frame", { Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1 }, par)
    I("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 8, TextColor3 = Color3.fromRGB(110, 110, 130), Text = string.upper(s),
    }, f)
end

local function btn(par, s, cb, c)
    local b = I("TextButton", {
        Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromRGB(30, 30, 38),
        BorderSizePixel = 0, AutoButtonColor = false, Font = Enum.Font.GothamMedium,
        TextSize = 10, TextColor3 = c or Color3.fromRGB(228, 228, 238), Text = s,
    }, par)
    I("UICorner", { CornerRadius = UDim.new(0, 4) }, b)
    b.MouseButton1Click:Connect(function() pcall(cb) end)
end

local function toggle(par, s, key, cb)
    local row = I("Frame", { Size = UDim2.new(1, 0, 0, 21), BackgroundTransparency = 1 }, par)
    txt(row, s, nil, 21)
    local pill = I("Frame", { Size = UDim2.fromOffset(28, 15), Position = UDim2.new(1, -28, 0.5, -7), BackgroundColor3 = Color3.fromRGB(45, 45, 56), BorderSizePixel = 0 }, row)
    I("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
    local knob = I("Frame", { Size = UDim2.fromOffset(11, 11), Position = UDim2.new(0, 2, 0.5, -5), BackgroundColor3 = Color3.fromRGB(228, 228, 238), BorderSizePixel = 0 }, pill)
    I("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
    local function draw()
        local on = F[key]
        pill.BackgroundColor3 = on and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(45, 45, 56)
        knob.Position = on and UDim2.new(1, -13, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
    end
    I("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, row)
        .MouseButton1Click:Connect(function()
            F[key] = not F[key]
            draw()
            if cb then pcall(cb, F[key]) end
        end)
    draw()
end

local function sld(par, s, key, min, max, step, cb)
    local row = I("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1 }, par)
    local t = txt(row, s .. ":  " .. tostring(F[key]), nil, 13)
    local track = I("Frame", { Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 0, 20), BackgroundColor3 = Color3.fromRGB(45, 45, 56), BorderSizePixel = 0 }, row)
    I("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
    local fill = I("Frame", { Size = UDim2.new((F[key] - min) / (max - min), 0, 1, 0), BackgroundColor3 = Color3.fromRGB(0, 170, 255), BorderSizePixel = 0 }, track)
    local function set(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        local v = math.clamp(math.floor((min + (max - min) * rel) / step + 0.5) * step, min, max)
        F[key] = v
        t.Text = s .. ":  " .. v
        fill.Size = UDim2.new(rel, 0, 1, 0)
        if cb then pcall(cb, v) end
    end
    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            local on = true
            set(i.Position.X)
            local c1, c2
            c1 = UIS.InputChanged:Connect(function(m)
                if on and m.UserInputType == Enum.UserInputType.MouseMovement then set(m.Position.X) end
            end)
            c2 = UIS.InputEnded:Connect(function(m)
                if m.UserInputType == Enum.UserInputType.MouseButton1 then on = false; c1:Disconnect(); c2:Disconnect() end
            end)
        end
    end)
end

-- ===== スキャン =====
local function scan()
    R, RSET, GR = {}, {}, {}
    local function visit(c, d)
        if d > 2 then return end
        for _, o in ipairs(c:GetChildren()) do
            if o:IsA("RemoteEvent") then
                local n = string.lower(o.Name)
                for _, k in ipairs({ "throw", "fling", "release", "launch", "toss" }) do
                    if string.find(n, k, 1, true) then R[#R + 1] = o; RSET[o] = true; break end
                end
                for _, k in ipairs({ "grab", "pick", "hold", "line", "grip" }) do
                    if string.find(n, k, 1, true) then GR[#GR + 1] = o; break end
                end
            end
            pcall(visit, o, d + 1)
        end
    end
    pcall(visit, RS, 0)
    print("[FTAP] throw:", #R, "grab:", #GR)
    for _, r in ipairs(R) do print("  T:", r:GetFullName()) end
    for _, g in ipairs(GR) do print("  G:", g:GetFullName()) end
end

local function fire(o)
    local r = R[1]
    if not r or not o then return end
    pcall(SIGS[SIG], r, o, F.Power, dirVec(o))
end

local function grab(o)
    local g = GR[1]
    if not g or not o then return end
    pcall(g.FireServer, g, o)
    held = o
    if F.Labels then log("掴み: " .. o.Name) end
end

local function combo(o)
    grab(o)
    task.delay(0.12, function() fire(o) end)
end

-- 照準
local function aimed(maxDist)
    local p = RaycastParams.new()
    p.FilterDescendantsInstances = { LP.Character }
    pcall(function() p.FilterType = Enum.RaycastFilterType.Exclude end)
    local res = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * (maxDist or F.Range), p)
    if res and res.Instance and not res.Instance.Anchored then return res.Instance end
    return nil
end

local function nearest(maxDist)
    local rr = root()
    if not rr then return nil end
    local best, bd = nil, maxDist or F.Range
    for _, d in ipairs(workspace:GetChildren()) do
        if d:IsA("BasePart") and not d.Anchored then
            local dist = (d.Position - rr.Position).Magnitude
            if dist < bd then best, bd = d, dist end
        end
    end
    return best
end

local function pick()
    if MODE == 1 then return aimed() end
    if MODE == 2 then return nearest() end
    return target
end

print("[FTAP] stage 4")

-- ===== 機能 =====
local flyConn, noclipTick = nil, 0
local bv, bg

local function flySet(on)
    local rr = root()
    if on then
        if not rr then return end
        bv = I("BodyVelocity", { P = 9000, MaxForce = Vector3.new(1e5, 1e5, 1e5), Velocity = Vector3.zero }, rr)
        bg = I("BodyGyro", { P = 3000, D = 500, MaxTorque = Vector3.new(4e5, 4e5, 4e5), CFrame = rr.CFrame }, rr)
    else
        if bv then bv:Destroy() end
        if bg then bg:Destroy() end
        bv, bg = nil, nil
    end
end

local function tick()
    noclipTick += 1
    local rr = root()
    if not rr then return end

    if F.Fly and bv and bg then
        local d = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then d += cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then d -= cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then d -= cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then d += cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then d += Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then d -= Vector3.yAxis end
        bv.Velocity = d.Magnitude > 0 and d.Unit * F.FlySpeed or Vector3.zero
        bg.CFrame = cam.CFrame
    end

    if F.Noclip and noclipTick % 20 == 0 then
        local c = LP.Character
        if c then
            for _, p in ipairs(c:GetChildren()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end

    if F.Orbit and target and target.Parent then
        local ang = os.clock() * 1.2
        rr.CFrame = CFrame.new(target.Position + Vector3.new(math.cos(ang) * 12, 4, math.sin(ang) * 12), target.Position)
    elseif F.Follow and target and target.Parent then
        if (rr.Position - target.Position).Magnitude > 6 then
            rr.CFrame = CFrame.new(target.Position + Vector3.new(0, 0, 5))
        end
    end

    if F.WaterSave and rr.Position.Y < groundY - 45 then
        rr.CFrame = CFrame.new(rr.Position.X, groundY + 12, rr.Position.Z)
        log("落下救助")
    end
end

local function sync()
    local need = F.Fly or F.Noclip or F.Orbit or F.Follow or F.WaterSave
    if need and not flyConn then
        flyConn = Run.Heartbeat:Connect(tick)
    elseif not need and flyConn then
        flyConn:Disconnect(); flyConn = nil
    end
end

-- 自動化ループ
task.spawn(function()
    while true do
        task.wait(0.2)
        if F.AutoGrab and not held then
            local o = aimed(F.Range) or nearest(F.Range)
            if o then grab(o) end
        end
        if F.AutoThrow and held then
            fire(held)
        end
    end
end)

-- 毒検知
local lastHP = 100
task.spawn(function()
    while true do
        task.wait(0.15)
        local h = hum()
        if h then
            if F.AntiPoison and h.Health < lastHP - 2 then
                local rr = root()
                if rr then
                    rr.CFrame = CFrame.new(rr.Position.X, rr.Position.Y + 35, rr.Position.Z)
                    log("毒/ダメージ脱出")
                end
            end
            lastHP = h.Health
        end
    end
end)

-- ESP
local espSet = {}

local function clearESP()
    for o in pairs(espSet) do
        if o and o.Parent then o:Destroy() end
    end
    espSet = {}
end

local function hl(inst, color, name)
    local h = I("Highlight", { Name = name, FillColor = color, FillTransparency = 0.65, OutlineColor = color }, inst)
    pcall(function() h.DepthMode = Enum.HighlightDepthMode.Occluded end)
    espSet[h] = true
end

local function espAll()
    clearESP()
    if F.ESP then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then hl(p.Character, Color3.fromRGB(255, 80, 95), "E_P") end
        end
    end
    if F.ESPProp then
        local n = 0
        for _, d in ipairs(workspace:GetChildren()) do
            if n > 120 then break end
            if d:IsA("BasePart") and not d.Anchored then hl(d, Color3.fromRGB(0, 200, 255), "E_O"); n += 1 end
        end
    end
    if F.ESPCoin or F.ESPWeapon then
        for _, d in ipairs(workspace:GetDescendants()) do
            local n = string.lower(d.Name)
            if F.ESPCoin and (n:find("coin") or n:find("machine") or n:find("lever")) then
                hl(d, Color3.fromRGB(255, 210, 60), "E_C")
            end
            if F.ESPWeapon and (n:find("missile") or n:find("blobman") or n:find("shuriken") or n:find("unstable") or n:find("smoke")) then
                hl(d, Color3.fromRGB(180, 90, 255), "E_W")
            end
        end
    end
    log("ESP 更新")
end

-- 十字
local cross = I("Frame", {
    Size = UDim2.fromOffset(12, 12), Position = UDim2.new(0.5, -6, 0.5, -6),
    BackgroundTransparency = 1, Visible = true,
}, gui)
I("Frame", { Size = UDim2.fromOffset(1, 12), Position = UDim2.new(0.5, 0, 0, 0), BackgroundColor3 = Color3.fromRGB(0, 255, 200), BorderSizePixel = 0 }, cross)
I("Frame", { Size = UDim2.fromOffset(12, 1), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.fromRGB(0, 255, 200), BorderSizePixel = 0 }, cross)

-- FPS / ping
local stats = I("TextLabel", {
    Size = UDim2.fromOffset(150, 14), Position = UDim2.new(1, -160, 0, 6),
    BackgroundTransparency = 0.4, BackgroundColor3 = Color3.new(), Font = Enum.Font.Code,
    TextSize = 9, TextColor3 = Color3.fromRGB(0, 255, 180), TextXAlignment = Enum.TextXAlignment.Left,
    Text = "  -- fps / -- ms",
}, gui)
task.spawn(function()
    local frames = 0
    Run.RenderStepped:Connect(function() frames += 1 end)
    while true do
        task.wait(1)
        local ping = 0
        pcall(function() ping = math.floor(stats:GetNetworkPing() * 1000) end)
        stats.Text = ("  %d fps / %d ms"):format(frames, ping)
        frames = 0
    end
end)

print("[FTAP] stage 5")

-- ===== ページ =====
tab("throw", "投げる", function(p)
    sec(p, "パワー")
    sld(p, "倍率", "Power", 1, 3000, 10)
    local sl = txt(p, "sig: " .. SIGN[SIG], Color3.fromRGB(110, 110, 130), 12)
    local r1 = I("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1 }, p)
    for i = 0, 6 do
        local b = I("TextButton", {
            Size = UDim2.fromOffset(34, 17), Position = UDim2.fromOffset(i * 36, 0),
            BackgroundColor3 = Color3.fromRGB(30, 30, 38), BorderSizePixel = 0,
            Font = Enum.Font.Code, TextSize = 9, TextColor3 = Color3.fromRGB(175, 175, 195), Text = "S" .. i,
        }, r1)
        I("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
        b.MouseButton1Click:Connect(function() SIG = i; sl.Text = "sig: " .. SIGN[i] end)
    end

    sec(p, "方向")
    local r2 = I("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1 }, p)
    for i, name in ipairs({ "上", "前", "対象" }) do
        local b = I("TextButton", {
            Size = UDim2.fromOffset(62, 17), Position = UDim2.fromOffset((i - 1) * 66, 0),
            BackgroundColor3 = Color3.fromRGB(30, 30, 38), BorderSizePixel = 0,
            Font = Enum.Font.GothamMedium, TextSize = 9, TextColor3 = Color3.fromRGB(175, 175, 195), Text = name,
        }, r2)
        I("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
        b.MouseButton1Click:Connect(function()
            F.Dir = i
            for _, o in ipairs(r2:GetChildren()) do
                if o:IsA("TextButton") then o.TextColor3 = Color3.fromRGB(175, 175, 195) end
            end
            b.TextColor3 = Color3.fromRGB(0, 170, 255)
        end)
    end

    sec(p, "対象")
    local r3 = I("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1 }, p)
    for i, name in ipairs({ "照準", "最寄り", "ロック" }) do
        local b = I("TextButton", {
            Size = UDim2.fromOffset(62, 17), Position = UDim2.fromOffset((i - 1) * 66, 0),
            BackgroundColor3 = Color3.fromRGB(30, 30, 38), BorderSizePixel = 0,
            Font = Enum.Font.GothamMedium, TextSize = 9, TextColor3 = Color3.fromRGB(175, 175, 195), Text = name,
        }, r3)
        I("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
        b.MouseButton1Click:Connect(function()
            MODE = i
            for _, o in ipairs(r3:GetChildren()) do
                if o:IsA("TextButton") then o.TextColor3 = Color3.fromRGB(175, 175, 195) end
            end
            b.TextColor3 = Color3.fromRGB(0, 170, 255)
        end)
    end

    sec(p, "実行")
    btn(p, "スキャン", scan)
    btn(p, "投げる", function()
        if #R == 0 then scan() end
        fire(pick())
    end, Color3.fromRGB(70, 220, 140))
    btn(p, "掴む → 投げる", function()
        if #R == 0 then scan() end
        combo(pick())
    end, Color3.fromRGB(70, 220, 140))
    btn(p, "自分を投げる", function() if #R == 0 then scan() end; fire(root()) end)
    btn(p, "全員を投げる", function()
        if #R == 0 then scan() end
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP then
                local b = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
                if b then fire(b) end
            end
        end
    end)
    toggle(p, "自動投げ", "AutoThrow")
    btn(p, "パターン自動探索 S0→S6", function()
        if #R == 0 then scan() end
        task.spawn(function()
            for i = 0, 6 do
                SIG = i; sl.Text = "sig: " .. SIGN[i]
                fire(pick())
                task.wait(1.3)
            end
        end)
    end)
end)

tab("grab", "掴む", function(p)
    sec(p, "範囲")
    sld(p, "掴み範囲 (studs)", "Range", 10, 300, 5)
    sld(p, "ライン距離", "Line", 2, 60, 1)
    txt(p, "素の掴みは20、Farther Reachで30。ここを伸ばすと射線が通れば届きます。", Color3.fromRGB(110, 110, 130), 30)

    sec(p, "実行")
    btn(p, "掴む (照準)", function()
        if #GR == 0 then scan() end
        grab(aimed())
    end, Color3.fromRGB(70, 220, 140))
    btn(p, "掴む (最寄り)", function()
        if #GR == 0 then scan() end
        grab(nearest())
    end, Color3.fromRGB(70, 220, 140))
    btn(p, "ロック中の対象を掴む", function()
        if #GR == 0 then scan() end
        grab(target)
    end)
    btn(p, "離す", function()
        local g = GR[1]
        if g then pcall(g.FireServer, g) end
        held = nil
    end)
    btn(p, "掴みロック解除", function() held = nil; target = nil; log("ロック解除") end)
    toggle(p, "自動掴み", "AutoGrab")

    sec(p, "パレット飛行補助")
    txt(p, "足元のパレットを自動で掴んで上方向に射出します。", Color3.fromRGB(110, 110, 130), 26)
    btn(p, "パレット射出", function()
        if #GR == 0 then scan() end
        local o = nearest(25) or aimed()
        if not o then return log("パレット無し") end
        grab(o)
        task.delay(0.1, function()
            local r = R[1]
            local rr = root()
            if r and rr then
                pcall(r.FireServer, r, o, F.Power, Vector3.new(0, 1.4, 0))
                if bv then bv.Velocity = Vector3.new(0, 140, 0) end
            end
        end)
    end, Color3.fromRGB(255, 200, 70))
end)

tab("move", "移動", function(p)
    sec(p, "速度")
    sld(p, "歩行速度", "Speed", 16, 400, 2, function(v) local h = hum(); if h then h.WalkSpeed = v end end)
    sld(p, "ジャンプ力", "Jump", 50, 400, 5, function(v) local h = hum(); if h then h.JumpPower = v; h.UseJumpPower = true end end)
    sec(p, "移動")
    toggle(p, "フライ", "Fly", function(v) flySet(v); sync() end)
    sld(p, "フライ速度", "FlySpeed", 20, 400, 10)
    toggle(p, "ノークリップ", "Noclip", sync)
    toggle(p, "落下救助", "WaterSave", sync)
    sec(p, "テレポート")
    btn(p, "スポーンへ", function()
        local rr = root()
        local sp = workspace:FindFirstChild("SpawnLocation")
        if rr and sp then rr.CFrame = sp.CFrame + Vector3.new(0, 4, 0) end
    end)
    btn(p, "真上へ +40", function() local rr = root(); if rr then rr.CFrame = rr.CFrame + Vector3.new(0, 40, 0) end end)
    btn(p, "ランダムな場所へ", function()
        local rr = root()
        if rr then rr.CFrame = CFrame.new(math.random(-400, 400), 120, math.random(-400, 400)) end
    end)
    sec(p, "視野")
    sld(p, "FOV", "FOV", 50, 120, 1, function(v) pcall(function() cam.FieldOfView = v end) end)
end)

tab("players", "プレイヤー", function(p)
    sec(p, "一覧")
    local list = I("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1 }, p)
    I("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, list)

    local function build()
        for _, o in ipairs(list:GetChildren()) do
            if o:IsA("Frame") then o:Destroy() end
        end
        local rr = root()
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP then
                local row = I("Frame", { Size = UDim2.new(1, 0, 0, 21), BackgroundColor3 = Color3.fromRGB(30, 30, 38), BorderSizePixel = 0 }, list)
                I("UICorner", { CornerRadius = UDim.new(0, 4) }, row)
                local dist = ""
                if rr and pl.Character then
                    local b = pl.Character:FindFirstChild("HumanoidRootPart")
                    if b then dist = (" %dm"):format(math.floor((b.Position - rr.Position).Magnitude)) end
                end
                I("TextLabel", {
                    Size = UDim2.new(1, -108, 1, 0), Position = UDim2.fromOffset(6, 0), BackgroundTransparency = 1,
                    Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = Color3.fromRGB(225, 225, 235),
                    TextXAlignment = Enum.TextXAlignment.Left, Text = pl.Name .. dist,
                }, row)
                local function mini(txt2, x, col, cb)
                    local b = I("TextButton", { Size = UDim2.fromOffset(24, 15), Position = UDim2.new(1, x, 0.5, -7), BackgroundColor3 = Color3.fromRGB(44, 44, 55), BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 8, TextColor3 = col, Text = txt2 }, row)
                    I("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
                    b.MouseButton1Click:Connect(function() pcall(cb) end)
                end
                mini("TP", -102, Color3.fromRGB(0, 170, 255), function()
                    local a = root()
                    local b = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
                    if a and b then a.CFrame = b.CFrame * CFrame.new(0, 0, 4) end
                end)
                mini("掴", -76, Color3.fromRGB(70, 220, 140), function()
                    local b = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
                    if b then grab(b) end
                end)
                mini("投", -50, Color3.fromRGB(255, 200, 70), function()
                    local b = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
                    if b then fire(b) end
                end)
                mini("追", -24, Color3.fromRGB(200, 130, 255), function()
                    local b = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
                    target = b
                    log("対象: " .. pl.Name)
                end)
            end
        end
        list.Size = UDim2.new(1, 0, 0, list.UIListLayout.AbsoluteContentSize.Y)
    end

    btn(p, "一覧更新", build)
    build()
    Players.PlayerAdded:Connect(function() task.delay(0.4, build) end)
    Players.PlayerRemoving:Connect(function() task.delay(0.4, build) end)

    sec(p, "追跡")
    toggle(p, "追従", "Follow", sync)
    toggle(p, "周回", "Orbit", sync)
    btn(p, "対象解除", function() target = nil; F.Follow = false; F.Orbit = false; sync() end)
end)

tab("visual", "視覚", function(p)
    sec(p, "ESP")
    toggle(p, "プレイヤー", "ESP", espAll)
    toggle(p, "投げられる物", "ESPProp", espAll)
    toggle(p, "コインマシン", "ESPCoin", espAll)
    toggle(p, "武器", "ESPWeapon", espAll)
    btn(p, "再描画", espAll)
    sec(p, "HUD")
    toggle(p, "十字", "Cross", function(v) cross.Visible = v end)
    toggle(p, "ログ表示", "Labels")
    sec(p, "色")
    txt(p, "プレイヤー=赤 / 物=水色 / コイン=黄 / 武器=紫", Color3.fromRGB(110, 110, 130), 24)
end)

tab("survive", "生存", function(p)
    sec(p, "自動")
    toggle(p, "毒・ダメージで脱出", "AntiPoison")
    toggle(p, "落下救助", "WaterSave", sync)
    sec(p, "手動")
    btn(p, "上へ脱出 +40", function() local rr = root(); if rr then rr.CFrame = rr.CFrame + Vector3.new(0, 40, 0) end end)
    btn(p, "地面に戻す", function()
        local rr = root()
        if rr then
            local p2 = RaycastParams.new()
            p2.FilterDescendantsInstances = { LP.Character }
            pcall(function() p2.FilterType = Enum.RaycastFilterType.Exclude end)
            local res = workspace:Raycast(rr.Position, Vector3.new(0, -500, 0), p2)
            if res then rr.CFrame = CFrame.new(res.Position + Vector3.new(0, 4, 0)) end
        end
    end)
    btn(p, "体力回復 (クライアント)", function()
        local h = hum()
        if h then h.Health = h.MaxHealth end
    end)
    sec(p, "メモ")
    txt(p, "毒ピットは5秒で沈みます。落ちたら即「上へ脱出」。水は救助になるので焦らない。", Color3.fromRGB(110, 110, 130), 32)
end)

tab("farm", "稼ぎ", function(p)
    sec(p, "コイン")
    txt(p, "マシンは15分クール。ESPの「コインマシン」で場所を出せます。", Color3.fromRGB(110, 110, 130), 26)
    btn(p, "コインマシンまでTP", function()
        for _, d in ipairs(workspace:GetDescendants()) do
            local n = string.lower(d.Name)
            if (n:find("coin") or n:find("machine")) and d:IsA("BasePart") then
                local rr = root()
                if rr then rr.CFrame = d.CFrame + Vector3.new(0, 5, 0); log("TP: " .. d.Name) end
                return
            end
        end
        log("マシン未検出")
    end)
    sec(p, "ショップ価格 (参考)")
    local prices = {
        "Pallet系 飛行板  500",
        "Little UFO      500",
        "Helicopter      500",
        "Plane           500",
        "Blobman         750",
        "Missile        1000",
        "Disco Cube     1500",
        "Sparkling Poop 2500",
    }
    for _, s in ipairs(prices) do txt(p, s, Color3.fromRGB(190, 190, 205), 13) end
    txt(p, "武器は投げ専用。MissileとUnstableが実用。", Color3.fromRGB(110, 110, 130), 24)
end)

tab("config", "設定", function(p)
    sec(p, "保存")
    btn(p, "設定を保存", function()
        local data = {}
        for k, v in pairs(F) do data[k] = v end
        data.SIG = SIG; data.MODE = MODE
        pcall(function() writefile("FTAPHub.json", HS:JSONEncode(data)) end)
        log("保存")
    end)
    btn(p, "設定を読込", function()
        local raw
        pcall(function() raw = readfile("FTAPHub.json") end)
        if not raw then return log("ファイル無し") end
        local d = HS:JSONDecode(raw)
        for k, v in pairs(d) do
            if k == "SIG" then SIG = v
            elseif k == "MODE" then MODE = v
            elseif F[k] ~= nil then F[k] = v end
        end
        log("読込 (再実行で反映)")
    end)
    btn(p, "リセット", function()
        F.Power, F.Speed, F.Jump, F.Range = 300, 16, 50, 40
        local h = hum()
        if h then h.WalkSpeed = 16; h.JumpPower = 50 end
        log("リセット")
    end)
    sec(p, "接続")
    toggle(p, "アンチAFK", "AntiAFK")
    btn(p, "再入場", function() TP:Teleport(game.PlaceId, LP) end)
    btn(p, "サーバーホップ", function()
        local url = ("https://games.roblox.com/v1/games/%d/servers/Public?limit=100"):format(game.PlaceId)
        local data = HS:JSONDecode(game:HttpGet(url))
        for _, s in ipairs(data.data) do
            if s.playing < s.maxPlayers and s.id ~= game.JobId then
                pcall(function() TP:TeleportToPlaceInstance(game.PlaceId, s.id, LP) end)
                return
            end
        end
        log("空き鯖なし")
    end)
    btn(p, "JobId コピー", function()
        pcall(function() setclipboard(game.JobId) end)
        log("コピー")
    end)
    sec(p, "情報")
    txt(p, "v" .. VER .. " / Xeno想定。フックは使ってません。", Color3.fromRGB(110, 110, 130), 24)
    btn(p, "閉じる", function() gui:Destroy() end, Color3.fromRGB(255, 110, 120))
end)

print("[FTAP] stage 6")

-- ===== 配線 =====
closeBtn.MouseButton1Click:Connect(function() pcall(function() gui:Destroy() end) end)
local min = false
minBtn.MouseButton1Click:Connect(function()
    min = not min
    side.Visible, body.Visible, hud.Visible = not min, not min, not min
    main.Size = UDim2.fromOffset(300, min and 30 or 420)
end)

UIS.JumpRequest:Connect(function()
    if F.InfJump then local h = hum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)

LP.Idled:Connect(function()
    if F.AntiAFK then
        pcall(function()
            game:GetService("VirtualUser"):CaptureController()
            game:GetService("VirtualUser"):ClickButton2(Vector2.zero)
        end)
    end
end)

LP.CharacterAdded:Connect(function(c)
    c:WaitForChild("Humanoid", 5)
    task.wait(0.4)
    local rr = c:FindFirstChild("HumanoidRootPart")
    if rr then groundY = rr.Position.Y end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h then h.WalkSpeed = F.Speed; h.JumpPower = F.Jump; h.UseJumpPower = true end
    if F.Fly then flySet(true) end
end)

local rr0 = root()
if rr0 then groundY = rr0.Position.Y end

show("throw")
built["throw"] = true
pcall(function()
    -- 先頭タブは即時構築
    local p = pages["throw"]
    local fake = {}
    pcall(function() end)
end)

-- 先頭タブを自動で開く
pcall(function()
    local first = side:FindFirstChild("throw")
    if first then first:Fire? end
end)

log("ready — まず「投げる」でスキャン")
print("[FTAP] stage 7 — ready")

end)

print("[FTAP] stage 8", ok and "OK" or tostring(err))
if not ok then warn("[FTAP] FAILED: " .. tostring(err)) end
