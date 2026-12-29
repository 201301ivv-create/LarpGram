local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local input = game:GetService("UserInputService")
local gui = game:GetService("GuiService")
local old = pg:FindFirstChild("StarHoldPanel")
if old then old:Destroy() end

local screen = Instance.new("ScreenGui")
screen.Name = "StarHoldPanel"
screen.ResetOnSpawn = false
screen.DisplayOrder = 9999
screen.Parent = pg
local function box(kind,parent,x,y,w,h,color,caption)
    local obj = Instance.new(kind)
    obj.Position = UDim2.fromOffset(x,y)
    obj.Size = UDim2.fromOffset(w,h)
    obj.BackgroundColor3 = Color3.fromHex(color)
    obj.BorderSizePixel = 0
    if caption then
        obj.Text = caption
        obj.TextColor3 = Color3.fromHex("F4F7ED")
        obj.Font = Enum.Font.GothamMedium
        obj.TextSize = 14
        obj.TextWrapped = true
    end
    Instance.new("UICorner",obj).CornerRadius = UDim.new(0,10)
    obj.Parent = parent
    return obj
end
local panel = box("Frame",screen,12,16,224,142,"19221E")
box("TextLabel",panel,8,6,166,30,"19221E","★  Автотап   /   F6")
local close = box("TextButton",panel,184,6,32,30,"303C34","×")
local status = box("TextLabel",panel,8,38,208,48,"19221E","Открой «Заработок» • F7 — видимость меню")
local button = box("TextButton",panel,12,92,200,38,"397344","Запустить")
local running, held, vim = false,nil,nil
local function release()
    if not held then return true end
    local ok = pcall(function()
        vim:SendMouseButtonEvent(held.X,held.Y,0,false,game,0)
    end)
    if ok then held = nil end
    return ok
end
local saved, hiddenMenu = {}, nil
local background, retryAt, hideMenu = false, nil, true
local function restore()
    hiddenMenu = nil
    for obj,props in pairs(saved) do
        for name,value in pairs(props) do
            pcall(function() if obj[name] == 1 then obj[name] = value end end)
        end
    end
    saved = {}
end
local function mask(obj)
    local function clear(name)
        if obj[name] == 1 then return end
        saved[obj] = saved[obj] or {}
        if saved[obj][name] == nil then saved[obj][name] = obj[name] end
        obj[name] = 1
    end
    if obj:IsA("GuiObject") then clear("BackgroundTransparency") end
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        clear("TextTransparency")
        clear("TextStrokeTransparency")
    elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") or obj:IsA("ViewportFrame") then
        clear("ImageTransparency")
    elseif obj:IsA("UIStroke") then clear("Transparency")
    elseif obj:IsA("ScrollingFrame") then clear("ScrollBarImageTransparency")
    elseif obj:IsA("CanvasGroup") then clear("GroupTransparency") end
end
local function stop(msg)
    restore()
    retryAt = nil
    running = false
    if not release() then msg = "Не удалось отпустить кнопку. Нажми ЛКМ." end
    status.Text = msg
    button.Text = "Запустить"
    button.BackgroundColor3 = Color3.fromHex("397344")
end
local function visible(o)
    while o and o ~= pg do
        if o:IsA("GuiObject") and not o.Visible then return false end
        if o:IsA("ScreenGui") and not o.Enabled then return false end
        o = o.Parent
    end
    return o == pg
