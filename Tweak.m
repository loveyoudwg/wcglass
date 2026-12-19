#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

#pragma mark - 液态玻璃 / 毛玻璃底栏背景视图 (含外边框与选中滑块)

@interface WCDTabBarGlassView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) UIView *selectionIndicator;
@property (nonatomic, strong) CAShapeLayer *borderLayer;
@property (nonatomic, assign) CGFloat glassCornerRadius;
@property (nonatomic, assign) CGFloat appliedCornerRadius;
@property (nonatomic, assign) BOOL usesNativeGlassEffect;
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, assign) NSInteger itemCount;
- (void)updateGlassAppearance;
- (void)updateIndicatorForIndex:(NSInteger)index count:(NSInteger)count animated:(BOOL)animated;
@end

@implementation WCDTabBarGlassView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;
        _selectedIndex = 0;
        _itemCount = 4;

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

        // 选中跟随阴影胶囊
        _selectionIndicator = [[UIView alloc] initWithFrame:CGRectZero];
        _selectionIndicator.userInteractionEnabled = NO;
        _selectionIndicator.layer.cornerCurve = kCACornerCurveContinuous;
        [_blurView.contentView addSubview:_selectionIndicator];

        // 外边框图层（置于最上层，防止被毛玻璃遮挡）
        _borderLayer = [CAShapeLayer layer];
        _borderLayer.fillColor = [UIColor clearColor].CGColor;
        _borderLayer.zPosition = 100;
        [self.layer addSublayer:_borderLayer];

        // 适配 iOS 16 / iOS 17+ 深浅色切换监听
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

    // 绘制清晰的外边框路径（向内收缩 0.5pt 避免边缘被截断）
    CGRect borderRect = CGRectInset(self.bounds, 0.5, 0.5);
    UIBezierPath *borderPath = [UIBezierPath bezierPathWithRoundedRect:borderRect cornerRadius:MAX(0, radius - 0.5)];
    self.borderLayer.frame = self.bounds;
    self.borderLayer.path = borderPath.CGPath;
    self.borderLayer.lineWidth = 1.0;

    // 底部悬浮投影路径
    UIBezierPath *shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius];
    self.layer.shadowPath = shadowPath.CGPath;

    // 同步滑块位置
    [self updateIndicatorForIndex:self.selectedIndex count:self.itemCount animated:NO];
}

- (void)updateIndicatorForIndex:(NSInteger)index count:(NSInteger)count animated:(BOOL)animated {
    if (count <= 0 || CGRectIsEmpty(self.bounds)) return;
    if (index < 0 || index >= count) index = 0;

    self.selectedIndex = index;
    self.itemCount = count;

    CGFloat insetX = 4.0;
    CGFloat insetY = 4.0;
    CGFloat itemWidth = CGRectGetWidth(self.bounds) / (CGFloat)count;
    CGRect targetFrame = CGRectMake(index * itemWidth + insetX,
                                    insetY,
                                    MAX(0, itemWidth - insetX * 2.0),
                                    MAX(0, CGRectGetHeight(self.bounds) - insetY * 2.0));
    CGFloat indicatorRadius = CGRectGetHeight(targetFrame) * 0.5;

    void (^applyFrame)(void) = ^{
        self.selectionIndicator.frame = targetFrame;
        self.selectionIndicator.layer.cornerRadius = indicatorRadius;
        self.selectionIndicator.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.selectionIndicator.bounds
                                                                              cornerRadius:indicatorRadius].CGPath;
    };

    if (animated) {
        [UIView animateWithDuration:0.38
                              delay:0
             usingSpringWithDamping:0.80
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                         animations:applyFrame
                         completion:nil];
    } else {
        applyFrame();
    }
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

    // 底栏整体半透明底色
    if (!self.usesNativeGlassEffect) {
        self.tintOverlay.backgroundColor = isDark
            ? [UIColor colorWithWhite:0.12 alpha:0.35]
            : [UIColor colorWithWhite:0.96 alpha:0.45];
    } else {
        self.tintOverlay.backgroundColor = [UIColor clearColor];
    }

    // 清晰可见的胶囊外边框
    self.borderLayer.strokeColor = isDark
        ? [UIColor colorWithWhite:1.0 alpha:0.25].CGColor
        : [UIColor colorWithWhite:1.0 alpha:0.85].CGColor;

    // 悬浮底栏整体外投影
    self.layer.shadowColor = [UIColor blackColor].CGColor;
    self.layer.shadowOpacity = isDark ? 0.40f : 0.16f;
    self.layer.shadowRadius = 14.0;
    self.layer.shadowOffset = CGSizeMake(0, 6);

    // 选中跟随滑块（阴影胶囊）外观
    self.selectionIndicator.backgroundColor = isDark
        ? [UIColor colorWithWhite:1.0 alpha:0.16]
        : [UIColor colorWithWhite:0.0 alpha:0.08];
    self.selectionIndicator.layer.shadowColor = [UIColor blackColor].CGColor;
    self.selectionIndicator.layer.shadowOpacity = isDark ? 0.28f : 0.10f;
    self.selectionIndicator.layer.shadowRadius = 6.0;
    self.selectionIndicator.layer.shadowOffset = CGSizeMake(0, 2);
}

