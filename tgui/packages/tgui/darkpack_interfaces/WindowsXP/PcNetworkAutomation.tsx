import { useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Input,
  NumberInput,
  Section,
  Stack,
} from 'tgui-core/components';
import { useProgram } from './useProgram';

const TRIGGER_TYPES = [
  { value: 'device', displayText: 'Событие устройства' },
  { value: 'timer', displayText: 'Каждые N секунд' },
  { value: 'mail', displayText: 'Письмо на адрес' },
];

const STEP_TYPES = [
  { value: 'action', displayText: 'Выполнить действие' },
  { value: 'read_var', displayText: 'Считать показание' },
  { value: 'wait', displayText: 'Подождать' },
  { value: 'mail', displayText: 'Отправить письмо' },
  { value: 'set_var', displayText: 'Задать переменную' },
];

const VAR_CONDS = [
  { value: 'var_equals', displayText: 'переменная равна' },
  { value: 'var_not_equals', displayText: 'переменная не равна' },
  { value: 'compare', displayText: 'сравнить значение' },
];
const MAIL_CONDS = [
  { value: 'mail_from', displayText: 'письмо от' },
  { value: 'mail_subject_contains', displayText: 'тема содержит' },
  { value: 'mail_body_contains', displayText: 'текст содержит' },
];

const COMPARE_SOURCES = [
  { value: 'var', displayText: 'переменная' },
  { value: 'event', displayText: 'данные события' },
  { value: 'device', displayText: 'показание устройства' },
];
const COMPARE_OPS = [
  { value: 'eq', displayText: '=' },
  { value: 'neq', displayText: '!=' },
  { value: 'gt', displayText: '>' },
  { value: 'lt', displayText: '<' },
  { value: 'gte', displayText: '>=' },
  { value: 'lte', displayText: '<=' },
];

const emptyDraft = () => ({
  name: 'Новое правило',
  cooldown: 1,
  trigger: {
    type: 'device',
    device: '',
    trigger_id: '',
    seconds: 60,
    address: '',
  },
  conditions: [] as any[],
  steps: [] as any[],
});

type RuleDropdownProps = {
  options: { value: string; displayText: string }[];
  selected: string;
  placeholder?: string;
  onSelected: (value: string) => void;
};

const RuleDropdown = (props: RuleDropdownProps) => (
  <Dropdown
    {...props}
    width="100%"
    displayText={
      props.options.find((item) => item.value === props.selected)
        ?.displayText ?? props.placeholder
    }
  />
);

const Block = (props: { color: string; label: string; children?: any }) => (
  <Box
    mb={1}
    p={1}
    style={{
      borderLeft: `4px solid ${props.color}`,
      background: 'rgba(0,0,0,0.15)',
    }}
  >
    <Box bold mb={0.5} color={props.color}>
      {props.label}
    </Box>
    {props.children}
  </Box>
);

