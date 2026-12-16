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

it('shows ghoul caps without Kindred age or generation controls', () => {
  const previous = store.get(gameDataAtom);
  try {
    store.set(gameDataAtom, {
      character_name: 'Ghoul Test',
      splat_name: 'Ghoul',
      selected_slot: 1,
      generation: null,
      immortal_age: null,
      max_immortal_age: null,
      generation_info: {
        title: 'Гуль',
        discipline_cap: 1,
        discipline_count_cap: 3,
      },
      discipline_validation: { total: 2, additional_rare: 0, valid: true },
    });
    const view = render(<AdminPreferenceEditor />);
    expect(view.container.textContent).toContain('Гуль');
    expect(view.container.textContent).toContain('Discipline level cap: 1');
    expect(view.container.textContent).toContain('2 / 3');
    expect(view.container.textContent).not.toContain('Generation');
    expect(view.container.textContent).not.toContain('Immortal Age');
    expect(view.container.textContent).not.toContain('blood pool');
  } finally {
    store.set(gameDataAtom, previous);
  }
});
