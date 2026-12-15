import { useLocalState } from 'tgui/backend';
import { Box, Button, Section, Stack } from 'tgui-core/components';
import { roleName } from './labels';
import { useProgram } from './useProgram';

export const PcNetworkBrowser = (props, context) => {
  const { act, data } = useProgram(props.programId, context);
  const devices = Array.isArray(data.devices)
    ? data.devices
    : Array.isArray(data.browser?.devices)
      ? data.browser.devices
      : [];

  const currentRole = data.current_role || 'User';

  const [selectedRef, setSelectedRef] = useLocalState(context, 'net_sel', null);
  const selected = devices.find((d) => d.ref === selectedRef);

  return (
    <Stack fill vertical>
      <Stack.Item>
        <Box px={1} py={0.5} fontSize="11px">
          Роль в сети —{' '}
          <Box inline fontWeight="bold">
            {roleName(currentRole)}
          </Box>
        </Box>
      </Stack.Item>
      <Stack.Item grow>
        <Stack fill>
          <Stack.Item basis="45%">
            <Section title="Устройства сети" fill scrollable>
              {devices.length === 0 && (
                <Box p={1}>К этой сети не подключено ни одного устройства.</Box>
              )}
              {devices.map((dev) => (
                <Box
                  key={dev.ref}
                  p={1}
                  mb={0.5}
                  style={{
                    background:
                      selectedRef === dev.ref ? '#cce0ff' : 'transparent',
                    cursor: 'pointer',
                    borderBottom: '1px solid #ddd',
                  }}
                  onClick={() => setSelectedRef(dev.ref)}
                >
                  <Box fontWeight="bold">{dev.name}</Box>
                </Box>
              ))}
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Section
              title={selected ? selected.name : 'Выберите устройство'}
              fill
            >
              {selected ? (
                <Stack vertical>
                  {Object.entries(selected.actions || {}).map(
                    ([actionId, action]) => (
                      <Stack.Item key={actionId}>
                        <Button
                          fluid
                          disabled={!action.allowed}
                          content={`${action.name || actionId} ${!action.allowed ? `[Нужна роль «${roleName(action.min_role)}»]` : ''}`}
                          tooltip={action.desc}
                          onClick={() =>
                            act('run_action', {
                              ref: selected.ref,
                              action_id: actionId,
                            })
                          }
                        />
                      </Stack.Item>
                    ),
                  )}
                  {Object.keys(selected.actions || {}).length === 0 && (
                    <Box>Нет доступных действий.</Box>
                  )}
                </Stack>
              ) : (
                <Box>
                  Выберите устройство, чтобы увидеть доступные действия.
                </Box>
              )}
            </Section>
          </Stack.Item>
        </Stack>
      </Stack.Item>
    </Stack>
  );
};
