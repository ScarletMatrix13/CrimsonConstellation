import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  NoticeBox,
  Section,
  Stack,
  TextArea,
} from 'tgui-core/components';
import { printerStatus } from './labels';
import { useProgram } from './useProgram';

const readInput = (a, b) => {
  if (typeof a === 'string' || typeof a === 'number') return String(a);
  if (typeof b === 'string' || typeof b === 'number') return String(b);
  if (a && typeof a === 'object' && a.target != null)
    return String(a.target.value ?? '');
  return '';
};

export const PcNightcrawlerEditor = (props, context) => {
  const { act, data } = useProgram(props.programId, context);
  const channels = Array.isArray(data.channels) ? data.channels : [];
  const photos = Array.isArray(data.photos) ? data.photos : [];
  const limits = data.limits || {};

  const [channel, setChannel] = useState(null);
  const [byline, setByline] = useState('');
  const [headline, setHeadline] = useState('');
  const [body, setBody] = useState('');
  const [photo, setPhoto] = useState('');
  const [newName, setNewName] = useState('');
  const [newDesc, setNewDesc] = useState('');

  if (!data.can_edit) {
    return (
      <NoticeBox danger>
        Для работы в редакторе нужна учётная запись в этой сети.
      </NoticeBox>
    );
  }

  const selected = channels.find((c) => c.id === channel) || null;
  const publishCd = data.publish_cooldown || 0;
  const printCd = data.print_cooldown || 0;
  const canPublish =
    !!selected && headline.trim() && body.trim() && publishCd <= 0;
  const bylineValue = byline || data.byline || '';

  return (
    <Stack fill vertical>
      {!!data.status && (
        <Stack.Item>
          <NoticeBox info>{data.status}</NoticeBox>
        </Stack.Item>
      )}
      <Stack.Item grow>
        <Section fill scrollable title="Редактор Nightcrawler">
          <Box bold mb={0.5}>
            Рубрика
          </Box>
          <Box mb={1}>
            {channels.length === 0 && <Box color="label">Рубрик пока нет.</Box>}
            {channels.map((c) => (
              <Button
                key={c.id}
                selected={channel === c.id}
                tooltip={c.desc}
                onClick={() => setChannel(c.id)}
              >
                {c.name}
              </Button>
            ))}
          </Box>

          <Box bold mb={0.5}>
            Подпись автора
          </Box>
          <Input
            fluid
            mb={1}
            value={bylineValue}
            maxLength={limits.byline}
            onInput={(a, b) => setByline(readInput(a, b))}
            onChange={(a, b) => setByline(readInput(a, b))}
          />

          <Box bold mb={0.5}>
            Заголовок
          </Box>
          <Input
            fluid
            mb={1}
            value={headline}
            maxLength={limits.headline}
            onInput={(a, b) => setHeadline(readInput(a, b))}
            onChange={(a, b) => setHeadline(readInput(a, b))}
          />

          <Box bold mb={0.5}>
            Текст ({body.length}/{limits.body})
          </Box>
          <TextArea
            fluid
            height="140px"
            value={body}
            maxLength={limits.body}
            onInput={(a, b) => setBody(readInput(a, b))}
            onChange={(a, b) => setBody(readInput(a, b))}
          />

          {photos.length > 0 && (
            <Box mt={1}>
              <Box bold mb={0.5}>
                Прикрепить фото из инвентаря
              </Box>
              <Button selected={photo === ''} onClick={() => setPhoto('')}>
                Нет
              </Button>
              {photos.map((p) => (
                <Button
                  key={p.ref}
                  icon="camera"
                  selected={photo === p.ref}
                  onClick={() => setPhoto(p.ref)}
                >
                  {p.name}
                </Button>
              ))}
            </Box>
          )}

          <Box mt={1}>
            <Button
              icon="paper-plane"
              color="good"
              disabled={!canPublish}
              onClick={() => {
                act('publish', {
                  channel,
                  byline: bylineValue,
                  headline,
                  body,
                  photo,
                });
                setHeadline('');
                setBody('');
                setPhoto('');
              }}
            >
              {publishCd > 0
                ? `Ждите ${publishCd} с`
                : selected
                  ? `Опубликовать в «${selected.name}»`
                  : 'Выберите рубрику'}
            </Button>
          </Box>

          <Section title="Новая рубрика" mt={2}>
            <Input
              fluid
              mb={0.5}
              placeholder="Название"
              value={newName}
              maxLength={limits.channel_name}
              onInput={(a, b) => setNewName(readInput(a, b))}
              onChange={(a, b) => setNewName(readInput(a, b))}
            />
            <Input
              fluid
              mb={0.5}
              placeholder="Описание"
              value={newDesc}
              maxLength={limits.channel_desc}
              onInput={(a, b) => setNewDesc(readInput(a, b))}
              onChange={(a, b) => setNewDesc(readInput(a, b))}
            />
            <Button
              icon="plus"
              disabled={!newName.trim() || !data.can_create_channel}
              onClick={() => {
                act('create_channel', {
                  name: newName,
                  desc: newDesc,
                  byline: bylineValue,
                });
                setNewName('');
                setNewDesc('');
              }}
            >
              {data.can_create_channel ? 'Создать рубрику' : 'Лимит рубрик'}
            </Button>
          </Section>

          <Section title="Печать газеты" mt={2}>
            <Box mb={1} color="label">
              Принтер — {printerStatus(data.printer_status)} · расход{' '}
              {data.print_sheets} листов
            </Box>
            <Button
              icon="print"
              disabled={printCd > 0 || data.printer_status !== 'Ready'}
              onClick={() => act('print')}
            >
              {printCd > 0 ? `Ждите ${printCd} с` : 'Печать свежего выпуска'}
            </Button>
          </Section>
        </Section>
      </Stack.Item>
    </Stack>
  );
};
