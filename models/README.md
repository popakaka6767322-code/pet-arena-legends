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

## Скелет и движения

Пока есть только у волка: 27 костей, движения `Idle` (2,4 с, по кругу), `Walk` (1 с, по кругу, скорость 2,42 стада в секунду), `Run` (0,5 с, по кругу, 16 стадов в секунду) и `Bite` (1,1 с). Они лежат в том же `AshWolf.fbx`.

```
python rig.py wolf                            # кости и движения из anim_wolf.py
python stretch.py wolf 1                      # где тянется шкура и уходят ли лапы в землю
python film.py wolf Walk 60 all 720 v_walk    # кадры для видео
python export_rig.py wolf ../AshWolf.fbx      # файл для Roblox с проверкой
```
