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

У каждого питомца есть скелет и шесть движений в том же файле `.fbx`: `Idle` (стойка), `Walk` (ходьба), `Run` (бег), `Attack` (атака), `Hit` (получил удар), `Faint` (поражение). Первые три повторяются по кругу, `Faint` остаётся на последнем кадре.

Чтобы лапы не скользили, питомец должен ехать с такой скоростью (стадов в секунду):

| Питомец | Костей | Walk | Run |
|---|---|---|---|
| Пепельный волк | 27 | 2,4 | 16 |
| Морской змей | 25 | 2,5 | 16 |
| Грозовой грифон | 30 | 2,4 | 16 |
| Каменный голем | 24 | 1,2 | 8 |
| Небесный олень | 25 | 2,7 | 16 |
| Теневая пантера | 29 | 2,4 | 16 |

Общие движения лап лежат в `src/rigkit.py`, особенности каждого питомца в `src/anim_<имя>.py`.

```
python rig.py wolf                                  # кости и движения
python stretch.py wolf 1                            # где тянется шкура и уходят ли лапы в землю
python film.py wolf 60 480 v_wolf Walk=all Run=all  # кадры для видео
python export_rig.py wolf ../AshWolf.fbx            # файл для Roblox с проверкой
```
