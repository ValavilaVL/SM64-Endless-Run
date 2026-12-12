// Arco continuo de montana (90 grados, q=0.88, sube Y=0 -> +600)
// oAnimState 0..4: sector estandar sellado | oAnimState 5..9: remate superior al ras con Y=600

static const u8 inf_helix_tex_grass[128] = {
    0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x34,0x8B, 0x23,0x89,
    0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B,
    0x45,0x4D, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D,
    0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
    0x34,0x8B, 0x5E,0x11, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89,
    0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B,
    0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89, 0x5E,0x11,
    0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
};

static const u8 inf_helix_tex_trail[128] = {
    0x7A,0xCF, 0xAC,0x15, 0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF, 0xCD,0x1B, 0xDE,0x23,
    0xAC,0x15, 0xDE,0x23, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF, 0xCD,0x1B, 0xDE,0x23, 0xCD,0x1B,
    0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15, 0xDE,0x23, 0xCD,0x1B, 0xAC,0x15,
    0x7A,0xCF, 0x7A,0xCF, 0x7A,0xCF, 0xAC,0x15, 0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0x7A,0xCF,
    0xCD,0x1B, 0xDE,0x23, 0xCD,0x1B, 0x7A,0xCF, 0x7A,0xCF, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15,
    0xDE,0x23, 0xCD,0x1B, 0xAC,0x15, 0xAC,0x15, 0xDE,0x23, 0xCD,0x1B, 0xCD,0x1B, 0xDE,0x23,
    0xAC,0x15, 0xCD,0x1B, 0x7A,0xCF, 0xCD,0x1B, 0xCD,0x1B, 0xAC,0x15, 0xDE,0x23, 0xCD,0x1B,
    0x7A,0xCF, 0xAC,0x15, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15, 0x7A,0xCF, 0xAC,0x15, 0x7A,0xCF,
};

static const u8 inf_helix_tex_stone[128] = {
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x73,0x9F, 0x8C,0x65, 0x52,0x97,
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65,
    0x8C,0x65, 0x52,0x97, 0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x73,0x9F,
    0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65,
};

static const u8 inf_helix_tex_ice[128] = {
    0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB,
    0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF,
    0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF,
    0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xFF,0xFF, 0xDF,0xBF,
    0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB,
};

static const u8 inf_helix_tex_sand[128] = {
    0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD,
    0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
};

static const u8 inf_helix_tex_lava[128] = {
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF,
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B,
    0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47,
    0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0x49,0xCF, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
};

static const Lights1 inf_helix_l_grass = gdSPDefLights1(108, 118, 102, 255, 252, 238, 45, 95, 55);
static const Lights1 inf_helix_l_stone = gdSPDefLights1( 98, 100, 108, 228, 226, 224, 45, 95, 55);
static const Lights1 inf_helix_l_ice   = gdSPDefLights1(112, 134, 158, 238, 248, 255, 45, 95, 55);
static const Lights1 inf_helix_l_sand  = gdSPDefLights1(122, 108,  84, 255, 240, 210, 45, 95, 55);
static const Lights1 inf_helix_l_lava  = gdSPDefLights1(108,  66,  56, 248, 180, 148, 45, 95, 55);

// 1) Camino continuo curvo (comun a estandar y remate superior)
static const Vtx inf_helix_road_vtx[10] = {
    {{{ 1500,   0,    0 }, 0, {    0,    0 }, { 12, 123, -30, 0xFF }}},
    {{{ 1342, 150,  556 }, 0, {    0, 1280 }, { 18, 123, -26, 0xFF }}},
    {{{  995, 300,  995 }, 0, {    0, 2560 }, { 28, 122, -18, 0xFF }}},
    {{{  522, 450, 1259 }, 0, {    0, 3840 }, { 34, 122,  -6, 0xFF }}},
    {{{    0, 600, 1320 }, 0, {    0, 5120 }, { 35, 122,   0, 0xFF }}},

    {{{ 2260,   0,    0 }, 0, { 1536,    0 }, { 12, 123, -30, 0xFF }}},
    {{{ 2022, 150,  838 }, 0, { 1536, 1280 }, { 18, 123, -26, 0xFF }}},
    {{{ 1499, 300, 1499 }, 0, { 1536, 2560 }, { 28, 122, -18, 0xFF }}},
    {{{  786, 450, 1897 }, 0, { 1536, 3840 }, { 34, 122,  -6, 0xFF }}},
    {{{    0, 600, 1989 }, 0, { 1536, 5120 }, { 35, 122,   0, 0xFF }}},
};

