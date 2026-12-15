import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  Section,
  Stack,
  Table,
  Tabs,
} from 'tgui-core/components';
import { useProgram } from './useProgram';

const readInput = (a, b) => {
  if (typeof a === 'string' || typeof a === 'number') {
    return String(a);
  }
  if (typeof b === 'string' || typeof b === 'number') {
    return String(b);
  }
  if (a && typeof a === 'object' && a.target != null) {
    return String(a.target.value ?? '');
  }
  return '';
};

const GREEN = '#1b7a34';
const fmtMoney = (n) => `${Math.round(Number(n) || 0).toLocaleString()} ₡`;

export const PcBankManager = (props, context) => {
  const { act, data = {} } = useProgram(props.programId, context);

  const holder = data.holder;
  const balance = Number(data.balance) || 0;
  const debt = Number(data.debt) || 0;
  const mining_points = Number(data.mining_points) || 0;
  const history = Array.isArray(data.history) ? data.history : [];
  const pay_token = data.pay_token;
  const error = data.error;

  const etfAvailable = !!data.etf_available;
  const etfEnrolled = !!data.etf_enrolled;
  const etfShares = Number(data.etf_shares) || 0;
  const etfNav = Number(data.etf_nav) || 0;
  const etfValue = Number(data.etf_value) || 0;
  const etfMin = Number(data.etf_min) || 10;

  const [tab, setTab] = useState(0);
  const [target, setTarget] = useState('');
  const [amount, setAmount] = useState('1');

  const amountNum = Math.max(0, parseInt(String(amount), 10) || 0);
  const targetStr = typeof target === 'string' ? target : '';

  if (error) {
    return (
      <Box color="bad" p={2}>
        {String(error)}
      </Box>
    );
  }

  if (holder == null && data.balance == null) {
    return (
      <Box p={2} style={{ color: '#555' }}>
        Нет данных счёта. Вставьте банковскую карту и снова откройте «Банк».
      </Box>
    );
  }

  return (
    <Box
      p={1}
      style={{ color: '#000', height: '100%', boxSizing: 'border-box' }}
    >
      <Stack fill vertical>
        {/* Account header */}
        <Stack.Item>
          <Section title={`Счёт — ${holder || 'Неизвестно'}`}>
            <Stack>
              <Stack.Item grow>
                <Box fontSize="18px">
                  Баланс —{' '}
                  <Box inline color="good" fontWeight="bold">
                    {balance.toLocaleString()} ₡
                  </Box>
                </Box>
                {debt > 0 && (
                  <Box color="average" mt={0.5}>
                    Долг — {debt.toLocaleString()} ₡
                  </Box>
                )}
                {mining_points > 0 && (
                  <Box mt={0.5} style={{ color: '#555' }}>
                    Очки майнинга — {mining_points}
                  </Box>
                )}
              </Stack.Item>
              <Stack.Item>
                <Box
                  textAlign="right"
                  fontSize="11px"
                  style={{ color: '#555' }}
                >
                  Платёжный код
                  <Box fontFamily="monospace" style={{ color: '#000' }}>
                    {pay_token || '—'}
                  </Box>
                </Box>
              </Stack.Item>
            </Stack>
          </Section>
        </Stack.Item>

        <Stack.Item>
          <Tabs>
            <Tabs.Tab selected={tab === 0} onClick={() => setTab(0)}>
              Перевод
            </Tabs.Tab>
            <Tabs.Tab selected={tab === 1} onClick={() => setTab(1)}>
              ETF
            </Tabs.Tab>
          </Tabs>
        </Stack.Item>

        {tab === 0 && (
          <>
            <Stack.Item>
              <Section title="Перевод или оплата помощнику">
                <Box mb={0.5} style={{ color: '#555' }}>
                  Имя или код платежа
                </Box>
                <Input
                  fluid
                  value={targetStr}
                  placeholder="Иван Иванов или MO-F-6983"
                  onInput={(a, b) => setTarget(readInput(a, b))}
                  onChange={(a, b) => setTarget(readInput(a, b))}
                />
                <Box mt={1} mb={0.5} style={{ color: '#555' }}>
                  Сумма
                </Box>
                <Box style={{ width: 120 }}>
                  <Input
                    fluid
                    value={String(amount)}
                    placeholder="1"
                    onInput={(a, b) => setAmount(readInput(a, b))}
                    onChange={(a, b) => setAmount(readInput(a, b))}
                  />
                </Box>
                <Box mt={1}>
                  <Button
                    icon="exchange-alt"
                    content="Перевод"
                    disabled={!targetStr || amountNum <= 0}
                    onClick={() =>
                      act('transfer', {
                        target: targetStr,
                        amount: amountNum,
                      })
                    }
                  />
                  <Button
                    icon="hand-holding-usd"
                    content="Заплатить помощнику"
                    color="good"
                    disabled={!targetStr || amountNum <= 0}
                    onClick={() =>
                      act('pay_underling', {
                        name: targetStr,
                        amount: amountNum,
                      })
                    }
                  />
                  {debt > 0 && (
                    <Button
                      icon="file-invoice-dollar"
                      content="Погасить долг"
                      color="average"
                      onClick={() =>
                        act('pay_debt', {
                          amount: Math.min(amountNum || debt, debt),
                        })
                      }
                    />
                  )}
                </Box>
              </Section>
            </Stack.Item>

            <Stack.Item grow>
              <Section title="История операций" fill scrollable>
                {history.length === 0 ? (
                  <Box p={1} style={{ color: '#555' }}>
                    Операций пока нет.
                  </Box>
                ) : (
                  <Table>
                    <Table.Row header>
                      <Table.Cell>Сумма</Table.Cell>
                      <Table.Cell>Назначение</Table.Cell>
                    </Table.Row>
                    {[...history].reverse().map((entry, i) => {
                      const money = Number(entry?.adjusted_money) || 0;
                      return (
                        <Table.Row key={i}>
                          <Table.Cell
                            color={money >= 0 ? '' : 'bad'}
                            fontFamily="monospace"
                          >
                            {money >= 0 ? '+' : ''}
                            {money}
                          </Table.Cell>
                          <Table.Cell>{entry?.reason || '—'}</Table.Cell>
                        </Table.Row>
                      );
                    })}
                  </Table>
                )}
              </Section>
            </Stack.Item>
          </>
        )}

        {tab === 1 && (
          <Stack.Item grow>
            <Section title="Сетевой фонд ETF" fill>
              {!etfAvailable ? (
                <Box p={1} style={{ color: '#555' }}>
                  В этой сети нет фонда ETF.
                </Box>
              ) : !etfEnrolled ? (
                <Box p={1} style={{ color: '#555' }}>
                  Вы не участвуете в фонде этой сети.
                  <br />
                  Проведите картой через сетевой считыватель и попросите
                  оператора зарегистрировать вас в фонде.
                </Box>
              ) : (
                <>
                  <Box mb={1}>
                    Паи —{' '}
                    <Box inline fontFamily="monospace">
                      {etfShares.toFixed(4)}
                    </Box>
                    {' · '}Стоимость пая —{' '}
                    <Box inline fontFamily="monospace">
                      {fmtMoney(etfNav)}
                    </Box>
                    {' · '}Стоимость —{' '}
                    <Box inline fontWeight="bold" style={{ color: GREEN }}>
                      {fmtMoney(etfValue)}
                    </Box>
                  </Box>

                  <Box mb={0.5} style={{ color: '#555' }}>
                    Сумма (₡), минимальный взнос {etfMin}
                  </Box>
                  <Box style={{ width: 120 }} mb={1}>
                    <Input
                      fluid
                      value={String(amount)}
                      placeholder="100"
                      onInput={(a, b) => setAmount(readInput(a, b))}
                      onChange={(a, b) => setAmount(readInput(a, b))}
                    />
                  </Box>

                  <Button
                    icon="arrow-down"
                    content="Внести"
                    color="good"
                    disabled={amountNum < etfMin || amountNum > balance}
                    onClick={() => act('etf_deposit', { amount: amountNum })}
                  />
                  <Button
                    icon="arrow-up"
                    content="Снять"
                    color="average"
                    disabled={etfShares <= 0}
                    onClick={() =>
                      act('etf_withdraw', { amount: amountNum || 0 })
                    }
                  />
                  <Button
                    icon="hand-holding-usd"
                    content="Погасить все паи"
                    color="bad"
                    disabled={etfShares <= 0}
                    onClick={() => act('etf_withdraw', { amount: 0 })}
                  />
                  <Button
                    icon="sign-out-alt"
                    content="Выйти из фонда"
                    onClick={() => act('etf_leave')}
                  />
                </>
              )}
            </Section>
          </Stack.Item>
        )}
      </Stack>
    </Box>
  );
};
