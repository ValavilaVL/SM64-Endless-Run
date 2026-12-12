// Gruta esculpida texturizada (boca +Z 100% abierta, techo en Y=640, interior sombreado)

static const u8 inf_mcave_tex_grass[128] = {
    0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x34,0x8B, 0x23,0x89,
    0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B,
    0x45,0x4D, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D,
    0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
    0x34,0x8B, 0x5E,0x11, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89,
    0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B,
    0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89, 0x5E,0x11,
    0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
};

static const u8 inf_mcave_tex_stone[128] = {
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x73,0x9F, 0x8C,0x65, 0x52,0x97,
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65,
    0x8C,0x65, 0x52,0x97, 0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x73,0x9F,
    0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65,
};

static const u8 inf_mcave_tex_ice[128] = {
    0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB,
    0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF,
    0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF,
    0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xFF,0xFF, 0xDF,0xBF,
    0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB,
};

static const u8 inf_mcave_tex_sand[128] = {
    0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD,
    0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
};

static const u8 inf_mcave_tex_lava[128] = {
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF,
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B,
    0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47,
    0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0x49,0xCF, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
};

static const Lights1 inf_mcave_l_grass  = gdSPDefLights1(104, 114, 100, 255, 250, 236, 45, 95, 55);
static const Lights1 inf_mcave_l_stone  = gdSPDefLights1( 98, 100, 108, 228, 226, 224, 45, 95, 55);
static const Lights1 inf_mcave_l_ice    = gdSPDefLights1(112, 134, 158, 238, 248, 255, 45, 95, 55);
static const Lights1 inf_mcave_l_sand   = gdSPDefLights1(122, 108,  84, 255, 240, 210, 45, 95, 55);
static const Lights1 inf_mcave_l_lava   = gdSPDefLights1(108,  66,  56, 248, 180, 148, 45, 95, 55);
static const Lights1 inf_mcave_l_inside = gdSPDefLights1( 56,  58,  64, 128, 126, 134, 20, 90, 80);

// Techo caminable exterior (+Y)
static const Vtx inf_mcave_top_vtx[4] = {
    {{{ -540, 640, -580 }, 0, {    0,    0 }, { 0, 127, 0, 0xFF }}},
    {{{ -540, 640,  380 }, 0, {    0, 2048 }, { 0, 127, 0, 0xFF }}},
    {{{  540, 640,  380 }, 0, { 2048, 2048 }, { 0, 127, 0, 0xFF }}},
    {{{  540, 640, -580 }, 0, { 2048,    0 }, { 0, 127, 0, 0xFF }}},
};

// Caras exteriores (flancos -X, +X, respaldo -Z y suelo interior)
static const Vtx inf_mcave_ext_vtx[16] = {
    // Flanco izquierdo (-X)
    {{{ -540,  640, -580 }, 0, {    0,    0 }, { -126, 13,    0, 0xFF }}},
    {{{ -620, -120, -580 }, 0, {    0, 2560 }, { -126, 13,    0, 0xFF }}},
    {{{ -620, -120,  380 }, 0, { 3584, 2560 }, { -126, 13,    0, 0xFF }}},
    {{{ -540,  640,  380 }, 0, { 3584,    0 }, { -126, 13,    0, 0xFF }}},
    // Flanco derecho (+X)
    {{{  540,  640,  380 }, 0, {    0,    0 }, {  126, 13,    0, 0xFF }}},
    {{{  620, -120,  380 }, 0, {    0, 2560 }, {  126, 13,    0, 0xFF }}},
    {{{  620, -120, -580 }, 0, { 3584, 2560 }, {  126, 13,    0, 0xFF }}},
    {{{  540,  640, -580 }, 0, { 3584,    0 }, {  126, 13,    0, 0xFF }}},
    // Respaldo (-Z)
    {{{  540,  640, -580 }, 0, {    0,    0 }, {    0,  0, -127, 0xFF }}},
    {{{  620, -120, -580 }, 0, {    0, 2560 }, {    0,  0, -127, 0xFF }}},
    {{{ -620, -120, -580 }, 0, { 4096, 2560 }, {    0,  0, -127, 0xFF }}},
    {{{ -540,  640, -580 }, 0, { 4096,    0 }, {    0,  0, -127, 0xFF }}},
    // Dintel y pilastras del frente (+Z) - parte 1: dintel superior
    {{{ -540,  640,  380 }, 0, {    0,    0 }, {    0,  0,  127, 0xFF }}},
    {{{ -360,  480,  360 }, 0, {  640,  640 }, {    0,  0,  127, 0xFF }}},
    {{{  360,  480,  360 }, 0, { 3456,  640 }, {    0,  0,  127, 0xFF }}},
    {{{  540,  640,  380 }, 0, { 4096,    0 }, {    0,  0,  127, 0xFF }}},
};

