// 0: Puente / pasarela con arco suave (+28u en el centro, 10 vertices, 16 tris)
const Collision inf_bridge_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(10),
    COL_VERTEX(-200,   0, -500), // 0: atras-izq arriba
    COL_VERTEX( 200,   0, -500), // 1: atras-der arriba
    COL_VERTEX(-200,  28,    0), // 2: centro-izq arriba
    COL_VERTEX( 200,  28,    0), // 3: centro-der arriba
    COL_VERTEX(-200,   0,  500), // 4: frente-izq arriba
    COL_VERTEX( 200,   0,  500), // 5: frente-der arriba
    COL_VERTEX(-200, -60, -500), // 6: atras-izq abajo
    COL_VERTEX( 200, -60, -500), // 7: atras-der abajo
    COL_VERTEX(-200, -60,  500), // 8: frente-izq abajo
    COL_VERTEX( 200, -60,  500), // 9: frente-der abajo

    COL_TRI_INIT(SURFACE_DEFAULT, 16),
    // Tablero superior (4 tris)
    COL_TRI(0, 2, 3), COL_TRI(0, 3, 1),
    COL_TRI(2, 4, 5), COL_TRI(2, 5, 3),
    // Base inferior (-Y, 2 tris)
    COL_TRI(6, 7, 9), COL_TRI(6, 9, 8),
    // Extremos +Z y -Z (4 tris)
    COL_TRI(4, 8, 9), COL_TRI(4, 9, 5),
    COL_TRI(1, 7, 6), COL_TRI(1, 6, 0),
    // Costado derecho +X (3 tris)
    COL_TRI(5, 9, 7), COL_TRI(5, 7, 3), COL_TRI(3, 7, 1),
    // Costado izquierdo -X (3 tris)
    COL_TRI(0, 6, 8), COL_TRI(0, 8, 2), COL_TRI(2, 8, 4),
    COL_TRI_STOP(),
    COL_END(),
};

// 1: Puente helado (tablero superior SURFACE_ICE, 16 tris)
const Collision inf_bridge_ice_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(10),
    COL_VERTEX(-200,   0, -500),
    COL_VERTEX( 200,   0, -500),
    COL_VERTEX(-200,  28,    0),
    COL_VERTEX( 200,  28,    0),
    COL_VERTEX(-200,   0,  500),
    COL_VERTEX( 200,   0,  500),
    COL_VERTEX(-200, -60, -500),
    COL_VERTEX( 200, -60, -500),
    COL_VERTEX(-200, -60,  500),
    COL_VERTEX( 200, -60,  500),

    COL_TRI_INIT(SURFACE_ICE, 4),
    COL_TRI(0, 2, 3), COL_TRI(0, 3, 1),
    COL_TRI(2, 4, 5), COL_TRI(2, 5, 3),

    COL_TRI_INIT(SURFACE_DEFAULT, 12),
    COL_TRI(6, 7, 9), COL_TRI(6, 9, 8),
    COL_TRI(4, 8, 9), COL_TRI(4, 9, 5),
    COL_TRI(1, 7, 6), COL_TRI(1, 6, 0),
    COL_TRI(5, 9, 7), COL_TRI(5, 7, 3), COL_TRI(3, 7, 1),
    COL_TRI(0, 6, 8), COL_TRI(0, 8, 2), COL_TRI(2, 8, 4),
    COL_TRI_STOP(),
    COL_END(),
};