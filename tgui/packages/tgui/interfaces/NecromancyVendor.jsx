import { useEffect, useState } from 'react';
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

function SoulExchange({ balance, maximum = 0, label, icon, onExchange, children }) {
  const limit = Math.max(0, Math.floor(Math.min(balance, maximum)));
  const inputMax = Math.max(1, limit);
  const [selected, setSelected] = useState(1);
  const amount = Math.min(selected, limit);

  // A drag can finish after the balance shrinks. Forget any excess even then.
  useEffect(() => {
    if (selected > inputMax) {
      setSelected(inputMax);
    }
  }, [inputMax, selected]);

  return (
    <Box my={1}>
      <Box color="label" mb={0.5}>
        {children}
      </Box>
      <Stack align="center">
        <Stack.Item>
          <Button
            icon="minus"
            tooltip="На одну душу меньше"
            disabled={amount <= 1}
            onClick={() => setSelected(amount - 1)}
          />
          {/* Disabling a live drag prevents NumberInput from releasing the mouse. */}
          <NumberInput
            key={limit > 1 ? 'editable' : 'fixed'}
            value={amount}
            step={1}
            stepPixelSize={8}
            minValue={limit > 1 ? 1 : 0}
            maxValue={inputMax}
            disabled={limit <= 1}
            width="58px"
            onChange={(value) => setSelected(Math.floor(value))}
          />
          <Button
            icon="plus"
            tooltip="На одну душу больше"
            disabled={amount >= limit}
            onClick={() => setSelected(amount + 1)}
          />
          <Button ml={0.5} disabled={amount >= limit} onClick={() => setSelected(limit)}>
            Макс. {limit}
          </Button>
        </Stack.Item>
        <Stack.Item grow />
        <Stack.Item>
          <Button
            icon={icon}
            color="label"
            disabled={!amount}
            onClick={() => onExchange(amount)}
          >
            {label}
          </Button>
        </Stack.Item>
      </Stack>
    </Box>
  );
}

export function NecromancyVendor() {
  const { act, data } = useBackend();
  const inventory = data.product_records ?? [];
  const souls = data.souls ?? 0;
  const specialSouls = data.special_souls ?? 0;
  const heal = !!data.mortal_souls_heal;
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
          title="Кровь и лечение"
          buttons={<Box color="label">{data.blood_display}</Box>}
        >
          <SoulExchange
            key={heal ? 'heal' : 'blood'}
            balance={souls}
            maximum={data.can_convert_souls ? data.max_soul_conversion : 0}
            label={heal ? 'Исцелиться смертными душами' : 'Обменять смертные души'}
            icon={heal ? 'heart' : 'tint'}
            onExchange={(amount) => act('convert_mortal_souls', { amount, heal })}
          >
            <Box inline bold color="#d7bbf4">Смертная душа</Box>{' '}
            {heal
              ? 'лечит до 5 единиц урона тела и органов.'
              : 'восстанавливает 1 пункт крови. При полном запасе лечит раны.'}
          </SoulExchange>
          <SoulExchange
            balance={specialSouls}
            maximum={data.can_use_supernatural_soul ? data.max_special_soul_conversion : 0}
            label={data.nothing_to_restore
              ? 'Кровь не требует восстановления'
              : 'Обменять сверхъестественные души'}
            icon="tint"
            onExchange={(amount) => act('use_supernatural_soul', { amount })}
          >
            <Box inline bold color="#d7bbf4">Сверхъестественная душа</Box>{' '}
            восстанавливает до 10 пунктов крови. Если запас ограничен, его максимум
            растёт на 5 до конца раунда.
          </SoulExchange>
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
