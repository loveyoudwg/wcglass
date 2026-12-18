#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

#pragma mark - Preference Keys

static NSString *const kWCLTabEnabledKey       = @"WCL_TabGlass_Enabled";
static NSString *const kWCLHideOrigTabBgKey    = @"WCL_TabHideOrigBg_Enabled";
static NSString *const kWCLTabFloatingKey      = @"WCL_TabFloating_Enabled";
static NSString *const kWCLInputEnabledKey     = @"WCL_InputGlass_Enabled";
static NSString *const kWCLBubbleEnabledKey    = @"WCL_BubbleGlass_Enabled";

static NSString *const kWCLBubbleAlphaKey      = @"WCL_Bubble_Alpha";
static NSString *const kWCLBubbleRefractKey    = @"WCL_Bubble_Refraction";
static NSString *const kWCLBubbleRadiusKey     = @"WCL_Bubble_Radius";
static NSString *const kWCLBubbleOutColorKey   = @"WCL_Bubble_OutColorIdx";
static NSString *const kWCLBubbleInColorKey    = @"WCL_Bubble_InColorIdx";

static NSString *const kWCLSettingsChangedNote = @"WCLiquidGlassSettingsDidChange";

static const NSInteger kWCLTabGlassTag    = 952716;
static const NSInteger kWCLInputGlassTag  = 952719;
static const NSInteger kWCLBubbleGlassTag = 952718;

#pragma mark - Settings Helper

static BOOL wcl_bool(NSString *key, BOOL def) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    return ([ud objectForKey:key] == nil) ? def : [ud boolForKey:key];
}

static CGFloat wcl_float(NSString *key, CGFloat def) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    return ([ud objectForKey:key] == nil) ? def : (CGFloat)[ud doubleForKey:key];
}

static NSInteger wcl_int(NSString *key, NSInteger def) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    return ([ud objectForKey:key] == nil) ? def : [ud integerForKey:key];
}

static void wcl_notifyChanged(void) {
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:kWCLSettingsChangedNote object:nil];
}

static UIImage *wcl_clearImage(void) {
    static UIImage *img = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ img = [UIImage new]; });
    return img;
}

static UIColor *wcl_presetColor(NSInteger index, BOOL isOutgoing, CGFloat alpha) {
    return [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
        BOOL dark = (trait.userInterfaceStyle == UIUserInterfaceStyleDark);
        if (isOutgoing) {
            switch (index) {
                case 1: return [UIColor colorWithRed:0.16 green:0.58 blue:0.98 alpha:alpha]; // 冰川蓝
                case 2: return [UIColor colorWithRed:0.62 green:0.38 blue:0.96 alpha:alpha]; // 琥珀紫
                case 3: return [UIColor colorWithRed:0.96 green:0.42 blue:0.62 alpha:alpha]; // 玫瑰粉
                case 4: return [UIColor colorWithWhite:(dark ? 0.95 : 1.0) alpha:alpha];     // 极简白
                default: // 0: 微信绿
                    return dark ? [UIColor colorWithRed:0.16 green:0.78 blue:0.42 alpha:alpha]
                                : [UIColor colorWithRed:0.26 green:0.86 blue:0.46 alpha:alpha];
            }
        } else {
            switch (index) {
                case 1: return [UIColor colorWithRed:0.20 green:0.62 blue:0.98 alpha:alpha]; // 淡蓝
                case 2: return [UIColor colorWithRed:0.96 green:0.68 blue:0.26 alpha:alpha]; // 暖金
                case 3: return [UIColor colorWithWhite:0.50 alpha:alpha];                   // 烟熏灰
                default: // 0: 自适应通透
                    return dark ? [UIColor colorWithWhite:1.0 alpha:alpha * 0.7]
                                : [UIColor colorWithWhite:1.0 alpha:alpha];
            }
        }
    }];
}

