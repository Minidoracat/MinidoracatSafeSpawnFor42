---
--- MinidoracatSafeSpawn - Safe Spawn Protection System
--- Ported from GhostAfterDead by xk
--- Adapted for Build 42 by Minidoracat
--- Features: 登入/重生隱身保護（真實秒數倒數）+ 管理員手動隱形切換
---

print("[MinidoracatSafeSpawn] Loading SafeSpawnMain.lua...")

-- ============================================================================
-- Helper Functions
-- ============================================================================

--- Safely get SandboxVars for MinidoracatSafeSpawn
--- @return table|nil The SandboxVars table or nil if not available
local function getSandboxVars()
    if not SandboxVars then
        return nil
    end
    return SandboxVars.MinidoracatSafeSpawn
end

--- Safely get a sandbox variable value with default
--- @param key string The variable key
--- @param default any The default value if not available
--- @return any The variable value or default
local function getSandboxVar(key, default)
    local vars = getSandboxVars()
    if not vars then
        return default
    end
    local value = vars[key]
    if value == nil then
        return default
    end
    return value
end

--- 有沒有隱形權限（ToggleInvisibleHimself）：管理員選單與「本來就隱形就不跑保護」共用。
--- 單機沒有 role：Roles 只在伺服器初始化，IsoPlayer.role 取 Roles.getDefaultForNewUser() 是 nil
--- （IsoPlayer.java:332、Roles.java:95-97，42.22.2）。nil 要自己判，不能靠外層 pcall：Kahlua 在 pcall
--- 接住之前就把錯誤記進錯誤清單（KahluaThread.java:894-897），玩家右下角照樣看到報錯。
--- @param player IsoPlayer
--- @return boolean
local function hasInvisibleCapability(player)
    local role = player:getRole()
    return role ~= nil and role:hasCapability(Capability.ToggleInvisibleHimself)
end

--- 現在起 sec 秒後，玩家電腦時鐘上的時間（HH:MM），進位到整分：顯示的時間到了就一定已經恢復。
--- 本機時區從 getHourMinute() 拿（Calendar.getInstance()，LuaManager.java:1572-1578）；Kahlua 的 os.date
--- 固定用 UTC（OsLib.java:331）。秒數取 getTimestamp()：時區偏移都是整分，秒位跟本機相同。
--- @param sec number
--- @return string
local function clockAfter(sec)
    local h, m = getHourMinute():match("^(%d+):(%d+)$")
    local mins = (tonumber(h) * 60 + tonumber(m) + math.ceil((getTimestamp() % 60 + sec) / 60)) % 1440
    return string.format("%02d:%02d", math.floor(mins / 60), mins % 60)
end

-- ============================================================================
-- Global Variables
-- ============================================================================

local separateFlags = getModStorage ~= nil
local slots = {}  -- 每個本機位置有獨立的角色、倒數和待回覆指令
local requestId = 0  -- 同一連線的角色共用 OnServerCommand
local gameStarted = false
-- compat-4222: 穩定後刪舊版旁觀者校正。
local peerChecks = {}
local NEW_CHAR_HOURS = 0.1

-- 保留原有探針讀取的狀態；角色相關數值代表第 0 槽。
newGhostTime = 60  -- 新角色保護秒數（現實時間）
oldGhostTime = 30  -- 老角色保護秒數（現實時間）
enterGhost = false  -- 本機覆蓋層是否作用中（與 spawnProtectActive 同步；E2E 情境讀它）
isOnTickRegistered = false  -- 追蹤 OnTick 監聽器是否已註冊
adminGhostToggle = false  -- 本人開關，不包含登入保護或他人授予的隱形
spawnProtectActive = false  -- 登入／重生保護是否進行中（本機覆蓋層的唯一原因）

local OnGhostTick

-- ============================================================================
-- Core Functions
-- ============================================================================

local function request(s, command)
    requestId = requestId + 1
    s.seq = requestId
    s.waitingFor = command
    s.refreshPending = false
    sendClientCommand(s.player, "MinidoracatSafeSpawn", command, { seq = requestId })
end

