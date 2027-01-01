#define DOAFTER_SOURCE_CAR "doafter_car"
#define CAR_TANK_MAX 1000
#define CAR_TURF_CROSS_OFFSET 8

/obj/effect/temp_visual/car
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	layer = BELOW_MOB_LAYER
	duration = 0.5 SECONDS

/obj/effect/temp_visual/telegraphing/car
	icon_state = "target_circle"
	duration = 0.5 SECONDS

/datum/looping_sound/car_engine
	volume = 60
	start_sound = 'modular_darkpack/modules/cars/sounds/start.ogg'
	start_length = 2 SECONDS
	mid_sounds = list('modular_darkpack/modules/cars/sounds/work.ogg')
	mid_length = 1.1 SECONDS
	end_sound = 'modular_darkpack/modules/cars/sounds/stop.ogg'
	volume = 15 // CorvaxGrid +ears | 15<100

/obj/car_trunk
	name = "car trunk"
	desc = "И как он оказался вне машины."

// CRIMSON EDIT ADDITION START - Scooter
/// Holds a visible rider so we can control its offset and layer without touching the mob itself.
/obj/effect/car_rider_holder
	name = "rider"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	// Don't inherit the car's grey "broken" tint or alpha
	appearance_flags = parent_type::appearance_flags | RESET_COLOR | RESET_ALPHA

/// Draws the parts that sit over the rider. A vis_contents sibling of the rider holder, so the two sort by layer alone.
/obj/effect/car_front_holder
	name = "front"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
// CRIMSON EDIT ADDITION END

/datum/storage/car
	animated = FALSE
	max_slots = 40
	max_total_storage = 100
	max_specific_storage = WEIGHT_CLASS_HUGE
	insert_on_attack = FALSE
	click_alt_open = FALSE

/datum/storage/car/New(atom/parent, max_slots, max_specific_storage, max_total_storage, rustle_sound, remove_rustle_sound)
	. = ..()
	set_locked(STORAGE_FULLY_LOCKED)

/datum/storage/car/limo
	max_slots = 45

/datum/storage/car/truck
	max_slots = 100
	max_total_storage = 200
	max_specific_storage = WEIGHT_CLASS_GIGANTIC

/datum/storage/car/van
	max_slots = 60
	max_specific_storage = WEIGHT_CLASS_GIGANTIC

/obj/darkpack_car
	name = "car"
	desc = "Отвези меня домой, просёлочная дорога..."
	icon_state = "2"
	icon = 'modular_darkpack/modules/cars/icons/cars.dmi'
	anchored = TRUE
	layer = CAR_LAYER
	density = TRUE
	resistance_flags = UNACIDABLE | ACID_PROOF | FREEZE_PROOF
	throwforce = 150


	MAP_SWITCH(pixel_w = -32, pixel_x = -32)
	MAP_SWITCH(pixel_z = -32, pixel_y = -32)

	animate_movement = NO_STEPS
	set_dir_on_move = FALSE

	light_system = OVERLAY_LIGHT_DIRECTIONAL
	light_color = COLOR_LIGHT_ORANGE
	light_range = 6
	light_power = 1
	light_on = FALSE

	var/movement_vector = 0 //0-359 degrees
	/// Pixels per second along movement_vector, negative when reversing.
	var/speed = 0
	/// Last direction the driver held, from relaymove.
	var/input_dir = NONE
	var/last_input_time = 0
	var/last_process = 0
	/// Exact position inside the tile in pixels. pixel_x/y get truncated to whole pixels, so movement is tracked here instead.
	var/offset_x = 0
	var/offset_y = 0
	/// How far ahead of the car the riders' cameras are shifted, in pixels.
	var/camera_lead_x = 0
	var/camera_lead_y = 0

	max_integrity = 400
	integrity_failure = 0.25
	var/broken = FALSE

	var/image/headlight_image
	var/headlight_on = FALSE

	var/mob/living/driver
	var/datum/weakref/last_driver // CORVAX EDIT ADD - blamed in the logs when the car hits someone with nobody at the wheel
	var/list/passengers = list()
	var/max_passengers = 3

	var/stage = 1
	var/on = FALSE
	var/locked = TRUE
	var/lockpick_difficulty = 6
	var/access = "none"

	var/car_storage_type = /datum/storage/car
	var/obj/car_trunk/trunk

	var/exploded = FALSE
	var/beep_sound = 'modular_darkpack/modules/cars/sounds/beep.ogg'

	var/gas = CAR_TANK_MAX

	/// If we provide extra debug information like path indicators
	var/debug_car = FALSE

	var/grant_car_keys = FALSE

	/// sound loop for the engine
	var/datum/looping_sound/car_engine/engine_sound_loop

	// CRIMSON EDIT ADDITION START - Scooter
	/// Pixel offset used to center the sprite on the turf: -(icon_size - 32) / 2
	var/visual_offset = 0

	/// If FALSE, riders can get in and be pulled out even while the vehicle is locked.
	var/lock_blocks_entry = TRUE
	/// If TRUE, occupants stay drawn on the vehicle instead of being hidden inside it.
	var/occupants_visible = FALSE

	/// Icon state for the body, saved because icon_state itself becomes "empty"
	var/body_icon_state
	/// Greyscale body paint (under rider). Tinted by paint_color.
	var/paint_overlay_state
	/// Non-painted details drawn over the rider (handlebar clamp, fork, etc.)
	var/front_overlay_state
	/// Greyscale paint that draws over the rider (front fender, headlight shroud). Tinted by paint_color.
	var/front_paint_overlay_state
	/// Color applied to the greyscale paint overlays.
	var/paint_color = "#ffffff"
	/// The overlays currently applied by update_vehicle_overlays()
	var/list/vehicle_overlays = list()

	/// Layer offsets above CAR_LAYER. Order is body < rider < front.
	var/rider_layer_offset = 0.1
	var/front_layer_offset = 0.2
	/// Where the rider sits relative to the vehicle origin
	var/rider_pixel_x = 0
	var/rider_pixel_y = 0
	/// rider mob -> holder object
	var/list/rider_holders = list()
	/// Holder drawing the front parts over the rider
	var/obj/effect/car_front_holder/front_holder

	/// Lower divisor = sharper turns at low speed. min_turn_speed only applies while moving.
	var/turn_speed_divisor = 10
	var/min_turn_speed = 0
	var/max_turn_speed = 3

	/// Top speed in speed_in_pixels units, multiplied by stage. 64 is the old fixed value.
	var/max_speed = 64
	/// Impacts at or above this speed (speed_in_pixels / 4) throw occupants out of the vehicle. 0 = never.
	var/eject_speed_threshold = 0
	// CRIMSON EDIT ADDITION END

	COOLDOWN_DECLARE(impact_delay)
	COOLDOWN_DECLARE(beep_cooldown)
	COOLDOWN_DECLARE(hit_cooldown)
	COOLDOWN_DECLARE(smoke_cooldown)
	COOLDOWN_DECLARE(drive_sound_cooldown)

