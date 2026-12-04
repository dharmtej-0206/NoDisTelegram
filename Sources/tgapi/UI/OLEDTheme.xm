#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import "../Constants.h"

static BOOL TGExtraOLEDEnabled(void) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kEnableOLEDTheme];
}

static BOOL TGExtraFastDownloadEnabled(void) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kEnableFastDownload];
}

extern "C" UIColor *TGExtraSelectedAccentColor(void) {
    NSString *choice = [[NSUserDefaults standardUserDefaults] stringForKey:kAccentColorKey];
    if (![choice isKindOfClass:[NSString class]] || choice.length == 0 || [choice isEqualToString:@"default"]) {
        return nil;
    }
    if ([choice isEqualToString:@"blue"])   return [UIColor colorWithRed:0.00 green:0.58 blue:0.96 alpha:1.0];
    if ([choice isEqualToString:@"purple"]) return [UIColor colorWithRed:0.55 green:0.36 blue:0.96 alpha:1.0];
    if ([choice isEqualToString:@"pink"])   return [UIColor colorWithRed:0.93 green:0.28 blue:0.60 alpha:1.0];
    if ([choice isEqualToString:@"red"])    return [UIColor colorWithRed:0.94 green:0.27 blue:0.27 alpha:1.0];
    if ([choice isEqualToString:@"orange"]) return [UIColor colorWithRed:0.98 green:0.45 blue:0.09 alpha:1.0];
    if ([choice isEqualToString:@"green"])  return [UIColor colorWithRed:0.13 green:0.77 blue:0.37 alpha:1.0];
    if ([choice isEqualToString:@"teal"])   return [UIColor colorWithRed:0.08 green:0.72 blue:0.65 alpha:1.0];
    if ([choice isEqualToString:@"gold"])   return [UIColor colorWithRed:0.92 green:0.70 blue:0.03 alpha:1.0];
    if ([choice isEqualToString:@"mono"])   return [UIColor colorWithRed:0.56 green:0.56 blue:0.60 alpha:1.0];
    return nil;
}

static BOOL TGExtraIsTelegramAccentColor(UIColor *color, UITraitCollection *traits) {
    if (color == nil) return NO;
    UIColor *resolved = traits != nil ? [color resolvedColorWithTraitCollection:traits] : color;
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![resolved getRed:&r green:&g blue:&b alpha:&a]) return NO;
    if (a < 0.5) return NO;
    // Matches Telegram default accent blues (#007AFF, #0088CC, #2AABEE, #3390EC, #3E88F7, #2EA6FF, #5EA3DE)
    if (b >= 0.72 && r <= 0.45 && g >= 0.35 && g <= 0.80 && (b - r) >= 0.30) {
        return YES;
    }
    return NO;
}

static BOOL TGExtraIsDarkSurfaceColor(UIColor *color, UITraitCollection *traits) {
    if (color == nil) return NO;
    UIColor *resolved = traits != nil ? [color resolvedColorWithTraitCollection:traits] : color;
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if ([resolved getRed:&r green:&g blue:&b alpha:&a]) {
        if (a < 0.85) return NO;
        CGFloat maxC = MAX(r, MAX(g, b));
        CGFloat minC = MIN(r, MIN(g, b));
        // Matches Telegram Night (#1C1C1D, #121212, #1F1F1F, #212121) and Night Blue (#0E1621, #17212B, #18222D, #242F3D)
        if (maxC > 0.004 && maxC <= 0.19 && (maxC - minC) <= 0.095) {
            return YES;
        }
        return NO;
    }
    CGFloat w = 0;
    if ([resolved getWhite:&w alpha:&a]) {
        if (a >= 0.85 && w > 0.004 && w <= 0.19) {
            return YES;
        }
    }
    return NO;
}

static BOOL TGExtraShouldApplyOLEDToView(UIView *view) {
    if (view == nil) return NO;
    if ([view isKindOfClass:[UIButton class]] ||
        [view isKindOfClass:[UISwitch class]] ||
        [view isKindOfClass:[UISlider class]] ||
        [view isKindOfClass:[UITextField class]] ||
        [view isKindOfClass:[UIProgressView class]] ||
        [view isKindOfClass:[UIImageView class]] ||
        [view isKindOfClass:[UILabel class]]) {
        return NO;
    }
    return YES;
}

