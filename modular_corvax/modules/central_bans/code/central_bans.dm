#define CENTRAL_BAN_SYNC_MAX_IDS 50

/datum/world_topic/central_ban_sync
	keyword = "central_ban_sync"
	// the logged query would carry the comms key
	log = FALSE

/datum/world_topic/central_ban_sync/Run(list/input)
	var/list/ban_ids = input["ban_ids"]
	if(!valid_ban_ids(ban_ids))
		return list("error" = "ban_ids must be a list of 1 to [CENTRAL_BAN_SYNC_MAX_IDS] ban ids")
	var/list/bans = read_bans(ban_ids)
	if(isnull(bans))
		return list("error" = "database")
	var/list/kicked = list()
	var/list/notified = list()
	for(var/group_key in bans)
		var/datum/central_ban/ban = bans[group_key]
		if(ban.active)
			apply_ban(ban, kicked, notified)
		else
			apply_unban(ban, notified)
	return list("kicked" = kicked, "notified" = notified)

/datum/world_topic/central_ban_sync/proc/valid_ban_ids(list/ban_ids)
	if(!islist(ban_ids) || !length(ban_ids) || length(ban_ids) > CENTRAL_BAN_SYNC_MAX_IDS)
		return FALSE
	for(var/id in ban_ids)
		if(!isnum(id) || id < 1 || id != round(id))
			return FALSE
	return TRUE

