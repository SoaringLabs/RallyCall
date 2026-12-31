<div align="center">

**English** · [简体中文](README.zh-CN.md)

![RallyCall for WoW Forever. A party of four needs a healer for Scholomance.](docs/brand/cover-en.png)

**[Download v0.2.1](https://github.com/SoaringLabs/RallyCall/releases/download/v0.2.1/RallyCall-0.2.1.zip)** · [Website](https://wow-rallycall.soaring-labs.com/) · [Installation](#installation) · [Release notes](https://github.com/SoaringLabs/RallyCall/releases/tag/v0.2.1)

</div>

# RallyCall for WoW Forever

Playing a healer tonight? Pick **Scholomance** and filter for **No Healer**. Check who's already in the party, read the leader's note, and hit **Whisper** to ask for the last spot.

RallyCall uses the listings in WoW Forever’s built-in Group Finder. You can find a group, invite solo players, or post your own run. **Other players don’t need RallyCall.**

## Installation

1. Download the `RallyCall-*.zip` asset from the [latest release](https://github.com/SoaringLabs/RallyCall/releases/latest). Skip the source code archives.
2. Extract the `RallyCall` folder into `_forever_/Interface/AddOns/`. Check that the file is at `AddOns/RallyCall/RallyCall.toc`.
3. Restart WoW, log in, and type `/rally` or click the minimap icon.

## Find your next run

Open **Choose Activity** to pick one or more activities in the same category (dungeons, raids, quest zones, battlegrounds, or custom) and click **Search** (or press **Enter**) to query them in one request. Double-click a row to jump straight to a single activity. Hover the activity selector when multiple activities are active to see the full list, or click its clear button to reset.

**Find Groups** and **Find Players** share the same activity selection and search results. Switching tabs shows groups or solo players from the same results without a new search.

### Looking for a group?

Use **Tank** and **Healer** to filter dungeon groups by role presence or raids by registered counts (0, 1, or 2+ tanks and 0, 1, 2, 3, or 4+ healers). Dungeon and raid filters are remembered separately until reload. When groups list multiple activities, a **Hide multi-listed** pill appears next to them. Hover over it to preview which rows will be hidden, click to filter them out, and click again to bring them back. If you search for both Lower and Upper Blackrock Spire, groups listed for either one alone stay visible. The filter works locally without a new search and leaves your pinned group and **Find Players** unchanged.

Click **Size** to put the fullest parties first. The size limit belongs to the activity shown in the row. `+N` counts the group’s other activities. Hover to see which ones match your search. If their limits differ, the tooltip shows the group size and limit for each match.

Hover over a dungeon group to see each member’s class, level, and role. For raids, you’ll see a breakdown by class. Players choose their own roles, so check the note before you whisper.

**Whisper** opens chat. The check mark appears once you send a message. Click a row to dim a group you’ve ruled out. It stays dim when the list refreshes.

Click **Intro** to write an introduction for your character. Saving it won’t send a message. The next click fills in a whisper to the leader. Edit the text and press Enter to send. Hover to preview or right-click to edit. Under **Settings → Intro**, you can hide the button or enable direct sending. Direct resends require confirmation.

Right-click a group and choose **Block leader** to hide groups led by that exact full name across characters on this account. Click **Undo** in the footer within 8 seconds. To unblock someone, open **Blocked** in the footer or right-click a group and choose **Manage blocked leaders**. With 10 or more names, you can search by any part of a name. **Unblock all** clears the entire list, including names outside the search results. You can undo this within 8 seconds. Your own group and Find Players are unaffected.

### Need one more?

The **Zone** column shows the last area the game reported for each player, or your current zone for your own active solo listing when the search result omits it. A dash (`—`) means the area is unavailable or the listing has been removed. Hover over a row to read a truncated zone name.

In **Find Players**, select **Priest** and **Druid**, then **Healer** to see solo players from either class who’ve offered to heal. Click **Invite** if you can invite directly, or **Suggest** to ask your leader. A check mark means you’ve tried to invite them. Watch chat for the result.

### Starting your own group?

Close the built-in Group Finder and click **Create Group**. Pick up to 16 activities in one category, choose your role, and add a note like “Full clear, doing quests.” Click **List Group**. You can edit the listing as spots fill.

If you close the window before posting, RallyCall temporarily saves your activities and roles. You’ll need to retype the note.

Save up to five templates per character in **Settings → Raid Rules**. When creating or editing a raid listing, choose one **Join message** or leave it set to **None**. Raid leaders can also pick a message in settings without a listing. RallyCall waits three seconds after the first player joins and sends one message for everyone who joined together. It uses party chat until you convert to a raid, then raid chat. Converting alone won’t repeat the message.

<details>
<summary>Weekly quests, raid progress, and shortcuts</summary>

- **Dungeons** — Look for the weekly quest marker. A green check means you have the quest item. Click the pin icon on any dungeon row in the activity picker (checked or unchecked) to mark its entrance on the world map without changing your draft; when one dungeon is selected, the toolbar **Map** button is also shown.
- **Raids** — Check your character’s progress for the current lockout. Hover for individual boss kills and the instance ID when available.
- **Recent activities** — Reopen one of your last three searches after logging back in.
- **Settings** — Open **Settings → Interface** to change scale, background transparency, or minimap visibility. Auto Refresh is off by default under **General**. Choose 30 or 60 seconds to refresh while the window is open. Searches pause in combat.
- **Key binding** — Bind **Toggle RallyCall** in WoW’s key bindings under **RallyCall**.

</details>

## Languages and compatibility

RallyCall is built for **World of Warcraft: Forever**. It follows your game language, with English and Simplified Chinese included. Other locales use English for the addon UI. Activity names come from the game when available. Player notes stay in their original language.

The English UI has been previewed on the Chinese client. Live play on US and EU realms hasn’t been verified. If something looks off, [report an issue](https://github.com/SoaringLabs/RallyCall/issues) with your region, game language, and addon version.

[Development](docs/DEVELOPMENT.md) · [Brand assets](docs/brand/README.md) · [SoaringLabs](https://github.com/SoaringLabs) · [MIT license](LICENSE)
