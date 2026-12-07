const Collision inf_ramp_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(6),
    COL_VERTEX(-250,   0, -250),
    COL_VERTEX( 250,   0, -250),
    COL_VERTEX( 250, 250,  250),
    COL_VERTEX(-250, 250,  250),
    COL_VERTEX( 250,   0,  250),
    COL_VERTEX(-250,   0,  250),
    COL_TRI_INIT(SURFACE_DEFAULT, 8),
    // Superficie inclinada superior (normal +Y, -Z)
    COL_TRI(0, 3, 2),
    COL_TRI(0, 2, 1),
    // Pared trasera vertical solida (normal +Z)
    COL_TRI(5, 4, 2),
    COL_TRI(5, 2, 3),
    // Costado derecho solido (normal +X)
    COL_TRI(1, 2, 4),
    // Costado izquierdo solido (normal -X)
    COL_TRI(0, 5, 3),
    // Base inferior a ras de y=0 (normal -Y)
    COL_TRI(0, 1, 4),
    COL_TRI(0, 4, 5),
    COL_TRI_STOP(),
    COL_END()
};