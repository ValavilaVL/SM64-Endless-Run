// Cumbre modular sellada (R=1480 unificado en todas las variantes, crater profundo Y=-420 nadable)

static const u8 inf_sum_tex_grass[128] = {
    0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x34,0x8B, 0x23,0x89,
    0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B,
    0x45,0x4D, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D,
    0x5E,0x11, 0x45,0x4D, 0x45,0x4D, 0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
    0x34,0x8B, 0x5E,0x11, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89,
    0x45,0x4D, 0x34,0x8B, 0x23,0x89, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B,
    0x23,0x89, 0x45,0x4D, 0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x23,0x89, 0x5E,0x11,
    0x45,0x4D, 0x34,0x8B, 0x5E,0x11, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D, 0x34,0x8B, 0x45,0x4D,
};

static const u8 inf_sum_tex_stone[128] = {
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x73,0x9F, 0x8C,0x65, 0x52,0x97,
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65,
    0x8C,0x65, 0x52,0x97, 0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x73,0x9F,
    0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65,
};

static const u8 inf_sum_tex_ice[128] = {
    0xDF,0xBF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB,
    0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF,
    0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF,
    0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF,
    0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xFF,0xFF, 0xDF,0xBF,
    0xFF,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0xDF,0xBF, 0x9E,0xFF,
    0xDF,0xBF, 0x9E,0xFF, 0xDF,0xBF, 0x9E,0xFF, 0x75,0xFB, 0x9E,0xFF, 0x9E,0xFF, 0x75,0xFB,
};

static const u8 inf_sum_tex_sand[128] = {
    0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD,
    0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
};

static const u8 inf_sum_tex_lava[128] = {
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF,
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B,
    0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47,
    0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0x49,0xCF, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
};

static const u8 inf_sum_tex_water[128] = {
    0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF, 0x76,0xBF,
    0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB,
    0x3C,0xFB, 0xEF,0xFF, 0x76,0xBF, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73,
    0x76,0xBF, 0x76,0xBF, 0x3C,0xFB, 0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF, 0x76,0xBF, 0x3C,0xFB,
    0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73,
    0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB,
    0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF,
    0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF,
};

static const Lights1 inf_sum_l_grass = gdSPDefLights1(108, 118, 102, 255, 252, 238, 45, 95, 55);
static const Lights1 inf_sum_l_stone = gdSPDefLights1( 98, 100, 108, 228, 226, 224, 45, 95, 55);
static const Lights1 inf_sum_l_ice   = gdSPDefLights1(112, 134, 158, 238, 248, 255, 45, 95, 55);
static const Lights1 inf_sum_l_sand  = gdSPDefLights1(122, 108,  84, 255, 240, 210, 45, 95, 55);
static const Lights1 inf_sum_l_lava  = gdSPDefLights1(108,  66,  56, 248, 180, 148, 45, 95, 55);

// 1) Meseta superior plana (R=1480, Y=0)
static const Vtx inf_sum_top_vtx[9] = {
    {{{     0, 0,     0 }, 0, { 2960, 2960 }, { 0, 127, 0, 0xFF }}},
    {{{  1480, 0,     0 }, 0, { 5920, 2960 }, { 0, 127, 0, 0xFF }}},
    {{{  1047, 0,  1047 }, 0, { 5054, 5054 }, { 0, 127, 0, 0xFF }}},
    {{{     0, 0,  1480 }, 0, { 2960, 5920 }, { 0, 127, 0, 0xFF }}},
    {{{ -1047, 0,  1047 }, 0, {  866, 5054 }, { 0, 127, 0, 0xFF }}},
    {{{ -1480, 0,     0 }, 0, {    0, 2960 }, { 0, 127, 0, 0xFF }}},
    {{{ -1047, 0, -1047 }, 0, {  866,  866 }, { 0, 127, 0, 0xFF }}},
    {{{     0, 0, -1480 }, 0, { 2960,    0 }, { 0, 127, 0, 0xFF }}},
    {{{  1047, 0, -1047 }, 0, { 5054,  866 }, { 0, 127, 0, 0xFF }}},
};

