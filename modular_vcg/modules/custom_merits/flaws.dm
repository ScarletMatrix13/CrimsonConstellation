/datum/quirk/darkpack/forked_tongue
	name = "Forked Tongue"
	ru_name = "Раздвоенный язык"
	desc = "У вас раздвоенный язык, поэтому звук \"с\" вы произносите с шипением."
	icon = FA_ICON_S
	value = -1
	allowed_splats = list(SPLAT_KINDRED)
	included_clans = list(VAMPIRE_CLAN_SETITE, VAMPIRE_CLAN_WARRIOR_SETITE, VAMPIRE_CLAN_TLACIQUE)
	/// The original tongue from before the forked one was applied
	var/obj/item/organ/old_organ

/datum/quirk/darkpack/forked_tongue/add_unique(client/client_source)
	var/mob/living/carbon/human/human_holder = quirk_holder
	old_organ = human_holder.get_organ_slot(ORGAN_SLOT_TONGUE)
	var/obj/item/organ/tongue/lizard/forked = new
	forked.Insert(human_holder, special = TRUE)
	if(old_organ)
		old_organ.moveToNullspace()
		STOP_PROCESSING(SSobj, old_organ)

/datum/quirk/darkpack/forked_tongue/remove()
	if(old_organ)
		old_organ.Insert(quirk_holder, special = TRUE)
	old_organ = null

/datum/quirk/darkpack/permafangs/fake
	name = "Cosmetic Fangs"
	ru_name = "Бутафорские клыки"
	desc = "Вы подпилили зубы или носите накладки, и теперь кажется, что у вас во рту клыки. Многие сочтут это экзотикой или причудой, но кое-кто из суеверных увидит в них нечто большее..."
	value = -1
	gain_text = span_notice("Вы чувствуете, как ваши зубы заостряются")
	lose_text = span_notice("Вы чувствуете, как зубы снова становятся обычными.")
	allowed_splats = list(SPLAT_NONE, SPLAT_GHOUL)
	failure_message = "Вы чувствуете, как зубы снова становятся обычными."

/datum/quirk/darkpack/wyrmtainted_trait/not_kinfolk
	name = "Wyrmtainted (Non-Kinfolk)"
	value = -1
	allowed_splats = list(SPLAT_NONE, SPLAT_GHOUL)

/datum/quirk/darkpack/addict
	name = "Addict"
	ru_name = "Зависимый"
	desc = "Вы зависимы от чего-то, чего не существует. Страдайте."
	abstract_type = /datum/quirk/darkpack/addict
	quirk_flags = QUIRK_PROCESSES
	no_process_traits = list(TRAIT_LIVERLESS_METABOLISM)
	forbidden_splats = list(SPLAT_KINDRED)
	var/datum/reagent/reagent_type //!If this is defined, reagent_id will be unused and the defined reagent type will be instead.
	var/datum/reagent/reagent_instance //! actual instanced version of the reagent
	var/process_interval = 30 SECONDS //! how frequently the quirk processes
	COOLDOWN_DECLARE(next_process) //! ticker for processing

/datum/quirk/darkpack/addict/add(client/client_source)
	var/mob/living/carbon/human/human_holder = quirk_holder
	reagent_instance = new reagent_type()
	for(var/addiction in reagent_instance.addiction_types)
		human_holder.last_mind?.add_addiction_points(addiction, 1000)

/datum/quirk/darkpack/addict/process(seconds_per_tick)
	if(!COOLDOWN_FINISHED(src, next_process))
		return
	COOLDOWN_START(src, next_process, process_interval)
	var/mob/living/carbon/human/human_holder = quirk_holder
	var/deleted = QDELETED(reagent_instance)
	if(deleted)
		reagent_instance = new reagent_type()
	var/missing_addiction = FALSE
	for(var/addiction_type in reagent_instance.addiction_types)
		if(!LAZYACCESS(human_holder.last_mind?.active_addictions, addiction_type))
			missing_addiction = TRUE
	if(deleted || missing_addiction)
		to_chat(quirk_holder, span_danger("Вы думали, что завязали, но чувствуете, что возвращаетесь к старым вредным привычкам.."))
		for(var/addiction in reagent_instance.addiction_types)
			human_holder.last_mind?.add_addiction_points(addiction, 1000) ///Max that shit out

/datum/quirk/darkpack/addict/smoker
	name = "Smoker"
	ru_name = "Курильщик"
	desc = "Иногда вам просто очень хочется покурить. Вероятно, это не лучшим образом сказывается на ваших лёгких."
	icon = FA_ICON_SMOKING
	value = -2
	gain_text = span_danger("Прямо сейчас вам бы очень не помешало покурить.")
	lose_text = span_notice("Вы больше не чувствуете такой сильной тяги к никотину.")
	medical_record_text = "У пациента выявлена никотиновая зависимость."
	mob_trait = TRAIT_SMOKER
	reagent_type = /datum/reagent/drug/nicotine

/datum/quirk/darkpack/addict/alcoholic
	name = "Alcoholic"
	ru_name = "Алкоголик"
	desc = "Вы просто не можете жить без алкоголя. Ваша печень — это машина, превращающая этанол в ацетальдегид."
	icon = FA_ICON_WINE_GLASS
	value = -2
	gain_text = span_danger("Вам очень хочется выпить.")
	lose_text = span_notice("Алкоголь больше не кажется вам таким соблазнительным.")
	medical_record_text = "У пациента выявлена алкогольная зависимость."
	mob_trait = TRAIT_HEAVY_DRINKER
	reagent_type = /datum/reagent/consumable/ethanol

/datum/quirk/darkpack/undedicated
	name = "Undedicated"
	desc = "Whether you're a cub, fledgling, or for some other reason, you haven't performed the Rite of Talisman Dedication. Upon shifting, your clothing is damaged and your equipped items are dropped."
	ttrpg_sources = list(/datum/source_book/wta20 = 211)
	value = -3
	icon = FA_ICON_SHIRT
	allowed_splats = SPLAT_SHIFTERS
	quirk_flags = QUIRK_HIDE_FROM_SCAN

/datum/quirk/darkpack/undedicated/add(client/client_source)
	var/datum/splat/werewolf/shifter/shifter_splat = get_shifter_splat(quirk_holder)
	if(shifter_splat)
		REMOVE_TRAIT(quirk_holder, TRAIT_RITE_OF_TALISMAN_DEDICATION, shifter_splat.id)
