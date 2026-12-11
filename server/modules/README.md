# Módulos del servidor (Nakama)

Aquí van los módulos de lógica del servidor (Lua o TypeScript compilado a JS). Nakama los carga al arrancar.

Siguiente paso previsto: mover al servidor la apertura de huevos (gacha) y la billetera de gemas,
para que el cliente no pueda modificarlas. Hoy el servidor guarda cuentas, sesiones y la partida
en la nube (colección, barajas, gemas) en PostgreSQL.
