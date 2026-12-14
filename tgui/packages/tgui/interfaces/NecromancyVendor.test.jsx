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
    fireEvent.click(view.getByText('2 души'));
    expect(send).not.toHaveBeenCalled();
    fireEvent.click(view.getByText('1 душа'));
    expect(send).toHaveBeenCalledWith('purchase', { ref: 'a' });
  } finally {
    send.mockRestore();
    store.set(gameDataAtom, previous);
  }
});
