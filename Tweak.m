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
static NSString *const kWCLTabHideBgKey         = @"WCL_TabHideOrigBg_Enabled";
static NSString *const kWCLTabFrostEnabledKey   = @"WCL_TabFrost_Enabled";
static NSString *const kWCLTabFloatingKey       = @"WCL_TabFloating_Enabled";
static NSString *const kWCLTabHideLabelsKey     = @"WCL_TabHideLabels_Enabled";
static NSString *const kWCLTabFrostAlphaKey     = @"WCL_TabFrost_Alpha";
static NSString *const kWCLTabIconScaleKey      = @"WCL_TabIcon_Scale";

// 聊天窗口顶栏、底栏与输入框（参考图片全透穿透）
static NSString *const kWCLChatBarClearBgKey    = @"WCL_ChatBarClearBg_Enabled";
static NSString *const kWCLChatNavGlassKey      = @"WCL_ChatNavGlass_Enabled";
static NSString *const kWCLChatNavAvatarKey     = @"WCL_ChatNavShowAvatar_Enabled";
static NSString *const kWCLChatRoundAvatarKey   = @"WCL_ChatRoundAvatar_Enabled";
static NSString *const kWCLChatBarCapsuleKey    = @"WCL_ChatBarCapsule_Enabled";
static NSString *const kWCLInputCapsuleKey      = @"WCL_InputCapsule_Enabled";
static NSString *const kWCLChatBtnsGlassKey     = @"WCL_ChatBtnsGlass_Enabled";

// 聊天气泡与红包/转账（液态玻璃胶囊）
static NSString *const kWCLBubbleEnabledKey     = @"WCL_BubbleGlass_Enabled";
static NSString *const kWCLPayBubbleEnabledKey  = @"WCL_PayBubbleGlass_Enabled";
static NSString *const kWCLMeshEnabledKey       = @"WCL_MeshRefract_Enabled";
static NSString *const kWCLBubbleFrostAlphaKey  = @"WCL_Bubble_FrostAlpha";
static NSString *const kWCLBubbleAlphaKey       = @"WCL_Bubble_Alpha_v2";
static NSString *const kWCLBubbleRefractKey     = @"WCL_Bubble_Refraction";
static NSString *const kWCLBubbleRadiusKey      = @"WCL_Bubble_Radius";
static NSString *const kWCLBubbleOutColorKey    = @"WCL_Bubble_OutColorIdx";
static NSString *const kWCLBubbleInColorKey     = @"WCL_Bubble_InColorIdx";

static NSString *const kWCLSettingsChangedNote  = @"WCLiquidGlassSettingsDidChange";

// View Tags
static const NSInteger kWCLTabFrostTag       = 952716;
static const NSInteger kWCLBubbleGlassTag    = 952718;
static const NSInteger kWCLInputGlassTag     = 952719;
static const NSInteger kWCLChatBarTag        = 952720;
static const NSInteger kWCLChatBtnTag        = 952721;
static const NSInteger kWCLNavLeftGlassTag   = 952725;
static const NSInteger kWCLNavRightGlassTag  = 952726;
static const NSInteger kWCLNavTitleTag       = 952727;

// Associated Object Keys (mutable static char guarantees unique addresses)
static char kWCLHiddenByUsKey;
static char kWCLOrigAlphaKey;
static char kWCLOrigImgKey;
static char kWCLOrigHiImgKey;
static char kWCLOrigBgColorKey;
static char kWCLOrigTextColorKey;
static char kWCLHiddenLayerKey;
static char kWCLOrigLayerBgKey;
static char kWCLIconScaledByUsKey;
static char kWCLAvatarCornerKey;
static char kWCLOrigAvatarCornerKey;
static char kWCLTabInitKey;
static char kWCLTabBusyKey;
static char kWCLTabBtnBusyKey;
static char kWCLTabOrigAppKey;
static char kWCLTabOrigBgImgKey;
static char kWCLTabOrigShImgKey;
static char kWCLTabOrigTransKey;
static char kWCLTabOrigOpaqueKey;
static char kWCLInputInitKey;
static char kWCLChatVCInitKey;
static char kWCLChatVCBusyKey;
static char kWCLNavOrigSavedKey;
static char kWCLNavOrigTransKey;
static char kWCLNavOrigBgImgKey;
static char kWCLNavOrigShImgKey;
static char kWCLNavOrigStdAppKey;
static char kWCLNavOrigScrollAppKey;
static char kWCLNavOrigCompactAppKey;
static char kWCLNavOrigTitleViewKey;

#pragma mark - Cached Preferences