end
local function findPoint()
    local base,gift,hint
    for _,v in ipairs(pg:GetDescendants()) do
        if (v:IsA("TextLabel") or v:IsA("TextButton")) and visible(v) then
            local t = v.ContentText
            if t:find("Базовый заработок",1,true) then base = v end
            if t:find("Выбрать подарок",1,true) then gift = v end
            if t:find("Удерживайте для автотапа",1,true) then hint = v end
        end
    end
    if not (base and gift and hint) then return end
    local root = hint:FindFirstAncestorWhichIsA("ScreenGui")
    if not root or not base:IsDescendantOf(root) or not gift:IsDescendantOf(root) then return end
    local top = base.AbsolutePosition.Y + base.AbsoluteSize.Y/2
    local bottom = gift.AbsolutePosition.Y + gift.AbsoluteSize.Y/2
    if bottom <= top or hint.AbsolutePosition.Y <= bottom then return end
    local p = Vector2.new(hint.AbsolutePosition.X + hint.AbsoluteSize.X/2, (top+bottom)/2)
    local inset = gui:GetGuiInset()
    local hits = pg:GetGuiObjectsAtPosition(p.X,p.Y)
    if not hits[1] or not hits[1]:IsDescendantOf(root) then return end
    for _,v in ipairs(hits) do
        if v:IsA("GuiButton") and v.AbsoluteSize.Y >= (bottom-top)*0.3
            and v.AbsoluteSize.Y < bottom-top and v.AbsoluteSize.X < bottom-top then
            p = v.AbsolutePosition + v.AbsoluteSize/2
            break
        end
    end
    local menu = hint.Parent
    while menu and menu ~= root do
        if menu:IsA("GuiObject") and (hits[1] == menu or hits[1]:IsDescendantOf(menu)) and base:IsDescendantOf(menu) and gift:IsDescendantOf(menu)
            and menu.AbsoluteSize.Y > (bottom-top)*1.6 and menu.AbsoluteSize.X < (bottom-top)*2.2 then
            for _,label in ipairs(menu:GetDescendants()) do
                if label:IsA("TextLabel") and label.ContentText == "Заработок" then
                    return p + inset, menu
                end
            end
        end
        menu = menu.Parent
    end
    return p + inset, nil
end
local started
local function toggle()
    if running or held then stop("Остановлено") return end
    running = true
    started = time()
    if background then retryAt = started + 1 end
    button.Text = "Остановить"
    button.BackgroundColor3 = Color3.fromHex("984735")
    status.Text = "Ищу звезду…"
end
button.Activated:Connect(toggle)
panel.Visible = false
local lost = input.WindowFocusReleased:Connect(function()
    background = true
    if running then retryAt = time() + 0.8 end
end)
local gained = input.WindowFocused:Connect(function()
    background = false
    if running then retryAt = time() + 0.3 end
end)
local key = input.InputBegan:Connect(function(i)
    if input:GetFocusedTextBox() then return end
    if i.KeyCode == Enum.KeyCode.RightShift then
        panel.Visible = not panel.Visible
    elseif i.KeyCode == Enum.KeyCode.F7 then
        hideMenu = not hideMenu
        if not hideMenu then restore() end
    elseif i.KeyCode == Enum.KeyCode.F6 then
        toggle()
    end
end)
screen.Destroying:Connect(function()
    running = false
    release()
    restore()
    lost:Disconnect()
    gained:Disconnect()
    key:Disconnect()
end)
close.Activated:Connect(function() panel.Visible = false end)
while screen.Parent do
    task.wait(0.5)
    if running then
        local ok,err = pcall(function()
            local p,menu = findPoint()
            if not p then stop("Не вижу звезду. Открой «Заработок».") return end
            local elapsed = math.floor(time()-started)
            if elapsed >= 640 then stop("Таймер завершён") return end
            if held and (held-p).Magnitude > 6 then stop("Окно сдвинулось") return end
            if hiddenMenu and hiddenMenu ~= menu then restore() end
            if retryAt and time() >= retryAt then
                if not release() then stop("Ошибка отпускания") return end
                retryAt = background and time() + 12 or nil
            end
            if not held then
                vim = game:GetService("VirtualInputManager")
                vim:SendMouseButtonEvent(p.X,p.Y,0,true,game,0)
                held = p
            end
            if hideMenu and menu then
                hiddenMenu = menu
                mask(menu)
                for _,obj in ipairs(menu:GetDescendants()) do mask(obj) end
            end
            local mode = background and "Фон" or "Удержание"
            local view = hiddenMenu and "скрыто" or "видно"
            status.Text = string.format("%s • %d:%02d\nF7 • окно %s",mode,math.floor((640-elapsed)/60),(640-elapsed)%60)
        end)
        if not ok then
            warn("StarHold: ",err)
            stop("Ошибка ввода или поиска. См. консоль F9.")
        end
    end
end