local function ready(s)
    local p = s.player
    -- 手把可提前填入本機槽；ConnectedPacket 套完角色與旗標後才更新線上表。
    return getSpecificPlayer(s.index) == p and (not isClient() or getPlayerByOnlineID(p:getOnlineID()) == p)
end

local function setAdminState(s, value)
    s.admin = value
    if s.index == 0 then adminGhostToggle = value end
end

-- compat-4222: 穩定後刪。通知和原版握手不保證同序；只查當次物件，不憑 ID 寫旗標。
local function requestPeer(id, check)
    local p = getPlayerByOnlineID(id)
    local observer = getPlayer()
    check.retryAt = nil
    if not p or (check.player and check.player ~= p) or p:isLocalPlayer() then
        peerChecks[id] = nil
        return
    end
    check.player = p
    if not observer or not p:isInvisible() then return end
    requestId = requestId + 1
    check.seq = requestId
    sendClientCommand(observer, "MinidoracatSafeSpawn", "confirmClear", { id = id, seq = requestId })
end

local function reconcileGhostState()
    spawnProtectActive = slots[0] ~= nil and slots[0].active
    enterGhost = spawnProtectActive
    local active = false
    for _, s in pairs(slots) do
        if s.active or s.retryAt then active = true; break end
    end
    -- compat-4222: 穩定後刪旁觀者重查。
    for _, check in pairs(peerChecks) do
        if check.retryAt then active = true; break end
    end
    if active == isOnTickRegistered then return end
    if active then Events.OnTick.Add(OnGhostTick) else Events.OnTick.Remove(OnGhostTick) end
    isOnTickRegistered = active
end

local function ownInvisible(player)
    -- compat-4222: 穩定後刪單層讀取，保留本人開關。
    if not separateFlags then return player:isInvisible() end
    return player:isCheatSet(CheatType.INVISIBLE)
end

-- 42.23 的額外旗標只由伺服器下發；本人開關會被原版面板送回，不能拿來做暫時保護。
local function applyOverlay(s)
    local player = s.player
    -- compat-4222: 穩定後刪兩參數覆蓋，保留多人本機額外層。
    if not separateFlags then
        player:setInvisible(true, true)
        return not isClient() or player:isInvisible()
    end
    if not isClient() then return true end -- 單機會存本機角色，僅清目標
    if not player.setExtraInfoFlag then return false end
    if not player:isExtraInfoFlagSet(CheatType.INVISIBLE) then
        player:setExtraInfoFlag(CheatType.INVISIBLE, true)
        s.borrowedExtra = true
    end
    return player:isExtraInfoFlagSet(CheatType.INVISIBLE) and player:isInvisible()
end

-- 先撤本輪借用的旗標，不讓延遲或遺失的回覆延長保護。死亡、斷線不索取真值。
local function releaseOverlay(s, askServer)
    local player = s.player
    -- compat-4222: 穩定後刪單層還原，保留只歸還借用的額外層。
    if not separateFlags then
        pcall(function() player:setInvisible(s.admin) end)
    elseif s.borrowedExtra then
        pcall(function() player:setExtraInfoFlag(CheatType.INVISIBLE, false) end)
        s.borrowedExtra = false
    else
        askServer = false
    end
    pcall(function() player:setAlpha(s.index, 1.0) end)
    if askServer and isClient() then request(s, "restore") end
end

--- Sync sandbox variables from settings
--- 選項鍵名 *Seconds 是 v1.5.0 語意變更（遊戲分鐘 → 現實秒）時刻意更換的：
--- 舊存檔持久化的 NormalGhostTime/NewStartTime（分鐘值 3/10）查無新鍵，
--- 自然回落秒制新預設 30/60，避免被靜默重解讀成 3 秒/10 秒。
local function syncSandBoxVar()
    if not getSandboxVars() then
        print("[MinidoracatSafeSpawn] WARN: SandboxVars not ready, using defaults "
            .. tostring(oldGhostTime) .. "/" .. tostring(newGhostTime) .. "s")
        return
    end
    oldGhostTime = getSandboxVar("NormalGhostSeconds", 30)
    newGhostTime = getSandboxVar("NewStartSeconds", 60)
