# STORY-TO-GAMEPLAY INTEGRATION — GODOT 4.8
Purpose: Translate narrative requirements into implementable game systems. This document is a design specification, not a claim that the systems are already implemented in the project.

## 1. Narrative architecture
Recommended architecture:
- NarrativeState autoload: owns persistent campaign variables and choice history.
- MissionDirector: handles mission activation, objective state, completion, failure and recovery.
- DialogueDirector: selects authored lines based on character availability and narrative state.
- WorldStateDirector: updates settlement appearance, public activity, faction presence and radio content.
- EvidenceLedger: records discovered evidence and whether it is verified/corroborated.
- CharacterState: stores major character presence, trust, injury, survival and availability.
- SaveManager: persists narrative state with a version number and migration support.

Keep story data separate from mission logic. Use data resources or JSON/ConfigFile-compatible files for dialogue, objectives, conditions and rewards.

## 2. Suggested project data layout
res://data/story/characters/
res://data/story/factions/
res://data/story/locations/
res://data/story/missions/main/
res://data/story/missions/side/
res://data/story/dialogue/
res://data/story/evidence/
res://data/story/endings/
res://autoload/narrative_state.gd
res://autoload/mission_director.gd
res://autoload/dialogue_director.gd
res://autoload/world_state_director.gd
res://autoload/save_manager.gd

Use the existing project conventions if equivalent systems already exist. Do not duplicate autoloads or rename existing resources without checking references.

## 3. Narrative variables
Implement the exact variables in 12_PLAYER_CHOICES_AND_CONSEQUENCES.md:
kc_trust, grace_trust, amina_saved, broadcast_live, tariq_trust, leah_trust, civilian_trust, evidence_strength, constitutional_evidence, corporate_evidence, dam_evidence_verified, witness_protection, greenfront_support, loyalty_guard_support, worker_support, civilian_harm, infrastructure_plan_ready, irg_betrayal_exposed, muli_status, grace_ally and public_support.

Each state change should include:
- Stable event ID.
- Source mission or side quest.
- Previous value.
- New value.
- Timestamp within the save.
- Optional journal text key.

Do not infer the final ending from a single trust variable.

## 4. Mission data structure
Every mission resource should define:
- mission_id
- title
- act
- region_id
- start_trigger
- prerequisite_mission_ids
- prerequisite_state_conditions
- objective_list
- completion_conditions
- fail_conditions
- recovery_conditions
- checkpoint_ids
- dialogue_keys
- evidence_rewards
- state_changes
- world_state_changes
- reward_ids
- journal_summary_key

Mission IDs must match 08_MAIN_MISSION_DATABASE.md exactly. Mission resources should be versioned so save migration remains possible if mission logic changes.

## 5. Companion integration — K.C.
K.C. becomes an active companion after M02B_BROKEN_BADGE, subject to mission context and player trust. Recommended companion states: follow, hold, cover, interact, investigate and regroup. Keep AI decisions readable and bounded. K.C. should not teleport into scenes where the player has left her behind without a narrative transition. She may decline optional deployments if trust is low or her own mission context takes priority.

Companion barks need cooldowns, context filters and subtitles. Never play intimate or reconciliatory dialogue when kc_trust is below its threshold.

## 6. Evidence ledger
Evidence categories:
- Samuel's journal.
- Land and survey register.
- MP arms-transfer manifest.
- Engineering maintenance records.
- Aethel-Core lease archive.
- Parliamentary emergency records.
- Protected witness testimony.
- Ecological monitoring data.
- IRG contract amendment.
- Publicly verified broadcast.

Store each evidence item with source, region, mission, verification state and chain-of-custody status. Duplicate copies must not inflate evidence_strength. A source may be damaged, incomplete or disputed; story dialogue should reflect that.

## 7. World-state integration
Use small, authored state variants rather than attempting to simulate an entirely different country for every choice.
Examples:
- Bandari: open or restricted market stalls, active or disrupted ferry service.
- Tembwe: repaired or damaged community water point; returned or displaced households.
- Kirinyaga: Guard checkpoint tone changes according to Grace's stance.
- Lake Kivo: ferry access and Red Dust presence change with Muli's outcome.
- Ndovu: worker notices, clinic support and contractor activity change as evidence becomes public.
- Mawingu: broadcast notices, public conversation and civic gathering state change with public_support.

Do not spawn hundreds of unique NPCs to convey state. Use controlled population presets and ambient dialogue sets.

## 8. Dialogue condition syntax
Use a consistent condition system, such as:
- character_present("amina")
- state("amina_saved") == true
- value("kc_trust") >= 4
- value("civilian_harm") <= 3
- evidence("corporate_lease").verified == true
- mission_completed("M04_SPLIT_FREQUENCY")

Each line should have a stable key, speaker, text, condition, subtitle metadata, voice asset reference and priority. Add fallback lines for every conditional scene.

## 9. Save-game requirements
- Save after major mission completion and irreversible decisions.
- Store choice history, not only final values.
- Use schema_version and migration functions.
- Protect against missing keys by applying documented defaults.
- Keep mission checkpoints separate from global story state.
- Do not allow reloading a checkpoint to duplicate evidence or rewards.
- Test old saves when narrative variables are added.

## 10. Mission-to-system acceptance criteria
A mission is not complete because its title appears in the journal. It must activate, load the right scene, display objectives, respond to player actions, update the evidence and story state, save its outcome, and unlock the correct next step. Test both success and recovery paths.

## 11. Accessibility and player clarity
All critical dialogue must have subtitles. Important documents must be readable at the target resolution. Choices should be presented in clear language. Allow the player to review the consequences already discovered in a journal. Avoid requiring colour alone to distinguish faction, evidence or quest state.

## 12. Performance
Use lightweight data-driven narrative systems. Avoid repeatedly scanning all NPCs or mission resources each frame. Trigger state updates through signals/events and use regional world-state controllers. All systems must be tested against the target hardware profile.
