#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#import <stdlib.h>

#pragma mark - Mesh Transform Structs

typedef struct {
    CGPoint from;
    struct { CGFloat x, y, z; } to;
} WCLMeshVertex;

typedef struct {
    unsigned int indices[4];
    float w[4];
} WCLMeshFace;

#pragma mark - Preference Keys

static NSString *const kWCLTabEnabledKey       = @"WCL_TabGlass_Enabled";
static NSString *const kWCLHideOrigTabBgKey    = @"WCL_TabHideOrigBg_Enabled";
static NSString *const kWCLTabFloatingKey      = @"WCL_TabFloating_Enabled";
static NSString *const kWCLInputEnabledKey     = @"WCL_InputGlass_Enabled";
static NSString *const kWCLBubbleEnabledKey    = @"WCL_BubbleGlass_Enabled";
static NSString *const kWCLMeshEnabledKey      = @"WCL_MeshRefract_Enabled";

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
                case 1: return [UIColor colorWithRed:0.14 green:0.56 blue:0.98 alpha:alpha];
                case 2: return [UIColor colorWithRed:0.62 green:0.36 blue:0.96 alpha:alpha];
                case 3: return [UIColor colorWithRed:0.96 green:0.40 blue:0.62 alpha:alpha];
                case 4: return [UIColor colorWithWhite:(dark ? 0.95 : 1.0) alpha:alpha];
                default:
                    return dark ? [UIColor colorWithRed:0.14 green:0.78 blue:0.42 alpha:alpha]
                                : [UIColor colorWithRed:0.24 green:0.86 blue:0.46 alpha:alpha];
            }
        } else {
            switch (index) {
                case 1: return [UIColor colorWithRed:0.18 green:0.60 blue:0.98 alpha:alpha];
                case 2: return [UIColor colorWithRed:0.96 green:0.68 blue:0.24 alpha:alpha];
                case 3: return [UIColor colorWithWhite:0.45 alpha:alpha];
                default:
                    return dark ? [UIColor colorWithWhite:1.0 alpha:alpha * 0.60]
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

#pragma mark - Safe Mesh Refraction Builder

static BOOL wcl_meshSignatureMatches(Class meshCls, SEL addVSel, SEL addFSel) {
    Method addVM = class_getInstanceMethod(meshCls, addVSel);
    Method addFM = class_getInstanceMethod(meshCls, addFSel);
    if (!addVM || !addFM) return NO;
    if (method_getNumberOfArguments(addVM) != 3 || method_getNumberOfArguments(addFM) != 3) return NO;

    char *vType = method_copyArgumentType(addVM, 2);
    char *fType = method_copyArgumentType(addFM, 2);
    NSUInteger vSize = 0, fSize = 0;
    if (vType) {
        @try { NSGetSizeAndAlignment(vType, &vSize, NULL); } @catch (NSException *e) {}
        free(vType);
    }
    if (fType) {
        @try { NSGetSizeAndAlignment(fType, &fSize, NULL); } @catch (NSException *e) {}
        free(fType);
    }
    return (vSize == sizeof(WCLMeshVertex) && fSize == sizeof(WCLMeshFace));
}

static id wcl_createRefractionMesh(CGFloat strength) {
    if (strength <= 0.01) return nil;
    Class meshCls = NSClassFromString(@"CAMutableMeshTransform");
    if (!meshCls) return nil;

    SEL meshSel = NSSelectorFromString(@"meshTransform");
    SEL addVSel = NSSelectorFromString(@"addVertex:");
    SEL addFSel = NSSelectorFromString(@"addFace:");
    if (![meshCls respondsToSelector:meshSel]) return nil;
    if (!wcl_meshSignatureMatches(meshCls, addVSel, addFSel)) return nil;

    id mesh = nil;
    @try {
        mesh = ((id (*)(id, SEL))objc_msgSend)(meshCls, meshSel);
        if (!mesh) return nil;

        const int grid = 6;
        CGFloat maxPull = 0.085 * strength;

        for (int y = 0; y <= grid; y++) {
            for (int x = 0; x <= grid; x++) {
                CGFloat u = (CGFloat)x / (CGFloat)grid;
                CGFloat v = (CGFloat)y / (CGFloat)grid;
                CGFloat dx = u - 0.5;
                CGFloat dy = v - 0.5;
                CGFloat dist = sqrt(dx * dx + dy * dy);

                CGFloat bend = 0.0;
                if (x > 0 && x < grid && y > 0 && y < grid && dist > 0.001) {
                    CGFloat edgeFactor = pow(MIN(dist * 2.0, 1.0), 2.0);
                    bend = maxPull * edgeFactor;
                }
                WCLMeshVertex vertex;
                vertex.from = CGPointMake(u, v);
                vertex.to.x = MAX(0.0, MIN(1.0, u - dx * bend * 2.0));
                vertex.to.y = MAX(0.0, MIN(1.0, v - dy * bend * 2.0));
                vertex.to.z = 0.0;
                ((void (*)(id, SEL, WCLMeshVertex))objc_msgSend)(mesh, addVSel, vertex);
            }
        }

        for (int y = 0; y < grid; y++) {
            for (int x = 0; x < grid; x++) {
                unsigned int tl = (unsigned int)(y * (grid + 1) + x);
                unsigned int tr = tl + 1;
                unsigned int bl = (unsigned int)((y + 1) * (grid + 1) + x);
                unsigned int br = bl + 1;
                WCLMeshFace face = { { tl, tr, br, bl }, { 0.0f, 0.0f, 0.0f, 0.0f } };
                ((void (*)(id, SEL, WCLMeshFace))objc_msgSend)(mesh, addFSel, face);
            }
        }

        [mesh setValue:@0 forKey:@"subdivisionSteps"];
        return [mesh copy];
    } @catch (NSException *e) {
        return nil;
    }
}

#pragma mark - Liquid Glass Core View

@interface WCLiquidGlassView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) CAGradientLayer *topGlossLayer;
@property (nonatomic, strong) CAGradientLayer *refractionBorderGradient;
@property (nonatomic, strong) CAShapeLayer *refractionBorderMask;
@property (nonatomic, assign) CGFloat glassCornerRadius;
@property (nonatomic, assign) CGFloat refractionStrength;
@property (nonatomic, assign) CGFloat cachedMeshStrength;
@property (nonatomic, assign) BOOL meshApplied;
@property (nonatomic, assign) BOOL enableShadow;
@property (nonatomic, strong) UIColor *glassTintColor;
@end

@implementation WCLiquidGlassView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        _glassCornerRadius = 18.0;
        _refractionStrength = 0.80;
        _cachedMeshStrength = -1.0;
        _meshApplied = NO;
        _enableShadow = YES;

        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        _tintOverlay = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlay.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.05];
        [_blurView.contentView addSubview:_tintOverlay];

        _topGlossLayer = [CAGradientLayer layer];
        _topGlossLayer.locations = @[@0.0, @0.35, @1.0];
        _topGlossLayer.startPoint = CGPointMake(0.5, 0.0);
        _topGlossLayer.endPoint = CGPointMake(0.5, 0.55);
        [_blurView.contentView.layer addSublayer:_topGlossLayer];

        _refractionBorderGradient = [CAGradientLayer layer];
        _refractionBorderGradient.locations = @[@0.0, @0.30, @0.70, @1.0];
        _refractionBorderGradient.startPoint = CGPointMake(0.0, 0.0);
        _refractionBorderGradient.endPoint = CGPointMake(1.0, 1.0);

        _refractionBorderMask = [CAShapeLayer layer];
        _refractionBorderMask.fillColor = [UIColor clearColor].CGColor;
        _refractionBorderMask.strokeColor = [UIColor whiteColor].CGColor;
        _refractionBorderGradient.mask = _refractionBorderMask;
        [_blurView.contentView.layer addSublayer:_refractionBorderGradient];

        [self wcl_refreshVisuals];
    }
    return self;
}

