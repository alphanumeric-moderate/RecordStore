--!strict

type ScheduledItem = {
	id: string,
	owner_id: string,
	lane: string,
	work_class: string?,
	service_class: string?,
	operation_class: string?,
	read_units: number?,
	write_units: number?,
	estimated_bytes: number?,
	handler_slots: number?,
	inherited_lane: string?,
	inherited_until_ms: number?,
	dispatch_state: string?,
}

type SchedulerPolicySnapshot = {
	revision: number,
}

type SchedulerStats = {
	policy: SchedulerPolicySnapshot,
}

type SchedulerPolicyPatch = {
	revision: number,
	algorithm: string,
	queue_capacity: number,
	max_per_owner_in_flight: number,
}

type EnqueueResult = {
	code: string,
	message: string?,
}

type Governor = {
	drr_deficit: { [string]: number },
	queue_count: number,
	queue_tail: number,
	queue: { [number]: ScheduledItem? },
	known: { [string]: ScheduledItem },
	active_owner: { [string]: number },
	selection_scratch: { active_lane_keys: { [string]: boolean } },
	Stats: (self: Governor) -> SchedulerStats,
	SetPolicy: (self: Governor, policy: SchedulerPolicyPatch) -> (boolean, string?),
	Enqueue: (self: Governor, item: ScheduledItem) -> EnqueueResult,
	TakeNext: (self: Governor, renewal_mode: boolean?) -> (ScheduledItem?, string),
	MarkCompleted: (self: Governor, id: string, outcome: string) -> (boolean, string?),
}

type SchedulerModule = {
	new: (options: { now_ms: () -> number }) -> Governor,
}

local Scheduler: SchedulerModule = require("./RobloxShim").load_scheduler()

local QUEUE_SIZES = { 128, 512, 2048, 8192 }
local LANE_COUNTS = { 1, 8, 64 }
local IN_FLIGHT_COUNT = 8
local REPEATS = 5
local NOW_MS = 1_800_000_000_000

local function component(value: string): string
	return tostring(#value) .. ":" .. value
end

local function lane_key(item: ScheduledItem, now: number): string
	local lane = item.lane
	if item.inherited_lane ~= nil and type(item.inherited_until_ms) == "number"
		and item.inherited_until_ms > now
	then
		lane = item.inherited_lane
	end
	return component(item.owner_id)
		.. component(item.work_class or "default")
		.. component(lane)
		.. component(item.service_class or "best_effort")
end

local function legacy_lane_cleanup_scan(governor: Governor, completed_id: string)
	local deficits = governor.drr_deficit
	if next(deficits) == nil then return end
	if governor.queue_count == 0 and next(governor.active_owner) == nil then
		table.clear(deficits)
		return
	end

	local active_lane_keys = governor.selection_scratch.active_lane_keys
	table.clear(active_lane_keys)
	for index = 1, governor.queue_tail do
		local queued = governor.queue[index]
		if queued ~= nil then
			active_lane_keys[lane_key(queued, NOW_MS)] = true
		end
	end
	for id, known_item in pairs(governor.known) do
		if id ~= completed_id and known_item.dispatch_state == "in_flight" then
			active_lane_keys[lane_key(known_item, NOW_MS)] = true
		end
	end
	for key in pairs(deficits) do
		if not active_lane_keys[key] then deficits[key] = nil end
	end
end

local function build_fixture(queue_size: number, lane_count: number): (Governor, { ScheduledItem })
	local governor = Scheduler.new({
		now_ms = function() return NOW_MS end,
	})
	local policy = governor:Stats().policy
	local configured, message = governor:SetPolicy({
		revision = policy.revision + 1,
		algorithm = "drr",
		queue_capacity = queue_size,
		max_per_owner_in_flight = IN_FLIGHT_COUNT,
	})
	assert(configured, "scheduler policy rejected: " .. tostring(message))

	for index = 1, queue_size do
		local owner = "owner-" .. tostring((index - 1) % lane_count + 1)
		local accepted = governor:Enqueue({
			id = "completion-" .. tostring(queue_size) .. "-" .. tostring(lane_count) .. "-" .. tostring(index),
			owner_id = owner,
			lane = "normal",
			service_class = "normal",
			work_class = "profile",
			operation_class = "read",
			read_units = 1,
			write_units = 0,
			estimated_bytes = 1024,
			handler_slots = 1,
		})
		assert(accepted.code == "accepted", "scheduler refused completion fixture work")
	end

	local in_flight: { ScheduledItem } = table.create(IN_FLIGHT_COUNT)
	for index = 1, IN_FLIGHT_COUNT do
		local item, status = governor:TakeNext(false)
		assert(item ~= nil and status == "success", "scheduler failed to fill the in-flight fixture")
		in_flight[index] = item
	end
	assert(next(governor.drr_deficit) ~= nil, "DRR fixture did not create an active deficit")
	return governor, in_flight
end

local function median(values: { number }): number
	local sorted = table.clone(values)
	table.sort(sorted)
	return sorted[math.ceil(#sorted / 2)]
end

local cases: number = 0
for _, queue_size in ipairs(QUEUE_SIZES) do
	for _, lane_count in ipairs(LANE_COUNTS) do
		local current_samples = table.create(REPEATS)
		local scan_samples = table.create(REPEATS)
		for repeat_index = 1, REPEATS do
			local governor, in_flight = build_fixture(queue_size, lane_count)
			local started = os.clock()
			for _, item in ipairs(in_flight) do
				assert(governor:MarkCompleted(item.id, "committed"), "indexed completion failed")
			end
			current_samples[repeat_index] = (os.clock() - started) * 1_000_000 / IN_FLIGHT_COUNT

			local scan_governor, scan_in_flight = build_fixture(queue_size, lane_count)
			started = os.clock()
			for _, item in ipairs(scan_in_flight) do
				legacy_lane_cleanup_scan(scan_governor, item.id)
			end
			scan_samples[repeat_index] = (os.clock() - started) * 1_000_000 / IN_FLIGHT_COUNT
		end
		cases += 1
		print(string.format(
			"[scheduler-completion-scaling] queue=%d lanes=%d in_flight=%d repeats=%d mark_completed_median_us=%.3f legacy_lane_scan_only_median_us=%.3f",
			queue_size,
			lane_count,
			IN_FLIGHT_COUNT,
			REPEATS,
			median(current_samples),
			median(scan_samples)
		))
	end
end

assert(cases == #QUEUE_SIZES * #LANE_COUNTS, "completion scaling matrix was incomplete")
print(string.format("[scheduler-completion-scaling] complete cases=%d", cases))