// 2) Paredes exteriores de roca unificadas en R=1480 (Y=0..-1250, winding outward 0,2,1 / 0,3,2)
static const Vtx inf_sum_wall_a_vtx[16] = {
    {{{  1480,     0,     0 }, 0, {    0,    0 }, {  117, 0,   49, 0xFF }}},
    {{{  1480, -1250,     0 }, 0, {    0, 3584 }, {  117, 0,   49, 0xFF }}},
    {{{  1047, -1250,  1047 }, 0, { 3584, 3584 }, {  117, 0,   49, 0xFF }}},
    {{{  1047,     0,  1047 }, 0, { 3584,    0 }, {  117, 0,   49, 0xFF }}},

    {{{  1047,     0,  1047 }, 0, {    0,    0 }, {   49, 0,  117, 0xFF }}},
    {{{  1047, -1250,  1047 }, 0, {    0, 3584 }, {   49, 0,  117, 0xFF }}},
    {{{     0, -1250,  1480 }, 0, { 3584, 3584 }, {   49, 0,  117, 0xFF }}},
    {{{     0,     0,  1480 }, 0, { 3584,    0 }, {   49, 0,  117, 0xFF }}},

    {{{     0,     0,  1480 }, 0, {    0,    0 }, {  -49, 0,  117, 0xFF }}},
    {{{     0, -1250,  1480 }, 0, {    0, 3584 }, {  -49, 0,  117, 0xFF }}},
    {{{ -1047, -1250,  1047 }, 0, { 3584, 3584 }, {  -49, 0,  117, 0xFF }}},
    {{{ -1047,     0,  1047 }, 0, { 3584,    0 }, {  -49, 0,  117, 0xFF }}},

    {{{ -1047,     0,  1047 }, 0, {    0,    0 }, { -117, 0,   49, 0xFF }}},
    {{{ -1047, -1250,  1047 }, 0, {    0, 3584 }, { -117, 0,   49, 0xFF }}},
    {{{ -1480, -1250,     0 }, 0, { 3584, 3584 }, { -117, 0,   49, 0xFF }}},
    {{{ -1480,     0,     0 }, 0, { 3584,    0 }, { -117, 0,   49, 0xFF }}},
};

static const Vtx inf_sum_wall_b_vtx[16] = {
    {{{ -1480,     0,     0 }, 0, {    0,    0 }, { -117, 0,  -49, 0xFF }}},
    {{{ -1480, -1250,     0 }, 0, {    0, 3584 }, { -117, 0,  -49, 0xFF }}},
    {{{ -1047, -1250, -1047 }, 0, { 3584, 3584 }, { -117, 0,  -49, 0xFF }}},
    {{{ -1047,     0, -1047 }, 0, { 3584,    0 }, { -117, 0,  -49, 0xFF }}},

    {{{ -1047,     0, -1047 }, 0, {    0,    0 }, {  -49, 0, -117, 0xFF }}},
    {{{ -1047, -1250, -1047 }, 0, {    0, 3584 }, {  -49, 0, -117, 0xFF }}},
    {{{     0, -1250, -1480 }, 0, { 3584, 3584 }, {  -49, 0, -117, 0xFF }}},
    {{{     0,     0, -1480 }, 0, { 3584,    0 }, {  -49, 0, -117, 0xFF }}},

    {{{     0,     0, -1480 }, 0, {    0,    0 }, {   49, 0, -117, 0xFF }}},
    {{{     0, -1250, -1480 }, 0, {    0, 3584 }, {   49, 0, -117, 0xFF }}},
    {{{  1047, -1250, -1047 }, 0, { 3584, 3584 }, {   49, 0, -117, 0xFF }}},
    {{{  1047,     0, -1047 }, 0, { 3584,    0 }, {   49, 0, -117, 0xFF }}},

    {{{  1047,     0, -1047 }, 0, {    0,    0 }, {  117, 0,  -49, 0xFF }}},
    {{{  1047, -1250, -1047 }, 0, {    0, 3584 }, {  117, 0,  -49, 0xFF }}},
    {{{  1480, -1250,     0 }, 0, { 3584, 3584 }, {  117, 0,  -49, 0xFF }}},
    {{{  1480,     0,     0 }, 0, { 3584,    0 }, {  117, 0,  -49, 0xFF }}},
};

