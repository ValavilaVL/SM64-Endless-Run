// Macro-terreno ondulado 2000x2000u con paredes laterales solidas (29 vertices, 40 tris)
// 0: Suelo firme estandar (pradera / piedra / tierra)
const Collision inf_terrain_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(29),
    // Superficie superior 5x5 (0..24)
    COL_VERTEX(-1000,    0, -1000), COL_VERTEX(-500,   0, -1000), COL_VERTEX(   0,   0, -1000), COL_VERTEX( 500,   0, -1000), COL_VERTEX(1000,    0, -1000),
    COL_VERTEX(-1000,    0,  -500), COL_VERTEX(-500,  48,  -500), COL_VERTEX(   0,  85,  -500), COL_VERTEX( 500,  32,  -500), COL_VERTEX(1000,    0,  -500),
    COL_VERTEX(-1000,    0,     0), COL_VERTEX(-500,  70,     0), COL_VERTEX(   0, 110,     0), COL_VERTEX( 500,  24,     0), COL_VERTEX(1000,    0,     0),
    COL_VERTEX(-1000,    0,   500), COL_VERTEX(-500,  18,   500), COL_VERTEX(   0,  52,   500), COL_VERTEX( 500, -28,   500), COL_VERTEX(1000,    0,   500),
    COL_VERTEX(-1000,    0,  1000), COL_VERTEX(-500,   0,  1000), COL_VERTEX(   0,   0,  1000), COL_VERTEX( 500,   0,  1000), COL_VERTEX(1000,    0,  1000),
    // Esquinas inferiores del faldon lateral en y = -680 (25..28)
    COL_VERTEX(-1000, -680, -1000), // 25: atras-izq
    COL_VERTEX( 1000, -680, -1000), // 26: atras-der
    COL_VERTEX( 1000, -680,  1000), // 27: frente-der
    COL_VERTEX(-1000, -680,  1000), // 28: frente-izq

    COL_TRI_INIT(SURFACE_DEFAULT, 40),
    // Relieve superior (32 tris)
    COL_TRI( 0,  5,  6), COL_TRI( 0,  6,  1), COL_TRI( 1,  6,  7), COL_TRI( 1,  7,  2),
    COL_TRI( 2,  7,  8), COL_TRI( 2,  8,  3), COL_TRI( 3,  8,  9), COL_TRI( 3,  9,  4),
    COL_TRI( 5, 10, 11), COL_TRI( 5, 11,  6), COL_TRI( 6, 11, 12), COL_TRI( 6, 12,  7),
    COL_TRI( 7, 12, 13), COL_TRI( 7, 13,  8), COL_TRI( 8, 13, 14), COL_TRI( 8, 14,  9),
    COL_TRI(10, 15, 16), COL_TRI(10, 16, 11), COL_TRI(11, 16, 17), COL_TRI(11, 17, 12),
    COL_TRI(12, 17, 18), COL_TRI(12, 18, 13), COL_TRI(13, 18, 19), COL_TRI(13, 19, 14),
    COL_TRI(15, 20, 21), COL_TRI(15, 21, 16), COL_TRI(16, 21, 22), COL_TRI(16, 22, 17),
    COL_TRI(17, 22, 23), COL_TRI(17, 23, 18), COL_TRI(18, 23, 24), COL_TRI(18, 24, 19),
    // 4 paredes laterales solidas (8 tris con normales hacia afuera)
    COL_TRI(20, 28, 27), COL_TRI(20, 27, 24), // +Z
    COL_TRI( 4, 26, 25), COL_TRI( 4, 25,  0), // -Z
    COL_TRI(24, 27, 26), COL_TRI(24, 26,  4), // +X
    COL_TRI( 0, 25, 28), COL_TRI( 0, 28, 20), // -X
    COL_TRI_STOP(),
    COL_END(),
};