- (void)setGlassTintColor:(UIColor *)glassTintColor {
    _glassTintColor = glassTintColor;
    self.tintOverlay.backgroundColor = glassTintColor ?: [UIColor colorWithWhite:1.0 alpha:0.05];
}

- (void)setRefractionStrength:(CGFloat)refractionStrength {
    CGFloat clamped = MAX(0.0, MIN(1.0, refractionStrength));
    if (fabs(_refractionStrength - clamped) < 0.005 && _cachedMeshStrength >= 0) return;
    _refractionStrength = clamped;
    [self wcl_refreshVisuals];
    [self wcl_applyBackdropMesh];
}

- (void)wcl_refreshVisuals {
    CGFloat r = self.refractionStrength;
    self.topGlossLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.48 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.08 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];
    self.refractionBorderGradient.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.92 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.20 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.06 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.70 * r].CGColor
    ];
    self.refractionBorderMask.lineWidth = 0.8 + 1.0 * r;
}

- (void)wcl_applyBackdropMesh {
    BOOL wantMesh = wcl_bool(kWCLMeshEnabledKey, NO) && !CGRectIsEmpty(self.bounds) && (self.refractionStrength > 0.01);

    for (UIView *sub in self.blurView.subviews) {
        NSString *clsName = NSStringFromClass([sub class]);
        if ([clsName containsString:@"VisualEffectSubview"]) {
            if (sub.alpha > 0.06) sub.alpha = 0.04;
        }
        if ([clsName containsString:@"BackdropView"]) {
            if (wantMesh) {
                if (!self.meshApplied || fabs(self.cachedMeshStrength - self.refractionStrength) > 0.01) {
                    id mesh = wcl_createRefractionMesh(self.refractionStrength);
                    if (mesh) {
                        @try {
                            [sub.layer setValue:mesh forKey:@"meshTransform"];
                            self.meshApplied = YES;
                            self.cachedMeshStrength = self.refractionStrength;
                        } @catch (NSException *e) {}
                    }
                }
            } else if (self.meshApplied) {
                @try {
                    [sub.layer setValue:nil forKey:@"meshTransform"];
                } @catch (NSException *e) {}
                self.meshApplied = NO;
                self.cachedMeshStrength = -1.0;
            }
        }
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGRectIsEmpty(self.bounds)) return;

    [self wcl_applyBackdropMesh];

    CGFloat radius = self.glassCornerRadius;
    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = radius;
    self.tintOverlay.frame = self.blurView.bounds;
    self.topGlossLayer.frame = self.blurView.bounds;
    self.refractionBorderGradient.frame = self.blurView.bounds;
    self.refractionBorderMask.frame = self.blurView.bounds;

    if (radius > 0.0) {
        CGFloat inset = self.refractionBorderMask.lineWidth * 0.5;
        CGRect rect = CGRectInset(self.blurView.bounds, inset, inset);
        if (!CGRectIsEmpty(rect)) {
            UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius];
            self.refractionBorderMask.path = path.CGPath;
        }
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

#pragma mark - Settings ViewController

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

- (void)wcl_close { [self dismissViewControllerAnimated:YES completion:nil]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"底栏与输入框";
    if (section == 1) return @"聊天气泡与光学折射";
    return @"气泡颜色预设";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 1) return @"「网格实时折射（实验性）」默认关闭以防 iOS 16 闪退；进微信稳定后可手动打开测试。";
    if (section == 2) return @"调节后返回聊天页滑动即可刷新；长按微信底栏 1.2 秒也可呼出本页。";
    return nil;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 4;
    if (section == 1) return 5;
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
    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 145, 30)];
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
        if (indexPath.row == 1) return [self wcl_switchCell:@"透明化原微信底栏背景" key:kWCLHideOrigTabBgKey def:YES tag:101];
        if (indexPath.row == 2) return [self wcl_switchCell:@"底栏悬浮胶囊样式" key:kWCLTabFloatingKey def:YES tag:102];
        return [self wcl_switchCell:@"替换聊天输入框为椭圆玻璃" key:kWCLInputEnabledKey def:YES tag:103];
    }
    if (indexPath.section == 1) {
        if (indexPath.row == 0) return [self wcl_switchCell:@"聊天气泡液态玻璃" key:kWCLBubbleEnabledKey def:YES tag:104];
        if (indexPath.row == 1) return [self wcl_switchCell:@"网格实时折射（实验性）" key:kWCLMeshEnabledKey def:NO tag:105];
        if (indexPath.row == 2) {
            CGFloat v = wcl_float(kWCLBubbleAlphaKey, 0.14);
            return [self wcl_sliderCell:[NSString stringWithFormat:@"气泡透明度 (%.2f)", v] min:0.04 max:0.55 val:(float)v tag:200];
        }
        if (indexPath.row == 3) {
            CGFloat v = wcl_float(kWCLBubbleRefractKey, 0.80);
            return [self wcl_sliderCell:[NSString stringWithFormat:@"高光/折射率 (%.2f)", v] min:0.0 max:1.0 val:(float)v tag:201];
        }
        CGFloat v = wcl_float(kWCLBubbleRadiusKey, 18.0);
        return [self wcl_sliderCell:[NSString stringWithFormat:@"气泡圆角 (%.0f)", v] min:10.0 max:24.0 val:(float)v tag:202];
    }

    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    NSArray *items = (indexPath.row == 0)
        ? @[@"微信绿", @"淡武刚", @"琥珀紫", @"玫瑰粉", @"极简白"]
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
    NSArray *keys = @[kWCLTabEnabledKey, kWCLHideOrigTabBgKey, kWCLTabFloatingKey, kWCLInputEnabledKey, kWCLBubbleEnabledKey, kWCLMeshEnabledKey];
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
        if ([cell isKindOfClass:[UITableViewCell class]]) cell.textLabel.text = [NSString stringWithFormat:@"高光/折射率 (%.2f)", slider.value];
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

