# Jungle Food Web: Game Design

Working title. Status: approved by you on 2026-12-28.
Items marked **[my call]** are Claude's proposals, not something you asked for. Change any of them.

## 1. What we are making and why

A hard, realistic, first-person 3D survival game. Every player is an animal inside a crowded jungle food **web**, not a chain. You eat what your species really eats, avoid what eats you, complete quests, and rise in status to become more powerful animals. You play online with friends or strangers anywhere in the world.

**It succeeds if** you feel like a real animal: small, hungry, hunted, and proud when you finally rise.

### Goals
- Realistic look and sound, seen through each animal's own senses
- A true web: most animals are both hunter and hunted
- Quests required for every step up in status
- Unique skills for each species, stronger at higher status
- NPC animals keep the ecosystem in balance
- Hard, but fair: when you die, you understand why
- Runs on macOS
- Costs $0 beyond your Claude subscription

### Not in this version
- Playing as a plant
- Phones, consoles, VR
- Buying anything inside the game
- One giant 24/7 world (it needs a paid server)

### What would make it a failure
- "One eats one": a simple ladder where the bigger animal always wins
- Too many hunters and nothing to hunt
- Difficulty that feels random
- Cartoon-looking animals

### What matters most (your words, 2026-12-28)
"The most important thing is the biologic system and showing our perfect food webs." Motion and graphics are important too, and come second.
So: when time or speed forces a choice, correct biology wins, and the player must always be able to **see** the web and their place in it.

### Nothing is a copy (your words, 2026-12-28)
"In real, nothing is just repeated, just a little bit the same." So individuals of one kind look related, never identical:
- each animal has its own size, coat and temperament, and these change how it behaves and survives
- each plant and tree differs in shape, age, colour, lean and damage; no visible repeating pattern in ground or bark
- each day differs in weather and events; each new world differs in land, plants and animals

### Scale (your words, 2026-12-28)
"Huge map, people can feel like it is endless." "Lots of species just like Amazon." "More than 300 species. Not every grass's species is the same. Each animal has a lot of species, and each has differences."
- The forest is created around the player from the world's seed and has no edge. It replaces the 1 km map in section 4.
- 80 feeding groups form the web; more than 300 real Amazon species fill those groups. Every species differs in something real: size, active hours, habitat, look, defence or habits.
- Every place has its own mix of species.

## 2. Limits
- **Money:** only free tools and assets whose licence allows use in a game. A credits file lists every source.
- **Mac:** Apple Silicon. Aim for 60 fps on a mid-range Mac and 30 fps on a base M1 at Low. Low, Medium and High graphics settings. **[my call]**
- **Opening the game:** no paid Apple account, so each player approves the app once in macOS security settings.
- **Building:** Claude builds and tests on a Linux machine with no graphics card. Real speed and final look must be checked on your Mac.

## 3. Approaches

| Way | For | Against |
|---|---|---|
| **Godot: chosen by you** | Free and open source; good realism; Claude can build and test most of it | Below Unreal's best graphics |
| Unreal Engine 5 | Best graphics | Claude can't run it; you would do much of the work by hand; needs a strong Mac |
| Browser game | Easiest to join | Least realistic |

## 4. The world [my call]
- Amazon rainforest, about 1 km x 1 km
- Four habitats: river and flooded forest, dark forest floor, tree canopy, sunny clearings
- One day lasts 40 minutes, including about 15 minutes of real darkness
- Rain hides scent and sound, and raises the river
- Food plants regrow slowly, so an area can be eaten empty

## 5. Species

### First complete game: 6 playable animals