@end

#pragma mark - Runtime Hook 逻辑 (纯 Runtime，适配 iOS 16+ / 微信 8.0.80+ / 巨魔注入)

static const NSInteger kWCDTabBarGlassTag = 0x57434401;

static void (*orig_MMTabBar_layoutSubviews)(id, SEL) = NULL;
static void (*orig_MMTabBar_setSelectedItem)(id, SEL, UITabBarItem *) = NULL;

static BOOL wcd_returnYES(id self, SEL _cmd) {
    return YES;
}

static NSInteger wcd_currentSelectedIndex(UITabBar *tabBar) {
    if (!tabBar.selectedItem || tabBar.items.count == 0) return 0;
    NSUInteger idx = [tabBar.items indexOfObject:tabBar.selectedItem];
    return (idx == NSNotFound) ? 0 : (NSInteger)idx;
}

static void wcd_MMTabBar_layoutSubviews(UITabBar *self, SEL _cmd) {
    if (orig_MMTabBar_layoutSubviews) {
        orig_MMTabBar_layoutSubviews(self, _cmd);
    }
    if (CGRectIsEmpty(self.bounds)) return;

    // 隐藏原生背景 (_UIBarBackground)
    for (UIView *subview in self.subviews) {
        NSString *clsName = NSStringFromClass([subview class]);
        if ([clsName isEqualToString:@"_UIBarBackground"]) {
            subview.hidden = YES;
            subview.alpha = 0.0;
        }
    }

    // 获取或创建液态玻璃底栏视图
    WCDTabBarGlassView *glassView = (WCDTabBarGlassView *)[self viewWithTag:kWCDTabBarGlassTag];
    if (!glassView) {
        glassView = [[WCDTabBarGlassView alloc] initWithFrame:CGRectZero];
        glassView.tag = kWCDTabBarGlassTag;
        [self insertSubview:glassView atIndex:0];
    }

    // 悬浮胶囊尺寸（贴合参考图比例）
    CGFloat bottomInset = self.safeAreaInsets.bottom;
    CGFloat barHeight = 58.0;
    CGFloat horizontalMargin = 16.0;
    CGFloat y = CGRectGetHeight(self.bounds) - bottomInset - barHeight - (bottomInset > 0 ? 0.0 : 8.0);
    CGRect glassFrame = CGRectMake(horizontalMargin,
                                   MAX(0, y),
                                   MAX(0, CGRectGetWidth(self.bounds) - horizontalMargin * 2.0),
                                   barHeight);

    glassView.frame = glassFrame;
    glassView.glassCornerRadius = barHeight * 0.5;
    [self sendSubviewToBack:glassView];

    // 收集并按 X 坐标排序 Tab 按钮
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

    NSInteger count = tabButtons.count > 0 ? (NSInteger)tabButtons.count : (NSInteger)self.items.count;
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

    // 布局时同步选中滑块位置（无动画，防止初始跳动）
    [glassView updateIndicatorForIndex:wcd_currentSelectedIndex(self) count:count animated:NO];
}

static void wcd_MMTabBar_setSelectedItem(UITabBar *self, SEL _cmd, UITabBarItem *selectedItem) {
    if (orig_MMTabBar_setSelectedItem) {
        orig_MMTabBar_setSelectedItem(self, _cmd, selectedItem);
    }

    // 切换 Tab 时，选中阴影胶囊平滑弹性滑动
    WCDTabBarGlassView *glassView = (WCDTabBarGlassView *)[self viewWithTag:kWCDTabBarGlassTag];
    if (glassView) {
        NSInteger count = (NSInteger)self.items.count;
        NSInteger idx = wcd_currentSelectedIndex(self);
        [glassView updateIndicatorForIndex:idx count:(count > 0 ? count : 4) animated:YES];
    }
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

#pragma mark - 动态库入口

__attribute__((constructor))
static void WCDTabBarInit(void) {
    @autoreleasepool {
        WCDHookClassMethodReturnYES("WCUIConfig", "isLiquidGlassRedesignEnabled");
        WCDHookClassMethodReturnYES("WCUIConfig", "isCustomTabBarEnabled");
        WCDHookClassMethodReturnYES("WCLiquidGlassRedesignState", "enabled");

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