/obj/darkpack_car/Initialize(mapload)
	. = ..()
	engine_sound_loop = new(src)

	trunk = new(src)
	create_storage(storage_type = car_storage_type)
	atom_storage.set_real_location(trunk)

	if(access == "none")
		grant_car_keys = TRUE
		access = "[rand(1,9999999)]"
		AddComponent(/datum/component/door_ownership)

	if(mapload)
		GLOB.city_door_lock_ids |= access

	// DARKPACK TODO - see about reimplementing this sprite for cars
	/*
	headlight_image = new(src)
	headlight_image.icon = 'icons/effects/light_overlays/light_cone_car.dmi'
	headlight_image.icon_state = "light"
	headlight_image.pixel_x = -64
	headlight_image.pixel_y = -64
	headlight_image.layer = O_LIGHTING_VISUAL_LAYER
	headlight_image.plane = O_LIGHTING_VISUAL_PLANE
	headlight_image.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	headlight_image.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	//headlight_image.vis_flags = NONE
	headlight_image.alpha = 110
	*/

	gas = rand(100, CAR_TANK_MAX)
	movement_vector = dir2angle(dir)

	// CRIMSON EDIT ADDITION START - Scooter
	body_icon_state = icon_state
	update_vehicle_overlays()
	icon_state = "empty"
	// CRIMSON EDIT ADDITION END


	var/static/list/loc_connections = list(
		COMSIG_ATOM_MAGICALLY_UNLOCKED = PROC_REF(on_magic_unlock),
	)
	AddElement(/datum/element/connect_loc, loc_connections)

/obj/darkpack_car/Destroy()
	STOP_PROCESSING(SScarpool, src)
	QDEL_NULL(engine_sound_loop)
	QDEL_NULL(trunk)
	empty_car()
	QDEL_NULL(front_holder) // CRIMSON EDIT ADDITION - Scooter
	. = ..()

// CRIMSON EDIT ADDITION START - Scooter
/obj/darkpack_car/AllowClick()
	return TRUE

/// Builds one overlay image, optionally tinted. Draws in order added, on the car's own layer.
/obj/darkpack_car/proc/make_part_overlay(state, tint)
	var/image/overlay_image = image(icon = icon, icon_state = state, pixel_x = visual_offset, pixel_y = visual_offset)
	if(tint)
		overlay_image.color = tint
	return overlay_image

/// Rebuilds the body and paint overlays (under the rider), then the front holder (over the rider).
/obj/darkpack_car/proc/update_vehicle_overlays()
	cut_overlay(vehicle_overlays)
	vehicle_overlays = list()
	vehicle_overlays += make_part_overlay(body_icon_state)
	if(paint_overlay_state)
		vehicle_overlays += make_part_overlay(paint_overlay_state, paint_color)
	add_overlay(vehicle_overlays)
	update_front_holder()

/obj/darkpack_car/proc/update_front_holder()
	if(!front_overlay_state && !front_paint_overlay_state)
		return
	if(!front_holder)
		front_holder = new()
		vis_contents += front_holder
	front_holder.plane = plane
	front_holder.layer = CAR_LAYER + front_layer_offset
	front_holder.cut_overlays()
	if(front_overlay_state)
		front_holder.add_overlay(make_part_overlay(front_overlay_state))
	if(front_paint_overlay_state)
		front_holder.add_overlay(make_part_overlay(front_paint_overlay_state, paint_color))

/obj/darkpack_car/proc/set_paint_color(new_color)
	paint_color = new_color
	update_vehicle_overlays()

/// Draws a rider on top of the vehicle through a holder object, between the body and front layers.
/obj/darkpack_car/proc/show_occupant(mob/living/rider)
	var/obj/effect/car_rider_holder/holder = new()
	holder.plane = plane
	holder.layer = CAR_LAYER + rider_layer_offset
	holder.pixel_x = rider_pixel_x
	holder.pixel_y = rider_pixel_y
	holder.setDir(dir)
	rider.vis_flags |= (VIS_INHERIT_DIR | VIS_INHERIT_LAYER)
	holder.vis_contents += rider
	vis_contents += holder
	rider_holders[rider] = holder

/obj/darkpack_car/proc/hide_occupant(mob/living/rider)
	var/obj/effect/car_rider_holder/holder = rider_holders[rider]
	if(!holder)
		return
	holder.vis_contents -= rider
	vis_contents -= holder
	rider_holders -= rider
	rider.vis_flags &= ~(VIS_INHERIT_DIR | VIS_INHERIT_LAYER)
	qdel(holder)
// CRIMSON EDIT ADDITION END

