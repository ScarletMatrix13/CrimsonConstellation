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

it.each([15, 16])('lets generation %i improve stored lessons at capacity', (generation) => {
  const cap = generation === 15 ? 3 : 2;
  const send = spyOn(actions, 'sendAct');
  const view = showSheet({
    generation_info: { generation, thin_blood: true },
    generation_discipline_cap: cap,
    generation_discipline_count_cap: cap,
    known_discipline_count: cap,
    active_discipline_count: cap,
    active_disciplines: { thaumaturgy: true, fortitude: true },
    learned_disciplines: { thaumaturgy: cap - 1, fortitude: 1 },
    discipline_points_spent: 1,
  });
  try {
    expect(view.queryByText('Величие')).toBeNull();
    expect(view.queryByLabelText(`Тауматургия, уровень ${cap + 1}`)).toBeNull();
    fireEvent.click(view.getByLabelText('Тауматургия, уровень 1'));
    expect(send).not.toHaveBeenCalled();
    fireEvent.click(view.getByLabelText(`Тауматургия, уровень ${cap}`));
    expect(send).toHaveBeenCalledWith('set_discipline_level', {
      discipline: 'thaumaturgy',
      level: cap,
    });
    store.set(gameDataAtom, {
      ...store.get(gameDataAtom),
      discipline_levels: { thaumaturgy: cap },
      discipline_points_spent: 2,
    });
    view.rerender(<TestPage />);
    fireEvent.click(view.getByLabelText('Стойкость, уровень 2'));
    expect(send).toHaveBeenCalledTimes(1);
    fireEvent.click(view.getByLabelText(`Тауматургия, уровень ${cap - 1}`));
    expect(send).toHaveBeenLastCalledWith('set_discipline_level', {
      discipline: 'thaumaturgy',
      level: 0,
    });
  } finally {
    send.mockRestore();
  }
});

it.each([15, 16])('lets generation %i remove and reassign every admin dot', (generation) => {
  const cap = generation === 15 ? 3 : 2;
  const send = spyOn(actions, 'sendAct');
  const view = showSheet({
    generation_info: { generation, thin_blood: true },
    generation_discipline_cap: cap,
    generation_discipline_count_cap: cap,
    known_discipline_count: cap,
    active_disciplines: { thaumaturgy: true, fortitude: true },
    learned_disciplines: { thaumaturgy: 0, fortitude: 1 },
    discipline_levels: { thaumaturgy: 2 },
    discipline_points_spent: 2,
  });
  const clickDot = (position: number, expected: number) => {
    fireEvent.click(view.getByLabelText(`Тауматургия, уровень ${position}`));
    expect(send).toHaveBeenLastCalledWith('set_discipline_level', {
      discipline: 'thaumaturgy',
      level: expected,
    });
  };
  try {
    fireEvent.click(view.getByLabelText('Стойкость, уровень 1'));
    expect(send).not.toHaveBeenCalled();
    clickDot(2, 1);
    store.set(gameDataAtom, {
      ...store.get(gameDataAtom),
      discipline_levels: { thaumaturgy: 1 },
      discipline_points_spent: 1,
    });
    view.rerender(<TestPage />);
    clickDot(1, 0);
    store.set(gameDataAtom, {
      ...store.get(gameDataAtom),
      active_disciplines: { fortitude: true },
      discipline_levels: {},
      discipline_points_spent: 0,
    });
    view.rerender(<TestPage />);
    expect(view.container.textContent).toContain(`В хранилище ${cap} / ${cap}`);
    clickDot(1, 1);
    expect(send).toHaveBeenCalledTimes(3);
  } finally {
    send.mockRestore();
  }
});

it('allows a ghoul to spend the third dot after a splat change', () => {
  const send = spyOn(actions, 'sendAct');
  const view = showSheet({
    character_preferences: { misc: { splats: 'splat_ghoul' } },
    generation_info: { generation: 15, thin_blood: true },
    generation_discipline_cap: 1,
    clan_disciplines: ['presence', 'fortitude', 'thaumaturgy'],
    discipline_points_available: 3,
    discipline_points_spent: 2,
    active_disciplines: { presence: true, fortitude: true },
    discipline_levels: { presence: 1, fortitude: 1 },
    known_discipline_count: 2,
  });
  try {
    expect(view.container.textContent).toContain('В хранилище 2 / 3');
    fireEvent.click(view.getByLabelText('Тауматургия, уровень 1'));
    expect(send).toHaveBeenCalledWith('set_discipline_level', {
      discipline: 'thaumaturgy',
      level: 1,
    });
  } finally {
    send.mockRestore();
  }
});

it('allows Trusted to allocate beyond the generation and point limits', () => {
  const send = spyOn(actions, 'sendAct');
  const view = showSheet({
    is_trusted: true,
    active_disciplines: { presence: true },
    discipline_levels: { presence: 2 },
    learned_disciplines: { thaumaturgy: 1 },
    discipline_points_spent: 2,
    known_discipline_count: 4,
    active_discipline_count: 3,
  });
  try {
    expect(view.container.textContent).toContain('В хранилище 4 / ∞');
    expect(view.container.textContent).toContain('Выбрано 3 / ∞');
    expect(view.queryByLabelText('Стойкость, уровень 6')).toBeNull();
    fireEvent.click(view.getByLabelText('Величие, уровень 6'));
    expect(send).toHaveBeenCalledWith('set_discipline_level', {
      discipline: 'presence',
      level: 6,
    });
    fireEvent.click(view.getByLabelText('Включить Тауматургия'));
    expect(send).toHaveBeenCalledWith('set_discipline_active', {
      discipline: 'thaumaturgy',
      active: 1,
    });
  } finally {
    send.mockRestore();
  }
});
