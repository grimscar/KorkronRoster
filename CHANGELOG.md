# Changelog

## 2.16.0
- **Recipes keep up with the game by themselves.** When a patch changes a raid consumable's recipe, the first guildmate running Kor'kron Roster who opens that profession window brings the new recipe to everyone's Consumables views, gather lists and Craft prices, without waiting for a new version of the addon. Hover a **Craft** price to see whose profession window it came from. A material the addon didn't know yet shows on the gather list too.
- **Buy a part ready-made instead of gathering its materials.** On a gather list, click a part's **Where from** (Stonescale Oil, say): it's bought instead, with its price and cost, and its materials (Stonescale Eels and Leaded Vials) leave the list. Hover it to compare buying one with crafting it, and click again to craft it. Your choice counts on every gather list and in the Craft prices.
- The built-in recipes are from the game version of December 22 (nothing in them changed).

## 2.15.0
- **Prices for raid consumables**, on the Guild Bank tab's Consumables and Gather list views and in My Consumables:
  - **Buy** is what one costs at the auction house, and **Craft** is what its raw materials cost. The cheaper of the two shows in green. Hover Craft to see each material for one and its price.
  - The **Gather list** shows each material's price and what the amount still needed costs, and its summary line adds it all up.
  - The summary line of the Consumables view and of My list adds up what's short: what buying it would cost, and what its materials would cost.
  - Auction house prices come from **Auctionator**: the lowest buyout it saw the last time you searched for or scanned the item (hover a price to see how old it is). They update as soon as Auctionator finishes a search. Without Auctionator, only materials sold by vendors have a price.
  - Materials sold by vendors (vials, spices, thread and so on) always have a price: the game's own list price. Your reputation with a vendor can make it a little cheaper.
  - Anything without a price shows "-", and the totals say how many items have no price. Some consumables bind when picked up (Juju Power, the Blasted Lands buffs) and are never on the auction house.
- The My Consumables window is wider to make room for the prices.

## 2.14.0
- **Raid consumables in the Guild Bank tab**, for everyone:
  - **Consumables:** every raid consumable for all 27 specs, with how many the guild bank holds, a target, how many are short and how many crafts that takes, how it's made and which guildmates can craft it. Hover one to see which specs use it.
  - **Officers set the targets** (Hearth-Caller and up): click a Target and type how many the bank should keep. Targets reach the whole guild, and anyone who logs in later gets them from an officer.
  - **Gather list:** what's short, turned into the raw materials to gather or buy (grouped by where they come from, less what's already in the bank) and the parts to craft first. Crafts round up, so recipes that make two or three at a time are counted the way crafters make them.
  - The recipes come from the game's own data, so Forever's new consumables and their recipes are included, along with the latest patch's cheaper alchemy recipes (a Flask of the Titans now takes 20 Gromsblood and 6 Stonescale Oil).
