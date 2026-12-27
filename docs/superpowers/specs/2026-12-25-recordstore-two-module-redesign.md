# RecordStore two-module core redesign

- Date: 2026-12-25
- Status: Draft architecture and implementation contract
- Target: `main` at `f9d7295095c4ea63d695524c8526fb798ba54f50`
- Related work: merged PR #82; separate, still-open audit PR #85
- Intent: replace accumulated infrastructure with a simpler, more secure, more predictable RecordStore while retaining production-grade persistence guarantees.

## 1. Objective

Rebuild RecordStore around a deliberately small installation surface, a fully reviewed implementation, a simpler newcomer configuration path, a reworked scheduler, and one bounded cross-server messaging design.

The installed RecordStore package must contain exactly two public ModuleScripts:

1. `RecordStore.luau` — persistence engine, session ownership, scheduler, optional transient messaging, and the complete public RecordStore API.
2. `RSConfig.luau` — declarative, beginner-editable configuration only.

Internal helpers, types, scheduler structures, codecs, adapters, and transport implementation remain private inside `RecordStore.luau`. Tests, benchmarks, CI, and engineering documents remain in the repository but are not installed as additional runtime ModuleScripts. The application may have its own bootstrap Script; that is not a third RecordStore ModuleScript.

This is a deliberate public-API redesign. The final API must be easy to install and understand, but it must not trade away durable correctness, session ownership, validation, observability, or failure recovery.

## 2. Confirmed baseline and scope

The target is the current merged `main`, not the old PR #82 source branch and not PR #85's stacked audit branch.

- Main commit: `f9d7295095c4ea63d695524c8526fb798ba54f50`.
- Original main baseline `RecordStore.luau`: 26,437 newline-terminated lines, approximately 1.07 MB, SHA `42ecfa7033c4209b28ab6fc43b1a93895c777c9c`.
- The current installation tree includes PlayerData, PlayerDataCore, IntegerInfinityValue, CodeNumFormatter, CodeNumValue, RecordStore, RecordStore V2 and acceleration/migration/maintenance/outbox adapters, plus a separate CodeNum module.
- PR #82 is merged. PR #85 remains a separate draft audit and must not be rewritten, closed, or used as the base for this branch.

The implementation must first inventory all current modules, exported APIs, call sites, tests, Rojo mappings, persisted key/envelope formats, and documented compatibility promises. The inventory is authoritative for deciding what is consolidated, removed, migrated, or retained.

### 2.1 Capability map

These are internal capability boundaries, not separately installed ModuleScripts. They all live in the two-module public package.

| Capability ID | Responsibility | Depends on | Destination |
|---|---|---|---|
| config | Defaults and consumer-editable settings | — | `RSConfig.luau` |
| persistence | Open/load, validate, mutate, snapshot, save, close | config | `RecordStore.luau` |
| ownership | Session lease, fencing generation, renewal, takeover, release | persistence | `RecordStore.luau` |
| scheduler | Request governor, queueing, priorities, retries, lifecycle | persistence, ownership | `RecordStore.luau` |
| transport | Transient cross-server publish/subscribe and local dispatch | config, ownership | `RecordStore.luau` |
| compatibility | Envelope codecs, schema migration, supported legacy decoding | persistence | `RecordStore.luau` |
| diagnostics | Typed failures, bounded metrics, health/diagnostic snapshots | all core capabilities | `RecordStore.luau` |

Build order: baseline/invariants → config and public types → persistence and ownership → scheduler/governor → cross-server transport → compatibility and diagnostics → two-module packaging and migration → full regression and platform acceptance.

No dependency cycle is permitted. Internal capability boundaries must remain visible through private types and local functions even though they are not separate ModuleScripts.

## 3. Two-module installation contract

### 3.1 `RecordStore.luau`

This is the only RecordStore runtime implementation ModuleScript. It owns all private implementation details and exports the stable public API. It must not dynamically discover modules or require a collection of hidden sibling modules.

The final public API should expose only supported user operations. Internal scheduler internals, raw queues, lease tokens, fencing data, mutable caches, and protocol state must not be writable by consumers.

### 3.2 `RSConfig.luau`

This file is a declarative configuration table. It is intended to be easy for a newcomer to open and edit.

