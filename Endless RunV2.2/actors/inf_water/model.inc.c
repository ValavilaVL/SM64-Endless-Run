// Patron de ondas acuaticas (8x8 RGBA16)
static const u8 inf_water_tex_wave[128] = {
    0x75,0xB9, 0x96,0xBD, 0xDF,0xBF, 0x96,0xBD, 0x75,0xB9, 0x75,0xB9, 0x96,0xBD, 0x75,0xB9,
    0x96,0xBD, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x96,0xBD, 0x75,0xB9, 0x75,0xB9, 0x96,0xBD,
    0x75,0xB9, 0x96,0xBD, 0xDF,0xBF, 0x96,0xBD, 0x96,0xBD, 0xDF,0xBF, 0x96,0xBD, 0x75,0xB9,
    0x75,0xB9, 0x75,0xB9, 0x96,0xBD, 0x96,0xBD, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x96,0xBD,
    0x96,0xBD, 0x75,0xB9, 0x75,0xB9, 0x96,0xBD, 0x96,0xBD, 0xDF,0xBF, 0x96,0xBD, 0x75,0xB9,
    0xDF,0xBF, 0x96,0xBD, 0x75,0xB9, 0x75,0xB9, 0x96,0xBD, 0x96,0xBD, 0x75,0xB9, 0x96,0xBD,
    0xFF,0xFF, 0xDF,0xBF, 0x96,0xBD, 0x75,0xB9, 0x75,0xB9, 0x96,0xBD, 0xDF,0xBF, 0x96,0xBD,
    0x96,0xBD, 0x75,0xB9, 0x96,0xBD, 0x75,0xB9, 0x75,0xB9, 0x75,0xB9, 0x96,0xBD, 0x75,0xB9,
};

// 0: Agua costera (turquesa luminoso, alpha 0xA0)
static const Vtx inf_water_vtx_coastal[16] = {
    {{{ -4000, 0, -4000 }, 0, {     0,     0 }, { 145, 224, 255, 0xA0 }}},
    {{{ -1333, 0, -4000 }, 0, {  4096,     0 }, { 145, 224, 255, 0xA0 }}},
    {{{  1333, 0, -4000 }, 0, {  8192,     0 }, { 145, 224, 255, 0xA0 }}},
    {{{  4000, 0, -4000 }, 0, { 12288,     0 }, { 145, 224, 255, 0xA0 }}},
    {{{ -4000, 0, -1333 }, 0, {     0,  4096 }, { 145, 224, 255, 0xA0 }}},
    {{{ -1333, 0, -1333 }, 0, {  4096,  4096 }, { 145, 224, 255, 0xA0 }}},
    {{{  1333, 0, -1333 }, 0, {  8192,  4096 }, { 145, 224, 255, 0xA0 }}},
    {{{  4000, 0, -1333 }, 0, { 12288,  4096 }, { 145, 224, 255, 0xA0 }}},
    {{{ -4000, 0,  1333 }, 0, {     0,  8192 }, { 145, 224, 255, 0xA0 }}},
    {{{ -1333, 0,  1333 }, 0, {  4096,  8192 }, { 145, 224, 255, 0xA0 }}},
    {{{  1333, 0,  1333 }, 0, {  8192,  8192 }, { 145, 224, 255, 0xA0 }}},
    {{{  4000, 0,  1333 }, 0, { 12288,  8192 }, { 145, 224, 255, 0xA0 }}},
    {{{ -4000, 0,  4000 }, 0, {     0, 12288 }, { 145, 224, 255, 0xA0 }}},
    {{{ -1333, 0,  4000 }, 0, {  4096, 12288 }, { 145, 224, 255, 0xA0 }}},
    {{{  1333, 0,  4000 }, 0, {  8192, 12288 }, { 145, 224, 255, 0xA0 }}},
    {{{  4000, 0,  4000 }, 0, { 12288, 12288 }, { 145, 224, 255, 0xA0 }}},
};

