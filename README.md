# SHIFT TAXI — INFINITE SHIFT (versión 2.1 modular)

**Proyecto editable de Godot 4.7 para Windows.** Juego arcade 3D de taxis en el que el vehículo conduce solo y el jugador supera minijuegos de cambios de marcha. Geometría low-poly y resolución pixelada con estética retro PS1.

## Inicio rápido (Windows)

1. Descomprime `SHIFT_TAXI_v2.zip` en una carpeta.
2. Instala Godot 4.4 o posterior (versión estándar, no necesitas .NET).
3. Abre Godot → **Importar** → elige `project.godot`.
4. Pulsa **F5** para iniciar la escena principal.
5. Pulsa **ENTER** para comenzar el turno.

Este ZIP contiene el **proyecto fuente**, no un `.exe` compilado. El proyecto arranca en Godot 4.7 (verificado en modo headless: importación y ejecución sin errores ni avisos).

## Estructura modular

```text
SHIFT_TAXI_v2/
├── project.godot
├── Scenes/
│   ├── main/
│   │   └── Main.tscn
│   ├── taxi/
│   │   ├── Taxi.tscn
│   │   └── CharacterModel.tscn
│   ├── passenger/
│   │   └── Passenger.tscn
│   ├── city/
│   │   ├── City.tscn
│   │   ├── Chunk.tscn
│   │   ├── Block.tscn
│   │   ├── Road.tscn
│   │   ├── Tree.tscn
│   │   └── buildings/
│   │       ├── Building1.tscn
│   │       ├── Building2.tscn
│   │       └── Building3.tscn
│   └── ui/
│       ├── HUD.tscn
│       └── GPS.tscn
├── Scripts/
│   ├── game.gd
│   ├── taxi/
│   │   ├── taxi.gd
│   │   └── character_model.gd
│   ├── passenger/
│   │   └── passenger.gd
│   ├── city/
│   │   ├── city.gd
│   │   ├── chunk.gd
│   │   ├── block.gd
│   │   └── scenario.gd
│   └── ui/
│       ├── hud.gd
│       └── gps.gd
├── Sprites/
│   ├── characters/      # pasajeros 128x128
│   ├── textures/        # asfalto y aceras
│   └── objects/         # edificios y árboles low-poly (.obj + .mtl)
├── audio/
│   └── *.wav
└── tools/
    └── pixelize.gd
```

### Prefab Taxi (`Scenes/taxi/Taxi.tscn`)

El taxi ya no se construye dentro del gestor de partida. Es una escena independiente con su propio script:

```text
Taxi (Node3D) [taxi.gd]
├── CharacterModel (CharacterModel.tscn)
│   ├── PassengerDoorPivot
│   └── Dashboard
│       └── GPSDisplay
├── Camera3D
├── PassengerSocket
├── PassengerEntry
└── PassengerExit
```

- `Taxi.gd` contiene la conducción automática, aceleración, frenado, giro y velocidad.
- `CharacterModel.tscn` agrupa la carrocería, el interior y la puerta del copiloto; tiene su propio script visual y puede sustituirse por otro modelo sin tocar el controlador.
- `Camera3D` es la cámara en primera persona.
- `PassengerSocket` es el punto de anclaje del pasajero sentado. Su visibilidad se activa/desactiva desde `set_passenger_visible()`.
- `PassengerEntry` y `PassengerExit` son marcadores para las animaciones de entrada y salida.
- `set_gps_texture()` conecta la textura del GPS al monitor del salpicadero.
- `mount_passenger()` y `unmount_passenger()` gestionan el prefab de pasajero.

### Prefab Passenger (`Scenes/passenger/Passenger.tscn`)

El pasajero es una escena independiente con cinco personajes en un `SpriteFrames` (128x128). Su script expone `set_passenger()`, que elige uno de los cinco; el resto de la puesta en escena (posición, entrada, asiento y salida) la controla `game.gd`.

### Otras escenas

