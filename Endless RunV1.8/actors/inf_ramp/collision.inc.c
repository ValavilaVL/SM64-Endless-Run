// 0: Rampa de ascenso firme (pendiente SURFACE_NOT_SLIPPERY, 12 tris, base en y = -60)
const Collision inf_ramp_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(8),
    COL_VERTEX(-250,   0, -250), // 0: pie izq arriba
    COL_VERTEX( 250,   0, -250), // 1: pie der arriba
    COL_VERTEX( 250, 250,  250), // 2: cresta der arriba
    COL_VERTEX(-250, 250,  250), // 3: cresta izq arriba
    COL_VERTEX(-250, -60, -250), // 4: pie izq abajo
    COL_VERTEX( 250, -60, -250), // 5: pie der abajo
    COL_VERTEX( 250, -60,  250), // 6: cresta der abajo
    COL_VERTEX(-250, -60,  250), // 7: cresta izq abajo
    COL_TRI_INIT(SURFACE_NOT_SLIPPERY, 2),
    COL_TRI(0, 3, 2),
    COL_TRI(0, 2, 1),
    COL_TRI_INIT(SURFACE_DEFAULT, 10),
    COL_TRI(7, 6, 2), COL_TRI(7, 2, 3), // Pared trasera (+Z)
    COL_TRI(1, 5, 4), COL_TRI(1, 4, 0), // Labio frontal (-Z)
    COL_TRI(1, 2, 6), COL_TRI(1, 6, 5), // Costado der (+X)
    COL_TRI(0, 4, 7), COL_TRI(0, 7, 3), // Costado izq (-X)
    COL_TRI(4, 5, 6), COL_TRI(4, 6, 7), // Base inferior (-Y, en y = -60)
    COL_TRI_STOP(),
    COL_END(),
};

// 1: Rampa de inercia / descenso (pendiente SURFACE_DEFAULT para dives/slides, 12 tris)
const Collision inf_ramp_slide_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(8),
    COL_VERTEX(-250,   0, -250),
    COL_VERTEX( 250,   0, -250),
    COL_VERTEX( 250, 250,  250),
    COL_VERTEX(-250, 250,  250),
    COL_VERTEX(-250, -60, -250),
    COL_VERTEX( 250, -60, -250),
    COL_VERTEX( 250, -60,  250),
    COL_VERTEX(-250, -60,  250),
    COL_TRI_INIT(SURFACE_DEFAULT, 12),
    COL_TRI(0, 3, 2), COL_TRI(0, 2, 1),
    COL_TRI(7, 6, 2), COL_TRI(7, 2, 3),
    COL_TRI(1, 5, 4), COL_TRI(1, 4, 0),
    COL_TRI(1, 2, 6), COL_TRI(1, 6, 5),
    COL_TRI(0, 4, 7), COL_TRI(0, 7, 3),
    COL_TRI(4, 5, 6), COL_TRI(4, 6, 7),
    COL_TRI_STOP(),
    COL_END(),
};

// 2: Rampa helada (pendiente SURFACE_ICE, 12 tris)
const Collision inf_ramp_ice_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(8),
    COL_VERTEX(-250,   0, -250),
    COL_VERTEX( 250,   0, -250),
    COL_VERTEX( 250, 250,  250),
    COL_VERTEX(-250, 250,  250),
    COL_VERTEX(-250, -60, -250),
    COL_VERTEX( 250, -60, -250),
    COL_VERTEX( 250, -60,  250),
    COL_VERTEX(-250, -60,  250),
    COL_TRI_INIT(SURFACE_ICE, 2),
    COL_TRI(0, 3, 2),
    COL_TRI(0, 2, 1),
    COL_TRI_INIT(SURFACE_DEFAULT, 10),
    COL_TRI(7, 6, 2), COL_TRI(7, 2, 3),
    COL_TRI(1, 5, 4), COL_TRI(1, 4, 0),
    COL_TRI(1, 2, 6), COL_TRI(1, 6, 5),
    COL_TRI(0, 4, 7), COL_TRI(0, 7, 3),
    COL_TRI(4, 5, 6), COL_TRI(4, 6, 7),
    COL_TRI_STOP(),
    COL_END(),
};