#pragma mark - 1. 底栏透明化与悬浮胶囊 (UITabBar / MMTabBar)

static void (*orig_tabLayoutSubviews)(id, SEL) = NULL;
static void (*orig_mmTabLayoutSubviews)(id, SEL) = NULL;

@interface WCLTabActionHelper : NSObject
+ (instancetype)shared;
- (void)handleLongPress:(UILongPressGestureRecognizer *)g;
@end

@implementation WCLTabActionHelper
+ (instancetype)shared {
    static WCLTabActionHelper *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ inst = [WCLTabActionHelper new]; });
    return inst;
}
- (void)handleLongPress:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    UIViewController *topVC = wcl_topViewController();
    if (!topVC || ([topVC isKindOfClass:[UINavigationController class]] && [((UINavigationController *)topVC).topViewController isKindOfClass:[WCLGlassSettingsViewController class]])) return;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[WCLGlassSettingsViewController new]];
    [topVC presentViewController:nav animated:YES completion:nil];
}
@end

static void wcl_setupTabTools(UIView *tabView) {
    static const void *kInitKey = &kInitKey;
    if (objc_getAssociatedObject(tabView, kInitKey)) return;
    objc_setAssociatedObject(tabView, kInitKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:[WCLTabActionHelper shared] action:@selector(handleLongPress:)];
    lp.minimumPressDuration = 1.2;
    [tabView addGestureRecognizer:lp];

    __weak typeof(tabView) weakTab = tabView;
    [[NSNotificationCenter defaultCenter] addObserverForName:kWCLSettingsChangedNote object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
        [weakTab setNeedsLayout];
        [weakTab layoutIfNeeded];
    }];
}

