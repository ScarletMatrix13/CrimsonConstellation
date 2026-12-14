import { Box, Button, Icon, Section, Stack } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

function Offering({ product, souls, purchase }) {
  const soldOut = product.stock === 0;
  const blocked =
    product.blocked || (souls < product.price ? 'Не хватает душ.' : null);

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
      <Stack.Item width="95px">
        <Button
          fluid
          textAlign="center"
          disabled={soldOut || !!blocked}
          onClick={() => purchase(product.ref)}
        >
          {soldOut
            ? 'Куплено'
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
  const renderOffering = (product) => (
    <Offering
      key={product.ref}
      product={product}
      souls={souls}
      purchase={(ref) => act('purchase', { ref })}
    />
  );

  return (
    <Window width={510} height={490} theme="blood_cult">
      <Window.Content scrollable>
        <Section
          title="Гримуар некроманта"
          buttons={
            <Box bold color="#d7bbf4">
              Собрано душ {souls}
            </Box>
          }
        >
          <Box color="label">
            Собирайте души силой «Пепел к пеплу».
          </Box>
        </Section>
        <Section
          title="Помощь орде"
          buttons={<Box color="label">Свободных мест {data.free_slots}</Box>}
        >
          <Box color="label">Можно использовать повторно</Box>
          {inventory.filter((item) => item.stock == null).map(renderOffering)}
        </Section>
        <Section title="Предметы">
          <Box color="label">По одному экземпляру на книгу</Box>
          {inventory.filter((item) => item.stock != null).map(renderOffering)}
        </Section>
      </Window.Content>
    </Window>
  );
}
