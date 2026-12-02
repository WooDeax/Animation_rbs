--[[
Mobile Animation Editor v1.6
Studio-style UI refresh for a cleaner, touch-friendly animation workflow.
- Clear hierarchy: character preview, grouped transport/edit controls, docked timeline
- Responsive layout for portrait phones and short landscape screens
- Restrained neutral palette, quieter utility actions, clearer labels and spacing
- Original recording, playback, interpolation, history, trimming and export logic retained
- Export format remains MobileAnimationEditorV3 for compatibility
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("MobileAnimationEditor")
if oldGui then
oldGui:Destroy()
end
local IO = {
writefile  = (typeof(writefile) == "function") and writefile or nil,
appendfile = (typeof(appendfile) == "function") and appendfile or nil,
delfile    = (typeof(delfile) == "function") and delfile or nil,
makefolder = (typeof(makefolder) == "function") and makefolder or nil,
isfolder   = (typeof(isfolder) == "function") and isfolder or nil,
isfile     = (typeof(isfile) == "function") and isfile or nil,
}
local EXPORT_FOLDER = "Module Animation Editor"
local C = {
    bg      = Color3.fromRGB(20, 21, 24),
    panel   = Color3.fromRGB(29, 31, 35),
    panel2  = Color3.fromRGB(39, 42, 47),
    border  = Color3.fromRGB(57, 61, 68),
    text    = Color3.fromRGB(235, 237, 240),
    muted   = Color3.fromRGB(151, 156, 164),
    blue    = Color3.fromRGB(87, 133, 216),
    green   = Color3.fromRGB(91, 166, 130),
    red     = Color3.fromRGB(181, 79, 78),
    orange  = Color3.fromRGB(172, 125, 83),
    yellow  = Color3.fromRGB(207, 174, 103),
    gray    = Color3.fromRGB(174, 179, 187),
    darkBg  = Color3.fromRGB(17, 18, 21),
}

local connections = {}
local function trackConn(conn)
    table.insert(connections, conn)
    return conn
end

local function make(className, parent, props)
    local inst = Instance.new(className)
    for k, v in pairs(props or {}) do
        inst[k] = v
    end
    inst.Parent = parent
    return inst
end

local function round(inst, radius)
    return make("UICorner", inst, { CornerRadius = UDim.new(0, radius or 5) })
end

local function outline(inst, color, transparency)
    return make("UIStroke", inst, {
        Color = color or C.border,
        Thickness = 1,
        Transparency = transparency or 0.25,
    })
end

local function pad(inst, top, bottom, left, right)
    return make("UIPadding", inst, {
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or top or 0),
        PaddingLeft = UDim.new(0, left or top or 0),
        PaddingRight = UDim.new(0, right or left or top or 0),
    })
end

local function makeLabel(parent, text, size, fontSize, color, alignX)
    return make("TextLabel", parent, {
        BackgroundTransparency = 1,
        Size = size,
        Font = Enum.Font.GothamMedium,
        Text = text,
        TextSize = fontSize or 11,
        TextColor3 = color or C.text,
        TextXAlignment = alignX or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
end

local function makeButton(parent, text, size, color, fontSize)
    local btn = make("TextButton", parent, {
        Size = size,
        BackgroundColor3 = color or C.panel2,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = Enum.Font.GothamMedium,
        Text = text,
        TextSize = fontSize or 10,
        TextColor3 = C.text,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    round(btn, 4)
    return btn
end

local function clampFrameToScreen(frame, targetX, targetY)
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
    local insetTopLeft, insetBottomRight = GuiService:GetGuiInset()
    local absSize = frame.AbsoluteSize
    local anchor = frame.AnchorPoint

    local minX = absSize.X * anchor.X + insetTopLeft.X + 4
    local maxX = math.max(minX, vp.X - absSize.X * (1 - anchor.X) - insetBottomRight.X - 4)
    local minY = absSize.Y * anchor.Y + insetTopLeft.Y + 4
    local maxY = math.max(minY, vp.Y - absSize.Y * (1 - anchor.Y) - insetBottomRight.Y - 4)

    return UDim2.fromOffset(
        math.clamp(targetX, minX, maxX),
        math.clamp(targetY, minY, maxY)
    )
end

local function makeDraggable(handle, target, onTap)
    local dragging = false
    local moved = false
    local dragInput = nil
    local dragStart = Vector2.zero
    local startPos = UDim2.new()

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragInput = input
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = target.Position
        end
    end)

    trackConn(UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        local isSameTouch = (input.UserInputType == Enum.UserInputType.Touch and input == dragInput)
        local isMouse = (input.UserInputType == Enum.UserInputType.MouseMovement)
        if not isSameTouch and not isMouse then return end

        local current = Vector2.new(input.Position.X, input.Position.Y)
        local delta = current - dragStart
        if not moved and delta.Magnitude > 6 then
            moved = true
        end
        if moved then
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
            local baseX = startPos.X.Scale * vp.X + startPos.X.Offset
            local baseY = startPos.Y.Scale * vp.Y + startPos.Y.Offset
            target.Position = clampFrameToScreen(target, baseX + delta.X, baseY + delta.Y)
        end
    end))

    trackConn(UserInputService.InputEnded:Connect(function(input)
        if not dragging then return end
        if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
            dragInput = nil
            if not moved and onTap then
                onTap()
            end
        end
    end))
end

-- UI Construction: a quiet studio layout with a clear preview / controls / timeline hierarchy.
local gui = make("ScreenGui", playerGui, {
    Name = "MobileAnimationEditor",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local function getExpandedSize()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
    local w = math.clamp(math.floor(vp.X * 0.92), 320, 620)
    local h = math.clamp(math.floor(vp.Y * 0.80), 390, 620)
    if vp.X < 336 then w = vp.X - 16 end
    if vp.Y < 430 then h = vp.Y - 12 end
    return UDim2.fromOffset(w, h)
end

local MINI_SIZE = UDim2.fromOffset(238, 38)
local expandedSize = getExpandedSize()
local launcher = makeButton(gui, "Anim", UDim2.fromOffset(62, 30), C.panel, 10)
launcher.Name = "Launcher"
launcher.Position = UDim2.new(1, -74, 0, 56)
launcher.ZIndex = 20
launcher.TextColor3 = C.blue

local main = make("Frame", gui, {
    Name = "Editor",
    Size = expandedSize,
    Position = UDim2.new(0.5, -expandedSize.X.Offset / 2, 0.5, -expandedSize.Y.Offset / 2),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
})
round(main, 8)
outline(main, C.border, 0.12)

local header = make("Frame", main, {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    BackgroundTransparency = 1,
    Active = true,
})

local dragArea = make("Frame", header, {
    Name = "DragArea",
    Size = UDim2.new(1, -72, 1, 0),
    BackgroundTransparency = 1,
    Active = true,
})
pad(dragArea, 0, 0, 12, 8)

local titleLabel = makeLabel(dragArea, "Animation", UDim2.new(0.43, 0, 1, 0), 13, C.text)
titleLabel.Font = Enum.Font.GothamBold

local rigBadge = makeLabel(dragArea, "No rig", UDim2.new(0.57, 0, 1, 0), 9, C.muted, Enum.TextXAlignment.Right)
rigBadge.Position = UDim2.new(0.43, 0, 0, 0)

local miniControls = make("Frame", header, {
    Name = "MiniControls",
    Position = UDim2.fromOffset(82, 5),
    Size = UDim2.fromOffset(84, 28),
    BackgroundTransparency = 1,
    Visible = false,
})
make("UIListLayout", miniControls, {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 4),
})
local miniRecBtn = makeButton(miniControls, "REC", UDim2.fromOffset(42, 26), C.red, 8)
local miniStopBtn = makeButton(miniControls, "STOP", UDim2.fromOffset(34, 26), C.panel2, 8)

local headerBtns = make("Frame", header, {
    Position = UDim2.new(1, -68, 0, 6),
    Size = UDim2.fromOffset(62, 26),
    BackgroundTransparency = 1,
})
make("UIListLayout", headerBtns, {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 4),
})
local minBtn = makeButton(headerBtns, "–", UDim2.fromOffset(28, 26), C.panel2, 14)
local closeBtn = makeButton(headerBtns, "×", UDim2.fromOffset(28, 26), C.panel2, 15)
closeBtn.TextColor3 = C.muted

local body = make("Frame", main, {
    Name = "Body",
    Position = UDim2.fromOffset(0, 38),
    Size = UDim2.new(1, 0, 1, -38),
    BackgroundTransparency = 1,
})
pad(body, 8, 8, 8, 8)
make("UIListLayout", body, {
    FillDirection = Enum.FillDirection.Vertical,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 8),
})

local cam = workspace.CurrentCamera
local screenSize = cam and cam.ViewportSize or Vector2.new(800, 600)
local compactLandscape = screenSize.Y < 500 and screenSize.X > screenSize.Y
local smallLayout = screenSize.Y < 600
local timelineHeight = smallLayout and 112 or 132
local verySmallLayout = screenSize.Y < 490
local rowHeight = verySmallLayout and 19 or (smallLayout and 21 or 27)
local controlGap = verySmallLayout and 2 or (smallLayout and 3 or 4)
local actionFontSize = smallLayout and 9 or 10

-- Stage / preview area.
local topSection = make("Frame", body, {
    Name = "TopSection",
    Size = UDim2.new(1, -16, 1, -(timelineHeight + 24)),
    BackgroundTransparency = 1,
    LayoutOrder = 1,
})

local viewport = make("ViewportFrame", topSection, {
    Name = "PreviewViewport",
    Size = compactLandscape and UDim2.new(0.42, -6, 1, 0) or UDim2.new(1, 0, 0.60, -3),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = Color3.fromRGB(31, 34, 38),
    BorderSizePixel = 0,
    Ambient = Color3.fromRGB(205, 209, 215),
    LightColor = Color3.fromRGB(255, 250, 243),
    LightDirection = Vector3.new(0.4, -0.8, 1),
    Active = true,
})
round(viewport, 5)

local vpHint = makeLabel(viewport, "Preview · drag to rotate", UDim2.fromOffset(150, 18), 9, C.muted)
vpHint.Position = UDim2.fromOffset(10, 7)

-- Manual camera zoom controls. Keep the buttons in a sibling overlay above
-- the ViewportFrame: some clients do not display interactive GuiObjects
-- parented directly to a ViewportFrame.
viewport.ZIndex = 1
local zoomOverlay = make("Frame", topSection, {
    Name = "ZoomOverlay",
    Position = viewport.Position,
    Size = viewport.Size,
    BackgroundTransparency = 1,
    Active = false,
    ZIndex = 20,
})
local zoomControls = make("Frame", zoomOverlay, {
    Name = "ZoomControls",
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -8, 1, -8),
    Size = UDim2.fromOffset(40, 72),
    BackgroundTransparency = 1,
    ZIndex = 21,
})
make("UIListLayout", zoomControls, {
    FillDirection = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 4),
})
local zoomInBtn = makeButton(zoomControls, "+", UDim2.fromOffset(36, 34), C.panel2, 20)
zoomInBtn.ZIndex = 22
local zoomOutBtn = makeButton(zoomControls, "−", UDim2.fromOffset(36, 34), C.panel2, 20)
zoomOutBtn.ZIndex = 22
local function syncZoomOverlay()
    zoomOverlay.Position = viewport.Position
    zoomOverlay.Size = viewport.Size
