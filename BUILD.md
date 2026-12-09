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
- **Sigilo**: los monstruos deambulan y no te persiguen hasta que te acercas (más lejos de noche). Buscar en una casa hace ruido y atrae a los aliens cercanos.
- **Avisos**: antes de cada golpe el monstruo se prepara (se hincha y levanta los brazos). Si te apartas a tiempo no te alcanza.
- **Colisiones**: casas, coches, la tienda y el camión son sólidos. Los monstruos no se apilan entre ellos.
- **Caídos**: mantén ACCIÓN junto a un compañero caído para revivirlo. Si cae todo el equipo o el camión se destruye, se reintenta desde el último pueblo (se pierde la carga).
- **Jefe**: al llegar al Área 51 aparece el jefe. Derrótalo para ganar y desbloquear una ruta nueva, más difícil.
- **Clases**: Soldado (más daño), Médico (revive x2 y cura cerca), Mecánico (repara x3 y conduce mejor), Chatarrero (busca el doble de rápido).

## Controles
- **PC**: WASD mover · E/ESPACIO acción · F o clic izquierdo disparar · SHIFT correr · B tienda · M micrófono · ESC menú · flechas o clic derecho para girar la cámara.
- **Móvil**: stick izquierdo mover · botones ACCIÓN / DISPARO / CORRER · arrastra a la derecha para girar la cámara · ESQUIVA (impulso con invulnerabilidad breve, gasta resistencia) · MIC / MENÚ / TIENDA.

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

## Cambios de la versión 3
- Hitboxes reales: los disparos usan el radio del cuerpo de cada enemigo.
- Monstruos con aggro: deambulan, persiguen al jugador o al camión solo al detectarlos y lo olvidan tras unos segundos.
- Ataques con aviso (windup) para todos los monstruos.
- Jefe: pisotón con aviso y, por debajo del 50% de vida, modo furia (más rápido, pisotones y esbirros más frecuentes).
- Esquiva con Q (PC) o botón ESQUIVA (móvil).
- Tormenta de arena aleatoria: niebla, más gasto de gasolina y más aliens.
- Modelos articulados: los personajes y monstruos caminan con piernas y brazos.
- Correcciones: reinicio tras perder contra el jefe, lista de esbirros segura, vida negativa en el HUD y voces de jugadores desconectados.

## Cambios de la versión 4
- Tienda rediseñada: secciones (vender y reparar, clases, mejoras), desplazable y adaptada a móvil. Cada botón indica por qué no se puede pulsar (p. ej. "te faltan $40" o "ya está intacto").
- HUD en paneles: estado del jugador, gasolina y camión a la izquierda; dinero, carga, hora y micrófono a la derecha; barra de ruta arriba y siguiente parada.
- Móvil: los toques con un menú abierto ya no activan el micrófono ni el menú por debajo.

## Cambios de la versión 5
- Menú principal rediseñado: título, cómo jugar en cuatro pasos y botones con jerarquía.
- Pistas en pantalla al entrar a la partida y al llegar a cada pueblo.

## Cambios de la versión 6 (punto 1 del plan: inventario y munición)
- Mochila de 5 huecos bajo el panel izquierdo. Lo que no cabe en la mano va a la mochila; si tampoco cabe, se deja en el suelo ("Mochila llena").
- Al pisar la plataforma del camión se descarga todo lo que lleves (mano y mochila), uno por fotograma.
- Al caer, el jugador suelta toda su carga.
- Munición por jugador (contador MUN en el HUD, máximo 60). Cada disparo gasta una. Sin munición aparece "SIN MUNICIÓN".
- Las búsquedas tienen un 20% de dar munición directa (+12).
- Tienda: botón MUNICIÓN (+30 por $40).
- Al reiniciar tras una derrota se vacían la mochila y se recarga la munición.
- Pendiente para el punto 2: munición por tipo de arma.

## Cambios de la versión 7 (punto 2 del plan: armas y torreta)
- Cuatro armas: Pistola compacta (de serie), Escopeta (hasta 3 blancos, $120), Minigun (ráfaga rápida, $260) y Bate (cuerpo a cuerpo, sin munición, $40).
- Munición por tipo: pistola, cartuchos de escopeta y balas de minigun. Cada arma gasta solo su munición. La tienda vende la del arma equipada (+30 por $40).
- Las búsquedas pueden dar munición de cualquiera de los tres tipos.
- Cambio de arma con las teclas 1-4 (PC) o desde la sección ARMAS de la tienda (móvil).
- Torreta en la plataforma del camión (mejora de $260, hasta nivel 3): dispara sola a monstruos a 22 m. Daño 8+6 por nivel, cada 0.5 s.
- Las armas se conservan entre partidas; la munición se reinicia al reintentar.
- Pendiente para el punto 3: chatarra como moneda del camión y gasolina desde cuerpos de zombis.