- `City.tscn`: generador procedural de sectores infinitos.
- `HUD.tscn`: interfaz, indicadores y minijuegos.
- `GPS.tscn`: mapa dinámico mostrado en el salpicadero.
- `Main.tscn`: punto de entrada. `game.gd` coordina la partida, las rutas, los minijuegos, los pasajeros, el sonido y el récord.
- `RoadScenario` (`Scripts/city/scenario.gd`): escenario urbano construido por código; no tiene escena propia.

## Escenarios urbanos

Cada tramo de la ruta coloca un escenario en una intersección. Se construyen por código con geometría low-poly (sin arte externo) y aparecen en este orden, repitiéndose:

| Escenario | Qué se ve | Espera |
| --- | --- | --- |
| `RED_LIGHT` | Semáforo en rojo en la esquina y paso de cebra | 1,4 s (se pone en verde al terminar) |
| `STOP_SIGN` | Señal octogonal «ALTO» con poste | 0,8 s |
| `PEDESTRIAN` | Peatón low-poly que cruza el paso de cebra | 1,2 s |

Flujo:

1. Al planificar la ruta se elige una celda y se crea el `RoadScenario` orientado hacia el taxi, con la línea de parada a `TaxiCar.STOP_GAP` (3,6 m) de la celda y un punto de salida media manzana más allá.
2. `SCENARIO_TRIGGER_CELLS` (2) celdas antes de llegar, el juego lanza **automáticamente** un minijuego de marcha con la etiqueta `ALTO: <escenario>`. No se puede ignorar: no hay botón para cancelarlo. Si había un cambio normal en curso, el escenario espera a que termine; si una calada te arrastra más allá de la celda, se retira el alto.
3. Si lo superas, el taxi baja a 1.ª y **rueda** hacia la línea a velocidad de paso (`CREEP_SPEED`, parada rodada). Al llegar a la línea empieza la espera del semáforo / peatón y luego recibe «VÍA LIBRE».
4. Si lo fallas o se agota el tiempo, se considera que te has saltado el semáforo, ignorado la señal de ALTO o atropellado al peatón: `FAIL_SCENARIO` y fin del turno.

## Controles

| Tecla | Acción |
| --- | --- |
| ENTER | Empezar / reiniciar después de perder; saltar la cinemática de derrota |
| E | Iniciar el siguiente cambio de marcha |
| ESPACIO | Minijuego de precisión o doble pulso |
| A, S, D, F | Minijuego de secuencia |
| Mantener y soltar ESPACIO | Minijuego de embrague |
| ESC | Pausar / continuar; volver al menú tras terminar |
| R | Reintentar después de perder; saltar la cinemática de derrota |

No hay controles de dirección, acelerador ni freno. Los trayectos y las paradas son automáticos.

## Reglas

- Cada marcha tiene su velocidad máxima (`GEAR_TOP_SPEEDS`); el taxi acelera, frena y gira suave hacia la ruta.
- Una señal de RPM verdes (~4200) aconseja pulsar **E**.
- Los minijuegos se juegan a cámara lenta (`MINIGAME_TIME_SCALE`) para dar margen de reacción.
- Fallar un minijuego normal (**calada**) cuesta tiempo: el motor se cala `STALL_TIME` segundos, el taxi rueda sin motor y la cadena de cambios vuelve a cero, pero la partida continúa.
- Encadenar cambios seguidos sube la **cadena** (`combo`); un cambio perfecto da puntos extra y aviso en el HUD.
- Superar el régimen máximo durante demasiado tiempo provoca sobrerrevolución y rotura del motor: fin del turno (`FAIL_LATE`).
- Cada tramo incluye un escenario urbano (semáforo, ALTO o peatón) que obliga a reducir a 1.ª con una parada rodada; fallar su minijuego termina la partida (`FAIL_SCENARIO`).
- Durante el trayecto con pasajero corre el cronómetro del viaje; la tarifa combina la rapidez (par en `TRIP_TARGET` segundos) y la cadena de cambios.
- El pasajero camina hasta el taxi, se sienta y vuelve a bajar al llegar al destino.
- Los viajes son infinitos; las carreras completadas suman ingresos y puntos.
- El récord se guarda en `user://shift_taxi_record.json`.

## Ciudad procedural

