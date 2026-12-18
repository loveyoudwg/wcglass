#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static NSString *const kWCLTabEnabledKey       = @"WCL_BottomGlass_Enabled";
static NSString *const kWCLTabFloatingKey      = @"WCL_BottomGlass_Floating";
static NSString *const kWCLHideOrigTabBgKey    = @"WCL_HideOrigTabBg_Enabled";
static NSString *const kWCLNavEnabledKey       = @"WCL_NavGlass_Enabled";
static NSString *const kWCLInputEnabledKey     = @"WCL_InputGlass_Enabled";
static NSString *const kWCLBubbleEnabledKey    = @"WCL_BubbleGlass_Enabled";

static const NSInteger kWCLTabGlassTag    = 952716;
static const NSInteger kWCLNavGlassTag    = 952717;
static const NSInteger kWCLBubbleGlassTag = 952718;
static const NSInteger kWCLInputGlassTag  = 952719;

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

#pragma mark - Crystal Liquid Glass View (高通透液态玻璃核心组件)

@interface WCLiquidGlassView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlayView;
@property (nonatomic, strong) CAGradientLayer *topGlossLayer;
@property (nonatomic, strong) CAGradientLayer *refractionBorderGradient;
@property (nonatomic, strong) CAShapeLayer *refractionBorderMask;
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

        // 1. 底层实时模糊视图
        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        // 2. 极轻薄着色层（保持背景清晰透出）
        _tintOverlayView = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlayView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
        [_blurView.contentView addSubview:_tintOverlayView];

        // 3. 顶部液态高光反射带
        _topGlossLayer = [CAGradientLayer layer];
        _topGlossLayer.colors = @[
            (id)[UIColor colorWithWhite:1.0 alpha:0.38].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.08].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.00].CGColor
        ];
        _topGlossLayer.locations = @[@0.0, @0.35, @1.0];
        _topGlossLayer.startPoint = CGPointMake(0.5, 0.0);
        _topGlossLayer.endPoint = CGPointMake(0.5, 0.55);
        [_blurView.contentView.layer addSublayer:_topGlossLayer];

        // 4. 边缘光学折射渐变描边（左上/右下亮，两侧透明，模拟液态玻璃厚度）
        _refractionBorderGradient = [CAGradientLayer layer];
        _refractionBorderGradient.colors = @[
            (id)[UIColor colorWithWhite:1.0 alpha:0.75].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.15].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.05].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.55].CGColor
        ];
        _refractionBorderGradient.locations = @[@0.0, @0.3, @0.7, @1.0];
        _refractionBorderGradient.startPoint = CGPointMake(0.0, 0.0);
        _refractionBorderGradient.endPoint = CGPointMake(1.0, 1.0);

        _refractionBorderMask = [CAShapeLayer layer];
        _refractionBorderMask.fillColor = [UIColor clearColor].CGColor;
        _refractionBorderMask.strokeColor = [UIColor whiteColor].CGColor;
        _refractionBorderMask.lineWidth = 1.2;
        _refractionBorderGradient.mask = _refractionBorderMask;
        [_blurView.contentView.layer addSublayer:_refractionBorderGradient];
    }
    return self;
}

- (void)setGlassTintColor:(UIColor *)glassTintColor {
    if (_glassTintColor == glassTintColor) return;
    _glassTintColor = glassTintColor;
    self.tintOverlayView.backgroundColor = glassTintColor ?: [UIColor colorWithWhite:1.0 alpha:0.06];
}

// 关键：剥离 iOS 16 UIVisualEffectView 自带的乳白雾面层，保留纯高斯模糊实现高通透感
- (void)wcl_stripMilkyTintLayer {
    for (UIView *sub in self.blurView.subviews) {
        NSString *clsName = NSStringFromClass([sub class]);
        if ([clsName containsString:@"VisualEffectSubview"]) {
            if (sub.alpha > 0.12) {
                sub.alpha = 0.10;
            }
        }
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self wcl_stripMilkyTintLayer];

    CGFloat radius = self.glassCornerRadius;
    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = radius;
    self.tintOverlayView.frame = self.blurView.bounds;
    self.topGlossLayer.frame = self.blurView.bounds;
    self.refractionBorderGradient.frame = self.blurView.bounds;
    self.refractionBorderMask.frame = self.blurView.bounds;

    if (radius > 0.0) {
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.blurView.bounds, 0.6, 0.6)
                                                        cornerRadius:radius];
        self.refractionBorderMask.path = path.CGPath;
    } else {
        UIBezierPath *line = [UIBezierPath bezierPath];
        [line moveToPoint:CGPointMake(0, self.bounds.size.height - 0.5)];
        [line addLineToPoint:CGPointMake(self.bounds.size.width, self.bounds.size.height - 0.5)];
        self.refractionBorderMask.path = line.CGPath;
    }

    if (self.enableShadow && radius > 0.0) {
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.15;
        self.layer.shadowOffset = CGSizeMake(0, 6);
        self.layer.shadowRadius = 14;
        self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius].CGPath;
    } else {
        self.layer.shadowOpacity = 0.0;
        self.layer.shadowPath = nil;
    }
}

