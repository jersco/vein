// Part of `BloodSurface` in a `vein dev` build: new code, or another state, under the screen that is there.

// What an app is told that has just come to stand on this screen. `fresh`: it has not started yet.
- (void)begin:(BOOL)fresh {
    if (fresh) [self started];
    // An app that started again has not been told how large its moving pictures are.
    if (fresh) { [_live removeAllObjects]; [_grew removeAllObjects]; }
    [self touch:CancelPhase at:CGPointZero time:CACurrentMediaTime()];
    _finger = _other = nil;
    [self sendTraits];
    [self send:Resize mods:0 a:fixed(_size.width) b:fixed(_size.height) text:nil];
}
- (void)started { blood_native_start(_handle); }
// Whether it is opened with what it saved only once it is needed. The window is always.
- (BOOL)waitsWith:(NSData *)saved { return NO; }
// What the app saves, as it is now.
- (NSData *)snapshot {
    NSMutableData *data = [NSMutableData dataWithLength:1 << 20];
    uint64_t n = code.snapshot(_handle, data.mutableBytes, data.length);
    if (n > data.length) { data.length = n; n = code.snapshot(_handle, data.mutableBytes, data.length); }
    data.length = MIN(n, data.length);
    return data;
}
// Opens the app anew with `saved`, and goes on with what it held when it cannot be.
- (NSString *)reopen:(NSData *)saved {
    if (!_handle) return @"The app does not run now.";
    flushSaved();
    NSData *before = [self snapshot];
    code.close(_handle);
    _handle = code.open(saved.bytes, saved.length);
    NSString *why = _handle ? nil : [NSString stringWithFormat:@"The app could not open it: %s", code.trap() ?: "it stopped"];
    if (!_handle) _handle = code.open(before.bytes, before.length);
    [self begin:YES];
    // It is what the app holds from now on, so it is what is on the disk.
    changedSaved(_handle, _snapshotURL, ^{});
    return why;
}
// Runs new code on the state the old code left behind: this one's and that of every seat, which are of one kind.
- (NSString *)swap:(BloodCode)next {
    // What waits is written by the code that made it.
    flushSaved();
    NSArray<BloodSurface *> *all = [@[self] arrayByAddingObjectsFromArray:seats_open()];
    BloodExchange(code, next);
    uint32_t kept = 2;
    BOOL any = NO;
    for (BloodSurface *s in all) if (s.handle) { kept = MIN(kept, next.adopt(s.handle)); any = YES; }
    if (!any) kept = 0;
    else if (!kept) {
        // The app's fields changed shape: save with the old code and open with the new.
        BloodExchange(code, next);
        NSMutableArray<NSData *> *held = [NSMutableArray new];
        for (BloodSurface *s in all) [held addObject:s.handle ? [s snapshot] : NSData.data];
        for (BloodSurface *s in all) if (s.handle) code.close(s.handle);
        for (NSUInteger i = 0; i < all.count; i++) {
            if (all[i].handle && [all[i] waitsWith:held[i]]) { all[i].handle = 0; continue; }
            if (all[i].handle) all[i].handle = next.open(held[i].bytes, held[i].length);
            if (!all[i].handle) NSLog(@"Blood reload: cannot open: %s", next.trap());
        }
    }
    code = next;
    for (BloodSurface *s in all) if (s.handle || s == self) [s begin:kept != 2];
    return kept == 2 ? @"state kept" : kept == 1 ? @"data kept, view state reset" : @"restarted from saved data";
}