La cuadrícula de intersecciones no tiene fronteras. El mundo se divide en sectores de 4 × 4 manzanas (120 m por lado), con un área activa de 3 × 3 sectores alrededor del taxi. Los sectores lejanos se descargan. Cada sector usa una semilla derivada de la semilla mundial y sus coordenadas, por lo que se reconstruye de forma determinista. `MultiMeshInstance3D` agrupa carreteras, edificios, árboles y ventanas.

## Ajustes de dificultad

En `Scripts/game.gd`:

- `GEAR_TOP_SPEEDS`, `RATIOS`, `IDLE_RPM`, `DAMAGE_RPM`: régimen y tope de velocidad de cada marcha.
- `GOOD_SHIFT_RPM`, `MIN_SHIFT_RPM`: referencia para cambiar y umbral de calada.
- `TIMING_TIME`, `SEQUENCE_TIME`, `CHARGE_TIME`, `CHARGE_RATE`, `DOUBLE_TIME`, `SHIFT_WIDTH_MIN/MAX`, `PERFECT_ACCURACY`: ritmo y precisión de los minijuegos.
- `STALL_TIME`, `FAIL_CLOCK`, `SCENARIO_FAIL_CLOCK`: duración de la calada y de las cinemáticas de derrota.
- `GOOD_SCORE`, `PERFECT_SCORE`: puntos por cambio normal y perfecto.
- `ROUTE_MIN/MAX_BLOCKS`, `ROUTE_MIN/MAX_SEGMENT`: longitud de las rutas.
- `TRIP_TARGET`, `FARE_PAR/MIN/MAX`, `FARE_PER_SECOND`, `FARE_PER_COMBO`: fórmula de la tarifa.
- `SCENARIO_WAITS`: segundos de espera de cada escenario urbano.
- `SCENARIO_TRIGGER_CELLS`, `CREEP_SPEED`, `SCENARIO_LINE_REACHED`: antelación del escenario, velocidad de parada rodada y margen para dar la línea por alcanzada.
- `MINIGAME_TIME_SCALE`: cámara lenta durante los minijuegos.
- `_tick_minigame()`: tiempos límite y comportamiento de cada minijuego.

En `Scripts/taxi/taxi.gd`:

- `ACCEL`, `BRAKE`, `SPEED_CAP` y `speed_limit`: aceleración, frenado y velocidad máxima (el límite lo fija la marcha actual).
- `CORNER_LOOKAHEAD`, `CORNER_SPEED`, `STEER_SPEED`, `STEER_GAIN`, `MAX_TURN_RATE`: giro suave en las esquinas.
- `STOP_GAP`: distancia a la línea del escenario; `coast()` deja rodar el coche durante una calada.

## Ajustes de vídeo

- Vista 640x360 escalada a 1280x720 con `stretch/mode="viewport"` y escala entera.
- Filtrado nearest: canvas en `0`, materiales 3D con textura en nearest + mipmaps y billboards en nearest.
- Snapping de píxel activado para transformaciones y vértices 2D.
- Texturas importadas sin compresión VRAM (`compress/mode=0`, `detect_3d/compress_to=0`); los pasajeros son sprites de 128x128.

## Exportar a .exe para Windows

En Godot, abre **Proyecto → Exportar**, instala las plantillas de exportación si las solicita, añade un preset **Windows Desktop** y selecciona **Exportar proyecto**. Este ZIP no incluye plantillas ni un ejecutable compilado.

## Estado

Versión **2.1 modular**. Se han separado taxi, pasajero, ciudad, GPS y HUD en escenas independientes. El gestor principal coordina los sistemas. Cada tramo incluye un escenario urbano (semáforo en rojo, señal de ALTO o peatón cruzando) que fuerza un minijuego de reducción a primera con parada rodada. El HUD usa las fuentes pixeladas Silkscreen (`Sprites/fonts/`) y el taxi gira suave en las curvas. Importación y ejecución verificadas sin errores ni avisos; el código es estáticamente tipado y las constantes compartidas (celda de 30 m, radio de llegada, objetivos del minijuego doble, distancia de parada del escenario) viven en una sola clase. Pendiente: pulir animaciones y arte.
