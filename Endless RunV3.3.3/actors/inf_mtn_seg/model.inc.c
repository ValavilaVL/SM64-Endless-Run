// Tramo recto esculpido de montana poligonal (camino X [0..760], Z [-500..500], Y 0 -> +300)
// 100% cerrado en sus 6 lados + variante remate superior al ras con Y=+300 (oAnimState 5..9)

static const u8 inf_mseg_tex_grass[128] = {
    0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x34,0x8B, 0x23,0x89,
    0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B,
    0x45,0x4D, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D,
    0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
    0x34,0x8B, 0x5E,0x11, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89,
    0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B,
    0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89, 0x5E,0x11,
    0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
};

static const u8 inf_mseg_tex_trail[128] = {
    0x7A,0xCF, 0xAC,0x15, 0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF, 0xCD,0x1B, 0xDE,0x23,
    0xAC,0x15, 0xDE,0x23, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF, 0xCD,0x1B, 0xDE,0x23, 0xCD,0x1B,
    0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15, 0xDE,0x23, 0xCD,0x1B, 0xAC,0x15,
    0x7A,0xCF, 0x7A,0xCF, 0x7A,0xCF, 0xAC,0x15, 0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF,
    0xCD,0x1B, 0xDE,0x23, 0xCD,0x1B, 0x7A,0xCF, 0x7A,0xCF, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15,
    0xDE,0x23, 0xCD,0x1B, 0xAC,0x15, 0xAC,0x15, 0xDE,0x23, 0xCD,0x1B, 0xCD,0x1B, 0xDE,0x23,
    0xAC,0x15, 0xCD,0x1B, 0x7A,0xCF, 0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0xDE,0x23, 0xCD,0x1B,
    0x7A,0xCF, 0xAC,0x15, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15, 0x7A,0xCF,
};

static const u8 inf_mseg_tex_stone[128] = {
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x73,0x9F, 0x8C,0x65, 0x52,0x97,
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65,
    0x8C,0x65, 0x52,0x97, 0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x73,0x9F,
    0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65,
};

static const u8 inf_mseg_tex_ice[128] = {
    0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB,
    0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF,
    0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF,
    0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xFF,0xFF, 0xDF,0xBF,
    0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB,
};

static const u8 inf_mseg_tex_sand[128] = {
    0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD,
    0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
};

static const u8 inf_mseg_tex_lava[128] = {
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF,
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B,
    0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47,
    0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0x49,0xCF, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
};

static const Lights1 inf_mseg_l_grass = gdSPDefLights1(108, 118, 102, 255, 252, 238, 45, 95, 55);
static const Lights1 inf_mseg_l_stone = gdSPDefLights1( 98, 100, 108, 228, 226, 224, 45, 95, 55);
static const Lights1 inf_mseg_l_ice   = gdSPDefLights1(112, 134, 158, 238, 248, 255, 45, 95, 55);
static const Lights1 inf_mseg_l_sand  = gdSPDefLights1(122, 108,  84, 255, 240, 210, 45, 95, 55);
static const Lights1 inf_mseg_l_lava  = gdSPDefLights1(108,  66,  56, 248, 180, 148, 45, 95, 55);

// Camino recto (X 0..760, Z -500..500, Y 0..300)
static const Vtx inf_mseg_road_vtx[4] = {
    {{{   0,   0, -500 }, 0, {    0,    0 }, { 0, 122, -36, 0xFF }}},
    {{{   0, 300,  500 }, 0, {    0, 2048 }, { 0, 122, -36, 0xFF }}},
    {{{ 760, 300,  500 }, 0, { 1536, 2048 }, { 0, 122, -36, 0xFF }}},
    {{{ 760,   0, -500 }, 0, { 1536,    0 }, { 0, 122, -36, 0xFF }}},
};

