import { afterEach, beforeEach, expect, it, spyOn } from 'bun:test';
import { fireEvent, render } from '@testing-library/react';
import * as actions from 'tgui/events/act';
import { gameDataAtom, store } from 'tgui/events/store';
import type { ServerData } from '../types';
import { ServerPrefs, useServerPrefs } from '../useServerPrefs';
import { DisciplinesPage } from './DisciplinesPage';

const disciplines: ServerData['disciplines'] = {
  presence: { name: 'Величие', max_level: 6, desc: '', rarity: 'common' },
  fortitude: { name: 'Стойкость', max_level: 5, desc: '', rarity: 'common' },
  thaumaturgy: { name: 'Тауматургия', max_level: 5, desc: '', rarity: 'rare' },
};

function TestPage() {
  const defaults = useServerPrefs()!;
  return (
    <ServerPrefs.Provider value={{ ...defaults, disciplines }}>
      <DisciplinesPage />
    </ServerPrefs.Provider>
  );
}

const character = {
  character_preferences: { misc: { splats: 'splat_kindred' } },
  clan_disciplines: ['presence', 'fortitude'],
  generation_discipline_cap: 3,
  generation_discipline_count_cap: 3,
  discipline_points_available: 2,
};

let previousData: Record<string, unknown>;
beforeEach(() => {
  previousData = store.get(gameDataAtom);
});

function showSheet(data: Record<string, unknown>) {
  store.set(gameDataAtom, { ...character, ...data });
  return render(<TestPage />);
}

afterEach(() => {
  store.set(gameDataAtom, previousData);
});

it('returns starting dots to the editor and distinguishes inactive lessons', () => {
  const send = spyOn(actions, 'sendAct');
  const view = showSheet({
    active_disciplines: { presence: true, fortitude: true },
    discipline_levels: { presence: 1, fortitude: 1 },
    learned_disciplines: { thaumaturgy: 1 },
    discipline_points_spent: 2,
    known_discipline_count: 3,
  });
  try {
    expect(view.container.textContent).toContain('Выбрано 2 / 3');
    expect(view.container.textContent).toContain('В хранилище 3 / 3');
    expect(view.queryByLabelText('Величие, уровень 4')).toBeNull();
    fireEvent.click(view.getByLabelText('Величие, уровень 2'));
    expect(send).not.toHaveBeenCalled();
    fireEvent.click(view.getByLabelText('Отключить Стойкость'));
    expect(send).toHaveBeenCalledWith('set_discipline_active', {
      discipline: 'fortitude',
      active: 0,
    });
    store.set(gameDataAtom, {
      ...store.get(gameDataAtom),
      active_disciplines: { presence: true },
      discipline_levels: { presence: 1, fortitude: 0 },
      discipline_points_spent: 1,
      known_discipline_count: 2,
    });
    view.rerender(<TestPage />);
    expect(view.getAllByText('Изучена, неактивна')).toHaveLength(1);
    expect(view.getByText('Доступна для выбора')).toBeDefined();
    fireEvent.click(view.getByLabelText('Величие, уровень 2'));
    expect(send).toHaveBeenCalledWith('set_discipline_level', {
      discipline: 'presence',
      level: 2,
    });
  } finally {
    send.mockRestore();
  }
});

it('uses the lower of the discipline and generation limits', () => {
  const view = showSheet({
    generation_discipline_cap: 6,
    generation_discipline_count_cap: 6,
  });
  expect(view.getByLabelText('Величие, уровень 6')).toBeDefined();
  expect(view.queryByLabelText('Стойкость, уровень 6')).toBeNull();
});

it('shows both limits even before the first lesson at generation 16', () => {
  const view = showSheet({
    clan_disciplines: [],
    generation_discipline_cap: 2,
    generation_discipline_count_cap: 2,
  });
  expect(view.container.textContent).toContain('Выбрано 0 / 2');
  expect(view.container.textContent).toContain('В хранилище 0 / 2');
  expect(view.container.textContent).toContain('изучить в раунде');
});
