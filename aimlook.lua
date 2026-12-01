-- ==========================================
-- PRIVATE SCRIPT INTERFACE (HUB + NEW FULL AIMBOT)
-- Includes: VIP Rejoin Bypass, Bulletproof ESP, Anti-Duplicate, Perfect Mouse Unlock
-- Features: Middle Click Toggle, Revertible FPS Boost, Flawless High-Tree Leaves Hider (Geometry Floating Filter)
-- VERSION: V16 (Rock-Solid UI Fix + iOS Toggle Cards & Lighting Options & First Person Zoom)
-- ==========================================

local success, err = pcall(function()

    if _G.GhostMiniHubCleanup then
        pcall(function() _G.GhostMiniHubCleanup() end)
        task.wait(0.1)
    end

    local GlobalConnections = {}
    local Player = game.Players.LocalPlayer
    local UIS = game:GetService("UserInputService")
    local TS = game:GetService("TweenService")
    local RunService = game:GetService("RunService")
    local VirtualInputManager = game:GetService("VirtualInputManager")
    local GuiService = game:GetService("GuiService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    
    local function GetSafeGuiParent()
        local s, p = pcall(function()
            if gethui then return gethui() end
            return game:GetService("CoreGui")
        end)
        if s and p then return p end
        return Player:WaitForChild("PlayerGui")
    end

    local CoreGui = GetSafeGuiParent()

    -- ==========================================
    -- الدالة الرئيسية لتشغيل الهب
    -- ==========================================
    local function LoadMainScript()
        if CoreGui:FindFirstChild("GhostMiniHub") then
            CoreGui.GhostMiniHub:Destroy()
        end

        local ScreenGui = Instance.new("ScreenGui")
        ScreenGui.Name = "GhostMiniHub"
        ScreenGui.ResetOnSpawn = false
        ScreenGui.Parent = CoreGui

        local bgColor = Color3.fromRGB(15, 15, 15) 
        local topBarColor = Color3.fromRGB(20, 20, 20) 
        local sidebarColor = Color3.fromRGB(18, 18, 18) 
        local elementColor = Color3.fromRGB(30, 30, 30)
        local hoverColor = Color3.fromRGB(45, 45, 45)
        local textColor = Color3.fromRGB(240, 240, 240)
        local accentColor = Color3.fromRGB(255, 215, 0) 

        -- ==========================================
        -- نظام حفظ وإدارة الإضاءة والزوم
        -- ==========================================
        local Lighting = game:GetService("Lighting")
        local OriginalLighting = {}
        local isLightingSaved = false
        local flashLightLoop = nil
        local noFogLoop = nil
        
        local OriginalMinZoom = 0.5
        local OriginalMaxZoom = 128
        
        -- تأمين قراءة إعدادات الكاميرا عشان تمنع الكراش
        pcall(function()
            if Player then
                OriginalMinZoom = Player.CameraMinZoomDistance
                OriginalMaxZoom = Player.CameraMaxZoomDistance
            end
        end)
        
        local function SaveLighting()
            if not isLightingSaved then
                pcall(function()
                    OriginalLighting.Ambient = Lighting.Ambient
                    OriginalLighting.OutdoorAmbient = Lighting.OutdoorAmbient
                    OriginalLighting.Brightness = Lighting.Brightness
                    OriginalLighting.ColorShift_Bottom = Lighting.ColorShift_Bottom
                    OriginalLighting.ColorShift_Top = Lighting.ColorShift_Top
                    OriginalLighting.GlobalShadows = Lighting.GlobalShadows
                    OriginalLighting.FogEnd = Lighting.FogEnd
                    OriginalLighting.FogStart = Lighting.FogStart
                    
                    local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
                    if atmo then
                        OriginalLighting.AtmosphereDensity = atmo.Density
                    end
                end)
                isLightingSaved = true
            end
        end

        -- [ الفلتر الهندسي العبقري (مبني على فكرة اللاعب) - استثناء عشب البراون والقش الأصفر + بدون لاج ]
        local OriginalLeaves = {}
        local treeLeavesLoop = nil
        local mapChangeConn = nil
        local HideHomesteadLeaves = false
        local WorkspaceScanned = false
        local ScannedMapRef = nil
        local leafScanToken = 0

        local function isCharacterPart(part)
            local p = part.Parent
            for _ = 1, 4 do
                if not p or p == workspace then break end
                if p:FindFirstChildOfClass("Humanoid") then return true end
                p = p.Parent
            end
            return false
        end

        local function isTouchingBarnBrick(part)
            local ok, nearby = pcall(function()
                local params = OverlapParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = {part}
                return workspace:GetPartBoundsInBox(part.CFrame, part.Size + Vector3.new(3, 2, 3), params)
            end)
            if not ok or not nearby then return false end

            for _, other in ipairs(nearby) do
                if other:IsA("BasePart") and not other:IsA("Terrain") and other.Transparency < 1 then
                    if other.Material == Enum.Material.Brick then
                        return true
                    end
                end
            end
            return false
        end

        local function checkAndCacheLeaf(v)
            if not v:IsA("BasePart") or v:IsA("Terrain") then return false end
            if v.Transparency >= 1 then return false end
            if isCharacterPart(v) then return false end

            local lname = v.Name:lower()
            if string.find(lname, "hay", 1, true) then return false end

            -- فحص اللون الأخضر الحقيقي فقط (يستثني بالات القش الصفراء في البارن حتى لو خامتها Grass)
            local c = v.Color
            local isRealGreen = (c.G > c.R * 1.1 and c.G > c.B * 1.05)
            local isLeafName = (string.match(lname, "leaf") or string.match(lname, "leav")) ~= nil

            if not isRealGreen and not isLeafName then return false end

            local bottomY = v.Position.Y - (v.Size.Y / 2)

            if bottomY > 12 then
                -- استثناء وحيد: لو العشب لازق في حائط الطوب بتاع البراون ما يتخفيش
                if isTouchingBarnBrick(v) then
                    return false
                end

                if not OriginalLeaves[v] then
                    OriginalLeaves[v] = {
                        Transparency = v.Transparency,
                        CanCollide = v.CanCollide
                    }
                end
                return true
            end

            return false
        end

        local function GetActiveMapRoot()
            local rs = game:GetService("ReplicatedStorage")
            local currentMapVal = rs:FindFirstChild("CurrentMap")
            if currentMapVal and currentMapVal:IsA("ObjectValue") and currentMapVal.Value and currentMapVal.Value:IsDescendantOf(workspace) then
                return currentMapVal.Value
            end
            return workspace
        end

        local function RestoreLeaves(clearCache)
            leafScanToken = leafScanToken + 1
            local myToken = leafScanToken
            HideHomesteadLeaves = false

            if treeLeavesLoop then
                pcall(function() treeLeavesLoop:Disconnect() end)
                treeLeavesLoop = nil
            end
            if clearCache and mapChangeConn then
                pcall(function() mapChangeConn:Disconnect() end)
                mapChangeConn = nil
            end

            local restoredCount = 0
            for obj, data in pairs(OriginalLeaves) do
                if not clearCache and (HideHomesteadLeaves or leafScanToken ~= myToken) then
                    return
                end
                if obj and obj.Parent then
                    pcall(function()
                        obj.Transparency = data.Transparency
                        if data.CanCollide ~= nil then
                            obj.CanCollide = data.CanCollide
                        end
                    end)
                else
                    OriginalLeaves[obj] = nil
                end
                restoredCount = restoredCount + 1
                if not clearCache and restoredCount % 150 == 0 then
                    RunService.Heartbeat:Wait()
                end
            end

            if clearCache then
                OriginalLeaves = {}
                WorkspaceScanned = false
                ScannedMapRef = nil
            end
        end

        local MainFrame = Instance.new("Frame")
        MainFrame.Size = UDim2.new(0, 750, 0, 450)
        MainFrame.Position = UDim2.new(0.5, -375, 0.5, -225)
        MainFrame.BackgroundColor3 = bgColor
        MainFrame.BorderSizePixel = 0
        MainFrame.Active = true
        MainFrame.ClipsDescendants = true
        MainFrame.Visible = false
        MainFrame.Parent = ScreenGui

        local HubModal = Instance.new("TextButton")
        HubModal.Size = UDim2.new(0, 0, 0, 0)
        HubModal.BackgroundTransparency = 1
        HubModal.Text = ""
        HubModal.Modal = true
        HubModal.Parent = MainFrame

        local MainCorner = Instance.new("UICorner")
        MainCorner.CornerRadius = UDim.new(0, 8)
        MainCorner.Parent = MainFrame

        local MainStroke = Instance.new("UIStroke")
        MainStroke.Color = Color3.fromRGB(40, 40, 40)
        MainStroke.Thickness = 1
        MainStroke.Parent = MainFrame

        local TopBar = Instance.new("Frame")
        TopBar.Size = UDim2.new(1, 0, 0, 35)
        TopBar.BackgroundColor3 = topBarColor
        TopBar.BorderSizePixel = 0
        TopBar.Parent = MainFrame

        local TopBarLine = Instance.new("Frame")
        TopBarLine.Size = UDim2.new(1, 0, 0, 1)
        TopBarLine.Position = UDim2.new(0, 0, 1, 0)
        TopBarLine.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
        TopBarLine.BorderSizePixel = 0
        TopBarLine.Parent = TopBar

        local Title = Instance.new("TextLabel")
        Title.Size = UDim2.new(0, 200, 1, 0)
        Title.Position = UDim2.new(0, 15, 0, 0)
        Title.BackgroundTransparency = 1
        Title.Text = "واجهة السكربت الخاصه بيا"
        Title.TextColor3 = textColor
        Title.Font = Enum.Font.GothamBold
        Title.TextSize = 14
        Title.TextXAlignment = Enum.TextXAlignment.Left
        Title.Parent = TopBar

        local CloseBtn = Instance.new("TextButton")
        CloseBtn.Size = UDim2.new(0, 25, 0, 25)
        CloseBtn.Position = UDim2.new(1, -30, 0.5, -12.5)
        CloseBtn.BackgroundTransparency = 1
        CloseBtn.Text = "X"
        CloseBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
        CloseBtn.Font = Enum.Font.GothamBold
        CloseBtn.TextSize = 13
        CloseBtn.Parent = TopBar

        local MinimizeBtn = Instance.new("TextButton")
        MinimizeBtn.Size = UDim2.new(0, 25, 0, 25)
        MinimizeBtn.Position = UDim2.new(1, -55, 0.5, -12.5)
        MinimizeBtn.BackgroundTransparency = 1
        MinimizeBtn.Text = "—"
        MinimizeBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
        MinimizeBtn.Font = Enum.Font.GothamBold
        MinimizeBtn.TextSize = 13
        MinimizeBtn.Parent = TopBar

        local Sidebar = Instance.new("Frame")
        Sidebar.Size = UDim2.new(0, 140, 1, -35)
        Sidebar.Position = UDim2.new(0, 0, 0, 35)
        Sidebar.BackgroundColor3 = sidebarColor
        Sidebar.BorderSizePixel = 0
        Sidebar.Parent = MainFrame

        local SidebarLine = Instance.new("Frame")
        SidebarLine.Size = UDim2.new(0, 1, 1, -35)
        SidebarLine.Position = UDim2.new(0, 140, 0, 35)
        SidebarLine.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
        SidebarLine.BorderSizePixel = 0
        SidebarLine.Parent = MainFrame

        local SidebarLayout = Instance.new("UIListLayout")
        SidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
        SidebarLayout.Padding = UDim.new(0, 5)
        SidebarLayout.Parent = Sidebar

        local SidebarPadding = Instance.new("UIPadding")
        SidebarPadding.PaddingTop = UDim.new(0, 8)
        SidebarPadding.PaddingLeft = UDim.new(0, 8)
        SidebarPadding.PaddingRight = UDim.new(0, 8)
        SidebarPadding.Parent = Sidebar

        local function CreateCategoryButton(name, order, isActive)
            local Btn = Instance.new("TextButton")
            Btn.Size = UDim2.new(1, 0, 0, 35)
            Btn.BackgroundColor3 = elementColor
            Btn.BackgroundTransparency = isActive and 0 or 1
            Btn.Text = name
            Btn.TextColor3 = isActive and textColor or Color3.fromRGB(150, 150, 150)
            Btn.Font = Enum.Font.GothamSemibold
            Btn.TextSize = 13
            Btn.LayoutOrder = order
            Btn.AutoButtonColor = false
            Btn.Parent = Sidebar

            local Corner = Instance.new("UICorner")
            Corner.CornerRadius = UDim.new(0, 6)
            Corner.Parent = Btn

            local Accent = Instance.new("Frame")
            Accent.Size = isActive and UDim2.new(0, 3, 0.6, 0) or UDim2.new(0, 0, 0.6, 0)
            Accent.Position = UDim2.new(0, 0, 0.2, 0)
            Accent.BackgroundColor3 = accentColor
            Accent.BorderSizePixel = 0
            Accent.Visible = isActive
            Accent.Parent = Btn

            local AccentCorner = Instance.new("UICorner")
            Corner.CornerRadius = UDim.new(1, 0)
            AccentCorner.Parent = Accent

            return Btn, Accent
        end

        local CategoryBtn_Scripts, AccentLine_Scripts = CreateCategoryButton("السكربتات", 1, true)
        local CategoryBtn_VD, AccentLine_VD = CreateCategoryButton("Violence District", 2, false)

        local function CreateContentFrame(isVisible)
            local Frame = Instance.new("ScrollingFrame")
            Frame.Size = UDim2.new(1, -145, 1, -35)
            Frame.Position = UDim2.new(0, 145, 0, 35)
            Frame.BackgroundTransparency = 1
            Frame.BorderSizePixel = 0
            Frame.ScrollBarThickness = 3
            Frame.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 80)
            Frame.Visible = isVisible
            Frame.Parent = MainFrame

            local Layout = Instance.new("UIListLayout")
            Layout.SortOrder = Enum.SortOrder.LayoutOrder
            Layout.Padding = UDim.new(0, 8)
            Layout.Parent = Frame

            local Padding = Instance.new("UIPadding")
            Padding.PaddingTop = UDim.new(0, 10)
            Padding.PaddingLeft = UDim.new(0, 10)
            Padding.PaddingRight = UDim.new(0, 10)
            Padding.Parent = Frame

            -- تحديث السكرول تلقائياً بدون تعليق
            Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                Frame.CanvasSize = UDim2.new(0, 0, 0, Layout.AbsoluteContentSize.Y + 20)
            end)

            return Frame, Layout
        end

        local ContentFrame_Scripts, Layout_Scripts = CreateContentFrame(true)
        local ContentFrame_VD, Layout_VD = CreateContentFrame(false)

        -- =========================================================
        -- أزرار الواجهة والتبويبات
        -- =========================================================
        
        -- [دالة التصميم المشابهة لسكربت جوست (iOS On/Off Style) بتدعم الضغط في أي مكان في المربع وتدعم الكيبورد اختياري]
        local function CreateToggleCard(parent, titleText, descText, onToggleCallback, keyBindCode)
            local Card = Instance.new("Frame")
            Card.Size = UDim2.new(1, 0, 0, 60)
            Card.BackgroundColor3 = elementColor
            Card.Parent = parent
            Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 6)

            local Stroke = Instance.new("UIStroke")
            Stroke.Color = Color3.fromRGB(50, 50, 50)
            Stroke.Thickness = 1
            Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            Stroke.Parent = Card
            
            local Title = Instance.new("TextLabel")
            Title.Size = UDim2.new(1, -100, 0, 25)
            Title.Position = UDim2.new(0, 10, 0, 5)
            Title.BackgroundTransparency = 1
            Title.Text = titleText
            Title.TextColor3 = textColor
            Title.Font = Enum.Font.GothamBold
            Title.TextSize = 13
            Title.TextXAlignment = Enum.TextXAlignment.Left
            Title.Parent = Card
            
            local Desc = Instance.new("TextLabel")
            Desc.Size = UDim2.new(1, -100, 0, 25)
            Desc.Position = UDim2.new(0, 10, 0, 25)
            Desc.BackgroundTransparency = 1
            Desc.Text = descText
            Desc.TextColor3 = Color3.fromRGB(180, 180, 180)
            Desc.Font = Enum.Font.Gotham
            Desc.TextSize = 10
            Desc.TextXAlignment = Enum.TextXAlignment.Left
            Desc.TextWrapped = true
            Desc.Parent = Card
            
            local ToggleBtn = Instance.new("TextButton")
            ToggleBtn.Size = UDim2.new(0, 45, 0, 25)
            ToggleBtn.Position = UDim2.new(1, -55, 0.5, -12.5)
            ToggleBtn.BackgroundColor3 = Color3.fromRGB(255, 80, 80) 
            ToggleBtn.Text = "OFF"
            ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            ToggleBtn.Font = Enum.Font.GothamBold
            ToggleBtn.TextSize = 11
            ToggleBtn.Parent = Card
            Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 4)
            
            -- زر مخفي يغطي البطاقة بالكامل لسهولة الضغط
            local ClickArea = Instance.new("TextButton")
            ClickArea.Size = UDim2.new(1, 0, 1, 0)
            ClickArea.Position = UDim2.new(0, 0, 0, 0)
            ClickArea.BackgroundTransparency = 1
            ClickArea.Text = ""
            ClickArea.ZIndex = 10
            ClickArea.Parent = Card
            
            local isToggled = false
            local function fireToggle()
                isToggled = not isToggled
                ToggleBtn.Text = isToggled and "ON" or "OFF"
                ToggleBtn.BackgroundColor3 = isToggled and Color3.fromRGB(80, 255, 80) or Color3.fromRGB(255, 80, 80)
                pcall(function() onToggleCallback(isToggled) end)
            end
            
            ClickArea.MouseButton1Click:Connect(fireToggle)
            
            if keyBindCode then
                local KeyLbl = Instance.new("TextLabel")
                KeyLbl.Size = UDim2.new(0, 30, 0, 25)
                KeyLbl.Position = UDim2.new(1, -95, 0.5, -12.5)
                KeyLbl.BackgroundTransparency = 1
                KeyLbl.Text = "[ " .. keyBindCode.Name .. " ]"
                KeyLbl.TextColor3 = accentColor
                KeyLbl.Font = Enum.Font.GothamBold
                KeyLbl.TextSize = 12
                KeyLbl.Parent = Card

                table.insert(GlobalConnections, UIS.InputBegan:Connect(function(input, gpe)
                    if not gpe and input.KeyCode == keyBindCode then
                        fireToggle()
                    end
                end))
            end
            
            return Card
        end

        local function StartHideLeavesScan()
            leafScanToken = leafScanToken + 1
            local myToken = leafScanToken
            local activeRoot = GetActiveMapRoot()

            if ScannedMapRef ~= activeRoot then
                OriginalLeaves = {}
                WorkspaceScanned = false
                ScannedMapRef = activeRoot
            end

            task.spawn(function()
                if not WorkspaceScanned then
                    local descendants = activeRoot:GetDescendants()
                    local count = 0

                    for i = 1, #descendants do
                        if not HideHomesteadLeaves or leafScanToken ~= myToken then return end
                        local v = descendants[i]
                        if v:IsA("BasePart") then
                            pcall(function()
                                if checkAndCacheLeaf(v) and HideHomesteadLeaves then
                                    v.Transparency = 1
                                    v.CanCollide = false
                                end
                            end)
                            count = count + 1
                            if count % 120 == 0 then
                                RunService.Heartbeat:Wait()
                            end
                        elseif i % 250 == 0 then
                            RunService.Heartbeat:Wait()
                        end
                    end

                    if HideHomesteadLeaves and leafScanToken == myToken then
                        WorkspaceScanned = true
                    end
                else
                    local applied = 0
                    for obj, _ in pairs(OriginalLeaves) do
                        if not HideHomesteadLeaves or leafScanToken ~= myToken then return end
                        if obj and obj.Parent then
                            pcall(function()
                                obj.Transparency = 1
                                obj.CanCollide = false
                            end)
                        else
                            OriginalLeaves[obj] = nil
                        end
                        applied = applied + 1
                        if applied % 150 == 0 then
                            RunService.Heartbeat:Wait()
                        end
                    end
                end
            end)

            if not treeLeavesLoop then
                treeLeavesLoop = activeRoot.DescendantAdded:Connect(function(v)
                    if not HideHomesteadLeaves then return end
                    if v:IsA("BasePart") then
                        task.defer(function()
                            if not HideHomesteadLeaves or not v or not v.Parent then return end
                            pcall(function()
                                if HideHomesteadLeaves and checkAndCacheLeaf(v) then
                                    v.Transparency = 1
                                    v.CanCollide = false
                                end
                            end)
                        end)
                    end
                end)
            end

            if not mapChangeConn then
                local rs = game:GetService("ReplicatedStorage")
                local currentMapVal = rs:FindFirstChild("CurrentMap")
                if currentMapVal and currentMapVal:IsA("ObjectValue") then
                    mapChangeConn = currentMapVal.Changed:Connect(function()
                        OriginalLeaves = {}
                        WorkspaceScanned = false
                        ScannedMapRef = nil
                        if treeLeavesLoop then
                            pcall(function() treeLeavesLoop:Disconnect() end)
                            treeLeavesLoop = nil
                        end
                        if HideHomesteadLeaves then
                            task.delay(0.5, function()
                                if HideHomesteadLeaves then
                                    StartHideLeavesScan()
                                end
                            end)
                        end
                    end)
                end
            end
        end

        CreateToggleCard(ContentFrame_Scripts, "إخفاء شجر Homestead", "يخفي أوراق الشجر المزعجة في الماب لزيادة الأداء والرؤية.", function(state)
            HideHomesteadLeaves = state

            if state then
                StartHideLeavesScan()
            else
                task.spawn(function()
                    RestoreLeaves(false)
                end)
            end
        end, Enum.KeyCode.T)

        -- [التفعيلات الخاصة بالإضاءة والزوم بطريقة الـ iOS Style]
        CreateToggleCard(ContentFrame_Scripts, "Flashlight", "يزيد إضاءة الماب بشكل قوي لرؤية واضحة في الأماكن المظلمة.", function(state)
            if state then
                SaveLighting()
                flashLightLoop = RunService.RenderStepped:Connect(function()
                    Lighting.Ambient = Color3.fromRGB(220, 220, 220)
                    Lighting.OutdoorAmbient = Color3.fromRGB(220, 220, 220)
                    Lighting.Brightness = 4
                    Lighting.GlobalShadows = false
                end)
            else
                if flashLightLoop then flashLightLoop:Disconnect() flashLightLoop = nil end
                if isLightingSaved then
                    pcall(function()
                        Lighting.Ambient = OriginalLighting.Ambient
                        Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
                        Lighting.Brightness = OriginalLighting.Brightness
                        Lighting.GlobalShadows = OriginalLighting.GlobalShadows
                    end)
                end
            end
        end)

        CreateToggleCard(ContentFrame_Scripts, "No Fog", "يزيل الضباب والغيوم من اللعبة لزيادة مدى الرؤية والوضوح.", function(state)
            if state then
                SaveLighting()
                noFogLoop = RunService.RenderStepped:Connect(function()
                    Lighting.FogEnd = 100000
                    Lighting.FogStart = 0
                    local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
                    if atmo then atmo.Density = 0 end
                end)
            else
                if noFogLoop then noFogLoop:Disconnect() noFogLoop = nil end
                if isLightingSaved then
                    pcall(function()
                        Lighting.FogEnd = OriginalLighting.FogEnd
                        Lighting.FogStart = OriginalLighting.FogStart
                        local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
                        if atmo and OriginalLighting.AtmosphereDensity then 
                            atmo.Density = OriginalLighting.AtmosphereDensity 
                        end
                    end)
                end
            end
        end)
        
        CreateToggleCard(ContentFrame_Scripts, "Infinity Zoom", "يسمح لك بالتبعيد لمدى لا نهائي والدخول في منظور الشخص الأول (First Person).", function(state)
            pcall(function()
                if state then
                    OriginalMinZoom = Player.CameraMinZoomDistance
                    OriginalMaxZoom = Player.CameraMaxZoomDistance
                    Player.CameraMinZoomDistance = 0.5
                    Player.CameraMaxZoomDistance = 100000
                else
                    Player.CameraMinZoomDistance = OriginalMinZoom
                    Player.CameraMaxZoomDistance = OriginalMaxZoom
                end
            end)
        end)

        -- =========================================================
        -- [ سكربت الضغط السريع للهمر في ماب FTF (ON / OFF) ]
        -- =========================================================
        local HAMMER_CPS = 10
        local HAMMER_DELAY = 1 / HAMMER_CPS
        local autoHammerEnabled = false
        local isHoldingHammerClick = false
        local expectingHammerBegin = false
        local hammerBeginId = 0
        local hammerLoopToken = 0

        local function IsMouseStillHeldForHammer()
            local hwCheck = nil
            if type(ismouse1pressed) == "function" then
                local ok, res = pcall(ismouse1pressed)
                if ok then hwCheck = res end
            elseif type(isleftpressed) == "function" then
                local ok, res = pcall(isleftpressed)
                if ok then hwCheck = res end
            end

            if hwCheck == false then
                return false
            end
            return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
        end

        local function IsMouseOverHubUI(pos)
            if not MainFrame or not MainFrame.Visible then return false end
            local inset = GuiService:GetGuiInset()
            local mx = pos.X - inset.X
            local my = pos.Y - inset.Y
            local absPos = MainFrame.AbsolutePosition
            local absSize = MainFrame.AbsoluteSize
            return mx >= absPos.X and mx <= absPos.X + absSize.X
                and my >= absPos.Y and my <= absPos.Y + absSize.Y
        end

        local function StopHoldingHammer()
            isHoldingHammerClick = false
            hammerLoopToken = hammerLoopToken + 1
        end

        local function TriggerHammerSwing()
            local char = Player.Character
            if char then
                local hammer = char:FindFirstChild("Hammer") or char:FindFirstChildOfClass("Tool")
                if hammer and hammer:IsA("Tool") then
                    pcall(function()
                        hammer:Activate()
                    end)
                end
            end

            local mousePos = UIS:GetMouseLocation()
            if not IsMouseOverHubUI(mousePos) then
                hammerBeginId = hammerBeginId + 1
                local thisId = hammerBeginId
                expectingHammerBegin = true

                pcall(function()
                    VirtualInputManager:SendMouseButtonEvent(mousePos.X, mousePos.Y, 0, true, game, 0)
                end)

                task.delay(0.04, function()
                    if hammerBeginId == thisId then
                        expectingHammerBegin = false
                    end
                end)
            end
        end

        table.insert(GlobalConnections, UIS.InputBegan:Connect(function(input, gameProcessed)
            if not autoHammerEnabled or gameProcessed then return end
            if UIS:GetFocusedTextBox() then return end

            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                if expectingHammerBegin then
                    expectingHammerBegin = false
                    return
                end
                if IsMouseOverHubUI(UIS:GetMouseLocation()) then return end
                if isHoldingHammerClick then return end

                isHoldingHammerClick = true
                hammerLoopToken = hammerLoopToken + 1
                local myToken = hammerLoopToken

                task.spawn(function()
                    while autoHammerEnabled and isHoldingHammerClick and hammerLoopToken == myToken do
                        task.wait(HAMMER_DELAY)
                        if not (autoHammerEnabled and isHoldingHammerClick and hammerLoopToken == myToken) then
                            break
                        end
                        if not IsMouseStillHeldForHammer() then
                            StopHoldingHammer()
                            break
                        end
                        TriggerHammerSwing()
                    end
                end)
            end
        end))

        table.insert(GlobalConnections, UIS.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                if isHoldingHammerClick then
                    StopHoldingHammer()
                end
            end
        end))

        table.insert(GlobalConnections, RunService.RenderStepped:Connect(function()
            if isHoldingHammerClick and not IsMouseStillHeldForHammer() then
                StopHoldingHammer()
            end
        end))

        table.insert(GlobalConnections, UIS.WindowFocusReleased:Connect(function()
            if isHoldingHammerClick then
                StopHoldingHammer()
            end
        end))

        CreateToggleCard(ContentFrame_Scripts, "سكربت الهمر السريع (FTF)", "يفعّل الضغط السريع بالهمر تلقائياً عند الضغط المستمر بكليك شمال (سرعة 10).", function(state)
            autoHammerEnabled = state
            if not state then
                StopHoldingHammer()
            end
        end)

        -- =========================================================
        -- [ سكربت الضغط السريع لزر E (ON / OFF) - شغال 100% بدون تعليق ]
        -- =========================================================
        local AUTO_E_DELAY = 0.06
        local autoEEnabled = false
        local isHoldingE = false
        local isPulsingE = false
        local pendingSyntheticEEnds = 0
        local pendingSyntheticEBegins = 0
        local ePulseId = 0
        local autoELoopToken = 0
        local eHwDetector = nil

        local function DetectHardwareEKey()
            if eHwDetector ~= nil then return end
            local candidates = {
                { fn = iskeypressed, arg = 0x45 },
                { fn = iskeypressed, arg = Enum.KeyCode.E },
                { fn = iskeydown, arg = 0x45 },
                { fn = iskeydown, arg = Enum.KeyCode.E },
            }
            for _, c in ipairs(candidates) do
                if type(c.fn) == "function" then
                    local ok, res = pcall(c.fn, c.arg)
                    if ok and res == true then
                        eHwDetector = c
                        return
                    end
                end
            end
            eHwDetector = false
        end

        local function ReadHardwareEKey()
            if type(eHwDetector) == "table" then
                local ok, res = pcall(eHwDetector.fn, eHwDetector.arg)
                if ok and type(res) == "boolean" then
                    return res
                end
            end
            return nil
        end

        local function IsEKeyStillHeld()
            if UIS:GetFocusedTextBox() then
                return false
            end
            local hw = ReadHardwareEKey()
            if hw ~= nil then
                return hw
            end
            if isPulsingE then
                return true
            end
            return UIS:IsKeyDown(Enum.KeyCode.E)
        end

        local function StopHoldingE(releaseVirtualKey)
            isHoldingE = false
            isPulsingE = false
            autoELoopToken = autoELoopToken + 1
            pendingSyntheticEEnds = 0

            if releaseVirtualKey and UIS:IsKeyDown(Enum.KeyCode.E) then
                pcall(function()
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                end)
            end
        end

        local function TriggerEKeyPulse()
            ePulseId = ePulseId + 1
            local thisPulse = ePulseId
            isPulsingE = true
            pendingSyntheticEEnds = pendingSyntheticEEnds + 1
            pendingSyntheticEBegins = pendingSyntheticEBegins + 1

            pcall(function()
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)

            -- لو المستخدم ساب زر E فعلاً في نفس اللحظة نوقف فوراً بدون إرسال ضغطة جديدة
            if not autoEEnabled or not isHoldingE or ReadHardwareEKey() == false then
                StopHoldingE(false)
                return
            end

            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
            end)

            if pendingSyntheticEEnds <= 0 and pendingSyntheticEBegins <= 0 then
                isPulsingE = false
            else
                task.delay(0.035, function()
                    if ePulseId == thisPulse then
                        isPulsingE = false
                        pendingSyntheticEEnds = 0
                        pendingSyntheticEBegins = 0
                    end
                end)
            end
        end

        table.insert(GlobalConnections, UIS.InputBegan:Connect(function(input)
            if not autoEEnabled then return end
            if UIS:GetFocusedTextBox() then return end

            if input.KeyCode == Enum.KeyCode.E then
                if pendingSyntheticEBegins > 0 then
                    pendingSyntheticEBegins = pendingSyntheticEBegins - 1
                    -- لو كان المستخدم ساب الزرار بالفعل ووصلت ضغطة وهمية متأخرة، نفك الزرار فوراً
                    if not isHoldingE then
                        pcall(function()
                            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                        end)
                    end
                    return
                end

                if isHoldingE then return end

                DetectHardwareEKey()

                isHoldingE = true
                autoELoopToken = autoELoopToken + 1
                local myToken = autoELoopToken

                task.spawn(function()
                    while autoEEnabled and isHoldingE and autoELoopToken == myToken do
                        task.wait(AUTO_E_DELAY)
                        if not (autoEEnabled and isHoldingE and autoELoopToken == myToken) then
                            break
                        end
                        if not IsEKeyStillHeld() then
                            StopHoldingE(true)
                            break
                        end
                        TriggerEKeyPulse()
                    end
                end)
            end
        end))

        table.insert(GlobalConnections, UIS.InputEnded:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.E then
                if pendingSyntheticEEnds > 0 then
                    pendingSyntheticEEnds = pendingSyntheticEEnds - 1
                    return
                end
                if isHoldingE then
                    StopHoldingE(false)
                end
            end
        end))

        -- فحص مستمر كل فريم لمنع التعليق نهائياً عند رفع اليد عن الزر
        table.insert(GlobalConnections, RunService.RenderStepped:Connect(function()
            if isHoldingE and not IsEKeyStillHeld() then
                StopHoldingE(true)
            end
        end))

        table.insert(GlobalConnections, UIS.WindowFocusReleased:Connect(function()
            if isHoldingE then
                StopHoldingE(true)
            end
        end))

        CreateToggleCard(ContentFrame_Scripts, "سكربت الضغط السريع لزر E", "يكرر الضغط على زر E بسرعة تلقائياً طول ما إنت ضاغط عليه بدون تعليق (مناسب لماب FTF).", function(state)
            autoEEnabled = state
            if not state then
                StopHoldingE(true)
            end
        end)

        -- =========================================================
        -- [ نظام تتبع الأبواب المفتوحة (نقطة خضراء للمفتوح فقط بدون Exit) ]
        -- =========================================================
        local DOOR_DOT_SIZE = 15
        local DOOR_COLOR_OPEN = Color3.fromRGB(45, 235, 110)
        local doorStatusEnabled = false
        local trackedDoors = {} -- [doorModel] = { bb, conns }
        local doorMapAddedConn = nil
        local doorScanToken = 0

        local DoorDotsFolder = Instance.new("Folder")
        DoorDotsFolder.Name = "GhostDoorDots"
        DoorDotsFolder.Parent = ScreenGui

        local function GetDoorWorldHalfY(part)
            local cf = part.CFrame
            local s = part.Size
            return (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) * 0.5
        end

        local function GetDoorExactCenterOffset(doorModel, primaryTrigger, allTriggers)
            local sumX, sumZ = 0, 0
            for _, t in ipairs(allTriggers) do
                sumX = sumX + t.Position.X
                sumZ = sumZ + t.Position.Z
            end
            local centerX = sumX / #allTriggers
            local centerZ = sumZ / #allTriggers

            local minY, maxY = math.huge, -math.huge
            for _, d in ipairs(doorModel:GetDescendants()) do
                if d:IsA("BasePart") and d.Name == "DoorBoard" then
                    local hy = GetDoorWorldHalfY(d)
                    local bY = d.Position.Y - hy
                    local tY = d.Position.Y + hy
                    if bY < minY then minY = bY end
                    if tY > maxY then maxY = tY end
                end
            end

            local centerY
            if minY < maxY then
                centerY = (minY + maxY) * 0.5
            else
                centerY = primaryTrigger.Position.Y + 2.3
            end

            return Vector3.new(
                centerX - primaryTrigger.Position.X,
                centerY - primaryTrigger.Position.Y,
                centerZ - primaryTrigger.Position.Z
            )
        end

        local function ClearAllDoorDots()
            doorScanToken = doorScanToken + 1
            for model, data in pairs(trackedDoors) do
                if data.conns then
                    for _, c in ipairs(data.conns) do
                        pcall(function() c:Disconnect() end)
                    end
                end
                if data.bb then
                    pcall(function() data.bb:Destroy() end)
                end
                trackedDoors[model] = nil
            end
            if doorMapAddedConn then
                pcall(function() doorMapAddedConn:Disconnect() end)
                doorMapAddedConn = nil
            end
        end

        local function RegisterDoorModel(doorModel)
            if not doorStatusEnabled then return end
            if not doorModel or not doorModel:IsA("Model") or trackedDoors[doorModel] then return end

            local nameLower = doorModel.Name:lower()
            if string.find(nameLower, "exit", 1, true) then return end

            local triggers = {}
            local actionSigns = {}
            local sampleDoorBoard = nil

            for _, d in ipairs(doorModel:GetDescendants()) do
                if d:IsA("BasePart") and d.Name == "DoorTrigger" then
                    table.insert(triggers, d)
                    local sign = d:FindFirstChild("ActionSign")
                    if sign and sign:IsA("IntValue") then
                        table.insert(actionSigns, sign)
                    end
                elseif d:IsA("BasePart") and d.Name == "DoorBoard" and not sampleDoorBoard then
                    sampleDoorBoard = d
                end
            end

            if #triggers == 0 then return end

            local primaryTrigger = triggers[1]
            local worldOffset = GetDoorExactCenterOffset(doorModel, primaryTrigger, triggers)

            local bb = Instance.new("BillboardGui")
            bb.Name = "DoorStatusDot"
            bb.Adornee = primaryTrigger
            bb.Size = UDim2.new(0, DOOR_DOT_SIZE + 6, 0, DOOR_DOT_SIZE + 6)
            bb.StudsOffsetWorldSpace = worldOffset
            bb.AlwaysOnTop = true
            bb.LightInfluence = 0
            bb.Enabled = false
            bb.Parent = DoorDotsFolder

            local dot = Instance.new("Frame")
            dot.Size = UDim2.new(0, DOOR_DOT_SIZE, 0, DOOR_DOT_SIZE)
            dot.Position = UDim2.new(0.5, 0, 0.5, 0)
            dot.AnchorPoint = Vector2.new(0.5, 0.5)
            dot.BackgroundColor3 = DOOR_COLOR_OPEN
            dot.BorderSizePixel = 0
            dot.Parent = bb

            Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

            local dotStroke = Instance.new("UIStroke")
            dotStroke.Color = Color3.fromRGB(0, 0, 0)
            dotStroke.Thickness = 2
            dotStroke.Transparency = 0.15
            dotStroke.Parent = dot

            local doorConns = {}

            local function UpdateDoorState()
                if not doorStatusEnabled or not bb or not bb.Parent then return end
                local isOpen = false

                if #actionSigns > 0 then
                    for _, sign in ipairs(actionSigns) do
                        if sign and sign.Parent and sign.Value == 11 then
                            isOpen = true
                            break
                        end
                    end
                elseif sampleDoorBoard and sampleDoorBoard.Parent then
                    isOpen = (sampleDoorBoard.CanCollide == false)
                end

                bb.Enabled = isOpen
            end

            if #actionSigns > 0 then
                for _, sign in ipairs(actionSigns) do
                    table.insert(doorConns, sign:GetPropertyChangedSignal("Value"):Connect(UpdateDoorState))
                end
            elseif sampleDoorBoard then
                table.insert(doorConns, sampleDoorBoard:GetPropertyChangedSignal("CanCollide"):Connect(UpdateDoorState))
            end

            table.insert(doorConns, doorModel.AncestryChanged:Connect(function(_, parent)
                if not parent then
                    local entry = trackedDoors[doorModel]
                    if entry then
                        for _, c in ipairs(entry.conns) do
                            pcall(function() c:Disconnect() end)
                        end
                        if entry.bb then pcall(function() entry.bb:Destroy() end) end
                        trackedDoors[doorModel] = nil
                    end
                end
            end))

            trackedDoors[doorModel] = {
                bb = bb,
                conns = doorConns
            }

            UpdateDoorState()
        end

        local function ScanActiveMapDoors()
            ClearAllDoorDots()
            if not doorStatusEnabled then return end

            doorScanToken = doorScanToken + 1
            local myToken = doorScanToken
            local root = GetActiveMapRoot()

            task.spawn(function()
                local descendants = root:GetDescendants()
                for i = 1, #descendants do
                    if not doorStatusEnabled or doorScanToken ~= myToken then return end
                    local obj = descendants[i]
                    if obj:IsA("BasePart") and obj.Name == "DoorTrigger" and obj.Parent and obj.Parent:IsA("Model") then
                        pcall(RegisterDoorModel, obj.Parent)
                    end
                    if i % 300 == 0 then
                        task.wait()
                    end
                end
            end)

            doorMapAddedConn = root.DescendantAdded:Connect(function(obj)
                if not doorStatusEnabled then return end
                if obj:IsA("BasePart") and obj.Name == "DoorTrigger" then
                    task.delay(0.15, function()
                        if doorStatusEnabled and obj and obj.Parent and obj.Parent:IsA("Model") then
                            pcall(RegisterDoorModel, obj.Parent)
                        end
                    end)
                end
            end)
        end

        local doorCurrentMapObj = ReplicatedStorage:FindFirstChild("CurrentMap")
        if doorCurrentMapObj and doorCurrentMapObj:IsA("ObjectValue") then
            table.insert(GlobalConnections, doorCurrentMapObj.Changed:Connect(function()
                if doorStatusEnabled then
                    task.delay(0.6, function()
                        if doorStatusEnabled then
                            ScanActiveMapDoors()
                        end
                    end)
                else
                    ClearAllDoorDots()
                end
            end))
        end

        CreateToggleCard(ContentFrame_Scripts, "نقطة الأبواب المفتوحة (FTF)", "يظهر نقطة خضراء في منتصف أي باب مفتوح فقط (بدون الإكزيت وبدون لاج).", function(state)
            doorStatusEnabled = state
            if state then
                ScanActiveMapDoors()
            else
                ClearAllDoorDots()
            end
        end)

        -- =========================================================
        -- واجهة الايمبوت المدمجة (كاملة بدون نقص)
        -- =========================================================
        local function LaunchAimbotGUI()
            
            if _G.GhostAimbotCleanup then
                pcall(function() _G.GhostAimbotCleanup() end)
                task.wait(0.2)
            end

            local aim_bgColor = Color3.fromRGB(15, 25, 45)       
            local aim_topBarColor = Color3.fromRGB(10, 15, 30)   
            local aim_elementColor = Color3.fromRGB(25, 40, 70)  
            local aim_textColor = Color3.fromRGB(240, 240, 240)
            local aim_accentColor = Color3.fromRGB(255, 215, 0) 

            local GhostAimbotState = {
                Enabled = false,
                Mode = "Hold",
                Key = Enum.KeyCode.E,
                LockPart = "Head",
                Smoothness = 2,
                FOV = 300, 
                ShowFOV = false,
                SmartTarget = false, 
                DistanceLock = false, 
                ESP = false,
                ESPColor = Color3.fromRGB(255, 215, 0), 
                ESPOutlineOnly = false,
                FPSBoost = false,
                FPSCap = 60
            }

            local ESPFolder = CoreGui:FindFirstChild("GhostESPFolder_Standalone")
            if ESPFolder then ESPFolder:Destroy() end
            ESPFolder = Instance.new("Folder")
            ESPFolder.Name = "GhostESPFolder_Standalone"
            ESPFolder.Parent = CoreGui

            local Gui = Instance.new("ScreenGui")
            Gui.Name = "GhostAimbotGUI_Standalone"
            Gui.ResetOnSpawn = false
            Gui.Parent = CoreGui

            local Frame = Instance.new("Frame")
            Frame.Size = UDim2.new(0, 420, 0, 580)
            Frame.Position = UDim2.new(-0.5, 0, 0.5, -290)
            Frame.BackgroundColor3 = aim_bgColor 
            Frame.Active = true
            Frame.Draggable = true
            Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 8)
            local stroke = Instance.new("UIStroke", Frame)
            stroke.Color = Color3.fromRGB(40, 55, 80)
            stroke.Thickness = 1.5
            Frame.Parent = Gui

            local AimbotModal = Instance.new("TextButton")
            AimbotModal.Size = UDim2.new(0, 0, 0, 0)
            AimbotModal.BackgroundTransparency = 1
            AimbotModal.Text = ""
            AimbotModal.Modal = true 
            AimbotModal.Parent = Frame

            TS:Create(Frame, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0, 50, 0.5, -290)}):Play()

            local TitleBar = Instance.new("Frame")
            TitleBar.Size = UDim2.new(1, 0, 0, 45)
            TitleBar.BackgroundColor3 = aim_topBarColor
            Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 8)
            TitleBar.Parent = Frame

            local TitleLine = Instance.new("Frame")
            TitleLine.Size = UDim2.new(1, 0, 0, 2)
            TitleLine.Position = UDim2.new(0, 0, 1, 0)
            TitleLine.BackgroundColor3 = aim_accentColor
            TitleLine.BorderSizePixel = 0
            TitleLine.Parent = TitleBar

            local Title = Instance.new("TextLabel")
            Title.Size = UDim2.new(0, 200, 1, 0)
            Title.Position = UDim2.new(0, 20, 0, 0)
            Title.BackgroundTransparency = 1
            Title.Text = "AIM LOOK"
            Title.TextColor3 = aim_textColor
            Title.Font = Enum.Font.GothamBold
            Title.TextSize = 17
            Title.TextXAlignment = Enum.TextXAlignment.Left
            Title.Parent = TitleBar

            local SubTitle = Instance.new("TextLabel")
            SubTitle.Size = UDim2.new(0, 120, 1, 0)
            SubTitle.Position = UDim2.new(0, 105, 0, 0)
            SubTitle.BackgroundTransparency = 1
            SubTitle.Text = "/ by Sasuke"
            SubTitle.TextColor3 = aim_accentColor
            SubTitle.Font = Enum.Font.GothamSemibold
            SubTitle.TextSize = 14
            SubTitle.TextXAlignment = Enum.TextXAlignment.Left
            SubTitle.Parent = TitleBar

            local CloseBtn = Instance.new("TextButton")
            CloseBtn.Size = UDim2.new(0, 45, 0, 45)
            CloseBtn.Position = UDim2.new(1, -45, 0, 0)
            CloseBtn.BackgroundTransparency = 1
            CloseBtn.Text = "X"
            CloseBtn.TextColor3 = Color3.fromRGB(220, 60, 60)
            CloseBtn.Font = Enum.Font.GothamBold
            CloseBtn.TextSize = 18
            CloseBtn.Parent = TitleBar

            local fpsBoostLoop = nil 
            local aimbotConnection = nil
            local inputBeganConnection = nil
            local inputEndedConnection = nil
            local toggleUiConnection = nil

            local OriginalStates = {}
            local HiddenElements = {}
            local TerrainOrig = {}
            
            local function revertPotatoMode()
                for obj, data in pairs(OriginalStates) do
                    pcall(function()
                        if obj then
                            if data.Material then obj.Material = data.Material end
                            if data.Reflectance then obj.Reflectance = data.Reflectance end
                            if data.Enabled ~= nil then obj.Enabled = data.Enabled end
                        end
                    end)
                end
                OriginalStates = {}

                for obj, parent in pairs(HiddenElements) do
                    pcall(function()
                        if obj and parent then obj.Parent = parent end
                    end)
                end
                HiddenElements = {}
            end

            local function CleanUpAimbot()
                GhostAimbotState.Enabled = false
                GhostAimbotState.ESP = false
                GhostAimbotState.FPSBoost = false
                GhostAimbotState.SmartTarget = false
                GhostAimbotState.DistanceLock = false
                
                pcall(function() if setfpscap then setfpscap(60) end end)
                
                if fpsBoostLoop then fpsBoostLoop:Disconnect() fpsBoostLoop = nil end
                revertPotatoMode()
                
                local Terrain = workspace:FindFirstChildOfClass("Terrain")
                if Terrain then
                    pcall(function()
                        if TerrainOrig.WaterWaveSize then Terrain.WaterWaveSize = TerrainOrig.WaterWaveSize end
                        if TerrainOrig.WaterWaveSpeed then Terrain.WaterWaveSpeed = TerrainOrig.WaterWaveSpeed end
                        if TerrainOrig.WaterReflectance then Terrain.WaterReflectance = TerrainOrig.WaterReflectance end
                        if TerrainOrig.WaterTransparency then Terrain.WaterTransparency = TerrainOrig.WaterTransparency end
                        if TerrainOrig.Decoration ~= nil then pcall(function() Terrain.Decoration = TerrainOrig.Decoration end) end
                    end)
                end
                TerrainOrig = {}
                
                if aimbotConnection then aimbotConnection:Disconnect() aimbotConnection = nil end
                if inputBeganConnection then inputBeganConnection:Disconnect() inputBeganConnection = nil end
                if inputEndedConnection then inputEndedConnection:Disconnect() inputEndedConnection = nil end
                if toggleUiConnection then toggleUiConnection:Disconnect() toggleUiConnection = nil end
                
                if CoreGui:FindFirstChild("GhostAimbotGUI_Standalone") then CoreGui.GhostAimbotGUI_Standalone:Destroy() end
                if CoreGui:FindFirstChild("GhostFOVCircle_Standalone") then CoreGui.GhostFOVCircle_Standalone:Destroy() end
                if CoreGui:FindFirstChild("GhostESPFolder_Standalone") then CoreGui.GhostESPFolder_Standalone:Destroy() end
                
                _G.GhostAimbotCleanup = nil
            end
            _G.GhostAimbotCleanup = CleanUpAimbot

            CloseBtn.MouseButton1Click:Connect(function() 
                local closeAnim = TS:Create(Frame, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {Position = UDim2.new(-0.5, 0, Frame.Position.Y.Scale, Frame.Position.Y.Offset)})
                closeAnim:Play()
                closeAnim.Completed:Wait()
                CleanUpAimbot()
            end)

            local Scroll = Instance.new("ScrollingFrame")
            Scroll.Size = UDim2.new(1, 0, 1, -50)
            Scroll.Position = UDim2.new(0, 0, 0, 50)
            Scroll.BackgroundTransparency = 1
            Scroll.ScrollBarThickness = 4
            Scroll.ScrollBarImageColor3 = Color3.fromRGB(80, 100, 140)
            Scroll.Parent = Frame

            local Layout = Instance.new("UIListLayout")
            Layout.Padding = UDim.new(0, 12)
            Layout.SortOrder = Enum.SortOrder.LayoutOrder
            Layout.Parent = Scroll

            Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                Scroll.CanvasSize = UDim2.new(0, 0, 0, Layout.AbsoluteContentSize.Y + 20)
            end)

            local Pad = Instance.new("UIPadding")
            Pad.PaddingLeft = UDim.new(0, 15)
            Pad.PaddingRight = UDim.new(0, 15)
            Pad.PaddingTop = UDim.new(0, 10)
            Pad.Parent = Scroll

            local UIElements = {} 

            local function AddToggle(text, stateKey, callback)
                local btn = Instance.new("TextButton")
                btn.Size = UDim2.new(1, 0, 0, 46) 
                btn.BackgroundColor3 = aim_elementColor
                btn.Text = "    " .. text
                btn.TextColor3 = aim_textColor
                btn.Font = Enum.Font.GothamSemibold
                btn.TextSize = 15
                btn.TextXAlignment = Enum.TextXAlignment.Left
                btn.AutoButtonColor = false
                Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
                Instance.new("UIStroke", btn).Color = Color3.fromRGB(40, 55, 80)
                btn.Parent = Scroll
                
                local indicator = Instance.new("Frame")
                indicator.Size = UDim2.new(0, 20, 0, 20)
                indicator.Position = UDim2.new(1, -35, 0.5, -10)
                indicator.BackgroundColor3 = GhostAimbotState[stateKey] and aim_accentColor or Color3.fromRGB(20, 30, 50)
                Instance.new("UICorner", indicator).CornerRadius = UDim.new(0, 4)
                indicator.Parent = btn
                
                UIElements[stateKey] = indicator 
                
                btn.MouseButton1Click:Connect(function()
                    GhostAimbotState[stateKey] = not GhostAimbotState[stateKey]
                    TS:Create(indicator, TweenInfo.new(0.2), {BackgroundColor3 = GhostAimbotState[stateKey] and aim_accentColor or Color3.fromRGB(20, 30, 50)}):Play()
                    if callback then callback(GhostAimbotState[stateKey]) end
                end)
            end

            local function AddDropdown(text, options, stateKey)
                local container = Instance.new("Frame")
                container.Size = UDim2.new(1, 0, 0, 46)
                container.BackgroundTransparency = 1
                container.ClipsDescendants = true
                container.Parent = Scroll
                
                local btn = Instance.new("TextButton")
                btn.Size = UDim2.new(1, 0, 0, 46)
                btn.BackgroundColor3 = aim_elementColor
                btn.Text = "    " .. text .. ": " .. GhostAimbotState[stateKey]
                btn.TextColor3 = aim_textColor
                btn.Font = Enum.Font.GothamSemibold
                btn.TextSize = 15
                btn.TextXAlignment = Enum.TextXAlignment.Left
                btn.AutoButtonColor = false
                Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
                Instance.new("UIStroke", btn).Color = Color3.fromRGB(40, 55, 80)
                btn.Parent = container

                UIElements[stateKey] = btn 

                local arrow = Instance.new("TextLabel")
                arrow.Size = UDim2.new(0, 35, 1, 0)
                arrow.Position = UDim2.new(1, -35, 0, 0)
                arrow.BackgroundTransparency = 1
                arrow.Text = "▼"
                arrow.TextColor3 = aim_accentColor
                arrow.Font = Enum.Font.GothamBold
                arrow.TextSize = 15
                arrow.Parent = btn
                
                local dropList = Instance.new("Frame")
                dropList.Size = UDim2.new(1, 0, 0, #options * 38)
                dropList.Position = UDim2.new(0, 0, 0, 50)
                dropList.BackgroundColor3 = aim_topBarColor
                Instance.new("UICorner", dropList).CornerRadius = UDim.new(0, 6)
                Instance.new("UIStroke", dropList).Color = Color3.fromRGB(40, 55, 80)
                dropList.Parent = container
                
                local listLayout = Instance.new("UIListLayout")
                listLayout.SortOrder = Enum.SortOrder.LayoutOrder
                listLayout.Parent = dropList
                
                local isOpen = false
                btn.MouseButton1Click:Connect(function()
                    isOpen = not isOpen
                    arrow.Text = isOpen and "▲" or "▼"
                    if isOpen then
                        TS:Create(container, TweenInfo.new(0.2), {Size = UDim2.new(1, 0, 0, 50 + (#options * 38))}):Play()
                    else
                        TS:Create(container, TweenInfo.new(0.2), {Size = UDim2.new(1, 0, 0, 46)}):Play()
                    end
                end)
                
                for i, opt in ipairs(options) do
                    local optBtn = Instance.new("TextButton")
                    optBtn.Size = UDim2.new(1, 0, 0, 38)
                    optBtn.BackgroundColor3 = aim_topBarColor
                    optBtn.Text = "      " .. opt
                    optBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
                    optBtn.Font = Enum.Font.Gotham
                    optBtn.TextSize = 14
                    optBtn.TextXAlignment = Enum.TextXAlignment.Left
                    optBtn.AutoButtonColor = false
                    optBtn.Parent = dropList
                    
                    optBtn.MouseEnter:Connect(function() optBtn.TextColor3 = aim_accentColor end)
                    optBtn.MouseLeave:Connect(function() optBtn.TextColor3 = Color3.fromRGB(200, 200, 200) end)
                    
                    optBtn.MouseButton1Click:Connect(function()
                        GhostAimbotState[stateKey] = opt
                        btn.Text = "    " .. text .. ": " .. opt
                        isOpen = false
                        arrow.Text = "▼"
                        TS:Create(container, TweenInfo.new(0.2), {Size = UDim2.new(1, 0, 0, 46)}):Play()
                    end)
                end
            end

            local function AddKeybind(text, stateKey)
                local btn = Instance.new("TextButton")
                btn.Size = UDim2.new(1, 0, 0, 46)
                btn.BackgroundColor3 = aim_elementColor
                btn.Text = "    " .. text
                btn.TextColor3 = aim_textColor
                btn.Font = Enum.Font.GothamSemibold
                btn.TextSize = 15
                btn.TextXAlignment = Enum.TextXAlignment.Left
                btn.AutoButtonColor = false
                Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
                Instance.new("UIStroke", btn).Color = Color3.fromRGB(40, 55, 80)
                btn.Parent = Scroll
                
                local valText = Instance.new("TextLabel")
                valText.Size = UDim2.new(0, 80, 1, 0)
                valText.Position = UDim2.new(1, -90, 0, 0)
                valText.BackgroundTransparency = 1
                valText.Text = "[ " .. GhostAimbotState[stateKey].Name .. " ]"
                valText.TextColor3 = aim_accentColor
                valText.Font = Enum.Font.GothamBold
                valText.TextSize = 15
                valText.Parent = btn
                
                UIElements[stateKey] = valText
                
                local binding = false
                local keyConnection = nil
                btn.MouseButton1Click:Connect(function()
                    binding = true
                    valText.Text = "[ ... ]"
                    
                    if keyConnection then keyConnection:Disconnect() end
                    keyConnection = UIS.InputBegan:Connect(function(input)
                        if binding and input.UserInputType == Enum.UserInputType.Keyboard then
                            binding = false
                            GhostAimbotState[stateKey] = input.KeyCode
                            valText.Text = "[ " .. input.KeyCode.Name .. " ]"
                            keyConnection:Disconnect()
                        end
                    end)
                end)
            end

            local function AddSlider(text, min, max, stateKey, callback)
                local frame = Instance.new("Frame")
                frame.Size = UDim2.new(1, 0, 0, 60)
                frame.BackgroundColor3 = aim_elementColor
                Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)
                Instance.new("UIStroke", frame).Color = Color3.fromRGB(40, 55, 80)
                frame.Parent = Scroll
                
                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -10, 0, 30)
                lbl.Position = UDim2.new(0, 15, 0, 5)
                lbl.BackgroundTransparency = 1
                lbl.Text = text
                lbl.TextColor3 = aim_textColor
                lbl.Font = Enum.Font.GothamSemibold
                lbl.TextSize = 14
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.Parent = frame
                
                local valLbl = Instance.new("TextLabel")
                valLbl.Size = UDim2.new(0, 60, 0, 30)
                valLbl.Position = UDim2.new(1, -75, 0, 5)
                valLbl.BackgroundTransparency = 1
                valLbl.Text = tostring(GhostAimbotState[stateKey]) .. "/" .. tostring(max)
                valLbl.TextColor3 = aim_accentColor
                valLbl.Font = Enum.Font.GothamBold
                valLbl.TextSize = 14
                valLbl.TextXAlignment = Enum.TextXAlignment.Right
                valLbl.Parent = frame
                
                local bar = Instance.new("Frame")
                bar.Size = UDim2.new(1, -30, 0, 8)
                bar.Position = UDim2.new(0, 15, 0, 40)
                bar.BackgroundColor3 = aim_topBarColor
                Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
                bar.Parent = frame
                
                local fill = Instance.new("Frame")
                fill.Size = UDim2.new((GhostAimbotState[stateKey]-min)/(max-min), 0, 1, 0)
                fill.BackgroundColor3 = aim_accentColor
                Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
                fill.Parent = bar
                
                UIElements[stateKey.."_Lbl"] = valLbl
                UIElements[stateKey.."_Fill"] = fill

                local btn = Instance.new("TextButton")
                btn.Size = UDim2.new(1, 0, 1, 0)
                btn.BackgroundTransparency = 1
                btn.Text = ""
                btn.Parent = bar
                
                local dragging = false
                btn.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                    end
                end)
                btn.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                    end
                end)
                UIS.InputChanged:Connect(function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        local pos = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                        local val = math.floor(min + ((max - min) * pos))
                        GhostAimbotState[stateKey] = val
                        fill.Size = UDim2.new(pos, 0, 1, 0)
                        valLbl.Text = tostring(val) .. "/" .. tostring(max)
                        if callback then callback(val) end
                    end
                end)
            end

            local function AddColorBoard(text)
                local frame = Instance.new("Frame")
                frame.Size = UDim2.new(1, 0, 0, 75)
                frame.BackgroundColor3 = aim_elementColor
                Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)
                Instance.new("UIStroke", frame).Color = Color3.fromRGB(40, 55, 80)
                frame.Parent = Scroll
                
                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -10, 0, 25)
                lbl.Position = UDim2.new(0, 15, 0, 5)
                lbl.BackgroundTransparency = 1
                lbl.Text = text
                lbl.TextColor3 = aim_textColor
                lbl.Font = Enum.Font.GothamSemibold
                lbl.TextSize = 14
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.Parent = frame
                
                local colors = {
                    Color3.fromRGB(255, 215, 0), 
                    Color3.fromRGB(255, 50, 50),  
                    Color3.fromRGB(46, 204, 166), 
                    Color3.fromRGB(59, 145, 255), 
                    Color3.fromRGB(163, 73, 164), 
                    Color3.fromRGB(255, 255, 255) 
                }
                
                local container = Instance.new("Frame")
                container.Size = UDim2.new(1, -30, 0, 30)
                container.Position = UDim2.new(0, 15, 0, 35)
                container.BackgroundTransparency = 1
                container.Parent = frame
                
                local list = Instance.new("UIListLayout")
                list.FillDirection = Enum.FillDirection.Horizontal
                list.HorizontalAlignment = Enum.HorizontalAlignment.Center
                list.VerticalAlignment = Enum.VerticalAlignment.Center
                list.Padding = UDim.new(0, 18)
                list.Parent = container
                
                for _, color in ipairs(colors) do
                    local cBtn = Instance.new("TextButton")
                    cBtn.Size = UDim2.new(0, 28, 0, 28)
                    cBtn.BackgroundColor3 = color
                    cBtn.Text = ""
                    Instance.new("UICorner", cBtn).CornerRadius = UDim.new(1, 0)
                    local cStroke = Instance.new("UIStroke", cBtn)
                    cStroke.Color = GhostAimbotState.ESPColor == color and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0)
                    cStroke.Thickness = 2
                    cBtn.Parent = container
                    
                    cBtn.MouseButton1Click:Connect(function()
                        GhostAimbotState.ESPColor = color
                        for _, child in pairs(container:GetChildren()) do
                            if child:IsA("TextButton") then
                                child.UIStroke.Color = child.BackgroundColor3 == color and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0)
                            end
                        end
                    end)
                end
            end

            AddToggle("Aimlock", "Enabled")
            AddDropdown("Mode", {"Hold", "Toggle"}, "Mode")
            AddKeybind("Aimlock Key", "Key")
            AddDropdown("Lock Part", {"Head", "HumanoidRootPart"}, "LockPart")
            AddSlider("Smoothness", 1, 10, "Smoothness") 
            AddSlider("FOV Radius", 50, 500, "FOV") 
            AddToggle("Show FOV Circle", "ShowFOV")
            
            AddToggle("Smart Target (Closest to Player)", "SmartTarget", function(state)
                if state then
                    GhostAimbotState.DistanceLock = false
                    if UIElements["DistanceLock"] then
                        TS:Create(UIElements["DistanceLock"], TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(20, 30, 50)}):Play()
                    end
                end
            end)
            AddToggle("Lock Nearest Player (Middle Click)", "DistanceLock", function(state)
                if state then
                    GhostAimbotState.SmartTarget = false
                    if UIElements["SmartTarget"] then
                        TS:Create(UIElements["SmartTarget"], TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(20, 30, 50)}):Play()
                    end
                end
            end)

            AddToggle("ESP (Players)", "ESP")
            AddColorBoard("ESP Color Board") 
            AddToggle("ESP Outline Only (White)", "ESPOutlineOnly") 

            local space = Instance.new("Frame"); space.Size = UDim2.new(1,0,0,5); space.BackgroundTransparency = 1; space.Parent = Scroll

            local rejoinBtn = Instance.new("TextButton")
            rejoinBtn.Size = UDim2.new(1, 0, 0, 50)
            rejoinBtn.BackgroundColor3 = aim_elementColor
            rejoinBtn.Text = "Rejoin Server"
            rejoinBtn.TextColor3 = aim_textColor
            rejoinBtn.Font = Enum.Font.GothamBold
            rejoinBtn.TextSize = 15
            Instance.new("UICorner", rejoinBtn).CornerRadius = UDim.new(0, 6)
            rejoinBtn.Parent = Scroll

            rejoinBtn.MouseButton1Click:Connect(function()
                rejoinBtn.Text = "Rejoining..."
                rejoinBtn.TextColor3 = aim_accentColor
                
                if writefile then pcall(function() writefile("GhostAutoLaunchAimbot.txt", "1") end) end
                
                task.spawn(function()
                    local ts = game:GetService("TeleportService")
                    local p = game.Players.LocalPlayer
                    
                    local failConnection
                    failConnection = ts.TeleportInitFailed:Connect(function(player, teleportResult, errorMessage)
                        if player == p then
                            pcall(function() failConnection:Disconnect() end)
                            ts:Teleport(game.PlaceId, p)
                        end
                    end)
                    
                    pcall(function()
                        ts:TeleportToPlaceInstance(game.PlaceId, game.JobId, p)
                    end)
                    
                    task.wait(3)
                    rejoinBtn.Text = "Rejoin Server"
                    rejoinBtn.TextColor3 = aim_textColor
                end)
            end)

            local space2 = Instance.new("Frame"); space2.Size = UDim2.new(1,0,0,5); space2.BackgroundTransparency = 1; space2.Parent = Scroll

            local hopBtn = Instance.new("TextButton")
            hopBtn.Size = UDim2.new(1, 0, 0, 50)
            hopBtn.BackgroundColor3 = aim_elementColor
            hopBtn.Text = "Server Hop"
            hopBtn.TextColor3 = aim_textColor
            hopBtn.Font = Enum.Font.GothamBold
            hopBtn.TextSize = 15
            Instance.new("UICorner", hopBtn).CornerRadius = UDim.new(0, 6)
            hopBtn.Parent = Scroll

            hopBtn.MouseButton1Click:Connect(function()
                hopBtn.Text = "Hopping..."
                hopBtn.TextColor3 = aim_accentColor
                task.spawn(function()
                    local TPS = game:GetService("TeleportService")
                    local Http = game:GetService("HttpService")
                    local PlaceID = game.PlaceId
                    local success = pcall(function()
                        local req = game:HttpGet("https://games.roproxy.com/v1/games/"..PlaceID.."/servers/Public?sortOrder=Desc&limit=100")
                        local data = Http:JSONDecode(req)
                        local servers = {}
                        if data and data.data then
                            for _, v in pairs(data.data) do
                                if type(v) == "table" and v.playing and v.maxPlayers and v.playing < v.maxPlayers - 1 and v.id ~= game.JobId then
                                    table.insert(servers, v.id)
                                end
                            end
                        end
                        if #servers > 0 then TPS:TeleportToPlaceInstance(PlaceID, servers[math.random(1, #servers)], game.Players.LocalPlayer)
                        else TPS:Teleport(PlaceID, game.Players.LocalPlayer) end
                    end)
                    if not success then pcall(function() TPS:Teleport(PlaceID, game.Players.LocalPlayer) end) end
                    task.wait(3)
                    hopBtn.Text = "Server Hop"
                    hopBtn.TextColor3 = aim_textColor
                end)
            end)

            local space3 = Instance.new("Frame"); space3.Size = UDim2.new(1,0,0,5); space3.BackgroundTransparency = 1; space3.Parent = Scroll

            local quickSettingsBtn = Instance.new("TextButton")
            quickSettingsBtn.Size = UDim2.new(1, 0, 0, 50)
            quickSettingsBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 166)
            quickSettingsBtn.Text = "⚡ إعدادات أسطورية"
            quickSettingsBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
            quickSettingsBtn.Font = Enum.Font.GothamBold
            quickSettingsBtn.TextSize = 15
            Instance.new("UICorner", quickSettingsBtn).CornerRadius = UDim.new(0, 6)
            quickSettingsBtn.Parent = Scroll

            quickSettingsBtn.MouseButton1Click:Connect(function()
                GhostAimbotState.ShowFOV = false
                if UIElements["ShowFOV"] then UIElements["ShowFOV"].BackgroundColor3 = Color3.fromRGB(20, 30, 50) end
                
                GhostAimbotState.ESP = false
                if UIElements["ESP"] then UIElements["ESP"].BackgroundColor3 = Color3.fromRGB(20, 30, 50) end
                
                GhostAimbotState.ESPOutlineOnly = false
                if UIElements["ESPOutlineOnly"] then UIElements["ESPOutlineOnly"].BackgroundColor3 = Color3.fromRGB(20, 30, 50) end
                
                if GhostAimbotState.FPSBoost then
                    GhostAimbotState.FPSBoost = false
                    if UIElements["FPSBoost"] then UIElements["FPSBoost"].BackgroundColor3 = Color3.fromRGB(20, 30, 50) end
                    if fpsBoostLoop then fpsBoostLoop:Disconnect() fpsBoostLoop = nil end
                    revertPotatoMode()
                end

                GhostAimbotState.Enabled = true
                if UIElements["Enabled"] then UIElements["Enabled"].BackgroundColor3 = aim_accentColor end
                
                GhostAimbotState.Mode = "Toggle"
                if UIElements["Mode"] then UIElements["Mode"].Text = "    Mode: Toggle" end
                
                GhostAimbotState.Key = Enum.KeyCode.R
                if UIElements["Key"] then UIElements["Key"].Text = "[ R ]" end
                
                GhostAimbotState.LockPart = "HumanoidRootPart"
                if UIElements["LockPart"] then UIElements["LockPart"].Text = "    Lock Part: HumanoidRootPart" end
                
                GhostAimbotState.Smoothness = 10
                if UIElements["Smoothness_Fill"] then UIElements["Smoothness_Fill"].Size = UDim2.new(1, 0, 1, 0) end
                if UIElements["Smoothness_Lbl"] then UIElements["Smoothness_Lbl"].Text = "10/10" end
                
                GhostAimbotState.SmartTarget = true
                if UIElements["SmartTarget"] then UIElements["SmartTarget"].BackgroundColor3 = aim_accentColor end
                
                GhostAimbotState.DistanceLock = false
                if UIElements["DistanceLock"] then UIElements["DistanceLock"].BackgroundColor3 = Color3.fromRGB(20, 30, 50) end
                
                quickSettingsBtn.Text = "تم التفعيل بنجاح!"
                task.wait(1)
                quickSettingsBtn.Text = "⚡ إعدادات أسطورية"
            end)

            local function applyPotatoMode(v)
                pcall(function()
                    if v:IsA("BasePart") and not v:IsA("Terrain") then
                        if v.Material ~= Enum.Material.SmoothPlastic then
                            if not OriginalStates[v] then
                                OriginalStates[v] = {
                                    Material = v.Material,
                                    Reflectance = v.Reflectance
                                }
                            end
                            v.Material = Enum.Material.SmoothPlastic
                            v.Reflectance = 0
                        end
                    elseif v:IsA("Decal") or v:IsA("Texture") then
                        if v.Transparency < 1 then
                            if not HiddenElements[v] then
                                HiddenElements[v] = v.Parent
                                v.Parent = nil
                            end
                        end
                    elseif v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") or v:IsA("Fire") or v:IsA("Smoke") or v:IsA("Sparkles") then
                        if v.Enabled == true then
                            if not OriginalStates[v] then
                                OriginalStates[v] = { Enabled = v.Enabled }
                            end
                            v.Enabled = false
                        end
                    end
                end)
            end

            AddToggle("FPS Boost (Potato Mode)", "FPSBoost", function(state)
                local Terrain = workspace:FindFirstChildOfClass("Terrain")
                if state then
                    if Terrain then
                        pcall(function()
                            TerrainOrig.WaterWaveSize = Terrain.WaterWaveSize
                            TerrainOrig.WaterWaveSpeed = Terrain.WaterWaveSpeed
                            TerrainOrig.WaterReflectance = Terrain.WaterReflectance
                            TerrainOrig.WaterTransparency = Terrain.WaterTransparency
                            pcall(function() TerrainOrig.Decoration = Terrain.Decoration end)

                            Terrain.WaterWaveSize = 0
                            Terrain.WaterWaveSpeed = 0
                            Terrain.WaterReflectance = 0
                            pcall(function() Terrain.Decoration = false end)
                        end)
                    end
                    for _, v in pairs(workspace:GetDescendants()) do applyPotatoMode(v) end
                    fpsBoostLoop = workspace.DescendantAdded:Connect(function(v) applyPotatoMode(v) end)
                else
                    if fpsBoostLoop then fpsBoostLoop:Disconnect() fpsBoostLoop = nil end
                    revertPotatoMode()
                    if Terrain then
                        pcall(function()
                            if TerrainOrig.WaterWaveSize then Terrain.WaterWaveSize = TerrainOrig.WaterWaveSize end
                            if TerrainOrig.WaterWaveSpeed then Terrain.WaterWaveSpeed = TerrainOrig.WaterWaveSpeed end
                            if TerrainOrig.WaterReflectance then Terrain.WaterReflectance = TerrainOrig.WaterReflectance end
                            if TerrainOrig.WaterTransparency then Terrain.WaterTransparency = TerrainOrig.WaterTransparency end
                            if TerrainOrig.Decoration ~= nil then pcall(function() Terrain.Decoration = TerrainOrig.Decoration end) end
                        end)
                    end
                    TerrainOrig = {}
                end
            end)

            AddSlider("FPS Cap", 60, 700, "FPSCap", function(val)
                pcall(function() if setfpscap then setfpscap(val) end end)
            end)

            toggleUiConnection = UIS.InputBegan:Connect(function(input, gpe)
                if not gpe then
                    if input.KeyCode == Enum.KeyCode.RightControl then
                        if Gui then Gui.Enabled = not Gui.Enabled end
                        
                        local fovGui = CoreGui:FindFirstChild("GhostFOVCircle_Standalone")
                        if fovGui then 
                            if not Gui.Enabled then
                                fovGui.Enabled = false
                            else
                                if GhostAimbotState.ShowFOV then
                                    fovGui.Enabled = true
                                end
                            end
                        end
                    
                    elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
                        GhostAimbotState.DistanceLock = not GhostAimbotState.DistanceLock
                        GhostAimbotState.SmartTarget = not GhostAimbotState.DistanceLock
                        
                        if UIElements["DistanceLock"] then
                            TS:Create(UIElements["DistanceLock"], TweenInfo.new(0.2), {BackgroundColor3 = GhostAimbotState.DistanceLock and aim_accentColor or Color3.fromRGB(20, 30, 50)}):Play()
                        end
                        if UIElements["SmartTarget"] then
                            TS:Create(UIElements["SmartTarget"], TweenInfo.new(0.2), {BackgroundColor3 = GhostAimbotState.SmartTarget and aim_accentColor or Color3.fromRGB(20, 30, 50)}):Play()
                        end
                    end
                end
            end)

            local fovGui = Instance.new("ScreenGui")
            fovGui.Name = "GhostFOVCircle_Standalone"
            fovGui.IgnoreGuiInset = true 
            fovGui.ResetOnSpawn = false 
            fovGui.Parent = CoreGui

            local circle = Instance.new("Frame")
            circle.BackgroundTransparency = 1
            circle.AnchorPoint = Vector2.new(0.5, 0.5)
            local str = Instance.new("UIStroke", circle)
            str.Color = aim_accentColor
            str.Thickness = 1.5
            Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
            circle.Parent = fovGui

            local isTargeting = false
            local currentTarget = nil 

            local function GetClosestTarget()
                local closestDist = math.huge
                local closest = nil
                
                if GhostAimbotState.DistanceLock then
                    if not Player.Character or not Player.Character:FindFirstChild("HumanoidRootPart") then return nil end
                    local myPos = Player.Character.HumanoidRootPart.Position
                    
                    for _, plr in pairs(game.Players:GetPlayers()) do
                        if plr ~= Player and plr.Character and plr.Character:FindFirstChild(GhostAimbotState.LockPart) and plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0 then
                            local targetPart = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character[GhostAimbotState.LockPart]
                            local dist = (targetPart.Position - myPos).Magnitude
                            
                            if dist < closestDist then
                                closestDist = dist
                                closest = plr
                            end
                        end
                    end
                else
                    local mouseLoc = UIS:GetMouseLocation()
                    for _, plr in pairs(game.Players:GetPlayers()) do
                        if plr ~= Player and plr.Character and plr.Character:FindFirstChild(GhostAimbotState.LockPart) and plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0 then
                            local partPos, onScreen = workspace.CurrentCamera:WorldToViewportPoint(plr.Character[GhostAimbotState.LockPart].Position)
                            if onScreen then
                                local screenDist = (Vector2.new(partPos.X, partPos.Y) - mouseLoc).Magnitude
                                if screenDist <= GhostAimbotState.FOV then
                                    local distToUse = screenDist
                                    if GhostAimbotState.SmartTarget and Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then
                                        local myPos = Player.Character.HumanoidRootPart.Position
                                        local targetPart = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character[GhostAimbotState.LockPart]
                                        distToUse = (targetPart.Position - myPos).Magnitude
                                    end
                                    
                                    if distToUse < closestDist then
                                        closestDist = distToUse
                                        closest = plr
                                    end
                                end
                            end
                        end
                    end
                end
                
                return closest
            end

            inputBeganConnection = UIS.InputBegan:Connect(function(input, gpe)
                if not gpe and input.KeyCode == GhostAimbotState.Key then
                    if GhostAimbotState.Mode == "Hold" then 
                        isTargeting = true
                    else
                        isTargeting = not isTargeting
                        if not isTargeting then currentTarget = nil end
                    end
                end
            end)

            inputEndedConnection = UIS.InputEnded:Connect(function(input, gpe)
                if not gpe and input.KeyCode == GhostAimbotState.Key and GhostAimbotState.Mode == "Hold" then
                    isTargeting = false
                    currentTarget = nil 
                end
            end)

            aimbotConnection = RunService.RenderStepped:Connect(function()
                local mouseLoc = UIS:GetMouseLocation()
                if GhostAimbotState.ShowFOV then
                    circle.Visible = true
                    circle.Size = UDim2.new(0, GhostAimbotState.FOV * 2, 0, GhostAimbotState.FOV * 2)
                    circle.Position = UDim2.new(0, mouseLoc.X, 0, mouseLoc.Y)
                else
                    circle.Visible = false
                end
                
                for _, plr in pairs(game.Players:GetPlayers()) do
                    if plr ~= Player then
                        local char = plr.Character
                        local espName = plr.Name .. "_ESP"
                        
                        if GhostAimbotState.ESP then
                            if char and char:FindFirstChild("Humanoid") and char.Humanoid.Health > 0 then
                                local hl = ESPFolder:FindFirstChild(espName)
                                if not hl then
                                    hl = Instance.new("Highlight")
                                    hl.Name = espName
                                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                    hl.Parent = ESPFolder
                                end
                                
                                hl.Adornee = char 
                                
                                if GhostAimbotState.ESPOutlineOnly then
                                    hl.FillTransparency = 1 
                                    hl.OutlineColor = Color3.fromRGB(255, 255, 255) 
                                else
                                    hl.FillTransparency = 0.5 
                                    hl.FillColor = GhostAimbotState.ESPColor 
                                    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                                end
                                hl.Enabled = true
                            else
                                if ESPFolder:FindFirstChild(espName) then ESPFolder[espName]:Destroy() end
                            end
                        else
                            if ESPFolder:FindFirstChild(espName) then ESPFolder[espName]:Destroy() end
                        end
                    end
                end
                
                if GhostAimbotState.Enabled and isTargeting then
                    if currentTarget then
                        local char = currentTarget.Character
                        if not char or not char:FindFirstChild("Humanoid") or char.Humanoid.Health <= 0 or not char:FindFirstChild(GhostAimbotState.LockPart) then
                            currentTarget = nil
                        end
                    end
                    if not currentTarget then currentTarget = GetClosestTarget() end
                    if currentTarget and currentTarget.Character then
                        local targetPos = currentTarget.Character[GhostAimbotState.LockPart].Position
                        local cam = workspace.CurrentCamera
                        local smoothFactor = GhostAimbotState.Smoothness / 10
                        cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, targetPos), smoothFactor)
                    end
                else
                    currentTarget = nil
                end
            end)

            local dragging, dragInput, dragStart, startPos
            TitleBar.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    dragStart = input.Position
                    startPos = Frame.Position
                    input.Changed:Connect(function()
                        if input.UserInputState == Enum.UserInputState.End then dragging = false end
                    end)
                end
            end)

            TitleBar.InputChanged:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                    dragInput = input
                end
            end)

            UIS.InputChanged:Connect(function(input)
                if input == dragInput and dragging then
                    local delta = input.Position - dragStart
                    Frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                end
            end)
        end

        local function CreateScriptButton(parent, text, scriptUrl)
            local Btn = Instance.new("TextButton")
            Btn.Size = UDim2.new(1, 0, 0, 40) 
            Btn.BackgroundColor3 = elementColor
            Btn.Text = text
            Btn.TextColor3 = textColor
            Btn.Font = Enum.Font.GothamSemibold
            Btn.TextSize = 13
            Btn.AutoButtonColor = false
            Btn.Parent = parent

            local Corner = Instance.new("UICorner")
            Corner.CornerRadius = UDim.new(0, 6)
            Corner.Parent = Btn

            local Stroke = Instance.new("UIStroke")
            Stroke.Color = Color3.fromRGB(50, 50, 50)
            Stroke.Thickness = 1
            Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            Stroke.Parent = Btn

            local pulseConnection = nil
            Btn.MouseButton1Click:Connect(function()
                if pulseConnection then pulseConnection:Disconnect() end
                pcall(function()
                    Btn.Size = UDim2.new(0.98, 0, 0, 38)
                    task.wait(0.1)
                    Btn.Size = UDim2.new(1, 0, 0, 40)
                end)

                if scriptUrl == "BUILTIN_AIMBOT" then
                    LaunchAimbotGUI()
                else
                    local originalText = Btn.Text
                    Btn.Text = "جاري التحميل..."
                    Btn.TextColor3 = accentColor
                    
                    task.spawn(function()
                        local success, err = pcall(function()
                            if scriptUrl:match("^https?://") then
                                loadstring(game:HttpGet(scriptUrl))()
                            else
                                loadstring(scriptUrl)()
                            end
                        end)
                        
                        if success then
                            Btn.Text = "تم التشغيل بنجاح!"
                            Btn.TextColor3 = Color3.fromRGB(46, 204, 166)
                        else
                            Btn.Text = "فشل! (الإكسكيوتر لا يدعمه)"
                            Btn.TextColor3 = Color3.fromRGB(255, 50, 50) 
                        end
                        task.wait(2.5) 
                        Btn.Text = originalText
                        Btn.TextColor3 = textColor
                    end)
                end
            end)
            return Btn
        end

        CreateScriptButton(ContentFrame_Scripts, "ايمبوت", "BUILTIN_AIMBOT")
        CreateScriptButton(ContentFrame_Scripts, "سكربت ftf", "https://pastebin.com/raw/CBMWdfqW")
        
        CreateScriptButton(ContentFrame_VD, "ViolenceDistrict Script", "https://raw.githubusercontent.com/lixxWW/ViolenceDistrict/refs/heads/main/ViolenceDistrict.lua")

        -- =========================================================
        -- نظام التحكم في الماوس وظهور الواجهة
        -- =========================================================
        local isHubOpen = true
        
        local function ToggleHub(state)
            isHubOpen = state
            MainFrame.Visible = state
            if state then
                pcall(function()
                    UIS.MouseIconEnabled = true
                    UIS.MouseBehavior = Enum.MouseBehavior.Default
                end)
            end
        end

        local hBind = UIS.InputBegan:Connect(function(input, gpe)
            if not gpe and input.KeyCode == Enum.KeyCode.RightShift then
                ToggleHub(not isHubOpen)
            end
        end)
        table.insert(GlobalConnections, hBind)

        local tabs = {
            {btn = CategoryBtn_Scripts, accent = AccentLine_Scripts, content = ContentFrame_Scripts, layout = Layout_Scripts},
            {btn = CategoryBtn_VD, accent = AccentLine_VD, content = ContentFrame_VD, layout = Layout_VD} 
        }

        -- التعديل الجذري: تبديل الأقسام بدون Tweens عشان نمنع أي كراش
        local function SwitchTab(activeTab)
            pcall(function()
                for _, tab in ipairs(tabs) do
                    tab.btn.BackgroundTransparency = 1
                    tab.btn.TextColor3 = Color3.fromRGB(150, 150, 150)
                    tab.accent.Visible = false
                    tab.content.Visible = false
                end
                
                if activeTab then
                    activeTab.btn.BackgroundTransparency = 0
                    activeTab.btn.TextColor3 = textColor
                    activeTab.accent.Visible = true
                    activeTab.accent.Size = UDim2.new(0, 3, 0.6, 0)
                    activeTab.content.Visible = true
                end
            end)
        end

        CategoryBtn_Scripts.MouseButton1Click:Connect(function() SwitchTab(tabs[1]) end)
        CategoryBtn_VD.MouseButton1Click:Connect(function() SwitchTab(tabs[2]) end) 

        CloseBtn.MouseButton1Click:Connect(function()
            if _G.GhostMiniHubCleanup then
                pcall(function() _G.GhostMiniHubCleanup() end)
            end
        end)

        MinimizeBtn.MouseButton1Click:Connect(function()
            ToggleHub(false)
        end)

        local function AddTopBarHover(button, color)
            button.MouseEnter:Connect(function() pcall(function() TS:Create(button, tweenInfoFast, {TextColor3 = color}):Play() end) end)
            button.MouseLeave:Connect(function() pcall(function() TS:Create(button, tweenInfoFast, {TextColor3 = Color3.fromRGB(200, 200, 200)}):Play() end) end)
        end

        AddTopBarHover(CloseBtn, Color3.fromRGB(255, 50, 50))
        AddTopBarHover(MinimizeBtn, Color3.fromRGB(255, 255, 255))

        local function MakeDraggable(dragPart, targetFrame)
            local dragging, dragInput, dragStart, startPos
            dragPart.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    dragStart = input.Position
                    startPos = targetFrame.Position
                    input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
                end
            end)
            dragPart.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end)
            UIS.InputChanged:Connect(function(input)
                if input == dragInput and dragging then
                    local delta = input.Position - dragStart
                    targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                end
            end)
        end
        MakeDraggable(TopBar, MainFrame)
        
        _G.GhostMiniHubCleanup = function()
            autoHammerEnabled = false
            autoEEnabled = false
            doorStatusEnabled = false
            StopHoldingHammer()
            StopHoldingE(true)
            ClearAllDoorDots()

            for _, conn in ipairs(GlobalConnections) do
                if conn then pcall(function() conn:Disconnect() end) end
            end
            
            -- [تنظيف الإضاءة وإرجاع الماب لأصله لو قفلت السكربت خالص]
            if flashLightLoop then flashLightLoop:Disconnect() flashLightLoop = nil end
            if noFogLoop then noFogLoop:Disconnect() noFogLoop = nil end
            if isLightingSaved then
                local Lighting = game:GetService("Lighting")
                pcall(function()
                    Lighting.Ambient = OriginalLighting.Ambient
                    Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
                    Lighting.Brightness = OriginalLighting.Brightness
                    Lighting.GlobalShadows = OriginalLighting.GlobalShadows
                    Lighting.FogEnd = OriginalLighting.FogEnd
                    Lighting.FogStart = OriginalLighting.FogStart
                    local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
                    if atmo and OriginalLighting.AtmosphereDensity then 
                        atmo.Density = OriginalLighting.AtmosphereDensity 
                    end
                end)
            end
            
            -- [تنظيف الزوم وإرجاعه للطبيعي لو قفلت السكربت]
            pcall(function() 
                if OriginalMinZoom then Player.CameraMinZoomDistance = OriginalMinZoom end
                if OriginalMaxZoom then Player.CameraMaxZoomDistance = OriginalMaxZoom end
            end)

            if CoreGui:FindFirstChild("GhostMiniHub") then
                CoreGui.GhostMiniHub:Destroy()
            end
            RestoreLeaves(true)
            _G.GhostMiniHubCleanup = nil
        end

        if isfile and isfile("GhostAutoLaunchAimbot.txt") then
            pcall(function() delfile("GhostAutoLaunchAimbot.txt") end)
            LaunchAimbotGUI()
        end
        
        -- فتح الواجهة فورا
        ToggleHub(true)
        SwitchTab(tabs[1])
    end

    LoadMainScript()

end)

if not success then
    warn("Ghost Hub Error: " .. tostring(err))
else
    print("Ghost Hub Loaded Successfully!")
end