static void wcl_applyTabGlass(UIView *tabView) {
    if (!tabView || CGRectIsEmpty(tabView.bounds)) return;
    wcl_setupTabTools(tabView);

    WCLiquidGlassView *glass = (WCLiquidGlassView *)[tabView viewWithTag:kWCLTabGlassTag];
    BOOL enabled = wcl_bool(kWCLTabEnabledKey, YES);
    BOOL hideOrig = wcl_bool(kWCLHideOrigTabBgKey, YES);
    BOOL floating = wcl_bool(kWCLTabFloatingKey, YES);
    BOOL shouldHideBg = enabled && hideOrig;

    if (shouldHideBg) {
        if (![tabView.backgroundColor isEqual:[UIColor clearColor]]) {
            tabView.backgroundColor = [UIColor clearColor];
        }
        if ([tabView isKindOfClass:[UITabBar class]]) {
            UITabBar *tb = (UITabBar *)tabView;
            static const void *kAppKey = &kAppKey;
            if (!objc_getAssociatedObject(tb, kAppKey)) {
                objc_setAssociatedObject(tb, kAppKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                tb.opaque = NO;
                tb.translucent = YES;
                tb.clipsToBounds = NO;
                tb.backgroundImage = wcl_clearImage();
                tb.shadowImage = wcl_clearImage();
                if (@available(iOS 15.0, *)) {
                    UITabBarAppearance *app = [[UITabBarAppearance alloc] init];
                    [app configureWithTransparentBackground];
                    app.backgroundColor = [UIColor clearColor];
                    app.shadowColor = [UIColor clearColor];
                    tb.standardAppearance = app;
                    tb.scrollEdgeAppearance = app;
                }
            }
        }
        if (tabView.superview) {
            NSString *supCls = NSStringFromClass([tabView.superview class]);
            if ([supCls containsString:@"TabBar"]) {
                tabView.superview.backgroundColor = [UIColor clearColor];
            }
        }
    }

    for (UIView *sub in tabView.subviews) {
        if (sub.tag == kWCLTabGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"Button"] || [cls containsString:@"Item"] || [cls containsString:@"Badge"]) continue;
        if ([cls containsString:@"BarBackground"] || [cls containsString:@"Backdrop"] ||
            [cls containsString:@"VisualEffect"] || [cls containsString:@"LiquidGlassBG"] ||
            [sub isKindOfClass:[UIImageView class]] ||
            CGRectGetWidth(sub.frame) >= CGRectGetWidth(tabView.bounds) - 4.0) {
            if (sub.hidden != shouldHideBg) sub.hidden = shouldHideBg;
            if (shouldHideBg && sub.alpha != 0.0) sub.alpha = 0.0;
        }
    }

    if (!enabled) {
        if (glass && !glass.hidden) glass.hidden = YES;
        return;
    }

    if (!glass) {
        glass = [[WCLiquidGlassView alloc] initWithFrame:tabView.bounds];
        glass.tag = kWCLTabGlassTag;
        [tabView insertSubview:glass atIndex:0];
    }
    if (glass.hidden) glass.hidden = NO;
    glass.refractionStrength = wcl_float(kWCLBubbleRefractKey, 0.80);

    CGRect targetFrame;
    CGFloat radius;
    if (floating) {
        CGFloat barH = 52.0;
        CGFloat y = (tabView.safeAreaInsets.bottom > 0) ? 2.0 : (tabView.bounds.size.height - barH) * 0.5;
        targetFrame = CGRectMake(14.0, y, MAX(0.0, tabView.bounds.size.width - 28.0), barH);
        radius = barH * 0.5;
    } else {
        targetFrame = tabView.bounds;
        radius = 0.0;
    }

    if (!CGRectEqualToRect(glass.frame, targetFrame) || glass.glassCornerRadius != radius) {
        glass.frame = targetFrame;
        glass.glassCornerRadius = radius;
        glass.enableShadow = floating;
        [glass setNeedsLayout];
    } else {
        [glass wcl_applyBackdropMesh];
    }
    if (tabView.subviews.firstObject != glass) [tabView sendSubviewToBack:glass];
}

