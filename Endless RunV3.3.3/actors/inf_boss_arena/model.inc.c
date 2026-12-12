// Arena monumental texturizada (R=1350 central, foso R=1350..1860, parapeto R=1860..2040)

static const u8 inf_boss_tex_stone[128] = {
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x8C,0x65, 0x73,0x9F, 0x52,0x97,
    0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x73,0x9F, 0x8C,0x65, 0x52,0x97,
    0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97, 0x52,0x97,
    0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65, 0x8C,0x65, 0x52,0x97, 0xAD,0x6D, 0x8C,0x65,
    0x8C,0x65, 0x52,0x97, 0x8C,0x65, 0xAD,0x6D, 0x73,0x9F, 0x52,0x97, 0x8C,0x65, 0x73,0x9F,
    0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65, 0x73,0x9F, 0x52,0x97, 0x73,0x9F, 0x8C,0x65,
};

static const u8 inf_boss_tex_lava[128] = {
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF,
    0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B,
    0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B,
    0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0xFF,0x11, 0xFB,0x47,
    0xFF,0x11, 0xFB,0x47, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0xFB,0x47, 0x49,0xCF,
    0x49,0xCF, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B, 0x31,0x4B, 0x31,0x4B, 0x49,0xCF, 0x31,0x4B,
};

static const u8 inf_boss_tex_sand[128] = {
    0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD,
    0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7,
    0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7, 0xDD,0xDD,
    0xF6,0xE7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xF6,0xE7,
    0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7, 0xDD,0xDD, 0xC4,0xD7, 0xDD,0xDD, 0xF6,0xE7,
};

static const u8 inf_boss_tex_water[128] = {
    0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF, 0x76,0xBF,
    0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB,
    0x3C,0xFB, 0xEF,0xFF, 0x76,0xBF, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73,
    0x76,0xBF, 0x76,0xBF, 0x3C,0xFB, 0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF, 0x76,0xBF, 0x3C,0xFB,
    0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73,
    0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB,
    0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF,
    0x76,0xBF, 0x3C,0xFB, 0x23,0x73, 0x3C,0xFB, 0x76,0xBF, 0x3C,0xFB, 0x76,0xBF, 0xEF,0xFF,
};

static const Lights1 inf_boss_l_stone = gdSPDefLights1(100, 102, 110, 232, 230, 226, 45, 95, 55);
static const Lights1 inf_boss_l_lava  = gdSPDefLights1(180,  96,  64, 255, 220, 165, 45, 95, 55);
static const Lights1 inf_boss_l_basin = gdSPDefLights1( 72,  98, 118, 165, 198, 222, 45, 95, 55);

