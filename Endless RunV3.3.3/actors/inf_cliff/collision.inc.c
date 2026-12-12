// Acantilado perimetral sellado (18 vertices, 20 tris, base y=-800, altura 1600..1760)
// 0: Estandar (talud SURFACE_VERY_SLIPPERY + muro/base/trasera SURFACE_DEFAULT)
const Collision inf_cliff_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(18),
    // Base enterrada (z = -400, y = -800): 0..2
    COL_VERTEX(-1000, -800, -400), COL_VERTEX(0, -800, -400), COL_VERTEX(1000, -800, -400),
    // Pie a ras de suelo (z = -400, y = 0): 3..5
    COL_VERTEX(-1000,    0, -400), COL_VERTEX(0,    0, -400), COL_VERTEX(1000,    0, -400),
    // Hombro del talud empinado (z = +120, y = 620/680): 6..8
    COL_VERTEX(-1000,  620,  120), COL_VERTEX(0,  680,  120), COL_VERTEX(1000,  620,  120),
    // Cresta frontal (z = +120, y = 1600/1760): 9..11
    COL_VERTEX(-1000, 1600,  120), COL_VERTEX(0, 1760,  120), COL_VERTEX(1000, 1600,  120),
    // Cresta trasera (z = +420, y = 1600/1760): 12..14
    COL_VERTEX(-1000, 1600,  420), COL_VERTEX(0, 1760,  420), COL_VERTEX(1000, 1600,  420),
    // Base trasera (z = +420, y = -800): 15..17
    COL_VERTEX(-1000, -800,  420), COL_VERTEX(0, -800,  420), COL_VERTEX(1000, -800,  420),

    COL_TRI_INIT(SURFACE_VERY_SLIPPERY, 4),
    COL_TRI(3, 6, 7), COL_TRI(3, 7, 4),
    COL_TRI(4, 7, 8), COL_TRI(4, 8, 5),

    COL_TRI_INIT(SURFACE_DEFAULT, 16),
    COL_TRI( 0,  3,  4), COL_TRI( 0,  4,  1), // Base frontal (-Z)
    COL_TRI( 1,  4,  5), COL_TRI( 1,  5,  2),
    COL_TRI( 6,  9, 10), COL_TRI( 6, 10,  7), // Pared superior (-Z)
    COL_TRI( 7, 10, 11), COL_TRI( 7, 11,  8),
    COL_TRI( 9, 12, 13), COL_TRI( 9, 13, 10), // Corona (+Y)
    COL_TRI(10, 13, 14), COL_TRI(10, 14, 11),
    COL_TRI(12, 15, 16), COL_TRI(12, 16, 13), // Pared trasera (+Z)
    COL_TRI(13, 16, 17), COL_TRI(13, 17, 14),
    COL_TRI_STOP(),
    COL_END(),
};

// 1: Acantilado helado (talud SURFACE_ICE, 20 tris)
const Collision inf_cliff_ice_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(18),
    COL_VERTEX(-1000, -800, -400), COL_VERTEX(0, -800, -400), COL_VERTEX(1000, -800, -400),
    COL_VERTEX(-1000,    0, -400), COL_VERTEX(0,    0, -400), COL_VERTEX(1000,    0, -400),
    COL_VERTEX(-1000,  620,  120), COL_VERTEX(0,  680,  120), COL_VERTEX(1000,  620,  120),
    COL_VERTEX(-1000, 1600,  120), COL_VERTEX(0, 1760,  120), COL_VERTEX(1000, 1600,  120),
    COL_VERTEX(-1000, 1600,  420), COL_VERTEX(0, 1760,  420), COL_VERTEX(1000, 1600,  420),
    COL_VERTEX(-1000, -800,  420), COL_VERTEX(0, -800,  420), COL_VERTEX(1000, -800,  420),

    COL_TRI_INIT(SURFACE_ICE, 4),
    COL_TRI(3, 6, 7), COL_TRI(3, 7, 4),
    COL_TRI(4, 7, 8), COL_TRI(4, 8, 5),

    COL_TRI_INIT(SURFACE_DEFAULT, 16),
    COL_TRI( 0,  3,  4), COL_TRI( 0,  4,  1),
    COL_TRI( 1,  4,  5), COL_TRI( 1,  5,  2),
    COL_TRI( 6,  9, 10), COL_TRI( 6, 10,  7),
    COL_TRI( 7, 10, 11), COL_TRI( 7, 11,  8),
    COL_TRI( 9, 12, 13), COL_TRI( 9, 13, 10),
    COL_TRI(10, 13, 14), COL_TRI(10, 14, 11),
    COL_TRI(12, 15, 16), COL_TRI(12, 16, 13),
    COL_TRI(13, 16, 17), COL_TRI(13, 17, 14),
    COL_TRI_STOP(),
    COL_END(),
};

// 2: Borde volcanico (talud SURFACE_BURNING, 20 tris)
const Collision inf_cliff_lava_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(18),
    COL_VERTEX(-1000, -800, -400), COL_VERTEX(0, -800, -400), COL_VERTEX(1000, -800, -400),
    COL_VERTEX(-1000,    0, -400), COL_VERTEX(0,    0, -400), COL_VERTEX(1000,    0, -400),
    COL_VERTEX(-1000,  620,  120), COL_VERTEX(0,  680,  120), COL_VERTEX(1000,  620,  120),
    COL_VERTEX(-1000, 1600,  120), COL_VERTEX(0, 1760,  120), COL_VERTEX(1000, 1600,  120),
    COL_VERTEX(-1000, 1600,  420), COL_VERTEX(0, 1760,  420), COL_VERTEX(1000, 1600,  420),
    COL_VERTEX(-1000, -800,  420), COL_VERTEX(0, -800,  420), COL_VERTEX(1000, -800,  420),

    COL_TRI_INIT(SURFACE_BURNING, 4),
    COL_TRI(3, 6, 7), COL_TRI(3, 7, 4),
    COL_TRI(4, 7, 8), COL_TRI(4, 8, 5),

    COL_TRI_INIT(SURFACE_DEFAULT, 16),
    COL_TRI( 0,  3,  4), COL_TRI( 0,  4,  1),
    COL_TRI( 1,  4,  5), COL_TRI( 1,  5,  2),
    COL_TRI( 6,  9, 10), COL_TRI( 6, 10,  7),
    COL_TRI( 7, 10, 11), COL_TRI( 7, 11,  8),
    COL_TRI( 9, 12, 13), COL_TRI( 9, 13, 10),
    COL_TRI(10, 13, 14), COL_TRI(10, 14, 11),
    COL_TRI(12, 15, 16), COL_TRI(12, 16, 13),
    COL_TRI(13, 16, 17), COL_TRI(13, 17, 14),
    COL_TRI_STOP(),
    COL_END(),
};