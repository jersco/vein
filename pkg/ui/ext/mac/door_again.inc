// A file of assets/ that a door holds (`ui.Kept.asset`) was changed while the app runs under `vein dev`: the painter reads
// it again under the number it has. Included by bands.inc, after metal_door.inc.

// Puts `data` in the place of every buffer that was read from `name`. Whether there was one.
bool ui_metal_door_again(UiMetal *m, const char *name, const uint8_t *data, uint64_t len) {
    if (!m || !m->device || !len) return false;
    UiDoors *d = ui_doors(m);
    NSString *of = @(name);
    bool any = false;
    for (NSNumber *key in d.files.allKeys) {
        UiDoorFile *file = d.files[key];
        if (![file.name isEqualToString:of]) continue;
        ui_metal_door_file(m, file.indices ? 5 : 4, key.unsignedLongLongValue, name, data, len);
        any = true;
    }
    return any;
}