typedef struct {
    BOOL tabHideBg;
    BOOL tabFrostEnabled;
    BOOL tabFloating;
    BOOL tabHideLabels;
    CGFloat tabFrostAlpha;
    CGFloat tabIconScale;

    BOOL chatBarClearBg;
    BOOL chatNavGlass;
    BOOL chatNavShowAvatar;
    BOOL chatRoundAvatar;
    BOOL chatBarCapsule;
    BOOL inputCapsule;
    BOOL chatBtnsGlass;

    BOOL bubbleEnabled;
    BOOL payBubbleEnabled;
    BOOL meshEnabled;
    CGFloat bubbleFrostAlpha;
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
    gPrefs.chatNavGlass       = wcl_udBool(ud, kWCLChatNavGlassKey, YES);
    gPrefs.chatNavShowAvatar  = wcl_udBool(ud, kWCLChatNavAvatarKey, YES);
    gPrefs.chatRoundAvatar    = wcl_udBool(ud, kWCLChatRoundAvatarKey, YES);
    gPrefs.chatBarCapsule     = wcl_udBool(ud, kWCLChatBarCapsuleKey, NO);
    gPrefs.inputCapsule       = wcl_udBool(ud, kWCLInputCapsuleKey, YES);
    gPrefs.chatBtnsGlass      = wcl_udBool(ud, kWCLChatBtnsGlassKey, YES);

    gPrefs.bubbleEnabled      = wcl_udBool(ud, kWCLBubbleEnabledKey, YES);
    gPrefs.payBubbleEnabled   = wcl_udBool(ud, kWCLPayBubbleEnabledKey, YES);
    gPrefs.meshEnabled        = wcl_udBool(ud, kWCLMeshEnabledKey, NO);
    gPrefs.bubbleFrostAlpha   = wcl_udFloat(ud, kWCLBubbleFrostAlphaKey, 0.28);
    gPrefs.bubbleAlpha        = wcl_udFloat(ud, kWCLBubbleAlphaKey, 0.36);
    gPrefs.refractionStrength = wcl_udFloat(ud, kWCLBubbleRefractKey, 0.85);
    gPrefs.bubbleMaxRadius    = wcl_udFloat(ud, kWCLBubbleRadiusKey, 20.0);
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

static id wcl_safeCallObjectNoArg(id target, const char *selName) {
    if (!target || !selName) return nil;
    SEL sel = sel_registerName(selName);
    Method m = class_getInstanceMethod([target class], sel);
    if (!m || method_getNumberOfArguments(m) != 2) return nil;
    char *ret = method_copyReturnType(m);
    BOOL ok = (ret && ret[0] == '@');
    if (ret) free(ret);
    if (!ok) return nil;
    @try {
        return ((id (*)(id, SEL))objc_msgSend)(target, sel);
    } @catch (NSException *e) {
        return nil;
    }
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
    UIImage *savedHi = objc_getAssociatedObject(iv, &kWCLOrigHiImgKey);
    if (clear) {
        if (iv.image && iv.image != wcl_clearImage()) {
            objc_setAssociatedObject(iv, &kWCLOrigImgKey, iv.image, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            iv.image = wcl_clearImage();
        }
        if (iv.highlightedImage && iv.highlightedImage != wcl_clearImage()) {
            objc_setAssociatedObject(iv, &kWCLOrigHiImgKey, iv.highlightedImage, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            iv.highlightedImage = wcl_clearImage();
        }
    } else {
        if (saved) {
            if (iv.image == wcl_clearImage()) iv.image = saved;
            objc_setAssociatedObject(iv, &kWCLOrigImgKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (savedHi) {
            if (iv.highlightedImage == wcl_clearImage()) iv.highlightedImage = savedHi;
            objc_setAssociatedObject(iv, &kWCLOrigHiImgKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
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
        if (topStripOnly && CGRectGetHeight(layer.frame) > 170.0) continue;
        CGFloat lw = CGRectGetWidth(layer.frame);
        CGFloat lh = CGRectGetHeight(layer.frame);
        BOOL isBodyLayer = (lw >= refW * 0.60 && lh >= refH * 0.35);
        BOOL isStripLayer = (lw >= refW * 0.60 && lh >= 12.0 && lh <= 48.0);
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
                case 1: return [UIColor colorWithRed:0.32 green:0.68 blue:0.98 alpha:alpha]; // 冰蓝
                case 2: return [UIColor colorWithRed:0.68 green:0.50 blue:0.98 alpha:alpha]; // 紫晶
                case 3: return [UIColor colorWithRed:0.98 green:0.52 blue:0.68 alpha:alpha]; // 玫粉
                case 4: return [UIColor colorWithWhite:(dark ? 0.90 : 1.0) alpha:alpha];     // 晶白
                default: // 柔和薄荷绿（贴合参考图右侧气泡）
                    return dark ? [UIColor colorWithRed:0.20 green:0.68 blue:0.42 alpha:alpha]
                                : [UIColor colorWithRed:0.64 green:0.86 blue:0.70 alpha:alpha];
            }
        } else {
            switch (index) {
                case 1: return [UIColor colorWithRed:0.46 green:0.74 blue:0.98 alpha:alpha]; // 淡蓝
                case 2: return [UIColor colorWithRed:0.98 green:0.78 blue:0.42 alpha:alpha]; // 暖金
                case 3: return [UIColor colorWithWhite:0.55 alpha:alpha];                   // 烟灰
                default: // 珍珠透白（贴合参考图左侧气泡）
                    return dark ? [UIColor colorWithWhite:1.0 alpha:MIN(0.32, alpha * 0.55)]
                                : [UIColor colorWithWhite:1.0 alpha:MIN(0.68, alpha * 1.25)];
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

        const int grid = 4;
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

#pragma mark - View A: WCDFrostedBarView (主页底栏专用磨砂)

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

#pragma mark - View B: WCLLiquidCapsuleView (高还原度液态玻璃胶囊)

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
@property (nonatomic, assign) CGFloat frostAlpha;
@property (nonatomic, assign) CGFloat refractionStrength;
@property (nonatomic, assign) BOOL meshEnabled;
@property (nonatomic, assign) BOOL enableShadow;
@property (nonatomic, strong) UIColor *glassTintColor;

@property (nonatomic, assign) CGRect appliedBounds;
@property (nonatomic, assign) CGFloat appliedRadius;
@property (nonatomic, assign) CGFloat appliedRefract;
@property (nonatomic, assign) CGFloat appliedFrost;
@property (nonatomic, assign) CGFloat appliedMeshStrength;
@property (nonatomic, assign) BOOL appliedMeshState;
@property (nonatomic, assign) BOOL appliedShadow;
@property (nonatomic, assign) NSInteger appliedColorIdx;
@property (nonatomic, assign) BOOL appliedOutgoing;
@property (nonatomic, assign) CGFloat appliedTintAlpha;

- (void)refreshOpticalLayers;
- (void)applyBackdropEffectsIfNeeded;
@end

@implementation WCLLiquidCapsuleView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;

        _capsuleMode = YES;
        _maxCornerRadius = 20.0;
        _frostAlpha = 0.28;
        _refractionStrength = 0.85;
        _meshEnabled = NO;
        _enableShadow = YES;

        _appliedBounds = CGRectNull;
        _appliedRadius = -1.0;
        _appliedRefract = -1.0;
        _appliedFrost = -1.0;
        _appliedMeshStrength = -1.0;
        _appliedMeshState = NO;
        _appliedShadow = NO;
        _appliedColorIdx = -99;
        _appliedOutgoing = NO;
        _appliedTintAlpha = -1.0;

        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        _tintOverlay = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlay.userInteractionEnabled = NO;
        _tintOverlay.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.25];
        [_blurView.contentView addSubview:_tintOverlay];

        // 1. 顶部液态弧面柔和高光
        _topGlossLayer = [CAGradientLayer layer];
        _topGlossLayer.locations = @[@0.0, @0.38, @1.0];
        _topGlossLayer.startPoint = CGPointMake(0.5, 0.0);
        _topGlossLayer.endPoint = CGPointMake(0.5, 0.56);
        [_blurView.contentView.layer addSublayer:_topGlossLayer];

        // 2. 底部焦散反光带
        _bottomCausticLayer = [CAGradientLayer layer];
        _bottomCausticLayer.locations = @[@0.0, @0.60, @1.0];
        _bottomCausticLayer.startPoint = CGPointMake(0.5, 0.45);
        _bottomCausticLayer.endPoint = CGPointMake(0.5, 1.0);
        [_blurView.contentView.layer addSublayer:_bottomCausticLayer];

        // 3. 外层 45° 光学折射描边（左上/右下亮，模拟液态玻璃边缘厚度）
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
        _innerRimLayer.lineWidth = 0.7;
        [_blurView.contentView.layer addSublayer:_innerRimLayer];

        [self refreshOpticalLayers];
    }
    return self;
}

- (void)setGlassTintColor:(UIColor *)glassTintColor {
    _glassTintColor = glassTintColor;
    self.tintOverlay.backgroundColor = glassTintColor ?: [UIColor colorWithWhite:1.0 alpha:0.25];
}

- (void)refreshOpticalLayers {
    CGFloat r = MAX(0.0, MIN(1.0, self.refractionStrength));
    BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    CGFloat topAlpha = (dark ? 0.30 : 0.62) * r;
    CGFloat rimBright = (dark ? 0.75 : 0.98) * r;
    CGFloat rimSec = (dark ? 0.56 : 0.80) * r;

    self.topGlossLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha * 0.24].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];
    self.bottomCausticLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.08 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:(dark ? 0.16 : 0.34) * r].CGColor
    ];
    self.outerRefractionGradient.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:rimBright].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.28 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.12 * r].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:rimSec].CGColor
    ];
    self.outerRefractionMask.lineWidth = 0.9 + 0.85 * r;
    self.innerRimLayer.strokeColor = [UIColor colorWithWhite:1.0 alpha:(dark ? 0.18 : 0.36) * r].CGColor;
    self.appliedRefract = r;
}

- (void)applyBackdropEffectsIfNeeded {
    BOOL wantMesh = self.meshEnabled && !CGRectIsEmpty(self.bounds) && (self.refractionStrength > 0.01);
    CGFloat targetFrost = MAX(0.05, MIN(0.90, self.frostAlpha));

    for (UIView *sub in self.blurView.subviews) {
        if (sub == self.blurView.contentView) continue;
        NSString *clsName = NSStringFromClass([sub class]);
        // 保留可控的磨砂雾度，呈现参考图的液态磨砂通透感而非完全空透
        if ([clsName containsString:@"VisualEffectSubview"]) {
            if (fabs(sub.alpha - targetFrost) > 0.01) {
                sub.alpha = targetFrost;
            }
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
    self.appliedFrost = targetFrost;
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
    [self applyBackdropEffectsIfNeeded];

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
        self.layer.shadowOpacity = 0.13;
        self.layer.shadowOffset = CGSizeMake(0, 4);
        self.layer.shadowRadius = 10;
        self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius].CGPath;
    } else {
        self.layer.shadowOpacity = 0.0;
        self.layer.shadowPath = nil;
    }
}

@end

#pragma mark - View C: WCLNavTitlePillView (顶栏居中对方头像与昵称液态胶囊)

@interface WCLNavTitlePillView : UIView
@property (nonatomic, strong) WCLLiquidCapsuleView *pillGlass;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) BOOL showAvatar;
@property (nonatomic, assign) BOOL hasAvatarImage;
- (void)updateWithTitle:(NSString *)title avatarImage:(UIImage *)image showAvatar:(BOOL)showAvatar;
@end

