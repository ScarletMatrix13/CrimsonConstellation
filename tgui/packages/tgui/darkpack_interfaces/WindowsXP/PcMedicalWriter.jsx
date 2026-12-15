import { useEffect, useState } from 'react';
import {
  Box,
  Button,
  NoticeBox,
  Section,
  Stack,
  TextArea,
} from 'tgui-core/components';
import { MedicalDirectory, MedicalSummary, readInput } from './PcMedicalCommon';
import { printerStatus } from './labels';
import { useProgram } from './useProgram';

export const PcMedicalWriter = (props, context) => {
  const { act, data } = useProgram(props.programId, context);
  const records = Array.isArray(data.records) ? data.records : [];
  const photos = Array.isArray(data.photos) ? data.photos : [];
  const limits = data.limits || {};
  const selected = data.selected;
  const printCd = data.print_cooldown || 0;

  const [draft, setDraft] = useState('');
  const selectedName = selected ? selected.name : null;
  const serverText = selected ? selected.medical || '' : '';

  // Load the record's text into the editor whenever a different record is opened.
  useEffect(() => {
    setDraft(serverText);
  }, [selectedName]);

  if (data.error) {
    return (
      <Section title="Редактор медкарт">
        <Box style={{ color: '#a00' }}>{data.error}</Box>
      </Section>
    );
  }

  const dirty = draft !== serverText;

  return (
    <Stack fill vertical>
      {!!data.status && (
        <Stack.Item>
          <NoticeBox info>{data.status}</NoticeBox>
        </Stack.Item>
      )}
      {!data.can_write && (
        <Stack.Item>
          <NoticeBox danger>
            Для правки вставьте карту и войдите с нужными правами.
          </NoticeBox>
        </Stack.Item>
      )}
      <Stack.Item grow>
        {selected ? (
          <Section
            fill
            scrollable
            title={`Правка — ${selected.name}`}
            buttons={
              <>
                <Button
                  icon="print"
                  disabled={printCd > 0 || data.printer_status !== 'Ready'}
                  tooltip={`Принтер — ${printerStatus(data.printer_status)}`}
                  onClick={() => act('print')}
                >
                  {printCd > 0 ? `Ждите ${printCd} с` : 'Печать'}
                </Button>
                <Button icon="arrow-left" onClick={() => act('deselect')}>
                  Назад
                </Button>
              </>
            }
          >
            <MedicalSummary rec={selected} showText={false} />

            <Box style={{ color: '#555' }} mb={1}>
              Изменения сохранятся только в этой сети. Основной реестр останется
              прежним.
            </Box>
            <Box style={{ color: '#000', fontWeight: 'bold' }} mb={0.5}>
              История болезни ({draft.length}/{limits.text})
            </Box>
            <TextArea
              fluid
              height="180px"
              value={draft}
              maxLength={limits.text}
              onInput={(a, b) => setDraft(readInput(a, b))}
              onChange={(a, b) => setDraft(readInput(a, b))}
            />
            <Box mt={1}>
              <Button
                icon="save"
                color="good"
                disabled={!data.can_write || !dirty}
                onClick={() => act('save', { text: draft })}
              >
                Сохранить в сети
              </Button>
              <Button
                icon="undo"
                color="bad"
                disabled={!data.can_write || !selected.edited}
                onClick={() => act('revert')}
              >
                Восстановить из реестра
              </Button>
            </Box>

            <Section title="Фотография" mt={2}>
              {!!selected.attachment && (
                <Button
                  icon="times"
                  color="bad"
                  disabled={!data.can_write}
                  onClick={() => act('detach')}
                >
                  Убрать фото
                </Button>
              )}
              {photos.length === 0 && (
                <Box style={{ color: '#555' }}>
                  Чтобы прикрепить фото, возьмите его с собой.
                </Box>
              )}
              {photos.map((p) => (
                <Button
                  key={p.ref}
                  icon="camera"
                  disabled={!data.can_write}
                  onClick={() => act('attach', { photo: p.ref })}
                >
                  {p.name}
                </Button>
              ))}
            </Section>
          </Section>
        ) : (
          <MedicalDirectory
            records={records}
            onOpen={(name) => act('select', { name })}
          />
        )}
      </Stack.Item>
    </Stack>
  );
};