| Rank | Animal | Eats | Main dangers | Skill 1 | Skill 2 | Special sense |
|---|---|---|---|---|---|---|
| 1 | Poison dart frog | Ants, termites, small beetles | Drying out, resistant snakes, being crushed | **Toxic skin:** poisons what bites you | **Leap:** long jump, sticks to leaves | Sees tiny movement |
| 1 | Red-bellied piranha | Small fish, insects, snails, fallen fruit, carrion | Caiman, larger fish, low water | **Shear bite:** causes bleeding | **Frenzy:** faster when blood is near | Smells blood in water |
| 2 | Tapeti (jungle rabbit) | Grass, shoots, leaves, bark, fallen fruit | Ocelot, jaguar, caiman, snakes | **Zigzag burst:** breaks a chase | **Freeze:** almost invisible when still | Hears direction of sounds |
| 3 | Ocelot | Tapeti, rodents, lizards, frogs, crabs, fish | Jaguar, caiman, wounds | **Silent stalk:** no noise | **Pounce:** big hit from hiding | Night vision |
| 3 | Spectacled caiman | Fish, piranha, snails, crabs, mammals at the shore | Jaguar, piranhas when wounded | **Ambush lunge** from water | **Death roll:** holds and drains | Feels ripples |
| 4 | Jaguar | Caiman, peccary, capybara, tapeti, ocelot, fish | Starvation, peccary herds, infected wounds | **Skull bite:** can kill in one hit | **Roar:** scares and reveals animals | Follows scent trails |

NPC only: ants, termites, beetles, snails, crabs, small fish, lizards, spiny rats, snakes, capybara, peccary herds.

### Later: 6 more
Leafcutter ant (rank 1), agouti and tree boa (rank 2), giant otter (rank 3), harpy eagle and anaconda (rank 4).

### Why it is a web, not a chain
- A caiman eats piranhas; piranhas strip a wounded caiman.
- A dart frog is tiny, but the ocelot that bites it may die.
- A jaguar eats a peccary; a peccary herd can kill a jaguar.
- Dead animals become carrion, which feeds others and makes the ground richer, so plants regrow faster.
- Each species has preferred, poor and dangerous foods. The wrong food gives nothing or makes you sick.

Everything above is stored in one data table, so species and food links can be added without rewriting the game.

## 6. Playing the game

### Staying alive
Hunger, water, stamina, health, wounds, body temperature and, for frogs, moisture. Few numbers on screen: your vision, breathing and heartbeat tell you most of it.

### Being noticed
Three signals: **sight, sound, scent**. Running is loud. Blood leaves a trail. Wind carries scent. NPCs use the same rules as players and do not cheat.

### Fighting
Where and when you strike matters more than size. An attack from hiding is strong; a missed attack costs a lot of stamina. Wounds stay until you rest.

### Rising in status
1. You begin young, as a dart frog or piranha.
2. Eating the right food fills **growth**. You get larger and stronger. Repeating one food gives less, so variety pays.
3. At full growth, a **survival quest** opens.
4. Complete it, then choose an animal in the next rank.
5. A jaguar who survives 7 game days becomes a **Legend**: a record on your profile, and you may start again. **[my call]**

### Quests
Each player draws 3 quests from the species' list and must finish all of them.

| Animal | Example quests |
|---|---|
| Dart frog | Eat 4 kinds of insect; carry a tadpole to a water pool in the canopy; survive a bite using your poison |
| Piranha | Feed on an animal larger than you; survive in a shrinking pool after a dry spell; escape a caiman twice |
| Tapeti | Survive two full nights; eat 6 kinds of plant; break 3 chases without being bitten |
| Ocelot | Make 3 kills without being noticed; hunt in the dark, on land and at the water; keep a kill from a rival |
| Caiman | Catch an animal at the shore; hold a territory for one day; survive a jaguar |
| Jaguar | Legend path: hunt 5 different species, then survive 7 days |

### Dying
You drop one rank and choose an animal there. At rank 1 you restart your growth. Your body stays as food.

### Difficulty
One difficulty: hard. There is a short tutorial of about 5 minutes, then no hints. **[my call]**

