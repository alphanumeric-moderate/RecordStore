# RecordStore.luau reliability audit

**Status:** In progress — one confirmed recovery defect fixed; remaining audit areas are open  
**Target:** `src/PlayerDataInitializer/RecordStore.luau`  
**Starting revision:** `00d26156df86432e94622b425bf15045aa645249` (PR #82 head)  
**Parent PR:** [#82 - Implement performance improvements in RecordStore](https://github.com/alphanumeric-moderate/RecordStore/pull/82)

## Purpose

Perform a correctness- and failure-oriented audit of the complete consolidated RecordStore implementation. The goal is to identify and correct defects that could cause data loss, stale-owner writes, duplicate effects, stuck sessions, corrupted persisted state, unsafe recovery, or misleading success results.

This is a reliability audit, not a performance rewrite. Performance changes are out of scope unless they are required to correct a demonstrated reliability defect. DataStoreService remains the durable source of truth.

## Audit rules

- Read the current root and applicable nested `AGENTS.md` files, README contracts, affected source, tests, and workflows before proposing or changing code.
- Treat every Roblox `UpdateAsync` transform as replayable: deterministic, non-yielding, and free of external side effects or process-local mutation.
- Treat thrown calls and lost responses as uncertain outcomes until an authoritative uncached read reconciles the exact operation identity and state.
- Preserve session fencing, generation and revision monotonicity, idempotency, persisted-format compatibility, and public API contracts unless a reviewed migration is explicitly required.
- Fail closed on corrupt, unsupported, or future-version data. Do not silently initialize defaults or overwrite unknown state.
- Add a focused regression for each confirmed defect, including relevant replay, interruption, stale-owner, concurrency, or uncertain-write paths.
- Distinguish mock/Lune evidence from Roblox service semantics. Do not claim live multi-server or DataStore acceptance without an appropriate Roblox test.
- Keep the audit findings, implementation commits, and verification evidence traceable. Do not report a finding as fixed until its regression and applicable checks pass.

## Audit coverage

| Area | Required review questions | Status |
|---|---|---|
| Record lifecycle and session ownership | Are open, renew, takeover, close, release, shutdown, and recovery transitions fenced against stale owners and stale generations? Can any path publish a terminal state before durable confirmation? | Partial — RS-REL-001 fixed; remaining lifecycle paths are not yet fully audited. |
| DataStore writes and uncertain outcomes | Are operation IDs, write IDs, revisions, and owner tokens sufficient to reconcile commit-then-error, timeout, replay, and ambiguous release/write outcomes without overwriting newer state? | Not started |
| UpdateAsync transform contracts | Are all transforms pure, deterministic, non-yielding, and safe under repeated invocation? Are values captured by transforms immutable for the duration of the call? | Partial — public callback contracts for validators, migrations, legacy decoders, and transaction reducers now state replay-safety requirements; full transform-by-transform review remains open. |
| Snapshot and revision consistency | Can a stale snapshot, cached read, old KeyInfo, or delayed completion move local state backward or clear newer dirty data? | Not started |
| Serialization and envelope compatibility | Are shape, depth, size, metadata, non-finite sidecars, legacy decoding, future versions, and malformed envelopes validated before publication? Can partial decoding mutate visible state? | Not started |
| Mutation and validation APIs | Are Update, Patch, Reconcile, validators, change observers, and public Data mutation tracking isolated and atomic on errors or reentrancy? | Partial — validator replay/purity contract documented; mutation and observer paths remain unreviewed. |
| Mailbox V2 durability | Are reservation, append, index, ordering, claim, acknowledgement, retry, recovery, dead-letter, reclaim, and legacy migration transitions safe under interruption and duplicate execution? | Not started |
| Transactions, inbox, and outbox | Are operation receipts and dedupe identities stable? Can reducer replay, partial outbox delivery, inbox acknowledgement, or pruning lose or duplicate an application effect? | Partial — reducer replay requirements documented; transaction and delivery paths remain under review. |
| Durable Streams | Are producer checkpoints, event IDs, partition sequence, segment integrity, consumer fencing, cursor advancement, retention floors, and cleanup restart-safe? | Not started |
| Scheduler and request governor | Can admission, retry, cancellation, dependencies, priority inheritance, lease-renewal reservations, shutdown, or scheduler handoff starve or strand required durability work? | Not started |
| Erasure and quarantine | Can a profile be resurrected or written after an erasure/quarantine fence? Are version purges, release-pending transitions, and recovery operations safe to retry? | Not started |
| Mock and test fidelity | Do tests cover commit-then-error, transform replay, delays, concurrency/interleavings, stale generations, partial cleanup, and shutdown? Which claims remain mock-only? | Partial — deterministic recovery-disappearance interleaving added; broader test-fidelity review remains open. |
| Public API and operational diagnostics | Do result codes, health snapshots, diagnostics, and lifecycle flags accurately represent durable state and uncertainty? Are failure details actionable without exposing sensitive payloads? | Not started |

## Finding format

Every confirmed finding must include:

1. **Severity:** critical, high, medium, or low, based on impact and exploitability/likelihood.
2. **Location:** exact file and line range at the audited revision.
3. **Invariant violated:** the documented contract or state-machine property at risk.
4. **Failure sequence:** a concrete sequence of calls, retries, interleavings, or interruptions that reproduces the issue.
5. **Impact:** the specific data-loss, duplication, availability, or recovery consequence.
6. **Correction:** the smallest coherent fix and compatibility considerations.
7. **Regression:** a test that fails before the fix and passes after it.
8. **Verification:** exact type-check, regression, workflow, and Roblox acceptance evidence, with unverified platform behavior stated explicitly.

Potential concerns that cannot be reproduced or established from source must be recorded as open questions, not asserted as defects.

## Findings

### RS-REL-001 — Open can create defaults after selecting a historical recovery candidate

- **Severity:** Medium.
- **Location:** `src/PlayerDataInitializer/RecordStore.luau:16063-16068` at the fixed revision.
- **Invariant violated:** A prepared corruption-recovery attempt must not fall through to first-time initialization. A missing, corrupt, or changed durable record must fail closed rather than silently creating defaults.
- **Failure sequence:** Open observes a corrupt current envelope; an uncached read obtains its version; historical lookup selects a valid prior envelope; before the next UpdateAsync attempt, the current key disappears; the transform receives nil. Before the fix, the nil branch created a default envelope, and Open returned `created`, discarding the already-selected recovery candidate.
- **Impact:** A recoverable historical profile was not restored and the API reported successful creation instead of surfacing the concurrent disappearance. This could mask lost player progress and interfere with operator recovery.
- **Correction:** When raw is nil while recovery_candidate is present, the transform now returns `conflict` without writing.
- **Regression:** Case 7 in `tests/RecordStore_OpenCorrupt_CompatibilityRegression.server.luau` injects the disappearance through the mock's one-shot pre-update hook. It asserted `conflict` and no recreated key. The test-only commit [595a471](https://github.com/alphanumeric-moderate/RecordStore/commit/595a471d6964801142827bd6fdde46d4db26d00d) reproduced the defect: Open returned `created`. The workflow printed the failed assertion before its job timeout.
- **Verification:** The fix is in [5301460](https://github.com/alphanumeric-moderate/RecordStore/commit/53014603531c80043a1fb5a2aa9066bfbd386536). The full Lune regression workflow [51725511364](https://github.com/alphanumeric-moderate/RecordStore/actions/runs/51725511364) and strict Luau type-check workflow [51725511346](https://github.com/alphanumeric-moderate/RecordStore/actions/runs/51725511346) passed. This is mock/Lune evidence only; real DataStore removal-versus-UpdateAsync behavior and multi-server acceptance have not been tested in Roblox.

### RS-REL-002 — Replay-safety requirements for UpdateAsync callbacks were incomplete in the README

- **Severity:** Low (public API contract/documentation gap).
- **Location:** `src/PlayerDataInitializer/RecordStore.luau:8098, 8131, 8169, 19083, 19499` and the validator, migration, legacy-decoder, and transaction sections of `README.md`.
- **Invariant at risk:** Every application callback reachable from a retryable UpdateAsync transform must be deterministic for its inputs, non-yielding, and free of external or process-local side effects. This includes validators, per-record schema migrations, legacy decoders, and transaction/inbox/outbox reducers.
- **Failure sequence:** A caller places a request, message, purchase grant, Instance mutation, or other external action inside one of these callbacks. Under contention or transform replay, the callback can run more than once even though only one durable transformation is committed, duplicating the external action. The runtime's coroutine guard rejects yielding but cannot detect or roll back arbitrary side effects.
- **Correction:** The README now states the replay-safety contract for validators, `Record:Open` migrations and legacy decoders, and `TransactAsync`, `ApplyInboxAsync`, and `CommitWithOutboxAsync` reducers. It explains that the runtime can reject yields but cannot prevent side effects, and directs durable follow-up work through an outbox.
- **Regression:** Documentation-only correction; no runtime behavior changed. Reducer replay is covered by the mock's transform-replay facility, but a dedicated callback-side-effect test was not added.
- **Verification:** The transaction reducer contract was committed in [9e517c4](https://github.com/alphanumeric-moderate/RecordStore/commit/9e517c46bc09fd37387fe03b8cc0778fc0421e65); validator, migration, and legacy-decoder requirements were added in [ec1fd60](https://github.com/alphanumeric-moderate/RecordStore/commit/ec1fd60453e82d8622b82a35c25c47f13587eddb). These are documentation-only changes. The full Lune regression, strict type-check, and Update Latency workflows passed on the source-fix revision [5301460](https://github.com/alphanumeric-moderate/RecordStore/commit/53014603531c80043a1fb5a2aa9066bfbd386536). No Roblox live acceptance is claimed.
## Completion criteria

The audit is complete only when:

- Every coverage area has an explicit reviewed disposition: no finding, confirmed finding, or documented unresolved question.
- All critical/high findings are fixed or explicitly blocked with their risk and evidence documented.
- Each fix has focused regression coverage and the relevant full regression and strict type-check workflows pass.
- The final diff is reviewed against the current engineering contract and persisted-data/API compatibility.
- Required Roblox Studio or multi-server acceptance tests are performed for claims that depend on actual DataStore, MessagingService, shutdown, or cross-server semantics; otherwise those claims remain unverified.
- The PR description records the final audited revision, findings, fixes, checks, and remaining risks.

**Current state:** The audit is in progress. RS-REL-001 is fixed and verified by the full Lune regression, strict type-check, and Update Latency workflows. RS-REL-002 is a documentation correction covering the replay-safe callback contract. The remaining coverage rows are not complete; CodSpeed CPU simulation remains pending, Bencher was cancelled on the source-fix revision, and Roblox live acceptance has not been performed.