/obj/darkpack_car/click_alt(mob/user)
	// CORVAX EDIT START
	var/obj/item/held_item = user.get_active_held_item()
	if(istype(held_item, /obj/item/vamp/keys) && !istype(held_item, /obj/item/vamp/keys/hack) && try_keys_trunk(user, held_item))
		return CLICK_ACTION_SUCCESS
	// CORVAX EDIT END

	var/list/radial_menu_options = list(
		"Открыть багажник" = icon('modular_darkpack/modules/cars/icons/car_actions.dmi', "baggage"),
	)
	var/list/passanger_map = list()
	for(var/mob/living/guy in (passengers + driver))
		var/guy_name = guy.name
		radial_menu_options[guy_name] = image(icon = guy, icon_state = guy)
		passanger_map[guy_name] = guy

	var/pick = show_radial_menu(user, src, radial_menu_options, require_near = TRUE)
	if(!pick)
		return

	if(pick == "Открыть багажник")
		atom_storage.open_storage(user)
		return CLICK_ACTION_SUCCESS

	if(locked && lock_blocks_entry) // CRIMSON EDIT CHANGE - Original: if(locked)
		to_chat(user, span_warning("Двери [declent_ru(GENITIVE)] заперты!"))
		return CLICK_ACTION_BLOCKING
	var/mob/living/occupent = passanger_map[pick]
	if(!occupent)
		return CLICK_ACTION_BLOCKING

	user.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] пытается вытащить кого-то из [declent_ru(GENITIVE)]!"), \
		span_warning("Вы пытаетесь вытащить [occupent.declent_ru(ACCUSATIVE)] из [declent_ru(GENITIVE)]..."))
	if(do_after(user, 5 SECONDS, src, interaction_key = DOAFTER_SOURCE_CAR))
		user.visible_message(span_warning("[capitalize(user.declent_ru(NOMINATIVE))] вытаскивает [occupent.declent_ru(ACCUSATIVE)] из [declent_ru(GENITIVE)]."), \
			span_warning("Вы вытаскиваете [occupent.declent_ru(ACCUSATIVE)] из [declent_ru(GENITIVE)]."))
		empty_occupant(occupent)
		log_combat(user, occupent, "pulled out of", src) // CORVAX EDIT ADD
		return CLICK_ACTION_SUCCESS
	else
		to_chat(user, span_warning("Вытащить [occupent.declent_ru(ACCUSATIVE)] из [declent_ru(GENITIVE)] не удалось."))

/obj/darkpack_car/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/gas_can))
		return try_refuel(user, tool) ? ITEM_INTERACT_SUCCESS : ITEM_INTERACT_BLOCKING
	if(istype(tool, /obj/item/melee/vamp/tire))
		return try_repair(user, tool) ? ITEM_INTERACT_SUCCESS : ITEM_INTERACT_BLOCKING
	if(istype(tool, /obj/item/vamp/keys/hack))
		return try_lockpick(user, tool) ? ITEM_INTERACT_SUCCESS : ITEM_INTERACT_BLOCKING
	if(istype(tool, /obj/item/vamp/keys))
		return try_keys(user, tool) ? ITEM_INTERACT_SUCCESS : ITEM_INTERACT_BLOCKING
	return NONE

/obj/darkpack_car/proc/try_refuel(mob/living/user, obj/item/gas_can/can_used)
	if(can_used.stored_gasoline && gas < CAR_TANK_MAX && isturf(user.loc))
		if(do_after(user, 5 SECONDS, src, interaction_key = DOAFTER_SOURCE_CAR))
			var/gas_to_transfer = min(CAR_TANK_MAX-gas, min(CAR_TANK_MAX, max(1, can_used.stored_gasoline)))
			can_used.stored_gasoline = max(0, can_used.stored_gasoline-gas_to_transfer)
			gas = min(CAR_TANK_MAX, gas+gas_to_transfer)
			to_chat(user, span_notice("Вы заливаете в бак [declent_ru(GENITIVE)] [gas_to_transfer] ед. топлива."))
			playsound(loc, 'modular_darkpack/master_files/sounds/effects/gas_fill.ogg', 25, TRUE)

/obj/darkpack_car/proc/try_repair(mob/living/user, obj/item/tool)
	if(atom_integrity >= max_integrity)
		to_chat(user, span_notice("[capitalize(declent_ru(NOMINATIVE))] в ремонте не нуждается."))
		return

	var/time_to_repair = (max_integrity - atom_integrity) / 4 //Repair 4hp for every second spent repairing
	var/start_time = world.time

	user.visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] принимается чинить [declent_ru(ACCUSATIVE)]..."), \
		span_notice("Вы принимаетесь чинить [declent_ru(ACCUSATIVE)]. Можно остановиться в любой момент, тогда ремонт выйдет частичным."))
	if(do_after(user, time_to_repair SECONDS, src, interaction_key = DOAFTER_SOURCE_CAR))
		atom_integrity = max_integrity
		playsound(src, 'modular_darkpack/master_files/sounds/effects/repair.ogg', 50, TRUE)
		user.visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] чинит [declent_ru(ACCUSATIVE)]."), \
			span_notice("Вы выправляете все вмятины на [declent_ru(PREPOSITIONAL)]."))
		color = "#ffffff"
		return TRUE
	else
		repair_damage((world.time - start_time) * 2 / 5) //partial repair
		playsound(src, 'modular_darkpack/master_files/sounds/effects/repair.ogg', 50, TRUE)
		user.visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] чинит [declent_ru(ACCUSATIVE)]."), \
			span_notice("Вы выправляете часть вмятин на [declent_ru(PREPOSITIONAL)]."))
		color = "#ffffff"
		return TRUE

/obj/darkpack_car/proc/try_lockpick(mob/living/user, obj/item/tool)
	if(!locked)
		to_chat(user, span_warning("Замок [declent_ru(GENITIVE)] и так открыт."))
		return
	for(var/mob/living/carbon/human/npc/police/P in oviewers(DEFAULT_SIGHT_DISTANCE, src))
		P.Aggro(user)
	user.log_message("tried lockpicking [src]", LOG_GAME) // CORVAX EDIT CHANGE
	var/total_lockpicking = user.st_get_stat(STAT_LARCENY)
	if(CONFIG_GET(flag/punishing_zero_dots) && total_lockpicking < 1)
		to_chat(user, span_warning("И как это вообще делается...?"))
	if(do_after(user, 1 TURNS, src, interaction_key = DOAFTER_SOURCE_CAR))
		if(!locked)
			return
		var/datum/storyteller_roll/lockpick/our_roll = new()
		our_roll.difficulty = lockpick_difficulty
		switch(our_roll.st_roll(user, src, using_item = tool))
			if(ROLL_SUCCESS)
				to_chat(user, span_notice("Вам удаётся вскрыть замок [declent_ru(GENITIVE)]."))
				playsound(src, 'modular_darkpack/modules/cars/sounds/open.ogg', 50, TRUE)
				locked = FALSE
				user.log_message("lockpicked [src]", LOG_GAME) // CORVAX EDIT ADD
				if(initial(access) == "none") //Stealing a car with no keys assigned to it is basically robbing a random person and not an organization
					if(ishuman(user))
						var/mob/living/carbon/human/H = user
						SEND_SIGNAL(H, COMSIG_PATH_HIT, -1, 6, FALSE)
				return TRUE
			if(ROLL_FAILURE)
				to_chat(user, span_warning("Вскрыть замок [declent_ru(GENITIVE)] не удалось."))
				return
			if(ROLL_BOTCH)
				to_chat(user, span_warning("Отмычка сломалась!"))
				qdel(tool)
				if(COOLDOWN_FINISHED(src, beep_cooldown))
					playsound(src, 'modular_darkpack/modules/cars/sounds/signal.ogg', 50, FALSE)
					COOLDOWN_START(src, beep_cooldown, 7 SECONDS)
				return
	else
		to_chat(user, span_warning("Вскрыть замок [declent_ru(GENITIVE)] не удалось."))
		return

