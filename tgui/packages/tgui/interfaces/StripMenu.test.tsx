import { expect, it } from 'bun:test';
import { render } from '@testing-library/react';
import { gameDataAtom, store } from '../events/store';
import { StripMenu } from './StripMenu';

it('stacks the Colt slide and magazine in one slot and updates them on unload', () => {
  const previousData = store.get(gameDataAtom);
  const previousIcons = Byond.iconRefMap;
  const updateInventory = (overlays: string[]) => {
    store.set(gameDataAtom, {
      name: 'Test',
      items: {
        right_hand: {
          name: 'Colt 1911',
          icon: 'weapons.dmi',
          icon_state: 'm1911',
          icon_overlays: overlays,
        },
        left_hand: {
          name: 'Dollars',
          icon: 'items.dmi',
          icon_state: 'money3',
        },
      },
    });
  };

  try {
    Byond.iconRefMap = {
      'weapons.dmi': 'weapons.png',
      'items.dmi': 'items.png',
    };
    updateInventory(['m1911_bolt', 'm1911_mag']);
    const view = render(<StripMenu />);
    const images = () => [...view.container.querySelectorAll('img')];
    const states = () =>
      images().map((img) =>
        new URL(img.src, 'http://localhost').searchParams.get('state'),
      );

    expect(states()).toEqual(['m1911', 'm1911_bolt', 'm1911_mag', 'money3']);
    const [frame, slide, magazine, money] = images();
    const layers = frame.parentElement;
    expect(layers?.style.display).toBe('inline-grid');
    expect(parseFloat(money.style.width)).toBeGreaterThan(0);
    expect(money.style.width).toBe(money.style.height);
    for (const part of [frame, slide, magazine]) {
      expect(part.parentElement).toBe(layers);
      expect(part.style.gridArea).toBe('1 / 1');
      expect(part.style.width).toBe(money.style.width);
      expect(part.style.height).toBe(money.style.height);
    }
    expect(money.parentElement).not.toBe(layers);
    expect(money.parentElement?.style.display).not.toBe('inline-grid');

    updateInventory(['m1911_bolt_locked']);
    view.rerender(<StripMenu />);
    expect(states()).toEqual(['m1911', 'm1911_bolt_locked', 'money3']);
  } finally {
    Byond.iconRefMap = previousIcons;
    store.set(gameDataAtom, previousData);
  }
});
