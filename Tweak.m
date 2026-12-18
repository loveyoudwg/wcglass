#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static NSString *const kWCLEnabledKey = @"WCL_BottomGlass_Enabled";
static NSString *const kWCLFloatingKey = @"WCL_BottomGlass_Floating";
static const NSInteger kWCLGlassViewTag = 952716;

#pragma mark - Settings Helper

static BOOL wcl_isEnabled(void) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if ([ud objectForKey:kWCLEnabledKey] == nil) {
        return YES; // 默认开启
    }
    return [ud boolForKey:kWCLEnabledKey];
}

static BOOL wcl_isFloating(void) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if ([ud objectForKey:kWCLFloatingKey] == nil) {
        return YES; // 默认悬浮胶囊样式
    }
    return [ud boolForKey:kWCLFloatingKey];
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

#pragma mark - Liquid Glass View

@interface WCLiquidGlassView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) CAGradientLayer *specularLayer;
@property (nonatomic, strong) CAShapeLayer *rimBorderLayer;
@end

@implementation WCLiquidGlassView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];

        // 外层柔和投影，增强悬浮液态感
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.16;
        self.layer.shadowOffset = CGSizeMake(0, 6);
        self.layer.shadowRadius = 14;

        // 1. 基础超薄毛玻璃层
        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        // 2. 表面高光反射渐变层（模拟玻璃折射光泽）
        _specularLayer = [CAGradientLayer layer];
        _specularLayer.colors = @[
            (id)[UIColor colorWithWhite:1.0 alpha:0.32].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.06].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.02].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.18].CGColor
        ];
        _specularLayer.locations = @[@0.0, @0.28, @0.75, @1.0];
        _specularLayer.startPoint = CGPointMake(0.1, 0.0);
        _specularLayer.endPoint = CGPointMake(0.9, 1.0);
        [_blurView.contentView.layer addSublayer:_specularLayer];

        // 3. 边缘微光描边
        _rimBorderLayer = [CAShapeLayer layer];
        _rimBorderLayer.fillColor = [UIColor clearColor].CGColor;
        _rimBorderLayer.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.45].CGColor;
        _rimBorderLayer.lineWidth = 0.8;
        [_blurView.contentView.layer addSublayer:_rimBorderLayer];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat radius = wcl_isFloating() ? MIN(self.bounds.size.height * 0.5, 28.0) : 0.0;
    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = radius;

    self.specularLayer.frame = self.blurView.bounds;

    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.blurView.bounds, 0.4, 0.4)
                                                    cornerRadius:radius];
    self.rimBorderLayer.path = path.CGPath;
    self.rimBorderLayer.frame = self.blurView.bounds;

    self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius].CGPath;
}

@end

#pragma mark - UITabBar Hook

@interface UITabBar (WCLiquidGlass)
- (void)wcl_applyLiquidGlass;
- (void)wcl_handleLongPress:(UILongPressGestureRecognizer *)gesture;
@end

@implementation UITabBar (WCLiquidGlass)

+ (void)load {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class cls = [UITabBar class];
        SEL origSel = @selector(layoutSubviews);
        SEL swizSel = @selector(wcl_layoutSubviews);

        Method origMethod = class_getInstanceMethod(cls, origSel);
        Method swizMethod = class_getInstanceMethod(cls, swizSel);

        if (origMethod && swizMethod) {
            method_exchangeImplementations(origMethod, swizMethod);
        }
    });
}

- (void)wcl_layoutSubviews {
    [self wcl_layoutSubviews];
    [self wcl_applyLiquidGlass];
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

- (void)wcl_applyLiquidGlass {
    [self wcl_setupGestureIfNeeded];

    WCLiquidGlassView *glassView = (WCLiquidGlassView *)[self viewWithTag:kWCLGlassViewTag];
    BOOL enabled = wcl_isEnabled();

    // 控制微信/系统原生底栏背景显隐
    for (UIView *sub in self.subviews) {
        NSString *clsName = NSStringFromClass([sub class]);
        if ([clsName containsString:@"BarBackground"] || [clsName containsString:@"Backdrop"]) {
            sub.hidden = enabled;
        }
    }

    if (!enabled) {
        glassView.hidden = YES;
        return;
    }

    self.backgroundColor = [UIColor clearColor];
    self.backgroundImage = [UIImage new];
    self.shadowImage = [UIImage new];

    if (!glassView) {
        glassView = [[WCLiquidGlassView alloc] initWithFrame:self.bounds];
        glassView.tag = kWCLGlassViewTag;
        [self insertSubview:glassView atIndex:0];
    }

    glassView.hidden = NO;

    if (wcl_isFloating()) {
        CGFloat safeBottom = self.safeAreaInsets.bottom;
        CGFloat barHeight = 52.0;
        CGFloat y = (safeBottom > 0) ? 2.0 : (self.bounds.size.height - barHeight) * 0.5;
        glassView.frame = CGRectMake(14.0, y, self.bounds.size.width - 28.0, barHeight);
    } else {
        glassView.frame = self.bounds;
    }

    [self sendSubviewToBack:glassView];
    [glassView setNeedsLayout];
}

- (void)wcl_handleLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) return;

    UIViewController *topVC = wcl_topViewController();
    if (!topVC) return;

    BOOL enabled = wcl_isEnabled();
    BOOL floating = wcl_isFloating();

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"液态玻璃底栏设置"
                                                                   message:@"长按微信底栏可随时呼出此菜单"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];

    NSString *toggleTitle = enabled ? @"关闭底栏液态玻璃" : @"开启底栏液态玻璃";
    [alert addAction:[UIAlertAction actionWithTitle:toggleTitle
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction * _Nonnull action) {
        [[NSUserDefaults standardUserDefaults] setBool:!enabled forKey:kWCLEnabledKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }]];

    NSString *styleTitle = floating ? @"切换为：贴底通栏样式" : @"切换为：悬浮胶囊样式";
    [alert addAction:[UIAlertAction actionWithTitle:styleTitle
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction * _Nonnull action) {
        [[NSUserDefaults standardUserDefaults] setBool:!floating forKey:kWCLFloatingKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];

    [topVC presentViewController:alert animated:YES completion:nil];
}

@end
