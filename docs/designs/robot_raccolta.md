# A robot that collects and sorts sports equipment

* **Author** Antonio D'amelio
* **Status** Approved
* **Date** 2026-12-18
* **References** [Project proposal](../../main.pdf) · [Verification results](../verifica_finale.md)

---

## Overview

A short route can take a long time to find. This classroom simulation lets students see both the actions a robot takes and the work a search algorithm does to choose them. Students can compare searches on the same field, then replay a delivery to see which actions were legal and which action the robot took.

Students enter the number of rows and columns and may specify an item count. Prolog places items at random on a fully visible field, classifies them and plans the entire mission. The Python interface in [view/](../../view/README.md) shows search progress and animates a completed plan one action at a time.

## The Problem

The robot must deliver every recognized item to its own basket in the fewest actions. It can carry 16 space units. A basketball takes 10 and a football takes 5. With both on board, the robot can cross a cell containing a tennis ball but cannot pick it up. The ball takes 2 units and only 1 is free. The robot must make a delivery before collecting it.

A comparison is meaningful only if the searches start with the same positions, obstacles and classifications. Each simulation learns from all [14 examples](../../engine/dataset.pl) and draws its items from those same seven categories. A separate test checks whether a rule can recognize an example withheld during training.

## Goals

| What the student can do | How to check it |
| --- | --- |
| Generate a field and choose a net before planning. | Items occupy distinct free cells. Seven baskets stay fixed. The net runs along midfield, parallel to the short side. Tennis blocks the full segment and volleyball blocks only the two posts. |
| Explain how the robot chooses a basket. | Randomly select an existing example of each requested type. Give the classifier only its size, shape, hole and surface. Check that the predicted category uniquely identifies the expected basket. Select a vortex and check that the view shows the learned condition `forma=allungata`, category and basket. The generator introduces no unknown items. |
| Check that a plan obeys the load limit. | Accept a load of 16 and reject a pickup that would bring it to 17. One deposit unloads all items accepted by that basket and leaves the rest on board. The mission ends with no recognized items on the field or on board. |
| Compare breadth-first search (BFS) and A* fairly. | Run BFS and both A* distance estimates on the same starting state. Completed plans must have the same minimum action count. Show expanded nodes, distinct states, search time and distance preparation time separately. |
| Inspect a plan step by step. | Pause, rewind and resume. Each step restores the robot's position, items, load, remaining capacity and basket counts. The optional state panel shows legal next actions. Replay leaves search totals unchanged. |
| Recognize an incomplete search. | Each run receives the [configured time limit](../../config.yaml), initially 15 seconds. Distance preparation and playback are excluded. Distinguish a timeout from a resource limit or an exhausted search. Keep completed plans available. |

### Learning check · Leave-One-Out

Run this check only in tests. Keep the two examples per category in the dataset unchanged.

1. Hold out one row and learn fresh rules from the other 13. Keep the held-out label separate.
2. Predict the category from the four properties of the held-out row. Count a success only if exactly one category matches and it equals the held-out label.
3. Repeat once per row. Report the number of successes out of 14 and identify any missed, ambiguous or incorrect predictions.

