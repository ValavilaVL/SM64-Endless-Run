// Sector de 90 grados con garganta de cascada, puente estrecho y cueva interior (100% sellado)

static const u8 inf_wfg_tex_grass[128] = {
    0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x34,0x8B, 0x23,0x89,
    0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B,
    0x45,0x4D, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D,
    0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
    0x34,0x8B, 0x5E,0x11, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89,
    0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B,
    0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89, 0x5E,0x11,
    0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
};

static const u8 inf_wfg_tex_trail[128] = {
    0x7A,0xCF, 0xAC,0x15, 0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF, 0xCD,0x1B, 0xDE,0x23,
    0xAC,0x15, 0xDE,0x23, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF, 0xCD,0x1B, 0xDE,0x23, 0xCD,0x1B,
    0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15, 0xDE,0x23, 0xCD,0x1B, 0xAC,0x15,
    0x7A,0xCF, 0x7A,0xCF, 0x7A,0xCF, 0xAC,0x15, 0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF,
    0xCD,0x1B, 0xDE,0x23, 0xCD,0x1B, 0x7A,0xCF, 0x7A,0xCF, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15,
    0xDE,0x23, 0xCD,0x1B, 0xAC,0x15, 0xAC,0x15, 0xDE,0x23, 0xCD,0x1B, 0xCD,0x1B, 0xDE,0x23,
    0xAC,0x15, 0xCD,0x1B, 0x7A,0xCF, 0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0xDE,0x23, 0xCD,0x1B,
    0x7A,0xCF, 0xAC,0x15, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15, 0x7A,0xCF,
};

static const u8 inf_wfg_tex_stone[128] = {
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x73,0x9F, 0x8C,0x65, 0x52,0x97,
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65,
    0x8C,0x65, 0x52,0x97, 0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x73,0x9F,
    0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65,
};

static const u8 inf_wfg_tex_ice[128] = {
    0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB,
    0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF,
    0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF,
    0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xFF,0xFF, 0xDF,0xBF,
    0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB,
};

static const u8 inf_wfg_tex_sand[128] = {
    0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD,
    0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
};

static const u8 inf_wfg_tex_lava[128] = {
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF,
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B,
    0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47,
    0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0x49,0xCF, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
};

static const u8 inf_wfg_tex_water[128] = {
    0x3C,0xFB, 0x76,0xBF, 0xFF,0xFF, 0x76,0xBF, 0x23,0x73, 0x76,0xBF, 0xEF,0xFF, 0x3C,0xFB,
    0x23,0x73, 0x3C,0xFB, 0xEF,0xFF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x23,0x73,
    0x3C,0xFB, 0x76,0xBF, 0x76,0xBF, 0x23,0x73, 0x3C,0xFB, 0xFF,0xFF, 0x76,0xBF, 0x23,0x73,
    0x76,0xBF, 0xEF,0xFF, 0x3C,0xFB, 0x23,0x73, 0x76,0xBF, 0xEF,0xFF, 0x3C,0xFB, 0x3C,0xFB,
    0x3C,0xFB, 0x76,0xBF, 0x23,0x73, 0x3C,0xFB, 0x3C,0xFB, 0x76,0xBF, 0x23,0x73, 0x76,0xBF,
    0x23,0x73, 0x3C,0xFB, 0x3C,0xFB, 0xFF,0xFF, 0x76,0xBF, 0x23,0x73, 0x3C,0xFB, 0xEF,0xFF,
    0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF, 0x3C,0xFB, 0x23,0x73, 0x76,0xBF, 0x76,0xBF,
    0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF, 0x76,0xBF, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB,
};

static const Lights1 inf_wfg_l_grass = gdSPDefLights1(108, 118, 102, 255, 252, 238, 45, 95, 55);
static const Lights1 inf_wfg_l_stone = gdSPDefLights1( 98, 100, 108, 228, 226, 224, 45, 95, 55);
static const Lights1 inf_wfg_l_ice   = gdSPDefLights1(112, 134, 158, 238, 248, 255, 45, 95, 55);
static const Lights1 inf_wfg_l_sand  = gdSPDefLights1(122, 108,  84, 255, 240, 210, 45, 95, 55);
static const Lights1 inf_wfg_l_lava  = gdSPDefLights1(108,  66,  56, 248, 180, 148, 45, 95, 55);
static const Lights1 inf_wfg_l_cave  = gdSPDefLights1( 62,  64,  72, 138, 138, 148, 30, 85, 75);

