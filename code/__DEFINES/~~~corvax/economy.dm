// Pawnshop payout: cost * clamp(BASE + PER_SUCCESS * successes, MIN, MAX) * demand
/// Share of the cost paid on zero successes, before the floor is applied
#define SALE_MULT_BASE 0.4
/// Share of the cost each success adds
#define SALE_MULT_PER_SUCCESS 0.15
/// Lowest share of the cost paid, failures and botches included
#define SALE_MULT_MIN 0.25
/// Highest share of the cost paid, so nothing sells above its cost
#define SALE_MULT_MAX 1

/// Demand below this makes the appraisal and the pawnbroker say the market is full
#define SALE_DEMAND_LOW 0.5
/// Demand below this makes the appraisal say the item sells worse than usual
#define SALE_DEMAND_REDUCED 0.9

// Postal pays at most about 6000 an hour: one letter per POSTAL_LETTER_COOLDOWN
/// Cash a letter machine pays for a delivered letter
#define POSTAL_DELIVERY_REWARD 300
/// How often one person may take a letter, so picking through letters for a near addressee does not pay
#define POSTAL_LETTER_COOLDOWN (3 MINUTES)

/// Share of every slot machine prize paid out: at full prizes a spin returned about twice its price, at 0.4 the house keeps about 15%
#define SLOT_PRIZE_MULT 0.4

#define COMSIG_PHONE_CONTACTS_INITIALIZED "phone_contacts_initialized"
