const Collision inf_hill_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(8),
    COL_VERTEX(-250,    0, -250), // 0: atras-izq arriba
    COL_VERTEX(-250,  160,  250), // 1: frente-izq arriba
    COL_VERTEX( 250,  160,  250), // 2: frente-der arriba
    COL_VERTEX( 250,    0, -250), // 3: atras-der arriba
    COL_VERTEX(-250, -200, -250), // 4: atras-izq abajo
    COL_VERTEX(-250, -200,  250), // 5: frente-izq abajo
    COL_VERTEX( 250, -200,  250), // 6: frente-der abajo
    COL_VERTEX( 250, -200, -250), // 7: atras-der abajo
    COL_TRI_INIT(SURFACE_DEFAULT, 12),
    COL_TRI(0, 1, 2), COL_TRI(0, 2, 3), // Pendiente superior (+Y, -Z)
    COL_TRI(4, 7, 6), COL_TRI(4, 6, 5), // Base inferior (-Y)
    COL_TRI(1, 5, 6), COL_TRI(1, 6, 2), // Frente (+Z)
    COL_TRI(3, 7, 4), COL_TRI(3, 4, 0), // Atras (-Z)
    COL_TRI(2, 6, 7), COL_TRI(2, 7, 3), // Derecha (+X)
    COL_TRI(0, 4, 5), COL_TRI(0, 5, 1), // Izquierda (-X)
    COL_TRI_STOP(),
    COL_END(),
};