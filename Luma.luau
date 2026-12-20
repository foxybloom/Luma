local players = game:GetService("Players")
local light = game:GetService("Lighting")
local input = game:GetService("UserInputService")
local player = assert(players.LocalPlayer, "Run on the client")
local parent = player:WaitForChild("PlayerGui")
local old = parent:FindFirstChild("LumaPanel")
if old then old:Destroy() end

local function make(class, parentObject, props)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parentObject
    return obj
end
local gui = make("ScreenGui", parent, {Name="LumaPanel", ResetOnSpawn=false})
local panel = make("Frame", gui, {Position=UDim2.fromOffset(14,48), Size=UDim2.fromOffset(296,330), BackgroundColor3=Color3.fromRGB(21,22,32)})
make("UICorner",panel,{})
local function label(parentObject, caption,x,y,w,callback)
    local b = make(callback and "TextButton" or "TextLabel",parentObject,{
        Text=caption, Position=UDim2.fromOffset(x,y), Size=UDim2.fromOffset(w,30),
        BackgroundTransparency=callback and 0 or 1, BackgroundColor3=Color3.fromRGB(69,57,124),
        TextColor3=Color3.fromRGB(245,242,255), Font=Enum.Font.GothamMedium, TextSize=14})
    if callback then
        make("UICorner",b,{})
        b.Activated:Connect(callback)
    end
    return b
end
local function toggle() panel.Visible=not panel.Visible end
label(gui,"LUMA",14,10,78,toggle)
label(panel,"LUMA   /   Визуал",12,8,200)
label(panel,"−",242,8,40,toggle)
local cc = make("ColorCorrectionEffect",light,{Name="LumaColor"})
local bloom = make("BloomEffect",light,{Name="LumaGlow",Intensity=0,Threshold=1.2,Size=28})
local cam = workspace.CurrentCamera
while not cam do
    workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
    cam=workspace.CurrentCamera
end
local initialFov=cam.FieldOfView
local initialTime=light.ClockTime
local refresh={}
local function row(i,title,obj,key,step,low,high)
    local y=44+(i-1)*39
    local field=label(panel,"",56,y,184)
    local function update()
        field.Text=title.."   "..string.format("%.2f",obj[key])
    end
    refresh[i]=update
    local function change(direction)
        obj[key]=math.clamp(obj[key]+direction*step,low,high)
        update()
    end
    label(panel,"−",14,y,40,function() change(-1) end)
    label(panel,"+",242,y,40,function() change(1) end)
    update()
end
row(1,"FOV",cam,"FieldOfView",5,1,120)
row(2,"Время (ч)",light,"ClockTime",0.5,0,23.99)
row(3,"Яркость",cc,"Brightness",0.05,-1,1)
row(4,"Контраст",cc,"Contrast",0.05,-1,1)
row(5,"Насыщенность",cc,"Saturation",0.1,-1,1)
row(6,"Свечение",bloom,"Intensity",0.1,0,3)
local function reset()
    cam.FieldOfView=initialFov
    light.ClockTime=initialTime
    cc.Brightness=0
    cc.Contrast=0
    cc.Saturation=0
    bloom.Intensity=0
    for _,update in ipairs(refresh) do update() end
end
label(panel,"Сброс",14,284,128,reset)
local hotkey=input.InputBegan:Connect(function(key,processed)
    if not processed and key.KeyCode==Enum.KeyCode.RightShift then toggle() end
end)
local function cleanup()
    hotkey:Disconnect()
    reset()
    cc:Destroy()
    bloom:Destroy()
end
gui.Destroying:Connect(cleanup)
label(panel,"Выйти",152,284,130,function() gui:Destroy() end)