- **My Consumables** (`/kr consumes`, or **My lists** on the Guild Bank tab's Consumables and Gather list views): your own consumables lists, separate from the guild bank's. Only you see them.
  - **One list per character or spec**, as many as you like: "Prot Warrior", "Fury Warrior", "Holy Priest" and so on. **New** starts one empty or from a spec's guide, with one of each kind of consumable the guide names so none replaces another; then you set how many of each you want. **Copy**, **Rename** and **Delete** too. Each character opens on the list it used last.
  - **My list** shows how many you want, how many this character has in its bags and bank, what's short and the crafts it takes. **Add consumables** puts any raid consumable on the list or takes it off.
  - **Gather list:** the raw materials to gather or buy for what's short, less what you carry, and the parts to craft first. It follows your bags as you loot.
  - On a list started from a spec's guide, hovering a consumable shows what on your list it doesn't stack with, the guide's other choices for the same buff, or when it's situational. When two that don't stack are both on the list (Juju Power and Elixir of the Grizzly, say), the guide's lower choice is marked **(fallback)**.
- **Raid plan windows:** drag a name from one plan's window onto a column in another plan's window to move them there: they go into that plan in the role you drop them on and come off the plan they were in. A name dragged from a window's member list goes straight into whichever plan you drop it on. If they're already in that plan, they just move to where you dropped them. Where windows overlap, the one in front takes the drop.

## 2.13.0
- **Raid attendance**, from Kor'kron Loot 1.7.0, which records who's in each raid while its loot master runs soft reserves. Install or update Kor'kron Loot to see it.
  - **Player cards** have a **Raids** section: this month's raids attended out of the raids that count, and the last raid. Its **Raider Card** button opens the full picture.
  - **Raider Card:** this month's raids one by one (in the raid with time and bosses, online but not in the raid, or not there), earlier months with full months marked, all time, and the loot they won in runs with Kor'kron Loot. Extra runs show apart and never count. Alts count for their main.
  - New **Raids** column on the Roster tab: this month's raids attended out of the raids that count, in green for a full month. Click it for the Raider Card.
- **The Guild Bank tab is for everyone now**, with a new **Stock** view: what's in the guild bank right now. Every item shows once, with how many there are, which bank tabs hold them and the item's type, plus the bank's gold. Search for an item, or pick a bank tab or a type. Hover an item for each tab's count and how fresh it is; shift-click to link it in chat.
- Whenever anyone running the addon opens the guild bank, it reads every tab they can see (nobody has to click through them) and sends what's there to everyone online straight away. Anyone who logs in later gets the newest copy from a guildmate who has it. The line above the list says when the bank was last looked at and by whom; hover it for each tab.
- **Officers-only tabs stay private:** the Guild Master marks which bank tabs only officers may see, with the **Officers-only tabs** button on the Stock view. Those tabs are never sent or shown. Until the Guild Master has marked them (or picked None), officers' visits share only the gold; members' visits always count.
- The history views (Log, People, Items and Days) stay for officers.
- Item names in the Guild Bank views now show in their quality's colour.
- **PvP ranks finally show.** Forever keeps your PvP rank as a track of rank points, which the addon couldn't read before, so everyone showed as Unranked and Weekly Honor stayed at 0. Now the PvP tab, player cards and tooltips show each guildmate's rank with its icon, how far they are to the next rank, this week's rank cap (and whether they've reached it) and the rank points they've earned this week.
- The **PvP tab** (it was PvP Standings) has three views:
  - **Standings:** each guildmate's rank, how far they are to the next one, the rank points they've earned this week and how many more this week's cap allows, their Honor (in orange when it's close to the 25,000 cap), HKs today, this week and lifetime, and the battlegrounds they've won and lost this week. Hover anyone for last week's points and kills and the season.
  - **Battlegrounds:** everyone's record as the game itself keeps it, from their very first battleground: games, wins and win rate, wins and losses in each battleground, killing blows and duels. Pick one battleground to see its flags, bases or towers, deaths and Marks of Honor. Switch between all time and this week.
  - **Rewards:** what each rank unlocks, straight from the game, how many guildmates have reached it, who's closest to it, and in which week of the season the weekly cap lets anyone reach it.
