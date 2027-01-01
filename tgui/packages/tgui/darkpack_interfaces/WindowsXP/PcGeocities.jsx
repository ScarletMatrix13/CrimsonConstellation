import { useState } from 'react'; // CORVAX EDIT CHANGE - SECURITY_FIXES. ORIGINAL: import { useEffect, useMemo, useRef, useState } from 'react';
import {
  Box,
  Button,
  Input,
  Section,
  Stack,
  Tabs,
  TextArea,
} from 'tgui-core/components';
import { UntrustedHtmlFrame } from '../../corvax/UntrustedHtmlFrame'; // CORVAX EDIT ADD - SECURITY_FIXES
import { useProgram } from './useProgram';

const readInput = (a, b) => {
  if (typeof a === 'string' || typeof a === 'number') return String(a);
  if (typeof b === 'string' || typeof b === 'number') return String(b);
  if (a && typeof a === 'object' && a.target != null)
    return String(a.target.value ?? '');
  return '';
};

// CORVAX EDIT REMOVAL - SECURITY_FIXES. ORIGINAL: const sanitize = (html) => {...}

const STARTER = `<center>
<h1><font color="yellow">~* Добро пожаловать на мою страницу *~</font></h1>
<marquee>Спасибо, что заглянули! Оставьте запись в гостевой книге!</marquee>
<hr>
<p><font color="lime">Страница в разработке.</font></p>
<table border="1" cellpadding="6"><tr><td>Обо мне</td><td>Увлечения</td></tr></table>
</center>`;

// CORVAX EDIT REMOVAL - SECURITY_FIXES. ORIGINAL: const HtmlFrame = ({ html, bg }) => {...}

// CORVAX EDIT CHANGE - SECURITY_FIXES. ORIGINAL: const Viewer = ({ page }) => {
const Viewer = ({ page, imageHosts }) => {
  if (!page) {
    return <Box p={2}>Выберите страницу из списка.</Box>;
  }
  return (
    <Box>
      <Box bold fontSize="14px" mb={0.5}>
        {page.title}
      </Box>
      <Box mb={1} style={{ fontSize: '11px' }}>
        · {page.char_name} · {page.visits} посещений · обновлено {page.updated}
      </Box>
      {/* CORVAX EDIT CHANGE START - SECURITY_FIXES. ORIGINAL: <HtmlFrame html={page.html} bg={page.bg} /> */}
      <UntrustedHtmlFrame
        html={page.html}
        backgroundColor={page.bg}
        imageHosts={imageHosts}
      />
      {/* CORVAX EDIT CHANGE END */}
    </Box>
  );
};

const Editor = ({ data, act }) => {
  const mine = data.mine;
  const [title, setTitle] = useState(mine?.title || 'Моя страница');
  const [bg, setBg] = useState(mine?.bg || '#000080');
  const [html, setHtml] = useState(mine?.html || STARTER);
  const [preview, setPreview] = useState(false);
  const cooldown = data.cooldown_left || 0;

  return (
    <Stack vertical fill>
      <Stack.Item>
        <Box style={{ display: 'flex', gap: '6px', alignItems: 'center' }}>
          <Box>Название</Box>
          <Input
            width="260px"
            maxLength={data.max_title}
            value={title}
            onChange={(a, b) => setTitle(readInput(a, b))}
          />
          <Box>Фон</Box>
          <input
            type="color"
            value={bg}
            onChange={(e) => setBg(e.target.value)}
            style={{ width: 32, height: 24, padding: 0, border: 'none' }}
          />
        </Box>
      </Stack.Item>
      <Stack.Item grow>
        {preview ? (
          <Section fill scrollable>
            <Viewer
              imageHosts={data.image_hosts} // CORVAX EDIT ADD - SECURITY_FIXES
              page={{
                title,
                bg,
                html,
                char_name: data.my_name,
                visits: mine?.visits || 0,
                updated: 'preview',
              }}
            />
          </Section>
        ) : (
          <TextArea
            fluid
            height="100%"
            value={html}
            maxLength={data.max_html}
            onChange={(a, b) => setHtml(readInput(a, b))}
          />
        )}
      </Stack.Item>
      <Stack.Item>
        <Button
          icon={preview ? 'code' : 'eye'}
          onClick={() => setPreview(!preview)}
        >
          {preview ? 'Редактировать' : 'Предпросмотр'}
        </Button>
        <Button
          icon="upload"
          color="good"
          disabled={cooldown > 0}
          onClick={() => act('publish', { title, bg, html })}
        >
          {cooldown > 0 ? `Ждите ${cooldown} с` : 'Опубликовать'}
        </Button>
        <Button
          icon="file"
          onClick={() => setHtml(STARTER)}
          tooltip="Заменить содержимое редактора начальным шаблоном"
        >
          Шаблон
        </Button>
        <Button
          icon="trash"
          color="bad"
          disabled={!mine}
          onClick={() => act('delete')}
        >
          Удалить страницу
        </Button>
        {/* CORVAX EDIT ADD START - SECURITY_FIXES */}
        <Button
          icon="image"
          tooltip={`Картинки показываются только с этих сайтов: ${data.image_hosts.join(', ')}`}
        />
        {/* CORVAX EDIT ADD END */}
        <Box inline ml={1} style={{ fontSize: '10px' }}>
          {html.length}/{data.max_html} · одна страница на персонажа (
          {data.my_name})
        </Box>
        {!!data.message && (
          <Box inline ml={1} color="average" bold>
            {data.message}
          </Box>
        )}
      </Stack.Item>
    </Stack>
  );
};

export const PcGeocities = (props, context) => {
  const { act, data } = useProgram(props.programId, context);
  const sites = Array.isArray(data.sites) ? data.sites : [];
  const [tab, setTab] = useState('browse');
  const current = data.page ? data.page.key : null;

  return (
    <Stack fill vertical>
      <Stack.Item>
        <Tabs>
          <Tabs.Tab
            selected={tab === 'browse'}
            onClick={() => setTab('browse')}
          >
            Обзор
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 'mine'} onClick={() => setTab('mine')}>
            Моя страница
          </Tabs.Tab>
        </Tabs>
      </Stack.Item>
      <Stack.Item grow>
        {tab === 'browse' ? (
          <Stack fill>
            <Stack.Item basis="230px" shrink={0}>
              <Section fill scrollable title="Кто в сети">
                {sites.length === 0 && (
                  <Box>У игроков в сети пока нет страниц.</Box>
                )}
                {sites.map((s) => (
                  <Button
                    key={s.key}
                    fluid
                    mb={0.5}
                    selected={current === s.key}
                    onClick={() => act('view', { key: s.key })}
                  >
                    <Box bold>{s.title}</Box>
                    <Box style={{ fontSize: '10px' }}>
                      {s.owner} · {s.visits} посещений
                    </Box>
                  </Button>
                ))}
                {!!data.message && (
                  <Box mt={1} color="average" bold>
                    {data.message}
                  </Box>
                )}
              </Section>
            </Stack.Item>
            <Stack.Item grow>
              <Section fill scrollable>
                {/* CORVAX EDIT CHANGE - SECURITY_FIXES. ORIGINAL: <Viewer page={data.page} /> */}
                <Viewer page={data.page} imageHosts={data.image_hosts} />
              </Section>
            </Stack.Item>
          </Stack>
        ) : (
          <Editor data={data} act={act} key={data.mine ? data.my_key : 'new'} />
        )}
      </Stack.Item>
    </Stack>
  );
};
