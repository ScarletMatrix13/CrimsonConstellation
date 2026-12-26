# NPC · как устроены жители города

Начни с [handle_automated_movement()](code/human/npc_movement.dm). Здесь видно, что житель делает сейчас. Для обычного прохожего приоритет такой — **угроза → видимый огонь → уход от свидетеля → маршрут**. Если интересует первый шаг после удара, открой [handle_attacked()](code/human/npc_aggression.dm).

## Пример за три минуты

**1. Найди персонажа.** У [охранника](code/human/npc_types/guard.dm) задано `staying = TRUE`, поэтому в мирное время он стоит на посту. Здесь же заданы пистолет, запасная дубинка и `aggressive = TRUE`. Внешность и реплики задаёт [социальная роль охранника](code/human/socialroles/guard.dm). Связь между типом и ролью устанавливает [AssignSocialRole()](code/human/socialroles/__socialrole.dm).

**2. Проследи нападение.** Допустим, игрок ударил прохожего на глазах у охранника. [Сигнал атаки](../../../code/datums/elements/relay_attackers.dm) приходит в `handle_attacked()`. Пострадавший получает `Aggro(attacker, TRUE)`. Свидетели получают `Aggro(attacker)`, если удар подходит под правила оповещения. При толчке, атаке по выносливости или [самообороне](../../../modular_corvax/modules/npc_combat/code/npc_self_defense.dm) они не вмешиваются через этот сигнал.

**3. Посмотри, кто делает первый шаг.** Безоружный мирный прохожий ждёт завершения удара и получает попытку отбежать. В [очереди побега](code/human/npc_reactions.dm) жертвы идут перед свидетелями. Вооружённый охранник отвечает через [`respond_to_danger()` и `attack_and_pursue()`](code/human/npc_aggression.dm) в [обычном цикле решений](code/human/npc_human_subsystem.dm). Серия попаданий не даёт ему дополнительных выстрелов.

## Кто вызывает этот код

Один и тот же `/mob/living/carbon/human/npc` описан в нескольких файлах. У каждого жителя есть своё состояние. Очереди общие для всего сервера.

- `SShumannpcpool` решает, **что делать**. Пока патруль идёт к той же цели с той же скоростью и ничто не мешает, решение можно отложить.
- `SSmovement` выполняет **шаги** патруля и погони. Побег обслуживает `SSnpcreactions`, чтобы прохожий мог отреагировать на удар, пока другие жители идут по маршруту.
- `SSmobs` вызывает **`Life()`** независимо от очереди решений. Здесь обрабатываются физиология и попытки выбраться, если житель застрял.

## Куда вносить изменения

| Задача | С чего начать |
|---|---|
| Добавить вид жителя, изменить его одежду или фразы | [Типы жителей](code/human/npc_types/) и [социальные роли](code/human/socialroles/) |
| Изменить появление, оживление или передачу управления игроку | [__npc.dm](code/human/__npc.dm) и [списки жителей](code/human/npc_globals.dm) |
| Изменить частоту принятия решений | [npc_human_subsystem.dm](code/human/npc_human_subsystem.dm) — `wake()` ставит жителя в очередь, `dispatch()` вызывает решение, `next_batch()` выбирает следующий проход |
| Изменить цель прогулки | [npc_routes.dm](code/human/npc_routes.dm) — `ChoosePath()` выбирает цель, `select_patrol_target()` назначает повторную попытку |
| Проверить, почему NPC остановился | [npc_movement.dm](code/human/npc_movement.dm) — `can_npc_move()`, затем [сон и шаг патруля](../../../modular_corvax/modules/npc_performance/code/npc_performance.dm) |
| Изменить реакцию на попадание или окончание боя | [npc_aggression.dm](code/human/npc_aggression.dm) — `Aggro()`, `respond_to_danger()`, `end_combat()` |
| Изменить реакцию на кражу | [npc_theft.dm](code/human/npc_theft.dm) определяет владельца, [react_to_theft()](code/human/npc_aggression.dm) запускает побег или бой и крик |
| Настроить сопротивление и ответ при захвате | [npc_grab.dm](code/human/npc_grab.dm) — `set_pulledby()`, `handle_grab()`, `released_from_grab()` |
| Разобраться с задержкой первого шага | [npc_reactions.dm](code/human/npc_reactions.dm) — `request()`, `begin_escape()`, `first_step()` |
| Изменить выдачу, перезарядку или выпадение оружия | [npc_equipment.dm](code/human/npc_equipment.dm) — `LateInitialize()`, `handle_gun()`, `drop_sticky_items_on_death()` |
| Изменить начало или прерывание реплики | [npc_dialogue.dm](code/human/npc_dialogue.dm) — `realistic_say()`, `cancel_talking()`. Вопросы прохожим находятся в [street_rumors.dm](../../../modular_corvax/modules/street_rumors/code/street_rumors.dm) |
| Проверить физиологию, застревание или смерть | [npc_life.dm](code/human/npc_life.dm) — `Life()`, `recover_stuck_patrol()`, `death()` |

