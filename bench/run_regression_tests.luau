--!strict
-- Runs RecordStore regressions and syntax-checks the PlayerData modules under Lune.
-- Usage (from the repository root): lune run bench/run_regression_tests.luau; high-range adapter suites run as separate CodSpeed entries.

type ModuleTable = { [string]: unknown }
type LuneRequire = (string) -> unknown
type LuneLoad = (string, { debugName: string }) -> (() -> unknown)
type IntegerInfinityApi = {
	normalize: (number, "nearest") -> number,
}
type CodeNumWide = {
	_codeNum: "wide",
	m: number,
	e: number,
	expSign: number,
	expLength: number,
}
type CodeNumPrecise = {
	_codeNum: "precise",
}
type CodeNumValue = number | CodeNumWide | CodeNumPrecise
type CodeNumApi = {
	fromScientific: (number, number | string) -> CodeNumValue,
	toNumber: (CodeNumValue) -> number,
}
type FormatterOptions = {
	decimals: number?,
	trim_trailing_zeros: boolean?,
}
type CodeNumFormatterApi = {
	format: (CodeNumValue, FormatterOptions?) -> string,
}
type CodeNumShimApi = {
	load_codenum: () -> (CodeNumApi, CodeNumFormatterApi),
}
type RecordStoreShimApi = {
	run_script: (string) -> (),
	close: () -> (),
}

local require_value: unknown = require
assert(type(require_value) == "function", "Lune require is unavailable")
local lune_require = require_value :: LuneRequire

local function require_table(value: unknown, module_name: string): ModuleTable
	if type(value) ~= "table" then
		error(module_name .. " did not return a module table", 2)
	end
	return value :: ModuleTable
end

local fs = require_table(lune_require("@lune/fs"), "@lune/fs")
local luau = require_table(lune_require("@lune/luau"), "@lune/luau")
local shim_module = require_table(lune_require("./RobloxShim"), "./RobloxShim")

local read_file_value = fs.readFile
assert(type(read_file_value) == "function", "@lune/fs.readFile is unavailable")
local read_file = read_file_value :: (string) -> string

local load_value = luau.load
assert(type(load_value) == "function", "@lune/luau.load is unavailable")
local load = load_value :: LuneLoad

local run_script_value = shim_module.run_script
assert(type(run_script_value) == "function", "RobloxShim.run_script is unavailable")
local run_script = run_script_value :: (string) -> ()

local close_value = shim_module.close
assert(type(close_value) == "function", "RobloxShim.close is unavailable")
local close_shim = close_value :: () -> ()

local function load_chunk(path: string, debug_name: string): () -> unknown
	local chunk = load(read_file(path), { debugName = debug_name })
	if type(chunk) ~= "function" then
		error(("failed to compile %s"):format(path), 2)
	end
	return chunk
end

for _, path in {
	"src/PlayerDataInitializer/RecordStore.luau",
	"src/PlayerDataInitializer/RecordStoreServices.luau",
	"bench/run_transient_messaging_regression.luau",
	"bench/run_durable_streams_regression.luau",
	"src/PlayerDataInitializer/RecordStoreMaintenanceDataStoreAdapter.luau",
	"bench/run_scheduler_bugfix_regression.luau",
	"bench/scheduler_backlog_scaling.bench.luau",
	"src/PlayerDataInitializer/PurchaseReceiptProcessor.luau",
	"src/PlayerDataInitializer/PurchaseDataStoreAuthority.luau",
	"src/PlayerDataInitializer/PurchaseAuthorityMigrationRunner.luau",
	"tests/PurchaseDataStoreAuthorityRegression.server.luau",
	"tests/PurchaseAuthorityMigrationRunnerRegression.server.luau",
	"tests/RecordStore_QuarantineFenceRegression.server.luau",
	"src/PlayerDataInitializer/RecordStoreOutboxMailboxAdapter.luau",
	"src/PlayerDataInitializer/RecordStoreOutboxConsumerAdapter.luau",
	"tests/RecordStore_OutboxConsumerAdapterRegression.server.luau",
	"src/PlayerDataInitializer/RecordStoreV2.luau",
	"bench/run_v2_services_regression.luau",
	"src/PlayerDataInitializer/RecordStoreV2Acceleration.luau",
	"src/PlayerDataInitializer/RecordStoreMailboxV2Migration.luau",
	"src/PlayerDataInitializer/RecordStoreMailboxV2MigrationAdapter.luau",
	"bench/run_mailbox_v2_migration_regression.luau",
	"src/PlayerDataInitializer/PlayerDataErasure.luau",
	"src/PlayerDataInitializer/RecordStoreMaintenanceRunner.luau",
	"src/PlayerDataInitializer/RecordStoreMaintenanceRobloxAdapter.luau",
	"tests/RecordStoreMaintenanceRobloxAdapterRegression.server.luau",
	"bench/DeterministicCrashSimulator.luau",
	"bench/run_erasure_regression.luau",
	"bench/run_crash_simulator_regression.luau",
	"bench/run_acceleration_regression.luau",
	"bench/run_offline_maintenance_runner_regression.luau",
	"tests/RecordStoreV2NonSaveServicesRegression.server.luau",
	"tests/RecordStore_OutboxMailboxAdapterRegression.server.luau",
	"src/PlayerDataInitializer/PlayerDataCore.luau",
	"src/PlayerDataInitializer/IntegerInfinityValue.luau",
	"src/CodeNum/init.luau",
	"src/PlayerDataInitializer/CodeNumFormatter.luau",
	"src/PlayerDataInitializer/CodeNumValue.luau",
	"bench/codenum_shim.luau",
	"tests/CodeNumValueRegression.server.luau",
	"tests/CodeNumFormattingRegression.server.luau",
	"bench/run_codenum_regression_tests.luau",
	"bench/run_codenumvalue_regression_tests.luau",
	"bench/codenum.bench.luau",
	"bench/codenumvalue.bench.luau",
	"src/PlayerDataInitializer/init.server.luau",
	"src/PlayerDataInitializer/PlayerData.luau",
	"tests/PlayerDataSetRegression.server.luau",
	"tests/IntegerInfinityValueRegression.server.luau",
	"tests/RecordStore_EventQueueRegression.server.luau",
	"tests/RecordStore_UpdateValidationRegression.server.luau",
	"tests/RecordStore_RSConfigRegression.server.luau",
	"tests/RecordStore_V3SidecarPreservationRegression.server.luau",
	"bench/reconcile_pipeline.bench.luau",
	"tests/RecordStore_PatchRegression.server.luau",
	"tests/RecordStore_TransactionMutationReconciliationRegression.server.luau",
	"tests/PurchaseReceiptProcessorRegression.server.luau",
	"bench/playerdata_set_harness.luau",
	"bench/playerdata_set_paths.bench.luau",
	"bench/playerdata_startup_common.luau",
	"bench/playerdata_startup_eager.bench.luau",
	"bench/playerdata_startup_lazy.bench.luau",
} do
	load_chunk(path, path)
