/mob/living/basic/beastmaster/giovanni_zombie
	name = "Shambling Corpse"
	desc = "Когда в аду не останется места, мёртвые выйдут на землю."
	icon = 'modular_darkpack/modules/npc/icons/necromancy_zombies.dmi'
	icon_state = "zombie"
	icon_living = "zombie"
	icon_dead = "zombie_dead"
	mob_biotypes = MOB_UNDEAD
	maxHealth = 35
	health = 35
	speed = 1
	melee_damage_lower = 12
	melee_damage_upper = 12
	attack_verb_continuous = "bites"
	attack_verb_simple = "bite"
	attack_sound = 'sound/mobs/non-humanoids/dog/growl1.ogg'
	status_flags = CANPUSH
	basic_mob_flags = DEL_ON_DEATH
	combat_mode = TRUE
	faction = list(VAMPIRE_CLAN_GIOVANNI)
	ai_controller = /datum/ai_controller/basic_controller/beastmaster_summon

	/// Shared only by the undead released together. Does not keep the former owner alive.
	var/feral_horde_id

/mob/living/basic/beastmaster/giovanni_zombie/proc/start_feral_hunt(horde_id)
	feral_horde_id = horde_id
	var/list/friends = ai_controller.blackboard[BB_FRIENDS_LIST]
	for(var/mob/living/former_friend in friends?.Copy())
		unfriend(former_friend)
	ai_controller.set_behavior_tree_override(SUBPLAN_ID_PET_COMMAND, /datum/bt_node/subtree/simple_hostile_combat)

/mob/living/basic/beastmaster/giovanni_zombie/proc/stop_feral_hunt()
	if(!feral_horde_id)
		return
	feral_horde_id = null
	ai_controller.clear_blackboard_key(BB_CURRENT_TARGET)
	ai_controller.clear_blackboard_key(BB_CURRENT_TARGET_HIDING_LOCATION)
	ai_controller.set_behavior_tree_override(SUBPLAN_ID_PET_COMMAND, null)

/mob/living/basic/beastmaster/giovanni_zombie/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)

/mob/living/basic/beastmaster/giovanni_zombie/level1 // Low health, low damage distraction unit
	name = "drone"
	desc = "Безвольный, измученный призрак."
	icon = 'modular_darkpack/modules/npc/icons/necromancy_zombies.dmi'
	icon_state = "ghost_animated"
	icon_living = "ghost_animated"
	mob_biotypes = MOB_UNDEAD
	response_help_continuous = "passes through"
	response_help_simple = "pass through"
	speed = 2
	maxHealth = 60
	health = 60
	melee_damage_lower = 15
	melee_damage_upper = 15
	attack_verb_continuous = "grips"
	attack_verb_simple = "grip"
	attack_sound = 'sound/effects/hallucinations/growl1.ogg'
	death_message = "с воплем рассыпается, оставляя горстку эктоплазмы!"
	light_system = OVERLAY_LIGHT
	light_range = 1
	light_power = 2
	speak_emote = list("weeps")

/mob/living/basic/beastmaster/giovanni_zombie/level1/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/death_drops, /obj/item/ectoplasm)

/mob/living/basic/beastmaster/giovanni_zombie/level2 // Fragile, low-damage harass, rat equivalent
	name = "parassita"
	desc = "Семенящее нечто из несметного числа пальцев и мелких острых зубов."
	icon = 'modular_darkpack/modules/npc/icons/necromancy_zombies.dmi'
	icon_state = "ratzombie"
	icon_living = "ratzombie"
	response_help_continuous = "shoos away"
	response_help_simple = "shoo away"
	response_disarm_continuous = "knocks aside"
	response_disarm_simple = "knock aside"
	response_harm_continuous = "stomps"
	response_harm_simple = "stomp"
	density = FALSE
	speed = 0
	maxHealth = 20
	health = 20
	melee_damage_lower = 8
	melee_damage_upper = 14
	attack_verb_continuous = "nibbles"
	attack_verb_simple = "nibble"
	attack_sound = 'modular_darkpack/modules/npc/sound/rat.ogg'
	speak_emote = list("squeaks")
	death_message = "стремительно съёживается и усыхает!"