It may contain:
- DataStore name, scope, and key prefix;
- default profile/template data and schema version;
- autosave and session-lease timing;
- bounded retry and request-concurrency settings;
- scheduler policy defaults and safe priority weights;
- optional cross-server messaging enablement, namespace, and rate limits; the fixed eight-shard topology is an internal constant;
- supported value/shape/size limits.

It must not contain:
- service initialization or calls to Roblox services;
- session state, mutable runtime registries, queues, tasks, or connections;
- persistence logic, callbacks that execute effects, or scheduler implementation;
- user credentials, API keys, or secrets;
- duplicated validation logic.

RecordStore validates and normalizes the configuration once at startup. Invalid settings return a precise configuration error and fail closed; they are not silently clamped unless the field's documented contract explicitly defines clamping. The runtime uses an immutable normalized snapshot so live settings cannot change underneath active leases or in-flight work.

### 3.3 Newcomer experience

The expected installation should require a developer to add two ModuleScripts, edit a short configuration table, and call a small documented RecordStore API from their own server bootstrap. No separate PlayerDataCore, IntegerInfinityValue, CodeNumValue, CodeNumFormatter, mailbox, scheduler, or messaging ModuleScript should be required to use the core persistence API.

Player-specific leaderstats, ValueBase mirroring, GUI presentation, and game-specific data binding are application concerns. They must not force extra RecordStore runtime modules. The new design must provide plain-data examples and a short migration guide for games that currently use PlayerDataCore.

CodeNum must not become a mandatory runtime dependency of RecordStore. Extended-precision values may be stored using an application-owned, explicitly versioned representation. If CodeNum compatibility is retained, it must be an optional codec seam with no hidden ModuleScript requirement; old persisted values must not be silently rewritten or misinterpreted.

## 4. Explicit feature removals

Remove the following features and their implementation, public exports, adapters, migration logic, tests that only exercise the removed API, and README instructions:

1. Embedded durable Mailbox V2 and its legacy mailbox migration/import surface.
2. Transactional inbox and inbox receipt APIs.
3. General-purpose idempotent profile transaction APIs and their durable transaction receipt ledger.
4. Transactional outbox APIs, dispatch workers, outbox-to-mailbox delivery, and associated consumer adapters.
5. Mailbox-only cross-server wake-up and MemoryStore acceleration queues. The only permitted MemoryStore messaging use after this removal is the single shared, non-durable publish-budget reservation described in Section 5.3; it is not a wake-up queue, routing cache, ownership store or persistence dependency.

### Persisted v3 sidecar preservation carveout

Retiring the public inbox, generic transaction, and outbox writers does not retire or invalidate data that earlier RecordStore versions already stored in profile envelope implementation-version-3 `sidecars`. Keep the existing strict decoder and validators for `inbox_receipts`, `transaction_receipts`, and `outbox_events`; clone and preserve every recognized field unchanged through Open, save, lease renewal, close, reconciliation, and any normal profile write. Do not reject a profile merely because it contains these old sidecars, and do not silently drop, rewrite, prune, or delete them. New public writers for these retired features remain absent. Any future sidecar conversion or deletion requires a separate, explicit retention/migration decision and compatibility tests.

These are not to be reintroduced as renamed abstractions, hidden submodules, compatibility wrappers, or a replacement generic queue. This prohibition does not remove the existing legacy per-profile `RecordStoreQueue` APIs, formats, callbacks, or freeze/retirement-marker checks; those remain a separate supported surface until a separately approved migration.

### 4.1 Preserve essential persistence idempotency

Removing the unused *business transaction feature* does not mean removing correctness-critical idempotency from the persistence engine.

The following remain mandatory:
- stable operation IDs for a save/renew/release attempt when needed for reconciliation;
- replay-safe, deterministic, non-yielding `UpdateAsync` transforms;
- conditional mutation by current session token, fencing generation, and expected revision;
- duplicate-safe lease renewal/release state transitions;
- ambiguous-write reconciliation;
- idempotent shutdown and cleanup;
- protection against applying a stale writer's snapshot after a newer owner has acquired the key.

Do not implement a general user-facing `TransactionAsync` or receipt ledger under a different name. Core persistence idempotency exists only to make the storage and session state machine correct.

