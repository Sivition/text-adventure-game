# Огни Перевала · Godot 0.2.0
Репозиторий Sivition/text-adventure-game, main. Открывать project.godot из этой папки. До разделения механик — ab28160f. Точка входа main.tscn → scripts/main.gd. Карта в board.gd, фон в skyline.gd, эффекты в effects.gd. Интерфейс вызывает scripts/journey.gd. Правила в scripts/services не обращаются к узлам UI. Сервисы получают экземпляр Journey первым параметром и используют общее состояние. Формат версии 1 и резервные копии обслуживает storage.gd.

## Контракты Journey
| Файл | Вход → результат | Допустимые изменения state |
|---|---|---|
| movement.gd | walk(to:int), passage() → String | p, local, time, stamina, tired, seen. Шаг в городе бесплатный |
| clock.gd | ap() → int | чтение, 4 единицы на ОХ, 32 на фазу |
| exploration.gd | shore() → bool, reveal() → без результата | только reveal расширяет seen |
| water.gd | skill(), chance() → int, forage(direct:bool), boil(), drink() → String | поиск расходует время и может изменить stamina, thirst, searches, practice, dirty и генератор случайных чисел. Кипячение меняет wood, dirty, water. Питьё меняет water, thirst |
| camp.gd | rest() → String | time, stamina, tired, thirst |
| wood.gd | gather() → String | harvest, time, stamina, wood. Лимит на клетку и сутки |

## Проверка из этой папки
    godot --headless --editor --import
    godot --headless --script tests/smoke.gd
    godot --headless --script tests/contracts.gd

Проверять число ошибок и код возврата. Эталон tests/contracts.json получен на ab28160f с seed 123. Он фиксирует аргументы, ответ и изменённые поля 17 последовательных вызовов. Тест сравнивает нормализованный JSON, чтобы версии Godot одинаково проверяли числа и пустые словари. При добавлении механики проверять успех и отказ. Не заменять эталон автоматически. Сборка Windows и Android выполняется в .github/workflows/ogni-godot.yml на Godot 4.4.1.
## Передача работы
Разделены шесть служб, сохранены вызовы Journey. Проверки панели охватывают шесть кнопок при базовой ширине 960. Импорт, smoke и контракты проверены локально на Godot 4.4.1 (версия CI) и 4.8. Подробная очередь ведётся в TASKS.md. Текущий следующий шаг — проверить результат workflow Windows и Android и панель на узких и широких экранах, затем отделить вычисление доступности действий от main.gd с тестами на совпадение с правилами сервисов. Прогресс старого HTML не считать готовностью функций Godot.
