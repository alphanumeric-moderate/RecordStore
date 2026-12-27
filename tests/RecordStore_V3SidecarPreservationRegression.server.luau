--!strict

local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")
local RecordStore = require(ServerScriptService.RecordStore)

type JsonObject = { [string]: RecordStore.JsonValue }

local store_name = "RecordStore_SidecarPreservationRegression"
local scope = "global"
local profile_key = "profile-" .. string.gsub(HttpService:GenerateGUID(false), "-", "")

local original_sidecars = {
	version = 1,
	inbox_receipts = {
		["inbox-message-1"] = {
			request_identity = "inbox-request-v1",
			result = {
				accepted = true,
			},
			result_present = true,
			committed_revision = 3,
			created_at = 100,
			expires_at = 1000,
		},
	},
	transaction_receipts = {
		["business-operation-1"] = {
			request_identity = "transaction-request-v1",
			result = {
				coins = 25,
			},
			result_present = true,
			committed_revision = 3,
			created_at = 110,
			expires_at = 1100,
		},
	},
	outbox_events = {
		["outbox-event-1"] = {
			id = "outbox-event-1",
			event_type = "inventory.changed",
			payload_version = 1,
			request_identity = "outbox-request-v1",
			payload = {
				item_id = "item-7",
				quantity = 2,
			},
			destination_store_name = "DestinationProfiles",
			destination_scope = "global",
			destination_profile_key = "Player_42",
			created_at = 120,
			attempts = 2,
			state = "pending",
		},
	},
}

local seed = {
	implementation_version = 3,
	schema_version = 1,
	revision = 3,
	fencing_generation = 4,
	created_at = 50,
	updated_at = 150,
	data = {
		coins = 20,
		settings = {
			theme = "dark",
		},
	},
	non_finite_numbers = {},
	user_ids = {},
	sidecars = original_sidecars,
	write_id = "legacy-v3-profile-write",
}

local function get_seeded_envelope(): { [string]: RecordStore.JsonValue }
	local raw = RecordStore.Mock.get_record_raw(store_name, scope, profile_key)
	assert(type(raw) == "table", "version-3 profile envelope is missing")
	return raw :: { [string]: RecordStore.JsonValue }
end

local function assert_deep_equal(actual: unknown, expected: unknown, path: string)
	assert(type(actual) == type(expected), path .. " changed type")
	if type(expected) ~= "table" then
		assert(actual == expected, path .. " changed value")
		return
	end

	local actual_table = actual :: { [string]: unknown }
	local expected_table = expected :: { [string]: unknown }
	for key, expected_value in pairs(expected_table) do
		local actual_value = actual_table[key]
		assert(actual_value ~= nil, path .. " is missing field " .. key)
		assert_deep_equal(actual_value, expected_value, path .. "." .. key)
	end
	for key in pairs(actual_table) do
		assert(expected_table[key] ~= nil, path .. " contains unexpected field " .. key)
	end
end

local function assert_sidecar_contents(raw_sidecars: RecordStore.JsonValue?)
	assert(type(raw_sidecars) == "table", "version-3 sidecars were dropped")
	assert_deep_equal(raw_sidecars, original_sidecars, "version-3 sidecars")
	local sidecars = raw_sidecars :: JsonObject
	assert(sidecars.version == 1, "sidecar protocol version changed")

	local inbox_value = sidecars.inbox_receipts
	assert(type(inbox_value) == "table", "inbox receipts were dropped")
	local inbox = inbox_value :: JsonObject
	local inbox_receipt_value = inbox["inbox-message-1"]
	assert(type(inbox_receipt_value) == "table", "inbox receipt identity was dropped")
	local inbox_receipt = inbox_receipt_value :: JsonObject
	assert(inbox_receipt.request_identity == "inbox-request-v1", "inbox request identity changed")
	assert(inbox_receipt.committed_revision == 3, "inbox committed revision changed")
	assert(inbox_receipt.expires_at == 1000, "inbox receipt expiry changed")

	local transaction_value = sidecars.transaction_receipts
	assert(type(transaction_value) == "table", "transaction receipts were dropped")
	local transactions = transaction_value :: JsonObject
	local transaction_receipt_value = transactions["business-operation-1"]
	assert(type(transaction_receipt_value) == "table", "transaction receipt identity was dropped")
	local transaction_receipt = transaction_receipt_value :: JsonObject
	assert(transaction_receipt.request_identity == "transaction-request-v1", "transaction request identity changed")
	assert(transaction_receipt.committed_revision == 3, "transaction committed revision changed")
	assert(transaction_receipt.expires_at == 1100, "transaction receipt expiry changed")

	local outbox_value = sidecars.outbox_events
	assert(type(outbox_value) == "table", "outbox events were dropped")
	local outbox = outbox_value :: JsonObject
	local outbox_event_value = outbox["outbox-event-1"]
	assert(type(outbox_event_value) == "table", "outbox event identity was dropped")
	local outbox_event = outbox_event_value :: JsonObject
	assert(outbox_event.id == "outbox-event-1", "outbox event ID changed")
	assert(outbox_event.event_type == "inventory.changed", "outbox event type changed")
	assert(outbox_event.request_identity == "outbox-request-v1", "outbox request identity changed")
	assert(outbox_event.destination_store_name == "DestinationProfiles", "outbox destination store changed")
	assert(outbox_event.destination_profile_key == "Player_42", "outbox destination profile changed")
	assert(outbox_event.attempts == 2, "outbox retry count changed")
	assert(outbox_event.state == "pending", "outbox delivery state changed")
end


local seeded, seed_message = RecordStore.Mock.seed_record_raw(store_name, scope, profile_key, seed)
assert(seeded == "success", tostring(seed_message))

local record = RecordStore.Mock.new(store_name, scope, profile_key, {
	schema_version = 1,
	autosave_interval = 1000,
	max_dirty_age_seconds = 2000,
	lease_duration = 180,
	lease_renewal = 60,
	operation_deadline = 20,
	retry_attempts = 2,
})

local opened, open_message = record:Open()
assert(opened == "loaded", tostring(open_message))
local after_open = get_seeded_envelope()
assert(after_open.implementation_version == 3, "open downgraded the version-3 envelope")
assert_sidecar_contents(after_open.sidecars)

local update_status, update_message = record:Update(function(value)
	if type(value) ~= "table" then
		return nil
	end
	local data = table.clone(value :: JsonObject)
	data.coins = 21
	return data
end)
assert(update_status == "success", tostring(update_message))

local save_status, save_message = record:Save("preserve-v3-sidecars")
assert(save_status == "saved", tostring(save_message))
local after_save = get_seeded_envelope()
assert(after_save.implementation_version == 3, "save downgraded the version-3 envelope")
assert_sidecar_contents(after_save.sidecars)
assert(type(after_save.data) == "table", "save lost profile data")
assert((after_save.data :: JsonObject).coins == 21, "profile mutation was not saved")

local close_status, close_message = record:Close()
assert(close_status == "closed", tostring(close_message))
local after_close = get_seeded_envelope()
assert(after_close.implementation_version == 3, "close downgraded the version-3 envelope")
assert_sidecar_contents(after_close.sidecars)
assert(after_close.session == nil, "close did not release the profile session")
assert(type(after_close.data) == "table", "close lost profile data")
assert((after_close.data :: JsonObject).coins == 21, "close changed the saved profile data")

print("[RecordStore] version-3 sidecar preservation regression passed")