// 1) Tramos de camino entrada (k=0..1) y salida (k=3..4) exactos a inf_mtn_helix
static const Vtx inf_wfg_road_vtx[8] = {
    {{{ 1500,   0,    0 }, 0, {    0,    0 }, { 12, 123, -30, 0xFF }}},
    {{{ 1342, 150,  556 }, 0, {    0, 1280 }, { 18, 123, -26, 0xFF }}},
    {{{ 2022, 150,  838 }, 0, { 1536, 1280 }, { 18, 123, -26, 0xFF }}},
    {{{ 2260,   0,    0 }, 0, { 1536,    0 }, { 12, 123, -30, 0xFF }}},

    {{{  522, 450, 1259 }, 0, {    0, 3840 }, { 34, 122,  -6, 0xFF }}},
    {{{    0, 600, 1320 }, 0, {    0, 5120 }, { 35, 122,   0, 0xFF }}},
    {{{    0, 600, 1989 }, 0, { 1536, 5120 }, { 35, 122,   0, 0xFF }}},
    {{{  786, 450, 1897 }, 0, { 1536, 3840 }, { 34, 122,  -6, 0xFF }}},
};

// 2) Hombros superiores y flecos exteriores de bioma (empatados con inf_mtn_helix)
static const Vtx inf_wfg_trims_vtx[16] = {
    // Hombro superior k=0..1
    {{{ 1100,  860,    0 }, 0, {    0,    0 }, {  16, 120, -39, 0xFF }}},
    {{{  984, 1010,  408 }, 0, {    0, 1024 }, {  24, 119, -35, 0xFF }}},
    {{{ 1342, 1010,  556 }, 0, { 1024, 1024 }, {  24, 119, -35, 0xFF }}},
    {{{ 1500,  860,    0 }, 0, { 1024,    0 }, {  16, 120, -39, 0xFF }}},
    // Hombro superior k=3..4
    {{{  382, 1310,  923 }, 0, {    0, 3072 }, {  44, 118,  -8, 0xFF }}},
    {{{    0, 1460,  968 }, 0, {    0, 4096 }, {  46, 118,   0, 0xFF }}},
    {{{    0, 1460, 1320 }, 0, { 1024, 4096 }, {  46, 118,   0, 0xFF }}},
    {{{  522, 1310, 1259 }, 0, { 1024, 3072 }, {  44, 118,  -8, 0xFF }}},
    // Fleco exterior bajo camino k=0..1 (winding outward 0,2,1 / 0,3,2)
    {{{ 2260,    0,    0 }, 0, {    0,    0 }, { 122,   0,  35, 0xFF }}},
    {{{ 2260, -150,    0 }, 0, {    0,  512 }, { 122,   0,  35, 0xFF }}},
    {{{ 2022,    0,  838 }, 0, { 1792,  512 }, { 122,   0,  35, 0xFF }}},
    {{{ 2022,  150,  838 }, 0, { 1792,    0 }, { 122,   0,  35, 0xFF }}},
    // Fleco exterior bajo camino k=3..4
    {{{  786,  450, 1897 }, 0, {    0,    0 }, {  15,   0, 126, 0xFF }}},
    {{{  786,  300, 1897 }, 0, {    0,  512 }, {  15,   0, 126, 0xFF }}},
    {{{    0,  450, 1989 }, 0, { 1792,  512 }, {  15,   0, 126, 0xFF }}},
    {{{    0,  600, 1989 }, 0, { 1792,    0 }, {  15,   0, 126, 0xFF }}},
};

