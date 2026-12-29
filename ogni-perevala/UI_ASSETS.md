# Внешняя графика интерфейса

| Набор | Решение |
|---|---|
| [Kenney Fantasy UI Borders](https://kenney.nl/assets/fantasy-ui-borders), [копия на GitHub](https://github.com/Tiddybub/2d-assets/tree/HEAD/ui/fantasy-ui-borders) | Выбран. Отдельные рамки для растяжения, CC0, без JavaScript. |
| [RPGUI](https://github.com/RonenNess/RPGUI) | Готовая тема с широким охватом. Требует переопределять больше стилей, чем нужно для одних рамок. |
| [Golden and emerald border](https://github.com/Tiddybub/2d-assets/tree/HEAD/fantasy/oga-golden-and-emerald-border) | Готовая детальная золочёная рама. Исходники весят около 37 КБ PNG или 106 КБ SVG. Декор занимает больше места вокруг текста. |

Из Kenney использованы `PNG/Default/Border/panel-border-026.png` и `panel-border-005.png`. Сохранена прозрачность оригиналов, линии перекрашены в латунь. Встроенные изображения занимают 257 и 213 байт до кодирования Base64, вместе 628 байт в Base64. Автор — Kenney, лицензия [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Другие элементы набора в игру не включены.

Крупная рамка использует узорные углы, кромка кнопки — простые. CSS растягивает стороны и сохраняет углы. Оформление работает из автономного HTML без подключения к GitHub. Браузерная проверка отряда на 1280 и 390 px подтвердила загрузку обеих рамок и отсутствие горизонтального переполнения.
