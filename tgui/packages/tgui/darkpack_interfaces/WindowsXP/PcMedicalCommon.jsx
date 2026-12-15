import { useState } from 'react';
import { Box, Input, Section, Stack } from 'tgui-core/components';

export const readInput = (a, b) => {
  if (typeof a === 'string' || typeof a === 'number') return String(a);
  if (typeof b === 'string' || typeof b === 'number') return String(b);
  if (a && typeof a === 'object' && a.target != null)
    return String(a.target.value ?? '');
  return '';
};

const Row = (props) => {
  if (props.value === null || props.value === undefined || props.value === '')
    return null;
  return (
    <Box style={{ color: '#000' }} mb={0.25}>
      <b>{props.label}:</b> {props.value}
    </Box>
  );
};

const Photo = (props) => (
  <Box inline mr={1} textAlign="center">
    {props.src ? (
      <img
        alt={props.label}
        src={`data:image/png;base64,${props.src}`}
        width={96}
        height={96}
        style={{
          imageRendering: 'pixelated',
          border: '1px solid #888',
          background: '#fff',
        }}
      />
    ) : (
      <Box
        style={{
          width: '96px',
          height: '96px',
          border: '1px dashed #888',
          color: '#666',
          lineHeight: '96px',
        }}
      >
        Нет фото
      </Box>
    )}
    <Box style={{ color: '#555', fontSize: '11px' }}>{props.label}</Box>
  </Box>
);

export const MedicalDirectory = (props) => {
  const { records, onOpen } = props;
  const [search, setSearch] = useState('');
  const q = search.trim().toLowerCase();
  const shown = records.filter(
    (r) => !q || String(r.name).toLowerCase().includes(q),
  );
  return (
    <Stack fill vertical>
      <Stack.Item>
        <Input
          fluid
          placeholder="Поиск по имени"
          value={search}
          onInput={(a, b) => setSearch(readInput(a, b))}
          onChange={(a, b) => setSearch(readInput(a, b))}
        />
      </Stack.Item>
      <Stack.Item grow>
        <Section fill scrollable>
          {shown.length === 0 && (
            <Box style={{ color: '#444' }} p={2}>
              Записи не найдены.
            </Box>
          )}
          {shown.map((rec) => (
            <Box
              key={rec.name}
              p={1}
              mb={0.5}
              style={{
                borderBottom: '1px solid #ccc',
                cursor: 'pointer',
                background: '#fff',
              }}
              onClick={() => onOpen(rec.name)}
            >
              <Box
                style={{ color: '#000', fontSize: '12px', fontWeight: 'bold' }}
              >
                {rec.name}
              </Box>
              <Box
                style={{ color: '#444', fontSize: '11px', marginTop: '2px' }}
              >
                {rec.edited ? '[Изменено в сети]' : ''}{' '}
                {rec.has_attachment ? '[Фото прикреплено]' : ''}
              </Box>
            </Box>
          ))}
        </Section>
      </Stack.Item>
    </Stack>
  );
};

export const MedicalSummary = (props) => {
  const { rec, showText } = props;
  const notes = Array.isArray(rec.notes) ? rec.notes : [];
  return (
    <>
      <Box mb={1}>
        <Photo src={rec.front} label="Анфас" />
        <Photo src={rec.side} label="Профиль" />
      </Box>
      <Box mb={1}>
        <Row label="Возраст" value={rec.age} />
        <Row label="Пол" value={rec.gender} />
        <Row label="Вид" value={rec.species} />
        <Row label="Группа крови" value={rec.blood_type} />
        <Row label="Физическое состояние" value={rec.physical_status} />
        <Row label="Психическое состояние" value={rec.mental_status} />
        <Row label="Причина смерти" value={rec.cause_of_death} />
        <Row label="Тяжёлые заболевания" value={rec.major_conditions} />
        <Row label="Лёгкие заболевания" value={rec.minor_conditions} />
        <Row label="Особенности" value={rec.quirk_notes} />
      </Box>
      {notes.length > 0 && (
        <Box mb={1}>
          <Box style={{ color: '#000', fontWeight: 'bold' }} mb={0.5}>
            Заметки персонала
          </Box>
          {notes.map((n, i) => (
            <Box key={i} style={{ color: '#000' }} mb={0.25}>
              - {n.content}{' '}
              <span style={{ color: '#555' }}>
                ({n.author}, {n.time})
              </span>
            </Box>
          ))}
        </Box>
      )}
      {!!rec.edited && (
        <Box style={{ color: '#555' }} mb={1}>
          Сетевая копия · последняя правка {rec.editor} в {rec.time}
        </Box>
      )}
      {!!rec.attachment && (
        <Box mb={1}>
          <Photo
            src={rec.attachment}
            label={rec.attachment_name || 'Прикреплено'}
          />
        </Box>
      )}
      {showText && (
        <>
          <Box style={{ color: '#000', fontWeight: 'bold' }} mb={0.5}>
            История болезни
          </Box>
          <Box style={{ whiteSpace: 'pre-wrap', color: '#000' }}>
            {rec.medical || 'История болезни пуста.'}
          </Box>
        </>
      )}
    </>
  );
};