/obj/darkpack_car/proc/try_keys(mob/living/user, obj/item/vamp/keys/key_used)
	if(key_used.accesslocks)
		for(var/i in key_used.accesslocks)
			if(i == access)
				to_chat(user, span_notice("Вы [locked ? "отпираете" : "запираете"] [declent_ru(ACCUSATIVE)]."))
				playsound(src, 'modular_darkpack/modules/cars/sounds/open.ogg', 50, TRUE)
				locked = !locked
				return TRUE

// CORVAX EDIT START
/obj/darkpack_car/proc/try_keys_trunk(mob/living/user, obj/item/vamp/keys/key_used)
	if(key_used.accesslocks)
		for(var/i in key_used.accesslocks)
			if(i == access)
				var/datum/storage/trunk_datum = atom_storage
				var/was_locked = trunk_datum.locked
				trunk_datum.set_locked(was_locked ? STORAGE_NOT_LOCKED : STORAGE_FULLY_LOCKED)
				to_chat(user, span_notice("Вы [was_locked ? "отпираете" : "запираете"] багажник [declent_ru(GENITIVE)]."))
				playsound(src, 'modular_darkpack/master_files/sounds/effects/door/door.ogg', 50, TRUE)
				if(was_locked)
					trunk_datum.open_storage(user)
				return TRUE
// CORVAX EDIT END

/obj/darkpack_car/attackby(obj/item/I, mob/living/user, params)
	. = ..()
	if(I.force)
		for(var/mob/living/L in src)
			if(prob(50))
				L.apply_damage(round(I.force/2), I.damtype, pick(BODY_ZONE_HEAD, BODY_ZONE_CHEST))

		if(!driver && !length(passengers) && COOLDOWN_FINISHED(src, beep_cooldown) && locked)
			COOLDOWN_START(src, beep_cooldown, 7 SECONDS)
			playsound(src, 'modular_darkpack/modules/cars/sounds/signal.ogg', 50, FALSE)
			for(var/mob/living/carbon/human/npc/police/P in oviewers(DEFAULT_SIGHT_DISTANCE, src))
				P.Aggro(user)

		if(prob(10) && locked)
			playsound(src, 'modular_darkpack/modules/cars/sounds/open.ogg', 50, TRUE)
			locked = FALSE

/obj/darkpack_car/attack_hand(mob/user)
	. = ..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.combat_mode && H.st_get_stat(STAT_STRENGTH) > 6)
			var/atom/throw_target = get_edge_target_turf(src, user.dir)
			playsound(get_turf(src), 'modular_darkpack/modules/cars/sounds/bump.ogg', 100, FALSE)
			take_damage(10)
			log_combat(user, src, "threw")
			throw_at(throw_target, rand(4, 6), 4, user)
			return TRUE

/obj/darkpack_car/bullet_act(obj/projectile/P, def_zone, piercing_hit = FALSE)
	. = ..()
// CRIMSON EDIT START - Car Occupant Bullet Hits
//	for(var/mob/living/L in src)
//		if(prob(50))
//			L.apply_damage(P.damage, P.damage_type, pick(BODY_ZONE_HEAD, BODY_ZONE_CHEST))
	var/list/mob/living/occupants = list()
	for(var/mob/living/occupant in src)
		occupants += occupant
	// First hit: 50% plus 10% per extra occupant, capped at 75%. Each hit halves the chance of hitting another occupant.
	var/hit_chance = min(50 + 10 * (length(occupants) - 1), 75)
	while(length(occupants) && prob(hit_chance))
		var/mob/living/hit_occupant = pick_n_take(occupants)
		var/hit_zone = pick(BODY_ZONE_HEAD, BODY_ZONE_CHEST)
		hit_occupant.apply_damage(P.damage, P.damage_type, hit_zone, hit_occupant.check_projectile_armor(hit_zone, P))
		hit_chance /= 2
// CRIMSON EDIT END - Car Occupant Bullet Hits

/obj/darkpack_car/examine(mob/user)
	. = ..()
	if(user.loc == src)
		. += "<b>Топливо</b>: [gas]/[CAR_TANK_MAX]"

	if(broken)
		. += span_notice("Похоже, она не на ходу.")
	var/healthpercent = (atom_integrity/max_integrity) * 100
	switch(healthpercent)
		if(75 to 99)
			. += "Кузов слегка помят..."
		if(50 to 74)
			. += "На кузове серьёзные вмятины..."
		if(25 to 50)
			. += "Кузов сильно разбит..."
		if(0 to 25)
			. += span_warning("Того и гляди развалится!")

	if(locked)
		. += span_warning("Двери заперты.")
	if(is_stuck_in_water())
		. += span_warning("Машина стоит в воде — двигатель не заведётся.")
	if(driver || length(passengers))
		. += span_notice("\nВнутри сидят:")
		for(var/mob/living/rider in src)
			. += span_notice("* [rider]")

