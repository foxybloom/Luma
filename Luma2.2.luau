-- Luma 2.2 | Client LocalScript
local UIS=game:GetService("UserInputService")
local Lighting=game:GetService("Lighting")
local root=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local old=root:FindFirstChild("LumaPanel")
if old then old:Destroy() end
local function new(kind,parent,props)
    local o=Instance.new(kind)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent
    return o
end
local rgb=Color3.fromRGB
local base,card,accent,white,muted=rgb(17,19,29),rgb(36,40,56),rgb(138,244,207),rgb(244,246,255),rgb(170,179,201)
local gui=new("ScreenGui",root,{Name="LumaPanel",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local function box(parent,x,y,w,h,color)
    local f=new("Frame",parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=color,BorderSizePixel=0})
    new("UICorner",f,{CornerRadius=UDim.new(0,math.min(12,h/2))})
    return f
end
local function label(parent,x,y,w,h,s,color,size,click)
    local t=new(click and "TextButton" or "TextLabel",parent,{
        Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Text=s,
        TextColor3=color,Font=Enum.Font.GothamMedium,TextSize=size,
        TextXAlignment=click and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
        BackgroundTransparency=click and 0 or 1,BackgroundColor3=card,BorderSizePixel=0})
    if click then
        new("UICorner",t,{CornerRadius=UDim.new(0,9)})
        t.Activated:Connect(click)
    end
    return t
end
local p=box(gui,20,52,350,482,base)
local scale=new("UIScale",p,{Scale=1})
local function fit()
    local size=gui.AbsoluteSize
    scale.Scale=math.clamp(math.min((size.X-12)/350,(size.Y-50)/482),0.35,1)
    local pos=p.Position
    p.Position=UDim2.fromOffset(math.clamp(pos.X.Offset,0,math.max(0,size.X-350*scale.Scale)),
        math.clamp(pos.Y.Offset,0,math.max(0,size.Y-482*scale.Scale)))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
local drag
local run=game:GetService("RunService")
local previous,icon,mode,frame
local function enforce()
    local target=mode=="lock" and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
    if UIS.MouseBehavior~=target then UIS.MouseBehavior=target end
    local visible=mode=="free" or icon
    if UIS.MouseIconEnabled~=visible then UIS.MouseIconEnabled=visible end
end
local function cursor(nextMode)
    if nextMode and not UIS.MouseEnabled then return end
    if not nextMode then
        if frame then frame:Disconnect() frame=nil end
        if previous then
            UIS.MouseBehavior=previous
            UIS.MouseIconEnabled=icon
            previous=nil
        end
        return
    end
    if not previous then previous=UIS.MouseBehavior icon=UIS.MouseIconEnabled end
    mode=nextMode
    if not frame then frame=run.RenderStepped:Connect(enforce) end
    enforce()
end
local function toggle()
    drag=nil
    p.Visible=not p.Visible
    cursor(p.Visible and "free" or nil)
end
gui.Destroying:Connect(function() cursor(nil) end)
cursor("free")
label(gui,10,6,74,32,"LUMA",accent,14,toggle)
local header=label(p,18,6,225,42,"LUMA    /    02",accent,17)
label(p,252,11,38,30,"−",white,18,toggle)
label(p,296,11,38,30,"×",white,18,function() gui:Destroy() end)
label(p,18,52,300,18,"КАМЕРА И СВЕТ",muted,11)
label(p,18,180,300,18,"ПОСТОБРАБОТКА",muted,11)
local status=label(p,18,398,320,34,"",muted,12)
status.TextWrapped=true
local links={}
local function watch(signal,fn)
    table.insert(links,signal:Connect(fn))
end
local function draggable(target,start)
    target.Active=true
    target.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            drag={input=i,move=start(i.Position)}
            drag.move(i.Position)
        end
    end)
