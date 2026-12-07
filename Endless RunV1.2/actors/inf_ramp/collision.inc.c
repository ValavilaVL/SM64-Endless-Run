const Collision inf_ramp_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(8),
    COL_VERTEX(-250,    0, -250), // 0: inicio-izq (bajo)
    COL_VERTEX( 250,    0, -250), // 1: inicio-der (bajo)
    COL_VERTEX(-250,  250,  250), // 2: cima-izq (alto)
    COL_VERTEX( 250,  250,  250), // 3: cima-der (alto)
    COL_VERTEX(-250, -100, -250), // 4: base atras-izq
    COL_VERTEX( 250, -100, -250), // 5: base atras-der
    COL_VERTEX(-250, -100,  250), // 6: base frente-izq
    COL_VERTEX( 250, -100,  250), // 7: base frente-der
    COL_TRI_INIT(SURFACE_DEFAULT, 12),
    COL_TRI(0, 2, 3), COL_TRI(0, 3, 1), // Pendiente (+Y, -Z)
    COL_TRI(2, 6, 7), COL_TRI(2, 7, 3), // Frente vertical (+Z)
    COL_TRI(1, 5, 4), COL_TRI(1, 4, 0), // Faldón trasero (-Z)
    COL_TRI(4, 5, 7), COL_TRI(4, 7, 6), // Base inferior (-Y)
    COL_TRI(3, 7, 5), COL_TRI(3, 5, 1), // Derecha (+X)
    COL_TRI(0, 4, 6), COL_TRI(0, 6, 2), // Izquierda (-X)
    COL_TRI_STOP(),
    COL_END(),
};