/// Returns group key -> /datum/central_ban, rows that expired without an unban are skipped, null on a database error
/datum/world_topic/central_ban_sync/proc/read_bans(list/ban_ids)
	if(!SSdbcore.Connect())
		return
	var/list/values = list()
	var/list/placeholders = list()
	for(var/i in 1 to length(ban_ids))
		values["id[i]"] = ban_ids[i]
		placeholders += ":id[i]"
	var/datum/db_query/query_read_bans = SSdbcore.NewQuery({"
		SELECT
			role,
			ckey,
			IFNULL((SELECT byond_key FROM [format_table_name("player")] WHERE [format_table_name("player")].ckey = [format_table_name("ban")].ckey), ckey),
			INET_NTOA(ip),
			computerid,
			a_ckey,
			reason,
			expiration_time,
			applies_to_admins,
			round_id,
			unbanned_ckey,
			unbanned_datetime IS NOT NULL,
			unbanned_datetime IS NULL AND (expiration_time IS NULL OR expiration_time > NOW())
		FROM [format_table_name("ban")]
		WHERE id IN ([placeholders.Join(", ")])
		ORDER BY id
	"}, values)
	if(!query_read_bans.warn_execute())
		qdel(query_read_bans)
		return
	var/list/bans = list()
	while(query_read_bans.NextRow())
		var/list/row = query_read_bans.item
		var/lifted = text2num(row[12])
		var/active = text2num(row[13])
		if(!lifted && !active)
			continue
		var/role = row[1]
		var/admin_ckey = active ? row[6] : row[11]
		var/group_key = jointext(list(active, role == "Server", row[2], row[4], row[5], admin_ckey, row[7], row[8], row[9]), "|")
		var/datum/central_ban/ban = bans[group_key]
		if(!ban)
			ban = new(active, row[2], row[3], row[4], row[5], admin_ckey, row[7], row[8], text2num(row[9]), text2num(row[10]))
			bans[group_key] = ban
		ban.roles += html_encode(role)
	qdel(query_read_bans)
	return bans

/datum/world_topic/central_ban_sync/proc/apply_ban(datum/central_ban/ban, list/kicked, list/notified)
	var/is_server_ban = ban.is_server_ban()
	var/target = ban.target_string()
	var/msg = "has created a [ban.expiration_time ? "temporary" : "permanent"] [ban.applies_to_admins ? "admin " : ""][is_server_ban ? "server ban" : "role ban from [length(ban.roles)] roles"] for [target][ban.expiration_time ? " until [ban.expiration_time]" : ""]."
	log_admin_private("[ban.admin_ckey] (Discord) [msg][is_server_ban ? "" : " Roles: [ban.roles.Join(", ")]"] Reason: [ban.reason]")
	message_admins("[ban.admin_ckey] (Discord) [msg][is_server_ban ? "" : " Roles: [ban.roles.Join("\n")]"]\nReason: [ban.reason]")

	var/banned_from = is_server_ban ? "the server" : " Roles: [ban.roles.Join(", ")]"
	var/ban_terms = span_danger("This ban is [ban.expiration_time ? "temporary, it will be removed on [ban.expiration_time]." : "permanent."][ban.round_id ? " The round ID is [ban.round_id]." : ""]")
	var/player_message = span_boldannounce("You have been [ban.applies_to_admins ? "admin " : ""]banned by [ban.admin_ckey] from [banned_from].\nReason: [ban.reason]</span><br>[ban_terms]")
	var/other_message = span_boldannounce("Another player sharing your IP or CID has been banned by [ban.admin_ckey] from [banned_from].\nReason: [ban.reason]</span><br>[ban_terms]")
	var/appeal_url = CONFIG_GET(string/banappeals)
	for(var/client/player in GLOB.clients.Copy())
		if(!ban.matches(player))
			continue
		var/player_ckey = player.ckey
		build_ban_cache(player)
		if(QDELETED(player))
			continue
		to_chat(player, span_boldannounce("[player_ckey == ban.ckey ? player_message : other_message]<br><span class='danger'>To appeal this ban go to [appeal_url]"), confidential = TRUE)
		notified |= player_ckey
		var/is_admin = GLOB.admin_datums[player_ckey] || GLOB.deadmins[player_ckey]
		if(is_server_ban && (!is_admin || ban.applies_to_admins))
			kicked |= player_ckey
			qdel(player)

	log_to_ticket(ban, "[ban.admin_ckey] (Discord) [msg]")

/datum/world_topic/central_ban_sync/proc/log_to_ticket(datum/central_ban/ban, message)
	if(!ban.ckey)
		return
	var/datum/persistent_client/target = GLOB.persistent_clients_by_ckey[ban.ckey]
	var/datum/help_ticket/ticket = target?.current_help_ticket
	if(!ticket)
		return
	internal_admin_ticket_log(ticket, message)
	if(ban.is_server_ban())
		GLOB.ticket_manager.set_ticket_state(null, ticket, TICKET_RESOLVED, ban.admin_ckey)

/datum/world_topic/central_ban_sync/proc/apply_unban(datum/central_ban/ban, list/notified)
	var/target = ban.target_string()
	var/roles = ban.roles.Join(", ")
	log_admin_private("[ban.admin_ckey] (Discord) has unbanned [target] from [roles].")
	message_admins("[ban.admin_ckey] (Discord) has unbanned [target] from [roles].")
	for(var/client/player in GLOB.clients.Copy())
		if(!ban.matches(player))
			continue
		var/player_ckey = player.ckey
		build_ban_cache(player)
		if(QDELETED(player))
			continue
		to_chat(player, span_boldannounce("[ban.admin_ckey] has removed a ban from [roles] for your [player_ckey == ban.ckey ? "key" : "IP or CID"]."), confidential = TRUE)
		notified |= player_ckey

/datum/world_topic/central_reload_admins
	keyword = "central_reload_admins"
	log = FALSE

/datum/world_topic/central_reload_admins/Run(list/input)
	var/admin = ckey("[input["admin"]]") || "unknown"
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(load_admins))
	log_admin("[admin] (Discord) reloaded admins.")
	message_admins("[admin] (Discord) reloaded admins.")
	return list("reloaded" = 1)

/datum/world_topic/central_ban_roles
	keyword = "central_ban_roles"
	log = FALSE

/datum/world_topic/central_ban_roles/Run(list/input)
	var/list/roles = list()
	for(var/datum/job_department/department as anything in SSjob.joinable_departments)
		for(var/datum/job/job_datum as anything in department.get_jobban_jobs())
			roles |= job_datum.title
	for(var/list/role_groups in list(ban_panel_other_job_lists(), ban_panel_long_job_lists()))
		for(var/group_name in role_groups)
			roles |= role_groups[group_name]
	return list("roles" = roles)

/// Ban rows that one admin wrote together for the same target and terms, so they are reported as one ban over several roles
/datum/central_ban
	var/active
	var/ckey
	var/player_key
	var/ip
	var/cid
	var/admin_ckey
	var/reason
	var/expiration_time
	var/applies_to_admins
	var/round_id
	var/list/roles = list()

/datum/central_ban/New(active, ckey, player_key, ip, cid, admin_ckey, reason, expiration_time, applies_to_admins, round_id)
	src.active = active
	src.ckey = ckey
	src.player_key = html_encode(player_key)
	src.ip = ip
	src.cid = cid
	src.admin_ckey = html_encode(admin_ckey)
	src.reason = html_encode(reason)
	src.expiration_time = expiration_time
	src.applies_to_admins = applies_to_admins
	src.round_id = round_id

/datum/central_ban/proc/is_server_ban()
	return "Server" in roles

/datum/central_ban/proc/target_string()
	if(player_key)
		return player_key
	return "[ip || "NULL"]/[cid ? html_encode(cid) : "NULL"]"

/datum/central_ban/proc/matches(client/player)
	if(ckey && player.ckey == ckey)
		return TRUE
	if(ip && player.address == ip)
		return TRUE
	return cid && player.computer_id == cid

#undef CENTRAL_BAN_SYNC_MAX_IDS