@implementation WCLNavTitlePillView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;

        _pillGlass = [[WCLLiquidCapsuleView alloc] initWithFrame:CGRectZero];
        _pillGlass.capsuleMode = YES;
        _pillGlass.maxCornerRadius = 19.0;
        _pillGlass.enableShadow = YES;
        _pillGlass.frostAlpha = 0.30;
        _pillGlass.refractionStrength = 0.85;
        _pillGlass.glassTintColor = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
            return (trait.userInterfaceStyle == UIUserInterfaceStyleDark)
                ? [UIColor colorWithWhite:0.15 alpha:0.35]
                : [UIColor colorWithWhite:1.0 alpha:0.38];
        }];
        [self addSubview:_pillGlass];

        _avatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _avatarView.contentMode = UIViewContentModeScaleAspectFill;
        _avatarView.clipsToBounds = YES;
        _avatarView.layer.cornerRadius = 13.0;
        _avatarView.hidden = YES;
        [self addSubview:_avatarView];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightMedium];
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _titleLabel.textColor = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
            return (trait.userInterfaceStyle == UIUserInterfaceStyleDark)
                ? [UIColor whiteColor]
                : [UIColor colorWithWhite:0.10 alpha:1.0];
        }];
        [self addSubview:_titleLabel];
    }
    return self;
}

- (void)updateWithTitle:(NSString *)title avatarImage:(UIImage *)image showAvatar:(BOOL)showAvatar {
    BOOL changed = NO;
    if (title && ![_titleLabel.text isEqualToString:title]) {
        _titleLabel.text = title;
        changed = YES;
    }
    if (image && _avatarView.image != image) {
        _avatarView.image = image;
        _hasAvatarImage = YES;
        changed = YES;
    } else if (!image && !_hasAvatarImage) {
        _hasAvatarImage = NO;
    }
    if (_showAvatar != showAvatar) {
        _showAvatar = showAvatar;
        changed = YES;
    }
    _avatarView.hidden = !(_showAvatar && _hasAvatarImage);
    _pillGlass.refractionStrength = gPrefs.refractionStrength;
    _pillGlass.frostAlpha = gPrefs.bubbleFrostAlpha;
    _pillGlass.meshEnabled = gPrefs.meshEnabled;
    if (changed) {
        [self invalidateIntrinsicContentSize];
        [self sizeToFit];
        [self setNeedsLayout];
    }
}

- (CGSize)sizeThatFits:(CGSize)size {
    CGFloat h = 36.0;
    BOOL avatarVisible = (self.showAvatar && self.hasAvatarImage);
    CGFloat textMaxW = avatarVisible ? 155.0 : 185.0;
    CGSize textSz = [self.titleLabel sizeThatFits:CGSizeMake(textMaxW, h)];
    CGFloat textW = MIN(textMaxW, ceil(textSz.width));
    if (textW < 28.0) textW = 28.0;
    CGFloat w = avatarVisible ? (8.0 + 26.0 + 7.0 + textW + 14.0) : (18.0 + textW + 18.0);
    return CGSizeMake(MIN(215.0, w), h);
}

- (CGSize)intrinsicContentSize {
    return [self sizeThatFits:CGSizeMake(215.0, 36.0)];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGRectIsEmpty(self.bounds)) return;
    self.pillGlass.frame = self.bounds;
    [self.pillGlass setNeedsLayout];

    BOOL avatarVisible = (self.showAvatar && self.hasAvatarImage);
    CGFloat h = self.bounds.size.height;
    if (avatarVisible) {
        CGFloat avSize = 26.0;
        CGFloat avX = 6.0;
        CGFloat avY = (h - avSize) * 0.5;
        self.avatarView.frame = CGRectMake(avX, avY, avSize, avSize);
        self.avatarView.layer.cornerRadius = avSize * 0.5;
        self.avatarView.hidden = NO;

        CGFloat lblX = CGRectGetMaxX(self.avatarView.frame) + 7.0;
        CGFloat lblW = MAX(10.0, self.bounds.size.width - lblX - 13.0);
        self.titleLabel.textAlignment = NSTextAlignmentLeft;
        self.titleLabel.frame = CGRectMake(lblX, 0, lblW, h);
    } else {
        self.avatarView.hidden = YES;
        self.titleLabel.textAlignment = NSTextAlignmentCenter;
        self.titleLabel.frame = CGRectInset(self.bounds, 12.0, 0);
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
    if (section == 0) return @"微信主页底栏（磨砂）";
    if (section == 1) return @"聊天窗口顶栏、底栏与输入框";
    if (section == 2) return @"聊天气泡与红包/转账（液态玻璃）";
    return @"气泡颜色预设";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) return @"开启「隐藏底栏文字」后，底栏图标会自动垂直居中并按滑块倍率放大（红点/数字角标保留）。";
    if (section == 1) return @"顶部导航栏居中胶囊自动显示对方头像与昵称（群聊仅居中显示群名），返回主页时自动还原。";
    if (section == 2) return @"红包/转账默认移除红橙底色，直接替换为当前主题的液态玻璃气泡，浅色模式下自动适配深色文字。";
    return @"调节后返回聊天页面或轻滑即可刷新；长按主页底栏 1.2 秒也可打开本设置页。";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 6;
    if (section == 1) return 7;
    if (section == 2) return 7;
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
    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 118, 30)];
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
            return [self wcl_sliderCell:[NSString stringWithFormat:@"底栏磨砂度 (%.2f)", (double)gPrefs.tabFrostAlpha]
                                    min:0.0 max:0.55 val:(float)gPrefs.tabFrostAlpha tag:200];
        }
        return [self wcl_sliderCell:[NSString stringWithFormat:@"图标放大 (%.2fx)", (double)gPrefs.tabIconScale]
                                min:1.00 max:1.50 val:(float)gPrefs.tabIconScale tag:204];
    }
    if (indexPath.section == 1) {
        if (indexPath.row == 0) return [self wcl_switchCell:@"聊天窗口与底栏背景透明" on:gPrefs.chatBarClearBg tag:104];
        if (indexPath.row == 1) return [self wcl_switchCell:@"顶栏玻璃胶囊与圆片按钮" on:gPrefs.chatNavGlass tag:105];
        if (indexPath.row == 2) return [self wcl_switchCell:@"顶栏胶囊显示对方头像" on:gPrefs.chatNavShowAvatar tag:106];
        if (indexPath.row == 3) return [self wcl_switchCell:@"聊天头像圆形" on:gPrefs.chatRoundAvatar tag:107];
        if (indexPath.row == 4) return [self wcl_switchCell:@"整条输入栏大胶囊" on:gPrefs.chatBarCapsule tag:108];
        if (indexPath.row == 5) return [self wcl_switchCell:@"输入框液态胶囊" on:gPrefs.inputCapsule tag:109];
        return [self wcl_switchCell:@"底栏按钮液态圆片" on:gPrefs.chatBtnsGlass tag:110];
    }
    if (indexPath.section == 2) {
        if (indexPath.row == 0) return [self wcl_switchCell:@"聊天气泡液态玻璃" on:gPrefs.bubbleEnabled tag:111];
        if (indexPath.row == 1) return [self wcl_switchCell:@"红包/转账使用主题气泡" on:gPrefs.payBubbleEnabled tag:112];
        if (indexPath.row == 2) return [self wcl_switchCell:@"网格实时折射（实验性）" on:gPrefs.meshEnabled tag:113];
        if (indexPath.row == 3) {
            return [self wcl_sliderCell:[NSString stringWithFormat:@"气泡磨砂雾度 (%.2f)", (double)gPrefs.bubbleFrostAlpha]
                                    min:0.05 max:0.85 val:(float)gPrefs.bubbleFrostAlpha tag:201];
        }
        if (indexPath.row == 4) {
            return [self wcl_sliderCell:[NSString stringWithFormat:@"着色透明度 (%.2f)", (double)gPrefs.bubbleAlpha]
                                    min:0.05 max:0.70 val:(float)gPrefs.bubbleAlpha tag:202];
        }
        if (indexPath.row == 5) {
            return [self wcl_sliderCell:[NSString stringWithFormat:@"折射/高光率 (%.2f)", (double)gPrefs.refractionStrength]
                                    min:0.0 max:1.0 val:(float)gPrefs.refractionStrength tag:203];
        }
        return [self wcl_sliderCell:[NSString stringWithFormat:@"胶囊圆角 (%.0f)", (double)gPrefs.bubbleMaxRadius]
                                min:12.0 max:26.0 val:(float)gPrefs.bubbleMaxRadius tag:205];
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
        kWCLChatBarClearBgKey, kWCLChatNavGlassKey, kWCLChatNavAvatarKey, kWCLChatRoundAvatarKey,
        kWCLChatBarCapsuleKey, kWCLInputCapsuleKey, kWCLChatBtnsGlassKey,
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
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"底栏磨砂度 (%.2f)", (double)slider.value];
    } else if (slider.tag == 201) {
        [ud setDouble:slider.value forKey:kWCLBubbleFrostAlphaKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"气泡磨砂雾度 (%.2f)", (double)slider.value];
    } else if (slider.tag == 202) {
        [ud setDouble:slider.value forKey:kWCLBubbleAlphaKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"着色透明度 (%.2f)", (double)slider.value];
    } else if (slider.tag == 203) {
        [ud setDouble:slider.value forKey:kWCLBubbleRefractKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"折射/高光率 (%.2f)", (double)slider.value];
    } else if (slider.tag == 204) {
        [ud setDouble:slider.value forKey:kWCLTabIconScaleKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"图标放大 (%.2fx)", (double)slider.value];
    } else if (slider.tag == 205) {
        [ud setDouble:slider.value forKey:kWCLBubbleRadiusKey];
        if (cell) cell.textLabel.text = [NSString stringWithFormat:@"胶囊圆角 (%.0f)", (double)slider.value];
    }
    wcl_notifyChanged();
}