### 4.2 Other optional subsystems

Do not silently delete unrelated capabilities solely because their implementation currently lives in RecordStore or RecordStoreV2. Audit each non-target optional subsystem against real callers and documented consumers. Keep a capability only when its contract is understood, its consumer/value is established, and it can be kept inside the two-module install surface without weakening core clarity. Otherwise list it as explicitly removed or deferred, with migration consequences and tests. No dangling public exports or dead adapters may remain.

## 5. Cross-server messaging replacement

Replace the current fragmented messaging, mailbox-wakeup, and stream-wakeup adapters with one cohesive, private, optional cross-server transport inside `RecordStore.luau`.

### 5.1 Purpose and trust model

The transport is for transient server-to-server signals such as:
- notifying a server that a player's session may need to be released or rechecked;
- signaling that local state may be stale and should be refreshed;
- bounded application-defined notifications where best-effort delivery is acceptable.

It is not a durable queue, transaction coordinator, remote procedure call system, session authority, or proof of delivery.

DataStoreService remains the only durable source of profile truth. A message may ask a server to re-check or accelerate a state transition. The receiving server must validate its own local state and use the authoritative DataStore conditional operation before changing session ownership. A message can never grant a lease, release another server's lease, commit a profile mutation, confirm a save, or authorize a purchase.

### 5.2 Transport topology

Use Roblox MessagingService as the transport, with exactly 8 fixed topic shards for the single process-wide namespace used by one RecordStore server process. The limit is eight subscriptions total per server, not eight per config or namespace.

- The first active messaging-enabled Record claims the process-wide namespace. Every later messaging-enabled Record must use that same validated `message_topic_prefix`; a different namespace is rejected for messaging before any additional subscription is created. Do not create another shard set for a second config. A server that needs multiple DataStore configurations must give them one shared messaging namespace.
- Topic names are deterministic: validated namespace plus a shard index from 0 through 7. They never include a profile key or per-profile hash.
- The process-wide router owns at most eight `RBXScriptConnection` subscriptions in total. It shares them across all local Records and tears them down through one lifecycle manager.
- Route a targeted notification to a deterministic shard derived from SHA-256 of the store/scope/physical-key identity tuple. Carry the full fingerprint in the envelope for local routing.
- A server keeps at most one MessagingService subscription per shard while it has one or more local records registered on that shard. The local routing table is keyed by the profile fingerprint.
- Disconnecting one record removes only its handler. The shared connection remains until its last local handler leaves.
- Keep the shard count fixed inside the implementation; do not expose a newcomer configuration knob that can multiply topic/subscription use.
- Avoid dynamically creating unbounded topic names or one connection per profile.
- Do not require MemoryStoreService for profile persistence, open/save/lease/close, or the local scheduler. A narrowly scoped shared MemoryStore quota governor is allowed for best-effort messaging only; it is optional to the persistence path, bounded, non-durable, and strictly advisory. If that coordinator is unavailable, messaging is deferred/dropped while profile persistence continues.

With one namespace, the transport uses at most 8 local subscriptions per server. The topic namespace length is validated so the shard suffix stays within the current Roblox 1–80 character topic-name limit. Subscription attempts are separately bounded and backed off; with only eight fixed shards, one server remains well below the documented subscription allowance. Publish admission is governed separately from DataStore request budgets and from callback concurrency.

### 5.3 Envelope and validation

Every message must use a versioned, bounded envelope with fields equivalent to:
- protocol version;
- message ID;
- message kind;
- namespace/experience identity;
- sender JobId and place identity;
- target shard and optional target JobId/opaque profile fingerprint;
- creation time and expiry time;
- optional monotonic sender sequence or generation;
- small, explicitly typed payload.

Never publish raw profile keys, session tokens, fencing tokens, personal data, or full profile payloads. Use a SHA-256 profile-routing fingerprint for correlation. Application message payloads are visible to every server subscribed to the same shard, so callers must not send secrets or personal data.

MessagingService does not provide application-level sender authentication. Treat every received field, including sender JobId/place identity, sequence, message ID, target fingerprint, message kind and payload, as untrusted input. Do not claim that a message is authenticated or authorized. A per-profile session token stored in the same DataStore is not a secret from other servers in the same experience, because those servers may also read the authoritative record.

