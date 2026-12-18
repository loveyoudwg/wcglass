#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#import <stdlib.h>

#pragma mark - Mesh Transform Structs (64-bit arm64 / arm64e)

typedef struct {
    CGPoint from;
    struct { CGFloat x, y, z; } to;
} WCLMeshVertex;

typedef struct {
    unsigned int indices[4];
    float w[4];
} WCLMeshFace;

typedef NS_ENUM(NSInteger, WCLBubbleKind) {
    WCLBubbleKindSkip = 0,
    WCLBubbleKindNormal,
    WCLBubbleKindPay
};

#pragma mark - Preference Keys

// 主页底栏（磨砂）
static NSString *const kWCLTabHideBgKey        = @"WCL_TabHideOrigBg_Enabled";
static NSString *const kWCLTabFrostEnabledKey  = @"WCL_TabFrost_Enabled";
static NSString *const kWCLTabFloatingKey      = @"WCL_TabFloating_Enabled";
static NSString *const kWCLTabHideLabelsKey    = @"WCL_TabHideLabels_Enabled";
static NSString *const kWCLTabFrostAlphaKey    = @"WCL_TabFrost_Alpha";
static NSString *const kWCLTabIconScaleKey     = @"WCL_TabIcon_Scale";

// 聊天窗口底栏与输入框（液态）
static NSString *const kWCLChatBarClearBgKey   = @"WCL_ChatBarClearBg_Enabled";
static NSString *const kWCLChatBarCapsuleKey   = @"WCL_ChatBarCapsule_Enabled";
static NSString *const kWCLInputCapsuleKey     = @"WCL_InputCapsule_Enabled";
static NSString *const kWCLChatBtnsGlassKey    = @"WCL_ChatBtnsGlass_Enabled";

// 聊天气泡与红包/转账（液态胶囊）
static NSString *const kWCLBubbleEnabledKey    = @"WCL_BubbleGlass_Enabled";
static NSString *const kWCLPayBubbleEnabledKey = @"WCL_PayBubbleGlass_Enabled";
static NSString *const kWCLMeshEnabledKey      = @"WCL_MeshRefract_Enabled";
static NSString *const kWCLBubbleAlphaKey      = @"WCL_Bubble_Alpha";
static NSString *const kWCLBubbleRefractKey    = @"WCL_Bubble_Refraction";
static NSString *const kWCLBubbleRadiusKey     = @"WCL_Bubble_Radius";
static NSString *const kWCLBubbleOutColorKey   = @"WCL_Bubble_OutColorIdx";
static NSString *const kWCLBubbleInColorKey    = @"WCL_Bubble_InColorIdx";

static NSString *const kWCLSettingsChangedNote = @"WCLiquidGlassSettingsDidChange";

// View Tags
static const NSInteger kWCLTabFrostTag    = 952716;
static const NSInteger kWCLBubbleGlassTag = 952718;
static const NSInteger kWCLInputGlassTag  = 952719;
static const NSInteger kWCLChatBarTag     = 952720;
static const NSInteger kWCLChatBtnTag     = 952721;

// Associated Object Keys
static const char kWCLHiddenByUsKey     = 0;
static const char kWCLOrigAlphaKey      = 0;
static const char kWCLOrigImgKey        = 0;
static const char kWCLOrigBgColorKey    = 0;
static const char kWCLHiddenLayerKey    = 0;
static const char kWCLOrigLayerBgKey    = 0;
static const char kWCLIconScaledByUsKey = 0;
static const char kWCLTabInitKey        = 0;
static const char kWCLTabBusyKey        = 0;
static const char kWCLTabBtnBusyKey     = 0;
static const char kWCLTabOrigAppKey     = 0;
static const char kWCLTabOrigBgImgKey   = 0;
static const char kWCLTabOrigShImgKey   = 0;
static const char kWCLTabOrigTransKey   = 0;
static const char kWCLTabOrigOpaqueKey  = 0;
static const char kWCLInputInitKey      = 0;

#pragma mark - Cached Preferences

typedef struct {
    BOOL tabHideBg;
    BOOL tabFrostEnabled;
    BOOL tabFloating;
    BOOL tabHideLabels;
    CGFloat tabFrostAlpha;
    CGFloat tabIconScale;

    BOOL chatBarClearBg;
    BOOL chatBarCapsule;
    BOOL inputCapsule;
    BOOL chatBtnsGlass;

    BOOL bubbleEnabled;
    BOOL payBubbleEnabled;
    BOOL meshEnabled;
    CGFloat bubbleAlpha;
    CGFloat refractionStrength;
    CGFloat bubbleMaxRadius;
    NSInteger bubbleOutColorIdx;
    NSInteger bubbleInColorIdx;
} WCLPrefs;

static WCLPrefs gPrefs;

static BOOL wcl_udBool(NSUserDefaults *ud, NSString *key, BOOL def) {
    return ([ud objectForKey:key] == nil) ? def : [ud boolForKey:key];
}

static CGFloat wcl_udFloat(NSUserDefaults *ud, NSString *key, CGFloat def) {
    return ([ud objectForKey:key] == nil) ? def : (CGFloat)[ud doubleForKey:key];
}

static NSInteger wcl_udInt(NSUserDefaults *ud, NSString *key, NSInteger def) {
    return ([ud objectForKey:key] == nil) ? def : [ud integerForKey:key];
}

static void wcl_loadPrefs(void) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    gPrefs.tabHideBg          = wcl_udBool(ud, kWCLTabHideBgKey, YES);
    gPrefs.tabFrostEnabled    = wcl_udBool(ud, kWCLTabFrostEnabledKey, YES);
    gPrefs.tabFloating        = wcl_udBool(ud, kWCLTabFloatingKey, YES);
    gPrefs.tabHideLabels      = wcl_udBool(ud, kWCLTabHideLabelsKey, YES);
    gPrefs.tabFrostAlpha      = wcl_udFloat(ud, kWCLTabFrostAlphaKey, 0.14);
    gPrefs.tabIconScale       = wcl_udFloat(ud, kWCLTabIconScaleKey, 1.25);

    gPrefs.chatBarClearBg     = wcl_udBool(ud, kWCLChatBarClearBgKey, YES);
    gPrefs.chatBarCapsule     = wcl_udBool(ud, kWCLChatBarCapsuleKey, NO);
    gPrefs.inputCapsule       = wcl_udBool(ud, kWCLInputCapsuleKey, YES);
    gPrefs.chatBtnsGlass      = wcl_udBool(ud, kWCLChatBtnsGlassKey, YES);

    gPrefs.bubbleEnabled      = wcl_udBool(ud, kWCLBubbleEnabledKey, YES);
    gPrefs.payBubbleEnabled   = wcl_udBool(ud, kWCLPayBubbleEnabledKey, YES);
    gPrefs.meshEnabled        = wcl_udBool(ud, kWCLMeshEnabledKey, NO);
    gPrefs.bubbleAlpha        = wcl_udFloat(ud, kWCLBubbleAlphaKey, 0.14);
    gPrefs.refractionStrength = wcl_udFloat(ud, kWCLBubbleRefractKey, 0.80);
    gPrefs.bubbleMaxRadius    = wcl_udFloat(ud, kWCLBubbleRadiusKey, 22.0);
    gPrefs.bubbleOutColorIdx  = wcl_udInt(ud, kWCLBubbleOutColorKey, 0);
    gPrefs.bubbleInColorIdx   = wcl_udInt(ud, kWCLBubbleInColorKey, 0);
}

static void wcl_notifyChanged(void) {
    wcl_loadPrefs();
    [[NSNotificationCenter defaultCenter] postNotificationName:kWCLSettingsChangedNote object:nil];
}

static UIImage *wcl_clearImage(void) {
    static UIImage *img = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ img = [UIImage new]; });
    return img;
}

static id wcl_safeObjectIvar(id target, const char *ivarName) {
    if (!target || !ivarName) return nil;
    Ivar ivar = class_getInstanceVariable([target class], ivarName);
    if (!ivar) return nil;
    const char *enc = ivar_getTypeEncoding(ivar);
    if (!enc || enc[0] != '@') return nil;
    return object_getIvar(target, ivar);
}

