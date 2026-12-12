const GeoLayout inf_waterfall_geo[] = {
    GEO_NODE_START(),
    GEO_OPEN_NODE(),
        GEO_CULLING_RADIUS(14000),
        GEO_SWITCH_CASE(4, geo_switch_anim_state),
        GEO_OPEN_NODE(),
            GEO_DISPLAY_LIST(LAYER_TRANSPARENT, inf_waterfall_f0_dl),
            GEO_DISPLAY_LIST(LAYER_TRANSPARENT, inf_waterfall_f1_dl),
            GEO_DISPLAY_LIST(LAYER_TRANSPARENT, inf_waterfall_f2_dl),
            GEO_DISPLAY_LIST(LAYER_TRANSPARENT, inf_waterfall_f3_dl),
        GEO_CLOSE_NODE(),
    GEO_CLOSE_NODE(),
    GEO_END(),
};