// 3) Aguja / Pico afilado asimetrico (TTM / CCM)
static const Vtx inf_sum_peak_vtx[15] = {
    {{{ -1120,    0,   380 }, 0, {    0, 3584 }, {  71, 36,   99, 0xFF }}},
    {{{  -260,    0,  -240 }, 0, { 3072, 3584 }, {  71, 36,   99, 0xFF }}},
    {{{  -560, 1460,  -560 }, 0, { 1536,    0 }, {  71, 36,   99, 0xFF }}},

    {{{  -260,    0,  -240 }, 0, {    0, 3584 }, {  99, 36,   72, 0xFF }}},
    {{{   380,    0, -1120 }, 0, { 3072, 3584 }, {  99, 36,   72, 0xFF }}},
    {{{  -560, 1460,  -560 }, 0, { 1536,    0 }, {  99, 36,   72, 0xFF }}},

    {{{   380,    0, -1120 }, 0, {    0, 3584 }, {  35, 63, -105, 0xFF }}},
    {{{  -460,    0, -1400 }, 0, { 3072, 3584 }, {  35, 63, -105, 0xFF }}},
    {{{  -560, 1460,  -560 }, 0, { 1536,    0 }, {  35, 63, -105, 0xFF }}},

    {{{  -460,    0, -1400 }, 0, {    0, 3584 }, { -85, 43,  -85, 0xFF }}},
    {{{ -1400,    0,  -460 }, 0, { 3072, 3584 }, { -85, 43,  -85, 0xFF }}},
    {{{  -560, 1460,  -560 }, 0, { 1536,    0 }, { -85, 43,  -85, 0xFF }}},

    {{{ -1400,    0,  -460 }, 0, {    0, 3584 }, {-105, 63,   35, 0xFF }}},
    {{{ -1120,    0,   380 }, 0, { 3072, 3584 }, {-105, 63,   35, 0xFF }}},
    {{{  -560, 1460,  -560 }, 0, { 1536,    0 }, {-105, 63,   35, 0xFF }}},
};

// 4) Crater nadable (anillo R=780..1480 exacto sobre paredes exteriores, poza Y=-420, agua Y=-55)
static const Vtx inf_sum_crater_rim_vtx[16] = {
    {{{  780, 0,    0 }, 0, { 4520, 2960 }, { 0, 127, 0, 0xFF }}},
    {{{  552, 0,  552 }, 0, { 4064, 4064 }, { 0, 127, 0, 0xFF }}},
    {{{    0, 0,  780 }, 0, { 2960, 4520 }, { 0, 127, 0, 0xFF }}},
    {{{ -552, 0,  552 }, 0, { 1856, 4064 }, { 0, 127, 0, 0xFF }}},
    {{{ -780, 0,    0 }, 0, { 1400, 2960 }, { 0, 127, 0, 0xFF }}},
    {{{ -552, 0, -552 }, 0, { 1856, 1856 }, { 0, 127, 0, 0xFF }}},
    {{{    0, 0, -780 }, 0, { 2960, 1400 }, { 0, 127, 0, 0xFF }}},
    {{{  552, 0, -552 }, 0, { 4064, 1856 }, { 0, 127, 0, 0xFF }}},

    {{{ 1480, 0,    0 }, 0, { 5920, 2960 }, { 0, 127, 0, 0xFF }}},
    {{{ 1047, 0, 1047 }, 0, { 5054, 5054 }, { 0, 127, 0, 0xFF }}},
    {{{    0, 0, 1480 }, 0, { 2960, 5920 }, { 0, 127, 0, 0xFF }}},
    {{{-1047, 0, 1047 }, 0, {  866, 5054 }, { 0, 127, 0, 0xFF }}},
    {{{-1480, 0,    0 }, 0, {    0, 2960 }, { 0, 127, 0, 0xFF }}},
    {{{-1047, 0,-1047 }, 0, {  866,  866 }, { 0, 127, 0, 0xFF }}},
    {{{    0, 0,-1480 }, 0, { 2960,    0 }, { 0, 127, 0, 0xFF }}},
    {{{ 1047, 0,-1047 }, 0, { 5054,  866 }, { 0, 127, 0, 0xFF }}},
};

