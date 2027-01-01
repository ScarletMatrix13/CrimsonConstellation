#define DOAFTER_SOURCE_MATRIX "doafter_matrix"

/turf/closed/indestructible/the_matrix
	name = "matrix"
	desc = "Самоубийство - не выход..."
	icon = 'modular_darkpack/modules/matrix/icons/matrix.dmi'
	icon_state = "matrix"

/turf/closed/indestructible/the_matrix/attack_hand(mob/user)
	. = ..()
	if(!user.client)
		return FALSE
	if(!do_after(user, 10 SECONDS, src, interaction_key = DOAFTER_SOURCE_MATRIX))
		return FALSE
	matrix_mob(user, src)
	return TRUE

/obj/the_matrix
	name = "matrix (deprecated)"
	desc = "Самоубийство - не выход... Это старая, плохая версия матрицы. Если вы это читаете, попросите маппера заменить её на турф."
	icon = 'modular_darkpack/modules/matrix/icons/matrix.dmi'
	icon_state = "matrix"
	layer = ABOVE_NORMAL_TURF_LAYER
	anchored = TRUE
	opacity = TRUE
	density = TRUE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF | FREEZE_PROOF

/obj/the_matrix/Initialize(mapload)
	. = ..()
	log_mapping("A deprecated matrix obj was created at [loc.x], [loc.y], [loc.z]. Please replace this with the new filepath, [/turf/closed/indestructible/the_matrix::type].")

/obj/the_matrix/attack_hand(mob/user)
	. = ..()
	if(!user.client)
		return FALSE
	if(!do_after(user, 10 SECONDS, src, interaction_key = DOAFTER_SOURCE_MATRIX))
		return FALSE
	matrix_mob(user, src)
	return TRUE

ADMIN_VERB_AND_CONTEXT_MENU(matrix_mob_verb, R_ADMIN, "Matrix Mob", "Matrix (despawn) a mob.", ADMIN_CATEGORY_SECOND_CITY, /mob/living)
	VERB_ARG_TYPED(target, VERB_ARG_TYPE_MOB, VERB_ARG_SOURCE_WORLD, /mob/living)

	var/confirm = tgui_alert(user, "Are you sure you want to matrix this mob?", "Confirm", list("Yes", "No"))
	if(confirm != "Yes")
		return

	var/turf/target_turf = get_turf(target)
	var/message = "[key_name(user)] has matrixed [key_name(target)] ([target.type]) at [AREACOORD(target_turf)]" // CORVAX EDIT CHANGE
	message_admins(message)
	log_admin(message)

	matrix_mob(target)
	BLACKBOX_LOG_ADMIN_VERB("Matrix Mob")

/proc/matrix_mob(mob/living/despawning_mob)
	message_admins("[ADMIN_LOOKUP(despawning_mob)] has exited through the matrix.")
	despawning_mob.log_message("has exited through the matrix", LOG_GAME) // CORVAX EDIT CHANGE

	GLOB.manifest.remove(despawning_mob.real_name)

	SSjob.FreeRole(despawning_mob)

	GLOB.joined_player_list -= despawning_mob.ckey

	SSmasquerade.matrix_masquerade_breacher(despawning_mob, TRUE)
	despawning_mob.client?.prefs?.save_character()
	despawning_mob.ghostize(FALSE)
	QDEL_NULL(despawning_mob)

#undef DOAFTER_SOURCE_MATRIX
