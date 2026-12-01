--[[
    Mobile Animation Editor v2
    Mobile-first client-side animation recorder / previewer.
    The preview is ALWAYS cloned from the current local character, so the rig
    type and joint layout match the player (R6, R15, or a compatible custom rig).
    Removes accessories, clothing, body colors, decals and scripts; recolors parts gray.
    Records every supported Motor6D / AnimationConstraint Transform found in the clone.
    This is a local preview/export tool, not an animation publisher.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("MobileAnimationEditor")
if old then old:Destroy() end

local C = {
    bg = Color3.fromRGB(17,19,23), panel = Color3.fromRGB(28,31,37),
    panel2 = Color3.fromRGB(39,43,51), border = Color3.fromRGB(65,71,82),
    text = Color3.fromRGB(240,242,246), muted = Color3.fromRGB(155,163,176),
    blue = Color3.fromRGB(77,148,245), green = Color3.fromRGB(64,185,119),
    red = Color3.fromRGB(215,75,84), yellow = Color3.fromRGB(230,180,76),
    gray = Color3.fromRGB(145,148,153),
}
local function make(class,parent,props)
    local x=Instance.new(class)
    for k,v in pairs(props or {}) do x[k]=v end
    x.Parent=parent
    return x
end
local function round(x,r) make("UICorner",x,{CornerRadius=UDim.new(0,r or 8)}) end
local function outline(x) make("UIStroke",x,{Color=C.border,Thickness=1,Transparency=.15}) end
local function label(parent,text,size,pos,fontSize,color)
    return make("TextLabel",parent,{BackgroundTransparency=1,Size=size,Position=pos,
        Font=Enum.Font.GothamMedium,Text=text,TextSize=fontSize or 12,
        TextColor3=color or C.text,TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Center})
end
local function button(parent,text,size,pos,color)
    local b=make("TextButton",parent,{Size=size,Position=pos,BackgroundColor3=color or C.panel2,
        BorderSizePixel=0,AutoButtonColor=true,Font=Enum.Font.GothamBold,
        Text=text,TextSize=11,TextColor3=C.text})
    round(b,8); outline(b); return b
end

local gui=make("ScreenGui",playerGui,{Name="MobileAnimationEditor",ResetOnSpawn=false,
    IgnoreGuiInset=true,DisplayOrder=999,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local launcher=button(gui,"ANIM",UDim2.fromOffset(66,44),UDim2.new(1,-76,.42,0),C.blue)
launcher.ZIndex=20

local main=make("Frame",gui,{Name="Editor",AnchorPoint=Vector2.new(.5,.5),
    Position=UDim2.fromScale(.5,.5),Size=UDim2.new(.96,0,.94,0),
    BackgroundColor3=C.bg,BorderSizePixel=0,ClipsDescendants=true})
round(main,13); outline(main)
local header=make("Frame",main,{Size=UDim2.new(1,0,0,38),BackgroundColor3=C.panel,BorderSizePixel=0})
label(header,"ANIMATION EDITOR",UDim2.new(1,-100,1,0),UDim2.fromOffset(11,0),13)
local close=button(header,"×",UDim2.fromOffset(32,29),UDim2.new(1,-38,0,4),C.red)
local info=label(main,"RIG: detecting…",UDim2.new(1,-16,0,22),UDim2.new(0,8,0,41),10,C.yellow)

local toolbar=make("Frame",main,{Position=UDim2.fromOffset(8,65),Size=UDim2.new(1,-16,0,34),BackgroundTransparency=1})
local fpsBtn=button(toolbar,"FPS 30",UDim2.new(.22,-3,1,0),UDim2.new(0,0,0,0))
local recordBtn=button(toolbar,"● RECORD",UDim2.new(.36,-3,1,0),UDim2.new(.23,0,0,0),C.red)
local stopBtn=button(toolbar,"■ STOP",UDim2.new(.36,-3,1,0),UDim2.new(.62,0,0,0))

local viewport=make("ViewportFrame",main,{Position=UDim2.new(0,8,0,105),Size=UDim2.new(1,-16,.31,0),
    BackgroundColor3=Color3.fromRGB(31,35,42),BorderSizePixel=0,
    Ambient=Color3.fromRGB(185,185,190),LightColor=Color3.new(1,1,1),
    LightDirection=Vector3.new(-1,-1,-1)})
round(viewport,9); outline(viewport)
local camera=make("Camera",viewport,{})
viewport.CurrentCamera=camera
camera.CFrame=CFrame.lookAt(Vector3.new(0,3,8),Vector3.new(0,2.7,0))
local world=make("WorldModel",viewport,{Name="PreviewWorld"})

local timelineTitle=label(main,"KEYFRAMES · 0",UDim2.new(1,-16,0,20),UDim2.new(0,8,.425,0),11)
local timeline=make("ScrollingFrame",main,{Position=UDim2.new(0,8,.455,0),Size=UDim2.new(1,-16,.235,0),
    BackgroundColor3=C.panel,BorderSizePixel=0,ScrollBarThickness=4,
    ScrollBarImageColor3=C.blue,ScrollingDirection=Enum.ScrollingDirection.XY,
    CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.None})
round(timeline,8); outline(timeline)

local transport=make("Frame",main,{Position=UDim2.new(0,8,.705,0),Size=UDim2.new(1,-16,0,36),BackgroundTransparency=1})
local playBtn=button(transport,"▶ PLAY",UDim2.new(.32,-3,1,0),UDim2.new(0,0,0,0),C.green)
local pauseBtn=button(transport,"Ⅱ PAUSE",UDim2.new(.32,-3,1,0),UDim2.new(.34,0,0,0))
local resetBtn=button(transport,"↺ RESET",UDim2.new(.32,-3,1,0),UDim2.new(.68,0,0,0))

local edit=make("Frame",main,{Position=UDim2.new(0,8,.765,0),Size=UDim2.new(1,-16,0,36),BackgroundTransparency=1})
local deleteBtn=button(edit,"DELETE KEY",UDim2.new(.25,-3,1,0),UDim2.new(0,0,0,0),C.red)
local undoBtn=button(edit,"UNDO",UDim2.new(.19,-3,1,0),UDim2.new(.26,0,0,0))
local redoBtn=button(edit,"REDO",UDim2.new(.19,-3,1,0),UDim2.new(.46,0,0,0))
local exportBtn=button(edit,"EXPORT",UDim2.new(.31,-3,1,0),UDim2.new(.66,0,0,0),C.blue)
local status=label(main,"Clone character to preview · tap RECORD to capture",UDim2.new(1,-16,0,30),UDim2.new(0,8,.825,0),9,C.muted)
status.TextWrapped=true

local exportPanel=make("Frame",main,{Position=UDim2.new(.035,0,.1,0),Size=UDim2.new(.93,0,.8,0),
    BackgroundColor3=C.panel,BorderSizePixel=0,Visible=false,ZIndex=30})
round(exportPanel,10); outline(exportPanel)
label(exportPanel,"EXPORTED KEYFRAMES",UDim2.new(1,-48,0,32),UDim2.fromOffset(9,3),12).ZIndex=31
local exportClose=button(exportPanel,"×",UDim2.fromOffset(30,28),UDim2.new(1,-36,0,4),C.red); exportClose.ZIndex=32
local exportText=make("TextBox",exportPanel,{Position=UDim2.new(0,7,0,39),Size=UDim2.new(1,-14,1,-46),
    BackgroundColor3=Color3.fromRGB(16,18,22),BorderSizePixel=0,ClearTextOnFocus=false,
    MultiLine=true,TextEditable=true,Text="",TextColor3=C.text,TextSize=10,
    Font=Enum.Font.Code,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,
    TextWrapped=false,ZIndex=31})
round(exportText,6)

local fpsValues={15,24,30,60,120}
local fpsIndex=3
local selectedFPS=fpsValues[fpsIndex]
local rigType="Unknown"
local previewModel=nil
local previewRoot=nil
local previewJoints={}
local sourceJoints={}
local jointNames={}
local frames={}
local selectedFrame=1
local isRecording=false
local isPlaying=false
local recordConn=nil
local playConn=nil
local recordStart=0
local accumulator=0
local initialRoot=nil
local playbackPosition=0
local playStart=0
local playOffset=0
local undoStack,redoStack={},{}
local MAX_HISTORY,MAX_FRAMES=30,4000

local function statusText(t,col) status.Text=t; status.TextColor3=col or C.muted end
local function detectRig(character)
    local hum=character:FindFirstChildOfClass("Humanoid")
    if hum and hum.RigType==Enum.HumanoidRigType.R6 then return "R6" end
    if hum and hum.RigType==Enum.HumanoidRigType.R15 then return "R15" end
    if character:FindFirstChild("UpperTorso") or character:FindFirstChild("LowerTorso") then return "R15" end
    if character:FindFirstChild("Torso") then return "R6" end
    return "Custom"
end
local function isJoint(x)
    return x:IsA("Motor6D") or x:IsA("AnimationConstraint")
end
local function jointKey(j)
    local p=j.Parent
    local parentName=(p and p.Name) or "?"
    local part0,part1="",""
    pcall(function() if j.Part0 then part0=j.Part0.Name end end)
    pcall(function() if j.Part1 then part1=j.Part1.Name end end)
    return parentName.."/"..j.Name.."/"..part0.."/"..part1
end
local function clearPreview()
    if previewModel then previewModel:Destroy() end
    previewModel=nil; previewRoot=nil; previewJoints={}; sourceJoints={}; jointNames={}
end
local function buildPreview()
    local character=player.Character
    if not character then return false,"Player character is not loaded." end
    local hum=character:FindFirstChildOfClass("Humanoid")
    if not hum then return false,"Character has no Humanoid." end
    rigType=detectRig(character)
    local ok,clone=pcall(function()
        local oldArchivable=character.Archivable
        character.Archivable=true
        local c=character:Clone()
        character.Archivable=oldArchivable
        return c
    end)
    if not ok or not clone then return false,"Could not clone current character." end

    clone.Name="AnimationPreview_"..rigType
    for _,d in ipairs(clone:GetDescendants()) do
        if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Tool")
            or d:IsA("Accessory") or d:IsA("Shirt") or d:IsA("Pants")
            or d:IsA("ShirtGraphic") or d:IsA("BodyColors")
            or d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then
            d:Destroy()
        elseif d:IsA("BasePart") then
            d.Color=C.gray
            d.Material=Enum.Material.SmoothPlastic
            d.Transparency=0
            d.CanCollide=false; d.CanTouch=false; d.CanQuery=false
            d.Massless=true
        end
    end
    local previewHum=clone:FindFirstChildOfClass("Humanoid")
    if previewHum then
        for _,d in ipairs(previewHum:GetChildren()) do
            if d:IsA("Animator") then d:Destroy() end
        end
        previewHum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
        previewHum.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
    end
    local root=clone:FindFirstChild("HumanoidRootPart") or clone.PrimaryPart
    if not root or not root:IsA("BasePart") then clone:Destroy(); return false,"No HumanoidRootPart in character." end
    for _,d in ipairs(clone:GetDescendants()) do
        if d:IsA("BasePart") then d.Anchored=false end
    end
    clone.Parent=world
    previewModel=clone; previewRoot=root
    local boxCF,boxSize=clone:GetBoundingBox()
    clone:PivotTo(CFrame.new(0,0,0))
    local _,size=clone:GetBoundingBox()
    local maxDim=math.max(size.X,size.Y,size.Z)
    local distance=math.max(6,maxDim*1.65)
    camera.CFrame=CFrame.lookAt(Vector3.new(0,size.Y*.48,distance),Vector3.new(0,size.Y*.48,0))
    for _,d in ipairs(clone:GetDescendants()) do
        if isJoint(d) then
            local key=jointKey(d)
            if not previewJoints[key] then
                previewJoints[key]=d
                table.insert(jointNames,key)
            end
        end
    end
    table.sort(jointNames)
    info.Text="RIG: "..rigType.."  ·  "..#jointNames.." JOINTS  ·  CLONED PLAYER"
    info.TextColor3=C.green
    return true
end
local function cloneFrames(src)
    local out={}
    for i,f in ipairs(src) do
        local j={}
        for k,v in pairs(f.Joints) do j[k]=v end
        out[i]={Time=f.Time,Root=f.Root,Joints=j}
    end
    return out
end
local function pushUndo()
    table.insert(undoStack,cloneFrames(frames))
    if #undoStack>MAX_HISTORY then table.remove(undoStack,1) end
    table.clear(redoStack)
end
local function setHistory()
    undoBtn.BackgroundTransparency=#undoStack==0 and .35 or 0
    redoBtn.BackgroundTransparency=#redoStack==0 and .35 or 0
end
local function applyPose(rootCF,joints)
    if not previewModel or not previewRoot then return end
    previewModel:PivotTo(CFrame.new(0,0,0)*(rootCF or CFrame.identity))
    for key,j in pairs(previewJoints) do
        local value=joints and joints[key]
        pcall(function() j.Transform=value or CFrame.identity end)
    end
end
local function applyFrame(i)
    local f=frames[i]
    if f then applyPose(f.Root,f.Joints) else applyPose(CFrame.identity,nil) end
end
local function findSource()
    local char=player.Character
    if not char then return nil,nil,"Character unavailable." end
    local root=char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
    if not root then return nil,nil,"HumanoidRootPart unavailable." end
    local found={}
    for _,d in ipairs(char:GetDescendants()) do
        if isJoint(d) then
            local key=jointKey(d)
            found[key]=d
        end
    end
    if next(found)==nil then return nil,nil,"No supported animation joints found." end
    return root,found
end
local function renderTimeline()
    timeline:ClearAllChildren()
    timelineTitle.Text="KEYFRAMES · "..#frames.."  ·  "..#jointNames.." JOINTS"
    local rowH=22
    local labelW=112
    local colW=28
    local width=math.max(260,#frames*colW+labelW+8)
    local height=math.max(70,#jointNames*rowH+30)
    timeline.CanvasSize=UDim2.fromOffset(width,height)
    local head=label(timeline,"FRAME",UDim2.fromOffset(labelW,22),UDim2.fromOffset(4,2),9,C.muted)
    for i=1,#frames do
        local x=labelW+(i-1)*colW
        local cell=make("TextButton",timeline,{Size=UDim2.fromOffset(colW-2,20),Position=UDim2.fromOffset(x,2),
            BackgroundColor3=i==selectedFrame and C.blue or C.panel2,BorderSizePixel=0,
            Text=tostring(i),TextSize=8,Font=Enum.Font.GothamBold,TextColor3=C.text})
        round(cell,4)
        cell.Activated:Connect(function()
            if isPlaying then isPlaying=false; if playConn then playConn:Disconnect(); playConn=nil end end
            selectedFrame=i; playbackPosition=frames[i].Time; applyFrame(i); renderTimeline()
        end)
    end
    for ji,key in ipairs(jointNames) do
        local y=24+(ji-1)*rowH
        local short=key
        if #short>17 then short=string.sub(short,1,16).."…" end
        label(timeline,short,UDim2.fromOffset(labelW-5,rowH),UDim2.fromOffset(4,y),8,C.muted)
        for fi=1,#frames do
            local x=labelW+(fi-1)*colW
            local marker=make("TextButton",timeline,{Size=UDim2.fromOffset(9,9),
                Position=UDim2.fromOffset(x+8,y+6),BackgroundColor3=fi==selectedFrame and C.yellow or C.blue,
                BorderSizePixel=0,Text="",AutoButtonColor=false})
            marker.Rotation=45
            marker.Activated:Connect(function()
                selectedFrame=fi; playbackPosition=frames[fi].Time; applyFrame(fi); renderTimeline()
            end)
        end
    end
    setHistory()
end
local function sample()
    if #frames>=MAX_FRAMES then
        isRecording=false
        if recordConn then recordConn:Disconnect(); recordConn=nil end
        statusText("Stopped: frame safety limit reached.",C.red); return
    end
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or not initialRoot then return end
    local pose={}
    for key,j in pairs(sourceJoints) do
        local ok,value=pcall(function() return j.Transform end)
        if ok and typeof(value)=="CFrame" then pose[key]=value end
    end
    table.insert(frames,{Time=os.clock()-recordStart,Root=initialRoot:ToObjectSpace(root.CFrame),Joints=pose})
    selectedFrame=#frames
    statusText(string.format("RECORDING · %d frames · %.2fs",#frames,frames[#frames].Time),C.red)
end
local function stopRecord()
    if not isRecording then return end
    isRecording=false
    if recordConn then recordConn:Disconnect(); recordConn=nil end
    recordBtn.Text="● RECORD"
    if #frames>0 then selectedFrame=1; applyFrame(1) end
    renderTimeline()
    statusText("Recording stopped · "..#frames.." frames",C.green)
end
local function startRecord()
    if isRecording then return end
    if not previewModel then
        local ok,msg=buildPreview()
        if not ok then statusText(msg,C.red); return end
    end
    if isPlaying then isPlaying=false; if playConn then playConn:Disconnect(); playConn=nil end end
    local root,joints,msg=findSource()
    if not root then statusText(msg,C.red); return end
    frames={}; selectedFrame=1; playbackPosition=0
    undoStack={}; redoStack={}
    sourceJoints=joints; initialRoot=root.CFrame
    recordStart=os.clock(); accumulator=0; isRecording=true
    recordBtn.Text="● REC…"
    sample()
    local interval=1/selectedFPS
    recordConn=RunService.PreSimulation:Connect(function(dt)
        if not isRecording then return end
        if not player.Character or not player.Character.Parent then stopRecord(); return end
        accumulator+=dt
        if accumulator>=interval then accumulator%=interval; sample() end
    end)
    renderTimeline()
end
local function stopPlay()
    isPlaying=false
    if playConn then playConn:Disconnect(); playConn=nil end
end
local function play()
    if #frames==0 then statusText("Record an animation first.",C.red); return end
    stopPlay()
    local startIndex=math.clamp(selectedFrame,1,#frames)
    if playbackPosition<=0 then playbackPosition=frames[startIndex].Time end
    playOffset=playbackPosition; playStart=os.clock(); isPlaying=true
    playConn=RunService.PreRender:Connect(function()
        if not isPlaying then return end
        local t=playOffset+(os.clock()-playStart)
        if t>=frames[#frames].Time then
            applyFrame(#frames); selectedFrame=#frames; playbackPosition=frames[#frames].Time
            stopPlay(); renderTimeline(); statusText("Playback finished",C.green); return
        end
        playbackPosition=t
        local a,b=frames[1],frames[#frames]
        for i=1,#frames-1 do
            if frames[i+1].Time>=t then a=frames[i]; b=frames[i+1]; break end
        end
        local span=math.max(b.Time-a.Time,.00001)
        local alpha=math.clamp((t-a.Time)/span,0,1)
        local root=a.Root:Lerp(b.Root,alpha)
        local joints={}
        for _,key in ipairs(jointNames) do
            local ja=a.Joints[key] or CFrame.identity
            local jb=b.Joints[key] or CFrame.identity
            joints[key]=ja:Lerp(jb,alpha)
        end
        applyPose(root,joints)
    end)
    statusText("Playing preview…",C.green)
end
local function deleteKey()
    if #frames==0 or not frames[selectedFrame] then statusText("Select a keyframe.",C.red); return end
    stopPlay(); pushUndo(); table.remove(frames,selectedFrame)
    selectedFrame=math.clamp(selectedFrame,1,math.max(1,#frames))
    if frames[selectedFrame] then playbackPosition=frames[selectedFrame].Time; applyFrame(selectedFrame)
    else playbackPosition=0; applyPose(CFrame.identity,nil) end
    renderTimeline(); statusText("Keyframe deleted · Undo available",C.yellow)
end
local function undo()
    if #undoStack==0 then return end
    table.insert(redoStack,cloneFrames(frames)); frames=table.remove(undoStack)
    selectedFrame=math.clamp(selectedFrame,1,math.max(1,#frames)); stopPlay()
    applyFrame(selectedFrame); renderTimeline(); statusText("Undo complete",C.green)
end
local function redo()
    if #redoStack==0 then return end
    table.insert(undoStack,cloneFrames(frames)); frames=table.remove(redoStack)
    selectedFrame=math.clamp(selectedFrame,1,math.max(1,#frames)); stopPlay()
    applyFrame(selectedFrame); renderTimeline(); statusText("Redo complete",C.green)
end
local function cfCode(cf)
    local values={cf:GetComponents()}
    for i,v in ipairs(values) do values[i]=string.format("%.6f",v) end
    return "CFrame.new("..table.concat(values,", ")..")"
end
local function makeExport()
    local out={"return {","  Format = \"MobileAnimationEditorV2\",",
        "  RigType = \""..rigType.."\",","  RequestedFPS = "..selectedFPS..",","  JointNames = {"}
    for _,key in ipairs(jointNames) do
        table.insert(out,"    "..string.format("%q",key)..",")
    end
    table.insert(out,"  },"); table.insert(out,"  Frames = {")
    for _,f in ipairs(frames) do
        table.insert(out,string.format("    { Time = %.6f, Root = %s, Joints = {",f.Time,cfCode(f.Root)))
        for _,key in ipairs(jointNames) do
            if f.Joints[key] then table.insert(out,"      ["..string.format("%q",key).."] = "..cfCode(f.Joints[key])..",") end
        end
        table.insert(out,"    } },")
    end
    table.insert(out,"  },"); table.insert(out,"}")
    return table.concat(out,"\n")
end
local function copyText(s)
    local funcs={}
    if typeof(setclipboard)=="function" then table.insert(funcs,setclipboard) end
    if typeof(toclipboard)=="function" then table.insert(funcs,toclipboard) end
    if typeof(clipboard)=="function" then table.insert(funcs,clipboard) end
    if typeof(syn)=="table" and typeof(syn.write_clipboard)=="function" then table.insert(funcs,syn.write_clipboard) end
    for _,fn in ipairs(funcs) do if pcall(fn,s) then return true end end
    return false
end
local function export()
    if #frames==0 then statusText("Nothing to export.",C.red); return end
    local text=makeExport()
    local copied=copyText(text)
    exportText.Text=text; exportPanel.Visible=true
    statusText(copied and "Export copied · "..#frames.." frames" or "Clipboard unavailable · copy from text field",
        copied and C.green or C.yellow)
end

launcher.Activated:Connect(function() main.Visible=not main.Visible end)
close.Activated:Connect(function() main.Visible=false end)
fpsBtn.Activated:Connect(function()
    fpsIndex=fpsIndex%#fpsValues+1; selectedFPS=fpsValues[fpsIndex]
    fpsBtn.Text="FPS "..selectedFPS; statusText("Target sampling rate: "..selectedFPS.." FPS")
end)
recordBtn.Activated:Connect(startRecord)
stopBtn.Activated:Connect(stopRecord)
playBtn.Activated:Connect(play)
pauseBtn.Activated:Connect(function()
    if isPlaying then
        playbackPosition=playOffset+(os.clock()-playStart); stopPlay()
        statusText("Paused",C.yellow)
    else statusText("Not playing",C.muted) end
end)
resetBtn.Activated:Connect(function()
    stopPlay(); playbackPosition=0; selectedFrame=1
    applyPose(CFrame.identity,nil); renderTimeline(); statusText("Preview reset",C.muted)
end)
deleteBtn.Activated:Connect(deleteKey)
undoBtn.Activated:Connect(undo)
redoBtn.Activated:Connect(redo)
exportBtn.Activated:Connect(export)
exportClose.Activated:Connect(function() exportPanel.Visible=false end)

local function refreshCharacter()
    stopRecord(); stopPlay(); clearPreview()
    local ok,msg=buildPreview()
    if ok then statusText("Character cloned · "..rigType.." · "..#jointNames.." joints",C.green)
    else info.Text="RIG: unavailable"; info.TextColor3=C.red; statusText(msg,C.red) end
end
player.CharacterAdded:Connect(function()
    task.wait(.5)
    frames={}; selectedFrame=1; undoStack={}; redoStack={}
    refreshCharacter(); renderTimeline()
end)

fpsBtn.Text="FPS "..selectedFPS
task.defer(function()
    local ok,msg=buildPreview()
    if ok then statusText("Ready · "..rigType.." rig detected automatically",C.green)
    else statusText(msg,C.red) end
    renderTimeline()
end)
print("[Mobile Animation Editor v2] Loaded")
