-- GiftScan: client-side alerts only. Open a collection before scanning.
local pg=game:GetService('Players').LocalPlayer:WaitForChild('PlayerGui')
local input=game:GetService('UserInputService')
local old=pg:FindFirstChild('LarpGiftScan')
if old then old:Destroy() end
local gui=Instance.new('ScreenGui')
gui.Name='LarpGiftScan'
gui.ResetOnSpawn=false
gui.DisplayOrder=10000
gui.Parent=pg
local lime=Color3.fromRGB(178,242,94)
local function ui(class,parent,x,y,w,h,caption)
    local o=Instance.new(class)
    o.Position=UDim2.fromOffset(x,y)
    o.Size=UDim2.fromOffset(w,h)
    o.BorderSizePixel=0
    o.BackgroundColor3=Color3.fromRGB(31,35,41)
    if caption then
        o.Text=caption
        o.TextColor3=Color3.fromRGB(225,229,234)
        o.TextSize=13
        o.Font=Enum.Font.Code
    end
    o.Parent=parent
    return o
end
local panel=ui('Frame',gui,14,50,294,294)
panel.BackgroundColor3=Color3.fromRGB(16,18,22)
ui('Frame',panel,0,0,294,2).BackgroundColor3=lime
ui('TextLabel',panel,10,10,240,28,'LARP.HUB  /  GIFT SCAN   [RSHIFT]').TextColor3=lime
local close=ui('TextButton',panel,254,10,30,28,'×')
local on={true,true,true}
local labels={'BLACK','MONOCHROME','SCAN'}
local marks,seen={},{}
local function clear()
    for _,m in pairs(marks) do m:Destroy() end
    marks={}
end
for i,name in ipairs(labels) do
    local b=ui('TextButton',panel,10+(i-1)*92,48,90,30,name)
    b.TextColor3=lime
    b.Activated:Connect(function()
        on[i]=not on[i]
        b.TextColor3=on[i] and lime or Color3.fromRGB(125,130,140)
        clear()
    end)
end
local status=ui('TextLabel',panel,10,88,274,28,'Открой коллекцию')
local rows=ui('TextLabel',panel,10,122,274,132,'')
rows.TextYAlignment=Enum.TextYAlignment.Top
rows.TextXAlignment=Enum.TextXAlignment.Left
ui('TextLabel',panel,10,260,274,24,'? = оценка цвета • без покупки')
local hot=input.InputBegan:Connect(function(k)
    if k.KeyCode==Enum.KeyCode.RightShift and not input:GetFocusedTextBox() then panel.Visible=not panel.Visible end
end)
gui.Destroying:Connect(function() hot:Disconnect() clear() end)
close.Activated:Connect(function() gui:Destroy() end)
local function shown(o)
    while o and o~=pg do
        if o:IsA('GuiObject') and not o.Visible then return false end
        if o:IsA('ScreenGui') and not o.Enabled then return false end
        o=o.Parent
    end
    return o==pg
end
local function textOf(o)
    if o:IsA('TextLabel') or o:IsA('TextButton') then return o.ContentText end
    return ''
end
local function classify(v)
    local s=tostring(v):lower():gsub('^%s+',''):gsub('%s+$','')
    s=s:gsub('^background%s*:%s*',''):gsub('^backdrop%s*:%s*',''):gsub('^Фон%s*:%s*','')
    if s=='black' or s=='Чёрный' or s=='Черный' or s=='чёрный' or s=='черный' then return 1 end
    if s=='monochrome' or s=='Монохром' or s=='монохром' then return 2 end
end
local function inspect(card)
    local shade,explicit,price,ids=nil,nil,'',0
    local objects=card:GetDescendants()
    table.insert(objects,card)
    for _,v in ipairs(objects) do
        local t=textOf(v)
        if t:match('^%s*#%s*%d') then ids=ids+1 end
        if t:match('^%s*%d') or t:find('⭐',1,true) or t:find('💎',1,true) then price=t end
        for k,value in pairs(v:GetAttributes()) do
            local name=k:lower()
            if name=='background' or name=='backdrop' or name=='backgroundname' or name=='backdropname' then
                explicit=classify(value) or explicit
            end
        end
        explicit=explicit or classify(t)
        if v:IsA('GuiObject') and v.BackgroundTransparency<0.15 and shown(v)
            and v.AbsoluteSize.X>=card.AbsoluteSize.X*0.9 and v.AbsoluteSize.Y>=card.AbsoluteSize.Y*0.9 then
            local c=v.BackgroundColor3
            local hi,lo=math.max(c.R,c.G,c.B),math.min(c.R,c.G,c.B)
            if hi-lo<0.035 then shade=hi<0.18 and 1 or 2 end
        end
    end
    if ids~=1 then return end
    return explicit or shade,explicit==nil,price
end
local function scan()
    local market=false
    local all=pg:GetDescendants()
    for _,obj in ipairs(all) do
        local text=textOf(obj)
        if (text=="Узор" or text=="Модель" or text:find("предложени",1,true)) and shown(obj) then market=true break end
    end
    if not market then clear() status.Text="Открой список предложений" rows.Text="" return end
    local cards,found,lines={},0,{}
    local count=0
    for _,v in ipairs(all) do
        local id=textOf(v):match('^%s*(#%s*%d.*)')
        if id and not v:IsDescendantOf(gui) and shown(v) and v:FindFirstAncestorWhichIsA('ScrollingFrame') then
            local c=v
            while c and c:IsA('GuiObject') do
                local s=c.AbsoluteSize
                if s.X>=50 and s.Y>s.X*1.08 and s.Y<s.X*1.85 and s.X<=330 then break end
                c=c.Parent
            end
            if c and c:IsA('GuiObject') then cards[c]=id end
        end
    end
    local keep={}
    for card,id in pairs(cards) do
        count=count+1
        local kind,guess,price=inspect(card)
        if kind and on[kind] then
            found=found+1
            local tag=labels[kind]..(guess and '?' or '')
            local line=id..'  '..tag..'  '..price
            if #lines<8 then table.insert(lines,' '..line) end
            local m=(marks[card] and marks[card].Parent==card and marks[card]) or Instance.new('UIStroke')
            m.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
            m.Color=guess and Color3.fromRGB(250,188,65) or lime
            m.Thickness=3
            m.Parent=card
            keep[card]=m
            if not seen[line] and found<=3 then
                seen[line]=true
                pcall(function() game:GetService('StarterGui'):SetCore('SendNotification',{Title='LARP.HUB • '..tag,Text=line,Duration=5}) end)
            end
        end
    end
    for card,m in pairs(marks) do if not keep[card] then m:Destroy() end end
    marks=keep
    status.Text=count==0 and 'Нет карточек • открой коллекцию' or ('Карточек: '..count..'   Кандидатов: '..found)
    rows.Text=table.concat(lines,'\n')
end
while gui.Parent do
    if on[3] then
        local ok,err=pcall(scan)
        if not ok then clear() status.Text='Ошибка • см. F9' warn(err) end
    else status.Text='Пауза' rows.Text='' end
    task.wait(2)
end