end
viewport:GetPropertyChangedSignal("Position"):Connect(syncZoomOverlay)
viewport:GetPropertyChangedSignal("Size"):Connect(syncZoomOverlay)

local camera = make("Camera", viewport, { FieldOfView = 45 })
viewport.CurrentCamera = camera
local world = make("WorldModel", viewport, { Name = "PreviewWorld" })

local controlsCol = make("Frame", topSection, {
    Name = "Controls",
    Position = compactLandscape and UDim2.new(0.42, 6, 0, 0) or UDim2.new(0, 0, 0.62, 0),
    Size = compactLandscape and UDim2.new(0.58, -6, 1, 0) or UDim2.new(1, 0, 0.38, 0),
    BackgroundTransparency = 1,
})
make("UIListLayout", controlsCol, {
    FillDirection = Enum.FillDirection.Vertical,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, controlGap),
})

local function makeRow(order, height)
    local row = make("Frame", controlsCol, {
        Size = UDim2.new(1, 0, 0, height or rowHeight),
        BackgroundTransparency = 1,
        LayoutOrder = order,
    })
    make("UIListLayout", row, {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
    })
    return row
end

-- Transport: one visual group, with recording as the only warm, high-attention action.
local row1 = makeRow(1, rowHeight)
local fpsBtn = makeButton(row1, "30 fps", UDim2.new(1/6, -4, 1, 0), C.panel2, actionFontSize)
local recordBtn = makeButton(row1, "Record", UDim2.new(1/6, -4, 1, 0), C.red, actionFontSize)
local stopBtn = makeButton(row1, "Stop", UDim2.new(1/6, -4, 1, 0), C.panel2, actionFontSize)
local playBtn = makeButton(row1, "Play", UDim2.new(1/6, -4, 1, 0), C.blue, actionFontSize)
local pauseBtn = makeButton(row1, "Pause", UDim2.new(1/6, -4, 1, 0), C.panel2, actionFontSize)
local resetBtn = makeButton(row1, "Reset", UDim2.new(1/6, -4, 1, 0), C.panel2, actionFontSize)

-- Editing actions: consistent neutral buttons; destructive actions use restrained red text.
local row2 = makeRow(2, rowHeight)
local undoBtn = makeButton(row2, "Undo", UDim2.new(0.25, -4, 1, 0), C.panel2, actionFontSize)
local redoBtn = makeButton(row2, "Redo", UDim2.new(0.25, -4, 1, 0), C.panel2, actionFontSize)
local deleteBtn = makeButton(row2, "Delete key", UDim2.new(0.25, -4, 1, 0), C.panel2, actionFontSize)
local clearAllBtn = makeButton(row2, "Clear", UDim2.new(0.25, -4, 1, 0), C.panel2, actionFontSize)
deleteBtn.TextColor3 = Color3.fromRGB(211, 133, 130)
clearAllBtn.TextColor3 = Color3.fromRGB(211, 133, 130)

local row3 = makeRow(3, rowHeight)
local trimBeforeBtn = makeButton(row3, "< Del", UDim2.new(1/3, -4, 1, 0), C.panel2, actionFontSize)
local trimAfterBtn = makeButton(row3, "Del >", UDim2.new(1/3, -4, 1, 0), C.panel2, actionFontSize)
local exportBtn = makeButton(row3, "Export", UDim2.new(1/3, -4, 1, 0), C.panel2, actionFontSize)
trimBeforeBtn.TextColor3 = C.muted
trimAfterBtn.TextColor3 = C.muted
exportBtn.TextColor3 = C.blue

