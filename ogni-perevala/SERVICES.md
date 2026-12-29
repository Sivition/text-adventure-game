# Внутренние сервисы

Всё работает в браузере в одном index.html. Отдельного сервера, API, аккаунтов и базы данных для запуска нет. Совместный поход использует одно устройство.

| Область | Функции | Ответственность |
|---|---|---|
| Карта | hexStep, hexDist, hexPick, near | Соседство, расстояние, выбор мышью |
| Движение | stepDir, walkTown, stride | Проверки шага, переход, открытие местности |
| Время | tick, advanceWorld, pulse | Расход четвертей ОХ, границы фаз и дня. В паре tick накапливает spent |
| Герой | kit, condition, need, weather | Запасы, состояние, потребности, погода |
| Добыча | byWater, scavengeTerrain, searchOdds, scavenge | Условия участка, вероятность, списания |
| Ремесло | survival, studyCraftMaterial, makeCraft | Инициализация, открытия, изготовление |
| Поселения | settlementsDaily, settlementProduction, villageDay | Оба владельца, выпуск, отношения, события |
| Экономика | npcStep, npcBuy, npcSell, cityDailyProduction, advanceCaravans | Работа жителей, обмен, выпуск и перевозка до 4 клеток в день |
| Бой | encounter, combatStart, combatStrike, combatGuard, combatTrap, combatRetreat, validCombatState | Дорожная засада, намерение, действия, последствия и проверка сохранённого столкновения |
| История | quest, contractWork, arrive | Сюжет, поручения, посещение зданий |
| Интерфейс | render, draw, box, gameCue, syncMusicTheme | Панели, Canvas, диалоги, звук |
| Хранение | save, flushSave, recoverSavedGame, validSaveForLoad | Отложенная запись, контроль и восстановление |

При изменении правил сверяйте и условие доступности кнопки, и обработчик. Для новых карт используйте hexStep с явными размерами.
