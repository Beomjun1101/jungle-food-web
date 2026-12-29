"""Builds data/food_web.json. Edit species here, then run: python3 tools/build_food_web.py
Diet: "food:weight" or "food:weight:note" or "food:weight:note:wounded_only".
Weights are game values based on published diets, not measured percentages."""
import json, os
S = []

def diet(text):
    out = []
    for part in [p.strip() for p in text.split(";") if p.strip()]:
        b = [x.strip() for x in part.split(":")] + ["", "", ""]
        out.append(dict(food=b[0], pref=float(b[1]), note=b[2], type=b[3] or "eats"))
    return out

def pool(id, name, sci, kind, group, hab, cap, regrow, eats, fact):
    S.append(dict(id=id, name=name, sci=sci, kind=kind, group=group, habitats=hab.split(), capacity_kg=cap, regrow=regrow, eats=diet(eats), fact=fact))

def animal(id, name, sci, group, hab, kg, n, active, traits, eats, fact, rank=0, birth=None, life=None, reserve=None):
    t = traits.split(); cold = "cold" in t
    S.append(dict(id=id, name=name, sci=sci, kind="animal", group=group, habitats=hab.split(), mass_kg=kg, start=n,
        min=max(1, round(n * .3)), max=max(3, round(n * 1.9)), active=active, traits=t,
        births_per_day=birth or round(min(.18, max(.03, .115 * kg ** -.2)), 3),
        lifespan_days=life or round(min(120, max(28, 42 * kg ** .18))),
        reserve_days=reserve or round((12 * max(1, kg) ** .35 if cold else 4 * max(.5, kg) ** .22), 1),
        eats=diet(eats), fact=fact, rank=rank))

