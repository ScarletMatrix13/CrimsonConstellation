import DOMPurify from 'dompurify';
import { useEffect, useMemo, useRef } from 'react';

type Props = {
  html: string;
  backgroundColor: string;
  /** Host names images may load from. Everything else is blocked. */
  imageHosts: string[];
};

const PURIFY_CONFIG = {
  USE_PROFILES: { html: true },
  // Keeps a <style> placed at the start of the page
  FORCE_BODY: true,
  FORBID_TAGS: ['form', 'input', 'button', 'textarea'],
  // A byond:// link runs commands as the viewer, a web link would open inside the frame
  FORBID_ATTR: ['href'],
};

const BASE_STYLE =
  'body{margin:8px;color:#fff;font-family:"Times New Roman",serif}';

/**
 * Shows HTML written by a player.
 *
 * The empty sandbox blocks scripts and keeps page styles inside the frame. Do not add
 * allow-scripts or allow-same-origin: the page would reach the game client of the viewer.
 */
export const UntrustedHtmlFrame = (props: Props) => {
  const { html, backgroundColor, imageHosts } = props;
  const frameRef = useRef<HTMLIFrameElement>(null);

  // A string, because the server sends a new array with every update and a new srcDoc
  // reloads the frame
  const imageSources = imageHosts.map((host) => `https://${host}`).join(' ');

  const srcDoc = useMemo(
    () =>
      `<!doctype html><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src data: ${imageSources}"><style>${BASE_STYLE}</style>${DOMPurify.sanitize(html, PURIFY_CONFIG)}`,
    [html, imageSources],
  );

  // A frame swallows mouse events, so a window dragged over it would get stuck
  useEffect(() => {
    const setPointerEvents = (value: string) => {
      if (frameRef.current) {
        frameRef.current.style.pointerEvents = value;
      }
    };
    const onDown = () => setPointerEvents('none');
    const onUp = () => setPointerEvents('');
    window.addEventListener('mousedown', onDown, true);
    window.addEventListener('mouseup', onUp, true);
    return () => {
      window.removeEventListener('mousedown', onDown, true);
      window.removeEventListener('mouseup', onUp, true);
    };
  }, []);

  return (
    <iframe
      ref={frameRef}
      title="Homepage"
      sandbox=""
      srcDoc={srcDoc}
      style={{
        display: 'block',
        width: '100%',
        height: '320px',
        border: 'none',
        backgroundColor,
      }}
    />
  );
};