// ESTANDAR: Hombro superior + remate interior + remate exterior (12 verts)
static const Vtx inf_mseg_trims_std_vtx[12] = {
    // 0..3 hombro superior (-640..0, y+860)
    {{{ -640,  860, -500 }, 0, {    0,    0 }, {   0, 122, -36, 0xFF }}},
    {{{ -640, 1160,  500 }, 0, {    0, 2048 }, {   0, 122, -36, 0xFF }}},
    {{{    0, 1160,  500 }, 0, { 1280, 2048 }, {   0, 122, -36, 0xFF }}},
    {{{    0,  860, -500 }, 0, { 1280,    0 }, {   0, 122, -36, 0xFF }}},
    // 4..7 remate interior (+X, y+700..y+860)
    {{{    0,  860, -500 }, 0, {    0,   0 }, { 127, 0, 0, 0xFF }}},
    {{{    0,  700, -500 }, 0, {    0, 512 }, { 127, 0, 0, 0xFF }}},
    {{{    0, 1000,  500 }, 0, { 2048, 512 }, { 127, 0, 0, 0xFF }}},
    {{{    0, 1160,  500 }, 0, { 2048,   0 }, { 127, 0, 0, 0xFF }}},
    // 8..11 remate exterior (+X, y..y-150)
    {{{  760,    0, -500 }, 0, {    0,   0 }, { 127, 0, 0, 0xFF }}},
    {{{  760, -150, -500 }, 0, {    0, 512 }, { 127, 0, 0, 0xFF }}},
    {{{  760,  150,  500 }, 0, { 2048, 512 }, { 127, 0, 0, 0xFF }}},
    {{{  760,  300,  500 }, 0, { 2048,   0 }, { 127, 0, 0, 0xFF }}},
};

// ESTANDAR: Acantilado interior + exterior + respaldo -X + tapas Z=-500 y Z=+500
static const Vtx inf_mseg_rock_std_a_vtx[12] = {
    // 0..3 muro interior (+X, y..y+700)
    {{{    0,  700, -500 }, 0, {    0,    0 }, {  127, 0, 0, 0xFF }}},
    {{{    0,    0, -500 }, 0, {    0, 2560 }, {  127, 0, 0, 0xFF }}},
    {{{    0,  300,  500 }, 0, { 3584, 2560 }, {  127, 0, 0, 0xFF }}},
    {{{    0, 1000,  500 }, 0, { 3584,    0 }, {  127, 0, 0, 0xFF }}},
    // 4..7 muro exterior (+X, y-150..-1650)
    {{{  760,  -150, -500 }, 0, {    0,    0 }, {  127, 0, 0, 0xFF }}},
    {{{  760, -1650, -500 }, 0, {    0, 5120 }, {  127, 0, 0, 0xFF }}},
    {{{  760, -1350,  500 }, 0, { 3584, 5120 }, {  127, 0, 0, 0xFF }}},
    {{{  760,   150,  500 }, 0, { 3584,    0 }, {  127, 0, 0, 0xFF }}},
    // 8..11 respaldo trasero (-X en X=-640)
    {{{ -640,   860, -500 }, 0, {    0,    0 }, { -127, 0, 0, 0xFF }}},
    {{{ -640, -1650, -500 }, 0, {    0, 6144 }, { -127, 0, 0, 0xFF }}},
    {{{ -640, -1350,  500 }, 0, { 3584, 6144 }, { -127, 0, 0, 0xFF }}},
    {{{ -640,  1160,  500 }, 0, { 3584,    0 }, { -127, 0, 0, 0xFF }}},
};

static const Vtx inf_mseg_rock_std_b_vtx[16] = {
    // 0..3 tapa Z=-500 camino (0..760)
    {{{  760,     0, -500 }, 0, {    0,    0 }, { 0, 0, -127, 0xFF }}},
    {{{  760, -1650, -500 }, 0, {    0, 5120 }, { 0, 0, -127, 0xFF }}},
    {{{    0, -1650, -500 }, 0, { 2560, 5120 }, { 0, 0, -127, 0xFF }}},
    {{{    0,     0, -500 }, 0, { 2560,    0 }, { 0, 0, -127, 0xFF }}},
    // 4..7 tapa Z=-500 bloque interior (-640..0)
    {{{    0,   860, -500 }, 0, {    0,    0 }, { 0, 0, -127, 0xFF }}},
    {{{    0, -1650, -500 }, 0, {    0, 6144 }, { 0, 0, -127, 0xFF }}},
    {{{ -640, -1650, -500 }, 0, { 2048, 6144 }, { 0, 0, -127, 0xFF }}},
    {{{ -640,   860, -500 }, 0, { 2048,    0 }, { 0, 0, -127, 0xFF }}},
    // 8..11 tapa Z=+500 camino (0..760)
    {{{    0,   300,  500 }, 0, {    0,    0 }, { 0, 0,  127, 0xFF }}},
    {{{    0, -1350,  500 }, 0, {    0, 5120 }, { 0, 0,  127, 0xFF }}},
    {{{  760, -1350,  500 }, 0, { 2560, 5120 }, { 0, 0,  127, 0xFF }}},
    {{{  760,   300,  500 }, 0, { 2560,    0 }, { 0, 0,  127, 0xFF }}},
    // 12..15 tapa Z=+500 bloque interior (-640..0)
    {{{ -640,  1160,  500 }, 0, {    0,    0 }, { 0, 0,  127, 0xFF }}},
    {{{ -640, -1350,  500 }, 0, {    0, 6144 }, { 0, 0,  127, 0xFF }}},
    {{{    0, -1350,  500 }, 0, { 2048, 6144 }, { 0, 0,  127, 0xFF }}},
    {{{    0,  1160,  500 }, 0, { 2048,    0 }, { 0, 0,  127, 0xFF }}},
};

