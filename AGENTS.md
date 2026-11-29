# Agent Engineering Contract

> **BLOCKING PRE-GENERATION REQUIREMENT — READ FIRST:** Before producing, showing, drafting, suggesting, or editing any RecordStore code—including a code snippet, patch, diff, source file, test, fixture, benchmark, generated file, or command intended to write source—read this entire `AGENTS.md` from the exact target branch in the current task, then read every applicable nested `AGENTS.md` and the task-relevant source, design, test, and CI instructions. A read from another branch or an earlier task does not satisfy this requirement. If the current instructions cannot be completely fetched and read, stop: produce no code, patch, or source-writing command until they can be read.


This file applies to the entire repository. It is an operating contract for human and AI contributors, not a replacement for the design documentation.

## Engineering priority

Use the strongest, most deterministic layer that can prevent a defect:

1. **Codebase and API design:** make invalid states and unsafe operations difficult or impossible to express.
2. **Static analysis:** encode enforceable constraints in Luau types, linting, build checks, and CI.
3. **Verification:** prove behavior with focused tests, fault injection, and runtime acceptance.
4. **Prose:** document context and decisions that cannot reasonably be enforced by the first three layers.

Do not compensate for a recurring architectural defect by merely adding another paragraph to an agent prompt. Prefer removing the defect class at its source. This file is the repository-wide operating contract and includes the required Luau and Roblox performance handbook. Keep agent-critical rules here; implementation documents may retain design history and deeper rationale, but no required engineering or performance instruction may depend on an agent discovering a separate document.

## Mandatory pre-generation gate

**No repository code may be generated, proposed as an implementation, or modified until the current applicable `AGENTS.md` instructions have been read for that task. This gate applies to every human or AI contributor, including ChatGPT.**

Before producing any RecordStore code, including a code block in a chat response, a patch, a diff, a new file, a test, a fixture, generated source, or a shell command/script intended to create or modify source:

1. Identify the target repository, branch, and file path(s).
2. Fetch and read the complete, current root `AGENTS.md` from the target branch. Do not rely on model memory, a prior conversation, a summary, a cached excerpt, or an older commit.
3. Find and read every nested `AGENTS.md` that applies to the target path. More-specific instructions add to or refine this repository-wide contract; do not ignore them.
4. Read the relevant project API, design, source, tests, and CI instructions required by this file.
5. Apply the instructions while designing and generating the code. Check generated code against the applicable requirements before presenting or committing it.
6. Before completion, verify the resulting diff against the same instructions and run the required checks that are available. Report unavailable checks honestly.

**Stop condition:** If the target repository or branch is unclear, ask for the missing target. If the applicable `AGENTS.md` cannot be fetched or read completely, do not generate or modify repository code; report the blocker and request access or the current file. Do not substitute remembered rules or guess what the file says.

This is a per-task prerequisite, not a one-time onboarding step. Re-read the current instructions at the start of each new code-generation task and whenever the target branch or applicable instruction files may have changed. Documentation-only edits to `AGENTS.md` itself may be made to establish or correct this gate, but code changes must still obey the complete contract.

## Before changing anything

- Read this file, the relevant sections of [README.md](README.md), the affected source and tests, and any applicable design specification or implementation plan under `docs/`.
- Inspect the current branch, working diff, callers, consumers, and CI workflows before editing. Do not assume an old plan or pull request still describes `main`.
- State the observable behavior being changed, the invariants that must remain true, and the evidence needed to verify the change.
- Make the smallest coherent change. Avoid unrelated cleanup, speculative abstractions, duplicate implementations, and compatibility changes that were not requested.
- Preserve public API behavior and persisted-data compatibility unless an explicit migration or breaking change is approved.

## RecordStore correctness invariants

Treat these as design constraints, not optional coding conventions:

- **Durability authority:** DataStoreService is the durable source of truth. MemoryStoreService and MessagingService may accelerate discovery, wake-ups, or coordination, but must not become the authority for persisted state or correctness.
- **Session ownership:** preserve lease ownership, fencing generations, revision checks, and lease-safety margins. A stale owner must never overwrite or release a newer owner's session.
- **UpdateAsync transforms:** keep transforms deterministic, non-yielding, and free of external side effects. They must not mutate process-local state, acquire application locks, call services, or depend on execution occurring exactly once. Roblox may invoke a transform more than once; keep decisions based only on its supplied state and immutable inputs.
- **Ambiguous writes:** an exception or lost response does not prove that a write failed. Preserve an `unknown` outcome until it is reconciled against an authoritative uncached read and the relevant operation ID, owner, fencing generation, and revision conditions. Do not blindly replay a possibly committed side effect.
- **Stable idempotency:** use stable operation or receipt IDs for retryable business effects. Make duplicate delivery/replay safe; do not claim exactly-once behavior from a queue, callback, or mock.
- **Authoritative reads:** use an explicit fresh/uncached read where ownership, fencing, erasure, migration, or reconciliation requires current durable state. A cached read is not sufficient evidence for those decisions.
- **Fail closed on unknown data:** do not silently replace corrupt, unsupported, future-version, or unrecognized persisted data with defaults. Preserve it for diagnosis or use an explicit, reviewed recovery/migration path.
- **Lifecycle safety:** preserve safe save, lease renewal, release, player-leave, and shutdown behavior. Do not report a profile as successfully loaded when its durable state could not be established.
- **Optional capabilities:** keep optional queues, acceleration services, transactions, purchases, maintenance, and erasure integrations opt-in unless their required handlers, durable stores, fencing, authorization, and recovery paths are present and verified.

When a change touches one of these invariants, identify the exact state transition and failure modes. Add or update focused tests for both the normal path and the relevant negative, replay, concurrency, or uncertain-outcome paths.

## Prefer structural enforcement

- Put validation and invariant checks at the narrowest shared boundary that owns the rule. Avoid duplicating subtly different checks at each caller.
- Prefer explicit types, tagged results, bounded inputs, and state transitions over loosely shaped tables, implicit booleans, or comments describing hidden assumptions.
- Keep side effects outside retryable or replayable callbacks. Separate decision-making from effect execution and reconcile effects with stable identifiers.
- Do not weaken a type, test, CI gate, or validation rule merely to make a change pass. If a constraint is genuinely wrong, change it deliberately and document the reason and replacement evidence.
- Do not add an abstraction unless it reduces total complexity or gives a real, stable boundary. Reuse the existing module and adapter patterns where they fit.

## Static checks and tests

- **Strict generated-code rule:** every new or AI-generated project-owned `.luau` file, including runtime modules, tests, fixtures, and benchmarks, must begin with `--!strict` on its first line. When modifying an existing project-owned Luau file, migrate it to `--!strict` and resolve the resulting diagnostics as part of the change. Never add `--!nonstrict` or `--!nocheck` to make generated code pass, and never remove or weaken a strict directive to hide errors.
- **Narrow existing exceptions:** the current type-check workflow deliberately excludes the pinned upstream `src/AlyaNum/*` source because its generic metatable annotations are not supported by the pinned analyzer. Preserve that documented vendor boundary; do not copy its mode or type escapes into project-owned code. Intentional negative type fixtures must remain strict and must fail only in the way declared by the fixture manifest. Existing legacy files outside these exceptions are migration debt, not precedent for newly generated code.
- **Type escape policy:** do not introduce `any`, `:: any`, unchecked casts, broad diagnostic suppressions, or analyzer ignore patterns to make code pass. Prefer `unknown` at untrusted boundaries, refine it with real checks, and keep any unavoidable compatibility escape inside the smallest adapter with a written reason, runtime validation, and a regression test.
- **Current CI scope must be described accurately:** `.github/workflows/luau-typecheck.yml` pins `luau-lsp` 1.70.1 and Rojo 7.7.1. It explicitly checks that the consolidated `src/PlayerDataInitializer/RecordStore.luau` starts with `--!strict`, then analyzes the other included source modules using their declared modes; it excludes `src/AlyaNum/*`. The workflow does **not** currently assert that every included source file is strict. The repository policy above is stricter than that existing CI guard. Do not claim that CI enforces repository-wide strict mode until the workflow itself is changed and verified.
- Use the repository's type-check and regression workflows as the canonical check definitions:
  - [Luau Type Check](.github/workflows/luau-typecheck.yml)
  - [Luau Regression Tests](.github/workflows/luau-regression.yml)
- For focused local verification, use the relevant commands documented in [README.md](README.md), such as `lune run bench/run_regression_tests.luau`. Run affected CodeNum, PlayerData, scheduler, mailbox, migration, or adapter regressions when touching those areas.
- For behavior changes, add a focused regression test that would fail before the fix where practical. Then run the focused test, the relevant broader suite, type checking, and the appropriate Rojo build checks.
- Treat benchmarks as performance evidence, not correctness evidence. Compare equivalent workloads and runner conditions; do not infer production DataStore latency or throttling behavior from mock-only measurements.
- Mock and Lune tests do not establish Roblox service semantics. Changes involving real DataStore caching, request budgets, multi-server ownership, MessagingService, MemoryStoreService, shutdown, or platform receipts require an appropriate Roblox Studio/live test before claiming platform-level acceptance.

## Documentation and completion

- Update README or the relevant document when changing a user-facing API, configuration default, persisted format, migration procedure, operational requirement, or supported behavior.
- Keep detailed design rationale in the relevant `docs/` specification or implementation plan. Do not copy the whole architecture into this file.
- Before finishing, inspect the complete diff and map each claimed behavior to fresh verification evidence.
- Report what changed, the exact checks run and their results, and what remains unverified. Distinguish a passing mock test from live-platform acceptance. Never claim a test, benchmark, review, or runtime check was performed unless it actually was.


# Luau and Roblox performance engineering handbook

This section is mandatory for every agent changing runtime code, tests, benchmarks, or performance-sensitive architecture. It consolidates the research-grounded Luau guidance, current official Luau and Roblox documentation, and this repository's existing performance program. It is part of the root engineering contract.

## 1. Evidence hierarchy and optimization order

Optimize in this order:

1. **Remove work.** Avoid unnecessary traversals, allocations, service calls, serialization, retries, polling, wake-ups, per-frame work, and repeated state derivation.
2. **Improve the algorithm.** Reduce asymptotic work only when the new algorithm preserves ordering, fairness, ownership, invalidation, and failure semantics.
3. **Improve representation and locality.** Use dense arrays, stable table layouts, indexes, bounded rings, and reusable scratch storage only when the workload and invariants justify them.
4. **Reduce allocation and retention.** Remove temporary objects, repeated clones, redundant snapshots, closure churn, and unbounded references.
5. **Use compiler and runtime optimizations.** Prefer documented Luau behavior and selectively test native code generation.
6. **Tune local expressions.** Change syntax, aliases, loop forms, or arithmetic only after controlled measurement shows a meaningful gain.

Aesthetic simplicity, fewer source lines, fewer apparent calls, or fewer visible loop iterations are not performance evidence. Prefer less total work and a simpler proof of correctness.

Classify every nontrivial performance claim:

- **Official Luau/Roblox behavior:** directly documented by the language or engine.
- **Runtime implementation observation:** visible in a particular Luau source revision; not necessarily a stable script-level contract.
- **Peer-reviewed cross-runtime finding:** measured in another language, VM, collector, compiler, or hardware environment; it motivates a hypothesis but is not a Luau result.
- **RecordStore-specific inference:** plausible from this codebase's workload and invariants; it still requires repository benchmarks and, where relevant, Roblox acceptance.
- **Measured result:** repeatable evidence for a named benchmark, commit, runtime, device, and workload.

Never present a Java, JavaScript, JVM, Go, Lua 5.1, LuaJIT, WebAssembly, or synthetic VM speedup as a Luau or Roblox speedup. A paper about VM internals does not prove that a particular application-level Luau rewrite is faster.

## 2. Required optimization workflow

Every substantive performance change must establish this evidence chain:

1. **Workload:** name the production path, input shape, scale, operation mix, frequency, and target environment. Include cold-start and sustained behavior when both matter.
2. **Bottleneck:** capture a Roblox MicroProfiler or Script Profiler trace for engine workloads, or a repeatable CPU/allocation benchmark for pure Luau. Identify the expensive operation, not just the file containing it.
3. **Baseline:** preserve the pre-change implementation or benchmark. Record revision, runtime, machine/device, inputs, configuration, warmup policy, and exact commands.
4. **Hypothesis:** state which work or resource will decrease and why. Predict possible costs such as extra writes, cache invalidation, branch overhead, retained capacity, code size, synchronization, or a slower cold path.
5. **Invariants:** list public behavior, persisted format, isolation, ordering, failure, and lifecycle properties that cannot change.
6. **Candidate measurement:** change one main variable at a time. Keep data shape, random seeds, operation mix, and runner conditions equivalent.
7. **Regression evidence:** run focused behavior and failure-path tests, type checks, and the relevant broader suite. A speed benchmark does not prove correctness.
8. **Target acceptance:** use Roblox Studio or the actual target device/server for claims involving native code generation, engine behavior, GC behavior, frame time, Instances, networking, or Roblox services.
9. **Decision:** keep the change only when its improvement is repeatable and worth its complexity and memory cost. Revert or redesign a neutral, unstable, or workload-regressive change.

Do not combine several speculative changes into one benchmark comparison. Keep a clear baseline and a causal explanation. Do not claim a performance result from source inspection alone.

## 3. Luau iteration, tables, and compiler behavior

### 3.1 Table iteration

Current Luau specializes these common table iteration patterns:

- Generalized iteration: for key, value in t do
- pairs iteration: for key, value in pairs(t) do
- ipairs iteration: for index, value in ipairs(t) do
- next iteration: for key, value in next, t do

The compiler recognizes them and emits specialized bytecode using internal iterators. Table iteration typically does not invoke a Lua iterator function once per element. Generalized iteration, pairs, and ipairs have comparable per-element performance; generalized iteration also avoids the initial pairs call, which can matter for very short tables.

Rules:

- Prefer generalized iteration for ordinary Luau code unless vanilla Lua compatibility or ipairs nil-termination semantics are required.
- Use ipairs only when stopping at the first nil is intended. Do not replace it blindly on potentially sparse data.
- Use pairs when its semantics or compatibility are wanted; do not call it inherently slow in Luau.
- Numeric loops such as for i = 1, #t do can be slightly slower for array-like tables because of indexed reads. Use them when the numeric index is needed or measurement supports them, not because numeric loops are presumed faster.
- Do not write a custom iterator merely to avoid a per-element function call that Luau already specializes.
- Do not change iteration order when it is observable or required for deterministic behavior.

Official source: https://luau.org/performance/

### 3.2 Table layout and field access

Luau tables use hybrid array/hash storage. Dense positive integer keys suit array-like access; named keys suit dictionary-like access. A Luau table is not a separate fixed-layout record or a native C array.

For hot object-like tables:

- Prefer table literals with stable fields declared together rather than creating an empty table and assigning the same fields later. Luau has table-creation optimizations inspired by table templates.
- Keep frequently accessed record shapes uniform. Reuse a stable set of fields instead of constructing many shapes for the same logical record.
- Prefer statically known field access, such as record.revision or a constant string key. Luau optimizes field access using inline-cache and HREF-like mechanisms.
- Keep hot data fields directly on the table. In object patterns, place methods on the metatable; metatable-mediated data lookup can inhibit the fastest direct-field path.
- Access class-level fields through the class table instead of looking them up through each instance.
- Avoid proxy layers, dynamic field resolvers, or metatables on hot lookup paths unless their semantics are required and profiling justifies their cost.
- Do not change a public API or persisted schema merely to force a table shape.

The field-access optimization can correct a predicted hash slot dynamically. It is not a reason to mutate table layouts unpredictably or assume all dynamic-key accesses are equally fast.

### 3.3 Array length and dense storage

Luau documents that the element at #t is stored in the array part of the table. Worst-case length computation is O(log N), and the runtime can cache and adjust length after operations such as table.insert and table.remove. In ordinary workloads, length is often already cached.

Rules:

- Do not maintain a separate length variable solely because you assume #t is linear or expensive.
- A separate count is justified when it represents a different invariant, such as live entries in a tombstoned queue, and every insertion, cancellation, terminalization, and compaction path updates it correctly.
- Keep arrays dense when using length-based iteration. Do not rely on #t to represent a sparse or hole-filled sequence.
- Use table.create(n) when the expected capacity of a dense numeric array is known. It preallocates the array part; using it to preallocate a dictionary is counterproductive.
- Avoid repeated front insertion/removal from large arrays when a head index, ring buffer, or tombstone representation preserves order with less shifting.
- Do not replace an order-preserving queue with an unordered representation unless the contract permits it.

### 3.4 Clearing and capacity retention

table.clear(t) removes entries while retaining capacity. This can help when a scratch table is about to be reused with similar size, but the backing capacity still consumes memory. Do not assume clearing releases that capacity.

- Reuse bounded scratch arrays and recurring buffers only when their next use is predictable.
- Do not retain a very large table indefinitely to avoid a rare allocation.
- Consider whether a cleared table remains large across idle periods and long-running servers.
- Never pool public data, caller-owned values, persisted values, or data that can escape its intended lifetime.
- Pools must be bounded, ownership must be explicit, and references to user data, Instances, closures, and payloads must be cleared before reuse.

### 3.5 Global imports and local aliases

Luau optimizes common global access chains such as math.max using imports resolved when the script loads. Manual localization of every builtin or service method is not a universal optimization.

- Use locals for clarity, ownership, repeated access, or a measured hot path; do not add aliases mechanically.
- Do not assume local max = math.max materially outperforms math.max.
- Avoid getfenv, setfenv, and loadstring unless required. They can make environments impure and deoptimize global imports; even getfenv used only to read an environment can invalidate the optimization.
- Never weaken sandbox or security behavior to retain an import optimization.

### 3.6 Closures, calls, inlining, and unrolling

