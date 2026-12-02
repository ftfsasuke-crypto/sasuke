-- ==========================================
-- PRIVATE SCRIPT INTERFACE (HUB + NEW FULL AIMBOT)
-- Includes: VIP Rejoin Bypass, Bulletproof ESP, Anti-Duplicate, Perfect Mouse Unlock
-- Features: Middle Click Toggle, Revertible FPS Boost, Flawless High-Tree Leaves Hider (Geometry Floating Filter)
-- Integrated Tools: Homestead Leaves [T], Flashlight, No Fog, Infinity Zoom, Auto Hammer, Auto E (Fixed), Open Doors Dot, Homestead 16 Motions [X], Silent Jump [U]
-- VERSION: V25.1 (16 MOTIONS + SMOOTH START CAM + EXACT SILENT JUMP V4 [U])
-- ==========================================

local success, err = pcall(function()

    if _G.GhostMiniHubCleanup then
        pcall(function() _G.GhostMiniHubCleanup() end)
        task.wait(0.1)
    end
    if _G.GhostHomesteadMergedCleanup then pcall(_G.GhostHomesteadMergedCleanup) end
    if _G.GhostHomesteadAtticCleanup then pcall(_G.GhostHomesteadAtticCleanup) end
    if _G.GhostHomesteadRoofCleanup then pcall(_G.GhostHomesteadRoofCleanup) end
    if _G.GhostHomesteadMotion2Cleanup then pcall(_G.GhostHomesteadMotion2Cleanup) end
    if _G.GhostHomesteadStandaloneCleanup then pcall(_G.GhostHomesteadStandaloneCleanup) end
    if _G.GhostSilentJumpCleanup then pcall(_G.GhostSilentJumpCleanup) end

    local GlobalConnections = {}
    local Player = game.Players.LocalPlayer
    local UIS = game:GetService("UserInputService")
    local TS = game:GetService("TweenService")
    local RunService = game:GetService("RunService")
    local VirtualInputManager = game:GetService("VirtualInputManager")
    local GuiService = game:GetService("GuiService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local ContextActionService = game:GetService("ContextActionService")
    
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
        ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        ScreenGui.Parent = CoreGui

        -- ألوان الثيم العصري الفخم (Deep Obsidian + Electric Cyan & Gold)
        local bgColor = Color3.fromRGB(12, 16, 28)
        local topBarColor = Color3.fromRGB(9, 12, 22)
        local sidebarColor = Color3.fromRGB(10, 14, 25)
        local elementColor = Color3.fromRGB(20, 28, 46)
        local hoverColor = Color3.fromRGB(28, 40, 66)
        local borderColor = Color3.fromRGB(38, 54, 88)
        local textColor = Color3.fromRGB(242, 246, 255)
        local subTextColor = Color3.fromRGB(145, 162, 195)
        local accentColor = Color3.fromRGB(0, 200, 255)
        local goldColor = Color3.fromRGB(255, 210, 65)
        local onColor = Color3.fromRGB(46, 204, 166)
        local offColor = Color3.fromRGB(235, 78, 78)

        local tweenInfoFast = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local tweenInfoSmooth = TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        local tweenInfoClose = TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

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

        -- ==========================================
        -- الإطار الرئيسي للواجهة المطورة (Pro Modern UI)
        -- ==========================================
        local MainFrame = Instance.new("Frame")
        MainFrame.Size = UDim2.new(0, 760, 0, 470)
        MainFrame.Position = UDim2.new(0.5, -380, 0.5, -235)
        MainFrame.BackgroundColor3 = bgColor
        MainFrame.BorderSizePixel = 0
        MainFrame.Active = true
        MainFrame.ClipsDescendants = true
        MainFrame.Visible = false
        MainFrame.Parent = ScreenGui

        local MainGradient = Instance.new("UIGradient")
        MainGradient.Rotation = 135
        MainGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(17, 24, 42)),
            ColorSequenceKeypoint.new(0.55, Color3.fromRGB(12, 16, 28)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 11, 20))
        })
        MainGradient.Parent = MainFrame

        local MainUIScale = Instance.new("UIScale")
        MainUIScale.Scale = 1
        MainUIScale.Parent = MainFrame

        local HubModal = Instance.new("TextButton")
        HubModal.Size = UDim2.new(0, 0, 0, 0)
        HubModal.BackgroundTransparency = 1
        HubModal.Text = ""
        HubModal.Modal = true
        HubModal.Parent = MainFrame

        local MainCorner = Instance.new("UICorner")
        MainCorner.CornerRadius = UDim.new(0, 12)
        MainCorner.Parent = MainFrame

        local MainStroke = Instance.new("UIStroke")
        MainStroke.Color = Color3.fromRGB(36, 118, 200)
        MainStroke.Thickness = 1.5
        MainStroke.Transparency = 0.22
        MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        MainStroke.Parent = MainFrame

        -- البار العلوي (TopBar)
        local TopBar = Instance.new("Frame")
        TopBar.Size = UDim2.new(1, 0, 0, 44)
        TopBar.BackgroundColor3 = topBarColor
        TopBar.BorderSizePixel = 0
        TopBar.ZIndex = 3
        TopBar.Parent = MainFrame

        local TopBarCorner = Instance.new("UICorner")
        TopBarCorner.CornerRadius = UDim.new(0, 12)
        TopBarCorner.Parent = TopBar

        local TopBarBottomFix = Instance.new("Frame")
        TopBarBottomFix.Size = UDim2.new(1, 0, 0, 12)
        TopBarBottomFix.Position = UDim2.new(0, 0, 1, -12)
        TopBarBottomFix.BackgroundColor3 = topBarColor
        TopBarBottomFix.BorderSizePixel = 0
        TopBarBottomFix.ZIndex = 3
        TopBarBottomFix.Parent = TopBar

        local TopBarLine = Instance.new("Frame")
        TopBarLine.Size = UDim2.new(1, 0, 0, 2)
        TopBarLine.Position = UDim2.new(0, 0, 1, -1)
        TopBarLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        TopBarLine.BorderSizePixel = 0
        TopBarLine.ZIndex = 4
        TopBarLine.Parent = TopBar

        local TopLineGrad = Instance.new("UIGradient")
        TopLineGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 210, 255)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(95, 130, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(46, 204, 166))
        })
        TopLineGrad.Parent = TopBarLine

        -- حاوية العنوان (تمنع أي تداخل تلقائياً)
        local TitleHolder = Instance.new("Frame")
        TitleHolder.Size = UDim2.new(1, -110, 1, 0)
        TitleHolder.Position = UDim2.new(0, 14, 0, 0)
        TitleHolder.BackgroundTransparency = 1
        TitleHolder.ZIndex = 4
        TitleHolder.Parent = TopBar

        local TitleHolderLayout = Instance.new("UIListLayout")
        TitleHolderLayout.FillDirection = Enum.FillDirection.Horizontal
        TitleHolderLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        TitleHolderLayout.SortOrder = Enum.SortOrder.LayoutOrder
        TitleHolderLayout.Padding = UDim.new(0, 8)
        TitleHolderLayout.Parent = TitleHolder

        local TitleDot = Instance.new("Frame")
        TitleDot.Size = UDim2.new(0, 9, 0, 9)
        TitleDot.BackgroundColor3 = accentColor
        TitleDot.BorderSizePixel = 0
        TitleDot.LayoutOrder = 1
        TitleDot.ZIndex = 4
        TitleDot.Parent = TitleHolder
        Instance.new("UICorner", TitleDot).CornerRadius = UDim.new(1, 0)

        local Title = Instance.new("TextLabel")
        Title.Size = UDim2.new(0, 0, 1, 0)
        Title.AutomaticSize = Enum.AutomaticSize.X
        Title.BackgroundTransparency = 1
        Title.Text = "واجهة السكربت الخاصه بيا"
        Title.TextColor3 = textColor
        Title.Font = Enum.Font.GothamBold
        Title.TextSize = 15
        Title.TextXAlignment = Enum.TextXAlignment.Left
        Title.LayoutOrder = 2
        Title.ZIndex = 4
        Title.Parent = TitleHolder

        local HubBadge = Instance.new("TextLabel")
        HubBadge.Size = UDim2.new(0, 64, 0, 20)
        HubBadge.BackgroundColor3 = Color3.fromRGB(24, 36, 62)
        HubBadge.Text = "VIP HUB"
        HubBadge.TextColor3 = goldColor
        HubBadge.Font = Enum.Font.GothamBold
        HubBadge.TextSize = 10
        HubBadge.LayoutOrder = 3
        HubBadge.ZIndex = 4
        HubBadge.Parent = TitleHolder
        Instance.new("UICorner", HubBadge).CornerRadius = UDim.new(0, 6)
        local HubBadgeStroke = Instance.new("UIStroke", HubBadge)
        HubBadgeStroke.Color = goldColor
        HubBadgeStroke.Transparency = 0.62
        HubBadgeStroke.Thickness = 1

        local CloseBtn = Instance.new("TextButton")
        CloseBtn.Size = UDim2.new(0, 28, 0, 26)
        CloseBtn.Position = UDim2.new(1, -38, 0.5, -13)
        CloseBtn.BackgroundColor3 = Color3.fromRGB(30, 38, 58)
        CloseBtn.BackgroundTransparency = 0.45
        CloseBtn.Text = "X"
        CloseBtn.TextColor3 = Color3.fromRGB(220, 225, 235)
        CloseBtn.Font = Enum.Font.GothamBold
        CloseBtn.TextSize = 13
        CloseBtn.AutoButtonColor = false
        CloseBtn.ZIndex = 4
        CloseBtn.Parent = TopBar
        Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

        local MinimizeBtn = Instance.new("TextButton")
        MinimizeBtn.Size = UDim2.new(0, 28, 0, 26)
        MinimizeBtn.Position = UDim2.new(1, -72, 0.5, -13)
        MinimizeBtn.BackgroundColor3 = Color3.fromRGB(30, 38, 58)
        MinimizeBtn.BackgroundTransparency = 0.45
        MinimizeBtn.Text = "—"
        MinimizeBtn.TextColor3 = Color3.fromRGB(220, 225, 235)
        MinimizeBtn.Font = Enum.Font.GothamBold
        MinimizeBtn.TextSize = 13
        MinimizeBtn.AutoButtonColor = false
        MinimizeBtn.ZIndex = 4
        MinimizeBtn.Parent = TopBar
        Instance.new("UICorner", MinimizeBtn).CornerRadius = UDim.new(0, 6)

        -- القائمة الجانبية (Sidebar)
        local Sidebar = Instance.new("Frame")
        Sidebar.Size = UDim2.new(0, 168, 1, -44)
        Sidebar.Position = UDim2.new(0, 0, 0, 44)
        Sidebar.BackgroundColor3 = sidebarColor
        Sidebar.BorderSizePixel = 0
        Sidebar.ZIndex = 2
        Sidebar.Parent = MainFrame

        local SidebarLine = Instance.new("Frame")
        SidebarLine.Size = UDim2.new(0, 1, 1, -44)
        SidebarLine.Position = UDim2.new(0, 168, 0, 44)
        SidebarLine.BackgroundColor3 = Color3.fromRGB(32, 46, 74)
        SidebarLine.BorderSizePixel = 0
        SidebarLine.ZIndex = 3
        SidebarLine.Parent = MainFrame

        local SidebarTabsContainer = Instance.new("Frame")
        SidebarTabsContainer.Size = UDim2.new(1, 0, 1, -86)
        SidebarTabsContainer.Position = UDim2.new(0, 0, 0, 0)
        SidebarTabsContainer.BackgroundTransparency = 1
        SidebarTabsContainer.ZIndex = 2
        SidebarTabsContainer.Parent = Sidebar

        local SidebarLayout = Instance.new("UIListLayout")
        SidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
        SidebarLayout.Padding = UDim.new(0, 6)
        SidebarLayout.Parent = SidebarTabsContainer

        local SidebarPadding = Instance.new("UIPadding")
        SidebarPadding.PaddingTop = UDim.new(0, 12)
        SidebarPadding.PaddingLeft = UDim.new(0, 10)
        SidebarPadding.PaddingRight = UDim.new(0, 10)
        SidebarPadding.Parent = SidebarTabsContainer

        -- بطاقة البروفايل أسفل القائمة الجانبية
        local ProfileCard = Instance.new("Frame")
        ProfileCard.Size = UDim2.new(1, -20, 0, 66)
        ProfileCard.Position = UDim2.new(0, 10, 1, -76)
        ProfileCard.BackgroundColor3 = Color3.fromRGB(16, 23, 40)
        ProfileCard.BorderSizePixel = 0
        ProfileCard.ZIndex = 3
        ProfileCard.Parent = Sidebar
        Instance.new("UICorner", ProfileCard).CornerRadius = UDim.new(0, 8)
        local ProfileStroke = Instance.new("UIStroke", ProfileCard)
        ProfileStroke.Color = Color3.fromRGB(36, 52, 86)
        ProfileStroke.Thickness = 1

        local AvatarImg = Instance.new("ImageLabel")
        AvatarImg.Size = UDim2.new(0, 34, 0, 34)
        AvatarImg.Position = UDim2.new(0, 8, 0, 8)
        AvatarImg.BackgroundColor3 = Color3.fromRGB(24, 35, 58)
        AvatarImg.ZIndex = 4
        AvatarImg.Parent = ProfileCard
        Instance.new("UICorner", AvatarImg).CornerRadius = UDim.new(1, 0)
        local AvatarStroke = Instance.new("UIStroke", AvatarImg)
        AvatarStroke.Color = accentColor
        AvatarStroke.Thickness = 1.2

        task.spawn(function()
            local ok, thumb = pcall(function()
                return game.Players:GetUserThumbnailAsync(Player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
            end)
            if ok and thumb and AvatarImg and AvatarImg.Parent then
                AvatarImg.Image = thumb
            end
        end)

        local ProfileName = Instance.new("TextLabel")
        ProfileName.Size = UDim2.new(1, -52, 0, 18)
        ProfileName.Position = UDim2.new(0, 48, 0, 9)
        ProfileName.BackgroundTransparency = 1
        ProfileName.Text = Player.DisplayName
        ProfileName.TextColor3 = textColor
        ProfileName.Font = Enum.Font.GothamBold
        ProfileName.TextSize = 11
        ProfileName.TextXAlignment = Enum.TextXAlignment.Left
        ProfileName.TextTruncate = Enum.TextTruncate.AtEnd
        ProfileName.ZIndex = 4
        ProfileName.Parent = ProfileCard

        local ProfileHint = Instance.new("TextLabel")
        ProfileHint.Size = UDim2.new(1, -52, 0, 14)
        ProfileHint.Position = UDim2.new(0, 48, 0, 27)
        ProfileHint.BackgroundTransparency = 1
        ProfileHint.Text = "متصل الآن"
        ProfileHint.TextColor3 = onColor
        ProfileHint.Font = Enum.Font.GothamSemibold
        ProfileHint.TextSize = 9
        ProfileHint.TextXAlignment = Enum.TextXAlignment.Left
        ProfileHint.ZIndex = 4
        ProfileHint.Parent = ProfileCard

        local KeyHintLbl = Instance.new("TextLabel")
        KeyHintLbl.Size = UDim2.new(1, -12, 0, 16)
        KeyHintLbl.Position = UDim2.new(0, 6, 1, -20)
        KeyHintLbl.BackgroundTransparency = 1
        KeyHintLbl.Text = "RightShift لإخفاء/إظهار"
        KeyHintLbl.TextColor3 = subTextColor
        KeyHintLbl.Font = Enum.Font.Gotham
        KeyHintLbl.TextSize = 9
        KeyHintLbl.TextXAlignment = Enum.TextXAlignment.Center
        KeyHintLbl.ZIndex = 4
        KeyHintLbl.Parent = ProfileCard

        local function CreateCategoryButton(name, order, isActive)
            local Btn = Instance.new("TextButton")
            Btn.Size = UDim2.new(1, 0, 0, 38)
            Btn.BackgroundColor3 = elementColor
            Btn.BackgroundTransparency = isActive and 0 or 1
            Btn.Text = name
            Btn.TextColor3 = isActive and textColor or subTextColor
            Btn.Font = Enum.Font.GothamBold
            Btn.TextSize = 12
            Btn.LayoutOrder = order
            Btn.AutoButtonColor = false
            Btn.ZIndex = 3
            Btn.Parent = SidebarTabsContainer

            local Corner = Instance.new("UICorner")
            Corner.CornerRadius = UDim.new(0, 8)
            Corner.Parent = Btn

            local BtnStroke = Instance.new("UIStroke")
            BtnStroke.Color = isActive and Color3.fromRGB(0, 175, 240) or borderColor
            BtnStroke.Transparency = isActive and 0.45 or 1
            BtnStroke.Thickness = 1
            BtnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            BtnStroke.Parent = Btn

            local Accent = Instance.new("Frame")
            Accent.Size = isActive and UDim2.new(0, 3, 0.58, 0) or UDim2.new(0, 0, 0.58, 0)
            Accent.Position = UDim2.new(0, 0, 0.21, 0)
            Accent.BackgroundColor3 = accentColor
            Accent.BorderSizePixel = 0
            Accent.Visible = isActive
            Accent.ZIndex = 4
            Accent.Parent = Btn

            local AccentCorner = Instance.new("UICorner")
            AccentCorner.CornerRadius = UDim.new(1, 0)
            AccentCorner.Parent = Accent

            return Btn, Accent, BtnStroke
        end

        local CategoryBtn_Scripts, AccentLine_Scripts, Stroke_Scripts = CreateCategoryButton("السكربتات", 1, true)
        local CategoryBtn_VD, AccentLine_VD, Stroke_VD = CreateCategoryButton("Violence District", 2, false)

        local function CreateContentFrame(isVisible)
            local Frame = Instance.new("ScrollingFrame")
            Frame.Size = UDim2.new(1, -174, 1, -48)
            Frame.Position = UDim2.new(0, 172, 0, 46)
            Frame.BackgroundTransparency = 1
            Frame.BorderSizePixel = 0
            Frame.ScrollBarThickness = 4
            Frame.ScrollBarImageColor3 = Color3.fromRGB(0, 170, 235)
            Frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
            Frame.CanvasSize = UDim2.new(0, 0, 0, 0)
            Frame.Visible = isVisible
            Frame.ZIndex = 2
            Frame.Parent = MainFrame

            local Layout = Instance.new("UIListLayout")
            Layout.SortOrder = Enum.SortOrder.LayoutOrder
            Layout.Padding = UDim.new(0, 9)
            Layout.Parent = Frame

            local Padding = Instance.new("UIPadding")
            Padding.PaddingTop = UDim.new(0, 12)
            Padding.PaddingLeft = UDim.new(0, 12)
            Padding.PaddingRight = UDim.new(0, 14)
            Padding.PaddingBottom = UDim.new(0, 16)
            Padding.Parent = Frame

            -- تحديث السكرول تلقائياً بدون تعليق
            Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                Frame.CanvasSize = UDim2.new(0, 0, 0, Layout.AbsoluteContentSize.Y + 28)
            end)

            return Frame, Layout
        end

        local ContentFrame_Scripts, Layout_Scripts = CreateContentFrame(true)
        local ContentFrame_VD, Layout_VD = CreateContentFrame(false)

        local function CreateSectionHeader(parent, text, layoutOrder)
            local Holder = Instance.new("Frame")
            Holder.Size = UDim2.new(1, 0, 0, 22)
            Holder.BackgroundTransparency = 1
            Holder.LayoutOrder = layoutOrder or 1
            Holder.Parent = parent

            local Lbl = Instance.new("TextLabel")
            Lbl.Size = UDim2.new(1, -4, 1, 0)
            Lbl.Position = UDim2.new(0, 0, 0, 0)
            Lbl.BackgroundTransparency = 1
            Lbl.Text = text
            Lbl.TextColor3 = accentColor
            Lbl.Font = Enum.Font.GothamBold
            Lbl.TextSize = 12
            Lbl.TextXAlignment = Enum.TextXAlignment.Right
            Lbl.Parent = Holder

            local Line = Instance.new("Frame")
            Line.Size = UDim2.new(1, 0, 0, 1)
            Line.Position = UDim2.new(0, 0, 1, -1)
            Line.BackgroundColor3 = Color3.fromRGB(35, 50, 82)
            Line.BorderSizePixel = 0
            Line.Parent = Holder

            return Holder
        end

        -- عناوين الأقسام (عشان الايمبوت و FTF يظهروا أول حاجة فوق قبل كل الخيارات)
        CreateSectionHeader(ContentFrame_Scripts, "السكربتات الأساسية", 1)
        CreateSectionHeader(ContentFrame_Scripts, "الأدوات والخيارات (ON / OFF)", 10)
        CreateSectionHeader(ContentFrame_VD, "سكربتات Violence District", 1)

        -- =========================================================
        -- أزرار الواجهة والتبويبات (بطاقات iOS عصرية)
        -- =========================================================
        local toggleCardOrder = 10

        local function CreateToggleCard(parent, titleText, descText, onToggleCallback, keyBindCode, extraLeftPad)
            toggleCardOrder = toggleCardOrder + 1

            local Card = Instance.new("Frame")
            Card.Size = UDim2.new(1, 0, 0, 62)
            Card.BackgroundColor3 = elementColor
            Card.LayoutOrder = toggleCardOrder
            Card.Parent = parent
            Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 9)

            local Stroke = Instance.new("UIStroke")
            Stroke.Color = borderColor
            Stroke.Thickness = 1.2
            Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            Stroke.Parent = Card

            local leftPad = (keyBindCode and 152 or 114) + (extraLeftPad or 0)

            local TitleLbl = Instance.new("TextLabel")
            TitleLbl.Size = UDim2.new(1, -(leftPad + 14), 0, 22)
            TitleLbl.Position = UDim2.new(0, leftPad, 0, 9)
            TitleLbl.BackgroundTransparency = 1
            TitleLbl.Text = titleText
            TitleLbl.TextColor3 = textColor
            TitleLbl.Font = Enum.Font.GothamBold
            TitleLbl.TextSize = 13
            TitleLbl.TextXAlignment = Enum.TextXAlignment.Right
            TitleLbl.Parent = Card

            local DescLbl = Instance.new("TextLabel")
            DescLbl.Size = UDim2.new(1, -(leftPad + 14), 0, 24)
            DescLbl.Position = UDim2.new(0, leftPad, 0, 32)
            DescLbl.BackgroundTransparency = 1
            DescLbl.Text = descText
            DescLbl.TextColor3 = subTextColor
            DescLbl.Font = Enum.Font.Gotham
            DescLbl.TextSize = 10
            DescLbl.TextXAlignment = Enum.TextXAlignment.Right
            DescLbl.TextWrapped = true
            DescLbl.Parent = Card

            -- سويتش iOS عصري متحرك
            local SwitchTrack = Instance.new("Frame")
            SwitchTrack.Size = UDim2.new(0, 44, 0, 22)
            SwitchTrack.Position = UDim2.new(0, 14, 0.5, -11)
            SwitchTrack.BackgroundColor3 = Color3.fromRGB(36, 44, 66)
            SwitchTrack.BorderSizePixel = 0
            SwitchTrack.Parent = Card
            Instance.new("UICorner", SwitchTrack).CornerRadius = UDim.new(1, 0)

            local SwitchStroke = Instance.new("UIStroke")
            SwitchStroke.Color = Color3.fromRGB(60, 75, 110)
            SwitchStroke.Thickness = 1
            SwitchStroke.Parent = SwitchTrack

            local SwitchKnob = Instance.new("Frame")
            SwitchKnob.Size = UDim2.new(0, 16, 0, 16)
            SwitchKnob.Position = UDim2.new(0, 3, 0.5, -8)
            SwitchKnob.BackgroundColor3 = Color3.fromRGB(205, 215, 230)
            SwitchKnob.BorderSizePixel = 0
            SwitchKnob.Parent = SwitchTrack
            Instance.new("UICorner", SwitchKnob).CornerRadius = UDim.new(1, 0)

            local StatusLbl = Instance.new("TextLabel")
            StatusLbl.Size = UDim2.new(0, 38, 0, 22)
            StatusLbl.Position = UDim2.new(0, 64, 0.5, -11)
            StatusLbl.BackgroundColor3 = Color3.fromRGB(52, 26, 34)
            StatusLbl.Text = "OFF"
            StatusLbl.TextColor3 = offColor
            StatusLbl.Font = Enum.Font.GothamBold
            StatusLbl.TextSize = 11
            StatusLbl.Parent = Card
            Instance.new("UICorner", StatusLbl).CornerRadius = UDim.new(0, 5)

            if keyBindCode then
                local KeyPill = Instance.new("TextLabel")
                KeyPill.Size = UDim2.new(0, 34, 0, 22)
                KeyPill.Position = UDim2.new(0, 108, 0.5, -11)
                KeyPill.BackgroundColor3 = Color3.fromRGB(26, 36, 60)
                KeyPill.Text = "[" .. keyBindCode.Name .. "]"
                KeyPill.TextColor3 = goldColor
                KeyPill.Font = Enum.Font.GothamBold
                KeyPill.TextSize = 11
                KeyPill.Parent = Card
                Instance.new("UICorner", KeyPill).CornerRadius = UDim.new(0, 5)
                local KStroke = Instance.new("UIStroke", KeyPill)
                KStroke.Color = goldColor
                KStroke.Transparency = 0.6
                KStroke.Thickness = 1
            end

            -- زر مخفي يغطي البطاقة بالكامل لسهولة الضغط
            local ClickArea = Instance.new("TextButton")
            ClickArea.Size = UDim2.new(1, 0, 1, 0)
            ClickArea.Position = UDim2.new(0, 0, 0, 0)
            ClickArea.BackgroundTransparency = 1
            ClickArea.Text = ""
            ClickArea.ZIndex = 10
            ClickArea.Parent = Card

            local isToggled = false

            ClickArea.MouseEnter:Connect(function()
                pcall(function()
                    TS:Create(Card, tweenInfoFast, {BackgroundColor3 = hoverColor}):Play()
                    if not isToggled then
                        TS:Create(Stroke, tweenInfoFast, {Color = Color3.fromRGB(65, 95, 145)}):Play()
                    end
                end)
            end)
            ClickArea.MouseLeave:Connect(function()
                pcall(function()
                    TS:Create(Card, tweenInfoFast, {BackgroundColor3 = elementColor}):Play()
                    TS:Create(Stroke, tweenInfoFast, {Color = isToggled and onColor or borderColor}):Play()
                end)
            end)

            local function fireToggle()
                isToggled = not isToggled
                pcall(function()
                    if isToggled then
                        StatusLbl.Text = "ON"
                        TS:Create(StatusLbl, tweenInfoFast, {BackgroundColor3 = Color3.fromRGB(20, 62, 52), TextColor3 = onColor}):Play()
                        TS:Create(SwitchTrack, tweenInfoFast, {BackgroundColor3 = onColor}):Play()
                        TS:Create(SwitchStroke, tweenInfoFast, {Color = onColor}):Play()
                        TS:Create(SwitchKnob, tweenInfoFast, {Position = UDim2.new(1, -19, 0.5, -8), BackgroundColor3 = Color3.fromRGB(255, 255, 255)}):Play()
                        TS:Create(Stroke, tweenInfoFast, {Color = onColor}):Play()
                    else
                        StatusLbl.Text = "OFF"
                        TS:Create(StatusLbl, tweenInfoFast, {BackgroundColor3 = Color3.fromRGB(52, 26, 34), TextColor3 = offColor}):Play()
                        TS:Create(SwitchTrack, tweenInfoFast, {BackgroundColor3 = Color3.fromRGB(36, 44, 66)}):Play()
                        TS:Create(SwitchStroke, tweenInfoFast, {Color = Color3.fromRGB(60, 75, 110)}):Play()
                        TS:Create(SwitchKnob, tweenInfoFast, {Position = UDim2.new(0, 3, 0.5, -8), BackgroundColor3 = Color3.fromRGB(205, 215, 230)}):Play()
                        TS:Create(Stroke, tweenInfoFast, {Color = borderColor}):Play()
                    end
                end)
                pcall(function() onToggleCallback(isToggled) end)
            end

            ClickArea.MouseButton1Click:Connect(fireToggle)

            if keyBindCode then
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
        -- [ نظام حركات Homestead المطوّر (16 حركة 1-16 | دبل جامب حقيقي | كاميرا إنسانية ناعمة | زر اختفاء/ظهور) ]
        -- =========================================================
        local isHomesteadMotionActive = false
        local CleanupHomesteadMotions = (function()
            local MOTION_TRIGGER_KEY = Enum.KeyCode.X
            local MOTION_SHOW_DISTANCE = 7.0
            local MOTION_SHOW_DIST_SQ = MOTION_SHOW_DISTANCE * MOTION_SHOW_DISTANCE
            local MOTION_CHECK_INTERVAL = 0.08
            local MOTION_COLOR_RED = Color3.fromRGB(255, 55, 55)
            local MOTION_COLOR_GREEN = Color3.fromRGB(45, 235, 110)

            local homesteadMotionsEnabled = false
            local hideMotionCircles = false
            local isMotionReplaying = false
            local currentReplayMotion = nil
            local isHoldingLoopX = false
            local startedByCurrentXPress = false
            local lastMotion2XTapTime = 0
            local DOUBLE_TAP_X_WINDOW = 0.38
            local motionReplayToken = 0
            local motionHoldStartToken = 0
            local motionMonitorToken = 0
            local motionScanToken = 0
            local savedMotionAutoRotate = true
            local activeMotionStandSpot = nil
            local activeMotionSpots = {}

            local cachedMotionChar = nil
            local cachedMotionHrp = nil
            local cachedMotionHum = nil

            local MotionDotsFolder = Instance.new("Folder")
            MotionDotsFolder.Name = "GhostMotionDots"
            MotionDotsFolder.Parent = ScreenGui

            local function SetStatus(_msg, _col)
                -- داخل الهب لا نحتاج شريط حالة إضافي
            end

            -- دوال مطابقة فورية لقطعة واحدة فقط (O(1) بدون تكرار GetDescendants)
            local function MatchHomesteadCouch(d)
                if d.Material ~= Enum.Material.Fabric then return false end
                local s, c = d.Size, d.Color
                return math.abs(s.X - 1.0) <= 0.35 and math.abs(s.Y - 5.0) <= 0.6 and math.abs(s.Z - 10.0) <= 0.8
                    and (c.B > c.R * 1.3 and c.B > 0.35)
            end

            local function MatchAnchorWedge(d)
                if not (d:IsA("WedgePart") or d.Name == "Wedge") then return false end
                local s = d.Size
                return math.abs(s.X - 1.0) <= 0.5 and math.abs(s.Y - 23.0) <= 1.5 and math.abs(s.Z - 17.0) <= 1.5
            end

            local function MatchAnchorBlock3(d)
                local s = d.Size
                return math.abs(s.X - 5.0) <= 0.5 and math.abs(s.Y - 3.0) <= 0.5 and math.abs(s.Z - 5.0) <= 0.5
            end

            local function MatchAnchorPart4(d)
                local s = d.Size
                return math.abs(s.X - 10.0) <= 0.6 and math.abs(s.Y - 0.5) <= 0.4 and math.abs(s.Z - 2.0) <= 0.5
            end

            local function MatchAnchorFloor5(d)
                local s = d.Size
                return math.abs(s.X - 33.0) <= 1.5 and math.abs(s.Y - 1.0) <= 0.5 and math.abs(s.Z - 68.0) <= 2.0
            end

            local function MatchAnchorWedge8(d)
                if not (d:IsA("WedgePart") or d.Name == "Wedge") then return false end
                local s = d.Size
                return math.abs(s.X - 1.0) <= 0.5 and math.abs(s.Y - 17.0) <= 1.5 and math.abs(s.Z - 23.0) <= 1.5
            end

            local function MatchAnchorFloor9(d)
                if d.Name ~= "Floor" then return false end
                local s = d.Size
                return math.abs(s.X - 4.5) <= 0.5 and math.abs(s.Y - 1.0) <= 0.4 and math.abs(s.Z - 2.0) <= 0.5
            end

            local function MatchAnchorPart10(d)
                local s = d.Size
                return math.abs(s.X - 6.0) <= 0.5 and math.abs(s.Y - 4.0) <= 0.5 and math.abs(s.Z - 4.0) <= 0.5
            end

            local function MatchAnchorPart12(d)
                local s = d.Size
                return math.abs(s.X - 3.0) <= 0.5 and math.abs(s.Y - 5.0) <= 0.5 and math.abs(s.Z - 4.0) <= 0.5
            end

            local function MatchAnchorPart13(d)
                local s = d.Size
                return math.abs(s.X - 10.0) <= 0.8 and math.abs(s.Y - 58.0) <= 2.0 and math.abs(s.Z - 2.0) <= 0.5
            end

            local function MatchAnchorPart14(d)
                local s = d.Size
                return math.abs(s.X - 66.0) <= 1.5 and math.abs(s.Y - 12.0) <= 1.0 and math.abs(s.Z - 1.0) <= 0.5
            end

            local function MatchAnchorPart15(d)
                local s = d.Size
                return math.abs(s.X - 0.20) <= 0.25 and math.abs(s.Y - 1.50) <= 0.45 and math.abs(s.Z - 27.63) <= 1.2
            end

            local function MatchAnchorPart16(d)
                local s = d.Size
                return math.abs(s.X - 44.0) <= 1.5 and math.abs(s.Y - 3.0) <= 0.5 and math.abs(s.Z - 3.0) <= 0.5
            end

            local HOMESTEAD_MOTIONS = {
            	{
            		num = 1,
            		id = "AtticJump",
            		displayName = "حركة الأتيك",
            		refAnchorPos = Vector3.new(-58.14, 7.70, 127.01),
            		refStandPos = Vector3.new(-54.36, 10.20, 125.68),
            		standRadiusXZ = 1.75,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = true,
            		matchPart = MatchHomesteadCouch,
            		frames = {
            			{0.000, Vector3.new(-54.36, 13.20, 125.68), -171.7, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(0.04, -0.96, 0.26)},
            			{0.020, Vector3.new(-54.36, 13.20, 125.68), -171.9, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(0.04, -0.96, 0.26)},
            			{0.069, Vector3.new(-53.77, 13.19, 125.60), -173.3, Vector3.new(16.9, 0.0, -2.1), "R", Vector3.new(0.03, -0.96, 0.28)},
            			{0.103, Vector3.new(-53.21, 13.20, 125.54), -174.4, Vector3.new(16.9, 0.1, -1.8), "R", Vector3.new(0.03, -0.95, 0.30)},
            			{0.151, Vector3.new(-52.64, 13.20, 125.07), -176.3, Vector3.new(11.1, 0.0, -12.9), "R", Vector3.new(0.02, -0.94, 0.35)},
            			{0.202, Vector3.new(-52.07, 13.20, 124.44), -178.5, Vector3.new(11.6, 0.0, -12.4), "R", Vector3.new(0.01, -0.91, 0.41)},
            			{0.252, Vector3.new(-51.49, 12.93, 123.81),  179.9, Vector3.new(11.6, -9.8, -12.4), "R", Vector3.new(0.00, -0.85, 0.53)},
            			{0.286, Vector3.new(-51.10, 12.48, 123.40),  177.9, Vector3.new(11.6, -16.3, -12.4), "R", Vector3.new(-0.02, -0.78, 0.63)},
            			{0.305, Vector3.new(-50.91, 13.10, 123.19),  177.4, Vector3.new(11.6, 35.7, -12.4), "J", Vector3.new(-0.03, -0.73, 0.69)},
            			{0.318, Vector3.new(-50.71, 13.66, 123.00), -177.4, Vector3.new(12.5, 32.4, -11.5), "F", Vector3.new(-0.03, -0.67, 0.74)},
            			{0.369, Vector3.new(-50.08, 15.02, 122.42), -174.7, Vector3.new(12.5, 22.6, -11.5), "F", Vector3.new(-0.04, -0.49, 0.87)},
            			{0.401, Vector3.new(-49.66, 15.65, 122.04), -175.0, Vector3.new(12.5, 16.1, -11.5), "F", Vector3.new(-0.04, -0.38, 0.92)},
            			{0.453, Vector3.new(-48.98, 16.21, 121.42), -175.1, Vector3.new(12.6, 5.5, -11.4), "F", Vector3.new(-0.05, -0.26, 0.97)},
            			{0.486, Vector3.new(-48.56, 16.04, 121.05), -174.2, Vector3.new(12.7, -7.8, -11.3), "F", Vector3.new(-0.06, -0.20, 0.98)},
            			{0.536, Vector3.new(-47.87, 15.38, 120.67), -176.7, Vector3.new(14.9, -17.6, -4.6), "F", Vector3.new(-0.11, -0.15, 0.98)},
            			{0.570, Vector3.new(-47.87, 16.34, 120.67),  173.5, Vector3.new(0.0, 30.3, 0.0), "J", Vector3.new(-0.12, -0.13, 0.98)},
            			{0.617, Vector3.new(-47.89, 17.59, 120.86),  172.7, Vector3.new(-0.9, 20.5, 7.1), "F", Vector3.new(-0.13, -0.11, 0.99)},
            			{0.635, Vector3.new(-47.91, 17.85, 120.97),  172.7, Vector3.new(-0.5, 12.0, 4.1), "C", Vector3.new(-0.13, -0.11, 0.99)},
            			{0.652, Vector3.new(-47.86, 18.41, 120.65),  172.6, Vector3.new(2.5, 32.4, -19.3), "J", Vector3.new(-0.13, -0.10, 0.99)},
            			{0.668, Vector3.new(-47.82, 18.92, 120.35),  172.5, Vector3.new(2.2, 29.1, -17.0), "F", Vector3.new(-0.13, -0.10, 0.99)},
            			{0.718, Vector3.new(-47.74, 20.11, 119.70),  172.5, Vector3.new(1.3, 19.3, -9.9), "F", Vector3.new(-0.13, -0.10, 0.99)},
            			{0.769, Vector3.new(-47.70, 20.81, 119.39),  172.5, Vector3.new(0.4, 9.5, -2.8), "F", Vector3.new(-0.13, -0.10, 0.99)},
            			{0.817, Vector3.new(-47.70, 21.02, 119.43),  171.3, Vector3.new(-0.5, 0.5, 3.7), "F", Vector3.new(-0.15, -0.10, 0.98)},
            			{0.853, Vector3.new(-47.76, 21.06, 119.79),  169.7, Vector3.new(-2.7, 4.4, 16.3), "L", Vector3.new(-0.18, -0.10, 0.98)},
            			{0.885, Vector3.new(-47.87, 21.16, 120.34),  168.3, Vector3.new(-3.3, 1.7, 16.7), "R", Vector3.new(-0.20, -0.10, 0.97)},
            			{0.935, Vector3.new(-48.02, 21.01, 121.11),  168.2, Vector3.new(-3.3, -7.3, 16.7), "R", Vector3.new(-0.20, -0.10, 0.97)},
            			{0.984, Vector3.new(-48.18, 21.15, 121.88),  168.2, Vector3.new(-1.9, 2.1, 9.2), "R", Vector3.new(-0.20, -0.10, 0.97)},
            			{1.035, Vector3.new(-48.22, 21.19, 122.08),  168.2, Vector3.new(-0.7, 0.3, 3.3), "R", Vector3.new(-0.20, -0.11, 0.97)},
            			{1.086, Vector3.new(-48.25, 21.20, 122.25),  168.3, Vector3.new(-0.7, 0.0, 3.3), "R", Vector3.new(-0.20, -0.11, 0.97)},
            			{1.135, Vector3.new(-48.28, 21.20, 122.40),  168.0, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.21, -0.12, 0.97)},
            		}
            	},
            	{
            		num = 2,
            		id = "RoofMotion",
            		displayName = "حركة الروف",
            		refAnchorPos = Vector3.new(4.40, 30.66, 147.74),
            		refStandPos = Vector3.new(11.74, 33.94, 145.17),
            		standRadiusXZ = 1.85,
            		stopVelocityAtEnd = false,
            		useRealDoubleJump = true,
            		doubleTapXCancel = true,
            		holdLoopSegments = {
            			{41, 54}, {54, 67},
            			{78, 89}, {89, 102},
            			{134, 148}, {148, 162}, {162, 173}, {173, 185},
            			{207, 221},
            			{233, 245}, {245, 258}, {258, 270}, {270, 283}, {283, 296}
            		},
            		matchPart = MatchAnchorWedge,
            		frames = {
            			{0.000, Vector3.new(11.74, 36.94, 145.17), -86.8, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(0.55, -0.83, -0.03)},
            			{0.019, Vector3.new(11.74, 36.94, 145.17), -86.8, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(0.55, -0.83, -0.03)},
            			{0.067, Vector3.new(12.29, 36.95, 145.14), -87.1, Vector3.new(15.9, 0.4, -0.9), "R", Vector3.new(0.55, -0.84, -0.03)},
            			{0.117, Vector3.new(13.08, 36.97, 145.11), -87.9, Vector3.new(16.0, 0.6, -0.7), "R", Vector3.new(0.54, -0.84, -0.02)},
            			{0.167, Vector3.new(13.88, 37.00, 145.08), -88.8, Vector3.new(16.0, 0.6, -0.6), "R", Vector3.new(0.53, -0.85, -0.01)},
            			{0.186, Vector3.new(14.15, 37.01, 145.07), -88.9, Vector3.new(16.0, 0.6, -0.6), "R", Vector3.new(0.53, -0.85, -0.01)},
            			{0.205, Vector3.new(14.42, 37.63, 145.06), -88.9, Vector3.new(16.0, 35.7, -0.6), "J", Vector3.new(0.53, -0.85, -0.01)},
            			{0.221, Vector3.new(14.75, 38.32, 145.05), -89.0, Vector3.new(16.0, 31.6, -0.3), "F", Vector3.new(0.53, -0.85, -0.01)},
            			{0.271, Vector3.new(15.55, 39.63, 145.04), -89.5, Vector3.new(16.0, 21.8, -0.2), "F", Vector3.new(0.53, -0.85, -0.00)},
            			{0.317, Vector3.new(16.28, 40.41, 145.03), -88.1, Vector3.new(16.0, 12.8, -0.3), "F", Vector3.new(0.53, -0.85, -0.02)},
            			{0.368, Vector3.new(17.15, 40.79, 145.00), -88.0, Vector3.new(16.0, 2.2, -0.5), "F", Vector3.new(0.53, -0.85, -0.02)},
            			{0.417, Vector3.new(17.88, 40.67, 144.97), -88.0, Vector3.new(16.0, -6.8, -0.5), "F", Vector3.new(0.53, -0.85, -0.02)},
            			{0.469, Vector3.new(18.75, 39.99, 144.94), -88.0, Vector3.new(16.0, -17.4, -0.5), "F", Vector3.new(0.53, -0.85, -0.02)},
            			{0.518, Vector3.new(19.55, 38.85, 144.92), -88.0, Vector3.new(16.0, -27.2, -0.5), "F", Vector3.new(0.53, -0.85, -0.02)},
            			{0.552, Vector3.new(20.01, 37.96, 144.90), -88.0, Vector3.new(16.0, -33.0, -0.5), "F", Vector3.new(0.53, -0.85, -0.02)},
            			{0.601, Vector3.new(20.81, 36.05, 144.87), -88.4, Vector3.new(16.0, -42.8, -0.5), "F", Vector3.new(0.53, -0.85, -0.01)},
            			{0.651, Vector3.new(21.61, 33.64, 144.85), -88.1, Vector3.new(16.0, -52.6, -0.5), "F", Vector3.new(0.53, -0.85, -0.02)},
            			{0.652, Vector3.new(21.61, 33.64, 144.85), -88.1, Vector3.new(16.0, -52.6, -0.5), "F", Vector3.new(0.53, -0.85, -0.02)},
            			{0.702, Vector3.new(21.81, 35.18, 144.84), -87.9, Vector3.new(7.1, 26.2, -0.2), "F", Vector3.new(0.53, -0.85, -0.02)},
            			{0.752, Vector3.new(22.42, 36.29, 144.82), -86.5, Vector3.new(14.9, 15.6, -0.7), "F", Vector3.new(0.53, -0.85, -0.03)},
            			{0.802, Vector3.new(23.21, 36.80, 144.76), -85.3, Vector3.new(15.9, 5.8, -1.3), "F", Vector3.new(0.53, -0.85, -0.04)},
            			{0.852, Vector3.new(24.01, 36.82, 144.70), -85.3, Vector3.new(15.9, -4.1, -1.3), "F", Vector3.new(0.53, -0.85, -0.04)},
            			{0.901, Vector3.new(24.74, 36.41, 144.64), -84.9, Vector3.new(15.9, -13.0, -1.4), "F", Vector3.new(0.53, -0.85, -0.05)},
            			{0.951, Vector3.new(25.54, 35.49, 144.56), -84.7, Vector3.new(15.9, -22.9, -1.5), "F", Vector3.new(0.53, -0.85, -0.05)},
            			{1.000, Vector3.new(26.33, 34.08, 144.49), -84.7, Vector3.new(15.9, -32.7, -1.5), "F", Vector3.new(0.53, -0.85, -0.05)},
            			{1.050, Vector3.new(27.13, 32.19, 144.41), -84.7, Vector3.new(15.9, -42.5, -1.5), "F", Vector3.new(0.53, -0.85, -0.05)},
            			{1.101, Vector3.new(27.93, 29.80, 144.34), -84.7, Vector3.new(15.9, -52.3, -1.5), "F", Vector3.new(0.53, -0.85, -0.05)},
            			{1.136, Vector3.new(28.40, 27.95, 144.29), -89.9, Vector3.new(10.6, -56.1, -1.4), "F", Vector3.new(0.53, -0.85, -0.05)},
            			{1.171, Vector3.new(28.34, 25.87, 144.31), -91.2, Vector3.new(1.2, -57.5, 2.0), "F", Vector3.new(0.52, -0.85, -0.05)},
            			{1.219, Vector3.new(27.96, 23.12, 144.55), -120.5, Vector3.new(2.6, -60.8, 10.2), "L", Vector3.new(0.43, -0.86, 0.29)},
            			{1.250, Vector3.new(27.79, 21.03, 144.89), -161.4, Vector3.new(0.5, -65.1, 8.9), "R", Vector3.new(0.11, -0.94, 0.32)},
            			{1.268, Vector3.new(27.80, 21.65, 145.03), -150.7, Vector3.new(0.5, 35.7, 8.9), "J", Vector3.new(0.19, -0.93, 0.33)},
            			{1.285, Vector3.new(27.80, 22.21, 145.20), -141.3, Vector3.new(-0.9, 32.4, 10.8), "F", Vector3.new(0.29, -0.91, 0.30)},
            			{1.335, Vector3.new(27.86, 23.66, 145.95), -109.7, Vector3.new(4.3, 21.8, 14.7), "F", Vector3.new(0.45, -0.89, 0.08)},
            			{1.385, Vector3.new(28.24, 24.48, 146.60), -77.4, Vector3.new(10.4, 12.0, 11.2), "F", Vector3.new(0.44, -0.88, -0.16)},
            			{1.434, Vector3.new(28.63, 24.78, 147.07), -53.4, Vector3.new(5.3, 1.9, 10.4), "F", Vector3.new(0.36, -0.88, -0.31)},
            			{1.484, Vector3.new(29.03, 24.61, 147.46), -32.9, Vector3.new(10.1, -7.9, 5.2), "F", Vector3.new(0.22, -0.87, -0.45)},
            			{1.535, Vector3.new(29.61, 23.95, 147.53), -9.1, Vector3.new(12.3, -17.8, -1.6), "F", Vector3.new(0.03, -0.86, -0.51)},
            			{1.583, Vector3.new(30.20, 22.80, 147.26), 2.2, Vector3.new(11.3, -27.6, -8.6), "F", Vector3.new(-0.06, -0.85, -0.52)},
            			{1.617, Vector3.new(30.50, 21.76, 147.02), -0.6, Vector3.new(6.8, -33.5, -4.7), "F", Vector3.new(-0.06, -0.85, -0.52)},
            			{1.668, Vector3.new(30.78, 21.70, 147.49), -30.4, Vector3.new(5.6, 44.7, -2.8), "L", Vector3.new(0.29, -0.83, -0.48)},
            			{1.702, Vector3.new(30.93, 23.13, 147.62), -76.5, Vector3.new(2.1, 34.9, -0.2), "R", Vector3.new(0.45, -0.88, -0.11)},
            			{1.719, Vector3.new(30.97, 23.75, 147.61), -65.2, Vector3.new(2.1, 35.7, -0.2), "J", Vector3.new(0.43, -0.88, -0.20)},
            			{1.720, Vector3.new(30.97, 23.75, 147.61), -65.2, Vector3.new(2.1, 35.7, -0.2), "J", Vector3.new(0.43, -0.88, -0.20)},
            			{1.735, Vector3.new(30.98, 24.17, 147.61), -46.6, Vector3.new(0.3, 33.3, -0.0), "F", Vector3.new(0.36, -0.86, -0.35)},
            			{1.784, Vector3.new(30.98, 25.57, 147.61), -7.2, Vector3.new(0.0, 23.4, -0.0), "F", Vector3.new(0.07, -0.85, -0.52)},
            			{1.835, Vector3.new(30.98, 26.48, 147.61), 3.9, Vector3.new(0.0, 13.6, -0.0), "F", Vector3.new(-0.03, -0.86, -0.51)},
            			{1.885, Vector3.new(30.98, 26.89, 147.61), 3.9, Vector3.new(0.0, 3.8, -0.0), "F", Vector3.new(-0.03, -0.86, -0.51)},
            			{1.934, Vector3.new(30.98, 26.82, 147.61), 4.6, Vector3.new(0.0, -6.0, -0.0), "F", Vector3.new(-0.04, -0.86, -0.51)},
            			{1.952, Vector3.new(30.98, 26.69, 147.61), 5.0, Vector3.new(0.0, -9.3, -0.0), "F", Vector3.new(-0.04, -0.86, -0.51)},
            			{2.001, Vector3.new(30.96, 25.87, 147.39), 5.3, Vector3.new(-0.7, -19.9, -7.7), "F", Vector3.new(-0.05, -0.86, -0.51)},
            			{2.052, Vector3.new(30.87, 24.76, 147.01), 0.8, Vector3.new(-4.8, -27.0, -4.4), "F", Vector3.new(-0.05, -0.86, -0.51)},
            			{2.102, Vector3.new(30.55, 23.15, 147.07), -2.9, Vector3.new(-1.4, -36.6, 0.3), "F", Vector3.new(0.03, -0.85, -0.52)},
            			{2.118, Vector3.new(30.56, 23.04, 147.21), -14.4, Vector3.new(1.7, 1.3, -4.4), "L", Vector3.new(0.18, -0.85, -0.50)},
            			{2.151, Vector3.new(30.68, 23.06, 147.57), -67.5, Vector3.new(2.2, -2.1, 0.5), "R", Vector3.new(0.47, -0.86, -0.18)},
            			{2.169, Vector3.new(30.72, 23.67, 147.61), -78.0, Vector3.new(2.2, 35.7, 0.5), "J", Vector3.new(0.46, -0.88, -0.09)},
            			{2.185, Vector3.new(30.78, 24.23, 147.62), -73.1, Vector3.new(4.5, 32.4, -0.2), "F", Vector3.new(0.45, -0.88, -0.14)},
            			{2.203, Vector3.new(30.88, 24.74, 147.62), -62.4, Vector3.new(6.6, 28.6, 0.0), "F", Vector3.new(0.42, -0.88, -0.23)},
            			{2.252, Vector3.new(31.02, 25.90, 147.62), -27.0, Vector3.new(0.1, 18.8, 0.0), "F", Vector3.new(0.23, -0.87, -0.44)},
            			{2.301, Vector3.new(31.02, 26.58, 147.62), -4.8, Vector3.new(0.0, 9.0, 0.0), "F", Vector3.new(0.04, -0.87, -0.50)},
            			{2.351, Vector3.new(31.02, 26.76, 147.62), 7.3, Vector3.new(0.0, -0.8, 0.0), "F", Vector3.new(-0.06, -0.86, -0.50)},
            			{2.402, Vector3.new(31.02, 26.46, 147.62), 8.7, Vector3.new(0.0, -10.6, 0.0), "F", Vector3.new(-0.08, -0.86, -0.51)},
            			{2.452, Vector3.new(31.02, 25.57, 147.62), 9.1, Vector3.new(0.0, -21.2, 0.0), "F", Vector3.new(-0.08, -0.86, -0.51)},
            			{2.469, Vector3.new(31.02, 25.18, 147.62), 9.2, Vector3.new(0.0, -24.5, 0.0), "F", Vector3.new(-0.08, -0.86, -0.51)},
            			{2.503, Vector3.new(31.00, 24.24, 147.53), 9.2, Vector3.new(-0.8, -31.0, -4.7), "F", Vector3.new(-0.08, -0.86, -0.51)},
            			{2.551, Vector3.new(31.09, 22.60, 147.21), -1.5, Vector3.new(4.4, -40.0, -8.8), "F", Vector3.new(-0.04, -0.85, -0.52)},
            			{2.584, Vector3.new(31.35, 22.16, 147.43), -30.5, Vector3.new(11.8, 25.1, -3.6), "L", Vector3.new(0.31, -0.85, -0.42)},
            			{2.618, Vector3.new(31.71, 22.79, 147.61), -57.6, Vector3.new(9.3, 15.9, -0.0), "R", Vector3.new(0.37, -0.90, -0.23)},
            			{2.636, Vector3.new(31.91, 23.55, 147.61), -47.1, Vector3.new(9.3, 34.9, -0.0), "J", Vector3.new(0.32, -0.90, -0.29)},
            			{2.651, Vector3.new(32.04, 23.97, 147.61), -38.5, Vector3.new(11.1, 32.4, 0.2), "F", Vector3.new(0.24, -0.90, -0.35)},
            			{2.701, Vector3.new(32.71, 25.33, 147.49), -12.7, Vector3.new(14.4, 22.6, -5.5), "F", Vector3.new(0.05, -0.90, -0.42)},
            			{2.753, Vector3.new(33.38, 26.24, 146.99), 8.9, Vector3.new(10.2, 12.0, -11.9), "F", Vector3.new(-0.13, -0.90, -0.41)},
            			{2.800, Vector3.new(33.79, 26.54, 146.53), 39.5, Vector3.new(8.5, 1.8, -7.7), "F", Vector3.new(-0.30, -0.90, -0.32)},
            			{2.850, Vector3.new(34.07, 26.37, 146.02), 64.8, Vector3.new(2.8, -8.0, -11.9), "F", Vector3.new(-0.46, -0.87, -0.17)},
            			{2.900, Vector3.new(34.02, 25.70, 145.39), 84.5, Vector3.new(-4.2, -17.8, -12.6), "F", Vector3.new(-0.51, -0.86, 0.01)},
            			{2.952, Vector3.new(33.58, 24.42, 144.78), 96.2, Vector3.new(-11.4, -28.5, -9.9), "F", Vector3.new(-0.47, -0.87, 0.12)},
            			{3.002, Vector3.new(33.60, 22.80, 144.84), 102.0, Vector3.new(-2.7, -37.0, 3.8), "F", Vector3.new(-0.47, -0.88, 0.10)},
            			{3.036, Vector3.new(33.62, 22.51, 144.90), 75.5, Vector3.new(-6.1, 17.6, -0.4), "L", Vector3.new(-0.46, -0.86, -0.20)},
            			{3.069, Vector3.new(33.99, 22.88, 144.81), 7.8, Vector3.new(0.0, 10.4, -1.7), "R", Vector3.new(-0.06, -0.90, -0.42)},
            			{3.086, Vector3.new(33.99, 23.50, 144.78), 9.2, Vector3.new(0.0, 35.7, -1.7), "J", Vector3.new(-0.07, -0.91, -0.42)},
            			{3.100, Vector3.new(34.01, 24.06, 144.77), 20.5, Vector3.new(0.0, 32.4, -0.1), "F", Vector3.new(-0.15, -0.90, -0.41)},
            			{3.152, Vector3.new(34.01, 25.51, 144.77), 66.1, Vector3.new(0.0, 21.8, -0.0), "F", Vector3.new(-0.41, -0.89, -0.18)},
            			{3.201, Vector3.new(34.01, 26.33, 144.77), 89.3, Vector3.new(0.0, 12.0, -0.0), "F", Vector3.new(-0.46, -0.89, -0.01)},
            			{3.251, Vector3.new(34.01, 26.66, 144.77), 91.2, Vector3.new(0.0, 3.0, -0.0), "F", Vector3.new(-0.46, -0.89, 0.01)},
            			{3.300, Vector3.new(34.01, 26.54, 144.77), 93.9, Vector3.new(0.0, -6.8, -0.0), "F", Vector3.new(-0.46, -0.88, 0.03)},
            			{3.320, Vector3.new(34.01, 26.35, 144.77), 95.3, Vector3.new(0.0, -10.9, -0.0), "F", Vector3.new(-0.46, -0.88, 0.04)},
            			{3.369, Vector3.new(33.82, 25.54, 144.79), 96.6, Vector3.new(-7.1, -20.7, 0.8), "F", Vector3.new(-0.46, -0.88, 0.05)},
            			{3.418, Vector3.new(33.40, 24.38, 144.86), 90.2, Vector3.new(-6.1, -27.8, 3.2), "F", Vector3.new(-0.48, -0.88, 0.03)},
            			{3.469, Vector3.new(33.55, 23.08, 144.99), 80.7, Vector3.new(-5.7, 0.7, -2.1), "L", Vector3.new(-0.48, -0.87, -0.13)},
            			{3.503, Vector3.new(33.94, 23.08, 144.86), 11.8, Vector3.new(0.6, -2.6, -1.9), "R", Vector3.new(-0.10, -0.86, -0.51)},
            			{3.517, Vector3.new(34.01, 23.54, 144.84), -14.8, Vector3.new(0.6, 36.5, -1.9), "J", Vector3.new(0.12, -0.89, -0.45)},
            			{3.535, Vector3.new(34.02, 24.12, 144.78), -14.6, Vector3.new(1.2, 33.3, -4.2), "F", Vector3.new(0.11, -0.89, -0.44)},
            			{3.536, Vector3.new(34.02, 24.12, 144.78), -14.6, Vector3.new(1.2, 33.3, -4.2), "F", Vector3.new(0.11, -0.89, -0.44)},
            			{3.585, Vector3.new(34.04, 25.51, 144.72), 30.4, Vector3.new(0.0, 23.4, -0.0), "F", Vector3.new(-0.24, -0.88, -0.41)},
            			{3.635, Vector3.new(34.04, 26.42, 144.72), 69.5, Vector3.new(0.0, 13.6, -0.0), "F", Vector3.new(-0.45, -0.88, -0.17)},
            			{3.684, Vector3.new(34.04, 26.84, 144.72), 88.4, Vector3.new(0.0, 3.8, -0.0), "F", Vector3.new(-0.47, -0.88, -0.01)},
            			{3.734, Vector3.new(34.04, 26.76, 144.72), 95.0, Vector3.new(0.0, -6.0, -0.0), "F", Vector3.new(-0.48, -0.87, 0.04)},
            			{3.770, Vector3.new(34.04, 26.38, 144.72), 96.1, Vector3.new(0.0, -13.3, -0.0), "F", Vector3.new(-0.49, -0.87, 0.05)},
            			{3.818, Vector3.new(33.88, 25.55, 144.74), 97.1, Vector3.new(-6.5, -22.3, 0.8), "F", Vector3.new(-0.49, -0.87, 0.06)},
            			{3.852, Vector3.new(33.57, 24.68, 144.78), 97.1, Vector3.new(-11.2, -28.9, 1.4), "F", Vector3.new(-0.49, -0.87, 0.06)},
            			{3.889, Vector3.new(33.41, 23.47, 144.87), 88.3, Vector3.new(-3.8, -35.3, 2.8), "F", Vector3.new(-0.49, -0.87, 0.06)},
            			{3.935, Vector3.new(33.60, 22.46, 144.95), 75.8, Vector3.new(-3.3, 16.7, -5.7), "L", Vector3.new(-0.51, -0.85, -0.16)},
            			{3.969, Vector3.new(33.96, 22.91, 144.61), 6.5, Vector3.new(-0.4, 10.5, -9.5), "R", Vector3.new(-0.05, -0.85, -0.53)},
            			{3.985, Vector3.new(33.95, 23.53, 144.45), -6.3, Vector3.new(-0.4, 35.7, -9.5), "J", Vector3.new(0.06, -0.86, -0.51)},
            			{4.001, Vector3.new(33.99, 24.09, 144.29), -12.1, Vector3.new(2.4, 32.2, -9.5), "F", Vector3.new(0.08, -0.85, -0.52)},
            			{4.052, Vector3.new(34.35, 25.52, 143.79), -23.0, Vector3.new(10.1, 21.6, -8.9), "F", Vector3.new(0.15, -0.83, -0.53)},
            			{4.101, Vector3.new(34.95, 26.29, 143.44), -31.3, Vector3.new(14.6, 12.6, -6.4), "F", Vector3.new(0.25, -0.82, -0.51)},
            			{4.151, Vector3.new(35.72, 26.66, 143.23), -39.3, Vector3.new(15.7, 2.8, -3.0), "F", Vector3.new(0.32, -0.82, -0.46)},
            			{4.152, Vector3.new(35.72, 26.66, 143.23), -39.3, Vector3.new(15.7, 2.8, -3.0), "F", Vector3.new(0.32, -0.82, -0.46)},
            			{4.201, Vector3.new(36.57, 26.50, 143.06), -36.3, Vector3.new(15.6, -7.8, -3.6), "F", Vector3.new(0.29, -0.82, -0.50)},
            			{4.250, Vector3.new(37.27, 25.92, 142.85), -33.0, Vector3.new(15.3, -16.8, -4.8), "F", Vector3.new(0.26, -0.82, -0.51)},
            			{4.285, Vector3.new(37.78, 25.23, 142.69), -30.4, Vector3.new(15.2, -23.3, -5.0), "F", Vector3.new(0.25, -0.82, -0.51)},
            			{4.334, Vector3.new(37.96, 26.77, 142.62), -25.6, Vector3.new(6.6, 26.2, -2.7), "F", Vector3.new(0.19, -0.82, -0.54)},
            			{4.385, Vector3.new(38.46, 27.81, 142.39), -20.5, Vector3.new(12.6, 16.4, -6.6), "F", Vector3.new(0.14, -0.82, -0.55)},
            			{4.434, Vector3.new(39.13, 28.36, 141.97), -16.3, Vector3.new(13.3, 6.6, -8.9), "F", Vector3.new(0.10, -0.82, -0.56)},
            			{4.484, Vector3.new(39.78, 28.43, 141.51), -14.4, Vector3.new(13.1, -3.2, -9.2), "F", Vector3.new(0.10, -0.82, -0.56)},
            			{4.534, Vector3.new(40.44, 28.00, 141.05), -14.7, Vector3.new(13.0, -13.0, -9.3), "F", Vector3.new(0.09, -0.82, -0.56)},
            			{4.584, Vector3.new(41.08, 27.08, 140.57), -12.7, Vector3.new(12.6, -22.9, -9.8), "F", Vector3.new(0.07, -0.82, -0.57)},
            			{4.635, Vector3.new(41.70, 25.67, 140.07), -12.2, Vector3.new(12.5, -32.7, -10.0), "F", Vector3.new(0.06, -0.82, -0.57)},
            			{4.684, Vector3.new(42.32, 23.77, 139.57), -12.5, Vector3.new(12.5, -42.5, -10.0), "F", Vector3.new(0.06, -0.82, -0.57)},
            			{4.735, Vector3.new(42.97, 22.39, 139.58), -50.3, Vector3.new(14.0, 18.0, -1.1), "L", Vector3.new(0.47, -0.82, -0.33)},
            			{4.768, Vector3.new(43.40, 22.83, 139.61), -71.4, Vector3.new(11.3, 10.0, 0.1), "R", Vector3.new(0.45, -0.88, -0.15)},
            			{4.786, Vector3.new(43.59, 23.44, 139.62), -58.0, Vector3.new(11.3, 35.7, 0.1), "J", Vector3.new(0.41, -0.87, -0.26)},
            			{4.801, Vector3.new(43.80, 24.00, 139.63), -48.7, Vector3.new(13.2, 32.4, 1.6), "F", Vector3.new(0.34, -0.87, -0.36)},
            			{4.802, Vector3.new(43.80, 24.00, 139.63), -48.7, Vector3.new(13.2, 32.4, 1.6), "F", Vector3.new(0.34, -0.87, -0.36)},
            			{4.851, Vector3.new(44.41, 25.36, 139.53), -11.2, Vector3.new(10.8, 22.6, -5.0), "F", Vector3.new(0.09, -0.86, -0.51)},
            			{4.852, Vector3.new(44.41, 25.36, 139.53), -11.2, Vector3.new(10.8, 22.6, -5.0), "F", Vector3.new(0.09, -0.86, -0.51)},
            			{4.902, Vector3.new(44.78, 26.23, 139.36), 0.6, Vector3.new(4.4, 12.8, -2.0), "F", Vector3.new(-0.01, -0.86, -0.51)},
            			{4.951, Vector3.new(44.84, 26.60, 139.33), 5.1, Vector3.new(0.0, 3.0, -0.0), "F", Vector3.new(-0.05, -0.86, -0.50)},
            			{5.001, Vector3.new(44.84, 26.49, 139.33), 6.3, Vector3.new(0.0, -6.8, -0.0), "F", Vector3.new(-0.06, -0.86, -0.51)},
            			{5.035, Vector3.new(44.84, 26.14, 139.33), 6.4, Vector3.new(0.0, -13.3, -0.0), "F", Vector3.new(-0.06, -0.86, -0.51)},
            			{5.084, Vector3.new(44.82, 25.20, 139.14), 6.5, Vector3.new(-0.8, -23.2, -7.1), "F", Vector3.new(-0.06, -0.86, -0.51)},
            			{5.135, Vector3.new(44.62, 23.83, 139.10), 5.6, Vector3.new(-4.3, -31.9, -1.7), "F", Vector3.new(-0.05, -0.86, -0.51)},
            			{5.168, Vector3.new(44.53, 23.02, 139.12), -8.1, Vector3.new(0.1, -0.5, -6.7), "L", Vector3.new(0.14, -0.84, -0.52)},
            			{5.169, Vector3.new(44.53, 23.02, 139.12), -8.1, Vector3.new(0.1, -0.5, -6.7), "L", Vector3.new(0.14, -0.84, -0.52)},
            			{5.202, Vector3.new(44.54, 23.10, 139.56), -70.2, Vector3.new(0.0, 0.3, 0.0), "R", Vector3.new(0.45, -0.88, -0.17)},
            			{5.219, Vector3.new(44.54, 23.71, 139.63), -70.1, Vector3.new(0.0, 35.7, 0.0), "J", Vector3.new(0.42, -0.89, -0.15)},
            			{5.234, Vector3.new(44.54, 24.27, 139.63), -55.7, Vector3.new(0.0, 32.4, 0.0), "F", Vector3.new(0.38, -0.89, -0.26)},
            			{5.285, Vector3.new(44.54, 25.63, 139.63), -12.9, Vector3.new(0.0, 22.6, 0.0), "F", Vector3.new(0.11, -0.88, -0.46)},
            			{5.335, Vector3.new(44.54, 26.55, 139.63), -2.1, Vector3.new(0.0, 12.0, 0.0), "F", Vector3.new(0.02, -0.89, -0.46)},
            			{5.384, Vector3.new(44.54, 26.87, 139.63), -2.4, Vector3.new(0.0, 3.0, 0.0), "F", Vector3.new(0.02, -0.89, -0.46)},
            			{5.402, Vector3.new(44.54, 26.89, 139.63), -2.4, Vector3.new(0.0, -0.3, 0.0), "F", Vector3.new(0.02, -0.89, -0.46)},
            			{5.452, Vector3.new(44.55, 26.56, 139.41), -1.8, Vector3.new(0.3, -10.9, -7.7), "F", Vector3.new(0.01, -0.89, -0.47)},
            			{5.502, Vector3.new(44.58, 25.86, 139.00), -0.1, Vector3.new(0.4, -16.1, -1.5), "F", Vector3.new(0.01, -0.89, -0.46)},
            			{5.552, Vector3.new(44.72, 24.82, 139.02), -1.0, Vector3.new(3.9, -25.3, -0.4), "F", Vector3.new(0.01, -0.89, -0.46)},
            			{5.553, Vector3.new(44.72, 24.82, 139.02), -1.0, Vector3.new(3.9, -25.3, -0.4), "F", Vector3.new(0.01, -0.89, -0.46)},
            			{5.601, Vector3.new(44.89, 23.29, 139.10), -4.5, Vector3.new(3.3, -35.1, 1.8), "F", Vector3.new(0.04, -0.88, -0.47)},
            			{5.619, Vector3.new(44.89, 23.02, 139.25), -16.2, Vector3.new(0.1, -2.2, 0.2), "L", Vector3.new(0.14, -0.87, -0.48)},
            			{5.651, Vector3.new(44.89, 23.10, 139.55), -73.9, Vector3.new(-0.0, 1.2, 0.0), "R", Vector3.new(0.47, -0.87, -0.14)},
            			{5.669, Vector3.new(44.89, 23.86, 139.55), -84.8, Vector3.new(-0.0, 34.9, 0.0), "J", Vector3.new(0.45, -0.89, -0.04)},
            			{5.670, Vector3.new(44.89, 23.86, 139.55), -84.8, Vector3.new(-0.0, 34.9, 0.0), "J", Vector3.new(0.45, -0.89, -0.04)},
            			{5.687, Vector3.new(44.91, 24.28, 139.59), -76.2, Vector3.new(1.8, 32.4, -0.2), "F", Vector3.new(0.45, -0.89, -0.12)},
            			{5.735, Vector3.new(45.15, 25.62, 139.55), -24.0, Vector3.new(6.8, 22.3, -3.9), "F", Vector3.new(0.18, -0.88, -0.45)},
            			{5.752, Vector3.new(45.27, 25.96, 139.46), -9.5, Vector3.new(6.6, 19.0, -6.3), "F", Vector3.new(0.06, -0.88, -0.48)},
            			{5.801, Vector3.new(45.45, 26.64, 139.28), 4.0, Vector3.new(1.4, 9.2, -1.3), "F", Vector3.new(-0.03, -0.88, -0.48)},
            			{5.852, Vector3.new(45.46, 26.84, 139.27), 4.0, Vector3.new(0.0, -0.6, -0.0), "F", Vector3.new(-0.03, -0.88, -0.48)},
            			{5.885, Vector3.new(45.46, 26.70, 139.27), 4.3, Vector3.new(0.0, -7.1, -0.0), "F", Vector3.new(-0.04, -0.88, -0.48)},
            			{5.934, Vector3.new(45.45, 26.08, 139.08), 4.8, Vector3.new(-0.6, -16.9, -7.1), "F", Vector3.new(-0.04, -0.88, -0.48)},
            			{5.969, Vector3.new(45.37, 25.35, 139.08), 3.8, Vector3.new(-2.3, -22.0, 1.8), "F", Vector3.new(-0.04, -0.88, -0.48)},
            			{6.018, Vector3.new(45.26, 24.13, 139.05), 4.2, Vector3.new(-1.9, -30.5, -0.1), "F", Vector3.new(-0.04, -0.88, -0.48)},
            			{6.069, Vector3.new(45.18, 22.18, 139.05), -3.1, Vector3.new(-1.1, -40.3, -2.9), "F", Vector3.new(0.05, -0.88, -0.48)},
            			{6.085, Vector3.new(45.19, 22.25, 139.36), -27.0, Vector3.new(1.1, 16.4, -3.6), "L", Vector3.new(0.26, -0.87, -0.42)},
            			{6.135, Vector3.new(45.43, 23.04, 139.55), -93.1, Vector3.new(3.7, 11.5, -1.5), "R", Vector3.new(0.36, -0.93, 0.01)},
            			{6.152, Vector3.new(45.50, 23.66, 139.53), -79.5, Vector3.new(3.7, 35.7, -1.5), "J", Vector3.new(0.37, -0.93, -0.07)},
            			{6.169, Vector3.new(45.53, 24.20, 139.62), -61.6, Vector3.new(1.3, 31.7, 0.1), "F", Vector3.new(0.34, -0.92, -0.18)},
            			{6.218, Vector3.new(45.54, 25.52, 139.62), -15.3, Vector3.new(0.0, 21.9, 0.0), "F", Vector3.new(0.11, -0.91, -0.39)},
            			{6.267, Vector3.new(45.54, 26.35, 139.62), -0.8, Vector3.new(0.0, 12.1, 0.0), "F", Vector3.new(0.01, -0.92, -0.40)},
            			{6.318, Vector3.new(45.54, 26.69, 139.62), 3.1, Vector3.new(0.0, 2.3, 0.0), "F", Vector3.new(-0.02, -0.92, -0.40)},
            			{6.351, Vector3.new(45.54, 26.65, 139.62), 5.3, Vector3.new(0.0, -4.3, 0.0), "F", Vector3.new(-0.04, -0.92, -0.40)},
            			{6.402, Vector3.new(45.51, 26.10, 139.39), 6.6, Vector3.new(-0.8, -14.9, -7.7), "F", Vector3.new(-0.05, -0.92, -0.40)},
            			{6.453, Vector3.new(45.46, 25.16, 139.03), 1.5, Vector3.new(-0.6, -20.9, -0.7), "F", Vector3.new(-0.04, -0.92, -0.40)},
            			{6.501, Vector3.new(45.36, 23.85, 139.04), 3.9, Vector3.new(-2.8, -30.5, -0.6), "F", Vector3.new(-0.03, -0.92, -0.40)},
            			{6.535, Vector3.new(45.31, 23.08, 139.10), -6.4, Vector3.new(-0.3, -6.9, -6.8), "L", Vector3.new(0.10, -0.90, -0.42)},
            			{6.568, Vector3.new(45.43, 23.08, 139.57), -72.0, Vector3.new(2.0, -2.1, 0.4), "R", Vector3.new(0.38, -0.92, -0.12)},
            			{6.584, Vector3.new(45.46, 23.70, 139.60), -79.2, Vector3.new(2.0, 35.7, 0.4), "J", Vector3.new(0.34, -0.94, -0.06)},
            			{6.601, Vector3.new(45.52, 24.26, 139.62), -68.1, Vector3.new(4.3, 32.4, -0.2), "F", Vector3.new(0.34, -0.93, -0.14)},
            			{6.619, Vector3.new(45.61, 24.76, 139.60), -49.0, Vector3.new(6.4, 29.2, -1.4), "F", Vector3.new(0.29, -0.92, -0.27)},
            			{6.669, Vector3.new(45.74, 26.03, 139.57), 0.6, Vector3.new(0.0, 18.5, -0.0), "F", Vector3.new(-0.00, -0.91, -0.41)},
            			{6.719, Vector3.new(45.74, 26.66, 139.57), 7.5, Vector3.new(0.0, 9.5, -0.0), "F", Vector3.new(-0.05, -0.92, -0.40)},
            			{6.767, Vector3.new(45.74, 26.87, 139.57), 7.6, Vector3.new(0.0, -0.3, -0.0), "F", Vector3.new(-0.05, -0.91, -0.40)},
            			{6.803, Vector3.new(45.74, 26.74, 139.57), 8.1, Vector3.new(0.0, -6.8, -0.0), "F", Vector3.new(-0.06, -0.91, -0.40)},
            			{6.852, Vector3.new(45.71, 26.13, 139.38), 9.3, Vector3.new(-1.1, -16.6, -7.1), "F", Vector3.new(-0.07, -0.91, -0.40)},
            			{6.902, Vector3.new(45.65, 25.10, 139.05), 6.3, Vector3.new(-0.7, -21.7, 0.9), "F", Vector3.new(-0.07, -0.91, -0.40)},
            			{6.951, Vector3.new(45.62, 23.75, 139.05), 8.9, Vector3.new(-0.3, -31.1, 0.1), "F", Vector3.new(-0.06, -0.92, -0.40)},
            			{7.000, Vector3.new(45.57, 22.46, 139.21), -15.7, Vector3.new(-0.2, 11.6, -4.7), "L", Vector3.new(0.15, -0.90, -0.40)},
            			{7.036, Vector3.new(45.70, 22.87, 139.53), -93.1, Vector3.new(4.3, 10.2, -2.9), "L", Vector3.new(0.40, -0.91, 0.01)},
            			{7.051, Vector3.new(45.74, 22.99, 139.59), -111.6, Vector3.new(1.3, 5.8, 0.2), "R", Vector3.new(0.32, -0.94, 0.13)},
            			{7.053, Vector3.new(45.74, 22.99, 139.59), -111.6, Vector3.new(1.3, 5.8, 0.2), "R", Vector3.new(0.32, -0.94, 0.13)},
            			{7.070, Vector3.new(45.76, 23.61, 139.63), -112.5, Vector3.new(1.3, 35.7, 0.2), "J", Vector3.new(0.32, -0.94, 0.13)},
            			{7.085, Vector3.new(45.79, 24.17, 139.66), -112.6, Vector3.new(2.1, 32.4, 2.5), "F", Vector3.new(0.35, -0.93, 0.11)},
            			{7.134, Vector3.new(45.99, 25.52, 139.95), -94.2, Vector3.new(6.0, 22.6, 8.3), "F", Vector3.new(0.37, -0.93, -0.02)},
            			{7.153, Vector3.new(46.11, 25.87, 140.10), -86.1, Vector3.new(8.2, 19.4, 9.2), "F", Vector3.new(0.36, -0.93, -0.07)},
            			{7.185, Vector3.new(46.33, 26.39, 140.48), -75.2, Vector3.new(5.8, 12.8, 13.3), "F", Vector3.new(0.32, -0.94, -0.13)},
            			{7.235, Vector3.new(46.71, 26.77, 141.25), -66.6, Vector3.new(7.9, 2.2, 13.9), "F", Vector3.new(0.28, -0.94, -0.18)},
            			{7.285, Vector3.new(47.18, 26.62, 141.90), -56.1, Vector3.new(10.0, -7.6, 12.5), "F", Vector3.new(0.27, -0.94, -0.24)},
            			{7.334, Vector3.new(47.68, 26.04, 142.43), -48.6, Vector3.new(11.6, -16.6, 11.0), "F", Vector3.new(0.23, -0.94, -0.27)},
            			{7.384, Vector3.new(48.31, 24.95, 142.93), -42.1, Vector3.new(13.0, -26.4, 9.4), "F", Vector3.new(0.20, -0.94, -0.29)},
            			{7.385, Vector3.new(48.31, 24.95, 142.93), -42.1, Vector3.new(13.0, -26.4, 9.4), "F", Vector3.new(0.20, -0.94, -0.29)},
            			{7.419, Vector3.new(48.38, 26.02, 142.98), -41.9, Vector3.new(3.9, 29.5, 2.7), "F", Vector3.new(0.20, -0.94, -0.29)},
            			{7.468, Vector3.new(48.76, 27.23, 143.04), -54.5, Vector3.new(10.6, 19.7, 0.3), "F", Vector3.new(0.27, -0.93, -0.23)},
            			{7.519, Vector3.new(49.49, 27.99, 143.17), -82.3, Vector3.new(14.6, 9.0, 5.6), "F", Vector3.new(0.36, -0.93, -0.09)},
            			{7.551, Vector3.new(49.89, 28.15, 143.40), -83.5, Vector3.new(13.3, 3.3, 8.8), "F", Vector3.new(0.37, -0.93, -0.07)},
            			{7.600, Vector3.new(50.66, 28.02, 143.65), -79.2, Vector3.new(14.9, -7.3, 1.2), "F", Vector3.new(0.37, -0.93, -0.07)},
            			{7.651, Vector3.new(51.37, 27.46, 143.57), -79.2, Vector3.new(15.7, -16.3, -3.0), "F", Vector3.new(0.37, -0.93, -0.07)},
            			{7.700, Vector3.new(52.15, 26.38, 143.42), -79.1, Vector3.new(15.7, -26.1, -3.0), "F", Vector3.new(0.37, -0.93, -0.07)},
            			{7.750, Vector3.new(52.94, 24.81, 143.27), -79.9, Vector3.new(15.7, -35.9, -3.0), "F", Vector3.new(0.37, -0.93, -0.07)},
            			{7.802, Vector3.new(53.10, 23.07, 143.23), -109.2, Vector3.new(7.1, -7.7, 2.2), "L", Vector3.new(0.34, -0.92, 0.21)},
            			{7.835, Vector3.new(52.81, 23.08, 143.38), -164.7, Vector3.new(0.0, -1.2, 2.9), "R", Vector3.new(0.07, -0.96, 0.26)},
            			{7.852, Vector3.new(52.78, 23.69, 143.43), -155.4, Vector3.new(0.0, 35.7, 2.9), "J", Vector3.new(0.11, -0.96, 0.25)},
            			{7.867, Vector3.new(52.79, 24.26, 143.50), -140.7, Vector3.new(1.2, 32.4, 5.0), "F", Vector3.new(0.19, -0.95, 0.23)},
            			{7.887, Vector3.new(52.84, 24.88, 143.62), -126.5, Vector3.new(3.6, 28.3, 6.8), "F", Vector3.new(0.26, -0.95, 0.18)},
            			{7.934, Vector3.new(52.93, 25.95, 143.79), -86.2, Vector3.new(0.5, 19.4, 1.0), "F", Vector3.new(0.34, -0.94, -0.02)},
            			{7.985, Vector3.new(52.93, 26.66, 143.79), -76.9, Vector3.new(0.0, 9.5, 0.0), "F", Vector3.new(0.32, -0.94, -0.07)},
            			{8.035, Vector3.new(52.93, 26.87, 143.79), -74.8, Vector3.new(0.0, -0.3, 0.0), "F", Vector3.new(0.32, -0.94, -0.09)},
            			{8.085, Vector3.new(52.93, 26.59, 143.79), -74.8, Vector3.new(0.0, -10.1, 0.0), "F", Vector3.new(0.32, -0.94, -0.09)},
            			{8.135, Vector3.new(52.93, 25.82, 143.79), -74.5, Vector3.new(0.0, -19.9, 0.0), "F", Vector3.new(0.32, -0.94, -0.09)},
            			{8.136, Vector3.new(52.93, 25.82, 143.79), -74.5, Vector3.new(0.0, -19.9, 0.0), "F", Vector3.new(0.32, -0.94, -0.09)},
            			{8.155, Vector3.new(52.97, 25.36, 143.78), -74.3, Vector3.new(2.9, -24.0, -0.8), "F", Vector3.new(0.31, -0.95, -0.09)},
            			{8.201, Vector3.new(53.23, 24.03, 143.85), -80.1, Vector3.new(8.1, -33.0, 3.2), "F", Vector3.new(0.31, -0.95, -0.09)},
            			{8.252, Vector3.new(53.27, 22.13, 143.92), -95.1, Vector3.new(3.1, -42.5, 2.9), "F", Vector3.new(0.34, -0.94, 0.00)},
            			{8.268, Vector3.new(53.10, 22.30, 144.03), -109.7, Vector3.new(4.5, 21.1, 8.9), "L", Vector3.new(0.31, -0.94, 0.14)},
            			{8.301, Vector3.new(52.78, 22.86, 144.46), -158.3, Vector3.new(-0.6, 13.3, 11.3), "R", Vector3.new(0.07, -0.98, 0.19)},
            			{8.318, Vector3.new(52.77, 23.48, 144.64), -155.9, Vector3.new(-0.6, 35.7, 11.3), "J", Vector3.new(0.08, -0.98, 0.17)},
            			{8.335, Vector3.new(52.74, 24.04, 144.85), -150.0, Vector3.new(-2.6, 32.4, 12.7), "F", Vector3.new(0.12, -0.98, 0.17)},
            			{8.385, Vector3.new(52.69, 25.40, 145.60), -109.5, Vector3.new(2.0, 22.6, 15.4), "F", Vector3.new(0.28, -0.96, 0.06)},
            			{8.434, Vector3.new(52.97, 26.26, 146.29), -74.4, Vector3.new(8.4, 12.8, 12.3), "F", Vector3.new(0.28, -0.95, -0.12)},
            			{8.469, Vector3.new(53.31, 26.57, 146.64), -54.4, Vector3.new(11.5, 6.3, 8.7), "F", Vector3.new(0.23, -0.95, -0.21)},
            			{8.519, Vector3.new(54.02, 26.60, 146.90), -30.1, Vector3.new(14.1, -4.3, 1.5), "F", Vector3.new(0.13, -0.94, -0.33)},
            			{8.567, Vector3.new(54.66, 26.17, 146.80), -9.4, Vector3.new(13.6, -13.3, -5.0), "F", Vector3.new(0.02, -0.92, -0.39)},
            			{8.618, Vector3.new(55.27, 25.24, 146.37), 5.2, Vector3.new(10.7, -23.2, -11.5), "F", Vector3.new(-0.07, -0.91, -0.41)},
            			{8.668, Vector3.new(55.58, 23.85, 146.14), 5.3, Vector3.new(3.6, -31.9, -1.2), "F", Vector3.new(-0.09, -0.91, -0.41)},
            			{8.669, Vector3.new(55.58, 23.85, 146.14), 5.3, Vector3.new(3.6, -31.9, -1.2), "F", Vector3.new(-0.09, -0.91, -0.41)},
            			{8.702, Vector3.new(55.65, 23.04, 146.21), -13.6, Vector3.new(1.0, -0.8, -5.8), "L", Vector3.new(0.15, -0.90, -0.41)},
            			{8.736, Vector3.new(55.77, 23.06, 146.56), -73.4, Vector3.new(1.8, -1.7, 0.2), "R", Vector3.new(0.33, -0.94, -0.09)},
            			{8.752, Vector3.new(55.80, 23.68, 146.62), -72.6, Vector3.new(1.8, 35.7, 0.2), "J", Vector3.new(0.32, -0.94, -0.10)},
            			{8.768, Vector3.new(55.81, 24.24, 146.62), -62.3, Vector3.new(0.1, 32.4, 0.0), "F", Vector3.new(0.32, -0.93, -0.17)},
            			{8.819, Vector3.new(55.81, 25.59, 146.62), -21.5, Vector3.new(0.0, 22.6, 0.0), "F", Vector3.new(0.15, -0.92, -0.37)},
            			{8.868, Vector3.new(55.81, 26.46, 146.62), -7.6, Vector3.new(0.0, 12.8, 0.0), "F", Vector3.new(0.05, -0.92, -0.39)},
            			{8.918, Vector3.new(55.81, 26.84, 146.62), -7.4, Vector3.new(0.0, 3.0, 0.0), "F", Vector3.new(0.05, -0.92, -0.38)},
            			{8.969, Vector3.new(55.81, 26.69, 146.62), -7.2, Vector3.new(0.0, -7.6, 0.0), "F", Vector3.new(0.05, -0.92, -0.39)},
            			{9.017, Vector3.new(55.81, 26.11, 146.62), -6.2, Vector3.new(0.0, -16.6, 0.0), "F", Vector3.new(0.04, -0.92, -0.39)},
            			{9.035, Vector3.new(55.81, 25.80, 146.62), -6.0, Vector3.new(0.0, -19.9, 0.0), "F", Vector3.new(0.04, -0.92, -0.39)},
            			{9.084, Vector3.new(55.83, 24.54, 146.43), -6.0, Vector3.new(0.7, -29.7, -7.1), "F", Vector3.new(0.04, -0.92, -0.39)},
            			{9.121, Vector3.new(55.86, 23.43, 146.10), -6.2, Vector3.new(1.2, -36.2, -11.9), "F", Vector3.new(0.04, -0.92, -0.39)},
            			{9.151, Vector3.new(56.00, 22.64, 146.14), -10.3, Vector3.new(3.6, 6.5, -5.8), "L", Vector3.new(0.10, -0.92, -0.39)},
            			{9.203, Vector3.new(56.28, 23.01, 146.59), -86.1, Vector3.new(3.2, 2.8, 0.0), "R", Vector3.new(0.32, -0.95, -0.02)},
            			{9.218, Vector3.new(56.32, 23.48, 146.59), -77.9, Vector3.new(3.2, 36.5, 0.0), "J", Vector3.new(0.33, -0.94, -0.07)},
            			{9.235, Vector3.new(56.40, 24.05, 146.62), -66.3, Vector3.new(5.4, 33.1, -0.2), "F", Vector3.new(0.32, -0.93, -0.15)},
            			{9.252, Vector3.new(56.51, 24.57, 146.60), -51.1, Vector3.new(7.4, 29.8, -1.6), "F", Vector3.new(0.28, -0.93, -0.24)},
            			{9.302, Vector3.new(56.69, 25.79, 146.56), -11.1, Vector3.new(0.4, 20.0, -0.1), "F", Vector3.new(0.07, -0.93, -0.37)},
            			{9.351, Vector3.new(56.69, 26.52, 146.56), -4.9, Vector3.new(0.0, 10.2, -0.0), "F", Vector3.new(0.03, -0.93, -0.35)},
            			{9.400, Vector3.new(56.69, 26.77, 146.56), -4.5, Vector3.new(0.0, 0.4, -0.0), "F", Vector3.new(0.03, -0.94, -0.35)},
            			{9.436, Vector3.new(56.69, 26.66, 146.56), -3.6, Vector3.new(0.0, -6.2, -0.0), "F", Vector3.new(0.02, -0.93, -0.36)},
            			{9.483, Vector3.new(56.70, 26.08, 146.37), -2.1, Vector3.new(0.4, -16.0, -7.1), "F", Vector3.new(0.01, -0.93, -0.36)},
            			{9.537, Vector3.new(56.73, 24.98, 146.02), 0.1, Vector3.new(0.4, -21.7, 0.3), "F", Vector3.new(0.01, -0.93, -0.36)},
            			{9.586, Vector3.new(56.85, 23.63, 146.08), -3.4, Vector3.new(1.9, -31.5, 0.7), "F", Vector3.new(0.02, -0.94, -0.35)},
            			{9.601, Vector3.new(56.91, 23.21, 146.19), -10.0, Vector3.new(4.4, -34.0, 2.5), "F", Vector3.new(0.07, -0.94, -0.34)},
            			{9.618, Vector3.new(56.92, 22.97, 146.38), -26.1, Vector3.new(0.1, -0.6, 0.3), "L", Vector3.new(0.17, -0.93, -0.33)},
            			{9.651, Vector3.new(56.92, 23.08, 146.57), -88.0, Vector3.new(-0.0, 1.6, 0.0), "R", Vector3.new(0.35, -0.94, -0.02)},
            			{9.669, Vector3.new(56.92, 23.70, 146.57), -95.4, Vector3.new(-0.0, 35.7, 0.0), "J", Vector3.new(0.32, -0.95, 0.03)},
            			{9.685, Vector3.new(56.92, 24.26, 146.57), -80.7, Vector3.new(-0.0, 32.4, 0.0), "F", Vector3.new(0.34, -0.94, -0.06)},
            			{9.735, Vector3.new(56.92, 25.61, 146.61), -15.5, Vector3.new(-0.0, 22.6, 0.0), "F", Vector3.new(0.09, -0.94, -0.32)},
            			{9.785, Vector3.new(56.92, 26.48, 146.61), 0.4, Vector3.new(-0.0, 12.8, 0.0), "F", Vector3.new(-0.00, -0.95, -0.32)},
            			{9.835, Vector3.new(56.92, 26.85, 146.61), -0.0, Vector3.new(-0.0, 3.0, 0.0), "F", Vector3.new(0.00, -0.95, -0.31)},
            			{9.869, Vector3.new(56.92, 26.83, 146.61), 0.3, Vector3.new(-0.0, -3.5, 0.0), "F", Vector3.new(-0.00, -0.95, -0.31)},
            			{9.917, Vector3.new(56.92, 26.39, 146.42), 4.7, Vector3.new(-0.3, -13.3, -7.1), "F", Vector3.new(-0.03, -0.95, -0.32)},
            			{9.952, Vector3.new(56.88, 25.74, 146.07), 4.1, Vector3.new(-3.0, -18.9, -6.1), "F", Vector3.new(-0.04, -0.95, -0.32)},
            			{10.001, Vector3.new(56.48, 24.65, 146.12), 5.7, Vector3.new(-8.8, -27.9, -0.7), "F", Vector3.new(-0.03, -0.95, -0.32)},
            			{10.050, Vector3.new(56.16, 23.01, 146.09), -3.8, Vector3.new(-2.1, -36.9, 0.9), "F", Vector3.new(0.03, -0.94, -0.33)},
            			{10.069, Vector3.new(56.16, 22.93, 146.24), -17.2, Vector3.new(1.5, 3.6, -3.9), "L", Vector3.new(0.13, -0.94, -0.32)},
            			{10.070, Vector3.new(56.16, 22.93, 146.24), -17.2, Vector3.new(1.5, 3.6, -3.9), "L", Vector3.new(0.13, -0.94, -0.32)},
            			{10.102, Vector3.new(56.17, 23.10, 146.58), -84.1, Vector3.new(-0.0, 1.9, 0.0), "R", Vector3.new(0.30, -0.95, -0.03)},
            			{10.118, Vector3.new(56.17, 23.56, 146.58), -88.5, Vector3.new(-0.0, 36.5, 0.0), "J", Vector3.new(0.28, -0.96, -0.01)},
            			{10.133, Vector3.new(56.17, 24.14, 146.58), -81.5, Vector3.new(-0.0, 33.3, 0.0), "F", Vector3.new(0.29, -0.96, -0.04)},
            			{10.183, Vector3.new(56.17, 25.54, 146.61), -34.8, Vector3.new(-0.0, 23.4, 0.0), "F", Vector3.new(0.18, -0.95, -0.25)},
            			{10.235, Vector3.new(56.17, 26.44, 146.61), -3.8, Vector3.new(-0.0, 13.6, 0.0), "F", Vector3.new(0.02, -0.95, -0.32)},
            			{10.285, Vector3.new(56.17, 26.86, 146.61), 2.7, Vector3.new(-0.0, 3.8, 0.0), "F", Vector3.new(-0.02, -0.95, -0.32)},
            			{10.303, Vector3.new(56.17, 26.89, 146.61), 4.4, Vector3.new(-0.0, 0.6, 0.0), "F", Vector3.new(-0.02, -0.95, -0.32)},
            			{10.350, Vector3.new(56.15, 26.65, 146.42), 7.1, Vector3.new(-0.7, -9.3, -7.1), "F", Vector3.new(-0.04, -0.95, -0.32)},
            			{10.385, Vector3.new(56.10, 26.16, 146.08), 5.0, Vector3.new(-3.3, -14.8, -6.1), "F", Vector3.new(-0.04, -0.95, -0.32)},
            			{10.434, Vector3.new(55.68, 25.25, 146.14), 7.0, Vector3.new(-9.0, -23.8, -0.6), "F", Vector3.new(-0.04, -0.95, -0.32)},
            			{10.485, Vector3.new(55.28, 23.80, 146.05), 2.9, Vector3.new(-7.1, -33.3, -3.0), "F", Vector3.new(-0.02, -0.95, -0.32)},
            			{10.518, Vector3.new(55.25, 22.97, 146.37), -25.8, Vector3.new(1.8, 0.3, -3.4), "L", Vector3.new(0.18, -0.94, -0.30)},
            			{10.554, Vector3.new(55.36, 23.04, 146.58), -90.1, Vector3.new(1.1, -1.1, 0.0), "R", Vector3.new(0.29, -0.96, 0.00)},
            			{10.569, Vector3.new(55.38, 23.50, 146.58), -89.0, Vector3.new(1.1, 36.5, 0.0), "J", Vector3.new(0.29, -0.96, -0.00)},
            			{10.585, Vector3.new(55.42, 24.08, 146.58), -78.8, Vector3.new(3.5, 33.3, -0.0), "F", Vector3.new(0.31, -0.95, -0.07)},
            			{10.586, Vector3.new(55.42, 24.08, 146.58), -78.8, Vector3.new(3.5, 33.3, -0.0), "F", Vector3.new(0.31, -0.95, -0.07)},
            			{10.634, Vector3.new(55.46, 25.47, 146.62), -26.6, Vector3.new(0.0, 23.4, 0.0), "F", Vector3.new(0.16, -0.94, -0.31)},
            			{10.685, Vector3.new(55.46, 26.43, 146.62), -1.6, Vector3.new(0.0, 12.8, 0.0), "F", Vector3.new(0.01, -0.94, -0.34)},
            			{10.734, Vector3.new(55.46, 26.79, 146.62), 4.7, Vector3.new(0.0, 3.8, 0.0), "F", Vector3.new(-0.03, -0.94, -0.34)},
            			{10.783, Vector3.new(55.46, 26.72, 146.62), 9.6, Vector3.new(0.0, -6.0, 0.0), "F", Vector3.new(-0.06, -0.94, -0.34)},
            			{10.819, Vector3.new(55.46, 26.39, 146.62), 10.9, Vector3.new(0.0, -12.6, 0.0), "F", Vector3.new(-0.07, -0.94, -0.35)},
            			{10.867, Vector3.new(55.42, 25.50, 146.43), 10.9, Vector3.new(-1.4, -22.4, -7.0), "F", Vector3.new(-0.07, -0.94, -0.35)},
            			{10.919, Vector3.new(55.23, 24.02, 146.11), 6.4, Vector3.new(-6.1, -31.2, -0.5), "F", Vector3.new(-0.05, -0.94, -0.35)},
            			{10.934, Vector3.new(55.16, 23.61, 146.09), 5.1, Vector3.new(-5.7, -33.7, -2.3), "F", Vector3.new(-0.03, -0.94, -0.35)},
            			{10.969, Vector3.new(55.31, 22.97, 146.40), -30.0, Vector3.new(9.2, 4.6, -3.4), "L", Vector3.new(0.21, -0.93, -0.31)},
            			{11.001, Vector3.new(55.55, 22.95, 146.58), -94.1, Vector3.new(6.8, -3.0, -0.0), "R", Vector3.new(0.35, -0.94, 0.03)},
            			{11.019, Vector3.new(55.66, 23.57, 146.58), -109.1, Vector3.new(6.8, 35.7, -0.0), "J", Vector3.new(0.31, -0.94, 0.11)},
            			{11.035, Vector3.new(55.77, 24.13, 146.64), -119.1, Vector3.new(6.8, 32.4, 2.3), "F", Vector3.new(0.30, -0.94, 0.15)},
            			{11.084, Vector3.new(56.09, 25.49, 146.95), -122.8, Vector3.new(5.8, 22.6, 9.4), "F", Vector3.new(0.31, -0.94, 0.16)},
            			{11.134, Vector3.new(56.36, 26.35, 147.60), -120.2, Vector3.new(5.4, 12.8, 15.0), "F", Vector3.new(0.31, -0.94, 0.14)},
            			{11.185, Vector3.new(56.66, 26.73, 148.34), -118.4, Vector3.new(6.1, 3.0, 14.8), "F", Vector3.new(0.32, -0.94, 0.13)},
            			{11.218, Vector3.new(56.89, 26.69, 148.90), -119.8, Vector3.new(6.2, -4.3, 14.8), "F", Vector3.new(0.32, -0.94, 0.13)},
            			{11.269, Vector3.new(57.19, 26.20, 149.64), -122.3, Vector3.new(6.0, -14.2, 14.8), "F", Vector3.new(0.31, -0.94, 0.15)},
            			{11.318, Vector3.new(57.40, 25.33, 150.34), -133.7, Vector3.new(3.1, -23.2, 15.7), "F", Vector3.new(0.26, -0.94, 0.21)},
            			{11.367, Vector3.new(57.43, 23.91, 151.14), -144.5, Vector3.new(-0.6, -33.0, 16.0), "F", Vector3.new(0.21, -0.95, 0.24)},
            			{11.368, Vector3.new(57.43, 23.91, 151.14), -144.5, Vector3.new(-0.6, -33.0, 16.0), "F", Vector3.new(0.21, -0.95, 0.24)},
            			{11.403, Vector3.new(57.43, 24.98, 151.22), -143.3, Vector3.new(-0.3, 29.5, 4.8), "F", Vector3.new(0.22, -0.94, 0.24)},
            			{11.451, Vector3.new(57.25, 26.19, 151.57), -129.7, Vector3.new(-6.1, 19.7, 8.9), "F", Vector3.new(0.28, -0.94, 0.18)},
            			{11.469, Vector3.new(57.14, 26.48, 151.74), -126.5, Vector3.new(-7.2, 16.4, 11.0), "F", Vector3.new(0.29, -0.94, 0.16)},
            			{11.517, Vector3.new(56.96, 27.04, 152.35), -117.5, Vector3.new(-0.4, 6.6, 13.2), "F", Vector3.new(0.32, -0.94, 0.12)},
            			{11.570, Vector3.new(57.16, 27.08, 153.09), -107.1, Vector3.new(7.3, -4.1, 13.7), "F", Vector3.new(0.36, -0.93, 0.06)},
            			{11.617, Vector3.new(57.36, 26.70, 153.61), -91.5, Vector3.new(-0.5, -11.8, 9.1), "F", Vector3.new(0.39, -0.92, -0.02)},
            			{11.667, Vector3.new(57.23, 25.84, 154.02), -87.2, Vector3.new(-0.6, -21.7, 8.9), "F", Vector3.new(0.39, -0.92, -0.06)},
            			{11.702, Vector3.new(57.30, 25.00, 154.32), -87.9, Vector3.new(4.1, -28.2, 9.0), "F", Vector3.new(0.40, -0.92, -0.06)},
            		}
            	},
            	{
            		num = 3,
            		id = "BarnClimbMotion",
            		displayName = "الحركة التالتة",
            		refAnchorPos = Vector3.new(13.40, 6.70, 114.00),
            		refStandPos = Vector3.new(12.73, 9.20, 114.29),
            		standRadiusXZ = 1.75,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = false,
            		allowXCancel = false,
            		matchPart = MatchAnchorBlock3,
            		frames = {
            			{0.000, Vector3.new(12.73, 12.20, 114.29), 99.5, Vector3.new(-0.0, 0.0, -0.0), "R", Vector3.new(-0.52, -0.85, 0.09)},
            			{0.017, Vector3.new(12.73, 12.20, 114.29), 97.6, Vector3.new(-0.0, 0.0, -0.0), "R", Vector3.new(-0.52, -0.85, 0.07)},
            			{0.038, Vector3.new(12.73, 12.82, 114.29), 95.6, Vector3.new(-0.0, 35.7, -0.0), "J", Vector3.new(-0.50, -0.86, 0.05)},
            			{0.057, Vector3.new(12.73, 13.38, 114.32), 98.3, Vector3.new(0.2, 32.4, 2.4), "F", Vector3.new(-0.47, -0.88, 0.03)},
            			{0.100, Vector3.new(12.75, 14.73, 114.63), 95.4, Vector3.new(0.2, 22.6, 9.5), "F", Vector3.new(-0.38, -0.93, -0.01)},
            			{0.135, Vector3.new(12.74, 15.36, 115.03), 90.7, Vector3.new(-0.7, 16.1, 14.2), "F", Vector3.new(-0.31, -0.95, -0.04)},
            			{0.185, Vector3.new(12.60, 15.90, 115.65), 80.7, Vector3.new(-1.9, 6.3, 10.0), "F", Vector3.new(-0.26, -0.96, -0.07)},
            			{0.231, Vector3.new(12.69, 15.95, 116.00), 77.9, Vector3.new(-1.7, -3.5, 7.1), "F", Vector3.new(-0.18, -0.98, -0.06)},
            			{0.267, Vector3.new(12.58, 15.71, 116.25), 101.3, Vector3.new(-0.7, -9.2, 8.7), "F", Vector3.new(-0.17, -0.98, 0.03)},
            			{0.283, Vector3.new(12.84, 16.12, 116.43), 121.1, Vector3.new(-3.2, 29.9, 12.2), "L", Vector3.new(-0.14, -0.98, 0.10)},
            			{0.317, Vector3.new(13.02, 16.92, 116.81), 177.4, Vector3.new(-0.0, 21.1, 9.8), "R", Vector3.new(-0.01, -0.98, 0.17)},
            			{0.334, Vector3.new(13.02, 17.54, 116.98), -170.8, Vector3.new(-0.0, 35.7, 9.8), "J", Vector3.new(0.03, -0.98, 0.17)},
            			{0.350, Vector3.new(13.04, 18.10, 117.12), -164.1, Vector3.new(1.9, 32.4, 8.4), "F", Vector3.new(0.03, -0.98, 0.17)},
            			{0.400, Vector3.new(13.29, 19.45, 117.43), -172.4, Vector3.new(7.7, 22.6, 4.2), "F", Vector3.new(-0.00, -0.98, 0.18)},
            			{0.448, Vector3.new(13.81, 20.32, 117.58), 158.3, Vector3.new(9.9, 12.8, 2.5), "F", Vector3.new(-0.15, -0.95, 0.26)},
            			{0.499, Vector3.new(14.11, 20.70, 117.70), 128.6, Vector3.new(2.8, 3.0, 2.5), "F", Vector3.new(-0.49, -0.82, 0.30)},
            			{0.517, Vector3.new(14.14, 20.71, 117.75), 121.2, Vector3.new(1.8, -0.3, 2.9), "F", Vector3.new(-0.63, -0.73, 0.28)},
            			{0.552, Vector3.new(14.12, 20.55, 117.86), 112.9, Vector3.new(-1.6, -7.6, 3.0), "F", Vector3.new(-0.81, -0.55, 0.21)},
            			{0.600, Vector3.new(14.00, 21.97, 117.89), 101.5, Vector3.new(-3.3, 27.0, 0.7), "F", Vector3.new(-0.88, -0.44, 0.18)},
            			{0.651, Vector3.new(13.94, 22.83, 117.96), 96.8, Vector3.new(-0.2, 2.7, 0.2), "C", Vector3.new(-0.92, -0.38, 0.11)},
            			{0.667, Vector3.new(13.91, 22.84, 117.96), 94.6, Vector3.new(-2.6, -0.5, 0.3), "R", Vector3.new(-0.93, -0.36, 0.07)},
            			{0.684, Vector3.new(13.86, 22.80, 117.97), 93.2, Vector3.new(-3.4, -3.8, 0.3), "F", Vector3.new(-0.93, -0.35, 0.05)},
            			{0.700, Vector3.new(13.83, 22.82, 117.97), 92.2, Vector3.new(-1.0, 2.3, 0.1), "C", Vector3.new(-0.94, -0.35, 0.04)},
            			{0.749, Vector3.new(13.83, 22.94, 117.97), 92.0, Vector3.new(-0.0, 2.4, 0.0), "C", Vector3.new(-0.94, -0.34, 0.03)},
            			{0.800, Vector3.new(13.83, 23.06, 117.97), 93.6, Vector3.new(-0.0, 2.4, 0.0), "C", Vector3.new(-0.94, -0.34, 0.06)},
            			{0.849, Vector3.new(13.83, 23.18, 117.97), 106.9, Vector3.new(-0.0, 2.4, 0.0), "C", Vector3.new(-0.90, -0.34, 0.27)},
            			{0.882, Vector3.new(13.90, 23.88, 117.99), 141.8, Vector3.new(-2.2, 37.2, 1.3), "R", Vector3.new(-0.60, -0.28, 0.75)},
            			{0.933, Vector3.new(13.83, 24.80, 118.12), 160.1, Vector3.new(-1.0, 6.8, 3.1), "R", Vector3.new(-0.34, -0.18, 0.93)},
            			{0.985, Vector3.new(13.76, 25.00, 118.26), 135.7, Vector3.new(-1.7, 0.9, 2.3), "R", Vector3.new(-0.69, -0.11, 0.72)},
            			{1.032, Vector3.new(13.66, 25.09, 118.35), 124.1, Vector3.new(-2.1, 2.2, 1.5), "R", Vector3.new(-0.83, -0.07, 0.56)},
            			{1.083, Vector3.new(13.66, 25.17, 118.35), 125.4, Vector3.new(-0.0, 0.6, 0.0), "R", Vector3.new(-0.81, -0.06, 0.58)},
            			{1.118, Vector3.new(13.66, 25.18, 118.35), 125.8, Vector3.new(-0.0, 0.2, 0.0), "R", Vector3.new(-0.81, -0.06, 0.58)},
            		}
            	},
            	{
            		num = 4,
            		id = "Motion4",
            		displayName = "الحركة الرابعة",
            		refAnchorPos = Vector3.new(-8.10, 8.45, 105.50),
            		refStandPos = Vector3.new(-8.03, 8.70, 105.15),
            		standRadiusXZ = 1.75,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = false,
            		matchPart = MatchAnchorPart4,
            		frames = {
            			{0.000, Vector3.new(-8.03, 11.70, 105.15), -174.0, Vector3.new(0.0, 0.0, -0.0), "R", Vector3.new(0.06, -0.82, 0.58)},
            			{0.049, Vector3.new(-8.09, 11.70, 104.51), -174.5, Vector3.new(-1.7, 0.0, -16.9), "R", Vector3.new(0.06, -0.82, 0.57)},
            			{0.100, Vector3.new(-8.18, 11.70, 103.66), -174.6, Vector3.new(-1.6, 0.0, -16.9), "R", Vector3.new(0.05, -0.82, 0.57)},
            			{0.120, Vector3.new(-8.20, 12.32, 103.38), -174.6, Vector3.new(-1.6, 35.7, -16.9), "J", Vector3.new(0.05, -0.82, 0.57)},
            			{0.133, Vector3.new(-8.23, 12.88, 103.10), -169.4, Vector3.new(-1.6, 32.4, -16.9), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.168, Vector3.new(-8.28, 13.84, 102.53), -167.0, Vector3.new(-1.6, 25.9, -16.9), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.186, Vector3.new(-8.31, 14.23, 102.25), -167.0, Vector3.new(-1.6, 22.6, -16.9), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.233, Vector3.new(-8.37, 15.10, 101.60), -174.6, Vector3.new(-0.9, 12.8, -9.8), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.266, Vector3.new(-8.39, 15.40, 101.36), -174.6, Vector3.new(-0.5, 6.3, -5.1), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.316, Vector3.new(-8.37, 16.94, 101.55), -174.6, Vector3.new(0.7, 26.2, 7.1), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.365, Vector3.new(-8.33, 17.91, 102.04), -174.6, Vector3.new(1.3, 17.2, 13.6), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.401, Vector3.new(-8.27, 18.40, 102.65), -174.6, Vector3.new(1.6, 9.8, 16.9), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.452, Vector3.new(-8.21, 18.63, 103.30), -174.7, Vector3.new(0.9, 0.0, 9.8), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.471, Vector3.new(-8.19, 18.58, 103.45), -176.1, Vector3.new(2.7, -3.4, 3.9), "F", Vector3.new(0.05, -0.82, 0.57)},
            			{0.502, Vector3.new(-8.21, 19.25, 103.31), 151.9, Vector3.new(-0.2, 43.8, -12.5), "L", Vector3.new(-0.26, -0.80, 0.53)},
            			{0.535, Vector3.new(-8.01, 20.34, 102.84), 145.3, Vector3.new(6.1, 27.7, -13.0), "R", Vector3.new(-0.29, -0.85, 0.43)},
            			{0.570, Vector3.new(-7.85, 21.14, 102.49), 169.5, Vector3.new(4.1, 21.2, -8.7), "R", Vector3.new(-0.10, -0.85, 0.52)},
            			{0.573, Vector3.new(-7.85, 21.14, 102.49), 169.5, Vector3.new(4.1, 21.2, -8.7), "R", Vector3.new(-0.10, -0.85, 0.52)},
            			{0.592, Vector3.new(-7.79, 21.61, 102.38), 177.6, Vector3.new(4.1, 36.5, -8.7), "J", Vector3.new(-0.02, -0.85, 0.52)},
            			{0.601, Vector3.new(-7.73, 22.32, 102.24), 178.9, Vector3.new(2.8, 32.4, -6.0), "F", Vector3.new(-0.01, -0.85, 0.52)},
            			{0.656, Vector3.new(-7.67, 23.28, 102.12), 179.2, Vector3.new(0.8, 25.9, -1.7), "F", Vector3.new(-0.01, -0.85, 0.52)},
            			{0.672, Vector3.new(-7.66, 24.02, 102.15), 179.0, Vector3.new(0.0, 19.4, 3.0), "F", Vector3.new(-0.01, -0.86, 0.52)},
            			{0.719, Vector3.new(-7.66, 24.72, 102.32), -179.8, Vector3.new(-0.0, 9.5, 3.4), "F", Vector3.new(0.00, -0.86, 0.52)},
            			{0.767, Vector3.new(-7.66, 24.93, 102.49), -177.7, Vector3.new(0.1, -0.3, 3.4), "F", Vector3.new(0.02, -0.86, 0.52)},
            			{0.809, Vector3.new(-7.65, 24.73, 102.63), -177.6, Vector3.new(0.1, -8.4, 3.4), "F", Vector3.new(0.02, -0.86, 0.52)},
            			{0.832, Vector3.new(-7.65, 24.78, 102.70), -177.6, Vector3.new(0.1, 11.3, 2.4), "L", Vector3.new(0.02, -0.86, 0.52)},
            			{0.866, Vector3.new(-7.65, 25.09, 102.78), -177.6, Vector3.new(0.1, 6.7, 2.4), "R", Vector3.new(0.02, -0.86, 0.52)},
            			{0.931, Vector3.new(-7.64, 25.35, 102.94), -177.5, Vector3.new(0.1, 2.3, 2.4), "R", Vector3.new(0.02, -0.86, 0.52)},
            			{0.966, Vector3.new(-7.64, 25.44, 103.02), -177.5, Vector3.new(0.1, 2.5, 2.4), "R", Vector3.new(0.02, -0.86, 0.52)},
            			{1.001, Vector3.new(-7.63, 25.52, 103.10), -177.5, Vector3.new(0.1, 2.5, 2.4), "R", Vector3.new(0.02, -0.86, 0.52)},
            			{1.049, Vector3.new(-7.63, 25.61, 103.11), -177.5, Vector3.new(0.0, 0.8, 0.0), "R", Vector3.new(0.02, -0.86, 0.52)},
            			{1.099, Vector3.new(-7.63, 25.62, 103.11), -177.4, Vector3.new(0.0, 0.1, 0.0), "R", Vector3.new(0.02, -0.86, 0.52)},
            		}
            	},
            	{
            		num = 5,
            		id = "Motion5",
            		displayName = "الحركة الخامسة",
            		refAnchorPos = Vector3.new(-48.10, 8.45, 105.50),
            		refStandPos = Vector3.new(-47.91, 8.70, 105.19),
            		standRadiusXZ = 1.75,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = false,
            		matchPart = MatchAnchorPart4,
            		frames = {
            			{0.000, Vector3.new(-47.91, 11.70, 105.19), 179.4, Vector3.new(-0.0, 0.0, 0.0), "R", Vector3.new(-0.00, -0.90, 0.43)},
            			{0.035, Vector3.new(-47.91, 11.70, 105.19), 179.4, Vector3.new(-0.0, 0.0, 0.0), "R", Vector3.new(-0.00, -0.90, 0.43)},
            			{0.084, Vector3.new(-47.90, 11.70, 104.55), 179.4, Vector3.new(0.2, 0.0, -17.0), "R", Vector3.new(-0.00, -0.90, 0.43)},
            			{0.120, Vector3.new(-47.90, 11.70, 103.98), 179.4, Vector3.new(0.2, 0.0, -17.0), "R", Vector3.new(-0.00, -0.90, 0.43)},
            			{0.121, Vector3.new(-47.90, 11.70, 103.98), 179.4, Vector3.new(0.2, 0.0, -17.0), "R", Vector3.new(-0.00, -0.90, 0.43)},
            			{0.138, Vector3.new(-47.89, 12.32, 103.70), 179.3, Vector3.new(0.2, 35.7, -17.0), "J", Vector3.new(-0.01, -0.90, 0.44)},
            			{0.152, Vector3.new(-47.89, 12.88, 103.41), 173.7, Vector3.new(0.2, 32.4, -17.0), "F", Vector3.new(-0.01, -0.89, 0.45)},
            			{0.200, Vector3.new(-47.87, 14.23, 102.56), 170.9, Vector3.new(0.4, 22.6, -17.0), "F", Vector3.new(-0.01, -0.88, 0.48)},
            			{0.201, Vector3.new(-47.87, 14.23, 102.56), 170.9, Vector3.new(0.4, 22.6, -17.0), "F", Vector3.new(-0.01, -0.88, 0.48)},
            			{0.233, Vector3.new(-47.86, 14.86, 102.00), -174.1, Vector3.new(0.4, 16.1, -17.0), "F", Vector3.new(-0.01, -0.87, 0.50)},
            			{0.285, Vector3.new(-47.84, 15.40, 101.34), 178.8, Vector3.new(0.2, 6.3, -9.8), "F", Vector3.new(-0.01, -0.87, 0.50)},
            			{0.300, Vector3.new(-47.84, 15.47, 101.20), 178.8, Vector3.new(0.2, 3.0, -7.5), "F", Vector3.new(-0.01, -0.87, 0.50)},
            			{0.319, Vector3.new(-47.84, 16.04, 101.20), 178.8, Vector3.new(0.0, 32.7, 0.0), "F", Vector3.new(-0.01, -0.87, 0.50)},
            			{0.370, Vector3.new(-47.84, 17.41, 101.39), 178.9, Vector3.new(-0.1, 22.9, 7.1), "F", Vector3.new(-0.01, -0.87, 0.50)},
            			{0.401, Vector3.new(-47.85, 18.05, 101.72), 179.4, Vector3.new(-0.2, 16.4, 11.9), "F", Vector3.new(-0.00, -0.87, 0.50)},
            			{0.450, Vector3.new(-47.86, 18.61, 102.49), 179.5, Vector3.new(-0.1, 6.6, 17.0), "F", Vector3.new(-0.00, -0.87, 0.50)},
            			{0.477, Vector3.new(-47.86, 18.68, 102.77), 179.5, Vector3.new(-0.1, 3.3, 17.0), "F", Vector3.new(-0.00, -0.87, 0.50)},
            			{0.517, Vector3.new(-47.88, 18.62, 103.35), 170.1, Vector3.new(-1.8, -4.4, 5.9), "F", Vector3.new(-0.12, -0.84, 0.54)},
            			{0.520, Vector3.new(-47.88, 18.62, 103.35), 170.1, Vector3.new(-1.8, -4.4, 5.9), "F", Vector3.new(-0.12, -0.84, 0.54)},
            			{0.540, Vector3.new(-47.88, 19.43, 103.31), 141.3, Vector3.new(1.4, 41.4, -7.3), "L", Vector3.new(-0.34, -0.84, 0.43)},
            			{0.571, Vector3.new(-47.62, 20.40, 102.93), 141.4, Vector3.new(8.2, 23.8, -10.9), "R", Vector3.new(-0.30, -0.88, 0.38)},
            			{0.601, Vector3.new(-47.40, 21.07, 102.64), 171.5, Vector3.new(5.3, 17.3, -7.1), "R", Vector3.new(-0.08, -0.85, 0.52)},
            			{0.619, Vector3.new(-47.33, 21.32, 102.54), 177.6, Vector3.new(3.9, 13.7, -5.4), "R", Vector3.new(-0.02, -0.85, 0.53)},
            			{0.637, Vector3.new(-47.26, 21.93, 102.45), 179.2, Vector3.new(3.9, 35.7, -5.4), "J", Vector3.new(-0.01, -0.85, 0.53)},
            			{0.650, Vector3.new(-47.21, 22.49, 102.38), 178.9, Vector3.new(2.5, 32.4, -3.5), "F", Vector3.new(-0.01, -0.85, 0.53)},
            			{0.684, Vector3.new(-47.18, 23.45, 102.33), 178.8, Vector3.new(0.1, 25.9, -0.1), "F", Vector3.new(-0.01, -0.85, 0.53)},
            			{0.720, Vector3.new(-47.18, 24.19, 102.41), 178.8, Vector3.new(-0.1, 19.4, 3.4), "F", Vector3.new(-0.01, -0.85, 0.53)},
            			{0.721, Vector3.new(-47.18, 24.19, 102.41), 178.8, Vector3.new(-0.1, 19.4, 3.4), "F", Vector3.new(-0.01, -0.85, 0.53)},
            			{0.735, Vector3.new(-47.18, 24.28, 102.44), 179.0, Vector3.new(-0.0, 2.7, 1.0), "C", Vector3.new(-0.01, -0.84, 0.54)},
            			{0.783, Vector3.new(-47.18, 24.40, 102.44), 179.5, Vector3.new(-0.0, 2.4, 0.0), "C", Vector3.new(-0.00, -0.84, 0.54)},
            			{0.801, Vector3.new(-47.18, 24.40, 102.47), 179.5, Vector3.new(-0.0, -0.9, 2.4), "R", Vector3.new(-0.00, -0.84, 0.54)},
            			{0.818, Vector3.new(-47.18, 24.35, 102.52), 179.5, Vector3.new(-0.0, -4.2, 3.4), "F", Vector3.new(-0.00, -0.84, 0.54)},
            			{0.850, Vector3.new(-47.18, 24.26, 102.61), 179.5, Vector3.new(-0.0, 2.2, 1.0), "C", Vector3.new(-0.00, -0.84, 0.54)},
            			{0.867, Vector3.new(-47.18, 24.27, 102.65), 179.5, Vector3.new(-0.0, -1.1, 3.2), "R", Vector3.new(-0.00, -0.84, 0.54)},
            			{0.883, Vector3.new(-47.18, 24.21, 102.71), 179.5, Vector3.new(-0.0, -4.4, 3.4), "F", Vector3.new(-0.00, -0.84, 0.54)},
            			{0.900, Vector3.new(-47.19, 24.51, 102.75), 179.5, Vector3.new(-0.0, 21.6, 2.4), "L", Vector3.new(-0.00, -0.84, 0.54)},
            			{0.934, Vector3.new(-47.19, 25.04, 102.83), 179.6, Vector3.new(-0.0, 10.6, 2.4), "R", Vector3.new(-0.00, -0.84, 0.54)},
            			{0.984, Vector3.new(-47.19, 25.34, 102.95), 179.6, Vector3.new(-0.0, 3.7, 2.4), "R", Vector3.new(-0.00, -0.84, 0.54)},
            			{1.034, Vector3.new(-47.19, 25.48, 103.07), 179.6, Vector3.new(-0.0, 2.5, 2.4), "R", Vector3.new(-0.00, -0.84, 0.54)},
            			{1.067, Vector3.new(-47.19, 25.57, 103.15), 179.6, Vector3.new(-0.0, 2.4, 2.4), "R", Vector3.new(-0.00, -0.84, 0.54)},
            			{1.117, Vector3.new(-47.19, 25.65, 103.16), 179.7, Vector3.new(-0.0, 0.8, 0.0), "R", Vector3.new(-0.00, -0.84, 0.54)},
            			{1.167, Vector3.new(-47.19, 25.67, 103.16), 179.8, Vector3.new(-0.0, 0.1, 0.0), "R", Vector3.new(-0.00, -0.84, 0.54)},
            		}
            	},
            	{
            		num = 6,
            		id = "Motion6",
            		displayName = "الحركة السادسة",
            		refAnchorPos = Vector3.new(-48.10, 8.45, 173.50),
            		refStandPos = Vector3.new(-48.07, 8.70, 173.31),
            		standRadiusXZ = 1.75,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = false,
            		matchPart = MatchAnchorPart4,
            		frames = {
            			{0.000, Vector3.new(-48.07, 11.70, 173.31), 2.1, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.020, Vector3.new(-48.07, 11.70, 173.31), 2.1, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.068, Vector3.new(-48.05, 11.70, 173.95), 2.1, Vector3.new(0.6, 0.0, 17.0), "R", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.118, Vector3.new(-48.02, 11.70, 174.80), 2.1, Vector3.new(0.6, 0.0, 17.0), "R", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.133, Vector3.new(-48.01, 11.70, 175.08), 2.1, Vector3.new(0.6, 0.0, 17.0), "R", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.152, Vector3.new(-48.00, 12.17, 175.29), 2.1, Vector3.new(0.6, 36.5, 17.0), "J", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.167, Vector3.new(-47.99, 12.88, 175.65), 9.2, Vector3.new(0.6, 32.4, 17.0), "F", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.216, Vector3.new(-47.95, 14.23, 176.50), 11.7, Vector3.new(0.6, 22.6, 17.0), "F", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.234, Vector3.new(-47.94, 14.58, 176.78), 9.8, Vector3.new(0.6, 19.4, 17.0), "F", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.282, Vector3.new(-47.92, 15.24, 177.40), 2.2, Vector3.new(0.4, 10.4, 10.4), "F", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.300, Vector3.new(-47.92, 15.38, 177.54), 2.1, Vector3.new(0.3, 7.1, 8.1), "F", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.349, Vector3.new(-47.92, 16.91, 177.35), 2.1, Vector3.new(-0.3, 26.2, -7.1), "F", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.384, Vector3.new(-47.94, 17.74, 176.97), 2.1, Vector3.new(-0.5, 18.8, -12.5), "F", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.434, Vector3.new(-47.96, 18.38, 176.26), 2.1, Vector3.new(-0.6, 9.8, -17.0), "F", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.473, Vector3.new(-47.98, 18.59, 175.73), 1.8, Vector3.new(-0.4, 2.5, -11.6), "F", Vector3.new(-0.02, -0.76, -0.64)},
            			{0.489, Vector3.new(-47.99, 18.60, 175.60), -5.1, Vector3.new(-0.4, 0.0, -9.8), "F", Vector3.new(0.06, -0.75, -0.66)},
            			{0.518, Vector3.new(-47.96, 19.10, 175.64), -47.6, Vector3.new(-2.6, 42.7, 9.1), "L", Vector3.new(0.44, -0.79, -0.43)},
            			{0.560, Vector3.new(-48.33, 20.35, 176.06), -32.7, Vector3.new(-10.2, 27.1, 10.2), "R", Vector3.new(0.32, -0.80, -0.50)},
            			{0.592, Vector3.new(-48.60, 21.07, 176.36), -6.8, Vector3.new(-6.0, 14.1, 9.7), "R", Vector3.new(0.09, -0.80, -0.60)},
            			{0.615, Vector3.new(-48.73, 21.83, 176.56), 3.4, Vector3.new(-6.0, 34.9, 9.7), "J", Vector3.new(-0.00, -0.80, -0.60)},
            			{0.621, Vector3.new(-48.82, 22.38, 176.70), 2.4, Vector3.new(-4.8, 31.6, 7.7), "F", Vector3.new(-0.02, -0.80, -0.60)},
            			{0.651, Vector3.new(-48.92, 23.21, 176.87), 1.6, Vector3.new(-2.6, 25.9, 4.1), "F", Vector3.new(-0.02, -0.80, -0.60)},
            			{0.686, Vector3.new(-48.98, 23.95, 176.92), 1.6, Vector3.new(-1.1, 19.4, -0.4), "F", Vector3.new(-0.02, -0.80, -0.60)},
            			{0.733, Vector3.new(-48.99, 24.61, 176.79), 1.6, Vector3.new(-0.1, 10.4, -3.4), "F", Vector3.new(-0.02, -0.80, -0.60)},
            			{0.783, Vector3.new(-48.99, 24.86, 176.61), 1.6, Vector3.new(-0.1, -0.3, -3.4), "F", Vector3.new(-0.02, -0.80, -0.60)},
            			{0.820, Vector3.new(-49.00, 24.76, 176.51), 1.6, Vector3.new(-0.1, -6.0, -3.4), "F", Vector3.new(-0.02, -0.80, -0.60)},
            			{0.866, Vector3.new(-49.00, 24.13, 176.33), 1.6, Vector3.new(-0.1, -16.6, -3.4), "F", Vector3.new(-0.02, -0.80, -0.60)},
            			{0.884, Vector3.new(-49.00, 24.12, 176.32), 1.6, Vector3.new(-0.0, 2.0, -0.1), "C", Vector3.new(-0.02, -0.80, -0.60)},
            			{0.933, Vector3.new(-49.00, 24.51, 176.28), 1.6, Vector3.new(-0.1, 21.4, -2.4), "R", Vector3.new(-0.02, -0.80, -0.60)},
            			{0.982, Vector3.new(-49.01, 25.15, 176.16), 2.0, Vector3.new(-0.1, 6.6, -2.4), "R", Vector3.new(-0.02, -0.80, -0.60)},
            			{1.033, Vector3.new(-49.01, 25.32, 176.16), 2.8, Vector3.new(-0.0, 1.5, -0.0), "R", Vector3.new(-0.03, -0.80, -0.59)},
            			{1.083, Vector3.new(-49.01, 25.35, 176.16), 2.9, Vector3.new(-0.0, 0.2, -0.0), "R", Vector3.new(-0.03, -0.80, -0.59)},
            			{1.134, Vector3.new(-49.01, 25.36, 176.16), 2.9, Vector3.new(-0.0, 0.0, -0.0), "R", Vector3.new(-0.03, -0.80, -0.59)},
            		}
            	},
            	{
            		num = 7,
            		id = "Motion7",
            		displayName = "الحركة السابعة",
            		refAnchorPos = Vector3.new(-8.10, 8.45, 173.50),
            		refStandPos = Vector3.new(-9.06, 8.70, 173.55),
            		standRadiusXZ = 1.75,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = false,
            		matchPart = MatchAnchorPart4,
            		frames = {
            			{0.000, Vector3.new(-9.06, 11.70, 173.55), -1.0, Vector3.new(-0.0, 0.0, 0.0), "R", Vector3.new(0.01, -0.80, -0.60)},
            			{0.051, Vector3.new(-9.07, 11.70, 174.19), -1.4, Vector3.new(-0.3, 0.0, 17.0), "R", Vector3.new(0.02, -0.74, -0.67)},
            			{0.084, Vector3.new(-9.09, 11.70, 174.76), -2.0, Vector3.new(-0.5, 0.0, 17.0), "R", Vector3.new(0.02, -0.71, -0.70)},
            			{0.107, Vector3.new(-9.10, 12.32, 175.04), -2.1, Vector3.new(-0.5, 35.7, 17.0), "J", Vector3.new(0.03, -0.70, -0.71)},
            			{0.117, Vector3.new(-9.11, 12.88, 175.33), 3.4, Vector3.new(-0.6, 32.4, 17.0), "F", Vector3.new(0.02, -0.69, -0.72)},
            			{0.166, Vector3.new(-9.13, 14.23, 176.18), 6.3, Vector3.new(-0.4, 22.6, 17.0), "F", Vector3.new(0.02, -0.68, -0.73)},
            			{0.186, Vector3.new(-9.14, 14.58, 176.46), -4.2, Vector3.new(-0.4, 19.4, 17.0), "F", Vector3.new(0.02, -0.68, -0.73)},
            			{0.233, Vector3.new(-9.15, 15.28, 177.12), -1.4, Vector3.new(-0.2, 9.5, 9.8), "F", Vector3.new(0.02, -0.68, -0.73)},
            			{0.267, Vector3.new(-9.16, 15.47, 177.36), -1.3, Vector3.new(-0.1, 3.0, 5.1), "F", Vector3.new(0.02, -0.68, -0.73)},
            			{0.287, Vector3.new(-9.16, 15.49, 177.42), -1.3, Vector3.new(-0.1, -0.3, 2.7), "F", Vector3.new(0.02, -0.68, -0.73)},
            			{0.332, Vector3.new(-9.16, 17.02, 177.22), -1.3, Vector3.new(0.2, 26.2, -7.1), "F", Vector3.new(0.02, -0.68, -0.73)},
            			{0.383, Vector3.new(-9.14, 18.07, 176.67), -1.3, Vector3.new(0.3, 16.4, -14.3), "F", Vector3.new(0.02, -0.68, -0.73)},
            			{0.417, Vector3.new(-9.13, 18.49, 176.13), -1.3, Vector3.new(0.4, 9.8, -17.0), "F", Vector3.new(0.02, -0.68, -0.73)},
            			{0.470, Vector3.new(-9.12, 18.72, 175.47), -8.5, Vector3.new(0.2, 0.0, -9.8), "F", Vector3.new(0.11, -0.67, -0.74)},
            			{0.487, Vector3.new(-9.11, 18.70, 175.36), -24.5, Vector3.new(1.7, 0.8, -0.8), "F", Vector3.new(0.32, -0.67, -0.67)},
            			{0.519, Vector3.new(-9.16, 19.30, 175.73), -39.0, Vector3.new(-8.7, 42.4, 11.8), "L", Vector3.new(0.42, -0.73, -0.54)},
            			{0.551, Vector3.new(-9.48, 20.35, 176.15), -13.0, Vector3.new(-8.9, 26.6, 11.6), "R", Vector3.new(0.16, -0.72, -0.67)},
            			{0.585, Vector3.new(-9.72, 21.12, 176.47), -1.2, Vector3.new(-6.0, 20.1, 7.8), "R", Vector3.new(0.01, -0.73, -0.68)},
            			{0.604, Vector3.new(-9.82, 21.74, 176.59), -0.7, Vector3.new(-6.0, 35.7, 7.8), "J", Vector3.new(0.01, -0.73, -0.68)},
            			{0.617, Vector3.new(-9.91, 22.30, 176.70), -0.7, Vector3.new(-4.5, 32.4, 5.9), "F", Vector3.new(0.01, -0.73, -0.68)},
            			{0.649, Vector3.new(-10.00, 23.25, 176.83), -0.8, Vector3.new(-1.6, 25.9, 2.1), "F", Vector3.new(0.01, -0.73, -0.69)},
            			{0.684, Vector3.new(-10.03, 24.00, 176.81), -0.6, Vector3.new(-0.2, 19.4, -2.5), "F", Vector3.new(0.01, -0.73, -0.69)},
            			{0.731, Vector3.new(-10.03, 24.70, 176.65), 0.0, Vector3.new(0.0, 9.5, -3.4), "F", Vector3.new(-0.00, -0.72, -0.69)},
            			{0.782, Vector3.new(-10.03, 24.91, 176.48), 0.1, Vector3.new(-0.0, -0.3, -3.4), "F", Vector3.new(-0.00, -0.72, -0.69)},
            			{0.832, Vector3.new(-10.03, 24.63, 176.31), 0.1, Vector3.new(-0.0, -10.1, -3.4), "F", Vector3.new(-0.00, -0.72, -0.69)},
            			{0.850, Vector3.new(-10.03, 24.77, 176.26), 0.1, Vector3.new(-0.0, 12.4, -2.4), "L", Vector3.new(-0.00, -0.72, -0.69)},
            			{0.883, Vector3.new(-10.03, 25.11, 176.18), 0.5, Vector3.new(-0.0, 7.2, -2.4), "R", Vector3.new(-0.01, -0.72, -0.69)},
            			{0.933, Vector3.new(-10.03, 25.33, 176.06), 0.9, Vector3.new(-0.0, 3.1, -2.4), "R", Vector3.new(-0.01, -0.72, -0.69)},
            			{0.982, Vector3.new(-10.04, 25.47, 175.94), 0.7, Vector3.new(-0.0, 2.4, -2.4), "R", Vector3.new(-0.01, -0.72, -0.69)},
            			{1.032, Vector3.new(-10.04, 25.56, 175.94), 0.6, Vector3.new(-0.0, 0.8, -0.0), "R", Vector3.new(-0.01, -0.72, -0.69)},
            			{1.083, Vector3.new(-10.04, 25.57, 175.94), 0.5, Vector3.new(-0.0, 0.1, -0.0), "R", Vector3.new(-0.01, -0.72, -0.69)},
            		}
            	},
            	{
            		num = 8,
            		id = "Motion8",
            		displayName = "الحركة الثامنة",
            		refAnchorPos = Vector3.new(-19.88, 30.69, 112.00),
            		refStandPos = Vector3.new(-22.04, 33.55, 105.76),
            		standRadiusXZ = 1.85,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = true,
            		matchPart = MatchAnchorWedge8,
            		frames = {
            			{0.000, Vector3.new(-22.04, 36.55, 105.76), 1.6, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.01, -0.87, -0.50)},
            			{0.019, Vector3.new(-22.04, 36.55, 105.76), 1.6, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.01, -0.87, -0.50)},
            			{0.066, Vector3.new(-22.05, 36.56, 105.21), 1.5, Vector3.new(-0.4, 0.2, -16.0), "R", Vector3.new(-0.01, -0.87, -0.49)},
            			{0.103, Vector3.new(-22.07, 36.57, 104.61), 1.4, Vector3.new(-0.4, 0.3, -16.0), "R", Vector3.new(-0.01, -0.87, -0.49)},
            			{0.149, Vector3.new(-22.09, 36.58, 103.88), 1.2, Vector3.new(-0.4, 0.3, -16.0), "R", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.199, Vector3.new(-22.10, 36.60, 103.08), 1.1, Vector3.new(-0.3, 0.3, -16.0), "R", Vector3.new(-0.01, -0.88, -0.47)},
            			{0.235, Vector3.new(-22.12, 36.61, 102.48), 1.1, Vector3.new(-0.3, 0.3, -16.0), "R", Vector3.new(-0.01, -0.88, -0.47)},
            			{0.268, Vector3.new(-22.12, 36.62, 102.01), 1.2, Vector3.new(-0.3, 0.3, -16.0), "R", Vector3.new(-0.01, -0.88, -0.47)},
            			{0.286, Vector3.new(-22.13, 37.38, 101.68), 1.2, Vector3.new(-0.3, 34.9, -16.0), "J", Vector3.new(-0.01, -0.88, -0.47)},
            			{0.300, Vector3.new(-22.14, 37.80, 101.48), 1.3, Vector3.new(-0.3, 32.4, -16.0), "F", Vector3.new(-0.01, -0.88, -0.47)},
            			{0.350, Vector3.new(-22.16, 39.15, 100.68), 1.5, Vector3.new(-0.4, 22.6, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.400, Vector3.new(-22.18, 40.02, 99.88), 1.5, Vector3.new(-0.4, 12.8, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.451, Vector3.new(-22.20, 40.40, 99.02), 1.5, Vector3.new(-0.4, 2.2, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.501, Vector3.new(-22.22, 40.28, 98.28), 1.5, Vector3.new(-0.4, -6.8, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.550, Vector3.new(-22.24, 39.67, 97.48), 1.6, Vector3.new(-0.4, -16.6, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.601, Vector3.new(-22.26, 38.46, 96.62), 1.6, Vector3.new(-0.4, -27.2, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.650, Vector3.new(-22.29, 36.83, 95.82), 1.6, Vector3.new(-0.4, -37.0, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.700, Vector3.new(-22.31, 34.91, 95.08), 1.6, Vector3.new(-0.4, -46.0, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.749, Vector3.new(-22.33, 32.34, 94.28), 1.6, Vector3.new(-0.4, -55.9, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.784, Vector3.new(-22.34, 30.10, 93.68), 1.6, Vector3.new(-0.4, -63.2, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.834, Vector3.new(-22.37, 26.67, 92.88), 1.6, Vector3.new(-0.4, -73.0, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.870, Vector3.new(-22.38, 24.44, 92.42), 1.4, Vector3.new(-0.4, -78.7, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.871, Vector3.new(-22.38, 24.44, 92.42), 1.4, Vector3.new(-0.4, -78.7, -16.0), "F", Vector3.new(-0.01, -0.88, -0.48)},
            			{0.917, Vector3.new(-22.16, 21.90, 92.33), -22.3, Vector3.new(11.9, 28.5, -4.6), "L", Vector3.new(0.23, -0.88, -0.42)},
            			{0.951, Vector3.new(-21.70, 22.77, 92.62), -63.0, Vector3.new(12.3, 22.4, 0.0), "R", Vector3.new(0.29, -0.95, -0.14)},
            			{0.968, Vector3.new(-21.44, 23.53, 92.63), -58.1, Vector3.new(12.3, 34.9, 0.0), "J", Vector3.new(0.27, -0.95, -0.17)},
            			{0.983, Vector3.new(-21.28, 23.95, 92.64), -51.2, Vector3.new(13.5, 32.4, 1.4), "F", Vector3.new(0.25, -0.94, -0.23)},
            			{1.033, Vector3.new(-20.44, 25.39, 92.60), -21.7, Vector3.new(15.4, 21.8, -3.9), "F", Vector3.new(0.09, -0.92, -0.37)},
            			{1.085, Vector3.new(-19.75, 26.22, 92.23), 8.2, Vector3.new(11.8, 12.0, -10.0), "F", Vector3.new(-0.13, -0.91, -0.40)},
            			{1.134, Vector3.new(-19.31, 26.55, 91.61), 28.8, Vector3.new(6.1, 2.2, -14.2), "F", Vector3.new(-0.27, -0.90, -0.35)},
            			{1.183, Vector3.new(-19.04, 26.44, 91.05), 50.7, Vector3.new(6.0, -6.5, -10.8), "F", Vector3.new(-0.38, -0.89, -0.26)},
            			{1.233, Vector3.new(-18.92, 25.84, 90.43), 67.9, Vector3.new(-0.6, -16.3, -13.4), "F", Vector3.new(-0.46, -0.88, -0.13)},
            			{1.284, Vector3.new(-19.14, 24.76, 89.77), 88.8, Vector3.new(-7.6, -26.2, -12.5), "F", Vector3.new(-0.51, -0.86, 0.05)},
            			{1.318, Vector3.new(-19.47, 23.77, 89.39), 95.6, Vector3.new(-11.7, -32.7, -10.1), "F", Vector3.new(-0.51, -0.85, 0.11)},
            			{1.366, Vector3.new(-19.41, 22.65, 89.30), 76.3, Vector3.new(-5.3, 11.0, -0.5), "L", Vector3.new(-0.52, -0.83, -0.19)},
            			{1.401, Vector3.new(-19.03, 22.93, 89.20), 9.1, Vector3.new(-0.0, 6.1, -1.6), "R", Vector3.new(-0.07, -0.89, -0.45)},
            			{1.419, Vector3.new(-19.03, 23.69, 89.16), 11.9, Vector3.new(-0.0, 34.9, -1.6), "J", Vector3.new(-0.08, -0.91, -0.40)},
            			{1.434, Vector3.new(-18.98, 24.11, 89.13), 25.7, Vector3.new(-0.0, 32.2, -3.3), "F", Vector3.new(-0.18, -0.91, -0.37)},
            			{1.435, Vector3.new(-18.98, 24.11, 89.13), 25.7, Vector3.new(-0.0, 32.2, -3.3), "F", Vector3.new(-0.18, -0.91, -0.37)},
            			{1.484, Vector3.new(-18.98, 25.55, 89.10), 68.1, Vector3.new(-0.0, 21.6, -0.0), "F", Vector3.new(-0.38, -0.91, -0.15)},
            			{1.534, Vector3.new(-18.98, 26.36, 89.10), 89.1, Vector3.new(-0.0, 11.8, -0.0), "F", Vector3.new(-0.41, -0.91, -0.01)},
            			{1.583, Vector3.new(-18.98, 26.68, 89.10), 92.0, Vector3.new(-0.0, 2.8, -0.0), "F", Vector3.new(-0.41, -0.91, 0.01)},
            			{1.633, Vector3.new(-18.98, 26.55, 89.10), 92.0, Vector3.new(-0.0, -7.0, -0.0), "F", Vector3.new(-0.41, -0.91, 0.01)},
            			{1.684, Vector3.new(-18.98, 25.86, 89.10), 92.2, Vector3.new(-0.0, -17.6, -0.0), "F", Vector3.new(-0.41, -0.91, 0.02)},
            			{1.685, Vector3.new(-18.98, 25.86, 89.10), 92.2, Vector3.new(-0.0, -17.6, -0.0), "F", Vector3.new(-0.41, -0.91, 0.02)},
            			{1.733, Vector3.new(-19.17, 24.72, 89.11), 92.3, Vector3.new(-7.1, -27.4, 0.3), "F", Vector3.new(-0.41, -0.91, 0.02)},
            			{1.768, Vector3.new(-19.50, 23.68, 89.12), 91.6, Vector3.new(-11.9, -34.0, 0.5), "F", Vector3.new(-0.41, -0.91, 0.01)},
            			{1.800, Vector3.new(-19.51, 23.01, 89.12), 83.1, Vector3.new(-4.9, -0.2, -0.3), "L", Vector3.new(-0.42, -0.90, -0.08)},
            			{1.820, Vector3.new(-19.27, 23.05, 89.05), 64.5, Vector3.new(-3.8, 2.2, -4.3), "L", Vector3.new(-0.38, -0.90, -0.23)},
            			{1.852, Vector3.new(-19.01, 23.10, 88.64), 3.4, Vector3.new(0.0, -1.3, -10.0), "R", Vector3.new(-0.02, -0.95, -0.32)},
            			{1.868, Vector3.new(-19.01, 23.57, 88.52), 8.6, Vector3.new(0.0, 36.5, -10.0), "J", Vector3.new(-0.05, -0.95, -0.30)},
            			{1.884, Vector3.new(-18.96, 24.14, 88.35), 17.0, Vector3.new(2.3, 33.3, -10.7), "F", Vector3.new(-0.12, -0.95, -0.29)},
            			{1.934, Vector3.new(-18.83, 25.54, 87.67), 56.2, Vector3.new(0.6, 23.4, -15.3), "F", Vector3.new(-0.30, -0.94, -0.15)},
            			{1.985, Vector3.new(-18.99, 26.45, 86.93), 93.4, Vector3.new(-6.2, 13.6, -13.7), "F", Vector3.new(-0.38, -0.92, 0.07)},
            			{2.033, Vector3.new(-19.45, 26.86, 86.37), 122.4, Vector3.new(-11.5, 3.8, -8.9), "F", Vector3.new(-0.32, -0.91, 0.27)},
            			{2.084, Vector3.new(-20.11, 26.79, 86.09), 149.6, Vector3.new(-14.2, -6.0, -2.4), "F", Vector3.new(-0.20, -0.89, 0.42)},
            			{2.135, Vector3.new(-20.88, 26.15, 86.18), 166.5, Vector3.new(-14.0, -16.6, 5.3), "F", Vector3.new(-0.06, -0.87, 0.49)},
            			{2.185, Vector3.new(-21.52, 25.06, 86.62), 171.0, Vector3.new(-11.7, -26.4, 10.9), "F", Vector3.new(-0.01, -0.87, 0.50)},
            			{2.220, Vector3.new(-21.91, 24.07, 86.93), 176.0, Vector3.new(-12.4, -30.7, 3.3), "F", Vector3.new(-0.01, -0.87, 0.50)},
            			{2.253, Vector3.new(-22.30, 23.03, 86.79), 167.0, Vector3.new(-6.6, -16.8, 5.0), "L", Vector3.new(-0.16, -0.85, 0.50)},
            			{2.301, Vector3.new(-22.52, 22.93, 86.47), 90.5, Vector3.new(-1.8, -5.5, 0.1), "R", Vector3.new(-0.49, -0.87, 0.01)},
            			{2.303, Vector3.new(-22.52, 22.93, 86.47), 90.5, Vector3.new(-1.8, -5.5, 0.1), "R", Vector3.new(-0.49, -0.87, 0.01)},
            			{2.317, Vector3.new(-22.54, 23.40, 86.47), 105.4, Vector3.new(-1.8, 36.5, 0.1), "J", Vector3.new(-0.47, -0.87, 0.13)},
            			{2.334, Vector3.new(-22.55, 23.97, 86.39), 122.9, Vector3.new(-0.1, 33.2, -0.0), "F", Vector3.new(-0.42, -0.87, 0.27)},
            			{2.384, Vector3.new(-22.55, 25.37, 86.39), 167.7, Vector3.new(-0.0, 23.4, -0.0), "F", Vector3.new(-0.11, -0.85, 0.51)},
            			{2.434, Vector3.new(-22.55, 26.33, 86.39), -176.1, Vector3.new(-0.0, 12.8, -0.0), "F", Vector3.new(0.03, -0.86, 0.50)},
            			{2.483, Vector3.new(-22.55, 26.69, 86.39), -171.1, Vector3.new(-0.0, 3.8, -0.0), "F", Vector3.new(0.08, -0.87, 0.49)},
            			{2.500, Vector3.new(-22.55, 26.72, 86.39), -170.6, Vector3.new(-0.0, 0.5, -0.0), "F", Vector3.new(0.08, -0.87, 0.49)},
            			{2.521, Vector3.new(-22.55, 26.68, 86.42), -170.3, Vector3.new(0.5, -3.6, 2.9), "F", Vector3.new(0.09, -0.86, 0.50)},
            			{2.568, Vector3.new(-22.64, 26.29, 86.68), -176.1, Vector3.new(-4.0, -12.6, 7.7), "F", Vector3.new(0.09, -0.86, 0.50)},
            			{2.618, Vector3.new(-22.80, 25.41, 86.89), -177.0, Vector3.new(-1.1, -21.9, 1.1), "F", Vector3.new(0.08, -0.86, 0.50)},
            			{2.667, Vector3.new(-22.87, 24.04, 86.83), -178.6, Vector3.new(-3.0, -31.7, 0.7), "F", Vector3.new(0.06, -0.86, 0.51)},
            			{2.718, Vector3.new(-23.24, 22.69, 86.57), 147.6, Vector3.new(-10.9, 6.5, 2.5), "L", Vector3.new(-0.31, -0.84, 0.44)},
            			{2.767, Vector3.new(-23.71, 22.68, 86.41), 112.8, Vector3.new(-7.3, -4.8, -0.0), "R", Vector3.new(-0.45, -0.87, 0.19)},
            			{2.784, Vector3.new(-23.86, 23.44, 86.37), 113.7, Vector3.new(-7.3, 34.9, -0.0), "J", Vector3.new(-0.45, -0.87, 0.20)},
            			{2.801, Vector3.new(-24.00, 23.99, 86.36), 109.1, Vector3.new(-9.2, 31.6, -1.5), "F", Vector3.new(-0.45, -0.87, 0.19)},
            			{2.851, Vector3.new(-24.60, 25.30, 86.15), 100.1, Vector3.new(-13.9, 21.8, -6.7), "F", Vector3.new(-0.48, -0.87, 0.14)},
            			{2.900, Vector3.new(-25.23, 26.08, 85.78), 96.2, Vector3.new(-13.5, 12.8, -8.5), "F", Vector3.new(-0.49, -0.86, 0.11)},
            			{2.935, Vector3.new(-25.68, 26.38, 85.49), 96.1, Vector3.new(-13.4, 6.3, -8.7), "F", Vector3.new(-0.50, -0.86, 0.11)},
            			{2.983, Vector3.new(-26.35, 26.43, 85.06), 97.6, Vector3.new(-13.5, -3.5, -8.5), "F", Vector3.new(-0.51, -0.85, 0.12)},
            			{3.035, Vector3.new(-27.10, 25.93, 84.63), 101.5, Vector3.new(-14.1, -14.2, -7.5), "F", Vector3.new(-0.50, -0.85, 0.17)},
            			{3.036, Vector3.new(-27.10, 25.93, 84.63), 101.5, Vector3.new(-14.1, -14.2, -7.5), "F", Vector3.new(-0.50, -0.85, 0.17)},
            			{3.084, Vector3.new(-27.25, 27.36, 84.56), 106.2, Vector3.new(-6.0, 27.0, -2.7), "F", Vector3.new(-0.49, -0.85, 0.19)},
            			{3.134, Vector3.new(-27.72, 28.44, 84.34), 100.3, Vector3.new(-12.3, 17.2, -6.0), "F", Vector3.new(-0.49, -0.86, 0.14)},
            			{3.183, Vector3.new(-28.41, 29.03, 83.95), 98.6, Vector3.new(-13.8, 7.4, -8.1), "F", Vector3.new(-0.48, -0.87, 0.13)},
            			{3.184, Vector3.new(-28.41, 29.03, 83.95), 98.6, Vector3.new(-13.8, 7.4, -8.1), "F", Vector3.new(-0.48, -0.87, 0.13)},
            			{3.233, Vector3.new(-29.10, 29.14, 83.55), 100.3, Vector3.new(-13.8, -2.4, -8.1), "F", Vector3.new(-0.48, -0.87, 0.13)},
            			{3.268, Vector3.new(-29.62, 28.89, 83.25), 99.6, Vector3.new(-13.9, -9.8, -8.0), "F", Vector3.new(-0.47, -0.87, 0.13)},
            			{3.317, Vector3.new(-30.26, 28.22, 82.90), 102.7, Vector3.new(-14.2, -18.8, -7.3), "F", Vector3.new(-0.46, -0.87, 0.16)},
            			{3.366, Vector3.new(-30.98, 27.02, 82.56), 106.2, Vector3.new(-14.6, -28.6, -6.4), "F", Vector3.new(-0.45, -0.88, 0.18)},
            			{3.418, Vector3.new(-31.79, 25.16, 82.23), 106.9, Vector3.new(-14.8, -39.2, -6.0), "F", Vector3.new(-0.44, -0.88, 0.19)},
            			{3.467, Vector3.new(-32.47, 23.14, 81.95), 108.4, Vector3.new(-14.8, -48.2, -6.0), "F", Vector3.new(-0.44, -0.88, 0.19)},
            			{3.484, Vector3.new(-32.71, 23.02, 81.85), 111.1, Vector3.new(-14.7, -1.0, -6.0), "L", Vector3.new(-0.44, -0.88, 0.19)},
            			{3.525, Vector3.new(-33.20, 22.91, 81.66), 108.3, Vector3.new(-14.7, -7.7, -6.0), "R", Vector3.new(-0.44, -0.88, 0.19)},
            			{3.552, Vector3.new(-33.69, 22.52, 81.46), 98.1, Vector3.new(-14.7, -14.2, -6.0), "R", Vector3.new(-0.44, -0.88, 0.19)},
            			{3.571, Vector3.new(-33.94, 22.36, 81.47), 99.5, Vector3.new(-14.6, -3.1, 3.2), "R", Vector3.new(-0.44, -0.88, 0.19)},
            			{3.621, Vector3.new(-34.08, 22.40, 81.50), 99.7, Vector3.new(-0.0, 0.6, 0.0), "R", Vector3.new(-0.45, -0.88, 0.19)},
            			{3.668, Vector3.new(-34.08, 22.41, 81.50), 99.7, Vector3.new(-0.0, 0.1, 0.0), "R", Vector3.new(-0.45, -0.87, 0.19)},
            		}
            	},
            	{
            		num = 9,
            		id = "Motion9",
            		displayName = "الحركة التاسعة",
            		refAnchorPos = Vector3.new(-39.61, 5.20, 121.71),
            		refStandPos = Vector3.new(-39.98, 5.70, 120.59),
            		standRadiusXZ = 1.75,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = false,
            		allowXCancel = true,
            		matchPart = MatchAnchorFloor9,
            		frames = {
            			{0.000, Vector3.new(-39.98, 8.70, 120.59), -88.6, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(0.35, 0.94, -0.01)},
            			{0.034, Vector3.new(-39.98, 8.70, 120.59), -88.6, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(0.35, 0.94, -0.01)},
            			{0.083, Vector3.new(-39.34, 8.67, 120.57), -88.6, Vector3.new(17.0, -2.9, -0.4), "R", Vector3.new(0.35, 0.94, -0.01)},
            			{0.133, Vector3.new(-38.49, 8.39, 120.55), -88.6, Vector3.new(17.0, -6.1, -0.4), "R", Vector3.new(0.35, 0.94, -0.01)},
            			{0.183, Vector3.new(-37.64, 8.25, 120.53), -88.6, Vector3.new(17.0, -6.5, -0.4), "R", Vector3.new(0.35, 0.94, -0.01)},
            			{0.233, Vector3.new(-36.79, 8.18, 120.51), -88.6, Vector3.new(17.0, 0.8, -0.4), "R", Vector3.new(0.35, 0.94, -0.01)},
            			{0.269, Vector3.new(-36.59, 8.23, 120.50), -88.6, Vector3.new(4.3, 1.6, -0.2), "R", Vector3.new(0.35, 0.94, -0.01)},
            			{0.315, Vector3.new(-36.58, 8.24, 120.50), -88.9, Vector3.new(0.0, 0.0, -0.0), "R", Vector3.new(0.36, 0.93, -0.01)},
            			{0.335, Vector3.new(-36.58, 8.24, 120.50), -88.9, Vector3.new(0.0, 0.0, -0.0), "R", Vector3.new(0.36, 0.93, -0.01)},
            			{0.366, Vector3.new(-36.58, 8.26, 120.50), -89.1, Vector3.new(-0.0, 0.6, 0.0), "R", Vector3.new(0.37, 0.93, -0.01)},
            			{0.385, Vector3.new(-36.62, 8.88, 120.50), -89.4, Vector3.new(-0.0, 35.7, 0.0), "J", Vector3.new(0.37, 0.93, -0.01)},
            			{0.400, Vector3.new(-36.62, 9.44, 120.50), -89.2, Vector3.new(-0.0, 32.4, 0.0), "F", Vector3.new(0.37, 0.93, -0.01)},
            			{0.450, Vector3.new(-36.62, 10.80, 120.50), -89.2, Vector3.new(-0.0, 22.6, 0.0), "F", Vector3.new(0.37, 0.93, -0.01)},
            			{0.511, Vector3.new(-36.62, 11.80, 120.50), -89.2, Vector3.new(-0.0, 10.4, 0.0), "F", Vector3.new(0.37, 0.93, -0.01)},
            			{0.551, Vector3.new(-36.62, 12.05, 120.50), -89.8, Vector3.new(-0.0, 2.2, 0.0), "F", Vector3.new(0.37, 0.93, -0.00)},
            			{0.584, Vector3.new(-36.80, 11.95, 120.57), -104.8, Vector3.new(-0.3, -7.7, 0.2), "L", Vector3.new(0.37, 0.92, 0.10)},
            			{0.585, Vector3.new(-36.80, 11.95, 120.57), -104.8, Vector3.new(-0.3, -7.7, 0.2), "L", Vector3.new(0.37, 0.92, 0.10)},
            			{0.622, Vector3.new(-37.33, 11.51, 120.50), -139.4, Vector3.new(-7.2, -15.0, -1.9), "R", Vector3.new(0.38, 0.81, 0.44)},
            			{0.636, Vector3.new(-37.42, 11.98, 120.47), -137.1, Vector3.new(-7.2, 36.5, -1.9), "J", Vector3.new(0.40, 0.81, 0.43)},
            			{0.651, Vector3.new(-37.55, 12.55, 120.42), -116.2, Vector3.new(-8.1, 33.3, -4.1), "F", Vector3.new(0.51, 0.81, 0.31)},
            			{0.700, Vector3.new(-38.12, 13.95, 120.14), -96.6, Vector3.new(-14.3, 23.4, -5.3), "F", Vector3.new(0.61, 0.78, 0.15)},
            			{0.701, Vector3.new(-38.12, 13.95, 120.14), -96.6, Vector3.new(-14.3, 23.4, -5.3), "F", Vector3.new(0.61, 0.78, 0.15)},
            			{0.750, Vector3.new(-38.86, 14.86, 119.94), -96.0, Vector3.new(-12.4, 13.6, -3.1), "F", Vector3.new(0.61, 0.78, 0.13)},
            			{0.769, Vector3.new(-39.08, 15.09, 119.88), -91.7, Vector3.new(-9.5, 9.5, -2.4), "F", Vector3.new(0.61, 0.78, 0.12)},
            			{0.800, Vector3.new(-39.29, 15.27, 119.83), -98.3, Vector3.new(-5.4, 3.8, -1.4), "F", Vector3.new(0.61, 0.79, 0.09)},
            			{0.834, Vector3.new(-39.29, 16.35, 119.83), -95.9, Vector3.new(0.0, 29.5, 0.0), "F", Vector3.new(0.61, 0.79, 0.06)},
            			{0.866, Vector3.new(-39.21, 17.21, 119.84), -95.8, Vector3.new(3.4, 22.9, 0.3), "F", Vector3.new(0.61, 0.79, 0.06)},
            			{0.916, Vector3.new(-39.04, 18.09, 119.86), -95.8, Vector3.new(3.4, 13.1, 0.3), "F", Vector3.new(0.61, 0.79, 0.06)},
            			{0.966, Vector3.new(-38.87, 18.48, 119.87), -95.1, Vector3.new(3.4, 3.3, 0.3), "F", Vector3.new(0.61, 0.79, 0.05)},
            			{1.016, Vector3.new(-38.72, 18.46, 119.89), -94.8, Vector3.new(1.6, 2.0, 0.1), "C", Vector3.new(0.61, 0.79, 0.05)},
            			{1.067, Vector3.new(-38.71, 18.58, 119.89), -94.8, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.61, 0.79, 0.05)},
            			{1.116, Vector3.new(-38.71, 18.70, 119.89), -94.8, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.61, 0.79, 0.05)},
            			{1.166, Vector3.new(-38.71, 18.82, 119.89), -94.7, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.61, 0.79, 0.05)},
            			{1.216, Vector3.new(-38.71, 18.94, 119.89), -94.5, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.62, 0.79, 0.05)},
            			{1.265, Vector3.new(-38.71, 19.06, 119.89), -94.4, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.62, 0.79, 0.05)},
            			{1.316, Vector3.new(-38.71, 19.18, 119.89), -94.2, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.62, 0.78, 0.05)},
            			{1.365, Vector3.new(-38.71, 19.30, 119.89), -94.0, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.62, 0.78, 0.04)},
            			{1.418, Vector3.new(-38.71, 19.42, 119.89), -93.8, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.63, 0.78, 0.04)},
            			{1.467, Vector3.new(-38.69, 19.50, 119.89), -96.6, Vector3.new(2.4, -0.9, 0.2), "R", Vector3.new(0.65, 0.75, 0.08)},
            			{1.484, Vector3.new(-38.63, 19.45, 119.89), -99.7, Vector3.new(3.4, -4.2, 0.4), "F", Vector3.new(0.67, 0.74, 0.12)},
            			{1.502, Vector3.new(-38.60, 19.48, 119.90), -104.8, Vector3.new(1.0, 2.3, 0.1), "C", Vector3.new(0.68, 0.71, 0.18)},
            			{1.517, Vector3.new(-38.56, 19.48, 119.91), -111.2, Vector3.new(3.1, -1.0, 0.8), "R", Vector3.new(0.68, 0.68, 0.26)},
            			{1.535, Vector3.new(-38.49, 19.43, 119.93), -119.1, Vector3.new(5.3, -4.3, 1.7), "F", Vector3.new(0.67, 0.64, 0.38)},
            			{1.552, Vector3.new(-38.47, 19.59, 119.94), -135.7, Vector3.new(0.1, 11.6, 0.0), "C", Vector3.new(0.58, 0.55, 0.60)},
            			{1.567, Vector3.new(-38.40, 20.12, 120.01), -153.0, Vector3.new(7.2, 34.2, 7.4), "R", Vector3.new(0.42, 0.45, 0.79)},
            			{1.603, Vector3.new(-38.20, 20.86, 120.50), 168.3, Vector3.new(3.2, 13.2, 16.7), "R", Vector3.new(-0.18, 0.17, 0.97)},
            			{1.650, Vector3.new(-38.16, 21.15, 120.70), 128.9, Vector3.new(0.0, 1.9, 0.0), "R", Vector3.new(-0.77, -0.07, 0.64)},
            			{1.699, Vector3.new(-38.16, 21.19, 120.70), 116.8, Vector3.new(0.0, 0.4, 0.0), "R", Vector3.new(-0.89, -0.13, 0.45)},
            			{1.750, Vector3.new(-38.16, 21.20, 120.70), 116.4, Vector3.new(0.0, 0.1, 0.0), "R", Vector3.new(-0.89, -0.13, 0.44)},
            		}
            	},
            	{
            		num = 10,
            		id = "Motion10",
            		displayName = "الحركة العاشرة",
            		refAnchorPos = Vector3.new(13.90, 7.20, 106.50),
            		refStandPos = Vector3.new(12.55, 10.20, 105.60),
            		standRadiusXZ = 1.75,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = false,
            		allowXCancel = false,
            		matchPart = MatchAnchorPart10,
            		frames = {
            			{0.000, Vector3.new(12.55, 12.80, 105.60), 91.4, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.17, -0.98, 0.00)},
            			{0.001, Vector3.new(12.55, 12.80, 105.60), 91.4, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.17, -0.98, 0.00)},
            			{0.050, Vector3.new(12.57, 12.80, 106.22), 91.3, Vector3.new(0.4, 0.0, 17.0), "R", Vector3.new(-0.17, -0.98, 0.00)},
            			{0.051, Vector3.new(12.57, 12.80, 106.22), 91.3, Vector3.new(0.4, 0.0, 17.0), "R", Vector3.new(-0.17, -0.98, 0.00)},
            			{0.069, Vector3.new(12.57, 13.27, 106.43), 91.2, Vector3.new(0.4, 36.5, 17.0), "J", Vector3.new(-0.17, -0.98, 0.00)},
            			{0.082, Vector3.new(12.58, 13.98, 106.78), 98.2, Vector3.new(0.4, 32.4, 17.0), "F", Vector3.new(-0.17, -0.98, 0.00)},
            			{0.133, Vector3.new(12.59, 15.33, 107.63), 98.4, Vector3.new(0.3, 22.6, 17.0), "F", Vector3.new(-0.17, -0.98, 0.00)},
            			{0.184, Vector3.new(12.60, 16.20, 108.48), 97.5, Vector3.new(0.1, 12.8, 17.0), "F", Vector3.new(-0.17, -0.98, -0.00)},
            			{0.232, Vector3.new(12.59, 16.57, 109.33), 94.7, Vector3.new(-0.5, 3.0, 17.0), "F", Vector3.new(-0.17, -0.98, -0.01)},
            			{0.268, Vector3.new(12.56, 16.55, 109.90), 91.4, Vector3.new(-1.3, -3.5, 17.0), "F", Vector3.new(-0.17, -0.98, -0.02)},
            			{0.269, Vector3.new(12.56, 16.55, 109.90), 91.4, Vector3.new(-1.3, -3.5, 17.0), "F", Vector3.new(-0.17, -0.98, -0.02)},
            			{0.316, Vector3.new(12.66, 16.54, 110.65), 106.7, Vector3.new(-5.1, 17.7, 12.4), "L", Vector3.new(-0.16, -0.98, 0.06)},
            			{0.350, Vector3.new(12.94, 16.96, 111.10), 178.6, Vector3.new(-1.3, 9.3, 12.1), "R", Vector3.new(0.00, -0.98, 0.17)},
            			{0.367, Vector3.new(12.92, 17.57, 111.30), -163.3, Vector3.new(-1.3, 35.7, 12.1), "J", Vector3.new(0.05, -0.98, 0.17)},
            			{0.383, Vector3.new(13.03, 18.13, 111.50), -156.4, Vector3.new(2.2, 32.0, 11.3), "F", Vector3.new(0.06, -0.98, 0.16)},
            			{0.432, Vector3.new(13.33, 19.46, 112.01), -169.6, Vector3.new(9.2, 22.2, 9.9), "F", Vector3.new(0.01, -0.98, 0.19)},
            			{0.466, Vector3.new(13.64, 20.01, 112.31), 167.6, Vector3.new(10.1, 16.4, 9.6), "F", Vector3.new(-0.08, -0.97, 0.23)},
            			{0.501, Vector3.new(13.94, 20.47, 112.58), 145.5, Vector3.new(6.6, 9.1, 5.5), "F", Vector3.new(-0.23, -0.94, 0.25)},
            			{0.550, Vector3.new(14.12, 20.66, 112.77), 118.0, Vector3.new(1.6, -0.7, 3.0), "F", Vector3.new(-0.53, -0.82, 0.20)},
            			{0.600, Vector3.new(14.16, 20.36, 112.93), 105.6, Vector3.new(0.6, -10.5, 3.3), "F", Vector3.new(-0.77, -0.63, 0.11)},
            			{0.601, Vector3.new(14.16, 20.36, 112.93), 105.6, Vector3.new(0.6, -10.5, 3.3), "F", Vector3.new(-0.77, -0.63, 0.11)},
            			{0.635, Vector3.new(14.17, 21.44, 113.01), 99.7, Vector3.new(0.3, 29.5, 3.4), "F", Vector3.new(-0.86, -0.51, 0.03)},
            			{0.683, Vector3.new(14.07, 22.64, 113.14), 92.4, Vector3.new(-2.5, 19.7, 2.3), "F", Vector3.new(-0.91, -0.42, -0.06)},
            			{0.684, Vector3.new(14.07, 22.64, 113.14), 92.4, Vector3.new(-2.5, 19.7, 2.3), "F", Vector3.new(-0.91, -0.42, -0.06)},
            			{0.701, Vector3.new(14.02, 22.94, 113.15), 87.8, Vector3.new(-3.3, 16.4, 0.1), "F", Vector3.new(-0.91, -0.40, -0.07)},
            			{0.733, Vector3.new(13.94, 23.24, 113.14), 86.2, Vector3.new(-1.0, 2.6, -0.1), "C", Vector3.new(-0.92, -0.39, -0.06)},
            			{0.782, Vector3.new(13.93, 23.35, 113.14), 86.6, Vector3.new(-0.0, 2.4, -0.0), "C", Vector3.new(-0.92, -0.39, -0.05)},
            			{0.831, Vector3.new(13.93, 23.48, 113.14), 87.0, Vector3.new(-0.0, 2.4, -0.0), "C", Vector3.new(-0.92, -0.39, -0.05)},
            			{0.881, Vector3.new(13.93, 23.60, 113.14), 87.0, Vector3.new(-0.0, 2.4, -0.0), "C", Vector3.new(-0.92, -0.39, -0.05)},
            			{0.933, Vector3.new(13.91, 23.68, 113.14), 73.6, Vector3.new(-2.4, -0.9, -0.2), "R", Vector3.new(-0.88, -0.40, -0.25)},
            			{0.984, Vector3.new(13.81, 24.76, 113.07), 34.3, Vector3.new(-1.6, 14.1, -2.5), "R", Vector3.new(-0.49, -0.51, -0.71)},
            			{1.033, Vector3.new(13.69, 25.03, 112.98), 91.6, Vector3.new(-3.1, 1.4, -1.2), "R", Vector3.new(-0.94, -0.35, 0.01)},
            			{1.082, Vector3.new(13.57, 25.21, 112.99), 109.8, Vector3.new(-2.3, 2.9, 0.8), "R", Vector3.new(-0.89, -0.31, 0.32)},
            			{1.083, Vector3.new(13.57, 25.21, 112.99), 109.8, Vector3.new(-2.3, 2.9, 0.8), "R", Vector3.new(-0.89, -0.31, 0.32)},
            			{1.133, Vector3.new(13.57, 25.30, 113.00), 109.8, Vector3.new(-0.0, 0.9, 0.0), "R", Vector3.new(-0.89, -0.31, 0.32)},
            			{1.182, Vector3.new(13.57, 25.32, 113.00), 109.8, Vector3.new(-0.0, 0.1, 0.0), "R", Vector3.new(-0.89, -0.31, 0.32)},
            		}
            	},
            	{
            		num = 11,
            		id = "Motion11",
            		displayName = "الحركة الحادية عشر",
            		refAnchorPos = Vector3.new(-19.88, 30.69, 112.00),
            		refStandPos = Vector3.new(-27.08, 38.59, 107.09),
            		standRadiusXZ = 1.85,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = false,
            		syncCamera = true,
            		matchPart = MatchAnchorWedge8,
            		frames = {
            			{0.000, Vector3.new(-27.08, 41.52, 107.09), 108.7, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.16, -0.98, 0.06)},
            			{0.001, Vector3.new(-27.08, 41.52, 107.09), 108.7, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.16, -0.98, 0.06)},
            			{0.051, Vector3.new(-27.30, 41.56, 106.42), 108.7, Vector3.new(-5.3, 1.9, -15.8), "R", Vector3.new(-0.16, -0.98, 0.06)},
            			{0.101, Vector3.new(-27.57, 41.68, 105.62), 108.0, Vector3.new(-5.2, 2.7, -15.9), "R", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.150, Vector3.new(-27.82, 41.82, 104.83), 107.6, Vector3.new(-5.1, 2.4, -15.9), "R", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.201, Vector3.new(-28.08, 41.90, 104.02), 107.1, Vector3.new(-5.0, 1.3, -16.2), "R", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.250, Vector3.new(-28.32, 41.97, 103.22), 106.8, Vector3.new(-4.7, 2.9, -15.6), "R", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.300, Vector3.new(-28.56, 42.10, 102.42), 105.9, Vector3.new(-4.6, 1.0, -15.7), "R", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.351, Vector3.new(-28.79, 41.89, 101.64), 104.6, Vector3.new(-4.6, -8.8, -15.7), "R", Vector3.new(-0.17, -0.98, 0.04)},
            			{0.385, Vector3.new(-28.94, 41.48, 101.11), 104.2, Vector3.new(-4.6, -15.3, -15.7), "R", Vector3.new(-0.17, -0.98, 0.04)},
            			{0.404, Vector3.new(-29.02, 42.09, 100.85), 104.2, Vector3.new(-4.6, 35.7, -15.7), "J", Vector3.new(-0.17, -0.98, 0.04)},
            			{0.418, Vector3.new(-29.09, 42.65, 100.58), 98.9, Vector3.new(-4.2, 32.4, -16.5), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{0.467, Vector3.new(-29.30, 44.01, 99.76), 96.5, Vector3.new(-4.2, 22.6, -16.5), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{0.503, Vector3.new(-29.44, 44.64, 99.21), 96.5, Vector3.new(-4.2, 16.1, -16.5), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{0.517, Vector3.new(-29.51, 44.87, 98.93), 96.5, Vector3.new(-4.2, 12.8, -16.5), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{0.568, Vector3.new(-29.72, 45.25, 98.11), 96.6, Vector3.new(-4.2, 3.0, -16.5), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{0.619, Vector3.new(-29.93, 45.13, 97.28), 95.4, Vector3.new(-4.3, -6.8, -16.4), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{0.668, Vector3.new(-30.15, 44.53, 96.46), 97.7, Vector3.new(-4.5, -16.6, -16.4), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.717, Vector3.new(-30.38, 43.43, 95.64), 98.1, Vector3.new(-4.5, -26.4, -16.4), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.767, Vector3.new(-30.61, 41.85, 94.83), 98.5, Vector3.new(-4.7, -36.2, -16.3), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.818, Vector3.new(-30.84, 39.77, 94.01), 98.5, Vector3.new(-4.7, -46.0, -16.3), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.868, Vector3.new(-31.08, 37.20, 93.19), 98.5, Vector3.new(-4.7, -55.9, -16.3), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.918, Vector3.new(-31.32, 34.14, 92.38), 96.6, Vector3.new(-4.7, -65.7, -16.3), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.967, Vector3.new(-31.55, 30.59, 91.56), 98.5, Vector3.new(-4.7, -75.5, -16.3), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.968, Vector3.new(-31.55, 30.59, 91.56), 98.5, Vector3.new(-4.7, -75.5, -16.3), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{1.017, Vector3.new(-31.60, 32.13, 91.37), 98.5, Vector3.new(-2.0, 26.2, -6.9), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{1.051, Vector3.new(-31.70, 32.88, 91.06), 98.5, Vector3.new(-3.3, 19.7, -11.4), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{1.100, Vector3.new(-31.89, 33.55, 90.39), 99.4, Vector3.new(-4.6, 10.7, -16.4), "F", Vector3.new(-0.17, -0.98, 0.05)},
            			{1.152, Vector3.new(-32.12, 33.82, 89.50), 95.9, Vector3.new(-4.1, 0.0, -16.5), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{1.153, Vector3.new(-32.12, 33.82, 89.50), 95.9, Vector3.new(-4.1, 0.0, -16.5), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{1.201, Vector3.new(-32.31, 33.56, 88.67), 95.1, Vector3.new(-3.8, -9.8, -16.6), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{1.250, Vector3.new(-32.49, 32.88, 87.91), 97.0, Vector3.new(-3.7, -18.8, -16.6), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{1.301, Vector3.new(-32.69, 31.56, 87.01), 94.6, Vector3.new(-3.7, -29.4, -16.6), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{1.301, Vector3.new(-32.69, 31.56, 87.01), 94.6, Vector3.new(-3.7, -29.4, -16.6), "F", Vector3.new(-0.17, -0.98, 0.04)},
            			{1.352, Vector3.new(-32.86, 29.82, 86.18), 93.2, Vector3.new(-3.3, -39.2, -16.7), "F", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.401, Vector3.new(-33.02, 27.60, 85.34), 90.9, Vector3.new(-3.1, -49.0, -16.7), "F", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.451, Vector3.new(-33.17, 24.88, 84.51), 90.9, Vector3.new(-3.1, -58.8, -16.7), "F", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.500, Vector3.new(-33.33, 21.67, 83.67), 92.8, Vector3.new(-3.1, -68.6, -16.7), "F", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.534, Vector3.new(-33.43, 20.66, 83.13), 98.5, Vector3.new(-2.9, 30.2, -16.0), "L", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.567, Vector3.new(-33.53, 21.57, 82.59), 100.5, Vector3.new(-2.9, 20.0, -15.9), "R", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.618, Vector3.new(-33.68, 22.11, 81.80), 100.5, Vector3.new(-2.9, 7.1, -15.9), "R", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.667, Vector3.new(-33.81, 22.39, 81.07), 100.5, Vector3.new(-2.9, 5.5, -15.9), "R", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.718, Vector3.new(-33.87, 22.58, 80.76), 100.5, Vector3.new(-0.6, 1.7, -3.2), "R", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.735, Vector3.new(-33.88, 22.60, 80.71), 100.5, Vector3.new(-0.6, 1.4, -3.2), "R", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.783, Vector3.new(-33.88, 22.64, 80.70), 100.5, Vector3.new(-0.0, 0.4, -0.0), "R", Vector3.new(-0.17, -0.98, 0.03)},
            			{1.818, Vector3.new(-33.88, 22.65, 80.70), 100.5, Vector3.new(-0.0, 0.1, -0.0), "R", Vector3.new(-0.17, -0.98, 0.03)},
            		}
            	},
            	{
            		num = 12,
            		id = "Motion12",
            		displayName = "الحركة الثانية عشر",
            		refAnchorPos = Vector3.new(-36.60, 5.70, 102.50),
            		refStandPos = Vector3.new(-35.63, 7.20, 102.77),
            		standRadiusXZ = 1.75,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = false,
            		matchPart = MatchAnchorPart12,
            		frames = {
            			{0.000, Vector3.new(-35.63, 10.20, 102.77), -178.3, Vector3.new(-0.0, 0.0, 0.0), "R", Vector3.new(0.01, -0.98, 0.20)},
            			{0.018, Vector3.new(-35.63, 10.20, 102.77), -178.3, Vector3.new(-0.0, 0.0, 0.0), "R", Vector3.new(0.01, -0.98, 0.20)},
            			{0.067, Vector3.new(-35.01, 10.21, 102.75), -179.0, Vector3.new(17.0, 0.0, -0.4), "R", Vector3.new(0.00, -0.98, 0.18)},
            			{0.085, Vector3.new(-34.73, 10.20, 102.75), -179.7, Vector3.new(16.5, -0.5, -0.3), "R", Vector3.new(0.00, -0.98, 0.17)},
            			{0.106, Vector3.new(-34.46, 10.20, 102.75), 179.1, Vector3.new(16.5, 0.1, -0.1), "R", Vector3.new(-0.00, -0.98, 0.17)},
            			{0.124, Vector3.new(-34.18, 10.82, 102.74), 177.9, Vector3.new(16.5, 35.7, -0.1), "J", Vector3.new(-0.01, -0.98, 0.17)},
            			{0.133, Vector3.new(-33.90, 11.38, 102.75), -177.4, Vector3.new(17.0, 32.4, 0.6), "F", Vector3.new(-0.01, -0.98, 0.17)},
            			{0.183, Vector3.new(-33.05, 12.73, 102.79), -175.1, Vector3.new(17.0, 22.6, 0.9), "F", Vector3.new(-0.01, -0.98, 0.17)},
            			{0.235, Vector3.new(-32.20, 13.60, 102.83), -173.7, Vector3.new(17.0, 12.8, 0.6), "F", Vector3.new(-0.00, -0.98, 0.17)},
            			{0.252, Vector3.new(-31.92, 13.78, 102.84), -173.1, Vector3.new(17.0, 9.5, 0.4), "F", Vector3.new(-0.00, -0.98, 0.17)},
            			{0.302, Vector3.new(-31.26, 13.99, 102.85), -179.4, Vector3.new(9.8, -0.3, 0.2), "F", Vector3.new(0.00, -0.98, 0.17)},
            			{0.318, Vector3.new(-31.19, 13.89, 102.85), -179.1, Vector3.new(1.1, -7.7, 0.0), "L", Vector3.new(0.00, -0.98, 0.17)},
            			{0.355, Vector3.new(-31.19, 13.51, 102.85), -178.7, Vector3.new(0.0, -14.3, 0.0), "R", Vector3.new(0.00, -0.98, 0.17)},
            			{0.357, Vector3.new(-31.19, 13.51, 102.85), -178.7, Vector3.new(0.0, -14.3, 0.0), "R", Vector3.new(0.00, -0.98, 0.17)},
            			{0.376, Vector3.new(-31.19, 14.12, 102.85), -178.6, Vector3.new(0.0, 35.7, 0.0), "J", Vector3.new(0.00, -0.98, 0.17)},
            			{0.384, Vector3.new(-31.19, 14.69, 102.88), -178.5, Vector3.new(0.1, 32.4, 2.4), "F", Vector3.new(0.00, -0.98, 0.17)},
            			{0.434, Vector3.new(-31.18, 16.04, 103.19), -178.2, Vector3.new(0.3, 22.6, 9.5), "F", Vector3.new(0.01, -0.98, 0.17)},
            			{0.484, Vector3.new(-31.16, 16.91, 103.81), -178.2, Vector3.new(0.4, 12.8, 11.9), "F", Vector3.new(0.01, -0.98, 0.17)},
            			{0.518, Vector3.new(-31.12, 17.17, 103.99), -179.6, Vector3.new(3.5, 3.3, -2.3), "F", Vector3.new(0.00, -0.98, 0.18)},
            			{0.570, Vector3.new(-31.30, 17.78, 103.38), 126.4, Vector3.new(-0.8, 42.9, -0.9), "L", Vector3.new(-0.14, -0.98, 0.11)},
            			{0.588, Vector3.new(-31.30, 18.46, 103.38), 105.6, Vector3.new(-0.0, 39.6, -0.0), "L", Vector3.new(-0.17, -0.98, 0.05)},
            			{0.611, Vector3.new(-31.30, 19.09, 103.38), 122.2, Vector3.new(-0.0, 36.3, -0.0), "R", Vector3.new(-0.15, -0.98, 0.09)},
            			{0.617, Vector3.new(-31.30, 19.52, 103.38), 152.7, Vector3.new(-0.0, 33.9, -0.0), "J", Vector3.new(-0.09, -0.98, 0.17)},
            			{0.639, Vector3.new(-31.28, 20.30, 103.34), 168.6, Vector3.new(1.5, 29.0, -2.9), "F", Vector3.new(-0.06, -0.98, 0.17)},
            			{0.669, Vector3.new(-31.24, 20.68, 103.08), -171.2, Vector3.new(1.1, 4.2, -10.2), "F", Vector3.new(0.01, -0.98, 0.17)},
            			{0.719, Vector3.new(-31.22, 20.62, 102.76), 175.0, Vector3.new(-0.1, -5.6, -3.5), "F", Vector3.new(0.01, -0.98, 0.17)},
            			{0.769, Vector3.new(-31.22, 20.08, 102.59), -170.2, Vector3.new(-0.1, -15.5, -3.4), "F", Vector3.new(0.01, -0.98, 0.19)},
            			{0.770, Vector3.new(-31.22, 20.08, 102.59), -170.2, Vector3.new(-0.1, -15.5, -3.4), "F", Vector3.new(0.01, -0.98, 0.19)},
            			{0.801, Vector3.new(-31.23, 21.15, 102.51), -167.5, Vector3.new(-0.2, 29.5, -3.4), "F", Vector3.new(0.02, -0.98, 0.20)},
            			{0.851, Vector3.new(-31.19, 22.29, 102.36), -175.0, Vector3.new(0.1, 18.1, -0.2), "F", Vector3.new(0.02, -0.98, 0.21)},
            			{0.869, Vector3.new(-31.19, 22.56, 102.36), -175.5, Vector3.new(0.0, 14.9, -0.0), "F", Vector3.new(0.02, -0.98, 0.22)},
            			{0.906, Vector3.new(-31.18, 22.96, 102.46), -177.5, Vector3.new(0.2, 7.5, 3.4), "F", Vector3.new(0.01, -0.97, 0.23)},
            			{0.907, Vector3.new(-31.18, 22.96, 102.46), -177.5, Vector3.new(0.2, 7.5, 3.4), "F", Vector3.new(0.01, -0.97, 0.23)},
            			{0.918, Vector3.new(-31.18, 22.99, 102.48), -178.2, Vector3.new(0.1, 3.1, 2.2), "C", Vector3.new(0.01, -0.97, 0.23)},
            			{0.967, Vector3.new(-31.18, 23.12, 102.49), -178.4, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.01, -0.97, 0.23)},
            			{1.016, Vector3.new(-31.18, 23.24, 102.49), -178.4, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.01, -0.97, 0.23)},
            			{1.066, Vector3.new(-31.18, 23.36, 102.49), -178.4, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.01, -0.97, 0.23)},
            			{1.116, Vector3.new(-31.18, 23.48, 102.49), -178.4, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.01, -0.97, 0.23)},
            			{1.168, Vector3.new(-31.18, 23.60, 102.49), -178.4, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.01, -0.97, 0.23)},
            			{1.217, Vector3.new(-31.18, 23.72, 102.49), -178.4, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.01, -0.97, 0.23)},
            			{1.267, Vector3.new(-31.18, 23.84, 102.49), -178.4, Vector3.new(0.0, 2.4, 0.0), "C", Vector3.new(0.01, -0.97, 0.23)},
            			{1.318, Vector3.new(-31.18, 24.41, 102.49), -178.4, Vector3.new(0.0, 11.9, 0.0), "C", Vector3.new(0.01, -0.97, 0.23)},
            			{1.334, Vector3.new(-31.18, 24.57, 102.52), -178.4, Vector3.new(0.1, 8.6, 2.4), "R", Vector3.new(0.01, -0.97, 0.23)},
            			{1.334, Vector3.new(-31.18, 24.57, 102.52), -178.4, Vector3.new(0.1, 8.6, 2.4), "R", Vector3.new(0.01, -0.97, 0.23)},
            			{1.356, Vector3.new(-31.18, 24.68, 102.53), -178.4, Vector3.new(0.0, 5.4, 0.2), "F", Vector3.new(0.01, -0.97, 0.23)},
            			{1.400, Vector3.new(-31.18, 24.69, 102.53), -178.7, Vector3.new(0.0, -4.5, 0.0), "F", Vector3.new(0.01, -0.97, 0.23)},
            			{1.436, Vector3.new(-31.18, 24.41, 102.53), 171.6, Vector3.new(0.0, -11.0, 0.0), "F", Vector3.new(-0.03, -0.97, 0.23)},
            			{1.451, Vector3.new(-31.18, 24.55, 102.53), 151.1, Vector3.new(0.0, 12.3, 0.0), "L", Vector3.new(-0.11, -0.97, 0.20)},
            			{1.484, Vector3.new(-31.18, 24.87, 102.53), 105.6, Vector3.new(0.0, 4.5, 0.0), "R", Vector3.new(-0.17, -0.98, 0.05)},
            			{1.534, Vector3.new(-31.18, 25.01, 102.53), 134.8, Vector3.new(0.0, 0.5, 0.0), "R", Vector3.new(-0.14, -0.98, 0.14)},
            			{1.569, Vector3.new(-31.18, 25.01, 102.53), 144.4, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.11, -0.98, 0.15)},
            		}
            	},
            	{
            		num = 13,
            		id = "Motion13",
            		displayName = "الحركة الثالثة عشر",
            		refAnchorPos = Vector3.new(-148.10, 33.20, 134.50),
            		refStandPos = Vector3.new(-139.12, 38.20, 133.84),
            		standRadiusXZ = 1.85,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = true,
            		matchPart = MatchAnchorPart13,
            		frames = {
            			{0.000, Vector3.new(-139.12, 41.20, 133.84), 10.6, Vector3.new(-0.0, 0.0, 0.0), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.017, Vector3.new(-139.12, 41.20, 133.84), 10.6, Vector3.new(-0.0, 0.0, 0.0), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.066, Vector3.new(-139.10, 41.20, 133.69), 7.1, Vector3.new(1.3, -0.0, -3.8), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.067, Vector3.new(-139.10, 41.20, 133.69), 7.1, Vector3.new(1.3, -0.0, -3.8), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.117, Vector3.new(-139.14, 41.20, 133.74), 11.9, Vector3.new(-0.4, 0.0, 2.9), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.167, Vector3.new(-139.16, 41.20, 133.91), 12.1, Vector3.new(-0.5, 0.0, 3.8), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.216, Vector3.new(-139.18, 41.20, 134.11), 12.1, Vector3.new(-0.5, 0.0, 3.9), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.267, Vector3.new(-139.18, 41.20, 134.32), 12.1, Vector3.new(-1.1, 0.0, 3.7), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.315, Vector3.new(-139.18, 41.20, 134.53), 12.2, Vector3.new(-1.2, 0.0, 3.7), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.367, Vector3.new(-139.18, 41.20, 134.73), 12.1, Vector3.new(-1.2, 0.0, 3.7), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.416, Vector3.new(-139.18, 41.20, 134.94), 12.1, Vector3.new(-0.5, 0.0, 4.0), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.417, Vector3.new(-139.18, 41.20, 134.94), 12.1, Vector3.new(-0.5, 0.0, 4.0), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.466, Vector3.new(-139.15, 41.20, 134.87), 8.3, Vector3.new(1.2, -0.0, -3.5), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.519, Vector3.new(-139.10, 41.20, 134.65), 6.7, Vector3.new(1.5, 0.0, -4.1), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.566, Vector3.new(-139.10, 41.20, 134.44), 6.8, Vector3.new(1.5, 0.0, -4.2), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.617, Vector3.new(-139.10, 41.20, 134.23), 6.9, Vector3.new(1.5, 0.0, -4.2), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.667, Vector3.new(-139.10, 41.20, 134.02), 7.0, Vector3.new(1.5, 0.0, -4.2), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.718, Vector3.new(-139.10, 41.20, 133.80), 7.1, Vector3.new(1.6, 0.0, -4.2), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.767, Vector3.new(-139.10, 41.20, 133.59), 7.2, Vector3.new(1.6, 0.0, -4.3), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.816, Vector3.new(-139.12, 41.20, 133.43), 9.0, Vector3.new(0.1, 0.0, -2.3), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.866, Vector3.new(-139.11, 41.20, 133.31), 8.9, Vector3.new(0.5, 0.0, -2.7), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.916, Vector3.new(-139.10, 41.20, 133.15), 8.0, Vector3.new(1.2, 0.0, -3.8), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{0.950, Vector3.new(-138.71, 41.20, 133.03), 11.3, Vector3.new(16.5, 0.0, -3.4), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.002, Vector3.new(-138.19, 41.20, 133.02), 10.8, Vector3.new(8.0, 0.0, -1.3), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.050, Vector3.new(-137.76, 41.20, 133.00), 6.3, Vector3.new(9.6, 0.0, 1.0), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.099, Vector3.new(-137.28, 41.20, 133.00), 4.6, Vector3.new(12.5, 0.0, 6.2), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.149, Vector3.new(-136.66, 41.17, 132.94), 7.4, Vector3.new(11.9, -3.2, 3.5), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.201, Vector3.new(-136.06, 40.78, 132.91), 8.0, Vector3.new(12.0, -11.4, 2.9), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.249, Vector3.new(-135.45, 40.00, 132.92), 5.0, Vector3.new(12.9, -19.7, 5.1), "F", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.284, Vector3.new(-134.99, 40.02, 132.96), 3.3, Vector3.new(13.9, 32.1, 7.3), "L", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.317, Vector3.new(-134.53, 40.79, 132.95), 3.3, Vector3.new(13.8, 14.5, 7.3), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.366, Vector3.new(-133.85, 41.11, 132.98), 3.1, Vector3.new(13.4, 2.8, 7.4), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.416, Vector3.new(-133.19, 41.18, 132.99), 3.1, Vector3.new(13.4, 0.6, 7.4), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.468, Vector3.new(-132.52, 41.20, 132.99), 3.1, Vector3.new(13.4, 0.2, 7.5), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.515, Vector3.new(-131.85, 41.20, 133.01), 3.2, Vector3.new(13.4, 0.0, 7.5), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.551, Vector3.new(-131.40, 41.20, 133.01), 3.2, Vector3.new(13.4, 0.0, 7.5), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.599, Vector3.new(-130.73, 41.20, 133.02), 3.2, Vector3.new(13.4, 0.0, 7.5), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.649, Vector3.new(-130.12, 41.20, 132.99), 5.0, Vector3.new(13.4, 0.0, 7.4), "R", Vector3.new(-0.03, -0.98, -0.17)},
            			{1.684, Vector3.new(-129.62, 41.20, 133.03), 2.1, Vector3.new(13.4, 0.0, 7.5), "R", Vector3.new(-0.04, -0.98, -0.17)},
            			{1.735, Vector3.new(-128.92, 41.20, 132.72), 21.8, Vector3.new(14.7, 0.0, 5.0), "R", Vector3.new(-0.10, -0.98, -0.18)},
            			{1.770, Vector3.new(-128.42, 41.17, 132.41), 56.9, Vector3.new(14.7, -3.2, 0.2), "R", Vector3.new(-0.30, -0.94, -0.17)},
            			{1.788, Vector3.new(-128.18, 41.78, 132.42), 85.7, Vector3.new(14.7, 35.7, 0.2), "J", Vector3.new(-0.47, -0.88, -0.02)},
            			{1.803, Vector3.new(-127.94, 42.34, 132.37), 104.4, Vector3.new(14.3, 32.4, -2.2), "F", Vector3.new(-0.54, -0.82, 0.20)},
            			{1.803, Vector3.new(-127.94, 42.34, 132.37), 104.4, Vector3.new(14.3, 32.4, -2.2), "F", Vector3.new(-0.54, -0.82, 0.20)},
            			{1.834, Vector3.new(-127.44, 43.30, 132.22), 156.6, Vector3.new(14.5, 25.9, -6.6), "F", Vector3.new(-0.38, -0.66, 0.65)},
            			{1.883, Vector3.new(-126.68, 44.33, 131.89), -176.6, Vector3.new(14.0, 16.1, -9.1), "F", Vector3.new(-0.06, -0.55, 0.83)},
            			{1.884, Vector3.new(-126.68, 44.33, 131.89), -176.6, Vector3.new(14.0, 16.1, -9.1), "F", Vector3.new(-0.06, -0.55, 0.83)},
            			{1.933, Vector3.new(-126.03, 44.87, 131.35), -176.6, Vector3.new(12.9, 6.3, -11.1), "F", Vector3.new(-0.06, -0.55, 0.83)},
            			{1.983, Vector3.new(-125.68, 44.70, 130.80), -177.2, Vector3.new(6.3, -10.1, -10.9), "F", Vector3.new(-0.06, -0.55, 0.83)},
            			{2.000, Vector3.new(-125.55, 44.50, 130.62), -176.7, Vector3.new(8.7, -13.3, -10.9), "F", Vector3.new(-0.06, -0.55, 0.83)},
            			{2.018, Vector3.new(-125.39, 44.24, 130.46), -176.6, Vector3.new(10.0, -16.6, -9.0), "F", Vector3.new(-0.06, -0.55, 0.83)},
            			{2.067, Vector3.new(-125.20, 45.78, 130.47), -170.5, Vector3.new(7.1, 26.2, 0.4), "F", Vector3.new(0.03, -0.53, 0.85)},
            			{2.116, Vector3.new(-124.65, 46.82, 130.45), -161.4, Vector3.new(14.0, 16.4, -1.5), "F", Vector3.new(0.17, -0.49, 0.86)},
            			{2.166, Vector3.new(-123.84, 47.37, 130.31), -163.9, Vector3.new(16.7, 6.6, -2.9), "F", Vector3.new(0.13, -0.48, 0.87)},
            			{2.167, Vector3.new(-123.84, 47.37, 130.31), -163.9, Vector3.new(16.7, 6.6, -2.9), "F", Vector3.new(0.13, -0.48, 0.87)},
            			{2.201, Vector3.new(-123.31, 47.47, 130.30), -170.4, Vector3.new(15.6, 0.0, 1.7), "F", Vector3.new(0.05, -0.49, 0.87)},
            			{2.249, Vector3.new(-122.59, 47.20, 130.57), -178.9, Vector3.new(13.2, -9.8, 8.4), "F", Vector3.new(-0.08, -0.51, 0.86)},
            			{2.300, Vector3.new(-122.02, 46.45, 131.16), 176.6, Vector3.new(10.1, -19.6, 13.6), "F", Vector3.new(-0.14, -0.52, 0.84)},
            			{2.317, Vector3.new(-121.87, 46.72, 131.36), 170.8, Vector3.new(8.6, 23.3, 12.0), "L", Vector3.new(-0.16, -0.52, 0.84)},
            			{2.350, Vector3.new(-121.60, 47.18, 131.77), 164.5, Vector3.new(8.0, 6.0, 12.7), "R", Vector3.new(-0.23, -0.53, 0.82)},
            			{2.400, Vector3.new(-121.27, 47.05, 132.48), 151.9, Vector3.new(5.8, -7.7, 14.9), "R", Vector3.new(-0.39, -0.55, 0.74)},
            			{2.449, Vector3.new(-121.09, 46.44, 133.30), 136.3, Vector3.new(2.0, -10.2, 16.9), "R", Vector3.new(-0.56, -0.58, 0.59)},
            			{2.484, Vector3.new(-121.07, 46.43, 133.54), 126.8, Vector3.new(-0.2, 1.2, 3.5), "R", Vector3.new(-0.64, -0.59, 0.48)},
            			{2.534, Vector3.new(-121.19, 46.53, 133.63), 113.0, Vector3.new(-2.6, 4.4, 1.4), "R", Vector3.new(-0.73, -0.61, 0.31)},
            			{2.569, Vector3.new(-121.28, 46.65, 133.66), 102.9, Vector3.new(-2.8, 2.9, 0.9), "R", Vector3.new(-0.76, -0.63, 0.17)},
            			{2.616, Vector3.new(-121.29, 46.74, 133.67), 98.7, Vector3.new(-0.0, 0.8, 0.0), "R", Vector3.new(-0.76, -0.63, 0.12)},
            			{2.665, Vector3.new(-121.29, 46.75, 133.67), 98.7, Vector3.new(-0.0, 0.1, 0.0), "R", Vector3.new(-0.76, -0.63, 0.12)},
            		}
            	},
            	{
            		num = 14,
            		id = "Motion14",
            		displayName = "الحركة الرابعة عشر (ول هوب مستمر + A/D)",
            		refAnchorPos = Vector3.new(-125.10, 27.70, 168.50),
            		refStandPos = Vector3.new(-125.61, 28.20, 194.28),
            		standRadiusXZ = 1.85,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = true,
            		infiniteWallhopLoopAD = true,
            		endLoopStartIdx = 114,
            		wallhopSteerMinIdx = 61,
            		wallhopADSpeed = 9.5,
            		matchPart = MatchAnchorPart14,
            		frames = {
            			{0.000, Vector3.new(-125.61, 31.32, 194.28), -89.2, Vector3.new(-0.0, 0.0, 0.0), "R", Vector3.new(0.45, -0.89, -0.01)},
            			{0.001, Vector3.new(-125.61, 31.32, 194.28), -89.2, Vector3.new(-0.0, 0.0, 0.0), "R", Vector3.new(0.45, -0.89, -0.01)},
            			{0.020, Vector3.new(-125.63, 31.94, 194.28), -88.9, Vector3.new(-0.0, 35.7, 0.0), "J", Vector3.new(0.45, -0.89, -0.01)},
            			{0.035, Vector3.new(-125.63, 32.50, 194.28), -88.3, Vector3.new(-0.0, 32.4, 0.0), "F", Vector3.new(0.45, -0.89, -0.01)},
            			{0.083, Vector3.new(-125.64, 33.85, 194.28), -87.4, Vector3.new(-0.0, 22.6, -0.0), "F", Vector3.new(0.44, -0.90, -0.02)},
            			{0.132, Vector3.new(-125.65, 34.67, 194.28), -87.3, Vector3.new(-0.0, 13.6, 0.0), "F", Vector3.new(0.44, -0.90, -0.02)},
            			{0.133, Vector3.new(-125.65, 34.67, 194.28), -87.3, Vector3.new(-0.0, 13.6, 0.0), "F", Vector3.new(0.44, -0.90, -0.02)},
            			{0.133, Vector3.new(-125.65, 34.67, 194.28), -87.3, Vector3.new(-0.0, 13.6, 0.0), "F", Vector3.new(0.44, -0.90, -0.02)},
            			{0.184, Vector3.new(-125.69, 35.08, 194.34), -91.5, Vector3.new(-3.5, 2.5, 2.7), "F", Vector3.new(0.44, -0.90, -0.02)},
            			{0.233, Vector3.new(-125.74, 34.94, 194.58), -97.8, Vector3.new(-2.0, -7.0, 8.0), "F", Vector3.new(0.47, -0.88, 0.04)},
            			{0.266, Vector3.new(-126.21, 34.60, 195.02), -146.1, Vector3.new(0.2, -12.5, 13.9), "L", Vector3.new(0.29, -0.86, 0.42)},
            			{0.301, Vector3.new(-126.18, 34.06, 195.47), -171.3, Vector3.new(-0.5, -18.5, 11.4), "R", Vector3.new(0.07, -0.90, 0.42)},
            			{0.316, Vector3.new(-126.18, 34.68, 195.66), -166.8, Vector3.new(-0.5, 35.7, 11.4), "J", Vector3.new(0.10, -0.90, 0.42)},
            			{0.333, Vector3.new(-126.22, 35.24, 195.85), -169.7, Vector3.new(-2.7, 32.4, 12.1), "F", Vector3.new(0.11, -0.90, 0.42)},
            			{0.383, Vector3.new(-126.54, 36.59, 196.51), -178.5, Vector3.new(-8.6, 22.6, 13.5), "F", Vector3.new(0.06, -0.90, 0.44)},
            			{0.400, Vector3.new(-126.66, 36.86, 196.67), 179.8, Vector3.new(-9.5, 20.2, 12.9), "F", Vector3.new(0.03, -0.90, 0.44)},
            			{0.416, Vector3.new(-126.83, 37.16, 196.87), 175.1, Vector3.new(-10.5, 16.9, 12.1), "F", Vector3.new(0.01, -0.89, 0.45)},
            			{0.467, Vector3.new(-127.18, 37.76, 197.61), 178.4, Vector3.new(-3.3, 6.3, 14.9), "F", Vector3.new(-0.01, -0.89, 0.46)},
            			{0.516, Vector3.new(-127.23, 37.81, 198.40), 178.4, Vector3.new(-0.4, -3.5, 16.0), "F", Vector3.new(-0.01, -0.89, 0.46)},
            			{0.517, Vector3.new(-127.23, 37.81, 198.40), 178.4, Vector3.new(-0.4, -3.5, 16.0), "F", Vector3.new(-0.01, -0.89, 0.46)},
            			{0.555, Vector3.new(-127.23, 38.89, 198.49), 178.5, Vector3.new(-0.1, 29.5, 4.8), "F", Vector3.new(-0.01, -0.89, 0.46)},
            			{0.599, Vector3.new(-127.24, 40.10, 198.92), -176.7, Vector3.new(0.0, 19.7, 11.9), "F", Vector3.new(0.03, -0.89, 0.45)},
            			{0.600, Vector3.new(-127.24, 40.10, 198.92), -176.7, Vector3.new(0.0, 19.7, 11.9), "F", Vector3.new(0.03, -0.89, 0.45)},
            			{0.649, Vector3.new(-127.43, 40.81, 199.52), -179.6, Vector3.new(-7.1, 9.8, 12.2), "F", Vector3.new(0.05, -0.90, 0.44)},
            			{0.698, Vector3.new(-127.86, 41.04, 200.09), -178.0, Vector3.new(-10.0, 0.8, 12.5), "F", Vector3.new(0.05, -0.90, 0.44)},
            			{0.733, Vector3.new(-128.24, 40.92, 200.56), 179.2, Vector3.new(-9.9, -6.5, 12.5), "F", Vector3.new(0.05, -0.90, 0.44)},
            			{0.783, Vector3.new(-128.75, 40.72, 200.73), 160.7, Vector3.new(-10.8, 11.6, 6.5), "L", Vector3.new(-0.21, -0.90, 0.39)},
            			{0.817, Vector3.new(-129.18, 41.01, 200.40), 90.1, Vector3.new(-11.5, 6.1, -0.0), "R", Vector3.new(-0.20, -0.98, 0.00)},
            			{0.833, Vector3.new(-129.37, 41.62, 200.40), 95.2, Vector3.new(-11.5, 35.7, -0.0), "J", Vector3.new(-0.17, -0.98, 0.02)},
            			{0.849, Vector3.new(-129.57, 42.18, 200.36), 108.2, Vector3.new(-11.7, 32.4, -2.4), "F", Vector3.new(-0.19, -0.98, 0.08)},
            			{0.899, Vector3.new(-130.21, 43.44, 200.26), 152.5, Vector3.new(-15.1, 23.4, 0.1), "F", Vector3.new(-0.09, -0.96, 0.25)},
            			{0.949, Vector3.new(-130.93, 44.35, 200.46), 175.3, Vector3.new(-13.4, 13.6, 7.0), "F", Vector3.new(0.01, -0.96, 0.26)},
            			{1.000, Vector3.new(-131.54, 44.78, 201.02), 179.7, Vector3.new(-9.9, 3.0, 12.5), "F", Vector3.new(0.03, -0.97, 0.26)},
            			{1.048, Vector3.new(-131.53, 44.68, 200.87), -175.7, Vector3.new(4.6, -6.2, -3.4), "F", Vector3.new(0.04, -0.97, 0.25)},
            			{1.098, Vector3.new(-131.36, 44.11, 200.72), -176.3, Vector3.new(1.2, -16.0, -0.7), "F", Vector3.new(0.04, -0.97, 0.26)},
            			{1.133, Vector3.new(-131.38, 43.35, 200.78), -177.8, Vector3.new(-2.1, -23.4, 3.6), "F", Vector3.new(0.04, -0.97, 0.26)},
            			{1.187, Vector3.new(-131.53, 41.92, 200.88), -176.6, Vector3.new(-3.9, -33.2, 0.9), "F", Vector3.new(0.04, -0.97, 0.26)},
            			{1.216, Vector3.new(-131.73, 41.05, 200.80), 167.5, Vector3.new(-8.7, -2.4, 4.8), "L", Vector3.new(-0.10, -0.95, 0.31)},
            			{1.251, Vector3.new(-132.06, 41.10, 200.46), 94.1, Vector3.new(-8.2, -0.9, -1.1), "R", Vector3.new(-0.21, -0.98, 0.01)},
            			{1.266, Vector3.new(-132.20, 41.71, 200.44), 91.8, Vector3.new(-8.2, 35.7, -1.1), "J", Vector3.new(-0.17, -0.98, 0.00)},
            			{1.283, Vector3.new(-132.30, 42.14, 200.37), 106.2, Vector3.new(-8.8, 33.3, -2.8), "F", Vector3.new(-0.19, -0.98, 0.07)},
            			{1.333, Vector3.new(-132.89, 43.53, 200.22), 155.6, Vector3.new(-13.6, 23.4, -0.8), "F", Vector3.new(-0.08, -0.96, 0.27)},
            			{1.384, Vector3.new(-133.57, 44.44, 200.37), 169.8, Vector3.new(-13.1, 13.6, 6.3), "F", Vector3.new(-0.02, -0.97, 0.26)},
            			{1.433, Vector3.new(-134.18, 44.86, 200.85), 172.2, Vector3.new(-11.7, 3.8, 10.9), "F", Vector3.new(-0.01, -0.97, 0.25)},
            			{1.468, Vector3.new(-134.65, 44.84, 200.96), 176.8, Vector3.new(-16.1, -3.7, -2.9), "F", Vector3.new(-0.01, -0.97, 0.25)},
            			{1.516, Vector3.new(-135.44, 44.39, 200.88), 172.7, Vector3.new(-14.9, -13.5, 1.1), "F", Vector3.new(-0.01, -0.97, 0.25)},
            			{1.566, Vector3.new(-136.17, 43.48, 200.88), 173.3, Vector3.new(-15.0, -21.7, -2.1), "F", Vector3.new(-0.01, -0.97, 0.25)},
            			{1.617, Vector3.new(-136.83, 42.27, 200.90), 174.9, Vector3.new(-14.7, -29.6, -1.4), "F", Vector3.new(-0.01, -0.97, 0.25)},
            			{1.666, Vector3.new(-137.57, 40.94, 200.78), 165.9, Vector3.new(-11.8, 3.8, 4.3), "L", Vector3.new(-0.09, -0.95, 0.29)},
            			{1.702, Vector3.new(-137.91, 41.03, 200.42), 106.5, Vector3.new(-6.1, -0.5, -1.9), "R", Vector3.new(-0.24, -0.97, 0.05)},
            			{1.716, Vector3.new(-137.99, 41.50, 200.40), 100.3, Vector3.new(-6.1, 36.5, -1.9), "J", Vector3.new(-0.17, -0.98, 0.02)},
            			{1.734, Vector3.new(-138.11, 42.07, 200.34), 106.6, Vector3.new(-7.6, 33.3, -3.8), "F", Vector3.new(-0.16, -0.98, 0.06)},
            			{1.783, Vector3.new(-138.71, 43.56, 200.16), 163.4, Vector3.new(-13.1, 22.6, -0.7), "F", Vector3.new(-0.04, -0.97, 0.23)},
            			{1.833, Vector3.new(-139.34, 44.43, 200.32), 175.5, Vector3.new(-12.1, 12.8, 6.4), "F", Vector3.new(0.01, -0.97, 0.22)},
            			{1.884, Vector3.new(-139.87, 44.79, 200.76), 176.4, Vector3.new(-10.9, 3.8, 11.7), "F", Vector3.new(0.01, -0.98, 0.22)},
            			{1.933, Vector3.new(-140.22, 44.72, 200.93), 177.8, Vector3.new(-4.2, -6.0, -2.4), "F", Vector3.new(0.01, -0.98, 0.21)},
            			{1.981, Vector3.new(-140.49, 44.15, 200.95), 179.1, Vector3.new(-5.9, -15.8, 0.8), "F", Vector3.new(0.01, -0.98, 0.21)},
            			{2.017, Vector3.new(-140.72, 43.40, 200.96), 177.6, Vector3.new(-7.5, -23.2, 2.0), "F", Vector3.new(0.01, -0.98, 0.21)},
            			{2.018, Vector3.new(-140.72, 43.40, 200.96), 177.6, Vector3.new(-7.5, -23.2, 2.0), "F", Vector3.new(0.01, -0.98, 0.21)},
            			{2.067, Vector3.new(-140.76, 42.11, 200.95), -177.9, Vector3.new(0.9, -32.2, 1.7), "F", Vector3.new(0.01, -0.98, 0.22)},
            			{2.099, Vector3.new(-140.82, 41.02, 200.65), 156.9, Vector3.new(-1.8, -17.3, 3.3), "L", Vector3.new(-0.12, -0.97, 0.23)},
            			{2.134, Vector3.new(-140.92, 41.03, 200.43), 90.0, Vector3.new(-0.7, -1.5, 0.0), "R", Vector3.new(-0.17, -0.98, -0.00)},
            			{2.150, Vector3.new(-140.93, 41.65, 200.43), 94.8, Vector3.new(-0.7, 35.7, 0.0), "J", Vector3.new(-0.17, -0.98, 0.01)},
            			{2.166, Vector3.new(-140.97, 42.21, 200.38), 111.3, Vector3.new(-3.1, 32.4, 0.2), "F", Vector3.new(-0.19, -0.98, 0.08)},
            			{2.203, Vector3.new(-141.14, 43.17, 200.45), 151.4, Vector3.new(-6.2, 25.9, 3.5), "F", Vector3.new(-0.12, -0.96, 0.25)},
            			{2.250, Vector3.new(-141.42, 44.19, 200.81), -179.6, Vector3.new(-4.2, 16.1, 10.1), "F", Vector3.new(0.00, -0.96, 0.28)},
            			{2.299, Vector3.new(-141.42, 44.59, 200.93), -177.6, Vector3.new(4.6, 1.7, -3.4), "F", Vector3.new(0.01, -0.96, 0.28)},
            			{2.349, Vector3.new(-141.23, 44.41, 200.95), -177.8, Vector3.new(3.2, -8.1, 3.6), "F", Vector3.new(0.01, -0.96, 0.28)},
            			{2.399, Vector3.new(-140.85, 43.84, 200.91), -177.7, Vector3.new(9.3, -16.6, -0.8), "F", Vector3.new(0.01, -0.96, 0.28)},
            			{2.450, Vector3.new(-140.41, 42.63, 200.97), -178.7, Vector3.new(8.4, -26.9, -0.2), "F", Vector3.new(0.01, -0.96, 0.28)},
            			{2.498, Vector3.new(-140.05, 41.02, 200.96), 178.2, Vector3.new(1.3, -36.7, -0.6), "F", Vector3.new(-0.01, -0.96, 0.29)},
            			{2.515, Vector3.new(-140.05, 40.94, 200.84), 168.7, Vector3.new(-0.8, 3.4, 4.1), "L", Vector3.new(-0.08, -0.95, 0.29)},
            			{2.550, Vector3.new(-140.15, 41.01, 200.44), 108.1, Vector3.new(-1.8, -0.6, -0.3), "R", Vector3.new(-0.28, -0.96, 0.09)},
            			{2.566, Vector3.new(-140.18, 41.63, 200.43), 82.7, Vector3.new(-1.8, 35.7, -0.3), "J", Vector3.new(-0.21, -0.98, -0.03)},
            			{2.583, Vector3.new(-140.22, 42.06, 200.43), 82.8, Vector3.new(-3.5, 33.3, -0.5), "F", Vector3.new(-0.18, -0.98, -0.02)},
            			{2.632, Vector3.new(-140.58, 43.45, 200.39), 137.1, Vector3.new(-9.7, 23.4, 1.6), "F", Vector3.new(-0.20, -0.95, 0.24)},
            			{2.682, Vector3.new(-141.07, 44.41, 200.70), 167.6, Vector3.new(-7.7, 12.8, 8.9), "F", Vector3.new(-0.06, -0.95, 0.30)},
            			{2.732, Vector3.new(-141.60, 44.74, 200.79), 169.6, Vector3.new(-15.1, 1.7, -4.3), "F", Vector3.new(-0.06, -0.95, 0.30)},
            			{2.783, Vector3.new(-142.25, 44.56, 200.74), 171.5, Vector3.new(-11.3, -8.1, 1.8), "F", Vector3.new(-0.04, -0.95, 0.30)},
            			{2.832, Vector3.new(-142.71, 43.97, 200.90), 174.2, Vector3.new(-10.8, -16.5, 1.0), "F", Vector3.new(-0.04, -0.95, 0.31)},
            			{2.883, Vector3.new(-143.34, 42.77, 200.88), 173.0, Vector3.new(-11.4, -26.9, 0.5), "F", Vector3.new(-0.04, -0.95, 0.31)},
            			{2.933, Vector3.new(-143.89, 41.16, 200.88), 172.9, Vector3.new(-9.9, -36.6, 0.2), "F", Vector3.new(-0.04, -0.95, 0.31)},
            			{2.966, Vector3.new(-144.15, 40.52, 200.66), 155.7, Vector3.new(-6.2, 10.2, 3.0), "L", Vector3.new(-0.16, -0.93, 0.32)},
            			{3.017, Vector3.new(-144.43, 41.03, 200.44), 98.6, Vector3.new(-2.5, 4.6, -0.0), "R", Vector3.new(-0.23, -0.97, 0.04)},
            			{3.032, Vector3.new(-144.46, 41.51, 200.43), 121.0, Vector3.new(-2.5, 37.3, -0.0), "J", Vector3.new(-0.22, -0.97, 0.13)},
            			{3.050, Vector3.new(-144.54, 42.23, 200.45), 139.6, Vector3.new(-4.9, 33.3, 1.8), "F", Vector3.new(-0.18, -0.96, 0.23)},
            			{3.099, Vector3.new(-144.81, 43.63, 200.72), -179.3, Vector3.new(-4.5, 23.4, 8.4), "F", Vector3.new(0.01, -0.96, 0.29)},
            			{3.150, Vector3.new(-144.82, 44.49, 201.00), -179.4, Vector3.new(5.5, 11.7, -0.0), "F", Vector3.new(0.01, -0.96, 0.28)},
            			{3.200, Vector3.new(-144.42, 44.81, 200.89), -177.9, Vector3.new(6.9, 1.9, -0.2), "F", Vector3.new(0.01, -0.96, 0.28)},
            			{3.249, Vector3.new(-144.09, 44.65, 200.97), -178.8, Vector3.new(9.1, -7.6, -0.7), "F", Vector3.new(0.01, -0.96, 0.28)},
            			{3.298, Vector3.new(-143.61, 44.08, 200.91), -177.4, Vector3.new(9.0, -16.6, 1.0), "F", Vector3.new(0.01, -0.96, 0.28)},
            			{3.349, Vector3.new(-143.16, 42.99, 200.95), -178.0, Vector3.new(9.8, -26.1, -1.1), "F", Vector3.new(0.01, -0.96, 0.28)},
            			{3.400, Vector3.new(-142.96, 41.30, 200.54), 147.5, Vector3.new(-2.0, -33.2, 2.2), "L", Vector3.new(-0.19, -0.95, 0.26)},
            			{3.433, Vector3.new(-143.01, 40.13, 200.39), 98.2, Vector3.new(-0.2, -37.8, 0.0), "R", Vector3.new(-0.23, -0.97, 0.04)},
            			{3.449, Vector3.new(-143.01, 40.75, 200.39), 107.4, Vector3.new(-0.2, 35.7, 0.0), "J", Vector3.new(-0.22, -0.97, 0.07)},
            			{3.468, Vector3.new(-143.04, 41.31, 200.39), 122.6, Vector3.new(-2.5, 32.2, 0.2), "F", Vector3.new(-0.21, -0.97, 0.14)},
            			{3.516, Vector3.new(-143.24, 42.56, 200.53), 173.8, Vector3.new(-4.8, 23.2, 5.8), "F", Vector3.new(-0.02, -0.96, 0.29)},
            			{3.567, Vector3.new(-143.40, 43.49, 200.99), -179.4, Vector3.new(-0.0, 10.8, 5.8), "F", Vector3.new(0.02, -0.96, 0.26)},
            			{3.616, Vector3.new(-143.03, 43.75, 200.88), -175.8, Vector3.new(9.4, 0.7, -1.6), "F", Vector3.new(0.02, -0.96, 0.26)},
            			{3.665, Vector3.new(-142.67, 43.56, 200.94), -176.2, Vector3.new(8.2, -8.0, 1.4), "F", Vector3.new(0.02, -0.96, 0.26)},
            			{3.717, Vector3.new(-142.07, 42.82, 200.92), -175.6, Vector3.new(11.2, -18.5, 0.3), "F", Vector3.new(0.02, -0.96, 0.27)},
            			{3.766, Vector3.new(-141.54, 41.63, 200.93), -175.7, Vector3.new(10.0, -28.2, 0.4), "F", Vector3.new(0.02, -0.96, 0.27)},
            			{3.816, Vector3.new(-141.16, 40.11, 200.82), 169.9, Vector3.new(3.0, -37.2, -1.3), "F", Vector3.new(-0.06, -0.95, 0.30)},
            			{3.832, Vector3.new(-141.15, 40.29, 200.53), 144.6, Vector3.new(-0.5, 21.3, 1.5), "L", Vector3.new(-0.20, -0.95, 0.25)},
            			{3.866, Vector3.new(-141.17, 40.88, 200.41), 80.9, Vector3.new(-0.0, 12.1, 0.0), "R", Vector3.new(-0.23, -0.97, -0.03)},
            			{3.882, Vector3.new(-141.17, 41.34, 200.41), 82.5, Vector3.new(-0.0, 36.5, 0.0), "J", Vector3.new(-0.20, -0.98, -0.03)},
            			{3.899, Vector3.new(-141.21, 42.05, 200.40), 96.7, Vector3.new(-3.0, 32.4, -0.4), "F", Vector3.new(-0.21, -0.98, 0.03)},
            			{3.949, Vector3.new(-141.48, 43.31, 200.44), 158.7, Vector3.new(-7.0, 23.4, 3.6), "F", Vector3.new(-0.09, -0.96, 0.27)},
            			{4.000, Vector3.new(-141.79, 44.27, 200.85), 177.2, Vector3.new(-4.2, 12.8, 10.8), "F", Vector3.new(-0.01, -0.97, 0.26)},
            			{4.050, Vector3.new(-141.93, 44.48, 200.95), 179.4, Vector3.new(-1.9, -1.8, -1.5), "F", Vector3.new(-0.00, -0.97, 0.26)},
            			{4.099, Vector3.new(-142.01, 44.17, 201.00), -179.9, Vector3.new(0.0, -10.5, -0.6), "F", Vector3.new(-0.00, -0.97, 0.26)},
            			{4.149, Vector3.new(-142.15, 43.39, 201.00), 179.9, Vector3.new(-4.0, -20.1, 0.6), "F", Vector3.new(-0.00, -0.97, 0.26)},
            			{4.200, Vector3.new(-142.35, 41.99, 200.99), 179.8, Vector3.new(-2.2, -30.7, -0.0), "F", Vector3.new(-0.00, -0.97, 0.26)},
            			{4.233, Vector3.new(-142.47, 41.05, 200.83), 169.4, Vector3.new(-2.3, -7.4, 4.2), "L", Vector3.new(-0.07, -0.96, 0.28)},
            			{4.267, Vector3.new(-142.63, 41.10, 200.43), 112.7, Vector3.new(-4.9, 1.8, -0.1), "R", Vector3.new(-0.27, -0.96, 0.11)},
            			{4.284, Vector3.new(-142.71, 41.72, 200.42), 88.0, Vector3.new(-4.9, 35.7, -0.1), "J", Vector3.new(-0.23, -0.97, -0.01)},
            			{4.299, Vector3.new(-142.79, 42.14, 200.42), 89.1, Vector3.new(-6.6, 33.3, -0.3), "F", Vector3.new(-0.19, -0.98, -0.00)},
            			{4.349, Vector3.new(-143.33, 43.63, 200.46), 152.0, Vector3.new(-11.3, 22.6, 3.8), "F", Vector3.new(-0.11, -0.96, 0.24)},
            			{4.398, Vector3.new(-143.76, 44.45, 200.76), -171.4, Vector3.new(-7.3, 13.6, 8.7), "F", Vector3.new(0.04, -0.97, 0.26)},
            			{4.449, Vector3.new(-143.66, 44.81, 200.82), -171.6, Vector3.new(7.6, 1.5, -3.4), "F", Vector3.new(0.04, -0.97, 0.26)},
            			{4.498, Vector3.new(-143.36, 44.65, 200.83), -172.8, Vector3.new(5.8, -7.5, 2.9), "F", Vector3.new(0.03, -0.97, 0.26)},
            			{4.549, Vector3.new(-142.89, 43.96, 200.83), -173.0, Vector3.new(10.2, -17.6, -2.6), "F", Vector3.new(0.03, -0.97, 0.26)},
            			{4.599, Vector3.new(-142.49, 42.93, 200.86), -172.8, Vector3.new(7.5, -26.6, 3.4), "F", Vector3.new(0.03, -0.97, 0.26)},
            			{4.649, Vector3.new(-142.06, 41.20, 200.95), -180.0, Vector3.new(6.9, -36.7, 3.1), "F", Vector3.new(-0.00, -0.96, 0.27)},
            			{4.667, Vector3.new(-142.01, 40.96, 200.77), 164.9, Vector3.new(1.4, 0.5, 4.2), "L", Vector3.new(-0.10, -0.96, 0.25)},
            		}
            	},
            	{
            		num = 15,
            		id = "Motion15",
            		displayName = "الحركة الخامسة عشر",
            		refAnchorPos = Vector3.new(-33.85, 23.15, 69.63),
            		refStandPos = Vector3.new(-34.08, 19.46, 81.50),
            		standRadiusXZ = 1.85,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = true,
            		matchPart = MatchAnchorPart15,
            		frames = {
            			{0.000, Vector3.new(-34.08, 22.42, 81.50), -87.1, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(0.48, -0.88, -0.02)},
            			{0.035, Vector3.new(-34.08, 22.42, 81.50), -87.1, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(0.48, -0.88, -0.02)},
            			{0.067, Vector3.new(-33.74, 22.42, 81.48), -87.1, Vector3.new(16.5, 0.1, -0.8), "R", Vector3.new(0.48, -0.88, -0.02)},
            			{0.116, Vector3.new(-33.09, 22.35, 81.92), -87.1, Vector3.new(12.3, -5.3, 11.1), "R", Vector3.new(0.48, -0.88, -0.02)},
            			{0.150, Vector3.new(-32.67, 22.22, 82.29), -87.1, Vector3.new(12.3, -3.6, 11.1), "R", Vector3.new(0.48, -0.88, -0.02)},
            			{0.170, Vector3.new(-32.47, 22.21, 82.48), -87.1, Vector3.new(12.3, -0.1, 11.1), "R", Vector3.new(0.48, -0.88, -0.02)},
            			{0.186, Vector3.new(-32.26, 22.82, 82.66), -87.1, Vector3.new(12.3, 35.7, 11.1), "J", Vector3.new(0.48, -0.88, -0.02)},
            			{0.203, Vector3.new(-32.05, 23.38, 82.85), -91.2, Vector3.new(12.6, 32.4, 11.4), "F", Vector3.new(0.48, -0.88, -0.03)},
            			{0.250, Vector3.new(-31.42, 24.74, 83.42), -91.9, Vector3.new(12.8, 22.6, 11.2), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.268, Vector3.new(-31.21, 25.08, 83.61), -91.4, Vector3.new(12.9, 19.4, 11.1), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.316, Vector3.new(-30.56, 25.78, 84.15), -91.2, Vector3.new(13.0, 9.5, 11.0), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.365, Vector3.new(-29.96, 26.00, 84.66), -89.7, Vector3.new(13.0, 0.6, 11.0), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.416, Vector3.new(-29.26, 25.72, 85.25), -91.2, Vector3.new(13.0, -10.1, 11.0), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.451, Vector3.new(-28.82, 25.26, 85.62), -91.2, Vector3.new(13.0, -16.6, 11.0), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.499, Vector3.new(-28.68, 26.79, 85.74), -91.2, Vector3.new(5.5, 26.2, 4.6), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.550, Vector3.new(-28.26, 27.84, 86.10), -91.2, Vector3.new(10.9, 16.4, 9.2), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.599, Vector3.new(-27.62, 28.39, 86.63), -91.2, Vector3.new(13.0, 6.6, 11.0), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.649, Vector3.new(-26.97, 28.45, 87.18), -91.2, Vector3.new(13.0, -3.2, 11.0), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.702, Vector3.new(-26.32, 28.03, 87.73), -91.1, Vector3.new(13.0, -13.0, 11.0), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.750, Vector3.new(-25.67, 27.11, 88.28), -91.1, Vector3.new(13.0, -22.9, 11.0), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.800, Vector3.new(-25.02, 25.70, 88.82), -91.1, Vector3.new(13.0, -32.7, 11.0), "F", Vector3.new(0.48, -0.88, -0.04)},
            			{0.850, Vector3.new(-24.61, 23.87, 89.35), -90.9, Vector3.new(-0.9, -37.5, 10.2), "F", Vector3.new(0.49, -0.87, -0.02)},
            			{0.867, Vector3.new(-24.73, 23.23, 89.52), -97.5, Vector3.new(5.6, -38.2, 10.8), "L", Vector3.new(0.49, -0.87, 0.10)},
            			{0.900, Vector3.new(-25.20, 22.95, 89.88), -160.9, Vector3.new(-2.2, -3.3, 7.9), "R", Vector3.new(0.08, -0.95, 0.31)},
            			{0.917, Vector3.new(-25.24, 23.57, 90.01), -167.9, Vector3.new(-2.2, 35.7, 7.9), "J", Vector3.new(0.04, -0.97, 0.23)},
            			{0.934, Vector3.new(-25.29, 24.13, 90.16), -161.8, Vector3.new(-4.0, 32.4, 9.4), "F", Vector3.new(0.10, -0.96, 0.25)},
            			{0.970, Vector3.new(-25.44, 25.09, 90.56), -137.3, Vector3.new(-3.7, 25.9, 13.7), "F", Vector3.new(0.26, -0.94, 0.21)},
            			{1.015, Vector3.new(-25.45, 26.12, 91.30), -99.1, Vector3.new(3.1, 16.1, 15.0), "F", Vector3.new(0.37, -0.93, 0.01)},
            			{1.068, Vector3.new(-25.12, 26.66, 91.98), -59.6, Vector3.new(9.2, 6.3, 11.5), "F", Vector3.new(0.31, -0.92, -0.24)},
            			{1.116, Vector3.new(-24.55, 26.70, 92.39), -32.2, Vector3.new(12.8, -3.5, 5.4), "F", Vector3.new(0.18, -0.91, -0.38)},
            			{1.168, Vector3.new(-23.87, 26.26, 92.48), -17.7, Vector3.new(14.1, -13.3, -1.6), "F", Vector3.new(0.08, -0.90, -0.42)},
            			{1.217, Vector3.new(-23.18, 25.33, 92.21), -5.1, Vector3.new(13.4, -23.2, -8.7), "F", Vector3.new(-0.01, -0.90, -0.43)},
            			{1.266, Vector3.new(-22.76, 23.92, 92.21), 7.8, Vector3.new(5.1, -32.4, 0.4), "F", Vector3.new(-0.11, -0.90, -0.42)},
            			{1.284, Vector3.new(-22.68, 23.35, 92.27), 10.3, Vector3.new(5.6, -35.7, 1.2), "F", Vector3.new(-0.13, -0.90, -0.42)},
            			{1.333, Vector3.new(-22.49, 21.31, 92.22), -13.9, Vector3.new(2.4, -44.9, -3.9), "F", Vector3.new(0.15, -0.87, -0.47)},
            			{1.350, Vector3.new(-22.44, 21.70, 92.60), -54.6, Vector3.new(3.7, 37.2, -0.2), "L", Vector3.new(0.40, -0.88, -0.26)},
            			{1.384, Vector3.new(-22.33, 22.82, 92.54), -85.1, Vector3.new(1.9, 30.7, -1.2), "R", Vector3.new(0.33, -0.94, -0.03)},
            			{1.385, Vector3.new(-22.33, 22.82, 92.54), -85.1, Vector3.new(1.9, 30.7, -1.2), "R", Vector3.new(0.33, -0.94, -0.03)},
            			{1.399, Vector3.new(-22.30, 23.43, 92.52), -68.0, Vector3.new(1.9, 35.7, -1.2), "J", Vector3.new(0.32, -0.94, -0.13)},
            			{1.416, Vector3.new(-22.29, 23.98, 92.59), -50.1, Vector3.new(0.1, 32.0, 0.0), "F", Vector3.new(0.28, -0.93, -0.23)},
            			{1.466, Vector3.new(-22.29, 25.32, 92.59), -10.1, Vector3.new(0.0, 22.2, 0.0), "F", Vector3.new(0.07, -0.92, -0.38)},
            			{1.517, Vector3.new(-22.29, 26.16, 92.59), -6.1, Vector3.new(0.0, 12.3, 0.0), "F", Vector3.new(0.04, -0.92, -0.38)},
            			{1.535, Vector3.new(-22.29, 26.33, 92.59), -5.7, Vector3.new(0.0, 9.1, 0.0), "F", Vector3.new(0.04, -0.92, -0.38)},
            			{1.583, Vector3.new(-22.27, 26.52, 92.40), -4.6, Vector3.new(0.6, -0.7, -7.1), "F", Vector3.new(0.03, -0.92, -0.38)},
            			{1.618, Vector3.new(-22.24, 26.37, 92.07), -3.9, Vector3.new(0.9, -7.3, -11.9), "F", Vector3.new(0.03, -0.92, -0.38)},
            			{1.666, Vector3.new(-21.65, 25.87, 92.14), -8.2, Vector3.new(17.5, -13.9, 4.0), "F", Vector3.new(0.02, -0.92, -0.38)},
            			{1.716, Vector3.new(-20.83, 24.91, 92.15), -9.4, Vector3.new(15.4, -23.7, -2.9), "F", Vector3.new(0.02, -0.92, -0.38)},
            			{1.717, Vector3.new(-20.83, 24.91, 92.15), -9.4, Vector3.new(15.4, -23.7, -2.9), "F", Vector3.new(0.02, -0.92, -0.38)},
            			{1.766, Vector3.new(-20.09, 23.47, 92.08), -3.9, Vector3.new(15.3, -32.9, 0.2), "F", Vector3.new(0.04, -0.92, -0.39)},
            			{1.784, Vector3.new(-19.80, 22.89, 92.24), -12.3, Vector3.new(16.7, -36.2, 2.9), "F", Vector3.new(0.10, -0.91, -0.40)},
            			{1.800, Vector3.new(-19.65, 22.85, 92.46), -33.0, Vector3.new(4.7, 6.3, 0.8), "L", Vector3.new(0.24, -0.90, -0.36)},
            			{1.834, Vector3.new(-19.58, 22.93, 92.47), -78.3, Vector3.new(0.2, -0.3, 0.0), "R", Vector3.new(0.37, -0.92, -0.08)},
            			{1.849, Vector3.new(-19.58, 23.55, 92.47), -75.4, Vector3.new(0.2, 35.7, 0.0), "J", Vector3.new(0.33, -0.94, -0.09)},
            			{1.866, Vector3.new(-19.58, 24.11, 92.47), -60.6, Vector3.new(0.0, 32.4, 0.0), "F", Vector3.new(0.30, -0.94, -0.17)},
            			{1.915, Vector3.new(-19.57, 25.47, 92.47), 3.0, Vector3.new(0.0, 22.6, 0.0), "F", Vector3.new(-0.02, -0.92, -0.38)},
            			{1.951, Vector3.new(-19.57, 26.10, 92.47), 10.7, Vector3.new(0.0, 16.1, 0.0), "F", Vector3.new(-0.07, -0.92, -0.37)},
            			{1.983, Vector3.new(-19.59, 26.51, 92.39), 8.2, Vector3.new(-0.8, 9.5, -4.7), "F", Vector3.new(-0.05, -0.92, -0.38)},
            			{2.033, Vector3.new(-19.80, 26.72, 92.07), 13.3, Vector3.new(-7.3, -0.3, -7.6), "F", Vector3.new(-0.05, -0.92, -0.38)},
            			{2.082, Vector3.new(-20.11, 26.49, 92.06), 13.5, Vector3.new(-6.2, -8.8, 2.3), "F", Vector3.new(-0.05, -0.92, -0.38)},
            			{2.133, Vector3.new(-20.53, 25.79, 92.11), 12.3, Vector3.new(-11.7, -17.7, 5.0), "F", Vector3.new(-0.05, -0.92, -0.38)},
            			{2.133, Vector3.new(-20.53, 25.79, 92.11), 12.3, Vector3.new(-11.7, -17.7, 5.0), "F", Vector3.new(-0.05, -0.92, -0.38)},
            			{2.183, Vector3.new(-21.04, 24.64, 92.19), 7.3, Vector3.new(-8.9, -27.5, -1.5), "F", Vector3.new(-0.05, -0.92, -0.38)},
            			{2.234, Vector3.new(-21.26, 23.12, 92.36), -23.9, Vector3.new(0.5, -16.8, -4.0), "L", Vector3.new(0.21, -0.90, -0.37)},
            			{2.251, Vector3.new(-21.22, 23.10, 92.58), -63.9, Vector3.new(3.3, 1.2, 0.0), "L", Vector3.new(0.36, -0.92, -0.17)},
            			{2.284, Vector3.new(-21.13, 22.99, 92.58), -69.2, Vector3.new(0.3, -6.2, 0.1), "R", Vector3.new(0.32, -0.94, -0.12)},
            			{2.300, Vector3.new(-21.13, 23.61, 92.61), -52.7, Vector3.new(0.3, 36.5, 0.1), "J", Vector3.new(0.28, -0.93, -0.22)},
            			{2.317, Vector3.new(-21.13, 24.19, 92.61), -35.1, Vector3.new(0.0, 33.3, 0.0), "F", Vector3.new(0.22, -0.93, -0.31)},
            			{2.367, Vector3.new(-21.13, 25.58, 92.61), -1.3, Vector3.new(0.0, 23.4, 0.0), "F", Vector3.new(0.01, -0.92, -0.39)},
            			{2.417, Vector3.new(-21.13, 26.49, 92.61), -0.7, Vector3.new(0.0, 13.6, 0.0), "F", Vector3.new(0.00, -0.92, -0.39)},
            			{2.417, Vector3.new(-21.13, 26.49, 92.61), -0.7, Vector3.new(0.0, 13.6, 0.0), "F", Vector3.new(0.00, -0.92, -0.39)},
            			{2.466, Vector3.new(-21.12, 26.91, 92.41), 0.2, Vector3.new(0.1, 3.8, -7.1), "F", Vector3.new(-0.00, -0.92, -0.38)},
            			{2.516, Vector3.new(-21.14, 26.86, 91.98), -0.6, Vector3.new(0.0, -3.1, -1.7), "F", Vector3.new(-0.01, -0.92, -0.38)},
            			{2.532, Vector3.new(-21.19, 26.80, 92.01), 2.0, Vector3.new(-5.5, -5.2, 2.6), "F", Vector3.new(-0.01, -0.93, -0.38)},
            			{2.583, Vector3.new(-21.51, 26.21, 92.17), 2.2, Vector3.new(-2.8, -15.9, 1.4), "F", Vector3.new(-0.01, -0.93, -0.38)},
            			{2.633, Vector3.new(-21.53, 25.15, 92.19), 0.3, Vector3.new(-0.0, -25.7, 0.0), "F", Vector3.new(-0.00, -0.92, -0.39)},
            			{2.684, Vector3.new(-21.49, 23.60, 92.59), -50.8, Vector3.new(0.0, -35.2, 0.4), "L", Vector3.new(0.33, -0.90, -0.28)},
            			{2.702, Vector3.new(-21.49, 22.98, 92.60), -76.6, Vector3.new(0.0, -38.5, 0.0), "L", Vector3.new(0.35, -0.93, -0.09)},
            			{2.719, Vector3.new(-21.49, 22.31, 92.61), -72.2, Vector3.new(0.0, -41.8, 0.0), "R", Vector3.new(0.31, -0.95, -0.10)},
            			{2.734, Vector3.new(-21.49, 22.92, 92.61), -58.0, Vector3.new(0.0, 35.7, 0.0), "J", Vector3.new(0.28, -0.94, -0.18)},
            			{2.750, Vector3.new(-21.47, 23.48, 92.59), -44.2, Vector3.new(2.0, 32.4, -1.3), "F", Vector3.new(0.23, -0.94, -0.25)},
            			{2.784, Vector3.new(-21.36, 24.44, 92.48), -9.9, Vector3.new(4.1, 25.9, -5.4), "F", Vector3.new(0.05, -0.93, -0.36)},
            			{2.833, Vector3.new(-21.27, 25.47, 92.36), 6.5, Vector3.new(0.1, 16.1, -0.1), "F", Vector3.new(-0.04, -0.93, -0.36)},
            			{2.959, Vector3.new(-21.27, 26.10, 92.36), 7.0, Vector3.new(0.0, -0.3, -0.0), "F", Vector3.new(-0.04, -0.93, -0.36)},
            			{2.960, Vector3.new(-21.27, 26.10, 92.36), 7.0, Vector3.new(0.0, -0.3, -0.0), "F", Vector3.new(-0.04, -0.93, -0.36)},
            			{2.984, Vector3.new(-21.28, 25.97, 92.27), 8.2, Vector3.new(-0.6, -6.8, -4.7), "F", Vector3.new(-0.05, -0.93, -0.36)},
            			{3.033, Vector3.new(-21.29, 25.43, 92.20), 8.2, Vector3.new(-0.0, -15.8, -0.0), "F", Vector3.new(-0.05, -0.93, -0.36)},
            			{3.082, Vector3.new(-21.29, 24.37, 92.20), 6.7, Vector3.new(-0.0, -25.6, -0.0), "F", Vector3.new(-0.04, -0.93, -0.37)},
            			{3.101, Vector3.new(-21.29, 23.79, 92.20), 1.5, Vector3.new(-0.0, -29.7, -0.0), "F", Vector3.new(-0.01, -0.92, -0.39)},
            			{3.134, Vector3.new(-21.20, 23.03, 92.50), -38.7, Vector3.new(3.6, -0.2, -1.6), "L", Vector3.new(0.29, -0.90, -0.32)},
            			{3.168, Vector3.new(-21.14, 22.92, 92.57), -75.0, Vector3.new(0.2, -6.0, 0.0), "R", Vector3.new(0.34, -0.94, -0.09)},
            			{3.187, Vector3.new(-21.14, 23.54, 92.63), -64.3, Vector3.new(0.2, 35.7, 0.0), "J", Vector3.new(0.30, -0.94, -0.15)},
            			{3.202, Vector3.new(-21.11, 24.10, 92.61), -47.1, Vector3.new(2.3, 32.4, -1.0), "F", Vector3.new(0.25, -0.94, -0.25)},
            			{3.203, Vector3.new(-21.11, 24.10, 92.61), -47.1, Vector3.new(2.3, 32.4, -1.0), "F", Vector3.new(0.25, -0.94, -0.25)},
            			{3.250, Vector3.new(-21.10, 25.46, 92.61), -6.5, Vector3.new(0.0, 22.6, -0.0), "F", Vector3.new(0.04, -0.93, -0.37)},
            			{3.299, Vector3.new(-21.10, 26.27, 92.61), -0.9, Vector3.new(0.0, 13.6, -0.0), "F", Vector3.new(0.01, -0.93, -0.37)},
            			{3.318, Vector3.new(-21.10, 26.50, 92.61), 0.2, Vector3.new(0.0, 9.5, -0.0), "F", Vector3.new(-0.00, -0.93, -0.37)},
            			{3.367, Vector3.new(-21.10, 26.71, 92.41), 3.9, Vector3.new(-0.3, -0.3, -7.1), "F", Vector3.new(-0.03, -0.93, -0.37)},
            			{3.415, Vector3.new(-21.15, 26.50, 92.02), 1.2, Vector3.new(-2.5, -7.5, -5.1), "F", Vector3.new(-0.03, -0.93, -0.37)},
            			{3.416, Vector3.new(-21.15, 26.50, 92.02), 1.2, Vector3.new(-2.5, -7.5, -5.1), "F", Vector3.new(-0.03, -0.93, -0.37)},
            			{3.466, Vector3.new(-21.65, 25.87, 92.19), 5.4, Vector3.new(-10.4, -17.0, 3.7), "F", Vector3.new(-0.03, -0.93, -0.37)},
            			{3.501, Vector3.new(-21.94, 25.08, 92.29), 5.6, Vector3.new(-5.4, -24.4, 1.9), "F", Vector3.new(-0.04, -0.93, -0.37)},
            			{3.549, Vector3.new(-22.17, 23.59, 92.20), 3.7, Vector3.new(-4.0, -34.2, -5.1), "F", Vector3.new(-0.02, -0.92, -0.38)},
            			{3.585, Vector3.new(-22.22, 22.93, 92.23), -16.6, Vector3.new(2.1, 3.7, -5.5), "L", Vector3.new(0.18, -0.90, -0.39)},
            			{3.634, Vector3.new(-22.02, 22.97, 92.57), -70.2, Vector3.new(2.3, -3.3, 0.0), "R", Vector3.new(0.31, -0.94, -0.12)},
            			{3.635, Vector3.new(-22.02, 22.97, 92.57), -70.2, Vector3.new(2.3, -3.3, 0.0), "R", Vector3.new(0.31, -0.94, -0.12)},
            			{3.650, Vector3.new(-21.98, 23.58, 92.60), -52.2, Vector3.new(2.3, 35.7, 0.0), "J", Vector3.new(0.28, -0.94, -0.22)},
            			{3.667, Vector3.new(-21.97, 24.15, 92.60), -33.9, Vector3.new(0.2, 32.4, 0.0), "F", Vector3.new(0.20, -0.93, -0.30)},
            			{3.716, Vector3.new(-21.97, 25.50, 92.60), -3.6, Vector3.new(0.0, 22.6, 0.0), "F", Vector3.new(0.02, -0.92, -0.38)},
            			{3.765, Vector3.new(-21.97, 26.37, 92.60), -0.4, Vector3.new(0.0, 12.8, 0.0), "F", Vector3.new(0.00, -0.92, -0.38)},
            			{3.800, Vector3.new(-21.97, 26.67, 92.60), 1.0, Vector3.new(0.0, 6.3, 0.0), "F", Vector3.new(-0.01, -0.93, -0.38)},
            			{3.850, Vector3.new(-21.97, 26.72, 92.41), 4.1, Vector3.new(-0.3, -3.5, -7.1), "F", Vector3.new(-0.03, -0.92, -0.38)},
            			{3.899, Vector3.new(-22.04, 26.31, 92.00), 0.2, Vector3.new(-4.6, -11.3, -2.8), "F", Vector3.new(-0.03, -0.92, -0.38)},
            			{3.949, Vector3.new(-22.58, 25.39, 92.15), 4.9, Vector3.new(-9.5, -21.9, 0.4), "F", Vector3.new(-0.03, -0.92, -0.38)},
            			{3.999, Vector3.new(-22.95, 24.16, 92.04), 1.8, Vector3.new(-8.5, -30.3, -2.1), "F", Vector3.new(-0.02, -0.92, -0.39)},
            			{4.034, Vector3.new(-23.07, 23.13, 92.14), -8.2, Vector3.new(-0.5, -17.4, -5.9), "L", Vector3.new(0.10, -0.91, -0.41)},
            			{4.067, Vector3.new(-22.97, 23.10, 92.55), -76.5, Vector3.new(1.9, -1.7, 0.9), "R", Vector3.new(0.45, -0.89, -0.10)},
            			{4.084, Vector3.new(-22.94, 23.71, 92.65), -111.7, Vector3.new(1.9, 35.7, 0.9), "J", Vector3.new(0.41, -0.90, 0.17)},
            			{4.100, Vector3.new(-22.88, 24.27, 92.67), -132.2, Vector3.new(4.1, 32.4, 1.8), "F", Vector3.new(0.30, -0.91, 0.29)},
            			{4.149, Vector3.new(-22.59, 25.63, 92.93), -155.2, Vector3.new(6.8, 22.6, 8.3), "F", Vector3.new(0.20, -0.87, 0.45)},
            			{4.200, Vector3.new(-22.24, 26.54, 93.60), -163.3, Vector3.new(5.6, 12.0, 15.8), "F", Vector3.new(0.16, -0.82, 0.55)},
            			{4.249, Vector3.new(-22.03, 26.87, 94.35), -168.0, Vector3.new(3.9, 3.0, 16.5), "F", Vector3.new(0.13, -0.77, 0.62)},
            			{4.267, Vector3.new(-21.96, 26.88, 94.70), -169.2, Vector3.new(3.5, -1.1, 16.6), "F", Vector3.new(0.12, -0.76, 0.64)},
            			{4.316, Vector3.new(-21.83, 26.61, 95.46), -172.4, Vector3.new(2.5, -10.1, 16.8), "F", Vector3.new(0.09, -0.73, 0.68)},
            			{4.366, Vector3.new(-21.73, 25.84, 96.31), -175.6, Vector3.new(1.7, -19.9, 16.9), "F", Vector3.new(0.05, -0.70, 0.71)},
            			{4.417, Vector3.new(-21.69, 24.45, 97.23), -179.6, Vector3.new(0.2, -30.5, 17.0), "F", Vector3.new(0.00, -0.69, 0.72)},
            			{4.466, Vector3.new(-21.68, 22.83, 98.01), -178.9, Vector3.new(0.3, -39.5, 17.0), "F", Vector3.new(0.01, -0.68, 0.73)},
            			{4.482, Vector3.new(-21.68, 22.13, 98.29), -178.9, Vector3.new(0.3, -42.8, 17.0), "F", Vector3.new(0.01, -0.68, 0.73)},
            			{4.533, Vector3.new(-21.67, 23.77, 98.52), -178.9, Vector3.new(0.1, 25.4, 7.7), "F", Vector3.new(0.01, -0.68, 0.73)},
            			{4.551, Vector3.new(-21.67, 24.07, 98.63), -178.9, Vector3.new(0.2, 22.9, 9.5), "F", Vector3.new(0.01, -0.68, 0.73)},
            			{4.599, Vector3.new(-21.66, 24.95, 99.30), -178.8, Vector3.new(0.3, 13.1, 16.7), "F", Vector3.new(0.02, -0.68, 0.73)},
            			{4.649, Vector3.new(-21.64, 25.34, 100.15), -178.6, Vector3.new(0.4, 3.3, 17.0), "F", Vector3.new(0.02, -0.68, 0.73)},
            			{4.700, Vector3.new(-21.62, 25.24, 101.00), -178.3, Vector3.new(0.5, -6.5, 17.0), "F", Vector3.new(0.02, -0.69, 0.73)},
            			{4.750, Vector3.new(-21.59, 24.65, 101.85), -178.1, Vector3.new(0.5, -16.3, 17.0), "F", Vector3.new(0.02, -0.69, 0.72)},
            			{4.798, Vector3.new(-21.56, 23.57, 102.70), -177.8, Vector3.new(0.6, -26.1, 17.0), "F", Vector3.new(0.03, -0.69, 0.72)},
            			{4.817, Vector3.new(-21.55, 23.67, 102.87), -177.7, Vector3.new(0.3, 11.1, 6.8), "C", Vector3.new(0.03, -0.69, 0.72)},
            			{4.867, Vector3.new(-21.55, 24.53, 103.01), -177.4, Vector3.new(0.5, 29.1, 10.2), "R", Vector3.new(0.03, -0.70, 0.72)},
            			{4.917, Vector3.new(-21.52, 25.59, 103.69), -177.1, Vector3.new(0.7, 13.4, 14.6), "R", Vector3.new(0.04, -0.70, 0.71)},
            			{4.967, Vector3.new(-21.46, 25.94, 104.03), -179.1, Vector3.new(1.3, 4.7, 4.9), "R", Vector3.new(0.04, -0.71, 0.70)},
            			{4.967, Vector3.new(-21.46, 25.94, 104.03), -179.1, Vector3.new(1.3, 4.7, 4.9), "R", Vector3.new(0.04, -0.71, 0.70)},
            			{5.019, Vector3.new(-21.45, 26.08, 104.00), -176.9, Vector3.new(0.0, 1.2, 0.0), "R", Vector3.new(0.04, -0.71, 0.70)},
            			{5.066, Vector3.new(-21.45, 26.10, 104.00), -177.1, Vector3.new(0.0, 0.2, -0.0), "R", Vector3.new(0.03, -0.72, 0.69)},
            			{5.117, Vector3.new(-21.45, 26.11, 104.00), -177.3, Vector3.new(-0.0, 0.0, -0.0), "R", Vector3.new(0.03, -0.73, 0.68)},
            		}
            	},
            	{
            		num = 16,
            		id = "Motion16",
            		displayName = "الحركة السادسة عشر",
            		refAnchorPos = Vector3.new(12.11, 14.70, 72.43),
            		refStandPos = Vector3.new(-5.10, 16.20, 63.19),
            		standRadiusXZ = 1.85,
            		stopVelocityAtEnd = true,
            		useRealDoubleJump = true,
            		allowXCancel = true,
            		matchPart = MatchAnchorPart16,
            		frames = {
            			{0.000, Vector3.new(-5.10, 19.20, 63.19), 99.9, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.50, -0.86, 0.09)},
            			{0.019, Vector3.new(-5.10, 19.20, 63.19), 100.8, Vector3.new(0.0, 0.0, 0.0), "R", Vector3.new(-0.49, -0.86, 0.09)},
            			{0.055, Vector3.new(-5.49, 19.20, 63.27), 103.3, Vector3.new(-16.5, 0.0, 3.5), "R", Vector3.new(-0.48, -0.87, 0.11)},
            			{0.087, Vector3.new(-5.98, 19.20, 63.06), 104.6, Vector3.new(-14.6, 0.0, -8.7), "R", Vector3.new(-0.47, -0.87, 0.12)},
            			{0.133, Vector3.new(-6.72, 19.20, 62.64), 106.0, Vector3.new(-14.8, -0.0, -8.3), "R", Vector3.new(-0.46, -0.88, 0.13)},
            			{0.183, Vector3.new(-7.46, 19.20, 62.23), 106.5, Vector3.new(-14.9, -0.0, -8.2), "R", Vector3.new(-0.45, -0.88, 0.13)},
            			{0.234, Vector3.new(-8.21, 19.20, 61.82), 106.7, Vector3.new(-15.0, 0.0, -8.1), "R", Vector3.new(-0.45, -0.88, 0.14)},
            			{0.285, Vector3.new(-8.96, 18.93, 61.42), 106.1, Vector3.new(-15.0, -9.8, -8.1), "R", Vector3.new(-0.44, -0.89, 0.13)},
            			{0.302, Vector3.new(-9.21, 18.74, 61.29), 104.9, Vector3.new(-15.0, -13.1, -8.1), "R", Vector3.new(-0.44, -0.89, 0.12)},
            			{0.321, Vector3.new(-9.46, 19.35, 61.15), 103.4, Vector3.new(-15.0, 35.7, -8.1), "J", Vector3.new(-0.43, -0.90, 0.10)},
            			{0.334, Vector3.new(-9.70, 19.91, 61.01), 98.2, Vector3.new(-14.5, 32.4, -8.9), "F", Vector3.new(-0.43, -0.90, 0.09)},
            			{0.384, Vector3.new(-10.41, 21.27, 60.54), 95.6, Vector3.new(-14.2, 22.6, -9.4), "F", Vector3.new(-0.42, -0.90, 0.09)},
            			{0.434, Vector3.new(-11.12, 22.14, 60.07), 95.7, Vector3.new(-14.2, 12.8, -9.3), "F", Vector3.new(-0.42, -0.90, 0.09)},
            			{0.484, Vector3.new(-11.84, 22.51, 59.61), 96.3, Vector3.new(-14.3, 3.0, -9.2), "F", Vector3.new(-0.42, -0.90, 0.09)},
            			{0.534, Vector3.new(-12.52, 22.40, 59.17), 95.3, Vector3.new(-9.1, -6.2, -5.7), "F", Vector3.new(-0.42, -0.90, 0.09)},
            			{0.584, Vector3.new(-12.35, 21.83, 59.13), 75.3, Vector3.new(6.8, -15.5, -7.2), "F", Vector3.new(-0.44, -0.89, -0.10)},
            			{0.600, Vector3.new(-12.06, 22.18, 58.96), 47.2, Vector3.new(-0.8, 27.6, -11.3), "L", Vector3.new(-0.30, -0.92, -0.27)},
            			{0.636, Vector3.new(-11.99, 22.94, 58.60), 18.2, Vector3.new(-0.3, 19.9, -9.2), "R", Vector3.new(-0.08, -0.97, -0.23)},
            			{0.637, Vector3.new(-11.99, 22.94, 58.60), 18.2, Vector3.new(-0.3, 19.9, -9.2), "R", Vector3.new(-0.08, -0.97, -0.23)},
            			{0.653, Vector3.new(-11.99, 23.41, 58.49), 28.1, Vector3.new(-0.3, 36.5, -9.2), "J", Vector3.new(-0.12, -0.97, -0.22)},
            			{0.668, Vector3.new(-12.03, 24.12, 58.27), 41.5, Vector3.new(-2.7, 32.4, -11.0), "F", Vector3.new(-0.18, -0.97, -0.19)},
            			{0.684, Vector3.new(-12.09, 24.63, 58.08), 53.8, Vector3.new(-5.0, 29.2, -11.4), "F", Vector3.new(-0.22, -0.96, -0.15)},
            			{0.734, Vector3.new(-12.26, 25.74, 57.71), 81.5, Vector3.new(-2.4, 20.2, -5.4), "F", Vector3.new(-0.27, -0.96, -0.04)},
            			{0.784, Vector3.new(-12.30, 26.52, 57.61), 83.5, Vector3.new(-0.0, 9.5, -0.0), "F", Vector3.new(-0.27, -0.96, -0.03)},
            			{0.834, Vector3.new(-12.30, 26.73, 57.61), 84.2, Vector3.new(-0.0, -0.3, -0.0), "F", Vector3.new(-0.27, -0.96, -0.03)},
            			{0.883, Vector3.new(-12.30, 26.46, 57.61), 84.9, Vector3.new(-0.0, -10.1, -0.0), "F", Vector3.new(-0.27, -0.96, -0.02)},
            			{0.918, Vector3.new(-12.30, 26.00, 57.61), 84.9, Vector3.new(-0.0, -16.6, -0.0), "F", Vector3.new(-0.27, -0.96, -0.02)},
            			{0.951, Vector3.new(-12.30, 25.32, 57.61), 84.9, Vector3.new(-0.0, -23.2, -0.0), "F", Vector3.new(-0.27, -0.96, -0.02)},
            			{1.004, Vector3.new(-12.50, 23.90, 57.60), 84.9, Vector3.new(-7.1, -33.0, -0.6), "F", Vector3.new(-0.27, -0.96, -0.02)},
            			{1.036, Vector3.new(-12.48, 22.71, 57.48), 83.5, Vector3.new(0.6, -38.4, -4.5), "F", Vector3.new(-0.28, -0.96, -0.04)},
            			{1.055, Vector3.new(-12.37, 22.71, 57.34), 74.0, Vector3.new(-4.7, 9.7, -10.4), "L", Vector3.new(-0.28, -0.95, -0.10)},
            			{1.101, Vector3.new(-11.99, 22.99, 56.70), 25.9, Vector3.new(0.2, 0.5, -10.3), "R", Vector3.new(-0.08, -0.98, -0.17)},
            			{1.119, Vector3.new(-11.98, 23.60, 56.53), 34.8, Vector3.new(0.2, 35.7, -10.3), "J", Vector3.new(-0.11, -0.98, -0.15)},
            			{1.134, Vector3.new(-11.96, 24.17, 56.34), 46.2, Vector3.new(1.2, 32.4, -12.4), "F", Vector3.new(-0.16, -0.98, -0.13)},
            			{1.185, Vector3.new(-12.05, 25.52, 55.62), 88.5, Vector3.new(-4.8, 22.6, -14.5), "F", Vector3.new(-0.23, -0.97, 0.03)},
            			{1.235, Vector3.new(-12.46, 26.39, 55.00), 124.6, Vector3.new(-10.6, 12.8, -10.4), "F", Vector3.new(-0.18, -0.97, 0.16)},
            			{1.284, Vector3.new(-13.02, 26.75, 54.66), 151.8, Vector3.new(-13.4, 3.8, -4.5), "F", Vector3.new(-0.09, -0.97, 0.24)},
            			{1.334, Vector3.new(-13.77, 26.65, 54.64), 170.3, Vector3.new(-14.0, -6.8, 3.2), "F", Vector3.new(-0.01, -0.96, 0.27)},
            			{1.385, Vector3.new(-14.43, 26.04, 54.99), -178.8, Vector3.new(-12.1, -16.6, 10.1), "F", Vector3.new(0.04, -0.96, 0.29)},
            			{1.435, Vector3.new(-14.95, 24.94, 55.63), -176.6, Vector3.new(-9.9, -26.4, 13.8), "F", Vector3.new(0.05, -0.96, 0.28)},
            			{1.436, Vector3.new(-14.95, 24.94, 55.63), -176.6, Vector3.new(-9.9, -26.4, 13.8), "F", Vector3.new(0.05, -0.96, 0.28)},
            			{1.484, Vector3.new(-15.15, 23.44, 56.00), -179.7, Vector3.new(-0.0, -32.9, 0.4), "F", Vector3.new(0.01, -0.95, 0.30)},
            			{1.501, Vector3.new(-15.15, 23.06, 55.88), 172.7, Vector3.new(-0.2, -6.8, 6.2), "L", Vector3.new(-0.07, -0.95, 0.32)},
            			{1.536, Vector3.new(-15.27, 23.07, 55.43), 113.0, Vector3.new(-2.2, -1.9, -0.4), "R", Vector3.new(-0.27, -0.96, 0.11)},
            			{1.551, Vector3.new(-15.31, 23.70, 55.39), 108.4, Vector3.new(-2.2, 36.5, -0.4), "J", Vector3.new(-0.22, -0.97, 0.07)},
            			{1.567, Vector3.new(-15.37, 24.27, 55.38), 119.5, Vector3.new(-4.4, 33.2, 0.3), "F", Vector3.new(-0.20, -0.97, 0.12)},
            			{1.568, Vector3.new(-15.37, 24.27, 55.38), 119.5, Vector3.new(-4.4, 33.2, 0.3), "F", Vector3.new(-0.20, -0.97, 0.12)},
            			{1.618, Vector3.new(-15.42, 25.66, 55.39), 174.0, Vector3.new(-0.0, 23.3, 0.0), "F", Vector3.new(-0.03, -0.96, 0.28)},
            			{1.668, Vector3.new(-15.42, 26.56, 55.39), -171.0, Vector3.new(-0.0, 13.5, 0.0), "F", Vector3.new(0.04, -0.96, 0.28)},
            			{1.717, Vector3.new(-15.42, 26.98, 55.39), -171.6, Vector3.new(-0.0, 3.7, 0.0), "F", Vector3.new(0.04, -0.96, 0.28)},
            			{1.767, Vector3.new(-15.42, 26.90, 55.39), -171.5, Vector3.new(-0.0, -6.1, 0.0), "F", Vector3.new(0.04, -0.96, 0.28)},
            			{1.817, Vector3.new(-15.42, 26.33, 55.39), -171.3, Vector3.new(-0.0, -15.9, 0.0), "F", Vector3.new(0.04, -0.96, 0.28)},
            			{1.868, Vector3.new(-15.42, 25.27, 55.39), -171.3, Vector3.new(-0.0, -25.7, 0.0), "F", Vector3.new(0.04, -0.96, 0.28)},
            			{1.868, Vector3.new(-15.42, 25.27, 55.39), -171.3, Vector3.new(-0.0, -25.7, 0.0), "F", Vector3.new(0.04, -0.96, 0.28)},
            			{1.905, Vector3.new(-15.41, 24.29, 55.48), -171.3, Vector3.new(0.7, -32.2, 4.7), "F", Vector3.new(0.04, -0.96, 0.28)},
            			{1.905, Vector3.new(-15.41, 24.29, 55.48), -171.3, Vector3.new(0.7, -32.2, 4.7), "F", Vector3.new(0.04, -0.96, 0.28)},
            			{1.951, Vector3.new(-15.53, 22.42, 55.80), 168.0, Vector3.new(-4.6, -39.6, 3.6), "F", Vector3.new(-0.06, -0.95, 0.31)},
            			{1.967, Vector3.new(-15.69, 22.50, 55.65), 154.8, Vector3.new(-11.9, 15.0, 4.8), "L", Vector3.new(-0.18, -0.94, 0.28)},
            			{2.002, Vector3.new(-16.18, 22.94, 55.38), 113.8, Vector3.new(-13.0, 10.0, -0.2), "R", Vector3.new(-0.23, -0.97, 0.09)},
            			{2.018, Vector3.new(-16.39, 23.55, 55.37), 119.0, Vector3.new(-13.0, 35.7, -0.2), "J", Vector3.new(-0.22, -0.97, 0.12)},
            			{2.034, Vector3.new(-16.63, 24.11, 55.35), 125.9, Vector3.new(-14.4, 32.4, -2.1), "F", Vector3.new(-0.19, -0.97, 0.17)},
            			{2.084, Vector3.new(-17.44, 25.47, 55.37), 160.2, Vector3.new(-16.3, 22.6, 3.4), "F", Vector3.new(-0.06, -0.96, 0.27)},
            			{2.135, Vector3.new(-18.18, 26.33, 55.72), -171.9, Vector3.new(-13.1, 12.8, 9.8), "F", Vector3.new(0.07, -0.96, 0.27)},
            			{2.184, Vector3.new(-18.69, 26.71, 56.34), -145.6, Vector3.new(-7.5, 3.0, 14.2), "F", Vector3.new(0.18, -0.96, 0.20)},
            			{2.234, Vector3.new(-18.88, 26.59, 57.11), -122.8, Vector3.new(-0.7, -6.8, 16.1), "F", Vector3.new(0.27, -0.96, 0.13)},
            			{2.285, Vector3.new(-18.72, 25.99, 57.90), -102.3, Vector3.new(6.4, -16.6, 15.1), "F", Vector3.new(0.33, -0.94, 0.03)},
            			{2.334, Vector3.new(-18.23, 24.89, 58.56), -88.7, Vector3.new(12.4, -26.4, 11.4), "F", Vector3.new(0.36, -0.93, -0.05)},
            			{2.334, Vector3.new(-18.23, 24.89, 58.56), -88.7, Vector3.new(12.4, -26.4, 11.4), "F", Vector3.new(0.36, -0.93, -0.05)},
            			{2.384, Vector3.new(-17.55, 23.30, 58.94), -89.8, Vector3.new(14.7, -36.2, 4.6), "F", Vector3.new(0.40, -0.92, 0.00)},
            			{2.402, Vector3.new(-17.68, 23.06, 58.97), -95.5, Vector3.new(10.1, -1.2, 1.9), "L", Vector3.new(0.41, -0.90, 0.14)},
            			{2.435, Vector3.new(-18.17, 23.07, 59.12), -164.7, Vector3.new(-0.6, -2.2, 2.7), "R", Vector3.new(0.10, -0.92, 0.37)},
            			{2.453, Vector3.new(-18.20, 23.69, 59.17), -166.5, Vector3.new(-0.6, 35.7, 2.7), "J", Vector3.new(0.08, -0.93, 0.35)},
            			{2.467, Vector3.new(-18.22, 24.25, 59.24), -156.1, Vector3.new(0.2, 32.4, 5.0), "F", Vector3.new(0.15, -0.93, 0.33)},
            			{2.484, Vector3.new(-18.21, 24.63, 59.31), -142.0, Vector3.new(1.2, 30.0, 6.4), "F", Vector3.new(0.23, -0.93, 0.28)},
            			{2.533, Vector3.new(-18.18, 25.95, 59.45), -104.1, Vector3.new(0.0, 19.4, 0.0), "F", Vector3.new(0.35, -0.93, 0.09)},
            			{2.583, Vector3.new(-18.18, 26.65, 59.45), -90.9, Vector3.new(0.0, 9.5, 0.0), "F", Vector3.new(0.34, -0.94, 0.01)},
            			{2.634, Vector3.new(-18.18, 26.86, 59.45), -89.4, Vector3.new(0.0, -0.3, 0.0), "F", Vector3.new(0.33, -0.94, -0.00)},
            			{2.684, Vector3.new(-18.18, 26.58, 59.45), -89.3, Vector3.new(0.0, -10.1, 0.0), "F", Vector3.new(0.33, -0.94, -0.00)},
            			{2.734, Vector3.new(-18.18, 25.81, 59.45), -89.3, Vector3.new(0.0, -19.9, 0.0), "F", Vector3.new(0.33, -0.94, -0.00)},
            			{2.751, Vector3.new(-18.18, 25.45, 59.45), -89.3, Vector3.new(0.0, -23.2, 0.0), "F", Vector3.new(0.33, -0.94, -0.00)},
            			{2.788, Vector3.new(-18.10, 24.55, 59.45), -89.4, Vector3.new(4.8, -29.7, -0.1), "F", Vector3.new(0.33, -0.94, -0.00)},
            			{2.834, Vector3.new(-17.66, 22.80, 59.44), -94.2, Vector3.new(11.9, -39.5, 0.0), "F", Vector3.new(0.35, -0.94, 0.03)},
            			{2.851, Vector3.new(-17.64, 22.79, 59.48), -93.5, Vector3.new(10.1, 7.0, 2.8), "L", Vector3.new(0.36, -0.93, 0.10)},
            			{2.900, Vector3.new(-18.18, 23.02, 59.79), -170.3, Vector3.new(-0.0, 1.1, 4.2), "R", Vector3.new(0.05, -0.94, 0.34)},
            			{2.917, Vector3.new(-18.18, 23.63, 59.86), -163.8, Vector3.new(-0.0, 35.7, 4.2), "J", Vector3.new(0.09, -0.94, 0.32)},
            			{2.934, Vector3.new(-18.21, 24.19, 59.95), -146.8, Vector3.new(0.0, 32.0, 6.3), "F", Vector3.new(0.19, -0.94, 0.28)},
            			{2.935, Vector3.new(-18.21, 24.19, 59.95), -146.8, Vector3.new(0.0, 32.0, 6.3), "F", Vector3.new(0.19, -0.94, 0.28)},
            			{2.984, Vector3.new(-18.21, 25.53, 60.08), -94.1, Vector3.new(0.0, 22.2, 0.0), "F", Vector3.new(0.34, -0.94, 0.02)},
            			{3.033, Vector3.new(-18.21, 26.32, 60.08), -79.1, Vector3.new(0.0, 13.2, 0.0), "F", Vector3.new(0.33, -0.94, -0.06)},
            			{3.084, Vector3.new(-18.21, 26.72, 60.08), -77.3, Vector3.new(0.0, 2.6, 0.0), "F", Vector3.new(0.32, -0.94, -0.07)},
            			{3.134, Vector3.new(-18.21, 26.59, 60.08), -77.1, Vector3.new(0.0, -7.2, 0.0), "F", Vector3.new(0.32, -0.94, -0.07)},
            			{3.135, Vector3.new(-18.21, 26.59, 60.08), -77.1, Vector3.new(0.0, -7.2, 0.0), "F", Vector3.new(0.32, -0.94, -0.07)},
            			{3.183, Vector3.new(-18.02, 25.96, 60.03), -77.1, Vector3.new(7.0, -17.0, -1.6), "F", Vector3.new(0.32, -0.94, -0.07)},
            			{3.234, Vector3.new(-17.68, 24.89, 59.92), -82.5, Vector3.new(0.6, -24.0, -3.0), "F", Vector3.new(0.32, -0.94, -0.07)},
            			{3.284, Vector3.new(-17.72, 23.42, 59.74), -86.3, Vector3.new(2.9, -33.8, -3.5), "F", Vector3.new(0.36, -0.93, -0.02)},
            			{3.302, Vector3.new(-17.85, 22.83, 59.74), -103.7, Vector3.new(-0.5, -37.1, -0.2), "F", Vector3.new(0.38, -0.92, 0.11)},
            			{3.318, Vector3.new(-18.16, 22.80, 59.74), -143.3, Vector3.new(-0.4, 7.5, -0.0), "L", Vector3.new(0.26, -0.90, 0.34)},
            			{3.350, Vector3.new(-18.17, 22.92, 59.74), 161.6, Vector3.new(-0.0, 0.9, -0.0), "R", Vector3.new(-0.10, -0.94, 0.33)},
            			{3.368, Vector3.new(-18.23, 23.55, 59.74), 164.7, Vector3.new(-0.0, 36.5, -0.0), "J", Vector3.new(-0.09, -0.94, 0.32)},
            			{3.384, Vector3.new(-18.23, 24.13, 59.74), 173.3, Vector3.new(-0.0, 33.3, -0.0), "F", Vector3.new(-0.04, -0.94, 0.34)},
            			{3.435, Vector3.new(-18.23, 25.52, 59.74), 176.7, Vector3.new(-0.0, 23.4, -0.0), "F", Vector3.new(-0.02, -0.94, 0.35)},
            			{3.468, Vector3.new(-18.23, 26.11, 59.74), 169.3, Vector3.new(-0.0, 17.7, -0.0), "F", Vector3.new(-0.06, -0.94, 0.34)},
            			{3.487, Vector3.new(-18.23, 26.43, 59.77), 168.2, Vector3.new(-0.6, 13.6, 2.9), "F", Vector3.new(-0.07, -0.94, 0.34)},
            			{3.534, Vector3.new(-18.30, 26.85, 60.11), 168.1, Vector3.new(-2.1, 3.8, 9.9), "F", Vector3.new(-0.07, -0.94, 0.34)},
            			{3.553, Vector3.new(-18.34, 26.87, 60.30), 168.3, Vector3.new(-2.6, 0.6, 12.2), "F", Vector3.new(-0.07, -0.94, 0.35)},
            			{3.601, Vector3.new(-18.66, 26.64, 60.87), 166.8, Vector3.new(-9.6, -9.3, 10.7), "F", Vector3.new(-0.04, -0.93, 0.36)},
            			{3.602, Vector3.new(-18.66, 26.64, 60.87), 166.8, Vector3.new(-9.6, -9.3, 10.7), "F", Vector3.new(-0.04, -0.93, 0.36)},
            			{3.652, Vector3.new(-18.81, 28.17, 60.99), 174.6, Vector3.new(-5.3, 26.2, 4.8), "F", Vector3.new(0.01, -0.93, 0.36)},
            			{3.701, Vector3.new(-19.19, 29.21, 61.38), -179.4, Vector3.new(-9.5, 16.4, 10.5), "F", Vector3.new(0.04, -0.94, 0.35)},
            			{3.751, Vector3.new(-19.69, 29.77, 62.04), -174.9, Vector3.new(-9.6, 6.6, 14.0), "F", Vector3.new(0.07, -0.94, 0.33)},
            			{3.800, Vector3.new(-20.16, 29.83, 62.75), -175.1, Vector3.new(-9.5, -3.2, 14.1), "F", Vector3.new(0.06, -0.94, 0.33)},
            			{3.851, Vector3.new(-20.64, 29.40, 63.45), -175.1, Vector3.new(-9.5, -13.0, 14.1), "F", Vector3.new(0.06, -0.94, 0.33)},
            			{3.901, Vector3.new(-21.11, 28.49, 64.15), -175.1, Vector3.new(-9.5, -22.9, 14.1), "F", Vector3.new(0.06, -0.94, 0.33)},
            			{3.935, Vector3.new(-21.43, 27.60, 64.62), -175.1, Vector3.new(-9.5, -29.4, 14.1), "F", Vector3.new(0.06, -0.94, 0.33)},
            			{3.984, Vector3.new(-21.72, 25.86, 65.37), -169.2, Vector3.new(-2.5, -39.2, 15.5), "F", Vector3.new(0.06, -0.94, 0.33)},
            			{4.033, Vector3.new(-21.75, 23.69, 65.89), 174.2, Vector3.new(-3.1, -46.2, 4.1), "F", Vector3.new(-0.09, -0.93, 0.35)},
            			{4.052, Vector3.new(-21.81, 23.05, 65.49), 141.3, Vector3.new(-4.0, -21.4, 2.1), "L", Vector3.new(-0.23, -0.95, 0.23)},
            			{4.070, Vector3.new(-21.88, 22.68, 65.38), 115.6, Vector3.new(-4.0, -22.9, 0.8), "L", Vector3.new(-0.21, -0.97, 0.10)},
            			{4.084, Vector3.new(-21.92, 22.27, 65.38), 120.3, Vector3.new(-1.6, -26.0, 0.1), "R", Vector3.new(-0.19, -0.97, 0.12)},
            			{4.101, Vector3.new(-21.95, 22.88, 65.38), 133.8, Vector3.new(-1.6, 35.7, 0.1), "J", Vector3.new(-0.17, -0.97, 0.17)},
            			{4.117, Vector3.new(-21.96, 23.44, 65.38), 149.7, Vector3.new(-0.1, 32.4, 0.0), "F", Vector3.new(-0.13, -0.97, 0.22)},
            			{4.168, Vector3.new(-21.96, 24.80, 65.38), 178.9, Vector3.new(-0.0, 22.6, 0.0), "F", Vector3.new(-0.01, -0.96, 0.27)},
            			{4.217, Vector3.new(-21.96, 25.67, 65.38), -179.0, Vector3.new(-0.0, 12.8, 0.0), "F", Vector3.new(0.00, -0.97, 0.25)},
            			{4.268, Vector3.new(-21.96, 26.04, 65.38), -178.9, Vector3.new(-0.0, 3.0, 0.0), "F", Vector3.new(0.00, -0.97, 0.25)},
            			{4.317, Vector3.new(-21.96, 25.93, 65.38), -177.7, Vector3.new(-0.0, -6.8, 0.0), "F", Vector3.new(0.01, -0.97, 0.25)},
            			{4.366, Vector3.new(-21.96, 25.32, 65.38), -175.9, Vector3.new(-0.0, -16.6, 0.0), "F", Vector3.new(0.02, -0.97, 0.25)},
            			{4.384, Vector3.new(-21.96, 25.01, 65.38), -175.9, Vector3.new(-0.0, -19.9, 0.0), "F", Vector3.new(0.02, -0.97, 0.25)},
            			{4.403, Vector3.new(-21.96, 24.64, 65.41), -175.9, Vector3.new(0.2, -23.2, 2.4), "F", Vector3.new(0.02, -0.97, 0.25)},
            			{4.451, Vector3.new(-22.09, 23.22, 65.66), 178.0, Vector3.new(-5.1, -33.0, 7.2), "F", Vector3.new(0.02, -0.97, 0.24)},
            			{4.500, Vector3.new(-22.45, 22.14, 65.75), 162.6, Vector3.new(-11.5, 20.4, 6.1), "L", Vector3.new(-0.11, -0.96, 0.26)},
            			{4.534, Vector3.new(-22.97, 22.85, 65.37), 108.8, Vector3.new(-11.7, 14.3, -1.2), "R", Vector3.new(-0.18, -0.98, 0.06)},
            			{4.550, Vector3.new(-23.11, 23.31, 65.35), 109.4, Vector3.new(-11.7, 36.5, -1.2), "J", Vector3.new(-0.17, -0.98, 0.06)},
            			{4.567, Vector3.new(-23.32, 23.89, 65.31), 112.9, Vector3.new(-12.9, 33.3, -3.2), "F", Vector3.new(-0.16, -0.98, 0.08)},
            			{4.617, Vector3.new(-24.17, 25.38, 65.18), 147.2, Vector3.new(-16.8, 22.6, 0.4), "F", Vector3.new(-0.08, -0.98, 0.17)},
            			{4.668, Vector3.new(-24.96, 26.24, 65.39), 177.4, Vector3.new(-14.7, 12.8, 7.2), "F", Vector3.new(0.02, -0.98, 0.20)},
            			{4.717, Vector3.new(-25.58, 26.62, 65.90), -154.3, Vector3.new(-10.0, 3.0, 12.5), "F", Vector3.new(0.12, -0.98, 0.18)},
            			{4.767, Vector3.new(-25.91, 26.50, 66.62), -133.6, Vector3.new(-3.6, -6.8, 15.6), "F", Vector3.new(0.19, -0.97, 0.14)},
            			{4.817, Vector3.new(-25.90, 25.90, 67.43), -114.7, Vector3.new(3.5, -16.6, 16.1), "F", Vector3.new(0.24, -0.97, 0.08)},
            			{4.868, Vector3.new(-25.54, 24.80, 68.17), -96.9, Vector3.new(10.1, -26.4, 13.5), "F", Vector3.new(0.26, -0.97, 0.00)},
            			{4.884, Vector3.new(-25.35, 24.33, 68.38), -92.3, Vector3.new(11.8, -29.7, 12.2), "F", Vector3.new(0.26, -0.97, -0.02)},
            			{4.934, Vector3.new(-24.70, 22.58, 68.81), -86.3, Vector3.new(14.2, -39.5, 5.5), "F", Vector3.new(0.28, -0.96, -0.02)},
            			{4.968, Vector3.new(-24.94, 22.17, 68.94), -113.0, Vector3.new(5.6, 24.6, 3.7), "L", Vector3.new(0.27, -0.95, 0.18)},
            			{5.001, Vector3.new(-25.22, 22.83, 69.14), -165.5, Vector3.new(0.0, 16.4, 4.6), "R", Vector3.new(0.06, -0.97, 0.24)},
            			{5.017, Vector3.new(-25.22, 23.44, 69.22), -160.3, Vector3.new(0.0, 35.7, 4.6), "J", Vector3.new(0.08, -0.97, 0.23)},
            			{5.018, Vector3.new(-25.22, 23.44, 69.22), -160.3, Vector3.new(0.0, 35.7, 4.6), "J", Vector3.new(0.08, -0.97, 0.23)},
            			{5.034, Vector3.new(-25.22, 24.00, 69.27), -146.7, Vector3.new(0.0, 32.4, 2.2), "F", Vector3.new(0.13, -0.97, 0.20)},
            			{5.084, Vector3.new(-25.22, 25.36, 69.28), -106.7, Vector3.new(0.0, 22.6, 0.0), "F", Vector3.new(0.26, -0.96, 0.08)},
            			{5.134, Vector3.new(-25.22, 26.22, 69.28), -95.3, Vector3.new(0.0, 12.8, 0.0), "F", Vector3.new(0.26, -0.97, 0.02)},
            			{5.184, Vector3.new(-25.22, 26.60, 69.28), -94.2, Vector3.new(0.0, 3.0, 0.0), "F", Vector3.new(0.25, -0.97, 0.02)},
            			{5.234, Vector3.new(-25.22, 26.48, 69.28), -91.7, Vector3.new(0.0, -6.8, 0.0), "F", Vector3.new(0.25, -0.97, 0.01)},
            			{5.252, Vector3.new(-25.22, 26.34, 69.28), -90.6, Vector3.new(0.0, -10.1, 0.0), "F", Vector3.new(0.25, -0.97, 0.00)},
            			{5.301, Vector3.new(-25.02, 25.57, 69.28), -89.0, Vector3.new(7.1, -19.9, -0.0), "F", Vector3.new(0.25, -0.97, -0.00)},
            			{5.351, Vector3.new(-24.60, 24.33, 69.27), -90.2, Vector3.new(1.4, -25.8, -0.2), "F", Vector3.new(0.25, -0.97, -0.00)},
            			{5.400, Vector3.new(-24.74, 22.94, 69.30), -97.4, Vector3.new(-2.1, -34.4, 3.4), "F", Vector3.new(0.28, -0.96, 0.04)},
            			{5.400, Vector3.new(-24.74, 22.94, 69.30), -97.4, Vector3.new(-2.1, -34.4, 3.4), "F", Vector3.new(0.28, -0.96, 0.04)},
            			{5.417, Vector3.new(-24.93, 22.92, 69.31), -113.4, Vector3.new(-0.3, 6.5, 0.0), "L", Vector3.new(0.27, -0.95, 0.12)},
            			{5.452, Vector3.new(-25.16, 23.09, 69.31), -169.3, Vector3.new(-0.0, 2.6, -0.0), "R", Vector3.new(0.05, -0.97, 0.24)},
            			{5.467, Vector3.new(-25.17, 23.71, 69.31), -171.6, Vector3.new(-0.0, 35.7, -0.0), "J", Vector3.new(0.03, -0.98, 0.18)},
            			{5.485, Vector3.new(-25.21, 24.27, 69.31), -160.6, Vector3.new(-0.0, 32.4, -0.0), "F", Vector3.new(0.06, -0.98, 0.16)},
            			{5.533, Vector3.new(-25.21, 25.62, 69.31), -103.0, Vector3.new(-0.0, 22.6, -0.0), "F", Vector3.new(0.17, -0.98, 0.04)},
            			{5.584, Vector3.new(-25.21, 26.49, 69.31), -84.0, Vector3.new(-0.0, 12.8, -0.0), "F", Vector3.new(0.18, -0.98, -0.02)},
            			{5.634, Vector3.new(-25.21, 26.86, 69.31), -84.2, Vector3.new(-0.0, 3.0, -0.0), "F", Vector3.new(0.18, -0.98, -0.02)},
            			{5.684, Vector3.new(-25.21, 26.75, 69.31), -84.0, Vector3.new(-0.0, -6.8, -0.0), "F", Vector3.new(0.18, -0.98, -0.02)},
            			{5.685, Vector3.new(-25.21, 26.75, 69.31), -84.0, Vector3.new(-0.0, -6.8, -0.0), "F", Vector3.new(0.18, -0.98, -0.02)},
            			{5.734, Vector3.new(-25.02, 26.14, 69.29), -83.9, Vector3.new(7.1, -16.6, -0.8), "F", Vector3.new(0.18, -0.98, -0.02)},
            			{5.785, Vector3.new(-24.59, 25.07, 69.20), -90.4, Vector3.new(4.0, -24.4, -5.2), "F", Vector3.new(0.18, -0.98, -0.01)},
            			{5.835, Vector3.new(-24.80, 23.59, 68.95), -98.9, Vector3.new(-1.8, -34.2, -0.1), "F", Vector3.new(0.21, -0.98, 0.04)},
            			{5.851, Vector3.new(-24.95, 23.08, 68.97), -112.6, Vector3.new(3.9, -17.2, 1.9), "L", Vector3.new(0.22, -0.97, 0.11)},
            			{5.870, Vector3.new(-25.09, 23.07, 69.05), -131.9, Vector3.new(1.8, 0.9, 5.8), "L", Vector3.new(0.18, -0.97, 0.19)},
            			{5.885, Vector3.new(-25.17, 23.04, 69.12), -162.6, Vector3.new(-0.6, -2.6, 3.0), "R", Vector3.new(0.07, -0.97, 0.24)},
            			{5.901, Vector3.new(-25.18, 23.66, 69.17), -170.6, Vector3.new(-0.6, 35.7, 3.0), "J", Vector3.new(0.03, -0.98, 0.21)},
            			{5.917, Vector3.new(-25.20, 24.22, 69.20), -165.9, Vector3.new(-0.1, 32.4, 0.7), "F", Vector3.new(0.05, -0.98, 0.20)},
            			{5.968, Vector3.new(-25.22, 25.58, 69.20), -112.3, Vector3.new(-0.0, 22.6, 0.0), "F", Vector3.new(0.19, -0.98, 0.08)},
            			{6.017, Vector3.new(-25.22, 26.44, 69.20), -86.8, Vector3.new(-0.0, 12.8, 0.0), "F", Vector3.new(0.19, -0.98, -0.01)},
            			{6.068, Vector3.new(-25.22, 26.82, 69.20), -86.2, Vector3.new(-0.0, 3.0, 0.0), "F", Vector3.new(0.18, -0.98, -0.01)},
            			{6.117, Vector3.new(-25.22, 26.70, 69.20), -84.9, Vector3.new(-0.0, -6.8, 0.0), "F", Vector3.new(0.18, -0.98, -0.02)},
            			{6.152, Vector3.new(-25.22, 26.35, 69.20), -84.3, Vector3.new(-0.0, -13.3, 0.0), "F", Vector3.new(0.18, -0.98, -0.02)},
            			{6.201, Vector3.new(-25.03, 25.42, 69.18), -83.7, Vector3.new(7.1, -23.2, -0.8), "F", Vector3.new(0.17, -0.98, -0.02)},
            			{6.250, Vector3.new(-24.62, 24.03, 69.08), -88.8, Vector3.new(2.6, -30.9, -5.1), "F", Vector3.new(0.17, -0.98, -0.02)},
            			{6.301, Vector3.new(-24.97, 22.84, 68.92), -117.2, Vector3.new(2.7, 5.9, 2.0), "L", Vector3.new(0.23, -0.96, 0.14)},
            			{6.319, Vector3.new(-25.18, 22.93, 69.00), -147.7, Vector3.new(0.2, 5.7, 5.2), "L", Vector3.new(0.13, -0.96, 0.23)},
            			{6.334, Vector3.new(-25.18, 22.99, 69.07), -162.8, Vector3.new(-0.1, 2.2, 2.8), "R", Vector3.new(0.06, -0.98, 0.20)},
            			{6.351, Vector3.new(-25.22, 23.62, 69.11), -159.8, Vector3.new(-0.1, 36.5, 2.8), "J", Vector3.new(0.07, -0.98, 0.18)},
            			{6.368, Vector3.new(-25.22, 24.19, 69.13), -147.1, Vector3.new(-0.0, 33.3, 0.4), "F", Vector3.new(0.10, -0.98, 0.15)},
            			{6.417, Vector3.new(-25.22, 25.59, 69.14), -98.5, Vector3.new(-0.0, 23.4, 0.0), "F", Vector3.new(0.18, -0.98, 0.03)},
            			{6.466, Vector3.new(-25.22, 26.50, 69.14), -85.1, Vector3.new(-0.0, 13.6, 0.0), "F", Vector3.new(0.17, -0.98, -0.01)},
            			{6.501, Vector3.new(-25.22, 26.83, 69.14), -85.0, Vector3.new(-0.0, 7.1, 0.0), "F", Vector3.new(0.17, -0.98, -0.02)},
            			{6.534, Vector3.new(-25.22, 26.94, 69.14), -84.7, Vector3.new(-0.0, 0.6, 0.0), "F", Vector3.new(0.17, -0.98, -0.02)},
            			{6.585, Vector3.new(-25.03, 26.70, 69.12), -84.0, Vector3.new(7.1, -9.3, -0.7), "F", Vector3.new(0.17, -0.98, -0.02)},
            			{6.633, Vector3.new(-24.63, 26.08, 69.05), -88.0, Vector3.new(5.0, -16.5, -2.9), "F", Vector3.new(0.17, -0.98, -0.02)},
            			{6.634, Vector3.new(-24.63, 26.08, 69.05), -88.0, Vector3.new(5.0, -16.5, -2.9), "F", Vector3.new(0.17, -0.98, -0.02)},
            			{6.685, Vector3.new(-24.77, 24.89, 68.62), -85.5, Vector3.new(-1.5, -26.8, -5.9), "F", Vector3.new(0.18, -0.98, -0.01)},
            			{6.734, Vector3.new(-24.94, 23.28, 68.54), -110.1, Vector3.new(-2.1, -36.6, 1.6), "F", Vector3.new(0.23, -0.97, 0.09)},
            			{6.752, Vector3.new(-25.15, 23.00, 68.55), -134.8, Vector3.new(-0.4, -2.1, 0.0), "L", Vector3.new(0.20, -0.96, 0.19)},
            			{6.784, Vector3.new(-25.15, 22.81, 68.55), 177.2, Vector3.new(-0.0, -8.6, 0.0), "R", Vector3.new(-0.01, -0.97, 0.22)},
            			{6.801, Vector3.new(-25.15, 23.43, 68.55), -178.3, Vector3.new(-0.0, 35.7, 0.0), "J", Vector3.new(0.01, -0.98, 0.20)},
            			{6.818, Vector3.new(-25.21, 23.99, 68.55), -161.7, Vector3.new(-0.0, 32.4, -0.0), "F", Vector3.new(0.06, -0.98, 0.18)},
            			{6.868, Vector3.new(-25.21, 25.34, 68.55), -99.2, Vector3.new(-0.0, 22.6, -0.0), "F", Vector3.new(0.18, -0.98, 0.03)},
            			{6.869, Vector3.new(-25.21, 25.34, 68.55), -99.2, Vector3.new(-0.0, 22.6, -0.0), "F", Vector3.new(0.18, -0.98, 0.03)},
            			{6.918, Vector3.new(-25.01, 26.21, 68.56), -90.4, Vector3.new(7.1, 12.8, 0.3), "F", Vector3.new(0.17, -0.98, 0.00)},
            			{6.967, Vector3.new(-24.60, 26.55, 68.60), -90.4, Vector3.new(-3.0, -0.9, 3.9), "F", Vector3.new(0.17, -0.98, 0.00)},
            			{7.017, Vector3.new(-24.62, 26.24, 68.69), -89.3, Vector3.new(-0.5, -10.6, -1.1), "F", Vector3.new(0.18, -0.98, -0.00)},
            			{7.068, Vector3.new(-24.62, 25.44, 68.61), -89.2, Vector3.new(-0.3, -20.5, -1.7), "F", Vector3.new(0.18, -0.98, -0.00)},
            			{7.117, Vector3.new(-24.63, 24.17, 68.61), -91.2, Vector3.new(-0.3, -29.9, 0.5), "F", Vector3.new(0.19, -0.98, 0.00)},
            			{7.168, Vector3.new(-25.04, 22.96, 68.83), -123.4, Vector3.new(2.8, 2.7, 4.5), "L", Vector3.new(0.19, -0.97, 0.14)},
            			{7.202, Vector3.new(-25.17, 22.91, 68.95), 173.1, Vector3.new(0.0, -4.6, 1.7), "R", Vector3.new(-0.03, -0.97, 0.23)},
            			{7.218, Vector3.new(-25.17, 23.52, 68.98), 157.7, Vector3.new(0.0, 35.7, 1.7), "J", Vector3.new(-0.08, -0.97, 0.21)},
            			{7.235, Vector3.new(-25.22, 24.08, 69.03), 150.9, Vector3.new(-1.0, 32.4, 3.9), "F", Vector3.new(-0.12, -0.97, 0.20)},
            			{7.284, Vector3.new(-25.37, 25.34, 69.34), 140.8, Vector3.new(-5.3, 23.4, 8.9), "F", Vector3.new(-0.22, -0.94, 0.27)},
            			{7.334, Vector3.new(-25.85, 26.30, 69.92), 127.8, Vector3.new(-12.2, 12.8, 11.5), "F", Vector3.new(-0.38, -0.88, 0.28)},
            			{7.334, Vector3.new(-25.85, 26.30, 69.92), 127.8, Vector3.new(-12.2, 12.8, 11.5), "F", Vector3.new(-0.38, -0.88, 0.28)},
            			{7.384, Vector3.new(-26.55, 26.68, 70.39), 115.7, Vector3.new(-14.9, 3.0, 8.2), "F", Vector3.new(-0.52, -0.82, 0.25)},
            			{7.434, Vector3.new(-27.33, 26.56, 70.73), 109.5, Vector3.new(-15.9, -6.8, 6.1), "F", Vector3.new(-0.64, -0.73, 0.23)},
            			{7.451, Vector3.new(-27.60, 26.42, 70.83), 107.8, Vector3.new(-16.0, -10.1, 5.6), "F", Vector3.new(-0.67, -0.71, 0.21)},
            			{7.486, Vector3.new(-27.68, 27.49, 70.85), 104.9, Vector3.new(-4.6, 29.5, 1.4), "F", Vector3.new(-0.72, -0.67, 0.19)},
            			{7.536, Vector3.new(-28.10, 28.70, 70.96), 101.5, Vector3.new(-11.6, 19.7, 2.9), "F", Vector3.new(-0.74, -0.66, 0.15)},
            			{7.537, Vector3.new(-28.10, 28.70, 70.96), 101.5, Vector3.new(-11.6, 19.7, 2.9), "F", Vector3.new(-0.74, -0.66, 0.15)},
            			{7.584, Vector3.new(-28.85, 29.42, 71.11), 99.4, Vector3.new(-16.8, 9.8, 2.8), "F", Vector3.new(-0.74, -0.66, 0.12)},
            			{7.635, Vector3.new(-29.69, 29.64, 71.25), 98.7, Vector3.new(-16.8, 0.0, 2.7), "F", Vector3.new(-0.75, -0.66, 0.11)},
            			{7.636, Vector3.new(-29.69, 29.64, 71.25), 98.7, Vector3.new(-16.8, 0.0, 2.7), "F", Vector3.new(-0.75, -0.66, 0.11)},
            			{7.683, Vector3.new(-30.46, 29.42, 71.36), 98.1, Vector3.new(-16.8, -9.0, 2.4), "F", Vector3.new(-0.74, -0.66, 0.11)},
            			{7.734, Vector3.new(-31.37, 28.63, 71.49), 98.0, Vector3.new(-16.8, -19.6, 2.4), "F", Vector3.new(-0.74, -0.66, 0.10)},
            			{7.735, Vector3.new(-31.37, 28.63, 71.49), 98.0, Vector3.new(-16.8, -19.6, 2.4), "F", Vector3.new(-0.74, -0.66, 0.10)},
            			{7.783, Vector3.new(-32.22, 27.38, 71.60), 97.1, Vector3.new(-16.9, -29.4, 2.2), "F", Vector3.new(-0.73, -0.67, 0.09)},
            			{7.834, Vector3.new(-32.99, 25.81, 71.70), 96.0, Vector3.new(-16.9, -38.4, 1.9), "L", Vector3.new(-0.73, -0.68, 0.08)},
            			{7.868, Vector3.new(-33.62, 25.41, 71.76), 95.5, Vector3.new(-16.9, 4.6, 1.7), "R", Vector3.new(-0.73, -0.68, 0.07)},
            			{7.916, Vector3.new(-34.47, 25.51, 71.84), 95.3, Vector3.new(-16.9, 0.2, 1.6), "R", Vector3.new(-0.73, -0.68, 0.07)},
            			{7.937, Vector3.new(-34.75, 25.48, 71.87), 95.1, Vector3.new(-16.9, -3.1, 1.6), "R", Vector3.new(-0.73, -0.68, 0.06)},
            			{7.984, Vector3.new(-34.98, 25.40, 71.89), 94.3, Vector3.new(-0.0, 0.4, 0.0), "R", Vector3.new(-0.72, -0.69, 0.05)},
            			{8.034, Vector3.new(-34.98, 25.41, 71.89), 93.4, Vector3.new(-0.0, 0.1, 0.0), "R", Vector3.new(-0.70, -0.71, 0.04)},
            		}
            	}
            }



            local function GetCachedMotionRig()
                local char = Player.Character
                if char ~= cachedMotionChar or not cachedMotionHrp or not cachedMotionHrp.Parent or not cachedMotionHum or not cachedMotionHum.Parent then
                    cachedMotionChar = char
                    if char then
                        cachedMotionHrp = char:FindFirstChild("HumanoidRootPart")
                        cachedMotionHum = char:FindFirstChildOfClass("Humanoid")
                    else
                        cachedMotionHrp = nil
                        cachedMotionHum = nil
                    end
                end
                return cachedMotionHrp, cachedMotionHum
            end

            local function StopMotionMonitor()
                motionMonitorToken = motionMonitorToken + 1
                activeMotionStandSpot = nil
            end

            local activeReplayInterruptConns = {}
            local CAM_SYNC_BIND_NAME = "GhostMotionCamSyncHumanV24"
            local camSyncActive = false
            local camSyncTargetLook = nil
            local camSyncTargetYaw = 0
            local camSyncCurYaw = 0
            local camSyncCurPitch = 0
            local camSyncStartedAt = 0
            local camSyncAligned = false

            local function LookVecToYawPitch(vec)
                local u = (vec and vec.Magnitude > 0.001) and vec.Unit or Vector3.new(0, 0, -1)
                local y = math.atan2(-u.X, -u.Z)
                local p = math.asin(math.clamp(u.Y, -0.992, 0.992))
                return y, p
            end

            local function YawPitchToLookVec(yawRad, pitchRad)
                local cp = math.cos(pitchRad)
                return Vector3.new(-math.sin(yawRad) * cp, math.sin(pitchRad), -math.cos(yawRad) * cp)
            end

            local function StopMotionCameraSync()
                camSyncActive = false
                camSyncTargetLook = nil
                camSyncAligned = false
                pcall(function()
                    RunService:UnbindFromRenderStep(CAM_SYNC_BIND_NAME)
                end)
            end

            local function StartMotionCameraSync(initialLook, initialYaw)
                StopMotionCameraSync()
                local cam = workspace.CurrentCamera
                local startLook = (cam and cam.CFrame.LookVector) or Vector3.new(0, 0, -1)
                camSyncTargetLook = (initialLook and initialLook.Magnitude > 0.01) and initialLook.Unit or startLook
                camSyncCurYaw, camSyncCurPitch = LookVecToYawPitch(startLook)
                camSyncTargetYaw = initialYaw or 0
                camSyncStartedAt = os.clock()
                camSyncAligned = false
                camSyncActive = true

                RunService:BindToRenderStep(CAM_SYNC_BIND_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt)
                    if not camSyncActive or not isMotionReplaying then return end
                    local c = workspace.CurrentCamera
                    local hrpNow = cachedMotionHrp
                    if not c or not hrpNow or not hrpNow.Parent or not camSyncTargetLook then return end

                    local look
                    if camSyncAligned then
                        -- بعد ما الكاميرا تاخد وضعيتها في البداية، تمشي بالسرعة الأصلية المتسجلة 100% بدون أي تبطيء (ممتازة للول هوب)
                        look = camSyncTargetLook
                    else
                        local stepDt = math.clamp(dt, 0.001, 0.05)
                        local tgtYaw, tgtPitch = LookVecToYawPitch(camSyncTargetLook)
                        local dYaw = ((tgtYaw - camSyncCurYaw + math.pi) % (2 * math.pi)) - math.pi
                        local dPitch = tgtPitch - camSyncCurPitch
                        local angErr = math.sqrt(dYaw * dYaw + dPitch * dPitch)

                        if angErr <= math.rad(4.0) then
                            camSyncAligned = true
                            look = camSyncTargetLook
                        else
                            -- تحريك كاميرا طبيعي ناعم في بداية الحركة فقط لحد ما تاخد الوضعية الصح
                            local age = os.clock() - camSyncStartedAt
                            local accelRamp = math.clamp(0.28 + (age / 0.06) * 0.72, 0.28, 1.0)
                            local smoothRate = 11.5
                            local maxAngularSpeed = math.rad(460) * accelRamp

                            local desiredStep = angErr * (1 - math.exp(-smoothRate * stepDt))
                            local maxStep = maxAngularSpeed * stepDt
                            local step = math.min(desiredStep, maxStep)
                            local ratio = math.clamp(step / angErr, 0, 1)

                            camSyncCurYaw = camSyncCurYaw + dYaw * ratio
                            camSyncCurPitch = math.clamp(camSyncCurPitch + dPitch * ratio, -math.rad(82), math.rad(82))
                            look = YawPitchToLookVec(camSyncCurYaw, camSyncCurPitch)
                        end
                    end

                    local focusPos = c.Focus.Position
                    local dist = (c.CFrame.Position - focusPos).Magnitude

                    local upVec = Vector3.new(0, 1, 0)
                    if math.abs(look.Y) > 0.995 then
                        local yRad = math.rad(camSyncTargetYaw or 0)
                        upVec = Vector3.new(-math.sin(yRad), 0, -math.cos(yRad))
                    end

                    if dist < 0.85 then
                        local camPos = c.CFrame.Position
                        c.CFrame = CFrame.lookAt(camPos, camPos + look, upVec)
                    else
                        local camPos = focusPos - (look * dist)
                        c.CFrame = CFrame.lookAt(camPos, focusPos, upVec)
                    end
                end)
            end

            local function ClearReplayInterruptConns()
                for _, c in ipairs(activeReplayInterruptConns) do
                    pcall(function() c:Disconnect() end)
                end
                activeReplayInterruptConns = {}
            end

            local function ReleaseVirtualSpace()
                pcall(function()
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
                end)
            end

            local BLOCK_MOVE_KEYS_ACTION = "GhostMotion14BlockMoveKeysV10"
            local isMoveKeysBlocked = false

            local function BindWallhopMoveKeyBlock()
                if isMoveKeysBlocked then return end
                isMoveKeysBlocked = true
                pcall(function()
                    ContextActionService:BindActionAtPriority(
                        BLOCK_MOVE_KEYS_ACTION,
                        function()
                            return Enum.ContextActionResult.Sink
                        end,
                        false,
                        Enum.ContextActionPriority.High.Value + 500,
                        Enum.KeyCode.W,
                        Enum.KeyCode.S,
                        Enum.KeyCode.A,
                        Enum.KeyCode.D,
                        Enum.KeyCode.Up,
                        Enum.KeyCode.Down,
                        Enum.KeyCode.Left,
                        Enum.KeyCode.Right
                    )
                end)
            end

            local function UnbindWallhopMoveKeyBlock()
                if not isMoveKeysBlocked then return end
                isMoveKeysBlocked = false
                pcall(function()
                    ContextActionService:UnbindAction(BLOCK_MOVE_KEYS_ACTION)
                end)
            end

            local function ReadFTFBool(container, key)
                if not container then return false end
                local val = container:FindFirstChild(key)
                return val and val:IsA("BoolValue") and val.Value == true
            end

            local function ReadFTFNum(container, key)
                if not container then return nil end
                local val = container:FindFirstChild(key)
                if val and (val:IsA("NumberValue") or val:IsA("IntValue")) then
                    return val.Value
                end
                return nil
            end

            local function IsConstraintTyingToOther(desc, myChar)
                if desc:IsA("BallSocketConstraint") or desc:IsA("RopeConstraint") then
                    return true
                end
                if desc:IsA("Weld") or desc:IsA("WeldConstraint") then
                    local p0 = desc.Part0
                    local p1 = desc.Part1
                    if p0 and p1 then
                        local in0 = p0:IsDescendantOf(myChar)
                        local in1 = p1:IsDescendantOf(myChar)
                        if in0 ~= in1 then
                            local other = in0 and p1 or p0
                            local otherModel = other:FindFirstAncestorOfClass("Model")
                            if otherModel and otherModel:FindFirstChildOfClass("Humanoid") then
                                return true
                            end
                        end
                    end
                end
                return false
            end

            local function IsHitByBeastOrRagdolled(char, hrp, hum, startHealth, startWalkSpeed, stats, startStatsHealth)
                if not char or not char.Parent or not hrp or not hrp.Parent or not hum or not hum.Parent then return true end
                if hrp.Anchored then return true end
                if hum.Health <= 0 or (startHealth and hum.Health < startHealth - 0.5) then return true end
                if hum.PlatformStand or hum.Sit then return true end
                if startWalkSpeed and startWalkSpeed >= 12 and hum.WalkSpeed > 0 and hum.WalkSpeed < 10 then return true end

                local st = hum:GetState()
                if st == Enum.HumanoidStateType.Ragdoll
                    or st == Enum.HumanoidStateType.FallingDown
                    or st == Enum.HumanoidStateType.Physics
                    or st == Enum.HumanoidStateType.Seated
                    or st == Enum.HumanoidStateType.Dead
                    or st == Enum.HumanoidStateType.GettingUp then
                    return true
                end

                if stats then
                    if ReadFTFBool(stats, "Ragdoll")
                        or ReadFTFBool(stats, "IsRagdoll")
                        or ReadFTFBool(stats, "Captured")
                        or ReadFTFBool(stats, "Frozen") then
                        return true
                    end
                    local curStatHp = ReadFTFNum(stats, "Health")
                    if startStatsHealth and curStatHp and curStatHp < startStatsHealth - 0.5 then
                        return true
                    end
                end

                if char:GetAttribute("Ragdoll") == true
                    or char:GetAttribute("Downed") == true
                    or char:GetAttribute("Stunned") == true
                    or char:GetAttribute("Knocked") == true then
                    return true
                end

                return false
            end

            -- فحص لو فيه باب مقفول (DoorBoard) قدام الشخصية مباشرة يمنع المرور
            local function IsBlockedByClosedDoor(char, fromPos, toPos)
                local dir = toPos - fromPos
                if dir.Magnitude < 0.08 then return false end
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = {char}
                params.IgnoreWater = true
                local res = workspace:Raycast(fromPos, dir, params)
                if res and res.Instance and res.Instance:IsA("BasePart") then
                    if res.Instance.Name == "DoorBoard" and res.Instance.CanCollide then
                        return true
                    end
                end
                return false
            end

            -- اكتشاف دبل جامب FTF الحقيقي في الفريمات (F -> F أو F -> J مع قفزة سرعة مفاجئة لأعلى)
            local function IsDoubleJumpTransition(f1, f2)
                return f1[5] == "F"
                    and (f2[5] == "F" or f2[5] == "J")
                    and (f2[4].Y - f1[4].Y >= 14)
                    and (f2[4].Y >= 18)
            end

            local function CancelMotionReplay(interruptedByGame, reasonMsg, reasonColor)
                StopMotionCameraSync()
                ClearReplayInterruptConns()
                ReleaseVirtualSpace()
                UnbindWallhopMoveKeyBlock()
                isHoldingLoopX = false
                startedByCurrentXPress = false
                lastMotion2XTapTime = 0

                if not isMotionReplaying then
                    currentReplayMotion = nil
                    return
                end
                isMotionReplaying = false
                isHomesteadMotionActive = false
                currentReplayMotion = nil
                motionReplayToken = motionReplayToken + 1

                local _, hum = GetCachedMotionRig()
                if hum and hum.Parent then
                    pcall(function()
                        hum:Move(Vector3.zero, false)
                        if interruptedByGame then
                            hum.AutoRotate = true
                        else
                            hum.AutoRotate = savedMotionAutoRotate
                        end
                    end)
                end

                if reasonMsg then
                    SetStatus(reasonMsg, reasonColor or goldColor)
                end
            end

            local function ClearAllMotionSpots()
                motionScanToken = motionScanToken + 1
                motionHoldStartToken = motionHoldStartToken + 1
                StopMotionMonitor()
                for _, spot in ipairs(activeMotionSpots) do
                    if spot.discPart then pcall(function() spot.discPart:Destroy() end) end
                    if spot.bb then pcall(function() spot.bb:Destroy() end) end
                end
                activeMotionSpots = {}
                activeMotionStandSpot = nil
            end

            local function SetSpotRendered(spot, visible)
                if spot.isVisible == visible then return end
                spot.isVisible = visible
                if visible then
                    if spot.discPart then spot.discPart.Parent = workspace end
                    if spot.bb then spot.bb.Enabled = true end
                else
                    if spot.bb then spot.bb.Enabled = false end
                    if spot.discPart then spot.discPart.Parent = nil end
                end
            end

            local function ApplyMotionCirclesVisibility()
                if hideMotionCircles then
                    for _, spot in ipairs(activeMotionSpots) do
                        SetSpotRendered(spot, false)
                    end
                end
            end

            local function StartMotionMonitor()
                motionMonitorToken = motionMonitorToken + 1
                local myToken = motionMonitorToken

                task.spawn(function()
                    while homesteadMotionsEnabled and motionMonitorToken == myToken do
                        if #activeMotionSpots > 0 and not isMotionReplaying then
                            local hrp, hum = GetCachedMotionRig()
                            if not hrp or not hum or hum.Health <= 0 then
                                activeMotionStandSpot = nil
                                for _, spot in ipairs(activeMotionSpots) do
                                    SetSpotRendered(spot, false)
                                    spot.isOnSpot = false
                                end
                            else
                                local px, py, pz = hrp.Position.X, hrp.Position.Y, hrp.Position.Z
                                local newStandSpot = nil

                                for _, spot in ipairs(activeMotionSpots) do
                                    local sp = spot.standPos
                                    local dx = px - sp.X
                                    local dz = pz - sp.Z
                                    local distSq = dx * dx + dz * dz
                                    local dy = py - sp.Y

                                    local inShowRange = (distSq <= MOTION_SHOW_DIST_SQ) and (dy >= -4.5 and dy <= 8.0)
                                    local shouldShow = inShowRange and (not hideMotionCircles)
                                    SetSpotRendered(spot, shouldShow)

                                    local standing = (distSq <= spot.standRadSq) and (dy >= 1.5 and dy <= 5.0)
                                    if standing ~= spot.isOnSpot then
                                        spot.isOnSpot = standing
                                        local col = standing and MOTION_COLOR_GREEN or MOTION_COLOR_RED
                                        spot.discPart.Color = col
                                        spot.dot.BackgroundColor3 = col
                                        if standing then
                                            if spot.motion.requireHoldToStart then
                                                spot.dot.Size = UDim2.new(0, 68, 0, 26)
                                                spot.label.Text = spot.numStr .. " | هولد X"
                                            else
                                                spot.dot.Size = UDim2.new(0, 48, 0, 26)
                                                spot.label.Text = spot.numStr .. " | X"
                                            end
                                            spot.label.TextColor3 = Color3.fromRGB(10, 15, 25)
                                        else
                                            spot.dot.Size = UDim2.new(0, 26, 0, 26)
                                            spot.label.Text = spot.numStr
                                            spot.label.TextColor3 = Color3.fromRGB(255, 255, 255)
                                        end
                                    end

                                    if standing then
                                        newStandSpot = spot
                                    end
                                end

                                activeMotionStandSpot = newStandSpot
                            end
                        elseif isMotionReplaying then
                            for _, spot in ipairs(activeMotionSpots) do
                                SetSpotRendered(spot, false)
                            end
                        end

                        task.wait(MOTION_CHECK_INTERVAL)
                    end
                end)
            end

            local function FindAllAnchorsFast(root)
                local found = {}
                local missingCount = #HOMESTEAD_MOTIONS

                local boxParams = OverlapParams.new()
                boxParams.FilterType = Enum.RaycastFilterType.Include
                boxParams.FilterDescendantsInstances = {root}

                for i, motion in ipairs(HOMESTEAD_MOTIONS) do
                    local ok, parts = pcall(function()
                        return workspace:GetPartBoundsInBox(CFrame.new(motion.refAnchorPos), Vector3.new(6, 6, 6), boxParams)
                    end)
                    if ok and parts then
                        local bestPart, bestDist = nil, math.huge
                        for _, d in ipairs(parts) do
                            if d:IsA("BasePart") and not d:IsA("Terrain") and motion.matchPart(d) then
                                local dist = (d.Position - motion.refAnchorPos).Magnitude
                                if dist < bestDist then
                                    bestDist = dist
                                    bestPart = d
                                end
                            end
                        end
                        if bestPart then
                            found[i] = bestPart
                            missingCount = missingCount - 1
                        end
                    end
                end

                if missingCount > 0 then
                    local bestDists = {}
                    local descendants = root:GetDescendants()
                    for idx = 1, #descendants do
                        local d = descendants[idx]
                        if d:IsA("BasePart") and not d:IsA("Terrain") then
                            for i, motion in ipairs(HOMESTEAD_MOTIONS) do
                                if not found[i] and motion.matchPart(d) then
                                    local dist = (d.Position - motion.refAnchorPos).Magnitude
                                    if not bestDists[i] or dist < bestDists[i] then
                                        bestDists[i] = dist
                                        found[i] = d
                                    end
                                end
                            end
                        end
                        if idx % 400 == 0 then
                            RunService.Heartbeat:Wait()
                            if not homesteadMotionsEnabled then return nil end
                        end
                    end
                end

                return found
            end

            local function CreateAllMotionSpots()
                ClearAllMotionSpots()
                if not homesteadMotionsEnabled then return end

                motionScanToken = motionScanToken + 1
                local myScanToken = motionScanToken

                task.spawn(function()
                    local root = GetActiveMapRoot()
                    local isHomesteadName = string.find(root.Name:lower(), "homestead", 1, true) ~= nil
                    local anchors = FindAllAnchorsFast(root)

                    if not anchors or not homesteadMotionsEnabled or motionScanToken ~= myScanToken then
                        return
                    end

                    for i, motion in ipairs(HOMESTEAD_MOTIONS) do
                        local anchorPart = anchors[i]
                        if anchorPart or isHomesteadName then
                            local anchorPos = anchorPart and anchorPart.Position or motion.refAnchorPos
                            local mapDelta = anchorPos - motion.refAnchorPos
                            local standOffset = motion.refStandPos - motion.refAnchorPos
                            local standPos = anchorPos + standOffset
                            local numStr = tostring(motion.num or i)

                            local disc = Instance.new("Part")
                            disc.Name = "GhostSpot_" .. numStr .. "_" .. motion.id
                            disc.Shape = Enum.PartType.Cylinder
                            disc.Size = Vector3.new(0.14, 1.55, 1.55)
                            disc.CFrame = CFrame.new(standPos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
                            disc.Anchored = true
                            disc.CanCollide = false
                            disc.CanQuery = false
                            disc.CanTouch = false
                            disc.CastShadow = false
                            disc.Material = Enum.Material.SmoothPlastic
                            disc.Color = MOTION_COLOR_RED
                            disc.Transparency = 0.2
                            disc.Parent = nil

                            local bb = Instance.new("BillboardGui")
                            bb.Name = "GhostSpotDot_" .. numStr .. "_" .. motion.id
                            bb.Adornee = disc
                            bb.Size = UDim2.new(0, 74, 0, 34)
                            bb.StudsOffset = Vector3.new(0, 0.9, 0)
                            bb.AlwaysOnTop = true
                            bb.MaxDistance = 14
                            bb.LightInfluence = 0
                            bb.Active = false
                            bb.Enabled = false
                            bb.Parent = MotionDotsFolder

                            local dot = Instance.new("Frame")
                            dot.Size = UDim2.new(0, 26, 0, 26)
                            dot.Position = UDim2.new(0.5, 0, 0.5, 0)
                            dot.AnchorPoint = Vector2.new(0.5, 0.5)
                            dot.BackgroundColor3 = MOTION_COLOR_RED
                            dot.BorderSizePixel = 0
                            dot.Parent = bb
                            Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

                            local dotStroke = Instance.new("UIStroke", dot)
                            dotStroke.Color = Color3.fromRGB(0, 0, 0)
                            dotStroke.Thickness = 2

                            local dotText = Instance.new("TextLabel")
                            dotText.Size = UDim2.new(1, 0, 1, 0)
                            dotText.BackgroundTransparency = 1
                            dotText.Text = numStr
                            dotText.TextColor3 = Color3.fromRGB(255, 255, 255)
                            dotText.Font = Enum.Font.GothamBold
                            dotText.TextSize = 13
                            dotText.Parent = dot

                            table.insert(activeMotionSpots, {
                                motion = motion,
                                numStr = numStr,
                                anchorPart = anchorPart,
                                mapDelta = mapDelta,
                                standPos = standPos,
                                standRadSq = motion.standRadiusXZ * motion.standRadiusXZ,
                                discPart = disc,
                                bb = bb,
                                dot = dot,
                                label = dotText,
                                isVisible = false,
                                isOnSpot = false
                            })
                        end
                    end

                    if #activeMotionSpots > 0 and homesteadMotionsEnabled and motionScanToken == myScanToken then
                        SetStatus("جاهز | " .. tostring(#activeMotionSpots) .. " نقاط نشطة في الماب", onColor)
                        StartMotionMonitor()
                    else
                        SetStatus("في انتظار ماب Homestead...", goldColor)
                    end
                end)
            end

            local function LerpMotionAngleDeg(a, b, alpha)
                local diff = ((b - a + 180) % 360) - 180
                return a + diff * alpha
            end

            -- ==========================================
            -- محرك تشغيل الحركات (دقة 100% + أنيميشن طبيعي + دبل جامب اللعبة الحقيقي + إيقاف عند ضربة البيست)
            -- ==========================================
            local function PlayHomesteadMotion(spot)
                if not homesteadMotionsEnabled or isMotionReplaying or not spot then return end

                local char = Player.Character
                local hrp, hum = GetCachedMotionRig()
                if not char or not hrp or not hum or hum.Health <= 0 then return end

                local stats = Player:FindFirstChild("TempPlayerStatsModule") or char:FindFirstChild("TempPlayerStatsModule")
                local startHealth = hum.Health
                local startWalkSpeed = hum.WalkSpeed
                local startStatsHealth = ReadFTFNum(stats, "Health")

                if IsHitByBeastOrRagdolled(char, hrp, hum, startHealth, startWalkSpeed, stats, startStatsHealth) then
                    SetStatus("مرفوض: أنت مضروب أو في وضع سقوط!", offColor)
                    return
                end

                isMotionReplaying = true
                isHomesteadMotionActive = true
                currentReplayMotion = spot.motion
                isHoldingLoopX = false
                lastMotion2XTapTime = 0
                motionReplayToken = motionReplayToken + 1
                local myToken = motionReplayToken
                local wasInterrupted = false

                ClearReplayInterruptConns()

                local function TriggerInterrupt(reason, col)
                    if motionReplayToken ~= myToken then return end
                    wasInterrupted = true
                    CancelMotionReplay(true, reason, col)
                end

                -- مستشعرات فورية لضربة البيست والـ Ragdoll والتجميد والربط
                table.insert(activeReplayInterruptConns, hum.HealthChanged:Connect(function(newHp)
                    if newHp < startHealth - 0.5 then
                        TriggerInterrupt("توقفت: ضربة البيست (Health)!", offColor)
                    end
                end))
                table.insert(activeReplayInterruptConns, hum:GetPropertyChangedSignal("PlatformStand"):Connect(function()
                    if hum.PlatformStand then
                        TriggerInterrupt("توقفت: ضربة البيست (Ragdoll)!", offColor)
                    end
                end))
                table.insert(activeReplayInterruptConns, hum:GetPropertyChangedSignal("Sit"):Connect(function()
                    if hum.Sit then
                        TriggerInterrupt("توقفت: حالة جلوس/سقوط!", offColor)
                    end
                end))
                table.insert(activeReplayInterruptConns, hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
                    if startWalkSpeed >= 12 and hum.WalkSpeed > 0 and hum.WalkSpeed < 10 then
                        TriggerInterrupt("توقفت: سقوط/زحف (ضربة البيست)!", offColor)
                    end
                end))
                table.insert(activeReplayInterruptConns, hum.StateChanged:Connect(function(_, newState)
                    if newState == Enum.HumanoidStateType.Ragdoll
                        or newState == Enum.HumanoidStateType.FallingDown
                        or newState == Enum.HumanoidStateType.Physics
                        or newState == Enum.HumanoidStateType.Seated
                        or newState == Enum.HumanoidStateType.Dead then
                        TriggerInterrupt("توقفت: ضربة البيست!", offColor)
                    end
                end))
                table.insert(activeReplayInterruptConns, char.DescendantAdded:Connect(function(desc)
                    if IsConstraintTyingToOther(desc, char) then
                        TriggerInterrupt("توقفت: البيست مسكك / ضربك!", offColor)
                    end
                end))

                if stats then
                    for _, key in ipairs({"Ragdoll", "IsRagdoll", "Captured", "Frozen"}) do
                        local bv = stats:FindFirstChild(key)
                        if bv and bv:IsA("BoolValue") then
                            table.insert(activeReplayInterruptConns, bv.Changed:Connect(function(val)
                                if val == true then
                                    TriggerInterrupt("توقفت: ضربة البيست (" .. key .. ")!", offColor)
                                end
                            end))
                        end
                    end
                    local hpVal = stats:FindFirstChild("Health")
                    if hpVal and (hpVal:IsA("NumberValue") or hpVal:IsA("IntValue")) then
                        table.insert(activeReplayInterruptConns, hpVal.Changed:Connect(function(val)
                            if startStatsHealth and val < startStatsHealth - 0.5 then
                                TriggerInterrupt("توقفت: ضربة البيست!", offColor)
                            end
                        end))
                    end
                end

                for _, s in ipairs(activeMotionSpots) do
                    SetSpotRendered(s, false)
                end

                local motion = spot.motion
                local frames = motion.frames
                local delta = spot.mapDelta
                local totalTime = frames[#frames][1]
                savedMotionAutoRotate = hum.AutoRotate

                SetStatus("جاري تشغيل: " .. spot.numStr .. " - " .. motion.displayName, accentColor)

                task.spawn(function()
                    local completedNaturally = false

                    pcall(function()
                        hum.AutoRotate = false
                        local cam = workspace.CurrentCamera
                        local isFirstPerson = cam and (
                            (cam.CFrame.Position - cam.Focus.Position).Magnitude < 1.25
                            or (cam.CFrame.Position - hrp.Position).Magnitude < 3.0
                        )
                        if motion.syncCamera or isFirstPerson then
                            StartMotionCameraSync(frames[1][6], frames[1][3])
                        end

                        -- دمج ناعم من مكان وقوفك الفعلي لبداية الحركة عشان مفيش خطفة مفاجئة
                        local startPosTarget = frames[1][2] + delta
                        local blendOffset = hrp.Position - startPosTarget
                        local blendDuration = math.clamp(blendOffset.Magnitude * 0.055, 0, 0.12)
                        local blendStartTime = os.clock()

                        local isInfiniteWallhop = motion.infiniteWallhopLoopAD == true
                        local wallhopInEndLoop = false
                        local wallhopDriftX = 0
                        local wallhopSteerVelX = 0
                        local wallhopADSpeed = motion.wallhopADSpeed or 9.5
                        local wallhopSteerMinIdx = motion.wallhopSteerMinIdx or 61
                        local tailStartIdx = motion.endLoopStartIdx or math.max(1, #frames - 8)
                        local tailStartT = frames[tailStartIdx][1]
                        local tailSpanT = math.max(0.001, totalTime - tailStartT)
                        local tailCycleDX = frames[#frames][2].X - frames[tailStartIdx][2].X
                        if isInfiniteWallhop then
                            BindWallhopMoveKeyBlock()
                        end
                        local startClock = os.clock()
                        local handledStepIdx = 0
                        local lastSyncedState = nil
                        local idx = 1

                        local lastAppliedPos = nil
                        local lastAppliedVel = Vector3.zero
                        local lastTickClock = os.clock()
                        local motionStartedAt = os.clock()
                        local wasLoopingNow = false
                        local loopSegs = motion.holdLoopSegments

                        while homesteadMotionsEnabled and isMotionReplaying and motionReplayToken == myToken do
                            local now = os.clock()
                            local dt = math.clamp(now - lastTickClock, 0.001, 0.1)
                            lastTickClock = now

                            if IsHitByBeastOrRagdolled(char, hrp, hum, startHealth, startWalkSpeed, stats, startStatsHealth) then
                                TriggerInterrupt("توقفت: ضربة البيست!", offColor)
                                return
                            end

                            -- لو السيرفر أو البيست شدّك أو طيّرك بعيد عن آخر مكان بشكل مفاجئ -> إيقاف فوري
                            if lastAppliedPos then
                                local expectedPos = lastAppliedPos + (lastAppliedVel * dt)
                                if (hrp.Position - expectedPos).Magnitude > 5.5 then
                                    TriggerInterrupt("توقفت: ارتداد/ضربة خارجية!", offColor)
                                    return
                                end
                            end

                            -- دعم تكرار الحركة الحالية أثناء الهولد على X في الحركة 2 (RoofMotion)
                            local holdingLoopActive = false
                            if loopSegs then
                                if startedByCurrentXPress and (now - motionStartedAt) >= 0.45 and UIS:IsKeyDown(MOTION_TRIGGER_KEY) then
                                    isHoldingLoopX = true
                                end
                                if isHoldingLoopX and not UIS:IsKeyDown(MOTION_TRIGGER_KEY) then
                                    isHoldingLoopX = false
                                end
                                holdingLoopActive = isHoldingLoopX
                            end

                            local elapsed = now - startClock

                            if loopSegs and holdingLoopActive then
                                for _, seg in ipairs(loopSegs) do
                                    if idx >= seg[1] and idx < seg[2] then
                                        if elapsed >= frames[seg[2]][1] then
                                            local loopStartF = frames[seg[1]]
                                            local loopStartPos = loopStartF[2] + delta
                                            blendOffset = hrp.Position - loopStartPos
                                            blendDuration = 0.055
                                            blendStartTime = now
                                            startClock = now - loopStartF[1]
                                            elapsed = loopStartF[1]
                                            idx = seg[1]
                                            handledStepIdx = seg[1] - 1
                                            lastSyncedState = nil
                                            lastAppliedPos = hrp.Position
                                            lastAppliedVel = loopStartF[4]
                                            lastTickClock = now
                                            hum:ChangeState(Enum.HumanoidStateType.Landed)
                                            if not wasLoopingNow then
                                                wasLoopingNow = true
                                                SetStatus("تكرار الحركة الحالية (ارفع X للإكمال)", goldColor)
                                            end
                                        end
                                        break
                                    end
                                end
                            elseif wasLoopingNow then
                                wasLoopingNow = false
                                SetStatus("استكمال: " .. spot.numStr .. " - " .. motion.displayName, accentColor)
                            end

                            -- دعم خاص للحركة 14: تكرار مستمر للـ Wallhop بعد رفع اليد، استجابة لـ A و D فقط وتجاهل S، والإلغاء بـ X
                            local function WrapInfiniteWallhop(nowClock)
                                local tailStartF = frames[tailStartIdx]
                                local targetStartPos = tailStartF[2] + delta + Vector3.new(wallhopDriftX, 0, 0)
                                blendOffset = hrp.Position - targetStartPos
                                blendDuration = 0.045
                                blendStartTime = nowClock
                                startClock = nowClock - tailStartT
                                elapsed = tailStartT
                                idx = tailStartIdx
                                handledStepIdx = tailStartIdx - 1
                                lastSyncedState = nil
                                lastAppliedPos = hrp.Position
                                lastAppliedVel = Vector3.new(tailStartF[4].X + wallhopSteerVelX, tailStartF[4].Y, tailStartF[4].Z)
                                lastTickClock = nowClock
                                hum:ChangeState(Enum.HumanoidStateType.Landed)
                                if not wallhopInEndLoop then
                                    wallhopInEndLoop = true
                                    SetStatus("ول هوب مستمر (A/D للتحرك | X للإلغاء)", goldColor)
                                end
                            end

                            wallhopSteerVelX = 0
                            if isInfiniteWallhop then
                                if wallhopInEndLoop or idx >= wallhopSteerMinIdx then
                                    local holdA = UIS:IsKeyDown(Enum.KeyCode.A)
                                    local holdD = UIS:IsKeyDown(Enum.KeyCode.D)
                                    if holdA ~= holdD then
                                        local camNow = workspace.CurrentCamera
                                        local camRightX = (camNow and camNow.CFrame.RightVector.X) or -1
                                        local rightSign = (math.abs(camRightX) >= 0.25) and ((camRightX >= 0) and 1 or -1) or -1
                                        local steerSign = holdD and rightSign or (-rightSign)
                                        wallhopSteerVelX = steerSign * wallhopADSpeed
                                        wallhopDriftX = wallhopDriftX + (wallhopSteerVelX * dt)
                                    end
                                end

                                if elapsed >= totalTime then
                                    WrapInfiniteWallhop(now)
                                end
                            end

                            if elapsed >= totalTime then
                                completedNaturally = true
                                break
                            end

                            while idx < (#frames - 1) and elapsed >= frames[idx + 1][1] do
                                idx = idx + 1
                            end

                            -- فحص الدبل جامب الحقيقي وتحديث حالات الأنيميشن لكل خطوة انتقالية بدون تفويت
                            if idx > handledStepIdx then
                                local fromStep = math.max(1, handledStepIdx + 1)
                                handledStepIdx = idx

                                for stepIdx = fromStep, idx do
                                    local sf1 = frames[stepIdx]
                                    local sf2 = frames[stepIdx + 1]
                                    if sf1 and sf2 then
                                        if motion.useRealDoubleJump and IsDoubleJumpTransition(sf1, sf2) then
                                            -- بوابة الدبل جامب الحقيقي: نترك الفيزياء للعبة ونبعت ضغطة Space حقيقية
                                            -- عشان يلتزم بالـ Delay بتاع FTF بالمللي!
                                            hrp.CFrame = CFrame.new(sf1[2] + delta) * CFrame.Angles(0, math.rad(sf1[3]), 0)
                                            hrp.AssemblyLinearVelocity = sf1[4]
                                            if hum:GetState() ~= Enum.HumanoidStateType.Freefall then
                                                hum:ChangeState(Enum.HumanoidStateType.Freefall)
                                            end

                                            -- لو Space مضغوطة فعلياً، نفكها فريم واحد عشان اللعبة تحس بالضغطة الجديدة
                                            if UIS:IsKeyDown(Enum.KeyCode.Space) then
                                                ReleaseVirtualSpace()
                                                RunService.Heartbeat:Wait()
                                            end

                                            if not (homesteadMotionsEnabled and isMotionReplaying and motionReplayToken == myToken) then
                                                return
                                            end
                                            if IsHitByBeastOrRagdolled(char, hrp, hum, startHealth, startWalkSpeed, stats, startStatsHealth) then
                                                TriggerInterrupt("توقفت: ضربة البيست!", offColor)
                                                return
                                            end

                                            local preVy = hrp.AssemblyLinearVelocity.Y
                                            local minVy = preVy
                                            local djStart = os.clock()
                                            local triedSignal = false
                                            local releasedSpace = false
                                            local djConfirmed = false

                                            -- إرسال ضغطة Space حقيقية للعبة
                                            pcall(function()
                                                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                                            end)

                                            while homesteadMotionsEnabled and isMotionReplaying and motionReplayToken == myToken and (os.clock() - djStart) < 0.16 do
                                                if IsHitByBeastOrRagdolled(char, hrp, hum, startHealth, startWalkSpeed, stats, startStatsHealth) then
                                                    ReleaseVirtualSpace()
                                                    TriggerInterrupt("توقفت: ضربة البيست!", offColor)
                                                    return
                                                end

                                                local waitAge = os.clock() - djStart
                                                if waitAge >= 0.05 and not releasedSpace then
                                                    releasedSpace = true
                                                    ReleaseVirtualSpace()
                                                end

                                                local vy = hrp.AssemblyLinearVelocity.Y
                                                if vy < minVy then minVy = vy end

                                                -- لو اللعبة فعّلت الدبل جامب فعلاً السرعة الرأسية هتنط فجأة لفوق (+12 أو أكتر)
                                                if (vy - minVy) >= 12 or (preVy < 12 and vy >= 20) then
                                                    djConfirmed = true
                                                    break
                                                end

                                                -- محاولة احتياطية عبر JumpRequest (تخضع لنفس الـ Delay بتاع اللعبة)
                                                if waitAge >= 0.045 and not triedSignal then
                                                    triedSignal = true
                                                    if type(firesignal) == "function" then
                                                        pcall(firesignal, UIS.JumpRequest)
                                                    end
                                                end

                                                RunService.Heartbeat:Wait()
                                            end

                                            ReleaseVirtualSpace()

                                            if not djConfirmed then
                                                -- اللعبة رفضت الدبل جامب (لسه في الـ Delay) -> الحركة تفشل وتقع طبيعي!
                                                TriggerInterrupt("فشل: الدبل جامب في وقت الانتظار (Delay)!", goldColor)
                                                return
                                            end

                                            SetStatus("دبل جامب حقيقي ✓ | حركة " .. spot.numStr, onColor)

                                            -- دمج ناعم من موقعك بعد قفزة اللعبة لمسار الفريم التالي بدون أي نطة/خطفة
                                            local resumeTarget = sf2[2] + delta
                                            blendOffset = hrp.Position - resumeTarget
                                            blendDuration = 0.08
                                            blendStartTime = os.clock()
                                            startClock = os.clock() - sf2[1]
                                            lastAppliedPos = hrp.Position
                                            lastAppliedVel = hrp.AssemblyLinearVelocity
                                            lastTickClock = os.clock()
                                            idx = math.min(#frames - 1, stepIdx + 1)
                                            break
                                        end

                                        -- مزامنة حالات الـ Humanoid الحقيقية عشان الأنيميشن وريسيت الدبل جامب بعد الهبوط
                                        local nextSt = sf2[5]
                                        if nextSt ~= lastSyncedState then
                                            lastSyncedState = nextSt
                                            if nextSt == "J" then
                                                hum:ChangeState(Enum.HumanoidStateType.Jumping)
                                            elseif nextSt == "L" then
                                                hum:ChangeState(Enum.HumanoidStateType.Landed)
                                            elseif nextSt == "R" and sf1[5] == "L" then
                                                hum:ChangeState(Enum.HumanoidStateType.Running)
                                            elseif nextSt == "C" then
                                                hum:ChangeState(Enum.HumanoidStateType.Climbing)
                                            elseif nextSt == "F" and sf1[5] == "J" then
                                                hum:ChangeState(Enum.HumanoidStateType.Freefall)
                                            end
                                        end
                                    end
                                end
                            end

                            -- إعادة حساب الفريم الحالي بعد أي تعديل في startClock
                            elapsed = os.clock() - startClock
                            if elapsed >= totalTime then
                                if isInfiniteWallhop then
                                    WrapInfiniteWallhop(os.clock())
                                else
                                    completedNaturally = true
                                    break
                                end
                            end
                            while idx < (#frames - 1) and elapsed >= frames[idx + 1][1] do
                                idx = idx + 1
                            end

                            local f1 = frames[idx]
                            local f2 = frames[idx + 1]
                            local span = math.max(0.001, f2[1] - f1[1])
                            local alpha = math.clamp((elapsed - f1[1]) / span, 0, 1)

                            local rawPos = f1[2]:Lerp(f2[2], alpha) + delta
                            local yaw = LerpMotionAngleDeg(f1[3], f2[3], alpha)
                            local vel = f1[4]:Lerp(f2[4], alpha)
                            local camLook = f1[6]:Lerp(f2[6], alpha)

                            if isInfiniteWallhop then
                                local loopCancelDriftX = 0
                                if wallhopInEndLoop then
                                    local loopProg = math.clamp((elapsed - tailStartT) / tailSpanT, 0, 1)
                                    loopCancelDriftX = -(loopProg * tailCycleDX)
                                end
                                if wallhopDriftX ~= 0 or loopCancelDriftX ~= 0 then
                                    rawPos = rawPos + Vector3.new(wallhopDriftX + loopCancelDriftX, 0, 0)
                                end
                                if wallhopSteerVelX ~= 0 then
                                    vel = Vector3.new(vel.X + wallhopSteerVelX, vel.Y, vel.Z)
                                end
                            end

                            -- تطبيق الدمج الناعم عند البداية أو بعد الدبل جامب
                            local pos = rawPos
                            if blendDuration > 0 then
                                local bAlpha = math.clamp((os.clock() - blendStartTime) / blendDuration, 0, 1)
                                if bAlpha < 1 then
                                    pos = rawPos + blendOffset * (1 - bAlpha)
                                else
                                    blendDuration = 0
                                end
                            end

                            -- فحص لو فيه باب مقفول (DoorBoard) يعترض الحركة
                            if lastAppliedPos and IsBlockedByClosedDoor(char, lastAppliedPos, pos) then
                                TriggerInterrupt("توقفت: باب مغلق في الطريق!", goldColor)
                                return
                            end

                            -- تحريك أنيميشن المشي/الجري الحقيقي بالتوازي عشان الشخصية تبان بتتحرك بنفسها طبيعي
                            local horizVel = Vector3.new(vel.X, 0, vel.Z)
                            if f1[5] == "R" and horizVel.Magnitude > 1.0 then
                                hum:Move(horizVel.Unit, false)
                            elseif f1[5] == "C" then
                                local lookXZ = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
                                if lookXZ.Magnitude > 0.01 then hum:Move(lookXZ.Unit, false) end
                            else
                                hum:Move(Vector3.zero, false)
                            end

                            hrp.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0)
                            hrp.AssemblyLinearVelocity = vel
                            lastAppliedPos = pos
                            lastAppliedVel = vel

                            if camSyncActive then
                                if camLook.Magnitude > 0.01 then
                                    camSyncTargetLook = camLook.Unit
                                end
                                camSyncTargetYaw = yaw
                            end

                            RunService.Heartbeat:Wait()
                        end

                        if completedNaturally and not wasInterrupted and homesteadMotionsEnabled and isMotionReplaying and motionReplayToken == myToken and hrp.Parent and hum.Parent then
                            local lastF = frames[#frames]
                            hrp.CFrame = CFrame.new(lastF[2] + delta) * CFrame.Angles(0, math.rad(lastF[3]), 0)
                            hrp.AssemblyLinearVelocity = motion.stopVelocityAtEnd and Vector3.zero or lastF[4]
                            hum:Move(Vector3.zero, false)
                            SetStatus("تمت الحركة " .. spot.numStr .. " بنجاح ✓", onColor)
                        end
                    end)

                    if motionReplayToken == myToken then
                        StopMotionCameraSync()
                        ClearReplayInterruptConns()
                        ReleaseVirtualSpace()
                        UnbindWallhopMoveKeyBlock()
                        if hum and hum.Parent then
                            pcall(function()
                                hum:Move(Vector3.zero, false)
                                hum.AutoRotate = savedMotionAutoRotate
                            end)
                        end
                        isMotionReplaying = false
                        isHomesteadMotionActive = false
                        currentReplayMotion = nil
                        isHoldingLoopX = false
                        startedByCurrentXPress = false
                        lastMotion2XTapTime = 0
                    end
                end)
            end


            table.insert(GlobalConnections, UIS.InputBegan:Connect(function(input, gameProcessed)
                if not homesteadMotionsEnabled or gameProcessed or UIS:GetFocusedTextBox() then return end
                if input.KeyCode == MOTION_TRIGGER_KEY then
                    if isMotionReplaying then
                        local curM = currentReplayMotion
                        if curM and curM.doubleTapXCancel then
                            -- الحركة 2: ضغطتين X سريعة = إلغاء | هولد X = تكرار الحركة الحالية
                            local nowT = os.clock()
                            if lastMotion2XTapTime > 0 and (nowT - lastMotion2XTapTime) <= DOUBLE_TAP_X_WINDOW then
                                lastMotion2XTapTime = 0
                                isHoldingLoopX = false
                                CancelMotionReplay(false)
                            else
                                lastMotion2XTapTime = nowT
                                isHoldingLoopX = true
                            end
                        elseif curM and curM.allowXCancel == false then
                            -- الحركات المقفولة ضد الإلغاء بـ X (3-7، 10، 11، 12)
                            return
                        else
                            CancelMotionReplay(false)
                        end
                    elseif activeMotionStandSpot then
                        local targetSpot = activeMotionStandSpot
                        if targetSpot.motion.requireHoldToStart then
                            motionHoldStartToken = motionHoldStartToken + 1
                            local myHoldToken = motionHoldStartToken
                            local holdDur = targetSpot.motion.holdStartDuration or 0.28
                            local pressStart = os.clock()

                            task.spawn(function()
                                while homesteadMotionsEnabled and not isMotionReplaying and motionHoldStartToken == myHoldToken do
                                    if not UIS:IsKeyDown(MOTION_TRIGGER_KEY) or activeMotionStandSpot ~= targetSpot then
                                        return
                                    end
                                    if (os.clock() - pressStart) >= holdDur then
                                        if homesteadMotionsEnabled and not isMotionReplaying and motionHoldStartToken == myHoldToken and activeMotionStandSpot == targetSpot then
                                            startedByCurrentXPress = true
                                            PlayHomesteadMotion(targetSpot)
                                        end
                                        return
                                    end
                                    RunService.Heartbeat:Wait()
                                end
                            end)
                        else
                            startedByCurrentXPress = true
                            PlayHomesteadMotion(targetSpot)
                        end
                    end
                end
            end))

            table.insert(GlobalConnections, UIS.InputEnded:Connect(function(input)
                if input.KeyCode == MOTION_TRIGGER_KEY then
                    motionHoldStartToken = motionHoldStartToken + 1
                    startedByCurrentXPress = false
                    isHoldingLoopX = false
                end
            end))

            table.insert(GlobalConnections, UIS.WindowFocusReleased:Connect(function()
                motionHoldStartToken = motionHoldStartToken + 1
                startedByCurrentXPress = false
                isHoldingLoopX = false
            end))

            local motionCurrentMapObj = ReplicatedStorage:FindFirstChild("CurrentMap")
            if motionCurrentMapObj and motionCurrentMapObj:IsA("ObjectValue") then
                table.insert(GlobalConnections, motionCurrentMapObj.Changed:Connect(function()
                    CancelMotionReplay(false)
                    ClearAllMotionSpots()
                    if homesteadMotionsEnabled then
                        task.delay(0.8, function()
                            if homesteadMotionsEnabled then
                                CreateAllMotionSpots()
                            end
                        end)
                    end
                end))
            end

            local function Cleanup()
                homesteadMotionsEnabled = false
                CancelMotionReplay(false)
                ClearAllMotionSpots()
            end

            local HomesteadMotionsCard = CreateToggleCard(
                ContentFrame_Scripts,
                "حركات Homestead (1-16) [X]",
                "يشغّل الـ 16 حركة المسجلة مرقّمة بدبل جامب اللعبة الحقيقي وتحريك كاميرا طبيعي — X تشغيل/إلغاء.",
                function(state)
                    homesteadMotionsEnabled = state
                    if state then
                        CreateAllMotionSpots()
                    else
                        CancelMotionReplay(false)
                        ClearAllMotionSpots()
                    end
                end,
                nil,
                76
            )

            -- زر (اختفاء / ظهور) داخل نفس المربع لإخفاء الدوائر مع بقاء زر X شغال في أماكنها
            local HideCirclesBtn = Instance.new("TextButton")
            HideCirclesBtn.Name = "HideCirclesBtn"
            HideCirclesBtn.Size = UDim2.new(0, 68, 0, 24)
            HideCirclesBtn.Position = UDim2.new(0, 108, 0.5, -12)
            HideCirclesBtn.BackgroundColor3 = Color3.fromRGB(24, 38, 66)
            HideCirclesBtn.Text = "اختفاء"
            HideCirclesBtn.TextColor3 = accentColor
            HideCirclesBtn.Font = Enum.Font.GothamBold
            HideCirclesBtn.TextSize = 11
            HideCirclesBtn.AutoButtonColor = false
            HideCirclesBtn.Active = true
            HideCirclesBtn.ZIndex = 15
            HideCirclesBtn.Parent = HomesteadMotionsCard
            Instance.new("UICorner", HideCirclesBtn).CornerRadius = UDim.new(0, 6)

            local HideCirclesStroke = Instance.new("UIStroke")
            HideCirclesStroke.Color = accentColor
            HideCirclesStroke.Transparency = 0.45
            HideCirclesStroke.Thickness = 1
            HideCirclesStroke.Parent = HideCirclesBtn

            HideCirclesBtn.MouseEnter:Connect(function()
                pcall(function()
                    local hoverBg = hideMotionCircles and Color3.fromRGB(82, 62, 24) or Color3.fromRGB(32, 54, 92)
                    TS:Create(HideCirclesBtn, tweenInfoFast, {BackgroundColor3 = hoverBg}):Play()
                end)
            end)
            HideCirclesBtn.MouseLeave:Connect(function()
                pcall(function()
                    local baseBg = hideMotionCircles and Color3.fromRGB(62, 46, 18) or Color3.fromRGB(24, 38, 66)
                    TS:Create(HideCirclesBtn, tweenInfoFast, {BackgroundColor3 = baseBg}):Play()
                end)
            end)

            HideCirclesBtn.MouseButton1Click:Connect(function()
                hideMotionCircles = not hideMotionCircles
                if hideMotionCircles then
                    HideCirclesBtn.Text = "ظهور"
                    pcall(function()
                        TS:Create(HideCirclesBtn, tweenInfoFast, {BackgroundColor3 = Color3.fromRGB(62, 46, 18), TextColor3 = goldColor}):Play()
                        TS:Create(HideCirclesStroke, tweenInfoFast, {Color = goldColor}):Play()
                    end)
                    ApplyMotionCirclesVisibility()
                else
                    HideCirclesBtn.Text = "اختفاء"
                    pcall(function()
                        TS:Create(HideCirclesBtn, tweenInfoFast, {BackgroundColor3 = Color3.fromRGB(24, 38, 66), TextColor3 = accentColor}):Play()
                        TS:Create(HideCirclesStroke, tweenInfoFast, {Color = accentColor}):Play()
                    end)
                end
            end)

            return Cleanup
        end)()

        -- =========================================================
        -- [ نظام إخفاء صوت النط Silent Jump V4 (FTF) - مطابق لتسجيل أنيميشن الماب + اختصار U ]
        -- =========================================================
        local CleanupSilentJump = (function()
            local sjEnabled = false
            local lastJumpTime = 0
            local takeoffAt = 0
            local runningSince = 0
            local JUMP_COOLDOWN = 0.20
            local JUMP_TO_FALL_DELAY = 0.29
            local JUMP_FADE_IN = 0.10
            local FALL_TRANSITION = 0.30
            local LAND_FADE_OUT = 0.10
            local HOLD_RUNNING_DELAY = 0.015

            local SJConnections = {}
            local SJCharConnections = {}

            local currentHum = nil
            local currentAnimator = nil
            local jumpTracks = {}
            local jumpSlot = 0
            local activeJumpTrack = nil
            local fallTrack = nil
            local fallAnimIdNum = nil
            local walkAnimIdNum = nil
            local idleAnimIdNums = {}

            local jumpToken = 0
            local isSilentAirborne = false
            local jumpTransitionedToFall = false
            local wasAirborne = false
            local prevVy = 0

            local function ExtractAssetId(id)
                if not id then return nil end
                return tostring(id):match("%d+")
            end

            local function IsOurTrack(track)
                return track == fallTrack or track == jumpTracks[1] or track == jumpTracks[2]
            end

            local function IsFallTrack(track)
                if not track then return false end
                local anim = track.Animation
                if anim then
                    local num = ExtractAssetId(anim.AnimationId)
                    if fallAnimIdNum and num and num == fallAnimIdNum then
                        return true
                    end
                end
                local tName = tostring(track.Name):lower()
                return string.find(tName, "fall", 1, true) ~= nil
            end

            local function IsLocomotionTrack(track)
                if not track or IsOurTrack(track) then return false end
                local anim = track.Animation
                if anim then
                    local num = ExtractAssetId(anim.AnimationId)
                    if num then
                        if walkAnimIdNum and num == walkAnimIdNum then return true end
                        if idleAnimIdNums[num] then return true end
                    end
                end
                local tName = tostring(track.Name):lower()
                return string.find(tName, "walk", 1, true) ~= nil
                    or string.find(tName, "run", 1, true) ~= nil
                    or string.find(tName, "idle", 1, true) ~= nil
                    or string.find(tName, "animation1", 1, true) ~= nil
                    or string.find(tName, "animation2", 1, true) ~= nil
            end

            local function StopAllOurTracks(fadeTime)
                local fade = fadeTime or LAND_FADE_OUT
                for i = 1, #jumpTracks do
                    local jt = jumpTracks[i]
                    if jt then
                        pcall(function()
                            if jt.IsPlaying then jt:Stop(fade) end
                        end)
                    end
                end
                pcall(function()
                    if fallTrack and fallTrack.IsPlaying then
                        fallTrack:Stop(fade)
                    end
                end)
                activeJumpTrack = nil
            end

            local function ClearSJCharConnections()
                for _, c in ipairs(SJCharConnections) do
                    pcall(function() c:Disconnect() end)
                end
                SJCharConnections = {}
            end

            local function IsBlockedState(char, hrp, hum)
                if not char or not hrp or not hum then return true end
                if hum.Health <= 0 or hum.PlatformStand or hum.Sit or hrp.Anchored then
                    return true
                end
                local stats = Player:FindFirstChild("TempPlayerStatsModule") or char:FindFirstChild("TempPlayerStatsModule")
                if stats then
                    for _, key in ipairs({"Ragdoll", "IsRagdoll", "Captured", "Frozen"}) do
                        local bv = stats:FindFirstChild(key)
                        if bv and bv:IsA("BoolValue") and bv.Value == true then
                            return true
                        end
                    end
                end
                return false
            end

            local function GetExactJumpVelocity(hum)
                if hum.UseJumpPower then
                    return hum.JumpPower
                elseif hum.JumpHeight > 0 then
                    return math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
                end
                return 0
            end

            local function ApplyJumpStateLock(hum, state)
                if not hum or not hum.Parent then return end
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, not state)
                end)
            end

            -- تشغيل تسلسل أنيميشن النط الحقيقي بالمللي (نفس تسجيل FTF: Core + Looped=false + FadeIn 0.1 + انتقال للسقوط بعد 0.29s بـ Fade 0.3)
            local function PlayExactJumpSequence(now)
                jumpToken = jumpToken + 1
                local myToken = jumpToken
                isSilentAirborne = true
                jumpTransitionedToFall = false

                -- إيقاف أنيميشن المشي/الوقوف بـ Fade 0.1 وإلغاء أي FallAnim مبكر من اللعبة
                if currentAnimator then
                    pcall(function()
                        for _, t in ipairs(currentAnimator:GetPlayingAnimationTracks()) do
                            if not IsOurTrack(t) then
                                if IsFallTrack(t) then
                                    t:AdjustWeight(0, 0)
                                    t:Stop(0)
                                elseif IsLocomotionTrack(t) then
                                    t:Stop(JUMP_FADE_IN)
                                end
                            end
                        end
                    end)
                end

                pcall(function()
                    if fallTrack and fallTrack.IsPlaying then
                        fallTrack:Stop(LAND_FADE_OUT)
                    end
                end)

                -- استخدام تراك جديد من البول (2 slots) مع تصفير TimePosition عشان النط المتتالي يعمل Cross-fade مطابق للطبيعي
                if #jumpTracks >= 2 then
                    local prevTrack = activeJumpTrack
                    jumpSlot = (jumpSlot % #jumpTracks) + 1
                    local nextTrack = jumpTracks[jumpSlot]

                    if prevTrack and prevTrack ~= nextTrack and prevTrack.IsPlaying and not jumpTransitionedToFall then
                        pcall(function() prevTrack:Stop(FALL_TRANSITION) end)
                    end

                    activeJumpTrack = nextTrack
                    pcall(function()
                        if nextTrack.IsPlaying then
                            nextTrack:Stop(0)
                        end
                        nextTrack.TimePosition = 0
                        nextTrack:Play(JUMP_FADE_IN, 1, 1)
                    end)
                end

                -- بعد 0.29 ثانية: نفس لحظة انتقال روبلوكس في FTF من JumpAnim إلى FallAnim بـ Fade 0.30
                task.delay(JUMP_TO_FALL_DELAY, function()
                    if not sjEnabled or isHomesteadMotionActive or not isSilentAirborne or jumpToken ~= myToken then return end
                    local c = Player.Character
                    local h = c and c:FindFirstChildOfClass("Humanoid")
                    if h and h.Parent and h.FloorMaterial == Enum.Material.Air and h:GetState() == Enum.HumanoidStateType.Freefall then
                        jumpTransitionedToFall = true
                        local jt = activeJumpTrack
                        pcall(function()
                            if jt and jt.IsPlaying then
                                jt:Stop(FALL_TRANSITION)
                            end
                            if fallTrack then
                                if not fallTrack.IsPlaying then
                                    fallTrack.TimePosition = 0
                                    fallTrack:Play(FALL_TRANSITION, 1, 1)
                                end
                            end
                        end)
                    end
                end)
            end

            local function OnTouchGround(now, isClimbing)
                if not isSilentAirborne and not wasAirborne then return end
                isSilentAirborne = false
                wasAirborne = false
                jumpToken = jumpToken + 1

                pcall(function()
                    if fallTrack and fallTrack.IsPlaying then
                        fallTrack:Stop(LAND_FADE_OUT)
                    end
                end)

                -- لو هبطت بدري قبل انتقال السقوط (أو مسكت سلم)، نزّل الإيدين بنعومة فوراً
                -- أما لو كان JumpAnim بدأ بالفعل يعمل Fade-out 0.3s فهيكمّل نزوله الطبيعي زي اللعبة بالظبط
                if isClimbing or not jumpTransitionedToFall then
                    local jt = activeJumpTrack
                    if jt then
                        pcall(function()
                            if jt.IsPlaying then
                                jt:Stop(0.12)
                            end
                        end)
                    end
                end
            end

            local function SetupCharacterAnimations(char, hum)
                ClearSJCharConnections()
                StopAllOurTracks(0)
                jumpTracks = {}
                jumpSlot = 0
                activeJumpTrack = nil
                fallTrack = nil
                fallAnimIdNum = nil
                walkAnimIdNum = nil
                idleAnimIdNums = {}
                currentAnimator = nil

                local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
                if not animator or not char.Parent then return end
                currentAnimator = animator

                local animateScript = char:FindFirstChild("Animate") or char:WaitForChild("Animate", 3)
                local jumpAnimObj = nil
                local fallAnimObj = nil

                if animateScript then
                    local jumpFolder = animateScript:FindFirstChild("jump")
                    if jumpFolder then
                        jumpAnimObj = jumpFolder:FindFirstChild("JumpAnim") or jumpFolder:FindFirstChildOfClass("Animation")
                    end
                    local fallFolder = animateScript:FindFirstChild("fall")
                    if fallFolder then
                        fallAnimObj = fallFolder:FindFirstChild("FallAnim") or fallFolder:FindFirstChildOfClass("Animation")
                    end
                    local walkFolder = animateScript:FindFirstChild("walk")
                    if walkFolder then
                        local wObj = walkFolder:FindFirstChild("WalkAnim") or walkFolder:FindFirstChildOfClass("Animation")
                        if wObj then walkAnimIdNum = ExtractAssetId(wObj.AnimationId) end
                    end
                    local idleFolder = animateScript:FindFirstChild("idle")
                    if idleFolder then
                        for _, child in ipairs(idleFolder:GetChildren()) do
                            if child:IsA("Animation") then
                                local idNum = ExtractAssetId(child.AnimationId)
                                if idNum then idleAnimIdNums[idNum] = true end
                            end
                        end
                    end
                end

                local isR6 = (hum.RigType == Enum.HumanoidRigType.R6)
                local jumpAnimId = (jumpAnimObj and jumpAnimObj.AnimationId ~= "") and jumpAnimObj.AnimationId or (isR6 and "rbxassetid://125750702" or "rbxassetid://507765000")
                local fallAnimId = (fallAnimObj and fallAnimObj.AnimationId ~= "") and fallAnimObj.AnimationId or (isR6 and "rbxassetid://180436148" or "rbxassetid://507767968")
                fallAnimIdNum = ExtractAssetId(fallAnimId)

                -- تحميل نسختين من JumpAnim بنفس خصائص FTF الأصلية بالظبط (Priority = Core, Looped = false)
                for i = 1, 2 do
                    pcall(function()
                        local jAnim = Instance.new("Animation")
                        jAnim.Name = "GhostSilentJumpAnim_" .. tostring(i)
                        jAnim.AnimationId = jumpAnimId
                        local tr = animator:LoadAnimation(jAnim)
                        tr.Priority = Enum.AnimationPriority.Core
                        tr.Looped = false
                        jumpTracks[i] = tr
                    end)
                end

                pcall(function()
                    local fAnim = Instance.new("Animation")
                    fAnim.Name = "GhostSilentFallAnim"
                    fAnim.AnimationId = fallAnimId
                    fallTrack = animator:LoadAnimation(fAnim)
                    fallTrack.Priority = Enum.AnimationPriority.Core
                    fallTrack.Looped = true
                end)

                -- منع FallAnim المبكر اللي بتشغله اللعبة لحظة ChangeState(Freefall) بدون ما نلمس السقوط العادي من الحواف
                table.insert(SJCharConnections, animator.AnimationPlayed:Connect(function(track)
                    if not sjEnabled or isHomesteadMotionActive then return end
                    if isSilentAirborne and not IsOurTrack(track) and IsFallTrack(track) then
                        pcall(function()
                            track:AdjustWeight(0, 0)
                            track:Stop(0)
                        end)
                    end
                end))

                -- رصد الهبوط والانتقال لحالة Running بنفس توقيت المحرك الحقيقي
                table.insert(SJCharConnections, hum.StateChanged:Connect(function(_, newState)
                    if not sjEnabled or isHomesteadMotionActive then return end
                    local now = os.clock()
                    if newState == Enum.HumanoidStateType.Landed then
                        OnTouchGround(now, false)
                    elseif newState == Enum.HumanoidStateType.Running then
                        runningSince = now
                        if (now - takeoffAt) >= 0.08 then
                            OnTouchGround(now, false)
                        end
                    elseif newState == Enum.HumanoidStateType.Climbing then
                        runningSince = now
                        OnTouchGround(now, true)
                    end
                end))
            end

            local function BindCharacter(char)
                if not char then return end
                local hum = char:WaitForChild("Humanoid", 5)
                if not hum then return end
                currentHum = hum
                isSilentAirborne = false
                jumpTransitionedToFall = false
                wasAirborne = false
                takeoffAt = 0
                runningSince = os.clock()
                prevVy = 0

                if sjEnabled then
                    ApplyJumpStateLock(hum, true)
                end
                SetupCharacterAnimations(char, hum)
            end

            if Player.Character then
                task.spawn(BindCharacter, Player.Character)
            end
            table.insert(SJConnections, Player.CharacterAdded:Connect(function(char)
                task.spawn(BindCharacter, char)
            end))

            -- تنفيذ النطة الصامتة بأنيميشن مطابق 100% للطبيعي
            local function DoSilentJump(fromHold)
                if not sjEnabled or isHomesteadMotionActive then return end
                if UIS:GetFocusedTextBox() then return end

                local now = os.clock()
                if (now - lastJumpTime) < JUMP_COOLDOWN then return end

                local char = Player.Character
                if not char then return end
                local hrp = char:FindFirstChild("HumanoidRootPart")
                local hum = char:FindFirstChildOfClass("Humanoid")
                if not hrp or not hum then return end

                if IsBlockedState(char, hrp, hum) then return end

                local st = hum:GetState()
                local isClimbing = (st == Enum.HumanoidStateType.Climbing)
                local isGrounded = (hum.FloorMaterial ~= Enum.Material.Air) or isClimbing
                if not isGrounded then return end

                -- في النط المتتالي (هولد Space): ننتظر 1 فريم بعد Landed -> Running زي اللعبة الأصلية بالمللي
                if fromHold and not isClimbing then
                    if st ~= Enum.HumanoidStateType.Running then return end
                    if (now - runningSince) < HOLD_RUNNING_DELAY then return end
                end

                local jumpVel = GetExactJumpVelocity(hum)
                if jumpVel < 5 then return end

                lastJumpTime = now
                takeoffAt = now
                wasAirborne = false

                local curVel = hrp.AssemblyLinearVelocity
                PlayExactJumpSequence(now)
                hum:ChangeState(Enum.HumanoidStateType.Freefall)
                hrp.AssemblyLinearVelocity = Vector3.new(curVel.X, jumpVel, curVel.Z)
                prevVy = jumpVel
            end

            table.insert(SJConnections, UIS.JumpRequest:Connect(function()
                if sjEnabled and not isHomesteadMotionActive then
                    DoSilentJump(false)
                end
            end))

            local lastCheck = 0
            table.insert(SJConnections, RunService.Heartbeat:Connect(function()
                if not sjEnabled or isHomesteadMotionActive then return end

                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if not hum or not hrp then return end

                local now = os.clock()
                if (now - lastCheck) >= 0.25 then
                    lastCheck = now
                    if hum:GetStateEnabled(Enum.HumanoidStateType.Jumping) then
                        ApplyJumpStateLock(hum, true)
                    end
                end

                local curVy = hrp.AssemblyLinearVelocity.Y
                local st = hum:GetState()
                local isClimbing = (st == Enum.HumanoidStateType.Climbing)
                local isGrounded = (hum.FloorMaterial ~= Enum.Material.Air) or isClimbing

                if not isGrounded then
                    wasAirborne = true
                    -- رصد الدبل جامب في الهوا عشان ياخد نفس أنيميشن النطة الطبيعي
                    if isSilentAirborne and (now - takeoffAt) >= 0.14 and (curVy - prevVy) >= 16 and curVy >= 18 then
                        takeoffAt = now
                        PlayExactJumpSequence(now)
                    end
                else
                    local sinceTakeoff = now - takeoffAt
                    if wasAirborne and sinceTakeoff >= 0.10 then
                        OnTouchGround(now, isClimbing)
                    elseif isSilentAirborne and sinceTakeoff >= 0.22 then
                        OnTouchGround(now, isClimbing)
                    end

                    if UIS:IsKeyDown(Enum.KeyCode.Space) and not UIS:GetFocusedTextBox() then
                        DoSilentJump(true)
                    end
                end

                prevVy = curVy
            end))

            CreateToggleCard(
                ContentFrame_Scripts,
                "إخفاء صوت النط (FTF)",
                "يخفي صوت النط عن الكل في السيرفر بأنيميشن مطابق 100% للطبيعي — اضغط U للتشغيل/الإيقاف.",
                function(state)
                    sjEnabled = state
                    local char = Player.Character
                    local hum = (char and char:FindFirstChildOfClass("Humanoid")) or currentHum
                    ApplyJumpStateLock(hum, sjEnabled)

                    if not sjEnabled then
                        jumpToken = jumpToken + 1
                        isSilentAirborne = false
                        jumpTransitionedToFall = false
                        wasAirborne = false
                        takeoffAt = 0
                        StopAllOurTracks(0.08)
                    elseif (not currentAnimator or #jumpTracks == 0) and char and hum then
                        task.spawn(SetupCharacterAnimations, char, hum)
                    end
                end,
                Enum.KeyCode.U
            )

            local function Cleanup()
                sjEnabled = false
                jumpToken = jumpToken + 1
                isSilentAirborne = false
                jumpTransitionedToFall = false
                wasAirborne = false
                takeoffAt = 0
                StopAllOurTracks(0.05)
                ClearSJCharConnections()

                local char = Player.Character
                local hum = (char and char:FindFirstChildOfClass("Humanoid")) or currentHum
                ApplyJumpStateLock(hum, false)

                for _, c in ipairs(SJConnections) do
                    pcall(function() c:Disconnect() end)
                end
                SJConnections = {}
            end

            return Cleanup
        end)()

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

        local function CreateScriptButton(parent, text, scriptUrl, layoutOrder, descText)
            local Btn = Instance.new("TextButton")
            Btn.Size = UDim2.new(1, 0, 0, descText and 56 or 48)
            Btn.BackgroundColor3 = elementColor
            Btn.Text = ""
            Btn.AutoButtonColor = false
            Btn.LayoutOrder = layoutOrder or 2
            Btn.Parent = parent

            local Corner = Instance.new("UICorner")
            Corner.CornerRadius = UDim.new(0, 9)
            Corner.Parent = Btn

            local Stroke = Instance.new("UIStroke")
            Stroke.Color = borderColor
            Stroke.Thickness = 1.2
            Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            Stroke.Parent = Btn

            -- شريط جانبي مضيء يميز السكربتات الأساسية في الأعلى
            local RightAccent = Instance.new("Frame")
            RightAccent.Size = UDim2.new(0, 3, 0.56, 0)
            RightAccent.Position = UDim2.new(1, -5, 0.22, 0)
            RightAccent.BackgroundColor3 = accentColor
            RightAccent.BorderSizePixel = 0
            RightAccent.Parent = Btn
            Instance.new("UICorner", RightAccent).CornerRadius = UDim.new(1, 0)

            local TitleLbl = Instance.new("TextLabel")
            TitleLbl.Size = UDim2.new(1, -118, 0, descText and 22 or 48)
            TitleLbl.Position = UDim2.new(0, 102, 0, descText and 7 or 0)
            TitleLbl.BackgroundTransparency = 1
            TitleLbl.Text = text
            TitleLbl.TextColor3 = textColor
            TitleLbl.Font = Enum.Font.GothamBold
            TitleLbl.TextSize = 14
            TitleLbl.TextXAlignment = Enum.TextXAlignment.Right
            TitleLbl.Parent = Btn

            if descText then
                local SubLbl = Instance.new("TextLabel")
                SubLbl.Size = UDim2.new(1, -118, 0, 20)
                SubLbl.Position = UDim2.new(0, 102, 0, 30)
                SubLbl.BackgroundTransparency = 1
                SubLbl.Text = descText
                SubLbl.TextColor3 = subTextColor
                SubLbl.Font = Enum.Font.Gotham
                SubLbl.TextSize = 10
                SubLbl.TextXAlignment = Enum.TextXAlignment.Right
                SubLbl.Parent = Btn
            end

            local RunPill = Instance.new("TextLabel")
            RunPill.Size = UDim2.new(0, 76, 0, 28)
            RunPill.Position = UDim2.new(0, 14, 0.5, -14)
            RunPill.BackgroundColor3 = Color3.fromRGB(16, 46, 78)
            RunPill.Text = "تشغيل ◀"
            RunPill.TextColor3 = accentColor
            RunPill.Font = Enum.Font.GothamBold
            RunPill.TextSize = 11
            RunPill.Parent = Btn
            Instance.new("UICorner", RunPill).CornerRadius = UDim.new(0, 6)
            local PillStroke = Instance.new("UIStroke", RunPill)
            PillStroke.Color = accentColor
            PillStroke.Transparency = 0.55
            PillStroke.Thickness = 1

            Btn.MouseEnter:Connect(function()
                pcall(function()
                    TS:Create(Btn, tweenInfoFast, {BackgroundColor3 = hoverColor}):Play()
                    TS:Create(Stroke, tweenInfoFast, {Color = accentColor}):Play()
                    TS:Create(RunPill, tweenInfoFast, {BackgroundColor3 = Color3.fromRGB(0, 165, 230), TextColor3 = Color3.fromRGB(10, 15, 25)}):Play()
                end)
            end)
            Btn.MouseLeave:Connect(function()
                pcall(function()
                    TS:Create(Btn, tweenInfoFast, {BackgroundColor3 = elementColor}):Play()
                    TS:Create(Stroke, tweenInfoFast, {Color = borderColor}):Play()
                    TS:Create(RunPill, tweenInfoFast, {BackgroundColor3 = Color3.fromRGB(16, 46, 78), TextColor3 = accentColor}):Play()
                end)
            end)

            local baseHeight = descText and 56 or 48
            Btn.MouseButton1Click:Connect(function()
                pcall(function()
                    local pulse = TS:Create(Btn, TweenInfo.new(0.08, Enum.EasingStyle.Linear), {Size = UDim2.new(0.985, 0, 0, baseHeight - 2)})
                    local pulseBack = TS:Create(Btn, TweenInfo.new(0.08, Enum.EasingStyle.Linear), {Size = UDim2.new(1, 0, 0, baseHeight)})
                    pulse:Play()
                    pulse.Completed:Wait()
                    pulseBack:Play()
                end)

                if scriptUrl == "BUILTIN_AIMBOT" then
                    LaunchAimbotGUI()
                else
                    local originalText = TitleLbl.Text
                    TitleLbl.Text = "جاري التحميل..."
                    TitleLbl.TextColor3 = goldColor
                    
                    task.spawn(function()
                        local okRun, _ = pcall(function()
                            if scriptUrl:match("^https?://") then
                                loadstring(game:HttpGet(scriptUrl))()
                            else
                                loadstring(scriptUrl)()
                            end
                        end)
                        
                        if okRun then
                            TitleLbl.Text = "تم التشغيل بنجاح!"
                            TitleLbl.TextColor3 = onColor
                        else
                            TitleLbl.Text = "فشل! (الإكسكيوتر لا يدعمه)"
                            TitleLbl.TextColor3 = offColor
                        end
                        task.wait(2.5) 
                        TitleLbl.Text = originalText
                        TitleLbl.TextColor3 = textColor
                    end)
                end
            end)
            return Btn
        end

        -- السكربتات الأساسية في أعلى القائمة (LayoutOrder 2 و 3 قبل كل الخيارات)
        CreateScriptButton(ContentFrame_Scripts, "ايمبوت", "BUILTIN_AIMBOT", 2, "فتح واجهة الايمبوت والـ ESP و FPS Boost")
        CreateScriptButton(ContentFrame_Scripts, "سكربت ftf", "https://pastebin.com/raw/CBMWdfqW", 3, "تشغيل سكربت Flee The Facility")
        
        CreateScriptButton(ContentFrame_VD, "ViolenceDistrict Script", "https://raw.githubusercontent.com/lixxWW/ViolenceDistrict/refs/heads/main/ViolenceDistrict.lua", 2, "تشغيل سكربت ماب Violence District")

        -- =========================================================
        -- نظام التحكم في الماوس وظهور الواجهة
        -- =========================================================
        local isHubOpen = true
        
        local function ToggleHub(state)
            isHubOpen = state
            if state then
                MainUIScale.Scale = 0.94
                MainFrame.Visible = true
                pcall(function()
                    TS:Create(MainUIScale, tweenInfoSmooth, {Scale = 1}):Play()
                    UIS.MouseIconEnabled = true
                    UIS.MouseBehavior = Enum.MouseBehavior.Default
                end)
            else
                pcall(function()
                    local closeTween = TS:Create(MainUIScale, tweenInfoClose, {Scale = 0.94})
                    closeTween:Play()
                    closeTween.Completed:Wait()
                end)
                if not isHubOpen then
                    MainFrame.Visible = false
                end
            end
        end

        local hBind = UIS.InputBegan:Connect(function(input, gpe)
            if not gpe and input.KeyCode == Enum.KeyCode.RightShift then
                ToggleHub(not isHubOpen)
            end
        end)
        table.insert(GlobalConnections, hBind)

        local tabs = {
            {btn = CategoryBtn_Scripts, accent = AccentLine_Scripts, stroke = Stroke_Scripts, content = ContentFrame_Scripts, layout = Layout_Scripts},
            {btn = CategoryBtn_VD, accent = AccentLine_VD, stroke = Stroke_VD, content = ContentFrame_VD, layout = Layout_VD} 
        }

        -- تبديل الأقسام بسلاسة وأمان بدون كراش
        local function SwitchTab(activeTab)
            pcall(function()
                for _, tab in ipairs(tabs) do
                    tab.btn.BackgroundTransparency = 1
                    tab.btn.TextColor3 = subTextColor
                    tab.accent.Visible = false
                    tab.content.Visible = false
                    if tab.stroke then
                        tab.stroke.Color = borderColor
                        tab.stroke.Transparency = 1
                    end
                end
                
                if activeTab then
                    activeTab.btn.BackgroundTransparency = 0
                    activeTab.btn.TextColor3 = textColor
                    activeTab.accent.Visible = true
                    activeTab.accent.Size = UDim2.new(0, 3, 0.58, 0)
                    activeTab.content.Visible = true
                    if activeTab.stroke then
                        activeTab.stroke.Color = Color3.fromRGB(0, 175, 240)
                        activeTab.stroke.Transparency = 0.45
                    end
                    activeTab.content.CanvasSize = UDim2.new(0, 0, 0, activeTab.layout.AbsoluteContentSize.Y + 28)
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

        local function AddTopBarHover(button, textHoverColor, bgHoverColor)
            button.MouseEnter:Connect(function()
                pcall(function()
                    TS:Create(button, tweenInfoFast, {TextColor3 = textHoverColor, BackgroundColor3 = bgHoverColor, BackgroundTransparency = 0.1}):Play()
                end)
            end)
            button.MouseLeave:Connect(function()
                pcall(function()
                    TS:Create(button, tweenInfoFast, {TextColor3 = Color3.fromRGB(220, 225, 235), BackgroundColor3 = Color3.fromRGB(30, 38, 58), BackgroundTransparency = 0.45}):Play()
                end)
            end)
        end

        AddTopBarHover(CloseBtn, Color3.fromRGB(255, 255, 255), Color3.fromRGB(215, 55, 65))
        AddTopBarHover(MinimizeBtn, Color3.fromRGB(255, 255, 255), Color3.fromRGB(50, 72, 112))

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
            table.insert(GlobalConnections, UIS.InputChanged:Connect(function(input)
                if input == dragInput and dragging then
                    local delta = input.Position - dragStart
                    targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                end
            end))
        end
        MakeDraggable(TopBar, MainFrame)
        
        _G.GhostMiniHubCleanup = function()
            autoHammerEnabled = false
            autoEEnabled = false
            doorStatusEnabled = false
            StopHoldingHammer()
            StopHoldingE(true)
            ClearAllDoorDots()
            if CleanupHomesteadMotions then pcall(CleanupHomesteadMotions) end
            if CleanupSilentJump then pcall(CleanupSilentJump) end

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
    print("Ghost Hub V25.1 Loaded Successfully (16 Motions + Exact Silent Jump V4 [U])!")
end
