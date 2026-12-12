#include <ultra64.h>
#include "sm64.h"
#include "behavior_data.h"
#include "model_ids.h"
#include "seq_ids.h"
#include "dialog_ids.h"
#include "segment_symbols.h"
#include "level_commands.h"
#include "game/level_update.h"
#include "levels/scripts.h"
#include "make_const_nonconst.h"
#include "levels/inf_arena/header.h"

const LevelScript level_inf_arena_entry[] = {
    INIT_LEVEL(),
    LOAD_MIO0(0x07, _inf_arena_segment_7SegmentRomStart, _inf_arena_segment_7SegmentRomEnd),
    LOAD_MIO0_TEXTURE(0x09, _grass_mio0SegmentRomStart, _grass_mio0SegmentRomEnd),
    LOAD_MIO0(0x0a, _water_skybox_mio0SegmentRomStart, _water_skybox_mio0SegmentRomEnd),
    LOAD_MIO0(0x08, _common0_mio0SegmentRomStart, _common0_mio0SegmentRomEnd),
    LOAD_RAW(0x0F, _common0_geoSegmentRomStart, _common0_geoSegmentRomEnd),
    ALLOC_LEVEL_POOL(),
    MARIO(MODEL_MARIO, 0x00000001, bhvMario),
    JUMP_LINK(script_func_global_1),
    AREA(1, inf_arena_area_1),
        WARP_NODE(0x0A, LEVEL_BOB, 0x01, 0x0A, WARP_NO_CHECKPOINT),
        WARP_NODE(0xF0, LEVEL_BOB, 0x01, 0x0A, WARP_NO_CHECKPOINT),
        WARP_NODE(0xF1, LEVEL_BOB, 0x01, 0x0A, WARP_NO_CHECKPOINT),
        MARIO_POS(0x01, 0, 0, 120, 0),
        OBJECT(MODEL_NONE, 0, 120, 0, 0, 0, 0, 0x000A0000, bhvSpinAirborneWarp),
        TERRAIN(inf_arena_area_1_collision),
        MACRO_OBJECTS(inf_arena_area_1_macro_objs),
        SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_GRASS),
        TERRAIN_TYPE(TERRAIN_GRASS),
    END_AREA(),
    FREE_LEVEL_POOL(),
    MARIO_POS(1, 0, 0, 120, 0),
    CALL(0, lvl_init_or_update),
    CALL_LOOP(1, lvl_init_or_update),
    CLEAR_LEVEL(),
    SLEEP_BEFORE_EXIT(1),
    EXIT(),
};