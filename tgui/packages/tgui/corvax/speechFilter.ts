// Port of modular_corvax/modules/speech_filter/code/speech_filter_core.dm, both must give the same result on the same lists and text

export type SpeechFilterSection = {
  roots: string[];
  exceptions: string[];
};

export type SpeechFilterLists = {
  streamer?: SpeechFilterSection | null;
  mat?: SpeechFilterSection | null;
  symbols?: string[];
};

export type SpeechFilterHits = {
  streamer: boolean;
  mat: boolean;
  symbols: boolean;
};

export type SpeechFilterResult = {
  text: string;
  hits: SpeechFilterHits;
};

type WordListName = 'streamer' | 'mat';

type Forms = {
  collapsed: string;
  uncollapsed: string;
  runFirst: number[];
  runLast: number[];
};

type Candidate = {
  start: number;
  end: number;
  forms: Forms;
};

type Span = {
  start: number;
  end: number;
};

const HIDDEN_CHAR = '█';
const JOINERS = "_.*'";
const WORD_LISTS: WordListName[] = ['streamer', 'mat'];
const MIN_LAYOUT_RUN = 3;

const LOOKALIKES: Record<string, string> = {
  a: 'а',
  b: 'в',
  c: 'с',
  e: 'е',
  h: 'н',
  i: 'и',
  k: 'к',
  m: 'м',
  n: 'п',
  o: 'о',
  p: 'р',
  t: 'т',
  u: 'и',
  x: 'х',
  y: 'у',
  '0': 'о',
  '3': 'з',
  '4': 'ч',
  '6': 'б',
};

const LATIN_KEYS = 'qwertyuiop[]asdfghjkl;\'zxcvbnm,.`{}:"<>~';
const CYRILLIC_KEYS = 'йцукенгшщзхъфывапролджэячсмитьбюёхъжэбюё';
const CYRILLIC_TO_LATIN_KEYS = "qwertyuiop[]asdfghjkl;'zxcvbnm,.`";

const LATIN_TO_CYRILLIC: Record<string, string> = {};
for (let i = 0; i < LATIN_KEYS.length; i++) {
  LATIN_TO_CYRILLIC[LATIN_KEYS[i]] = CYRILLIC_KEYS[i];
}

const CYRILLIC_TO_LATIN: Record<string, string> = {};
for (let i = 0; i < CYRILLIC_TO_LATIN_KEYS.length; i++) {
  CYRILLIC_TO_LATIN[CYRILLIC_KEYS[i]] = CYRILLIC_TO_LATIN_KEYS[i];
}

