// 1) Meseta plana (24 tris)
const Collision inf_mtn_summit_flat_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(17),
    COL_VERTEX(    0,     0,     0),
    COL_VERTEX( 1480,     0,     0), COL_VERTEX( 1047,     0,  1047),
    COL_VERTEX(    0,     0,  1480), COL_VERTEX(-1047,     0,  1047),
    COL_VERTEX(-1480,     0,     0), COL_VERTEX(-1047,     0, -1047),
    COL_VERTEX(    0,     0, -1480), COL_VERTEX( 1047,     0, -1047),
    COL_VERTEX( 1480, -1250,     0), COL_VERTEX( 1047, -1250,  1047),
    COL_VERTEX(    0, -1250,  1480), COL_VERTEX(-1047, -1250,  1047),
    COL_VERTEX(-1480, -1250,     0), COL_VERTEX(-1047, -1250, -1047),
    COL_VERTEX(    0, -1250, -1480), COL_VERTEX( 1047, -1250, -1047),
    COL_TRI_INIT(SURFACE_DEFAULT, 24),
    COL_TRI(0, 2, 1), COL_TRI(0, 3, 2), COL_TRI(0, 4, 3), COL_TRI(0, 5, 4),
    COL_TRI(0, 6, 5), COL_TRI(0, 7, 6), COL_TRI(0, 8, 7), COL_TRI(0, 1, 8),
    COL_TRI(1, 10,  9), COL_TRI(1, 2, 10), COL_TRI(2, 11, 10), COL_TRI(2, 3, 11),
    COL_TRI(3, 12, 11), COL_TRI(3, 4, 12), COL_TRI(4, 13, 12), COL_TRI(4, 5, 13),
    COL_TRI(5, 14, 13), COL_TRI(5, 6, 14), COL_TRI(6, 15, 14), COL_TRI(6, 7, 15),
    COL_TRI(7, 16, 15), COL_TRI(7, 8, 16), COL_TRI(8,  9, 16), COL_TRI(8, 1,  9),
    COL_TRI_STOP(),
    COL_END(),
};

// 2) Mirador + Pico afilado (29 tris)
const Collision inf_mtn_summit_peak_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(23),
    COL_VERTEX(    0,     0,     0),
    COL_VERTEX( 1480,     0,     0), COL_VERTEX( 1047,     0,  1047),
    COL_VERTEX(    0,     0,  1480), COL_VERTEX(-1047,     0,  1047),
    COL_VERTEX(-1480,     0,     0), COL_VERTEX(-1047,     0, -1047),
    COL_VERTEX(    0,     0, -1480), COL_VERTEX( 1047,     0, -1047),
    COL_VERTEX( 1480, -1250,     0), COL_VERTEX( 1047, -1250,  1047),
    COL_VERTEX(    0, -1250,  1480), COL_VERTEX(-1047, -1250,  1047),
    COL_VERTEX(-1480, -1250,     0), COL_VERTEX(-1047, -1250, -1047),
    COL_VERTEX(    0, -1250, -1480), COL_VERTEX( 1047, -1250, -1047),
    COL_VERTEX(-1120,    0,   380), COL_VERTEX( -260,    0,  -240),
    COL_VERTEX(  380,    0, -1120), COL_VERTEX( -460,    0, -1400),
    COL_VERTEX(-1400,    0,  -460), COL_VERTEX( -560, 1460,  -560),
    COL_TRI_INIT(SURFACE_DEFAULT, 24),
    COL_TRI(0, 2, 1), COL_TRI(0, 3, 2), COL_TRI(0, 4, 3), COL_TRI(0, 5, 4),
    COL_TRI(0, 6, 5), COL_TRI(0, 7, 6), COL_TRI(0, 8, 7), COL_TRI(0, 1, 8),
    COL_TRI(1, 10,  9), COL_TRI(1, 2, 10), COL_TRI(2, 11, 10), COL_TRI(2, 3, 11),
    COL_TRI(3, 12, 11), COL_TRI(3, 4, 12), COL_TRI(4, 13, 12), COL_TRI(4, 5, 13),
    COL_TRI(5, 14, 13), COL_TRI(5, 6, 14), COL_TRI(6, 15, 14), COL_TRI(6, 7, 15),
    COL_TRI(7, 16, 15), COL_TRI(7, 8, 16), COL_TRI(8,  9, 16), COL_TRI(8, 1,  9),
    COL_TRI_INIT(SURFACE_VERY_SLIPPERY, 5),
    COL_TRI(17, 18, 22), COL_TRI(18, 19, 22), COL_TRI(19, 20, 22),
    COL_TRI(20, 21, 22), COL_TRI(21, 17, 22),
    COL_TRI_STOP(),
    COL_END(),
};