// 2) Remate de pasto bajo borde exterior del camino (comun)
static const Vtx inf_helix_outtrim_vtx[16] = {
    {{{ 2260,    0,    0 }, 0, {    0,   0 }, { 122, 0,  35, 0xFF }}},
    {{{ 2260, -150,    0 }, 0, {    0, 512 }, { 122, 0,  35, 0xFF }}},
    {{{ 2022,    0,  838 }, 0, { 1792, 512 }, { 122, 0,  35, 0xFF }}},
    {{{ 2022,  150,  838 }, 0, { 1792,   0 }, { 122, 0,  35, 0xFF }}},

    {{{ 2022,  150,  838 }, 0, {    0,   0 }, { 100, 0,  79, 0xFF }}},
    {{{ 2022,    0,  838 }, 0, {    0, 512 }, { 100, 0,  79, 0xFF }}},
    {{{ 1499,  150, 1499 }, 0, { 1792, 512 }, { 100, 0,  79, 0xFF }}},
    {{{ 1499,  300, 1499 }, 0, { 1792,   0 }, { 100, 0,  79, 0xFF }}},

    {{{ 1499,  300, 1499 }, 0, {    0,   0 }, {  62, 0, 111, 0xFF }}},
    {{{ 1499,  150, 1499 }, 0, {    0, 512 }, {  62, 0, 111, 0xFF }}},
    {{{  786,  300, 1897 }, 0, { 1792, 512 }, {  62, 0, 111, 0xFF }}},
    {{{  786,  450, 1897 }, 0, { 1792,   0 }, {  62, 0, 111, 0xFF }}},

    {{{  786,  450, 1897 }, 0, {    0,   0 }, {  15, 0, 126, 0xFF }}},
    {{{  786,  300, 1897 }, 0, {    0, 512 }, {  15, 0, 126, 0xFF }}},
    {{{    0,  450, 1989 }, 0, { 1792, 512 }, {  15, 0, 126, 0xFF }}},
    {{{    0,  600, 1989 }, 0, { 1792,   0 }, {  15, 0, 126, 0xFF }}},
};

// 3) Acantilado exterior de roca (comun)
static const Vtx inf_helix_outrock_vtx[16] = {
    {{{ 2260,  -150,    0 }, 0, {    0,    0 }, { 122, 0,  35, 0xFF }}},
    {{{ 2260, -1750,    0 }, 0, {    0, 5120 }, { 122, 0,  35, 0xFF }}},
    {{{ 2022, -1600,  838 }, 0, { 3584, 5120 }, { 122, 0,  35, 0xFF }}},
    {{{ 2022,     0,  838 }, 0, { 3584,    0 }, { 122, 0,  35, 0xFF }}},

    {{{ 2022,     0,  838 }, 0, {    0,    0 }, { 100, 0,  79, 0xFF }}},
    {{{ 2022, -1600,  838 }, 0, {    0, 5120 }, { 100, 0,  79, 0xFF }}},
    {{{ 1499, -1450, 1499 }, 0, { 3584, 5120 }, { 100, 0,  79, 0xFF }}},
    {{{ 1499,   150, 1499 }, 0, { 3584,    0 }, { 100, 0,  79, 0xFF }}},

    {{{ 1499,   150, 1499 }, 0, {    0,    0 }, {  62, 0, 111, 0xFF }}},
    {{{ 1499, -1450, 1499 }, 0, {    0, 5120 }, {  62, 0, 111, 0xFF }}},
    {{{  786, -1300, 1897 }, 0, { 3584, 5120 }, {  62, 0, 111, 0xFF }}},
    {{{  786,   300, 1897 }, 0, { 3584,    0 }, {  62, 0, 111, 0xFF }}},

    {{{  786,   300, 1897 }, 0, {    0,    0 }, {  15, 0, 126, 0xFF }}},
    {{{  786, -1300, 1897 }, 0, {    0, 5120 }, {  15, 0, 126, 0xFF }}},
    {{{    0, -1150, 1989 }, 0, { 3584, 5120 }, {  15, 0, 126, 0xFF }}},
    {{{    0,   450, 1989 }, 0, { 3584,    0 }, {  15, 0, 126, 0xFF }}},
};