Creating a closure can allocate a function object. Luau can cache certain semantically equivalent closures, including eligible closures with no upvalues or immutable module-scope upvalues. These compiler heuristics can change, and caching changes function identity.

- Avoid per-item closure creation in high-volume paths when a shared callback and explicit context express the same behavior.
- Watch closure allocation in loops involving table.sort, pcall, event subscriptions, or repeated scheduling.
- Do not rely on closure caching for correctness or stable function identity, especially when closures are table keys or identity tokens.
- Do not manually inline every helper. Function boundaries improve correctness, testability, and maintainability; Luau can optimize eligible local functions.
- Keep recursion, error boundaries, and debug-observable call stacks intact unless a measured and reviewed transformation is justified.
- Do not turn readable helpers into monolithic loops solely to remove an apparent call.

The Luau CLI documents additional optimization-level features such as inlining eligible local functions and unrolling simple compile-time-bounded loops. Compiler heuristics select profitable candidates; recursion and environment-mutating functions have restrictions. Do not assume a CLI optimization flag is an application-controlled setting for Roblox production scripts.

### 3.7 Strings, buffers, and serialization

String concatenation, formatting, JSON encoding, and decoding allocate and traverse data. Measure the exact construction path.

- Avoid repeated serialization or rebuilding the same stable string within one operation.
- For many fragments, compare a bounded fragment array plus table.concat with repeated concatenation under actual string sizes and counts.
- Do not allocate a fragment array for a tiny fixed string without evidence.
- Use buffers for binary-oriented fixed-width or packed data only when the API contract and representation require binary values.
- Do not replace readable JSON persistence envelopes with an incompatible binary format as an isolated speed trick.
- Preserve exact encoding, escaping, size enforcement, and format compatibility.

## 4. Allocation, garbage collection, and object lifetime

Allocation rate and retained memory are separate costs. Reducing temporary allocation can lower GC work; retaining oversized buffers or caches can increase memory use and future GC cost.

- Measure allocation and retained references in hot paths, not elapsed CPU time alone.
- Avoid temporary per-node/per-candidate tables when a primitive value, numeric index, reused scratch record, or side table suffices.
- Fuse recursive copy, validation, shape accounting, and marker detection when they naturally traverse the same tree and can share one detached snapshot.
- Keep early rejection checks conservative. Exact validation and serialization remain authoritative.
- Reuse short-lived scratch structures only with explicit ownership and lifetime. Clear captured user data and Instances before reuse.
- Keep caches bounded and define invalidation, expiration, and cleanup.
- Do not add weak-key caches on mutable public tables. Cache only private values whose immutability is enforced by ownership.
- Keep long-lived event connections and per-player maps bounded. Disconnect connections and remove per-player entries during leave/destruction. Do not assume Player or character connections are automatically cleaned merely because a player leaves.
- Watch Developer Console LuaHeap, InstanceCount, and PlaceScriptMemory during repeated joins/leaves and realistic long-running server sessions.
- Use table.clear only when future reuse makes retained capacity worthwhile.
- Do not assume Roblox GC behavior matches the JVM, Go, JavaScript, or a standalone Luau allocator.

Roblox's official profiling guidance treats GC work and temporary table creation as performance targets. Luau runtime source can explain implementation details such as mark traversal and object types, but details such as object headers, barriers, allocator size classes, or mark lists are not script-level guarantees.

Official source: https://create.roblox.com/docs/performance-optimization/improve

## 5. Types, compute kernels, and native code generation

### 5.1 Type information

- Follow the full **Luau type-system and strict code-generation contract** in Section 14. New and modified project-owned source is strict by default; existing CI mode coverage is narrower and must not be misrepresented.
- Use types to express data shapes, state transitions, public contracts, and ownership invariants. Type annotations are not runtime validation and `--!strict` is not a runtime safety boundary.
- Type annotations are not a general performance switch. Specific type information can enable selected compiler/native specializations, but strict mode itself does not guarantee faster code. Measure the actual generated/runtime path.
- Prefer `unknown` over `any` for untrusted or not-yet-understood values. Refine and validate the value before exposing a more specific type.
- Do not introduce broad casts, type suppressions, or generic escape hatches to silence diagnostics. Keep any unavoidable escape local to a documented adapter and test the runtime boundary.
- Add explicit annotations where they clarify a module contract, generic relationship, empty table, recursive function, callback, serialization boundary, or solver-sensitive expression. Do not annotate every temporary mechanically when its inferred type is already precise.

### 5.2 Roblox native code generation

Current official Roblox documentation states that native code generation is supported for server-side scripts and client-side scripts on Android devices. Do not assume it is enabled for every client platform.

- @native requests native compilation for one function.
- --!native requests compilation for all functions and top-level scope in a Script where profitable.
- @native does not recursively annotate inner functions. Annotate each intended inner function separately.
- Roblox documents that native execution preserves script behavior and supports Roblox APIs.
- Do not include unsupported target environments in claims that depend on native compilation.
- Prefer testing a small @native candidate before using --!native on an entire script.
- Native compilation is a candidate for compute-heavy work, not an automatic gain for service-bound, allocation-heavy, scheduler-heavy, or network-bound operations.
- Annotate only after identifying a substantial pure or mostly computational hot path. Compare native-on and native-off with equivalent inputs, correctness checks, warmup, and target hardware.
- Measure cold/startup effects as well as throughput when scripts may be short-lived.
- Use concrete type information where it helps numeric/vector specialization.
- Do not confuse Luau's internal vector type or host-VM IR hooks with a public Roblox script API for custom native lowering.
- Do not blanket-enable native code generation as repository style. Limit it to proven kernels and record the target platform.

Official sources:
- https://create.roblox.com/docs/luau/native-code-gen
- https://github.com/luau-lang/site/blob/master/src/content/news/2024-07-23-luau-recap-july-2024.md

### 5.3 Numeric kernels and CodeNum

- Benchmark across the full supported domain, not just small positive integers.
- Include zero, signs, boundary magnitudes, precision limits, infinities, NaN, exponent extremes, and error/overflow behavior where supported.
- Compare algorithms across operand-size distributions and ratios. Algorithm names do not establish crossover points.
- Prefer a simpler quadratic kernel when supported operand sizes are below the crossover where recursive algorithms pay off.
- Do not raise precision/size limits without retuning thresholds and measuring memory pressure.
- Keep CodeNum direct register-writing operations when they reduce result-wrapper allocation and preserve caller-owned output semantics.
- Keep temporary limb pools bounded and LIFO. Never expose pooled arrays or reuse them while a caller-visible result can still reference them.
- Keep a fixed-width exponent buffer when it is a better fit than a table; do not replace compact bounded storage without measurement.
- Verify arithmetic against an independent oracle or invariant, not another branch of the same production algorithm.

The current CodeNum design uses table-based decimal coefficient limbs, a buffer-backed fixed-width exponent, size-dispatched multiplication, normalized Knuth Algorithm D division, and a bounded scratch pool. The current schoolbook/Karatsuba/Toom-4/blocking thresholds are workload-specific starting points, not universal constants. Retune only with Roblox Studio or supported target-hardware evidence. The CodeNum module's --!native directive does not make Lune benchmarks representative of Roblox native performance.

## 6. Data-oriented design and algorithm selection

The right representation follows the access pattern, not a universal slogan.

- Use dense arrays for sequential candidate lists, dependency waiters, histories, batches, and rings when the path scans or appends repeatedly.
- Use dictionaries/indexes for direct identity lookup and cancellation.
- Use an indexed heap for priority/expiry only when key changes and invalidation rules remain correct.
- Use a ring buffer for bounded chronological traces/status history when front removal would otherwise shift entries.
- Use tombstones and amortized compaction only when scans preserve logical ordering and live-count/slot-index invariants are explicit.
- Use side tables keyed by stable internal IDs or queue indexes when primitive facts avoid repeated record allocations or traversals.
- Use structure-of-arrays when a pass repeatedly touches a subset of fields across many items; use array-of-structures when each operation consumes most fields of one item. Benchmark the actual pass mix.
- Consider cache locality, branch behavior, table capacity, memory footprint, invalidation cost, and update frequency together.
- A single O(N) scan can outperform an index at the actual queue size because indexes require mutation, invalidation, and extra memory. Benchmark representative sizes and churn.
- Do not assume a heap is a safe replacement for a selector whose priorities depend on readiness, owner limits, budgets, lanes, age, deadlines, dependencies, and fairness.
- When introducing an index, test every producer, consumer, removal, cancellation, failure, expiry, compaction, restart, and rebuild path.

### 6.1 RecordStore scheduler invariants

Scheduler optimizations must preserve:

- Readiness and unresolved dependency state.
- Dependency failure propagation and expiry behavior.
- Admission and backpressure.
- Per-owner capacity and in-flight accounting.
- Retry limits and retry ordering.
- Priority inheritance and lane semantics.
- Deadline ordering and deterministic tie-breaking.
- FIFO order and urgent-lane burst limits.
- DRR cursor, deficits, quantum, and batch-size decisions.
- Critical and lease-renewal reserved capacity.
- Shadow-selector isolation and bounded diagnostic history.

Never use stale heap priorities or cached readiness without complete invalidation. A reverse dependency index may make readiness checks O(1), but it must update exactly the affected dependents, remove waiter entries on cancellation/terminalization, preserve terminal-history reference counts, and keep failure/expiry propagation deterministic.

Keep terminal preflight semantics intact. A replacement for the reverse terminal scan needs a proof that mixed terminal causes, newest-terminal-first ordering, dependency outcomes, admission rejection, and policy/batch changes produce identical behavior.

## 7. Roblox scheduling, Instances, and parallel execution

### 7.1 Frame and event workloads

- Keep RenderStepped, PreRender, BindToRenderStep, PreSimulation, Heartbeat, and other high-frequency callbacks short.
- Reduce frequency or eliminate redundant work before trying to make each iteration marginally faster.
- Prefer event-driven work over polling only when it preserves required periodic reconciliation.
- Split or defer large non-urgent batches only when partial progress is permitted and no observer can see an invalid intermediate state.
- Do not spread a correctness-critical atomic transition across frames.
- Treat task.spawn, task.defer, task.delay, signals, and coroutines as scheduling mechanisms, not free parallel CPU execution.
- Too many waiting scripts or long pre-yield work can pressure Roblox's waiting-script budget and be throttled.
- Avoid unbounded per-frame task creation. Coalesce redundant work, bound concurrency, and make cleanup explicit.

### 7.2 Parallel Luau and Actors

Creating an Actor does not automatically parallelize a script. Code runs serially by default until it enters a parallel phase.

- Use task.desynchronize(), a parallel signal connection, or Actor messaging deliberately.
- Switch back with task.synchronize() before serial-only engine mutations.
- Respect API thread-safety tags: Unsafe is not usable in parallel; Read Parallel permits reads only; Local Safe is restricted to the same Actor; Safe is usable as documented. Unspecified tags default to Unsafe.
- require() is not allowed during a desynchronized parallel phase.
- Partition independent, coarse-grained CPU work. Parallelize only when per-task work outweighs Actor messaging, scheduling, synchronization, and merge overhead.
- Use immutable snapshots or explicitly synchronized state. Do not allow multiple Actors to mutate a shared profile, scheduler, queue, or RecordStore session without a separately proven concurrency protocol.
- Shared tables provide specific atomic/shared semantics; they do not make arbitrary multi-step invariants atomic.
- Formal determinism in one concurrency model does not establish safety for arbitrary Roblox Actor schedules.
- Do not move DataStore, MemoryStore, MessagingService, or other engine calls into parallel code based on assumptions. Check current API thread-safety metadata and exercise the exact boundary in Studio.
- Keep per-key mutation, lease, and scheduler authority serialized unless an explicit design proves ordering, fencing, and reconciliation.

Official source: https://create.roblox.com/docs/scripting/multithreading

### 7.3 Instances, connections, physics, and memory

- Reduce unnecessary Instance creation/destruction and repeated property changes in hot workloads.
- Profile physics, raycast, animation, replication, and rendering work instead of assuming which engine subsystem dominates.
- Reduce the number and frequency of engine calls before optimizing arithmetic around them.
- Keep event connections bounded and disconnect them when their owner leaves its lifecycle.
- Remove per-player maps, callbacks, references, and transient Instances during player/character teardown.
- Use MicroProfiler labels around suspected regions; do not infer a script bottleneck from overall FPS alone.
- Check LuaHeap, InstanceCount, and PlaceScriptMemory over realistic long-running server sessions.
- Average FPS can hide frame spikes; inspect frame-time distributions and identify the thread/task that owns the work.

## 8. Profiling and benchmark methodology

### 8.1 Roblox profiling

Use the official tools for the right layer:

- **MicroProfiler:** frame-time breakdown, thread/task hierarchy, script and engine work, spikes, scheduling, GC, and custom scopes.
- **Script Profiler:** script/function CPU attribution where available in the current Studio/runtime version.
- **Developer Console:** memory categories, LuaHeap, InstanceCount, PlaceScriptMemory, and runtime diagnostics.
- **Performance Stats:** FPS, memory, and ping context; not a substitute for a trace.
- **Custom scopes:** use debug.profilebegin("RecordStore.CopyAndValidate") and debug.profileend() around meaningful regions. Keep labels stable and specific; pair every begin with an end, including controlled error paths.
- **Device testing:** profile target client devices and server workloads directly. Studio desktop results do not establish low-end mobile or production server behavior.

Profile first, change one bottleneck, then re-profile to establish that the expensive region shrank rather than merely changing source layout.

Official sources:
- https://create.roblox.com/docs/performance-optimization/microprofiler
- https://create.roblox.com/docs/performance-optimization/microprofiler/use-microprofiler
- https://create.roblox.com/docs/performance-optimization/test-on-hardware

### 8.2 Lune, CodSpeed, and mocked tests

This repository uses Lune and a Roblox shim for repeatable CPU and behavior checks. These are useful for pure Luau kernels, copy/shape validation, mock serialization, scheduler selection, process-local queues/rings/coalescers, CodeNum arithmetic, regression tests, and deterministic protocol-fault simulation.

They do not prove:

- Roblox server frame time or scheduler behavior.
- Native code-generation performance on the Roblox host.
- Roblox production garbage collector or allocator behavior.
- DataStoreService latency, caching, request budgets, throttling, or multi-server conflicts.
- MessagingService or MemoryStoreService delivery, ordering, quotas, expiry, or contention.
- BindToClose timing or production shutdown acceptance.

Use the repository's current commands and benchmark definitions. Relevant examples include:

~~~sh
lune run bench/run_regression_tests.luau
lune run bench/run_codenum_regression_tests.luau
lune run bench/run_advanced_scheduler_regression.luau
lune run bench/run_crash_simulator_regression.luau
lune run bench/session_lifecycle.bench.luau
lune run bench/large_profile.bench.luau
lune run bench/scheduler_backlog_scaling.bench.luau
codspeed run --mode simulation
~~~

Run the relevant checks for the changed path and the broader required regression/type/build checks. Do not claim a command was run unless its fresh exit status is available.

### 8.3 Experimental design

- Use multiple independent process/runtime runs. Iterations within one process do not capture all startup, allocator, cache, scheduling, and runtime-state variability.
- Randomize or interleave baseline and candidate order to avoid ordering effects from temperature, background load, thermal state, or machine conditions.
- Separate cold-start cost, warmup, and sustained behavior. Do not silently discard warmup when startup is part of the real workload.
- Do not assume a managed runtime reaches a stable steady state. Long-running workloads can shift between performance segments due to JIT, GC, cache, demand-loading, or resource changes.
- Record each run and time series. Report distributions and trends, not one aggregate average.
- Report median and relevant tail percentiles such as p90/p95/p99 when sample count supports them, plus spread/variance and throughput.
- Use enough independent samples for the claim. Do not stop after one favorable run.
- Keep benchmark setup outside the timed interval only if setup is not part of the user-visible workload. Otherwise include it and explain why.
- Avoid measuring random-number generation, string formatting, logging, assertions, mock setup, or unrelated allocations unless they are part of the target workload.
- Exercise realistic sizes, ratios, sparse/dense distributions, cache hit/miss patterns, failures, dependency depths, queue backlogs, and owner contention.
- Measure memory as well as time. A faster path that increases retained capacity or tail memory can regress long-lived servers.
- Treat profiling as diagnostic, not the only performance number. Sampling profilers can be biased and perturb the workload; validate material findings with controlled timing.
- Do not use profiler pause time or GC pause time as the only proxy for user-experienced latency.
- Do not compare Lune/CodSpeed simulation directly to Bencher process wall time or Roblox production timing. Keep runner metrics separate.
- Save raw output, parameters, commit IDs, environment details, and summaries for reproducibility.

### 8.4 Required performance report

For a meaningful claim, record:

- Commit and source revision.
- Runtime and version.
- Target OS, CPU architecture, and device class.
- Native code generation state and supported platform.
- Workload name, input size/distribution, and operation count.
- Warmup and repetition policy.
- Baseline/candidate execution order.
- Median, tail latency, spread/variance, throughput, and memory/GC observations available.
- Correctness suites and results.
- Whether evidence is Lune/mock, Roblox Studio, target device, or production-like server acceptance.

One fast run, fewer lines of source, a higher average FPS, or an uninstrumented before/after claim is insufficient.

## 9. RecordStore-specific performance requirements

### 9.1 Profile reads, mutations, validation, and saves

Before adding a helper or cache, inspect the current consolidated RecordStore module and its callers. Likely work surfaces include:

- Stored-envelope decoding and protocol/schema validation.
- Detached value copying and shape accounting.
- Non-finite-number detection and sidecar path construction.
- Default reconciliation and custom-validator isolation.
- Change observation and diff generation.
- JSON encoding and exact serialized-byte enforcement.
- Snapshot construction, LastSaved state, Save, Close, and reopen paths.
- Scheduler admission, candidate selection, dependency readiness, metrics, and terminal history.
- PlayerData update batching and uncertain-write reconciliation.
- CodeNum arithmetic and formatting kernels.

