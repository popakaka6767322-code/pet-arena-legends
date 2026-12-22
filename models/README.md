# Модели питомцев

![Шесть питомцев](preview.jpg)

| Файл | Питомец | Стихия | Детали под материал Neon |
|---|---|---|---|
| `AshWolf.fbx` | Пепельный волк | Огонь | Flames, Eyes |
| `SeaSerpent.fbx` | Морской змей | Вода | Eyes |
| `StormGriffin.fbx` | Грозовой грифон | Воздух | Crest, Eyes |
| `StoneGolem.fbx` | Каменный голем | Земля | Crystals, Eyes |
| `CelestialStag.fbx` | Небесный олень | Свет | Halo, Eyes |
| `ShadowPanther.fbx` | Теневая пантера | Тень | Smoke, Eyes |

В игру модели пока не подключены. Посмотреть: в Roblox Studio **File → Import 3D**, текстуры внутри файла.

## Как пересобрать

Каждый питомец описан кодом в `src/<имя>.py`. Нужен Python 3.13: `pip install bpy scikit-image pillow`.

```
cd models/src
python build.py wolf                     # форма
python paint.py wolf                     # краски
python render.py wolf 35 wolf.png 800 16 # картинка
python export.py wolf ../AshWolf.fbx     # файл для Roblox с проверкой
```