local statusLabel = makeLabel(controlsCol, "Ready · record to capture", UDim2.new(1, 0, 0, verySmallLayout and 11 or (smallLayout and 13 or 16)), 9, C.muted)
statusLabel.LayoutOrder = 4

-- Timeline: a separate dock, visually quieter than the stage and transport.
local timelineBox = make("Frame", body, {
    Name = "TimelineBox",
    Size = UDim2.new(1, -16, 0, timelineHeight),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    LayoutOrder = 2,
})
round(timelineBox, 5)
pad(timelineBox, smallLayout and 4 or 5, smallLayout and 4 or 5, 6, 6)
make("UIListLayout", timelineBox, {
    FillDirection = Enum.FillDirection.Vertical,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, smallLayout and 3 or 4),
})

local tlHeader = make("Frame", timelineBox, {
    Size = UDim2.new(1, -12, 0, 19),
    BackgroundTransparency = 1,
    LayoutOrder = 1,
})
local tlTitle = makeLabel(tlHeader, "No frames · 0.00s", UDim2.new(1, -60, 1, 0), 10, C.text)
tlTitle.Font = Enum.Font.GothamMedium

local stepBtns = make("Frame", tlHeader, {
    Position = UDim2.new(1, -56, 0, 0),
    Size = UDim2.fromOffset(56, 19),
    BackgroundTransparency = 1,
})
make("UIListLayout", stepBtns, {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    Padding = UDim.new(0, 4),
})
local prevFrameBtn = makeButton(stepBtns, "‹", UDim2.fromOffset(26, 19), C.panel2, 13)
local nextFrameBtn = makeButton(stepBtns, "›", UDim2.fromOffset(26, 19), C.panel2, 13)

local scrubTrack = make("Frame", timelineBox, {
    Name = "ScrubberTrack",
    Size = UDim2.new(1, -12, 0, smallLayout and 13 or 14),
    BackgroundColor3 = C.darkBg,
    BorderSizePixel = 0,
    Active = true,
    LayoutOrder = 2,
})
round(scrubTrack, 3)

local scrubFill = make("Frame", scrubTrack, {
    Size = UDim2.new(0, 0, 1, 0),
    BackgroundColor3 = C.blue,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
})
round(scrubFill, 3)

local scrubKnob = make("Frame", scrubTrack, {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0, 6, 0.5, 0),
    Size = UDim2.fromOffset(10, 17),
    BackgroundColor3 = C.text,
    BorderSizePixel = 0,
})
round(scrubKnob, 3)

local frameStrip = make("ScrollingFrame", timelineBox, {
    Name = "FrameStrip",
    Size = UDim2.new(1, -12, 0, smallLayout and 34 or 42),
    BackgroundColor3 = C.darkBg,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = C.muted,
    ScrollingDirection = Enum.ScrollingDirection.X,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.None,
    LayoutOrder = 3,
})
round(frameStrip, 3)

local POOL_SIZE = 24
local COL_WIDTH = 32
local framePool = {}
local slotToFrame = {}

for i = 1, POOL_SIZE do
    local cell = make("TextButton", frameStrip, {
        Size = UDim2.fromOffset(COL_WIDTH - 4, smallLayout and 26 or 32),
        Position = UDim2.fromOffset(0, 3),
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium,
        Text = "",
        TextSize = 9,
        TextColor3 = C.text,
        Visible = false,
        AutoButtonColor = false,
    })
    round(cell, 3)
    framePool[i] = cell
    slotToFrame[i] = nil
end

-- Export panel: a focused modal, not a second dashboard.
local exportPanel = make("Frame", main, {
    Name = "ExportPanel",
    Position = UDim2.fromOffset(6, 44),
    Size = UDim2.new(1, -12, 1, -50),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 30,
    Active = true,
})
round(exportPanel, 6)
outline(exportPanel, C.border, 0.15)

local expHeader = make("Frame", exportPanel, {
    Size = UDim2.new(1, 0, 0, 32),
    BackgroundTransparency = 1,
    ZIndex = 31,
})
local expTitle = makeLabel(expHeader, "Export animation", UDim2.new(1, -40, 1, 0), 12, C.text)
expTitle.Position = UDim2.fromOffset(10, 0)
expTitle.Font = Enum.Font.GothamBold
expTitle.ZIndex = 31

local exportCloseBtn = makeButton(expHeader, "×", UDim2.fromOffset(26, 24), C.panel2, 15)
exportCloseBtn.Position = UDim2.new(1, -32, 0, 4)
exportCloseBtn.ZIndex = 32
exportCloseBtn.TextColor3 = C.muted

local expActions = make("Frame", exportPanel, {
    Position = UDim2.fromOffset(8, 36),
    Size = UDim2.new(1, -16, 0, 30),
    BackgroundTransparency = 1,
    ZIndex = 31,
})
make("UIListLayout", expActions, {
    FillDirection = Enum.FillDirection.Horizontal,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 6),
})

local exportFileBtn = makeButton(expActions, "Save .RBXMX", UDim2.new(0.5, -3, 1, 0), C.blue, 10)
exportFileBtn.LayoutOrder = 1
exportFileBtn.ZIndex = 32

local exportCopyBtn = makeButton(expActions, "Copy", UDim2.new(0.5, -3, 1, 0), C.panel2, 10)
exportCopyBtn.LayoutOrder = 2
exportCopyBtn.ZIndex = 32

local expStatusLabel = makeLabel(exportPanel, "Choose how to export this animation", UDim2.new(1, -16, 0, 18), 9, C.muted)
expStatusLabel.Position = UDim2.fromOffset(8, 70)
expStatusLabel.ZIndex = 31

local exportScroll = make("ScrollingFrame", exportPanel, {
    Position = UDim2.fromOffset(6, 92),
    Size = UDim2.new(1, -12, 1, -98),
    BackgroundColor3 = C.darkBg,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = C.muted,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ZIndex = 31,
})
round(exportScroll, 4)

local exportText = make("TextBox", exportScroll, {
    Size = UDim2.new(1, -12, 0, 80),
    Position = UDim2.fromOffset(6, 6),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1,
    ClearTextOnFocus = false,
    MultiLine = true,
    TextEditable = false,
    Text = "",
    TextColor3 = C.text,
    TextSize = 10,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true,
    ZIndex = 32,
})

-- Editor State
local fpsValues = { 15, 24, 30, 60, 120 }
local fpsIndex = 3
local selectedFPS = fpsValues[fpsIndex]
local rigType = "Unknown"
local previewModel = nil
local previewRoot = nil
local previewJoints = {}
local sourceJoints = {}
local jointNames = {}
local previewCenter = Vector3.new(0, 0, 0)
local previewTargetOffset = Vector3.zero
local previewBoundsSize = Vector3.new(4, 6, 2)
local previewDistance = 6.5
local cameraFitDistance = 6.5
local cameraZoom = 1
local MIN_CAMERA_ZOOM = 0.45
local MAX_CAMERA_ZOOM = 3.5
local camYaw = 0
local camPitch = 0.12
local frames = {}
local selectedFrame = 1
local isRecording = false
local isPlaying = false
local isMinimized = false
local isExportingFile = false
local shuttingDown = false
local exportThread = nil
local activeExportPath = nil
local recordConn = nil
local playConn = nil
local recordStart = 0
local accumulator = 0
local initialRoot = nil
local playbackPosition = 0
local playStart = 0
local playOffset = 0
local undoStack, redoStack = {}, {}
local MAX_HISTORY = 25
local MAX_FRAMES = 4000
local PREVIEW_FRAME_LIMIT = 12
local function statusText(text, col)
statusLabel.Text = text
statusLabel.TextColor3 = col or C.muted
end
local function exportStatus(text, col)
expStatusLabel.Text = text
expStatusLabel.TextColor3 = col or C.muted
end
-- Camera fitting uses the complete model bounds and the ViewportFrame aspect ratio.
local function updateViewportCamera()
local targetPos = previewCenter
if previewRoot and previewRoot.Parent then
    targetPos = previewRoot.CFrame:PointToWorldSpace(previewTargetOffset)