static UIViewController *wcl_topViewController(void) {
    UIWindow *keyWindow = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive &&
            [scene isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *window in ((UIWindowScene *)scene).windows) {
                if (window.isKeyWindow) { keyWindow = window; break; }
            }
        }
    }
    UIViewController *topVC = keyWindow.rootViewController;
    while (topVC.presentedViewController) { topVC = topVC.presentedViewController; }
    return topVC;
}

#pragma mark - Liquid Glass Core View (参考 WCDFauxGlassView + 折射高光)

@interface WCLiquidGlassView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) CAGradientLayer *topGlossLayer;
@property (nonatomic, strong) CAGradientLayer *refractionBorderGradient;
@property (nonatomic, strong) CAShapeLayer *refractionBorderMask;
@property (nonatomic, assign) CGFloat glassCornerRadius;
@property (nonatomic, assign) CGFloat refractionStrength; // 0.0 ~ 1.0
@property (nonatomic, assign) BOOL enableShadow;
@property (nonatomic, strong) UIColor *glassTintColor;
- (void)refreshAppearance;
@end

@implementation WCLiquidGlassView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        _glassCornerRadius = 18.0;
        _refractionStrength = 0.70;
        _enableShadow = YES;

        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        _tintOverlay = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlay.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
        [_blurView.contentView addSubview:_tintOverlay];

        // 顶部液态反光带
        _topGlossLayer = [CAGradientLayer layer];
        _topGlossLayer.locations = @[@0.0, @0.38, @1.0];
        _topGlossLayer.startPoint = CGPointMake(0.5, 0.0);
        _topGlossLayer.endPoint = CGPointMake(0.5, 0.58);
        [_blurView.contentView.layer addSublayer:_topGlossLayer];

        // 边缘光学折射渐变描边
        _refractionBorderGradient = [CAGradientLayer layer];
        _refractionBorderGradient.locations = @[@0.0, @0.32, @0.68, @1.0];
        _refractionBorderGradient.startPoint = CGPointMake(0.0, 0.0);
        _refractionBorderGradient.endPoint = CGPointMake(1.0, 1.0);

        _refractionBorderMask = [CAShapeLayer layer];
        _refractionBorderMask.fillColor = [UIColor clearColor].CGColor;
        _refractionBorderMask.strokeColor = [UIColor whiteColor].CGColor;
        _refractionBorderGradient.mask = _refractionBorderMask;
        [_blurView.contentView.layer addSublayer:_refractionBorderGradient];

        [self refreshAppearance];
    }
    return self;
}

- (void)setGlassTintColor:(UIColor *)glassTintColor {
    _glassTintColor = glassTintColor;
    self.tintOverlay.backgroundColor = glassTintColor ?: [UIColor colorWithWhite:1.0 alpha:0.08];
}

- (void)setRefractionStrength:(CGFloat)refractionStrength {
    _refractionStrength = MAX(0.0, MIN(1.0, refractionStrength));
    [self refreshAppearance];
}

- (void)refreshAppearance {
    CGFloat r = self.refractionStrength;
    self.topGlossLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.45 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.10 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];
    self.refractionBorderGradient.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.88 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.18 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.06 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.65 * r].CGColor
    ];
    self.refractionBorderMask.lineWidth = 0.8 + 0.9 * r;
}