Do not duplicate validation or introduce a second implementation beside the existing shared boundary.

### 9.2 Copy and validation pipeline

- Fuse defensive copying and shape accounting in one traversal when both require a detached tree.
- Cache runtime type once per node/edge rather than redispatching repeatedly.
- Stop immediately when configured depth, node, key, string, or shape limits are exceeded.
- Detect non-finite values during the traversal already needed for copying; avoid another full scan when finiteness is proven.
- Build sidecar marker paths only after a non-finite value is found.
- Reuse one prepared immutable snapshot for validation and serialization where the public contract permits.
- Keep the separate isolated copy passed to custom validators. Validator mutations must not affect the candidate or public record.
- Preserve caller-reference isolation, direct Record.Data mutation detection, change-baseline boundaries, LastSaved defensive copies, and save/reopen semantics.
- Transfer ownership of parsed detached envelopes only when no external reference can mutate them. Public Record.Data, Get(), and GetLastSaved() results must remain independently owned.
- In the durable UpdateAsync transform, keep detachment/validation pure and non-yielding. Fuse traversals only while exact serialization and raw persisted-envelope rules remain intact.
- Keep exact JSON encoding/byte-limit enforcement as final size authority.
- A conservative serialized-size lower bound may reject an impossible candidate early; it may never certify that a candidate fits.
- Optimize plain-table reconciliation only where validated shape and ownership are known. Preserve defensive handling for custom/metatable templates.
- Do not weaken depth, node-count, key-kind, non-finite, schema, envelope, or payload limits to gain speed.

### 9.3 Copy-on-write Patch

- Use Patch for small path-based changes to large table-backed roots when the write set is small.
- Clone the root and each touched ancestor on first write; share untouched subtrees only internally.
- Do not expose shared subtrees through public Record.Data, Get(), validator arguments, or caller-owned values.
- Keep the public Update callback's detached-copy contract unchanged.
- Patch operations remain ordered and atomic with respect to publication. Invalid paths, values, shapes, sizes, or validator rejection leave current data unchanged.
- Cache weak-key summaries only for private immutable subtrees with enforced ownership. Summaries may include node count, maximum depth, non-finite presence, or conservative size lower bounds.
- Test aliasing, external mutation, invalid operations, deep paths, array append/remove semantics, validation, non-finite values, exact JSON size, save, reopen, and historical compatibility.
- Benchmark sparse small-path writes and broad mutations. Copy-on-write can lose when most of the tree changes.

### 9.4 Scheduler, mailbox, coalescer, and process-local structures

- Keep FIFO selection allocation-free where possible by tracking eligible queue indexes during the existing admission scan.
- Represent non-FIFO candidates as dense numeric indexes instead of one temporary record per candidate.
- Compact scratch arrays in place only when semantics permit.
- Cache decisions against every relevant policy revision and batch parameter; clear cache metadata when ownership or terminal transitions require it.
- Use stable ID-to-slot indexes and tombstones for O(1) cancellation only if sparse scans preserve FIFO order and compaction is bounded, amortized, and order-preserving.
- Keep terminal completed/failed history bounded and head-indexed or ring-backed; retain dependency-referenced outcomes until their last dependent releases them.
- Use fixed-capacity circular buffers for traces/status, preserving chronology on reads and drains.
- Use an indexed expiry min-heap in the read coalescer only when every insert, hit, refresh, expiry, cancellation, and replacement updates the index.
- Share private immutable snapshots among cache/in-flight state only while callers still receive their required defensive copies.
- Cache unresolved-dependency counts and failed-prerequisite IDs only with a reverse dependency index that updates affected dependents and cleans up waiter entries on removal/terminalization.
- Fuse the reverse terminal preflight with inheritance-candidate collection only if terminal-before-inheritance behavior and deterministic ownership remain identical.
- Do not replace a dynamic selector with a heap until readiness, owner limits, budgets, age, deadlines, inheritance, FIFO ties, urgent streaks, DRR deficits, and fairness remain correct.
- Bound metrics and shadow selectors. Ensure instrumentation does not allocate or scan the full queue on every hot operation without a measured budget.

### 9.5 PlayerData mutation and uncertain writes

- Detach a pending batch by ownership swap when safe instead of cloning the entire batch before every flush.
- Keep a detached batch immutable while its write is unresolved.
- Preserve new mutations that arrive while an earlier write is uncertain; reconciliation must not overwrite a newer same-field update.
- Keep application effects outside retryable persistence transforms.
- Preserve stable idempotency IDs, per-key ordering, lease ownership, fencing, revision checks, and unknown-outcome reconciliation.
- Keep player-leave and shutdown work bounded and safe with uncertain writes.

### 9.6 CodeNum

- Preserve the exact numeric model and serialization format while optimizing internals.
- Benchmark arithmetic across limb counts, exponent sizes, sign combinations, common/adversarial operand ratios, and supported special values.
- Dispatch multiplication using empirically tuned thresholds for target hardware.
- Preserve exact quotient/remainder behavior and verify division corrections/interpolation invariants.
- Keep direct register-writing APIs where they reduce wrapper allocation and preserve explicit caller-owned output semantics.
- Keep scratch pools bounded; pooled limbs must never escape into persistent/public values.
- Preserve fixed-size buffer-backed exponent representation unless an alternative wins in runtime and memory at supported sizes.
- Measure native code generation on Roblox Studio or supported target hardware. Lune does not establish native-codegen gains.
- Keep arithmetic oracle tests independent from implementation and exercise precision, range, infinities, NaN, formatting, codec depth, and malformed input.

## 10. Anti-optimization folklore

Reject these claims unless a relevant benchmark supports them:

- Numeric for loops are always faster than pairs, ipairs, or generalized iteration.
- pairs and ipairs call a Lua function for every element.
- Every builtin should be localized to a local variable.
- A separate array length variable is always faster than #t.
- Manual function inlining is always faster.
- Every metatable is expensive or all metatables should be removed.
- A heap always beats a queue scan.
- SoA is always faster than AoS.
- More Actors always means more CPU throughput.
- Pooling always reduces memory.
- table.clear is always better than allocating a new table.
- Native code generation is always faster.
- A passing Lune benchmark proves Roblox performance.
- A lower GC pause proves better frame-time latency.
- An UpdateAsync error proves that the write did not commit.
- MemoryStore or MessagingService can replace DataStore durability because they are faster.

A benchmark must model relevant data shape, mutation rate, lookup pattern, cache churn, queue size, target runtime, and object lifetime before it can justify a recommendation.

## 11. Research evidence and transfer limits

The research sweep used Lune's peer-reviewed corpus and current official Luau/Roblox documentation. No directly applicable peer-reviewed study specifically measuring ordinary Roblox Luau game scripts or RecordStore was surfaced in the searched Lune corpus. This is a search/corpus limitation, not proof that Luau-specific research does not exist.

Use the literature as follows:

- **Dynamic-language VM specialization:** Deegen demonstrates bytecode specialization/quickening, inline caches, type-based fast/slow paths, code outlining, and baseline JIT generation inside a language VM. These are VM-author techniques, not application-level Luau features RecordStore can implement. Transfer the principle: keep common fast paths simple and exceptional paths explicit.
- **Interpreter representation:** AST-versus-bytecode studies on RPython/GraalVM show representation folklore does not generalize across execution engines. Do not infer that a source layout or loop syntax is faster because it is shorter or more compact.
- **Function specialization:** Inlining and speculative dispatch can remove dynamic dispatch and expose constants, but guards, code size, compilation cost, deoptimization, and cache pressure matter. Prefer stable contracts and profile-guided native annotations over manually simulating a JIT.
- **Allocation elimination:** Escape analysis and stack-allocation research describes compiler/runtime mechanisms that ordinary Luau scripts cannot request directly. Do not assume a local table is stack allocated; reduce measured temporary allocations or rely on proven compiler behavior.
- **GC and memory pressure:** Managed-runtime studies show allocation, write barriers, concurrent collector work, memory limits, and workload shape can affect throughput and tail latency. These motivate measurement on Roblox; they do not establish that Luau has the same collector or overheads.
- **Data-oriented layout:** Discrete-event and many-world simulation studies motivate organizing data around fields each pass actually touches. AoS versus SoA is workload dependent; preserve natural records where operations consume most fields or persistence/API shape requires them.
- **Serialization and cloning:** Data-intensive systems research motivates measuring graph traversal, copying, encoding, decoding, and batching as distinct costs. It does not establish Roblox JSON or DataStore latency.
- **Parallelism:** Actor/ECS research depends on explicit models and constraints. Do not transfer formal determinism results to arbitrary Roblox Actors, shared tables, Instances, or DataStore calls.
- **Benchmark methodology:** Runtime papers document warmup effects, GC effects, run-to-run variability, non-steady performance segments, ordering bias, and profiler sampling bias. Use fresh runs, randomized/interleaved trials, latency distributions, and realistic workloads instead of one warmed-up average.

### Selected peer-reviewed sources

This is a cross-runtime research reading list, not a Luau specification or a claim that the measured results transfer to Roblox. Bibliographic identifiers are included only where the retrieved paper record or paper text exposed them directly; omitted DOIs are intentionally not reconstructed from memory.

1. Haoran Xu and Fredrik Kjolstad, “Deegen: A JIT-Capable VM Generator for Dynamic Languages,” OOPSLA 2026.
2. Octave Larose et al., “AST vs. Bytecode: Interpreters in the Age of Meta-Compilation,” OOPSLA 2023.
3. Ben L. Titzer, “A Fast In-Place Interpreter for WebAssembly,” OOPSLA 2022.
4. Aditya Anand et al., “Optimistic Stack Allocation and Dynamic Heapification for Managed Runtimes,” PLDI 2024.
5. Stephen M. Blackburn et al., “Rethinking Java Performance Analysis,” ASPLOS 2025.
6. Jaromír Antoch et al., “Experimental Evaluation Methodology for the Era of No Steady Performance,” OOPSLA 2026.
7. Christoph Laaber et al., “Dynamically Reconfiguring Software Microbenchmarks: Reducing Execution Time without Sacrificing Result Quality,” FSE 2020.
8. Wenyu Zhao et al., “Advancing Performance via a Systematic Application of Research and Industrial Best Practice,” OOPSLA 2025.
9. Kaihui Gao et al., “DONS: Fast and Affordable Discrete Event Network Simulation with Automatic Parallelization,” SIGCOMM 2023, DOI 10.1145/3603269.3604844.
10. Olivier Melançon et al., “Float Self-Tagging,” OOPSLA 2025.
11. Patrick Redmond et al., “Exploring the Theory and Practice of Concurrency in the Entity-Component-System Pattern,” OOPSLA 2025.
12. Brennan Shacklett et al., “An Extensible, Data-Oriented Architecture for High-Performance, Many-World Simulation,” SIGGRAPH 2023.

### Type-system and type-checking research

These papers examine gradual typing, enforcement boundaries, migration tradeoffs, or analyzer implementation in other languages and formal calculi. They motivate strict interfaces, runtime validation, and regression fixtures; they do **not** establish Luau's exact semantics.

1. Dominic Troppmann, Aurore Fass, and Cristian-Alexandru Staicu, “Typed and Confused: Studying the Unexpected Dangers of Gradual Typing,” ASE 2024, DOI 10.1145/3691620.3695549.
2. Olek Gierczak, Lucy Menon, Christos Dimoulas, and Amal Ahmed, “Gradually Typed Languages Should Be Vigilant!,” OOPSLA 2024, DOI 10.1145/3649842.
3. Luna Phipps-Costin, Carolyn Jane Anderson, Michael Greenberg, and Arjun Guha, “Solver-based gradual type migration,” OOPSLA 2021, DOI 10.1145/3485488.
4. André Pacak, Sebastian Erdweg, and Tamás Szabó, “A systematic approach to deriving incremental type checkers,” OOPSLA 2020.
5. Luca Di Grazia and Michael Pradel, “The evolution of type annotations in Python: an empirical study,” FSE 2022, DOI 10.1145/3540250.3549114.
6. Cameron Moy, Phuc C. Nguyen, Sam Tobin-Hochstadt, and David Van Horn, “Corpse reviver: sound and efficient gradual typing via contract verification,” POPL 2021, DOI 10.1145/3434334.

The type-system papers support the following transfer-limited lessons: annotation precision, compatibility with untyped callers, and preserving behavior are separate migration goals; static hints can be mistaken for runtime enforcement; type-checker correctness and incremental diagnostic behavior need regression tests; and sound runtime boundary enforcement can have costs in languages that implement it. Luau's actual contract is defined by its own documentation and analyzer, not by these papers.



## 12. Official Luau and Roblox references

Use official sources first and re-check them when platform behavior may have changed:

- Luau type overview: https://github.com/luau-lang/site/blob/master/src/content/docs/types/overview.md
- Luau basic types: https://luau.org/types/basic-types/
- Luau table types: https://luau.org/types/tables/
- Luau type refinements: https://github.com/luau-lang/site/blob/master/src/content/docs/types/refinements.md
- Luau generic types and type packs: https://github.com/luau-lang/site/blob/master/src/content/docs/types/generics.md
- Luau additional type-system considerations: https://luau.org/types/considerations/
- Luau type functions: https://luau.org/types/type-functions/
- Luau object-oriented type patterns: https://luau.org/types/object-oriented-programs/
- Roblox type checking: https://create.roblox.com/docs/luau/type-checking
- Roblox client-server boundary validation: https://create.roblox.com/docs/scripting/security/client-server-boundary
- Luau Language Server: https://github.com/JohnnyMorganz/luau-lsp
- Luau LSP analyzer CLI source: https://github.com/JohnnyMorganz/luau-lsp/blob/main/src/main.cpp
- Luau performance guide: https://luau.org/performance/
- Luau performance guide source: https://github.com/luau-lang/site/blob/master/src/content/docs/guides/performance.md
- Luau type-informed/native optimization discussion: https://github.com/luau-lang/site/blob/master/src/content/news/2024-07-23-luau-recap-july-2024.md
- Luau function attributes: https://luau.org/syntax/
- Roblox native code generation: https://create.roblox.com/docs/luau/native-code-gen
- Roblox general performance optimization: https://create.roblox.com/docs/performance-optimization
- Roblox Improve performance: https://create.roblox.com/docs/performance-optimization/improve
- Roblox MicroProfiler: https://create.roblox.com/docs/performance-optimization/microprofiler
- Roblox MicroProfiler walkthrough: https://create.roblox.com/docs/performance-optimization/microprofiler/use-microprofiler
- Roblox profiling on hardware: https://create.roblox.com/docs/performance-optimization/test-on-hardware
- Parallel Luau and Actors: https://create.roblox.com/docs/scripting/multithreading
- DataStore documentation: https://create.roblox.com/docs/cloud-services/data-stores
- DataStore caching and versioning: https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching
- GlobalDataStore API reference: https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore
- MessagingService API reference: https://create.roblox.com/docs/reference/engine/classes/MessagingService

The Luau performance, type-system, Roblox Creator, and luau-lsp documentation in this file was checked on 2026-11-28, including the repository's pinned luau-lsp 1.70.1 workflow. Type-checking modes, solver behavior, Roblox API definitions, DataModel diagnostics, native-code-generation platform support, API thread-safety tags, service limits, cache behavior, and profiling tools can change. Verify current official documentation and the pinned CI toolchain before relying on a platform or analyzer fact.

## 13. Final performance acceptance gate

A performance change is ready only when all applicable statements are true:

- The target bottleneck was measured, not guessed.
- The benchmark matches the actual workload, input distribution, and supported scale.
- Baseline and candidate use the same environment and measurement policy.
- Improvement repeats across independent runs and is not explained by ordering, warmup, thermal state, profiler overhead, or unrelated noise.
- CPU time, tail latency, throughput, allocation, and retained memory were considered where relevant.
- Luau compiler/runtime optimizations were understood before adding manual workarounds.
- Data ownership, isolation, type, protocol, persistence, scheduling, and lifecycle invariants remain true.
- Regression, fault, type, and build checks pass for changed behavior.
- Roblox-specific claims have Roblox Studio/device/server evidence.
- The change does not create a slower cold path, unbounded cache, hidden queue, starvation risk, or operational cleanup burden.

If a target Roblox environment is unavailable, mark platform-level performance acceptance **unverified**. Do not replace it with a Lune result or a paper's result.


## 14. Luau type-system, type-checking, and strict code-generation contract

This section governs every Luau file generated, edited, refactored, or reviewed by an agent. It is deliberately stricter than the current repository CI mode guard. The goal is to make generated Luau statically checkable, accurately typed at module boundaries, and independently safe at runtime trust boundaries.

### 14.1 What the Luau type system guarantees—and what it does not

Luau is gradually typed. It combines type inference with optional annotations; it is structurally typed for ordinary table shapes. The checker provides static diagnostics and editor feedback. It does not insert general runtime validation for annotated values.

Treat these as separate layers:

1. **Static type correctness:** the checker accepts the source under the selected mode, analyzer version, definitions, and module/DataModel mapping.
2. **Runtime value correctness:** actual values satisfy assumptions after external input, deserialization, dynamic dispatch, casts, untyped modules, engine APIs, and mutable aliases.
3. **Behavioral correctness:** the program preserves the intended state transitions, error handling, ordering, security, and persistence semantics.
4. **Generated artifact correctness:** the emitted Luau parses, typechecks, builds into the intended DataModel, and runs the expected behavior.

A successful strict typecheck establishes only the first item for the analyzer's modeled program. It does not prove the other three.