end
local rot = CFrame.Angles(0, camYaw, 0) * CFrame.Angles(camPitch, 0, 0)
local offset = rot:VectorToWorldSpace(Vector3.new(0, 0, -previewDistance))
camera.CFrame = CFrame.lookAt(targetPos + offset, targetPos)
end

local function fitPreviewCamera()
local size = viewport.AbsoluteSize
local aspect = (size.Y > 1) and (size.X / size.Y) or 1
aspect = math.max(aspect, 0.1)
local halfVerticalFov = math.rad(camera.FieldOfView) * 0.5
local halfHorizontalFov = math.atan(math.tan(halfVerticalFov) * aspect)
local limitingHalfFov = math.max(0.035, math.min(halfVerticalFov, halfHorizontalFov))
local radius = math.max(previewBoundsSize.Magnitude * 0.5, 0.5)
cameraFitDistance = math.max(2.5, (radius / math.sin(limitingHalfFov)) * 1.12)
previewDistance = cameraFitDistance * cameraZoom
updateViewportCamera()
end

local function setCameraZoom(value)
    cameraZoom = math.clamp(value, MIN_CAMERA_ZOOM, MAX_CAMERA_ZOOM)
    previewDistance = cameraFitDistance * cameraZoom
    updateViewportCamera()
end

viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
if previewModel and previewModel.Parent then
    fitPreviewCamera()
end
end)

local function detectRig(character)
local hum = character:FindFirstChildOfClass("Humanoid")
if hum and hum.RigType == Enum.HumanoidRigType.R6 then return "R6" end
if hum and hum.RigType == Enum.HumanoidRigType.R15 then return "R15" end
if character:FindFirstChild("UpperTorso") or character:FindFirstChild("LowerTorso") then return "R15" end
if character:FindFirstChild("Torso") then return "R6" end
return "Custom"
end

local function isJoint(inst)
return inst:IsA("Motor6D") or inst:IsA("AnimationConstraint")
end

local function jointKey(j)
local parentName = (j.Parent and j.Parent.Name) or "?"
local part0, part1 = "", ""
pcall(function() if j.Part0 then part0 = j.Part0.Name end end)
pcall(function() if j.Part1 then part1 = j.Part1.Name end end)
return parentName .. "/" .. j.Name .. "/" .. part0 .. "/" .. part1
end

local function clearPreview()
if previewModel then
    previewModel:Destroy()
end
previewModel = nil
previewRoot = nil
previewJoints = {}
sourceJoints = {}
jointNames = {}
previewCenter = Vector3.zero
previewTargetOffset = Vector3.zero
previewBoundsSize = Vector3.new(4, 6, 2)
end

local function cloneCharacterWithoutOmittingDescendants(character)
-- Temporarily make every descendant archivable so Clone() does not silently
-- omit accessories, layered clothing, tools, scripts, or custom model pieces.
local originalArchivable = {}
local function makeArchivable(inst)
    local ok, previous = pcall(function() return inst.Archivable end)
    if ok then
        table.insert(originalArchivable, { Instance = inst, Value = previous })
        pcall(function() inst.Archivable = true end)
    end
end

makeArchivable(character)
for _, descendant in ipairs(character:GetDescendants()) do
    makeArchivable(descendant)
end

local ok, cloned = pcall(function()
    return character:Clone()
end)

for i = #originalArchivable, 1, -1 do
    local entry = originalArchivable[i]
    pcall(function()
        if entry.Instance then
            entry.Instance.Archivable = entry.Value
        end
    end)
end

if not ok then
    return nil
end
return cloned
end

local function buildPreview()
local character = player.Character
if not character then return false, "Character not loaded" end
local hum = character:FindFirstChildOfClass("Humanoid")
if not hum then return false, "Character has no Humanoid" end
rigType = detectRig(character)

local clone = cloneCharacterWithoutOmittingDescendants(character)
if not clone then
    return false, "Failed to clone full character model"
end

clone.Name = "AnimationPreview_" .. rigType

-- Keep every descendant in the preview. Scripts remain present but are disabled
-- on the clone so copied character logic cannot run from the UI preview.
for _, descendant in ipairs(clone:GetDescendants()) do
    if descendant:IsA("Script") or descendant:IsA("LocalScript") then
        pcall(function() descendant.Disabled = true end)
    elseif descendant:IsA("BasePart") then
        descendant.CanCollide = false
        descendant.CanTouch = false
        descendant.CanQuery = false
        descendant.Massless = true
    end
end

local root = clone:FindFirstChild("HumanoidRootPart") or clone.PrimaryPart
if not root or not root:IsA("BasePart") then
    clone:Destroy()
    return false, "No HumanoidRootPart found"
end

for _, descendant in ipairs(clone:GetDescendants()) do
    if descendant:IsA("BasePart") then
        descendant.Anchored = (descendant == root)
    end
end

local previewHum = clone:FindFirstChildOfClass("Humanoid")
if previewHum then
    previewHum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    previewHum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
end

clone.Parent = world
previewModel = clone
previewRoot = root
clone:PivotTo(CFrame.new(0, 0, 0))

local boxCF, boxSize = clone:GetBoundingBox()
previewCenter = boxCF.Position
previewBoundsSize = boxSize
previewTargetOffset = root.CFrame:PointToObjectSpace(previewCenter)
cameraZoom = 1
camYaw = 0
camPitch = 0.12
fitPreviewCamera()

for _, descendant in ipairs(clone:GetDescendants()) do
    if isJoint(descendant) then
        local key = jointKey(descendant)
        if not previewJoints[key] then
            previewJoints[key] = descendant
            table.insert(jointNames, key)
        end
    end
end

