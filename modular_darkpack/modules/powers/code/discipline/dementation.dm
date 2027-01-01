/datum/discipline/dementation
	name = "Помешательство"
	desc = {"На мгновение сводит с ума всех людей поблизости и лишает их способности защищаться.
● Страсть: Обаяние + Эмпатия
●● Наваждение: Манипуляция + Хитрость
●●● Око хаоса: Восприятие + Оккультизм
●●●● Голос безумия: Манипуляция + Эмпатия
●●●●● Помрачение рассудка: Манипуляция + Запугивание"}
	id = DISCIPLINE_DEMENTATION
	icon_state = "dementation"
	clan_restricted = TRUE
	power_type = /datum/discipline_power/dementation
	signature_clan = VAMPIRE_CLAN_MALKAVIAN

/datum/discipline/dementation/post_gain(post_gain_applied)
	. = ..()
	if(!post_gain_applied)
		owner.add_quirk(/datum/quirk/darkpack/derangement)

/datum/discipline/dementation/post_loss()
	owner.remove_quirk(/datum/quirk/darkpack/derangement)
	return ..()

/datum/discipline_power/dementation
	name = "Dementation power name"
	desc = "Dementation power description"

	activate_sound = 'modular_darkpack/modules/deprecated/sounds/insanity.ogg'

/datum/discipline_power/dementation/proc/remove_dementation_overlay(mob/living/carbon/human/target)
	target.remove_overlay(POWERS_LAYER)

/*
From V20:
Passion
The vampire stirs his victim’s emotions, either
heightening them to a fevered pitch or blunting them
until the target is completely desensitized. The Cain-
ite may not choose which emotion is affected; she may
only amplify or dull emotions already present in the
target. In this way, a vampire can inflame mild irrita-
tion into quivering rage or atrophy true love into ca-
sual interest.

System: The character talks to their victim, and
the vampire’s player rolls Charisma + Empathy (dif-
ficulty equals the victim’s Humanity or Path rating).
The number of successes determines the duration of
the altered state of feeling. Effects of this power might
include one- or two-point additions or subtractions
to difficulties of frenzy rolls, Virtue rolls, rolls to resist
Presence powers, etc
*/
/datum/discipline_power/dementation/passion
	name = "Страсть"
	desc = "Всколыхните самые глубины чужой души и играйте рассудком жертвы. Оглушает цель."
	level = 1
	check_flags = DISC_CHECK_CAPABLE | DISC_CHECK_SPEAK
	target_type = TARGET_HUMAN
	range = 7
	multi_activate = TRUE
	cooldown_length = 2 TURNS
	duration_length = 1 TURNS
	vitae_cost = 1
	aggravating = TRUE
	hostile = TRUE
	var/dementation_phrase //will be filled when activated via tgui_input_text

/datum/discipline_power/dementation/passion/pre_activation_checks(mob/living/carbon/human/target)
	//var/theirpower = target.st_get_stat(STAT_MORALITY)
	var/mypower = SSroll.storyteller_roll_datum(owner, applic_stats = list(STAT_CHARISMA, STAT_EMPATHY))
	log_combat(owner, target, "rolled Dementation 'Passion' on", addition = "([mypower == ROLL_SUCCESS ? "success" : "failed, resisted"])") // CORVAX EDIT ADD
	switch(mypower)
		if(ROLL_FAILURE, ROLL_BOTCH)
			to_chat(owner, span_warning("Разум [target.declent_ru(GENITIVE)] слишком силён, на него не повлиять!"))
			return FALSE
		if(ROLL_SUCCESS)
			dementation_phrase = tgui_input_text(owner, "Что вы скажете [target.declent_ru(DATIVE)], чтобы всколыхнуть [target.ru_p_them()] чувства?")
			if(!dementation_phrase)
				to_chat(owner, span_warning("Чтобы повлиять на чувства цели, нужно что-то ей сказать."))
				return FALSE
			return TRUE

/datum/discipline_power/dementation/passion/activate(mob/living/carbon/human/target)
	. = ..()
	target.remove_overlay(POWERS_LAYER)
	var/mutable_appearance/dementation_overlay = mutable_appearance('modular_darkpack/modules/powers/icons/dementation.dmi', "dementation", -POWERS_LAYER)
	dementation_overlay.pixel_z = 1
	target.overlays_standing[POWERS_LAYER] = dementation_overlay
	target.apply_overlay(POWERS_LAYER)
	log_combat(owner, target, "stunned with an emotional fit", addition = "with Dementation 'Passion', phrase: [dementation_phrase]") // CORVAX EDIT ADD
	target.Stun(duration_length)
	target.emote(pick("laugh","scream","cry")) // pick a random emotion for them to experience
	var/attack_text = spooky_font_replace(dementation_phrase) // malk-ify what the attacker said
	owner.say(attack_text, spans = list("bold", "singing")) // the malk speech uses bold and singing spans
	// TODO: when the derangement port is merged, update the sound paths here
	//owner.playsound_local(get_turf(H), pick('sound/items/SitcomLaugh1.ogg', 'sound/items/SitcomLaugh2.ogg', 'sound/items/SitcomLaugh3.ogg'), 100, FALSE)
	if(target.body_position == STANDING_UP)
		target.toggle_resting()

/datum/discipline_power/dementation/passion/deactivate(mob/living/carbon/human/target)
	. = ..()
	target.remove_overlay(POWERS_LAYER)


/*
From V20:
The Haunting
The vampire manipulates the sensory centers of their
victim’s brain, flooding the victim’s senses with visions,
sounds, scents, or feelings that aren’t really there. The
images, regardless of the sense to which they appeal,
are only fleeting “glimpses,” barely perceptible to the
victim. The vampire using Dementation cannot con-
trol what the victim perceives, but may choose which
sense is affected.

The “haunting” effects occur mainly when the vic-
tim is alone, and mostly at night. They may take the
form of the subject’s repressed fears, guilty memories,
or anything else that the Storyteller finds dramatically
appropriate. The effects are never pleasant or unobtru-
sive, however. The Storyteller should let her imagina-
tion run wild when describing these sensory impres-
sions; the victim may well feel as if she is going mad, or
as if the world is.

System: After the vampire speaks to the victim, the
player spends a blood point and rolls Manipulation +
Subterfuge (difficulty of his victim’s Perception + Self-
Control/Instinct). The number of successes determines
the length of the sensory “visitations.” The precise ef-
fects are up to the Storyteller, though particularly ee-
rie or harrowing apparitions can certainly reduce dice
pools for a turn or two after the manifestation.
*/
/datum/discipline_power/dementation/the_haunting
	name = "Наваждение"
	desc = "Подчините себе чувства цели, и ей начнёт мерещиться то, чего нет."
	level = 2
	check_flags = DISC_CHECK_CAPABLE | DISC_CHECK_SPEAK
	target_type = TARGET_HUMAN
	range = 7
	multi_activate = TRUE
	vitae_cost = 1
	cooldown_length = 3 TURNS
	duration_length = 2 TURNS //this determines how long the visual affected overlay will be applied to their mob sprite, not the hallucination duration
	aggravating = TRUE
	hostile = TRUE
	var/mypower
	var/dementation_phrase

/datum/discipline_power/dementation/the_haunting/pre_activation_checks(mob/living/carbon/human/target)
	var/resistence_stat = target.st_get_stat(STAT_SELF_CONTROL)
	if(get_kindred_splat(target))
		resistence_stat = target.st_get_stat(owner.is_enlightenment() ? STAT_CONVICTION : STAT_SELF_CONTROL)
	if(HAS_TRAIT(target, TRAIT_IRON_WILL))
		resistence_stat += 3
	var/theirpower = target.st_get_stat(STAT_PERCEPTION) + resistence_stat
	mypower = SSroll.storyteller_roll_datum(owner, difficulty = theirpower, applic_stats = list(STAT_MANIPULATION, STAT_SUBTERFUGE), numerical = TRUE)
	log_combat(owner, target, "rolled Dementation 'The Haunting' on", addition = "([mypower] successes vs difficulty [theirpower][mypower <= 0 ? ", resisted" : ""])") // CORVAX EDIT ADD
	if(mypower <= 0)
		to_chat(owner, span_warning("Разум [target.declent_ru(GENITIVE)] слишком силён, на него не повлиять!"))
		return FALSE
	dementation_phrase = tgui_input_text(owner, "Что вы скажете [target.declent_ru(DATIVE)], чтобы наслать наваждение?")
	if(!dementation_phrase)
		to_chat(owner, span_warning("Чтобы наслать наваждение, нужно что-то сказать цели."))
		return FALSE
	return TRUE

/datum/discipline_power/dementation/the_haunting/activate(mob/living/carbon/human/target)
	. = ..()
	target.remove_overlay(POWERS_LAYER)
	var/mutable_appearance/dementation_overlay = mutable_appearance('modular_darkpack/modules/powers/icons/dementation.dmi', "dementation", -POWERS_LAYER)
	dementation_overlay.pixel_z = 1
	target.overlays_standing[POWERS_LAYER] = dementation_overlay
	target.apply_overlay(POWERS_LAYER)
	log_combat(owner, target, "haunted with delusions", addition = "with Dementation 'The Haunting' ([mypower] successes), phrase: [dementation_phrase]") // CORVAX EDIT ADD
	target.cause_hallucination( \
			get_random_valid_hallucination_subtype(/datum/hallucination/delusion/preset), \
			"the haunting", \
			duration = 1 TURNS + (mypower SECONDS), \
			affects_us = FALSE, \
			affects_others = TRUE, \
			skip_nearby = FALSE, \
		)
	var/attack_text = spooky_font_replace(dementation_phrase)
	owner.say(attack_text, spans = list("bold", "singing"))

/datum/discipline_power/dementation/the_haunting/deactivate(mob/living/carbon/human/target)
	. = ..()
	target.remove_overlay(POWERS_LAYER)

/*
From V20:
Eyes of Chaos
This peculiar power allows the vampire to take ad-
vantage of the fleeting clarity hidden in insanity. She
may scrutinize the “patterns” of a person’s soul, the
convolutions of a vampire’s inner nature, or even ran-
dom events in nature itself. The Kindred with this
power can discern the most well-hidden psychoses, or
gain insight into a person’s true self. Malkavians with
this power often have (or claim to have) knowledge of
the moves and countermoves of the great Jyhad, or the
patterns of fate.

System: This power allows a vampire to determine a
person’s true Nature, among other things. The vampire
concentrates for a turn, then her player rolls Perception
+ Occult. The difficulty depends on the intricacy of the
pattern. Discerning the Nature of a stranger would be
difficulty 9, a casual acquaintance would be an 8, and
an established ally a 6. The vampire could also read
the message locked in a coded missive (difficulty 7), or
even see the doings of an invisible hand in such events
as the pattern of falling leaves (difficulty 6). Almost
anything might contain some hidden insight, no mat-
ter how trivial or meaningless. The patterns are pres-
ent in most things, but are often so intricate they can
keep a vampire spellbound for hours while she tries to
understand their message.

This is a potent power, subject to adjudication. Sto-
rytellers, this power is an effective way to introduce
plot threads for a chronicle, reveal an overlooked clue,
foreshadow important events, or communicate critical
149VAMPIRE THE MASQUERADE 20th ANNIVERSARY EDITION
information a player seeks. Important to its use, though,
is delivering the information properly. Secrets revealed
via Eyes of Chaos are never simple facts; they’re tanta-
lizing symbols adrift in a sea of madness. Describe the
results of this power in terms of allegory: “The man
before you appears as a crude marionette, with garish
features painted in bright stage makeup, and strings
vanishing up into the night sky.” Avoid stating plainly,
“You learn that this ghoul is the minion of a powerful
Methuselah.”
*/
#define TRAIT_CHAOS_EYE_COOLDOWN "Eyes of Chaos Cooldown"

/datum/discipline_power/dementation/eyes_of_chaos
	name = "Око хаоса"
	desc = "Разглядите скрытые узоры мироздания и узнайте, каковы люди на самом деле."
	level = 3
	check_flags = DISC_CHECK_CAPABLE | DISC_CHECK_SPEAK
	target_type = TARGET_HUMAN | TARGET_SELF
	range = 7
	multi_activate = TRUE
	cooldown_length = 5 TURNS
	duration_length = 1 TURNS
	activate_sound = null // dont play a sound
	vitae_cost = 1
	var/datum/tgui_window/eyes_of_chaos_window

// Filter out Exploitable Text if absent
/datum/discipline_power/dementation/eyes_of_chaos/proc/update_choices(mob/living/carbon/human/target) as /list
	RETURN_TYPE(/list)
	var/datum/record/crew/target_manifest = find_record(target.real_name)
	var/list/choice_options = list("Information")
	choice_options["Information"] = icon('modular_darkpack/modules/powers/icons/dementation.dmi', "eye_brain_icon")
	if (!isnull(target_manifest) && (target_manifest.exploitable_information != EXPLOITABLE_DEFAULT_TEXT) && (target_manifest.exploitable_information != ""))
		choice_options |= list("Secrets")
		choice_options["Secrets"] = icon('modular_darkpack/modules/powers/icons/dementation.dmi', "scroll_icon")
	return choice_options

// Exploitable Text retrieval
/datum/discipline_power/dementation/eyes_of_chaos/proc/secrets_picking(mob/living/carbon/human/target)
	if (isnull(owner.client)) // Stops null errors from firing if client leaves
		return
	var/datum/record/crew/target_manifest = find_record(target.real_name)
	to_chat(owner, span_notice("Вы обшариваете разум [target.declent_ru(GENITIVE)]... [target_manifest.exploitable_information]"))
	playsound(owner, 'sound/items/haunted/ghostitemattack.ogg', 30, vary = TRUE)

// Information option message function
/datum/discipline_power/dementation/eyes_of_chaos/proc/information_picking(message)
	if (isnull(owner.client)) // Stops null errors from firing if client leaves
		return
	playsound(owner, 'sound/items/haunted/ghostitemattack.ogg', 30, vary = TRUE)
	owner.malkavian_voices("[message]", range=4)

// Cooldown between ability usage, individual cooldown per caster
/datum/discipline_power/dementation/eyes_of_chaos/proc/target_cooldown(mob/living/carbon/human/target)
	ADD_TRAIT(target, TRAIT_CHAOS_EYE_COOLDOWN, REF(owner))
	addtimer(TRAIT_CALLBACK_REMOVE(target, TRAIT_CHAOS_EYE_COOLDOWN, REF(owner)), 5 MINUTES)
	if (target != owner)
		to_chat(owner, span_notice("Разум [target.declent_ru(GENITIVE)] начинает перестраиваться; он вновь откроется вам в течение 5 минут."))

// Radial Menu
/datum/discipline_power/dementation/eyes_of_chaos/proc/display_select_menu(mob/living/carbon/human/target)
	var/list/choices = update_choices(target)
	var/chosen_option = show_radial_menu(owner, target, choices, target, radius = 36, tooltips = TRUE)
	if(!chosen_option)
		return FALSE
	if(!do_after(owner, 2 TURNS, interaction_key = disc_interaction_key))
		return FALSE

#define OPTION_IMMORTAL_AGE "Immortal Age"
#define OPTION_BIOLOGICAL_AGE "Biological Age"
#define OPTION_CLAN "Clan"
#define OPTION_TRIBE "Tribe"
#define OPTION_DISCIPLINES "Disciplines"
#define OPTION_BRAIN_TRAUMA "Brain Trauma"
#define OPTION_MORALITY_PATH "Morality Path"
#define OPTION_HUMANITY "Humanity"
#define OPTION_BLOOD_BONDED "Blood Bonded" // Blood Bond or Unbondable
#define OPTION_IS_INFLUENCED "Influenced" // Any power that would control, influence or coerce someone (excluding Dominate)
#define OPTION_IS_DOMINATED "Dominated" // Dominate 4 or 5
#define OPTION_SECOND_PRESENCE "Second Presence" // Split Personality or Imaginary Friend
#define OPTION_DIABLERIE "Diablerie"
#define OPTION_COUNTRY_OF_ORIGIN "Country of Origin"
#define OPTION_WYRM_TAINTED "Wyrm-Taint" // Wyrm-Tainted or Sub-7 Humanity
#define OPTION_WILLPOWER "Permanent Willpower"
#define OPTION_SPLAT "Splat"
#define OPTION_BREED "Breed"
#define OPTION_GENERATION "Vampire Generation"
#define OPTION_EMOTION "Aura Emotion" // Current Emotion
#define OPTION_CHARACTER_NAME "Character Name"
#define OPTION_AUSPICE "Auspice"
#define OPTION_HAS_SIRE "Sire"
#define OPTION_HAS_KILLED "Kill Count"
#define OPTION_FEEDING_SPECIFICATIONS "Feeding Specifications" // Organovore, Eat Food, Anthropic Taste, Thirst of the Ages
#define OPTION_WILL "Will" // Untamable, Iron Will, Weak Willed, Weak to Dominate
#define OPTION_SPIRIT_MARKS "Marks" // Betrayer's Mark, Aura of Confidence, Beacon of the Unholy
#define OPTION_VITAE "Vitae" // Mage Blood, Irresistable Vitae, Vitae Deficient
#define OPTION_RAGE_FRENZY "Rage and Frenzy"
#define OPTION_SEE_GHOSTS "See Ghosts" // Ghost vision or Sixth Sense
#define OPTION_BLOOD_HUNGRY "Hungry for Blood" // If past thirst breakpoint
#define OPTION_SHAPESHIFTING_MODIFIERS "Shapeshifting" // Metamorph or Banned Transformation
#define OPTION_PROMETHEAN_CLAY "Promethean Clay" // Tzimisce Trait
#define OPTION_SANGUINE_INCONGRUITY "Sanguine Incongruity" // Giovanni Trait
#define OPTION_THE_LARGEST_MAW "The Largest Maw" // Nagaraja Trait
#define OPTION_PIERCED_VEIL "Pierced Veil"
#define OPTION_STOMACH "Strong Stomach"
#define OPTION_ENCHANTING_VOICE "Enchanting Voice"
#define OPTION_DERANGEMENT "Derangement"
#define OPTION_GLABRO "Fair Glabro"
#define OPTION_LOGICAL "Coldly Logical"
#define OPTION_ACUTE_SENSES "Acute Senses"
#define OPTION_SEIZURES "Seizures"
#define OPTION_APPEARANCE "Appearances" // Horrific Appearance, Monstrous, Disfigured, Masquerade-Violating Face
#define OPTION_ILLITERATE "Illiterate"
#define OPTION_HEMOPHILIAC "Hemophiliac"
#define OPTION_AMNESIA "Amnesia"
#define OPTION_VENGEFUL "Vengeful"
#define OPTION_NO_REFLECTION "No Reflection"
#define OPTION_MASQUERADE_VICTIM "Victim of the Masquerade"
#define OPTION_DAMNED_GRIP "Grip of the Damned"
#define OPTION_THAUMATURGICALLY_INEPT "Thaumaturgically Inept" // Tremere Trait
#define OPTION_TERRITORIAL "Territorial"
#define OPTION_LIGHT_SENSITIVE "Light Sensitive"
#define OPTION_MUTE "Mute"
#define OPTION_BLIND "Blind"
#define OPTION_DEAF "Deaf"
#define OPTION_DECEPTIVE_AURA "Deceptive Aura"
#define OPTION_PALE_AURA "Pale Aura"
#define OPTION_DEATH_STILLNESS "Stillness of Death" // Gargoyle Trait
#define OPTION_SENSITIVE_HUMANITY "Sensitive Humanity"
#define OPTION_TIME_SENSE "Time Sense"
#define OPTION_VIRTUOSA "Virtuosa" // Melpominee 5
#define OPTION_STAKE_RESISTANCE "Stake Resistance" // Stake Resistance or Stake Immunity
#define OPTION_FANGS "Fangs" // Dulled or Prominent Fangs

	// Add options to the master list if conditions are met. "Information" will draw from "available_options".
	var/list/available_options = list(OPTION_BIOLOGICAL_AGE, OPTION_WILLPOWER, OPTION_SPLAT, OPTION_CHARACTER_NAME)
	var/datum/splat/vampire/kindred/target_kindred = get_kindred_splat(target)

	if (target_kindred) // Vampire
		if (!isnull(target_kindred.sire))
			available_options += list(OPTION_HAS_SIRE)
		available_options += list(OPTION_DISCIPLINES, OPTION_GENERATION, OPTION_MORALITY_PATH, OPTION_HUMANITY, OPTION_CLAN)
	if (get_ghoul_splat(target)) // Ghoul
		available_options += list(OPTION_DISCIPLINES)
	if (get_garou_splat(target)) // Garou
		available_options += list(OPTION_TRIBE, OPTION_BREED, OPTION_AUSPICE)
	if (get_corax_splat(target)) // Corax
		available_options += list(OPTION_BREED)
	if (target.client?.prefs) // If preferences (avoid issues with NPCs)
		available_options += list(OPTION_COUNTRY_OF_ORIGIN)
	if (target.client?.prefs && target_kindred) // (Literally just for Immortal Age)
		available_options += list(OPTION_IMMORTAL_AGE)
	if (HAS_TRAIT(target, TRAIT_POSSIBLE_WYRM) || (target_kindred && target.st_get_stat(STAT_MORALITY) <= 7 && (!HAS_TRAIT(target, TRAIT_HIDDEN_WYRMTAINT))))
		available_options += list(OPTION_WYRM_TAINTED)
	if (length(target.get_traumas()))
		if (target.has_trauma_type(/datum/brain_trauma/severe/split_personality) || target.has_trauma_type(/datum/brain_trauma/special/imaginary_friend))
			available_options += list(OPTION_SECOND_PRESENCE)
		else
			available_options += list(OPTION_BRAIN_TRAUMA)
	if (HAS_TRAIT(target, TRAIT_DIABLERIE))
		available_options += list(OPTION_DIABLERIE)
	if (target.has_status_effect(/datum/status_effect/blood_bond) || HAS_TRAIT(target, TRAIT_UNBONDABLE))
		available_options += list(OPTION_BLOOD_BONDED)
	if (target.current_emotion != initial(target.current_emotion))
		available_options += list(OPTION_EMOTION)
	if (HAS_TRAIT(target, TRAIT_FORCED_EMOTION) || target.has_status_effect(/datum/status_effect/awe) || target.has_status_effect(/datum/status_effect/dread_gaze)) // DARKPACK TODO Presence 3-5 do not have tied status effects currently, cannot nicely check for them until that
		available_options += list(OPTION_IS_INFLUENCED)
	if (target.possessed == TRUE || target.conditioner)
		available_options += list(OPTION_IS_DOMINATED)
	if (target.killed_count > 0)
		available_options += list(OPTION_HAS_KILLED)
	if (HAS_TRAIT(target, TRAIT_ORGANOVORE) || HAS_TRAIT(target, TRAIT_ANTHROPIC_TASTE) || HAS_TRAIT(target, TRAIT_THIRST_OF_AGES) || HAS_TRAIT(target, TRAIT_EAT_FOOD))
		available_options += list(OPTION_FEEDING_SPECIFICATIONS)
	if (HAS_TRAIT(target, TRAIT_IRON_WILL) || HAS_TRAIT(target, TRAIT_WEAK_WILLED) || HAS_TRAIT(target, TRAIT_WEAK_TO_DOMINATE) || HAS_TRAIT(target, TRAIT_MERIT_UNTAMABLE))
		available_options += list(OPTION_WILL)
	if (HAS_TRAIT(target, TRAIT_BEACON_OF_THE_UNHOLY) || HAS_TRAIT(target, TRAIT_BETRAYERS_MARK) || HAS_TRAIT(target, TRAIT_AURA_OF_CONFIDENCE))
		available_options += list(OPTION_SPIRIT_MARKS)
	if (HAS_TRAIT(target, TRAIT_IRRESISTIBLE_VITAE) || HAS_TRAIT(target, TRAIT_DEFICIENT_VITAE) || target.has_quirk(/datum/quirk/darkpack/mage_blood))
		available_options += list(OPTION_VITAE)
	if (HAS_TRAIT(target, TRAIT_DIFFICULT_RAGE) || HAS_TRAIT(target, TRAIT_DIFFICULT_FRENZY) || HAS_TRAIT(target, TRAIT_CALM_HEART) || HAS_TRAIT(target, TRAIT_UNCONTROLLABLE) || target.has_quirk(/datum/quirk/darkpack/beserker))
		available_options += list(OPTION_RAGE_FRENZY)
	if (HAS_TRAIT(target, TRAIT_GHOST_VISION) || HAS_TRAIT(target, TRAIT_LOCAL_SIXTHSENSE))
		available_options += list(OPTION_SEE_GHOSTS)
	if (HAS_TRAIT(target, TRAIT_NEEDS_BLOOD))
		available_options += list(OPTION_BLOOD_HUNGRY)
	if (HAS_TRAIT(target, TRAIT_BANNED_TRANSFORMATION) || HAS_TRAIT(target, TRAIT_METAMORPH))
		available_options += list(OPTION_SHAPESHIFTING_MODIFIERS)
	if (HAS_TRAIT(target, TRAIT_PROMETHEAN_CLAY))
		available_options += list(OPTION_PROMETHEAN_CLAY)
	if (HAS_TRAIT(target, TRAIT_SANGUINE_INCONGRUITY))
		available_options += list(OPTION_SANGUINE_INCONGRUITY)
	if (HAS_TRAIT(target, TRAIT_THE_LARGEST_MAW))
		available_options += list(OPTION_THE_LARGEST_MAW)
	if (HAS_TRAIT(target, TRAIT_PIERCED_VEIL))
		available_options += list(OPTION_PIERCED_VEIL)
	if (HAS_TRAIT(target, TRAIT_STRONG_STOMACH) || target.has_quirk(/datum/quirk/darkpack/cast_iron_stomach))
		available_options += list(OPTION_STOMACH)
	if (HAS_TRAIT(target, TRAIT_ENCHANTING_VOICE))
		available_options += list(OPTION_ENCHANTING_VOICE)
	if (target.has_quirk(/datum/quirk/darkpack/derangement))
		available_options += list(OPTION_DERANGEMENT)
	if (HAS_TRAIT(target, TRAIT_FAIR_GLABRO))
		available_options += list(OPTION_GLABRO)
	if (HAS_TRAIT(target, TRAIT_COLDLY_LOGICAL))
		available_options += list(OPTION_LOGICAL)
	if (target.has_quirk(/datum/quirk/darkpack/acute_sense))
		available_options += list(OPTION_ACUTE_SENSES)
	if (target.has_quirk(/datum/quirk/darkpack/seizures))
		available_options += list(OPTION_SEIZURES)
	if (HAS_TRAIT(target, TRAIT_HORRIFIC_APPEARANCE) || HAS_TRAIT(target, TRAIT_DISFIGURED_APPEARANCE) || HAS_TRAIT(target, TRAIT_MONSTROUS) || HAS_TRAIT(target, TRAIT_MASQUERADE_VIOLATING_FACE))
		available_options += list(OPTION_APPEARANCE)
	if (HAS_TRAIT(target, TRAIT_EASYBLEED))
		available_options += list(OPTION_HEMOPHILIAC)
	if (HAS_TRAIT(target, TRAIT_ILLITERATE))
		available_options += list(OPTION_ILLITERATE)
	if (target.has_quirk(/datum/quirk/darkpack/amnesia))
		available_options += list(OPTION_AMNESIA)
	if (target.has_quirk(/datum/quirk/darkpack/vengeful))
		available_options += list(OPTION_VENGEFUL)
	if (HAS_TRAIT(target, TRAIT_NO_MIRROR_REFLECTION))
		available_options += list(OPTION_NO_REFLECTION)
	if (HAS_TRAIT(target, TRAIT_VICTIM_OF_THE_MASQUERADE))
		available_options += list(OPTION_MASQUERADE_VICTIM)
	if (HAS_TRAIT(target, TRAIT_PAINFUL_VAMPIRE_KISS))
		available_options += list(OPTION_DAMNED_GRIP)
	if (target.has_quirk(/datum/quirk/darkpack/thaumaturgically_inept))
		available_options += list(OPTION_THAUMATURGICALLY_INEPT)
	if (HAS_TRAIT(target, TRAIT_VAMPIRE_TERRITORIAL))
		available_options += list(OPTION_TERRITORIAL)
	if (HAS_TRAIT(target, TRAIT_LIGHT_WEAKNESS))
		available_options += list(OPTION_LIGHT_SENSITIVE)
	if (HAS_TRAIT(target, TRAIT_MUTE))
		available_options += list(OPTION_MUTE)
	if (target.has_quirk(/datum/quirk/item_quirk/blindness))
		available_options += list(OPTION_BLIND)
	if (HAS_TRAIT(target, TRAIT_DEAF))
		available_options += list(OPTION_DEAF)
	if (HAS_TRAIT(target, TRAIT_DECEPTIVE_AURA))
		available_options += list(OPTION_DECEPTIVE_AURA)
	if (target.has_quirk(/datum/quirk/darkpack/pale_aura)) // Needs quirk not trait specifically
		available_options += list(OPTION_PALE_AURA)
	if (HAS_TRAIT(target, TRAIT_STILLNESS_OF_DEATH))
		available_options += list(OPTION_DEATH_STILLNESS)
	if (HAS_TRAIT(target, TRAIT_SENSITIVE_HUMANITY))
		available_options += list(OPTION_SENSITIVE_HUMANITY)
	if (HAS_TRAIT(target, TRAIT_TIME_SENSE))
		available_options += list(OPTION_TIME_SENSE)
	if (HAS_TRAIT(target, TRAIT_VIRTUOSA))
		available_options += list(OPTION_VIRTUOSA)
	if (HAS_TRAIT(target, TRAIT_STAKE_RESISTANT) || HAS_TRAIT(target, TRAIT_STAKE_IMMUNE))
		available_options += list(OPTION_STAKE_RESISTANCE)
	if (HAS_TRAIT(target, TRAIT_DULLFANGS || TRAIT_PERMAFANGS))
		available_options += list(OPTION_FANGS)

	switch (chosen_option)
		if ("Secrets")
			secrets_picking(target)
			target_cooldown(target)
		if ("Information")
			var/list/selected_options = list()
			for (var/list_draw in 1 to 3)
				selected_options += pick_n_take(available_options)
			for (var/option in selected_options)
				var/message
				switch (option)
					if (OPTION_IMMORTAL_AGE)
						var/target_immortal_age = target?.client?.prefs.read_preference(/datum/preference/numeric/immortal_age) // Get Immortal Age
						var/determined_age = "Этот птенец только что брошен в этот новый мир; жалкое создание ещё даже не перешагнуло свой первый год. [target.p_their()] first year."
						if (target_immortal_age < 100)
							determined_age = "Первый смертный век [target.declent_ru(GENITIVE)] уже позади; растущий разрыв с живыми начинает расцветать."
						else if (target_immortal_age < 200)
							determined_age = "Нормальность времени полностью раскололась для [target.declent_ru(GENITIVE)] — далеко за пределами смертного срока."
						else
							determined_age = "Сокрушительную тяжесть времени держит на себе [target.declent_ru(NOMINATIVE)]. Всё сильнее отягощаясь с каждым десятилетием."
						message = "[determined_age]"
					if (OPTION_BIOLOGICAL_AGE)
						message = "Мы насчитываем [target.age] кольца в их оболочке. Каждое хранит множество историй."
					if (OPTION_CLAN) // NOTE - Potentially expand to a unique message for all clans (that might take a while)
						if (target.is_clan(/datum/subsplat/vampire_clan/caitiff))
							message = "Никакую родословную нельзя выделить из [target.declent_ru(GENITIVE)]... Отсутствие клана там, где это всегда важно."
						else if (target_kindred)
							message = "Кровь гуще воды в этом мире; родословная [target.get_clan()] словно сделала [target.declent_ru(ACCUSATIVE)] своим."
					if (OPTION_TRIBE) // NOTE - Potentially expand to a unique message for all tribes
						if (target.get_our_tribe(/datum/subsplat/werewolf/tribe/garou/blackspiraldancers))
							message = "[target.declent_ru(NOMINATIVE)] заглянул в спиральную бездну; вернувшись изменённым, искажённым... Но жаждет большего. Безумие, в котором они потеряли себя, может даже затмить наше!"
						else if (target.get_our_tribe(/datum/subsplat/werewolf/tribe/garou/ronin))
							message = "Изгой среди своих, [target.declent_ru(NOMINATIVE)] находит мало утешения в родне вокруг — печальное положение для такого существа."
						else
							message = "[target.declent_ru(NOMINATIVE)] принадлежит к [target.get_our_tribe()] так или иначе — верен принципам такой семьи."
					if (OPTION_DISCIPLINES)
						var/datum/splat/vampire/discipline_splat = get_vampire_splat(target) // Get a Vampire's/Ghoul's power details and see what disciplines those powers are under
						var/list/discipline_filtered_list = list()
						for (var/datum/action/discipline/individual_discipline in discipline_splat.powers) // We don't want Bloodheal, filters it out
							if (istype(individual_discipline.discipline, /datum/discipline/bloodheal))
								continue
							discipline_filtered_list += individual_discipline // Ensure everything but Bloodheal makes it to the filtered list
						if (!length(discipline_filtered_list))
							message = "Щедрость клана [target.declent_ru(GENITIVE)] не приносит плодов! Лишена сути!"
						else
							var/datum/action/discipline/target_disciplines = pick(discipline_filtered_list) // Pick from the filtered list
							message = "Много знаний сокрыто в этом исчадии витэ. [target_disciplines.discipline] — лишь один дар крови, ниспосланный им."
					if (OPTION_BRAIN_TRAUMA)
						var/list/traumas = target.get_traumas()
						var/datum/brain_trauma/selected_trauma = pick(traumas) // Pick a trauma from the target.
						var/trauma_name = selected_trauma.scan_desc
						if (istype(selected_trauma, BRAIN_TRAUMA_MILD))
							message = "Реки разума [target.declent_ru(GENITIVE)] отклонились в [trauma_name]."
						else if (istype(selected_trauma, BRAIN_TRAUMA_SEVERE))
							message = "Мозг [target.declent_ru(GENITIVE)] сочится [trauma_name]."
						else if (istype(selected_trauma, BRAIN_TRAUMA_MAGIC))
							message = "Серое вещество [target.declent_ru(GENITIVE)] мерцает [trauma_name], что большинство сочло бы отклонением."
						else if (istype(selected_trauma, BRAIN_TRAUMA_SPECIAL))
							message = "Как мозг [target.declent_ru(GENITIVE)] стал настолько изъеден [trauma_name]? Этого не должно быть?"
					if (OPTION_GENERATION)
						switch (target.get_generation())
							if (1)	// CORVAX EDIT
								message = "КУДА ТЫ НАС ВЕЗЁШЬ?!!"
							if (2 to 7)
								message = "Сама мощь крови [target.declent_ru(GENITIVE)] далеко превосходит виденное в городах людей!"
							if (8,9)
								message = "Вены сочатся силой, кровь [target.declent_ru(GENITIVE)] мощно течёт с сущностью Каина."
							if (10,11)
								message = "В жилах [target.declent_ru(GENITIVE)] всё ещё пульсирует кровь наших предков."
							if (12,13)
								message = "Кровь [target.declent_ru(GENITIVE)] происходит от всё более далёких родственников. Среднее поколение."
							if (14)
								message = "Засуха силы едва обходит [target.declent_ru(ACCUSATIVE)], или нет?"
							if (15 to INFINITY)
								message = "Отдалены дальше самих звёзд; наша линия истончается в этом."
					if (OPTION_MORALITY_PATH)
						message = "Непрестанные желания их Зверя укрощены [get_morality_path(target)]."
					if (OPTION_DIABLERIE)
						if (HAS_TRAIT(target, TRAIT_HIDDEN_DIABLERIE))
							message = "Ползучие лозы чёрных вен охватывают душу [target.declent_ru(GENITIVE)] в объятиях самых удушающих."
						else
							message = "Душа [target.declent_ru(GENITIVE)] отмечена тяжким грехом. Украденная сущность пожирается внутри — смоляные вены питают бич, в котором они обитают."
					if (OPTION_HUMANITY)
						//get_morality_path(target)
						if (get_morality_path(target).alignment == MORALITY_HUMANITY)
							switch (target.st_get_stat(STAT_MORALITY)) // STAT_MORALITY = Humanity
								if (0)
									message = "Пуская слюни, грызя, ноя. Истощённое тело, набитое украденной жизнью, ломает свой разум в голоде." // Wight
								if (1)
									message = "[target.declent_ru(NOMINATIVE)] дико преследуется своим Зверем, на грани погружения в безумие"
								if (2,3)
									message = "Зверь бьёт по разуму [target.declent_ru(GENITIVE)] день за днём; требования всё сильнее извращают столь хрупкую человечность без передышки"
								if (4,5)
									message = "Реальность нежити давно уютно укоренилась в [target.declent_ru(PREPOSITIONAL)]. В конце концов, хищник не думает о своей добыче."
								if (6)
									message = "То есть то, а это есть это. Этот сородич не совсем бесчеловечен, но и не совсем человек."
								if (7)
									message = "Стабильность самого себя: [target.declent_ru(NOMINATIVE)] сохраняет связь со своей прежней человечностью, сопоставимую с той, что у смертных, от которых они давно оторваны."
								if (8)
									message = "[target.declent_ru(NOMINATIVE)] жаждет оставаться близко к давно отринутому понятию; тщательная практика удерживает [target.declent_ru(ACCUSATIVE)] близко к человечности."
								if (9)
									message = "Кровоточащее сердце [target.declent_ru(GENITIVE)] плачет о грехах, что творит их род. Моральный изгой для большинства общества Сородичей."
								if (10)
									message = "Хрупкое состояние благодати, вознесённое на столп к Небесам; [target.declent_ru(NOMINATIVE)] — святой даже среди живых. Но даже тогда хрупкий фундамент принципов всегда требует внимания"
						else
							message = "[target.declent_ru(NOMINATIVE)] за пределами морали человека — тело и зверь по велению чего-то совершенно иного."
					if (OPTION_BLOOD_BONDED)
						if (HAS_TRAIT(target, TRAIT_UNBONDABLE))
							message = "Аномальная биология [target.declent_ru(GENITIVE)] превосходит связующую природу витэ; никакие цепи крови не могут быть возложены на них — лишь зов независимости."
						else
							// CORVAX EDIT START
							var/datum/status_effect/blood_bond/target_blood_bond = target.has_status_effect(/datum/status_effect/blood_bond)
							var/regnant_display
							if (istype(target_blood_bond?.regnant_name, /mob/living))
								var/mob/living/regnant_mob = target_blood_bond.regnant_name
								regnant_display = regnant_mob.real_name
							else
								regnant_display = "[target_blood_bond?.regnant_name]"
							message = "Цепи сковывают кровь [target.declent_ru(GENITIVE)] — привязывая их к другому. Зов [regnant_display] манит их так или иначе."
							// CORVAX EDIT END
					if (OPTION_WYRM_TAINTED)
						if (target_kindred) // Vampire with no Hidden Wyrmtaint
							message = "Зверь этого вампира всё ещё гложет какую-то часть их разума; заметна энтропийная скверна."
						else if (HAS_TRAIT(target, TRAIT_WYRMTAINTED_SPRITE)) // Physically appears Wyrmtainted and not a vampire
							message = "Скверна Вирма уродует тело и разум [target.declent_ru(GENITIVE)] в жестокую насмешку над природой."
						else // Is tainted by the Wyrm and not a vampire
							message = "Скверна Вирма жестоко оскверняет само естество [target.declent_ru(GENITIVE)]."
					if (OPTION_COUNTRY_OF_ORIGIN)
						var/target_country_of_origin = target?.client?.prefs.read_preference(/datum/preference/choiced/country_of_origin)
						if (target_country_of_origin == "United States") // List state
							var/target_state_of_origin = target?.client?.prefs.read_preference(/datum/preference/choiced/state_of_origin)
							message = "Этот человек чувствует себя как дома здесь, в Штатах; Но [target_state_of_origin] дороже ему."
						else if (target_country_of_origin == "Canada") // List province
							var/target_province_of_origin = target?.client?.prefs.read_preference(/datum/preference/choiced/province_of_origin)
							message = "Этот человек ведёт своё происхождение из Канады; Но [target_province_of_origin] дороже ему."
						else if (target_country_of_origin == "United Kingdom") // List UK country
							var/target_nation_of_origin = target?.client?.prefs.read_preference(/datum/preference/choiced/nation_of_origin)
							message = "Наши глаза видят, что этот человек родом из [target_nation_of_origin] — ныне далёкого места."
						else
							message = "Наши глаза видят, что этот человек родом из [target_country_of_origin] — ныне далёкого места."
					if (OPTION_CHARACTER_NAME)
						message = "Тот, на кого мы кладём наши глаза, известен нам истинно как [target.real_name]."
					if (OPTION_SECOND_PRESENCE)
						if (target.has_trauma_type(/datum/brain_trauma/severe/split_personality))
							message = "Эго [target.declent_ru(GENITIVE)] расколото надвое; ни одна часть не способна удержать контроль."
						else if (target.has_trauma_type(/datum/brain_trauma/special/imaginary_friend))
							message = "Осколок отдельного сознания привязан к вашей цели; или, возможно, просто вымысел их собственного воображения."
					if (OPTION_WILLPOWER)
						switch (target.st_get_stat(STAT_PERMANENT_WILLPOWER))
							if (0)
								message = "Все желания жизни вашей цели раздавлены пятой забвения; нет даже воли к объятиям смерти."
							if (1,2)
								message = "[target.declent_ru(NOMINATIVE)] обладает скудной решимостью. Преодоление жизненных трудностей истощает и ту малую волю, что ещё есть."
							if (3,4)
								message = "Средняя воля мира; характер [target.declent_ru(GENITIVE)] ничем не примечателен — личность твёрдая, но податливая."
							if (5,6)
								message = "Сила характера — заметная черта этого; достойная личность и воля уберечь её от упадка."
							if (7)
								message = "Такая стойкость разума действительно редка... Начинает сокращать разрыв между впечатляющим и необычайным!"
							if (8,9)
								message = "Природа эго [target.declent_ru(GENITIVE)] находится в области фанатизма. Почти несокрушимая решимость встречать беды этого тёмного мира."
							if (10 to INFINITY)
								message = "Храм разума [target.declent_ru(GENITIVE)] — священное место, не осквернённое ужасами мира; их непоколебимая воля не имеет равных."
					if (OPTION_SPLAT)
						if (target_kindred)
							message = "Существо в стазисе, поддерживаемое голодом к жизни; в корне застойное, но всё ещё постигающее вечно меняющийся мир."
						else if (get_ghoul_splat(target))
							message = "Зависимость определяет продлённое существование этого смертного. Пороки, что движут ими, приносят и великие блага, и беды."
						else if (get_garou_splat(target))
							message = "Древняя ярость определяет [target.declent_ru(ACCUSATIVE)]. Клыки и когти спящего бога, ревностно защищающего её владения."
						else if (get_corax_splat(target))
							message = "Благословлённые и птицей, и солнцем — крылья [target.declent_ru(GENITIVE)] несут их через мир, полный восхитительных тайн."
						else if (get_kinfolk_splat(target))
							message = "Cлабое присутствие Изумрудной Матери можно увидеть в сущности [target.declent_ru(GENITIVE)] — природа дорога им."
						else
							message = "Создание, не тронутое отклонениями от нормы, ни капли сверхъестественного в их существе."
					if (OPTION_EMOTION)
						switch (target.current_emotion)
							if (AURA_AGGRESSIVE, AURA_ANGRY)
								message = "Наши глаза видят злобу и ярость в сердце наблюдаемого."
							if (AURA_BITTER)
								message = "На эмоции [target.declent_ru(GENITIVE)] влияет воспринятая прошлая несправедливость, несчастье или что-то подобное."
							if (AURA_HATEFUL)
								message = "Кипящая ярость внутри них сравнима с самыми зловещими демонами!"
							if (AURA_DESIROUS)
								message = "Сердце [target.declent_ru(GENITIVE)] напряжённо жаждет чего-то большего."
							if (AURA_DAYDREAMING)
								message = "Его разум летает в облоках."
							if (AURA_DEPRESSED)
								message = "Эта жалкая душа падает в спираль жестокого отчаяния и апатии..."
							if (AURA_LOVESTRUCK)
								message = "[target.declent_ru(NOMINATIVE)] увлечён кем-то или чем-то."
							if (AURA_CONSERVATIVE)
								message = "Этот человек находится в довольно нейтральном состоянии; никаких сильных влечений к другому эмоциональному влиянию."
							if (AURA_OBSESSED)
								message = "Трепещущие чувства охвачены фиксацией — но что могло внушить такое очарование?"
							if (AURA_HAPPY, AURA_EXCITED)
								message = "Радостные ликования следуют за [target.declent_ru(INSTRUMENTAL)] куда бы они ни шли. Такая улыбка граничит с заразительной."
							if (AURA_IDEALISTIC)
								message = "Оптимистичный взгляд на будущее; звёздные глаза верят в лучшие возможности."
							if (AURA_ANXIOUS)
								message = "Страх и беспокойство мучают [target.declent_ru(ACCUSATIVE)], беспокойство, которое нельзя просто отогнать волей."
							if (AURA_COMPASSIONATE)
								message = "Мысль и забота, присущие этому, могли бы утешить даже самую израненную душу."
							if (AURA_CONFUSED)
								message = "Взбалмошная мешанина, сбитая с толку окружающим миром — возможно, на грани помутнённого ступора."
							if (AURA_SUSPICIOUS)
								message = "Суженные, вечно бегающие глаза рыскают с подозрением и недоверием."
							if (AURA_ENVIOUS)
								message = "Желание того, чего у них нет, пятнает ещё одно сердце."
							if (AURA_GENEROUS)
								message = "Изобилие самоотверженности обогащает окружающих — делиться значит заботиться."
							if (AURA_SPIRITUAL)
								message = "Эмоции [target.declent_ru(GENITIVE)] ощущаются за пределами их самих; форма покоя обретается в духе жизни."
							if (AURA_SAD)
								message = "Постоянное горе укрывает нашу цель одеялом печали."
							if (AURA_CALM)
								message = "Безмятежность этого спокойного разума контрастирует с нашей расколотой психикой."
							if (AURA_DISTRUSTFUL)
								message = "Это сердце под замком — слишком изранено в последнее время, чтобы выразить то, что внутри."
							if (AURA_PSYCHOTIC)
								message = "Родственная душа вашего недуга. Возможно, ещё один пророк безумия? Возможно, просто ещё один безумец..."
							if (AURA_INNOCENT)
								message = "Они невинны к окружающему миру — или, возможно, даже в ладу с ним."
							if (AURA_AFRAID)
								message = "Дрожащее, напряжённое тело встречает ваш взгляд трясущимися глазами, глядящими мимо ваших."
							if (AURA_CONFIDENCE)
								message = "Душа [target.declent_ru(GENITIVE)] зажжена пламенем амбиций!"

					if (OPTION_BREED)
						switch (get_fera_breed_form(target).name)
							if (BREED_CORVID)
								message = "Сердце этого ворона рождено миром природы — чужак в царстве человека."
							if (BREED_LUPUS)
								message = "Истинная форма этого волка — дикая. Зверь, одарённый даром высшей мысли."
							if (BREED_CORAX_HOMID)
								message = "Чужак небес, наделённый Гнозисом; человечество, освобождённое от оков мира внизу."
							if (BREED_GAROU_HOMID)
								message = "Ближе к человеку, чем к зверю: [target.declent_ru(NOMINATIVE)] лучше знаком с лесами бетона, чем с лесами из дерева."
							if (BREED_CRINOS)
								message = "Аберрантный зверь — ни человек, ни волк, но и не совсем ни то ни другое. Существо, рождённое табу, наделённое яростью."
					if (OPTION_AUSPICE)
						switch (target.get_our_auspice().name)
							if (AUSPICE_AHROUN)
								message = "Воплощение ярости Луны; битва вплетена в само их существо! Слава и известность — жизненно важные части их самих."
							if (AUSPICE_PHILODOX)
								message = "Существо равновесия и порядка; закалённый разум, способный видеть обе стороны — честь и мудрость определяют их."
							if (AUSPICE_GALLIARD)
								message = "Страстная муза, [target.declent_ru(NOMINATIVE)] призван сохранять и прославлять культуру, из которой они происходят. Слава и известность исцеляют душу."
							if (AUSPICE_THEURGE)
								message = "Провидец, исследователь, проводник — [target.declent_ru(NOMINATIVE)] духовный наставник и целитель своего рода. Мудрость и честь ведут их истинно."
							if (AUSPICE_RAGABASH)
								message = "Джокер в колоде, этот человек — дикая карта своей группы. Аспекты, что дают им силу, полностью в их власти решать."
							if (AUSPICE_NONE)
								message = "Этот человек изменился куда сильнее, чем любой оборотень мог бы надеяться... Самым извращённым образом. Украденный дар, перепрофилированный для их нужд — но с какой целью?"
					if (OPTION_IS_INFLUENCED)
						if (HAS_TRAIT(target, TRAIT_FORCED_EMOTION))
							message = "Эмоции, которыми кровоточит сердце [target.declent_ru(GENITIVE)], не по их собственной воле — вызваны другим искусственно."
						else if (target.has_status_effect(/datum/status_effect/awe))
							message = "Наша цель полностью пленена другим!"
						else if (target.has_status_effect(/datum/status_effect/dread_gaze))
							message = "В глубине [target.declent_ru(GENITIVE)] вселён неестественный ужас."
					if (OPTION_IS_DOMINATED)
						if (target.possessed)
							message = "Этот человек — лишь кукла из плоти; их эго запечатано внутри другим."
						else if (target.conditioner)
							message = "Разум, разбитый на куски, а затем собранный заново под другого; воля этого бедняги полностью подчинена другому."
					if (OPTION_HAS_SIRE)
						var/mob/living/carbon/human/sire_mob = target_kindred.sire?.resolve()
						if(!sire_mob)
							message = "Отпечаток сира стёрт временем."
						message = "Оживлённый труп этого сородича несёт отпечаток [sire_mob.real_name] — выгравированный в самом их естестве."
					if (OPTION_HAS_KILLED)
						switch (target.killed_count)
							if (1)
								message = "Застывшая душа преследует наш взор. Через ту или иную трагедию их смерть связана с [target.declent_ru(INSTRUMENTAL)]."
							if (2 to 4)
								message = "Убийства, совершённые нашей целью, начинают видеться городу серийными..."
							if (5 to 9)
								message = "Жизни, потерянные из-за [target.declent_ru(GENITIVE)], могли бы населить кладбище!"
							if (10 to 19)
								message = "Город тих, улицы неподвижны, зверь забрал их всех — забирая убийство за убийством."
							if (20 to INFINITY)
								message = "Гора улыбающихся тел вздымается всё выше над городским пейзажем. На вершине — [target.declent_ru(NOMINATIVE)]... ближе к небесам с каждым добавлением."
					if (OPTION_FEEDING_SPECIFICATIONS)
						if (HAS_TRAIT(target, TRAIT_ORGANOVORE))
							message = "Голод этого Сородича не так легко утолить традиционными средствами; гортанный вопль голода жаждет плоти других!"
						else if (HAS_TRAIT(target, TRAIT_THIRST_OF_AGES))
							message = "Пустоту голода этого Сородича можно утолить лишь самой мощной кровью."
						else if (HAS_TRAIT(target, TRAIT_ANTHROPIC_TASTE))
							message = "И тело, и разум — ключ к истинному насыщению нашей цели; ни один зверь или создание не утолит их жажду."
						else if (HAS_TRAIT(target, TRAIT_EAT_FOOD))
							message = "В отличие от большинства нашего рода, [target.declent_ru(NOMINATIVE)] всё ещё способен получать удовольствие от кухни."
					if (OPTION_WILL)
						if (HAS_TRAIT(target, TRAIT_MERIT_UNTAMABLE))
							message = "Единственный зов, которому внимает этот зверь, — зов собственный, решимость вечная."
						else if (HAS_TRAIT(target, TRAIT_IRON_WILL))
							message = "Горы разума [target.declent_ru(GENITIVE)] — кажущееся непреодолимым препятствие!"
						else if (HAS_TRAIT(target, TRAIT_WEAK_WILLED))
							message = "Наши глаза видят хрупкое эго, отчаянно жаждущее одобрения; реки их бессознательного легко отводимы."
						else if (HAS_TRAIT(target, TRAIT_WEAK_TO_DOMINATE))
							message = "Разум перед нами крайне хрупок — искусственно подавленные синапсы легко впитывают внешнее влияние."
						else if (HAS_TRAIT(target, TRAIT_TRUE_FAITH))	//  CORVAX EDIT ADD
							message = "Перед вами встала непроницаемая стена веры."
					if (OPTION_SPIRIT_MARKS)
						if (HAS_TRAIT(target, TRAIT_BETRAYERS_MARK))
							message = "[target.declent_ru(NOMINATIVE)] несёт тяжкую епитимью так или иначе, возмездие за разорванные цепи."
						else if (HAS_TRAIT(target, TRAIT_AURA_OF_CONFIDENCE))
							message = "Эго перед нами взмывает выше, чем мог бы любой ангел... Зависть небес, над которыми оно возвышается!"
						else if (HAS_TRAIT(target, TRAIT_BEACON_OF_THE_UNHOLY))
							message = "Нечестивая зараза терзает нашего осквернённого друга; запах профанного, подобный запаху гниющей падали."
					if (OPTION_VITAE)
						if (target.has_quirk(/datum/quirk/darkpack/mage_blood))
							message = "Такое существо переполнено удушающим колдовством, подавляющим любое другое семя таланта."
						else if (HAS_TRAIT(target, TRAIT_IRRESISTIBLE_VITAE))
							message = "Запах лакомства божественного благословляет наши чувства... Кровавое изобилие дразнящей природы!"
						else if (HAS_TRAIT(target, TRAIT_DEFICIENT_VITAE))
							message = "Уменьшенная насмешка над тем, что этот называет своей кровной линией, рухнула бы, пытаясь поддержать другого."
					if (OPTION_RAGE_FRENZY)
						if (HAS_TRAIT(target, TRAIT_UNCONTROLLABLE))
							message = "Кипящая кровь этого исчадия полностью определяет их характер ужасной изменчивостью!"
						else if (HAS_TRAIT(target, TRAIT_CALM_HEART))
							message = "Мы ощущаем необычайное спокойствие от их внутреннего Зверя; обучен, каким-то образом, но зверь всегда останется зверем."
						else if (target.has_quirk(/datum/quirk/darkpack/beserker))
							message = "За налитыми кровью глазами скрывается некое подобие контроля, метод в безумии ярости."
						else if (HAS_TRAIT(target, TRAIT_DIFFICULT_FRENZY))
							message = "Психика [target.declent_ru(GENITIVE)] вечно терпит зов Зверя — хищные неистовства принуждают к покорности."
						else if (HAS_TRAIT(target, TRAIT_DIFFICULT_RAGE))
							message = "Кипящая ярость выковала великий нрав этому дитя природы — безмятежность — ушедшая, мимолётная эмоция."
					if (OPTION_SEE_GHOSTS)
						if (HAS_TRAIT(target, TRAIT_GHOST_VISION))
							message = "Они вглядываются в места, которые вы и я можем только вообразить, приветствуя тех, кого не воспринимает плоть."
						else if (HAS_TRAIT(target, TRAIT_LOCAL_SIXTHSENSE))
							message = "Голоса, не слышимые нами, шепчут сладкие пустяки в сосуд перед нами... Почему такое евангелие покинуло вас??!"
					if (OPTION_BLOOD_HUNGRY)
						message = "Изнутри слышен голодный рык... Через глаза, не наши, вы видите себя ничем иным, как кровью."
					if (OPTION_SHAPESHIFTING_MODIFIERS)
						if (HAS_TRAIT(target, TRAIT_BANNED_TRANSFORMATION))
							message = "Оборотень, который с трудом меняет облик? Какое жалкое извращение своей предполагаемой природы."
						else if (HAS_TRAIT(target, TRAIT_METAMORPH))
							message = "Текучесть формы — свобода, не так легко обретаемая; двоица личности сливается в единое целое."
					if (OPTION_PROMETHEAN_CLAY) // Tzimisce Trait
						message = "Плоть — лишь холст, который лепят по собственному желанию. Перед вами стоит мастер такого ремесла."
					if (OPTION_SANGUINE_INCONGRUITY) // Giovanni Trait
						message = "Печать преданного наследия находит свой путь в [target.declent_ru(ACCUSATIVE)]; большая известность следует за таким обменом проклятий."
					if (OPTION_THE_LARGEST_MAW) // Nagaraja Trait
						message = "Хлюпанье, грызение, жевание — звуки, запертые в пещере зубов, кость вплетается и выплетается из их собственной плоти."
					if (OPTION_PIERCED_VEIL)
						message = "То, что должно петь хором пандемониума, вместо этого являет всё своё уродство восприятию других."
					if (OPTION_STOMACH)
						if (target.has_quirk(/datum/quirk/darkpack/cast_iron_stomach))
							message = "«Всё можно съесть» — концепция, принятая «гурманом» перед нами... невероятно!"
						else if (HAS_TRAIT(target, TRAIT_STRONG_STOMACH))
							message = "Простой голод [target.declent_ru(GENITIVE)] не имеет сомнений в том, чем его утоляют. Кое-что, с чем может отождествить себя часть нашего рода."
					if (OPTION_ENCHANTING_VOICE)
						message = "Гипнотические мелодии издаются [target.declent_ru(INSTRUMENTAL)] вместо их голоса."
					if (OPTION_DERANGEMENT)
						message = "Мозг, благословлённый даром большего прозрения; ваша цель поёт те же мелодии, что и вы."
					if (OPTION_GLABRO)
						message = "Дихотомия человека и зверя склоняется к первому в этом; встреченная двоица способна маскироваться под человека."
					if (OPTION_LOGICAL)
						message = "Разум, способный заглянуть внутрь, даже на пике эмоций, венчает того, кто перед нами."
					if (OPTION_ACUTE_SENSES)
						if (HAS_TRAIT(target, TRAIT_ACUTE_HEARING))
							message = "Слуховые области [target.declent_ru(GENITIVE)] дёргаются от шёпота и слов, не слышимых другими."
						else if (HAS_TRAIT(target, TRAIT_KEEN_NOSE))
							message = "Обонятельные чувства перед нами могли бы уловить даже самый слабый запах!"
						else if (HAS_TRAIT(target, TRAIT_NIGHT_VISION))
							message = "Глаза, встречающие наши глаза, могут пронзить даже самый густой покров тьмы."
						else if (HAS_TRAIT(target, TRAIT_DETECTIVES_TASTE))
							message = "Вкусовая система нашей цели впечатляюще развита, чтобы различать даже малейшие оттенки вкуса."
						else if (HAS_TRAIT(target, TRAIT_SELF_AWARE)) // Touch
							message = "Гиперчувствительное осязание присутствует в [target.declent_ru(PREPOSITIONAL)]; кажется, даже способно ощущать то, чего на самом деле нет."
					if (OPTION_SEIZURES)
						message = "Пути нейронов [target.declent_ru(GENITIVE)] склонны к нарушениям, ведущим к нестабильным результатам."
					if (OPTION_APPEARANCE)
						if (HAS_TRAIT(target, TRAIT_HORRIFIC_APPEARANCE))
							message = "Наша цель терпит больше наказаний от своей кровной линии, чем большинство их рода — зомби, забранный гнилью." //Cappadocian Trait
						else if (HAS_TRAIT(target, TRAIT_MONSTROUS))
							message = "Нечеловечески искажённая форма дарована [target.declent_ru(DATIVE)]; более аберрантная, чем мог бы сделать любой смертный недуг."
						else if (HAS_TRAIT(target, TRAIT_DISFIGURED_APPEARANCE))
							message = "Лик перед нами несёт отвратительное, но допустимое обезображивание."
						else if (HAS_TRAIT(target, TRAIT_MASQUERADE_VIOLATING_FACE))
							message = "Совершенно чуждое обличие, которое мы видим здесь, никогда не сойдёт ни за что меньшее, чем нечто потустороннее в глазах человека."
					if (OPTION_HEMOPHILIAC)
						message = "Вены и артерии [target.declent_ru(GENITIVE)] — фонтан питания."
					if (OPTION_ILLITERATE)
						message = "Язык слов ускользает от их разума, чернильные знаки без смысла."
					if (OPTION_AMNESIA)
						message = "Смятение о давно прошедшем времени преследует разум."
					if (OPTION_VENGEFUL)
						message = "Кипящая месть полностью подавляет все другие мысли, жгучая потребность в возмездии!"
					if (OPTION_NO_REFLECTION)
						message = "Зеркальный мир, обретаемый через отражения, не имеет двойника [target.declent_ru(GENITIVE)]."
					if (OPTION_MASQUERADE_VICTIM)
						message = "Умственное безумие [target.declent_ru(GENITIVE)] обманывает их, заставляя игнорировать свою новую природу — неспособные справиться с этим."
					if (OPTION_DAMNED_GRIP)
						message = "Сладкий поцелуй наших клыков вместо этого осквернён жестокой агонией в [target.declent_ru(PREPOSITIONAL)]."
					if (OPTION_THAUMATURGICALLY_INEPT)
						message = "Знание, вплетённое во весь их клан, таинственно отсутствует в его крови."
					if (OPTION_TERRITORIAL)
						message = "Отмеченная территория обходится этим ночным хищником — тщательно охраняемое место кормления."
					if (OPTION_LIGHT_SENSITIVE)
						message = "Суд солнца сурово приговаривает этого Сородича; даже краткий луч может дать им вкус смерти."
					if (OPTION_MUTE)
						message = "Неслышный голос никогда не покинет рот [target.declent_ru(GENITIVE)]."
					if (OPTION_BLIND)
						message = "Мир воспринимается как отсутствие глазами этого — но всё же действительно воспринимается в другом месте."
					if (OPTION_DEAF)
						message = "Приглушённые звуки сдерживаются неслышащими ушами [target.declent_ru(GENITIVE)]."
					if (OPTION_DECEPTIVE_AURA)
						message = "Истинное лицо [target.declent_ru(GENITIVE)] замаскировано аурой лжи — притворяясь, что имеет некое подобие вымышленной жизни."
					if (OPTION_PALE_AURA)
						message = "Смертный перед нами имеет самую убедительную личину — сущность проклятых во всём, кроме тела."
					if (OPTION_DEATH_STILLNESS)
						message = "Глубоко укоренённая неподвижность — уютная часть неживого существования."
					if (OPTION_SENSITIVE_HUMANITY)
						message = "Проходящие дни не раздавили утончённое чувство человечности этого вампира."
					if (OPTION_TIME_SENSE)
						message = "Внутренние часы, кажется, всегда указывают верно в [target.declent_ru(PREPOSITIONAL)]"
					if (OPTION_VIRTUOSA)
						message = "Питаемое кровью выступление очаровывает всех виртуозом перед вами!"
					if (OPTION_STAKE_RESISTANCE)
						if (HAS_TRAIT(target, TRAIT_STAKE_RESISTANT))
							message = "Сердце этого Сородича не так легко пронзить..."
						else if (HAS_TRAIT(target, TRAIT_STAKE_IMMUNE))
							message = "Тайный щит защищает сердце этого Сородича от направленного в цель!"
					if (OPTION_FANGS)
						if (HAS_TRAIT(target, TRAIT_DULLFANGS))
							message = "Обезоруженный хищник с укусом щенка, жалкий."
						else if (HAS_TRAIT(target, TRAIT_PERMAFANGS))
							message = "Свирепые клыки пронзают дёсны [target.declent_ru(GENITIVE)] с кровавой гордостью!"
				addtimer(CALLBACK(src, PROC_REF(information_picking), message), length(selected_options) * 2 SECONDS)
				selected_options -= option
			target_cooldown(target)

#undef OPTION_IMMORTAL_AGE
#undef OPTION_BIOLOGICAL_AGE
#undef OPTION_CLAN
#undef OPTION_TRIBE
#undef OPTION_DISCIPLINES
#undef OPTION_BRAIN_TRAUMA
#undef OPTION_MORALITY_PATH
#undef OPTION_HUMANITY
#undef OPTION_BLOOD_BONDED
#undef OPTION_IS_INFLUENCED
#undef OPTION_IS_DOMINATED
#undef OPTION_SECOND_PRESENCE
#undef OPTION_DIABLERIE
#undef OPTION_COUNTRY_OF_ORIGIN
#undef OPTION_WYRM_TAINTED
#undef OPTION_WILLPOWER
#undef OPTION_SPLAT
#undef OPTION_BREED
#undef OPTION_GENERATION
#undef OPTION_EMOTION
#undef OPTION_CHARACTER_NAME
#undef OPTION_AUSPICE
#undef OPTION_HAS_SIRE
#undef OPTION_HAS_KILLED
#undef OPTION_FEEDING_SPECIFICATIONS
#undef OPTION_WILL
#undef OPTION_SPIRIT_MARKS
#undef OPTION_VITAE
#undef OPTION_RAGE_FRENZY
#undef OPTION_SEE_GHOSTS
#undef OPTION_BLOOD_HUNGRY
#undef OPTION_SHAPESHIFTING_MODIFIERS
#undef OPTION_PROMETHEAN_CLAY
#undef OPTION_SANGUINE_INCONGRUITY
#undef OPTION_THE_LARGEST_MAW
#undef OPTION_PIERCED_VEIL
#undef OPTION_STOMACH
#undef OPTION_ENCHANTING_VOICE
#undef OPTION_DERANGEMENT
#undef OPTION_GLABRO
#undef OPTION_LOGICAL
#undef OPTION_ACUTE_SENSES
#undef OPTION_SEIZURES
#undef OPTION_APPEARANCE
#undef OPTION_ILLITERATE
#undef OPTION_HEMOPHILIAC
#undef OPTION_AMNESIA
#undef OPTION_VENGEFUL
#undef OPTION_NO_REFLECTION
#undef OPTION_MASQUERADE_VICTIM
#undef OPTION_DAMNED_GRIP
#undef OPTION_THAUMATURGICALLY_INEPT
#undef OPTION_TERRITORIAL
#undef OPTION_LIGHT_SENSITIVE
#undef OPTION_MUTE
#undef OPTION_BLIND
#undef OPTION_DEAF
#undef OPTION_DECEPTIVE_AURA
#undef OPTION_PALE_AURA
#undef OPTION_DEATH_STILLNESS
#undef OPTION_SENSITIVE_HUMANITY
#undef OPTION_TIME_SENSE
#undef OPTION_VIRTUOSA
#undef OPTION_STAKE_RESISTANCE
#undef OPTION_FANGS

/datum/discipline_power/dementation/eyes_of_chaos/pre_activation_checks(mob/living/carbon/human/target)
	var/mypower = SSroll.storyteller_roll_datum(owner, target, difficulty = 7, applic_stats = list(STAT_PERCEPTION, STAT_OCCULT), numerical = FALSE)
	if (target == owner)
		return TRUE
	log_combat(owner, target, "rolled Dementation 'Eyes of Chaos' on", addition = "(difficulty 7, [mypower == ROLL_SUCCESS ? "success" : "failed, resisted"])") // CORVAX EDIT ADD
	if (HAS_TRAIT_FROM(target, TRAIT_CHAOS_EYE_COOLDOWN, WEAKREF(owner)))
		to_chat(owner, span_warning("Разум [target.declent_ru(GENITIVE)] всё ещё закрыт от вас!"))
		return FALSE
	switch (mypower)
		if (ROLL_SUCCESS)
			return TRUE
		if (ROLL_FAILURE, ROLL_BOTCH)
			to_chat(owner, span_warning("Разум [target.declent_ru(GENITIVE)] сопротивляется вам!"))
			return FALSE

/datum/discipline_power/dementation/eyes_of_chaos/activate(mob/living/carbon/human/target)
	. = ..()
	display_select_menu(target)

#undef TRAIT_CHAOS_EYE_COOLDOWN

/*
From V20:
Voice of Madness
By merely addressing their victims aloud, the Kindred
can drive targets into fits of blind rage or fear, forcing
them to abandon reason and higher thought. Victims
are plagued by hallucinations of their subconscious de-
mons, and try to flee or destroy their hidden shames.
Tragedy almost always follows in the wake of this pow-
er’s use, though offending Malkavians often claim that
they were merely encouraging people to act “according
to their natures.” Unfortunately for the vampire con-
cerned, he runs a very real risk of falling prey to their
own voice’s power.

System: The player spends a blood point and makes
a Manipulation + Empathy roll (difficulty 7). One tar-
get is affected per success, although all potential vic-
tims must be listening to the vampire’s voice.
Affected victims fly immediately into frenzy or a
blind fear like Rötschreck. Kindred or other creatures
capable of frenzy, such as Lupines, may make a frenzy
check or Rötschreck test (Storyteller’s choice as to how
they are affected) at +2 difficulty to resist the power.
Mortals are automatically affected and don’t remember
their actions while berserk. The frenzy or fear lasts for
a scene, though vampires and Lupines may test as usual
to snap out of it.

The vampire using Voice of Madness must also test
for frenzy or Rötschreck upon invoking this power,
though his difficulty to resist is one lower than nor-
mal. If the initial roll to invoke this power is a failure,
however, the roll to resist the frenzy is one higher than
normal. If the roll to invoke this power is a botch, the
frenzy or Rötschreck response is automatic.
*/

/datum/discipline_power/dementation/voice_of_madness
	name = "Голос безумия"
	desc = "Ваш голос становится источником чистого безумия, и оно захлёстывает и вас, и всех вокруг."
	level = 4
	check_flags = DISC_CHECK_CAPABLE | DISC_CHECK_SPEAK
	target_type = NONE
	range = 8
	vitae_cost = 1
	multi_activate = TRUE
	cooldown_length = 5 TURNS
	duration_length = 2 TURNS
	hostile = TRUE
	aggravating = TRUE
	violates_masquerade = TRUE
	var/dementation_phrase
	var/successes


// DARKPACK TODO - frenzy. this power requires it

/*
Affected victims fly immediately into frenzy or a
blind fear like Rötschreck. Kindred or other creatures
capable of frenzy, such as Lupines, may make a frenzy
check or Rötschreck test (Storyteller’s choice as to how
they are affected) at +2 difficulty to resist the power.


The vampire using Voice of Madness must also test
for frenzy or Rötschreck upon invoking this power,
though his difficulty to resist is one lower than normal. If the initial roll to invoke this power is a failure,
however, the roll to resist the frenzy is one higher than
normal. If the roll to invoke this power is a botch, the
frenzy or Rötschreck response is automatic.
*/
/datum/discipline_power/dementation/voice_of_madness/pre_activation_checks(mob/living/target)
	successes = SSroll.storyteller_roll_datum(owner, difficulty = 7, applic_stats = list(STAT_MANIPULATION, STAT_EMPATHY), numerical = TRUE)
	if(successes >= 0)
		dementation_phrase = tgui_input_text(owner, "Что вы скажете, чтобы обратить окружающих в бегство?")
		if(!dementation_phrase)
			to_chat(owner, span_warning("Чтобы применить эту силу, нужно что-то сказать."))
			return FALSE
		return TRUE
	if(successes <= 0) // failure or botch, see above comment
		return FALSE



/datum/discipline_power/dementation/voice_of_madness/activate(mob/living/carbon/human/target)
	. = ..()
	var/attack_text = spooky_font_replace(dementation_phrase)
	owner.say(attack_text, spans = list("bold", "singing"))
	var/list/potential_targets = list()
	for(var/mob/living/carbon/human/hearer in (get_hearers_in_view(8, owner) - owner))
		if(HAS_TRAIT(hearer, TRAIT_DEAF) || IS_UNCONSCIOUS_OR_CRIT(hearer))
			continue
		potential_targets += hearer
	var/targets_affected = 0
	while(targets_affected < successes && length(potential_targets)) //affects one target per success
		var/mob/living/carbon/human/chosen = pick(potential_targets)
		potential_targets -= chosen
		targets_affected++
		log_combat(owner, chosen, "drove into fearful flight", addition = "with Dementation 'Voice of Madness' ([successes] successes vs difficulty 7), phrase: [dementation_phrase]") // CORVAX EDIT ADD
		chosen.emote("scream")
		GLOB.move_manager.move_away(moving = chosen, chasing = owner, max_dist = 10, timeout = (duration_length * 2), delay = chosen.cached_multiplicative_slowdown)

		chosen.remove_overlay(POWERS_LAYER)
		var/mutable_appearance/dementation_overlay = mutable_appearance('modular_darkpack/modules/powers/icons/dementation.dmi', "dementation", -POWERS_LAYER)
		dementation_overlay.pixel_z = 1
		chosen.overlays_standing[POWERS_LAYER] = dementation_overlay
		chosen.apply_overlay(POWERS_LAYER)
		addtimer(CALLBACK(src, PROC_REF(remove_dementation_overlay), chosen), duration_length)

/*
From V20:
Total Insanity
The vampire coaxes the madness from the deepest
recesses of their target’s mind, focusing it into an over-
whelming wave of insanity. This power has driven
countless victims, vampire and mortal alike, to unfor-
tunate ends.

System: The Kindred must gain their target’s undi-
vided attention for at least one full turn to enact this
power. The player spends a blood point and rolls Ma-
nipulation + Intimidation (difficulty of their victim’s
current Willpower points). If the roll is successful, the
victim is afflicted with five derangements of the Sto-
ryteller’s choice (see p. 290). The number of successes
determines the duration.
*/
//TOTAL INSANITY
/datum/discipline_power/dementation/total_insanity
	name = "Помрачение рассудка"
	desc = "Вытащите наружу самые тёмные стороны чужой души и ввергните жертву в полное безумие."
	level = 5
	vitae_cost = 1
	check_flags = DISC_CHECK_CAPABLE
	target_type = TARGET_HUMAN
	range = 7
	multi_activate = TRUE
	cooldown_length = 5 TURNS
	duration_length = 3 TURNS
	aggravating = TRUE
	hostile = TRUE
	var/mypower
	var/theirpower
	var/mob/living/carbon/human/attack_target

/datum/discipline_power/dementation/total_insanity/pre_activation_checks(mob/living/carbon/human/target)
	theirpower = target.st_get_stat(STAT_TEMPORARY_WILLPOWER)
	if(HAS_TRAIT(target, TRAIT_IRON_WILL))
		theirpower += 3
	if(HAS_TRAIT(owner, TRAIT_ENCHANTING_VOICE))
		theirpower -= 2
	mypower = SSroll.storyteller_roll_datum(owner, difficulty = theirpower, applic_stats = list(STAT_MANIPULATION, STAT_INTIMIDATION), numerical = TRUE)
	log_combat(owner, target, "rolled Dementation 'Total Insanity' on", addition = "([mypower] successes vs difficulty [theirpower][mypower <= 0 ? ", resisted" : ", forced [mypower] self-attacks"])") // CORVAX EDIT ADD
	if(mypower <= 0)
		to_chat(owner, span_warning("Разум [target.declent_ru(GENITIVE)] слишком силён, его не сломить!"))
		return FALSE
	return TRUE

/datum/discipline_power/dementation/total_insanity/proc/self_attack(iteration)
	if(QDELETED(attack_target)) // CORVAX EDIT ADD
		return // CORVAX EDIT ADD
	if(IS_UNCONSCIOUS_OR_CRIT(attack_target))
		return
	if(iteration <= 0)
		return
	attack_target.set_combat_mode(TRUE)
	var/obj/item/held_item = attack_target.get_active_held_item()
	if(held_item?.force)
		attack_target.ClickOn(attack_target)
	else
		if(held_item)
			attack_target.drop_all_held_items()
		attack_target.ClickOn(attack_target)
	addtimer(CALLBACK(src, PROC_REF(self_attack), iteration - 1), 1 SECONDS)

/datum/discipline_power/dementation/total_insanity/activate(mob/living/carbon/human/target)
	. = ..()
	attack_target = target
	attack_target.remove_overlay(POWERS_LAYER)
	var/mutable_appearance/dementation_overlay = mutable_appearance('modular_darkpack/modules/powers/icons/dementation.dmi', "dementation", -POWERS_LAYER)
	dementation_overlay.pixel_z = 1
	attack_target.overlays_standing[POWERS_LAYER] = dementation_overlay
	attack_target.apply_overlay(POWERS_LAYER)

	addtimer(CALLBACK(src, PROC_REF(self_attack), max(mypower)), 0) // attack_target will attack themselves n times equaling the caster's manipulation + intimidation subtracted by the attack_target's willpower
	attack_target.cause_hallucination( \
			get_random_valid_hallucination_subtype(/datum/hallucination/delusion/preset), \
			"total insanity", \
			duration = duration_length + (mypower SECONDS), \
			affects_us = FALSE, \
			affects_others = TRUE, \
			skip_nearby = FALSE, \
		)
	addtimer(CALLBACK(src, PROC_REF(remove_dementation_overlay), attack_target), duration_length + (mypower SECONDS))

// CORVAX EDIT ADD
/datum/discipline_power/dementation/total_insanity/remove_dementation_overlay(mob/living/carbon/human/target)
	. = ..()
	if(attack_target == target)
		attack_target = null
// CORVAX EDIT ADD END