/** Null when the JSON is broken or not an object */
export function parseSpeechFilterConfig(
  json: string,
): Required<SpeechFilterLists> | null {
  if (!/^\s*\{/.test(json)) {
    return null;
  }
  let parsed: unknown;
  try {
    parsed = JSON.parse(json);
  } catch {
    return null;
  }
  if (!isObject(parsed)) {
    return null;
  }
  return {
    streamer: compileSection(parsed.streamer),
    mat: compileSection(parsed.mat),
    symbols: compileSymbols(parsed.symbols),
  };
}

/** The lists the server sends to a player with a streamer mode toggle on, null when there is nothing to hide */
export function compileSpeechFilterView(
  payload: unknown,
): SpeechFilterLists | null {
  if (!isObject(payload)) {
    return null;
  }
  const lists: SpeechFilterLists = {
    streamer: compileSection(payload.streamer),
    mat: compileSection(payload.mat),
    symbols: compileSymbols(payload.symbols),
  };
  if (!lists.streamer && !lists.mat && !lists.symbols?.length) {
    return null;
  }
  return lists;
}

export function applySpeechFilter(
  text: string,
  lists: SpeechFilterLists,
): SpeechFilterResult {
  const hits: SpeechFilterHits = {
    streamer: false,
    mat: false,
    symbols: false,
  };
  if (typeof text !== 'string' || !text) {
    return { text, hits };
  }
  const wordLists = WORD_LISTS.filter((name) => lists[name]);
  const spans: Span[] = [];
  if (wordLists.length) {
    for (const candidate of [...words(text), ...layoutRuns(text)]) {
      const name = wordLists.find((listName) =>
        wordHit(candidate.forms, lists[listName]!),
      );
      if (!name) {
        continue;
      }
      hits[name] = true;
      spans.push({ start: candidate.start, end: candidate.end });
    }
  }
  for (const symbol of lists.symbols || []) {
    let position = text.indexOf(symbol);
    while (position !== -1) {
      hits.symbols = true;
      const after = position + symbol.length;
      spans.push({ start: position, end: after });
      position = text.indexOf(symbol, after);
    }
  }
  if (!spans.length) {
    return { text, hits };
  }
  return { text: replaceSpans(text, spans), hits };
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

/** Roots are kept with repeated letters collapsed, exceptions as written */
function compileSection(section: unknown): SpeechFilterSection | null {
  if (!isObject(section)) {
    return null;
  }
  const roots = normalizeEntries(section.roots, 'collapsed');
  if (!roots.length) {
    return null;
  }
  return {
    roots,
    exceptions: normalizeEntries(section.exceptions, 'uncollapsed'),
  };
}

function compileSymbols(entries: unknown): string[] {
  const found: string[] = [];
  if (!Array.isArray(entries)) {
    return found;
  }
  for (const entry of entries) {
    if (typeof entry === 'string' && entry && !found.includes(entry)) {
      found.push(entry);
    }
  }
  return found;
}

function normalizeEntries(
  entries: unknown,
  form: 'collapsed' | 'uncollapsed',
): string[] {
  const found: string[] = [];
  if (!Array.isArray(entries)) {
    return found;
  }
  for (const entry of entries) {
    if (typeof entry !== 'string') {
      continue;
    }
    const normalized = normalize(wordChars(entry))[form];
    if (normalized && !found.includes(normalized)) {
      found.push(normalized);
    }
  }
  return found;
}

/** Overlapping spans become one */
function replaceSpans(text: string, spans: Span[]): string {
  spans.sort((a, b) => a.start - b.start);
  let filtered = '';
  let copied = 0;
  let index = 0;
  while (index < spans.length) {
    const { start } = spans[index];
    let { end } = spans[index];
    index++;
    while (index < spans.length && spans[index].start < end) {
      end = Math.max(end, spans[index].end);
      index++;
    }
    filtered += text.slice(copied, start);
    filtered += HIDDEN_CHAR.repeat(Array.from(text.slice(start, end)).length);
    copied = end;
  }
  return filtered + text.slice(copied);
}

/** A run of single letters split by dots or spaces makes one word */
function words(text: string): Candidate[] {
  const rawWords: { start: number; end: number; raw: string }[] = [];
  let i = 0;
  while (i < text.length) {
    if (!isWordChar(text[i])) {
      i++;
      continue;
    }
    const start = i;
    let raw = text[i];
    i++;
    while (i < text.length) {
      if (isWordChar(text[i])) {
        raw += text[i];
        i++;
      } else if (
        JOINERS.includes(text[i]) &&
        i + 1 < text.length &&
        isWordChar(text[i + 1])
      ) {
        raw += text[i + 1];
        i += 2;
      } else {
        break;
      }
    }
    rawWords.push({ start, end: i, raw });
  }
  const joined: Candidate[] = [];
  let k = 0;
  while (k < rawWords.length) {
    let last = k;
    if (rawWords[k].raw.length === 1) {
      while (
        last + 1 < rawWords.length &&
        rawWords[last + 1].raw.length === 1
      ) {
        last++;
      }
    }
    const raw = rawWords
      .slice(k, last + 1)
      .map((word) => word.raw)
      .join('');
    joined.push({
      start: rawWords[k].start,
      end: rawWords[last].end,
      forms: normalize(raw),
    });
    k = last + 1;
  }
  return joined;
}

/** Runs typed with the other keyboard layout on, with the forms of the run in the intended layout */
function layoutRuns(text: string): Candidate[] {
  const found: Candidate[] = [];
  let i = 0;
  while (i < text.length) {
    let kind = layoutKind(text[i]);
    if (!kind) {
      i++;
      continue;
    }
    const start = i;
    const cyrillic = kind === 'cyrillic';
    let hasLetter = false;
    let transliterated = '';
    while (i < text.length) {
      kind = layoutKind(text[i]);
      if (cyrillic) {
        if (kind !== 'cyrillic') {
          break;
        }
        transliterated += CYRILLIC_TO_LATIN[lowerCyrillic(text[i])];
      } else {
        if (kind !== 'letter' && kind !== 'key') {
          break;
        }
        hasLetter = hasLetter || kind === 'letter';
        transliterated += LATIN_TO_CYRILLIC[lowerChar(text[i])];
      }
      i++;
    }
    if (i - start >= MIN_LAYOUT_RUN && (cyrillic || hasLetter)) {
      found.push({ start, end: i, forms: normalize(transliterated) });
    }
  }
  return found;
}

function layoutKind(char: string): 'cyrillic' | 'letter' | 'key' | null {
  const code = char.charCodeAt(0);
  if ((code >= 1040 && code <= 1103) || code === 1025 || code === 1105) {
    return 'cyrillic';
  }
  if ((code >= 65 && code <= 90) || (code >= 97 && code <= 122)) {
    return 'letter';
  }
  if (LATIN_TO_CYRILLIC[char]) {
    return 'key';
  }
  return null;
}

/** Lowercase, ё as е, lookalikes as Cyrillic in a Cyrillic word; runFirst and runLast map each collapsed character to its first and last uncollapsed one */
function normalize(raw: string): Forms {
  let chars = Array.from(raw, lowerChar);
  if (chars.some((char) => isLowerCyrillic(char))) {
    chars = chars.map((char) => LOOKALIKES[char] || char);
  }
  let collapsed = '';
  const runFirst: number[] = [];
  const runLast: number[] = [];
  let previous: string | null = null;
  chars.forEach((char, index) => {
    if (char === previous) {
      runLast[runLast.length - 1] = index;
      return;
    }
    collapsed += char;
    runFirst.push(index);
    runLast.push(index);
    previous = char;
  });
  return { collapsed, uncollapsed: chars.join(''), runFirst, runLast };
}

function isLowerCyrillic(char: string): boolean {
  const code = char.charCodeAt(0);
  return code >= 1072 && code <= 1103;
}

function lowerChar(char: string): string {
  const code = char.charCodeAt(0);
  if ((code >= 65 && code <= 90) || (code >= 1040 && code <= 1071)) {
    return String.fromCharCode(code + 32);
  }
  if (code === 1025 || code === 1105) {
    return 'е';
  }
  if (code === 1030 || code === 1110) {
    return 'и';
  }
  return char;
}

/** Lowercase that keeps ё, which has its own key */
function lowerCyrillic(char: string): string {
  const code = char.charCodeAt(0);
  if (code >= 1040 && code <= 1071) {
    return String.fromCharCode(code + 32);
  }
  if (code === 1025) {
    return 'ё';
  }
  return char;
}

function wordChars(text: string): string {
  return Array.from(text)
    .filter((char) => isWordChar(char))
    .join('');
}

function isWordChar(char: string): boolean {
  const code = char.charCodeAt(0);
  return (
    (code >= 48 && code <= 57) ||
    (code >= 65 && code <= 90) ||
    (code >= 97 && code <= 122) ||
    (code >= 1040 && code <= 1103) ||
    code === 1025 ||
    code === 1105 ||
    code === 1030 ||
    code === 1110
  );
}

/** Whether a root occurs in the collapsed word with no exception around it in the uncollapsed one */
function wordHit(forms: Forms, compiled: SpeechFilterSection): boolean {
  for (const root of compiled.roots) {
    let position = forms.collapsed.indexOf(root);
    while (position !== -1) {
      // A doubled letter at either end of the root may lie partly outside an exception
      const spanFirst = forms.runLast[position];
      const spanLast = forms.runFirst[position + root.length - 1];
      if (
        !excused(forms.uncollapsed, spanFirst, spanLast, compiled.exceptions)
      ) {
        return true;
      }
      position = forms.collapsed.indexOf(root, position + 1);
    }
  }
  return false;
}

/** Whether an occurrence of some exception covers characters spanFirst to spanLast */
function excused(
  uncollapsed: string,
  spanFirst: number,
  spanLast: number,
  exceptions: string[],
): boolean {
  for (const exception of exceptions) {
    let position = uncollapsed.indexOf(exception);
    while (position !== -1 && position <= spanFirst) {
      if (spanLast <= position + exception.length - 1) {
        return true;
      }
      position = uncollapsed.indexOf(exception, position + 1);
    }
  }
  return false;
}