end

local function clearProtection(index)
    local s = slots[index]
    if not s then return end
    if s.endMs then releaseOverlay(s, false) end
    slots[index] = nil
    if index == 0 then adminGhostToggle = false end
    reconcileGhostState()
end

local function onDisconnect()
    for _, s in pairs(slots) do
        if s.endMs then releaseOverlay(s, false) end
    end
    slots = {}
    peerChecks = {}
    gameStarted = false
    adminGhostToggle = false
    reconcileGhostState()
end

local function OnPlayerDeath(player)
    if not player then return end
    local index = player:getPlayerNum()
    if slots[index] and slots[index].player == player then clearProtection(index) end
end

local function tickPlayer(s, now)
    local curPlayer = s.player
    if not s.endMs then
        if not ready(s) or s.waitingFor == "claim" then return end
        local ok, own, capable, granted = pcall(function()
            return ownInvisible(curPlayer), hasInvisibleCapability(curPlayer),
                separateFlags and isClient() and curPlayer:isExtraInfoFlagSet(CheatType.INVISIBLE)
        end)
        setAdminState(s, ok and own and capable or false)
        if s.admin or granted == true then
            s.active = false
            reconcileGhostState()
            print("[MinidoracatSafeSpawn] Already invisible; spawn protection skipped")
            pcall(function() curPlayer:setHaloNote(getText("UI_admin_ghost_enabled")) end)
            return
        end
        if not s.duration then
            -- compat-4222: 穩定後刪本機舊外洩清理；伺服器獨立判斷，不送可能晚到的寫入請求。
            if not separateFlags and ok and own and not capable and isClient() then
                pcall(function() curPlayer:setInvisible(false) end)
            end
            -- 分割畫面的 OnCreatePlayer 早於 ConnectedPacket 寫入存活時數。
            local read, hours = pcall(function() return curPlayer:getHoursSurvived() end)
            if not read or not hours then
                s.active = false
                reconcileGhostState()
                print("[MinidoracatSafeSpawn] WARN: could not determine character age; skipping protection")
                return
            end
            local veteran = hours >= NEW_CHAR_HOURS
            s.duration = veteran and oldGhostTime or newGhostTime
            print("[MinidoracatSafeSpawn] Protection enabled for " .. tostring(s.duration)
                .. "s (real time; normal=" .. tostring(oldGhostTime) .. "s new=" .. tostring(newGhostTime) .. "s)")
            if isClient() and veteran and getSandboxVar("NormalGhostLimit", 0) > 0 then
                request(s, "claim")
                print("[MinidoracatSafeSpawn] Claim sent (veteran protection limit)")
                return
            end
        end
        s.endMs = now + s.duration * 1000
    end
    if now >= s.endMs then
        s.active = false
        s.endMs = nil
        releaseOverlay(s, true)
        reconcileGhostState()
        if not s.admin then
            pcall(function() curPlayer:setHaloNote(getText("UI_over_ghost_time")) end)
        end
        return
    end
    local remaining = math.ceil((s.endMs - now) / 1000)
    if remaining ~= s.lastShownSecond then
        local first = s.lastShownSecond == nil
        s.lastShownSecond = remaining
        -- 起算時、每 10 秒提示一次，最後 5 秒逐秒倒數，避免 halo 洗版；有次數上限時多一行剩餘次數（[br/] 換行）
        if not s.admin and (first or remaining <= 5 or remaining % 10 == 0) then
            local text = getText("UI_ghost_time_count_down", remaining)
            if s.limitNote then text = text .. "[br/]" .. s.limitNote end
            pcall(function() curPlayer:setHaloNote(text) end)
        end
    end

    -- 原版同步可能覆寫本機旗標。讀回失敗只告警一次，保留清目標的保護。
    if not s.overlayFailed then
        local ok, applied = pcall(applyOverlay, s)
        if not ok or not applied then
            s.overlayFailed = true
            print("[MinidoracatSafeSpawn] WARN: local invisibility unavailable; clearing zombie targets only")
        end
    end

    pcall(function() curPlayer:setAlpha(s.index, 0.5) end)

    -- 只清除正鎖定本玩家的目標。42.23 單機和 42.22.2 非除錯單機只靠這層保護。
    -- 不對整個 cell 的每隻殭屍呼叫 setTarget(nil)：效果相同，但避免每 tick 對大量無關殭屍
    -- 呼叫 setTarget 並觸發 networkAi.extraUpdate。
    pcall(function()
        local cell = curPlayer:getCell()
        if not cell then return end
        local zombies = cell:getZombieList()
        if not zombies then return end
        for i = 0, zombies:size() - 1 do
            local zombie = zombies:get(i)
            if zombie and zombie:getTarget() == curPlayer then
                zombie:setTarget(nil)
            end
        end
    end)
