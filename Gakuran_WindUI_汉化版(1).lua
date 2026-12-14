-- Gakuran Combat Control v7.10.61 - WindUI 汉化版
-- 所有功能已移植到WindUI，提示文本已汉化

-- ==========================================
-- WindUI 加载
-- ==========================================
local WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/gycgchgyfytdttr/shenqin/refs/heads/main/ui.lua"))()

-- ==========================================
-- Gakuran 核心逻辑
-- ==========================================

if type(rawget(_G, "__GakuranCombinedBaseLoaded")) == "table"
    and rawget(_G, "__GakuranCombinedBaseLoaded").jobId == game.JobId then
    print("[Gakuran] 已在此会话中加载；请重启后再加载其他版本")
    return
end

_G.__GakuranCombinedBaseLoaded = {
    jobId = game.JobId,
    version = "v7.10.61-windui",
}

local function GakuranDelay(seconds, callback)
    task.spawn(function()
        task.wait(seconds)
        callback()
    end)
end

local function GakuranNormalizeBytes(bytes)
    if type(bytes) ~= "string" then return bytes end
    if string.sub(bytes, 1, 3) == "\239\187\191" then
        bytes = string.sub(bytes, 4)
    end
    return (string.gsub(bytes, "\r\n", "\n"))
end

local ExecutorGetPingValue = GetPingValue

local function GetPingValue()
    if type(ExecutorGetPingValue) == "function" then
        local ok, value = pcall(ExecutorGetPingValue)
        local number = ok and tonumber(value) or nil
        if number and number == number and number >= 0 and number <= 1000 then
            return number
        end
    end

    local okStats, stats = pcall(function()
        return game:GetService("Stats")
    end)

    if okStats and stats then
        local okItem, item = pcall(function()
            return stats.Network.ServerStatsItem["Data Ping"]
        end)

        if okItem and item then
            local okValue, value = pcall(function()
                return item:GetValue()
            end)
            local number = okValue and tonumber(value) or nil
            if number and number == number and number >= 0 and number <= 1000 then
                return number
            end
        end
    end

    return 0
end

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local UIS = game:GetService("UserInputService")
local SelectedFolder = nil

-- 加载ESP工具
local URL = "https://raw.githubusercontent.com/artxficial/matchastuff/main/esp_utility.lua"
loadstring(game:HttpGet(URL))()

        callback()
    end)
end

local function GakuranNormalizeBytes(bytes)
    if type(bytes) ~= "string" then return bytes end
    if string.sub(bytes, 1, 3) == "\239\187\191" then
        bytes = string.sub(bytes, 4)
    end
    return (string.gsub(bytes, "\r\n", "\n"))
end

local ExecutorGetPingValue = GetPingValue

local function GetPingValue()
    if type(ExecutorGetPingValue) == "function" then
        local ok, value = pcall(ExecutorGetPingValue)
        local number = ok and tonumber(value) or nil
        if number and number == number and number >= 0 and number <= 1000 then
            return number
        end
    end

    local okStats, stats = pcall(function()
        return game:GetService("Stats")
    end)

    if okStats and stats then
        local okItem, item = pcall(function()
            return stats.Network.ServerStatsItem["Data Ping"]
        end)

        if okItem and item then
            local okValue, value = pcall(function()
                return item:GetValue()
            end)
            local number = okValue and tonumber(value) or nil
            if number and number == number and number >= 0 and number <= 1000 then
                return number
            end
        end
    end

    return 0
end

local RunService = game:GetService("RunService")

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local UIS = game:GetService("UserInputService")
local SelectedFolder = nil

local URL = "https://raw.githubusercontent.com/artxficial/matchastuff/main/esp_utility.lua"
loadstring(game:HttpGet(URL))()