A message is only an advisory wake-up hint. It may cause a local handler to read the authoritative DataStore record again and run the existing normal fenced state transition. The receiver must independently validate its current owner token, fencing generation, expected revision and legal state before any mutation. A message by itself can never grant or release ownership, commit data, or bypass DataStore reconciliation.

Validate the entire received envelope at runtime: primitive types, exact allowed fields, schema/version, identifier lengths, finite timestamps, expiry, target identity, message kind, nested payload size, and total encoded byte size. Reject malformed, oversized, stale, unknown-version, or unauthorized messages before dispatch. Type annotations alone are not runtime validation.

The implementation must enforce the currently documented MessagingService message-size ceiling and topic-name bounds. The v2 profile message envelope must also have an explicit maximum TTL, the fixed 8-shard namespace topology, and a bounded deduplication ring per subscribed shard.

**Use a shared experience-wide publish governor, not only per-server buckets.** The documented limits are not just per-server sends: they also include per-topic receives and an experience-wide receive ceiling. Engine MessagingService and the Open Cloud Messaging API share those quotas. A local per-server bucket cannot bound aggregate inbound messages when many servers publish to the same shards, and it cannot account for Open Cloud publishers.

The first implementation should use one private, experience-wide MemoryStoreHashMap budget key shared by every RecordStore server and namespace, with a conservative ceiling of 20 publish reservations per 60-second window across all eight shards combined. It must not be twenty per shard, per namespace, or per server. This cap is deliberately far below the published limits and leaves room for unrelated publishers. A short TTL cleans up the counter. Each successful `MemoryStoreHashMap:UpdateAsync` consumes at least two MemoryStore request units, so 20 successful reservations cost at least 40 request units per minute before contention/retries. The current game-level MemoryStore API quota is `1000 + 120 * concurrent users` request units per minute; all MemoryStore users in the experience share this budget, and contention can consume additional units. This is an upper-bound cost to account for, not a fixed reserve guaranteed by Roblox. If it competes materially with existing MemoryStore consumers, lower the message reservation ceiling or disable hints. Reserve capacity with MemoryStoreHashMap:UpdateAsync; its transform captures the window identity before the call, performs only a bounded deterministic counter transition, returns nil when the budget is exhausted, and has no side effects. Do not publish unless the reservation is confirmed. A denial, ambiguous result, timeout, MemoryStore failure or throttle means the hint is deferred/dropped; it must never block or downgrade DataStore persistence.

The shared counter is only an advisory governor for this library's own publishes. It cannot observe or reserve capacity for external Open Cloud publishers or other systems in the experience, and the platform quotas remain authoritative. Handle MessagingService throttling and publish errors as normal best-effort outcomes with bounded backoff/coalescing; do not claim the governor guarantees delivery or guarantees that other publishers cannot consume the remaining quota. Keep local callback admission separately bounded. Recheck all values against current official documentation before implementation because platform limits can change.

### 5.4 Delivery semantics

Roblox documents MessagingService as best-effort; delivery is not guaranteed and is typically within 1–2 seconds. The transport must explicitly expose that limitation.

- A successful `PublishAsync` means the backend accepted the publish call; it does not prove that every intended server received or processed it.
- A thrown/ambiguous publish result is `unknown`, not proof that nothing was sent.
- Messages may be delayed, duplicated, reordered, or lost.
- Do not promise exactly-once delivery or global ordering.
- Use bounded per-process deduplication by message ID and expiry to suppress common duplicates; this is an optimization, not a durable correctness guarantee.
- Use sequence/generation checks for freshness where a message can be superseded.
- Handlers must be bounded, error-isolated, and prevented from blocking the MessagingService callback.
- Any retry must reuse the same logical message ID and remain safe if the previous publish actually reached the backend.
- A periodic authoritative reconciliation path must remain available wherever loss of a signal could otherwise prevent progress.

### 5.5 Backpressure, lifecycle, and observability