// 剥离 iOS 16 原生模糊自带的乳白雾面层，保留纯通透模糊
- (void)wcl_stripMilkyLayer {
    for (UIView *sub in self.blurView.subviews) {
        if ([NSStringFromClass([sub class]) containsString:@"VisualEffectSubview"]) {
            if (sub.alpha > 0.10) sub.alpha = 0.08;
        }
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self wcl_stripMilkyLayer];

    CGFloat radius = self.glassCornerRadius;
    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = radius;
    self.tintOverlay.frame = self.blurView.bounds;
    self.topGlossLayer.frame = self.blurView.bounds;
    self.refractionBorderGradient.frame = self.blurView.bounds;
    self.refractionBorderMask.frame = self.blurView.bounds;

    if (radius > 0.0) {
        CGFloat inset = self.refractionBorderMask.lineWidth * 0.5;
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.blurView.bounds, inset, inset)
                                                        cornerRadius:radius];
        self.refractionBorderMask.path = path.CGPath;
    } else {
        UIBezierPath *line = [UIBezierPath bezierPath];
        [line moveToPoint:CGPointMake(0, 0.5)];
        [line addLineToPoint:CGPointMake(self.bounds.size.width, 0.5)];
        self.refractionBorderMask.path = line.CGPath;
    }

    if (self.enableShadow && radius > 0.0) {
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

#pragma mark - Settings ViewController (可视化设置面板)

@interface WCLGlassSettingsViewController : UITableViewController
@end

@implementation WCLGlassSettingsViewController

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"液态玻璃设置";
    if (self.presentingViewController) {
        self.navigationItem.rightBarButtonItem =
            [[UIBarButtonItem alloc] initWithTitle:@"完成"
                                             style:UIBarButtonItemStyleDone
                                            target:self
                                            action:@selector(wcl_close)];
    }
}

- (void)wcl_close {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 3;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"底栏与输入框（参考 WeChatStyle）";
    if (section == 1) return @"聊天气泡（参考 液态玻璃 2.0.1）";
    return @"气泡颜色预设";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 2) return @"调整参数后返回聊天界面或滑动即可实时生效；长按微信底栏 1.2 秒也可随时呼出本页面。";
    return nil;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 4;
    if (section == 1) return 4;
    return 2;
}

- (UITableViewCell *)wcl_switchCell:(NSString *)title key:(NSString *)key def:(BOOL)def tag:(NSInteger)tag {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.textLabel.text = title;
    UISwitch *sw = [[UISwitch alloc] init];
    sw.on = wcl_bool(key, def);
    sw.tag = tag;
    [sw addTarget:self action:@selector(wcl_switchChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = sw;
    return cell;
}

- (UITableViewCell *)wcl_sliderCell:(NSString *)title min:(float)min max:(float)max val:(float)val tag:(NSInteger)tag {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.textLabel.text = title;

    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 150, 30)];
    slider.minimumValue = min;
    slider.maximumValue = max;
    slider.value = val;
    slider.tag = tag;
    [slider addTarget:self action:@selector(wcl_sliderChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = slider;
    return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        if (indexPath.row == 0) return [self wcl_switchCell:@"底栏液态玻璃" key:kWCLTabEnabledKey def:YES tag:100];
        if (indexPath.row == 1) return [self wcl_switchCell:@"隐藏原微信底栏背景" key:kWCLHideOrigTabBgKey def:YES tag:101];
        if (indexPath.row == 2) return [self wcl_switchCell:@"底栏悬浮胶囊样式" key:kWCLTabFloatingKey def:YES tag:102];
        return [self wcl_switchCell:@"聊天输入框椭圆液态玻璃" key:kWCLInputEnabledKey def:YES tag:103];
    }
    if (indexPath.section == 1) {
        if (indexPath.row == 0) return [self wcl_switchCell:@"聊天气泡液态玻璃" key:kWCLBubbleEnabledKey def:YES tag:104];
        if (indexPath.row == 1) {
            CGFloat v = wcl_float(kWCLBubbleAlphaKey, 0.16);
            return [self wcl_sliderCell:[NSString stringWithFormat:@"气泡透明度 (%.2f)", v] min:0.05 max:0.60 val:(float)v tag:200];
        }
        if (indexPath.row == 2) {
            CGFloat v = wcl_float(kWCLBubbleRefractKey, 0.75);
            return [self wcl_sliderCell:[NSString stringWithFormat:@"气泡折射率 (%.2f)", v] min:0.0 max:1.0 val:(float)v tag:201];
        }
        CGFloat v = wcl_float(kWCLBubbleRadiusKey, 18.0);
        return [self wcl_sliderCell:[NSString stringWithFormat:@"气泡圆角 (%.0f)", v] min:10.0 max:24.0 val:(float)v tag:202];
    }

    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    NSArray *items = (indexPath.row == 0)
        ? @[@"微信绿", @"冰川蓝", @"琥珀紫", @"玫瑰粉", @"极简白"]
        : @[@"自适应", @"淡蓝", @"暖金", @"烟熏灰"];
    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:items];
    seg.selectedSegmentIndex = wcl_int(indexPath.row == 0 ? kWCLBubbleOutColorKey : kWCLBubbleInColorKey, 0);
    seg.tag = (indexPath.row == 0) ? 300 : 301;
    [seg addTarget:self action:@selector(wcl_segChanged:) forControlEvents:UIControlEventValueChanged];
    cell.textLabel.text = (indexPath.row == 0) ? @"发出" : @"接收";
    cell.accessoryView = seg;
    return cell;
}