// Paredes interiores del crater con normales nitidas por faceta (Y=0..-420, mirando hacia el centro)
static const Vtx inf_sum_crater_in_a_vtx[16] = {
    {{{  780,    0,    0 }, 0, {    0,    0 }, { -117, 0,  -48, 0xFF }}},
    {{{  780, -420,    0 }, 0, {    0, 1280 }, { -117, 0,  -48, 0xFF }}},
    {{{  552, -420,  552 }, 0, { 1536, 1280 }, { -117, 0,  -48, 0xFF }}},
    {{{  552,    0,  552 }, 0, { 1536,    0 }, { -117, 0,  -48, 0xFF }}},

    {{{  552,    0,  552 }, 0, {    0,    0 }, {  -48, 0, -117, 0xFF }}},
    {{{  552, -420,  552 }, 0, {    0, 1280 }, {  -48, 0, -117, 0xFF }}},
    {{{    0, -420,  780 }, 0, { 1536, 1280 }, {  -48, 0, -117, 0xFF }}},
    {{{    0,    0,  780 }, 0, { 1536,    0 }, {  -48, 0, -117, 0xFF }}},

    {{{    0,    0,  780 }, 0, {    0,    0 }, {   48, 0, -117, 0xFF }}},
    {{{    0, -420,  780 }, 0, {    0, 1280 }, {   48, 0, -117, 0xFF }}},
    {{{ -552, -420,  552 }, 0, { 1536, 1280 }, {   48, 0, -117, 0xFF }}},
    {{{ -552,    0,  552 }, 0, { 1536,    0 }, {   48, 0, -117, 0xFF }}},

    {{{ -552,    0,  552 }, 0, {    0,    0 }, {  117, 0,  -48, 0xFF }}},
    {{{ -552, -420,  552 }, 0, {    0, 1280 }, {  117, 0,  -48, 0xFF }}},
    {{{ -780, -420,    0 }, 0, { 1536, 1280 }, {  117, 0,  -48, 0xFF }}},
    {{{ -780,    0,    0 }, 0, { 1536,    0 }, {  117, 0,  -48, 0xFF }}},
};

static const Vtx inf_sum_crater_in_b_vtx[16] = {
    {{{ -780,    0,    0 }, 0, {    0,    0 }, {  117, 0,   48, 0xFF }}},
    {{{ -780, -420,    0 }, 0, {    0, 1280 }, {  117, 0,   48, 0xFF }}},
    {{{ -552, -420, -552 }, 0, { 1536, 1280 }, {  117, 0,   48, 0xFF }}},
    {{{ -552,    0, -552 }, 0, { 1536,    0 }, {  117, 0,   48, 0xFF }}},

    {{{ -552,    0, -552 }, 0, {    0,    0 }, {   48, 0,  117, 0xFF }}},
    {{{ -552, -420, -552 }, 0, {    0, 1280 }, {   48, 0,  117, 0xFF }}},
    {{{    0, -420, -780 }, 0, { 1536, 1280 }, {   48, 0,  117, 0xFF }}},
    {{{    0,    0, -780 }, 0, { 1536,    0 }, {   48, 0,  117, 0xFF }}},

    {{{    0,    0, -780 }, 0, {    0,    0 }, {  -48, 0,  117, 0xFF }}},
    {{{    0, -420, -780 }, 0, {    0, 1280 }, {  -48, 0,  117, 0xFF }}},
    {{{  552, -420, -552 }, 0, { 1536, 1280 }, {  -48, 0,  117, 0xFF }}},
    {{{  552,    0, -552 }, 0, { 1536,    0 }, {  -48, 0,  117, 0xFF }}},

    {{{  552,    0, -552 }, 0, {    0,    0 }, { -117, 0,   48, 0xFF }}},
    {{{  552, -420, -552 }, 0, {    0, 1280 }, { -117, 0,   48, 0xFF }}},
    {{{  780, -420,    0 }, 0, { 1536, 1280 }, { -117, 0,   48, 0xFF }}},
    {{{  780,    0,    0 }, 0, { 1536,    0 }, { -117, 0,   48, 0xFF }}},
};

