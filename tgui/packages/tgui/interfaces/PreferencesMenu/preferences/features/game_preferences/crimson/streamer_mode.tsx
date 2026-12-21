import { CheckboxInput, type FeatureToggle } from '../../base';

export const streamer_mode: FeatureToggle = {
  name: 'Режим стримера',
  category: 'Геймплей',
  description:
    'Запрещённые слова и символы ненависти скрываются только у вас на экране, а фразы с ними вам не озвучиваются. Остальные игроки видят текст как обычно.',
  component: CheckboxInput,
};

export const hide_mat: FeatureToggle = {
  name: 'Скрывать мат',
  category: 'Геймплей',
  description:
    'Мат скрывается только у вас на экране, а фразы с ним вам не озвучиваются. Остальные игроки видят текст как обычно.',
  component: CheckboxInput,
};
