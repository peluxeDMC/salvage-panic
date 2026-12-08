# Salvage Panic: Ruta 51 (Godot 4.3)

Cooperativo online de 1 a 4 jugadores. Conducid un camión de plataforma 51 millas desde Villa Maíz hasta el Área 51:
buscad botín en casas, coches y paradas, vendedlo en los pueblos, mejorad el camión, aguantad la noche y derrotad al jefe final.

## Cómo se juega
- **Conducir**: siéntate en la cabina (ACCIÓN junto al asiento). Palanca arriba = acelerar, abajo = frenar. Sin conductor el camión se para.
- **Gasolina**: se gasta al avanzar. Busca bidones rojos y llévalos a la plataforma, o compra en los pueblos.
- **Buscar**: acércate a una casa, coche o parada (flecha amarilla) y mantén ACCIÓN. Lo que encuentras lo llevas a la plataforma del camión (se deposita solo).
- **Pueblos** (millas 0, 10, 21, 32 y 43): con el camión parado abre la TIENDA para vender la carga, repostar, reparar, mejorar y cambiar de clase. Cada pueblo es punto de control.
- **Combate**: DISPARO apunta solo al enemigo más cercano. Los aliens pequeños mueren si los atropellas; los gigantes frenan el camión y atacan al camión.
- **Día y noche**: de noche hay más enemigos y se ve menos (el camión lleva faros).
- **Caídos**: mantén ACCIÓN junto a un compañero caído para revivirlo. Si cae todo el equipo o el camión se destruye, se reintenta desde el último pueblo (se pierde la carga).
- **Jefe**: al llegar al Área 51 aparece el jefe. Derrótalo para ganar y desbloquear una ruta nueva, más difícil.
- **Clases**: Soldado (más daño), Médico (revive x2 y cura cerca), Mecánico (repara x3 y conduce mejor), Chatarrero (busca el doble de rápido).

## Controles
- **PC**: WASD mover · E/ESPACIO acción · F o clic izquierdo disparar · SHIFT correr · B tienda · M micrófono · ESC menú · flechas o clic derecho para girar la cámara.
- **Móvil**: stick izquierdo mover · botones ACCIÓN / DISPARO / CORRER · arrastra a la derecha para girar la cámara · MIC / MENÚ / TIENDA.

## Jugar con un amigo (host en Windows, cliente en Android)
1. El host abre el juego y pulsa **CREAR PARTIDA**. Al cabo de unos segundos aparece abajo a la izquierda el **código de sala** (también en el menú ESC).
2. El amigo escribe ese código en **UNIRSE** y pulsa el botón.
3. El juego intenta abrir el puerto UDP 7777 en el router automáticamente (UPnP). En Windows, acepta el aviso del firewall la primera vez.
4. Si no conecta (router sin UPnP o CGNAT): instalad **Tailscale** (gratis) en los dos dispositivos y el amigo escribe en UNIRSE la IP 100.x.x.x del host en lugar del código. También vale abrir el puerto UDP 7777 a mano en el router.
- El progreso (dinero, mejoras, pueblo alcanzado) se guarda en el dispositivo del host.

## Exportar
1. Editor > Manage Export Templates > Download and Install.
2. Project > Export, elige el preset y pulsa Export Project.
- Android (.apk): SDK + JDK 17 y debug keystore (en este repo lo hace GitHub Actions).
- Cambia com.tucanal.salvagepanic por tu propio identificador.
