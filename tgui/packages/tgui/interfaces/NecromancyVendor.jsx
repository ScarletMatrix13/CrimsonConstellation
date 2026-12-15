import { Box, Button, Icon, Section, Stack } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

function Offering({ product, souls, purchase }) {
  const soldOut = product.stock === 0;
  const missing = product.special ? 'Не хватает особых душ.' : 'Не хватает душ.';
  const blocked = product.blocked || (souls < product.price ? missing : null);

  return (
    <Stack align="center" my={1}>
      <Stack.Item width="28px" textAlign="center">
        <Icon name={product.icon} size={1.5} color="#c6a5ea" />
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
              ? product.price + ' особая душа'
              : product.price === 1
                ? '1 душа'
                : product.price + ' души'}
        </Button>
      </Stack.Item>
    </Stack>
  );
}

export function NecromancyVendor() {
  const { act, data } = useBackend();
  const inventory = data.product_records ?? [];
  const souls = data.souls ?? 0;
  const specialSouls = data.special_souls ?? 0;
  const renderOffering = (product) => (
    <Offering
      key={product.ref}
      product={product}
      souls={product.special ? specialSouls : souls}
      purchase={(ref) => act('purchase', { ref })}
    />
  );

  return (
    <Window width={570} height={640} theme="blood_cult">
      <Window.Content scrollable>
        <Section
          title="Гримуар некроманта"
          buttons={
            <Box bold color="#d7bbf4">
              Обычных душ {souls} · Особых душ {specialSouls}
            </Box>
          }
        >
          <Box color="label">
            «Пепел к пеплу» даёт одну обычную душу. Сверхъестественные существа,
            включая гулей, дают ещё и особую. Тело и призрак делят одну награду.
          </Box>
        </Section>
        <Section
          title="Помощь орде"
          buttons={<Box color="label">Свободных мест {data.free_slots}</Box>}
        >
          <Box color="label">Можно использовать повторно</Box>
          {inventory
            .filter((item) => item.stock == null && !item.special)
            .map(renderOffering)}
        </Section>
        <Section title="За особые души">
          {inventory.filter((item) => item.special).map(renderOffering)}
        </Section>
        <Section title="Предметы">
          <Box color="label">По одному экземпляру на книгу</Box>
          {inventory.filter((item) => item.stock != null).map(renderOffering)}
        </Section>
      </Window.Content>
    </Window>
  );
}
