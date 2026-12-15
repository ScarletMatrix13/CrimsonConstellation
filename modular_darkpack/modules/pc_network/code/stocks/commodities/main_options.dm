/datum/commodity/diamond
	name = "Алмазы"
	ticker = "DMD"
	desc = "Огранённые и необработанные камни. Редкие, дорогие и востребованные, но цена нестабильна."
	item_type = /obj/item/stack/sheet/mineral/diamond
	base_price = 250
	drift = 0.0012
	volatility = 0.02

/datum/commodity/gold
	name = "Золото"
	ticker = "GLD"
	desc = "Надёжный актив с устойчивым спросом и плавным ростом цены."
	item_type = /obj/item/stack/sheet/mineral/gold
	base_price = 120
	drift = 0.0008
	volatility = 0.01

/datum/commodity/silver
	name = "Серебро"
	ticker = "SLV"
	desc = "Дешевле золота. Цена скачет вслед за промышленным спросом."
	item_type = /obj/item/stack/sheet/mineral/silver
	base_price = 60
	drift = 0.0006
	volatility = 0.014

/datum/commodity/bond
	abstract = TRUE
	is_bond = TRUE
	floor_frac = 0.9

/datum/commodity/bond/treasury
	abstract = FALSE
	name = "Муниципальная облигация"
	ticker = "CTB"
	desc = "Городской долг с небольшим купоном и низким риском."
	base_price = 100
	drift = 0.0003
	volatility = 0.002
	coupon = 0.004

/datum/commodity/bond/corporate
	abstract = FALSE
	name = "Корпоративная облигация"
	ticker = "CDB"
	desc = "Заём крупным компаниям. Доходность выше, чем у городских бумаг, но и цена меняется сильнее."
	base_price = 100
	drift = 0.0005
	volatility = 0.005
	floor_frac = 0.8
	coupon = 0.007
