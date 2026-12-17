# SHIFT TAXI — INFINITE SHIFT (versión 2.1 modular)

**Proyecto editable de Godot 4.7 para Windows.** Juego arcade 3D de taxis en el que el vehículo conduce solo y el jugador supera minijuegos de cambios de marcha. Geometría low-poly y resolución pixelada con estética retro PS1.

## Inicio rápido (Windows)

1. Descomprime el ZIP del proyecto en una carpeta.
2. Instala Godot 4.4 o posterior (versión estándar, no necesitas .NET).
3. Abre Godot → **Importar** → elige `project.godot`.
4. Pulsa **F5** para iniciar la escena principal.
5. Pulsa **ENTER** para comenzar el turno.

Este ZIP contiene el **proyecto fuente**, no un `.exe` compilado. Usa la versión de Godot 4.7 indicada en `project.godot`. Los cambios de reducción de marcha de este ZIP no se han ejecutado en el motor; deben probarse desde el editor.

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
2. Una celda antes de llegar, el juego anuncia el alto y solicita pulsar **Q**. Solo al pulsar Q se inicia un minijuego de reducción directa a primera (también se confirma el alto con Q si ya se circula en primera). Si ya hay una reducción activa iniciada con Q, se aprovecha esa misma prueba. Si se alcanza la línea sin pulsar Q, hay 2,5 s de margen.
3. Si lo superas, el taxi baja a 1.ª, frena hasta la línea, espera a que el semáforo cambie / el peatón termine de cruzar y recibe «VÍA LIBRE».
4. Si lo fallas o se agota el tiempo, se considera que te has saltado el semáforo, ignorado la señal de ALTO o atropellado al peatón: `FAIL_SCENARIO` y fin del turno.

## Controles

| Tecla | Acción |
| --- | --- |
| ENTER | Empezar / reiniciar después de perder |
| E | Iniciar un minijuego de subida de marcha |
| Q | Iniciar un minijuego de reducción de marcha |
| ESPACIO | Precisión, doble pulso o bombeo |
| A, S, D, F | Minijuego de secuencia o memoria |
| Mantener y soltar ESPACIO | Embrague o equilibrio |
| ESC | Pausar / continuar; volver al menú tras terminar |
| R | Reintentar después de perder |

No hay controles de dirección, acelerador ni freno. Los trayectos y las paradas son automáticos.

## Reglas

- Una señal de RPM verdes (~4200) aconseja pulsar **E**.
- Cambiar por debajo de 3500 RPM provoca calado.
- Superar 6550 RPM durante demasiado tiempo provoca sobrerrevolución y rotura del motor.
- Fallar un minijuego demasiado pronto o demasiado tarde también termina la partida.
- Si hay pasajero, se enfada; si el taxi va vacío, aparece una notificación de fin del viaje.
- Las subidas conservan sus cuatro minijuegos originales. Las reducciones usan tres minijuegos nuevos, sin repetir el último de su grupo.
- Q permite reducir cuando se solicita por pérdida de velocidad o a 3200 RPM o menos. A 3000 RPM o menos aparece un aviso. Los mínimos de velocidad al frenar en 2.ª, 3.ª, 4.ª y 5.ª son 5,5, 8, 11 y 14 m/s, respectivamente. El aviso por pérdida de velocidad permanece hasta resolverlo y limita la aceleración; hay 2,5 s de margen para pulsar Q.
- Por debajo de 2300 RPM durante 1,6 s sin iniciar una reducción, el taxi se cala en marchas 2 a 5. Primera permite detenerse sin calado. El temporizador no avanza durante un minijuego ni durante un alto obligatorio.
- Una reducción normal superada baja una marcha. En un alto obligatorio o una parada para recoger/dejar pasajeros se pulsa Q y se supera una única prueba para pasar directamente a primera. Si ya está en primera al llegar al cliente/destino no hace falta reducir. No se permite subir marcha durante una parada. En una parada completa no se aplica el límite de RPM de una reducción ordinaria.
- Las reducciones ordinarias limitan la velocidad durante la prueba y conservan la protección contra sobrerrevolución.

### Nuevos minijuegos de reducción

| Minijuego | Objetivo | Tiempo |
| --- | --- | --- |
| `PUMP` (bombeo) | Pulsar y soltar ESPACIO seis veces (mantenerlo no cuenta) | 2,4 s |
| `BALANCE` (equilibrio) | Mantener y soltar ESPACIO para conservar el marcador en verde durante 0,65 s seguidos | 3,8 s |
| `MEMORY` (memoria) | Memorizar tres letras A/S/D/F durante 1 s y repetirlas cuando se oculten | 3,6 s en total |

Un error o tiempo agotado termina el turno, igual que con los minijuegos originales. Los altos obligatorios utilizan ahora este mismo grupo de tres pruebas.

### Otras reglas
- Cada tramo incluye un escenario urbano (semáforo, ALTO o peatón) que obliga a reducir a 1.ª; fallarlo termina la partida.
- El pasajero camina hasta el taxi, se sienta y vuelve a bajar al llegar al destino.
- Los viajes son infinitos; las carreras completadas suman ingresos y puntos.
- El récord se guarda en `user://shift_taxi_record.json`.

## Ciudad procedural

La cuadrícula de intersecciones no tiene fronteras. El mundo se divide en sectores de 4 × 4 manzanas (120 m por lado), con un área activa de 3 × 3 sectores alrededor del taxi. Los sectores lejanos se descargan. Cada sector usa una semilla derivada de la semilla mundial y sus coordenadas, por lo que se reconstruye de forma determinista. `MultiMeshInstance3D` agrupa carreteras, edificios, árboles y ventanas.

## Ajustes de dificultad

En `Scripts/game.gd`:

- `GOOD_SHIFT_RPM`: referencia para cambiar (4200).
- `MIN_SHIFT_RPM`: RPM mínimas para subir (3500).
- `MAX_DOWNSHIFT_RPM`, `GOOD_DOWNSHIFT_RPM`, `STALL_RPM`, `STALL_GRACE`, `DOWNSHIFT_SPEEDS`, `DOWNSHIFT_GRACE`, `STOP_GRACE`: límites y márgenes de reacción para reducir.
- `PUMP_PRESSES`, `PUMP_TIME`, `BALANCE_TIME`, `BALANCE_HOLD`, `MEMORY_PREVIEW`, `MEMORY_TIME`: dificultad de los nuevos minijuegos.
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

Versión **2.1 modular**. Se han separado taxi, pasajero, ciudad, GPS y HUD en escenas independientes. El gestor principal coordina los sistemas. Cada tramo incluye un escenario urbano (semáforo en rojo, señal de ALTO o peatón cruzando) que fuerza un minijuego de reducción a primera. Los nuevos cambios de reducción están pendientes de prueba en Godot; el código es estáticamente tipado y las constantes compartidas (celda de 30 m, radio de llegada, objetivos del minijuego doble, distancia de parada del escenario) viven en una sola clase. Pendiente: pulir animaciones y arte.