static void wcl_tabLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_tabLayoutSubviews) orig_tabLayoutSubviews(self, _cmd);
    static const void *kBusyKey = &kBusyKey;
    if ([objc_getAssociatedObject(self, kBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, kBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_applyTabGlass(self);
    objc_setAssociatedObject(self, kBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_mmTabLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_mmTabLayoutSubviews) orig_mmTabLayoutSubviews(self, _cmd);
    static const void *kMMBusyKey = &kMMBusyKey;
    if ([objc_getAssociatedObject(self, kMMBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, kMMBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_applyTabGlass(self);
    objc_setAssociatedObject(self, kMMBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

#pragma mark - 2. 聊天输入框替换 (InputToolViewBar / MMInputToolView / MMGrowTextView)

static void (*orig_inputBarLayout)(id, SEL) = NULL;
static void (*orig_inputToolLayout)(id, SEL) = NULL;
static void (*orig_growLayout)(id, SEL) = NULL;

static void wcl_clearInputBarBackground(UIView *barView) {
    if (!barView || CGRectIsEmpty(barView.bounds) || !wcl_bool(kWCLInputEnabledKey, YES)) return;
    if (![barView.backgroundColor isEqual:[UIColor clearColor]]) {
        barView.backgroundColor = [UIColor clearColor];
    }
    for (UIView *sub in barView.subviews) {
        if (sub.tag == kWCLInputGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"Button"] || [cls containsString:@"GrowText"] || [cls containsString:@"TextView"]) continue;
        if ([cls containsString:@"VisualEffect"] || [cls containsString:@"Background"] || [cls containsString:@"Blur"] ||
            ([sub isKindOfClass:[UIImageView class]] && CGRectGetWidth(sub.frame) >= CGRectGetWidth(barView.bounds) - 10.0) ||
            (CGRectGetWidth(sub.frame) >= CGRectGetWidth(barView.bounds) - 4.0 && CGRectGetHeight(sub.frame) <= 1.5)) {
            if (!sub.hidden) sub.hidden = YES;
            if (sub.alpha != 0.0) sub.alpha = 0.0;
        }
    }
}

static void wcl_inputBarLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_inputBarLayout) orig_inputBarLayout(self, _cmd);
    wcl_clearInputBarBackground(self);
}

static void wcl_inputToolLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_inputToolLayout) orig_inputToolLayout(self, _cmd);
    wcl_clearInputBarBackground(self);
}

static void wcl_growLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_growLayout) orig_growLayout(self, _cmd);

    UIView *parent = self.superview;
    if (!parent || CGRectIsEmpty(self.frame)) return;

    WCLiquidGlassView *glass = (WCLiquidGlassView *)[parent viewWithTag:kWCLInputGlassTag];
    BOOL enabled = wcl_bool(kWCLInputEnabledKey, YES);

    if (!enabled || self.hidden || CGRectGetHeight(self.frame) < 20.0) {
        if (glass && !glass.hidden) glass.hidden = YES;
        return;
    }

    if (![self.backgroundColor isEqual:[UIColor clearColor]]) self.backgroundColor = [UIColor clearColor];
    self.layer.borderWidth = 0.0;
    for (UIView *sub in self.subviews) {
        if ([sub isKindOfClass:[UIImageView class]]) {
            if (!sub.hidden) sub.hidden = YES;
            if (sub.alpha != 0.0) sub.alpha = 0.0;
        } else if ([sub isKindOfClass:[UITextView class]] || [sub isKindOfClass:[UITextField class]]) {
            if (![sub.backgroundColor isEqual:[UIColor clearColor]]) sub.backgroundColor = [UIColor clearColor];
        }
    }

    if (!glass) {
        glass = [[WCLiquidGlassView alloc] initWithFrame:self.frame];
        glass.tag = kWCLInputGlassTag;
        glass.enableShadow = YES;
        [parent insertSubview:glass belowSubview:self];
    }
    if (glass.hidden) glass.hidden = NO;
    glass.refractionStrength = wcl_float(kWCLBubbleRefractKey, 0.80);

    CGRect targetFrame = CGRectInset(self.frame, -6.0, -2.0);
    CGFloat radius = MIN(CGRectGetHeight(targetFrame) * 0.5, 20.0);
    if (!CGRectEqualToRect(glass.frame, targetFrame) || glass.glassCornerRadius != radius) {
        glass.frame = targetFrame;
        glass.glassCornerRadius = radius;
        [glass setNeedsLayout];
    } else {
        [glass wcl_applyBackdropMesh];
    }
}

