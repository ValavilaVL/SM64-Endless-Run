const GeoLayout inf_spin_geo[] = {
    GEO_CULLING_RADIUS(4096),
    GEO_OPEN_NODE(),
        GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_spin_mesh),
    GEO_CLOSE_NODE(),
    GEO_END(),
};