// 3) Puente estrecho de piedra: vertices SEPARADOS por cara (cero mezcla de normales ni caras negras)
static const Vtx inf_wfg_br_top_vtx[16] = {
    // 0..3 tablero tramo 1 (+Y)
    {{{ 1645, 150,  681 }, 0, {   0,    0 }, {  19, 124, -19, 0xFF }}},
    {{{ 1117, 300, 1117 }, 0, {   0, 1536 }, {  19, 124, -19, 0xFF }}},
    {{{ 1386, 300, 1386 }, 0, { 896, 1536 }, {  19, 124, -19, 0xFF }}},
    {{{ 2022, 150,  838 }, 0, { 896,    0 }, {  19, 124, -19, 0xFF }}},
    // 4..7 tablero tramo 2 (+Y)
    {{{ 1117, 300, 1117 }, 0, {   0, 1536 }, {  28, 123, -12, 0xFF }}},
    {{{  628, 450, 1515 }, 0, {   0, 3072 }, {  28, 123, -12, 0xFF }}},
    {{{  786, 450, 1897 }, 0, { 896, 3072 }, {  28, 123, -12, 0xFF }}},
    {{{ 1386, 300, 1386 }, 0, { 896, 1536 }, {  28, 123, -12, 0xFF }}},
    // 8..11 costado exterior tramo 1 (+X,+Z)
    {{{ 2022, 150,  838 }, 0, {    0,   0 }, {  83,   0,  96, 0xFF }}},
    {{{ 1386, 300, 1386 }, 0, { 1536,   0 }, {  83,   0,  96, 0xFF }}},
    {{{ 1386, 170, 1386 }, 0, { 1536, 512 }, {  83,   0,  96, 0xFF }}},
    {{{ 2022,  20,  838 }, 0, {    0, 512 }, {  83,   0,  96, 0xFF }}},
    // 12..15 costado exterior tramo 2 (+X,+Z)
    {{{ 1386, 300, 1386 }, 0, {    0,   0 }, {  82,   0,  97, 0xFF }}},
    {{{  786, 450, 1897 }, 0, { 1536,   0 }, {  82,   0,  97, 0xFF }}},
    {{{  786, 320, 1897 }, 0, { 1536, 512 }, {  82,   0,  97, 0xFF }}},
    {{{ 1386, 170, 1386 }, 0, {    0, 512 }, {  82,   0,  97, 0xFF }}},
};

static const Vtx inf_wfg_br_inbot_vtx[16] = {
    // 0..3 costado interior tramo 1 (-X,-Z)
    {{{ 1645, 150,  681 }, 0, {    0,   0 }, { -81,    0, -98, 0xFF }}},
    {{{ 1645,  20,  681 }, 0, {    0, 512 }, { -81,    0, -98, 0xFF }}},
    {{{ 1117, 170, 1117 }, 0, { 1536, 512 }, { -81,    0, -98, 0xFF }}},
    {{{ 1117, 300, 1117 }, 0, { 1536,   0 }, { -81,    0, -98, 0xFF }}},
    // 4..7 costado interior tramo 2 (-X,-Z)
    {{{ 1117, 300, 1117 }, 0, {    0,   0 }, { -80,    0, -98, 0xFF }}},
    {{{ 1117, 170, 1117 }, 0, {    0, 512 }, { -80,    0, -98, 0xFF }}},
    {{{  628, 320, 1515 }, 0, { 1536, 512 }, { -80,    0, -98, 0xFF }}},
    {{{  628, 450, 1515 }, 0, { 1536,   0 }, { -80,    0, -98, 0xFF }}},
    // 8..11 cara inferior tablero tramo 1 (-Y)
    {{{ 1645,  20,  681 }, 0, {   0,    0 }, { -10, -125,  23, 0xFF }}},
    {{{ 2022,  20,  838 }, 0, { 896,    0 }, { -10, -125,  23, 0xFF }}},
    {{{ 1386, 170, 1386 }, 0, { 896, 1536 }, { -10, -125,  23, 0xFF }}},
    {{{ 1117, 170, 1117 }, 0, {   0, 1536 }, { -10, -125,  23, 0xFF }}},
    // 12..15 cara inferior tablero tramo 2 (-Y)
    {{{ 1117, 170, 1117 }, 0, {   0, 1536 }, { -17, -125,  17, 0xFF }}},
    {{{ 1386, 170, 1386 }, 0, { 896, 1536 }, { -17, -125,  17, 0xFF }}},
    {{{  786, 320, 1897 }, 0, { 896, 3072 }, { -17, -125,  17, 0xFF }}},
    {{{  628, 320, 1515 }, 0, {   0, 3072 }, { -17, -125,  17, 0xFF }}},
};