// 4) ESTANDAR: Hombro superior, remate interior y muro interior (y..y+860) + sello trasero en R_cap
static const Vtx inf_helix_cap_std_vtx[10] = {
    {{{ 1100,  860,    0 }, 0, {    0,    0 }, { 16, 120, -39, 0xFF }}},
    {{{  984, 1010,  408 }, 0, {    0, 1024 }, { 24, 119, -35, 0xFF }}},
    {{{  730, 1160,  730 }, 0, {    0, 2048 }, { 36, 119, -24, 0xFF }}},
    {{{  382, 1310,  923 }, 0, {    0, 3072 }, { 44, 118,  -8, 0xFF }}},
    {{{    0, 1460,  968 }, 0, {    0, 4096 }, { 46, 118,   0, 0xFF }}},

    {{{ 1500,  860,    0 }, 0, { 1024,    0 }, { 16, 120, -39, 0xFF }}},
    {{{ 1342, 1010,  556 }, 0, { 1024, 1024 }, { 24, 119, -35, 0xFF }}},
    {{{  995, 1160,  995 }, 0, { 1024, 2048 }, { 36, 119, -24, 0xFF }}},
    {{{  522, 1310, 1259 }, 0, { 1024, 3072 }, { 44, 118,  -8, 0xFF }}},
    {{{    0, 1460, 1320 }, 0, { 1024, 4096 }, { 46, 118,   0, 0xFF }}},
};

static const Vtx inf_helix_intrim_std_vtx[16] = {
    {{{ 1500,  860,    0 }, 0, {    0,   0 }, { 122, 0,  35, 0xFF }}},
    {{{ 1500,  700,    0 }, 0, {    0, 512 }, { 122, 0,  35, 0xFF }}},
    {{{ 1342,  850,  556 }, 0, { 1280, 512 }, { 122, 0,  35, 0xFF }}},
    {{{ 1342, 1010,  556 }, 0, { 1280,   0 }, { 122, 0,  35, 0xFF }}},

    {{{ 1342, 1010,  556 }, 0, {    0,   0 }, { 100, 0,  79, 0xFF }}},
    {{{ 1342,  850,  556 }, 0, {    0, 512 }, { 100, 0,  79, 0xFF }}},
    {{{  995, 1000,  995 }, 0, { 1280, 512 }, { 100, 0,  79, 0xFF }}},
    {{{  995, 1160,  995 }, 0, { 1280,   0 }, { 100, 0,  79, 0xFF }}},

    {{{  995, 1160,  995 }, 0, {    0,   0 }, {  62, 0, 111, 0xFF }}},
    {{{  995, 1000,  995 }, 0, {    0, 512 }, {  62, 0, 111, 0xFF }}},
    {{{  522, 1150, 1259 }, 0, { 1280, 512 }, {  62, 0, 111, 0xFF }}},
    {{{  522, 1310, 1259 }, 0, { 1280,   0 }, {  62, 0, 111, 0xFF }}},

    {{{  522, 1310, 1259 }, 0, {    0,   0 }, {  15, 0, 126, 0xFF }}},
    {{{  522, 1150, 1259 }, 0, {    0, 512 }, {  15, 0, 126, 0xFF }}},
    {{{    0, 1300, 1320 }, 0, { 1280, 512 }, {  15, 0, 126, 0xFF }}},
    {{{    0, 1460, 1320 }, 0, { 1280,   0 }, {  15, 0, 126, 0xFF }}},
};