// REMATE SUPERIOR (FINIAL): plano exactamente a Y=300
static const Vtx inf_mseg_trims_fin_vtx[8] = {
    {{{ -640,  300, -500 }, 0, {    0,    0 }, {   0, 127, 0, 0xFF }}},
    {{{ -640,  300,  500 }, 0, {    0, 2048 }, {   0, 127, 0, 0xFF }}},
    {{{    0,  300,  500 }, 0, { 1280, 2048 }, {   0, 127, 0, 0xFF }}},
    {{{    0,  300, -500 }, 0, { 1280,    0 }, {   0, 127, 0, 0xFF }}},
    {{{  760,    0, -500 }, 0, {    0,    0 }, { 127,   0, 0, 0xFF }}},
    {{{  760, -150, -500 }, 0, {    0,  512 }, { 127,   0, 0, 0xFF }}},
    {{{  760,  150,  500 }, 0, { 2048,  512 }, { 127,   0, 0, 0xFF }}},
    {{{  760,  300,  500 }, 0, { 2048,    0 }, { 127,   0, 0, 0xFF }}},
};

static const Vtx inf_mseg_rock_fin_a_vtx[11] = {
    // 0..2 triangulo unico muro interior (+X, y=0..300)
    {{{    0,   300, -500 }, 0, {    0,    0 }, {  127, 0, 0, 0xFF }}},
    {{{    0,   300,  500 }, 0, { 3584,    0 }, {  127, 0, 0, 0xFF }}},
    {{{    0,     0, -500 }, 0, {    0, 1024 }, {  127, 0, 0, 0xFF }}},
    // 3..6 muro exterior (+X)
    {{{  760,  -150, -500 }, 0, {    0,    0 }, {  127, 0, 0, 0xFF }}},
    {{{  760, -1650, -500 }, 0, {    0, 5120 }, {  127, 0, 0, 0xFF }}},
    {{{  760, -1350,  500 }, 0, { 3584, 5120 }, {  127, 0, 0, 0xFF }}},
    {{{  760,   150,  500 }, 0, { 3584,    0 }, {  127, 0, 0, 0xFF }}},
    // 7..10 respaldo trasero (-X)
    {{{ -640,   300, -500 }, 0, {    0,    0 }, { -127, 0, 0, 0xFF }}},
    {{{ -640, -1650, -500 }, 0, {    0, 5120 }, { -127, 0, 0, 0xFF }}},
    {{{ -640, -1350,  500 }, 0, { 3584, 5120 }, { -127, 0, 0, 0xFF }}},
    {{{ -640,   300,  500 }, 0, { 3584,    0 }, { -127, 0, 0, 0xFF }}},
};

static const Vtx inf_mseg_rock_fin_b_vtx[12] = {
    // 0..3 tapa Z=-500 camino
    {{{  760,     0, -500 }, 0, {    0,    0 }, { 0, 0, -127, 0xFF }}},
    {{{  760, -1650, -500 }, 0, {    0, 5120 }, { 0, 0, -127, 0xFF }}},
    {{{    0, -1650, -500 }, 0, { 2560, 5120 }, { 0, 0, -127, 0xFF }}},
    {{{    0,     0, -500 }, 0, { 2560,    0 }, { 0, 0, -127, 0xFF }}},
    // 4..7 tapa Z=-500 bloque interior (Y<=300)
    {{{    0,   300, -500 }, 0, {    0,    0 }, { 0, 0, -127, 0xFF }}},
    {{{    0, -1650, -500 }, 0, {    0, 5120 }, { 0, 0, -127, 0xFF }}},
    {{{ -640, -1650, -500 }, 0, { 2048, 5120 }, { 0, 0, -127, 0xFF }}},
    {{{ -640,   300, -500 }, 0, { 2048,    0 }, { 0, 0, -127, 0xFF }}},
    // 8..11 tapa Z=+500 completa (-640..760, Y=300..-1350)
    {{{ -640,   300,  500 }, 0, {    0,    0 }, { 0, 0,  127, 0xFF }}},
    {{{ -640, -1350,  500 }, 0, {    0, 5120 }, { 0, 0,  127, 0xFF }}},
    {{{  760, -1350,  500 }, 0, { 4096, 5120 }, { 0, 0,  127, 0xFF }}},
    {{{  760,   300,  500 }, 0, { 4096,    0 }, { 0, 0,  127, 0xFF }}},
};

