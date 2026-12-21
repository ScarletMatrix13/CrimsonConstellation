/proc/sound_effects_command(list/effects, filename_input, filename_output)
	if(!length(effects))
		CRASH("Invalid sound effect chosen.")

	var/list/ffmpeg_arguments = list()
	var/complex = FALSE
	for(var/datum/tts_sound_effect/effect as anything in effects)
		if(effect.complex)
			ffmpeg_arguments = list(effect.ffmpeg_arguments)
			complex = TRUE
			break

		ffmpeg_arguments |= effect.ffmpeg_arguments

	var/cpu_affinity = CONFIG_GET(string/ffmpeg_cpuaffinity)
	var/taskset = cpu_affinity ? "taskset -ac [shell_quote(cpu_affinity)] " : ""
	var/filter_part = complex ? ffmpeg_arguments.Join() : "-filter:a [shell_quote(ffmpeg_arguments.Join(", "))]"
	var/partial_output = shell_quote("[filename_output].part")

	// Written aside and renamed, play_tts plays any output file that exists
	return {"[taskset]ffmpeg -y -hide_banner -loglevel error -i [shell_quote(filename_input)] [filter_part] -f ogg [partial_output] || { code=$?; rm -f [partial_output]; exit $code; }
mv -f [partial_output] [shell_quote(filename_output)]
"}

/proc/shell_quote(text)
	return "'[replacetext("[text]", "'", "'\\''")]'"

/datum/tts_sound_effect
	/// If set to TRUE, this effect will ignore all other filters.
	var/complex = FALSE
	/// Text suffix used for caching file with specific effects.
	var/suffix
	/// Filter arguments passed to ffmpeg.
	var/ffmpeg_arguments

/datum/tts_sound_effect/radio
	suffix = "_radio"
	ffmpeg_arguments = "highpass=f=1000, lowpass=f=3000, acrusher=1:1:50:0:log"

/datum/tts_sound_effect/megaphone
	suffix = "_megaphone"
	ffmpeg_arguments = "highpass=f=500, lowpass=f=4000, volume=volume=10, acrusher=1:1:45:0:log"
