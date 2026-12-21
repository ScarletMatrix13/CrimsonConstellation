import { describe, expect, it } from 'bun:test';

import {
  applySpeechFilter,
  compileSpeechFilterView,
  parseSpeechFilterConfig,
  type SpeechFilterLists,
} from './speechFilter';

const CONFIG = {
  streamer: {
    roots: ['кракоз', 'quib', 'зорб', 'flarn'],
    exceptions: ['кракозяб', 'зорбит'],
  },
  mat: { roots: ['бряк', 'snek'], exceptions: ['бряканье'] },
  symbols: ['◆', '※※', 'б◆'],
};

const lists = parseSpeechFilterConfig(JSON.stringify(CONFIG))!;
const hidden = (text: string) => '█'.repeat(Array.from(text).length);

function run(text: string, names: (keyof SpeechFilterLists)[]) {
  const picked: SpeechFilterLists = {};
  for (const name of names) {
    (picked as Record<string, unknown>)[name] = lists[name];
  }
  return applySpeechFilter(text, picked);
}

describe('parseSpeechFilterConfig', () => {
  it('rejects broken JSON and anything but an object', () => {
    for (const json of ['{not json', '[1, 2]', '["streamer"]', '"text"']) {
      expect(parseSpeechFilterConfig(json)).toBeNull();
    }
  });

  it('compiles empty roots to null and ignores unknown keys', () => {
    const parsed = parseSpeechFilterConfig(
      '\n{"streamer": {"roots": [], "exceptions": []}, "other": {"roots": ["зорб"]}}',
    );
    expect(parsed).toEqual({ streamer: null, mat: null, symbols: [] });
  });

  it('collapses roots, keeps exceptions as written, drops junk', () => {
    const parsed = parseSpeechFilterConfig(
      ' {"mat": {"roots": ["Бряк!", 5, "бряк", "ББРЯЯК"], "exceptions": "x"}, "symbols": ["", "◆", "◆", 3]}',
    );
    expect(parsed?.mat).toEqual({ roots: ['бряк'], exceptions: [] });
    expect(parsed?.symbols).toEqual(['◆']);
  });
});

describe('applySpeechFilter', () => {
  const cases: [string, (keyof SpeechFilterLists)[], string, string[]][] = [
    ['зорб', ['streamer'], hidden('зорб'), ['streamer']],
    ['зорбит', ['streamer'], 'зорбит', []],
    ['зорб', ['mat'], 'зорб', []],
    ['кракоз', ['streamer'], hidden('кракоз'), ['streamer']],
    ['кракозяб', ['streamer'], 'кракозяб', []],
    ['КРАКОООЗ', ['streamer'], hidden('КРАКОООЗ'), ['streamer']],
    ['бряк', ['streamer'], 'бряк', []],
    ['бряк', ['streamer', 'mat'], hidden('бряк'), ['mat']],
    ['бряканье', ['mat'], 'бряканье', []],
    [
      'зорб бряк',
      ['streamer', 'mat'],
      `${hidden('зорб')} ${hidden('бряк')}`,
      ['streamer', 'mat'],
    ],
    ['з о р б', ['streamer'], hidden('з о р б'), ['streamer']],
    ['з.о.р.б.', ['streamer'], `${hidden('з.о.р.б')}.`, ['streamer']],
    ['зoрб', ['streamer'], hidden('зoрб'), ['streamer']],
    ['pjh,', ['streamer'], hidden('pjh,'), ['streamer']],
    ['PJH<', ['streamer'], hidden('PJH<'), ['streamer']],
    ['pjh,bn', ['streamer'], 'pjh,bn', []],
    ['rhfrjp', ['streamer'], hidden('rhfrjp'), ['streamer']],
    ['адфкт', ['streamer'], hidden('адфкт'), ['streamer']],
    ['ЫТУЛ!', ['mat'], `${hidden('ЫТУЛ')}!`, ['mat']],
    ['hello,pjh,', ['streamer'], hidden('hello,pjh,'), ['streamer']],
    ['pj', ['streamer'], 'pj', []],
    ['зорбpjh,', ['streamer'], hidden('зорбpjh,'), ['streamer']],
    ['◆ ok ◆', ['symbols'], '█ ok █', ['symbols']],
    ['※※※', ['symbols'], '██※', ['symbols']],
    [
      'зорб◆',
      ['streamer', 'symbols'],
      hidden('зорб◆'),
      ['streamer', 'symbols'],
    ],
    ['просто текст', ['streamer', 'mat', 'symbols'], 'просто текст', []],
    ['', ['streamer', 'mat', 'symbols'], '', []],
  ];

  for (const [text, names, expected, hitNames] of cases) {
    it(`${JSON.stringify(text)} with ${names.join(', ')}`, () => {
      const result = run(text, names);
      expect(result.text).toBe(expected);
      expect(result.hits).toEqual({
        streamer: hitNames.includes('streamer'),
        mat: hitNames.includes('mat'),
        symbols: hitNames.includes('symbols'),
      });
    });
  }

  it('counts characters, not UTF-16 units, when blacking out', () => {
    const astral = parseSpeechFilterConfig('{"symbols": ["𝔷𝔷"]}')!;
    expect(applySpeechFilter('a 𝔷𝔷 b', astral).text).toBe('a ██ b');
  });
});

describe('compileSpeechFilterView', () => {
  it('is null when there is nothing to hide', () => {
    expect(compileSpeechFilterView(null)).toBeNull();
    expect(compileSpeechFilterView({ symbols: [] })).toBeNull();
  });

  it('takes the lists as the server sends them', () => {
    const view = compileSpeechFilterView({
      streamer: lists.streamer,
      symbols: lists.symbols,
    })!;
    expect(applySpeechFilter('зорб ◆ бряк', view).text).toBe(
      `${hidden('зорб')} █ бряк`,
    );
  });
});
