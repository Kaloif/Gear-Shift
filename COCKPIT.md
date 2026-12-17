# Cabina del taxi — versión 4

La geometría de `Scenes/taxi/CharacterModel.tscn` es editable en el editor 3D; no se crea en `_ready()`.

- `Exterior`: carrocería, ruedas, luces y cartel.
- `WindowFrames`: marcos del parabrisas y techo; no hay una malla opaca delante de la cámara.
- `PassengerDoorPivot`: puerta articulada.
- `Dashboard/RPMDial`: esfera pixelada, aguja y marcha digital.
- `Dashboard/GPSDisplay`: textura del GPS existente.
- `Cabin/SteeringWheel`: volante con giro visual.
- `Cabin/CenterConsole/GearLeverPivot`: palanca, pomo y marcador Grip.
- `Cabin/DriverRig`: brazos con segmentos que se orientan al volante o al pomo.
- `Cabin/MirrorRig`: retrovisor estilizado; muestra un retrato del personaje actual, no una reflexión óptica.

La cámara de conducción está en `Scenes/taxi/Taxi.tscn`. `Scripts/taxi/taxi.gd` restablece su posición y orientación al reiniciar.

`Scenes/cutscenes/BoardingCutscene.tscn` utiliza un SubViewport con mundo 3D independiente y el mismo modelo del taxi. La recogida tarda unos tres segundos; después se restaura la conducción.

Pruebas manuales en Godot: iniciar con ENTER; comprobar carretera, volante, palanca, RPM, GPS y espejo; iniciar cambio con E y reducción con Q; comprobar que mano y palanca se mueven y que la marcha final corresponde al minijuego; recoger pasajero, comprobar cinemática y retrato, y dejarlo. Los siete minijuegos y reglas de velocidad de la versión 2 se conservan.

Validación: referencias de nodos y recursos, estructura de las escenas y proyección geométrica estática. No se ha ejecutado Godot en el entorno de creación.
