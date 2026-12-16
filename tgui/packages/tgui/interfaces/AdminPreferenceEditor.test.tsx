import { expect, it } from 'bun:test';
import { render } from '@testing-library/react';
import { gameDataAtom, store } from '../events/store';
import { AdminPreferenceEditor } from './AdminPreferenceEditor';

it('shows the effective discipline limit when Trusted changes', () => {
  const previous = store.get(gameDataAtom);
  const sheet = {
    character_name: 'Test',
    selected_slot: 1,
    generation: null,
    is_trusted: true,
    generation_info: { discipline_cap: 10, discipline_count_cap: 10 },
    discipline_validation: { total: 12, additional_rare: 8, valid: true },
  };
  try {
    store.set(gameDataAtom, sheet);
    const view = render(<AdminPreferenceEditor />);
    expect(view.getByText('12 / ∞')).toBeDefined();
    store.set(gameDataAtom, {
      ...sheet,
      is_trusted: false,
      discipline_validation: { total: 10, additional_rare: 2, valid: true },
    });
    view.rerender(<AdminPreferenceEditor />);
    expect(view.getByText('10 / 10')).toBeDefined();
  } finally {
    store.set(gameDataAtom, previous);
  }
});