// 1: Mar profundo (azul intenso, alpha 0xB8)
static const Vtx inf_water_vtx_deep[16] = {
    {{{ -4000, 0, -4000 }, 0, {     0,     0 }, {  76, 132, 204, 0xB8 }}},
    {{{ -1333, 0, -4000 }, 0, {  4096,     0 }, {  76, 132, 204, 0xB8 }}},
    {{{  1333, 0, -4000 }, 0, {  8192,     0 }, {  76, 132, 204, 0xB8 }}},
    {{{  4000, 0, -4000 }, 0, { 12288,     0 }, {  76, 132, 204, 0xB8 }}},
    {{{ -4000, 0, -1333 }, 0, {     0,  4096 }, {  76, 132, 204, 0xB8 }}},
    {{{ -1333, 0, -1333 }, 0, {  4096,  4096 }, {  76, 132, 204, 0xB8 }}},
    {{{  1333, 0, -1333 }, 0, {  8192,  4096 }, {  76, 132, 204, 0xB8 }}},
    {{{  4000, 0, -1333 }, 0, { 12288,  4096 }, {  76, 132, 204, 0xB8 }}},
    {{{ -4000, 0,  1333 }, 0, {     0,  8192 }, {  76, 132, 204, 0xB8 }}},
    {{{ -1333, 0,  1333 }, 0, {  4096,  8192 }, {  76, 132, 204, 0xB8 }}},
    {{{  1333, 0,  1333 }, 0, {  8192,  8192 }, {  76, 132, 204, 0xB8 }}},
    {{{  4000, 0,  1333 }, 0, { 12288,  8192 }, {  76, 132, 204, 0xB8 }}},
    {{{ -4000, 0,  4000 }, 0, {     0, 12288 }, {  76, 132, 204, 0xB8 }}},
    {{{ -1333, 0,  4000 }, 0, {  4096, 12288 }, {  76, 132, 204, 0xB8 }}},
    {{{  1333, 0,  4000 }, 0, {  8192, 12288 }, {  76, 132, 204, 0xB8 }}},
    {{{  4000, 0,  4000 }, 0, { 12288, 12288 }, {  76, 132, 204, 0xB8 }}},
};

// 2: Agua helada (celeste palido, alpha 0xAC)
static const Vtx inf_water_vtx_ice[16] = {
    {{{ -4000, 0, -4000 }, 0, {     0,     0 }, { 196, 238, 255, 0xAC }}},
    {{{ -1333, 0, -4000 }, 0, {  4096,     0 }, { 196, 238, 255, 0xAC }}},
    {{{  1333, 0, -4000 }, 0, {  8192,     0 }, { 196, 238, 255, 0xAC }}},
    {{{  4000, 0, -4000 }, 0, { 12288,     0 }, { 196, 238, 255, 0xAC }}},
    {{{ -4000, 0, -1333 }, 0, {     0,  4096 }, { 196, 238, 255, 0xAC }}},
    {{{ -1333, 0, -1333 }, 0, {  4096,  4096 }, { 196, 238, 255, 0xAC }}},
    {{{  1333, 0, -1333 }, 0, {  8192,  4096 }, { 196, 238, 255, 0xAC }}},
    {{{  4000, 0, -1333 }, 0, { 12288,  4096 }, { 196, 238, 255, 0xAC }}},
    {{{ -4000, 0,  1333 }, 0, {     0,  8192 }, { 196, 238, 255, 0xAC }}},
    {{{ -1333, 0,  1333 }, 0, {  4096,  8192 }, { 196, 238, 255, 0xAC }}},
    {{{  1333, 0,  1333 }, 0, {  8192,  8192 }, { 196, 238, 255, 0xAC }}},
    {{{  4000, 0,  1333 }, 0, { 12288,  8192 }, { 196, 238, 255, 0xAC }}},
    {{{ -4000, 0,  4000 }, 0, {     0, 12288 }, { 196, 238, 255, 0xAC }}},
    {{{ -1333, 0,  4000 }, 0, {  4096, 12288 }, { 196, 238, 255, 0xAC }}},
    {{{  1333, 0,  4000 }, 0, {  8192, 12288 }, { 196, 238, 255, 0xAC }}},
    {{{  4000, 0,  4000 }, 0, { 12288, 12288 }, { 196, 238, 255, 0xAC }}},
};

