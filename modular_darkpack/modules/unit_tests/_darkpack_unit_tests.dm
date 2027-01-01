#if defined(UNIT_TESTS) || defined(SPACEMAN_DMM)

/// Asserts that a condition is true
/// If the condition is not true, fails the test
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]", __FILE__, __LINE__) }

/// Asserts that the two parameters passed are equal, fails otherwise
/// Optionally allows an additional message in the case of a failure
#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]", __FILE__, __LINE__); \
	} \
} while (FALSE)

/// Asserts that the two parameters passed are not equal, fails otherwise
/// Optionally allows an additional message in the case of a failure
#define TEST_ASSERT_NOTEQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs == rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to not be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]", __FILE__, __LINE__); \
	} \
} while (FALSE)

// BEGIN_INCLUDE
#include "admin_editor_discipline_levels.dm"
#include "apply_all_clans.dm"
#include "apply_all_splats.dm"
#include "daimonion.dm"
#include "discipline_preferences.dm"
#include "discipline_teaching.dm"
#include "generation_rules.dm"
#include "map_startup.dm"
#include "necromancy.dm"
#include "atmos_neighbors.dm"
#include "auspex_aura_hud.dm"
#include "discipline_targeting_without_client.dm"
#include "kindred_frenzy.dm"
#include "maptest_no_parallax_levels_hide_space.dm"
#include "midnight_rollover.dm"
#include "npc_detour.dm"
#include "npc_landmark_turfs.dm"
#include "npc_unseen_arrival.dm"
#include "presence_effect_lifetime.dm"
#include "presence_entrancement_alert.dm"
#include "ru_names_shared.dm"
#include "sale_below_cargo_price.dm"
#include "sale_below_shop_price.dm"
#include "shared_turf_air.dm"
#include "shared_turf_air_breathing.dm"
#include "snow_cover.dm"
#include "umbra_void.dm"
#include "unallocated_transfer_points.dm"
#include "vampire_generation_empty_slot.dm"
#include "vitae_feeding.dm"
#include "xp_desktop.dm"
// END_INCLUDE

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
#undef TEST_ASSERT_NOTEQUAL
//#undef TEST_FOCUS - This define is used by vscode unit test extension to pick specific unit tests to run and appended later so needs to be used out of scope here
#endif
