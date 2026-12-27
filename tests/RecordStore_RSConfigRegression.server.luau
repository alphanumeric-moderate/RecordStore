--!strict

local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")
local RecordStore = require(ServerScriptService.RecordStore)
local run_id = string.gsub(HttpService:GenerateGUID(false), "-", "")
local shipped_profile_id = run_id
local configured_profile_id = run_id .. "A"
local second_profile_id = run_id .. "B"
local explicit_profile_id = run_id .. "C"
local legacy_profile_key = "legacy_" .. run_id
local function is_record_store_config(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local fields = value :: { [string]: unknown }
	if type(fields.store_name) ~= "string"
		or type(fields.scope) ~= "string"
		or type(fields.key_prefix) ~= "string"
		or type(fields.default_data) ~= "table"
		or type(fields.options) ~= "table"
	then
		return false
	end
	local options = fields.options :: { [string]: unknown }
	return type(options.schema_version) == "number"
end

local shipped_config_value: unknown = require(ServerScriptService.RSConfig)
assert(is_record_store_config(shipped_config_value), "packaged RSConfig has an invalid shape")
local shipped_config = shipped_config_value :: RecordStore.Config

type JsonObject = { [string]: RecordStore.JsonValue }

local function make_config(): RecordStore.Config
	local default_data: RecordStore.JsonValue = {
		coins = 10,
		settings = {
			music = true,
		},
	}
	local metadata: RecordStore.Metadata = {
		source = "config",
	}
	local options: RecordStore.Options = {
		schema_version = 2,
		autosave_interval = 1000,
		max_dirty_age_seconds = 2000,
		lease_duration = 180,
		lease_renewal = 60,
		operation_deadline = 20,
		retry_attempts = 1,
		user_ids = { 7 },
		metadata = metadata,
	}
	return {
		store_name = "RecordStore_RSConfigRegression",
		scope = "global",
		key_prefix = "Player_",
		default_data = default_data,
		options = options,
	}
end

do
	assert(type(shipped_config) == "table", "packaged RSConfig did not return a table")
	assert(shipped_config.store_name == "PlayerData_Test1", "packaged RSConfig store name changed")
	assert(shipped_config.scope == "global", "packaged RSConfig scope changed")
	assert(shipped_config.key_prefix == "Player_", "packaged RSConfig key prefix changed")
	assert(shipped_config.options.schema_version == 1, "packaged RSConfig schema version changed")
	assert(type(shipped_config.default_data) == "table", "packaged RSConfig defaults are missing")
	local configured_data_value: unknown = shipped_config.default_data
	assert(type(configured_data_value) == "table", "packaged RSConfig defaults are not an object")
	local configured_data = configured_data_value :: JsonObject
	assert(configured_data.kills == 0, "packaged RSConfig kills default changed")
	assert(configured_data.equipped == "Default", "packaged RSConfig equipped default changed")
	assert(configured_data.admin == false, "packaged RSConfig admin default changed")

	local store_name_mutable = pcall(function()
		shipped_config.store_name = "MutatedStore"
	end)
	local defaults_mutable = pcall(function()
		configured_data.kills = 100
	end)
	local options_mutable = pcall(function()
		shipped_config.options.autosave_interval = 1
	end)
	assert(not store_name_mutable, "packaged RSConfig top-level table must be frozen")
	assert(not defaults_mutable, "packaged RSConfig default_data must be frozen")
	assert(not options_mutable, "packaged RSConfig options must be frozen")

	local record = RecordStore.Mock.new(shipped_config, shipped_profile_id)
	local shipped_key = "Player_" .. shipped_profile_id
	assert(record:GetKey() == shipped_key, "packaged RSConfig key prefix was not applied")
	local opened, open_message = record:Open()
	assert(opened == "created", tostring(open_message))
	local data = record:Get()
	assert(type(data) == "table", "packaged RSConfig did not initialize profile data")
	local actual_value: unknown = data
	assert(type(actual_value) == "table", "packaged RSConfig data is not an object")
	local actual = actual_value :: JsonObject
	assert(actual.kills == 0 and actual.equipped == "Default" and actual.admin == false,
		"packaged RSConfig defaults were not applied to the profile")
	assert(record:Close() == "closed", "packaged RSConfig record did not close")
	local raw = RecordStore.Mock.get_record_raw("PlayerData_Test1", "global", shipped_key)
	assert(type(raw) == "table", "packaged RSConfig did not write to its configured store/key")
end

do
	local config = make_config()
	local override_metadata: RecordStore.Metadata = {
		source = "profile-override",
	}
	local overrides: RecordStore.ProfileOverrides = {
		user_ids = { 42 },
		metadata = override_metadata,
	}
	local record = RecordStore.Mock.new(config, configured_profile_id, overrides)
	local configured_key = "Player_" .. configured_profile_id

	assert(record:GetKey() == configured_key, "config constructor did not apply the key prefix exactly once")
	local config_default_data_value: unknown = config.default_data
	assert(type(config_default_data_value) == "table", "config default data must be an object")
	local config_default_data = config_default_data_value :: JsonObject
	config_default_data.coins = 999
	local config_settings_value: unknown = config_default_data.settings
	assert(type(config_settings_value) == "table", "config settings default is missing")
	local config_settings = config_settings_value :: JsonObject
	config_settings.music = false

	local opened, open_message = record:Open()
	assert(opened == "created", open_message)
	local data = record:Get()
	assert(type(data) == "table", "config default data was not initialized")
	local data_value: unknown = data
	assert(type(data_value) == "table", "config default data has a non-object profile root")
	local data_object = data_value :: JsonObject
	assert(data_object.coins == 10, "config default data was not detached at construction")
	local settings_value: unknown = data_object.settings
	assert(type(settings_value) == "table", "nested config default data was not initialized")
	local settings = settings_value :: JsonObject
	assert(settings.music == true, "nested config default data retained a caller-owned reference")

	assert(record:GetUserIds()[1] == 42, "profile UserIds override was not applied")
	assert(record:GetMetadata().source == "profile-override", "profile metadata override was not applied")
	assert(record:Save() == "saved", "config-created record did not save")
	assert(record:Close() == "closed", "config-created record did not close")

	local second_record = RecordStore.Mock.new(config, second_profile_id)
	assert(second_record:GetKey() == "Player_" .. second_profile_id, "shared config snapshot changed the second profile key")
	local second_opened, second_open_message = second_record:Open()
	assert(second_opened == "created", tostring(second_open_message))
	local second_data = second_record:Get()
	assert(type(second_data) == "table", "second config-backed profile has no data")
	local second_data_value: unknown = second_data
	assert(type(second_data_value) == "table", "second profile data has a non-object root")
	local second_object = second_data_value :: JsonObject
	assert(second_object.coins == 10, "shared config snapshot observed a later source-table mutation")
	local second_settings_value: unknown = second_object.settings
	assert(type(second_settings_value) == "table", "second config-backed profile lost nested defaults")
	local second_settings = second_settings_value :: JsonObject
	assert(second_settings.music == true, "shared nested default data was mutated by another profile")
	assert(second_record:Close() == "closed", "second config-backed record did not close")

	local raw = RecordStore.Mock.get_record_raw("RecordStore_RSConfigRegression", "global", configured_key)
	assert(type(raw) == "table", "config-created record was not stored under the prefixed key")
	local envelope = raw :: { [string]: unknown }
	assert(envelope.schema_version == 2, "Options schema_version was not persisted")
	local raw_data = envelope.data
	assert(type(raw_data) == "table", "config-created envelope omitted its data")
	local raw_data_object = raw_data :: { [string]: unknown }
	assert(raw_data_object.coins == 10, "saved config default data changed")
end

do
	local config = make_config()
	local record = RecordStore.Mock.new(config, explicit_profile_id)
	local explicit_default = {
		coins = 99,
	}
	local opened, open_message = record:Open(explicit_default, false)
	assert(opened == "created", open_message)
	local data = record:Get()
	assert(type(data) == "table", "explicit Open default data was not initialized")
	local explicit_data_value: unknown = data
	local explicit_data = explicit_data_value :: JsonObject
	assert(explicit_data.coins == 99, "config default overrode an explicit Open default")
	assert(record:Close() == "closed", "explicit-default record did not close")
end

do
	local legacy = RecordStore.Mock.new(
		"RecordStore_RSConfigRegression_Legacy",
		"global",
		legacy_profile_key,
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
	assert(legacy:GetKey() == legacy_profile_key, "legacy constructor changed the physical key")
	local data_value: unknown = legacy:Get()
	assert(type(data_value) == "table", "legacy constructor returned a non-object profile")
	local data = data_value :: JsonObject
	assert(data.coins == 3, "legacy constructor changed its Open behavior")
	assert(legacy:Close() == "closed", "legacy constructor record did not close")
end

do
	local config = make_config()
	local invalid_config = table.clone(config)
	invalid_config.key_prefix = string.rep("x", 49)
	local accepted, error_message = pcall(function()
		RecordStore.Mock.new(invalid_config, configured_profile_id)
	end)
	assert(not accepted, "config constructor accepted a prefixed key over the DataStore key limit")
	assert(
		string.find(tostring(error_message), "key_prefix plus profile_id must not exceed 50 bytes", 1, true) ~= nil,
		"config constructor must reject an oversized composed key before concatenation"
	)
end

do
	local config = make_config()
	local invalid_config = table.clone(config)
	local invalid_options = table.clone(config.options)
	invalid_options.schema_version = 1.5
	invalid_config.options = invalid_options
	local accepted = pcall(function()
		RecordStore.Mock.new(invalid_config, run_id .. "D")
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
		RecordStore.Mock.new(invalid_config, run_id .. "E")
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

print("[RecordStore] RSConfig constructor regression passed")