end

-- Exercise the same normalizer used by PlayerDataCore, without relying on
-- Roblox Instance behavior. The separate Studio Script covers NumberValue.
local integer_infinity_chunk = load_chunk(
	"src/PlayerDataInitializer/IntegerInfinityValue.luau",
	"IntegerInfinityValue"
)
local integer_infinity_value: unknown = integer_infinity_chunk()
local IntegerInfinityValue = require_table(integer_infinity_value, "IntegerInfinityValue")
local normalize_value = IntegerInfinityValue.normalize
assert(type(normalize_value) == "function", "IntegerInfinityValue.normalize is unavailable")
local normalize = normalize_value :: (number, "nearest") -> number
assert(normalize(math.huge, "nearest") == math.huge, "positive infinity normalization failed")
assert(normalize(-math.huge, "nearest") == -math.huge, "negative infinity normalization failed")
assert(math.isnan(normalize(0 / 0, "nearest")), "NaN was normalized to a finite number")
assert(normalize(17.4, "nearest") == 17, "finite rounding changed")
assert(normalize(-17.6, "nearest") == -18, "negative finite rounding changed")

local codenum_shim = require_table(lune_require("./codenum_shim"), "./codenum_shim") :: CodeNumShimApi
local CodeNum, CodeNumFormatter = codenum_shim.load_codenum()
assert(CodeNumFormatter.format(999) == "999")
assert(CodeNumFormatter.format(1000) == "1K")
assert(CodeNumFormatter.format(1250) == "1.25K")
assert(CodeNumFormatter.format(999_999) == "1M")
assert(CodeNumFormatter.format(1_000_000_000_000) == "1T")
assert(CodeNumFormatter.format(-1_500_000_000) == "-1.5B")
assert(CodeNumFormatter.format(math.huge) == "Infinity")
assert(CodeNumFormatter.format(-math.huge) == "-Infinity")
assert(CodeNumFormatter.format(0 / 0) == "NaN")
assert(CodeNumFormatter.format(1_200_000, { decimals = 3, trim_trailing_zeros = false }) == "1.200M")
assert(CodeNumFormatter.format(1_200_000, { decimals = 3 }) == "1.2M")
local high_range = CodeNum.fromScientific(1.25, "1000")
assert(CodeNum.toNumber(high_range) == math.huge)
assert(CodeNumFormatter.format(high_range) == "1.25e1000")

run_script("bench/run_services_regression.luau")
run_script("bench/run_durable_streams_regression.luau")
run_script("bench/run_transient_messaging_regression.luau")
run_script("bench/run_outbox_adapter_unit_regression.luau")
run_script("tests/RecordStore_OpenCorrupt_CompatibilityRegression.server.luau")
run_script("tests/RecordStore_EventQueueRegression.server.luau")
run_script("tests/RecordStore_TransactionMutationReconciliationRegression.server.luau")
run_script("tests/RecordStore_UpdateValidationRegression.server.luau")
run_script("tests/RecordStore_RSConfigRegression.server.luau")
run_script("tests/RecordStore_V3SidecarPreservationRegression.server.luau")
run_script("tests/RecordStore_PatchRegression.server.luau")
run_script("bench/run_v2_services_regression.luau")
run_script("tests/RecordStore_NonFiniteNumbersRegression.server.luau")
run_script("tests/RecordStore_LegacyPayloadRegression.server.luau")
run_script("tests/RecordStore_UnknownSaveRecoveryRegression.server.luau")
run_script("tests/PurchaseReceiptProcessorRegression.server.luau")
run_script("tests/PurchaseDataStoreAuthorityRegression.server.luau")
run_script("tests/PurchaseAuthorityMigrationRunnerRegression.server.luau")
run_script("tests/RecordStore_QuarantineFenceRegression.server.luau")
run_script("tests/RecordStore_OutboxMailboxAdapterRegression.server.luau")
run_script("tests/RecordStore_OutboxConsumerAdapterRegression.server.luau")
run_script("tests/RecordStoreV2NonSaveServicesRegression.server.luau")
run_script("bench/run_mailbox_v2_migration_regression.luau")
run_script("bench/run_scheduler_bugfix_regression.luau")
run_script("tests/RecordStore_NonSaveRoadmapRegression.server.luau")
run_script("bench/run_erasure_regression.luau")
run_script("bench/run_crash_simulator_regression.luau")
run_script("bench/run_acceleration_regression.luau")
run_script("tests/RecordStoreMaintenanceRobloxAdapterRegression.server.luau")
close_shim()
