import { range } from 'es-toolkit';
import type { CSSProperties } from 'react';
import { Box, Button, DmIcon, Icon, Image, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { resolveAsset } from '../assets';
import { useBackend } from '../backend';
import { Window } from '../layouts';

const ROWS = 5;
const COLUMNS = 6;

const BUTTON_DIMENSIONS = '64px';

type GridSpotKey = string;

const getGridSpotKey = (spot: [number, number]): GridSpotKey => {
  return `${spot[0]}/${spot[1]}`;
};

const CornerText = (props: {
  align: 'left' | 'right';
  children: string;
}): React.JSX.Element => {
  const { align, children } = props;

  return (
    <Box
      style={{
        position: 'relative',
        left: align === 'left' ? '2px' : '-2px',
        textAlign: align,
        textShadow: '1px 1px 1px #555',
      }}
    >
      {children}
    </Box>
  );
};

type AlternateAction = {
  icon: string;
  text: string;
};

const ALTERNATE_ACTIONS: Record<string, AlternateAction> = {
  knot: {
    icon: 'shoe-prints',
    text: 'Связать шнурки',
  },

  untie: {
    icon: 'shoe-prints',
    text: 'Развязать шнурки',
  },

  unknot: {
    icon: 'shoe-prints',
    text: 'Распутать шнурки',
  },

  remove_item_cuffs: {
    icon: 'handcuffs',
    text: 'Снять наручники',
  },

  enable_internals: {
    icon: 'tg-air-tank',
    text: 'Включить подачу воздуха',
  },

  disable_internals: {
    icon: 'tg-air-tank-slash',
    text: 'Отключить подачу воздуха',
  },

  adjust_jumpsuit: {
    icon: 'tshirt',
    text: 'Поправить одежду',
  },

  adjust_sensor: {
    icon: 'microchip',
    text: 'Настроить датчики',
  },

  strip_accessory: {
    icon: 'ribbon',
    text: 'Снять аксессуар',
  },

  deploy: {
    icon: 'plus',
    text: 'Развернуть МОД',
  },

  undeploy: {
    icon: 'minus',
    text: 'Свернуть МОД',
  },

  activate_mod: {
    icon: 'power-off',
    text: 'Включить МОД',
  },
  deactivate_mod: {
    icon: 'power-off',
    text: 'Выключить МОД',
  },

  access_storage: {
    icon: 'box-open',
    text: 'Open',
  },
};

type StripSlot = {
  displayName: string;
  gridSpot: GridSpotKey;
  image?: string;
  additionalComponent?: React.JSX.Element;
};

const SLOTS: Record<string, StripSlot> = {
  eyes: {
    displayName: 'очки',
    gridSpot: getGridSpotKey([0, 0]),
    image: 'inventory-glasses.png',
  },

  head: {
    displayName: 'головной убор',
    gridSpot: getGridSpotKey([0, 1]),
    image: 'inventory-head.png',
  },

  neck: {
    displayName: 'шея',
    gridSpot: getGridSpotKey([1, 0]),
    image: 'inventory-neck.png',
  },

  mask: {
    displayName: 'маска',
    gridSpot: getGridSpotKey([1, 1]),
    image: 'inventory-mask.png',
  },

  pet_collar: {
    displayName: 'ошейник',
    gridSpot: getGridSpotKey([1, 0]),
    image: 'inventory-collar.png',
  },

  ears: {
    displayName: 'уши',
    gridSpot: getGridSpotKey([0, 2]),
    image: 'inventory-ears.png',
  },

  parrot_headset: {
    displayName: 'гарнитура',
    gridSpot: getGridSpotKey([0, 2]),
    image: 'inventory-ears.png',
  },

  handcuffs: {
    displayName: 'наручники',
    gridSpot: getGridSpotKey([3, 5]),
  },

  legcuffs: {
    displayName: 'кандалы',
    gridSpot: getGridSpotKey([4, 2]),
  },

  jumpsuit: {
    displayName: 'одежда',
    gridSpot: getGridSpotKey([2, 1]),
    image: 'inventory-uniform.png',
  },

  suit: {
    displayName: 'верхняя одежда',
    gridSpot: getGridSpotKey([2, 2]),
    image: 'inventory-suit.png',
  },

  gloves: {
    displayName: 'перчатки',
    gridSpot: getGridSpotKey([3, 4]),
    image: 'inventory-gloves.png',
  },

  right_hand: {
    displayName: 'правая рука',
    gridSpot: getGridSpotKey([2, 4]),
    image: 'inventory-hand_r.png',
    additionalComponent: <CornerText align="left">R</CornerText>,
  },

  left_hand: {
    displayName: 'левая рука',
    gridSpot: getGridSpotKey([2, 5]),
    image: 'inventory-hand_l.png',
    additionalComponent: <CornerText align="right">L</CornerText>,
  },

  upper_right_hand: {
    displayName: 'upper right hand',
    gridSpot: getGridSpotKey([1, 4]),
    image: 'inventory-hand_r.png',
    additionalComponent: <CornerText align="left">(U) R</CornerText>,
  },

  upper_left_hand: {
    displayName: 'upper left hand',
    gridSpot: getGridSpotKey([1, 5]),
    image: 'inventory-hand_l.png',
    additionalComponent: <CornerText align="right">L (U)</CornerText>,
  },

  shoes: {
    displayName: 'обувь',
    gridSpot: getGridSpotKey([4, 1]),
    image: 'inventory-shoes.png',
  },

  suit_storage: {
    displayName: 'хранилище верхней одежды',
    gridSpot: getGridSpotKey([2, 0]),
    image: 'inventory-suit_storage.png',
  },

  id: {
    displayName: 'удостоверение',
    gridSpot: getGridSpotKey([4, 0]),
    image: 'inventory-id.png',
  },

  belt: {
    displayName: 'пояс',
    gridSpot: getGridSpotKey([3, 1]),
    image: 'inventory-belt.png',
  },

  back: {
    displayName: 'рюкзак',
    gridSpot: getGridSpotKey([1, 2]),
    image: 'inventory-back.png',
  },

  left_pocket: {
    displayName: 'левый карман',
    gridSpot: getGridSpotKey([3, 0]),
    image: 'inventory-pocket.png',
  },

  right_pocket: {
    displayName: 'правый карман',
    gridSpot: getGridSpotKey([3, 2]),
    image: 'inventory-pocket.png',
  },
};

enum ObscuringLevel {
  Completely = 1,
  Hidden = 2,
  Inaccessible = 3,
}

type Interactable = {
  interacting: BooleanLike;
};

type AlternateActionIcon = {
  icon: string;
  icon_state: string;
};

type AlternateActions = {
  alternate?: string[];
  alternate_icons?: Record<string, AlternateActionIcon> | null;
};

/**
 * Some possible options:
 *
 * null - No interactions, no item, but is an available slot
 * { interacting: 1 } - No item, but we're interacting with it
 * { icon: icon, name: name } - An item with no alternate actions
 *   that we're not interacting with.
 * { icon, name, interacting: 1 } - An item with no alternate actions
 *   that we're interacting with.
 */
type StripMenuItem =
  | null
  | Interactable
  | ((
      | ({
          icon: string;
          icon_state: string;
          icon_overlays?: string[];
          name: string;
          obscured: ObscuringLevel;
        } & AlternateActions)
      | ({
          obscured: ObscuringLevel;
        } & AlternateActions)
    ) &
      Partial<Interactable>);

type StripMenuData = {
  items: Record<keyof typeof SLOTS, StripMenuItem>;
  name: string;
};

export const StripMenu = (props) => {
  const { act, data } = useBackend<StripMenuData>();

  const gridSpots = new Map<GridSpotKey, string>();
  for (const key of Object.keys(data.items)) {
    gridSpots.set(SLOTS[key].gridSpot, key);
  }

  return (
    // (64 + 6) * 6 + 6 = 426
    // (64 + 6) * 5 + 6 + 31 (from title) =
    <Window title={`Обыск: ${data.name}`} width={426} height={387}>
      <Window.Content>
        <Stack fill vertical>
          {range(0, ROWS).map((row) => (
            <Stack.Item key={row}>
              <Stack fill>
                {range(0, COLUMNS).map((column) => {
                  const key = getGridSpotKey([row, column]);
                  const keyAtSpot = gridSpots.get(key);

                  if (!keyAtSpot) {
                    return (
                      <Stack.Item
                        key={key}
                        style={{
                          width: BUTTON_DIMENSIONS,
                          height: BUTTON_DIMENSIONS,
                        }}
                      />
                    );
                  }

                  const item = data.items[keyAtSpot];
                  const slot = SLOTS[keyAtSpot];

                  let content: React.JSX.Element | undefined;
                  let alternateActions: React.JSX.Element[] | undefined;
                  let tooltip: string | undefined;

                  if (item === null) {
                    tooltip = slot.displayName;
                  } else if ('name' in item) {
                    const renderLayer = (state: string) => (
                      <DmIcon
                        key={state}
                        icon={item.icon}
                        icon_state={state}
                        width={BUTTON_DIMENSIONS}
                        height={BUTTON_DIMENSIONS}
                        style={{
                          gridArea: '1 / 1',
                          verticalAlign: 'middle',
                        }}
                      />
                    );
                    content = item.icon_overlays ? (
                      <Box
                        style={{
                          display: 'inline-grid',
                          verticalAlign: 'middle',
                        }}
                      >
                        {renderLayer(item.icon_state)}
                        {item.icon_overlays.map(renderLayer)}
                      </Box>
                    ) : (
                      renderLayer(item.icon_state)
                    );

                    tooltip = item.name;
                  } else if (
                    'obscured' in item &&
                    (item.obscured === ObscuringLevel.Hidden ||
                      item.obscured === ObscuringLevel.Completely)
                  ) {
                    content = (
                      <Icon
                        name={
                          item.obscured === ObscuringLevel.Completely
                            ? 'ban'
                            : 'eye-slash'
                        }
                        size={3}
                        ml={0}
                        mt={2.5}
                        style={{
                          textAlign: 'center',
                          verticalAlign: 'middle',
                          height: '100%',
                          width: '100%',
                        }}
                      />
                    );

                    tooltip = `закрыто: ${slot.displayName}`;
                  }

                  if (item && 'alternate' in item && item.alternate?.length) {
                    alternateActions = item.alternate.map(
                      (alternateKey, idx) => {
                        const alternateAction = ALTERNATE_ACTIONS[alternateKey];
                        const alternateIcon =
                          item.alternate_icons?.[alternateKey];

                        const alternateActionStyle: CSSProperties = {
                          background: 'rgba(0, 0, 0, 0.6)',
                          position: 'absolute',
                          overflow: 'hidden',
                          margin: '0',
                          width: '20px',
                          height: '20px',
                          zIndex: '2',
                          left: idx === 0 ? '0' : undefined,
                          right: idx === 1 ? '0' : undefined,
                          top: idx === 2 ? '0' : undefined,
                          bottom: '0',
                          padding: '0',
                          textAlign: 'center',
                        };
                        return (
                          <Button
                            key={alternateAction.text}
                            onClick={() => {
                              act('alt', {
                                key: keyAtSpot,
                                alternate_action: alternateKey,
                              });
                            }}
                            tooltip={alternateAction.text}
                            style={alternateActionStyle}
                            disabled={
                              item.obscured === ObscuringLevel.Inaccessible
                            }
                            opacity={
                              item.obscured === ObscuringLevel.Inaccessible
                                ? 0.7
                                : 1
                            }
                          >
                            {alternateIcon ? (
                              <DmIcon
                                icon={alternateIcon.icon}
                                icon_state={alternateIcon.icon_state}
                                width="20px"
                                height="20px"
                              />
                            ) : (
                              <Icon name={alternateAction.icon} />
                            )}
                          </Button>
                        );
                      },
                    );
                  }

                  return (
                    <Stack.Item
                      key={key}
                      style={{
                        width: BUTTON_DIMENSIONS,
                        height: BUTTON_DIMENSIONS,
                      }}
                    >
                      <Box
                        style={{
                          position: 'relative',
                          width: '100%',
                          height: '100%',
                        }}
                      >
                        <Button
                          onClick={() => {
                            act('use', {
                              key: keyAtSpot,
                            });
                          }}
                          fluid
                          tooltip={tooltip}
                          style={{
                            background: item?.interacting
                              ? 'hsl(39, 73%, 30%)'
                              : undefined,
                            position: 'relative',
                            width: '100%',
                            height: '100%',
                            padding: '0',
                          }}
                        >
                          {slot.image && !(item && 'name' in item) && (
                            <Image
                              className="centered-image"
                              src={resolveAsset(slot.image)}
                              opacity={0.7}
                              width="64px"
                              height="64px"
                            />
                          )}

                          <Box style={{ position: 'relative' }}>{content}</Box>

                          {slot.additionalComponent}
                        </Button>
                        {alternateActions}
                      </Box>
                    </Stack.Item>
                  );
                })}
              </Stack>
            </Stack.Item>
          ))}
        </Stack>
      </Window.Content>
    </Window>
  );
};
