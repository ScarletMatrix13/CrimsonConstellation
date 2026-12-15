import { useState } from 'react';
import { Box, Button, Section, Stack, Tabs } from 'tgui-core/components';
import { useProgram } from './useProgram';

const black = { color: '#000' };

export const PcHacking = (props, context) => {
  const { act, data } = useProgram(props.programId, context);
  const network = data.network || 'Неизвестно';
  const revealCd = data.reveal_cooldown || 0;
  const hackCd = data.hack_cooldown || 0;
  const devices = Array.isArray(data.devices) ? data.devices : [];
  const results = Array.isArray(data.results) ? data.results : [];
  const intercepts = Array.isArray(data.intercepts) ? data.intercepts : [];
  const payments = Array.isArray(data.payments) ? data.payments : [];
  const selected = data.selected || null;

  const [tab, setTab] = useState('targets');

  const renderTargetPanel = () => {
    if (!selected) {
      return <Box style={black}>Выберите устройство.</Box>;
    }

    const hacks = Array.isArray(selected.hacks) ? selected.hacks : [];
    const actions = Array.isArray(selected.actions) ? selected.actions : [];
    const showActions = !selected.is_pc;

    return (
      <>
        {hacks.map((hack) => (
          <Box key={hack.id} mb={1} style={black}>
            <Button
              icon="bug"
              disabled={hackCd > 0}
              onClick={() =>
                act('hack', { device: selected.id, hack: hack.id })
              }
            >
              {hackCd > 0 ? `${hack.name} (${hackCd} с)` : hack.name}
            </Button>
            <Box mt={0.5} fontSize="11px" style={{ color: '#555' }}>
              {hack.desc}
            </Box>
          </Box>
        ))}
        {showActions && (
          <>
            {hacks.length > 0 && (
              <Box bold mt={1} mb={0.5} style={black}>
                Действия
              </Box>
            )}
            {actions.length === 0 && hacks.length === 0 && (
              <Box style={{ color: '#555' }}>Здесь нет доступных целей.</Box>
            )}
            {actions.map((item) => (
              <Box key={item.id} mb={1} style={black}>
                <Button
                  icon="terminal"
                  color="bad"
                  disabled={hackCd > 0}
                  onClick={() =>
                    act('run_action', {
                      device: selected.id,
                      action_id: item.id,
                    })
                  }
                >
                  {hackCd > 0 ? `${item.name} (${hackCd} с)` : item.name}
                </Button>
                <Box mt={0.5} fontSize="11px" style={{ color: '#555' }}>
                  {item.desc}
                </Box>
              </Box>
            ))}
          </>
        )}
      </>
    );
  };

  return (
    <Stack fill vertical>
      <Stack.Item>
        <Section>
          <Box style={black}>
            <Box inline fontWeight="bold">
              Сеть
            </Box>{' '}
            {network}
          </Box>
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Tabs>
          <Tabs.Tab
            selected={tab === 'targets'}
            onClick={() => setTab('targets')}
          >
            Цели ({devices.length})
          </Tabs.Tab>
          <Tabs.Tab
            selected={tab === 'intercepts'}
            onClick={() => setTab('intercepts')}
          >
            Перехваты ({intercepts.length})
          </Tabs.Tab>
          <Tabs.Tab
            selected={tab === 'payments'}
            onClick={() => setTab('payments')}
          >
            Платежи ({payments.length})
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 'log'} onClick={() => setTab('log')}>
            Журнал
          </Tabs.Tab>
        </Tabs>
      </Stack.Item>

      {tab === 'targets' && (
        <Stack.Item grow>
          <Stack fill>
            <Stack.Item basis="40%">
              <Section
                title="Устройства"
                fill
                scrollable
                buttons={
                  <Button
                    icon="search"
                    disabled={revealCd > 0}
                    onClick={() => act('reveal')}
                  >
                    {revealCd > 0 ? `Обнаружить (${revealCd} с)` : 'Обнаружить'}
                  </Button>
                }
              >
                {devices.length === 0 && (
                  <Box p={1} style={black}>
                    Нет известных устройств. Нажмите «Обнаружить».
                  </Box>
                )}
                {devices.map((dev) => (
                  <Box
                    key={dev.id}
                    p={1}
                    mb={0.5}
                    fontFamily="monospace"
                    style={{
                      background:
                        selected && selected.id === dev.id ? '#cce0ff' : '#fff',
                      borderBottom: '1px solid #ddd',
                      cursor: 'pointer',
                      color: '#000',
                    }}
                    onClick={() => act('select', { device: dev.id })}
                  >
                    {dev.id} {dev.is_pc ? '(ПК)' : ''}
                  </Box>
                ))}
              </Section>
            </Stack.Item>
            <Stack.Item grow>
              <Section
                title={selected ? `Атаковать ${selected.id}` : 'Атаки'}
                fill
                scrollable
              >
                {renderTargetPanel()}
              </Section>
            </Stack.Item>
          </Stack>
        </Stack.Item>
      )}

      {tab === 'intercepts' && (
        <Stack.Item grow>
          <Section
            title="Перехваченные сообщения"
            fill
            scrollable
            buttons={
              <Button
                icon="trash"
                disabled={intercepts.length === 0}
                onClick={() => act('clear_intercepts')}
              >
                Очистить
              </Button>
            }
          >
            {intercepts.length === 0 && (
              <Box style={black}>Перехватов пока нет.</Box>
            )}
            {intercepts.map((item, i) => (
              <Box
                key={i}
                p={1}
                mb={1}
                style={{ borderBottom: '1px solid #ddd', color: '#000' }}
              >
                <Box fontSize="11px" style={{ color: '#555' }}>
                  {item.device} / {item.board} - {item.time}
                </Box>
                <Box fontWeight="bold">
                  {item.name}
                  {item.subject ? `: ${item.subject}` : ''}
                </Box>
                <Box style={{ whiteSpace: 'pre-wrap' }}>{item.body}</Box>
                {!!item.has_image && (
                  <Box fontSize="11px" style={{ color: '#555' }}>
                    [есть изображение]
                  </Box>
                )}
              </Box>
            ))}
          </Section>
        </Stack.Item>
      )}

      {tab === 'payments' && (
        <Stack.Item grow>
          <Section
            title="Перехваченные платежи"
            fill
            scrollable
            buttons={
              <Button
                icon="trash"
                disabled={payments.length === 0}
                onClick={() => act('clear_payments')}
              >
                Очистить
              </Button>
            }
          >
            {payments.length === 0 && (
              <Box style={black}>Перехватов пока нет.</Box>
            )}
            {payments.map((item, i) => (
              <Box
                key={i}
                p={1}
                mb={1}
                style={{ borderBottom: '1px solid #ddd', color: '#000' }}
              >
                <Box fontSize="11px" style={{ color: '#555' }}>
                  {item.device} - {item.time}
                </Box>
                <Box fontWeight="bold">
                  {item.kind === 'withdrawal' &&
                    `${item.account || 'Неизвестно'} · снятие `}
                  {item.kind === 'deposit' &&
                    `${item.account || 'Неизвестно'} · внесение `}
                  {item.kind === 'payment' &&
                    `${item.account || 'Неизвестно'} → ${item.counterparty || 'Неизвестно'} · `}
                  {Number(item.amount).toLocaleString()} ₡
                </Box>
                {item.skimmed > 0 && (
                  <Box style={{ color: '#0a7a0a' }}>
                    Получено +{Number(item.skimmed).toLocaleString()} ₡
                  </Box>
                )}
              </Box>
            ))}
          </Section>
        </Stack.Item>
      )}

      {tab === 'log' && (
        <Stack.Item grow>
          <Section title="События" fill scrollable>
            {results.length === 0 && <Box style={black}>Событий нет.</Box>}
            {results.map((line, i) => (
              <Box
                key={i}
                mb={0.5}
                fontFamily="monospace"
                fontSize="11px"
                style={black}
              >
                {line}
              </Box>
            ))}
          </Section>
        </Stack.Item>
      )}
    </Stack>
  );
};
