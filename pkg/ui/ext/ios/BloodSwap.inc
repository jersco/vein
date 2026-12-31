// Part of `BloodSurface` in a `vein dev` build: new code, or another state, under the screen that is there.

// What an app is told that has just come to stand on this screen. `fresh`: it has not started yet.
- (void)begin:(BOOL)fresh {
    if (fresh) blood_native_start(_handle);
    [self touch:CancelPhase at:CGPointZero time:CACurrentMediaTime()];
    _finger = _other = nil;
    [self sendTraits];
    [self send:Resize mods:0 a:fixed(_size.width) b:fixed(_size.height) text:nil];
}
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
// Runs new code on the state the old code left behind.
- (NSString *)swap:(BloodCode)next {
    // What waits is written by the code that made it.
    flushSaved();
    BloodExchange(code, next);
    uint32_t kept = _handle ? next.adopt(_handle) : 0;
    if (_handle && !kept) {
        // The app's fields changed shape: save with the old code and open with the new.
        BloodExchange(code, next);
        NSData *data = [self snapshot];
        code.close(_handle);
        _handle = next.open(data.bytes, data.length);
        if (!_handle) NSLog(@"Blood reload: cannot open: %s", next.trap());
    }
    code = next;
    [self begin:kept != 2];
    return kept == 2 ? @"state kept" : kept == 1 ? @"data kept, view state reset" : @"restarted from saved data";
}