static const Vtx inf_helix_inrock_std_vtx[16] = {
    {{{ 1500,  700,    0 }, 0, {    0,    0 }, { 122, 0,  35, 0xFF }}},
    {{{ 1500,    0,    0 }, 0, {    0, 2560 }, { 122, 0,  35, 0xFF }}},
    {{{ 1342,  150,  556 }, 0, { 2560, 2560 }, { 122, 0,  35, 0xFF }}},
    {{{ 1342,  850,  556 }, 0, { 2560,    0 }, { 122, 0,  35, 0xFF }}},

    {{{ 1342,  850,  556 }, 0, {    0,    0 }, { 100, 0,  79, 0xFF }}},
    {{{ 1342,  150,  556 }, 0, {    0, 2560 }, { 100, 0,  79, 0xFF }}},
    {{{  995,  300,  995 }, 0, { 2560, 2560 }, { 100, 0,  79, 0xFF }}},
    {{{  995, 1000,  995 }, 0, { 2560,    0 }, { 100, 0,  79, 0xFF }}},

    {{{  995, 1000,  995 }, 0, {    0,    0 }, {  62, 0, 111, 0xFF }}},
    {{{  995,  300,  995 }, 0, {    0, 2560 }, {  62, 0, 111, 0xFF }}},
    {{{  522,  450, 1259 }, 0, { 2560, 2560 }, {  62, 0, 111, 0xFF }}},
    {{{  522, 1150, 1259 }, 0, { 2560,    0 }, {  62, 0, 111, 0xFF }}},

    {{{  522, 1150, 1259 }, 0, {    0,    0 }, {  15, 0, 126, 0xFF }}},
    {{{  522,  450, 1259 }, 0, {    0, 2560 }, {  15, 0, 126, 0xFF }}},
    {{{    0,  600, 1320 }, 0, { 2560, 2560 }, {  15, 0, 126, 0xFF }}},
    {{{    0, 1300, 1320 }, 0, { 2560,    0 }, {  15, 0, 126, 0xFF }}},
};

// Sello trasero mirando hacia adentro (-r) en R_cap (evita transparencia desde el interior)
static const Vtx inf_helix_back_std_vtx[16] = {
    {{{ 1100,   860,   0 }, 0, {    0,    0 }, { -122, 0,  -35, 0xFF }}},
    {{{ 1100, -1750,   0 }, 0, {    0, 6144 }, { -122, 0,  -35, 0xFF }}},
    {{{  984, -1600, 408 }, 0, { 2560, 6144 }, { -122, 0,  -35, 0xFF }}},
    {{{  984,  1010, 408 }, 0, { 2560,    0 }, { -122, 0,  -35, 0xFF }}},

    {{{  984,  1010, 408 }, 0, {    0,    0 }, { -100, 0,  -79, 0xFF }}},
    {{{  984, -1600, 408 }, 0, {    0, 6144 }, { -100, 0,  -79, 0xFF }}},
    {{{  730, -1450, 730 }, 0, { 2560, 6144 }, { -100, 0,  -79, 0xFF }}},
    {{{  730,  1160, 730 }, 0, { 2560,    0 }, { -100, 0,  -79, 0xFF }}},

    {{{  730,  1160, 730 }, 0, {    0,    0 }, {  -62, 0, -111, 0xFF }}},
    {{{  730, -1450, 730 }, 0, {    0, 6144 }, {  -62, 0, -111, 0xFF }}},
    {{{  382, -1300, 923 }, 0, { 2560, 6144 }, {  -62, 0, -111, 0xFF }}},
    {{{  382,  1310, 923 }, 0, { 2560,    0 }, {  -62, 0, -111, 0xFF }}},

    {{{  382,  1310, 923 }, 0, {    0,    0 }, {  -15, 0, -126, 0xFF }}},
    {{{  382, -1300, 923 }, 0, {    0, 6144 }, {  -15, 0, -126, 0xFF }}},
    {{{    0, -1150, 968 }, 0, { 2560, 6144 }, {  -15, 0, -126, 0xFF }}},
    {{{    0,  1460, 968 }, 0, { 2560,    0 }, {  -15, 0, -126, 0xFF }}},
};