// 4) Acantilados interiores y exteriores de entrada (k=0..1) y salida (k=3..4)
static const Vtx inf_wfg_walls_a_vtx[16] = {
    // Acantilado interior k=0..1 (outward 0,2,1 / 0,3,2)
    {{{ 1500,   860,    0 }, 0, {    0,    0 }, { 122, 0,  35, 0xFF }}},
    {{{ 1500,     0,    0 }, 0, {    0, 2560 }, { 122, 0,  35, 0xFF }}},
    {{{ 1342,   150,  556 }, 0, { 2560, 2560 }, { 122, 0,  35, 0xFF }}},
    {{{ 1342,  1010,  556 }, 0, { 2560,    0 }, { 122, 0,  35, 0xFF }}},
    // Acantilado interior k=3..4
    {{{  522,  1310, 1259 }, 0, {    0,    0 }, {  15, 0, 126, 0xFF }}},
    {{{  522,   450, 1259 }, 0, {    0, 2560 }, {  15, 0, 126, 0xFF }}},
    {{{    0,   600, 1320 }, 0, { 2560, 2560 }, {  15, 0, 126, 0xFF }}},
    {{{    0,  1460, 1320 }, 0, { 2560,    0 }, {  15, 0, 126, 0xFF }}},
    // Acantilado exterior k=0..1
    {{{ 2260,  -150,    0 }, 0, {    0,    0 }, { 122, 0,  35, 0xFF }}},
    {{{ 2260, -1750,    0 }, 0, {    0, 5120 }, { 122, 0,  35, 0xFF }}},
    {{{ 2022, -1600,  838 }, 0, { 3584, 5120 }, { 122, 0,  35, 0xFF }}},
    {{{ 2022,     0,  838 }, 0, { 3584,    0 }, { 122, 0,  35, 0xFF }}},
    // Acantilado exterior k=3..4
    {{{  786,   300, 1897 }, 0, {    0,    0 }, {  15, 0, 126, 0xFF }}},
    {{{  786, -1300, 1897 }, 0, {    0, 5120 }, {  15, 0, 126, 0xFF }}},
    {{{    0, -1150, 1989 }, 0, { 3584, 5120 }, {  15, 0, 126, 0xFF }}},
    {{{    0,   450, 1989 }, 0, { 3584,    0 }, {  15, 0, 126, 0xFF }}},
};

// 5) Flancos excavados de la garganta + estribos cerrando el hueco bajo k=1 y k=3!
static const Vtx inf_wfg_gorge_a_vtx[16] = {
    // Flanco derecho garganta (mira hacia +45 deg: -49, 0, 117)
    {{{ 1342,  1010,  556 }, 0, {    0,    0 }, { -49, 0, 117, 0xFF }}},
    {{{  702,  1320,  291 }, 0, { 3072,    0 }, { -49, 0, 117, 0xFF }}},
    {{{  702, -1600,  291 }, 0, { 3072, 6144 }, { -49, 0, 117, 0xFF }}},
    {{{ 1342, -1600,  556 }, 0, {    0, 6144 }, { -49, 0, 117, 0xFF }}},
    // Flanco izquierdo garganta (mira hacia +45 deg: 117, 0, -49)
    {{{  291,  1320,  702 }, 0, {    0,    0 }, { 117, 0, -49, 0xFF }}},
    {{{  522,  1310, 1259 }, 0, { 3072,    0 }, { 117, 0, -49, 0xFF }}},
    {{{  522, -1600, 1259 }, 0, { 3072, 6144 }, { 117, 0, -49, 0xFF }}},
    {{{  291, -1600,  702 }, 0, {    0, 6144 }, { 117, 0, -49, 0xFF }}},
    // Estribo k=1 cerrando bajo el camino y el puente (mira hacia garganta)
    {{{ 2022,   150,  838 }, 0, {    0,    0 }, { -49, 0, 117, 0xFF }}},
    {{{ 1342,   150,  556 }, 0, { 2560,    0 }, { -49, 0, 117, 0xFF }}},
    {{{ 1342, -1600,  556 }, 0, { 2560, 5120 }, { -49, 0, 117, 0xFF }}},
    {{{ 2022, -1600,  838 }, 0, {    0, 5120 }, { -49, 0, 117, 0xFF }}},
    // Estribo k=3 cerrando bajo el camino y el puente (mira hacia garganta)
    {{{  522,   450, 1259 }, 0, {    0,    0 }, { 117, 0, -49, 0xFF }}},
    {{{  786,   450, 1897 }, 0, { 2560,    0 }, { 117, 0, -49, 0xFF }}},
    {{{  786, -1300, 1897 }, 0, { 2560, 5120 }, { 117, 0, -49, 0xFF }}},
    {{{  522, -1300, 1259 }, 0, {    0, 5120 }, { 117, 0, -49, 0xFF }}},
};

