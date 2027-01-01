/// Photos a phone gallery holds
#define PHONE_GALLERY_MAX 9
/// How often one person may send a photo, to a number or to a group chat
#define PHONE_MMS_COOLDOWN (3 SECONDS)
/// How often one person may take a photo, whatever the number of phones
#define PHONE_CAMERA_COOLDOWN (2 SECONDS)
/// The cursor of someone aiming a phone camera
#define PHONE_CAMERA_POINTER 'modular_corvax/modules/phones/icons/camera_pointer.dmi'

/// Number the next phone photo gets; also names its asset, which must stay unique for the round
GLOBAL_VAR_INIT(phone_photo_next_id, 1)

/// A photo taken with a phone. Its picture reaches clients as a browser asset, so a chat or a post can show it by url
/datum/phone_photo
	/// Picks the photo out of a gallery in requests from the window
	var/id
	/// Name the picture is registered under in the asset cache
	var/asset_name
	/// How many galleries, messages and posts keep the photo. Its picture leaves the asset cache with the last of them
	var/holders = 0

/datum/phone_photo/New(icon/image)
	id = GLOB.phone_photo_next_id++
	asset_name = "phone_photo_[id].png"
	SSassets.transport.register_asset(asset_name, image)

/datum/phone_photo/proc/url()
	return SSassets.transport.get_asset_url(asset_name)

/// One more gallery, message or post keeps the photo
/datum/phone_photo/proc/hold()
	holders++
	return src

/// A gallery, message or post lets go of the photo
/datum/phone_photo/proc/release()
	holders--
	if(holders > 0)
		return
	SSassets.transport.unregister_asset(asset_name)
	// The transport only blanks the entry; the name would stay in the cache for the round
	SSassets.cache -= asset_name
	qdel(src)

/// The camera inside a phone. The default aperture of 2 gives a 3 by 3 tile frame
/obj/item/camera/phone
	print_picture_on_snap = FALSE
	can_customise = FALSE
	cooldown = 2 SECONDS
	light_range = 3

/datum/phone_message
	/// Photo sent in place of text
	var/datum/phone_photo/photo

/datum/phone_message/proc/set_photo(datum/phone_photo/new_photo)
	photo = new_photo.hold()

/datum/phone_message/Destroy(force)
	photo?.release()
	photo = null
	return ..()

/obj/item/smartphone
	/// Photos in the gallery, oldest first
	var/list/datum/phone_photo/gallery_photos = list()
	/// Made on the first photo: a camera in every phone of the city would cost a light component each
	var/obj/item/camera/phone/phone_camera
	/// Whose cursor is a camera waiting for a click
	var/datum/weakref/camera_aimer
	/// In selfie mode the shutter takes the photo around the holder at once, without aiming
	var/camera_selfie = FALSE
	/// The shot just taken, on screen until its holder saves it to the gallery or throws it away
	var/datum/phone_photo/pending_photo

/obj/item/smartphone/Destroy(force)
	stop_camera_aim()
	QDEL_NULL(phone_camera)
	discard_pending_photo()
	for(var/datum/phone_photo/photo as anything in gallery_photos)
		photo.release()
	gallery_photos = null
	for(var/datum/phone_conversation/conversation as anything in conversations)
		QDEL_LIST(conversation.messages)
	return ..()

/obj/item/smartphone/ui_static_data(mob/user)
	. = ..()
	var/list/photos = list()
	for(var/datum/phone_photo/photo as anything in gallery_photos)
		UNTYPED_LIST_ADD(photos, list(
			"id" = photo.id,
			"url" = photo.url(),
		))
	.["phone_photos"] = photos
	.["phone_photos_max"] = PHONE_GALLERY_MAX
	.["camera_aiming"] = !isnull(camera_aimer)
	.["camera_selfie"] = camera_selfie
	.["camera_pending"] = pending_photo?.url()

/// Sends `user` every photo this phone may show and waits until their client has them
/obj/item/smartphone/proc/deliver_phone_photos(mob/user)
	if(SSassets.transport.send_assets(user, phone_photo_assets()))
		user.client?.browse_queue_flush()

/obj/item/smartphone/ui_close(mob/user)
	. = ..()
	stop_camera_aim()