// 1: Terreno helado (32 tris SURFACE_ICE + 8 paredes SURFACE_DEFAULT)
const Collision inf_terrain_ice_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(29),
    COL_VERTEX(-1000,    0, -1000), COL_VERTEX(-500,   0, -1000), COL_VERTEX(   0,   0, -1000), COL_VERTEX( 500,   0, -1000), COL_VERTEX(1000,    0, -1000),
    COL_VERTEX(-1000,    0,  -500), COL_VERTEX(-500,  48,  -500), COL_VERTEX(   0,  85,  -500), COL_VERTEX( 500,  32,  -500), COL_VERTEX(1000,    0,  -500),
    COL_VERTEX(-1000,    0,     0), COL_VERTEX(-500,  70,     0), COL_VERTEX(   0, 110,     0), COL_VERTEX( 500,  24,     0), COL_VERTEX(1000,    0,     0),
    COL_VERTEX(-1000,    0,   500), COL_VERTEX(-500,  18,   500), COL_VERTEX(   0,  52,   500), COL_VERTEX( 500, -28,   500), COL_VERTEX(1000,    0,   500),
    COL_VERTEX(-1000,    0,  1000), COL_VERTEX(-500,   0,  1000), COL_VERTEX(   0,   0,  1000), COL_VERTEX( 500,   0,  1000), COL_VERTEX(1000,    0,  1000),
    COL_VERTEX(-1000, -680, -1000), COL_VERTEX(1000, -680, -1000), COL_VERTEX(1000, -680, 1000), COL_VERTEX(-1000, -680, 1000),

    COL_TRI_INIT(SURFACE_ICE, 32),
    COL_TRI( 0,  5,  6), COL_TRI( 0,  6,  1), COL_TRI( 1,  6,  7), COL_TRI( 1,  7,  2),
    COL_TRI( 2,  7,  8), COL_TRI( 2,  8,  3), COL_TRI( 3,  8,  9), COL_TRI( 3,  9,  4),
    COL_TRI( 5, 10, 11), COL_TRI( 5, 11,  6), COL_TRI( 6, 11, 12), COL_TRI( 6, 12,  7),
    COL_TRI( 7, 12, 13), COL_TRI( 7, 13,  8), COL_TRI( 8, 13, 14), COL_TRI( 8, 14,  9),
    COL_TRI(10, 15, 16), COL_TRI(10, 16, 11), COL_TRI(11, 16, 17), COL_TRI(11, 17, 12),
    COL_TRI(12, 17, 18), COL_TRI(12, 18, 13), COL_TRI(13, 18, 19), COL_TRI(13, 19, 14),
    COL_TRI(15, 20, 21), COL_TRI(15, 21, 16), COL_TRI(16, 21, 22), COL_TRI(16, 22, 17),
    COL_TRI(17, 22, 23), COL_TRI(17, 23, 18), COL_TRI(18, 23, 24), COL_TRI(18, 24, 19),
    COL_TRI_INIT(SURFACE_DEFAULT, 8),
    COL_TRI(20, 28, 27), COL_TRI(20, 27, 24),
    COL_TRI( 4, 26, 25), COL_TRI( 4, 25,  0),
    COL_TRI(24, 27, 26), COL_TRI(24, 26,  4),
    COL_TRI( 0, 25, 28), COL_TRI( 0, 28, 20),
    COL_TRI_STOP(),
    COL_END(),
};

// 2: Terreno de arena movediza superficial (32 tris SURFACE_SHALLOW_QUICKSAND + 8 paredes)
const Collision inf_terrain_sand_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(29),
    COL_VERTEX(-1000,    0, -1000), COL_VERTEX(-500,   0, -1000), COL_VERTEX(   0,   0, -1000), COL_VERTEX( 500,   0, -1000), COL_VERTEX(1000,    0, -1000),
    COL_VERTEX(-1000,    0,  -500), COL_VERTEX(-500,  48,  -500), COL_VERTEX(   0,  85,  -500), COL_VERTEX( 500,  32,  -500), COL_VERTEX(1000,    0,  -500),
    COL_VERTEX(-1000,    0,     0), COL_VERTEX(-500,  70,     0), COL_VERTEX(   0, 110,     0), COL_VERTEX( 500,  24,     0), COL_VERTEX(1000,    0,     0),
    COL_VERTEX(-1000,    0,   500), COL_VERTEX(-500,  18,   500), COL_VERTEX(   0,  52,   500), COL_VERTEX( 500, -28,   500), COL_VERTEX(1000,    0,   500),
    COL_VERTEX(-1000,    0,  1000), COL_VERTEX(-500,   0,  1000), COL_VERTEX(   0,   0,  1000), COL_VERTEX( 500,   0,  1000), COL_VERTEX(1000,    0,  1000),
    COL_VERTEX(-1000, -680, -1000), COL_VERTEX(1000, -680, -1000), COL_VERTEX(1000, -680, 1000), COL_VERTEX(-1000, -680, 1000),

    COL_TRI_INIT(SURFACE_SHALLOW_QUICKSAND, 32),
    COL_TRI( 0,  5,  6), COL_TRI( 0,  6,  1), COL_TRI( 1,  6,  7), COL_TRI( 1,  7,  2),
    COL_TRI( 2,  7,  8), COL_TRI( 2,  8,  3), COL_TRI( 3,  8,  9), COL_TRI( 3,  9,  4),
    COL_TRI( 5, 10, 11), COL_TRI( 5, 11,  6), COL_TRI( 6, 11, 12), COL_TRI( 6, 12,  7),
    COL_TRI( 7, 12, 13), COL_TRI( 7, 13,  8), COL_TRI( 8, 13, 14), COL_TRI( 8, 14,  9),
    COL_TRI(10, 15, 16), COL_TRI(10, 16, 11), COL_TRI(11, 16, 17), COL_TRI(11, 17, 12),
    COL_TRI(12, 17, 18), COL_TRI(12, 18, 13), COL_TRI(13, 18, 19), COL_TRI(13, 19, 14),
    COL_TRI(15, 20, 21), COL_TRI(15, 21, 16), COL_TRI(16, 21, 22), COL_TRI(16, 22, 17),
    COL_TRI(17, 22, 23), COL_TRI(17, 23, 18), COL_TRI(18, 23, 24), COL_TRI(18, 24, 19),
    COL_TRI_INIT(SURFACE_DEFAULT, 8),
    COL_TRI(20, 28, 27), COL_TRI(20, 27, 24),
    COL_TRI( 4, 26, 25), COL_TRI( 4, 25,  0),
    COL_TRI(24, 27, 26), COL_TRI(24, 26,  4),
    COL_TRI( 0, 25, 28), COL_TRI( 0, 28, 20),
    COL_TRI_STOP(),
    COL_END(),
};

