const GeoLayout inf_hill_geo[] = {
    GEO_CULLING_RADIUS(8192),
    GEO_OPEN_NODE(),
        GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_hill_mesh),
    GEO_CLOSE_NODE(),
    GEO_END(),
};