#pragma mark - 3. 聊天气泡高通透玻璃 (CommonMessageCellView & TextMessageCellView)

static void (*orig_msgLayoutSubviews)(id, SEL) = NULL;
static void (*orig_msgLayoutContent)(id, SEL) = NULL;
static void (*orig_textLayoutContent)(id, SEL) = NULL;

static UIImageView *wcl_findBubbleImageView(UIView *cellView) {
    Ivar ivar = class_getInstanceVariable([cellView class], "m_bgImageView");
    if (ivar) {
        const char *enc = ivar_getTypeEncoding(ivar);
        if (enc && enc[0] == '@') {
            id obj = object_getIvar(cellView, ivar);
            if ([obj isKindOfClass:[UIImageView class]]) return (UIImageView *)obj;
        }
    }
    @try {
        id obj = [cellView valueForKey:@"m_bgImageView"];
        if ([obj isKindOfClass:[UIImageView class]]) return (UIImageView *)obj;
    } @catch (NSException *e) {}

    for (UIView *sub in cellView.subviews) {
        if ([sub isKindOfClass:[UIImageView class]] && CGRectGetWidth(sub.frame) >= 34.0 && CGRectGetHeight(sub.frame) >= 30.0) {
            return (UIImageView *)sub;
        }
    }
    return nil;
}