// 3) Crater nadable sellado (56 tris: 16 aro + 16 pared interior + 8 fondo Y=-420 + 16 pared exterior R=1480)
const Collision inf_mtn_summit_crater_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(33),
    // 0: centro fondo cuenca (Y=-420)
    COL_VERTEX(    0, -420,     0),
    // 1..8: borde interior (R=780, Y=0)
    COL_VERTEX(  780,    0,     0), COL_VERTEX(  552,    0,   552),
    COL_VERTEX(    0,    0,   780), COL_VERTEX( -552,    0,   552),
    COL_VERTEX( -780,    0,     0), COL_VERTEX( -552,    0,  -552),
    COL_VERTEX(    0,    0,  -780), COL_VERTEX(  552,    0,  -552),
    // 9..16: borde exterior unificado (R=1480, Y=0)
    COL_VERTEX( 1480,    0,     0), COL_VERTEX( 1047,    0,  1047),
    COL_VERTEX(    0,    0,  1480), COL_VERTEX(-1047,    0,  1047),
    COL_VERTEX(-1480,    0,     0), COL_VERTEX(-1047,    0, -1047),
    COL_VERTEX(    0,    0, -1480), COL_VERTEX( 1047,    0, -1047),
    // 17..24: borde fondo interior (R=780, Y=-420)
    COL_VERTEX(  780, -420,     0), COL_VERTEX(  552, -420,   552),
    COL_VERTEX(    0, -420,   780), COL_VERTEX( -552, -420,   552),
    COL_VERTEX( -780, -420,     0), COL_VERTEX( -552, -420,  -552),
    COL_VERTEX(    0, -420,  -780), COL_VERTEX(  552, -420,  -552),
    // 25..32: base pared exterior (R=1480, Y=-1250)
    COL_VERTEX( 1480, -1250,    0), COL_VERTEX( 1047, -1250, 1047),
    COL_VERTEX(    0, -1250, 1480), COL_VERTEX(-1047, -1250, 1047),
    COL_VERTEX(-1480, -1250,    0), COL_VERTEX(-1047, -1250,-1047),
    COL_VERTEX(    0, -1250,-1480), COL_VERTEX( 1047, -1250,-1047),

    COL_TRI_INIT(SURFACE_DEFAULT, 56),
    // Aro superior caminable (16 tris)
    COL_TRI(1, 10,  9), COL_TRI(1, 2, 10), COL_TRI(2, 11, 10), COL_TRI(2, 3, 11),
    COL_TRI(3, 12, 11), COL_TRI(3, 4, 12), COL_TRI(4, 13, 12), COL_TRI(4, 5, 13),
    COL_TRI(5, 14, 13), COL_TRI(5, 6, 14), COL_TRI(6, 15, 14), COL_TRI(6, 7, 15),
    COL_TRI(7, 16, 15), COL_TRI(7, 8, 16), COL_TRI(8,  9, 16), COL_TRI(8, 1,  9),
    // Paredes interiores del crater (16 tris)
    COL_TRI(1, 17, 18), COL_TRI(1, 18, 2), COL_TRI(2, 18, 19), COL_TRI(2, 19, 3),
    COL_TRI(3, 19, 20), COL_TRI(3, 20, 4), COL_TRI(4, 20, 21), COL_TRI(4, 21, 5),
    COL_TRI(5, 21, 22), COL_TRI(5, 22, 6), COL_TRI(6, 22, 23), COL_TRI(6, 23, 7),
    COL_TRI(7, 23, 24), COL_TRI(7, 24, 8), COL_TRI(8, 24, 17), COL_TRI(8, 17, 1),
    // Fondo del crater (8 tris)
    COL_TRI(0, 18, 17), COL_TRI(0, 19, 18), COL_TRI(0, 20, 19), COL_TRI(0, 21, 20),
    COL_TRI(0, 22, 21), COL_TRI(0, 23, 22), COL_TRI(0, 24, 23), COL_TRI(0, 17, 24),
    // Paredes exteriores selladas (16 tris)
    COL_TRI( 9, 26, 25), COL_TRI( 9, 10, 26), COL_TRI(10, 27, 26), COL_TRI(10, 11, 27),
    COL_TRI(11, 28, 27), COL_TRI(11, 12, 28), COL_TRI(12, 29, 28), COL_TRI(12, 13, 29),
    COL_TRI(13, 30, 29), COL_TRI(13, 14, 30), COL_TRI(14, 31, 30), COL_TRI(14, 15, 31),
    COL_TRI(15, 32, 31), COL_TRI(15, 16, 32), COL_TRI(16, 25, 32), COL_TRI(16,  9, 25),
    COL_TRI_STOP(),
    COL_END(),
};