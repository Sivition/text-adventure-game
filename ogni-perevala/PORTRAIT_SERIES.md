# Первая серия портретов · Луняр

Мир 424242 используется как опорная сцена. Луняр стоит на клетке 252 рядом с начальным маршрутом. Имена, занятия, черты и UID ниже взяты из игры после генерации этого мира.

| UID | Житель | Композиция |
|---|---|---|
| 252-0 | Рада Вьюга, торговец, предпочитает одиночество | Прямой спокойный взгляд из тени навеса. Высокий бирюзовый ворот и бронзовые весы у края кадра. Тёплая охра ткани выделяет лицо. |
| 252-2 | Север Стриж, кузнец, быстро заживляет раны | Широкие плечи в три четверти, короткие волосы, след старого ожога на руке. Кожаный передник и рассеянный оранжевый свет кузни. |
| 252-3 | Ида Вьюга, летописец, боится высоты | Лицо над раскрытой книгой на низком рабочем столе. Пальцы в чернилах, светлый ворот и приглушённый цвет сливовой ткани. |
| 252-5 | Ника Тёрн, трактирщик, страдает морской болезнью | Открытый взгляд и лёгкая улыбка в дверях трактира. Широкий рукав, деревянная кружка и медовый свет окна. |

Коллекция рисуется как иллюстрации для одной настольной игры. Основной мягкий свет идёт сверху слева. У каждой фигуры своя поза, форма одежды и цветовая доминанта. Реквизит остаётся по краям, чтобы компактная обрезка сохраняла лицо.

## Вторая серия · жители перевала

Художественная задача — заметить выражение лица ещё до выбора реплики. Тёплая кромка от свечи, холодный свет из окон, взгляд на игрока и разные силуэты связывают таверну, торговлю и личные беседы. Мужская серия перерисована по женской для согласованного света. Иллюстрации полностью одеты. На них изображены взрослые.

- Встроенный ImageGen создал две таблицы по 4 × 3 портрета. В файле `index.html` они находятся в стилях `.series-dawn` и `.series-dusk`. Каждый WebP имеет размер 640 × 480, на одну ячейку приходится 160 × 160. Для упаковки использовался libwebp через FFmpeg с качеством 44 и степенью сжатия 6. Внешних изображений при запуске нет.
- У четырёх персонажей Луняра сохранены исходные рисунки, упакованные для отображения в карточке в 208 × 260 с качеством 64. Исходные WebP 400 × 500 доступны в истории Git до этого изменения. Итоговый вес изображений составляет 31 148 + 46 532 + 54 296 = 131 976 байт до кодирования base64. Раньше только первая серия занимала 132 780 байт.
- В `residentPortrait` сначала проверяется пара из номера мира и UID первой серии. Для остальных взрослых `portraitNumber` использует список имён, возрастные группы 18–32, 33–48 и от 49, профессию и номер поселения. При совпадении выбирается свободное лицо своей группы, затем ближайшей. В других городах рисунок может встретиться снова. Назначение не меняет счётчик случайных чисел и формат JSON. Для незнакомого имени или возраста до 18 лет остаётся стилизованная иллюстрация SVG.
- В карточке показаны возраст и место. Доверие и недоверие помечены текстом. При нуле полоска пуста. Одно и то же лицо появляется на улице, в здании, у прилавка и в личной истории. Проверка `node tests/browser-talents.cjs --systems` декодирует обе таблицы и четыре прежних WebP, сверяет назначение на восьми мирах и после передачи хода. Охвачены 576 жителей, 96 поселений и все 24 варианта. Проверены карточки на 320 × 568, 390 × 844, 844 × 390 и 1280 × 800.

### Промпты встроенного ImageGen

#### Рассвет

