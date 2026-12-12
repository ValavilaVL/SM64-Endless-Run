const GeoLayout inf_ramp_geo[] = {
    GEO_CULLING_RADIUS(8192),
    GEO_OPEN_NODE(),
        GEO_SWITCH_CASE(5, geo_switch_anim_state),
        GEO_OPEN_NODE(),
            GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_ramp_mesh_wood),
            GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_ramp_mesh_stone),
            GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_ramp_mesh_ice),
            GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_ramp_mesh_sand),
            GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_ramp_mesh_lava),
        GEO_CLOSE_NODE(),
    GEO_CLOSE_NODE(),
    GEO_END(),
};