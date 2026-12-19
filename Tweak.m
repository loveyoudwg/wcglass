#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

#pragma mark - 液态玻璃 / 毛玻璃底栏背景视图 (iOS 16+)

@interface WCDTabBarGlassView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) CAShapeLayer *borderLayer;
@property (nonatomic, assign) CGFloat glassCornerRadius;
@property (nonatomic, assign) CGFloat appliedCornerRadius;
@property (nonatomic, assign) BOOL usesNativeGlassEffect;
- (void)updateGlassAppearance;
@end

@implementation WCDTabBarGlassView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;

        // 动态检测 iOS 26+ 原生 UIGlassEffect，iOS 16~18 自动回退到系统毛玻璃
        UIVisualEffect *effect = nil;
        Class glassEffectClass = NSClassFromString(@"UIGlassEffect");
        SEL effectSel = NSSelectorFromString(@"effectWithStyle:");
        if (glassEffectClass && [glassEffectClass respondsToSelector:effectSel]) {
            effect = ((id (*)(id, SEL, NSInteger))objc_msgSend)(glassEffectClass, effectSel, 0);
            self.usesNativeGlassEffect = (effect != nil);
        }
        if (!effect) {
            effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial];
            self.usesNativeGlassEffect = NO;
        }

        _blurView = [[UIVisualEffectView alloc] initWithEffect:effect];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        _tintOverlay = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlay.userInteractionEnabled = NO;
        [_blurView.contentView addSubview:_tintOverlay];

        _borderLayer = [CAShapeLayer layer];
        _borderLayer.fillColor = [UIColor clearColor].CGColor;
        [self.layer addSublayer:_borderLayer];

        // iOS 17+ 使用新版 Trait 监听，iOS 16 使用 traitCollectionDidChange:
        if (@available(iOS 17.0, *)) {
            __weak typeof(self) weakSelf = self;
            [self registerForTraitChanges:@[[UITraitUserInterfaceStyle class]]
                              withHandler:^(__kindof id<UITraitEnvironment> traitEnvironment, UITraitCollection *previousCollection) {
                [weakSelf updateGlassAppearance];
            }];
        }

        [self updateGlassAppearance];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGRectIsEmpty(self.bounds)) return;

    self.blurView.frame = self.bounds;
    self.tintOverlay.frame = self.blurView.bounds;

    CGFloat radius = self.glassCornerRadius > 0 ? self.glassCornerRadius : CGRectGetHeight(self.bounds) * 0.5;
    if (fabs(radius - self.appliedCornerRadius) > 0.01) {
        self.appliedCornerRadius = radius;
        self.blurView.layer.cornerRadius = radius;
    }

    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius];
    self.borderLayer.path = path.CGPath;
    self.borderLayer.lineWidth = 1.0 / [UIScreen mainScreen].scale;
    self.layer.shadowPath = path.CGPath;
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-implementations"
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 17.0, *)) {
        return;
    }
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateGlassAppearance];
    }
}
#pragma clang diagnostic pop

- (void)updateGlassAppearance {
    BOOL isDark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    if (!self.usesNativeGlassEffect) {
        self.tintOverlay.backgroundColor = isDark
            ? [UIColor colorWithWhite:0.15 alpha:0.25]
            : [UIColor colorWithWhite:1.0 alpha:0.35];
    } else {
        self.tintOverlay.backgroundColor = [UIColor clearColor];
    }

    self.borderLayer.strokeColor = isDark
        ? [UIColor colorWithWhite:1.0 alpha:0.18].CGColor
        : [UIColor colorWithWhite:1.0 alpha:0.55].CGColor;

    self.layer.shadowColor = [UIColor blackColor].CGColor;
    self.layer.shadowOpacity = isDark ? 0.35f : 0.12f;
    self.layer.shadowRadius = 12.0;
    self.layer.shadowOffset = CGSizeMake(0, 4);
}

@end

#pragma mark - Runtime Hook 逻辑 (无 Substrate 依赖，适配巨魔注入)

static const NSInteger kWCDTabBarGlassTag = 0x57434401;

static void (*orig_MMTabBar_layoutSubviews)(id, SEL) = NULL;
static void (*orig_MMTabBar_setSelectedItem)(id, SEL, UITabBarItem *) = NULL;

// 1. 通用类方法返回 YES
static BOOL wcd_returnYES(id self, SEL _cmd) {
    return YES;
}