The transport must have:
- a bounded outbound queue and explicit capacity/backpressure results;
- the shared experience-wide MemoryStore publish reservation governor specified in Section 5.3; a local per-server token bucket may additionally smooth bursts but cannot replace shared coordination;
- bounded coalescing only for message kinds whose semantics explicitly permit it;
- bounded in-flight publishes and subscriptions;
- bounded deduplication history with expiry and amortized cleanup;
- bounded callback concurrency and callback duration policy;
- controlled subscription retry/backoff with jitter;
- clear Start/Stop/Close semantics;
- disconnect/cancellation of all owned connections and tasks during shutdown;
- counters for publish attempts, confirmed backend accepts, unknown outcomes, rejects, received messages, duplicates, expired/malformed messages, queue depth, callback failures, and dropped/coalesced hints.

Telemetry must not expose raw profile identifiers or secrets. The transport must degrade safely when MessagingService is unavailable: local persistence and lease recovery continue without it.

## 6. Scheduler and request governor redesign

The scheduler is not receiving a cosmetic priority tweak. Its state model, admission policy, selection behavior, retry behavior, and fairness guarantees are to be redesigned and tested.

### 6.1 Work classes and priority

Separate *work class*, *priority*, *deadline*, and *durability criticality*. They are not interchangeable.

Required classes:
- **Critical internal persistence:** lease renewal, session release, and other explicitly approved correctness-critical persistence work. This is library-owned and cannot be requested by arbitrary public callbacks.
- **Interactive:** operations directly blocking a player-facing open/load or explicit user action.
- **Normal:** ordinary saves and normal application work.
- **Background:** non-urgent maintenance and reconciliation that can be delayed within a declared bound.

Maintenance may be a separate sub-class or policy within background. The policy must specify the exact mapping.

Priority changes selection order only; it never changes authorization, persistence semantics, or access to reserved critical capacity. No public option may elevate arbitrary work into the critical class.

### 6.2 Selection and fairness

Use a measured, explainable bounded scheduler. Start from a simple reference selector and prove semantics before adopting indexes or more complex data structures.

The design must address:
- per-owner fairness and maximum active/in-flight limits;
- request-budget estimates and separate read/write headroom;
- hard reserved capacity for critical persistence;
- interactive latency without permanently starving background work;
- weighted/cost-aware deficit round robin or a demonstrably simpler equivalent;
- bounded age promotion and deadline influence;
- deterministic tie-breaking and FIFO where promised;
- explicit retry-wait state and retry budget/tokens;
- bounded queue size and overload/rejection policy;
- unresolved dependencies only if the retained public API requires them;
- stale callback completion after cancellation, close, or generation change;
- shutdown draining and deadline behavior.

Do not blindly replace dynamic queue scans with a heap. Queue readiness, owner capacity, budgets, retry state, age, deadlines, priority inheritance, and fairness can change while an item is queued. Every index requires complete invalidation and differential tests.

### 6.3 Required work state machine

Use explicit states equivalent to:
`queued → running → completed | failed | unknown | cancelled | expired`,
with a separate `retry_wait` transition only when the callback can prove the operation did not commit and retry is safe.

A thrown callback or lost response that could follow a side effect becomes `unknown`, not an automatic retry. A stale callback must not publish completion into a newer queue generation. Every terminal path releases admission reservations and owner accounting exactly once.

### 6.4 Rework of current scheduler

Review every current scheduler and dispatcher function, including policy validation, admission, observation windows, due/retry scheduling, dependency state, candidate selection, DRR accounting, priority inheritance, queue indexes, terminal history, shadow/replay logic, metrics, dispatcher lifecycle, and request-governor integration.

Remove complexity that no longer serves a retained requirement. Preserve any feature only with an explicit contract and regression evidence. Scheduler rollout defaults must be deliberate, reversible, and documented; no hidden default enablement or silent policy mutation.

## 7. Full function-by-function rework standard

"Every function is reworked" means every function receives an individual design review. It does not mean mechanically changing every function's syntax or introducing a slower, more complicated rewrite where the current implementation is already correct.

Create and maintain a complete function inventory for:
- all public RecordStore functions and Record methods;
- all private functions in `RecordStore.luau`;
- the current PlayerData/PlayerDataCore helpers being removed or consolidated;
- scheduler/governor and dispatch functions;
- codec, validation, copy, snapshot, and serialization functions;
- lifecycle/lease, diagnostics, maintenance, and compatibility functions;
- current cross-server and mailbox/inbox/outbox feature functions to be removed.