- The line at the bottom of the PvP tab says which week of the season it is, how high ranks can go this week and by the season's end, how long the season has left and which battleground has this week's Call to Arms, then how many guildmates are at this week's cap and the guild's battlegrounds won and lost this week.
- **PvP card:** click anyone on the PvP tab (or **PvP Card** on their player card) for their whole PvP picture: their rank, the points left this week, the next rewards, this week and last week, their Honor and Marks of Honor, and their record in each battleground.
- **Battleground record:** it comes from the game's own statistics, so every battleground counts, won or lost, including the ones before you installed this version. It's shared with the guild whenever it changes, along with your Honor and Marks of Honor.
- **Rank-ups:** a line in chat when a guildmate reaches a new PvP rank. You can turn it off in the options.
- Guildmates on 2.12.0 or older show a dash instead of a rank until they update, because those versions can't read Forever's ranks.
- New **Group Finder** tab (`/kr group`): who in the guild is free for a group right now. Press **List me**, pick what for (Dungeon, Raid, Battleground, Questing or Anything), your roles (Tank, Healer, DPS) and an optional note, and how long (1, 2 or 4 hours). Guildmates running the addon see you on their tab, with your level, class, roles, zone and how long you're free, and can click **Invite** to invite you to their group or right-click your name to whisper you.
- People within 5 levels of you are listed first, their level in green, and you get a chat line when one of them lists (you can turn that off in the options). A listing ends when you press **Unlist**, when its time is up or when you log off. Opening the tab, or logging in, asks who's listed, so you see everyone straight away.
- The window is a little wider to fit the new tab.
- **The roster at a glance:** a strip above the Roster tab shows the guild by level (a dot for each player at their level, in their class colour, bright when online, with your own level marked), by class and by race. Hover a level to see who's there. Click a level to show its ten levels, or a class or race to show only them. Click it again, or press **Clear**, to see everyone. They combine with the search box, Show offline and Mains only (with Mains only, a player shows if any of their characters fits).
- New **Race** and **iLvl** (average item level) columns on the Roster tab. Race comes from guildmates running the addon, and from the game for anyone else it knows; item level from guildmates running the addon.

## 2.12.0
- **Pop out raid plans:** the new **Pop out** button on the Raid Planner tab opens the plan you're looking at in its own window. Pop out as many as you like to see your plans side by side.
- Each window is a full board for its plan, with its own member list, search and filters. The list only leaves out who's already in that window's plan, so the same player can be in all of them: drag them in from each window's own list.
- Move a window by dragging its title and resize it from its bottom-right corner; the role columns stretch or shrink to fit. Each window opens in the same place, at the same size and with the same filters, next time.
- Renaming a plan renames its window, and deleting a plan closes it. Everyone can pop plans out; only the Guild Master can change them, as on the tab.