// Tapas completas en k=0 (-Z) y k=4 (-X): cierran tanto camino como muro interior!
static const Vtx inf_helix_ends_std_vtx[16] = {
    // k=0 camino (1500..2260, y=0..-1750)
    {{{ 2260,     0,    0 }, 0, {    0,    0 }, {    0, 0, -127, 0xFF }}},
    {{{ 2260, -1750,    0 }, 0, {    0, 5120 }, {    0, 0, -127, 0xFF }}},
    {{{ 1500, -1750,    0 }, 0, { 2560, 5120 }, {    0, 0, -127, 0xFF }}},
    {{{ 1500,     0,    0 }, 0, { 2560,    0 }, {    0, 0, -127, 0xFF }}},
    // k=0 muro interior (1100..1500, y=860..-1750)
    {{{ 1500,   860,    0 }, 0, {    0,    0 }, {    0, 0, -127, 0xFF }}},
    {{{ 1500, -1750,    0 }, 0, {    0, 6144 }, {    0, 0, -127, 0xFF }}},
    {{{ 1100, -1750,    0 }, 0, { 1536, 6144 }, {    0, 0, -127, 0xFF }}},
    {{{ 1100,   860,    0 }, 0, { 1536,    0 }, {    0, 0, -127, 0xFF }}},
    // k=4 camino (1320..1989, y=600..-1150)
    {{{    0,   600, 1320 }, 0, {    0,    0 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150, 1320 }, 0, {    0, 5120 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150, 1989 }, 0, { 2560, 5120 }, { -127, 0,    0, 0xFF }}},
    {{{    0,   600, 1989 }, 0, { 2560,    0 }, { -127, 0,    0, 0xFF }}},
    // k=4 muro interior (968..1320, y=1460..-1150)
    {{{    0,  1460,  968 }, 0, {    0,    0 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150,  968 }, 0, {    0, 6144 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150, 1320 }, 0, { 1536, 6144 }, { -127, 0,    0, 0xFF }}},
    {{{    0,  1460, 1320 }, 0, { 1536,    0 }, { -127, 0,    0, 0xFF }}},
};

// 5) REMATE SUPERIOR (FINIAL): plano exactamente a Y=600 (NADA sobresale sobre la cumbre!)
static const Vtx inf_helix_cap_fin_vtx[10] = {
    {{{ 1100, 600,    0 }, 0, {    0,    0 }, { 0, 127, 0, 0xFF }}},
    {{{  984, 600,  408 }, 0, {    0, 1024 }, { 0, 127, 0, 0xFF }}},
    {{{  730, 600,  730 }, 0, {    0, 2048 }, { 0, 127, 0, 0xFF }}},
    {{{  382, 600,  923 }, 0, {    0, 3072 }, { 0, 127, 0, 0xFF }}},
    {{{    0, 600,  968 }, 0, {    0, 4096 }, { 0, 127, 0, 0xFF }}},

    {{{ 1500, 600,    0 }, 0, { 1024,    0 }, { 0, 127, 0, 0xFF }}},
    {{{ 1342, 600,  556 }, 0, { 1024, 1024 }, { 0, 127, 0, 0xFF }}},
    {{{  995, 600,  995 }, 0, { 1024, 2048 }, { 0, 127, 0, 0xFF }}},
    {{{  522, 600, 1259 }, 0, { 1024, 3072 }, { 0, 127, 0, 0xFF }}},
    {{{    0, 600, 1320 }, 0, { 1024, 4096 }, { 0, 127, 0, 0xFF }}},
};