table.sort(jointNames)
rigBadge.Text = rigType .. " · " .. #jointNames .. "J"
rigBadge.TextColor3 = C.green
return true
end
local function cloneFrames(src)
local out = table.create(#src)
for i, f in ipairs(src) do
local j = {}
for k, v in pairs(f.Joints) do
j[k] = v
end
out[i] = { Time = f.Time, Root = f.Root, Joints = j }
end
return out
end
local function updateHistoryButtons()
local hasUndo = #undoStack > 0
local hasRedo = #redoStack > 0
undoBtn.BackgroundTransparency = hasUndo and 0 or 0.45
undoBtn.TextColor3 = hasUndo and C.text or C.muted
redoBtn.BackgroundTransparency = hasRedo and 0 or 0.45
redoBtn.TextColor3 = hasRedo and C.text or C.muted
end
local function pushUndo()
table.insert(undoStack, cloneFrames(frames))
if #undoStack > MAX_HISTORY then
table.remove(undoStack, 1)
end
table.clear(redoStack)
updateHistoryButtons()
end
local function applyPose(rootCF, joints)
if not previewModel or not previewRoot then return end
previewModel:PivotTo(CFrame.new(0, 0, 0) * (rootCF or CFrame.identity))
for key, j in pairs(previewJoints) do
local value = joints and joints[key]
if j.Parent then
pcall(function()
j.Transform = value or CFrame.identity
end)
end
end
updateViewportCamera()
end
local function applyFrame(i)
local f = frames[i]
if f then
applyPose(f.Root, f.Joints)
else
applyPose(CFrame.identity, nil)
end
end
local function findSource()
local char = player.Character
if not char then return nil, nil, "Character unavailable" end
local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
if not root then return nil, nil, "HumanoidRootPart unavailable" end
local found = {}
for _, d in ipairs(char:GetDescendants()) do
if isJoint(d) then
found[jointKey(d)] = d
end
end
if next(found) == nil then
return nil, nil, "No animation joints found"
end
return root, found
end
-- Virtualized Timeline Rendering
local function updateScrubberVisual()
local total = #frames
if total == 0 then
tlTitle.Text = "No frames · 0.00s"
scrubFill.Size = UDim2.new(0, 0, 1, 0)
scrubKnob.Position = UDim2.new(0, 6, 0.5, 0)
return
end
local idx = math.clamp(selectedFrame, 1, total)
local curTime = frames[idx] and frames[idx].Time or 0
local maxTime = frames[total] and frames[total].Time or 0
tlTitle.Text = string.format("Frame %d/%d · %.2fs / %.2fs", idx, total, curTime, maxTime)
local ratio = (total > 1) and ((idx - 1) / (total - 1)) or 0
scrubFill.Size = UDim2.new(ratio, 0, 1, 0)
local trackW = math.max(12, scrubTrack.AbsoluteSize.X)
local knobX = math.clamp(ratio * trackW, 6, trackW - 6)
scrubKnob.Position = UDim2.new(0, knobX, 0.5, 0)
end
local function updateVisibleStrip()
local total = #frames
local contentW = math.max(frameStrip.AbsoluteSize.X, total * COL_WIDTH + 8)
frameStrip.CanvasSize = UDim2.fromOffset(contentW, 0)
local scrollX = frameStrip.CanvasPosition.X
local firstIdx = math.max(1, math.floor(scrollX / COL_WIDTH) + 1)
for slot = 1, POOL_SIZE do
local cell = framePool[slot]
local frameIdx = firstIdx + slot - 1
if frameIdx <= total then
slotToFrame[slot] = frameIdx
cell.Position = UDim2.fromOffset((frameIdx - 1) * COL_WIDTH + 4, 4)
cell.Text = tostring(frameIdx)
cell.BackgroundColor3 = (frameIdx == selectedFrame) and C.blue or C.panel2
cell.Visible = true
else
slotToFrame[slot] = nil
cell.Visible = false
end
end
end
local function scrollToSelectedFrame()
if #frames == 0 then return end
local targetX = (selectedFrame - 1) * COL_WIDTH
local viewW = frameStrip.AbsoluteSize.X
local curX = frameStrip.CanvasPosition.X
if targetX < curX or targetX + COL_WIDTH > curX + viewW then
local centered = math.max(0, targetX - viewW * 0.4)
frameStrip.CanvasPosition = Vector2.new(centered, 0)
end
end
local function refreshTimeline(autoScroll)
updateScrubberVisual()
if autoScroll then
scrollToSelectedFrame()
end
updateVisibleStrip()
updateHistoryButtons()
end
-- Recording, Playback & Editing Logic
local function stopPlay()
isPlaying = false
if playConn then
playConn:Disconnect()
playConn = nil
end
end
local function selectFrame(idx, autoScroll)
if #frames == 0 then return end
stopPlay()
selectedFrame = math.clamp(idx, 1, #frames)
playbackPosition = frames[selectedFrame].Time
applyFrame(selectedFrame)
refreshTimeline(autoScroll)
end
local function stopRecord()
if not isRecording then return end
isRecording = false
if recordConn then
recordConn:Disconnect()
recordConn = nil
end
recordBtn.Text = "Record"
miniRecBtn.Text = "REC"
miniRecBtn.BackgroundColor3 = C.red
if #frames > 0 then
selectedFrame = 1
playbackPosition = frames[1].Time
applyFrame(1)
end
refreshTimeline(true)
statusText("Recorded: " .. #frames .. " frames (" .. selectedFPS .. " FPS)", C.green)
end
local function sample()
if #frames >= MAX_FRAMES then
stopRecord()
statusText("Safety limit (" .. MAX_FRAMES .. " frames) reached", C.yellow)
return
end
local char = player.Character
local root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
if not root or not initialRoot then return end
local pose = {}
for key, j in pairs(sourceJoints) do
if j.Parent then
local ok, value = pcall(function() return j.Transform end)
if ok and typeof(value) == "CFrame" then
pose[key] = value
end
end
end
local t = os.clock() - recordStart
table.insert(frames, {
Time = t,
Root = initialRoot:ToObjectSpace(root.CFrame),
Joints = pose,
})
selectedFrame = #frames
statusText(string.format("REC [%d FPS] · %d frames · %.2fs", selectedFPS, #frames, t), C.red)
tlTitle.Text = string.format("Recording · %d frames · %.2fs", #frames, t)
end
local function startRecord()
if shuttingDown or isRecording then return end
if not previewModel then
local ok, msg = buildPreview()
if not ok then
statusText(msg, C.red)
return
end
end
stopPlay()
local root, joints, msg = findSource()
if not root then
statusText(msg, C.red)
return
end
frames = {}
selectedFrame = 1
playbackPosition = 0
table.clear(undoStack)
table.clear(redoStack)
sourceJoints = joints
initialRoot = root.CFrame
recordStart = os.clock()
accumulator = 0
isRecording = true
recordBtn.Text = "Recording…"
miniRecBtn.Text = "..."
miniRecBtn.BackgroundColor3 = C.orange
sample()
recordConn = RunService.Heartbeat:Connect(function(dt)
if not isRecording then return end
if not player.Character or not player.Character.Parent then
stopRecord()
return
end
local interval = 1 / selectedFPS
accumulator += dt
if accumulator >= interval then
accumulator = accumulator % interval
sample()
end
end)
refreshTimeline(false)
end
local function findBracketIndex(t)
local lo, hi = 1, #frames - 1
while lo <= hi do
local mid = math.floor((lo + hi) * 0.5)
if frames[mid + 1].Time < t then
lo = mid + 1
elseif frames[mid].Time > t then
hi = mid - 1
else
return mid
end
end
return math.clamp(lo, 1, #frames - 1)
end
local function play()
if shuttingDown then return end
if isRecording then stopRecord() end
if #frames == 0 then
statusText("Record an animation first", C.red)
return
end
if #frames == 1 then
applyFrame(1)
statusText("Only 1 frame recorded", C.yellow)
return
end
stopPlay()
local maxTime = frames[#frames].Time
if playbackPosition >= maxTime - 0.001 or selectedFrame >= #frames then
selectedFrame = 1
playbackPosition = frames[1].Time
else
local idx = math.clamp(selectedFrame, 1, #frames)
if playbackPosition <= 0 then
playbackPosition = frames[idx].Time
end
end
playOffset = playbackPosition
playStart = os.clock()
isPlaying = true
playConn = RunService.PreRender:Connect(function()
if not isPlaying then return end
local t = playOffset + (os.clock() - playStart)
if t >= maxTime then
selectedFrame = #frames
playbackPosition = maxTime
applyFrame(#frames)
stopPlay()
refreshTimeline(true)
statusText("Playback finished", C.green)
return
end
playbackPosition = t
local idx = findBracketIndex(t)
local a, b = frames[idx], frames[idx + 1]
local span = math.max(b.Time - a.Time, 0.00001)
local alpha = math.clamp((t - a.Time) / span, 0, 1)
local rootCF = a.Root:Lerp(b.Root, alpha)
local joints = {}
for _, key in ipairs(jointNames) do
local ja = a.Joints[key] or CFrame.identity
local jb = b.Joints[key] or CFrame.identity
joints[key] = ja:Lerp(jb, alpha)
end
applyPose(rootCF, joints)
if selectedFrame ~= idx then
selectedFrame = idx
updateScrubberVisual()
updateVisibleStrip()
end
end)
statusText("Playing preview...", C.green)
end
local function deleteKey()
if #frames == 0 or not frames[selectedFrame] then
statusText("No keyframe selected", C.red)
return
end
stopPlay()
pushUndo()
table.remove(frames, selectedFrame)
selectedFrame = math.clamp(selectedFrame, 1, math.max(1, #frames))
if frames[selectedFrame] then
playbackPosition = frames[selectedFrame].Time
applyFrame(selectedFrame)
else
playbackPosition = 0
applyPose(CFrame.identity, nil)
end
refreshTimeline(true)
statusText("Keyframe deleted", C.yellow)
end
-- Delete all keyframes BEFORE the selected keyframe
local function deleteBeforeKey()
if #frames == 0 then
statusText("No keyframes to delete", C.red)
return
end
if selectedFrame <= 1 then
statusText("Nothing before frame 1", C.yellow)
return
end
stopPlay()
pushUndo()
local removedCount = selectedFrame - 1
local newFrames = table.create(#frames - removedCount)
local baseTime = frames[selectedFrame].Time
for i = selectedFrame, #frames do
local f = frames[i]
table.insert(newFrames, {
Time = math.max(0, f.Time - baseTime),
Root = f.Root,
Joints = f.Joints,
})
end
frames = newFrames
selectedFrame = 1
playbackPosition = 0
applyFrame(1)
refreshTimeline(true)
statusText("Deleted " .. removedCount .. " keys before", C.yellow)
end
-- Delete all keyframes AFTER the selected keyframe
local function deleteAfterKey()
if #frames == 0 then
statusText("No keyframes to delete", C.red)
return
end
if selectedFrame >= #frames then
statusText("Nothing after last frame", C.yellow)
return
end
stopPlay()
pushUndo()
local removedCount = #frames - selectedFrame
for i = #frames, selectedFrame + 1, -1 do
table.remove(frames, i)
end
playbackPosition = frames[selectedFrame].Time
applyFrame(selectedFrame)
refreshTimeline(true)
statusText("Deleted " .. removedCount .. " keys after", C.yellow)
end
-- Clear ALL keyframes
local function clearAllKeys()
if #frames == 0 then
statusText("Timeline is already empty", C.muted)
return
end
if isRecording then stopRecord() end
stopPlay()
pushUndo()
local count = #frames
table.clear(frames)
selectedFrame = 1
playbackPosition = 0
applyPose(CFrame.identity, nil)
refreshTimeline(false)
statusText("Cleared all " .. count .. " keyframes", C.yellow)
end
local function undo()
if #undoStack == 0 then return end
stopPlay()
table.insert(redoStack, cloneFrames(frames))
frames = table.remove(undoStack)
selectedFrame = math.clamp(selectedFrame, 1, math.max(1, #frames))
playbackPosition = frames[selectedFrame] and frames[selectedFrame].Time or 0
applyFrame(selectedFrame)
refreshTimeline(true)
statusText("Undo complete", C.green)
end
local function redo()
if #redoStack == 0 then return end
stopPlay()
table.insert(undoStack, cloneFrames(frames))
frames = table.remove(redoStack)
selectedFrame = math.clamp(selectedFrame, 1, math.max(1, #frames))
playbackPosition = frames[selectedFrame] and frames[selectedFrame].Time or 0
applyFrame(selectedFrame)
refreshTimeline(true)
statusText("Redo complete", C.green)
end
-- Animation Serialization & File Export
local function cfCode(cf)
local c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12 = cf:GetComponents()
return string.format(
"CFrame.new(%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f)",
c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12
)
end
local function buildExportHeader()
local out = {
"return {",
'  Format = "MobileAnimationEditorV3",',
'  RigType = "' .. rigType .. '",',
"  RequestedFPS = " .. selectedFPS .. ",",
"  JointNames = {",
}
for _, key in ipairs(jointNames) do
table.insert(out, "    " .. string.format("%q", key) .. ",")
end
table.insert(out, "  },")
table.insert(out, "  Frames = {")
return table.concat(out, "\n") .. "\n"
end
local function appendFrameLines(out, f)
table.insert(out, string.format("    { Time = %.5f, Root = %s, Joints = {", f.Time, cfCode(f.Root)))
for _, key in ipairs(jointNames) do
if f.Joints[key] then
table.insert(out, "      [" .. string.format("%q", key) .. "] = " .. cfCode(f.Joints[key]) .. ",")
end
end
table.insert(out, "    } },")
end
local function makeExportRange(maxCount)
local out = { buildExportHeader() }
local limit = maxCount and math.min(#frames, maxCount) or #frames
local frameLines = {}
for i = 1, limit do
appendFrameLines(frameLines, frames[i])
end
table.insert(out, table.concat(frameLines, "\n"))
if maxCount and #frames > maxCount then
table.insert(out, string.format("\n    -- ... (%d more frames hidden in preview)", #frames - maxCount))
end
table.insert(out, "\n  },\n}")
return table.concat(out)
end
local function copyToClipboard(str)
local funcs = {}
if typeof(setclipboard) == "function" then table.insert(funcs, setclipboard) end
if typeof(toclipboard) == "function" then table.insert(funcs, toclipboard) end
if typeof(clipboard) == "function" then table.insert(funcs, clipboard) end
if typeof(syn) == "table" and typeof(syn.write_clipboard) == "function" then
table.insert(funcs, syn.write_clipboard)
end
for _, fn in ipairs(funcs) do
if pcall(fn, str) then return true end
end
return false
end
local function ensureExportFolder()
if not IO.makefolder then return false end
local exists = false
if IO.isfolder then
local ok, res = pcall(IO.isfolder, EXPORT_FOLDER)
if ok and res then exists = true end
end
if not exists then
local ok = pcall(IO.makefolder, EXPORT_FOLDER)
if not ok then return false end
end
return true
end
local function ensureReadmeFile(hasFolder)
if not IO.writefile then return end
local readmePath = hasFolder and (EXPORT_FOLDER .. "/README.txt") or "Module_Animation_Editor_README.txt"
if IO.isfile then
local ok, exists = pcall(IO.isfile, readmePath)
if ok and exists then return end
end
local content = table.concat({
"Mobile Animation Editor - ModuleScript Exports",
"===============================================",
"",
"Each .rbxmx file contains a Folder named 'Module Animation Editor'",
"with a ModuleScript named Anim_<RigType>_<FPS>.",
"The ModuleScript Source contains the actual recorded animation data",
"(Format, RigType, RequestedFPS, JointNames and Frames).",
"",
"Open or import the .rbxmx file in Roblox Studio to access the ModuleScript.",
}, "\n")
pcall(IO.writefile, readmePath, content)
end
local function getModuleScriptName()
return string.format("Anim_%s_%d", rigType, selectedFPS)
end
local function xmlEscape(value)
return value:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
end
local function buildRBXMXHeader()
local out = {
'<?xml version="1.0" encoding="utf-8"?>',
'<roblox version="4">',
'  <Item class="Folder" referent="RBX0">',
'    <Properties>',
'      <string name="Name">Module Animation Editor</string>',
'    </Properties>',
'    <Item class="ModuleScript" referent="RBX1">',
'      <Properties>',
'        <string name="Name">' .. getModuleScriptName() .. '</string>',
'        <ProtectedString name="Source">' .. xmlEscape(buildExportHeader()),
}
return table.concat(out, "\n") .. "\n"
end
local function buildRBXMXFooter()
return xmlEscape("  },\n}") .. table.concat({
"</ProtectedString>",
"      </Properties>",
"    </Item>",
"  </Item>",
"</roblox>",
}, "\n")
end
local function buildRBXMX(fullSource)
return table.concat({
'<?xml version="1.0" encoding="utf-8"?>',
'<roblox version="4">',
'  <Item class="Folder" referent="RBX0">',
'    <Properties>',
'      <string name="Name">Module Animation Editor</string>',
'    </Properties>',
'    <Item class="ModuleScript" referent="RBX1">',
'      <Properties>',
'        <string name="Name">' .. getModuleScriptName() .. '</string>',
'        <ProtectedString name="Source">' .. xmlEscape(fullSource),
"</ProtectedString>",
"      </Properties>",
"    </Item>",
"  </Item>",
"</roblox>",
}, "\n")
end
local function buildUniqueFilePath(hasFolder)
local stamp = os.date("%d.%m.%Y_%H-%M-%S")
local baseName = string.format("Anim_%s_%dFPS_%s", rigType, selectedFPS, stamp)
local prefix = hasFolder and (EXPORT_FOLDER .. "/") or ""
local path = prefix .. baseName .. ".rbxmx"
if IO.isfile then
local n = 1
while true do
local ok, exists = pcall(IO.isfile, path)
if not ok or not exists then break end
path = prefix .. baseName .. "_" .. n .. ".rbxmx"
n += 1
end
end
return path
end
local function exportToFile()
if shuttingDown or isExportingFile then return end
if #frames == 0 then
exportStatus("Nothing to export", C.red)
return
end
if not IO.writefile then
exportStatus("Executor does not support writefile", C.red)
statusText("writefile unavailable", C.red)
return
end
isExportingFile = true
exportFileBtn.Text = "Saving…"
exportStatus("Preparing ModuleScript export...", C.yellow)
exportThread = task.spawn(function()
if shuttingDown then return end
local hasFolder = ensureExportFolder()
ensureReadmeFile(hasFolder)
local filePath = buildUniqueFilePath(hasFolder)
activeExportPath = filePath
local okWrite = false
local writeErr = nil
local totalFrames = #frames
if IO.appendfile then
-- Stream animation frames into the ModuleScript Source to limit memory use.
local okHead, errHead = pcall(IO.writefile, filePath, buildRBXMXHeader())
if okHead then
okWrite = true
local chunkBuf = {}
local CHUNK_FRAMES = 40
for i = 1, totalFrames do
appendFrameLines(chunkBuf, frames[i])
if (i % CHUNK_FRAMES == 0) or (i == totalFrames) then
local chunkText = table.concat(chunkBuf, "\n") .. "\n"
local okChunk, errChunk = pcall(IO.appendfile, filePath, xmlEscape(chunkText))
table.clear(chunkBuf)
if not okChunk then
okWrite = false
writeErr = errChunk
break
end
if i < totalFrames and (i % 160 == 0) then
if shuttingDown then return end
exportStatus(string.format("Building ModuleScript... %d / %d frames", i, totalFrames), C.yellow)
task.wait()
if shuttingDown then return end
end
end
end
if okWrite then
local okTail, errTail = pcall(IO.appendfile, filePath, buildRBXMXFooter())
if not okTail then
okWrite = false
writeErr = errTail
end
end
else
writeErr = errHead
end
else
local fullSource = makeExportRange(nil)
local fullModel = buildRBXMX(fullSource)
local okSingle, errSingle = pcall(IO.writefile, filePath, fullModel)
okWrite = okSingle
writeErr = errSingle
end
if shuttingDown then return end
if not okWrite and IO.delfile then
    pcall(IO.delfile, filePath)
end
activeExportPath = nil
exportFileBtn.Text = "Save .RBXMX"
isExportingFile = false
exportThread = nil
if okWrite then
exportStatus("ModuleScript saved: " .. filePath, C.green)
statusText("Animation ModuleScript exported", C.green)
else
exportStatus("Save failed: " .. tostring(writeErr):sub(1, 50), C.red)
statusText("ModuleScript export failed", C.red)
end
end)
end
local function copyExportToClipboard()
if shuttingDown then return end
if #frames == 0 then
exportStatus("Nothing to copy", C.red)
return
end
exportCopyBtn.Text = "Copying…"
task.defer(function()
if shuttingDown then return end
local fullText = makeExportRange(nil)
local ok = copyToClipboard(fullText)
if shuttingDown then return end
exportCopyBtn.Text = "Copy"
if ok then
local kb = #fullText / 1024
exportStatus(string.format("Copied! (%d frames · %.1f KB)", #frames, kb), C.green)
statusText("Copied animation to clipboard", C.green)
else
exportStatus("Clipboard unavailable · use EXPORT (.RBXMX)", C.red)
statusText("Clipboard unavailable", C.red)
end
end)
end
local function openExportMenu()
if shuttingDown then return end
if #frames == 0 then
statusText("Nothing to export", C.red)
return
end
if isRecording then stopRecord() end
stopPlay()
exportText.Text = makeExportRange(PREVIEW_FRAME_LIMIT)
exportScroll.CanvasPosition = Vector2.new(0, 0)
exportStatus(
string.format("%d frames · %s · %d FPS · Module: Anim_%s_%d · Folder: %s/", #frames, rigType, selectedFPS, rigType, selectedFPS, EXPORT_FOLDER),
C.muted
)
exportPanel.Visible = true
end
-- Interaction: Dragging, Mini-Mode, Scrubber, 3D Orbit Camera
makeDraggable(dragArea, main)
makeDraggable(launcher, launcher, function()
main.Visible = not main.Visible
end)
local function setMinimized(state)
isMinimized = state
if isMinimized then
body.Visible = false
exportPanel.Visible = false
titleLabel.Text = "MAE v1.6"
titleLabel.Position = UDim2.fromOffset(8, 0)
titleLabel.Size = UDim2.fromOffset(72, 38)
rigBadge.Visible = false
miniControls.Visible = true
dragArea.Size = UDim2.fromOffset(80, 38)
minBtn.Text = "+"
main.Size = MINI_SIZE
else
body.Visible = true
titleLabel.Text = "Animation"
titleLabel.Position = UDim2.fromOffset(0, 0)
titleLabel.Size = UDim2.new(0.43, 0, 1, 0)
rigBadge.Visible = true
miniControls.Visible = false
dragArea.Size = UDim2.new(1, -68, 1, 0)
minBtn.Text = "-"
main.Size = getExpandedSize()
end
task.defer(function()
if shuttingDown or not gui.Parent then return end
local pos = main.AbsolutePosition
main.Position = clampFrameToScreen(main, pos.X, pos.Y)
refreshTimeline(false)
end)
end
local scrubbing = false
local scrubInput = nil
local function scrubAtX(screenX)
if #frames == 0 then return end
local absPos = scrubTrack.AbsolutePosition.X
local absW = math.max(1, scrubTrack.AbsoluteSize.X)
local ratio = math.clamp((screenX - absPos) / absW, 0, 1)
local idx = math.clamp(math.floor(ratio * (#frames - 1) + 0.5) + 1, 1, #frames)
if idx ~= selectedFrame then
selectFrame(idx, true)
end
end
scrubTrack.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then
scrubbing = true
scrubInput = input
scrubAtX(input.Position.X)
end
end)
trackConn(UserInputService.InputChanged:Connect(function(input)
if not scrubbing then return end
if input == scrubInput or input.UserInputType == Enum.UserInputType.MouseMovement then
scrubAtX(input.Position.X)
end
end))
trackConn(UserInputService.InputEnded:Connect(function(input)
if scrubbing and (input == scrubInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
scrubbing = false
scrubInput = nil
end
end))
zoomInBtn.Activated:Connect(function()
    setCameraZoom(cameraZoom / 1.2)
end)
zoomOutBtn.Activated:Connect(function()
    setCameraZoom(cameraZoom * 1.2)
end)

-- Mouse-wheel zoom is limited to the preview area so it does not affect other UI.
trackConn(UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
    local mousePos = UserInputService:GetMouseLocation()
    local vpPos, vpSize = viewport.AbsolutePosition, viewport.AbsoluteSize
    local inside = mousePos.X >= vpPos.X and mousePos.X <= vpPos.X + vpSize.X
        and mousePos.Y >= vpPos.Y and mousePos.Y <= vpPos.Y + vpSize.Y
    if inside then
        setCameraZoom(cameraZoom * (input.Position.Z > 0 and 0.88 or 1.14))
    end
end))

-- Pinch outward zooms in; pinch inward zooms out.
trackConn(UserInputService.TouchPinch:Connect(function(touchPositions, scale, velocity, state)
    if state == Enum.UserInputState.Change then
        local center = (touchPositions[1] + touchPositions[2]) * 0.5
        local vpPos, vpSize = viewport.AbsolutePosition, viewport.AbsoluteSize
        local inside = center.X >= vpPos.X and center.X <= vpPos.X + vpSize.X
            and center.Y >= vpPos.Y and center.Y <= vpPos.Y + vpSize.Y
        if inside and scale > 0 then
            setCameraZoom(cameraZoom / scale)
        end
    end
end))

local orbiting = false
local orbitInput = nil
local orbitLast = Vector2.zero
viewport.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then
orbiting = true
orbitInput = input
orbitLast = Vector2.new(input.Position.X, input.Position.Y)
end
end)
trackConn(UserInputService.InputChanged:Connect(function(input)
if not orbiting then return end
if input == orbitInput or input.UserInputType == Enum.UserInputType.MouseMovement then
local now = Vector2.new(input.Position.X, input.Position.Y)
local delta = now - orbitLast
orbitLast = now
camYaw -= delta.X * 0.014
camPitch = math.clamp(camPitch + delta.Y * 0.012, -1.1, 1.1)
updateViewportCamera()
end
end))
trackConn(UserInputService.InputEnded:Connect(function(input)
if orbiting and (input == orbitInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
orbiting = false
orbitInput = nil
end
end))
frameStrip:GetPropertyChangedSignal("CanvasPosition"):Connect(updateVisibleStrip)
for slot = 1, POOL_SIZE do
framePool[slot].Activated:Connect(function()
local idx = slotToFrame[slot]
if idx then
selectFrame(idx, false)
end
end)
end
minBtn.Activated:Connect(function() setMinimized(not isMinimized) end)
fpsBtn.Activated:Connect(function()
fpsIndex = (fpsIndex % #fpsValues) + 1
selectedFPS = fpsValues[fpsIndex]
fpsBtn.Text = selectedFPS .. " FPS"
statusText("Target rate: " .. selectedFPS .. " FPS (tap REC)", C.blue)
end)
recordBtn.Activated:Connect(startRecord)
stopBtn.Activated:Connect(stopRecord)
playBtn.Activated:Connect(play)
-- In minimized mode REC is start-only; STOP is the only recording stop control.
miniRecBtn.Activated:Connect(function()
if not isRecording then
    startRecord()
end
end)
miniStopBtn.Activated:Connect(stopRecord)
pauseBtn.Activated:Connect(function()
if isPlaying then
playbackPosition = playOffset + (os.clock() - playStart)
stopPlay()
statusText("Paused", C.yellow)
else
statusText("Not playing", C.muted)
end
end)
resetBtn.Activated:Connect(function()
stopPlay()
playbackPosition = 0
selectedFrame = 1
applyPose(CFrame.identity, nil)
refreshTimeline(true)
statusText("Preview reset", C.muted)
end)
prevFrameBtn.Activated:Connect(function() selectFrame(selectedFrame - 1, true) end)
nextFrameBtn.Activated:Connect(function() selectFrame(selectedFrame + 1, true) end)
deleteBtn.Activated:Connect(deleteKey)
trimBeforeBtn.Activated:Connect(deleteBeforeKey)
trimAfterBtn.Activated:Connect(deleteAfterKey)
clearAllBtn.Activated:Connect(clearAllKeys)
undoBtn.Activated:Connect(undo)
redoBtn.Activated:Connect(redo)
exportBtn.Activated:Connect(openExportMenu)
exportFileBtn.Activated:Connect(exportToFile)
exportCopyBtn.Activated:Connect(copyExportToClipboard)
exportCloseBtn.Activated:Connect(function() exportPanel.Visible = false end)
local function refreshCharacter()
if shuttingDown then return end
stopRecord()
stopPlay()
clearPreview()
local ok, msg = buildPreview()
if ok then
statusText("Ready · " .. rigType .. " (" .. #jointNames .. " joints)", C.green)
else
rigBadge.Text = "No rig"
rigBadge.TextColor3 = C.red
statusText(msg, C.red)
end
end
trackConn(player.CharacterAdded:Connect(function(char)
char:WaitForChild("HumanoidRootPart", 5)
task.wait(0.25)
if shuttingDown or not gui.Parent then return end
frames = {}
selectedFrame = 1
playbackPosition = 0
table.clear(undoStack)
table.clear(redoStack)
refreshCharacter()
refreshTimeline(false)
end))
local function cleanupEditor()
if shuttingDown then return end
shuttingDown = true

if recordConn then
    recordConn:Disconnect()
    recordConn = nil
end
if playConn then
    playConn:Disconnect()
    playConn = nil
end
isRecording = false
isPlaying = false

if exportThread then
    pcall(task.cancel, exportThread)
    exportThread = nil
end
if activeExportPath and IO.delfile then
    pcall(IO.delfile, activeExportPath)
end
activeExportPath = nil
isExportingFile = false
clearPreview()

for _, connection in ipairs(connections) do
    if connection and connection.Connected then
        connection:Disconnect()
    end
end
table.clear(connections)
end

local function shutdownEditor()
cleanupEditor()
if gui.Parent then
    gui:Destroy()
end
end

closeBtn.Activated:Connect(shutdownEditor)
gui.Destroying:Connect(cleanupEditor)
fpsBtn.Text = selectedFPS .. " FPS"
task.defer(function()
if shuttingDown or not gui.Parent then return end
refreshCharacter()
refreshTimeline(false)
end)
print("[Mobile Animation Editor v1.6] Loaded")
