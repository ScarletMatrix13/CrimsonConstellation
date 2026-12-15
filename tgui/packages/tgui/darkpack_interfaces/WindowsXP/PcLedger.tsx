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
const RED = '#c62828';
const GREY = '#555';

const fmtMoney = (n) => `${Math.round(Number(n) || 0).toLocaleString()} ₡`;
const fmtPct = (n) => `${((Number(n) || 0) * 100).toFixed(1)}%`;
const fmtAge = (s) => {
  const secs = Math.max(0, Math.round(s));
  return `${Math.floor(secs / 60)} мин ${String(secs % 60).padStart(2, '0')} с`;
};
const toInt = (v) => Math.max(0, parseInt(String(v), 10) || 0);

const AmountInput = ({ value, onChange, width = 100, placeholder = '0' }) => (
  <Box style={{ width }}>
    <Input
      fluid
      value={String(value)}
      placeholder={placeholder}
      onChange={(a, b) => onChange(readInput(a, b))}
    />
  </Box>
);

export const PcLedger = (props, context) => {
  const { act, data = {} } = useProgram(props.programId, context);

  const [creditAmt, setCreditAmt] = useState('');
  const [atmAmt, setAtmAmt] = useState('');
  const [loanAmt, setLoanAmt] = useState('');
  const [loanRate, setLoanRate] = useState('1');
  const [collectAmt, setCollectAmt] = useState('');

  if (data.error) {
    return (
      <Box color="bad" p={2}>
        {String(data.error)}
      </Box>
    );
  }
  if (data.available === false) {
    return (
      <Box p={2} style={{ color: GREY }}>
        В этой сети нет казны.
      </Box>
    );
  }
  if (data.available == null) {
    return (
      <Box p={2} style={{ color: GREY }}>
        Нет данных счёта. Вставьте банковскую карту и снова откройте «Финансы
        сети».
      </Box>
    );
  }

  const can = !!data.can_manage;
  const wealth = data.wealth || {};
  const rows = Array.isArray(wealth.commodity_rows)
    ? wealth.commodity_rows
    : [];
  const atms = Array.isArray(data.atms) ? data.atms : [];
  const pending = Array.isArray(data.pending) ? data.pending : [];
  const loans = Array.isArray(data.loans) ? data.loans : [];
  const owed = Number(data.owed) || 0;
  const limit = Number(data.credit_limit) || 0;
  const balance = Number(data.treasury_balance) || 0;
  const ratePct = Math.min(
    (Number(data.max_rate) || 0.1) * 100,
    Math.max((Number(data.min_rate) || 0.005) * 100, parseFloat(loanRate) || 0),
  );

  return (
    <Box
      p={1}
      style={{ color: '#000', height: '100%', boxSizing: 'border-box' }}
    >
      <Stack fill vertical>
        <Stack.Item>
          <Section title={`Финансы сети — ${data.network_name}`}>
            {!can && (
              <NoticeBox>
                Только чтение. Вы не можете распоряжаться средствами сети.
              </NoticeBox>
            )}
            <Stack>
              <Stack.Item grow>
                Казна —{' '}
                <Box inline fontWeight="bold" style={{ color: GREEN }}>
                  {fmtMoney(balance)}
                </Box>
              </Stack.Item>
              <Stack.Item grow>
                Стоимость активов —{' '}
                <Box inline fontWeight="bold">
                  {fmtMoney(wealth.total)}
                </Box>
              </Stack.Item>
              <Stack.Item grow>
                Долг —{' '}
                <Box
                  inline
                  fontWeight="bold"
                  style={{ color: owed > 0 ? RED : '#000' }}
                >
                  {fmtMoney(owed)}
                </Box>
              </Stack.Item>
            </Stack>
          </Section>
        </Stack.Item>

        <Stack.Item grow>
          <Stack fill>
            <Stack.Item basis="50%">
              <Stack fill vertical>
                <Stack.Item grow>
                  <Section
                    title="Активы"
                    fill
                    scrollable
                    buttons={
                      <Button
                        icon="rotate"
                        content="Обновить"
                        disabled={!can}
                        onClick={() => act('scan')}
                      />
                    }
                  >
                    <Table>
                      <Table.Row>
                        <Table.Cell>Наличные в хранилище</Table.Cell>
                        <Table.Cell textAlign="right">
                          {fmtMoney(wealth.dollars)}
                        </Table.Cell>
                      </Table.Row>
                      <Table.Row>
                        <Table.Cell>Казна за вычетом долга</Table.Cell>
                        <Table.Cell textAlign="right">
                          {fmtMoney(wealth.treasury)}
                        </Table.Cell>
                      </Table.Row>
                      {rows.map((r) => (
                        <Table.Row key={r.ticker}>
                          <Table.Cell style={{ color: GREY }}>
                            {r.units} × {r.name} @ {Number(r.price).toFixed(2)}
                          </Table.Cell>
                          <Table.Cell textAlign="right">
                            {fmtMoney(r.value)}
                          </Table.Cell>
                        </Table.Row>
                      ))}
                      <Table.Row>
                        <Table.Cell>Товары в хранилище</Table.Cell>
                        <Table.Cell textAlign="right">
                          {fmtMoney(wealth.commodity_value)}
                        </Table.Cell>
                      </Table.Row>
                      <Table.Row>
                        <Table.Cell>Фонд ETF</Table.Cell>
                        <Table.Cell textAlign="right">
                          {fmtMoney(wealth.etf)}
                        </Table.Cell>
                      </Table.Row>
                    </Table>
                    <Box mt={1} fontSize="11px" style={{ color: GREY }}>
                      Проверено зон — {wealth.areas || 0}
                      {data.last_scan_ago != null
                        ? ` · проверка ${fmtAge(data.last_scan_ago)} назад`
                        : ' · проверок не было'}
                    </Box>
                  </Section>
                </Stack.Item>

                <Stack.Item>
                  <Section title="Кредитная линия">
                    <Box mb={0.5} style={{ color: GREY }}>
                      Лимит до 100% стоимости активов. Ставка{' '}
                      {fmtPct(data.network_rate)} каждые {data.interest_minutes}{' '}
                      мин. Проценты капитализируются.
                    </Box>
                    <Box mb={0.5}>
                      Доступно <b>{fmtMoney(limit)}</b>
                    </Box>
                    <Stack>
                      <Stack.Item>
                        <AmountInput
                          value={creditAmt}
                          onChange={setCreditAmt}
                        />
                      </Stack.Item>
                      <Stack.Item>
                        <Button
                          content="Макс."
                          disabled={!can || limit <= 0}
                          onClick={() => setCreditAmt(String(limit))}
                        />
                        <Button
                          icon="arrow-down"
                          content="Взять кредит"
                          color="good"
                          disabled={
                            !can ||
                            toInt(creditAmt) <= 0 ||
                            toInt(creditAmt) > limit
                          }
                          onClick={() =>
                            act('borrow', { amount: toInt(creditAmt) })
                          }
                        />
                        <Button
                          icon="arrow-up"
                          content="Погасить"
                          color="average"
                          disabled={!can || owed <= 0 || balance <= 0}
                          onClick={() =>
                            act('repay', { amount: toInt(creditAmt) })
                          }
                        />
                      </Stack.Item>
                    </Stack>
                  </Section>
                </Stack.Item>
              </Stack>
            </Stack.Item>

            <Stack.Item grow>
              <Stack fill vertical>
                <Stack.Item grow>
                  <Section title="Банкоматы" fill scrollable>
                    <Stack mb={1}>
                      <Stack.Item>
                        <AmountInput value={atmAmt} onChange={setAtmAmt} />
                      </Stack.Item>
                      <Stack.Item style={{ color: GREY }} fontSize="11px">
                        Сумма за одно нажатие
                      </Stack.Item>
                    </Stack>
                    {atms.length === 0 && (
                      <Box style={{ color: GREY }}>
                        К сети не подключены банкоматы.
                      </Box>
                    )}
                    <Table>
                      {atms.map((a) => (
                        <Table.Row key={a.ref}>
                          <Table.Cell>
                            {a.name}
                            <Box fontSize="11px" style={{ color: GREY }}>
                              {a.area} · {fmtMoney(a.cash)}
                            </Box>
                          </Table.Cell>
                          <Table.Cell textAlign="right">
                            <Button
                              content="Пополнить"
                              disabled={!can || toInt(atmAmt) <= 0}
                              onClick={() =>
                                act('fill_atm', {
                                  ref: a.ref,
                                  amount: toInt(atmAmt),
                                })
                              }
                            />
                            <Button
                              content="Снять"
                              disabled={
                                !can || toInt(atmAmt) <= 0 || a.cash <= 0
                              }
                              onClick={() =>
                                act('drain_atm', {
                                  ref: a.ref,
                                  amount: toInt(atmAmt),
                                })
                              }
                            />
                          </Table.Cell>
                        </Table.Row>
                      ))}
                    </Table>
                  </Section>
                </Stack.Item>

                <Stack.Item grow>
                  <Section title="Займы" fill scrollable>
                    <Box mb={0.5} style={{ color: GREY }}>
                      Отсканируйте карту на кредитном терминале, чтобы она
                      появилась здесь.
                    </Box>
                    <Stack mb={1}>
                      <Stack.Item>
                        <AmountInput
                          value={loanAmt}
                          onChange={setLoanAmt}
                          placeholder="Сумма"
                        />
                      </Stack.Item>
                      <Stack.Item>
                        <AmountInput
                          value={loanRate}
                          onChange={setLoanRate}
                          width={60}
                          placeholder="%"
                        />
                      </Stack.Item>
                      <Stack.Item style={{ color: GREY }} fontSize="11px">
                        % за {data.interest_minutes} мин
                      </Stack.Item>
                    </Stack>
                    {pending.length > 0 && (
                      <Table>
                        {pending.map((p) => (
                          <Table.Row key={p.account_id}>
                            <Table.Cell>
                              {p.holder}
                              <Box fontSize="11px" style={{ color: GREY }}>
                                истекает через {fmtAge(p.remaining)}
                              </Box>
                            </Table.Cell>
                            <Table.Cell textAlign="right">
                              <Button
                                content="Выдать"
                                color="good"
                                disabled={
                                  !can ||
                                  p.has_loan ||
                                  toInt(loanAmt) <= 0 ||
                                  toInt(loanAmt) > balance
                                }
                                tooltip={
                                  p.has_loan ? 'Уже есть открытый заём' : null
                                }
                                onClick={() =>
                                  act('issue_loan', {
                                    account_id: p.account_id,
                                    amount: toInt(loanAmt),
                                    rate: ratePct / 100,
                                  })
                                }
                              />
                            </Table.Cell>
                          </Table.Row>
                        ))}
                      </Table>
                    )}
                    {loans.length > 0 && (
                      <Box mt={1}>
                        <Box bold mb={0.5}>
                          Открытые займы
                        </Box>
                        <Stack mb={0.5}>
                          <Stack.Item>
                            <AmountInput
                              value={collectAmt}
                              onChange={setCollectAmt}
                              placeholder="Взыскать"
                            />
                          </Stack.Item>
                        </Stack>
                        <Table>
                          {loans.map((l) => (
                            <Table.Row key={l.account_id}>
                              <Table.Cell>
                                {l.holder}
                                <Box fontSize="11px" style={{ color: GREY }}>
                                  должен {fmtMoney(l.owed)} из{' '}
                                  {fmtMoney(l.principal)} · {fmtPct(l.rate)}
                                </Box>
                              </Table.Cell>
                              <Table.Cell textAlign="right">
                                <Button
                                  content="Взыскать"
                                  disabled={
                                    !can ||
                                    !l.card_published ||
                                    toInt(collectAmt) <= 0
                                  }
                                  tooltip={
                                    l.card_published
                                      ? null
                                      : 'Нужна зарегистрированная карта заёмщика'
                                  }
                                  onClick={() =>
                                    act('collect', {
                                      account_id: l.account_id,
                                      amount: toInt(collectAmt),
                                    })
                                  }
                                />
                                <Button
                                  content="Простить долг"
                                  color="bad"
                                  disabled={!can}
                                  onClick={() =>
                                    act('forgive', { account_id: l.account_id })
                                  }
                                />
                              </Table.Cell>
                            </Table.Row>
                          ))}
                        </Table>
                      </Box>
                    )}
                  </Section>
                </Stack.Item>
              </Stack>
            </Stack.Item>
          </Stack>
        </Stack.Item>
      </Stack>
    </Box>
  );
};
