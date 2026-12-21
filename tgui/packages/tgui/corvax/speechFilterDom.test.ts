import { afterEach, describe, expect, it } from 'bun:test';

import {
  filterTextNodes,
  observeTextNodes,
  setWindowSpeechFilter,
} from './speechFilterDom';

const VIEW = {
  streamer: { roots: ['зорб'], exceptions: [] },
  symbols: ['◆'],
};

afterEach(() => {
  setWindowSpeechFilter(null);
  document.body.innerHTML = '';
});

describe('filterTextNodes', () => {
  it('changes text nodes and leaves markup and attributes alone', () => {
    const root = document.createElement('div');
    root.innerHTML =
      '<span class="зорб" title="зорб">ну зорб</span> и <b>◆</b><textarea>зорб</textarea>';
    filterTextNodes(root, VIEW);
    expect(root.innerHTML).toBe(
      '<span class="зорб" title="зорб">ну ████</span> и <b>█</b><textarea>зорб</textarea>',
    );
  });
});

describe('observeTextNodes', () => {
  it('filters added nodes and changed text', async () => {
    const root = document.createElement('div');
    document.body.appendChild(root);
    const observer = observeTextNodes(root, VIEW);
    const line = document.createElement('p');
    line.textContent = 'привет, зорб';
    root.appendChild(line);
    await Promise.resolve();
    expect(line.textContent).toBe('привет, ████');
    line.firstChild!.nodeValue = 'опять ◆';
    await Promise.resolve();
    expect(line.textContent).toBe('опять █');
    observer.disconnect();
  });
});

describe('setWindowSpeechFilter', () => {
  it('filters what the window shows and stops when the lists are cleared', async () => {
    document.body.innerHTML = '<div>зорб</div>';
    setWindowSpeechFilter(VIEW);
    expect(document.body.textContent).toBe('████');
    setWindowSpeechFilter(null);
    const later = document.createElement('div');
    later.textContent = 'зорб';
    document.body.appendChild(later);
    await Promise.resolve();
    expect(later.textContent).toBe('зорб');
  });
});