static const Vtx inf_helix_inrock_fin_vtx[15] = {
    // seg 0 (y=0..600)
    {{{ 1500, 600,    0 }, 0, {    0,    0 }, { 122, 0,  35, 0xFF }}},
    {{{ 1500,   0,    0 }, 0, {    0, 2048 }, { 122, 0,  35, 0xFF }}},
    {{{ 1342, 150,  556 }, 0, { 2560, 1536 }, { 122, 0,  35, 0xFF }}},
    {{{ 1342, 600,  556 }, 0, { 2560,    0 }, { 122, 0,  35, 0xFF }}},
    // seg 1 (y=150..600)
    {{{ 1342, 600,  556 }, 0, {    0,    0 }, { 100, 0,  79, 0xFF }}},
    {{{ 1342, 150,  556 }, 0, {    0, 1536 }, { 100, 0,  79, 0xFF }}},
    {{{  995, 300,  995 }, 0, { 2560, 1024 }, { 100, 0,  79, 0xFF }}},
    {{{  995, 600,  995 }, 0, { 2560,    0 }, { 100, 0,  79, 0xFF }}},
    // seg 2 (y=300..600)
    {{{  995, 600,  995 }, 0, {    0,    0 }, {  62, 0, 111, 0xFF }}},
    {{{  995, 300,  995 }, 0, {    0, 1024 }, {  62, 0, 111, 0xFF }}},
    {{{  522, 450, 1259 }, 0, { 2560,  512 }, {  62, 0, 111, 0xFF }}},
    {{{  522, 600, 1259 }, 0, { 2560,    0 }, {  62, 0, 111, 0xFF }}},
    // seg 3 (triangulo unico: y=450..600 converge a k=4 en y=600)
    {{{  522, 600, 1259 }, 0, {    0,    0 }, {  15, 0, 126, 0xFF }}},
    {{{  522, 450, 1259 }, 0, {    0,  512 }, {  15, 0, 126, 0xFF }}},
    {{{    0, 600, 1320 }, 0, { 2560,    0 }, {  15, 0, 126, 0xFF }}},
};

static const Vtx inf_helix_ends_fin_vtx[12] = {
    // k=0 camino
    {{{ 2260,     0,    0 }, 0, {    0,    0 }, {    0, 0, -127, 0xFF }}},
    {{{ 2260, -1750,    0 }, 0, {    0, 5120 }, {    0, 0, -127, 0xFF }}},
    {{{ 1500, -1750,    0 }, 0, { 2560, 5120 }, {    0, 0, -127, 0xFF }}},
    {{{ 1500,     0,    0 }, 0, { 2560,    0 }, {    0, 0, -127, 0xFF }}},
    // k=0 muro interior (solo hasta Y=600)
    {{{ 1500,   600,    0 }, 0, {    0,    0 }, {    0, 0, -127, 0xFF }}},
    {{{ 1500, -1750,    0 }, 0, {    0, 6144 }, {    0, 0, -127, 0xFF }}},
    {{{ 1100, -1750,    0 }, 0, { 1536, 6144 }, {    0, 0, -127, 0xFF }}},
    {{{ 1100,   600,    0 }, 0, { 1536,    0 }, {    0, 0, -127, 0xFF }}},
    // k=4 cierre continuo completo (968..1989, y=600..-1150)
    {{{    0,   600,  968 }, 0, {    0,    0 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150,  968 }, 0, {    0, 5120 }, { -127, 0,    0, 0xFF }}},
    {{{    0, -1150, 1989 }, 0, { 3584, 5120 }, { -127, 0,    0, 0xFF }}},
    {{{    0,   600, 1989 }, 0, { 3584,    0 }, { -127, 0,    0, 0xFF }}},
};