/obj/darkpack_car/take_damage(damage_amount, damage_type = BRUTE, damage_flag = 0, sound_effect = 1, attack_dir)
	. = ..()
	if(prob(50) && atom_integrity <= max_integrity/2)
		stop_engine()
		set_light(0)
	if(broken)
		if(!exploded && prob(50))
			exploded = TRUE
			log_game("[src] exploded[driver ? " with driver [key_name(driver)]" : ""] [loc_name(src)]") // CORVAX EDIT ADD
			empty_car()
			explosion(loc,0,1,3,4)

/obj/darkpack_car/atom_break(damage_flag)
	. = ..()
	stop_engine()
	set_light(0)
	color = "#919191"
	broken = TRUE

/obj/darkpack_car/proc/set_headlight_on(new_value)
	if(headlight_on == new_value)
		return
	. = headlight_on
	headlight_on = new_value
	if(headlight_on)
		START_PROCESSING(SScarpool, src)
		add_overlay(headlight_image)
	else
		cut_overlay(headlight_image)

	set_light_on(headlight_on)

/obj/darkpack_car/mouse_drop_receive(mob/living/dropped, mob/user, params)
	. = ..()
	if(!isliving(dropped))
		return

	if(locked && lock_blocks_entry) // CRIMSON EDIT CHANGE - Original: if(locked)
		to_chat(user, span_warning("Двери [declent_ru(GENITIVE)] заперты."))
		return

	if(driver && (length(passengers) >= max_passengers))
		to_chat(dropped, span_warning("В [declent_ru(PREPOSITIONAL)] для вас не осталось места."))
		return

	var/list/radial_menu_options = list()
	if(!driver)
		radial_menu_options["Место водителя"] = icon('modular_darkpack/modules/cars/icons/car_actions.dmi', "driver")
	if(passengers.len < max_passengers)
		radial_menu_options["Пассажирское место"] = icon('modular_darkpack/modules/cars/icons/car_actions.dmi', "passanger")
	var/pick = show_radial_menu(user, src, radial_menu_options, require_near = TRUE)
	if(!pick)
		return

	visible_message(span_notice("[capitalize(dropped.declent_ru(NOMINATIVE))] забирается в [declent_ru(ACCUSATIVE)]..."), \
		span_notice("Вы забираетесь в [declent_ru(ACCUSATIVE)]..."))
	if(do_after(user, 1 SECONDS, dropped, interaction_key = DOAFTER_SOURCE_CAR))
		if(pick == "Место водителя" && driver_enter(dropped))
			if(user != dropped) // CORVAX EDIT ADD
				log_combat(user, dropped, "put into", src) // CORVAX EDIT ADD
			return
		else if(pick == "Пассажирское место" && passenger_enter(dropped))
			if(user != dropped) // CORVAX EDIT ADD
				log_combat(user, dropped, "put into", src) // CORVAX EDIT ADD
			return
	to_chat(dropped, span_warning("Сесть в [declent_ru(ACCUSATIVE)] не получилось."))
	return

/obj/darkpack_car/proc/driver_enter(mob/living/user)
	if(driver)
		return
	driver = user
	last_driver = WEAKREF(user) // CORVAX EDIT ADD
	user.log_message("took the driver seat of [src]", LOG_GAME) // CORVAX EDIT ADD
	for(var/car_action in subtypesof(/datum/action/darkpack_car))
		var/datum/action/darkpack_car/new_action = new car_action()
		new_action.Grant(user)
	enter_car(user)
	return TRUE

/obj/darkpack_car/proc/passenger_enter(mob/living/user)
	if(passengers.len >= max_passengers)
		return
	passengers += user
	var/datum/action/darkpack_car/exit_car/E = new()
	E.Grant(user)
	enter_car(user)
	return TRUE

// Please only call via driver_enter or passanger_enter
/obj/darkpack_car/proc/enter_car(mob/living/user)
	RegisterSignal(user, COMSIG_MOB_LOGOUT, PROC_REF(on_rider_logout))
	user.forceMove(src)
	// CRIMSON EDIT ADDITION START - Scooter
	if(occupants_visible)
		show_occupant(user)
	// CRIMSON EDIT ADDITION END
	visible_message(span_notice("[capitalize(user.declent_ru(NOMINATIVE))] садится в [declent_ru(ACCUSATIVE)]."), \
		span_notice("Вы садитесь в [declent_ru(ACCUSATIVE)]."))
	playsound(src, 'modular_darkpack/master_files/sounds/effects/door/door.ogg', 50, TRUE)

//Dump out all living from the car
/obj/darkpack_car/proc/empty_car()
	for(var/mob/living/L in src)
		empty_occupant(L)

//Dump one guy out of the car.
/obj/darkpack_car/proc/empty_occupant(mob/living/dumpe)
	// CORVAX EDIT REMOVAL - Rider visuals are cleaned up in Exited().
	dumpe.forceMove(loc)

	var/list/exit_side = list(
		SIMPLIFY_DEGREES(movement_vector + 90),
		SIMPLIFY_DEGREES(movement_vector - 90)
	)
	for(var/angle in exit_side)
		if(get_step(dumpe, angle2dir(angle)).density)
			exit_side.Remove(angle)
	var/list/exit_alt = GLOB.alldirs.Copy()
	for(var/dir in exit_alt)
		if(get_step(dumpe, dir).density)
			exit_alt.Remove(dir)
	if(length(exit_side))
		dumpe.Move(get_step(dumpe, angle2dir(pick(exit_side))))
	else if(length(exit_alt))
		dumpe.Move(get_step(dumpe, pick(exit_alt)))

	to_chat(dumpe, span_notice("Вы выходите из [declent_ru(GENITIVE)]."))
	playsound(src, 'modular_darkpack/master_files/sounds/effects/door/door.ogg', 50, TRUE)

/obj/darkpack_car/Exited(atom/movable/gone, direction)
	. = ..()
	if(!isliving(gone))
		return
	var/mob/living/rider = gone
	// CORVAX EDIT ADD START - Forced exits bypass empty_occupant().
	if(occupants_visible)
		hide_occupant(rider)
	// CORVAX EDIT ADD END
	if(rider == driver)
		driver = null
	else
		passengers -= rider
	UnregisterSignal(rider, COMSIG_MOB_LOGOUT)
	reset_rider_camera(rider.client)
	for(var/datum/action/darkpack_car/car_action in rider.actions)
		qdel(car_action)