# ---- plants and dead matter
pool("grass","Grasses and shoots","Poaceae and seedlings","producer","plant","clearing flooded",1300,.32,"","Shoots spring up fastest where a fallen tree lets sunlight reach the ground.")
pool("leaves","Understory leaves","many families","producer","plant","forest flooded",1900,.16,"","Many jungle leaves are full of toxins, so leaf eaters must choose carefully.")
pool("canopy","Canopy leaves","Cecropia, Ficus and others","producer","plant","canopy",2600,.16,"","Most of the sunlight is caught here, 30 metres up. Very little reaches the ground.")
pool("treefruit","Fruit in the trees","figs, palms and others","producer","plant","canopy",900,.30,"","Fig trees can fruit at almost any time of year, so many animals depend on them.")
pool("fruit","Fallen fruit and seeds","palms, Brazil nut and others","producer","plant","forest flooded",900,.28,"","Fruit is a trade: animals get sugar, and trees get their seeds carried away.")
pool("flowers","Flowers and nectar","orchids, Heliconia, passionflowers","producer","plant","canopy clearing",260,.40,"","Many red, tube-shaped flowers are shaped for hummingbirds.")
pool("waterplants","Water plants","Victoria, Pontederia and others","producer","plant","water",700,.36,"","Floating meadows shelter young fish, prawns and insects among their roots.")
pool("algae","Algae","Bacillariophyta, Chlorophyta and others","producer","plant","water",420,.80,"","Algae grow quickly but are eaten quickly, so there never seems to be much. Yet they feed most Amazon fish.")
pool("litter","Dead leaves and wood","detritus","dead","dead","forest flooded",2500,0,"","Most of the forest's plant matter is never eaten alive. It falls, and feeds the decomposers.")
pool("riverbed","Sunken leaves and mud","river detritus","dead","dead","water",900,0,"","Rain washes the forest floor into the rivers. This brown soup of rotting leaves is the second base of river life.")
pool("carrion","Dead animals","carrion","dead","dead","forest",350,0,"","In the wet heat a carcass can vanish within days.")
# ---- decomposers and invertebrates
pool("fungi","Fungi","Fungi","decomposer","decomposer","forest",320,.35,"litter:1:digests dead wood and leaves; carrion:.2","Fungal threads return nutrients to tree roots. Without them the forest would starve.")
pool("rivermicrobes","Water fungi and bacteria","Hyphomycetes, Betaproteobacteria","decomposer","decomposer","water",150,.60,"riverbed:1:softens sunken leaves until others can eat them; carrion:.4","They clean the river: what dies in it becomes food for algae again.")
pool("worms","Earthworms","Oligochaeta","invertebrate","invertebrate","forest",200,.32,"litter:1; fungi:.2","Some Amazon earthworms grow longer than a human arm.")
pool("ants","Ants","Formicidae","invertebrate","invertebrate","forest canopy",260,.40,"litter:.2; fruit:.4; leaves:.4:leafcutters feed leaves to a fungus garden; termites:.4:raids nests; carrion:.3; flowers:.2","Ants and termites together can outweigh all the mammals, birds, reptiles and amphibians of an Amazon forest.")
pool("armyants","Army ants","Eciton burchellii","invertebrate","invertebrate","forest",50,.30,"ants:.6; crickets:1; spiders:.6; beetles:.4; termites:.2","A raiding swarm flushes insects into the open, and birds follow it to feed.")
pool("termites","Termites","Isoptera","invertebrate","invertebrate","forest",260,.38,"litter:1:microbes in the gut help digest wood","Termites turn dead wood back into soil.")
pool("mites","Mites and springtails","Acari and Collembola","invertebrate","invertebrate","forest",70,.45,"litter:.6; fungi:.8","Tiny soil mites are a main source of the poison in dart frogs' skin.")
pool("beetles","Beetles and larvae","Coleoptera","invertebrate","invertebrate","forest canopy",160,.34,"litter:.6; fungi:.3; leaves:.3; carrion:.6; fruit:.3","Some beetles bury dung and dead animals, which plants seeds and feeds the soil.")
pool("crickets","Crickets and katydids","Orthoptera","invertebrate","invertebrate","forest clearing canopy",150,.40,"leaves:.7; grass:.7; fruit:.3; flowers:.2","Many katydids look exactly like leaves, complete with fake bite marks.")
pool("butterflies","Butterflies and caterpillars","Lepidoptera","invertebrate","invertebrate","canopy clearing",110,.42,"canopy:.7:caterpillars; leaves:.5:caterpillars; flowers:.9:adults drink nectar; fruit:.2","The blue of a morpho butterfly is not a pigment. Tiny scales reflect the light.")
pool("bees","Bees","Apidae, Euglossini","invertebrate","invertebrate","canopy",60,.38,"flowers:1","Brazil nut trees depend on large bees strong enough to open their flowers.")
pool("flies","Mosquitoes and flies","Diptera","invertebrate","invertebrate","flooded water",90,.50,"algae:.5:larvae; rivermicrobes:.2:larvae; litter:.5:larvae; carrion:.6; flowers:.2; capybara:.02:blood; tapir:.02:blood","Mosquito larvae live in water and feed fish. The adults carry that food out to the forest.")
pool("spiders","Spiders and scorpions","Arachnida","invertebrate","invertebrate","forest canopy",70,.30,"crickets:1; ants:.3; beetles:.5; butterflies:.5; flies:.7; bees:.3:caught in webs","The goliath birdeater is one of the heaviest spiders in the world. It mostly eats invertebrates, not birds.")
pool("aquatic","Water insects","Odonata, Hemiptera and others","invertebrate","invertebrate","water",120,.40,"algae:.5; flies:.7; plankton:.4; riverbed:.4; waterplants:.2","A dragonfly spends most of its life as an underwater hunter.")
pool("snails","River snails","Pomacea","invertebrate","invertebrate","water",140,.30,"algae:.8:scraped off wood and stones; waterplants:.7; riverbed:.3","Apple snails can breathe with a gill in water and a lung in air.")
pool("plankton","Tiny water animals","Cladocera, Copepoda, Rotifera","invertebrate","invertebrate","water",130,.75,"algae:1; rivermicrobes:.5; riverbed:.2","Most are smaller than a grain of sand. Almost every fish eats them in its first weeks.")
pool("prawns","Prawns","Palaemonidae","invertebrate","invertebrate","water",150,.42,"riverbed:.8; algae:.5; plankton:.4; carrion:.5; aquatic:.2","Prawns turn dead leaves into fish food, and swarm over anything that dies in the river.")
pool("crabs","Forest and river crabs","Trichodactylidae, Pseudothelphusidae","invertebrate","invertebrate","water",120,.28,"litter:.5; riverbed:.5; fruit:.4; snails:.3; prawns:.2; carrion:.4","Freshwater crabs link water and land: fish, caimans and cats all eat them.")
# ---- fish
pool("smallfish","Small fish","Characidae and others","fish","fish","water",700,.40,"algae:.8; plankton:.7; aquatic:.7; riverbed:.4:curimatas suck mud and clean the river; prawns:.3; flies:.5:larvae; waterplants:.3; fruit:.4:falls in when the forest floods; ants:.2:insects that fall in","In flood season many Amazon fish swim between the trees and eat fallen fruit.")
animal("piranha","Red-bellied piranha","Pygocentrus nattereri","fish","water",.8,34,"day","cold shoal","smallfish:1:also bites fins and scales; waterplants:.3; fruit:.3; aquatic:.3; prawns:.5; snails:.3; crabs:.3; carrion:.8:cleans up dead animals; caiman:.05:only when it is already wounded:wounded_only; capybara:.04:only when it is already wounded:wounded_only","Piranhas are omnivores. They group together mostly for safety, not to hunt large animals.",1,.09,40,8)
animal("tambaqui","Tambaqui","Colossoma macropomum","fish","water",9,12,"day","cold","fruit:1:crushes seeds with teeth like ours; plankton:.4:strained with fine gill combs; waterplants:.3; aquatic:.3; snails:.2","It swims into the flooded forest, eats fruit, and carries seeds far away.")
animal("catfish","Redtail catfish","Phractocephalus hemioliopterus","fish","water",14,15,"night","cold","smallfish:1; crabs:.8; prawns:.6; piranha:.4; fruit:.3; carrion:.3","It feels its way through dark water with long, sensitive whiskers.",0,.11)
animal("arapaima","Arapaima","Arapaima gigas","fish","water",80,4,"day","cold","smallfish:1; piranha:.5; crabs:.2; prawns:.4; aquatic:.2","This giant fish must come up to breathe air.")
animal("eel","Electric eel","Electrophorus","fish","water",10,6,"night","cold shock","smallfish:1; crabs:.3; prawns:.7; aquatic:.2; piranha:.2","It is a relative of catfish, not a true eel. It stuns prey with electricity.")
animal("stingray","River stingray","Potamotrygon motoro","fish","water",7,8,"night","cold venom","snails:.8; crabs:.7; prawns:.9; aquatic:.6; smallfish:.6","It hides in the sand. Its ancestors came from the sea.")
# ---- amphibians
animal("frog","Dyeing poison frog","Dendrobates tinctorius","amphibian","forest",.004,40,"day","cold toxic","ants:1:main food, and a source of its poison; mites:.9:main source of many skin toxins; beetles:.5; termites:.6; flies:.3","It does not make its own poison. The poison is collected from ants and mites, so captive frogs lose it.",1,.18,40,4)
animal("treefrog","Giant monkey frog","Phyllomedusa bicolor","amphibian","canopy flooded",.05,28,"night","cold toxic","crickets:1; butterflies:.6; spiders:.4; beetles:.4","It walks along branches instead of hopping, and lays eggs in rolled leaves above water.",0,.16,38,8)
animal("toad","Cane toad","Rhinella marina","amphibian","clearing forest",.25,22,"night","cold toxic","beetles:1; ants:.8; termites:.8; crickets:.6; spiders:.3; snails:.1","A serious pest in Australia, but here in its home the web keeps it in check.",0,.12,40,14)
# ---- reptiles
animal("lizard","Giant ameiva lizard","Ameiva ameiva","reptile","clearing",.06,30,"day","cold","beetles:1; crickets:.9; spiders:.5; termites:.5; worms:.3; fruit:.3","It hunts in sunny gaps and must warm up before it can run fast.",0,.26,35,6)
animal("tegu","Gold tegu lizard","Tupinambis teguixin","reptile","forest clearing",2.5,10,"day","cold","beetles:.8; crickets:.5; fruit:.7; snails:.4; lizard:.5; toad:.1; rat:.4; carrion:.6; worms:.4","It tastes the air with a forked tongue, like a snake, and raids nests for eggs.")
animal("iguana","Green iguana","Iguana iguana","reptile","canopy flooded",3,14,"day","cold swims","canopy:1; leaves:.5; flowers:.5; treefruit:.3","It drops from high branches into the river to escape.")
animal("tortoise","Yellow-footed tortoise","Chelonoidis denticulatus","reptile","forest",5,10,"day","cold armored","fruit:1; leaves:.4; fungi:.6; flowers:.2; carrion:.2","Slow, but one of the forest's important seed carriers.")
animal("turtle","Yellow-spotted river turtle","Podocnemis unifilis","reptile","water",8,12,"day","cold armored","waterplants:1; fruit:.6; algae:.4; snails:.2; carrion:.2","Butterflies drink the salty tears of these turtles.")
animal("groundsnake","Royal ground snake","Erythrolamprus reginae","reptile","forest",.12,8,"day","cold toxin_resistant","frog:.6:resists the poison of some frogs; treefrog:.3; lizard:1; smallfish:.4; toad:.3","Snakes of this group can eat frogs that would sicken other predators.",0,.06,60,25)
animal("viper","Common lancehead","Bothrops atrox","reptile","forest",.9,7,"night","cold venom ambush","rat:1; treefrog:.4; toad:.2; lizard:.6; bat:.1; opossum:.2; hummingbird:.05:tree vipers wait beside flowers; antbird:.1","Pits on its face sense the warmth of its prey.",0,.075,70,40)
animal("boa","Boa constrictor","Boa constrictor","reptile","forest canopy",12,5,"night","cold ambush","rat:1; agouti:.7; tapeti:.8; opossum:.7; bat:.3; iguana:.4; tegu:.4; squirrelmonkey:.2; capuchin:.1; antbird:.1; vampire:.1:caught as it leaves the roost; ocelot:.03:rarely, usually a young one","After a large meal a boa may not eat again for weeks.",0,.03,90,60)
animal("anaconda","Green anaconda","Eunectes murinus","reptile","water flooded",45,3,"any","cold ambush swims","capybara:1; paca:.6; caiman:.5; turtle:.2; catfish:.3; deer:.4; peccary:.3; hoatzin:.2; tapir:.03:only young ones","The heaviest snake in the world. Females are much larger than males.",4,.03,120,70)
animal("caiman","Spectacled caiman","Caiman crocodilus","reptile","water",25,9,"night","cold ambush swims","smallfish:1:fish are its staple; piranha:.8; crabs:.5; prawns:.4; snails:.2; aquatic:.3:mostly when young; rat:.2; tapeti:.2:at the water's edge; paca:.2; capybara:.1:mostly young ones; carrion:.4; frog:.02","It hunts from the water's edge and can wait for hours without moving.",3,.05,100,45)
animal("blackcaiman","Black caiman","Melanosuchus niger","reptile","water",180,2,"night","cold ambush swims","catfish:.6; arapaima:.4; tambaqui:.7; piranha:.6; capybara:.8; caiman:.4; turtle:.3; stingray:.2; snails:.3:mostly when young; deer:.2; anaconda:.1; manatee:.03:only calves; carrion:.4","The largest predator in the Amazon. Hunting once almost wiped it out.",4,.03,120,60)
# ---- birds
animal("hummingbird","Fork-tailed woodnymph","Thalurania furcata","bird","canopy clearing",.004,26,"day","flies","flowers:1; flies:.4; spiders:.3","Its heart can beat over a thousand times a minute. At night it cools down to save energy.",0,.18,30,1.5)
animal("antbird","White-plumed antbird","Pithys albifrons","bird","forest",.02,24,"day","flies","crickets:1:insects fleeing army ants; spiders:.8; beetles:.4","It follows army ants and eats what they frighten into the open.",0,.18,30,2.5)
animal("macaw","Scarlet macaw","Ara macao","bird","canopy",1.0,14,"day","flies","treefruit:1:cracks hard seeds; flowers:.3; canopy:.1","Macaws gather at riverbanks to eat clay, probably for its salt.")
animal("toucan","White-throated toucan","Ramphastos tucanus","bird","canopy",.6,14,"day","flies","treefruit:1; crickets:.3; lizard:.1; spiders:.1; antbird:.05:takes chicks from nests","Its huge bill is light and helps it lose heat.")
animal("hoatzin","Hoatzin","Opisthocomus hoazin","bird","flooded",.8,16,"day","flies","canopy:.5; leaves:1:ferments them, like a cow","Chicks have claws on their wings, and can swim to escape danger.")
animal("curassow","Razor-billed curassow","Mitu tuberosum","bird","forest",3,10,"day","","fruit:1; leaves:.3; beetles:.2; crickets:.2","A large ground bird that swallows stones to grind hard seeds.")
animal("kingfisher","Ringed kingfisher","Megaceryle torquata","bird","water",.3,10,"day","flies","smallfish:1; crabs:.2; prawns:.4; aquatic:.2","It digs its nest tunnel into riverbanks.")
animal("owl","Spectacled owl","Pulsatrix perspicillata","bird","canopy forest",.9,5,"night","flies","rat:1; opossum:.3; bat:.4; crickets:.5; treefrog:.05; spiders:.3; crabs:.1; antbird:.1; hummingbird:.05; vampire:.1","Soft-edged feathers let it fly almost silently.")
animal("vulture","King vulture","Sarcoramphus papa","bird","canopy",3.4,4,"day","flies","carrion:1","It soars above the canopy and often follows other vultures to a carcass.",0,.03,90,12)
animal("harpy","Harpy eagle","Harpia harpyja","bird","canopy",7,2,"day","flies ambush","sloth:1:its most common prey; howler:.6; capuchin:.6; squirrelmonkey:.3; opossum:.3; iguana:.4; macaw:.2; coati:.4; agouti:.2; tayra:.1","Its rear talons can be as long as a grizzly bear's claws.",4,.03,110,12)
# ---- mammals
animal("bat","Fruit bats","Artibeus and Carollia","mammal","canopy",.05,34,"night","flies","treefruit:1; flowers:.4:drinks nectar; butterflies:.1","Bats drop seeds in open clearings and help the forest grow back.",0,.16,30,2.5)
animal("vampire","Common vampire bat","Desmodus rotundus","mammal","forest",.035,10,"night","flies parasite","tapir:.8:blood; capybara:.8:blood; deer:.8:blood; peccary:.6:blood","It laps blood without killing, and shares food with hungry friends.",0,.10,40,2)
animal("opossum","Common opossum","Didelphis marsupialis","mammal","forest canopy",1.2,26,"night","toxin_resistant","fruit:.8; beetles:.7; crickets:.5; worms:.6; carrion:.5; toad:.2; flowers:.2; viper:.1:resists its venom","It resists the venom of vipers, and sometimes eats them.",0,.17)
animal("rat","Spiny rat","Proechimys","mammal","forest canopy",.35,56,"night","","fruit:1:also buries seeds; fungi:.5:spreads fungal spores; leaves:.2; beetles:.3","It can lose its tail to escape a predator. The tail does not grow back.",0,.2,28,3)
animal("tapeti","Tapeti (jungle rabbit)","Sylvilagus brasiliensis","mammal","clearing",1.0,28,"night","","grass:1; leaves:.5:shoots and bark; fruit:.3","It freezes first and runs second. It never eats meat.",2,.13,32,3)
animal("agouti","Red-rumped agouti","Dasyprocta leporina","mammal","forest",4,20,"day","","fruit:1:cracks hard nuts and buries the extra; leaves:.3; grass:.2; fungi:.2","Forgotten seeds that agoutis bury grow into new trees.",0,.10,45,4)
animal("paca","Lowland paca","Cuniculus paca","mammal","forest flooded",9,14,"night","swims","fruit:1; leaves:.4; grass:.2","It dives into water to escape, and rests in a burrow with several exits.")
animal("capybara","Capybara","Hydrochoerus hydrochaeris","mammal","water clearing",50,13,"day","swims","grass:1; waterplants:.8; fruit:.2","The world's largest rodent escapes into water, which is exactly where caimans wait.",0,.08,60,6)
animal("armadillo","Nine-banded armadillo","Dasypus novemcinctus","mammal","forest",5,10,"night","armored","ants:.8; termites:.9; beetles:.8; worms:.7; carrion:.1; fruit:.1","It nearly always gives birth to four identical young.")
animal("anteater","Giant anteater","Myrmecophaga tridactyla","mammal","clearing forest",35,5,"any","claws","ants:1; termites:.9","It eats for only a moment at each nest, so the colony survives and can be visited again.")
animal("sloth","Brown-throated sloth","Bradypus variegatus","mammal","canopy",4.5,20,"any","slow","canopy:1; flowers:.1","Algae and moths live in its fur. It climbs down about once a week.",0,.07,60,14)
animal("squirrelmonkey","Squirrel monkey","Saimiri","mammal","canopy",.9,24,"day","troop","treefruit:.9; crickets:1; butterflies:.4; spiders:.4; flowers:.2","It often travels with capuchins, which are good at spotting danger.")
animal("capuchin","Brown capuchin","Sapajus apella","mammal","canopy forest",3,16,"day","troop","treefruit:1; crickets:.5; beetles:.4; treefrog:.05; lizard:.1; bat:.05; crabs:.1; flowers:.2; hoatzin:.05:takes eggs and chicks","Clever hands: it smashes hard fruit against branches.")
animal("howler","Red howler monkey","Alouatta seniculus","mammal","canopy",6.5,14,"day","troop","canopy:1; treefruit:.8; flowers:.2","Its roar can be heard kilometres away through the forest.")
animal("coati","South American coati","Nasua nasua","mammal","forest canopy",4.5,14,"day","troop","fruit:.9; treefruit:.4; beetles:.8; spiders:.5; worms:.6; crickets:.4; lizard:.2; crabs:.2","It walks down trees head first by turning its ankles backwards.")
animal("deer","Red brocket deer","Mazama americana","mammal","forest clearing",32,8,"any","","fruit:.9; leaves:1; grass:.5; flowers:.2; fungi:.2","A shy deer that lives alone and freezes when it senses danger.")
animal("peccary","Collared peccary","Pecari tajacu","mammal","forest",21,14,"day","herd","fruit:1; leaves:.4:also digs up roots; grass:.3; fungi:.3; worms:.2; snails:.1; beetles:.2","A herd stands together, and its tusks can seriously injure a jaguar.",0,.06,60,6)
animal("tapir","Lowland tapir","Tapirus terrestris","mammal","forest flooded",200,3,"night","swims","leaves:1; fruit:.8; waterplants:.5; grass:.3","South America's largest native land mammal carries big seeds that few other animals can swallow.")
animal("tayra","Tayra","Eira barbara","mammal","forest canopy",5,5,"day","","rat:.8; fruit:.6; opossum:.3; lizard:.4; tapeti:.4; agouti:.3; squirrelmonkey:.1; crickets:.2; carrion:.3; bees:.2:raids nests for honey","It hides unripe fruit and returns when it is ready to eat.")
animal("margay","Margay","Leopardus wiedii","mammal","canopy",3.2,4,"night","ambush","opossum:.4; rat:1; crickets:.3; bat:.6; toucan:.2; lizard:.2; squirrelmonkey:.2; treefrog:.03; treefruit:.1; antbird:.3","It can turn its hind feet around and climb down a trunk head first.")
animal("ocelot","Ocelot","Leopardus pardalis","mammal","forest",11,5,"night","ambush territorial","rat:1:small rodents are its main food; opossum:.5; tapeti:.6; agouti:.5; paca:.2; lizard:.4; iguana:.3; crabs:.3; smallfish:.2:caught in shrinking pools; groundsnake:.2; curassow:.1; antbird:.1; capuchin:.05; armadillo:.1; frog:.03:a mistake, the poison makes it ill","Most of its prey weighs less than one kilogram. Every ocelot's coat pattern is unique.".replace(": the",", the"),3,.035,80,8)
animal("puma","Puma","Puma concolor","mammal","forest",45,2,"any","ambush territorial","deer:1; agouti:.8; paca:.9; peccary:.4; armadillo:.5; capybara:.4; coati:.4; rat:.2; tapeti:.3; sloth:.2; iguana:.1; capuchin:.1","It shares the forest with jaguars by taking smaller prey and avoiding them.",4,.025,110,11)
animal("jaguar","Jaguar","Panthera onca","mammal","forest flooded water",70,2,"any","ambush swims territorial","peccary:1:safest when one is alone; capybara:.9; caiman:.9:kills by biting the skull or neck; deer:.7; tapir:.3; sloth:.4:in flooded forest; anteater:.3; armadillo:.4; agouti:.5; paca:.5; turtle:.5:bites through the shell; tortoise:.4; blackcaiman:.05:only young ones; anaconda:.05; boa:.15; howler:.2; puma:.02:a rival; ocelot:.05:a rival more than a meal; manatee:.03:only calves; carrion:.3","It has one of the strongest bites of any cat for its size, and it swims very well.",4,.02,120,12)
animal("otter","Giant otter","Pteronura brasiliensis","mammal","water",26,6,"day","troop swims","smallfish:1:its main food; piranha:.4; catfish:.1; tambaqui:.1:mostly young ones; crabs:.2; prawns:.2; caiman:.04:a family can kill one; anaconda:.01","Families hunt together, and can drive off caimans. Each otter has its own throat pattern.",3)
animal("dolphin","Amazon river dolphin","Inia geoffrensis","mammal","water",110,3,"any","swims","smallfish:1; catfish:.15; piranha:.3; crabs:.2; prawns:.3; turtle:.05; tambaqui:.1:mostly young ones","It finds fish by sound in muddy water, and can bend its neck to swim between flooded trees.")
animal("manatee","Amazonian manatee","Trichechus inunguis","mammal","water",380,2,"any","swims","waterplants:1; grass:.4:flooded meadows in the wet season; algae:.2","The only manatee that never leaves fresh water. It fattens on floating meadows at high water and fasts when the river is low.",0,.02,120,30)

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ids = {s["id"] for s in S}
for s in S:
    for l in s["eats"]:
        assert l["food"] in ids, (s["id"], l)
        assert l["type"] in ("eats", "wounded_only"), (s["id"], l)
json.dump(dict(version=2, note="Diet weights are game values based on published diets, not measured percentages. Animals are far denser than in nature so the forest feels alive.", species=S), open(os.path.join(root, "data/food_web.json"), "w"), indent=1, ensure_ascii=False)
print(len(S), "species and groups,", sum(s["kind"] == "animal" for s in S), "animals,", sum(len(s["eats"]) for s in S), "feeding links")