- (void)wcl_switchChanged:(UISwitch *)sw {
    NSArray *keys = @[kWCLTabEnabledKey, kWCLHideOrigTabBgKey, kWCLTabFloatingKey, kWCLInputEnabledKey, kWCLBubbleEnabledKey];
    NSInteger idx = sw.tag - 100;
    if (idx >= 0 && idx < (NSInteger)keys.count) {
        [[NSUserDefaults standardUserDefaults] setBool:sw.isOn forKey:keys[idx]];
        wcl_notifyChanged();
    }
}

- (void)wcl_sliderChanged:(UISlider *)slider {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    UITableViewCell *cell = (UITableViewCell *)slider.superview;
    if (slider.tag == 200) {
        [ud setDouble:slider.value forKey:kWCLBubbleAlphaKey];
        if ([cell isKindOfClass:[UITableViewCell class]]) cell.textLabel.text = [NSString stringWithFormat:@"气泡透明度 (%.2f)", slider.value];
    } else if (slider.tag == 201) {
        [ud setDouble:slider.value forKey:kWCLBubbleRefractKey];
        if ([cell isKindOfClass:[UITableViewCell class]]) cell.textLabel.text = [NSString stringWithFormat:@"气泡折射率 (%.2f)", slider.value];
    } else if (slider.tag == 202) {
        [ud setDouble:slider.value forKey:kWCLBubbleRadiusKey];
        if ([cell isKindOfClass:[UITableViewCell class]]) cell.textLabel.text = [NSString stringWithFormat:@"气泡圆角 (%.0f)", slider.value];
    }
    wcl_notifyChanged();
}

- (void)wcl_segChanged:(UISegmentedControl *)seg {
    NSString *key = (seg.tag == 300) ? kWCLBubbleOutColorKey : kWCLBubbleInColorKey;
    [[NSUserDefaults standardUserDefaults] setInteger:seg.selectedSegmentIndex forKey:key];
    wcl_notifyChanged();
}

@end

#pragma mark - 1. UITabBar Hook (参考 WeChatStyle 底栏)

@interface UITabBar (WCLiquidGlass)
- (void)wcl_applyTabGlass;
@end

@implementation UITabBar (WCLiquidGlass)

+ (void)load {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Method origM = class_getInstanceMethod(self, @selector(layoutSubviews));
        Method swizM = class_getInstanceMethod(self, @selector(wcl_tabLayoutSubviews));
        if (origM && swizM) method_exchangeImplementations(origM, swizM);
    });
}