// 6) Muro bajo boca de cueva + dintel superior + lecho de cascada + sofito inferior del labio
static const Vtx inf_wfg_gorge_b_vtx[16] = {
    // Muro bajo la boca de la cueva (y=220..-1600)
    {{{ 702,   220, 291 }, 0, {    0,    0 }, { 90,    0, 90, 0xFF }}},
    {{{ 291,   220, 702 }, 0, { 2560,    0 }, { 90,    0, 90, 0xFF }}},
    {{{ 291, -1600, 702 }, 0, { 2560, 4096 }, { 90,    0, 90, 0xFF }}},
    {{{ 702, -1600, 291 }, 0, {    0, 4096 }, { 90,    0, 90, 0xFF }}},
    // Dintel cerrando la pared sobre el techo de la cueva (y=720..1320)
    {{{ 702,  1320, 291 }, 0, {    0,    0 }, { 90,    0, 90, 0xFF }}},
    {{{ 291,  1320, 702 }, 0, { 2560,    0 }, { 90,    0, 90, 0xFF }}},
    {{{ 291,   720, 702 }, 0, { 2560, 2048 }, { 90,    0, 90, 0xFF }}},
    {{{ 702,   720, 291 }, 0, {    0, 2048 }, { 90,    0, 90, 0xFF }}},
    // Lecho inclinado de roca donde nace la cascada
    {{{ 493,  1320, 220 }, 0, {    0,    0 }, { 65,   87, 65, 0xFF }}},
    {{{ 220,  1320, 493 }, 0, { 2048,    0 }, { 65,   87, 65, 0xFF }}},
    {{{ 488,   800, 918 }, 0, { 2048, 2560 }, { 65,   87, 65, 0xFF }}},
    {{{ 918,   800, 488 }, 0, {    0, 2560 }, { 65,   87, 65, 0xFF }}},
    // Sofito cerrando la parte inferior del labio hacia el techo de la cueva (-Y)
    {{{ 702,   720, 291 }, 0, {    0,    0 }, { 24, -122, 24, 0xFF }}},
    {{{ 918,   800, 488 }, 0, {    0, 1024 }, { 24, -122, 24, 0xFF }}},
    {{{ 488,   800, 918 }, 0, { 2048, 1024 }, { 24, -122, 24, 0xFF }}},
    {{{ 291,   720, 702 }, 0, { 2048,    0 }, { 24, -122, 24, 0xFF }}},
};

// 7) Tapas exteriores en k=0 (-Z) y k=4 (-X) empatadas con inf_mtn_helix
static const Vtx inf_wfg_ends_vtx[16] = {
    // k=0 camino
    {{{ 2260,     0,    0 }, 0, {    0,    0 }, {    0, 0, -127, 0xFF }}},
    {{{ 2260, -1750,    0 }, 0, {    0, 5120 }, {    0, 0, -127, 0xFF }}},
    {{{ 1500, -1750,    0 }, 0, { 2560, 5120 }, {    0, 0, -127, 0xFF }}},
    {{{ 1500,     0,    0 }, 0, { 2560,    0 }, {    0, 0, -127, 0xFF }}},
    // k=0 muro interior
    {{{ 1500,   860,    0 }, 0, {    0,    0 }, {    0, 0, -127, 0xFF }}},
    {{{ 1500, -1750,    0 }, 0, {    0, 6144 }, {    0, 0, -127, 0xFF }}},
    {{{ 1100, -1750,    0 }, 0, { 1536, 6144 }, {    0, 0, -127, 0xFF }}},
    {{{ 1100,   860,    0 }, 0, { 1536,    0 }, {    0, 0, -127, 0xFF }}},
    // k=4 camino
    {{{    0,   600, 1320 }, 0, {    0,    0 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150, 1320 }, 0, {    0, 5120 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150, 1989 }, 0, { 2560, 5120 }, { -127, 0,    0, 0xFF }}},
    {{{    0,   600, 1989 }, 0, { 2560,    0 }, { -127, 0,    0, 0xFF }}},
    // k=4 muro interior
    {{{    0,  1460,  968 }, 0, {    0,    0 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150,  968 }, 0, {    0, 6144 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150, 1320 }, 0, { 1536, 6144 }, { -127, 0,    0, 0xFF }}},
    {{{    0,  1460, 1320 }, 0, { 1536,    0 }, { -127, 0,    0, 0xFF }}},
};

