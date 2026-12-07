static const Vtx inf_ramp_vtx[] = {
    // Slope (+Y, -Z)
    {{{ -250,   0, -250 }, 0, { 0, 0 }, { 225, 165,  65, 0xFF }}},
    {{{ -250, 250,  250 }, 0, { 0, 0 }, { 248, 195,  90, 0xFF }}},
    {{{  250, 250,  250 }, 0, { 0, 0 }, { 248, 195,  90, 0xFF }}},
    {{{  250,   0, -250 }, 0, { 0, 0 }, { 225, 165,  65, 0xFF }}},
    // Front vertical (+Z)
    {{{ -250, 250,  250 }, 0, { 0, 0 }, { 195, 135,  50, 0xFF }}},
    {{{ -250,   0,  250 }, 0, { 0, 0 }, { 155, 102,  35, 0xFF }}},
    {{{  250,   0,  250 }, 0, { 0, 0 }, { 155, 102,  35, 0xFF }}},
    {{{  250, 250,  250 }, 0, { 0, 0 }, { 195, 135,  50, 0xFF }}},
    // Bottom (-Y)
    {{{ -250,   0, -250 }, 0, { 0, 0 }, { 115,  76,  28, 0xFF }}},
    {{{  250,   0, -250 }, 0, { 0, 0 }, { 115,  76,  28, 0xFF }}},
    {{{  250,   0,  250 }, 0, { 0, 0 }, { 115,  76,  28, 0xFF }}},
    {{{ -250,   0,  250 }, 0, { 0, 0 }, { 115,  76,  28, 0xFF }}},
    // Right triangle (+X)
    {{{  250, 250,  250 }, 0, { 0, 0 }, { 180, 122,  45, 0xFF }}},
    {{{  250,   0,  250 }, 0, { 0, 0 }, { 145,  95,  32, 0xFF }}},
    {{{  250,   0, -250 }, 0, { 0, 0 }, { 145,  95,  32, 0xFF }}},
    // Left triangle (-X)
    {{{ -250, 250,  250 }, 0, { 0, 0 }, { 180, 122,  45, 0xFF }}},
    {{{ -250,   0, -250 }, 0, { 0, 0 }, { 145,  95,  32, 0xFF }}},
    {{{ -250,   0,  250 }, 0, { 0, 0 }, { 145,  95,  32, 0xFF }}},
};

Gfx inf_ramp_mesh[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPClearGeometryMode(G_LIGHTING),
    gsSPSetGeometryMode(G_SHADE | G_CULL_BACK),
    gsSPVertex(inf_ramp_vtx, 18, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP1Triangle(12, 13, 14, 0),
    gsSP1Triangle(15, 16, 17, 0),
    gsSPSetGeometryMode(G_LIGHTING),
    gsSPEndDisplayList(),
};