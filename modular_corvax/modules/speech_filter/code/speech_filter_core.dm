// Builtins only: the test harness compiles this file without the rest of the codebase

#define SPEECH_FILTER_HIDDEN_CHAR "█"
#define SPEECH_FILTER_JOINERS "_.*'"
#define SPEECH_FILTER_MIN_LAYOUT_RUN 3

#define SPEECH_FILTER_COLLAPSED 1
#define SPEECH_FILTER_UNCOLLAPSED 2
#define SPEECH_FILTER_RUN_FIRST 3
#define SPEECH_FILTER_RUN_LAST 4

#define SPEECH_FILTER_LAYOUT_LETTER 1
#define SPEECH_FILTER_LAYOUT_KEY 2
#define SPEECH_FILTER_LAYOUT_CYRILLIC 3

/// Null when the JSON is broken or not an object
/proc/speech_filter_parse(json_text)
	// BYOND regex \s does not match a newline, so a file starting with an empty line needs trimtext
	if(!istext(json_text) || copytext(trimtext(json_text), 1, 2) != "{")
		return null
	var/list/parsed
	try
		parsed = json_decode(json_text)
	catch
		return null
	if(!islist(parsed))
		return null
	return list(
		"streamer" = speech_filter_compile(parsed["streamer"]),
		"mat" = speech_filter_compile(parsed["mat"]),
		"symbols" = speech_filter_compile_symbols(parsed["symbols"]),
	)

/// Roots are kept with repeated letters collapsed, exceptions as written
/proc/speech_filter_compile(list/section)
	if(!islist(section))
		return null
	var/list/roots = speech_filter_normalize_entries(section["roots"], SPEECH_FILTER_COLLAPSED)
	if(!length(roots))
		return null
	return list("roots" = roots, "exceptions" = speech_filter_normalize_entries(section["exceptions"], SPEECH_FILTER_UNCOLLAPSED))

/proc/speech_filter_compile_symbols(list/entries)
	. = list()
	if(!islist(entries))
		return
	for(var/entry in entries)
		if(istext(entry) && length(entry))
			. |= entry

/proc/speech_filter_normalize_entries(list/entries, form)
	. = list()
	if(!islist(entries))
		return
	for(var/entry in entries)
		if(!istext(entry))
			continue
		var/list/forms = speech_filter_normalize(speech_filter_word_chars(entry))
		var/normalized = forms[form]
		if(length(normalized))
			. |= normalized

/// Returns list("text", "streamer", "mat", "symbols"): the text with every hit blacked out, and which list caught something.
/// `lists` holds the compiled lists to check by name
/proc/speech_filter_apply(text, list/lists)
	. = list("text" = text, "streamer" = FALSE, "mat" = FALSE, "symbols" = FALSE)
	if(!istext(text) || !length(text) || !length(lists))
		return
	var/list/word_lists = list()
	for(var/name in list("streamer", "mat"))
		if(lists[name])
			word_lists[name] = lists[name]
	var/list/spans = list()
	if(length(word_lists))
		for(var/list/word as anything in speech_filter_words(text) + speech_filter_layout_runs(text))
			var/hit_list = speech_filter_first_hit(word[3], word_lists)
			if(!hit_list)
				continue
			.[hit_list] = TRUE
			spans += list(list(word[1], word[2]))
	var/list/symbols = lists["symbols"]
	for(var/symbol in symbols || list())
		var/position = findtextEx(text, symbol)
		while(position)
			.["symbols"] = TRUE
			var/after = position + length(symbol)
			spans += list(list(position, after))
			position = findtextEx(text, symbol, after)
	if(length(spans))
		.["text"] = speech_filter_replace_spans(text, spans)

/proc/speech_filter_first_hit(list/forms, list/word_lists)
	for(var/name in word_lists)
		if(speech_filter_word_hit(forms, word_lists[name]))
			return name
	return null

/// Spans are list(first byte, byte after it); overlapping spans become one
/proc/speech_filter_replace_spans(text, list/spans)
	speech_filter_sort_spans(spans)
	var/filtered = ""
	var/copied_up_to = 1
	var/index = 1
	while(index <= length(spans))
		var/list/span = spans[index]
		var/start = span[1]
		var/end = span[2]
		index++
		while(index <= length(spans))
			var/list/next_span = spans[index]
			if(next_span[1] >= end)
				break
			end = max(end, next_span[2])
			index++
		filtered += copytext(text, copied_up_to, start) + speech_filter_hidden(length_char(copytext(text, start, end)))
		copied_up_to = end
	return filtered + copytext(text, copied_up_to)

/proc/speech_filter_sort_spans(list/spans)
	for(var/index in 2 to length(spans))
		var/list/current = spans[index]
		var/previous_index = index - 1
		while(previous_index >= 1)
			var/list/previous = spans[previous_index]
			if(previous[1] <= current[1])
				break
			spans[previous_index + 1] = previous
			previous_index--
		spans[previous_index + 1] = current

