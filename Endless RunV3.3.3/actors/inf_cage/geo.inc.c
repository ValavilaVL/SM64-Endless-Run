const GeoLayout inf_cage_geo[] = {
    GEO_NODE_START(),
    GEO_OPEN_NODE(),
        GEO_CULLING_RADIUS(8192),
        GEO_SWITCH_CASE(2, geo_switch_anim_state),
        GEO_OPEN_NODE(),
            GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_cage_bars_dl),
            GEO_DISPLAY_LIST(LAYER_TRANSPARENT, inf_cage_glass_dl),
        GEO_CLOSE_NODE(),
    GEO_CLOSE_NODE(),
    GEO_END(),
};