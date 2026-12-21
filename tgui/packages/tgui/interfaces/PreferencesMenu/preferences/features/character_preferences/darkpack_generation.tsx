// THIS IS A DARKPACK UI FILE
import { useBackend } from 'tgui/backend';
import { NumberInput } from 'tgui-core/components';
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

  const minGeneration = data.player_min_generation ?? // CORVAX EDIT
    (data.is_trusted ? data.max_trusted_generation : data.max_public_generation);

  const safeMinValue = Math.min(minGeneration, value); // CORVAX EDIT

  return (
    <NumberInput
      onChange={(v) => handleSetValue(v)}
      minValue={safeMinValue} // CORVAX EDIT
      maxValue={data.highest_generation_limit}
      step={1}
      value={value}
      disabled={!!data.generation_locked} // CORVAX EDIT
    />
  );
}

export const generation: FeatureNumeric = {
  name: 'Поколение',
  description:
    'Поколение этого Сородича. Чем больше вы играете тем ниже вы можете его выставить.',
  component: GenerationInput,
};
