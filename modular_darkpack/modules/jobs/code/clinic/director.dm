/datum/job/vampire/clinic_director
	title = JOB_CLINIC_DIRECTOR
	faction = FACTION_CITY
	total_positions = 1
	spawn_positions = 1
	supervisors = "администратором больницы"
	config_tag = "CLINIC_DIRECTOR"
	outfit = /datum/outfit/job/vampire/clinic_director
	job_flags = CITY_JOB_FLAGS

	exp_required_type_department = EXP_TYPE_CLINIC
	exp_requirements = EXP_REQ_HEAD
	desensitized_base = DESENSITIZED_THRESHOLD // CRIMSON EDIT ADDITION - JOB MOOD
	display_order = JOB_DISPLAY_ORDER_CLINICS_DIRECTOR
	departments_list = list(
		/datum/job_department/clinic,
	)

	tgui_icon = FA_ICON_USER_MD
	description = "Следите, чтобы клиника Святого Иоанна работала без сбоев. Запасайте кровь, помогая смертным пациентам."
	allowed_splats = list(SPLAT_KINDRED, SPLAT_GHOUL, SPLAT_NONE)
	allowed_clans = list(VAMPIRE_CLAN_HEALER_SALUBRI, VAMPIRE_CLAN_MALKAVIAN, VAMPIRE_CLAN_DOMINATE_MALKAVIAN, VAMPIRE_CLAN_BANU_HAQIM_VIZIER)

/datum/outfit/job/vampire/clinic_director
	name = JOB_CLINIC_DIRECTOR
	jobtype = /datum/job/vampire/clinic_director

	ears = /obj/item/radio/headset/darkpack
	id = /obj/item/card/clinic/director
	uniform = /obj/item/clothing/under/vampire/nurse
	shoes = /obj/item/clothing/shoes/vampire/white
	suit =  /obj/item/clothing/suit/vampire/labcoat/director
	gloves = /obj/item/clothing/gloves/vampire/latex
	neck = /obj/item/clothing/neck/stethoscope // CORVAX EDIT ADD - MEDICAL_EXAMINATION
	l_pocket = /obj/item/smartphone/clinic_director
	r_pocket = /obj/item/vamp/keys/clinics_director
	backpack_contents = list(/obj/item/card/credit = 1, /obj/item/storage/medkit/darkpack/doctor=1, /obj/item/clothing/head/utility/head_mirror=1, /obj/item/reflexhammer=1) // CORVAX EDIT CHANGE - MEDICAL_EXAMINATION. ORIGINAL: backpack_contents = list(/obj/item/card/credit=1, /obj/item/storage/medkit/darkpack/doctor=1)

	backpack = /obj/item/storage/backpack
	satchel = /obj/item/storage/backpack/satchel
	duffelbag = /obj/item/storage/backpack/duffelbag

	skillchips = list(/obj/item/skillchip/entrails_reader)
