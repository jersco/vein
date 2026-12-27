// How the owner writes numbers and dates, for `ui.Locale.read` (pkg/ui/ext/locale.blood): a few fixed values as the
// system's own formatters write them, then the names in the app's language. Part of BloodViewController.m.

enum { LocaleLines = 266 }; // ui.EV_LOCALE

static NSString *blood_counted(NSLocale *locale, NSNumberFormatterStyle style, double x, NSUInteger places) {
    NSNumberFormatter *f = [NSNumberFormatter new];
    f.locale = locale;
    f.numberStyle = style;
    f.minimumFractionDigits = f.maximumFractionDigits = places;
    return [f stringFromNumber:@(x)];
}

static NSDateFormatter *blood_formatter(NSLocale *locale) {
    NSDateFormatter *f = [NSDateFormatter new];
    f.locale = locale;
    f.calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    return f;
}

static NSString *blood_dated(NSLocale *locale, NSString *template, NSInteger hour) {
    NSDateComponents *parts = [NSDateComponents new];
    parts.year = 2026; parts.month = 1; parts.day = 5; parts.hour = hour; parts.minute = 5;
    NSDateFormatter *f = blood_formatter(locale);
    [f setLocalizedDateFormatFromTemplate:template];
    return [f stringFromDate:[[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian] dateFromComponents:parts]];
}

static NSData *blood_locale_lines(void) {
    NSLocale *owner = NSLocale.currentLocale;
    // Blood reads figures from 0 to 9.
    if ([blood_counted(owner, NSNumberFormatterDecimalStyle, 4, 0) rangeOfString:@"4"].location == NSNotFound) {
        NSMutableDictionary *parts = [[NSLocale componentsFromLocaleIdentifier:owner.localeIdentifier] mutableCopy];
        parts[@"numbers"] = @"latn";
        owner = [NSLocale localeWithLocaleIdentifier:[NSLocale localeIdentifierFromComponents:parts]];
    }
    NSMutableArray<NSString *> *lines = [NSMutableArray arrayWithObjects:
        [NSString stringWithFormat:@"%ld", (long)NSCalendar.currentCalendar.firstWeekday - 1],
        blood_counted(owner, NSNumberFormatterDecimalStyle, -1234567.8, 1),
        blood_counted(owner, NSNumberFormatterDecimalStyle, 1234, 0),
        blood_counted(owner, NSNumberFormatterPercentStyle, 0.25, 0),
        blood_dated(owner, @"yMd", 13), blood_dated(owner, @"jm", 13), blood_dated(owner, @"jm", 9), nil];
    // The system's choice among the languages the app is in (CFBundleLocalizations).
    NSString *spoken = NSBundle.mainBundle.preferredLocalizations.firstObject ?: @"en";
    NSDateFormatter *words = blood_formatter([NSLocale localeWithLocaleIdentifier:spoken]);
    [lines addObjectsFromArray:words.monthSymbols];
    [lines addObjectsFromArray:words.shortMonthSymbols];
    [lines addObjectsFromArray:words.weekdaySymbols];
    [lines addObjectsFromArray:words.shortWeekdaySymbols];
    [lines addObject:[@"=" stringByAppendingString:spoken]];
    return [[lines componentsJoinedByString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
}

// Said once to each handle of Blood's, ahead of the settings, and again when the owner changes theirs.
static void blood_tell_locale(BloodSurface *s, uint64_t handle) {
    static uint64_t told;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [NSNotificationCenter.defaultCenter addObserverForName:NSCurrentLocaleDidChangeNotification object:nil queue:NSOperationQueue.mainQueue
                                                    usingBlock:^(NSNotification *note) { told = 0; [shown performSelector:@selector(sendTraits)]; }];
    });
    if (told != handle && [s send:LocaleLines mods:Later a:0 b:0 text:blood_locale_lines()]) told = handle;
}