/// Signal proc for [COMSIG_MOB_LOGOUT]. The client is already detached by now, so the camera has to be reset through canon_client.
/obj/darkpack_car/proc/on_rider_logout(mob/living/source)
	SIGNAL_HANDLER

	reset_rider_camera(source.canon_client)

/obj/darkpack_car/proc/reset_rider_camera(client/rider_client)
	if(!rider_client)
		return
	animate(rider_client)
	rider_client.pixel_x = 0
	rider_client.pixel_y = 0

/obj/darkpack_car/Bump(atom/bumped_atom)
	. = ..()
	// CRIMSON EDIT ADDITION START - Scooter
	//impact below can zero or reduce our speed.
	var/travel_angle = speed < 0 ? SIMPLIFY_DEGREES(movement_vector + 180) : movement_vector
	// CRIMSON EDIT ADDITION END

	if(istype(bumped_atom, /obj/transfer_point_vamp))
		COOLDOWN_START(src, impact_delay, 0.75 SECONDS)
		return

	if(!COOLDOWN_FINISHED(src, hit_cooldown))
		return

	var/velocity_x = sin(movement_vector) * speed
	var/velocity_y = cos(movement_vector) * speed
	var/bump_dir = get_dir(src, bumped_atom)
	var/impact_speed = 0
	if(bump_dir & EAST)
		impact_speed = max(impact_speed, velocity_x)
	if(bump_dir & WEST)
		impact_speed = max(impact_speed, -velocity_x)
	if(bump_dir & NORTH)
		impact_speed = max(impact_speed, velocity_y)
	if(bump_dir & SOUTH)
		impact_speed = max(impact_speed, -velocity_y)

	var/mob/living/hit_mob = isliving(bumped_atom) ? bumped_atom : null
	if(!hit_mob && impact_speed < abs(speed) * 0.5)
		return

	var/impact_damage = round(impact_speed / 8)
	if(!impact_damage)
		return
	COOLDOWN_START(src, hit_cooldown, 0.5 SECONDS)

	if(hit_mob)
		switch(hit_mob.mob_size)
			if(MOB_SIZE_HUGE) // zulo form
				playsound(src, 'modular_darkpack/modules/cars/sounds/bump.ogg', 75, TRUE)
				speed = 0
				COOLDOWN_START(src, impact_delay, 2 SECONDS)
				hit_mob.Paralyze(1 SECONDS)
			if(MOB_SIZE_LARGE) // gangrel warforms, werewolves, bears
				playsound(src, 'modular_darkpack/modules/cars/sounds/bump.ogg', 60, TRUE)
				speed = round(speed * 0.35)
				hit_mob.Knockdown(1 SECONDS)
			if(MOB_SIZE_SMALL) //small animals
				playsound(src, 'modular_darkpack/modules/cars/sounds/bump.ogg', 40, TRUE)
				speed = round(speed * 0.75)
				hit_mob.Knockdown(1 SECONDS)
			else //everything else
				playsound(src, 'modular_darkpack/modules/cars/sounds/bump.ogg', 50, TRUE)
				speed = round(speed * 0.5)
				hit_mob.Knockdown(1 SECONDS)
	else
		playsound(src, 'modular_darkpack/modules/cars/sounds/bump.ogg', 75, TRUE)
		speed = 0
		COOLDOWN_START(src, impact_delay, 2 SECONDS)

	if(driver && istype(bumped_atom, /mob/living/carbon/human/npc))
		var/mob/living/carbon/human/npc/NPC = bumped_atom
		NPC.Aggro(driver, TRUE)

	if(hit_mob)
		var/hit_dam = impact_damage
		if(!HAS_TRAIT(hit_mob, TRAIT_TOUGH_FLESH))
			hit_dam = hit_dam*2
		hit_mob.apply_damage(hit_dam, BRUTE, BODY_ZONE_CHEST)
		if(driver)
			log_combat(driver, hit_mob, "hit with", src)
		// CORVAX EDIT ADD START
		else
			var/mob/living/previous_driver = last_driver?.resolve()
			log_combat(previous_driver || src, hit_mob, "hit with a driverless car", src, "last driven by [previous_driver ? key_name(previous_driver) : "nobody"]")
		// CORVAX EDIT ADD END
	var/dam = impact_damage
	if(driver)
		var/driver_skill = clamp(1+get_driver_skill()/2, 1, 3.5)	// CORVAX EDIT
		dam = round(dam/driver_skill)
		driver.apply_damage(impact_damage, BRUTE, BODY_ZONE_CHEST)
	eject_occupants_on_impact(impact_damage, travel_angle, bumped_atom) // CRIMSON EDIT ADDITION - Scooter
	take_damage(dam)

// CRIMSON EDIT ADDITION START - Scooter
/// Throws everyone out of the vehicle, in the direction it was travelling, if the impact was fast enough.
/obj/darkpack_car/proc/eject_occupants_on_impact(prev_speed, travel_angle, atom/bumped_atom)
	if(!eject_speed_threshold || prev_speed < eject_speed_threshold)
		return
	if(isliving(bumped_atom))
		var/mob/living/hit_mob = bumped_atom
		if(hit_mob.mob_size <= MOB_SIZE_SMALL) // Running over a rat shouldn't launch you
			return
	var/list/occupants = list()
	for(var/mob/living/rider in src)
		occupants += rider
	if(!length(occupants))
		return
	var/throw_distance = clamp(round(prev_speed / 3), 2, 7)
	for(var/mob/living/rider as anything in occupants)
		empty_occupant(rider)
		rider.Knockdown(2 SECONDS)
		rider.visible_message(span_danger("[rider] is thrown from [src]!"), \
			span_userdanger("You are thrown from [src]!"))
		var/turf/throw_target = get_turf_in_angle(travel_angle, get_turf(rider), throw_distance)
		if(throw_target)
			rider.throw_at(throw_target, throw_distance, 1)
// CRIMSON EDIT ADDITION END

/obj/darkpack_car/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(!forced)
		return
	animate(src)
	pixel_x = 0
	pixel_y = 0
	offset_x = 0
	offset_y = 0
	camera_lead_x = 0
	camera_lead_y = 0
	for(var/mob/living/rider in src)
		reset_rider_camera(rider.client)

