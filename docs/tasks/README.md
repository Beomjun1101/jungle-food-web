# Instructions for the roles in TEAM.md

Rules for all are in [AGENTS.md](../../AGENTS.md). What is finished is in [STATUS.md](../STATUS.md).
`NN.md` here lists, for each role still open, its species (id : what draws it) and the shapes it owns.

## Species roles (22-30, and part of 33)
1. Draw your ten species with `tools/dev/sheet.sh` and list what is wrong with each compared with the real animal: outline and
   proportions, colours and where they sit, pattern and its scale, special marks, length and weight.
2. Mend the most visible faults first. `body:` species: coat row in `tools/build_coats.py`, shape in `tools/animal_plans.py`.
   `tiny:` species: the KINDS row and the builders in `actors/tiny_shapes.gd`. New builder options must leave all others unchanged.
   Change only shapes you own. At most one new shape for each role, and only if a species has the wrong body.
   Bodies stay whole from every side: no gaps, no overlapping flat faces, eyes on the head, feet on the ground.
3. Check the text in `tools/build_species.py` and the Korean line in `tools/korean/species.txt`: names, Latin, weight, hours, place. Mend errors only.
4. Draw again and compare. Then `check_scripts` and the suites `bodies small`.
5. Report what was wrong, what changed, what was checked and how, and what stays imperfect. A fault you could not reproduce is a suspicion.

Do not touch behaviour, ecology or the rows of other species. "Nothing to mend" is a fine answer when it is true.
