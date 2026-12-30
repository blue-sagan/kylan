# KYLAN — Wildlife Asset Inventory

**Updated:** 2026-12-29  
**Engine:** Godot 4.8  
**Project:** `C:\KYLAN`  
**Current live-world population:** 15 individuals across 9 species, including four leader-following groups.

## Integrated assets

| Asset | Rig / animation | LOD | Live-world population / placement | Acceptance tier |
|---|---|---|---|---|
| African savannah elephant (`Loxodonta africana`) | 24-bone skeletal rig; 11 clips | 3 explicit skinned meshes | 1 / Savannah | Hero candidate; final world-lighting and performance profile pending |
| African lion (`Panthera leo`) | 24-bone skeletal rig; 11 clips | 3 explicit skinned meshes | 1 / Savannah | Hero candidate; final world-lighting and performance profile pending |
| African giraffe (`Giraffa spp.`) | Node-driven; Idle/Walk/Run; leader-follow | Godot automatic LOD | 2-member herd / Savannah | Secondary wildlife; skeletal re-rig pending |
| Plains zebra (`Equus quagga`) | Node-driven; Idle/Walk/Run; leader-follow | Godot automatic LOD | 4-member herd / Savannah | Secondary wildlife; skeletal re-rig pending |
| African rhinoceros (source does not specify black/white species) | Node-driven; Idle/Walk/Run | Godot automatic LOD | 1 / Savannah | Secondary wildlife; species validation and skeletal re-rig pending |
| Hippopotamus (`Hippopotamus amphibius`) | Node-driven; Idle/Walk/Run; pod-follow | Godot automatic LOD | 2-member pod / Wetland beside lake/river | Secondary wildlife; skeletal re-rig and swimming behaviour pending |
| Dromedary camel (`Camelus dromedarius`) | Node-driven; Idle/Walk/Run; group-follow | Godot automatic LOD | 2-member group / Scrub | Domestic/transport wildlife; skeletal re-rig pending |
| Domestic dog (`Canis familiaris`) | Node-driven; Idle/Walk/Run | Godot automatic LOD | 1 / Kalo City | Settlement animal; skeletal re-rig and interaction behaviours pending |
| Domestic cat (`Felis catus`) | Node-driven; Idle/Walk/Run | Godot automatic LOD | 1 / Kalo City | Settlement animal; skeletal re-rig and interaction behaviours pending |

## Verification

- Godot 4.8 imported the models and textures.
- Asset tests check model nodes, animations, PBR maps, collision and navigation.
- The elephant and lion tests check their 24-bone rigs, 11 clips, three explicit LOD meshes, animation playback and predator/threat responses.
- The seven-model CC BY 4.0 pack test checks Idle/Walk/Run, textured materials, automatic LOD import settings, collision, navigation and threat response.
- The live-world placement test checks biome, terrain elevation, streaming-anchor registration, wetland water adjacency, and domestic animal grouping.
- In-engine previews were rendered using the Godot 4.8 Compatibility renderer on Intel UHD 620.
- CC BY 4.0 attribution and license files are retained under `godot/assets/wildlife/`.
- Full regression suite: `tools/asset_production/run_wildlife_regression_suite.ps1` — 7/7 tests passed.
- Manifest integrity: `tools/asset_production/validate_wildlife_manifests.py` — 9/9 production manifests valid with all referenced source and scene files present.

## Remaining wildlife production

The requested library is not complete. Still outstanding include, among others:

- Large mammals: cheetah, buffalo, black and white rhinoceros variants, wildebeest, antelopes, zebra variants, warthog, bushpig, giraffe variants and other regionally suitable species.
- Predators and smaller mammals: spotted hyena, African wild dog, jackals, serval, caracal, mongoose species, baboon, vervet, colobus, aardvark, porcupine, pangolin, hyrax, bats and bushbaby.
- Birds: ostrich, secretarybird, storks, cranes, fish eagle, vultures, hornbills, guinea fowl, weavers, rollers, kingfishers, pelicans, flamingos and parrots.
- Reptiles and amphibians: Nile crocodile, pythons, mambas, cobras, puff adder, monitor lizards, chameleons, tortoises, terrapins and frogs.
- Aquatic species: native freshwater fish, turtles and otters.
- Farm animals: goats, sheep, cattle, donkeys, chickens, ducks, pigs and horses.

## Outstanding acceptance work

- Full skeletal rigs and species-specific animation for the seven node-driven pack models.
- Richer AI: herds, prides, packs, feeding, drinking, swimming, social behaviour, predator-prey encounters, day/night activity and habitat population controls.
- Visual review under final in-world lighting and weather.
- Performance profiling on the target Intel UHD 620 / 8 GB system.

This inventory deliberately distinguishes integrated, tested assets from assets that still need higher-standard rigging, animation or performance acceptance.
