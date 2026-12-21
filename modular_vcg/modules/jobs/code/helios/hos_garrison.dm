// Crimson Grid Addition: Helios Overnight Services Addition for a Corax faction that works as a investigative agency

/datum/job/vampire/hos_garrison
	title = JOB_HOS_GARRISON
	faction = FACTION_HOS
	total_positions = 5
	spawn_positions = 5
	supervisors = SUPERVISOR_CORAX_HOS
	config_tag = "JOB_HOS_GARRISON"
	job_flags = CITY_JOB_FLAGS
	outfit = /datum/outfit/job/vampire/hos_garrison

	display_order = JOB_DISPLAY_ORDER_HOS_GARRISON
	exp_required_type_department = EXP_TYPE_HOS
	departments_list = list(
		/datum/job_department/hos,
	)

	tgui_icon = FA_ICON_CROW

	allowed_splats = list(SPLAT_CORAX, SPLAT_KINFOLK)
	description = "Вы — оперативник «Ночной службы Гелиос»: собираете разведданные для клиентов и выступаете в роли частного детектива. Ваша обязанность — служить под началом вышестоящих и действовать как одна семья в составе «Ночной службы Гелиос». Прежде всего вы присягнули Гнезду, расположенному на крыше «Ночной службы Гелиос», и обязаны защищать его ценой жизни."
	minimum_masquerade = 3

/datum/outfit/job/vampire/hos_garrison
	name = JOB_HOS_GARRISON
	jobtype = /datum/job/vampire/hos_garrison
	uniform = /obj/item/clothing/under/vampire/turtleneck_navy
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	l_pocket = /obj/item/smartphone/hos_garrison
	r_pocket = /obj/item/vamp/keys/hos
	backpack_contents = list(
		/obj/item/card/credit=1,
		/obj/item/phone_book=1,
		/obj/item/flashlight/seclite=1,
		/obj/item/restraints/handcuffs = 1,
	)
