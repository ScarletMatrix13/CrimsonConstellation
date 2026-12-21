/datum/station_trait/thunder_storm
	name = "Гроза"
	trait_type = STATION_TRAIT_NEGATIVE
	can_revert = FALSE

	darkpack_allowed = TRUE
	newspaper_message = "Этой ночью ожидается сильная гроза."
	newspaper_chance = 75

/datum/station_trait/thunder_storm/on_round_start()
	. = ..()
	if(check_holidays(FESTIVE_SEASON))
		SSweather.run_weather(/datum/weather/snow_storm/endless)
	else
		SSweather.run_weather(/datum/weather/particle/rain_storm/endless)

/datum/weather/particle/rain_storm/endless
	name = "endless rain"
	probability = 0
	target_trait = ZTRAIT_STATION
	turf_weather_chance = 0.0001
	turf_thunder_chance = THUNDER_CHANCE_VERY_RARE
	weather_flags = parent_type::weather_flags | WEATHER_ENDLESS

/datum/weather/snow_storm/endless
	name = "endless snow"
	probability = 0
	desc = "A harsh blizzard affects the city, burying any area unfortunate enough to be in its path."
	target_trait = ZTRAIT_STATION
	weather_temperature = BODYTEMP_COLD_DAMAGE_LIMIT + 1 // Brrrr
	weather_flags = (WEATHER_MOBS | WEATHER_BAROMETER | WEATHER_ENDLESS)


/datum/station_trait/foggy_night
	name = "Туманная ночь"
	trait_type = STATION_TRAIT_NEGATIVE

	darkpack_allowed = TRUE
	newspaper_message = "Синоптики обещают туман на дорогах: не забудьте включить дальний свет."
	newspaper_chance = 60

/datum/station_trait/foggy_night/on_round_start()
	. = ..()
	set_starlight(null, GLOB.starlight_range*0.8, GLOB.starlight_power*0.5)

/datum/station_trait/faulty_power_grid
	name = "Неисправная электросеть"
	trait_type = STATION_TRAIT_NEGATIVE
	can_revert = FALSE
	darkpack_allowed = TRUE
	trait_to_give = STATION_TRAIT_BLACKOUT
	newspaper_message = "Городские власти по-прежнему не называют сроков, когда электроснабжение восстановят по всему городу."
	newspaper_chance = 60

/datum/station_trait/faulty_power_grid/on_round_start()
	. = ..()
	for(var/obj/fusebox/F as anything in GLOB.fuseboxes)
		if(prob(75))
			continue
		F.take_damage(rand(50,200))