- (void)wcl_tabLayoutSubviews {
    [self wcl_tabLayoutSubviews];
    static const void *kBusyKey = &kBusyKey;
    if ([objc_getAssociatedObject(self, kBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, kBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self wcl_applyTabGlass];
    objc_setAssociatedObject(self, kBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)wcl_setupTabTools {
    static const void *kInitKey = &kInitKey;
    if (objc_getAssociatedObject(self, kInitKey)) return;
    objc_setAssociatedObject(self, kInitKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(wcl_openSettingsFromTab:)];
    lp.minimumPressDuration = 1.2;
    [self addGestureRecognizer:lp];

    __weak typeof(self) weakSelf = self;
    [[NSNotificationCenter defaultCenter] addObserverForName:kWCLSettingsChangedNote object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
        [weakSelf setNeedsLayout];
        [weakSelf layoutIfNeeded];
    }];
}

- (void)wcl_openSettingsFromTab:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    UIViewController *topVC = wcl_topViewController();
    if (!topVC || ([topVC isKindOfClass:[UINavigationController class]] && [((UINavigationController *)topVC).topViewController isKindOfClass:[WCLGlassSettingsViewController class]])) return;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[WCLGlassSettingsViewController new]];
    [topVC presentViewController:nav animated:YES completion:nil];
}

- (void)wcl_applyTabGlass {
    [self wcl_setupTabTools];

    WCLiquidGlassView *glass = (WCLiquidGlassView *)[self viewWithTag:kWCLTabGlassTag];
    BOOL enabled = wcl_bool(kWCLTabEnabledKey, YES);
    BOOL hideOrig = wcl_bool(kWCLHideOrigTabBgKey, YES);
    BOOL floating = wcl_bool(kWCLTabFloatingKey, YES);
    BOOL shouldHideBg = enabled && hideOrig;

    for (UIView *sub in self.subviews) {
        if (sub.tag == kWCLTabGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"Button"] || [cls containsString:@"Item"]) continue;
        if ([cls containsString:@"BarBackground"] || [cls containsString:@"Backdrop"] ||
            [cls containsString:@"LiquidGlassBG"] || [sub isKindOfClass:[UIImageView class]] ||
            CGRectGetWidth(sub.frame) >= CGRectGetWidth(self.bounds) - 2.0) {
            if (sub.hidden != shouldHideBg) sub.hidden = shouldHideBg;
        }
    }

    if (!enabled) {
        if (glass && !glass.hidden) glass.hidden = YES;
        return;
    }

    static const void *kAppKey = &kAppKey;
    if (!objc_getAssociatedObject(self, kAppKey)) {
        self.translucent = YES;
        self.clipsToBounds = NO;
        self.backgroundColor = [UIColor clearColor];
        self.backgroundImage = wcl_clearImage();
        self.shadowImage = wcl_clearImage();
        objc_setAssociatedObject(self, kAppKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    if (!glass) {
        glass = [[WCLiquidGlassView alloc] initWithFrame:self.bounds];
        glass.tag = kWCLTabGlassTag;
        [self insertSubview:glass atIndex:0];
    }
    if (glass.hidden) glass.hidden = NO;

    CGRect targetFrame;
    CGFloat radius;
    if (floating) {
        CGFloat barH = 52.0;
        CGFloat y = (self.safeAreaInsets.bottom > 0) ? 2.0 : (self.bounds.size.height - barH) * 0.5;
        targetFrame = CGRectMake(14.0, y, self.bounds.size.width - 28.0, barH);
        radius = barH * 0.5;
    } else {
        targetFrame = self.bounds;
        radius = 0.0;
    }

    if (!CGRectEqualToRect(glass.frame, targetFrame) || glass.glassCornerRadius != radius) {
        glass.frame = targetFrame;
        glass.glassCornerRadius = radius;
        glass.enableShadow = floating;
        [glass setNeedsLayout];
    }
    if (self.subviews.firstObject != glass) [self sendSubviewToBack:glass];
}

@end

#pragma mark - 2. 聊天输入框椭圆液态玻璃 (参考 WeChatStyle MMGrowTextView)

static void (*orig_growLayout)(id, SEL) = NULL;

static void wcl_growLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_growLayout) orig_growLayout(self, _cmd);

    UIView *parent = self.superview;
    if (!parent) return;

    WCLiquidGlassView *glass = (WCLiquidGlassView *)[parent viewWithTag:kWCLInputGlassTag];
    BOOL enabled = wcl_bool(kWCLInputEnabledKey, YES);

    if (!enabled || self.hidden || CGRectGetHeight(self.frame) < 20.0) {
        if (glass && !glass.hidden) glass.hidden = YES;
        return;
    }

    if (self.backgroundColor != [UIColor clearColor]) self.backgroundColor = [UIColor clearColor];
    for (UIView *sub in self.subviews) {
        if ([sub isKindOfClass:[UIImageView class]] && sub.alpha != 0.0) sub.alpha = 0.0;
        else if ([sub isKindOfClass:[UITextView class]] && sub.backgroundColor != [UIColor clearColor]) sub.backgroundColor = [UIColor clearColor];
    }

    if (!glass) {
        glass = [[WCLiquidGlassView alloc] initWithFrame:self.frame];
        glass.tag = kWCLInputGlassTag;
        glass.enableShadow = YES;
        glass.refractionStrength = 0.80;
        [parent insertSubview:glass belowSubview:self];
    }
    if (glass.hidden) glass.hidden = NO;

    CGRect targetFrame = CGRectInset(self.frame, -5.0, -1.0);
    CGFloat radius = MIN(CGRectGetHeight(targetFrame) * 0.5, 20.0);
    if (!CGRectEqualToRect(glass.frame, targetFrame) || glass.glassCornerRadius != radius) {
        glass.frame = targetFrame;
        glass.glassCornerRadius = radius;
        [glass setNeedsLayout];
    }
}

