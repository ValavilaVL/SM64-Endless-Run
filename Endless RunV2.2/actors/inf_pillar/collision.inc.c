// 0: Columna hexagonal r=160, alto 600u (base y=0, 12 vertices, 20 tris)
const Collision inf_pillar_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(12),
    // Tapa superior (y = 600): 0..5
    COL_VERTEX(   0, 600,  160),
    COL_VERTEX( 139, 600,   80),
    COL_VERTEX( 139, 600,  -80),
    COL_VERTEX(   0, 600, -160),
    COL_VERTEX(-139, 600,  -80),
    COL_VERTEX(-139, 600,   80),
    // Base inferior (y = 0): 6..11
    COL_VERTEX(   0,   0,  160),
    COL_VERTEX( 139,   0,   80),
    COL_VERTEX( 139,   0,  -80),
    COL_VERTEX(   0,   0, -160),
    COL_VERTEX(-139,   0,  -80),
    COL_VERTEX(-139,   0,   80),

    COL_TRI_INIT(SURFACE_DEFAULT, 20),
    // Tapa superior (+Y, 4 tris)
    COL_TRI(0, 1, 2), COL_TRI(0, 2, 3), COL_TRI(0, 3, 4), COL_TRI(0, 4, 5),
    // Base inferior (-Y, 4 tris)
    COL_TRI(6, 8, 7), COL_TRI(6, 9, 8), COL_TRI(6, 10, 9), COL_TRI(6, 11, 10),
    // 6 caras verticales (12 tris)
    COL_TRI(0,  6,  7), COL_TRI(0,  7, 1),
    COL_TRI(1,  7,  8), COL_TRI(1,  8, 2),
    COL_TRI(2,  8,  9), COL_TRI(2,  9, 3),
    COL_TRI(3,  9, 10), COL_TRI(3, 10, 4),
    COL_TRI(4, 10, 11), COL_TRI(4, 11, 5),
    COL_TRI(5, 11,  6), COL_TRI(5,  6, 0),
    COL_TRI_STOP(),
    COL_END(),
};

// 1: Columna helada (tapa superior SURFACE_ICE, caras laterales SURFACE_DEFAULT, 20 tris)
const Collision inf_pillar_ice_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(12),
    COL_VERTEX(   0, 600,  160),
    COL_VERTEX( 139, 600,   80),
    COL_VERTEX( 139, 600,  -80),
    COL_VERTEX(   0, 600, -160),
    COL_VERTEX(-139, 600,  -80),
    COL_VERTEX(-139, 600,   80),
    COL_VERTEX(   0,   0,  160),
    COL_VERTEX( 139,   0,   80),
    COL_VERTEX( 139,   0,  -80),
    COL_VERTEX(   0,   0, -160),
    COL_VERTEX(-139,   0,  -80),
    COL_VERTEX(-139,   0,   80),

    COL_TRI_INIT(SURFACE_ICE, 4),
    COL_TRI(0, 1, 2), COL_TRI(0, 2, 3), COL_TRI(0, 3, 4), COL_TRI(0, 4, 5),

    COL_TRI_INIT(SURFACE_DEFAULT, 16),
    COL_TRI(6, 8, 7), COL_TRI(6, 9, 8), COL_TRI(6, 10, 9), COL_TRI(6, 11, 10),
    COL_TRI(0,  6,  7), COL_TRI(0,  7, 1),
    COL_TRI(1,  7,  8), COL_TRI(1,  8, 2),
    COL_TRI(2,  8,  9), COL_TRI(2,  9, 3),
    COL_TRI(3,  9, 10), COL_TRI(3, 10, 4),
    COL_TRI(4, 10, 11), COL_TRI(4, 11, 5),
    COL_TRI(5, 11,  6), COL_TRI(5,  6, 0),
    COL_TRI_STOP(),
    COL_END(),
};