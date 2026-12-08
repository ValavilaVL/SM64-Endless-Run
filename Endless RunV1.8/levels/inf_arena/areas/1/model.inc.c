static const u8 inf_arena_tex_stone[128] = {
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x73,0x9F, 0x8C,0x65, 0x52,0x97,
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65,
    0x8C,0x65, 0x52,0x97, 0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x73,0x9F,
    0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65,
};

static const Lights1 inf_arena_spawn_lights = gdSPDefLights1(
    115, 118, 125,
    255, 252, 244,
     45,  95,  55
);

static const Vtx inf_arena_spawn_vtx[] = {
    // Top (+Y)
    {{{ -350,    0, -350 }, 0, {    0,    0 }, {    0,  127,    0, 0xFF }}},
    {{{ -350,    0,  350 }, 0, {    0, 1536 }, {    0,  127,    0, 0xFF }}},
    {{{  350,    0,  350 }, 0, { 1536, 1536 }, {    0,  127,    0, 0xFF }}},
    {{{  350,    0, -350 }, 0, { 1536,    0 }, {    0,  127,    0, 0xFF }}},
    // Bottom (-Y)
    {{{ -350, -100, -350 }, 0, {    0,    0 }, {    0, -127,    0, 0xFF }}},
    {{{  350, -100, -350 }, 0, { 1536,    0 }, {    0, -127,    0, 0xFF }}},
    {{{  350, -100,  350 }, 0, { 1536, 1536 }, {    0, -127,    0, 0xFF }}},
    {{{ -350, -100,  350 }, 0, {    0, 1536 }, {    0, -127,    0, 0xFF }}},
    // Front (+Z)
    {{{ -350,    0,  350 }, 0, {    0,    0 }, {    0,    0,  127, 0xFF }}},
    {{{ -350, -100,  350 }, 0, {    0,  512 }, {    0,    0,  127, 0xFF }}},
    {{{  350, -100,  350 }, 0, { 3072,  512 }, {    0,    0,  127, 0xFF }}},
    {{{  350,    0,  350 }, 0, { 3072,    0 }, {    0,    0,  127, 0xFF }}},
    // Back (-Z)
    {{{  350,    0, -350 }, 0, {    0,    0 }, {    0,    0, -127, 0xFF }}},
    {{{  350, -100, -350 }, 0, {    0,  512 }, {    0,    0, -127, 0xFF }}},
    {{{ -350, -100, -350 }, 0, { 3072,  512 }, {    0,    0, -127, 0xFF }}},
    {{{ -350,    0, -350 }, 0, { 3072,    0 }, {    0,    0, -127, 0xFF }}},
    // Right (+X)
    {{{  350,    0,  350 }, 0, {    0,    0 }, {  127,    0,    0, 0xFF }}},
    {{{  350, -100,  350 }, 0, {    0,  512 }, {  127,    0,    0, 0xFF }}},
    {{{  350, -100, -350 }, 0, { 3072,  512 }, {  127,    0,    0, 0xFF }}},
    {{{  350,    0, -350 }, 0, { 3072,    0 }, {  127,    0,    0, 0xFF }}},
    // Left (-X)
    {{{ -350,    0, -350 }, 0, {    0,    0 }, { -127,    0,    0, 0xFF }}},
    {{{ -350, -100, -350 }, 0, {    0,  512 }, { -127,    0,    0, 0xFF }}},
    {{{ -350, -100,  350 }, 0, { 3072,  512 }, { -127,    0,    0, 0xFF }}},
    {{{ -350,    0,  350 }, 0, { 3072,    0 }, { -127,    0,    0, 0xFF }}},
};

Gfx inf_arena_spawn_mesh[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_arena_spawn_lights.l, 1),
    gsSPLight(&inf_arena_spawn_lights.a, 2),
    gsSPVertex(inf_arena_spawn_vtx, 24, 0),
    // Tapa superior: losa de piedra labrada custom
    gsDPLoadTextureBlock(inf_arena_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    // Costados y base: roca vanilla (segmento 0x09)
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSP2Triangles(16, 17, 18, 0, 16, 18, 19, 0),
    gsSP2Triangles(20, 21, 22, 0, 20, 22, 23, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};