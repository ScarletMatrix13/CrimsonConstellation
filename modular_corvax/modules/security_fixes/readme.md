## Security fixes

Module ID: SECURITY_FIXES

### Description:

HTML escaping uses BYOND's `html_encode` at presentation boundaries. SQL messages and poll fields remain ordinary text and are never decoded.

| Data contract | Handling |
| --- | --- |
| Individual log messages | Callers are mixed: say and emote text is already sanitized, other callers log raw input. Decode, then encode, so sanitized text reads normally and raw markup stays inert. Trusted log colour markup is added afterwards. |
| Individual log headings, forensic records | Encode the recorded string without decoding it. |
| SQL note/message bodies and edit history | Store and edit raw text, as upstream does. Encode only the HTML-facing query result or notification. The edit history viewer encodes the stored log and restores only the `<br>` and `<hr>` separators. |
| Poll questions, subtitles, options and rating descriptions | Keep raw text in datums and SQL. Encode at every player/admin HTML output and form field. |
| Atom/item display names and photo metadata | Existing producers, including text inputs, CD labels and Paint exports, already encode these display strings. Decode immediately before encoding at the defensive HTML boundary to preserve their displayed text; never render the decoded intermediate value. |
| Item descriptions | Left as markup: stock descriptions use `<i>`, `<br>` and spans, in tooltips as in examine. CD labels and Paint exports encode player text where the description is built. |
| Persistent trophy names | The JSON saves `fish.name` and `catcher_name` in their display-encoded form. Normalize that known representation when loading. |
| Camera note title and body | Both callers already use `sanitize` before `display_note`; render those encoded values directly. Use a constant window ID, not the title. |

CD track data remains plain text for React interfaces; labels and examine output encode it separately. The database storage format for notes and polls is unchanged from upstream: no heuristic entity decoding or migration is performed.

Homepage Builder (geocities) is deliberately outside this module's scope.

Ticket replies require access to the ticket. Non-admin viewers do not receive staff action logs. Non-staff viewers see the public identity recorded when a staff message was sent, rather than a stealthed administrator's key.

Archive point transfers validate the amount and the eligible recipient. Translation submissions have a 10-second per-client cooldown. PC network authorization changes are deliberately outside this module's scope.

Telecomms logging follows tgstation PR #98575. The remaining fixes are local to crimson-grid, based on master `f11135ece3b`. During upstream merges, retain output escaping and authorization checks rather than duplicate them. The geocities storage format is unchanged.

### TG Proc/File Changes:

- `code/__HELPERS/logging/mob.dm`: escape individual log message text before adding trusted presentation markup.
- `code/modules/admin/verbs/individual_logging.dm`: escape entry headings.
- `code/modules/tgui_panel/telemetry.dm`: validate identity field shape and escape administrative output.
- `code/game/machinery/telecomms/machine_interactions.dm`: validated removal and encoded logs.
- `code/controllers/subsystem/persistence/trophy_fishes.dm`: escape loaded names.
- `code/modules/admin/poll_management.dm`, `code/modules/mob/dead/new_player/poll.dm`: keep raw poll data and encode it in admin/player HTML views, forms and notifications.
- `code/modules/admin/sql_message_system.dm`, `code/modules/admin/topic.dm`: escape messages in views and notifications, and the edit history viewer.
- `code/modules/admin/view_variables/view_variables.dm`, `code/game/atom/atom_vv.dm`, `code/modules/admin/verbs/hiddenprints.dm`: escape headings.
- `code/modules/photography/photos/photo.dm`: escape photo title/caption and correct the close-window ID.
- `code/modules/tooltip/tooltip.dm`: escape the tooltip title.
- `code/game/machinery/camera/camera_construction.dm`: fixed note window ID.
- `code/modules/tgui/tgui_window.dm`: external links restricted to HTTP(S).
- `modular_darkpack/modules/pc_network/code/cd.dm`: HTML-safe labels and examine output.
- `modular_darkpack/modules/pc_network/code/programs/paint.dm`: escape exported photo metadata.
- `modular_darkpack/modules/pc_network/code/programs/network_log.dm`: escape device IDs in messages.
- `modular_darkpack/modules/paths/code/thaumaturgy_archives.dm`: finite amounts and eligible human recipients.
- `modular_darkpack/modules/guestbook/code/guestbook.dm`: reject non-mob name lookups.
- `modular_corvax/modules/ticket_manager/code/help_ticket/help_ticket.dm`, `ticket_manager/manager_helpers.dm`, `ticket_manager/manager_topic.dm`: ticket access, data filtering and public staff names.
- `modular_corvax/modules/translations/code/translate_suggest_ru_names.dm`: submission cooldown.

### Modular Overrides:

- None. Output escaping uses the existing BYOND HTML functions; no custom helper is included.

### Defines:

- None.

### Included files that are not contained in this module:

- None.

### Credits:

- tgstation contributors: telecomms fix in PR #98575.