@end

#pragma mark - 1. UITabBar Hook (液态底栏 + 隐藏原底栏开关 + 设置菜单)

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
    BOOL hideOrigBg = wcl_boolForKey(kWCLHideOrigTabBgKey, YES);

    // 彻底隐藏微信/系统原生底栏背景（保留按钮与图标）
    BOOL shouldHideBg = enabled && hideOrigBg;
    for (UIView *sub in self.subviews) {
        if (sub.tag == kWCLTabGlassTag) continue;
        NSString *clsName = NSStringFromClass([sub class]);
        BOOL isButton = [clsName containsString:@"Button"] || [clsName containsString:@"Item"];
        if (!isButton) {
            BOOL isSysBg = [clsName containsString:@"BarBackground"] ||
                           [clsName containsString:@"Backdrop"] ||
                           [clsName containsString:@"VisualEffect"] ||
                           [sub isKindOfClass:[UIImageView class]];
            BOOL isFullWidthBg = (CGRectGetWidth(sub.frame) >= CGRectGetWidth(self.bounds) - 2.0);
            if (isSysBg || isFullWidthBg) {
                if (sub.hidden != shouldHideBg) {
                    sub.hidden = shouldHideBg;
                }
            }
        }
    }

    if (!enabled) {
        if (glassView && !glassView.hidden) {
            glassView.hidden = YES;
        }
        return;
    }

    // 仅初始化一次透明底图，防止死循环
    static const void *kTabAppearanceKey = &kTabAppearanceKey;
    if (!objc_getAssociatedObject(self, kTabAppearanceKey)) {
        self.translucent = YES;
        self.clipsToBounds = NO;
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
        targetRadius = barHeight * 0.5;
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
    BOOL hideOrigBg    = wcl_boolForKey(kWCLHideOrigTabBgKey, YES);
    BOOL navEnabled    = wcl_boolForKey(kWCLNavEnabledKey, YES);
    BOOL inputEnabled  = wcl_boolForKey(kWCLInputEnabledKey, YES);
    BOOL bubbleEnabled = wcl_boolForKey(kWCLBubbleEnabledKey, YES);

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"微信液态玻璃设置"
                                                                   message:@"切换后重新进入聊天页或滑动即可刷新"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];

    [alert addAction:[UIAlertAction actionWithTitle:(tabEnabled ? @"✅ 底栏液态玻璃：已开启" : @"⬜ 底栏液态玻璃：已关闭")
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction * _Nonnull action) {
        wcl_setBoolForKey(kWCLTabEnabledKey, !tabEnabled);
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:(hideOrigBg ? @"✅ 隐藏原微信底栏背景：已开启" : @"⬜ 隐藏原微信底栏背景：已关闭")
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction * _Nonnull action) {
        wcl_setBoolForKey(kWCLHideOrigTabBgKey, !hideOrigBg);
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:(tabFloating ? @"底栏样式：悬浮椭圆胶囊（点击切通栏）" : @"底栏样式：贴底通栏（点击切悬浮）")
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

    [alert addAction:[UIAlertAction actionWithTitle:(inputEnabled ? @"✅ 聊天输入框椭圆玻璃：已开启" : @"⬜ 聊天输入框椭圆玻璃：已关闭")
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction * _Nonnull action) {
        wcl_setBoolForKey(kWCLInputEnabledKey, !inputEnabled);
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:(bubbleEnabled ? @"✅ 聊天气泡通透玻璃：已开启" : @"⬜ 聊天气泡通透玻璃：已关闭")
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
        if (sub.tag == kWCLNavGlassTag) continue;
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

#pragma mark - 3. 聊天输入框椭圆液态玻璃 (MMGrowTextView)

static void (*orig_growTextLayoutSubviews)(id, SEL) = NULL;

static void wcl_applyInputGlass(UIView *growTextView) {
    UIView *parent = growTextView.superview;
    if (!parent) return;

    WCLiquidGlassView *glassView = (WCLiquidGlassView *)[parent viewWithTag:kWCLInputGlassTag];
    BOOL enabled = wcl_boolForKey(kWCLInputEnabledKey, YES);

    if (!enabled || growTextView.hidden || CGRectGetHeight(growTextView.frame) < 20.0) {
        if (glassView && !glassView.hidden) {
            glassView.hidden = YES;
        }
        return;
    }

    // 隐藏输入框自身的纯色底图
    if (growTextView.backgroundColor != [UIColor clearColor]) {
        growTextView.backgroundColor = [UIColor clearColor];
    }
    for (UIView *sub in growTextView.subviews) {
        if ([sub isKindOfClass:[UIImageView class]]) {
            if (sub.alpha != 0.0) sub.alpha = 0.0;
        } else if ([sub isKindOfClass:[UITextView class]]) {
            if (sub.backgroundColor != [UIColor clearColor]) {
                sub.backgroundColor = [UIColor clearColor];
            }
        }
    }

    if (!glassView) {
        glassView = [[WCLiquidGlassView alloc] initWithFrame:growTextView.frame];
        glassView.tag = kWCLInputGlassTag;
        glassView.enableShadow = YES;
        glassView.glassTintColor = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
            return (trait.userInterfaceStyle == UIUserInterfaceStyleDark)
                ? [UIColor colorWithWhite:1.0 alpha:0.06]
                : [UIColor colorWithWhite:1.0 alpha:0.14];
        }];
        [parent insertSubview:glassView belowSubview:growTextView];
    }

    if (glassView.hidden) {
        glassView.hidden = NO;
    }

    // 椭圆胶囊圆角：单行时为高度一半，多行时最大保持 20pt
    CGRect targetFrame = CGRectInset(growTextView.frame, -4.0, -1.0);
    CGFloat targetRadius = MIN(CGRectGetHeight(targetFrame) * 0.5, 20.0);

    if (!CGRectEqualToRect(glassView.frame, targetFrame) || glassView.glassCornerRadius != targetRadius) {
        glassView.frame = targetFrame;
        glassView.glassCornerRadius = targetRadius;
        [glassView setNeedsLayout];
    }
}

static void wcl_growTextLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_growTextLayoutSubviews) {
        orig_growTextLayoutSubviews(self, _cmd);
    }
    wcl_applyInputGlass(self);
}