static const Vtx inf_sum_crater_bot_vtx[9] = {
    {{{    0, -420,    0 }, 0, { 1560, 1560 }, { 0, 127, 0, 0xFF }}},
    {{{  780, -420,    0 }, 0, { 3120, 1560 }, { 0, 127, 0, 0xFF }}},
    {{{  552, -420,  552 }, 0, { 2664, 2664 }, { 0, 127, 0, 0xFF }}},
    {{{    0, -420,  780 }, 0, { 1560, 3120 }, { 0, 127, 0, 0xFF }}},
    {{{ -552, -420,  552 }, 0, {  456, 2664 }, { 0, 127, 0, 0xFF }}},
    {{{ -780, -420,    0 }, 0, {    0, 1560 }, { 0, 127, 0, 0xFF }}},
    {{{ -552, -420, -552 }, 0, {  456,  456 }, { 0, 127, 0, 0xFF }}},
    {{{    0, -420, -780 }, 0, { 1560,    0 }, { 0, 127, 0, 0xFF }}},
    {{{  552, -420, -552 }, 0, { 2664,  456 }, { 0, 127, 0, 0xFF }}},
};

static const Vtx inf_sum_crater_water_vtx[9] = {
    {{{    0, -55,    0 }, 0, { 1024, 1024 }, { 230, 248, 255, 195 }}},
    {{{  780, -55,    0 }, 0, { 2048, 1024 }, { 215, 240, 255, 190 }}},
    {{{  552, -55,  552 }, 0, { 1748, 1748 }, { 215, 240, 255, 190 }}},
    {{{    0, -55,  780 }, 0, { 1024, 2048 }, { 215, 240, 255, 190 }}},
    {{{ -552, -55,  552 }, 0, {  300, 1748 }, { 215, 240, 255, 190 }}},
    {{{ -780, -55,    0 }, 0, {    0, 1024 }, { 215, 240, 255, 190 }}},
    {{{ -552, -55, -552 }, 0, {  300,  300 }, { 215, 240, 255, 190 }}},
    {{{    0, -55, -780 }, 0, { 1024,    0 }, { 215, 240, 255, 190 }}},
    {{{  552, -55, -552 }, 0, { 1748,  300 }, { 215, 240, 255, 190 }}},
};