#pragma mark - 3. 聊天气泡高通透液态玻璃 (参考 液态玻璃 2.0.1)

static void (*orig_msgLayout)(id, SEL) = NULL;

static void wcl_msgLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_msgLayout) orig_msgLayout(self, _cmd);

    Ivar bgIvar = class_getInstanceVariable([self class], "m_bgImageView");
    if (!bgIvar) return;
    id bgObj = object_getIvar(self, bgIvar);
    if (![bgObj isKindOfClass:[UIImageView class]]) return;

    UIImageView *bgImg = (UIImageView *)bgObj;
    UIView *container = bgImg.superview;
    if (!container) return;

    WCLiquidGlassView *glass = (WCLiquidGlassView *)[container viewWithTag:kWCLBubbleGlassTag];
    BOOL enabled = wcl_bool(kWCLBubbleEnabledKey, YES);

    if (!enabled || bgImg.hidden || CGRectGetWidth(bgImg.frame) < 20.0 || CGRectGetHeight(bgImg.frame) < 20.0) {
        if (glass && !glass.hidden) glass.hidden = YES;
        if (!enabled && bgImg.alpha != 1.0) bgImg.alpha = 1.0;
        return;
    }

    if (bgImg.alpha != 0.0) bgImg.alpha = 0.0;

    if (!glass) {
        glass = [[WCLiquidGlassView alloc] initWithFrame:bgImg.frame];
        glass.tag = kWCLBubbleGlassTag;
        glass.enableShadow = YES;
        [container insertSubview:glass belowSubview:bgImg];
    }
    if (glass.hidden) glass.hidden = NO;

    CGFloat alpha = wcl_float(kWCLBubbleAlphaKey, 0.16);
    CGFloat refract = wcl_float(kWCLBubbleRefractKey, 0.75);
    CGFloat radius = wcl_float(kWCLBubbleRadiusKey, 18.0);
    BOOL isOutgoing = CGRectGetMidX(bgImg.frame) > (CGRectGetWidth(container.bounds) * 0.5);
    NSInteger colorIdx = wcl_int(isOutgoing ? kWCLBubbleOutColorKey : kWCLBubbleInColorKey, 0);

    glass.glassTintColor = wcl_presetColor(colorIdx, isOutgoing, alpha);
    glass.refractionStrength = refract;

    if (!CGRectEqualToRect(glass.frame, bgImg.frame) || glass.glassCornerRadius != radius) {
        glass.frame = bgImg.frame;
        glass.glassCornerRadius = radius;
        [glass setNeedsLayout];
    }
}

