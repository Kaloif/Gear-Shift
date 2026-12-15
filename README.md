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
| `RED_LIGHT` | Semáforo en rojo en la esquina y paso de cebra | 3,0 s (se pone en verde al terminar) |
| `STOP_SIGN` | Señal octogonal «ALTO» con poste | 1,8 s |
| `PEDESTRIAN` | Peatón low-poly que cruza el paso de cebra | 2,8 s |

Flujo:

1. Al planificar la ruta se elige una celda y se crea el `RoadScenario` orientado hacia el taxi, con la línea de parada a `TaxiCar.STOP_GAP` (3,6 m) de la celda.
2. Una celda antes de llegar, el juego lanza **automáticamente** un minijuego de marcha con la etiqueta `ALTO: <escenario>` y la instrucción `REDUCE A 1A`. No se puede ignorar: no hay botón para cancelarlo.
3. Si lo superas, el taxi baja a 1.ª, frena hasta la línea, espera a que el semáforo cambie / el peatón termine de cruzar y recibe «VÍA LIBRE».
4. Si lo fallas o se agota el tiempo, se considera que te has saltado el semáforo, ignorado la señal de ALTO o atropellado al peatón: `FAIL_SCENARIO` y fin del turno.

## Controles

| Tecla | Acción |
| --- | --- |
| ENTER | Empezar / reiniciar después de perder |
| E | Iniciar el siguiente cambio de marcha |
| ESPACIO | Minijuego de precisión o doble pulso |
| A, S, D, F | Minijuego de secuencia |
| Mantener y soltar ESPACIO | Minijuego de embrague |
| ESC | Pausar / continuar; volver al menú tras terminar |
| R | Reintentar después de perder |

No hay controles de dirección, acelerador ni freno. Los trayectos y las paradas son automáticos.

## Reglas

- Una señal de RPM verdes (~4200) aconseja pulsar **E**.
- Cambiar por debajo de 3500 RPM provoca calado.
- Superar 6550 RPM durante demasiado tiempo provoca sobrerrevolución y rotura del motor.
- Fallar un minijuego demasiado pronto o demasiado tarde también termina la partida.
- Si hay pasajero, se enfada; si el taxi va vacío, aparece una notificación de fin del viaje.
- Cada cambio presenta uno de cuatro minijuegos, procurando no repetir el anterior.
- Cada tramo incluye un escenario urbano (semáforo, ALTO o peatón) que obliga a reducir a 1.ª; fallarlo termina la partida.
- El pasajero camina hasta el taxi, se sienta y vuelve a bajar al llegar al destino.
- Los viajes son infinitos; las carreras completadas suman ingresos y puntos.
- El récord se guarda en `user://shift_taxi_record.json`.

## Ciudad procedural

La cuadrícula de intersecciones no tiene fronteras. El mundo se divide en sectores de 4 × 4 manzanas (120 m por lado), con un área activa de 3 × 3 sectores alrededor del taxi. Los sectores lejanos se descargan. Cada sector usa una semilla derivada de la semilla mundial y sus coordenadas, por lo que se reconstruye de forma determinista. `MultiMeshInstance3D` agrupa carreteras, edificios, árboles y ventanas.

## Ajustes de dificultad

En `Scripts/game.gd`:

- `GOOD_SHIFT_RPM`: referencia para cambiar (4200).
- `MIN_SHIFT_RPM`: umbral de calado (3500).
- `DAMAGE_RPM`: umbral de daño (6550).
- `SCENARIO_WAITS`: segundos de espera de cada escenario urbano.
- `SCENARIO_TRIGGER_CELLS`: antelación (en celdas) con la que se lanza el minijuego forzado.
- `shift_width`: anchura aleatoria de la ventana de precisión.
- `_tick_minigame()`: tiempos límite y comportamiento de cada minijuego.

En `Scripts/taxi/taxi.gd`:

- `ACCEL`, `BRAKE` y `SPEED_CAP`: aceleración, frenado y velocidad máxima automática.
- `STOP_GAP`: distancia a la que el taxi se detiene antes de la línea del escenario.

## Ajustes de vídeo

- Vista 640x360 escalada a 1280x720 con `stretch/mode="viewport"` y escala entera.
- Filtrado nearest: canvas en `0`, materiales 3D con textura en nearest + mipmaps y billboards en nearest.
- Snapping de píxel activado para transformaciones y vértices 2D.
- Texturas importadas sin compresión VRAM (`compress/mode=0`, `detect_3d/compress_to=0`); los pasajeros son sprites de 128x128.

## Exportar a .exe para Windows

En Godot, abre **Proyecto → Exportar**, instala las plantillas de exportación si las solicita, añade un preset **Windows Desktop** y selecciona **Exportar proyecto**. Este ZIP no incluye plantillas ni un ejecutable compilado.

## Estado

Versión **2.1 modular**. Se han separado taxi, pasajero, ciudad, GPS y HUD en escenas independientes. El gestor principal coordina los sistemas. Cada tramo incluye un escenario urbano (semáforo en rojo, señal de ALTO o peatón cruzando) que fuerza un minijuego de reducción a primera. Importación y ejecución verificadas sin errores ni avisos; el código es estáticamente tipado y las constantes compartidas (celda de 30 m, radio de llegada, objetivos del minijuego doble, distancia de parada del escenario) viven en una sola clase. Pendiente: pulir animaciones y arte.
