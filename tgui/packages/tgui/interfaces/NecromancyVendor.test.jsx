import { expect, it, spyOn } from 'bun:test';
import { fireEvent, render } from '@testing-library/react';
import * as actions from '../events/act';
import { gameDataAtom, store } from '../events/store';
import { NecromancyVendor } from './NecromancyVendor';

function enterAmount(control, amount) {
  fireEvent.mouseDown(control);
  fireEvent.mouseUp(document);
  const input = control.querySelector('input');
  fireEvent.change(input, { target: { value: String(amount) } });
  fireEvent.keyDown(input, { key: 'Enter' });
}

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
    expect(send).toHaveBeenCalledWith('convert_mortal_souls', { amount: 1, heal: true });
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
    enterAmount(control, 4.7);
    fireEvent.click(view.getByText('Обменять смертные души'));
    expect(send).toHaveBeenLastCalledWith('convert_mortal_souls', { amount: 4, heal: false });

    store.set(gameDataAtom, { ...data, max_soul_conversion: 2 });
    view.rerender(<NecromancyVendor />);
    expect(control.querySelector('.NumberInput__content').textContent).toBe('2');
    fireEvent.click(view.getByText('Обменять смертные души'));
    expect(send).toHaveBeenLastCalledWith('convert_mortal_souls', { amount: 2, heal: false });
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});

it('drops a stale drag when the available amount shrinks before mouseup', () => {
  const previous = store.get(gameDataAtom);
  try {
    const data = { souls: 8, max_soul_conversion: 8, can_convert_souls: true };
    store.set(gameDataAtom, data);
    const view = render(<NecromancyVendor />);
    const amount = () => view.container.querySelector('.NumberInput__content').textContent;
    fireEvent.mouseDown(view.container.querySelector('.NumberInput'), { screenY: 100 });
    fireEvent.mouseMove(document, { screenY: 94 });
    fireEvent.mouseMove(document, { screenY: 76 });
    expect(amount()).toBe('4');

    store.set(gameDataAtom, { ...data, souls: 1, max_soul_conversion: 1 });
    view.rerender(<NecromancyVendor />);
    fireEvent.mouseUp(document);
    expect(document.body.style.pointerEvents).not.toBe('none');
    expect(amount()).toBe('1');
    store.set(gameDataAtom, data);
    view.rerender(<NecromancyVendor />);
    expect(amount()).toBe('1');
  } finally {
    fireEvent.mouseUp(document);
    store.set(gameDataAtom, previous);
  }
});

it('keeps the two orders independent across edits, balance changes and healing', () => {
  const previous = store.get(gameDataAtom);
  const send = spyOn(actions, 'sendAct');
  try {
    const data = {
      souls: 8,
      special_souls: 3,
      max_soul_conversion: 8,
      max_special_soul_conversion: 3,
      can_convert_souls: true,
      can_use_supernatural_soul: true,
    };
    store.set(gameDataAtom, data);
    const view = render(<NecromancyVendor />);
    const update = (changes) => {
      store.set(gameDataAtom, { ...data, ...changes });
      view.rerender(<NecromancyVendor />);
    };
    const amounts = () =>
      Array.from(view.container.querySelectorAll('.NumberInput__content'), (el) => el.textContent);
    const [mortal, special] = view.container.querySelectorAll('.NumberInput');
    enterAmount(mortal, 6);
    enterAmount(special, 2);
    expect(amounts()).toEqual(['6', '2']);
    fireEvent.click(view.getByText('Обменять сверхъестественные души'));
    expect(send).toHaveBeenLastCalledWith('use_supernatural_soul', { amount: 2 });
    fireEvent.click(view.getByText('Макс. 8'));
    expect(amounts()).toEqual(['8', '2']);
    update({ special_souls: 0, max_special_soul_conversion: 0, can_use_supernatural_soul: false });
    expect(amounts()).toEqual(['8', '0']);
    fireEvent.click(view.getByText('Обменять сверхъестественные души'));
    expect(send).toHaveBeenCalledTimes(1);
    fireEvent.click(view.getByText('Обменять смертные души'));
    expect(send).toHaveBeenLastCalledWith('convert_mortal_souls', { amount: 8, heal: false });
    update({ souls: 0, max_soul_conversion: 0, can_convert_souls: false });
    expect(amounts()).toEqual(['0', '1']);
    fireEvent.click(view.getByText('Обменять смертные души'));
    expect(send).toHaveBeenCalledTimes(2);
    fireEvent.click(view.getByText('Макс. 3'));
    fireEvent.click(view.getByText('Обменять сверхъестественные души'));
    expect(send).toHaveBeenLastCalledWith('use_supernatural_soul', { amount: 3 });
    update({ max_special_soul_conversion: 2 });
    expect(amounts()).toEqual(['1', '2']);
    update({});
    expect(amounts()).toEqual(['1', '2']);
    fireEvent.click(view.getByText('Макс. 8'));
    update({
      mortal_souls_heal: true,
      max_soul_conversion: 2,
      max_special_soul_conversion: 0,
      can_use_supernatural_soul: false,
    });
    expect(amounts()).toEqual(['1', '0']);
    fireEvent.click(view.getByText('Макс. 2'));
    fireEvent.click(view.getByText('Исцелиться смертными душами'));
    expect(send).toHaveBeenLastCalledWith('convert_mortal_souls', { amount: 2, heal: true });
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});