// 3: Terreno volcanico / magma (32 tris SURFACE_BURNING + 8 paredes)
const Collision inf_terrain_lava_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(29),
    COL_VERTEX(-1000,    0, -1000), COL_VERTEX(-500,   0, -1000), COL_VERTEX(   0,   0, -1000), COL_VERTEX( 500,   0, -1000), COL_VERTEX(1000,    0, -1000),
    COL_VERTEX(-1000,    0,  -500), COL_VERTEX(-500,  48,  -500), COL_VERTEX(   0,  85,  -500), COL_VERTEX( 500,  32,  -500), COL_VERTEX(1000,    0,  -500),
    COL_VERTEX(-1000,    0,     0), COL_VERTEX(-500,  70,     0), COL_VERTEX(   0, 110,     0), COL_VERTEX( 500,  24,     0), COL_VERTEX(1000,    0,     0),
    COL_VERTEX(-1000,    0,   500), COL_VERTEX(-500,  18,   500), COL_VERTEX(   0,  52,   500), COL_VERTEX( 500, -28,   500), COL_VERTEX(1000,    0,   500),
    COL_VERTEX(-1000,    0,  1000), COL_VERTEX(-500,   0,  1000), COL_VERTEX(   0,   0,  1000), COL_VERTEX( 500,   0,  1000), COL_VERTEX(1000,    0,  1000),
    COL_VERTEX(-1000, -680, -1000), COL_VERTEX(1000, -680, -1000), COL_VERTEX(1000, -680, 1000), COL_VERTEX(-1000, -680, 1000),

    COL_TRI_INIT(SURFACE_BURNING, 32),
    COL_TRI( 0,  5,  6), COL_TRI( 0,  6,  1), COL_TRI( 1,  6,  7), COL_TRI( 1,  7,  2),
    COL_TRI( 2,  7,  8), COL_TRI( 2,  8,  3), COL_TRI( 3,  8,  9), COL_TRI( 3,  9,  4),
    COL_TRI( 5, 10, 11), COL_TRI( 5, 11,  6), COL_TRI( 6, 11, 12), COL_TRI( 6, 12,  7),
    COL_TRI( 7, 12, 13), COL_TRI( 7, 13,  8), COL_TRI( 8, 13, 14), COL_TRI( 8, 14,  9),
    COL_TRI(10, 15, 16), COL_TRI(10, 16, 11), COL_TRI(11, 16, 17), COL_TRI(11, 17, 12),
    COL_TRI(12, 17, 18), COL_TRI(12, 18, 13), COL_TRI(13, 18, 19), COL_TRI(13, 19, 14),
    COL_TRI(15, 20, 21), COL_TRI(15, 21, 16), COL_TRI(16, 21, 22), COL_TRI(16, 22, 17),
    COL_TRI(17, 22, 23), COL_TRI(17, 23, 18), COL_TRI(18, 23, 24), COL_TRI(18, 24, 19),
    COL_TRI_INIT(SURFACE_DEFAULT, 8),
    COL_TRI(20, 28, 27), COL_TRI(20, 27, 24),
    COL_TRI( 4, 26, 25), COL_TRI( 4, 25,  0),
    COL_TRI(24, 27, 26), COL_TRI(24, 26,  4),
    COL_TRI( 0, 25, 28), COL_TRI( 0, 28, 20),
    COL_TRI_STOP(),
    COL_END(),
};