_G.AnimationTracker = nil
loadstring([==[
local HttpService = game:GetService("HttpService")

local VERSION_ROOT = "https://offsets.imtheo.lol"
local VERSIONS_URL = VERSION_ROOT .. "/versions"

local SOURCES = {
    "https://offsets.ntgetwritewatch.workers.dev/offsets.json",
    "https://offsets.imtheo.lol/Offsets.json",
    "https://artxficial.dev/misc/theo",
}

local function DiscoverSources()
    local urls = {}
    local ok, body = pcall(function()
        return game:HttpGet(VERSIONS_URL)
    end)

    if ok and type(body) == "string" and #body > 2 then
        local decoded, list = pcall(function()
            return HttpService:JSONDecode(body)
        end)

        if decoded and type(list) == "table" then
            if type(list.versions) == "table" then
                list = list.versions
            end

            local latest, latestStamp
            for _, entry in ipairs(list) do
                if type(entry) == "table" and type(entry.version) == "string" then
                    local stamp = tostring(entry.last_updated or entry.created_at or "")
                    if not latestStamp or stamp > latestStamp then
                        latest, latestStamp = entry.version, stamp
                    end
                end
            end

            if latest then
                urls[#urls + 1] = VERSION_ROOT .. "/" .. latest .. "/offsets.json"
            end
        end
    end

    for _, url in ipairs(SOURCES) do
        urls[#urls + 1] = url
    end

    return urls
end

local CACHE_FOLDER = "GakuranConfigs"
local CACHE_PATH = CACHE_FOLDER .. "/offsets_cache.json"

local function ToOffset(value)
    if type(value) == "number" then
        if value == value and math.abs(value) ~= math.huge and value >= 0 then
            return math.floor(value)
        end
        return nil
    end

    if type(value) == "string" then
        local hex = string.match(value, "^%s*0[xX](%x+)%s*$")
        if hex then return tonumber(hex, 16) end

        local dec = string.match(value, "^%s*(%d+)%s*$")
        if dec then return tonumber(dec) end
    end

    return nil
end

local function Key(name)
    return (tostring(name):lower():gsub("[%s_%-%.]", ""))
end

local function IndexNodes(root)
    local paths, leaves, seen = {}, {}, {}

    local function walk(node, prefix, depth)
        if type(node) ~= "table" or depth > 5 or seen[node] then return end
        seen[node] = true

        for name, value in pairs(node) do
            if type(name) == "string" then
                local key = Key(name)
                local path = prefix == "" and key or (prefix .. "." .. key)

                if type(value) == "table" then
                    walk(value, path, depth + 1)
                else
                    if paths[path] == nil then paths[path] = value end

                    local list = leaves[key]
                    if not list then
                        list = {}
                        leaves[key] = list
                    end
                    list[#list + 1] = value
                end
            end
        end
    end

    walk(root, "", 0)
    return paths, leaves
end

local function Pick(paths, leaves, section, field)
    local wanted = Key(section) .. "." .. Key(field)
    local best, bestLength
    local suffix = "." .. wanted

    for path, value in pairs(paths) do
        if type(path) == "string"
            and (path == wanted or string.sub(path, -(#suffix)) == suffix) then

            local number = ToOffset(value)

            if number and (not bestLength or #path < bestLength) then
                best, bestLength = number, #path
            end
        end
    end

    if best then return best end

    for _, value in ipairs(leaves[Key(field)] or {}) do
        local number = ToOffset(value)
        if number then return number end
    end

    return nil
end

local function Resolve(payload)
    if type(payload) ~= "table" then return nil end

    local roots = {payload}
    for _, wrapper in ipairs({"Offsets", "offsets", "data", "Data", "Result", "result"}) do
        local nested = payload[wrapper]
        if type(nested) == "table" then
            roots[#roots + 1] = nested
        end
    end

    for _, root in ipairs(roots) do
        local paths, leaves = IndexNodes(root)
        local resolved = {
            AnimationId = Pick(paths, leaves, "Misc", "AnimationId"),
            ClassDescriptor = Pick(paths, leaves, "Instance", "ClassDescriptor"),
            ClassName = Pick(paths, leaves, "Instance", "ClassName"),
            Name = Pick(paths, leaves, "Instance", "Name"),
            TimePosition = Pick(paths, leaves, "AnimationTrack", "TimePosition"),
            Animation = Pick(paths, leaves, "AnimationTrack", "Animation"),
            Speed = Pick(paths, leaves, "AnimationTrack", "Speed"),
            IsPlaying = Pick(paths, leaves, "AnimationTrack", "IsPlaying"),
            ActiveAnimations = Pick(paths, leaves, "Animator", "ActiveAnimations"),
        }

        if resolved.AnimationId
            and resolved.Name
            and resolved.TimePosition
            and resolved.Animation
            and resolved.Speed
            and resolved.IsPlaying
            and resolved.ActiveAnimations then
            return resolved
        end
    end

    return nil
end

local offsets, offsetSource

if type(memory_read) == "function" then
    for _, url in ipairs(DiscoverSources()) do
        local fetched, body = pcall(function()
            return game:HttpGet(url)
        end)

        if fetched and type(body) == "string" and #body > 2 and #body < 1048576 then
            local decoded, payload = pcall(function()
                return HttpService:JSONDecode(body)
            end)

            if decoded then
                local resolved = Resolve(payload)

                if resolved then
                    offsets, offsetSource = resolved, url
                    pcall(function()
                        if type(isfolder) == "function"
                            and type(makefolder) == "function"
                            and not isfolder(CACHE_FOLDER) then
                            makefolder(CACHE_FOLDER)
                        end
                        if type(writefile) == "function" then
                            writefile(CACHE_PATH, body)
                        end
                    end)
                    break
                end

                print(
                    "[Gakuran] "
                        .. url
                        .. " returned offsets without the required fields; trying the next mirror"
                )
            end
        end
    end

    if not offsets and type(readfile) == "function" then
        local readOk, body = pcall(readfile, CACHE_PATH)

        if readOk and type(body) == "string" then
            local decoded, payload = pcall(function()
                return HttpService:JSONDecode(body)
            end)

            if decoded then
                offsets = Resolve(payload)
                if offsets then
                    offsetSource = "cached " .. CACHE_PATH
                end
            end
        end
    end
end

if offsets then
    print("[Gakuran] animation offsets loaded from " .. tostring(offsetSource))
else
    print(
        "[Gakuran] no usable animation offsets; combat reads are disabled "
            .. "but the menu and settings still load"
    )
end

_G.__GakuranAnimationAvailable = offsets ~= nil
_G.__GakuranAnimationIdOffset = offsets and offsets.AnimationId or 0

local KnownOffsets = {
    ["AnimationId"] = offsets and offsets.AnimationId,
    ["ClassDescriptor"] = offsets and offsets.ClassDescriptor, -- const
    ["ClassDescriptorToClassName"] = offsets and offsets.ClassName, -- const
    ["Name"] = offsets and offsets.Name, -- const
    ["TimePosition"] = offsets and offsets.TimePosition,
    ["ActiveAnimations"] = offsets and offsets.ActiveAnimations, -- const
    ["Animation"] = offsets and offsets.Animation,
    ["Speed"] = offsets and offsets.Speed,
    ["IsPlaying"] = offsets and offsets.IsPlaying,
    -- Node Structure
    ["NodeNext"] = 0x10,
}

local function GakuranSafeMemoryRead(valueType, address)
    if type(address) ~= "number" or address < 0x10000 then
        return nil
    end

    local ok, value = pcall(memory_read, valueType, address)
    if not ok then
        return nil
    end

    return value
end

local function GetAnimatorAddress(Character)
    if not offsets then return nil end
    if not Character or Character.Address == 0 then return nil end

    local Humanoid = Character:FindFirstChildWhichIsA("Humanoid")
    if not Humanoid then return nil end

    local Animator = Humanoid:FindFirstChildWhichIsA("Animator")
    return Animator and Animator.Address or nil
end

local function GetPlayingAnimationTracks(Character)
    local AnimatorAddress = GetAnimatorAddress(Character)
    if not AnimatorAddress then
        print("Failed to resolve Animator.")
        return
    end

    -- This is the address of the head of the linked list of active animations
    local ListHead_Ptr = GakuranSafeMemoryRead("uintptr_t", AnimatorAddress + KnownOffsets.ActiveAnimations)
    if not ListHead_Ptr or ListHead_Ptr == 0 then
        return
    end

    -- When you read the pointer at the head, you get the first node in the list (or the head itself if the list is empty)
    local firstNode = GakuranSafeMemoryRead("uintptr_t", ListHead_Ptr)
    if not firstNode or firstNode == 0 or firstNode == ListHead_Ptr then
        return {}
    end

    local AnimationTracks = {}
    local currentNode = firstNode
    local foundCount = 0
    local seenNodes = {}
    local visitedNodes = 0

    while currentNode and currentNode ~= 0 and currentNode ~= ListHead_Ptr do
        if seenNodes[currentNode] or visitedNodes >= 50 then break end
        seenNodes[currentNode] = true
        visitedNodes = visitedNodes + 1

        -- 1. Read the track data from the current node first
        local track = GakuranSafeMemoryRead("uintptr_t", currentNode + KnownOffsets.NodeNext)

        if track then
            foundCount = foundCount + 1
            AnimationTracks[foundCount] = track
        end

        if foundCount >= 50 then
            break
        end

        -- 2. Look ahead to see where we go next
        local nextNode = GakuranSafeMemoryRead("uintptr_t", currentNode)

        if nextNode == ListHead_Ptr then
            break -- Safe to exit now; we fully processed currentNode
        elseif nextNode == 0 or not nextNode then
            break
        end

        currentNode = nextNode
    end

    return AnimationTracks
end

local function GetTimePosition(AnimationTrackAddress)
    if not AnimationTrackAddress or AnimationTrackAddress == 0 then return nil end

    local TimePosition = GakuranSafeMemoryRead("float", AnimationTrackAddress + KnownOffsets.TimePosition)

    return TimePosition
end

local function ExtractAnimationTrackInfo(AnimationTrackAddress)
    if not offsets then return nil end
    if not AnimationTrackAddress or AnimationTrackAddress == 0 then return nil end

    local Animation = GakuranSafeMemoryRead("uintptr_t", AnimationTrackAddress + KnownOffsets.Animation)
    if type(Animation) ~= "number" or Animation < 0x10000 then return nil end
    local AnimationIdPointer = GakuranSafeMemoryRead("uintptr_t", Animation + KnownOffsets.AnimationId)
    local AnimationId = GakuranSafeMemoryRead("string", AnimationIdPointer)
    if type(AnimationId) ~= "string" or not string.match(AnimationId, "%d+") then return nil end

    local NamePtr = GakuranSafeMemoryRead("uintptr_t", AnimationTrackAddress + KnownOffsets.Name)
    local Name = GakuranSafeMemoryRead("string", NamePtr)
    if type(Name) ~= "string" or #Name == 0 or #Name > 100 then
        Name = AnimationId
    else
        for i = 1, #Name do
            local byte = string.byte(Name, i)
            if byte < 32 or byte > 126 then Name = AnimationId; break end
        end
    end
    local TimePosition = GakuranSafeMemoryRead("float", AnimationTrackAddress + KnownOffsets.TimePosition)
    local Speed = GakuranSafeMemoryRead("float", AnimationTrackAddress + KnownOffsets.Speed)
    local IsPlaying = GakuranSafeMemoryRead("byte", AnimationTrackAddress + KnownOffsets.IsPlaying)

    return {
        Address = AnimationTrackAddress,
        Name = Name,
        AnimationId = AnimationId,
        TimePosition = TimePosition,
        Speed = Speed,
        IsPlaying = IsPlaying
    }
end


local Signal = {}
Signal.__index = Signal

function Signal.new()
    return setmetatable({ _listeners = {} }, Signal)
end

function Signal:Connect(callback)
    table.insert(self._listeners, callback)
    return {
        Disconnect = function()
            for i = 1, #self._listeners do
                if self._listeners[i] == callback then
                    table.remove(self._listeners, i)
                    break
                end
            end
        end
    }
end

function Signal:Fire(...)
    for i = 1, #self._listeners do
        self._listeners[i](...)
    end
end

local AnimationTracker = {}
AnimationTracker.__index = AnimationTracker
AnimationTracker.Available = offsets ~= nil
AnimationTracker.Source = offsetSource

function AnimationTracker.new(IgnoreIds)
    local self = setmetatable({}, AnimationTracker)

    self.AnimationAdded = Signal.new()
    self.AnimationUpdated = Signal.new()
    self.AnimationRemoved = Signal.new()
    self.IgnoreIds = IgnoreIds or {}

    self._cachedTracks = {}
    self._lastSeenAt = {}
    self._failedTracks = {}

    return self
end

-- BATCH UPDATE: Reads, updates, cleans up, and returns all active animations at once
function AnimationTracker:Update(character)
    if not offsets then return {} end

    local updateNow = os.clock()
    local tracksPlaying = GetPlayingAnimationTracks(character)
    if not tracksPlaying then return {} end

    local currentAddresses = {}
    local activeSnapshot = {}

    -- 1. Batch process all currently playing tracks
    for i = 1, #tracksPlaying do
        local address = tracksPlaying[i]

        currentAddresses[address] = true
        self._lastSeenAt[address] = updateNow

        local info = self._cachedTracks[address]
        local newlyExtracted = false

        if not info and updateNow >= (self._failedTracks[address] or 0) then
            info = ExtractAnimationTrackInfo(address)
            if info then
                self._cachedTracks[address] = info
                newlyExtracted = true
            else
                self._failedTracks[address] = updateNow + 0.15
            end
        end

        if info then
            -- 2. Check the Ignore List
            local assetId = info.AnimationId
            local numericId = assetId and tonumber(string.match(tostring(assetId), "%d+"))

            -- If the ID is found in the ignore list, skip the rest of the loop
            if numericId and table.find(self.IgnoreIds, numericId) then
                continue
            end

            -- 3. Process Valid Tracks
            if newlyExtracted then
                self.AnimationAdded:Fire(info)
            end

            local observedTime = GetTimePosition(address)
            info._GakuranTimeObserved = observedTime ~= nil
            local liveTime = observedTime or info.TimePosition
            info.TimePosition = liveTime
            if updateNow >= (info._GakuranNextSpeedRead or 0) then
                info._GakuranNextSpeedRead = updateNow + (1 / 60)
                local liveSpeed = GakuranSafeMemoryRead(
                    "float",
                    address + KnownOffsets.Speed
                )
                if liveSpeed then
                    info.Speed = liveSpeed
                end
                info.IsPlaying = GakuranSafeMemoryRead("byte", address + KnownOffsets.IsPlaying)
            end

            self.AnimationUpdated:Fire(info, liveTime)
            table.insert(activeSnapshot, info)
        end
    end

    for address, lastSeenAt in pairs(self._lastSeenAt) do
        if not currentAddresses[address]
            and updateNow - (lastSeenAt or 0) > 0.25 then

            local cachedInfo = self._cachedTracks[address]
            if cachedInfo then
                self.AnimationRemoved:Fire(cachedInfo)
            end

            self._cachedTracks[address] = nil
            self._lastSeenAt[address] = nil
            self._failedTracks[address] = nil
        end
    end

    return activeSnapshot
end

print("[AnimationTracker] Functions were imported, use Tracker:Update() in a loop v1.2")

_G.AnimationTracker = AnimationTracker
return AnimationTracker
]==])()

if type(_G.AnimationTracker) ~= "table" then
    _G.__GakuranCombinedBaseLoaded = nil
    print("[Gakuran] animation tracker chunk failed to build; startup cancelled.")
    return
end

if not _G.__GakuranAnimationAvailable then
    print("[Gakuran] running without animation offsets: parry and Auto R stay idle until a mirror or cache resolves.")
end

-- INSui uses one process-wide instance key and destroys an older window when
-- any other script loads the same library. Give Gakuran its own namespace so
-- another menu cannot silently close this one. The library's delayed native

-- ==========================================
-- 创建主窗口
-- ==========================================
local Window = WindUI:CreateWindow({
    Title = "GAKURAN 战斗控制",
    Icon = "shield",
    Author = "v7.10.61",
    Folder = "GakuranConfigs",
    Size = UDim2.fromOffset(650, 550),
    Theme = "Dark",
    HideSearchBar = false,
    ScrollBarEnabled = true,
    Resizable = true,
})

-- ==========================================
-- 创建Tab
-- ==========================================
local Overview_Tab = Window:Tab({ Title = "总览", Icon = "home" })
local AP_Tab = Window:Tab({ Title = "自动招架", Icon = "shield" })
local Config_Tab = Window:Tab({ Title = "风格配置", Icon = "sliders" })
local Blatant_Tab = Window:Tab({ Title = "战斗", Icon = "sword" })
local Profiles_Tab = Window:Tab({ Title = "配置管理", Icon = "folder" })
local AutoR_Tab = Window:Tab({ Title = "自动R", Icon = "zap" })

-- ==========================================
-- 创建Section
-- ==========================================
local Save_Section = Profiles_Tab:Section({ Title = "保存配置" })
local Files_Section = Profiles_Tab:Section({ Title = "加载配置" })
local Manage_Section = Profiles_Tab:Section({ Title = "管理配置" })

local Config_Section = AP_Tab:Section({ Title = "全局配置" })
local Folders_Section = AP_Tab:Section({ Title = "文件夹" })
local AP_Section = AP_Tab:Section({ Title = "招架设置" })
local AutoplaySection = AP_Tab:Section({ Title = "自动播放" })
local ClipboardSection = AP_Tab:Section({ Title = "日志" })

local TimingDiag_Section = Blatant_Tab:Section({ Title = "时序诊断" })
local Combat_Section = Blatant_Tab:Section({ Title = "战斗辅助" })
local Movement_Section = Blatant_Tab:Section({ Title = "移动" })
local Performance_Section = Blatant_Tab:Section({ Title = "性能" })

local StyleTimings_Section = Config_Tab:Section({ Title = "反应时间" })
local StyleEditor_Section = Config_Tab:Section({ Title = "风格编辑器" })
local DefaultTiming_Section = Config_Tab:Section({ Title = "默认配置" })

local AutoR_Main = AutoR_Tab:Section({ Title = "通用自动R" })
local AutoR_Status = AutoR_Tab:Section({ Title = "状态" })

-- ==========================================
-- UI元素创建辅助函数
-- ==========================================

local UI_Library = {}

function UI_Library:Notify(title, message)
    WindUI:Notify({
        Title = tostring(title or "通知"),
        Content = tostring(message or ""),
        Duration = 3,
    })
end

-- 为元素添加Set方法
local function AddSetMethod(element)
    if element and not element.Set then
        element.Set = function(self, value)
            if self.SetValue then
                self:SetValue(value)
            end
        end
    end
    return element
end

-- 为Toggle添加Get方法
local function AddGetMethod(element)
    if element and not element.Get then
        element.Get = function(self)
            if self.GetValue then
                return self:GetValue()
            end
            return self.Default or false
        end
    end
    return element
end

-- 为元素添加AddKeybind方法
local function AddKeybindMethod(element)
    if element and not element.AddKeybind then
        element.AddKeybind = function(self, key, mode, callback)
            return self
        end
    end
    return element
end

-- 为元素添加SetText方法
local function AddSetTextMethod(element)
    if element and not element.SetText then
        element.SetText = function(self, text)
            if self.SetValue then
                self:SetValue(tostring(text))
            end
        end
    end
    return element
end

-- 包装元素
local function WrapElement(element)
    element = AddSetMethod(element)
    element = AddGetMethod(element)
    element = AddKeybindMethod(element)
    element = AddSetTextMethod(element)
    return element
end

-- 创建Toggle
local function CreateToggle(section, title, default, callback)
    local elem = section:Toggle({ Title = title, Default = default, Callback = callback or function() end })
    return WrapElement(elem)
end

-- 创建Slider
local function CreateSlider(section, title, default, min, max, increment, suffix, callback)
    local elem = section:Slider({ 
        Title = title, 
        Min = min, 
        Max = max, 
        Default = default, 
        Increment = tonumber(increment) or 0.001,
        Suffix = suffix or "",
        Callback = callback or function() end 
    })
    return WrapElement(elem)
end

-- 创建Dropdown
local function CreateDropdown(section, title, options, default, callback)
    local elem = section:Dropdown({ 
        Title = title, 
        Options = options, 
        Default = default, 
        Callback = callback or function() end 
    })
    return WrapElement(elem)
end

-- 创建Button
local function CreateButton(section, title, callback)
    local elem = section:Button({ Title = title, Callback = callback or function() end })
    return WrapElement(elem)
end

-- 创建Label
local function CreateLabel(section, title, text)
    local elem = section:Label({ Title = title, Text = text or "" })
    return WrapElement(elem)
end

-- 创建Textbox
local function CreateTextbox(section, title, default, callback)
    local elem = section:Textbox({ Title = title, Default = default, Callback = callback or function() end })
    return WrapElement(elem)
end

-- 创建Divider
local function CreateDivider(section, title)
    local elem = section:Label({ Title = title or "---", Text = "" })
    return WrapElement(elem)
end

-- 创建Info
local function CreateInfo(section, text)
    local elem = section:Label({ Title = "信息", Text = tostring(text or "") })
    return WrapElement(elem)
end

-- 创建Space
local function CreateSpace(section, px)
    -- WindUI没有space元素，跳过
end

print("WindUI window created")
local GameConfig = {
    ["KarateAnims"] = {
        ["rbxassetid://136346659171696"] = {
            DisplayName = "1stM1",
            ReactionTime = 0.15,
        },
        ["rbxassetid://137514920199894"] = {
            DisplayName = "2ndM1",
            ReactionTime = 0.15,
        },
        ["rbxassetid://72779501873271"] = {
            DisplayName = "3rdM1",
            ReactionTime = 0.15,
        },
        ["rbxassetid://127487637547915"] = {
            DisplayName = "4thM1",
            ReactionTime = 0.15,
        },
        ["rbxassetid://116278224437295"] = {
            DisplayName = "M2",
            ReactionTime = 0.3,
        },
    },
    ["AliAnims"] = {
        ["rbxassetid://103211517133243"] = {
            DisplayName = "1stM1",
            ["ReactionTime"] = 0.12,
        },
        ["rbxassetid://88548871262625"] = {
            DisplayName = "2ndM1",
            ["ReactionTime"] = 0.17,
        },
        ["rbxassetid://104356393941647"] = {
            DisplayName = "3rdM1",
            ["ReactionTime"] = 0.21,
        },
        ["rbxassetid://109925400698635"] = {
            DisplayName = "4thM1",
            ["ReactionTime"] = 0.11,
        },
        ["rbxassetid://92831721340116"] = {
            DisplayName = "M2",
            ReactionTime = 0.3,
        },
        ["rbxassetid://81488798354194"] = {
            DisplayName = "M2Right",
            ReactionTime = 0.3,
        },
    },
    ["BasicAnims"] = {
        ["rbxassetid://100661797632126"] = {
            DisplayName = "1stM1"
        },
        ["rbxassetid://117315538657801"] = {
            DisplayName = "2ndM1"
        },
        ["rbxassetid://83771012317903"] = {
            DisplayName = "3rdM1"
        },
        ["rbxassetid://129031831390386"] = {
            DisplayName = "4thM1"
        },
        ["rbxassetid://80331331149375"] = {
            DisplayName = "M2",
            ReactionTime = 0.3,
        },
        ["M1Time"] = 0.14,
    },
    ["WrestlingAnims"] = {
        ["rbxassetid://124808151650835"] = {
            DisplayName = "1stM1",
        },
        ["rbxassetid://79996486219181"] = {
            DisplayName = "2ndM1",
        },
        ["rbxassetid://115207134396914"] = {
            DisplayName = "3rdM1",
        },
        ["rbxassetid://74020075116139"] = {
            DisplayName = "4thM1",
        },
        ["rbxassetid://91419261625463"] = {
            DisplayName = "M2",
            ReactionTime = 0.3,
        },
        ["M1Time"] = 0.15,

    },
    ["MuayThaiAnims"] = {
        ["rbxassetid://137299369381761"] = {
            DisplayName = "M2",
            ReactionTime = 0.3,
        },
        ["rbxassetid://90445272780399"] = {
            DisplayName = "4thM1",
            ParryTime = 0.08,
        },
        ["rbxassetid://103717575086418"] = {
            DisplayName = "3rdM1",
            ParryTime = 0.08,
        },
        ["rbxassetid://136830198456192"] = {
            DisplayName = "2ndM1",
            ParryTime = 0.08,
            
        },
        ["rbxassetid://110917888708142"] = {
            DisplayName = "1stM1",
            ParryTime = 0.08,
        },
        ["M1Time"] = 0.1,        
    },
    ["BoxingAnims"] = {
        ["rbxassetid://132913269853139"] = {
            DisplayName = "1stM1",
            ReactionTime = 0.17,
        },
        ["rbxassetid://76033376851583"] = {
            DisplayName = "2ndM1",
            ReactionTime = 0.17,
        },
        ["rbxassetid://126463147281440"] = {
            DisplayName = "3rdM1",
            ReactionTime = 0.17,
            
        },
        ["rbxassetid://75666664304014"] = {
            DisplayName = "4thM1",
            ReactionTime = 0.17,
        },
        ["rbxassetid://128921678079615"] = {
            DisplayName = "M2",
            ParryFunction = function(data)
                if data.RegistryData.Processed == true then return end 
                
                data.RegistryData.Processed = true
                task.spawn(function()
                    local random = math.random(1,10)

                    task.wait(.4)
                    BlockStart(os.clock(), 0.5)
                    task.wait(.3)
                    Dodge()
                --    task.wait(.33)
                --    Dodge()

                   --[[ if random < 5 then  
                        print("Boxing parry 1")
                        task.wait(.3)

                        BlockStart(os.clock())
                    else
                        print("Boxing parry 2")
                        task.wait(.3)
                        Dodge()
                        task.wait(.35)
                        BlockStart(os.clock(), 0.6)
                    end]]
                  
                end)
            end,
        },
    },
    ["HakariAnims"] = {
        ["rbxassetid://82855179231529"] = {
            DisplayName = "MomentumM2"
        },
        ["rbxassetid://123215666398014"] = {
            DisplayName = "1stM1",
            ReactionTime = 0.15,
        },
        ["rbxassetid://100249628136368"] = {
            DisplayName = "2ndM1",
            ReactionTime = 0.17,
        },
        ["rbxassetid://101160496635774"] = {
            DisplayName = "3rdM1",
            ReactionTime = 0.15,
        },
        ["rbxassetid://76458394174684"] = {
            DisplayName = "4thM1",
            ReactionTime = 0.21,
        },
        ["rbxassetid://78127273702521"] = {
            DisplayName = "M2",
            ReactionTime = 0.19,
        },
    },
    ["CapoeiraAnims"] = {
        ["rbxassetid://91953931348325"] = {
            DisplayName = "1stM1",
            ReactionTime = 0.15,
        },
        ["rbxassetid://127465095270110"] = {
            DisplayName = "2ndM1",
            ReactionTime = 0.22,
        },
        ["rbxassetid://79017113400162"] = {
            DisplayName = "3rdM1",
            ReactionTime = 0.16,
        },
        ["rbxassetid://98872276178039"] = {
            DisplayName = "4thM1",
            ReactionTime = 0.16,
        },
        ["rbxassetid://101740002500802"] = {
            DisplayName = "M2",
            ReactionTime = 0.32,
        }
    },
    ["SluggerAnims"] = {
        ["rbxassetid://78852386182257"] = {
            DisplayName = "1stM1",
            ReactionTime = 0.24,
        },
        ["rbxassetid://89706363973188"] = {
            DisplayName = "2ndM1",
            ReactionTime = 0.22,
        },
        ["rbxassetid://127941398150401"] = {
            DisplayName = "3rdM1",
            ReactionTime = 0.22
        },
        ["rbxassetid://97696355281722"] = {
            DisplayName = "4thM1",
            ReactionTime = 0.19,
        },
        ["rbxassetid://86882821333237"] = {
            DisplayName = "M2",
            ReactionTime = 0.65,
        }
    },
    ["StrikerAnims"] = {
        ["rbxassetid://79224782278508"] = {
            DisplayName = "1stM1"
        },
        ["rbxassetid://74337052553355"] = {
            DisplayName = "2ndM1"
        },
        ["rbxassetid://121264916189386"] = {
            DisplayName = "3rdM1"
        },
        ["rbxassetid://125556631043249"] = {
            DisplayName = "4thM1"
        },
        ["rbxassetid://128600830397859"] = {
            DisplayName = "M2"
        },
        ["rbxassetid://132840225082238"] = {
            DisplayName = "1stM1"
        },
        ["rbxassetid://88761422474765"] = {
            DisplayName = "2ndM1"
        },
        ["rbxassetid://98462236639320"] = {
            DisplayName = "3rdM1"
        },
        ["rbxassetid://122451562066756"] = {
            DisplayName = "4thM1"
        }
    },
    ["KureAnims"] = {
        ["rbxassetid://89598700542051"] = {
            DisplayName = "1stM1",
            ReactionTime = 0.16
        },
        ["rbxassetid://84100769626105"] = {
            DisplayName = "2ndM1",
            ReactionTime = 0.16
        },
        ["rbxassetid://75725487794798"] = {
            DisplayName = "3rdM1",
            ReactionTime = 0.16
        },
        ["rbxassetid://103586798765773"] = {
            DisplayName = "4thM1",
            ReactionTime = 0.16
        },
        ["rbxassetid://128246407698779"] = {
            DisplayName = "M2",
            ["ReactionTime"] = 0.1,
        },
    },
    ["LethweiAnims"] = {
        ["rbxassetid://126845586831338"] = {
            DisplayName = "1stM1",
        },
        ["rbxassetid://111506889308405"] = {
            DisplayName = "2ndM1",
        },
        ["rbxassetid://93862547414782"] = {
            DisplayName = "3rdM1",
        },
        ["rbxassetid://81747456615347"] = {
            DisplayName = "4thM1",
        },
        ["rbxassetid://98256190530845"] = {
            DisplayName = "M2",
        },
    },
    ["MishimaAnims"] = {
        ["rbxassetid://122564675454774"] = {
            DisplayName = "1stM1",
        },
        ["rbxassetid://124288660244802"] = {
            DisplayName = "2ndM1",
        },
        ["rbxassetid://116344736444569"] = {
            DisplayName = "3rdM1",
        },
        ["rbxassetid://109354190051977"] = {
            DisplayName = "4thM1",
        },
        ["rbxassetid://113531813891302"] = {
            DisplayName = "M2",
        },
    },
    ["JinAnims"] = {
        ["rbxassetid://89404705737555"] = { DisplayName = "1stM1" },
        ["rbxassetid://126407816250012"] = { DisplayName = "2ndM1" },
        ["rbxassetid://111599179234006"] = { DisplayName = "3rdM1" },
        ["rbxassetid://115508221180588"] = { DisplayName = "4thM1" },
        ["rbxassetid://90986005545750"] = { DisplayName = "M2" },
    },
    ["DragonAnims"] = {
        ["rbxassetid://90632031214738"] = { DisplayName = "1stM1" },
        ["rbxassetid://129870265426519"] = { DisplayName = "2ndM1" },
        ["rbxassetid://103119271372106"] = { DisplayName = "3rdM1" },
        ["rbxassetid://81350056849630"] = { DisplayName = "4thM1" },
        -- Both M2 IDs are registered; the flip kick and dropkick labels are unconfirmed.
        ["rbxassetid://101059515516534"] = { DisplayName = "M2" },
        ["rbxassetid://101850612921423"] = { DisplayName = "M2" },
    },
    ["PerfectcopyAnims"] = {
        ["rbxassetid://89266206062347"] = { DisplayName = "1stM1" },
        ["rbxassetid://118618177788645"] = { DisplayName = "2ndM1" },
        ["rbxassetid://92563642848078"] = { DisplayName = "3rdM1" },
        ["rbxassetid://129685126037621"] = { DisplayName = "4thM1" },
        ["rbxassetid://84779382426562"] = { DisplayName = "M2" },
        ["rbxassetid://123851034848865"] = { DisplayName = "M2" },
    },
    ["AkidoAnims"] = {
        ["rbxassetid://101667835774312"] = { DisplayName = "1stM1" },
        ["rbxassetid://72100016327641"] = { DisplayName = "2ndM1" },
        ["rbxassetid://86622096544948"] = { DisplayName = "3rdM1" },
        ["rbxassetid://116579071175823"] = { DisplayName = "4thM1" },
        ["rbxassetid://113723231962801"] = { DisplayName = "M2", Counter = true },
    },
    ["TaijustuAnims"] = {
        ["rbxassetid://112772003891760"] = { DisplayName = "1stM1" },
        ["rbxassetid://120968355159054"] = { DisplayName = "2ndM1" },
        ["rbxassetid://134363734889174"] = { DisplayName = "3rdM1" },
        ["rbxassetid://140439623648569"] = { DisplayName = "4thM1" },
        ["rbxassetid://70666956463595"] = { DisplayName = "M2" },
    },
    ["GiovannaAnims"] = {
        ["rbxassetid://135716459366783"] = { DisplayName = "1stM1" },
        ["rbxassetid://128178940723536"] = { DisplayName = "2ndM1" },
        ["rbxassetid://133339208745195"] = { DisplayName = "3rdM1" },
        ["rbxassetid://129619149164145"] = { DisplayName = "4thM1" },
        ["rbxassetid://84500842912133"] = { DisplayName = "M2" },
    },
    ["HikakenAnims"] = {
        ["rbxassetid://109471728828625"] = { DisplayName = "1stM1" },
        ["rbxassetid://92152402802393"] = { DisplayName = "2ndM1" },
        ["rbxassetid://139736320509560"] = { DisplayName = "3rdM1" },
        ["rbxassetid://80033824766939"] = { DisplayName = "4thM1" },
        ["rbxassetid://94916233438251"] = { DisplayName = "M2" },
    },
    ["WingChun"] = {
        ["rbxassetid://135699957281468"] = {
            DisplayName = "4thM1",
            ReactionTime = 0.52
        },
        ["rbxassetid://125237241325107"] = {
            DisplayName = "M2",
            ["ReactionTime"] = 0.06,
        },
        ["rbxassetid://94976161225956"] = {
            DisplayName = "1stM1",
            ReactionTime = 0.16
        },
        ["rbxassetid://130903067566077"] = {
            DisplayName = "2ndM1",
            ReactionTime = 0.16
        },
        ["rbxassetid://139503477666199"] = {
            DisplayName = "3rdM1",
            ReactionTime = 0.16
        },
    },
    ["HakariOtherAnims"] = {
        ["rbxassetid://126612786608030"] = {
            DisplayName = "1stM1"
        },
        ["rbxassetid://113719263885794"] = {
            DisplayName = "2ndM1"
        },
        ["rbxassetid://136305578634960"] = {
            DisplayName = "3rdM1"
        },
        ["rbxassetid://89039586375625"] = {
            DisplayName = "4thM1"
        },
        ["rbxassetid://82855179231529"] = {
            DisplayName = "MomentumM2"
        },
        ["rbxassetid://101619248052969"] = {
            DisplayName = "M2"
        },
    },
    ["Debug"] = {
        ["http://www.roblox.com/asset/?id=125750702"] = {
            DisplayName = "M1",
            ReactionTime = 0.3,
        },
    },
}

local IgnoreIds = {
73766443218740,111699625251889,85823794654077,99661732639863,106268941365574,109816855387997,122561749929324,129805948180599,
90752347516770,135133599113049,132695091086148,137015026151472,114511731321756,100794890036133,109303037515668,117293898907979,74690341409113,73090768467054,72284079162560,89016181362524,
76945839486275,101161965631044,128307941333158,85931837451298,91352556581859,77911299793653,129335968179665, 122384188141033,
132695766056641,113331696487725,124220338099067,99799500309776,108636808436488,90015977935891,87932588807124,132477488202815,102982320608759,109278619250401,79971841883936,97783129267001,72822821848529,79974955602012,77798715679680,85845666927963,108862846290180,108045962864902,93184693099565,120399899079666,99958962160522,
}

--IgnoreIds = {}


local ParriedAnimation = {"rbxassetid://100773926241456", "rbxassetid://102823909334302", "rbxassetid://96304721384743", "rbxassetid://82979105739696", "rbxassetid://96600699015093",
"rbxassetid://138519505081692",
}
local ParryingAnimation = {"rbxassetid://118147060185189", "rbxassetid://80135556847061", "rbxassetid://88718564310179"} -- Blocking
if not table.find(ParryingAnimation, "rbxassetid://129720157556221") then
    table.insert(ParryingAnimation, "rbxassetid://129720157556221")
end


local AutoParryRange = 10
local MaxCycleRange = 20
local ParryWindow = 0.2
local ProbabilityToParry = 100
local DefaultReactionTime = 0.1
local ParryOffset = 0
local BlockHoldTime = 0.27


-- ==========================================
do
local FlattenedConfig = {}

for styleName, assets in pairs(GameConfig) do

    for assetId, data in pairs(assets) do
        if assetId == "M1Time" then continue end
        if assets["M1Time"] then end 
        local flatData = table.clone(data) or {}  
        flatData.Style = styleName
        if data.DisplayName ~= "M2" and assets["M1Time"] then  
            flatData.ReactionTime = assets["M1Time"]
        elseif not data.ReactionTime then 
            flatData.DefaultReactionTime = DefaultReactionTime
        else 
            flatData.ReactionTime = data.ReactionTime
        end
        
        FlattenedConfig[assetId] = flatData
    end
end

GameConfig = FlattenedConfig

-- ==========================================
-- 创建UI元素（已汉化）
-- ==========================================

-- 自动招架设置
AP_Section:Label({ Title = "提示", Text = "按X选择目标或开启自动瞄准最近目标" })

local AutoParryToggle = AP_Section:Toggle({ Title = "自动招架", Default = true, Callback = function(v) end })
local AutoDodgeToggle = AP_Section:Toggle({ Title = "自动闪避", Default = true, Callback = function(v) end })
local AutoTargetNearest = AP_Section:Toggle({ Title = "自动瞄准最近", Default = false, Callback = function(v) end })
local MultiTarget = AP_Section:Toggle({ Title = "多目标", Default = true, Callback = function(v) end })
local HeightToggle = AP_Section:Toggle({ Title = "自动高度时序", Default = false, Callback = function(v) end })

GakuranExtraUI.HeightInfluenceSlider = AP_Section:Slider({ 
    Title = "高度影响", 
    Min = 0, 
    Max = 1, 
    Default = 1.00, 
    Increment = 0.05,
    Callback = function(v) GakuranExtraUI.HeightInfluence = v end 
})

GakuranExtraUI.HeightTimingModel = "原始"
AP_Section:Dropdown({ 
    Title = "高度时序模型", 
    Options = {"原始", "Trello估计"}, 
    Default = "原始",
    Callback = function(v) 
        GakuranExtraUI.HeightTimingModel = v == "原始" and "Original" or "Trello estimate"
    end 
})

GakuranExtraUI.TrelloReferenceHP = 100
AP_Section:Slider({ 
    Title = "Trello校准HP", 
    Min = 85, 
    Max = 115, 
    Default = 100, 
    Increment = 1,
    Callback = function(v) GakuranExtraUI.TrelloReferenceHP = v end 
})

GakuranExtraUI.TrelloReachMargin = 2
GakuranExtraUI.TrelloReachToggle = AP_Section:Toggle({ Title = "Trello M1范围上限", Default = false, Callback = function(v) end })
AP_Section:Slider({ 
    Title = "Trello范围余量", 
    Min = 0, 
    Max = 6, 
    Default = 2, 
    Increment = 0.25,
    Callback = function(v) GakuranExtraUI.TrelloReachMargin = v end 
})

-- 战斗辅助
Combat_Section:Label({ Title = "提示", Text = "X选择玩家，右Ctrl切换锁定" })

GakuranExtraUI.XTargetLabel = Combat_Section:Label({ Title = "X目标", Text = "无 - 按X或使用选择/循环" })

Combat_Section:Button({ Title = "选择/循环X目标", Callback = function() CycleEvent(true) end })
Combat_Section:Button({ Title = "清除X目标", Callback = function() GakuranExtraUI.SetXTarget(nil) UpdateTargetCharacters({}) end })

GakuranExtraUI.SnapToggle = Combat_Section:Toggle({ Title = "锁定目标", Default = false, Callback = function(v) end })
GakuranExtraUI.AntiFeintToggle = Combat_Section:Toggle({ Title = "反假动作", Default = false, Callback = function(v) end })

GakuranExtraUI.CriticalDefenseMode = "50/50 招架/闪避"
Combat_Section:Dropdown({ 
    Title = "暴击防御", 
    Options = {"普通", "50/50 F/Q", "Q冷却=F"}, 
    Default = "50/50 F/Q",
    Callback = function(v)
        if v == "50/50 F/Q" then
            GakuranExtraUI.CriticalDefenseMode = "50/50 Parry/Dodge"
        elseif v == "Q冷却=F" then
            GakuranExtraUI.CriticalDefenseMode = "Dash CD -> Parry"
        else
            GakuranExtraUI.CriticalDefenseMode = "Default"
        end
    end 
})

GakuranExtraUI.CriticalDashCooldownEstimate = 2.00
Combat_Section:Slider({ 
    Title = "Q冷却", 
    Min = 0.25, 
    Max = 3.00, 
    Default = 2.00, 
    Increment = 0.05,
    Callback = function(v) GakuranExtraUI.CriticalDashCooldownEstimate = v end 
})

GakuranExtraUI.WingChunCounterEscape = Combat_Section:Toggle({ Title = "咏春反制假动作", Default = false, Callback = function(v) end })
Combat_Section:Slider({ 
    Title = "假动作时间", 
    Min = 0.08, 
    Max = 0.35, 
    Default = 0.18, 
    Increment = 0.01,
    Callback = function(v) GakuranExtraUI.WingChunEscapeHold = v end 
})

GakuranExtraUI.CriticalAimLock = Combat_Section:Toggle({ Title = "暴击瞄准", Default = false, Callback = function(v) end })
Combat_Section:Slider({ 
    Title = "暴击瞄准范围", 
    Min = 4, 
    Max = 30, 
    Default = 12, 
    Increment = 1,
    Callback = function(v) GakuranExtraUI.CriticalAimRange = v end 
})

-- 移动
Movement_Section:Label({ Title = "提示", Text = "Z = 影步 | B = 影暴击" })

GakuranExtraUI.ShadowStepFDelay = 0.000
GakuranExtraUI.ShadowStepHold = 0.035
GakuranExtraUI.ShadowCriticalDelay = 0.255
GakuranExtraUI.ShadowCriticalHold = 0.080

Movement_Section:Slider({ Title = "Q>F延迟", Min = 0, Max = 0.080, Default = 0.000, Increment = 0.005, Callback = function(v) GakuranExtraUI.ShadowStepFDelay = v end })
Movement_Section:Slider({ Title = "Q+F按住", Min = 0.010, Max = 0.120, Default = 0.035, Increment = 0.005, Callback = function(v) GakuranExtraUI.ShadowStepHold = v end })
Movement_Section:Slider({ Title = "R延迟", Min = 0.030, Max = 0.300, Default = 0.255, Increment = 0.005, Callback = function(v) GakuranExtraUI.ShadowCriticalDelay = v end })
Movement_Section:Slider({ Title = "R按住", Min = 0.030, Max = 0.200, Default = 0.080, Increment = 0.005, Callback = function(v) GakuranExtraUI.ShadowCriticalHold = v end })

GakuranExtraUI.ShadowStepAction = Movement_Section:Toggle({ Title = "影步", Default = false, Callback = function(v) end })
GakuranExtraUI.ShadowCriticalAction = Movement_Section:Toggle({ Title = "影暴击", Default = false, Callback = function(v) end })

-- 性能
GakuranExtraUI.LowLagMode = Performance_Section:Toggle({ Title = "低延迟模式", Default = true, Callback = function(v) end })
GakuranExtraUI.TargetHealthToggle = Performance_Section:Toggle({ Title = "对手HP", Default = false, Callback = function(v) end })
Performance_Section:Slider({ Title = "HP查看范围", Min = 25, Max = 2000, Default = 75, Increment = 25, Callback = function(v) GakuranExtraUI.TargetHealthRange = v end })
GakuranExtraUI.PersonalHealthToggle = Performance_Section:Toggle({ Title = "个人HP", Default = false, Callback = function(v) end })

-- 时序诊断
TimingDiag_Section:Label({ Title = "提示", Text = "自测：清除、记录、战斗、停止、复制" })

local timingStyleOptions = {"所有风格"}
local timingStyleSeen = {}
for _, timingInfo in pairs(GameConfig) do
    if type(timingInfo) == "table" and timingInfo.Style then
        local timingStyleName = tostring(timingInfo.Style)
        if not timingStyleSeen[timingStyleName] then
            timingStyleSeen[timingStyleName] = true
            table.insert(timingStyleOptions, timingStyleName)
        end
    end
end
table.sort(timingStyleOptions, function(a, b)
    if a == b then return false end
    if a == "所有风格" then return true end
    if b == "所有风格" then return false end
    return a < b
end)

GakuranExtraUI.DiagStyleFilter = "所有风格"
TimingDiag_Section:Dropdown({ Title = "风格", Options = timingStyleOptions, Default = "所有风格", Callback = function(v) GakuranExtraUI.DiagStyleFilter = v == "所有风格" and "All Styles" or v end })

GakuranExtraUI.DiagToggle = TimingDiag_Section:Toggle({ Title = "记录测试日志", Default = false, Callback = function(v) end })

TimingDiag_Section:Button({ Title = "复制测试日志", Callback = function() local fn = rawget(_G, "__GakuranTimingDiagnosticsCopy") if fn then fn() end end })
TimingDiag_Section:Button({ Title = "清除测试日志", Callback = function() local fn = rawget(_G, "__GakuranTimingDiagnosticsClear") if fn then fn() end end })

GakuranExtraUI.GrappleTraceToggle = TimingDiag_Section:Toggle({ Title = "记录抓钩追踪", Default = false, Callback = function(v)
    local trace = GakuranExtraUI.GrappleTrace
    if not trace then return end
    if v then trace.Start() else trace.Stop("用户停止") end
end })

TimingDiag_Section:Button({ Title = "复制抓钩追踪", Callback = function() local trace = GakuranExtraUI.GrappleTrace if trace then trace.Copy() end end })

GakuranExtraUI.LearningToggle = TimingDiag_Section:Toggle({ Title = "时序学习器", Default = false, Callback = function(v) end })

TimingDiag_Section:Button({ Title = "复制学习时序", Callback = function() local fn = rawget(_G, "__GakuranLearningCopy") if fn then fn() end end })
TimingDiag_Section:Button({ Title = "重置学习时序", Callback = function() local fn = rawget(_G, "__GakuranLearningReset") if fn then fn() end end })

-- 自动播放
AutoplaySection:Toggle({ Title = "自动播放", Default = true, Callback = function(v) end })

-- 文件夹
TargetPool_Text = Folders_Section:Label({ Title = "目标池", Text = "无目标" })

Folders_Section:Slider({ Title = "最大循环范围", Min = 7, Max = 50, Default = 10, Increment = 1, Callback = function(v) MaxCycleRange = v end })
Folders_Section:Toggle({ Title = "包含本地角色", Default = false, Callback = function(v) IncludeLocalCharacter = v UpdateTargetPoolSection() end })

local folders = GetAllFoldersInWorkspace()
Folders_Section:Dropdown({ Title = "实时文件夹", Options = folders, Default = game.Workspace:FindFirstChild("Players") and "Players" or "Live", Callback = function(v) SelectedFolder = v UpdateTargetPoolSection() end })

-- 全局配置
Config_Section:Toggle({ Title = "调试招架", Default = false, Callback = function(v) end })
Config_Section:Slider({ Title = "自动招架范围", Min = 7, Max = 80, Default = 40, Increment = 0.1, Callback = function(v) AutoParryRange = v end })
Config_Section:Slider({ Title = "招架概率", Min = 1, Max = 100, Default = 100, Increment = 1, Callback = function(v) ProbabilityToParry = v end })

-- 日志
LoggedText = ClipboardSection:Label({ Title = "已记录", Text = "0" })
IgnoredText = ClipboardSection:Label({ Title = "已忽略", Text = "0" })

ClipboardSection:Toggle({ Title = "伤害日志", Default = false, Callback = function(v) if ToggleDamageLogger then ToggleDamageLogger(v) else PendingDamageLoggerState = v end end })
ClipboardSection:Button({ Title = "忽略未知", Callback = function() SetClipboardIgnoreList() AnimationsLoggedCache = {} AnimationsLoggedOrder = {} UpdateClipboardSection() end })
ClipboardSection:Button({ Title = "复制已记录", Callback = function() SetClipboardLoggedCache() end })
ClipboardSection:Button({ Title = "清除缓存", Callback = function() AnimationsLoggedCache = {} AnimationsLoggedOrder = {} UpdateClipboardSection() end })

-- 配置管理
_G.__GakuranSharedConfigManager = _G.__GakuranSharedConfigManager or {
    Format = "GakuranTimingConfig",
    Version = 5,
    Folder = "GakuranConfigs",
    ProfilePrefix = "Gakuran_",
    Selected = "实验延迟",
    PendingName = "我的配置",
}

Save_Section:Textbox({ Title = "配置名称", Default = "我的配置", Callback = function(v) _G.__GakuranSharedConfigManager.PendingName = tostring(v or "我的配置") end })
Save_Section:Button({ Title = "保存当前", Callback = function() local manager = _G.__GakuranSharedConfigManager if manager.SaveCurrent then manager.SaveCurrent() end end })

Files_Section:Dropdown({ Title = "配置", Options = {"原始时序", "实验延迟", "S配置"}, Default = "实验延迟", Callback = function(v) _G.__GakuranSharedConfigManager.Selected = v end })
Files_Section:Button({ Title = "加载选中", Callback = function() local manager = _G.__GakuranSharedConfigManager if manager.LoadNamed then manager.LoadNamed(manager.Selected) end end })
Files_Section:Button({ Title = "重置原始时序", Callback = function() local manager = _G.__GakuranSharedConfigManager if manager.ResetBasic then manager.ResetBasic() end end })

Manage_Section:Button({ Title = "复制当前配置", Callback = function() local manager = _G.__GakuranSharedConfigManager if manager.CopyCurrent then manager.CopyCurrent(manager.PendingName) end end })
Manage_Section:Button({ Title = "恢复上次保存", Callback = function() local manager = _G.__GakuranSharedConfigManager if manager.RestoreBackup then manager.RestoreBackup(manager.Selected) end end })
Manage_Section:Button({ Title = "删除选中配置", Callback = function() local manager = _G.__GakuranSharedConfigManager if manager.DeleteNamed then manager.DeleteNamed(manager.Selected) end end })

-- 自动R
AutoR.Toggle = AutoR_Main:Toggle({ Title = "自动R", Default = false, Callback = function(v) AutoR:SetEnabled(v, true) end })
AutoR.HeavyReadyToggle = AutoR_Main:Toggle({ Title = "重击就绪提示", Default = true, Callback = function(v) end })
AutoR.RecoverStaleToggle = AutoR_Main:Toggle({ Title = "恢复过期冷却标志", Default = false, Callback = function(v) AutoR.Config.AllowStaleCooldown = v == true end })
AutoR.StrictPlaybackToggle = AutoR_Main:Toggle({ Title = "严格播放标志(实验)", Default = false, Callback = function(v) AutoR.Config.StrictPlaybackState = v == true end })

AutoR_Main:Label({ Title = "提示", Text = "服务器冷却保持权威，恢复仅用于验证过的卡住标志" })
AutoR_Main:Button({ Title = "复制R追踪", Callback = function() if type(setclipboard) == "function" then setclipboard("Gakuran Auto R v7.10.61\n" .. table.concat(AutoR.Trace, "\n")) end end })
AutoR_Main:Button({ Title = "测试重击就绪提示", Callback = function() AutoR:NotifyHeavyReady("测试通知 - 提示正常工作", true) end })

AutoR.RangeSlider = AutoR_Main:Slider({ Title = "R范围", Min = 4, Max = 15, Default = AutoR.Config.HitRange, Increment = 0.5, Callback = function(v) AutoR.Config.HitRange = v end })
AutoR.EarlyLeadSlider = AutoR_Main:Slider({ Title = "R提前", Min = 0.15, Max = 0.40, Default = AutoR.Config.RLeadSeconds, Increment = 0.01, Callback = function(v) AutoR.Config.RLeadSeconds = v AutoR.Config.WingChunLeadSeconds = v AutoR.Config.AliLeadSeconds = v end })
AutoR.FallbackSlider = AutoR_Main:Slider({ Title = "基础R回退", Min = 6.0, Max = 14.0, Default = AutoR.Config.CooldownSeconds, Increment = 0.05, Callback = function(v) AutoR.Config.CooldownSeconds = v end })

AutoR.SettingsControls = {
    Enabled = AutoR.Toggle,
    HeavyReadyAlert = AutoR.HeavyReadyToggle,
    AllowStaleCooldown = AutoR.RecoverStaleToggle,
    StrictPlaybackState = AutoR.StrictPlaybackToggle,
    HitRange = AutoR.RangeSlider,
    RLeadSeconds = AutoR.EarlyLeadSlider,
    CooldownSeconds = AutoR.FallbackSlider,
}

AutoR_Status:Button({ Title = "打印自动R状态", Callback = function() local state = AutoR:GetRuntimeState() print("[Gakuran 自动R]", "状态=" .. tostring(state.status)) end })

-- 风格配置
DefaultTiming_Section:Slider({ Title = "招架偏移", Min = -0.2, Max = 0.2, Default = 0, Increment = 0.001, Callback = function(v) ParryOffset = v end })
DefaultTiming_Section:Label({ Title = "提示", Text = "正值延后招架，负值提前招架" })
DefaultTiming_Section:Toggle({ Title = "延迟补偿", Default = true, Callback = function(v) end })
DefaultTiming_Section:Slider({ Title = "默认招架窗口", Min = 0, Max = 1, Default = 0.2, Increment = 0.01, Callback = function(v) ParryWindow = v end })

-- 更新函数
function UpdateTargetPoolSection()
    local characters = GetAllCharactersInFolder()
    local names = {}
    for i, character in ipairs(characters) do
        table.insert(names, character.Name)
        if i == 10 then table.insert(names, "... (太多)") break end
    end
    local poolString = #names > 0 and table.concat(names, ", ") or "无目标"
    TargetPool_Text:SetText("目标池: " .. poolString)
end

function UpdateClipboardSection()
    local animationsLoggedCount = 0
    for _ in pairs(AnimationsLoggedCache or {}) do animationsLoggedCount += 1 end
    LoggedText:SetText("已记录: " .. animationsLoggedCount)
    IgnoredText:SetText("已忽略: " .. #(IgnoreIds or {}))
end

UpdateClipboardSection()

local ParryKey = string.byte("F")
local DodgeKey = string.byte("Q")

local KeyHeld = false

local Stunned = false

local AnimationTracker = AnimationTracker.new(IgnoreIds)
local LocalTracker = AnimationTracker.new(IgnoreIds)

local connection = nil
local previousHealth = 100
local lastCharacter = nil

local TargetCharacters = {}

GakuranExtraUI.GrappleTrace = {
    running = false,
    token = 0,
    rows = {},
    dropped = 0,
    startedAt = 0,
    maxRows = 300,
    maxSeconds = 60,
    sampleSeconds = 0.1,
}

function GakuranExtraUI.GrappleTrace.Add(message)
    local trace = GakuranExtraUI.GrappleTrace
    if #trace.rows >= trace.maxRows then
        table.remove(trace.rows, 1)
        trace.dropped = trace.dropped + 1
    end
    trace.rows[#trace.rows + 1] = string.format("%07.3f  %s", math.max(0, os.clock() - trace.startedAt), tostring(message))
end

function GakuranExtraUI.GrappleTrace.Stop(reason)
    local trace = GakuranExtraUI.GrappleTrace
    if trace.running then
        trace.Add("CAPTURE END: " .. tostring(reason or "stopped"))
        trace.running = false
        trace.token = trace.token + 1
    end
end

function GakuranExtraUI.GrappleTrace.Copy()
    local trace = GakuranExtraUI.GrappleTrace
    if type(setclipboard) ~= "function" then
        print("[Grapple Trace] Clipboard is unavailable.")
        return false
    end
    local header = "Gakuran grapple trace; relative seconds; "
        .. "no player names; oldest entries dropped: " .. tostring(trace.dropped)
    local text = header .. "\n" .. table.concat(trace.rows, "\n")
    setclipboard(text)
    print("[Grapple Trace] Copied " .. tostring(#trace.rows) .. " entries.")
    return true
end

function GakuranExtraUI.GrappleTrace.Start()
    local trace = GakuranExtraUI.GrappleTrace
    local class = _G.AnimationTracker
    if type(class) ~= "table" or type(class.new) ~= "function" then
        print("[Grapple Trace] Animation tracker is unavailable.")
        return false
    end
    if trace.running then trace.Stop("restarted") end
    trace.token = trace.token + 1
    local token = trace.token
    trace.rows = {}
    trace.dropped = 0
    trace.startedAt = os.clock()
    trace.running = true
    trace.Add("CAPTURE START: sample 0.1 s; max 60 s; manually note the grapple outcome and parry attempt")

    -- Only these private trackers are updated. Combat tracker event streams,
    -- timing, target selection, input handling and config remain untouched.
    local actors = {
        { label = "LOCAL", tracker = class.new({}), identity = nil, prior = {}, grapple = nil },
        { label = "TARGET", tracker = class.new({}), identity = nil, prior = {}, grapple = nil },
    }

    local function formatTrack(item)
        local pos = tonumber(item.TimePosition)
        local speed = tonumber(item.Speed)
        if pos and (pos ~= pos or math.abs(pos) > 10000) then pos = nil end
        if speed and (speed ~= speed or math.abs(speed) > 100) then speed = nil end
        return tostring(item.AnimationId) .. " time=" .. (pos and string.format("%.3f", pos) or "?")
            .. " speed=" .. (speed and string.format("%.3f", speed) or "?")
    end

    local function getGrapple(character)
        if not character then return "unavailable" end
        local ok, value = pcall(function() return character:GetAttribute("Grappling") end)
        if not ok then return "unknown" end
        if value == true then return "true" end
        if value == false then return "false" end
        return "unknown"
    end

    local function sampleActor(actor, character)
        local identity = character and tostring(character.Address or "unknown") or "missing"
        if identity ~= actor.identity then
            actor.identity = identity
            actor.prior = {}
            actor.grapple = nil
            actor.tracker = class.new({})
            trace.Add(actor.label .. (character and " ACTOR CHANGED" or " UNAVAILABLE"))
        end
        if not character then return end

        local ok, tracks = pcall(function() return actor.tracker:Update(character) end)
        if not ok or type(tracks) ~= "table" then tracks = {} end
        local current, visible = {}, {}
        for _, item in ipairs(tracks) do
            local rawId = item and item.AnimationId
            local id = type(rawId) == "string" and string.match(rawId, "%d+") or nil
            if id and #id <= 32 then
                local key = tostring(item.Address or (id .. ":" .. tostring(#visible + 1)))
                local record = { AnimationId = id, TimePosition = item.TimePosition, Speed = item.Speed }
                current[key] = record
                if #visible < 6 then visible[#visible + 1] = formatTrack(record) end
                if not actor.prior[key] then trace.Add(actor.label .. " TRACK START " .. formatTrack(record)) end
            end
        end
        for key, previous in pairs(actor.prior) do
            if not current[key] then trace.Add(actor.label .. " TRACK END " .. formatTrack(previous)) end
        end
        actor.prior = current
        local grapple = getGrapple(character)
        if grapple ~= actor.grapple then
            actor.grapple = grapple
            trace.Add(actor.label .. " GRAPPLING=" .. grapple .. " ACTIVE=" .. (#visible > 0 and table.concat(visible, "; ") or "none"))
        end
    end

    task.spawn(function()
        while trace.running and trace.token == token do
            if os.clock() - trace.startedAt >= trace.maxSeconds then
                trace.Stop("60 second limit")
                local toggle = GakuranExtraUI.GrappleTraceToggle
                if toggle and toggle.Set then toggle:Set(false) end
                break
            end
            local character = LocalPlayer and LocalPlayer.Character
            local target = TargetCharacters and TargetCharacters[1]
            sampleActor(actors[1], character)
            sampleActor(actors[2], target)
            task.wait(trace.sampleSeconds)
        end
    end)
    print("[Grapple Trace] Recording for up to 60 seconds. Select one opponent.")
    return true
end

local EspTrackers = {} 

local CurrentIndex = 1
local COLOR_WHITE = Color3.fromRGB(255, 255, 255)
local COLOR_RED = Color3.fromRGB(255, 50, 50)
local COLOR_GREEN = Color3.fromRGB(50, 255, 50)

local AnimationRegistry = {}
local LastPendingRegData = nil
local InputRegisteredTime = nil

local ParryRegisteredTime = nil
local InputLatency = 0 -- (Parry - Input)


local ParryState = {
    IDLE = "idle",

    INPUT_PENDING = "input_pending",   -- F was pressed locally, waiting for animation to appear
    PARRYING = "parrying",             -- Animation just appeared
    PARRYINGFAILED = "parryingfailed",       -- Animation didn't appear (Happens when you're on parry cooldown)

    STUNNED = "stunned",
    WINDOW_EXCEEDED = "window_exceeded", -- If you exceed the window cuz ur not targeting or ur

    SUCCESS = "parrysuccess"       -- Parrying animation was detected so its parrying right now
}

local CurrentParryState = ParryState.IDLE

-- ==========================================================
-- v7.6.0 Cooldown-Aware, Coarse-to-Fine Timing Learner
-- ==========================================================
-- Low-register design: all persistent state/helpers live behind ONE table.
--
-- Learning safety:
--   * disabled by default, with a UI switch to enable it;
--   * normal parry attacks only (never Wing Chun M2 counter);
--   * custom ParryFunction attacks are observed but never auto-learned;
--   * scores every definitive outcome at one exact timing value;
--   * ignores incomplete rows and failures inside the known parry cooldown;
--   * never mixes samples after a slider, parry-window or ping change;
--   * tests 10ms, 3ms or 1ms candidates based on baseline consistency;
--   * narrows automatically as the result becomes more consistent;
--   * at least 3 new eligible samples between changes;
--   * total learned adjustment is clamped to +/-0.025s;
--   * adjustments update the real timing AND its visible style slider;
--   * cold-search direction reverses instead of drifting upward forever;
--   * adjustments apply to the next attack immediately and persist to disk.
--
-- The learner intentionally refuses to guess when the data cannot tell whether
-- a miss was early or late.

local AdaptiveTiming = {
    Rows = {},
    ReportLimit = 1024,
    ReportCursor = 0,
    ObservedSamples = 0,
    ByRegData = setmetatable({}, {__mode = "k"}),
    RowByAnimKey = setmetatable({}, {__mode = "v"}),
    SnapByAnimKey = {},
    SnapKeys = {},
    SnapCursor = 0,

    InputRegData = nil,
    PendingCustomRegData = nil,
    PendingCustomUntil = 0,
    LastParryClock = 0,
    LastPerfectClock = 0,

    Learned = rawget(_G, "__GakuranLearnedTimingValues") or {},
    History = {},
    Meta = {},
    StorageFile = "gakuran-ap-learned-timings.json",
    LoadedFromDisk = false,

    SeedLearned = {
        BoxingAnims = {
            ["1stM1"] = 0.005,
            ["2ndM1"] = 0.002,
            ["3rdM1"] = 0.002,
            ["4thM1"] = 0.012,
        },
    },

    Settings = {
        MinSamples = 12,
        WindowSamples = 12,
        StableSuccessRate = 0.80,
        ImproveThreshold = 0.08,
        SimilarTolerance = 0.04,
        Step = 0.001,
        MediumStep = 0.003,
        CoarseStep = 0.010,
        CoarseScoreThreshold = 0.20,
        MediumScoreThreshold = 0.50,
        MaxAdjustment = 0.025,
        CooldownIgnoreSeconds = 0.82,
        MinParryWindow = 0.05,
        StableRecheckSamples = 24,
    },
}

_G.__GakuranLearnedTimingValues = AdaptiveTiming.Learned

do
    local function readLearnedFile(path)
        if type(isfile) ~= "function" or type(readfile) ~= "function" then
            return nil, "unavailable"
        end
        local checked, exists = pcall(isfile, path)
        if not checked or type(exists) ~= "boolean" then return nil, "unavailable" end
        if not exists then return nil, "missing" end
        local read, bytes = pcall(readfile, path)
        if not read or type(bytes) ~= "string" then return nil, "unavailable" end
        return bytes, "present"
    end

    local function decodeLearnedFile(bytes, forRuntime)
        local ok, values = pcall(function()
            return game:GetService("HttpService"):JSONDecode(bytes)
        end)
        if not ok or type(values) ~= "table" then return nil end
        for style, moves in pairs(values) do
            if type(style) ~= "string" or type(moves) ~= "table" then return nil end
            for move, raw in pairs(moves) do
                local n = tonumber(raw)
                if type(move) ~= "string" or not n or n ~= n or math.abs(n) == math.huge then
                    return nil
                end
                if forRuntime then
                    moves[move] = math.clamp(n, -AdaptiveTiming.Settings.MaxAdjustment, AdaptiveTiming.Settings.MaxAdjustment)
                end
            end
        end
        return values
    end

    local function writeLearnedFile(path, bytes)
        if type(writefile) ~= "function" then return false end
        local ok = pcall(writefile, path, bytes)
        if not ok then return false end
        local stored = readLearnedFile(path)
        return GakuranNormalizeBytes(stored) == GakuranNormalizeBytes(bytes)
    end

    local function lastGoodLearnedBackup(path)
        local backup, state = readLearnedFile(path .. ".previous.json")
        if backup and decodeLearnedFile(backup) then return backup, "present" end
        local older, olderState = readLearnedFile(path .. ".safe.json")
        if older and decodeLearnedFile(older) then return older, "present" end
        if state == "missing" and olderState == "missing" then return nil, "missing" end
        return nil, "unavailable"
    end

    local function preserveLearnedBackup(path, current)
        local backup = path .. ".previous.json"
        local raw, status = readLearnedFile(backup)
        if status == "unavailable" then return false end
        if raw == current then return true end
        local lastGood, state = lastGoodLearnedBackup(path)
        if state == "unavailable" then return false end
        local recovery = path .. ".safe.json"
        local saved, recoveryState = readLearnedFile(recovery)
        if recoveryState == "unavailable" then return false end
        local fallback = lastGood or current
        if saved ~= fallback and not writeLearnedFile(recovery, fallback) then return false end
        if writeLearnedFile(backup, current) then return true end
        -- A persistent short write can also affect this repair. The verified
        -- recovery file remains available independently in that case.
        writeLearnedFile(backup, fallback)
        return false
    end

    local function saveLearnedChanges(operation)
        local path = AdaptiveTiming.StorageFile
        local previous, status = readLearnedFile(path)
        if status == "unavailable" then return false end
        local values = {}
        if status == "present" then
            values = decodeLearnedFile(previous)
            if not values then return false end
            if operation == "seed" and next(AdaptiveTiming.PendingLearnedWrites) == nil then return true end
        end

        if status == "missing" then
            local prior, priorState = lastGoodLearnedBackup(path)
            if priorState == "unavailable" then return false end
            if priorState == "present" then
                values = decodeLearnedFile(prior)
                if not values then return false end
            elseif AdaptiveTiming.PendingLearnedSeed then
                for name, moves in pairs(AdaptiveTiming.SeedLearned) do values[name] = table.clone(moves) end
            end
        end
        if AdaptiveTiming.PendingLearnedReset then values = {} end
        for style, moves in pairs(AdaptiveTiming.PendingLearnedWrites) do
            values[style] = values[style] or {}
            for move, value in pairs(moves) do values[style][move] = value end
        end

        local encoded = game:GetService("HttpService"):JSONEncode(values)
        if type(encoded) ~= "string" or not decodeLearnedFile(encoded) then return false end
        if previous == encoded then return true end
        if type(writefile) ~= "function" then return false end

        -- Publish only after the staged bytes and the previous generation read back intact.
        local stage = path .. ".stage.json"
        if not writeLearnedFile(stage, encoded) then return false end
        if previous and not preserveLearnedBackup(path, previous) then return false end
        local current, currentStatus = readLearnedFile(path)
        if currentStatus ~= status or current ~= previous then return false end
        if not writeLearnedFile(path, encoded) then
            -- A failed first write can leave a partial file. Remove only our own
            -- partial bytes when creating a new file, never an unrelated update.
            local partial, partialStatus = readLearnedFile(path)
            local ownPrefix = partialStatus == "present" and string.sub(encoded, 1, #partial) == partial
            if partialStatus == "missing" or ownPrefix or partial == encoded then
                if previous then
                    writeLearnedFile(path, previous)
                elseif ownPrefix then
                    if type(delfile) == "function" then
                        pcall(delfile, path)
                    else
                        return writeLearnedFile(path, encoded)
                    end
                end
            end
            return false
        end
        if type(delfile) == "function" then pcall(delfile, stage) end
        return true
    end

    AdaptiveTiming.PendingLearnedWrites = {}
    AdaptiveTiming.LearnedWriteRevision = 0

    function AdaptiveTiming.SaveLearned(operation, style, move, value)
        if operation == "reset" then
            AdaptiveTiming.PendingLearnedWrites = {}
            AdaptiveTiming.PendingLearnedReset = true
            AdaptiveTiming.PendingLearnedSeed = false
        elseif operation == "set" then
            local pending = AdaptiveTiming.PendingLearnedWrites
            pending[style] = pending[style] or {}
            pending[style][move] = value
        elseif operation == "seed" then
            AdaptiveTiming.PendingLearnedSeed = true
        else
            return false
        end

        AdaptiveTiming.LearnedWriteRevision += 1
        if AdaptiveTiming.LearnedWriteBusy then return false end
        AdaptiveTiming.LearnedWriteBusy = true
        local success
        repeat
            local revision = AdaptiveTiming.LearnedWriteRevision
            local ok, committed = pcall(saveLearnedChanges, operation)
            success = ok and committed == true
            if not success then break end
            if revision == AdaptiveTiming.LearnedWriteRevision then
                table.clear(AdaptiveTiming.PendingLearnedWrites)
                AdaptiveTiming.PendingLearnedReset = false
                AdaptiveTiming.PendingLearnedSeed = false
                break
            end
            operation = "set"
        until false
        AdaptiveTiming.LearnedWriteBusy = false
        if not success then
            warn("[Gakuran settings] Could not verify saved learning. Check the file and the .previous.json backup.")
        end
        return success
    end

    function AdaptiveTiming.LoadLearned()
        local path = AdaptiveTiming.StorageFile
        local bytes, state = readLearnedFile(path)
        if state == "missing" then
            -- If a previous generation exists, a missing primary is not a fresh install.
            local prior, priorState = lastGoodLearnedBackup(path)
            if priorState == "missing" then return false, "missing" end
            bytes, state = prior, priorState
        end
        local values = bytes and decodeLearnedFile(bytes, true)
        if not values then
            local backup = lastGoodLearnedBackup(path)
            values = backup and decodeLearnedFile(backup, true)
            if values then
                warn("[Gakuran settings] Using the last good saved learning. The unreadable primary file was preserved.")
            end
        end
        if not values then
            warn("[Gakuran settings] Could not read saved learning. The existing files have been preserved.")
            return false, "unavailable"
        end
        AdaptiveTiming.Learned = values
        _G.__GakuranLearnedTimingValues = values
        return true, state
    end

    local learnedFileState
    AdaptiveTiming.LoadedFromDisk, learnedFileState = AdaptiveTiming.LoadLearned()

    if rawget(_G, "__GakuranPresetClearsLearned") == true then
        AdaptiveTiming.Learned = {}
        _G.__GakuranLearnedTimingValues = AdaptiveTiming.Learned
        _G.__GakuranPresetClearsLearned = nil
    elseif learnedFileState == "missing" then
        for style, moves in pairs(AdaptiveTiming.SeedLearned) do
            AdaptiveTiming.Learned[style] = table.clone(moves)
        end
        _G.__GakuranLearnedTimingValues = AdaptiveTiming.Learned
        AdaptiveTiming.SaveLearned("seed")
    end
end

function AdaptiveTiming.Fmt(value)
    if value == nil then
        return "-"
    end

    local numberValue = tonumber(value)
    if numberValue then
        return string.format("%.4f", numberValue)
    end

    return tostring(value)
end

-- Use the same conversion for measurements captured and formatted for display.
function AdaptiveTiming.ReportNumber(value)
    local n = tonumber(value)
    if n and n == n and math.abs(n) < math.huge then return n end
    return nil
end

function AdaptiveTiming.Style(attackConfig)
    return tostring(
        attackConfig
        and attackConfig.Style
        or "Unknown"
    )
end

function AdaptiveTiming.Attack(attackConfig, anim)
    return tostring(
        attackConfig
        and (attackConfig.LearningName or attackConfig.DisplayName)
        or anim
        and anim.Name
        or "Unknown"
    )
end

function AdaptiveTiming.Key(attackConfig, anim)
    return AdaptiveTiming.Style(attackConfig)
        .. "|"
        .. AdaptiveTiming.Attack(attackConfig, anim)
end

function AdaptiveTiming.IsWingChunCounter(attackConfig)
    if not attackConfig then
        return false
    end

    local style = AdaptiveTiming.Style(attackConfig)
    local attack = AdaptiveTiming.Attack(attackConfig)

    return (attackConfig.Counter == true or style == "WingChun" or style == "WingChunAnims")
        and attack == "M2"
end

function AdaptiveTiming.DiagnosticsEnabled()
    if not GakuranExtraUI
        or not GakuranExtraUI.DiagToggle
        or not GakuranExtraUI.DiagToggle.Get then
        return true
    end

    return GakuranExtraUI.DiagToggle.Get() == true
end

function AdaptiveTiming.LearningEnabled()
    return GakuranExtraUI
        and GakuranExtraUI.LearningToggle
        and GakuranExtraUI.LearningToggle.Get
        and GakuranExtraUI.LearningToggle.Get() == true
end

function AdaptiveTiming.StyleSelected(attackConfig)
    local filter = GakuranExtraUI
        and GakuranExtraUI.DiagStyleFilter
        or "All Styles"

    if not filter
        or filter == ""
        or filter == "All"
        or filter == "All Styles" then
        return true
    end

    return AdaptiveTiming.Style(attackConfig) == tostring(filter)
end

function AdaptiveTiming.ShouldRecord(attackConfig)
    if not attackConfig then
        return false
    end

    -- Wing Chun M2 is a counter, not a normal parry timing sample.
    if AdaptiveTiming.IsWingChunCounter(attackConfig) then
        return false
    end

    if not AdaptiveTiming.StyleSelected(attackConfig) then
        return false
    end

    return AdaptiveTiming.DiagnosticsEnabled()
        or AdaptiveTiming.LearningEnabled()
end

function AdaptiveTiming.IsLearnable(attackConfig)
    if not attackConfig
        or AdaptiveTiming.IsWingChunCounter(attackConfig)
        or attackConfig.ParryFunction then
        return false
    end

    return true
end

function AdaptiveTiming.BaseReaction(attackConfig)
    local effective = tonumber(
        attackConfig
        and (
            attackConfig.ReactionTime
            or attackConfig.DefaultReactionTime
        )
        or DefaultReactionTime
    ) or DefaultReactionTime

    if AdaptiveTiming.IsLearnable(attackConfig) then
        return effective
            - AdaptiveTiming.StoredAdjustment(attackConfig)
    end

    return effective
end

function AdaptiveTiming.StoredAdjustment(attackConfig, anim)
    local style = AdaptiveTiming.Style(attackConfig)
    local attack = AdaptiveTiming.Attack(attackConfig, anim)
    local styleTable = AdaptiveTiming.Learned[style]

    if not styleTable then
        return 0
    end

    return tonumber(styleTable[attack]) or 0
end

function AdaptiveTiming.GetAdjustment(attackConfig)
    -- Learned offsets are folded into GameConfig and the visible sliders.
    -- CalculateParryTiming must not add the same value a second time.
    return 0
end

function AdaptiveTiming.SyncStyleAttackDelta(style, attack, delta)
    delta = tonumber(delta) or 0
    if math.abs(delta) < 0.0000001 then
        return 0
    end

    local updated = 0
    local seen = {}

    for animationId, info in pairs(GameConfig or {}) do
        if type(info) == "table"
            and not seen[info]
            and tostring(info.Style or "") == tostring(style)
            and AdaptiveTiming.Attack(info) == tostring(attack) then

            seen[info] = true

            local current = tonumber(
                info.ReactionTime
                or info.DefaultReactionTime
                or DefaultReactionTime
            ) or DefaultReactionTime

            local effective = math.clamp(current + delta, 0, 1)

            info.ReactionTime = effective
            info.DefaultReactionTime = nil

            local slider = AnimationIdSliders
                and (
                    AnimationIdSliders[animationId]
                    or AnimationIdSliders[tostring(animationId)]
                )

            if slider and slider.Set then
                pcall(function()
                    slider:Set(effective)
                end)
            end

            updated += 1
        end
    end

    return updated
end

function AdaptiveTiming.SetAdjustment(attackConfig, value)
    local style = AdaptiveTiming.Style(attackConfig)
    local attack = AdaptiveTiming.Attack(attackConfig)

    AdaptiveTiming.Learned[style] =
        AdaptiveTiming.Learned[style] or {}

    local current =
        tonumber(AdaptiveTiming.Learned[style][attack]) or 0

    local newValue = math.clamp(
        tonumber(value) or 0,
        -AdaptiveTiming.Settings.MaxAdjustment,
        AdaptiveTiming.Settings.MaxAdjustment
    )

    AdaptiveTiming.Learned[style][attack] = newValue

    AdaptiveTiming.SyncStyleAttackDelta(
        style,
        attack,
        newValue - current
    )

    _G.__GakuranLearnedTimingValues = AdaptiveTiming.Learned
    AdaptiveTiming.SaveLearned("set", style, attack, newValue)
end

function AdaptiveTiming.ApplyStoredToSliders()
    for style, attacks in pairs(AdaptiveTiming.Learned) do
        if type(attacks) == "table" then
            for attack, value in pairs(attacks) do
                AdaptiveTiming.SyncStyleAttackDelta(
                    style,
                    attack,
                    tonumber(value) or 0
                )
            end
        end
    end
end

function AdaptiveTiming.ResetLearned(preservePersistent)
    for style, attacks in pairs(AdaptiveTiming.Learned) do
        if type(attacks) == "table" then
            for attack, value in pairs(attacks) do
                AdaptiveTiming.SyncStyleAttackDelta(
                    style,
                    attack,
                    -(tonumber(value) or 0)
                )
            end
        end
    end

    table.clear(AdaptiveTiming.Learned)
    table.clear(AdaptiveTiming.History)
    table.clear(AdaptiveTiming.Meta)
    AdaptiveTiming.LastParryClock = 0
    AdaptiveTiming.LastPerfectClock = 0
    _G.__GakuranLearnedTimingValues = AdaptiveTiming.Learned
    if not preservePersistent then AdaptiveTiming.SaveLearned("reset") end
end

-- The style sliders already exist at this insertion point. Reflect persisted
-- offsets immediately so the UI and the value used in combat always agree.
AdaptiveTiming.ApplyStoredToSliders()

-- Keep recent reports and allow older in-flight events to receive their outcome.
function AdaptiveTiming.KeepReport(row)
    if row.ReportSlot then return end
    if not row.Index then
        AdaptiveTiming.ObservedSamples += 1
        row.Index = AdaptiveTiming.ObservedSamples
    end
    local slot = AdaptiveTiming.ReportCursor % AdaptiveTiming.ReportLimit + 1
    AdaptiveTiming.ReportCursor = slot
    local old = AdaptiveTiming.Rows[slot]
    if old then
        -- A weak registry key can expire once the game releases this event.
        old.RegData = nil
        old.ReportSlot = nil
    end
    row.ReportSlot = slot
    AdaptiveTiming.Rows[slot] = row
end

function AdaptiveTiming.ReportRows()
    local rows = table.clone(AdaptiveTiming.Rows)
    if AdaptiveTiming.ObservedSamples > AdaptiveTiming.ReportLimit then
        for _, row in pairs(AdaptiveTiming.ByRegData) do
            if not row.Finalized and not row.ReportSlot then
                table.insert(rows, row)
            end
        end
        table.sort(rows, function(a, b) return a.Index < b.Index end)
    end
    return rows
end

function AdaptiveTiming.RememberSnap(animKey, snap)
    if not AdaptiveTiming.SnapByAnimKey[animKey] then
        local slot = AdaptiveTiming.SnapCursor % AdaptiveTiming.ReportLimit + 1
        local old = AdaptiveTiming.SnapKeys[slot]
        if old then AdaptiveTiming.SnapByAnimKey[old] = nil end
        AdaptiveTiming.SnapKeys[slot] = animKey
        AdaptiveTiming.SnapCursor = slot
    end
    AdaptiveTiming.SnapByAnimKey[animKey] = snap
end

function AdaptiveTiming.OnSnap(animKey, character, deltaYaw, blockStart, blockExpire)
    if not animKey then
        return
    end

    local snap = AdaptiveTiming.SnapByAnimKey[animKey] or {
        Used = true,
        Corrections = 0,
    }

    snap.Used = true
    snap.Target = tostring(character and character.Name or "?")
    snap.YawDegrees = math.deg(tonumber(deltaYaw) or 0)
    snap.BlockStart = blockStart
    snap.BlockExpire = blockExpire

    AdaptiveTiming.RememberSnap(animKey, snap)

    local row = AdaptiveTiming.RowByAnimKey[animKey]
    if row and not row.Finalized then
        row.SnapUsed = true
        row.SnapTarget = snap.Target
        row.SnapYawDegrees = snap.YawDegrees
        row.SnapCorrections = snap.Corrections or 0
    end
end

function AdaptiveTiming.OnSnapCorrection(animKey)
    if not animKey then
        return
    end

    local snap =
        AdaptiveTiming.SnapByAnimKey[animKey]
        or {
            Used = true,
            Corrections = 0,
        }

    snap.Corrections =
        (snap.Corrections or 0) + 1

    AdaptiveTiming.RememberSnap(animKey, snap)

    local row =
        AdaptiveTiming.RowByAnimKey[animKey]

    if row and not row.Finalized then
        row.SnapUsed = true
        row.SnapCorrections = snap.Corrections
    end
end

function AdaptiveTiming.NewRow(regData, attackConfig, anim, character, animKey)
    local learned = AdaptiveTiming.StoredAdjustment(attackConfig, anim)
    local applied = AdaptiveTiming.IsLearnable(attackConfig)
        and learned
        or 0

    local baseReaction = AdaptiveTiming.BaseReaction(attackConfig)
    local snap = animKey and AdaptiveTiming.SnapByAnimKey[animKey] or nil

    local row = {
        RegData = regData,
        AnimKey = animKey,

        Style = AdaptiveTiming.Style(attackConfig),
        Attack = AdaptiveTiming.Attack(attackConfig, anim),
        AnimationId = tostring(anim.AnimationId or "?"),
        Target = tostring(character and character.Name or "?"),

        BaseReaction = baseReaction,
        StoredLearnedAdjustment = learned,
        AppliedLearnedAdjustment = applied,
        EffectiveReaction = baseReaction + applied,
        HeightMultiplier = tonumber(
            attackConfig._GakuranHeightMultiplier
        ) or 1,
        HeightSource = tostring(
            attackConfig._GakuranHeightSource
            or "Disabled"
        ),
        PingCompensation = tonumber(
            attackConfig._GakuranPingCompensation
        ) or 0,
        ParryOffsetApplied = tonumber(
            attackConfig._GakuranParryOffset
        ) or 0,
        TimingPreset = tostring(
            _G.__GakuranSharedConfigManager
            and _G.__GakuranSharedConfigManager.AppliedName
            or "Unknown"
        ),

        FirstSeenClock = os.clock(),
        FirstSeenTrack = AdaptiveTiming.ReportNumber(anim.TimePosition),
        FirstSeenSpeed = AdaptiveTiming.ReportNumber(anim.Speed),
        LastTrack = AdaptiveTiming.ReportNumber(anim.TimePosition),
        LastSpeed = AdaptiveTiming.ReportNumber(anim.Speed),

        AnimationStart = regData and regData.StartTime or nil,
        BlockStart = regData and regData.BlockStart or nil,
        BlockExpire = regData and regData.BlockExpire or nil,

        CustomParryFunction = attackConfig.ParryFunction ~= nil,
        Learnable = AdaptiveTiming.IsLearnable(attackConfig),
        LearningState = "collecting",

        SnapUsed = snap and snap.Used == true or false,
        SnapTarget = snap and snap.Target or "-",
        SnapYawDegrees = snap and snap.YawDegrees or nil,
        SnapCorrections = snap and snap.Corrections or 0,

        Finalized = false,
    }

    -- Snapshot the fields available at first observation. Gameplay code can
    -- reuse attackConfig between events, and the learner maintains working rows.
    row.ReportSettings = {
        HeightMultiplier = tonumber(attackConfig._GakuranHeightMultiplier),
        HeightSource = attackConfig._GakuranHeightSource,
        PingCompensation = tonumber(attackConfig._GakuranPingCompensation),
        ParryOffset = tonumber(attackConfig._GakuranParryOffset),
        HeightModel = GakuranExtraUI and GakuranExtraUI.HeightTimingModel,
        ReferenceMaxHP = GakuranExtraUI and tonumber(GakuranExtraUI.TrelloReferenceHP),
    }
    AdaptiveTiming.KeepReport(row)
    AdaptiveTiming.ByRegData[regData] = row

    if animKey then
        AdaptiveTiming.RowByAnimKey[animKey] = row
    end

    print(string.format(
        "[TIMING-DIAG][SEEN] #%d | %s | %s | Base=%s | Learned=%s | Effective=%s | Track=%s | Speed=%s | Snap=%s",
        row.Index,
        row.Style,
        row.Attack,
        AdaptiveTiming.Fmt(row.BaseReaction),
        AdaptiveTiming.Fmt(row.AppliedLearnedAdjustment),
        AdaptiveTiming.Fmt(row.EffectiveReaction),
        AdaptiveTiming.Fmt(row.FirstSeenTrack),
        AdaptiveTiming.Fmt(row.FirstSeenSpeed),
        tostring(row.SnapUsed)
    ))

    return row
end

function AdaptiveTiming.GetRow(regData, attackConfig, anim, character, animKey)
    if not AdaptiveTiming.ShouldRecord(attackConfig)
        or not regData then
        return nil
    end

    local row = AdaptiveTiming.ByRegData[regData]

    if row and row.Finalized and regData.DidALoop then
        row = nil
        AdaptiveTiming.ByRegData[regData] = nil
    end

    if not row then
        row = AdaptiveTiming.NewRow(
            regData,
            attackConfig,
            anim,
            character,
            animKey
        )
    end

    return row
end

function AdaptiveTiming.Observe(
    regData,
    attackConfig,
    anim,
    character,
    now,
    animKey
)
    local row = AdaptiveTiming.GetRow(
        regData,
        attackConfig,
        anim,
        character,
        animKey
    )

    if not row or row.Finalized then
        return
    end

    row.LastObserveClock = now or os.clock()
    row.LastTrack = AdaptiveTiming.ReportNumber(anim.TimePosition)
    row.LastSpeed = AdaptiveTiming.ReportNumber(anim.Speed)
    row.AnimationStart = regData.StartTime or row.AnimationStart
    row.BlockStart = regData.BlockStart or row.BlockStart
    row.BlockExpire = regData.BlockExpire or row.BlockExpire
    row.HeightMultiplier = tonumber(
        attackConfig._GakuranHeightMultiplier
    ) or row.HeightMultiplier
    row.HeightSource = tostring(
        attackConfig._GakuranHeightSource
        or row.HeightSource
        or "Disabled"
    )
    row.PingCompensation = tonumber(
        attackConfig._GakuranPingCompensation
    ) or row.PingCompensation
    row.ParryOffsetApplied = tonumber(
        attackConfig._GakuranParryOffset
    ) or row.ParryOffsetApplied

    local snap = animKey and AdaptiveTiming.SnapByAnimKey[animKey] or nil
    if snap then
        row.SnapUsed = snap.Used == true
        row.SnapTarget = snap.Target or row.SnapTarget
        row.SnapYawDegrees = snap.YawDegrees or row.SnapYawDegrees
        row.SnapCorrections = snap.Corrections or row.SnapCorrections
    end
end

function AdaptiveTiming.MarkCustom(
    regData,
    attackConfig,
    anim,
    character,
    now,
    animKey
)
    local row = AdaptiveTiming.GetRow(
        regData,
        attackConfig,
        anim,
        character,
        animKey
    )

    if not row or row.Finalized then
        return
    end

    row.CustomInvokedClock = now or os.clock()
    row.CustomInvokedRel = regData.StartTime
        and (row.CustomInvokedClock - regData.StartTime)
        or nil

    AdaptiveTiming.PendingCustomRegData = regData
    AdaptiveTiming.PendingCustomUntil = os.clock() + 1.50
end

function AdaptiveTiming.ResolveBlockRegData()
    if LastPendingRegData then
        local row = AdaptiveTiming.ByRegData[LastPendingRegData]
        if row and not row.Finalized then
            return LastPendingRegData
        end
    end

    if AdaptiveTiming.PendingCustomRegData
        and os.clock() <= AdaptiveTiming.PendingCustomUntil then

        local row =
            AdaptiveTiming.ByRegData[
                AdaptiveTiming.PendingCustomRegData
            ]

        if row and not row.Finalized then
            return AdaptiveTiming.PendingCustomRegData
        end
    end

    return nil
end

function AdaptiveTiming.OnBlockStart(startTime, holdFor)
    if not AdaptiveTiming.DiagnosticsEnabled()
        and not AdaptiveTiming.LearningEnabled() then
        return
    end

    local regData = AdaptiveTiming.ResolveBlockRegData()
    if not regData then
        return
    end

    local row = AdaptiveTiming.ByRegData[regData]
    if not row or row.Finalized then
        return
    end

    local now = os.clock()

    AdaptiveTiming.InputRegData = regData

    -- The registry can rebase StartTime while callbacks are pending.
    -- Keep the clocks used by this attempt together for the report.
    row.ReportAttempt = {
        Origin = regData.StartTime,
        RequestedClock = startTime,
        CallClock = now,
        WindowStart = regData.BlockStart,
        WindowEnd = regData.BlockExpire,
    }

    row.BlockCallClock = now
    row.BlockCallRel = regData.StartTime
        and (now - regData.StartTime)
        or nil

    row.RequestedBlockRel = (
        startTime
        and regData.StartTime
        and (startTime - regData.StartTime)
    ) or nil

    row.HoldFor = holdFor
    row.TrackAtTrigger = row.LastTrack
    row.SpeedAtTrigger = row.LastSpeed
    row.BlockStart = regData.BlockStart or row.BlockStart
    row.BlockExpire = regData.BlockExpire or row.BlockExpire
end

function AdaptiveTiming.OnInputRegistered(inputTime)
    local regData = AdaptiveTiming.InputRegData
    local row = regData and AdaptiveTiming.ByRegData[regData]

    if not row or row.Finalized then
        return
    end

    row.InputClock = inputTime
    row.InputRel = regData.StartTime
        and (inputTime - regData.StartTime)
        or nil

    if AdaptiveTiming.LastParryClock > 0 then
        row.SinceLastParry =
            inputTime - AdaptiveTiming.LastParryClock

        row.CooldownAtInput =
            row.SinceLastParry >= 0
            and row.SinceLastParry
                < AdaptiveTiming.Settings.CooldownIgnoreSeconds
    else
        row.CooldownAtInput = false
    end

    if row.InputRel and row.RequestedBlockRel then
        row.TimingError =
            row.InputRel - row.RequestedBlockRel
    end

    local attempt = row.ReportAttempt
    if attempt and AdaptiveTiming.ReportNumber(inputTime) and inputTime >= attempt.CallClock then
        attempt.CallbackClock = inputTime
        if AdaptiveTiming.LastParryClock > 0 then
            attempt.Cooldown = row.CooldownAtInput
            attempt.SinceLastParry = row.SinceLastParry
        end
    end
end

function AdaptiveTiming.OnParryRegistered(parryTime, inputLatency)
    local regData = AdaptiveTiming.InputRegData
    local row = regData and AdaptiveTiming.ByRegData[regData]

    if not row or row.Finalized then
        return
    end

    row.ParryRegisteredClock = parryTime
    row.ParryRegisteredRel = regData.StartTime
        and (parryTime - regData.StartTime)
        or nil

    row.InputLatency = inputLatency
    local attempt = row.ReportAttempt
    if attempt and attempt.CallbackClock and AdaptiveTiming.ReportNumber(parryTime)
        and parryTime >= attempt.CallbackClock then
        attempt.AnimationObservedClock = parryTime
    end
    AdaptiveTiming.LastParryClock = math.max(
        AdaptiveTiming.LastParryClock or 0,
        parryTime
    )
end

function AdaptiveTiming.EnvironmentForRow(row)
    local holdFor = tonumber(row and row.HoldFor)

    if not holdFor
        and row
        and row.BlockStart
        and row.BlockExpire then

        holdFor = row.BlockExpire - row.BlockStart
    end

    holdFor = math.max(0, holdFor or 0)

    local heightMultiplier =
        tonumber(row and row.HeightMultiplier) or 1
    local pingCompensation =
        tonumber(row and row.PingCompensation) or 0
    local pingBucket = 0

    -- Live ping jitter is irrelevant when ping compensation is disabled. Using
    -- it in the environment key used to split one attack's samples into many
    -- tiny histories, preventing the learner from ever reaching MinSamples.
    if math.abs(pingCompensation) > 0.000001 then
        local ping = tonumber(GetPingValue()) or 0
        pingBucket = math.floor((ping + 5) / 10) * 10
    end

    local heightSource = tostring(
        row and row.HeightSource or "unknown"
    )
    local parryOffset =
        tonumber(row and row.ParryOffsetApplied) or 0
    local preset = tostring(
        row and row.TimingPreset or "unknown"
    )

    return string.format(
        "%.3f|%d|%.3f|%s|%.4f|%.4f|%s",
        holdFor,
        pingBucket,
        heightMultiplier,
        heightSource,
        pingCompensation,
        parryOffset,
        preset
    ), holdFor
end

function AdaptiveTiming.PushHistory(row)
    if not row
        or not row.Learnable
        or not row.InputRel then
        return
    end

    local definitive =
        row.Outcome == "PARRY_SUCCESS"
        or row.Outcome == "BLOCK_ONLY"
        or row.Outcome == "PARRY_ANIM_FAILED"
        or row.Outcome == "WINDOW_EXCEEDED"

    if not definitive then
        row.LearningIgnored = true
        row.LearningState = "incomplete sample ignored"
        return
    end

    if row.CooldownAtInput
        and row.Outcome ~= "PARRY_SUCCESS" then

        row.LearningIgnored = true
        row.LearningState = string.format(
            "cooldown sample ignored (%.3f)",
            tonumber(row.SinceLastParry) or 0
        )
        return
    end

    local key = row.Style .. "|" .. row.Attack
    local environment, holdFor =
        AdaptiveTiming.EnvironmentForRow(row)

    if holdFor + 0.000001
        < AdaptiveTiming.Settings.MinParryWindow then
        row.LearningIgnored = true
        row.LearningState = "parry window too small for learning"
        return
    end

    local adjustment =
        tonumber(row.AppliedLearnedAdjustment) or 0

    local meta = AdaptiveTiming.Meta[key]

    if not meta
        or meta.Environment ~= environment then

        meta = {
            Environment = environment,
            ActiveAdjustment = adjustment,
            ReferenceAdjustment = nil,
            ReferenceScore = nil,
            Direction = adjustment > 0 and -1
                or adjustment < 0 and 1
                or 1,
            OppositeTried = false,
            Stable = false,
        }

        AdaptiveTiming.Meta[key] = meta
        AdaptiveTiming.History[key] = {}
    elseif math.abs(
        adjustment - (tonumber(meta.ActiveAdjustment) or adjustment)
    ) > 0.0001 then
        -- A config/manual change happened outside the learner. Treat the new
        -- visible slider value as a fresh baseline instead of mixing samples.
        meta.ActiveAdjustment = adjustment
        meta.ReferenceAdjustment = nil
        meta.ReferenceScore = nil
        meta.Direction = adjustment > 0 and -1
            or adjustment < 0 and 1
            or 1
        meta.OppositeTried = false
        meta.Stable = false
        AdaptiveTiming.History[key] = {}
    end

    local history = AdaptiveTiming.History[key]

    table.insert(history, {
        Success = row.Outcome == "PARRY_SUCCESS",
        Outcome = row.Outcome,
        Adjustment = adjustment,
        EffectiveReaction = row.EffectiveReaction,
    })

    while #history > 36 do
        table.remove(history, 1)
    end
end

function AdaptiveTiming.BeginCandidate(
    key,
    row,
    meta,
    value,
    reason
)
    local settings = AdaptiveTiming.Settings
    local current =
        tonumber(meta.ActiveAdjustment)
        or tonumber(row.AppliedLearnedAdjustment)
        or 0

    local newValue = math.clamp(
        tonumber(value) or current,
        -settings.MaxAdjustment,
        settings.MaxAdjustment
    )

    if math.abs(newValue - current) < 0.0001 then
        row.LearningState = "adjustment limit reached"
        meta.Stable = true
        return false
    end

    AdaptiveTiming.SetAdjustment({
        Style = row.Style,
        DisplayName = row.Attack,
    }, newValue)

    AdaptiveTiming.History[key] = {}
    meta.ActiveAdjustment = newValue
    row.StoredLearnedAdjustment = newValue
    row.LearningState = string.format(
        "%s | trial %+.3f -> %.3f",
        tostring(reason),
        newValue,
        row.BaseReaction + newValue
    )

    print(string.format(
        "[LEARNING] %s | %s | %s | learned=%+.3f | next=%.3f",
        row.Style,
        row.Attack,
        tostring(reason),
        newValue,
        row.BaseReaction + newValue
    ))

    pcall(function()
        UI_Library:Notify(
            "Timing Learner",
            string.format(
                "%s %s: %s | %.3f",
                row.Style,
                row.Attack,
                tostring(reason),
                row.BaseReaction + newValue
            )
        )
    end)

    return true
end

function AdaptiveTiming.EvaluateLearning(row)
    if not AdaptiveTiming.LearningEnabled()
        or not row
        or not row.Learnable
        or row.LearningIgnored then
        return
    end

    local settings = AdaptiveTiming.Settings
    local key = row.Style .. "|" .. row.Attack
    local history = AdaptiveTiming.History[key]
    local meta = AdaptiveTiming.Meta[key]

    if not history or not meta then
        return
    end

    if #history < settings.MinSamples then
        row.LearningState = string.format(
            "collecting %d/%d at %+.3f",
            #history,
            settings.MinSamples,
            tonumber(meta.ActiveAdjustment) or 0
        )
        return
    end

    local sampleCount =
        math.min(#history, settings.WindowSamples)

    local successCount = 0
    local startIndex = #history - sampleCount + 1

    for i = startIndex, #history do
        if history[i].Success then
            successCount += 1
        end
    end

    local score = successCount / sampleCount
    local current = tonumber(meta.ActiveAdjustment) or 0

    if meta.Stable then
        local recheckAt = settings.StableRecheckSamples
        local degradedBelow =
            settings.StableSuccessRate
            - settings.ImproveThreshold

        if #history < recheckAt or score >= degradedBelow then
            row.LearningState = string.format(
                "stable %.0f%% at %+.3f",
                score * 100,
                current
            )
            return
        end

        meta.Stable = false
        meta.ReferenceAdjustment = nil
        meta.ReferenceScore = nil
        meta.OppositeTried = false
    end

    if meta.ReferenceScore == nil then
        if score >= settings.StableSuccessRate then
            meta.Stable = true
            row.LearningState = string.format(
                "stable %.0f%% at %+.3f",
                score * 100,
                current
            )
            return
        end

        meta.ReferenceAdjustment = current
        meta.ReferenceScore = score
        meta.TrialStep = score < settings.CoarseScoreThreshold
            and settings.CoarseStep
            or score < settings.MediumScoreThreshold
                and settings.MediumStep
                or settings.Step
        meta.Direction = current > 0 and -1
            or current < 0 and 1
            or 1
        meta.OppositeTried = false

        AdaptiveTiming.BeginCandidate(
            key,
            row,
            meta,
            current + meta.Direction * meta.TrialStep,
            string.format("baseline %.0f%%", score * 100)
        )
        return
    end

    local referenceAdjustment =
        tonumber(meta.ReferenceAdjustment) or 0
    local referenceScore =
        tonumber(meta.ReferenceScore) or 0
    local scoreDelta = score - referenceScore
    local closerToZero =
        math.abs(current) < math.abs(referenceAdjustment)

    local requiredImprovement =
        referenceScore < settings.MediumScoreThreshold
        and math.min(settings.ImproveThreshold, 0.03)
        or settings.ImproveThreshold

    local accept =
        scoreDelta >= requiredImprovement
        or (
            closerToZero
            and scoreDelta >= -settings.SimilarTolerance
        )

    if accept then
        meta.ReferenceAdjustment = current
        meta.ReferenceScore = score
        meta.OppositeTried = false
        meta.TrialStep = score < settings.CoarseScoreThreshold
            and settings.CoarseStep
            or score < settings.MediumScoreThreshold
                and settings.MediumStep
                or settings.Step

        if score >= settings.StableSuccessRate then
            meta.Stable = true
            row.LearningState = string.format(
                "accepted/stable %.0f%% at %+.3f",
                score * 100,
                current
            )
            return
        end

        AdaptiveTiming.BeginCandidate(
            key,
            row,
            meta,
            current + meta.Direction * meta.TrialStep,
            string.format(
                "accepted %.0f%% (was %.0f%%)",
                score * 100,
                referenceScore * 100
            )
        )
        return
    end

    if not meta.OppositeTried then
        meta.Direction = -(tonumber(meta.Direction) or 1)
        meta.OppositeTried = true

        AdaptiveTiming.BeginCandidate(
            key,
            row,
            meta,
            referenceAdjustment
                + meta.Direction
                    * (tonumber(meta.TrialStep) or settings.Step),
            string.format(
                "rejected %.0f%% (best %.0f%%); reversing",
                score * 100,
                referenceScore * 100
            )
        )
        return
    end

    local previousStep =
        tonumber(meta.TrialStep) or settings.Step
    local narrowerStep = previousStep > settings.MediumStep
        and settings.MediumStep
        or previousStep > settings.Step
            and settings.Step
            or nil

    if narrowerStep then
        AdaptiveTiming.SetAdjustment({
            Style = row.Style,
            DisplayName = row.Attack,
        }, referenceAdjustment)

        AdaptiveTiming.History[key] = {}
        meta.ActiveAdjustment = referenceAdjustment
        meta.TrialStep = narrowerStep
        meta.Direction = referenceAdjustment > 0 and -1
            or referenceAdjustment < 0 and 1
            or 1
        meta.OppositeTried = false
        row.StoredLearnedAdjustment = referenceAdjustment

        AdaptiveTiming.BeginCandidate(
            key,
            row,
            meta,
            referenceAdjustment
                + meta.Direction * narrowerStep,
            string.format(
                "both %.0fms trials worse; narrowing",
                previousStep * 1000
            )
        )
        return
    end

    AdaptiveTiming.SetAdjustment({
        Style = row.Style,
        DisplayName = row.Attack,
    }, referenceAdjustment)

    AdaptiveTiming.History[key] = {}
    meta.ActiveAdjustment = referenceAdjustment
    meta.Stable = true
    meta.OppositeTried = false
    row.StoredLearnedAdjustment = referenceAdjustment
    row.LearningState = string.format(
        "both 1ms trials worse; reverted %+.3f (%.0f%%)",
        referenceAdjustment,
        referenceScore * 100
    )
end

function AdaptiveTiming.Finish(outcome, preferredRegData)
    local regData =
        preferredRegData or AdaptiveTiming.InputRegData

    local row =
        regData and AdaptiveTiming.ByRegData[regData]

    if not row or row.Finalized then
        return
    end

    row.Finalized = true
    row.Outcome = outcome
    AdaptiveTiming.KeepReport(row)
    row.EndClock = os.clock()

    if regData.StartTime then
        row.EndRel =
            row.EndClock - regData.StartTime
    end

    if row.InputRel and row.RequestedBlockRel then
        row.TimingError =
            row.InputRel - row.RequestedBlockRel
    end

    AdaptiveTiming.PushHistory(row)
    AdaptiveTiming.EvaluateLearning(row)

    if outcome == "PARRY_SUCCESS" then
        AdaptiveTiming.LastPerfectClock = math.max(
            AdaptiveTiming.LastPerfectClock or 0,
            row.ParryRegisteredClock or row.EndClock
        )
    end

    print(string.format(
        "[TIMING-DIAG][RESULT] #%d | %s | %s | Outcome=%s | Base=%s | Learned=%s | Effective=%s | F=%s | Error=%s | Snap=%s | Corrections=%s | Learning=%s",
        row.Index,
        row.Style,
        row.Attack,
        tostring(outcome),
        AdaptiveTiming.Fmt(row.BaseReaction),
        AdaptiveTiming.Fmt(row.AppliedLearnedAdjustment),
        AdaptiveTiming.Fmt(row.EffectiveReaction),
        AdaptiveTiming.Fmt(row.InputRel),
        AdaptiveTiming.Fmt(row.TimingError),
        tostring(row.SnapUsed),
        tostring(row.SnapCorrections or 0),
        tostring(row.LearningState or "-")
    ))

    if AdaptiveTiming.InputRegData == regData then
        AdaptiveTiming.InputRegData = nil
    end

    if AdaptiveTiming.PendingCustomRegData == regData then
        AdaptiveTiming.PendingCustomRegData = nil
        AdaptiveTiming.PendingCustomUntil = 0
    end
end

function AdaptiveTiming.MarkNormalBlock(preferredRegData, animationId)
    local regData =
        preferredRegData or AdaptiveTiming.InputRegData

    local row =
        regData and AdaptiveTiming.ByRegData[regData]

    if not row or row.Finalized then
        return
    end

    -- A BlockHit animation proves that F guarded the attack, but it does not
    -- prove a perfect parry. Keep the row open briefly so a real Parryer
    -- animation can still upgrade the result to PARRY_SUCCESS.
    row.NormalBlockSeen = true
    row.NormalBlockAnimation = tostring(animationId or "")
end

function AdaptiveTiming.WindowOutcome(preferredRegData)
    local regData =
        preferredRegData or AdaptiveTiming.InputRegData

    local row =
        regData and AdaptiveTiming.ByRegData[regData]

    if row and row.NormalBlockSeen then
        return "BLOCK_ONLY"
    end

    return "WINDOW_EXCEEDED"
end

function AdaptiveTiming.BuildClipboard()
    local function textCell(value, fallback)
        local raw = tostring(value or fallback or "-")
        return (string.gsub(raw, "[%z\1-\31\127\\]", function(c)
            if c == "\\" then return "\\\\" end
            return string.format("\\x%02X", string.byte(c))
        end))
    end
    local function measure(value)
        return AdaptiveTiming.Fmt(AdaptiveTiming.ReportNumber(value))
    end
    local function difference(a, b)
        a, b = AdaptiveTiming.ReportNumber(a), AdaptiveTiming.ReportNumber(b)
        if a and b then return a - b end
        return nil
    end

    local activeBuild =
        rawget(_G, "__GakuranCombinedBaseLoaded")

    local snapEnabled =
        GakuranExtraUI
        and GakuranExtraUI.SnapToggle
        and GakuranExtraUI.SnapToggle.Get
        and GakuranExtraUI.SnapToggle.Get()
        or false

    local antiFeintEnabled =
        GakuranExtraUI
        and GakuranExtraUI.AntiFeintToggle
        and GakuranExtraUI.AntiFeintToggle.Get
        and GakuranExtraUI.AntiFeintToggle.Get()
        or false

    local timingLearnerEnabled =
        AdaptiveTiming.LearningEnabled()

    local rows = AdaptiveTiming.ReportRows()
    local ok, ping = pcall(GetPingValue)
    ping = ok and tonumber(ping) or nil
    local pingAtCopy = ping and ping > 0 and ping < math.huge and math.floor(ping + 0.5) or nil
    local lines = {
        "# Gakuran AP Test Log",
        "# FormatVersion\t2",
        "# DiagnosticsRevision\t1",
        "# TextEncoding\tcontrols-escaped-v1",
        "# DataVersion\t" .. textCell(_G.__GakuranSharedConfigManager and _G.__GakuranSharedConfigManager.DataVersion or "Unknown"),
        "# Build\t" .. textCell(
            activeBuild and activeBuild.version or "unknown"
        ),
        "# Samples\t" .. tostring(#rows),
        "# ObservedSamples\t" .. tostring(AdaptiveTiming.ObservedSamples),
        "# ExpiredSamples\t" .. tostring(AdaptiveTiming.ObservedSamples - #rows),
        "# UnmatchedSuccessEvents\t" .. tostring(AdaptiveTiming.UnmatchedSuccessEvents or 0),
        "# RecordingFilterAtCopy\t" .. textCell(
            GakuranExtraUI
                and GakuranExtraUI.DiagStyleFilter
                or "All Styles"
        ),
        "# PingMsAtCopy\t" .. tostring(pingAtCopy or "-"),
        "# SnapLockAtCopy\t" .. tostring(snapEnabled),
        "# AntiFeintAtCopy\t" .. tostring(antiFeintEnabled),
        "# TimingLearnerAtCopy\t" .. tostring(timingLearnerEnabled),
        "# AppliedPresetAtCopy\t" .. textCell(
            _G.__GakuranSharedConfigManager
            and _G.__GakuranSharedConfigManager.AppliedName
            or "Unknown"
        ),
        "# PingCompensationAtCopy\t" .. tostring(
            PingCompensateToggle
            and PingCompensateToggle.Get
            and PingCompensateToggle.Get()
            or false
        ),
        "# PingFactorAtCopy\t" .. AdaptiveTiming.Fmt(
            GakuranExtraUI
            and GakuranExtraUI.PingCompensationFactor
            or 0
        ),
        "# HeightAdjustmentAtCopy\t" .. tostring(
            HeightToggle
            and HeightToggle.Get
            and HeightToggle.Get()
            or false
        ),
        "# HeightInfluenceAtCopy\t" .. AdaptiveTiming.Fmt(
            GakuranExtraUI
            and GakuranExtraUI.HeightInfluence
            or 0
        ),
        "",
        table.concat({
            "Index",
            "Style",
            "Attack",
            "AnimationId",
            "Target",
            "BaseReaction",
            "StoredLearnedAdjustment",
            "AppliedLearnedAdjustment",
            "EffectiveReaction",
            "HeightMultiplier",
            "HeightSource",
            "PingCompensation",
            "ParryOffsetApplied",
            "AppliedPreset",
            "HeightModelAtObservation",
            "ReferenceMaxHPAtObservation",
            "FirstSeenTrack",
            "FirstSeenSpeed",
            "BlockStartRel",
            "BlockExpireRel",
            "TrackAtTrigger",
            "SpeedAtTrigger",
            "RequestedBlockRel",
            "BlockCallRel",
            "CallbackRel",
            "CallbackDelay",
            "ParryRegisteredRel",
            "InputLatency",
            "ScheduledWindow",
            "HoldDuration",
            "SinceLastParry",
            "CooldownAtInput",
            "CustomParryFunction",
            "SnapUsed",
            "SnapTarget",
            "SnapYawDegrees",
            "SnapCorrections",
            "LearningState",
            "Outcome",
            "FirstSeenRel",
            "OutcomeObservedRel",
        }, "	")
    }

    for _, row in ipairs(rows) do
        local settings = row.ReportSettings
        local attempt = row.ReportAttempt
        local origin = row.AnimationStart
        local windowStart, windowEnd = row.BlockStart, row.BlockExpire
        local requested, call, callback = row.RequestedBlockRel, row.BlockCallRel, row.InputRel
        local delay, observed, latency = row.TimingError, row.ParryRegisteredRel, row.InputLatency
        local cooldown, sinceLastParry = row.CooldownAtInput, row.SinceLastParry
        if attempt then
            origin = attempt.Origin
            windowStart, windowEnd = attempt.WindowStart, attempt.WindowEnd
            requested = difference(attempt.RequestedClock, origin)
            call = difference(attempt.CallClock, origin)
            callback = difference(attempt.CallbackClock, origin)
            delay = difference(attempt.CallbackClock, attempt.RequestedClock)
            observed = difference(attempt.AnimationObservedClock, origin)
            latency = difference(attempt.AnimationObservedClock, attempt.CallbackClock)
            cooldown, sinceLastParry = attempt.Cooldown, attempt.SinceLastParry
        end

        table.insert(lines, table.concat({
            tostring(row.Index or ""),
            textCell(row.Style, ""),
            textCell(row.Attack, ""),
            textCell(row.AnimationId, ""),
            textCell(row.Target, ""),
            measure(row.BaseReaction),
            measure(row.StoredLearnedAdjustment),
            measure(row.AppliedLearnedAdjustment),
            measure(row.EffectiveReaction),
            measure(settings.HeightMultiplier),
            textCell(settings.HeightSource, "-"),
            measure(settings.PingCompensation),
            measure(settings.ParryOffset),
            textCell(row.TimingPreset, "Unknown"),
            textCell(settings.HeightModel, "-"),
            measure(settings.ReferenceMaxHP),
            measure(row.FirstSeenTrack),
            measure(row.FirstSeenSpeed),
            measure(difference(windowStart, origin)),
            measure(difference(windowEnd, origin)),
            measure(row.TrackAtTrigger),
            measure(row.SpeedAtTrigger),
            measure(requested),
            measure(call),
            measure(callback),
            measure(delay),
            measure(observed),
            measure(latency),
            measure(difference(windowEnd, windowStart)),
            measure(row.HoldFor),
            measure(sinceLastParry),
            cooldown == nil and "-" or tostring(cooldown),
            tostring(row.CustomParryFunction == true),
            tostring(row.SnapUsed == true),
            textCell(row.SnapTarget, "-"),
            measure(row.SnapYawDegrees),
            tostring(row.SnapCorrections or 0),
            textCell(row.LearningState, "-"),
            textCell(row.Outcome, "INCOMPLETE"),
            measure(difference(row.FirstSeenClock, origin)),
            measure(difference(row.EndClock, origin)),
        }, "	"))
    end

    return table.concat(lines, string.char(10))
end

function AdaptiveTiming.BuildLearnedClipboard()
    local lines = {
        table.concat({
            "Style",
            "Attack",
            "LearnedAdjustment",
        }, "	")
    }

    local styles = {}
    for style in pairs(AdaptiveTiming.Learned) do
        table.insert(styles, style)
    end
    table.sort(styles)

    for _, style in ipairs(styles) do
        local attacks = {}
        for attack in pairs(AdaptiveTiming.Learned[style]) do
            table.insert(attacks, attack)
        end
        table.sort(attacks)

        for _, attack in ipairs(attacks) do
            table.insert(lines, table.concat({
                tostring(style),
                tostring(attack),
                AdaptiveTiming.Fmt(
                    AdaptiveTiming.Learned[style][attack]
                ),
            }, "	"))
        end
    end

    return table.concat(lines, string.char(10))
end

_G.__GakuranTimingDiagnosticsCopy = function()
    local output = AdaptiveTiming.BuildClipboard()

    if setclipboard then
        setclipboard(output)
        print("[TIMING-DIAG] copied retained samples")
    else
        print(output)
    end
end

_G.__GakuranTimingDiagnosticsClear = function()
    table.clear(AdaptiveTiming.Rows)
    table.clear(AdaptiveTiming.ByRegData)
    table.clear(AdaptiveTiming.RowByAnimKey)
    table.clear(AdaptiveTiming.SnapByAnimKey)
    table.clear(AdaptiveTiming.SnapKeys)
    AdaptiveTiming.SnapCursor = 0
    AdaptiveTiming.ReportCursor = 0
    AdaptiveTiming.ObservedSamples = 0
    AdaptiveTiming.UnmatchedSuccessEvents = 0

    AdaptiveTiming.InputRegData = nil
    AdaptiveTiming.PendingCustomRegData = nil
    AdaptiveTiming.PendingCustomUntil = 0

    print("[TIMING-DIAG] cleared samples")
end

_G.__GakuranLearningReset = function(preservePersistent)
    AdaptiveTiming.ResetLearned(preservePersistent == true)
    print(preservePersistent and "[LEARNING] runtime offsets cleared for preset; stored learning preserved"
        or "[LEARNING] reset all learned timing adjustments to 0")
end

_G.__GakuranLearningCapture = function()
    local snapshot = {}
    for style, attacks in pairs(AdaptiveTiming.Learned) do
        if type(attacks) == "table" then
            snapshot[style] = {}
            for attack, value in pairs(attacks) do snapshot[style][attack] = value end
        end
    end
    return snapshot
end

_G.__GakuranLearningRestore = function(snapshot)
    -- Remove the currently applied deltas first, including when a default
    -- preset is unavailable. Reapplying a snapshot must be idempotent.
    AdaptiveTiming.ResetLearned(true)
    for style, attacks in pairs(snapshot or {}) do
        if type(attacks) == "table" then
            AdaptiveTiming.Learned[style] = {}
            for attack, value in pairs(attacks) do
                local n = tonumber(value)
                if n and n == n then
                    AdaptiveTiming.Learned[style][attack] = math.clamp(n, -AdaptiveTiming.Settings.MaxAdjustment, AdaptiveTiming.Settings.MaxAdjustment)
                end
            end
        end
    end
    _G.__GakuranLearnedTimingValues = AdaptiveTiming.Learned
    AdaptiveTiming.ApplyStoredToSliders()
end

_G.__GakuranLearningCopy = function()
    local output = AdaptiveTiming.BuildLearnedClipboard()

    if setclipboard then
        setclipboard(output)
        print("[LEARNING] copied learned timing adjustments")
    else
        print(output)
    end
end

_G.__GakuranTimingDiagnosticsGet = function()
    return AdaptiveTiming.ReportRows()
end

local function ResetParryState()
    KeyHeld = false
    ReleaseDeadline = 0
    TimeBetweenpressingFandParrying = nil
   -- warn("RELEASE")
    BlockEnd()
end

local function TransitionToState(newState)
    print(string.format("[Parry] %s -> %s", CurrentParryState, newState))
    CurrentParryState = newState
end

-- ==========================================
-- Helpers
-- ==========================================

ToggleDamageLogger = function(state)
    if not state then
        if connection then
            connection:Disconnect()
            connection = nil
        end
        lastCharacter = nil
        print("[Logger] Heartbeat damage logger DISABLED.")
        return
    end

    if connection then return end

    local initialCharacter = LocalPlayer.Character
    local initialHumanoid =
        initialCharacter
        and initialCharacter:FindFirstChild("Humanoid")

    lastCharacter = initialCharacter
    previousHealth =
        initialHumanoid
        and initialHumanoid.Health
        or 0

    print("[Logger] Heartbeat damage logger ACTIVE.")

    connection = RunService.Heartbeat:Connect(function()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChild("Humanoid")
        if not char or not hum then return end

        if not lastCharacter
            or tostring(char.Address)
                ~= tostring(lastCharacter.Address) then

            lastCharacter = char
            previousHealth = hum.Health
            return
        end

        local currentHealth = hum.Health
        if currentHealth < previousHealth then
            local damageTaken = previousHealth - currentHealth

            for _, targetCharacter in ipairs(TargetCharacters or {}) do
                local targetHumanoid =
                    targetCharacter
                    and targetCharacter:FindFirstChildWhichIsA("Humanoid")

                if targetHumanoid and targetHumanoid.Health > 0 then
                    local ok, activeAnimations = pcall(function()
                        return AnimationTracker:Update(targetCharacter)
                    end)

                    if not ok or not activeAnimations then
                        activeAnimations = {}
                    end

                    for _, anim in ipairs(activeAnimations) do
                        local trackTime =
                            tonumber(anim.TimePosition)
                            or 0

                        if anim.AnimationId
                            and trackTime >= 0.1
                            and trackTime <= 0.7 then

                            local assetId = tostring(anim.AnimationId)
                            local numericId =
                                string.match(assetId, "%d+")
                            local poolData =
                                GameConfig[assetId]
                                or (
                                    numericId
                                    and (
                                        GameConfig["rbxassetid://" .. numericId]
                                        or GameConfig[numericId]
                                    )
                                )

                            warn(string.format(
                                "[HIT] %.1f DMG | %s | Anim: %s (%s) %s | Frame Time: %.3f",
                                damageTaken,
                                tostring(targetCharacter.Name or "Target"),
                                poolData and poolData.DisplayName
                                    or anim.Name
                                    or "Unknown",
                                assetId,
                                poolData and poolData.Style or "",
                                trackTime
                            ))
                        end
                    end
                end
            end
        end

        previousHealth = currentHealth
    end)
end

if PendingDamageLoggerState ~= nil then
    ToggleDamageLogger(PendingDamageLoggerState)
    PendingDamageLoggerState = nil
end

-- ==========================================
-- Parry Core Logic
-- ==========================================


local function GetHeightMultiplierForCharacter(TargetCharacter)
    local success, value, source = pcall(function()
        local humanoid =
            TargetCharacter
            and TargetCharacter:FindFirstChildWhichIsA("Humanoid")

        local bodyHeightScale =
            humanoid
            and humanoid:FindFirstChild("BodyHeightScale")

        local directScale =
            bodyHeightScale
            and tonumber(bodyHeightScale.Value)
            or nil

        if directScale and directScale > 0 then
            return math.clamp(directScale, 0.80, 1.35),
                "BodyHeightScale"
        end

        local stateFolder =
            TargetCharacter
            and TargetCharacter:FindFirstChild("PlayerData")

        local legacyHeight =
            stateFolder
            and stateFolder:GetAttribute("CurrentHeight")

        if type(legacyHeight) == "number"
            and legacyHeight > 0 then
            return math.clamp(legacyHeight, 0.80, 1.35),
                "CurrentHeight"
        end

        local maxHealth =
            humanoid
            and tonumber(humanoid.MaxHealth)
            or nil

        -- Ignore admin/test health and unrelated NPC health systems. The
        -- observed Gakuran body formula lives safely inside this range.
        if maxHealth
            and maxHealth >= 70
            and maxHealth <= 130 then

            local inferredHeight =
                -0.3401636716295019
                + (0.015566634765807016 * maxHealth)

            return math.clamp(inferredHeight, 0.80, 1.35),
                "MaxHealth"
        end

        return 1, "Fallback"
    end)

    if success and type(value) == "number" then
        return value, source
    end

    return 1, "Fallback"
end


function Dodge()
    if not AutoDodgeToggle
        or not AutoDodgeToggle.Get
        or not AutoDodgeToggle.Get() then
        return false
    end

    if GakuranExtraUI
        and GakuranExtraUI.CombatAssist
        and GakuranExtraUI.CombatAssist.MarkDodge then
        GakuranExtraUI.CombatAssist.MarkDodge("AutoDodge")
    end
    --keyrelease(DodgeKey)
    BlockEnd()

    for i = 1, 12, 1 do  
        keypress(DodgeKey)
        keyrelease(DodgeKey) 
    end
    --  mouse2click()    
end

function BlockStart(StartTime, HoldFor)
    if not StartTime then  
        warn("Lacking a start time")
        return
    end

    if ParryRegisteredTime then  
       local TimeBetweenLastParry = os.clock() - ParryRegisteredTime
         if TimeBetweenLastParry < 0.8 then  
             print("parry is gonna be on cooldown")
         --    return
         end 
    end

    if CurrentParryState ~= ParryState.IDLE then  
        warn("tried to press in a non idle state bypass")
        TransitionToState(ParryState.IDLE)
    --    return
    end


    local HoldFor = HoldFor
        or math.clamp(ParryWindow, 0.12, BlockHoldTime)
    AdaptiveTiming.OnBlockStart(StartTime, HoldFor)

    local antiFeintState =
        GakuranExtraUI
        and GakuranExtraUI.AntiFeintState

    if antiFeintState
        and GakuranExtraUI.AntiFeintToggle
        and GakuranExtraUI.AntiFeintToggle.Get
        and GakuranExtraUI.AntiFeintToggle.Get()
        and LastPendingRegData then

        antiFeintState.ActiveRegData = LastPendingRegData
        antiFeintState.PressedAt = os.clock()
        antiFeintState.CancelledAnimKey = nil
        antiFeintState.CancelledAt = 0
    end
    ReleaseDeadline = math.max(StartTime, os.clock()) + HoldFor   

    --print(now, duration, "attempted block", holdTime and holdTime - now)

    KeyHeld = true
  --  keyrelease(ParryKey) 
    
    if AutoParryToggle.Get() == true then
        keypress(ParryKey)    
    end
end

function BlockEnd()
    KeyHeld = false

    if GakuranExtraUI
        and GakuranExtraUI.AntiFeintState then
        GakuranExtraUI.AntiFeintState.ActiveRegData = nil
        GakuranExtraUI.AntiFeintState.PressedAt = 0
    end
--    ResetParryState()
    
    if AutoParryToggle.Get() == true then 
        keyrelease(ParryKey) 
    end 
end


-- ==========================================
-- STATE MACHINE
-- ==========================================


--                  ==[Input State]==
-- Local F keypress
local function OnInputF()

    if CurrentParryState == ParryState.IDLE then
        InputRegisteredTime = os.clock()
        AdaptiveTiming.OnInputRegistered(InputRegisteredTime)
        TransitionToState(ParryState.INPUT_PENDING)
    else
    --    print("F was pressed while machine wasnt idle")
    end
end


local function DebugParry()
    local start = AdaptiveTiming.ReportNumber(InputRegisteredTime)
    local observed = AdaptiveTiming.ReportNumber(ParryRegisteredTime)
    local delay = start and observed and observed >= start and observed - start or nil
    local window = "unavailable"
    local windowLabel = "current local window"
    local regData = LastPendingRegData
    if start and regData then
        local row = AdaptiveTiming.ByRegData[regData]
        local attempt = row and row.ReportAttempt
        local first, last
        if attempt and attempt.CallbackClock == start then
            windowLabel = "recorded request window"
            first = AdaptiveTiming.ReportNumber(attempt.WindowStart)
            last = AdaptiveTiming.ReportNumber(attempt.WindowEnd)
        else
            first = AdaptiveTiming.ReportNumber(regData.BlockStart)
            last = AdaptiveTiming.ReportNumber(regData.BlockExpire)
        end
        if first and last and first <= last then
            window = start >= first and start <= last and "inside" or "outside"
        end
    end
    print(string.format(
        "[PARRY DIAGNOSTICS] Local input callback to animation observation: %s | Callback position in %s: %s",
        delay and string.format("%.3f s", delay) or "unavailable",
        windowLabel,
        window
    ))
end

-- Parrying animation detected
local function OnParryingAnimationSuccess()
    if CurrentParryState == ParryState.INPUT_PENDING then
        ParryRegisteredTime = os.clock()
        InputLatency = os.clock() - InputRegisteredTime
        AdaptiveTiming.OnParryRegistered(ParryRegisteredTime, InputLatency)

        if GakuranExtraUI
            and GakuranExtraUI.AntiFeintState then
            GakuranExtraUI.AntiFeintState.ActiveRegData = nil
            GakuranExtraUI.AntiFeintState.PressedAt = 0
            GakuranExtraUI.AntiFeintState.CancelledAnimKey = nil
            GakuranExtraUI.AntiFeintState.CancelledAt = 0
        end

        if ParryDebugToggle:Get() then  
            DebugParry()
        end
        
        TransitionToState(ParryState.PARRYING)
    end
end

-- Parrying window passed without parrying
local function OnParryingAnimationFailed()
    if CurrentParryState == ParryState.INPUT_PENDING then
        AdaptiveTiming.Finish("PARRY_ANIM_FAILED", AdaptiveTiming.InputRegData)
        TransitionToState(ParryState.PARRYINGFAILED)
        TransitionToState(ParryState.IDLE)
    end
end




local function OnSuccessfulParry()
    if CurrentParryState == ParryState.PARRYING then  

        if not LastPendingRegData or type(LastPendingRegData.StartTime) ~= "number"
            or type(InputRegisteredTime) ~= "number" or not GameConfig[LastPendingRegData.AnimationId] then
            AdaptiveTiming.UnmatchedSuccessEvents = (AdaptiveTiming.UnmatchedSuccessEvents or 0) + 1
            return
        end
        local AnimId = LastPendingRegData.AnimationId
        local AttackConfig = GameConfig[AnimId]
        local ParryPressTime = tonumber(InputRegisteredTime - LastPendingRegData.StartTime)
        local EstimatedParryWindow = os.clock() - LastPendingRegData.StartTime
        
        -- SANITY CHECK happens when we evaludte outside of parrying
        if ParryPressTime > 1 or ParryPressTime < 0 then
        --    print("HERE", ParryPressTime, os.clock() - InputRegisteredTime, os.clock() - LastPendingRegData.StartTime)
        --    warn("AAAAAAA")
            return
        end
        
        -- Notify only while Record Test Logs is enabled.
        local timingLogsEnabled = false
        pcall(function()
            timingLogsEnabled = GakuranExtraUI
                and GakuranExtraUI.DiagToggle
                and GakuranExtraUI.DiagToggle.Get
                and GakuranExtraUI.DiagToggle:Get() == true
                or false
        end)

        if timingLogsEnabled then
            UI_Library:Notify(
                "Parry Success",
                string.format("%.3fs PT: %.3fs - %s %s",
                    ParryPressTime,
                    EstimatedParryWindow,
                    AttackConfig.Style,
                    AttackConfig.DisplayName
                )
            )
        end
        
        LastPendingRegData.LearnedParryTime = ParryPressTime
        LastPendingRegData.Success = true
        AdaptiveTiming.Finish("PARRY_SUCCESS", LastPendingRegData)
        --LastPendingRegData.Processed = true

        -- CLEANUP
        --InputRegisteredTime = nil
        
        ResetParryState()
        TransitionToState(ParryState.SUCCESS)
        TransitionToState(ParryState.IDLE)
    else
        warn("Tried to evaluate outside of parrying")
        print(CurrentParryState)
    end
end

local function OnWindowExceeded()
    if CurrentParryState == ParryState.PARRYING then
        AdaptiveTiming.Finish(
            AdaptiveTiming.WindowOutcome(LastPendingRegData),
            LastPendingRegData
        ) 
        TransitionToState(ParryState.WINDOW_EXCEEDED)
        TransitionToState(ParryState.IDLE)
    end
end

local function ParryTask()
    local now = os.clock()

    if KeyHeld and os.clock() > ReleaseDeadline then
        BlockEnd()
    end

    if CurrentParryState == ParryState.INPUT_PENDING then
        local MaxLatency = 0.5 -- This is the maximum time we wait for the parrying animation to appear, if it doesn't appear it means parry cooldown
        local TimePassedSinceFWasPressed = now - InputRegisteredTime

        local ActiveAnims = GetActiveAnimationsForCharacterAsDictionary(LocalPlayer.Character)
       -- print(ActiveAnims)
      
        for i, v in ActiveAnims do
            if table.find(ParryingAnimation, v.AnimationId) then
                OnParryingAnimationSuccess()
                break
            end
        end

        --[[ if table.find(ParriedAnimation, animId) then  
            OnSuccessfulParry()
        end]]

        if not KeyHeld
            and not iskeypressed(ParryKey)
            and AutoParryToggle.Get() == false then  
            warn("F key was released before parrying animation appeared")
            ResetParryState()
            TransitionToState(ParryState.IDLE)
        end

        if TimePassedSinceFWasPressed > MaxLatency then
            warn(string.format("Parrying animation didn't appear, probably on CD MAX: %.2f | TIME: %.2f", MaxLatency, TimePassedSinceFWasPressed))
            OnParryingAnimationFailed()
            TransitionToState(ParryState.IDLE)
        end
    
    
    elseif CurrentParryState == ParryState.PARRYING then

        if not LastPendingRegData then 
        --    TransitionToState(ParryState.IDLE) 
        --    return 
        end

        local ParryWindowStart = ParryRegisteredTime
        local ParryWindowEnd = ParryRegisteredTime + ParryWindow + 0.3

        --local AnimationStartTime = LastPendingRegData.StartTime -- Absolute timestamp (os.clock)
        --local BlockStart = LastPendingRegData.BlockStart       -- Absolute timestamp (os.clock)
        --local BlockExpire = LastPendingRegData.BlockExpire     -- Absolute timestamp (os.clock)

        -- Relative Offsets (How far into the animation the window is)
        --local RelativeBlockStart = BlockStart - AnimationStartTime   -- e.g., 0.300s
        --local RelativeBlockExpire = BlockExpire - AnimationStartTime -- e.g., 0.650s

        
        
        if now > ParryWindowEnd then
            OnWindowExceeded()
        end
    --    TransitionToState(ParryState.IDLE)
    end
end

-- ==========================================



local function onLocalAnimationAdded(anim)
    local animId = anim.AnimationId

    if animId == "rbxassetid://78068731294526" then
        AdaptiveTiming.MarkNormalBlock(LastPendingRegData, animId)
    end

    if table.find(ParriedAnimation, animId) then
        OnSuccessfulParry()
    end

    if table.find(ParryingAnimation, animId) then
        if not InputRegisteredTime then return end
        OnParryingAnimationSuccess()
    end
end

LocalTracker.AnimationAdded:Connect(onLocalAnimationAdded)

local function LogAnimation(assetId, trackInfo)
    if not AnimationsLoggedCache[assetId] then
        AnimationsLoggedCache[assetId] = { Name = trackInfo.Name }
        table.insert(AnimationsLoggedOrder, assetId)
        UpdateClipboardSection()
    end
end

function GetActiveAnimationsForCharacterAsDictionary(character)
    local ReturnTable = {}
    local activeAnimations = AnimationTracker:Update(character)
    if not activeAnimations or #activeAnimations == 0 then return {} end
    for Index, Anim in activeAnimations do  
        if Anim.AnimationId then  
            ReturnTable[Anim.AnimationId] = Anim
        end
    end

    return ReturnTable
end

-- ==========================================
-- Parry Evaluation
-- ==========================================

local DodgeLockoutEnd = 0

local function ValidateLocalCharacter()
    local localCharacter = LocalPlayer and LocalPlayer.Character
    local localRoot = localCharacter and localCharacter:FindFirstChild("HumanoidRootPart")
    if not localRoot or Stunned then return nil end
    return localCharacter, localRoot
end

local function ValidateTargetCharacter(character)
    local targetRoot = character:FindFirstChild("HumanoidRootPart")
    if not targetRoot then return nil end
    return targetRoot
end

local function CheckCharacterDistance(localRoot, targetRoot)
    return (targetRoot.Position - localRoot.Position).Magnitude
end

local function UpdateCharacterESP(character, Distance)
    if not AutoParryToggle.Get() then 
        if EspTrackers[character] and EspTrackers[character].ChangeText then  
            EspTrackers[character]:ChangeText("Name", "AUTO PARRY IS DISARMED", COLOR_RED)  
        end
        return true
    elseif Distance > AutoParryRange then
        if EspTrackers[character] and EspTrackers[character].ChangeText then  
            EspTrackers[character]:ChangeText("Name", character.Name.. " | OUT OF RANGE", COLOR_RED)  
        end
        return false
    else
        if EspTrackers[character] and EspTrackers[character].ChangeText then  
            EspTrackers[character]:ChangeText("Name", character.Name.. " IN RANGE", COLOR_GREEN)  
        end
        return true
    end
end

-- The board gives endpoints, not interpolation or a scale-to-centimetres
-- formula. This optional model explicitly estimates linearly from MaxHealth.
-- It does not extrapolate NPC/buffed HP or replace the original default.
function GakuranExtraUI.GetTrelloBodyModel(character)
    local hum = character and character:FindFirstChild("Humanoid")
    local hp = hum and tonumber(hum.MaxHealth)
    if not hp or hp ~= hp or hp < 85 or hp > 115 then return nil end
    local fraction = (hp - 85) / 30
    return 1.15 - 0.20 * fraction, 5.10 + 1.80 * fraction,
        4.25 + 1.50 * fraction, 3.40 + 1.20 * fraction, hp
end

function GakuranExtraUI.WithinTrelloReach(distance, character, config)
    if not GakuranExtraUI.TrelloReachToggle or not GakuranExtraUI.TrelloReachToggle:Get() then return true end
    local name = tostring(config and config.DisplayName or "")
    if not string.match(name, "^%dstM1$") and not string.match(name, "^%dndM1$")
        and not string.match(name, "^%drdM1$") and not string.match(name, "^%dthM1$") then return true end
    if config.ParryFunction or config.Counter or config.Awakened then return true end
    local speed, reach = GakuranExtraUI.GetTrelloBodyModel(character)
    if not speed then return true end
    return distance <= reach + (tonumber(GakuranExtraUI.TrelloReachMargin) or 2)
end

local function CalculateParryTiming(attackConfig, StartTime, Target, PlaybackSpeed)
    local speedScale = 1 / math.max(tonumber(PlaybackSpeed) or 1, 0.05)

    local optimalReactionTime = (
        attackConfig.ReactionTime
        or attackConfig.DefaultReactionTime
        or DefaultReactionTime
    )

    -- The Timing Learner updates attackConfig.ReactionTime directly so the
    -- slider, config and combat scheduler all use the same effective value.
    local HeightMultiplier = 1
    local HeightSource = "Disabled"
    if HeightToggle.Get() then  
       local rawHeightMultiplier
        if GakuranExtraUI.HeightTimingModel == "Trello estimate" then
            local speed = GakuranExtraUI.GetTrelloBodyModel(Target)
            if speed then
                local referenceHP = math.clamp(tonumber(GakuranExtraUI.TrelloReferenceHP) or 100, 85, 115)
                local referenceSpeed = 1.15 - 0.20 * ((referenceHP - 85) / 30)
                rawHeightMultiplier, HeightSource = referenceSpeed / speed, "Trello HP estimate"
            else
                rawHeightMultiplier, HeightSource = 1, "Trello estimate unavailable"
            end
        else
            rawHeightMultiplier, HeightSource = GetHeightMultiplierForCharacter(Target)
        end
        local heightInfluence =
            GakuranExtraUI
            and tonumber(GakuranExtraUI.HeightInfluence)
            or 1.00

        HeightMultiplier = 1
            + ((rawHeightMultiplier - 1) * heightInfluence)
    end

    local CompValue = (GetPingValue()/1000) * 0.5

    local AppliedPingCompensation = 0
    if PingCompensateToggle.Get() then
        AppliedPingCompensation = CompValue
    end

    -- Restore v7.10.19 arithmetic by default. The optional estimated model
    -- scales attack duration while leaving network delay independent of height.
    local pingFactor = GakuranExtraUI.HeightTimingModel == "Trello estimate" and 1 or HeightMultiplier
    local effectivePingCompensation = AppliedPingCompensation * pingFactor
    -- Reaction times are calibrated at 1x playback. Height changes how long the
    -- animation takes and so does playback speed, so both scale the stored
    -- value. Ping and the user offset are real-time and never scale.
    local adjustedReactionTime
    if GakuranExtraUI.HeightTimingModel == "Trello estimate" then
        adjustedReactionTime = (optimalReactionTime * HeightMultiplier * speedScale) - AppliedPingCompensation + ParryOffset
    else
        adjustedReactionTime = ((optimalReactionTime * speedScale) - AppliedPingCompensation) * HeightMultiplier + ParryOffset
    end

    attackConfig._GakuranHeightMultiplier = HeightMultiplier
    attackConfig._GakuranHeightSource = HeightSource
    attackConfig._GakuranPingCompensation = effectivePingCompensation
    attackConfig._GakuranParryOffset = ParryOffset
    attackConfig._GakuranSpeedScale = speedScale


    local parryWindowStart = adjustedReactionTime
    local parryWindowEnd = adjustedReactionTime + ParryWindow

    local ClockStart = StartTime + parryWindowStart
    local ClockEnd = StartTime + parryWindowEnd
    
    return ClockStart, ClockEnd
end

local ConstLatency = 0.018
local EXECUTE_DEBOUNCE = 0.5

local function UpdateAnimationRegistry(animKey, anim, now, currentTrackTime, attackConfig, TargetCharacter)

    if not AnimationRegistry[animKey] then
        local playbackSpeed = math.abs(tonumber(anim.Speed) or 1)
        if playbackSpeed < 0.05 then playbackSpeed = 1 end
        local elapsedReal = math.max(tonumber(currentTrackTime) or 0, 0) / playbackSpeed
        local adjustedNow = now - elapsedReal - ConstLatency
        local BlockStart, BlockExpire = CalculateParryTiming(attackConfig, adjustedNow, TargetCharacter, playbackSpeed)

        AnimationRegistry[animKey] = {
            StartTime = adjustedNow,
            Processed = false,
            CurrentClockTime = os.clock(),
            CurrentTrackTime = currentTrackTime,
            ReactionTime = attackConfig,
            Ignore = false,
            AnimationId = anim.AnimationId,
            DidALoop = false,
            BlockStart = BlockStart,
            BlockExpire = BlockExpire,
            RandomNum = math.random(1, 100),
            LastExecuteTime = 0, -- debounce timestamp
        }
    end
    
    local regData = AnimationRegistry[animKey]
    
    if regData.CurrentTrackTime and (currentTrackTime < regData.CurrentTrackTime) then
        local playbackSpeed = math.abs(tonumber(anim.Speed) or 1)
        if playbackSpeed < 0.05 then playbackSpeed = 1 end
        local elapsedReal = math.max(tonumber(currentTrackTime) or 0, 0) / playbackSpeed
        local adjustedNow = now - elapsedReal - ConstLatency
        local BlockStart, BlockExpire = CalculateParryTiming(attackConfig, adjustedNow, TargetCharacter, playbackSpeed)
        
        regData.Processed = false
        regData.DidALoop = true
        warn("Loop detected")
        regData.BlockStart = BlockStart
        regData.BlockExpire = BlockExpire
        regData.StartTime = adjustedNow
    end
    
    regData.CurrentClockTime = os.clock()
    regData.CurrentTrackTime = currentTrackTime

    return regData
end

local function CheckAnimationDirection(character, localCharacter, localRoot, targetRoot, attackConfig)
    if character.Address == localCharacter.Address then return true end
    
    local direction = (targetRoot.Position - localRoot.Position).Unit
    local distance = (targetRoot.Position - localRoot.Position).Magnitude
    local isHeavy = GakuranExtraUI
        and GakuranExtraUI.CombatAssist
        and GakuranExtraUI.CombatAssist.IsHeavy
        and GakuranExtraUI.CombatAssist.IsHeavy(attackConfig)
        or false
  --  print(distance)
    
    if not isHeavy then -- and distance > 4 then  
        if TargetFacingYou.Get() and targetRoot.CFrame.LookVector:Dot(-direction) < 0.1 then return false end
        if YouFacingTarget.Get() and localRoot.CFrame.LookVector:Dot(direction) < 0.1 then return false end
    end
    
    return true
end

local function ExecuteParry(regData, attackConfig)
    local now = os.clock()
    if (now - regData.LastExecuteTime) < EXECUTE_DEBOUNCE then
        return
    end
    regData.LastExecuteTime = now

    local isHeavy = GakuranExtraUI
        and GakuranExtraUI.CombatAssist
        and GakuranExtraUI.CombatAssist.IsHeavy
        and GakuranExtraUI.CombatAssist.IsHeavy(attackConfig)
        or false

    if isHeavy
        and GakuranExtraUI
        and GakuranExtraUI.CombatAssist
        and GakuranExtraUI.CombatAssist.HandleHeavy
        and GakuranExtraUI.CombatAssist.HandleHeavy(
            regData,
            attackConfig
        ) then
        -- handled by optional Critical Defense mode
    elseif attackConfig.Jump then 
        task.spawn(function()
            keypress(32)
            task.wait(.06)
            keyrelease(32)                      
        end)
        DodgeLockoutEnd = os.clock() + 0.2
    elseif isHeavy and AutoDodgeToggle.Get() then
        Dodge()
    --    DodgeLockoutEnd = os.clock() + 0.2
    else 
        if LastPendingRegData ~= regData then
            LastPendingRegData = regData
            BlockStart(LastPendingRegData.BlockStart)
            print(string.format("Block triggered by [%s | %s] " , 
                attackConfig.Style, 
                attackConfig.DisplayName
                ))
        elseif LastPendingRegData == regData then
            if regData.DidALoop then  
                print(string.format("Block retriggered for [%s | %s] because its the same key but it looped", 
                attackConfig.Style, 
                attackConfig.DisplayName))
                regData.DidALoop = false
                BlockStart(regData.BlockStart)
            else
            --    print(string.format("Block retriggered for  [%s | %s] since we're still in window", attackConfig.Style, attackConfig.DisplayName))
            end

           -- BlockStart(regData.StartTime)
        end
    end
end

local function EvaluateAnimation(anim, character, localCharacter, localRoot, targetRoot, currentActiveIds)
    -- ANIMATION VALIDATION
    if not anim.AnimationId then return end
    local animationId = tostring(anim.AnimationId)
    local numericAnimationId = string.match(animationId, "%d+")
    local attackConfig =
        GameConfig[animationId]
        or (
            numericAnimationId
            and (
                GameConfig["rbxassetid://" .. numericAnimationId]
                or GameConfig[numericAnimationId]
            )
        )
    if not attackConfig then return end
    
    local animKey = anim.Address or anim
    currentActiveIds[animKey] = true
    
    -- ANIMATION REGISTRY & STATE
    local now = os.clock()
    local regData = UpdateAnimationRegistry(animKey, anim, now, anim.TimePosition or 0, attackConfig, character)
    AdaptiveTiming.Observe(regData, attackConfig, anim, character, now, animKey)

    if GakuranExtraUI
        and GakuranExtraUI.CombatAssist
        and GakuranExtraUI.CombatAssist.IsWingChunCounter
        and GakuranExtraUI.CombatAssist.IsWingChunCounter(
            attackConfig
        ) then

        if GakuranExtraUI.CombatAssist.HandleWingChunCounter then
            GakuranExtraUI.CombatAssist.HandleWingChunCounter(
                character,
                localCharacter,
                localRoot,
                attackConfig,
                anim
            )
        end

        return
    end

    if regData.Processed then return end

    local attackDistance = CheckCharacterDistance(localRoot, targetRoot)
    if attackDistance > AutoParryRange then return end
    if not GakuranExtraUI.WithinTrelloReach(attackDistance, character, attackConfig) then return end
    
    -- PARRY FUNCTION OVERRIDE
    if attackConfig.ParryFunction and (now - regData.StartTime) <= (attackConfig.ReactionTime or DefaultReactionTime) + ParryWindow/2 then
        if AutoParryToggle.Get() then  
           AdaptiveTiming.MarkCustom(regData, attackConfig, anim, character, now, animKey)
           attackConfig.ParryFunction({
               RegistryData = regData,
               Mob = character,
               AnimationData = anim,
               AnimationTracker = AnimationTracker,
           }) 
        end
        return
    end
    
    -- DIRECTION CHECKS
    if not CheckAnimationDirection(character, localCharacter, localRoot, targetRoot, attackConfig) then return end
    local antiFeintState =
        GakuranExtraUI
        and GakuranExtraUI.AntiFeintState

    local antiFeintEnabled =
        antiFeintState
        and GakuranExtraUI.AntiFeintToggle
        and GakuranExtraUI.AntiFeintToggle.Get
        and GakuranExtraUI.AntiFeintToggle.Get()

    if antiFeintEnabled then
        local antiFeintHeavy =
            attackConfig.DisplayName == "M2"
            or attackConfig.DisplayName == "Heavy"
            or attackConfig.Heavy

        if not antiFeintHeavy then
            local towardLocal =
                localRoot.Position - targetRoot.Position

            if towardLocal.Magnitude > 0.001
                and targetRoot.CFrame.LookVector:Dot(
                    towardLocal.Unit
                ) < (antiFeintState.FacingDot or -0.25) then
                return
            end
        end
    end
    
    if regData.RandomNum > ProbabilityToParry then
        regData.Processed = true
--        print("Skip b/c PTP", RandomNum, ProbabilityToParry)
        return
    end
    
    -- PARRY EXECUTION
    local BlockExpireTimer = regData.BlockExpire - now
    
    if now >= regData.BlockStart and BlockExpireTimer >= 0 then
    --    if not LastPendingRegData or LastPendingRegData.Proc then
            ExecuteParry(regData, attackConfig)
    --    end
    end
end

local FrameAnimationCache = {}
GakuranExtraUI.FrameAnimationCacheTimes = {}

local function GetFrameAnimations(character)
    local cacheKey = tostring(
        character and character.Address or character
    )

    local cacheTime = GakuranExtraUI.FrameAnimationCacheTimes[cacheKey] or -math.huge
    if FrameAnimationCache[cacheKey] ~= nil and os.clock() - cacheTime <= 0.025 then
        return FrameAnimationCache[cacheKey]
    end

    local ok, activeAnimations = pcall(function()
        return AnimationTracker:Update(character)
    end)

    if not ok or not activeAnimations then
        activeAnimations = {}
    end

    GakuranExtraUI.FrameAnimationCacheTimes[cacheKey] = os.clock()
    FrameAnimationCache[cacheKey] = activeAnimations
    return activeAnimations
end

local function EvaluateCharacter(character, localCharacter, localRoot, currentActiveIds)
    -- CHARACTER VALIDATION
    local targetHumanoid =
        character
        and character:FindFirstChildWhichIsA("Humanoid")

    if not targetHumanoid
        or targetHumanoid.Health <= 0 then
        return
    end
    local targetRoot = ValidateTargetCharacter(character)
    if not targetRoot then return end
    
    -- CHARACTER DISTANCE & ESP
    local Distance = CheckCharacterDistance(localRoot, targetRoot)
    UpdateCharacterESP(character, Distance)    
    -- ANIMATION LOOP
    local activeAnimations = GetFrameAnimations(character)
    if not activeAnimations or #activeAnimations == 0 then return end
    
    for _, anim in ipairs(activeAnimations) do
        EvaluateAnimation(anim, character, localCharacter, localRoot, targetRoot, currentActiveIds)
    end
end

local BlatantFaceThreatCharacter = nil
local function EvaluateParryTriggers()
    -- SETUP & VALIDATION
    local localCharacter, localRoot = ValidateLocalCharacter()
    if not localCharacter or not localRoot then return end
    
    local currentActiveIds = {}

    -- CHARACTER ITERATION
    if BlatantFaceThreatCharacter
        and BlatantFaceThreatCharacter ~= localCharacter
        and BlatantFaceThreatCharacter.ClassName == "Model" then
        EvaluateCharacter(
            BlatantFaceThreatCharacter,
            localCharacter,
            localRoot,
            currentActiveIds
        )
    else
        for _, character in ipairs(TargetCharacters) do
            EvaluateCharacter(character, localCharacter, localRoot, currentActiveIds)
        end
    end

    -- CLEANUP
    for key, val in pairs(AnimationRegistry) do
        if not currentActiveIds[key] then
            local antiFeintState =
                GakuranExtraUI
                and GakuranExtraUI.AntiFeintState

            local shouldCancelFeint =
                antiFeintState
                and GakuranExtraUI.AntiFeintToggle
                and GakuranExtraUI.AntiFeintToggle.Get
                and GakuranExtraUI.AntiFeintToggle.Get()
                and antiFeintState.ActiveRegData == val
                and KeyHeld
                and CurrentParryState ~= ParryState.PARRYING

            if shouldCancelFeint then
                antiFeintState.CancelledAnimKey = key
                antiFeintState.CancelledAt = os.clock()
                antiFeintState.CancelCount =
                    (antiFeintState.CancelCount or 0) + 1

                if AdaptiveTiming and AdaptiveTiming.Finish then
                    AdaptiveTiming.Finish("FEINT_CANCELLED", val)
                end

                BlockEnd()

                if CurrentParryState == ParryState.INPUT_PENDING then
                    TransitionToState(ParryState.IDLE)
                end
            end

            AnimationRegistry[key] = nil
            if LastPendingRegData == val then
                --print("Removed last pending reg data because the animation isnt playing")
                LastPendingRegData = nil
            end
        end
    end
end

-- ==========================================
-- ==========================================

function GakuranExtraUI.ProcessAnimationLogging()
    for _, character in ipairs(TargetCharacters or {}) do
        local humanoid =
            character
            and character:FindFirstChildWhichIsA("Humanoid")

        if humanoid and humanoid.Health > 0 then
            local activeAnimations =
                GetFrameAnimations(character)
                or {}

            for _, anim in ipairs(activeAnimations) do
                if anim.AnimationId then
                    local assetId = tostring(anim.AnimationId)
                    local numericId =
                        tonumber(string.match(assetId, "%d+"))

                    if not (
                        numericId
                        and table.find(IgnoreIds, numericId)
                    ) then
                        local numericKey =
                            numericId
                            and tostring(numericId)
                            or nil
                        local poolData =
                            GameConfig[assetId]
                            or (
                                numericKey
                                and (
                                    GameConfig["rbxassetid://" .. numericKey]
                                    or GameConfig[numericKey]
                                )
                            )

                        if not poolData then
                            LogAnimation(assetId, {
                                Name = anim.Name,
                                AnimationId = assetId,
                            })
                        end
                    end
                end
            end
        end
    end
end

local function ProcessEspAndLogging()
    for i = #TargetCharacters, 1, -1 do
        local character = TargetCharacters[i]
        local tracker = EspTrackers[character]
        
        if tracker and not tracker.ChangeText then 
            EspTrackers[character] = nil 
            table.remove(TargetCharacters, i) -- Safely removes and shifts elements
            continue
        end

        -- Reuse this frame's target animation snapshot when available.
        local activeAnimations = GetFrameAnimations(character) or {}
        local lines = {}

        if #activeAnimations == 0 then
            if tracker and tracker.ChangeText then
                tracker:ChangeText("CurrentlyPlaying", "None", COLOR_WHITE)
            end
            continue
        end 

        for i = 1, #activeAnimations do
            local anim = activeAnimations[i]
            if not anim.AnimationId then continue end        
            
            local assetId = anim.AnimationId
            local numericId = tonumber(string.match(tostring(assetId), "%d+"))
            
            if numericId and table.find(IgnoreIds, numericId) then continue end 
            
            local poolData = GameConfig[tostring(assetId)]
            local resolvedName = poolData and poolData.DisplayName or anim.Name
            
            if not poolData then  
                LogAnimation(assetId, { Name = resolvedName, AnimationId = assetId })
            end

            table.insert(lines, string.format(
                "%s (%s) | ID: %s | Time: %.2f | Timing: %.2f %s | Speed: %.2f",
                tostring(resolvedName),
                poolData and poolData.Style or "???",
                tostring(assetId),
                anim.TimePosition or 0.00,
                poolData and poolData.ReactionTime or DefaultReactionTime,
                poolData and "[Logged]" or "[Unknown]",
                anim.Speed
            ))
        end

        if tracker and tracker.Name then  
            tracker:ChangeText("CurrentlyPlaying", table.concat(lines, "\n"), COLOR_WHITE) 
        end    
    end
end

local function ClearAllEspTrackers()
    for char, tracker in pairs(EspTrackers) do
        if tracker and tracker.Destroy then            
            if ESP_Utility.TrackersToUpdate[tracker] then
                ESP_Utility.TrackersToUpdate[tracker] = nil
            end

            -- 2. Destroy the tracker object
            tracker:Destroy()
        end
    end
    table.clear(EspTrackers) -- Safer than re-assigning {} to preserve table memory references
end

UpdateTargetCharacters = function(charactersList)
    -- Clean up old trackers and clear previous target list
    ClearAllEspTrackers()
    table.clear(TargetCharacters)

    -- Populate new targets
    for _, character in charactersList do
        table.insert(TargetCharacters, character)
        
        -- v7.10 uses one compact pooled Drawing for the explicit X
        -- target. Do not allocate full-body ESP trackers for the AP target pool.
    end
end

function CycleEvent(fromUserInput)
    local allCharacters = GetAllCharactersInFolder()
    if not SelectedFolder or not allCharacters then 
        if #TargetCharacters > 0 then
            UpdateTargetCharacters({})
        end
        if fromUserInput and GakuranExtraUI then
            GakuranExtraUI.SetXTarget(nil)
        end
        return 
    end

    local localPlayer = game.Players.LocalPlayer
    local localCharacter = localPlayer.Character
    local localRoot = localCharacter and localCharacter:FindFirstChild("HumanoidRootPart")
    if not localRoot then return end

    local validCharacters = {}

    for _, char in ipairs(allCharacters) do
        -- Prevent the script from targeting yourself
      --  if char == localCharacter then continue end 

        local targetRoot = char:FindFirstChild("HumanoidRootPart")
        if targetRoot then
            local distance = (localRoot.Position - targetRoot.Position).Magnitude
            if distance <= MaxCycleRange then
                table.insert(validCharacters, { Character = char, Distance = distance })
            end
        end
    end
    
    if #validCharacters == 0 then
        CurrentIndex = 1
        if #TargetCharacters > 0 then
            UpdateTargetCharacters({})
        end
        if fromUserInput and GakuranExtraUI then
            GakuranExtraUI.SetXTarget(nil)
        end
        if not AutoTargetNearest.Get() then  
            UI_Library:Notify("Cycle", "No targets found in range [".. MaxCycleRange.." studs]")            
        end
        return
    end

    table.sort(validCharacters, function(a, b)
        return a.Distance < b.Distance
    end)

    if MultiTarget.Get() then
        local Max = 3
        local finalTargets = {}
        
        for i = 1, math.min(Max, #validCharacters) do
            table.insert(finalTargets, validCharacters[i].Character)
        end
        
        if not GakuranExtraUI
            or not GakuranExtraUI.AreTargetListsSame(TargetCharacters, finalTargets) then
            UpdateTargetCharacters(finalTargets)
        end
        if fromUserInput and GakuranExtraUI then
            GakuranExtraUI.SetXTargets(finalTargets)
        end
    else
        CurrentIndex = (CurrentIndex % #validCharacters) + 1
        
        local targetIndex = AutoTargetNearest.Get() and 1 or CurrentIndex
        local selectedCharacter = validCharacters[targetIndex].Character
        
        if not GakuranExtraUI
            or not GakuranExtraUI.AreTargetListsSame(TargetCharacters, {selectedCharacter}) then
            UpdateTargetCharacters({selectedCharacter})
        end
        if fromUserInput and GakuranExtraUI then
            GakuranExtraUI.SetXTarget(selectedCharacter)
        end
    end
end

-- ==========================================
-- Input & Loop
-- ==========================================
UIS.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    if input.KeyCode == string.byte("q")
        and GakuranExtraUI
        and GakuranExtraUI.CombatAssist
        and GakuranExtraUI.CombatAssist.MarkDodge then

        GakuranExtraUI.CombatAssist.MarkDodge("ManualQ")
    end  
    
    local RhythmServiceUI = game.Players.LocalPlayer.PlayerGui:FindFirstChild("RhythmServiceUI")
    if RhythmServiceUI then return end

    if input.KeyCode == string.byte("x") then
        CycleEvent(true)
    elseif input.KeyCode == string.byte("f") then 
        local localChar = LocalPlayer.Character
        LocalTracker:Update(localChar) 
        OnInputF()
        --[[if AutoParryToggle.Get() == false and LastPendingRegData then  
            InputRegisteredTime = os.clock()
            
            if (InputRegisteredTime - LastReactionTime) < 1 then  
                 print("probably on cooldown")
            end
            if not LastPendingRegData then return end 
            local Difference = os.clock() - LastPendingRegData.StartTime
            local string = string.format("DETECT: You pressed F at %.2f", os.clock() - LastPendingRegData.StartTime)
--            print(string)
        --end]]
    end
end)



local UTILITY_TICK = 0.5 -- Run 2 times per second
local LastCycleCheck = 0 

-- ==========================================================
-- v7.2.4 merge: shared living-target guard
-- ==========================================================
local function GakuranIsLivingTarget(character)
    if not character
        or not character.Parent
        or character.ClassName ~= "Model" then

        return false
    end

    local humanoid =
        character:FindFirstChildWhichIsA("Humanoid")

    local root =
        character:FindFirstChild("HumanoidRootPart")

    return humanoid ~= nil
        and humanoid.Health > 0
        and root ~= nil
        and root.Parent ~= nil
end

local function GakuranPruneDeadTargets()
    if type(TargetCharacters) ~= "table" then
        return
    end

    for index = #TargetCharacters, 1, -1 do
        local character = TargetCharacters[index]

        if not GakuranIsLivingTarget(character) then
            local tracker =
                EspTrackers
                and EspTrackers[character]

            if tracker and tracker.Destroy then
                pcall(function()
                    tracker:Destroy()
                end)
            end

            if EspTrackers then
                EspTrackers[character] = nil
            end

            table.remove(TargetCharacters, index)
        end
    end

    if BlatantFaceThreatCharacter
        and not GakuranIsLivingTarget(
            BlatantFaceThreatCharacter
        ) then

        BlatantFaceThreatCharacter = nil
    end

    -- Preserve the rest of a multi-target X selection when one player dies.
    -- Dead entries are removed; no random replacement is selected.
    if GakuranExtraUI
        and type(GakuranExtraUI.XTargetCharacters) == "table" then

        local livingTargets = {}
        local selectionChanged = false

        for _, character in ipairs(GakuranExtraUI.XTargetCharacters) do
            if GakuranIsLivingTarget(character) then
                livingTargets[#livingTargets + 1] = character
            else
                selectionChanged = true
            end
        end

        if selectionChanged then
            GakuranExtraUI.SetXTargets(livingTargets)
        end
    end
end
local ShadowStepTech = {
    BusyUntil = 0,
    CriticalKey = string.byte("R"),
}

function ShadowStepTech.GetNumber(name, fallback)
    local value = GakuranExtraUI and GakuranExtraUI[name]
    value = tonumber(value)
    if value == nil then return fallback end
    return math.max(0, value)
end

function ShadowStepTech.Trigger(withCritical)
    local now = os.clock()
    if now < ShadowStepTech.BusyUntil then return end

    local fDelay = ShadowStepTech.GetNumber("ShadowStepFDelay", 0.000)
    local chordHold = ShadowStepTech.GetNumber("ShadowStepHold", 0.035)
    local criticalDelay = ShadowStepTech.GetNumber("ShadowCriticalDelay", 0.255)
    local criticalHold = ShadowStepTech.GetNumber("ShadowCriticalHold", 0.080)

    local duration = fDelay + chordHold
        + (withCritical and (criticalDelay + criticalHold) or 0)

    ShadowStepTech.BusyUntil = now + math.max(0.10, duration + 0.035)

    task.spawn(function()
        if GakuranExtraUI
            and GakuranExtraUI.CombatAssist
            and GakuranExtraUI.CombatAssist.MarkDodge then
            GakuranExtraUI.CombatAssist.MarkDodge("ShadowStep")
        end

        keypress(DodgeKey)

        if fDelay > 0 then
            task.wait(fDelay)
        end

        keypress(ParryKey)

        if chordHold > 0 then
            task.wait(chordHold)
        end

        keyrelease(ParryKey)
        keyrelease(DodgeKey)

        if withCritical then
            if criticalDelay > 0 then
                task.wait(criticalDelay)
            end

            keypress(ShadowStepTech.CriticalKey)

            if criticalHold > 0 then
                task.wait(criticalHold)
            end

            keyrelease(ShadowStepTech.CriticalKey)
        end
    end)
end

_G.__GakuranShadowStep = function()
    ShadowStepTech.Trigger(false)
end

_G.__GakuranShadowStepCritical = function()
    ShadowStepTech.Trigger(true)
end

-- ==========================================================
-- v7.1.6 Snap Lock - Shift-Lock Sticky Parry Fix
-- ==========================================================
-- Regression fix:
-- v7.0+ changed Snap Lock to ONE CFrame write and then only relied on
-- Humanoid.AutoRotate=false. In Shift Lock, Roblox can still reclaim the body
-- facing, which makes the character briefly face the attacker and then snap
-- back before Auto Parry actually fires.
--
-- This restores the last known-good sticky-face behavior:
--   * select ONE attacker for the attack;
--   * never rotate the camera;
--   * never switch targets while that attack lock is active;
--   * keep AutoRotate disabled through the complete parry window;
--   * reassert BODY yaw only if Shift Lock actually drifts it away;
--   * reassert against the SAME target only, so there is no multi-target spin;
--   * Auto Parry still runs immediately after Snap Lock in the same frame;
--   * Snap Lock never changes BlockStart / BlockExpire / reaction timings.

local BLATANT_FACE_LEAD_TIME = 0.10
local BLATANT_FACE_SEEN_TTL = 0.90

-- Hold long enough for the actual F/parry window to finish before Shift Lock
-- regains control. This is intentionally longer than the broken single-write
-- version's effective facing duration.
local BLATANT_FACE_MIN_HOLD = 0.22
local BLATANT_FACE_AFTER_WINDOW = 0.12
local BLATANT_FACE_MAX_HOLD = 0.80

-- Reapply only after meaningful drift. This keeps the lock sticky without
-- hammering CFrame every render frame or causing visible jitter.
local BLATANT_FACE_REAPPLY_ANGLE = math.rad(1.25)

local BlatantFaceSeen = {}
local BlatantFaceThreat = {
    character = nil,
    animKey = nil,
    expireAt = 0,
}

local BlatantFaceLock = {
    animKey = nil,
    character = nil,
    targetRoot = nil,
    humanoid = nil,
    savedAutoRotate = nil,
    releaseAt = 0,
    turnStartedAt = 0,
    turnUntil = 0,
    blockStart = 0,
    blockExpire = 0,
}

local function ClearBlatantFaceThreat()
    BlatantFaceThreat.character = nil
    BlatantFaceThreat.animKey = nil
    BlatantFaceThreat.expireAt = 0
    BlatantFaceThreatCharacter = nil
end

local function ReleaseBlatantFaceLock()
    local humanoid = BlatantFaceLock.humanoid
    local savedAutoRotate = BlatantFaceLock.savedAutoRotate

    if humanoid and humanoid.Parent and savedAutoRotate ~= nil then
        pcall(function()
            humanoid.AutoRotate = savedAutoRotate
        end)
    end

    BlatantFaceLock.animKey = nil
    BlatantFaceLock.character = nil
    BlatantFaceLock.targetRoot = nil
    BlatantFaceLock.humanoid = nil
    BlatantFaceLock.savedAutoRotate = nil
    BlatantFaceLock.releaseAt = 0
    BlatantFaceLock.turnStartedAt = 0
    BlatantFaceLock.turnUntil = 0
    BlatantFaceLock.blockStart = 0
    BlatantFaceLock.blockExpire = 0
end

local function GetShortestYaw(localRoot, targetRoot)
    local offset = targetRoot.Position - localRoot.Position
    local flatOffset = Vector3.new(offset.X, 0, offset.Z)

    if flatOffset.Magnitude <= 0.001 then
        return nil, nil
    end

    local targetDirection = flatOffset.Unit
    local currentLook = localRoot.CFrame.LookVector

    local currentYaw = math.atan2(
        -currentLook.X,
        -currentLook.Z
    )

    local desiredYaw = math.atan2(
        -targetDirection.X,
        -targetDirection.Z
    )

    -- atan2(sin, cos) normalizes to [-pi, pi], so every correction uses the
    -- shortest possible rotational direction.
    local deltaYaw = math.atan2(
        math.sin(desiredYaw - currentYaw),
        math.cos(desiredYaw - currentYaw)
    )

    return currentYaw + deltaYaw, deltaYaw
end

local function ApplyTargetYaw(localRoot, targetRoot, forceWrite, blendAlpha)
    local finalYaw, deltaYaw =
        GetShortestYaw(localRoot, targetRoot)

    if not finalYaw or not deltaYaw then
        return false, nil
    end

    if not forceWrite
        and math.abs(deltaYaw) < BLATANT_FACE_REAPPLY_ANGLE then
        return true, deltaYaw
    end

    local position = localRoot.Position

    local targetCFrame =
        CFrame.new(position.X, position.Y, position.Z)
        * CFrame.Angles(0, finalYaw, 0)

    local alpha = math.clamp(
        tonumber(blendAlpha) or 1,
        0.05,
        1
    )

    localRoot.CFrame = alpha >= 0.999
        and targetCFrame
        or localRoot.CFrame:Lerp(targetCFrame, alpha)

    return true, deltaYaw
end

local function BlatantFaceTask()
    -- EvaluateParryTriggers reads this later in the SAME RenderStepped frame.
    BlatantFaceThreatCharacter = nil

    local enabled =
        GakuranExtraUI
        and GakuranExtraUI.SnapToggle
        and GakuranExtraUI.SnapToggle.Get
        and GakuranExtraUI.SnapToggle.Get()

    local now = os.clock()

    if not enabled then
        ReleaseBlatantFaceLock()
        ClearBlatantFaceThreat()
        table.clear(BlatantFaceSeen)
        return
    end

    local localCharacter =
        LocalPlayer and LocalPlayer.Character

    local localRoot =
        localCharacter
        and localCharacter:FindFirstChild("HumanoidRootPart")

    local localHumanoid =
        localCharacter
        and localCharacter:FindFirstChildWhichIsA("Humanoid")

    if not localCharacter
        or not localRoot
        or not localHumanoid
        or localHumanoid.Health <= 0 then
        ReleaseBlatantFaceLock()
        ClearBlatantFaceThreat()
        return
    end

    local xTargets =
        GakuranExtraUI
        and GakuranExtraUI.XTargetCharacters

    -- X selection owns Snap independently from Auto Target Nearest. With
    -- Multiple Targets enabled, Snap evaluates the explicit selected set and
    -- faces whichever selected player owns the earliest live attack.
    if type(xTargets) ~= "table"
        or #xTargets == 0 then

        ReleaseBlatantFaceLock()
        ClearBlatantFaceThreat()
        return
    end

    -- Keep AP bridged only while the exact attacker is still alive.
    if BlatantFaceThreat.character
        and GakuranIsLivingTarget(BlatantFaceThreat.character)
        and now <= BlatantFaceThreat.expireAt then

        BlatantFaceThreatCharacter =
            BlatantFaceThreat.character
    else
        ClearBlatantFaceThreat()
    end

    -- SHIFT-LOCK RESISTANT STICKY HOLD.
    -- Once an attack owns the lock, we do not search for another target until
    -- this lock finishes. We only correct yaw if Shift Lock actually pulls the
    -- body away from the SAME attacker.
    if BlatantFaceLock.humanoid then
        local lockStillValid =
            BlatantFaceLock.humanoid == localHumanoid
            and BlatantFaceLock.character
            and GakuranIsLivingTarget(BlatantFaceLock.character)
            and GakuranExtraUI.IsXTarget(BlatantFaceLock.character)
            and BlatantFaceLock.targetRoot
            and BlatantFaceLock.targetRoot.Parent
            and now < BlatantFaceLock.releaseAt

        if lockStillValid then
            local antiFeintState =
                GakuranExtraUI
                and GakuranExtraUI.AntiFeintState

            local antiFeintEnabled =
                GakuranExtraUI
                and GakuranExtraUI.AntiFeintToggle
                and GakuranExtraUI.AntiFeintToggle.Get
                and GakuranExtraUI.AntiFeintToggle.Get()

            if antiFeintEnabled then
                local cancelledByRegistry =
                    antiFeintState
                    and antiFeintState.CancelledAnimKey
                        == BlatantFaceLock.animKey
                    and now - (antiFeintState.CancelledAt or 0)
                        <= 0.30

                local attackStillActive = false
                local lockedAnimations =
                    GetFrameAnimations(BlatantFaceLock.character)

                for _, lockedAnim in ipairs(lockedAnimations) do
                    if (lockedAnim.Address or lockedAnim)
                        == BlatantFaceLock.animKey then
                        attackStillActive = true
                        break
                    end
                end

                if cancelledByRegistry
                    or (
                        not attackStillActive
                        and now < (BlatantFaceLock.blockStart or 0)
                    ) then

                    ReleaseBlatantFaceLock()
                    ClearBlatantFaceThreat()
                    return
                end
            end

            if BlatantFaceThreat.character
                == BlatantFaceLock.character
                and now <= BlatantFaceThreat.expireAt then

                BlatantFaceThreatCharacter =
                    BlatantFaceLock.character
            end

            local blendAlpha = 0.45

            if now < (BlatantFaceLock.turnUntil or 0) then
                local duration = math.max(
                    (BlatantFaceLock.turnUntil or 0)
                        - (BlatantFaceLock.turnStartedAt or 0),
                    0.001
                )

                local progress = math.clamp(
                    (now - (BlatantFaceLock.turnStartedAt or now))
                        / duration,
                    0,
                    1
                )

                blendAlpha = math.max(
                    0.20,
                    1 - ((1 - progress) ^ 3)
                )
            end

            local _, correctionDelta =
                ApplyTargetYaw(
                    localRoot,
                    BlatantFaceLock.targetRoot,
                    false,
                    blendAlpha
                )

            if correctionDelta
                and math.abs(correctionDelta)
                    >= BLATANT_FACE_REAPPLY_ANGLE
                and AdaptiveTiming
                and AdaptiveTiming.OnSnapCorrection then

                AdaptiveTiming.OnSnapCorrection(
                    BlatantFaceLock.animKey
                )
            end

            return
        end

        ReleaseBlatantFaceLock()
    end

    -- Do not acquire a second target while the AP threat bridge from the
    -- previous attack is still alive for a few milliseconds.
    if BlatantFaceThreatCharacter then
        return
    end

    for animKey, expireAt in pairs(BlatantFaceSeen) do
        if expireAt <= now then
            BlatantFaceSeen[animKey] = nil
        end
    end

    local bestCharacter = nil
    local bestTargetRoot = nil
    local bestAnimKey = nil
    local bestBlockStart = nil
    local bestBlockExpire = math.huge
    local bestDistance = math.huge

    -- Inspect only the explicit X-selected set. This restores the upstream
    -- Multiple Targets behavior without falling back to random nearby players.
    for _, character in ipairs(xTargets) do
        if character
            and character ~= localCharacter
            and GakuranExtraUI.IsXTarget(character)
            and character.ClassName == "Model" then

            local targetRoot =
                character:FindFirstChild("HumanoidRootPart")

            local targetHumanoid =
                character:FindFirstChildWhichIsA("Humanoid")

            if targetRoot
                and targetHumanoid
                and targetHumanoid.Health > 0 then

                local distance =
                    (targetRoot.Position - localRoot.Position).Magnitude

                if distance <= AutoParryRange
                    and distance > 0.001 then

                    local activeAnimations =
                        GetFrameAnimations(character)

                    for _, anim in ipairs(activeAnimations) do
                        if not anim.AnimationId then
                            continue
                        end

                        local animationId =
                            tostring(anim.AnimationId)

                        local numericAnimationId =
                            string.match(animationId, "%d+")

                        local attackConfig =
                            GameConfig[animationId]
                            or (
                                numericAnimationId
                                and (
                                    GameConfig[
                                        "rbxassetid://"
                                            .. numericAnimationId
                                    ]
                                    or GameConfig[numericAnimationId]
                                )
                            )

                        if not attackConfig then
                            continue
                        end

                        local isHeavy =
                            attackConfig.DisplayName == "M2"
                            or attackConfig.DisplayName == "Heavy"
                            or attackConfig.Heavy

                        local animKey =
                            anim.Address or anim

                        if BlatantFaceSeen[animKey] then
                            continue
                        end

                        local regData =
                            AnimationRegistry[animKey]

                        if regData
                            and regData.Processed then
                            continue
                        end

                        -- Snap every style's attack when AP will actually own
                        -- the defense. Do not rotate into jumps, custom counter
                        -- handlers, Wing Chun's R counter, or an M2 that the
                        -- selected Critical Defense mode will dodge with Q.
                        local combatAssist =
                            GakuranExtraUI
                            and GakuranExtraUI.CombatAssist

                        if attackConfig.Jump
                            or attackConfig.ParryFunction
                            or (
                                combatAssist
                                and combatAssist.IsWingChunCounter
                                and combatAssist.IsWingChunCounter(
                                    attackConfig
                                )
                            ) then
                            continue
                        end

                        local dodgeOwnsHeavy = false

                        if isHeavy
                            and AutoDodgeToggle
                            and AutoDodgeToggle.Get
                            and AutoDodgeToggle.Get() then

                            local defenseMode =
                                GakuranExtraUI.CriticalDefenseMode
                                or "Default"

                            if defenseMode == "50/50 Parry/Dodge" then
                                -- Wait one frame for AP to create the stable
                                -- per-animation roll, then mirror its decision.
                                dodgeOwnsHeavy = not regData
                                    or (tonumber(regData.RandomNum) or 100) <= 50
                            elseif defenseMode == "Dash CD -> Parry" then
                                dodgeOwnsHeavy = combatAssist
                                    and combatAssist.DashReady
                                    and combatAssist.DashReady()
                                    or false
                            else
                                dodgeOwnsHeavy = true
                            end
                        end

                        if dodgeOwnsHeavy then
                            continue
                        end

                        local blockStart =
                            regData and regData.BlockStart

                        local blockExpire =
                            regData and regData.BlockExpire

                        -- On the very first detected frame AP may not have a
                        -- registry entry yet. Estimate using AP's exact timing
                        -- helper, then AP will create/use its normal registry
                        -- data immediately after this task in the same frame.
                        if not blockStart
                            or not blockExpire then

                            local playbackSpeed =
                                math.abs(
                                    tonumber(anim.Speed) or 1
                                )

                            if playbackSpeed < 0.05 then
                                playbackSpeed = 1
                            end

                            local elapsedReal =
                                math.max(
                                    tonumber(anim.TimePosition) or 0,
                                    0
                                ) / playbackSpeed

                            local estimatedStart =
                                now
                                - elapsedReal
                                - ConstLatency

                            blockStart, blockExpire =
                                CalculateParryTiming(
                                    attackConfig,
                                    estimatedStart,
                                    character,
                                    playbackSpeed
                                )
                        end

                        if blockStart and blockExpire then
                            local timeUntilInput =
                                blockStart - now

                            local stillParryable =
                                now <= blockExpire

                            if stillParryable
                                and timeUntilInput
                                    <= BLATANT_FACE_LEAD_TIME then

                                -- One sticky threat only. Earliest expiring
                                -- parry window wins; distance is the tie-breaker.
                                if blockExpire < bestBlockExpire
                                    or (
                                        math.abs(
                                            blockExpire
                                            - bestBlockExpire
                                        ) <= 0.001
                                        and distance < bestDistance
                                    ) then

                                    bestBlockExpire = blockExpire
                                    bestBlockStart = blockStart
                                    bestDistance = distance
                                    bestCharacter = character
                                    bestTargetRoot = targetRoot
                                    bestAnimKey = animKey
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    if not bestTargetRoot
        or not bestAnimKey
        or not bestBlockStart
        or bestBlockExpire == math.huge then
        return
    end

    -- Bridge the exact faced attacker into AP through the complete parry
    -- window. This prevents "face them, then AP checks somebody else".
    BlatantFaceThreat.character = bestCharacter
    BlatantFaceThreat.animKey = bestAnimKey
    BlatantFaceThreat.expireAt =
        math.min(
            now + 0.65,
            bestBlockExpire + 0.08
        )

    BlatantFaceThreatCharacter = bestCharacter

    BlatantFaceSeen[bestAnimKey] =
        now + BLATANT_FACE_SEEN_TTL

    local _, deltaYaw =
        GetShortestYaw(localRoot, bestTargetRoot)

    if not deltaYaw then
        return
    end

    local savedAutoRotate = nil

    local gotAutoRotate, autoRotateValue =
        pcall(function()
            return localHumanoid.AutoRotate
        end)

    if gotAutoRotate then
        savedAutoRotate = autoRotateValue

        pcall(function()
            localHumanoid.AutoRotate = false
        end)
    end

    BlatantFaceLock.turnStartedAt = now
    BlatantFaceLock.turnUntil = now + 0.055
    BlatantFaceLock.blockStart = bestBlockStart
    BlatantFaceLock.blockExpire = bestBlockExpire

    -- Start a short ease-out turn. The next few existing render-loop passes
    -- finish it, then only meaningful Shift-Lock drift is corrected.
    ApplyTargetYaw(
        localRoot,
        bestTargetRoot,
        math.abs(deltaYaw) > math.rad(1.0),
        0.28
    )

    BlatantFaceLock.animKey = bestAnimKey
    BlatantFaceLock.character = bestCharacter
    BlatantFaceLock.targetRoot = bestTargetRoot
    BlatantFaceLock.humanoid = localHumanoid
    BlatantFaceLock.savedAutoRotate = savedAutoRotate

    -- Do not give Shift Lock the body back until after the complete parry
    -- window. This is the core fix for snapping back before F actually fires.
    BlatantFaceLock.releaseAt =
        math.min(
            now + BLATANT_FACE_MAX_HOLD,
            math.max(
                now + BLATANT_FACE_MIN_HOLD,
                bestBlockExpire
                    + BLATANT_FACE_AFTER_WINDOW
            )
        )

    if AdaptiveTiming
        and AdaptiveTiming.OnSnap then

        AdaptiveTiming.OnSnap(
            bestAnimKey,
            bestCharacter,
            deltaYaw,
            bestBlockStart,
            bestBlockExpire
        )
    end
end

-- ==========================================================
-- v7.2 Combat Assist
-- ==========================================================
-- Optional features:
--   * Critical Defense: Default / 50-50 / Dash-CD fallback-to-parry
--   * Wing Chun Counter Escape (experimental)
--   * Critical Aim Lock for the LOCAL player's R/M2
--
-- All are OFF/default-neutral at startup. Defensive Auto Parry remains the
-- highest-priority facing/input path.

GakuranExtraUI.CombatAssist = GakuranExtraUI.CombatAssist or {
    DashReadyAt = 0,
    CounterEscapeUntil = 0,
    CounterEscapeTarget = nil,
    CounterEscapeAnimKey = nil,
    CounterEscapeStartedAt = 0,
    CounterEscapeTurnUntil = 0,
    CounterEscapeReturnStartedAt = 0,
    CounterEscapeReturnUntil = 0,
    CounterEscapeStartYaw = nil,
    CounterEscapeReturnYaw = nil,
    CounterEscapeReturnStartYaw = nil,

    CriticalAimAnimKey = nil,
    CriticalAimTarget = nil,
    CriticalAimTargetRoot = nil,

    OpponentHealthTargets = {},
    OpponentHealthPool = {},
    OpponentHealthPoolLimit = 32,
    OpponentHealthRefreshAt = 0,
    OpponentHealthRenderCursor = 1,
    OpponentHealthRenderBudget = 12,
    PersonalHealthDrawings = nil,
    SelectedTargetPool = {},
    SelectedTargetPoolLimit = 8,
    SelectedTargetEntries = {},
    SelectedTargetRefreshAt = 0,
    SelectedTargetAutoRAddress = nil,
    NextVisualRenderAt = 0,
}

function GakuranExtraUI.CombatAssist.GetNumber(name, fallback)
    local value = tonumber(GakuranExtraUI[name])
    if value == nil then
        return fallback
    end
    return value
end

function GakuranExtraUI.CombatAssist.SetSelectedTargetSlotVisible(slot, visible)
    if not slot then return end

    local shown = visible == true
    slot.Shadow.Visible = shown
    slot.Box.Visible = shown
    slot.Text.Visible = shown
end

function GakuranExtraUI.CombatAssist.EnsureSelectedTargetPool(required)
    local state = GakuranExtraUI.CombatAssist
    local pool = state.SelectedTargetPool
    local targetCount = math.min(
        math.max(tonumber(required) or 0, 0),
        tonumber(state.SelectedTargetPoolLimit) or 8
    )

    for index = #pool + 1, targetCount do
        local shadow = Drawing.new("Square")
        shadow.Filled = false
        shadow.Color = Color3.fromRGB(14, 14, 18)
        shadow.Thickness = 3
        shadow.Rounding = 4
        shadow.ZIndex = 27
        shadow.Visible = false

        local box = Drawing.new("Square")
        box.Filled = false
        box.Color = Color3.fromRGB(210, 66, 84)
        box.Thickness = 1.25
        box.Rounding = 4
        box.ZIndex = 28
        box.Visible = false

        local text = Drawing.new("Text")
        text.Center = true
        text.Outline = true
        text.Color = Color3.fromRGB(245, 105, 120)
        text.Size = 11
        text.ZIndex = 29
        text.Visible = false

        pool[index] = {
            Shadow = shadow,
            Box = box,
            Text = text,
        }
    end

    return pool
end

function GakuranExtraUI.CombatAssist.CollectSelectedTargetEntries()
    local state = GakuranExtraUI.CombatAssist
    local now = os.clock()
    local autoRTarget = rawget(_G, "__GakuranActiveAutoRTarget")
    local autoRAddress = autoRTarget
        and tostring(autoRTarget.Address or autoRTarget)
        or nil

    if now < (state.SelectedTargetRefreshAt or 0)
        and autoRAddress == state.SelectedTargetAutoRAddress then
        return
    end

    state.SelectedTargetRefreshAt = now + 0.20
    state.SelectedTargetAutoRAddress = autoRAddress

    local entries = {}
    local seen = {}
    local limit = tonumber(state.SelectedTargetPoolLimit) or 8

    local function addTarget(target)
        if #entries >= limit or not target or not target.Parent then
            return
        end

        local address = tostring(target.Address or target)
        if seen[address] then
            return
        end

        local head = target:FindFirstChild("Head")
        local root = target:FindFirstChild("HumanoidRootPart")
        local humanoid = target:FindFirstChildWhichIsA("Humanoid")

        if head
            and head.Parent
            and root
            and root.Parent
            and humanoid
            and humanoid.Health > 0 then

            seen[address] = true
            entries[#entries + 1] = {
                Character = target,
                Address = address,
                Name = tostring(target.Name or "Target"),
                Head = head,
                Root = root,
                Humanoid = humanoid,
            }
        end
    end

    for _, target in ipairs(GakuranExtraUI.XTargetCharacters or {}) do
        addTarget(target)
    end

    addTarget(autoRTarget)
    state.SelectedTargetEntries = entries
end

function GakuranExtraUI.CombatAssist.RenderSelectedTargetSlot(
    slot,
    entry,
    active,
    prefix
)
    local state = GakuranExtraUI.CombatAssist
    local target = entry and entry.Character

    if not slot or not target or not target.Parent then
        state.SetSelectedTargetSlotVisible(slot, false)
        return false
    end

    local head = entry.Head
    local root = entry.Root
    local humanoid = entry.Humanoid

    if not head
        or not head.Parent
        or not root
        or not root.Parent
        or not humanoid
        or humanoid.Health <= 0 then

        state.SetSelectedTargetSlotVisible(slot, false)
        return false
    end

    local ok, top, topVisible, bottom, bottomVisible =
        pcall(function()
            local topPoint, topShown = WorldToScreen(
                head.Position + Vector3.new(0, 0.55, 0)
            )
            local bottomPoint, bottomShown = WorldToScreen(
                root.Position - Vector3.new(0, 1.10, 0)
            )

            return topPoint, topShown, bottomPoint, bottomShown
        end)

    if not ok
        or not top
        or not bottom
        or not topVisible
        or not bottomVisible then

        state.SetSelectedTargetSlotVisible(slot, false)
        return false
    end

    local rawHeight = math.abs(bottom.Y - top.Y)
    if rawHeight < 8 then
        state.SetSelectedTargetSlotVisible(slot, false)
        return false
    end

    local height = math.clamp(rawHeight, 26, 86)
    local width = math.clamp(height * 0.56, 18, 48)
    local position = Vector2.new(top.X - (width / 2), top.Y)

    slot.Shadow.Position = position
    slot.Shadow.Size = Vector2.new(width, height)
    slot.Shadow.Thickness = active and 4 or 3
    slot.Box.Position = position
    slot.Box.Size = Vector2.new(width, height)
    slot.Box.Thickness = active and 2 or 1.25
    slot.Box.Color = active
        and Color3.fromRGB(255, 62, 84)
        or Color3.fromRGB(205, 66, 84)
    slot.Text.Color = active
        and Color3.fromRGB(255, 145, 155)
        or Color3.fromRGB(240, 105, 120)
    slot.Text.Position = Vector2.new(top.X, top.Y - 14)
    slot.Text.Text = tostring(prefix or "X")
        .. "  "
        .. tostring(entry.Name or "Target")

    state.SetSelectedTargetSlotVisible(slot, true)
    return true
end

function GakuranExtraUI.CombatAssist.RenderSelectedTargets()
    local state = GakuranExtraUI.CombatAssist
    local selected = state.SelectedTargetEntries or {}
    local autoRTarget = rawget(_G, "__GakuranActiveAutoRTarget")
    local activeAPTarget =
        (BlatantFaceLock and BlatantFaceLock.character)
        or BlatantFaceThreatCharacter
    local pool = state.EnsureSelectedTargetPool(#selected)
    local used = 0
    local limit = tonumber(state.SelectedTargetPoolLimit) or 8

    for _, entry in ipairs(selected) do
        if used >= limit then break end
        used = used + 1

        local target = entry.Character

        local isAutoR =
            GakuranExtraUI.IsSameTarget(target, autoRTarget)
        local isAP =
            GakuranExtraUI.IsSameTarget(target, activeAPTarget)

        state.RenderSelectedTargetSlot(
            pool[used],
            entry,
            isAutoR or isAP,
            isAutoR and "R" or (isAP and "AP" or "X")
        )
    end

    for index = used + 1, #pool do
        state.SetSelectedTargetSlotVisible(pool[index], false)
    end
end

function GakuranExtraUI.CombatAssist.SetOpponentHealthSlotVisible(
    slot,
    visible
)
    if not slot then return end

    local shown = visible == true
    slot.Background.Visible = shown
    slot.Fill.Visible = shown
    slot.Text.Visible = shown
end

function GakuranExtraUI.CombatAssist.EnsureOpponentHealthPool(required)
    local state = GakuranExtraUI.CombatAssist
    local pool = state.OpponentHealthPool
    local targetCount = math.min(
        math.max(tonumber(required) or 0, 0),
        tonumber(state.OpponentHealthPoolLimit) or 32
    )

    for index = #pool + 1, targetCount do
        local background = Drawing.new("Square")
        background.Filled = true
        background.Color = Color3.fromRGB(18, 18, 18)
        background.ZIndex = 20
        background.Visible = false

        local fill = Drawing.new("Square")
        fill.Filled = true
        fill.Color = Color3.fromRGB(70, 220, 120)
        fill.ZIndex = 21
        fill.Visible = false

        local text = Drawing.new("Text")
        text.Center = true
        text.Outline = true
        text.Color = Color3.fromRGB(245, 245, 245)
        text.Size = 11
        text.ZIndex = 22
        text.Visible = false

        pool[index] = {
            Background = background,
            Fill = fill,
            Text = text,
        }
    end
end

function GakuranExtraUI.CombatAssist.CollectOpponentHealthTargets()
    local state = GakuranExtraUI.CombatAssist
    local now = os.clock()

    if now < (state.OpponentHealthRefreshAt or 0) then
        return
    end

    state.OpponentHealthRefreshAt = now + 0.30

    local toggle = GakuranExtraUI.TargetHealthToggle
    local enabled =
        toggle
        and toggle.Get
        and toggle.Get() == true

    if not enabled then
        state.OpponentHealthTargets = {}
        return
    end

    local localPlayer = game.Players.LocalPlayer
    local localUserId = localPlayer and localPlayer.UserId
    local localCharacter = localPlayer and localPlayer.Character
    local localRoot =
        localCharacter
        and localCharacter:FindFirstChild("HumanoidRootPart")
    local maxRange = math.max(
        25,
        tonumber(GakuranExtraUI.TargetHealthRange) or 75
    )
    local collected = {}

    for _, player in ipairs(game.Players:GetPlayers()) do
        local userId = player.UserId

        if userId ~= localUserId then
            local character = player.Character
            local humanoid =
                character
                and character:FindFirstChildWhichIsA("Humanoid")
            local head =
                character
                and character:FindFirstChild("Head")

            if localRoot
                and character
                and character.Parent
                and humanoid
                and humanoid.Health > 0
                and head
                and head.Parent then

                local distance =
                    (head.Position - localRoot.Position).Magnitude

                if distance <= maxRange then
                    collected[#collected + 1] = {
                        UserId = tostring(userId),
                        PlayerName = tostring(player.Name or "Player"),
                        Head = head,
                        Humanoid = humanoid,
                        Distance = distance,
                    }
                end
            end
        end
    end

    table.sort(collected, function(left, right)
        return left.Distance < right.Distance
    end)

    local limit = tonumber(state.OpponentHealthPoolLimit) or 32
    while #collected > limit do
        table.remove(collected)
    end

    state.OpponentHealthTargets = collected
end

function GakuranExtraUI.CombatAssist.RenderOpponentHealthSlot(slot, target)
    local state = GakuranExtraUI.CombatAssist
    local shown = false

    if target then
        local ok, screen, onScreen, health, maxHealth =
            pcall(function()
                local head = target.Head
                local humanoid = target.Humanoid

                if not head
                    or not head.Parent
                    or not humanoid
                    or not humanoid.Parent
                    or humanoid.Health <= 0 then

                    return nil
                end

                local projected, visible = WorldToScreen(
                    head.Position + Vector3.new(0, 1.15, 0)
                )

                return projected,
                    visible,
                    math.max(0, tonumber(humanoid.Health) or 0),
                    math.max(1, tonumber(humanoid.MaxHealth) or 1)
            end)

        if ok and screen and onScreen and health and maxHealth then
            local ratio = math.clamp(health / maxHealth, 0, 1)
            local width = 60
            local height = 3
            local x = screen.X
            local y = screen.Y

            if ratio <= 0.30 then
                slot.Fill.Color = Color3.fromRGB(235, 75, 75)
            elseif ratio <= 0.60 then
                slot.Fill.Color = Color3.fromRGB(235, 185, 70)
            else
                slot.Fill.Color = Color3.fromRGB(70, 220, 120)
            end

            slot.Background.Position =
                Vector2.new(x - (width / 2) - 1, y - 1)
            slot.Background.Size =
                Vector2.new(width + 2, height + 2)
            slot.Fill.Position =
                Vector2.new(x - (width / 2), y)
            slot.Fill.Size =
                Vector2.new(math.max(1, width * ratio), height)
            slot.Text.Position = Vector2.new(x, y - 15)
            slot.Text.Text = string.format(
                "%s  %d / %d",
                tostring(target.PlayerName or "Player"),
                math.floor(health + 0.5),
                math.floor(maxHealth + 0.5)
            )

            shown = true
        end
    end

    state.SetOpponentHealthSlotVisible(slot, shown)
end

function GakuranExtraUI.CombatAssist.RenderOpponentHealthTargets()
    local state = GakuranExtraUI.CombatAssist
    local targets = state.OpponentHealthTargets or {}
    local toggle = GakuranExtraUI.TargetHealthToggle
    local enabled =
        toggle
        and toggle.Get
        and toggle.Get() == true

    state.EnsureOpponentHealthPool(enabled and #targets or 0)

    local pool = state.OpponentHealthPool
    local activeCount = enabled and math.min(#targets, #pool) or 0

    if activeCount == 0 then
        for index = 1, #pool do
            state.SetOpponentHealthSlotVisible(pool[index], false)
        end
        state.OpponentHealthRenderCursor = 1
        return
    end

    for index = activeCount + 1, #pool do
        state.SetOpponentHealthSlotVisible(pool[index], false)
    end

    local budget = math.min(
        activeCount,
        tonumber(state.OpponentHealthRenderBudget) or 12
    )
    local cursor = math.clamp(
        tonumber(state.OpponentHealthRenderCursor) or 1,
        1,
        activeCount
    )

    for offset = 0, budget - 1 do
        local index = ((cursor + offset - 1) % activeCount) + 1
        state.RenderOpponentHealthSlot(pool[index], targets[index])
    end

    state.OpponentHealthRenderCursor =
        ((cursor + budget - 1) % activeCount) + 1
end

function GakuranExtraUI.CombatAssist.UpdateOpponentHealthEsp()
    GakuranExtraUI.CombatAssist.CollectOpponentHealthTargets()
end

function GakuranExtraUI.CombatAssist.SetPersonalHealthVisible(visible)
    local drawings =
        GakuranExtraUI.CombatAssist.PersonalHealthDrawings

    if not drawings then
        return
    end

    for _, drawing in pairs(drawings) do
        if drawing then
            drawing.Visible = visible == true
        end
    end
end

function GakuranExtraUI.CombatAssist.UpdatePersonalHealth(
    localCharacter,
    localHumanoid
)
    local state = GakuranExtraUI.CombatAssist
    local toggle = GakuranExtraUI.PersonalHealthToggle
    local enabled =
        toggle
        and toggle.Get
        and toggle.Get() == true

    if not enabled
        or not localCharacter
        or not localHumanoid
        or not localHumanoid.Parent then

        state.SetPersonalHealthVisible(false)
        return
    end

    local drawings = state.PersonalHealthDrawings

    if not drawings then
        local background = Drawing.new("Square")
        background.Filled = true
        background.Color = Color3.fromRGB(18, 18, 18)
        background.ZIndex = 40
        background.Visible = false

        local fill = Drawing.new("Square")
        fill.Filled = true
        fill.Color = Color3.fromRGB(70, 220, 120)
        fill.ZIndex = 41
        fill.Visible = false

        local text = Drawing.new("Text")
        text.Center = true
        text.Outline = true
        text.Color = Color3.fromRGB(245, 245, 245)
        text.Size = 12
        text.ZIndex = 42
        text.Visible = false

        drawings = {
            Background = background,
            Fill = fill,
            Text = text,
        }

        state.PersonalHealthDrawings = drawings
    end

    local camera = state.PersonalHealthCamera

    if not camera or not camera.Parent then
        camera = game.Workspace:FindFirstChildWhichIsA("Camera")
        state.PersonalHealthCamera = camera
    end

    local viewport = camera and camera.ViewportSize

    if not viewport then
        state.SetPersonalHealthVisible(false)
        return
    end

    local health = math.max(0, tonumber(localHumanoid.Health) or 0)
    local maxHealth = math.max(1, tonumber(localHumanoid.MaxHealth) or 1)
    local ratio = math.clamp(health / maxHealth, 0, 1)
    local width = 130
    local height = 5
    local x = (viewport.X - width) / 2
    local y = viewport.Y - 50

    if ratio <= 0.30 then
        drawings.Fill.Color = Color3.fromRGB(235, 75, 75)
    elseif ratio <= 0.60 then
        drawings.Fill.Color = Color3.fromRGB(235, 185, 70)
    else
        drawings.Fill.Color = Color3.fromRGB(70, 220, 120)
    end

    drawings.Background.Position = Vector2.new(x - 1, y - 1)
    drawings.Background.Size = Vector2.new(width + 2, height + 2)
    drawings.Fill.Position = Vector2.new(x, y)
    drawings.Fill.Size = Vector2.new(
        math.max(1, width * ratio),
        height
    )

    drawings.Text.Position = Vector2.new(viewport.X / 2, y - 17)
    drawings.Text.Text = string.format(
        "%s  %d / %d",
        tostring(game.Players.LocalPlayer.Name or "You"),
        math.floor(health + 0.5),
        math.floor(maxHealth + 0.5)
    )

    state.SetPersonalHealthVisible(true)
end

function GakuranExtraUI.CombatAssist.MarkDodge(source)
    local cooldown = math.max(
        0.10,
        GakuranExtraUI.CombatAssist.GetNumber(
            "CriticalDashCooldownEstimate",
            2.00
        )
    )

    GakuranExtraUI.CombatAssist.DashReadyAt =
        os.clock() + cooldown

    GakuranExtraUI.CombatAssist.LastDodgeSource =
        tostring(source or "unknown")
end

function GakuranExtraUI.CombatAssist.DashReady()
    return os.clock()
        >= (GakuranExtraUI.CombatAssist.DashReadyAt or 0)
end

function GakuranExtraUI.CombatAssist.IsHeavy(attackConfig)
    if not attackConfig then return false end

    local name = tostring(attackConfig.DisplayName or "")
    return attackConfig.Heavy == true
        or name == "M2"
        or name == "M2Right"
        or name == "Heavy"
        or name == "MomentumM2"
        or name == "Whirlwind"
        or string.find(name, "M2", 1, true) ~= nil
end

function GakuranExtraUI.CombatAssist.IsWingChunCounter(attackConfig)
    if not attackConfig then
        return false
    end

    local style = tostring(attackConfig.Style or "")
    local name = tostring(attackConfig.DisplayName or "")

    return (attackConfig.Counter == true or style == "WingChun" or style == "WingChunAnims")
        and name == "M2"
end

function GakuranExtraUI.CombatAssist.HandleHeavy(regData, attackConfig)
    local mode = tostring(
        GakuranExtraUI.CriticalDefenseMode or "Default"
    )

    if mode == "Default" then
        return false
    end

    -- Every non-default mode owns the critical decision so upstream Auto Dodge
    -- cannot immediately override it.
    if mode == "50/50 Parry/Dodge" then
        -- Use the registry's already-stable per-animation random number so the
        -- choice cannot flip back and forth across render frames.
        if AutoDodgeToggle.Get()
            and (tonumber(regData.RandomNum) or 100) <= 50 then

            Dodge()
        else
            if LastPendingRegData ~= regData then
                LastPendingRegData = regData
            end
            BlockStart(regData.BlockStart)
        end

        return true
    end

    if mode == "Dash CD -> Parry" then
        if AutoDodgeToggle.Get()
            and GakuranExtraUI.CombatAssist.DashReady() then

            Dodge()
        else
            if LastPendingRegData ~= regData then
                LastPendingRegData = regData
            end
            BlockStart(regData.BlockStart)
        end

        return true
    end

    return false
end

function GakuranExtraUI.CombatAssist.GetYawForDirection(direction)
    local flat = Vector3.new(direction.X, 0, direction.Z)
    if flat.Magnitude <= 0.001 then
        return nil
    end

    flat = flat.Unit
    return math.atan2(-flat.X, -flat.Z)
end

function GakuranExtraUI.CombatAssist.GetCurrentYaw(localRoot)
    if not localRoot or not localRoot.Parent then
        return nil
    end

    local look = localRoot.CFrame.LookVector
    return math.atan2(-look.X, -look.Z)
end

function GakuranExtraUI.CombatAssist.ShortestYawDelta(fromYaw, toYaw)
    return math.atan2(
        math.sin(toYaw - fromYaw),
        math.cos(toYaw - fromYaw)
    )
end

function GakuranExtraUI.CombatAssist.SetYaw(localRoot, yaw, minimumDegrees)
    local currentYaw =
        GakuranExtraUI.CombatAssist.GetCurrentYaw(localRoot)

    if currentYaw == nil or yaw == nil then
        return false
    end

    local delta =
        GakuranExtraUI.CombatAssist.ShortestYawDelta(
            currentYaw,
            yaw
        )

    if math.abs(delta)
        < math.rad(tonumber(minimumDegrees) or 0.75) then
        return true
    end

    local position = localRoot.Position
    localRoot.CFrame =
        CFrame.new(position.X, position.Y, position.Z)
        * CFrame.Angles(0, currentYaw + delta, 0)

    return true
end

function GakuranExtraUI.CombatAssist.FaceDirection(
    localRoot,
    direction,
    minimumDegrees
)
    if not localRoot or not localRoot.Parent then
        return false
    end

    local yaw =
        GakuranExtraUI.CombatAssist.GetYawForDirection(direction)

    if not yaw then
        return false
    end

    local currentLook = localRoot.CFrame.LookVector
    local currentYaw =
        math.atan2(-currentLook.X, -currentLook.Z)

    local delta = math.atan2(
        math.sin(yaw - currentYaw),
        math.cos(yaw - currentYaw)
    )

    if math.abs(delta)
        < math.rad(tonumber(minimumDegrees) or 1.5) then
        return true
    end

    local position = localRoot.Position
    localRoot.CFrame =
        CFrame.new(position.X, position.Y, position.Z)
        * CFrame.Angles(0, currentYaw + delta, 0)

    return true
end

function GakuranExtraUI.CombatAssist.LocalIsM1ing()
    local active =
        GakuranExtraUI.CombatAssist.LocalAnimations or {}

    for _, anim in ipairs(active) do
        if anim and anim.AnimationId then
            local config =
                GameConfig[tostring(anim.AnimationId)]

            if config then
                local name =
                    tostring(config.DisplayName or anim.Name or "")

                if string.find(name, "M1", 1, true) then
                    return true
                end
            end
        end
    end

    return false
end

function GakuranExtraUI.CombatAssist.HandleWingChunCounter(
    character,
    localCharacter,
    localRoot,
    attackConfig,
    anim
)
    -- Wing Chun M2 is a counter, not a normal incoming parry attack. It is
    -- always excluded from normal AP execution below. This optional feature
    -- only tries to make an already-started local M1 whiff the counter.
    local toggle = GakuranExtraUI.WingChunCounterEscape

    if not toggle
        or not toggle.Get
        or not toggle.Get() then
        return
    end

    if not GakuranExtraUI.CombatAssist.LocalIsM1ing() then
        return
    end

    local targetRoot =
        character
        and character:FindFirstChild("HumanoidRootPart")

    if not targetRoot or not localRoot then
        return
    end

    local duration = math.clamp(
        GakuranExtraUI.CombatAssist.GetNumber(
            "WingChunEscapeHold",
            0.18
        ),
        0.08,
        0.35
    )

    local animKey = anim and (anim.Address or anim) or character

    if GakuranExtraUI.CombatAssist.CounterEscapeAnimKey
        ~= animKey then

        local now = os.clock()
        local startYaw =
            GakuranExtraUI.CombatAssist.GetCurrentYaw(localRoot)

        GakuranExtraUI.CombatAssist.CounterEscapeAnimKey =
            animKey

        GakuranExtraUI.CombatAssist.CounterEscapeTarget =
            targetRoot

        GakuranExtraUI.CombatAssist.CounterEscapeUntil =
            now + duration

        GakuranExtraUI.CombatAssist.CounterEscapeStartedAt =
            now

        GakuranExtraUI.CombatAssist.CounterEscapeTurnUntil =
            now + math.clamp(duration * 0.34, 0.045, 0.070)

        GakuranExtraUI.CombatAssist.CounterEscapeStartYaw =
            startYaw

        GakuranExtraUI.CombatAssist.CounterEscapeReturnYaw =
            startYaw

        GakuranExtraUI.CombatAssist.CounterEscapeReturnStartedAt =
            0

        GakuranExtraUI.CombatAssist.CounterEscapeReturnUntil =
            0

        GakuranExtraUI.CombatAssist.CounterEscapeReturnStartYaw =
            nil
    end
end

function GakuranExtraUI.CombatAssist.FindCriticalAnimation()
    local active =
        GakuranExtraUI.CombatAssist.LocalAnimations or {}

    for _, anim in ipairs(active) do
        if anim and anim.AnimationId then
            local config =
                GameConfig[tostring(anim.AnimationId)]

            if config
                and GakuranExtraUI.CombatAssist.IsHeavy(config)
                and not GakuranExtraUI.CombatAssist.IsWingChunCounter(config) then
                return anim, config
            end
        end
    end

    return nil, nil
end

function GakuranExtraUI.CombatAssist.FindNearestCriticalTarget(
    localRoot
)
    local maxRange = math.clamp(
        GakuranExtraUI.CombatAssist.GetNumber(
            "CriticalAimRange",
            12
        ),
        4,
        30
    )

    local bestCharacter = nil
    local bestRoot = nil
    local bestDistance = math.huge

    for _, character in ipairs(TargetCharacters or {}) do
        local root =
            character
            and character:FindFirstChild("HumanoidRootPart")

        local humanoid =
            character
            and character:FindFirstChildWhichIsA("Humanoid")

        if root
            and humanoid
            and humanoid.Health > 0 then

            local distance =
                (root.Position - localRoot.Position).Magnitude

            if distance <= maxRange
                and distance < bestDistance then

                bestDistance = distance
                bestCharacter = character
                bestRoot = root
            end
        end
    end

    return bestCharacter, bestRoot
end

function GakuranExtraUI.CombatAssist.Task(localCharacter, localAnimations)
    GakuranExtraUI.CombatAssist.LocalAnimations =
        localAnimations or {}

    local now = os.clock()
    local visualState = GakuranExtraUI.CombatAssist

    -- Collectors resolve instance trees slowly; renderers only consume cached
    -- flat references. This prevents 40+ player servers from stalling Drawings.
    GakuranExtraUI.CombatAssist.UpdateOpponentHealthEsp()
    GakuranExtraUI.CombatAssist.CollectSelectedTargetEntries()

    local lowLagEnabled =
        GakuranExtraUI.LowLagMode
        and GakuranExtraUI.LowLagMode.Get
        and GakuranExtraUI.LowLagMode.Get()
    local visualInterval = lowLagEnabled and (1 / 40) or (1 / 60)
    local renderVisuals = now >= (visualState.NextVisualRenderAt or 0)

    if renderVisuals then
        visualState.NextVisualRenderAt = now + visualInterval
        GakuranExtraUI.CombatAssist.RenderOpponentHealthTargets()
        GakuranExtraUI.CombatAssist.RenderSelectedTargets()
    end

    local localRoot =
        localCharacter
        and localCharacter:FindFirstChild("HumanoidRootPart")

    local localHumanoid =
        localCharacter
        and localCharacter:FindFirstChildWhichIsA("Humanoid")

    if renderVisuals then
        GakuranExtraUI.CombatAssist.UpdatePersonalHealth(
            localCharacter,
            localHumanoid
        )
    end

    if not localRoot
        or not localHumanoid
        or localHumanoid.Health <= 0 then
        return
    end

    -- Wing Chun fake-wiff: fast ease-out away, short hold, then a restrained
    -- ease back. The same animation key is not re-armed every frame.
    local counterState = GakuranExtraUI.CombatAssist
    local targetRoot = counterState.CounterEscapeTarget
    local counterCharacter = targetRoot and targetRoot.Parent
    local snapOwnsFacing =
        (BlatantFaceLock and BlatantFaceLock.humanoid ~= nil)
        or BlatantFaceThreatCharacter ~= nil

    local escapeActive =
        now < (counterState.CounterEscapeUntil or 0)

    if escapeActive
        and targetRoot
        and targetRoot.Parent
        and GakuranIsLivingTarget(counterCharacter)
        and not snapOwnsFacing then

        local awayYaw =
            counterState.GetYawForDirection(
                localRoot.Position - targetRoot.Position
            )

        local startYaw =
            counterState.CounterEscapeStartYaw
            or counterState.GetCurrentYaw(localRoot)

        local turnDuration = math.max(
            (counterState.CounterEscapeTurnUntil or 0)
                - (counterState.CounterEscapeStartedAt or 0),
            0.001
        )

        local progress = math.clamp(
            (now - (counterState.CounterEscapeStartedAt or now))
                / turnDuration,
            0,
            1
        )

        local eased = 1 - ((1 - progress) ^ 3)

        if awayYaw and startYaw then
            counterState.SetYaw(
                localRoot,
                startYaw
                    + counterState.ShortestYawDelta(
                        startYaw,
                        awayYaw
                    ) * eased,
                progress >= 1 and 1.0 or 0.25
            )
        end
    elseif escapeActive then
        -- Dead/invalid counter target or a higher-priority defensive facing
        -- path ends the wiff immediately.
        counterState.CounterEscapeUntil = now
        escapeActive = false
    end

    if not escapeActive
        and counterState.CounterEscapeReturnYaw ~= nil
        and (counterState.CounterEscapeReturnUntil or 0) == 0 then

        counterState.CounterEscapeReturnStartedAt = now
        counterState.CounterEscapeReturnUntil = now + 0.09
        counterState.CounterEscapeReturnStartYaw =
            counterState.GetCurrentYaw(localRoot)
    end

    if now < (counterState.CounterEscapeReturnUntil or 0)
        and not snapOwnsFacing then

        local returnStart =
            counterState.CounterEscapeReturnStartYaw

        local returnYaw =
            counterState.CounterEscapeReturnYaw

        if returnStart and returnYaw then
            local returnProgress = math.clamp(
                (now - counterState.CounterEscapeReturnStartedAt)
                    / math.max(
                        counterState.CounterEscapeReturnUntil
                            - counterState.CounterEscapeReturnStartedAt,
                        0.001
                    ),
                0,
                1
            )

            local returnEase =
                returnProgress * returnProgress
                    * (3 - 2 * returnProgress)

            counterState.SetYaw(
                localRoot,
                returnStart
                    + counterState.ShortestYawDelta(
                        returnStart,
                        returnYaw
                    ) * returnEase,
                0.35
            )
        end
    elseif (counterState.CounterEscapeReturnUntil or 0) > 0 then
        counterState.CounterEscapeTarget = nil
        counterState.CounterEscapeReturnStartedAt = 0
        counterState.CounterEscapeReturnUntil = 0
        counterState.CounterEscapeStartYaw = nil
        counterState.CounterEscapeReturnYaw = nil
        counterState.CounterEscapeReturnStartYaw = nil
    end

    local aimToggle = GakuranExtraUI.CriticalAimLock

    if not aimToggle
        or not aimToggle.Get
        or not aimToggle.Get() then

        GakuranExtraUI.CombatAssist.CriticalAimAnimKey = nil
        GakuranExtraUI.CombatAssist.CriticalAimTarget = nil
        GakuranExtraUI.CombatAssist.CriticalAimTargetRoot = nil
        return
    end

    -- Defensive Snap/Parry always wins over offensive Critical Aim.
    if BlatantFaceLock
        and BlatantFaceLock.humanoid then
        return
    end

    if BlatantFaceThreatCharacter then
        return
    end

    local criticalAnim =
        GakuranExtraUI.CombatAssist.FindCriticalAnimation()

    if not criticalAnim then
        GakuranExtraUI.CombatAssist.CriticalAimAnimKey = nil
        GakuranExtraUI.CombatAssist.CriticalAimTarget = nil
        GakuranExtraUI.CombatAssist.CriticalAimTargetRoot = nil
        return
    end

    local animKey =
        criticalAnim.Address or criticalAnim

    if GakuranExtraUI.CombatAssist.CriticalAimAnimKey
        ~= animKey then

        local target, targetRoot =
            GakuranExtraUI.CombatAssist.FindNearestCriticalTarget(
                localRoot
            )

        GakuranExtraUI.CombatAssist.CriticalAimAnimKey =
            animKey

        GakuranExtraUI.CombatAssist.CriticalAimTarget =
            target

        GakuranExtraUI.CombatAssist.CriticalAimTargetRoot =
            targetRoot
    end

    local target =
        GakuranExtraUI.CombatAssist.CriticalAimTarget

    local targetRoot =
        GakuranExtraUI.CombatAssist.CriticalAimTargetRoot

    if not GakuranIsLivingTarget(target)
        or not targetRoot
        or not targetRoot.Parent then

        target, targetRoot =
            GakuranExtraUI.CombatAssist.FindNearestCriticalTarget(
                localRoot
            )

        GakuranExtraUI.CombatAssist.CriticalAimTarget =
            target

        GakuranExtraUI.CombatAssist.CriticalAimTargetRoot =
            targetRoot
    end

    if targetRoot
        and targetRoot.Parent
        and GakuranIsLivingTarget(target) then

        local direction =
            targetRoot.Position - localRoot.Position

        -- Sticky only for the duration of the user's own critical animation.
        -- No camera movement, and defensive Snap can override next frame.
        GakuranExtraUI.CombatAssist.FaceDirection(
            localRoot,
            direction,
            1.5
        )
    end
end

local function MainLoop()
    GakuranPruneDeadTargets()
    local now = os.clock()
    local localChar = LocalPlayer.Character
    local localHumanoid =
        localChar
        and localChar:FindFirstChildWhichIsA("Humanoid")

    if not localChar
        or not localHumanoid
        or localHumanoid.Health <= 0 then
        return
    end 

   
    -- The native tracker performs multiple pointer reads per character.
    -- At uncapped FPS it previously ran hundreds of times per second. Preserve
    -- every ordinary 60/120 Hz frame while capping only redundant high-FPS scans.
    if now >= (GakuranExtraUI.NextAPScanAt or 0) then
        GakuranExtraUI.NextAPScanAt = now + (1 / 120)

        table.clear(FrameAnimationCache)
        table.clear(GakuranExtraUI.FrameAnimationCacheTimes)
        local localAnimations = LocalTracker:Update(localChar)

        if GakuranExtraUI
            and GakuranExtraUI.CombatAssist
            and GakuranExtraUI.CombatAssist.Task then
            GakuranExtraUI.CombatAssist.Task(
                localChar,
                localAnimations
            )
        end

        -- Defensive Snap/Parry runs after offensive aim helpers, so parry wins
        -- any same-scan facing conflict.
        BlatantFaceTask()
        EvaluateParryTriggers()
    end
    ParryTask()
    if AutoPlayToggle and AutoPlayToggle.Get
        and AutoPlayToggle.Get() then
        AutoPlayTask()
    end
    
    scheduler.update()

    if (now - LastCycleCheck >= UTILITY_TICK) then
        LastCycleCheck = now
        if AutoTargetNearest.Get() then
            CycleEvent(false)
        end

        GakuranExtraUI.ProcessAnimationLogging()

        if not (
            GakuranExtraUI
            and GakuranExtraUI.LowLagMode
            and GakuranExtraUI.LowLagMode.Get
            and GakuranExtraUI.LowLagMode.Get()
        ) then
            ProcessEspAndLogging()
        end
    end
end

RunService.RenderStepped:Connect(MainLoop)
--RunService.Heartbeat:Connect(MainLoop)



_G.__GakuranMinimalAutoRLoadAddon = function()

local PreviousAutoR = rawget(_G, "__GakuranAutoR")
if type(PreviousAutoR) == "table" and type(PreviousAutoR.Stop) == "function" then
    pcall(function()
        PreviousAutoR:Stop()
    end)
end

local AUTO_R_KEY = 0x52
local WING_CHUN_M2_NUMERIC_ID = "82196924299426"


-- v7.2.4 merge: keep Wing Chun M2 in GameConfig so Fake Wiff still works.
-- Auto-R independently ignores enemy Wing Chun M2 in EvaluateTarget.
local AutoR = {
    Version = "v7.3.3-current-wingchun-ack",
    Enabled = false,

    -- Intentionally small config surface.
    Config = {
        -- Auto-R critical is available on every combat style.
        -- Wing Chun keeps the original proven timing exactly; Ali uses the same
        -- high-focus profile. Other styles use a slightly more conservative
        -- generic profile so R does not steal as many normal parry windows.
        WingChunOnly = false,

        WingChunLeadSeconds = 0.260,
        WingChunLateCutoff = 0.080,
        WingChunBurstTaps = 3,

        AliLeadSeconds = 0.260,
        AliLateCutoff = 0.080,
        AliBurstTaps = 3,

        GenericLeadSeconds = 0.220,
        GenericLateCutoff = 0.070,
        GenericBurstTaps = 2,

        -- Detection
        CycleRange = AutoParryRangeCycle or 20,
        HitRange = AutoParryRange or 10,
        RequireAttackerFacing = true,
        AttackerFacingDot = -0.05,

        -- Timing
        -- Try R early. If this early window is missed, do nothing and allow the
        -- untouched base auto-parry to handle the attack normally.
        RLeadSeconds = 0.260,
        RLateCutoff = 0.080,
        DetectionLatency = ConstLatency or 0.018,

        -- Input
        -- One synthetic tap was not consistently accepted in live fights.
        -- Each Auto-R decision now sends a short burst of discrete R taps and
        -- stops immediately once the game acknowledges Wing Chun R.
        RBurstTaps = 3,
        RBurstTapHold = 0.010,
        RBurstGap = 0.010,

        -- Only used when a later Auto-R attempt is repeatedly blocked by the
        -- base parry's Blocking state. Normal/first-use behavior remains the
        -- exact v5.3 6-tap path.
        BlockingRecoveryDelay = 0.080,
        BlockingRecoveryTaps = 4,
        BlockingRecoveryPostImpact = 0.100,

        -- v5.7 defense-input priority. The base script's synthetic F/Dodge
        -- keypresses are intercepted BEFORE its callbacks are connected.
        PreferROverDefense = false,
        PriorityRTaps = 3,
        PriorityFallbackDelay = 0.035,

        -- If proactive Auto-R already started before the base defense moment,
        -- hold that F/Dodge briefly too. Successful R deletes the queued defense;
        -- failed/unacknowledged R releases it as a fail-safe.
        -- Preserve the v5.9 fail-open rule: an already-active proactive R never
        -- delays a real F/Dodge request from the original auto-parry.
        HoldDefenseForActiveR = false,
        ActiveRDefenseHoldDelay = 0.040,

        MinimumAttemptInterval = 0.180,
        AcknowledgementTimeout = 0.240,
        MaxAttemptsPerAttack = 2,
        RetryInterval = 0.040,

        -- Live values from CombatConfig.GetStyleM2Cooldown. The replicated
        -- M2Cooldown edge remains authoritative when present because it includes
        -- the character's attack-speed/ping scaling; these are its safe fallbacks.
        CooldownSeconds = 7.00,
        StyleCooldownSeconds = {
            wingchun = 7.50,
            capoeira = 12.00,
            wrestling = 12.00,
            kure = 12.00,
        },
        LearnedStyleCooldownSeconds = {},
        CooldownGraceSeconds = 0.35,
        AllowStaleCooldown = false,
        StrictPlaybackState = false,

        -- Work budget
        -- 0.18s could consume almost the entire early-R window when an opponent
        -- entered range just after a refresh. Keep this light but more responsive.
        TargetRefreshInterval = 0.120,
        ScanInterval = 0.025,
        MaxTargets = 6,
        MaxTrackPosition = 1.50,

        -- Keep the cooldown/notification watchdog responsive without executing
        -- it at uncapped Heartbeat rates. Active Auto-R remains a 40 Hz scanner;
        -- disabled Auto-R only needs a lightweight 10 Hz ready-state check.
        ActiveTickInterval = 0.025,
        IdleTickInterval = 0.100,
    },
}

_G.__GakuranAutoR = AutoR

local Runtime = {
    targets = {},
    tracks = {},
    nextTargetRefreshAt = 0,
    nextScanAt = 0,
    nextCleanupAt = 0,
    nextLoopAt = 0,

    connection = nil,
    localAnimationConnection = nil,

    localCharacterAddress = nil,
    rInFlight = false,
    rToken = 0,
    activeAttempt = nil,

    keyHeld = false,
    lastAttemptAt = -math.huge,
    lastSuccessAt = -math.huge,

    cooldownSeen = false,
    cooldownStartedAt = nil,
    cooldownDuration = nil,
    cooldownStyle = nil,
    cooldownAttributeObserved = false,
    observedLocalStyle = "",
    staleCooldownReads = 0,
    lastBlockedReason = nil,
    heavyReadyInitialized = false,
    heavyCooldownWasBlocking = false,
    lastLocalCriticalAt = -math.huge,
    lastHeavyReadyNotifiedAt = -math.huge,
    heavyNotifications = 0,

    detected = 0,
    dispatched = 0,
    physicalRTaps = 0,
    acknowledged = 0,
    timedOut = 0,

    priorityInputSeen = 0,
    priorityFSeen = 0,
    priorityDodgeSeen = 0,
    priorityAttempts = 0,
    priorityAcknowledged = 0,
    priorityFallbacks = 0,
    priorityDodgeKey = nil,
    priorityLiveCooldownPassThrough = 0,

    defenseQueuedBehindR = 0,
    defenseSuppressedByR = 0,
    defenseReplayedBehindR = 0,

    watchdogActive = true,
    watchdogResets = 0,
    watchdogInvalidEpisode = false,
    nextWatchdogAt = 0,

    status = "ready",
    activeStyle = "unknown",
    styleProfile = "generic",
}

AutoR.Trace = {}
function AutoR:Record(event, candidate)
    if #self.Trace >= 100 then table.remove(self.Trace, 1) end
    local animation = candidate and candidate.animation
    self.Trace[#self.Trace + 1] = string.format(
        "%.3f | %s | style=%s | anim=%s | ping=%s | distance=%.2f | time=%s speed=%s playing=%s",
        os.clock(), tostring(event), tostring(Runtime.activeStyle),
        tostring(candidate and candidate.animationId or "none"), tostring(GetPingValue()),
        tonumber(candidate and candidate.distance) or 0,
        tostring(animation and animation.TimePosition), tostring(animation and animation.Speed),
        tostring(animation and animation.IsPlaying))
end

local function NormalizeStyle(value)
    if type(value) ~= "string" then
        return ""
    end
    return string.lower(string.gsub(value, "[%s_%-]", ""))
end

local function GetCharacterStyle(character)
    local playerData = character and character:FindFirstChild("PlayerData")
    return playerData and playerData:GetAttribute("CombatStyle") or nil
end

local function CanonicalStyle(value)
    local normalized = NormalizeStyle(value)

    -- GameConfig commonly uses names such as "AliAnims" / "StrikerAnims",
    -- while PlayerData usually reports "Ali" / "Striker".
    normalized = string.gsub(normalized, "animations$", "")
    normalized = string.gsub(normalized, "anims$", "")

    if normalized == "wingchunstyle" then
        normalized = "wingchun"
    end

    return normalized
end

local function GetAutoRStyleProfile(character)
    local style = CanonicalStyle(GetCharacterStyle(character))

    if style == "wingchun" then
        return {
            style = style,
            name = "Wing Chun focus",
            focused = true,
            leadSeconds = AutoR.Config.WingChunLeadSeconds,
            lateCutoff = AutoR.Config.WingChunLateCutoff,
            burstTaps = AutoR.Config.WingChunBurstTaps,
        }
    end

    if style == "ali" then
        return {
            style = style,
            name = "Ali focus",
            focused = true,
            leadSeconds = AutoR.Config.AliLeadSeconds,
            lateCutoff = AutoR.Config.AliLateCutoff,
            burstTaps = AutoR.Config.AliBurstTaps,
        }
    end

    return {
        style = style ~= "" and style or "unknown",
        name = "generic",
        focused = false,
        leadSeconds = AutoR.Config.GenericLeadSeconds,
        lateCutoff = AutoR.Config.GenericLateCutoff,
        burstTaps = AutoR.Config.GenericBurstTaps,
    }
end

local function NumericAnimationId(value)
    return string.match(tostring(value or ""), "(%d+)$")
end

local function IsWingChunRAnimation(value)
    local id = NumericAnimationId(value)
    return id == WING_CHUN_M2_NUMERIC_ID
        or id == "125237241325107" -- current Wing Chun startup
        or id == "140240091451745" -- current successful counter
end

local function IsLikelyCriticalRAnimation(animation, character)
    if not animation or not animation.AnimationId then
        return false
    end

    local numericId = NumericAnimationId(animation.AnimationId)
    local localStyle = CanonicalStyle(GetCharacterStyle(character))

    if IsWingChunRAnimation(animation.AnimationId) then
        return true
    end

    -- Keep a direct fast-path for Kure's current M2 while the local player is
    -- actually using Kure. The generic M2 check below remains as a fallback.
    if localStyle == "kure"
        and numericId == "128246407698779" then

        return true
    end

    local attackConfig =
        GameConfig
        and GameConfig[tostring(animation.AnimationId)]
        or nil

    if type(attackConfig) ~= "table" then
        return false
    end

    local display =
        string.lower(
            tostring(
                attackConfig.DisplayName
                or animation.Name
                or ""
            )
        )

    local isCritical =
        attackConfig.Heavy == true
        or display == "m2"
        or display == "m2right"
        or display == "heavy"
        or display == "critical"
        or display == "crit"
        or string.find(display, "m2", 1, true) ~= nil
        or string.find(display, "critical", 1, true) ~= nil
        or string.find(display, "crit", 1, true) ~= nil

    if not isCritical then
        return false
    end

    -- Prefer acknowledgement from the active local style when the GameConfig
    -- exposes a style name. If style data is missing, the short rInFlight window
    -- plus the heavy/M2 requirement still keeps this conservative.
    local configStyle =
        CanonicalStyle(attackConfig.Style)

    if localStyle == ""
        or configStyle == ""
        or localStyle == configStyle
    then
        return true
    end

    return string.find(configStyle, localStyle, 1, true) ~= nil
        or string.find(localStyle, configStyle, 1, true) ~= nil
end

local function AttrTrue(character, name)
    return character ~= nil and character:GetAttribute(name) == true
end

local function FlatUnit(vector)
    local flat = Vector3.new(vector.X, 0, vector.Z)
    local magnitude = flat.Magnitude
    if magnitude <= 0.0001 then
        return nil
    end
    return flat / magnitude
end

-- The remote base source and this addon are concatenated into one Luau chunk.
-- If the base defines a top-level local DodgeKey, this closure resolves that
-- exact lexical value; otherwise it safely falls back to nil.
pcall(function()
    local candidate = DodgeKey
    if candidate ~= nil then
        Runtime.priorityDodgeKey = candidate
    end
end)

local function ReleaseR()
    if not Runtime.keyHeld then
        return
    end
    Runtime.keyHeld = false
    pcall(keyrelease, AUTO_R_KEY)
end

local function ReplayDefenseInput(defense)
    if not defense or not defense.rawPress then
        return
    end

    if defense.kind == "F" then
        pcall(defense.rawPress, defense.key)
        GakuranDelay(0.060, function()
            pcall(defense.rawRelease, defense.key)
        end)
    else
        task.spawn(function()
            for _ = 1, 6 do
                pcall(defense.rawPress, defense.key)
                pcall(defense.rawRelease, defense.key)
            end
        end)
    end
end


local function ClearAttempt(reason)
    local attempt = Runtime.activeAttempt
    if attempt and attempt.track and attempt.track.dispatchToken == attempt.token then
        attempt.track.dispatchToken = nil
    end

    Runtime.activeAttempt = nil
    Runtime.rInFlight = false
    _G.__GakuranActiveAutoRTarget = nil
    Runtime.status = reason or "ready"
    ReleaseR()
end

local function AcknowledgeR(source)
    local attempt = Runtime.activeAttempt
    if not attempt or not Runtime.rInFlight then
        return
    end

    if attempt.track and attempt.track.dispatchToken == attempt.token then
        attempt.track.dispatchToken = nil
        attempt.track.attempted = true
        attempt.track.resolution = "R accepted: " .. tostring(source)
    end

    AutoR:Record("acknowledged: " .. tostring(source), attempt.candidate)
    Runtime.acknowledged = Runtime.acknowledged + 1
    if attempt.priorityFromDefense then
        Runtime.priorityAcknowledged = Runtime.priorityAcknowledged + 1
    elseif attempt.pendingDefense then
        -- This is the behavior the v5.7 counters exposed as missing:
        -- proactive R succeeded, so the parallel F/Dodge must NOT also happen.
        Runtime.defenseSuppressedByR = Runtime.defenseSuppressedByR + 1
        attempt.pendingDefense = nil
    end

    local acknowledgedAt = os.clock()
    Runtime.lastSuccessAt = acknowledgedAt
    Runtime.lastLocalCriticalAt = acknowledgedAt

    -- Restart the LOCAL cooldown clock after every confirmed R, even if the
    -- replicated M2Cooldown flag was already stuck true before this activation.
    -- This prevents stale-flag recovery from allowing repeated R spam.
    Runtime.cooldownStartedAt = acknowledgedAt
    Runtime.cooldownStyle =
        CanonicalStyle(GetCharacterStyle(LocalPlayer.Character))
    Runtime.cooldownDuration =
        AutoR:GetStyleCooldownSeconds(LocalPlayer.Character)
    Runtime.cooldownSeen = LocalPlayer.Character
        and LocalPlayer.Character:GetAttribute("M2Cooldown") == true
        or Runtime.cooldownSeen
    Runtime.cooldownAttributeObserved =
        Runtime.cooldownSeen
        or Runtime.cooldownAttributeObserved

    Runtime.status = "R accepted"
    ClearAttempt("ready")
end

function AutoR:GetStyleCooldownSeconds(character)
    local style = CanonicalStyle(GetCharacterStyle(character))
    local styleCooldowns = self.Config.StyleCooldownSeconds or {}
    local learnedCooldowns =
        self.Config.LearnedStyleCooldownSeconds or {}
    local duration = tonumber(learnedCooldowns[style])
        or tonumber(styleCooldowns[style])
        or tonumber(self.Config.CooldownSeconds)
        or 7.00

    return math.max(0.05, duration)
end

local function BeginLocalHeavyCooldown(character, source)
    if not character then
        return false
    end

    local now = os.clock()
    if now - Runtime.lastLocalCriticalAt < 0.25 then
        return false
    end

    local profile = GetAutoRStyleProfile(character)
    local replicatedCooldown =
        character:GetAttribute("M2Cooldown") == true

    Runtime.lastLocalCriticalAt = now
    Runtime.cooldownStartedAt = now
    Runtime.cooldownStyle = profile.style
    Runtime.cooldownDuration =
        AutoR:GetStyleCooldownSeconds(character)
    Runtime.cooldownSeen = replicatedCooldown
    Runtime.cooldownAttributeObserved = replicatedCooldown
    Runtime.heavyReadyInitialized = true
    Runtime.heavyCooldownWasBlocking = true
    Runtime.status = tostring(source or "manual R") .. " cooldown"
    return true
end

function AutoR:NotifyHeavyReady(message, force)
    local toggleEnabled =
        not self.HeavyReadyToggle
        or not self.HeavyReadyToggle.Get
        or self.HeavyReadyToggle.Get()

    if not force and not toggleEnabled then
        return false
    end

    local now = os.clock()
    if not force
        and now - Runtime.lastHeavyReadyNotifiedAt < 0.75 then
        return false
    end

    Runtime.lastHeavyReadyNotifiedAt = now
    Runtime.heavyNotifications = Runtime.heavyNotifications + 1

    local ok = pcall(function()
        UI_Library:Notify(
            "Heavy Ready",
            tostring(message or "R / heavy is ready")
        )
    end)

    return ok
end

local function GetCooldownAge(now)
    if not Runtime.cooldownStartedAt then
        return 0
    end
    return math.max(0, now - Runtime.cooldownStartedAt)
end

local function IsCooldownBlocking(character, now)
    local age = GetCooldownAge(now)
    local cooldownDuration =
        Runtime.cooldownDuration
        or AutoR:GetStyleCooldownSeconds(character)
    local staleAfter = cooldownDuration + AutoR.Config.CooldownGraceSeconds

    -- The game does not always replicate M2Cooldown. Keep the confirmed local
    -- cooldown authoritative for its known duration instead of deleting it on
    -- the next heartbeat and repeatedly stealing F/Dodge moments with R.
    if Runtime.cooldownStartedAt ~= nil and age < cooldownDuration then
        return true, string.format(
            "local R cooldown %.2f/%.2fs",
            age,
            cooldownDuration
        )
    end

    if not character or character:GetAttribute("M2Cooldown") ~= true then
        if Runtime.cooldownStartedAt ~= nil and age >= cooldownDuration then
            Runtime.cooldownStartedAt = nil
            Runtime.cooldownDuration = nil
            Runtime.cooldownStyle = nil
        end
        return false, "cooldown clear"
    end

    if not AutoR.Config.AllowStaleCooldown then
        return true, "M2 cooldown (server)"
    end

    -- If we just attached while already on cooldown, ResetTracking starts the
    -- timer at load/character change. That is intentionally conservative.
    if Runtime.cooldownStartedAt == nil or age < staleAfter then
        return true, string.format("M2 cooldown %.2f/%.2fs", age, staleAfter)
    end

    -- Important: do NOT SetAttribute(false). We merely stop trusting a replicated
    -- flag that has remained true longer than the expected cooldown.
    return false, "stale M2 cooldown ignored"
end

local function IsHardBlocked(character, humanoid, now)
    if not character or not humanoid or humanoid.Health <= 0 then
        return true, "no live character"
    end

    -- Only hard, reliable gates. Do not use CombatAttacking, CantAnything,
    -- Stunned, ParryAttackLockout, or BlockAttackLockout here because live
    -- testing showed those can outlive the actual input restriction.
    local cooldownBlocked, cooldownReason = IsCooldownBlocking(character, now)
    if cooldownBlocked then
        return true, cooldownReason
    end
    if AttrTrue(character, "GuardBroken") then
        return true, "GuardBroken"
    end
    if AttrTrue(character, "Ragdoll") then
        return true, "Ragdoll"
    end
    if AttrTrue(character, "Blocking") then
        return true, "Blocking"
    end
    if character:GetAttribute("Grappling") == true then
        return true, "Grappling"
    end
    if character:GetAttribute("Equip") == false then
        return true, "unequipped"
    end
    if character:GetAttribute("Greenzone") == true
        or character:GetAttribute("RpCombatLocked") == true
    then
        return true, "combat disabled"
    end

    return false, "ready"
end

local function IsRAvailable(character, humanoid, now, ignoreBlocking)
    local function Reject(reason)
        Runtime.lastBlockedReason = reason
        return false, reason
    end

    if Runtime.rInFlight then
        return Reject("R in flight")
    end

    if now - Runtime.lastAttemptAt < AutoR.Config.MinimumAttemptInterval then
        return Reject("attempt debounce")
    end

    local blocked, reason = IsHardBlocked(character, humanoid, now)
    if blocked then
        if not (ignoreBlocking and reason == "Blocking") then
            return Reject(reason)
        end
    end

    local focusOk, focused = pcall(isrbxactive)
    if focusOk and not focused then
        return Reject("Roblox not focused")
    end

    local heldOk, held = pcall(iskeypressed, AUTO_R_KEY)
    if heldOk and held then
        return Reject("R already held")
    end

    local cooldownReason = character:GetAttribute("M2Cooldown") == true
        and "stale M2 cooldown ignored"
        or "ready"

    Runtime.lastBlockedReason = nil
    if cooldownReason == "stale M2 cooldown ignored" then
        Runtime.staleCooldownReads = Runtime.staleCooldownReads + 1
    end
    return true, cooldownReason
end

local function CollectTargets(localRoot)
    if not localRoot then
        Runtime.targets = {}
        return
    end

    local candidates = {}
    -- The UI's R range is authoritative. The base CycleRange can still expand
    -- collection, but it can no longer silently make a larger R range ineffective.
    local collectionRange = math.max(
        tonumber(AutoR.Config.CycleRange) or 0,
        tonumber(AutoR.Config.HitRange) or 0
    )

    for _, player in ipairs(Players:GetPlayers()) do
        if player.UserId ~= LocalPlayer.UserId then
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")

            if root and humanoid and humanoid.Health > 0 then
                local distance = (root.Position - localRoot.Position).Magnitude
                if distance <= collectionRange then
                    candidates[#candidates + 1] = {
                        userId = player.UserId,
                        name = player.Name,
                        character = character,
                        characterAddress = character.Address,
                        root = root,
                        humanoid = humanoid,
                        distance = distance,
                    }
                end
            end
        end
    end

    table.sort(candidates, function(a, b)
        return a.distance < b.distance
    end)

    local limited = {}
    local count = math.min(#candidates, AutoR.Config.MaxTargets)
    for index = 1, count do
        limited[index] = candidates[index]
    end

    Runtime.targets = limited
end

local function GetTrackKey(target, animation)
    return tostring(target.userId)
        .. ":" .. tostring(target.characterAddress)
        .. ":" .. tostring(animation.Address or animation.AnimationId)
        .. ":" .. tostring(animation.AnimationId)
end

local function BeginOrUpdateTrack(target, animation, now)
    local key = GetTrackKey(target, animation)
    local position = tonumber(animation.TimePosition)
    local speed = tonumber(animation.Speed)

    -- Do not turn missing/stopped observations into an apparent fresh attack.
    if (AutoR.Config.StrictPlaybackState and (animation.IsPlaying == 0 or animation.IsPlaying == false))
        or animation._GakuranTimeObserved == false
        or not position or not speed
        or position ~= position or speed ~= speed
        or position == math.huge or speed == math.huge
        or position == -math.huge or speed == -math.huge then
        return nil
    end

    if speed <= 0.01
        or position < 0
        or position > AutoR.Config.MaxTrackPosition
    then
        return nil
    end

    local state = Runtime.tracks[key]

    if not state then
        local observedElapsed = math.max(
            AutoR.Config.DetectionLatency,
            position / speed
        )

        state = {
            startedAt = now - observedElapsed,
            playbackSpeed = speed,
            lastPosition = position,
            lastSeenAt = now,
            attempted = false,
            dispatchToken = nil,
            attempts = 0,
            nextRetryAt = 0,
            blockingSince = nil,
            resolution = nil,
        }

        Runtime.tracks[key] = state
        Runtime.detected = Runtime.detected + 1

    elseif position + 0.01 < state.lastPosition
        or now - state.lastSeenAt > 0.12
    then
        -- AnimationTrack object reused for a later swing.
        state.startedAt = now - (position / speed)
        state.attempted = false
        state.dispatchToken = nil
        state.attempts = 0
        state.nextRetryAt = 0
        state.blockingSince = nil
        state.resolution = nil
    end

    state.lastPosition = position
    state.lastSeenAt = now
    state.playbackSpeed = speed

    return state, key
end

local function IsAttackFacingUs(localRoot, attackerRoot)
    if not AutoR.Config.RequireAttackerFacing then
        return true
    end

    local towardUs = FlatUnit(localRoot.Position - attackerRoot.Position)
    local attackerForward = FlatUnit(attackerRoot.CFrame.LookVector)

    if not towardUs or not attackerForward then
        return true
    end

    return attackerForward:Dot(towardUs) >= AutoR.Config.AttackerFacingDot
end

-- Auto R must not trigger on known non-attacking/ambiguous counter poses.
-- Ordinary attacks and the base auto-parry keep their existing behavior.
local function IsAutoRIncomingAttack(animationId, attackConfig)
    if not attackConfig or IsWingChunRAnimation(animationId) then return false end
    local id = NumericAnimationId(animationId)
    if id == "104182477186843" or id == "125237241325107" then return false end
    if attackConfig.Counter == true then return false end
    local style = tostring(attackConfig.Style or "")
    local name = tostring(attackConfig.DisplayName or "")
    if (style == "WingChun" or style == "WingChunAnims") and name == "M2" then
        return false
    end
    return true
end

local function EvaluateTarget(target, localRoot, now, styleProfile)
    local character = target.character
    local attackerRoot = target.root
    local attackerHumanoid = target.humanoid

    if not character
        or not attackerRoot
        or not attackerHumanoid
        or attackerHumanoid.Health <= 0
    then
        return nil
    end

    local distance = (attackerRoot.Position - localRoot.Position).Magnitude
    if distance > AutoR.Config.HitRange then
        return nil
    end

    if not IsAttackFacingUs(localRoot, attackerRoot) then
        return nil
    end

    -- AP, Snap Lock, ESP and Auto-R share snapshots for at most 25 ms.
    -- Directly updating the tracker here used
    -- to duplicate the most expensive scan up to six times every 25 ms, which
    -- could stall Matcha's UI and delay Wing Chun animation discovery.
    local activeAnimations = GetFrameAnimations(character)
    if not activeAnimations or #activeAnimations == 0 then
        return nil
    end

    local best = nil

    for _, animation in ipairs(activeAnimations) do
        local animationId = animation.AnimationId and tostring(animation.AnimationId) or nil
        local attackConfig = animationId and GameConfig[animationId] or nil

        -- Secondary safety filter. The shared GameConfig entry is already removed
        -- above so base parry/dodge also ignore enemy Wing Chun M2; keep this check
        -- in case another module restores/rebuilds GameConfig later at runtime.
        if IsAutoRIncomingAttack(animationId, attackConfig)
            and GakuranExtraUI.WithinTrelloReach(distance, character, attackConfig) then
            local state, attackKey = BeginOrUpdateTrack(target, animation, now)

            if state
                and not state.attempted
                and not state.dispatchToken
                and state.attempts < AutoR.Config.MaxAttemptsPerAttack
                and now >= state.nextRetryAt
            then
                local impactAt = CalculateParryTiming(
                    attackConfig,
                    state.startedAt,
                    character,
                    state.playbackSpeed
                )

                if impactAt then
                    local triggerAt =
                        impactAt
                        - (
                            styleProfile
                            and styleProfile.leadSeconds
                            or AutoR.Config.GenericLeadSeconds
                        )

                    local cutoffAt =
                        impactAt
                        - (
                            styleProfile
                            and styleProfile.lateCutoff
                            or AutoR.Config.GenericLateCutoff
                        )
                    local activeCutoffAt = cutoffAt

                    -- Do not alter the normal/first-use timing. Only if this exact
                    -- attack already hit the Blocking gate may it remain eligible
                    -- briefly after the normal cutoff while the base block settles.
                    if state.blockingSince then
                        activeCutoffAt = math.max(
                            activeCutoffAt,
                            impactAt + AutoR.Config.BlockingRecoveryPostImpact
                        )
                    end

                    if now >= triggerAt and now <= activeCutoffAt then
                        local candidate = {
                            state = state,
                            attackKey = attackKey,
                            impactAt = impactAt,
                            distance = distance,
                            attacker = target.name,
                            move = attackConfig.DisplayName or animationId,
                            targetCharacter = character,
                            targetHumanoid = attackerHumanoid,
                            styleProfile = styleProfile,
                            animationId = animationId,
                            animation = animation,
                            targetRoot = attackerRoot,
                            cutoffAt = activeCutoffAt,
                        }

                        if not best or candidate.impactAt < best.impactAt then
                            best = candidate
                        end
                    elseif now > cutoffAt then
                        -- This attack is now too late for R. Do not mark it as an
                        -- R failure; simply leave it to the original auto-parry.
                        state.attempted = true
                        state.resolution = "too late for R; base parry owns it"
                    end
                end
            end
        end
    end

    return best
end

local function DispatchR(character, humanoid, candidate, now)
    local targetHumanoid = candidate and candidate.targetHumanoid
    local targetCharacter = candidate and candidate.targetCharacter

    if not targetCharacter
        or not targetCharacter.Parent
        or not targetHumanoid
        or targetHumanoid.Health <= 0
    then
        if candidate and candidate.state then
            candidate.state.attempted = true
            candidate.state.resolution = "target died before R"
        end

        Runtime.status = "target died before R"
        return false
    end

    local state = candidate.state
    local recoveryMode = false

    local available, reason = IsRAvailable(character, humanoid, now, false)

    if not available and reason == "Blocking" then
        state.blockingSince = state.blockingSince or now
        local blockedFor = now - state.blockingSince

        if blockedFor >= AutoR.Config.BlockingRecoveryDelay then
            -- Manual testing showed rapid R spam can be accepted while/just as
            -- base Blocking clears. Bypass ONLY this one gate after a short wait.
            -- Cooldown, ragdoll, equip, grapple, focus, etc. still block normally.
            available, reason = IsRAvailable(character, humanoid, now, true)
            recoveryMode = available == true
        end
    elseif available then
        -- Normal path is exactly the v5.3 first-use path.
        state.blockingSince = nil
    end

    if not available then
        state.nextRetryAt = now + AutoR.Config.RetryInterval
        state.resolution = "R unavailable: " .. tostring(reason)
        Runtime.status = tostring(reason)
        return false
    end

    Runtime.rToken = Runtime.rToken + 1
    local token = Runtime.rToken

    candidate.state.attempts = candidate.state.attempts + 1
    candidate.state.dispatchToken = token
    candidate.state.nextRetryAt = now + AutoR.Config.RetryInterval
    candidate.state.resolution = "R sent; awaiting acknowledgement"

    Runtime.rInFlight = true
    Runtime.lastAttemptAt = now
    Runtime.activeAttempt = {
        token = token,
        sentAt = now,
        track = candidate.state,
        candidate = candidate,
        recoveryMode = recoveryMode,
        cooldownWasActiveAtStart = character:GetAttribute("M2Cooldown") == true,
    }
    _G.__GakuranActiveAutoRTarget = targetCharacter

    AutoR:Record("dispatch", candidate)
    Runtime.dispatched = Runtime.dispatched + 1
    Runtime.status = recoveryMode and "R blocking-recovery burst" or "R burst sent"

    -- Fire several discrete taps instead of one long hold. The game can reject
    -- an individual synthetic input depending on the exact combat frame, while
    -- a short burst behaves much closer to the user's successful manual spam.
    -- This runs in its own task so Auto-R detection and the original F parry loop
    -- are never blocked.
    local burstTapCount = recoveryMode
        and AutoR.Config.BlockingRecoveryTaps
        or (
            candidate.styleProfile
            and candidate.styleProfile.burstTaps
            or AutoR.Config.GenericBurstTaps
        )

    task.spawn(function()
        for tapIndex = 1, burstTapCount do
            local attempt = Runtime.activeAttempt
            if not Runtime.rInFlight
                or not attempt
                or attempt.token ~= token
            then
                break
            end

            local liveTargetHumanoid =
                attempt.candidate and attempt.candidate.targetHumanoid

            local liveTargetCharacter =
                attempt.candidate and attempt.candidate.targetCharacter

            if not liveTargetCharacter
                or not liveTargetCharacter.Parent
                or not liveTargetHumanoid
                or liveTargetHumanoid.Health <= 0
            then
                if attempt.track then
                    attempt.track.attempted = true
                    attempt.track.dispatchToken = nil
                    attempt.track.resolution = "target died during R"
                end

                Runtime.activeAttempt = nil
                Runtime.rInFlight = false
                _G.__GakuranActiveAutoRTarget = nil
                Runtime.status = "target died during R"
                ReleaseR()
                break
            end

            local liveCharacter = LocalPlayer and LocalPlayer.Character
            local sameCharacter = liveCharacter and character
                and liveCharacter.Address == character.Address
            local liveHumanoid = liveCharacter and liveCharacter:FindFirstChild("Humanoid")
            if sameCharacter and liveHumanoid and liveHumanoid.Health > 0
                and liveCharacter:GetAttribute("M2Cooldown") == true
                and not attempt.cooldownWasActiveAtStart then
                AcknowledgeR("cooldown during burst")
                break
            end
            local blocked, blockedReason = IsHardBlocked(liveCharacter, liveHumanoid, os.clock())
            local cutoffExpired = attempt.candidate.cutoffAt and os.clock() > attempt.candidate.cutoffAt
            local observedTooLongAgo = os.clock() - (attempt.track.lastSeenAt or 0) > 0.12
            local focusOk, focused = pcall(isrbxactive)
            if not sameCharacter or cutoffExpired or observedTooLongAgo
                or (focusOk and not focused)
                or (blocked and not (recoveryMode and blockedReason == "Blocking")) then
                AutoR:Record("burst stopped: " .. tostring(blockedReason or "expired attack"), attempt.candidate)
                ClearAttempt("R burst ended")
                break
            end
            local pressed, pressError = pcall(keypress, AUTO_R_KEY)
            if not pressed then
                Runtime.status = "R tap failed: " .. tostring(pressError)
                break
            end

            Runtime.keyHeld = true
            Runtime.physicalRTaps = Runtime.physicalRTaps + 1

            task.wait(AutoR.Config.RBurstTapHold)
            ReleaseR()

            -- Acknowledgement can arrive while the key is being held/released.
            attempt = Runtime.activeAttempt
            if not Runtime.rInFlight
                or not attempt
                or attempt.token ~= token
            then
                break
            end

            if tapIndex < burstTapCount then
                task.wait(AutoR.Config.RBurstGap)
            end
        end
    end)

    GakuranDelay(AutoR.Config.AcknowledgementTimeout, function()
        local attempt = Runtime.activeAttempt
        if not attempt or attempt.token ~= token then
            return
        end

        AutoR:Record("not acknowledged", attempt.candidate)
        Runtime.timedOut = Runtime.timedOut + 1

        if attempt.pendingDefense then
            local defense = attempt.pendingDefense
            attempt.pendingDefense = nil
            Runtime.defenseReplayedBehindR = Runtime.defenseReplayedBehindR + 1
            ReplayDefenseInput(defense)
        end

        if attempt.track and attempt.track.dispatchToken == token then
            attempt.track.dispatchToken = nil
            attempt.track.resolution = "R not acknowledged"
            -- Do not consume the attack unless the bounded attempt count is done.
            if attempt.track.attempts >= AutoR.Config.MaxAttemptsPerAttack then
                attempt.track.attempted = true
            else
                attempt.track.nextRetryAt = os.clock() + AutoR.Config.RetryInterval
            end
        end

        Runtime.activeAttempt = nil
        Runtime.rInFlight = false
        _G.__GakuranActiveAutoRTarget = nil
        Runtime.status = "R not acknowledged"
        ReleaseR()
    end)

    return true
end

-- v7.2.4 merge: no defense-priority hook.
-- Original 7.2.4 keeps full ownership of F/Q; Auto-R only presses R.

local function CleanupTracks(now)
    if now < Runtime.nextCleanupAt then
        return
    end

    Runtime.nextCleanupAt = now + 0.50

    for key, state in pairs(Runtime.tracks) do
        if now - state.lastSeenAt > 0.70 then
            Runtime.tracks[key] = nil
        end
    end
end

function AutoR:SetEnabled(enabled, fromUi)
    local value = enabled == true

    if not fromUi
        and self.Toggle
        and self.Toggle.Get
        and self.Toggle:Get() ~= value
    then
        self.Toggle:Set(value)
        return
    end

    self.Enabled = value

    if not value then
        Runtime.rToken = Runtime.rToken + 1
        Runtime.rInFlight = false
        Runtime.activeAttempt = nil
        _G.__GakuranActiveAutoRTarget = nil
        Runtime.tracks = {}
        Runtime.targets = {}
        ReleaseR()
        Runtime.status = "disabled"
    else
        Runtime.nextLoopAt = 0
        Runtime.status = "ready"
    end
end

function AutoR:ResetTracking()
    Runtime.rToken = Runtime.rToken + 1
    Runtime.rInFlight = false
    Runtime.activeAttempt = nil
    _G.__GakuranActiveAutoRTarget = nil
    Runtime.tracks = {}
    Runtime.targets = {}
    Runtime.nextTargetRefreshAt = 0
    Runtime.nextScanAt = 0
    Runtime.nextLoopAt = 0
    Runtime.cooldownSeen = LocalPlayer.Character
        and LocalPlayer.Character:GetAttribute("M2Cooldown") == true
        or false
    Runtime.observedLocalStyle =
        CanonicalStyle(GetCharacterStyle(LocalPlayer.Character))
    Runtime.cooldownStartedAt = Runtime.cooldownSeen and os.clock() or nil
    Runtime.cooldownStyle = Runtime.cooldownSeen
        and CanonicalStyle(GetCharacterStyle(LocalPlayer.Character))
        or nil
    Runtime.cooldownDuration = Runtime.cooldownSeen
        and self:GetStyleCooldownSeconds(LocalPlayer.Character)
        or nil
    Runtime.cooldownAttributeObserved = Runtime.cooldownSeen
    Runtime.heavyReadyInitialized = false
    Runtime.heavyCooldownWasBlocking = Runtime.cooldownSeen
    Runtime.lastLocalCriticalAt = -math.huge
    Runtime.lastBlockedReason = nil
    ReleaseR()
    Runtime.status = self.Enabled and "ready" or "disabled"
end

function AutoR:GetRuntimeState()
    return {
        version = self.Version,
        enabled = self.Enabled,
        status = Runtime.status,
        activeStyle = Runtime.activeStyle,
        localCooldownStyle = Runtime.observedLocalStyle,
        styleProfile = Runtime.styleProfile,
        targets = #Runtime.targets,
        detected = Runtime.detected,
        dispatched = Runtime.dispatched,
        physicalRTaps = Runtime.physicalRTaps,
        acknowledged = Runtime.acknowledged,
        timedOut = Runtime.timedOut,
        priorityInputSeen = Runtime.priorityInputSeen,
        priorityFSeen = Runtime.priorityFSeen,
        priorityDodgeSeen = Runtime.priorityDodgeSeen,
        priorityAttempts = Runtime.priorityAttempts,
        priorityAcknowledged = Runtime.priorityAcknowledged,
        priorityFallbacks = Runtime.priorityFallbacks,
        priorityDodgeKey = Runtime.priorityDodgeKey,
        priorityLiveCooldownPassThrough = Runtime.priorityLiveCooldownPassThrough,
        defenseQueuedBehindR = Runtime.defenseQueuedBehindR,
        defenseSuppressedByR = Runtime.defenseSuppressedByR,
        defenseReplayedBehindR = Runtime.defenseReplayedBehindR,
        watchdogActive = Runtime.watchdogActive,
        watchdogResets = Runtime.watchdogResets,
        rInFlight = Runtime.rInFlight,
        cooldownAge = GetCooldownAge(os.clock()),
        cooldownStyleSeconds = Runtime.cooldownDuration
            or self:GetStyleCooldownSeconds(LocalPlayer.Character),
        cooldownFallbackAfter = (
            Runtime.cooldownDuration
            or self:GetStyleCooldownSeconds(LocalPlayer.Character)
        ) + AutoR.Config.CooldownGraceSeconds,
        cooldownAttributeObserved = Runtime.cooldownAttributeObserved,
        heavyNotifications = Runtime.heavyNotifications,
        lastLocalCriticalAge = os.clock() - Runtime.lastLocalCriticalAt,
        staleCooldownReads = Runtime.staleCooldownReads,
        lastBlockedReason = Runtime.lastBlockedReason,
        ignoredEnemyWingChunM2Entries = (function()
            local count = 0
            for _ in pairs(IgnoredEnemyWingChunM2Configs) do
                count = count + 1
            end
            return count
        end)(),
        collectionRange = math.max(
            tonumber(AutoR.Config.CycleRange) or 0,
            tonumber(AutoR.Config.HitRange) or 0
        ),
        m2Cooldown = LocalPlayer.Character
            and LocalPlayer.Character:GetAttribute("M2Cooldown")
            or nil,
    }
end

function AutoR:Stop()
    self.Enabled = false
    Runtime.watchdogActive = false
    Runtime.rToken = Runtime.rToken + 1
    Runtime.rInFlight = false
    Runtime.activeAttempt = nil
    _G.__GakuranActiveAutoRTarget = nil
    ReleaseR()

    if Runtime.connection then
        Runtime.connection:Disconnect()
        Runtime.connection = nil
    end

    if Runtime.localAnimationConnection then
        Runtime.localAnimationConnection:Disconnect()
        Runtime.localAnimationConnection = nil
    end

    Runtime.targets = {}
    Runtime.tracks = {}
    Runtime.status = "unloaded"

    if rawget(_G, "__GakuranDefensePriorityInput") ~= nil then
        _G.__GakuranDefensePriorityInput = nil
    end

    if rawget(_G, "__GakuranAutoR") == self then
        _G.__GakuranAutoR = nil
    end
end

-- Minimal UI: only the settings that materially affect R.
local AutoR_Tab = UI_Window:Tab("Auto R", "shield")
AutoR_Tab._tab.displayName = "AUTO R"
AutoR_Tab._tab.description = "Critical response"
local AutoR_Main = AutoR_Tab:Section(
    "Universal Auto-R",
    "Left",
    "All styles; Wing Chun + Ali tuned"
)
local AutoR_Status = AutoR_Tab:Section("Status", "Right")

AutoR.Toggle = AutoR_Main:Toggle("Auto R", false, function(on)
    AutoR:SetEnabled(on, true)
end)

AutoR.HeavyReadyToggle =
    AutoR_Main:Toggle("Heavy Ready alert", true)

AutoR.RecoverStaleToggle = AutoR_Main:Toggle("Recover stale cooldown flag", false, function(on)
    AutoR.Config.AllowStaleCooldown = on == true
end)
AutoR_Main:Label("Server cooldown remains authoritative by default. Recovery is only for a verified stuck flag.")
AutoR.StrictPlaybackToggle = AutoR_Main:Toggle("Strict playback flag (experimental)", false, function(on)
    AutoR.Config.StrictPlaybackState = on == true
end)
AutoR_Main:Label("Leave this off unless the current playback byte has been verified; invalid reads can look stopped.")
AutoR_Status:Button("Copy R trace", function()
    if type(setclipboard) == "function" then
        setclipboard("Gakuran Auto R v7.10.61; bounded attempt trace\n" .. table.concat(AutoR.Trace, "\n"))
        print("[Auto R] copied " .. tostring(#AutoR.Trace) .. " attempts/events")
    end
end)
AutoR_Main:Label("Alert and Auto R share one style-aware cooldown manager.")
AutoR_Main:Label("R works on every style. Wing Chun + Ali use the focus profile.")
AutoR_Main:Button("Test Heavy Ready alert", function()
    AutoR:NotifyHeavyReady("Test notification - alert is working", true)
end)

AutoR.RangeSlider = AutoR_Main:Slider(
    "R range",
    AutoR.Config.HitRange,
    0.5,
    4,
    15,
    " studs",
    function(value)
        AutoR.Config.HitRange = value
    end
)

AutoR.EarlyLeadSlider = AutoR_Main:Slider(
    "R early lead",
    AutoR.Config.RLeadSeconds,
    0.01,
    0.15,
    0.40,
    "s",
    function(value)
        AutoR.Config.RLeadSeconds = value
        AutoR.Config.WingChunLeadSeconds = value
        AutoR.Config.AliLeadSeconds = value
    end
)

AutoR.FallbackSlider = AutoR_Main:Slider(
    "Base R fallback",
    AutoR.Config.CooldownSeconds,
    0.05,
    6.0,
    14.0,
    "s",
    function(value)
        AutoR.Config.CooldownSeconds = value
    end
)

AutoR.SettingsControls = {
    Enabled = AutoR.Toggle,
    HeavyReadyAlert = AutoR.HeavyReadyToggle,
    AllowStaleCooldown = AutoR.RecoverStaleToggle,
    StrictPlaybackState = AutoR.StrictPlaybackToggle,
    HitRange = AutoR.RangeSlider,
    RLeadSeconds = AutoR.EarlyLeadSlider,
    CooldownSeconds = AutoR.FallbackSlider,
}

AutoR_Status:Button("Print Auto-R status", function()
    local state = AutoR:GetRuntimeState()
    print(
        "[Gakuran Universal Auto-R]",
        "status=" .. tostring(state.status),
        "style/profile="
            .. tostring(state.activeStyle)
            .. "/"
            .. tostring(state.styleProfile),
        "targets=" .. tostring(state.targets),
        "detected=" .. tostring(state.detected),
        "R bursts/taps/ack/timeout="
            .. tostring(state.dispatched)
            .. "/"
            .. tostring(state.physicalRTaps)
            .. "/"
            .. tostring(state.acknowledged)
            .. "/"
            .. tostring(state.timedOut),
        "M2Cooldown=" .. tostring(state.m2Cooldown),
        "rInFlight=" .. tostring(state.rInFlight),
        "watchdog="
            .. (state.watchdogActive and "active" or "stopped")
            .. " resets="
            .. tostring(state.watchdogResets),
        "cooldownAge=" .. string.format("%.2f/%.2f", state.cooldownAge, state.cooldownFallbackAfter),
        "RRange/collect=" .. string.format("%.1f/%.1f", AutoR.Config.HitRange, state.collectionRange),
        "lastBlocked=" .. tostring(state.lastBlockedReason),
        "ignoredEnemyWingChunM2="
            .. tostring(state.ignoredEnemyWingChunM2Entries),
        "priority seen F/Dodge="
            .. tostring(state.priorityInputSeen)
            .. " "
            .. tostring(state.priorityFSeen)
            .. "/"
            .. tostring(state.priorityDodgeSeen),
        "priority R ack/fallback="
            .. tostring(state.priorityAttempts)
            .. "/"
            .. tostring(state.priorityAcknowledged)
            .. "/"
            .. tostring(state.priorityFallbacks),
        "liveCooldown passThrough="
            .. tostring(state.priorityLiveCooldownPassThrough),
        "activeR defense hold="
            .. tostring(state.defenseQueuedBehindR)
            .. "/"
            .. tostring(state.defenseSuppressedByR)
            .. "/"
            .. tostring(state.defenseReplayedBehindR)
            .. " queued/suppressed/replayed",
        "dodgeKey=" .. tostring(state.priorityDodgeKey)
    )
end)

-- Event-driven heavy detection. It acknowledges Auto-R and also starts the
-- fallback cooldown clock for a manually pressed R when M2Cooldown is absent.
if LocalTracker and LocalTracker.AnimationAdded then
    Runtime.localAnimationConnection = LocalTracker.AnimationAdded:Connect(function(animation)
        local character =
            LocalPlayer and LocalPlayer.Character

        if not IsLikelyCriticalRAnimation(animation, character) then
            return
        end

        local profile =
            GetAutoRStyleProfile(character)

        if Runtime.rInFlight then
            AcknowledgeR(
                "critical animation ("
                    .. tostring(profile.style)
                    .. ")"
            )
        else
            BeginLocalHeavyCooldown(
                character,
                "manual " .. tostring(profile.style) .. " R"
            )
        end
    end)
end

Runtime.connection = RunService.Heartbeat:Connect(function()
    local now = os.clock()

    -- Heartbeat can run far above the rate Auto-R needs. Throttling before any
    -- instance lookup keeps the UI responsive on high-FPS clients and leaves
    -- the base AP render loop with most of the frame budget.
    if now < Runtime.nextLoopAt then
        return
    end

    Runtime.nextLoopAt = now + (
        AutoR.Enabled
            and AutoR.Config.ActiveTickInterval
            or AutoR.Config.IdleTickInterval
    )

    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    -- Integrated stability watchdog. Respawn, death, or unequipping can destroy
    -- the character while a delayed acknowledgement/fallback still owns R. Clear
    -- that stale attempt once per invalid-character episode so no key or queued
    -- defense remains wedged after the character becomes usable again.
    if now >= Runtime.nextWatchdogAt then
        Runtime.nextWatchdogAt = now + 0.25
        local invalid = not character
            or not root
            or not humanoid
            or humanoid.Health <= 0
            or character:GetAttribute("Equip") == false

        if invalid and Runtime.rInFlight and not Runtime.watchdogInvalidEpisode then
            Runtime.watchdogInvalidEpisode = true
            Runtime.watchdogResets = Runtime.watchdogResets + 1
            AutoR:ResetTracking()
            pcall(keyrelease, AUTO_R_KEY)
            Runtime.status = "watchdog cleared stale R state"
        elseif Runtime.rInFlight
            and now - Runtime.lastAttemptAt
                > AutoR.Config.AcknowledgementTimeout + 0.12
        then
            Runtime.watchdogResets = Runtime.watchdogResets + 1
            AutoR:ResetTracking()
            pcall(keyrelease, AUTO_R_KEY)
            Runtime.status = "watchdog cleared expired R attempt"
        elseif not invalid then
            Runtime.watchdogInvalidEpisode = false
        end
    end

    local characterAddress = character and character.Address or nil
    if characterAddress ~= Runtime.localCharacterAddress then
        Runtime.localCharacterAddress = characterAddress
        AutoR:ResetTracking()
    end

    -- Cooldown edge is the second acknowledgement path and also starts the
    -- read-only stale-cooldown timer.
    local onCooldown = character and character:GetAttribute("M2Cooldown") == true or false
    local wasOnCooldown = Runtime.cooldownSeen
    local currentLocalStyle =
        CanonicalStyle(GetCharacterStyle(character))

    if currentLocalStyle ~= Runtime.observedLocalStyle then
        Runtime.observedLocalStyle = currentLocalStyle

        -- A style swap while ready must not look like a cooldown completion.
        -- The next activation immediately resolves through the new style key;
        -- an in-progress cooldown keeps the style/duration it started with.
        if not onCooldown and Runtime.cooldownStartedAt == nil then
            Runtime.cooldownStyle = nil
            Runtime.cooldownDuration = nil
        end

        Runtime.heavyReadyInitialized = false
        Runtime.heavyCooldownWasBlocking =
            onCooldown or Runtime.cooldownStartedAt ~= nil
    end

    if onCooldown and (not wasOnCooldown or Runtime.cooldownStartedAt == nil) then
        Runtime.cooldownStartedAt = now
        Runtime.cooldownStyle =
            CanonicalStyle(GetCharacterStyle(character))
        Runtime.cooldownDuration =
            AutoR:GetStyleCooldownSeconds(character)
        Runtime.cooldownAttributeObserved = true
    elseif wasOnCooldown
        and not onCooldown
        and Runtime.cooldownAttributeObserved then

        -- The game's own M2 module treats this edge as ready. Trust it because
        -- it already includes style, height/attack-speed, ping, and reductions.
        local measuredCooldown = GetCooldownAge(now)
        local measuredStyle = Runtime.cooldownStyle
            or CanonicalStyle(GetCharacterStyle(character))

        if measuredStyle ~= ""
            and measuredCooldown >= 0.50
            and measuredCooldown <= 30.00 then

            AutoR.Config.LearnedStyleCooldownSeconds[measuredStyle] =
                measuredCooldown
        end

        Runtime.cooldownStartedAt = nil
        Runtime.cooldownDuration = nil
        Runtime.cooldownStyle = nil
        Runtime.cooldownAttributeObserved = false
    end

    if Runtime.rInFlight
        and Runtime.activeAttempt
        and onCooldown
        and not wasOnCooldown
        and not Runtime.activeAttempt.cooldownWasActiveAtStart
    then
        AcknowledgeR("M2 cooldown")
    end

    Runtime.cooldownSeen = onCooldown

    -- Notify from the same authoritative state Auto R uses: the live replicated
    -- edge when observed, otherwise the style-specific local fallback.
    local heavyCooldownBlocking = IsCooldownBlocking(character, now)
    local heavyCharacterValid =
        character
        and character.Parent
        and root
        and root.Parent
        and humanoid
        and humanoid.Health > 0

    if not heavyCharacterValid then
        Runtime.heavyReadyInitialized = false
        Runtime.heavyCooldownWasBlocking = false
    elseif not Runtime.heavyReadyInitialized then
        -- Establish the current state silently on load/respawn. This prevents a
        -- fake ready alert when there was no observed cooldown -> ready edge.
        Runtime.heavyReadyInitialized = true
        Runtime.heavyCooldownWasBlocking = heavyCooldownBlocking
    else
        if Runtime.heavyCooldownWasBlocking
            and not heavyCooldownBlocking then

            local styleName =
                tostring(GetCharacterStyle(character) or "Current style")

            if CanonicalStyle(styleName) == "wingchun" then
                styleName = "Wing Chun"
            end

            AutoR:NotifyHeavyReady(
                styleName .. " R / heavy is ready"
            )
        end

        Runtime.heavyCooldownWasBlocking = heavyCooldownBlocking
    end

    if not AutoR.Enabled then
        return
    end

    if not character or not root or not humanoid or humanoid.Health <= 0 then
        Runtime.status = "waiting for character"
        return
    end

    if character:GetAttribute("Equip") == false then
        Runtime.status = "waiting for equip"
        return
    end

    local styleProfile =
        GetAutoRStyleProfile(character)

    Runtime.activeStyle =
        styleProfile.style

    Runtime.styleProfile =
        styleProfile.name

    if now >= Runtime.nextTargetRefreshAt then
        Runtime.nextTargetRefreshAt = now + AutoR.Config.TargetRefreshInterval
        CollectTargets(root)
    end

    if now < Runtime.nextScanAt then
        return
    end
    Runtime.nextScanAt = now + AutoR.Config.ScanInterval

    local deadCachedTarget = false

    for index = 1, #Runtime.targets do
        local cached = Runtime.targets[index]
        local cachedCharacter = cached and cached.character
        local cachedHumanoid =
            cachedCharacter
            and cachedCharacter:FindFirstChildOfClass("Humanoid")

        if not cachedCharacter
            or not cachedCharacter.Parent
            or not cachedHumanoid
            or cachedHumanoid.Health <= 0
        then
            deadCachedTarget = true
            break
        end
    end

    if deadCachedTarget then
        CollectTargets(root)
        Runtime.nextTargetRefreshAt =
            now + AutoR.Config.TargetRefreshInterval
    end

    local best = nil

    for index = 1, #Runtime.targets do
        local candidate = EvaluateTarget(Runtime.targets[index], root, now, styleProfile)
        if candidate and (not best or candidate.impactAt < best.impactAt) then
            best = candidate
        end
    end

    if best then
        DispatchR(character, humanoid, best, now)
    end

    CleanupTracks(now)

    if not Runtime.rInFlight then
        local cooldownBlocked, cooldownReason = IsCooldownBlocking(character, now)
        if cooldownBlocked then
            Runtime.status = cooldownReason
        elseif character:GetAttribute("M2Cooldown") == true then
            Runtime.status = "ready (stale cooldown ignored)"
        else
            Runtime.status =
                styleProfile.focused
                and ("ready - " .. tostring(styleProfile.name))
                or "ready - generic critical"
        end
    end
end)

print(
    "[Gakuran AP Share] loaded v7.3.0 Auto-R addon "
        .. AutoR.Version
        .. " (all-style critical R; Wing Chun/Ali focus; health-safe targeting)"
)

end

local __autoROk, __autoRError =
    pcall(_G.__GakuranMinimalAutoRLoadAddon)

_G.__GakuranMinimalAutoRLoadAddon = nil

if not __autoROk then
    local __partialAutoR = rawget(_G, "__GakuranAutoR")

    if type(__partialAutoR) == "table"
        and type(__partialAutoR.Stop) == "function" then

        pcall(function()
            __partialAutoR:Stop()
        end)
    end

    warn(
        "[Gakuran AP Share] Auto-R addon failed; base v7.10.19 remains active: "
            .. tostring(__autoRError)
    )
end

function GakuranExtraUI.CreateOverview()
    local state = {running = true, syncing = false, proxies = {}, labelValues = {}}
    GakuranExtraUI.Overview = state
    local owner = rawget(_G, "__GakuranCombinedBaseLoaded")
    if type(owner) == "table" then
        owner.StopOverview = function() state.running = false end
    end

    local status = Overview_Tab:Section("STATUS", "Left", "Live combat state")
    local statusParry = status:Label("AUTO PARRY  --")
    local statusTarget = status:Label("TARGETS  --")
    local statusOffset = status:Label("PARRY OFFSET  --")
    local statusPing = status:Label("PING  --")

    local quick = Overview_Tab:Section("QUICK TOGGLES", "Right", "The same controls as Defense and Combat")
    local information = Overview_Tab:Section("KEY INFORMATION", "Left", "Session details")
    information:Label("Cycle target   X")
    information:Label("Menu toggle   Insert")
    local targetName = information:Label("CURRENT TARGET  --")
    local targetDistance = information:Label("TARGET DISTANCE  --")
    local currentFolder = information:Label("TARGET FOLDER  --")

    local function addToggle(label, original)
        if not original or not original.Get or not original.Set then return end
        local proxy = quick:Toggle(label, original:Get() == true, function(value)
            if not state.syncing then original:Set(value == true) end
        end)
        if proxy.item then proxy.item.noSave = true end
        state.proxies[#state.proxies + 1] = {proxy = proxy, original = original}
    end
    addToggle("Enable Auto Parry", AutoParryToggle)
    addToggle("Auto Dodge", AutoDodgeToggle)
    addToggle("Auto Target Nearest", AutoTargetNearest)
    addToggle("Multiple Targets", MultiTarget)
    addToggle("Snap Lock", GakuranExtraUI.SnapToggle)
    addToggle("Height Timing (experimental)", HeightToggle)
    addToggle("Ping Compensation", PingCompensateToggle)


    local function updateLabel(handle, value)
        if state.labelValues[handle] ~= value then
            state.labelValues[handle] = value
            handle:SetText(value)
        end
    end
    task.spawn(function()
        while state.running and rawget(_G, "__GakuranCombinedBaseLoaded") == owner do
            state.syncing = true
            for _, pair in ipairs(state.proxies) do
                local value = pair.original:Get()
                if pair.proxy:Get() ~= value then pair.proxy:Set(value) end
            end
            state.syncing = false

            updateLabel(statusParry, "AUTO PARRY  " .. (AutoParryToggle:Get() and "ENABLED" or "DISABLED"))
            updateLabel(statusTarget, "TARGETS  " .. tostring(#TargetCharacters))
            updateLabel(statusOffset, string.format("PARRY OFFSET  %+.0f ms", ParryOffset * 1000))
            local ping = tonumber(GetPingValue())
            updateLabel(statusPing, "PING  " .. (ping and string.format("%.0f ms", ping) or "--"))
            local target = TargetCharacters[1]
            updateLabel(targetName, "CURRENT TARGET  " .. (target and tostring(target.Name) or "None"))
            local myCharacter = LocalPlayer and LocalPlayer.Character
            local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")
            local theirRoot = target and target:FindFirstChild("HumanoidRootPart")
            local distance = myRoot and theirRoot and (myRoot.Position - theirRoot.Position).Magnitude
            updateLabel(targetDistance, "TARGET DISTANCE  " .. (distance and string.format("%.1f studs", distance) or "--"))
            updateLabel(currentFolder, "TARGET FOLDER  " .. tostring(SelectedFolder or "None"))
            task.wait(0.5)
        end
    end)
end
GakuranExtraUI.CreateOverview()


-- Load only after Auto R and all other controls have been registered.
_G.__GakuranSharedConfigManager.AutoLoad()
ApplyGakuranTheme()

-- A manually selected native profile may contain an old menu bind. Startup is
-- always predictable: Insert toggles Gakuran and the first window stays open.
pcall(function()
    UI_Library:SetMenuKey("insert")
    UI_Library:SetOpen(true)
end)

print("[Gakuran AP Share] loaded v7.10.61 Combat Control")