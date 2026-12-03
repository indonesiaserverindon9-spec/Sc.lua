local P, RS, UIS = game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LP = P.LocalPlayer
_G.Zuya = { openPanels = {}, tabButtons = {}, tabPages = {}, activeTab = "Movement", isRgbActive = false, mainStroke = nil, mainFrame = nil, menu = nil, toggleBtn = nil }
local Z = _G.Zuya
local function closePanel(n) if Z.openPanels[n] then Z.openPanels[n]:Destroy() Z.openPanels[n]=nil end end
local function buildZuyaFlyPanel()
    if Z.openPanels.ZuyaFly then closePanel("ZuyaFly") return end
    local main=Instance.new("ScreenGui") main.Name,main.ResetOnSpawn,main.Parent="ZuyaFlyPanel",false,LP:WaitForChild("PlayerGui") Z.openPanels.ZuyaFly=main
    local f=Instance.new("Frame") f.Size,f.Position,f.BackgroundColor3,f.BorderSizePixel,f.Active,f.Draggable,f.Parent=UDim2.new(0,200,0,100),UDim2.new(0.1,0,0.38,0),Color3.fromRGB(20,20,22),0,true,true,main
    local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(0,8) corner.Parent=f
    local stroke=Instance.new("UIStroke") stroke.Color=Color3.fromRGB(60,60,65) stroke.Thickness=2 stroke.Parent=f
    local t=Instance.new("TextLabel") t.Size,t.Position,t.BackgroundColor3,t.BorderSizePixel,t.Text,t.TextColor3,t.Font,t.TextSize,t.Parent=UDim2.new(1,0,0,24),UDim2.new(0,0,0,0),Color3.fromRGB(30,30,35),0,"ZuyaFly",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,13,f
    local cT=Instance.new("UICorner") cT.CornerRadius=UDim.new(0,8) cT.Parent=t
    local function sB(txt,x,y,w,h,c) local b=Instance.new("TextButton") b.Size,b.Position,b.BackgroundColor3,b.BorderSizePixel,b.Text,b.TextColor3,b.Font,b.TextSize,b.Parent=UDim2.new(0,w,0,h),UDim2.new(0,x,0,y),Color3.fromRGB(40,40,45),0,txt,Color3.fromRGB(200,200,200),Enum.Font.Gotham,12,f local cr=Instance.new("UICorner") cr.CornerRadius=UDim.new(0,6) cr.Parent=b return b end
    local up,down,plus,mine,onof,close=sB("UP",5,30,45,30),sB("DOWN",5,65,45,30),sB("+",55,30,40,30),sB("-",100,30,40,30),sB("Fly: OFF",145,30,50,30),sB("X",145,65,50,30)
    close.BackgroundColor3=Color3.fromRGB(180,50,50)
    local sL=Instance.new("TextLabel") sL.Size,sL.Position,sL.BackgroundColor3,sL.BorderSizePixel,sL.Text,sL.TextColor3,sL.Font,sL.TextSize,sL.Parent=UDim2.new(0,45,0,30),UDim2.new(0,55,0,65),Color3.fromRGB(30,30,35),0,"1",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,12,f
    local sCr=Instance.new("UICorner") sCr.CornerRadius=UDim.new(0,6) sCr.Parent=sL
    local speeds, nowe, tpwalking = 1, false, false
    local function setSt(e) local h=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") if not h then return end for _,s in ipairs({Enum.HumanoidStateType.Climbing,Enum.HumanoidStateType.FallingDown,Enum.HumanoidStateType.Flying,Enum.HumanoidStateType.Freefall,Enum.HumanoidStateType.GettingUp,Enum.HumanoidStateType.Jumping,Enum.HumanoidStateType.Landed,Enum.HumanoidStateType.Physics,Enum.HumanoidStateType.PlatformStanding,Enum.HumanoidStateType.Ragdoll,Enum.HumanoidStateType.Running,Enum.HumanoidStateType.RunningNoPhysics,Enum.HumanoidStateType.Seated,Enum.HumanoidStateType.StrafingNoPhysics,Enum.HumanoidStateType.Swimming}) do h:SetStateEnabled(s,e) end end
    onof.MouseButton1Down:Connect(function()
        if nowe then nowe=false setSt(true) local h=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") if h then h:ChangeState(Enum.HumanoidStateType.RunningNoPhysics) end onof.Text="Fly: OFF" onof.BackgroundColor3=Color3.fromRGB(40,40,45) return end
        nowe=true onof.Text="Fly: ON" onof.BackgroundColor3=Color3.fromRGB(0,140,80)
        for i=1,speeds do task.spawn(function() local hb=RS.Heartbeat tpwalking=true local chr=LP.Character local hum=chr and chr:FindFirstChildWhichIsA("Humanoid") while tpwalking and hb:Wait() and chr and hum and hum.Parent do if hum.MoveDirection.Magnitude>0 then chr:TranslateBy(hum.MoveDirection) end end end) end
        local Char=LP.Character if not Char then return end local Hum=Char:FindFirstChildOfClass("Humanoid")
        if Hum then local a=Char:FindFirstChild("Animate") if a then a.Disabled=true end for _,v in next,Hum:GetPlayingAnimationTracks() do v:AdjustSpeed(0) end end
        setSt(false) if Hum then Hum:ChangeState(Enum.HumanoidStateType.Swimming) end
        local part if Hum and Hum.RigType==Enum.HumanoidRigType.R6 then part=Char:FindFirstChild("Torso") else part=Char:FindFirstChild("UpperTorso") end
        if not part then return end
        local ctrl,lastctrl={f=0,b=0,l=0,r=0},{f=0,b=0,l=0,r=0} local maxs,sp=50,0
        local bg=Instance.new("BodyGyro",part) bg.P,bg.MaxTorque,bg.CFrame=9e4,Vector3.new(9e9,9e9,9e9),part.CFrame
        local bv=Instance.new("BodyVelocity",part) bv.Velocity,bv.MaxForce=Vector3.new(0,0.1,0),Vector3.new(9e9,9e9,9e9)
        if Hum then Hum.PlatformStand=true end
        while nowe do
            RS.RenderStepped:Wait() local c=LP.Character if not c then break end local h=c:FindFirstChildOfClass("Humanoid") if not h or h.Health<=0 then break end
            local md,cam=h.MoveDirection,workspace.CurrentCamera ctrl.f,ctrl.b=md:Dot(cam.CFrame.LookVector),-md:Dot(cam.CFrame.LookVector) ctrl.r,ctrl.l=md:Dot(cam.CFrame.RightVector),-md:Dot(cam.CFrame.RightVector)
            if ctrl.l+ctrl.r~=0 or ctrl.f+ctrl.b~=0 then sp=math.min(sp+0.5+(sp/maxs),maxs) lastctrl={f=ctrl.f,b=ctrl.b,l=ctrl.l,r=ctrl.r} elseif sp~=0 then sp=math.max(sp-1,0) end
            if ctrl.l+ctrl.r~=0 or ctrl.f+ctrl.b~=0 then bv.Velocity=((cam.CFrame.LookVector*(ctrl.f+ctrl.b))+((cam.CFrame*CFrame.new(ctrl.l+ctrl.r,(ctrl.f+ctrl.b)*0.2,0).p)-cam.CFrame.p))*sp
            elseif sp~=0 then bv.Velocity=((cam.CFrame.LookVector*(lastctrl.f+lastctrl.b))+((cam.CFrame*CFrame.new(lastctrl.l+lastctrl.r,(lastctrl.f+lastctrl.b)*0.2,0).p)-cam.CFrame.p))*sp
            else bv.Velocity=Vector3.new(0,0,0) end
            bg.CFrame=cam.CFrame*CFrame.Angles(-math.rad((ctrl.f+ctrl.b)*50*sp/maxs),0,0)
        end
        bg:Destroy() bv:Destroy() local c=LP.Character if c then local h=c:FindFirstChildOfClass("Humanoid") if h then h.PlatformStand=false end local a=c:FindFirstChild("Animate") if a then a.Disabled=false end end tpwalking=false onof.Text="Fly: OFF" onof.BackgroundColor3=Color3.fromRGB(40,40,45)
    end)
    local uC,dC
    up.MouseButton1Down:Connect(function() uC=up.MouseEnter:Connect(function() while uC do task.wait() local c=LP.Character local hrp=c and c:FindFirstChild("HumanoidRootPart") if hrp then hrp.CFrame=hrp.CFrame*CFrame.new(0,1,0) end end end) end)
    up.MouseLeave:Connect(function() if uC then uC:Disconnect() uC=nil end end)
    down.MouseButton1Down:Connect(function() dC=down.MouseEnter:Connect(function() while dC do task.wait() local c=LP.Character local hrp=c and c:FindFirstChild("HumanoidRootPart") if hrp then hrp.CFrame=hrp.CFrame*CFrame.new(0,-1,0) end end end) end)
    down.MouseLeave:Connect(function() if dC then dC:Disconnect() dC=nil end end)
    plus.MouseButton1Down:Connect(function() speeds=speeds+1 sL.Text=speeds if nowe then tpwalking=false for i=1,speeds do task.spawn(function() local hb=RS.Heartbeat tpwalking=true local chr=LP.Character local hum=chr and chr:FindFirstChildWhichIsA("Humanoid") while tpwalking and hb:Wait() and chr and hum and hum.Parent do if hum.MoveDirection.Magnitude>0 then chr:TranslateBy(hum.MoveDirection) end end end) end end end)
    mine.MouseButton1Down:Connect(function() if speeds==1 then sL.Text='min 1' task.wait(1) sL.Text=speeds else speeds=speeds-1 sL.Text=speeds if nowe then tpwalking=false for i=1,speeds do task.spawn(function() local hb=RS.Heartbeat tpwalking=true local chr=LP.Character local hum=chr and chr:FindFirstChildWhichIsA("Humanoid") while tpwalking and hb:Wait() and chr and hum and hum.Parent do if hum.MoveDirection.Magnitude>0 then chr:TranslateBy(hum.MoveDirection) end end end) end end end end)
    close.MouseButton1Click:Connect(function() nowe=false tpwalking=false closePanel("ZuyaFly") end)
