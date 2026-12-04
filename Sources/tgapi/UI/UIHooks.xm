#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Headers.h"

@interface ASDisplayNode : NSObject
@property (atomic, assign, readonly) UIView *view;
@property (atomic, copy, readonly) NSArray *subnodes;
@property (atomic, copy, readwrite) NSString *accessibilityLabel;
@property (nonatomic, strong) UILongPressGestureRecognizer *longPressGesture;
@property (nonatomic, strong) UITapGestureRecognizer *tapGesture;
- (void)__handleSettingsTabLongPress:(UILongPressGestureRecognizer *)gesture;
- (void)__handle5PleTap;
@end

static ThreeFingerGestureHandler *gestureHandler = nil;
static __weak TGLocalization *TGLocalizationShared = nil;
static const void *kTGExtraGesturesAttachedKey = &kTGExtraGesturesAttachedKey;

static UIWindow *TGExtraKeyWindow(void) {
    UIApplication *app = [UIApplication sharedApplication];
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in app.connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *ws = (UIWindowScene *)scene;
                for (UIWindow *w in ws.windows) {
                    if (w.isKeyWindow && !w.hidden && w.rootViewController) {
                        return w;
                    }
                }
            }
        }
        for (UIScene *scene in app.connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *ws = (UIWindowScene *)scene;
                for (UIWindow *w in ws.windows) {
                    if (!w.hidden && w.rootViewController) {
                        return w;
                    }
                }
            }
        }
    }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    if (app.keyWindow && app.keyWindow.rootViewController) {
        return app.keyWindow;
    }
    for (UIWindow *w in app.windows) {
        if (!w.hidden && w.rootViewController) {
            return w;
        }
    }
#pragma clang diagnostic pop
    return nil;
}

static UIViewController *TGExtraTopViewController(void) {
    UIWindow *window = TGExtraKeyWindow();
    UIViewController *top = window.rootViewController;
    while (top.presentedViewController && !top.presentedViewController.isBeingDismissed) {
        top = top.presentedViewController;
    }
    return top;
}

void showUI(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *topVC = TGExtraTopViewController();
        if (!topVC) return;

        // Avoid presenting twice if TGExtra is already open
        if ([topVC isKindOfClass:[TGExtra class]]) return;
        if ([topVC isKindOfClass:[UINavigationController class]]) {
            UINavigationController *nav = (UINavigationController *)topVC;
            if ([nav.topViewController isKindOfClass:[TGExtra class]] ||
                [nav.viewControllers.firstObject isKindOfClass:[TGExtra class]]) {
                return;
            }
        }

        TGExtra *ui = [TGExtra new];
        UINavigationController *navVC = [[UINavigationController alloc] initWithRootViewController:ui];
        navVC.modalPresentationStyle = UIModalPresentationPageSheet;
        [topVC presentViewController:navVC animated:YES completion:nil];
    });
}

@implementation ThreeFingerGestureHandler
- (void)handleThreeFingerLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        showUI();
    }
}
- (void)handleTwoFingerDoubleTap:(UITapGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateRecognized) {
        showUI();
    }
}
@end

static void TGExtraAttachGesturesToWindow(UIWindow *window) {
    if (!window) return;
    // Skip keyboard/remote/system overlay windows
    NSString *clsName = NSStringFromClass([window class]);
    if ([clsName containsString:@"Keyboard"] || [clsName containsString:@"StatusBar"] || [clsName containsString:@"TextEffects"]) {
        return;
    }
    if ([objc_getAssociatedObject(window, kTGExtraGesturesAttachedKey) boolValue]) {
        return;
    }
    objc_setAssociatedObject(window, kTGExtraGesturesAttachedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    if (!gestureHandler) {
        gestureHandler = [[ThreeFingerGestureHandler alloc] init];
    }

    // 1. 3-finger long press anywhere
    UILongPressGestureRecognizer *threeFingerLongPress = [[UILongPressGestureRecognizer alloc]
        initWithTarget:gestureHandler
        action:@selector(handleThreeFingerLongPress:)];
    threeFingerLongPress.numberOfTouchesRequired = 3;
    threeFingerLongPress.minimumPressDuration = 0.4;
    threeFingerLongPress.cancelsTouchesInView = NO;
    [window addGestureRecognizer:threeFingerLongPress];

    // 2. 2-finger double tap anywhere
    UITapGestureRecognizer *twoFingerDoubleTap = [[UITapGestureRecognizer alloc]
        initWithTarget:gestureHandler
        action:@selector(handleTwoFingerDoubleTap:)];
    twoFingerDoubleTap.numberOfTouchesRequired = 2;
    twoFingerDoubleTap.numberOfTapsRequired = 2;
    twoFingerDoubleTap.cancelsTouchesInView = NO;
    [window addGestureRecognizer:twoFingerDoubleTap];
}

%group TGExtraWindowHooks

%hook UIWindow

- (void)makeKeyAndVisible {
    %orig;
    TGExtraAttachGesturesToWindow(self);
}

- (void)becomeKeyWindow {
    %orig;
    TGExtraAttachGesturesToWindow(self);
}

- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    %orig;
    if (motion == UIEventSubtypeMotionShake) {
        showUI();
    }
}

