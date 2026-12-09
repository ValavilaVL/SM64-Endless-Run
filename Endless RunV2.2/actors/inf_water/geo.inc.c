const GeoLayout inf_water_geo[] = {
    GEO_CULLING_RADIUS(32767),
    GEO_OPEN_NODE(),
        GEO_SWITCH_CASE(4, geo_switch_anim_state),
        GEO_OPEN_NODE(),
            GEO_DISPLAY_LIST(LAYER_TRANSPARENT, inf_water_mesh_coastal),
            GEO_DISPLAY_LIST(LAYER_TRANSPARENT, inf_water_mesh_deep),
            GEO_DISPLAY_LIST(LAYER_TRANSPARENT, inf_water_mesh_ice),
            GEO_DISPLAY_LIST(LAYER_TRANSPARENT, inf_water_mesh_murky),
        GEO_CLOSE_NODE(),
    GEO_CLOSE_NODE(),
    GEO_END(),
};