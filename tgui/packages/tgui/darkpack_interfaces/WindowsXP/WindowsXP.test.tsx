import { afterEach, beforeEach, expect, it, spyOn } from 'bun:test';
import { fireEvent, render } from '@testing-library/react';
import * as actions from 'tgui/events/act';
import { gameDataAtom, gameStaticDataAtom, store } from 'tgui/events/store';
import { WindowsXP } from './index';
import { PcLibrary } from './PcLibrary';
import { PcNetworkAutomation } from './PcNetworkAutomation';
import { PcNightcrawlerEditor } from './PcNightcrawlerEditor';
import { PcPermissions } from './PcPermissions';

let previousData: Record<string, unknown>;

let previousStaticData: Record<string, unknown>;

beforeEach(() => {
  previousStaticData = store.get(gameStaticDataAtom);
  store.set(gameStaticDataAtom, {});
  previousData = store.get(gameDataAtom);
});

afterEach(() => {
  store.set(gameDataAtom, previousData);
  store.set(gameStaticDataAtom, previousStaticData);
});

it('searches Russian program names and opens the original DM path', () => {
  const id = '/datum/pc_program/notepad';
  store.set(gameStaticDataAtom, {
    programs: [
      { id: '/datum/pc_program/bank', name: 'Банк' },
      { id, name: 'Блокнот' },
    ],
  });
  const send = spyOn(actions, 'sendAct');
  try {
    const view = render(<WindowsXP />);
    fireEvent.click(view.getByText('Пуск'));
    const search = view.getByPlaceholderText('Найти программу…');
    fireEvent.change(search, { target: { value: 'бЛоК' } });
    fireEvent.keyDown(search, { key: 'Enter' });
    expect(send).toHaveBeenCalledWith('open_program', { id });
  } finally {
    send.mockRestore();
  }
});

it('keeps the XP catalog across live updates and refreshes it after installation', () => {
  const id = '/datum/pc_program/notepad';
  const notepad = { id, name: 'Блокнот', tgui_id: 'PcNotepad' };
  const floppyApp = { id: '/datum/pc_program/paint', name: 'Рисование' };
  store.set(gameStaticDataAtom, { programs: [notepad] });
  store.set(gameDataAtom, { program_data: {} });
  const view = render(<WindowsXP />);
  expect(view.getByText('Блокнот')).toBeDefined();
  expect(view.queryByPlaceholderText('Введите текст…')).toBeNull();

  store.set(gameDataAtom, { program_data: { [id]: [] } });
  view.rerender(<WindowsXP />);
  expect(view.getByPlaceholderText('Введите текст…')).toBeDefined();
  store.set(gameDataAtom, { program_data: { [id]: { text: 'Письмо' } } });
  view.rerender(<WindowsXP />);
  expect(view.getByDisplayValue('Письмо')).toBeDefined();

  store.set(gameStaticDataAtom, { programs: [notepad, floppyApp] });
  view.rerender(<WindowsXP />);
  expect(view.getByText('Рисование')).toBeDefined();
  expect(view.getByDisplayValue('Письмо')).toBeDefined();
  store.set(gameDataAtom, { program_data: [] });
  view.rerender(<WindowsXP />);
  expect(view.queryByPlaceholderText('Введите текст…')).toBeNull();
  expect(view.getByText('Блокнот')).toBeDefined();
});

it('shows Russian role names without sending translated access keys', () => {
  store.set(gameDataAtom, {
    program_data: {
      permissions: {
        current_role: 'Master',
        role_hierarchy: ['Master', 'Admin', 'User', 'Guest'],
        is_master_unlocked: true,
        users: [{ name: 'tester', role: 'Guest' }],
      },
    },
  });
  const send = spyOn(actions, 'sendAct');
  try {
    const view = render(<PcPermissions programId="permissions" />);
    fireEvent.click(view.getByText('Пользователь'));
    expect(send).toHaveBeenCalledWith('set_role', {
      program: 'permissions',
      target: 'tester',
      role: 'User',
    });
  } finally {
    send.mockRestore();
  }
});

it('shows Russian rule labels while saving the original trigger and step types', () => {
  store.set(gameDataAtom, { program_data: { rules: { can_create: true } } });
  const send = spyOn(actions, 'sendAct');
  try {
    const view = render(<PcNetworkAutomation programId="rules" />);
    expect(view.getByText('Событие устройства')).toBeDefined();
    fireEvent.click(view.getByText('Добавить шаг'));
    expect(view.getByText('Выполнить действие')).toBeDefined();
    fireEvent.click(view.getByText('Сохранить и включить'));
    expect(send).toHaveBeenCalledWith('save_rule', {
      program: 'rules',
      rule: expect.any(String),
    });
    const saved = JSON.parse(String(send.mock.calls.at(-1)?.[1]?.rule));
    expect(saved.trigger.type).toBe('device');
    expect(saved.steps[0].type).toBe('action');
  } finally {
    send.mockRestore();
  }
});

it('keeps the original category when searching the library in Russian', () => {
  store.set(gameDataAtom, {
    program_data: {
      library: {
        can_connect: true,
        category: 'Fiction',
        search_categories: ['Any', 'Fiction'],
      },
    },
  });
  const send = spyOn(actions, 'sendAct');
  try {
    const view = render(<PcLibrary programId="library" />);
    expect(view.getByText('Художественная литература')).toBeDefined();
    fireEvent.click(view.getByText('Поиск'));
    expect(send).toHaveBeenCalledWith(
      'search',
      expect.objectContaining({ category: 'Fiction' }),
    );
  } finally {
    send.mockRestore();
  }
});

it.each([
  ['Ready', 'Готов', true],
  [
    'No printer with enough paper',
    'Нет принтера с нужным запасом бумаги',
    false,
  ],
] as const)('uses the DM printer status %s for the print button', (status, label, ready) => {
  store.set(gameDataAtom, {
    program_data: {
      editor: { can_edit: true, printer_status: status, print_sheets: 5 },
    },
  });
  const send = spyOn(actions, 'sendAct');
  try {
    const view = render(<PcNightcrawlerEditor programId="editor" />);
    expect(view.container.textContent).toContain(label);
    fireEvent.click(view.getByText('Печать свежего выпуска'));
    if (ready) {
      expect(send).toHaveBeenCalledWith('print', { program: 'editor' });
    } else {
      expect(send).not.toHaveBeenCalled();
    }
  } finally {
    send.mockRestore();
  }
});