/proc/speech_filter_hidden(char_count)
	. = ""
	for(var/i in 1 to char_count)
		. += SPEECH_FILTER_HIDDEN_CHAR

/// Each word is list(first byte, byte after it, normalized forms); a run of single letters split by dots or spaces makes one word
/proc/speech_filter_words(text)
	var/list/raw_words = list()
	var/text_length = length(text)
	var/position = 1
	while(position <= text_length)
		var/char = text[position]
		if(!speech_filter_is_word_char(char))
			position += length(char)
			continue
		var/start = position
		var/raw = char
		position += length(char)
		while(position <= text_length)
			char = text[position]
			if(speech_filter_is_word_char(char))
				raw += char
				position += length(char)
				continue
			var/next_position = position + length(char)
			if(!findtextEx(SPEECH_FILTER_JOINERS, char) || next_position > text_length)
				break
			var/next_char = text[next_position]
			if(!speech_filter_is_word_char(next_char))
				break
			raw += next_char
			position = next_position + length(next_char)
		raw_words += list(list(start, position, raw))
	return speech_filter_join_single_letters(raw_words)

/proc/speech_filter_join_single_letters(list/raw_words)
	. = list()
	var/index = 1
	while(index <= length(raw_words))
		var/list/word = raw_words[index]
		var/last = index
		if(length_char(word[3]) == 1)
			while(last < length(raw_words))
				var/list/next_word = raw_words[last + 1]
				if(length_char(next_word[3]) != 1)
					break
				last++
		var/raw = ""
		for(var/joined in index to last)
			var/list/part = raw_words[joined]
			raw += part[3]
		var/list/last_word = raw_words[last]
		. += list(list(word[1], last_word[2], speech_filter_normalize(raw)))
		index = last + 1

/// Runs typed with the other keyboard layout on, as list(first byte, byte after it, normalized forms of the run in the intended layout)
/proc/speech_filter_layout_runs(text)
	var/static/list/latin_to_cyrillic = list(
		"q" = "й", "w" = "ц", "e" = "у", "r" = "к", "t" = "е", "y" = "н", "u" = "г", "i" = "ш", "o" = "щ", "p" = "з",
		"\[" = "х", "\]" = "ъ", "a" = "ф", "s" = "ы", "d" = "в", "f" = "а", "g" = "п", "h" = "р", "j" = "о", "k" = "л",
		"l" = "д", ";" = "ж", "'" = "э", "z" = "я", "x" = "ч", "c" = "с", "v" = "м", "b" = "и", "n" = "т", "m" = "ь",
		"," = "б", "." = "ю", "`" = "ё",
		"{" = "х", "}" = "ъ", ":" = "ж", "\"" = "э", "<" = "б", ">" = "ю", "~" = "ё",
	)
	var/static/list/cyrillic_to_latin = list(
		"й" = "q", "ц" = "w", "у" = "e", "к" = "r", "е" = "t", "н" = "y", "г" = "u", "ш" = "i", "щ" = "o", "з" = "p",
		"х" = "\[", "ъ" = "\]", "ф" = "a", "ы" = "s", "в" = "d", "а" = "f", "п" = "g", "р" = "h", "о" = "j", "л" = "k",
		"д" = "l", "ж" = ";", "э" = "'", "я" = "z", "ч" = "x", "с" = "c", "м" = "v", "и" = "b", "т" = "n", "ь" = "m",
		"б" = ",", "ю" = ".", "ё" = "`",
	)
	. = list()
	var/text_length = length(text)
	var/position = 1
	while(position <= text_length)
		var/char = text[position]
		var/kind = speech_filter_layout_kind(char, latin_to_cyrillic)
		if(!kind)
			position += length(char)
			continue
		var/start = position
		var/cyrillic = kind == SPEECH_FILTER_LAYOUT_CYRILLIC
		var/has_letter = FALSE
		var/char_count = 0
		var/transliterated = ""
		while(position <= text_length)
			char = text[position]
			kind = speech_filter_layout_kind(char, latin_to_cyrillic)
			if(cyrillic)
				if(kind != SPEECH_FILTER_LAYOUT_CYRILLIC)
					break
				transliterated += cyrillic_to_latin[speech_filter_lower_cyrillic(char)]
			else
				if(kind != SPEECH_FILTER_LAYOUT_LETTER && kind != SPEECH_FILTER_LAYOUT_KEY)
					break
				has_letter = has_letter || kind == SPEECH_FILTER_LAYOUT_LETTER
				transliterated += latin_to_cyrillic[speech_filter_lower_char(char)]
			char_count++
			position += length(char)
		if(char_count >= SPEECH_FILTER_MIN_LAYOUT_RUN && (cyrillic || has_letter))
			. += list(list(start, position, speech_filter_normalize(transliterated)))

