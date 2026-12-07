const GeoLayout inf_octa_geo[] = {
    GEO_CULLING_RADIUS(8192),
    GEO_OPEN_NODE(),
        GEO_DISPLAY_LIST(LAYER_OPAQUE, inf_octa_mesh),
    GEO_CLOSE_NODE(),
    GEO_END(),
};