end

OnGhostTick = function()
    local now = getTimestampMs()
    -- compat-4222: 穩定後刪。等一秒沒有原版更新才重查，每幀最多一人，不在走訪中繼續刪鍵。
    for id, check in pairs(peerChecks) do
        if check.retryAt and now >= check.retryAt then
            if check.player then requestPeer(id, check) else peerChecks[id] = nil end
            reconcileGhostState()
            break
        end
    end
    for _, s in pairs(slots) do
        if s.active then
            tickPlayer(s, now)
        elseif s.retryAt and now >= s.retryAt then
            s.retryAt = nil
            if ready(s) then request(s, "restore") end
            reconcileGhostState()
        end
    end
end

local function enableProtection(player)
    if not player or not getSandboxVar("EnableGhostOnSpawn", true) then return end
    local index = player:getPlayerNum()
    local previous = slots[index]
    if previous then
        if previous.player == player then return end
        clearProtection(index)
    end
    syncSandBoxVar()
    slots[index] = { index = index, player = player, active = true, admin = false }
    reconcileGhostState()
end

local function OnGameStart()
    gameStarted = true
    enableProtection(getPlayer())
end

local function onCreatePlayer(index, player)
    -- 手把既有角色只有這個事件，也能取代死亡的第 0 槽。開局 UI 初始化不算重生。
    if index ~= 0 or gameStarted then enableProtection(player) end
end

-- ============================================================================
-- Admin Context Menu（管理員右鍵選單）
-- ============================================================================

local function menuInvisible(player)
    -- compat-4222: 穩定後刪保護中的快取，保留本人開關讀取。
    if not separateFlags then
        local s = slots[player:getPlayerNum()]
        if s and s.player == player and s.active then return s.admin end
    end
    local ok, inv = pcall(ownInvisible, player)
    return ok and inv == true
end

-- 原版面板同一路徑；選單打開到點擊之間可能已換角色或失去權限。
local function onAdminToggleGhost(player)
    if not player or getSpecificPlayer(player:getPlayerNum()) ~= player then return end
    local s = slots[player:getPlayerNum()]
    if s and (player ~= s.player or not ready(s)) then return end
    local ok, capable = pcall(hasInvisibleCapability, player)
    if not ok or not capable then return end
    local enabled = not menuInvisible(player)
    if s then
        setAdminState(s, enabled)
    elseif player:getPlayerNum() == 0 then
        adminGhostToggle = enabled
    end
    pcall(function() player:setInvisible(enabled) end)
    if isClient() then
        pcall(function() sendPlayerExtraInfo(player) end)
    end
    if enabled then
        pcall(function() player:setHaloNote(getText("UI_admin_ghost_enabled")) end)
    else
        pcall(function() player:setHaloNote(getText("UI_admin_ghost_disabled")) end)
    end
end

--- 管理員顯示保護狀態的回呼函式
local function onAdminShowStatus(player)
    if not player then return end
    local s = slots[player:getPlayerNum()]
    local active = s and s.active or false
    local remainSec = "nil"
    if s and s.endMs then
        remainSec = tostring(math.max(0, math.ceil((s.endMs - getTimestampMs()) / 1000)))
    end
    local invOk, inv = pcall(function() return player:isInvisible() end)
    local statusMsg = string.format(
        "[SafeSpawn] invisible=%s | spawnProtectActive=%s | remain=%ss | enterGhost=%s | isOnTickRegistered=%s | adminGhostToggle=%s",
        tostring(invOk and inv),
        tostring(active),
        remainSec,
        tostring(active),
        tostring(isOnTickRegistered),
        tostring(menuInvisible(player))
    )
    print("[MinidoracatSafeSpawn] [DEBUG] " .. statusMsg)
    pcall(function() player:setHaloNote(statusMsg) end)
