// Cortina de cascada translucida (0 tris de colision, doble cara, 2 cuadros de espuma).
// Dimensiones locales: X [-250..250], Y [0..1000], curvatura natural en +Z [0..65].

static const Vtx inf_waterfall_f0_vtx[15] = {
    // Base (espuma intensa)
    {{ { -250,    0, 65 }, 0, { 0, 0 }, { 210, 245, 255, 165 } }},
    {{ {    0,    0, 72 }, 0, { 0, 0 }, { 245, 252, 255, 215 } }},
    {{ {  250,    0, 65 }, 0, { 0, 0 }, { 210, 245, 255, 165 } }},
    // Franja baja
    {{ { -250,  180, 56 }, 0, { 0, 0 }, {  75, 185, 245, 125 } }},
    {{ {    0,  180, 62 }, 0, { 0, 0 }, { 145, 225, 255, 175 } }},
    {{ {  250,  180, 56 }, 0, { 0, 0 }, {  75, 185, 245, 125 } }},
    // Franja media (cresta de espuma)
    {{ { -250,  470, 38 }, 0, { 0, 0 }, { 155, 228, 255, 145 } }},
    {{ {    0,  470, 44 }, 0, { 0, 0 }, { 235, 250, 255, 195 } }},
    {{ {  250,  470, 38 }, 0, { 0, 0 }, { 155, 228, 255, 145 } }},
    // Franja alta
    {{ { -250,  770, 18 }, 0, { 0, 0 }, {  65, 170, 240, 120 } }},
    {{ {    0,  770, 22 }, 0, { 0, 0 }, { 130, 215, 255, 170 } }},
    {{ {  250,  770, 18 }, 0, { 0, 0 }, {  65, 170, 240, 120 } }},
    // Cresta superior
    {{ { -250, 1000,  0 }, 0, { 0, 0 }, { 205, 242, 255, 160 } }},
    {{ {    0, 1000,  4 }, 0, { 0, 0 }, { 248, 254, 255, 210 } }},
    {{ {  250, 1000,  0 }, 0, { 0, 0 }, { 205, 242, 255, 160 } }},
};

static const Vtx inf_waterfall_f1_vtx[15] = {
    // Base (espuma desplazada)
    {{ { -250,    0, 65 }, 0, { 0, 0 }, { 225, 248, 255, 175 } }},
    {{ {    0,    0, 72 }, 0, { 0, 0 }, { 255, 255, 255, 220 } }},
    {{ {  250,    0, 65 }, 0, { 0, 0 }, { 225, 248, 255, 175 } }},
    // Franja baja (brillo descendente)
    {{ { -250,  180, 56 }, 0, { 0, 0 }, { 165, 232, 255, 150 } }},
    {{ {    0,  180, 62 }, 0, { 0, 0 }, { 235, 250, 255, 198 } }},
    {{ {  250,  180, 56 }, 0, { 0, 0 }, { 165, 232, 255, 150 } }},
    // Franja media
    {{ { -250,  470, 38 }, 0, { 0, 0 }, {  70, 178, 245, 125 } }},
    {{ {    0,  470, 44 }, 0, { 0, 0 }, { 140, 222, 255, 175 } }},
    {{ {  250,  470, 38 }, 0, { 0, 0 }, {  70, 178, 245, 125 } }},
    // Franja alta (brillo descendente)
    {{ { -250,  770, 18 }, 0, { 0, 0 }, { 160, 230, 255, 148 } }},
    {{ {    0,  770, 22 }, 0, { 0, 0 }, { 235, 250, 255, 195 } }},
    {{ {  250,  770, 18 }, 0, { 0, 0 }, { 160, 230, 255, 148 } }},
    // Cresta superior
    {{ { -250, 1000,  0 }, 0, { 0, 0 }, { 195, 238, 255, 155 } }},
    {{ {    0, 1000,  4 }, 0, { 0, 0 }, { 242, 252, 255, 205 } }},
    {{ {  250, 1000,  0 }, 0, { 0, 0 }, { 195, 238, 255, 155 } }},
};

const Gfx inf_waterfall_f0_dl[] = {
    gsDPPipeSync(),
    gsSPClearGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPVertex(inf_waterfall_f0_vtx, 15, 0),
    gsSP2Triangles( 0,  1,  4, 0,  0,  4,  3, 0),
    gsSP2Triangles( 1,  2,  5, 0,  1,  5,  4, 0),
    gsSP2Triangles( 3,  4,  7, 0,  3,  7,  6, 0),
    gsSP2Triangles( 4,  5,  8, 0,  4,  8,  7, 0),
    gsSP2Triangles( 6,  7, 10, 0,  6, 10,  9, 0),
    gsSP2Triangles( 7,  8, 11, 0,  7, 11, 10, 0),
    gsSP2Triangles( 9, 10, 13, 0,  9, 13, 12, 0),
    gsSP2Triangles(10, 11, 14, 0, 10, 14, 13, 0),
    gsDPPipeSync(),
    gsSPSetGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPEndDisplayList(),
};

const Gfx inf_waterfall_f1_dl[] = {
    gsDPPipeSync(),
    gsSPClearGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPVertex(inf_waterfall_f1_vtx, 15, 0),
    gsSP2Triangles( 0,  1,  4, 0,  0,  4,  3, 0),
    gsSP2Triangles( 1,  2,  5, 0,  1,  5,  4, 0),
    gsSP2Triangles( 3,  4,  7, 0,  3,  7,  6, 0),
    gsSP2Triangles( 4,  5,  8, 0,  4,  8,  7, 0),
    gsSP2Triangles( 6,  7, 10, 0,  6, 10,  9, 0),
    gsSP2Triangles( 7,  8, 11, 0,  7, 11, 10, 0),
    gsSP2Triangles( 9, 10, 13, 0,  9, 13, 12, 0),
    gsSP2Triangles(10, 11, 14, 0, 10, 14, 13, 0),
    gsDPPipeSync(),
    gsSPSetGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPEndDisplayList(),
};