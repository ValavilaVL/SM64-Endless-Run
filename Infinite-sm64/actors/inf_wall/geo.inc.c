const GeoLayout inf_wall_geo[] = {
    GEO_CULLING_RADIUS(4096),
    GEO_OPEN_NODE(),
        GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_wall_mesh),
    GEO_CLOSE_NODE(),
    GEO_END(),
};