end

--- 右鍵選單：有隱形權限（ToggleInvisibleHimself）的人才看得到
local function onFillWorldObjectContextMenu(playerNum, context, worldObjects, test)
    if test then return true end
    local player = getSpecificPlayer(playerNum)
    if not player then return end

    -- 選單只切換本人開關，伺服器也會驗證同一個權限。
    -- 不用 isAdmin()：identity 比較，42.21 MP 的 admin 帳號也回 false（2026-10-10 E2E 實測）。
    local ok, capable = pcall(function()
        return hasInvisibleCapability(player)
    end)
    if not (ok and capable) then return end

    local mainOption = context:addOption(getText("UI_admin_menu_title"))
    local subMenu = ISContextMenu:getNew(context)
    context:addSubMenu(mainOption, subMenu)

    local ghostLabel = menuInvisible(player) and getText("UI_admin_ghost_disable") or getText("UI_admin_ghost_enable")
    subMenu:addOption(ghostLabel, player, onAdminToggleGhost)
    subMenu:addOption(getText("UI_admin_show_status"), player, onAdminShowStatus)
end

-- 原版同步與 Lua 回覆不保證同序，且 RefreshCheats 不指出是哪位玩家。
local function onRefreshCheats()
    local quietAt = getTimestampMs() + 1000
    -- compat-4222: 穩定後刪。原版 forced 快照可能比第一次校正還晚到。
    for _, check in pairs(peerChecks) do
        if check.player then
            check.seq = nil
            if not check.player:isInvisible() then
                check.granted = false
                check.retryAt = nil
            elseif not check.granted then
                check.retryAt = quietAt
            end
        end
    end
    for _, s in pairs(slots) do
        if s.waitingFor == "restore" then s.refreshPending = true end
        if s.retryAt then s.retryAt = quietAt end
        -- compat-4222: 穩定後刪本人單層校正，保留額外層的選單狀態。
        if not separateFlags and s.verified ~= nil and not s.waitingFor and ready(s) then
            if s.player:isInvisible() ~= s.verified then s.retryAt = quietAt end
        elseif separateFlags and ready(s) then
            setAdminState(s, menuInvisible(s.player))
        end
    end
    reconcileGhostState()
end

-- compat-4222: 穩定後刪。Connected 登錄或離線才重新配對，不把舊回覆交給重用同一 ID 的人。
local function onRosterChanged()
    local now = getTimestampMs()
    for id, check in pairs(peerChecks) do
        local p = getPlayerByOnlineID(id)
        if check.player ~= p then
            -- 通知也可能比上一個角色的離線封包早；期限內只保留重查資格。
            check.player = now < check.bindUntil and p or nil
            check.seq = nil
            check.granted = false
            check.retryAt = check.player and now or check.bindUntil
        end
    end
    reconcileGhostState()
end

-- compat-4222: 穩定後刪旁觀者校正。廣播只要求重查，不拿延遲的訊息直接覆蓋原版授予。
local function checkRemote(command, args)
    local id = args.id
    if type(id) ~= "number" then return end
    local p = getPlayerByOnlineID(id)
    if command == "cleanup" then
        local check = { bindUntil = getTimestampMs() + 30000 }
        peerChecks[id] = check
        if p then
            requestPeer(id, check)
        else
            check.retryAt = check.bindUntil
        end
        reconcileGhostState()
        return
    end
    local check = peerChecks[id]
    if not check or not check.seq or check.seq ~= args.seq then return end
    check.seq = nil
    if not p or check.player ~= p or p:isLocalPlayer() then
        peerChecks[id] = nil
        return
    end
    check.granted = not args.clear
    if args.clear then pcall(function() p:setInvisible(false) end) end
end