- (void)wcl_segChanged:(UISegmentedControl *)seg {
    NSString *key = (seg.tag == 300) ? kWCLBubbleOutColorKey : kWCLBubbleInColorKey;
    [[NSUserDefaults standardUserDefaults] setInteger:seg.selectedSegmentIndex forKey:key];
    wcl_notifyChanged();
}

@end

#pragma mark - Shared Liquid Props Helper

static void wcl_applyLiquidProps(WCLLiquidCapsuleView *glass, BOOL isOutgoing, NSInteger colorIdx, CGFloat alpha) {
    glass.refractionStrength = gPrefs.refractionStrength;
    glass.frostAlpha = gPrefs.bubbleFrostAlpha;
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
            icon.layer.anchorPoint = CGPointMake(0.5, 0.5);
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

#pragma mark - 2. 聊天窗口全屏透明 + 顶栏居中头像昵称 + 左右圆形玻璃按钮

static __weak UIViewController *gActiveChatVC = nil;
static __weak WCLNavTitlePillView *gActiveTitlePill = nil;
static __weak UIImage *gCachedOpponentAvatar = nil;
static BOOL gActiveChatIsGroup = NO;

static void (*orig_chatViewDidLoad)(id, SEL) = NULL;
static void (*orig_chatViewWillAppear)(id, SEL, BOOL) = NULL;
static void (*orig_chatViewDidAppear)(id, SEL, BOOL) = NULL;
static void (*orig_chatViewDidLayout)(id, SEL) = NULL;
static void (*orig_chatViewWillDisappear)(id, SEL, BOOL) = NULL;

static NSString *wcl_extractChatUserName(UIViewController *vc) {
    id contact = wcl_safeObjectIvar(vc, "m_contact");
    if (!contact) contact = wcl_safeCallObjectNoArg(vc, "GetContact");
    if (contact) {
        id usr = wcl_safeCallObjectNoArg(contact, "m_nsUsrName");
        if (![usr isKindOfClass:[NSString class]]) usr = wcl_safeObjectIvar(contact, "m_nsUsrName");
        if ([usr isKindOfClass:[NSString class]]) return (NSString *)usr;
    }
    id chatUsr = wcl_safeCallObjectNoArg(vc, "GetChatUsrName");
    if ([chatUsr isKindOfClass:[NSString class]]) return (NSString *)chatUsr;
    return nil;
}

static NSString *wcl_findLabelTextInView(UIView *v, int depth) {
    if (!v || depth > 3) return nil;
    if ([v isKindOfClass:[UILabel class]]) {
        NSString *t = [((UILabel *)v).text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length > 0) return t;
    }
    for (UIView *sub in v.subviews) {
        NSString *t = wcl_findLabelTextInView(sub, depth + 1);
        if (t.length > 0) return t;
    }
    return nil;
}

static NSString *wcl_extractChatNickname(UIViewController *vc) {
    id contact = wcl_safeObjectIvar(vc, "m_contact");
    if (!contact) contact = wcl_safeCallObjectNoArg(vc, "GetContact");
    if (contact) {
        id name = wcl_safeCallObjectNoArg(contact, "getContactDisplayName");
        if ([name isKindOfClass:[NSString class]] && ((NSString *)name).length > 0) return (NSString *)name;
        id remark = wcl_safeObjectIvar(contact, "m_nsRemark");
        if ([remark isKindOfClass:[NSString class]] && ((NSString *)remark).length > 0) return (NSString *)remark;
        id nick = wcl_safeObjectIvar(contact, "m_nsNickName");
        if ([nick isKindOfClass:[NSString class]] && ((NSString *)nick).length > 0) return (NSString *)nick;
    }
    if (vc.navigationItem.title.length > 0) return vc.navigationItem.title;
    if (vc.title.length > 0) return vc.title;
    UIView *origTitleView = objc_getAssociatedObject(vc, &kWCLNavOrigTitleViewKey);
    if (origTitleView) {
        NSString *t = wcl_findLabelTextInView(origTitleView, 0);
        if (t.length > 0) return t;
    }
    return @"";
}

static void wcl_saveNavBarStateIfNeeded(UINavigationBar *navBar) {
    if (!navBar || objc_getAssociatedObject(navBar, &kWCLNavOrigSavedKey)) return;
    objc_setAssociatedObject(navBar, &kWCLNavOrigSavedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(navBar, &kWCLNavOrigTransKey, @(navBar.translucent), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIImage *bgImg = [navBar backgroundImageForBarMetrics:UIBarMetricsDefault];
    if (bgImg) objc_setAssociatedObject(navBar, &kWCLNavOrigBgImgKey, bgImg, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (navBar.shadowImage) objc_setAssociatedObject(navBar, &kWCLNavOrigShImgKey, navBar.shadowImage, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (@available(iOS 15.0, *)) {
        if (navBar.standardAppearance) objc_setAssociatedObject(navBar, &kWCLNavOrigStdAppKey, navBar.standardAppearance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (navBar.scrollEdgeAppearance) objc_setAssociatedObject(navBar, &kWCLNavOrigScrollAppKey, navBar.scrollEdgeAppearance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (navBar.compactAppearance) objc_setAssociatedObject(navBar, &kWCLNavOrigCompactAppKey, navBar.compactAppearance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_restoreNavBarForVC(UIViewController *vc) {
    UINavigationBar *navBar = vc.navigationController.navigationBar;
    if (!navBar || !objc_getAssociatedObject(navBar, &kWCLNavOrigSavedKey)) return;

    NSNumber *origTrans = objc_getAssociatedObject(navBar, &kWCLNavOrigTransKey);
    if (origTrans) navBar.translucent = [origTrans boolValue];
    UIImage *bgImg = objc_getAssociatedObject(navBar, &kWCLNavOrigBgImgKey);
    [navBar setBackgroundImage:bgImg forBarMetrics:UIBarMetricsDefault];
    navBar.shadowImage = objc_getAssociatedObject(navBar, &kWCLNavOrigShImgKey);
    if (@available(iOS 15.0, *)) {
        UINavigationBarAppearance *std = objc_getAssociatedObject(navBar, &kWCLNavOrigStdAppKey);
        if (std) navBar.standardAppearance = std;
        navBar.scrollEdgeAppearance = objc_getAssociatedObject(navBar, &kWCLNavOrigScrollAppKey);
        navBar.compactAppearance = objc_getAssociatedObject(navBar, &kWCLNavOrigCompactAppKey);
    }

    for (UIView *sub in navBar.subviews) {
        if (sub.tag == kWCLNavLeftGlassTag || sub.tag == kWCLNavRightGlassTag) {
            sub.hidden = YES;
            continue;
        }
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"BarBackground"] || [cls containsString:@"Backdrop"]) {
            wcl_setViewHiddenByUs(sub, NO);
        }
    }

    UIView *origTitleView = objc_getAssociatedObject(vc, &kWCLNavOrigTitleViewKey);
    if (vc.navigationItem.titleView && vc.navigationItem.titleView.tag == kWCLNavTitleTag) {
        vc.navigationItem.titleView = origTitleView;
    }
}

static void wcl_collectBarButtons(UIView *v, UIView *navBar, int depth, UIView **leftMost, CGFloat *leftX, UIView **rightMost, CGFloat *rightX) {
    if (!v || depth > 4 || v.hidden || v.alpha <= 0.05) return;
    if (v.tag == kWCLNavTitleTag || v.tag == kWCLNavLeftGlassTag || v.tag == kWCLNavRightGlassTag) return;
    NSString *cls = NSStringFromClass([v class]);
    if ([cls containsString:@"BarBackground"] || [cls containsString:@"Backdrop"]) return;

    CGFloat barW = CGRectGetWidth(navBar.bounds);
    BOOL isCandidate = ([v isKindOfClass:[UIControl class]] || [cls containsString:@"BarButton"] || [cls containsString:@"ButtonBarButton"]);
    if (isCandidate && !CGRectIsEmpty(v.frame)) {
        CGRect rect = [v.superview convertRect:v.frame toView:navBar];
        CGFloat w = CGRectGetWidth(rect);
        CGFloat h = CGRectGetHeight(rect);
        if (w >= 20.0 && w <= 68.0 && h >= 20.0 && h <= 56.0) {
            CGFloat midX = CGRectGetMidX(rect);
            if (midX < barW * 0.30 && midX < *leftX) {
                *leftX = midX;
                *leftMost = v;
            } else if (midX > barW * 0.70 && midX > *rightX) {
                *rightX = midX;
                *rightMost = v;
            }
            return;
        }
    }
    for (UIView *sub in v.subviews) {
        wcl_collectBarButtons(sub, navBar, depth + 1, leftMost, leftX, rightMost, rightX);
    }
}

static void wcl_placeNavGlassCircle(UINavigationBar *navBar, UIView *contentView, UIView *btn, NSInteger tag, BOOL show) {
    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[navBar viewWithTag:tag];
    if (!show || !btn) {
        if (glass) glass.hidden = YES;
        return;
    }
    CGRect btnRect = [btn.superview convertRect:btn.frame toView:navBar];
    CGFloat size = 38.0;
    CGRect target = CGRectMake(round(CGRectGetMidX(btnRect) - size * 0.5),
                               round(CGRectGetMidY(btnRect) - size * 0.5),
                               size, size);
    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:target];
        glass.tag = tag;
        glass.capsuleMode = YES;
        glass.maxCornerRadius = 19.0;
        glass.enableShadow = YES;
        if (contentView && contentView.superview == navBar) {
            [navBar insertSubview:glass belowSubview:contentView];
        } else {
            [navBar insertSubview:glass atIndex:0];
        }
    }
    glass.hidden = NO;
    wcl_applyLiquidProps(glass, NO, 0, 0.34);
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    } else {
        [glass applyBackdropEffectsIfNeeded];
    }
}

static void wcl_applyChatNavStyle(UIViewController *vc) {
    if (!vc || !vc.navigationController) return;
    UINavigationBar *navBar = vc.navigationController.navigationBar;
    if (!navBar) return;

    wcl_saveNavBarStateIfNeeded(navBar);

    BOOL clearBg = gPrefs.chatBarClearBg;
    BOOL navGlass = gPrefs.chatNavGlass;

    if (!clearBg && !navGlass) {
        wcl_restoreNavBarForVC(vc);
        return;
    }

    if (clearBg) {
        navBar.translucent = YES;
        navBar.backgroundColor = [UIColor clearColor];
        navBar.clipsToBounds = NO;
        [navBar setBackgroundImage:wcl_clearImage() forBarMetrics:UIBarMetricsDefault];
        navBar.shadowImage = wcl_clearImage();
        if (@available(iOS 15.0, *)) {
            UINavigationBarAppearance *app = [[UINavigationBarAppearance alloc] init];
            [app configureWithTransparentBackground];
            app.backgroundColor = [UIColor clearColor];
            app.shadowColor = [UIColor clearColor];
            navBar.standardAppearance = app;
            navBar.scrollEdgeAppearance = app;
            navBar.compactAppearance = app;
        }
    }

    UIView *contentView = nil;
    for (UIView *sub in navBar.subviews) {
        if (sub.tag == kWCLNavLeftGlassTag || sub.tag == kWCLNavRightGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"BarBackground"] || [cls containsString:@"Backdrop"]) {
            wcl_setViewHiddenByUs(sub, clearBg);
        } else if ([cls containsString:@"ContentView"]) {
            contentView = sub;
        }
    }

    // 居中对方头像 + 昵称液态胶囊
    if (navGlass) {
        if (!objc_getAssociatedObject(vc, &kWCLNavOrigTitleViewKey) &&
            vc.navigationItem.titleView &&
            vc.navigationItem.titleView.tag != kWCLNavTitleTag) {
            objc_setAssociatedObject(vc, &kWCLNavOrigTitleViewKey, vc.navigationItem.titleView, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }

        WCLNavTitlePillView *pill = nil;
        if (vc.navigationItem.titleView && [vc.navigationItem.titleView isKindOfClass:[WCLNavTitlePillView class]]) {
            pill = (WCLNavTitlePillView *)vc.navigationItem.titleView;
        } else {
            pill = [[WCLNavTitlePillView alloc] initWithFrame:CGRectMake(0, 0, 120, 36)];
            pill.tag = kWCLNavTitleTag;
            vc.navigationItem.titleView = pill;
        }
        gActiveTitlePill = pill;

        NSString *nick = wcl_extractChatNickname(vc);
        BOOL showAv = (gPrefs.chatNavShowAvatar && !gActiveChatIsGroup);
        [pill updateWithTitle:nick avatarImage:gCachedOpponentAvatar showAvatar:showAv];
        [pill setNeedsLayout];

        UIView *leftBtn = nil, *rightBtn = nil;
        CGFloat leftX = CGFLOAT_MAX, rightX = -CGFLOAT_MAX;
        if (contentView) {
            wcl_collectBarButtons(contentView, navBar, 0, &leftBtn, &leftX, &rightBtn, &rightX);
        }
        wcl_placeNavGlassCircle(navBar, contentView, leftBtn, kWCLNavLeftGlassTag, YES);
        wcl_placeNavGlassCircle(navBar, contentView, rightBtn, kWCLNavRightGlassTag, YES);
    } else {
        UIView *origTitleView = objc_getAssociatedObject(vc, &kWCLNavOrigTitleViewKey);
        if (vc.navigationItem.titleView && vc.navigationItem.titleView.tag == kWCLNavTitleTag) {
            vc.navigationItem.titleView = origTitleView;
        }
        wcl_placeNavGlassCircle(navBar, contentView, nil, kWCLNavLeftGlassTag, NO);
        wcl_placeNavGlassCircle(navBar, contentView, nil, kWCLNavRightGlassTag, NO);
    }
}

static void wcl_extendChatWallpaperAndTable(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded || CGRectIsEmpty(vc.view.bounds)) return;
    BOOL clearBg = gPrefs.chatBarClearBg;

    if (clearBg) {
        vc.edgesForExtendedLayout = UIRectEdgeAll;
        vc.extendedLayoutIncludesOpaqueBars = YES;
        wcl_setBgClearedByUs(vc.view, YES);
        vc.view.clipsToBounds = YES;
    }

    CGRect fullBounds = vc.view.bounds;

    // 1. 将聊天壁纸延伸到全屏（穿透顶栏和底栏，实现参考图效果）
    UIImageView *wallpaper = nil;
    static const char *const kBgIvars[] = { "m_bgImageView", "m_backgroundView", "m_chatBgView", "m_backgroundImageView" };
    for (size_t i = 0; i < sizeof(kBgIvars) / sizeof(kBgIvars[0]); i++) {
        id obj = wcl_safeObjectIvar(vc, kBgIvars[i]);
        if ([obj isKindOfClass:[UIImageView class]]) {
            wallpaper = (UIImageView *)obj;
            break;
        }
    }
    if (!wallpaper) {
        for (UIView *sub in vc.view.subviews) {
            if ([sub isKindOfClass:[UIImageView class]] &&
                CGRectGetWidth(sub.frame) >= fullBounds.size.width * 0.90 &&
                CGRectGetHeight(sub.frame) >= fullBounds.size.height * 0.45) {
                wallpaper = (UIImageView *)sub;
                break;
            }
        }
    }
    if (clearBg && wallpaper) {
        wallpaper.contentMode = UIViewContentModeScaleAspectFill;
        wallpaper.clipsToBounds = YES;
        if (CGRectGetMinY(wallpaper.frame) > 1.0 || CGRectGetMaxY(wallpaper.frame) < fullBounds.size.height - 1.0) {
            wallpaper.frame = fullBounds;
        }
    }

    // 2. 放开消息列表裁剪并设为全透，使滑动消息能穿过顶栏与底栏下方
    UITableView *tableView = nil;
    id tblObj = wcl_safeObjectIvar(vc, "m_tableView");
    if ([tblObj isKindOfClass:[UITableView class]]) {
        tableView = (UITableView *)tblObj;
    } else {
        for (UIView *sub in vc.view.subviews) {
            if ([sub isKindOfClass:[UITableView class]]) {
                tableView = (UITableView *)sub;
                break;
            }
        }
    }
    if (tableView && clearBg) {
        wcl_setBgClearedByUs(tableView, YES);
        tableView.opaque = NO;
        tableView.clipsToBounds = NO;
        if (tableView.superview && tableView.superview != vc.view &&
            CGRectGetWidth(tableView.superview.frame) >= fullBounds.size.width * 0.90) {
            wcl_setBgClearedByUs(tableView.superview, YES);
            tableView.superview.clipsToBounds = NO;
        }
    }
}

static void wcl_refreshChatVC(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded) return;
    if ([objc_getAssociatedObject(vc, &kWCLChatVCBusyKey) boolValue]) return;
    objc_setAssociatedObject(vc, &kWCLChatVCBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_extendChatWallpaperAndTable(vc);
    wcl_applyChatNavStyle(vc);
    objc_setAssociatedObject(vc, &kWCLChatVCBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_setupChatVCObserver(UIViewController *vc) {
    if (objc_getAssociatedObject(vc, &kWCLChatVCInitKey)) return;
    objc_setAssociatedObject(vc, &kWCLChatVCInitKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    __weak UIViewController *weakVC = vc;
    [[NSNotificationCenter defaultCenter] addObserverForName:kWCLSettingsChangedNote object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
        if (weakVC && weakVC == gActiveChatVC) {
            wcl_refreshChatVC(weakVC);
        }
    }];
}

static void wcl_chatViewDidLoad(UIViewController *self, SEL _cmd) {
    if (orig_chatViewDidLoad) orig_chatViewDidLoad(self, _cmd);
    wcl_setupChatVCObserver(self);
    NSString *usr = wcl_extractChatUserName(self);
    gActiveChatIsGroup = ([usr isKindOfClass:[NSString class]] && [usr hasSuffix:@"@chatroom"]);
    gCachedOpponentAvatar = nil;
    gActiveChatVC = self;
    wcl_refreshChatVC(self);
}

static void wcl_chatViewWillAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_chatViewWillAppear) orig_chatViewWillAppear(self, _cmd, animated);
    wcl_setupChatVCObserver(self);
    NSString *usr = wcl_extractChatUserName(self);
    BOOL isGroup = ([usr isKindOfClass:[NSString class]] && [usr hasSuffix:@"@chatroom"]);
    if (gActiveChatVC != self) {
        gCachedOpponentAvatar = nil;
    }
    gActiveChatIsGroup = isGroup;
    gActiveChatVC = self;
    wcl_refreshChatVC(self);
}

static void wcl_chatViewDidAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_chatViewDidAppear) orig_chatViewDidAppear(self, _cmd, animated);
    wcl_refreshChatVC(self);
}

static void wcl_chatViewDidLayout(UIViewController *self, SEL _cmd) {
    if (orig_chatViewDidLayout) orig_chatViewDidLayout(self, _cmd);
    if (self == gActiveChatVC) {
        wcl_refreshChatVC(self);
    }
}

static void wcl_chatViewWillDisappear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_chatViewWillDisappear) orig_chatViewWillDisappear(self, _cmd, animated);
    if (self.isMovingFromParentViewController || self.isBeingDismissed) {
        wcl_restoreNavBarForVC(self);
        if (gActiveChatVC == self) {
            gActiveChatVC = nil;
            gActiveTitlePill = nil;
            gCachedOpponentAvatar = nil;
        }
    }
}

