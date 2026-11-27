<img src="https://raw.githubusercontent.com/Jagerente/WaylaidWritRoute/main/branding/waylaidwritroute-logo-400.png" alt="WaylaidWritRoute logo, a writ with a map pin" width="96">

# WaylaidWritRoute: Craftsman's Writ Shopping & Route

Buys Craftsman's Writs in WoW Forever zone by zone. Pick zones on a map at the auction house, see what the writs and the items they ask for cost, buy them one click at a time, then follow a route to the NPCs who take them.

![The Writs tab at the auction house: a map of the Eastern Kingdoms with a mark on every zone, and the shopping list of Stranglethorn Vale writs with the price of each writ and its item](https://raw.githubusercontent.com/Jagerente/WaylaidWritRoute/main/branding/screenshots/auction.png)

## At the auction house

The auction house gets a **Writs** tab. On the left is a map of Kalimdor or the Eastern Kingdoms with a mark on every zone where someone takes writs. The number on a mark is how many writs you can still turn in there today: writs you turned in today don't count.

Hover a mark for the zone's reputation, a rough cost at recent prices and who takes the writs there (Kixxle in the Wetlands takes 5). Click it to add the zone's writs to the list on the right, click again to remove them.

Each writ in the list has two lines: the **Writ** itself, which starts the quest, and the **Item** you hand in. Each line shows its price or where you already have it (in bags, in the bank, in the mailbox, quest taken), and has its own **Buy** button. What you already have is not bought again. Switch a writ off to leave it out of the total. The total, the reputation it brings and the gold you are short of are under the list.

30 of the 150 writs have no place on the map: the game shows where they go only after you take their quests. Turn on **Writs with no place on the map** to add them to the list anyway.

## Buying

Opening the tab or picking zones looks nothing up. A line shows the usual price with ≈ (what you saw on earlier visits, or Auctionator's) or —. The main button first says **Find prices** and looks up every writ in the list that has no price; **Find price** on a line looks up that writ and its item. Found prices stay until you close the auction house.

Then the main button names the next lot and its price, like "Buy Craftsman's Writ: Azure Silk Hood (45s)" or "Buy Azure Silk Hood (2g)". Each click buys one lot, going down the list. You can also buy a single writ or item with the **Buy** button on its line.

- Of a writ and its item, the one with fewer listings is bought first.
- A writ is bought only while its item is on sale too, and in the amount it asks for: 150 Crafted Solid Shot on sale don't cover a writ that wants 200.
- A purchase takes only lots priced at most 20% above the cheapest one (adjustable). If the price went up since you first saw it, the button asks you to confirm.
- A lot that costs 50% more than usual (adjustable, 0 turns it off) also needs a confirm. The confirm counts only a second after the first click.
- A purchase takes the bought lot off the line without a new search. **Refresh prices** looks every line up again; right-click a line for just that one, or a writ's name for the writ and its item. A search you make yourself, in Auctionator or the auction house window, also fills in the line.
- Purchases arrive by mail. The list counts them as yours while they wait in the mailbox.

## Turning in

When you hold writs and leave the auction house, a small window lists them by zone with what each still needs: the mailbox, taking the quest, the item, or ready to turn in. The × hides it until you buy more writs.

At the top of the window is a reputation bar for your trade faction, like the experience bar: the solid part is your progress in the current rank, the lighter part is what the writs you hold will add ("Friendly, 1200 / 6000 (+300)"). Hover it for what is left to the next rank now, and where you end up after turning the writs in, also across a rank. It counts the writs' base reputation, without racial or other bonuses.

- Once you take a writ's quest, its line counts down the time until the quest fails: amber under 15 minutes, red under 5.
- **Take quest** uses the next writ in your bags, so you can take every quest without looking for the writs. You can bind a key to it.
- **Route** asks EasyFind GPS for a trip through every place where your writs go, starting from where you stand and moving on to the nearest next place. Writs for one NPC are one stop. Writs with no place on the map join once you take their quests.
- Without EasyFind GPS, **Route** puts a map pin on the nearest place.

## Settings

`/writs` (or `/waylaidwritroute`) shows the window of writs to turn in, `/writs options` opens the settings:

- The Auction tab sets the price jump guard and the dearer-than-usual check.
- The Turn-in tab turns the window on or off, binds the Take quest key and sets the window background.
- The Other tab has the minimap button, the language and a reset.
