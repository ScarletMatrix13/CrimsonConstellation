import {
  compileSpeechFilterView,
  type SpeechFilterLists,
} from 'tgui/corvax/speechFilter';
import { filterTextNodes, observeTextNodes } from 'tgui/corvax/speechFilterDom';

let lists: SpeechFilterLists | null = null;
let panelObserver: MutationObserver | null = null;

export function getChatSpeechFilter(): SpeechFilterLists | null {
  return lists;
}

/** Hides the words in later messages and in the rest of the panel, returns the lists to apply to the chat shown so far */
export function setChatSpeechFilter(
  payload: unknown,
): SpeechFilterLists | null {
  panelObserver?.disconnect();
  panelObserver = null;
  lists = compileSpeechFilterView(payload);
  if (!lists) {
    return null;
  }
  filterTextNodes(document.body, lists);
  panelObserver = observeTextNodes(document.body, lists);
  return lists;
}