For each function record:
1. responsibility and public/private status;
2. callers and call frequency;
3. input trust boundary and input bounds;
4. mutation/aliasing and side effects;
5. yielding/re-entrancy/concurrency behavior;
6. state invariants and failure outcomes;
7. algorithmic complexity and avoidable work;
8. allocations, retained state, and engine/service calls;
9. current tests and missing negative/fault cases;
10. decision: rewrite, simplify, retain with evidence, wrap for migration, or delete.

No function may be skipped. Every retained function must have a reason to exist; every rewritten function must have a behavior contract and an associated verification change. Do not optimize based on source length, local-variable folklore, or unmeasured compiler assumptions.

## 8. Non-negotiable persistence, security, and lifecycle invariants

These requirements survive the redesign:

- DataStoreService is the durable source of truth.
- Session ownership uses lease expiry, safety margins, fencing generations, and revision checks.
- A stale owner cannot overwrite, renew, or release a newer owner's session.
- `UpdateAsync` transforms are deterministic, non-yielding, replay-safe, and free of external/process-local side effects. Roblox may invoke a transform more than once.
- All external or persisted values are treated as untrusted until runtime-validated.
- Corrupt, unsupported, future-version, or unrecognized stored data fails closed. It must not be silently replaced by a default profile.
- A thrown or lost write response is an unknown outcome until reconciled against an authoritative uncached read and exact operation/owner/fence/revision conditions.
- No save/release retry may overwrite newer mutations or replay an uncertain business effect.
- Caller data and public record data remain isolated according to the documented ownership contract.
- Exact JSON serialization and configured payload limits remain final authority; a conservative lower bound may reject early but never certify a payload as safe.
- All per-player, per-session, task, connection, queue, cache, and diagnostic state is bounded and cleaned up.
- PlayerRemoving and BindToClose paths are idempotent, bounded, and safe when time is limited.
- Messaging and scheduler priority can accelerate work but cannot change durable authority.
- Security-sensitive decisions are server-side and are never inferred from client-provided state.

## 9. Persistence compatibility and migration

The redesign may change the public API and runtime module layout, but it must not casually change persisted storage identity or format.

Before implementation:
- enumerate all current DataStore names, scopes, key prefixes, envelope versions, sidecars, legacy formats, and metadata handling;
- record which versions are still readable and which versions older binaries may encounter;
- identify every key read/write transform and every migration/recovery path;
- identify old modules and integrations that directly require the existing module tree.

Default rollout requirements:
- preserve existing DataStore name, scope, key layout, and supported envelope decoding unless a separate versioned migration is explicitly approved;
- never write a future/unsupported format while older live servers may still be active;
- never recreate defaults after an ambiguous or corrupt read;
- keep the previous release available for rollback until new binaries have passed compatibility and live acceptance;
- separate ModuleScript installation migration from durable-data migration;
- document breaking public API changes and provide before/after newcomer examples.

A code migration must include legacy fixture tests for real repository formats, including non-finite sidecars, corrupt/future envelopes, old formats, fencing generations, and metadata preservation.

## 10. Performance and optimization methodology

Optimize in this order:
1. remove unnecessary work, service requests, traversals, serializations, waits, task creation, and copies;
2. improve algorithms while preserving state and ordering;
3. improve data representation and locality;
4. reduce allocation and long-lived retention;
5. use compiler/native optimizations only for measured hot pure-Luau work;
6. tune individual expressions only when a controlled benchmark proves a real benefit.

For every substantive performance change:
- identify workload and bottleneck;
- save baseline command, commit, input distribution, runtime, device/runner, and output;
- state the expected improvement and likely costs/regressions;
- compare semantically identical baseline/candidate paths;
- run independent trials and report distributions, not one best run;
- measure latency/throughput and memory/allocation when relevant;
- run correctness/failure/type/build tests separately;
- use Roblox Script Profiler/MicroProfiler and Studio/live tests for Roblox engine, DataStore, MessagingService, scheduler, native-codegen, GC, and shutdown claims.