#pragma mark - 3. 聊天窗口底栏透明与输入框液态胶囊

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
        "m_backgroundView", "m_toolBarBgView", "m_toolViewBg",
        "m_inputBackgroundView", "m_toolbarBackgroundView", "m_safeAreaView"
    };
    for (size_t i = 0; i < sizeof(kIvars) / sizeof(kIvars[0]); i++) {
        id obj = wcl_safeObjectIvar(barView, kIvars[i]);
        if ([obj isKindOfClass:[UIView class]]) {
            UIView *v = (UIView *)obj;
            if (v.tag == kWCLChatBarTag || v.tag == kWCLInputGlassTag || v.tag == kWCLChatBtnTag) continue;
            if (CGRectGetHeight(v.frame) > 170.0) continue;
            if (wcl_containsInteractiveOrInput(v)) {
                wcl_setBgClearedByUs(v, clearBg);
                v.opaque = !clearBg;
                wcl_clearLayersInView(v, CGRectGetWidth(barView.bounds), 40.0, YES, clearBg);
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
        // 清理顶部输入栏及底部安全区条（不超过 170pt），避开展开的表情/更多面板
        if (CGRectGetHeight(rectInRoot) > 170.0) continue;

        NSString *cls = NSStringFromClass([sub class]);
        BOOL isInputCtrl = ([cls containsString:@"GrowText"] || [cls containsString:@"TextView"] || [sub isKindOfClass:[UITextView class]]);
        if (isInputCtrl || [sub isKindOfClass:[UIButton class]]) continue;

        BOOL hasInteractive = wcl_containsInteractiveOrInput(sub);
        BOOL isFullWidth = (CGRectGetWidth(rectInRoot) >= rootW - 24.0);
        BOOL isSeparator = (CGRectGetWidth(rectInRoot) >= rootW * 0.45 && CGRectGetHeight(rectInRoot) > 0.0 && CGRectGetHeight(rectInRoot) <= 2.0);
        BOOL isExplicitBg = ([cls containsString:@"VisualEffect"] || [cls containsString:@"Background"] ||
                             [cls containsString:@"BgView"] || [cls containsString:@"Blur"] ||
                             [cls containsString:@"Backdrop"] || [cls containsString:@"Separator"] ||
                             [cls containsString:@"Divider"] || [cls containsString:@"TopLine"] ||
                             [cls containsString:@"SafeArea"]);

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

    wcl_applyLiquidProps(glass, NO, 0, MIN(gPrefs.bubbleAlpha, 0.36));
    CGRect target = isCircle ? CGRectInset(b, -1.0, -1.0) : CGRectInset(b, -2.0, -1.0);
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    } else {
        [glass applyBackdropEffectsIfNeeded];
    }
    if (btnView.subviews.firstObject != glass) [btnView sendSubviewToBack:glass];
}

static void wcl_processChatInputBar(UIView *barView) {
    if (!barView || CGRectIsEmpty(barView.bounds)) return;
    wcl_setupInputObserver(barView);

    BOOL clearBg = gPrefs.chatBarClearBg;
    BOOL wholeCapsule = gPrefs.chatBarCapsule;
    BOOL btnsGlass = gPrefs.chatBtnsGlass;

    if (CGRectGetHeight(barView.bounds) <= 170.0) {
        wcl_setBgClearedByUs(barView, clearBg);
        barView.opaque = !clearBg;
        barView.clipsToBounds = NO;
        wcl_clearLayersInView(barView, CGRectGetWidth(barView.bounds), 40.0, YES, clearBg);

        UIView *sup = barView.superview;
        for (int level = 0; level < 2 && sup; level++) {
            if (CGRectGetHeight(sup.bounds) <= 175.0) {
                NSString *supCls = NSStringFromClass([sup class]);
                if ([supCls containsString:@"InputTool"] || [supCls containsString:@"ToolViewBar"] ||
                    [supCls containsString:@"BottomBar"] || [supCls containsString:@"ChatBar"]) {
                    wcl_setBgClearedByUs(sup, clearBg);
                    sup.opaque = !clearBg;
                    sup.clipsToBounds = NO;
                    wcl_clearLayersInView(sup, CGRectGetWidth(sup.bounds), 40.0, YES, clearBg);
                }
            }
            sup = sup.superview;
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

    wcl_applyLiquidProps(barGlass, NO, 0, MIN(gPrefs.bubbleAlpha, 0.36));
    CGRect target = CGRectInset(stripUnion, -6.0, -5.0);
    target.origin.x = MAX(8.0, target.origin.x);
    target.size.width = MIN(barView.bounds.size.width - 16.0, target.size.width);

    if (!CGRectEqualToRect(barGlass.frame, target)) {
        barGlass.frame = target;
        [barGlass setNeedsLayout];
    } else {
        [barGlass applyBackdropEffectsIfNeeded];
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

    wcl_applyLiquidProps(glass, NO, 0, MIN(0.45, MAX(0.28, gPrefs.bubbleAlpha)));
    CGRect target = CGRectInset(self.bounds, -4.0, -2.0);
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    } else {
        [glass applyBackdropEffectsIfNeeded];
    }
    if (self.subviews.firstObject != glass) [self sendSubviewToBack:glass];
}

#pragma mark - 4. 聊天气泡、红包与转账液态胶囊 + 圆形头像

static void (*orig_msgLayoutSubviews)(id, SEL) = NULL;
static void (*orig_msgLayoutContent)(id, SEL) = NULL;
static void (*orig_msgUpdateBgImage)(id, SEL) = NULL;
static void (*orig_msgUpdateStatus)(id, SEL) = NULL;
static void (*orig_textLayoutContent)(id, SEL) = NULL;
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

static void wcl_adaptPayLabelColors(UIView *host, int depth, BOOL adaptDarkInLightMode) {
    if (!host || depth > 4) return;
    BOOL isDarkUI = (host.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    for (UIView *sub in host.subviews) {
        if (sub.tag == kWCLBubbleGlassTag) continue;
        if ([sub isKindOfClass:[UILabel class]]) {
            UILabel *lbl = (UILabel *)sub;
            UIColor *saved = objc_getAssociatedObject(lbl, &kWCLOrigTextColorKey);
            if (!adaptDarkInLightMode || isDarkUI) {
                if (saved) {
                    lbl.textColor = saved;
                    objc_setAssociatedObject(lbl, &kWCLOrigTextColorKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
            } else {
                UIColor *cur = saved ?: lbl.textColor;
                if (cur) {
                    CGFloat r = 0, g = 0, b = 0, a = 0;
                    BOOL got = [cur getRed:&r green:&g blue:&b alpha:&a];
                    if (!got) {
                        CGFloat w = 0;
                        if ([cur getWhite:&w alpha:&a]) { r = g = b = w; got = YES; }
                    }
                    if (got && a > 0.45) {
                        CGFloat lum = 0.299 * r + 0.587 * g + 0.114 * b;
                        if (lum > 0.78) {
                            if (!saved) {
                                objc_setAssociatedObject(lbl, &kWCLOrigTextColorKey, cur, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                            }
                            CGFloat targetW = (lbl.font && lbl.font.pointSize <= 13.0) ? 0.36 : 0.10;
                            lbl.textColor = [UIColor colorWithWhite:targetW alpha:1.0];
                        }
                    }
                }
            }
        } else {
            wcl_adaptPayLabelColors(sub, depth + 1, adaptDarkInLightMode);
        }
    }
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
        BOOL coversStrip = (w >= cardW * 0.65 && h >= 14.0 && h <= 44.0);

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

static UIImageView *wcl_findStretchableImageRecursive(UIView *v, int depth) {
    if (!v || depth > 3) return nil;
    for (UIView *sub in v.subviews) {
        if (sub.tag == kWCLBubbleGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"HeadImage"] || [cls containsString:@"Avatar"]) continue;
        if ([sub isKindOfClass:[UIImageView class]]) {
            UIImageView *iv = (UIImageView *)sub;
            if (CGRectGetWidth(iv.frame) >= 34.0 && CGRectGetHeight(iv.frame) >= 28.0) {
                UIImage *saved = objc_getAssociatedObject(iv, &kWCLOrigImgKey);
                UIImage *imgToCheck = saved ?: iv.image;
                if (imgToCheck && !UIEdgeInsetsEqualToEdgeInsets(imgToCheck.capInsets, UIEdgeInsetsZero)) {
                    return iv;
                }
                if ([cls containsString:@"Bubble"] || [cls containsString:@"BgImage"]) {
                    return iv;
                }
            }
        }
        UIImageView *found = wcl_findStretchableImageRecursive(sub, depth + 1);
        if (found) return found;
    }
    return nil;
}

static UIImageView *wcl_findBubbleImageView(UIView *cellView) {
    static const char *const kIvars[] = { "m_bgImageView", "m_bubbleImageView", "m_bgImgView" };
    for (size_t i = 0; i < sizeof(kIvars) / sizeof(kIvars[0]); i++) {
        id obj = wcl_safeObjectIvar(cellView, kIvars[i]);
        if ([obj isKindOfClass:[UIImageView class]]) return (UIImageView *)obj;
    }
    @try {
        id kvcObj = [cellView valueForKey:@"m_bgImageView"];
        if ([kvcObj isKindOfClass:[UIImageView class]]) return (UIImageView *)kvcObj;
    } @catch (NSException *e) {}

    return wcl_findStretchableImageRecursive(cellView, 0);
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
    id vm = wcl_safeCallObjectNoArg(cellView, "viewModel");
    if (vm) {
        SEL senderSel = NSSelectorFromString(@"isSender");
        Method m = class_getInstanceMethod([vm class], senderSel);
        if (m && method_getNumberOfArguments(m) == 2) {
            char *ret = method_copyReturnType(m);
            BOOL isBool = (ret && (ret[0] == 'B' || ret[0] == 'c'));
            if (ret) free(ret);
            if (isBool) {
                @try {
                    return ((BOOL (*)(id, SEL))objc_msgSend)(vm, senderSel);
                } @catch (NSException *e) {}
            }
        }
    }
    CGRect frameInCell = (container == cellView) ? bubbleFrame : [container convertRect:bubbleFrame toView:cellView];
    CGFloat leftGap = CGRectGetMinX(frameInCell);
    CGFloat rightGap = CGRectGetWidth(cellView.bounds) - CGRectGetMaxX(frameInCell);
    return (rightGap < leftGap);
}

static UIImage *wcl_firstUIImageInView(UIView *v, int depth) {
    if (!v || depth > 2) return nil;
    if ([v isKindOfClass:[UIImageView class]]) {
        UIImage *img = ((UIImageView *)v).image;
        if (img && img.size.width > 1.0 && img.size.height > 1.0) return img;
    }
    for (UIView *sub in v.subviews) {
        UIImage *img = wcl_firstUIImageInView(sub, depth + 1);
        if (img) return img;
    }
    return nil;
}

static void wcl_styleAvatarAndCaptureOpponent(UIView *cellView, BOOL isOutgoing) {
    UIView *headView = wcl_safeObjectIvar(cellView, "m_headImageView");
    if (![headView isKindOfClass:[UIView class]]) {
        for (UIView *sub in cellView.subviews) {
            if ([NSStringFromClass([sub class]) containsString:@"HeadImage"]) {
                headView = sub;
                break;
            }
        }
    }
    if (!headView) return;

    CGFloat w = CGRectGetWidth(headView.bounds);
    if (w >= 28.0 && w <= 56.0) {
        if (gPrefs.chatRoundAvatar) {
            if (![objc_getAssociatedObject(headView, &kWCLAvatarCornerKey) boolValue]) {
                objc_setAssociatedObject(headView, &kWCLAvatarCornerKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                objc_setAssociatedObject(headView, &kWCLOrigAvatarCornerKey, @(headView.layer.cornerRadius), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            headView.layer.cornerRadius = w * 0.5;
            headView.clipsToBounds = YES;
            for (UIView *sub in headView.subviews) {
                if ([sub isKindOfClass:[UIImageView class]] && CGRectGetWidth(sub.bounds) >= w * 0.85) {
                    sub.layer.cornerRadius = CGRectGetWidth(sub.bounds) * 0.5;
                    sub.clipsToBounds = YES;
                }
            }
        } else if ([objc_getAssociatedObject(headView, &kWCLAvatarCornerKey) boolValue]) {
            NSNumber *origR = objc_getAssociatedObject(headView, &kWCLOrigAvatarCornerKey);
            headView.layer.cornerRadius = origR ? (CGFloat)[origR doubleValue] : 4.0;
            objc_setAssociatedObject(headView, &kWCLAvatarCornerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }

    // 私聊模式下顺手采集已加载的对方头像图片给顶栏居中胶囊使用
    if (!isOutgoing && !gActiveChatIsGroup && gPrefs.chatNavShowAvatar && !gCachedOpponentAvatar) {
        UIImage *img = wcl_firstUIImageInView(headView, 0);
        if (img) {
            gCachedOpponentAvatar = img;
            WCLNavTitlePillView *pill = gActiveTitlePill;
            UIViewController *chatVC = gActiveChatVC;
            if (pill && chatVC) {
                [pill updateWithTitle:wcl_extractChatNickname(chatVC) avatarImage:img showAvatar:YES];
            }
        }
    }
}

static void wcl_hideAnyLingeringGlass(UIView *cellView) {
    UIImageView *bgImg = wcl_findBubbleImageView(cellView);
    if (bgImg && bgImg.superview) {
        UIView *g = [bgImg.superview viewWithTag:kWCLBubbleGlassTag];
        if (g && !g.hidden) g.hidden = YES;
    }
    UIView *g2 = [cellView viewWithTag:kWCLBubbleGlassTag];
    if (g2 && !g2.hidden) g2.hidden = YES;
}

static void wcl_updateBubbleGlass(UIView *cellView) {
    if (!cellView || CGRectIsEmpty(cellView.bounds)) return;

    WCLBubbleKind kind = wcl_classifyBubbleCell(cellView);
    if (kind == WCLBubbleKindSkip) {
        wcl_hideAnyLingeringGlass(cellView);
        return;
    }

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

    BOOL isOutgoing = wcl_isOutgoingCell(cellView, rawFrame, container);
    wcl_styleAvatarAndCaptureOpponent(cellView, isOutgoing);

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
                wcl_adaptPayLabelColors(container, 0, NO);
            }
        }
        return;
    }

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
        wcl_adaptPayLabelColors(container, 0, YES);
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

    NSInteger colorIdx = isOutgoing ? gPrefs.bubbleOutColorIdx : gPrefs.bubbleInColorIdx;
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
        [glass applyBackdropEffectsIfNeeded];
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

static void wcl_msgUpdateBgImage(UIView *self, SEL _cmd) {
    if (orig_msgUpdateBgImage) orig_msgUpdateBgImage(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_msgUpdateStatus(UIView *self, SEL _cmd) {
    if (orig_msgUpdateStatus) orig_msgUpdateStatus(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_textLayoutContent(UIView *self, SEL _cmd) {
    if (orig_textLayoutContent) orig_textLayoutContent(self, _cmd);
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

#pragma mark - 5. 微信原生设置页入口 (NewSettingViewController)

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

static BOOL wcl_isVoidBoolMethod(Method m) {
    if (!m || method_getNumberOfArguments(m) != 3) return NO;
    char *ret = method_copyReturnType(m);
    char *arg = method_copyArgumentType(m, 2);
    BOOL ok = (ret && ret[0] == 'v' && arg && (arg[0] == 'B' || arg[0] == 'c'));
    if (ret) free(ret);
    if (arg) free(arg);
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

static void wcl_hookVoidBoolMethod(const char *clsName, SEL sel, IMP newImp, IMP *origOut) {
    Class cls = NSClassFromString([NSString stringWithUTF8String:clsName]);
    if (!cls) return;
    Method m = class_getInstanceMethod(cls, sel);
    if (!wcl_isVoidBoolMethod(m)) return;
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

    // 2. 聊天窗口全屏透明 + 顶栏居中头像昵称胶囊
    Class chatVCCls = NSClassFromString(@"BaseMsgContentViewController");
    if (chatVCCls) {
        wcl_hookVoidNoArgMethod("BaseMsgContentViewController", @selector(viewDidLoad), (IMP)wcl_chatViewDidLoad, (IMP *)&orig_chatViewDidLoad);
        wcl_hookVoidBoolMethod("BaseMsgContentViewController", @selector(viewWillAppear:), (IMP)wcl_chatViewWillAppear, (IMP *)&orig_chatViewWillAppear);
        wcl_hookVoidBoolMethod("BaseMsgContentViewController", @selector(viewDidAppear:), (IMP)wcl_chatViewDidAppear, (IMP *)&orig_chatViewDidAppear);
        wcl_hookVoidNoArgMethod("BaseMsgContentViewController", @selector(viewDidLayoutSubviews), (IMP)wcl_chatViewDidLayout, (IMP *)&orig_chatViewDidLayout);
        wcl_hookVoidBoolMethod("BaseMsgContentViewController", @selector(viewWillDisappear:), (IMP)wcl_chatViewWillDisappear, (IMP *)&orig_chatViewWillDisappear);
    }

    // 3. 聊天窗口底栏透明与液态胶囊输入框
    Class barCls = NSClassFromString(@"InputToolViewBar");
    Class toolCls = NSClassFromString(@"MMInputToolView");
    if (barCls) {
        wcl_hookVoidNoArgMethod("InputToolViewBar", @selector(layoutSubviews), (IMP)wcl_inputBarLayoutSubviews, (IMP *)&orig_inputBarLayout);
    }
    if (toolCls && wcl_classDefinesOwnMethod(toolCls, @selector(layoutSubviews))) {
        wcl_hookVoidNoArgMethod("MMInputToolView", @selector(layoutSubviews), (IMP)wcl_inputToolLayoutSubviews, (IMP *)&orig_inputToolLayout);
    }
    wcl_hookVoidNoArgMethod("MMGrowTextView", @selector(layoutSubviews), (IMP)wcl_growLayoutSubviews, (IMP *)&orig_growLayout);

    // 4. 聊天气泡、红包与转账液态胶囊
    SEL layoutContentSel = NSSelectorFromString(@"layoutContentView");
    wcl_hookVoidNoArgMethod("CommonMessageCellView", @selector(layoutSubviews), (IMP)wcl_msgLayoutSubviews, (IMP *)&orig_msgLayoutSubviews);
    wcl_hookVoidNoArgMethod("CommonMessageCellView", layoutContentSel, (IMP)wcl_msgLayoutContent, (IMP *)&orig_msgLayoutContent);
    wcl_hookVoidNoArgMethod("CommonMessageCellView", NSSelectorFromString(@"updateBgImageView"), (IMP)wcl_msgUpdateBgImage, (IMP *)&orig_msgUpdateBgImage);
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

    // 5. 微信原生设置页入口
    Class settingCls = NSClassFromString(@"NewSettingViewController");
    if (settingCls) {
        class_addMethod(settingCls, @selector(wcl_openSettingsFromWeChat), (IMP)wcl_openSettingsFromWeChat, "v@:");
        wcl_hookVoidNoArgMethod("NewSettingViewController", NSSelectorFromString(@"reloadTableData"), (IMP)wcl_reloadTableData, (IMP *)&orig_reloadTableData);
    }
}