static void wcl_updateBubbleGlass(UIView *cellView) {
    if (!cellView || CGRectIsEmpty(cellView.bounds)) return;
    UIImageView *bgImg = wcl_findBubbleImageView(cellView);
    if (!bgImg || !bgImg.superview || CGRectIsEmpty(bgImg.frame)) return;

    UIView *container = bgImg.superview;
    WCLiquidGlassView *glass = (WCLiquidGlassView *)[container viewWithTag:kWCLBubbleGlassTag];
    BOOL enabled = wcl_bool(kWCLBubbleEnabledKey, YES);

    if (!enabled || bgImg.hidden || CGRectGetWidth(bgImg.frame) < 24.0 || CGRectGetHeight(bgImg.frame) < 24.0) {
        if (glass && !glass.hidden) glass.hidden = YES;
        if (!enabled && bgImg.alpha != 1.0) bgImg.alpha = 1.0;
        return;
    }

    if (bgImg.subviews.count == 0) {
        if (bgImg.alpha != 0.0) bgImg.alpha = 0.0;
    } else {
        if (bgImg.image != nil) bgImg.image = nil;
        if (![bgImg.backgroundColor isEqual:[UIColor clearColor]]) bgImg.backgroundColor = [UIColor clearColor];
    }

    if (!glass) {
        glass = [[WCLiquidGlassView alloc] initWithFrame:bgImg.frame];
        glass.tag = kWCLBubbleGlassTag;
        glass.enableShadow = YES;
        [container insertSubview:glass belowSubview:bgImg];
    }
    if (glass.hidden) glass.hidden = NO;

    CGFloat alpha = wcl_float(kWCLBubbleAlphaKey, 0.14);
    CGFloat refract = wcl_float(kWCLBubbleRefractKey, 0.80);
    CGFloat radius = wcl_float(kWCLBubbleRadiusKey, 18.0);
    BOOL isOutgoing = CGRectGetMidX(bgImg.frame) > (CGRectGetWidth(container.bounds) * 0.5);
    NSInteger colorIdx = wcl_int(isOutgoing ? kWCLBubbleOutColorKey : kWCLBubbleInColorKey, 0);

    glass.glassTintColor = wcl_presetColor(colorIdx, isOutgoing, alpha);
    glass.refractionStrength = refract;

    if (!CGRectEqualToRect(glass.frame, bgImg.frame) || glass.glassCornerRadius != radius) {
        glass.frame = bgImg.frame;
        glass.glassCornerRadius = radius;
        [glass setNeedsLayout];
    } else {
        [glass wcl_applyBackdropMesh];
    }
}

