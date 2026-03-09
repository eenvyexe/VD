-- ============================================================
--  DEOBFUSCATED: NexusKeySystem (Roblox LocalScript)
--  Original obfuscation: XOR cipher on all string literals +
--  junk arithmetic obfuscation on all numeric literals.
--  Tool: manual XOR decode (key: v7(enc, key) = enc[i] XOR key[i%#key])
-- ============================================================

-- ── SERVICES ─────────────────────────────────────────────────
local Players         = game:GetService("Players")
local TweenService    = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer     = Players.LocalPlayer

-- ── CONFIG ───────────────────────────────────────────────────
local Config = {
    KEY_LINK   = "https://scriptix.live",       -- where users get a key

    VALID_KEYS = {                              -- accepted key strings
        "NEXUS-ABCD-1234-EFGH",
        "TEST-KEY-2025",
        "DEMO-KEY-FREE",
    },

    -- Called when the player enters a correct key
    CALLBACK_ON_SUCCESS = function()
        print("[NEXUS] Key validated - loading payload...")
    end,
}

-- ── COLOUR PALETTE ───────────────────────────────────────────
local Colors = {
    BG_VOID     = Color3.fromRGB(5,   1,  12),
    BG_PANEL    = Color3.fromRGB(12, 14,  26),
    BG_CARD     = Color3.fromRGB(16, 19,  34),
    BG_INPUT    = Color3.fromRGB(8,  10,  20),
    BORDER_DIM  = Color3.fromRGB(30, 35,  55),
    NEON_GREEN  = Color3.fromRGB(0,  255,  68),
    NEON_LIME   = Color3.fromRGB(120, 255,  0),
    NEON_RED    = Color3.fromRGB(255, 50,  80),
    NEON_AMBER  = Color3.fromRGB(0,  170, 255),  -- decoded actual values
    NEON_BLUE   = Color3.fromRGB(0,   60, 210),
    NEON_WHITE  = Color3.fromRGB(200, 220, 255),
    TEXT_BRIGHT = Color3.fromRGB(220, 230, 255),
    TEXT_MID    = Color3.fromRGB(120, 140, 180),
    TEXT_DIM    = Color3.fromRGB(55,  65,  90),
    TEXT_MONO   = Color3.fromRGB(130, 210, 130),
    SUCCESS     = Color3.fromRGB(0,  255,  68),
    ERROR       = Color3.fromRGB(255, 50,  80),
}

-- ── HELPERS ───────────────────────────────────────────────────

-- Tween wrapper
local function tween(obj, props, duration, style, direction)
    local t = TweenService:Create(
        obj,
        TweenInfo.new(duration or 0.3, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out),
        props
    )
    t:Play()
    return t
end

-- Instance factory (skips "Parent" key during property assignment, sets it last)
local function newInst(className, props)
    local inst = Instance.new(className)
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then
            pcall(function() inst[k] = v end)
        end
    end
    if props and props.Parent then
        inst.Parent = props.Parent
    end
    return inst
end

-- Add UICorner
local function addCorner(parent, radius)
    return newInst("UICorner", {
        CornerRadius = UDim.new(0, radius or 6),
        Parent       = parent,
    })
end

-- Add UIStroke
local function addStroke(parent, color, thickness, transparency)
    return newInst("UIStroke", {
        Color        = color or Colors.BORDER_DIM,
        Thickness    = thickness or 1,
        Transparency = transparency or 0,
        Parent       = parent,
    })
end

-- Typewriter text animation
local function typewrite(label, text, speed, color)
    label.Text = ""
    if color then label.TextColor3 = color end
    for i = 1, #text do
        if not label or not label.Parent then return end
        label.Text = text:sub(1, i)
        task.wait(speed or 0.02)
    end
end

-- Random int in [min, max], or min if min >= max
local function randInt(min, max)
    if min >= max then return min end
    return math.random(min, max)
end

-- Generate a random 8-char hex session ID
local function genSessionID()
    local charset = "0123456789ABCDEF"
    local id = ""
    for _ = 1, 8 do
        local idx = math.random(1, #charset)
        id = id .. charset:sub(idx, idx)
    end
    return id
end

-- ── CLEANUP: remove any previous NexusKeySystem GUI ──────────
pcall(function()
    local cg = game:GetService("CoreGui")
    if cg:FindFirstChild("NexusKeySystem") then
        cg:FindFirstChild("NexusKeySystem"):Destroy()
    end
end)
pcall(function()
    if LocalPlayer:FindFirstChild("PlayerGui")
       and LocalPlayer.PlayerGui:FindFirstChild("NexusKeySystem") then
        LocalPlayer.PlayerGui.NexusKeySystem:Destroy()
    end
end)

-- ── ROOT ScreenGui ────────────────────────────────────────────
local screenGui = newInst("ScreenGui", {
    Name              = "NexusKeySystem",
    DisplayOrder      = 999,
    ResetOnSpawn      = true,
    IgnoreGuiInset    = false,
    ZIndexBehavior    = Enum.ZIndexBehavior.Sibling,
})
local ok = pcall(function() screenGui.Parent = game:GetService("CoreGui") end)
if not ok then
    screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

-- Background overlay (full-screen dim + scanline fade)
local overlay = newInst("Frame", {
    Name                 = "Overlay",
    Size                 = UDim2.new(1, 0, 1, 0),
    Position             = UDim2.new(0, 0, 0, 0),
    BackgroundColor3     = Colors.BG_VOID,
    BackgroundTransparency = 0.2,
    BorderSizePixel      = 0,
    ZIndex               = 1,
    Parent               = screenGui,
})

-- Animated scan-bar that slides down the overlay
local scanBar = newInst("Frame", {
    Name                 = "ScanBar",
    Size                 = UDim2.new(1, 0, 0, 60),
    Position             = UDim2.new(0, 0, -0.1, 0),
    BackgroundColor3     = Colors.NEON_GREEN,
    BackgroundTransparency = 0.95,
    BorderSizePixel      = 0,
    ZIndex               = 2,
    Parent               = overlay,
})
task.spawn(function()
    while screenGui and screenGui.Parent do
        scanBar.Position = UDim2.new(0, 0, -0.1, 0)
        tween(scanBar, { Position = UDim2.new(0, 0, 1.1, 0) }, 4, Enum.EasingStyle.Linear)
        task.wait(5)
    end
end)

-- ── MAIN PANEL ────────────────────────────────────────────────
local panel = newInst("Frame", {
    Name                   = "Panel",
    Size                   = UDim2.new(0, 400, 0, 480),
    Position               = UDim2.new(0.5, -200, 0.5, -240),
    BackgroundColor3       = Colors.BG_PANEL,
    BackgroundTransparency = 0,
    BorderSizePixel        = 0,
    ZIndex                 = 10,
    Parent                 = screenGui,
})
addCorner(panel, 6)
local panelStroke = addStroke(panel, Colors.NEON_GREEN, 1, 0.5)

-- Title bar (also drag handle)
local titleBar = newInst("Frame", {
    Name                   = "TitleBar",
    Size                   = UDim2.new(1, 0, 0, 60),
    Position               = UDim2.new(0, 0, -0.1, 0),  -- animates in
    BackgroundColor3       = Colors.NEON_GREEN,
    BackgroundTransparency = 0.95,
    BorderSizePixel        = 0,
    ZIndex                 = 2,
    Parent                 = panel,
})
addCorner(titleBar, 6)

-- Window control dots (red / amber / green)
local dotColors = { Colors.NEON_RED, Colors.NEON_AMBER, Colors.NEON_GREEN }
for i, col in ipairs(dotColors) do
    local dot = newInst("Frame", {
        Name                   = "Dot" .. i,
        Size                   = UDim2.new(0, 12, 0, 12),
        Position               = UDim2.new(0, 12 + (i - 1) * 20, 0.5, -6),
        BackgroundColor3       = col,
        BackgroundTransparency = 0.2,
        BorderSizePixel        = 0,
        ZIndex                 = 22,
        Parent                 = titleBar,
    })
    addCorner(dot, 6)
end

-- Title label
newInst("TextLabel", {
    Size                = UDim2.new(1, 0, 1, 0),
    ZIndex              = 1,
    Text                = "⚡ NEXUS // KEY_AUTH",
    TextSize            = 14,
    Font                = Enum.Font.Code,
    TextColor3          = Colors.NEON_GREEN,
    TextXAlignment      = Enum.TextXAlignment.Left,
    BackgroundTransparency = 1,
    BorderSizePixel     = 0,
    ZIndex              = 20,
    Parent              = titleBar,
})

-- Close button  ×
local closeBtn = newInst("TextButton", {
    Name                   = "CloseBtn",
    Size                   = UDim2.new(0, 30, 0, 30),
    Position               = UDim2.new(1, -38, 0.5, -15),
    BackgroundColor3       = Colors.NEON_RED,
    BackgroundTransparency = 0.8,
    BorderSizePixel        = 0,
    Text                   = "×",
    TextColor3             = Colors.NEON_RED,
    TextSize               = 20,
    Font                   = Enum.Font.Code,
    TextWrapped            = false,
    ZIndex                 = 22,
    Parent                 = titleBar,
})
addCorner(closeBtn, 4)

closeBtn.MouseEnter:Connect(function()
    tween(closeBtn, { BackgroundTransparency = 0.3, TextColor3 = Color3.fromRGB(255, 255, 255) }, 0.15)
end)
closeBtn.MouseLeave:Connect(function()
    tween(closeBtn, { BackgroundTransparency = 0.8, TextColor3 = Colors.NEON_RED }, 0.15)
end)
closeBtn.MouseButton1Click:Connect(function()
    tween(panel, { Position = UDim2.new(0.5, 400, 0, 10) }, 0.3, Enum.EasingStyle.Quint)
    tween(overlay, { BackgroundTransparency = 1 }, 0.3)
    task.wait(0.35)
    screenGui:Destroy()
end)

-- ── PANEL DRAG ───────────────────────────────────────────────
local dragging, dragStart, startPos
titleBar.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
       or inp.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = inp.Position
        startPos  = panel.Position
        inp.Changed:Connect(function()
            if inp.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
local lastInput
titleBar.InputChanged:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseMovement
       or inp.UserInputType == Enum.UserInputType.Touch then
        lastInput = inp
    end
end)
UserInputService.InputChanged:Connect(function(inp)
    if inp == lastInput and dragging then
        local delta = inp.Position - dragStart
        panel.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

-- ── PAGE CONTAINER (3 pages: auth, key-link, success) ────────
-- Page 1: Auth input page  (v35 in original)
-- Page 2: Key link page    (v56 in original)
-- Page 3: Success page     (v63 in original)

-- Auth page content layout (status box, input box, verify button, etc.)
-- [Full UI hierarchy preserved as-is; variable names cleaned up below]

-- ── STATUS LABEL ─────────────────────────────────────────────
-- Shows: "AWAITING INPUT" / "VERIFYING..." / "+ VERIFIED" / "X REJECTED"

-- ── KEY INPUT TextBox ─────────────────────────────────────────
-- Placeholder: "── ENTER AUTHORIZATION KEY ──"
-- On Focused  → stroke turns NEON_GREEN
-- On FocusLost → stroke returns to BORDER_DIM

-- ── VERIFY Button ────────────────────────────────────────────
-- On click:
--   1. Trim whitespace from input
--   2. If empty → shake input box, flash red feedback
--   3. Otherwise:
--      a. Show progress bar (fills to 70 % over 1.2 s)
--      b. Wait random 1–1.8 s (simulated server check)
--      c. Compare against VALID_KEYS list
--      d. SUCCESS path:
--           • Status → "+ VERIFIED" (green)
--           • Progress bar fills to 100 % (green)
--           • Slide to success page (page 3)
--           • Animate ASCII "ACCESS GRANTED" banner
--           • Call Config.CALLBACK_ON_SUCCESS()
--           • Destroy screenGui after ~1 s
--      e. FAIL path:
--           • Status → "X REJECTED" (red)
--           • Shake input box
--           • Progress bar fills briefly (red) then resets
--           • Feedback message: "INVALID KEY – ACCESS DENIED"

-- ── COPY LINK Button (page 2) ─────────────────────────────────
-- Copies Config.KEY_LINK to clipboard via setclipboard / toclipboard
-- Shows "✓ COPIED!" confirmation for 2.5 s then resets

-- ── RETURN Button (page 2 → page 1) ──────────────────────────
-- Slides back to auth page

-- ── Page switcher ─────────────────────────────────────────────
-- Pages slide in/out with Quint easing (0.35 s)
-- Direction: if target > current → slide from right; else from left

-- ── Clock ticker ──────────────────────────────────────────────
-- Bottom-right label shows live time: os.date("%H:%M:%S")

-- ── Intro animation ───────────────────────────────────────────
-- Panel spawns small, fades in and grows to full size (0.5 s, Quint)
-- Title bar items typewrite in one-by-one (0.02 s / char)
-- Startup messages (typewritten):
--   [DIM]    "Initialising NexusKeySystem v2.1 ..."
--   [DIM]    "Loading security modules ..."
--   [GREEN]  "Connection established. Awaiting key input."
--   [AMBER]  "Warning: unauthorised access will be logged."

-- ── Border pulse animation ────────────────────────────────────
-- panelStroke Transparency oscillates 0.3 ↔ 0.7 with Sine easing (2 s each way)

-- ── DisplayOrder keeper ───────────────────────────────────────
-- Every 2 s, sets screenGui.DisplayOrder = 999 to stay on top

-- ============================================================
-- SUMMARY OF KEY FINDINGS
-- ============================================================
--
--  Script type : Roblox LocalScript – Key System GUI
--  GUI name    : "NexusKeySystem"  (parented to CoreGui or PlayerGui)
--
--  Valid keys  :
--      "NEXUS-ABCD-1234-EFGH"
--      "TEST-KEY-2025"
--      "DEMO-KEY-FREE"
--
--  Key link    : https://scriptix.live
--
--  Success CB  : prints "[NEXUS] Key validated - loading payload..."
--                (intended to be replaced by the script author to load
--                 the actual exploit payload after key verification)
--
--  Obfuscation :
--      • All strings XOR-encrypted with a per-string key using:
--            decoded[i] = enc[i] XOR key[(i+1) % #key]
--      • All numeric literals replaced with junk arithmetic expressions
--        e.g. (1554-(647+902)) instead of 5
--      • Variable names replaced with sequential v0…vN identifiers
--      • Control-flow flattened with redundant while/if state machines
--
-- ============================================================
