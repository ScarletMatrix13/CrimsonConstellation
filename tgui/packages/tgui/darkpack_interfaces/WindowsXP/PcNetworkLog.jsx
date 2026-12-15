import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  NoticeBox,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';
import { useProgram } from './useProgram';

const readInput = (a, b) => {
  if (typeof a === 'string' || typeof a === 'number') return String(a);
  if (typeof b === 'string' || typeof b === 'number') return String(b);
  if (a && typeof a === 'object' && a.target != null)
    return String(a.target.value ?? '');
  return '';
};

const EVENT_INFO = {
  join: { label: 'Подключение', color: 'good', icon: 'sign-in-alt' },
  leave: { label: 'Отключение', color: 'average', icon: 'sign-out-alt' },
  hack_fail: { label: 'Неудачный взлом', color: 'bad', icon: 'user-secret' },
};

const FILTERS = [
  { id: 'all', label: 'Все' },
  { id: 'join', label: 'Подключения' },
  { id: 'leave', label: 'Отключения' },
  { id: 'hack_fail', label: 'Неудачные взломы' },
];

export const PcNetworkLog = (props, context) => {
  const { act, data } = useProgram(props.programId, context);
  const entries = Array.isArray(data.entries) ? data.entries : [];
  const devices = Array.isArray(data.devices) ? data.devices : [];

  const [filter, setFilter] = useState('all');
  const [search, setSearch] = useState('');

  const needle = search.trim().toLowerCase();
  const shown = entries.filter(
    (e) =>
      (filter === 'all' || e.type === filter) &&
      (!needle ||
        String(e.device_id).toLowerCase().includes(needle) ||
        String(e.device_name).toLowerCase().includes(needle)),
  );

  return (
    <Stack fill vertical>
      <Stack.Item>
        <Section
          title={`Журнал сети${data.network_name ? ` — ${data.network_name}` : ''}`}
        >
          <Stack>
            <Stack.Item>
              {FILTERS.map((f) => (
                <Button
                  key={f.id}
                  selected={filter === f.id}
                  onClick={() => setFilter(f.id)}
                >
                  {f.label}
                </Button>
              ))}
            </Stack.Item>
            <Stack.Item grow>
              <Input
                fluid
                value={search}
                placeholder="Имя или ID устройства…"
                onInput={(a, b) => setSearch(readInput(a, b))}
                onChange={(a, b) => setSearch(readInput(a, b))}
              />
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>

      <Stack.Item>
        <Section title="Подключённые устройства" scrollable height="130px">
          {devices.length === 0 ? (
            <Box>Нет подключённых устройств.</Box>
          ) : (
            <Table>
              {devices.map((d) => (
                <Table.Row key={d.device_id} className="candystripe">
                  <Table.Cell>
                    <Box inline style={{ fontFamily: 'monospace' }}>
                      {d.device_id}
                    </Box>
                  </Table.Cell>
                  <Table.Cell>
                    {d.device_name}
                    {!!d.is_self && ' (этот ПК)'}
                  </Table.Cell>
                  <Table.Cell collapsing>
                    <Button.Confirm
                      icon="plug"
                      color="bad"
                      disabled={!!d.is_self || !data.can_disconnect}
                      tooltip={
                        !data.can_disconnect
                          ? 'Нужны права администратора'
                          : undefined
                      }
                      confirmContent="Точно?"
                      onClick={() =>
                        act('disconnect', { device_id: d.device_id })
                      }
                    >
                      Отключить
                    </Button.Confirm>
                  </Table.Cell>
                </Table.Row>
              ))}
            </Table>
          )}
        </Section>
      </Stack.Item>

      <Stack.Item grow>
        <Section fill scrollable>
          {shown.length === 0 ? (
            <NoticeBox info>Подходящих событий нет.</NoticeBox>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell>Время</Table.Cell>
                <Table.Cell>Событие</Table.Cell>
                <Table.Cell>ID устройства</Table.Cell>
                <Table.Cell>Устройство</Table.Cell>
              </Table.Row>
              {shown.map((e, i) => {
                const info = EVENT_INFO[e.type] || {
                  label: e.type,
                  color: 'label',
                  icon: 'question',
                };
                return (
                  <Table.Row key={i} className="candystripe">
                    <Table.Cell>{e.time}</Table.Cell>
                    <Table.Cell>
                      <Box inline color={info.color} bold>
                        {info.label}
                      </Box>
                    </Table.Cell>
                    <Table.Cell>
                      <Box inline style={{ fontFamily: 'monospace' }}>
                        {e.device_id}
                      </Box>
                    </Table.Cell>
                    <Table.Cell>{e.device_name}</Table.Cell>
                  </Table.Row>
                );
              })}
            </Table>
          )}
        </Section>
      </Stack.Item>
    </Stack>
  );
};
