# Santa's List

A private list of the players you meet in World of Warcraft: Forever. Right-click a player's name in chat, their portrait, their party or raid frame, or their entry in the friends, guild or Recent Allies list, open Santa's List and tick what fits: Nice, Good player, Toxic: rude, Toxic: bigot, Ninja looter or Ninja puller (pulls before the group is ready and wipes it). Several marks can apply to the same person, and unticking the last one forgets them. Each mark remembers where and when you gave it (the dungeon you were in, or the zone), and once a player is on the list you can add a short note of your own, like "Needed on the robes as a warrior", from the same menu.

Your marks then show up wherever that player does. Their tooltip gets a line like "Santa's List: Rude, Looter" with your note under it, and Looking For Group shows the marks of everyone in a listing, both on the row and in a small box beside the group's tooltip. Good marks are blue and bad ones red, and the words are always there too, so you never have to tell colors apart.

By default, when a player with a bad mark invites you, gets invited by you, joins your group, is in a group you whisper or ask to join, trades with you or whispers you (only their first whisper per session), you get a red warning in the middle of the screen, the raid warning sound and a line in chat. When you join a group, one line in chat names everyone in it who is on your list, nice players too.

When a group that was in a dungeon ends, a small "Rate your group" card shows everyone you had in it, with a button per mark. One click marks a player, and the mark gets the dungeon as its place. Leave the card alone and it closes by itself. `/santa rate` shows the card for the group you are in now.

Nothing is ever shared. The list is saved on your PC only (in `WTF\Account\<account>\SavedVariables\SantasList.lua`) and is the same on all your characters. Copy that file to take the list to another PC.

Click the minimap button or type `/santa` to open the list. It's drawn as Santa's ledger: a parchment page with the Nice list and the Naughty list side by side, each player with their marks as icons and words, and a search box. When a name and the words don't both fit, the marks show as icons only. Hover a player to see all their marks with where and when each was given, and your note, and click to change their marks, write a note or remove them.

Right-click the minimap button, or type `/santa settings`, for the settings. There you choose which events warn you, whether joining a group gives the summary line, whether the rate card shows after dungeons, whether the warning shows in the middle of the screen and plays a sound, which bad marks warn at all (so a player marked Rude can stay on the list without setting off an alarm), whether marks show on tooltips and in Looking For Group, and whether the minimap button shows.

In chat, `/santa list` prints the list, `/santa First Surname` shows one player and `/santa remove First Surname` forgets them. `/naughty` works the same as `/santa`.

Inside dungeons and raids the game hides some player and group details from addons, so marks and warnings may not show there.
