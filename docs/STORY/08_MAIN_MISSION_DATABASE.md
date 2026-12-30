# KYLAN — MAIN MISSION DATABASE
This database is the authoritative mission list for the expanded five-act campaign. Mission IDs must remain stable for Godot resources, save files, quest logs, voice assets and analytics. Existing IDs M01_BLACKOUT_ATOLL, M02_CANOPY_FIRE, M02B_BROKEN_BADGE, M03_FATHERS_LEDGER, M04_SPLIT_FREQUENCY and M05_DAM_RECKONING are preserved.

## ACT I — THE SILENT TIDE

### M01_BLACKOUT_ATOLL — "Dead Signal"
Region: Kylan Atoll, Mvua Coast.
Characters: Jabari, Amina (radio), IRG contractors.
Story: An interrupted call from Amina leads Jabari to the seized coastal relay. He recovers a partial encrypted file and learns the blackout was coordinated.
Objectives: Reach the relay area; restore enough local power to retrieve the stored message; recover Amina's encrypted fragment; escape the atoll and reach the mainland.
Gameplay: Exploration, basic movement, observation, introductory stealth/combat option, boat handling and first-person interactions.
Outcome: Mainland map and Green Front lead become available. Set evidence_strength to 1.

### M01B_BANDARI_CROSSING — "No Safe Harbor"
Region: Bandari, Mvua Coast.
Characters: Jabari, Nuru Bakari, port workers, civilians, emergency officials.
Story: Port restrictions strand families and interrupt food deliveries. Nuru can trace a cargo record linked to the relay seizure.
Objectives: Find Nuru; help a group of stranded civilians reach a safe district; recover a port ledger copy; identify the cargo contractor.
Gameplay: Social exploration, driving/transport, light investigation and optional confrontation.
Outcome: Set civilian_trust based on rescue choice; reveal the Green Front contact.

### M01C_GREEN_FRONT — "The Green Line"
Region: Bandari outskirts and Ranger Station approach.
Characters: Jabari, Leah Wambui, Green Front volunteers.
Story: Leah refuses to expose her network for Jabari until he proves that he will protect residents rather than use them as cover.
Objectives: Locate the missing KWFS register; help relocate displaced households; bring the register to Leah.
Gameplay: Tracking, navigation, dialogue, rescue and optional wildlife observation.
Outcome: Set leah_trust and unlock the Kivu-Nyika sector.

## ACT II — ASHES IN THE CANOPY

### M02_CANOPY_FIRE — "Roots & Smoke"
Region: Tembwe Village, Kivu-Nyika Forest.
Characters: Jabari, Leah, Elder Njoroge, Nalia Tembwe, Red Dust members.
Story: A fire threatens village food stores and forest-edge homes. Residents report that the emergency evacuation map was altered before the fire.
Objectives: Help residents reach safety; preserve the village records; identify the group that paid for the relocation notices.
Gameplay: Environmental rescue, navigation, dialogue, optional combat and fire-response interactions.
Outcome: Green Front trust rises if community records and residents are protected.

### M02A_ASH_LINE — "Smoke on the Ridge"
Region: Tembwe boundary and Wanyaga foothills.
Characters: Jabari, Nalia, Leah, displaced farmers.
Story: Community land records do not match the official mining survey. The player traces how the discrepancy was introduced.
Objectives: Find the original land register; interview two affected households; recover a copy of the revised survey.
Gameplay: Investigation, traversal, environmental storytelling and optional negotiation.
Outcome: Evidence strength rises; unlock land-rights testimony for the Civic Press.

### M02B_BROKEN_BADGE — "Chain of Custody"
Region: Kirinyaga Town, abandoned MP substation.
Characters: Jabari, K.C., IRG contractors.
Story: Jabari recognizes K.C.'s voice on an encrypted distress call. Their reunion is tense and interrupted by an attempt to destroy the MP arms-transfer record.
Objectives: Reach the substation; help K.C. preserve the manifest; leave with the original or a verified copy.
Gameplay: Investigation, companion introduction, stealth/combat choice and contextual partner interactions.
Outcome: K.C. becomes a mission contact and optional companion. Set kc_trust from dialogue and player conduct; Grace backchannel becomes possible.

### M03_FATHERS_LEDGER — "Ghost of 2021"
Region: Solis Plateau and Wanyaga Rail Depot.
Characters: Jabari, K.C., Colonel Grace Oduor, Loyalty Guard officers.
Story: Samuel's field journal is believed to be stored with a rail survey ledger. K.C. identifies a discrepancy in the transfer record.
Objectives: Locate the correct archive; recover Samuel's journal; decide how to treat detained officers who were following orders.
Gameplay: Investigation, rail-yard traversal, dialogue choice and optional non-lethal resolution.
Outcome: Set grace_trust and kc_trust. Reveal that Samuel documented illegal sampling in 2021.

