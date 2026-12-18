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
- (void)
