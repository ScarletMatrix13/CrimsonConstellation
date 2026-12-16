import { expect, it, spyOn } from 'bun:test';
import { fireEvent, render } from '@testing-library/react';
import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { NecromancyVendor } from './NecromancyVendor';

it('only sends an order for an available offering in this book', () => {
  const previous = store.get(gameDataAtom);
  const send = spyOn(actions, 'sendAct');
  try {
    store.set(gameDataAtom, {
      souls: 2,
      free_slots: 3,
      max_slots: 6,
      product_records: [
        { name: 'Зов', price: 1, ref: 'a', stock: null, icon: 'ghost' },
        {
          name: 'Лечение',
          price: 2,
          ref: 'b',
          stock: null,
          icon: 'heart',
          blocked: 'Рядом нет раненых слуг орды.',
        },
        { name: 'Ключи', price: 1, ref: 'c', stock: 0, icon: 'key' },
      ],
    });
    const view = render(<NecromancyVendor />);
    expect(view.getByText('Свободных мест 3/6')).toBeDefined();
    expect(view.getByText('Рядом нет раненых слуг орды.')).toBeDefined();
    fireEvent.click(view.getByText('Куплено'));
    fireEvent.click(view.getByText('2 смертных душ'));
    expect(send).not.toHaveBeenCalled();
    fireEvent.click(view.getByText('1 смертная душа'));
    expect(send).toHaveBeenCalledWith('purchase', { ref: 'a' });
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});

it('uses only the special balance for supernatural offerings', () => {
  const previous = store.get(gameDataAtom);
  const send = spyOn(actions, 'sendAct');
  try {
    const inventory = [
      { name: 'Зов', price: 1, ref: 'a', stock: null, icon: 'ghost' },
      {
        name: 'Костяной покров',
        price: 1,
        special: true,
        ref: 'b',
        stock: null,
        icon: 'shield',
      },
    ];
    store.set(gameDataAtom, {
      souls: 5,
      special_souls: 0,
      product_records: inventory,
    });
    const view = render(<NecromancyVendor />);
    expect(view.container.textContent).toContain('Только Гару, Сородичи и Кораксы');
    expect(view.getByText('Не хватает сверхъестественных душ.')).toBeDefined();
    fireEvent.click(view.getByText('1 Сверх. Душа'));
    expect(send).not.toHaveBeenCalled();
    store.set(gameDataAtom, {
      souls: 0,
      special_souls: 2,
      product_records: inventory,
    });
    view.rerender(<NecromancyVendor />);
    expect(view.container.textContent).toContain('Смертных душ 0 · Сверхъестественных душ 2');
    fireEvent.click(view.getByText('1 смертная душа'));
    expect(send).not.toHaveBeenCalled();
    fireEvent.click(view.getByText('1 Сверх. Душа'));
    expect(send).toHaveBeenCalledTimes(1);
    expect(send).toHaveBeenCalledWith('purchase', { ref: 'b' });
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});

it('shows free slots and current capacity while retaining the exchange action', () => {
  const previous = store.get(gameDataAtom);
  const send = spyOn(actions, 'sendAct');
  try {
    const label = 'Обменять 3 смертные души на 2 места для нежити';
    store.set(gameDataAtom, {
      souls: 3,
      free_slots: 12,
      max_slots: 12,
      summon_slots_purchased: 0,
    });
    const view = render(<NecromancyVendor />);
    expect(view.getByText('Свободных мест 12/12')).toBeDefined();
    expect(view.queryByText(/Обменов на места/)).toBeNull();
    expect(view.queryByText('Можно использовать повторно')).toBeNull();
    fireEvent.click(view.getByText(label));
    expect(send).toHaveBeenCalledWith('exchange_souls_for_summon_slot');
    store.set(gameDataAtom, {
      souls: 3,
      free_slots: 14,
      max_slots: 14,
      summon_slots_purchased: 1,
    });
    view.rerender(<NecromancyVendor />);
    expect(view.getByText('Свободных мест 14/14')).toBeDefined();
    store.set(gameDataAtom, {
      souls: 3,
      free_slots: 12,
      max_slots: 14,
      summon_slots_purchased: 1,
    });
    view.rerender(<NecromancyVendor />);
    expect(view.getByText('Свободных мест 12/14')).toBeDefined();
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});

it('puts blood in the section heading and enables mortal healing only when possible', () => {
  const previous = store.get(gameDataAtom);
  const send = spyOn(actions, 'sendAct');
  try {
    const data = {
      souls: 3,
      special_souls: 2,
      blood_display: 'Кровь: 10 / 10',
      mortal_souls_heal: true,
      max_soul_conversion: 0,
      can_convert_souls: false,
      nothing_to_restore: true,
      can_use_supernatural_soul: false,
    };
    store.set(gameDataAtom, data);
    const view = render(<NecromancyVendor />);
    expect(view.getByText('Кровь: 10 / 10').closest('.Section__buttons')).not.toBeNull();
    const mortalButton = view.getByText('Исцелиться смертными душами');
    expect(mortalButton.closest('.Button').className).toContain('Button--color--label');
    expect(
      view.getByText('Кровь не требует восстановления').closest('.Button').className,
    ).toContain('Button--color--label');
    fireEvent.click(mortalButton);
    fireEvent.click(view.getByText('Кровь не требует восстановления'));
    expect(send).not.toHaveBeenCalled();
    store.set(gameDataAtom, {
      ...data,
      max_soul_conversion: 2,
      can_convert_souls: true,
    });
    view.rerender(<NecromancyVendor />);
    fireEvent.click(view.getByText('Исцелиться смертными душами'));
    expect(send).toHaveBeenCalledTimes(1);
    expect(send).toHaveBeenCalledWith('convert_mortal_souls', { amount: 1 });
    fireEvent.click(view.getByText('Кровь не требует восстановления'));
    expect(send).toHaveBeenCalledTimes(1);
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});

it('keeps the displayed soul amount within the current restoration limit', () => {
  const previous = store.get(gameDataAtom);
  const send = spyOn(actions, 'sendAct');
  try {
    const data = {
      souls: 5,
      max_soul_conversion: 5,
      can_convert_souls: true,
    };
    store.set(gameDataAtom, data);
    const view = render(<NecromancyVendor />);
    const control = view.container.querySelector('.NumberInput');
    fireEvent.mouseDown(control);
    fireEvent.mouseUp(document);
    const input = control.querySelector('input');
    fireEvent.change(input, { target: { value: '4.7' } });
    fireEvent.keyDown(input, { key: 'Enter' });
    fireEvent.click(view.getByText('Обменять смертные души'));
    expect(send).toHaveBeenLastCalledWith('convert_mortal_souls', { amount: 4 });

    store.set(gameDataAtom, { ...data, max_soul_conversion: 2 });
    view.rerender(<NecromancyVendor />);
    expect(control.querySelector('.NumberInput__content').textContent).toBe('2');
    fireEvent.click(view.getByText('Обменять смертные души'));
    expect(send).toHaveBeenLastCalledWith('convert_mortal_souls', { amount: 2 });
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});