static Gfx inf_sum_top_dl[] = {
    gsSPVertex(inf_sum_top_vtx, 9, 0),
    gsSP2Triangles(0, 2, 1, 0, 0, 3, 2, 0),
    gsSP2Triangles(0, 4, 3, 0, 0, 5, 4, 0),
    gsSP2Triangles(0, 6, 5, 0, 0, 7, 6, 0),
    gsSP2Triangles(0, 8, 7, 0, 0, 1, 8, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_sum_walls_dl[] = {
    gsSPVertex(inf_sum_wall_a_vtx, 16, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPVertex(inf_sum_wall_b_vtx, 16, 0),
    gsSP2Triangles( 0,  2,  1, 0,  0,  3,  2, 0),
    gsSP2Triangles( 4,  6,  5, 0,  4,  7,  6, 0),
    gsSP2Triangles( 8, 10,  9, 0,  8, 11, 10, 0),
    gsSP2Triangles(12, 14, 13, 0, 12, 15, 14, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_sum_peak_dl[] = {
    gsSPVertex(inf_sum_peak_vtx, 15, 0),
    gsSP2Triangles( 0,  1,  2, 0,  3,  4,  5, 0),
    gsSP2Triangles( 6,  7,  8, 0,  9, 10, 11, 0),
    gsSP1Triangle(12, 13, 14, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_sum_crater_rim_dl[] = {
    gsSPVertex(inf_sum_crater_rim_vtx, 16, 0),
    gsSP2Triangles(0,  9,  8, 0, 0, 1,  9, 0),
    gsSP2Triangles(1, 10,  9, 0, 1, 2, 10, 0),
    gsSP2Triangles(2, 11, 10, 0, 2, 3, 11, 0),
    gsSP2Triangles(3, 12, 11, 0, 3, 4, 12, 0),
    gsSP2Triangles(4, 13, 12, 0, 4, 5, 13, 0),
    gsSP2Triangles(5, 14, 13, 0, 5, 6, 14, 0),
    gsSP2Triangles(6, 15, 14, 0, 6, 7, 15, 0),
    gsSP2Triangles(7,  8, 15, 0, 7, 0,  8, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_sum_crater_basin_dl[] = {
    gsSPVertex(inf_sum_crater_in_a_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPVertex(inf_sum_crater_in_b_vtx, 16, 0),
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPVertex(inf_sum_crater_bot_vtx, 9, 0),
    gsSP2Triangles(0, 2, 1, 0, 0, 3, 2, 0),
    gsSP2Triangles(0, 4, 3, 0, 0, 5, 4, 0),
    gsSP2Triangles(0, 6, 5, 0, 0, 7, 6, 0),
    gsSP2Triangles(0, 8, 7, 0, 0, 1, 8, 0),
    gsSPEndDisplayList(),
};

Gfx inf_summit_flat_grass_dl[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_sum_l_grass.l, 1), gsSPLight(&inf_sum_l_grass.a, 2),
    gsDPLoadTextureBlock(inf_sum_tex_grass, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_top_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_walls_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF), gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE), gsSPEndDisplayList(),
};

Gfx inf_summit_flat_stone_dl[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_sum_l_stone.l, 1), gsSPLight(&inf_sum_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_sum_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_top_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_walls_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF), gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE), gsSPEndDisplayList(),
};

Gfx inf_summit_peak_grass_dl[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_sum_l_grass.l, 1), gsSPLight(&inf_sum_l_grass.a, 2),
    gsDPLoadTextureBlock(inf_sum_tex_grass, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_top_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_walls_dl), gsSPDisplayList(inf_sum_peak_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF), gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE), gsSPEndDisplayList(),
};

Gfx inf_summit_peak_ice_dl[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_sum_l_ice.l, 1), gsSPLight(&inf_sum_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_sum_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_top_dl), gsSPDisplayList(inf_sum_walls_dl), gsSPDisplayList(inf_sum_peak_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF), gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE), gsSPEndDisplayList(),
};

Gfx inf_summit_crater_grass_dl[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_sum_l_grass.l, 1), gsSPLight(&inf_sum_l_grass.a, 2),
    gsDPLoadTextureBlock(inf_sum_tex_grass, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_crater_rim_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_walls_dl), gsSPDisplayList(inf_sum_crater_basin_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF), gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE), gsSPEndDisplayList(),
};

Gfx inf_summit_crater_sand_dl[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_sum_l_sand.l, 1), gsSPLight(&inf_sum_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_sum_tex_sand, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_crater_rim_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_walls_dl), gsSPDisplayList(inf_sum_crater_basin_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF), gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE), gsSPEndDisplayList(),
};

Gfx inf_summit_flat_ice_dl[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_sum_l_ice.l, 1), gsSPLight(&inf_sum_l_ice.a, 2),
    gsDPLoadTextureBlock(inf_sum_tex_ice, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_top_dl), gsSPDisplayList(inf_sum_walls_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF), gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE), gsSPEndDisplayList(),
};

Gfx inf_summit_flat_sand_dl[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_sum_l_sand.l, 1), gsSPLight(&inf_sum_l_sand.a, 2),
    gsDPLoadTextureBlock(inf_sum_tex_sand, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_top_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_walls_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF), gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE), gsSPEndDisplayList(),
};

Gfx inf_summit_flat_lava_dl[] = {
    gsDPPipeSync(), gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON), gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPLight(&inf_sum_l_lava.l, 1), gsSPLight(&inf_sum_l_lava.a, 2),
    gsDPLoadTextureBlock(inf_sum_tex_lava, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_top_dl),
    gsDPPipeSync(),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPDisplayList(inf_sum_walls_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF), gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE), gsSPEndDisplayList(),
};

Gfx inf_summit_crater_water_dl[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGBA, G_CC_MODULATERGBA),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPClearGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsDPLoadTextureBlock(inf_sum_tex_water, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_sum_crater_water_vtx, 9, 0),
    gsSP2Triangles(0, 2, 1, 0, 0, 3, 2, 0),
    gsSP2Triangles(0, 4, 3, 0, 0, 5, 4, 0),
    gsSP2Triangles(0, 6, 5, 0, 0, 7, 6, 0),
    gsSP2Triangles(0, 8, 7, 0, 0, 1, 8, 0),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPSetGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPEndDisplayList(),
};