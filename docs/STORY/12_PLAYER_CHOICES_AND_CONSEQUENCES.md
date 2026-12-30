# PLAYER CHOICES AND CONSEQUENCES REGISTER
This document defines the narrative state model. Variables must persist across saves and must not be silently reset by mission reloads.

## 1. Core state variables
| Variable | Type | Initial value | Meaning |
|---|---|---:|---|
| kc_trust | integer 0-5 | 1 | K.C.'s trust in Jabari; rises through honesty, respect and shared decisions |
| grace_trust | integer 0-5 | 0 | Grace's confidence that Jabari will protect people and lawful process |
| amina_saved | boolean | false | Amina has been safely recovered |
| broadcast_live | boolean | false | Tariq has broadcast verified evidence nationwide |
| tariq_trust | integer 0-5 | 1 | Tariq's confidence in the evidence and source protection |
| leah_trust | integer 0-5 | 1 | Leah's confidence in Jabari's commitment to communities |
| civilian_trust | integer 0-5 | 1 | Broad civilian confidence, increased by protection and service restoration |
| evidence_strength | integer 0-10 | 1 | Number and quality of independently corroborated evidence categories |
| constitutional_evidence | boolean | false | Verified records showing abuse of emergency powers |
| corporate_evidence | boolean | false | Verified Aethel-Core lease and indemnity records |
| dam_evidence_verified | boolean | false | Independent engineering verification of dam records |
| witness_protection | boolean | false | Clerk testimony has been safely preserved |
| greenfront_support | integer 0-5 | 1 | Green Front willingness to provide help |
| loyalty_guard_support | integer 0-5 | 0 | Loyalty Guard support for lawful transition |
| worker_support | integer 0-5 | 0 | Ndovu workers' willingness to support the coalition |
| civilian_harm | integer 0-10 | 0 | Accumulated avoidable harm from player choices and mission failures |
| infrastructure_plan_ready | boolean | false | Engineers have a credible continuity plan for the dam and services |
| irg_betrayal_exposed | boolean | false | Vance's contract breach is documented publicly |
| muli_status | enum | hostile / exposed / detained / negotiated / killed | Red Dust outcome |
| grace_ally | boolean | false | Grace joins the lawful coalition |
| public_support | integer 0-5 | 0 | Public readiness to support a constitutional transition |

## 2. Major choices

### CH_01 — M03_FATHERS_LEDGER: detained officers
Option A: Protect and spare detained Loyalty Guard officers, preserving testimony.
Option B: Abandon or harm them to prioritize immediate escape.
State: grace_trust and kc_trust.
Consequence: Determines whether Grace believes a lawful transition is possible.

### CH_02 — M04_SPLIT_FREQUENCY: Amina or the broadcast
Option A: Prioritize Amina's rescue. Set amina_saved=true when successful; broadcast_live remains false until Tariq rebuilds the network.
Option B: Prioritize Tariq's broadcast. Set broadcast_live=true if the evidence is verified; Amina is moved and M04D becomes her recovery/verification mission.
Consequence: Changes public awareness, Amina's situation, available testimony and final coalition. A missed recovery opportunity may lead to Amina's death, but the player receives clear warning and a recovery path.

### CH_03 — M05B_FUEL_FOR_THE_FIRE: supply recipient
Option A: Support Green Front relief and community transport.
Option B: Support the Loyalty Guard unit protecting a clinic and civilian route.
State: greenfront_support or loyalty_guard_support.
Consequence: Changes services, contacts and final allies. Neither choice is described as universally correct.

### CH_04 — M02B / M03: K.C.'s protocol
Option A: Respect K.C.'s evidence-handling process and consult her before acting.
Option B: Ignore her plan and take unilateral action.
State: kc_trust.
Consequence: Changes companion availability, dialogue and relationship epilogue. K.C. remains competent and independent in either case.

### CH_05 — M05C_SOLDIER_OATH: Grace's inquiry
Option A: Give Grace the complete evidence and protect her witnesses.
Option B: Reject the inquiry and force a public confrontation.
State: grace_trust, loyalty_guard_support and civilian_trust.
Consequence: Determines whether Grace becomes an ally or remains an opponent.

### CH_06 — Muli's outcome
Option A: Expose and detain Muli with corroborating records.
Option B: Accept a negotiated surrender under strict conditions protecting victims and dismantling extortion.
Option C: Muli is killed during a confrontation.
State: muli_status = exposed, detained, negotiated or killed as appropriate.
Consequence: Changes Lake Kivo patrols and whether Red Dust splinters or remains hostile.

### CH_07 — Publish now or verify further
Option A: Publish early with incomplete corroboration.
Option B: Wait for engineering and land-record verification.
State: tariq_trust, evidence_strength and broadcast timing.
Consequence: Early publication creates faster public pressure but gives the Council room to challenge details. Delayed publication improves credibility but increases risk to sources.

### CH_08 — Final decision on Karanja
Option A: Arrest Karanja and submit evidence to a public constitutional process.
Option B: Execute Karanja.
Option C: Accept Karanja's offer to preserve the extraction deal under local supervision.
State: ending_branch.
Consequence: Determines the main ending.

## 3. Relationship thresholds
- kc_trust 0-1: professional cooperation only; no romantic reconciliation.
- kc_trust 2-3: guarded trust; K.C. remains available for key missions but asks for proof before personal commitment.
- kc_trust 4-5: renewed partnership is possible; K.C. can join the final coalition and remain with Jabari in the best ending.
- grace_trust 0-1: Grace follows command and opposes the coalition.
- grace_trust 2-3: Grace opens limited communication but does not openly defect.
- grace_trust 4-5 plus protected evidence: Grace can become an ally.
- leah_trust 4-5: Green Front provides broad support and community restoration.

## 4. Evidence model
Evidence must come from independent categories:
1. Samuel's 2021 field journal.
2. Altered land and survey records.
3. MP arms-transfer manifest.
4. Engineering maintenance records.
5. Aethel-Core lease archive.
6. Emergency Council parliamentary records.
7. Protected witness testimony.
8. Ecological monitoring data.
9. IRG contract amendment and breach.
10. Publicly verified broadcast.

Collecting multiple copies of the same document does not inflate evidence_strength. The legal process requires corroboration from distinct sources.

## 5. Save and implementation rules
Persist all state in the narrative save resource. Use stable keys and versioned migration. Record choice history as events as well as current totals, so the game can explain why a character reacted a certain way. Do not store sensitive player data; this is fictional game state only.

## 6. Player communication
Before irreversible choices, communicate the stakes through dialogue and context. Do not reveal every consequence, but do not hide a character's imminent danger behind an untelegraphed timer. Allow players to review important decisions in a journal.
