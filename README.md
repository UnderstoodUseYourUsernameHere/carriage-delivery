<img width="952" height="547" alt="Fin2" src="https://github.com/user-attachments/assets/b29f6baf-9004-4412-9817-54dcc924807a" />
Made in Godot 4

# Carriage Delivery

## What it is:

Carriage Delivery is a game about hauling a crate of dragon fruit through a forest to Ratticus' cidery while skeletons try to rob your wagon. You gotta switch between steering on the map and sitting in the back to fight them off, because you can't do both at once!! Pick up the fruit, keep thieves out of the crate, maybe bring a ranger along for backup, and deliver whatever survives the ride.

## How to use


Itch demo link: https://mustardmustard.itch.io/carriagedelivery

Or, you can run it yourself:

1. Open Godot 4.
2. Import the project's `project.godot` file.
3. Press Play (▶) at the top, or `F5`.

## How to Play

You start the game inside the back of your carriage in a dark, unmapped forest. Click **Take the reins!** to hop into the map view and steer toward your next landmark, and click **Return to the cabin!** when skeletons show up so you can fight them off.

**Controls:**

- **A / D:** Steer the wagon while in the driver/map view. The wagon moves forward on its own.
- **LMB:** Switch views, pick up the sword resting on the right side of the cabin, and click skeletons (or their reaching arms) to slash them.
- **RMB:** Put the sword back down. (Switching views also stows it automatically!!!)
- **R:** Restart the delivery with a new forest layout.

Your wagon keeps rolling straight while you're in the back fighting, and skeletons take a few seconds to grab on and reach for the fruit, so you've got a little time to finish a turn before ducking back. It takes 3 sword hits to knock one off!!!

## Gameplay loop

Start out empty-handed and use the brass compass in your cabin, or the top-down map, to find **The Post** through the fog of war and load up 5 dragon fruit.

Once you have fruit in the crate, skeletons will start running up alongside the left and right openings of the carriage. If you're on the map, you only get warning arrows at the edge of the screen (amber when they show up, red when they're reaching in), so you have to jump back into the cabin, grab your sword, and whack them off before they steal a fruit.

Next, head for the **Rangers' Hut**. Its lantern ring is a sanctuary that scares off any pursuing skeletons. Pulling up to the hut pauses the ride and lets you either continue alone or recruit the ranger to ride in the cabin with you and help shoot thieves until his 6 arrows run out. (Which means he can only push away a skele 2 times)

From there, make the final push to **Ratticus' Cidery** to finish the run and get your delivery receipt. Each run shoulddddd make a new map, but you probably wont notice it as i didnt have the time to. 

## Features

- Procedural forest with trees, stones, clearings, and randomized landmark placement.
- Two views you switch between mid-ride: a top-down driving map with fog of war and a first-person carriage interior.
- Perspective cabin windows that project the actual trees, stones, and revealed landmarks from the map as you steer past them.
- A live cabin compass pointing toward the next objective, visual dragon fruit pips in the crate, and a swaying lantern.
- Auto-cruising wagon that holds its heading while you're busy fighting in the back.
- Skeleton thieves on both flanks with approach, grab, and reach-in phases, plus edge-of-screen threat warnings in the map view.
- Pick-up-and-stow sword combat with a custom sword cursor, swing recovery, hit flashes, and knockback.
- Rangers' hut sanctuary zone that drives off pursuing skeletons.
- Optional ranger escort riding in the cabin with a 6-arrow quiver who aims and fires at thieves.
- Delivery receipt tracking fruit delivered, time on the road, thieves repelled, sword hits/misses, fruit stolen, and hut repels.
- HUD, ranger stop screen, results screen, and instant restart.
- The cabin also steers itself away from the border made out of trees at the end of the game which is a cool sight to see in the first person view! 
- And... I dont know, just play the game? 

## Credits

- **Engine:** Godot 4
- **Font:** ATP-Pleasurize and the Godot default