## Cambios de la versión 8 (shift lock estilo Roblox, PC)
- SHIFT activa o desactiva el bloqueo de cámara: el ratón mueve la cámara sin pulsar clic derecho, el cursor queda capturado y aparece una mira en el centro.
- Con el bloqueo activo, el personaje siempre mira hacia donde apunta la cámara y la cámara se desplaza al hombro derecho.
- El correr pasa a CTRL (SHIFT ya no corre).
- En móvil no hay bloqueo de cámara; la cámara sigue siendo arrastrar y pellizcar.

## Cambios de la versión 9 (punto 3 del plan: chatarra y cuerpos de zombi)
- La chatarra es una moneda propia del equipo. Cada pieza de Chatarra que se deposita en el camión da 2 de chatarra.
- Motor, depósito, blindaje, eficiencia y torreta cuestan chatarra (1/10 del precio antes en dinero). Boots, munición, chaleco y regateo siguen costando dinero.
- Los zombis de tipo gris y rápido sueltan cuerpos (35%). Llevar un cuerpo al camión da +18 de gasolina.
- La chatarra se guarda entre partidas.
- El HUD muestra la chatarra junto a la carga.
- Pendiente para el punto 4: supervivientes capturados en la carretera.

## Cambios de la versión 10 (punto 4 del plan: supervivientes)
- De vez en cuando aparece un superviviente atado al borde de la carretera (máximo 2 a la vez), marcado con un texto encima.
- Mantén ACCIÓN junto a él para rescatarlo (2.5 s; el Médico tarda 1.6 s). Recompensa: +$80 y +4 de chatarra.
- Cada superviviente rescatado (hasta 3) repara el camión 1 PV por segundo.
- Los supervivientes se pierden si la partida se reinicia.
- Pendiente para el punto 5: las 9 clases restantes con perks distintos. Punto 6: objetivos intermedios (relevos y el ascensor S-4) antes del jefe.

## Cambios de la versión 11 (punto 5 del plan: 13 clases)
- Son 13 clases en total (4 originales + 9 nuevas), cada una con un ajuste propio:
  - Tirador: 25% de golpes críticos (x2).
  - Corredor: +18% de velocidad y corre gastando la mitad de resistencia.
  - Tanque: recibe un 25% menos de daño.
  - Sigiloso: los aliens lo detectan a menos distancia.
  - Conductor: el camión va un 15% más rápido cuando conduce.
  - Negociante: +15% al vender la carga.
  - Explorador: busca más rápido y encuentra más munición.
  - Lázaro: revive a los caídos con el 70% de vida (el Médico sigue revivir x2).
  - Pirotécnico: sus disparos salpican a otros enemigos con la mitad de daño.
- Las clases nuevas llevan una marca de color sobre la cabeza.
- Pendiente para el punto 6: objetivos intermedios (relevos y el ascensor S-4) antes del jefe.

## Cambios de la versión 12 (punto 6 del plan: objetivos intermedios)
- Dos paradas obligatorias antes del jefe. El camión se frena ante cada una hasta completarla:
  - RELEVO DE GENERADOR (a unas 45 millas): frena junto a la marca y mantén ACCIÓN junto al camión durante 8 s. Recompensa: +40 gasolina, +30 reparación, +$100 y +6 chatarra.
  - ASCENSOR S-4 (a unas 48.5 millas): frena y aguanta 45 s. Llegan oleadas de aliens cada 2.5 s. Recompensa: +$150 y +10 chatarra.
- El objetivo pendiente aparece en la línea "Objetivo" del HUD, con una barra de progreso cuando estás cerca.
- Los objetivos se reinician al reintentar una partida.
- Pendiente: ajustar los tiempos y las recompensas al jugar. Los objetivos son estimaciones.

## Cambios de la versión 13 (pendientes del plan)
- Mejora "Mochila grande" en la tienda: +1 hueco de mochila por nivel (hasta 8 huecos).
- Móvil: botón ARMA que cambia de arma (el mismo orden que las teclas 1-4).
- Pendiente real: probar y ajustar equilibrio; los supervivientes rescatados no se ven en la plataforma del camión.

## Cambios de la versión 14 (según el juego original "Road to Area 51")
- Las clases 4 a 12 se desbloquean con dinero en la tienda (de $120 a $260). Las cuatro iniciales (Soldado, Médico, Mecánico, Chatarrero) están disponibles desde el principio. Los desbloqueos se guardan entre partidas.
- Confirmado con el original: 51 millas, camión con hasta 4 jugadores, búsqueda en casas y coches, venta en pueblos, mejoras del camión, oleadas de día y de noche, clases con perk y entrada al Área 51.
- Pendiente frente al original: su sistema de progreso (insignias, racha diaria y monedas para desbloquear clases), y que sus clases tienen kits propios.

