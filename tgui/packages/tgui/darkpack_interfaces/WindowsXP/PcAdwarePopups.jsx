import { useEffect, useRef, useState } from 'react';
import { Box } from 'tgui-core/components';

const POPUP_WIDTH = 250;
const POPUP_HEIGHT = 130;
const SPAWN_INTERVAL_MS = 2500;
const MAX_POPUPS = 10;

// Shown on every network except SchreckNet
const HUMAN_ADS = [
  {
    title: 'ПОЗДРАВЛЯЕМ!!!',
    body: 'Вы наш миллионный посетитель! Жмите «ДА», чтобы забрать БЕСПЛАТНЫЙ приз!',
    yes: 'ДА!!!',
  },
  {
    title: 'Знакомства рядом с вами',
    body: 'Вас ждут на свидании уже сегодня! Бесплатная регистрация за 30 секунд.',
    yes: 'Познакомиться',
  },
  {
    title: 'Ваш компьютер заражён!',
    body: 'Внимание! Обнаружено 37 вирусов. Срочно скачайте FreeScan Pro.',
    yes: 'Проверить',
  },
  {
    title: 'Аптека со скидками',
    body: 'Без рецепта! Доставим в неприметной упаковке в любую точку мира.',
    yes: 'Заказать',
  },
  {
    title: 'Вы выиграли круиз!',
    body: 'Семь ночей на Багамах! С вас только небольшой сбор за оформление.',
    yes: 'Забрать приз',
  },
  {
    title: 'Зарабатывай $$$ из дома',
    body: 'Молодая мама из вашего района зарабатывает $5000 в неделю. Врачи её НЕНАВИДЯТ!',
    yes: 'Узнать как',
  },
  {
    title: 'БЕСПЛАТНЫЕ рингтоны',
    body: 'Получите 10 полифонических мелодий БЕСПЛАТНО прямо на телефон!',
    yes: 'Скачать',
  },
  {
    title: 'Рефинансирование',
    body: 'Ставки рекордно низкие! Первый взнос может составить $0.',
    yes: 'Подать заявку',
  },
];

// Shown only while connected to SchreckNet
const KINDRED_ADS = [
  {
    title: 'Знакомства рядом с вами',
    body: 'Сородичи рядом хотят встретиться с ВАМИ этой ночью. Пакеты крови не нужны.',
    yes: 'Познакомиться',
  },
  {
    title: 'Аптека со скидками',
    body: 'Короткие клыки? Солнечные ожоги? Доставим незаметно в любую точку мира.',
    yes: 'Заказать',
  },
  {
    title: 'Вы выиграли круиз!',
    body: 'Семь ночей в роскошной каюте без единого окна. Успейте заказать!',
    yes: 'Забрать приз',
  },
  {
    title: 'Зарабатывай $$$ из дома',
    body: 'Местный гуль зарабатывает $5000 в неделю. Старейшины его НЕНАВИДЯТ!',
    yes: 'Узнать как',
  },
  {
    title: 'Ваше убежище раскрыто!',
    body: 'Обнаружено 37 нарушений Маскарада. Срочно скачайте HavenGuard.',
    yes: 'Защитить',
  },
  {
    title: 'Скидки на кукол крови',
    body: 'Свежие, проверенные сосуды без болезней с доставкой на дом. Два по цене одного!',
    yes: 'Заказать',
  },
  {
    title: 'Слишком яркое солнце?',
    body: 'С SunBlock Ultra гуляйте днём без страха! Побочный эффект — пепел.',
    yes: 'Купить',
  },
  {
    title: 'ПОЗДРАВЛЯЕМ!!!',
    body: 'Вы наш миллионный посетитель! Получите Становление БЕСПЛАТНО!',
    yes: 'ДА!!!',
  },
];

