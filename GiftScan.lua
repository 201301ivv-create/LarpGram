-- GiftScan: open a collection. Only explicit star-priced buy buttons qualify.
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
local panel=ui('Frame',gui,14,50,294,382)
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
local scrollOn,armed=false,false
local attempted={}
local reserved=0
local function field(x,placeholder)
    local f=ui('TextBox',panel,x,258,134,30,'')
    f.PlaceholderText=placeholder
    f.ClearTextOnFocus=false
    return f
end
local limit=field(10,'Макс. за лот ⭐')
local budget=field(150,'На запуск ⭐')
local scrollBtn=ui('TextButton',panel,10,294,134,30,'Листать: нет')
local buyBtn=ui('TextButton',panel,150,294,134,30,'Покупка: нет')
local note=ui('TextLabel',panel,10,330,274,42,'Только ⭐ • ? не покупаются')
note.TextWrapped=true
local function number(s)
    if not s:match('^%d+$') or #s>10 then return nil end
    local n=tonumber(s)
    if n and n>0 then return n end
end
local function disarm()
    armed=false
    buyBtn.Text='Покупка: нет'
    buyBtn.TextColor3=Color3.new(1,1,1)
end
for _,f in ipairs({limit,budget}) do f:GetPropertyChangedSignal('Text'):Connect(disarm) end
scrollBtn.Activated:Connect(function()
    scrollOn=not scrollOn
    scrollBtn.Text=scrollOn and 'Листать: да' or 'Листать: нет'
    scrollBtn.TextColor3=scrollOn and lime or Color3.new(1,1,1)
end)
buyBtn.Activated:Connect(function()
    if armed then disarm() note.Text='Остановлено' return end
    if not number(limit.Text) or not number(budget.Text) or not on[3] then
        note.Text='Включи SCAN и задай оба лимита в звёздах' return
    end
    reserved=0
    armed=true
    buyBtn.Text='Покупка: да'
    buyBtn.TextColor3=lime
    note.Text='Только точный фон и явная кнопка с ценой ⭐'
end)
local function step(list)
    local maxY=math.max(0,list.AbsoluteCanvasSize.Y-list.AbsoluteWindowSize.Y)
    if maxY<=0 then return end
    local y=list.CanvasPosition.Y
    list.CanvasPosition=Vector2.new(list.CanvasPosition.X,y>=maxY-1 and 0 or math.min(maxY,y+math.max(1,list.AbsoluteWindowSize.Y*0.7)))
end
for i,name in ipairs(labels) do
    local b=ui('TextButton',panel,10+(i-1)*92,48,90,30,name)
    b.TextColor3=lime
    b.Activated:Connect(function()
        disarm()
        on[i]=not on[i]
        b.TextColor3=on[i] and lime or Color3.fromRGB(125,130,140)
        clear()
    end)
end
local status=ui('TextLabel',panel,10,88,274,28,'Открой коллекцию')
local rows=ui('TextLabel',panel,10,122,274,132,'')
rows.TextYAlignment=Enum.TextYAlignment.Top
rows.TextXAlignment=Enum.TextXAlignment.Left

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
local function offer(card,kind)
    local bg,button,amount
    local objects=card:GetDescendants()
    table.insert(objects,card)
    for _,obj in ipairs(objects) do
        if shown(obj) then
            local t=textOf(obj)
            if t:find('💎',1,true) or t:find('Robux',1,true) then return end
            for key,value in pairs(obj:GetAttributes()) do
                local k=key:lower()
                if k=='backdrop' or k=='backgroundname' or k=='backdropname' or (k=='background' and type(value)=='string') then
                    if classify(value)~=kind then return end
                    bg=true
                end
            end
            if t:match('^Фон%s*:') or t:lower():match('^backdrop%s*:') or t:lower():match('^background%s*:') then
                if classify(t)~=kind then return end
                bg=true
            end
            if obj:IsA('TextButton') and obj.Active and obj.Interactable then
                local label=t:gsub('️',''):gsub(' ',' ')
                local raw=label:match('^Купить за (.+)$') or label:match('^Купить (.+)$') or label:match('^Buy for (.+)$')
                if raw then
                    local digits=raw:match('^⭐ *([%d ]+)$') or raw:match('^([%d ]+) *⭐$')
                    if button or not digits then return end
                    amount=number((digits:gsub(' ','')))
                    button=obj
                end
            end
        end
    end
    if bg and button and amount then return button,amount end
end
local function tryBuy(card,id,kind,list)
    if attempted[id] then return false end
    local b,cost=offer(card,kind)
    if not b then note.Text='Пропуск: не подтверждены фон или кнопка с ценой ⭐' return false end
    local cap,total=number(limit.Text),number(budget.Text)
    if not cap or not total then disarm() return false end
    if cost>math.min(cap,total-reserved) then return false end
    local p=b.AbsolutePosition+b.AbsoluteSize/2
    local offset=p-list.AbsolutePosition
    if offset.X<0 or offset.Y<0 or offset.X>=list.AbsoluteWindowSize.X or offset.Y>=list.AbsoluteWindowSize.Y then return false end
    local hit=pg:GetGuiObjectsAtPosition(p.X,p.Y)[1]
    if not hit or (hit~=b and not hit:IsDescendantOf(b)) then return false end
    local vim=game:GetService('VirtualInputManager')
    p=p+game:GetService('GuiService'):GetGuiInset()
    attempted[id]=true
    reserved=reserved+cost
    if reserved>=total then disarm() end
    note.Text='Попытка '..id..' • '..cost..' ⭐. Остаток серии: '..(total-reserved)
    vim:SendMouseButtonEvent(p.X,p.Y,0,true,game,0)
    vim:SendMouseButtonEvent(p.X,p.Y,0,false,game,0)
    return true
end
local function scan()
    local market=false
    local all=pg:GetDescendants()
    for _,obj in ipairs(all) do
        local text=textOf(obj)
        if (text=="Узор" or text=="Модель" or text:find("предложени",1,true)) and shown(obj) then market=true break end
    end
    if not market then disarm() clear() status.Text="Открой список предложений" rows.Text="" return end
    if armed then
        for _,obj in ipairs(all) do
            if obj:IsA('TextButton') and shown(obj) and (textOf(obj)=='Подтвердить' or textOf(obj)=='Confirm') then
                disarm() note.Text='Подтверждение вручную • покупка остановлена' break
            end
        end
    end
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
    local list,most=nil,0
    local lists={}
    for c in pairs(cards) do
        local l=c:FindFirstAncestorWhichIsA('ScrollingFrame')
        if l then
            lists[l]=(lists[l] or 0)+1
            if lists[l]>most then list,most=l,lists[l] end
        end
    end
    local keep={}
    local clicked=false
    for card,id in pairs(cards) do
        count=count+1
        local kind,guess,price=inspect(card)
        if kind and on[kind] then
            if armed and not guess and not clicked and list and card:IsDescendantOf(list) then
                clicked=tryBuy(card,id,kind,list)
            end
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
    if list and scrollOn and not clicked then step(list) end
    status.Text=count==0 and 'Нет карточек • открой коллекцию' or ('Карточек: '..count..'   Кандидатов: '..found)
    rows.Text=table.concat(lines,'\n')
end
while gui.Parent do
    if on[3] then
        local ok,err=pcall(scan)
        if not ok then disarm() clear() status.Text='Ошибка • см. F9' warn(err) end
    else status.Text='Пауза' rows.Text='' end
    task.wait(2)
end
