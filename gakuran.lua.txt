-- Gakuran Combat Control v7.10.61.
-- Includes profile save recovery, the latest animation IDs, and prior settings/log fixes.
if type(rawget(_G, "__GakuranCombinedBaseLoaded")) == "table"
    and rawget(_G, "__GakuranCombinedBaseLoaded").jobId == game.JobId then

    print(
        "[Gakuran AP Share] already loaded in this Matcha session; "
            .. "restart Matcha before loading another Gakuran build"
    )
    return
end

_G.__GakuranCombinedBaseLoaded = {
    jobId = game.JobId,
    version = "v7.10.61-combat-control",
}

-- Matcha currently does not schedule task.delay callbacks. Use a yielding
-- thread so deferred combat actions and warning cleanup still run.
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
-- auto-load is disabled because Gakuran already owns config loading below;
-- running both loaders can restore stale UI state after startup.
_G.__GakuranUISource = game:HttpGet("https://raw.githubusercontent.com/artxficial/INS-ui/main/uilib.min.lua")

if not string.find(_G.__GakuranUISource, 'local LIB_NAME = "INSui"', 1, true) then
    error("[Gakuran UI] incompatible INSui build: namespace anchor missing", 0)
end

_G.__GakuranUISource = string.gsub(
    _G.__GakuranUISource,
    'local LIB_NAME = "INSui"',
    'local LIB_NAME = "GakuranINSui"',
    1
)

_G.__GakuranUISource = string.gsub(
    _G.__GakuranUISource,
    "local pref = readAutoloadPref(ProjectState._baseConfigName)",
    "local pref = nil -- Gakuran owns startup config loading",
    1
)

_G.__GakuranUISource = string.gsub(
    _G.__GakuranUISource,
    'ui:Notify("error", tostring(err), 6)',
    'print("[Gakuran UI] render error: " .. tostring(err)); ui:Notify("error", tostring(err), 6)',
    1
)

_G.__GakuranUISource = string.gsub(
    _G.__GakuranUISource,
    "if ProjectState.errorCount >= 3 then ProjectState.alive = false; finalDestroy() end",
    "if ProjectState.errorCount >= 12 then ProjectState.alive = false; finalDestroy() end",
    1
)

