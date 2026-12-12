static const u8 inf_bridge_tex_stone[128] = {
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x73,0x9F, 0x8C,0x65, 0x52,0x97,
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65,
    0x8C,0x65, 0x52,0x97, 0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x73,0x9F,
    0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65,
};

static const u8 inf_bridge_tex_wood[128] = {
    0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45,
    0x92,0xCB, 0xBB,0xCF, 0xBB,0xCF, 0xD4,0x93, 0xBB,0xCF, 0x92,0xCB, 0xBB,0xCF, 0x92,0xCB,
    0xBB,0xCF, 0xD4,0x93, 0xBB,0xCF, 0xBB,0xCF, 0x92,0xCB, 0xBB,0xCF, 0xD4,0x93, 0xBB,0xCF,
    0x92,0xCB, 0x92,0xCB, 0xBB,0xCF, 0x92,0xCB, 0x92,0xCB, 0xBB,0xCF, 0x92,0xCB, 0x92,0xCB,
    0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45, 0x49,0x45,
    0xBB,0xCF, 0x92,0xCB, 0xD4,0x93, 0xBB,0xCF, 0xBB,0xCF, 0xD4,0x93, 0x92,0xCB, 0xBB,0xCF,
    0xD4,0x93, 0xBB,0xCF, 0xBB,0xCF, 0x92,0xCB, 0xD4,0x93, 0xBB,0xCF, 0xBB,0xCF, 0x92,0xCB,
    0x92,0xCB, 0xBB,0xCF, 0x92,0xCB, 0x92,0xCB, 0x92,0xCB, 0x92,0xCB, 0xBB,0xCF, 0x92,0xCB,
};

static const u8 inf_bridge_tex_ice[128] = {
    0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB,
    0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF,
    0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF,
    0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB,
    0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF,
    0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF,
};

static const Lights1 inf_bridge_l_wood  = gdSPDefLights1(112,  96,  76, 255, 244, 218, 45, 95, 55);
static const Lights1 inf_bridge_l_stone = gdSPDefLights1( 98, 100, 108, 228, 226, 224, 45, 95, 55);
static const Lights1 inf_bridge_l_ice   = gdSPDefLights1(112, 134, 158, 236, 248, 255, 45, 95, 55);
static const Lights1 inf_bridge_l_sand  = gdSPDefLights1(122, 108,  84, 255, 240, 210, 45, 95, 55);
static const Lights1 inf_bridge_l_lava  = gdSPDefLights1( 96,  64,  58, 230, 165, 145, 45, 95, 55);

static const Vtx inf_bridge_deck_vtx[] = {
    {{{ -200,   0, -500 }, 0, {    0,    0 }, {   0,  127,  -7, 0xFF }}},
    {{{ -200,  28,    0 }, 0, {    0, 1536 }, {   0,  127,  -7, 0xFF }}},
    {{{  200,  28,    0 }, 0, {  768, 1536 }, {   0,  127,  -7, 0xFF }}},
    {{{  200,   0, -500 }, 0, {  768,    0 }, {   0,  127,  -7, 0xFF }}},
    {{{ -200,  28,    0 }, 0, {    0, 1536 }, {   0,  127,   7, 0xFF }}},
    {{{ -200,   0,  500 }, 0, {    0, 3072 }, {   0,  127,   7, 0xFF }}},
    {{{  200,   0,  500 }, 0, {  768, 3072 }, {   0,  127,   7, 0xFF }}},
    {{{  200,  28,    0 }, 0, {  768, 1536 }, {   0,  127,   7, 0xFF }}},
    {{{ -200, -60, -500 }, 0, {    0,    0 }, {   0, -127,   0, 0xFF }}},
    {{{  200, -60, -500 }, 0, {  768,    0 }, {   0, -127,   0, 0xFF }}},
    {{{  200, -60,  500 }, 0, {  768, 3072 }, {   0, -127,   0, 0xFF }}},
    {{{ -200, -60,  500 }, 0, {    0, 3072 }, {   0, -127,   0, 0xFF }}},
    {{{ -200,   0,  500 }, 0, {    0,    0 }, {   0,    0, 127, 0xFF }}},
    {{{ -200, -60,  500 }, 0, {    0,  256 }, {   0,    0, 127, 0xFF }}},
    {{{  200, -60,  500 }, 0, {  768,  256 }, {   0,    0, 127, 0xFF }}},
    {{{  200,   0,  500 }, 0, {  768,    0 }, {   0,    0, 127, 0xFF }}},
    {{{  200,   0, -500 }, 0, {    0,    0 }, {   0,    0,-127, 0xFF }}},
    {{{  200, -60, -500 }, 0, {    0,  256 }, {   0,    0,-127, 0xFF }}},
    {{{ -200, -60, -500 }, 0, {  768,  256 }, {   0,    0,-127, 0xFF }}},
    {{{ -200,   0, -500 }, 0, {  768,    0 }, {   0,    0,-127, 0xFF }}},
};