### M03A_THE_WITNESS — "A Name in the Dust"
Region: Wanyaga Highlands, seasonal workers' settlement.
Characters: Jabari, K.C., former records clerk, Leah.
Story: A clerk can identify the official who altered Samuel's case file, but fears becoming the next scapegoat.
Objectives: Find the clerk; establish credibility; protect the testimony; preserve a second copy with legal aid.
Gameplay: Search, dialogue, escort and evidence handling.
Outcome: Increase evidence_strength and witness_protection. If mishandled, the clerk withdraws and evidence remains corroborative rather than direct.

### M03B_STATION_FOUR — "Old Growth"
Region: Ranger Station 4, Kivu-Nyika.
Characters: Jabari, Leah, Pendo Akinyi, Elder Njoroge.
Story: Ecological monitoring data reveals that new access routes have fractured wildlife corridors and threaten water sources.
Objectives: Recover monitoring drives; compare them with community land records; decide whether to publish immediately or wait for corroboration.
Gameplay: Wildlife observation, exploration, scanning/collection and dialogue.
Outcome: Add ecological evidence to evidence_strength; adjust leah_trust and tariq_trust.

## ACT III — SIGNALS IN THE STATIC

### M04_SPLIT_FREQUENCY — "The Hard Choice"
Region: Mawingu safehouse, Broadcast Hill and Quarry 9 lead.
Characters: Jabari, K.C., Tariq, Amina (remote), IRG.
Story: Tariq can broadcast a verified portion of the evidence, but Amina's transfer is imminent. The player decides which need comes first.
Objectives: Choose the immediate priority; complete the selected objective; protect the evidence chain.
Gameplay: Branching mission, time pressure used for narrative urgency rather than punitive precision, radio/communications interactions.
Outcome A: Rescue Amina first; set amina_saved=true and broadcast_live=false initially. Tariq's network requires a later rebuild.
Outcome B: Protect the broadcast first; set broadcast_live=true and amina_location="moved"; unlock M04D for Amina's later recovery.
Failure protection: If the selected objective fails, provide a recovery lead rather than ending the campaign.

### M04A_MISSING_VOTES — "Paper Republic"
Region: Mawingu Capital District.
Characters: Jabari, Tariq, Amara Dube, Biko Matenje.
Story: Altered parliamentary records reveal that the Emergency Council exceeded its lawful mandate.
Objectives: Recover independent records; protect the clerk who copied them; deliver verified copies to Amara.
Gameplay: Urban exploration, social stealth, document collection and dialogue.
Outcome: Increase constitutional_evidence and civic_trust.

### M04B_DEAD_CURRENT — "Dead Current"
Region: Lake Kivo Rift and Kivo Ferry Port.
Characters: Jabari, K.C., Nuru's contact, fishing families.
Story: Shipping and power logs show that contractor-controlled communications were used to conceal the movement of equipment during the blackout.
Objectives: Trace the shipping record; recover a damaged equipment log; help restore a civilian ferry service.
Gameplay: Boat travel, environmental exploration, investigation and rescue.
Outcome: Increase evidence_strength and civilian_trust.

### M04C_BELOW_THE_LEASE — "Below the Lease"
Region: Quarry 9, Ndovu Industrial Basin.
Characters: Jabari, K.C., Helena Voss, IRG supervisors.
Story: The original extraction lease reveals disputed land boundaries, unusual indemnity clauses and a corporate warning that was withheld from the public.
Objectives: Find the lease archive; verify the contract chain; secure copies for legal aid and the press.
Gameplay: Multi-route infiltration or negotiated access, document verification and environmental navigation.
Outcome: Set corporate_evidence=true and expose the conflict between Voss, Karanja and Vance.

### M04D_THE_LAST_TRANSMISSION — "Voice Under Water"
Region: Lake Kivo service site and Tana-Kivala engineering annex.
Characters: Jabari, Amina, K.C., Dr. Elias Mbeki.
Story: If Amina was moved after M04, this mission follows the remaining record trail and secures her testimony. If she was already rescued, she leads the team through verification of dam records and a safe handover to independent engineers.
Objectives: Locate Amina or her verified engineering archive; preserve the dam evidence; agree on safeguards for essential services.
Gameplay: Investigation, environmental traversal, rescue or engineering puzzle interactions.
Outcome: Set amina_saved if rescue succeeds; set dam_evidence_verified=true.

## ACT IV — FRACTURE

### M05A_NDOVU_JUNCTION — "The Cost of Steel"
Region: Ndovu Junction.
Characters: Jabari, Amina if available, worker representatives, Amara.
Story: Worker families face displacement and service loss. Their testimony proves the lease has human consequences beyond the forest.
Objectives: Document affected households; help a clinic and worker committee; secure wage and relocation records.
Gameplay: Community tasks, dialogue, exploration and optional conflict avoidance.
Outcome: Increase civilian_trust and worker_support.

### M05B_FUEL_FOR_THE_FIRE — "Fuel for the Fire"
Region: Ndovu–Solis road corridor.
Characters: Jabari, Leah, Grace's liaison, Dr. Farah.
Story: A supply convoy can support Green Front relief or a Loyalty Guard unit protecting a clinic route. The choice reveals the player's priorities.
Objectives: Secure the supply manifest; choose a recipient; protect the delivery and record its public impact.
Gameplay: Driving, escort, optional confrontation and branch-specific follow-up.
Outcome: Increase greenfront_support or loyalty_guard_support; update faction_balance.

