import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';
import { roleName } from './labels';
import { useProgram } from './useProgram';

const readInput = (a, b) => {
  if (typeof a === 'string' || typeof a === 'number') return String(a);
  if (typeof b === 'string' || typeof b === 'number') return String(b);
  if (a && typeof a === 'object' && a.target != null)
    return String(a.target.value ?? '');
  return '';
};

export const PcPermissions = (props, context) => {
  const { act, data } = useProgram(props.programId, context);
  const isMasterUnlocked = data.is_master_unlocked || false;
  const currentRole = data.current_role || 'Guest';
  const roleHierarchy = Array.isArray(data.role_hierarchy)
    ? data.role_hierarchy
    : [];
  const users = Array.isArray(data.users) ? data.users : [];

  const [password, setPassword] = useState('');

  return (
    <Stack fill vertical p={1}>
      <Stack.Item>
        <Section title="Доступ к сети">
          <Box mb={1}>
            <Box inline mr={0.5}>
              Текущая роль
            </Box>
            <Box inline fontWeight="bold" fontFamily="monospace">
              {roleName(currentRole)}
            </Box>
          </Box>
          {!isMasterUnlocked ? (
            <Stack>
              <Stack.Item grow>
                <Input
                  fluid
                  type="password"
                  placeholder="Главный пароль"
                  value={password}
                  onInput={(a, b) => setPassword(readInput(a, b))}
                  onChange={(a, b) => setPassword(readInput(a, b))}
                />
              </Stack.Item>
              <Stack.Item>
                <Button
                  content="Войти"
                  icon="key"
                  disabled={!password}
                  onClick={() => {
                    act('auth_master', { password });
                    setPassword('');
                  }}
                />
              </Stack.Item>
            </Stack>
          ) : (
            <Box color="good">Полный доступ активен</Box>
          )}
        </Section>
      </Stack.Item>

      <Stack.Item grow>
        <Section title="Пользователи и роли" fill scrollable>
          {users.length === 0 ? (
            <Box p={1}>В этой сети пока нет пользователей.</Box>
          ) : (
            <Table>
              <Table.Row header>
                <Table.Cell>Пользователь / адрес</Table.Cell>
                <Table.Cell>Роль</Table.Cell>
                {isMasterUnlocked && <Table.Cell>Сменить роль</Table.Cell>}
              </Table.Row>
              {users.map((u, i) => (
                <Table.Row key={i}>
                  <Table.Cell fontFamily="monospace">{u.name}</Table.Cell>
                  <Table.Cell>{roleName(u.role)}</Table.Cell>
                  {isMasterUnlocked && (
                    <Table.Cell>
                      {roleHierarchy.map((role) => (
                        <Button
                          key={role}
                          content={roleName(role)}
                          size="compact"
                          color={u.role === role ? 'good' : 'default'}
                          disabled={u.role === role}
                          onClick={() =>
                            act('set_role', { target: u.name, role })
                          }
                        />
                      ))}
                    </Table.Cell>
                  )}
                </Table.Row>
              ))}
            </Table>
          )}
        </Section>
      </Stack.Item>
    </Stack>
  );
};
