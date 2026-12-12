// 42 tris: 8 camino/puente + 34 paredes selladas (estribos k=1/k=3, dintel, extremos k=0/k=4 y cueva abierta)

const Collision inf_mtn_wf_gorge_collision[] = {
    COL_INIT(),
    COL_VERTEX_INIT(36),
    // 0..3: camino entrada k=0..1
    COL_VERTEX(1500,     0,    0), COL_VERTEX(1342,   150,  556),
    COL_VERTEX(2022,   150,  838), COL_VERTEX(2260,     0,    0),
    // 4..7: camino salida k=3..4
    COL_VERTEX( 522,   450, 1259), COL_VERTEX(   0,   600, 1320),
    COL_VERTEX(   0,   600, 1989), COL_VERTEX( 786,   450, 1897),
    // 8..11: puente estrecho (borde interior k=1,2,3 + exterior k=2)
    COL_VERTEX(1645,   150,  681), COL_VERTEX(1117,   300, 1117),
    COL_VERTEX( 628,   450, 1515), COL_VERTEX(1386,   300, 1386),
    // 12..15: topes de acantilados interiores (k=0,1,3,4)
    COL_VERTEX(1500,   860,    0), COL_VERTEX(1342,  1010,  556),
    COL_VERTEX( 522,  1310, 1259), COL_VERTEX(   0,  1460, 1320),
    // 16..19: esquinas profundas de garganta (r=760, arriba y abajo)
    COL_VERTEX( 702,  1320,  291), COL_VERTEX( 702, -1600,  291),
    COL_VERTEX( 291,  1320,  702), COL_VERTEX( 291, -1600,  702),
    // 20..21: bases interiores en k=1 y k=3
    COL_VERTEX(1342, -1600,  556), COL_VERTEX( 522, -1300, 1259),
    // 22..25: suelo de cueva (y=220: br, bl, ml, mr)
    COL_VERTEX( 148,   220,   61), COL_VERTEX(  61,   220,  148),
    COL_VERTEX( 291,   220,  702), COL_VERTEX( 702,   220,  291),
    // 26..29: techo de cueva (y=720: br, bl, ml, mr)
    COL_VERTEX( 148,   720,   61), COL_VERTEX(  61,   720,  148),
    COL_VERTEX( 291,   720,  702), COL_VERTEX( 702,   720,  291),
    // 30..33: bases exteriores (k=0, k=1, k=3, k=4)
    COL_VERTEX(2260, -1750,    0), COL_VERTEX(2022, -1600,  838),
    COL_VERTEX( 786, -1300, 1897), COL_VERTEX(   0, -1150, 1989),
    // 34..35: bases interiores en k=0 y k=4 (tapas extremas)
    COL_VERTEX(1500, -1750,    0), COL_VERTEX(   0, -1150, 1320),

    // Caminos y puente estrecho (8 tris, no resbaladizo)
    COL_TRI_INIT(SURFACE_NOT_SLIPPERY, 8),
    COL_TRI(0, 1, 2), COL_TRI(0, 2, 3),
    COL_TRI(4, 5, 6), COL_TRI(4, 6, 7),
    COL_TRI(8, 9, 11), COL_TRI(8, 11, 2),
    COL_TRI(9, 10, 7), COL_TRI(9, 7, 11),

    // Paredes selladas de garganta, estribos de puente, tapas y cueva (34 tris)
    COL_TRI_INIT(SURFACE_DEFAULT, 34),
    // Acantilados interiores k=0..1 y k=3..4
    COL_TRI(12,  1,  0), COL_TRI(12, 13,  1),
    COL_TRI(14,  5,  4), COL_TRI(14, 15,  5),
    // Acantilados exteriores k=0..1 y k=3..4
    COL_TRI( 3, 31, 30), COL_TRI( 3,  2, 31),
    COL_TRI( 7, 33, 32), COL_TRI( 7,  6, 33),
    // Flancos de la garganta
    COL_TRI(13, 16, 17), COL_TRI(13, 17, 20),
    COL_TRI(18, 14, 21), COL_TRI(18, 21, 19),
    // Estribos sellando bajo k=1 y k=3 (cero huecos junto al puente)
    COL_TRI( 2,  1, 20), COL_TRI( 2, 20, 31),
    COL_TRI( 4,  7, 32), COL_TRI( 4, 32, 21),
    // Muro bajo la boca de la cueva + dintel superior sobre la cueva
    COL_TRI(25, 24, 19), COL_TRI(25, 19, 17),
    COL_TRI(16, 18, 28), COL_TRI(16, 28, 29),
    // Tapas extremas en k=0 (-Z) y k=4 (-X)
    COL_TRI( 3, 30, 34), COL_TRI( 3, 34,  0),
    COL_TRI( 5, 35, 33), COL_TRI( 5, 33,  6),
    // Cueva interior: suelo (+Y), techo (-Y), fondo, derecha e izquierda (boca abierta!)
    COL_TRI(22, 23, 24), COL_TRI(22, 24, 25),
    COL_TRI(26, 29, 28), COL_TRI(26, 28, 27),
    COL_TRI(26, 27, 23), COL_TRI(26, 23, 22),
    COL_TRI(29, 26, 22), COL_TRI(29, 22, 25),
    COL_TRI(27, 28, 24), COL_TRI(27, 24, 23),
    COL_TRI_STOP(),
    COL_END(),
};