const Collision inf_ramp_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(6),
    COL_VERTEX(-250,   0, -250), // 0
    COL_VERTEX( 250,   0, -250), // 1
    COL_VERTEX(-250,   0,  250), // 2
    COL_VERTEX( 250,   0,  250), // 3
    COL_VERTEX(-250, 250,  250), // 4
    COL_VERTEX( 250, 250,  250), // 5
    COL_TRI_INIT(SURFACE_NOT_SLIPPERY, 8),
    COL_TRI(0, 4, 5), COL_TRI(0, 5, 1), // Slope
    COL_TRI(4, 2, 3), COL_TRI(4, 3, 5), // Front
    COL_TRI(0, 1, 3), COL_TRI(0, 3, 2), // Bottom
    COL_TRI(5, 3, 1),                   // Right
    COL_TRI(4, 0, 2),                   // Left
    COL_TRI_STOP(),
    COL_END(),
};