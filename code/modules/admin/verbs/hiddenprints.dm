/client/proc/cmd_show_hiddenprints(atom/victim)
	if(!check_rights(R_ADMIN))
		return

	var/interface = "A log of every player who has touched [victim], sorted by last touch.<br><br><ol>"
	var/victim_hiddenprints = GET_ATOM_HIDDENPRINTS(victim)

	if(!islist(victim_hiddenprints))
		victim_hiddenprints = list()

	var/list/hiddenprints = assoc_to_values(victim_hiddenprints)
	list_clear_nulls(hiddenprints)

	if(!length(hiddenprints))
		hiddenprints = list("Nobody has touched this yet!")

	hiddenprints = sort_list(hiddenprints, GLOBAL_PROC_REF(cmp_hiddenprint_lasttime_dsc))
	for(var/record in hiddenprints)
		interface += "<li>[html_encode(record)]</li><br>" // CORVAX EDIT CHANGE - SECURITY_FIXES. ORIGINAL: interface += "<li>[record]</li><br>"

	interface += "</ol>"

	// CORVAX EDIT ADD - SECURITY_FIXES: only the item title uses the display-name contract; records are plain text.
	var/datum/browser/hiddenprint_view = new(usr, "view_hiddenprints_[REF(victim)]", "[html_encode(html_decode("[victim]"))]'s hiddenprints", 450, 760) // CORVAX EDIT CHANGE - SECURITY_FIXES. ORIGINAL: title used [victim] without escaping
	hiddenprint_view.set_content(interface)
	hiddenprint_view.open()

/proc/cmp_hiddenprint_lasttime_dsc(a, b)
	var/last_a = copytext(a, findtext(a, "\nLast: "))
	var/last_b = copytext(b, findtext(b, "\nLast: "))
	return cmp_text_dsc(last_a, last_b)
