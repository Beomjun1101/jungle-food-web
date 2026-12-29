"""Gives each larger animal species its own body shape, colours and pattern -> data/coats.json
Line: species id | shape | back belly mark second | pattern size amount | extras
Patterns: plain rosettes spots lines bands saddles pale net patches speckle. Colours are hex.
Extras: wet slit rings (0..1), scales fur (sizes), iris skin horn (colours), and
  zones=a,length,half a,half length,colour,where;...   painted ovals, at most 24, later ones on top. In metres of the model;
        length runs from the nose (negative) to the tail. where: b body, h beak claws shell, w wings fins tail feathers, a all.
        Small letter: seen from the side, a is the height. Capital letter: seen from above, a is the distance from the middle
        (0 = a stripe or a crown along the middle). Use it for hoods, bibs, eye rings, cheeks, beak bands, legs, rumps, stripes.
  from= to=   the pattern lies only between these places along the body
  flank=1 pattern only on the sides, -1 only on the back, 2 only below
  core=1      spots, bands and saddles have a middle in the second colour
  ocelli=     a boa's or anaconda's round marks, metres from one to the next; below 0 = rings along the spine (rainbow boa)
  rows=1      scales in straight rows (caiman), 2 = round scales one over the other (large fish; a net then lies on their edges)
  bare=       the head in front of this place has no scales
  vary=       0..1 how far animals of one species differ in ground colour, towards the second colour
  parts=ear:.7;leaf:0   size of the bones whose names begin so (1 = as built, 0 = left out); only for bones that are never moved in length
Run: python3 tools/build_coats.py"""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = "plain rosettes spots lines bands saddles pale net patches speckle".split()
T = """
paracheirodon_innesi|tetra|1fb5d8 c9d4d6 c51f1f 1fb5d8|plain|wet=1
paracheirodon_axelrodi|tetra|1c9ee0 d02a20 d02a20 d02a20|plain|wet=1
gasteropelecus_sternicla|hatchet|6a6c48 a4aca8 1c1e1a a8aca0|plain|wet=1 iris=b8b494 zones=-.0012,.004,.0009,.02,c8c49a,b;-.0032,.005,.0009,.02,1e201a,b;-.004,.026,.02,.02,a0a496,w;.007,.009,.004,.006,a0a496,w
carnegiella_strigata|hatchet|6e5c34 b8ae88 2a2016 8a7a4c|patches .0045 .7|wet=1 iris=b0a070 zones=-.0012,.004,.0008,.02,b8a870,b;-.003,.005,.001,.02,2a2016,b;-.006,-.008,.0031,.0014,2a2016,b;-.0077,-.0089,.0031,.0014,2a2016,b;-.0094,-.0098,.0031,.0014,2a2016,b;-.0111,-.0107,.0031,.0014,2a2016,b;-.0128,-.0116,.0031,.0014,2a2016,b;-.0145,-.0125,.0031,.0014,2a2016,b;-.006,.001,.0031,.0014,2a2016,b;-.0088,-.0002,.0031,.0014,2a2016,b;-.0116,-.0014,.0031,.0014,2a2016,b;-.0144,-.0026,.0031,.0014,2a2016,b;-.0172,-.0038,.0031,.0014,2a2016,b;-.02,-.005,.0031,.0014,2a2016,b;-.005,.01,.0031,.0014,2a2016,b;-.0074,.0086,.0031,.0014,2a2016,b;-.0098,.0072,.0031,.0014,2a2016,b;-.0122,.0058,.0031,.0014,2a2016,b;-.0146,.0044,.0031,.0014,2a2016,b;-.017,.003,.0031,.0014,2a2016,b;0,.01,.04,.04,a09874,w
pterophyllum_scalare|angelfish|a3a596 c6c8bc 1c1c1a 8f9080|plain|wet=1 iris=a8381c zones=.036,-.004,.010,.028,86846a,b;0,-.0235,.06,.0036,1c1c1a,b;0,.000,.06,.0030,24241f,b;0,.0215,.06,.0048,1c1c1a,b;0,.0385,.02,.0030,1c1c1a,a
symphysodon_aequifasciatus|discus|7a5630 94683a 6fa8a8 2c2018|plain|wet=1 iris=c02a18 zones=0,-0.0434,0.075,0.0052,4e3620,b;0,-0.0266,0.075,0.004,4e3620,b;0,-0.0126,0.075,0.004,4e3620,b;0,0.0014,0.075,0.0045,4e3620,b;0,0.0154,0.075,0.004,4e3620,b;0,0.0294,0.075,0.004,4e3620,b;0,0.0434,0.075,0.004,4e3620,b;0,0.056,0.075,0.004,4e3620,b;0,0.0665,0.075,0.005,4e3620,b;0.05,-0.004,0.0014,0.026,4a7470,b;-0.05,-0.004,0.0014,0.026,4a7470,b;0.043,0.006,0.0014,0.034,4a7470,b;-0.043,0.006,0.0014,0.034,4a7470,b;0.02,-0.05,0.0012,0.013,4a7470,b;-0.012,-0.05,0.0012,0.016,4a7470,b;-0.022,-0.05,0.0012,0.014,4a7470,b;0,0.085,0.03,0.02,8a7a58,w
astronotus_ocellatus|cichlid|2c2f26 4a3c26 9a4a1c 26281f|speckle .062 1|wet=1 iris=c23a18 zones=.06,-.01,.03,.12,2c2f27,b;0,.02,.3,.4,25281f,w;.012,.1,.0135,.0125,d8641c,b;.012,.1,.0085,.0078,0a0a08,b
copella_arnoldi|pencil|9a7f58 d6cbb0 2d2620 c4552e|plain|wet=1
nannostomus_eques|pencil|7d6844 cfc2a0 2a2018 a03a28|lines .004 .7|wet=1
brachyhypopomus|knife|7a6d57 a3967c 2c261e 7a6d57|bands .018 .5|wet=1
monocirrhus_polyacanthus|leaffish|8a5f34 a37b48 3b2614 8a5f34|patches .014 .6|wet=1
metynnis|wimple|7c8688 a4aaa9 5b6466 8c8880|speckle .014 .35|wet=1 iris=c8b060 parts=streamer:0;jaw:.55 zones=0.012,-0.026,0.0045,0.0035,4a4e50,b;-0.054,0.028,0.034,0.034,84402a,w
prochilodus_nigricans|curimata|60645a b4b6ac 4a4b40 86846c|net .012 .55|wet=1 scales=.012 rows=2 bare=-.098 from=-.098 iris=c8b478 zones=.012,.178,.0042,.0032,45463a,w;-.012,.178,.0042,.0032,45463a,w;.026,.19,.0042,.0032,45463a,w;-.026,.19,.0042,.0032,45463a,w;.018,.196,.0042,.0032,45463a,w;-.018,.196,.0042,.0032,45463a,w;.038,.203,.0042,.0032,45463a,w;-.038,.203,.0042,.0032,45463a,w;.03,.211,.0042,.0032,45463a,w;-.03,.211,.0042,.0032,45463a,w;.047,.217,.0042,.0032,45463a,w;-.047,.217,.0042,.0032,45463a,w;.066,-.022,.0042,.0032,45463a,w;.066,-.004,.0042,.0032,45463a,w;.08,-.012,.0042,.0032,45463a,w;.08,.008,.0042,.0032,45463a,w;.094,0,.0042,.0032,45463a,w;.094,.018,.0042,.0032,45463a,w
heros_severus|cichlid|5a5e34 96803c 25271a 8a6234|bands .032 .4|wet=1 iris=b8401c to=.066 zones=0,.082,.08,.0055,1a1b12,b;.045,.088,.014,.008,1a1b12,w;-.045,.088,.014,.008,1a1b12,w
pygocentrus_nattereri|piranha|5c6a70 b8321c 2a3236 8a8f90|speckle .012 .7|wet=1 iris=b02018
serrasalmus_rhombeus|piranha|4b5358 8a8f92 1c2022 4b5358|speckle .012 .5|wet=1 iris=c01810
serrasalmus_brandtii|piranha|9aa39a d9dcd2 5a6058 c9b45a|spots .014 .5|wet=1
catoprion_mento|wimple|7e847c a4a8a0 34342f a08468|speckle .012 .25|wet=1 iris=c8b060 zones=-0.004,-0.028,0.011,0.007,8e3e1a,b;0,0.052,0.02,0.008,4a4a44,b;0,0.085,0.03,0.012,8a5a3a,w
colossoma_macropomum|tambaqui|4a4c34 23241c 1a1b14 6a6440|plain|wet=1
piaractus_brachypomus|tambaqui|7b8488 c4553a 2f3436 7b8488|plain|wet=1
brycon_amazonicus|matrincha|8b9396 d5d8d6 3b3f41 c25a34|plain|wet=1
phractocephalus_hemioliopterus|catfish|2c2c26 ebe6d6 1c1d18 2c2c26|speckle .03 .6|wet=1 core=1 zones=-.05,-.02,.062,.5,ebe6d6,b;-.004,.36,.014,.16,ebe6d6,b;0,.55,.2,.12,b03412,w;.18,-.02,.055,.11,b03412,w;-.115,.24,.04,.09,b03412,w;.07,.36,.05,.05,a83a16,w
pseudoplatystoma_tigrinum|catfish|5c5a4a d8d4c6 1a1916 5c5a4a|bands .10 .95|wet=1 core=1 from=-.27 zones=-.075,-.02,.05,.52,d8d4c6,b;-.036,-.16,.008,.008,1a1916,b;-.042,-.05,.008,.008,1a1916,b;-.036,.05,.008,.008,1a1916,b;-.034,.13,.008,.008,1a1916,b;.06,.56,.009,.009,1a1916,w;.03,.53,.009,.009,1a1916,w;-.03,.53,.009,.009,1a1916,w;-.06,.56,.009,.009,1a1916,w;.085,.59,.009,.009,1a1916,w;-.085,.59,.009,.009,1a1916,w;.115,-.1,.009,.009,1a1916,w;.14,-.07,.009,.009,1a1916,w;.12,-.05,.009,.009,1a1916,w;.165,-.04,.009,.009,1a1916,w;-.08,.24,.009,.009,1a1916,w;-.1,.27,.009,.009,1a1916,w
brachyplatystoma_rousseauxii|catfish|b79a5c e4d9b8 6a5a38 c8b070|plain|wet=1
pterygoplichthys_pardalis|pleco|4c4232 7a6a4c 1e1a13 4c4232|net .014 .8|scales=.010 wet=1
bunocephalus_coracoideus|pleco|5a4633 86705a 251c14 5a4633|patches .02 .7|wet=1
vandellia_cirrhosa|candiru|b9b1a4 d8d2c8 6a6258 b9b1a4|plain|wet=1
arapaima_gigas|arapaima|4a5044 9a9682 96301f 3c2622|net .045 .6|scales=.045 rows=2 bare=-.80 from=.12 wet=1 zones=0,-.93,.3,.2,4c4c3a,b;0,.98,.3,.16,5e3026,b
osteoglossum_bicirrhosum|arowana|8d999a d2d6d4 b08478 98a09c|plain|scales=.026 rows=2 bare=-.34 wet=1 iris=c8b070
electrophorus_voltai|eel|35342b 75644a 1c1b16 35342b|plain|wet=1 zones=-.13,-.80,.115,.20,b0561f,b;-.12,-.62,.09,.16,a8582a,b;0,0,.3,1.2,3a382e,w
electrophorus_varii|eel|4a4032 94805a 241f17 4a4032|speckle .03 .4|wet=1 zones=-.13,-.80,.11,.17,b87a34,b;0,0,.3,1.2,54493a,w
synbranchus_marmoratus|swampeel|6a5636 a08a5c 2c2215 6a5636|speckle .02 .8|wet=1
potamotrygon_motoro|ray|7a6040 d9cfc0 d98a24 3a2a18|spots .050 1|wet=1
paratrygon_aiereba|ray|8a7a5c d8d0c0 4a3e2a 8a7a5c|net .035 .7|wet=1
dendrobates_tinctorius|frog|2356b4 1c479e 0b0c12 2356b4|spots .0075 1|wet=1 iris=120e0a zones=0,.005,.0148,.058,101118,B;.0085,-.004,.0028,.040,e8c21c,B;0,-.041,.0085,.0055,e8c21c,B;0,.024,.0085,.0035,e8c21c,B
ameerega_trivittata|frog|15160f 3a7f9c 0d0e0a 15160f|patches .009 .9|flank=2 wet=1 iris=1c120a zones=.030,0,.0145,.07,5f7434,B;.0095,-.008,.0018,.044,86cc28,B;.031,-.040,.0012,.013,7db860,b
adelphobates_castaneoticus|frog|12120e 171712 ece7cc 12120e|spots .0085 1|wet=1 iris=120e0a zones=.018,.020,.0048,.0055,e87a14,b;.024,-.009,.0036,.0042,e87a14,b;.018,.006,.0028,.0034,e87a14,b
adelphobates_galactonotus|frog|121212 121212 121212 121212|plain|wet=1 iris=120e0a zones=0,-.004,.0145,.052,e0701a,B
ranitomeya_ventrimaculata|frog|14140f 3f6684 d8b81c 14140f|lines .012 1|wet=1 iris=181818 zones=.04,0,.0185,.08,5a7c8c,B;.032,.028,.018,.018,5a7c8c,B;0,0,.011,.07,5a7c8c,b;.026,-.003,.0022,.0022,14150f,B;.0285,.006,.0023,.0023,14150f,B;.0245,.014,.0024,.0024,14150f,B;.029,.021,.0021,.0021,14150f,B;.021,.026,.0024,.0024,14150f,B;.0265,-.0125,.0019,.0019,14150f,B;.04,.004,.0018,.0018,14150f,B;.047,-.004,.0016,.0016,14150f,B;.027,-.022,.0016,.0016,14150f,B;.034,-.004,.0014,.0014,14150f,B;.0285,.03,.0017,.0017,14150f,B
ranitomeya_imitator|frog|98a41c 3a7a70 14150f a89a1c|spots .0095 1|wet=1 iris=181818 zones=.04,0,.0185,.08,3a7a70,B;.032,.028,.018,.018,3a7a70,B;0,0,.011,.07,3a7a70,b;.026,-.003,.0022,.0022,14150f,B;.0285,.006,.0023,.0023,14150f,B;.0245,.014,.0024,.0024,14150f,B;.029,.021,.0021,.0021,14150f,B;.021,.026,.0024,.0024,14150f,B;.0265,-.0125,.0019,.0019,14150f,B;.04,.004,.0018,.0018,14150f,B;.047,-.004,.0016,.0016,14150f,B;.027,-.022,.0016,.0016,14150f,B;.034,-.004,.0014,.0014,14150f,B;.0285,.03,.0017,.0017,14150f,B
allobates_zaparo|frog|15120f 5f9ac0 101010 15120f|patches .010 1|flank=2 wet=.6 iris=4a2a14 zones=.030,0,.0145,.07,4a3222,B;0,.005,.0140,.058,8a2418,B;.015,.022,.0040,.0055,e0a030,b;.022,-.009,.0032,.0038,e0a030,b
allobates_femoralis|frog|17130f dcdccf 14110d 17130f|patches .010 .8|flank=2 wet=.6 iris=7a4e22 zones=.030,0,.0145,.07,5a4028,B;0,.005,.0140,.058,3c2b1c,B;.0095,-.004,.0012,.044,c9a878,B;.031,-.036,.0014,.017,e6e2d4,b;.015,.022,.0045,.0065,e8961a,b;.022,-.009,.0034,.0040,e8961a,b
dendrobates_leucomelas|frog|ecc01c 141414 121212 ecc01c|bands .026 1|wet=1 iris=120e0a
phyllomedusa_bicolor|treefrog|4c8a2c d8d2b4 e8e4cc 4c8a2c|pale .020 .5|wet=.6 iris=c8c4b0
phyllomedusa_tomopterna|treefrog|4a9a30 e0801c 2a1a14 4a9a30|bands .008 .0|wet=.6 iris=c9c4ac
dendropsophus_leucophyllatus|treefrog|5a3018 c8542c e8c878 5a3018|patches .013 1|wet=1
boana_geographica|treefrog|a07a48 d8cca8 4a3018 c08a3c|bands .010 .5|wet=.8
trachycephalus_resinifictrix|treefrog|a9bcc0 dfe4e2 3a2a22 a9bcc0|patches .020 1|wet=1 iris=d0a83a
hyalinobatrachium_iaspidiense|treefrog|9acb5c d9e8c0 3a6a2a 9acb5c|speckle .007 .5|wet=1 iris=d8b43a
boana_punctata|treefrog|8ac24a dfe6c4 b8321f e0d05a|spots .006 .8|wet=1
boana_boans|treefrog|8a6238 d9c9a4 4a3018 a87a48|bands .012 .3|wet=.8
rhinella_marina|toad|7a6040 c8b894 3a2a1a 6a5234|patches .014 .4|scales=.0045
rhinella_margaritifera|toad|8a6038 a88a5c 4a2f18 b08a54|lines .030 .4|scales=.0060
pipa_pipa|toad|5f5140 86765e 2b241b 5f5140|speckle .010 .6|wet=.8
ceratophrys_cornuta|toad|4c8a3a d8c89a 5a2f18 9a7a3c|patches .016 1|wet=.7
leptodactylus_pentadactylus|toad|7a4a2a b8a07c 3a2014 a05a34|bands .013 .5|wet=.9
ameiva_ameiva|lizard|3f8a3a 8fb0a8 1c2a18 7a5a34|pale .013 .7|scales=.0035
uranoscodon_superciliosus|iguana|5a4630 8a7452 2a2015 5a4630|bands .030 .4|scales=.0045
plica_plica|lizard|5a6a3a 9a9468 23281a 7a5a3a|bands .022 .7|scales=.0040
gonatodes_humeralis|gecko|6a6450 948c70 6a2a1a 8a7a3c|spots .011 .7|scales=.0013 iris=8a4a20 from=-.09 zones=.0815,-.122,.0016,.02,c8b060,b;.0665,-.138,.0018,.022,c8b060,b;.074,-.15,.0016,.008,7a3020,b;.0735,-.119,.0018,.01,7a3020,b;.06,-.101,.019,.0078,1c1812,b;.06,-.101,.017,.0034,e0dab4,b
anolis_transversalis|anole|7c8248 c2bd8c 3c3420 8a8a50|bands .038 .75|scales=.0018 iris=2f7fd0 zones=.028,-.12,.026,.05,e0b428,w
thecadactylus_rapicauda|gecko_broad|6c5c46 94866c 33281c 7a6a50|bands .048 .55|scales=.0016 slit=1 iris=8a7c48 from=-.10 zones=.079,-.118,.003,.026,33281c,b;.07,-.172,.0026,.012,33281c,b
tupinambis_teguixin|tegu|b08c2c d8c070 17140e b08c2c|bands .028 1|scales=.0040
dracaena_guianensis|tegu|3f7a34 8a8a4c 1e3a1a b8622a|speckle .02 .5|scales=.0085
crocodilurus_amazonicus|tegu|5a5638 a8a070 26241a 8a6a3a|speckle .02 .7|scales=.0045
iguana_iguana|iguana|5c8440 8fa662 2a3420 a08a4a|bands .055 .55|scales=.0026 horn=6f7d50 skin=c4ccae iris=b8803a parts=flap:20
enyalioides_laticeps|iguana|5f7a3c b0a070 33291a 8a5a3a|patches .02 .5|scales=.0034 horn=5a6236 iris=a8622a
chelonoidis_denticulatus|tortoise|6a5a3a 8a7448 c8962c 6a5a3a|plain|scales=.012 horn=6a4a22
chelonoidis_carbonarius|tortoise|2c2820 4a4030 c23a1c 2c2820|spots .024 1|scales=.012 horn=241d16
podocnemis_unifilis|turtle|4a4a3c 8a8a70 d8b82c 4a4a3c|spots .022 1|scales=.010 horn=332f22
podocnemis_expansa|turtle|5a5a48 a09a7c 2a2a20 5a5a48|plain|scales=.010 horn=4a4630
chelus_fimbriata|turtle|6a4a30 9a6a44 33210f 6a4a30|patches .03 .7|scales=.016 horn=4a3420
platemys_platycephala|turtle|2a221a 4a3a28 c87a2a d8a23a|plain|scales=.008 horn=5a3a1c
erythrolamprus_reginae|snake|5a6a3c d8c44a 1c2012 8a9a5a|speckle .02 .5|scales=.0062
erythrolamprus_aesculapii|snake|c23a24 d8462c 141210 e8dcb8|bands .085 1|scales=.0060
helicops_angulatus|snake|7a6444 c86a4a 33281a 7a6444|saddles .060 1|scales=.0062
bothrops_atrox|viper|7a6a4a c8bc98 2c2417 5a4a30|saddles .085 .9|scales=.0065 slit=1
lachesis_muta|viper|b88a4a dccba0 1c150d b88a4a|saddles .100 1|scales=.0090 slit=1
bothrops_bilineatus|viper|5aa050 d8d470 c86a3a 5aa050|speckle .02 .5|scales=.0060 slit=1
micrurus_surinamensis|coral|b8281a c8402a 0f0d0c b8281a|plain|scales=.0045 iris=2a1a10 zones=0,-.3448,1,.0389,0f0d0c,b;0,-.3684,1,.0047,e8e2c4,b;0,-.3212,1,.0047,e8e2c4,b;0,-.2268,1,.0389,0f0d0c,b;0,-.2504,1,.0047,e8e2c4,b;0,-.2032,1,.0047,e8e2c4,b;0,-.1088,1,.0389,0f0d0c,b;0,-.1324,1,.0047,e8e2c4,b;0,-.0852,1,.0047,e8e2c4,b;0,.0092,1,.0389,0f0d0c,b;0,-.0144,1,.0047,e8e2c4,b;0,.0328,1,.0047,e8e2c4,b;0,.1272,1,.0389,0f0d0c,b;0,.1036,1,.0047,e8e2c4,b;0,.1508,1,.0047,e8e2c4,b;0,.2452,1,.0389,0f0d0c,b;0,.2216,1,.0047,e8e2c4,b;0,.2688,1,.0047,e8e2c4,b;0,.3632,1,.0389,0f0d0c,b;0,.3396,1,.0047,e8e2c4,b;0,.3868,1,.0047,e8e2c4,b
boa_constrictor|boa|9c8058 dccaa4 3c2016 6a3a26|bands .150 1|scales=.0085 slit=1 iris=a08c68 flank=-1 from=-1.10 to=.72 zones=0,-1.21,.0035,.115,3c2016,B;.038,-1.215,.0055,.062,3c2016,b;.04,1.02,.09,.290,dccba6,b;.036,-1.00,.013,.024,3c2016,b;.036,-0.80,.013,.024,3c2016,b;.036,-0.60,.013,.024,3c2016,b;.036,-0.40,.013,.024,3c2016,b;.036,-0.20,.013,.024,3c2016,b;.036,0.00,.013,.024,3c2016,b;.036,0.20,.013,.024,3c2016,b;.036,0.40,.013,.024,3c2016,b;.036,0.60,.013,.024,3c2016,b;0,0.79,.060,0.036,3c2016,B;0,0.79,.050,0.026,8c2f1c,B;0,0.9,.060,0.032,3c2016,B;0,0.9,.050,0.022,8c2f1c,B;0,1.0,.060,0.028,3c2016,B;0,1.0,.050,0.018,8c2f1c,B;0,1.08,.060,0.022,3c2016,B;0,1.08,.050,0.012,8c2f1c,B;0,1.145,.060,0.017,3c2016,B;0,1.145,.050,0.007,8c2f1c,B
corallus_batesii|treeboa|3f9a34 e4d84a f0f0dc 3f9a34|bands .095 .5|scales=.0070 slit=1
corallus_hortulana|treeboa|b8763a d8b070 3a2412 a85a28|saddles .110 .8|scales=.0065 slit=1
epicrates_cenchria|boa|94441e d8c4a4 17100c c06a30|plain|scales=.0085 wet=1 iris=8a5a30 slit=1 ocelli=-.085 from=-1.13 zones=0,-1.21,.0030,.115,17100c,B;.021,-1.20,.0028,.100,17100c,B;.038,-1.21,.0040,.070,17100c,b
eunectes_murinus|anaconda|4c5230 b0a050 10120b b89a3c|plain|scales=.0110 wet=.8 ocelli=.125 zones=.082,-2.335,.0075,.080,b8782c,b;.070,-2.330,.0060,.075,10120b,b
caiman_crocodilus|caiman|69654a d2cba4 2c2a1c 5a563a|bands .070 .6|scales=.0125 slit=1 iris=a0933c wet=.3 rows=1 from=-.13
paleosuchus_palpebrosus|caiman|33291f 7c6a4e 14100c 3f3022|bands .080 .5|scales=.0125 slit=1 iris=7a4a24 rows=1 from=-.15 zones=.090,-.250,.032,.100,4c3224,b;.052,-0.285,.006,.008,2a1c12,b;.052,-0.255,.006,.008,2a1c12,b;.052,-0.225,.006,.008,2a1c12,b;.052,-0.195,.006,.008,2a1c12,b
paleosuchus_trigonatus|caiman|443a2a 94835e 18130d 4c3e2a|bands .064 .65|scales=.0125 slit=1 iris=6a4a20 rows=1 from=-.15 zones=.090,-.250,.032,.100,4c3a28,b;.052,-0.275,.007,.010,2a2016,b;.052,-0.235,.007,.010,2a2016,b;.052,-0.195,.007,.010,2a2016,b
melanosuchus_niger|caiman|1d1e1a b8ae88 c6bc8c 23241f|pale .034 .6|scales=.0125 slit=1 iris=8a6a2a wet=.4 rows=1 from=-.15 zones=.053,-.250,.011,.070,8a866c,b;.054,-0.3,.012,.006,1d1e1a,b;.054,-0.273,.012,.006,1d1e1a,b;.054,-0.246,.012,.006,1d1e1a,b;.054,-0.219,.012,.006,1d1e1a,b;.054,-0.192,.012,.006,1d1e1a,b
thalurania_furcata|hummingbird|1c7040 3a24a8 101218 141c58|plain|wet=.8 skin=22c05c iris=1a100a
anthracothorax_nigricollis|hummingbird|3a7a38 123c46 141212 7a1c3c|plain|wet=.8 skin=0a0c10 iris=1a100a
topaza_pella|topaz|a8182c c22a2a 101010 c8781c|plain|wet=.8
phaethornis_malaris|hermit|4c4a2c 807058 e6dec8 1a1612|plain|wet=.3 skin=c09a60 zones=.0174,-.0235,.0009,.006,c8b088,b;.0106,-.0255,.001,.006,c8b088,b;.0141,-.024,.0021,.0058,1c1814,b;.007,.018,.004,.0045,8a6638,b;.006,0,.012,.0195,2c261c,w
glaucis_hirsutus|hermit|3c4a28 8c5434 e6dec8 1a1612|plain|wet=.4 skin=c8a860 parts=tail1:.35 zones=.0174,-.0235,.0007,.005,a88458,b;.0106,-.0255,.001,.006,c09a68,b;.0141,-.024,.0021,.0055,33281c,b;.001,.028,.02,.0095,9a4a22,w;.006,0,.012,.0195,2c261c,w
chlorostilbon_mellisugus|hummingbird|2a8a34 22b04a 14161c 18306e|plain|wet=.9 skin=1cb88a iris=1a100a
florisuga_mellivora|hummingbird|2a7a34 f0f0ec 141416 f0f0ec|plain|wet=.7 skin=1a3c9c iris=1a100a zones=.0,-.0115,.0050,.0032,f0f0ec,B;.0110,-.0235,.0105,.0105,1a3c9c,b
pithys_albifrons|songbird|5a6068 a8501c e8e8e4 7a3a1c|plain|horn=2a2a2a
phlegopsis_nigromaculata|songbird|6a5a3c 141311 0f0e0c 7a3a1e|spots .016 1|skin=c02a1c
gymnopithys_bicolor|songbird|6a4028 e8e4da 2a1810 6a4028|plain|
lipaugus_vociferans|songbird|6a6e70 9a9ea0 3a3c3e 5a5e60|plain|
myrmothera_campanisona|antpitta|5c4128 e6dfcc 664a2e 664a2e|spots .0075 1|horn=a08c80 skin=5c4634 core=1 zones=.029,-.064,.012,.018,2c2420,h;.0375,-.0335,.0022,.0024,ece6d4,b
lepidothrix_coronata|manakin|131518 1a1c20 0c0c0e 1c4ad0|plain|wet=.5
ara_macao|macaw|c81a14 c81a14 1a3aa8 e8b41c|plain|horn=d8d0bc
ara_ararauna|macaw|1a74c8 e8a81a 1a4a9a 1a74c8|plain|horn=161412
ara_chloropterus|macaw|a81414 a81414 1a4aa0 2a8a4a|plain|horn=d0c8b4
anodorhynchus_hyacinthinus|macaw|1a34b8 1f3cc4 101a4a 1a34b8|plain|horn=161616 skin=e8c81c
amazona_farinosa|parrot|4a9a4a 6ab05a 1c3a6a 3a8a3a|plain|horn=8a8470
pionus_menstruus|parrot|3a8a3a 4a9a4a c22a24 1f4ac0|plain|horn=33302c
brotogeris_cyanoptera|parakeet|4aa034 7ac04a 1a4ac0 1a5ad0|plain|horn=b8a888
deroptyus_accipitrinus|fan_parrot|2f7d32 9c1f28 24489c 94141f|net .017 .8|flank=2 horn=2a2622 iris=d8a424 skin=3a2a20 zones=.0489,-.071,.036,.036,6a4a30,b;.075,-.088,.019,.018,cdbb94,b;-.02,.22,.12,.26,2f7d32,w;.24,0,.09,.3,15181c,W;0,.24,.2,.035,24489c,w
ramphastos_tucanus|toucan|111111 f0ede2 8a1a14 111111|plain|horn=5a1c12 skin=5a9ac0
ramphastos_vitellinus|toucan|101010 e88a1c c0281c 101010|plain|horn=16191c skin=3a7ac0
pteroglossus_beauharnaisii|aracari|1c3a24 e6cc3c 141a14 24482c|plain|horn=5a6450 iris=a03420 zones=.046,-.088,.022,.026,ece4bc,b;.079,-.074,.022,.036,12110f,b;0,.005,.020,.060,a0201a,B;-.036,.000,.050,.015,a8241c,b;.026,.062,.018,.022,a0201a,b;.058,-.089,.008,.009,3c78a8,b;.045,-.15,.04,.056,6a2a1c,h;.041,-.145,.0065,.050,d88a2c,h;.026,-.142,.0115,.052,e8dcb4,h;.036,-.195,.010,.012,e0a040,h
pteroglossus_inscriptus|aracari|24482c e8da58 14140f 1e3e28|plain|horn=56604a iris=a83a20 zones=.052,-.084,.040,.038,12110f,b;.026,.062,.018,.022,a0201a,b;.058,-.089,.009,.011,3c86b0,b;.045,-.15,.04,.056,dcc04c,h;.0675,-.108,.0055,.024,16130f,h;.0635,-.130,.0055,.024,16130f,h;.0565,-.152,.0055,.024,16130f,h;.0475,-.174,.006,.014,16130f,h;.036,-.196,.010,.009,16130f,h;.0400,-.116,.0050,.0020,16130f,h;.0400,-.128,.0045,.0020,16130f,h;.0395,-.140,.0045,.0020,16130f,h;.0390,-.152,.0040,.0018,16130f,h;.0380,-.164,.0040,.0018,16130f,h
selenidera_reinwardtii|aracari|3c6430 14140f 1c2a18 33582c|plain|horn=5c6858 iris=a86a20 zones=.052,-.086,.046,.038,100f0e,b;.050,-.044,.014,.009,e0b428,b;.049,-.064,.0055,.011,e0a828,b;.058,-.089,.009,.011,3c9c8c,b;-.036,.010,.030,.065,14140f,b;-.004,.034,.009,.018,d8a42c,b;-.012,.070,.018,.016,a82418,b;.045,-.15,.04,.056,6a2418,h;.040,-.186,.03,.022,14100e,h;0,.212,.06,.024,6a3018,w
opisthocomus_hoazin|hoatzin|46301f d8b07a dcc496 8a3a1c|lines .012 .5|iris=c01c14 skin=2a7ac8 flank=-1 zones=-.030,.060,.045,.070,5a2616,b
mitu_tuberosum|curassow|10131c 10131c 0a0b10 10131c|plain|iris=2a1408 horn=a01612 zones=-.05,.16,.075,.085,4e2010,b;0,.475,.12,.05,e6e4dc,w
penelope_jacquacu|guan|3a3222 4a2c1a a89e88 2c3024|spots .011 .5|skin=a8241c iris=7a2418 from=-.150 to=-.01 zones=.171,-.176,.01,.018,3c444c,b;.03,.06,.05,.26,37361f,w;-.02,.38,.12,.24,2c281a,w
psophia_crepitans|trumpeter|17171a 2a2430 0c0c0e a8a8a4|plain|wet=.3
tinamus_major|tinamou|6a6040 a8a07c 2c2616 6a4a2a|bands .020 .5|
megaceryle_torquata|kingfisher|5a7a94 a8482a e8e8e4 4a6a84|speckle .012 .3|horn=33302c
chloroceryle_amazona|kingfisher|1f5a40 f0ece0 1c4a34 1f5a40|plain|horn=1c1a18
chloroceryle_inda|kingfisher|1f5236 b8601c 143824 1f5236|speckle .01 .4|horn=1c1a18
chloroceryle_aenea|kingfisher|1f6a40 b8641c e8e4d8 1f6a40|plain|horn=1c1a18
agamia_agami|heron|1c4038 7a2c18 b4c4cc 1c4a40|plain|horn=22282a skin=b8a848 iris=b8581c
eurypyga_helias|sunbittern|6a5840 d8c8a4 1c1610 c8641c|bands .016 .8|iris=b81c18 horn=a8622c
pulsatrix_perspicillata|owl|3a2c20 d8b878 f0ece0 4a3a2a|plain|iris=e0a01c horn=c8bc98
lophostrix_cristata|owl|6a4a30 a88a64 f0ece0 6a4a30|speckle .012 .3|iris=c8781c horn=b8a880
megascops_choliba|owl|6a5a48 b0a48c 2a221a 6a5a48|lines .018 .5|iris=e8c81c horn=8a8474
nyctibius_grandis|potoo|a89c8a d0c8b8 4a4238 8a7c68|speckle .014 .8|iris=2a1c10
sarcoramphus_papa|vulture|e4dcc8 f0ece0 141414 1a1a1a|plain|skin=d86a24 horn=c23a1c iris=e8e8e0
cathartes_melambrotus|vulture|141310 1c1a17 0a0a08 3a3630|plain|skin=d8a83a horn=d8c8ac iris=b01c14
coragyps_atratus|vulture|161616 1c1c1c 0c0c0c 8a8a86|plain|skin=3a3a3c horn=4a4640
harpia_harpyja|eagle|26282c 9a9a96 121416 3c4044|plain|horn=1c1c1c skin=2c2e31 iris=6a5a4a parts=topknot:.6;crest:1.4 zones=-0.075,0,0.085,0.19,c4c4be,b;0,-0.115,0.068,0.058,141518,b;0.118,-0.155,0.054,0.072,70757a,b;-0.052,0.04,0.0032,0.055,2a2c30,b;-0.066,0.04,0.0032,0.055,2a2c30,b;-0.08,0.04,0.0032,0.055,2a2c30,b;-0.094,0.04,0.0032,0.055,2a2c30,b;-0.108,0.04,0.0032,0.055,2a2c30,b;-0.122,0.04,0.0032,0.055,2a2c30,b;-0.136,0.04,0.0032,0.055,2a2c30,b;-0.212,0.07,0.052,0.05,a88428,b;-0.249,0.063,0.013,0.095,a88428,b;-0.015,0.32,0.07,0.02,74777a,w;-0.015,0.4,0.07,0.02,74777a,w;-0.015,0.48,0.07,0.02,74777a,w
morphnus_guianensis|eagle|303236 a8a6a0 1c1e20 4c4e50|plain|horn=1c1c1c skin=2c2e31 iris=8a6a3a parts=topknot:1.2;crest:.45 zones=-0.075,0,0.085,0.19,c8c5ba,b;0,-0.115,0.068,0.058,8a8c8e,b;0.118,-0.155,0.054,0.072,5e6266,b;0.115,-0.193,0.01,0.016,1a1a1c,b;-0.05,-0.075,0.052,0.004,a8937a,b;-0.05,-0.045,0.052,0.004,a8937a,b;-0.05,-0.015,0.052,0.004,a8937a,b;-0.05,0.015,0.052,0.004,a8937a,b;-0.052,0.04,0.003,0.055,a8937a,b;-0.08,0.04,0.003,0.055,a8937a,b;-0.108,0.04,0.003,0.055,a8937a,b;-0.136,0.04,0.003,0.055,a8937a,b;-0.212,0.07,0.052,0.05,a88428,b;-0.249,0.063,0.013,0.095,a88428,b;-0.015,0.31,0.07,0.022,85888a,w;-0.015,0.41,0.07,0.022,85888a,w;-0.015,0.5,0.07,0.022,85888a,w
spizaetus_ornatus|eagle|2a211b b0a898 14100d 42342a|plain|iris=e08a1c horn=24221f skin=8a8440 parts=topknot:1.45;crest:.5 zones=-0.07,0.01,0.088,0.2,d0c8b6,b;-0.2,0.07,0.055,0.05,b8b09e,b;-0.05,-0.09,0.052,0.0045,16120e,b;-0.05,-0.066,0.052,0.0045,16120e,b;-0.05,-0.042,0.052,0.0045,16120e,b;-0.05,-0.018,0.052,0.0045,16120e,b;-0.05,0.006,0.052,0.0045,16120e,b;-0.05,0.045,0.0042,0.058,16120e,b;-0.067,0.045,0.0042,0.058,16120e,b;-0.084,0.045,0.0042,0.058,16120e,b;-0.101,0.045,0.0042,0.058,16120e,b;-0.118,0.045,0.0042,0.058,16120e,b;-0.135,0.045,0.0042,0.058,16120e,b;-0.152,0.045,0.0042,0.058,16120e,b;-0.169,0.045,0.0042,0.058,16120e,b;-0.186,0.045,0.0042,0.058,16120e,b;-0.249,0.063,0.013,0.095,a88428,b;0.07,-0.148,0.066,0.05,7a3a14,b;0.066,-0.18,0.026,0.026,d8d0c0,b;0.078,-0.166,0.008,0.032,14100d,b;0.15,-0.15,0.024,0.06,14100d,b;-0.015,0.32,0.07,0.018,8a8172,w;-0.015,0.4,0.07,0.018,8a8172,w;-0.015,0.48,0.07,0.018,8a8172,w
spizaetus_tyrannus|eagle|141312 1a1816 0c0b0a 24211e|plain|iris=e0a01c horn=1c1c1c skin=3a3a38 parts=topknot:.75;crest:.75 zones=-0.055,0.045,0.0036,0.058,b8b4a8,b;-0.074,0.045,0.0036,0.058,b8b4a8,b;-0.093,0.045,0.0036,0.058,b8b4a8,b;-0.112,0.045,0.0036,0.058,b8b4a8,b;-0.131,0.045,0.0036,0.058,b8b4a8,b;-0.15,0.045,0.0036,0.058,b8b4a8,b;-0.169,0.045,0.0036,0.058,b8b4a8,b;-0.188,0.045,0.0036,0.058,b8b4a8,b;-0.207,0.045,0.0036,0.058,b8b4a8,b;-0.249,0.063,0.013,0.095,a88428,b;0.16,-0.118,0.015,0.032,c8c4b8,w;-0.015,0.33,0.07,0.014,8a8a86,w;-0.015,0.41,0.07,0.014,8a8a86,w;-0.015,0.49,0.07,0.014,8a8a86,w
artibeus_jamaicensis|bat|6a5c50 8c8074 b8ac9c 2e2622|plain|fur=.5 iris=24160e skin=4a3a32 zones=.0045,-.052,.0012,.0105,d8cebe,B
carollia_perspicillata|bat|4c3c32 6e5e52 1c1612 2a221e|plain|fur=.6 iris=1c120c skin=3a2c26 parts=leaf:.8;ear:.95
uroderma_bilobatum|bat|5c4e44 85786a 241c18 33291f|plain|zones=0,0,9,9,33291f,w;.0046,-.0520,.0011,.0085,f0ece0,B;.0040,-.0500,.0011,.0070,f0ece0,b;0,.004,.0009,.034,ece6d8,B
glossophaga_soricina|bat_nectar|66503e 94806c 2a1c14 33271f|plain|skin=3a2c24 zones=0,0,9,9,33271f,w
diclidurus_albus|bat|dedad2 e2ded6 d8c8bc b8a698|plain|fur=.8 iris=1c120c skin=c09a80 parts=leaf:0;ear:.75
vampyrum_spectrum|bat_large|633c24 8e6c4c 24160e 3a2a20|plain|skin=4a3428 zones=0,0,9,9,3a2a20,w;0,.005,.0016,.045,94704e,B
noctilio_leporinus|bat_fisher|8a4f26 b98a58 3a2418 5a4434|plain|skin=6a4e3c zones=0,0,9,9,5a4434,w;0,.002,.0014,.042,e6cfa2,B
desmodus_rotundus|bat|5a4a3e a89c90 1c1612 3a302a|plain|fur=.4 iris=1c120c skin=7a5c50 parts=leaf:0;ear:1.05
diphylla_ecaudata|bat|5e4636 8a7668 1c1612 32271f|plain|fur=.7 iris=2a180e skin=5a443a parts=leaf:0;ear:.7
didelphis_marsupialis|opossum|4a443e c8bca8 1a1614 7a6e60|speckle .02 .5|fur=1.6
metachirus_nudicaudatus|opossum|7a5a3a dccdb0 1f1610 e8dcc0|plain|fur=.7
chironectes_minimus|opossum|a8a49c f0ece4 16140f a8a49c|bands .110 1|fur=.6 wet=.6
marmosa_demerarae|mouse_opossum|8a6a48 d8c4a0 1c130c 8a6a48|plain|fur=1
caluromys_philander|mouse_opossum|a8602c e0cca0 5a2c14 c8b8a0|plain|fur=1.2
proechimys_cuvieri|rat|7a5030 f0ece4 33200f 7a5030|speckle .01 .5|fur=.7
proechimys_simonsi|rat|8a6034 f0ece4 3a2612 8a6034|speckle .01 .4|fur=.7
mesomys_hispidus|rat|6a4c30 c88a50 2a1c10 6a4c30|speckle .008 .7|fur=.9
dactylomys_dactylinus|rat|8a7a5a dcd0b8 5a2c1c 8a7a5a|lines .030 .3|fur=1.2
hylaeamys_megacephalus|rat|6a5440 b8b0a4 2a2018 6a5440|plain|fur=.6
nectomys_rattus|rat|5a4430 a8957c 241a12 5a4430|plain|fur=.8 wet=.6
sylvilagus_brasiliensis|tapeti|7a5a38 e0d4bc 33220f a0683a|speckle .012 .6|fur=1.1
dasyprocta_leporina|agouti|5c4628 9a7a48 24190e 5c4628|speckle .012 .5|fur=.8 zones=.300,.235,.125,.150,82532a,b;.300,.245,.110,.125,a85c24,b;.300,.255,.095,.105,bc6420,b
dasyprocta_fuliginosa|agouti|2e2a25 5a5046 12100d 2e2a25|speckle .012 .4|fur=.8
myoprocta_pratti|acouchi|66602f c0732e 2a2612 66602f|speckle .010 .5|fur=.8 zones=.05,0,.10,.40,a8622c,b;.375,.360,.050,.050,f0ece0,b
cuniculus_paca|paca|6a3c20 ece4d4 f0e8d8 6a3c20|pale .050 1|fur=.5
hydrochoerus_hydrochaeris|capybara|8a5c34 a8804c 3a2414 8a5c34|speckle .03 .4|fur=1.1
dasypus_novemcinctus|armadillo|5a5046 a8967a 2f271e 5a5046|plain|scales=.0065 horn=6a6054 skin=9a8068 zones=.17,-.32,.1,.115,6c6050,b;.02,0,.072,.4,6c6050,b;.08,.33,.14,.0045,3a3128,b;.08,.357,.14,.0045,3a3128,b;.08,.384,.14,.0045,3a3128,b;.08,.411,.14,.0045,3a3128,b;.08,.438,.14,.0045,3a3128,b;.08,.465,.14,.0045,3a3128,b;.08,.492,.14,.0045,3a3128,b;.08,.519,.14,.0045,3a3128,b;.08,.546,.14,.0045,3a3128,b;.08,.573,.14,.0045,3a3128,b;.08,.6,.14,.0045,3a3128,b;.2,-.012,.115,.0017,2a231c,b;.2,.0045,.115,.0017,2a231c,b;.2,.021,.115,.0017,2a231c,b;.2,.0375,.115,.0017,2a231c,b;.2,.054,.115,.0017,2a231c,b;.2,.0705,.115,.0017,2a231c,b;.2,.087,.115,.0017,2a231c,b;.2,.1035,.115,.0017,2a231c,b;.2,.12,.115,.0017,2a231c,b;.2,.1365,.115,.0017,2a231c,b
priodontes_maximus|armadillo_broad|3c352d b8a688 1f1a14 3c352d|plain|scales=.0070 horn=8a7c68 skin=a08a74 zones=.17,-.32,.1,.115,665a4c,b;.02,0,.07,.4,6a5c4a,b;.104,.045,.017,.245,b8a684,b;.2,-.045,.115,.0017,1c1713,b;.2,-.0285,.115,.0017,1c1713,b;.2,-.012,.115,.0017,1c1713,b;.2,.0045,.115,.0017,1c1713,b;.2,.021,.115,.0017,1c1713,b;.2,.0375,.115,.0017,1c1713,b;.2,.054,.115,.0017,1c1713,b;.2,.0705,.115,.0017,1c1713,b;.2,.087,.115,.0017,1c1713,b;.2,.1035,.115,.0017,1c1713,b;.2,.12,.115,.0017,1c1713,b;.2,.1365,.115,.0017,1c1713,b;.2,.153,.115,.0017,1c1713,b
cabassous_unicinctus|armadillo_broad|4c443c a8947c 231f1a 4c443c|plain|scales=.0085 horn=8a7a68 skin=a8887a parts=ear:1.35 zones=.17,-.32,.1,.115,6a5a4c,b;.02,0,.07,.4,74624f,b;.1,.42,.13,.155,8c7466,b;.102,.045,.011,.24,8a7a62,b;.2,-.045,.115,.0017,241d18,b;.2,-.0285,.115,.0017,241d18,b;.2,-.012,.115,.0017,241d18,b;.2,.0045,.115,.0017,241d18,b;.2,.021,.115,.0017,241d18,b;.2,.0375,.115,.0017,241d18,b;.2,.054,.115,.0017,241d18,b;.2,.0705,.115,.0017,241d18,b;.2,.087,.115,.0017,241d18,b;.2,.1035,.115,.0017,241d18,b;.2,.12,.115,.0017,241d18,b;.2,.1365,.115,.0017,241d18,b;.2,.153,.115,.0017,241d18,b
myrmecophaga_tridactyla|giant_anteater|5a5046 3a332c 141210 5a5046|plain|fur=2.2 zones=.28,.78,.32,.38,3a3228,b;.08,.27,.17,.13,1e1a16,b;.08,-.25,.15,.12,a89e88,b;.27,-.37,.105,.105,b0a690,b;.3021,-.316,.0965,.0975,b0a690,b;.3343,-.262,.088,.0901,b0a690,b;.3664,-.208,.0795,.0826,b0a690,b;.3986,-.154,.0711,.0752,b0a690,b;.4307,-.1,.0626,.0677,b0a690,b;.4629,-.046,.0541,.0603,b0a690,b;.495,.008,.0456,.0528,b0a690,b;.27,-.37,.085,.085,141210,b;.2925,-.3322,.0791,.0798,141210,b;.315,-.2944,.0731,.0746,141210,b;.3375,-.2566,.0672,.0693,141210,b;.36,-.2188,.0612,.0641,141210,b;.3825,-.181,.0553,.0589,141210,b;.405,-.1432,.0494,.0537,141210,b;.4275,-.1054,.0434,.0485,141210,b;.45,-.0676,.0375,.0432,141210,b;.4725,-.0298,.0315,.038,141210,b;.495,.008,.0256,.0328,141210,b;.098,-.25,.018,.12,141210,b
tamandua_tetradactyla|tamandua|c8a868 141210 141210 d8c08c|patches .11 .9|fur=1
cyclopes_didactylus|tamandua|c89c50 d8b878 7a5424 d0ac68|plain|fur=1.6
bradypus_variegatus|sloth|7a6a50 a8987c 2a2016 d0c4a8|patches .06 .3|fur=2.4 skin=b8a884
bradypus_tridactylus|sloth|6a6a44 b0a468 2c2817 d8cc84|speckle .04 .7|fur=2.4 skin=b8a884
choloepus_didactylus|sloth|8a6c4c b0956c 4a3420 8a6c4c|plain|fur=2.8
saimiri_sciureus|monkey_small|a8883c f0e8d4 1c1814 c89c34|plain|fur=.8 skin=1c1614
leontocebus_fuscicollis|marmoset|3a2c20 7a3c1c e4dcc8 8a4420|speckle .014 .7|fur=1.2 skin=8a8078
saguinus_imperator|marmoset|6a645c 8a8074 f4f0e8 a8582c|plain|fur=1.2
cebuella_pygmaea|marmoset|a88448 c8a064 3a2814 a88448|bands .03 .3|fur=1.4 skin=a08870
aotus_nigriceps|night_monkey|7a6a58 c8743a 14110e f0ece0|plain|fur=1.3 skin=8a7a6a iris=c8742c
sapajus_apella|capuchin|6a4a2c a07a48 1a130d c0a070|plain|fur=.9 skin=a08068
cebus_albifrons|capuchin|a87c48 dcc49c 5a3c1c ece0c4|plain|fur=.9 skin=c8a088
pithecia_monachus|saki|4a443c 8a7c68 c8c0b0 4a443c|speckle .02 .6|fur=2.6 skin=4a3a34
cacajao_calvus|uakari|b8683a c88450 6a3418 c88450|plain|fur=2.6 skin=c81c14
alouatta_seniculus|howler|c47a2c 7e2610 3a120a c8742c|plain|fur=1.3 skin=2a201c iris=4a2810
ateles_chamek|spider_monkey|17140f 1f1b16 0c0a08 17140f|plain|fur=1.2 skin=5a4034
lagothrix_lagothricha|woolly|766a5a 2e2620 14110e 6a6054|plain|fur=.9 skin=241b17 iris=4a2810
nasua_nasua|coati|74492a b87e44 1e1510 a8764a|plain|fur=1.2 zones=.367,-.364,.0045,.009,b59e80,b;.336,-.362,.0045,.009,b59e80,b;.305,-.36,.014,.05,a8906c,b;.4075,.2997,.024,.045,33231a,b;.4776,.3192,.024,.045,33231a,b;.5481,.3375,.024,.045,33231a,b;.6189,.3545,.024,.045,33231a,b;.69,.3701,.024,.045,33231a,b;.7614,.3841,.024,.045,33231a,b;.8329,.3979,.024,.045,33231a,b;.4425,.3097,.0165,.045,8c6640,b;.5128,.3288,.0165,.045,8c6640,b;.5835,.3462,.0165,.045,8c6640,b;.6544,.3623,.0165,.045,8c6640,b;.7257,.3772,.0165,.045,8c6640,b;.7972,.391,.0165,.045,8c6640,b;0.321,-0.479,0.013,0.013,17110e,b
potos_flavus|kinkajou|94692f cc9c50 4a3018 a87838|plain|fur=1 iris=2e1a0c zones=0,0,.034,.6,5a3c1c,b
mazama_americana|deer|74381e a07850 2a1a12 5e3c2a|plain|fur=.5 horn=6a5642 iris=2a1608 zones=.75,-.45,.13,.13,6e3a22,b;.77,-.48,.09,.09,68402c,b;.815,-.60,.028,.06,4c2c1e,b;0.697,-0.714,0.02,0.02,17110e,b
mazama_nemorivaga|deer|574738 978873 33281e 574738|plain|fur=.5
pecari_tajacu|peccary|4a443c 6a6256 d8ccb0 4a443c|speckle .02 .5|fur=1.6
tayassu_pecari|peccary|3a2c22 4a3a2c ece4d4 3a2c22|speckle .02 .3|fur=1.6
tapirus_terrestris|tapir|4a3a2e 6a5644 1f1812 7a6a58|plain|fur=.4
eira_barbara|tayra|2a1c14 241812 120c08 b8986c|plain|fur=.8
procyon_cancrivorus|raccoon|6a6054 c8a878 16120e a89c88|plain|fur=1 rings=1
atelocynus_microtis|dog|3c342f 4c4136 14110e 40342a|speckle .03 .4|fur=.7
leopardus_wiedii|cat_slim|b88c50 f0e8d8 1c140d c89c60|rosettes .052 1|fur=.9 slit=.6
herpailurus_yagouaroundi|cat_long|5a4a40 6a5a4e 2a211b 7a4c30|speckle .012 .3|fur=.7
leopardus_pardalis|cat|c09050 f2eadc 18110b b07c40|rosettes .060 1|fur=.8 slit=.6 rings=1
puma_concolor|cat_puma|a87848 e8dcc8 3a2616 a87848|plain|fur=.8
panthera_onca|cat_heavy|c88c34 f4ecdc 140e08 c08030|rosettes .074 1|fur=.7
pteronura_brasiliensis|otter|4a2e1c 5a3a26 ecdcb8 4a2e1c|plain|fur=.4 wet=1
lontra_longicaudis|otter|6a4c34 c8b494 3a2818 6a4c34|plain|fur=.4 wet=1
inia_geoffrensis|dolphin|8c706e a07e7a 6a6266 84706f|patches .4 .35|wet=1 skin=967470 zones=0,0.05,0.1,0.85,6a6266,B
sotalia_fluviatilis|tucuxi|6a7680 d8b8b0 3f484f 6a7680|plain|wet=1 skin=6a7680
trichechus_inunguis|manatee|303231 4a4847 8a7a76 303231|plain|wet=1 skin=303231
"""
species = {s["id"]: s for s in json.load(open(ROOT + "/data/species.json"))["species"]}
web = {s["id"]: s for s in json.load(open(ROOT + "/data/food_web.json"))["species"]}
shapes = json.load(open(ROOT + "/data/shapes.json"))
out = {}
for line in T.strip().splitlines():
    c = line.split("|"); sid, shape, cols, pat = c[:4]; ex = c[4] if len(c) > 4 else ""
    assert sid in species, sid; assert shape in shapes, shape; assert sid not in out, sid
    b, y, m, s = cols.split(); p = pat.split()
    d = dict(shape=shape, back=b, belly=y, mark=m, second=s, pattern=P.index(p[0]), size=float(p[1]) if len(p) > 1 else .03, amount=float(p[2]) if len(p) > 2 else 1.)
    for kv in ex.split():
        k, v = kv.split("=")
        d[k] = v if k in ("iris", "skin", "horn", "zones", "parts") else float(v)
    d["scale"] = round((species[sid]["kg"] / shapes[shape]["kg"]) ** (1 / 3) * (1.4 if shape in ("lizard", "gecko", "gecko_broad", "anole", "tegu", "iguana") else {"bird": 1.22, "mammal": 1.22, "reptile": 1.1}.get(web[species[sid]["group"]]["group"], 1)), 4)
    out[sid] = d
missing = [s["id"] for s in species.values() if web[s["group"]]["kind"] == "animal" and s["id"] not in out]
assert not missing, missing
json.dump(out, open(ROOT + "/data/coats.json", "w"), indent=0)
print(len(out), "coats on", len({c["shape"] for c in out.values()}), "body shapes")
odd = [(k, d["scale"]) for k, d in out.items() if not .35 < d["scale"] < 2.6]
print("unusual sizes:", odd)