static const Vtx inf_boss_deck_top_vtx[9] = {
    {{{     0, 0,     0 }, 0, { 2700, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{     0, 0,  1350 }, 0, { 2700, 5400 }, { 0, 127, 0, 0xFF }}},
    {{{   955, 0,   955 }, 0, { 4610, 4610 }, { 0, 127, 0, 0xFF }}},
    {{{  1350, 0,     0 }, 0, { 5400, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{   955, 0,  -955 }, 0, { 4610,  790 }, { 0, 127, 0, 0xFF }}},
    {{{     0, 0, -1350 }, 0, { 2700,    0 }, { 0, 127, 0, 0xFF }}},
    {{{  -955, 0,  -955 }, 0, {  790,  790 }, { 0, 127, 0, 0xFF }}},
    {{{ -1350, 0,     0 }, 0, {    0, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{  -955, 0,   955 }, 0, {  790, 4610 }, { 0, 127, 0, 0xFF }}},
};

static const Vtx inf_boss_side_a_vtx[16] = {
    {{{     0,    0,  1350 }, 0, {    0,    0 }, {  48, 0,  117, 0xFF }}},
    {{{     0, -520,  1350 }, 0, {    0, 1536 }, {  48, 0,  117, 0xFF }}},
    {{{   955, -520,   955 }, 0, { 3584, 1536 }, {  48, 0,  117, 0xFF }}},
    {{{   955,    0,   955 }, 0, { 3584,    0 }, {  48, 0,  117, 0xFF }}},

    {{{   955,    0,   955 }, 0, {    0,    0 }, { 117, 0,   48, 0xFF }}},
    {{{   955, -520,   955 }, 0, {    0, 1536 }, { 117, 0,   48, 0xFF }}},
    {{{  1350, -520,     0 }, 0, { 3584, 1536 }, { 117, 0,   48, 0xFF }}},
    {{{  1350,    0,     0 }, 0, { 3584,    0 }, { 117, 0,   48, 0xFF }}},

    {{{  1350,    0,     0 }, 0, {    0,    0 }, { 117, 0,  -48, 0xFF }}},
    {{{  1350, -520,     0 }, 0, {    0, 1536 }, { 117, 0,  -48, 0xFF }}},
    {{{   955, -520,  -955 }, 0, { 3584, 1536 }, { 117, 0,  -48, 0xFF }}},
    {{{   955,    0,  -955 }, 0, { 3584,    0 }, { 117, 0,  -48, 0xFF }}},

    {{{   955,    0,  -955 }, 0, {    0,    0 }, {  48, 0, -117, 0xFF }}},
    {{{   955, -520,  -955 }, 0, {    0, 1536 }, {  48, 0, -117, 0xFF }}},
    {{{     0, -520, -1350 }, 0, { 3584, 1536 }, {  48, 0, -117, 0xFF }}},
    {{{     0,    0, -1350 }, 0, { 3584,    0 }, {  48, 0, -117, 0xFF }}},
};

static const Vtx inf_boss_side_b_vtx[16] = {
    {{{     0,    0, -1350 }, 0, {    0,    0 }, {  -48, 0, -117, 0xFF }}},
    {{{     0, -520, -1350 }, 0, {    0, 1536 }, {  -48, 0, -117, 0xFF }}},
    {{{  -955, -520,  -955 }, 0, { 3584, 1536 }, {  -48, 0, -117, 0xFF }}},
    {{{  -955,    0,  -955 }, 0, { 3584,    0 }, {  -48, 0, -117, 0xFF }}},

    {{{  -955,    0,  -955 }, 0, {    0,    0 }, { -117, 0,  -48, 0xFF }}},
    {{{  -955, -520,  -955 }, 0, {    0, 1536 }, { -117, 0,  -48, 0xFF }}},
    {{{ -1350, -520,     0 }, 0, { 3584, 1536 }, { -117, 0,  -48, 0xFF }}},
    {{{ -1350,    0,     0 }, 0, { 3584,    0 }, { -117, 0,  -48, 0xFF }}},

    {{{ -1350,    0,     0 }, 0, {    0,    0 }, { -117, 0,   48, 0xFF }}},
    {{{ -1350, -520,     0 }, 0, {    0, 1536 }, { -117, 0,   48, 0xFF }}},
    {{{  -955, -520,   955 }, 0, { 3584, 1536 }, { -117, 0,   48, 0xFF }}},
    {{{  -955,    0,   955 }, 0, { 3584,    0 }, { -117, 0,   48, 0xFF }}},

    {{{  -955,    0,   955 }, 0, {    0,    0 }, {  -48, 0,  117, 0xFF }}},
    {{{  -955, -520,   955 }, 0, {    0, 1536 }, {  -48, 0,  117, 0xFF }}},
    {{{     0, -520,  1350 }, 0, { 3584, 1536 }, {  -48, 0,  117, 0xFF }}},
    {{{     0,    0,  1350 }, 0, { 3584,    0 }, {  -48, 0,  117, 0xFF }}},
};

static const Vtx inf_boss_moat_floor_vtx[16] = {
    {{{     0, -110,  1350 }, 0, { 2700, 5400 }, { 0, 127, 0, 0xFF }}},
    {{{   955, -110,   955 }, 0, { 4610, 4610 }, { 0, 127, 0, 0xFF }}},
    {{{  1350, -110,     0 }, 0, { 5400, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{   955, -110,  -955 }, 0, { 4610,  790 }, { 0, 127, 0, 0xFF }}},
    {{{     0, -110, -1350 }, 0, { 2700,    0 }, { 0, 127, 0, 0xFF }}},
    {{{  -955, -110,  -955 }, 0, {  790,  790 }, { 0, 127, 0, 0xFF }}},
    {{{ -1350, -110,     0 }, 0, {    0, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{  -955, -110,   955 }, 0, {  790, 4610 }, { 0, 127, 0, 0xFF }}},
    {{{     0, -110,  1860 }, 0, { 2700, 6420 }, { 0, 127, 0, 0xFF }}},
    {{{  1315, -110,  1315 }, 0, { 5330, 5330 }, { 0, 127, 0, 0xFF }}},
    {{{  1860, -110,     0 }, 0, { 6420, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{  1315, -110, -1315 }, 0, { 5330,   70 }, { 0, 127, 0, 0xFF }}},
    {{{     0, -110, -1860 }, 0, { 2700,-1020 }, { 0, 127, 0, 0xFF }}},
    {{{ -1315, -110, -1315 }, 0, {   70,   70 }, { 0, 127, 0, 0xFF }}},
    {{{ -1860, -110,     0 }, 0, {-1020, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{ -1315, -110,  1315 }, 0, {   70, 5330 }, { 0, 127, 0, 0xFF }}},
};

static const Vtx inf_boss_moat_water_vtx[16] = {
    {{{     0, -48,  1350 }, 0, { 1350, 2700 }, { 225, 244, 255, 190 }}},
    {{{   955, -48,   955 }, 0, { 2305, 2305 }, { 225, 244, 255, 190 }}},
    {{{  1350, -48,     0 }, 0, { 2700, 1350 }, { 225, 244, 255, 190 }}},
    {{{   955, -48,  -955 }, 0, { 2305,  395 }, { 225, 244, 255, 190 }}},
    {{{     0, -48, -1350 }, 0, { 1350,    0 }, { 225, 244, 255, 190 }}},
    {{{  -955, -48,  -955 }, 0, {  395,  395 }, { 225, 244, 255, 190 }}},
    {{{ -1350, -48,     0 }, 0, {    0, 1350 }, { 225, 244, 255, 190 }}},
    {{{  -955, -48,   955 }, 0, {  395, 2305 }, { 225, 244, 255, 190 }}},
    {{{     0, -48,  1860 }, 0, { 1350, 3210 }, { 210, 238, 255, 190 }}},
    {{{  1315, -48,  1315 }, 0, { 2665, 2665 }, { 210, 238, 255, 190 }}},
    {{{  1860, -48,     0 }, 0, { 3210, 1350 }, { 210, 238, 255, 190 }}},
    {{{  1315, -48, -1315 }, 0, { 2665,   35 }, { 210, 238, 255, 190 }}},
    {{{     0, -48, -1860 }, 0, { 1350, -510 }, { 210, 238, 255, 190 }}},
    {{{ -1315, -48, -1315 }, 0, {   35,   35 }, { 210, 238, 255, 190 }}},
    {{{ -1860, -48,     0 }, 0, { -510, 1350 }, { 210, 238, 255, 190 }}},
    {{{ -1315, -48,  1315 }, 0, {   35, 2665 }, { 210, 238, 255, 190 }}},
};

static const Vtx inf_boss_rim_top_vtx[16] = {
    {{{     0, 42,  1860 }, 0, { 2700, 6420 }, { 0, 127, 0, 0xFF }}},
    {{{  1315, 42,  1315 }, 0, { 5330, 5330 }, { 0, 127, 0, 0xFF }}},
    {{{  1860, 42,     0 }, 0, { 6420, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{  1315, 42, -1315 }, 0, { 5330,   70 }, { 0, 127, 0, 0xFF }}},
    {{{     0, 42, -1860 }, 0, { 2700,-1020 }, { 0, 127, 0, 0xFF }}},
    {{{ -1315, 42, -1315 }, 0, {   70,   70 }, { 0, 127, 0, 0xFF }}},
    {{{ -1860, 42,     0 }, 0, {-1020, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{ -1315, 42,  1315 }, 0, {   70, 5330 }, { 0, 127, 0, 0xFF }}},
    {{{     0, 42,  2040 }, 0, { 2700, 6780 }, { 0, 127, 0, 0xFF }}},
    {{{  1442, 42,  1442 }, 0, { 5584, 5584 }, { 0, 127, 0, 0xFF }}},
    {{{  2040, 42,     0 }, 0, { 6780, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{  1442, 42, -1442 }, 0, { 5584, -184 }, { 0, 127, 0, 0xFF }}},
    {{{     0, 42, -2040 }, 0, { 2700,-1380 }, { 0, 127, 0, 0xFF }}},
    {{{ -1442, 42, -1442 }, 0, { -184, -184 }, { 0, 127, 0, 0xFF }}},
    {{{ -2040, 42,     0 }, 0, {-1380, 2700 }, { 0, 127, 0, 0xFF }}},
    {{{ -1442, 42,  1442 }, 0, { -184, 5584 }, { 0, 127, 0, 0xFF }}},
};

static const Vtx inf_boss_rim_wall_a_vtx[16] = {
    {{{  1315,   42,  1315 }, 0, {    0,    0 }, {  -48, 0, -117, 0xFF }}},
    {{{  1315, -140,  1315 }, 0, {    0,  768 }, {  -48, 0, -117, 0xFF }}},
    {{{     0, -140,  1860 }, 0, { 4096,  768 }, {  -48, 0, -117, 0xFF }}},
    {{{     0,   42,  1860 }, 0, { 4096,    0 }, {  -48, 0, -117, 0xFF }}},

    {{{  1860,   42,     0 }, 0, {    0,    0 }, { -117, 0,  -48, 0xFF }}},
    {{{  1860, -140,     0 }, 0, {    0,  768 }, { -117, 0,  -48, 0xFF }}},
    {{{  1315, -140,  1315 }, 0, { 4096,  768 }, { -117, 0,  -48, 0xFF }}},
    {{{  1315,   42,  1315 }, 0, { 4096,    0 }, { -117, 0,  -48, 0xFF }}},

    {{{  1315,   42, -1315 }, 0, {    0,    0 }, { -117, 0,   48, 0xFF }}},
    {{{  1315, -140, -1315 }, 0, {    0,  768 }, { -117, 0,   48, 0xFF }}},
    {{{  1860, -140,     0 }, 0, { 4096,  768 }, { -117, 0,   48, 0xFF }}},
    {{{  1860,   42,     0 }, 0, { 4096,    0 }, { -117, 0,   48, 0xFF }}},

    {{{     0,   42, -1860 }, 0, {    0,    0 }, {  -48, 0,  117, 0xFF }}},
    {{{     0, -140, -1860 }, 0, {    0,  768 }, {  -48, 0,  117, 0xFF }}},
    {{{  1315, -140, -1315 }, 0, { 4096,  768 }, {  -48, 0,  117, 0xFF }}},
    {{{  1315,   42, -1315 }, 0, { 4096,    0 }, {  -48, 0,  117, 0xFF }}},
};

static const Vtx inf_boss_rim_wall_b_vtx[16] = {
    {{{ -1315,   42, -1315 }, 0, {    0,    0 }, {   48, 0,  117, 0xFF }}},
    {{{ -1315, -140, -1315 }, 0, {    0,  768 }, {   48, 0,  117, 0xFF }}},
    {{{     0, -140, -1860 }, 0, { 4096,  768 }, {   48, 0,  117, 0xFF }}},
    {{{     0,   42, -1860 }, 0, { 4096,    0 }, {   48, 0,  117, 0xFF }}},

    {{{ -1860,   42,     0 }, 0, {    0,    0 }, {  117, 0,   48, 0xFF }}},
    {{{ -1860, -140,     0 }, 0, {    0,  768 }, {  117, 0,   48, 0xFF }}},
    {{{ -1315, -140, -1315 }, 0, { 4096,  768 }, {  117, 0,   48, 0xFF }}},
    {{{ -1315,   42, -1315 }, 0, { 4096,    0 }, {  117, 0,   48, 0xFF }}},

    {{{ -1315,   42,  1315 }, 0, {    0,    0 }, {  117, 0,  -48, 0xFF }}},
    {{{ -1315, -140,  1315 }, 0, {    0,  768 }, {  117, 0,  -48, 0xFF }}},
    {{{ -1860, -140,     0 }, 0, { 4096,  768 }, {  117, 0,  -48, 0xFF }}},
    {{{ -1860,   42,     0 }, 0, { 4096,    0 }, {  117, 0,  -48, 0xFF }}},

    {{{     0,   42,  1860 }, 0, {    0,    0 }, {   48, 0, -117, 0xFF }}},
    {{{     0, -140,  1860 }, 0, {    0,  768 }, {   48, 0, -117, 0xFF }}},
    {{{ -1315, -140,  1315 }, 0, { 4096,  768 }, {   48, 0, -117, 0xFF }}},
    {{{ -1315,   42,  1315 }, 0, { 4096,    0 }, {   48, 0, -117, 0xFF }}},
};

static Gfx inf_boss_ring_tris_dl[] = {
    gsSP2Triangles(0,  8,  9, 0, 0,  9, 1, 0),
    gsSP2Triangles(1,  9, 10, 0, 1, 10, 2, 0),
    gsSP2Triangles(2, 10, 11, 0, 2, 11, 3, 0),
    gsSP2Triangles(3, 11, 12, 0, 3, 12, 4, 0),
    gsSP2Triangles(4, 12, 13, 0, 4, 13, 5, 0),
    gsSP2Triangles(5, 13, 14, 0, 5, 14, 6, 0),
    gsSP2Triangles(6, 14, 15, 0, 6, 15, 7, 0),
    gsSP2Triangles(7, 15,  8, 0, 7,  8, 0, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_boss_quads_dl[] = {
    gsSP2Triangles( 0,  1,  2, 0,  0,  2,  3, 0),
    gsSP2Triangles( 4,  5,  6, 0,  4,  6,  7, 0),
    gsSP2Triangles( 8,  9, 10, 0,  8, 10, 11, 0),
    gsSP2Triangles(12, 13, 14, 0, 12, 14, 15, 0),
    gsSPEndDisplayList(),
};

static Gfx inf_boss_core_dl[] = {
    gsSPLight(&inf_boss_l_stone.l, 1),
    gsSPLight(&inf_boss_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_boss_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_boss_deck_top_vtx, 9, 0),
    gsSP2Triangles(0, 1, 2, 0, 0, 2, 3, 0),
    gsSP2Triangles(0, 3, 4, 0, 0, 4, 5, 0),
    gsSP2Triangles(0, 5, 6, 0, 0, 6, 7, 0),
    gsSP2Triangles(0, 7, 8, 0, 0, 8, 1, 0),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_boss_side_a_vtx, 16, 0),
    gsSPDisplayList(inf_boss_quads_dl),
    gsSPVertex(inf_boss_side_b_vtx, 16, 0),
    gsSPDisplayList(inf_boss_quads_dl),
    gsSPEndDisplayList(),
};

static Gfx inf_boss_rim_dl[] = {
    gsSPLight(&inf_boss_l_stone.l, 1),
    gsSPLight(&inf_boss_l_stone.a, 2),
    gsDPLoadTextureBlock(inf_boss_tex_stone, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_boss_rim_top_vtx, 16, 0),
    gsSPDisplayList(inf_boss_ring_tris_dl),
    gsDPLoadTextureBlock(grass_09003000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_boss_rim_wall_a_vtx, 16, 0),
    gsSPDisplayList(inf_boss_quads_dl),
    gsSPVertex(inf_boss_rim_wall_b_vtx, 16, 0),
    gsSPDisplayList(inf_boss_quads_dl),
    gsSPEndDisplayList(),
};

Gfx inf_boss_arena_stone_dl[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPDisplayList(inf_boss_core_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

Gfx inf_boss_arena_lava_dl[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPDisplayList(inf_boss_core_dl),
    gsSPDisplayList(inf_boss_rim_dl),
    gsSPLight(&inf_boss_l_lava.l, 1),
    gsSPLight(&inf_boss_l_lava.a, 2),
    gsDPLoadTextureBlock(inf_boss_tex_lava, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_boss_moat_floor_vtx, 16, 0),
    gsSPDisplayList(inf_boss_ring_tris_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

Gfx inf_boss_arena_basin_dl[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGB, G_CC_MODULATERGB),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPSetGeometryMode(G_SHADE | G_LIGHTING | G_CULL_BACK),
    gsSPDisplayList(inf_boss_core_dl),
    gsSPDisplayList(inf_boss_rim_dl),
    gsSPLight(&inf_boss_l_basin.l, 1),
    gsSPLight(&inf_boss_l_basin.a, 2),
    gsDPLoadTextureBlock(inf_boss_tex_sand, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_boss_moat_floor_vtx, 16, 0),
    gsSPDisplayList(inf_boss_ring_tris_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPEndDisplayList(),
};

Gfx inf_boss_arena_water_dl[] = {
    gsDPPipeSync(),
    gsDPSetCombineMode(G_CC_MODULATERGBA, G_CC_MODULATERGBA),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_ON),
    gsSPClearGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsDPLoadTextureBlock(inf_boss_tex_water, G_IM_FMT_RGBA, G_IM_SIZ_16b, 8, 8, 0,
        G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 3, 3, G_TX_NOLOD, G_TX_NOLOD),
    gsSPVertex(inf_boss_moat_water_vtx, 16, 0),
    gsSPDisplayList(inf_boss_ring_tris_dl),
    gsSPTexture(0xFFFF, 0xFFFF, 0, G_TX_RENDERTILE, G_OFF),
    gsDPSetCombineMode(G_CC_SHADE, G_CC_SHADE),
    gsSPSetGeometryMode(G_LIGHTING | G_CULL_BACK),
    gsSPEndDisplayList(),
};