/proc/speech_filter_layout_kind(char, list/latin_to_cyrillic)
	switch(text2ascii(char))
		if(1040 to 1103, 1025, 1105)
			return SPEECH_FILTER_LAYOUT_CYRILLIC
		if(65 to 90, 97 to 122)
			return SPEECH_FILTER_LAYOUT_LETTER
	if(latin_to_cyrillic[char])
		return SPEECH_FILTER_LAYOUT_KEY
	return null

/// Lowercase that keeps ё, which has its own key
/proc/speech_filter_lower_cyrillic(char)
	var/code = text2ascii(char)
	switch(code)
		if(1040 to 1071)
			return ascii2text(code + 32)
		if(1025)
			return "ё"
	return char

/// Lowercase, ё as е, lookalikes as Cyrillic in a Cyrillic word; the run lists map each collapsed character to its first and last uncollapsed one
/proc/speech_filter_normalize(raw)
	var/static/list/lookalikes = list(
		"a" = "а", "b" = "в", "c" = "с", "e" = "е", "h" = "н", "i" = "и", "k" = "к", "m" = "м",
		"n" = "п", "o" = "о", "p" = "р", "t" = "т", "u" = "и", "x" = "х", "y" = "у",
		"0" = "о", "3" = "з", "4" = "ч", "6" = "б",
	)
	var/list/chars = list()
	var/has_cyrillic = FALSE
	var/position = 1
	while(position <= length(raw))
		var/char = raw[position]
		position += length(char)
		char = speech_filter_lower_char(char)
		var/code = text2ascii(char)
		if(code >= 1072 && code <= 1103)
			has_cyrillic = TRUE
		chars += char
	var/collapsed = ""
	var/uncollapsed = ""
	var/list/run_first = list()
	var/list/run_last = list()
	var/previous
	var/index = 0
	for(var/char in chars)
		index++
		if(has_cyrillic && lookalikes[char])
			char = lookalikes[char]
		uncollapsed += char
		if(char == previous)
			run_last[length(run_last)] = index
			continue
		collapsed += char
		run_first += index
		run_last += index
		previous = char
	return list(collapsed, uncollapsed, run_first, run_last)

/proc/speech_filter_lower_char(char)
	var/code = text2ascii(char)
	switch(code)
		if(65 to 90, 1040 to 1071)
			return ascii2text(code + 32)
		if(1025, 1105)
			return "е"
		if(1030, 1110)
			return "и"
	return char

/proc/speech_filter_word_chars(text)
	. = ""
	var/position = 1
	while(position <= length(text))
		var/char = text[position]
		position += length(char)
		if(speech_filter_is_word_char(char))
			. += char

/proc/speech_filter_is_word_char(char)
	switch(text2ascii(char))
		if(48 to 57, 65 to 90, 97 to 122, 1040 to 1103, 1025, 1105, 1030, 1110)
			return TRUE
	return FALSE

/// Whether a root occurs in the collapsed word with no exception around it in the uncollapsed one
/proc/speech_filter_word_hit(list/forms, list/compiled)
	if(!compiled)
		return FALSE
	var/collapsed = forms[SPEECH_FILTER_COLLAPSED]
	var/list/run_first = forms[SPEECH_FILTER_RUN_FIRST]
	var/list/run_last = forms[SPEECH_FILTER_RUN_LAST]
	var/list/exceptions = compiled["exceptions"]
	for(var/root in compiled["roots"])
		var/position = findtextEx(collapsed, root)
		while(position)
			var/first_char = length_char(copytext(collapsed, 1, position)) + 1
			var/last_char = first_char + length_char(root) - 1
			// A doubled letter at either end of the root may lie partly outside an exception
			if(!speech_filter_excused(forms[SPEECH_FILTER_UNCOLLAPSED], run_last[first_char], run_first[last_char], exceptions))
				return TRUE
			position = findtextEx(collapsed, root, position + length(collapsed[position]))
	return FALSE

/// Whether an occurrence of some exception covers characters span_first to span_last
/proc/speech_filter_excused(uncollapsed, span_first, span_last, list/exceptions)
	for(var/exception in exceptions)
		var/position = findtextEx(uncollapsed, exception)
		while(position)
			var/first_char = length_char(copytext(uncollapsed, 1, position)) + 1
			if(first_char > span_first)
				break
			if(span_last <= first_char + length_char(exception) - 1)
				return TRUE
			position = findtextEx(uncollapsed, exception, position + length(uncollapsed[position]))
	return FALSE

#undef SPEECH_FILTER_HIDDEN_CHAR
#undef SPEECH_FILTER_JOINERS
#undef SPEECH_FILTER_MIN_LAYOUT_RUN
#undef SPEECH_FILTER_COLLAPSED
#undef SPEECH_FILTER_UNCOLLAPSED
#undef SPEECH_FILTER_RUN_FIRST
#undef SPEECH_FILTER_RUN_LAST
#undef SPEECH_FILTER_LAYOUT_LETTER
#undef SPEECH_FILTER_LAYOUT_KEY
#undef SPEECH_FILTER_LAYOUT_CYRILLIC