static void wcl_msgLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_msgLayoutSubviews) orig_msgLayoutSubviews(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_msgLayoutContent(UIView *self, SEL _cmd) {
    if (orig_msgLayoutContent) orig_msgLayoutContent(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_textLayoutContent(UIView *self, SEL _cmd) {
    if (orig_textLayoutContent) orig_textLayoutContent(self, _cmd);
    wcl_updateBubbleGlass(self);
}

#pragma mark - 4. 微信原生设置页入口 (NewSettingViewController)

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

    @try {
        Ivar mgrIvar = class_getInstanceVariable([self class], "m_tableViewMgr");
        if (!mgrIvar) return;
        const char *enc = ivar_getTypeEncoding(mgrIvar);
        if (!enc || enc[0] != '@') return;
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
    } @catch (NSException *e) {}
}

#pragma mark - Hook Helpers & Constructor

static void wcl_hookMethod(const char *clsName, SEL sel, IMP newImp, IMP *origOut) {
    Class cls = NSClassFromString([NSString stringWithUTF8String:clsName]);
    if (!cls) return;
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    IMP prev = method_getImplementation(m);
    if (prev == newImp) return;
    if (origOut) *origOut = prev;
    if (!class_addMethod(cls, sel, newImp, method_getTypeEncoding(m))) {
        method_setImplementation(m, newImp);
    }
}

__attribute__((constructor))
static void wcl_initHooks(void) {
    // 1. 底栏透明化与悬浮胶囊（MMTabBar 仅在不继承 UITabBar 时单独 Hook）
    wcl_hookMethod("UITabBar", @selector(layoutSubviews), (IMP)wcl_tabLayoutSubviews, (IMP *)&orig_tabLayoutSubviews);
    Class mmTabCls = NSClassFromString(@"MMTabBar");
    if (mmTabCls && ![mmTabCls isSubclassOfClass:[UITabBar class]]) {
        wcl_hookMethod("MMTabBar", @selector(layoutSubviews), (IMP)wcl_mmTabLayoutSubviews, (IMP *)&orig_mmTabLayoutSubviews);
    }

    // 2. 聊天输入框替换
    wcl_hookMethod("InputToolViewBar", @selector(layoutSubviews), (IMP)wcl_inputBarLayoutSubviews, (IMP *)&orig_inputBarLayout);
    wcl_hookMethod("MMInputToolView", @selector(layoutSubviews), (IMP)wcl_inputToolLayoutSubviews, (IMP *)&orig_inputToolLayout);
    wcl_hookMethod("MMGrowTextView", @selector(layoutSubviews), (IMP)wcl_growLayoutSubviews, (IMP *)&orig_growLayout);

    // 3. 聊天气泡高通透玻璃（避免子类重复挂接同一 Method）
    Class msgCls = NSClassFromString(@"CommonMessageCellView");
    Class txtCls = NSClassFromString(@"TextMessageCellView");
    SEL layoutContentSel = NSSelectorFromString(@"layoutContentView");
    wcl_hookMethod("CommonMessageCellView", @selector(layoutSubviews), (IMP)wcl_msgLayoutSubviews, (IMP *)&orig_msgLayoutSubviews);
    wcl_hookMethod("CommonMessageCellView", layoutContentSel, (IMP)wcl_msgLayoutContent, (IMP *)&orig_msgLayoutContent);
    if (msgCls && txtCls && class_getInstanceMethod(txtCls, layoutContentSel) != class_getInstanceMethod(msgCls, layoutContentSel)) {
        wcl_hookMethod("TextMessageCellView", layoutContentSel, (IMP)wcl_textLayoutContent, (IMP *)&orig_textLayoutContent);
    }

    // 4. 微信原生设置页入口
    Class settingCls = NSClassFromString(@"NewSettingViewController");
    if (settingCls) {
        class_addMethod(settingCls, @selector(wcl_openSettingsFromWeChat), (IMP)wcl_openSettingsFromWeChat, "v@:");
        wcl_hookMethod("NewSettingViewController", NSSelectorFromString(@"reloadTableData"), (IMP)wcl_reloadTableData, (IMP *)&orig_reloadTableData);
    }
}
