--[[
Mobile Animation Editor v3
Оптимизированный мобильный рекордер и предпросмотрщик анимаций.
- Перетаскиваемое компактное окно + перетаскиваемая кнопка ANIM (Touch & Mouse)
- Мини-режим (сворачивается в компактную полоску для свободной игры при записи)
- Виртуализированный таймлайн (пул из 24 кнопок вместо тысяч объектов) + плавный скраббер
- Исправлена камера ViewportFrame (с поддержкой вращения пальцем/мышью)
- Исправлены баги воспроизведения, лимита кадров, экспорта и утечек соединений
]]
​local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
​local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")
​-- Удаляем старую версию интерфейса, если скрипт запускается повторно
local oldGui = playerGui:FindFirstChild("MobileAnimationEditor")
if oldGui then
oldGui:Destroy()
end
​-- Палитра цветов
local C = {
bg      = Color3.fromRGB(18, 20, 25),
panel   = Color3.fromRGB(27, 30, 38),
panel2  = Color3.fromRGB(39, 44, 54),
border  = Color3.fromRGB(66, 73, 88),
text    = Color3.fromRGB(242, 244, 248),
muted   = Color3.fromRGB(150, 158, 174),
blue    = Color3.fromRGB(68, 142, 247),
green   = Color3.fromRGB(56, 184, 114),
red     = Color3.fromRGB(218, 74, 84),
yellow  = Color3.fromRGB(234, 182, 72),
gray    = Color3.fromRGB(148, 152, 160),
darkBg  = Color3.fromRGB(14, 16, 20),
}
​-- Хранилище глобальных соединений для чистой выгрузки
local connections = {}
local function trackConn(conn)
table.insert(connections, conn)
return conn
end
​-- Утилиты создания UI
local function make(className, parent, props)
local inst = Instance.new(className)
for k, v in pairs(props or {}) do
inst[k] = v
end
inst.Parent = parent
return inst
end
​local function round(inst, radius)
return make("UICorner", inst, { CornerRadius = UDim.new(0, radius or 8) })
end
​local function outline(inst, color, transparency)
return make("UIStroke", inst, {
Color = color or C.border,
Thickness = 1,
Transparency = transparency or 0.2,
})
end
​local function pad(inst, top, bottom, left, right)
return make("UIPadding", inst, {
PaddingTop = UDim.new(0, top or 0),
PaddingBottom = UDim.new(0, bottom or top or 0),
PaddingLeft = UDim.new(0, left or top or 0),
PaddingRight = UDim.new(0, right or left or top or 0),
})
end
​local function makeLabel(parent, text, size, fontSize, color, alignX)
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
​local function makeButton(parent, text, size, color, fontSize)
local btn = make("TextButton", parent, {
Size = size,
BackgroundColor3 = color or C.panel2,
BorderSizePixel = 0,
AutoButtonColor = true,
Font = Enum.Font.GothamBold,
Text = text,
TextSize = fontSize or 10,
TextColor3 = C.text,
TextTruncate = Enum.TextTruncate.AtEnd,
})
round(btn, 6)
outline(btn, C.border, 0.35)
return btn
end
​-- Ограничение позиции окна внутри видимого экрана
local function clampFrameToScreen(frame, targetX, targetY)
local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
local absSize = frame.AbsoluteSize
local anchor = frame.AnchorPoint
​local minX = absSize.X * anchor.X + 4
local maxX = math.max(minX, vp.X - absSize.X * (1 - anchor.X) - 4)
local minY = absSize.Y * anchor.Y + 4
local maxY = math.max(minY, vp.Y - absSize.Y * (1 - anchor.Y) - 4)
​return UDim2.fromOffset(
math.clamp(targetX, minX, maxX),
math.clamp(targetY, minY, maxY)
)
end
​-- Универсальная функция перетаскивания (работает на телефоне и ПК)
local function makeDraggable(handle, target, onTap)
local dragging = false
local moved = false
local dragInput = nil
local dragStart = Vector2.zero
local startOffset = Vector2.zero
​handle.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then
dragging = true
moved = false
dragInput = input
dragStart = Vector2.new(input.Position.X, input.Position.Y)
​local absPos = target.AbsolutePosition
local absSize = target.AbsoluteSize
local anchor = target.AnchorPoint
startOffset = Vector2.new(
absPos.X + absSize.X * anchor.X,
absPos.Y + absSize.Y * anchor.Y
)
target.Position = UDim2.fromOffset(startOffset.X, startOffset.Y)
end
end)
​trackConn(UserInputService.InputChanged:Connect(function(input)
if not dragging then return end
local isSameTouch = (input.UserInputType == Enum.UserInputType.Touch and input == dragInput)
local isMouse = (input.UserInputType == Enum.UserInputType.MouseMovement)
if not isSameTouch and not isMouse then return end
​local current = Vector2.new(input.Position.X, input.Position.Y)
local delta = current - dragStart
if not moved and delta.Magnitude > 6 then
moved = true
end
if moved then
target.Position = clampFrameToScreen(target, startOffset.X + delta.X, startOffset.Y + delta.Y)
end
end))
​trackConn(UserInputService.InputEnded:Connect(function(input)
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
​-- Построение интерфейса
​local gui = make("ScreenGui", playerGui, {
Name = "MobileAnimationEditor",
ResetOnSpawn = false,
IgnoreGuiInset = true,
DisplayOrder = 999,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
​-- Вычисляем безопасный компактный размер окна под текущий экран
local function getExpandedSize()
local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
local w = math.clamp(math.floor(vp.X * 0.56), 340, 430)
local h = math.clamp(math.floor(vp.Y * 0.72), 248, 276)
if vp.X < 360 then w = vp.X - 16 end
if vp.Y < 264 then h = vp.Y - 16 end
return UDim2.fromOffset(w, h)
end
​local MINI_SIZE = UDim2.fromOffset(238, 34)
​-- Плавающая перетаскиваемая кнопка открытия/скрытия меню
local launcher = makeButton(gui, "ANIM", UDim2.fromOffset(58, 32), C.blue, 11)
launcher.Name = "Launcher"
launcher.Position = UDim2.new(1, -68, 0, 56)
launcher.ZIndex = 20
​-- Главное компактное окно
local main = make("Frame", gui, {
Name = "Editor",
Size = getExpandedSize(),
Position = UDim2.fromOffset(72, 48),
BackgroundColor3 = C.bg,
BorderSizePixel = 0,
ClipsDescendants = true,
Active = true,
})
round(main, 10)
outline(main, C.border, 0.1)
​-- Шапка окна (область перетаскивания)
local header = make("Frame", main, {
Name = "Header",
Size = UDim2.new(1, 0, 0, 34),
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
Active = true,
})
​local dragArea = make("Frame", header, {
Name = "DragArea",
Size = UDim2.new(1, -68, 1, 0),
BackgroundTransparency = 1,
Active = true,
})
pad(dragArea, 0, 0, 10, 4)
​local titleLabel = makeLabel(dragArea, "⋮⋮ ANIM EDITOR", UDim2.new(0.55, 0, 1, 0), 11, C.text)
titleLabel.Font = Enum.Font.GothamBold
​local rigBadge = makeLabel(dragArea, "RIG: ...", UDim2.new(0.45, 0, 1, 0), 9, C.yellow, Enum.TextXAlignment.Right)
rigBadge.Position = UDim2.new(0.55, 0, 0, 0)
​-- Кнопки мини-режима в шапке (видны только когда окно свёрнуто)
local miniControls = make("Frame", header, {
Name = "MiniControls",
Position = UDim2.fromOffset(28, 3),
Size = UDim2.new(1, -96, 1, -6),
BackgroundTransparency = 1,
Visible = false,
})
make("UIListLayout", miniControls, {
FillDirection = Enum.FillDirection.Horizontal,
HorizontalAlignment = Enum.HorizontalAlignment.Left,
VerticalAlignment = Enum.VerticalAlignment.Center,
Padding = UDim.new(0, 4),
})
local miniRecBtn = makeButton(miniControls, "● REC", UDim2.fromOffset(54, 24), C.red, 10)
local miniStopBtn = makeButton(miniControls, "■", UDim2.fromOffset(26, 24), C.panel2, 10)
local miniPlayBtn = makeButton(miniControls, "▶", UDim2.fromOffset(26, 24), C.green, 10)
​-- Кнопки свернуть и закрыть справа в шапке
local headerBtns = make("Frame", header, {
Position = UDim2.new(1, -64, 0, 4),
Size = UDim2.fromOffset(60, 26),
BackgroundTransparency = 1,
})
make("UIListLayout", headerBtns, {
FillDirection = Enum.FillDirection.Horizontal,
HorizontalAlignment = Enum.HorizontalAlignment.Right,
VerticalAlignment = Enum.VerticalAlignment.Center,
Padding = UDim.new(0, 4),
})
local minBtn = makeButton(headerBtns, "—", UDim2.fromOffset(26, 24), C.panel2, 11)
local closeBtn = makeButton(headerBtns, "×", UDim2.fromOffset(26, 24), C.red, 13)
​-- Основное тело окна (автоматическая вертикальная верстка без наложений)
local body = make("Frame", main, {
Name = "Body",
Position = UDim2.fromOffset(0, 34),
Size = UDim2.new(1, 0, 1, -34),
BackgroundTransparency = 1,
})
pad(body, 6, 6, 8, 8)
make("UIListLayout", body, {
FillDirection = Enum.FillDirection.Vertical,
SortOrder = Enum.SortOrder.LayoutOrder,
Padding = UDim.new(0, 6),
})
​-- Верхняя секция: слева 3D-превью, справа компактные кнопки управления
​local topSection = make("Frame", body, {
Name = "TopSection",
Size = UDim2.new(1, 0, 1, -104),
BackgroundTransparency = 1,
LayoutOrder = 1,
})
​-- ViewportFrame (слева, 38% ширины)
local viewport = make("ViewportFrame", topSection, {
Name = "PreviewViewport",
Size = UDim2.new(0.38, -4, 1, 0),
Position = UDim2.fromOffset(0, 0),
BackgroundColor3 = Color3.fromRGB(26, 30, 38),
BorderSizePixel = 0,
Ambient = Color3.fromRGB(190, 190, 200),
LightColor = Color3.new(1, 1, 1),
LightDirection = Vector3.new(-1, -1.2, -1),
Active = true,
})
round(viewport, 8)
outline(viewport, C.border, 0.25)
​local vpHint = makeLabel(viewport, "↻", UDim2.fromOffset(18, 18), 11, C.muted, Enum.TextXAlignment.Center)
vpHint.Position = UDim2.new(1, -20, 0, 2)
​local camera = make("Camera", viewport, { FieldOfView = 45 })
viewport.CurrentCamera = camera
local world = make("WorldModel", viewport, { Name = "PreviewWorld" })
​-- Правая панель кнопок (62% ширины)
local controlsCol = make("Frame", topSection, {
Name = "Controls",
Position = UDim2.new(0.38, 4, 0, 0),
Size = UDim2.new(0.62, -4, 1, 0),
BackgroundTransparency = 1,
})
make("UIListLayout", controlsCol, {
FillDirection = Enum.FillDirection.Vertical,
SortOrder = Enum.SortOrder.LayoutOrder,
Padding = UDim.new(0, 4),
})
​local function makeRow(order, height)
local row = make("Frame", controlsCol, {
Size = UDim2.new(1, 0, 0, height or 26),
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
​-- Ряд 1: Запись
local row1 = makeRow(1, 26)
local fpsBtn = makeButton(row1, "30 FPS", UDim2.new(0.28, -3, 1, 0), C.panel2, 10)
local recordBtn = makeButton(row1, "● REC", UDim2.new(0.40, -3, 1, 0), C.red, 10)
local stopBtn = makeButton(row1, "■ STOP", UDim2.new(0.32, -2, 1, 0), C.panel2, 10)
​-- Ряд 2: Воспроизведение
local row2 = makeRow(2, 26)
local playBtn = makeButton(row2, "▶ PLAY", UDim2.new(0.36, -3, 1, 0), C.green, 10)
local pauseBtn = makeButton(row2, "Ⅱ PAUSE", UDim2.new(0.34, -3, 1, 0), C.panel2, 10)
local resetBtn = makeButton(row2, "↺ RESET", UDim2.new(0.30, -2, 1, 0), C.panel2, 10)
​-- Ряд 3: Редактирование и экспорт
local row3 = makeRow(3, 26)
local deleteBtn = makeButton(row3, "DEL", UDim2.new(0.22, -3, 1, 0), C.red, 10)
local undoBtn = makeButton(row3, "↶", UDim2.new(0.18, -3, 1, 0), C.panel2, 13)
local redoBtn = makeButton(row3, "↷", UDim2.new(0.18, -3, 1, 0), C.panel2, 13)
local exportBtn = makeButton(row3, "EXPORT", UDim2.new(0.42, -3, 1, 0), C.blue, 10)
​-- Статусная строка под кнопками
local statusLabel = makeLabel(controlsCol, "Готово · нажми REC для записи", UDim2.new(1, 0, 0, 18), 9, C.muted)
statusLabel.LayoutOrder = 4
​-- Нижняя секция: Оптимизированный таймлайн + плавный скраббер
​local timelineBox = make("Frame", body, {
Name = "TimelineBox",
Size = UDim2.new(1, 0, 0, 98),
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
LayoutOrder = 2,
})
round(timelineBox, 8)
outline(timelineBox, C.border, 0.25)
pad(timelineBox, 5, 5, 6, 6)
make("UIListLayout", timelineBox, {
FillDirection = Enum.FillDirection.Vertical,
SortOrder = Enum.SortOrder.LayoutOrder,
Padding = UDim.new(0, 4),
})
​-- Заголовок таймлайна и кнопки пошагового переключения кадров
local tlHeader = make("Frame", timelineBox, {
Size = UDim2.new(1, 0, 0, 18),
BackgroundTransparency = 1,
LayoutOrder = 1,
})
local tlTitle = makeLabel(tlHeader, "KEYFRAMES: 0 · 0.00s", UDim2.new(1, -60, 1, 0), 10, C.text)
tlTitle.Font = Enum.Font.GothamBold
​local stepBtns = make("Frame", tlHeader, {
Position = UDim2.new(1, -56, 0, 0),
Size = UDim2.fromOffset(56, 18),
BackgroundTransparency = 1,
})
make("UIListLayout", stepBtns, {
FillDirection = Enum.FillDirection.Horizontal,
HorizontalAlignment = Enum.HorizontalAlignment.Right,
Padding = UDim.new(0, 4),
})
local prevFrameBtn = makeButton(stepBtns, "◀", UDim2.fromOffset(26, 18), C.panel2, 9)
local nextFrameBtn = makeButton(stepBtns, "▶", UDim2.fromOffset(26, 18), C.panel2, 9)
​-- Плавный скраббер (слайдер) для мгновенной перемотки без лагов
local scrubTrack = make("Frame", timelineBox, {
Name = "ScrubberTrack",
Size = UDim2.new(1, 0, 0, 20),
BackgroundColor3 = C.darkBg,
BorderSizePixel = 0,
Active = true,
LayoutOrder = 2,
})
round(scrubTrack, 6)
outline(scrubTrack, C.border, 0.4)
​local scrubFill = make("Frame", scrubTrack, {
Size = UDim2.new(0, 0, 1, 0),
BackgroundColor3 = C.blue,
BackgroundTransparency = 0.55,
BorderSizePixel = 0,
})
round(scrubFill, 6)
​local scrubKnob = make("Frame", scrubTrack, {
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0, 6, 0.5, 0),
Size = UDim2.fromOffset(10, 16),
BackgroundColor3 = C.yellow,
BorderSizePixel = 0,
})
round(scrubKnob, 4)
​-- Виртуализированная полоса кадров (фиксированный пул кнопок = 0 лагов даже при 4000 кадрах)
local frameStrip = make("ScrollingFrame", timelineBox, {
Name = "FrameStrip",
Size = UDim2.new(1, 0, 0, 42),
BackgroundColor3 = C.darkBg,
BorderSizePixel = 0,
ScrollBarThickness = 4,
ScrollBarImageColor3 = C.blue,
ScrollingDirection = Enum.ScrollingDirection.X,
CanvasSize = UDim2.fromOffset(0, 0),
AutomaticCanvasSize = Enum.AutomaticSize.None,
LayoutOrder = 3,
})
round(frameStrip, 6)
​local POOL_SIZE = 24
local COL_WIDTH = 30
local framePool = {}
local slotToFrame = {}
​for i = 1, POOL_SIZE do
local cell = make("TextButton", frameStrip, {
Size = UDim2.fromOffset(COL_WIDTH - 3, 28),
Position = UDim2.fromOffset(0, 4),
BackgroundColor3 = C.panel2,
BorderSizePixel = 0,
Font = Enum.Font.GothamBold,
Text = "",
TextSize = 9,
TextColor3 = C.text,
Visible = false,
AutoButtonColor = false,
})
round(cell, 5)
framePool[i] = cell
slotToFrame[i] = nil
end
​-- Модальное окно экспорта
​local exportPanel = make("Frame", main, {
Name = "ExportPanel",
Position = UDim2.fromOffset(8, 38),
Size = UDim2.new(1, -16, 1, -46),
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
Visible = false,
ZIndex = 30,
Active = true,
})
round(exportPanel, 8)
outline(exportPanel, C.blue, 0.2)
​local expHeader = make("Frame", exportPanel, {
Size = UDim2.new(1, 0, 0, 30),
BackgroundTransparency = 1,
ZIndex = 31,
})
local expTitle = makeLabel(expHeader, "EXPORTED KEYFRAMES", UDim2.new(1, -104, 1, 0), 11, C.text)
expTitle.Position = UDim2.fromOffset(8, 0)
expTitle.Font = Enum.Font.GothamBold
expTitle.ZIndex = 31
​local exportCopyBtn = makeButton(expHeader, "COPY", UDim2.fromOffset(54, 22), C.blue, 10)
exportCopyBtn.Position = UDim2.new(1, -86, 0, 4)
exportCopyBtn.ZIndex = 32
​local exportCloseBtn = makeButton(expHeader, "×", UDim2.fromOffset(24, 22), C.red, 12)
exportCloseBtn.Position = UDim2.new(1, -28, 0, 4)
exportCloseBtn.ZIndex = 32
​local exportScroll = make("ScrollingFrame", exportPanel, {
Position = UDim2.fromOffset(6, 32),
Size = UDim2.new(1, -12, 1, -38),
BackgroundColor3 = C.darkBg,
BorderSizePixel = 0,
ScrollBarThickness = 4,
CanvasSize = UDim2.new(0, 0, 0, 0),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ZIndex = 31,
})
round(exportScroll, 6)
​local exportText = make("TextBox", exportScroll, {
Size = UDim2.new(1, -8, 0, 120),
Position = UDim2.fromOffset(4, 4),
AutomaticSize = Enum.AutomaticSize.Y,
BackgroundTransparency = 1,
ClearTextOnFocus = false,
MultiLine = true,
TextEditable = false,
Text = "",
TextColor3 = C.text,
TextSize = 9,
Font = Enum.Font.Code,
TextXAlignment = Enum.TextXAlignment.Left,
TextYAlignment = Enum.TextYAlignment.Top,
TextWrapped = true,
ZIndex = 32,
})
​-- Состояние редактора
​local fpsValues = { 15, 24, 30, 60, 120 }
local fpsIndex = 3
local selectedFPS = fpsValues[fpsIndex]
​local rigType = "Unknown"
local previewModel = nil
local previewRoot = nil
local previewJoints = {}
local sourceJoints = {}
local jointNames = {}
local previewCenter = Vector3.new(0, 0, 0)
local previewDistance = 7
local camYaw = 0
local camPitch = 0.15
​local frames = {}
local selectedFrame = 1
local isRecording = false
local isPlaying = false
local isMinimized = false
​local recordConn = nil
local playConn = nil
local recordStart = 0
local accumulator = 0
local initialRoot = nil
local playbackPosition = 0
local playStart = 0
local playOffset = 0
local lastExportString = ""
​local undoStack, redoStack = {}, {}
local MAX_HISTORY = 25
local MAX_FRAMES = 4000
local MAX_TEXTBOX_CHARS = 14000
​-- Вспомогательные функции
​local function statusText(text, col)
statusLabel.Text = text
statusLabel.TextColor3 = col or C.muted
end
​local function updateViewportCamera()
local targetPos = previewCenter
if previewRoot and previewRoot.Parent then
targetPos = previewRoot.Position
end
local rot = CFrame.Angles(0, camYaw, 0) * CFrame.Angles(-camPitch, 0, 0)
local offset = rot:VectorToWorldSpace(Vector3.new(0, 0, previewDistance))
camera.CFrame = CFrame.lookAt(targetPos + offset, targetPos)
end
​local function detectRig(character)
local hum = character:FindFirstChildOfClass("Humanoid")
if hum and hum.RigType == Enum.HumanoidRigType.R6 then return "R6" end
if hum and hum.RigType == Enum.HumanoidRigType.R15 then return "R15" end
if character:FindFirstChild("UpperTorso") or character:FindFirstChild("LowerTorso") then return "R15" end
if character:FindFirstChild("Torso") then return "R6" end
return "Custom"
end
​local function isJoint(inst)
return inst:IsA("Motor6D") or inst:IsA("AnimationConstraint")
end
​local function jointKey(j)
local parentName = (j.Parent and j.Parent.Name) or "?"
local part0, part1 = "", ""
pcall(function() if j.Part0 then part0 = j.Part0.Name end end)
pcall(function() if j.Part1 then part1 = j.Part1.Name end end)
return parentName .. "/" .. j.Name .. "/" .. part0 .. "/" .. part1
end
​local function clearPreview()
if previewModel then
previewModel:Destroy()
end
previewModel = nil
previewRoot = nil
previewJoints = {}
sourceJoints = {}
jointNames = {}
end
​local function buildPreview()
local character = player.Character
if not character then return false, "Персонаж ещё не загружен" end
local hum = character:FindFirstChildOfClass("Humanoid")
if not hum then return false, "У персонажа нет Humanoid" end
​rigType = detectRig(character)
local ok, clone = pcall(function()
local oldArchivable = character.Archivable
character.Archivable = true
local c = character:Clone()
character.Archivable = oldArchivable
return c
end)
if not ok or not clone then
return false, "Не удалось клонировать персонажа"
end
​clone.Name = "AnimationPreview_" .. rigType
for _, d in ipairs(clone:GetDescendants()) do
if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Tool")
or d:IsA("Accessory") or d:IsA("Shirt") or d:IsA("Pants")
or d:IsA("ShirtGraphic") or d:IsA("BodyColors")
or d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then
d:Destroy()
elseif d:IsA("BasePart") then
d.Color = C.gray
d.Material = Enum.Material.SmoothPlastic
d.Transparency = (d.Name == "HumanoidRootPart") and 1 or 0
d.CanCollide = false
d.CanTouch = false
d.CanQuery = false
d.Massless = true
end
end
​local previewHum = clone:FindFirstChildOfClass("Humanoid")
if previewHum then
for _, d in ipairs(previewHum:GetChildren()) do
if d:IsA("Animator") then d:Destroy() end
end
previewHum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
previewHum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
end
​local root = clone:FindFirstChild("HumanoidRootPart") or clone.PrimaryPart
if not root or not root:IsA("BasePart") then
clone:Destroy()
return false, "Нет HumanoidRootPart"
end
​-- Фиксируем только корень, чтобы модель не падала в WorldModel, но суставы двигались
for _, d in ipairs(clone:GetDescendants()) do
if d:IsA("BasePart") then
d.Anchored = (d == root)
end
end
​clone.Parent = world
previewModel = clone
previewRoot = root
​-- Центрируем модель и корректно наводим камеру на центр BoundingBox
clone:PivotTo(CFrame.new(0, 0, 0))
local boxCF, boxSize = clone:GetBoundingBox()
previewCenter = boxCF.Position
local maxDim = math.max(boxSize.X, boxSize.Y, boxSize.Z)
previewDistance = math.max(5.5, maxDim * 1.45)
camYaw = 0
camPitch = 0.12
updateViewportCamera()
​for _, d in ipairs(clone:GetDescendants()) do
if isJoint(d) then
local key = jointKey(d)
if not previewJoints[key] then
previewJoints[key] = d
table.insert(jointNames, key)
end
end
end
table.sort(jointNames)
​rigBadge.Text = rigType .. " · " .. #jointNames .. "J"
rigBadge.TextColor3 = C.green
return true
end
​local function cloneFrames(src)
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
​local function updateHistoryButtons()
undoBtn.BackgroundTransparency = (#undoStack == 0) and 0.45 or 0
redoBtn.BackgroundTransparency = (#redoStack == 0) and 0.45 or 0
end
​local function pushUndo()
table.insert(undoStack, cloneFrames(frames))
if #undoStack > MAX_HISTORY then
table.remove(undoStack, 1)
end
table.clear(redoStack)
updateHistoryButtons()
end
​local function applyPose(rootCF, joints)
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
​local function applyFrame(i)
local f = frames[i]
if f then
applyPose(f.Root, f.Joints)
else
applyPose(CFrame.identity, nil)
end
end
​local function findSource()
local char = player.Character
if not char then return nil, nil, "Персонаж недоступен" end
local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
if not root then return nil, nil, "HumanoidRootPart не найден" end
local found = {}
for _, d in ipairs(char:GetDescendants()) do
if isJoint(d) then
found[jointKey(d)] = d
end
end
if next(found) == nil then
return nil, nil, "Не найдено суставов анимации"
end
return root, found
end
​-- Виртуализированный рендер таймлайна (O(1) по памяти и CPU)
​local function updateScrubberVisual()
local total = #frames
if total == 0 then
tlTitle.Text = "KEYFRAMES: 0 · 0.00s"
scrubFill.Size = UDim2.new(0, 0, 1, 0)
scrubKnob.Position = UDim2.new(0, 6, 0.5, 0)
return
end
​local idx = math.clamp(selectedFrame, 1, total)
local curTime = frames[idx] and frames[idx].Time or 0
local maxTime = frames[total] and frames[total].Time or 0
tlTitle.Text = string.format("FRAME %d/%d · %.2fs / %.2fs", idx, total, curTime, maxTime)
​local ratio = (total > 1) and ((idx - 1) / (total - 1)) or 0
scrubFill.Size = UDim2.new(ratio, 0, 1, 0)
local trackW = math.max(12, scrubTrack.AbsoluteSize.X)
local knobX = math.clamp(ratio * trackW, 6, trackW - 6)
scrubKnob.Position = UDim2.new(0, knobX, 0.5, 0)
end
​local function updateVisibleStrip()
local total = #frames
local contentW = math.max(frameStrip.AbsoluteSize.X, total * COL_WIDTH + 8)
frameStrip.CanvasSize = UDim2.fromOffset(contentW, 0)
​local scrollX = frameStrip.CanvasPosition.X
local firstIdx = math.max(1, math.floor(scrollX / COL_WIDTH) + 1)
​for slot = 1, POOL_SIZE do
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
​local function scrollToSelectedFrame()
if #frames == 0 then return end
local targetX = (selectedFrame - 1) * COL_WIDTH
local viewW = frameStrip.AbsoluteSize.X
local curX = frameStrip.CanvasPosition.X
if targetX < curX or targetX + COL_WIDTH > curX + viewW then
local centered = math.max(0, targetX - viewW * 0.4)
frameStrip.CanvasPosition = Vector2.new(centered, 0)
end
end
​local function refreshTimeline(autoScroll)
updateScrubberVisual()
if autoScroll then
scrollToSelectedFrame()
end
updateVisibleStrip()
updateHistoryButtons()
end
​-- Логика записи, воспроизведения и редактирования
​local function stopPlay()
isPlaying = false
if playConn then
playConn:Disconnect()
playConn = nil
end
miniPlayBtn.Text = "▶"
miniPlayBtn.BackgroundColor3 = C.green
end
​local function selectFrame(idx, autoScroll)
if #frames == 0 then return end
stopPlay()
selectedFrame = math.clamp(idx, 1, #frames)
playbackPosition = frames[selectedFrame].Time
applyFrame(selectedFrame)
refreshTimeline(autoScroll)
end
​local function stopRecord()
if not isRecording then return end
isRecording = false
if recordConn then
recordConn:Disconnect()
recordConn = nil
end
recordBtn.Text = "● REC"
miniRecBtn.Text = "● REC"
if #frames > 0 then
selectedFrame = 1
playbackPosition = frames[1].Time
applyFrame(1)
end
refreshTimeline(true)
statusText("Запись остановлена · " .. #frames .. " кадров", C.green)
end
​local function sample()
if #frames >= MAX_FRAMES then
stopRecord()
statusText("Лимит " .. MAX_FRAMES .. " кадров достигнут", C.yellow)
return
end
local char = player.Character
local root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
if not root or not initialRoot then return end
​local pose = {}
for key, j in pairs(sourceJoints) do
if j.Parent then
local ok, value = pcall(function() return j.Transform end)
if ok and typeof(value) == "CFrame" then
pose[key] = value
end
end
end
​local t = os.clock() - recordStart
table.insert(frames, {
Time = t,
Root = initialRoot:ToObjectSpace(root.CFrame),
Joints = pose,
})
selectedFrame = #frames
statusText(string.format("ЗАПИСЬ · %d кадров · %.2fs", #frames, t), C.red)
tlTitle.Text = string.format("REC: %d · %.2fs", #frames, t)
end
​local function startRecord()
if isRecording then return end
if not previewModel then
local ok, msg = buildPreview()
if not ok then
statusText(msg, C.red)
return
end
end
​stopPlay()
local root, joints, msg = findSource()
if not root then
statusText(msg, C.red)
return
end
​frames = {}
selectedFrame = 1
playbackPosition = 0
table.clear(undoStack)
table.clear(redoStack)
​sourceJoints = joints
initialRoot = root.CFrame
recordStart = os.clock()
accumulator = 0
isRecording = true
​recordBtn.Text = "● REC…"
miniRecBtn.Text = "● ..."
sample()
​local interval = 1 / selectedFPS
recordConn = RunService.PreSimulation:Connect(function(dt)
if not isRecording then return end
if not player.Character or not player.Character.Parent then
stopRecord()
return
end
accumulator += dt
if accumulator >= interval then
accumulator %= interval
sample()
end
end)
refreshTimeline(false)
end
​-- Бинарный поиск пары кадров для интерполяции O(log N)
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
​local function play()
if isRecording then stopRecord() end
if #frames == 0 then
statusText("Сначала запиши анимацию", C.red)
return
end
if #frames == 1 then
applyFrame(1)
statusText("Только 1 кадр", C.yellow)
return
end
​stopPlay()
​-- Если дошли до конца — начинаем заново с первого кадра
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
​playOffset = playbackPosition
playStart = os.clock()
isPlaying = true
miniPlayBtn.Text = "Ⅱ"
miniPlayBtn.BackgroundColor3 = C.yellow
​playConn = RunService.PreRender:Connect(function()
if not isPlaying then return end
local t = playOffset + (os.clock() - playStart)
if t >= maxTime then
selectedFrame = #frames
playbackPosition = maxTime
applyFrame(#frames)
stopPlay()
refreshTimeline(true)
statusText("Воспроизведение завершено", C.green)
return
end
​playbackPosition = t
local idx = findBracketIndex(t)
local a, b = frames[idx], frames[idx + 1]
local span = math.max(b.Time - a.Time, 0.00001)
local alpha = math.clamp((t - a.Time) / span, 0, 1)
​local rootCF = a.Root:Lerp(b.Root, alpha)
local joints = {}
for _, key in ipairs(jointNames) do
local ja = a.Joints[key] or CFrame.identity
local jb = b.Joints[key] or CFrame.identity
joints[key] = ja:Lerp(jb, alpha)
end
​applyPose(rootCF, joints)
​if selectedFrame ~= idx then
selectedFrame = idx
updateScrubberVisual()
updateVisibleStrip()
end
end)
​statusText("Воспроизведение…", C.green)
end
​local function deleteKey()
if #frames == 0 or not frames[selectedFrame] then
statusText("Нет кадра для удаления", C.red)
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
statusText("Кадр удалён · Undo доступен", C.yellow)
end
​local function undo()
if #undoStack == 0 then return end
stopPlay()
table.insert(redoStack, cloneFrames(frames))
frames = table.remove(undoStack)
selectedFrame = math.clamp(selectedFrame, 1, math.max(1, #frames))
playbackPosition = frames[selectedFrame] and frames[selectedFrame].Time or 0
applyFrame(selectedFrame)
refreshTimeline(true)
statusText("Отменено (Undo)", C.green)
end
​local function redo()
if #redoStack == 0 then return end
stopPlay()
table.insert(undoStack, cloneFrames(frames))
frames = table.remove(redoStack)
selectedFrame = math.clamp(selectedFrame, 1, math.max(1, #frames))
playbackPosition = frames[selectedFrame] and frames[selectedFrame].Time or 0
applyFrame(selectedFrame)
refreshTimeline(true)
statusText("Повторено (Redo)", C.green)
end
​-- Экспорт анимации
​local function cfCode(cf)
local c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12 = cf:GetComponents()
return string.format(
"CFrame.new(%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f)",
c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12
)
end
​local function makeExport()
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
for _, f in ipairs(frames) do
table.insert(out, string.format("    { Time = %.5f, Root = %s, Joints = {", f.Time, cfCode(f.Root)))
for _, key in ipairs(jointNames) do
if f.Joints[key] then
table.insert(out, "      [" .. string.format("%q", key) .. "] = " .. cfCode(f.Joints[key]) .. ",")
end
end
table.insert(out, "    } },")
end
table.insert(out, "  },")
table.insert(out, "}")
return table.concat(out, "\n")
end
​local function copyToClipboard(str)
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
​local function openExport()
if #frames == 0 then
statusText("Нечего экспортировать", C.red)
return
end
lastExportString = makeExport()
local copied = copyToClipboard(lastExportString)
​-- Защита от фриза TextBox при огромном количестве кадров
if #lastExportString > MAX_TEXTBOX_CHARS then
exportText.Text = string.sub(lastExportString, 1, MAX_TEXTBOX_CHARS)
.. "\n\n-- [Превью обрезано для защиты от лагов. Полный код ("
.. #lastExportString .. " симв.) скопирован в буфер обмена кнопкой COPY]"
else
exportText.Text = lastExportString
end
​exportPanel.Visible = true
statusText(
copied and ("Скопировано · " .. #frames .. " кадров") or "Нажми COPY или скопируй текст",
copied and C.green or C.yellow
)
end
​-- Интерактив: перетаскивание, мини-режим, скраббер, вращение камеры 3D-превью
​makeDraggable(dragArea, main)
makeDraggable(launcher, launcher, function()
main.Visible = not main.Visible
end)
​-- Переключение мини-режима (чтобы окно не мешало двигаться во время записи)
local function setMinimized(state)
isMinimized = state
if isMinimized then
body.Visible = false
exportPanel.Visible = false
titleLabel.Text = "⋮⋮"
titleLabel.Size = UDim2.fromOffset(20, 34)
rigBadge.Visible = false
miniControls.Visible = true
dragArea.Size = UDim2.fromOffset(28, 34)
minBtn.Text = "▢"
main.Size = MINI_SIZE
else
body.Visible = true
titleLabel.Text = "⋮⋮ ANIM EDITOR"
titleLabel.Size = UDim2.new(0.55, 0, 1, 0)
rigBadge.Visible = true
miniControls.Visible = false
dragArea.Size = UDim2.new(1, -68, 1, 0)
minBtn.Text = "—"
main.Size = getExpandedSize()
end
-- Возвращаем окно в границы экрана после смены размера
task.defer(function()
local pos = main.AbsolutePosition
main.Position = clampFrameToScreen(main, pos.X, pos.Y)
refreshTimeline(false)
end)
end
​-- Скраббер таймлайна (тач и мышь)
local scrubbing = false
local scrubInput = nil
​local function scrubAtX(screenX)
if #frames == 0 then return end
local absPos = scrubTrack.AbsolutePosition.X
local absW = math.max(1, scrubTrack.AbsoluteSize.X)
local ratio = math.clamp((screenX - absPos) / absW, 0, 1)
local idx = math.clamp(math.floor(ratio * (#frames - 1) + 0.5) + 1, 1, #frames)
if idx ~= selectedFrame then
selectFrame(idx, true)
end
end
​scrubTrack.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then
scrubbing = true
scrubInput = input
scrubAtX(input.Position.X)
end
end)
​trackConn(UserInputService.InputChanged:Connect(function(input)
if not scrubbing then return end
if input == scrubInput or input.UserInputType == Enum.UserInputType.MouseMovement then
scrubAtX(input.Position.X)
end
end))
​trackConn(UserInputService.InputEnded:Connect(function(input)
if scrubbing and (input == scrubInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
scrubbing = false
scrubInput = nil
end
end))
​-- Вращение камеры в ViewportFrame перетаскиванием
local orbiting = false
local orbitInput = nil
local orbitLast = Vector2.zero
​viewport.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then
orbiting = true
orbitInput = input
orbitLast = Vector2.new(input.Position.X, input.Position.Y)
end
end)
​trackConn(UserInputService.InputChanged:Connect(function(input)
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
​trackConn(UserInputService.InputEnded:Connect(function(input)
if orbiting and (input == orbitInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
orbiting = false
orbitInput = nil
end
end))
​-- События виртуализированного пула кнопок
frameStrip:GetPropertyChangedSignal("CanvasPosition"):Connect(updateVisibleStrip)
for slot = 1, POOL_SIZE do
framePool[slot].Activated:Connect(function()
local idx = slotToFrame[slot]
if idx then
selectFrame(idx, false)
end
end)
end
​-- Подключение кнопок
​minBtn.Activated:Connect(function() setMinimized(not isMinimized) end)
closeBtn.Activated:Connect(function() main.Visible = false end)
​fpsBtn.Activated:Connect(function()
fpsIndex = (fpsIndex % #fpsValues) + 1
selectedFPS = fpsValues[fpsIndex]
fpsBtn.Text = selectedFPS .. " FPS"
statusText("Частота записи: " .. selectedFPS .. " FPS", C.muted)
end)
​recordBtn.Activated:Connect(startRecord)
stopBtn.Activated:Connect(stopRecord)
playBtn.Activated:Connect(play)
​miniRecBtn.Activated:Connect(function()
if isRecording then stopRecord() else startRecord() end
end)
miniStopBtn.Activated:Connect(function()
stopRecord()
stopPlay()
end)
miniPlayBtn.Activated:Connect(function()
if isPlaying then
playbackPosition = playOffset + (os.clock() - playStart)
stopPlay()
statusText("Пауза", C.yellow)
else
play()
end
end)
​pauseBtn.Activated:Connect(function()
if isPlaying then
playbackPosition = playOffset + (os.clock() - playStart)
stopPlay()
statusText("Пауза", C.yellow)
else
statusText("Не воспроизводится", C.muted)
end
end)
​resetBtn.Activated:Connect(function()
stopPlay()
playbackPosition = 0
selectedFrame = 1
applyPose(CFrame.identity, nil)
refreshTimeline(true)
statusText("Поза сброшена", C.muted)
end)
​prevFrameBtn.Activated:Connect(function() selectFrame(selectedFrame - 1, true) end)
nextFrameBtn.Activated:Connect(function() selectFrame(selectedFrame + 1, true) end)
​deleteBtn.Activated:Connect(deleteKey)
undoBtn.Activated:Connect(undo)
redoBtn.Activated:Connect(redo)
exportBtn.Activated:Connect(openExport)
​exportCopyBtn.Activated:Connect(function()
if lastExportString == "" then return end
local ok = copyToClipboard(lastExportString)
statusText(ok and "Скопировано в буфер!" or "Буфер обмена недоступен", ok and C.green or C.red)
end)
exportCloseBtn.Activated:Connect(function() exportPanel.Visible = false end)
​-- Жизненный цикл персонажа и очистка ресурсов
​local function refreshCharacter()
stopRecord()
stopPlay()
clearPreview()
local ok, msg = buildPreview()
if ok then
statusText("Готово · " .. rigType .. " (" .. #jointNames .. " суставов)", C.green)
else
rigBadge.Text = "NO RIG"
rigBadge.TextColor3 = C.red
statusText(msg, C.red)
end
end
​trackConn(player.CharacterAdded:Connect(function(char)
char:WaitForChild("HumanoidRootPart", 5)
task.wait(0.25)
frames = {}
selectedFrame = 1
playbackPosition = 0
table.clear(undoStack)
table.clear(redoStack)
refreshCharacter()
refreshTimeline(false)
end))
​gui.Destroying:Connect(function()
stopRecord()
stopPlay()
for _, c in ipairs(connections) do
if c and c.Connected then
c:Disconnect()
end
end
table.clear(connections)
end)
​-- Инициализация
fpsBtn.Text = selectedFPS .. " FPS"
task.defer(function()
refreshCharacter()
refreshTimeline(false)
end)
​print("[Mobile Animation Editor v3] Loaded")