/mob/living/basic/beastmaster/giovanni_zombie/level2/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/swarming, 16, 16) //max_x, max_y
	AddElement(/datum/element/can_be_held)

/mob/living/basic/beastmaster/giovanni_zombie/level3 // Middling dog-level threat
	name = "compagno"
	desc = "Четыре лапы и грозные челюсти - вот и всё, что роднит эту ковыляющую тварь с собакой."
	icon = 'modular_darkpack/modules/npc/icons/necromancy_zombies.dmi'
	icon_state = "dogzombie"
	icon_living = "dogzombie"
	response_help_continuous = "pets"
	response_help_simple = "pet"
	response_disarm_continuous = "drags aside"
	response_disarm_simple = "drag aside"
	response_harm_continuous = "kicks"
	response_harm_simple = "kick"
	speed = 0
	maxHealth = 80
	health = 80
	melee_damage_lower = 20
	melee_damage_upper = 30
	attack_verb_continuous = "bites"
	attack_verb_simple = "bite"
	attack_sound = 'modular_darkpack/modules/deprecated/sounds/dog.ogg'
	speak_emote = list("borks")
	death_message = "разваливается в груду шерсти и костей!"

/mob/living/basic/beastmaster/giovanni_zombie/level4 // Tanky, but slowed bruiser
	name = "verme"
	desc = "Пустая человеческая оболочка, которую дёргает за ниточки чья-то садистская воля."
	icon = 'modular_darkpack/modules/npc/icons/necromancy_zombies.dmi'
	icon_state = "manzombie"
	icon_living = "manzombie"
	response_help_continuous = "shakes hands with"
	response_help_simple = "shake hands with"
	response_disarm_continuous = "pushes away"
	response_disarm_simple = "push away"
	response_harm_continuous = "punches"
	response_harm_simple = "punch"
	speed = 1.5
	maxHealth = 120
	health = 120
	melee_damage_lower = 25
	melee_damage_upper = 35
	attack_verb_continuous = "batters"
	attack_verb_simple = "batter"
	attack_sound = 'modular_darkpack/modules/deprecated/sounds/zombuzi.ogg'
	speak_emote = list("rasps")
	death_message = "сгнивает и растекается жидкой кашицей!"

/mob/living/basic/beastmaster/giovanni_zombie/level5 // Chonkmaster, only really Tzimisce mobs can provide material
	name = "patrigno"
	desc = "Тошнотворная гора гниющей плоти. На лице - весёлая ухмылка, увековеченная трупным окоченением."
	icon = 'modular_darkpack/modules/npc/icons/necromancy_zombies.dmi'
	icon_state = "fatzombie"
	icon_living = "fatzombie"
	response_help_continuous = "pats down"
	response_help_simple = "pat down"
	response_disarm_continuous = "tries to push"
	response_disarm_simple = "try to push"
	response_harm_continuous = "slaps"
	response_harm_simple = "slap"
	speed = 3
	maxHealth = 300
	health = 300
	melee_damage_lower = 40
	melee_damage_upper = 50
	attack_verb_continuous = "slams into"
	attack_verb_simple = "slam into"
	attack_sound = 'modular_darkpack/modules/powers/sounds/heavypunch.ogg'
	speak_emote = list("gurgles")
	death_message = "оседает и растекается зловонной лужей!"

/*
/mob/living/basic/beastmaster/giovanni_zombie/level1/Initialize(mapload)
	. = ..()
	give_player()

/mob/living/basic/beastmaster/giovanni_zombie/proc/give_player()
	set waitfor = FALSE
	var/list/mob/dead/observer/candidates = pollCandidatesForMob("Do you want to play as summoned ghost?", null, null, null, 50, src)
	for(var/mob/dead/observer/G in GLOB.player_list)
		if(G.key)
			to_chat(G, span_ghostalert("Someone is summoning a ghost!"))
	if(LAZYLEN(candidates))
		var/mob/dead/observer/C = pick(candidates)
		name = C.name
		key = C.key
		visible_message(span_danger("[src] rises with fresh soul!"))
		return TRUE
	visible_message(span_warning("[src] remains unsouled..."))
	return FALSE
*/
