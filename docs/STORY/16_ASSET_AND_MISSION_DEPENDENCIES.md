# ASSET AND MISSION DEPENDENCIES — GODOT 4.8
This list maps narrative requirements to production assets. It is a planning and acceptance register, not a claim that every asset has already been created.

| Mission ID | Characters / NPCs | Main locations | Vehicles / props | Audio / visual needs |
|---|---|---|---|---|
| M01_BLACKOUT_ATOLL | Jabari, Amina voice, IRG contractors | Kylan Atoll cabin, coastal relay | Small patrol boat, encrypted drive, radio | Coastal ambience, radio static, blackout lighting |
| M01B_BANDARI_CROSSING | Nuru, port workers, civilians | Bandari port, market, bus stop | Civilian trucks, bus, cargo ledger | Port ambience, announcements, market audio |
| M01C_GREEN_FRONT | Leah, Green Front volunteers | Ranger safehouse, coastal road | KWFS register, supply vehicle | Forest-edge ambience, civilian barks |
| M02_CANOPY_FIRE | Leah, Njoroge, Nalia, Red Dust | Tembwe Village, granaries, forest edge | Water containers, village props, emergency supplies | Fire/smoke VFX, forest ambience, rescue barks |
| M02A_ASH_LINE | Nalia, displaced farmers | Wanyaga foothills, boundary markers | Land register, survey stakes, field notebook | Wind, farm ambience, document UI |
| M02B_BROKEN_BADGE | Jabari, K.C., IRG | Kirinyaga checkpoint, MP substation | MP manifest, evidence case, utility vehicles | Radio distress, substation interior, K.C. voice |
| M03_FATHERS_LEDGER | Grace, K.C., Loyalty Guard | Solis Plateau, Wanyaga rail depot | Freight train, survey ledger, archive crates | Rail ambience, rain variant, Grace voice |
| M03A_THE_WITNESS | Records clerk, K.C., Leah | Seasonal workers' settlement | Clerk documents, safe vehicle | Dialogue variants, settlement ambience |
| M03B_STATION_FOUR | Pendo, Leah, Njoroge | Ranger Station 4, forest survey area | Wildlife monitoring drives, field equipment | Wildlife calls, scanning UI, forest weather |
| M04_SPLIT_FREQUENCY | Tariq, K.C., Amina voice, IRG | Mawingu safehouse, Broadcast Hill, Quarry 9 lead | Radio console, recording equipment | Broadcast sequence, choice music, radio UI |
| M04A_MISSING_VOTES | Tariq, Amara, Biko | Mawingu archive and civic district | Parliamentary records, printers, press equipment | City ambience, newsroom audio |
| M04B_DEAD_CURRENT | K.C., fishing families, ferry operator | Lake Kivo, ferry port, wetlands | Boat, shipping logs, damaged equipment | Water ambience, ferry motors, wetland wildlife |
| M04C_BELOW_THE_LEASE | Voss, IRG supervisors, K.C. | Quarry 9 and document archive | Lease archive, contractor records, industrial props | Industrial hum, archive interactions |
| M04D_THE_LAST_TRANSMISSION | Amina, K.C., Dr. Elias | Lake Kivo service site, engineering annex | Engineering records, service vehicle | Engineering room audio, water and power ambience |
| M05A_NDOVU_JUNCTION | Workers, Amara, Amina | Ndovu Junction, worker housing, clinic | Wage records, public notices, transport | Industrial town ambience, worker dialogue |
| M05B_FUEL_FOR_THE_FIRE | Leah, Grace liaison, Dr. Farah | Ndovu–Solis road, clinic route | Supply truck, relief cargo | Vehicle audio, regional radio |
| M05C_SOLDIER_OATH | Grace, K.C., Commander Sefu | Kirinyaga civic hall | Official records, evidence case | Guard hall ambience, conditional dialogue |
| M05D_LANDLORDS_WAR | Vance, workers, Jabari, K.C. | Ndovu Industrial Basin | IRG vehicles, worker transport, contract copy | Industrial crisis VFX, evacuation audio |
| M05E_HEART_OF_THE_BASIN | Amina, Dr. Elias, K.C. | Refinery service district | Engineering consoles, infrastructure records | Power-system ambience, warning lights |
| M05F_CITY_OF_VOICES | Tariq, Amara, public witnesses | Mawingu civic district | Broadcast equipment, press props | Crowd ambience, state radio variants |
| M05G_THE_LAST_HEARING | Karanja, Amara, K.C., Amina, Grace | Mawingu civic hall | Hearing furniture, evidence screens | Cinematic camera set, dialogue, public reaction |
| M05H_LONG_ROAD_HOME | Jabari, K.C., Leah, Grace if allied | Mawingu–dam corridor | 4x4s, civilian vehicles, convoy props | Road ambience, companion conversations |
| M05_DAM_RECKONING | Vance, Karanja, K.C., Amina, Grace if allied | Tana-Kivala Dam, control district | Dam machinery, service vehicles, evidence archive | Turbine hum, water audio, finale score, controlled effects |

## 1. Shared character assets
Required reusable characters: Jabari, K.C., Amina, Karanja, Vance, Grace, Leah, Njoroge, Tariq, Muli, Farah, Voss, Amara, Nuru, Pendo, Elias, Ruth and a modular civilian cast. Each major character requires a consistent head/body model, clothing variants, rig, facial expressions, dialogue identity and LODs.

## 2. Shared location sets
- Coastal cabin and island shore.
- Port market, cargo yard and transport stop.
- Rural village modules and community facilities.
- Forest ranger station and survey clearings.
- Highland market town and MP substation.
- Rail depot, freight yard and archive interior.
- Lake ferry port, fishing village and wetland.
- Capital street modules, ministry exterior, civic hall and newsroom.
- Quarry archive and industrial yard.
- Ndovu worker settlement, refinery service district and warehouse.
- Dam exterior, control-room interior and public service buildings.

## 3. Vehicle families
- Small civilian boat and patrol boat.
- Public buses/minibuses and taxis.
- Civilian hatchbacks, sedans, pickups and vans.
- Ranger utility 4x4s.
- IRG contractor SUVs and pickups.
- Loyalty Guard patrol vehicles.
- Industrial trucks and service vehicles.
Use original fictional designs. Mission requirements must use the appropriate regional fleet rather than spawning the same premium vehicle everywhere.

## 4. Props and interactables
Evidence documents, field journals, radios, recording devices, market props, medical supplies, land records, engineering consoles, survey equipment, cargo manifests, public notices, wildlife monitoring devices, workshop tools, water containers, rail freight props and dam control interfaces.

## 5. Animation and audio
Major characters require idle, walk, run, interaction, conversation and contextual emotional animations. K.C. requires companion-specific locomotion and support states. Civilians require market, transport, clinic, work, evacuation and social loops. Mission audio includes region ambience, faction radio, character voice banks, UI confirmation, vehicle sound, wildlife sound and original music cues.

## 6. Asset acceptance
An asset is complete only when it is imported into Godot, appears at correct scale, uses correct materials, has appropriate collision/rigging, is placed in a real scene and passes a visual check. A filename or Blender preview alone is insufficient.
