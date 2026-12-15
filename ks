local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local ITEM_NAME = "ShortSword"
local EQUIP_DELAY = 0.35
local ENABLED = true
getgenv().AutoEquipShortSword = ENABLED

local busy = false
local charConn = nil
local backpackConn = nil

local function ownsItem()
    local inv = player:FindFirstChild("Inventory")
    local itemVal = inv and inv:FindFirstChild(ITEM_NAME)
    return itemVal and itemVal:IsA("ValueBase") and itemVal.Value > 0
end

local function isHolding(char)
    if not char then return false end
    if char:FindFirstChild(ITEM_NAME) then return true end
    for _, child in ipairs(char:GetChildren()) do
        if child:IsA("Tool") and string.lower(child.Name) == string.lower(ITEM_NAME) then
            return true
        end
    end
    return false
end

local function tryClickInventoryUI()
    local playerGui = player:FindFirstChildOfClass("PlayerGui")
    if not playerGui then return false end

    for _, guiObj in ipairs(playerGui:GetDescendants()) do
        if guiObj:IsA("TextButton") or guiObj:IsA("ImageButton") then
            local matchesName = string.find(string.lower(guiObj.Name), "shortsword")
            local matchesText = false
            for _, child in ipairs(guiObj:GetDescendants()) do
                if child:IsA("TextLabel") and string.find(string.lower(child.Text), "short") then
                    matchesText = true
                    break
                end
            end

            if matchesName or matchesText then
                if firesignal then
                    firesignal(guiObj.MouseButton1Click)
                    firesignal(guiObj.Activated)
                    return true
                end
            end
        end
    end
    return false
end

local function tryEquipRemotes()
    for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
        if obj:IsA("RemoteEvent") then
            local lower = string.lower(obj.Name)
            if string.find(lower, "equip") or string.find(lower, "inventory") or string.find(lower, "item") or string.find(lower, "weapon") then
                pcall(function()
                    obj:FireServer(ITEM_NAME)
                    obj:FireServer("Equip", ITEM_NAME)
                end)
            end
        elseif obj:IsA("RemoteFunction") then
            local lower = string.lower(obj.Name)
            if string.find(lower, "equip") or string.find(lower, "inventory") or string.find(lower, "item") or string.find(lower, "weapon") then
                task.spawn(function()
                    pcall(function()
                        obj:InvokeServer(ITEM_NAME)
                        obj:InvokeServer("Equip", ITEM_NAME)
                    end)
                end)
            end
        end
    end
end

local function equipNow(char)
    if not getgenv().AutoEquipShortSword or busy then return end
    if not char or not char.Parent or not ownsItem() then return end

    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end
    if isHolding(char) then return end

    busy = true
    if not tryClickInventoryUI() then
        tryEquipRemotes()
    end
    task.wait(EQUIP_DELAY)
    busy = false
end

local function bindCharacter(char)
    if charConn then charConn:Disconnect() charConn = nil end
    if backpackConn then backpackConn:Disconnect() backpackConn = nil end
    if not char then return end

    char:WaitForChild("Humanoid", 8)
    task.wait(EQUIP_DELAY)
    equipNow(char)

    charConn = char.ChildRemoved:Connect(function(child)
        if child:IsA("Tool") then
            task.wait(EQUIP_DELAY)
            equipNow(char)
        end
    end)

    local backpack = player:WaitForChild("Backpack", 8)
    if backpack then
        backpackConn = backpack.ChildAdded:Connect(function(child)
            if child:IsA("Tool") then
                task.wait(EQUIP_DELAY)
                equipNow(char)
            end
        end)
    end
end

if player.Character then
    task.spawn(bindCharacter, player.Character)
end

player.CharacterAdded:Connect(function(char)
    task.spawn(bindCharacter, char)
end)