// Frente (+Z): pilastras laterales y zocalo inferior
static const Vtx inf_mcave_front_vtx[12] = {
    // Pilastra izquierda
    {{{ -540,  640,  380 }, 0, {    0,    0 }, { 0, 0, 127, 0xFF }}},
    {{{ -620, -120,  380 }, 0, {    0, 2560 }, { 0, 0, 127, 0xFF }}},
    {{{ -360, -120,  360 }, 0, { 1024, 2560 }, { 0, 0, 127, 0xFF }}},
    {{{ -360,  480,  360 }, 0, { 1024,  512 }, { 0, 0, 127, 0xFF }}},
    // Pilastra derecha
    {{{  360,  480,  360 }, 0, {    0,  512 }, { 0, 0, 127, 0xFF }}},
    {{{  360, -120,  360 }, 0, {    0, 2560 }, { 0, 0, 127, 0xFF }}},
    {{{  620, -120,  380 }, 0, { 1024, 2560 }, { 0, 0, 127, 0xFF }}},
    {{{  540,  640,  380 }, 0, { 1024,    0 }, { 0, 0, 127, 0xFF }}},
    // Zocalo inferior bajo la boca
    {{{ -360,    0,  360 }, 0, {    0,    0 }, { 0, 0, 127, 0xFF }}},
    {{{ -360, -120,  360 }, 0, {    0,  512 }, { 0, 0, 127, 0xFF }}},
    {{{  360, -120,  360 }, 0, { 2560,  512 }, { 0, 0, 127, 0xFF }}},
    {{{  360,    0,  360 }, 0, { 2560,    0 }, { 0, 0, 127, 0xFF }}},
};

// Interior de la cueva (caras mirando hacia ADENTRO, boca +Z 100% abierta)
static const Vtx inf_mcave_in_a_vtx[16] = {
    // Suelo (+Y)
    {{{ -360,   0, -480 }, 0, {    0,    0 }, {   0,  127,   0, 0xFF }}},
    {{{ -360,   0,  360 }, 0, {    0, 3072 }, {   0,  127,   0, 0xFF }}},
    {{{  360,   0,  360 }, 0, { 2560, 3072 }, {   0,  127,   0, 0xFF }}},
    {{{  360,   0, -480 }, 0, { 2560,    0 }, {   0,  127,   0, 0xFF }}},
    // Techo interior (-Y)
    {{{ -360, 480,  360 }, 0, {    0,    0 }, {   0, -127,   0, 0xFF }}},
    {{{ -360, 480, -480 }, 0, {    0, 3072 }, {   0, -127,   0, 0xFF }}},
    {{{  360, 480, -480 }, 0, { 2560, 3072 }, {   0, -127,   0, 0xFF }}},
    {{{  360, 480,  360 }, 0, { 2560,    0 }, {   0, -127,   0, 0xFF }}},
    // Fondo (+Z)
    {{{ -360, 480, -480 }, 0, {    0,    0 }, {   0,    0, 127, 0xFF }}},
    {{{ -360,   0, -480 }, 0, {    0, 1792 }, {   0,    0, 127, 0xFF }}},
    {{{  360,   0, -480 }, 0, { 2560, 1792 }, {   0,    0, 127, 0xFF }}},
    {{{  360, 480, -480 }, 0, { 2560,    0 }, {   0,    0, 127, 0xFF }}},
    // Pared izquierda interior (+X)
    {{{ -360, 480,  360 }, 0, {    0,    0 }, { 127,    0,   0, 0xFF }}},
    {{{ -360,   0,  360 }, 0, {    0, 1792 }, { 127,    0,   0, 0xFF }}},
    {{{ -360,   0, -480 }, 0, { 3072, 1792 }, { 127,    0,   0, 0xFF }}},
    {{{ -360, 480, -480 }, 0, { 3072,    0 }, { 127,    0,   0, 0xFF }}},
};

static const Vtx inf_mcave_in_b_vtx[4] = {
    // Pared derecha interior (-X)
    {{{  360, 480, -480 }, 0, {    0,    0 }, { -127, 0, 0, 0xFF }}},
    {{{  360,   0, -480 }, 0, {    0, 1792 }, { -127, 0, 0, 0xFF }}},
    {{{  360,   0,  360 }, 0, { 3072, 1792 }, { -127, 0, 0, 0xFF }}},
    {{{  360, 480,  360 }, 0, { 3072,    0 }, { -127, 0, 0, 0xFF }}},
};

static Gfx inf_mcave_top_dl[] = {
    gsSPVertex(inf_mcave_top_vtx, 4, 0),
    gsSP2Triangles(0, 1, 2, 0, 0, 2, 3, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_mcave_rock_dl[] = {
    gsSPVertex(inf_mcave_ext_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPVertex(inf_mcave_front_vtx, 12, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSPLight(&inf_mcave_l_inside.l, 1),
    gsSPLight(&inf_mcave_l_inside.a, 2),
    gsSPVertex(inf_mcave_in_a_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPVertex(inf_mcave_in_b_vtx, 4, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

Gfx inf_mountain_cave_mesh_grass[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mcave_l_grass.l, 1),
    gsSPLight(&inf_mcave_l_grass.a, 2),
    gsDPLoadTextureBlock(inf_mcave_tex_grass, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mcave_top_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mcave_rock_dl),
    gsSPEndDisplayList(),
};

Gfx inf_mountain_cave_mesh_stone[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mcave_l_stone.l, 1),
    gsSPLight(&inf_mcave_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_mcave_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mcave_top_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mcave_rock_dl),
    gsSPEndDisplayList(),
};

Gfx inf_mountain_cave_mesh_ice[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mcave_l_ice.l, 1),
    gsSPLight(&inf_mcave_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_mcave_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mcave_top_dl),
    gsSPDisplayList(inf_mcave_rock_dl),
    gsSPEndDisplayList(),
};

Gfx inf_mountain_cave_mesh_sand[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mcave_l_sand.l, 1),
    gsSPLight(&inf_mcave_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_mcave_tex_sand, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mcave_top_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mcave_rock_dl),
    gsSPEndDisplayList(),
};

Gfx inf_mountain_cave_mesh_lava[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mcave_l_lava.l, 1),
    gsSPLight(&inf_mcave_l_lava.a, 2),
    gsDPLoadTextureBlock(inf_mcave_tex_lava, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mcave_top_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mcave_rock_dl),
    gsSPEndDisplayList(),
};