#pragma mark - 4. 微信原生设置页入口 (参考 WeChatStyle NewSettingViewController)

static void (*orig_reloadTableData)(id, SEL) = NULL;

static void wcl_openSettingsFromWeChat(id self, SEL _cmd) {
    UIViewController *vc = (UIViewController *)self;
    WCLGlassSettingsViewController *settingsVC = [WCLGlassSettingsViewController new];
    if (vc.navigationController) {
        [vc.navigationController pushViewController:settingsVC animated:YES];
    } else {
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settingsVC];
        [vc presentViewController:nav animated:YES completion:nil];
    }
}

static void wcl_reloadTableData(id self, SEL _cmd) {
    if (orig_reloadTableData) orig_reloadTableData(self, _cmd);

    Ivar mgrIvar = class_getInstanceVariable([self class], "m_tableViewMgr");
    if (!mgrIvar) return;
    id tableMgr = object_getIvar(self, mgrIvar);
    if (!tableMgr) return;

    Class secCls = NSClassFromString(@"WCTableViewSectionManager");
    Class cellCls = NSClassFromString(@"WCTableViewCellManager");
    if (!secCls || !cellCls) return;

    SEL secSel = NSSelectorFromString(@"defaultSection");
    SEL cellSel = NSSelectorFromString(@"normalCellForSel:target:title:");
    SEL addCellSel = NSSelectorFromString(@"addCell:");
    SEL insertSecSel = NSSelectorFromString(@"insertSection:At:");

    if ([secCls respondsToSelector:secSel] && [cellCls respondsToSelector:cellSel] && [tableMgr respondsToSelector:insertSecSel]) {
        id section = ((id (*)(id, SEL))objc_msgSend)(secCls, secSel);
        id cell = ((id (*)(id, SEL, SEL, id, NSString *))objc_msgSend)(cellCls, cellSel, @selector(wcl_openSettingsFromWeChat), self, @"液态玻璃设置");
        if (section && cell && [section respondsToSelector:addCellSel]) {
            ((void (*)(id, SEL, id))objc_msgSend)(section, addCellSel, cell);
            ((void (*)(id, SEL, id, NSUInteger))objc_msgSend)(tableMgr, insertSecSel, section, 0);
        }
    }
}

#pragma mark - Constructor

static void wcl_hookMethod(const char *clsName, SEL sel, IMP newImp, IMP *origOut) {
    Class cls = NSClassFromString([NSString stringWithUTF8String:clsName]);
    if (!cls) return;
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    if (origOut) *origOut = method_getImplementation(m);
    if (!class_addMethod(cls, sel, newImp, method_getTypeEncoding(m))) {
        method_setImplementation(m, newImp);
    }
}

__attribute__((constructor))
static void wcl_initHooks(void) {
    wcl_hookMethod("CommonMessageCellView", @selector(layoutSubviews), (IMP)wcl_msgLayoutSubviews, (IMP *)&orig_msgLayout);
    wcl_hookMethod("MMGrowTextView", @selector(layoutSubviews), (IMP)wcl_growLayoutSubviews, (IMP *)&orig_growLayout);

    Class settingCls = NSClassFromString(@"NewSettingViewController");
    if (settingCls) {
        class_addMethod(settingCls, @selector(wcl_openSettingsFromWeChat), (IMP)wcl_openSettingsFromWeChat, "v@:");
        wcl_hookMethod("NewSettingViewController", NSSelectorFromString(@"reloadTableData"), (IMP)wcl_reloadTableData, (IMP *)&orig_reloadTableData);
    }
}