Lune, mocks, and CodSpeed simulation do not establish Roblox service semantics or production performance. Keep platform acceptance marked unverified until it is actually performed.

## 11. Required test and verification matrix

At minimum, maintain focused tests for:

### Persistence and ownership
- open created/loaded paths, corrupt/future/legacy data, malformed envelopes;
- concurrent open/takeover, expired and live leases, fencing generation increments;
- stale save/renew/release rejection;
- save during new mutations, leave, shutdown, repeated close;
- thrown-before-commit and commit-then-error write outcomes;
- fresh-read reconciliation, cache staleness, revision conflict;
- UpdateAsync transform replay and non-yielding/pure-transform checks.

### Data and API
- nil/false/zero/empty values, non-finite values, sparse arrays, invalid keys;
- deep/wide/cyclic values as applicable, node/depth/string/byte limits;
- aliasing and caller/public copy isolation;
- custom validator rejection, error, mutation, and yield attempts;
- Update/Patch atomicity and save/reopen compatibility;
- complete return tuples, successful false/nil results, error classification.

### Scheduler
- each work class and allowed priority;
- critical reserve protection against generic work;
- fairness across owners, no starvation under sustained interactive traffic;
- deadlines, age promotion, retry wait, capacity rejection, budget exhaustion;
- cancellation/close/stale completion and exactly-once accounting cleanup;
- queue compaction/index invalidation and deterministic selector equivalence;
- replay and shadow isolation.

### Cross-server messaging
- malformed, oversized, stale, duplicate, expired, wrong-namespace, wrong-target, and unknown-version messages;
- lost, delayed, reordered, duplicated publish/receive behavior;
- ambiguous publish result and retry with the same message ID;
- bounded send rate, queue overflow, coalescing policy, subscription failure/retry;
- handler error, slow handler, queue pressure, shutdown/disconnect;
- messaging disabled/service unavailable while persistence still recovers correctly;
- takeover hint cannot bypass DataStore fencing or uncached authoritative checks.

### Consolidation and compatibility
- Rojo output contains exactly the two RecordStore ModuleScripts;
- no runtime requires remain for removed feature modules;
- no public export or documentation remains for mailbox, inbox/outbox, and general idempotent transaction APIs;
- current supported persisted formats remain readable and are not rewritten incorrectly;
- migration guide covers the previous PlayerDataCore/ValueBase installation;
- strict typecheck, regression suite, Rojo build, and relevant benchmark suites pass.

## 12. Implementation phases and exit gates

### Phase A — inventory and baselines
Complete the module/API/function inventory, consumers, persisted-format inventory, security map, baseline regressions, and baseline performance measurements. The approved early vertical slice is limited to the additive RSConfig module, the additive config-first constructor that preserves the legacy constructor, two-module project mapping, newcomer bootstrap documentation, and focused compatibility tests. That slice must not change DataStore identity, persisted formats, leases, fencing, write transforms, or existing constructor behavior.

No destructive API removal, persistence/lifecycle rewrite, scheduler redesign, or MessagingService implementation may begin until the full Task 1 function-body and external-caller evidence is reviewed, or the application owner explicitly accepts the unresolved evidence as a breaking migration risk. The early vertical slice does not mark Phase A or Task 1 complete.

Exit: no in-repository public API or persisted format is left unclassified, and every unavailable external consumer fact is recorded as an explicit application-owner decision rather than assumed unused.

### Phase B — public contracts and configuration
Define the new public types and API, exact two-module Rojo/package layout, strict `RSConfig` shape, validation behavior, and migration policy.

Exit: a clean newcomer setup can be described without hidden modules or undocumented side effects.

### Phase C — persistence and session core
Rework open/load, read/decode, validation, mutation, Patch/Update, snapshot, save, unknown-write reconciliation, lease renewal, release, close, player lifecycle integration boundary, and shutdown.

Exit: the core lifecycle and failure-injection matrix passes before scheduler or messaging changes are integrated.

### Phase D — scheduler and request governor
Replace the current scheduler policy/state/selection implementation with the accepted design. Run differential/replay tests and controlled benchmarks.

Exit: fairness, deadlines, retries, reserve protection, queue bounds, and lifecycle tests pass; no critical work can be starved or publicly impersonated.

