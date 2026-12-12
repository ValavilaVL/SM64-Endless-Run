const Collision inf_arena_area_1_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(33),
    // Plataforma de inicio (0..7)
    COL_VERTEX(-350,    0, -350), // 0
    COL_VERTEX(-350,    0,  350), // 1
    COL_VERTEX( 350,    0,  350), // 2
    COL_VERTEX( 350,    0, -350), // 3
    COL_VERTEX(-350, -100, -350), // 4
    COL_VERTEX(-350, -100,  350), // 5
    COL_VERTEX( 350, -100,  350), // 6
    COL_VERTEX( 350, -100, -350), // 7

    // Plano invisible de seguridad 4x4 en y = -7000 (8..32)
    COL_VERTEX(-8190, -7000, -8190), // 8
    COL_VERTEX(-4095, -7000, -8190), // 9
    COL_VERTEX(    0, -7000, -8190), // 10
    COL_VERTEX( 4095, -7000, -8190), // 11
    COL_VERTEX( 8190, -7000, -8190), // 12

    COL_VERTEX(-8190, -7000, -4095), // 13
    COL_VERTEX(-4095, -7000, -4095), // 14
    COL_VERTEX(    0, -7000, -4095), // 15
    COL_VERTEX( 4095, -7000, -4095), // 16
    COL_VERTEX( 8190, -7000, -4095), // 17

    COL_VERTEX(-8190, -7000,     0), // 18
    COL_VERTEX(-4095, -7000,     0), // 19
    COL_VERTEX(    0, -7000,     0), // 20
    COL_VERTEX( 4095, -7000,     0), // 21
    COL_VERTEX( 8190, -7000,     0), // 22

    COL_VERTEX(-8190, -7000,  4095), // 23
    COL_VERTEX(-4095, -7000,  4095), // 24
    COL_VERTEX(    0, -7000,  4095), // 25
    COL_VERTEX( 4095, -7000,  4095), // 26
    COL_VERTEX( 8190, -7000,  4095), // 27

    COL_VERTEX(-8190, -7000,  8190), // 28
    COL_VERTEX(-4095, -7000,  8190), // 29
    COL_VERTEX(    0, -7000,  8190), // 30
    COL_VERTEX( 4095, -7000,  8190), // 31
    COL_VERTEX( 8190, -7000,  8190), // 32

    COL_TRI_INIT(SURFACE_DEFAULT, 44),
    // Plataforma de inicio (12 tris)
    COL_TRI(0, 1, 2), COL_TRI(0, 2, 3),
    COL_TRI(4, 7, 6), COL_TRI(4, 6, 5),
    COL_TRI(1, 5, 6), COL_TRI(1, 6, 2),
    COL_TRI(3, 7, 4), COL_TRI(3, 4, 0),
    COL_TRI(2, 6, 7), COL_TRI(2, 7, 3),
    COL_TRI(0, 4, 5), COL_TRI(0, 5, 1),

    // Plano invisible 4x4 (32 tris con normal +Y)
    COL_TRI( 8, 13, 14), COL_TRI( 8, 14,  9),
    COL_TRI( 9, 14, 15), COL_TRI( 9, 15, 10),
    COL_TRI(10, 15, 16), COL_TRI(10, 16, 11),
    COL_TRI(11, 16, 17), COL_TRI(11, 17, 12),

    COL_TRI(13, 18, 19), COL_TRI(13, 19, 14),
    COL_TRI(14, 19, 20), COL_TRI(14, 20, 15),
    COL_TRI(15, 20, 21), COL_TRI(15, 21, 16),
    COL_TRI(16, 21, 22), COL_TRI(16, 22, 17),

    COL_TRI(18, 23, 24), COL_TRI(18, 24, 19),
    COL_TRI(19, 24, 25), COL_TRI(19, 25, 20),
    COL_TRI(20, 25, 26), COL_TRI(20, 26, 21),
    COL_TRI(21, 26, 27), COL_TRI(21, 27, 22),

    COL_TRI(23, 28, 29), COL_TRI(23, 29, 24),
    COL_TRI(24, 29, 30), COL_TRI(24, 30, 25),
    COL_TRI(25, 30, 31), COL_TRI(25, 31, 26),
    COL_TRI(26, 31, 32), COL_TRI(26, 32, 27),

    COL_TRI_STOP(),
    // Caja de agua dinamica (ID 0): inicia en -10000 (seco) y Lua ajusta su cota Y por bioma
    COL_WATER_BOX_INIT(1),
    COL_WATER_BOX(0, -8190, -8190, 8190, 8190, -10000),
    COL_END(),
};