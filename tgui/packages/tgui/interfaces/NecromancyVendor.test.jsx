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
    expect(view.getByText('Свободных мест 3')).toBeDefined();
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

it('offers two undead slots per purchase and stops at the round limit', () => {
  const previous = store.get(gameDataAtom);
  const send = spyOn(actions, 'sendAct');
  try {
    const label = 'Обменять 3 смертные души на 2 места для нежити';
    store.set(gameDataAtom, { souls: 3, summon_slots_purchased: 29 });
    const view = render(<NecromancyVendor />);
    fireEvent.click(view.getByText(label));
    expect(send).toHaveBeenCalledWith('exchange_souls_for_summon_slot');
    store.set(gameDataAtom, { souls: 3, summon_slots_purchased: 30 });
    view.rerender(<NecromancyVendor />);
    fireEvent.click(view.getByText(label));
    expect(send).toHaveBeenCalledTimes(1);
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});

it('disables a wasteful exchange and enables healing when wounded', () => {
  const previous = store.get(gameDataAtom);
  const send = spyOn(actions, 'sendAct');
  try {
    const data = {
      special_souls: 2,
      nothing_to_restore: true,
      can_use_supernatural_soul: false,
    };
    store.set(gameDataAtom, data);
    const view = render(<NecromancyVendor />);
    fireEvent.click(view.getByText('Кровь полна, лечить нечего'));
    expect(send).not.toHaveBeenCalled();
    store.set(gameDataAtom, {
      ...data,
      nothing_to_restore: false,
      can_use_supernatural_soul: true,
    });
    view.rerender(<NecromancyVendor />);
    fireEvent.click(view.getByText('Использовать сверхъестественную душу'));
    expect(send).toHaveBeenCalledTimes(1);
    expect(send).toHaveBeenCalledWith('use_supernatural_soul');
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});