%hook UIView
- (void)setBackgroundColor:(UIColor *)backgroundColor {
    UIColor *accent = TGExtraSelectedAccentColor();
    if (accent != nil && TGExtraIsTelegramAccentColor(backgroundColor, self.traitCollection)) {
        CGFloat a = CGColorGetAlpha(backgroundColor.CGColor);
        %orig(a < 0.99 ? [accent colorWithAlphaComponent:a] : accent);
        return;
    }
    if (TGExtraOLEDEnabled() && TGExtraShouldApplyOLEDToView(self) &&
        TGExtraIsDarkSurfaceColor(backgroundColor, self.traitCollection)) {
        %orig([UIColor blackColor]);
        return;
    }
    %orig;
}

- (void)setTintColor:(UIColor *)tintColor {
    UIColor *accent = TGExtraSelectedAccentColor();
    if (accent != nil && TGExtraIsTelegramAccentColor(tintColor, self.traitCollection)) {
        %orig(accent);
        return;
    }
    %orig;
}

- (void)didMoveToWindow {
    %orig;
    if (self.window == nil) return;
    UIColor *accent = TGExtraSelectedAccentColor();
    if (accent != nil && TGExtraIsTelegramAccentColor(self.tintColor, self.traitCollection)) {
        self.tintColor = accent;
    }
    if (TGExtraOLEDEnabled() && TGExtraShouldApplyOLEDToView(self) &&
        TGExtraIsDarkSurfaceColor(self.backgroundColor, self.traitCollection)) {
        self.backgroundColor = [UIColor blackColor];
    }
}
%end

%hook UILabel
- (void)setTextColor:(UIColor *)textColor {
    UIColor *accent = TGExtraSelectedAccentColor();
    if (accent != nil && TGExtraIsTelegramAccentColor(textColor, self.traitCollection)) {
        %orig(accent);
        return;
    }
    %orig;
}
%end

%hook UIButton
- (void)setTitleColor:(UIColor *)color forState:(UIControlState)state {
    UIColor *accent = TGExtraSelectedAccentColor();
    if (accent != nil && TGExtraIsTelegramAccentColor(color, self.traitCollection)) {
        %orig(accent, state);
        return;
    }
    %orig;
}
%end

%hook ASDisplayNode
- (void)setBackgroundColor:(UIColor *)backgroundColor {
    UIColor *accent = TGExtraSelectedAccentColor();
    if (accent != nil && TGExtraIsTelegramAccentColor(backgroundColor, [UITraitCollection currentTraitCollection])) {
        CGFloat a = CGColorGetAlpha(backgroundColor.CGColor);
        %orig(a < 0.99 ? [accent colorWithAlphaComponent:a] : accent);
        return;
    }
    if (TGExtraOLEDEnabled() && TGExtraIsDarkSurfaceColor(backgroundColor, [UITraitCollection currentTraitCollection])) {
        %orig([UIColor blackColor]);
        return;
    }
    %orig;
}

- (void)setAccessibilityLabel:(NSString *)accessibilityLabel {
    %orig;
    if ([accessibilityLabel isEqualToString:@"Apps"] ||
        [accessibilityLabel isEqualToString:@"Mini Apps"]) {
        id node = (id)self;
        UIView *v = [node respondsToSelector:@selector(view)] ? ((UIView *(*)(id, SEL))objc_msgSend)(node, @selector(view)) : nil;
        if (v != nil && CGRectGetHeight(v.bounds) <= 56.0) {
            v.hidden = YES;
            v.userInteractionEnabled = NO;
        }
    }
}
%end

%hook NSURLSessionConfiguration
+ (NSURLSessionConfiguration *)defaultSessionConfiguration {
    NSURLSessionConfiguration *cfg = %orig;
    if (TGExtraFastDownloadEnabled()) {
        if (cfg.HTTPMaximumConnectionsPerHost < 12) {
            cfg.HTTPMaximumConnectionsPerHost = 12;
        }
        cfg.allowsExpensiveNetworkAccess = YES;
        cfg.allowsConstrainedNetworkAccess = YES;
    }
    return cfg;
}
%end

__attribute__((constructor))
static void TGExtraInitDefaults(void) {
    [[NSUserDefaults standardUserDefaults] registerDefaults:@{
        kEnableOLEDTheme: @(YES),
        kEnableFastDownload: @(YES),
        kAccentColorKey: @"default"
    }];
}
