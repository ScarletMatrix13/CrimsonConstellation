// Flags for discipline teaching darkpack_config.txt
/// Common disciplines are unrestricted. Rare ones require a native Kindred teacher and a Kindred student.
#define DISCIPLINE_TEACHING_FULL 0
/// Legacy setting, same native clan rule as mode 0.
#define DISCIPLINE_TEACHING_RARES_DISABLED 1
/// Discipline teaching allowed, but you can only teach disciplines inherent to your clan (A Gangrel can teach Protean, but not Thaumaturgy)
#define DISCIPLINE_TEACHING_IN_CLANS_ONLY 2
// Discipline teaching completely disabled
#define DISCIPLINE_TEACHING_DISABLED 3


// Flags for extend night voting darkpack_config.txt
/// Extend Night votes are called by players
#define EXTEND_NIGHT_PLAYER 0
/// Extend Night votes are called by players and may NOT be called before the first sunrise warning
#define EXTEND_NIGHT_PLAYER_TIMELOCKED 1
/// Extend Night votes are called based on City Time
#define EXTEND_NIGHT_TIME 2
/// Extend Night votes are not called
#define EXTEND_NIGHT_DISABLED 3