// 2. MMTabBar layoutSubviews
static void wcd_MMTabBar_layoutSubviews(UITabBar *self, SEL _cmd) {
    if (orig_MMTabBar_layoutSubviews) {
        orig_MMTabBar_layoutSubviews(self, _cmd);
    }
    if (CGRectIsEmpty(self.bounds)) return;

    // 隐藏原生背景 (_UIBarBackground) 与顶部分割线
    for (UIView *subview in self.subviews) {
        NSString *clsName = NSStringFromClass([subview class]);
        if ([clsName isEqualToString:@"_UIBarBackground"]) {
            subview.hidden = YES;
            subview.alpha = 0.0;
        }
    }

    // 创建或获取悬浮液态玻璃背景视图
    WCDTabBarGlassView *glassView = (WCDTabBarGlassView *)[self viewWithTag:kWCDTabBarGlassTag];
    if (!glassView) {
        glassView = [[WCDTabBarGlassView alloc] initWithFrame:CGRectZero];
        glassView.tag = kWCDTabBarGlassTag;
        [self insertSubview:glassView atIndex:0];
    }

    CGFloat bottomInset = self.safeAreaInsets.bottom;
    CGFloat barHeight = 56.0;
    CGFloat horizontalMargin = 16.0;
    CGFloat y = CGRectGetHeight(self.bounds) - bottomInset - barHeight - (bottomInset > 0 ? 0.0 : 8.0);
    CGRect glassFrame = CGRectMake(horizontalMargin,
                                   MAX(0, y),
                                   MAX(0, CGRectGetWidth(self.bounds) - horizontalMargin * 2.0),
                                   barHeight);

    glassView.frame = glassFrame;
    glassView.glassCornerRadius = barHeight * 0.5;
    [self sendSubviewToBack:glassView];

    // 收集并按 X 坐标排序 Tab 按钮 (兼容微信 8.0.80+ 的 MMTabBarItemView 与系统 UITabBarButton)
    NSMutableArray<UIView *> *tabButtons = [NSMutableArray array];
    for (UIView *subview in self.subviews) {
        NSString *clsName = NSStringFromClass([subview class]);
        if ([clsName isEqualToString:@"UITabBarButton"] || [clsName isEqualToString:@"MMTabBarItemView"]) {
            [tabButtons addObject:subview];
        }
    }

    [tabButtons sortUsingComparator:^NSComparisonResult(UIView *v1, UIView *v2) {
        return [@(CGRectGetMinX(v1.frame)) compare:@(CGRectGetMinX(v2.frame))];
    }];

    if (tabButtons.count > 0) {
        CGFloat itemWidth = CGRectGetWidth(glassFrame) / (CGFloat)tabButtons.count;
        for (NSUInteger i = 0; i < tabButtons.count; i++) {
            UIView *btn = tabButtons[i];
            btn.frame = CGRectMake(CGRectGetMinX(glassFrame) + i * itemWidth,
                                   CGRectGetMinY(glassFrame),
                                   itemWidth,
                                   barHeight);
        }
    }
}

// 3. MMTabBar setSelectedItem:
static void wcd_MMTabBar_setSelectedItem(UITabBar *self, SEL _cmd, UITabBarItem *selectedItem) {
    if (orig_MMTabBar_setSelectedItem) {
        orig_MMTabBar_setSelectedItem(self, _cmd, selectedItem);
    }
    [UIView animateWithDuration:0.35
                          delay:0
         usingSpringWithDamping:0.82
          initialSpringVelocity:0.5
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        [self setNeedsLayout];
        [self layoutIfNeeded];
    } completion:nil];
}

#pragma mark - 安全 Swizzle 工具

static void WCDHookClassMethodReturnYES(const char *className, const char *selName) {
    Class cls = objc_getClass(className);
    if (!cls) return;
    SEL sel = sel_registerName(selName);
    Method method = class_getClassMethod(cls, sel);
    if (method) {
        method_setImplementation(method, (IMP)wcd_returnYES);
    }
}

static void WCDHookInstanceMethod(const char *className, const char *selName, IMP newIMP, IMP *origIMP) {
    Class cls = objc_getClass(className);
    if (!cls) return;
    SEL sel = sel_registerName(selName);
    Method method = class_getInstanceMethod(cls, sel);
    if (method) {
        *origIMP = method_setImplementation(method, newIMP);
    }
}

#pragma mark - 动态库入口 (巨魔注入自动执行)

__attribute__((constructor))
static void WCDTabBarInit(void) {
    @autoreleasepool {
        // 开启微信内置液态玻璃与自定义底栏开关 (适配微信 8.0.80+)
        WCDHookClassMethodReturnYES("WCUIConfig", "isLiquidGlassRedesignEnabled");
        WCDHookClassMethodReturnYES("WCUIConfig", "isCustomTabBarEnabled");
        WCDHookClassMethodReturnYES("WCLiquidGlassRedesignState", "enabled");

        // Hook 主页底栏布局与切换动画
        WCDHookInstanceMethod("MMTabBar",
                              "layoutSubviews",
                              (IMP)wcd_MMTabBar_layoutSubviews,
                              (IMP *)&orig_MMTabBar_layoutSubviews);

        WCDHookInstanceMethod("MMTabBar",
                              "setSelectedItem:",
                              (IMP)wcd_MMTabBar_setSelectedItem,
                              (IMP *)&orig_MMTabBar_setSelectedItem);
    }
}
