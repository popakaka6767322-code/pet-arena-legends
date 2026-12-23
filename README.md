# Pet Arena: Legends

Игра для Roblox в стиле героического фэнтези: вы призыватель, собираете отряд существ и сражаетесь в пошаговых боях.

Что уже есть: площадь с алтарями, наставник и обучающий бой, Зелёные холмы (уровни 1–10, хранитель Древний вепрь), Старый лес (уровни 10–25, хранитель Леший), Забытые руины (уровни 25–45, хранитель Костяной дракон), 19 существ, ловля, прокачка, у каждого существа 6 своих способностей.

## Как запустить

1. Скачайте [PetArenaLegends.rbxl](https://github.com/popakaka6767322-code/pet-arena-legends/releases/download/latest/PetArenaLegends.rbxl).
2. Откройте файл в Roblox Studio и нажмите **Play** (F5).
3. Коллекция сохраняется только в опубликованном плейсе: **File → Publish to Roblox**, затем **Game Settings → Security → Enable Studio Access to API Services**.

4. После публикации включите **Allow Mesh / Image APIs** в настройках опыта (Creator Dashboard или **Game Settings → Security**). Без этого игроки увидят простые фигуры вместо моделей. В Studio модели видны и так.

## Где что лежит

- `src/shared/Data.luau`: существа, способности, локации и все числа баланса
- `src/shared/Battle.luau`, `Pets.luau`: правила боя, опыт, отряд, коллекция
- `src/shared/Land.luau`, `Layout.luau`: рельеф островов и что где стоит
- `src/shared/Creatures`, `Moves`, `Props`: существа, их движения и предметы карты, собраны скриптами из `models/src`, руками не правятся
- `src/server`: острова, бои на сервере, сохранение
- `src/client`: экраны, арена, эффекты, существа на экране

Карта строится кодом при запуске, поэтому до нажатия Play мир в Studio пустой. Правки, сделанные прямо в Studio, в следующую сборку не попадут.

Проверка правил: `luau tests/run.luau`. Сборка: `rojo build -o PetArenaLegends.rbxl`.
