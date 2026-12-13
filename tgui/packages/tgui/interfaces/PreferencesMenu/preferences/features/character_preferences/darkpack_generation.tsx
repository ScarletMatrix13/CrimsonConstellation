// THIS IS A DARKPACK UI FILE
import { useBackend } from 'tgui/backend';
import { Box, NumberInput, Stack } from 'tgui-core/components';
import type { PreferencesMenuData } from '../../../types';
import type {
  FeatureNumeric,
  FeatureNumericData,
  FeatureValueProps,
} from '../base';

function GenerationInput(
  props: FeatureValueProps<number, number, FeatureNumericData>,
) {
  const { handleSetValue, value } = props;
  const { data } = useBackend<PreferencesMenuData>();
  const minGeneration = // CORVAX EDIT
    data.player_min_generation ??
    (data.is_trusted
      ? data.max_trusted_generation
      : data.max_public_generation);

  return (
    <Stack vertical>
      <Stack.Item>
        <NumberInput
          onChange={(v) => handleSetValue(v)}
          minValue={minGeneration}
          maxValue={data.highest_generation_limit}
          step={1}
          value={value}
          disabled={!!data.generation_locked} // CORVAX EDIT
        />
      </Stack.Item>
      {data.generation_info && (
        <Stack.Item>
          <Box color="label" fontSize="0.85em">
            <b>{data.generation_info.title}</b>:{' '}
            {data.generation_info.description}
            <br />
            Дисциплина: до {data.generation_info.discipline_cap}; разных
            Дисциплин: до {data.generation_info.discipline_count_cap}; кровь:{' '}
            {data.generation_info.blood_pool}.
          </Box>
        </Stack.Item>
      )}
    </Stack>
  );
}

export const generation: FeatureNumeric = {
  name: 'Поколение',
  description:
    'Поколение этого Сородича. Чем больше вы играете тем ниже вы можете его выставить.',
  component: GenerationInput,
};