## Как добавить событие и сохранить порядок действий

- Изменилось состояние жителя — обнови его поля и вызови `SShumannpcpool.wake(npc)`. Очередь сама объединяет повторные запросы. Если событие должно прервать патруль, проверь условие `patrol_is_current()`.
- Для движения, которое житель выбрал сам, используй `start_routine_walk()` и `stop_npc_movement()`. Так патруль не перехватит управление у игрока или дисциплины.
- `can_npc_move()` только проверяет возможность шага. Если NPC держат, `handle_grab()` на обычном ходу выбирает между сопротивлением и атакой. У обоих действий общая задержка `next_move`.
- О краже сообщай после успешного изъятия. Для кражи и захвата используй `Aggro(..., provoked = TRUE)`. Это сохраняет сведения о том, кто действительно ударил NPC.
- После удара, поворота или смены оружия проверь актуальность цели. Эти действия могут сразу вызвать другой сигнал.

## Что происходит при ограблении

1. Обычная реплика занимает от 0,5 до 2 секунд. Успешная кража прерывает набор и вызывает «ВОР!». Повтор того же крика возможен через 3 секунды. На нового вора житель реагирует сразу.
2. При захвате останавливается движение. Уже начатый бой продолжается с обычной задержкой оружия. Исключение из блокировки рук касается только самой хватки. Сторонние ограничения, например наручники, остаются в силе.
3. Первая случайная попытка возможна через 1,5 секунды. Шанс за подходящий ход составляет 20%. Через 5 секунд NPC один раз требует отпустить его. После 15 секунд он при первой возможности один раз сопротивляется без случайного пропуска. Усиленный захват по-прежнему требует выиграть встречный бросок.
4. Мирный житель обычно уходит. Если он успел предупредить, бывший захвативший рядом и активная рука свободна, есть 8% на единственную попытку дать сдачи. Сюда входит до 1% на попытку выбить оружие. Только успешное обезоруживание позволяет попробовать перехватить противника. Перехват прерывается при потере контакта.

## Проверки

| Что менялось | Где смотреть тесты |
|---|---|
| Расписание, смена цели или точки на карте | [npc_dispatch.dm](../../../code/modules/unit_tests/npc_dispatch.dm) и [npc_landmark_turfs.dm](../unit_tests/npc_landmark_turfs.dm) |
| Побег, свидетели или управление | [npc_reaction.dm](../../../code/modules/unit_tests/npc_reaction.dm) |
| Реплики, кража и захват | [npc_dialogue.dm](../../../code/modules/unit_tests/npc_dialogue.dm), [npc_theft.dm](../../../code/modules/unit_tests/npc_theft.dm), [npc_grab.dm](../../../code/modules/unit_tests/npc_grab.dm) |
| Физиология, смерть или экипировка | [npc_life.dm](../../../code/modules/unit_tests/npc_life.dm) |
| Видимость или роли | [npc_observation.dm](../../../code/modules/unit_tests/npc_observation.dm) и [npc_social_roles.dm](../../../code/modules/unit_tests/npc_social_roles.dm) |

## История модуля NPC

Авторы исходной реализации — XeonMations и KCartridge. Изменения DarkPack13 — [#96](https://github.com/DarkPack13/SecondCity/pull/96), [#103](https://github.com/DarkPack13/SecondCity/pull/103), [#156](https://github.com/DarkPack13/SecondCity/pull/156).
