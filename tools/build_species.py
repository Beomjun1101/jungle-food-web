"""Builds data/species.json: the real species inside each group of the food web.
Line format:  Common name | Scientific name | key=value ... | what makes it different
Animals: kg (adult mass), active (day/night/any), in (habitat it prefers), toxic=1, n (how common, 1 = usual)
Plants:  h (height m), hue, shape hints used to grow its 3D model
Run: python3 tools/build_species.py"""
import json, os
T = r"""
@grass
Bitter grass|Paspalum conjugatum|h=.35 w=.7 hue=.25 n=2|Creeps along the ground and roots at every joint
Carpet grass|Axonopus compressus|h=.18 w=1.3 hue=.27 n=2|Short, wide blades that stand up to grazing
Broad-leaf forest grass|Olyra latifolia|h=1.1 w=2.4 hue=.29|Looks like a small bamboo and grows in deep shade
Shade bamboo grass|Pariana radiciflora|h=.45 w=2.6 hue=.31|Flowers at ground level and attracts insects, unlike most grasses
Giant cut grass|Gynerium sagittatum|h=2.6 w=1.8 hue=.23 n=.5|Riverbank cane with feathery plumes
Floating meadow grass|Paspalum repens|h=.6 w=1 hue=.26|Its hollow stems float when the river rises
Thorny bamboo|Guadua weberbaueri|h=3.0 w=1.6 hue=.24 n=.4|Woody giant that flowers once and then dies
Razor sedge|Scleria secans|h=.9 w=.8 hue=.28|Leaf edges cut skin like a blade
Flat sedge|Cyperus odoratus|h=.7 w=.9 hue=.22|Triangular stem with star-shaped seed heads
Wild rice|Oryza glumaepatula|h=1.2 w=1 hue=.24 n=.7|A relative of our rice that grows in flooded margins
Hanging panic grass|Lasiacis ligulata|h=1.6 w=1.5 hue=.30|Climbs over shrubs and has black, oily seeds birds eat
@leaves
Dumb cane|Dieffenbachia seguine|h=1.0 hue=.30|Needle-like crystals burn the mouth of anything that chews it
Swiss cheese plant|Monstera adansonii|h=1.4 hue=.31|Its leaves grow with natural holes
Prayer plant|Goeppertia lutea|h=1.8 hue=.29|Leaves fold upward at night
Round-leaf calathea|Goeppertia orbifolia|h=.6 hue=.33|Striped round leaves for catching dim light
Arrowhead vine|Syngonium podophyllum|h=.8 hue=.31|Changes its leaf shape as it climbs
Ant plant|Piper aduncum|h=2.5 hue=.27|Bats eat its candle-like fruit and spread the seeds
Pothos-leaf anthurium|Anthurium clavigerum|h=1.5 hue=.30|Huge leaves divided like fingers
Bird's nest anthurium|Anthurium ernestii|h=.9 hue=.29|Its leaf basket catches falling litter and feeds itself
Tree fern|Cyathea microdonta|h=3.5 hue=.26 n=.6|A tree-sized fern from an ancient family
Maidenhair fern|Adiantum latifolium|h=.45 hue=.27 n=2|Water rolls off without wetting the leaves
Spikemoss|Selaginella exaltata|h=.6 hue=.36|Not a moss but a relative of early land plants
Devil's garden tree|Duroia hirsuta|h=4 hue=.28 n=.5|Ants living inside it poison all other plants nearby
Glory bush|Miconia crenata|h=1.8 hue=.27|Hairy leaves with deep parallel veins
Mardi gras ginger|Renealmia alpinia|h=2.5 hue=.28|Smells of ginger, and its fruit grows at the base
Money tree sapling|Pachira aquatica|h=3 hue=.28 n=1.5|Seeds float to new riverbanks
@canopy
Kapok|Ceiba pentandra|h=45 butt=2.6 r=.95 hue=.27 bark=grey n=.5|A giant that rises above the rest, with roots like walls
Brazil nut tree|Bertholletia excelsa|h=42 butt=.2 r=.8 hue=.26 bark=dark n=.6|Straight trunk. Only agoutis can easily open its heavy fruit
Rubber tree|Hevea brasiliensis|h=27 butt=.15 r=.35 hue=.28 bark=grey|White latex traps the insects that bite it
Trumpet tree|Cecropia sciadophylla|h=15 butt=.1 r=.14 hue=.24 bark=pale n=1.6|Hollow stems. Ants live in many of its relatives
Big-leaf mahogany|Swietenia macrophylla|h=36 butt=1.4 r=.65 hue=.27 bark=red n=.4|Prized wood has made it rare
Walking palm|Socratea exorrhiza|h=16 butt=0 r=.08 hue=.25 palm=1 stilt=1|Stands on tall stilt roots
Strangler fig|Ficus nymphaeifolia|h=30 butt=1.6 r=.7 hue=.30 bark=pale|Starts on another tree and slowly wraps it
Capirona|Calycophyllum spruceanum|h=28 butt=.1 r=.32 hue=.25 bark=green|Sheds its bark and stays smooth as metal
Pink trumpet tree|Handroanthus impetiginosus|h=28 butt=.3 r=.4 hue=.24 bark=dark flower=pink n=.6|Drops its leaves and turns fully pink
Balsa|Ochroma pyramidale|h=20 butt=.3 r=.3 hue=.25 bark=pale|Fast growing, with some of the lightest wood on Earth
Cannonball tree|Couroupita guianensis|h=30 butt=.4 r=.45 hue=.28 bark=dark|Heavy round fruit hangs straight from the trunk
Dragon's blood tree|Croton lechleri|h=17 butt=.1 r=.22 hue=.22 bark=pale|Bleeds a dark red sap that seals wounds
Copaiba|Copaifera langsdorffii|h=30 butt=.2 r=.45 hue=.28 bark=red|Holds oily resin in its trunk
Tonka bean tree|Dipteryx odorata|h=32 butt=1.0 r=.5 hue=.27 bark=pale|Sweet-smelling seeds feed bats and rodents
Angelim|Dinizia excelsa|h=55 butt=1.5 r=.9 hue=.26 bark=red n=.3|The tallest known tree of the Amazon, over 80 metres
Andiroba|Carapa guianensis|h=28 butt=.9 r=.42 hue=.29 bark=grey|Bitter seed oil keeps insects away
Virola|Virola surinamensis|h=30 butt=1.1 r=.4 hue=.27 bark=red|Toucans swallow its red-coated seeds
Inga|Inga edulis|h=17 butt=.2 r=.25 hue=.29 bark=grey n=1.5|Feeds ants with nectar on its leaves, and they guard it
Breu tree|Protium heptaphyllum|h=19 butt=.4 r=.25 hue=.28 bark=grey n=1.4|Resin smells like incense
Matamata tree|Eschweilera coriacea|h=28 butt=.6 r=.38 hue=.30 bark=dark n=1.7|One of the most common trees in the Amazon
Acariquara|Minquartia guianensis|h=24 butt=.5 r=.3 hue=.28 bark=grey|Trunk full of deep holes. The wood hardly rots
Sandbox tree|Hura crepitans|h=34 butt=.6 r=.6 hue=.27 bark=grey n=.7|Covered in spikes. Fruit explodes and shoots out seeds
Ant tree|Triplaris americana|h=18 butt=.1 r=.18 hue=.26 bark=pale flower=red|Fierce stinging ants live inside
Jatoba|Hymenaea courbaril|h=34 butt=.4 r=.6 hue=.27 bark=pale|Its fossil resin becomes amber
Ucuuba swamp tree|Symphonia globulifera|h=26 butt=.5 r=.35 hue=.29 bark=dark flower=red|Breathing roots stand out of flooded soil
@treefruit
Acai palm|Euterpe precatoria|h=18 r=.07 palm=1 hue=.27 n=2|Dark fruit feeds dozens of birds and mammals
Aguaje palm|Mauritia flexuosa|h=22 r=.17 palm=1 fan=1 hue=.25|Swamp palm. Macaws nest in its dead trunks
Peach palm|Bactris gasipaes|h=13 r=.08 palm=1 hue=.26|Trunk ringed with black spines
Ungurahui palm|Oenocarpus bataua|h=19 r=.12 palm=1 hue=.27|Oily purple fruit loved by toucans
Murumuru palm|Astrocaryum murumuru|h=9 r=.11 palm=1 hue=.28 n=1.5|Spines everywhere. Peccaries still crack its nuts
Amazon grape|Pourouma cecropiifolia|h=15 r=.2 hue=.25 bark=grey|Grape-like fruit for monkeys
Wild cacao|Theobroma cacao|h=7 r=.1 hue=.30 bark=dark|The source of chocolate. Fruit grows on the trunk
Cupuacu|Theobroma grandiflorum|h=9 r=.12 hue=.29 bark=dark|Large, furry, strongly scented fruit
Hog plum|Spondias mombin|h=24 r=.35 butt=.5 hue=.26 bark=pale|Yellow fruit falls in heaps for tapirs and deer
Red fig|Ficus insipida|h=30 r=.6 butt=1.6 hue=.28 bark=pale|Riverside fig that fish and bats depend on
Abiu|Pouteria caimito|h=17 r=.22 hue=.30 bark=dark|Sweet fruit with sticky milk
Mountain soursop|Annona montana|h=9 r=.12 hue=.29 bark=grey|Spiny green fruit pollinated by beetles
@fruit
Brazil nuts|Bertholletia excelsa (seed)|size=1.4 hue=.06|Buried by agoutis. Forgotten ones become giants
Fallen figs|Ficus (fruit)|size=.8 hue=.02 n=1.6|Soft, sugary and eaten within hours
Aguaje fruit|Mauritia flexuosa (fruit)|size=1.1 hue=.03|Red scales like a snake's skin
Hog plums|Spondias mombin (fruit)|size=.9 hue=.12|Sour, yellow, and full of beetle larvae
Tucuma nuts|Astrocaryum aculeatum|size=1 hue=.09|So hard that only strong jaws open it
Rubber seeds|Hevea brasiliensis (seed)|size=.8 hue=.07|Pops from the tree into the water, where fish wait
Star apple|Chrysophyllum cainito|size=1.2 hue=.82|Purple fruit with a star inside
Sapucaia nuts|Lecythis pisonis|size=1.3 hue=.06|Grow in a woody pot with a lid that falls off
@flowers
Lobster claw|Heliconia rostrata|h=2.2 hue=.0|Hanging red and yellow flowers for hummingbirds
False bird of paradise|Heliconia bihai|h=2.6 hue=.03|Holds pools of water where larvae live
Hot lips|Palicourea elata|h=1.8 hue=.99|Two red leaves look like painted lips
Red passionflower|Passiflora coccinea|h=2.0 hue=.98|Caterpillars eat its leaves, so it grows fake butterfly eggs
Giant pelican flower|Aristolochia gigantea|h=2.4 hue=.92|Smells rotten and traps flies for a night
Cattleya orchid|Cattleya violacea|h=.4 hue=.83|Lives on branches and never touches soil
Vanilla orchid|Vanilla pompona|h=1.5 hue=.17|Its seed pods smell sweet when dried
Bucket orchid|Coryanthes speciosa|h=.5 hue=.12|Bees fall into its bucket and leave carrying pollen
Tank bromeliad|Aechmea bromeliifolia|h=.6 hue=.14 n=1.5|Its cup of rainwater is home to frogs
Flaming sword bromeliad|Lutheria splendens|h=.6 hue=.02|One tall red blade guides hummingbirds
Jungle flame costus|Costus scaber|h=1.6 hue=.01|Leaves climb the stem in a spiral
Angel's trumpet|Brugmansia suaveolens|h=2.5 hue=.13|Opens at night for moths, and is very poisonous
Monkey brush vine|Combretum rotundifolium|h=2.5 hue=.05|Orange brushes that parakeets drink from
Scarlet ginger bush|Pachystachys coccinea|h=1.8 hue=.0|A red spike sized for a hummingbird's bill
@waterplants
Giant water lily|Victoria amazonica|size=2.4 hue=.28|Leaves over two metres wide hold up a child's weight
Water hyacinth|Pontederia crassipes|size=.3 hue=.30 n=1.6|Floats on air-filled stems
Water lettuce|Pistia stratiotes|size=.2 hue=.25 n=1.5|A floating rosette covered with fine hair
Floating fern|Salvinia auriculata|size=.05 hue=.27 n=2|Egg-beater hairs trap air and keep it dry
Water cabbage|Limnobium laevigatum|size=.08 hue=.28|Spongy leaves float like small boats
Fanwort|Cabomba aquatica|size=.3 hue=.24|Fine underwater leaves shelter young fish
Amazon sword plant|Echinodorus grisebachii|size=.4 hue=.27|Lives both under and above water
Mosquito fern|Azolla filiculoides|size=.02 hue=.04|Takes nitrogen from the air with help from bacteria
@algae
Chain diatom|Aulacoseira granulata|n=1.6|Glass-walled cells joined in long chains, common in white muddy rivers
Star desmid|Staurastrum|n=1.2|A green cell with arms, at home in clear, poor blackwater
Water silk|Spirogyra|n=1.2|Slippery green threads that children pull from quiet pools
Slender diatom|Eunotia|n=1.3|Coats sunken wood in acid water with a brown film
Oil alga|Botryococcus braunii|n=.8|Floats because it is full of oil
Bloom bacterium|Dolichospermum|n=.6|Not a true alga: a bacterium that takes nitrogen from the air
@rivermicrobes
Four-armed water fungus|Triscelophorus monosporus|n=1.2|Its spores have arms, to catch on to a drifting leaf
Anchor water fungus|Campylospora chaetocladia|n=1|Grows inside sunken leaves of tropical streams
Water mould|Saprolegnia|n=1|Covers dead fish and insects with white threads
Violet bacterium|Chromobacterium violaceum|n=1|A violet dot on dead matter, found all along the Rio Negro
Freshwater bacterium|Polynucleobacter|n=1.6|Lives on the brown stain of rotting leaves
@plankton
Gessner's water flea|Daphnia gessneri|n=1.4|A clear shell in which you can see its heart beat
Netted water flea|Moina reticulata|n=1.2|Swarms when the flood fills new lakes
Amazon copepod|Notodiaptomus amazonicus|n=1.5|Rows through floodplain lakes with two long feelers
Ice-cream-cone water flea|Bosmina hagmanni|n=1|A round body with a trunk like an elephant
Crown wheel animal|Brachionus zahniseri|n=1.1|Spins a crown of hairs to pull in algae
@prawns
Amazon river prawn|Macrobrachium amazonicum|n=1.8|Grazes and scavenges in huge numbers
Long-armed prawn|Macrobrachium brasiliense|n=.8|One claw longer than its body
Surinam prawn|Macrobrachium surinamicum|n=.8|Climbs wet rocks in fast water
Leaf-litter prawn|Euryrhynchus amazoniensis|n=1|Thumbnail long, and lives between sunken leaves
Carter's glass prawn|Palaemon carteri|n=1.1|So clear that only its eyes and its last meal can be seen
@fungi
Pink oyster mushroom|Pleurotus djamor|hue=.97 size=1.2|Breaks down dead logs and is bright pink
Cup fungus|Cookeina speciosa|hue=.04 size=.9|A tiny orange cup that holds rain
Bridal veil stinkhorn|Phallus indusiatus|hue=.15 size=1.8 n=.5|Grows a white lace skirt in a few hours and attracts flies
Zombie-ant fungus|Ophiocordyceps camponoti-atricipis|hue=.08 size=.3 n=.5|Controls an ant's last walk, then grows from its body
Turkey tail|Trametes versicolor|hue=.09 size=1.3|Striped shelves on dead wood
Coral fungus|Ramaria cyanocephala|hue=.60 size=1.1|Branches like coral, with blue tips
Glowing mushroom|Mycena lacrimans|hue=.28 size=.5 n=.5|Shines faint green in the dark
Leafcutter's garden fungus|Leucoagaricus gongylophorus|hue=.13 size=.4|Lives only where leafcutter ants farm it
Horsehair fungus|Marasmius crinis-equi|hue=.06 size=.5 n=1.5|Black threads catch falling leaves like a net
Yellow parasol|Leucocoprinus birnbaumii|hue=.16 size=.9|Bright yellow, on rich litter
@worms
Giant earthworm|Rhinodrilus priollii|n=.4 size=6|Can grow about two metres long
Tropical earthworm|Pontoscolex corethrurus|n=2 size=1|Survives where the forest is disturbed
Litter worm|Dichogaster bolaui|size=.5|Lives in leaf litter and rotten wood, even on trees
@ants
Leafcutter ant|Atta cephalotes|n=2 size=1.2|Farms fungus on cut leaves in cities of millions
Hairy-headed leafcutter|Atta sexdens|n=1.4 size=1.2|Its queen can live for more than ten years
Bullet ant|Paraponera clavata|n=.5 size=3|Has one of the most painful stings of any insect
Trap-jaw ant|Odontomachus bauri|size=1.4|Its jaws snap shut faster than you can blink
Azteca ant|Azteca alfari|n=1.3 size=.6|Lives inside cecropia trees and defends them
Lemon ant|Myrmelachista schumanni|size=.3|Kills all plants except its home tree with acid
Turtle ant|Cephalotes atratus|size=1.2|Flat body glides back to the trunk if it falls
Giant hunting ant|Dinoponera gigantea|n=.4 size=3.5|Among the largest ants. Workers can take over as queen
Ant-garden ant|Camponotus femoratus|n=1.4 size=1|Plants gardens of flowers in the treetops
Big-headed ant|Pheidole biconstricta|n=2 size=.4|Soldiers crush seeds with oversized heads
Fire ant|Solenopsis saevissima|size=.5|Builds living rafts when floods come
Flat-topped tree ant|Allomerus decemarticulatus|n=.6 size=.2|Builds traps with holes and ambushes big insects
@armyants
Swarm-raiding army ant|Eciton burchellii|n=1.5 size=1.2|Raids in a wide carpet of hundreds of thousands
Hooked army ant|Eciton hamatum|size=1.2|Marches in thin columns and raids other ants' nests
Blind army ant|Labidus praedator|size=.8|Hunts mostly underground and appears after rain
@termites
Tree-nest termite|Nasutitermes corniger|n=1.8|Soldiers spray glue from a pointed head
Mound termite|Cornitermes cumulans|n=1|Hard mounds later become homes for many animals
Snapping termite|Neocapritermes taracua|n=.6|Old workers explode to protect the nest
Soil-eating termite|Labiotermes labralis|n=1|Eats soil and builds nests with thick walls
@mites
Alkaloid soil mite|Scheloribates|n=1.5|Makes a poison that dart frogs reuse
Armoured mite|Galumna|n=1|Rolls up its shell like a tiny armadillo
Globular springtail|Sminthuridae|n=1.3|Leaps away with a spring under its body
@beetles
Titan beetle|Titanus giganteus|n=.2 size=8|One of the largest insects. Jaws can snap a pencil
Hercules beetle|Dynastes hercules|n=.4 size=6|Males fight with horns longer than their body
Harlequin beetle|Acrocinus longimanus|n=.7 size=4|Painted body, and front legs longer than itself
Rainbow scarab|Oxysternon conspicillatum|n=1.4 size=1.5|Shining dung beetle that buries droppings
Carrion beetle|Oxelytrum discicolle|n=1.2 size=1.2|Finds a dead animal by smell within hours
Fire beetle|Pyrophorus noctilucus|n=.7 size=1.4|Two green lights glow on its back
Palm weevil|Rhynchophorus palmarum|n=1.3 size=1.8|Its fat larvae live inside palm trunks
Tortoise beetle|Stolas|n=1 size=.6|Clear shell edges like a tiny turtle
Jewel beetle|Euchroma giganteum|n=.7 size=3|Metallic wings used in jewellery
Rhinoceros beetle|Coelosis biloba|n=.8 size=2|Can push many times its own weight
@crickets
Leaf-mimic katydid|Typophyllum|n=1.2|Has fake veins and bite marks
Spiny devil katydid|Panacanthus cuspidatus|n=.6|Covered with thorns
Peacock katydid|Pterochroza ocellata|n=.7|Flashes two eyespots when attacked
Giant monkey grasshopper|Eumastacidae|n=1|Legs spread flat like a helicopter
Giant grasshopper|Tropidacris cristata|n=.6|Wings span more than a hand
Forest cricket|Luzara|n=1.8|Sings through the night from the leaf litter
@butterflies
Blue morpho|Morpho menelaus|hue=.6 size=1.6|Flashes blue, then vanishes when its wings close
Owl butterfly|Caligo idomeneus|hue=.08 size=1.7|Eyespots like an owl. Flies at dusk
Postman butterfly|Heliconius melpomene|hue=.0 n=1.3 size=.8|Red warning colours mean it tastes bad
Sara longwing|Heliconius sara|hue=.62 size=.7|Caterpillars feed together on passion vines
Glasswing|Haetera piera|hue=.1 size=.7|Clear wings make it nearly invisible
Eighty-eight|Diaethria clymena|hue=.0 size=.5|Black loops like an 88 on the underside of each hindwing
Sulphur butterfly|Phoebis sennae|hue=.16 n=1.8 size=.8|Gathers in clouds on riverbanks to drink salt
Green urania moth|Urania leilus|hue=.4 size=1.2|A day-flying moth that migrates in thousands
White witch moth|Thysania agrippina|hue=.1 n=.3 size=3|Has one of the widest wingspans of any insect
Malachite|Siproeta stelenes|hue=.33 size=1|Green wings like jade
Cracker butterfly|Hamadryas feronia|hue=.55 size=.9|Males make a crackling sound in flight
Zebra-striped leafwing|Consul fabius|hue=.07 size=.9|Looks like a dead leaf at rest
@bees
Orchid bee|Euglossa imperialis|hue=.4 n=1.2|Metallic green males collect perfume from orchids
Stingless bee|Melipona seminigra|hue=.1 n=1.6|Cannot sting, and makes sour honey
Giant carpenter bee|Xylocopa frontalis|hue=.08|Strong enough to open Brazil nut flowers
Little angel bee|Tetragonisca angustula|hue=.12 n=1.5|Builds a wax tube as its front door
Vulture bee|Trigona hypogea|hue=.05 n=.4|Eats dead meat instead of pollen
Black orchid bee|Eulaema meriana|hue=.09|Buzzes long distances between rare orchids
@flies
Forest mosquito|Haemagogus janthinomys|n=1.2|Shines blue and bites by day in the canopy
Night mosquito|Anopheles darlingi|n=1.3|Bites at night near slow water
Horsefly|Tabanus|n=1|Its bite cuts, and tapirs dive to escape it
Hoverfly|Ornidia obesa|n=1|A green fly that visits flowers
Sand fly|Lutzomyia|n=1|Tiny, silent and active at dusk
@spiders
Goliath birdeater|Theraphosa blondi|n=.5 size=5|Throws itching hairs, and hisses
Pink-toed tarantula|Avicularia avicularia|n=1 size=3|Lives in trees with pink feet
Golden silk orb-weaver|Trichonephila clavipes|n=1.2 size=2|Weaves golden webs strong enough to stop small birds
Wandering spider|Phoneutria reidyi|n=.7 size=2.5|Hunts on foot at night with powerful venom
Social spider|Anelosimus eximius|n=1.3 size=.4|Thousands share one web, metres long
Decoy spider|Cyclosa|n=.8 size=.3|Builds a false spider from debris
Black Amazon scorpion|Tityus obscurus|n=.7 size=2.5|Glows blue-green in ultraviolet light
Whip spider|Heterophrynus longicornis|n=.7 size=2.5|Harmless, with feelers far longer than its body
Giant centipede|Scolopendra gigantea|n=.4 size=4|Can climb cave walls and catch bats
@aquatic
Giant water bug|Lethocerus maximus|n=.6 size=3|Catches fish with folding front legs
Helicopter damselfly|Mecistogaster linearis|n=.8 size=2|Plucks spiders from their webs
Whirligig beetle|Gyretes|n=1.4 size=.4|Two pairs of eyes see above and below water
Water strider|Rheumatobates|n=1.5 size=.3|Walks on the surface of the water
Mayfly|Campsurus|n=1.5 size=.5|Adults live for only hours
@snails
Apple snail|Pomacea maculata|n=1.4|Lays pink eggs above the waterline
Ramshorn snail|Biomphalaria|n=1|Flat coiled shell
Giant land snail|Megalobulimus|n=.7|Lives on land and lays eggs like a small bird's
@crabs
Forest crab|Fredius denticulatus|n=1|Walks on land on rainy nights
River crab|Dilocarcinus pagei|n=1.3|Red shell, and hides among floating plants
@smallfish
Neon tetra|Paracheirodon innesi|kg=.0002 hue=.5 n=1.6|A glowing blue line guides the school in dark water
Cardinal tetra|Paracheirodon axelrodi|kg=.0003 hue=.0 n=1.5|Red from head to tail
River hatchetfish|Gasteropelecus sternicla|kg=.003 hue=.14|Leaps out of the water to escape
Marbled hatchetfish|Carnegiella strigata|kg=.002 hue=.1|Patterned like a dead leaf
Freshwater angelfish|Pterophyllum scalare|kg=.02 hue=.15|Tall and flat, to slip between plant stems
Discus|Symphysodon aequifasciatus|kg=.15 hue=.07 n=.6|Feeds its young with slime from its own skin
Oscar|Astronotus ocellatus|kg=1 hue=.05 n=.5|A false eye on its tail confuses piranhas
Splash tetra|Copella arnoldi|kg=.001 hue=.03|Lays eggs on leaves above water and splashes them
Pencilfish|Nannostomus eques|kg=.0005 hue=.08|Swims at a slant, nose up
Bluntnose knifefish|Brachyhypopomus|kg=.02 hue=.09 active=night|Finds its way with weak electricity
Leaf fish|Monocirrhus polyacanthus|kg=.015 hue=.07 n=.5|Drifts like a dead leaf, then swallows fish
Silver dollar|Metynnis|kg=.08 hue=.55|A plant-eating relative of piranhas
Curimata|Prochilodus nigricans|kg=1 hue=.12 n=1.2|Sucks mud from the bottom and cleans rivers
Banded cichlid|Heros severus|kg=.2 hue=.2|Holds its young in its mouth
@piranha
Red-bellied piranha|Pygocentrus nattereri|kg=.8 hue=.02 n=2|Barks when caught
Black piranha|Serrasalmus rhombeus|kg=1.8 hue=.0 n=.8|Largest piranha of the Amazon, usually alone
White piranha|Serrasalmus brandtii|kg=.4 hue=.1|Specialist that nips fins
Wimpel piranha|Catoprion mento|kg=.1 hue=.12 n=.7|Eats mostly the scales of other fish
@tambaqui
Tambaqui|Colossoma macropomum|kg=12 n=1.3|Crushes rubber seeds with its teeth
Pirapitinga|Piaractus brachypomus|kg=9|Red-bellied when young, copying piranhas
Matrincha|Brycon amazonicus|kg=3 n=1.4|Jumps to take fruit and insects
@catfish
Redtail catfish|Phractocephalus hemioliopterus|kg=25|Orange tail and a loud grunt
Tiger shovelnose|Pseudoplatystoma tigrinum|kg=15|Striped like a tiger, with a flat snout
Goliath catfish|Brachyplatystoma rousseauxii|kg=30 n=.5|Makes the longest known freshwater migration
Armoured pleco|Pterygoplichthys pardalis|kg=.5 n=1.8|Scrapes algae in bony armour
Banjo catfish|Bunocephalus coracoideus|kg=.01 n=1.2|Lies flat like a dead leaf
Candiru|Vandellia cirrhosa|kg=.001 n=.7|A tiny blood drinker that enters fish gills
@arapaima
Arapaima|Arapaima gigas|kg=100 n=.6|Armoured scales resist piranha bites
Silver arowana|Osteoglossum bicirrhosum|kg=3 n=1.4|Leaps metres high to take insects and small birds
@eel
Southern electric eel|Electrophorus voltai|kg=15|Strongest living electric shock, up to 860 volts
Lowland electric eel|Electrophorus varii|kg=12 n=1.4|Lives in murky lowland rivers
Marbled swamp eel|Synbranchus marmoratus|kg=.8|Not electric. Crawls over land and changes sex
@stingray
Ocellate river stingray|Potamotrygon motoro|kg=10 n=1.3|Orange spots ringed with black on its back
Discus ray|Paratrygon aiereba|kg=60 n=.4|A great flat disc over a metre wide
@frog
Dyeing poison frog|Dendrobates tinctorius|kg=.005 hue=.58 toxic=1|Large, in blue, yellow and black. Males carry tadpoles
Three-striped poison frog|Ameerega trivittata|kg=.006 hue=.3 toxic=1 n=1.4|Two green stripes on black
Brazil-nut poison frog|Adelphobates castaneoticus|kg=.002 hue=.13 toxic=1 n=.7|Tadpoles grow in water-filled Brazil nut shells
Splash-back poison frog|Adelphobates galactonotus|kg=.006 hue=.08 toxic=1|Orange back as if paint was spilled on it
Reticulated poison frog|Ranitomeya ventrimaculata|kg=.001 hue=.15 toxic=1|Raises young in bromeliad pools
Mimic poison frog|Ranitomeya imitator|kg=.001 hue=.2 toxic=1 n=.8|Copies other poison frogs, and parents stay together
Zaparo's poison frog|Allobates zaparo|kg=.003 hue=.01 toxic=0 n=.7|Harmless, but wears a poisonous frog's colours
Brilliant-thighed frog|Allobates femoralis|kg=.003 hue=.09 toxic=0 n=1.6|Brown and not poisonous. Defends a small territory by song
Yellow-banded poison frog|Dendrobates leucomelas|kg=.004 hue=.15 toxic=1|Sleeps through the driest weeks
@treefrog
Giant monkey frog|Phyllomedusa bicolor|kg=.1 hue=.3 toxic=1|The largest monkey frog. Walks along branches, and its skin is poisonous
Tiger-leg monkey frog|Phyllomedusa tomopterna|kg=.012 hue=.32 toxic=1|Orange and black stripes hide under green
Clown tree frog|Dendropsophus leucophyllatus|kg=.004 hue=.1 toxic=0 n=1.5|Cream patches on a brown back. The hidden thighs and webs are orange
Map tree frog|Boana geographica|kg=.02 hue=.09 toxic=0 n=1.2|Its tadpoles swim in a tight black ball
Milk frog|Trachycephalus resinifictrix|kg=.04 hue=.55 toxic=1|Calls from water inside tree holes
Glass frog|Hyalinobatrachium iaspidiense|kg=.001 hue=.3 toxic=0 n=.8|You can see its heart through its skin
Polka-dot tree frog|Boana punctata|kg=.004 hue=.28 toxic=0 n=1.3|Glows green under dim blue light
Gladiator frog|Boana boans|kg=.06 hue=.08 toxic=0|Males fight with thumb spines over sand nests
@toad
Cane toad|Rhinella marina|kg=.5 toxic=1 n=1.2|Poison glands behind the eyes
Leaf litter toad|Rhinella margaritifera|kg=.02 toxic=1 n=1.8|Shaped and coloured like a dead leaf
Surinam toad|Pipa pipa|kg=.12 toxic=0 n=.6|Young grow in pockets on the mother's back
Amazon horned frog|Ceratophrys cornuta|kg=.12 toxic=0 n=.6|All mouth. Sits buried and swallows whatever passes
Smoky jungle frog|Leptodactylus pentadactylus|kg=.35 toxic=1|Screams when grabbed
@lizard
Giant ameiva|Ameiva ameiva|kg=.06 n=1.3|Green back that sprints through sunny gaps
Diving lizard|Uranoscodon superciliosus|kg=.05|Sits by the stream and dives in
Collared tree runner|Plica plica|kg=.05|Flat body presses to bark, and it eats ants
Bridled forest gecko|Gonatodes humeralis|kg=.002 n=1.6|Small, and active by day unlike most geckos
Banded tree anole|Anolis transversalis|kg=.005|Blue-eyed with a yellow throat fan
Turnip-tailed gecko|Thecadactylus rapicauda|kg=.02 active=night|Stores fat in its tail and hunts at night
@tegu
Gold tegu|Tupinambis teguixin|kg=2.5 n=1.3|Bold nest raider
Northern caiman lizard|Dracaena guianensis|kg=3 in=water n=.7|Swims, and crushes snails with flat teeth
Crocodile tegu|Crocodilurus amazonicus|kg=.5 in=water|A swimmer with a flat, crested tail
@iguana
Green iguana|Iguana iguana|kg=4|Drops from high branches into the river
Amazon forest dragon|Enyalioides laticeps|kg=.1|Spiny-crested lizard that sleeps on thin stems
@tortoise
Yellow-footed tortoise|Chelonoidis denticulatus|kg=6 n=1.2|Prefers closed forest
Red-footed tortoise|Chelonoidis carbonarius|kg=5|Prefers edges, with red scales on its legs
@turtle
Yellow-spotted river turtle|Podocnemis unifilis|kg=7 n=1.4|Basks on logs in rows
Giant river turtle|Podocnemis expansa|kg=35 n=.4|Mothers call to their hatchlings with sound
Matamata|Chelus fimbriata|kg=12 n=.6|Looks like rotting leaves and sucks fish in
Twist-necked turtle|Platemys platycephala|kg=.6 in=forest|Flat, and walks the forest floor in rain
@groundsnake
Royal ground snake|Erythrolamprus reginae|kg=.12 n=1.3|Eats small frogs by day
Giant false coral snake|Erythrolamprus aesculapii|kg=.15|Wears coral-snake colours and eats other snakes
Brown-banded water snake|Helicops angulatus|kg=.15 in=water active=night|Hunts fish at night
@viper
Common lancehead|Bothrops atrox|kg=.9 n=1.6|Changes from tree to ground as it grows
South American bushmaster|Lachesis muta|kg=4 n=.4|Longest viper in the Americas. Guards its eggs
Two-striped forest pitviper|Bothrops bilineatus|kg=.2 in=canopy n=.8|Green, and lives in trees
Aquatic coral snake|Micrurus surinamensis|kg=.4 in=water n=.7|Hunts eels and fish with strong venom
@boa
Boa constrictor|Boa constrictor|kg=14|Feels its prey's heartbeat and lets go when it stops
Emerald tree boa|Corallus batesii|kg=1.8 in=canopy|Born red or orange, then turns green
Amazon tree boa|Corallus hortulana|kg=1 in=canopy n=1.3|No two share the same colour
Rainbow boa|Epicrates cenchria|kg=2|Skin shines with rainbow light
@anaconda
Green anaconda|Eunectes murinus|kg=60|The heaviest living snake
@caiman
Spectacled caiman|Caiman crocodilus|kg=30 n=1.7|A bony ridge like glasses between its eyes
Cuvier's dwarf caiman|Paleosuchus palpebrosus|kg=7 n=.8|Smallest of its family, and armoured even on its eyelids
Smooth-fronted caiman|Paleosuchus trigonatus|kg=12 in=forest n=.8|Lives in small forest streams and walks on land
@blackcaiman
Black caiman|Melanosuchus niger|kg=200|Dark skin warms it quickly in the morning
@hummingbird
Fork-tailed woodnymph|Thalurania furcata|kg=.004 hue=.45 n=1.5|Violet and green, and fiercely guards flowers
Black-throated mango|Anthracothorax nigricollis|kg=.007 hue=.4|Works the tops of flowering trees
Crimson topaz|Topaza pella|kg=.012 hue=.98 n=.6|One of the largest, with two long crossed tail feathers
Great-billed hermit|Phaethornis malaris|kg=.006 hue=.1 n=1.3|Long curved bill fits heliconia flowers
Rufous-breasted hermit|Glaucis hirsutus|kg=.007 hue=.06|Carries flower mites between blossoms
Blue-tailed emerald|Chlorostilbon mellisugus|kg=.003 hue=.38|Tiny, and steals nectar from others' flowers
White-necked jacobin|Florisuga mellivora|kg=.007 hue=.58|Some females wear male colours to avoid attacks
@antbird
White-plumed antbird|Pithys albifrons|kg=.02|Never far from army ants
Black-spotted bare-eye|Phlegopsis nigromaculata|kg=.045|Red skin around the eye, dominant at swarms
Bicolored antbird|Gymnopithys bicolor|kg=.03|Checks army ant nests every morning
Screaming piha|Lipaugus vociferans|kg=.08 n=1.3|The loud voice heard in every Amazon film
Thrush-like antpitta|Myrmothera campanisona|kg=.05|Hollow whistles from the ground. Hard to see
Blue-crowned manakin|Lepidothrix coronata|kg=.009 hue=.6 n=1.3|Males dance to win a female
@macaw
Scarlet macaw|Ara macao|kg=1.0 hue=.0|Mates for life
Blue-and-yellow macaw|Ara ararauna|kg=1.1 hue=.58 n=1.2|Nests in dead palm trunks
Red-and-green macaw|Ara chloropterus|kg=1.4 hue=.99|Largest of the red macaws, at home on clay cliffs
Hyacinth macaw|Anodorhynchus hyacinthinus|kg=1.5 hue=.62 n=.3|The longest parrot, and cracks palm nuts
Mealy amazon|Amazona farinosa|kg=.6 hue=.33 n=1.3|Looks dusted with flour
Blue-headed parrot|Pionus menstruus|kg=.25 hue=.6 n=1.4|Flies in fast, noisy flocks
Cobalt-winged parakeet|Brotogeris cyanoptera|kg=.06 hue=.33 n=1.6|Nests inside active termite nests
Red-fan parrot|Deroptyus accipitrinus|kg=.28 hue=.97 n=.6|Raises a red and blue collar when excited
@toucan
White-throated toucan|Ramphastos tucanus|kg=.6 n=1.2|Yelps from the tallest trees at dusk
Channel-billed toucan|Ramphastos vitellinus|kg=.37 n=1.2|Croaks like a frog
Curl-crested aracari|Pteroglossus beauharnaisii|kg=.22|Head feathers curl like plastic
Lettered aracari|Pteroglossus inscriptus|kg=.12|Marks like writing on its bill
Golden-collared toucanet|Selenidera reinwardtii|kg=.15|Small, and hunts insects in the lower trees
@hoatzin
Hoatzin|Opisthocomus hoazin|kg=.8|Called the stinkbird, because it ferments leaves
@curassow
Razor-billed curassow|Mitu tuberosum|kg=3|Booms so low you feel it more than hear it
Spix's guan|Penelope jacquacu|kg=1.3 in=canopy n=1.3|Drums with its wings before dawn
Grey-winged trumpeter|Psophia crepitans|kg=1.2|Walks in family groups and kills snakes
Great tinamou|Tinamus major|kg=1.1 n=1.3|Shining turquoise eggs. The male raises the young
@kingfisher
Ringed kingfisher|Megaceryle torquata|kg=.31|Largest kingfisher here
Amazon kingfisher|Chloroceryle amazona|kg=.12 n=1.2|Dives from high perches
Green-and-rufous kingfisher|Chloroceryle inda|kg=.055|Fishes in shady forest streams
American pygmy kingfisher|Chloroceryle aenea|kg=.013|The size of a sparrow
Agami heron|Agamia agami|kg=.5 n=.5|A shy heron with a spear-like bill
Sunbittern|Eurypyga helias|kg=.22 n=.8|Opens its wings to show two great eyes
@owl
Spectacled owl|Pulsatrix perspicillata|kg=.9|White marks like glasses
Crested owl|Lophostrix cristata|kg=.5|Long white eyebrows
Tropical screech owl|Megascops choliba|kg=.13 n=1.5|Eats mostly large insects
Great potoo|Nyctibius grandis|kg=.55|Freezes and becomes a broken branch
@vulture
King vulture|Sarcoramphus papa|kg=3.4|Strong bill opens tough skin for others
Greater yellow-headed vulture|Cathartes melambrotus|kg=1.6 n=1.5|Finds carcasses by smell through the leaves
Black vulture|Coragyps atratus|kg=1.8 n=1.2|Follows other vultures and takes over in groups
@harpy
Harpy eagle|Harpia harpyja|kg=7|Raises one chick every two or three years
Crested eagle|Morphnus guianensis|kg=2.6|A lighter hunter of small monkeys and snakes
Ornate hawk-eagle|Spizaetus ornatus|kg=1.2 n=1.2|Orange neck and a tall crest
Black hawk-eagle|Spizaetus tyrannus|kg=1.0|Whistles while circling above the forest
@bat
Jamaican fruit bat|Artibeus jamaicensis|kg=.045 n=1.4|Can carry a fig as heavy as itself
Short-tailed fruit bat|Carollia perspicillata|kg=.018 n=1.7|Plants pepper shrubs in every clearing
Tent-making bat|Uroderma bilobatum|kg=.017|Folds a leaf into a tent and sleeps inside
Long-tongued bat|Glossophaga soricina|kg=.010|Hovers to drink nectar
Northern ghost bat|Diclidurus albus|kg=.02 n=.5|Ghostly white hunter of insects high above the trees
Spectral bat|Vampyrum spectrum|kg=.18 n=.3|Largest bat of the Americas, and eats birds and rodents
Greater bulldog bat|Noctilio leporinus|kg=.06 in=water n=.8|Catches fish with its claws
@vampire
Common vampire bat|Desmodus rotundus|kg=.035 n=1.6|Can run and jump on the ground
Hairy-legged vampire bat|Diphylla ecaudata|kg=.028|Prefers the blood of birds
@opossum
Common opossum|Didelphis marsupialis|kg=1.2 n=1.3|Newborns are as small as a bee
Brown four-eyed opossum|Metachirus nudicaudatus|kg=.35|White spots like a second pair of eyes
Water opossum|Chironectes minimus|kg=.6 in=water n=.6|Webbed feet and a waterproof pouch
Woolly mouse opossum|Marmosa demerarae|kg=.1 in=canopy n=1.4|Climbs with a gripping tail
Bare-tailed woolly opossum|Caluromys philander|kg=.25 in=canopy|Drinks nectar and carries pollen
@rat
Cuvier's spiny rat|Proechimys cuvieri|kg=.3 n=1.4|Rests under logs by day
Simon's spiny rat|Proechimys simonsi|kg=.22 n=1.2|Prefers dry ground away from rivers
Bristle-spined tree rat|Mesomys hispidus|kg=.17 in=canopy|Spiny, and lives in the trees
Bamboo rat|Dactylomys dactylinus|kg=.7 in=canopy n=.7|Calls loudly from river bamboo at night
Rice rat|Hylaeamys megacephalus|kg=.06 n=1.6|Small, and gives birth many times each year
Neotropical water rat|Nectomys rattus|kg=.25 in=water|Swims well and eats water insects
@tapeti
Tapeti|Sylvilagus brasiliensis|kg=1.0|The rabbit of the forest edge
@agouti
Red-rumped agouti|Dasyprocta leporina|kg=5 n=1.2|Raises its orange rump hair in alarm
Black agouti|Dasyprocta fuliginosa|kg=4.5|Dark coat of the western Amazon
Green acouchi|Myoprocta pratti|kg=1 n=1.4|Small, and waves a white tail tip
@paca
Lowland paca|Cuniculus paca|kg=9|Rows of white spots, and a very loud growl
@capybara
Capybara|Hydrochoerus hydrochaeris|kg=50|Holds its breath for up to five minutes
@armadillo
Nine-banded armadillo|Dasypus novemcinctus|kg=5 n=1.4|Jumps straight up when startled
Giant armadillo|Priodontes maximus|kg=32 n=.3|Digs deep burrows that many species then use
Southern naked-tailed armadillo|Cabassous unicinctus|kg=3|Five huge claws to open ant nests
@anteater
Giant anteater|Myrmecophaga tridactyla|kg=33|Walks on its knuckles to protect its claws
Southern tamandua|Tamandua tetradactyla|kg=6 in=canopy n=1.5|Climbs, and smells worse than a skunk
Silky anteater|Cyclopes didactylus|kg=.25 in=canopy active=night n=1.2|Fits in your hand and sleeps as a gold ball
@sloth
Brown-throated sloth|Bradypus variegatus|kg=4.5 n=1.4|Turns its head almost all the way round
Pale-throated sloth|Bradypus tridactylus|kg=4|Green with algae in the wet season
Linnaeus's two-toed sloth|Choloepus didactylus|kg=6.5 active=night|Two claws on the front, and more awake at night
@squirrelmonkey
Common squirrel monkey|Saimiri sciureus|kg=.85 n=1.4|Troops may hold more than a hundred
Saddle-back tamarin|Leontocebus fuscicollis|kg=.35 n=1.2|Usually has twins, and the father carries them
Emperor tamarin|Saguinus imperator|kg=.45 n=.7|A long white moustache
Pygmy marmoset|Cebuella pygmaea|kg=.12 n=.8|Smallest monkey. Drinks tree sap
Night monkey|Aotus nigriceps|kg=.9 active=night|The only group of monkeys active at night
@capuchin
Brown capuchin|Sapajus apella|kg=3 n=1.4|Smashes hard nuts against branches
White-fronted capuchin|Cebus albifrons|kg=2.6|Lighter build, and travels far each day
Monk saki|Pithecia monachus|kg=2.3|Shaggy, quiet, and eats hard seeds
Red-faced uakari|Cacajao calvus|kg=3.2 in=flooded n=.5|Bare red face shows good health
@howler
Red howler|Alouatta seniculus|kg=6.5 n=1.3|Roars at dawn
Black spider monkey|Ateles chamek|kg=8 n=.8|Swings with a tail that works as a fifth hand
Woolly monkey|Lagothrix lagothricha|kg=7.5 n=.8|Spreads the seeds of the largest trees
@coati
South American coati|Nasua nasua|kg=4.5 n=1.3|Females live in bands, and males alone
Kinkajou|Potos flavus|kg=3 in=canopy active=night|Drinks nectar with a very long tongue
@deer
Red brocket|Mazama americana|kg=32 n=1.2|Runs low through thick plants
Amazonian brown brocket|Mazama nemorivaga|kg=16|Smaller and grey-brown, active by day
@peccary
Collared peccary|Pecari tajacu|kg=21 n=1.3|Small family herds
White-lipped peccary|Tayassu pecari|kg=32 n=.8|Moves in herds of a hundred or more and clacks its teeth
@tapir
Lowland tapir|Tapirus terrestris|kg=200|Its nose is a small trunk
@tayra
Tayra|Eira barbara|kg=5 n=1.3|Runs along branches as easily as the ground
Crab-eating raccoon|Procyon cancrivorus|kg=6 active=night in=water|Feels for crabs with sensitive hands
Short-eared dog|Atelocynus microtis|kg=9 n=.4|A rare wild dog with webbed feet
@margay
Margay|Leopardus wiedii|kg=3.2 n=1.3|Copies the call of baby monkeys to lure them
Jaguarundi|Herpailurus yagouaroundi|kg=5 active=day in=forest|Plain coat, long body, and hunts by day
@ocelot
Ocelot|Leopardus pardalis|kg=11|Every coat pattern is unique
@puma
Puma|Puma concolor|kg=45|Jumps higher than any other cat here
@jaguar
Jaguar|Panthera onca|kg=70|Its spots have smaller dots inside
@otter
Giant otter|Pteronura brasiliensis|kg=27|Longest of all otters
Neotropical otter|Lontra longicaudis|kg=10 n=.8|Hunts alone and quietly
@dolphin
Amazon river dolphin|Inia geoffrensis|kg=130 n=1.2|Turns pink with age
Tucuxi|Sotalia fluviatilis|kg=45|Small, grey, and leaps clear of the water
@manatee
Amazonian manatee|Trichechus inunguis|kg=380|Has no nails on its flippers, unlike all other manatees
"""
out, group, bad = [], None, []
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
web = {s["id"]: s for s in json.load(open(os.path.join(root, "data/food_web.json")))["species"]}
seen = set()
for line in T.strip().splitlines():
    if line.startswith("@"):
        group = line[1:].strip(); assert group in web, group; continue
    name, sci, attrs, diff = [x.strip() for x in line.split("|")]
    d = dict(id=sci.lower().replace(" ", "_"), group=group, name=name, sci=sci, difference=diff)
    for kv in attrs.split():
        k, v = kv.split("=")
        try: d[k] = float(v)
        except ValueError: d[k] = v
    d.setdefault("n", 1.0)
    assert d["id"] not in seen, d["id"]; seen.add(d["id"])
    if web[group]["kind"] == "animal": assert "kg" in d, name
    out.append(d)
for g, s in web.items():
    if s["kind"] != "dead": assert any(o["group"] == g for o in out), "no species in " + g
json.dump(dict(version=1, species=out), open(os.path.join(root, "data/species.json"), "w"), indent=0, ensure_ascii=False)
animals = sum(web[o["group"]]["kind"] == "animal" for o in out)
print(len(out), "species:", animals, "larger animals,", sum(web[o["group"]]["kind"] == "producer" for o in out), "plants,", len(out) - animals - sum(web[o["group"]]["kind"] == "producer" for o in out), "small life and fungi")
