// THIS IS A DARKPACK UI FILE
import { useBackend } from 'tgui/backend';
import {
  Box,
  Collapsible,
  DmIcon,
  Icon,
  Section,
  Stack,
  Tooltip,
} from 'tgui-core/components';

import { LoadingScreen } from '../../common/LoadingScreen';
import type { DisciplineInfo, PreferencesMenuData, ServerData } from '../types';
import { useServerPrefs } from '../useServerPrefs';

type DisciplineCardProps = {
  discipline: DisciplineInfo;
  isClanDiscipline: boolean;
  clanName: string | null;
  trusted: boolean;
  level: number;
  pointsAvailable: number;
  pointsSpent: number;
  active: boolean;
  learned: boolean;
  generationDisabled: boolean;
  canAdjustDisabled: boolean;
  lockedLevel: number;
  canActivate: boolean;
  canAdd: boolean;
  onDotClick: (position: number) => void;
  onActiveClick: () => void;
};

function DisciplineCard(props: DisciplineCardProps) {
  const {
    discipline,
    isClanDiscipline,
    clanName,
    trusted,
    level,
    pointsAvailable,
    pointsSpent,
    active,
    learned,
    generationDisabled,
    canAdjustDisabled,
    lockedLevel,
    canActivate,
    canAdd,
    onDotClick,
    onActiveClick,
  } = props;
  const pointsRemaining = pointsAvailable - pointsSpent;
  const isRare = discipline.rarity === 'rare';
  const maxLevel = discipline.max_level;

  return (
    <Box
      style={{
        width: '25%',
        minWidth: '130px',
        padding: '6px',
        boxSizing: 'border-box',
      }}
    >
      <Section style={{ opacity: active ? 1 : 0.6 }}>
        <Stack vertical align="center">
          <Stack.Item align="flex-end" width="100%">
            <Icon
              name={active ? 'times' : 'power-off'}
              aria-label={`${active ? 'Отключить' : 'Включить'} ${discipline.name}`}
              color={active ? 'red' : canActivate ? 'green' : 'gray'}
              onClick={active || canActivate ? onActiveClick : undefined}
              style={{
                cursor: active || canActivate ? 'pointer' : 'not-allowed',
              }}
            />
          </Stack.Item>
          {discipline.icon && discipline.icon_state && (
            <Stack.Item>
              <DmIcon
                icon={discipline.icon}
                icon_state={discipline.icon_state}
                height="96px"
                width="96px"
              />
            </Stack.Item>
          )}
          <Stack.Item>
            <Tooltip
              content={
                <>
                  {isClanDiscipline && clanName && (
                    <Box color="gold" textAlign="center">
                      (Клановая дисциплина: {clanName})
                    </Box>
                  )}
                  <Box color={isRare ? 'red' : 'label'} textAlign="center">
                    {isRare ? 'Редкая дисциплина' : 'Обычная дисциплина'}
                  </Box>
                  {discipline.desc.split('\n').map((line, i) => (
                    <Box key={i}>{line}</Box>
                  ))}
                </>
              }
            >
              <Box bold textAlign="center">
                {discipline.name}
                {isClanDiscipline && (
                  <Box inline color="gold" ml={0.5}>
                    <Icon name="users-rectangle" />
                  </Box>
                )}
              </Box>
            </Tooltip>
          </Stack.Item>
          <Stack.Item>
            <Box textAlign="center" fontSize="0.9em">
              {isClanDiscipline && (
                <Box inline color="gold" mr={0.5}>
                  Клановая
                </Box>
              )}
              <Box inline color={isRare ? 'red' : 'label'}>
                {isRare ? 'Редкая' : 'Обычная'}
              </Box>
              {!active && (
                <Box inline color="orange" ml={0.5}>
                  {generationDisabled
                    ? 'Отключена из-за ограничений'
                    : learned
                      ? 'Изучена, неактивна'
                      : canAdd
                        ? 'Доступна для выбора'
                        : 'Нет свободного места'}
                </Box>
              )}
            </Box>
          </Stack.Item>
          <Stack.Item>
            <Stack justify="center">
              {Array.from({ length: maxLevel }, (_, i) => {
                const position = i + 1;
                const filled = position <= level;
                const wouldIncrease = position > level;
                const resetsToLesson =
                  generationDisabled && lockedLevel > 0 && position === lockedLevel;
                const canAfford =
                  trusted || resetsToLesson || pointsRemaining >= position - level;
                const clickable =
                  (!generationDisabled || canAdjustDisabled) &&
                  (active || !learned || generationDisabled) &&
                  position >= lockedLevel &&
                  (position !== lockedLevel ||
                    level > lockedLevel ||
                    generationDisabled) &&
                  canAdd &&
                  (filled || canAfford);
                return (
                  <Stack.Item key={i}>
                    <Icon
                      name="circle"
                      aria-label={`${discipline.name}, уровень ${position}`}
                      color={
                        filled
                          ? 'white'
                          : wouldIncrease && !canAfford
                            ? 'rgba(255,255,255,0.07)'
                            : 'rgba(255,255,255,0.18)'
                      }
                      onClick={
                        clickable ? () => onDotClick(position) : undefined
                      }
                      style={{
                        cursor: clickable ? 'pointer' : 'not-allowed',
                        fontSize: '13px',
                        margin: '0 2px',
                      }}
                    />
                  </Stack.Item>
                );
              })}
            </Stack>
          </Stack.Item>
        </Stack>
      </Section>
    </Box>
  );
}