static Gfx inf_helix_road_dl[] = {
    gsSPVertex(inf_helix_road_vtx, 10, 0),
    gsSP2Triangles(0, 1, 6, 0, 0, 6, 5, 0),
    gsSP2Triangles(1, 2, 7, 0, 1, 7, 6, 0),
    gsSP2Triangles(2, 3, 8, 0, 2, 8, 7, 0),
    gsSP2Triangles(3, 4, 9, 0, 3, 9, 8, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_helix_trims_std_dl[] = {
    gsSPVertex(inf_helix_cap_std_vtx, 10, 0),
    gsSP2Triangles(0, 1, 6, 0, 0, 6, 5, 0),
    gsSP2Triangles(1, 2, 7, 0, 1, 7, 6, 0),
    gsSP2Triangles(2, 3, 8, 0, 2, 8, 7, 0),
    gsSP2Triangles(3, 4, 9, 0, 3, 9, 8, 0),
    gsSPVertex(inf_helix_intrim_std_vtx, 16, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPVertex(inf_helix_outtrim_vtx, 16, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_helix_rocks_std_dl[] = {
    gsSPVertex(inf_helix_inrock_std_vtx, 16, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPVertex(inf_helix_outrock_vtx, 16, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPVertex(inf_helix_back_std_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPVertex(inf_helix_ends_std_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

static Gfx inf_helix_trims_fin_dl[] = {
    gsSPVertex(inf_helix_cap_fin_vtx, 10, 0),
    gsSP2Triangles(0, 1, 6, 0, 0, 6, 5, 0),
    gsSP2Triangles(1, 2, 7, 0, 1, 7, 6, 0),
    gsSP2Triangles(2, 3, 8, 0, 2, 8, 7, 0),
    gsSP2Triangles(3, 4, 9, 0, 3, 9, 8, 0),
    gsSPVertex(inf_helix_outtrim_vtx, 16, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_helix_rocks_fin_dl[] = {
    gsSPVertex(inf_helix_inrock_fin_vtx, 15, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP1Triangle(12, 14, 13, 0),
    gsSPVertex(inf_helix_outrock_vtx, 16, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPVertex(inf_helix_ends_fin_vtx, 12, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

// Variantes estandar (0..4)
Gfx inf_mtn_helix_mesh_grass[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_grass.l, 1), gsSPLight(&inf_helix_l_grass.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_trail, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl),
    gsDPLoadTextureBlock(inf_helix_tex_grass, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_trims_std_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_rocks_std_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_helix_mesh_stone[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_stone.l, 1), gsSPLight(&inf_helix_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl), gsSPDisplayList(inf_helix_trims_std_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_rocks_std_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_helix_mesh_ice[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_ice.l, 1), gsSPLight(&inf_helix_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl), gsSPDisplayList(inf_helix_trims_std_dl), gsSPDisplayList(inf_helix_rocks_std_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_helix_mesh_sand[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_sand.l, 1), gsSPLight(&inf_helix_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_sand, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl), gsSPDisplayList(inf_helix_trims_std_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_rocks_std_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_helix_mesh_lava[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_lava.l, 1), gsSPLight(&inf_helix_l_lava.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_lava, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl), gsSPDisplayList(inf_helix_trims_std_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_rocks_std_dl), gsSPEndDisplayList(),
};

// Variantes de remate superior al ras con Y=600 (5..9)
Gfx inf_mtn_helix_top_grass[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_grass.l, 1), gsSPLight(&inf_helix_l_grass.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_trail, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl),
    gsDPLoadTextureBlock(inf_helix_tex_grass, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_trims_fin_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_rocks_fin_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_helix_top_stone[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_stone.l, 1), gsSPLight(&inf_helix_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl), gsSPDisplayList(inf_helix_trims_fin_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_rocks_fin_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_helix_top_ice[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_ice.l, 1), gsSPLight(&inf_helix_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl), gsSPDisplayList(inf_helix_trims_fin_dl), gsSPDisplayList(inf_helix_rocks_fin_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_helix_top_sand[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_sand.l, 1), gsSPLight(&inf_helix_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_sand, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl), gsSPDisplayList(inf_helix_trims_fin_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_rocks_fin_dl), gsSPEndDisplayList(),
};

Gfx inf_mtn_helix_top_lava[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_helix_l_lava.l, 1), gsSPLight(&inf_helix_l_lava.a, 2),
    gsDPLoadTextureBlock(inf_helix_tex_lava, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_road_dl), gsSPDisplayList(inf_helix_trims_fin_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_helix_rocks_fin_dl), gsSPEndDisplayList(),
};