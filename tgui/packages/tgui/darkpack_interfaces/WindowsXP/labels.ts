// Keep the values shared with DM intact when displaying roles and printer states.
const roles = new Map([
  ['Master', 'Владелец'],
  ['Admin', 'Администратор'],
  ['User', 'Пользователь'],
  ['Guest', 'Гость'],
]);

const printerStates = new Map([
  ['Ready', 'Готов'],
  ['No network', 'Нет сети'],
  ['No printer', 'Нет принтера'],
  ['Out of paper', 'Нет бумаги'],
  ['No printer with enough paper', 'Нет принтера с нужным запасом бумаги'],
]);

export const roleName = (role: string) => roles.get(role) ?? role;

export const printerStatus = (status: string) =>
  printerStates.get(status) ?? status ?? 'Неизвестно';