/obj/darkpack_car/process(seconds_per_tick)
	// CORVAX EDIT START
	if(is_stuck_in_water())
		if(on)
			stop_engine()
			playsound(src, 'modular_darkpack/modules/cars/sounds/stop.ogg', 60, FALSE)
			if(driver)
				to_chat(driver, span_warning("Вода заливает двигатель — [declent_ru(NOMINATIVE)] глохнет!"))
		if(speed != 0 || offset_x != 0 || offset_y != 0)
			halt_car()
		if(!speed && !on && !light_on)
			return PROCESS_KILL
		return
	// CORVAX EDIT END
	var/elapsed = min(world.time - last_process, world.tick_lag * 2)
	last_process = world.time
	if(elapsed <= 0)
		return

	var/seconds = elapsed / (1 SECONDS)
	if(on && gas <= 0)
		stop_engine()
		if(driver)
			to_chat(driver, span_warning("Бак пуст!"))

	update_speed(seconds)
	if(on && COOLDOWN_FINISHED(src, smoke_cooldown))
		COOLDOWN_START(src, smoke_cooldown, 0.5 SECONDS)
		var/obj/effect/temp_visual/car/smoke = new(loc)
		smoke.pixel_x = pixel_x
		smoke.pixel_y = pixel_y

	if(!throwing && speed)
		move_car(seconds)
	else if(camera_lead_x || camera_lead_y)
		update_rider_cameras(seconds, offset_x, offset_y)
	else if(!speed && !on && !light_on)
		return PROCESS_KILL

/obj/darkpack_car/proc/update_speed(seconds)
	var/skill = get_driver_skill()
	var/accel_mult = 1 + skill * 0.1
	var/brake_mult = 1 + skill * 0.1

	var/throttle = 0
	var/steering = 0
	if(driver && COOLDOWN_FINISHED(src, impact_delay) && world.time - last_input_time <= world.tick_lag * 2)
		throttle = !!(input_dir & NORTH) - !!(input_dir & SOUTH)
		steering = !!(input_dir & EAST) - !!(input_dir & WEST)

	var/braking = throttle * speed < 0
	if(braking)
		speed += throttle * 120 * brake_mult * seconds
		if(!on)
			speed = throttle > 0 ? min(speed, 0) : max(speed, 0)
		if(COOLDOWN_FINISHED(src, drive_sound_cooldown))
			COOLDOWN_START(src, drive_sound_cooldown, 0.3 SECONDS)
			playsound(src, 'modular_darkpack/modules/cars/sounds/stopping.ogg', 10, FALSE)
	else if(throttle && on)
		speed = clamp(speed + throttle * stage * 40 * accel_mult * seconds, -128, stage * max_speed * 2) // CRIMSON EDIT CHANGE - Original: speed = clamp(speed + throttle * stage * 40 * seconds, -128, stage * 128)
		if(COOLDOWN_FINISHED(src, drive_sound_cooldown))
			COOLDOWN_START(src, drive_sound_cooldown, 0.3 SECONDS)
			playsound(src, 'modular_darkpack/modules/cars/sounds/drive.ogg', 10, FALSE)
	else if(!on || !driver)
		speed = speed > 0 ? max(speed - 60 * seconds, 0) : min(speed + 60 * seconds, 0)

	if(!steering || !speed)
		return
	if(speed < 0 && !driver.client?.prefs?.read_preference(/datum/preference/toggle/enable_legacy_driving_controls))
		steering = -steering
	var/turn_rate = clamp(abs(speed) / (turn_speed_divisor * 2), min_turn_speed, max_turn_speed) * 20 * seconds // CRIMSON EDIT CHANGE - Original: var/turn_rate = min(abs(speed), 60) * seconds
	if(braking)
		turn_rate *= 1 + clamp(skill / 4, 0.25, 2)

	movement_vector = SIMPLIFY_DEGREES(movement_vector + steering * turn_rate)
	apply_vector_angle()

/obj/darkpack_car/proc/move_car(seconds)
	var/start_x = offset_x
	var/start_y = offset_y
	var/step_x = sin(movement_vector) * speed * seconds
	var/step_y = cos(movement_vector) * speed * seconds
	var/new_x = start_x + step_x
	var/new_y = start_y + step_y
	var/from_x = start_x
	var/from_y = start_y
	var/crossed = FALSE

	var/shift_x = 0
	if(new_x > CAR_TURF_CROSS_OFFSET && step_x > 0)
		shift_x = 1
	else if(new_x < -CAR_TURF_CROSS_OFFSET && step_x < 0)
		shift_x = -1
	if(shift_x)
		var/turf/old_turf = loc
		var/turf/next_turf = get_step(old_turf, shift_x > 0 ? EAST : WEST)
		step(src, shift_x > 0 ? EAST : WEST)
		if(QDELETED(src) || (loc != old_turf && loc != next_turf))
			return
		if(loc == next_turf)
			pixel_x -= ICON_SIZE_X * shift_x
			new_x -= ICON_SIZE_X * shift_x
			from_x -= ICON_SIZE_X * shift_x
			crossed = TRUE
		else if(shift_x > 0)
			new_x = min(new_x, max(start_x, CAR_TURF_CROSS_OFFSET))
		else
			new_x = max(new_x, min(start_x, -CAR_TURF_CROSS_OFFSET))

	var/shift_y = 0
	if(new_y > CAR_TURF_CROSS_OFFSET && step_y > 0)
		shift_y = 1
	else if(new_y < -CAR_TURF_CROSS_OFFSET && step_y < 0)
		shift_y = -1
	if(shift_y)
		var/turf/old_turf = loc
		var/turf/next_turf = get_step(old_turf, shift_y > 0 ? NORTH : SOUTH)
		step(src, shift_y > 0 ? NORTH : SOUTH)
		if(QDELETED(src) || (loc != old_turf && loc != next_turf))
			return
		if(loc == next_turf)
			pixel_y -= ICON_SIZE_Y * shift_y
			new_y -= ICON_SIZE_Y * shift_y
			from_y -= ICON_SIZE_Y * shift_y
			crossed = TRUE
		else if(shift_y > 0)
			new_y = min(new_y, max(start_y, CAR_TURF_CROSS_OFFSET))
		else
			new_y = max(new_y, min(start_y, -CAR_TURF_CROSS_OFFSET))

	offset_x = new_x
	offset_y = new_y
	animate(src, pixel_x = new_x, pixel_y = new_y, time = world.tick_lag, flags = ANIMATION_PARALLEL | ANIMATION_CONTINUE)
	update_rider_cameras(seconds, from_x, from_y)
	if(crossed)
		handle_npc_dodge()