// 3: Agua subterranea / turbia (verde azulado, alpha 0xB8)
static const Vtx inf_water_vtx_murky[16] = {
    {{{ -4000, 0, -4000 }, 0, {     0,     0 }, { 104, 152, 134, 0xB8 }}},
    {{{ -1333, 0, -4000 }, 0, {  4096,     0 }, { 104, 152, 134, 0xB8 }}},
    {{{  1333, 0, -4000 }, 0, {  8192,     0 }, { 104, 152, 134, 0xB8 }}},
    {{{  4000, 0, -4000 }, 0, { 12288,     0 }, { 104, 152, 134, 0xB8 }}},
    {{{ -4000, 0, -1333 }, 0, {     0,  4096 }, { 104, 152, 134, 0xB8 }}},
    {{{ -1333, 0, -1333 }, 0, {  4096,  4096 }, { 104, 152, 134, 0xB8 }}},
    {{{  1333, 0, -1333 }, 0, {  8192,  4096 }, { 104, 152, 134, 0xB8 }}},
    {{{  4000, 0, -1333 }, 0, { 12288,  4096 }, { 104, 152, 134, 0xB8 }}},
    {{{ -4000, 0,  1333 }, 0, {     0,  8192 }, { 104, 152, 134, 0xB8 }}},
    {{{ -1333, 0,  1333 }, 0, {  4096,  8192 }, { 104, 152, 134, 0xB8 }}},
    {{{  1333, 0,  1333 }, 0, {  8192,  8192 }, { 104, 152, 134, 0xB8 }}},
    {{{  4000, 0,  1333 }, 0, { 12288,  8192 }, { 104, 152, 134, 0xB8 }}},
    {{{ -4000, 0,  4000 }, 0, {     0, 12288 }, { 104, 152, 134, 0xB8 }}},
    {{{ -1333, 0,  4000 }, 0, {  4096, 12288 }, { 104, 152, 134, 0xB8 }}},
    {{{  1333, 0,  4000 }, 0, {  8192, 12288 }, { 104, 152, 134, 0xB8 }}},
    {{{  4000, 0,  4000 }, 0, { 12288, 12288 }, { 104, 152, 134, 0xB8 }}},
};

static Gfx inf_water_tris_dl[] = {
    gsSP2Triangles( 0,  4,  5, 0,  0,  5,  1, 0),
    gsSP2Triangles( 1,  5,  6, 0,  1,  6,  2, 0),
    gsSP2Triangles( 2,  6,  7, 0,  2,  7,  3, 0),
    gsSP2Triangles( 4,  8,  9, 0,  4,  9,  5, 0),
    gsSP2Triangles( 5,  9, 10, 0,  5, 10,  6, 0),
    gsSP2Triangles( 6, 10, 11, 0,  6, 11,  7, 0),
    gsSP2Triangles( 8, 12, 13, 0,  8, 13,  9, 0),
    gsSP2Triangles( 9, 13, 14, 0,  9, 14, 10, 0),
    gsSP2Triangles(10, 14, 15, 0, 10, 15, 11, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPSetGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPEndDisplayList(),
};

Gfx inf_water_mesh_coastal[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATEIA, G_CC_MODULATEIA),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPClearGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPSetGeometryMode(G_SHADE),
    gsDPLoadTextureBlock(inf_water_tex_wave, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_water_vtx_coastal, 16, 0),
    gsSPDisplayList(inf_water_tris_dl),
    gsSPEndDisplayList(),
};

Gfx inf_water_mesh_deep[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATEIA, G_CC_MODULATEIA),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPClearGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPSetGeometryMode(G_SHADE),
    gsDPLoadTextureBlock(inf_water_tex_wave, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_water_vtx_deep, 16, 0),
    gsSPDisplayList(inf_water_tris_dl),
    gsSPEndDisplayList(),
};

Gfx inf_water_mesh_ice[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATEIA, G_CC_MODULATEIA),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPClearGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPSetGeometryMode(G_SHADE),
    gsDPLoadTextureBlock(inf_water_tex_wave, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_water_vtx_ice, 16, 0),
    gsSPDisplayList(inf_water_tris_dl),
    gsSPEndDisplayList(),
};

Gfx inf_water_mesh_murky[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATEIA, G_CC_MODULATEIA),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPClearGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPSetGeometryMode(G_SHADE),
    gsDPLoadTextureBlock(inf_water_tex_wave, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_water_vtx_murky, 16, 0),
    gsSPDisplayList(inf_water_tris_dl),
    gsSPEndDisplayList(),
};