### M05C_SOLDIER_OATH — "A Soldier's Oath"
Region: Kirinyaga Town, Loyalty Guard civic hall.
Characters: Jabari, K.C., Grace, Commander Sefu.
Story: K.C. asks Grace to review the orders that tied the Guard to IRG. Grace demands that the player provide complete evidence and protect the officers who may testify.
Objectives: Present verified records; decide whether to support Grace's lawful inquiry; prevent retaliation against witnesses.
Gameplay: Dialogue, evidence presentation, protection mission and optional non-lethal resolution.
Outcome: Grace may become an ally if grace_trust and civilian_trust meet thresholds.

### M05D_LANDLORDS_WAR — "The Landlord's War"
Region: Ndovu Industrial Basin.
Characters: Jabari, Vance, Amina if available, workers.
Story: Vance breaks with Karanja and announces that IRG will maintain control regardless of the political outcome.
Objectives: Help residents reach a safe area; obtain a copy of IRG's contract amendment; keep the workers' testimony intact.
Gameplay: Large-scale mission flow, driving, rescue and combat/avoidance alternatives.
Outcome: Set irg_betrayal_exposed=true; Vance becomes the principal final-act threat.

### M05E_HEART_OF_THE_BASIN — "Heart of the Basin"
Region: Ndovu refinery and services district.
Characters: Jabari, Amina, K.C., Dr. Elias, Vance's representatives.
Story: A shutdown threatens essential power and water services. Amina and Elias explain why the final confrontation must protect the dam network rather than simply destroy industrial infrastructure.
Objectives: Preserve critical records; support an engineering continuity plan; prevent avoidable harm to residents.
Gameplay: Environmental puzzles, engineering interactions, rescue and optional confrontation.
Outcome: Set infrastructure_plan_ready and improve the final mission's non-destructive options.

## ACT V — DAWN OVER KIVALA

### M05F_CITY_OF_VOICES — "City of Voices"
Region: Mawingu Capital District.
Characters: Jabari, Tariq, Amara, K.C., Amina if saved, Grace if allied.
Story: The coalition prepares public testimony. State broadcasts attempt to portray the coalition as another faction seeking power.
Objectives: Verify witness statements; protect the civic gathering; make the evidence available through more than one channel.
Gameplay: Urban traversal, dialogue, crowd state and public communication.
Outcome: Set public_support based on evidence and prior choices.

### M05G_THE_LAST_HEARING — "The Last Hearing"
Region: Mawingu civic hall.
Characters: Karanja, Jabari, Amara, Tariq, K.C., Grace, Amina if available.
Story: A provisional hearing tests whether the evidence can withstand challenge. Karanja offers a deal and argues that the alternative is national collapse.
Objectives: Present the strongest available evidence; respond to Karanja's claims; decide whether to accept a negotiated process or continue to the dam.
Gameplay: Dialogue, evidence selection and character-state checks.
Outcome: Set ending_branch only after all final choices; unlock public arrest route if evidence and support are sufficient.

### M05H_LONG_ROAD_HOME — "The Long Road Home"
Region: Mawingu to Tana-Kivala Dam corridor.
Characters: Jabari, K.C., Leah, Grace if allied, community representatives.
Story: The coalition travels toward the dam while settlements decide whether to help. The player can make a final effort to repair a relationship or complete a community request.
Objectives: Secure community passage; confirm who will join the final operation; protect the final evidence copies.
Gameplay: Driving, open-world traversal, optional side activity and companion conversation.
Outcome: Determine final allies and epilogue details.

### M05_DAM_RECKONING — "High Water"
Region: Tana-Kivala Dam and connected control district.
Characters: Jabari, K.C., Vance, Karanja, Amina if saved, Grace if allied.
Story: The final confrontation takes place while the dam network is unstable and essential services are at risk. Jabari must prevent further damage, resolve Vance's takeover and decide Karanja's fate.
Objectives: Reach the engineering control objective; work with available allies to stabilize essential services; confront Vance; resolve the political decision with Karanja.
Gameplay: Final multi-stage mission, vehicle approach, exploration, combat/avoidance, engineering interactions, dialogue and ending decision.
Outcome: Trigger one of the four endings in 13_ENDINGS_AND_EPILOGUE.md. Vance is defeated in all standard campaign endings. The exact fate of Karanja depends on the player's decision.

## Mission implementation rules
- Use stable mission IDs exactly as written.
- Every mission needs a start trigger, objective state, completion state, fail/recovery state, save checkpoint and journal entry.
- Mission failure must not corrupt the save or make the campaign impossible to finish.
- Branches must be recoverable where possible and must explain consequences to the player.
- Do not use arbitrary hidden timers for major character survival without clear narrative communication.
- Dialogue and objectives must reflect state variables; do not play lines for a character who is absent or dead.
- Mission designers must create a separate implementation specification before scripting each mission.
