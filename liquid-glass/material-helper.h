#ifndef ISOLA_MATERIAL_HELPER_H
#define ISOLA_MATERIAL_HELPER_H

// Between the protocol's objects (material-helper.c, a library of its own that stays loaded for good)
// and the plugin, which can be unloaded: Crystal.cpp. Plain C on both sides.

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

struct wl_display;
struct wl_resource;

#define ISOLA_MATERIAL_HELPER_ABI 1u

struct isola_material_look {
    double   strength, thinness;
    uint32_t light, text;
};

struct isola_material_helper_api {
    uint32_t abi;
    // The global appears. 0: it does
    int (*start)(struct wl_display* display);
    // It goes, and all objects there are do nothing from now on
    void (*stop)(void);
    // Called for a surface that gets an object, and once when either is gone. NULL before the plugin goes
    void (*listen)(void (*created)(struct wl_resource* surface), void (*gone)(struct wl_resource* surface));
    // What was set for a surface, 0: it has no object
    int (*look)(struct wl_resource* surface, struct isola_material_look* out);
    // Told to everyone, when it is another answer than before
    void (*drawn)(int yes);
    void (*each)(void (*call)(struct wl_resource* surface));
};

extern const struct isola_material_helper_api isola_material_helper_v1;

#ifdef __cplusplus
}
#endif

#endif
