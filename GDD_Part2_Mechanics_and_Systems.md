# TRUSTWORTHY — GAME DESIGN DOCUMENT
## PART 2: COMPLETE MECHANICS AND SYSTEMS DESIGN
**Version:** 1.0.0  
**Engine Target:** Godot 4 (2.5D / C# & GDScript Hybrid)  
**Lead Systems Designer:** Antigravity Systems Architecture Group  
**Document Scope:** Full Technical and Systems Specifications for Core Gameplay, Physics, Oath Engine, Persistence, and AI

---

# TABLE OF CONTENTS
1. [Movement System (Second-to-Second Feel)](#1-movement-system-second-to-second-feel)
2. [Oath Physics — Complete System Specification](#2-oath-physics--complete-system-specification)
3. [Ink of Binding — Resource Economy](#3-ink-of-binding--resource-economy)
4. [The Trust Ledger & Grudge Map — Persistence System](#4-the-trust-ledger--grudge-map--persistence-system)
5. [The Integrity System](#5-the-integrity-system)
6. [The Auditor — Mechanical Specification](#6-the-auditor--mechanical-specification)
7. [The Living Hazard System — AI Design](#7-the-living-hazard-system--ai-design)
8. [Clerk NPC System](#8-clerk-npc-system)
9. [District System](#9-district-system)
10. [Innovative Systems — Five Foundational Breakthrough Mechanics](#10-innovative-systems--five-foundational-breakthrough-mechanics)

---

# 1. MOVEMENT SYSTEM (SECOND-TO-SECOND FEEL)

### 1.1 Design Philosophy: The Weight of Office
In *TRUSTWORTHY*, movement is not an exercise in frictionless empowerment or twitch acrobatics; it is an expression of mortal vulnerability, physical commitment, and bureaucratic weight. The protagonist, **Vera Vane**, is not an agile ninja or an aerial sprite. She is a municipal official carrying heavy physical apparatus: a solid brass Notary Needle, leather-bound registers, an ink reservoir harness, and an oilcloth mantle stiffened with dried resin and city dust.

Every action in the movement suite is tuned to establish:
- **Kinetic Deliberation:** Once committed to an aerial arc, Vera cannot trivially reverse vector momentum. Jumps are calculated risks.
- **Physical Friction:** Vera interacts with cold cast iron, splintered parquet, slick oil, and wet tile. Her boots scrape, her knees slide, and her hands search for desperate purchase.
- **Grounded Horror:** Lethality is instant upon high-velocity impact with feral surfaces. Speed must be earned through contractual negotiation with hazards rather than raw superhuman athletic prowess.

---

### 1.2 Quantitative Movement Parameters
All units are specified in Godot 4 physics engine units (`px` = pixels, with the project baseline established at `32 pixels = 1.0 meter`; physics tick rate: `60 Hz`). The player character uses a `CharacterBody2D` configured within a 2.5D visual pipeline (3D orthographic perspective mesh with strict 2D collision projection).

| Parameter | Value | Engine Equivalent | Design Justification |
| :--- | :--- | :--- | :--- |
| **Collision Dimensions** | 20 px wide × 48 px high | `Vector2(20, 48)` | Narrow enough for tight gap transit; tall enough to maintain humanoid silhouette vulnerability. |
| **Base Run Velocity ($V_{run}$)** | 240 px/s | 7.50 m/s | Fast enough to cross room sectors briskly, but slow enough that feral hazards outpace her if unaddressed. |
| **Run Acceleration ($A_{run}$)** | 1,800 px/s² | $t_{max} \approx 0.133\text{ s}$ | Snappy initial step without feeling instant/floaty; gives boots a tactile bite on floorboards. |
| **Ground Friction ($D_{ground}$)** | 2,200 px/s² | Stopping dist $\approx 13.1\text{ px}$ | Extremely brief slide on stop ($\approx 0.11\text{ s}$); prevents loose "ice physics" while avoiding rigid grid stops. |
| **Air Acceleration ($A_{air}$)** | 900 px/s² | 50% of ground accel | Aerial directional corrections are limited; rewards planning trajectory before jumping. |
| **Air Drag ($D_{air}$)** | 400 px/s² | Passive decay | Minimal air resistance to preserve ballistic jump arcs. |
| **Max Jump Height ($H_{max}$)** | 96 px (3.0 tiles) | Vertical clearance | Reached by holding jump button for full duration ($0.26\text{ s}$). |
| **Min Jump Height ($H_{min}$)** | 32 px (1.0 tile) | Vertical tap | Quick hop to clear low floor-spikes and debris without hitting low ceilings. |
| **Jump Initial Velocity ($V_{jump}$)** | -430 px/s | Instant impulse | Crisp vertical snap off the ground. |
| **Upward Gravity ($G_{up}$)** | 980 px/s² | Standard fall | Active while jump input is held and $V_y < 0$. |
| **Downward Gravity ($G_{down}$)** | 1,600 px/s² | Snappy descent | Multiplied by 1.63x when falling, preventing the "moon gravity" feel common in indie platformers. |
| **Terminal Velocity ($V_{term}$)** | 820 px/s | Hard clamp | Reached after falling 210 px; ensures camera can maintain framing without disorienting cuts. |
| **Apex Hang Window** | 0.12 s | Gravity $\times 0.45$ | Occurs when $\|V_y\| < 40\text{ px/s}$; grants player brief window of airborne target acquisition for the Notary Needle. |
| **Coyote Time** | 100 ms (6 frames) | Edge grace buffer | Allows jumping 6 frames after walking off a ledge, eliminating arbitrary missed inputs. |
| **Jump Input Buffer** | 120 ms (7 frames) | Pre-landing buffer | Queues jump input if pressed just prior to touching solid ground. |
| **Slide Initial Velocity** | 380 px/s | Burst momentum | $+58\%$ velocity spike over run speed for immediate evasion under descending hazards. |
| **Slide Duration** | 0.42 s | Total slide time | Natural deceleration curve brings velocity down to $V_{run}$ at end of slide. |
| **Slide Total Distance** | 134 px ($\approx 4.2\text{ tiles}$) | Horizontal reach | Allows sliding clean beneath standard 2-tile hazard housings. |
| **Slide Collision Box** | 20 px wide × 22 px high | $54\%$ height reduction | Drops Vera's torso and head flat beneath low crushers and horizontal blades. |
| **Slide Cooldown** | 0.55 s | Internal timer | Prevents "slide spamming" as an optimal movement exploit. |
| **Wall Cling Max Duration** | 1.80 s | Grip fatigue | Vera digs her brass needle into mortar; brass bends and fingers slip, causing an accelerating slide. |
| **Wall Slide Initial Velocity** | 60 px/s | Controlled friction | Controlled initial descent while player scans landing hazards below. |
| **Wall Slide Max Velocity** | 320 px/s | Terminal wall speed | Terminal wall slide speed reached after the 1.80 s grip fatigue expires. |
| **Wall Jump Velocity** | Vector2(250, -380) | Directional impulse | Pushes Vera outward and upward; locks opposite horizontal input for 0.16 s to prevent single-wall climbing. |
| **Ledge Mantle Window** | 16 px vertical | Auto-climb grab | When jumping, if hands contact ledge within 16 px of apex, Vera executes a 0.20 s root-motion pull-up. |

---

### 1.3 The Kinesthetics of Vera: Weight, Sound, and Camera Coupling
To convey the sensory reality of Vera's physical burden:
1. **Locomotion Feedback:**
   - Footsteps utilize an acoustic surface matrix: cast iron floor grating rings with hollow metallic clang (`metal_plate_step_01.wav`), decayed mahogany parquet yields dull groaning creaks (`wood_creak_step_04.wav`), and wet district sludge produces wet suction snaps (`sludge_step_02.wav`).
   - Turning 180 degrees while sprinting triggers a 4-frame skid transition where her coat swings wide and leather heels grind across the substrate, accompanied by a dynamic micro-particle dust puff.
2. **Landing Stun & Deceleration:**
   - Falls exceeding 400 px/s vertical velocity incur a 0.08 s "crouch absorption" recovery where horizontal speed is dampened by 35%. 
   - Falls exceeding 700 px/s trigger a heavy two-point landing (one knee down, Notary Needle planted into ground to steady balance), inducing a screen shake (`Trauma = 0.35`, frequency 24 Hz, decaying over 0.22 s).
3. **Camera Rig Dynamics (Godot `Camera2D`):**
   - **Lookahead Offset:** Tracks horizontal movement direction by 48 px ahead of Vera, smoothly shifting via exponential decay ($Lerp = 8.0\text{ s}^{-1}$).
   - **Vertical Damping:** Jump ascents dampen camera vertical tracking by 50% to prevent motion sickness during short hops, snapping into full tracking only when falling or climbing beyond a 64 px threshold.

---

### 1.4 Progression: Unlocked Movement Verbs
Movement verbs are unlocked at pivotal narrative milestones across the Bureau's collapsed infrastructure. Each verb directly expands how Vera negotiates both physical geometry and contractual positioning:

```
[Mantle & Wall-Cling] (Base)
         │
         ├──> [Needle Anchor / Tether Vault] (District 2: Sanitary Flues)
         │            │
         │            └──> [Weight of Office / Gavel Plunge] (District 5: Weights & Measures)
         │
         └──> [Sealed Slide / Clause Friction] (District 4: Archive of Lost Assurances)
                      │
                      └──> [Notary Dash / Redaction Phase] (District 7: The Redaction Vault)
```

#### 1. Needle Anchor (Tether Vault) — *District 2: Sanitary Flues*
- **Diegetic Logic:** Vera uses the tempered iridium nib of her Notary Needle as a climbing pick and kinetic pivot, firing a tether of high-tensile municipal binding wire.
- **Input:** Aim with Right Analog / Mouse; press `[LB] / [Shift]` while airborne near porous masonry or sworn hazard housings.
- **Mechanics:** Anchors within a 160 px radius. Vera transitions from ballistic arc to a pendulum swing governed by standard harmonic oscillation ($T = 2\pi\sqrt{L/g}$). Releasing the tether at the apex converts angular velocity into linear launch speed ($V_{launch} = V_{tangent} \times 1.25$, up to a maximum cap of 480 px/s).

#### 2. Sealed Slide (Clause Friction) — *District 4: Archive of Lost Assurances*
- **Diegetic Logic:** Vera uncaps her needle reservoir during a slide, extruding a lubricating strip of high-viscosity sealing wax across the surface beneath her boots.
- **Input:** Hold `[Crouch]` while sprinting over hostile ground (shattered glass, rusted teeth, caustic ink puddles).
- **Mechanics:** Extends slide distance by +100% (268 px total). While sliding, Vera is immune to ground-based contact damage and can slide across hazard teeth without triggering traps. Leaves behind a temporary 3.0-second golden seal on the floor that provides +20% run speed to Vera.

#### 3. Weight of Office (Gavel Plunge) — *District 5: Weights & Measures*
- **Diegetic Logic:** Vera drives the heavy brass pommel of the Notary Needle directly down, utilizing the Bureau’s artificial localized gravity plates to accelerate downward.
- **Input:** Press `[Down] + [Jump]` while airborne.
- **Mechanics:** Halts horizontal momentum instantly ($V_x = 0$ for 0.05 s), then drives downward at 950 px/s. Upon impact:
  - Shatters rotten floorboards and cracked bureaucratic seals.
  - Generates a concussive shockwave (radius: 75 px) that staggers nearby feral hazards for 1.2 seconds, opening their desire runes instantly for needle targeting.
  - Can be landed safely on sworn crushers or compactor heads to immediately trigger their mechanical cycle.

#### 4. Notary Dash (Redaction Phase) — *District 7: The Redaction Vault*
- **Diegetic Logic:** Vera briefly redacts her physical presence from the Bureau’s spatial ledger, slipping through the seam between administrative reality and physical geometry.
- **Input:** Tap `[Dash] / [Right Bumper]` (consumes 0.5 drops of Ink).
- **Mechanics:** A 0.18 s instantaneous directional displacement spanning 110 px. 
  - Grants complete invulnerability (i-frames: 12 frames).
  - Can pass directly through solid iron gates, laser audit grids, and spinning saw blades.
  - If dashed through a feral hazard, Vera leaves behind an ink blot on the hazard that slows its cycle by 40% for 3 seconds.

---

### 1.5 Movement Interactions with Sworn Hazards
Once an oath is sealed between Vera and a hazard, the hazard's mechanical components cease to register as lethal hitboxes and become dynamic physical platforms (`AnimatableBody2D`).

```
                    ┌───────────────────────────────┐
                    │      SWORN HAZARD SURFACE     │
                    └───────────────┬───────────────┘
                                    │
       ┌────────────────────────────┼────────────────────────────┐
       ▼                            ▼                            ▼
[KINETIC CONVEYANCE]       [MOMENTUM LAUNCHERS]        [DYNAMIC GEOMETRY]
- Sworn Saw Riding         - Sworn Piston Jump         - Inverted Spikes
- Tooth-guard attachment   - Compactor spring-load     - Retracted wall-blades
- Centrifugal dismount     - Catapult vault            - Swing-pendulum fulcrums
```

1. **Sworn Rotary Saws (Kinetic Conveyance):**
   - The spinning blade teeth retract inward or are capped by a magnetic brass housing. Vera can land on the outer rim.
   - Standing on the saw imparts tangential velocity directly to Vera. Moving with the rotation grants $+60\%$ run speed; running against it acts as a treadmill.
   - Crouching on the rim locks Vera into the rotation: she rotates with the blade around its central axis, allowing her to ride it over gaps and dismount at the apex via centrifugal launch ($V_{launch} = 450\text{ px/s}$).
2. **Sworn Hydraulic Compactors (Momentum Launchers):**
   - When sworn, a descending 20-ton ceiling compactor pauses 16 px above Vera’s head or acts as an elevator floor.
   - Standing atop a compactor as it ascends into a ceiling recess gives an upward momentum boost: jumping at the moment of upward stroke completion adds $+320\text{ px/s}$ to Vera’s jump height (clearing up to 7 vertical tiles).
3. **Sworn Spike Fields (Dynamic Floor Grates):**
   - Sworn spike traps do not merely deactivate; their cold-rolled steel spikes invert into the floor plates with a crisp mechanical chime, transforming lethal pit-traps into polished brass grating.
   - Running across these grates produces a unique metallic resonance that muffles Vera's footsteps, preventing detection by nearby unsworn sentinels.
4. **Sworn Pendulum Scythes (Movable Fulcrums):**
   - Vera can grab the counter-weight or blade spine of an oscillating pendulum scythe using her Needle Anchor or hands.
   - She swings along the hazard’s natural pendulum arc, utilizing it as a mobile high-altitude platform across bottomless administrative chasms.

---

# 2. OATH PHYSICS — COMPLETE SYSTEM SPECIFICATION

```
========================================================================================
                          THE OATH CYCLE ENGINE PIPELINE
========================================================================================

   [TARGET HAZARD] 
          │
          ▼
   1. NEEDLE DRAW (Hold LT / RMB) ──────> [Engine.time_scale = 0.15]
          │                               [Ink Tether Anchors (Range: 180px)]
          ▼
   2. DESIRE REVEAL ────────────────────> [Phase 1: Acoustic Diagnostic]
          │                               [Phase 2: Handwritten Cursive Inscription]
          │                               [Phase 3: Clause Socket Manifestation]
          ▼
   3. CLAUSE SLOTTING (Dial Wheel) ─────> [Select Subject Clause (IF)]
          │                               [Select Action Clause (THEN)]
          │                               [Select Penalty Clause (LEST)]
          ▼
   4. INK EXPEDITION (Sweet Spot) ──────> [Align Nib with Rotating Heart-Seal]
          │                               [Match Pressure Gauge; Strike Seal]
          ▼
   5. BINDING CONSUMMATED ──────────────> [Ink Calligraphy Etched in Housing]
          │                               [Parchment Wax Ribbons Flutter]
          │                               [Trust Ledger Entry Created (+Trust)]
          ▼
   6. EXECUTION & PERSISTENCE ──────────> [Hazard enters SWORN state]
          │
          ├─── (Condition Kept) ────────> [Continuous Utility / Safe Passage]
          │
          └─── (Condition Violated) ────> [CONTRACT FRACTURE]
                                          ├── Explosive Shockwave (Knockback 160px)
                                          ├── +1 Grudge Tier (Permanent)
                                          ├── Clause Immunity Gained
                                          └── Acoustic Alarm Sent to Auditor
========================================================================================
```

---

### 2.1 The Notary Needle: Controls, Interaction Flow, and Timing
The Notary Needle is both surgical instrument and legal quill. It operates through precise kinematic targeting:

1. **Deployment Phase:**
   - **Input:** Player depresses and holds `[LT] / [Right Mouse Button]`.
   - **Engine Response:** `Engine.time_scale` smoothly transitions from `1.0` to `0.15` over 120 ms using a cubic ease-out curve.
   - **Visual Transformation:** 
     - Peripheral screen edges darken into a high-contrast charcoal vignette.
     - The physical world desaturates by 70%, while active hazards and ink reservoirs maintain radiant, chromatic bioluminescence.
     - A dynamic spline (drawn via `ImmediateMesh` in Godot) projects from the needle tip. The tether snaps onto the nearest hazard within a **180 px line-of-sight cone** (45° angle from player facing).
2. **The Negotiation Window:**
   - **Time Budget:** The player has **4.0 real-time seconds** (equivalent to **26.6 seconds** in dilated game-time) to complete an oath.
   - **Pressure Dial UI:** A circular gauge wraps around Vera’s reticle, displaying the remaining time budget as an evaporating meniscus of liquid ink.
   - **Abort:** Releasing `[LT]` prior to striking the final seal collapses the tether, returning time to `1.0` with no ink penalty.
   - **Over-Pressurization:** If the 4.0-second timer hits zero without a strike, the needle backfires: time snaps back instantly, Vera suffers a 0.40 s recoil animation, and 0.5 drops of ink are wasted as pressurized vapor.

---

### 2.2 The "Desire Reveal" Mechanic
Sentient hazards are civil machines driven insane by centuries of institutional neglect. They do not attack out of malice; they attack out of structural frustration, sensory starvation, or unfulfilled operational directives.

When the needle tether attaches, the hazard’s internal longing surfaces through a three-stage sequence:

1. **Acoustic Diagnostic (0.00 s - 0.30 s):**
   - The hazard's mechanical sound is isolated and amplified. A high-frequency oscilloscope wave ripples along the tether.
   - The player hears the hazard’s "heartbeat" (e.g., the rhythmic clatter of a loose bearing, the screech of dry gears, the hiss of boiling steam).
2. **Text Inscription (0.30 s - 0.60 s):**
   - A municipal parchment scroll unfurls above the hazard in 2.5D world-space.
   - Handwritten iron-gall cursive animates across the parchment, stating the hazard's **Core Desire**.
   - Examples of surfaced desires:
     - *Rotary Saw #09 (Sanitary Flues):* "Longs for the taste of high-viscosity mineral lubricant; sick of grinding wet bone."
     - *Crusher Piston #04 (Archive):* "Exhausted by constant descent; desires to hold high architecture aloft without slamming."
     - *Gas Vent Valve #12 (Weights & Measures):* "Choking on corrosive sulfur; begs to release its breath in measured, rhythmic exhalations."
3. **Socket Generation:**
   - Below the desire text, **1 to 3 Clause Sockets** snap open. Sockets dictate the grammatical syntax required to satisfy the machine.

---

### 2.3 The Full Oath Fragment Vocabulary
Oaths are constructed using discrete grammatical clauses discovered throughout the Bureau or extracted from Clerk archives. Every oath requires at minimum an **Antecedent (IF/WHILE)** and a **Consequent (THEN SHALL)**. High-complexity oaths incorporate a **Limitation (LEST/UNLESS)**.

```
┌─────────────────────────────────────────────────────────────────────────────────────────────────┐
│                                   OATH SYNTAX ARCHITECTURE                                      │
├───────────────────────────────┬─────────────────────────────────┬───────────────────────────────┤
│    ANTECEDENT CLAUSE (IF)     │     CONSEQUENT CLAUSE (THEN)    │    LIMITATION CLAUSE (LEST)   │
├───────────────────────────────┼─────────────────────────────────┼───────────────────────────────┤
│ [COND_PROXIMITY_SELF]         │ [ACT_INVERT_MOTION]             │ [PEN_TITHE_DRAIN]             │
│ [COND_PASSAGE_TRANSIT]        │ [ACT_CEASE_LETHALITY]           │ [PEN_ALARM_CHIME]             │
│ [COND_TRIBUTE_PAID]           │ [ACT_BECOME_FULCRUM]            │ [PEN_BRITTLE_DECAY]           │
│ [COND_INTERVAL_TIME]          │ [ACT_PROJECT_FERRY]             │ [PEN_GRUDGE_SEED]             │
│ [COND_AUDITOR_ABSENCE]        │ [ACT_EXTEND_BRIDGE]             │ [PEN_MUTUAL_FALL]             │
│ [COND_PEER_RESONANCE]         │ [ACT_REPEL_UNSWORN]             │ [PEN_TEMPORAL_ROT]            │
└───────────────────────────────┴─────────────────────────────────┴───────────────────────────────┘
```

#### Group A: Antecedent Clauses (Conditions)
1. `COND_PROXIMITY_SELF`: "While the Contractor remains within an 8-foot jurisdictional perimeter (128 px)..."
2. `COND_PASSAGE_TRANSIT`: "Upon the Contractor executing complete transit across the hazard boundary without landing..."
3. `COND_TRIBUTE_PAID`: "Provided an immediate tithe of [X] drops of raw binding ink is delivered into the housing..."
4. `COND_INTERVAL_TIME`: "Every 3.0 seconds of continuous, uninterrupted operation..."
5. `COND_AUDITOR_ABSENCE`: "So long as the Auditor's golden inspection light does not illuminate this sector..."
6. `COND_PEER_RESONANCE`: "While an adjacent sworn mechanism continues to operate within 200 px..."

#### Group B: Consequent Clauses (Modulations)
7. `ACT_INVERT_MOTION`: "...the mechanism shall reverse its rotational or translational trajectory."
8. `ACT_CEASE_LETHALITY`: "...the mechanism shall retract its cutting teeth, blunt its edges, and extinguish its flame."
9. `ACT_BECOME_FULCRUM`: "...the mechanism shall halt all displacement, lock its hydraulic calipers, and serve as solid ground."
10. `ACT_PROJECT_FERRY`: "...the mechanism shall synchronize its speed and transport the Contractor across the void."
11. `ACT_EXTEND_BRIDGE`: "...the mechanism shall extrude structural ironwork to span adjacent abysses."
12. `ACT_REPEL_UNSWORN`: "...the mechanism shall discharge violent concussive force against any feral entity approaching the perimeter."

#### Group C: Limitation & Penalty Clauses (Liabilities)
13. `PEN_TITHE_DRAIN`: "...lest it siphon 1 drop of ink from the Contractor's reservoir for every 4 seconds of physical contact."
14. `PEN_ALARM_CHIME`: "...lest it trip a departmental acoustic bell, alerting the Auditor to this chamber."
15. `PEN_BRITTLE_DECAY`: "...lest its bearings suffer structural fatigue, permanently fracturing into dead scrap after 3 uses."
16. `PEN_GRUDGE_SEED`: "...lest any violation immediately increment the hazard's Grudge Tier by +2 instead of +1."
17. `PEN_MUTUAL_FALL`: "...lest its collapse instantly trigger the structural collapse of adjacent sworn platforms."
18. `PEN_TEMPORAL_ROT`: "...lest the binding dissolve gracefully after exactly 45 seconds, returning it to feral hostility."

---

### 2.4 Clause Alchemy: Emergent Combination Rules
When clauses are forged together in the needle, they synthesize higher-order systemic laws. The developer must implement these as specific rule-resolution handlers:

```
                                 CLAUSE ALCHEMY MATRIX
   ┌──────────────────────┬──────────────────────┬─────────────────────────────────────┐
   │ CLAUSE 1             │ CLAUSE 2             │ SYNTHESIZED BEHAVIOR                │
   ├──────────────────────┼──────────────────────┼─────────────────────────────────────┤
   │ COND_PROXIMITY_SELF  │ ACT_CEASE_LETHALITY  │ "SAFE HARBOR"                       │
   │ COND_PASSAGE_TRANSIT │ ACT_INVERT_MOTION    │ "RECIPROCATING FERRY"               │
   │ COND_TRIBUTE_PAID    │ ACT_REPEL_UNSWORN    │ "WARD SENTINEL"                     │
   │ COND_INTERVAL_TIME   │ ACT_BECOME_FULCRUM   │ "CLOCKWORK STEPPING STONE"          │
   │ COND_AUDITOR_ABSENCE │ ACT_EXTEND_BRIDGE    │ "CONTRABAND CAUSEWAY"               │
   │ COND_PEER_RESONANCE  │ ACT_REPEL_UNSWORN    │ "SYMPATHETIC DEFENSE ARRAY"         │
   └──────────────────────┴──────────────────────┴─────────────────────────────────────┘
```

1. **"Safe Harbor" (`COND_PROXIMITY_SELF` + `ACT_CEASE_LETHALITY`):**
   - *Result:* Creates a permanent safe pocket. As long as Vera stays near the hazard, it purges its lethal hitbox and acts as an acoustic baffle, dampening her sound profile by 80% to protect her from patrolling Auditors.
2. **"Reciprocating Ferry" (`COND_PASSAGE_TRANSIT` + `ACT_INVERT_MOTION`):**
   - *Result:* A vertical crusher or horizontal saw converts into an automated elevator or shuttle. When Vera jumps over it, it catches her feet, smoothly carries her to the opposing cliff face, drops her off, and returns to its origin point.
3. **"Ward Sentinel" (`COND_TRIBUTE_PAID` + `ACT_REPEL_UNSWORN`):**
   - *Result:* The hazard becomes an active defender. When feral hazards (such as Chittering Registers or Flying Writs) enter the room, the sworn hazard fires steam or slams down upon them, destroying them instantly.
4. **"Clockwork Stepping Stone" (`COND_INTERVAL_TIME` + `ACT_BECOME_FULCRUM` + `PEN_BRITTLE_DECAY`):**
   - *Result:* Extremely cheap ink cost (0.5 drops). The hazard locks into an unyielding platform for exactly 3 seconds every cycle. However, after 3 player landings, its axles shatter, destroying the hazard permanently.
5. **"Contraband Causeway" (`COND_AUDITOR_ABSENCE` + `ACT_EXTEND_BRIDGE` + `PEN_ALARM_CHIME`):**
   - *Result:* Deploys an enormous structural walkway across massive chasms. However, if the Auditor enters the room, the bridge collapses instantly and an emergency siren rings out.

---

### 2.5 Physical Representation of an Active Oath
An oath is never an invisible UI toggle; it is a violent physical alteration of municipal reality:
1. **Luminescent Calligraphy:** Glowing red-gold or cold cerulean script etches itself into the iron casing of the hazard. Godot shaders apply an emissive bloom along the hazard's geometry edges.
2. **Wax Ribbon Filaments:** Long, physical parchment ribbons stamped with red wax seals trail from the machine's joints. These ribbons utilize Godot’s Verlet particle integration to flutter dynamically in response to wind, player movement, and machinery vibration.
3. **Jurisdictional Boundary:** A faint, circular geometric sigil is projected onto the floorboards beneath the hazard, clearly delineating the spatial limits of the contract's clauses.
4. **Acoustic Calming:** The harsh, screaming frequency of metal-on-metal friction shifts into a rhythmic, harmonic ticking—like an antique grandfather clock submerged in clean machine oil.

---

### 2.6 Contract Fracture
When a contract is broken, the Bureau exacts immediate retributive justice.

#### Exact Trigger Conditions
- **Condition Breach:** The player violates a restrictive clause (e.g., lingering inside a perimeter past the agreed timer, failing to supply a promised ink tithe, stepping on a fragile joint).
- **Physical Overload:** Vera lures an unsworn entity or heavy physical prop onto a hazard that lacked payload support clauses.
- **Auditor Invalidation:** The Auditor shines its golden inspection lantern on an oath sealed with substandard (unrefined) ink, declaring it void.

#### Moment-of-Fracture Execution Pipeline
```
[VIOLATION DETECTED]
        │
        ▼ (Frame 0)
[SCREEN FLASH: Invert Chromatic Shader (0.06s)]
[AUDIO: Piano Wire Snap + Ceramic Shatter (105 dB peak)]
        │
        ▼ (Frame 4)
[PHYSICAL RETRIBUTION]
├── Radial Shockwave: 160px radius, 550 px/s impulse applied to Vera
├── Damage Applied: 1 Health Point deducted + 5.0 Integrity penalty
└── Ink Splatter: 20% of remaining ink reservoir drops scatter as volatile droplets
        │
        ▼ (Frame 12)
[HAZARD MUTATION]
├── Calligraphy burns black and flakes away as burning ash
├── Housing turns jagged, glowing dull ember red
├── State transitions immediately to GRUDGE (Tier = Current + 1)
└── Clause Immunity: Hazard permanently immune to the broken clause set
```

---

### 2.7 Oath Duration Types
Every oath is categorized by its temporal persistence model:

| Duration Type | Persistence Rules | Ink Requirement | Strategic Purpose |
| :--- | :--- | :--- | :--- |
| **Permanent** | Persists across room transitions, player deaths, and district reloads until deliberately fractured or overwritten. | Refined or Platinum Ink | Establishing permanent transit routes and infrastructure spines through major hubs. |
| **Conditional** | Active only while the primary condition is sustained. Lapses peacefully without fracture if Vera walks away. | Standard Ink | Short-term room traversal puzzles; low risk, low investment. |
| **Temporal** | A physical clockwork dial counts down on the hazard's housing (e.g., 30s, 60s, 120s). When it reaches zero, the contract dissolves safely. | Standard or Refined Ink | High-intensity platforming sequences; speedrun routing. |
| **Witnessed** | Sealed in the presence of a Clerk NPC who signs as legal third party. Immune to Auditor invalidation, but fractures permanently kill the Clerk. | Any Ink + Clerk Fee | High-stakes boss/elder hazard bindings and grand district shortcuts. |

---

### 2.8 Edge Cases and Conflict Resolution
1. **Conflicting Oaths (Torsional Strain):**
   - If Vera binds two adjacent, interlocked gears with opposing movement clauses (e.g., Gear A sworn to rotate clockwise, Gear B sworn to rotate clockwise while meshed), the system resolves via **Contractual Torsion**.
   - For 1.5 seconds, the gears screech and emit violent sparks. The oath sealed with the *lower grade of ink* shatters into Contract Fracture. If both used identical ink, the older oath fractures.
2. **Hazard Destruction Mid-Oath:**
   - If an environmental collapse or Auditor strike destroys a sworn hazard, the contract does not fracture. Instead, it enters **Contractual Probate**: the ink crystallizes into a glowing physical item (*Orphaned Seal*) on the ground. Vera can collect it to recover 100% of the invested ink.
3. **Simultaneous Multi-Hazard Binding:**
   - Vera cannot tether two hazards at once with a single needle. However, through the late-game *Bicameral Stylus* upgrade, she can split her ink stream to bind two hazards simultaneously, creating a **Joint Liability Contract** where breaking one fractures both.

---

### 2.9 The Oath Negotiation Micro-Game
During the 15% time-dilation window, negotiation is an active alignment challenge, not a static menu selection:

```
                  THE NOTARY DIAL INTERFACE (DIEGETIC)
                             
                                  [0°]
                                   ▲
                             .  :  │  :  .
                         :         │         :
                      :      ┌─────┴─────┐      :
                    .        │ SWEET SPOT│        .
                   :         │ (±8° Arc) │         :
                  ─┼─────────┴───────────┴─────────┼─ [90°]
                   :                               :
                    .        HAZARD HEART         .
                      :      RESONANCE          :
                         :                     :
                             .  :  │  :  .
                                   ▼
```

1. **The Alignment Wheel:**
   - A brass dial rotates around the target hazard’s central gear-core at a rate determined by its Aggression stat.
   - The player uses the Right Analog Stick / Mouse to align the Notary Needle's virtual nib with a glowing golden notch called the **Heart-Seal**.
2. **Pressure Modulation:**
   - The player must depress `[RT]` to match the ink injection pressure to the hazard's internal pneumatic resistance.
   - **Under-pressure:** Ink fails to penetrate; clause does not seat.
   - **Over-pressure:** Ink splatters; hazard takes damage and becomes enraged.
   - **The Golden Strike (Sweet Spot):** Hitting the Heart-Seal within $\pm 8^\circ$ of perfect alignment while pressure is balanced triggers a **Flawless Notarization**:
     - Ink cost is discounted by 1 drop (to a minimum of 0.5 drops).
     - The hazard gains $+1$ bonus Trust Tier immediately.
     - Vera emits a blinding flash of civic light, clearing all feral projectiles within 200 px.

---

# 3. INK OF BINDING — RESOURCE ECONOMY

```
========================================================================================
                          INK OF BINDING: RESOURCE ARCHITECTURE
========================================================================================

   [STORAGE RESERVOIR]
   ├── Base Capacity: 10 Drops
   └── Maximum Upgraded Capacity: 30 Drops (Upgraded via Civic Seals at Clerk Benches)

   [THE FOUR INK GRADES]
   ┌───────────────────┬──────────────┬──────────────┬───────────────────────────────┐
   │ GRADE             │ VISCOSITY    │ COLOR        │ METAPHYSICAL PROPERTY         │
   ├───────────────────┼──────────────┼──────────────┼───────────────────────────────┤
   │ 1. Standard       │ Low (Watery) │ Iron Gall    │ Volatile; dissolves on exit   │
   │ 2. Refined        │ Med (Resin)  │ Cinnabar Red │ Permanent; structural bond    │
   │ 3. Platinum       │ High (Dense) │ Auric Gold   │ Resists 1 Auditor Gaze strike │
   │ 4. Void           │ Super-Fluid  │ Negative Tar │ Binds Elders; alters reality  │
   └───────────────────┴──────────────┴──────────────┴───────────────────────────────┘

   [INFLOW SOURCES]                            [OUTFLOW SINKS]
   ├── Environmental Weeping Walls             ├── Simple Oath (1-Clause): 1.0 Drop
   ├── Extracted Dead Promises                 ├── Compound Oath (2-Clause): 2.0 Drops
   ├── Clerk Exchanges / Trade                 ├── Complex Oath (3-Clause): 4.0 Drops
   └── Emergency Blood Tithes (-1 HP = 2 Drops)├── Redaction Dash: 0.5 Drops
                                               └── Elder Hazard Binding: 8.0 Drops
========================================================================================
```

---

### 3.1 Capacity and Scarcity Calibration
Ink of Binding is the lifeblood of structural reality. Without it, Vera is merely a fragile trespasser in a lethal machine.

- **Initial State:** Vera enters District 1 with an antique brass reservoir holding **10.0 Drops** of Standard Ink.
- **Maximum Upgraded Reservoir:** **30.0 Drops**, achieved by delivering 4 recovered *Civic Seals* to Clerk Master Notaries across the game.
- **Granularity:** Ink is tracked as a floating-point value to allow fractional costs (e.g., sliding with wax extrusions consumes 0.1 drops per second; micro-dashes consume 0.5 drops).

---

### 3.2 Inflow: Ink Sources and Acquisition
1. **Weeping Architectural Seams (Environmental):**
   - Certain marble columns and rusted filing cabinets weep black mineral fluid. Vera must hold her needle underneath the drip for 1.5 seconds to collect 1 drop. This creates high vulnerability windows in unsafe rooms.
2. **Extraction from Dead Promises (Scavenging):**
   - Shattered, non-functional hazards from centuries past hold crystallized ink cores. Striking them with the needle harvests 1 to 3 drops of Refined Ink.
3. **Clerk Exchange:**
   - Clerks trade ink in exchange for *Testimony Records*, *Lost Clauses*, or safe escort through purged corridors.
4. **The Blood Tithe (Emergency Inflow):**
   - When reservoir hits zero, the player can hold `[Down] + [Needle Draw]` for 2.0 seconds. Vera jams the needle into her own arm, drawing out 2.0 drops of **Blood Ink** at the cost of 1 permanent Heart Container (until restored at a Clinic Station).

---

### 3.3 The Four Ink Grades
The quality of ink dictates the legal validity and durability of an oath:

```
[STANDARD INK] ──────> Low binding energy; volatile; decays upon leaving the room.
       │
[REFINED INK]  ──────> High stability; permanent; allows multi-room transit arrays.
       │
[PLATINUM INK] ──────> Imperial grade; impervious to Auditor audits; grants +100% hazard HP.
       │
[VOID INK]     ──────> Redaction fluid; can bind impossible architecture; high fracture peril.
```

1. **Standard Ink (Iron Gall):**
   - *Properties:* Low viscosity, black-grey color. Highly volatile.
   - *Limitation:* Oaths dissolve automatically if Vera exits the district sector or dies. Cannot bind hazards above Tier 2.
2. **Refined Ink (Cinnabar Lacquer):**
   - *Properties:* Thick, vermilion resin derived from distilled bureaucratic seals.
   - *Benefit:* Oaths are permanent until fractured. Grants bound hazards $+25\%$ mechanical operational speed.
3. **Platinum Ink (Auric Seal):**
   - *Properties:* Shimmering liquid brass infused with powdered gold leaf.
   - *Benefit:* Impervious to the Auditor's passive gaze. If the Auditor strikes a Platinum-sworn hazard, the oath does not break; instead, the Auditor's gavel recoils, stunning the Auditor for 3.0 seconds.
4. **Void Ink (Redaction Bile):**
   - *Properties:* Negative-light black fluid harvested from the Auditor’s wake.
   - *Benefit:* Enables binding of Elder Hazards and reality alterations (e.g., making stone walls permeable).
   - *Hazard:* If an oath bound with Void Ink fractures, it creates a **Local Spatial Collapse**, permanently deleting the hazard and leaving behind a bottomless lethal void rift.

---

### 3.4 Cost Matrix by Oath Complexity
The ink cost is calculated strictly at the moment of notarization:

$$\text{Ink Cost} = \left(\text{Base Clause Cost} \times \text{Hazard Rank Multiplier}\right) - \text{Integrity Discount}$$

| Oath Composition | Clause Count | Base Ink Cost | Hazard Rank 1-2 | Hazard Rank 3-4 | Elder Hazard (Rank 5) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Simple Oath** | 1 Antecedent + 1 Consequent | 1.0 Drop | 1.0 Drop | 1.5 Drops | 3.0 Drops |
| **Compound Oath** | 1 Antecedent + 2 Consequents | 2.0 Drops | 2.0 Drops | 3.0 Drops | 5.0 Drops |
| **Complex Covenant** | 2 Antecedents + 2 Consequents + 1 Penalty | 4.0 Drops | 4.0 Drops | 5.5 Drops | 8.0 Drops |
| **Emergency Ward** | 1 Reactive Clause (On-Damage) | 2.5 Drops | 2.5 Drops | 3.5 Drops | 6.0 Drops |

---

### 3.5 Strategic Scarcity and Running Dry
*TRUSTWORTHY* enforces strict mechanical tension through ink deficits:
- **Triage Platforming:** Rooms are deliberately designed with 4 to 6 lethal hazards, but the player rarely carries enough ink to bind more than 2. The player must choose: bind the crusher to create a bridge, bind the saw to clear an exit, or navigate the raw geometry manually through high-risk movement precision?
- **The Empty Reservoir State:**
  - If ink hits `0.0`:
    - The needle emits a dry, hollow metallic click on draw. Time dilation is disabled.
    - Vera's coat loses its golden luminescent embroidery, turning dull grey.
    - All feral hazards in the room detect her vulnerability: their Aggression stat increases by $+20\%$, and their audio cues become louder, mocking, and predatory.

---

# 4. THE TRUST LEDGER & GRUDGE MAP — PERSISTENCE SYSTEM

```
========================================================================================
                          PERSISTENCE DATA ARCHITECTURE
========================================================================================

   [MUNICIPAL MASTER LEDGER]
   ├── Tracked Per-Hazard Instance across ALL Districts
   │     ├── UID: StringName ("D3_SEC2_SAW_09")
   │     ├── Current State: Enum (FERAL, SWORN, GRUDGE, SANCTIFIED)
   │     ├── Trust Tier: int (0 to 5)
   │     ├── Grudge Tier: int (0 to 5)
   │     ├── Total Oaths Honored: int
   │     ├── Total Fractures Inflicted: int
   │     └── Memory Decay Timestamp: float
   │
   ├── UI Presentation: The Calfskin Ledger (Tab / Select)
   │     ├── 2D Architectural Blueprint Map
   │     ├── Blue Thread Filaments = Active Trust Bonds
   │     └── Barbed Iron Wire Marks = Active Grudges
   │
   └── District Aggregate Metric: District Trust Score (DTS)
         └── DTS = [ (Honored × 1.5) - (Fractures × 3.0) ] / Total Hazards × 100
========================================================================================
```

---

### 4.1 Per-Hazard Data Model (Godot 4 Resource)
Persistence is handled through a centralized, serializable resource (`TrustLedgerResource.cs` / `.gd`):

```csharp
public partial class HazardRecord : Resource
{
    [Export] public StringName HazardId;              // e.g., "D2_FLUE_CRUSHER_14"
    [Export] public HazardType Type;                  // SAW, PISTON, VENT, GUILLOTINE
    [Export] public int TrustTier = 0;                // Range: 0 to 5
    [Export] public int GrudgeTier = 0;               // Range: 0 to 5
    [Export] public int OathsHonoredCount = 0;
    [Export] public int FracturesCount = 0;
    [Export] public Godot.Collections.Array<string> HistoricalClauses;
    [Export] public float PersonalityAggressionMod = 0.0f;
    [Export] public bool IsSanctified = false;
    [Export] public bool IsDestroyed = false;
}
```

---

### 4.2 The Grudge Tiers (1 to 5): Retributive Evolution
When a hazard suffers a Contract Fracture, it does not merely return to its default state; it evolves into a more lethal, cunning variant:

```
[TIER 0: Neutral / Feral] ──> Default mechanical loop; predictable timing.
           │ (Fracture)
[TIER 1: Suspicious]      ──> +15% Cycle speed; desire runes shake violently.
           │ (Fracture)
[TIER 2: Spiteful]        ──> Rejects 1-clause oaths; demands higher ink tribute.
           │ (Fracture)
[TIER 3: Deceptive]       ──> Telegraphs false timing cues; feigns mechanical jamming.
           │ (Fracture)
[TIER 4: Stalker]         ──> Unseats from track; lunges 48px beyond normal boundary.
           │ (Fracture)
[TIER 5: Arch-Rancor]     ──> Elite Predator; broadcasts sirens that summon the Auditor.
```

- **Tier 1 (Suspicious):** Reaction latency reduced by 15%. When targeted by the needle, its desire parchment vibrates violently, reducing the sweet-spot window by 30%.
- **Tier 2 (Spiteful):** Rejects any Simple Oath (demands at least a Compound 2-Clause Oath or Refined Ink to bind).
- **Tier 3 (Deceptive):** Employs false animation tells. A crusher will begin its upward recoil, pause for 0.15 s, and drop instantly to catch the player attempting an early sprint beneath it.
- **Tier 4 (Stalker / Jurisdictional Breach):** The hazard shears its mounting bolts. A wall-mounted saw can now roll along its track and drop down ladders, pursuing Vera into adjacent safe pockets within the sector.
- **Tier 5 (Arch-Rancor / Nemesis):** Housing turns black and leaks caustic steam. Completely immune to Standard and Refined Ink (requires Platinum Ink). Emits an acoustic frequency that alerts the Auditor to Vera’s exact coordinate within 10 seconds of entering the chamber.

---

### 4.3 The Trust Tiers (1 to 5): Autonomous Civic Alliance
Conversely, honoring contracts elevates a hazard into a permanent architectural partner:

- **Tier 1 (Familiar):** Ink cost to bind this specific hazard is permanently reduced by -0.5 drops.
- **Tier 2 (Attuned):** The hazard requires no antecedent condition to activate; it recognizes Vera on sight and aligns its movements to assist her automatically.
- **Tier 3 (Guardian):** Projects a protective kinetic aura (64 px radius) that absorbs 1 hit from feral projectiles or falling debris on Vera's behalf.
- **Tier 4 (Devoted):** If Vera is caught in a lethal trap within the room, the Tier 4 hazard will over-extend its hydraulic arms to catch her, taking 50% structural damage to save her life.
- **Tier 5 (Sanctified Civic Monument):** The hazard permanently ascends. Its iron casing transforms into polished white marble and filigreed brass. It stops being a hazard entirely, becoming a permanent municipal station (an automated transit lift, a fresh ink fountain, or an eternal amnesty beacon).

---

### 4.4 Hazard Memory Decay: The Bureau Never Forgets
Unlike modern roguelikes where deaths clear world state, *TRUSTWORTHY* enforces asymmetrical memory decay:
- **Trust Decay:** If a high-trust hazard is left unvisited for **5 consecutive runs/cycles**, its Trust Tier decays by 1 tier (machinery grows lonely, cold, and rusted).
- **Grudge Persistence:** **Grudges NEVER decay naturally.** A broken promise leaves an indelible mechanical scar. The only way to clear a Grudge is to perform an **Oath of Atonement**: Vera must enter the room without weapons or needle drawn, endure 3 near-miss attacks without dodging, and deliver a tithe of 3 Refined Ink drops directly into the hazard’s open maw.

---

### 4.5 The Auditor's Reaction to the Ledger
The Auditor carries its own duplicate copy of the Municipal Ledger, bound in black iron.
- Every room transition, the Auditor compares its ledger with Vera's.
- **Discrepancy Trigger:** If the number of active Grudges in a district exceeds 3, the Auditor’s movement speed across the macro-map increases by $+35\%$.
- When entering a room containing a Tier 4 or 5 Grudge hazard, the Auditor immediately teleports to that hazard's coordinate, using the hazard's hatred as a homing beacon.

---

# 5. THE INTEGRITY SYSTEM

```
========================================================================================
                             THE INTEGRITY EQUATION
========================================================================================

   Integrity is NOT a morality meter. It is a physical parameter of institutional
   alignment. It represents Vera's legal authority to command the Bureau's reality.

                      [THE CORE MATHEMATICAL FORMULA]

   I = Clamp( 100.0 + (H × 1.2) - (F × 4.5) - (B × 15.0) + (S × 8.0) - (T × 3.0), 0, 100 )

   WHERE:
   ├── I = Current Integrity (0.0 to 100.0)
   ├── H = Total Honored Oaths
   ├── F = Total Contract Fractures
   ├── B = Clerk Betrayals / Liens Defaulted
   ├── S = Sanctified Monuments Created
   └── T = Emergency Blood Tithes Extracted
========================================================================================
```

---

### 5.1 Systemic and Aesthetic Consequences of Integrity

```
[INTEGRITY: 80 - 100] ──> Golden Age Resonance; cheap ink; hazards whisper desires.
          │
[INTEGRITY: 50 - 79]  ──> Bureaucratic Friction; baseline costs; standard alert.
          │
[INTEGRITY: 25 - 49]  ──> Structural Paranoia; +1 Ink cost; Clerks charge double.
          │
[INTEGRITY: 0 - 24]   ──> Municipal Outlaw; total hostility; Auditor permanent hunt.
```

#### 1. High Integrity State (80.0 to 100.0)
- **Mechanical:** All oath ink costs discounted by 1.0 drop (to a minimum of 0.5 drops). Time-dilation window extended from 4.0 s to 5.5 s real-time.
- **Hazard AI:** Hazards are reverent. Their desire text manifests instantly with zero diagnostic delay.
- **Clerk NPCs:** Offer deep municipal secrets, provide free ink refills, and sign Witnessed Oaths with zero surcharge.
- **Aesthetic:** Clean warm gaslight, steady brass fixtures, distant harmonious pipe-organ tones echoing through ventilation.

#### 2. Moderate Integrity State (50.0 to 79.9)
- **Baseline parameters.** All systems operate at standard documented values.

#### 3. Low Integrity State (25.0 to 49.9)
- **Mechanical:** All ink costs increased by $+1.0$ drop. Standard Ink has a 25% failure chance upon injection.
- **Hazard AI:** Hazards hiss and rattle. Desire text is partially obscured by administrative black marker redactions, forcing the player to guess the correct clause.
- **Clerk NPCs:** Lock their reinforced mail slots. Vera must pay a 3-drop ink bribe just to open trade dialogues.
- **Aesthetic:** Wallpaper peels, walls ooze black oil, fluorescent gas tubes flicker erratically at 14 Hz.

#### 4. Municipal Outlaw State (0.0 to 24.9)
- **Mechanical:** The Bureau formally revokes Vera’s Contractor Charter. 
  - Safe rooms no longer lock from the inside; hazards can batter down doors.
  - The Auditor enters an **Unending Hunt Phase**, continuously tracking Vera without reset.
  - Vera's max health is capped at 2 HP due to overwhelming bureaucratic guilt.
- **Aesthetic:** Chromatic aberration permanently locked at 25%. Screen edges pulse with dark red veins. Ambient soundtrack is replaced by a deafening, continuous whispering of fractured legal clauses.

---

### 5.2 Integrity Threshold Events
Crossing specific values triggers permanent narrative-systemic shifts:

| Value | Event Designation | Immediate Systemic Trigger |
| :--- | :--- | :--- |
| **85.0** | *The Golden Charter* | Vera receives the *Master Seal of Exemption*: one free Contract Fracture per district without incurring a Grudge. |
| **50.0** | *The Formal Indictment* | The Auditor files an injunction: all pneumatic transit between districts is disabled until an Amnesty Trial is cleared. |
| **20.0** | *Writ of Default* | Clerks in the active district place an immediate bounty on Vera. Unsworn hazards coordinate their patrol paths to form choke-point blockades. |
| **0.0** | *Persona Non Grata* | Total administrative lockdown. All sworn hazards fracture simultaneously across the entire district. |

---

# 6. THE AUDITOR — MECHANICAL SPECIFICATION

```
========================================================================================
                          THE AUDITOR: AI & SPATIAL ENGINE
========================================================================================

   [PHYSICAL FORM]
   An 8-foot-tall, emaciated figure draped in black judicial robes, wearing a blank
   porcelain magistrate mask. Carries an oversized iron Gavel of Disallowance and an
   iron-bound Master Ledger. No facial features; communicates solely via acoustic metronomes.

   [MOVEMENT & HUNT MATRIX]
   ┌────────────────────┬──────────────┬──────────────┬───────────────────────────────┐
   │ PHASE / FORM       │ VELOCITY     │ COLLISION    │ SENSORY RADIUS                │
   ├────────────────────┼──────────────┼──────────────┼───────────────────────────────┤
   │ 1. Incorporeal     │ 180 px/s     │ Passes Walls │ District-wide Ledger Tracking │
   │ 2. Physical Hunt   │ 290 px/s     │ Solid Iron   │ 320px Direct Inspection Cone  │
   │ 3. Gavel Charge    │ 460 px/s     │ Crushes Geom │ 180px Horizontal Line-of-Sight│
   └────────────────────┴──────────────┴──────────────┴───────────────────────────────┘

   [THE 4 CAMPAIGN PHASES]
   ├── Phase 1: The Distant Clerk (Districts 1-2) ──> Passive Background Observer
   ├── Phase 2: The Process Server (Districts 3-4) ──> Hallway Patrols; Writs of Pinning
   ├── Phase 3: The Bailiff (Districts 5-6) ─────────> Active Hunter; Fractures Sworn Oaths
   └── Phase 4: The Liquidator (Districts 7-8) ──────> Reality Eraser; Deletes Geometry
========================================================================================
```

---

### 6.1 Spatial Mechanics: How Districts are Audited
The Auditor operates across two distinct simulation layers:
1. **Macro-Simulation (District Map):**
   - The Auditor moves through the district graph via pneumatic corridors. Its position is updated every 10 seconds.
   - It targets sectors exhibiting the highest **Administrative Friction** ($Friction = Grudges \times 3 + Fractures \times 5 - HonoredOaths$).
2. **Micro-Simulation (Room Incursion):**
   - When the Auditor enters Vera’s active room, the room's exits seal with heavy iron portcullises stamped with judicial wax.
   - The Auditor projects a **Golden Inspection Cone** (60° arc, 320 px range).
   - If Vera is caught in the cone for more than **0.6 seconds**, she is **Indicted**, initiating the physical charge.

---

### 6.2 Acoustic Warning System
The Auditor does not speak; it communicates through rhythm and mechanical noise:

```
[60 BPM Metronome Tick]  ──> Auditor present in distant sector; keep moving.
          │
[120 BPM Accelerando]    ──> Auditor has entered adjacent room; patrol imminent.
          │
[Quill on Iron Plate]    ──> Auditor inspecting Vera's ledger; map screen locked.
          │
[Gavel Impact Strike]    ──> Immediate oath fracture; physical charge initiated!
```

---

### 6.3 The Four Auditor Phases Across the Campaign
1. **Phase 1: The Distant Clerk (Districts 1–2):**
   - Non-lethal. Appears on distant balconies, behind iron bars, or in background silhouettes.
   - Teaches the player to read its audio profile and recognize its golden lantern beams.
2. **Phase 2: The Process Server (Districts 3–4):**
   - Physical threat. Patrols primary thoroughfares.
   - Fires **Writs of Disallowance** (projectiles that travel at 400 px/s). If hit, Vera is pinned to the ground for 2.0 seconds, allowing feral hazards to close the distance.
3. **Phase 3: The Bailiff (Districts 5–6):**
   - Destructive hunter. Strikes sworn hazards with its Gavel, immediately triggering Contract Fractures.
   - Emits a localized reality-dampening field that increases Vera’s ink consumption by $+100\%$ while within 150 px.
4. **Phase 4: The Liquidator (Districts 7–8):**
   - Reality-warping executioner. Can phase through solid walls, invert room gravity, and erase platforms from the level layout, forcing high-speed improvisational platforming.

---

### 6.4 The Amnesty Zone Mechanic
Amnesty Zones are sacred legal enclaves scattered throughout the Bureau (Clerk booths, telephone sanctuaries, and notary altars):
- **Rules:** The perimeter is marked by a ring of pure white salt and intact crimson wax ribbon seals.
- **Auditor Interaction:** The Auditor CANNOT cross an intact Amnesty boundary. It will halt at the threshold, standing motionless, staring at Vera while its metronome ticks violently at 180 BPM.
- **The Oxygen Valve Timer:** An Amnesty Zone is not an infinite refuge. The moment Vera steps inside, an antique mechanical valve begins releasing breathable air: the player has **90 seconds** before toxic ink gas floods the booth, forcing them back into the hallway.

---

### 6.5 Catch Mechanics: The Audit Executed
If the Auditor physically grapples Vera:
1. Time freezes (`Engine.time_scale = 0.0`).
2. The Auditor lifts Vera by the collar. A massive brass stamp descends, branding her chest with a red **"REJECTED"** seal.
3. **Consequences:**
   - 50% of Vera’s current ink reservoir is permanently drained.
   - Her Integrity drops by $-15.0$ points.
   - She is banished to the **Sub-Basement Holding Cells** (the lowest, most dangerous chamber of the current district).
   - The Auditor selects the player’s highest-tier sworn hazard in that district and **executes it**, transforming it into twisted, dead scrap metal for the remainder of the campaign.

---

# 7. THE LIVING HAZARD SYSTEM — AI DESIGN

```
========================================================================================
                          HAZARD BEHAVIORAL STATE MACHINE
========================================================================================

             ┌───────────────────────┐
             │        DORMANT        │
             └───────────┬───────────┘
                         │ Footsteps within 200px
                         ▼
             ┌───────────────────────┐
             │         ALERT         │
             └───────────┬───────────┘
                         │ Player enters Line-of-Sight
                         ▼
             ┌───────────────────────┐
             │        ACTIVE         │ <────────────────────────┐
             └───────────┬───────────┘                          │
                         │ Threat detected / No Oath            │
                         ▼                                      │
             ┌───────────────────────┐                          │
    ┌──────> │        HOSTILE        │                          │
    │        └───────────┬───────────┘                          │
    │                    │ Needle Notarization Completed        │
    │                    ▼                                      │
    │        ┌───────────────────────┐                          │ Lapses
    │        │         BOUND         │                          │ Safely
    │        └───────────┬───────────┘                          │
    │                    │ High Trust Achieved (Tier 3+)        │
    │                    ▼                                      │
    │        ┌───────────────────────┐                          │
    │        │         ALLY          │ ─────────────────────────┘
    │        └───────────┬───────────┘
    │                    │
    │ Contract Fractured │
    └────────────────────┴───────────> ┌───────────────────────┐
                                       │        GRUDGE         │
                                       └───────────────────────┘
========================================================================================
```

---

### 7.1 The Hazard Personality Matrix
Hazards are instantiated with randomized or hand-authored variances along four distinct behavioral axes:

| Axis | Range | Low Value Influence | High Value Influence |
| :--- | :--- | :--- | :--- |
| **Aggression** | 0.0 – 1.0 | Slow wind-up, narrow detection cone, pauses between cycles. | Instantaneous strike, lunges at edge of boundary, rapid recovery. |
| **Memory** | 0.0 – 1.0 | Forgets broken oaths after 3 rooms; accepts simple clauses readily. | Holds grudges permanently; transmits hostility across the Rumor Network. |
| **Sociability** | 0.0 – 1.0 | Solitary; indifferent to the destruction or swearing of nearby hazards. | Highly coordinated; coordinates attacks with adjacent hazards. |
| **Desire Intensity**| 0.0 – 1.0 | Easily pleased with Standard Ink or simple 1-clause conditions. | Demands Refined Ink, complex multi-part covenants, or specific sacrifices. |

---

### 7.2 The Rumor Network (Acoustic Infrastructure Interconnect)
Hazards do not exist in isolation; they are physically wired into the Bureau’s iron skeleton:
- **Resonance Transmission:** When a contract fractures or a hazard is attacked, it strikes the nearest structural iron pipe with its mechanical housing.
- **Acoustic Packets:** An event packet (`AcousticEventPacket: { OriginHazardId, EventType, PlayerIntegrity, Timestamp }`) travels through the pipe network at **1,200 px/s**.
- **Systemic Consequence:** When Vera enters an adjacent room, hazards connected to that pipe line have already transitioned to the `ALERT` state. Their desire runes are locked behind iron grates for the first 5 seconds, preventing immediate needle binding.

---

### 7.3 Hazard Patrol Jurisdiction
Every hazard is assigned a strict geometric `JurisdictionZone` (defined by an in-engine `Area2D` or polygon):
- Hazards cannot inflict damage outside their legal jurisdiction. If Vera steps 1 pixel beyond the chalked jurisdictional line, a feral saw blade will slam into an invisible legal barrier, showering the boundary in gold spark particles.
- **The Exception (Grudge Tier 4+):** Hazards harboring severe grudges undergo **Jurisdictional Emancipation**: they tear free from their tracks and mountings, violating zoning laws to hunt Vera across room thresholds.

---

### 7.4 Reaction of Unsworn Hazards to Sworn Allies
Feral architecture treats sworn hazards as treacherous class traitors:
- If a sworn crusher is acting as an elevator for Vera, an unsworn rotary saw on the ceiling will actively alter its sweep path to cut the crusher’s hydraulic hoses.
- If an unsworn hazard successfully strikes a sworn ally, the sworn hazard’s structural integrity drops by 33%. 
- This introduces **Escort Platforming**: Vera must physically deflect feral projectiles or use her needle to bind the attacking hazard before it murders her sworn platform.

---

# 8. CLERK NPC SYSTEM

```
========================================================================================
                               CLERK INTERACTION SUITE
========================================================================================

   [THE CLERK BOOTH]
   A fortified kiosk of bulletproof laminate glass, reinforced sheet steel, and brass
   mesh speaking grilles. Clerks are pale, ink-stained bureaucrats wearing arm-garters
   and green celluloid eyeshades. They survive by hoarding municipal resources.

   [EXCHANGE CURRENCY]
   ├── Primary: Testimony Records (Discovered Audio Cylinders)
   ├── Secondary: Civic Seals (District Achievement Tokens)
   └── Tertiary: Pure Liquid Ink Drops (Direct Resource Barter)

   [SPECIAL MECHANIC: THE WITNESSED OATH]
   ├── Clerk acts as official legal notary for a high-stakes hazard binding.
   ├── Cost: 0 Ink from player (Clerk subsidizes the ink cost from departmental stores).
   ├── Benefit: The oath is legally bonded; immune to Auditor Gaze invalidation.
   └── Risk: If Vera fractures the oath, retributive feedback travels down the wire,
             instantly vaporizing the Clerk into a cloud of shredded carbon paper.
========================================================================================
```

---

### 8.1 Interaction Flow and Dialogue Mechanics
1. **The Approach:** Vera approaches the booth. A brass bell rings (`counter_bell_01.wav`).
2. **The Inspection:** The Clerk slides back an eye-slot cover. If Vera’s Integrity is below 30, the slot slams shut instantly: *"The Bureau does not conduct business with defaulting debtors."*
3. **The Transcript Menu:** Dialogue is displayed diegetically as a two-part carbonless register sheet. Choices are made by pressing the Notary Needle into the paper to stamp Vera's signature.
4. **Offerings:**
   - **Cartographic Requisitions:** Blueprints revealing hidden rooms, ink weeping walls, and Auditor patrol routes.
   - **Lost Clauses:** Ancient, forbidden grammatical clauses extracted from dead departments.
   - **Reservoir Calibrations:** Upgrading Vera’s max ink capacity.

---

### 8.2 Clerk Incursion Behavior: When the Auditor Approaches
When the Auditor’s metronome enters the 120 BPM threshold within a sector:
- Clerks drop 4-inch solid steel blast shutters over their windows (`blast_door_close_02.wav`).
- All trade is immediately severed.
- If Vera is inside an enclosed Clerk vestibule when the shutters fall, she is completely safe from the Auditor, but cannot exit until the Auditor leaves the district.

---

### 8.3 The Clerk Betrayal Mechanic
Clerks are driven by bureaucratic self-preservation:
- **The Collusion Threshold:** If Vera’s Integrity falls below **20.0** and she enters a Clerk booth while pursued by the Auditor:
  - The Clerk will feign a standard transaction dialogue.
  - On the third dialogue input, the Clerk pulls a hidden red cord: **"The Emergency Auditor Summoner."**
  - Floor vents slam shut, trapping Vera in the airlock chamber. A loud siren sounds, summoning the Auditor directly to the booth within 5 seconds.
  - Vera has 5 seconds to use her Notary Needle to pick the mechanical lock on the maintenance hatch or face summary execution.

---

# 9. DISTRICT SYSTEM

```
========================================================================================
                          DISTRICT RESTORATION ARCHITECTURE
========================================================================================

   A District is a macro-network of 25 to 40 interconnected sector chambers governed
   by a specific municipal mandate (e.g., Records, Sanitation, Weights, Redaction).

                               [THE 5 DISTRICT STATES]

   [1. FERAL] ─────────> Complete infrastructural chaos; toxic steam; all hazards feral.
         │
   [2. CONTESTED] ─────> 20% Trust; key transit choke-points held by sworn alliances.
         │
   [3. STABILIZING] ───> 50% Trust; primary elevators hum to life; lighting warm amber.
         │
   [4. RESTORED] ──────> 80% Trust; fresh ink fountains active; mail chutes open.
         │
   [5. SANCTIFIED] ────> 100% Trust; Auditor banished; hazards act as public transit.

   [THE COLLAPSE CASCADE]
   If 3 major oaths fracture in a Restored District within 60 seconds:
   District drops immediately back to FERAL; fire-doors slam shut; black water floods.
========================================================================================
```

---

### 9.1 The Five District States

```
┌──────────────────┬──────────────┬──────────────────┬─────────────────────────────────┐
│ STATE            │ DTS RANGE    │ AMBIENT LIGHTING │ CIVIC INFRASTRUCTURE            │
├──────────────────┼──────────────┼──────────────────┼─────────────────────────────────┤
│ 1. Feral         │ -100 to 0    │ Flashing Red/Off │ All elevators dead; toxic steam │
│ 2. Contested     │ 1 to 35      │ Harsh Cold Grey  │ Primary ladders deployed        │
│ 3. Stabilizing   │ 36 to 70     │ Warm Amber Gas   │ Main elevators online; no steam │
│ 4. Restored      │ 71 to 95     │ Polished White   │ Ink fountains; fast-travel open │
│ 5. Sanctified    │ 96 to 100    │ Radiant Golden   │ Auditor immune; hazards friendly│
└──────────────────┴──────────────┴──────────────────┴─────────────────────────────────┘
```

1. **Feral:** Reality is broken. Platforms drop randomly without player contact. Floors collapse. All machinery operates at maximum aggression. Background audio consists of industrial screams and grinding metal.
2. **Contested:** Basic structural integrity holds. Vera establishes initial forward footholds. Safe rooms are discoverable but unpowered.
3. **Stabilizing:** Steam pressure is vented safely through external flues. Primary hydraulic lifts begin automatic cycles. Ambient music resolves into a melancholy cello melody.
4. **Restored:** Municipal services reboot. Pneumatic mail tubes can be entered to fast-travel across sectors. Public water coolers dispense liquid Refined Ink. Clerks offer 50% discounts on all wares.
5. **Sanctified:** The district is formally redeemed. The Auditor’s presence is permanently barred by a colossal golden bureaucratic seal over the main entrance. Feral hazards retract their weapons permanently and serve as automated bridges, stairs, and decorative monuments.

---

### 9.2 The District Collapse Cascade
Trust in the Bureau is fragile. If a player acts recklessly in a previously Restored District:
- **Trigger:** Inducing 3 Contract Fractures on Rank 3+ hazards within a **60-second window**.
- **The Cascade:**
  1. The District Trust Score instantly plummets by $-60$ points.
  2. A catastrophic klaxon echoes across the entire department (`alarm_evac_loop.wav`).
  3. Over a 10-second sequence, the district drops from *Restored* directly back to *Feral*.
  4. Emergency bulkheads drop, cutting off fast-travel routes and sealing the player into an escape gauntlet filled with enraged, freshly-fractured hazards.

---

# 10. INNOVATIVE SYSTEMS — FIVE FOUNDATIONAL BREAKTHROUGH MECHANICS

```
========================================================================================
                          FIVE NEVER-BEFORE-SEEN MECHANICS
========================================================================================

   1. THE PALIMPSEST LAYER (Temporal Contract Scraping)
      Scraping away current feral surfaces to resurrect ancient, dead oaths.

   2. CONTRACTUAL INHERITANCE (Hazard Lineage & Wills)
      Cultivating low-tier hazards so their accumulated trust passes to giant bosses.

   3. THE REDACTION SMUDGE (Ontological Text Censorship)
      Physically blacking out words on signs to rewrite the laws of physics.

   4. THE WITNESS ECONOMY (Reputation Collateral & Liens)
      Putting Clerk lives up as financial collateral for god-tier platforming power.

   5. THE CLAUSE RESONANCE GRID (Harmonic Syntactic Architecture)
      Tuning oaths to poetic meters across rooms to silence the Auditor completely.
========================================================================================
```

---

### 10.1 Mechanic 1: The Palimpsest Layer (Temporal Contract Scraping)
- **The Problem It Solves:** Environmental storytelling in platformers is historically passive (lore audio logs, decorative backgrounds). Meanwhile, level geometry is static once cleared.
- **The Mechanic:** The Bureau’s surfaces are made of centuries of compressed parchment, plaster, and iron. Every wall and hazard was once bound by thousands of historical contracts dating back to the Golden Age.
  - By using the Notary Needle’s flat scraper edge (`[Hold Y] / [Triangle]`), Vera can physically peel back the current feral surface texture of a wall or hazard, revealing the **Palimpsest Layer**.
  - This exposes ancient, partially-erased contracts written in faded gold leaf from 100 years prior.
  - Vera can inject a single drop of ink to **Re-Validate** an ancient contract.
  - *The Twist:* Ancient contracts carry **Bizarre Historical Debts**. Re-validating a 1912 elevator platform will make it operate flawlessly, but imposes an obsolete municipal civic restriction on Vera while riding it:
    - *"Contractor must not face east while platform is in motion."*
    - *"Contractor must continuously jump every 1.5 seconds to signify deference to the Ministry."*
    - *"Contractor must carry zero refined ink in reservoir."*
  - Violating these archaic debts triggers an immediate **Ancestral Fracture**, spawning high-damage spectral auditors from the Bureau’s past.

---

### 10.2 Mechanic 2: Contractual Inheritance (Hazard Lineage & Wills)
- **The Problem It Solves:** In platformers, destroying or bypassing early hazards leaves them behind as irrelevant toys. There is no macro-progression connecting room 1's traps to room 20's boss.
- **The Mechanic:** Every hazard in a district is physically connected via hydraulic pipelines, pneumatic circuits, or driveshafts to a larger "Parent" or "Successor" mechanism deeper in the facility. This is visualized on the map as the **Genealogy Schematic**.
  - When Vera binds a simple Rank 1 saw in Sector 1, she can sign a **Codicil of Succession**.
  - As Vera honors oaths with that saw, it accumulates **Trust Equity**.
  - If that saw is eventually retired, dismantled, or sacrificed to bridge a gap, its accumulated Trust Equity and all its attached clauses are legally **Inherited** by its linked Successor: an enormous, terrifying Tier 5 Crusher Boss three sectors away.
  - When Vera finally reaches the Boss chamber, the colossal machine doesn't attack: it recognizes Vera as its parent's primary beneficiary! It lowers its massive head, executing the clauses learned from the humble saw, transforming a climactic combat encounter into an automated victory procession.
  - Conversely, breaking oaths on early hazards creates **Inherited Blood Feuds**, turning late-game bosses into enraged, unbeatable monstrosities.

---

### 10.3 Mechanic 3: The Redaction Smudge (Ontological Text Censorship)
- **The Problem It Solves:** Hazards in platformers are binary: they exist as pre-baked mechanical threats. The player has no semantic agency to rewrite what an object fundamentally *is*.
- **The Mechanic:** In the Bureau of Stable Ground, physical properties exist only because they are legally documented on brass municipal plaques mounted to every machine, door, and hazard.
  - Using thick, viscous **Void Ink**, Vera can paint thick redaction bars across the text of these plaques using analog brush controls (`Right Stick` / `Mouse Drag`).
  - By redacting specific descriptive words, she censors the machine's ontological reality:
    - Plaque reads: `[CAUTION: 10-TON COMPACTOR DROPS AT HIGH VELOCITY]`
      - Vera redacts `[DROPS AT HIGH VELOCITY]`.
      - *Result:* The 10-ton compactor now ascends at high velocity, becoming a high-speed launch platform into the ceiling.
    - Plaque reads: `[HIGH VOLTAGE ARC: FATAL UPON PHYSICAL CONTACT]`
      - Vera redacts `[FATAL]`.
      - *Result:* The lightning arc still knocks Vera back, but deals exactly 0 damage, allowing her to use the electrical discharge to rocket-jump across an impossible gap.
    - Plaque reads: `[SOLID CAST-IRON REINFORCED LOAD-BEARING STRUT]`
      - Vera redacts `[SOLID]`.
      - *Result:* The iron beam turns intangible and semi-transparent, allowing Vera to walk straight through a locked wall into a secret archive.

---

### 10.4 Mechanic 4: The Witness Economy (Reputation Collateral & Liens)
- **The Problem It Solves:** NPCs in survival/horror games are untouchable merchants who stay safely behind counters while the player takes all the physical risks.
- **The Mechanic:** High-tier covenants require immense binding energy that Vera’s ink reservoir cannot supply alone. To seal these god-tier oaths, Vera can ask a Clerk to sign as an **Underwriter**, placing a **Lien on the Clerk's Physical Form**.
  - In exchange for the Clerk’s underwrite, Vera receives game-breaking contractual abilities:
    - Halting all hazards in a 4-room sector for 3 minutes.
    - Inverting the gravity of an entire chasm.
    - Granting Vera infinite double-jumps across bottomless voids.
  - **The Peril:** If Vera violates the contract’s conditions, the mechanical retribution does not strike Vera. It strikes the **Underwriter**.
  - When Vera returns to the Clerk’s kiosk after a fracture:
    - *First Default:* The Clerk has had their right arm legally repossessed by the Auditor (replaced with a rusted iron peg).
    - *Second Default:* The Clerk’s vocal cords have been excised; they can only communicate via desperate, bloody stamps.
    - *Third Default:* The booth is empty. The Clerk has been processed into a hollow, weeping biomechanical hazard that Vera must now navigate around.
  - Creates a profound psychological dilemma: will the player sacrifice the bodies of innocent bureaucrats just to guarantee safe passage through lethal platforming gauntlets?

---

### 10.5 Mechanic 5: The Clause Resonance Grid (Harmonic Syntactic Architecture)
- **The Problem It Solves:** Multi-room puzzle platforming is traditionally isolated room-by-room. Actions in Room A rarely resonate systemically with Room D.
- **The Mechanic:** Every clause category possesses an innate acoustic and poetic meter when inscribed into metal:
  - **Antecedents (Conditions)** generate a deep 40 Hz Sub-Bass drone.
  - **Consequents (Actions)** generate a 440 Hz Tenor chime.
  - **Penalties (Liabilities)** generate an 8,000 Hz Treble shimmer.
- If Vera notarizes hazards across consecutive rooms such that their clauses form a specific poetic meter across the district's structural girders (e.g., an **Iambic Heptameter** across 4 rooms):
  - The entire sector locks into **Harmonic Resonance**.
  - A shimmering golden grid emerges through the floorboards.
  - **Systemic Effects of Resonance:**
    1. The Auditor’s metronome is completely silenced; the Auditor cannot enter a room that is currently singing in poetic harmony.
    2. All sworn hazards within the resonance grid consume zero ink maintenance.
    3. Vera’s jump height is increased by $+30\%$ as the floor plates physically spring upward in time with the poetic meter.
  - The player stops viewing the game merely as a platformer or an obstacle course: they become a **Liturgical Architect**, tuning the legal syntax of an entire collapsed world into a singing, harmonious sanctuary.

---

# ARCHITECTURAL IMPLEMENTATION CHECKLIST FOR DEVELOPERS

```
========================================================================================
                         GODOT 4 ENGINE IMPLEMENTATION NODES
========================================================================================

[ ] 1. CharacterBody2D ("VeraController")
    ├── RayCast2D ("LedgeCheckHigh", "LedgeCheckLow")
    ├── Timer ("CoyoteTimer", "BufferTimer", "WallClingFatigueTimer")
    └── Camera2D ("DynamicFramingRig" with exponential lookahead decay)

[ ] 2. Node ("OathEngineMaster")
    ├── SubViewport ("DialNegotiationOverlay")
    ├── ImmediateMesh ("InkSplineTether")
    └── Resource ("TrustLedgerDatabase")

[ ] 3. Area2D ("HazardBase")
    ├── AnimatableBody2D ("MechanicalKinematics")
    ├── Node2D ("DesireScrollAnchor")
    ├── AudioStreamPlayer2D ("AcousticOscillator")
    └── GPUParticles2D ("InkCalligraphyBloom")

[ ] 4. CharacterBody2D ("AuditorMaster")
    ├── NavigationAgent2D ("AStarMacroPathfinder")
    ├── PointLight2D ("InspectionConeLantern")
    └── AudioStreamPlayer ("BPM_MetronomeRhythmEngine")

[ ] 5. Control ("CalfskinLedgerUI")
    ├── GraphEdit ("BlueprintNetworkGraph")
    └── ShaderMaterial ("ParchmentAgingShader")
========================================================================================
```

---
*END OF PART 2: COMPLETE MECHANICS AND SYSTEMS DESIGN*  
*TRUSTWORTHY — A Bureau of Broken Assurances*