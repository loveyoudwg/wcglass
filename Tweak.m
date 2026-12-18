#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static NSString *const kWCLTabEnabledKey    = @"WCL_BottomGlass_Enabled";
static NSString *const kWCLTabFloatingKey   = @"WCL_BottomGlass_Floating";
static NSString *const kWCLNavEnabledKey    = @"WCL_NavGlass_Enabled";
static NSString *const kWCLBubbleEnabledKey = @"WCL_BubbleGlass_Enabled";

static const NSInteger kWCLTabGlassTag    = 952716;
static const NSInteger kWCLNavGlassTag    = 952717;
static const NSInteger kWCLBubbleGlassTag = 952718;

#pragma mark - Settings Helper

static BOOL wcl_boolForKey(NSString *key, BOOL defaultVal) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if ([ud objectForKey:key] == nil) {
        return defaultVal;
    }
    return [ud boolForKey:key];
}

static void wcl_setBoolForKey(NSString *key, BOOL val) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setBool:val forKey:key];
    [ud synchronize];
}

static UIImage *wcl_clearImage(void) {
    static UIImage *img = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        img = [UIImage new];
    });
    return img;
}

static UIViewController *wcl_topViewController(void) {
    UIWindow *keyWindow = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive &&
            [scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *windowScene = (UIWindowScene *)scene;
            for (UIWindow *window in windowScene.windows) {
                if (window.isKeyWindow) {
                    keyWindow = window;
                    break;
                }
            }
        }
    }
    UIViewController *topVC = keyWindow.rootViewController;
    while (topVC.presentedViewController) {
        topVC = topVC.presentedViewController;
    }
    return topVC;
}

#pragma mark - Reusable Liquid Glass View

@interface WCLiquidGlassView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlayView;
@property (nonatomic, strong) CAGradientLayer *specularLayer;
@property (nonatomic, strong) CAShapeLayer *rimBorderLayer;
@property (nonatomic, assign) CGFloat glassCornerRadius;
@property (nonatomic, assign) BOOL enableShadow;
@property (nonatomic, strong) UIColor *glassTintColor;
@end

@implementation WCLiquidGlassView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        _glassCornerRadius = 0.0;
        _enableShadow = YES;

        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        _tintOverlayView = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlayView.backgroundColor = [UIColor clearColor];
        [_blurView.contentView addSubview:_tintOverlayView];

        _specularLayer = [CAGradientLayer layer];
        _specularLayer.colors = @[
            (id)[UIColor colorWithWhite:1.0 alpha:0.30].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.06].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.02].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.16].CGColor
        ];
        _specularLayer.locations = @[@0.0, @0.28, @0.75, @1.0];
        _specularLayer.startPoint = CGPointMake(0.1, 0.0);
        _specularLayer.endPoint = CGPointMake(0.9, 1.0);
        [_blurView.contentView.layer addSublayer:_specularLayer];

        _rimBorderLayer = [CAShapeLayer layer];
        _rimBorderLayer.fillColor = [UIColor clearColor].CGColor;
        _rimBorderLayer.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.42].CGColor;
        _rimBorderLayer.lineWidth = 0.8;
        [_blurView.contentView.layer addSublayer:_rimBorderLayer];
    }
    return self;
}

- (void)setGlassTintColor:(UIColor *)glassTintColor {
    if (_glassTintColor == glassTintColor) return;
    _glassTintColor = glassTintColor;
    self.tintOverlayView.backgroundColor = glassTintColor ?: [UIColor clearColor];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat radius = self.glassCornerRadius;
    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = radius;
    self.tintOverlayView.frame = self.blurView.bounds;
    self.specularLayer.frame = self.blurView.bounds;

    if (radius > 0.0) {
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.blurView.bounds, 0.4, 0.4)
                                                        cornerRadius:radius];
        self.rimBorderLayer.path = path.CGPath;
    } else {
        UIBezierPath *line = [UIBezierPath bezierPath];
        [line moveToPoint:CGPointMake(0, self.bounds.size.height - 0.5)];
        [line addLineToPoint:CGPointMake(self.bounds.size.width, self.bounds.size.height - 0.5)];
        self.rimBorderLayer.path = line.CGPath;
    }
    self.rimBorderLayer.frame = self.blurView.bounds;

    if (self.enableShadow) {
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.14;
        self.layer.shadowOffset = CGSizeMake(0, 5);
        self.layer.shadowRadius = 12;
        self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius].CGPath;
    } else {
        self.layer.shadowOpacity = 0.0;
        self.layer.shadowPath = nil;
    }
}

