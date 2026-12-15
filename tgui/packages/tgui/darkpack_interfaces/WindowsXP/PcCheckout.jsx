import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  NoticeBox,
  Section,
  Stack,
  Table,
  Tabs,
} from 'tgui-core/components';
import { useProgram } from './useProgram';

const readInput = (a, b) => {
  if (typeof a === 'string' || typeof a === 'number') return String(a);
  if (typeof b === 'string' || typeof b === 'number') return String(b);
  if (a && typeof a === 'object' && a.target != null)
    return String(a.target.value ?? '');
  return '';
};

const Pager = ({ page, count, onPage }) => (
  <Box textAlign="center" mt={1}>
    <Button
      icon="chevron-left"
      disabled={page <= 1}
      onClick={() => onPage(page - 1)}
    />
    <Box inline mx={1}>
      Страница {page} / {count}
    </Box>
    <Button
      icon="chevron-right"
      disabled={page >= count}
      onClick={() => onPage(page + 1)}
    />
  </Box>
);

export const PcCheckout = (props, context) => {
  const { act, data } = useProgram(props.programId, context);
  const lib = data.checkout || data;

  const [tab, setTab] = useState('inventory');
  const [borrower, setBorrower] = useState('');
  const [minutes, setMinutes] = useState('30');

  if (lib.can_manage === false) {
    return (
      <NoticeBox danger>Для учёта выдачи нужны права библиотекаря.</NoticeBox>
    );
  }

  const inventory = Array.isArray(lib.inventory) ? lib.inventory : [];
  const checkouts = Array.isArray(lib.checkouts) ? lib.checkouts : [];

  return (
    <Stack fill vertical>
      <Stack.Item>
        <Tabs>
          <Tabs.Tab
            selected={tab === 'inventory'}
            onClick={() => setTab('inventory')}
          >
            Фонд
          </Tabs.Tab>
          <Tabs.Tab
            selected={tab === 'checkouts'}
            onClick={() => setTab('checkouts')}
          >
            На руках ({checkouts.length ? '*' : '0'})
          </Tabs.Tab>
        </Tabs>
      </Stack.Item>

      {!!lib.status && (
        <Stack.Item>
          <NoticeBox info>{lib.status}</NoticeBox>
        </Stack.Item>
      )}

      {tab === 'inventory' && (
        <>
          <Stack.Item grow>
            <Section
              fill
              scrollable
              title="Книги на полках"
              buttons={
                <Button icon="sync" onClick={() => act('rescan')}>
                  Проверить полки
                </Button>
              }
            >
              {inventory.length === 0 ? (
                <Box>В фонде нет книг.</Box>
              ) : (
                <Table>
                  <Table.Row header>
                    <Table.Cell>Название</Table.Cell>
                    <Table.Cell>Автор</Table.Cell>
                    <Table.Cell collapsing />
                  </Table.Row>
                  {inventory.map((book) => (
                    <Table.Row key={book.ref}>
                      <Table.Cell>{book.title}</Table.Cell>
                      <Table.Cell>{book.author}</Table.Cell>
                      <Table.Cell collapsing>
                        <Button
                          compact
                          icon="hand-holding"
                          selected={lib.selected_ref === book.ref}
                          disabled={book.on_loan}
                          tooltip={book.on_loan ? 'Уже выдана' : undefined}
                          onClick={() => act('select', { ref: book.ref })}
                        >
                          Выбрать
                        </Button>
                        <Button
                          compact
                          icon="trash"
                          color="bad"
                          tooltip="Исключить из фонда"
                          onClick={() =>
                            act('inventory_remove', { ref: book.ref })
                          }
                        />
                      </Table.Cell>
                    </Table.Row>
                  ))}
                </Table>
              )}
              <Pager
                page={lib.inventory_page || 1}
                count={lib.inventory_page_count || 1}
                onPage={(p) => act('inventory_page', { page: p })}
              />
            </Section>
          </Stack.Item>

          <Stack.Item>
            <Section title="Выдать">
              {lib.selected_title ? (
                <Stack align="center">
                  <Stack.Item grow>
                    <Box bold>{lib.selected_title}</Box>
                  </Stack.Item>
                  <Stack.Item width="160px">
                    <Input
                      fluid
                      value={borrower}
                      placeholder="Читатель"
                      onInput={(a, b) => setBorrower(readInput(a, b))}
                      onChange={(a, b) => setBorrower(readInput(a, b))}
                    />
                  </Stack.Item>
                  <Stack.Item width="70px">
                    <Input
                      fluid
                      value={minutes}
                      placeholder="Мин."
                      onInput={(a, b) => setMinutes(readInput(a, b))}
                      onChange={(a, b) => setMinutes(readInput(a, b))}
                    />
                  </Stack.Item>
                  <Stack.Item>
                    <Button
                      icon="check"
                      onClick={() => {
                        act('checkout', { loaned_to: borrower, minutes });
                        setBorrower('');
                      }}
                    >
                      Выдать
                    </Button>
                    <Button
                      icon="times"
                      onClick={() => act('clear_selection')}
                    />
                  </Stack.Item>
                </Stack>
              ) : (
                <Box>Выберите книгу выше или отсканируйте штрихкод.</Box>
              )}
            </Section>
          </Stack.Item>
        </>
      )}

      {tab === 'checkouts' && (
        <Stack.Item grow>
          <Section fill scrollable title="Выданные книги">
            {checkouts.length === 0 ? (
              <Box>Все книги на месте.</Box>
            ) : (
              <Table>
                <Table.Row header>
                  <Table.Cell>Читатель</Table.Cell>
                  <Table.Cell>Название</Table.Cell>
                  <Table.Cell>Срок возврата</Table.Cell>
                  <Table.Cell collapsing />
                </Table.Row>
                {checkouts.map((loan) => (
                  <Table.Row key={loan.ref}>
                    <Table.Cell>{loan.borrower}</Table.Cell>
                    <Table.Cell>{loan.title}</Table.Cell>
                    <Table.Cell color={loan.overdue ? 'bad' : 'good'}>
                      {loan.overdue
                        ? 'ПРОСРОЧЕНО'
                        : `${loan.due_in_minutes} мин`}
                    </Table.Cell>
                    <Table.Cell collapsing>
                      <Button
                        compact
                        icon="undo"
                        onClick={() => act('checkin', { ref: loan.ref })}
                      >
                        Принять
                      </Button>
                    </Table.Cell>
                  </Table.Row>
                ))}
              </Table>
            )}
            <Pager
              page={lib.checkout_page || 1}
              count={lib.checkout_page_count || 1}
              onPage={(p) => act('checkout_page', { page: p })}
            />
          </Section>
        </Stack.Item>
      )}
    </Stack>
  );
};