end
draggable(header,function(start)
    local pos=p.Position
    return function(v)
        p.Position=pos+UDim2.fromOffset(v.X-start.X,v.Y-start.Y)
        fit()
    end
end)
watch(UIS.InputChanged,function(i)
    if drag and (i==drag.input or (drag.input.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then
        drag.move(i.Position)
    end
end)
watch(UIS.InputEnded,function(i)
    if drag and (i==drag.input or i.UserInputType==Enum.UserInputType.MouseButton1) then drag=nil end
end)
watch(UIS.InputBegan,function(i,used)
    if UIS:GetFocusedTextBox() then return end
    if i.KeyCode==Enum.KeyCode.RightShift then toggle()
    elseif not p.Visible then
        if i.KeyCode==Enum.KeyCode.One then cursor("free")
        elseif i.KeyCode==Enum.KeyCode.Two then cursor("lock") end
    end
end)
local cam,original,chosen,timeBefore
local cc,bloom
local testing=false
local rows={}
local function slider(y,title,low,high,step,initial,write,formatValue)
    label(p,18,y,205,22,title,white,14)
    local value=label(p,225,y,107,22,"",accent,14)
    value.TextXAlignment=Enum.TextXAlignment.Right
    local hit=box(p,18,y+22,314,26,base)
    local track=box(hit,0,10,314,6,card)
    local fill=box(track,0,0,1,6,accent)
    local knob=box(track,0,-4,14,14,white)
    local function draw(n)
        local t=math.clamp((n-low)/(high-low),0,1)
        fill.Size=UDim2.fromScale(t,1)
        knob.Position=UDim2.new(t,-7,0,-4)
        value.Text=formatValue and formatValue(n) or string.format("%.2f",n)
    end
    draggable(hit,function()
        return function(v)
            local t=math.clamp((v.X-hit.AbsolutePosition.X)/math.max(1,hit.AbsoluteSize.X),0,1)
            local n=math.clamp(low+math.floor(t*(high-low)/step+0.5)*step,low,high)
            write(n)
            draw(n)
        end
    end)
    draw(initial)
    return draw
end
local function clock(n)
    local m=math.floor(n*60+0.5)%1440
    return string.format("%02d:%02d",math.floor(m/60),m%60)
end
rows[1]=slider(74,"Угол обзора",1,120,1,70,function(n)
    if cam then
        original=original or cam.FieldOfView
        chosen=n
        cam.FieldOfView=n
    end
end,function(n) return string.format("%.1f°",n) end)
rows[2]=slider(125,"Время суток",0,23.99,0.01,Lighting.ClockTime,function(n)
    timeBefore=timeBefore or Lighting.ClockTime
    Lighting.ClockTime=n
end,clock)
watch(Lighting:GetPropertyChangedSignal("ClockTime"),function() rows[2](Lighting.ClockTime) end)
local params={"Brightness","Contrast","Saturation","Intensity"}
local values={0,0,0,0}
local function apply()
    if not cam then status.Text="Ожидание камеры" return end
    if not cc or cc.Parent~=cam then
        if cc then cc:Destroy() end
        cc=new("ColorCorrectionEffect",cam,{Name="LumaColor"})
    end
    if not bloom or bloom.Parent~=cam then
        if bloom then bloom:Destroy() end
        bloom=new("BloomEffect",cam,{Name="LumaBloom",Threshold=0.65,Size=36})
    end
    cc.Enabled=true
    bloom.Enabled=true
    cc.TintColor=testing and rgb(255,85,85) or rgb(255,255,255)
    for i,key in ipairs(params) do
        local obj=i==4 and bloom or cc
        obj[key]=values[i]
    end
    status.Text=testing and "Тест включён. Сцена должна стать красной." or "Эффекты подключены к камере"
end
for i,name in ipairs({"Яркость","Контраст","Насыщенность","Свечение"}) do
    local index=i
    rows[i+2]=slider(202+(i-1)*49,name,i==4 and 0 or -1,i==4 and 3 or 1,0.01,0,function(n)
        values[index]=n
        apply()
    end)
end
local fovLink
local function restore()
    if original and cam and cam.Parent then cam.FieldOfView=original end
    original=nil
    if timeBefore then Lighting.ClockTime=timeBefore timeBefore=nil end
end
local function bind()
    if fovLink then fovLink:Disconnect() end
    if original and cam and cam.Parent then cam.FieldOfView=original end
    original=nil
    cam=workspace.CurrentCamera
    if cam then
        if chosen then original=cam.FieldOfView cam.FieldOfView=chosen end
        rows[1](cam.FieldOfView)
        fovLink=cam:GetPropertyChangedSignal("FieldOfView"):Connect(function() if not chosen then rows[1](cam.FieldOfView) end end)
    end
    apply()
end
watch(workspace:GetPropertyChangedSignal("CurrentCamera"),bind)
bind()
local renderKey="LumaFov_"..game:GetService("HttpService"):GenerateGUID(false)
run:BindToRenderStep(renderKey,Enum.RenderPriority.Last.Value+1,function()
    if chosen and cam and cam==workspace.CurrentCamera and math.abs(cam.FieldOfView-chosen)>0.001 then
        cam.FieldOfView=chosen
    end
end)
label(p,151,73,68,23,"Авто",accent,12,function()
    chosen=nil
    if cam and original then cam.FieldOfView=original end
    original=nil
    if cam then rows[1](cam.FieldOfView) end
end)
local test
test=label(p,16,437,155,32,"Тест цвета",accent,13,function()
    testing=not testing
    test.Text=testing and "Завершить тест" or "Тест цвета"
    apply()
end)
label(p,179,437,155,32,"Сбросить",white,13,function()
    chosen=nil
    restore()
    testing=false
    test.Text="Тест цвета"
    for i=1,4 do values[i]=0 rows[i+2](0) end
    apply()
end)
gui.Destroying:Connect(function()
    run:UnbindFromRenderStep(renderKey)
    chosen=nil
    for _,c in ipairs(links) do c:Disconnect() end
    if fovLink then fovLink:Disconnect() end
    restore()
    if cc then cc:Destroy() end
    if bloom then bloom:Destroy() end
end)

