--!strict

return table.freeze({
	store_name = "PlayerData_Test1",
	scope = "global",
	key_prefix = "Player_",

	default_data = table.freeze({
		kills = 0,
		equipped = "Default",
		admin = false,
	}),

	options = table.freeze({
		schema_version = 1,
		autosave_interval = 90,
		max_dirty_age_seconds = 180,
		lease_recovery_enabled = false,
		messaging_enabled = true,
		takeover_enabled = true,
		lease_duration = 180,
		lease_renewal = 60,
		retry_attempts = 5,
		operation_deadline = 20,
		shutdown_deadline = 25,
		shutdown_attempts = 2,
		budget_wait = 2,
	}),
})
