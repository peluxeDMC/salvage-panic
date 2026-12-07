# Salvage Panic 3D (Godot 4.3+)

Juego cooperativo 1-4 jugadores: rescata botin, llevalo al camion, cobra segun su valor y mejora al equipo en el taller.

## Como se juega
- Agarra botin (lo pesado necesita 2 jugadores, o la mejora Fuerza nivel 3).
- Llevalo a la plataforma verde del camion y sueltalo: pagas segun el valor del botin, con combo (x2, x3) y la mejora Mejor trato.
- Cumple la cuota del dia para pasar al siguiente. Cada entrega extra sigue sumando dinero.
- Entre rondas se abre el taller: gasta tu dinero en mejoras (velocidad, vida, alcance, fuerza, tiempo, dash, precio).
- El progreso (dinero, dia, mejoras) se guarda en el dispositivo del host.

## Controles
- PC: WASD/flechas mover, ESPACIO o F agarrar, R revivir, SHIFT dash, Q/E o clic derecho arrastrando para girar la camara, M microfono.
- Movil: stick izquierdo para mover, AGARRAR (toca para agarrar y volver a tocar para soltar), arrastra a la derecha para girar la camara.

## Exportar
1. Editor > Manage Export Templates > Download and Install.
2. Project > Export, elige el preset y pulsa Export Project.
- Android (.apk): SDK + JDK 17 y debug keystore (en este repo lo hace GitHub Actions).
- Cambia com.tucanal.salvagepanic por tu propio identificador.
- Multijugador: puerto UDP 7777. El host ve su IP en pantalla.