static const Vtx inf_bridge_side_vtx[] = {
    {{{  200,   0,  500 }, 0, {    0,  128 }, {  127,   0,   0, 0xFF }}},
    {{{  200, -60,  500 }, 0, {    0,  384 }, {  127,   0,   0, 0xFF }}},
    {{{  200, -60, -500 }, 0, { 3072,  384 }, {  127,   0,   0, 0xFF }}},
    {{{  200,  28,    0 }, 0, { 1536,    0 }, {  127,   0,   0, 0xFF }}},
    {{{  200,   0, -500 }, 0, { 3072,  128 }, {  127,   0,   0, 0xFF }}},
    {{{ -200,   0, -500 }, 0, {    0,  128 }, { -127,   0,   0, 0xFF }}},
    {{{ -200, -60, -500 }, 0, {    0,  384 }, { -127,   0,   0, 0xFF }}},
    {{{ -200, -60,  500 }, 0, { 3072,  384 }, { -127,   0,   0, 0xFF }}},
    {{{ -200,  28,    0 }, 0, { 1536,    0 }, { -127,   0,   0, 0xFF }}},
    {{{ -200,   0,  500 }, 0, { 3072,  128 }, { -127,   0,   0, 0xFF }}},
    {{{  180,  34, -480 }, 0, {    0,    0 }, {    0, 127,   0, 0xFF }}},
    {{{  180,  62,    0 }, 0, {    0, 1536 }, {    0, 127,   0, 0xFF }}},
    {{{  200,  62,    0 }, 0, {  128, 1536 }, {    0, 127,   0, 0xFF }}},
    {{{  200,  34, -480 }, 0, {  128,    0 }, {    0, 127,   0, 0xFF }}},
    {{{  180,  34,  480 }, 0, {    0, 3072 }, {    0, 127,   0, 0xFF }}},
    {{{  200,  34,  480 }, 0, {  128, 3072 }, {    0, 127,   0, 0xFF }}},
    {{{ -200,  34, -480 }, 0, {    0,    0 }, {    0, 127,   0, 0xFF }}},
    {{{ -200,  62,    0 }, 0, {    0, 1536 }, {    0, 127,   0, 0xFF }}},
    {{{ -180,  62,    0 }, 0, {  128, 1536 }, {    0, 127,   0, 0xFF }}},
    {{{ -180,  34, -480 }, 0, {  128,    0 }, {    0, 127,   0, 0xFF }}},
    {{{ -200,  34,  480 }, 0, {    0, 3072 }, {    0, 127,   0, 0xFF }}},
    {{{ -180,  34,  480 }, 0, {  128, 3072 }, {    0, 127,   0, 0xFF }}},
};

static Gfx inf_bridge_draw_dl[] = {
    gsSPVertex(inf_bridge_deck_vtx, 20, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSP2Triangles(16, 17, 18, 0, 16, 18, 19, 0),
    gsSPVertex(inf_bridge_side_vtx, 22, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP1Triangle(  3,  2,  4, 0),
    gsSP2Triangles( 5,  6,  7, 0,  5,  7,  8, 0),
    gsSP1Triangle(  8,  7,  9, 0),
    gsSP2Triangles(10, 11, 12, 0, 10, 12, 13, 0),
    gsSP2Triangles(11, 14, 15, 0, 11, 15, 12, 0),
    gsSP2Triangles(16, 17, 18, 0, 16, 18, 19, 0),
    gsSP2Triangles(17, 20, 21, 0, 17, 21, 18, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

Gfx inf_bridge_mesh_wood[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_bridge_l_wood.l, 1),
    gsSPLight(&inf_bridge_l_wood.a, 2),
    gsDPLoadTextureBlock(inf_bridge_tex_wood, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_bridge_draw_dl),
    gsSPEndDisplayList(),
};

Gfx inf_bridge_mesh_stone[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_bridge_l_stone.l, 1),
    gsSPLight(&inf_bridge_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_bridge_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_bridge_draw_dl),
    gsSPEndDisplayList(),
};

Gfx inf_bridge_mesh_ice[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_bridge_l_ice.l, 1),
    gsSPLight(&inf_bridge_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_bridge_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_bridge_draw_dl),
    gsSPEndDisplayList(),
};

Gfx inf_bridge_mesh_sand[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_bridge_l_sand.l, 1),
    gsSPLight(&inf_bridge_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_bridge_tex_wood, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_bridge_draw_dl),
    gsSPEndDisplayList(),
};

Gfx inf_bridge_mesh_lava[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_bridge_l_lava.l, 1),
    gsSPLight(&inf_bridge_l_lava.a, 2),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_bridge_draw_dl),
    gsSPEndDisplayList(),
};