## Cambios de la versión 15 (dinero y clases por jugador)
- Cada jugador tiene su propio dinero. Lo que vende cada uno le paga a él, y sus compras (gasolina, reparación, munición, armas, clases y mejoras) las paga con su dinero.
- Las recompensas de rescates y objetivos se reparten entre los que están en el camión.
- Cada jugador desbloquea sus propias clases.
- Las mejoras del camión (motor, depósito, blindaje, eficiencia, torreta y mochila) son las mismas para todo el equipo; la chatarra también es compartida.
- Soltar objetos: mantén ACCIÓN con un objeto en la mano o en la mochila para soltarlo al suelo. Cualquier jugador cercano puede recogerlo con ACCIÓN.
- Limitación: el dinero y las clases del anfitrión se guardan en disco; los de los demás jugadores duran solo la sesión.

## Cambios de la versión 17 (progreso y animaciones)
- Insignias guardadas en el disco del anfitrión: primer alien, 100 aliens, rescatador, gran venta (venta de $200 o más), ascensor S-4 y jefe derrotado. Aparecen como aviso en pantalla.
- Racha diaria: cada día que se entra suma un día de racha y da $25 por día de racha (máximo 7 días = $175). Si pasa más de un día, la racha vuelve a 1.
- Animación: los monstruos dan un pulso al recibir daño y caen de lado al morir.

## Cambios de la versión 18 (kits de clase y animación de disparo)
- Cada clase trae su arma de kit: Soldado y Pirotécnico con escopeta; Chatarrero, Corredor y Pirotécnico con bate; el resto con pistola. Al elegir clase por primera vez con ese arma, recibes +20 de su munición.
- El brazo derecho del personaje sube al disparar.
- Lista de comprobación frente al original: ver el texto de la conversación.

## Cambios de la versión 19 (mitad de la lista, cambios de datos)
- Pueblos con nombres del original: Haskins County, Mill Creek, Elder Creek, Badlands y Hollow Creek.
- Gasolina en tienda: $45 (antes $60).
- Mochila grande: $120 (antes $200).
- Objeto de mayor valor: Espécimen alien, $200.
- Insignias oficiales: "Hit the Road" al subirse al camión (primer asiento) y "Made It Out" al derrotar al jefe final.
- Pendiente (segunda mitad): jefes intermedios, supervivientes con nombre, interior del Área 51, kits de clase, códigos y Stamps.

## Cambios de la versión 20 (segunda mitad de la lista, parte 1)
- Cuatro jefes intermedios en la ruta: Ironback (milla 15), Stiltwalker (milla 26), Patient Zero (milla 36) y Sand Worm (milla 40). Aparecen cuando el camión se acerca, bloquean el camión hasta que mueren y cada uno tiene su nombre en la barra de vida. No ganan la partida.
- El jefe final sigue siendo el de la puerta del Área 51, ahora con el nombre OVERSEER · JEFE FINAL. Es el único que da la victoria.
- Supervivientes con nombre: Dusty, Lulu Calloway, Dr. Rosalind Pike, Lucky Vance y Earl, en el orden de rescate.
- Mejora Soplador (350 chatarra, hasta nivel 3): +8 % de velocidad máxima por nivel.
- Limitaciones: los jefes intermedios son recipientes de daño con vida alta, sin ataques propios. Los lugares de los supervivientes siguen siendo aleatorios, no en el lugar del original. No hay núcleos Tesla ni interior del Área 51.
- Pendiente: núcleos Tesla y fases del Overseer, interior del Área 51, Front Armor, Tow Trailer, Roof Gun, Steel Ram, Auto Gun como arma distinta, Minigun Ammo, catálogo de armas del original, Drum Launcher, animaciones de recarga/recoger/rescate/subir, pantalla de fin con estadísticas, códigos y Stamps.

## Cambios de la versión 21 (correcciones frente al original)
- Montajes del camión: Bed Gun (200 chatarra, antes "Torreta" a 260), Roof Gun (450), Auto Gun (1200, doble cadencia). Cada uno con su propio enfriamiento.
- Minigun Ammo: los montajes gastan munición del camión (120 máx.). Se compra en la tienda por $5 (+30). Empieza con 60.
- Nuevas mejoras de chatarra: Front Armor (los monstruos arrollados no dañan el camión), Steel Ram (más daño al arrollar) y Tow Trailer (+20 % al valor de venta por nivel).
- Armas nuevas: Heavy Sniper (largo alcance, $180) y Drum Launcher (explosivo, salpica a 3 objetivos, $240). Tienen munición propia.
- Códigos en la tienda: LAUNCH30 y MORESTAMPS dan $50 (una vez por jugador). OGFLAG se guarda, sin efecto visual todavía. Se muestra error con códigos no válidos o ya usados.
- Animaciones: el brazo del personaje se mueve al recargar (sin munición) y al recoger un objeto. Los supervivientes vibran mientras los rescatan.
- HUD: "Help Earl" con la distancia cuando Earl está en la carretera.
- Fin de partida: abatidos, rescatados y tiempo.
- Pendiente: balanza de venta, motel de Lucky Vance, núcleos Tesla del Overseer, interior del Área 51, uso de botiquines (ahora solo curan en el camión), visual de OG Flag, animación de subir al camión y resto de precios exactos del original.