@end

#pragma mark - 1. UITabBar Hook (底栏 + 设置菜单入口)

@interface UITabBar (WCLiquidGlass)
- (void)wcl_applyTabGlass;
- (void)wcl_handleLongPress:(UILongPressGestureRecognizer *)gesture;
@end

@implementation UITabBar (WCLiquidGlass)

+ (void)load {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class cls = [UITabBar class];
        Method origMethod = class_getInstanceMethod(cls, @selector(layoutSubviews));
        Method swizMethod = class_getInstanceMethod(cls, @selector(wcl_tabLayoutSubviews));
        if (origMethod && swizMethod) {
            method_exchangeImplementations(origMethod, swizMethod);
        }
    });
}

- (void)wcl_tabLayoutSubviews {
    [self wcl_tabLayoutSubviews];

    static const void *kTabBusyKey = &kTabBusyKey;
    if ([objc_getAssociatedObject(self, kTabBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, kTabBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self wcl_applyTabGlass];
    objc_setAssociatedObject(self, kTabBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)wcl_setupGestureIfNeeded {
    static const void *kGestureAddedKey = &kGestureAddedKey;
    if (objc_getAssociatedObject(self, kGestureAddedKey)) return;

    UILongPressGestureRecognizer *longPress =
        [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(wcl_handleLongPress:)];
    longPress.minimumPressDuration = 1.2;
    [self addGestureRecognizer:longPress];
    objc_setAssociatedObject(self, kGestureAddedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)wcl_applyTabGlass {
    [self wcl_setupGestureIfNeeded];

    WCLiquidGlassView *glassView = (WCLiquidGlassView *)[self viewWithTag:kWCLTabGlassTag];
    BOOL enabled = wcl_boolForKey(kWCLTabEnabledKey, YES);
    BOOL floating = wcl_boolForKey(kWCLTabFloatingKey, YES);

    for (UIView *sub in self.subviews) {
        NSString *clsName = NSStringFromClass([sub class]);
        if ([clsName containsString:@"BarBackground"] || [clsName containsString:@"Backdrop"]) {
            if (sub.hidden != enabled) {
                sub.hidden = enabled;
            }
        }
    }

    if (!enabled) {
        if (glassView && !glassView.hidden) {
            glassView.hidden = YES;
        }
        return;
    }

    // 仅初始化一次透明底图，避免触发无限重绘
    static const void *kTabAppearanceKey = &kTabAppearanceKey;
    if (!objc_getAssociatedObject(self, kTabAppearanceKey)) {
        self.backgroundColor = [UIColor clearColor];
        self.backgroundImage = wcl_clearImage();
        self.shadowImage = wcl_clearImage();
        objc_setAssociatedObject(self, kTabAppearanceKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    if (!glassView) {
        glassView = [[WCLiquidGlassView alloc] initWithFrame:self.bounds];
        glassView.tag = kWCLTabGlassTag;
        [self insertSubview:glassView atIndex:0];
    }

    if (glassView.hidden) {
        glassView.hidden = NO;
    }

    CGRect targetFrame;
    CGFloat targetRadius;
    if (floating) {
        CGFloat safeBottom = self.safeAreaInsets.bottom;
        CGFloat barHeight = 52.0;
        CGFloat y = (safeBottom > 0) ? 2.0 : (self.bounds.size.height - barHeight) * 0.5;
        targetFrame = CGRectMake(14.0, y, self.bounds.size.width - 28.0, barHeight);
        targetRadius = MIN(barHeight * 0.5, 26.0);
    } else {
        targetFrame = self.bounds;
        targetRadius = 0.0;
    }

    BOOL needRelayout = NO;
    if (!CGRectEqualToRect(glassView.frame, targetFrame)) {
        glassView.frame = targetFrame;
        needRelayout = YES;
    }
    if (glassView.glassCornerRadius != targetRadius || glassView.enableShadow != floating) {
        glassView.glassCornerRadius = targetRadius;
        glassView.enableShadow = floating;
        needRelayout = YES;
    }
    if (self.subviews.firstObject != glassView) {
        [self sendSubviewToBack:glassView];
    }
    if (needRelayout) {
        [glassView setNeedsLayout];
    }
}

- (void)wcl_handleLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) return;

    UIViewController *topVC = wcl_topViewController();
    if (!topVC) return;

    BOOL tabEnabled    = wcl_boolForKey(kWCLTabEnabledKey, YES);
    BOOL tabFloating   = wcl_boolForKey(kWCLTabFloatingKey, YES);
    BOOL navEnabled    = wcl_boolForKey(kWCLNavEnabledKey, YES);
    BOOL bubbleEnabled = wcl_boolForKey(kWCLBubbleEnabledKey, YES);

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"微信液态玻璃设置"
                                                                   message:@"顶栏/气泡切换后，重新进入页面或滑动即可刷新"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];

    [alert addAction:[UIAlertAction actionWithTitle:(tabEnabled ? @"✅ 底栏液态玻璃：已开启" : @"⬜ 底栏液态玻璃：已关闭")
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction * _Nonnull action) {
        wcl_setBoolForKey(kWCLTabEnabledKey, !tabEnabled);
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:(tabFloating ? @"底栏样式：悬浮胶囊（点击切通栏）" : @"底栏样式：贴底通栏（点击切悬浮）")
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction * _Nonnull action) {
        wcl_setBoolForKey(kWCLTabFloatingKey, !tabFloating);
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:(navEnabled ? @"✅ 顶部导航栏玻璃：已开启" : @"⬜ 顶部导航栏玻璃：已关闭")
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction * _Nonnull action) {
        wcl_setBoolForKey(kWCLNavEnabledKey, !navEnabled);
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:(bubbleEnabled ? @"✅ 聊天气泡玻璃：已开启" : @"⬜ 聊天气泡玻璃：已关闭")
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction * _Nonnull action) {
        wcl_setBoolForKey(kWCLBubbleEnabledKey, !bubbleEnabled);
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [topVC presentViewController:alert animated:YES completion:nil];
}

@end

#pragma mark - 2. UINavigationBar Hook (顶部导航栏)

@interface UINavigationBar (WCLiquidGlass)
- (void)wcl_applyNavGlass;
@end

@implementation UINavigationBar (WCLiquidGlass)

+ (void)load {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class cls = [UINavigationBar class];
        Method origMethod = class_getInstanceMethod(cls, @selector(layoutSubviews));
        Method swizMethod = class_getInstanceMethod(cls, @selector(wcl_navLayoutSubviews));
        if (origMethod && swizMethod) {
            method_exchangeImplementations(origMethod, swizMethod);
        }
    });
}

- (void)wcl_navLayoutSubviews {
    [self wcl_navLayoutSubviews];

    static const void *kNavBusyKey = &kNavBusyKey;
    if ([objc_getAssociatedObject(self, kNavBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, kNavBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self wcl_applyNavGlass];
    objc_setAssociatedObject(self, kNavBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)wcl_applyNavGlass {
    WCLiquidGlassView *glassView = (WCLiquidGlassView *)[self viewWithTag:kWCLNavGlassTag];
    BOOL enabled = wcl_boolForKey(kWCLNavEnabledKey, YES);

    for (UIView *sub in self.subviews) {
        NSString *clsName = NSStringFromClass([sub class]);
        if ([clsName containsString:@"BarBackground"] || [clsName containsString:@"Backdrop"]) {
            if (sub.hidden != enabled) {
                sub.hidden = enabled;
            }
        }
    }

    if (!enabled) {
        if (glassView && !glassView.hidden) {
            glassView.hidden = YES;
        }
        return;
    }

    // 仅初始化一次透明底图，避免触发无限重绘死循环
    static const void *kNavAppearanceKey = &kNavAppearanceKey;
    if (!objc_getAssociatedObject(self, kNavAppearanceKey)) {
        self.clipsToBounds = NO;
        self.backgroundColor = [UIColor clearColor];
        [self setBackgroundImage:wcl_clearImage() forBarMetrics:UIBarMetricsDefault];
        self.shadowImage = wcl_clearImage();
        objc_setAssociatedObject(self, kNavAppearanceKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    if (!glassView) {
        glassView = [[WCLiquidGlassView alloc] initWithFrame:self.bounds];
        glassView.tag = kWCLNavGlassTag;
        glassView.enableShadow = NO;
        glassView.glassCornerRadius = 0.0;
        [self insertSubview:glassView atIndex:0];
    }

    if (glassView.hidden) {
        glassView.hidden = NO;
    }

    CGFloat topExtend = self.frame.origin.y;
    if (topExtend < 0 || topExtend > 100) {
        topExtend = 0;
    }
    CGRect targetFrame = CGRectMake(0, -topExtend, self.bounds.size.width, self.bounds.size.height + topExtend);
    if (!CGRectEqualToRect(glassView.frame, targetFrame)) {
        glassView.frame = targetFrame;
        [glassView setNeedsLayout];
    }
    if (self.subviews.firstObject != glassView) {
        [self sendSubviewToBack:glassView];
    }
}

@end

#pragma mark - 3. CommonMessageCellView Hook (聊天气泡)

static void (*orig_msgLayoutSubviews)(id, SEL) = NULL;

static void wcl_applyBubbleGlass(UIView *cellView) {
    Ivar bgIvar = class_getInstanceVariable([cellView class], "m_bgImageView");
    if (!bgIvar) return;

    id bgObj = object_getIvar(cellView, bgIvar);
    if (![bgObj isKindOfClass:[UIImageView class]]) return;

    UIImageView *bgImageView = (UIImageView *)bgObj;
    UIView *container = bgImageView.superview;
    if (!container) return;

    WCLiquidGlassView *glassView = (WCLiquidGlassView *)[container viewWithTag:kWCLBubbleGlassTag];
    BOOL enabled = wcl_boolForKey(kWCLBubbleEnabledKey, YES);

    if (!enabled || bgImageView.hidden || CGRectGetWidth(bgImageView.frame) < 20.0 || CGRectGetHeight(bgImageView.frame) < 20.0) {
        if (glassView && !glassView.hidden) {
            glassView.hidden = YES;
        }
        if (!enabled && bgImageView.alpha != 1.0) {
            bgImageView.alpha = 1.0;
        }
        return;
    }

    if (bgImageView.alpha != 0.0) {
        bgImageView.alpha = 0.0;
    }

    if (!glassView) {
        glassView = [[WCLiquidGlassView alloc] initWithFrame:bgImageView.frame];
        glassView.tag = kWCLBubbleGlassTag;
        glassView.glassCornerRadius = 16.0;
        glassView.enableShadow = YES;
        [container insertSubview:glassView belowSubview:bgImageView];
    }

    if (glassView.hidden) {
        glassView.hidden = NO;
    }

    if (!CGRectEqualToRect(glassView.frame, bgImageView.frame)) {
        glassView.frame = bgImageView.frame;
        [glassView setNeedsLayout];
    }

    BOOL isOutgoing = CGRectGetMidX(bgImageView.frame) > (CGRectGetWidth(container.bounds) * 0.5);
    static UIColor *outgoingColor = nil;
    static UIColor *incomingColor = nil;
    static dispatch_once_t colorToken;
    dispatch_once(&colorToken, ^{
        outgoingColor = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
            return (trait.userInterfaceStyle == UIUserInterfaceStyleDark)
                ? [UIColor colorWithRed:0.18 green:0.72 blue:0.38 alpha:0.28]
                : [UIColor colorWithRed:0.32 green:0.86 blue:0.46 alpha:0.24];
        }];
        incomingColor = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
            return (trait.userInterfaceStyle == UIUserInterfaceStyleDark)
                ? [UIColor colorWithWhite:1.0 alpha:0.10]
                : [UIColor colorWithWhite:1.0 alpha:0.22];
        }];
    });
    glassView.glassTintColor = isOutgoing ? outgoingColor : incomingColor;
}

static void wcl_msgLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_msgLayoutSubviews) {
        orig_msgLayoutSubviews(self, _cmd);
    }
    wcl_applyBubbleGlass(self);
}

__attribute__((constructor))
static void wcl_initMessageHooks(void) {
    Class msgCls = NSClassFromString(@"CommonMessageCellView");
    if (!msgCls) return;

    SEL sel = @selector(layoutSubviews);
    Method m = class_getInstanceMethod(msgCls, sel);
    if (!m) return;

    const char *types = method_getTypeEncoding(m);
    orig_msgLayoutSubviews = (void (*)(id, SEL))method_getImplementation(m);

    if (!class_addMethod(msgCls, sel, (IMP)wcl_msgLayoutSubviews, types)) {
        method_setImplementation(m, (IMP)wcl_msgLayoutSubviews);
    }
}