Do not claim that \`--!strict\` makes Luau statically sound in the presence of \`any\`, assertions, dynamically loaded/untyped code, inaccurate external definitions, or unvalidated external data. Strict mode makes the checker more demanding; it does not eliminate every escape from the type system.

### 14.2 Mandatory mode for generated and modified code

**Every new, AI-generated, or substantively modified project-owned \`.luau\` source file must start with \`--!strict\` on its first line.**

This applies to runtime modules, server/client scripts, adapters, tests, type-check fixtures, and new benchmark code. It is not optional based on file size, perceived simplicity, or whether the code is "only a test".

- Put the directive at the top of the file, before executable source.
- Do not generate \`--!nonstrict\` or \`--!nocheck\`.
- Do not remove an existing \`--!strict\` directive to make a patch typecheck.
- Do not downgrade a strict file when an inference error appears. Correct the inferred contract, add a narrow annotation, improve the boundary type, or fix the analyzer configuration.
- If a modified legacy project-owned file is not strict, migrate it as part of the change. Resolve its diagnostics rather than copying the old mode forward.
- Do not use \`--!nocheck\` for fixtures intended to test a solver issue. An expected-negative fixture must itself be parsed and typechecked in strict mode and fail at the specifically declared diagnostic.
- Type directives control static analysis; they do not change runtime validation, permission checks, or error handling.

The current CI guard is narrower than this policy: the typecheck workflow explicitly asserts \`--!strict\` only for the consolidated \`RecordStore.luau\` file, then analyzes the other included source modules using their declared modes. \`src/AlyaNum/*\` is excluded as pinned upstream source due to annotations unsupported by the pinned analyzer. This policy must not be reported as an already-enforced repository-wide CI invariant. A future CI change may extend the first-line strict guard to all project-owned Luau files, but do not silently edit CI as part of an unrelated source change.

Existing vendored or intentionally imported third-party source may retain its upstream mode only when:
- it is clearly isolated from project-owned code;
- the exact file/path and analyzer limitation are documented;
- it is not used as a template for generated project code; and
- its runtime compatibility is tested separately.

### 14.3 Strict, nonstrict, and nocheck semantics

Luau has three per-file inference modes:

- \`--!strict\`: performs the most demanding inference/checking mode. It tracks assignments and uses inferred and explicitly annotated types to reject incompatible operations.
- \`--!nonstrict\`: performs type analysis but is more permissive. When it cannot establish a type for some variables, it may infer \`any\`, allowing otherwise unchecked operations.
- \`--!nocheck\`: disables type inference/type diagnostics for that file. The program can still fail at runtime.

The default mode is nonstrict unless the host/editor/project default is changed. In Roblox Studio, \`Workspace.LuauTypeCheckMode\` sets the default for scripts; the file directive overrides the default. Tooling may also use project or \`.luaurc\` configuration. Therefore, inspecting only a Studio setting or only the file is not sufficient: inspect the directive and the actual analyzer invocation.

Do not describe nonstrict as "types only apply to annotated variables" in a way that implies all inferred values are safe. Underconstrained values may become \`any\`, and \`any\` permits unchecked use. Do not describe nocheck as a weaker form of strict; it removes the type feedback this policy requires.

### 14.4 \`any\`, \`unknown\`, \`never\`, and type escapes

These types have materially different meanings:

- \`any\` is an escape hatch. It can be used as any type and can flow into typed values without the checker enforcing the relationship. It is the largest source of avoidable type unsafety in an otherwise strict file.
- \`unknown\` can hold any runtime value, but cannot be used as a more specific value until it is narrowed or validated. It is the correct default for data whose shape is not yet established.
- \`never\` is the bottom type: no value inhabits it. It can represent an impossible branch or a function path that does not return normally.

Rules:

- Use \`unknown\` for decoded JSON, DataStore envelopes, remote arguments, generic external responses, optional service results, and values from a deliberately dynamic boundary.
- Narrow with \`type\`, \`typeof\`, equality checks, discriminants, \`IsA\`, table-key/value validation, or a dedicated schema parser before using a narrower type.
- Never replace \`unknown\` with \`any\` just to silence a diagnostic.
- Do not declare public callbacks as \`(...any) -> any\` when a generic function or explicit argument/return pack can preserve the actual contract.
- Do not use \`{[string]: any}\` as the default type for application records, service options, configuration, queue items, or protocol envelopes. Use a named structural type, typed indexer, discriminated union, or validated unknown input.
- Keep legacy \`any\` escapes visible. Do not expand their scope or let them escape into unrelated public APIs.

### 14.5 Type assertions are not runtime casts or validators

The \`::\` operator is a static type assertion/coercion understood by the checker. It does not convert the runtime value, validate its shape, clone it, sanitize it, or make it safe.

Luau checks whether an assertion is permitted by its static type relationship; an assertion to \`any\` is an especially broad escape. A type assertion that compiles is not proof that the runtime value satisfies the asserted type.

Allowed pattern:

1. Receive an \`unknown\` value.
2. Check its runtime primitive/class/shape and every required field.
3. Check semantic constraints, bounds, and cross-field invariants.
4. Only then construct a typed value, or use a narrow assertion at the exact point where the checker cannot express the established invariant.
5. Test both accepted and rejected runtime inputs.

Disallowed pattern:

- \`value :: SomeType\` because the analyzer reports an error;
- \`value :: any :: SomeType\` to bypass a failed conversion;
- asserting an unvalidated network or persisted table to the application profile type;
- asserting a function, class, metatable, or callback to an unrelated type;
- broad casts around a whole module/API when only one field or function needs adaptation.

If a cast is necessary because of a known analyzer limitation, name that limitation, narrow the cast to the smallest expression, leave a clear explanation next to it, and add a regression fixture for the intended contract. Do not use a comment as a substitute for runtime validation.

### 14.6 Public APIs and module contracts

Every module boundary is an independent contract. Strictness inside one file does not make every consumer strict or guarantee that a runtime value passed by another module is valid.

For a project-owned public ModuleScript:

- Export public type aliases using \`export type\`; keep implementation-only aliases private.
- Exported functions and methods must have explicit parameter types and explicit return types. Include all return values, including status/result codes and optional error strings.
- Public callback types must specify argument types, return types, optionality, and whether multiple returns are part of the contract.
- Public configuration and options tables must have named field types, required/optional distinctions, and precise string unions for finite choices.
- Public state/result records should use discriminated unions or literal status fields when the valid fields depend on the state.
- Make ownership and mutation rules visible in the type/API shape where possible: read-only input contracts, separate mutable output values, callback ownership, and whether tables are copied or retained.
- Keep internal implementation details private. Do not export a type merely because a consumer could use it; export the stable interface only.
- Consumer modules should import the exported type from the actual module and use it rather than re-declaring a structurally similar local copy.
- If a shared type creates a module cycle, move it to a low-dependency contract module or invert the dependency. Do not normalize \`require(... ) :: any\` as a module-cycle solution.
- A module's runtime return table and its exported types must agree. Type aliases are not runtime exports and do not add values to the returned table.

Example contract shape:

~~~luau
--!strict

export type SaveResult =
    { status: "saved", revision: number }
    | { status: "conflict", current_revision: number }
    | { status: "failed", error: string }

export type Store = {
    SaveAsync: (self: Store, key: string, data: unknown) -> SaveResult,
}
~~~

The example illustrates the shape of a contract; it is not a substitute for the repository's actual return-code or adapter conventions.

### 14.7 Function inference, annotations, and callbacks

Luau can infer many local types, including contextual parameter types and generic identity relationships in strict mode. Do not add redundant annotations to every local. Do make public and ambiguous boundaries explicit.

Add annotations when:
- a function is exported or forms a cross-module/public API;
- a callback's expected parameter or return types are not obvious from context;
- a recursive function needs its return type established before recursive use;
- an empty table needs a specific element/indexer type;
- a heterogeneous or optional result needs an explicit union;
- inference has widened to \`any\` or an overly broad table shape;
- a method's \`self\` type is not inferred precisely;
- a generic relationship should be preserved across input and output;
- a solver-sensitive expression otherwise loses a type fact.

Do not:
- annotate a value with \`any\` merely to make a generic reusable;
- erase literal states into \`string\` when only a finite set is valid;
- type a function parameter more broadly than the function actually supports;
- claim a return type that the implementation does not establish on every path;
- hide a missing return path with an assertion;
- replace a precise inferred generic with an unnecessarily monomorphic type.

For object-style modules, use a named data type, a metatable/class type, and an explicit \`self\` annotation on methods where required by the checker. The established pattern is \`typeof(setmetatable(...))\`; the new type solver also supports the \`setmetatable<Data, typeof(Class)>\` type function. Use the form accepted by the repository's pinned analyzer and fixture it before applying the pattern broadly.

### 14.8 Generics and type packs

Use generics to preserve a relationship, not merely to avoid writing a type.

- A generic function such as \`identity<T>(value: T): T\` preserves the input type as the output type.
- A generic container can preserve the element type through creation, insertion, lookup, and iteration.
- Explicit generic instantiation (\`functionName<<SomeType>>(arguments)\`) is available when an argument does not give the checker enough information to infer a type parameter, such as constructing an empty typed collection.
- A variadic type pack \`...T\` represents zero or more arguments/returns of the same type \`T\`.
- A generic type pack \`U...\` represents a sequence of zero or more types that may be heterogeneous. Use it when forwarding callbacks or preserving arbitrary argument/return tuples.
- Do not approximate a known callback with \`(...any) -> any\`. Use a concrete function type or a generic pack.
- Avoid needless generic parameters that do not connect inputs, stored state, callbacks, and outputs.
- Add fixtures for the exact generic relationship a public API promises; test both correct instantiation and deliberately invalid argument/return types.

### 14.9 Unions, optional types, refinement, and control flow

Model runtime alternatives explicitly:

- Use \`T?\` for \`T | nil\` when nil is the only additional state.
- Use literal/discriminated unions for state machines and tagged results rather than a loosely related set of optional fields.
- Check a discriminant before reading fields specific to a variant.
- Use impossible branches and exhaustive handling deliberately; \`never\` can help expose a newly added unhandled variant.
- Use \`type(value)\` for Luau primitive categories and \`typeof(value)\` for Roblox datatypes and runtime Roblox values.
- Use \`IsA\` or other documented engine predicates to validate Instance class expectations before using a class-specific operation.
- Prefer early returns for invalid/nil cases. Current Luau refinement behavior preserves many facts after an early-return or throwing guard; do not keep obsolete assertions solely because an older checker once lost the refinement.
- A check on a table property can refine that property, but do not assume a mutable property or captured variable remains unchanged after an arbitrary function call, callback, yield, or mutation.
- When a captured upvalue or a value changed in a loop causes a refinement diagnostic, first inspect the exact control flow and analyzer version. Copy a validated value into a new local when that gives it a stable, explicit lifetime; do not cast the old variable without proof.
- Avoid guards with hidden side effects. Validate once, store the validated value, and then use that value.
- Keep a clear distinction between proving that a value is non-nil and proving that it satisfies a larger structural or semantic contract.

Do not treat an optional check as proof of numeric validity. For example, a number may still be NaN, infinite, outside a bound, or inconsistent with related fields.

### 14.10 Table typing: sealed, unsealed, and generic

Luau tracks table types in different states:

- **Unsealed tables** are commonly created by table literals and can gain new properties while their shape is being inferred in the creation scope. They are exact: properties are expected to be named by the inferred shape; missing properties can be treated as nil only where optional.
- **Sealed tables** commonly result from an explicit table annotation or a function return. They are inexact and support width subtyping: a table with additional fields can satisfy a type that requires fewer fields.
- **Generic table types** describe a required structural interface when the checker does not have a concrete table shape.

Rules:

- Type empty collections at creation when the element or indexer type is known, e.g. \`local pending: {WorkItem} = {}\`.
- Use \`{T}\` for a numeric array of T, and \`{[KeyType]: ValueType}\` for a dictionary/indexer. Add named properties explicitly when a table is a record with both indexer and fixed fields.
- Use optional properties (\`field: T?\`) only when absence is a real state. Do not use optional fields to conceal incomplete initialization.
- Keep records structurally stable and include required fields in all construction paths.
- Do not confuse the checker’s sealed/unsealed shape with runtime immutability. A sealed type does not freeze a table. \`table.freeze\` is a runtime API; a local binding declared \`const\` is a binding rule, not proof that the referenced object is deeply immutable.
- \`table.clone\` does not make nested tables deeply detached. Type annotations do not change aliasing or ownership.
- Do not use overly broad indexers when the application knows a finite schema; use a named record type.
- A table's inferred shape must be tested at the consumer boundary, not only at the construction site.

### 14.11 Module imports, exported types, and dependency cycles

- Luau type aliases are file-local unless explicitly declared with \`export type\`.
- A consumer can refer to an imported exported type through the module value, e.g. \`local StoreModule = require(...)\` then \`StoreModule.Store\`.
- A type-only export does not create a runtime member. Keep the runtime table and \`export type\` declarations intentionally aligned.
- Prefer acyclic module dependencies for both runtime and type resolution. Move shared contracts to a low-level module that does not depend on the modules consuming it.
- Avoid requiring modules through dynamic expressions when static module resolution is available.
- Avoid \`require(module) :: any\` as a workaround for unresolved imports. First inspect the Rojo project mapping/sourcemap, require path, circular dependency, and analyzer settings. If a narrow bridge remains necessary, isolate it in one adapter and keep a public typed facade.
- Test both the defining module and at least one consumer module. A module can typecheck in isolation while its exported API fails when imported or instantiated by a consumer.

### 14.12 Type functions and metatable type functions

Luau supports analysis-time type functions. They execute in the type-analysis environment and operate on types; they are not ordinary runtime functions and do not validate runtime values. The type library can inspect and construct types. Built-in type-level \`setmetatable\` and \`getmetatable\` facilities are part of the newer type solver.

Use type functions only when a simpler named alias, generic, union, or explicit structural contract is insufficient.

- Keep type functions deterministic and limited to type construction/transformation.
- Never rely on a type function to sanitize runtime data or cause a runtime side effect.
- Keep generated type-level abstractions small enough that consumers can understand the resulting inferred type.
- Add a positive and negative fixture for every public type-function abstraction.
- Verify the syntax and behavior against the repository's pinned analyzer version. Do not assume that an example from current upstream docs is supported by an older pinned LSP binary.
- Do not solve an ordinary API typing problem with a custom type function merely to avoid a clear exported type.

### 14.13 Roblox engine types, sourcemaps, and analyzer environment

Static results are only as accurate as the environment model loaded into the analyzer.

For Roblox project code, use the Roblox platform mode and the same API definitions and DataModel mapping the project actually uses:

- \`luau-lsp analyze --platform=roblox\` loads Roblox platform support and engine API types.
- \`--definitions=...\` loads additional definitions into the global environment. Definition files are part of the trusted analyzer input: stale or over-broad definitions can create false acceptance or false errors.
- \`--sourcemap=...\` maps filesystem modules to Roblox DataModel paths so instance-based requires and children can resolve.
- A missing or stale sourcemap can make a valid module path appear invalid or resolve a different instance. Rebuild it after changing Rojo project mappings, filenames, ModuleScript paths, or folder structure.
- Use the analyzer version pinned by the repository workflow, not an unpinned globally installed version.
- Inspect \`--settings\`, \`.luaurc\`, \`--base-luaurc\`, per-file directives, and any \`--ignore\` configuration when results differ between Studio and CI.
- Keep analyzer diagnostics, autocomplete/hover, and Studio's own Script Analysis conceptually separate; they may not have identical configuration or DataModel knowledge.

**Current Luau LSP DataModel limitation:** the language-server diagnostics checker has historically resolved DataModel Instance values to \`any\` by default to reduce false positives, even when autocomplete/hover can resolve the instance. The \`luau-lsp.diagnostics.strictDatamodelTypes\` setting enables stricter DataModel diagnostics and is off by default in the language-server configuration checked for this handbook. The repository's current main source-analysis command uses \`--platform=roblox\`, a global definitions file, and a Rojo sourcemap, but does not pass the strict-DataModel settings file to that broad source-analysis invocation. Its dedicated DataModel fixtures do use settings with strict DataModel diagnostics enabled. Therefore, a green broad analyzer run is **not** proof that every DataModel path and child Instance is strictly typed.

When a change depends on DataModel child resolution or class-specific members, run a fixture/analyzer invocation with a current Rojo sourcemap and strict DataModel diagnostics enabled. Validate with Studio where engine-specific inference or runtime behavior matters. Do not paper over missing DataModel types with \`any\`.

### 14.14 Runtime validation at trust boundaries

Static annotations do not validate external values. Runtime validation is mandatory for values from:

- RemoteEvents, RemoteFunctions, and any client-controlled request;
- DataStore, MemoryStore, MessagingService, HTTP, file/config input, and decoded/serialized payloads;
- third-party modules, dynamic module boundaries, plugin/user-supplied callbacks, and untyped dependencies;
- Roblox APIs whose return is optional, can be removed, can be streamed out, or depends on external lifecycle.

At these boundaries:

1. Accept as \`unknown\` or the narrowest honest raw type.
2. Validate primitive/class identity and table shape.
3. Validate required and optional keys separately; reject unexpected types instead of silently coercing.
4. Validate finite numeric values, allowed ranges, lengths, depth/node budgets, and cross-field invariants.
5. Validate authorization, ownership, rate limits, and state transitions independently of type correctness.
6. Convert to a fresh typed internal value when caller mutation or external aliasing is possible.
7. Return an explicit error/result type and keep failure paths observable and fail-closed.

For Roblox remotes, do not annotate an incoming value as \`Vector3\` and then assume the client supplied a valid Vector3. Check \`typeof\`, reject NaN/infinite or out-of-range components as appropriate, validate permissions and rate limits, and only then use it. For persisted profile data, decode into \`unknown\`, validate the envelope and schema before converting to the current internal type. Preserve the RecordStore rule that malformed, future, or unsupported persisted data must not silently become defaults.

### 14.15 Analyzer diagnostics and type error correction loop

When the analyzer reports an error:

1. Capture the exact file, line, column, diagnostic category, pinned analyzer version, mode, settings, definitions, and sourcemap.
2. Determine whether it is a syntax error, type error, unknown global/module, missing DataModel type, lint diagnostic, or analyzer/tool failure.
3. Read the inferred types around the smallest failing expression. Do not infer the type from the intended runtime design alone.
4. Trace the type through its origin, assignments, branches, mutations, callbacks, imports, and returns.
5. Fix the first incorrect or underconstrained boundary rather than casting the final expression.
6. Add the narrowest explicit annotation or helper that expresses the real invariant.
7. Run the same analyzer command again, then the fixture corpus and relevant project regressions.
8. If the diagnostic is caused by a known analyzer limitation, reproduce it in an isolated fixture, pin the tool version/issue, and preserve the narrow workaround. Do not suppress adjacent real errors.
9. If the analyzer version has changed, re-evaluate known failures and update fixtures only after the new behavior is confirmed.

Never:
- change a strict file to nonstrict/nocheck;
- add \`any\` or \`:: any\` broadly;
- add \`--!nolint\`, broad lint suppressions, or \`--ignore\` globs to bury a type error;
- weaken a public return type to \`any\`;
- change an expected-negative fixture to pass without explaining the runtime contract;
- mark a known bug as XFAIL without a pinned upstream issue and exact diagnostic expectation;
- report "typechecked" if only syntax parsing, editor hover, or a partial folder run was performed.

### 14.16 Type-check regression fixtures

Use the existing \`typecheck/fixtures\` harness as the canonical pattern.

- Every fixture source begins with `--!strict` on its first line, as required by Section 14.2. Do not add a `--!nonstrict` or `--!nocheck` fixture.
- A positive fixture must produce no analyzer diagnostics.
- A negative fixture must produce the expected diagnostic category at the declared source line. Do not depend on fragile full diagnostic wording unless that exact wording is the behavior being tested.
- A known solver bug must be an explicit \`known-type-error\`/XFAIL with an upstream issue URL, pinned analyzer version, expected line, and an expiry condition. An XPASS is a signal to re-evaluate and remove or update the stale expectation; it should not be auto-accepted.
- A negative fixture that fails to parse is not evidence of a type error.
- A fixture that reports errors only because definitions or a sourcemap are missing is invalid calibration.
- Test both the definition site and a realistic consumer/import site for exported module types.
- Test valid and invalid variants for public generics, tagged unions, optional fields, DataModel child class assumptions, callback packs, and external payload decoders where the feature is relevant.
- Keep fixture setup deterministic and report analyzer version, command, settings, and exact diagnostic line.

Do not edit the fixture runner, manifest, settings, or expected failure lines merely to make a candidate green. A fixture change requires an explicit explanation of why the test expectation or analyzer baseline changed.

### 14.17 Code-generation acceptance checklist

Before accepting generated or AI-written Luau, verify all applicable items:

- [ ] The file begins with \`--!strict\` on its first line.
- [ ] No new \`--!nonstrict\` or \`--!nocheck\` directive exists.
- [ ] No new unreviewed \`any\`, \`:: any\`, broad cast, or diagnostic suppression exists.
- [ ] Public module functions, callbacks, option tables, results, and exported types are explicit and agree with the runtime implementation.
- [ ] Empty tables and heterogeneous/optional states have intentional types.
- [ ] Generic inputs/outputs preserve their relationships; type packs are used instead of \`any\` where appropriate.
- [ ] All type assertions are justified by a preceding runtime check or a documented internal invariant.
- [ ] External, remote, and persisted values are runtime-validated before entering typed internal state.
- [ ] The correct Roblox definitions, platform mode, Rojo sourcemap, analyzer settings, and pinned analyzer version were used.
- [ ] Positive and negative type fixtures cover new public contracts or solver-sensitive patterns.
- [ ] The complete source-analysis workflow, focused regressions, appropriate Rojo builds, and relevant integration tests pass.
- [ ] Any remaining diagnostic is categorized and explicitly reported; it has not been hidden by changing the mode or broadening a type.

A generated patch is **not accepted** merely because it looks plausible, the editor shows autocomplete, the parser accepts it, or a single file typechecks in isolation.

### 14.18 Repository-specific typecheck truth table

The following describes the repository as inspected on 2026-11-28; it is a snapshot, not a promise that future CI versions remain identical:

| Check | Current behavior | What a pass establishes |
| --- | --- | --- |
| RecordStore strict guard | Python asserts the consolidated \`src/PlayerDataInitializer/RecordStore.luau\` file starts with \`--!strict\` | That file has the required directive |
| Source analyzer | \`luau-lsp analyze --platform=roblox\` with pinned Roblox definitions and Rojo sourcemap analyzes \`src/**/*.luau\` except \`src/AlyaNum/*\` using each file's declared mode | Included files have no analyzer diagnostics under their current declared modes and current analyzer environment |
| AlyaNum exclusion | \`src/AlyaNum/*\` is excluded because its pinned upstream generic metatable annotations are unsupported by the pinned LSP version | Nothing about static type correctness of those excluded files |
| Strict DataModel fixtures | Dedicated fixtures use a sourcemap and settings enabling strict DataModel diagnostics | The tested DataModel paths/classes typecheck or fail as expected |
| Broad DataModel source diagnostics | The broad source analyzer command does not pass the strict DataModel settings file | A green broad run does not prove all DataModel values avoid \`any\` |
| Type fixtures | Positive, negative, and known solver-regression cases are matched by diagnostic category and source location | The pinned analyzer behaves as expected for those fixtures |
| Roblox runtime | Lune/mock workflows do not execute in the Roblox engine | No Studio or live-engine guarantee |

Do not change this table by assumption. Re-read \`.github/workflows/luau-typecheck.yml\`, the fixture manifest, and analyzer configuration before claiming a CI change has closed one of these gaps.

### 14.19 Type-system and code-generation acceptance gate

A type-sensitive change is complete only when:

- all newly generated or modified project-owned Luau files are strict;
- no type escape has been introduced without a narrow, tested reason;
- module contracts are explicit and the consumer agrees with the producer;
- all external data is validated at runtime;
- analyzer configuration is complete and accurately described;
- positive, negative, and relevant regression fixtures behave as intended;
- the repository's pinned typecheck workflow and relevant broader checks pass;
- platform-specific behavior has Studio/device evidence where it matters; and
- unresolved tool limitations, vendor exclusions, or static-analysis gaps are stated rather than hidden.

Type correctness, runtime validation, and behavioral correctness are separate acceptance dimensions. A change must satisfy each dimension relevant to its risk.

## 15. Luau execution pipeline, compiler directives, and bytecode fast paths

This section supplements Sections 3 and 5. It describes how to reason about Luau's actual execution path without treating VM implementation details as a stable application API.

### 15.1 Identify the execution layer before optimizing

A Roblox script passes through multiple layers. Keep claims about each layer separate:

1. **Source semantics:** the observable behavior required by Luau and the script's contract.
2. **Parsing and compilation:** source is parsed, analyzed where applicable, and compiled to Luau bytecode.
3. **Bytecode execution:** the Luau VM interprets bytecode using specialized instructions and fast paths.
4. **Optional native compilation:** supported Roblox targets may compile selected functions or scripts to native code.
5. **Roblox engine boundary:** Instance operations, physics, rendering, replication, signals, task scheduling, and cloud services execute through engine facilities.
6. **Operating environment:** CPU architecture, memory pressure, device thermal state, server load, network quality, and platform-specific deployment affect the observed result.

A source-level change can affect one layer while leaving the actual bottleneck in another. A faster arithmetic loop does not materially improve a path dominated by DataStore latency. Fewer Luau instructions do not necessarily mean fewer engine calls, less replication, fewer physics steps, or lower frame time.

For every proposed optimization, state which layer it targets and how the measurement isolates that layer. Do not infer engine cost from bytecode shape, or bytecode performance from source length.

### 15.2 Optimization directives and their scope

Roblox documents the following source directives:

- `--!optimize 0` disables compiler optimizations for the script.
- `--!optimize 1` requests basic optimizations and is the documented Studio/testing default.
- `--!optimize 2` requests more aggressive optimizations and is the documented live-game default.
- `--!native` requests native code generation for the script where supported and profitable.
- `@native` requests native compilation for the annotated function, subject to target support and compiler profitability.
- `--!strict` controls static type checking. It is not a runtime speed directive and must remain required under Section 14.

Rules:

1. Do not add `--!optimize 0` to hide a compiler issue, make a benchmark agree with an expected output, or work around an invalid side effect.
2. Do not add `--!optimize 2` merely because the number is larger. The production default may already be level 2, and forcing a directive can make Studio and live behavior less representative of the intended deployment.
3. Do not make a repository-wide directive change without checking the actual host, script type, target platform, current Creator documentation, and CI/Studio behavior.
4. When diagnosing an optimizer-sensitive discrepancy, create a minimal reproduction and compare optimization levels with the same toolchain and runtime. Preserve the reproduction as a regression fixture when the behavior is relevant to the project.
5. Record the optimization directive and native-code-generation state in performance reports. Do not compare measurements from different compiler settings as though they were the same configuration.
6. The exact set of transformations at each level is not a complete stable public contract. Roblox documents broad levels, not a permanent exhaustive opcode-by-opcode optimization guarantee. Re-check the official directive documentation before relying on details.
7. Do not claim that a Luau CLI option, upstream Luau feature, upstream JIT, or standalone VM behavior is deployed in Roblox. Confirm the corresponding Creator documentation and actual target runtime first.

Official directive reference: https://create.roblox.com/docs/luau/comments

### 15.3 Bytecode inspection: diagnostic use only

Luau bytecode and compiler source can explain a measured result. They are useful for identifying whether source became a specialized operation, but they are not a reason to contort correct code around an internal opcode.

Common bytecode concepts include:

- **Global imports:** known global access chains may be captured as imports at script load.
- **Constant-key table access:** known string keys can use specialized table access and update instructions.
- **Method calls:** colon calls can compile to a name-call path that avoids a separate method lookup and receiver argument setup.
- **Builtin fast calls:** recognized builtin calls can use dedicated fast-call instructions or host implementations.
- **Generalized iteration:** compiler-recognized iteration forms use specialized loop machinery.
- **Closure creation:** certain eligible closures can use cached closure objects.
- **Constant folding and peephole rewriting:** compile-time values and nearby instruction sequences may be simplified.
- **Inlining and loop unrolling:** documented in the standalone compiler's optimization discussion for eligible cases; they are compiler decisions, not guarantees for every Roblox script.

You may encounter opcode names such as `GETIMPORT`, `GETTABLEKS`, `SETTABLEKS`, `NAMECALL`, `FASTCALL`, `FORGLOOP`, and `DUPCLOSURE`. Use them to understand a concrete compiler output only.

Rules:

- Do not depend on a particular opcode existing for correctness.
- Do not write tests that assert an internal opcode sequence unless the test specifically guards a pinned compiler integration and has a clear maintenance policy.
- Do not use bytecode size as a substitute for runtime timing, CPU samples, allocation observations, or target-device frame traces.
- Record the exact Luau compiler/runtime revision when publishing an opcode-level explanation.
- If an upstream bytecode or compiler change alters the output, re-measure before rewriting source to restore the old output.
- Never manually encode VM internals, patch bytecode at runtime, or depend on unsupported compiler internals in production code.

Upstream implementation references: https://github.com/luau-lang/luau/tree/master/Bytecode and https://github.com/luau-lang/luau/tree/master/Compiler

### 15.4 Fast method-call form

Prefer a colon call when the method is actually defined and intended to receive that receiver:

~~~luau
local value = object:Compute(argument)
~~~

Do not mechanically rewrite this to:

~~~luau
local value = object.Compute(object, argument)
~~~

Luau has a specialized name-call path for colon syntax. A manually expanded lookup can require an additional method access and may prevent the compiler from using the method-call fast path.

This is not permission to change call semantics. Before changing either form, verify:

- the function is a method on that object;
- the receiver is the intended `self`;
- the method lookup is not intentionally captured, overridden, or passed as a value;
- a metamethod or proxy does not make the lookup behavior significant; and
- the argument evaluation order and side effects remain equivalent.

Do not convert a function-valued property or a deliberately detached callback into colon syntax. Measure any unusual hot path after preserving its exact receiver behavior.

### 15.5 Builtin fast calls

Luau recognizes fast paths for many standard builtins when the call target and argument types match the specialized operation. The documented set includes common operations from categories such as:

- assertions and runtime type inspection;
- raw table access and equality;
- metatable access and mutation;
- number/string conversion;
- most common math operations;
- bit32 operations;
- selected string and table operations.

Examples of builtins with recognized fast paths include `assert`, `type`, `typeof`, `rawget`, `rawset`, `rawequal`, `getmetatable`, `setmetatable`, `tonumber`, `tostring`, common `math` functions, `bit32`, and selected `string`/`table` functions. Exact eligible overloads and compiler behavior can evolve.

Rules:

1. Prefer the documented builtin with the correct native argument types. A fast path may require a numeric argument where a string or arbitrary object would trigger a general fallback.
2. Do not wrap a builtin in a custom helper on a hot path unless the helper adds a real contract, avoids more expensive work, or benchmarks faster.
3. Do not manually cache every builtin in a local. Global import optimization already handles common immutable access chains, and a local alias is not automatically faster.
4. Do not assume every method form receives the same builtin fast path as a direct global function call.
5. The documented example `string.byte(s, i)` can be a better fast-call candidate than `s:byte(i)`; use the form that matches the actual string operation and verify it on the target.
6. Do not replace a semantically clear builtin with bit manipulation, raw access, or a hand-written loop unless the alternate behavior is equivalent and measurements justify it.
7. For `bit32.extract`, keep field position and width constant where that is the intended protocol; constant parameters allow the compiler to specialize more aggressively.
8. `select` has specialized handling for common uses. Do not build a custom vararg-count mechanism merely to avoid it.
9. Some math operations accept vector forms or can use specialized implementations, but never pass a value of a different type merely to trigger a speculative fast path.
10. Do not infer that a builtin is allocation-free, constant-time, or faster on all input sizes simply because a fast-call instruction exists.

Official guide: https://luau.org/performance/

### 15.6 Globals, imports, environments, and dynamic loading

Luau can optimize common access chains for standard globals and known constant keys. Keep common code's environment stable.

- Do not introduce `getfenv`, `setfenv`, or `loadstring` into a hot module as a metaprogramming shortcut. They can make the environment impure and invalidate global import optimizations.
- Do not enumerate or mutate an environment table to discover dependencies when static requires and explicit dependency injection are available.
- Do not replace explicit module dependencies with string-built dynamic loading.
- Do not use globals as a service locator when a stable module-level reference is appropriate.
- Do not hide mutable dependencies behind a global alias and then assume the alias is immutable.
- Do not sacrifice sandboxing, testability, security, or dependency clarity to preserve a compiler optimization.
- When an optimization depends on a global remaining unmodified, prove that assumption in the module's dependency and mutation model.

### 15.7 Closure caching, upvalues, and immutable captures

Luau can cache some closures when their captured upvalues are immutable or otherwise eligible. This can reduce repeated closure allocation in patterns such as module-level callbacks, but the optimization is a compiler heuristic and may change.

- Use module-level shared callbacks when the callback behavior is genuinely identical across all owners.
- When per-owner state is required, pass an explicit context or use a small stable record rather than assuming equivalent closures have stable identity.
- Do not use the identity of a closure as a durable operation ID, session token, cache identity, or authorization key.
- Do not key persistent state by a function object that the compiler may cache or recreate differently.
- Do not introduce mutation of captured upvalues inside a closure merely to force or prevent caching.
- Keep callback lifetime and captured-object lifetime explicit. A cached closure can still retain the values it captures.
- A closure that captures a large profile, Player, Instance hierarchy, or queue can extend the lifetime of those objects. Disconnect subscriptions and clear references when the owner ends.
- Benchmark closure-heavy sort comparators, pcall wrappers, event connections, task scheduling, and per-item callbacks before introducing a shared-function rewrite.
- Do not remove a helper function just because one call appears in a trace; the compiler may already optimize eligible calls, and clarity is part of correctness.

### 15.8 Optimization-level semantic regression: captured side effects

An upstream Luau issue reported an optimization-level-dependent result for an expression that reads a captured local and mutates that same captured local within the argument evaluation of a builtin call. The report was opened in October 2026 and includes maintainer guidance to avoid relying on this expression pattern.

Required coding rule:

- Do not combine a read of a captured mutable local and a side effect that mutates that same local inside one complex expression or builtin argument list when the result depends on sequencing.
- Split the read and mutation into separate statements.
- Make the state transition explicit and locally ordered.
- Add a focused regression test if the affected pattern is introduced or repaired.
- Test at the same optimization level and target runtime used by the shipped code.
- Do not generalize this specific issue into a claim that all Luau argument evaluation is undefined or that every builtin changes behavior under optimization.

Safer pattern:

~~~luau
local previous = capturedValue
capturedValue += 1
consume(previous)
~~~

Issue reference: https://github.com/luau-lang/luau/issues/3079

Treat that issue as a concrete optimizer-sensitive edge case, not as a general language specification. If its status or affected compiler revisions change, re-check the upstream issue and current compiler before changing this rule.

## 16. Builtin math, bit operations, strings, and numeric correctness

### 16.1 Choose the representation that matches the invariant

- Use integer arithmetic for bounded integer counters when the value domain and overflow semantics are explicit.
- Use floating-point arithmetic for values that are inherently approximate or normalized.
- Use fixed-width bit32 operations for packed flags, bounded masks, protocol fields, and bit-oriented algorithms.
- Use CodeNum for the repository's explicitly supported extended-precision and special-value domain; do not replace it with an ordinary number because the common case happens to be small.
- Use Roblox datatypes when an engine API contract requires those datatypes.
- Use native Luau `vector` only when the data path and supported APIs can retain that representation without repeated conversions.

Do not let representation choices silently narrow precision, range, sign behavior, NaN/infinity handling, serialization format, or public API compatibility.

### 16.2 Numeric guardrails

- Check finite values at trust boundaries using a predicate that rejects NaN and both infinities when finite input is required.
- Do not rely on ordinary comparisons alone to reject NaN; comparisons with NaN have special behavior.
- Validate bounds before multiplication, indexing, quantization, or allocation-size calculation.
- Avoid integer overflow in products such as count × element-size, offset + length, and capacity calculations. Check each operand and the result against the relevant maximum before using it.
- When converting float values to integer fields, define rounding, truncation, saturation, and out-of-range behavior explicitly.
- Distinguish exact integer range from display formatting. A number can format as an integer while having already lost precision.
- Avoid repeated conversion between decimal strings, numbers, and limb representations inside a hot arithmetic loop.
- Preserve signed zero, infinities, and NaN behavior where CodeNum or an API contract explicitly supports them.
- Test numeric boundary values and malformed encodings as well as common random values.

### 16.3 Math and distance calculations

- Prefer squared-distance comparison when only a range check is needed: compare the squared distance against the squared radius instead of calculating a square root.
- Use dot products for projection, angle thresholds, and vector comparisons when the formula is mathematically equivalent.
- Normalize only when a unit vector is actually required. Check for a zero or near-zero magnitude before normalization when zero input is possible.
- Avoid repeated construction of the same CFrame, Vector3, or intermediate values inside a loop if a single computed value can be safely reused.
- Hoist values that are invariant for the entire operation, not values whose ownership, policy, time, or external state can change during the loop.
- Do not reorder floating-point operations blindly. Rounding, cancellation, overflow, NaN, and signed-zero behavior can change.
- Do not replace a stable numerical algorithm with a faster approximate one without an explicit error budget and edge-case tests.
- Use `math.clamp` and similar builtins for their intended semantics; do not assume a custom branch sequence is faster.

### 16.4 String and formatting paths

- Treat string formatting and concatenation as allocation and traversal work.
- Avoid formatting a value merely for comparison or control flow when a numeric or structural comparison is available.
- Avoid repeated `string.sub`, pattern parsing, JSON encoding, or decimal conversion on the same unchanged input inside one operation.
- If constructing many fragments, compare a pre-sized or bounded fragment array plus `table.concat` with repeated concatenation at actual fragment counts and sizes.
- Do not allocate a fragment table for a short fixed message when direct concatenation is clearer and cheaper.
- Use plain string searches when pattern syntax is unnecessary; use patterns when their matching semantics are required.
- Keep externally visible formatting stable. CodeNum formatting, special tokens, exponent output, and rounding are API behavior, not incidental implementation details.
- Do not cache formatted strings beyond their valid source-value lifetime unless the source is immutable and cache invalidation is proven.

### 16.5 Bit32 and packed flags

- Use bit32 for fixed-width masks and flags, not as an assumed replacement for arbitrary-precision arithmetic.
- Document bit positions, widths, signedness, reserved bits, and protocol version.
- Validate all externally supplied bit fields before shifting or extracting them.
- Keep mask construction out of hot loops when the mask is constant.
- Prefer `bit32.extract` when it expresses a field extraction directly and its field parameters are constant.
- Test zero masks, full-width masks, boundary shifts, sign conversions, unknown reserved bits, and malformed values.
- Do not rely on Lua numbers to represent every arbitrary integer exactly beyond the safe integer range. Use CodeNum or an explicit multi-limb/buffer representation when that range is part of the contract.

## 17. Native vectors, Vector3, CFrame, and buffers

### 17.1 Native Luau vector versus Roblox Vector3

Luau's native `vector` library and Roblox's `Vector3` datatype are related but distinct interfaces. Do not assume they are interchangeable or automatically converted at every boundary.

- Use `Vector3` where the Roblox engine API, Instance property, physics API, raycast result, or public module contract requires `Vector3`.
- Consider native `vector` for a compute-heavy numeric kernel whose supported input/output paths can use native vectors directly.
- Avoid converting between native vector and Vector3 repeatedly inside a tight loop. Convert once at a well-defined boundary if the API requires it.
- Check current platform support and analyzer definitions before adding native-vector usage to code that runs in multiple environments.
- Native vector values are immutable; operations produce values rather than mutating vector components.
- Use the official library functions and operators for creation, magnitude, normalization, dot/cross products, angle, rounding, absolute value, sign, clamp, lerp, min/max, zero, and one.
- Do not represent every 3-component value as a table with x/y/z fields solely out of habit when a native vector or Vector3 is the correct domain type.
- Do not convert a complex domain record into vectors if identity, metadata, or mutation semantics are also required.

Official reference: https://create.roblox.com/docs/reference/engine/libraries/vector

### 17.2 Vector3 and CFrame operations

- Use `Vector3:Dot()` and squared magnitude for range/cone checks that do not require a square root.
- Use `Vector3:Cross()` only when the perpendicular vector or area/orientation information is needed.
- Use CFrame composition and object/world-space conversion methods instead of hand-writing rotation matrices unless profiling and a mathematical proof justify a specialized transform.
- Reuse a computed transform within one atomic operation when its source state is unchanged.
- Keep local-space versus world-space semantics explicit in variable names and interfaces.
- Validate zero direction, non-finite components, extreme magnitudes, and degenerate frames before normalization or ray construction.
- Do not use a direction vector as a position or confuse CFrame point transforms with vector transforms.
- Test coordinate-frame invariants, multiplication order, rotations, translation, and numerical tolerances.

References: https://create.roblox.com/docs/reference/engine/datatypes/Vector3 and https://create.roblox.com/docs/reference/engine/datatypes/CFrame

### 17.3 Buffer API and binary representation

Use `buffer` for fixed-width packed data, compact snapshots, protocol fields, and numeric layouts only when the binary representation is an actual requirement.

Core rules:

1. Allocate the exact bounded capacity or a justified reusable capacity.
2. Define a byte-offset layout before writing code. Document field offsets, widths, signedness, float representation, byte order, alignment assumptions, version, and reserved bytes.
3. Validate all read/write offsets and lengths. Buffer operations are bounds-checked and out-of-range accesses throw.
4. Validate external buffer length before reading any field.
5. Validate integer ranges before writing fixed-width integer fields.
6. Define whether numeric values are encoded as f32 or f64 and quantify the precision loss of f32.
7. Use vector buffer operations only when their exact component layout matches the protocol.
8. Do not assume a buffer is shared by identity after crossing a RemoteEvent or Actor boundary. Treat transferred/copied buffers as separate objects according to the documented API behavior.
9. Clear or release references to buffers when their owner ends. Do not keep unbounded binary snapshots in diagnostic or retry history.
10. Keep persistent format versions and migration logic explicit. Do not replace the RecordStore durable envelope with a binary layout as a standalone optimization.

Relevant APIs include fixed-size creation, byte/string copying, integer and float reads/writes, and vector float helpers such as `readvectorf32x3` and `writevectorf32x3`. Re-check exact method names and signatures against the current buffer library.

Official reference: https://create.roblox.com/docs/reference/engine/libraries/buffer

### 17.4 Quantization and compression

Quantization is a lossy representation. It is not a free compression switch.

For every quantized field, specify:

- source range and units;
- encoded width and signedness;
- quantization step;
- rounding rule;
- saturation/clamping policy;
- maximum absolute and relative error;
- behavior for NaN/infinity and out-of-range values;
- versioning and compatibility behavior; and
- how a consumer detects or reconstructs the representation.

Test minimum, maximum, midpoint, exact step boundaries, values just outside the allowed range, negative values, zero, and all malformed encodings. Measure both encoded bytes and CPU cost. Never quantize RecordStore persisted profile values, currency, ownership metadata, revisions, fencing generations, idempotency IDs, or other exact durable fields unless a separately approved format contract explicitly permits it.

## 18. Advanced Actors, SharedTable, and parallel execution protocols

This section extends Section 7.2. It does not relax RecordStore's single-authority and per-key ordering requirements.

### 18.1 Actors are VM boundaries, not automatic parallelism

- Scripts within the same Actor execute serially relative to one another.
- Multiple Actors can run independent Luau work on separate execution contexts; creating an Actor alone does not move existing work into parallel execution.
- Each Actor has its own Luau VM context. Do not assume that ModuleScript state, module require caches, mutable tables, or singleton values are shared between Actors.
- Load/require module dependencies in a permitted serial phase before entering a desynchronized parallel phase.
- Use distinct Actors only when the work can be partitioned with minimal cross-Actor communication.
- Keep each Actor's input snapshot and output ownership explicit.
- Do not split one state transition across Actors unless a protocol specifies synchronization, conflict handling, ordering, cancellation, and recovery.

### 18.2 Parallel entry and exit

Supported mechanisms include parallel signal connections and explicit parallel phase transitions such as `task.desynchronize()` and `task.synchronize()`.

- Treat `task.desynchronize()` as a deliberate boundary after serial setup, validation, and dependency loading.
- While parallel, perform only operations whose thread-safety contract permits them.
- Call `task.synchronize()` before serial-only engine mutations and before publishing results to an owner that requires serial consistency.
- Use `RBXScriptSignal:ConnectParallel()` and Actor parallel message handlers only when the callback's entire call graph is safe for that execution context.
- Do not assume a helper is parallel-safe merely because its caller is a parallel callback. Audit every API call reachable from the helper.
- Respect Unsafe, Read Parallel, Local Safe, and Safe API thread-safety tags; absent tags default to Unsafe.
- Never require a module during a desynchronized phase.
- Handle cancellation and errors so that a failed worker cannot leave a permanently reserved job, partial result, or retained reference.

### 18.3 Actor messaging and result aggregation

- Use Actor messaging for coarse jobs with compact inputs/outputs.
- Assign each work item a stable correlation ID and generation when an older result could arrive after a newer request.
- Reject stale, duplicate, malformed, or unexpected results before publishing them.
- Bound in-flight jobs and pending messages.
- Define worker failure, timeout, Actor destruction, and late-reply behavior.
- Avoid one message per primitive operation; aggregate work into meaningful batches.
- Preserve deterministic merge order where outputs affect scheduling, persistence, or public results.
- Do not assume message order across independent workers unless the API explicitly guarantees it.
- Do not use Actor messages as a durable queue or proof that work completed.

### 18.4 SharedTable exactness and limits

SharedTable provides specific shared-state operations for supported key/value types. It is not a general shared mutable Lua table and does not make a multi-step application invariant atomic.

- Use only documented SharedTable key and value types. Current documentation restricts keys to strings or non-negative integer indices below 2^32 and values to supported serializable/shared types; do not place arbitrary functions, Instances, connections, or unsupported objects into it.
- Use `SharedTable.increment()` for appropriate atomic numeric increments rather than a read-modify-write sequence split across Actors.
- `SharedTable.update()` may invoke its callback more than once when concurrent mutation requires retry. The callback must therefore be pure, deterministic, bounded, and free of external side effects.
- Do not mutate unrelated shared keys or fire events from an update callback.
- Use clone/freeze operations when their documented snapshot semantics match the workload. Do not assume a deep clone or an atomic snapshot of an entire nested graph unless the API explicitly guarantees it.
- SharedTableRegistry is a registry within the same DataModel; it is not a network replication mechanism between server and client.
- Do not use SharedTable as the authority for DataStore profile state, durable idempotency, lease ownership, fencing generations, or cross-server coordination.
- Test concurrent increments, update callback replays, cloning, freezing, nested values, missing keys, and Actor shutdown behavior in Roblox Studio.

Official references:
- https://create.roblox.com/docs/reference/engine/datatypes/SharedTable
- https://create.roblox.com/docs/reference/engine/classes/SharedTableRegistry
- https://create.roblox.com/docs/scripting/multithreading

## 19. Task scheduler, frame phases, and bounded time-slicing

### 19.1 Use the correct frame phase

Do not select a RunService event by name familiarity. Select the phase based on the data dependency:

- **PreRender / BindToRenderStep:** client presentation work that must finish before rendering. Keep it minimal and never place persistence or heavy general computation here.
- **PreAnimation:** work that must occur before animation evaluation.
- **PreSimulation:** forces and simulation inputs that must be set before physics; Motor6D Transform updates that require the pre-simulation phase belong here.
- **PostSimulation:** read results after physics has run.
- **Heartbeat:** work scheduled after the current frame's simulation; use for suitable non-render tasks and timing logic.
- **RenderStepped/legacy equivalents:** use only for a requirement that matches their documented order; do not duplicate work already performed in a newer phase.

Rules:

- Avoid binding render callbacks unless the work truly has to happen before the frame is drawn.
- Keep each callback bounded by a measured frame budget.
- Never yield or perform long-running service calls from a render-critical path.
- Do not update physics inputs after simulation and expect the current physics step to use them.
- Avoid performing the same calculation in PreSimulation and Heartbeat unless the distinct values are required.
- Confirm signal order against current official documentation when a change depends on a precise frame phase.

References:
- https://create.roblox.com/docs/reference/engine/classes/RunService
- https://create.roblox.com/docs/performance-optimization/microprofiler/task-scheduler

### 19.2 task library semantics

Use the task library rather than legacy global scheduling functions.

- `task.spawn(threadOrFunction, ...)` schedules/resumes work through the engine scheduler immediately according to its documented behavior. It is not a free worker thread and does not guarantee parallel execution.
- `task.defer(threadOrFunction, ...)` schedules work to resume at the end of the current resumption point. Use it to avoid re-entrancy or defer work within the current scheduler turn, not as a guaranteed time delay.
- `task.delay(seconds, threadOrFunction, ...)` schedules the callback after the requested duration has elapsed, resuming on a subsequent Heartbeat. It is not an exact wall-clock timer.
- `task.wait(seconds)` yields and resumes through the scheduler; the actual elapsed time can be longer than the requested duration.
- `task.cancel(thread)` cancels a scheduled thread where supported; define ownership and cancellation behavior before retaining thread handles.

Do not:

- use task.spawn as a substitute for an algorithmic improvement;
- spawn an unbounded number of tasks from a high-frequency callback;
- assume task.spawn means parallel CPU execution;
- use task.wait as a precise frame clock, deadline clock, lease clock, or persistence guarantee;
- leave delayed tasks retaining Player, Instance, profile, or large data references beyond their needed lifetime;
- schedule repeated callbacks without a cancellation/teardown path; or
- make a save/release operation depend on a delayed callback that may outlive shutdown.

Official reference: https://create.roblox.com/docs/scripting/scheduler

### 19.3 Fixed-step simulation and bounded catch-up

When a simulation requires a fixed step:

1. Accumulate elapsed time from the appropriate clock.
2. Run a fixed logical step while accumulated time is at least the step interval.
3. Bound the maximum number of catch-up steps per frame.
4. Define what happens to excess accumulated time; never permit unbounded catch-up work.
5. Keep simulation time distinct from wall-clock time and durable lease/deadline time.
6. Keep deterministic state transitions independent of rendering frequency where determinism is required.
7. Test low frame rate, large elapsed time, clock discontinuity, and repeated catch-up conditions.

Do not silently drop time for a simulation that requires conservation, and do not attempt unlimited catch-up in a single frame. If the system intentionally clamps or sheds work, document that behavior as part of its contract.

### 19.4 Event-driven work, polling, and staggering

- Prefer a specific signal or ownership event over repeatedly scanning all state when the event fully represents the needed transition.
- Preserve periodic reconciliation when event loss, external state, streaming, or service behavior requires it.
- Coalesce duplicate invalidations and collapse repeated requests for the same stable target where semantics permit.
- Stagger expensive non-urgent work across frames or time windows only when ordering and completion deadlines permit.
- Keep critical lease renewals, durable saves, and shutdown tasks outside best-effort low-priority work pools.
- Use deterministic jitter only when it preserves retry and scheduling invariants and is seeded/recorded appropriately.
- Bound backlog, in-flight work, and catch-up; define backpressure and rejection behavior.
- Never hide correctness-critical work behind a frame budget without an explicit partial-progress state machine.

## 20. Instances, DataModel lookups, spatial queries, and physics

### 20.1 Instance lifecycle and lookup

- Avoid repeated `GetDescendants()`, `GetChildren()`, or deep name searches in per-frame or high-volume paths.
- Prefer a stable registry, explicit reference injection, CollectionService tagging, or event-driven registration when it reduces repeated traversal and has a correct invalidation model.
- Do not keep a cached Instance reference without defining behavior for Destroy, reparenting, streaming out, or replacement.
- A streamed-out Instance may no longer be in the local Workspace and references must not be treated as permanent proof that it is present and usable.
- Validate class expectations with `IsA` or a precise runtime check before calling class-specific methods on an externally sourced reference.
- Use `WaitForChild` only where waiting is part of the initialization contract. Do not insert unbounded waits into hot paths or use it to hide incorrect lifecycle ordering.
- Prefer static module paths and stable service references. Avoid dynamic string lookups when an explicit reference is available.
- Do not cache a mutable property indefinitely when it can change from another script, an animation, streaming, or engine state. Identify the owner and invalidation signal.
- Reduce redundant property assignments when the value is already known to match, but maintain a single-writer or clear invalidation rule. A dirty flag is only correct if every mutation path updates it.
- Treat Instance creation, parenting, property writes, replication, destruction, and physics registration as separate costs; measure the relevant one.

### 20.2 Connections and teardown

A connection retains its callback and values captured by that callback.

For every lifecycle-owned connection:

- Record which owner is responsible for disconnecting it.
- Disconnect on the owner's destruction, PlayerRemoving, character replacement, session close, or other terminal event.
- Remove associated player/session keys from maps.
- Clear large captured tables and Instance references after disconnection when they are no longer needed.
- Cancel delayed threads and deferred work when safe.
- Ensure teardown is idempotent and safe when invoked more than once.
- Do not assume that leaving the game automatically destroys every Lua object or clears all references.
- Test repeated create/destroy/join/leave cycles and inspect heap/instance trends.

### 20.3 Raycasts and overlap queries

Reuse query parameter objects when their mutable filter state and ownership can be safely managed. Reuse is not permission to share one mutable parameter object concurrently.

- Configure RaycastParams/OverlapParams once for a stable query class where possible.
- Set filters, collision groups, and water/query behavior to the narrowest correct scope.
- Prefer include/exclude lists or collision groups that prevent irrelevant candidates from entering the query.
- Use raycasts when line-of-sight or a directed hit is required.
- Use `GetPartBoundsInBox` / `GetPartBoundsInRadius` as broad-phase queries when bounding-volume candidates are acceptable.
- Understand that bounds queries are based on bounding boxes and can return candidates whose exact geometry does not overlap.
- Use `GetPartsInPart` or another geometry-accurate operation when exact overlap is required and the extra cost is justified.
- Narrow the candidate set before applying expensive per-part logic.
- Avoid issuing the same spatial query multiple times in one frame if the world and filter state have not changed and a safe snapshot can be reused.
- Do not cache spatial results across frames without an explicit invalidation/update policy for moving parts, characters, filters, and streaming.
- Bound result counts and downstream work. Dense scenes can return many candidates.
- Measure query CPU cost, result count, and downstream processing separately.

Official API references:
- https://create.roblox.com/docs/reference/engine/classes/WorldRoot
- https://create.roblox.com/docs/reference/engine/datatypes/RaycastParams
- https://create.roblox.com/docs/reference/engine/datatypes/OverlapParams

### 20.4 Bulk movement and model transforms

- Compare individual CFrame writes, `Model:PivotTo()`, and `WorldRoot:BulkMoveTo()` for the exact object count and update pattern.
- BulkMoveTo requires its part and target-CFrame sequences to match and obey the documented ordering/size contract.
- Reuse bounded arrays only when they are owned by the current operation or actor.
- Choose the BulkMoveTo event mode based on the property-change behavior that consumers require. Do not suppress signals that are part of application logic.
- Do not update parts both individually and in a bulk operation in the same frame without a reason.
- Keep models and parts in a consistent ownership hierarchy; preserve weld/assembly and replication semantics.
- Test movement with anchored and unanchored parts, physics assemblies, constraints, trails, touch/query behavior, and relevant event listeners.
- BulkMoveTo is not automatically faster for every small model or arbitrary hierarchy; measure the batch crossover and memory cost.

### 20.5 Physics, assemblies, collisions, and network ownership

- Reduce the number of active dynamic assemblies and unnecessary constraints before micro-optimizing physics-related Luau arithmetic.
- A Roblox assembly is a rigid-body unit. Where the design requires a whole assembly to be anchored, anchor its root rather than redundantly anchoring every part; multiple anchored parts can split an assembly and increase engine work.
- Configure collision groups for classes of objects that should not collide. Avoid expensive collision pairs that the gameplay does not need.
- Set `CanCollide`, `CanTouch`, and `CanQuery` according to actual semantics; do not disable a property merely for speed if gameplay or queries depend on it.
- Reuse simple physical representations when detailed collision geometry is unnecessary.
- Keep server authority over competitive, persistent, or security-relevant physics outcomes.
- Automatic/client network ownership may improve responsiveness and distribute physics work, but the client can manipulate its owned simulation. Validate all client-owned outcomes on the server.
- Do not assign network ownership as a generic optimization without testing security, physics stability, latency, and ownership transitions.
- Profile constraint count, contacts, assemblies, collision groups, and ownership rather than assuming part count is the sole physics cost.

Official references:
- https://create.roblox.com/docs/physics
- https://create.roblox.com/docs/physics/assemblies
- https://create.roblox.com/docs/physics/network-ownership

### 20.6 Pathfinding

- Do not recompute paths every frame or every small movement change.
- Recompute on meaningful destination changes, blocked paths, significant topology changes, or a deliberate retry/debounce policy.
- Bound concurrent path requests and avoid unbounded fan-out from many NPCs.
- Reuse route data only while the agent parameters and navigation environment remain valid.
- Handle path failure, partial paths, blocked waypoints, cancellation, and stale results.
- Do not assume a previously computed route remains valid after dynamic obstruction or streaming changes.
- Separate expensive path calculation from per-frame movement following.
- Profile navigation tags and path request frequency in the MicroProfiler.
- Preserve server authority and anti-abuse checks when path results influence gameplay.

Official reference: https://create.roblox.com/docs/characters/pathfinding

## 21. Networking, remotes, replication, and CloudService boundaries

### 21.1 Choose the correct remote semantics

- Use RemoteEvent for asynchronous, reliable communication where the event must be delivered according to its documented semantics.
- Use UnreliableRemoteEvent only for transient, replaceable data where loss and reordering are acceptable, such as continuous visual/aim/motion snapshots that are superseded by newer state.
- Never use an unreliable message for purchases, currency, ownership, durable profile updates, lease/fence changes, receipts, authorization decisions, or any action whose loss could change durable state.
- A reliable remote is not a durable queue or exactly-once transaction. Build idempotency and reconciliation where business effects require them.
- Keep RemoteFunction request/response use off high-frequency paths when a one-way event or local state can satisfy the contract. Account for yielding and caller latency.
- Never trust a client to authoritatively report its own hit, currency, cooldown completion, range, target eligibility, or profile contents.

### 21.2 Payload budgets and rate limits

Current Creator documentation describes a 1,000-byte payload drop limit for UnreliableRemoteEvent and an approximate client-to-server rate limit around 500 requests per second per client for a remote type, shared across remotes of that type. These values can change; re-check the current class documentation before depending on them. They are platform ceilings, not recommended targets.

Rules:

- Keep actual rates far below platform throttles.
- Batch small related updates when batching reduces message overhead without adding unacceptable latency or head-of-line blocking.
- Send changed fields rather than entire state snapshots when the consumer can apply the update safely.
- Use bounded payload schemas and reject oversized or malformed data before expensive work.
- Quantify encoded byte size, not just source table entry count.
- Do not send an event every render frame when a lower update frequency or interpolation can meet the visual requirement.
- For unreliable streams, include sequence/version information and a recovery path such as a periodic authoritative snapshot or full-state refresh.
- Make consumers ignore stale sequence values and tolerate dropped packets.
- Keep message coalescing and deduplication bounded, with an explicit flush/deadline policy.
- Do not pack everything into a binary buffer without measuring encoding/decoding CPU, byte savings, and protocol complexity.

Official references:
- https://create.roblox.com/docs/reference/engine/classes/RemoteEvent
- https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent
- https://create.roblox.com/docs/performance-optimization/microprofiler/network

### 21.3 Server validation and authority

At every client-to-server trust boundary:

1. Validate the argument count and primitive/Instance/datatype kinds.
2. Validate table shape, key set, nesting depth, byte size, and allowed fields.
3. Reject NaN, infinity, negative/out-of-range values, and invalid enums where not supported.
4. Validate player identity, ownership, permissions, game phase, cooldown, and target eligibility on the server.
5. Apply per-player and per-action rate limits with bounded memory.
6. Perform cheap rejection before expensive spatial queries, deserialization, or profile mutation.
7. Convert accepted data into a fresh internal representation with clear ownership.
8. Emit an explicit result or diagnostic for rejected actions; do not silently coerce malformed input into a valid request.
9. Ensure retries and duplicate messages do not duplicate durable side effects.
10. Test spoofed, stale, duplicated, oversized, out-of-order, malformed, and high-rate traffic.

Static type annotations do not validate remote payloads. Server-side validation is mandatory even if the client shares the same ModuleScript types.

Official security reference: https://create.roblox.com/docs/scripting/security/client-server-boundary

### 21.4 Replication and visual effects

- Keep authoritative state and presentation state separate.
- Perform cosmetic interpolation, camera effects, local UI, and local-only tweens on the client where security and gameplay semantics allow.
- Avoid server-side TweenService property updates for purely visual animation if they replicate changing property values every frame; consider a local presentation tween instead.
- Do not move authority to the client merely to reduce replication.
- Prefer replication of semantic state transitions over continuous redundant property updates.
- Use server-side state changes to initiate effects; let clients render those effects from authoritative inputs where appropriate.
- Measure replication traffic and property update counts. A smaller Luau loop can increase network traffic if it produces more property writes.

### 21.5 DataStore, MemoryStore, Messaging, and HTTP work

- Never block a render-critical or physics-critical callback on a cloud service.
- Use the RecordStore service adapters and request governor, respecting request budgets, queue priority, retry/backoff, and uncertain outcomes.
- Do not parallelize persistence operations merely to increase apparent throughput. Maintain per-key ordering, session fencing, operation idempotency, and correct DataStore request budgets.
- Do not batch unrelated keys into one logical update unless the backing API and durability contract support that representation.
- Treat throttling, transient errors, lost responses, service outages, and request budget exhaustion as normal states to handle.
- Bound concurrent requests, queued work, retries, payload size, and shutdown drain time.
- Keep side effects outside UpdateAsync transforms. Preserve replay-safe transforms and authoritative reconciliation exactly as specified in the RecordStore correctness contract.
- Use MemoryStore/Messaging only for advisory acceleration or ephemeral coordination, never as the durable state authority.
- Use HTTP requests only through explicit allowlisted endpoints and safe request budgets. Validate external responses as unknown and avoid unbounded response bodies.
- Do not claim service throughput improvements from mocks or Lune shims. Require Roblox Studio/live evidence for service-specific behavior.

Official DataStore references:
- https://create.roblox.com/docs/cloud-services/data-stores
- https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching
- https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore
- https://create.roblox.com/docs/reference/engine/classes/MessagingService

## 22. Streaming, startup, assets, rendering, UI, animation, and audio

### 22.1 Startup and module loading

- Keep the initial replicated tree small. Avoid putting large server-only modules, caches, or assets into ReplicatedStorage.
- Use ServerStorage for server-only assets and modules that clients do not need.
- Use ReplicatedFirst only for truly early client startup requirements; keep its payload lean.
- Avoid eagerly requiring modules that are not used in the current session or feature path if lazy loading can preserve clear lifecycle and error handling.
- Do not make module loading nondeterministic in order to hide a slow startup path. Measure cold require time and first-use work separately.
- Avoid cyclic module dependencies and repeated dynamic discovery.
- Preload only assets that are needed for the immediate experience or a near-term transition. Do not preload the entire Workspace by default.
- Measure join time, first interaction, first frame, and first use of deferred features separately.

### 22.2 Instance Streaming

- Use Workspace streaming for large worlds when it reduces initial join work and client memory.
- Streaming applies to Workspace contents, not as a general mechanism for arbitrary containers such as ReplicatedStorage.
- Treat streamed Instances as transient. A part/model can stream out of local Workspace and be reparented or unavailable locally; cached client references must be checked and refreshed.
- Do not assume that every Workspace descendant is present on every client at all times.
- Avoid increasing the number of replication focus locations without measuring the extra work for server and client.
- Choose model streaming settings and persistence carefully. Persistent models increase replication and memory responsibilities; do not mark large areas persistent casually.
- Design code to handle incomplete descendants and streamed-in/streamed-out events.
- Use tags, stable IDs, and explicit re-resolution rather than storing a reference as permanent identity.
- Measure join time, memory, network usage, and streaming churn on low-end target devices.
- Keep server authority independent of what any individual client currently has streamed in.

Official references:
- https://create.roblox.com/docs/workspace/streaming
- https://create.roblox.com/docs/workspace/streaming/techniques

### 22.3 Asset memory

- Measure mesh, texture, audio, animation, and other asset memory in the target client.
- Texture memory scales with pixel area: a 1024×1024 texture represents four times the pixel area of a 512×512 texture at the same format.
- Use appropriate resolution, mip levels, reuse, compression, and asset variants.
- Avoid duplicating the same asset under many names when reuse is possible.
- Use level of detail and streaming techniques for distant/large worlds.
- Do not trade critical gameplay readability or visual quality for an unmeasured memory claim.
- Keep asset preloading focused and time its impact on join/first-use behavior.
- Inspect both memory after initial load and memory after the user has traversed a representative world.

Reference: https://create.roblox.com/docs/performance-optimization/improve

### 22.4 Rendering and UI

- Treat draw calls, transparency/overdraw, triangle count, dynamic shadows, lights, particles, and UI layout as potential independent bottlenecks.
- Profile GPU and render-thread work instead of assuming Lua is the frame bottleneck.
- Reduce unnecessary transparent layers and overlapping full-screen UI.
- Avoid frequent rebuilds of large UI trees for small state changes.
- Reuse stable UI instances and update only the properties that changed.
- Coalesce text/layout updates and avoid formatting or layout computation every frame when content is unchanged.
- Keep UI list sizes bounded or virtualized when the user can only see a small portion.
- Avoid animating a large number of UI elements continuously when one parent-level or shader/visual operation satisfies the requirement.
- Use client-side presentation for cosmetic effects where possible.
- Test at the actual screen size, device class, graphics quality, and UI scale.

### 22.5 Animation and audio

- Prefer Roblox Animator/AnimationTrack facilities for standard character animation rather than manually updating every joint each frame.
- For direct Motor6D Transform changes, use the correct pre-simulation update phase and do not fight Animator ownership.
- Avoid recomputing skeletal transforms and animation metadata for every frame if the engine already evaluates them.
- Reduce animation update rates or use simplified distant visual representations only when the gameplay and animation contract permits it.
- For large crowds, consider distance-based representation/LOD: full Humanoid rigs nearby, simpler visual-only models at medium distance, and minimal/non-rendered representations far away where permitted.
- Do not remove Humanoid, collision, ownership, hit detection, or accessibility behavior from an entity that still requires those semantics.
- Pool emitters or transient effects only with full reset/cleanup of their prior state.
- Manage audio asset memory and concurrent sound instances; stop/release sounds when their owner leaves the lifecycle.
- Measure animation, audio, physics, and rendering separately; do not assume fewer scripts means less engine work.

References:
- https://create.roblox.com/docs/animation
- https://create.roblox.com/docs/reference/engine/datatypes

## 23. Pooling, signals, object caches, and data-oriented entity patterns

### 23.1 Object and Instance pooling

Pooling trades allocation/destruction cost for retained memory, reset logic, and lifecycle complexity.

Use a pool only when:
- the same expensive object type is reused frequently;
- creation/destruction or registration work is a measured bottleneck;
- object reset can be made complete and deterministic;
- capacity can be bounded;
- pool exhaustion has a defined fallback; and
- retained objects do not create more physics, replication, render, or spatial-query work than they save.

Required pool contract:

1. Define maximum capacity and maximum idle retention.
2. Define whether exhaustion rejects, allocates a temporary object, or evicts an idle entry.
3. Reset all properties, attributes, parents, connections, event listeners, collision/query flags, velocities, constraints, trails, emitters, and per-use metadata before reuse.
4. Cancel delayed tasks and disconnect callbacks from the previous owner.
5. Clear user data, Player/Instance references, and closures that should not survive release.
6. Prevent double release and use-after-release with a state or generation guard.
7. Define cleanup on server shutdown and pool owner destruction.
8. Measure active, idle, retained, and peak capacity.
9. Test repeated acquire/release, exhaustion, double release, stale callbacks, object destruction, and partial reset failure.
10. Keep pooled objects private; never return an object to the pool while a caller still owns or references it.

Do not pool tiny Luau tables by default. A pool can make memory and GC behavior worse if it retains oversized capacity or long-lived references.

### 23.2 PartCache and BulkMoveTo trade-offs

Community implementations such as PartCache and ObjectCache demonstrate reusable part patterns, but their benchmark claims are workload-specific.

- Compare object reuse against ordinary Instance creation/destruction for the exact object count and lifetime distribution.
- Consider BulkMoveTo for repositioning a large part set when its semantics match.
- Do not assume parking parts extremely far away is free. It can affect spatial clusters, physics/query behavior, precision, trails, bounds, and streaming.
- Avoid pooling objects that remain queryable, collide, touch, replicate, or render while inactive.
- Disable the relevant gameplay/physics/query behavior for inactive objects, then restore it deterministically.
- Define whether pooled parts remain parented and replicated or are stored in a server-only container.
- Check network ownership and collision group when a pooled part changes owners or purpose.
- Profile allocation, destruction, physics, spatial query, rendering, replication, and retained memory together.

Community reading only:
- https://devforum.roblox.com/t/partcache-for-all-your-quick-part-creation-needs/246641
- https://devforum.roblox.com/t/objectcache-a-modern-blazing-fast-model-and-part-cache/3104112

### 23.3 Signal and coroutine-runner design

Use Roblox's built-in signals when they provide the required semantics and have acceptable measured performance. A custom signal implementation is an infrastructure component, not a harmless helper.

Before using a custom signal, specify and test:

- connection order and whether order is guaranteed;
- connection during a fire;
- disconnection during a fire;
- disconnect-all during a fire;
- recursive/reentrant Fire;
- handlers that yield;
- handlers that error;
- wait/resume behavior;
- cancellation and destruction;
- memory retention and connection cleanup;
- whether the signal is safe to use from parallel contexts; and
- whether callback ordering changes across scheduler turns.

GoodSignal's coroutine-runner reuse and linked-list techniques are useful implementation references, but they are not automatically safe to copy. A reused runner can retain references if its lifecycle is incomplete; community reports have highlighted memory-retention risks in specific versions.

Rules:

- Prefer a maintained, audited implementation over a newly invented one.
- Pin the source/version and inspect the exact code, not just the README benchmark.
- Keep coroutine pools bounded and ensure yielded/erroring handlers release resources correctly.
- Do not assume Fire is allocation-free in every case; yielding callbacks and runner creation change the cost.
- Do not store arbitrary external callbacks indefinitely.
- Add regression tests for reentrancy, yield, errors, disconnect behavior, and cleanup.
- Benchmark the actual signal fan-out and handler behavior; a microbenchmark of empty callbacks is not representative.

References:
- https://github.com/stravant/goodsignal
- https://devforum.roblox.com/t/lua-signal-class-comparison-optimal-goodsignal-class/1387063
- https://devforum.roblox.com/t/lua-signal-class-comparison-optimal-goodsignal-class/1387063/98

### 23.4 Data-oriented design and SoA/AoS

Choose array-of-structures (AoS) or structure-of-arrays (SoA) based on which fields each pass accesses:

- Use AoS when one operation usually reads most fields from one entity/record.
- Consider SoA when a dense pass reads or updates one or two numeric fields across many entities.
- Use side arrays for compact primitive metadata when the source record contains expensive nested objects that the pass does not need.
- Keep public API and persistence records in their natural readable form unless there is a measured reason to transform them internally.
- Define identity mapping between array slots and stable IDs.
- Define insertion, removal, slot reuse, generation, compaction, and stale-handle behavior.
- Avoid building many small tables for a dense numeric workload when a flat array is sufficient.
- Do not implement a general ECS merely because the game has many entities; use it when the system has repeated data-oriented operations that justify its architecture.
- Benchmark full update systems, not just isolated array reads. Conversion and synchronization costs can erase the gain.

### 23.5 Spatial partitioning and broad-phase indexes

Use a spatial grid, quadtree, BVH, or other index only when repeated spatial queries make full scans expensive at realistic world sizes.

For a uniform grid:

1. Define cell size in world units and justify it against the typical query radius and object density.
2. Map positions to integer cell coordinates using a documented floor/rounding rule.
3. Store stable object IDs or handles, not only mutable references.
4. Track membership updates when an entity crosses a cell boundary.
5. Remove empty cells and stale handles.
6. Query the complete set of neighboring cells required by the maximum radius.
7. Apply an exact narrow-phase distance/geometry test after broad-phase candidate collection.
8. Bound candidate counts and pathological density.
9. Handle teleportation, destruction, streaming, and ownership transfer.
10. Compare index maintenance cost with direct scans across sparse and dense distributions.

Never allow a spatial index to become stale authority for hit eligibility, collision, ownership, or durable game state.

## 24. Combat, projectile, and high-frequency gameplay patterns

These recipes are optional design patterns. They do not override the existing RecordStore durability, server-authority, lease, or anti-abuse requirements.

### 24.1 Combat target selection

- Keep the server authoritative for hit acceptance and durable consequences.
- Use a broad-phase spatial query or bounded candidate registry before expensive exact checks.
- Use squared-distance checks and dot products to reject targets outside range or angle cones before doing a more expensive line-of-sight test.
- Validate target existence, current character generation, alive state, team/faction rules, tool/equipment state, cooldown, attacker state, and server-observed timing.
- Keep collision-group and raycast filters specific to the attack.
- Do not trust client-supplied target distance, line-of-sight, hit result, cooldown, or damage.
- Make the final state mutation idempotent where retries or duplicate events are possible.
- Avoid scanning all Players/characters/Workspace descendants for every hit when a smaller maintained candidate set is available.
- Preserve deterministic tie-breaking where multiple targets have equal scores or distance.
- Profile candidate count, query time, exact checks, replication, and downstream mutation separately.

### 24.2 Projectile simulation

Choose a projectile model from the gameplay requirements:

- **Raycast-per-step:** appropriate for movement paths where continuous collision detection is needed and step distance is bounded.
- **Analytic trajectory:** useful when the equation is known and gravity/forces are simple; still requires collision checks along the trajectory.
- **Fixed-step simulation:** useful when deterministic state updates and bounded integration steps are required.
- **Server-authoritative projectile state with client interpolation:** reduces visual jitter while preserving server validation.

Rules:

- Bound maximum projectile count and lifetime.
- Bound maximum substeps per frame and define catch-up behavior.
- Avoid tunneling by selecting step length relative to projectile speed and hitbox geometry, or use a suitable sweep/raycast.
- Validate finite velocity, acceleration, start position, and lifetime.
- Define collision filters and ignore the correct owner/assembly.
- Reuse raycast parameters only when their mutable ownership is safe.
- Stop work and release references when a projectile hits, expires, is cancelled, or its owner leaves.
- Ensure old projectile callbacks cannot mutate state after an entity generation has been replaced.
- Measure server CPU, network snapshots, client interpolation, query count, and maximum active projectiles.

### 24.3 Rewind, prediction, and buffered input

- Distinguish server simulation time, client timestamp claims, and local wall-clock time.
- Clamp client-provided time values to a narrow policy window and validate them against server-observed state.
- Keep history buffers bounded and define sampling cadence, wrap behavior, and lookup interpolation.
- Preserve monotonic sequence numbers and generation IDs across object reuse.
- Do not accept future timestamps beyond the permitted tolerance.
- Define how missing history, teleportation, respawn, ownership changes, and clock discontinuity affect hit validation.
- Do not use a client-side prediction result as durable truth.
- Profile snapshot retention and lookup complexity as player count and history length scale.

## 25. Reusable performance patterns and implementation recipes

Use these patterns only when the contract and workload match them.

### 25.1 Bounded ring buffer

A ring buffer suits fixed-capacity recent history, trace windows, and latency samples.

Requirements:

- Store fixed capacity, write index, and live count.
- Define overwrite behavior when full.
- Define chronological iteration independent of physical array order.
- Keep percentile rank and inclusion semantics identical when replacing a shifting array with a ring.
- Test empty, one item, partially full, exactly full, first wrap, repeated wrap, and resize/reconfiguration.
- Avoid a separately maintained count unless it is the number of live records rather than an assumed replacement for an already cheap table length.
- Keep the buffer private if callers must not mutate the internal storage.

### 25.2 Dirty-state update

Use dirty-state tracking to avoid recomputing or writing unchanged derived values.

Requirements:

- Identify the one authoritative mutation boundary for each field.
- Mark dependent outputs dirty on every mutation path.
- Recompute lazily or in one scheduled flush.
- Clear dirty state only after successful publication.
- If publication fails, preserve dirty state for retry.
- Avoid duplicated writes from competing owners.
- Test direct mutation, callbacks, reconciliation, rollback, and error paths.
- Measure both avoided work and the added invalidation bookkeeping.

### 25.3 Coalescing and batching

- Key coalesced work by a stable identity and generation.
- Preserve the earliest/latest semantics appropriate to the operation; do not treat all repeated work as last-write-wins.
- Bound batch item count, bytes, and waiting time.
- Flush on size, deadline, lifecycle event, or explicit barrier as required.
- Preserve FIFO order for operations that are not commutative.
- Keep per-key ordering when the backing service or state machine requires it.
- Separate queued, in-flight, uncertain, committed, and rejected states.
- Never discard an uncertain durable write merely because a newer mutation arrived.
- Test duplicate arrivals, cancellation, partial failure, timeout, overload, shutdown, and replay.

### 25.4 Bounded rate limiter

For high-rate remote or request paths, use a bounded per-owner limiter with an explicit algorithm such as token bucket or fixed/sliding window.

- Define capacity, refill rate, time source, and burst behavior.
- Use a monotonic time source where available and appropriate.
- Validate time deltas and clamp pathological gaps.
- Remove per-owner state when owners leave.
- Bound map cardinality and define stale-entry cleanup.
- Return an explicit accept/reject result and optionally a retry time.
- Do not treat a client-side limiter as a security boundary.
- Test burst, sustained rate, boundary time, clock anomalies, owner cleanup, and concurrent access.

### 25.5 Snapshot and delta replication

- Define a stable snapshot schema and a monotonic sequence or revision.
- Send deltas only when the receiver has the exact prior revision required to apply them.
- Include a recovery path for gaps, stale state, and reconnect.
- Periodically send or request a full authoritative snapshot when required by the loss model.
- Bound delta history and memory.
- Validate every external delta and reject mismatched schema/revision.
- Keep reliable durable actions separate from lossy presentation updates.

### 25.6 Defensive cache pattern

For every cache, document:

- key and equality semantics;
- source-of-truth value;
- ownership of cached values;
- immutable or mutable status;
- every invalidation trigger;
- expiry policy;
- maximum entry count and memory;
- cache-miss behavior;
- concurrent/reentrant behavior;
- failure behavior;
- cleanup on owner destruction; and
- evidence that cache maintenance is cheaper than recomputation.

Never cache mutable public Record.Data or arbitrary caller-owned values by identity. Never let a cache replace an authoritative read needed for a lease, fence, revision, erasure, or uncertain-write decision.

## 26. Required optimization review checklist

Before approving or generating a performance-sensitive patch, check every applicable item.

### Scope and evidence
- [ ] Target file, call path, target runtime, and workload are identified.
- [ ] The measured bottleneck is named; source appearance is not used as evidence.
- [ ] Baseline commit, commands, environment, input distribution, warmup, and repetition policy are recorded.
- [ ] The hypothesis predicts both gains and possible regressions.
- [ ] Only one main performance variable changed in the comparison.
- [ ] Cold path, sustained path, and target-device performance are evaluated where relevant.
- [ ] CPU, p95/p99, throughput, allocation, retained memory, and GC behavior are considered as appropriate.

### Luau and compiler
- [ ] Builtins and compiler fast paths are understood before adding manual aliases or loops.
- [ ] Colon method calls retain intended receiver semantics.
- [ ] Table shapes and constant-key access are stable where appropriate.
- [ ] Iteration semantics, holes, and deterministic ordering are preserved.
- [ ] No dynamic environment manipulation was added without an explicit requirement.
- [ ] Closure caching or function identity is not used as a correctness assumption.
- [ ] Optimization directives and native code generation are measured on the actual target.
- [ ] Captured mutable upvalues are not read and changed in one optimizer-sensitive expression.
- [ ] No internal bytecode/opcode behavior is treated as a public contract.

### Data structures and memory
- [ ] Every new index has complete insert/remove/update/expiry/cancel/rebuild invalidation.
- [ ] Every cache has explicit ownership, maximum size, expiry, and invalidation.
- [ ] Every pool has bounded capacity, reset contract, exhaustion behavior, and cleanup.
- [ ] Scratch arrays/tables do not escape and do not retain caller-owned data.
- [ ] Array density and table length semantics are valid.
- [ ] AoS/SoA and scan/index choices are benchmarked against realistic distributions.
- [ ] Allocation reduction does not increase long-lived retained memory unacceptably.

### Roblox engine and concurrency
- [ ] RunService phase matches the data dependency.
- [ ] task scheduling is bounded and not mistaken for parallel execution.
- [ ] Parallel calls obey thread-safety tags and Actor VM boundaries.
- [ ] SharedTable callbacks are replay-safe and no multi-field atomicity is assumed.
- [ ] Instance references handle streaming, reparenting, destruction, and lifecycle.
- [ ] Connections and delayed tasks have cleanup owners.
- [ ] Spatial query broad/narrow phase matches correctness requirements.
- [ ] Physics assembly and network ownership changes are tested for security and stability.
- [ ] Network payload sizes, rates, loss, ordering, and recovery paths are specified.
- [ ] Cloud calls are bounded and persistence ordering/idempotency is preserved.

### RecordStore and strict code
- [ ] DataStore remains durable source of truth.
- [ ] UpdateAsync callbacks remain pure, deterministic, and non-yielding.
- [ ] Unknown writes are reconciled rather than blindly replayed.
- [ ] Lease, fencing, revision, idempotency, and lifecycle behavior remain correct.
- [ ] Persisted key/envelope/segment/sidecar formats are unchanged unless a migration is explicitly approved.
- [ ] New and modified project-owned Luau code remains strict and properly typed.
- [ ] Static checks, focused regressions, fault tests, and required builds pass.
- [ ] Platform-only claims remain explicitly unverified until Studio/target evidence exists.

## 27. Extended research and official source index

This index supplements Section 12. Official Roblox Creator documentation and the Luau language documentation are the authority for currently supported script and engine contracts. Upstream implementation, pull requests, issues, and DevForum posts are supporting evidence only and must be labeled accordingly.

### 27.1 Luau language, compiler, and runtime

- Luau performance guide: https://luau.org/performance/
- Luau language repository: https://github.com/luau-lang/luau
- Luau bytecode definitions: https://github.com/luau-lang/luau/tree/master/Bytecode
- Luau compiler implementation: https://github.com/luau-lang/luau/tree/master/Compiler
- Luau native CodeGen implementation: https://github.com/luau-lang/luau/tree/master/CodeGen
- Luau upstream releases: https://github.com/luau-lang/luau/releases
- Luau 0.748 release: https://github.com/luau-lang/luau/releases/tag/0.748
- Luau builtin fast-call table optimization PR #2365: https://github.com/luau-lang/luau/pull/2365
- Luau optimizer/captured-upvalue issue #3079: https://github.com/luau-lang/luau/issues/3079

**Evidence warning:** upstream source and release notes do not prove that a feature, flag, opcode, optimization, or bug fix is present in Roblox's currently deployed runtime. PR #2365 is an upstream implementation change and must not be used as proof that Roblox has enabled the same fast-call path. Verify Roblox rollout and runtime version independently.

### 27.2 Official Luau and Roblox APIs

- Roblox script directives: https://create.roblox.com/docs/luau/comments
- Roblox native code generation: https://create.roblox.com/docs/luau/native-code-gen
- Luau vector library: https://create.roblox.com/docs/reference/engine/libraries/vector
- Roblox Vector3: https://create.roblox.com/docs/reference/engine/datatypes/Vector3
- Roblox CFrame: https://create.roblox.com/docs/reference/engine/datatypes/CFrame
- Roblox buffer library: https://create.roblox.com/docs/reference/engine/libraries/buffer
- Roblox bit32 library: https://create.roblox.com/docs/reference/engine/libraries/bit32
- Roblox table library: https://create.roblox.com/docs/reference/engine/libraries/table
- Roblox tables and freezing: https://create.roblox.com/docs/luau/tables
- Roblox metatables: https://create.roblox.com/docs/luau/metatables
- Roblox scheduler: https://create.roblox.com/docs/scripting/scheduler
- Roblox RunService: https://create.roblox.com/docs/reference/engine/classes/RunService
- Roblox parallel scripting: https://create.roblox.com/docs/scripting/multithreading
- SharedTable: https://create.roblox.com/docs/reference/engine/datatypes/SharedTable
- SharedTableRegistry: https://create.roblox.com/docs/reference/engine/classes/SharedTableRegistry
- WorldRoot spatial queries and movement: https://create.roblox.com/docs/reference/engine/classes/WorldRoot
- RaycastParams: https://create.roblox.com/docs/reference/engine/datatypes/RaycastParams
- OverlapParams: https://create.roblox.com/docs/reference/engine/datatypes/OverlapParams
- Roblox physics overview: https://create.roblox.com/docs/physics
- Assemblies: https://create.roblox.com/docs/physics/assemblies
- Network ownership: https://create.roblox.com/docs/physics/network-ownership
- Pathfinding: https://create.roblox.com/docs/characters/pathfinding
- RemoteEvent: https://create.roblox.com/docs/reference/engine/classes/RemoteEvent
- UnreliableRemoteEvent: https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent
- Client-server boundary security: https://create.roblox.com/docs/scripting/security/client-server-boundary
- Network profiling: https://create.roblox.com/docs/performance-optimization/microprofiler/network
- Instance streaming: https://create.roblox.com/docs/workspace/streaming
- Streaming techniques: https://create.roblox.com/docs/workspace/streaming/techniques
- Animation: https://create.roblox.com/docs/animation
- Model:PivotTo: https://create.roblox.com/docs/reference/engine/classes/Model#PivotTo
- TweenService: https://create.roblox.com/docs/reference/engine/classes/TweenService
- Roblox performance design guidance: https://create.roblox.com/docs/performance-optimization/design
- Roblox performance monitoring: https://create.roblox.com/docs/performance-optimization/monitor
- Roblox MicroProfiler tag table: https://create.roblox.com/docs/performance-optimization/microprofiler/tag-table
- Roblox release notes for engine version 748: https://create.roblox.com/docs/release-notes/release-notes-748

### 27.3 Community implementations and discussions

These are implementation examples and community observations, not guarantees or official API contracts:

- GoodSignal implementation: https://github.com/stravant/goodsignal
- Signal class comparison and discussion: https://devforum.roblox.com/t/lua-signal-class-comparison-optimal-goodsignal-class/1387063
- GoodSignal runner retention discussion: https://devforum.roblox.com/t/lua-signal-class-comparison-optimal-goodsignal-class/1387063/98
- PartCache implementation discussion: https://devforum.roblox.com/t/partcache-for-all-your-quick-part-creation-needs/246641
- ObjectCache discussion: https://devforum.roblox.com/t/objectcache-a-modern-blazing-fast-model-and-part-cache/3104112
- AoS/SoA data-oriented design discussion: https://devforum.roblox.com/t/tutorial-from-oop-to-data-oriented-design-memory-layout-aos-vs-soa-fifolifo/4342926

Do not copy a community code sample without reading the current implementation, license, lifecycle, cleanup behavior, thread-safety assumptions, and benchmark methodology. Re-run its tests against the pinned Luau/Roblox environment and the RecordStore-specific invariants.

### 27.4 Research transfer limits and freshness

This handbook is extensive, not mathematically exhaustive. It cannot promise every optimization possible in all future Luau/Roblox versions, every undocumented engine path, every device architecture, or every application workload.

- Prefer current Creator Hub and luau.org contracts over old posts.
- Use upstream Luau source to explain implementation hypotheses, not to claim Roblox deployment.
- Use community benchmarks as leads, not as cross-project proof.
- Use cross-language research to form hypotheses, not as direct Luau performance evidence.
- Re-verify APIs, defaults, limits, and platform support before changing code based on them.
- Keep the date, toolchain version, runtime, and tested device in benchmark reports.
- If a result cannot be reproduced on the actual target platform, mark it unverified.
- Do not invent a benchmark, source, runtime feature, performance percentage, or engine limitation to complete this handbook.

The current language and Roblox documentation review for this appendix was performed on 2026-11-29. The official sources can change after this date. The mandatory per-task pre-generation gate at the start of this file requires every contributor to re-read the current instructions and re-check time-sensitive technical claims before generating or modifying code.