static Gfx inf_mseg_road_dl[] = {
    gsSPVertex(inf_mseg_road_vtx, 4, 0),
    gsSP2Triangles(0, 1, 2, 0, 0, 2, 3, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_mseg_trims_std_dl[] = {
    gsSPVertex(inf_mseg_trims_std_vtx, 12, 0),
    gsSP2Triangles(0, 1, 2, 0, 0, 2, 3, 0),
    gsSP2Triangles(4, 6, 5, 0, 4, 7, 6, 0),
    gsSP2Triangles(8, 10, 9, 0, 8, 11, 10, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_mseg_rocks_std_dl[] = {
    gsSPVertex(inf_mseg_rock_std_a_vtx, 12, 0),
    gsSP2Triangles(0, 2, 1, 0, 0, 3, 2, 0),
    gsSP2Triangles(4, 6, 5, 0, 4, 7, 6, 0),
    gsSP2Triangles(8, 9, 10, 0, 8, 10, 11, 0),
    gsSPVertex(inf_mseg_rock_std_b_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

static Gfx inf_mseg_trims_fin_dl[] = {
    gsSPVertex(inf_mseg_trims_fin_vtx, 8, 0),
    gsSP2Triangles(0, 1, 2, 0, 0, 2, 3, 0),
    gsSP2Triangles(4, 6, 5, 0, 4, 7, 6, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_mseg_rocks_fin_dl[] = {
    gsSPVertex(inf_mseg_rock_fin_a_vtx, 11, 0),
    gsSP1Triangle(0, 1, 2, 0),
    gsSP2Triangles(3, 5, 4, 0, 3, 6, 5, 0),
    gsSP2Triangles(7, 8, 9, 0, 7, 9, 10, 0),
    gsSPVertex(inf_mseg_rock_fin_b_vtx, 12, 0),
    gsSP2Triangles(0, 1, 2, 0, 0, 2, 3, 0),
    gsSP2Triangles(4, 5, 6, 0, 4, 6, 7, 0),
    gsSP2Triangles(8, 9, 10, 0, 8, 10, 11, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

// Variantes estandar (0..4)
Gfx inf_mtn_seg_mesh_grass[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_grass.l, 1), gsSPLight(&inf_mseg_l_grass.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_trail, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl),
    gsDPLoadTextureBlock(inf_mseg_tex_grass, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_trims_std_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_rocks_std_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_seg_mesh_stone[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_stone.l, 1), gsSPLight(&inf_mseg_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl), gsSPDisplayList(inf_mseg_trims_std_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_rocks_std_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_seg_mesh_ice[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_ice.l, 1), gsSPLight(&inf_mseg_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl), gsSPDisplayList(inf_mseg_trims_std_dl), gsSPDisplayList(inf_mseg_rocks_std_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_seg_mesh_sand[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_sand.l, 1), gsSPLight(&inf_mseg_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_sand, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl), gsSPDisplayList(inf_mseg_trims_std_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_rocks_std_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_seg_mesh_lava[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_lava.l, 1), gsSPLight(&inf_mseg_l_lava.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_lava, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl), gsSPDisplayList(inf_mseg_trims_std_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_rocks_std_dl), gsSPEndDisplayList(),
};

// Variantes remate superior (5..9)
Gfx inf_mtn_seg_top_grass[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_grass.l, 1), gsSPLight(&inf_mseg_l_grass.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_trail, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl),
    gsDPLoadTextureBlock(inf_mseg_tex_grass, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_trims_fin_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_rocks_fin_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_seg_top_stone[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_stone.l, 1), gsSPLight(&inf_mseg_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl), gsSPDisplayList(inf_mseg_trims_fin_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_rocks_fin_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_seg_top_ice[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_ice.l, 1), gsSPLight(&inf_mseg_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl), gsSPDisplayList(inf_mseg_trims_fin_dl), gsSPDisplayList(inf_mseg_rocks_fin_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_seg_top_sand[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_sand.l, 1), gsSPLight(&inf_mseg_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_sand, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl), gsSPDisplayList(inf_mseg_trims_fin_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_rocks_fin_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_seg_top_lava[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_mseg_l_lava.l, 1), gsSPLight(&inf_mseg_l_lava.a, 2),
    gsDPLoadTextureBlock(inf_mseg_tex_lava, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_road_dl), gsSPDisplayList(inf_mseg_trims_fin_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_mseg_rocks_fin_dl), gsSPEndDisplayList(),
};