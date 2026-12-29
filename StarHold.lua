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
local status = box("TextLabel",panel,8,38,208,48,"19221E","Открой «Заработок»")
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
local function stop(msg)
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
    return p + inset
end
local started
local function toggle()
    if running or held then stop("Остановлено") return end
    running = true
    started = time()
    button.Text = "Остановить"
    button.BackgroundColor3 = Color3.fromHex("984735")
    status.Text = "Ищу звезду…"
end
button.Activated:Connect(toggle)
panel.Visible = false
local key = input.InputBegan:Connect(function(i)
    if input:GetFocusedTextBox() then return end
    if i.KeyCode == Enum.KeyCode.RightShift then
        panel.Visible = not panel.Visible
    elseif i.KeyCode == Enum.KeyCode.F6 then
        toggle()
    end
end)
local focus = input.WindowFocusReleased:Connect(function() stop("Игра потеряла фокус") end)
screen.Destroying:Connect(function()
    running = false
    release()
    key:Disconnect()
    focus:Disconnect()
end)
close.Activated:Connect(function() panel.Visible = false end)
while screen.Parent do
    task.wait(0.5)
    if running then
        local ok,err = pcall(function()
            local p = findPoint()
            if not p then stop("Не вижу звезду. Открой «Заработок».") return end
            local elapsed = math.floor(time()-started)
            if elapsed >= 640 then stop("Таймер завершён") return end
            if held and (held-p).Magnitude > 6 then stop("Окно сдвинулось") return end
            if not held then
                vim = game:GetService("VirtualInputManager")
                vim:SendMouseButtonEvent(p.X,p.Y,0,true,game,0)
                held = p
            end
            status.Text = string.format("Удержание • осталось %d:%02d",math.floor((640-elapsed)/60),(640-elapsed)%60)
        end)
        if not ok then
            warn("StarHold: ",err)
            stop("Ошибка ввода или поиска. См. консоль F9.")
        end
    end
end