/obj/darkpack_car/proc/handle_npc_dodge()
	var/angle = speed < 0 ? REVERSE_ANGLE(movement_vector) : movement_vector
	for(var/turf/line_turf in get_line(src, get_turf_in_angle(angle, loc, 3)))
		if(debug_car)
			new /obj/effect/temp_visual/telegraphing/car(line_turf)
		for(var/mob/living/carbon/human/npc/dodger in line_turf)
			if(!dodger.density || !COOLDOWN_FINISHED(dodger, car_dodge) || HAS_TRAIT(dodger, TRAIT_INCAPACITATED))
				continue
			var/list/dodge_direction = list(
				SIMPLIFY_DEGREES(angle + 45),
				SIMPLIFY_DEGREES(angle - 45),
				SIMPLIFY_DEGREES(angle + 90),
				SIMPLIFY_DEGREES(angle - 90),
			)
			for(var/dir_angle in dodge_direction)
				if(get_step(dodger, angle2dir(dir_angle)).density)
					dodge_direction.Remove(dir_angle)
			if(!length(dodge_direction))
				continue
			step(dodger, angle2dir(pick(dodge_direction)), dodger.cached_multiplicative_slowdown)
			COOLDOWN_START(dodger, car_dodge, 2 SECONDS)
			if(prob(50))
				dodger.realistic_say(pick(dodger.socialrole.car_dodged))

/// Animates the riders' cameras to follow the car, a little ahead of it. from_x/from_y is where the camera was heading last tick, in this tick's tile frame.
/obj/darkpack_car/proc/update_rider_cameras(seconds, from_x, from_y)
	var/old_lead_x = camera_lead_x
	var/old_lead_y = camera_lead_y
	var/lead_blend = min(seconds / 0.5, 1)
	camera_lead_x += (sin(movement_vector) * speed * 0.5 - camera_lead_x) * lead_blend
	camera_lead_y += (cos(movement_vector) * speed * 0.5 - camera_lead_y) * lead_blend
	if(abs(camera_lead_x) < 0.5)
		camera_lead_x = 0
	if(abs(camera_lead_y) < 0.5)
		camera_lead_y = 0

	for(var/mob/living/rider in src)
		var/client/rider_client = rider.client
		if(!rider_client)
			continue
		rider_client.pixel_x = from_x + old_lead_x
		rider_client.pixel_y = from_y + old_lead_y
		animate(rider_client, pixel_x = offset_x + camera_lead_x, pixel_y = offset_y + camera_lead_y, time = world.tick_lag, flags = ANIMATION_PARALLEL | ANIMATION_CONTINUE)

/obj/darkpack_car/relaymove(mob/living/user, direction)
	if(user != driver)
		return ..()
	if(!COOLDOWN_FINISHED(src, impact_delay))
		return
	if(user.IsUnconscious() || HAS_TRAIT(user, TRAIT_INCAPACITATED) || HAS_TRAIT(user, TRAIT_RESTRAINED))
		return
	if(!ISADVANCEDTOOLUSER(user))
		return
	input_dir = direction
	last_input_time = world.time

/obj/darkpack_car/proc/apply_vector_angle()
	// angle2dir truncates fractional angles, so derive the dir from the same rounding as the residual turn
	var/sprite_angle = round(SIMPLIFY_DEGREES(movement_vector + 22.5) / 45) * 45
	var/new_dir = angle2dir(sprite_angle) // CRIMSON EDIT ADDITION - Scooter
	setDir(angle2dir(sprite_angle))
	// CRIMSON EDIT ADDITION START - Scooter
	for(var/mob/living/rider in rider_holders)
		var/obj/effect/car_rider_holder/holder = rider_holders[rider]
		holder.setDir(new_dir)
	if(front_holder)
		front_holder.setDir(new_dir)
	// CRIMSON EDIT ADDITION END

	var/matrix/M = matrix()
	M.Turn(movement_vector - sprite_angle)
	transform = M

/obj/darkpack_car/proc/start_engine()
	if(on)
		return
	if(is_stuck_in_water())	// CORVAX EDIT
		if(driver)
			to_chat(driver, span_warning("Вода залила двигатель — [declent_ru(NOMINATIVE)] не заводится."))
		return
	last_process = world.time
	START_PROCESSING(SScarpool, src)
	on = TRUE
	engine_sound_loop.start()

/obj/darkpack_car/proc/stop_engine()
	if(!on)
		return
	on = FALSE
	engine_sound_loop.stop()

/// Signal proc for [COMSIG_ATOM_MAGICALLY_UNLOCKED]. Unlock and open up when we get knock casted.
/obj/darkpack_car/proc/on_magic_unlock(datum/source, datum/spell, atom/caster)
	SIGNAL_HANDLER

	if(!locked)
		return
	playsound(src, 'modular_darkpack/modules/cars/sounds/open.ogg', 50, TRUE)
	locked = FALSE

// CORVAX EDIT START
/obj/darkpack_car/proc/get_driver_skill()
	if(!driver)
		return 0
	return clamp(driver.st_get_stat(STAT_DRIVE), 0, 5)

/obj/darkpack_car/proc/is_stuck_in_water()
	return istype(get_turf(src), /turf/open/water/beach/vamp)

/obj/darkpack_car/proc/halt_car()
	speed = 0
	offset_x = 0
	offset_y = 0
	pixel_x = 0
	pixel_y = 0
	camera_lead_x = 0
	camera_lead_y = 0
	animate(src)
	for(var/mob/living/rider in src)
		reset_rider_camera(rider.client)

#undef DOAFTER_SOURCE_CAR
#undef CAR_TANK_MAX
#undef CAR_TURF_CROSS_OFFSET
