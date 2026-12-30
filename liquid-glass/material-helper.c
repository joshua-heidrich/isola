// The objects of isola_material_v1. A library of its own which is never unloaded: a client may be in
// the middle of a request when the plugin goes, and must then meet an object that does nothing and
// not a hole. It needs libwayland-server and nothing else.

#include "isola-material-v1-server-protocol.h"
#include "material-helper.h"

#include <stdlib.h>
#include <wayland-server.h>

struct manager {
    struct wl_resource* resource;
    int                 dead;
    struct wl_list      link;
};

struct material {
    struct wl_resource*        resource;
    struct wl_resource*        surface; // NULL: it is gone, or this does nothing any more
    struct wl_listener         surface_gone;
    struct isola_material_look look;
    struct wl_list             link;
};

static struct wl_list    managers, materials;
static struct wl_global *global, *retired;
static int               answer = -1;
static void (*on_created)(struct wl_resource*);
static void (*on_gone)(struct wl_resource*);

static void prepare(void) {
    if (!managers.next) {
        wl_list_init(&managers);
        wl_list_init(&materials);
    }
}

static struct material* find(struct wl_resource* surface) {
    struct material* m;
    wl_list_for_each(m, &materials, link) if (surface && m->surface == surface) return m;
    return NULL;
}

static void let_go(struct material* m, int tell) {
    struct wl_resource* surface = m->surface;
    if (!surface)
        return;
    wl_list_remove(&m->surface_gone.link);
    m->surface = NULL;
    if (tell && on_gone)
        on_gone(surface);
}

static void surface_gone(struct wl_listener* listener, void* data) {
    (void)data;
    struct material* m = wl_container_of(listener, m, surface_gone);
    let_go(m, 1);
}

static void material_free(struct wl_resource* resource) {
    struct material* m = wl_resource_get_user_data(resource);
    let_go(m, 1);
    wl_list_remove(&m->link);
    free(m);
}

static void destroy(struct wl_client* client, struct wl_resource* resource) {
    (void)client;
    wl_resource_destroy(resource);
}

static double within(double v, double most) {
    return v > 0.0 ? (v < most ? v : most) : 0.0;
}

static void set_look(struct wl_client* client, struct wl_resource* resource, wl_fixed_t strength, wl_fixed_t thinness, uint32_t scheme, uint32_t text) {
    (void)client;
    struct material* m = wl_resource_get_user_data(resource);
    m->look = (struct isola_material_look){within(wl_fixed_to_double(strength), 2.0), within(wl_fixed_to_double(thinness), 1.0), scheme == 1, text & 0xffffff};
}

static const struct isola_material_v1_interface material_impl = {.destroy = destroy, .set_look = set_look};

static void get_material(struct wl_client* client, struct wl_resource* resource, uint32_t id, struct wl_resource* surface) {
    struct manager* manager = wl_resource_get_user_data(resource);
    if (!manager->dead && find(surface)) {
        wl_resource_post_error(resource, ISOLA_MATERIAL_MANAGER_V1_ERROR_EXISTS, "the surface has a material already");
        return;
    }
    struct wl_resource* made = wl_resource_create(client, &isola_material_v1_interface, wl_resource_get_version(resource), id);
    struct material*    m    = made ? calloc(1, sizeof(*m)) : NULL;
    if (!m) {
        if (made)
            wl_resource_destroy(made);
        wl_client_post_no_memory(client);
        return;
    }
    m->resource = made;
    m->look     = (struct isola_material_look){1.0, 1.0, 0, 0xf1f3f0};
    wl_list_insert(&materials, &m->link);
    wl_resource_set_implementation(made, &material_impl, m, material_free);
    if (!manager->dead) {
        m->surface             = surface;
        m->surface_gone.notify = surface_gone;
        wl_resource_add_destroy_listener(surface, &m->surface_gone);
        if (on_created)
            on_created(surface);
    }
    isola_material_v1_send_drawn(made, !manager->dead && answer == 1);
}

static const struct isola_material_manager_v1_interface manager_impl = {.destroy = destroy, .get_material = get_material};

static void manager_free(struct wl_resource* resource) {
    struct manager* m = wl_resource_get_user_data(resource);
    wl_list_remove(&m->link);
    free(m);
}

static void bind(struct wl_client* client, void* data, uint32_t version, uint32_t id) {
    (void)data;
    struct wl_resource* resource = wl_resource_create(client, &isola_material_manager_v1_interface, (int)version, id);
    struct manager*     m        = resource ? calloc(1, sizeof(*m)) : NULL;
    if (!m) {
        if (resource)
            wl_resource_destroy(resource);
        wl_client_post_no_memory(client);
        return;
    }
    m->resource = resource;
    m->dead     = !global; // (on its way while the plugin went)
    wl_list_insert(&managers, &m->link);
    wl_resource_set_implementation(resource, &manager_impl, m, manager_free);
}

static int start(struct wl_display* display) {
    prepare();
    if (global)
        return 0;
    // (whoever wanted to bind to the last one has long done so)
    if (retired)
        wl_global_destroy(retired);
    retired = NULL;
    answer  = -1;
    global  = wl_global_create(display, &isola_material_manager_v1_interface, 1, NULL, bind);
    return global ? 0 : -1;
}

static void drawn(int yes) {
    prepare();
    if (yes == answer)
        return;
    answer = yes;
    struct material* m;
    wl_list_for_each(m, &materials, link) if (m->surface) isola_material_v1_send_drawn(m->resource, (uint32_t)yes);
}

static void stop(void) {
    prepare();
    if (!global)
        return;
    drawn(0);
    struct manager* manager;
    wl_list_for_each(manager, &managers, link) {
        if (manager->dead)
            continue;
        manager->dead = 1;
        isola_material_manager_v1_send_finished(manager->resource);
    }
    struct material* m;
    wl_list_for_each(m, &materials, link) let_go(m, 0);
    wl_global_remove(global);
    retired = global;
    global  = NULL;
}

static void listen(void (*created)(struct wl_resource*), void (*gone)(struct wl_resource*)) {
    on_created = created;
    on_gone    = gone;
}

static int look(struct wl_resource* surface, struct isola_material_look* out) {
    prepare();
    struct material* m = find(surface);
    if (m)
        *out = m->look;
    return m != NULL;
}

static void each(void (*call)(struct wl_resource*)) {
    prepare();
    struct material* m;
    wl_list_for_each(m, &materials, link) if (m->surface) call(m->surface);
}

const struct isola_material_helper_api isola_material_helper_v1 = {ISOLA_MATERIAL_HELPER_ABI, start, stop, listen, look, drawn, each};