## 2.11.0
- New **Guild Bank** tab for officers (Hearth-Caller and up), also `/kr bank`: the guild bank's item and gold logs, kept for good. Whenever anyone running the addon opens the guild bank, it copies every log they can see (no need to click the log buttons) and shares it with the guild, so the history keeps growing after the game drops old lines.
- Four views: **Log** (every line, newest first), **People** (the items and gold each person put in and took out, and when they last did), **Items** (how much of each item went in and out, and who put in and took the most) and **Days** (each day's totals).
- Filter by person, item, items or gold (put in, taken out, moved), bank tab and dates: Today, Yesterday, the last 7 or 30 days, this month, last month, or your own From and To dates with hours. Click a name, an item or a day to see just its lines, or click any number in People, Items or Days to see every line behind it (a person's Items out, say, lists each thing they took out). The filters stay on as you switch views, so you can narrow down further or clear one to see more.
- The game only keeps the newest lines of each bank log (about 25), so a busy tab can lose lines if nobody with the addon opens the bank in time. The Log marks those spots. Times are to the nearest hour, because that's all the game gives.
- Officers who were offline catch up on the last 30 days of lines the next time they're online at the same time as a guildmate who has them.
- The window is a little wider to fit the new tab.
- Officers can now **mark a character as a main**, even one with no alts: in **Choose a Main** on its player card, pick the character itself (it's at the top of the list). The card then says "Main character (set by ...)", so you can tell who has already been checked. Guildmates on 2.10.0 don't see these marks until they update.
- Fixed: an enchant work order done through the trade window now completes on the requester's side too. Before, the requester had to press **Confirm Received** by hand.

## 2.10.0
- New **Raid Planner** tab (`/kr raids`): the Guild Master's raid line-ups for 10, 20 or 40 players. Each plan is a board with a column per role (Tank, Off Tank, Melee DPS, Ranged DPS, Healer): the raid at the top of each column, that role's bench below. The Guild Master drags guild members from the list on the left (by class, highest level first) into place, or right-clicks a name to move it, and can keep, copy, rename and delete as many plans as they like.
- The count at the top turns red when a plan has more people in the raid than its size, and a red **!** marks two characters of the same player in the same raid.
- Everyone in the guild running the addon sees the plans, read-only.
- The window is a little wider to fit the new tab.
- **Officers can set mains and alts** for anyone in the guild, including players who don't run the addon. On someone else's player card, officers (Hearth-Caller and up) get a **Main** button: pick the character this one is an alt of from a searchable list, or **No main** to clear it. Everyone running the addon sees the link, and the card says which officer set it.
- A player's own choice of main still counts over an officer's. If they pick one themselves, the officer's button is greyed out on their card.
- Links set while you were offline arrive the next time you're online at the same time as an officer.

## 2.9.1
- **The guild's crest**, the Kor'kron Guard's tabard emblem on crimson, now sits in the title band of every window, the same in all the Kor'kron mods. After updating, restart the game once (not just `/reload`) so the new art loads.

## 2.9.0
- **A new look, shared by all the Kor'kron mods:** iron frames with a blood-red title band, new lettering, darker buttons with the open tab and the main action in red, slim scroll bars, check boxes and menus, and a round minimap button. The options page in the game's Settings and the tab on the game's guild window keep the game's look. After updating, restart the game once (not just `/reload`) so the new art and lettering load.

## 2.8.0
- New **Guild Log** for officers (Hearth-Caller and up): who joined, left, was kicked, promoted or demoted, by whom and when, newest first. Open it with the **Guild Log** button on the Roster tab or `/kr log`.
- It starts with what the game's own guild log still holds, then adds to it each time you log in or open it, so the history stays after the game drops it. Each officer has their own copy, and "Clear guild data" doesn't erase it.
- Times are to the nearest hour, because that's all the game gives. Click a line to open that player's card.

## 2.7.0
- The guild's ten ranks now have their real names in the game, so the addon's separate Kor'kron titles are gone. The Rank column, player card, inactivity report and tooltips all show each member's actual rank.
- **Set Rank** lists the guild's ranks below your own, and every change goes through the Confirm box. The game's guild rank permissions still apply.
- High Overlord, Warmaster, Blood Guard, Quartermaster and Hearth-Caller count as officers: they can use Set Rank and can cancel or give back any work order.
- Fixed: with the new ranks, older versions showed the wrong rank names, and Set Rank could move someone to the wrong rank. Please update, and don't use Set Rank on an older version.
- Until everyone updates, a work order cancelled or given back by a Blood Guard, Quartermaster or Hearth-Caller keeps showing as active for guildmates on an older version. It corrects itself after they update.
- `KorkronRoster:GetTitle` is removed.

## 2.6.0
- When the requester provides the materials, handing them over is tracked too. Trading or mailing the crafter every material for the whole order marks them **sent** on the requester's side, and the crafter's side marks them **received** when they arrive by trade or in the mailbox. Big orders can come in several trades or letters; they add up. Both sides get a chat line.
- The order card's Materials line says whether the materials have been sent and received, with a **Mark Sent** / **Mark Received** button for when tracking can't see them (for example, another of your characters sent them).
- New **History** on the order card: every step with who, the date and time, and whether it happened by trade, by mail or by hand. Everyone in the guild running the addon sees it, and it stays with the order in the Completed tab.
- If a crafter gives an order back after receiving your materials, you're warned in chat. The history keeps who had them.
- The card grows taller to fit a long history.
- Guildmates still on 2.5.0 can keep using work orders with you. They don't see the materials steps or the history, and a requester on 2.5.0 gets a second "claimed your work order" message when the crafter receives the materials.

## 2.5.0
- New work orders ask who provides the materials: you, or the crafter. The Work Orders tab shows the answer in a new **Mats by** column.
- Clicking an order opens its own card: the item, who asked and who's crafting it, who provides the materials and how many are needed for the whole order, the note, and buttons to claim, give back, mark sent, confirm or cancel it.
- Work orders finish in two steps: the crafter marks the order **sent**, then the requester **confirms** they have the items and it moves to Completed. Sent orders waiting for you are mentioned when you log in, and one nobody confirms moves to Completed after 7 days.
- Trades and mail are tracked for you. Trading the requester the ordered items (or putting the enchant on their item) marks the order sent and confirmed in one go. Mailing them marks it sent, and it's confirmed when the mail shows up in the requester's mailbox.
- Once an order is claimed, its card has ready-made whispers between the requester and the crafter: ask for the materials or say you'll get them yourself, say it's ready, say the materials are on the way, or ask how it's going. They go into your chat box with the item linked, so you can change them before pressing Enter.
- Names in work order chat messages can be clicked to whisper that person.
- Guildmates still on 2.4.0 can keep using work orders with you. Until they update, they don't see the materials answer, and a sent order shows as claimed until it's confirmed.

## 2.4.0
- New **Work Orders** tab: request a craft from the guild. **New Work Order** opens a searchable list of everything your guildmates can make (from their shared recipe lists) with who can craft it and the reagents. Pick an item, set a quantity and an optional note, and post it.
- Anyone else running the addon can claim an open order, and everyone sees who has it. Click an order to claim it, give it back, mark it complete once the items are traded or mailed, cancel it, or whisper the requester or crafter. Completing and cancelling ask first.
- New **Completed** tab: the history of finished orders, with who asked and who crafted them, kept for 180 days.
- The requester can cancel their own order. Officers and the Guild Master can cancel or release any order. Open orders nobody touches for 30 days expire.
- Chat messages when someone posts an order you can craft, when your order is claimed or completed, and when an order you claimed is cancelled.
- A Kor'kron tab on the side of the game's own guild window (J) opens the roster.
- New command `/kr orders`.
- When a guildmate runs a newer version, the chat message now says how to update (WowUp, or the GitHub page) and comes back at each login until you update, even when nobody running the new version is online.
- The main window is a little wider to fit the new tabs.

## 2.3.3
- Sturdier inside dungeons and raids: the game can hide some information from addons there. Kor'kron Roster now skips what it can't read instead of stopping, and a problem in one part no longer stops the rest. If something does go wrong, you'll see one short note in chat.
- Fixed: "today" and "this week" for honorable kills now follow the realm's calendar instead of each player's own PC clock, so guildmates in other time zones no longer show 0 kills for part of the day.
- `/kr help` is shorter.
- Faster in big guilds: sorting the PvP Standings and Recipes tabs, the roster scan and the "Guild crafters" tooltip line do far less work per member, which adds up in a guild of hundreds.

## 2.3.2
- Player card: the Kor'kron title and in-game rank are on their own line, so long titles no longer wrap over the online/zone line. Single-line fields are cut short with "..." instead of wrapping.
- Dropdown menus (Set Rank, main character) use the game's standard dropdown style: dark dialog background, grey border, gold section titles, a checkmark on the current choice. This replaces the yellow block.

## 2.3.1
- Fixed: changing someone's rank was blocked by the game ("blocked an action") and could get the addon disabled. Addons may not promote or demote directly. Picking a title that needs a rank change now opens a confirm box, and its Confirm button runs `/gpromote` / `/gdemote` through a secure click, which the game allows. Title-only changes (same in-game rank) still apply instantly. Not available in combat.
- The Guild Master's title is now High Overlord.

## 2.3.0
- Kor'kron titles shown instead of in-game ranks for everyone running the addon:
  - Guild Master: Warchief
  - Officer: Warmaster, Blood Guard, Quartermaster, Hearth-Caller
  - Veteran: Kor'Kron Vanguard
  - Member: Legionnaire, Oathbound, Hearthguard
  - Initiate: Scout
- Officers and the Guild Master can set ranks from the player card (Set Rank) or by clicking the Rank column on the Roster tab. Picking a title moves the in-game rank to match (promote/demote) and assigns the title. You can only change members below your own rank, matching the game's rules.
- Titles sync over the addon channel and are only accepted from Officers and the GM, for members below them. When someone logs in, one online officer re-shares the full title list.
- Tooltips, player cards and the inactivity report show titles.
- For other addons: `KorkronRoster:GetTitle("First Last")` returns the title, the in-game rank and the tier.

## 2.2.1
- Fixed overlapping windows (player card, inactivity report, recipe browser) drawing through each other. The window you opened or clicked last is now fully on top.

## 2.2.0
- New Roster tab (now the first tab): level, class, name, guild rank, location, last seen and public note. An orange * marks an officer note; hover to read it (officers only).
- Mains only toggle on the Roster tab: one row per player, with alts folded in ("Name (+2 alts)"). If an alt is online, the row shows as online, with "on <alt>" next to the zone.
- The status bar shows unique players alongside total characters.
- Inactivity report (Roster tab button or `/kr inactive`): players grouped into this week, 1 to 4 weeks, 1 to 3 months and 3+ months, each counted once by their most recently active character. Click a name for the player card.
- New commands `/kr roster` and `/kr inactive`.

## 2.1.0
- Player card: click a name in the roster for level, rank, zone or last seen, professions (click one to browse recipes), PvP, public note, officer note (officers only), and main/alt links.
- Mains and alts: on any of your own characters' cards, pick your main from the characters you've logged into on this account. Each of your other characters in the guild then shows as "Alt Name (Main Name)" in the roster, the Recipes tab and item tooltips once it logs in. A character's main is only accepted from that character itself, so nobody can claim someone else as an alt.
- Searching for a main's name also finds their alts.
- Name column widened to fit the main's name.

## 2.0.3
- Whisper with a selected recipe now fills in the link on the first click. Previously the first click opened an empty whisper because the text was added before the chat box finished switching to whisper mode.

## 2.0.2
- Whisper button in the recipe browser links the recipe you selected ("Could you craft [item] for me?"). Items the game hasn't loaded yet are fetched first, so the link works for guildmates' recipes too.
- The automatically highlighted first recipe is no longer linked; only one you click (or open from the Recipes tab).
- Recipes tab click-to-whisper uses the same reliable linking.

## 2.0.1
- Forever's two-part names ("First Last"): your own data was filed under your first name only, so you appeared twice and the full-name entry had no professions. The addon now learns your full name from the guild roster or its own messages, merges the entries, and treats "First Last", "First-Last" and "-Realm" variants as the same person.
- Existing duplicate entries are cleaned up automatically on first login.
- Whispers use the exact name the game reports for the player.

## 2.0.0

Rewrite into modules (`Core\`, `UI\`). Saved data from 1.0 is migrated automatically on first login.

### New
- Recipe lists are shared with the guild, so the recipe browser works for everyone, not just your own characters.
- Recipes tab: search every recipe in the guild and see who can craft it; click to whisper a crafter.
- "Guild crafters" line on item tooltips.
- Search box, sortable columns on every tab, height-resizable window.
- Minimap button, options panel, right-click on the addon compartment opens options.
- `/kr find`, `/kr sync`, `/kr options`, `/kr minimap`, `/kr version`.
- Notice when a guildmate runs a newer version.
- Alliance PvP rank names.
- Configurable PvP weekly reset day.

### Fixed
- Weekly honor never reset; it now restarts each PvP week.
- Today/weekly numbers from guildmates who last synced before a reset now show as 0 instead of stale values.
- Highest PvP rank could be read from the dishonorable-kills value.
- Every loading screen sent a sync request, and every guildmate answered at once. Sync now happens once per login with spread-out replies and a bandwidth-limited send queue.
- Any guildmate could overwrite another member's data; data is now only accepted from its sender.
- Members were identified by first name plus class, merging characters that shared both. Unknown classes defaulted to Warrior.
- Members who left the guild were never removed.
- Data from different guilds (alts) was mixed into one list.
- Opening the profession window with "Have Materials" checked, or viewing a linked profession, could replace or corrupt your recipe list.
- Scanning left the skill tab's headers expanded.
- The roster rebuilt every row and click handler on each refresh; it now only draws visible rows.

## 1.0.0
- Initial release: guild profession roster, recipe inspector for your own characters, PvP standings.
