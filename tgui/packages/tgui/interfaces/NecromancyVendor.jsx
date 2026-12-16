import { useState } from 'react';
import { Box, Button, Icon, NumberInput, Section, Stack } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

function Offering({ product, souls, purchase }) {
  const soldOut = product.stock === 0;
  const missing = product.special
    ? 'Не хватает сверхъестественных душ.'
    : 'Не хватает смертных душ.';
  const blocked = product.blocked || (souls < product.price ? missing : null);

  return (
    <Stack align="center" my={1}>
      <Stack.Item width="28px" textAlign="center">
        <Icon name={product.icon} size={1.5} color={product.icon_color || '#c6a5ea'} />
      </Stack.Item>
      <Stack.Item grow>
        <Box bold>{product.name}</Box>
        <Box color="label">{product.details}</Box>
        {!!blocked && !soldOut && <Box color="average">{blocked}</Box>}
      </Stack.Item>
      <Stack.Item width="125px">
        <Button
          fluid
          textAlign="center"
          disabled={soldOut || !!blocked}
          onClick={() => purchase(product.ref)}
        >
          {soldOut
            ? 'Куплено'
            : product.special
              ? product.price + ' Сверх. Душа'
              : product.price === 1
                ? '1 смертная душа'
                : product.price + ' смертных душ'}
        </Button>
      </Stack.Item>
    </Stack>
  );
}

export function NecromancyVendor() {
  const { act, data } = useBackend();
  const [conversionAmount, setConversionAmount] = useState(1);
  const inventory = data.product_records ?? [];
  const souls = data.souls ?? 0;
  const maxSoulConversion = data.max_soul_conversion ?? souls;
  const specialSouls = data.special_souls ?? 0;
  const selectedConversionAmount = Math.min(
    Math.floor(conversionAmount),
    Math.max(1, Math.floor(maxSoulConversion)),
  );
  const renderOffering = (product) => (
    <Offering
      key={product.ref}
      product={product}
      souls={product.special ? specialSouls : souls}
      purchase={(ref) => act('purchase', { ref })}
    />
  );

  return (
    <Window width={570} height={700} theme="blood_cult">
      <Window.Content scrollable>
        <Section
          title="Гримуар некроманта"
          buttons={
            <Box bold color="#d7bbf4">
              Смертных душ {souls} · Сверхъестественных душ {specialSouls}
            </Box>
          }
        >
          <Box color="label">
            «Пепел к пеплу» даёт одну смертную душу. Только Гару, Сородичи и
            Кораксы дают ещё и сверхъестественную. Тело и призрак делят одну награду.
          </Box>
        </Section>
        <Section
          title="Обмен душ на кровь"
          buttons={<Box color="label">{data.blood_display}</Box>}
        >
          <Box color="label" mb={1}>
            Смертная душа восстанавливает до 1 пункта крови, а при полном запасе лечит до 5 единиц
            общего урона тела и органов. Сверхъестественная душа восстанавливает до 10 пунктов
            крови. Если запас ограничен и неполон, его максимум растёт на 5 до конца раунда.
          </Box>
          <Stack align="center" my={1}>
            <Stack.Item>
              <NumberInput
                value={selectedConversionAmount}
                step={1}
                minValue={1}
                maxValue={Math.max(1, Math.floor(maxSoulConversion))}
                width="64px"
                onChange={(value) => setConversionAmount(value)}
              />
            </Stack.Item>
            <Stack.Item grow />
            <Stack.Item>
              <Button
                icon="tint"
                color="label"
                disabled={!data.can_convert_souls || souls < 1}
                onClick={() =>
                  act('convert_mortal_souls', { amount: selectedConversionAmount })
                }
              >
                {data.mortal_souls_heal
                  ? 'Исцелиться смертными душами'
                  : 'Обменять смертные души'}
              </Button>
            </Stack.Item>
          </Stack>
          <Button
            icon="tint"
            color="label"
            disabled={!data.can_use_supernatural_soul || specialSouls < 1}
            onClick={() => act('use_supernatural_soul')}
          >
            {data.nothing_to_restore
              ? 'Кровь не требует восстановления'
              : 'Использовать сверхъестественную душу'}
          </Button>
        </Section>
        <Section
          title="Помощь орде"
          buttons={
            <Box color="label">
              Свободных мест {data.free_slots ?? 0}/{data.max_slots ?? 0}
            </Box>
          }
        >
          <Button
            fluid
            icon="exchange-alt"
            color="#dff7ff"
            disabled={souls < 3 || (data.summon_slots_purchased ?? 0) >= 30}
            onClick={() => act('exchange_souls_for_summon_slot')}
          >
            Обменять 3 смертные души на 2 места для нежити
          </Button>
          {inventory
            .filter((item) => item.stock == null && !item.special)
            .map(renderOffering)}
        </Section>
        <Section title="Вознесение орды">
          {inventory.filter((item) => item.special).map(renderOffering)}
        </Section>
        <Section title="Предметы">
          <Box color="label">Ключи и оболы можно приобрести по 3 раза на книгу.</Box>
          {inventory
            .filter((item) => item.stock != null && !item.artifact)
            .map(renderOffering)}
        </Section>
        <Section title="Артефакты">
          {inventory.filter((item) => item.artifact).map(renderOffering)}
        </Section>
      </Window.Content>
    </Window>
  );
}