For example, hold out the large football. The rule learned from the remaining rows should classify it as `calcio` from `superficie=a_poligoni`. The [preliminary check](../../engine/README.md#uso-nel-robot-e-limiti) scored 14/14 using the first valid condition in the declared attribute order. This result applies only to these synthetic examples and depends on how ties are resolved.

### First delivery check

Normal runs use a fresh random layout. All searches in a comparison reuse that layout. The following checks supply fixed starting positions directly to the tests so that the expected costs can be reproduced.

On the [5 × 7 field without a net](../../README.md#quanto-costa-un-piano), the robot starts at (3, 4), the vortex lies at (2, 4) and its basket is at (1, 4). Each move, pickup and deposit costs one action.

| Action count | Action | Position | Load | Delivered |
| ---: | --- | --- | ---: | ---: |
| 0 | Start | (3, 4) | 0/16 | 0/1 |
| 1 | Move north | (2, 4) | 0/16 | 0/1 |
| 2 | Pick up the vortex | (2, 4) | 5/16 | 0/1 |
| 3 | Move north | (1, 4) | 5/16 | 0/1 |
| 4 | Deposit the vortex | (1, 4) | 0/16 | 1/1 |

BFS and both A* variants must each return a legal plan of cost four. Reaching the basket takes at least two moves, and pickup and deposit each require one action. Rewinding from step 2 to step 1 must put the vortex back on the field without moving the robot. At step 1, the state panel must show both moving north and picking up the vortex as legal and highlight the pickup.

The [three-item reference cases](../../engine/README.md#misure-del-confronto) extend this check to a free field (18 actions), a tennis net (24) and a volleyball net (21). Only the two net cases keep the same starting positions, so they isolate the effect of net height.

## Non-Goals

* Controlling physical hardware or estimating accuracy on real sports equipment.
* Changing obstacles while the robot executes a plan.
* Comparing search algorithms beyond BFS and A*. Manhattan distance and shortest distances around obstacles are two ways to guide A*.
* Guaranteeing a result within the time limit for every field size.

## Open Questions

* **Calibration** — The [trial limits](#trial-limits-and-field-edits) need measurements on the target machine before they become release defaults.

## Critical User Journeys (CUJs)

| Given | When | Then |
| --- | --- | --- |
| A free 3 × 3 field | The student leaves the count blank, then repeats with zero | The first field contains one item. The second mission ends immediately with zero actions and zero expansions. |
| A 5 × 7 field with a volleyball net and 25 items | The student requests a tennis net | Only 24 positions would remain available. Explain the limit and preserve the previous field. |
| A completed A* run | The student selects **Confronta** and BFS times out | Keep the A* plan available. Show the timeout on the BFS row and allow the remaining comparison to proceed. |
| A complete plan is playing | The student selects **Pausa**, waits longer than the search limit and selects **Riprendi** | Resume from the same step. The search has already finished and its measurements stay unchanged. |
| The vortex has just been picked up | The student steps back and opens **Spazio degli stati** | Restore the vortex and the empty load. Show the legal actions at that step without rerunning the search. |

## Technical Plan (Architecture)

### Responsibilities and data flow

Prolog owns the field, classification, transitions and search. Python handles input, communication and playback. The same Prolog rules govern the actions a planner explores and the choices a student sees during replay.

```text
Python · view/
  griglia.py  <--- field and selected step ---  app.py  <-->  motore.py
                                                                 |
                                                 JSON over stdin and stdout
                                                                 |
Prolog · engine/                                                 |
  config.yaml (project root)  ---------------------------->  main.pl
                                                               |
  +------------------------------------------------------------+
  |
  +-- Field generation  ---> mappa.pl
  +-- Learning          ---> classificatore.pl ---> dataset.pl
  +-- Planning          ---> bfs.pl or astar.pl ---> azioni.pl
  +-- Replay checks     ---> azioni.pl

  azioni.pl ---> mappa.pl (legal moves)
  astar.pl  ---> euristica.pl ---> mappa.pl (grid distances)
```

The [dataset](../../engine/dataset.pl), [classifier](../../engine/classificatore.pl), [map](../../engine/mappa.pl), [actions](../../engine/azioni.pl), [verification results](../verifica_finale.md) and [time limit](../../config.yaml) exist. The planners and heuristic module are implemented. The process interface and Tkinter playback are implemented. A compact table compares the three runs on the same field. The proposed predicate signatures describe their interfaces. A plus sign marks an input and a minus sign marks a result.

| Prolog module | Main interface | Responsibility |
| --- | --- | --- |
| `engine/main.pl` | `gestisci(+Richiesta, -Risposta)` | Read configuration, apply the time limit to each search, send progress and publish one final outcome per search. |
| `engine/classificatore.pl` | `impara(+Esempi, -Regole)` and `classifica(+Regole, +Proprieta, -Classi)` | Learn from the supplied examples. Return distinct matching categories using only the observed properties. |
| `engine/mappa.pl` | `genera(+Righe, +Colonne, +Quantita, +Regole, -Scenario)`, `cambia_rete(+Scenario, +Tipo, -Nuovo)` and `vicina(+Scenario, +Da, +Direzione, -A)` | Generate and validate the field, apply net changes and define legal grid adjacency. |
| `engine/azioni.pl` | `passo(+Scenario, +Stato, -Azione, -Successivo)`, `carico(+Scenario, +Stato, -Unita)` and `obiettivo(+Stato)` | Enumerate legal transitions, compute occupied space and check completion. A supplied action also lets Prolog validate a plan. |
| `engine/bfs.pl` | `bfs(+Scenario, +Inizio, -Esito, -Misure)` | Explore in order of increasing action count. |
| `engine/astar.pl` | `astar(+Scenario, +Inizio, +Stima, -Esito, -Misure)` | Explore in order of estimated total cost using the selected distance method. |
| `engine/euristica.pl` | `prepara(+Scenario, +Metodo, -Stima)` and `stima(+Scenario, +Stima, +Stato, -H)` | Prepare the distances and estimate the actions still required. |

| Python module | Responsibility |
| --- | --- |
| `view/app.py` | Collect inputs, track the active field and requests, control the playback timer and show comparison results. |
| `view/motore.py` | Exchange messages with the local Prolog process without blocking the window. Report malformed replies and process failures. |
| `view/griglia.py` | Draw the grid, net, baskets, robot, items, load and counts from the selected step. |

### Field and classification

1. Read `ricerca.tempo_massimo_secondi` from the project root. A missing file or a value that is not a positive integer must produce a configuration error before any search.
2. Learn one distinguishing condition per class from all 14 examples. A condition must hold for every example in its class and for none outside it. Take the first qualifying condition in the [dataset](../../engine/dataset.pl) declaration order, `taglia`, `forma`, `foro`, then `superficie`. Apply the same rule to the 13 training rows in each Leave-One-Out test. This order resolves a tie within one category. If several categories match an item, report ambiguity.
3. Use one-based (row, column) coordinates. Both dimensions must be at least three. Reserve the start, seven fixed baskets and blocked cells. With `F` remaining cells, accept counts from zero through `F`. An omitted count uses `min(7, F)` under the [field rules](../../engine/README.md#distribuzione-proposta). A three-item demo requests three explicitly.
4. Sample cells without replacement. Give each item a stable ID. A generated item must have exactly one predicted category matching the sampled type. Report inconsistent data before planning so that a classification error cannot silently reduce the mission.
5. Keep an immutable copy of the original field. Start **every** net change from that copy. For tennis or volleyball, require a short side of at least five and compute the start and blocked cells from the [midfield rules](../../engine/README.md#rete-e-movimento). Recalculate free capacity before relocating anything. Reserve all unaffected positions, then move only items conflicting with the new start or blocked cells. Preserve IDs and properties. Verify distinct positions and reachability before committing the change. On failure, keep the active field, revision and results. Removing the net restores the original start and placement.

### State and actions

The scenario holds the dimensions, start, net, blocked cells, baskets, item positions, categories and space requirements. These stay fixed for a comparison. The search state is `stato(pos(Riga, Colonna), A_Terra, A_Bordo, Consegnati)`.

* Keep ground and onboard IDs sorted and disjoint. Sort basket counts by type and omit zeros. For each category, the number on the ground plus the number aboard plus the number delivered must equal its initial count.
* Use the full state to detect repeats. The robot can pick up an item without moving. At the vortex cell the state changes from `stato(pos(2,4), [1], [], [])` to `stato(pos(2,4), [], [1], [])`. The load rises from 0 to 5.
* Try `nord`, `sud`, `est`, `ovest`, `raccogli`, `deposita` in that order. Each action costs one. A move crosses one open cardinal edge. Items and baskets remain passable. Pickup and deposit are optional.
* Use the [space required by each type](../../engine/README.md#carico-misto) to derive the load. Pickup requires a ground item in the robot's current cell and a resulting load of at most 16. Deposit requires the robot to occupy a compatible basket cell with at least one matching item aboard. It unloads all items of that type. Neither action can operate from a neighboring cell. An invalid action produces no successor. The mission ends when both ID lists are empty.

### Planning and comparison

Run the selected search first. **Confronta** requests only the missing configurations on the same field. Each run starts with an empty queue and its own record of visited states. Store the predecessor and action for each best path. Test for completion when removing a valid entry from the queue.

* **BFS** uses a first-in, first-out queue and marks each state when it enters the queue.
* **A\*** prioritizes `g + h`. Here `g` counts actions already taken. Keep a lower cost when found, update the predecessor, reopen the state if needed and ignore obsolete entries. Break equal priorities by insertion order.
* **Both A* variants** use `h = M + |T| + D`. For each remaining item, measure the trip from the robot to its basket via the item if still on the ground. Take the longest such trip as `M`, or zero when finished. Add one pickup per ground item. For each type divide its outstanding count by the maximum number that fits in 16 units, round up and sum these deposit counts as `D`. The three terms bound separate kinds of action. Manhattan distance ignores obstacles. Precomputed shortest grid distances use the same open cells as movement.

Count each generation of successors as one expansion. Count each distinct state once, including the initial state. Skip stale entries when reporting pending states. An empty field returns a zero-cost plan, one discovered state and zero expansions.

### Time and resource limits

| Phase | Check | If the check fails |
| --- | --- | --- |
| Field generation | Validate dimensions, total cells and item count before allocating the grid. | Report the invalid input or exceeded limit. Keep the existing field. |
| Distance preparation | Before building distance tables, check the number of entries required against the preparation budget. A full table from each item and basket can take up to `cells × (items + 7)` entries. | Stop only this run and release partial tables. Preserve the requested method in the result. |
| Search | Apply the same cap on distinct states to BFS and both A* variants. Count the initial state. Check the cap before storing a new state. Reopening an existing state consumes no additional slot. | If adding a new state would exceed the cap, stop and return `limite_stati` with the count and limit. |

The state count limits the number of distinct records. Queue entries and the size of each record also affect memory. Keep completed results in the view so an engine failure leaves them available.

Start a fresh timer for each run after distance preparation and just before queue setup. Include heuristic evaluation and plan reconstruction. Measure distance preparation separately and exclude progress preparation, presentation, message transfer and playback from the search measurement. If the time expires, return `tempo_scaduto` with the applied `tempo_massimo_secondi` value, currently 15. Discard any partial plan. The next run receives its full allowance.

### Messages and playback

Exchange one JSON object per line. The table proposes names for the requests. Each request and reply carries a request ID and a field revision. Include the step number for replay queries. Only apply a reply to the matching active request, field and step. Keep diagnostics separate from the JSON output.

| Request | Input | Result |
| --- | --- | --- |
| `genera` | Rows, columns and optional count | Validated field and initial state, or an input error |
| `rete` | Current field with original placement and requested net | Updated field and initial state, or a reason to keep the previous field |
| `cerca` | Displayed field, initial state, algorithm and distance method for A* | Progress counts, then a final outcome with measurements and a plan on success |
| `successori` | Field, displayed state and step number | Legal actions and their resulting positions and loads |

### Automatic timeout and playback controls

**Avvia** starts a search. The window remains responsive while Prolog computes the plan. **Pausa** and **Riprendi** control only the playback timer. **Nuovo campo** returns to field setup when the calculation has finished. There is no manual stop command.

Prolog processes one request at a time. Each search publishes exactly one final outcome. On timeout, release the temporary search data, report `tempo_scaduto` with the applied limit and allow the next comparison run to start with a fresh timer. Python ignores late progress and duplicate results for closed requests.

During planning the robot stays at the start. On success Prolog reconstructs the plan and verifies each transition. It supplies the initial state and one resulting state per action, including occupied space, remaining space and basket counts. Python replays these states and requests legal alternatives only when needed. A four-action plan has five displayable states.

Distinguish `tempo_scaduto`, resource limits and process failure from `senza_soluzione`, which requires an exhausted queue. Only complete plans can be replayed. A successful field change clears old plans, statistics and prepared distances. A rejected edit leaves them intact. Flag different costs among completed valid plans even if their action sequences differ.

Check the message type, required fields and field revision before applying an event. Report malformed messages or a lost connection to the student. A slow or disconnected process must leave the window responsive and completed results accessible for the same field.

## Alternatives Considered

The comparison asks two questions. How much work does a search save when it estimates the remaining cost? How does accounting for the net affect that estimate?

### A. Add IDDFS and IDA* to the comparison

Iterative deepening can reduce the memory used to store pending paths. IDDFS repeats a depth-first search with increasing depth limits. IDA* raises a limit on estimated total cost. Both can revisit states in successive passes.

**Rejected by author** — Two additional planners would require separate checks for repeated states, cutoffs and expansion counts. With unit action costs, BFS already gives a minimum-cost baseline on small fields. Running A* twice on the same field changes only the distance estimate. This makes the effect of that estimate easier to measure.

The [tennis reference case](../../engine/README.md#misure-del-confronto) illustrates the distinction. All three prototype runs found a 24-action plan. BFS expanded 738 nodes, A* with Manhattan distance expanded 238 and A* with grid distances expanded 198. Preparing grid distances takes time, so report that time separately before drawing conclusions about speed. The future Prolog runs will supply their own measurements.

### B. Look up the exact training row

An exact lookup is simple and would handle all items generated by the current simulator. It also provides a way to inspect the labels in [dataset.pl](../../engine/dataset.pl).

**Rejected by author** — Every row in this dataset has a distinct combination of properties. Removing the large football leaves no exact match for it. A rule learned from the remaining examples can still recognize its polygon pattern. The [Leave-One-Out check](#learning-check--leave-one-out) tests that distinction without adding items to the simulation.

### C. Learn rules that combine several properties

A rule combining shape and hole size could separate categories that share one property. It would also require testing combinations and deciding which equally successful rule to keep.

**Rejected by author for this dataset** — Each of the seven categories already has a single property that covers its examples and excludes the other categories. The marker and hoop share a circular shape but differ in hole size. Revisit combined rules if a new example removes the last distinguishing property of a category. The [learning check](#learning-check--leave-one-out) records how attribute order affects the current result.

### D. Recompute legal actions in Python

Computing the alternatives in the view would avoid a message exchange each time a student inspects a state. It would also create a second copy of the movement, capacity and deposit rules.

**Rejected by author** — A change to the Prolog rules could leave the display offering an illegal action. For example, at a load of 15/16 the robot can cross the tennis ball's cell but cannot pick it up. Both the planner and the state panel must reach that conclusion from the same rules. Python can replay the stored states locally and request alternatives from Prolog only when the panel needs them. A delayed reply must match the current field, request and step before it appears.

## Detailed Implementation Plan

The test suite is archived separately. Paths under `tests/` refer to the development copy.

Build the smallest complete delivery first. A working first milestone means that Prolog can classify the vortex, find the four-action plan with BFS and replay it to an empty field and load. This isolates errors in the rules before adding heuristic search or animation.

### Target files and build order

The paths below are relative to the project root. Keep [engine/dataset.pl](../../engine/dataset.pl) unchanged. Steps 1–8 including the shared search support in `engine/ricerca.pl` in step 5 are implemented. No files need deletion.

| Order | File and action | Work and completion check |
| ---: | --- | --- |
| 1 | Create `engine/classificatore.pl` | Implement `impara/2` and `classifica/3` from the [module table](#responsibilities-and-data-flow). Read the allowed properties from the dataset. Derive conditions only from the examples passed to the learner so a withheld row cannot affect its own prediction. Report a class with no distinguishing condition. |
| 2 | Create `engine/mappa.pl` | Implement `genera/5`, `cambia_rete/3` and `vicina/4`. Keep the [basket positions, sampling rules and net geometry](../../engine/README.md#posizioni-proposte) in one place. Expose a validation path for fixed test fields that skips random sampling. Use grid reachability to check all required positions. |
| 3 | Create `engine/azioni.pl` | Define the seven item sizes once. Implement `carico/3`, `passo/4` and `obiettivo/1`. Build a fresh ordered state for each legal action. Let both planners, plan verification and the state panel call these same predicates. |
| 4 | Create `engine/bfs.pl` | Implement `bfs/4` with a FIFO queue and a map from state to predecessor and action. Mark states when enqueued. Reconstruct the path from the first dequeued goal. Return the plan and the common [search measurements](../../engine/README.md#misure-del-confronto). |
| 5 | Create `tests/test_engine.pl` | Start the Prolog tests with the classifier, map, transitions and vortex delivery. Keep the fixed fields here. Extend this suite as each remaining engine module is added. |
| 6 | Create `engine/euristica.pl` | Implement `prepara/3` and `stima/4` using the [shared estimate](../../engine/README.md#euristica). Manhattan needs no distance tables. For grid distances, run a grid visit from each distinct item position and relevant basket. Reuse the results within that run. |
| 7 | Create `engine/astar.pl` | Implement `astar/5`. Order the priority queue by estimated total cost and insertion sequence. Record best cost and predecessor together, discard obsolete entries and reopen only on strict improvement. Run the same fixtures through both distance methods. |
| 8 | Update [config.yaml](../../config.yaml) | Keep the existing timeout and cell ceiling. Add the two remaining positive integer ceilings listed below so trials can change limits without editing the planners. |
| 9 | Create `engine/main.pl` | Resolve configuration relative to the module. Validate requests, dispatch the four operations, reset limits for each run, and serialize results. Replay every complete plan through `passo/4` and check its final state before publishing it. |
| 10 | Create `view/motore.py` | Launch the local engine with Python's `subprocess` module. Encode and decode lines with `json`. Keep pipe I/O off the window thread, drain diagnostics separately and deliver events through a queue. Close the child process when the window closes. |
| 11 | Create `view/griglia.py` | Draw square cells, obstacles, items, baskets and the robot on a Tkinter canvas. Follow the [visual guide](../../view/README.md#visualizzazione). Scale positions with the window and preserve the original one-based grid coordinates in messages. |
| 12 | Create `view/app.py` | Build the input form, net selector, search controls, load indicator, state panel and results table. Poll the event queue and advance replay with the Tkinter timer. Keep completed plans keyed by field revision, algorithm and distance method. |
| 13 | Create `tests/test_view.py` | Use Python `unittest` and simulated replies to check input handling, late events and replay without opening a window. Verify that stepping back restores the whole displayed state and preserves search counts. |
| 14 | Create `tests/test_integration.py` | Start the actual Prolog process through `view/motore.py`. Check the message sequences below, timed-out runs and recovery. Use temporary test settings so the project configuration remains intact. |
| 15 | Update [engine/README.md](../../engine/README.md) | Record the implemented predicate contracts, message fields, configuration, test commands and measured limits. Clarify that hole size separates marker and hoop in the current rules. Keep prototype and Prolog measurements separate. |
| 16 | Update [view/README.md](../../view/README.md) | Document the controls, what each result means and how the interface handles late replies, timeouts and process failure. |
| 17 | Update [README.md](../../README.md) and [verification results](../verifica_finale.md) | Put prerequisites, launch instructions and the first demonstration in the README. Record the automatic timeout behavior and evidence for the final limits in the verification results. |

### Runtime and data contracts

Use Python 3 with Tkinter, `subprocess`, `threading`, `queue`, `json` and `unittest`. Before the first engine test, check that SWI-Prolog is on the executable path and can load its JSON, YAML, association map, heap and PlUnit libraries. Prolog reads YAML directly. Report any missing dependency before starting the application.

Use the [four requests](#messages-and-playback) over UTF-8 standard streams. Python assigns a unique request ID. The engine echoes it with the original request revision on every correlated event. Use a single writer for complete JSON lines and flush each event. Keep protocol data separate from diagnostics.

| Data | Required content and checks |
| --- | --- |
| Request | `id`, `revisione`, `operazione` and `dati`. Begin at revision zero. For generation, omit `quantita` when blank and send the integer zero when explicitly entered. Reject unknown operations, invalid types and out-of-range values before dispatch. |
| Scenario | Dimensions, start, net, blocked cells, baskets, original and active item positions, stable item IDs, properties, categories and sizes. Send back the displayed scenario for each comparison. A successful field change returns a separate `nuova_revisione` and the seven learned rules. Commit it only if the request and previous revision still match. |
| Search | Supply the initial state, `bfs` or `astar`, and for A* either `manhattan` or `reale`. Each run starts with its own queue, counters and timer. Queue comparison runs one at a time. |
| Progress | Include the request ID, revision, phase, expanded nodes, distinct states and live pending states. Discard outdated progress. A late reply must never move the robot. |
| Final result | Include the request ID, revision, outcome, available measurements and any limit reached. On success include the ordered actions and one more state than actions. Only complete plans have a cost. |
| Replay | A request for alternatives includes the displayed state and step. Apply its reply only at that step of the same plan. Pausing and resuming playback are local actions in Python. |

#### JSON contract and classification evidence (M2, M3)

Use the archived vortex exchange as a parsing fixture for both processes. Each line is a separate message. The layout is a possible random outcome. Tests inject this layout directly. Timing values are illustrative. Short runs can finish without progress. The last line represents the response to an invalid JSON line.

Requests carry positive integer `id`, nonnegative integer `revisione`, string `operazione` and object `dati`. Replies replace `operazione` with `evento` (`progresso`, `risultato` or `errore`). Check both identifiers before applying any event. Only successful generation and net changes add top-level `nuova_revisione` equal to the base plus one. Commit the new field and revision atomically, starting at 0 → 1. Reject duplicates. An error keeps the previous revision, plans and statistics.

| Operation | Request data | Result data |
| --- | --- | --- |
| genera | Integer `righe`, `colonne`, optional integer `quantita` | `scenario` and initial `stato` |
| rete | `scenario` and `rete` string (nessuna, tennis, pallavolo) | Same shape as genera. Preserve original positions, IDs and rules. |
| cerca | `scenario`, initial `stato`, `algoritmo`, plus `metodo` only for astar | `esito`, `misure` and success or limit fields below |
| successori | `scenario`, displayed `stato` and zero-based integer `passo` | Echo `passo` and return `alternative`, an array of action, resulting position and load records. Discard if the plan or step changed. |

Positions are one-based integer pairs. A scenario contains dimensions, active start, net type, blocked positions, baskets by category and an array of items with integer IDs and sizes, original and active positions, category and four string properties. Recover the original start from the field dimensions. Prolog sends `regole` once per scenario, mapping each category to its learned attribute and value. Python displays that entry and the matching basket on selection. Never infer a rule from a label in Python.

A state contains a position, sorted arrays of ground and carried IDs, delivered counts by category (omit zeros), occupied and free units. Actions use the six names in State and actions. Progress data contains string `fase` (precalcolo or ricerca) and nonnegative integer counters `espansi`, `distinti` and `pendenti`. Measurements add nonnegative durations in milliseconds. Only `successo` includes `azioni`, `stati` and integer `costo`. Other outcomes are `senza_soluzione`, `tempo_scaduto`, `limite_stati` and `limite_distanze`. For a limit include `limite` with the applied integer threshold and `chiave` with its YAML name. Return available measurements only. Invalid requests receive one error with string `codice` and `messaggio`. Use null identifiers when the envelope cannot be parsed. Never commit an uncorrelated result.

#### Engine failure (M5)

On malformed output, unexpected EOF or child exit, mark that process generation closed once. Ignore later events from it. Close pending requests with one local failure each, clear queued comparisons, restore controls and show a single error. Stop and reap the child off the window thread. Preserve the active field and completed plans for local replay. On the next explicit request launch a new process and supply the full scenario when required. Never retry a failed operation automatically. A valid input rejection leaves the connection open. Normal window closure suppresses recovery.

### Trial limits and field edits

These are proposed starting values for development. All four settings are active and pending calibration.

| Setting under `ricerca` | Trial value | Boundary to test |
| --- | ---: | --- |
| `tempo_massimo_secondi` | 15 | Give each run the full interval. Force a timeout with a one-second test setting. |
| `massimo_celle` | 900 | Covers the 30 × 30 upper end of the geometry checks. Reject a 30 × 31 field before creating the grid. |
| `massimo_distanze` | 100,000 | Before preparation, multiply grid cells by distinct distance sources. Reject a table larger than the allowance and leave Manhattan available. |
| `massimo_stati` | 100,000 | The seven-item reference case exceeded 59,000 BFS expansions. Measure distinct states separately. With a test limit of two, reject the third distinct state. |

Check memory use and elapsed time on the small fixtures and the seven-item field before adjusting limits. An expansion count alone cannot predict memory use. If a limit stops a run, record the reason and preserve completed plans.

For random fields, use the [relocation rules](../../engine/README.md#prova-della-mappa). Reserve every unaffected position first. Process displaced IDs from lowest to highest. Assign each the first free cell scanning rows from top to bottom and columns from left to right. This can move an item far from its original position. The fixed comparison tests supply their own coordinates, including the basketball at (3, 3) in both net cases.

### Search timeout

For each `cerca` request, `main.pl` applies the configured deadline from queue setup through plan reconstruction. Distance preparation runs before this deadline starts, so the total wait may exceed the configured interval. If the deadline expires, return no partial plan or cost. Keep successful results from the same field. Python can continue reading progress messages while Prolog runs without a second Prolog thread for user commands.

#### Progress isolation (M1)

Keep one sequential request handler and one dedicated output thread. The search updates a single replaceable counter snapshot per run. The writer samples it at most once every 100 ms and performs JSON preparation, writing and flushing outside the timed goal. Never hold a shared lock during I/O. The search never waits for the writer. On completion clear pending progress and queue one nonreplaceable final event outside the deadline. Finish any in-flight line before the final line. Do not start another run until the final line drains. A broken pipe ends the session.

#### Integration checks (M1–M5)

1. Stall the reader long enough to fill a small test pipe with progress. Resume reading. Check complete lines, unchanged solution cost, a single final event and a fresh deadline. Measure the timed search separately from delivery.
2. Select both vortex examples and inspect the same learned rule and basket after a net edit. Decode the shared fixture in both languages. Replay a duplicate result and a rejected edit without changing the displayed field.
3. For M4 copy the engine and adjacent root YAML into a temporary project tree. Set the copy to one second. In the test harness wrap the first BFS call inside the timed goal with a two-second sleep. Keep the production planner unchanged. Require exactly one `tempo_scaduto`, limit 1, no cost or plan, and a playable earlier A* plan. Start a fresh run with a full second and check success on the fixed vortex. Verify the original YAML is unchanged.
4. Inject a malformed reply and separately terminate a busy child followed by EOF. Check one notification, idle controls, replay of the previous result and a successful new request after restart.

### Verification plan

| Stage | Acceptance criteria |
| --- | --- |
| Environment | Check Python, Tkinter and SWI-Prolog locally. Load every module and its dependencies before testing. Verify that launching from another directory still finds the configuration. |
| Prolog tests | Run the PlUnit suite in `tests/test_engine.pl`. Check all 14 held-out examples, empty fields, exact and excessive loads, selective unloading, repeated states, both net orientations, rejected edits and restoration of the original field. |
| Optimal plans | Replay each returned action. Require costs 0 for an empty field, 4 for one vortex and 18, 24 and 21 for the [three fixed layouts](../../engine/README.md#misure-del-confronto). Accept different legal optimal paths. Check the estimate is zero at the goal and falls by at most one per legal action on the small cases. |
| Interface and integration | Run Python test discovery under `tests/`. Test malformed replies, outdated revisions, rewind during a pending alternatives request, a forced timeout during BFS, a fresh run after timeout and a playback pause longer than the search limit. Verify one final outcome per search. |
| Classroom demonstration | Generate a random 5 × 7 field with three items. Play, pause, rewind and compare on that same field. Changing the net must invalidate old results only after validation succeeds. Use the fixed cases for exact cost claims. |

---

*Drafted with EGM*