Create a single cohesive rectangular sprite atlas asset for an original fantasy RPG set in candlelit villages of a snowy mountain pass. A perfectly regular grid of EXACTLY FOUR equal COLUMNS and THREE equal ROWS, 12 separate edge-to-edge bust portraits in total, one adult per cell. Overall canvas almost square, slightly wider than tall. No gaps, no borders, no gutters, absolutely NO text, no writing and no frames. Each cell has its own independent edge-to-edge moody backdrop, no crossovers. Frame every face clearly and LARGE with eyes at 39 percent of each tile's height, hair just inside its tile, chest-up cut at bottom, face centered, gaze mostly at the viewer. Keep all faces and hair distinct.
Visual language: exceptionally handsome hand-painted fantasy character art, expressive adult anatomy and beautiful eyes with tiny specular catchlights, confident chunky gouache brushwork, crisp angular shapes, velvety shadows in dark indigo, warm amber candlelight on one cheek and contrasting moonlit teal rim light. Strong graphic silhouette readable at small scale. Lived-in luxurious materials, plum velvet, rich teal wool, aged gilt, lace, linen. A feeling of secrets, warmth and romance in a tavern on a winter night. Distinct dark vignettes with a few glowing windows, stars or lanterns behind each. Original characters, fully clothed, tasteful 16+ romantic atmosphere, no nudity, no logos, no recognizable characters. Avoid photography, plastic 3D, anime, sameface, modern outfits, over-ornamentation, hands in frame.
All twelve are beautiful, alluring, unmistakably mature ADULT WOMEN. Each has a distinctive head angle and personality, teasing or knowing smile, elegant neckline, glowing skin, windswept strands, sophisticated, charming. Make older women just as magnetic.
Row ONE left to right — four women aged about 28: fiery auburn curls with freckles and a mischievous half-smile in a dark green bodice; olive skin and a tousled charcoal bob, gold hoop, raised brow, oxblood leather; high cheekbones and a long moon-blonde side braid in cobalt linen with a snowflake clasp; a dark-skinned woman with high black curls, golden beadwork and wine velvet.
Row TWO left to right — four women aged about 39: East Asian with sleek midnight hair held by a bronze pin and an embroidered teal collar; copper-brown skin with hazel eyes and wild raven waves, open-neck plum gown; pale clever face, wavy auburn updo and an ochre scarf; broad cheekbones, strong jaw, shaved temple with short silver-blonde hair and a blue cloak.
Row THREE left to right — four women aged 50 to 63 with visible laugh lines: a stately brunette with striking silver streaks in braided hair, amethyst pendant; olive skin and long iron-gray curls, deep red shawl; dark-skinned matriarch with silver-threaded braids, gold earrings, teal brocade; white-haired woman with soft green eyes and thick loose braid, navy velvet and fur.
Remember: exactly 4 across by 3 down, no type.

#### Сумерки · исходная композиция

All twelve are handsome, charismatic, unmistakably mature ADULT MEN. Distinctive head angles, direct eye contact, knowing half-smiles, weathered features, expressive brows, stubble and thick hair, open linen shirt collars under wool, velvet or leather coats. Make the older men just as magnetic.
Row ONE left to right — four men aged about 28: wavy dark brown hair falling over one eye, light beard, lopsided grin, open white linen collar and sapphire jerkin; an olive-skinned long-haired black-haired wanderer with hair tied up, ear ring, dark red scarf; a black man with short curls, strong jaw and a soft smile, brass brooch and teal cloak; a fair-haired man with a cleft chin, blue eyes, scar on brow, russet leather coat.
Row TWO left to right — four men aged about 40: broad-shouldered auburn man with a short red beard and freckles, warm sly grin; a suntanned clean-shaven East Asian man with raven hair tied back, one loose strand and emerald coat, reserved charm; dark-skinned with cropped silver-black curls, salt and pepper beard and ochre leather; a raven-haired man with an aquiline nose, trimmed black goatee and loose waves in a plum doublet.
Row THREE left to right — four men aged 50 to 63 with visible laugh lines: a debonair long silver-haired man with dark brows, gray stubble and burgundy cloak; a rugged bald black man with deep-set laughing eyes, short white beard and green quilted tunic; swept-back salt-and-pepper hair with a thick moustache and golden earring, amber eyes and red velvet; a barrel-chested elder with a full silvery beard, thick gray hair and blue fur-lined cloak.
Remember: exactly 4 across by 3 down, no type.

#### Сумерки · итоговая стилизация

Первое вложение — исходная мужская композиция. Второе — готовая серия «Рассвет».

The first image (the 12 men) is the edit target. The second image (12 women) is the STYLE GUIDE ONLY. Repaint the entire first image in the strong graphic gouache, handsome painterly strokes and jewel-toned candlelit winter lighting of the second, so it reads as the matching hand-painted fantasy character sheet for the same mountain village. The new image must contain ONLY the twelve men. Please keep these men's faces, hair, ages, facial features, wardrobe, portraits, expressions and positions. Make all twelve clearly painted with strong dark angular ink edges, confident broken brushstrokes and warm glowing edge light. No photographs, no smooth airbrushed 3D. Vary head tilts slightly. Replace gray backgrounds with a mix of moody deep blue and teal snowy mountain silhouettes, candles, blurred gold tavern windows at dusk. Keep it dark behind the faces. Preserve EXACT four equal columns and three equal rows of square cells (4:3 landscape image), no black borders or gutters. NO text, no marks, no extra people.