-- INSui exposes theme colors but not a glow setter. Add a small hook so
-- saved profiles cannot silently replace the requested monochrome startup look.
_G.__GakuranUISource = string.gsub(
    _G.__GakuranUISource,
    "function ui:SetAccent%(a, b%)",
    "function ui:SetGakuranGlow() ProjectState.rainbow = false; ProjectState.glowMul = 1.4; ProjectState.lite = false; ProjectState.sidebarPinned = true; return self end\nfunction ui:SetAccent(a, b)",
    1
)
-- INSui renderer additions; place before `local UI_Library = loadstring(...)`.
-- Patches only the displayed sidebar and window chrome: config keys retain the
-- original tab names. If the upstream anchors change, retain the untouched UI.
do
    local patches = {
        {
            old = [[local swC, swE = 54, max(126, floor(w * 0.23))]],
            new = [[local swC, swE = 54, max(150, floor(w * 0.24))]],
        },
        {
            old = [[local pillH, subH, navR, subR = 30, 24, 7, 6]],
            -- Six large entries fit at 620px; smaller menus stay compact.
            new = [[local pillH, subH, navR, subR = (h >= 620 and 44 or 30), 24, 7, 6]],
        },
        {
            old = [[local tsz = 16
        local fullW = textWidth(ProjectState.title, tsz, FontBold)]],
            new = [[local tsz = 24
        local fullW = textWidth(ProjectState.title, tsz, FontBold)]],
        },
        {
            old = [[strokeRect(x, y, w, h, WHITE, 12, 8, AL.hairline * v)

    if sideMode then]],
            new = [[strokeRect(x, y, w, h, WHITE, 12, 8, AL.hairline * v)
    -- Subtle pooled, monochrome edge glow; no new per-frame objects.
    if not ProjectState.lite then
        strokeRect(x - 2, y - 2, w + 4, h + 4, WHITE, 11, 10, 0.045 * v)
        strokeRect(x - 1, y - 1, w + 2, h + 2, WHITE, 12, 9, 0.10 * v)
    end

    if sideMode then]],
        },
        {
            old = [[rect(navPx, ty, navPw, pillH, lerpColor(WHITE, navAcc, 0.35), 61, navR, (0.055 * af + 0.05 * hf * (1 - af)) * v)
        local iconCol]],
            new = [[rect(navPx, ty, navPw, pillH, lerpColor(WHITE, navAcc, 0.35), 61, navR, (0.055 * af + 0.05 * hf * (1 - af)) * v)
        -- Active/hover outline follows the existing animation and clipping.
        strokeRect(navPx, ty, navPw, pillH, WHITE, 61, navR, (0.34 * af + 0.09 * hf) * v * expand)
        local iconCol]],
        },
        {
            old = [[txt(tab.name, labelX + 1, textTop(ty, pillH, 13) + 1, c3(0, 0, 0), 13, FontBold, 62, false, false, maxW, 0.22 * af * v)
        txt(tab.name, labelX + slide, textTop(ty, pillH, 13), lerpColor(idleGrey, WHITE, bright), 13, FontBold, 63, false, false, maxW, (0.90 + 0.10 * af) * v * expand)]],
            new = [[local showDescription = tab.description and pillH >= 44 and expand > 0.5
        local titleY = textTop(ty, pillH, 13) - (showDescription and 6 or 0)
        local displayName = tab.displayName or tab.name
        txt(displayName, labelX + 1, titleY + 1, c3(0, 0, 0), 13, FontBold, 62, false, false, maxW, 0.22 * af * v)
        txt(displayName, labelX + slide, titleY, lerpColor(idleGrey, WHITE, bright), 13, FontBold, 63, false, false, maxW, (0.90 + 0.10 * af) * v * expand)
        if showDescription then
            txt(tab.description, labelX, ty + 27, idleGrey, 10, FontSystem, 63, false, false, maxW, 0.72 * v * expand)
        end]],
        },
    }
    local source = _G.__GakuranUISource
    local compatible = type(source) == "string"
    if compatible then
        for _, patch in ipairs(patches) do
            local first = string.find(source, patch.old, 1, true)
            if not first or string.find(source, patch.old, first + 1, true) then
                compatible = false
                break
            end
        end
    end
    if compatible then
        for _, patch in ipairs(patches) do
            local i = string.find(source, patch.old, 1, true)
            source = string.sub(source, 1, i - 1) .. patch.new .. string.sub(source, i + #patch.old)
        end
        _G.__GakuranUISource = source
    else
        print("[Gakuran UI] Renderer version changed; using the standard layout.")
    end
end


-- Capture the UI's native data directly so a swallowed SaveConfig write cannot block a profile save.
do
    local anchor = "function ui:SaveConfig(name)"
    local source = _G.__GakuranUISource
    local first = string.find(source, anchor, 1, true)
    if first and not string.find(source, anchor, first + 1, true) then
        _G.__GakuranUISource = string.sub(source, 1, first - 1)
            .. "function ui:GetGakuranConfig() return serializeConfig() end\n"
            .. string.sub(source, first)
    end
end

-- Frame pacing. INSui's smart limiter drops the render loop to 30 fps whenever
-- the pointer has not moved for half a second, which is long enough for a click
-- to be sampled on one frame in thirty and dropped. While the menu is open the
-- loop keeps the library's own rate (1/144 s, one step per frame); closed, the
-- original idle path is untouched.
do
    local source = _G.__GakuranUISource

    local delayAnchor = "local full = ProjectState.lite and (1 / 60) or (1 / 144)"
    local first = type(source) == "string" and string.find(source, delayAnchor, 1, true) or nil

    if first and not string.find(source, delayAnchor, first + 1, true) then
        source = string.sub(source, 1, first - 1)
            .. "local full = ProjectState.lite and (1 / 60) or (1 / 144)\n    if ProjectState.open then return full end"
            .. string.sub(source, first + #delayAnchor)
    end

    _G.__GakuranUISource = source
end

-- Spacer rows. A spacer is an item that reports its own height and draws
-- nothing, so any section can be opened up between two rows without changing
-- the gap every other row uses. Call it in code order: `section:Space(14)`.
do
    local source = _G.__GakuranUISource

    local heightAnchor = "local function getItemHeight(item)"
    local first = type(source) == "string" and string.find(source, heightAnchor, 1, true) or nil

    if first and not string.find(source, heightAnchor, first + 1, true) then
        local at = first + #heightAnchor
        source = string.sub(source, 1, at - 1)
            .. " if item.space ~= nil then return item.space end"
            .. string.sub(source, at)
    end

    local spaceAnchor = "function api:Divider(label)"
    local second = type(source) == "string" and string.find(source, spaceAnchor, 1, true) or nil

    if second and not string.find(source, spaceAnchor, second + 1, true) then
        source = string.sub(source, 1, second - 1)
            .. "function api:Space(px) return makeItem(section, { type = \"label\", label = \"\", space = math.max(0, tonumber(px) or 12), noSave = true }) end\n    "
            .. string.sub(source, second)
    end

    _G.__GakuranUISource = source
end

local UI_Library = loadstring(_G.__GakuranUISource)() or GakuranINSui or INSui
_G.__GakuranUISource = nil

local AnimationsLoggedCache = {}
local AnimationsLoggedOrder = {}


-- ==========================================
-- Game Configuration
-- ==========================================

local GameName = "Gakuran"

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
-- ===== Striker accelerating timing curve =====
local STRIKER_FIRST_REACTION = 0.200
local STRIKER_EARLY_STEP = 0.020
local STRIKER_LATE_ACCELERATION = 0.110
local STRIKER_REACTION_FLOOR = 0.050
local STRIKER_HIT_COUNT = 4
local STRIKER_FEINT_REACTION = 0.300

local function GetStrikerReactionTime(displayName)
    local name = tostring(displayName or "")
    local hitIndex = tonumber(string.match(name, "^(%d+)%a*M1$"))

    if hitIndex and hitIndex >= 1 and hitIndex <= STRIKER_HIT_COUNT then
        local step = hitIndex - 1
        local lateStep = math.max(0, step - 1)

        local reactionTime =
            STRIKER_FIRST_REACTION
            - (STRIKER_EARLY_STEP * step)
            - (
                STRIKER_LATE_ACCELERATION
                * lateStep
                * lateStep
            )

        return math.max(
            STRIKER_REACTION_FLOOR,
            reactionTime
        )
    end

    if name == "M2" or name == "FeintM2" or name == "StrikerFeint" then
        return STRIKER_FEINT_REACTION
    end

    return nil
end

local function ApplyStrikerAnimationConfig(assetId, displayName)
    if not assetId then return false end

    local reactionTime = GetStrikerReactionTime(displayName)
    if reactionTime == nil then return false end

    local key = tostring(assetId)
    local info = GameConfig[key] or {}

    info.Style = "StrikerAnims"
    info.ReactionTime = reactionTime
    info.DefaultReactionTime = nil

    if tostring(displayName) == "M2"
        or tostring(displayName) == "FeintM2"
        or tostring(displayName) == "StrikerFeint" then
        -- Do NOT leave this named M2: the upstream ExecuteParry treats M2 as a
        -- generic heavy and Auto Dodge consumes it. Striker specifically wants
        -- us to ignore the 0.15s fake and parry the real 0.45s kick.
        info.DisplayName = "StrikerFeint"
        info.Heavy = false
        info.StrikerFeint = true
    else
        info.DisplayName = tostring(displayName)
    end

    GameConfig[key] = info
    return true
end

-- First patch whatever Striker IDs the live upstream base already knows.
local patchedUpstreamStrikerCount = 0
for assetId, info in pairs(GameConfig) do
    if type(info) == "table" and info.Style == "StrikerAnims" then
        if ApplyStrikerAnimationConfig(assetId, info.DisplayName) then
            patchedUpstreamStrikerCount += 1
        end
    end
end

-- Emergency fallback IDs cover both the current upstream set and the older set
-- from v6.7. They are only added if neither upstream nor live folder discovery
-- supplies Striker animations, so the Style Configurations tab stays clean.
local STRIKER_FALLBACK_IDS = {
    -- Current upstream IDs.
    ["rbxassetid://79224782278508"] = "1stM1",
    ["rbxassetid://74337052553355"] = "2ndM1",
    ["rbxassetid://121264916189386"] = "3rdM1",
    ["rbxassetid://125556631043249"] = "4thM1",
    ["rbxassetid://128600830397859"] = "M2",
    ["rbxassetid://132840225082238"] = "1stM1",
    ["rbxassetid://88761422474765"] = "2ndM1",
    ["rbxassetid://98462236639320"] = "3rdM1",
    ["rbxassetid://122451562066756"] = "4thM1",

    -- Older IDs used by the v6.7 wrapper.
    ["rbxassetid://116642061934550"] = "1stM1",
    ["rbxassetid://115234849770695"] = "2ndM1",
    ["rbxassetid://85554794950365"] = "3rdM1",
    ["rbxassetid://73777821288331"] = "4thM1",
    ["rbxassetid://99309341097380"] = "M2",
}

local function ReadLiveAnimationId(animationObject)
    -- Prefer the normal property when Matcha exposes it.
    local okProperty, propertyId = pcall(function()
        return animationObject.AnimationId
    end)
    if okProperty and type(propertyId) == "string" and propertyId ~= "" then
        return propertyId
    end

    -- Match the upstream LiteGrabber fallback when the property is unavailable.
    if animationObject and animationObject.Address and memory_read
        and type(_G.__GakuranAnimationIdOffset) == "number"
        and _G.__GakuranAnimationIdOffset > 0 then
        local okMemory, memoryId = pcall(function()
            local animationIdPointer = memory_read("uintptr_t", animationObject.Address + _G.__GakuranAnimationIdOffset)
            if not animationIdPointer or animationIdPointer == 0 then return nil end
            return memory_read("string", animationIdPointer)
        end)
        if okMemory and type(memoryId) == "string" and memoryId ~= "" then
            return memoryId
        end
    end

    return nil
end

local function RegisterLiveStrikerAnimations()
    local ok, registered = pcall(function()
        local replicatedStorage = game:GetService("ReplicatedStorage")
        local animations = replicatedStorage and replicatedStorage:FindFirstChild("Animations")
        local combat = animations and animations:FindFirstChild("Combat")
        local strikerFolder = combat and (
            combat:FindFirstChild("StrikerAnims")
            or combat:FindFirstChild("Striker")
        )

        if not strikerFolder then
            return 0
        end

        local count = 0
        for _, animationObject in ipairs(strikerFolder:GetChildren()) do
            local displayName = animationObject.Name
            if GetStrikerReactionTime(displayName) ~= nil then
                local liveId = ReadLiveAnimationId(animationObject)
                if liveId and ApplyStrikerAnimationConfig(liveId, displayName) then
                    GameConfig[liveId].LiveStriker = true
                    count += 1
                end
            end
        end

        return count
    end)

    if ok and registered and registered > 0 then
        print(string.format("[Gakuran AP Share] registered %d live Striker animations", registered))
        return registered
    elseif not ok then
        warn("[Gakuran AP Share] live Striker animation discovery failed")
    else
        print("[Gakuran AP Share] live Striker folder unavailable")
    end

    return 0
end

local liveStrikerCount = RegisterLiveStrikerAnimations() or 0
if patchedUpstreamStrikerCount == 0 and liveStrikerCount == 0 then
    local fallbackCount = 0
    for assetId, displayName in pairs(STRIKER_FALLBACK_IDS) do
        if ApplyStrikerAnimationConfig(assetId, displayName) then
            fallbackCount += 1
        end
    end
    print(string.format("[Gakuran AP Share] registered %d fallback Striker animations", fallbackCount))
end
-- ===== end Striker accelerating timing curve =====
-- ===== v7.2.4 merge: Ali timing update only =====
local ALI_REACTION_TIMINGS = {
    ["1stM1"] = 0.120,
    ["2ndM1"] = 0.170,
    ["3rdM1"] = 0.210,
    ["4thM1"] = 0.110,
    -- User-verified stable value for both Ali heavy variants.
    ["M2"] = 0.344,
    ["M2Right"] = 0.344,
}

local aliTimingPatchCount = 0

for _, info in pairs(GameConfig or {}) do
    if type(info) == "table"
        and info.Style == "AliAnims" then

        local updated =
            ALI_REACTION_TIMINGS[tostring(info.DisplayName or "")]

        if updated ~= nil then
            info.ReactionTime = updated
            info.DefaultReactionTime = nil
            aliTimingPatchCount += 1
        end
    end
end

print(
    "[Gakuran AP Share] Ali timings updated: "
        .. tostring(aliTimingPatchCount)
)
-- ===== end Ali timing update =====

-- ===== Boxing calibration from verified perfect-parry outcomes =====
-- Refined across the v7.3.7/v7.3.8 test runs at 17-20 ms ping. Only confirmed
-- PARRY_SUCCESS and BLOCK_ONLY rows were used; cooldown/registration failures,
-- incomplete rows, and window timeouts were excluded. Values use 1 ms
-- resolution, matching the UI precision patch below.
for _, info in pairs(GameConfig or {}) do
    if type(info) == "table"
        and tostring(info.Style or "") == "BoxingAnims" then

        if tostring(info.DisplayName or "") == "1stM1" then
            info.ReactionTime = 0.185
            info.DefaultReactionTime = nil
        elseif tostring(info.DisplayName or "") == "2ndM1" then
            info.ReactionTime = 0.182
            info.DefaultReactionTime = nil
        elseif tostring(info.DisplayName or "") == "3rdM1" then
            info.ReactionTime = 0.170
            info.DefaultReactionTime = nil
        elseif tostring(info.DisplayName or "") == "4thM1" then
            info.ReactionTime = 0.192
            info.DefaultReactionTime = nil
        end
    end
end
-- ===== end Boxing calibration =====
-- ===== Wing Chun timing update =====
-- Reverted to the original Wing Chun timings from the earlier base:
--   1stM1 = 160 ms
--   2ndM1 = 160 ms
--   3rdM1 = 160 ms
--   4thM1 = 520 ms
--   M2    =  60 ms
local WINGCHUN_REACTION_TIMINGS = {
    ["1stM1"] = 0.160,
    ["2ndM1"] = 0.160,
    ["3rdM1"] = 0.160,
    ["4thM1"] = 0.520,
    ["M2"] = 0.060,
}

local wingChunTimingPatchCount = 0

for _, info in pairs(GameConfig or {}) do
    if type(info) == "table" then
        local style =
            tostring(info.Style or "")

        if style == "WingChun"
            or style == "WingChunAnims" then

            local updated =
                WINGCHUN_REACTION_TIMINGS[
                    tostring(info.DisplayName or "")
                ]

            if updated ~= nil then
                info.ReactionTime = updated
                info.DefaultReactionTime = nil
                wingChunTimingPatchCount += 1
            end
        end
    end
end

print(
    "[Gakuran AP Share] Wing Chun timings updated: "
        .. tostring(wingChunTimingPatchCount)
)
-- ===== end Wing Chun timing update =====
-- ===== Capoeira heavy classification fix =====
-- Mark only Capoeira's final M2 as Heavy so:
--   * facing checks don't reject the spinning heavy as a normal M1;
--   * Auto Dodge recognizes it as a heavy;
--   * with Auto Dodge off, normal Auto Parry can still handle it.
-- Existing Capoeira reaction timing is preserved exactly.
local capoeiraHeavyPatchCount = 0

for _, info in pairs(GameConfig or {}) do
    if type(info) == "table"
        and tostring(info.Style or "") == "CapoeiraAnims"
        and (tostring(info.DisplayName or "") == "M2"
            or tostring(info.DisplayName or "") == "Whirlwind") then

        info.Heavy = true
        capoeiraHeavyPatchCount += 1
    end
end

print(
    "[Gakuran AP Share] Capoeira heavy fix: "
        .. tostring(capoeiraHeavyPatchCount)
)
-- ===== end Capoeira heavy classification fix =====
end -- startup-only config patches
-- ===== v7.10.8 new style registrations and Kickboxing calibration =====
-- These are conservative baseline timings. Each animation remains independently
-- adjustable through the normal style sliders, config presets and Timing Learner.

GameConfig["rbxassetid://127679697578124"] = {
    Style = "KickboxingAnims",
    DisplayName = "1stM1",
    -- User-verified locked Kickboxing timing set.
    ReactionTime = 0.170,
}
GameConfig["rbxassetid://111648334200984"] = {
    Style = "KickboxingAnims",
    DisplayName = "2ndM1",
    ReactionTime = 0.180,
}
GameConfig["rbxassetid://109134308246065"] = {
    Style = "KickboxingAnims",
    DisplayName = "3rdM1",
    ReactionTime = 0.190,
}
GameConfig["rbxassetid://123237866254734"] = {
    Style = "KickboxingAnims",
    DisplayName = "4thM1",
    -- User reports this may still parry slightly early; retain the tested
    -- value until a replacement is confirmed rather than guessing.
    ReactionTime = 0.242,
}
GameConfig["rbxassetid://119415047601579"] = {
    Style = "KickboxingAnims",
    DisplayName = "M2",
    ReactionTime = 0.287,
    Heavy = true,
}

GameConfig["rbxassetid://108157433609067"] = {
    Style = "KyokushinAnims",
    DisplayName = "1stM1",
    -- User-verified locked Kyokushin timing.
    ReactionTime = 0.150,
}
GameConfig["rbxassetid://139691512657916"] = {
    Style = "KyokushinAnims",
    DisplayName = "2ndM1",
    ReactionTime = 0.190,
}
GameConfig["rbxassetid://94267870513016"] = {
    Style = "KyokushinAnims",
    DisplayName = "3rdM1",
    ReactionTime = 0.200,
}
GameConfig["rbxassetid://107365196082362"] = {
    Style = "KyokushinAnims",
    DisplayName = "4thM1",
    ReactionTime = 0.369,
}
GameConfig["rbxassetid://80822959210741"] = {
    Style = "KyokushinAnims",
    DisplayName = "M2",
    ReactionTime = 0.660,
    Heavy = true,
}

GameConfig["rbxassetid://80051878176163"] = {
    Style = "CQCAnims",
    DisplayName = "1stM1",
    ReactionTime = 0.200,
}
GameConfig["rbxassetid://112809686330315"] = {
    Style = "CQCAnims",
    DisplayName = "2ndM1",
    ReactionTime = 0.200,
}
GameConfig["rbxassetid://96690751054332"] = {
    Style = "CQCAnims",
    DisplayName = "3rdM1",
    ReactionTime = 0.100,
}
GameConfig["rbxassetid://75394567475187"] = {
    Style = "CQCAnims",
    DisplayName = "4thM1",
    ReactionTime = 0.240,
}

-- Reference CQC behavior: this animation is a warning/unparryable phase. Mark
-- it processed and show the same temporary runaway image instead of pressing
-- F/Q. Keeping this as a ParryFunction also removes its timing slider.
GameConfig["rbxassetid://104182477186843"] = {
    Style = "CQCAnims",
    DisplayName = "M2",
    Heavy = true,
    ParryFunction = function(data)
        if data.RegistryData.Processed == true then
            return
        end

        data.RegistryData.Processed = true

        -- Multiple CQC users can start this phase together. Keep the reference
        -- warning visual, but never allocate overlapping 900x500 images/loops.
        if rawget(_G, "__GakuranCQCWarningActive") == true then
            return
        end

        _G.__GakuranCQCWarningActive = true

        GakuranDelay(3.5, function()
            _G.__GakuranCQCWarningActive = false
        end)

        task.spawn(function()
            local viewport = workspace.CurrentCamera.ViewportSize
            local image = Drawing.new("Image")

            image.Data = game:HttpGet(
                "https://raw.githubusercontent.com/voidlinksbuisness-sudo/scripts/refs/heads/main/runaway.png"
            )

            local width = 900
            local height = 500
            local centerX = (viewport.X - width) / 2
            local centerY = (viewport.Y - height) / 2

            image.Size = Vector2.new(width, height)
            image.Position = Vector2.new(centerX, -height)
            image.Visible = true
            image.ZIndex = 999

            local start = tick()
            local popTime = 0.45

            while true do
                local alpha = math.min((tick() - start) / popTime, 1)
                local eased = 1 - (1 - alpha) ^ 3

                image.Position = Vector2.new(
                    centerX,
                    -height + (centerY + height) * eased
                )

                if alpha >= 1 then
                    break
                end

                task.wait()
            end

            task.wait(2)
            start = tick()

            local slideTime = 0.8

            while true do
                local alpha = math.min((tick() - start) / slideTime, 1)
                local eased = alpha * alpha

                image.Position = Vector2.new(
                    centerX,
                    centerY + (viewport.Y + 100 - centerY) * eased
                )

                if alpha >= 1 then
                    break
                end

                task.wait()
            end

            image:Remove()
            _G.__GakuranCQCWarningActive = false
        end)
    end,
}

print("[Gakuran AP Share] registered Kickboxing, Kyokushin and CQC")

-- Filter these non-combat/background tracks before both tracker instances are
-- constructed. Guard against an upstream list update adding them first.
-- Confirmed in the live game as LethweiAnims.Idle; do not treat the stance as an attack.
if not table.find(IgnoreIds, 120251079111989) then
    table.insert(IgnoreIds, 120251079111989)
end
if not table.find(IgnoreIds, 93221784050620) then
    table.insert(IgnoreIds, 93221784050620)
end
if not table.find(IgnoreIds, 70767328707698) then
    table.insert(IgnoreIds, 70767328707698)
end
if not table.find(IgnoreIds, 81812398867374) then
    table.insert(IgnoreIds, 81812398867374)
end
if not table.find(IgnoreIds, 125929664482211) then
    table.insert(IgnoreIds, 125929664482211)
end
if not table.find(IgnoreIds, 83093165652425) then
    table.insert(IgnoreIds, 83093165652425)
end
print("[Gakuran AP Share] built-in ignored animation IDs: " .. tostring(#IgnoreIds))
-- ===== end new style registrations =====

-- Awakened M2 animations use their normal M2 configuration as a baseline.
-- Awakened Boxing M2 uses the adjustable timing path instead of regular Boxing's custom routine.
GameConfig["rbxassetid://105797842508593"] = {
    Style = "BoxingAnims",
    DisplayName = "M2",
    Awakened = true,
    ReactionTime = 0,
}
GameConfig["rbxassetid://83352556099235"] = table.clone(GameConfig["rbxassetid://91419261625463"])
GameConfig["rbxassetid://83352556099235"].Awakened = true
GameConfig["rbxassetid://85984892267786"] = table.clone(GameConfig["rbxassetid://90986005545750"])
GameConfig["rbxassetid://85984892267786"].Awakened = true
GameConfig["rbxassetid://82076026376495"] = table.clone(GameConfig["rbxassetid://78127273702521"])
GameConfig["rbxassetid://82076026376495"].Awakened = true
-- Blackflash uses this same animation ID in both normal and awakened forms.
GameConfig["rbxassetid://137954350192006"] = table.clone(GameConfig["rbxassetid://78127273702521"])
GameConfig["rbxassetid://137954350192006"].Blackflash = true
GameConfig["rbxassetid://124394929276448"] = table.clone(GameConfig["rbxassetid://137299369381761"])
GameConfig["rbxassetid://124394929276448"].Awakened = true
-- Lethwei Idle is not an attack. The awakened M2 uses the real M2 as its baseline.
GameConfig["rbxassetid://100495393065612"] = table.clone(GameConfig["rbxassetid://98256190530845"])
GameConfig["rbxassetid://100495393065612"].Awakened = true
GameConfig["rbxassetid://139458993289546"] = table.clone(GameConfig["rbxassetid://70666956463595"])
GameConfig["rbxassetid://139458993289546"].Awakened = true
GameConfig["rbxassetid://84606073717547"] = table.clone(GameConfig["rbxassetid://116278224437295"])
GameConfig["rbxassetid://84606073717547"].Awakened = true


-- Halloween styles: tester-supplied IDs. All timings are placeholders that
-- must be calibrated against real attacks; every animation has its own slider.
for _, spec in ipairs({
    {"JasonAnims", "1stM1", "82283056520077"},
    {"JasonAnims", "2ndM1", "119120650724193"},
    {"JasonAnims", "3rdM1", "132052013875676"},
    {"JasonAnims", "4thM1", "98976382908037"},
    {"JasonAnims", "M2", "84522026560534"},
    {"ScarecrowAnims", "1stM1", "139246007357357"},
    {"ScarecrowAnims", "2ndM1", "117642625192689"},
    {"ScarecrowAnims", "3rdM1", "95983866404215"},
    {"ScarecrowAnims", "4thM1", "128821858025718"},
    {"ScarecrowAnims", "M2", "123471654597927"},
}) do
    GameConfig["rbxassetid://" .. spec[3]] = {
        Style = spec[1], DisplayName = spec[2],
        ReactionTime = DefaultReactionTime,
    }
end

-- Tester-supplied awakened IDs: use the existing normal M2 timing only as a
-- starting point. Counter/feint behavior is not assumed for new animations.
for _, spec in ipairs({
    {"106493533768156", "AkidoAnims", "113723231962801"},
    {"101656083560350", "KyokushinAnims", "80822959210741"},
    {"73880751005396", "KickboxingAnims", "119415047601579"},
    {"106556117632916", "SluggerAnims", "86882821333237"},
    {"140081617992374", "StrikerAnims", "128600830397859"},
    {"124941748009014", "KureAnims", "128246407698779"},
}) do
    local base = GameConfig["rbxassetid://" .. spec[3]]
    GameConfig["rbxassetid://" .. spec[1]] = {
        Style = spec[2], DisplayName = "M2", Awakened = true,
        ReactionTime = base and (base.ReactionTime or base.DefaultReactionTime)
            or DefaultReactionTime,
    }
end

-- Verified in the live Awakened folders on 9 November 2026. Each startup
-- animation has a separate adjustable timing; these inherited values are not
-- newly measured impact times. Perfect Copy ground and aerial stay separate.
for _, spec in ipairs({
    {"74738813182005", "MishimaAnims", "113531813891302", "M2"},
    {"94098254966365", "AliAnims", "92831721340116", "M2"},
    {"83293444964126", "DragonAnims", "101059515516534", "M2"},
    {"72995999845327", "PerfectcopyAnims", "84779382426562", "Standing M2"},
    {"126447278457028", "PerfectcopyAnims", "84779382426562", "Jumping M2"},
}) do
    local base = GameConfig["rbxassetid://" .. spec[3]]
    GameConfig["rbxassetid://" .. spec[1]] = {
        Style = spec[2], DisplayName = spec[4], Awakened = true,
        ShortAwkLabel = true, Heavy = true,
        LearningName = "Awk " .. spec[4],
        ReactionTime = base and (base.ReactionTime or base.DefaultReactionTime)
            or DefaultReactionTime,
    }
end
-- The live folder identifies this as M2Miss, not a second Dragon attack.
GameConfig["rbxassetid://101850612921423"] = nil
-- The documented Aikido V2 M2 is a counter stance, followed by separate
-- M2Success/M2EHit assets. Reuse the established counter handling path.
GameConfig["rbxassetid://106493533768156"].Counter = true

-- November style update: tester-provided IDs, not live-verified impact times.
-- Each move stays independently adjustable; new styles need calibration.
for _, spec in ipairs({
    {"SystemaAnims", "1stM1", "76045135315166"},
    {"SystemaAnims", "2ndM1", "83610050585769"},
    {"SystemaAnims", "3rdM1", "109017842170619"},
    {"SystemaAnims", "4thM1", "93070056502857"},
    {"SystemaAnims", "M2", "108186708485538"},
    {"RyuAnims", "1stM1", "89749221319778"},
    {"RyuAnims", "2ndM1", "112331620334430"},
    {"RyuAnims", "3rdM1", "81373523550212"},
    {"RyuAnims", "4thM1", "140443516062692"},
    {"RyuAnims", "M2", "107752287503360"},
}) do
    GameConfig["rbxassetid://" .. spec[3]] = {
        Style = spec[1], DisplayName = spec[2],
        ReactionTime = DefaultReactionTime, ProvisionalTiming = true,
    }
end
do
    local base = GameConfig["rbxassetid://80331331149375"]
    GameConfig["rbxassetid://89752409587909"] = {
        Style = "BasicAnims", DisplayName = "M2", Awakened = true,
        ShortAwkLabel = true, Heavy = true, LearningName = "Awk M2",
        ProvisionalTiming = true,
        ReactionTime = base and (base.ReactionTime or base.DefaultReactionTime)
            or DefaultReactionTime,
    }
end

-- v7.10.26: tester-supplied reworked Capoeira and Taekwondo IDs.
-- Impact timings were not supplied. These provisional values remain adjustable.
-- Reworked Capoeira uses separate learning keys from the earlier animations.
for _, spec in ipairs({
    {"CapoeiraAnims", "1stM1", "71582570861439"},
    {"CapoeiraAnims", "2ndM1", "91757066701454"},
    {"CapoeiraAnims", "3rdM1", "114440706066705"},
    {"CapoeiraAnims", "4thM1", "99380833762687"},
    {"CapoeiraAnims", "M2", "74499278694296"},
    {"TaekwondoAnims", "1stM1", "110426908435012"},
    {"TaekwondoAnims", "2ndM1", "127510427843488"},
    {"TaekwondoAnims", "3rdM1", "114488544822098"},
    {"TaekwondoAnims", "4thM1", "81612363053071"},
    {"TaekwondoAnims", "M2", "139008725129787"},
}) do
    local reworked = spec[1] == "CapoeiraAnims"
    GameConfig["rbxassetid://" .. spec[3]] = {
        Style = spec[1],
        DisplayName = spec[2],
        LearningName = reworked and ("Rework " .. spec[2]) or spec[2],
        Reworked = reworked,
        Heavy = spec[2] == "M2",
        ReactionTime = DefaultReactionTime,
        ProvisionalTiming = true,
    }
end
for _, spec in ipairs({
    {"CapoeiraAnims", "118222870697008"},
    {"TaekwondoAnims", "82775414968342"},
}) do
    GameConfig["rbxassetid://" .. spec[2]] = {
        Style = spec[1],
        DisplayName = "M2",
        LearningName = "Awk M2",
        Awakened = true,
        ShortAwkLabel = true,
        Heavy = true,
        ReactionTime = DefaultReactionTime,
        ProvisionalTiming = true,
    }
end

-- v7.10.28 animation replacements. Both IDs describe the same adjustable move.
local GakuranAnimationIdAliases = {
    ["rbxassetid://108157433609067"] = "rbxassetid://123745954146403",
    ["rbxassetid://94267870513016"] = "rbxassetid://114512282674579",
    ["rbxassetid://107365196082362"] = "rbxassetid://130425467895214",
    ["rbxassetid://133339208745195"] = "rbxassetid://117772381560003",
    ["rbxassetid://122564675454774"] = "rbxassetid://103143860489962",
    ["rbxassetid://124288660244802"] = "rbxassetid://110185869183678",
}
for previousId, currentId in pairs(GakuranAnimationIdAliases) do
    GameConfig[currentId] = GameConfig[previousId]
end

-- v7.10.29 tester IDs. Reworked moves have independent adjustable starting values.
for _, spec in ipairs({
    {"LethweiAnims", "1stM1", "116166206535235"},
    {"LethweiAnims", "2ndM1", "117697068286333"},
    {"LethweiAnims", "3rdM1", "119086594388448"},
    {"LethweiAnims", "4thM1", "139236183668690"},
    {"LethweiAnims", "M2", "111461245643580"},
    {"NikoAnims", "1stM1", "77564064226379"},
    {"NikoAnims", "2ndM1", "121016588958184"},
    {"NikoAnims", "3rdM1", "139882561368131"},
    {"NikoAnims", "4thM1", "86260706127646"},
    {"NikoAnims", "M2", "106590751849269"},
    {"NikoAnims", "M2", "83588203723783"},
}) do
    local reworked = spec[1] == "LethweiAnims"
    local info = {
        Style = spec[1],
        DisplayName = spec[2],
        LearningName = spec[2],
        Reworked = reworked,
        Heavy = spec[2] == "M2",
        ProvisionalTiming = true,
        ReactionTime = DefaultReactionTime,
    }
    if spec[1] == "NikoAnims" and spec[2] == "M2" then
        info.SharedTiming = true
    end
    GameConfig["rbxassetid://" .. spec[3]] = info
end
for _, spec in ipairs({
    {"NikoAnims", "84076430497473", nil},
    {"SystemaAnims", "113919630816370", "108186708485538"},
    {"HikakenAnims", "140100437260475", "94916233438251"},
}) do
    local base = spec[3] and GameConfig["rbxassetid://" .. spec[3]]
    GameConfig["rbxassetid://" .. spec[2]] = {
        Style = spec[1],
        DisplayName = "M2",
        LearningName = "Awk M2",
        Awakened = true,
        ShortAwkLabel = true,
        Heavy = true,
        ProvisionalTiming = true,
        ReactionTime = base and (base.ReactionTime or base.DefaultReactionTime) or DefaultReactionTime,
    }
end

local AnimationIdSliders = {}

-- Sanda, Judo, Savate and Bajiquan tester IDs.
for _, spec in ipairs({
    {"SandaAnims", "1stM1", "74417314120912"},
    {"SandaAnims", "2ndM1", "94135673610039"},
    {"SandaAnims", "3rdM1", "108347857436973"},
    {"SandaAnims", "4thM1", "114644752571053"},
    {"SandaAnims", "M2", "77631049095693"},
    {"SandaAnims", "M2", "106017864776590"},
    {"JudoAnims", "1stM1", "106243816164832"},
    {"JudoAnims", "2ndM1", "115619549387590"},
    {"JudoAnims", "3rdM1", "140259392794614"},
    {"JudoAnims", "4thM1", "79217985977704"},
    {"JudoAnims", "M2", "104832274278349"},
    {"SavateAnims", "1stM1", "94279787059258"},
    {"SavateAnims", "2ndM1", "120379129794630"},
    {"SavateAnims", "3rdM1", "138344861618456"},
    {"SavateAnims", "4thM1", "90880050593124"},
    {"SavateAnims", "M2", "71010390285245"},
    {"BajiquanAnims", "1stM1", "74986463267195"},
    {"BajiquanAnims", "2ndM1", "134201967347102"},
    {"BajiquanAnims", "3rdM1", "115088144954152"},
    {"BajiquanAnims", "4thM1", "135899219350885"},
    {"BajiquanAnims", "M2", "82317237873537"},
}) do
    local info = {
        Style = spec[1],
        DisplayName = spec[2],
        LearningName = spec[2],
        Heavy = spec[2] == "M2",
        ProvisionalTiming = true,
        ReactionTime = DefaultReactionTime,
    }
    if spec[1] == "SandaAnims" and spec[2] == "M2" then
        info.SharedTiming = true
    end
    GameConfig["rbxassetid://" .. spec[3]] = info
end

-- Niko crit variants. Dodge Crit ships two ids for the same move.
for _, spec in ipairs({
    {"NikoAnims", "Redirect Crit", "110189414386689"},
    {"NikoAnims", "Dodge Crit", "107205466155974"},
    {"NikoAnims", "Dodge Crit", "103883001592573"},
}) do
    local info = {
        Style = spec[1],
        DisplayName = spec[2],
        LearningName = spec[2],
        Heavy = true,
        ProvisionalTiming = true,
        ReactionTime = DefaultReactionTime,
    }
    if spec[2] == "Dodge Crit" then
        info.SharedTiming = true
    end
    GameConfig["rbxassetid://" .. spec[3]] = info
end

local function GetAllFoldersInWorkspace()
    local Folders = {}

    for _, Folder in game.Workspace:GetChildren() do  
        if Folder.ClassName == "Folder" then
            table.insert(Folders, Folder.Name)
        end
    end

    return Folders
end

local IncludeLocalCharacter = false
local function GetAllCharactersInFolder()
    if not SelectedFolder or not game.Workspace:FindFirstChild(SelectedFolder) then
        if game.Workspace:FindFirstChild("Players") then
            SelectedFolder = "Players"
        elseif game.Workspace:FindFirstChild("Live") then
            SelectedFolder = "Live"
        else
            return {}
        end
    end

    local Characters = {}
    local SelectedFolder = game.Workspace:FindFirstChild(SelectedFolder)
    if not SelectedFolder then
        return Characters
    end


    local localCharacter = LocalPlayer and LocalPlayer.Character
    local localAddress = localCharacter and localCharacter.Address
    for _, Character in SelectedFolder:GetChildren() do  
        local targetHumanoid =
            Character:FindFirstChildWhichIsA("Humanoid")

        if Character.ClassName == "Model"
            and targetHumanoid
            and targetHumanoid.Health > 0 then
            if not IncludeLocalCharacter then 
                if localAddress and Character.Address == localAddress then continue end 
            end
            table.insert(Characters, Character)
        end
    end

    return Characters
end

local function SetClipboardLoggedCache()
    local totalItems = #AnimationsLoggedOrder
    if totalItems == 0 then
        print("[Clipboard] Nothing logged to copy.")
        return
    end

    local ids = {}
    for i = 1, totalItems do
        -- Extract only the numbers from the asset ID string
        local numericId = tostring(AnimationsLoggedOrder[i]):match("%d+")
        if numericId then
            table.insert(ids, numericId)
        end
    end

    local clipboardString = table.concat(ids, ",")
    
    setclipboard(clipboardString)
    print(string.format("[Clipboard] Successfully copied %d logged animation IDs!", #ids))
    UI_Library:Notify("Clipboard", string.format("Successfully copied %d logged animation IDs!", #ids))
end

local function SetClipboardIgnoreList()
    local totalItems = #AnimationsLoggedOrder
    if totalItems == 0 then
        print("[Clipboard] Nothing logged to copy.")
        return
    end
    
    local newlyAddedIds = {}

    for AnimationId, AnimData in pairs(AnimationsLoggedCache) do  
        local numericId = tonumber(string.match(tostring(AnimationId), "%d+"))
        
        if numericId then
            table.insert(IgnoreIds, numericId)
            
            table.insert(newlyAddedIds, tostring(numericId))
        end
    end

    local outputstring = table.concat(newlyAddedIds, ", ")
    setclipboard(outputstring)    

    print(string.format("[Clipboard] Copied %d NEW IDs! (Total historical ignored count is now: %d)", #newlyAddedIds, #IgnoreIds))
end

--AnimationGrabber(game.ReplicatedStorage.Animations.Combat)

--LiteGrabber(game.ReplicatedStorage.Animations.Combat.WingChunAnims)


local scheduler = {}
local pendingTasks = {}

function scheduler.delay(delayTime, callback)
    table.insert(pendingTasks, {
        executeAt = os.clock() + delayTime,
        callback = callback
    })
end

function scheduler.update()
    local now = os.clock()
    for i = #pendingTasks, 1, -1 do
        local task = pendingTasks[i]
        if now >= task.executeAt then
            table.remove(pendingTasks, i)
            -- Run the function safely in a separate thread context
            coroutine.wrap(task.callback)()
        end
    end
end

-- ==========================================

-- ==========================================

-- ==========================================================
-- UI WINDOW & TAB INITIALIZATION
-- ==========================================================
local GakuranTheme = {
    bg = Color3.fromRGB(12, 12, 12),
    sidebar = Color3.fromRGB(16, 16, 16),
    surface = Color3.fromRGB(23, 23, 23),
    surface2 = Color3.fromRGB(30, 30, 30),
    surface3 = Color3.fromRGB(40, 40, 40),
    border = Color3.fromRGB(70, 70, 70),
    text = Color3.fromRGB(245, 245, 245),
    sub = Color3.fromRGB(180, 180, 180),
    trackOff = Color3.fromRGB(55, 55, 55),
    trackOn = Color3.fromRGB(155, 155, 155),
    knobOff = Color3.fromRGB(130, 130, 130),
    sliderTrack = Color3.fromRGB(75, 75, 75),
    accentA = Color3.fromRGB(245, 245, 245),
    accentB = Color3.fromRGB(180, 180, 180),
}
local function ApplyGakuranTheme()
    if UI_Library.SetTheme then UI_Library:SetTheme(GakuranTheme) end
    if UI_Library.SetGakuranGlow then UI_Library:SetGakuranGlow() end
end
local uiWidth, uiHeight = 1100, 760
pcall(function()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize
    if viewport and viewport.X > 0 and viewport.Y > 0 then
        uiWidth = math.min(uiWidth, math.max(420, viewport.X - 30))
        uiHeight = math.min(uiHeight, math.max(300, viewport.Y - 30))
    end
end)
local UI_Window = UI_Library:CreateWindow({ 
    title = "GAKURAN",
    subtitle = "COMBAT CONTROL  v7.10.61", 
    size = Vector2.new(uiWidth, uiHeight),
    rounding = 1.15,
    theme = GakuranTheme,
    configFolder = "auto_parry_builder",
    menuKey = "insert",
    smartFps = true,
    startOpen = true,
})


local Overview_Tab = UI_Window:Tab("Overview", "home")
local AP_Tab = UI_Window:Tab("Auto Parry", "shield")
local Config_Tab = UI_Window:Tab("Style Configurations", "sliders")
local Blatant_Tab = UI_Window:Tab("Combat", "sword")
local Profiles_Tab = UI_Window:Tab("Configs", "folder")
Overview_Tab._tab.displayName = "OVERVIEW"
Overview_Tab._tab.description = "Main configuration"
AP_Tab._tab.displayName = "DEFENSE"
AP_Tab._tab.description = "Auto-parry and reactions"
Config_Tab._tab.displayName = "STYLE TIMINGS"
Config_Tab._tab.description = "Style-specific settings"
Blatant_Tab._tab.displayName = "COMBAT"
Blatant_Tab._tab.description = "Enhanced combat"
Profiles_Tab._tab.displayName = "PROFILES"
Profiles_Tab._tab.description = "Save and load settings"

local Save_Section = Profiles_Tab:Section("Save a Config", "Left", "Save your current timings and keybinds")
local Files_Section = Profiles_Tab:Section("Load a Config", "Left", "Choose a saved or built-in preset")
local Manage_Section = Profiles_Tab:Section("Manage Configs", "Right", "Copy or remove a saved config")

local Config_Section    = AP_Tab:Section("Global Configuration", "Right")
local Folders_Section   = AP_Tab:Section("Folders", "Right")
local AP_Section        = AP_Tab:Section("Settings", "Left")
local AutoplaySection   = AP_Tab:Section("Autoplay", "Left")
local ClipboardSection  = AP_Tab:Section("Logging", "Right")

local TimingDiag_Section = Blatant_Tab:Section("Timing", "Left")
local Combat_Section = Blatant_Tab:Section("Combat", "Right")
local Movement_Section = Blatant_Tab:Section("Movement", "Left")
local Performance_Section = Blatant_Tab:Section("Performance", "Right")

-- ==========================================================
-- STATE & UI ELEMENT REFERENCES
-- ==========================================================
local TargetPool_Text
local LoggedText, IgnoredText

local AutoParryToggle, AutoDodgeToggle
local AutoTargetNearest, MultiTarget
local TargetFacingYou, YouFacingTarget
local ParryDebugToggle
local PingCompensateToggle
local AutoPlayToggle
local HeightToggle
local GakuranExtraUI = {
    PingCompensationFactor = 0.50,
    HeightInfluence = 1.00,
    XTargetCharacters = {},
    KeybindControls = {},
    AntiFeintState = {
        ActiveRegData = nil,
        PressedAt = 0,
        CancelledAnimKey = nil,
        CancelledAt = 0,
        CancelCount = 0,
        FacingDot = -0.25,
    },
}

function GakuranExtraUI.IsSameTarget(left, right)
    return left
        and right
        and tostring(left.Address or left)
            == tostring(right.Address or right)
end

function GakuranExtraUI.AreTargetListsSame(left, right)
    if type(left) ~= "table"
        or type(right) ~= "table"
        or #left ~= #right then

        return false
    end

    for index = 1, #left do
        if not GakuranExtraUI.IsSameTarget(left[index], right[index]) then
            return false
        end
    end

    return true
end

function GakuranExtraUI.IsXTarget(character)
    if not character then
        return false
    end

    for _, selected in ipairs(GakuranExtraUI.XTargetCharacters or {}) do
        if GakuranExtraUI.IsSameTarget(selected, character) then
            return true
        end
    end

    return false
end

function GakuranExtraUI.SetXTargets(characters)
    local selected = {}
    local seen = {}

    if type(characters) == "table" then
        for _, character in ipairs(characters) do
            local address = character
                and tostring(character.Address or character)

            if character
                and character.Parent
                and address
                and not seen[address] then

                seen[address] = true
                selected[#selected + 1] = character
            end
        end
    end

    GakuranExtraUI.XTargetCharacters = selected
    GakuranExtraUI.XTargetCharacter = selected[1]

    if GakuranExtraUI.CombatAssist then
        GakuranExtraUI.CombatAssist.SelectedTargetRefreshAt = 0
    end

    if GakuranExtraUI.XTargetLabel
        and GakuranExtraUI.XTargetLabel.SetText then

        pcall(function()
            local names = {}
            for index = 1, math.min(#selected, 3) do
                names[#names + 1] =
                    tostring(selected[index].Name or "Player")
            end

            GakuranExtraUI.XTargetLabel:SetText(
                #selected == 0
                    and "X Targets: None - press X or use Select / Cycle"
                    or (
                        "X Targets ("
                            .. tostring(#selected)
                            .. "): "
                            .. table.concat(names, ", ")
                            .. (#selected > 3 and ", ..." or "")
                    )
            )
        end)
    end
end

function GakuranExtraUI.SetXTarget(character)
    GakuranExtraUI.SetXTargets(character and {character} or {})
end

-- ==========================================================
-- HELPER FUNCTIONS
-- ==========================================================
local function UpdateTargetPoolSection()
    local characters = GetAllCharactersInFolder() 
    local names = {}
    
    for i, character in ipairs(characters) do
        table.insert(names, character.Name)
        if i == 10 then 
            table.insert(names, "... (too long)") 
            break 
        end 
    end

    local poolString = #names > 0 and table.concat(names, ", ") or "NO TARGETS FOUND"
    TargetPool_Text:SetText("Target Pool: " .. poolString)
end

local function UpdateClipboardSection()
    local animationsLoggedCount = 0 
    for _ in pairs(AnimationsLoggedCache or {}) do  
        animationsLoggedCount += 1
    end

    LoggedText:SetText("Logged Ids: " .. animationsLoggedCount)
    IgnoredText:SetText("Ignored Ids: " .. #(IgnoreIds or {}))
end


-- ==========================================================
local Receptors = {
    ["Receptor1"] = "X",
    ["Receptor2"] = "C",
    ["Receptor3"] = "N",
    ["Receptor4"] = "M",
}

local HeldKeys = {}

local Threshold = 30
local LastCacheTime = 0
local ReceptorXMap = {}



local function AutoPlayTask()
    local RhythmServiceUI = game.Players.LocalPlayer.PlayerGui:FindFirstChild("RhythmServiceUI")
    if not RhythmServiceUI then return end

    local RhythmRoot = RhythmServiceUI.RhythmRoot

    local ReceptorLookup = RhythmRoot.Receptors
    local Receptor1Y = ReceptorLookup.Receptor1.AbsolutePosition.Y
    local ReceptorCount = 0 

    local now = os.clock()
    if now - LastCacheTime >= 1 then
        ReceptorXMap = {}
        for ReceptorName, Key in Receptors do
            local Receptor = ReceptorLookup[ReceptorName]
            if not Receptor then continue end 
            ReceptorCount += 1
            local ReceptorX = math.floor(Receptor.AbsolutePosition.X + Receptor.AbsoluteSize.X / 2)
            ReceptorXMap[ReceptorX] = {ReceptorName = ReceptorName, Key = Key, Receptor = Receptor}
        end
        if ReceptorCount == 2 then  
            Receptors["Receptor1"] = "F"
            Receptors["Receptor2"] = "J"
        else
            Receptors["Receptor1"] = "X"
            Receptors["Receptor2"] = "C"
        end

        LastCacheTime = now
    end

   for _, FallingNote in RhythmRoot.Lanes:GetChildren() do 
    if FallingNote.Name ~= "NoteTemplate" then continue end 
    local NotePos = FallingNote.AbsolutePosition
    local NoteSize = FallingNote.AbsoluteSize
    local NoteX = math.floor(NotePos.X + NoteSize.X / 2)

    local Match
    for RX, Data in ReceptorXMap do
        if math.abs(NoteX - RX) <= 10 then
            Match = Data
            break
        end
    end

    if not Match then continue end 
    --if Match.ReceptorName ~= "Receptor2" then continue end 

    local Tail = FallingNote.Tail
    local TailSize = Tail and Tail.AbsoluteSize
    local HasTail = TailSize and TailSize.Y > 0

    local Receptor = Match.Receptor
    local ReceptorPos = Receptor.AbsolutePosition
    local ReceptorName = Match.ReceptorName
    local Key = Match.Key


    if HasTail then
        local WhenYouShouldHold = (Tail.AbsolutePosition.Y + Tail.AbsoluteSize.Y) - ReceptorPos.Y
        --[[if HeldKeys[ReceptorName] then  
            print("--- TAIL DEBUG ---")
            print("Tail AbsolutePosition:", Tail.AbsolutePosition.Y)
            print("Note AbsolutePosition:", FallingNote.AbsolutePosition.Y)
            print("Note AbsolutePosition:", FallingNote.AbsolutePosition.X)
            print("Release countdown:", (Tail.AbsolutePosition.Y - ReceptorPos.Y))
            print("When i should hold:", WhenYouShouldHold)
            print("------------------")
        end]]

        if WhenYouShouldHold + 15 > Threshold then
            if not HeldKeys[ReceptorName] then
                HeldKeys[ReceptorName] = FallingNote.Address
                keypress(string.byte(Key))
--                print("im holding something")
                
            elseif HeldKeys[ReceptorName] ~= FallingNote.Address then
                HeldKeys[ReceptorName] = FallingNote.Address
              --  keyrelease(string.byte(Key))
            --    print(math.abs(NotePos.Y - ReceptorPos.Y), "i wwww pressed again") 
                keypress(string.byte(Key))
            end
        end

        if FallingNote.Address == HeldKeys[ReceptorName] then
            if (Tail.AbsolutePosition.Y - ReceptorPos.Y) > 0 then
                scheduler.delay(0.01, function()
                    HeldKeys[ReceptorName] = nil                    
                end)
                keyrelease(string.byte(Key))
           --     print("release bye", (Tail.AbsolutePosition.Y - ReceptorPos.Y))
            end
        end
    else
        if math.abs(NotePos.Y - ReceptorPos.Y) < Threshold then
            if HeldKeys[ReceptorName] then
                keyrelease(string.byte(Key))
                HeldKeys[ReceptorName] = nil
            end
            
            task.spawn(function()                
             --   print(math.abs(NotePos.Y - ReceptorPos.Y), "i just pressed again")
             --   if HeldKeys[ReceptorName] then print("Why") return end
                
                keypress(string.byte(Key))
                task.wait(0.05)
                keyrelease(string.byte(Key))
            end)
        end
    end
end
end
-- Falling pieces are called note template
-- Lanes are numbered

-- ==========================================================
-- SECTION BUILDERS
-- ==========================================================

local ToggleDamageLogger, UpdateTargetCharacters, PendingDamageLoggerState

local function CreateAutoPlaySection()
    AutoPlayToggle = AutoplaySection:Toggle("Auto Play", true)
end

-- 1. Auto Parry Settings Section
local function CreateAPSection()
    AP_Section:Label("You have to press X in order to target someone or turn on Auto Target Nearest")
    
    AutoParryToggle = AP_Section:Toggle("Auto Parry", true):AddKeybind("g", "Toggle")
    GakuranExtraUI.KeybindControls["Auto Parry"] = AutoParryToggle
    AutoDodgeToggle = AP_Section:Toggle("Auto Dodge", true)
    AutoTargetNearest = AP_Section:Toggle("Auto Target Nearest", false)
    MultiTarget = AP_Section:Toggle("Multiple Targets", true)
    HeightToggle = AP_Section:Toggle("Automatic Height Timing", false)
    GakuranExtraUI.HeightInfluenceSlider = AP_Section:Slider(
        "Height Influence",
        1.00,
        0.05,
        0,
        1,
        "x",
        function(v)
            GakuranExtraUI.HeightInfluence = v
        end
    )
    GakuranExtraUI.HeightInfluenceSlider:Set(1.00)
    GakuranExtraUI.HeightTimingModel = "Original"
    AP_Section:Dropdown("Height Timing Model", {"Original"}, {"Original", "Trello estimate"}, false, function(list)
        GakuranExtraUI.HeightTimingModel = list and list[1] or "Original"
    end)
    GakuranExtraUI.TrelloReferenceHP = 100
    AP_Section:Slider("Trello Calibration HP", 100, 1, 85, 115, " HP", function(value)
        GakuranExtraUI.TrelloReferenceHP = value
    end)
    GakuranExtraUI.TrelloReachMargin = 2
    GakuranExtraUI.TrelloReachToggle = AP_Section:Toggle("Trello M1 Reach Cap", false)
    AP_Section:Slider("Trello Reach Margin", 2, 0.25, 0, 6, " studs", function(value)
        GakuranExtraUI.TrelloReachMargin = value
    end)

    -- Combat
    Combat_Section:Divider("X Target")
    GakuranExtraUI.XTargetLabel = Combat_Section:Label(
        "X Targets: None - press X or use Select / Cycle"
    )
    Combat_Section:Button("Select / Cycle X Target", function()
        CycleEvent(true)
    end)
    Combat_Section:Button("Clear X Target", function()
        GakuranExtraUI.SetXTarget(nil)
        UpdateTargetCharacters({})
    end)

    GakuranExtraUI.SnapToggle =
        Combat_Section:Toggle("Snap Lock", false)
    GakuranExtraUI.SnapToggle:AddKeybind("rctrl", "Toggle")
    GakuranExtraUI.KeybindControls["Snap Lock"] = GakuranExtraUI.SnapToggle
    Combat_Section:Label("X chooses the player. Right Ctrl toggles Snap Lock.")

    GakuranExtraUI.AntiFeintToggle =
        Combat_Section:Toggle("Anti Feint", false)

    GakuranExtraUI.CriticalDefenseMode = "50/50 Parry/Dodge"
    local criticalDefenseDropdown = Combat_Section:Dropdown(
        "Crit Defense",
        nil,
        {
            "Normal",
            "50/50 F/Q",
            "Q CD = F",
        },
        false,
        function(list)
            local shown = list and list[1] or "Normal"

            if shown == "50/50 F/Q" then
                GakuranExtraUI.CriticalDefenseMode =
                    "50/50 Parry/Dodge"
            elseif shown == "Q CD = F" then
                GakuranExtraUI.CriticalDefenseMode =
                    "Dash CD -> Parry"
            else
                GakuranExtraUI.CriticalDefenseMode =
                    "Default"
            end
        end
    )
    criticalDefenseDropdown:Set({"50/50 F/Q"})

    GakuranExtraUI.CriticalDashCooldownEstimate = 2.00
    local criticalDashCooldownSlider = Combat_Section:Slider(
        "Q Cooldown",
        0,
        0.05,
        0.25,
        3.00,
        "s",
        function(v)
            GakuranExtraUI.CriticalDashCooldownEstimate = v
        end
    )
    criticalDashCooldownSlider:Set(2.00)

    GakuranExtraUI.WingChunCounterEscape =
        Combat_Section:Toggle(
            "Wing Chun Counter Fake Wiff",
            false
        )

    GakuranExtraUI.WingChunEscapeHold = 0.18
    local wingChunEscapeSlider = Combat_Section:Slider(
        "Fake Wiff Time",
        0,
        0.01,
        0.08,
        0.35,
        "s",
        function(v)
            GakuranExtraUI.WingChunEscapeHold = v
        end
    )
    wingChunEscapeSlider:Set(0.18)

    GakuranExtraUI.CriticalAimLock =
        Combat_Section:Toggle("Crit Aim", false)

    GakuranExtraUI.CriticalAimRange = 12
    local criticalAimRangeSlider = Combat_Section:Slider(
        "Crit Aim Range",
        12,
        1,
        4,
        30,
        "studs",
        function(v)
            GakuranExtraUI.CriticalAimRange = v
        end
    )
    criticalAimRangeSlider:Set(12)

    -- Movement
    Movement_Section:Label("Z = Shadow Step | B = Shadow Crit")

    GakuranExtraUI.ShadowStepFDelay = 0.000
    GakuranExtraUI.ShadowStepHold = 0.035
    GakuranExtraUI.ShadowCriticalDelay = 0.255
    GakuranExtraUI.ShadowCriticalHold = 0.080

    GakuranExtraUI.ShadowFDelaySlider = Movement_Section:Slider(
        "Q > F Delay", 0, 0.005, 0, 0.080, "s",
        function(v)
            GakuranExtraUI.ShadowStepFDelay = v
        end
    )
    GakuranExtraUI.ShadowFDelaySlider:Set(0.000)

    GakuranExtraUI.ShadowHoldSlider = Movement_Section:Slider(
        "Q+F Hold", 0, 0.005, 0.010, 0.120, "s",
        function(v)
            GakuranExtraUI.ShadowStepHold = v
        end
    )
    GakuranExtraUI.ShadowHoldSlider:Set(0.035)

    GakuranExtraUI.ShadowCriticalDelaySlider = Movement_Section:Slider(
        "R Delay", 0, 0.005, 0.030, 0.300, "s",
        function(v)
            GakuranExtraUI.ShadowCriticalDelay = v
        end
    )
    GakuranExtraUI.ShadowCriticalDelaySlider:Set(0.255)

    GakuranExtraUI.ShadowCriticalHoldSlider = Movement_Section:Slider(
        "R Hold", 0, 0.005, 0.030, 0.200, "s",
        function(v)
            GakuranExtraUI.ShadowCriticalHold = v
        end
    )
    GakuranExtraUI.ShadowCriticalHoldSlider:Set(0.080)

    GakuranExtraUI.ShadowStepAction =
        Movement_Section:Toggle("Shadow Step", false)

    GakuranExtraUI.ShadowStepAction:AddKeybind(
        "z",
        "Hold",
        function(active)
            if not active then return end

            if not GakuranExtraUI.ShadowStepAction
                or not GakuranExtraUI.ShadowStepAction.Get
                or not GakuranExtraUI.ShadowStepAction:Get() then
                return
            end

            local fn = rawget(_G, "__GakuranShadowStep")
            if fn then
                fn()
            else
                print("[Shadow Step] runtime is not ready")
            end
        end
    )
    GakuranExtraUI.KeybindControls["Shadow Step"] = GakuranExtraUI.ShadowStepAction

    GakuranExtraUI.ShadowCriticalAction =
        Movement_Section:Toggle("Shadow Crit", false)

    GakuranExtraUI.ShadowCriticalAction:AddKeybind(
        "b",
        "Hold",
        function(active)
            if not active then return end

            if not GakuranExtraUI.ShadowCriticalAction
                or not GakuranExtraUI.ShadowCriticalAction.Get
                or not GakuranExtraUI.ShadowCriticalAction:Get() then
                return
            end

            local fn = rawget(_G, "__GakuranShadowStepCritical")
            if fn then
                fn()
            else
                print("[Shadow Step] critical runtime is not ready")
            end
        end
    )
    GakuranExtraUI.KeybindControls["Shadow Crit"] = GakuranExtraUI.ShadowCriticalAction

    -- Performance
    GakuranExtraUI.LowLagMode =
        Performance_Section:Toggle("Low Lag Mode", true)

    GakuranExtraUI.TargetHealthToggle =
        Performance_Section:Toggle("Opponent HP", false)
    GakuranExtraUI.TargetHealthRange = 75
    GakuranExtraUI.TargetHealthRangeSlider =
        Performance_Section:Slider(
            "HP View Range",
            75,
            25,
            25,
            2000,
            " studs",
            function(v)
                GakuranExtraUI.TargetHealthRange = v
            end
        )
    GakuranExtraUI.TargetHealthRangeSlider:Set(75)

    GakuranExtraUI.PersonalHealthToggle =
        Performance_Section:Toggle("Personal HP", false)

    -- Timing
    TimingDiag_Section:Label("Self-test: clear, record, fight, stop, then copy.")

    local timingStyleOptions = {"All Styles"}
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
        if a == "All Styles" then return true end
        if b == "All Styles" then return false end
        return a < b
    end)

    GakuranExtraUI.DiagStyleFilter = "All Styles"
    local timingStyleDropdown = TimingDiag_Section:Dropdown(
        "Style",
        nil,
        timingStyleOptions,
        false,
        function(list)
            GakuranExtraUI.DiagStyleFilter =
                list and list[1] or "All Styles"
        end
    )
    timingStyleDropdown:Set({"All Styles"})

    GakuranExtraUI.DiagToggle =
        TimingDiag_Section:Toggle("Record Test Logs", false)


    TimingDiag_Section:Button("Copy Test Logs", function()
        local fn = rawget(_G, "__GakuranTimingDiagnosticsCopy")
        if fn then
            fn()
        else
            print("[TIMING-DIAG] diagnostics runtime is not ready")
        end
    end)

    TimingDiag_Section:Button("Clear Test Logs", function()
        local fn = rawget(_G, "__GakuranTimingDiagnosticsClear")
        if fn then
            fn()
        end
    end)

    TimingDiag_Section:Divider("Grapple Diagnostics")
    GakuranExtraUI.GrappleTraceToggle = TimingDiag_Section:Toggle("Record Grapple Trace", false, function(on)
        local trace = GakuranExtraUI.GrappleTrace
        if not trace then
            print("[Grapple Trace] Runtime is not ready yet.")
            return
        end
        if on then
            if not trace.Start() and GakuranExtraUI.GrappleTraceToggle then
                GakuranExtraUI.GrappleTraceToggle:Set(false)
            end
        else
            trace.Stop("stopped by user")
        end
    end)
    if GakuranExtraUI.GrappleTraceToggle.item then
        GakuranExtraUI.GrappleTraceToggle.item.noSave = true
    end
    TimingDiag_Section:Button("Copy Grapple Trace", function()
        local trace = GakuranExtraUI.GrappleTrace
        if trace then trace.Copy() else print("[Grapple Trace] Runtime is not ready yet.") end
    end)

    TimingDiag_Section:Divider("Timing Learner")

    GakuranExtraUI.LearningToggle =
        TimingDiag_Section:Toggle("Timing Learner", false)

    TimingDiag_Section:Button("Copy Learned Timings", function()
        local fn = rawget(_G, "__GakuranLearningCopy")
        if fn then
            fn()
        end
    end)

    TimingDiag_Section:Button("Reset Learned Timings", function()
        local fn = rawget(_G, "__GakuranLearningReset")
        if fn then
            fn()
        end
    end)
    

    AP_Section:Divider("Conditions")

    TargetFacingYou = AP_Section:Toggle("Target facing you", false)
    YouFacingTarget = AP_Section:Toggle("You facing target", true)
end

-- 2. Global Configurations Section
local function CreateGlobalConfigSection()
    ParryDebugToggle = Config_Section:Toggle("Debug Parry", false)

    
    
    local Range = Config_Section:Slider("Auto Parry Range", 40, 0.1, 7, 80, "", function(v)
        AutoParryRange = v
    end)
    Range:Set(AutoParryRange)

    local Probability = Config_Section:Slider("Probability To Parry", 100, 1, 1, 100, "%", function(v)
        ProbabilityToParry = v
    end)
    Probability:Set(ProbabilityToParry)

end

-- 3. Default timing section (created after the style editor so the Config tab
-- lays out as Reaction Times, Style Editor, Default Configuration)
local function CreateDefaultTimingSection()
    local DefaultSection = Config_Tab:Section("Default Configuration", "Right")

    local Offset = DefaultSection:Slider("Parry offset", 0, 0.001, -0.2, 0.2, "s", function(v)
        ParryOffset = v
    end)
    Offset:Set(ParryOffset)

    DefaultSection:Label("Positive moves window forward (parry later), Negative moves it backward (parry earlier)")

    PingCompensateToggle = DefaultSection:Toggle("Ping Compensation", true)

    DefaultSection:Divider("Window")

    local Window = DefaultSection:Slider("Default Parry Window", 0.2, 0.01, 0, 1, "", function(v)
        ParryWindow = v
    end)
    Window:Set(ParryWindow)
end

-- 3. Folders Section
local function CreateFoldersSection()
    TargetPool_Text = Folders_Section:Label("Target Pool: NO TARGETS FOUND") 

    local folders = GetAllFoldersInWorkspace()

    local Range = Folders_Section:Slider("Max Cycle Range", 10, 1, 7, 50, "", function(v)
        MaxCycleRange = v
    end)
    Range:Set(MaxCycleRange)

    Folders_Section:Toggle("Include Local Character", false, function(on)
        IncludeLocalCharacter = on
        UpdateTargetPoolSection()   
    end)

    local FolderCombo = Folders_Section:Dropdown("Live Folder", nil, folders, false, function(list)
        SelectedFolder = list[1]
        UpdateTargetPoolSection()
    end)

    if game.Workspace:FindFirstChild("Players") then  
        FolderCombo:Set({"Players"})
    elseif game.Workspace:FindFirstChild("Live") then 
        FolderCombo:Set({"Live"})
    end

    print("[UI] Folders Section Created")
end

-- 4. Logging & Clipboard Section
local function CreateClipboardSection()
    LoggedText = ClipboardSection:Label("Logged Ids: ?")
    IgnoredText = ClipboardSection:Label("Ignored Ids: ?")

    ClipboardSection:Toggle("Damage Logs", false, function(on)
        if ToggleDamageLogger then
            ToggleDamageLogger(on)
        else
            PendingDamageLoggerState = on
        end
    end)

    local function ignoreUnknowns()
        SetClipboardIgnoreList()
        AnimationsLoggedCache = {}
        AnimationsLoggedOrder = {}
        UpdateClipboardSection()
    end

    local function copyLogged()
        SetClipboardLoggedCache()
    end

    local function clearCache()
        AnimationsLoggedCache = {}
        AnimationsLoggedOrder = {}
        UpdateClipboardSection()
    end

    local row = ClipboardSection:Button("Ignore unknowns", ignoreUnknowns)
    local folded = false
    if row and row.AddButton then
        folded = pcall(function()
            row:AddButton("Copy logged", copyLogged)
            row:AddButton("Clear cache", clearCache)
        end)
    end
    if not folded then
        ClipboardSection:Button("Copy logged", copyLogged)
        ClipboardSection:Button("Clear cache", clearCache)
    end
end

_G.__GakuranSharedConfigManager =
    _G.__GakuranSharedConfigManager
    or {
        Format = "GakuranTimingConfig",
        Version = 4,
        Folder = "GakuranConfigs",
        ProfilePrefix = "Gakuran_",
        Selected = "Experimental Later",
        PendingName = "MyConfig",
        BasicTimings = nil,
        ExperimentalTimings = nil,
        SConfig = nil,
        Dropdown = nil,
        NameBox = nil,
    }

_G.__GakuranSharedConfigManager.Version = 5
_G.__GakuranSharedConfigManager.AppliedName = nil
_G.__GakuranSharedConfigManager.DataVersion = "7.10.61"
_G.__GakuranSharedConfigManager.StateFile = "GakuranConfigs/_gakuran_state.json"
_G.__GakuranSharedConfigManager.NativeFolder = "auto_parry_builder"
_G.__GakuranSharedConfigManager.AnimationIdAliases = GakuranAnimationIdAliases

function _G.__GakuranSharedConfigManager.Notify(title, message)
    local ok =
        pcall(function()
            UI_Library:Notify(
                tostring(title or "Config"),
                tostring(message or "")
            )
        end)

    if not ok then
        print(
            "[Gakuran Config] "
                .. tostring(title or "Config")
                .. ": "
                .. tostring(message or "")
        )
    end
end

function _G.__GakuranSharedConfigManager.EnableBuiltinPingCompensation()
    if PingCompensateToggle
        and PingCompensateToggle.Set then

        pcall(function()
            PingCompensateToggle:Set(true)
        end)
    end
end

-- The UI library normally writes bindings to a companion JSON profile. That
-- profile can be missing or ignored on some executor filesystem builds, so
-- named Gakuran configs also keep their bindings in the portable .lua file.
function _G.__GakuranSharedConfigManager.SaveState()
    if type(writefile) ~= "function" then return false end
    local manager = _G.__GakuranSharedConfigManager

    return pcall(function()
        if type(isfolder) == "function"
            and type(makefolder) == "function"
            and not isfolder(manager.Folder) then
            makefolder(manager.Folder)
        end

        local data = {
            Selected = tostring(manager.Selected or ""),
            AppliedName = manager.AppliedName and tostring(manager.AppliedName) or nil,
            Version = tostring(manager.DataVersion or ""),
        }

        writefile(manager.StateFile, game:GetService("HttpService"):JSONEncode(data))
    end)
end

function _G.__GakuranSharedConfigManager.ReadState()
    local manager = _G.__GakuranSharedConfigManager
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return nil end

    local ok, data = pcall(function()
        if not isfile(manager.StateFile) then return nil end
        return game:GetService("HttpService"):JSONDecode(readfile(manager.StateFile))
    end)

    if not ok or type(data) ~= "table" then return nil end
    return data
end

function _G.__GakuranSharedConfigManager.CaptureKeybinds()
    local captured = {}

    for name, control in pairs(GakuranExtraUI.KeybindControls or {}) do
        local handle = control and control.keyHandle
        local binding = handle and handle.keybind
        local key = binding and binding.value

        if binding and (key == nil or (type(key) == "string" and #key <= 32)) then

            captured[tostring(name)] = {
                Key = key or "",
                Mode = tostring(binding.mode or "Toggle"),
            }
        end
    end

    return captured
end

function _G.__GakuranSharedConfigManager.ApplyKeybinds(bindings)
    if type(bindings) ~= "table" then
        return 0
    end

    local applied = 0

    for name, saved in pairs(bindings) do
        local control = (GakuranExtraUI.KeybindControls or {})[
            tostring(name)
        ]
        local handle = control and control.keyHandle
        local key = type(saved) == "table" and (
            saved.Key or saved.key or saved[1]
        ) or nil
        local mode = type(saved) == "table" and (
            saved.Mode or saved.mode or saved[2]
        ) or nil

        if handle
            and handle.Set
            and type(key) == "string"
            and #key <= 32 then

            local ok = pcall(function()
                handle:Set(key, mode)
            end)

            if ok then
                applied += 1
            end
        end
    end

    return applied
end

do
    local manager = _G.__GakuranSharedConfigManager
    local fields = {
        {name = "Enabled", label = "Auto R", legacyLabel = "Auto R", kind = "boolean"},
        {name = "HeavyReadyAlert", label = "Heavy Ready alert", kind = "boolean"},
        {name = "AllowStaleCooldown", label = "Recover stale cooldown flag", kind = "boolean"},
        {name = "StrictPlaybackState", label = "Strict playback flag (experimental)", kind = "boolean"},
        {name = "HitRange", label = "R range", legacyLabel = "R range", kind = "number", minimum = 4, maximum = 15},
        {name = "RLeadSeconds", label = "R early lead", legacyLabel = "R early lead", kind = "number", minimum = 0.15, maximum = 0.40},
        {name = "CooldownSeconds", label = "Base R fallback", legacyLabel = "R cooldown fallback", kind = "number", minimum = 6, maximum = 14},
    }

    function manager.ValidateAutoRSettings(values)
        if values == nil then return nil end
        assert(type(values) == "table", "Auto R settings must be a table.")
        local validated, known = {}, {}
        for _, field in ipairs(fields) do
            known[field.name] = true
            local value = values[field.name]
            if value ~= nil then
                assert(type(value) == field.kind, "Invalid Auto R setting " .. field.name .. ".")
                if field.kind == "number" then
                    assert(value == value and value >= field.minimum and value <= field.maximum,
                        "Auto R setting is out of range: " .. field.name .. ".")
                end
                validated[field.name] = value
            end
        end
        for name in pairs(values) do
            assert(known[name], "Unknown Auto R setting " .. tostring(name) .. ".")
        end
        return validated
    end

    function manager.CaptureAutoRSettings()
        local runtime = rawget(_G, "__GakuranAutoR")
        local controls = runtime and runtime.SettingsControls
        if not controls then return nil end
        local values = {}
        for _, field in ipairs(fields) do
            local control = controls[field.name]
            assert(control and type(control.Get) == "function", "Auto R control is unavailable: " .. field.label)
            values[field.name] = control:Get()
        end
        return manager.ValidateAutoRSettings(values)
    end

    local function applyValues(runtime, values)
        for _, field in ipairs(fields) do
            local value = values[field.name]
            if value ~= nil and field.name ~= "Enabled" then
                local control = runtime.SettingsControls[field.name]
                control:Set(value)
                local actual = control:Get()
                if field.kind == "number" then
                    assert(type(actual) == "number" and math.abs(actual - value) < 0.00000001,
                        "Could not restore Auto R control " .. field.label)
                else
                    assert(actual == value, "Could not restore Auto R control " .. field.label)
                end
            end
        end
        -- Some UI loaders update visible flags without invoking the control callback.
        -- Keep each runtime value synchronized with the restored visible control.
        local controls = runtime.SettingsControls
        runtime.Config.AllowStaleCooldown = controls.AllowStaleCooldown:Get()
        runtime.Config.StrictPlaybackState = controls.StrictPlaybackState:Get()
        runtime.Config.HitRange = controls.HitRange:Get()
        local lead = controls.RLeadSeconds:Get()
        runtime.Config.RLeadSeconds = lead
        runtime.Config.WingChunLeadSeconds = lead
        runtime.Config.AliLeadSeconds = lead
        runtime.Config.CooldownSeconds = controls.CooldownSeconds:Get()
        if values.Enabled ~= nil then
            controls.Enabled:Set(values.Enabled)
            assert(controls.Enabled:Get() == values.Enabled, "Could not restore Auto R toggle.")
        end
        if values.Enabled ~= nil or runtime.Enabled ~= controls.Enabled:Get() then
            runtime:SetEnabled(controls.Enabled:Get(), true)
        end
    end

    function manager.ApplyAutoRSettings(values)
        if values == nil then return true end
        local valid, settings = pcall(manager.ValidateAutoRSettings, values)
        if not valid then
            manager.Notify("Config Error", tostring(settings))
            return false
        end
        if next(settings) == nil then return true end
        local runtime = rawget(_G, "__GakuranAutoR")
        if not runtime or not runtime.SettingsControls or type(runtime.SetEnabled) ~= "function" then
            manager.Notify("Config Error", "Auto R settings are unavailable. The profile was not applied.")
            return false
        end
        local captured, previous = pcall(manager.CaptureAutoRSettings)
        if not captured then
            manager.Notify("Config Error", tostring(previous))
            return false
        end
        local applied, detail = pcall(applyValues, runtime, settings)
        if not applied then
            local restored = pcall(applyValues, runtime, previous)
            manager.Notify("Config Error", restored and tostring(detail)
                or "Auto R restore failed and its previous controls could not be restored.")
            return false
        end
        return true
    end

    function manager.WriteAutoRNativeSettings(native)
        local values = manager.CaptureAutoRSettings()
        if not values then return native end
        for _, field in ipairs(fields) do
            native.flags["Auto R.Universal Auto-R." .. field.label] = values[field.name]
        end
        return native
    end

    function manager.ReadNativeAutoRSettings(configName)
        if type(readfile) ~= "function" or type(isfile) ~= "function" then return nil, true end
        local path = manager.NativeFolder .. "/" .. manager.NativeName(configName) .. ".json"
        local exists, present = pcall(isfile, path)
        if not exists then return nil, false end
        if not present then return nil, true end
        local ok, settings = pcall(function()
            local native = game:GetService("HttpService"):JSONDecode(readfile(path))
            local values = {}
            assert(type(native) == "table" and type(native.flags) == "table", "Invalid native UI settings.")
            for _, field in ipairs(fields) do
                local value = native.flags["Auto R.Universal Auto-R." .. field.label]
                if value == nil and field.legacyLabel then
                    value = native.flags["Auto R.Minimal Auto-R." .. field.legacyLabel]
                end
                if value ~= nil then values[field.name] = value end
            end
            return manager.ValidateAutoRSettings(values)
        end)
        if not ok then
            manager.Notify("Config Error", "Could not read Auto R settings from the companion profile.")
            return nil, false
        end
        if next(settings) == nil then return nil, true end
        return settings, true
    end

    function manager.LoadNativeAutoRSettings(configName)
        local settings, ok = manager.ReadNativeAutoRSettings(configName)
        if not ok then return false end
        if not settings then return true end
        local runtime = rawget(_G, "__GakuranAutoR")
        if not runtime or not runtime.SettingsControls then return true end
        return manager.ApplyAutoRSettings(settings)
    end
    function manager.SerializeAutoRSettings(previous)
        local values = manager.CaptureAutoRSettings()
        if values == nil then values = previous and previous.AutoR end
        values = manager.ValidateAutoRSettings(values)
        if not values then return nil end
        local lines = {"    AutoR = {"}
        for _, field in ipairs(fields) do
            if values[field.name] ~= nil then
                lines[#lines + 1] = "        " .. field.name .. " = " .. tostring(values[field.name]) .. ","
            end
        end
        lines[#lines + 1] = "    },"
        return table.concat(lines, "\n")
    end
end

function _G.__GakuranSharedConfigManager.LoadNativeKeybinds(configName)
    if type(readfile) ~= "function"
        or type(isfile) ~= "function" then

        return 0
    end

    local path =
        tostring(
            _G.__GakuranSharedConfigManager.NativeFolder
            or "auto_parry_builder"
        )
        .. "/"
        .. _G.__GakuranSharedConfigManager.NativeName(configName)
        .. ".json"

    local existsOk, exists = pcall(isfile, path)
    if not existsOk or not exists then
        return 0
    end

    local readOk, raw = pcall(readfile, path)
    if not readOk or type(raw) ~= "string" then
        return 0
    end

    local decodeOk, data = pcall(function()
        return game:GetService("HttpService"):JSONDecode(raw)
    end)

    if not decodeOk or type(data) ~= "table" then
        return 0
    end

    if type(data.keybinds) ~= "table" then return 0 end
    -- Older native profiles use the full UI path. Preserve an explicit short-name entry if both exist.
    local bindings = table.clone(data.keybinds)
    local paths = {
        ["Auto Parry"] = "Auto Parry.Settings.Auto Parry",
        ["Snap Lock"] = "Combat.Combat.Snap Lock",
        ["Shadow Crit"] = "Combat.Movement.Shadow Crit",
        ["Shadow Step"] = "Combat.Movement.Shadow Step",
    }
    for name, fullPath in pairs(paths) do
        if bindings[name] == nil then bindings[name] = bindings[fullPath] end
    end
    return _G.__GakuranSharedConfigManager.ApplyKeybinds(bindings)
end

function _G.__GakuranSharedConfigManager.SortedAnimationIds()
    local ids = {}

    for animationId, info in pairs(GameConfig or {}) do
        if type(info) == "table"
            and (
                info.DisplayName ~= nil
                or info.Style ~= nil
            ) then

            ids[#ids + 1] =
                tostring(animationId)
        end
    end

    table.sort(ids)
    return ids
end

function _G.__GakuranSharedConfigManager.CaptureTimings()
    local timings = {}

    for _, animationId
        in ipairs(
            _G.__GakuranSharedConfigManager.SortedAnimationIds()
        ) do

        local info =
            GameConfig[animationId]

        if type(info) == "table" then
            local reaction =
                tonumber(
                    info.ReactionTime
                    or info.DefaultReactionTime
                    or DefaultReactionTime
                )

            if reaction ~= nil then
                timings[animationId] =
                    reaction
            end
        end
    end

    return timings
end

function _G.__GakuranSharedConfigManager.CaptureBasic()
    if _G.__GakuranSharedConfigManager.BasicTimings then
        return
    end

    _G.__GakuranSharedConfigManager.BasicTimings =
        _G.__GakuranSharedConfigManager.CaptureTimings()

    _G.__GakuranBasicTimingConfig =
        _G.__GakuranSharedConfigManager.BasicTimings
end

function _G.__GakuranSharedConfigManager.BuildExperimental()
    _G.__GakuranSharedConfigManager.CaptureBasic()

    if _G.__GakuranSharedConfigManager.ExperimentalTimings then
        return _G.__GakuranSharedConfigManager.ExperimentalTimings
    end

    local overrides = {
        AliAnims = {
            -- Keep the user-verified Ali heavy timing exact in both presets.
            ["M2"] = 0,
            ["M2Right"] = 0,
        },
        BasicAnims = {
            ["4thM1"] = 0.018,
        },
        BoxingAnims = {
            ["1stM1"] = 0.005,
            ["2ndM1"] = 0.002,
            ["3rdM1"] = 0.002,
            ["4thM1"] = 0.012,
            ["M2"] = 0,
        },
        CQCAnims = {
            -- Match the reference CQC table exactly in both presets.
            ["1stM1"] = 0,
            ["2ndM1"] = 0,
            ["3rdM1"] = 0,
            ["4thM1"] = 0,
        },
        HakariAnims = {
            ["1stM1"] = 0.009,
            ["2ndM1"] = 0.010,
            ["3rdM1"] = 0.002,
            ["4thM1"] = 0.010,
        },
        KarateAnims = {
            ["3rdM1"] = 0.018,
        },
        KickboxingAnims = {
            -- User-verified set is locked identically across both presets.
            ["1stM1"] = 0,
            ["2ndM1"] = 0,
            ["3rdM1"] = 0,
            ["4thM1"] = 0,
            ["M2"] = 0,
        },
        KyokushinAnims = {
            -- User-verified set is locked identically across both presets.
            ["1stM1"] = 0,
            ["2ndM1"] = 0,
            ["3rdM1"] = 0,
            ["4thM1"] = 0,
            ["M2"] = 0,
        },
        MuayThaiAnims = {
            -- v7.8 test median: successful M2 input landed about 19ms later
            -- than block-only input. Add 13ms before the observed 1.1276
            -- height multiplier, producing a conservative ~15ms live shift.
            ["M2"] = 0.023,
        },
    }

    local timings = {}

    for animationId, basicValue in pairs(
        _G.__GakuranSharedConfigManager.BasicTimings
    ) do
        local info = GameConfig[animationId]
        local delta = 0.010

        if type(info) == "table" and info.ParryFunction then
            delta = 0
        elseif type(info) == "table" then
            local styleOverrides =
                overrides[tostring(info.Style or "")]

            if styleOverrides then
                delta = styleOverrides[
                    tostring(info.DisplayName or "")
                ] or delta
            end
        end

        timings[animationId] = math.clamp(
            (tonumber(basicValue) or DefaultReactionTime) + delta,
            0,
            1
        )
    end

    _G.__GakuranSharedConfigManager.ExperimentalTimings = timings
    _G.__GakuranExperimentalTimingConfig = timings
    return timings
end

-- Third built-in preset: exact values from the user-provided S Config.
function _G.__GakuranSharedConfigManager.BuildSConfig()
    local manager = _G.__GakuranSharedConfigManager
    manager.CaptureBasic()

    local config = {
        Name = "S Config",
        Timings = {
            ["http://www.roblox.com/asset/?id=125750702"] = 0.310000, -- Debug | M1
            ["rbxassetid://100249628136368"] = 0.180000, -- HakariAnims | 2ndM1
            ["rbxassetid://100661797632126"] = 0.150000, -- BasicAnims | 1stM1
            ["rbxassetid://101160496635774"] = 0.150000, -- HakariAnims | 3rdM1
            ["rbxassetid://101619248052969"] = 0.110000, -- HakariOtherAnims | M2
            ["rbxassetid://101740002500802"] = 0.330000, -- CapoeiraAnims | M2
            ["rbxassetid://103211517133243"] = 0.130000, -- AliAnims | 1stM1
            ["rbxassetid://103586798765773"] = 0.150000, -- KureAnims | 4thM1
            ["rbxassetid://103717575086418"] = 0.110000, -- MuayThaiAnims | 3rdM1
            ["rbxassetid://104182477186843"] = 0.100000, -- CQCAnims | M2
            ["rbxassetid://104356393941647"] = 0.220000, -- AliAnims | 3rdM1
            ["rbxassetid://107365196082362"] = 0.335000, -- KyokushinAnims | 4thM1
            ["rbxassetid://108157433609067"] = 0.125000, -- KyokushinAnims | 1stM1
            ["rbxassetid://109134308246065"] = 0.230000, -- KickboxingAnims | 3rdM1
            ["rbxassetid://109354190051977"] = 0.110000, -- MishimaAnims | 4thM1
            ["rbxassetid://109925400698635"] = 0.120000, -- AliAnims | 4thM1
            ["rbxassetid://110917888708142"] = 0.110000, -- MuayThaiAnims | 1stM1
            ["rbxassetid://111506889308405"] = 0.260000, -- LethweiAnims | 2ndM1
            ["rbxassetid://111648334200984"] = 0.180000, -- KickboxingAnims | 2ndM1
            ["rbxassetid://112809686330315"] = 0.225000, -- CQCAnims | 2ndM1
            ["rbxassetid://113163488521792"] = 0.210000, -- StrikerAnims | 1stEHit
            ["rbxassetid://113531813891302"] = 0.150000, -- MishimaAnims | M2
            ["rbxassetid://113719263885794"] = 0.110000, -- HakariOtherAnims | 2ndM1
            ["rbxassetid://115207134396914"] = 0.160000, -- WrestlingAnims | 3rdM1
            ["rbxassetid://116344736444569"] = 0.120000, -- MishimaAnims | 3rdM1
            ["rbxassetid://117315538657801"] = 0.150000, -- BasicAnims | 2ndM1
            ["rbxassetid://119415047601579"] = 0.180000, -- KickboxingAnims | M2
            ["rbxassetid://121264916189386"] = 0.060000, -- StrikerAnims | 3rdM1
            ["rbxassetid://122451562066756"] = 0.060000, -- StrikerAnims | 4thM1
            ["rbxassetid://122564675454774"] = 0.110000, -- MishimaAnims | 1stM1
            ["rbxassetid://123215666398014"] = 0.150000, -- HakariAnims | 1stM1
            ["rbxassetid://123237866254734"] = 0.290000, -- KickboxingAnims | 4thM1
            ["rbxassetid://124288660244802"] = 0.110000, -- MishimaAnims | 2ndM1
            ["rbxassetid://124808151650835"] = 0.160000, -- WrestlingAnims | 1stM1
            ["rbxassetid://125237241325107"] = 0.070000, -- WingChun | M2
            ["rbxassetid://125556631043249"] = 0.060000, -- StrikerAnims | 4thM1
            ["rbxassetid://125933371385645"] = 0.060000, -- StrikerAnims | 4thEHit
            ["rbxassetid://126293618060007"] = 0.190000, -- StrikerAnims | 2ndEHit
            ["rbxassetid://126463147281440"] = 0.170000, -- BoxingAnims | 3rdM1
            ["rbxassetid://126612786608030"] = 0.110000, -- HakariOtherAnims | 1stM1
            ["rbxassetid://126845586831338"] = 0.290000, -- LethweiAnims | 1stM1
            ["rbxassetid://127465095270110"] = 0.280000, -- CapoeiraAnims | 2ndM1
            ["rbxassetid://127487637547915"] = 0.290000, -- KarateAnims | 4thM1
            ["rbxassetid://127679697578124"] = 0.170000, -- KickboxingAnims | 1stM1
            ["rbxassetid://127941398150401"] = 0.260000, -- SluggerAnims | 3rdM1
            ["rbxassetid://128246407698779"] = 0.120000, -- KureAnims | M2
            ["rbxassetid://80822959210741"] = 0.620000, -- KyokushinAnims | M2
            ["rbxassetid://128600830397859"] = 0.310000, -- StrikerAnims | StrikerFeint
            ["rbxassetid://128921678079615"] = 0.100000, -- BoxingAnims | M2
            ["rbxassetid://105797842508593"] = 0.000000, -- BoxingAnims | Awakened M2
            ["rbxassetid://129031831390386"] = 0.158000, -- BasicAnims | 4thM1
            ["rbxassetid://130903067566077"] = 0.120000, -- WingChun | 2ndM1
            ["rbxassetid://132840225082238"] = 0.210000, -- StrikerAnims | 1stM1
            ["rbxassetid://132913269853139"] = 0.190000, -- BoxingAnims | 1stM1
            ["rbxassetid://135699957281468"] = 0.470000, -- WingChun | 4thM1
            ["rbxassetid://136305578634960"] = 0.110000, -- HakariOtherAnims | 3rdM1
            ["rbxassetid://136346659171696"] = 0.160000, -- KarateAnims | 1stM1
            ["rbxassetid://136830198456192"] = 0.110000, -- MuayThaiAnims | 2ndM1
            ["rbxassetid://137514920199894"] = 0.160000, -- KarateAnims | 2ndM1
            ["rbxassetid://139503477666199"] = 0.120000, -- WingChun | 3rdM1
            ["rbxassetid://139691512657916"] = 0.140000, -- KyokushinAnims | 2ndM1
            ["rbxassetid://72779501873271"] = 0.210000, -- KarateAnims | 3rdM1
            ["rbxassetid://74020075116139"] = 0.200000, -- WrestlingAnims | 4thM1
            ["rbxassetid://74337052553355"] = 0.190000, -- StrikerAnims | 2ndM1
            ["rbxassetid://137299369381761"] = 0.380000, -- MuayThaiAnims | M2
            ["rbxassetid://124394929276448"] = 0.380000, -- MuayThaiAnims | Awakened M2
            ["rbxassetid://75394567475187"] = 0.310000, -- CQCAnims | 4thM1
            ["rbxassetid://75666664304014"] = 0.200000, -- BoxingAnims | 4thM1
            ["rbxassetid://75725487794798"] = 0.160000, -- KureAnims | 3rdM1
            ["rbxassetid://76033376851583"] = 0.180000, -- BoxingAnims | 2ndM1
            ["rbxassetid://76458394174684"] = 0.220000, -- HakariAnims | 4thM1
            ["rbxassetid://78127273702521"] = 0.200000, -- HakariAnims | M2
            ["rbxassetid://82076026376495"] = 0.200000, -- HakariAnims | Awakened M2
            ["rbxassetid://137954350192006"] = 0.200000, -- HakariAnims | Blackflash M2
            ["rbxassetid://78852386182257"] = 0.290000, -- SluggerAnims | 1stM1
            ["rbxassetid://79017113400162"] = 0.170000, -- CapoeiraAnims | 3rdM1
            ["rbxassetid://79224782278508"] = 0.210000, -- StrikerAnims | 1stM1
            ["rbxassetid://79996486219181"] = 0.160000, -- WrestlingAnims | 2ndM1
            ["rbxassetid://80051878176163"] = 0.225000, -- CQCAnims | 1stM1
            ["rbxassetid://80331331149375"] = 0.310000, -- BasicAnims | M2
            ["rbxassetid://81488798354194"] = 0.410000, -- AliAnims | M2Right
            ["rbxassetid://81747456615347"] = 0.220000, -- LethweiAnims | 4thM1
            ["rbxassetid://82855179231529"] = 0.110000, -- HakariOtherAnims | MomentumM2
            ["rbxassetid://83771012317903"] = 0.150000, -- BasicAnims | 3rdM1
            ["rbxassetid://84100769626105"] = 0.170000, -- KureAnims | 2ndM1
            ["rbxassetid://86882821333237"] = 0.600000, -- SluggerAnims | M2
            ["rbxassetid://88548871262625"] = 0.180000, -- AliAnims | 2ndM1
            ["rbxassetid://88761422474765"] = 0.190000, -- StrikerAnims | 2ndM1
            ["rbxassetid://89039586375625"] = 0.110000, -- HakariOtherAnims | 4thM1
            ["rbxassetid://89598700542051"] = 0.180000, -- KureAnims | 1stM1
            ["rbxassetid://89706363973188"] = 0.270000, -- SluggerAnims | 2ndM1
            ["rbxassetid://90445272780399"] = 0.110000, -- MuayThaiAnims | 4thM1
            ["rbxassetid://91419261625463"] = 0.160000, -- WrestlingAnims | M2
            ["rbxassetid://83352556099235"] = 0.160000, -- WrestlingAnims | Awakened M2
            ["rbxassetid://91953931348325"] = 0.160000, -- CapoeiraAnims | 1stM1
            ["rbxassetid://92831721340116"] = 0.340000, -- AliAnims | M2
            ["rbxassetid://93862547414782"] = 0.250000, -- LethweiAnims | 3rdM1
            ["rbxassetid://94267870513016"] = 0.170000, -- KyokushinAnims | 3rdM1
            ["rbxassetid://94976161225956"] = 0.120000, -- WingChun | 1stM1
            ["rbxassetid://116278224437295"] = 0.310000, -- KarateAnims | M2
            ["rbxassetid://84606073717547"] = 0.310000, -- KarateAnims | Awakened M2
            ["rbxassetid://96690751054332"] = 0.190000, -- CQCAnims | 3rdM1
            ["rbxassetid://97696355281722"] = 0.200000, -- SluggerAnims | 4thM1
            ["rbxassetid://98256190530845"] = 0.260000, -- LethweiAnims | M2
            ["rbxassetid://100495393065612"] = 0.260000, -- LethweiAnims | Awakened M2
            ["rbxassetid://98462236639320"] = 0.060000, -- StrikerAnims | 3rdM1
            ["rbxassetid://98872276178039"] = 0.220000, -- CapoeiraAnims | 4thM1
            ["rbxassetid://98893401043795"] = 0.060000, -- StrikerAnims | 3rdEHit
        },
        Keybinds = {
            ["Auto Parry"] = { Key = "f1", Mode = "Toggle" },
            ["Shadow Crit"] = { Key = "b", Mode = "Hold" },
            ["Shadow Step"] = { Key = "z", Mode = "Hold" },
            ["Snap Lock"] = { Key = "rctrl", Mode = "Toggle" },
        },
    }

    -- Carry explicit saved-move timings to replacement IDs before filling defaults.
    for previousId, currentId in pairs(manager.AnimationIdAliases or {}) do
        if config.Timings[currentId] == nil then
            config.Timings[currentId] = config.Timings[previousId]
        end
    end
    -- S Config is a complete preset. Missing entries inherit the saved Original Timings baseline.
    for id, original in pairs(manager.BasicTimings) do
        if config.Timings[id] == nil then config.Timings[id] = original end
    end
    manager.SConfig = config
    _G.__GakuranSConfig = config
    return config
end

function _G.__GakuranSharedConfigManager.ClearLearnedOffsets()
    local reset = rawget(_G, "__GakuranLearningReset")

    if type(reset) == "function" then
        reset(true) -- switching presets must not erase the persisted learner file
    else
        -- Apply may run during startup before the learner runtime is installed.
        -- Remember that a preset was selected so persisted offsets are not
        -- silently layered onto its absolute timing values later.
        _G.__GakuranPresetClearsLearned = true
    end
end

function _G.__GakuranSharedConfigManager.Apply(config, sourceName, syncSliders)
    if type(config) ~= "table" then
        _G.__GakuranSharedConfigManager.Notify(
            "Config Error",
            "Config is not a table."
        )
        return false
    end

    local timings =
        config.Timings
        or config.timings
        or config

    if type(timings) ~= "table" then
        _G.__GakuranSharedConfigManager.Notify(
            "Config Error",
            "No Timings table found."
        )
        return false
    end

    if config.AutoR ~= nil then
        local ok, settings = pcall(_G.__GakuranSharedConfigManager.ValidateAutoRSettings, config.AutoR)
        if not ok then
            _G.__GakuranSharedConfigManager.Notify("Config Error", tostring(settings))
            return false
        end
        local manager = _G.__GakuranSharedConfigManager
        local hasTiming = false
        for id, value in pairs(timings) do
            local originalId = tostring(id)
            local targetId = (manager.AnimationIdAliases or {})[originalId]
            if originalId == "rbxassetid://132891856788045" then targetId = "rbxassetid://105797842508593" end
            if targetId and timings[targetId] ~= nil then continue end
            local reaction = tonumber(value)
            if reaction and reaction == reaction and math.abs(reaction) < math.huge
                and type(GameConfig[targetId or originalId]) == "table" then
                hasTiming = true
                break
            end
        end
        if not hasTiming then
            manager.Notify("Config Error", "No recognized timing values to load.")
            return false
        end
        if not manager.ApplyAutoRSettings(config.AutoR) then return false end
    end

    local applied = 0
    local skipped = 0

    for animationId, value in pairs(timings) do
        animationId = tostring(animationId)
        if animationId == "rbxassetid://132891856788045" then
            -- New explicit values win when both IDs exist in a shared config.
            if timings["rbxassetid://105797842508593"] ~= nil then continue end
            animationId = "rbxassetid://105797842508593"
        end
        local aliases = _G.__GakuranSharedConfigManager.AnimationIdAliases
        local replacementId = aliases and aliases[animationId]
        if replacementId then
            if timings[replacementId] ~= nil then continue end
            animationId = replacementId
        end

        local reaction =
            tonumber(value)

        local info =
            GameConfig[animationId]

        if reaction and reaction == reaction and math.abs(reaction) < math.huge
            and type(info) == "table" then
            if applied == 0 then _G.__GakuranSharedConfigManager.ClearLearnedOffsets() end
            reaction =
                math.clamp(
                    reaction,
                    0,
                    1
                )

            info.ReactionTime =
                reaction

            info.DefaultReactionTime =
                nil

            local slider =
                AnimationIdSliders
                and AnimationIdSliders[animationId]

            if syncSliders ~= false
                and slider
                and slider.Set then
                pcall(function()
                    slider:Set(reaction)
                end)
            end

            applied += 1
        else
            skipped += 1
        end
    end

    if applied == 0 then
        _G.__GakuranSharedConfigManager.Notify("Timing Config", "No recognized timing values to load.")
        return false
    end

    local keybindsApplied =
        _G.__GakuranSharedConfigManager.ApplyKeybinds(
            config.Keybinds or config.keybinds
        )

    _G.__GakuranSharedConfigManager.AppliedName = tostring(sourceName or config.Name or "shared config")
    _G.__GakuranSharedConfigManager.Notify(
        "Timing Config",
        string.format(
            "Loaded %s | %d timings, %d skipped, %d keybinds restored",
            tostring(
                sourceName
                or config.Name
                or "shared config"
            ),
            applied,
            skipped,
            keybindsApplied
        )
    )

    return applied > 0
end

function _G.__GakuranSharedConfigManager.FileProfileName(value)
    if type(value) ~= "string" or value == "" or #value > 220
        or value:match("^%s*$") or value:find('[<>:"/\\|%?%*%c]')
        or value == "." or value == ".." or value:match("[%. ]$") then
        return nil
    end
    local folded = value:lower()
    local stem = folded:match("^[^%.]+") or folded
    if folded == "basic" or folded == "original timings" or folded == "experimental later"
        or folded == "s config" or stem == "con" or stem == "prn" or stem == "aux"
        or stem == "nul" or stem:match("^com[1-9]$") or stem:match("^lpt[1-9]$") then
        return nil
    end
    return value
end

function _G.__GakuranSharedConfigManager.SanitizeName(value)
    -- Only the display/export label has a default. File operations require an exact name.
    return _G.__GakuranSharedConfigManager.FileProfileName(value) or "Custom"
end

function _G.__GakuranSharedConfigManager.EnsureFolder()
    if type(isfolder) == "function" then
        local ok, exists =
            pcall(
                isfolder,
                _G.__GakuranSharedConfigManager.Folder
            )

        if ok and exists then
            return true
        end
    end

    if type(makefolder) == "function" then
        local ok =
            pcall(
                makefolder,
                _G.__GakuranSharedConfigManager.Folder
            )

        if ok then
            return true
        end
    end

    -- Some executors create the folder implicitly after the first write.
    -- Return true when writefile exists so SaveNamed can still try.
    return type(writefile) == "function"
end

local PROFILE_EXTENSIONS = {"lua", "txt", "json"}

function _G.__GakuranSharedConfigManager.ResolveProfileExtension()
    local manager = _G.__GakuranSharedConfigManager

    if type(manager.ProfileExtension) == "string" then
        return manager.ProfileExtension
    end

    manager.ProfileExtension = "lua"

    if type(writefile) ~= "function" then
        return manager.ProfileExtension
    end

    manager.EnsureFolder()

    for _, extension in ipairs(PROFILE_EXTENSIONS) do
        local probe = manager.Folder .. "/_probe." .. extension
        local wrote = false

        if pcall(writefile, probe, "1") then
            if type(readfile) == "function" then
                local okRead, value = pcall(readfile, probe)
                wrote = okRead and value == "1"
            else
                wrote = true
            end
        end

        if type(delfile) == "function" then
            pcall(delfile, probe)
        end

        if wrote then
            manager.ProfileExtension = extension
            break
        end
    end

    if manager.ProfileExtension ~= "lua" then
        print("[Gakuran Config] saving profiles as ." .. manager.ProfileExtension)
    end

    return manager.ProfileExtension
end

function _G.__GakuranSharedConfigManager.PathForName(value)
    local manager = _G.__GakuranSharedConfigManager
    local name = manager.FileProfileName(value)
    return name
        and manager.Folder
            .. "/"
            .. name
            .. "."
            .. _G.__GakuranSharedConfigManager.ResolveProfileExtension()
end

function _G.__GakuranSharedConfigManager.NativeName(value)
    local manager = _G.__GakuranSharedConfigManager
    local name = manager.FileProfileName(value)
    return name and manager.ProfilePrefix .. name
end

function _G.__GakuranSharedConfigManager.HasNativeProfile(value)
    if not UI_Library or not UI_Library.ListConfigs then
        return false
    end

    local wanted =
        _G.__GakuranSharedConfigManager.NativeName(value)

    local ok, names = pcall(function()
        return UI_Library:ListConfigs()
    end)

    if not ok or type(names) ~= "table" then
        return false
    end

    for _, name in ipairs(names) do
        if tostring(name) == wanted then
            return true
        end
    end

    return false
end

function _G.__GakuranSharedConfigManager.ScanConfigNames()
    _G.__GakuranSharedConfigManager.EnsureFolder()

    local result = {
        "Original Timings",
        "Experimental Later",
        "S Config",
    }

    local seen = {
        Basic = true,
        ["Original Timings"] = true,
        ["Experimental Later"] = true,
        ["S Config"] = true,
    }

    if type(listfiles) ~= "function" then
        return result
    end

    local ok, files =
        pcall(
            listfiles,
            _G.__GakuranSharedConfigManager.Folder
        )

    if not ok
        or type(files) ~= "table" then

        return result
    end

    local custom = {}

    for _, path in ipairs(files) do
        path =
            tostring(path or "")

        path =
            string.gsub(
                path,
                "\\",
                "/"
            )

        local extension = _G.__GakuranSharedConfigManager.ResolveProfileExtension()
        local name = path:match("([^/]+)%." .. extension .. "$")

        if name == "offsets_cache"
            or name == "_gakuran_state"
            or string.sub(name or "", 1, 1) == "_" then
            name = nil
        end

        if _G.__GakuranSharedConfigManager.FileProfileName(name)
            and not seen[name] then

            seen[name] = true
            custom[#custom + 1] =
                name
        end
    end

    table.sort(
        custom,
        function(a, b)
            return string.lower(a)
                < string.lower(b)
        end
    )

    for _, name in ipairs(custom) do
        result[#result + 1] =
            name
    end

    return result
end

function _G.__GakuranSharedConfigManager.SerializeCurrent(configName, previous)
    local safeName =
        _G.__GakuranSharedConfigManager.SanitizeName(
            configName
            or "Custom"
        )

    local lines = {
        "-- Gakuran shareable timing config",
        "-- Put this file inside the GakuranConfigs folder.",
        "-- The public script will automatically show it in the Config dropdown.",
        "",
        "return {",
        '    Format = "GakuranTimingConfig",',
        "    Version = 5,",
        "    Name = "
            .. string.format(
                "%q",
                safeName
            )
            .. ",",
        "    Timings = {",
    }

    local current =
        _G.__GakuranSharedConfigManager.CaptureTimings()

    -- Keep dormant legacy data from this exact destination during a verified re-save.
    local ids = _G.__GakuranSharedConfigManager.SortedAnimationIds()
    for id, value in pairs(previous and previous.InactiveTimings or {}) do
        if current[id] == nil then
            current[id] = value
            table.insert(ids, id)
        end
    end
    table.sort(ids)
    for _, animationId in ipairs(ids) do
        local reaction = current[animationId]

        if reaction ~= nil then
            local info =
                GameConfig[animationId]
                or {}

            local style =
                tostring(
                    info.Style
                    or "Unknown"
                )

            local display =
                tostring(
                    info.DisplayName
                    or "Unknown"
                )

            style =
                string.gsub(
                    style,
                    "[\r\n]",
                    " "
                )

            display =
                string.gsub(
                    display,
                    "[\r\n]",
                    " "
                )

            local numberText = string.format("%.6f", reaction)
            if tonumber(numberText) ~= reaction then numberText = string.format("%.17g", reaction) end
            lines[#lines + 1] =
                string.format(
                    '        [%q] = %s, -- %s | %s',
                    animationId,
                    numberText,
                    style,
                    display
                )
        end
    end

    lines[#lines + 1] =
        "    },"

    lines[#lines + 1] =
        "    Keybinds = {"

    local keybinds =
        _G.__GakuranSharedConfigManager.CaptureKeybinds()
    for name, binding in pairs(previous and previous.InactiveKeybinds or {}) do
        if keybinds[name] == nil then keybinds[name] = binding end
    end
    local keybindNames = {}

    for name in pairs(keybinds) do
        keybindNames[#keybindNames + 1] = name
    end

    table.sort(keybindNames)

    for _, name in ipairs(keybindNames) do
        local binding = keybinds[name]

        lines[#lines + 1] = string.format(
            "        [%q] = { Key = %q, Mode = %q },",
            tostring(name),
            tostring(binding.Key or ""),
            tostring(binding.Mode or "Toggle")
        )
    end

    lines[#lines + 1] =
        "    },"

    local autoR = _G.__GakuranSharedConfigManager.SerializeAutoRSettings(previous)
    if autoR then lines[#lines + 1] = autoR end

    lines[#lines + 1] =
        "}"

    return table.concat(
        lines,
        "\n"
    )
end

function _G.__GakuranSharedConfigManager.ParseSource(source, sourceName)
    local manager = _G.__GakuranSharedConfigManager
    if type(source) ~= "string" or #source > 262144 then
        manager.Notify("Config Error", "Invalid config or file larger than 256 KiB.")
        return false
    end

    -- Decode the table literal as data. Validate the entire file before applying anything.
    local pos = source:sub(1, 3) == "\239\187\191" and 4 or 1
    local function invalid(reason)
        error(reason .. " at byte " .. tostring(pos), 0)
    end
    local function take(literal)
        if source:sub(pos, pos + #literal - 1) ~= literal then return false end
        pos += #literal
        return true
    end
    local function skip()
        while true do
            local _, stop = source:find("^%s+", pos)
            if stop then pos = stop + 1 end
            if not take("--") then return end
            local _, opener, equals = source:find("^%[(=*)%[", pos)
            if opener then
                local _, closer = source:find("]" .. equals .. "]", opener + 1, true)
                if not closer then invalid("Unclosed block comment") end
                pos = closer + 1
            else
                pos = source:find("[\r\n]", pos) or (#source + 1)
            end
        end
    end
    local function matchToken(pattern)
        local first, last = source:find("^" .. pattern, pos)
        if not first then return nil end
        pos = last + 1
        return source:sub(first, last)
    end
    local function expect(literal)
        skip()
        if not take(literal) then invalid("Expected '" .. literal .. "'") end
    end
    local escapes = {a="\a", b="\b", f="\f", n="\n", r="\r", t="\t", v="\v", ["\\"]="\\", ['"']='"', ["'"]="'"}
    local function quoted()
        local quote = source:sub(pos, pos)
        pos += 1
        local pieces = {}
        while true do
            local stop = source:find("[" .. quote .. "\\\r\n]", pos)
            if not stop then invalid("Unclosed quoted string") end
            table.insert(pieces, source:sub(pos, stop - 1))
            pos = stop
            if take(quote) then return table.concat(pieces) end
            if not take("\\") then invalid("Unexpected newline in string") end
            local escaped = source:sub(pos, pos)
            if escaped:match("%d") then
                local byte = tonumber(matchToken("%d%d?%d?"))
                if byte > 255 then invalid("Invalid byte escape") end
                table.insert(pieces, string.char(byte))
            elseif take("x") then
                local hex = matchToken("%x%x")
                if not hex then invalid("Invalid hex escape") end
                table.insert(pieces, string.char(tonumber(hex, 16)))
            elseif take("z") then
                matchToken("%s+")
            elseif take("\r\n") or take("\n") or take("\r") then
                table.insert(pieces, "\n")
            else
                if not escapes[escaped] then invalid("Unknown string escape") end
                pos += 1
                table.insert(pieces, escapes[escaped])
            end
        end
    end
    local function numberLiteral()
        local text = matchToken("[+-]?%d+%.?%d*") or matchToken("[+-]?%.%d+")
        if not text then invalid("Expected a numeric literal") end
        local exponent = matchToken("[eE][+-]?%d+")
        local value = tonumber(text .. (exponent or ""))
        if not value or value ~= value or math.abs(value) == math.huge then
            invalid("Expected a finite number")
        end
        return value
    end
    local function value(depth)
        skip()
        local first = source:sub(pos, pos)
        if first == "'" or first == '"' then return quoted() end
        if take("true") then return true end
        if take("false") then return false end
        if first ~= "{" then return numberLiteral() end
        if depth >= 4 then invalid("Too many nested tables") end
        pos += 1
        local result, arrayIndex = {}, 0
        skip()
        while not take("}") do
            local key
            if take("[") then
                skip()
                local delimiter = source:sub(pos, pos)
                key = (delimiter == "'" or delimiter == '"') and quoted() or numberLiteral()
                expect("]")
                expect("=")
            else
                key = matchToken("[%a_][%w_]*")
                if key then
                    expect("=")
                else
                    arrayIndex += 1
                    key = arrayIndex
                end
            end
            if result[key] ~= nil then invalid("Duplicate field") end
            result[key] = value(depth + 1)
            skip()
            if take("}") then return result end
            if not take(",") and not take(";") then invalid("Expected a field separator") end
            skip()
        end
        return result
    end
    local function readConfig()
        skip()
        local assignment = false
        if source:sub(pos, pos) ~= "{" and not take("return") then
            if take("_G") then expect(".") end
            expect("GAKURAN_SHARED_CONFIG")
            expect("=")
            assignment = true
        end
        local root = value(0)
        skip()
        if take(";") then skip() end
        if assignment and take("return") then
            skip()
            if take("_G") then expect(".") end
            expect("GAKURAN_SHARED_CONFIG")
            skip()
            if take(";") then skip() end
        end
        if pos <= #source or type(root) ~= "table" then invalid("Invalid config document") end
        if root.Format and root.Format ~= manager.Format then invalid("Unknown config format") end
        if root.Version ~= nil and (type(root.Version) ~= "number" or root.Version < 1 or root.Version % 1 ~= 0 or root.Version > manager.Version) then
            invalid("Unsupported config version")
        end
        if root.Timings and root.timings or root.Keybinds and root.keybinds then invalid("Ambiguous config sections") end
        local entries = root.Timings or root.timings or root
        if type(entries) ~= "table" then invalid("Expected a timing table") end
        local timings, inactiveTimings, legacy = {}, {}, nil
        local metadata = {Format=true, Version=true, Name=true, name=true, Keybinds=true, keybinds=true, AutoR=true}
        for id, reaction in pairs(entries) do
            if entries == root and metadata[id] then continue end
            if type(reaction) ~= "number" then invalid("Expected a numeric timing") end
            id = tostring(id)
            if id == "rbxassetid://132891856788045" then
                legacy = reaction
            elseif type(GameConfig[id]) == "table" then
                timings[id] = reaction
            else
                inactiveTimings[id] = reaction
            end
        end
        if timings["rbxassetid://105797842508593"] == nil and legacy ~= nil then
            timings["rbxassetid://105797842508593"] = legacy
        end
        if next(timings) == nil then invalid("No recognized timing entries") end
        local bindings = root.Keybinds or root.keybinds
        if bindings ~= nil and type(bindings) ~= "table" then invalid("Expected a keybindings table") end
        local keybinds, inactiveKeybinds = {}, {}
        for name, binding in pairs(bindings or {}) do
            if type(name) ~= "string" or type(binding) ~= "table" then invalid("Invalid keybinding entry") end
            local key = binding.Key or binding.key or binding[1]
            local mode = binding.Mode or binding.mode or binding[2] or "Toggle"
            if type(key) ~= "string" or #key > 32 or type(mode) ~= "string" then invalid("Invalid keybinding value") end
            if (GakuranExtraUI.KeybindControls or {})[name] then
                keybinds[name] = {Key=key, Mode=mode}
            else
                inactiveKeybinds[name] = {Key=key, Mode=mode}
            end
        end
        local autoR
        if root.AutoR ~= nil then
            autoR = manager.ValidateAutoRSettings(root.AutoR)
        end
        return {
            AutoR = autoR,
            Name = sourceName, Timings = timings, Keybinds = keybinds,
            HasKeybinds = bindings ~= nil,
            InactiveTimings = inactiveTimings, InactiveKeybinds = inactiveKeybinds,
        }
    end
    local ok, parsed = pcall(readConfig)
    if not ok then
        manager.Notify("Config Error", tostring(parsed))
        return false
    end
    return parsed
end

function _G.__GakuranSharedConfigManager.LoadSource(source, sourceName, syncSliders)
    local parsed = _G.__GakuranSharedConfigManager.ParseSource(source, sourceName)
    if not parsed then return false end
    return _G.__GakuranSharedConfigManager.Apply(parsed, sourceName, syncSliders)
end

function _G.__GakuranSharedConfigManager.LoadNamed(configName)
    configName =
        tostring(
            configName
            or _G.__GakuranSharedConfigManager.Selected
            or "Experimental Later"
        )

    if configName == "Basic"
        or configName == "Original Timings" then
        _G.__GakuranSharedConfigManager.Selected =
            "Original Timings"

        if _G.__GakuranSharedConfigManager.Dropdown
            and _G.__GakuranSharedConfigManager.Dropdown.Set then

            pcall(function()
                _G.__GakuranSharedConfigManager.Dropdown:Set(
                    {"Original Timings"}
                )
            end)
        end

        _G.__GakuranSharedConfigManager.EnableBuiltinPingCompensation()
        _G.__GakuranSharedConfigManager.SaveState()

        return _G.__GakuranSharedConfigManager.ResetBasic()
    end

    if configName == "Experimental Later" then
        _G.__GakuranSharedConfigManager.Selected =
            "Experimental Later"

        if _G.__GakuranSharedConfigManager.Dropdown
            and _G.__GakuranSharedConfigManager.Dropdown.Set then

            pcall(function()
                _G.__GakuranSharedConfigManager.Dropdown:Set(
                    {"Experimental Later"}
                )
            end)
        end

        _G.__GakuranSharedConfigManager.EnableBuiltinPingCompensation()
        _G.__GakuranSharedConfigManager.SaveState()

        return _G.__GakuranSharedConfigManager.Apply(
            {
                Name = "Experimental Later",
                Timings =
                    _G.__GakuranSharedConfigManager.BuildExperimental(),
            },
            "Experimental Later"
        )
    end

    if configName == "S Config" then
        _G.__GakuranSharedConfigManager.Selected =
            "S Config"

        if _G.__GakuranSharedConfigManager.Dropdown
            and _G.__GakuranSharedConfigManager.Dropdown.Set then

            pcall(function()
                _G.__GakuranSharedConfigManager.Dropdown:Set(
                    {"S Config"}
                )
            end)
        end

        _G.__GakuranSharedConfigManager.EnableBuiltinPingCompensation()
        _G.__GakuranSharedConfigManager.SaveState()

        return _G.__GakuranSharedConfigManager.Apply(
            _G.__GakuranSharedConfigManager.BuildSConfig(),
            "S Config"
        )
    end

    if type(readfile) ~= "function"
        or type(isfile) ~= "function" then

        _G.__GakuranSharedConfigManager.Notify(
            "Config Error",
            "readfile/isfile unavailable."
        )
        return false
    end

    return _G.__GakuranSharedConfigManager.WithReadableProfile(configName, _G.__GakuranSharedConfigManager.LoadNamedFile)
end

function _G.__GakuranSharedConfigManager.LoadNamedFile(configName)
    local path =
        _G.__GakuranSharedConfigManager.PathForName(
            configName
        )

    local existsOk, exists =
        pcall(
            isfile,
            path
        )

    if not existsOk
        or not exists then

        _G.__GakuranSharedConfigManager.Notify(
            "Config Error",
            "Config file not found: "
                .. tostring(configName)
        )
        return false
    end

    local readOk, source =
        pcall(
            readfile,
            path
        )

    if not readOk or type(source) ~= "string" then
        _G.__GakuranSharedConfigManager.Notify(
            "Config Error",
            "Could not read "
                .. tostring(configName)
        )
        return false
    end

    -- Validate portable timings before touching native UI settings.
    local parsed = _G.__GakuranSharedConfigManager.ParseSource(source, configName)
    if not parsed then return false end
    if parsed.AutoR == nil and _G.__GakuranSharedConfigManager.ReadNativeAutoRSettings then
        local settings, valid = _G.__GakuranSharedConfigManager.ReadNativeAutoRSettings(configName)
        if not valid then return false end
        local runtime = rawget(_G, "__GakuranAutoR")
        if runtime and runtime.SettingsControls then parsed.AutoR = settings end
    end
    -- Always ask the UI library to restore the matching JSON profile first.
    -- ListConfigs can return an empty list on some executor/path builds even
    -- when the profile exists, while LoadConfig safely does nothing when it
    -- does not. Applying our timing file afterward makes its absolute values
    -- authoritative and keeps the visible millisecond sliders synchronized.
    if UI_Library
        and UI_Library.LoadConfig then

        pcall(function()
            UI_Library:LoadConfig(
                _G.__GakuranSharedConfigManager.NativeName(
                    configName
                )
            )
        end)
    end

    ApplyGakuranTheme()

    local hasPortableKeybinds = parsed.HasKeybinds

    local loaded =
        _G.__GakuranSharedConfigManager.Apply(
            parsed,
            configName,
            true
        )

    -- Existing v4 timing files have no Keybinds block. Keep them working by
    -- reading the matching UI profile directly after the timing load.
    if loaded and not hasPortableKeybinds then
        _G.__GakuranSharedConfigManager.LoadNativeKeybinds(configName)
    end

    if loaded then
        local manager = _G.__GakuranSharedConfigManager
        manager.PendingName = configName
        if manager.NameBox and manager.NameBox.Set then
            pcall(function() manager.NameBox:Set(configName) end)
        end
        _G.__GakuranSharedConfigManager.Selected =
            configName

        _G.__GakuranSharedConfigManager.RefreshDropdown()

        if _G.__GakuranSharedConfigManager.Dropdown
            and _G.__GakuranSharedConfigManager.Dropdown.Set then

            pcall(function()
                _G.__GakuranSharedConfigManager.Dropdown:Set(
                    {configName}
                )
            end)
        end

        _G.__GakuranSharedConfigManager.SaveState()
    end

    return loaded
end

function _G.__GakuranSharedConfigManager.RefreshDropdown()
    local dropdown =
        _G.__GakuranSharedConfigManager.Dropdown

    local names =
        _G.__GakuranSharedConfigManager.ScanConfigNames()

    if dropdown then
        if dropdown.UpdateChoices then
            pcall(function()
                dropdown:UpdateChoices(names)
            end)
        elseif dropdown.Refresh then
            pcall(function()
                dropdown:Refresh()
            end)
        end
    end

    return names
end

-- Profile files form one generation. The verified journal contains the old pair
-- and old backup. A valid ready marker is written before any destination changes.
do
    local manager = _G.__GakuranSharedConfigManager
    local busy = {}
    local stageSequence = 0
    local ready = "gakuran-profile-transaction-v1"

    local function readOptional(path)
        local exists = isfile(path)
        assert(type(exists) == "boolean", "Could not check a profile file.")
        if not exists then return false end
        local raw = readfile(path)
        assert(type(raw) == "string", "Could not read a profile file.")
        return raw
    end

    local function writeVerified(path, bytes)
        local expected = GakuranNormalizeBytes(bytes)
        if GakuranNormalizeBytes(readOptional(path)) == expected then return end
        if bytes == false then
            delfile(path)
        else
            writefile(path, bytes)
        end
        assert(
            GakuranNormalizeBytes(readOptional(path)) == expected,
            "A profile file could not be written and verified."
        )
    end

    local function encode(value)
        local bytes = game:GetService("HttpService"):JSONEncode(value)
        assert(type(bytes) == "string", "Could not encode profile data.")
        return bytes
    end

    local function decode(bytes)
        assert(type(bytes) == "string", "Expected saved profile data.")
        local value = game:GetService("HttpService"):JSONDecode(bytes)
        assert(type(value) == "table", "Invalid saved profile data.")
        return value
    end

    local function pathsFor(name)
        local portable = manager.PathForName(name)
        assert(portable, "Choose a named file profile.")
        return {
            portable = portable,
            native = manager.NativeFolder .. "/" .. manager.NativeName(name) .. ".json",
            backup = portable .. ".backup.json",
            journal = portable .. ".transaction.json",
            marker = portable .. ".marker.json",
        }
    end

    local function snapshot(paths)
        return {
            portable = readOptional(paths.portable),
            native = readOptional(paths.native),
            backup = readOptional(paths.backup),
        }
    end

    local function setGeneration(paths, data)
        for _, field in ipairs({"native", "portable", "backup"}) do
            assert(data[field] == false or type(data[field]) == "string", "Invalid profile journal.")
        end
        for _, field in ipairs({"native", "portable", "backup"}) do
            writeVerified(paths[field], data[field])
        end
    end

    local function recover(paths)
        local marker = readOptional(paths.marker)
        if marker == false then return end
        assert(type(marker) == "string" and ready:sub(1, #marker) == marker,
            "Invalid profile transaction marker. Existing files were preserved.")
        local journal = decode(readOptional(paths.journal))
        assert(journal.version == 1, "Unsupported profile journal.")
        setGeneration(paths, journal)
        writeVerified(paths.marker, false)
        pcall(delfile, paths.journal)
    end

    local function withProfile(value, callback)
        local name = manager.FileProfileName(value)
        if not name then
            manager.Notify("Config Error", "Choose a named file profile with a valid filename.")
            return false
        end
        local key = name:lower()
        if busy[key] then
            manager.Notify("Config Error", "This profile is already being read or written.")
            return false
        end
        busy[key] = true
        local ok, result = pcall(function()
            local paths = pathsFor(name)
            recover(paths)
            return callback(name, paths)
        end)
        busy[key] = nil
        if not ok then
            manager.Notify("Config Error", tostring(result))
            return false
        end
        return true, result
    end

    local function commit(paths, before, after)
        if before.portable == after.portable and before.native == after.native and before.backup == after.backup then return end
        before.version = 1
        writeVerified(paths.journal, encode(before))
        writeVerified(paths.marker, ready)
        local ok, detail = pcall(function()
            setGeneration(paths, after)
            writeVerified(paths.marker, false)
        end)
        if not ok then
            local recovered = pcall(recover, paths)
            if not recovered then
                error("The save was interrupted. Recovery is pending for this profile.")
            end
            error(detail)
        end
        pcall(delfile, paths.journal)
    end

    local function stageNative()
        assert(UI_Library, "UI settings are unavailable.")
        if type(isfolder) == "function" and not isfolder(manager.NativeFolder)
            and type(makefolder) == "function" then
            makefolder(manager.NativeFolder)
        end
        if type(UI_Library.GetGakuranConfig) == "function" then
            local native = UI_Library:GetGakuranConfig()
            assert(type(native) == "table" and type(native.flags) == "table", "Could not capture UI settings.")
            if manager.WriteAutoRNativeSettings then native = manager.WriteAutoRNativeSettings(native) end
            return encode(native)
        end
        assert(type(UI_Library.SaveConfig) == "function", "UI settings are unavailable.")
        stageSequence += 1
        local sequence = stageSequence
        local nativeName, file
        for attempt = 1, 20 do
            -- Outside the file-profile prefix so a user's named profile cannot be the staging destination.
            local candidate = "__gakuran_staged_" .. tostring(math.floor(os.clock() * 1000000)) .. "_" .. sequence .. "_" .. attempt
            local path = manager.NativeFolder .. "/" .. candidate .. ".json"
            if readOptional(path) == false then nativeName, file = candidate, path; break end
        end
        assert(file, "Could not stage the UI settings.")
        local ok, result = pcall(function()
            UI_Library:SaveConfig(nativeName)
            local bytes = readOptional(file)
            local native = decode(bytes)
            assert(type(native.flags) == "table", "Could not verify staged UI settings.")
            if manager.WriteAutoRNativeSettings then
                local updated = manager.WriteAutoRNativeSettings(native)
                local encoded = encode(updated)
                writeVerified(file, encoded)
                return encoded
            end
            return bytes
        end)
        pcall(delfile, file)
        if not ok then error(result) end
        return result
    end

    local function sameValue(a, b)
        if a == b then return true end
        if type(a) ~= "table" or type(b) ~= "table" then return false end
        for key, value in pairs(a) do
            if not sameValue(value, b[key]) then return false end
        end
        for key in pairs(b) do
            if a[key] == nil then return false end
        end
        return true
    end

    local function mergeNative(oldBytes, stagedBytes)
        if not oldBytes or oldBytes == stagedBytes then return stagedBytes end
        local readable, previous = pcall(decode, oldBytes)
        local current = decode(stagedBytes)
        if not readable or type(previous.flags) ~= "table" then return stagedBytes end
        local active = table.clone(current.flags)
        local sections = {flags=true, keybinds=true, settings=true, colors=true}
        local changed = false
        for section, old in pairs(previous) do
            local fresh = current[section]
            if sections[section] and type(old) == "table" and (fresh == nil or type(fresh) == "table") then
                for key, value in pairs(old) do
                    -- Re-adding the missing binding of an active control would undo an explicit unbind.
                    local cleared = section == "keybinds" and active[key] ~= nil
                    if type(key) == "string" and not cleared and (not fresh or fresh[key] == nil) then
                        if not fresh then fresh = {}; current[section] = fresh end
                        fresh[key] = value
                        changed = true
                    end
                end
            elseif fresh == nil then
                current[section] = old
                changed = true
            end
        end
        if sameValue(current, previous) then return oldBytes end
        if changed then return encode(current) end
        return stagedBytes
    end

    local function backupBytes(pair)
        return encode({
            portable = pair.portable,
            hadPortable = pair.portable ~= false,
            native = pair.native,
            hadNative = pair.native ~= false,
        })
    end

    local function readBackup(bytes)
        local data = decode(bytes)
        -- v7.10.24 backups always had a portable file and didn't record hadPortable.
        if data.hadPortable == nil then data.hadPortable = true end
        assert(type(data.hadPortable) == "boolean" and type(data.hadNative) == "boolean", "Invalid backup flags.")
        assert(not data.hadPortable or type(data.portable) == "string", "Invalid backup timing file.")
        assert(not data.hadNative or type(data.native) == "string", "Invalid backup settings file.")
        return {portable = data.hadPortable and data.portable or false,
                native = data.hadNative and data.native or false, backup = bytes}
    end

    function manager.WithReadableProfile(name, loadProfile)
        local ok, loaded = withProfile(name, loadProfile)
        return ok and loaded or false
    end

    function manager.ProfileExists(name)
        return withProfile(name, function(_, paths)
            return readOptional(paths.portable) ~= false or readOptional(paths.native) ~= false
        end)
    end

    function manager.RestoreBackup(name)
        local ok = withProfile(name or manager.Selected, function(profile, paths)
            local before = snapshot(paths)
            assert(before.backup ~= false, "No previous save exists for this profile.")
            local after = readBackup(before.backup)
            if after.portable then
                assert(manager.ParseSource(after.portable, profile), "The backup timing file is invalid.")
            end
            if after.native then assert(type(decode(after.native).flags) == "table", "Invalid backup UI settings.") end
            commit(paths, before, after)
        end)
        if ok then
            manager.RefreshDropdown()
            manager.Notify("Backup", "Restored the previous files. Load the profile to apply them.")
        end
        return ok
    end

    local function preserveDamagedProfile(paths, before)
        local bytes = encode(before)
        for index = 1, 1000 do
            local path = paths.portable .. ".recovery_" .. index .. ".json"
            local old = readOptional(path)
            if old == bytes then return path end
            if old == false then
                writeVerified(path, bytes)
                return path
            end
        end
        error("Could not preserve the unreadable profile. Try a different name.")
    end

    function manager.SaveNamed(name, createOnly)
        local ok, savedName = withProfile(name or manager.PendingName or "Custom", function(profile, paths)
            assert(manager.EnsureFolder(), "Could not create the profile folder.")
            local before = snapshot(paths)
            assert(not createOnly or (not before.portable and not before.native), "This profile already exists. Confirm its replacement.")
            local priorConfig
            if before.portable then
                priorConfig = manager.ParseSource(before.portable, profile) or nil
            end
            local damaged = before.portable ~= false and not priorConfig
            if before.native then
                local readable, native = pcall(decode, before.native)
                damaged = damaged or not readable or type(native.flags) ~= "table"
            end
            if damaged then
                local recovered = preserveDamagedProfile(paths, before)
                manager.Notify("Config Recovery", "Preserved unreadable files in " .. recovered .. ".")
            end
            local portable = manager.SerializeCurrent(profile, priorConfig)
            assert(manager.ParseSource(portable, profile), "Could not verify the new timing file.")
            local native = mergeNative(before.native, stageNative())
            local previous = before.backup
            if not damaged and (before.portable ~= portable or before.native ~= native) then
                previous = (before.portable or before.native) and backupBytes(before) or false
            end
            commit(paths, before, {portable = portable, native = native, backup = previous})
            return profile
        end)
        if not ok then return false, false end
        manager.Selected = savedName
        manager.PendingName = savedName
        if manager.NameBox and manager.NameBox.Set then
            pcall(function() manager.NameBox:Set(savedName) end)
        end
        manager.RefreshDropdown()
        if manager.Dropdown and manager.Dropdown.Set then
            pcall(function() manager.Dropdown:Set({savedName}) end)
        end
        manager.Notify("Timing Config", "Saved settings, timings and keybinds for " .. savedName .. ".")
        manager.SaveState()
        return true, true
    end

    function manager.DeleteNamed(name)
        local ok = withProfile(name or manager.Selected, function(_, paths)
            local before = snapshot(paths)
            assert(before.portable or before.native, "The selected profile does not exist.")
            commit(paths, before, {portable = false, native = false, backup = before.backup})
        end)
        if not ok then return false end
        manager.Selected = "Experimental Later"
        manager.RefreshDropdown()
        if manager.Dropdown and manager.Dropdown.Set then
            pcall(function() manager.Dropdown:Set({manager.Selected}) end)
        end
        manager.Notify("Timing Config", "Deleted the selected file profile.")
        manager.SaveState()
        return true
    end
end

function _G.__GakuranSharedConfigManager.SaveCurrent()
    local manager = _G.__GakuranSharedConfigManager
    local name = manager.NameBox and manager.NameBox:Get() or manager.PendingName
    if type(name) ~= "string" or name:match("^%s*$") then
        manager.Notify("Config Error", "Enter a config name before saving.")
        return false
    end
    local ok, exists = manager.ProfileExists(name)
    if not ok then return false end
    if exists then
        local owner = UI_Window and type(UI_Window.Dialog) == "function" and UI_Window or UI_Library
        local dialog = owner and owner.Dialog
        if type(dialog) ~= "function" then
            manager.Notify("Config Error", "The overwrite dialog is unavailable. Save with a new name.")
            return false
        end
        dialog(owner, {
            title = "Replace saved config?",
            text = "Overwrite " .. name .. "? The previous save will be backed up.",
            confirm = "Overwrite", cancel = "Cancel",
            onConfirm = function()
                local saved, detail = pcall(function() return manager.SaveNamed(name) end)
                if not saved then manager.Notify("Config Error", "Save failed: " .. tostring(detail)) end
            end,
        })
        return true
    end
    return manager.SaveNamed(name, true)
end

function _G.__GakuranSharedConfigManager.CopyCurrent(configName)
    if type(setclipboard) ~= "function" then
        _G.__GakuranSharedConfigManager.Notify(
            "Config Error",
            "setclipboard unavailable."
        )
        return false
    end

    local safeName =
        _G.__GakuranSharedConfigManager.SanitizeName(
            configName
            or _G.__GakuranSharedConfigManager.PendingName
            or "Custom"
        )

    local source =
        _G.__GakuranSharedConfigManager.SerializeCurrent(
            safeName
        )

    local ok =
        pcall(
            setclipboard,
            source
        )

    if ok then
        _G.__GakuranSharedConfigManager.Notify(
            "Timing Config",
            "Copied "
                .. safeName
                .. " config."
        )
    end

    return ok
end

function _G.__GakuranSharedConfigManager.ResetBasic()
    _G.__GakuranSharedConfigManager.CaptureBasic()

    _G.__GakuranSharedConfigManager.Selected =
        "Original Timings"

    return _G.__GakuranSharedConfigManager.Apply(
        {
            Name = "Original Timings",
            Timings =
                _G.__GakuranSharedConfigManager.BasicTimings,
        },
        "Original Timings"
    )
end

function _G.__GakuranSharedConfigManager.AutoLoad()
    local captureLearning = rawget(_G, "__GakuranLearningCapture")
    local startupLearning = type(captureLearning) == "function" and captureLearning() or nil
    local shared =
        rawget(
            _G,
            "GAKURAN_SHARED_CONFIG"
        )

    local loaded = false

    if type(shared) == "table" then
        loaded = _G.__GakuranSharedConfigManager.Apply(
            shared,
            shared.Name or "loader config"
        )
    end

    local requested =
        rawget(
            _G,
            "GAKURAN_CONFIG_NAME"
        )

    if requested ~= nil then
        loaded = _G.__GakuranSharedConfigManager.LoadNamed(
            requested
        ) or loaded
    end

    if not loaded then
        local state = _G.__GakuranSharedConfigManager.ReadState()
        local remembered = state
            and type(state.Selected) == "string"
            and state.Selected
            or nil

        if remembered and remembered ~= "" then
            local builtin = remembered == "Experimental Later"
                or remembered == "Original Timings"
                or remembered == "S Config"

            if builtin then
                loaded = _G.__GakuranSharedConfigManager.LoadNamed(
                    remembered
                ) or loaded
            else
                local ok, exists =
                    _G.__GakuranSharedConfigManager.ProfileExists(remembered)

                if ok and exists then
                    loaded = _G.__GakuranSharedConfigManager.LoadNamed(
                        remembered
                    ) or loaded
                end
            end
        end
    end

    if not loaded then
        _G.__GakuranSharedConfigManager.LoadNamed(
            "Experimental Later"
        )
        local restoreLearning = rawget(_G, "__GakuranLearningRestore")
        if startupLearning and type(restoreLearning) == "function" then
            restoreLearning(startupLearning)
        end
    end
end

-- 5. Files Section
local function CreateFilesSection()
    Files_Section:Info("Game: " .. tostring(GameName))
    _G.__GakuranSharedConfigManager.Dropdown =
        Files_Section:Dropdown(
            "Config", {"Experimental Later"},
            function() return _G.__GakuranSharedConfigManager.ScanConfigNames() end,
            false,
            function(list)
                _G.__GakuranSharedConfigManager.Selected = list and list[1] or "Experimental Later"
            end,
            "Reads .lua files from GakuranConfigs", true
        )
    if _G.__GakuranSharedConfigManager.Dropdown.item then
        _G.__GakuranSharedConfigManager.Dropdown.item.noSave = true
    end
    Files_Section:Button("Load Selected", function()
        _G.__GakuranSharedConfigManager.LoadNamed(_G.__GakuranSharedConfigManager.Selected)
    end)
    Files_Section:Button("Refresh Config List", function()
        _G.__GakuranSharedConfigManager.RefreshDropdown()
    end)
    Files_Section:Divider("Built-in Presets")
    Files_Section:Button("Reset Original Timings", function()
        _G.__GakuranSharedConfigManager.ResetBasic()
        if _G.__GakuranSharedConfigManager.Dropdown
            and _G.__GakuranSharedConfigManager.Dropdown.Set then
            _G.__GakuranSharedConfigManager.Dropdown:Set({"Original Timings"})
        end
    end)

    _G.__GakuranSharedConfigManager.NameBox =
        Save_Section:Textbox("Config Name", "MyConfig", function(value)
            _G.__GakuranSharedConfigManager.PendingName = tostring(value or "MyConfig")
        end)
    if _G.__GakuranSharedConfigManager.NameBox.item then
        _G.__GakuranSharedConfigManager.NameBox.item.noSave = true
    end
    Save_Section:Button("Save Current", function()
        local manager = _G.__GakuranSharedConfigManager
        local ok, detail = pcall(function() return manager.SaveCurrent() end)
        if not ok then manager.Notify("Config Error", "Save failed: " .. tostring(detail)) end
    end)
    Manage_Section:Button("Copy Current Config", function()
        _G.__GakuranSharedConfigManager.CopyCurrent(
            _G.__GakuranSharedConfigManager.NameBox
            and _G.__GakuranSharedConfigManager.NameBox:Get()
            or _G.__GakuranSharedConfigManager.PendingName
        )
    end)
    Manage_Section:Button("Restore Previous Save", function()
        local manager = _G.__GakuranSharedConfigManager
        local name = manager.Selected
        if not manager.FileProfileName(name) then
            manager.Notify("Backup", "Choose a named file profile to restore.")
            return
        end
        UI_Window:Dialog({
            title = "Restore previous save?",
            text = "Replace the saved files for " .. tostring(name) .. " with their backup?",
            confirm = "Restore", cancel = "Cancel",
            onConfirm = function() manager.RestoreBackup(name) end,
        })
    end)
    Manage_Section:Button("Delete Selected Config", function()
        _G.__GakuranSharedConfigManager.DeleteNamed(_G.__GakuranSharedConfigManager.Selected)
    end)
end

-- 6. Dynamic Group Sliders (Style Configurations Tab)

local function CreateGroupSliders()
    local aliases = _G.__GakuranSharedConfigManager.AnimationIdAliases or {}

    local styleGroups, styleNames = {}, {}
    for animationId, info in pairs(GameConfig or {}) do
        if not aliases[animationId]
            and type(info) == "table"
            and info.Style
            and not info.ParryFunction then
            local styleName = tostring(info.Style)
            if not styleGroups[styleName] then
                styleGroups[styleName] = {}
                styleNames[#styleNames + 1] = styleName
            end
            styleGroups[styleName][#styleGroups[styleName] + 1] = { id = animationId, info = info }
        end
    end
    table.sort(styleNames)

    local function labelFor(info, id)
        local prefix = info.Blackflash and "Blackflash "
            or info.ShortAwkLabel and "Awk "
            or info.Awakened and "Awakened "
            or info.Reworked and "Rework "
            or ""
        return prefix .. tostring(info.DisplayName or id)
    end

    local function rank(name)
        local hit = string.match(name, "^(%d)[snrt][tdh]M1$")
        if hit then return 1, tonumber(hit) or 99 end
        if string.find(name, "M2", 1, true) then return 2, 0 end
        if string.find(name, "Crit", 1, true) then return 3, 0 end
        return 4, 0
    end

    -- One slot per move name. Moves that ship two asset ids (Sanda M2, Niko M2,
    -- Dodge Crit, Striker's old/new sets) share a single slot and move together.
    local styleSlots = {}
    local maxSlots = 1
    for _, styleName in ipairs(styleNames) do
        local byLabel, order = {}, {}
        for _, entry in ipairs(styleGroups[styleName]) do
            local label = labelFor(entry.info, entry.id)
            if not byLabel[label] then
                byLabel[label] = {}
                order[#order + 1] = label
            end
            byLabel[label][#byLabel[label] + 1] = entry
        end
        table.sort(order, function(a, b)
            local ra, na = rank(a)
            local rb, nb = rank(b)
            if ra ~= rb then return ra < rb end
            if na ~= nb then return na < nb end
            return a < b
        end)
        local list = {}
        for _, label in ipairs(order) do
            list[#list + 1] = { label = label, members = byLabel[label] }
        end
        styleSlots[styleName] = list
        if #list > maxSlots then maxSlots = #list end
    end

    local styleTimings = Config_Tab:Section("Reaction Times", "Right", "Selected style only")
    local stylePick = Config_Tab:Section("Style Editor", "Left", "Pick a style")

    local slots = {}
    for index = 1, maxSlots do
        local slotIndex = index
        local slider = styleTimings:Slider("-", 0, 0.001, 0, 1, "s", function(value)
            local slot = slots[slotIndex]
            if slot and slot.members then
                for _, entry in ipairs(slot.members) do
                    entry.info.ReactionTime = value
                end
            end
        end)
        slider:Set(0)
        if slider.item then slider.item.noSave = true end
        if slider.NoSave == nil then slider.NoSave = true end
        slots[index] = { slider = slider, members = nil }
    end

    local function bindStyle(styleName)
        for animationId, slider in pairs(AnimationIdSliders) do
            for index = 1, maxSlots do
                if slots[index].slider == slider then
                    AnimationIdSliders[animationId] = nil
                    break
                end
            end
        end

        local list = styleSlots[styleName] or {}

        for index = 1, maxSlots do
            local slot = slots[index]
            local entry = list[index]

            if entry then
                slot.members = entry.members
                local first = entry.members[1]
                local value = first.info.ReactionTime
                    or first.info.DefaultReactionTime
                    or DefaultReactionTime
                slot.slider:SetText(entry.label)
                pcall(function() slot.slider:Set(value) end)
                for _, member in ipairs(entry.members) do
                    AnimationIdSliders[member.id] = slot.slider
                end
            else
                slot.members = nil
                slot.slider:SetText("-")
                pcall(function() slot.slider:Set(0) end)
            end
        end

        -- INSui keeps every section item visible, so hide unused slots by
        -- rebuilding the section's item list with only the bound ones.
        local used = math.min(#list, maxSlots)
        local section = styleTimings._section
        local items = section and section.items
        if type(items) == "table" then
            local ready = true
            for index = 1, used do
                if not slots[index].slider.item then ready = false break end
            end
            if ready then
                table.clear(items)
                for index = 1, used do
                    table.insert(items, slots[index].slider.item)
                end
            end
        end
    end

    local title = stylePick:Label("EDITING: -")

    local function openStyle(styleName)
        bindStyle(styleName)
        pcall(function() title:SetText("EDITING: " .. tostring(styleName):gsub("Anims", "")) end)
    end

    local columns = 3
    local index = 1
    while index <= #styleNames do
        local first = styleNames[index]
        local row = stylePick:Button(tostring(first):gsub("Anims", ""), function()
            openStyle(first)
        end)

        for offset = 1, columns - 1 do
            local nextIndex = index + offset
            if nextIndex <= #styleNames then
                local name = styleNames[nextIndex]
                local added = false
                if row and row.AddButton then
                    added = pcall(function()
                        row:AddButton(tostring(name):gsub("Anims", ""), function()
                            openStyle(name)
                        end)
                    end)
                end
                if not added then
                    stylePick:Button(tostring(name):gsub("Anims", ""), function()
                        openStyle(name)
                    end)
                end
            end
        end

        index = index + columns
    end

    if #styleNames > 0 then
        openStyle(styleNames[1])
    end

    for previousId, currentId in pairs(aliases) do
        AnimationIdSliders[previousId] = AnimationIdSliders[currentId]
    end
end

-- ==========================================================
-- UI INITIALIZATION
-- ==========================================================
local function InitializeUI()
    CreateAutoPlaySection()
    CreateAPSection()
    CreateGlobalConfigSection()
    CreateFoldersSection()
    CreateClipboardSection()
    CreateFilesSection()
    CreateGroupSliders()
    CreateDefaultTimingSection()
end

InitializeUI()

_G.__GakuranSharedConfigManager.CaptureBasic()
_G.__GakuranSharedConfigManager.EnsureFolder()
_G.__GakuranSharedConfigManager.RefreshDropdown()
UpdateClipboardSection()


-- ==========================================
-- Configs 
-- ==========================================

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