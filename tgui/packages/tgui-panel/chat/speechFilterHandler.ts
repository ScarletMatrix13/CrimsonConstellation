import { filterTextNodes } from 'tgui/corvax/speechFilterDom';
import { chatRenderer } from './renderer';
import { setChatSpeechFilter } from './speechFilter';

export function handleSpeechFilter(payload: unknown): void {
  const lists = setChatSpeechFilter(payload);
  if (!lists) {
    return;
  }
  for (const message of chatRenderer.messages) {
    if (message.node instanceof Node) {
      filterTextNodes(message.node, lists);
    }
  }
}