local function OnServerCommand(module, command, args)
    if module ~= "MinidoracatSafeSpawn" or type(args) ~= "table" then return end
    -- compat-4222: 穩定後刪舊版旁觀者通知，保留一般序號核對。
    if not separateFlags and (command == "cleanup" or command == "confirmClear") then
        checkRemote(command, args)
        return
    end
    if type(args.seq) ~= "number" then return end
    local s
    for _, candidate in pairs(slots) do
        if candidate.seq == args.seq and candidate.waitingFor == command then s = candidate; break end
    end
    if not s or not ready(s) then return end
    local player = s.player
    s.waitingFor = nil
    if command == "claim" then
        if args.granted then  -- 准：下一個 OnGhostTick 照常起算倒數
            -- 恢復時間在本機換成時鐘：伺服器不知道玩家的時區。算不出來也照常保護，只是少一行提示。
            if args.left then
                local ok, note = pcall(function()
                    return getText("UI_ghost_limit_left", args.left, clockAfter(args.refillSec))
                end)
                s.limitNote = ok and note or nil
            end
            print("[MinidoracatSafeSpawn] Claim granted, left " .. tostring(args.left)
                .. ", refill in " .. tostring(args.refillSec) .. "s")
            return
        end
        -- 拒：只撤本槽。伺服器找不到主帳號時沒有額度時間，不能顯示為次數用完。
        s.active = false
        reconcileGhostState()
        -- compat-4222: 穩定後刪。拒絕時不會走到期流程，也要還原首次 tick 前的重授或其後晚到的快照。
        if not separateFlags then request(s, "restore") end
        if not args.waitMinutes then
            print("[MinidoracatSafeSpawn] WARN: claim denied without a refill time")
            return
        end
        print("[MinidoracatSafeSpawn] Claim denied, wait " .. tostring(args.waitMinutes) .. " min, refill in "
            .. tostring(args.refillSec) .. "s")
        pcall(function()
            player:setHaloNote(getText("UI_ghost_limit_reached", args.waitMinutes,
                clockAfter(args.refillSec)))
        end)
        return
    end
    if s.refreshPending then
        -- 其他玩家也能觸發事件。連續廣播只排一次，安靜一秒再查，不能套上撤銷前的回覆。
        s.retryAt = getTimestampMs() + 1000
        reconcileGhostState()
        return
    end
    -- compat-4222: 穩定後刪單層還原，保留額外層校正。本人變更一律由原版同步。
    if not separateFlags then
        local ok, capable = pcall(hasInvisibleCapability, player)
        setAdminState(s, ok and capable and args.invisible == true)
        if ok and not capable then s.verified = args.invisible == true end
        -- 42.22 管理員也能授予無本人權限的角色，這裡只能套伺服器回傳的值。
        pcall(function() player:setInvisible(args.invisible == true, true) end)
    elseif type(args.extraInvisible) == "boolean" then
        setAdminState(s, menuInvisible(player))
        pcall(function() player:setExtraInfoFlag(CheatType.INVISIBLE, args.extraInvisible) end)
    end
end

Events.OnFillWorldObjectContextMenu.Add(onFillWorldObjectContextMenu)

-- ============================================================================
-- Event Registration (Build 42 Compatible)
-- ============================================================================

Events.OnGameStart.Add(OnGameStart)
-- 單機手把會在地圖就緒前預填玩家槽，等 OnCreatePlayer 才能起算。
if isClient() then Events.OnNewGame.Add(enableProtection) end
Events.OnCreatePlayer.Add(onCreatePlayer)
Events.OnCoopJoinFailed.Add(clearProtection)
Events.OnPlayerDeath.Add(OnPlayerDeath)
Events.OnDisconnect.Add(onDisconnect)
-- compat-4222: 穩定後刪舊版名單事件。
if not separateFlags then Events.OnMiniScoreboardUpdate.Add(onRosterChanged) end
Events.RefreshCheats.Add(onRefreshCheats)
Events.OnServerCommand.Add(OnServerCommand)

print("[MinidoracatSafeSpawn] SafeSpawnMain.lua loaded successfully")
