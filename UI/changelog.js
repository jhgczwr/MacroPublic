window.CHANGELOG = [
  {
    v: "1.2.3",
    date: "2027-01-01",
    items: [
      "NewDungeons: a Hidden Room with BANNED in its panel is known as the Lotus Garden, and one with 2 locks counts as a Vault. They follow your settings for those rooms",
      "NewDungeons: when only locked rooms are left, it unlocks one instead of stopping. It also knows Unlock (Free)",
      "NewDungeons: on the last floor, once no Vault is left, it uses up the remaining Room Keys before the Floor Boss",
      "NewDungeons: fixed the map's name being missed after a Hidden Room. If it's still missed, it knows the map by its minimap",
      "NewDungeons: fixed it zooming in and out forever when the room you're in is at the edge of the map, and it sees rooms at the very top",
      "New treasures: Wish Plush and Ninja Headband. Burning Horn is known in the Shop",
      "New curse: Curse of Resolve. It starts on Curses to avoid, switch it off there if you want to play it",
    ],
  },
  {
    v: "1.2.2",
    date: "2026-12-31",
    items: [
      "NewDungeons: after a defeat it goes back to the lobby or presses Retry. There's a switch for it on the Dashboard. It stops after 3 defeats in a row",
      "NewDungeons: it no longer turns the camera, you already spawn facing the right way",
      "NewDungeons: fixed it spending Room Keys by mistake. With Only treasure rooms with items I want on, no Room Key is used on a treasure it doesn't know",
      "NewDungeons: knows Hidden Rooms (Curse of the Lost) and plays whatever room it turns out to be",
      "NewDungeons: if an unlocked room has an item you don't want, it picks another room instead of going in",
      "NewDungeons: only enters the Shop once you have enough coins (ModeConfig > Shop), or when it's the last thing before the Floor Boss",
      "NewDungeons: with Curse of the Summoner, Great Tomb Ring is ignored",
      "New treasures: Ice Lily and Freezing Rapier",
      "NewDungeons: fixed the Shop taking Grimoire and Katana for other items, so your Shop order is followed",
      "NewDungeons: saves a picture of every Shop it gets to, in the folder Logs > Shop",
      "Spots: drag on the map picture to draw a box. Units go anywhere inside it. Boxes can be moved, resized by their corners and removed with a right-click",
    ],
  },
  {
    v: "1.2.1",
    date: "2026-12-31",
    items: [
      "NewDungeons: new page ModeConfig > Conditionals. My curses keeps track of the curses you have. You can click them yourself too, and it's emptied when the dungeon ends or you press Reset",
      "Conditionals: with Curse of the Summoner or Curse of Isolation, the slots you pick aren't placed",
      "Conditionals: with Curse of Solitude, each unit is placed only once",
      "Conditionals: with Curse of Repulsion, units are placed 3x further apart, and closer together if they don't all fit",
      "New treasure: Ice War Fan (-10% Enemy Speed). It's in Shop, Vault and Treasures",
      "Curses and items are read better. If a curse's name is hard to read, it tries a few more times before stopping",
      "NewDungeons Dashboard: Normal Chests and Rare Chests counted for all time, Chest rewards and Star Remnants. Room Keys is gone from there",
      "Rooms are always picked by your Room priority. Closest to the boss is gone",
    ],
  },
  {
    v: "1.2.0",
    date: "2026-12-31",
    items: [
      "Closes the \"Don't Miss Out\" popup on the right of the lobby, in every mode",
    ],
  },
  {
    v: "1.1.9",
    date: "2026-12-31",
    items: [
      "New map: Lotus Garden (the dungeon's Final Boss), with a built-in walk. You can set spots for it on the Spots page",
      "NewDungeons: after the Final Boss it opens all your chests, then presses End Dungeon",
      "The chest rewards are counted on the Dashboard and sent to Discord, like in the old Dungeon",
      "NewDungeons: after End Dungeon it presses OK if Depths Unlocked shows, then New Dungeon, waits for the lobby and starts the next dungeon",
    ],
  },
  {
    v: "1.1.8",
    date: "2026-12-31",
    items: [
      "NewDungeons: every treasure has a switch under Treasures now",
      "If it doesn't know the treasure in a room, it clicks the room, rests the mouse on the treasure to see what it is, and remembers it until you restart",
      "New treasure: Katana (+15% Attack)",
      "New curse for Curses to avoid: Curse of Health (1.8x Enemy Health, except Bosses)",
    ],
  },
  {
    v: "1.1.7",
    date: "2026-12-31",
    items: [
      "New curse for Curses to avoid: Curse of Armor (every enemy is Armored)",
    ],
  },
  {
    v: "1.1.6",
    date: "2026-12-31",
    items: [
      "New mode: NewDungeons, for the updated dungeon. It reads the map, picks rooms, plays them, beats the floor boss and goes to the next floor. It's new, so it stops when it sees something it doesn't know",
      "NewDungeons settings are in ModeConfig. Drag your Room priority, and choose when it uses Room Keys",
      "NewDungeons Shop: buys from your list, first choice at the top",
      "NewDungeons Vault and Star Room: picks the treasure that's highest on your list",
      "NewDungeons Shrines and Cursed Rooms: choose which curses to reject or avoid",
      "NewDungeons Treasures tab: shows what each treasure does. Make bigger shows the whole list",
      "NewDungeons saves a picture when it sees something new, in the Logs folder on your PC. You can switch it off",
      "After pressing Teleport to Spawn, the macro waits 2 seconds before doing anything else",
    ],
  },
  {
    v: "1.1.5",
    date: "2026-12-30",
    items: [
      "Spots: Pick a spot now opens the enlarged map. Click to add spots, and it stays open until you press Done or Esc. If there's no picture of the map yet, you pick in Roblox like before",
      "Spots: move a spot you already have by dragging it on the enlarged map",
      "Spots: smaller dots on the enlarged map",
    ],
  },
  {
    v: "1.1.4",
    date: "2026-12-30",
    items: [
      "Spots: switches to the map you're on by itself",
      "Spots: the macro saves a picture of each map after its camera and walk. Click it to see it in full size and plan your units",
      "Spots: new Record Placement box. Choose spots on the map picture, or let it walk there first and record the units you place",
      "Spots: Clear map now clears the map picture. The new Clear placement units button clears your spots",
      "Hover text no longer gets cut off by the game window",
    ],
  },
  {
    v: "1.1.1",
    date: "2026-12-27",
    items: [
      "Dungeon: new option \"Only go to a hoard under\". Hoards count while you have fewer coins than that, and are ignored once you have more. 0 means always",
      "Dungeon: a player menu left open behind the room picker is now closed first. It blocked the click on the right room",
      "Pausing shows a sleeping bird over the game with Resume and Stop buttons. It fades away after 1 second",
      "Bird panel: a new picture for when the macro is paused",
      "Removed the small text under Screenshot the rooms before picking",
    ],
  },
  {
    v: "1.1.0",
    date: "2026-12-26",
    items: [
      "Dungeon rooms are read better: curses on the right room, a normal chest next to a rare one, thin Hoards, Shrines and the Shielding curse",
      "A misread room number (like 39 of 20) no longer makes the macro think it's the last room",
      "The loading screen is no longer taken for the room picker, which could lose a round",
      "Snowy Kingdom is recognized on the room panel",
      "Opening chests no longer gets stuck when an item is full (like Cursed Token 20/20). The macro opens the chest screen again and goes on with the rest",
      "Chest rewards: amounts of x1 (Stat Cube, Cursed Token...) are read right and faster",
      "The screen stays on while the macro runs. If Roblox's picture gets stuck small, the macro redraws it or waits instead of clicking in the wrong places",
    ],
  },
  {
    v: "1.0.9",
    date: "2026-12-25",
    items: [
      "Nightmare, Survival Mode: waits until the Host Lobby button stops moving before it clicks, and tries up to 3 times",
      "Bird panel: six new pictures for Nightmare, one for each defense it places",
    ],
  },
  {
    v: "1.0.8",
    date: "2026-12-25",
    items: [
      "Chest rewards are counted much more accurately, and Secret units are recognized more reliably",
      "If one chest reward can't be read, the rest of that chest is still counted",
      "Dungeon, Look one room ahead: when two rooms are worth the same, it picks the one that leads to more rooms. Small chests are no longer read as shops",
      "Summer Hunt: new Skip straighten camera switch on the Dashboard. It keeps the camera the way you spawn, so rounds start sooner",
      "Build order: cleaner page with icons, labels, a Duplicate button and Undo. Prio is now called Target",
      "Several accounts: Dungeon no longer gets stuck on an account whose build order is done",
      "Several accounts: Wait steps in a build order keep their time",
      "Several accounts: Chrollo's ability can be used on a unit another of your accounts placed. Needs Farm with all accounts on",
    ],
  },
  {
    v: "1.0.7",
    date: "2026-12-23",
    items: [
      "New MultiAcc tab under Custom, for playing with more than one account",
      "Process button: closes Roblox_SingletonEvent so you can open another Roblox. Press it before each extra one",
      "Each extra Roblox snaps into its own small window. F1 snaps them all, and they minimize with the macro",
      "Farm with all accounts: your accounts take turns in the same match. In Dungeon each account runs its own dungeon",
      "Manager: pick a build order, placing area or defense spots for each account, choose the main window with the crown, drag to reorder, and see how much RAM each Roblox uses",
      "L button: that account leeches. It places nothing and only jumps so it isn't kicked",
      "Nightmare: replacing walls no longer leaves a wall's menu open, and goes on from the spot where the walls ran out",
      "Build order: the Hordes step now has Press No instead of Press Ask. Steps you already had with Ask press No now",
    ],
  },
  {
    v: "1.0.6",
    date: "2026-12-23",
    items: [
      "Summer Hunt: fixed Play Here and Find Match for the game's new window with 3 buttons (Play Here, Find Match, Auto)",
      "Summer Hunt: fixed the macro not pressing Start after Open (Friends Only)",
      "Summer Hunt with Find Match: after a win or loss the macro presses Find Match on the results and waits for the map, instead of going back to the lobby",
    ],
  },
  {
    v: "1.0.4",
    date: "2026-12-22",
    items: [
      "New mode: Infinite. Pick a world and the macro starts its Infinite, plays it and replays it",
      "Infinite: set Stop at wave and the macro uses Vote to Lose at that wave, then replays. 0 plays until you lose",
      "Dashboard: Infinite shows the wave you're on, your best wave, rounds and rounds per hour",
      "Legend, Raid and Challenge: fixed the macro sometimes not pressing Start",
      "Settings: new Public Server section with a button to join the Discord",
    ],
  },
  {
    v: "1.0.3",
    date: "2026-12-22",
    items: [
      "The macro now updates itself: it checks for a new version when it opens. You can also press F9 or run Update.bat",
      "Updates keep your Settings and Logs",
    ],
  },
  {
    v: "1.0.2",
    date: "2026-12-22",
    items: [
      "Nightmare: you can now start in the first lobby too. The macro goes to the Heaven's Stadium lobby by itself, then starts as usual",
    ],
  },
  {
    v: "1.0.1",
    date: "2026-12-22",
    items: [
      "Dashboard: Infinity Castle, Legend, Raid and Misty Tower only show the numbers that matter for them. No more chest rewards there",
      "Dashboard: the Order list switch is no longer cut off in Raid and Misty Tower",
    ],
  },
  {
    v: "1.0.0",
    date: "2026-12-22",
    items: [
      "Fatcobo's version numbers start again from 1.0.0",
    ],
  },
];
