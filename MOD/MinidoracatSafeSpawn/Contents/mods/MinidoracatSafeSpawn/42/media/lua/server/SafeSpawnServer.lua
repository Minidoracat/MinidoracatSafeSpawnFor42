---
--- MinidoracatSafeSpawn - Server-side Command Handler
--- claim：舊角色登入保護的次數上限（沙盒 NormalGhostLimit／NormalGhostWindowMinutes），准了才記下時間。
--- restore：回報伺服器端的隱形真值。登入／重生保護只在 client 本機生效；
--- 回覆的序號只用於配對，不接受 client 指定旗標或帳號。
---

print("[MinidoracatSafeSpawn] Loading SafeSpawnServer.lua...")

-- 帳號 → 計算時段內每次准許的時間（getTimestamp()，伺服器時鐘的秒，舊的在前）。Global ModData 由引擎
-- 跟世界一起存讀：開服 IsoWorld.init 讀回，定期存檔／save／正常關服的 ServerMap.QueuedSaveAll 寫入
-- （ServerMap.java:411）。當機時上次存檔之後的紀錄會遺失。
local CLAIMS = "MinidoracatSafeSpawn_NormalGhostClaims"

--- 舊角色登入申請：時段內次數沒到上限就准並記下時間，到了就拒並回報還要等幾分鐘。
--- 開了上限時附上幾秒後恢復 1 次（准：最舊一筆過期；拒：時段內剩 limit - 1 筆），准時另附還剩幾次；
--- client 把秒數換成玩家電腦的時鐘顯示。
--- 只回數字，提示文字由 client 組：專用伺服器的 Translator 沒有 MOD 的鍵，也不知道玩家的時區。
local function onClaim(player, seq)
    local vars = SandboxVars and SandboxVars.MinidoracatSafeSpawn
    local limit = vars and tonumber(vars.NormalGhostLimit) or 0
    if limit <= 0 then
        sendServerCommand(player, "MinidoracatSafeSpawn", "claim", { seq = seq, granted = true })
        return
    end
    local windowSec = (vars and tonumber(vars.NormalGhostWindowMinutes) or 60) * 60
    -- 副槽名稱可在原版手把選單編輯。主帳號和槽位才是伺服器讀取舊角色的身分。
    local slot, owner, key = player:getPlayerNum(), player, CLAIMS
    if slot ~= 0 then
        owner = getPlayerByOnlineID(player:getOnlineID() - slot)
        if not owner or owner:getPlayerNum() ~= 0 then
            sendServerCommand(player, "MinidoracatSafeSpawn", "claim", { seq = seq, granted = false })
            print("[MinidoracatSafeSpawn] WARN: cannot identify primary account; claim denied")
            return
        end
        key = CLAIMS .. "_Coop" .. tostring(slot)
    end
    local name, now = owner:getUsername(), getTimestamp()
    local book = {}  -- 重建：丟掉時段外的時間，空了就拿掉整個帳號（表只留最近時段內有申請的人）
    for user, stamps in pairs(ModData.getOrCreate(key)) do
        local kept = {}
        for _, t in ipairs(stamps) do
            if now - t < windowSec then kept[#kept + 1] = t end
        end
        if #kept > 0 then book[user] = kept end
    end
    local mine = book[name] or {}
    local granted, waitMinutes = #mine < limit, 0
    local left, refillSec
    if granted then
        mine[#mine + 1] = now
        book[name] = mine
        left, refillSec = limit - #mine, mine[1] + windowSec - now
    else  -- 等到時段內只剩 limit - 1 筆
        refillSec = mine[#mine - limit + 1] + windowSec - now
        waitMinutes = math.max(1, math.ceil(refillSec / 60))
    end
    ModData.add(key, book)
    sendServerCommand(player, "MinidoracatSafeSpawn", "claim",
        { seq = seq, granted = granted, waitMinutes = waitMinutes, left = left, refillSec = refillSec })
    print("[MinidoracatSafeSpawn] Server: claim " .. tostring(name) .. " " .. (granted and "granted" or "denied")
        .. " " .. #mine .. "/" .. limit .. (granted and "" or " wait=" .. waitMinutes .. "m"))
end

-- compat-4222: 穩定後刪首次連線快照校正。以物件去重，登入後的重授不可再清。
local initial, checkInitial
if getModStorage == nil and isServer() then
    initial = {}
    local tracked = 0
    checkInitial = function(p)
        if initial[p] ~= nil then return end
        tracked = tracked + 1
        initial[p] = false
        local vars = SandboxVars and SandboxVars.MinidoracatSafeSpawn
        if vars and vars.EnableGhostOnSpawn == false then return end
        if not p:isInvisible() then return end
        pcall(function() p:setInvisible(true) end) -- 單參數：保留有權者，無權者清回 false
        if p:isInvisible() then return end
        initial[p] = true
        print("[MinidoracatSafeSpawn] Server: cleanup " .. tostring(p:getUsername()) .. " before=true after=false")
        sendServerCommand("MinidoracatSafeSpawn", "cleanup", { id = p:getOnlineID() })
    end

    local function checkConnections()
        local players = getOnlinePlayers()
        local count = players:size()
        for i = 0, count - 1 do checkInitial(players:get(i)) end
        if tracked > count then
            local live = {}
            for i = 0, count - 1 do
                local p = players:get(i)
                live[p] = initial[p]
            end
            initial = live
            tracked = count
        end
    end
    Events.OnServerStarted.Add(function() Events.OnTickEvenPaused.Add(checkConnections) end)
end

local function onClientCommand(module, command, player, args)
    if module ~= "MinidoracatSafeSpawn" then return end
    if not player then return end
    local seq = type(args) == "table" and type(args.seq) == "number" and args.seq or nil
    -- compat-4222: 穩定後刪。封包可早於首次 OnTickEvenPaused，不能把未校正的快照回傳給本人。
    if checkInitial and (command == "claim" or command == "restore") then checkInitial(player) end
    if command == "claim" then
        onClaim(player, seq)
        return
    end
    -- compat-4222: 穩定後刪旁觀者校正。只允許確認曾清理且仍可見的角色，不接受任何旗標寫入。
    if initial and command == "confirmClear" and seq and type(args.id) == "number"
        and args.id >= 0 and args.id <= 32767 and args.id % 1 == 0 then
        local target = getPlayerByOnlineID(args.id)
        local clear = target and initial[target] and not target:isInvisible()
        sendServerCommand(player, "MinidoracatSafeSpawn", command,
            { seq = seq, id = args.id, clear = clear == true })
        return
    end
    if command ~= "restore" then return end

    local reply = { seq = seq, invisible = player:isInvisible() }
    if getModStorage ~= nil then
        reply.extraInvisible = player:isExtraInfoFlagSet(CheatType.INVISIBLE)
    end
    sendServerCommand(player, "MinidoracatSafeSpawn", command, reply)
    print("[MinidoracatSafeSpawn] Server: " .. command .. " " .. tostring(player:getUsername())
        .. " invisible=" .. tostring(reply.invisible))
end

Events.OnClientCommand.Add(onClientCommand)

print("[MinidoracatSafeSpawn] SafeSpawnServer.lua loaded successfully")
