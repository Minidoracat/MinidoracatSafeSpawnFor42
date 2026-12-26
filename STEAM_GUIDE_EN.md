<!-- 指南網址：https://steamcommunity.com/sharedfiles/filedetails/?id=3817838849 -->
<!-- Steam guide source (English): the full reference for this mod; the Workshop description only summarizes. Format and sync: pz-family-docs/release.md「完整說明：Steam 指南」 -->
<!-- 標題：📖 Safe Spawn Mod Guide: Protection, Settings & Known Limitations -->
<!-- 摘要：Guide to the Minidoracat Safe Spawn mod: when login and respawn protection starts and ends, what zombies do while you're protected, admin tools, sandbox options, known limitations and FAQ. -->
=== 🚀 Quick start
[b]繁體中文版：[/b][url=https://steamcommunity.com/sharedfiles/filedetails/?id=3817838819]安全重生保護 MOD 完整說明[/url]

The mod on Steam Workshop:
https://steamcommunity.com/sharedfiles/filedetails/?id=3653490664
[list]
[*] [b]Requirements[/b]: Build 42.23.0+, no other mods.
[*] [b]Game modes[/b]: singleplayer, multiplayer and dedicated servers; in multiplayer the server must enable this mod.
[*] [b]Who's protected[/b]: every player; no admin privileges needed.
[/list]
{{img:swarm-en.gif}}
[i]Multiplayer: while the countdown runs, the zombies around him don't attack.[/i]
[olist]
[*] [b]Enable it[/b]: subscribe and enable the mod (in multiplayer, the server owner adds it to the server).
[*] [b]Automatic start[/b]: protection starts when you log in or respawn, and the remaining seconds appear overhead.
[*] [b]Leave during the countdown[/b]: once "Spawn protection ended" appears overhead, zombies notice you as usual.
[*] [b]Change the durations[/b]: open the "Safe Spawn Protection" page in Sandbox Options (see "Sandbox options").
[/olist]
=== 🧰 When protection starts and ends
[h3]Start and end[/h3]
[list]
[*] [b]Start[/b]: when you log in (load a save or join a server) and when you respawn as a new character after dying. It does not turn on if "Enable Ghost on Spawn" is off.
[*] [b]When it starts counting[/b]: only after loading finishes and you can control your character. It counts real seconds, so a faster server clock doesn't shorten your protection.
[*] [b]End[/b]: protection ends when the countdown reaches 0, you die or you disconnect. Moving or attacking doesn't end it early.
[*] [b]Death[/b]: dying clears all protection state, and your new character gets a fresh protection period.
[*] [b]Split screen[/b]: each local player gets a separate countdown.
[*] [b]Already invisible[/b]: if you have permission and already turned invisibility on, or an admin granted it to you in multiplayer, you keep it at login. No countdown starts and no protection use is spent.
[/list]
[h3]New vs. returning characters[/h3]
[table]
[tr][th]Character[/th][th]Condition[/th][th]Option used[/th][th]Default[/th][/tr]
[tr][td]New[/td][td]Freshly created, survived less than about 6 in-game minutes; relogging within that time still counts as new[/td][td]New Character Ghost Time[/td][td]60 s[/td][/tr]
[tr][td]Returning[/td][td]Survived about 6 in-game minutes or more, then logs back in[/td][td]Veteran Ghost Time[/td][td]30 s[/td][/tr]
[/table]
[h3]Protection limit (optional, for server owners)[/h3]
[list]
[*] [b]Who it limits[/b]: the server owner can limit how many times a returning character gets login protection within a set period (multiplayer only; no limit by default). New characters and respawns after death aren't affected.
[*] [b]Uses left[/b]: the countdown text gets a second line, "Spawn protection uses left: X (+1 at HH:MM)", where HH:MM is the time on your computer's clock.
[*] [b]Limit reached[/b]: you get no protection for that login, and "Spawn protection limit reached. Available again at HH:MM (in about N min)" appears overhead.
[*] [b]What counts[/b]: a returning character reconnecting also counts. A use is spent as soon as the server approves it, even if you disconnect or die before the reply arrives.
[*] [b]Split screen[/b]: limits are tracked separately for each split-screen slot on the primary account. Changing a display name won't reset the limit or use up another player's allowance.
[/list]
=== 🧰 While you're protected
{{img:pass-en.gif}}
[i]Multiplayer: zombies walk past the player during the countdown. To tell if you're still protected, check the countdown text overhead; looking see-through alone doesn't mean you are.[/i]
[h3]What zombies do[/h3]
[list]
[*] [b]Singleplayer[/b]: zombies stop where they are. They don't walk up to you or bang on doors and windows, and go back to normal when protection ends.
[*] [b]Multiplayer stealth[/b]: protection reduces the risk of zombies spotting you or hearing your footsteps. Use the countdown to get away from the horde.
[*] [b]Targets cleared in multiplayer[/b]: any zombie that targets you keeps losing its target.
[*] [b]Multiplayer[/b]: the two effects above apply to zombies simulated by your own game, which usually includes the ones around your spawn point. See "Known limitations" for the exceptions.
[*] [b]Only in your own game[/b]: spawn protection doesn't hide you or freeze your movement on other computers. In split-screen multiplayer, other players on the same computer may not see you until protection ends.
[/list]
[h3]Countdown hints[/h3]
[list]
[*] [b]How often[/b]: as soon as protection starts, then every 10 seconds, then every second for the last 5.
[*] [b]Silent[/b]: it's text only; your character doesn't speak, so no sound attracts zombies.
[/list]
=== 🧰 Admin tools
{{img:admin-en.gif}}
[i]Right-click the ground → "SafeSpawn Admin Tools" → "Enable Invisibility", and the zombies chasing you stop.[/i]
[list]
[*] [b]Who sees them[/b]: multiplayer only, for roles that are allowed to toggle their own invisibility (admin, moderator, GM, observer, or a custom role with that permission); regular players don't see the menu.
[*] [b]Independent of the protection switch[/b]: they still work when "Enable Ghost on Spawn" is off.
[/list]
[h3]Enable / Disable Invisibility[/h3]
[list]
[*] [b]Same as vanilla[/b]: the same as "Invisible" in the vanilla admin panel: regular players can't see you, but roles allowed to see invisible players, such as GM, still can. It stays on after you log back in until you turn it off.
[*] [b]Separate from spawn protection[/b]: you can turn it on during the countdown; the countdown keeps running with its hints hidden, and you stay invisible after protection ends. Turning it off during the countdown doesn't cancel spawn protection.
[*] [b]With the vanilla admin panel[/b]: both control only your own invisibility. Saving the panel won't make spawn protection permanent. If another admin also granted you invisibility, you stay invisible until an admin revokes the grant, even if your own switch is off.
[/list]
[h3]Show Protection Status[/h3]
[list]
[*] Shows the internal state (invisible or not, seconds remaining, etc.) overhead and in the log, which helps with bug reports.
[/list]
=== ⚙️ Sandbox options
[list]
[*] [b]Where[/b]: the "Safe Spawn Protection" page of Sandbox Options.
[*] [b]Who sets them[/b]: the server owner, in multiplayer.
[/list]
[table]
[tr][th]Option[/th][th]What it does[/th][th]Default[/th][th]Range[/th][th]Settings file key[/th][/tr]
[tr][td]Enable Ghost on Spawn[/td][td]Turns login and respawn protection on or off[/td][td]On[/td][td]–[/td][td]EnableGhostOnSpawn[/td][/tr]
[tr][td]Veteran Ghost Time[/td][td]Protection for returning characters, in real seconds[/td][td]30[/td][td]1–600[/td][td]NormalGhostSeconds[/td][/tr]
[tr][td]Veteran Ghost Limit[/td][td]How many times a returning character can get protection within the limit window; 0 = no limit; multiplayer only[/td][td]0[/td][td]0–20[/td][td]NormalGhostLimit[/td][/tr]
[tr][td]Veteran Ghost Limit Window[/td][td]Length of the Veteran Ghost Limit window, in real minutes[/td][td]60[/td][td]1–1440[/td][td]NormalGhostWindowMinutes[/td][/tr]
[tr][td]New Character Ghost Time[/td][td]Protection for new characters, in real seconds[/td][td]60[/td][td]1–600[/td][td]NewStartSeconds[/td][/tr]
[/table]
[list]
[*] [b]Settings file keys[/b]: if you edit a dedicated server's sandbox settings file directly, the keys are under MinidoracatSafeSpawn.
[/list]
=== ⚠️ Known limitations
[list]
[*] [b]Other players nearby[/b]: in multiplayer, if another player is right next to your spawn point, zombies simulated by their game aren't affected by your protection and may still notice and attack you.
[*] [b]Zombies already next to you in singleplayer[/b]: they stop, but they don't back off, and may bite as soon as protection ends. Get away during the countdown.
[*] [b]Mods that control zombies in singleplayer[/b]: with mods such as Bandits, zombies may still creep toward you, and Bandits enemies can still attack you.
[*] [b]Movement traits[/b]: only protection that makes you invisible lets you temporarily ignore terrain and tree slowdown and pass through other characters. Singleplayer protection doesn't make you invisible, so movement stays the same.
[/list]
=== ❓ FAQ
[h3]I still get bitten or attacked during protection?[/h3]
[list]
[*] First update both the game and the mod. Older versions had issues such as protection not working at all in multiplayer and zombies still walking up to you; these were fixed across 1.3.1–1.5.0.
[*] If it still happens on the latest version, common causes are:
[list]
[*] Another player is nearby and the attacking zombie is simulated by their game (see "Known limitations").
[*] Protection has already ended: check whether "Spawn protection ended" appeared overhead.
[*] The server doesn't have this mod enabled, or the server owner turned off "Enable Ghost on Spawn".
[/list]
[*] If none of these apply, report it with your log file as described under "How to report".
[/list]
[h3]No protection when I logged in, and the overhead text says the limit is reached?[/h3]
[list]
[*] The server owner turned on "Veteran Ghost Limit" (see "Protection limit"). Log in after the time shown overhead and you'll be protected again.
[*] Your character still looks see-through: that's the game's own connection buffer, not this mod's protection. It clears as soon as you take a step, or about 15 seconds after logging in.
[/list]
[h3]Protection ends after a few seconds, doesn't match the setting, or the countdown shows "%1 minutes"?[/h3]
[list]
[*] [b]Ends after a few seconds[/b]: first check how many seconds "New Character Ghost Time" and "Veteran Ghost Time" are set to in Sandbox Options (1–600 seconds).
[*] [b]The countdown shows "%1 minutes"[/b]: that's a version before 1.5.0. Update both the game and the mod to the latest version.
[*] [b]Wrong duration after a server upgrade[/b]: since 1.5.0 durations are in real seconds instead of in-game minutes, and old values fall back to the defaults (30/60 seconds). If you had customized the durations, set them again once.
[/list]
[h3]Is a log message from this mod?[/h3]
[list]
[*] Every line this mod writes to the log starts with [MinidoracatSafeSpawn]. Messages without that prefix come from other mods or the game itself.
[/list]
=== 💬 How to report
[list]
[*] [b][url=https://github.com/Minidoracat/MinidoracatSafeSpawnFor42/issues]GitHub Issues[/url][/b]: please include
[list]
[*] your game and mod versions
[*] singleplayer or multiplayer
[*] what happened
[*] the log lines containing [MinidoracatSafeSpawn] (players: %USERPROFILE%\Zomboid\console.txt; servers: server-console.txt; remove private server details)
[/list]
[*] [b][url=https://discord.gg/Gur2V67]Discord[/url][/b]
[/list]
