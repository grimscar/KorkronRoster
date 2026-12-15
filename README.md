# Kor'kron Roster

A guild roster for **World of Warcraft: Forever** (Interface 16001) that shares professions, full recipe lists and PvP standings between guildmates.

## Features

- **Roster tab**: rank, race, item level, location, last seen and notes, with the guild at a glance above the list: a dot for each player at their level, the count of each class and race. Click a level, class or race to show only them. Turn on **Mains only** to fold alts into their main and see how many unique players the guild has. The **Inactivity** report groups players by when they were last on.
- **Guild Log** (officers): who joined, left, was kicked, promoted or demoted, by whom and when, from a button on the Roster tab. It starts with what the game's own guild log still holds and keeps it after the game drops it. Times are to the nearest hour.
- **Professions tab**: every guildmate's two main professions plus Fishing, Cooking and First Aid. Blue entries have a shared recipe list; click one to browse it.
- **Recipes tab**: every recipe known in the guild and who can craft it, with online crafters first. Click to whisper a crafter with a ready-made "Could you craft [item] for me?", or right-click to open their recipe list.
- **Work Orders tab**: ask the guild for a craft. **New Work Order** opens a searchable list of everything your guildmates can make; pick an item, set how many, say whether you'll provide the materials or the crafter should, add a short note if you like and post it. Anyone else running the addon can click the order to **claim** it, so everyone sees who's on it. If you provide the materials, they're marked **sent** when you hand them over and **received** when the crafter gets them. When the crafter trades or mails the items, the order is marked **sent**, and the requester **confirms** they have them. Trades and mail are noticed for you, and each order keeps a history of every step.
- **Completed tab**: finished work orders, who asked and who crafted them (kept for 180 days).
- **Raid Planner tab**: the Guild Master's raid line-ups. Each plan is a board for a 10, 20 or 40-player raid, with a column per role (Tank, Off Tank, Melee DPS, Ranged DPS, Healer): who's in the raid at the top of each column and the bench for that role below. Pop plans out into their own windows to see several at once. Everyone can look at every plan; only the Guild Master can change them (see below).
- **Group Finder tab**: who in the guild is free for a group right now. **List me** tells guildmates running the addon what you're up for (dungeon, raid, battleground, questing or anything), your roles and a note, for 1, 2 or 4 hours; the tab lists everyone who's free, those near your level first, with **Invite** to invite them (right-click a name to whisper). You get a chat line when someone near your level lists.
- **Guild Bank tab**: what's in the guild bank right now (**Stock**), for everyone, updated whenever anyone running the addon opens the bank. **Consumables**: every raid consumable, how many the bank holds, the officers' target for each and what's short; the **Gather list** turns what's short into the raw materials to gather or buy and the parts to craft first. Officers also get the bank's item and gold logs, kept for good and searchable by person, item, bank tab and dates, with totals of what each person put in and took out (see below).
- **My Consumables** (`/kr consumes`, or **My lists** on the Guild Bank tab's Consumables views): your own consumables lists, one for each character or spec. Start one from a spec's guide or empty, set how many of each you want, and see what this character has, what's short and the raw materials to gather (see below). Only you see your lists.
- **Item tooltips**: any item a guildmate can craft shows a *Guild crafters* line.
- **PvP tab**, in three views. **Standings**: each guildmate's PvP rank (Forever's season ranks) with its icon, how far they are to the next rank, the rank points they've earned this week and how many more this week's cap allows, their Honor, HKs today, this week and lifetime, and this week's battlegrounds won and lost. **Battlegrounds**: everyone's battleground record as the game keeps it (games, wins, win rate, each battleground, objectives, killing blows, duels), all time or this week. **Rewards**: what each rank unlocks, who has reached it and who's closest. The line at the bottom has the season's week, its caps and end, and this week's Call to Arms. Click a name for their **PvP card**. A chat line tells you when a guildmate ranks up. Daily and weekly numbers reset automatically; the reset weekday can be changed in the options.
- **Recipe browser**: searchable, collapsible categories, reagents with tooltips, shift-click to link in chat.
- **Player cards**: click a name for that member's details, professions, PvP, raids, notes (officer notes for officers) and linked alts.
- **Raid attendance** (with Kor'kron Loot installed, which records each raid): the player card's **Raids** section and the **Raider Card** show this month's raids attended out of the raids that count, each raid (in the raid with time and bosses, online but not in the raid, or not there), earlier months, all time and the loot won. The **Raids** column on the Roster tab shows this month's count for everyone. Extra runs never count, and alts count for their main.
- **Mains and alts**: on your own character's card, choose your main; your other characters then show as "Alt (Main)" to the whole guild. Officers (Hearth-Caller and up) can set the main on anyone else's card too, so players who don't run the addon can be linked. A player's own choice counts over an officer's.
- Searchable, sortable, resizable window. Minimap button, a Kor'kron tab on the side of the game's guild window (J), addon compartment entry and an options panel (Esc → Options → AddOns).

### Work orders in detail

- Click an order to open its card: the item, who asked and who's crafting it, who provides the materials, how many are needed for the whole order and whether they've been sent and received, the note, and the order's history. Its buttons claim the order, give a claim back, mark it sent (the crafter), confirm you have it (the requester) or cancel it. All but claiming and giving back ask first.
- **Trades and mail are tracked for you.** When the crafter trades the requester the ordered items, the order is marked sent and confirmed in one go. When the crafter mails them, it's marked sent as the mail goes out and confirmed once it shows up in the requester's mailbox (cash on delivery counts after it's paid). Enchants done through the trade window's "Will not be traded" slot count too. One trade or mail has to hold the whole order; otherwise use the buttons.
- **Materials from the requester are tracked the same way.** Once the requester has traded or mailed the crafter every material for the whole order, they're marked sent; once the crafter has them all, by trade or in their mailbox, they're marked received. They can come in several trades or letters. Mail in the crafter's mailbox counts while it's there, so if the crafter takes some letters out before the rest arrive, they can press **Mark Received** on the card's Materials line (the requester has **Mark Sent**). The same goes for anything tracking can't see, like materials sent from another character.
- **History:** every step of an order (posted, claimed, materials sent and received, sent, completed, given back, cancelled) with who did it, when, and whether by trade, mail or by hand. Everyone running the addon sees it, so there's a record both ways. If a crafter gives an order back after receiving your materials, you're warned in chat.
- A sent order the requester never confirms moves to Completed after 7 days.
- Once an order is claimed, its card has ready-made whispers between the requester and the crafter: asking for the materials (or saying you'll get them yourself), saying it's ready, saying the materials are on the way, or asking how it's going. They go into your chat box with the item linked, so you can change them before pressing Enter.
- The requester can cancel their own order. Officers and the Guild Master can cancel or release any order, to tidy up stale ones.
- You get a chat message when someone posts an order one of your characters can craft, when your order is claimed or sent, when materials are sent to you or your materials arrive, when the requester confirms an order you crafted, and when an order you claimed is cancelled. Sent orders waiting for you to confirm are mentioned again when you log in. Click the name in a message to whisper them.
- Open orders nobody touches for 30 days expire.
- Orders sync like everything else: you see changes as they happen, and when you log in you catch up on what you missed, history included.

### Raid Planner in detail

- **Making plans (Guild Master):** **New** starts an empty plan and asks for its name, **Copy** makes a new plan from the one shown (for example a 20-player version of a 40-player plan), **Rename** and **Delete** do what they say (Delete asks first), and the **10 / 20 / 40** buttons set the raid's size. Keep as many plans as you like and switch between them with the plan button on the left.
- **Placing people:** the guild's members are listed on the left by class, highest level first, with a search box, a class filter, **Online** and **Mains only**. Drag a name into a column's top half to put them in the raid in that role, or into its bottom half for that role's bench. Drop a name on another to put it just in front of them, drag it to another column to move it, or back to the list to take it off the plan. Right-click a name for a **Move to** menu instead.
- **Pop out:** **Pop out**, next to the plan button, opens the plan you're looking at in its own window. Pop out as many plans as you like to see them side by side. Each window has its own member list, search and filters, and the list only leaves out who's already in that window's plan, so the same player can go into every plan: drag them in from each window's own list. To move someone from one plan to another, drag their name from one window onto a column in the other: they come off the first plan and go into the second in that role. Move a window by dragging its title and resize it from its bottom-right corner; it opens in the same place, at the same size, next time. Esc closes the windows like the addon's other windows.
- **Warnings:** the count at the top turns red when more people are in the raid than the size allows (nobody is removed for you), and a red **!** marks two characters of the same player both in the raid.
- Click a name for their player card.
- **Everyone else** sees the plans read-only, picks which one to look at and can pop them out too. They're sent to the guild a few seconds after each change; someone who was offline gets the latest the next time they're online while the Guild Master is.

### Guild Bank in detail

- **Stock (everyone):** every item in the guild bank once, with how many there are, which bank tabs hold them and its type, sorted by type. Search for an item, or pick a bank tab or a type. Hover an item for each tab's count and how long ago that tab was looked at; shift-click it to link it in chat. The line above the list shows the bank's gold, how much is in it and the newest look; hover it for every tab.
- **Where the stock comes from:** whenever anyone running the addon opens the guild bank, it reads what's in every tab they can see, one tab after another (nobody has to click through them), and sends it to everyone online straight away. Anyone who logs in later gets the newest copy from a guildmate who has it. A tab the game didn't send in time is left as it was rather than shown empty.
- **Officers-only tabs:** the Guild Master marks the bank tabs only officers may see with the **Officers-only tabs** button (or picks None). Those tabs are never sent or shown. Until the Guild Master has marked them, officers' visits share only the gold, while members' visits always count.
- **Consumables (everyone):** every raid consumable for all 27 specs, with its category, how many the guild bank holds, the target, how many are short, how many crafts that takes, how it's made (or where it comes from) and which guildmates can craft it. Officers (Hearth-Caller and up) click a **Target** to set how many the bank should keep; targets reach the whole guild. Search for an item, pick a category, or show only those with a target or only those that are short. Hover a consumable to see which specs use it.
- **Gather list (everyone):** everything it takes to make what's short, down to the raw materials, less what's already in the guild bank: each material with where it comes from (Herbalism, Mining, Fishing, drops, vendors, hand-in items), how many are needed, how many the bank has and how many are still needed, then the parts to craft first (bars, blasting powders, oils and so on) with who can craft them. Crafts round up: a recipe that makes two or three at a time is counted the way crafters make it.
- **Where the recipes come from:** the game's own data, so Forever's new consumables are there too. The Juju and Blasted Lands hand-ins use the original game's amounts.
- **History (officers, Hearth-Caller and up):** the views below. Every member's visits to the bank count toward it.
- **Where the lines come from:** whenever anyone running the addon opens the guild bank, it reads every bank tab's log they're allowed to see and the gold log, adds what's new, and shares it with the guild. Nobody has to click the log buttons. Each line is kept once, however many people see it.
- **Views:** **Log** lists every line, newest first. **People** totals the items and gold each person put in and took out. **Items** shows how much of each item went in and out, and who put in and took the most. **Days** has a row per day. Click a column title to sort.
- **Filters:** type part of a name or an item, choose items or gold (all, put in, taken out, moved), a bank tab, and a date range: Today, Yesterday, the last 7 or 30 days, this month, last month, All time, or type your own **From** and **To** dates (like `11/20` or `11/20 8pm`). **Clear** shows everything again. Click a name, an item or a day to see just its lines; right-click a name for the player card, and shift-click an item to link it in chat.
- **Drilling down:** click any number in People, Items or Days to open the Log with every line behind it. A person's **Items out** lists each item they took out, an item's **Most taken by** lists that person's withdrawals of it, and a day's **Gold in** lists that day's gold deposits. The filters you clicked into show at the top and stay on when you switch views (a person's Items view shows what they moved), so you can narrow down further, or empty a box or press **Clear** to see more. A click matches that exact name; typing matches any name containing what you type.
- **Limits:** the game only keeps the newest lines of each bank log (about 25), so a busy tab can lose lines if nobody with the addon opens the bank in time. The Log marks each spot where lines may be missing. Times are to the nearest hour, because that's all the game gives. Moving items between tabs and buying a bank tab show in the Log but don't count as put in or taken out.
- **Catching up:** an officer who was offline gets the last 30 days of lines they missed the next time they're online at the same time as a guildmate who has them.

### My Consumables in detail

- **Lists:** **New** starts a list, empty or from a spec's guide (pick the class, then the spec). A guide's list holds one of each kind of consumable the guide names, its first choice, so none of them replaces another; the situational ones (against Demons, needing Engineering and so on) are left for you to add. **Copy** makes a new list from the one shown (Fury from Protection, say), **Rename** and **Delete** do what they say (Delete asks first). Switch lists with the list button. Each of your characters opens on the list it used last. Your lists are kept for your whole account and nothing about them is sent to the guild.
- **My list:** the consumables on the list, with how many you want, how many this character has (bags and bank), how many are short and how many crafts that takes, how each is made and which guildmates can craft it. Click a **Want** to set how many; a new item shows "set" until you do. On a list started from a spec's guide, two consumables that take the same place (Juju Power and Elixir of the Grizzly, say) don't stack, so the guide's lower choice is marked **(fallback)**: one to keep for when you run out. Hover either to see what on the list it doesn't stack with.
- **Add consumables:** every raid consumable. Click **Add** to put one on the list, or its check to take it off. Search for an item or pick a category. On a list started from a spec's guide, hovering a consumable shows the guide's other choices for the same buff, or when the guide uses it.
- **Gather list:** everything it takes to make what's short, down to the raw materials, less what this character has: each material with where it comes from, how many are needed, how many you have and how many are still needed, then the parts to craft first. It follows your bags as you loot.

## Installation

Put the `KorkronRoster` folder in `World of Warcraft\_forever_\Interface\AddOns`. Everyone in the guild should run the same version.

Recipe lists are shared once each person opens each of their profession windows with the addon installed.

## Commands

| Command | Action |
|---|---|
| `/kr` | Open or close the roster |
| `/kr roster`, `/kr prof`, `/kr pvp`, `/kr recipes` | Open a specific tab |
| `/kr inactive` | Inactivity report |
| `/kr log` | Guild log (officers) |
| `/kr find <text>` | Search the guild's recipes |
| `/kr orders` | Work orders: request a craft, or claim one |
| `/kr raids` | Raid planner |
| `/kr group` | Group finder: who's free for a group |
| `/kr bank` | Guild bank: what's in it, raid consumables and the gather list (everyone), its history (officers) |
| `/kr consumes` | My Consumables: your own lists of what you want, what you have and what to gather |
| `/kr sync` | Share your data and request everyone else's |
| `/kr options` | Options panel |
| `/kr minimap` | Toggle the minimap button |
| `/kr version` | Which guildmates run which version |

## How syncing works

All traffic uses the hidden `KRROSTER` addon channel on the guild, rate-limited to about 800 bytes/second.

- At login each client asks the guild once for profiles. Answers are spread over several seconds so the whole guild never replies in the same frame.
- Profiles (levels, skills, PvP) are re-sent only when they change, at most every 20 seconds.
- Recipe lists are advertised by checksum. A list is only transferred when someone's stored copy is out of date, and one request serves everyone who needs it.
- Data is only ever stored under the name of the player who actually sent it. The exceptions are the mains and alts and the consumable targets officers set, which are only accepted from officers, raid plans and the officers-only bank tabs, which are only accepted from the Guild Master, and the guild bank's lines and stock, which are what whoever opened the bank saw.
- Work orders: each change is shared when it's made. At login your addon compares a short fingerprint of your orders with the guild's, and only if they differ does one guildmate re-send theirs.
- Mains and alts set by officers: shared when they're set. At login your addon compares a fingerprint the same way, and an officer who's online re-sends them if yours is out of date.
- Consumable targets: the same as mains and alts. Each is shared when an officer sets it, and at login an officer who's online re-sends them if yours are out of date.
- Raid plans: the Guild Master's addon sends a short list of the plans and when each last changed, then the changed plans. At login your addon compares its copy and asks for any plan it's missing.
- Guild bank lines: sent each time someone's visit to the bank finds new ones. At login your addon says how far its copy goes, and one guildmate with newer lines sends the rest (up to 30 days back).
- Group Finder: one short message when you list or unlist. Opening the tab or logging in asks who's listed, and each guildmate who is answers once. Listings aren't saved; they end when their time is up or their owner logs off.
- Guild bank stock: sent after each visit to the bank (at most every 15 seconds while someone's busy there), a few messages per tab. At login your addon says how fresh each tab of its copy is, and one guildmate with a newer one sends it.
- Members who leave the guild are removed automatically.
- If a guildmate runs a newer version, you get a reminder in chat (and again at each login) until you update.
- Version 1.0 clients still see version 2 users and vice versa (professions and PvP only).
