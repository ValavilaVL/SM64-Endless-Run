static const u8 inf_ramp_tex_stone[128] = {
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x73,0x9F, 0x8C,0x65, 0x52,0x97,
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65,
    0x8C,0x65, 0x52,0x97, 0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x73,0x9F,
    0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65,
};

static const u8 inf_ramp_tex_chevron[128] = {
    0xBC,0x0F, 0xED,0xD7, 0xED,0xD7, 0xFF,0xAB, 0xFF,0xAB, 0xED,0xD7, 0xED,0xD7, 0xBC,0x0F,
    0xBC,0x0F, 0xED,0xD7, 0xFF,0xAB, 0xFF,0xAB, 0xFF,0xAB, 0xFF,0xAB, 0xED,0xD7, 0xBC,0x0F,
    0xBC,0x0F, 0xFF,0xAB, 0xFF,0xAB, 0xED,0xD7, 0xED,0xD7, 0xFF,0xAB, 0xFF,0xAB, 0xBC,0x0F,
    0xBC,0x0F, 0xFF,0xAB, 0xED,0xD7, 0xBC,0x0F, 0xBC,0x0F, 0xED,0xD7, 0xFF,0xAB, 0xBC,0x0F,
    0xBC,0x0F, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xBC,0x0F,
    0xBC,0x0F, 0xBC,0x0F, 0xBC,0x0F, 0xBC,0x0F, 0xBC,0x0F, 0xBC,0x0F, 0xBC,0x0F, 0xBC,0x0F,
    0xBC,0x0F, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xBC,0x0F,
    0xBC,0x0F, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xED,0xD7, 0xBC,0x0F,
};

static const u8 inf_ramp_tex_ice[128] = {
    0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF,
    0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB,
    0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF,
    0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF,
    0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF,
    0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF,
    0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF,
};

static const Lights1 inf_ramp_l_wood  = gdSPDefLights1(115,  96,  72, 255, 240, 205, 45, 95, 55);
static const Lights1 inf_ramp_l_stone = gdSPDefLights1( 98, 100, 108, 228, 226, 224, 45, 95, 55);
static const Lights1 inf_ramp_l_ice   = gdSPDefLights1(112, 132, 158, 238, 250, 255, 45, 95, 55);
static const Lights1 inf_ramp_l_sand  = gdSPDefLights1(122, 108,  82, 255, 236, 198, 45, 95, 55);
static const Lights1 inf_ramp_l_lava  = gdSPDefLights1(105,  64,  58, 245, 170, 145, 45, 95, 55);

static const Vtx inf_ramp_vtx[] = {
    // Slope (+Y, -Z) normal (0, 114, -57)
    {{{ -250,   0, -250 }, 0, {    0, 1536 }, {    0,  114,  -57, 0xFF }}},
    {{{ -250, 250,  250 }, 0, {    0,    0 }, {    0,  114,  -57, 0xFF }}},
    {{{  250, 250,  250 }, 0, { 1024,    0 }, {    0,  114,  -57, 0xFF }}},
    {{{  250,   0, -250 }, 0, { 1024, 1536 }, {    0,  114,  -57, 0xFF }}},
    // Back vertical (+Z)
    {{{ -250, 250,  250 }, 0, {    0,    0 }, {    0,    0,  127, 0xFF }}},
    {{{ -250, -60,  250 }, 0, {    0, 1024 }, {    0,    0,  127, 0xFF }}},
    {{{  250, -60,  250 }, 0, { 1024, 1024 }, {    0,    0,  127, 0xFF }}},
    {{{  250, 250,  250 }, 0, { 1024,    0 }, {    0,    0,  127, 0xFF }}},
    // Front lip (-Z)
    {{{  250,   0, -250 }, 0, {    0,    0 }, {    0,    0, -127, 0xFF }}},
    {{{  250, -60, -250 }, 0, {    0,  256 }, {    0,    0, -127, 0xFF }}},
    {{{ -250, -60, -250 }, 0, { 1024,  256 }, {    0,    0, -127, 0xFF }}},
    {{{ -250,   0, -250 }, 0, { 1024,    0 }, {    0,    0, -127, 0xFF }}},
    // Bottom (-Y, y = -60)
    {{{ -250, -60, -250 }, 0, {    0,    0 }, {    0, -127,    0, 0xFF }}},
    {{{  250, -60, -250 }, 0, { 1024,    0 }, {    0, -127,    0, 0xFF }}},
    {{{  250, -60,  250 }, 0, { 1024, 1024 }, {    0, -127,    0, 0xFF }}},
    {{{ -250, -60,  250 }, 0, {    0, 1024 }, {    0, -127,    0, 0xFF }}},
    // Right (+X)
    {{{  250, 250,  250 }, 0, {    0,    0 }, {  127,    0,    0, 0xFF }}},
    {{{  250, -60,  250 }, 0, {    0, 1024 }, {  127,    0,    0, 0xFF }}},
    {{{  250, -60, -250 }, 0, { 1024, 1024 }, {  127,    0,    0, 0xFF }}},
    {{{  250,   0, -250 }, 0, { 1024,  768 }, {  127,    0,    0, 0xFF }}},
    // Left (-X)
    {{{ -250,   0, -250 }, 0, {    0,  768 }, { -127,    0,    0, 0xFF }}},
    {{{ -250, -60, -250 }, 0, {    0, 1024 }, { -127,    0,    0, 0xFF }}},
    {{{ -250, -60,  250 }, 0, { 1024, 1024 }, { -127,    0,    0, 0xFF }}},
    {{{ -250, 250,  250 }, 0, { 1024,    0 }, { -127,    0,    0, 0xFF }}},
};

static Gfx inf_ramp_slope_dl[] = {
    gsSPVertex(inf_ramp_vtx, 24, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_ramp_sides_dl[] = {
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSP2Triangles(16, 17, 18, 0, 16, 18, 19, 0),
    gsSP2Triangles(20, 21, 22, 0, 20, 22, 23, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

Gfx inf_ramp_mesh_wood[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_ramp_l_wood.l, 1),
    gsSPLight(&inf_ramp_l_wood.a, 2),
    gsDPLoadTextureBlock(inf_ramp_tex_chevron, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_ramp_slope_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_ramp_sides_dl),
    gsSPEndDisplayList(),
};

Gfx inf_ramp_mesh_stone[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_ramp_l_stone.l, 1),
    gsSPLight(&inf_ramp_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_ramp_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_ramp_slope_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_ramp_sides_dl),
    gsSPEndDisplayList(),
};

Gfx inf_ramp_mesh_ice[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_ramp_l_ice.l, 1),
    gsSPLight(&inf_ramp_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_ramp_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_ramp_slope_dl),
    gsSPDisplayList(inf_ramp_sides_dl),
    gsSPEndDisplayList(),
};

Gfx inf_ramp_mesh_sand[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_ramp_l_sand.l, 1),
    gsSPLight(&inf_ramp_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_ramp_tex_chevron, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_ramp_slope_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_ramp_sides_dl),
    gsSPEndDisplayList(),
};

Gfx inf_ramp_mesh_lava[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_ramp_l_lava.l, 1),
    gsSPLight(&inf_ramp_l_lava.a, 2),
    gsDPLoadTextureBlock(inf_ramp_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_ramp_slope_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_ramp_sides_dl),
    gsSPEndDisplayList(),
};