/obj/item/smartphone/ui_act(action, params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	switch(action)
		if("camera_shoot")
			if(pending_photo)
				return TRUE
			if(camera_aimer)
				stop_camera_aim()
				return TRUE
			if(!user.is_holding(src))
				balloon_alert(user, "возьмите телефон в руку!")
				return TRUE
			if(camera_selfie)
				take_phone_photo(user, user)
			else
				start_camera_aim(user)
			return TRUE

		if("photo_keep")
			if(!pending_photo || length(gallery_photos) >= PHONE_GALLERY_MAX)
				return TRUE
			gallery_photos += pending_photo
			pending_photo = null
			push_phone_state()
			return TRUE

		if("photo_discard")
			if(!pending_photo)
				return TRUE
			discard_pending_photo()
			push_phone_state()
			return TRUE

		if("camera_flip")
			stop_camera_aim()
			camera_selfie = !camera_selfie
			push_phone_state()
			return TRUE

		if("photo_delete")
			var/datum/phone_photo/photo = find_gallery_photo(params["photo"])
			if(!photo)
				return TRUE
			gallery_photos -= photo
			photo.release()
			push_phone_state()
			return TRUE

		if("send_photo_message")
			var/datum/phone_photo/photo = find_gallery_photo(params["photo"])
			var/contact_number = phone_clean_number(params["contact_number"])
			if(!photo || !contact_number || !sim_card)
				return TRUE
			if(!mms_ready(user))
				return TRUE
			send_photo_message(user, contact_number, photo)
			if(ringer)
				playsound(loc, 'modular_darkpack/modules/phones/sounds/text_send.ogg', 50, TRUE)
			return TRUE

/// The gallery photo the window asked for by id
/obj/item/smartphone/proc/find_gallery_photo(id)
	if(istext(id))
		id = text2num(id)
	for(var/datum/phone_photo/photo as anything in gallery_photos)
		if(photo.id == id)
			return photo

/// Every photo this phone may show: the gallery, chats, and the EndPost feed while it is open
/obj/item/smartphone/proc/phone_photo_assets()
	var/list/names = list()
	for(var/datum/phone_photo/photo as anything in gallery_photos)
		names |= photo.asset_name
	if(pending_photo)
		names |= pending_photo.asset_name
	for(var/datum/phone_conversation/conversation as anything in conversations)
		for(var/datum/phone_message/message as anything in conversation.messages)
			if(message.photo)
				names |= message.photo.asset_name
	for(var/datum/phone_group_chat/group as anything in phone_groups())
		for(var/datum/phone_message/message as anything in group.messages)
			if(message.photo)
				names |= message.photo.asset_name
	if(endpost_open)
		for(var/list/post as anything in SSphones.endpost_posts)
			var/datum/phone_photo/post_photo = post["photo"]
			if(post_photo)
				names |= post_photo.asset_name
			for(var/list/comment as anything in post["comments"])
				var/datum/phone_photo/comment_photo = comment["photo"]
				if(comment_photo)
					names |= comment_photo.asset_name
	return names

/// Turns the cursor into a camera: the next left click on the map takes the photo
/obj/item/smartphone/proc/start_camera_aim(mob/user)
	// A cursor someone else has set (a Discipline being aimed, another phone) is theirs to give back
	if(!user.client || user.client.mouse_override_icon)
		balloon_alert(user, "сейчас не получится!")
		return
	if(length(gallery_photos) >= PHONE_GALLERY_MAX)
		balloon_alert(user, "галерея заполнена!")
		return
	camera_aimer = WEAKREF(user)
	RegisterSignal(user, COMSIG_MOB_CLICKON, PROC_REF(on_camera_click))
	RegisterSignal(user, COMSIG_MOB_LOGOUT, PROC_REF(on_aim_lost))
	// Dropped, pocketed or knocked out of the hand: nobody is looking through the camera any more
	RegisterSignal(src, COMSIG_ITEM_DROPPED, PROC_REF(on_aim_lost))
	user.client.mouse_override_icon = PHONE_CAMERA_POINTER
	user.update_mouse_pointer()
	push_phone_state()

/obj/item/smartphone/proc/stop_camera_aim()
	var/mob/user = camera_aimer?.resolve()
	if(!camera_aimer)
		return
	camera_aimer = null
	UnregisterSignal(src, COMSIG_ITEM_DROPPED)
	if(user)
		UnregisterSignal(user, list(COMSIG_MOB_CLICKON, COMSIG_MOB_LOGOUT))
		// The client may be on its way to another mob: a ghost keeps the cursor it left with
		var/client/aimer_client = user.canon_client || user.client
		if(aimer_client?.mouse_override_icon == PHONE_CAMERA_POINTER)
			aimer_client.mouse_override_icon = initial(aimer_client.mouse_override_icon)
			aimer_client.mob?.update_mouse_pointer()
	push_phone_state()

/obj/item/smartphone/proc/on_aim_lost(datum/source)
	SIGNAL_HANDLER
	stop_camera_aim()

/obj/item/smartphone/proc/on_camera_click(mob/user, atom/target, list/modifiers)
	SIGNAL_HANDLER
	// The HUD stays usable while aiming
	if(istype(target, /atom/movable/screen))
		return NONE
	// Something in a hand, a pocket or a bag is not a thing to photograph: the click goes to it as usual
	if(!isturf(target) && !isturf(target.loc))
		stop_camera_aim()
		return NONE
	if(!LAZYACCESS(modifiers, RIGHT_CLICK) && opened && user.is_holding(src))
		take_phone_photo(user, target)
	stop_camera_aim()
	return COMSIG_MOB_CANCEL_CLICKON

/obj/item/smartphone/proc/take_phone_photo(mob/user, atom/target)
	if(length(gallery_photos) >= PHONE_GALLERY_MAX)
		balloon_alert(user, "галерея заполнена!")
		return
	var/turf/target_turf = get_turf(target)
	if(!target_turf || !(target_turf in view(user.client?.view || world.view, user)))
		balloon_alert(user, "отсюда не видно!")
		return
	if(!endpost_cooldown_ready(user, "camera", PHONE_CAMERA_COOLDOWN))
		balloon_alert(user, "вспышка заряжается!")
		return
	if(!phone_camera)
		phone_camera = new(src)
		RegisterSignal(phone_camera, COMSIG_CAMERA_IMAGE_CAPTURED, PROC_REF(on_photo_captured))
	phone_camera.attempt_picture(target_turf, user)

/obj/item/smartphone/proc/on_photo_captured(obj/item/camera/source, atom/target, mob/user, datum/picture/picture)
	SIGNAL_HANDLER
	discard_pending_photo()
	var/datum/phone_photo/shot = new(picture.picture_image)
	pending_photo = shot.hold()
	log_phone("[key_name(user)] took a photo [pending_photo.asset_name] with [src] at [AREACOORD(target)]: [picture.picture_desc] [loc_name(user)]")
	push_phone_state()

/// Whether `user` may send a photo yet; tells them when they may not
/obj/item/smartphone/proc/mms_ready(mob/user)
	if(endpost_cooldown_ready(user, "mms", PHONE_MMS_COOLDOWN))
		return TRUE
	balloon_alert(user, "слишком часто!")
	return FALSE

/// Throws away the shot nobody saved
/obj/item/smartphone/proc/discard_pending_photo()
	pending_photo?.release()
	pending_photo = null

/obj/item/smartphone/proc/send_photo_message(mob/user, contact_number, datum/phone_photo/photo)
	var/datum/phone_conversation/conversation = get_conversation(contact_number)
	if(!conversation)
		conversation = new(get_number_contact_name(contact_number), contact_number)
		conversations += conversation
	var/datum/phone_message/sent = conversation.add_message("Фотография", TRUE)
	sent.set_photo(photo)
	log_phone("[key_name(user)] sent a photo [photo.asset_name] to [contact_number] [loc_name(user)]")

	var/obj/item/smartphone/receiving_phone = SSphones.get_phone_from_number(contact_number)
	if(receiving_phone?.takes_messages_from(sim_card.phone_number))
		INVOKE_ASYNC(receiving_phone, PROC_REF(receive_photo_message), sim_card.phone_number, photo)

/// Takes in a photo sent from `sender_number`. The picture reaches open windows before the message naming it does
/obj/item/smartphone/proc/receive_photo_message(sender_number, datum/phone_photo/photo)
	// Kept through the wait: the sender's phone may be gone by its end
	photo.hold()
	for(var/datum/tgui/viewer as anything in open_uis?.Copy())
		if(SSassets.transport.send_assets(viewer.user, list(photo.asset_name)))
			viewer.user.client?.browse_queue_flush()
	if(QDELETED(src))
		photo.release()
		return
	var/sender_name = get_number_contact_name(sender_number)
	var/datum/phone_conversation/conversation = get_conversation(sender_number)
	if(!conversation)
		conversation = new(sender_name, sender_number)
		conversations += conversation
	var/datum/phone_message/received = conversation.add_message("Фотография", FALSE)
	received.set_photo(photo)
	photo.release()
	SStgui.update_uis(src)
	addtimer(CALLBACK(src, PROC_REF(after_text_received), sender_name, "Фотография"), rand(1 SECONDS, 2 SECONDS))

#undef PHONE_GALLERY_MAX
#undef PHONE_MMS_COOLDOWN
#undef PHONE_CAMERA_COOLDOWN
#undef PHONE_CAMERA_POINTER