%end

%end

%group TGExtraLegacyNodeHooks

%hook TGLocalization

- (id)initWithVersion:(int)a code:(id)b dict:(id)c isActive:(BOOL)d {
    TGLocalization *instance = %orig;
    if (a != 96929692 && instance) {
        TGLocalizationShared = instance;
    }
    return instance;
}

%end

%hook ASDisplayNode
%property (nonatomic, strong) UILongPressGestureRecognizer *longPressGesture;
%property (nonatomic, strong) UITapGestureRecognizer *tapGesture;

%new
- (void)__handleSettingsTabLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        showUI();
    }
}

%new
- (void)__handle5PleTap {
    showUI();
}

%end

%hook TabBarNode

- (void)didEnterHierarchy {
    %orig;
    ASDisplayNode *mainNode = self;
    for (ASDisplayNode *child in mainNode.subnodes) {
        NSString *localizedTitle = @"Chats";
        NSString *resultTitle = [TGLocalizationShared get:@"DialogList.TabTitle"];
        if (resultTitle.length > 0 && ![resultTitle isEqualToString:@"DialogList.TabTitle"]) {
            localizedTitle = resultTitle;
        }
        if ([child.accessibilityLabel isEqualToString:localizedTitle]) {
            if (!child.tapGesture) {
                child.tapGesture = [[UITapGestureRecognizer alloc] initWithTarget:child action:@selector(__handle5PleTap)];
                child.tapGesture.numberOfTapsRequired = 5;
            }
            if (![child.view.gestureRecognizers containsObject:child.tapGesture]) {
                [child.view addGestureRecognizer:child.tapGesture];
            }
        }
    }
}

%end

%hook PeerInfoScreenItemNode

- (void)didEnterHierarchy {
    %orig;
    ASDisplayNode *mainNode = self;
    if (!mainNode.longPressGesture) {
        mainNode.longPressGesture = [[UILongPressGestureRecognizer alloc] initWithTarget:mainNode action:@selector(__handleSettingsTabLongPress:)];
    }
    for (ASDisplayNode *child in mainNode.subnodes) {
        if ([NSStringFromClass([child class]) isEqualToString:@"Display.AccessibilityAreaNode"]) {
            NSString *localizedTitle = @"Telegram Features";
            NSString *resultTitle = [TGLocalizationShared get:@"Settings.Support"];
            if (resultTitle.length > 0 && ![resultTitle isEqualToString:@"Settings.Support"]) {
                localizedTitle = resultTitle;
            }
            if ([child.accessibilityLabel isEqualToString:localizedTitle]) {
                if (![mainNode.view.gestureRecognizers containsObject:mainNode.longPressGesture]) {
                    [mainNode.view addGestureRecognizer:mainNode.longPressGesture];
                }
            }
        }
    }
}

%end

%end

__attribute__((constructor))
static void hook(void) {
    %init(TGExtraWindowHooks);

    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(__unused NSNotification *note) {
        TGExtraAttachGesturesToWindow(TGExtraKeyWindow());
    }];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        TGExtraAttachGesturesToWindow(TGExtraKeyWindow());
        Class tabBarCls = objc_getClass("TabBarUI.TabBarNode");
        Class peerInfoCls = objc_getClass("PeerInfoScreen.PeerInfoScreenItemNode");
        if (tabBarCls && peerInfoCls) {
            %init(TGExtraLegacyNodeHooks,
                  TabBarNode = tabBarCls,
                  PeerInfoScreenItemNode = peerInfoCls);
        }
    });
}