// 8) Interior completo de la CUEVA detras de la cascada (boca r=760 100% abierta!)
static const Vtx inf_wfg_cave_a_vtx[16] = {
    // Suelo interior (+Y)
    {{{ 148, 220,  61 }, 0, {    0,    0 }, {   0,  127,   0, 0xFF }}},
    {{{  61, 220, 148 }, 0, { 1024,    0 }, {   0,  127,   0, 0xFF }}},
    {{{ 291, 220, 702 }, 0, { 2048, 2560 }, {   0,  127,   0, 0xFF }}},
    {{{ 702, 220, 291 }, 0, {    0, 2560 }, {   0,  127,   0, 0xFF }}},
    // Techo interior (-Y)
    {{{ 148, 720,  61 }, 0, {    0,    0 }, {   0, -127,   0, 0xFF }}},
    {{{ 702, 720, 291 }, 0, {    0, 2560 }, {   0, -127,   0, 0xFF }}},
    {{{ 291, 720, 702 }, 0, { 2048, 2560 }, {   0, -127,   0, 0xFF }}},
    {{{  61, 720, 148 }, 0, { 1024,    0 }, {   0, -127,   0, 0xFF }}},
    // Fondo de cueva (+X,+Z)
    {{{ 148, 720,  61 }, 0, {    0,    0 }, {  90,    0,  90, 0xFF }}},
    {{{  61, 720, 148 }, 0, { 1024,    0 }, {  90,    0,  90, 0xFF }}},
    {{{  61, 220, 148 }, 0, { 1024, 1792 }, {  90,    0,  90, 0xFF }}},
    {{{ 148, 220,  61 }, 0, {    0, 1792 }, {  90,    0,  90, 0xFF }}},
    // Pared derecha interior (-X,+Z)
    {{{ 702, 720, 291 }, 0, {    0,    0 }, { -49,    0, 117, 0xFF }}},
    {{{ 148, 720,  61 }, 0, { 2560,    0 }, { -49,    0, 117, 0xFF }}},
    {{{ 148, 220,  61 }, 0, { 2560, 1792 }, { -49,    0, 117, 0xFF }}},
    {{{ 702, 220, 291 }, 0, {    0, 1792 }, { -49,    0, 117, 0xFF }}},
};

static const Vtx inf_wfg_cave_b_vtx[8] = {
    // Pared izquierda interior (+X,-Z)
    {{{  61,  720, 148 }, 0, {    0,    0 }, { 117, 0, -49, 0xFF }}},
    {{{ 291,  720, 702 }, 0, { 2560,    0 }, { 117, 0, -49, 0xFF }}},
    {{{ 291,  220, 702 }, 0, { 2560, 1792 }, { 117, 0, -49, 0xFF }}},
    {{{  61,  220, 148 }, 0, {    0, 1792 }, { 117, 0, -49, 0xFF }}},
    // Sello trasero detras de la cueva (-X,-Z)
    {{{ 148,  1320,  61 }, 0, {    0,    0 }, { -90, 0, -90, 0xFF }}},
    {{{ 148, -1600,  61 }, 0, {    0, 6144 }, { -90, 0, -90, 0xFF }}},
    {{{  61, -1600, 148 }, 0, { 1024, 6144 }, { -90, 0, -90, 0xFF }}},
    {{{  61,  1320, 148 }, 0, { 1024,    0 }, { -90, 0, -90, 0xFF }}},
};

