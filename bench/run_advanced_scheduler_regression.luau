--!strict
-- PR #33 advanced-scheduler public behavior regression suite.
local Scheduler = require("./RobloxShim").load_scheduler()
local task = require("@lune/task")
local Shim = require("./RobloxShim")

local now_ms = 1_800_000_000_000
local function new_scheduler(options)
	options = options or {}
	options.now_ms = function() return now_ms end
	options.advance_ms = function(ms) now_ms += ms end
	return Scheduler.new(options)
end

local function enqueue(scheduler, item)
	local result = scheduler:Enqueue(item)
	assert(result.code == "accepted", "enqueue failed: " .. tostring(result.code) .. " " .. tostring(result.message))
end

local function take(scheduler, expected_id)
	local item, status = scheduler:TakeNext()
	assert(item ~= nil and status == "success", "expected a selectable item")
	assert(item.id == expected_id, "expected " .. expected_id .. ", got " .. tostring(item and item.id))
	assert(scheduler:MarkCompleted(item.id, "committed"), "selected work did not complete")
	return item
end

-- Revisioned policy changes must reject stale and malformed revisions.
do
local policy = new_scheduler()
local policy_stats = policy:Stats()
assert(not policy:SetPolicy({ revision = policy_stats.policy.revision }), "stale policy revision was accepted")
assert(not policy:SetPolicy({ revision = policy_stats.policy.revision + 1, algorithm = "not-a-policy" }),
	"unknown scheduler algorithm was accepted")
local bounded_buffer_ok = policy:SetPolicy({
	revision = policy_stats.policy.revision + 1,
	mode = "bounded_buffer",
})
assert(not bounded_buffer_ok, "unsupported bounded_buffer mode was accepted")
local good_policy, policy_error = policy:SetPolicy({
	revision = policy_stats.policy.revision + 1,
	max_scheduled_in_flight = 4,
	scheduler_critical_reserve = 1,
	max_per_owner_in_flight = 2,
})
assert(good_policy, "valid policy was rejected: " .. tostring(policy_error))

-- FIFO tracks the earliest eligible item without materializing a candidate row for each queue entry.
-- The configured high-lane burst still yields to normal work, but only when lower-priority work exists.
local fifo_burst = new_scheduler()
local fifo_burst_policy = fifo_burst:Stats().policy
assert(fifo_burst:SetPolicy({
	revision = fifo_burst_policy.revision + 1,
	algorithm = "fifo",
	high_burst = 2,
}), "FIFO burst policy was rejected")
enqueue(fifo_burst, { id = "fifo-high-first", owner_id = "fifo-high-owner-1", lane = "high" })
enqueue(fifo_burst, { id = "fifo-high-second", owner_id = "fifo-high-owner-2", lane = "high" })
enqueue(fifo_burst, { id = "fifo-high-third", owner_id = "fifo-high-owner-3", lane = "high" })
enqueue(fifo_burst, { id = "fifo-normal", owner_id = "fifo-normal-owner", lane = "normal" })
take(fifo_burst, "fifo-high-first")
take(fifo_burst, "fifo-high-second")
take(fifo_burst, "fifo-normal")
take(fifo_burst, "fifo-high-third")

-- Without non-high work, the high-burst guard must not strand eligible high-lane items.
local fifo_high_only = new_scheduler()
local fifo_high_policy = fifo_high_only:Stats().policy
assert(fifo_high_only:SetPolicy({
	revision = fifo_high_policy.revision + 1,
	algorithm = "fifo",
	high_burst = 2,
}), "FIFO high-only policy was rejected")
for index = 1, 3 do
	enqueue(fifo_high_only, {
		id = "fifo-high-only-" .. tostring(index),
		owner_id = "fifo-high-only-owner-" .. tostring(index),
		lane = "high",
	})
end
take(fifo_high_only, "fifo-high-only-1")
take(fifo_high_only, "fifo-high-only-2")
take(fifo_high_only, "fifo-high-only-3")

-- Weighted and deadline candidate selection must preserve high-burst fallback.
for _, algorithm in ipairs({ "weighted", "deadline" }) do
	local burst = new_scheduler()
	local burst_policy = burst:Stats().policy
	assert(burst:SetPolicy({
		revision = burst_policy.revision + 1,
		algorithm = algorithm,
		high_burst = 1,
	}), algorithm .. " high-burst policy was rejected")
	enqueue(burst, {
		id = algorithm .. "-high-first",
		owner_id = algorithm .. "-high-owner-1",
		lane = "high",
		service_class = "normal",
	})
	enqueue(burst, {
		id = algorithm .. "-high-second",
		owner_id = algorithm .. "-high-owner-2",
		lane = "high",
		service_class = "normal",
	})
	enqueue(burst, {
		id = algorithm .. "-normal-after-burst",
		owner_id = algorithm .. "-normal-owner",
		lane = "normal",
		service_class = "normal",
	})
	take(burst, algorithm .. "-high-first")
	take(burst, algorithm .. "-normal-after-burst")
	take(burst, algorithm .. "-high-second")
end

-- When a lane contains an urgent item, DRR still compares every item using the
-- deadline/age ordering; an older non-urgent item may correctly precede it.
local aged_drr = new_scheduler()
enqueue(aged_drr, {
	id = "aged-drr-item",
	owner_id = "aged-drr-owner",
	lane = "normal",
	work_class = "aged-drr-work",
	service_class = "normal",
	deadline_ms = now_ms + 66_000,
})
now_ms += 60_000
enqueue(aged_drr, {
	id = "urgent-drr-item",
	owner_id = "aged-drr-owner",
	lane = "normal",
	work_class = "aged-drr-work",
	service_class = "normal",
	deadline_ms = now_ms + 4_000,
})
take(aged_drr, "aged-drr-item")

-- DRR uses the same high-burst exclusion while retaining deterministic lane rotation.
local drr_high_burst = new_scheduler()
local drr_high_burst_policy = drr_high_burst:Stats().policy
assert(drr_high_burst:SetPolicy({
	revision = drr_high_burst_policy.revision + 1,
	algorithm = "drr",
	high_burst = 1,
}), "DRR high-burst policy was rejected")
enqueue(drr_high_burst, {
	id = "drr-high-first",
	owner_id = "a-high-owner",
	lane = "high",
	service_class = "normal",
})
enqueue(drr_high_burst, {
	id = "drr-normal-after-burst",
	owner_id = "z-norm-owner",
	lane = "normal",
	service_class = "normal",
})
take(drr_high_burst, "drr-high-first")
take(drr_high_burst, "drr-normal-after-burst")

-- The minimum DRR weight must still admit a maximum-cost item at the exact
-- mathematical bound ceil(max_item_cost / drr_quantum).
local maximum_cost_drr = new_scheduler()
local maximum_cost_policy = maximum_cost_drr:Stats().policy
assert(maximum_cost_drr:SetPolicy({
	revision = maximum_cost_policy.revision + 1,
	algorithm = "drr",
	drr_quantum = 1,
	max_item_cost = 32,
}), "maximum-cost DRR policy was rejected")
enqueue(maximum_cost_drr, {
	id = "minimum-weight-maximum-cost",
	owner_id = "minimum-weight-owner",
	work_class = "critical",
	operation_class = "tracing",
	lane = "background",
	service_class = "best_effort",
	cost = 32,
})
local maximum_cost_item, maximum_cost_status = maximum_cost_drr:TakeNext(false)
assert(maximum_cost_item ~= nil and maximum_cost_status == "success"
	and maximum_cost_item.id == "minimum-weight-maximum-cost",
	"minimum-weight DRR lane did not admit a maximum-cost item at the exact round bound")
local expected_maximum_cost_lane_key = "20:minimum-weight-owner"
	.. "8:critical"
	.. "10:background"
	.. "11:best_effort"
assert(maximum_cost_drr.drr_deficit[expected_maximum_cost_lane_key] == 0,
	"maximum-cost DRR selection did not consume the exact accumulated deficit")
assert(maximum_cost_drr:MarkCompleted(maximum_cost_item.id, "committed"),
	"maximum-cost DRR item did not complete")

-- A cursor in the middle of the sorted lane list must rotate after its exact lane,
-- even when earlier lane keys are inserted after the previous selection.
local cursor_search = new_scheduler()
for owner_index = 8, 17 do
	local owner_id = ("cursor-%02d"):format(owner_index)
	for item_index = 1, 2 do
		enqueue(cursor_search, {
			id = ("cursor-search-%02d-%d"):format(owner_index, item_index),
			owner_id = owner_id,
			lane = "normal",
			work_class = "cursor-search",
			service_class = "normal",
			operation_class = "read",
		})
	end
end
take(cursor_search, "cursor-search-08-1")
for owner_index = 0, 7 do
	local owner_id = ("cursor-%02d"):format(owner_index)
	for item_index = 1, 2 do
		enqueue(cursor_search, {
			id = ("cursor-search-%02d-%d"):format(owner_index, item_index),
			owner_id = owner_id,
			lane = "normal",
			work_class = "cursor-search",
			service_class = "normal",
			operation_class = "read",
		})
	end
end
take(cursor_search, "cursor-search-09-1")

-- When the previous cursor lane has drained, selection starts at the first live lane.
local missing_cursor = new_scheduler()
enqueue(missing_cursor, {
	id = "missing-cursor-a",
	owner_id = "missing-cursor-a",
	lane = "normal",
	work_class = "missing-cursor",
	service_class = "normal",
})
enqueue(missing_cursor, {
	id = "missing-cursor-b",
	owner_id = "missing-cursor-b",
	lane = "normal",
	work_class = "missing-cursor",
	service_class = "normal",
})
take(missing_cursor, "missing-cursor-a")
take(missing_cursor, "missing-cursor-b")

-- DRR shares service across equally weighted owner/work-class lanes.
local fair = new_scheduler()
for index = 1, 5 do
	enqueue(fair, { id = "a-" .. index, owner_id = "owner-a", lane = "normal", work_class = "normal", operation_class = "read" })
	enqueue(fair, { id = "b-" .. index, owner_id = "owner-b", lane = "normal", work_class = "normal", operation_class = "read" })
