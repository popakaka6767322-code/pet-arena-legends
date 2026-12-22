# Pet Arena: Legends

Игра для Roblox: собираем питомцев и сражаемся в пошаговых боях. Сейчас это прототип: один остров, 6 питомцев из блоков, бои с дикими питомцами, ловля, прокачка и сохранение коллекции.

## Как запустить

1. Скачайте [PetArenaLegends.rbxl](https://github.com/popakaka6767322-code/pet-arena-legends/releases/download/latest/PetArenaLegends.rbxl).
2. Откройте файл в Roblox Studio и нажмите **Play** (F5).
3. Коллекция сохраняется только в опубликованном плейсе: **File → Publish to Roblox**, затем **Game Settings → Security → Enable Studio Access to API Services**.

## Где что лежит

- `src/shared/Data.luau`: питомцы, способности и все числа баланса
- `src/shared/Battle.luau`: правила боя
- `src/shared/Pets.luau`: опыт, команда, коллекция
- `src/server`: остров, бои на сервере, сохранение
- `src/client`: экраны и арена

Карта строится кодом при запуске, поэтому до нажатия Play мир в Studio пустой. Правки, сделанные прямо в Studio, в следующую сборку не попадут.

Проверка правил: `luau tests/run.luau`. Сборка: `rojo build -o PetArenaLegends.rbxl`.