// 9) Agua translucida contenida en el nacimiento superior y el labio de la cascada
static const Vtx inf_wfg_water_vtx[8] = {
    {{{ 360, 1340, 155 }, 0, {    0,    0 }, { 235, 250, 255, 200 }}},
    {{{ 155, 1340, 360 }, 0, { 1024,    0 }, { 235, 250, 255, 200 }}},
    {{{ 225, 1338, 505 }, 0, { 1024, 1024 }, { 245, 252, 255, 215 }}},
    {{{ 505, 1338, 225 }, 0, {    0, 1024 }, { 245, 252, 255, 215 }}},
    {{{ 505, 1338, 225 }, 0, {    0,    0 }, { 240, 250, 255, 215 }}},
    {{{ 225, 1338, 505 }, 0, { 1024,    0 }, { 240, 250, 255, 215 }}},
    {{{ 498,  816, 928 }, 0, { 1024, 2048 }, { 255, 255, 255, 225 }}},
    {{{ 928,  816, 498 }, 0, {    0, 2048 }, { 255, 255, 255, 225 }}},
};

static Gfx inf_wfg_road_dl[] = {
    gsSPVertex(inf_wfg_road_vtx, 8, 0),
    gsSP2Triangles(0, 1, 2, 0, 0, 2, 3, 0),
    gsSP2Triangles(4, 5, 6, 0, 4, 6, 7, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_wfg_trims_dl[] = {
    gsSPVertex(inf_wfg_trims_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_wfg_bridge_dl[] = {
    gsSPVertex(inf_wfg_br_top_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPVertex(inf_wfg_br_inbot_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_wfg_rock_dl[] = {
    gsSPVertex(inf_wfg_walls_a_vtx, 16, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPVertex(inf_wfg_gorge_a_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPVertex(inf_wfg_gorge_b_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPVertex(inf_wfg_ends_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsDPPipeSync(),
    gsSPLight(&inf_wfg_l_cave.l, 1),
    gsSPLight(&inf_wfg_l_cave.a, 2),
    gsSPVertex(inf_wfg_cave_a_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPVertex(inf_wfg_cave_b_vtx, 8, 0),
    gsSP2Triangles(0, 1, 2, 0, 0, 2, 3, 0),
    gsSP2Triangles(4, 5, 6, 0, 4, 6, 7, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

Gfx inf_wfg_water_dl[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGBA, G_CC_MODULATERGBA),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPClearGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsDPLoadTextureBlock(inf_wfg_tex_water, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_wfg_water_vtx, 8, 0),
    gsSP2Triangles(0, 1, 2, 0, 0, 2, 3, 0),
    gsSP2Triangles(4, 5, 6, 0, 4, 6, 7, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPSetGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPEndDisplayList(),
};

Gfx inf_wfg_mesh_grass[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_wfg_l_grass.l, 1), gsSPLight(&inf_wfg_l_grass.a, 2),
    gsDPLoadTextureBlock(inf_wfg_tex_trail, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_road_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(inf_wfg_tex_grass, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_trims_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(inf_wfg_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_bridge_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_rock_dl), gsSPEndDisplayList(),
};

Gfx inf_wfg_mesh_stone[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_wfg_l_stone.l, 1), gsSPLight(&inf_wfg_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_wfg_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_road_dl), gsSPDisplayList(inf_wfg_trims_dl), gsSPDisplayList(inf_wfg_bridge_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_rock_dl), gsSPEndDisplayList(),
};

Gfx inf_wfg_mesh_ice[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_wfg_l_ice.l, 1), gsSPLight(&inf_wfg_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_wfg_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_road_dl), gsSPDisplayList(inf_wfg_trims_dl), gsSPDisplayList(inf_wfg_bridge_dl), gsSPDisplayList(inf_wfg_rock_dl), gsSPEndDisplayList(),
};

Gfx inf_wfg_mesh_sand[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_wfg_l_sand.l, 1), gsSPLight(&inf_wfg_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_wfg_tex_sand, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_road_dl), gsSPDisplayList(inf_wfg_trims_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(inf_wfg_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_bridge_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_rock_dl), gsSPEndDisplayList(),
};

Gfx inf_wfg_mesh_lava[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_wfg_l_lava.l, 1), gsSPLight(&inf_wfg_l_lava.a, 2),
    gsDPLoadTextureBlock(inf_wfg_tex_lava, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_road_dl), gsSPDisplayList(inf_wfg_trims_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(inf_wfg_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_bridge_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_wfg_rock_dl), gsSPEndDisplayList(),
};