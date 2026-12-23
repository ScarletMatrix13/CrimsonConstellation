/datum/movespeed_modifier/daimonion_curse
	multiplicative_slowdown = 0.4

/datum/status_effect/condemnation
	abstract_type = /datum/status_effect/condemnation
	id = "daimonion_condemnation"
	status_type = STATUS_EFFECT_UNIQUE
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = /atom/movable/screen/alert/status_effect/daimonion_condemnation
	var/name = "Осуждение"
	var/effect_description
	var/genrequired = 13
	var/bloodcost = 1

/datum/status_effect/condemnation/on_apply()
	. = ..()
	to_chat(owner, span_userdanger("На вас наложено Осуждение «[name]»: [effect_description]."))

/datum/status_effect/condemnation/lying_weakness
	name = "Язык без лжи"
	effect_description = "голоса из бездны"
	genrequired = 13
	bloodcost = 1

/datum/status_effect/condemnation/lying_weakness/on_apply()
	. = ..()
	if(ishuman(owner))
		var/mob/living/carbon/human/human_owner = owner
		human_owner.gain_trauma(/datum/brain_trauma/mild/mind_echo, TRAUMA_RESILIENCE_ABSOLUTE)

/datum/status_effect/condemnation/physical_weakness
	name = "Младенческая сила"
	effect_description = "утрата сил крови"
	genrequired = 12
	bloodcost = 2

/datum/status_effect/condemnation/physical_weakness/on_apply()
	. = ..()
	owner.st_add_stat_mod(STAT_STRENGTH, -1, "physical_weakness")
	var/mob/living/carbon/human/vampire = owner
	for (var/datum/action/cooldown/blood_power/blood_power in vampire.actions)
		blood_power.Remove(vampire)

/datum/status_effect/condemnation/mental_weakness
	name = "Жатва разума"
	effect_description = "слабоволие"
	genrequired = 11
	bloodcost = 3

/datum/status_effect/condemnation/mental_weakness/on_apply()
	. = ..()
	owner.st_add_stat_mod(STAT_CHARISMA, -1, "mental_weakness")
	owner.st_add_stat_mod(STAT_TEMPORARY_WILLPOWER, -1, "mental_weakness")

/datum/status_effect/condemnation/offspring_weakness
	name = "Бесплодная витэ"
	effect_description = "запечатанное витэ"
	genrequired = 10
	bloodcost = 4

/datum/status_effect/condemnation/offspring_weakness/on_apply()
	. = ..()
	var/mob/living/carbon/human/vampire = owner
	for (var/datum/action/cooldown/mob_cooldown/give_vitae/give_vitae in vampire.actions)
		give_vitae.Remove(vampire)

/datum/status_effect/condemnation/success_weakness
	name = "Печать рока"
	effect_description = "ходьба затруднена"
	genrequired = 10
	bloodcost = 5

/datum/status_effect/condemnation/success_weakness/on_apply()
	. = ..()
	owner.add_movespeed_modifier(/datum/movespeed_modifier/daimonion_curse)

/atom/movable/screen/alert/status_effect/daimonion_condemnation
	name = "Осуждение"
	desc = "На вас навсегда наложено Осуждение."
	icon_state = "crucible"