end
local function buildZuyaSpectatePanel()
    if Z.openPanels.ZuyaSpectate then closePanel("ZuyaSpectate") return end
    local main=Instance.new("ScreenGui") main.Name,main.ResetOnSpawn,main.Parent="ZuyaSpectatePanel",false,LP:WaitForChild("PlayerGui") Z.openPanels.ZuyaSpectate=main
    local f=Instance.new("Frame") f.Size,f.Position,f.BackgroundColor3,f.BorderSizePixel,f.Active,f.Draggable,f.Parent=UDim2.new(0,220,0,260),UDim2.new(0.6,0,0.3,0),Color3.fromRGB(20,20,22),0,true,true,main
    local fC=Instance.new("UICorner") fC.CornerRadius=UDim.new(0,8) fC.Parent=f
    local fS=Instance.new("UIStroke") fS.Color=Color3.fromRGB(60,60,65) fS.Thickness=2 fS.Parent=f
    local t=Instance.new("TextLabel") t.Size,t.BackgroundColor3,t.BorderSizePixel,t.Text,t.TextColor3,t.Font,t.TextSize,t.Parent=UDim2.new(1,0,0,28),Color3.fromRGB(30,30,35),0,"ZuyaSpectate",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,13,f
    local tC=Instance.new("UICorner") tC.CornerRadius=UDim.new(0,8) tC.Parent=t
    local c=Instance.new("TextButton") c.Size,c.Position,c.BackgroundColor3,c.BorderSizePixel,c.Text,c.TextColor3,c.Font,c.Parent=UDim2.new(0,28,0,28),UDim2.new(1,-28,0,0),Color3.fromRGB(180,50,50),0,"X",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,f
    local cC=Instance.new("UICorner") cC.CornerRadius=UDim.new(0,8) cC.Parent=c
    local l=Instance.new("ScrollingFrame") l.Size,l.Position,l.BackgroundTransparency,l.BorderSizePixel,l.ScrollBarThickness,l.Parent=UDim2.new(1,-12,1,-40),UDim2.new(0,6,0,34),1,0,4,f
    local ly=Instance.new("UIListLayout") ly.Padding,ly.Parent=UDim.new(0,4),l
    local conn, currentTarget = nil, nil
    local function stopSpectate() currentTarget = nil if conn then conn:Disconnect() conn = nil end local myChar = LP.Character if myChar then local myHum = myChar:FindFirstChildOfClass("Humanoid") if myHum then workspace.CurrentCamera.CameraSubject = myHum end end end
    local function ref() 
        for _,ch in ipairs(l:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end 
        for _,p in ipairs(P:GetPlayers()) do if p~=LP then 
            local b=Instance.new("TextButton") b.Size,b.BackgroundColor3,b.BorderSizePixel,b.Text,b.TextColor3,b.Font,b.TextSize,b.Parent=UDim2.new(1,0,0,30),Color3.fromRGB(40,40,45),0,p.Name,Color3.fromRGB(200,200,200),Enum.Font.Gotham,13,l 
            local bC=Instance.new("UICorner") bC.CornerRadius=UDim.new(0,6) bC.Parent=b
            b.MouseButton1Click:Connect(function() if not p.Character then return end local targetHum = p.Character:FindFirstChildOfClass("Humanoid") if not targetHum then return end stopSpectate() currentTarget = p workspace.CurrentCamera.CameraSubject = targetHum conn = RS.RenderStepped:Connect(function() if not currentTarget or not currentTarget.Character then stopSpectate() return end local h = currentTarget.Character:FindFirstChildOfClass("Humanoid") if not h or h.Health <= 0 then stopSpectate() end end) end) 
        end end 
        l.CanvasSize = UDim2.new(0,0,0,#l:GetChildren() * 34)
    end
    local s=Instance.new("TextButton") s.Size,s.Position,s.BackgroundColor3,s.BorderSizePixel,s.Text,s.TextColor3,s.Font,s.TextSize,s.Parent=UDim2.new(1,-12,0,30),UDim2.new(0,6,1,-36),Color3.fromRGB(180,50,50),0,"Stop Spectate",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,13,f
    local sC=Instance.new("UICorner") sC.CornerRadius=UDim.new(0,6) sC.Parent=s
    s.MouseButton1Click:Connect(stopSpectate) ref() P.PlayerAdded:Connect(ref) P.PlayerRemoving:Connect(ref) c.MouseButton1Click:Connect(function() stopSpectate() closePanel("ZuyaSpectate") end)
end
local function buildZuyaTeleportPanel()
    if Z.openPanels.ZuyaTeleport then closePanel("ZuyaTeleport") return end
    local main=Instance.new("ScreenGui") main.Name,main.ResetOnSpawn,main.Parent="ZuyaTeleportPanel",false,LP:WaitForChild("PlayerGui") Z.openPanels.ZuyaTeleport=main
    local f=Instance.new("Frame") f.Size,f.Position,f.BackgroundColor3,f.BorderSizePixel,f.Active,f.Draggable,f.Parent=UDim2.new(0,220,0,200),UDim2.new(0.3,0,0.5,0),Color3.fromRGB(20,20,22),0,true,true,main
    local fC=Instance.new("UICorner") fC.CornerRadius=UDim.new(0,8) fC.Parent=f
    local fS=Instance.new("UIStroke") fS.Color=Color3.fromRGB(60,60,65) fS.Thickness=2 fS.Parent=f
    local t=Instance.new("TextLabel") t.Size,t.BackgroundColor3,t.BorderSizePixel,t.Text,t.TextColor3,t.Font,t.TextSize,t.Parent=UDim2.new(1,0,0,28),Color3.fromRGB(30,30,35),0,"ZuyaTeleport",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,13,f
    local tC=Instance.new("UICorner") tC.CornerRadius=UDim.new(0,8) tC.Parent=t
    local c=Instance.new("TextButton") c.Size,c.Position,c.BackgroundColor3,c.BorderSizePixel,c.Text,c.TextColor3,c.Font,c.Parent=UDim2.new(0,28,0,28),UDim2.new(1,-28,0,0),Color3.fromRGB(180,50,50),0,"X",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,f
    local cC=Instance.new("UICorner") cC.CornerRadius=UDim.new(0,8) cC.Parent=c
    local l=Instance.new("ScrollingFrame") l.Size,l.Position,l.BackgroundTransparency,l.BorderSizePixel,l.ScrollBarThickness,l.Parent=UDim2.new(1,-12,1,-40),UDim2.new(0,6,0,34),1,0,4,f
    local ly=Instance.new("UIListLayout") ly.Padding,ly.Parent=UDim.new(0,4),l
    local function ref() for _,ch in ipairs(l:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end for _,p in ipairs(P:GetPlayers()) do if p~=LP then local b=Instance.new("TextButton") b.Size,b.BackgroundColor3,b.BorderSizePixel,b.Text,b.TextColor3,b.Font,b.TextSize,b.Parent=UDim2.new(1,0,0,30),Color3.fromRGB(40,40,45),0,p.Name,Color3.fromRGB(200,200,200),Enum.Font.Gotham,13,l local bC=Instance.new("UICorner") bC.CornerRadius=UDim.new(0,6) bC.Parent=b b.MouseButton1Click:Connect(function() local t=p.Character and p.Character:FindFirstChild("HumanoidRootPart") local m=LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") if t and m then m.CFrame=t.CFrame+Vector3.new(0,2,0) end end) end end l.CanvasSize = UDim2.new(0,0,0,#l:GetChildren() * 34) end
    ref() P.PlayerAdded:Connect(ref) P.PlayerRemoving:Connect(ref) c.MouseButton1Click:Connect(function() closePanel("ZuyaTeleport") end)
end
local function mB(p,txt,cb,nm) 
    local b=Instance.new("TextButton") 
    b.Name,b.Size,b.BackgroundColor3,b.BorderSizePixel,b.Text,b.TextColor3,b.Font,b.TextSize,b.Parent=nm or txt,UDim2.new(1,-16,0,36),Color3.fromRGB(35,35,40),0,txt,Color3.fromRGB(220,220,220),Enum.Font.Gotham,13,p 
    local bc=Instance.new("UICorner") bc.CornerRadius=UDim.new(0,6) bc.Parent=b
    b.MouseEnter:Connect(function() TweenService:Create(b,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(50,50,55)}):Play() end)
    b.MouseLeave:Connect(function() TweenService:Create(b,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(35,35,40)}):Play() end)
    b.MouseButton1Click:Connect(cb) 
    return b 
end
local function cT(n,cf) local p=Instance.new("ScrollingFrame") p.Name,p.Size,p.BackgroundTransparency,p.BorderSizePixel,p.ScrollBarThickness,p.CanvasSize,p.AutomaticCanvasSize,p.Visible,p.Parent=n,UDim2.new(1,0,1,0),1,0,4,UDim2.new(0,0,0,0),Enum.AutomaticSize.Y,(n==Z.activeTab),cf Z.tabPages[n]=p local l=Instance.new("UIListLayout") l.Padding,l.Parent=UDim.new(0,8),p local pd=Instance.new("UIPadding") pd.PaddingTop,pd.PaddingLeft,pd.PaddingRight,pd.Parent=UDim.new(0,10),UDim.new(0,10),UDim.new(0,10),p end
local function sT(n) 
    Z.activeTab=n 
    for tn,pg in pairs(Z.tabPages) do pg.Visible=(tn==n) end 
    for tn,bt in pairs(Z.tabButtons) do 
        if tn==n then bt.BackgroundColor3=Color3.fromRGB(50,50,60) bt.TextColor3=Color3.fromRGB(255,255,255) else bt.BackgroundColor3=Color3.fromRGB(25,25,28) bt.TextColor3=Color3.fromRGB(150,150,150) end 
    end 
end
local function bM()
    local pg=LP:WaitForChild("PlayerGui") 
    Z.menu=Instance.new("ScreenGui") Z.menu.Name,Z.menu.ResetOnSpawn,Z.menu.Parent="ZuyaScript",false,pg
    Z.mainFrame=Instance.new("Frame") Z.mainFrame.Name,Z.mainFrame.Size,Z.mainFrame.Position,Z.mainFrame.BackgroundColor3,Z.mainFrame.BorderSizePixel,Z.mainFrame.Active,Z.mainFrame.Draggable,Z.mainFrame.Parent="MainFrame",UDim2.new(0,500,0,320),UDim2.new(0.5,-250,0.5,-160),Color3.fromRGB(15,15,18),0,true,true,Z.menu
    local fC=Instance.new("UICorner") fC.CornerRadius=UDim.new(0,10) fC.Parent=Z.mainFrame
    Z.mainStroke=Instance.new("UIStroke") Z.mainStroke.Color=Color3.fromRGB(50,50,60) Z.mainStroke.Thickness=2 Z.mainStroke.Parent=Z.mainFrame
    
    Z.toggleBtn=Instance.new("TextButton") 
    Z.toggleBtn.Size,Z.toggleBtn.Position,Z.toggleBtn.BackgroundColor3,Z.toggleBtn.BorderSizePixel,Z.toggleBtn.Text,Z.toggleBtn.TextColor3,Z.toggleBtn.Font,Z.toggleBtn.TextSize,Z.toggleBtn.Parent=UDim2.new(0,40,0,40),UDim2.new(0,20,0.5,-20),Color3.fromRGB(50,120,200),0,"Z",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,20,Z.menu 
    local tC=Instance.new("UICorner") tC.CornerRadius=UDim.new(1,0) tC.Parent=Z.toggleBtn
    Z.toggleBtn.Visible = false
    
    local t=Instance.new("TextLabel") t.Size,t.BackgroundTransparency,t.Text,t.TextColor3,t.Font,t.TextSize,t.Parent=UDim2.new(1,0,0,40),1,"Zuya Script",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,16,Z.mainFrame
    local cb=Instance.new("TextButton") cb.Size,cb.Position,cb.BackgroundColor3,cb.BorderSizePixel,cb.Text,cb.TextColor3,cb.Font,cb.TextSize,cb.Parent=UDim2.new(0,30,0,30),UDim2.new(1,-40,0,5),Color3.fromRGB(180,50,50),0,"X",Color3.fromRGB(255,255,255),Enum.Font.GothamBold,14,Z.mainFrame 
    local cbC=Instance.new("UICorner") cbC.CornerRadius=UDim.new(0,6) cbC.Parent=cb
    cb.MouseButton1Click:Connect(function() Z.mainFrame.Visible=false Z.toggleBtn.Visible=true end)
    Z.toggleBtn.MouseButton1Click:Connect(function() Z.mainFrame.Visible=true Z.toggleBtn.Visible=false end)
    
    local sb=Instance.new("Frame") sb.Name,sb.Size,sb.Position,sb.BackgroundColor3,sb.BorderSizePixel,sb.Parent="Sidebar",UDim2.new(0,120,1,-40),UDim2.new(0,0,0,40),Color3.fromRGB(20,20,24),0,Z.mainFrame
    local sbC=Instance.new("UICorner") sbC.CornerRadius=UDim.new(0,10) sbC.Parent=sb
    local sl=Instance.new("UIListLayout") sl.Padding,sl.Parent=UDim.new(0,4),sb 
    local sp=Instance.new("UIPadding") sp.PaddingTop,sp.PaddingLeft,sp.PaddingRight,sp.Parent=UDim.new(0,10),UDim.new(0,10),UDim.new(0,10),sb
    local ct=Instance.new("Frame") ct.Name,ct.Size,ct.Position,ct.BackgroundColor3,ct.BorderSizePixel,ct.Parent="Content",UDim2.new(1,-120,1,-40),UDim2.new(0,120,0,40),Color3.fromRGB(15,15,18),0,Z.mainFrame
    local tabs={"Movement","Visual","Combat","Misc","Settings"}
    for _,tn in ipairs(tabs) do 
        local bt=Instance.new("TextButton") bt.Size,bt.Position,bt.BackgroundColor3,bt.BorderSizePixel,bt.Text,bt.TextColor3,bt.Font,bt.TextSize,bt.Parent=UDim2.new(1,0,0,34),UDim2.new(0,0,0,0),Color3.fromRGB(25,25,28),0,tn,Color3.fromRGB(150,150,150),Enum.Font.Gotham,13,sb 
        local btC=Instance.new("UICorner") btC.CornerRadius=UDim.new(0,6) btC.Parent=bt
        Z.tabButtons[tn]=bt 
        bt.MouseButton1Click:Connect(function() sT(tn) end) 
    end
    for _,tn in ipairs(tabs) do cT(tn,ct) end
    mB(Z.tabPages.Movement,"ZuyaFly",function() buildZuyaFlyPanel() end,"ZuyaFly")
    mB(Z.tabPages.Movement,"ZuyaSpectate",function() buildZuyaSpectatePanel() end,"ZuyaSpectate")
    mB(Z.tabPages.Movement,"ZuyaTeleport",function() buildZuyaTeleportPanel() end,"ZuyaTeleport")
    mB(Z.tabPages.Visual,"ESP Player (isi sendiri)",function() end,"ESP") 
    mB(Z.tabPages.Visual,"Fullbright (isi sendiri)",function() end,"Fullbright")
    mB(Z.tabPages.Combat,"Aimbot (isi sendiri)",function() end,"Aimbot") 
    mB(Z.tabPages.Combat,"Hitbox (isi sendiri)",function() end,"Hitbox")
    mB(Z.tabPages.Misc,"Infinite Jump (isi sendiri)",function() end,"InfJump") 
    mB(Z.tabPages.Misc,"Teleport (isi sendiri)",function() end,"Teleport")
    local function makeColorBtn(txt, color, xPos)
        local b=Instance.new("TextButton") 
        b.Size,b.Position,b.BackgroundColor3,b.BorderSizePixel,b.Text,b.TextColor3,b.Font,b.TextSize,b.Parent=UDim2.new(0,60,0,30),UDim2.new(0,xPos,0,10),color,0,txt,Color3.fromRGB(255,255,255),Enum.Font.GothamBold,12,Z.tabPages.Settings
        local bc=Instance.new("UICorner") bc.CornerRadius=UDim.new(0,4) bc.Parent=b
        b.MouseButton1Click:Connect(function()
            Z.mainStroke.Color=color
            Z.isRgbActive = false
            local activeColor = Color3.new(color.R * 0.5, color.G * 0.5, color.B * 0.5)
            for tn,bt in pairs(Z.tabButtons) do if tn==Z.activeTab then bt.BackgroundColor3 = activeColor end end
        end)
    end
    local stTitle=Instance.new("TextLabel") 
    stTitle.Size,stTitle.Position,stTitle.BackgroundTransparency,stTitle.Text,stTitle.TextColor3,stTitle.Font,stTitle.TextSize,stTitle.Parent=UDim2.new(1,0,0,24),UDim2.new(0,0,0,0),1,"Pilih Warna Garis (Tema)",Color3.fromRGB(200,200,200),Enum.Font.GothamBold,13,Z.tabPages.Settings
    makeColorBtn("Biru", Color3.fromRGB(50,120,200), 0)
    makeColorBtn("Merah", Color3.fromRGB(180,50,50), 65)
    makeColorBtn("Hijau", Color3.fromRGB(50,150,50), 130)
    makeColorBtn("Ungu", Color3.fromRGB(120,50,180), 195)
    makeColorBtn("Kuning", Color3.fromRGB(180,180,50), 260)
    local bgTitle=Instance.new("TextLabel") 
    bgTitle.Size,bgTitle.Position,bgTitle.BackgroundTransparency,bgTitle.Text,bgTitle.TextColor3,bgTitle.Font,bgTitle.TextSize,bgTitle.Parent=UDim2.new(1,0,0,24),UDim2.new(0,0,0,40),1,"Pilih Warna Background",Color3.fromRGB(200,200,200),Enum.Font.GothamBold,13,Z.tabPages.Settings
    local function makeBgBtn(txt, color, xPos)
        local b=Instance.new("TextButton") 
        b.Size,b.Position,b.BackgroundColor3,b.BorderSizePixel,b.Text,b.TextColor3,b.Font,b.TextSize,b.Parent=UDim2.new(0,60,0,30),UDim2.new(0,xPos,0,70),color,0,txt,Color3.fromRGB(255,255,255),Enum.Font.GothamBold,12,Z.tabPages.Settings
        local bc=Instance.new("UICorner") bc.CornerRadius=UDim.new(0,4) bc.Parent=b
        b.MouseButton1Click:Connect(function() Z.mainFrame.BackgroundColor3=color end)
    end
    makeBgBtn("Hitam", Color3.fromRGB(15,15,18), 0)
    makeBgBtn("Biru", Color3.fromRGB(15,20,35), 65)
    makeBgBtn("Merah", Color3.fromRGB(35,15,15), 130)
    makeBgBtn("Hijau", Color3.fromRGB(15,35,20), 195)
    makeBgBtn("Ungu", Color3.fromRGB(25,15,35), 260)
    local rgbBtn = mB(Z.tabPages.Settings,"Garis RGB (Nyala/Mati)",function() 
        Z.isRgbActive = not Z.isRgbActive 
        if Z.isRgbActive then rgbBtn.Text = "Garis RGB: NYALA" rgbBtn.BackgroundColor3 = Color3.fromRGB(50,150,50) else rgbBtn.Text = "Garis RGB (Nyala/Mati)" rgbBtn.BackgroundColor3 = Color3.fromRGB(35,35,40) Z.mainStroke.Color = Color3.fromRGB(50,50,60) end
    end,"RgbBtn")
    sT("Movement")
end
RS.RenderStepped:Connect(function() if Z.isRgbActive and Z.mainStroke then Z.mainStroke.Color = Color3.fromHSV((tick() % 5) / 5, 0.8, 1) end end)
UIS.InputBegan:Connect(function(i,g) if g then return end if i.KeyCode==Enum.KeyCode.RightShift then local gui=LP:FindFirstChild("PlayerGui"):FindFirstChild("ZuyaScript") if gui then if Z.mainFrame.Visible then Z.mainFrame.Visible=false Z.toggleBtn.Visible=true else Z.mainFrame.Visible=true Z.toggleBtn.Visible=false end end end end)
bM()