static void wcl_setViewHiddenByUs(UIView *v, BOOL hide) {
    if (!v) return;
    BOOL hiddenByUs = [objc_getAssociatedObject(v, &kWCLHiddenByUsKey) boolValue];
    if (hide) {
        if (!hiddenByUs) {
            objc_setAssociatedObject(v, &kWCLHiddenByUsKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(v, &kWCLOrigAlphaKey, @(v.alpha), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (!v.hidden) v.hidden = YES;
        if (v.alpha != 0.0) v.alpha = 0.0;
    } else if (hiddenByUs) {
        NSNumber *origAlpha = objc_getAssociatedObject(v, &kWCLOrigAlphaKey);
        v.hidden = NO;
        v.alpha = origAlpha ? (CGFloat)[origAlpha doubleValue] : 1.0;
        objc_setAssociatedObject(v, &kWCLHiddenByUsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(v, &kWCLOrigAlphaKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_setBgClearedByUs(UIView *v, BOOL clear) {
    if (!v) return;
    UIColor *saved = objc_getAssociatedObject(v, &kWCLOrigBgColorKey);
    if (clear) {
        if (!saved && v.backgroundColor && ![v.backgroundColor isEqual:[UIColor clearColor]]) {
            objc_setAssociatedObject(v, &kWCLOrigBgColorKey, v.backgroundColor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (![v.backgroundColor isEqual:[UIColor clearColor]]) {
            v.backgroundColor = [UIColor clearColor];
        }
    } else if (saved) {
        v.backgroundColor = saved;
        objc_setAssociatedObject(v, &kWCLOrigBgColorKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_setImageClearedByUs(UIImageView *iv, BOOL clear) {
    if (!iv) return;
    UIImage *saved = objc_getAssociatedObject(iv, &kWCLOrigImgKey);
    if (clear) {
        if (iv.image && iv.image != wcl_clearImage()) {
            objc_setAssociatedObject(iv, &kWCLOrigImgKey, iv.image, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            iv.image = wcl_clearImage();
        }
    } else if (saved) {
        if (iv.image == wcl_clearImage()) {
            iv.image = saved;
        }
        objc_setAssociatedObject(iv, &kWCLOrigImgKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_clearLayersInView(UIView *v, CGFloat refW, CGFloat refH, BOOL topStripOnly, BOOL clear) {
    if (!v || !v.layer) return;
    if (clear) {
        if (v.layer.backgroundColor && CGColorGetAlpha(v.layer.backgroundColor) > 0.01) {
            if (!objc_getAssociatedObject(v.layer, &kWCLOrigLayerBgKey)) {
                objc_setAssociatedObject(v.layer, &kWCLOrigLayerBgKey,
                                         [UIColor colorWithCGColor:v.layer.backgroundColor],
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            v.layer.backgroundColor = [UIColor clearColor].CGColor;
        }
    } else {
        UIColor *savedBg = objc_getAssociatedObject(v.layer, &kWCLOrigLayerBgKey);
        if (savedBg) {
            v.layer.backgroundColor = savedBg.CGColor;
            objc_setAssociatedObject(v.layer, &kWCLOrigLayerBgKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }

    NSArray<CALayer *> *sublayers = [v.layer.sublayers copy];
    for (CALayer *layer in sublayers) {
        if ([layer.delegate isKindOfClass:[UIView class]]) continue;
        if (topStripOnly && (CGRectGetMinY(layer.frame) >= 120.0 || CGRectGetHeight(layer.frame) > 155.0)) {
            continue;
        }
        CGFloat lw = CGRectGetWidth(layer.frame);
        CGFloat lh = CGRectGetHeight(layer.frame);
        BOOL isBodyLayer = (lw >= refW * 0.60 && lh >= refH * 0.40);
        BOOL isStripLayer = (lw >= refW * 0.60 && lh >= 14.0 && lh <= 42.0);
        BOOL isLineLayer = (lw >= refW * 0.50 && lh > 0.0 && lh <= 2.0);
        BOOL isFilledLayer = ([layer isKindOfClass:[CAGradientLayer class]] ||
                              [layer isKindOfClass:[CAShapeLayer class]] ||
                              (layer.backgroundColor && CGColorGetAlpha(layer.backgroundColor) > 0.01));
        if ((isBodyLayer || isStripLayer || isLineLayer) && isFilledLayer) {
            if (clear) {
                if (![objc_getAssociatedObject(layer, &kWCLHiddenLayerKey) boolValue]) {
                    objc_setAssociatedObject(layer, &kWCLHiddenLayerKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
                if (!layer.hidden) layer.hidden = YES;
            } else if ([objc_getAssociatedObject(layer, &kWCLHiddenLayerKey) boolValue]) {
                layer.hidden = NO;
                objc_setAssociatedObject(layer, &kWCLHiddenLayerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
    }
}

static UIColor *wcl_presetColor(NSInteger index, BOOL isOutgoing, CGFloat alpha) {
    return [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
        BOOL dark = (trait.userInterfaceStyle == UIUserInterfaceStyleDark);
        if (isOutgoing) {
            switch (index) {
                case 1: return [UIColor colorWithRed:0.14 green:0.56 blue:0.98 alpha:alpha]; // 冰蓝
                case 2: return [UIColor colorWithRed:0.62 green:0.36 blue:0.96 alpha:alpha]; // 紫晶
                case 3: return [UIColor colorWithRed:0.96 green:0.40 blue:0.62 alpha:alpha]; // 玫粉
                case 4: return [UIColor colorWithWhite:(dark ? 0.95 : 1.0) alpha:alpha];     // 晶白
                default:
                    return dark ? [UIColor colorWithRed:0.16 green:0.80 blue:0.44 alpha:alpha]
                                : [UIColor colorWithRed:0.24 green:0.88 blue:0.48 alpha:alpha];
            }
        } else {
            switch (index) {
                case 1: return [UIColor colorWithRed:0.20 green:0.62 blue:0.98 alpha:alpha]; // 淡蓝
                case 2: return [UIColor colorWithRed:0.96 green:0.68 blue:0.24 alpha:alpha]; // 暖金
                case 3: return [UIColor colorWithWhite:0.46 alpha:alpha];                   // 烟灰
                default:
                    return dark ? [UIColor colorWithWhite:1.0 alpha:alpha * 0.65]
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

#pragma mark - Cached Safe Mesh Refraction Builder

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

static id wcl_cachedRefractionMesh(CGFloat strength) {
    if (strength <= 0.01) return nil;
    NSInteger bucket = (NSInteger)lround(MAX(0.0, MIN(1.0, strength)) * 20.0);
    if (bucket <= 0) return nil;

    static NSMutableDictionary<NSNumber *, id> *cache = nil;
    static BOOL checked = NO;
    static BOOL supported = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cache = [NSMutableDictionary dictionary];
    });

    id existing = cache[@(bucket)];
    if (existing) return existing;

    Class meshCls = NSClassFromString(@"CAMutableMeshTransform");
    SEL meshSel = NSSelectorFromString(@"meshTransform");
    SEL addVSel = NSSelectorFromString(@"addVertex:");
    SEL addFSel = NSSelectorFromString(@"addFace:");

    if (!checked) {
        checked = YES;
        supported = (meshCls != Nil &&
                     [meshCls respondsToSelector:meshSel] &&
                     wcl_meshSignatureMatches(meshCls, addVSel, addFSel));
    }
    if (!supported) return nil;

    CGFloat qStrength = (CGFloat)bucket / 20.0;
    @try {
        id mesh = ((id (*)(id, SEL))objc_msgSend)(meshCls, meshSel);
        if (!mesh) return nil;

        const int grid = 4; // 4x4 缓存网格，兼顾边缘折射弧度与滚动帧率
        CGFloat maxPull = 0.075 * qStrength;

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
        id copied = [mesh copy];
        if (copied) {
            cache[@(bucket)] = copied;
            return copied;
        }
    } @catch (NSException *e) {}
    return nil;
}

#pragma mark - View A: WCDFrostedBarView (主页底栏专用磨砂 · 参考 WeChatStyle WCDFauxGlassView)

@interface WCDFrostedBarView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) CAShapeLayer *borderLayer;
@property (nonatomic, assign) CGFloat glassCornerRadius;
@property (nonatomic, assign) CGFloat appliedCornerRadius;
@property (nonatomic, assign) CGRect appliedBounds;
@property (nonatomic, assign) CGFloat frostAlpha;
@property (nonatomic, assign) CGFloat appliedFrostAlpha;
@property (nonatomic, assign) BOOL enableShadow;
@property (nonatomic, assign) BOOL appliedShadow;
- (void)updateFrostAppearance;
@end

@implementation WCDFrostedBarView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;
        _glassCornerRadius = 27.0;
        _appliedCornerRadius = -1.0;
        _appliedBounds = CGRectNull;
        _frostAlpha = 0.14;
        _appliedFrostAlpha = -1.0;
        _enableShadow = YES;
        _appliedShadow = NO;

        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        _tintOverlay = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlay.userInteractionEnabled = NO;
        [_blurView.contentView addSubview:_tintOverlay];

        _borderLayer = [CAShapeLayer layer];
        _borderLayer.fillColor = [UIColor clearColor].CGColor;
        CGFloat scale = MAX([UIScreen mainScreen].scale, 1.0);
        _borderLayer.lineWidth = 1.0 / scale;
        [_blurView.contentView.layer addSublayer:_borderLayer];

        [self updateFrostAppearance];
    }
    return self;
}

- (void)updateFrostAppearance {
    BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    CGFloat a = MAX(0.0, MIN(0.65, self.frostAlpha));
    self.tintOverlay.backgroundColor = dark
        ? [UIColor colorWithWhite:0.12 alpha:a]
        : [UIColor colorWithWhite:1.0 alpha:a];
    self.borderLayer.strokeColor = dark
        ? [UIColor colorWithWhite:1.0 alpha:0.16].CGColor
        : [UIColor colorWithWhite:1.0 alpha:0.42].CGColor;
    self.appliedFrostAlpha = a;
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateFrostAppearance];
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGRectIsEmpty(self.bounds)) return;

    BOOL geoChanged = (!CGRectEqualToRect(self.bounds, self.appliedBounds) ||
                       fabs(self.glassCornerRadius - self.appliedCornerRadius) > 0.1 ||
                       self.enableShadow != self.appliedShadow);
    if (fabs(self.frostAlpha - self.appliedFrostAlpha) > 0.005) {
        [self updateFrostAppearance];
    }
    if (!geoChanged) return;

    self.appliedBounds = self.bounds;
    self.appliedCornerRadius = self.glassCornerRadius;
    self.appliedShadow = self.enableShadow;

    CGFloat r = self.glassCornerRadius;
    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = r;
    self.tintOverlay.frame = self.blurView.bounds;
    self.borderLayer.frame = self.blurView.bounds;

    if (r > 0.0) {
        CGFloat inset = self.borderLayer.lineWidth * 0.5;
        CGRect rect = CGRectInset(self.blurView.bounds, inset, inset);
        if (!CGRectIsEmpty(rect)) {
            self.borderLayer.path = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:r].CGPath;
        }
    } else {
        UIBezierPath *line = [UIBezierPath bezierPath];
        [line moveToPoint:CGPointMake(0, 0.5)];
        [line addLineToPoint:CGPointMake(self.bounds.size.width, 0.5)];
        self.borderLayer.path = line.CGPath;
    }

    if (self.enableShadow && r > 0.0) {
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.10;
        self.layer.shadowOffset = CGSizeMake(0, 4);
        self.layer.shadowRadius = 10;
        self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:r].CGPath;
    } else {
        self.layer.shadowOpacity = 0.0;
        self.layer.shadowPath = nil;
    }
}

@end

#pragma mark - View B: WCLLiquidCapsuleView (聊天底栏/输入框/气泡/红包转账专用液态胶囊)

@interface WCLLiquidCapsuleView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) CAGradientLayer *topGlossLayer;
@property (nonatomic, strong) CAGradientLayer *bottomCausticLayer;
@property (nonatomic, strong) CAGradientLayer *outerRefractionGradient;
@property (nonatomic, strong) CAShapeLayer *outerRefractionMask;
@property (nonatomic, strong) CAShapeLayer *innerRimLayer;

@property (nonatomic, assign) BOOL capsuleMode;
@property (nonatomic, assign) CGFloat maxCornerRadius;
@property (nonatomic, assign) CGFloat refractionStrength;
@property (nonatomic, assign) BOOL meshEnabled;
@property (nonatomic, assign) BOOL enableShadow;
@property (nonatomic, strong) UIColor *glassTintColor;

@property (nonatomic, assign) CGRect appliedBounds;
@property (nonatomic, assign) CGFloat appliedRadius;
@property (nonatomic, assign) CGFloat appliedRefract;
@property (nonatomic, assign) CGFloat appliedMeshStrength;
@property (nonatomic, assign) BOOL appliedMeshState;
@property (nonatomic, assign) BOOL appliedShadow;
@property (nonatomic, assign) NSInteger appliedColorIdx;
@property (nonatomic, assign) BOOL appliedOutgoing;
@property (nonatomic, assign) CGFloat appliedTintAlpha;

- (void)refreshOpticalLayers;
- (void)applyBackdropMeshIfNeeded;
@end

@implementation WCLLiquidCapsuleView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;

        _capsuleMode = YES;
        _maxCornerRadius = 22.0;
        _refractionStrength = 0.80;
        _meshEnabled = NO;
        _enableShadow = YES;

        _appliedBounds = CGRectNull;
        _appliedRadius = -1.0;
        _appliedRefract = -1.0;
        _appliedMeshStrength = -1.0;
        _appliedMeshState = NO;
        _appliedShadow = NO;
        _appliedColorIdx = -99;
        _appliedOutgoing = NO;
        _appliedTintAlpha = -1.0;

        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        _tintOverlay = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlay.userInteractionEnabled = NO;
        _tintOverlay.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
        [_blurView.contentView addSubview:_tintOverlay];

        // 1. 顶部液态弧面高光
        _topGlossLayer = [CAGradientLayer layer];
        _topGlossLayer.locations = @[@0.0, @0.32, @1.0];
        _topGlossLayer.startPoint = CGPointMake(0.5, 0.0);
        _topGlossLayer.endPoint = CGPointMake(0.5, 0.52);
        [_blurView.contentView.layer addSublayer:_topGlossLayer];

        // 2. 底部柔和焦散反光
        _bottomCausticLayer = [CAGradientLayer layer];
        _bottomCausticLayer.locations = @[@0.0, @0.65, @1.0];
        _bottomCausticLayer.startPoint = CGPointMake(0.5, 0.45);
        _bottomCausticLayer.endPoint = CGPointMake(0.5, 1.0);
        [_blurView.contentView.layer addSublayer:_bottomCausticLayer];

        // 3. 外层 45° 光学折射描边（模拟玻璃厚度 Fresnel 高光）
        _outerRefractionGradient = [CAGradientLayer layer];
        _outerRefractionGradient.locations = @[@0.0, @0.28, @0.72, @1.0];
        _outerRefractionGradient.startPoint = CGPointMake(0.0, 0.0);
        _outerRefractionGradient.endPoint = CGPointMake(1.0, 1.0);
        _outerRefractionMask = [CAShapeLayer layer];
        _outerRefractionMask.fillColor = [UIColor clearColor].CGColor;
        _outerRefractionMask.strokeColor = [UIColor whiteColor].CGColor;
        _outerRefractionGradient.mask = _outerRefractionMask;
        [_blurView.contentView.layer addSublayer:_outerRefractionGradient];

        // 4. 内侧微弱倒角光环
        _innerRimLayer = [CAShapeLayer layer];
        _innerRimLayer.fillColor = [UIColor clearColor].CGColor;
        _innerRimLayer.lineWidth = 0.6;
        [_blurView.contentView.layer addSublayer:_innerRimLayer];

        [self refreshOpticalLayers];
    }
    return self;
}

- (void)setGlassTintColor:(UIColor *)glassTintColor {
    _glassTintColor = glassTintColor;
    self.tintOverlay.backgroundColor = glassTintColor ?: [UIColor colorWithWhite:1.0 alpha:0.06];
}

- (void)refreshOpticalLayers {
    CGFloat r = MAX(0.0, MIN(1.0, self.refractionStrength));
    BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    CGFloat topAlpha = (dark ? 0.34 : 0.56) * r;
    CGFloat rimBright = (dark ? 0.72 : 0.96) * r;
    CGFloat rimSec = (dark ? 0.52 : 0.74) * r;

    self.topGlossLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha * 0.22].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];
    self.bottomCausticLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.06 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.24 * r].CGColor
    ];
    self.outerRefractionGradient.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:rimBright].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.22 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.05 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:rimSec].CGColor
    ];
    self.outerRefractionMask.lineWidth = 0.8 + 0.9 * r;
    self.innerRimLayer.strokeColor = [UIColor colorWithWhite:1.0 alpha:(dark ? 0.14 : 0.28) * r].CGColor;
    self.appliedRefract = r;
}

- (void)applyBackdropMeshIfNeeded {
    BOOL wantMesh = self.meshEnabled && !CGRectIsEmpty(self.bounds) && (self.refractionStrength > 0.01);

    for (UIView *sub in self.blurView.subviews) {
        if (sub == self.blurView.contentView) continue;
        NSString *clsName = NSStringFromClass([sub class]);
        if ([clsName containsString:@"VisualEffectSubview"]) {
            if (sub.alpha > 0.06) sub.alpha = 0.04;
        }
        if ([clsName containsString:@"BackdropView"]) {
            if (wantMesh) {
                if (!self.appliedMeshState || fabs(self.appliedMeshStrength - self.refractionStrength) > 0.04) {
                    id mesh = wcl_cachedRefractionMesh(self.refractionStrength);
                    if (mesh) {
                        @try {
                            [sub.layer setValue:mesh forKey:@"meshTransform"];
                            self.appliedMeshState = YES;
                            self.appliedMeshStrength = self.refractionStrength;
                        } @catch (NSException *e) {}
                    }
                }
            } else if (self.appliedMeshState) {
                @try {
                    [sub.layer setValue:nil forKey:@"meshTransform"];
                } @catch (NSException *e) {}
                self.appliedMeshState = NO;
                self.appliedMeshStrength = -1.0;
            }
        }
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self refreshOpticalLayers];
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGRectIsEmpty(self.bounds)) return;

    if (fabs(self.refractionStrength - self.appliedRefract) > 0.005) {
        [self refreshOpticalLayers];
    }
    [self applyBackdropMeshIfNeeded];

    CGFloat halfH = self.bounds.size.height * 0.5;
    CGFloat radius = self.capsuleMode ? MIN(halfH, self.maxCornerRadius) : self.maxCornerRadius;
    radius = MAX(0.0, MIN(radius, MIN(halfH, self.bounds.size.width * 0.5)));

    BOOL geoChanged = (!CGRectEqualToRect(self.bounds, self.appliedBounds) ||
                       fabs(radius - self.appliedRadius) > 0.1 ||
                       self.enableShadow != self.appliedShadow);
    if (!geoChanged) return;

    self.appliedBounds = self.bounds;
    self.appliedRadius = radius;
    self.appliedShadow = self.enableShadow;

    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = radius;
    self.tintOverlay.frame = self.blurView.bounds;
    self.topGlossLayer.frame = self.blurView.bounds;
    self.bottomCausticLayer.frame = self.blurView.bounds;
    self.outerRefractionGradient.frame = self.blurView.bounds;
    self.outerRefractionMask.frame = self.blurView.bounds;
    self.innerRimLayer.frame = self.blurView.bounds;

    CGFloat outerInset = self.outerRefractionMask.lineWidth * 0.5;
    CGRect outerRect = CGRectInset(self.blurView.bounds, outerInset, outerInset);
    if (!CGRectIsEmpty(outerRect)) {
        self.outerRefractionMask.path = [UIBezierPath bezierPathWithRoundedRect:outerRect cornerRadius:radius].CGPath;
    }

    CGRect innerRect = CGRectInset(self.blurView.bounds, 2.0, 2.0);
    if (!CGRectIsEmpty(innerRect)) {
        CGFloat innerR = MAX(0.0, radius - 1.5);
        self.innerRimLayer.path = [UIBezierPath bezierPathWithRoundedRect:innerRect cornerRadius:innerR].CGPath;
    }

    if (self.enableShadow && radius > 0.0) {
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.14;
        self.layer.shadowOffset = CGSizeMake(0, 5);
        self.layer.shadowRadius = 11;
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

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 4; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"微信主页底栏（磨砂 · 参考 WeChatStyle）";
    if (section == 1) return @"聊天窗口底栏与输入框（液态 · 参考 2.0.1）";
    if (section == 2) return @"聊天气泡与红包/转账（液态胶囊 · 参考 2.0.1）";
    return @"气泡颜色预设";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) return @"开启「隐藏底栏文字」后，底栏图标会自动垂直居中并按滑块倍率放大（红点/数字角标保留）。";
    if (section == 1) return @"关闭「整条输入栏大胶囊」时，底栏外围完全透明，输入框与按钮各自悬浮。";
    if (section == 2) return @"红包/转账气泡会移除默认红橙底色，并与普通文字气泡共用同一套液态胶囊样式与配色；「网格实时折射（实验性）」默认关闭。";
    return @"调节后返回聊天页面或轻滑即可刷新；长按主页底栏 1.2 秒也可打开本设置页。";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 6;
    if (section == 1) return 4;
    if (section == 2) return 6;
    return 2;
}

- (UITableViewCell *)wcl_switchCell:(NSString *)title on:(BOOL)on tag:(NSInteger)tag {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.textLabel.text = title;
    UISwitch *sw = [[UISwitch alloc] init];
    sw.on = on;
    sw.tag = tag;
    [sw addTarget:self action:@selector(wcl_switchChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = sw;
    return cell;
}

- (UITableViewCell *)wcl_sliderCell:(NSString *)title min:(float)min max:(float)max val:(float)val tag:(NSInteger)tag {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.textLabel.text = title;
    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 132, 30)];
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
        if (indexPath.row == 0) return [self wcl_switchCell:@"隐藏原微信底栏背景" on:gPrefs.tabHideBg tag:100];
        if (indexPath.row == 1) return [self wcl_switchCell:@"底栏磨砂玻璃" on:gPrefs.tabFrostEnabled tag:101];
        if (indexPath.row == 2) return [self wcl_switchCell:@"底栏悬浮胶囊样式" on:gPrefs.tabFloating tag:102];
        if (indexPath.row == 3) return [self wcl_switchCell:@"隐藏底栏文字（图标居中放大）" on:gPrefs.tabHideLabels tag:103];
        if (indexPath.row == 4) {
            return [self wcl_sliderCell:[NSString stringWithFormat:@"磨砂度 (%.2f)", (double)gPrefs.tabFrostAlpha]
                                    min:0.0 max:0.55 val:(float)gPrefs.tabFrostAlpha tag:200];
        }
        return [self wcl_sliderCell:[NSString stringWithFormat:@"图标放大 (%.2fx)", (double)gPrefs.tabIconScale]
                                min:1.00 max:1.50 val:(float)gPrefs.tabIconScale tag:204];
    }
    if (indexPath.section == 1) {
        if (indexPath.row == 0) return [self wcl_switchCell:@"聊天底栏背景透明" on:gPrefs.chatBarClearBg tag:104];
        if (indexPath.row == 1) return [self wcl_switchCell:@"整条输入栏大胶囊" on:gPrefs.chatBarCapsule tag:105];
        if (indexPath.row == 2) return [self wcl_switchCell:@"输入框液态胶囊" on:gPrefs.inputCapsule tag:106];
        return [self wcl_switchCell:@"底栏按钮液态圆片" on:gPrefs.chatBtnsGlass tag:107];
    }
    if (indexPath.section == 2) {
        if (indexPath.row == 0) return [self wcl_switchCell:@"聊天气泡液态胶囊" on:gPrefs.bubbleEnabled tag:108];
        if (indexPath.row == 1) return [self wcl_switchCell:@"红包/转账气泡液态胶囊" on:gPrefs.payBubbleEnabled tag:109];
        if (indexPath.row == 2) return [self wcl_switchCell:@"网格实时折射（实验性）" on:gPrefs.meshEnabled tag:110];
        if (indexPath.row == 3) {
            return [self wcl_sliderCell:[NSString stringWithFormat:@"透明度 (%.2f)", (double)gPrefs.bubbleAlpha]
                                    min:0.02 max:0.55 val:(float)gPrefs.bubbleAlpha tag:201];
        }
        if (indexPath.row == 4) {
            return [self wcl_sliderCell:[NSString stringWithFormat:@"折射率 (%.2f)", (double)gPrefs.refractionStrength]
                                    min:0.0 max:1.0 val:(float)gPrefs.refractionStrength tag:202];
        }
        return [self wcl_sliderCell:[NSString stringWithFormat:@"胶囊圆角 (%.0f)", (double)gPrefs.bubbleMaxRadius]
                                min:12.0 max:28.0 val:(float)gPrefs.bubbleMaxRadius tag:203];
    }

    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    NSArray *items = (indexPath.row == 0) ? @[@"绿", @"蓝", @"紫", @"粉", @"白"] : @[@"透白", @"淡蓝", @"暖金", @"烟灰"];
    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:items];
    seg.frame = CGRectMake(0, 0, 224, 30);
    seg.selectedSegmentIndex = (indexPath.row == 0) ? gPrefs.bubbleOutColorIdx : gPrefs.bubbleInColorIdx;
    seg.tag = (indexPath.row == 0) ? 300 : 301;
    [seg addTarget:self action:@selector(wcl_segChanged:) forControlEvents:UIControlEventValueChanged];
    cell.textLabel.text = (indexPath.row == 0) ? @"发出" : @"接收";
    cell.accessoryView = seg;
    return cell;
}

- (void)wcl_switchChanged:(UISwitch *)sw {
    NSArray *keys = @[
        kWCLTabHideBgKey, kWCLTabFrostEnabledKey, kWCLTabFloatingKey, kWCLTabHideLabelsKey,
        kWCLChatBarClearBgKey, kWCLChatBarCapsuleKey, kWCLInputCapsuleKey, kWCLChatBtnsGlassKey,
        kWCLBubbleEnabledKey, kWCLPayBubbleEnabledKey, kWCLMeshEnabledKey
    ];
    NSInteger idx = sw.tag - 100;
    if (idx >= 0 && idx < (NSInteger)keys.count) {
        [[NSUserDefaults standardUserDefaults] setBool:sw.isOn forKey:keys[idx]];
        wcl_notifyChanged();
    }
}

- (void)wcl_sliderChanged:(UISlider *)slider {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    UIView *v = slider.superview;
    while (v && ![v isKindOfClass:[UITableViewCell class]]) {
        v = v.superview;
    }
    UITableViewCell *cell = (UITableViewCell *)v;

    if (slider.tag == 200) {
        [ud setDouble:slider.value forKey:kWCLTabFrostAlphaKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"磨砂度 (%.2f)", (double)slider.value];
    } else if (slider.tag == 201) {
        [ud setDouble:slider.value forKey:kWCLBubbleAlphaKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"透明度 (%.2f)", (double)slider.value];
    } else if (slider.tag == 202) {
        [ud setDouble:slider.value forKey:kWCLBubbleRefractKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"折射率 (%.2f)", (double)slider.value];
    } else if (slider.tag == 203) {
        [ud setDouble:slider.value forKey:kWCLBubbleRadiusKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"胶囊圆角 (%.0f)", (double)slider.value];
    } else if (slider.tag == 204) {
        [ud setDouble:slider.value forKey:kWCLTabIconScaleKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"图标放大 (%.2fx)", (double)slider.value];
    }
    wcl_notifyChanged();
}

- (void)wcl_segChanged:(UISegmentedControl *)seg {
    NSString *key = (seg.tag == 300) ? kWCLBubbleOutColorKey : kWCLBubbleInColorKey;
    [[NSUserDefaults standardUserDefaults] setInteger:seg.selectedSegmentIndex forKey:key];
    wcl_notifyChanged();
}

@end

#pragma mark - 1. 微信主页底栏 (磨砂 + 隐藏底栏文字 & 图标自动居中放大)

static void (*orig_tabLayoutSubviews)(id, SEL) = NULL;
static void (*orig_mmTabLayoutSubviews)(id, SEL) = NULL;
static void (*orig_tabBtnLayoutSubviews)(id, SEL) = NULL;
static void (*orig_mmTabBtnLayoutSubviews)(id, SEL) = NULL;

@interface WCLActionHelper : NSObject
+ (instancetype)shared;
- (void)handleTabLongPress:(UILongPressGestureRecognizer *)g;
@end

@implementation WCLActionHelper
+ (instancetype)shared {
    static WCLActionHelper *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ inst = [WCLActionHelper new]; });
    return inst;
}
- (void)handleTabLongPress:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    UIViewController *topVC = wcl_topViewController();
    if (!topVC || ([topVC isKindOfClass:[UINavigationController class]] && [((UINavigationController *)topVC).topViewController isKindOfClass:[WCLGlassSettingsViewController class]])) {
        return;
    }
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[WCLGlassSettingsViewController new]];
    [topVC presentViewController:nav animated:YES completion:nil];
}
@end

static BOOL wcl_isBadgeView(UIView *v) {
    NSString *cls = NSStringFromClass([v class]);
    if ([cls containsString:@"Badge"] || [cls containsString:@"RedDot"] ||
        [cls containsString:@"Unread"] || [cls containsString:@"Count"] ||
        [cls containsString:@"Num"]) {
        return YES;
    }
    if (v.superview) {
        NSString *sCls = NSStringFromClass([v.superview class]);
        if ([sCls containsString:@"Badge"] || [sCls containsString:@"RedDot"] || [sCls containsString:@"Unread"]) {
            return YES;
        }
    }
    return NO;
}

static BOOL wcl_isBadgeLabel(UILabel *label) {
    if (!label || wcl_isBadgeView(label)) return YES;
    NSString *txt = [label.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (txt.length == 0) return NO;
    NSCharacterSet *nonDigits = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789+"] invertedSet];
    if ([txt rangeOfCharacterFromSet:nonDigits].location == NSNotFound) return YES;
    if ([txt isEqualToString:@"..."] || [txt isEqualToString:@"•"]) return YES;
    return NO;
}

static BOOL wcl_viewIsOrContainsTabItem(UIView *v) {
    if ([v isKindOfClass:[UIControl class]]) return YES;
    NSString *cls = NSStringFromClass([v class]);
    if ([cls containsString:@"Button"] || [cls containsString:@"Item"] ||
        [cls containsString:@"Badge"] || [cls containsString:@"RedDot"]) {
        return YES;
    }
    for (UIView *child in v.subviews) {
        if ([child isKindOfClass:[UIControl class]]) return YES;
        NSString *cCls = NSStringFromClass([child class]);
        if ([cCls containsString:@"Button"] || [cCls containsString:@"Item"] ||
            [cCls containsString:@"Badge"] || [cCls containsString:@"RedDot"]) {
            return YES;
        }
    }
    return NO;
}

static UIView *wcl_findOwnerTabView(UIView *btn) {
    UIView *p = btn.superview;
    for (int i = 0; i < 3 && p; i++) {
        if ([p isKindOfClass:[UITabBar class]] || [NSStringFromClass([p class]) containsString:@"TabBar"]) {
            return p;
        }
        p = p.superview;
    }
    return nil;
}

static void wcl_adjustTabButton(UIView *btn, UIView *ownerTab) {
    if (!btn || CGRectIsEmpty(btn.bounds)) return;
    if ([objc_getAssociatedObject(btn, &kWCLTabBtnBusyKey) boolValue]) return;
    objc_setAssociatedObject(btn, &kWCLTabBtnBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    BOOL hideLabels = gPrefs.tabHideLabels;
    CGFloat iconScale = MAX(1.0, MIN(1.5, gPrefs.tabIconScale));
    UIView *tabView = ownerTab ?: wcl_findOwnerTabView(btn);

    CGFloat targetY = CGRectGetMidY(btn.bounds);
    if (tabView) {
        UIView *frost = [tabView viewWithTag:kWCLTabFrostTag];
        CGFloat refMidY;
        if (frost && !frost.hidden && !CGRectIsEmpty(frost.frame)) {
            refMidY = CGRectGetMidY(frost.frame);
        } else {
            CGFloat contentH = MAX(49.0, tabView.bounds.size.height - tabView.safeAreaInsets.bottom);
            refMidY = contentH * 0.5;
        }
        CGFloat convertedY = [tabView convertPoint:CGPointMake(0, refMidY) toView:btn].y;
        if (convertedY >= btn.bounds.size.height * 0.10 && convertedY <= btn.bounds.size.height * 0.90) {
            targetY = convertedY;
        }
    }

    NSMutableArray<UIView *> *toCheck = [NSMutableArray array];
    for (UIView *sub in btn.subviews) {
        [toCheck addObject:sub];
        if (!wcl_isBadgeView(sub) && ![sub isKindOfClass:[UILabel class]] && ![sub isKindOfClass:[UIImageView class]]) {
            for (UIView *child in sub.subviews) {
                [toCheck addObject:child];
            }
        }
    }

    NSMutableArray<UIView *> *priorityIcons = [NSMutableArray array];
    NSMutableArray<UIView *> *fallbackIcons = [NSMutableArray array];
    for (UIView *v in toCheck) {
        if ([v isKindOfClass:[UILabel class]]) {
            UILabel *lbl = (UILabel *)v;
            if (!wcl_isBadgeLabel(lbl)) {
                wcl_setViewHiddenByUs(lbl, hideLabels);
            }
            continue;
        }
        if (wcl_isBadgeView(v)) continue;

        NSString *cls = NSStringFromClass([v class]);
        if ([cls containsString:@"SwappableImageView"] || [cls containsString:@"TabBarIcon"] || [cls containsString:@"IconImageView"]) {
            [priorityIcons addObject:v];
        } else if ([v isKindOfClass:[UIImageView class]]) {
            UIImageView *iv = (UIImageView *)v;
            CGFloat w = iv.bounds.size.width;
            CGFloat h = iv.bounds.size.height;
            if (w >= 16.0 && w <= 48.0 && h >= 16.0 && h <= 48.0 && iv.image != nil) {
                [fallbackIcons addObject:iv];
            }
        }
    }

    NSArray<UIView *> *icons = (priorityIcons.count > 0) ? priorityIcons : fallbackIcons;
    for (UIView *icon in icons) {
        if (hideLabels) {
            objc_setAssociatedObject(icon, &kWCLIconScaledByUsKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            CGPoint targetCenter = CGPointMake(CGRectGetMidX(btn.bounds), targetY);
            if (icon.superview && icon.superview != btn) {
                targetCenter = [btn convertPoint:targetCenter toView:icon.superview];
            }
            if (fabs(icon.center.x - targetCenter.x) > 0.5 || fabs(icon.center.y - targetCenter.y) > 0.5) {
                icon.center = targetCenter;
            }
            CGAffineTransform t = CGAffineTransformMakeScale(iconScale, iconScale);
            if (!CGAffineTransformEqualToTransform(icon.transform, t)) {
                icon.transform = t;
            }
        } else if ([objc_getAssociatedObject(icon, &kWCLIconScaledByUsKey) boolValue]) {
            icon.transform = CGAffineTransformIdentity;
            objc_setAssociatedObject(icon, &kWCLIconScaledByUsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [btn setNeedsLayout];
        }
    }

    objc_setAssociatedObject(btn, &kWCLTabBtnBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_tabBtnLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_tabBtnLayoutSubviews) orig_tabBtnLayoutSubviews(self, _cmd);
    wcl_adjustTabButton(self, nil);
}

static void wcl_mmTabBtnLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_mmTabBtnLayoutSubviews) orig_mmTabBtnLayoutSubviews(self, _cmd);
    wcl_adjustTabButton(self, nil);
}

static void wcl_setupTabTools(UIView *tabView) {
    if (objc_getAssociatedObject(tabView, &kWCLTabInitKey)) return;
    objc_setAssociatedObject(tabView, &kWCLTabInitKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:[WCLActionHelper shared] action:@selector(handleTabLongPress:)];
    lp.minimumPressDuration = 1.2;
    [tabView addGestureRecognizer:lp];

    __weak UIView *weakTab = tabView;
    [[NSNotificationCenter defaultCenter] addObserverForName:kWCLSettingsChangedNote object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
        [weakTab setNeedsLayout];
        [weakTab layoutIfNeeded];
        for (UIView *sub in weakTab.subviews) {
            if (wcl_viewIsOrContainsTabItem(sub)) {
                [sub setNeedsLayout];
            }
        }
    }];
}

static void wcl_applyTabFrostedBar(UIView *tabView) {
    if (!tabView || CGRectIsEmpty(tabView.bounds)) return;
    wcl_setupTabTools(tabView);

    BOOL hideBg = gPrefs.tabHideBg;
    BOOL frostOn = gPrefs.tabFrostEnabled;
    BOOL floating = gPrefs.tabFloating;

    // 1. 隐藏或恢复原微信底栏背景
    if ([tabView isKindOfClass:[UITabBar class]]) {
        UITabBar *tb = (UITabBar *)tabView;
        if (!objc_getAssociatedObject(tb, &kWCLTabOrigOpaqueKey)) {
            objc_setAssociatedObject(tb, &kWCLTabOrigOpaqueKey, @(tb.opaque), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(tb, &kWCLTabOrigTransKey, @(tb.translucent), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (tb.backgroundImage) objc_setAssociatedObject(tb, &kWCLTabOrigBgImgKey, tb.backgroundImage, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (tb.shadowImage) objc_setAssociatedObject(tb, &kWCLTabOrigShImgKey, tb.shadowImage, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (@available(iOS 15.0, *)) {
                if (tb.standardAppearance) objc_setAssociatedObject(tb, &kWCLTabOrigAppKey, tb.standardAppearance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }

        if (hideBg) {
            if (![tb.backgroundColor isEqual:[UIColor clearColor]]) tb.backgroundColor = [UIColor clearColor];
            tb.opaque = NO;
            tb.translucent = YES;
            tb.clipsToBounds = NO;
            if (tb.backgroundImage != wcl_clearImage()) tb.backgroundImage = wcl_clearImage();
            if (tb.shadowImage != wcl_clearImage()) tb.shadowImage = wcl_clearImage();
            if (@available(iOS 15.0, *)) {
                UITabBarAppearance *app = [[UITabBarAppearance alloc] init];
                [app configureWithTransparentBackground];
                app.backgroundColor = [UIColor clearColor];
                app.shadowColor = [UIColor clearColor];
                tb.standardAppearance = app;
                tb.scrollEdgeAppearance = app;
            }
        } else {
            if (tb.backgroundImage == wcl_clearImage()) {
                tb.backgroundImage = objc_getAssociatedObject(tb, &kWCLTabOrigBgImgKey);
            }
            if (tb.shadowImage == wcl_clearImage()) {
                tb.shadowImage = objc_getAssociatedObject(tb, &kWCLTabOrigShImgKey);
            }
            if (@available(iOS 15.0, *)) {
                UITabBarAppearance *origApp = objc_getAssociatedObject(tb, &kWCLTabOrigAppKey);
                if (origApp && tb.standardAppearance != origApp) {
                    tb.standardAppearance = origApp;
                    tb.scrollEdgeAppearance = origApp;
                }
            }
        }
    } else if (hideBg) {
        if (![tabView.backgroundColor isEqual:[UIColor clearColor]]) tabView.backgroundColor = [UIColor clearColor];
    }

    if (hideBg && tabView.superview && [NSStringFromClass([tabView.superview class]) containsString:@"TabBar"]) {
        if (![tabView.superview.backgroundColor isEqual:[UIColor clearColor]]) {
            tabView.superview.backgroundColor = [UIColor clearColor];
        }
    }

    CGRect itemUnion = CGRectNull;
    NSMutableArray<UIView *> *tabButtons = [NSMutableArray array];
    for (UIView *sub in tabView.subviews) {
        if (sub.tag == kWCLTabFrostTag) continue;
        if (wcl_viewIsOrContainsTabItem(sub)) {
            if (!sub.hidden && !CGRectIsEmpty(sub.frame)) {
                itemUnion = CGRectIsNull(itemUnion) ? sub.frame : CGRectUnion(itemUnion, sub.frame);
                [tabButtons addObject:sub];
            }
            continue;
        }
        NSString *cls = NSStringFromClass([sub class]);
        BOOL isSysBg = ([cls containsString:@"BarBackground"] ||
                        [cls containsString:@"Backdrop"] ||
                        [cls containsString:@"VisualEffect"] ||
                        [cls containsString:@"LiquidGlassBG"] ||
                        [sub isKindOfClass:[UIImageView class]] ||
                        CGRectGetWidth(sub.frame) >= CGRectGetWidth(tabView.bounds) - 4.0);
        if (isSysBg) {
            wcl_setViewHiddenByUs(sub, hideBg);
        }
    }

    // 2. 放置简洁磨砂胶囊视图（无液态折射/高光）
    WCDFrostedBarView *frost = (WCDFrostedBarView *)[tabView viewWithTag:kWCLTabFrostTag];
    if (!frostOn) {
        if (frost && !frost.hidden) frost.hidden = YES;
    } else {
        if (!frost) {
            frost = [[WCDFrostedBarView alloc] initWithFrame:tabView.bounds];
            frost.tag = kWCLTabFrostTag;
            [tabView insertSubview:frost atIndex:0];
        }
        if (frost.hidden) frost.hidden = NO;
        frost.frostAlpha = gPrefs.tabFrostAlpha;

        CGRect targetFrame;
        CGFloat radius;
        if (floating) {
            CGFloat barH = 54.0;
            CGFloat y = -1.0;
            if (!CGRectIsNull(itemUnion) && CGRectGetHeight(itemUnion) >= 34.0 && CGRectGetHeight(itemUnion) <= 68.0) {
                barH = MAX(50.0, MIN(60.0, CGRectGetHeight(itemUnion) + 6.0));
                y = CGRectGetMidY(itemUnion) - barH * 0.5;
            } else {
                CGFloat contentH = MAX(49.0, tabView.bounds.size.height - tabView.safeAreaInsets.bottom);
                y = (contentH - barH) * 0.5;
            }
            targetFrame = CGRectMake(14.0, y, MAX(0.0, tabView.bounds.size.width - 28.0), barH);
            radius = barH * 0.5;
        } else {
            targetFrame = tabView.bounds;
            radius = 0.0;
        }

        if (!CGRectEqualToRect(frost.frame, targetFrame) ||
            fabs(frost.glassCornerRadius - radius) > 0.1 ||
            frost.enableShadow != floating) {
            frost.frame = targetFrame;
            frost.glassCornerRadius = radius;
            frost.enableShadow = floating;
            [frost setNeedsLayout];
        } else if (fabs(frost.frostAlpha - frost.appliedFrostAlpha) > 0.005) {
            [frost updateFrostAppearance];
        }

        if (tabView.subviews.firstObject != frost) [tabView sendSubviewToBack:frost];
    }

    // 3. 隐藏底栏文字并居中放大图标
    for (UIView *btn in tabButtons) {
        wcl_adjustTabButton(btn, tabView);
    }
}

static void wcl_tabLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_tabLayoutSubviews) orig_tabLayoutSubviews(self, _cmd);
    if ([objc_getAssociatedObject(self, &kWCLTabBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_applyTabFrostedBar(self);
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_mmTabLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_mmTabLayoutSubviews) orig_mmTabLayoutSubviews(self, _cmd);
    if ([objc_getAssociatedObject(self, &kWCLTabBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_applyTabFrostedBar(self);
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

#pragma mark - 2. 聊天窗口底栏背景透明与输入框液态胶囊

static void (*orig_inputBarLayout)(id, SEL) = NULL;
static void (*orig_inputToolLayout)(id, SEL) = NULL;
static void (*orig_growLayout)(id, SEL) = NULL;

static void wcl_setupInputObserver(UIView *v) {
    if (objc_getAssociatedObject(v, &kWCLInputInitKey)) return;
    objc_setAssociatedObject(v, &kWCLInputInitKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakV = v;
    [[NSNotificationCenter defaultCenter] addObserverForName:kWCLSettingsChangedNote object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
        [weakV setNeedsLayout];
        [weakV layoutIfNeeded];
    }];
}

static void wcl_applyLiquidProps(WCLLiquidCapsuleView *glass, BOOL isOutgoing, NSInteger colorIdx, CGFloat alpha) {
    glass.refractionStrength = gPrefs.refractionStrength;
    glass.meshEnabled = gPrefs.meshEnabled;
    if (glass.appliedColorIdx != colorIdx ||
        glass.appliedOutgoing != isOutgoing ||
        fabs(glass.appliedTintAlpha - alpha) > 0.004) {
        glass.appliedColorIdx = colorIdx;
        glass.appliedOutgoing = isOutgoing;
        glass.appliedTintAlpha = alpha;
        glass.glassTintColor = wcl_presetColor(colorIdx, isOutgoing, alpha);
    }
}

static BOOL wcl_containsInteractiveOrInput(UIView *v) {
    NSString *cls = NSStringFromClass([v class]);
    if ([v isKindOfClass:[UIControl class]] || [v isKindOfClass:[UITextView class]] ||
        [v isKindOfClass:[UITextField class]] || [cls containsString:@"GrowText"] ||
        [cls containsString:@"Button"]) {
        return YES;
    }
    for (UIView *c in v.subviews) {
        if (wcl_containsInteractiveOrInput(c)) return YES;
    }
    return NO;
}

static BOOL wcl_isPanelOrProtectedView(UIView *v) {
    NSString *cls = NSStringFromClass([v class]);
    if ([v isKindOfClass:[UICollectionView class]] || [v isKindOfClass:[UITableView class]]) return YES;
    NSArray *tokens = @[@"Emoticon", @"Panel", @"Board", @"ToolPage", @"Record", @"VoiceInput", @"Dictation", @"Menu", @"Popup"];
    for (NSString *tok in tokens) {
        if ([cls containsString:tok]) return YES;
    }
    return NO;
}

static void wcl_clearKnownInputBgIvars(UIView *barView, BOOL clearBg) {
    static const char *const kIvars[] = {
        "m_bgView", "m_bgImageView", "m_blurView", "m_inputBgImageView",
        "m_inputBarBgView", "m_topLine", "m_topLineView", "m_dividerView",
        "m_bottomBgView", "m_safeAreaBgView", "m_visualEffectView",
        "m_backgroundView", "m_toolBarBgView", "m_toolViewBg"
    };
    for (size_t i = 0; i < sizeof(kIvars) / sizeof(kIvars[0]); i++) {
        id obj = wcl_safeObjectIvar(barView, kIvars[i]);
        if ([obj isKindOfClass:[UIView class]]) {
            UIView *v = (UIView *)obj;
            if (v.tag == kWCLChatBarTag || v.tag == kWCLInputGlassTag || v.tag == kWCLChatBtnTag) continue;
            if (CGRectGetHeight(v.frame) > 165.0) continue;
            if (wcl_containsInteractiveOrInput(v)) {
                wcl_setBgClearedByUs(v, clearBg);
                v.opaque = !clearBg;
            } else {
                wcl_setViewHiddenByUs(v, clearBg);
            }
        }
    }
}

static void wcl_clearInputBgRecursive(UIView *container, UIView *rootBar, int depth, BOOL clearBg) {
    if (!container || depth > 3) return;
    CGFloat rootW = CGRectGetWidth(rootBar.bounds);
    if (rootW <= 0) return;

    for (UIView *sub in container.subviews) {
        if (sub.tag == kWCLChatBarTag || sub.tag == kWCLInputGlassTag || sub.tag == kWCLChatBtnTag) continue;
        if (wcl_isPanelOrProtectedView(sub)) continue;

        CGRect rectInRoot = (container == rootBar) ? sub.frame : [container convertRect:sub.frame toView:rootBar];
        // 严格限定在底部输入栏区域，避免影响展开的表情或更多面板
        if (CGRectGetMinY(rectInRoot) >= 120.0 || CGRectGetHeight(rectInRoot) > 155.0) continue;

        NSString *cls = NSStringFromClass([sub class]);
        BOOL isInputCtrl = ([cls containsString:@"GrowText"] || [cls containsString:@"TextView"] || [sub isKindOfClass:[UITextView class]]);
        if (isInputCtrl || [sub isKindOfClass:[UIButton class]]) continue;

        BOOL hasInteractive = wcl_containsInteractiveOrInput(sub);
        BOOL isFullWidth = (CGRectGetWidth(rectInRoot) >= rootW - 20.0);
        BOOL isSeparator = (CGRectGetWidth(rectInRoot) >= rootW * 0.5 && CGRectGetHeight(rectInRoot) > 0.0 && CGRectGetHeight(rectInRoot) <= 2.0);
        BOOL isExplicitBg = ([cls containsString:@"VisualEffect"] || [cls containsString:@"Background"] ||
                             [cls containsString:@"BgView"] || [cls containsString:@"Blur"] ||
                             [cls containsString:@"Backdrop"] || [cls containsString:@"Separator"] ||
                             [cls containsString:@"Divider"] || [cls containsString:@"TopLine"]);

        if (!hasInteractive) {
            if (isExplicitBg || isSeparator ||
                ([sub isKindOfClass:[UIImageView class]] && isFullWidth) ||
                (isFullWidth && CGRectGetHeight(rectInRoot) >= 1.0 && ![sub isKindOfClass:[UILabel class]])) {
                wcl_setViewHiddenByUs(sub, clearBg);
                continue;
            }
        } else {
            if (isFullWidth || isExplicitBg) {
                wcl_setBgClearedByUs(sub, clearBg);
                sub.opaque = !clearBg;
                wcl_clearLayersInView(sub, rootW, 40.0, YES, clearBg);
            }
            wcl_clearInputBgRecursive(sub, rootBar, depth + 1, clearBg);
        }
    }
}

static void wcl_decorateCompactButton(UIView *btnView, BOOL enabled) {
    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[btnView viewWithTag:kWCLChatBtnTag];
    CGRect b = btnView.bounds;
    BOOL isCircle = (b.size.width >= 24.0 && b.size.width <= 56.0 && b.size.height >= 24.0 && b.size.height <= 56.0);
    BOOL isVoicePill = (b.size.width >= 120.0 && b.size.height >= 28.0 && b.size.height <= 56.0);

    if (!enabled || btnView.hidden || btnView.alpha <= 0.05 || (!isCircle && !isVoicePill)) {
        if (glass && !glass.hidden) glass.hidden = YES;
        return;
    }

    if (isVoicePill) {
        wcl_setBgClearedByUs(btnView, YES);
        for (UIView *sub in btnView.subviews) {
            if (sub.tag == kWCLChatBtnTag) continue;
            if ([sub isKindOfClass:[UIImageView class]] && CGRectGetWidth(sub.frame) >= b.size.width * 0.7) {
                wcl_setViewHiddenByUs(sub, YES);
            }
        }
    }

    btnView.clipsToBounds = NO;
    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:b];
        glass.tag = kWCLChatBtnTag;
        glass.capsuleMode = YES;
        glass.maxCornerRadius = 28.0;
        glass.enableShadow = YES;
        [btnView insertSubview:glass atIndex:0];
    }
    if (glass.hidden) glass.hidden = NO;

    wcl_applyLiquidProps(glass, NO, 0, MIN(gPrefs.bubbleAlpha, 0.14));
    CGRect target = isCircle ? CGRectInset(b, 1.0, 1.0) : CGRectInset(b, -2.0, -1.0);
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    } else {
        [glass applyBackdropMeshIfNeeded];
    }
    if (btnView.subviews.firstObject != glass) [btnView sendSubviewToBack:glass];
}

static void wcl_processChatInputBar(UIView *barView) {
    if (!barView || CGRectIsEmpty(barView.bounds)) return;
    wcl_setupInputObserver(barView);

    BOOL clearBg = gPrefs.chatBarClearBg;
    BOOL wholeCapsule = gPrefs.chatBarCapsule;
    BOOL btnsGlass = gPrefs.chatBtnsGlass;

    if (CGRectGetHeight(barView.bounds) <= 155.0) {
        wcl_setBgClearedByUs(barView, clearBg);
        barView.opaque = !clearBg;
        barView.clipsToBounds = NO;
        wcl_clearLayersInView(barView, CGRectGetWidth(barView.bounds), 40.0, YES, clearBg);

        if (barView.superview && CGRectGetHeight(barView.superview.bounds) <= 165.0) {
            NSString *supCls = NSStringFromClass([barView.superview class]);
            if ([supCls containsString:@"InputTool"] || [supCls containsString:@"ToolViewBar"] || [supCls containsString:@"BottomBar"]) {
                wcl_setBgClearedByUs(barView.superview, clearBg);
                barView.superview.opaque = !clearBg;
                barView.superview.clipsToBounds = NO;
                wcl_clearLayersInView(barView.superview, CGRectGetWidth(barView.superview.bounds), 40.0, YES, clearBg);
            }
        }
    }

    wcl_clearKnownInputBgIvars(barView, clearBg);
    wcl_clearInputBgRecursive(barView, barView, 0, clearBg);

    CGRect stripUnion = CGRectNull;
    for (UIView *sub in barView.subviews) {
        if (sub.tag == kWCLChatBarTag || sub.tag == kWCLInputGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);

        BOOL isInputCtrl = ([cls containsString:@"GrowText"] || [cls containsString:@"TextView"] || [sub isKindOfClass:[UITextView class]]);
        BOOL isButton = [sub isKindOfClass:[UIButton class]];
        BOOL inTopStrip = (!CGRectIsEmpty(sub.frame) && CGRectGetMinY(sub.frame) < 115.0 && CGRectGetHeight(sub.frame) <= 125.0);

        if (isInputCtrl || (isButton && inTopStrip)) {
            if (!sub.hidden && sub.alpha > 0.05) {
                stripUnion = CGRectIsNull(stripUnion) ? sub.frame : CGRectUnion(stripUnion, sub.frame);
            }
            if (isButton && inTopStrip) {
                wcl_decorateCompactButton(sub, btnsGlass);
            }
            continue;
        }

        if (inTopStrip && !isInputCtrl) {
            for (UIView *child in sub.subviews) {
                if ([child isKindOfClass:[UIButton class]]) {
                    wcl_decorateCompactButton(child, btnsGlass);
                }
            }
        }
    }

    WCLLiquidCapsuleView *barGlass = (WCLLiquidCapsuleView *)[barView viewWithTag:kWCLChatBarTag];
    if (!wholeCapsule || CGRectIsNull(stripUnion)) {
        if (barGlass && !barGlass.hidden) barGlass.hidden = YES;
        return;
    }

    if (!barGlass) {
        barGlass = [[WCLLiquidCapsuleView alloc] initWithFrame:stripUnion];
        barGlass.tag = kWCLChatBarTag;
        barGlass.capsuleMode = YES;
        barGlass.maxCornerRadius = 26.0;
        barGlass.enableShadow = YES;
        [barView insertSubview:barGlass atIndex:0];
    }
    if (barGlass.hidden) barGlass.hidden = NO;

    wcl_applyLiquidProps(barGlass, NO, 0, MIN(gPrefs.bubbleAlpha, 0.14));
    CGRect target = CGRectInset(stripUnion, -6.0, -5.0);
    target.origin.x = MAX(8.0, target.origin.x);
    target.size.width = MIN(barView.bounds.size.width - 16.0, target.size.width);

    if (!CGRectEqualToRect(barGlass.frame, target)) {
        barGlass.frame = target;
        [barGlass setNeedsLayout];
    } else {
        [barGlass applyBackdropMeshIfNeeded];
    }
    if (barView.subviews.firstObject != barGlass) [barView sendSubviewToBack:barGlass];
}

static void wcl_inputBarLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_inputBarLayout) orig_inputBarLayout(self, _cmd);
    wcl_processChatInputBar(self);
}

static void wcl_inputToolLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_inputToolLayout) orig_inputToolLayout(self, _cmd);
    wcl_processChatInputBar(self);
}

static void wcl_growLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_growLayout) orig_growLayout(self, _cmd);
    if (CGRectIsEmpty(self.bounds)) return;
    wcl_setupInputObserver(self);

    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[self viewWithTag:kWCLInputGlassTag];
    BOOL enabled = gPrefs.inputCapsule;

    for (UIView *sub in self.subviews) {
        if (sub.tag == kWCLInputGlassTag) continue;
        if ([sub isKindOfClass:[UITextView class]] || [sub isKindOfClass:[UITextField class]]) {
            if (enabled) wcl_setBgClearedByUs(sub, YES);
            continue;
        }
        if ([sub isKindOfClass:[UILabel class]] || [sub isKindOfClass:[UIControl class]]) continue;
        BOOL coversInput = (CGRectGetWidth(sub.frame) >= CGRectGetWidth(self.bounds) * 0.7 &&
                            CGRectGetHeight(sub.frame) >= CGRectGetHeight(self.bounds) * 0.7);
        if (!coversInput) continue;
        if ([sub isKindOfClass:[UIImageView class]]) {
            wcl_setViewHiddenByUs(sub, enabled);
        } else if (!wcl_containsInteractiveOrInput(sub)) {
            wcl_setBgClearedByUs(sub, enabled);
            wcl_setViewHiddenByUs(sub, enabled);
        } else {
            wcl_setBgClearedByUs(sub, enabled);
        }
    }

    if (!enabled || self.hidden || CGRectGetHeight(self.bounds) < 20.0) {
        if (glass && !glass.hidden) glass.hidden = YES;
        return;
    }

    wcl_setBgClearedByUs(self, YES);
    if (self.layer.borderWidth > 0.0) self.layer.borderWidth = 0.0;
    self.clipsToBounds = NO;

    UIView *parent = self.superview;
    if (parent && CGRectGetHeight(parent.bounds) <= 130.0 && CGRectGetWidth(parent.bounds) <= CGRectGetWidth(self.bounds) + 40.0) {
        wcl_setBgClearedByUs(parent, gPrefs.chatBarClearBg);
        parent.clipsToBounds = NO;
        if (parent.layer.borderWidth > 0.0) parent.layer.borderWidth = 0.0;
    }

    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:self.bounds];
        glass.tag = kWCLInputGlassTag;
        glass.capsuleMode = YES;
        glass.maxCornerRadius = 22.0;
        glass.enableShadow = YES;
        [self insertSubview:glass atIndex:0];
    }
    if (glass.hidden) glass.hidden = NO;

    wcl_applyLiquidProps(glass, NO, 0, MIN(gPrefs.bubbleAlpha, 0.14));
    CGRect target = CGRectInset(self.bounds, -4.0, -2.0);
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    } else {
        [glass applyBackdropMeshIfNeeded];
    }
    if (self.subviews.firstObject != glass) [self sendSubviewToBack:glass];
}

#pragma mark - 3. 聊天气泡与红包/转账液态胶囊 (统一替换为气泡样式，无默认红橙底色)

static void (*orig_msgLayoutSubviews)(id, SEL) = NULL;
static void (*orig_msgLayoutContent)(id, SEL) = NULL;
static void (*orig_textLayoutContent)(id, SEL) = NULL;
static void (*orig_msgUpdateStatus)(id, SEL) = NULL;
static void (*orig_payC2CLayoutSubviews)(id, SEL) = NULL;
static void (*orig_payC2CLayoutContent)(id, SEL) = NULL;
static void (*orig_transferLayoutContent)(id, SEL) = NULL;
static void (*orig_hongbaoLayoutContent)(id, SEL) = NULL;
static void (*orig_hongbaoC2CLayoutContent)(id, SEL) = NULL;

static void wcl_collectLabels(UIView *v, int depth, NSMutableString *outText) {
    if (!v || depth > 4 || outText.length > 240) return;
    if ([v isKindOfClass:[UILabel class]]) {
        NSString *t = ((UILabel *)v).text;
        if (t.length > 0) {
            [outText appendString:t];
            [outText appendString:@" "];
        }
        return;
    }
    for (UIView *sub in v.subviews) {
        wcl_collectLabels(sub, depth + 1, outText);
    }
}

static WCLBubbleKind wcl_classifyBubbleCell(UIView *cellView) {
    NSString *cls = NSStringFromClass([cellView class]);

    // 1. 优先识别红包与转账消息
    if ([cls containsString:@"RedEnv"] || [cls containsString:@"Hongbao"] ||
        [cls containsString:@"HongBao"] || [cls containsString:@"Transfer"]) {
        return WCLBubbleKindPay;
    }
    if ([cls containsString:@"WCPayC2C"] || [cls containsString:@"C2CMessage"] || [cls containsString:@"WCPay"]) {
        NSMutableString *txt = [NSMutableString string];
        wcl_collectLabels(cellView, 0, txt);
        if ([txt containsString:@"红包"] || [txt containsString:@"转账"] ||
            [txt containsString:@"收款"] || [txt containsString:@"退还"] ||
            [txt containsString:@"领取"] || [txt containsString:@"¥"] ||
            [txt containsString:@"￥"] || [txt containsString:@"Red Packet"] ||
            [txt containsString:@"Lucky Money"] || [txt containsString:@"Transfer"] ||
            [txt containsString:@"Received"] || [txt containsString:@"Refunded"]) {
            return WCLBubbleKindPay;
        }
        return WCLBubbleKindSkip;
    }

    // 2. 跳过非气泡类消息
    NSArray *skipTokens = @[@"Image", @"Video", @"Sight", @"Emoticon", @"System", @"Card", @"Location", @"Web", @"Finder", @"Music", @"File"];
    for (NSString *token in skipTokens) {
        if ([cls containsString:token]) return WCLBubbleKindSkip;
    }
    return WCLBubbleKindNormal;
}

static BOOL wcl_viewContainsTextOrSmallIcon(UIView *v, int depth) {
    if (!v || depth > 3) return NO;
    if ([v isKindOfClass:[UILabel class]] || [v isKindOfClass:[UIControl class]]) return YES;
    if ([v isKindOfClass:[UIImageView class]] &&
        CGRectGetWidth(v.bounds) > 4.0 && CGRectGetWidth(v.bounds) <= 64.0 &&
        CGRectGetHeight(v.bounds) <= 64.0) {
        return YES;
    }
    for (UIView *c in v.subviews) {
        if (wcl_viewContainsTextOrSmallIcon(c, depth + 1)) return YES;
    }
    return NO;
}

static void wcl_clearPayCardBackground(UIView *host, CGRect cardFrame, int depth, BOOL clear) {
    if (!host || depth > 3) return;
    CGFloat cardW = CGRectGetWidth(cardFrame);
    CGFloat cardH = CGRectGetHeight(cardFrame);
    if (cardW < 40.0 || cardH < 30.0) return;

    for (UIView *sub in host.subviews) {
        if (sub.tag == kWCLBubbleGlassTag) continue;
        if ([sub isKindOfClass:[UILabel class]]) continue;
        if (!CGRectIntersectsRect(sub.frame, cardFrame)) continue;

        CGFloat w = CGRectGetWidth(sub.frame);
        CGFloat h = CGRectGetHeight(sub.frame);
        BOOL isSmallIcon = (w <= 64.0 && h <= 64.0);
        BOOL isDivider = (w >= cardW * 0.50 && h > 0.0 && h <= 2.0);
        BOOL coversBody = (w >= cardW * 0.65 && h >= cardH * 0.45);
        BOOL coversStrip = (w >= cardW * 0.65 && h >= 14.0 && h <= 42.0);

        if (isDivider) {
            wcl_setViewHiddenByUs(sub, clear);
            continue;
        }
        if (isSmallIcon) continue;

        if (!coversBody && !coversStrip) {
            if (depth < 3 && sub.subviews.count > 0 && (w >= cardW * 0.50 || h >= cardH * 0.50)) {
                wcl_clearPayCardBackground(sub, sub.bounds, depth + 1, clear);
            }
            continue;
        }

        wcl_setBgClearedByUs(sub, clear);
        sub.opaque = !clear;
        wcl_clearLayersInView(sub, w, h, NO, clear);

        if ([sub isKindOfClass:[UIImageView class]]) {
            wcl_setImageClearedByUs((UIImageView *)sub, clear);
        } else if (![sub isKindOfClass:[UIControl class]] && !wcl_viewContainsTextOrSmallIcon(sub, 0)) {
            NSString *sCls = NSStringFromClass([sub class]);
            if ([sCls containsString:@"Bg"] || [sCls containsString:@"Background"] ||
                [sCls containsString:@"Effect"] || [sCls containsString:@"Mask"] ||
                [sCls isEqualToString:@"UIView"]) {
                wcl_setViewHiddenByUs(sub, clear);
                continue;
            }
        }

        if (sub.subviews.count > 0) {
            wcl_clearPayCardBackground(sub, sub.bounds, depth + 1, clear);
        }
    }
}

static UIImageView *wcl_findBubbleImageView(UIView *cellView) {
    id obj = wcl_safeObjectIvar(cellView, "m_bgImageView");
    if ([obj isKindOfClass:[UIImageView class]]) return (UIImageView *)obj;
    @try {
        id kvcObj = [cellView valueForKey:@"m_bgImageView"];
        if ([kvcObj isKindOfClass:[UIImageView class]]) return (UIImageView *)kvcObj;
    } @catch (NSException *e) {}

    for (UIView *sub in cellView.subviews) {
        if ([sub isKindOfClass:[UIImageView class]]) {
            UIImageView *iv = (UIImageView *)sub;
            if (iv.image && !UIEdgeInsetsEqualToEdgeInsets(iv.image.capInsets, UIEdgeInsetsZero) &&
                CGRectGetWidth(iv.frame) >= 34.0 && CGRectGetHeight(iv.frame) >= 28.0) {
                return iv;
            }
        }
    }
    return nil;
}

static UIView *wcl_findPayCardFallbackView(UIView *cellView) {
    static const char *const kIvars[] = { "m_contentView", "m_cardView", "m_bgView", "m_payCardView" };
    for (size_t i = 0; i < sizeof(kIvars) / sizeof(kIvars[0]); i++) {
        id obj = wcl_safeObjectIvar(cellView, kIvars[i]);
        if ([obj isKindOfClass:[UIView class]]) {
            UIView *v = (UIView *)obj;
            if (CGRectGetWidth(v.frame) >= 120.0 && CGRectGetHeight(v.frame) >= 48.0) return v;
        }
    }
    UIView *best = nil;
    CGFloat bestArea = 0;
    for (UIView *sub in cellView.subviews) {
        if (sub.tag == kWCLBubbleGlassTag || sub.hidden) continue;
        CGFloat w = CGRectGetWidth(sub.frame);
        CGFloat h = CGRectGetHeight(sub.frame);
        if (w >= 130.0 && h >= 52.0 && h <= 165.0 && w * h > bestArea) {
            bestArea = w * h;
            best = sub;
        }
    }
    return best;
}

static BOOL wcl_isOutgoingCell(UIView *cellView, CGRect bubbleFrame, UIView *container) {
    @try {
        SEL vmSel = NSSelectorFromString(@"viewModel");
        if ([cellView respondsToSelector:vmSel]) {
            id vm = ((id (*)(id, SEL))objc_msgSend)(cellView, vmSel);
            if (vm) {
                SEL senderSel = NSSelectorFromString(@"isSender");
                Method m = class_getInstanceMethod([vm class], senderSel);
                if (m && method_getNumberOfArguments(m) == 2) {
                    char *ret = method_copyReturnType(m);
                    BOOL isBool = (ret && (ret[0] == 'B' || ret[0] == 'c'));
                    if (ret) free(ret);
                    if (isBool) {
                        return ((BOOL (*)(id, SEL))objc_msgSend)(vm, senderSel);
                    }
                }
            }
        }
    } @catch (NSException *e) {}

    CGRect frameInCell = (container == cellView) ? bubbleFrame : [container convertRect:bubbleFrame toView:cellView];
    CGFloat leftGap = CGRectGetMinX(frameInCell);
    CGFloat rightGap = CGRectGetWidth(cellView.bounds) - CGRectGetMaxX(frameInCell);
    return (rightGap < leftGap);
}

static void wcl_updateBubbleGlass(UIView *cellView) {
    if (!cellView || CGRectIsEmpty(cellView.bounds)) return;

    WCLBubbleKind kind = wcl_classifyBubbleCell(cellView);
    if (kind == WCLBubbleKindSkip) return;

    BOOL isPay = (kind == WCLBubbleKindPay);
    UIImageView *bgImg = wcl_findBubbleImageView(cellView);
    UIView *container = nil;
    CGRect rawFrame = CGRectZero;
    BOOL usedFallback = NO;

    if (bgImg && bgImg.superview && !CGRectIsEmpty(bgImg.frame)) {
        container = bgImg.superview;
        rawFrame = bgImg.frame;
    } else if (isPay) {
        UIView *card = wcl_findPayCardFallbackView(cellView);
        if (!card || !card.superview) return;
        container = card;
        rawFrame = card.bounds;
        usedFallback = YES;
    } else {
        return;
    }

    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[container viewWithTag:kWCLBubbleGlassTag];
    BOOL enabled = isPay ? gPrefs.payBubbleEnabled : gPrefs.bubbleEnabled;

    if (!enabled || (bgImg && bgImg.hidden) || CGRectGetWidth(rawFrame) < 28.0 || CGRectGetHeight(rawFrame) < 24.0) {
        if (glass && !glass.hidden) glass.hidden = YES;
        if (!enabled) {
            if (bgImg) {
                if (bgImg.alpha != 1.0) bgImg.alpha = 1.0;
                wcl_setImageClearedByUs(bgImg, NO);
                wcl_setBgClearedByUs(bgImg, NO);
            }
            if (isPay) {
                if (container != cellView && CGRectGetWidth(container.bounds) <= CGRectGetWidth(cellView.bounds) * 0.90) {
                    wcl_setBgClearedByUs(container, NO);
                    wcl_clearLayersInView(container, CGRectGetWidth(container.bounds), CGRectGetHeight(container.bounds), NO, NO);
                }
                wcl_clearPayCardBackground(container, rawFrame, 0, NO);
            }
        }
        return;
    }

    // 隐藏原气泡底图，并彻底清空红包/转账卡片的默认红橙与底栏背景色
    if (bgImg) {
        if (bgImg.subviews.count == 0 && !isPay) {
            if (bgImg.alpha != 0.0) bgImg.alpha = 0.0;
        } else {
            if (bgImg.alpha != 1.0) bgImg.alpha = 1.0;
            wcl_setImageClearedByUs(bgImg, YES);
            wcl_setBgClearedByUs(bgImg, YES);
            wcl_clearLayersInView(bgImg, CGRectGetWidth(bgImg.bounds), CGRectGetHeight(bgImg.bounds), NO, YES);
        }
    }

    if (isPay) {
        if (container != cellView && CGRectGetWidth(container.bounds) <= CGRectGetWidth(cellView.bounds) * 0.90) {
            wcl_setBgClearedByUs(container, YES);
            container.opaque = NO;
            wcl_clearLayersInView(container, CGRectGetWidth(container.bounds), CGRectGetHeight(container.bounds), NO, YES);
        }
        wcl_clearPayCardBackground(container, rawFrame, 0, YES);
    }

    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:rawFrame];
        glass.tag = kWCLBubbleGlassTag;
        glass.capsuleMode = YES;
        glass.enableShadow = YES;
        if (!isPay && bgImg && bgImg.superview == container) {
            [container insertSubview:glass belowSubview:bgImg];
        } else {
            [container insertSubview:glass atIndex:0];
        }
    }
    if (glass.hidden) glass.hidden = NO;

    BOOL isOutgoing = wcl_isOutgoingCell(cellView, rawFrame, container);
    NSInteger colorIdx = isOutgoing ? gPrefs.bubbleOutColorIdx : gPrefs.bubbleInColorIdx;
    // 红包/转账气泡完全复用文字气泡的颜色、透明度、折射率与圆角
    wcl_applyLiquidProps(glass, isOutgoing, colorIdx, gPrefs.bubbleAlpha);
    glass.maxCornerRadius = gPrefs.bubbleMaxRadius;

    CGRect target = rawFrame;
    if (!usedFallback && CGRectGetWidth(target) >= 44.0) {
        if (isOutgoing) {
            target.size.width -= 3.0;
        } else {
            target.origin.x += 3.0;
            target.size.width -= 3.0;
        }
    }

    if (!CGRectEqualToRect(glass.frame, target) || fabs(glass.maxCornerRadius - gPrefs.bubbleMaxRadius) > 0.1) {
        glass.frame = target;
        [glass setNeedsLayout];
    } else {
        [glass applyBackdropMeshIfNeeded];
    }
    if (isPay && container.subviews.firstObject != glass) {
        [container sendSubviewToBack:glass];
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

static void wcl_msgUpdateStatus(UIView *self, SEL _cmd) {
    if (orig_msgUpdateStatus) orig_msgUpdateStatus(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_payC2CLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_payC2CLayoutSubviews) orig_payC2CLayoutSubviews(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_payC2CLayoutContent(UIView *self, SEL _cmd) {
    if (orig_payC2CLayoutContent) orig_payC2CLayoutContent(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_transferLayoutContent(UIView *self, SEL _cmd) {
    if (orig_transferLayoutContent) orig_transferLayoutContent(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_hongbaoLayoutContent(UIView *self, SEL _cmd) {
    if (orig_hongbaoLayoutContent) orig_hongbaoLayoutContent(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_hongbaoC2CLayoutContent(UIView *self, SEL _cmd) {
    if (orig_hongbaoC2CLayoutContent) orig_hongbaoC2CLayoutContent(self, _cmd);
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
        id tableMgr = wcl_safeObjectIvar(self, "m_tableViewMgr");
        if (!tableMgr) return;

        Class secCls = NSClassFromString(@"WCTableViewSectionManager");
        Class cellCls = NSClassFromString(@"WCTableViewCellManager");
        if (!secCls || !cellCls) return;

        SEL secSel = NSSelectorFromString(@"defaultSection");
        SEL cellSel = NSSelectorFromString(@"normalCellForSel:target:title:");
        SEL addCellSel = NSSelectorFromString(@"addCell:");
        SEL insertSecSel = NSSelectorFromString(@"insertSection:At:");

        if ([secCls respondsToSelector:secSel] &&
            [cellCls respondsToSelector:cellSel] &&
            [tableMgr respondsToSelector:insertSecSel]) {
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

static BOOL wcl_isVoidNoArgMethod(Method m) {
    if (!m || method_getNumberOfArguments(m) != 2) return NO;
    char *ret = method_copyReturnType(m);
    BOOL ok = (ret && ret[0] == 'v');
    if (ret) free(ret);
    return ok;
}

static BOOL wcl_classDefinesOwnMethod(Class cls, SEL sel) {
    if (!cls) return NO;
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return NO;
    Class superCls = class_getSuperclass(cls);
    if (!superCls) return YES;
    return (m != class_getInstanceMethod(superCls, sel));
}

static void wcl_hookVoidNoArgMethod(const char *clsName, SEL sel, IMP newImp, IMP *origOut) {
    Class cls = NSClassFromString([NSString stringWithUTF8String:clsName]);
    if (!cls) return;
    Method m = class_getInstanceMethod(cls, sel);
    if (!wcl_isVoidNoArgMethod(m)) return;
    IMP prev = method_getImplementation(m);
    if (prev == newImp) return;
    if (origOut) *origOut = prev;
    if (!class_addMethod(cls, sel, newImp, method_getTypeEncoding(m))) {
        method_setImplementation(m, newImp);
    }
}

__attribute__((constructor))
static void wcl_initHooks(void) {
    wcl_loadPrefs();

    // 1. 微信主页底栏（磨砂 + 隐藏底栏文字与图标居中放大）
    wcl_hookVoidNoArgMethod("UITabBar", @selector(layoutSubviews), (IMP)wcl_tabLayoutSubviews, (IMP *)&orig_tabLayoutSubviews);
    Class mmTabCls = NSClassFromString(@"MMTabBar");
    if (mmTabCls && wcl_classDefinesOwnMethod(mmTabCls, @selector(layoutSubviews))) {
        wcl_hookVoidNoArgMethod("MMTabBar", @selector(layoutSubviews), (IMP)wcl_mmTabLayoutSubviews, (IMP *)&orig_mmTabLayoutSubviews);
    }

    Class tabBtnCls = NSClassFromString(@"UITabBarButton");
    if (tabBtnCls) {
        wcl_hookVoidNoArgMethod("UITabBarButton", @selector(layoutSubviews), (IMP)wcl_tabBtnLayoutSubviews, (IMP *)&orig_tabBtnLayoutSubviews);
    }
    Class mmTabBtnCls = NSClassFromString(@"MMTabBarItemView");
    if (mmTabBtnCls && wcl_classDefinesOwnMethod(mmTabBtnCls, @selector(layoutSubviews))) {
        wcl_hookVoidNoArgMethod("MMTabBarItemView", @selector(layoutSubviews), (IMP)wcl_mmTabBtnLayoutSubviews, (IMP *)&orig_mmTabBtnLayoutSubviews);
    }

    // 2. 聊天窗口底栏背景透明与液态胶囊输入框
    Class barCls = NSClassFromString(@"InputToolViewBar");
    Class toolCls = NSClassFromString(@"MMInputToolView");
    if (barCls) {
        wcl_hookVoidNoArgMethod("InputToolViewBar", @selector(layoutSubviews), (IMP)wcl_inputBarLayoutSubviews, (IMP *)&orig_inputBarLayout);
    }
    if (toolCls && wcl_classDefinesOwnMethod(toolCls, @selector(layoutSubviews))) {
        wcl_hookVoidNoArgMethod("MMInputToolView", @selector(layoutSubviews), (IMP)wcl_inputToolLayoutSubviews, (IMP *)&orig_inputToolLayout);
    }
    wcl_hookVoidNoArgMethod("MMGrowTextView", @selector(layoutSubviews), (IMP)wcl_growLayoutSubviews, (IMP *)&orig_growLayout);

    // 3. 聊天气泡与红包/转账液态胶囊
    SEL layoutContentSel = NSSelectorFromString(@"layoutContentView");
    wcl_hookVoidNoArgMethod("CommonMessageCellView", @selector(layoutSubviews), (IMP)wcl_msgLayoutSubviews, (IMP *)&orig_msgLayoutSubviews);
    wcl_hookVoidNoArgMethod("CommonMessageCellView", layoutContentSel, (IMP)wcl_msgLayoutContent, (IMP *)&orig_msgLayoutContent);
    wcl_hookVoidNoArgMethod("CommonMessageCellView", NSSelectorFromString(@"updateStatus"), (IMP)wcl_msgUpdateStatus, (IMP *)&orig_msgUpdateStatus);

    Class txtCls = NSClassFromString(@"TextMessageCellView");
    if (txtCls && wcl_classDefinesOwnMethod(txtCls, layoutContentSel)) {
        wcl_hookVoidNoArgMethod("TextMessageCellView", layoutContentSel, (IMP)wcl_textLayoutContent, (IMP *)&orig_textLayoutContent);
    }

    Class payC2CCls = NSClassFromString(@"WCPayC2CMessageCellView");
    if (payC2CCls) {
        if (wcl_classDefinesOwnMethod(payC2CCls, @selector(layoutSubviews))) {
            wcl_hookVoidNoArgMethod("WCPayC2CMessageCellView", @selector(layoutSubviews), (IMP)wcl_payC2CLayoutSubviews, (IMP *)&orig_payC2CLayoutSubviews);
        }
        if (wcl_classDefinesOwnMethod(payC2CCls, layoutContentSel)) {
            wcl_hookVoidNoArgMethod("WCPayC2CMessageCellView", layoutContentSel, (IMP)wcl_payC2CLayoutContent, (IMP *)&orig_payC2CLayoutContent);
        }
    }
    Class transferCls = NSClassFromString(@"WCPayTransferMessageCellView");
    if (transferCls && wcl_classDefinesOwnMethod(transferCls, layoutContentSel)) {
        wcl_hookVoidNoArgMethod("WCPayTransferMessageCellView", layoutContentSel, (IMP)wcl_transferLayoutContent, (IMP *)&orig_transferLayoutContent);
    }
    Class hongbaoCls = NSClassFromString(@"WCRedEnvelopMessageCellView");
    if (hongbaoCls && wcl_classDefinesOwnMethod(hongbaoCls, layoutContentSel)) {
        wcl_hookVoidNoArgMethod("WCRedEnvelopMessageCellView", layoutContentSel, (IMP)wcl_hongbaoLayoutContent, (IMP *)&orig_hongbaoLayoutContent);
    }
    Class hongbaoC2CCls = NSClassFromString(@"WCRedEnvelopC2CMessageCellView");
    if (hongbaoC2CCls && wcl_classDefinesOwnMethod(hongbaoC2CCls, layoutContentSel)) {
        wcl_hookVoidNoArgMethod("WCRedEnvelopC2CMessageCellView", layoutContentSel, (IMP)wcl_hongbaoC2CLayoutContent, (IMP *)&orig_hongbaoC2CLayoutContent);
    }

    // 4. 微信原生设置页入口
    Class settingCls = NSClassFromString(@"NewSettingViewController");
    if (settingCls) {
        class_addMethod(settingCls, @selector(wcl_openSettingsFromWeChat), (IMP)wcl_openSettingsFromWeChat, "v@:");
        wcl_hookVoidNoArgMethod("NewSettingViewController", NSSelectorFromString(@"reloadTableData"), (IMP)wcl_reloadTableData, (IMP *)&orig_reloadTableData);
    }
}