export const AdwarePopups = (props) => {
  const { desktopRef, schrecknet } = props;
  const [popups, setPopups] = useState([]);
  const nextId = useRef(1);
  const schrecknetRef = useRef(!!schrecknet);
  schrecknetRef.current = !!schrecknet;

  const makePopup = () => {
    const rect = desktopRef.current?.getBoundingClientRect();
    const width = rect?.width ?? 900;
    const height = rect?.height ?? 600;
    const ads = schrecknetRef.current ? KINDRED_ADS : HUMAN_ADS;
    return {
      id: nextId.current++,
      ad: ads[Math.floor(Math.random() * ads.length)],
      x: Math.floor(Math.random() * Math.max(1, width - POPUP_WIDTH)),
      y: Math.floor(Math.random() * Math.max(1, height - POPUP_HEIGHT)),
    };
  };

  const spawn = (count = 1) => {
    setPopups((prev) => {
      const next = [...prev];
      for (let i = 0; i < count && next.length < MAX_POPUPS; i++) {
        next.push(makePopup());
      }
      return next;
    });
  };

  useEffect(() => {
    spawn();
    const timer = setInterval(() => spawn(), SPAWN_INTERVAL_MS);
    return () => clearInterval(timer);
  }, []);

  useEffect(() => {
    setPopups([]);
  }, [!!schrecknet]);

  const close = (id) => {
    setPopups((prev) => prev.filter((p) => p.id !== id));
    if (Math.random() < 0.5) {
      spawn();
    }
  };

  const accept = (id) => {
    setPopups((prev) => prev.filter((p) => p.id !== id));
    spawn(2);
  };

  return (
    <>
      {popups.map((popup, i) => (
        <Box
          key={popup.id}
          onMouseDown={(e) => e.stopPropagation()}
          style={{
            position: 'absolute',
            left: popup.x,
            top: popup.y,
            width: POPUP_WIDTH,
            height: POPUP_HEIGHT,
            zIndex: 100 + i,
            display: 'flex',
            flexDirection: 'column',
            background: '#ece9d8',
            border: '2px solid #0055ea',
            borderRadius: '6px 6px 0 0',
            boxShadow: '4px 4px 14px rgba(0,0,0,0.5)',
            color: '#000',
          }}
        >
          <Box
            style={{
              flex: '0 0 22px',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              padding: '0 3px 0 6px',
              background:
                'linear-gradient(180deg, #0997ff 0%, #0058ee 8%, #0050ee 40%, #0066ff 88%, #0050d4 100%)',
              color: '#fff',
              fontWeight: 'bold',
              fontSize: 11,
              borderRadius: '4px 4px 0 0',
              userSelect: 'none',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
            }}
          >
            <span>{popup.ad.title}</span>
            <Box
              as="button"
              onClick={() => close(popup.id)}
              style={{
                width: 18,
                height: 18,
                padding: 0,
                lineHeight: '16px',
                border: '1px solid rgba(255,255,255,0.7)',
                borderRadius: 3,
                background:
                  'linear-gradient(180deg, #f07a6e 0%, #e04343 50%, #c62828 100%)',
                color: '#fff',
                fontWeight: 'bold',
                cursor: 'pointer',
              }}
            >
              ✕
            </Box>
          </Box>
          <Box
            style={{
              flex: '1 1 auto',
              padding: '8px 10px',
              fontSize: 11,
              background: '#fff',
              margin: 3,
              border: '1px solid #aca899',
            }}
          >
            {popup.ad.body}
          </Box>
          <Box style={{ padding: '0 6px 6px', textAlign: 'center' }}>
            <Box
              as="button"
              onClick={() => accept(popup.id)}
              style={{
                padding: '3px 14px',
                fontSize: 11,
                fontWeight: 'bold',
                color: '#000',
                background: '#ece9d8',
                border: '1px solid #7f9db9',
                borderRadius: 2,
                cursor: 'pointer',
              }}
            >
              {popup.ad.yes}
            </Box>
          </Box>
        </Box>
      ))}
    </>
  );
};