### Phase E — cross-server transport
Implement the fixed-shard, bounded, best-effort MessagingService transport and connect it only to advisory session-recheck/takeover flows.

Exit: loss/duplicate/reorder/overload tests pass and a Roblox multi-server test proves that messaging cannot bypass durable fencing.

### Phase F — feature removal and two-module consolidation
Delete the specified mailbox/inbox/outbox/general-transaction code paths and adapters. Consolidate retained code into `RecordStore.luau`, and leave only `RecordStore.luau` and `RSConfig.luau` in the installed package.

Exit: Rojo hierarchy, source dependency graph, test tree, and docs have no dangling removed-feature references.

### Phase G — full function review and optimization
Close every function inventory item as rewritten, simplified, retained with evidence, or removed. Complete matched baseline/candidate benchmarks for the material hot paths.

Exit: no unreviewed function remains; improvements are measurable or the simpler correct implementation is retained.

### Phase H — release, migration, and platform acceptance
Update README/install guide, API/migration docs, examples, CI, compatibility fixtures, and rollback notes. Run the full CI suite and Roblox Studio multi-server acceptance.

Exit: every requirement maps to code, tests, benchmark evidence, or an explicitly unverified platform gate. The pull request remains draft until the platform-only gates are either completed or explicitly accepted as release blockers.

## 13. Definition of done

The redesign is not complete merely because the files have been moved or the module count is smaller.

- Exactly two public RecordStore ModuleScripts are installed.
- `RSConfig` is declarative, small, and newcomer-editable.
- Every retained public and private function has a completed audit disposition.
- Removed APIs and all their adapters/migrations/dead code are absent.
- Cross-server messaging is bounded, best-effort, observable, and incapable of becoming authority.
- Scheduler behavior and priority semantics are defined and verified.
- Core persistence invariants and all existing supported persisted formats remain safe.
- Strict typecheck, relevant regression suites, build checks, and controlled benchmarks pass.
- Roblox-only claims have Studio/live evidence or remain clearly marked unverified.
- Documentation reflects actual API and migration behavior.
- The final review confirms no secrets, unsafe type escapes, hidden modules, stale docs, or user-work changes were introduced.

## 14. Official references

Re-check these at implementation time; platform limits and API contracts can change.

- [Roblox MessagingService](https://create.roblox.com/docs/reference/engine/classes/MessagingService) — best-effort delivery, topic/payload bounds, per-server send, per-topic receive, experience-wide receive, and subscription limits.
- [Roblox Messaging usage guide](https://create.roblox.com/docs/cloud/guides/usage-messaging) — confirms Open Cloud and Engine Messaging share the same experience quotas.
- [Roblox MemoryStoreHashMap](https://create.roblox.com/docs/reference/engine/classes/MemoryStoreHashMap) — expiring shared values and atomic UpdateAsync transformations used only by the advisory messaging quota governor.
- [Roblox cross-server messaging](https://create.roblox.com/docs/cloud-services/cross-server-messaging) — topic setup and publish/subscribe examples.
- [Roblox DataStoreService](https://create.roblox.com/docs/cloud-services/data-stores) — durable persistence API.
- [Roblox GlobalDataStore API](https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore) — UpdateAsync and transform contract.
- [DataStore best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices) — persistence design and request usage.
- [DataStore limits and errors](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) — throttling and request constraints.
- [Luau performance guide](https://luau.org/performance/) — compiler-recognized optimization guidance.
- [Roblox Script Profiler](https://create.roblox.com/docs/studio/optimization/scriptprofiler) and [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler) — runtime performance evidence.
- [Roblox client-server boundary security](https://create.roblox.com/docs/scripting/security/client-server-boundary) — runtime validation and server authority.


### Messaging security clarification

A fixed shard subscription intentionally means more than one server receives each envelope. There is no application-level sender-authentication secret shared only with the rightful owner; a profile token stored in DataStore is readable by other servers with the same store access. Treat sender metadata and payload as untrusted. Routing fingerprints prevent disclosure of raw profile keys in topic names, but they are not authorization. Notifications only wake handlers to perform a fresh DataStore read and the ordinary fenced transition; no message may independently authorize a mutation or ownership change.

