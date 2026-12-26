--!strict

local ServerScriptService = game:GetService("ServerScriptService")
local RecordStore = require(ServerScriptService.RecordStore)

type JsonObject = { [string]: RecordStore.JsonValue }

local function make_config(): RecordStore.Config
	return {
		store_name = "RecordStore_RSConfigRegression",
		scope = "global",
		key_prefix = "Player_",
		default_data = {
			coins = 10,
			settings = {
				music = true,
			},
		},
		options = {
			schema_version = 2,
			autosave_interval = 1000,
			max_dirty_age_seconds = 2000,
			lease_duration = 180,
			lease_renewal = 60,
			operation_deadline = 20,
			retry_attempts = 1,
			user_ids = { 7 },
			metadata = {
				source = "config",
			},
		},
	}
end

RecordStore.Mock.reset()

do
	local config = make_config()
	local record = RecordStore.Mock.new(config, "42", {
		user_ids = { 42 },
		metadata = {
			source = "profile-override",
		},
	})

	assert(record:GetKey() == "Player_42", "config constructor did not apply the key prefix exactly once")
	config.default_data.coins = 999
	config.default_data.settings.music = false

	local opened, open_message = record:Open()
	assert(opened == "created", open_message)
	local data = record:Get()
	assert(type(data) == "table", "config default data was not initialized")
	local data_object = data :: JsonObject
	assert(data_object.coins == 10, "config default data was not detached at construction")
	local settings = data_object.settings
	assert(type(settings) == "table", "nested config default data was not initialized")
	assert((settings :: JsonObject).music == true, "nested config default data retained a caller-owned reference")

	assert(record:GetUserIds()[1] == 42, "profile UserIds override was not applied")
	assert(record:GetMetadata().source == "profile-override", "profile metadata override was not applied")
	assert(record:Save() == "saved", "config-created record did not save")
	assert(record:Close() == "closed", "config-created record did not close")

	local raw = RecordStore.Mock.get_record_raw("RecordStore_RSConfigRegression", "global", "Player_42")
	assert(type(raw) == "table", "config-created record was not stored under the prefixed key")
	local envelope = raw :: { [string]: unknown }
	assert(envelope.schema_version == 2, "top-level configuration schema version was not persisted")
	local raw_data = envelope.data
	assert(type(raw_data) == "table", "config-created envelope omitted its data")
	assert((raw_data :: { [string]: unknown }).coins == 10, "saved config default data changed")
end

do
	local config = make_config()
	local record = RecordStore.Mock.new(config, "43")
	local explicit_default = {
		coins = 99,
	}
	local opened, open_message = record:Open(explicit_default, false)
	assert(opened == "created", open_message)
	local data = record:Get()
	assert(type(data) == "table", "explicit Open default data was not initialized")
	assert((data :: JsonObject).coins == 99, "config default overrode an explicit Open default")
	assert(record:Close() == "closed", "explicit-default record did not close")
end

do
	local legacy = RecordStore.Mock.new(
		"RecordStore_RSConfigRegression_Legacy",
		"global",
		"legacy",
		{
			schema_version = 1,
			autosave_interval = 1000,
			lease_duration = 180,
			lease_renewal = 60,
			operation_deadline = 20,
			retry_attempts = 1,
		}
	)
	local opened, open_message = legacy:Open({ coins = 3 }, false)
	assert(opened == "created", open_message)
	assert(legacy:GetKey() == "legacy", "legacy constructor changed the physical key")
	local data = legacy:Get()
	assert(type(data) == "table" and (data :: JsonObject).coins == 3, "legacy constructor changed its Open behavior")
	assert(legacy:Close() == "closed", "legacy constructor record did not close")
end

do
	local config = make_config()
	local invalid_config = table.clone(config)
	invalid_config.key_prefix = string.rep("x", 49)
	local accepted = pcall(function()
		RecordStore.Mock.new(invalid_config, "42")
	end)
	assert(not accepted, "config constructor accepted a prefixed key over the DataStore key limit")
end

do
	local config = make_config()
	local invalid_config = table.clone(config)
	local invalid_options = table.clone(config.options)
	invalid_options.schema_version = 1.5
	invalid_config.options = invalid_options
	local accepted = pcall(function()
		RecordStore.Mock.new(invalid_config, "44")
	end)
	assert(not accepted, "config constructor accepted a fractional schema version")
end

do
	local config = make_config()
	local invalid_config = table.clone(config)
	local invalid_options = table.clone(config.options)
	invalid_options.lease_duration = 70
	invalid_config.options = invalid_options
	local accepted = pcall(function()
		RecordStore.Mock.new(invalid_config, "45")
	end)
	assert(not accepted, "config constructor accepted an unsafe lease timing combination")
end

do
	local config = make_config()
	local accepted = pcall(function()
		RecordStore.Mock.new(config, "")
	end)
	assert(not accepted, "config constructor accepted an empty profile identifier")
end

RecordStore.Mock.reset()
print("[RecordStore] RSConfig constructor regression passed")