## 7. Living ecosystem
- About 80 larger NPC animals per room, plus simple swarms of insects and small fish.
- NPCs feel hunger, fear and tiredness. They hunt, flee, rest and breed.
- Each species has a healthy range. When numbers drop, more young appear out of sight. When hunters are too many, prey runs out and they starve.
- Players count in the balance. If many players are jaguars, NPC jaguars leave and more prey arrives.
- Each rank 4 species has a limited number of places in a room. If it is full, you wait in your current rank (or, once more rank 4 animals exist, choose another).

**Test:** the ecosystem runs alone for 30 game days, many times, and no species may vanish or explode in number.

## 8. Online play
- One player's Mac hosts the room; others join. First target: 16 players.
- **Public rooms:** a list anyone in the world can join. **Private rooms:** a friend code.
- If the host leaves, the room closes. Everyone keeps their own progress.
- Solo play works without internet.
- The host's game decides hits, food and deaths, so ordinary players can't easily cheat. A dishonest host still could; that is a limit of free hosting.
- Strangers communicate with animal calls only, no text or voice chat. This keeps public rooms safe without moderators. **[my call]**
- Players of the same species cannot kill each other. **[my call]**
- Planned service: Epic Online Services, free, with a Godot add-on that lists macOS support. Player limits and connection limits are **not yet confirmed**. A small connection test comes before the online work. If it fails, we use direct connections between friends and look again at public rooms.
- You will need to create a free Epic developer account yourself.

## 9. Look and sound
- Real-scanned plants, bark and ground from free libraries such as Poly Haven
- Light shafts, fog, wet surfaces, moving leaves, reflective water
- True scale: to a frog, a leaf is a platform
- First person shows your own paws, snout or body where that animal would see them
- Layered jungle sound with direction, so listening keeps you alive
- **Animals:** no free set of realistic, animated versions of these species was found. Plan: sculpt and animate them in Blender (free) using scripts, from real body proportions, and use a free licensed model when a good one exists. **This is the biggest risk in the project.**

## 10. Order of building
Each stage ends with something you can play. We do not start the next until you are happy.

1. **Living food web:** the full ecosystem runs from day one: plants, fungi, insects, fish, prey, predators, scavengers and decay, with real diets. You are an ocelot in 100 m x 100 m of it, by day, night and fog. A food web screen shows every species, who eats whom, live numbers, today's real energy flow, and your own place. *Question: is the biology right, can you see the web, and does the jungle feel real?*
2. **Survival core:** senses, hunger, wounds, eating, death. Ocelot and tapeti both playable, solo.
3. **All 6 animals playable**, full map.
4. **Status:** growth, quests, choosing species, saving, tutorial.
5. **Online:** connection test, friend rooms, then public rooms.
6. **Polish:** performance, sound, difficulty, downloadable Mac app.
7. **Expansion:** the other 6 animals.

Online comes at stage 5, but the game's rules are separated from its screen and controls from stage 1, so adding other players does not mean starting over.

If stage 1 animals do not look good enough, we stop and choose: a less realistic but consistent style, or different animals with better free models.

## 11. Left to the builder
Exact numbers for speed, damage and hunger; screen layout; file structure; how NPC decisions are coded; how plants are drawn efficiently; the exact Godot version, matched to yours.

## Changes made while building stage 2 [approved by the user]

- The tadpole goes to a small pool on the forest floor (*Dendrobates tinctorius* really uses such pools), because the frog cannot climb yet.
- "Survive in a shrinking pool" is replaced by quests that need no season: seasons are not built yet.
- Tapeti: one full night instead of two. Ocelot "keep a kill from a rival" is: guard your kill for a minute, then eat from it again.
- Caiman: "hold a territory one day" is 8 hours (about 13 minutes of play).
- Piranha: escape any hunter twice, not only a caiman. Caiman: survive any great hunter, not only a jaguar.
- The first versions (canopy pool, shrinking pool, a rival that steals food) can come back when climbing, seasons and food stealing are built.
- "Try any animal" was added for practice. It never changes the climb.