export const PcNetworkAutomation = (
  props: { programId: string },
  context?: unknown,
) => {
  const { act, data } = useProgram(props.programId, context);
  const devices: any[] = data.devices || [];
  const rules: any[] = data.rules || [];
  const vars = data.vars || {};
  const canCreate = !!data.can_create;

  const [draft, setDraft] = useState(emptyDraft());
  const patch = (p: any) => setDraft({ ...draft, ...p });
  const patchTrigger = (p: any) =>
    patch({ trigger: { ...draft.trigger, ...p } });
  const patchItem = (key: 'conditions' | 'steps', i: number, p: any) =>
    patch({ [key]: draft[key].map((x, j) => (j === i ? { ...x, ...p } : x)) });
  const removeItem = (key: 'conditions' | 'steps', i: number) =>
    patch({ [key]: draft[key].filter((_, j) => j !== i) });

  const triggerDevices = devices.filter((d) => d.triggers.length > 0);
  const actionDevices = devices.filter((d) => d.actions.length > 0);
  const variableDevices = devices.filter((d) => d.variables?.length > 0);
  const deviceOptions = (list: any[]) =>
    list.map((d) => ({ value: d.ref, displayText: d.name }));

  const usedDeviceRefs = new Set<string>([
    ...draft.conditions
      .filter((c) => c.type === 'compare' && c.source === 'device' && c.device)
      .map((c) => c.device),
    ...draft.steps
      .filter((s) => s.type === 'read_var' && s.device)
      .map((s) => s.device),
    ...rules.flatMap((r) => r.devices || []),
  ]);
  const shownReadingDevices = variableDevices.filter((d) =>
    usedDeviceRefs.has(d.ref),
  );

  const selTrigDevice = devices.find((d) => d.ref === draft.trigger.device);
  const selTrig = selTrigDevice?.triggers.find(
    (t) => t.id === draft.trigger.trigger_id,
  );
  const payloadNames: string[] =
    draft.trigger.type === 'device' ? selTrig?.payload || [] : [];
  const payloadOptions = payloadNames.map((n) => ({
    value: n,
    displayText: n,
  }));
  const readingOptions = (dev: any) =>
    (dev?.variables || []).map((v) => ({
      value: v.id,
      displayText: v.allowed ? v.name : `${v.name} [нет доступа]`,
    }));
  const condOptions =
    draft.trigger.type === 'mail' ? [...VAR_CONDS, ...MAIL_CONDS] : VAR_CONDS;

  return (
    <Stack fill>
      <Stack.Item basis="38%">
        <Section title="Активные правила" fill scrollable>
          {rules.length === 0 && <Box>Правил пока нет.</Box>}
          {rules.map((r) => (
            <Box
              key={r.id}
              p={1}
              mb={0.5}
              style={{ borderBottom: '1px solid #444' }}
            >
              <Box bold color={r.enabled ? 'good' : 'bad'}>
                {r.name} {r.running && '(выполняется)'}
              </Box>
              <Box fontSize="11px">
                {r.summary} · шагов — {r.steps} · владелец — {r.owner} ·
                последний запуск — {r.last_fired}
              </Box>
              {!!r.can_manage && (
                <Box mt={0.5}>
                  <Button onClick={() => act('toggle_rule', { id: r.id })}>
                    {r.enabled ? 'Выключить' : 'Включить'}
                  </Button>
                  <Button onClick={() => act('test_rule', { id: r.id })}>
                    Проверить
                  </Button>
                  <Button
                    color="bad"
                    onClick={() => act('delete_rule', { id: r.id })}
                  >
                    Удалить
                  </Button>
                </Box>
              )}
            </Box>
          ))}
          {Object.keys(vars).length > 0 && (
            <Box mt={1}>
              <Box bold>Переменные</Box>
              {Object.entries(vars).map(([k, v]) => (
                <Box key={k} fontSize="11px">
                  {k} = {String(v)}
                </Box>
              ))}
            </Box>
          )}
          {shownReadingDevices.length > 0 && (
            <Box mt={1}>
              <Box bold>Показания устройств</Box>
              {shownReadingDevices.map((d) => (
                <Box key={d.ref} mb={0.5}>
                  <Box fontSize="11px" bold>
                    {d.name}
                  </Box>
                  {d.variables.map((v) => (
                    <Box key={v.id} ml={1} fontSize="11px">
                      {v.name} ={' '}
                      {v.allowed ? String(v.value ?? '-') : '[нет доступа]'}
                    </Box>
                  ))}
                </Box>
              ))}
            </Box>
          )}
        </Section>
      </Stack.Item>

      <Stack.Item grow>
        <Section title="Редактор правил" fill scrollable>
          {!canCreate && (
            <Box color="bad" mb={1}>
              Для создания правил войдите с нужными правами.
            </Box>
          )}
          <Input
            fluid
            value={draft.name}
            maxLength={40}
            onChange={(v: string) => patch({ name: v })}
          />

          <Block color="#e6a817" label="КОГДА">
            <RuleDropdown
              options={TRIGGER_TYPES}
              selected={draft.trigger.type}
              onSelected={(v: string) => patchTrigger({ type: v })}
            />
            {draft.trigger.type === 'device' && (
              <Stack vertical mt={0.5}>
                <Stack.Item>
                  <RuleDropdown
                    placeholder="Устройство…"
                    options={deviceOptions(triggerDevices)}
                    selected={draft.trigger.device}
                    onSelected={(v: string) =>
                      patchTrigger({ device: v, trigger_id: '' })
                    }
                  />
                </Stack.Item>
                <Stack.Item>
                  <RuleDropdown
                    placeholder="Событие…"
                    options={(selTrigDevice?.triggers || []).map((t) => ({
                      value: t.id,
                      displayText: t.name,
                    }))}
                    selected={draft.trigger.trigger_id}
                    onSelected={(v: string) => patchTrigger({ trigger_id: v })}
                  />
                </Stack.Item>
              </Stack>
            )}
            {draft.trigger.type === 'timer' && (
              <Box mt={0.5}>
                Интервал{' '}
                <NumberInput
                  value={draft.trigger.seconds}
                  minValue={5}
                  maxValue={3600}
                  step={5}
                  onChange={(v: number) => patchTrigger({ seconds: v })}
                />{' '}
                с
              </Box>
            )}
            {draft.trigger.type === 'mail' && (
              <Box mt={0.5}>
                <Input
                  fluid
                  placeholder="address@network"
                  value={draft.trigger.address}
                  onChange={(v: string) => patchTrigger({ address: v })}
                />
              </Box>
            )}
            <Box mt={0.5}>
              Пауза между запусками{' '}
              <NumberInput
                value={draft.cooldown}
                minValue={1}
                maxValue={600}
                step={1}
                onChange={(v: number) => patch({ cooldown: v })}
              />{' '}
              с
            </Box>
          </Block>

          <Block color="#4c97ff" label="ЕСЛИ (все условия)">
            {draft.conditions.map((c, i) => {
              const condDev = devices.find((d) => d.ref === c.device);
              return (
                <Box
                  key={i}
                  mb={1}
                  p={1}
                  style={{
                    background: 'rgba(0,0,0,0.2)',
                    border: '1px solid #444',
                  }}
                >
                  <Stack vertical>
                    <Stack.Item>
                      <RuleDropdown
                        options={condOptions}
                        selected={c.type}
                        onSelected={(v: string) =>
                          patchItem(
                            'conditions',
                            i,
                            v === 'compare'
                              ? {
                                  type: v,
                                  source: 'var',
                                  op: 'eq',
                                  key: '',
                                  device: '',
                                }
                              : { type: v },
                          )
                        }
                      />
                    </Stack.Item>
                    {c.type === 'compare' && (
                      <>
                        <Stack.Item>
                          <RuleDropdown
                            options={COMPARE_SOURCES}
                            selected={c.source}
                            onSelected={(v: string) =>
                              patchItem('conditions', i, {
                                source: v,
                                key: '',
                                device: '',
                              })
                            }
                          />
                        </Stack.Item>
                        {c.source === 'var' && (
                          <Stack.Item>
                            <Input
                              fluid
                              placeholder="переменная"
                              value={c.key || ''}
                              onChange={(v: string) =>
                                patchItem('conditions', i, { key: v })
                              }
                            />
                          </Stack.Item>
                        )}
                        {c.source === 'event' && (
                          <Stack.Item>
                            <RuleDropdown
                              placeholder="Данные…"
                              options={payloadOptions}
                              selected={c.key}
                              onSelected={(v: string) =>
                                patchItem('conditions', i, { key: v })
                              }
                            />
                          </Stack.Item>
                        )}
                        {c.source === 'device' && (
                          <>
                            <Stack.Item>
                              <RuleDropdown
                                placeholder="Устройство…"
                                options={deviceOptions(variableDevices)}
                                selected={c.device}
                                onSelected={(v: string) =>
                                  patchItem('conditions', i, {
                                    device: v,
                                    key: '',
                                  })
                                }
                              />
                            </Stack.Item>
                            <Stack.Item>
                              <RuleDropdown
                                placeholder="Показание…"
                                options={readingOptions(condDev)}
                                selected={c.key}
                                onSelected={(v: string) =>
                                  patchItem('conditions', i, { key: v })
                                }
                              />
                            </Stack.Item>
                          </>
                        )}
                        <Stack.Item>
                          <RuleDropdown
                            options={COMPARE_OPS}
                            selected={c.op}
                            onSelected={(v: string) =>
                              patchItem('conditions', i, { op: v })
                            }
                          />
                        </Stack.Item>
                      </>
                    )}
                    {c.type.startsWith('var_') && (
                      <Stack.Item>
                        <Input
                          fluid
                          placeholder="переменная"
                          value={c.key || ''}
                          onChange={(v: string) =>
                            patchItem('conditions', i, { key: v })
                          }
                        />
                      </Stack.Item>
                    )}
                    <Stack.Item>
                      <Input
                        fluid
                        placeholder="значение"
                        value={c.value || ''}
                        onChange={(v: string) =>
                          patchItem('conditions', i, { value: v })
                        }
                      />
                    </Stack.Item>
                    <Stack.Item>
                      <Button
                        fluid
                        color="bad"
                        icon="times"
                        content="Удалить условие"
                        onClick={() => removeItem('conditions', i)}
                      />
                    </Stack.Item>
                  </Stack>
                </Box>
              );
            })}
            <Button
              icon="plus"
              disabled={draft.conditions.length >= 5}
              onClick={() =>
                patch({
                  conditions: [
                    ...draft.conditions,
                    { type: 'var_equals', key: '', value: '' },
                  ],
                })
              }
            >
              Добавить условие
            </Button>
          </Block>

          <Block color="#59c059" label="ТО">
            {draft.steps.map((s, i) => {
              const stepDev = devices.find((d) => d.ref === s.device);
              return (
                <Box
                  key={i}
                  mb={1}
                  p={1}
                  style={{
                    background: 'rgba(0,0,0,0.2)',
                    border: '1px solid #444',
                  }}
                >
                  <Stack vertical>
                    <Stack.Item>
                      <RuleDropdown
                        options={STEP_TYPES}
                        selected={s.type}
                        onSelected={(v: string) =>
                          patchItem('steps', i, { type: v })
                        }
                      />
                    </Stack.Item>
                    {s.type === 'action' && (
                      <>
                        <Stack.Item>
                          <RuleDropdown
                            placeholder="Устройство…"
                            options={deviceOptions(actionDevices)}
                            selected={s.device}
                            onSelected={(v: string) =>
                              patchItem('steps', i, {
                                device: v,
                                action_id: '',
                              })
                            }
                          />
                        </Stack.Item>
                        <Stack.Item>
                          <RuleDropdown
                            placeholder="Действие…"
                            options={(stepDev?.actions || []).map((a) => ({
                              value: a.id,
                              displayText: a.allowed
                                ? a.name
                                : `${a.name} [нет доступа]`,
                            }))}
                            selected={s.action_id}
                            onSelected={(v: string) =>
                              patchItem('steps', i, { action_id: v })
                            }
                          />
                        </Stack.Item>
                      </>
                    )}
                    {s.type === 'read_var' && (
                      <>
                        <Stack.Item>
                          <RuleDropdown
                            placeholder="Устройство…"
                            options={deviceOptions(variableDevices)}
                            selected={s.device}
                            onSelected={(v: string) =>
                              patchItem('steps', i, { device: v, var_id: '' })
                            }
                          />
                        </Stack.Item>
                        <Stack.Item>
                          <RuleDropdown
                            placeholder="Показание…"
                            options={readingOptions(stepDev)}
                            selected={s.var_id}
                            onSelected={(v: string) =>
                              patchItem('steps', i, { var_id: v })
                            }
                          />
                        </Stack.Item>
                        <Stack.Item>
                          <Input
                            fluid
                            placeholder="сохранить в переменную"
                            value={s.key || ''}
                            onChange={(v: string) =>
                              patchItem('steps', i, { key: v })
                            }
                          />
                        </Stack.Item>
                      </>
                    )}
                    {s.type === 'wait' && (
                      <Stack.Item>
                        <NumberInput
                          value={s.seconds || 1}
                          minValue={1}
                          maxValue={60}
                          step={1}
                          onChange={(v: number) =>
                            patchItem('steps', i, { seconds: v })
                          }
                        />{' '}
                        с
                      </Stack.Item>
                    )}
                    {s.type === 'mail' && (
                      <>
                        <Stack.Item>
                          <Input
                            fluid
                            placeholder="кому"
                            value={s.to || ''}
                            onChange={(v: string) =>
                              patchItem('steps', i, { to: v })
                            }
                          />
                        </Stack.Item>
                        <Stack.Item>
                          <Input
                            fluid
                            placeholder="тема"
                            value={s.subject || ''}
                            onChange={(v: string) =>
                              patchItem('steps', i, { subject: v })
                            }
                          />
                        </Stack.Item>
                        <Stack.Item>
                          <Input
                            fluid
                            placeholder="текст"
                            value={s.body || ''}
                            onChange={(v: string) =>
                              patchItem('steps', i, { body: v })
                            }
                          />
                        </Stack.Item>
                      </>
                    )}
                    {s.type === 'set_var' && (
                      <>
                        <Stack.Item>
                          <Input
                            fluid
                            placeholder="переменная"
                            value={s.key || ''}
                            onChange={(v: string) =>
                              patchItem('steps', i, { key: v })
                            }
                          />
                        </Stack.Item>
                        <Stack.Item>
                          <Input
                            fluid
                            placeholder="значение"
                            value={s.value || ''}
                            onChange={(v: string) =>
                              patchItem('steps', i, { value: v })
                            }
                          />
                        </Stack.Item>
                      </>
                    )}
                    <Stack.Item>
                      <Button
                        fluid
                        color="bad"
                        icon="times"
                        content="Удалить шаг"
                        onClick={() => removeItem('steps', i)}
                      />
                    </Stack.Item>
                  </Stack>
                </Box>
              );
            })}
            <Button
              icon="plus"
              disabled={draft.steps.length >= 10}
              onClick={() =>
                patch({
                  steps: [
                    ...draft.steps,
                    { type: 'action', device: '', action_id: '' },
                  ],
                })
              }
            >
              Добавить шаг
            </Button>
            <Box mt={0.5} fontSize="11px">
              В текстовых полях можно использовать {'{var.name}'}
              {payloadNames.map((n) => ` {event.${n}}`)}
            </Box>
          </Block>

          <Button
            color="good"
            icon="save"
            disabled={!canCreate}
            onClick={() => act('save_rule', { rule: JSON.stringify(draft) })}
          >
            Сохранить и включить
          </Button>
          <Button onClick={() => setDraft(emptyDraft())}>Очистить</Button>
        </Section>
      </Stack.Item>
    </Stack>
  );
};