end
local owner_order, owner_a, owner_b = {}, 0, 0
for _ = 1, 10 do
	local item, status = fair:TakeNext()
	assert(item ~= nil and status == "success", "DRR unexpectedly had no eligible work")
	owner_order[#owner_order + 1] = item.owner_id
	if item.owner_id == "owner-a" then owner_a += 1 else owner_b += 1 end
	assert(fair:MarkCompleted(item.id, "committed"), "DRR selection did not release owner capacity")
end
assert(owner_a == 5 and owner_b == 5, "DRR did not provide equal service to equal-weight owners")
for index = 2, #owner_order do
	assert(owner_order[index] ~= owner_order[index - 1], "DRR did not rotate equally weighted owners")
end

-- DRR state must not retain one deficit entry for every owner ever seen.
local stale_drr = new_scheduler()
for index = 1, 64 do
	local id = "short-lived-drr-" .. index
	enqueue(stale_drr, {
		id = id,
		owner_id = "short-lived-owner-" .. index,
		lane = "normal",
		work_class = "transient",
	})
	local selected, selected_status = stale_drr:TakeNext()
	assert(selected ~= nil and selected_status == "success" and selected.id == id,
		"short-lived DRR work was not selectable")
	assert(stale_drr:MarkCompleted(id, "committed"),
		"short-lived DRR work did not complete")
end
local stale_drr_count = 0
for _ in pairs(stale_drr.drr_deficit) do stale_drr_count += 1 end
assert(stale_drr_count == 0,
	"DRR retained deficit state after every corresponding queue lane drained")


-- Multi-dimensional cost prevents a large UpdateAsync estimate from winning by item count.
local weighted_cost = new_scheduler()
enqueue(weighted_cost, { id = "large", owner_id = "large-owner", lane = "normal", operation_class = "update_async", read_units = 8, write_units = 8 })
enqueue(weighted_cost, { id = "small", owner_id = "small-owner", lane = "normal", operation_class = "read" })
take(weighted_cost, "small")
take(weighted_cost, "large")

-- DRR cost must match the actual adaptive batch size admitted for execution.
local adaptive_drr = new_scheduler()
local adaptive_drr_policy = adaptive_drr:Stats().policy
adaptive_drr:Observe("outbox_dispatch", true, adaptive_drr_policy.batch_latency_ceiling_ms)
enqueue(adaptive_drr, {
	id = "adaptive-batch",
	owner_id = "owner-a",
	lane = "normal",
	work_class = "shared",
	operation_class = "outbox_dispatch",
	batchable = true,
	batch_size = 16,
	batch_backlog = 16,
	read_units = 1,
	write_units = 1,
	estimated_bytes = 16384,
})
enqueue(adaptive_drr, {
	id = "single-item",
	owner_id = "owner-b",
	lane = "normal",
	work_class = "shared",
	operation_class = "read",
	read_units = 1,
	write_units = 0,
	estimated_bytes = 16384,
})
local adaptive_first, adaptive_status = adaptive_drr:TakeNext()
assert(adaptive_first ~= nil and adaptive_status == "success" and adaptive_first.id == "adaptive-batch",
	"DRR charged the requested batch size instead of the latency-capped batch size")
assert(adaptive_first.admission_batch_size == 1,
	"adaptive DRR fixture did not actually select a one-item batch")
assert(adaptive_drr:MarkCompleted(adaptive_first.id, "committed"),
	"adaptive DRR selected work could not complete")

-- Governor reservation tickets are single-use and cannot be forged by mutating ticket data.
local ticket_governor = new_scheduler()
local ticket_policy = ticket_governor:Stats().policy
assert(ticket_governor:SetPolicy({
	revision = ticket_policy.revision + 1,
	max_in_flight = 2,
	critical_reserve = 0,
}), "single-use reservation policy was rejected")
local ticket_dimensions = { read_units = 0, write_units = 0, estimated_bytes = 1024, handler_slots = 1 }
local reservation_a = ticket_governor:Admit("maintenance", "tracing", 1, false, false, ticket_dimensions)
local reservation_b = ticket_governor:Admit("maintenance", "tracing", 1, false, false, ticket_dimensions)
assert(reservation_a.code == "admitted" and reservation_b.code == "admitted",
	"ticket fixture could not consume its two-slot capacity")
assert(ticket_governor:Stats().active_reservation_tickets == 2, "active reservation tickets were not recorded")
assert(ticket_governor:Release(reservation_a), "first reservation release failed")
assert(not ticket_governor:Release(reservation_a), "duplicate reservation release was accepted")
reservation_a.cost = 0
reservation_a.read_units = 0
local reservation_c = ticket_governor:Admit("maintenance", "tracing", 1, false, false, ticket_dimensions)
assert(reservation_c.code == "admitted", "released reservation slot could not be reused")
local reservation_d = ticket_governor:Admit("maintenance", "tracing", 1, false, false, ticket_dimensions)
assert(reservation_d.code == "capacity", "duplicate release undercounted in-flight work")
assert(ticket_governor:Stats().in_flight == 2 and ticket_governor:Stats().active_reservation_tickets == 2,
	"reservation accounting diverged from the live ticket set")
assert(ticket_governor:Release(reservation_b) and ticket_governor:Release(reservation_c),
	"remaining reservation tickets were not released")
assert(ticket_governor:Stats().in_flight == 0 and ticket_governor:Stats().active_reservation_tickets == 0,
	"reservation capacity remained allocated after all live tickets were released")

-- Releasing the last ticket for a caller-defined work class must not retain a dead class key.
local bounded_work_classes = new_scheduler()
for index = 1, 128 do
	local class_name = "custom-work-class-" .. tostring(index)
	local reservation = bounded_work_classes:Admit(
		class_name, "tracing", 1, false, false,
		{ read_units = 0, write_units = 0, estimated_bytes = 1024, handler_slots = 1 }
	)
	assert(reservation.code == "admitted", "unique work-class reservation was rejected")
	assert(bounded_work_classes:Release(reservation), "unique work-class reservation was not released")
end
local work_class_snapshot = bounded_work_classes:Stats()
local retained_work_class_count = 0
for _ in pairs(work_class_snapshot.classes) do retained_work_class_count += 1 end
assert(retained_work_class_count == 0,
	"released custom work classes remained in the governor accounting map")

-- Queue wait and operation latency percentiles are exposed per bounded dimensions.
local latency_metrics = new_scheduler()
enqueue(latency_metrics, {
	id = "metrics-save",
	owner_id = "metrics-owner",
	lane = "normal",
	work_class = "profile_save",
	operation_class = "update_async",
	service_class = "critical",
})
now_ms += 25
take(latency_metrics, "metrics-save")
latency_metrics:Observe("update_async", true, 4)
latency_metrics:Observe("update_async", true, 100)
local latency_snapshot = latency_metrics:Stats()
local save_wait_bucket = nil
for _, bucket in pairs(latency_snapshot.scheduler.by_lane_class) do
	if bucket.lane == "normal" and bucket.work_class == "profile_save" and bucket.service_class == "critical" then
		save_wait_bucket = bucket
		break
	end
end
assert(save_wait_bucket ~= nil and save_wait_bucket.selected == 1,
	"per-lane/work-class wait histogram was not populated")
assert(save_wait_bucket.p50_ms == 25 and save_wait_bucket.p95_ms == 25 and save_wait_bucket.p99_ms == 25,
	"queue wait percentiles did not reflect the observed critical save delay")
assert(latency_snapshot.latency_percentiles_by_operation.update_async.p50_ms == 4
	and latency_snapshot.latency_percentiles_by_operation.update_async.p95_ms == 100,
	"operation latency tail percentiles were not recorded")

-- Caller-controlled operation labels must not create unbounded long-lived telemetry state.
local bounded_operation_metrics = new_scheduler()
for index = 1, 128 do
	local operation_kind = "unique-operation-" .. tostring(index)
	for _ = 1, 5 do
		bounded_operation_metrics:Observe(operation_kind, false, index, "transient", index)
	end
end
-- Built-in persistence classes retain their own circuit/budget observations even after custom labels overflow.
bounded_operation_metrics:Observe("lease_renewal", true, 7, nil, 7)
bounded_operation_metrics:Observe("profile_release", true, 8, nil, 8)
bounded_operation_metrics:Observe("service", false, 99999, "transient", 1)
local bounded_metrics_snapshot = bounded_operation_metrics:Stats()
assert(bounded_metrics_snapshot.latency_ewma.lease_renewal == 7
	and bounded_metrics_snapshot.last_budget_by_kind.lease_renewal == 7,
	"core lease-renewal telemetry was collapsed into the overflow bucket")
assert(bounded_metrics_snapshot.latency_ewma.profile_release == 8
	and bounded_metrics_snapshot.last_budget_by_kind.profile_release == 8,
	"core profile-release telemetry was collapsed into the overflow bucket")
assert(bounded_metrics_snapshot.latency_ewma.service == nil
	and bounded_metrics_snapshot.last_budget_by_kind.service == nil,
	"custom operation label collided with internal service-latency telemetry")
local function metric_key_count(values)
	local count = 0
	for _ in pairs(values) do count += 1 end
	return count
end
assert(metric_key_count(bounded_metrics_snapshot.latency_ewma) <= 32,
	"operation EWMA retained an unbounded number of caller-controlled labels")
assert(metric_key_count(bounded_metrics_snapshot.last_budget_by_kind) <= 32,
	"operation budget observations retained an unbounded number of caller-controlled labels")
assert(metric_key_count(bounded_metrics_snapshot.circuits) <= 32,
	"circuit-breaker state retained an unbounded number of caller-controlled labels")
assert(metric_key_count(bounded_metrics_snapshot.latency_percentiles_by_operation) <= 32,
	"operation latency percentile state exceeded its cardinality bound")

-- Deadline slack affects selection but does not turn an SLO into an expiry.
local deadline = new_scheduler()
enqueue(deadline, { id = "no-deadline", owner_id = "same-owner", lane = "normal" })
enqueue(deadline, { id = "tight-deadline", owner_id = "same-owner", lane = "normal", deadline_ms = now_ms + 5 })
local picked = deadline:TakeNext()
assert(picked ~= nil and picked.id == "tight-deadline", "lower deadline slack was not preferred within a lane")
assert(deadline:MarkCompleted(picked.id, "committed"), "deadline selection did not complete")

do
-- Deadline slack may order work inside a priority lane, not override lane priority.
for _, algorithm in ipairs({ "deadline", "weighted" }) do
	local lane_deadline = new_scheduler()
	local lane_policy = lane_deadline:Stats().policy
	assert(lane_deadline:SetPolicy({
		revision = lane_policy.revision + 1,
		algorithm = algorithm,
	}), "lane deadline policy was rejected")
	enqueue(lane_deadline, {
		id = "higher-lane-long-deadline",
		owner_id = "higher-lane-owner",
		lane = "high",
		service_class = "normal",
		deadline_ms = now_ms + 1_200_000,
	})
	enqueue(lane_deadline, {
		id = "background-tight-deadline",
		owner_id = "background-owner",
		lane = "background",
		service_class = "normal",
		deadline_ms = now_ms + 1,
	})
	local lane_pick = lane_deadline:TakeNext()
	assert(lane_pick ~= nil and lane_pick.id == "higher-lane-long-deadline",
		algorithm .. " selection let deadline slack bypass the higher-priority lane")
	assert(lane_deadline:MarkCompleted(lane_pick.id, "committed"))
	local background_pick = lane_deadline:TakeNext()
	assert(background_pick ~= nil and background_pick.id == "background-tight-deadline",
		algorithm .. " selection lost eligible lower-lane work")
	assert(lane_deadline:MarkCompleted(background_pick.id, "committed"))
end
end

do
-- Deadline slack includes a conservative service-time estimate per operation class.
local service_slack = new_scheduler()
local service_slack_policy = service_slack:Stats().policy
assert(service_slack:SetPolicy({
	revision = service_slack_policy.revision + 1,
	algorithm = "deadline",
}), "service-time deadline policy was rejected")
service_slack:Observe("slow-operation", true, 500)
service_slack:Observe("fast-operation", true, 1)
enqueue(service_slack, {
	id = "later-but-unachievable-deadline",
	owner_id = "slow-owner",
	lane = "normal",
	service_class = "normal",
	operation_class = "slow-operation",
	deadline_ms = now_ms + 300,
})
enqueue(service_slack, {
	id = "earlier-achievable-deadline",
	owner_id = "fast-owner",
	lane = "normal",
	service_class = "normal",
	operation_class = "fast-operation",
	deadline_ms = now_ms + 100,
})
local predicted_slack_pick = service_slack:TakeNext()
assert(predicted_slack_pick ~= nil and predicted_slack_pick.id == "later-but-unachievable-deadline",
	"deadline selection ignored the operation's conservative service-time estimate")
assert(service_slack:MarkCompleted(predicted_slack_pick.id, "committed"))
local remaining_slack_pick = service_slack:TakeNext()
assert(remaining_slack_pick ~= nil and remaining_slack_pick.id == "earlier-achievable-deadline",
	"service-time slack selection lost the other eligible operation")
assert(service_slack:MarkCompleted(remaining_slack_pick.id, "committed"))
end

now_ms += 20
local overdue = deadline:TakeNext()
assert(overdue ~= nil and overdue.id == "no-deadline", "eligible work was lost after a deadline passed")
assert(deadline:MarkCompleted(overdue.id, "committed"), "overdue item did not release scheduler capacity")

-- Availability is a hard no-start boundary even if due_at_ms is earlier.
local availability = new_scheduler()
local availability_at = now_ms + 100
enqueue(availability, {
	id = "availability-lower-bound",
	owner_id = "availability-owner",
	lane = "normal",
	due_at_ms = now_ms,
	available_at_ms = availability_at,
	deadline_ms = now_ms + 50,
})
assert(availability:TakeNext() == nil, "scheduler selected work before available_at_ms")
now_ms = availability_at
take(availability, "availability-lower-bound")

-- A missed advisory deadline must not rewrite a future availability time.
local scheduled_availability = new_scheduler()
local scheduled_dispatcher = Scheduler.new_dispatcher(scheduled_availability, {
	now_ms = function() return now_ms end,
})
local dispatcher_available_at = now_ms + 100
local callback_started_before_availability = false
local scheduled_boundary = scheduled_dispatcher:Schedule(
	"availability-owner",
	"deadline-before-availability",
	function()
		callback_started_before_availability = true
		return { code = "committed" }
	end,
	{
		lane = "normal",
		available_at_ms = dispatcher_available_at,
		deadline_ms = now_ms + 50,
	}
)
scheduled_dispatcher:Close()
assert(scheduled_boundary.code == "accepted", "deadline/availability work was rejected")
assert(scheduled_boundary.due_at_ms == dispatcher_available_at,
	"deadline moved scheduled work ahead of its availability boundary")
assert(not callback_started_before_availability,
	"callback executed before its availability boundary")

-- Expiry is a no-new-start boundary and emits an explicit terminal status.
local expiration = new_scheduler()
enqueue(expiration, { id = "expires-before-start", owner_id = "expiry-owner", lane = "normal", expires_at_ms = now_ms + 1 })
now_ms += 2
local expired, expired_status = expiration:TakeNext()
assert(expired ~= nil and expired_status == "expired", "expired work was silently discarded")
assert(expired.terminal_result.code == "expired", "expiry did not return a typed result")
assert(expiration:Stats().stats.scheduled_expired == 1, "expiry metric did not increment")
assert(expiration:MarkCompleted(expired.id, expired.terminal_result.code), "expired work could not be reconciled")

-- Expiry wakes earlier than availability and accepted work is never evicted
-- to make room when the bounded local queue is full.
local early_expiry = new_scheduler()
enqueue(early_expiry, {
	id = "expiry-before-availability",
	owner_id = "expiry-owner",
	lane = "background",
	due_at_ms = now_ms + 100,
	expires_at_ms = now_ms + 20,
})
assert(early_expiry:NextWakeAt() == now_ms + 20,
	"dispatcher wake was scheduled after an earlier expiry boundary")
local capacity = new_scheduler()
local capacity_policy = capacity:Stats().policy
assert(capacity:SetPolicy({
	revision = capacity_policy.revision + 1,
	queue_capacity = 2,
}), "bounded queue capacity policy was rejected")
enqueue(capacity, { id = "capacity-1", owner_id = "owner-1", lane = "normal" })
enqueue(capacity, { id = "capacity-2", owner_id = "owner-2", lane = "normal" })
local capacity_rejected = capacity:Enqueue({ id = "capacity-3", owner_id = "owner-3", lane = "normal" })
assert(capacity_rejected.code == "capacity", "full scheduler queue did not apply explicit backpressure")
assert(capacity:Stats().queue_items == 2, "queue capacity overflow evicted or silently accepted work")

-- Indexed sparse queue slots make cancellation and removal O(1) while preserving FIFO.
local indexed_queue = new_scheduler()
local indexed_policy = indexed_queue:Stats().policy
assert(indexed_queue:SetPolicy({
	revision = indexed_policy.revision + 1,
	algorithm = "fifo",
	queue_capacity = 8,
	high_burst = 8,
}), "indexed queue fixture policy was rejected")
for index = 1, 8 do
	enqueue(indexed_queue, {
		id = "indexed-q" .. tostring(index),
		owner_id = "indexed-owner-" .. tostring(index),
	})
end
for index = 2, 8, 2 do
	local id = "indexed-q" .. tostring(index)
	local cancelled = indexed_queue:CancelQueued(id)
	assert(cancelled ~= nil and cancelled.id == id, "indexed queue failed to cancel an existing slot")
	assert(indexed_queue:MarkCompleted(id, "cancelled"), "cancelled indexed work did not reach terminal history")
end
assert(indexed_queue:Stats().queue_items == 4, "queue count diverged after sparse cancellations")
for index = 9, 12 do
	enqueue(indexed_queue, {
		id = "indexed-q" .. tostring(index),
		owner_id = "indexed-owner-" .. tostring(index),
	})
end
for _, index in ipairs({ 1, 3, 5, 7 }) do
	local id = "indexed-q" .. tostring(index)
	local cancelled = indexed_queue:CancelQueued(id)
	assert(cancelled ~= nil and cancelled.id == id, "indexed queue failed to remove a slot after tail growth")
	assert(indexed_queue:MarkCompleted(id, "cancelled"), "sparse cancelled work did not complete")
end
for index = 13, 16 do
	enqueue(indexed_queue, {
		id = "indexed-q" .. tostring(index),
		owner_id = "indexed-owner-" .. tostring(index),
	})
end
assert(indexed_queue:Stats().queue_items == 8, "sparse queue capacity accounting diverged after compaction")
local sparse_shadow = indexed_queue:ShadowDecision()
assert(sparse_shadow.candidate_count == 8, "shadow selection did not see the sparse live queue")
for index = 9, 16 do
	take(indexed_queue, "indexed-q" .. tostring(index))
end
assert(indexed_queue:Stats().queue_items == 0, "indexed queue retained tombstones after complete drain")

-- Terminal dependency failures cascade through multiple dependency levels.
local chained_dependencies = new_scheduler()
enqueue(chained_dependencies, { id = "chain-root", owner_id = "chain-owner" })
enqueue(chained_dependencies, {
	id = "chain-middle",
	owner_id = "chain-owner",
	dependencies = { "chain-root" },
})
enqueue(chained_dependencies, {
	id = "chain-leaf",
	owner_id = "chain-owner",
	dependencies = { "chain-middle" },
})
local chain_root, chain_root_status = chained_dependencies:TakeNext()
assert(chain_root ~= nil and chain_root.id == "chain-root" and chain_root_status == "success",
	"chain root prerequisite was not selected")
assert(chained_dependencies:MarkCompleted(chain_root.id, "unknown"),
	"chain root failure could not be recorded")
local chain_middle, chain_middle_status = chained_dependencies:TakeNext()
assert(chain_middle ~= nil and chain_middle.id == "chain-middle" and chain_middle_status == "dependency_failed",
	"middle dependency did not terminalize after its root failed")
assert(chained_dependencies.known["chain-leaf"].failed_dependency_id == "chain-middle",
	"TakeNext-terminalized dependency failure was not propagated to its dependent")
local chain_leaf, chain_leaf_status = chained_dependencies:TakeNext()
assert(chain_leaf ~= nil and chain_leaf.id == "chain-leaf" and chain_leaf_status == "dependency_failed",
	"downstream dependency did not terminalize after its prerequisite failed")

-- Expiry terminalization must also notify dependents of the expired prerequisite.
local expired_dependency_chain = new_scheduler()
enqueue(expired_dependency_chain, {
	id = "expired-chain-root",
	owner_id = "expired-chain-owner",
	expires_at_ms = now_ms + 1,
})
enqueue(expired_dependency_chain, {
	id = "expired-chain-child",
	owner_id = "expired-chain-owner",
	dependencies = { "expired-chain-root" },
})
now_ms += 2
local expired_chain_root, expired_chain_status = expired_dependency_chain:TakeNext()
assert(expired_chain_root ~= nil and expired_chain_root.id == "expired-chain-root"
	and expired_chain_status == "expired",
	"expired prerequisite did not terminalize")
assert(expired_dependency_chain.known["expired-chain-child"].failed_dependency_id == "expired-chain-root",
	"expired prerequisite failure was not propagated to its dependent")
local expired_chain_child, expired_child_status = expired_dependency_chain:TakeNext()
assert(expired_chain_child ~= nil and expired_chain_child.id == "expired-chain-child"
	and expired_child_status == "dependency_failed",
	"dependent did not terminalize after its prerequisite expired")

-- A completion must refer to known dispatched/terminal work; it cannot forge or orphan dependencies.
local completion_guard = new_scheduler()
assert(not completion_guard:MarkCompleted("ghost-completion", "committed"),
	"unknown work ID was allowed to manufacture a completed prerequisite")
local phantom_dependent = completion_guard:Enqueue({
	id = "dependent-on-ghost", owner_id = "ghost-owner", dependencies = { "ghost-completion" },
})
assert(phantom_dependent.code == "invalid",
	"dependency was accepted after completion of an unknown work ID")
enqueue(completion_guard, { id = "still-queued", owner_id = "queued-owner" })
assert(not completion_guard:MarkCompleted("still-queued", "committed"),
	"queued work was allowed to complete before it was selected")
local guarded_item, guarded_status = completion_guard:TakeNext()
assert(guarded_item ~= nil and guarded_item.id == "still-queued" and guarded_status == "success",
	"rejecting premature completion orphaned the queued item")
assert(completion_guard:MarkCompleted(guarded_item.id, "committed"),
	"selected work could not complete after the premature completion was rejected")

-- Terminal IDs remain reserved while dependency history retains their outcome.
local completed_identity = new_scheduler()
enqueue(completed_identity, { id = "reused-completed-id", owner_id = "identity-owner" })
take(completed_identity, "reused-completed-id")
local duplicate_completed_id = completed_identity:Enqueue({
	id = "reused-completed-id", owner_id = "identity-owner",
})
assert(duplicate_completed_id.code == "duplicate",
	"completed work ID was reused while its dependency result was still retained")

local failed_identity = new_scheduler()
enqueue(failed_identity, { id = "reused-failed-id", owner_id = "identity-owner" })
local failed_identity_item, failed_identity_status = failed_identity:TakeNext()
assert(failed_identity_item ~= nil and failed_identity_status == "success")
assert(failed_identity:MarkCompleted(failed_identity_item.id, "unknown"))
local duplicate_failed_id = failed_identity:Enqueue({
	id = "reused-failed-id", owner_id = "identity-owner",
})
assert(duplicate_failed_id.code == "duplicate",
	"failed work ID was reused while its dependency result was still retained")


-- Dependency terminal history must survive pruning while referenced by queued or in-flight work.
do
	local queued_history = new_scheduler()
	local policy = queued_history:Stats().policy
	local configured, policy_error = queued_history:SetPolicy({
		revision = policy.revision + 1,
		queue_capacity = 2,
	})
	assert(configured, "small bounded history policy was rejected: " .. tostring(policy_error))
	enqueue(queued_history, { id = "queued-history-prerequisite", owner_id = "history-owner" })
	take(queued_history, "queued-history-prerequisite")
	enqueue(queued_history, {
		id = "queued-history-dependent",
		owner_id = "history-owner",
		available_at_ms = now_ms + 60000,
		dependencies = { "queued-history-prerequisite" },
	})
	for index = 1, 8 do
		local id = "queued-history-noise-" .. index
		enqueue(queued_history, { id = id, owner_id = "noise-" .. index })
		take(queued_history, id)
	end
	assert(queued_history.completed["queued-history-prerequisite"] == true,
		"queued dependency lost its prerequisite outcome during history pruning")
	assert(queued_history.completed_order_count <= queued_history:Stats().policy.queue_capacity * 2,
		"completed-history order grew beyond its configured bound while outcomes were referenced")
	now_ms += 60000
	take(queued_history, "queued-history-dependent")
	for index = 1, 8 do
		local id = "reclaim-history-noise-" .. index
		enqueue(queued_history, { id = id, owner_id = "reclaim-" .. index })
		take(queued_history, id)
	end
	assert(queued_history.completed["queued-history-prerequisite"] == nil,
		"completed history outlived its retention order after its last dependent ended")
end

do
	local inflight_history = new_scheduler()
	local policy = inflight_history:Stats().policy
	local configured, policy_error = inflight_history:SetPolicy({
		revision = policy.revision + 1,
		queue_capacity = 2,
	})
	assert(configured, "small in-flight history policy was rejected: " .. tostring(policy_error))
	enqueue(inflight_history, { id = "inflight-history-prerequisite", owner_id = "history-owner" })
	take(inflight_history, "inflight-history-prerequisite")
	enqueue(inflight_history, {
		id = "inflight-history-dependent",
		owner_id = "history-owner",
		dependencies = { "inflight-history-prerequisite" },
	})
	local dependent_item, dependent_status = inflight_history:TakeNext()
	assert(dependent_item ~= nil and dependent_item.id == "inflight-history-dependent"
		and dependent_status == "success", "dependent work did not become in-flight")
	for index = 1, 8 do
		local id = "inflight-history-noise-" .. index
		enqueue(inflight_history, { id = id, owner_id = "inflight-noise-" .. index })
		take(inflight_history, id)
	end
	assert(inflight_history.completed["inflight-history-prerequisite"] == true,
		"in-flight dependency lost its prerequisite result before a retry")
	assert(inflight_history.completed_order_count <= inflight_history:Stats().policy.queue_capacity * 2,
		"in-flight dependencies caused completed-history order to grow beyond its configured bound")
	local rescheduled, reschedule_error = inflight_history:Reschedule(dependent_item.id, now_ms)
	assert(rescheduled, "dependent work could not be rescheduled: " .. tostring(reschedule_error))
	local retried_item, retry_status = inflight_history:TakeNext()
	assert(retried_item ~= nil and retried_item.id == dependent_item.id and retry_status == "success",
		"retry became permanently ineligible after its prerequisite aged out")
	assert(inflight_history:MarkCompleted(retried_item.id, "committed"),
		"retried dependent could not complete")
	assert(inflight_history.completed["inflight-history-prerequisite"] == nil,
		"pending completed history was not reclaimed when its final dependent completed")
end

-- Malformed cyclic input must be rejected as data, not escape as a scheduler exception.
do
	local cyclic_dependencies = {}
	cyclic_dependencies[1] = cyclic_dependencies

	local direct_scheduler = new_scheduler()
	local direct_call_ok, direct_result = pcall(function()
		return direct_scheduler:Enqueue({
			id = "cyclic-direct-dependencies",
			owner_id = "invalid-input-owner",
			dependencies = cyclic_dependencies,
		})
	end)
	assert(direct_call_ok and type(direct_result) == "table" and direct_result.code == "invalid",
		"direct scheduler enqueue threw on cyclic dependency input instead of returning invalid")

	local due_call_ok, due_accepted, due_error = pcall(function()
		return direct_scheduler:ScheduleDue("cyclic-due-payload", now_ms + 1, cyclic_dependencies)
	end)
	assert(due_call_ok and due_accepted == false and type(due_error) == "string",
		"ScheduleDue threw on cyclic payload input instead of returning false and an error")

	local dispatch_scheduler = new_scheduler()
	local invalid_dispatcher = Scheduler.new_dispatcher(dispatch_scheduler, {
		now_ms = function() return now_ms end,
	})
	local dispatch_call_ok, dispatch_result = pcall(function()
		return invalid_dispatcher:Schedule(
			"invalid-input-owner",
			"cyclic-public-dependencies",
			function() return { code = "committed" } end,
			{ dependencies = cyclic_dependencies }
		)
	end)
	assert(dispatch_call_ok and type(dispatch_result) == "table" and dispatch_result.code == "invalid",
		"dispatcher schedule threw on cyclic dependency input instead of returning invalid")
	local recovered_job = invalid_dispatcher:Schedule("valid-owner", "valid-after-invalid", function()
		return { code = "committed" }
	end)
	assert(recovered_job.code == "accepted",
		"scheduler did not remain usable after rejecting malformed dependency input")
	invalid_dispatcher:Close()
end

-- Prerequisite completion updates only its indexed dependents; readiness is O(1) after the final dependency.
local dependency_index = new_scheduler()
enqueue(dependency_index, { id = "index-prereq-a", owner_id = "dependency-owner", lane = "background" })
enqueue(dependency_index, { id = "index-prereq-b", owner_id = "dependency-owner", lane = "background" })
enqueue(dependency_index, {
	id = "index-dependent",
	owner_id = "dependency-owner",
	lane = "normal",
	dependencies = { "index-prereq-a", "index-prereq-b" },
})
local indexed_dependent = dependency_index.known["index-dependent"]
assert(indexed_dependent.pending_dependency_count == 2,
	"enqueue did not index every unresolved prerequisite")
assert(dependency_index.dependents_by_dependency["index-prereq-a"]["index-dependent"] == indexed_dependent,
	"prerequisite waiter index did not point to the dependent")
local prerequisite_a = take(dependency_index, "index-prereq-a")
assert(prerequisite_a.id == "index-prereq-a", "first prerequisite was not selected")
assert(indexed_dependent.pending_dependency_count == 1 and indexed_dependent.failed_dependency_id == nil,
	"first prerequisite completion did not decrement pending dependency count")
local prerequisite_b = take(dependency_index, "index-prereq-b")
assert(prerequisite_b.id == "index-prereq-b", "second prerequisite was selected out of order")
assert(indexed_dependent.pending_dependency_count == 0 and indexed_dependent.failed_dependency_id == nil,
	"final prerequisite completion did not release dependent readiness")
local released_dependent = take(dependency_index, "index-dependent")
assert(released_dependent.id == "index-dependent", "fully released dependent was not selectable")

-- Cancellation removes waiter links but retains dependency history until completion is acknowledged.
local cancelled_dependency_index = new_scheduler()
enqueue(cancelled_dependency_index, { id = "cancel-index-prerequisite", owner_id = "dependency-owner" })
enqueue(cancelled_dependency_index, {
	id = "cancel-index-dependent",
	owner_id = "dependency-owner",
	dependencies = { "cancel-index-prerequisite" },
})
local cancelled_dependency = cancelled_dependency_index:CancelQueued("cancel-index-dependent")
assert(cancelled_dependency ~= nil, "dependent could not be cancelled")
local remaining_waiters = cancelled_dependency_index.dependents_by_dependency["cancel-index-prerequisite"]
assert(remaining_waiters == nil or remaining_waiters["cancel-index-dependent"] == nil,
	"cancelled dependent remained in prerequisite waiter index")
assert(cancelled_dependency_index.dependency_ref_counts["cancel-index-prerequisite"] == 1,
	"cancellation prematurely released dependency-history retention")
assert(cancelled_dependency_index:MarkCompleted("cancel-index-dependent", "cancelled"),
	"cancelled dependent did not reconcile")
assert(cancelled_dependency_index.dependency_ref_counts["cancel-index-prerequisite"] == nil,
	"completion did not release dependency-history retention")

-- Dependencies cannot bypass a missing, failed or unknown prerequisite.
local dependencies = new_scheduler()
assert(dependencies:Enqueue({ id = "missing-dependent", owner_id = "x", dependencies = { "missing" } }).code == "invalid",
	"missing dependency was accepted")
assert(dependencies:Enqueue({ id = "self-cycle", owner_id = "x", dependencies = { "self-cycle" } }).code == "invalid",
	"self dependency was accepted")
enqueue(dependencies, { id = "prerequisite", owner_id = "workflow-owner", lane = "background" })
enqueue(dependencies, { id = "dependent", owner_id = "workflow-owner", lane = "high", dependencies = { "prerequisite" } })
take(dependencies, "prerequisite")
take(dependencies, "dependent")
local failed_flow = new_scheduler()
enqueue(failed_flow, { id = "failing-step", owner_id = "flow-owner", lane = "normal" })
enqueue(failed_flow, { id = "must-not-run", owner_id = "flow-owner", lane = "high", dependencies = { "failing-step" } })
local failing = failed_flow:TakeNext()
assert(failing ~= nil and failing.id == "failing-step", "workflow dependency was selected out of order")
assert(failed_flow:MarkCompleted(failing.id, "unknown"), "unknown prerequisite outcome did not terminalize")
	assert(failed_flow.known["must-not-run"].failed_dependency_id == "failing-step",
		"failed prerequisite was not propagated through the reverse waiter index")
local blocked, blocked_status = failed_flow:TakeNext()
assert(blocked ~= nil and blocked_status == "dependency_failed", "dependent work did not return dependency_failed")
assert(blocked.terminal_result.dependency_code == "unknown", "dependency failure lost the prerequisite outcome")
assert(failed_flow:MarkCompleted(blocked.id, blocked.terminal_result.code), "failed dependency did not reconcile")

-- Due-time scheduling is ordered, bounded, and replacement-safe.
local due = new_scheduler()
assert(due:ScheduleDue("late", now_ms + 100, "late-value"))
assert(due:ScheduleDue("early", now_ms + 10, "early-value"))
assert(due:NextDueAt() == now_ms + 10, "due heap did not expose the earliest wake")
assert(due:ScheduleDue("replace", now_ms + 1, "stale-value"))
assert(due:ScheduleDue("replace", now_ms + 200, "new-value"))
assert(due:NextDueAt() == now_ms + 10, "replacing one due entry hid an earlier wake")
now_ms += 10
local popped = due:PopDue(1)
assert(#popped == 1 and popped[1].id == "early", "due heap returned the wrong item")
assert(due:NextDueAt() == now_ms + 90, "due heap exposed a stale replaced timer")

-- Queue wake scheduling uses a bounded event heap and ignores cancelled/stale entries.
local wake_events = new_scheduler()
enqueue(wake_events, {
	id = "wake-later",
	owner_id = "wake-owner-later",
	lane = "normal",
	due_at_ms = now_ms + 100,
	expires_at_ms = now_ms + 300,
})
enqueue(wake_events, {
	id = "wake-early",
	owner_id = "wake-owner-early",
	lane = "background",
	due_at_ms = now_ms + 20,
	expires_at_ms = now_ms + 40,
})
assert(wake_events:NextWakeAt() == now_ms + 20,
	"wake event heap did not select the earliest eligible due boundary")
assert(wake_events:Stats().scheduler.wake_heap_items >= 4,
	"queue due and expiry boundaries were not indexed in the local wake heap")
local cancelled_wake, cancelled_wake_error = wake_events:CancelQueued("wake-early")
assert(cancelled_wake ~= nil and cancelled_wake_error == nil,
	"future queued work could not be cancelled")
assert(wake_events:MarkCompleted(cancelled_wake.id, "cancelled"),
	"cancelled wake entry did not terminalize")
assert(wake_events:NextWakeAt() == now_ms + 100,
	"cancelled/stale wake event hid the next live queue boundary")
now_ms += 101
assert(wake_events:NextWakeAt() == now_ms + 199,
	"expiry boundary disappeared after its due event had passed")
assert(wake_events:Stats().scheduler.wake_heap_items <= wake_events:Stats().policy.queue_capacity * 4,
	"wake event heap exceeded its bounded compaction threshold")

-- Per-owner in-flight caps cannot prevent a different owner from making progress.
local per_owner = new_scheduler()
local owner_policy = per_owner:Stats().policy
local per_owner_ok, per_owner_error = per_owner:SetPolicy({
	revision = owner_policy.revision + 1,
	max_per_owner_in_flight = 1,
})
assert(per_owner_ok, "per-owner policy was rejected: " .. tostring(per_owner_error))
enqueue(per_owner, { id = "owner-one-a", owner_id = "one", lane = "normal" })
enqueue(per_owner, { id = "owner-one-b", owner_id = "one", lane = "normal" })
enqueue(per_owner, { id = "owner-two", owner_id = "two", lane = "normal" })
local first = per_owner:TakeNext()
assert(first ~= nil, "bounded concurrency fixture had no first item")
local second = per_owner:TakeNext()
assert(second ~= nil, "another owner did not retain a selectable item")
assert(first.owner_id ~= second.owner_id, "per-owner concurrency cap was exceeded")
assert(per_owner:TakeNext() == nil, "the configured per-owner in-flight cap was exceeded")
assert(per_owner:MarkCompleted(first.id, "committed"))
assert(per_owner:MarkCompleted(second.id, "committed"))
take(per_owner, "owner-one-b")

-- Across owners, renewal selection must prefer the least remaining lease slack
-- even while both renewals are outside the generic five-second urgent window.
local renewal_deadlines = new_scheduler()
enqueue(renewal_deadlines, {
	id = "renewal-later-slack",
	owner_id = "a-later",
	lane = "lease_renewal",
	work_class = "lease_renewal",
	service_class = "critical",
	deadline_ms = now_ms + 30000,
})
enqueue(renewal_deadlines, {
	id = "renewal-lower-slack",
	owner_id = "z-sooner",
	lane = "lease_renewal",
	work_class = "lease_renewal",
	service_class = "critical",
	deadline_ms = now_ms + 8000,
})
local safest_renewal = renewal_deadlines:TakeNext(true)
assert(safest_renewal ~= nil and safest_renewal.id == "renewal-lower-slack",
	"DRR chose by owner lane instead of remaining lease slack across renewals")
assert(renewal_deadlines:MarkCompleted(safest_renewal.id, "renewed"))
local second_safest_renewal = renewal_deadlines:TakeNext(true)
assert(second_safest_renewal ~= nil and second_safest_renewal.id == "renewal-later-slack",
	"remaining lease renewal became unreachable after the most urgent renewal completed")
assert(renewal_deadlines:MarkCompleted(second_safest_renewal.id, "renewed"))

-- One owner/claim cannot hold more than one active renewal, even if its
-- general work concurrency limit is larger.
local renewal_cap = new_scheduler()
local renewal_policy = renewal_cap:Stats().policy
assert(renewal_cap:SetPolicy({
	revision = renewal_policy.revision + 1,
	max_per_owner_in_flight = 4,
}), "renewal cap policy was rejected")
enqueue(renewal_cap, { id = "renewal-a", owner_id = "one-claim", lane = "lease_renewal", work_class = "lease_renewal" })
enqueue(renewal_cap, { id = "renewal-b", owner_id = "one-claim", lane = "lease_renewal", work_class = "lease_renewal" })
local active_renewal = renewal_cap:TakeNext(true)
assert(active_renewal ~= nil and active_renewal.id == "renewal-a", "first renewal was not selected")
assert(renewal_cap:TakeNext(true) == nil, "a second renewal started concurrently for the same owner")
assert(renewal_cap:MarkCompleted(active_renewal.id, "renewed"))
local next_renewal = renewal_cap:TakeNext(true)
assert(next_renewal ~= nil and next_renewal.id == "renewal-b", "second renewal did not proceed after the first completed")
assert(renewal_cap:MarkCompleted(next_renewal.id, "renewed"))

-- Deadline selection must not indefinitely starve aging best-effort work
-- while newer critical work is continuously admitted.
local deadline_fairness = new_scheduler()
local deadline_fairness_policy = deadline_fairness:Stats().policy
assert(deadline_fairness:SetPolicy({
	revision = deadline_fairness_policy.revision + 1,
	algorithm = "deadline",
	urgent_deadline_burst = 2,
}), "deadline fairness policy was rejected")
enqueue(deadline_fairness, {
	id = "aging-best-effort",
	owner_id = "aging-owner",
	lane = "normal",
	work_class = "maintenance",
	service_class = "best_effort",
})
for index = 1, 4 do
	enqueue(deadline_fairness, {
		id = "critical-stream-" .. tostring(index),
		owner_id = "critical-owner",
		lane = "normal",
		work_class = "profile",
		service_class = "critical",
	})
end
local best_effort_selected_at = nil
for index = 1, 100 do
	local selected = deadline_fairness:TakeNext()
	assert(selected ~= nil, "deadline fairness workload ran out of ready work")
	if selected.id == "aging-best-effort" then
		best_effort_selected_at = index
		assert(deadline_fairness:MarkCompleted(selected.id, "committed"))
		break
	end
	assert(selected.service_class == "critical", "unexpected class selected before best-effort service")
	assert(deadline_fairness:MarkCompleted(selected.id, "committed"))
	now_ms += 1000
	enqueue(deadline_fairness, {
		id = "critical-stream-refill-" .. tostring(index),
		owner_id = "critical-owner",
		lane = "normal",
		work_class = "profile",
		service_class = "critical",
	})
end
assert(best_effort_selected_at ~= nil and best_effort_selected_at <= 24,
	"deadline selection starved old best-effort work under a continuous critical stream")

-- Shadow comparison is read-only; real selection remains authoritative.
local shadow = new_scheduler()
local shadow_policy = shadow:Stats().policy
assert(shadow:SetPolicy({
	revision = shadow_policy.revision + 1,
	algorithm = "drr",
	shadow_algorithm = "fifo",
	shadow_enabled = true,
	shadow_sample_rate = 1,
}), "valid shadow policy was rejected")
enqueue(shadow, { id = "oldest", owner_id = "shadow-owner", work_class = "maintenance", lane = "normal" })
now_ms += 1
enqueue(shadow, { id = "deadline-first", owner_id = "shadow-owner", work_class = "maintenance", lane = "normal", deadline_ms = now_ms + 1 })
local before_shadow = shadow:Stats().queue_items
local comparison = shadow:ShadowDecision()
assert(comparison.candidate_count == 2 and comparison.same_choice == false, "shadow policy did not compare choices")
assert(shadow:Stats().queue_items == before_shadow, "shadow selector mutated the real queue")
local real_choice, real_status = shadow:TakeNext()
assert(real_choice ~= nil and real_status == "success", "real selector failed after shadow sampling")
assert(shadow:MarkCompleted(real_choice.id, "committed"))
assert(shadow:Stats().stats.shadow_samples >= 1, "shadow sample metric was not recorded")

-- Shadow decisions must evaluate batchable items using a detached state snapshot.
local shadow_batch = new_scheduler()
local shadow_batch_policy = shadow_batch:Stats().policy
assert(shadow_batch:SetPolicy({
	revision = shadow_batch_policy.revision + 1,
	algorithm = "drr",
	shadow_algorithm = "fifo",
	shadow_enabled = true,
	shadow_sample_rate = 1,
}), "batch shadow policy was rejected")
enqueue(shadow_batch, {
	id = "shadow-batch-candidate",
	owner_id = "shadow-batch-owner",
	lane = "normal",
	work_class = "outbox_dispatch",
	operation_class = "outbox_dispatch",
	batchable = true,
	batch_size = 4,
	batch_backlog = 4,
})
local shadow_batch_queue_before = shadow_batch:Stats().queue_items
local shadow_batch_decision = shadow_batch:ShadowDecision()
assert(shadow_batch_decision.candidate_count == 1,
	"shadow selector did not inspect the batchable candidate")
assert(shadow_batch:Stats().queue_items == shadow_batch_queue_before,
	"batch shadow sampling mutated the actual queue")
take(shadow_batch, "shadow-batch-candidate")

-- Shadow priority inheritance must operate on the same cloned objects in queue and known.
local shadow_inheritance = new_scheduler()
local shadow_prerequisite_due = now_ms + 50
enqueue(shadow_inheritance, {
	id = "shadow-delayed-prerequisite",
	owner_id = "shadow-inheritance-owner",
	lane = "background",
	due_at_ms = shadow_prerequisite_due,
})
enqueue(shadow_inheritance, {
	id = "shadow-ready-ordinary",
	owner_id = "shadow-ordinary-owner",
	lane = "normal",
})
enqueue(shadow_inheritance, {
	id = "shadow-high-dependent",
	owner_id = "shadow-dependent-owner",
	lane = "high",
	deadline_ms = shadow_prerequisite_due + 500,
	dependencies = { "shadow-delayed-prerequisite" },
})
assert(shadow_inheritance.known["shadow-delayed-prerequisite"].inherited_lane == nil,
	"future prerequisite was promoted before it became eligible")
now_ms = shadow_prerequisite_due
local inherited_recommendation = shadow_inheritance:ShadowNext("deadline")
assert(inherited_recommendation ~= nil and inherited_recommendation.id == "shadow-delayed-prerequisite",
	"shadow selector failed to apply priority inheritance when a delayed prerequisite became ready")
assert(shadow_inheritance.known["shadow-delayed-prerequisite"].inherited_lane == nil,
	"shadow priority inheritance mutated the live prerequisite state")
assert(shadow_inheritance:Stats().queue_items == 3,
	"shadow priority inheritance altered the live queue")

-- Deterministic trace replay must preserve terminal outcomes and expose selection statuses.
do
	local replay_governor = new_scheduler()
	local replay_result = replay_governor:Replay({
		{ kind = "enqueue", item = { id = "replay-failed-prerequisite", owner_id = "replay-owner" } },
		{ kind = "enqueue", item = {
			id = "replay-dependent",
			owner_id = "replay-owner",
			dependencies = { "replay-failed-prerequisite" },
		} },
		{ kind = "take" },
		{ kind = "complete", id = "replay-failed-prerequisite", outcome = "unknown" },
		{ kind = "take" },
	})
	assert(replay_result[1] == "replay-failed-prerequisite" and replay_result[2] == "replay-dependent",
		"trace replay changed the selected work IDs")
	assert(type(replay_result.statuses) == "table",
		"trace replay did not expose selection statuses")
	assert(replay_result.statuses[1] == "success" and replay_result.statuses[2] == "dependency_failed",
		"trace replay did not preserve a failed prerequisite outcome")
	assert(replay_governor.failed["replay-failed-prerequisite"] == "unknown"
		and replay_governor.completed["replay-failed-prerequisite"] == nil,
		"trace replay treated an unknown completion as successful")
end

-- Trace replay rejects malformed or oversized input before executing any events.
do
	local guarded_replay = new_scheduler()
	local non_table_trace = guarded_replay:Replay("not-a-trace")
	assert(type(non_table_trace) == "table" and non_table_trace.code == "invalid",
		"trace replay did not reject a non-table trace")
	local non_table_event = guarded_replay:Replay({ "not-an-event" })
	assert(type(non_table_event) == "table" and non_table_event.code == "invalid",
		"trace replay did not reject a non-table event")
	local unknown_event = guarded_replay:Replay({ { kind = "unknown-event" } })
	assert(type(unknown_event) == "table" and unknown_event.code == "invalid",
		"trace replay silently ignored an unknown event kind")
	local critical_mode_replay = new_scheduler():Replay({
		{ kind = "enqueue", item = {
			id = "ordinary-work", owner_id = "replay-owner", lane = "normal",
			service_class = "normal", work_class = "maintenance",
		} },
		{ kind = "enqueue", item = {
			id = "critical-profile-save", owner_id = "replay-owner", lane = "normal",
			service_class = "critical", work_class = "profile_save", operation_class = "update_async",
		} },
		{ kind = "take", mode = "critical" },
	})
	assert(critical_mode_replay[1] == "critical-profile-save",
		"trace replay's critical selector did not admit protected profile persistence")
	local invalid_advance = guarded_replay:Replay({ { kind = "advance", ms = -1 } })
	assert(type(invalid_advance) == "table" and invalid_advance.code == "invalid",
		"trace replay accepted a negative virtual-time advance")
	local excessive_advance = guarded_replay:Replay({ { kind = "advance", ms = 1e100 } })
	assert(type(excessive_advance) == "table" and excessive_advance.code == "invalid",
		"trace replay accepted an unbounded virtual-time advance")
	local sparse_trace = {
		[1] = { kind = "take" },
		[3] = { kind = "take" },
	}
	local sparse_result = guarded_replay:Replay(sparse_trace)
	assert(type(sparse_result) == "table" and sparse_result.code == "invalid",
		"trace replay accepted a sparse event array")
	local oversized_trace = {}
	for index = 1, 8193 do
		oversized_trace[index] = { kind = "take" }
	end
	local oversized_result = guarded_replay:Replay(oversized_trace)
	assert(type(oversized_result) == "table" and oversized_result.code == "invalid",
		"trace replay accepted more events than the bounded trace limit")
	assert(guarded_replay:Stats().queue_items == 0,
		"invalid trace validation mutated the isolated governor")
end

-- Trace replay must reproduce the dispatcher's lease-renewal selection mode.
do
	local renewal_trace = new_scheduler()
	local renewal_result = renewal_trace:Replay({
		{ kind = "enqueue", item = {
			id = "replay-renewal-later-slack",
			owner_id = "a-later-slack",
			lane = "lease_renewal",
			work_class = "lease_renewal",
			service_class = "critical",
			deadline_ms = now_ms + 30000,
		} },
		{ kind = "enqueue", item = {
			id = "replay-renewal-lower-slack",
			owner_id = "z-sooner-slack",
			lane = "lease_renewal",
			work_class = "lease_renewal",
			service_class = "critical",
			deadline_ms = now_ms + 8000,
		} },
		{ kind = "take", renewal_mode = true },
	})
	assert(renewal_result[1] == "replay-renewal-lower-slack",
		"trace replay did not select renewal work with the lowest remaining lease slack")
	assert(renewal_result.statuses[1] == "success",
		"lease-renewal trace selection status was not preserved")
end

-- Replay can inject request-budget and latency observations without touching a live service.
do
	local observed_replay = new_scheduler()
	local observed_result = observed_replay:Replay({
		{ kind = "budget", read = 3, write = 7 },
		{
			kind = "observe",
			operation_kind = "update_async",
			succeeded = true,
			latency_ms = 40,
			budget = 4,
		},
	})
	assert(type(observed_result) == "table" and observed_result.code == nil,
		"replay rejected supported budget/observation events")
	local observed_stats = observed_replay:Stats()
	assert(observed_stats.request_budgets.read == 3 and observed_stats.request_budgets.write == 7,
		"replay did not apply the injected request-budget snapshot")
	assert(observed_stats.latency_ewma.update_async == 40
		and observed_stats.last_budget_by_kind.update_async == 4,
		"replay did not apply the injected latency/budget observation")
end

-- A fresh low operation-budget sample defers work, but must not wedge it after expiry.
do
	local stale_budget_governor = new_scheduler()
	stale_budget_governor:Observe("read", true, 1, nil, 0)
	enqueue(stale_budget_governor, {
		id = "after-stale-operation-budget",
		owner_id = "stale-budget-owner",
		lane = "normal",
		operation_class = "read",
	})
	assert(stale_budget_governor:TakeNext() == nil,
		"fresh low operation-budget telemetry did not apply backpressure")
	now_ms += 1001
	take(stale_budget_governor, "after-stale-operation-budget")
end

-- Retry rescheduling preserves the logical ID and cannot run before its due time.
local retry_queue = new_scheduler()
enqueue(retry_queue, { id = "stable-retry-id", owner_id = "retry-owner", lane = "normal", work_class = "outbox" })
local retry_first, retry_status = retry_queue:TakeNext()
assert(retry_first ~= nil and retry_status == "success", "retry fixture was not selectable")
local requeued, requeue_error, retry_due = retry_queue:Reschedule(retry_first.id, now_ms + 50)
assert(requeued, "same-ID retry was not requeued: " .. tostring(requeue_error))
assert(retry_queue:NextQueuedDueAt() == retry_due,
	"queued due-time heap retained the prior deadline after same-ID reschedule")
assert(retry_queue:Stats().queue_items == 1, "retry changed bounded queue accounting")
assert(retry_queue:TakeNext() == nil, "retry became eligible before its due time")
now_ms = retry_due
local retry_second, retry_second_status = retry_queue:TakeNext()
assert(retry_second ~= nil and retry_second_status == "success" and retry_second.id == retry_first.id and retry_second.is_retry,
	"retry did not preserve its ID and retry marker")
assert(retry_queue:MarkCompleted(retry_second.id, "committed"), "retry did not release scheduler state")
local retry_snapshot = retry_queue:Stats()
assert(retry_snapshot.scheduler.active_owner_count == 0 and retry_snapshot.scheduler.active_by_owner == nil,
	"completed owner state leaked or raw owner identifiers were exposed")

-- Completing unrelated work must not erase the cooldown for queued retries of the same owner.
do
	local owner_retry_cooldown = new_scheduler()
	local owner_retry_policy = owner_retry_cooldown:Stats().policy
	assert(owner_retry_cooldown:SetPolicy({
		revision = owner_retry_policy.revision + 1,
		max_per_owner_in_flight = 4,
	}), "per-owner retry cooldown policy was rejected")
	local owner_id = "retry-cooldown-owner"
	for index = 1, 3 do
		enqueue(owner_retry_cooldown, {
			id = "retry-cooldown-active-" .. index,
			owner_id = owner_id,
			lane = "normal",
			work_class = "cooldown-test",
		})
	end
	local first_active, first_status = owner_retry_cooldown:TakeNext()
	local second_active, second_status = owner_retry_cooldown:TakeNext()
	local completed_active, completed_status = owner_retry_cooldown:TakeNext()
	assert(first_status == "success" and second_status == "success" and completed_status == "success",
		"per-owner cooldown fixture could not activate its work")
	local earlier_retry_due = now_ms + 100
	local latest_retry_due = now_ms + 200
	local first_rescheduled = owner_retry_cooldown:Reschedule(first_active.id, earlier_retry_due)
	local second_rescheduled = owner_retry_cooldown:Reschedule(second_active.id, latest_retry_due)
	assert(first_rescheduled and second_rescheduled, "per-owner retry fixture failed to queue retries")
	assert(owner_retry_cooldown:MarkCompleted(completed_active.id, "committed"),
		"unrelated same-owner work could not complete")
	assert(owner_retry_cooldown.retry_cooldown_until[owner_id] == latest_retry_due,
		"completing unrelated work erased a queued retry cooldown")
	enqueue(owner_retry_cooldown, {
		id = "retry-cooldown-after-completion",
		owner_id = owner_id,
		lane = "normal",
		work_class = "cooldown-test",
	})
	local after_completion, after_completion_status = owner_retry_cooldown:TakeNext()
	assert(after_completion_status == "success" and after_completion.id == "retry-cooldown-after-completion",
		"fresh same-owner work was not selectable during the retry cooldown")
	local third_rescheduled, _, third_retry_due =
		owner_retry_cooldown:Reschedule(after_completion.id, now_ms + 10)
	assert(third_rescheduled and third_retry_due == latest_retry_due,
		"new same-owner retries bypassed an already queued cooldown")

	local latest_cancelled, latest_cancel_error = owner_retry_cooldown:CancelQueued(second_active.id)
	assert(latest_cancelled ~= nil and latest_cancel_error == nil,
		"latest queued retry could not be cancelled")
	assert(owner_retry_cooldown.retry_cooldown_until[owner_id] == latest_retry_due,
		"cancelling one of two latest-due retries erased the other retry's cooldown")
	local other_latest_cancelled, other_latest_cancel_error =
		owner_retry_cooldown:CancelQueued(after_completion.id)
	assert(other_latest_cancelled ~= nil and other_latest_cancel_error == nil,
		"second latest-due retry could not be cancelled")
	assert(owner_retry_cooldown.retry_cooldown_until[owner_id] == earlier_retry_due,
		"removing all latest-due retries did not reveal the remaining owner cooldown")
	assert(owner_retry_cooldown.retry_heaps_by_owner[owner_id] ~= nil
		and owner_retry_cooldown.retry_heaps_by_owner[owner_id].positions[second_active.id] == nil
		and owner_retry_cooldown.retry_heaps_by_owner[owner_id].positions[after_completion.id] == nil,
		"cancelled retry remained in the owner retry index")

	local earlier_cancelled, earlier_cancel_error = owner_retry_cooldown:CancelQueued(first_active.id)
	assert(earlier_cancelled ~= nil and earlier_cancel_error == nil,
		"remaining queued retry could not be cancelled")
	assert(owner_retry_cooldown.retry_cooldown_until[owner_id] == nil
		and owner_retry_cooldown.retry_heaps_by_owner[owner_id] == nil,
		"empty owner retry index retained a stale cooldown")

	local fresh_after_cancellation = {
		id = "retry-cooldown-after-cancellation",
		owner_id = owner_id,
		lane = "normal",
		work_class = "cooldown-test",
	}
	enqueue(owner_retry_cooldown, fresh_after_cancellation)
	local fresh_active, fresh_status = owner_retry_cooldown:TakeNext()
	assert(fresh_status == "success" and fresh_active.id == fresh_after_cancellation.id,
		"fresh same-owner work could not be selected after cancelling all retries")
	local fresh_rescheduled, _, fresh_retry_due =
		owner_retry_cooldown:Reschedule(fresh_active.id, now_ms + 10)
	assert(fresh_rescheduled and fresh_retry_due == now_ms + 10,
		"cancelled retry cooldown continued to delay a fresh retry")
end

-- Explicit throttled retries respect retry_after_ms, use the class-specific backoff,
-- and report attempt classes without retrying an uncertain outcome.
local typed_retry_governor = new_scheduler()
local typed_retry_dispatcher = Scheduler.new_dispatcher(typed_retry_governor, {
	now_ms = function() return now_ms end,
})
local typed_retry_attempts, typed_retry_completion = 0, nil
local typed_retry_start = now_ms
local typed_retry_job = typed_retry_dispatcher:Schedule(
	"typed-retry-owner", "throttled-safe-operation", function()
		typed_retry_attempts += 1
		if typed_retry_attempts == 1 then
			return { code = "retryable", retry_class = "throttled", retry_after_ms = 400 }
		end
		return { code = "committed" }
	end,
	{
		work_class = "maintenance",
		operation_class = "tracing",
		read_units = 0,
		write_units = 0,
		estimated_bytes = 1024,
		handler_slots = 1,
		mutating = false,
		max_retries = 1,
		retry_delay_ms = 50,
		retry_jitter_percent = 0,
		on_complete = function(result) typed_retry_completion = result end,
	}
)
assert(typed_retry_job.code == "accepted", "throttled retry fixture was rejected")
for _ = 1, 100 do
	if typed_retry_dispatcher:Stats().retries >= 1 then break end
	task.wait(0.001)
end
assert(typed_retry_dispatcher:Stats().retries == 1, "throttled result did not enter the bounded retry queue")
local typed_retry_due = typed_retry_governor:Stats().scheduler.next_due_at_ms
assert(typed_retry_due ~= nil and typed_retry_due >= typed_retry_start + 400,
	"retry ignored the server/request retry-after delay")
now_ms = typed_retry_due + 1
typed_retry_dispatcher:Kick()
for _ = 1, 100 do
	if typed_retry_completion ~= nil then break end
	task.wait(0.001)
end
assert(typed_retry_attempts == 2 and type(typed_retry_completion) == "table"
	and typed_retry_completion.code == "committed",
	"typed throttled retry did not resume after the due boundary")
assert(typed_retry_dispatcher:Stats().outcome_classes.throttled >= 1
	and typed_retry_dispatcher:Stats().outcome_classes.success >= 1,
	"typed retry outcomes were not counted")
typed_retry_dispatcher:Close()

-- A contradictory permanent/unknown retry class is terminal and must not replay.
local unsafe_retry_governor = new_scheduler()
local unsafe_retry_dispatcher = Scheduler.new_dispatcher(unsafe_retry_governor, {
	now_ms = function() return now_ms end,
})
local unsafe_retry_attempts, unsafe_retry_completion = 0, nil
local unsafe_retry_job = unsafe_retry_dispatcher:Schedule(
	"unsafe-retry-owner", "permanent-outcome", function()
		unsafe_retry_attempts += 1
		return { code = "retryable", retry_class = "permanent" }
	end,
	{
		work_class = "maintenance",
		operation_class = "tracing",
		read_units = 0,
		write_units = 0,
		estimated_bytes = 1024,
		handler_slots = 1,
		mutating = false,
		max_retries = 3,
		on_complete = function(result) unsafe_retry_completion = result end,
	}
)
assert(unsafe_retry_job.code == "accepted", "permanent class fixture was rejected")
for _ = 1, 100 do
	if unsafe_retry_completion ~= nil then break end
	task.wait(0.001)
end
assert(unsafe_retry_attempts == 1 and type(unsafe_retry_completion) == "table"
	and unsafe_retry_completion.code == "retry_rejected",
	"permanent-class work was blindly replayed")
assert(unsafe_retry_dispatcher:Stats().outcome_classes.permanent >= 1,
	"permanent outcome class was not measured")
unsafe_retry_dispatcher:Close()

end

do
-- A high lane alone does not prove a workflow step is time-sensitive.
local untimed_inheritance = new_scheduler()
enqueue(untimed_inheritance, {
	id = "untimed-prerequisite",
	owner_id = "untimed-workflow-owner",
	work_class = "saga",
	lane = "background",
})
enqueue(untimed_inheritance, {
	id = "untimed-high-dependent",
	owner_id = "untimed-workflow-owner",
	work_class = "saga",
	lane = "high",
	dependencies = { "untimed-prerequisite" },
})
local untimed_prerequisite, untimed_status = untimed_inheritance:TakeNext()
assert(untimed_prerequisite ~= nil and untimed_status == "success",
	"untimed prerequisite was not selectable")
assert(untimed_prerequisite.inherited_lane == nil,
	"a high-lane dependent without a deadline or interactive service class inherited urgency")
assert(#untimed_inheritance.selection_scratch.priority_inheritance_indices == 0,
	"non-inheritable high-lane dependencies were retained as inheritance candidates")

local completed_dependency_inheritance = new_scheduler()
enqueue(completed_dependency_inheritance, {
	id = "completed-inheritance-prerequisite",
	owner_id = "completed-inheritance-owner",
	lane = "background",
})
take(completed_dependency_inheritance, "completed-inheritance-prerequisite")
enqueue(completed_dependency_inheritance, {
	id = "completed-inheritance-dependent",
	owner_id = "completed-inheritance-owner",
	lane = "high",
	service_class = "interactive",
	dependencies = { "completed-inheritance-prerequisite" },
})
local completed_dependent, completed_dependent_status = completed_dependency_inheritance:TakeNext()
assert(completed_dependent ~= nil and completed_dependent_status == "success"
	and completed_dependent.id == "completed-inheritance-dependent",
	"dependent with an already-completed prerequisite was not selectable")
assert(#completed_dependency_inheritance.selection_scratch.priority_inheritance_indices == 0,
	"fully resolved dependencies were retained as inheritance candidates")

local interactive_inheritance = new_scheduler()
enqueue(interactive_inheritance, {
	id = "interactive-prerequisite",
	owner_id = "interactive-workflow-owner",
	lane = "background",
})
enqueue(interactive_inheritance, {
	id = "interactive-dependent",
	owner_id = "interactive-workflow-owner",
	lane = "high",
	service_class = "interactive",
	dependencies = { "interactive-prerequisite" },
})
local interactive_prerequisite, interactive_status = interactive_inheritance:TakeNext()
assert(interactive_prerequisite ~= nil and interactive_status == "success"
	and interactive_prerequisite.inherited_lane == "normal",
	"interactive service class did not qualify for bounded priority inheritance")
assert(#interactive_inheritance.selection_scratch.priority_inheritance_indices == 1,
	"eligible unresolved dependencies were omitted from inheritance candidates")

end

do
-- A high-priority workflow may temporarily raise a ready prerequisite's urgency,
-- but cannot change the prerequisite's original lane or business identity.
local inheritance = new_scheduler()
enqueue(inheritance, { id = "ready-prerequisite", owner_id = "workflow-owner", work_class = "saga", lane = "background" })
local inheritance_policy = inheritance:Stats().policy
enqueue(inheritance, { id = "urgent-dependent", owner_id = "workflow-owner", work_class = "saga", lane = "high", deadline_ms = now_ms + 500, dependencies = { "ready-prerequisite" } })
local inherited, inherited_status = inheritance:TakeNext()
assert(inherited ~= nil and inherited_status == "success" and inherited.id == "ready-prerequisite",
	"dependency inheritance selected downstream work before its prerequisite")
assert(inherited.lane == "background" and inherited.inherited_lane == "normal",
	"priority inheritance changed durable lane or failed to boost scheduling lane")
assert(inherited.inherited_until_ms <= now_ms + inheritance_policy.priority_inheritance_max_ms,
	"priority inheritance exceeded its configured lifetime")
assert(inheritance:MarkCompleted(inherited.id, "committed"))
take(inheritance, "urgent-dependent")

-- Cancelling a dependent must clear inheritance even if its prerequisite is in flight.
local cancelled_inheritance = new_scheduler()
enqueue(cancelled_inheritance, {
	id = "inflight-inherited-prerequisite",
	owner_id = "cancelled-workflow-owner",
	work_class = "saga",
	lane = "background",
})
enqueue(cancelled_inheritance, {
	id = "cancelled-high-dependent",
	owner_id = "cancelled-workflow-owner",
	work_class = "saga",
	lane = "high",
	deadline_ms = now_ms + 500,
	dependencies = { "inflight-inherited-prerequisite" },
})
local running_prerequisite, running_status = cancelled_inheritance:TakeNext()
assert(running_prerequisite ~= nil and running_status == "success"
	and running_prerequisite.id == "inflight-inherited-prerequisite"
	and running_prerequisite.inherited_lane == "normal",
	"inherited prerequisite was not dispatched before dependent cancellation")
local cancelled_dependent, cancel_error = cancelled_inheritance:CancelQueued("cancelled-high-dependent")
assert(cancelled_dependent ~= nil and cancel_error == nil, "queued dependent could not be cancelled")
assert(cancelled_inheritance:MarkCompleted("cancelled-high-dependent", "cancelled"),
	"cancelled dependent did not terminalize")
assert(cancelled_inheritance.known["inflight-inherited-prerequisite"].inherited_lane == nil,
	"cancelling a dependent left inherited urgency on its in-flight prerequisite")
assert(cancelled_inheritance.known["inflight-inherited-prerequisite"].inherited_from == nil,
	"cancelling a dependent left a stale inheritance source on its prerequisite")
assert(cancelled_inheritance:MarkCompleted("inflight-inherited-prerequisite", "retryable"),
	"in-flight prerequisite could not release after dependent cancellation")

-- Priority inheritance must be reevaluated when a prerequisite becomes ready later.
local delayed_inheritance = new_scheduler()
local prerequisite_ready_at = now_ms + 100
enqueue(delayed_inheritance, {
	id = "delayed-prerequisite",
	owner_id = "delayed-workflow-owner",
	work_class = "saga",
	lane = "background",
	available_at_ms = prerequisite_ready_at,
})
enqueue(delayed_inheritance, {
	id = "delayed-urgent-dependent",
	owner_id = "delayed-workflow-owner",
	work_class = "saga",
	lane = "high",
	deadline_ms = prerequisite_ready_at + 500,
	dependencies = { "delayed-prerequisite" },
})
assert(delayed_inheritance:TakeNext() == nil,
	"delayed prerequisite started before its availability time")
now_ms = prerequisite_ready_at
local delayed_prerequisite, delayed_status = delayed_inheritance:TakeNext()
assert(delayed_prerequisite ~= nil and delayed_status == "success"
	and delayed_prerequisite.id == "delayed-prerequisite"
	and delayed_prerequisite.inherited_lane == "normal",
	"priority inheritance was not applied when the prerequisite became ready")
assert(delayed_inheritance:MarkCompleted(delayed_prerequisite.id, "committed"))
take(delayed_inheritance, "delayed-urgent-dependent")

-- Terminal handling must finish before applying candidates collected by the fused reverse scan.
-- The older expiry is deliberately behind a newer dependent in scan order.
local terminal_before_inheritance = new_scheduler()
enqueue(terminal_before_inheritance, {
	id = "terminal-order-expired",
	owner_id = "terminal-order-expiry-owner",
	lane = "normal",
	expires_at_ms = now_ms,
})
enqueue(terminal_before_inheritance, {
	id = "terminal-order-prerequisite",
	owner_id = "terminal-order-owner",
	lane = "background",
	available_at_ms = now_ms + 100,
})
enqueue(terminal_before_inheritance, {
	id = "terminal-order-dependent",
	owner_id = "terminal-order-owner",
	lane = "high",
	service_class = "interactive",
	dependencies = { "terminal-order-prerequisite" },
})
local terminal_first, terminal_first_status = terminal_before_inheritance:TakeNext()
assert(terminal_first ~= nil and terminal_first.id == "terminal-order-expired"
	and terminal_first_status == "expired",
	"terminal queue outcome did not retain reverse-queue processing order")
assert(terminal_before_inheritance.known["terminal-order-prerequisite"].inherited_lane == nil,
	"priority inheritance ran after candidates were collected but before terminal preflight returned")
now_ms += 100
local inheritance_after_terminal, inheritance_after_terminal_status = terminal_before_inheritance:TakeNext()
assert(inheritance_after_terminal ~= nil and inheritance_after_terminal.id == "terminal-order-prerequisite"
	and inheritance_after_terminal_status == "success"
	and inheritance_after_terminal.inherited_lane == "normal",
	"priority inheritance was not applied after terminal queue processing completed")

-- Failed prerequisites must also terminate before any previously collected inheritance candidate is applied.
local failed_dependency_before_inheritance = new_scheduler()
enqueue(failed_dependency_before_inheritance, {
	id = "terminal-failed-prerequisite",
	owner_id = "terminal-failed-owner",
	lane = "background",
})
local dispatched_failed_prerequisite, dispatched_failed_status =
	failed_dependency_before_inheritance:TakeNext()
assert(dispatched_failed_prerequisite ~= nil and dispatched_failed_status == "success"
	and dispatched_failed_prerequisite.id == "terminal-failed-prerequisite",
	"failed-dependency fixture prerequisite was not dispatched")
enqueue(failed_dependency_before_inheritance, {
	id = "terminal-failed-dependent",
	owner_id = "terminal-failed-owner",
	lane = "high",
	service_class = "interactive",
	dependencies = { "terminal-failed-prerequisite" },
})
assert(failed_dependency_before_inheritance:MarkCompleted("terminal-failed-prerequisite", "permanent"),
	"failed-dependency fixture prerequisite did not terminalize")
enqueue(failed_dependency_before_inheritance, {
	id = "terminal-failure-order-prerequisite",
	owner_id = "terminal-failure-order-owner",
	lane = "background",
	available_at_ms = now_ms + 100,
})
enqueue(failed_dependency_before_inheritance, {
	id = "terminal-failure-order-dependent",
	owner_id = "terminal-failure-order-owner",
	lane = "high",
	service_class = "interactive",
	dependencies = { "terminal-failure-order-prerequisite" },
})
local failed_terminal, failed_terminal_status = failed_dependency_before_inheritance:TakeNext()
assert(failed_terminal ~= nil and failed_terminal.id == "terminal-failed-dependent"
	and failed_terminal_status == "dependency_failed",
	"failed dependency did not retain reverse-queue terminal processing order")
assert(failed_dependency_before_inheritance.known["terminal-failure-order-prerequisite"].inherited_lane == nil,
	"priority inheritance ran before a failed-dependency terminal outcome was returned")
now_ms += 100
local inheritance_after_failed_terminal, inheritance_after_failed_terminal_status =
	failed_dependency_before_inheritance:TakeNext()
assert(inheritance_after_failed_terminal ~= nil
	and inheritance_after_failed_terminal.id == "terminal-failure-order-prerequisite"
	and inheritance_after_failed_terminal_status == "success"
	and inheritance_after_failed_terminal.inherited_lane == "normal",
	"priority inheritance was not applied after failed-dependency terminal processing completed")

-- A terminal admission rejection must also return before collected inheritance candidates are applied.
local admission_terminal_before_inheritance = new_scheduler()
local initial_admission_policy = admission_terminal_before_inheritance:Stats().policy
assert(admission_terminal_before_inheritance:SetPolicy({
	revision = initial_admission_policy.revision + 1,
	max_read_units_in_flight = 2,
	read_critical_reserve = 1,
}), "initial terminal-admission fixture policy was rejected")
enqueue(admission_terminal_before_inheritance, {
	id = "terminal-admission-rejected",
	owner_id = "terminal-admission-rejected-owner",
	lane = "normal",
	read_units = 2,
	write_units = 0,
	estimated_bytes = 1024,
	handler_slots = 1,
})
enqueue(admission_terminal_before_inheritance, {
	id = "terminal-admission-prerequisite",
	owner_id = "terminal-admission-owner",
	lane = "background",
	available_at_ms = now_ms + 100,
})
enqueue(admission_terminal_before_inheritance, {
	id = "terminal-admission-dependent",
	owner_id = "terminal-admission-owner",
	lane = "high",
	service_class = "interactive",
	dependencies = { "terminal-admission-prerequisite" },
})
local reduced_admission_policy = admission_terminal_before_inheritance:Stats().policy
assert(admission_terminal_before_inheritance:SetPolicy({
	revision = reduced_admission_policy.revision + 1,
	max_read_units_in_flight = 1,
	read_critical_reserve = 0,
}), "reduced terminal-admission fixture policy was rejected")
local admission_terminal, admission_terminal_status = admission_terminal_before_inheritance:TakeNext()
assert(admission_terminal ~= nil and admission_terminal.id == "terminal-admission-rejected"
	and admission_terminal_status == "admission_rejected",
	"terminal admission rejection did not retain reverse-queue preflight ordering")
assert(admission_terminal_before_inheritance.known["terminal-admission-prerequisite"].inherited_lane == nil,
	"priority inheritance ran before a terminal admission rejection was returned")
now_ms += 100
local inheritance_after_admission_terminal, inheritance_after_admission_status =
	admission_terminal_before_inheritance:TakeNext()
assert(inheritance_after_admission_terminal ~= nil
	and inheritance_after_admission_terminal.id == "terminal-admission-prerequisite"
	and inheritance_after_admission_status == "success"
	and inheritance_after_admission_terminal.inherited_lane == "normal",
	"priority inheritance was not applied after terminal admission rejection processing completed")

-- When multiple high dependents become eligible together, the oldest dependent
-- remains the inherited-priority owner as in the original ascending queue sweep.
local ordered_inheritance = new_scheduler()
local ordered_ready_at = now_ms + 25
enqueue(ordered_inheritance, {
	id = "ordered-inheritance-prerequisite",
	owner_id = "ordered-inheritance-owner",
	lane = "background",
	available_at_ms = ordered_ready_at,
})
enqueue(ordered_inheritance, {
	id = "ordered-inheritance-oldest",
	owner_id = "ordered-inheritance-owner",
	lane = "high",
	service_class = "interactive",
	dependencies = { "ordered-inheritance-prerequisite" },
})
enqueue(ordered_inheritance, {
	id = "ordered-inheritance-newest",
	owner_id = "ordered-inheritance-owner",
	lane = "high",
	service_class = "interactive",
	dependencies = { "ordered-inheritance-prerequisite" },
})
now_ms = ordered_ready_at
local ordered_prerequisite, ordered_status = ordered_inheritance:TakeNext()
assert(ordered_prerequisite ~= nil and ordered_status == "success"
	and ordered_prerequisite.id == "ordered-inheritance-prerequisite"
	and ordered_prerequisite.inherited_from == "ordered-inheritance-oldest",
	"scan fusion changed priority-inheritance ownership order")

-- DRR completion bookkeeping remains exact across completion, cancellation, inheritance expiry and retry.
do
	local function lane_key(owner_id, work_class, lane, service_class)
		local function part(value)
			return tostring(#value) .. ":" .. value
		end
		return part(owner_id) .. part(work_class) .. part(lane) .. part(service_class)
	end

	local spoofed_membership = new_scheduler()
	local spoofed_victim_key = lane_key("drr-spoof-victim", "drr-spoof-work", "background", "best_effort")
	local spoofed_item_key = lane_key("drr-spoof-item", "drr-spoof-work", "normal", "best_effort")
	enqueue(spoofed_membership, {
		id = "drr-spoof-victim",
		owner_id = "drr-spoof-victim",
		work_class = "drr-spoof-work",
		lane = "background",
	})
	enqueue(spoofed_membership, {
		id = "drr-spoof-item",
		owner_id = "drr-spoof-item",
		work_class = "drr-spoof-work",
		lane = "normal",
		drr_active_lane_key = spoofed_victim_key,
		drr_inheritance_revision = 9007199254740991,
		inherited_lane = "background",
		inherited_until_ms = now_ms + 60000,
		inherited_from = "untrusted-dependent",
	})
	local sanitized_item = spoofed_membership.known["drr-spoof-item"]
	assert(sanitized_item.inherited_lane == nil and sanitized_item.inherited_until_ms == nil
		and sanitized_item.inherited_from == nil,
		"caller-supplied priority-inheritance metadata was retained")
	assert(sanitized_item.drr_inheritance_revision == nil,
		"caller-supplied inheritance revision was retained")
	assert(spoofed_membership.drr_lane_counts[spoofed_victim_key] == 1,
		"copied enqueue metadata decremented another lane's active reference")
	assert(spoofed_membership.drr_lane_counts[spoofed_item_key] == 1,
		"copied enqueue metadata prevented registration of its actual lane")

	local owner = "drr-index-owner"
	local work_class = "drr-index-work"
	local normal_key = lane_key(owner, work_class, "normal", "best_effort")
	local indexed_completion = new_scheduler()
	enqueue(indexed_completion, { id = "drr-index-first", owner_id = owner, work_class = work_class, lane = "normal" })
	enqueue(indexed_completion, { id = "drr-index-second", owner_id = owner, work_class = work_class, lane = "normal" })
	assert(type(indexed_completion.drr_lane_counts) == "table", "scheduler did not initialize the active DRR lane index")
	local first_active, first_active_status = indexed_completion:TakeNext()
	assert(first_active ~= nil and first_active_status == "success", "first indexed completion fixture was not dispatched")
	assert(indexed_completion.drr_lane_counts[normal_key] == 2, "queue-to-in-flight transition changed active lane cardinality")
	assert(indexed_completion.drr_deficit[normal_key] ~= nil, "selected lane did not retain its DRR deficit")
	assert(indexed_completion:MarkCompleted(first_active.id, "committed"), "first indexed completion failed")
	assert(indexed_completion.drr_lane_counts[normal_key] == 1, "completion removed a lane that still had active work")
	assert(indexed_completion.drr_deficit[normal_key] ~= nil, "completion discarded a deficit while the lane remained active")
	local second_active, second_active_status = indexed_completion:TakeNext()
	assert(second_active ~= nil and second_active_status == "success", "second indexed completion fixture was not dispatched")
	assert(indexed_completion:MarkCompleted(second_active.id, "committed"), "second indexed completion failed")
	assert(indexed_completion.drr_lane_counts[normal_key] == nil, "empty lane retained an active reference")
	assert(indexed_completion.drr_deficit[normal_key] == nil, "empty lane retained its DRR deficit")

	local terminal_preflight = new_scheduler()
	local terminal_owner = "drr-terminal-owner"
	local terminal_work_class = "drr-terminal-work"
	local terminal_key = lane_key(terminal_owner, terminal_work_class, "normal", "best_effort")
	enqueue(terminal_preflight, {
		id = "drr-terminal-expired",
		owner_id = terminal_owner,
		work_class = terminal_work_class,
		lane = "normal",
		expires_at_ms = now_ms - 1,
	})
	enqueue(terminal_preflight, {
		id = "drr-terminal-ready",
		owner_id = terminal_owner,
		work_class = terminal_work_class,
		lane = "normal",
	})
	assert(terminal_preflight.drr_lane_counts[terminal_key] == 2,
		"terminal preflight fixture did not register both queued records")
	local expired_terminal, expired_terminal_status = terminal_preflight:TakeNext()
	assert(expired_terminal ~= nil and expired_terminal_status == "expired",
		"terminal preflight did not return the expired record")
	assert(terminal_preflight.drr_lane_counts[terminal_key] == 1,
		"terminal expiry did not release its DRR lane membership")
	assert(terminal_preflight:MarkCompleted(expired_terminal.id, "expired"),
		"terminal expired record could not be finalized")
	assert(terminal_preflight.drr_lane_counts[terminal_key] == 1,
		"terminal completion double-decremented the remaining lane member")
	local terminal_ready, terminal_ready_status = terminal_preflight:TakeNext()
	assert(terminal_ready ~= nil and terminal_ready_status == "success"
		and terminal_ready.id == "drr-terminal-ready",
		"terminal preflight changed the surviving lane's selection")
	assert(terminal_preflight:MarkCompleted(terminal_ready.id, "committed"),
		"terminal surviving record did not complete")
	assert(terminal_preflight.drr_lane_counts[terminal_key] == nil
		and terminal_preflight.drr_deficit[terminal_key] == nil,
		"terminal preflight lane retained state after its last completion")

	local inherited = new_scheduler()
	local inherited_background_key = lane_key("drr-inherited-owner", "drr-inherited-work", "background", "best_effort")
	local inherited_normal_key = lane_key("drr-inherited-owner", "drr-inherited-work", "normal", "best_effort")
	local inherited_high_key = lane_key("drr-inherited-owner", "drr-inherited-work", "high", "interactive")
	enqueue(inherited, {
		id = "drr-inherited-prerequisite",
		owner_id = "drr-inherited-owner",
		work_class = "drr-inherited-work",
		lane = "background",
	})
	enqueue(inherited, {
		id = "drr-inherited-dependent",
		owner_id = "drr-inherited-owner",
		work_class = "drr-inherited-work",
		lane = "high",
		service_class = "interactive",
		dependencies = { "drr-inherited-prerequisite" },
	})
	assert(inherited.drr_lane_counts[inherited_background_key] == nil, "priority inheritance left a reference on the original lane")
	assert(inherited.drr_lane_counts[inherited_normal_key] == 1, "priority inheritance did not move its lane reference")
	local inherited_prerequisite, inherited_status = inherited:TakeNext()
	assert(inherited_prerequisite ~= nil and inherited_status == "success"
		and inherited_prerequisite.id == "drr-inherited-prerequisite", "inherited prerequisite was not dispatched")
	local cancelled_dependent = inherited:CancelQueued("drr-inherited-dependent")
	assert(cancelled_dependent ~= nil, "inherited dependent could not be cancelled")
	assert(inherited.drr_lane_counts[inherited_high_key] == nil,
		"cancellation did not immediately release the dependent lane membership")
	assert(inherited:MarkCompleted("drr-inherited-dependent", "cancelled"), "inherited dependent did not complete cancellation")
	assert(inherited.drr_lane_counts[inherited_normal_key] == nil, "cancellation left a reference on the inherited lane")
	assert(inherited.drr_lane_counts[inherited_background_key] == 1, "cancellation did not restore the prerequisite's base lane reference")
	assert(inherited:MarkCompleted(inherited_prerequisite.id, "committed"), "inherited prerequisite did not complete")

	local expiring = new_scheduler()
	local expiry_owner = "drr-expiry-owner"
	local expiry_work_class = "drr-expiry-work"
	local expiry_background_key = lane_key(expiry_owner, expiry_work_class, "background", "best_effort")
	local expiry_normal_key = lane_key(expiry_owner, expiry_work_class, "normal", "best_effort")
	enqueue(expiring, {
		id = "drr-expiry-prerequisite",
		owner_id = expiry_owner,
		work_class = expiry_work_class,
		lane = "background",
	})
	enqueue(expiring, {
		id = "drr-expiry-dependent",
		owner_id = expiry_owner,
		work_class = expiry_work_class,
		lane = "high",
		service_class = "interactive",
		dependencies = { "drr-expiry-prerequisite" },
	})
	local expiring_prerequisite = expiring:TakeNext()
	assert(expiring_prerequisite ~= nil and expiring_prerequisite.id == "drr-expiry-prerequisite",
		"expiring prerequisite was not dispatched")
	local inherited_until = expiring_prerequisite.inherited_until_ms
	assert(type(inherited_until) == "number", "inherited prerequisite did not receive an expiry")
	now_ms = inherited_until + 1
	local shadow_preview = expiring:ShadowNext("drr")
	assert(shadow_preview == nil or type(shadow_preview) == "table", "shadow selection returned an invalid result")
	assert(expiring.known[expiring_prerequisite.id].inherited_lane == "normal",
		"shadow expiry mutated live inherited priority")
	assert(expiring.drr_lane_counts[expiry_normal_key] == 1
		and expiring.drr_lane_counts[expiry_background_key] == nil,
		"shadow expiry mutated live DRR lane counts")
	assert(expiring:Reschedule(expiring_prerequisite.id, now_ms), "expired inherited work could not be requeued")
	assert(expiring.drr_lane_counts[expiry_normal_key] == nil, "expired inherited priority remained indexed")
	assert(expiring.drr_lane_counts[expiry_background_key] == 1, "expiry did not restore the base lane reference")
	assert(expiring.known[expiring_prerequisite.id].inherited_lane == nil, "expiry left inherited priority active")
	assert(expiring.known[expiring_prerequisite.id].inherited_from == "drr-expiry-dependent",
		"expiry changed the one-inheritance-per-dependent rule")
	local resumed_prerequisite, resumed_status = expiring:TakeNext()
	assert(resumed_prerequisite ~= nil and resumed_status == "success"
		and resumed_prerequisite.id == "drr-expiry-prerequisite"
		and resumed_prerequisite.inherited_lane == nil,
		"expired inheritance was reapplied to the same dependent")
	assert(expiring:MarkCompleted(resumed_prerequisite.id, "committed"), "requeued prerequisite did not complete")
end

-- Urgent-deadline selection is bounded so deadlines do not starve older lane work.
local urgent = new_scheduler()
local urgent_policy = urgent:Stats().policy
assert(urgent:SetPolicy({ revision = urgent_policy.revision + 1, urgent_deadline_burst = 2 }), "urgent-burst policy was rejected")
enqueue(urgent, { id = "oldest-urgent-lane", owner_id = "urgent-owner", work_class = "interactive", lane = "normal", deadline_ms = now_ms + 4500 })
now_ms += 1
enqueue(urgent, { id = "near-deadline-1", owner_id = "urgent-owner", work_class = "interactive", lane = "normal", deadline_ms = now_ms + 300 })
now_ms += 1
enqueue(urgent, { id = "near-deadline-2", owner_id = "urgent-owner", work_class = "interactive", lane = "normal", deadline_ms = now_ms + 200 })
now_ms += 1
enqueue(urgent, { id = "near-deadline-3", owner_id = "urgent-owner", work_class = "interactive", lane = "normal", deadline_ms = now_ms + 100 })
take(urgent, "near-deadline-3")
take(urgent, "near-deadline-2")
take(urgent, "oldest-urgent-lane")
take(urgent, "near-deadline-1")

-- A strict reserved slot remains unused by normal work and remains available to
-- Deadline-preferred algorithms must not monopolize service after the urgent burst.
for _, algorithm in ipairs({"weighted", "deadline"}) do
	local bounded_urgent = new_scheduler()
	local bounded_policy = bounded_urgent:Stats().policy
	assert(bounded_urgent:SetPolicy({
		revision = bounded_policy.revision + 1,
		algorithm = algorithm,
		urgent_deadline_burst = 2,
	}), algorithm .. " urgent-burst policy was rejected")
	enqueue(bounded_urgent, {
		id = algorithm .. "-oldest",
		owner_id = algorithm .. "-owner",
		lane = "normal",
		deadline_ms = now_ms + 4500,
	})
	enqueue(bounded_urgent, {
		id = algorithm .. "-tight-1",
		owner_id = algorithm .. "-owner",
		lane = "normal",
		deadline_ms = now_ms + 300,
	})
	enqueue(bounded_urgent, {
		id = algorithm .. "-tight-2",
		owner_id = algorithm .. "-owner",
		lane = "normal",
		deadline_ms = now_ms + 200,
	})
	enqueue(bounded_urgent, {
		id = algorithm .. "-tight-3",
		owner_id = algorithm .. "-owner",
		lane = "normal",
		deadline_ms = now_ms + 100,
	})
	enqueue(bounded_urgent, {
		id = algorithm .. "-tight-4",
		owner_id = algorithm .. "-owner",
		lane = "normal",
		deadline_ms = now_ms + 50,
	})
	take(bounded_urgent, algorithm .. "-tight-4")
	take(bounded_urgent, algorithm .. "-tight-3")
	take(bounded_urgent, algorithm .. "-oldest")
	take(bounded_urgent, algorithm .. "-tight-2")
end

-- a lease renewal even while a normal callback is yielding.
local shared = new_scheduler()
local shared_policy = shared:Stats().policy
assert(shared:SetPolicy({
	revision = shared_policy.revision + 1,
	max_scheduled_in_flight = 2,
	scheduler_critical_reserve = 1,
	max_per_owner_in_flight = 2,
}), "reserved dispatcher policy failed")
local dispatcher = Scheduler.new_dispatcher(shared, { now_ms = function() return now_ms end })
local slow_started, slow_finished = false, false
local renewal_finished, blocked_normal_finished = false, false
local slow_job = dispatcher:Schedule("dispatch-owner", "slow-yielding-step", function()
	slow_started = true
	task.wait(0.08)
	slow_finished = true
	return { code = "committed" }
end, { lane = "normal" })
assert(slow_job.code == "accepted", "yielding callback was not accepted")
for _ = 1, 100 do if slow_started then break end; task.wait(0.001) end
assert(slow_started, "dispatcher did not start the first yielding callback")
local blocked_normal = dispatcher:Schedule("dispatch-owner", "must-not-use-reserve", function()
	blocked_normal_finished = true
	return { code = "committed" }
end, { lane = "normal" })
assert(blocked_normal.code == "accepted", "bounded normal callback was rejected")
task.wait(0.015)
assert(not blocked_normal_finished, "ordinary work consumed the reserved lease-renewal slot")
local renewal_job = dispatcher:Schedule("dispatch-owner", "reserved-lease-renewal", function()
	renewal_finished = not slow_finished
	return { code = "renewed" }
end, {
	lane = "lease_renewal", service_class = "critical", work_class = "lease_renewal",
	operation_class = "lease_renewal", deadline_ms = now_ms + 5000,
})
assert(renewal_job.code == "accepted", "lease-renewal lane rejected work")
for _ = 1, 100 do if renewal_finished then break end; task.wait(0.001) end
assert(renewal_finished, "reserved lease renewal waited behind a yielding normal callback")
assert(not blocked_normal_finished, "normal work took the reserve after the renewal finished")
for _ = 1, 150 do if slow_finished and blocked_normal_finished then break end; task.wait(0.002) end
assert(slow_finished and blocked_normal_finished, "queued normal work did not run after capacity became available")
assert(dispatcher:Stats().max_in_flight == 2, "reserved dispatcher exceeded its bounded concurrency")

-- Non-reserved concurrency still allows two normal callbacks to overlap when
-- policy explicitly permits two normal slots plus one reserved slot.
local parallel_governor = new_scheduler()
local parallel_policy = parallel_governor:Stats().policy
assert(parallel_governor:SetPolicy({
	revision = parallel_policy.revision + 1,
	max_scheduled_in_flight = 3,
	scheduler_critical_reserve = 1,
	max_per_owner_in_flight = 3,
}), "parallel dispatcher policy failed")
local parallel_dispatcher = Scheduler.new_dispatcher(parallel_governor, { now_ms = function() return now_ms end })
local first_normal_started, first_normal_finished = false, false
local second_normal_started, overlapped = false, false
local first_normal = parallel_dispatcher:Schedule("parallel-owner", "normal-one", function()
	first_normal_started = true
	task.wait(0.06)
	first_normal_finished = true
	return { code = "committed" }
end, { lane = "normal" })
assert(first_normal.code == "accepted")
for _ = 1, 100 do if first_normal_started then break end; task.wait(0.001) end
assert(first_normal_started, "first parallel normal callback did not start")
local second_normal = parallel_dispatcher:Schedule("parallel-owner", "normal-two", function()
	second_normal_started = true
	overlapped = not first_normal_finished
	return { code = "committed" }
end, { lane = "normal" })
assert(second_normal.code == "accepted")
for _ = 1, 100 do if second_normal_started and first_normal_finished then break end; task.wait(0.002) end
assert(second_normal_started and first_normal_finished and overlapped, "permitted normal concurrency did not overlap")
assert(parallel_dispatcher:Stats().max_in_flight >= 2, "dispatcher did not report bounded concurrency")
parallel_dispatcher:Close()

do
-- An advisory deadline miss is observable by the completion callback, without suppressing the work.
local overdue_governor = new_scheduler()
local overdue_dispatcher = Scheduler.new_dispatcher(overdue_governor, {
	now_ms = function() return now_ms end,
})
local overdue_deadline = now_ms - 10
local overdue_completion = nil
local overdue_job = overdue_dispatcher:Schedule(
	"overdue-owner",
	"overdue-work",
	function() return { code = "committed" } end,
	{
		lane = "normal",
		deadline_ms = overdue_deadline,
		on_complete = function(result) overdue_completion = result end,
	}
)
assert(overdue_job.code == "accepted", "advisory-overdue work was rejected")
for _ = 1, 100 do
	if overdue_completion ~= nil then break end
	task.wait(0.001)
end
assert(type(overdue_completion) == "table" and overdue_completion.code == "committed",
	"advisory-overdue work did not complete normally")
assert(overdue_completion.scheduler_overdue == true,
	"completion callback did not receive per-job overdue metadata")
assert(overdue_completion.scheduler_deadline_ms == overdue_deadline,
	"overdue completion lost its advisory deadline")
assert(type(overdue_completion.scheduler_selected_at_ms) == "number",
	"overdue completion did not report the scheduler selection time")
overdue_dispatcher:Close()
end

local callback_attempts = 0
local retry_done = false
local retry_job = dispatcher:Schedule("retry-owner", "retryable-callback", function()
	callback_attempts += 1
	return if callback_attempts == 1 then { code = "retryable" } else { code = "committed" }
end, {
	lane = "normal", work_class = "maintenance", max_retries = 2,
	retry_delay_ms = 10, retry_jitter_percent = 0,
	on_complete = function(result) retry_done = result.code == "committed" end,
})
assert(retry_job.code == "accepted", "retry callback was not accepted")
for _ = 1, 100 do
	if callback_attempts >= 1 then break end
	task.wait(0.001)
end
assert(callback_attempts == 1, "explicit retryable callback did not run initially")
-- This test injects a mock clock. Wall-clock delay alone must not advance its
-- retry deadline; advance the mock clock explicitly and wake the dispatcher.
task.wait(0.02)
assert(callback_attempts == 1, "retry ran before the mock clock reached retry_due_at_ms")
now_ms += 11
dispatcher:Kick()
for _ = 1, 200 do if retry_done then break end; task.wait(0.002) end
assert(retry_done and callback_attempts == 2, "explicit retryable result did not retry exactly once")

-- Retry-token exhaustion must defer without executing or busy-spinning a retry.
local token_governor = new_scheduler()
local token_policy = token_governor:Stats().policy
assert(token_governor:SetPolicy({
	revision = token_policy.revision + 1,
	retry_token_capacity = 1,
	retry_tokens_per_second = 0,
}), "retry-token exhaustion policy was rejected")
local consumed_token = token_governor:AcquireRetryToken("maintenance")
assert(consumed_token, "retry-token fixture could not consume its only token")
local token_dispatcher = Scheduler.new_dispatcher(token_governor, { now_ms = function() return now_ms end })
local gated_attempts, gated_done = 0, false
local gated_job = token_dispatcher:Schedule("retry-gate-owner", "retry-token-gate", function()
	gated_attempts += 1
	return if gated_attempts == 1 then { code = "retryable" } else { code = "committed" }
end, {
	lane = "normal", work_class = "maintenance", max_retries = 2,
	retry_delay_ms = 10, retry_jitter_percent = 0,
	on_complete = function(result) gated_done = result.code == "committed" end,
})
assert(gated_job.code == "accepted", "retry-token test work was not accepted")
for _ = 1, 100 do if gated_attempts >= 1 then break end; task.wait(0.001) end
assert(gated_attempts == 1, "initial callback did not execute exactly once")
task.wait(0.03)
assert(gated_attempts == 1, "retry executed without a retry token")
assert(token_governor:Stats().queue_items == 1, "token-deferred retry was removed from the queue")
local depleted_policy = token_governor:Stats().policy
assert(token_governor:SetPolicy({
	revision = depleted_policy.revision + 1,
	retry_tokens_per_second = 128,
}), "retry-token refill policy was rejected")
now_ms += 60001
token_dispatcher:Kick()
for _ = 1, 100 do if gated_done then break end; task.wait(0.002) end
assert(gated_done and gated_attempts == 2, "deferred retry did not run after token admission")
token_dispatcher:Close()

local thrown_attempts = 0
local thrown_done = false
local thrown_job = dispatcher:Schedule("error-owner", "unknown-callback", function()
	thrown_attempts += 1
	error("ambiguous external effect")
end, {
	lane = "normal", max_retries = 4,
	on_complete = function(result) thrown_done = result.code == "unknown" end,
})
assert(thrown_job.code == "accepted", "throwing callback was not accepted")
for _ = 1, 100 do if thrown_done then break end; task.wait(0.002) end
assert(thrown_done and thrown_attempts == 1, "unknown callback outcome was automatically replayed")

-- Batching delay is opt-in, bounded by policy, and never merges distinct callbacks.
local batch_governor = new_scheduler()
local batch_policy = batch_governor:Stats().policy
assert(batch_governor:SetPolicy({ revision = batch_policy.revision + 1, batch_window_ms = 10 }), "batch window policy failed")
local batch_dispatcher = Scheduler.new_dispatcher(batch_governor, { now_ms = function() return now_ms end })
local batched_calls = 0
local batch_job = batch_dispatcher:Schedule("batch-owner", "explicit-batch-callback", function()
	batched_calls += 1
	return { code = "committed" }
end, { batchable = true, batch_window_ms = 10, work_class = "outbox_dispatch" })
assert(batch_job.code == "accepted" and batch_job.due_at_ms >= now_ms + 10, "opt-in batch window was not respected")
assert(batched_calls == 0, "batchable callback bypassed its configured formation window")
now_ms += 10
batch_dispatcher:Kick()
for _ = 1, 100 do if batched_calls == 1 then break end; task.wait(0.001) end
assert(batched_calls == 1, "due batch callback did not execute")
dispatcher:Close()
batch_dispatcher:Close()

-- Batch formation must not add waiting time beyond the item's advisory deadline.
local deadline_batch_governor = new_scheduler()
local deadline_batch_policy = deadline_batch_governor:Stats().policy
assert(deadline_batch_governor:SetPolicy({
	revision = deadline_batch_policy.revision + 1,
	batch_window_ms = 10,
}), "deadline batch policy was rejected")
local deadline_batch_dispatcher = Scheduler.new_dispatcher(deadline_batch_governor, {
	now_ms = function() return now_ms end,
})
local deadline_batch_calls = 0
local batch_deadline_ms = now_ms + 2
local deadline_batch_job = deadline_batch_dispatcher:Schedule(
	"deadline-batch-owner",
	"deadline-batched-work",
	function()
		deadline_batch_calls += 1
		return { code = "committed" }
	end,
	{
		batchable = true,
		batch_size = 4,
		batch_backlog = 4,
		batch_window_ms = 10,
		deadline_ms = batch_deadline_ms,
		work_class = "outbox_dispatch",
	}
)
assert(deadline_batch_job.code == "accepted", "deadline batch callback was rejected")
assert(deadline_batch_job.due_at_ms <= batch_deadline_ms,
	"adaptive batch window deliberately held eligible work beyond its deadline")
assert(deadline_batch_calls == 0, "deadline batch work started before it became due")
now_ms = batch_deadline_ms
deadline_batch_dispatcher:Kick()
for _ = 1, 100 do if deadline_batch_calls == 1 then break end; task.wait(0.001) end
assert(deadline_batch_calls == 1, "deadline-capped batch did not run when due")
deadline_batch_dispatcher:Close()

-- Batch sizing is applied to the explicitly batchable callback itself; it does not
-- merge independent business callbacks. High service latency should collapse to one.
local adaptive_batch_governor = new_scheduler()
local adaptive_batch_policy = adaptive_batch_governor:Stats().policy
assert(adaptive_batch_governor:SetPolicy({
	revision = adaptive_batch_policy.revision + 1,
	max_batch = 8,
	batch_window_ms = 10,
	batch_latency_ceiling_ms = 40,
}), "adaptive batch policy was rejected")
adaptive_batch_governor:Observe("outbox_dispatch", true, 100)
local adaptive_batch_dispatcher = Scheduler.new_dispatcher(adaptive_batch_governor, {
	now_ms = function() return now_ms end,
})
local chosen_batch_size = nil
local adaptive_batch_job = adaptive_batch_dispatcher:Schedule(
	"adaptive-batch-owner", "bounded-outbox-batch", function(batch_size)
		chosen_batch_size = batch_size
		return { code = "committed" }
	end,
	{
		batchable = true,
		batch_size = 8,
		batch_backlog = 8,
		batch_window_ms = 0,
		operation_class = "outbox_dispatch",
		work_class = "outbox_dispatch",
		read_units = 1,
		write_units = 1,
		estimated_bytes = 16384,
		handler_slots = 1,
	}
)
assert(adaptive_batch_job.code == "accepted", "adaptive batch callback was rejected")
for _ = 1, 100 do if chosen_batch_size ~= nil then break end; task.wait(0.001) end
assert(chosen_batch_size == 1,
	"batchable callback did not receive the latency-capped batch size")
assert(adaptive_batch_dispatcher:Stats().batch_calls == 1,
	"adaptive batch invocation was not measured")
assert(adaptive_batch_dispatcher:Stats().max_batch_size == 1,
	"adaptive batch metrics did not record the bounded selected size")
-- The service-latency EWMA needs repeated healthy observations before a
-- previously slow lane should permit larger batches again.
for _ = 1, 8 do adaptive_batch_governor:Observe("outbox_dispatch", true, 1) end
local backlog_limited_size = nil
local backlog_limited_job = adaptive_batch_dispatcher:Schedule(
	"adaptive-batch-owner", "backlog-limited-batch", function(batch_size)
		backlog_limited_size = batch_size
		return { code = "processed", processed_count = batch_size }
	end,
	{
		batchable = true,
		batch_size = 8,
		batch_backlog = 3,
		batch_window_ms = 0,
		operation_class = "outbox_dispatch",
		work_class = "outbox_dispatch",
		read_units = 1,
		write_units = 1,
		estimated_bytes = 16384,
		handler_slots = 1,
	}
)
assert(backlog_limited_job.code == "accepted", "backlog-limited batch callback was rejected")
for _ = 1, 100 do if backlog_limited_size ~= nil then break end; task.wait(0.001) end
assert(backlog_limited_size == 3, "batch selector exceeded the declared eligible backlog")
assert(adaptive_batch_dispatcher:Stats().batch_calls == 2,
	"adaptive batch metrics omitted the backlog-limited callback")
local adaptive_batch_snapshot = adaptive_batch_dispatcher:Stats()
assert(adaptive_batch_snapshot.batch_items_requested == 4,
	"adaptive batch metrics reported the wrong selected item total")
assert(adaptive_batch_snapshot.batch_items_processed == 3,
	"adaptive batch metrics did not account for the actual processed item count")
assert(adaptive_batch_snapshot.batch_utilization.samples == 1
	and adaptive_batch_snapshot.batch_utilization.average == 1
	and adaptive_batch_snapshot.batch_utilization.p95 == 1,
	"batch utilization percentiles did not represent the completed backlog-limited batch")
adaptive_batch_dispatcher:Close()

end

-- Operation admission must cap estimated request work, not just callback count.
do
local admission_governor = new_scheduler()
local admission_policy = admission_governor:Stats().policy
assert(admission_governor:SetPolicy({
	revision = admission_policy.revision + 1,
	max_in_flight = 1,
	critical_reserve = 0,
	max_scheduled_in_flight = 2,
	scheduler_critical_reserve = 0,
	max_per_owner_in_flight = 2,
}), "request admission policy was rejected")
local admission_dispatcher = Scheduler.new_dispatcher(admission_governor, {
	now_ms = function() return now_ms end,
})
local first_admission_finished = false
local second_admission_started = false
local admission_overlapped = false
local first_admission_job = admission_dispatcher:Schedule(
	"admission-owner", "first-cost-unit", function()
		task.wait(0.03)
		first_admission_finished = true
		return { code = "committed" }
	end,
	{ operation_class = "tracing", work_class = "interactive" }
)
assert(first_admission_job.code == "accepted", "first request-admission job was rejected")
local second_admission_job = admission_dispatcher:Schedule(
	"admission-owner", "second-cost-unit", function()
		second_admission_started = true
		admission_overlapped = not first_admission_finished
		return { code = "committed" }
	end,
	{ operation_class = "tracing", work_class = "maintenance" }
)
assert(second_admission_job.code == "accepted", "second request-admission job was rejected")
for _ = 1, 200 do
	if second_admission_started then break end
	task.wait(0.002)
end
assert(second_admission_started and first_admission_finished,
	"request admission left eligible work stuck after capacity was released")
assert(not admission_overlapped,
	"estimated request concurrency exceeded the governor's max_in_flight budget")
assert(admission_governor:Stats().in_flight == 0,
	"request admission leaked its in-flight reservation")
admission_dispatcher:Close()

-- A job whose scalar cost exceeds its work-class cap must terminate instead of
-- remaining queued forever as if capacity might eventually free up.
local impossible_governor = new_scheduler()
local impossible_dispatcher = Scheduler.new_dispatcher(impossible_governor, {
	now_ms = function() return now_ms end,
})
local impossible_callback_ran, impossible_completion = false, nil
local impossible_job = impossible_dispatcher:Schedule(
	"impossible-cost-owner", "over-class-cap", function()
		impossible_callback_ran = true
		return { code = "committed" }
	end,
	{
		operation_class = "tracing",
		work_class = "maintenance",
		cost = 9,
		mutating = false,
		on_complete = function(result) impossible_completion = result end,
	}
)
assert(impossible_job.code == "accepted", "impossible-cost fixture did not reach scheduler admission")
for _ = 1, 100 do if impossible_completion ~= nil then break end; task.wait(0.001) end
assert(not impossible_callback_ran, "job above its work-class cap was executed")
assert(type(impossible_completion) == "table" and impossible_completion.code == "capacity",
	"job above its work-class cap did not receive a terminal capacity result")
assert(impossible_governor:Stats().queue_items == 0,
	"impossible admission remained queued forever")
impossible_dispatcher:Close()

-- StandardRead and StandardWrite reservations are independent because UpdateAsync
-- consumes both request budgets while a read-only operation consumes only StandardRead.
local dimensions_governor = new_scheduler()
local dimensions_policy = dimensions_governor:Stats().policy
assert(dimensions_governor:SetPolicy({
	revision = dimensions_policy.revision + 1,
	max_in_flight = 16,
	critical_reserve = 0,
	max_read_units_in_flight = 2,
	max_write_units_in_flight = 1,
	read_critical_reserve = 0,
	write_critical_reserve = 0,
	max_estimated_bytes_in_flight = 65536,
	max_handler_slots_in_flight = 3,
	max_scheduled_in_flight = 3,
	scheduler_critical_reserve = 0,
	max_per_owner_in_flight = 3,
}), "multi-dimensional admission policy was rejected")
local dimensions_dispatcher = Scheduler.new_dispatcher(dimensions_governor, {
	now_ms = function() return now_ms end,
})
local first_update_started, first_update_finished = false, false
local queued_update_started, read_only_started = false, false
local second_write_overlapped = false
local first_update = dimensions_dispatcher:Schedule(
	"dimension-owner", "slow-update-async", function()
		first_update_started = true
		task.wait(0.06)
		first_update_finished = true
		return { code = "committed" }
	end,
	{ operation_class = "update_async", read_units = 1, write_units = 1, estimated_bytes = 8, handler_slots = 1 }
)
assert(first_update.code == "accepted", "dimension-limited UpdateAsync was rejected")
for _ = 1, 100 do if first_update_started then break end; task.wait(0.001) end
assert(first_update_started, "first UpdateAsync did not start")
local second_update = dimensions_dispatcher:Schedule(
	"dimension-owner", "queued-update-async", function()
		queued_update_started = true
		second_write_overlapped = not first_update_finished
		return { code = "committed" }
	end,
	{ operation_class = "update_async", read_units = 1, write_units = 1, estimated_bytes = 8, handler_slots = 1 }
)
local parallel_read = dimensions_dispatcher:Schedule(
	"dimension-owner", "read-during-update", function()
		read_only_started = true
		return { code = "committed" }
	end,
	{ operation_class = "read", read_units = 1, write_units = 0, estimated_bytes = 8, handler_slots = 1, mutating = false }
)
assert(second_update.code == "accepted" and parallel_read.code == "accepted",
	"dimension-limited jobs were rejected at enqueue")
for _ = 1, 100 do if read_only_started then break end; task.wait(0.001) end
assert(read_only_started, "StandardWrite saturation incorrectly blocked an independently admitted read")
assert(not queued_update_started, "two UpdateAsync operations shared one StandardWrite reservation")
for _ = 1, 150 do
	if queued_update_started and first_update_finished then break end
	task.wait(0.002)
end
assert(queued_update_started and first_update_finished and not second_write_overlapped,
	"deferred UpdateAsync did not start after the write reservation was released")
local dimension_snapshot = dimensions_governor:Stats()
assert(dimension_snapshot.read_units_in_flight == 0 and dimension_snapshot.write_units_in_flight == 0,
	"read/write request reservations leaked after callbacks completed")
assert(dimension_snapshot.estimated_bytes_in_flight == 0 and dimension_snapshot.handler_slots_in_flight == 0,
	"byte/handler reservations leaked after callbacks completed")
dimensions_dispatcher:Close()

end

-- The scheduler's degraded modes must apply to real callbacks, not only direct governor calls.
do
local read_only_governor = new_scheduler()
local read_only_policy = read_only_governor:Stats().policy
assert(read_only_governor:SetPolicy({
	revision = read_only_policy.revision + 1,
	mode = "read_only",
}), "read-only policy was rejected")
local read_only_dispatcher = Scheduler.new_dispatcher(read_only_governor, {
	now_ms = function() return now_ms end,
})
local mutating_callback_ran, mutating_completion = false, nil
local read_only_mutation = read_only_dispatcher:Schedule(
	"read-only-owner", "blocked-mutation", function()
		mutating_callback_ran = true
		return { code = "committed" }
	end,
	{
		operation_class = "tracing",
		work_class = "maintenance",
		on_complete = function(result) mutating_completion = result end,
	}
)
assert(read_only_mutation.code == "accepted", "read-only mutation fixture was not queued")
for _ = 1, 100 do
	if mutating_completion ~= nil then break end
	task.wait(0.001)
end
assert(type(mutating_completion) == "table" and mutating_completion.code == "read_only",
	"read-only policy did not return its typed terminal result")
assert(not mutating_callback_ran, "mutating work ran under read-only policy")
local read_only_read_ran = false
local read_only_read = read_only_dispatcher:Schedule(
	"read-only-owner", "allowed-read", function()
		read_only_read_ran = true
		return { code = "committed" }
	end,
	{ operation_class = "tracing", work_class = "maintenance", mutating = false }
)
assert(read_only_read.code == "accepted", "read-only work fixture was not queued")
for _ = 1, 100 do
	if read_only_read_ran then break end
	task.wait(0.001)
end
assert(read_only_read_ran, "explicitly non-mutating work was blocked in read-only mode")
assert(read_only_governor:Stats().stats.rejected >= 1, "read-only rejection was not measured")
read_only_dispatcher:Close()

-- Cached terminal-admission preflight must be invalidated by a policy revision.
do
	local revisioned_preflight = new_scheduler()
	local available_at = now_ms + 10
	enqueue(revisioned_preflight, {
		id = "revisioned-admission-preflight",
		owner_id = "revisioned-admission-owner",
		lane = "normal",
		work_class = "maintenance",
		operation_class = "tracing",
		mutating = true,
		available_at_ms = available_at,
	})
	local early_item, early_status = revisioned_preflight:TakeNext()
	assert(early_item == nil and early_status == "empty"
		and revisioned_preflight:Stats().queue_items == 1,
		"future-due work did not remain queued after its initial admission preflight")

	local policy = revisioned_preflight:Stats().policy
	assert(revisioned_preflight:SetPolicy({
		revision = policy.revision + 1,
		mode = "read_only",
	}), "read-only policy change was rejected")
	now_ms = available_at
	local rejected_item, rejected_status = revisioned_preflight:TakeNext()
	assert(rejected_item ~= nil and rejected_status == "admission_rejected"
		and rejected_item.terminal_result.code == "read_only",
		"cached preflight ignored a policy revision that made queued mutation terminal")
	assert(rejected_item.admission_preflight_policy_revision == nil
		and rejected_item.admission_preflight_batch_count == nil
		and rejected_item.admission_preflight_terminal_result == nil,
		"internal admission-cache metadata leaked into the returned work item")
	assert(revisioned_preflight:Stats().queue_items == 0,
		"policy-revision admission rejection left the terminal item queued")
end

-- Admission preflight caching preserves bounded operation-metric registration order.
do
	local metric_order = new_scheduler()
	for index = 1, 21 do
		enqueue(metric_order, {
			id = "metric-order-" .. tostring(index),
			owner_id = "metric-order-owner-" .. tostring(index),
			lane = "normal",
			work_class = "maintenance",
			operation_class = "custom-operation-" .. tostring(index),
			available_at_ms = now_ms + 10,
		})
	end
	assert(next(metric_order.operation_kind_keys) == nil,
		"Enqueue registered operation metric labels before queue preflight")
	local selected, status = metric_order:TakeNext()
	assert(selected == nil and status == "empty",
		"future-due metric-order fixture unexpectedly selected work")
	assert(metric_order.operation_kind_keys["custom-operation-21"] == "custom-operation-21"
		and metric_order.operation_kind_keys["custom-operation-3"] == "custom-operation-3"
		and metric_order.operation_kind_keys["custom-operation-2"] == nil
		and metric_order.operation_kind_keys["custom-operation-1"] == nil,
		"cached admission preflight changed bounded operation-metric registration order")
end

-- Batchable items defer metric registration until batch sizing during TakeNext.
do
	local batch_metric_order = new_scheduler()
	enqueue(batch_metric_order, {
		id = "batch-metric-order",
		owner_id = "batch-metric-order-owner",
		lane = "normal",
		work_class = "maintenance",
		operation_class = "custom-batch-operation",
		batchable = true,
		batch_size = 4,
		batch_backlog = 4,
		available_at_ms = now_ms + 10,
	})
	assert(next(batch_metric_order.operation_kind_keys) == nil,
		"batchable Enqueue registered an operation metric before selected batch sizing")
	local selected, status = batch_metric_order:TakeNext()
	assert(selected == nil and status == "empty"
		and batch_metric_order.operation_kind_keys["custom-batch-operation"] == "custom-batch-operation",
		"batchable preflight did not register its operation metric during TakeNext")
end

-- A transient circuit opening is not a cached terminal admission result.
do
	local transient_preflight = new_scheduler()
	for _ = 1, 5 do
		transient_preflight:Observe("tracing", false, 1, "transient")
	end
	enqueue(transient_preflight, {
		id = "transient-circuit-preflight",
		owner_id = "transient-circuit-owner",
		lane = "normal",
		work_class = "maintenance",
		operation_class = "tracing",
	})
	local circuit_blocked_item, circuit_blocked_status = transient_preflight:TakeNext()
	assert(circuit_blocked_item == nil and circuit_blocked_status == "empty"
		and transient_preflight:Stats().queue_items == 1,
		"open circuit incorrectly turned transient admission backpressure into terminal rejection")
	local circuit_cooldown_ms = transient_preflight:Stats().policy.circuit_cooldown_ms
	now_ms += circuit_cooldown_ms + 1
	local recovered_item, recovered_status = transient_preflight:TakeNext()
	assert(recovered_item ~= nil and recovered_status == "success"
		and recovered_item.id == "transient-circuit-preflight",
		"transient circuit preflight remained terminal after its cooldown elapsed")
	local probe = transient_preflight:Admit("maintenance", "tracing", 1, true, false)
	assert(probe.code == "admitted" and probe.probe == true,
		"recovered circuit did not reserve a half-open probe")
	transient_preflight:Observe("tracing", true, 1)
	assert(transient_preflight:Release(probe), "successful half-open probe did not release its admission ticket")
	assert(transient_preflight:MarkCompleted(recovered_item.id, "committed"),
		"recovered circuit work did not complete")
end

-- Budget backpressure retains work and resumes after a fresh budget observation.
local budget_governor = new_scheduler()
budget_governor:Observe("tracing", true, 1, nil, 0)
local budget_dispatcher = Scheduler.new_dispatcher(budget_governor, {
	now_ms = function() return now_ms end,
})
local budget_callback_ran = false
local budget_job = budget_dispatcher:Schedule(
	"budget-owner", "budget-delayed-work", function()
		budget_callback_ran = true
		return { code = "committed" }
	end,
	{ operation_class = "tracing", work_class = "maintenance", mutating = false }
)
assert(budget_job.code == "accepted", "budget-delayed work was rejected before queueing")
assert(not budget_callback_ran, "work executed below the configured request-budget minimum")
assert(budget_governor:Stats().queue_items == 1, "budget-backpressured work was removed from the queue")
budget_governor:Observe("tracing", true, 1, nil, 3)
now_ms += 251
budget_dispatcher:Kick()
for _ = 1, 100 do
	if budget_callback_ran then break end
	task.wait(0.001)
end
assert(budget_callback_ran, "work did not resume after budget recovery")
assert(budget_governor:Stats().stats.throttled >= 1, "budget backpressure was not measured")
budget_dispatcher:Close()

-- The live governor consumes a fresh StandardRead/StandardWrite budget snapshot,
-- and critical persistence may use its explicit reserve while background reads defer.
local live_request_budget = 1
local live_budget_governor = Scheduler.new({
	now_ms = function() return now_ms end,
	get_request_budgets = function()
		return { read = live_request_budget, write = live_request_budget }
	end,
})
local live_budget_policy = live_budget_governor:Stats().policy
assert(live_budget_governor:SetPolicy({
	revision = live_budget_policy.revision + 1,
	minimum_budget = 2,
}), "live budget policy was rejected")
local live_budget_dispatcher = Scheduler.new_dispatcher(live_budget_governor, {
	now_ms = function() return now_ms end,
})
local deferred_read_ran, critical_renewal_ran = false, false
local live_deferred_read = live_budget_dispatcher:Schedule(
	"live-budget-owner", "budget-constrained-read", function()
		deferred_read_ran = true
		return { code = "committed" }
	end,
	{ operation_class = "read", work_class = "maintenance", read_units = 1, write_units = 0, mutating = false }
)
assert(live_deferred_read.code == "accepted", "budget-constrained read was rejected at enqueue")
assert(not deferred_read_ran, "noncritical read executed below the live StandardRead threshold")
assert(live_budget_governor:Stats().request_budgets.read == 1,
	"dispatcher did not publish the fresh StandardRead budget snapshot")
local live_critical_renewal = live_budget_dispatcher:Schedule(
	"live-budget-owner", "critical-lease-renewal", function()
		critical_renewal_ran = true
		return { code = "renewed" }
	end,
	{
		lane = "lease_renewal",
		service_class = "critical",
		work_class = "profile_release",
		operation_class = "lease_renewal",
	}
)
assert(live_critical_renewal.code == "accepted", "critical renewal was rejected at enqueue")
for _ = 1, 100 do if critical_renewal_ran then break end; task.wait(0.001) end
assert(critical_renewal_ran, "critical lease renewal could not use its protected admission path")
live_request_budget = 8
now_ms += 251
live_budget_dispatcher:Kick()
for _ = 1, 100 do if deferred_read_ran then break end; task.wait(0.001) end
assert(deferred_read_ran, "noncritical read did not resume after request budget recovery")
assert(live_budget_governor:Stats().request_budgets.read == 8,
	"dispatcher did not refresh request budget after the recovery observation")
live_budget_dispatcher:Close()

-- The protected concurrency share covers critical saves, reconciliation and release.
do
	local persistence_reserve = new_scheduler()
	local persistence_policy = persistence_reserve:Stats().policy
	assert(persistence_reserve:SetPolicy({
		revision = persistence_policy.revision + 1,
		max_scheduled_in_flight = 3,
		scheduler_critical_reserve = 1,
		max_per_owner_in_flight = 2,
	}), "critical persistence reserve policy was rejected")
	local persistence_dispatcher = Scheduler.new_dispatcher(persistence_reserve, {
		now_ms = function() return now_ms end,
	})
	local release_ordinary_work = false
	local ordinary_started, ordinary_completed = 0, 0
	for index = 1, 3 do
		local job = persistence_dispatcher:Schedule(
			"internal-critical-owner",
			"ordinary-reserve-job-" .. tostring(index),
			function()
				ordinary_started += 1
				while not release_ordinary_work do task.wait(0.001) end
				ordinary_completed += 1
				return { code = "committed" }
			end,
			{
				lane = "normal",
				service_class = "normal",
				work_class = "maintenance",
				operation_class = "read",
				mutating = false,
			}
		)
		assert(job.code == "accepted", "ordinary reserve fixture was rejected")
	end
	for _ = 1, 200 do
		if ordinary_started == 2 then break end
		task.wait(0.001)
	end
	assert(ordinary_started == 2,
		"ordinary work consumed the protected critical persistence slot")

	local protected_work = {
		{ work_class = "profile_save", operation_class = "update_async" },
		{ work_class = "reconciliation", operation_class = "profile_reconcile" },
		{ work_class = "profile_release", operation_class = "profile_release" },
	}
	local critical_started = 0
	for _, item in ipairs(protected_work) do
		local callback_started = false
		local job = persistence_dispatcher:Schedule(
			"internal-critical-owner",
			"critical-reserve-" .. item.work_class,
			function()
				critical_started += 1
				callback_started = true
				return { code = "committed" }
			end,
			{
				lane = "normal",
				service_class = "critical",
				work_class = item.work_class,
				operation_class = item.operation_class,
			}
		)
		assert(job.code == "accepted", "critical " .. item.work_class .. " work was rejected")
		for _ = 1, 200 do
			if callback_started then break end
			task.wait(0.001)
		end
		assert(callback_started,
			"critical " .. item.work_class .. " could not use the protected concurrency share")
		assert(ordinary_started == 2,
			"ordinary work entered the protected share while critical work was queued")
	end

	release_ordinary_work = true
	for _ = 1, 300 do
		if ordinary_completed == 3 then break end
		task.wait(0.001)
	end
	assert(ordinary_completed == 3, "ordinary work failed to resume after reserve pressure cleared")
	persistence_dispatcher:Close()
end

-- Generic delayed work must not consume the queue capacity reserved for internal critical work.
do
	local reserved_queue_governor = new_scheduler()
	local reserved_queue_policy = reserved_queue_governor:Stats().policy
	assert(reserved_queue_governor:SetPolicy({
		revision = reserved_queue_policy.revision + 1,
		queue_capacity = 4,
	}), "protected queue capacity policy was rejected")
	local reserved_queue_dispatcher = Scheduler.new_dispatcher(reserved_queue_governor, {
		now_ms = function() return now_ms end,
	})
	local far_future = now_ms + 100000000
	for index = 1, 3 do
		local job = reserved_queue_dispatcher:Schedule(
			"queue-reserve-owner-" .. tostring(index),
			"ordinary-future-job-" .. tostring(index),
			function() return { code = "committed" } end,
			{ lane = "background", work_class = "maintenance", due_at_ms = far_future }
		)
		assert(job.code == "accepted", "ordinary work was rejected before the noncritical queue allowance filled")
	end
	local ordinary_overflow = reserved_queue_dispatcher:Schedule(
		"queue-reserve-overflow-owner",
		"ordinary-future-overflow",
		function() return { code = "committed" } end,
		{ lane = "background", work_class = "maintenance", due_at_ms = far_future }
	)
	assert(ordinary_overflow.code == "capacity",
		"ordinary delayed work consumed the queue slot reserved for protected work")
	local protected_renewal = reserved_queue_dispatcher:Schedule(
		"queue-reserve-critical-owner",
		"critical-future-renewal",
		function() return { code = "renewed" } end,
		{
			lane = "lease_renewal",
			service_class = "critical",
			work_class = "profile_release",
			operation_class = "lease_renewal",
			due_at_ms = far_future,
		}
	)
	assert(protected_renewal.code == "accepted",
		"critical lease renewal could not use queue capacity protected from generic work")
	assert(reserved_queue_dispatcher:Stats().governor.queue_items == 4,
		"protected queue admission did not preserve bounded total capacity")
	reserved_queue_dispatcher:Close()
end

-- A retry must not consume queue capacity reserved for a later internal critical operation.
do
	local retry_reserve_governor = new_scheduler()
	local retry_reserve_policy = retry_reserve_governor:Stats().policy
	assert(retry_reserve_governor:SetPolicy({
		revision = retry_reserve_policy.revision + 1,
		queue_capacity = 4,
	}), "retry queue-reserve policy was rejected")
	local first = retry_reserve_governor:Enqueue({
		id = "retry-reserve-inflight",
		owner_id = "retry-reserve-inflight-owner",
		lane = "background",
	}, true)
	assert(first.code == "accepted", "initial retryable item was rejected")
	local in_flight, take_status = retry_reserve_governor:TakeNext()
	assert(in_flight ~= nil and take_status == "success" and in_flight.id == "retry-reserve-inflight",
		"retry reserve item did not enter flight")
	for index = 1, 3 do
		local queued = retry_reserve_governor:Enqueue({
			id = "retry-reserve-queued-" .. tostring(index),
			owner_id = "retry-reserve-queued-owner-" .. tostring(index),
			lane = "background",
		}, true)
		assert(queued.code == "accepted", "noncritical queue did not reach its allowed capacity")
	end
	local retried, retry_error = retry_reserve_governor:Reschedule(in_flight.id, now_ms + 1000, true)
	assert(not retried, "noncritical retry consumed queue capacity reserved for internal critical work")
	assert(retry_reserve_governor:Stats().queue_items == 3,
		"rejected noncritical retry changed the bounded queue")
	local critical = retry_reserve_governor:Enqueue({
		id = "retry-reserve-critical-renewal",
		owner_id = "retry-reserve-critical-owner",
		lane = "lease_renewal",
		service_class = "critical",
	}, true)
	assert(critical.code == "accepted", "critical work could not use the slot protected from retry admission")
	assert(retry_reserve_governor:Stats().queue_items == 4,
		"critical work admission exceeded the configured total queue capacity")
	assert(retry_reserve_governor:MarkCompleted(in_flight.id, "committed"),
		"retry rejection did not leave the in-flight accounting recoverable")
end

-- Closing a dispatcher drains callbacks and cancels its outstanding wake timer.
local closing_governor = new_scheduler()
local closing_dispatcher = Scheduler.new_dispatcher(closing_governor, {
	now_ms = function() return now_ms end,
})
local closing_callback_ran, closing_completion = false, nil
local schedule_during_close = nil
local closing_job = closing_dispatcher:Schedule(
	"closing-owner", "future-callback", function()
		closing_callback_ran = true
		return { code = "committed" }
	end,
	{
		lane = "background",
		due_at_ms = now_ms + 60000,
		on_complete = function(result)
			closing_completion = result
			schedule_during_close = closing_dispatcher:Schedule(
				"closing-owner", "work-created-by-close-callback", function()
					error("work was admitted while the dispatcher was closing")
				end
			)
		end,
	}
)
assert(closing_job.code == "accepted", "future close fixture was rejected")
closing_dispatcher:Close()
assert(not closing_callback_ran, "closing dispatcher executed a future callback")
assert(type(closing_completion) == "table" and closing_completion.code == "cancelled",
	"closing dispatcher did not provide the cancellation result")
assert(type(schedule_during_close) == "table" and schedule_during_close.code == "closed",
	"completion callback was able to add work during dispatcher close")
assert(closing_governor:Stats().queue_items == 0, "closing dispatcher retained queued work")
assert(closing_dispatcher:Stats().closed, "dispatcher close state was not published")

end

do
-- Cancelling the final delayed item removes the dispatcher's obsolete timer.
local stale_timer_governor = new_scheduler()
local stale_timer_dispatcher = Scheduler.new_dispatcher(stale_timer_governor, {
	now_ms = function() return now_ms end,
})
local stale_timer_done = false
local stale_timer_job = stale_timer_dispatcher:Schedule(
	"stale-timer-owner", "stale-timer-future-work", function()
		error("cancelled future work must not start")
	end,
	{
		lane = "background",
		due_at_ms = now_ms + 60000,
		on_complete = function(result) stale_timer_done = result.code == "cancelled" end,
	}
)
assert(stale_timer_job.code == "accepted", "delayed timer fixture was rejected")
assert(stale_timer_dispatcher:Stats().next_wake_due_ms == now_ms + 60000,
	"dispatcher did not arm its future queue timer")
stale_timer_dispatcher:CancelQueued("remove final future item")
assert(stale_timer_done, "cancelling the final delayed item did not notify completion")
assert(stale_timer_dispatcher:Stats().next_wake_due_ms == nil,
	"dispatcher retained a stale timer after the final valid wake event disappeared")
stale_timer_dispatcher:Close()

-- The main RecordStore module resolves the same scheduler through its
-- ModuleScript parent. Runtime scheduling remains opt-in.
local RecordStore = Shim.load()
local initial_snapshot = RecordStore.get_scheduler_snapshot()
assert(initial_snapshot.enabled == false, "advanced core scheduling must start disabled")
local disabled_job = RecordStore.schedule_work("integration-owner", "must-stay-disabled", function()
	error("scheduled callback ran while advanced scheduling was disabled")
end, { lane = "normal" })
assert(disabled_job.code == "disabled", "public scheduled work bypassed the opt-in gate")

-- Rollout is revisioned per server: requested opt-in must not activate a server
-- outside the canary cohort, and increasing the cohort must activate it immediately.
local initial_rollout = initial_snapshot.rollout
assert(type(initial_rollout) == "table", "scheduler snapshot omitted the rollout cohort")
assert(initial_rollout.percent == 100 and initial_rollout.revision >= 1,
	"default rollout must preserve explicit opt-in behavior")
local excluded_code, excluded_message = RecordStore.configure_scheduler_rollout({
	revision = initial_rollout.revision + 1,
	percent = 0,
	salt = "rollout-regression-wave",
})
assert(excluded_code == "success", "scheduler rejected a valid zero-percent rollout: " .. tostring(excluded_message))
local stale_rollout_code = RecordStore.configure_scheduler_rollout({
	revision = initial_rollout.revision,
	percent = 50,
	salt = "rollout-regression-wave",
})
assert(stale_rollout_code == "invalid", "stale rollout revision was accepted")
local invalid_percent_code = RecordStore.configure_scheduler_rollout({
	revision = initial_rollout.revision + 2,
	percent = 101,
	salt = "rollout-regression-wave",
})
assert(invalid_percent_code == "invalid", "out-of-range rollout percentage was accepted")
local invalid_salt_code = RecordStore.configure_scheduler_rollout({
	revision = initial_rollout.revision + 2,
	percent = 50,
	salt = string.rep("x", 129),
})
assert(invalid_salt_code == "invalid", "oversized rollout salt was accepted")
assert(RecordStore.set_scheduler_enabled(true), "scheduler enable request was rejected")
local excluded_snapshot = RecordStore.get_scheduler_snapshot()
assert(excluded_snapshot.rollout.cohort_bucket >= 0 and excluded_snapshot.rollout.cohort_bucket < 100,
	"server cohort bucket was outside the [0, 100) range")
assert(excluded_snapshot.rollout.cohort_included == false and excluded_snapshot.enabled == false,
	"zero-percent canary activated the new scheduler")
local stable_bucket = excluded_snapshot.rollout.cohort_bucket
assert(RecordStore.get_scheduler_snapshot().rollout.cohort_bucket == stable_bucket,
	"server cohort bucket was not stable across snapshot reads")
local restored_code, restored_message = RecordStore.configure_scheduler_rollout({
	revision = excluded_snapshot.rollout.revision + 1,
	percent = 100,
	salt = "rollout-regression-wave",
})
assert(restored_code == "success", "scheduler rejected a valid full rollout: " .. tostring(restored_message))
local full_rollout = RecordStore.get_scheduler_snapshot()
assert(full_rollout.rollout.cohort_included == true, "100-percent rollout excluded a server")
assert(full_rollout.enabled == true,
	"raising rollout percentage did not activate the already-opted-in cohort")
local configured, configure_message = RecordStore.configure_scheduler_policy({
	revision = initial_snapshot.policy.revision + 1,
	shadow_enabled = true,
	shadow_sample_rate = 1,
})
assert(configured == "success", "core scheduler rejected policy: " .. tostring(configure_message))
local enabled, enable_message = RecordStore.set_scheduler_enabled(true)
assert(enabled, "core scheduler did not enable: " .. tostring(enable_message))

local reserved_lane_callback_ran = false
local reserved_lane_job = RecordStore.schedule_work(
	"integration-owner",
	"public-reserved-renewal-lane",
	function()
		reserved_lane_callback_ran = true
		return { code = "renewed" }
	end,
	{ lane = "lease_renewal", service_class = "critical" }
)
assert(reserved_lane_job.code == "invalid",
	"public schedule_work API allowed application callbacks into the reserved renewal lane")
assert(not reserved_lane_callback_ran,
	"public reserved renewal callback ran despite being rejected")

local reserved_operation_callback_ran = false
local reserved_operation_job = RecordStore.schedule_work(
	"integration-owner",
	"public-reserved-renewal-operation",
	function()
		reserved_operation_callback_ran = true
		return { code = "renewed" }
	end,
	{ lane = "normal", operation_class = "lease_renewal" }
)
assert(reserved_operation_job.code == "invalid",
	"generic scheduled work was allowed to share the internal lease-renewal circuit")
assert(not reserved_operation_callback_ran,
	"generic reserved renewal operation callback ran despite being rejected")

local reserved_release_callback_ran = false
local reserved_release_job = RecordStore.schedule_work(
	"integration-owner",
	"public-reserved-profile-release-operation",
	function()
		reserved_release_callback_ran = true
		return { code = "released" }
	end,
	{ lane = "normal", operation_class = "profile_release" }
)
-- If this guard regresses, drain the mistakenly accepted callback before asserting so
-- the regression fails immediately rather than leaving background scheduler work alive.
RecordStore.set_scheduler_enabled(false)
for _ = 1, 200 do
	if RecordStore.get_scheduler_snapshot().dispatcher.in_flight == 0 then break end
	task.wait(0.001)
end
RecordStore.set_scheduler_enabled(true)
assert(reserved_release_job.code == "invalid",
	"generic scheduled work was allowed to share the internal profile-release circuit")
assert(not reserved_release_callback_ran,
	"generic reserved profile-release callback ran despite being rejected")


local function assert_reserved_work_class_rejected(work_class)
	local callback_ran = false
	local job = RecordStore.schedule_work(
		"integration-owner",
		"public-reserved-work-class-" .. work_class,
		function()
			callback_ran = true
			return { code = "success" }
		end,
		{ lane = "normal", work_class = work_class }
	)
	if job.code ~= "invalid" then
		RecordStore.set_scheduler_enabled(false)
		for _ = 1, 200 do
			if RecordStore.get_scheduler_snapshot().dispatcher.in_flight == 0 then break end
			task.wait(0.001)
		end
		RecordStore.set_scheduler_enabled(true)
	end
	assert(job.code == "invalid",
		"public schedule_work API accepted reserved work_class " .. work_class)
	assert(not callback_ran,
		"public scheduled callback ran with reserved work_class " .. work_class)
end

assert_reserved_work_class_rejected("lease_renewal")
assert_reserved_work_class_rejected("profile_release")
assert_reserved_work_class_rejected("critical")
assert_reserved_work_class_rejected("profile_save")

local function assert_reserved_operation_class_rejected(operation_class)
	local callback_ran = false
	local job = RecordStore.schedule_work(
		"integration-owner",
		"public-reserved-operation-class-" .. operation_class,
		function()
			callback_ran = true
			return { code = "success" }
		end,
		{ lane = "normal", operation_class = operation_class }
	)
	if job.code ~= "invalid" then
		RecordStore.set_scheduler_enabled(false)
		for _ = 1, 200 do
			if RecordStore.get_scheduler_snapshot().dispatcher.in_flight == 0 then break end
			task.wait(0.001)
		end
		RecordStore.set_scheduler_enabled(true)
	end
	assert(job.code == "invalid",
		"public schedule_work inferred a protected work class from operation_class " .. operation_class)
	assert(not callback_ran,
		"public callback ran with protected operation_class " .. operation_class)
end

assert_reserved_operation_class_rejected("critical")
assert_reserved_operation_class_rejected("profile_save")

-- The public API must not let generic work claim the governor's critical reserve.
local privileged_service_class_callback_ran = false
local privileged_service_class_job = RecordStore.schedule_work(
	"integration-owner",
	"public-critical-service-class",
	function()
		privileged_service_class_callback_ran = true
		return { code = "success" }
	end,
	{ lane = "normal", work_class = "ordinary-work", service_class = "critical" }
)
if privileged_service_class_job.code ~= "invalid" then
	RecordStore.set_scheduler_enabled(false)
	for _ = 1, 200 do
		if RecordStore.get_scheduler_snapshot().dispatcher.in_flight == 0 then break end
		task.wait(0.001)
	end
	RecordStore.set_scheduler_enabled(true)
end
assert(privileged_service_class_job.code == "invalid",
	"public schedule_work allowed arbitrary work to claim critical service-class admission")
assert(not privileged_service_class_callback_ran,
	"public critical service-class callback ran despite being rejected")

local public_callback_ran = false
local public_job = RecordStore.schedule_work("integration-owner", "public-scheduler-api", function()
	public_callback_ran = true
	return { code = "success" }
end, { lane = "normal", work_class = "integration-test" })
assert(public_job.code == "accepted", "public schedule_work API rejected bounded work")
for _ = 1, 200 do
	if public_callback_ran then break end
	task.wait(0.001)
end
assert(public_callback_ran, "public scheduled callback did not run")
assert(RecordStore.get_scheduler_snapshot().dispatcher.completed >= 1,
	"public scheduler API did not publish completion metrics")

-- Public callback validation must apply to the caller's callback, not a wrapper.
local nil_callback_job = RecordStore.schedule_work(
	"integration-owner",
	"nil-public-callback",
	nil,
	{ lane = "normal", work_class = "integration-test" }
)
assert(nil_callback_job.code == "invalid",
	"public schedule_work accepted a nil callback by validating its wrapper instead")

local non_function_callback_job = RecordStore.schedule_work(
	"integration-owner",
	"non-function-public-callback",
	"not-a-function",
	{ lane = "normal", work_class = "integration-test" }
)
assert(non_function_callback_job.code == "invalid",
	"public schedule_work accepted a non-function callback")

-- Non-batchable work preserves a zero-argument callback invocation.
local public_callback_argument_count = -1
local zero_argument_job = RecordStore.schedule_work(
	"integration-owner",
	"zero-argument-public-callback",
	function(...)
		public_callback_argument_count = select("#", ...)
		return { code = "success" }
	end,
	{ lane = "normal", work_class = "integration-test" }
)
assert(zero_argument_job.code == "accepted", "zero-argument callback was rejected")
for _ = 1, 200 do
	if public_callback_argument_count >= 0 then break end
	task.wait(0.001)
end
assert(public_callback_argument_count == 0,
	"non-batchable public callback received an unexpected argument")

-- Public trace replay is isolated: it cannot mutate the live server queue.
local delayed_callback_ran = false
local delayed_job = RecordStore.schedule_work("integration-owner", "delayed-replay-safety", function()
	delayed_callback_ran = true
	return { code = "success" }
end, {
	lane = "normal",
	work_class = "integration-test",
	due_at_ms = os.clock() * 1000 + 40,
})
assert(delayed_job.code == "accepted", "delayed scheduler fixture was rejected")
local queue_before_replay = RecordStore.get_scheduler_snapshot().governor.queue_items
local replay_result = RecordStore.replay_scheduler_trace({
	{ kind = "enqueue", item = { id = "sandbox-trace-item", owner_id = "trace-owner", lane = "normal" } },
	{ kind = "take" },
})
assert(replay_result[1] == "sandbox-trace-item", "isolated trace replay returned the wrong decision")
assert(RecordStore.get_scheduler_snapshot().governor.queue_items == queue_before_replay,
	"trace replay mutated the live scheduler queue")
for _ = 1, 200 do
	if delayed_callback_ran then break end
	task.wait(0.001)
end
assert(delayed_callback_ran, "future-due live work was lost after isolated trace replay")

-- Public replay policy overrides compare algorithms without mutating live policy.
local live_algorithm_before_replay = RecordStore.get_scheduler_snapshot().policy.algorithm
local comparison_now = os.clock() * 1000
local policy_comparison_trace = {
	{ kind = "enqueue", item = {
		id = "fifo-earlier-deadline-later", owner_id = "policy-comparison-owner",
		lane = "normal", work_class = "policy-comparison", service_class = "normal",
		deadline_ms = comparison_now + 60000,
	} },
	{ kind = "enqueue", item = {
		id = "deadline-earlier-deadline-sooner", owner_id = "policy-comparison-owner",
		lane = "normal", work_class = "policy-comparison", service_class = "normal",
		deadline_ms = comparison_now + 10,
	} },
	{ kind = "take" },
}
local fifo_comparison = RecordStore.replay_scheduler_trace(policy_comparison_trace, { algorithm = "fifo" })
local deadline_comparison = RecordStore.replay_scheduler_trace(policy_comparison_trace, { algorithm = "deadline" })
assert(fifo_comparison[1] == "fifo-earlier-deadline-later",
	"isolated FIFO replay did not preserve enqueue order")
assert(deadline_comparison[1] == "deadline-earlier-deadline-sooner",
	"isolated deadline replay did not select the lower-slack candidate")
assert(RecordStore.get_scheduler_snapshot().policy.algorithm == live_algorithm_before_replay,
	"replay policy override mutated the live scheduler policy")
local invalid_replay_policy = RecordStore.replay_scheduler_trace(policy_comparison_trace, "not-a-policy")
assert(type(invalid_replay_policy) == "table" and invalid_replay_policy.code == "invalid",
	"public replay accepted a non-table policy override")
local revision_replay_policy = RecordStore.replay_scheduler_trace(policy_comparison_trace, {
	revision = 900,
	algorithm = "fifo",
})
assert(type(revision_replay_policy) == "table" and revision_replay_policy.code == "invalid",
	"public replay allowed the caller to override its isolated policy revision")

-- A dirty mock Record is autosaved through the selector when explicitly enabled.
local core_record = RecordStore.Mock.new("SchedulerRegression", "global", "scheduler-player", {
	schema_version = 1,
	autosave_interval = 0.05,
})
local open_code, open_message = core_record:Open({ coins = 0 })
assert(open_code == "created" or open_code == "loaded", tostring(open_message))
local update_code = core_record:Update(function(current)
	local changed = table.clone(current)
	changed.coins += 1
	return changed
end)
assert(update_code == "success", "mock Record update failed")
local saved = false
-- The RecordStore mock runs its background selector on a one-second cadence.
-- Allow multiple ticks instead of timing this integration assertion below one tick.
local save_deadline = os.clock() + 3
while not saved and os.clock() < save_deadline do
	local stats = core_record:Stats()
	if stats.dirty == 0 and stats.busy == 0 then saved = true; break end
	task.wait(0.002)
end
assert(saved, "core background autosave did not complete through the selector within three seconds")
local dispatch_snapshot = RecordStore.get_scheduler_snapshot().dispatcher
assert(dispatch_snapshot.accepted >= 3 and dispatch_snapshot.completed >= 3,
	"public, delayed, and core background work were not represented in scheduler metrics")
local closed_code = core_record:Close()
assert(closed_code == "closed", "scheduler regression fixture failed to close")

-- A cancelled core autosave must become due immediately on legacy rollback.
local rollback_policy_snapshot = RecordStore.get_scheduler_snapshot().policy
local rollback_policy_code, rollback_policy_message = RecordStore.configure_scheduler_policy({
	revision = rollback_policy_snapshot.revision + 1,
	max_scheduled_in_flight = 1,
	-- This regression specifically needs every slot occupied so autosave remains queued.
	scheduler_critical_reserve = 0,
})
local release_rollback_blocker = false
local rollback_blocker_started = false
local rollback_blocker_job = RecordStore.schedule_work(
	"rollback-owner",
	"hold-normal-dispatch-slot",
	function()
		rollback_blocker_started = true
		while not release_rollback_blocker do task.wait(0.01) end
		return { code = "success" }
	end,
	{ lane = "normal", work_class = "integration-test" }
)
for _ = 1, 200 do
	if rollback_blocker_started then break end
	task.wait(0.005)
end

local rollback_record = RecordStore.Mock.new("SchedulerRollback", "global", "scheduler-player-rollback", {
	schema_version = 1,
	autosave_interval = 2,
	lease_renewal = 60,
})
local rollback_open_code, rollback_open_message = rollback_record:Open({ coins = 0 })
local rollback_update_code = rollback_record:Update(function(current)
	local changed = table.clone(current)
	changed.coins += 1
	return changed
end)
local rollback_queued = false
local rollback_queue_deadline = os.clock() + 6
while not rollback_queued and os.clock() < rollback_queue_deadline do
	rollback_queued = RecordStore.get_scheduler_snapshot().governor.queue_items > 0
	if not rollback_queued then task.wait(0.01) end
end
local rollback_disabled = RecordStore.set_scheduler_enabled(false)
release_rollback_blocker = true
for _ = 1, 200 do
	if RecordStore.get_scheduler_snapshot().dispatcher.in_flight == 0 then break end
	task.wait(0.005)
end
local rollback_saved = false
local rollback_save_deadline = os.clock() + 1.5
while not rollback_saved and os.clock() < rollback_save_deadline do
	local stats = rollback_record:Stats()
	rollback_saved = stats.dirty == 0 and stats.busy == 0
	if not rollback_saved then task.wait(0.01) end
end
local rollback_close_code = rollback_record:Close()
local rollback_reenabled = RecordStore.set_scheduler_enabled(true)
assert(rollback_policy_code == "success",
	"scheduler rollback test policy was rejected: " .. tostring(rollback_policy_message))
assert(rollback_blocker_job.code == "accepted" and rollback_blocker_started,
	"rollback test did not occupy the normal dispatch slot")
assert(rollback_open_code == "created" or rollback_open_code == "loaded", tostring(rollback_open_message))
assert(rollback_update_code == "success", "rollback Record update failed")
assert(rollback_queued, "core autosave did not queue behind the occupied scheduler slot")
assert(rollback_disabled, "scheduler could not be disabled for rollback test")
assert(rollback_saved, "cancelled autosave was not handed back to the legacy selector immediately")
assert(rollback_close_code == "closed", "rollback Record did not close")
assert(rollback_reenabled, "scheduler could not be re-enabled after rollback test")

-- Disabling the scheduler immediately cancels queued future work and releases its callback.
local cancelled_callback_ran = false
local cancellation_result: any = nil
local future_kill_switch_job = RecordStore.schedule_work(
	"integration-owner",
	"future-work-cancelled-by-kill-switch",
	function()
		cancelled_callback_ran = true
		return { code = "success" }
	end,
	{
		lane = "normal",
		due_at_ms = os.clock() * 1000 + 60000,
		on_complete = function(result) cancellation_result = result end,
	}
)
assert(future_kill_switch_job.code == "accepted", "future kill-switch fixture was rejected")
assert(RecordStore.set_scheduler_enabled(false), "core scheduling kill switch failed")
assert(type(cancellation_result) == "table" and cancellation_result.code == "cancelled",
	"disabling the scheduler did not notify completion for queued work")
assert(RecordStore.get_scheduler_snapshot().governor.queue_items == 0,
	"disabling the scheduler left queued work retained")
assert(not cancelled_callback_ran, "future work executed after the scheduler kill switch")
assert(RecordStore.set_scheduler_enabled(true), "scheduler could not be re-enabled after a kill-switch drain")
assert(RecordStore.set_scheduler_enabled(false), "scheduler kill switch could not be re-applied")
local disabled_after_kill = RecordStore.schedule_work("integration-owner", "must-stay-disabled-after-kill", function()
	error("scheduled callback ran after the scheduler kill switch")
end, { lane = "normal" })
assert(disabled_after_kill.code == "disabled", "public scheduler API ignored the kill switch")

end

print("[PASS] RecordStore advanced scheduling unit and core integration regressions.")
Shim.close()