type DisciplinesInnerProps = {
  disciplines: ServerData['disciplines'];
};

function DisciplinesInner(props: DisciplinesInnerProps) {
  const { disciplines } = props;
  const { act, data } = useBackend<PreferencesMenuData>();
  const disciplineLevels = data.discipline_levels || {};
  const learnedDisciplines = data.learned_disciplines || {};
  const activeDisciplines = new Set(
    Object.keys(data.active_disciplines || {}).filter(
      (path) => data.active_disciplines[path],
    ),
  );
  const clanDisciplines = new Set(data.clan_disciplines || []);
  const clanName = data.clan_name ?? null;
  const isGhoul = data.character_preferences.misc.splats === 'splat_ghoul';
  const isThinBlood = !isGhoul && !!data.generation_info?.thin_blood;
  const pointsSpent = data.discipline_points_spent ?? 0;
  const trusted =
    data.character_preferences.misc.splats === 'splat_kindred' &&
    !!data.is_trusted;
  const generationCap = data.generation_discipline_cap ?? 5;
  const countCap = data.generation_discipline_count_cap ?? 5;
  const knownCount = data.known_discipline_count ?? 0;
  const activeCap = isGhoul ? countCap : generationCap;
  const activeCount = data.active_discipline_count ?? activeDisciplines.size;
  const tier = data.discipline_tier ?? 'Птенец';
  const tierDetails = data.discipline_tier_details ?? '';

  const handleDotClick = (
    path: string,
    position: number,
    currentLevel: number,
  ) => {
    let newLevel = position;
    if (learnedDisciplines[path] === 0) {
      // An admin unlock has no minimum. Clicking the last dot removes it.
      if (position === currentLevel) {
        newLevel--;
      }
    } else if (position === 1 && currentLevel > 0) {
      newLevel = 0;
    }
    act('set_discipline_level', { discipline: path, level: newLevel });
  };
  const disciplineEntries = Object.entries(disciplines).filter(
    ([path]) =>
      path in learnedDisciplines ||
      (!isThinBlood && (clanDisciplines.has(path) || path in disciplineLevels)),
  );
  const pointsAvailable = data.discipline_points_available ?? 12;
  const pointsRemaining = pointsAvailable - pointsSpent;

  return (
    <Stack vertical fill>
      {tierDetails && (
        <Stack.Item>
          <Section>
            <Collapsible title={tier} open={true} icon={'info'}>
              {tierDetails.split('\n\n').map((paragraph, i) => (
                <Box
                  key={i}
                  mb={i < tierDetails.split('\n\n').length - 1 ? 1 : 0}
                >
                  {paragraph}
                </Box>
              ))}
            </Collapsible>
          </Section>
        </Stack.Item>
      )}
      <Stack.Item>
        <Stack vertical align="center">
          <Stack.Item>
            <Box fontSize={1.5} bold textAlign="center">
              Дисциплины
            </Box>
          </Stack.Item>
          {!trusted && (
            <Stack.Item>
              <Stack justify="center">
                {Array.from({ length: pointsAvailable }, (_, i) => (
                  <Stack.Item key={i}>
                    <Icon
                      name="circle"
                      color={i < pointsRemaining ? 'white' : 'rgba(255,255,255,0.18)'}
                      style={{ fontSize: '10px', margin: '0 1px' }}
                    />
                  </Stack.Item>
                ))}
              </Stack>
            </Stack.Item>
          )}
        </Stack>
      </Stack.Item>
      <Stack.Item>
        <Box color="label" textAlign="center">
          {trusted
            ? 'Trusted · точки без ограничений'
            : <>Осталось точек: {Math.max(pointsRemaining, 0)} / {pointsAvailable}</>}
        </Box>
      </Stack.Item>
      <Stack.Item>
        <Box color="label" textAlign="center">
          <i>
            {trusted
              ? 'Для каждой дисциплины доступен её собственный максимум.'
              : isGhoul
                ? 'Гулю доступна только одна точка в каждой дисциплине. Чтобы получить больше, гуль должен пройти Становление.'
                : 'Запас точек зависит от того, сколько лет Сородич провёл в не-жизни: чем он старше, тем больше точек можно распределить.'}
          </i>
        </Box>
        <Box color="label" textAlign="center">
          {isThinBlood
            ? 'В выданных администратором дисциплинах можно снять все точки. Дисциплина останется в хранилище. Уровень, изученный в раунде, сохраняется при отключении.'
            : 'Отключение возвращает стартовые точки. Изученная в раунде дисциплина остаётся в хранилище даже после отключения.'}
        </Box>
        <Box color="label" textAlign="center">
          <Box inline mr={2}>
            {!trusted && <>Потолок дисциплины <b>{generationCap}</b></>}
          </Box>
          <Box inline mr={2}>
            Выбрано <b>{activeCount} / {trusted ? '∞' : activeCap}</b>
          </Box>
          <Box inline>
            В хранилище <b>{knownCount} / {trusted ? '∞' : countCap}</b>
          </Box>
        </Box>
      </Stack.Item>
      <Stack.Item grow overflowY="auto">
        <Box
          style={{
            display: 'flex',
            flexWrap: 'wrap',
            justifyContent: 'center',
            padding: '8px',
          }}
        >
          {!disciplineEntries.length && (
            <Box color="label" textAlign="center">
              У персонажа пока нет дисциплин. Их можно изучить в раунде у Сородича.
            </Box>
          )}
          {disciplineEntries.map(([path, discipline]) => {
            const startupLevel = disciplineLevels[path] ?? 0;
            const learnedLevel = learnedDisciplines[path] ?? 0;
            const lockedLevel = isThinBlood ? learnedLevel : 0;
            const startupCost = Math.max(0, startupLevel - lockedLevel);
            const generationDisabled = !!data.generation_disabled_disciplines?.[path];
            const hasSlot =
              trusted ||
              path in learnedDisciplines ||
              generationDisabled ||
              (!isGhoul && clanDisciplines.has(path)) ||
              knownCount < countCap;
            const active = activeDisciplines.has(path);
            const knownLevel = Math.max(startupLevel, learnedLevel);
            const level = active ? knownLevel : 0;
            const cappedDiscipline = {
              ...discipline,
              max_level: trusted ? discipline.max_level : Math.min(discipline.max_level, generationCap),
            };
            return (
              <DisciplineCard
                key={path}
                discipline={cappedDiscipline}
                isClanDiscipline={clanDisciplines.has(path)}
                clanName={clanName}
                trusted={trusted}
                level={level}
                pointsAvailable={pointsAvailable}
                pointsSpent={pointsSpent}
                active={active}
                learned={learnedLevel > 0}
                generationDisabled={generationDisabled}
                canAdjustDisabled={learnedLevel <= cappedDiscipline.max_level}
                lockedLevel={lockedLevel}
                canActivate={
                  knownLevel > 0 &&
                  knownLevel <= cappedDiscipline.max_level &&
                  (trusted || (activeCount < activeCap && hasSlot &&
                    (startupCost === 0 || pointsRemaining >= startupCost)))
                }
                canAdd={
                  (trusted || isThinBlood || !learnedLevel || startupLevel > 0) &&
                  (trusted || active || (hasSlot && activeCount < activeCap))
                }
                onDotClick={(position) =>
                  handleDotClick(path, position === lockedLevel ? 0 : position, level)
                }
                onActiveClick={() =>
                  act('set_discipline_active', {
                    discipline: path,
                    active: active ? 0 : 1,
                  })
                }
              />
            );
          })}
        </Box>
      </Stack.Item>
    </Stack>
  );
}

export function DisciplinesPage() {
  const serverData = useServerPrefs();

  if (!serverData) {
    return <LoadingScreen />;
  }

  return <DisciplinesInner disciplines={serverData.disciplines || {}} />;
}