#pragma mark - 4. 聊天气泡高通透液态玻璃 (CommonMessageCellView)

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
        glassView.glassCornerRadius = 18.0;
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

    // 极低透明度晶透配色，让聊天背景清晰透出
    BOOL isOutgoing = CGRectGetMidX(bgImageView.frame) > (CGRectGetWidth(container.bounds) * 0.5);
    static UIColor *outgoingColor = nil;
    static UIColor *incomingColor = nil;
    static dispatch_once_t colorToken;
    dispatch_once(&colorToken, ^{
        outgoingColor = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
            return (trait.userInterfaceStyle == UIUserInterfaceStyleDark)
                ? [UIColor colorWithRed:0.15 green:0.80 blue:0.42 alpha:0.16]
                : [UIColor colorWithRed:0.25 green:0.88 blue:0.46 alpha:0.15];
        }];
        incomingColor = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
            return (trait.userInterfaceStyle == UIUserInterfaceStyleDark)
                ? [UIColor colorWithWhite:1.0 alpha:0.06]
                : [UIColor colorWithWhite:1.0 alpha:0.10];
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

#pragma mark - Constructor

__attribute__((constructor))
static void wcl_initWeChatHooks(void) {
    // 1. Hook 聊天气泡
    Class msgCls = NSClassFromString(@"CommonMessageCellView");
    if (msgCls) {
        SEL sel = @selector(layoutSubviews);
        Method m = class_getInstanceMethod(msgCls, sel);
        if (m) {
            orig_msgLayoutSubviews = (void (*)(id, SEL))method_getImplementation(m);
            if (!class_addMethod(msgCls, sel, (IMP)wcl_msgLayoutSubviews, method_getTypeEncoding(m))) {
                method_setImplementation(m, (IMP)wcl_msgLayoutSubviews);
            }
        }
    }

    // 2. Hook 聊天输入框
    Class inputCls = NSClassFromString(@"MMGrowTextView");
    if (inputCls) {
        SEL sel = @selector(layoutSubviews);
        Method m = class_getInstanceMethod(inputCls, sel);
        if (m) {
            orig_growTextLayoutSubviews = (void (*)(id, SEL))method_getImplementation(m);
            if (!class_addMethod(inputCls, sel, (IMP)wcl_growTextLayoutSubviews, method_getTypeEncoding(m))) {
                method_setImplementation(m, (IMP)wcl_growTextLayoutSubviews);
            }
        }
    }
}
