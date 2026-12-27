# Данные 1.0.12.73

Состояние s сериализуется в JSON. Основной ключ localStorage ogni-07, резервный ogni-07-backup. save откладывает запись на 250 мс. Импорт и восстановление используют validSaveForLoad. Схема в этом выпуске не менялась.

- p — индекс мира 35×25, local — null либо индекс города 13×11. Индекс = y × ширина + x, нечётные строки смещены вправо. land хранит основание, tile объект.
- day и time задают день и время (0–127, фаза 32, 4 единицы на ОХ). bag хранит лес, руду и кристаллы в этом порядке.
- trek.vitals хранит hp, stamina, wake, illness, injuries. trek.camp содержит water, dirtyWater, thirst, food, hunger, resources, recipes, durability, lifeSkills.
- searchedTiles сопоставляет индекс клетки с числом поисков. gathered хранит ключи «индекс-материал» за gatherDay. scavengeCount общий для практики.
- campSites индексируется строкой позиции. hall включает поселение, lastProduction защищает от повторного дня, stock содержит branch, stone, fiber. У второго героя отдельный duo.other.trek.
- craftRecipes содержит уникальный id, name, need и out как словари количеств, skill, level, необязательные tool и station. Сверяйте идентификаторы с craftItems и craftWeights.
bag у каждого игрока содержит строго три неотрицательных безопасных целых числа.
Для каравана qty — остаток груза. При p города назначения и qty > 0 караван ждёт места. Схема не менялась.
