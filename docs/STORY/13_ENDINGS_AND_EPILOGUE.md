# KYLAN — ENDINGS AND EPILOGUE
The campaign has four endings. The game must evaluate accumulated state, but the player's final decision on Karanja remains decisive. All standard endings resolve Vance's attempt to seize the Ndovu corridor. Ending variations reflect allies, relationships, evidence and the state of Kivala's communities.

## ENDING A — THE CONSTITUTIONAL DAWN
Classification: Best institutional outcome; not a perfect or effortless victory.
Primary conditions:
- Player chooses to arrest Karanja.
- Evidence is strong and independently corroborated (recommended evidence_strength >= 7).
- amina_saved=true and dam_evidence_verified=true.
- grace_ally=true or loyalty_guard_support >= 3.
- broadcast_live=true or public_support >= 4.
- civilian_harm <= 3.
- corporate_evidence=true.
Outcome:
Karanja is arrested and the emergency decree is suspended through a public constitutional process. A provisional commission, regional representatives and independent auditors review the lease and the dam records. Amina joins the engineering review, insisting that service continuity and public access come before political victory. Grace helps preserve lawful command records. Tariq publishes the verified archive. IRG's contract is terminated and Vance is defeated. Aethel-Core faces legal proceedings rather than disappearing from the story without accountability.

Jabari's epilogue: He returns to the restored ranger network but refuses a national command position. He helps establish a community-led land and wildlife monitoring system.
K.C.: If kc_trust >= 4, she leads a reformed investigations unit and chooses to rebuild a life with Jabari. If trust is lower, she remains in public service but does not resume the relationship.
Amina: Leads an independent engineering audit and works with local technicians.
Kivala: Recovery is difficult, but the country has a credible route back to constitutional rule.

## ENDING B — ASHES OF SOVEREIGNTY
Classification: Pyrrhic liberation.
Primary conditions:
- Player chooses to execute Karanja or rejects all negotiated process.
- IRG is removed from the corridor.
- Institutional and public support are low or civilian_harm is high.
Outcome:
The extraction contract collapses and foreign contractors leave, but the public institutions that should manage the transition are fractured. Local power brokers compete for control. Communities are free from the immediate concession but face shortages, unemployment and sporadic violence. The Green Front protects some districts but cannot replace public services.

Jabari: He remains with the communities and accepts that victory without a plan has a cost.
K.C.: If kc_trust >= 3, she stays as a partner in rebuilding; otherwise she leaves, unwilling to repeat a cycle of informal war.
Amina: If saved, she works to restore essential services; if not saved, her loss becomes a lasting wound and a reminder of the cost of delay.
Kivala: Sovereignty is reclaimed, but the future remains unstable.

## ENDING C — THE NEW DIRECTOR
Classification: Authoritarian compromise.
Primary condition:
- Player accepts Karanja's deal to preserve the extraction framework under local supervision.
Outcome:
Karanja remains in power or appoints a loyal successor. Mawingu receives visible infrastructure investment and the dam network is stabilized, but the 99-year concession remains and displaced communities have limited recourse. Karanja calls this pragmatic modernization. The player understands that the crisis has been contained by preserving its central injustice.

Jabari: Receives a formal security or land-monitoring role but becomes a symbol used by the new administration.
K.C.: Refuses to serve the new order. She leaves Jabari a note explaining that she cannot help legitimize a bargain built on concealed evidence.
Amina: If saved, she refuses to endorse the lease and may leave the official engineering service.
Kivala: Lights return and business resumes, but public accountability is postponed.

## ENDING D — THE SILENT TIDE
Classification: Secret early-abandonment ending.
Trigger:
During M01_BLACKOUT_ATOLL, the player discovers the optional escape route and chooses to leave Kivala before completing the mainland commitment.
Outcome:
Jabari escapes offshore. He is alive, but Amina remains missing, the evidence is lost or fragmented and the Blackout becomes the official history. A final radio montage shows how each region experiences the emergency. This ending is short and clearly framed as an early-exit outcome, not the completion of the main campaign.
Purpose:
It acknowledges that leaving is a choice with consequences and rewards exploration, while making clear that it is not the full story's resolution.

## Epilogue variation matrix
- Amina saved: she appears in the final civic or engineering scene. If not saved, the story acknowledges her fate with restraint and gives her prior work continuing narrative importance.
- Broadcast live: Radio Kivala Free becomes a national archive and public forum. If not live, the closing montage shows local and regional information networks rebuilding.
- Grace ally: lawful Guard units help protect the transition. If not, the Guard fragments and requires external oversight.
- K.C. trust: determines renewed partnership, professional alliance or separation.
- Leah trust: determines whether the Green Front becomes a community conservation network or a more defensive local movement.
- Muli status: determines whether Lake Kivo becomes safer, remains fragmented or continues to face organized smuggling.
- Civilian harm: changes the tone of memorials, public trust and the difficulty of recovery.

## Ending implementation safeguards
- The final choice must be explicit and supported by context.
- Do not trigger the secret ending accidentally.
- Do not imply that one person's death automatically solves systemic problems.
- Do not remove characters from the epilogue if their fate was not established.
- Keep all ending requirements centralized in the narrative state controller and referenced from mission IDs.
