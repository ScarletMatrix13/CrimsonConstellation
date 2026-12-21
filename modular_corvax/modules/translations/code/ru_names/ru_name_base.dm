GLOBAL_LIST_EMPTY(ru_names)

/atom
	// code/__DEFINES/~~~corvax/pronouns.dm for more info
	/// List consists of ("name", "именительный", "родительный", "дательный", "винительный", "творительный", "предложный", "gender")
	var/list/ru_names

/// Хелпер для создания склонений
/proc/ru_names_list(base, nominative, genitive, dative, accusative, instrumental, prepositional, gender)
	if(!base || !nominative || !genitive || !dative || !accusative || !instrumental || !prepositional)
		CRASH("ru_names_list() received incomplete declent list!")
	return list("base" = base, NOMINATIVE = nominative, GENITIVE = genitive, DATIVE = dative, ACCUSATIVE = accusative, INSTRUMENTAL = instrumental, PREPOSITIONAL = prepositional, "gender" = gender)

/// The result is shared by every atom with the same name, never edit it in place
/proc/ru_names_toml(name, prefix, suffix, override_base)
	var/static/list/cache = list()
	var/cache_key = "[name]|[prefix]|[suffix]|[override_base]"
	. = cache[cache_key]
	if(.)
		return .
	. = list()
	var/formatted_name = trimtext(format_text(name))
	if(!length(GLOB.ru_names))
		load_ru_names()
	if(GLOB.ru_names[formatted_name])
		var/base = override_base || "[prefix][name][suffix]"
		var/nominative_form = GLOB.ru_names[formatted_name]["nominative"] || name
		var/genitive_form = GLOB.ru_names[formatted_name]["genitive"] || nominative_form
		var/dative_form = GLOB.ru_names[formatted_name]["dative"] || nominative_form
		var/accusative_form = GLOB.ru_names[formatted_name]["accusative"] || nominative_form
		var/instrumental_form = GLOB.ru_names[formatted_name]["instrumental"] || nominative_form
		var/prepositional_form = GLOB.ru_names[formatted_name]["prepositional"] || nominative_form
		. = ru_names_list(
			base,
			"[prefix][nominative_form][suffix]",
			"[prefix][genitive_form][suffix]",
			"[prefix][dative_form][suffix]",
			"[prefix][accusative_form][suffix]",
			"[prefix][instrumental_form][suffix]",
			"[prefix][prepositional_form][suffix]",
			gender = "[GLOB.ru_names[formatted_name]["gender"] || null]",)
	if(length(GLOB.ru_names))
		cache[cache_key] = .

/// A broken file is read once and logged, retrying it on every lookup stalled world init past TGS's launch timeout
/proc/load_ru_names()
	var/static/load_failed = FALSE
	if(load_failed)
		return
	var/toml_path = "[PATH_TO_TRANSLATE_DATA]/ru_names.toml"
	if(!fexists(file(toml_path)))
		load_failed = TRUE
		GLOB.ru_names = list()
		stack_trace("[toml_path] is missing, objects keep their English names")
		return
	try
		GLOB.ru_names = rustg_read_toml_file(toml_path)
	catch(var/exception/error)
		load_failed = TRUE
		stack_trace("ru_names.toml could not be read, objects keep their English names: [error]")
	if(!islist(GLOB.ru_names))
		GLOB.ru_names = list()

/// Keep the original text (including proper/improper prefixes) in the key and the base form.
/atom/proc/initial_ru_names()
	// Early objects can be created before global initialization. Dynamic names
	// also use the normal lookup so players cannot grow the cache.
	if(!length(GLOB.ru_names) || !istext(name) || name != initial(name))
		return ru_names_toml(name)
	var/static/list/dictionary
	var/static/list/templates
	if(dictionary != GLOB.ru_names)
		dictionary = GLOB.ru_names
		templates = list()
	var/list/template = templates[name]
	if(isnull(template))
		// A dictionary miss is an empty list and can also be reused.
		template = ru_names_toml(name)
		templates[name] = template
	// An individual object's declensions may change after initialization.
	return template.Copy()

/atom/New(mapload, ...)
	. = ..()
	article = null
	// outside mapload Initialize has already run in the parent call and may have set its own declensions
	if(!length(ru_names))
		ru_names_rename(initial_ru_names())

/turf/New(mapload)
	. = ..()
	article = null
	if(!length(ru_names))
		ru_names_rename(initial_ru_names())

/datum/proc/ru_names_rename(list/new_list)
	SHOULD_CALL_PARENT(FALSE)
	CRASH("Unimplemented proc/ru_names_rename() was used")

/// Необходимо использовать ПЕРЕД изменением var/name, и использовать только этот прок для изменения в рантайме склонений
/atom/ru_names_rename(list/new_list)
	if(!length(new_list))
		ru_names = null
		return
	ru_names = new_list
	if(new_list["gender"])
		gender = new_list["gender"]
	else
		gender = src::gender

/**
* Процедура выбора правильного падежа для любого предмета, если у него указан словарь «ru_names», примерно такой:
* RU_NAMES_LIST_INIT("jaws of life", "челюсти жизни", "челюстей жизни", "челюстям жизни", "челюсти жизни", "челюстями жизни", "челюстях жизни")
*/
/datum/proc/declent_ru(declent = NOMINATIVE)
	CRASH("Unimplemented proc/declent_ru() was used")

/proc/get_declented_value(list/declented_list, declent, backup_value)
	if(declent == "gender")
		return declented_list[declent] || backup_value
	return declented_list[declent] || declented_list[NOMINATIVE] || backup_value

/atom/declent_ru(declent)
	. = name
	if(declent == "gender")
		. = gender
	if(!ru_names_fit_name(name) && !ru_names_fit_name(initial(name)))
		return .
	return get_declented_value(ru_names, declent, .)

/// Embedding drops \improper and \proper, so "\improper fence" and the base "fence" compare equal
/atom/proc/ru_names_fit_name(checked_name)
	return length(ru_names) && "[ru_names["base"]]" == "[checked_name]"

/// Used for getting initial values, such as for recipies where resulted atom is not yet created. It can return null - use var/override_backup to have a returned value guaranteed
/proc/declent_ru_initial(target_name, declent = NOMINATIVE, override_backup = null)
	. = override_backup
	if(declent == "gender")
		. = NEUTER
	var/list/declented_list = ru_names_toml(target_name)
	if(!length(declented_list))
		return .
	return get_declented_value(declented_list, declent, .)
