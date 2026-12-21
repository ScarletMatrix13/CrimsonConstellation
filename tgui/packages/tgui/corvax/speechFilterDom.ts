import {
  applySpeechFilter,
  compileSpeechFilterView,
  type SpeechFilterLists,
} from './speechFilter';

const SKIPPED_PARENTS = new Set(['SCRIPT', 'STYLE', 'TEXTAREA', 'NOSCRIPT']);

let windowObserver: MutationObserver | null = null;

/** Message handler for tgui windows: hides the words in everything the window shows from now on */
export function setWindowSpeechFilter(payload: unknown): void {
  windowObserver?.disconnect();
  windowObserver = null;
  const lists = compileSpeechFilterView(payload);
  if (!lists) {
    return;
  }
  filterTextNodes(document.body, lists);
  windowObserver = observeTextNodes(document.body, lists);
}

/** Only text nodes change, so markup and attributes stay as they were */
export function filterTextNodes(root: Node, lists: SpeechFilterLists): void {
  if (root.nodeType === Node.TEXT_NODE) {
    filterTextNode(root as Text, lists);
    return;
  }
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  for (let node = walker.nextNode(); node; node = walker.nextNode()) {
    filterTextNode(node as Text, lists);
  }
}

export function observeTextNodes(
  root: Node,
  lists: SpeechFilterLists,
): MutationObserver {
  const observer = new MutationObserver((records) => {
    for (const record of records) {
      if (record.type === 'characterData') {
        filterTextNodes(record.target, lists);
        continue;
      }
      for (const node of record.addedNodes) {
        filterTextNodes(node, lists);
      }
    }
  });
  observer.observe(root, {
    childList: true,
    characterData: true,
    subtree: true,
  });
  return observer;
}

function filterTextNode(node: Text, lists: SpeechFilterLists): void {
  const parent = node.parentElement;
  if (
    parent &&
    (SKIPPED_PARENTS.has(parent.tagName) || parent.isContentEditable)
  ) {
    return;
  }
  const text = node.nodeValue;
  if (!text) {
    return;
  }
  const filtered = applySpeechFilter(text, lists).text;
  if (filtered !== text) {
    node.nodeValue = filtered;
  }
}
