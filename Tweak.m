#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#import <stdlib.h>

// LiquidGlass 3.1 — 保留 3.0 设置键与功能布局，增强输入控件状态恢复及网格缓存线程安全。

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

#pragma mark - Preference Keys (液态玻璃 3.1)

// 界面总开关 & 液态玻璃核心参数 (IMG_0595)
static NSString *const kWCLMasterEnabledKey       = @"WCL2_Master_Enabled";
static NSString *const kWCLTransparentModeKey     = @"WCL2_TransparentMode";
static NSString *const kWCLGlassLightColorKey     = @"WCL2_GlassLightColor";
static NSString *const kWCLGlassDarkColorKey      = @"WCL2_GlassDarkColor";
static NSString *const kWCLGlassColorAlphaKey     = @"WCL2_GlassColorAlpha";
static NSString *const kWCLGlassRefractionKey     = @"WCL2_GlassRefraction";
static NSString *const kWCLGlassBlurRadiusKey     = @"WCL2_GlassBlurRadius";

// 基本设置 (IMG_0595 + WeChatStyle 底栏需求)
static NSString *const kWCLTabHideLabelsKey       = @"WCL2_TabHideLabels";
static NSString *const kWCLTabIconScaleKey        = @"WCL3_TabIconScale";
static NSString *const kWCLTabBgAlphaKey          = @"WCL3_TabBgAlpha";

// 聊天界面 (IMG_0596)
static NSString *const kWCLBubbleEnabledKey       = @"WCL2_Bubble_Enabled";
static NSString *const kWCLBubbleInLightBgKey     = @"WCL2_Bubble_InLightBg";
static NSString *const kWCLBubbleInDarkBgKey      = @"WCL2_Bubble_InDarkBg";
static NSString *const kWCLBubbleOutLightBgKey    = @"WCL2_Bubble_OutLightBg";
static NSString *const kWCLBubbleOutDarkBgKey     = @"WCL2_Bubble_OutDarkBg";
static NSString *const kWCLBubbleBgAlphaKey       = @"WCL2_Bubble_BgAlpha";

static NSString *const kWCLBubbleInLightTextKey   = @"WCL2_Bubble_InLightText";
static NSString *const kWCLBubbleInDarkTextKey    = @"WCL2_Bubble_InDarkText";
static NSString *const kWCLBubbleOutLightTextKey  = @"WCL2_Bubble_OutLightText";
static NSString *const kWCLBubbleOutDarkTextKey   = @"WCL2_Bubble_OutDarkText";

static NSString *const kWCLInputHideBgKey         = @"WCL2_Input_HideBg";
static NSString *const kWCLInputGlassifyKey       = @"WCL2_Input_Glassify";
static NSString *const kWCLMenuGlassEnabledKey    = @"WCL2_ContextMenu_Glass";

// 其他设置 (IMG_0597，已取消 列表设置 与 底部导航栏)
static NSString *const kWCLGlobalBgEnabledKey     = @"WCL2_GlobalBg_Enabled";
static NSString *const kWCLNavHideBgKey           = @"WCL2_Nav_HideBg";
static NSString *const kWCLNavGradientKey         = @"WCL2_Nav_Gradient";
static NSString *const kWCLNavGlassifyKey         = @"WCL2_Nav_Glassify";
static NSString *const kWCLSearchHideBgKey        = @"WCL2_Search_HideBg";
static NSString *const kWCLMeshEnabledKey         = @"WCL2_MeshRefract_Enabled";

static NSString *const kWCLSettingsChangedNote    = @"WCLiquidGlass2SettingsDidChange";

// View Tags
static const NSInteger kWCLTabFrostTag       = 952716;
static const NSInteger kWCLTabSelectPillTag  = 952717;
static const NSInteger kWCLBubbleGlassTag    = 952718;
static const NSInteger kWCLInputGlassTag     = 952719;
static const NSInteger kWCLChatBtnTag        = 952721;
static const NSInteger kWCLNavLeftGlassTag   = 952725;
static const NSInteger kWCLNavRightGlassTag  = 952726;
static const NSInteger kWCLNavTitleTag       = 952727;
static const NSInteger kWCLNavGradTag        = 952728;
static const NSInteger kWCLGlobalBgTag       = 952729;
static const NSInteger kWCLMenuGlassTag      = 952730;
static const NSInteger kWCLSearchGlassTag    = 952731;

// Unique Associated Object Keys
static char kWCLHiddenByUsKey;
static char kWCLOrigAlphaKey;
static char kWCLOrigHiddenKey;
static char kWCLOrigClipsToBoundsKey;
static char kWCLOrigOpaqueKey;
static char kWCLOrigEffectKey;
static char kWCLVisualEffectModifiedKey;
static char kWCLOrigLayerHiddenKey;
static char kWCLOrigLayerContentsKey;
static char kWCLOrigLayerBorderWidthKey;
static char kWCLOrigLayerBorderColorKey;
static char kWCLOrigLayerShadowOpacityKey;
static char kWCLOrigNavBgColorKey;
static char kWCLOrigNavBarTintColorKey;
static char kWCLOrigNavOpaqueKey;
static char kWCLOrigNavLayerBgColorKey;
static char kWCLOrigWallpaperContentModeKey;
static char kWCLOrigWallpaperSuperviewFrameKey;
static char kWCLOrigVCEdgesForExtendedLayoutKey;
static char kWCLOrigVCExtendedLayoutOpaqueBarsKey;
static char kWCLTabOrigScrollAppKey;
static char kWCLOrigImgKey;
static char kWCLOrigHiImgKey;
static char kWCLOrigBgColorKey;
static char kWCLOrigTextColorKey;
static char kWCLHiddenLayerKey;
static char kWCLOrigLayerBgKey;
static char kWCLIconScaledByUsKey;
static char kWCLIconOrigTransformKey;
static char kWCLNavItemOrigStdAppKey;
static char kWCLNavItemOrigScrollAppKey;
static char kWCLNavItemOrigCompactAppKey;
static char kWCLNavBarBusyKey;
static char kWCLTabInitKey;
static char kWCLTabBusyKey;
static char kWCLTabBtnBusyKey;
static char kWCLTabOrigAppKey;
static char kWCLTabOrigBgImgKey;
static char kWCLTabOrigShImgKey;
static char kWCLTabOrigTransKey;
static char kWCLTabOrigOpaqueKey;
static char kWCLTabSelectedIdxKey;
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
static char kWCLGlobalBgHookInitKey;
static char kWCLSectionTagKey;
static char kWCLOrigWallpaperFrameKey;
static char kWCLBlockedBubbleKey;
static char kWCLInputBusyKey;

#pragma mark - Color & Hex Helpers

static UIColor *wcl_colorFromHex(NSString *hex, UIColor *fallback) {
    if (![hex isKindOfClass:[NSString class]]) return fallback;
    NSString *clean = [[hex stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if ([clean hasPrefix:@"#"]) clean = [clean substringFromIndex:1];
    if (clean.length != 6) return fallback;
    unsigned int rgb = 0;
    if (![[NSScanner scannerWithString:clean] scanHexInt:&rgb]) return fallback;
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:1.0];
}

static NSString *wcl_hexFromColor(UIColor *color) {
    if (!color) return @"#FFFFFF";
    CGFloat r = 1.0, g = 1.0, b = 1.0, a = 1.0;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat w = 1.0;
        if ([color getWhite:&w alpha:&a]) {
            r = g = b = w;
        }
    }
    int ri = (int)lround(MAX(0.0, MIN(1.0, r)) * 255.0);
    int gi = (int)lround(MAX(0.0, MIN(1.0, g)) * 255.0);
    int bi = (int)lround(MAX(0.0, MIN(1.0, b)) * 255.0);
    return [NSString stringWithFormat:@"#%02X%02X%02X", ri, gi, bi];
}

static UIColor *wcl_dynamicPair(UIColor *lightColor, UIColor *darkColor, CGFloat alpha) {
    return [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
        UIColor *base = (trait.userInterfaceStyle == UIUserInterfaceStyleDark) ? darkColor : lightColor;
        return [base colorWithAlphaComponent:MAX(0.0, MIN(1.0, alpha))];
    }];
}

#pragma mark - Global Background Image Storage

static UIImage *gCachedGlobalBgImage = nil;
static BOOL gGlobalBgLoaded = NO;

static NSString *wcl_globalBgPath(void) {
    NSString *doc = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    return [doc stringByAppendingPathComponent:@"WCLiquidGlassBG.jpg"];
}

static UIImage *wcl_globalBgImage(void) {
    if (!gGlobalBgLoaded) {
        gGlobalBgLoaded = YES;
        NSString *path = wcl_globalBgPath();
        if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
            gCachedGlobalBgImage = [UIImage imageWithContentsOfFile:path];
        }
    }
    return gCachedGlobalBgImage;
}

static void wcl_saveGlobalBgImage(UIImage *img) {
    NSString *path = wcl_globalBgPath();
    if (img) {
        NSData *data = UIImageJPEGRepresentation(img, 0.90);
        if (data) {
            [data writeToFile:path atomically:YES];
            gCachedGlobalBgImage = [UIImage imageWithData:data];
            gGlobalBgLoaded = YES;
        }
    } else {
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
        gCachedGlobalBgImage = nil;
        gGlobalBgLoaded = YES;
    }
}

#pragma mark - Cached Preferences

typedef struct {
    BOOL masterEnabled;
    BOOL transparentMode;
    CGFloat glassColorAlpha;
    CGFloat refractionValue;   // 0.00 ~ 40.00 (UI 显示 20.03)
    CGFloat blurRadius;        // 0.00 ~ 20.00 (UI 显示 2.00)

    BOOL tabHideLabels;
    CGFloat tabIconScale;
    CGFloat tabBgAlpha;

    BOOL bubbleEnabled;
    CGFloat bubbleBgAlpha;
    BOOL inputHideBg;
    BOOL inputGlassify;
    BOOL menuGlassEnabled;

    BOOL globalBgEnabled;
    BOOL navHideBg;
    BOOL navGradient;
    BOOL navGlassify;
    BOOL searchHideBg;
    BOOL meshEnabled;
} WCLPrefs;

static WCLPrefs gPrefs;
static UIColor *gGlassLightColor;
static UIColor *gGlassDarkColor;
static UIColor *gBubbleInLightBg;
static UIColor *gBubbleInDarkBg;
static UIColor *gBubbleOutLightBg;
static UIColor *gBubbleOutDarkBg;
static UIColor *gBubbleInLightText;
static UIColor *gBubbleInDarkText;
static UIColor *gBubbleOutLightText;
static UIColor *gBubbleOutDarkText;

static BOOL wcl_udBool(NSUserDefaults *ud, NSString *key, BOOL def) {
    return ([ud objectForKey:key] == nil) ? def : [ud boolForKey:key];
}

static CGFloat wcl_udFloat(NSUserDefaults *ud, NSString *key, CGFloat def) {
    return ([ud objectForKey:key] == nil) ? def : (CGFloat)[ud doubleForKey:key];
}

static NSString *wcl_udHex(NSUserDefaults *ud, NSString *key, NSString *def) {
    NSString *s = [ud stringForKey:key];
    return (s.length >= 6) ? s : def;
}

static void wcl_loadPrefs(void) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    gPrefs.masterEnabled      = wcl_udBool(ud, kWCLMasterEnabledKey, YES);
    gPrefs.transparentMode    = wcl_udBool(ud, kWCLTransparentModeKey, YES);
    gPrefs.glassColorAlpha    = wcl_udFloat(ud, kWCLGlassColorAlphaKey, 0.70);
    gPrefs.refractionValue    = wcl_udFloat(ud, kWCLGlassRefractionKey, 20.03);
    gPrefs.blurRadius         = wcl_udFloat(ud, kWCLGlassBlurRadiusKey, 2.00);

    gGlassLightColor = wcl_colorFromHex(wcl_udHex(ud, kWCLGlassLightColorKey, @"#FFFFFF"), [UIColor whiteColor]);
    gGlassDarkColor  = wcl_colorFromHex(wcl_udHex(ud, kWCLGlassDarkColorKey, @"#1C1C1C"), [UIColor colorWithWhite:0.11 alpha:1.0]);

    gPrefs.tabHideLabels      = wcl_udBool(ud, kWCLTabHideLabelsKey, YES);
    gPrefs.tabIconScale       = wcl_udFloat(ud, kWCLTabIconScaleKey, 2.50);
    gPrefs.tabBgAlpha         = wcl_udFloat(ud, kWCLTabBgAlphaKey, 0.24);

    gPrefs.bubbleEnabled      = wcl_udBool(ud, kWCLBubbleEnabledKey, YES);
    gBubbleInLightBg   = wcl_colorFromHex(wcl_udHex(ud, kWCLBubbleInLightBgKey, @"#FFFFFF"), [UIColor whiteColor]);
    gBubbleInDarkBg    = wcl_colorFromHex(wcl_udHex(ud, kWCLBubbleInDarkBgKey, @"#292929"), [UIColor colorWithWhite:0.16 alpha:1.0]);
    gBubbleOutLightBg  = wcl_colorFromHex(wcl_udHex(ud, kWCLBubbleOutLightBgKey, @"#6ED173"), [UIColor colorWithRed:0.43 green:0.82 blue:0.45 alpha:1.0]);
    gBubbleOutDarkBg   = wcl_colorFromHex(wcl_udHex(ud, kWCLBubbleOutDarkBgKey, @"#2E8540"), [UIColor colorWithRed:0.18 green:0.52 blue:0.25 alpha:1.0]);
    gPrefs.bubbleBgAlpha      = wcl_udFloat(ud, kWCLBubbleBgAlphaKey, 0.22);

    gBubbleInLightText  = wcl_colorFromHex(wcl_udHex(ud, kWCLBubbleInLightTextKey, @"#141414"), [UIColor colorWithWhite:0.08 alpha:1.0]);
    gBubbleInDarkText   = wcl_colorFromHex(wcl_udHex(ud, kWCLBubbleInDarkTextKey, @"#F2F2F2"), [UIColor colorWithWhite:0.95 alpha:1.0]);
    gBubbleOutLightText = wcl_colorFromHex(wcl_udHex(ud, kWCLBubbleOutLightTextKey, @"#141414"), [UIColor colorWithWhite:0.08 alpha:1.0]);
    gBubbleOutDarkText  = wcl_colorFromHex(wcl_udHex(ud, kWCLBubbleOutDarkTextKey, @"#F2F2F2"), [UIColor colorWithWhite:0.95 alpha:1.0]);

    gPrefs.inputHideBg        = wcl_udBool(ud, kWCLInputHideBgKey, YES);
    gPrefs.inputGlassify      = wcl_udBool(ud, kWCLInputGlassifyKey, YES);
    gPrefs.menuGlassEnabled   = wcl_udBool(ud, kWCLMenuGlassEnabledKey, YES);

    gPrefs.globalBgEnabled    = wcl_udBool(ud, kWCLGlobalBgEnabledKey, NO);
    gPrefs.navHideBg          = wcl_udBool(ud, kWCLNavHideBgKey, YES);
    gPrefs.navGradient        = wcl_udBool(ud, kWCLNavGradientKey, NO);
    gPrefs.navGlassify        = wcl_udBool(ud, kWCLNavGlassifyKey, YES);
    gPrefs.searchHideBg       = wcl_udBool(ud, kWCLSearchHideBgKey, YES);
    gPrefs.meshEnabled        = wcl_udBool(ud, kWCLMeshEnabledKey, NO);
}

static void wcl_notifyChanged(void) {
    wcl_loadPrefs();
    [[NSNotificationCenter defaultCenter] postNotificationName:kWCLSettingsChangedNote object:nil];
}

static void wcl_resetAllDefaults(void) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSArray *keys = @[
        kWCLMasterEnabledKey, kWCLTransparentModeKey, kWCLGlassLightColorKey, kWCLGlassDarkColorKey,
        kWCLGlassColorAlphaKey, kWCLGlassRefractionKey, kWCLGlassBlurRadiusKey,
        kWCLTabHideLabelsKey, kWCLTabIconScaleKey, kWCLTabBgAlphaKey,
        kWCLBubbleEnabledKey, kWCLBubbleInLightBgKey, kWCLBubbleInDarkBgKey,
        kWCLBubbleOutLightBgKey, kWCLBubbleOutDarkBgKey, kWCLBubbleBgAlphaKey,
        kWCLBubbleInLightTextKey, kWCLBubbleInDarkTextKey, kWCLBubbleOutLightTextKey, kWCLBubbleOutDarkTextKey,
        kWCLInputHideBgKey, kWCLInputGlassifyKey, kWCLMenuGlassEnabledKey,
        kWCLGlobalBgEnabledKey, kWCLNavHideBgKey, kWCLNavGradientKey, kWCLNavGlassifyKey,
        kWCLSearchHideBgKey, kWCLMeshEnabledKey
    ];
    for (NSString *k in keys) {
        [ud removeObjectForKey:k];
    }
    wcl_saveGlobalBgImage(nil);
    wcl_notifyChanged();
}

static CGFloat wcl_normalizedRefraction(void) {
    return MAX(0.0, MIN(1.0, gPrefs.refractionValue / 40.0));
}

static CGFloat wcl_chromeGlassAlpha(void) {
    // 0.70 的 UI 参数映射为保持通透感的玻璃着色透明度
    CGFloat base = MAX(0.0, MIN(1.0, gPrefs.glassColorAlpha));
    return gPrefs.transparentMode ? (base * 0.42) : (base * 0.65);
}

#pragma mark - Safe Runtime / View Helpers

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
            objc_setAssociatedObject(v, &kWCLOrigHiddenKey, @(v.hidden), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        v.hidden = YES;
        v.alpha = 0.0;
    } else if (hiddenByUs) {
        NSNumber *origAlpha = objc_getAssociatedObject(v, &kWCLOrigAlphaKey);
        NSNumber *origHidden = objc_getAssociatedObject(v, &kWCLOrigHiddenKey);
        v.hidden = origHidden ? origHidden.boolValue : NO;
        v.alpha = origAlpha ? (CGFloat)origAlpha.doubleValue : 1.0;
        objc_setAssociatedObject(v, &kWCLHiddenByUsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(v, &kWCLOrigAlphaKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(v, &kWCLOrigHiddenKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_setClipsToBoundsByUs(UIView *view, BOOL clips) {
    if (!view) return;
    NSNumber *saved = objc_getAssociatedObject(view, &kWCLOrigClipsToBoundsKey);
    if (!saved) {
        objc_setAssociatedObject(view, &kWCLOrigClipsToBoundsKey, @(view.clipsToBounds), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    view.clipsToBounds = clips;
}

static void wcl_restoreClipsToBoundsByUs(UIView *view) {
    if (!view) return;
    NSNumber *saved = objc_getAssociatedObject(view, &kWCLOrigClipsToBoundsKey);
    if (saved) {
        view.clipsToBounds = saved.boolValue;
        objc_setAssociatedObject(view, &kWCLOrigClipsToBoundsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_setOpaqueByUs(UIView *view, BOOL opaque) {
    if (!view) return;
    if (!objc_getAssociatedObject(view, &kWCLOrigOpaqueKey)) {
        objc_setAssociatedObject(view, &kWCLOrigOpaqueKey, @(view.opaque), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    view.opaque = opaque;
}

static void wcl_restoreOpaqueByUs(UIView *view) {
    if (!view) return;
    NSNumber *saved = objc_getAssociatedObject(view, &kWCLOrigOpaqueKey);
    if (saved) {
        view.opaque = saved.boolValue;
        objc_setAssociatedObject(view, &kWCLOrigOpaqueKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_setExtendedLayoutByUs(UIViewController *vc) {
    if (!vc) return;
    if (!objc_getAssociatedObject(vc, &kWCLOrigVCEdgesForExtendedLayoutKey)) {
        objc_setAssociatedObject(vc, &kWCLOrigVCEdgesForExtendedLayoutKey, @(vc.edgesForExtendedLayout), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(vc, &kWCLOrigVCExtendedLayoutOpaqueBarsKey, @(vc.extendedLayoutIncludesOpaqueBars), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    vc.edgesForExtendedLayout = UIRectEdgeAll;
    vc.extendedLayoutIncludesOpaqueBars = YES;
}

static void wcl_restoreExtendedLayoutByUs(UIViewController *vc) {
    if (!vc) return;
    NSNumber *edges = objc_getAssociatedObject(vc, &kWCLOrigVCEdgesForExtendedLayoutKey);
    NSNumber *opaqueBars = objc_getAssociatedObject(vc, &kWCLOrigVCExtendedLayoutOpaqueBarsKey);
    if (edges) vc.edgesForExtendedLayout = (UIRectEdge)edges.unsignedIntegerValue;
    if (opaqueBars) vc.extendedLayoutIncludesOpaqueBars = opaqueBars.boolValue;
    objc_setAssociatedObject(vc, &kWCLOrigVCEdgesForExtendedLayoutKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(vc, &kWCLOrigVCExtendedLayoutOpaqueBarsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_setVisualEffectByUs(UIVisualEffectView *view, BOOL clear) {
    if (!view) return;
    BOOL modified = [objc_getAssociatedObject(view, &kWCLVisualEffectModifiedKey) boolValue];
    if (clear) {
        if (!modified) {
            id original = view.effect ?: (id)[NSNull null];
            objc_setAssociatedObject(view, &kWCLOrigEffectKey, original, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(view, &kWCLVisualEffectModifiedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        view.effect = nil;
    } else if (modified) {
        id original = objc_getAssociatedObject(view, &kWCLOrigEffectKey);
        view.effect = (original == (id)[NSNull null]) ? nil : (UIVisualEffect *)original;
        objc_setAssociatedObject(view, &kWCLOrigEffectKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &kWCLVisualEffectModifiedKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_setLayerVisualsForBubble(UIView *view, BOOL clear) {
    if (!view) return;
    CALayer *layer = view.layer;
    if (clear) {
        if (!objc_getAssociatedObject(layer, &kWCLOrigLayerContentsKey)) {
            id contents = layer.contents ?: (id)[NSNull null];
            objc_setAssociatedObject(layer, &kWCLOrigLayerContentsKey, contents, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(layer, &kWCLOrigLayerBorderWidthKey, @(layer.borderWidth), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            id borderColor = layer.borderColor ? (id)[UIColor colorWithCGColor:layer.borderColor] : (id)[NSNull null];
            objc_setAssociatedObject(layer, &kWCLOrigLayerBorderColorKey, borderColor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(layer, &kWCLOrigLayerShadowOpacityKey, @(layer.shadowOpacity), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        layer.contents = nil;
        layer.borderWidth = 0.0;
        layer.shadowOpacity = 0.0;
    } else {
        id contents = objc_getAssociatedObject(layer, &kWCLOrigLayerContentsKey);
        if (contents) layer.contents = (contents == (id)[NSNull null]) ? nil : contents;
        NSNumber *borderWidth = objc_getAssociatedObject(layer, &kWCLOrigLayerBorderWidthKey);
        if (borderWidth) layer.borderWidth = borderWidth.doubleValue;
        id borderColor = objc_getAssociatedObject(layer, &kWCLOrigLayerBorderColorKey);
        if (borderColor) layer.borderColor = (borderColor == (id)[NSNull null]) ? nil : [(UIColor *)borderColor CGColor];
        NSNumber *shadowOpacity = objc_getAssociatedObject(layer, &kWCLOrigLayerShadowOpacityKey);
        if (shadowOpacity) layer.shadowOpacity = shadowOpacity.floatValue;
        objc_setAssociatedObject(layer, &kWCLOrigLayerContentsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(layer, &kWCLOrigLayerBorderWidthKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(layer, &kWCLOrigLayerBorderColorKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(layer, &kWCLOrigLayerShadowOpacityKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_setBgClearedByUs(UIView *v, BOOL clear) {
    if (!v) return;
    id saved = objc_getAssociatedObject(v, &kWCLOrigBgColorKey);
    if (clear) {
        if (![v.backgroundColor isEqual:[UIColor clearColor]]) {
            if (!saved) {
                id original = v.backgroundColor ?: (id)[NSNull null];
                objc_setAssociatedObject(v, &kWCLOrigBgColorKey, original, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            v.backgroundColor = [UIColor clearColor];
        }
    } else if (saved) {
        v.backgroundColor = (saved == (id)[NSNull null]) ? nil : (UIColor *)saved;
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
                if (!objc_getAssociatedObject(layer, &kWCLHiddenLayerKey)) {
                    objc_setAssociatedObject(layer, &kWCLHiddenLayerKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                    objc_setAssociatedObject(layer, &kWCLOrigLayerHiddenKey, @(layer.hidden), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
                layer.hidden = YES;
            } else if ([objc_getAssociatedObject(layer, &kWCLHiddenLayerKey) boolValue]) {
                NSNumber *origHidden = objc_getAssociatedObject(layer, &kWCLOrigLayerHiddenKey);
                layer.hidden = origHidden ? origHidden.boolValue : NO;
                objc_setAssociatedObject(layer, &kWCLHiddenLayerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                objc_setAssociatedObject(layer, &kWCLOrigLayerHiddenKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
    }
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

#pragma mark - Cached Safe Mesh Refraction Builder (边缘加密 20×14 弯月透镜网格 · 对齐 2.0.1)

typedef struct {
    float m[20];
} WCLColorMatrix;

static id wcl_buildMeshWithInvocation(const WCLMeshVertex *verts, size_t vCount, const WCLMeshFace *faces, size_t fCount) {
    Class meshCls = NSClassFromString(@"CAMeshTransform");
    if (!meshCls) return nil;

    id result = nil;
    SEL factorySel = NSSelectorFromString(@"meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:");
    if ([meshCls respondsToSelector:factorySel]) {
        @try {
            NSMethodSignature *sig = [meshCls methodSignatureForSelector:factorySel];
            if (sig && sig.numberOfArguments == 7) {
                NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                [inv setTarget:meshCls];
                [inv setSelector:factorySel];
                size_t vc = vCount;
                const void *vp = verts;
                size_t fc = fCount;
                const void *fp = faces;
                NSString *norm = @"none";
                [inv setArgument:&vc atIndex:2];
                [inv setArgument:&vp atIndex:3];
                [inv setArgument:&fc atIndex:4];
                [inv setArgument:&fp atIndex:5];
                [inv setArgument:&norm atIndex:6];
                [inv invoke];
                __unsafe_unretained id rawResult = nil;
                [inv getReturnValue:&rawResult];
                result = rawResult;
            }
        } @catch (NSException *e) {}
    }

    if (!result) {
        SEL initSel = NSSelectorFromString(@"initWithVertexCount:vertices:faceCount:faces:depthNormalization:");
        if ([meshCls instancesRespondToSelector:initSel]) {
            @try {
                id obj = [meshCls alloc];
                NSMethodSignature *sig = [obj methodSignatureForSelector:initSel];
                if (sig && sig.numberOfArguments == 7) {
                    NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                    [inv setTarget:obj];
                    [inv setSelector:initSel];
                    size_t vc = vCount;
                    const void *vp = verts;
                    size_t fc = fCount;
                    const void *fp = faces;
                    NSString *norm = @"none";
                    [inv setArgument:&vc atIndex:2];
                    [inv setArgument:&vp atIndex:3];
                    [inv setArgument:&fc atIndex:4];
                    [inv setArgument:&fp atIndex:5];
                    [inv setArgument:&norm atIndex:6];
                    [inv invoke];
                    __unsafe_unretained id rawResult = nil;
                    [inv getReturnValue:&rawResult];
                    result = rawResult;
                }
            } @catch (NSException *e) {}
        }
    }

    // 显式设为 0，避免 CoreAnimation 自动细分跳过 CABackdropLayer 网格折射
    if (result) {
        @try { [result setValue:@0 forKey:@"subdivisionSteps"]; } @catch (NSException *e) {}
    }
    return result;
}

static id wcl_cachedRefractionMeshForSize(CGFloat strength, CGSize size, CGFloat cornerRadius) {
    if (strength <= 0.01 || size.width < 12.0 || size.height < 12.0) return nil;
    NSInteger sBucket = (NSInteger)lround(MAX(0.0, MIN(1.0, strength)) * 20.0);
    if (sBucket <= 0) return nil;

    CGFloat aspect = MAX(0.35, MIN(10.0, size.width / MAX(size.height, 1.0)));
    NSInteger aBucket = (NSInteger)lround(aspect * 4.0);
    CGFloat rRatio = MAX(0.10, MIN(0.50, cornerRadius / MAX(MIN(size.width, size.height), 1.0)));
    NSInteger rBucket = (NSInteger)lround(rRatio * 10.0);
    NSNumber *cacheKey = @((sBucket << 16) | (aBucket << 8) | rBucket);

    static NSMutableDictionary<NSNumber *, id> *cache = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ cache = [NSMutableDictionary dictionary]; });

    id existing = nil;
    @synchronized (cache) { existing = cache[cacheKey]; }
    if (existing) return existing;

    // 边缘高密度非均匀采样：四周圆角玻璃棱边各布置 5 圈密集控制点，弯折顺滑清晰
    static const CGFloat kU[21] = {
        0.000, 0.014, 0.032, 0.058, 0.092, 0.135, 0.195, 0.275, 0.375, 0.440,
        0.500,
        0.560, 0.625, 0.725, 0.805, 0.865, 0.908, 0.942, 0.968, 0.986, 1.000
    };
    static const CGFloat kV[15] = {
        0.000, 0.018, 0.045, 0.082, 0.132, 0.205, 0.335,
        0.500,
        0.665, 0.795, 0.868, 0.918, 0.955, 0.982, 1.000
    };
    const int cols = 20;
    const int rows = 14;
    const size_t vCount = (size_t)((cols + 1) * (rows + 1));
    const size_t fCount = (size_t)(cols * rows);

    WCLMeshVertex *verts = (WCLMeshVertex *)calloc(vCount, sizeof(WCLMeshVertex));
    WCLMeshFace *faces = (WCLMeshFace *)calloc(fCount, sizeof(WCLMeshFace));
    if (!verts || !faces) {
        if (verts) free(verts);
        if (faces) free(faces);
        return nil;
    }

    CGFloat qStrength = (CGFloat)sBucket / 20.0;
    CGFloat H = 100.0;
    CGFloat W = H * ((CGFloat)aBucket / 4.0);
    CGFloat R = MIN(W, H) * ((CGFloat)rBucket / 10.0);
    CGFloat hx = W * 0.5;
    CGFloat hy = H * 0.5;
    CGFloat bx = MAX(0.0, hx - R);
    CGFloat by = MAX(0.0, hy - R);
    CGFloat bevel = MIN(MIN(hx, hy) * 0.58, MAX(18.0, R * 0.95));
    CGFloat maxShiftPx = 28.0 * qStrength;
    CGFloat centerMag = 0.04 * qStrength;

    size_t vi = 0;
    for (int y = 0; y <= rows; y++) {
        for (int x = 0; x <= cols; x++) {
            CGFloat u = kU[x];
            CGFloat v = kV[y];

            CGFloat px = (u - 0.5) * W;
            CGFloat py = (v - 0.5) * H;
            CGFloat qx = fabs(px) - bx;
            CGFloat qy = fabs(py) - by;

            CGFloat nx = 0.0, ny = 0.0, distToEdge = 0.0;
            if (qx > 0.0 && qy > 0.0) {
                CGFloat len = hypot(qx, qy);
                distToEdge = MAX(0.0, R - len);
                if (len > 0.001) {
                    nx = copysign(qx / len, px);
                    ny = copysign(qy / len, py);
                }
            } else {
                CGFloat dxEdge = hx - fabs(px);
                CGFloat dyEdge = hy - fabs(py);
                if (dxEdge < dyEdge) {
                    distToEdge = MAX(0.0, dxEdge);
                    nx = (px >= 0.0) ? 1.0 : -1.0;
                } else {
                    distToEdge = MAX(0.0, dyEdge);
                    ny = (py >= 0.0) ? 1.0 : -1.0;
                }
            }

            // 中心微凸放大 + 四周圆角弯月透镜边缘折射
            CGFloat su = 0.5 + (u - 0.5) * (1.0 - centerMag);
            CGFloat sv = 0.5 + (v - 0.5) * (1.0 - centerMag);

            if (distToEdge < bevel) {
                CGFloat t = 1.0 - (distToEdge / MAX(bevel, 1.0));
                CGFloat curve = pow(t, 1.45);
                CGFloat shift = curve * maxShiftPx;
                su -= (nx * shift) / MAX(W, 1.0);
                sv -= (ny * shift) / MAX(H, 1.0);
            }

            verts[vi].from = CGPointMake(MAX(0.003, MIN(0.997, su)), MAX(0.003, MIN(0.997, sv)));
            verts[vi].to.x = u;
            verts[vi].to.y = v;
            verts[vi].to.z = 0.0;
            vi++;
        }
    }

    size_t fi = 0;
    for (int y = 0; y < rows; y++) {
        for (int x = 0; x < cols; x++) {
            unsigned int tl = (unsigned int)(y * (cols + 1) + x);
            unsigned int tr = tl + 1;
            unsigned int bl = (unsigned int)((y + 1) * (cols + 1) + x);
            unsigned int br = bl + 1;
            faces[fi].indices[0] = tl;
            faces[fi].indices[1] = tr;
            faces[fi].indices[2] = br;
            faces[fi].indices[3] = bl;
            faces[fi].w[0] = 0.0f;
            faces[fi].w[1] = 0.0f;
            faces[fi].w[2] = 0.0f;
            faces[fi].w[3] = 0.0f;
            fi++;
        }
    }

    id mesh = wcl_buildMeshWithInvocation(verts, vCount, faces, fCount);
    free(verts);
    free(faces);

    if (mesh) {
        @synchronized (cache) {
            id raced = cache[cacheKey];
            if (raced) return raced;
            if (cache.count > 64) [cache removeAllObjects];
            cache[cacheKey] = mesh;
        }
    }
    return mesh;
}

#pragma mark - View A: WCDFrostedBarView (严格对齐 WeChatStyle-1.6.4 WCDFauxGlassView)

@interface WCDFrostedBarView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) CAShapeLayer *borderLayer;
@property (nonatomic, assign) CGFloat glassCornerRadius;
@property (nonatomic, assign) CGFloat appliedCornerRadius;
@property (nonatomic, assign) CGRect appliedBounds;
@property (nonatomic, assign) CGFloat appliedFrostAlpha;
- (void)updateFrostAppearance;
@end

@implementation WCDFrostedBarView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;
        _glassCornerRadius = 28.0;
        _appliedCornerRadius = -1.0;
        _appliedBounds = CGRectNull;
        _appliedFrostAlpha = -1.0;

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
        CGFloat scale = MAX([UIScreen mainScreen].scale, 2.0);
        _borderLayer.lineWidth = 1.0 / scale;
        [_blurView.contentView.layer addSublayer:_borderLayer];

        [self updateFrostAppearance];
    }
    return self;
}

- (void)updateFrostAppearance {
    BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    CGFloat userAlpha = MAX(0.0, MIN(1.0, gPrefs.tabBgAlpha));
    // 对齐 WeChatStyle-1.6.4 WCDFauxGlassView 原生配色:
    // 深色 white=0.18 alpha=0.34, 浅色 white=1.00 alpha=0.46; 并随滑块缩放
    CGFloat alphaScale = (userAlpha / 0.24);
    CGFloat tintAlpha = dark ? MIN(0.85, 0.34 * alphaScale) : MIN(0.90, 0.46 * alphaScale);
    self.tintOverlay.backgroundColor = dark
        ? [UIColor colorWithWhite:0.18 alpha:tintAlpha]
        : [UIColor colorWithWhite:1.0 alpha:tintAlpha];

    for (UIView *sub in self.blurView.subviews) {
        if (sub == self.blurView.contentView) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"VisualEffectSubview"]) {
            sub.alpha = (userAlpha < 0.05) ? MAX(0.02, userAlpha * 2.0) : 1.0;
        }
    }

    // 严格对齐 WeChatStyle-1.6.4 描边与阴影参数:
    // border: 深色 white 1.0 alpha 0.20 / 浅色 white 1.0 alpha 0.82
    // shadow: 深色 opacity 0.28 / 浅色 opacity 0.08, radius 7.0, offset (0, 2.0)
    self.borderLayer.strokeColor = dark
        ? [UIColor colorWithWhite:1.0 alpha:0.20].CGColor
        : [UIColor colorWithWhite:1.0 alpha:0.82].CGColor;
    self.layer.shadowColor = [UIColor blackColor].CGColor;
    self.layer.shadowOpacity = dark ? 0.28f : 0.08f;
    self.layer.shadowOffset = CGSizeMake(0.0, 2.0);
    self.layer.shadowRadius = 7.0;

    self.appliedFrostAlpha = userAlpha;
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

    CGFloat targetAlpha = MAX(0.0, MIN(1.0, gPrefs.tabBgAlpha));
    if (fabs(targetAlpha - self.appliedFrostAlpha) > 0.005) {
        [self updateFrostAppearance];
    }
    if (CGRectEqualToRect(self.bounds, self.appliedBounds) &&
        fabs(self.glassCornerRadius - self.appliedCornerRadius) <= 0.1) {
        return;
    }

    self.appliedBounds = self.bounds;
    self.appliedCornerRadius = self.glassCornerRadius;

    CGFloat r = MIN(self.glassCornerRadius, MIN(self.bounds.size.width, self.bounds.size.height) * 0.5);
    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = r;
    self.tintOverlay.frame = self.blurView.bounds;
    self.borderLayer.frame = self.blurView.bounds;

    CGRect borderRect = CGRectInset(self.blurView.bounds, 0.25, 0.25);
    if (!CGRectIsEmpty(borderRect)) {
        self.borderLayer.path = [UIBezierPath bezierPathWithRoundedRect:borderRect cornerRadius:r].CGPath;
    }

    self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:r].CGPath;
}

@end

#pragma mark - View B: WCLLiquidCapsuleView (严格对齐 2.0.1 CABackdropLayer + 真实弯月折射)

static id wcl_createCAFilter(NSString *name) {
    Class cls = NSClassFromString(@"CAFilter");
    if (!cls || name.length == 0) return nil;
    SEL selType = NSSelectorFromString(@"filterWithType:");
    if ([cls respondsToSelector:selType]) {
        return ((id (*)(id, SEL, id))objc_msgSend)(cls, selType, name);
    }
    SEL selName = NSSelectorFromString(@"filterWithName:");
    if ([cls respondsToSelector:selName]) {
        return ((id (*)(id, SEL, id))objc_msgSend)(cls, selName, name);
    }
    return nil;
}

static id wcl_buildSaturationColorMatrixFilter(float sat) {
    id f = wcl_createCAFilter(@"colorMatrix");
    if (!f) return nil;
    float s = sat;
    float inv = 1.0f - s;
    float R = 0.2126f * inv;
    float G = 0.7152f * inv;
    float B = 0.0722f * inv;
    WCLColorMatrix cm = {{
        R + s, G,     B,     0.0f, 0.0f,
        R,     G + s, B,     0.0f, 0.0f,
        R,     G,     B + s, 0.0f, 0.0f,
        0.0f,  0.0f,  0.0f,  1.0f, 0.0f
    }};
    @try {
        NSValue *val = [NSValue valueWithBytes:&cm objCType:"{CAColorMatrix=ffffffffffffffffffff}"];
        [f setValue:val forKey:@"inputColorMatrix"];
        return f;
    } @catch (NSException *e) {
        return nil;
    }
}

@interface WCLLiquidCapsuleView : UIView
@property (nonatomic, strong) CALayer *clipLayer;
@property (nonatomic, strong) CALayer *backdropLayer;
@property (nonatomic, strong) UIVisualEffectView *fallbackBlurView;
@property (nonatomic, strong) CALayer *tintOverlayLayer;
@property (nonatomic, strong) CAGradientLayer *topGlossLayer;
@property (nonatomic, strong) CAGradientLayer *bottomCausticLayer;
@property (nonatomic, strong) CAGradientLayer *outerRefractionGradient;
@property (nonatomic, strong) CAShapeLayer *outerRefractionMask;

@property (nonatomic, assign) BOOL capsuleMode;
@property (nonatomic, assign) CGFloat maxCornerRadius;
@property (nonatomic, assign) CGFloat refractionNorm;
@property (nonatomic, assign) CGFloat blurRadius;
@property (nonatomic, assign) BOOL transparentMode;
@property (nonatomic, assign) BOOL meshEnabled;
@property (nonatomic, assign) BOOL enableShadow;
@property (nonatomic, strong) UIColor *glassTintColor;

@property (nonatomic, assign) CGRect appliedBounds;
@property (nonatomic, assign) CGFloat appliedRadius;
@property (nonatomic, assign) CGFloat appliedRefract;
@property (nonatomic, assign) CGFloat appliedBlur;
@property (nonatomic, assign) BOOL appliedTransMode;
@property (nonatomic, assign) CGFloat appliedMeshStrength;
@property (nonatomic, assign) CGSize appliedMeshSize;
@property (nonatomic, assign) BOOL appliedMeshState;
@property (nonatomic, assign) BOOL appliedShadow;
@property (nonatomic, assign) BOOL filtersPrepared;

- (void)syncWithGlobalParams:(UIColor *)tintColor;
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
        _refractionNorm = 0.60;
        _blurRadius = 2.0;
        _transparentMode = YES;
        _meshEnabled = NO;
        _enableShadow = YES;

        _appliedBounds = CGRectNull;
        _appliedRadius = -1.0;
        _appliedRefract = -1.0;
        _appliedBlur = -1.0;
        _appliedTransMode = YES;
        _appliedMeshStrength = -1.0;
        _appliedMeshSize = CGSizeZero;
        _appliedMeshState = NO;
        _appliedShadow = NO;
        _filtersPrepared = NO;

        _clipLayer = [CALayer layer];
        _clipLayer.masksToBounds = YES;
        _clipLayer.cornerCurve = kCACornerCurveContinuous;
        [self.layer addSublayer:_clipLayer];

        // 严格对齐 2.0.1 CCLiquidGlassView：绝不设 windowServerAware，保留完整 App 本地实时采样与 mesh 折射
        Class backdropCls = NSClassFromString(@"CABackdropLayer");
        if (backdropCls) {
            @try {
                CALayer *bd = [[backdropCls alloc] init];
                if ([bd isKindOfClass:[CALayer class]]) {
                    bd.masksToBounds = YES;
                    bd.cornerCurve = kCACornerCurveContinuous;
                    bd.allowsEdgeAntialiasing = YES;
                    bd.rasterizationScale = 1.0;
                    @try { [bd setValue:@(1.0) forKey:@"scale"]; } @catch (NSException *e) {}
                    _backdropLayer = bd;
                    [_clipLayer addSublayer:_backdropLayer];
                }
            } @catch (NSException *e) {
                _backdropLayer = nil;
            }
        }

        if (!_backdropLayer) {
            UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
            _fallbackBlurView = [[UIVisualEffectView alloc] initWithEffect:blur];
            _fallbackBlurView.clipsToBounds = YES;
            _fallbackBlurView.layer.cornerCurve = kCACornerCurveContinuous;
            [self addSubview:_fallbackBlurView];
            [_clipLayer removeFromSuperlayer];
            [_fallbackBlurView.contentView.layer addSublayer:_clipLayer];
        }

        _tintOverlayLayer = [CALayer layer];
        [_clipLayer addSublayer:_tintOverlayLayer];

        _topGlossLayer = [CAGradientLayer layer];
        _topGlossLayer.locations = @[@0.0, @0.42, @1.0];
        _topGlossLayer.startPoint = CGPointMake(0.5, 0.0);
        _topGlossLayer.endPoint = CGPointMake(0.5, 0.46);
        [_clipLayer addSublayer:_topGlossLayer];

        _bottomCausticLayer = [CAGradientLayer layer];
        _bottomCausticLayer.locations = @[@0.0, @0.65, @1.0];
        _bottomCausticLayer.startPoint = CGPointMake(0.5, 0.54);
        _bottomCausticLayer.endPoint = CGPointMake(0.5, 1.0);
        [_clipLayer addSublayer:_bottomCausticLayer];

        _outerRefractionGradient = [CAGradientLayer layer];
        _outerRefractionGradient.locations = @[@0.0, @0.22, @0.78, @1.0];
        _outerRefractionGradient.startPoint = CGPointMake(0.0, 0.0);
        _outerRefractionGradient.endPoint = CGPointMake(1.0, 1.0);
        _outerRefractionMask = [CAShapeLayer layer];
        _outerRefractionMask.fillColor = [UIColor clearColor].CGColor;
        _outerRefractionMask.strokeColor = [UIColor whiteColor].CGColor;
        _outerRefractionMask.lineWidth = 0.5;
        _outerRefractionGradient.mask = _outerRefractionMask;
        [_clipLayer addSublayer:_outerRefractionGradient];

        [self refreshOpticalLayers];
    }
    return self;
}

- (void)setGlassTintColor:(UIColor *)glassTintColor {
    _glassTintColor = glassTintColor;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    UIColor *resolved = glassTintColor ? [glassTintColor resolvedColorWithTraitCollection:self.traitCollection] : [UIColor clearColor];
    self.tintOverlayLayer.backgroundColor = resolved.CGColor;
    [CATransaction commit];
}

- (void)syncWithGlobalParams:(UIColor *)tintColor {
    BOOL chatGlass = (self.tag == kWCLBubbleGlassTag || self.tag == kWCLInputGlassTag || self.tag == kWCLChatBtnTag);
    CGFloat norm = wcl_normalizedRefraction();
    self.refractionNorm = chatGlass ? MAX(0.60, norm) : norm;
    self.blurRadius = MAX(0.0, gPrefs.blurRadius);
    self.transparentMode = gPrefs.transparentMode;
    self.meshEnabled = (gPrefs.meshEnabled || chatGlass);
    self.glassTintColor = tintColor;
    if (fabs(self.refractionNorm - self.appliedRefract) > 0.005) {
        [self refreshOpticalLayers];
    }
    [self applyBackdropEffectsIfNeeded];
}

- (void)refreshOpticalLayers {
    CGFloat r = MAX(0.0, MIN(1.0, self.refractionNorm));
    BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    CGFloat scale = MAX([UIScreen mainScreen].scale, 1.0);

    CGFloat topAlpha  = (dark ? 0.08 : 0.14) * r;
    CGFloat botAlpha  = (dark ? 0.04 : 0.06) * r;
    CGFloat rimBright = (dark ? 0.24 : 0.36) * r;
    CGFloat rimSec    = (dark ? 0.12 : 0.18) * r;
    CGFloat rimMid    = (dark ? 0.02 : 0.04) * r;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.topGlossLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha * 0.22].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];
    self.bottomCausticLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:botAlpha * 0.4].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:botAlpha].CGColor
    ];
    self.outerRefractionGradient.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:rimBright].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:rimMid].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:rimSec].CGColor
    ];
    self.outerRefractionMask.lineWidth = MAX(0.5, 1.2 / scale);
    [CATransaction commit];
    self.appliedRefract = r;
}

- (CGFloat)wcl_currentRadius {
    CGFloat halfH = self.bounds.size.height * 0.5;
    CGFloat radius = self.capsuleMode ? MIN(halfH, self.maxCornerRadius) : self.maxCornerRadius;
    return MAX(0.0, MIN(radius, MIN(halfH, self.bounds.size.width * 0.5)));
}

- (void)applyBackdropEffectsIfNeeded {
    BOOL wantMesh = self.meshEnabled && !CGRectIsEmpty(self.bounds) && (self.refractionNorm > 0.01);
    CGFloat desiredBlur = MAX(0.0, MIN(25.0, self.blurRadius));
    BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    CGFloat radius = [self wcl_currentRadius];
    BOOL sizeChanged = (fabs(self.bounds.size.width - self.appliedMeshSize.width) > 6.0 ||
                        fabs(self.bounds.size.height - self.appliedMeshSize.height) > 6.0);

    if (self.backdropLayer) {
        if (!self.filtersPrepared || fabs(self.appliedBlur - desiredBlur) > 0.08 || self.transparentMode != self.appliedTransMode) {
            NSMutableArray *filters = [NSMutableArray array];
            id blurFilter = wcl_createCAFilter(@"gaussianBlur");
            if (blurFilter) {
                @try {
                    CGFloat effectiveBlur = self.transparentMode ? desiredBlur : MAX(desiredBlur, 6.0);
                    [blurFilter setValue:@(effectiveBlur) forKey:@"inputRadius"];
                    [blurFilter setValue:@YES forKey:@"inputNormalizeEdges"];
                    [filters addObject:blurFilter];
                } @catch (NSException *e) {}
            }
            id cmFilter = wcl_buildSaturationColorMatrixFilter(dark ? 1.30f : 1.50f);
            if (cmFilter) {
                [filters addObject:cmFilter];
            }
            @try {
                [self.backdropLayer setValue:filters forKey:@"filters"];
                [self.backdropLayer setValue:@(self.transparentMode ? 1.0 : 0.4) forKey:@"scale"];
                self.backdropLayer.rasterizationScale = 1.0;
                self.filtersPrepared = YES;
            } @catch (NSException *e) {}
        }

        if (wantMesh) {
            if (!self.appliedMeshState || sizeChanged || fabs(self.appliedMeshStrength - self.refractionNorm) > 0.04) {
                id mesh = wcl_cachedRefractionMeshForSize(self.refractionNorm, self.bounds.size, radius);
                if (mesh) {
                    @try {
                        [self.backdropLayer setValue:mesh forKey:@"meshTransform"];
                        self.appliedMeshState = YES;
                        self.appliedMeshStrength = self.refractionNorm;
                        self.appliedMeshSize = self.bounds.size;
                    } @catch (NSException *e) {}
                }
            }
        } else if (self.appliedMeshState) {
            @try {
                [self.backdropLayer setValue:nil forKey:@"meshTransform"];
            } @catch (NSException *e) {}
            self.appliedMeshState = NO;
            self.appliedMeshStrength = -1.0;
            self.appliedMeshSize = CGSizeZero;
        }
    } else if (self.fallbackBlurView) {
        CGFloat veilAlpha = self.transparentMode ? 0.05 : 0.30;
        for (UIView *sub in self.fallbackBlurView.subviews) {
            if (sub == self.fallbackBlurView.contentView) continue;
            NSString *clsName = NSStringFromClass([sub class]);
            if ([clsName containsString:@"VisualEffectSubview"]) {
                if (fabs(sub.alpha - veilAlpha) > 0.01) sub.alpha = veilAlpha;
            }
            if ([clsName containsString:@"BackdropView"]) {
                if (wantMesh) {
                    if (!self.appliedMeshState || sizeChanged || fabs(self.appliedMeshStrength - self.refractionNorm) > 0.04) {
                        id mesh = wcl_cachedRefractionMeshForSize(self.refractionNorm, self.bounds.size, radius);
                        if (mesh) {
                            @try {
                                [sub.layer setValue:mesh forKey:@"meshTransform"];
                                self.appliedMeshState = YES;
                                self.appliedMeshStrength = self.refractionNorm;
                                self.appliedMeshSize = self.bounds.size;
                            } @catch (NSException *e) {}
                        }
                    }
                } else if (self.appliedMeshState) {
                    @try { [sub.layer setValue:nil forKey:@"meshTransform"]; } @catch (NSException *e) {}
                    self.appliedMeshState = NO;
                    self.appliedMeshStrength = -1.0;
                    self.appliedMeshSize = CGSizeZero;
                }
            }
        }
    }

    self.appliedBlur = desiredBlur;
    self.appliedTransMode = self.transparentMode;
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        self.filtersPrepared = NO;
        [self setGlassTintColor:self.glassTintColor];
        [self refreshOpticalLayers];
        [self applyBackdropEffectsIfNeeded];
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGRectIsEmpty(self.bounds)) return;

    if (fabs(self.refractionNorm - self.appliedRefract) > 0.005) {
        [self refreshOpticalLayers];
    }

    CGFloat radius = [self wcl_currentRadius];
    BOOL geoChanged = (!CGRectEqualToRect(self.bounds, self.appliedBounds) ||
                       fabs(radius - self.appliedRadius) > 0.1 ||
                       self.enableShadow != self.appliedShadow);

    if (geoChanged) {
        self.appliedBounds = self.bounds;
        self.appliedRadius = radius;
        self.appliedShadow = self.enableShadow;

        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        if (self.fallbackBlurView) {
            self.fallbackBlurView.frame = self.bounds;
            self.fallbackBlurView.layer.cornerRadius = radius;
        }
        self.clipLayer.frame = self.bounds;
        self.clipLayer.cornerRadius = radius;
        if (self.backdropLayer) {
            self.backdropLayer.frame = self.clipLayer.bounds;
            self.backdropLayer.cornerRadius = radius;
        }
        self.tintOverlayLayer.frame = self.clipLayer.bounds;
        self.topGlossLayer.frame = self.clipLayer.bounds;
        self.bottomCausticLayer.frame = self.clipLayer.bounds;
        self.outerRefractionGradient.frame = self.clipLayer.bounds;
        self.outerRefractionMask.frame = self.clipLayer.bounds;

        CGFloat outerInset = self.outerRefractionMask.lineWidth * 0.5;
        CGRect outerRect = CGRectInset(self.clipLayer.bounds, outerInset, outerInset);
        if (!CGRectIsEmpty(outerRect)) {
            self.outerRefractionMask.path = [UIBezierPath bezierPathWithRoundedRect:outerRect cornerRadius:radius].CGPath;
        }

        if (self.enableShadow && radius > 0.0) {
            self.layer.shadowColor = [UIColor blackColor].CGColor;
            self.layer.shadowOpacity = 0.07;
            self.layer.shadowOffset = CGSizeMake(0, 3);
            self.layer.shadowRadius = 7;
            self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius].CGPath;
        } else {
            self.layer.shadowOpacity = 0.0;
            self.layer.shadowPath = nil;
        }
        [CATransaction commit];
    }

    if (geoChanged || !self.filtersPrepared || fabs(self.blurRadius - self.appliedBlur) > 0.08 ||
        self.transparentMode != self.appliedTransMode || self.meshEnabled != self.appliedMeshState) {
        [self applyBackdropEffectsIfNeeded];
    }
}

@end

#pragma mark - View C: WCLNavTitlePillView (聊天顶栏居中头像昵称胶囊)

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
                : [UIColor colorWithWhite:0.08 alpha:1.0];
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
    }
    if (_showAvatar != showAvatar) {
        _showAvatar = showAvatar;
        changed = YES;
    }
    _avatarView.hidden = !(_showAvatar && _hasAvatarImage);
    [_pillGlass syncWithGlobalParams:wcl_dynamicPair(gGlassLightColor, gGlassDarkColor, wcl_chromeGlassAlpha())];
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
    CGFloat textW = MAX(28.0, MIN(textMaxW, ceil(textSz.width)));
    CGFloat w = avatarVisible ? (6.0 + 26.0 + 7.0 + textW + 14.0) : (18.0 + textW + 18.0);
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
        self.avatarView.frame = CGRectMake(5.0, (h - avSize) * 0.5, avSize, avSize);
        self.avatarView.layer.cornerRadius = avSize * 0.5;
        self.avatarView.hidden = NO;
        CGFloat lblX = CGRectGetMaxX(self.avatarView.frame) + 7.0;
        self.titleLabel.textAlignment = NSTextAlignmentLeft;
        self.titleLabel.frame = CGRectMake(lblX, 0, MAX(10.0, self.bounds.size.width - lblX - 13.0), h);
    } else {
        self.avatarView.hidden = YES;
        self.titleLabel.textAlignment = NSTextAlignmentCenter;
        self.titleLabel.frame = CGRectInset(self.bounds, 12.0, 0);
    }
}

@end

#pragma mark - Custom Settings Cells (还原 IMG_0595 / 0596 / 0597 排版)

@interface WCLSliderCell : UITableViewCell
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UISlider *slider;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, copy) NSString *valueFormat;
@property (nonatomic, copy) void (^onChange)(float val);
@end

@implementation WCLSliderCell

- (instancetype)initWithTitle:(NSString *)title min:(float)min max:(float)max value:(float)val format:(NSString *)fmt onChange:(void (^)(float))cb {
    self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        _valueFormat = [fmt copy] ?: @"%.2f";
        _onChange = [cb copy];

        _nameLabel = [[UILabel alloc] init];
        _nameLabel.font = [UIFont systemFontOfSize:16.0];
        _nameLabel.text = title;
        [self.contentView addSubview:_nameLabel];

        _slider = [[UISlider alloc] init];
        _slider.minimumValue = min;
        _slider.maximumValue = max;
        _slider.value = val;
        [_slider addTarget:self action:@selector(wcl_changed:) forControlEvents:UIControlEventValueChanged];
        [self.contentView addSubview:_slider];

        _valueLabel = [[UILabel alloc] init];
        _valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:15.0 weight:UIFontWeightRegular];
        _valueLabel.textAlignment = NSTextAlignmentRight;
        _valueLabel.text = [NSString stringWithFormat:_valueFormat, (double)val];
        [self.contentView addSubview:_valueLabel];
    }
    return self;
}

- (void)wcl_changed:(UISlider *)s {
    self.valueLabel.text = [NSString stringWithFormat:self.valueFormat, (double)s.value];
    if (self.onChange) self.onChange(s.value);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat h = self.contentView.bounds.size.height;
    CGFloat pad = 16.0;
    CGFloat valW = 54.0;
    CGFloat nameW = 92.0;

    self.nameLabel.frame = CGRectMake(pad, 0, nameW, h);
    self.valueLabel.frame = CGRectMake(w - pad - valW, 0, valW, h);
    CGFloat sliderX = pad + nameW + 6.0;
    CGFloat sliderW = MAX(60.0, w - pad - valW - 10.0 - sliderX);
    self.slider.frame = CGRectMake(sliderX, (h - 30.0) * 0.5, sliderW, 30.0);
}

@end

@interface WCLColorCell : UITableViewCell
@property (nonatomic, strong) UILabel *hexLabel;
@property (nonatomic, strong) UIView *dotView;
@end

@implementation WCLColorCell

- (instancetype)initWithTitle:(NSString *)title hex:(NSString *)hex {
    self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    if (self) {
        self.textLabel.text = title;
        self.textLabel.font = [UIFont systemFontOfSize:16.0];
        self.selectionStyle = UITableViewCellSelectionStyleDefault;

        UIView *acc = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 118, 30)];
        _hexLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 82, 30)];
        _hexLabel.font = [UIFont monospacedSystemFontOfSize:14.0 weight:UIFontWeightRegular];
        _hexLabel.textColor = [UIColor secondaryLabelColor];
        _hexLabel.textAlignment = NSTextAlignmentRight;
        _hexLabel.text = [hex uppercaseString];
        [acc addSubview:_hexLabel];

        _dotView = [[UIView alloc] initWithFrame:CGRectMake(90, 2, 26, 26)];
        _dotView.layer.cornerRadius = 13.0;
        _dotView.layer.borderWidth = 1.0 / MAX([UIScreen mainScreen].scale, 1.0);
        _dotView.layer.borderColor = [UIColor separatorColor].CGColor;
        _dotView.backgroundColor = wcl_colorFromHex(hex, [UIColor whiteColor]);
        [acc addSubview:_dotView];

        self.accessoryView = acc;
    }
    return self;
}

- (void)updateHex:(NSString *)hex {
    NSString *up = [hex uppercaseString];
    self.hexLabel.text = up;
    self.dotView.backgroundColor = wcl_colorFromHex(up, [UIColor whiteColor]);
}

@end

#pragma mark - Settings View Controllers (Base + 3 Pages)

@interface WCLSettingsBaseVC : UITableViewController <UIColorPickerViewControllerDelegate>
@property (nonatomic, copy) NSString *pickingColorKey;
@property (nonatomic, strong) NSIndexPath *pickingIndexPath;
- (UITableViewCell *)switchCellWithTitle:(NSString *)title on:(BOOL)on key:(NSString *)key;
- (void)openColorPickerForKey:(NSString *)key defaultHex:(NSString *)defHex atIndexPath:(NSIndexPath *)indexPath;
@end

@implementation WCLSettingsBaseVC

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (UITableViewCell *)switchCellWithTitle:(NSString *)title on:(BOOL)on key:(NSString *)key {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.textLabel.text = title;
    UISwitch *sw = [[UISwitch alloc] init];
    sw.on = on;
    objc_setAssociatedObject(sw, &kWCLSectionTagKey, key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    [sw addTarget:self action:@selector(wcl_baseSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = sw;
    return cell;
}

- (void)wcl_baseSwitchChanged:(UISwitch *)sw {
    NSString *key = objc_getAssociatedObject(sw, &kWCLSectionTagKey);
    if (key.length > 0) {
        [[NSUserDefaults standardUserDefaults] setBool:sw.isOn forKey:key];
        wcl_notifyChanged();
    }
}

- (void)openColorPickerForKey:(NSString *)key defaultHex:(NSString *)defHex atIndexPath:(NSIndexPath *)indexPath {
    self.pickingColorKey = key;
    self.pickingIndexPath = indexPath;
    NSString *curHex = wcl_udHex([NSUserDefaults standardUserDefaults], key, defHex);

    if (@available(iOS 14.0, *)) {
        UIColorPickerViewController *picker = [[UIColorPickerViewController alloc] init];
        picker.supportsAlpha = NO;
        picker.selectedColor = wcl_colorFromHex(curHex, [UIColor whiteColor]);
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
    } else {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"输入颜色 Hex" message:@"例如 #FFFFFF" preferredStyle:UIAlertControllerStyleAlert];
        [alert addTextFieldWithConfigurationHandler:^(UITextField * _Nonnull tf) { tf.text = curHex; }];
        [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
            NSString *val = alert.textFields.firstObject.text;
            if (val.length >= 6) {
                [[NSUserDefaults standardUserDefaults] setObject:val forKey:key];
                wcl_notifyChanged();
                [self.tableView reloadData];
            }
        }]];
        [self presentViewController:alert animated:YES completion:nil];
    }
}

- (void)wcl_applyPickedColor:(UIColor *)color notify:(BOOL)notify {
    if (!self.pickingColorKey || !color) return;
    NSString *hex = wcl_hexFromColor(color);
    [[NSUserDefaults standardUserDefaults] setObject:hex forKey:self.pickingColorKey];
    if (self.pickingIndexPath) {
        UITableViewCell *c = [self.tableView cellForRowAtIndexPath:self.pickingIndexPath];
        if ([c isKindOfClass:[WCLColorCell class]]) {
            [(WCLColorCell *)c updateHex:hex];
        }
    }
    if (notify) wcl_notifyChanged();
}

- (void)colorPickerViewControllerDidSelectColor:(UIColorPickerViewController *)viewController API_AVAILABLE(ios(14.0)) {
    [self wcl_applyPickedColor:viewController.selectedColor notify:NO];
}

- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)viewController API_AVAILABLE(ios(14.0)) {
    [self wcl_applyPickedColor:viewController.selectedColor notify:YES];
}

@end

// --- Sub-page 1: 聊天界面 (严格还原 IMG_0596) ---
@interface WCLChatSettingsViewController : WCLSettingsBaseVC
@end

@implementation WCLChatSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"聊天界面";
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 5; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"气泡";
    if (section == 1) return @"气泡背景颜色";
    if (section == 2) return @"气泡字体颜色";
    if (section == 3) return @"输入框";
    return @"上下文菜单";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 1;
    if (section == 1) return 5;
    if (section == 2) return 4;
    if (section == 3) return 2;
    return 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if (indexPath.section == 0) {
        return [self switchCellWithTitle:@"气泡开关" on:gPrefs.bubbleEnabled key:kWCLBubbleEnabledKey];
    }
    if (indexPath.section == 1) {
        if (indexPath.row == 0) return [[WCLColorCell alloc] initWithTitle:@"对方浅色背景" hex:wcl_udHex(ud, kWCLBubbleInLightBgKey, @"#FFFFFF")];
        if (indexPath.row == 1) return [[WCLColorCell alloc] initWithTitle:@"对方深色背景" hex:wcl_udHex(ud, kWCLBubbleInDarkBgKey, @"#292929")];
        if (indexPath.row == 2) return [[WCLColorCell alloc] initWithTitle:@"我方浅色背景" hex:wcl_udHex(ud, kWCLBubbleOutLightBgKey, @"#6ED173")];
        if (indexPath.row == 3) return [[WCLColorCell alloc] initWithTitle:@"我方深色背景" hex:wcl_udHex(ud, kWCLBubbleOutDarkBgKey, @"#2E8540")];
        return [[WCLSliderCell alloc] initWithTitle:@"背景透明度" min:0.0 max:1.0 value:(float)gPrefs.bubbleBgAlpha format:@"%.2f" onChange:^(float val) {
            [[NSUserDefaults standardUserDefaults] setDouble:val forKey:kWCLBubbleBgAlphaKey];
            wcl_notifyChanged();
        }];
    }
    if (indexPath.section == 2) {
        if (indexPath.row == 0) return [[WCLColorCell alloc] initWithTitle:@"对方浅色字体" hex:wcl_udHex(ud, kWCLBubbleInLightTextKey, @"#141414")];
        if (indexPath.row == 1) return [[WCLColorCell alloc] initWithTitle:@"对方深色字体" hex:wcl_udHex(ud, kWCLBubbleInDarkTextKey, @"#F2F2F2")];
        if (indexPath.row == 2) return [[WCLColorCell alloc] initWithTitle:@"我方浅色字体" hex:wcl_udHex(ud, kWCLBubbleOutLightTextKey, @"#141414")];
        return [[WCLColorCell alloc] initWithTitle:@"我方深色字体" hex:wcl_udHex(ud, kWCLBubbleOutDarkTextKey, @"#F2F2F2")];
    }
    if (indexPath.section == 3) {
        if (indexPath.row == 0) return [self switchCellWithTitle:@"背景隐藏" on:gPrefs.inputHideBg key:kWCLInputHideBgKey];
        return [self switchCellWithTitle:@"控件玻璃化" on:gPrefs.inputGlassify key:kWCLInputGlassifyKey];
    }
    return [self switchCellWithTitle:@"菜单玻璃化" on:gPrefs.menuGlassEnabled key:kWCLMenuGlassEnabledKey];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1) {
        if (indexPath.row == 0) [self openColorPickerForKey:kWCLBubbleInLightBgKey defaultHex:@"#FFFFFF" atIndexPath:indexPath];
        else if (indexPath.row == 1) [self openColorPickerForKey:kWCLBubbleInDarkBgKey defaultHex:@"#292929" atIndexPath:indexPath];
        else if (indexPath.row == 2) [self openColorPickerForKey:kWCLBubbleOutLightBgKey defaultHex:@"#6ED173" atIndexPath:indexPath];
        else if (indexPath.row == 3) [self openColorPickerForKey:kWCLBubbleOutDarkBgKey defaultHex:@"#2E8540" atIndexPath:indexPath];
    } else if (indexPath.section == 2) {
        if (indexPath.row == 0) [self openColorPickerForKey:kWCLBubbleInLightTextKey defaultHex:@"#141414" atIndexPath:indexPath];
        else if (indexPath.row == 1) [self openColorPickerForKey:kWCLBubbleInDarkTextKey defaultHex:@"#F2F2F2" atIndexPath:indexPath];
        else if (indexPath.row == 2) [self openColorPickerForKey:kWCLBubbleOutLightTextKey defaultHex:@"#141414" atIndexPath:indexPath];
        else if (indexPath.row == 3) [self openColorPickerForKey:kWCLBubbleOutDarkTextKey defaultHex:@"#F2F2F2" atIndexPath:indexPath];
    }
}

@end

// --- Sub-page 2: 其他设置 (严格还原 IMG_0597，取消 列表设置 与 底部导航栏) ---
@interface WCLOtherSettingsViewController : WCLSettingsBaseVC <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@end

@implementation WCLOtherSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"其他设置";
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"全局背景";
    if (section == 1) return @"顶栏";
    return @"渲染兼容";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 2) return @"「网格实时折射」默认关闭以防部分 iOS 16 设备闪退；进微信稳定后可手动开启配合「折射强度」滑块测试。";
    return nil;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 2;
    if (section == 1) return 4;
    return 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        if (indexPath.row == 0) return [self switchCellWithTitle:@"全局背景" on:gPrefs.globalBgEnabled key:kWCLGlobalBgEnabledKey];
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
        cell.textLabel.text = @"选择背景图片";
        cell.detailTextLabel.text = wcl_globalBgImage() ? @"已选择" : @"未选择";
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    if (indexPath.section == 1) {
        if (indexPath.row == 0) return [self switchCellWithTitle:@"顶栏背景隐藏" on:gPrefs.navHideBg key:kWCLNavHideBgKey];
        if (indexPath.row == 1) return [self switchCellWithTitle:@"顶栏渐变" on:gPrefs.navGradient key:kWCLNavGradientKey];
        if (indexPath.row == 2) return [self switchCellWithTitle:@"顶栏玻璃化" on:gPrefs.navGlassify key:kWCLNavGlassifyKey];
        return [self switchCellWithTitle:@"搜索框背景隐藏" on:gPrefs.searchHideBg key:kWCLSearchHideBgKey];
    }
    return [self switchCellWithTitle:@"网格实时折射（实验性）" on:gPrefs.meshEnabled key:kWCLMeshEnabledKey];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0 && indexPath.row == 1) {
        if (wcl_globalBgImage()) {
            UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"全局背景图片" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
            [sheet addAction:[UIAlertAction actionWithTitle:@"重新选择图片" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
                [self wcl_presentImagePicker];
            }]];
            [sheet addAction:[UIAlertAction actionWithTitle:@"移除背景图片" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
                wcl_saveGlobalBgImage(nil);
                wcl_notifyChanged();
                [self.tableView reloadData];
            }]];
            [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
            [self presentViewController:sheet animated:YES completion:nil];
        } else {
            [self wcl_presentImagePicker];
        }
    }
}

- (void)wcl_presentImagePicker {
    if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary]) return;
    @try {
        UIImagePickerController *picker = [[UIImagePickerController alloc] init];
        picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
    } @catch (NSException *e) {}
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey, id> *)info {
    UIImage *img = info[UIImagePickerControllerOriginalImage];
    if (img) {
        wcl_saveGlobalBgImage(img);
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:kWCLGlobalBgEnabledKey];
        wcl_notifyChanged();
        [self.tableView reloadData];
    }
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

@end

// --- Main Page: 液态玻璃 3.1 ---
@interface WCLGlassSettingsViewController : WCLSettingsBaseVC
@end

@implementation WCLGlassSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"";
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;

    NSMutableArray *rightItems = [NSMutableArray array];
    [rightItems addObject:[[UIBarButtonItem alloc] initWithTitle:@"重置" style:UIBarButtonItemStylePlain target:self action:@selector(wcl_resetTapped)]];
    if (self.presentingViewController) {
        [rightItems insertObject:[[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(wcl_close)] atIndex:0];
    }
    self.navigationItem.rightBarButtonItems = rightItems;

    // 顶部大标题 + 发热功耗提示 (还原 IMG_0595)
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 96)];
    header.backgroundColor = [UIColor clearColor];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 4, header.bounds.size.width - 32, 42)];
    titleLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    titleLbl.text = @"液态玻璃 3.1";
    titleLbl.textAlignment = NSTextAlignmentCenter;
    titleLbl.font = [UIFont systemFontOfSize:32.0 weight:UIFontWeightBold];
    [header addSubview:titleLbl];

    UILabel *tipLbl = [[UILabel alloc] initWithFrame:CGRectMake(24, 50, header.bounds.size.width - 48, 38)];
    tipLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    tipLbl.text = @"提示：液态玻璃实时渲染可能导致设备发热、卡顿，并增加功耗。";
    tipLbl.textAlignment = NSTextAlignmentCenter;
    tipLbl.numberOfLines = 2;
    tipLbl.font = [UIFont systemFontOfSize:13.0];
    tipLbl.textColor = [UIColor secondaryLabelColor];
    [header addSubview:tipLbl];

    self.tableView.tableHeaderView = header;
}

- (void)wcl_close { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)wcl_resetTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"恢复默认参数"
                                                                   message:@"将恢复为「液态玻璃 3.1」默认配色与滑块数值。"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"重置" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
        wcl_resetAllDefaults();
        [self.tableView reloadData];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"界面总开关";
    if (section == 1) return @"液态玻璃";
    return @"基本设置";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 1;
    if (section == 1) return 6;
    return 5;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if (indexPath.section == 0) {
        return [self switchCellWithTitle:@"总开关" on:gPrefs.masterEnabled key:kWCLMasterEnabledKey];
    }
    if (indexPath.section == 1) {
        if (indexPath.row == 0) return [self switchCellWithTitle:@"透明模式" on:gPrefs.transparentMode key:kWCLTransparentModeKey];
        if (indexPath.row == 1) return [[WCLColorCell alloc] initWithTitle:@"浅色玻璃颜色" hex:wcl_udHex(ud, kWCLGlassLightColorKey, @"#FFFFFF")];
        if (indexPath.row == 2) return [[WCLColorCell alloc] initWithTitle:@"深色玻璃颜色" hex:wcl_udHex(ud, kWCLGlassDarkColorKey, @"#1C1C1C")];
        if (indexPath.row == 3) {
            return [[WCLSliderCell alloc] initWithTitle:@"颜色透明度" min:0.0 max:1.0 value:(float)gPrefs.glassColorAlpha format:@"%.2f" onChange:^(float val) {
                [[NSUserDefaults standardUserDefaults] setDouble:val forKey:kWCLGlassColorAlphaKey];
                wcl_notifyChanged();
            }];
        }
        if (indexPath.row == 4) {
            return [[WCLSliderCell alloc] initWithTitle:@"折射强度" min:0.0 max:40.0 value:(float)gPrefs.refractionValue format:@"%.2f" onChange:^(float val) {
                [[NSUserDefaults standardUserDefaults] setDouble:val forKey:kWCLGlassRefractionKey];
                wcl_notifyChanged();
            }];
        }
        return [[WCLSliderCell alloc] initWithTitle:@"模糊程度" min:0.0 max:20.0 value:(float)gPrefs.blurRadius format:@"%.2f" onChange:^(float val) {
            [[NSUserDefaults standardUserDefaults] setDouble:val forKey:kWCLGlassBlurRadiusKey];
            wcl_notifyChanged();
        }];
    }
    if (indexPath.row == 0) return [self switchCellWithTitle:@"隐藏底栏文字" on:gPrefs.tabHideLabels key:kWCLTabHideLabelsKey];
    if (indexPath.row == 1) {
        return [[WCLSliderCell alloc] initWithTitle:@"图标放大" min:1.0 max:3.5 value:(float)gPrefs.tabIconScale format:@"%.2fx" onChange:^(float val) {
            [[NSUserDefaults standardUserDefaults] setDouble:val forKey:kWCLTabIconScaleKey];
            wcl_notifyChanged();
        }];
    }
    if (indexPath.row == 2) {
        return [[WCLSliderCell alloc] initWithTitle:@"底栏透明度" min:0.0 max:1.0 value:(float)gPrefs.tabBgAlpha format:@"%.2f" onChange:^(float val) {
            [[NSUserDefaults standardUserDefaults] setDouble:val forKey:kWCLTabBgAlphaKey];
            wcl_notifyChanged();
        }];
    }
    UITableViewCell *navCell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    navCell.textLabel.text = (indexPath.row == 3) ? @"聊天界面" : @"其他设置";
    navCell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return navCell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1) {
        if (indexPath.row == 1) [self openColorPickerForKey:kWCLGlassLightColorKey defaultHex:@"#FFFFFF" atIndexPath:indexPath];
        else if (indexPath.row == 2) [self openColorPickerForKey:kWCLGlassDarkColorKey defaultHex:@"#1C1C1C" atIndexPath:indexPath];
    } else if (indexPath.section == 2) {
        if (indexPath.row == 3) {
            [self.navigationController pushViewController:[WCLChatSettingsViewController new] animated:YES];
        } else if (indexPath.row == 4) {
            [self.navigationController pushViewController:[WCLOtherSettingsViewController new] animated:YES];
        }
    }
}

@end

#pragma mark - 1. 微信主页底栏 (严格对齐 WeChatStyle-1.6.4 悬浮玻璃底栏 + 弹簧选中滑块)

static void (*orig_tabLayoutSubviews)(id, SEL) = NULL;
static void (*orig_mmTabLayoutSubviews)(id, SEL) = NULL;
static void (*orig_wcTabLayoutSubviews)(id, SEL) = NULL;
static void (*orig_tabSetSelectedItem)(id, SEL, id) = NULL;
static void (*orig_mmTabSetSelectedItem)(id, SEL, id) = NULL;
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

static void wcl_collectTabBtnSubviews(UIView *root, int depth, NSMutableArray<UIView *> *outViews) {
    if (!root || depth > 4) return;
    for (UIView *sub in root.subviews) {
        [outViews addObject:sub];
        if (!wcl_isBadgeView(sub) && ![sub isKindOfClass:[UILabel class]] && sub.subviews.count > 0) {
            wcl_collectTabBtnSubviews(sub, depth + 1, outViews);
        }
    }
}

static void wcl_adjustTabButton(UIView *btn, UIView *ownerTab) {
    if (!btn || CGRectIsEmpty(btn.bounds)) return;
    if ([objc_getAssociatedObject(btn, &kWCLTabBtnBusyKey) boolValue]) return;
    objc_setAssociatedObject(btn, &kWCLTabBtnBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    BOOL hideLabels = (gPrefs.masterEnabled && gPrefs.tabHideLabels);
    CGFloat iconScale = MAX(1.0, MIN(3.5, gPrefs.tabIconScale));
    UIView *tabView = ownerTab ?: wcl_findOwnerTabView(btn);

    CGPoint targetInTab = CGPointZero;
    BOOL hasTabCoord = NO;
    if (tabView && btn.superview) {
        CGRect btnInTab = [btn.superview convertRect:btn.frame toView:tabView];
        UIView *frost = [tabView viewWithTag:kWCLTabFrostTag];
        CGFloat refMidY;
        if (frost && !frost.hidden && !CGRectIsEmpty(frost.frame)) {
            refMidY = CGRectGetMidY(frost.frame);
        } else {
            CGFloat contentH = MAX(49.0, tabView.bounds.size.height - tabView.safeAreaInsets.bottom);
            refMidY = contentH * 0.5;
        }
        targetInTab = CGPointMake(CGRectGetMidX(btnInTab), refMidY);
        hasTabCoord = YES;
    }

    NSMutableArray<UIView *> *toCheck = [NSMutableArray array];
    wcl_collectTabBtnSubviews(btn, 0, toCheck);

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
            if (w >= 12.0 && w <= 64.0 && h >= 12.0 && h <= 64.0 && iv.image != nil) {
                [fallbackIcons addObject:iv];
            }
        }
    }

    if (hideLabels) {
        wcl_setClipsToBoundsByUs(btn, NO);
        if (tabView) wcl_setClipsToBoundsByUs(tabView, NO);
    } else {
        wcl_restoreClipsToBoundsByUs(btn);
        if (tabView) wcl_restoreClipsToBoundsByUs(tabView);
    }

    NSArray<UIView *> *icons = (priorityIcons.count > 0) ? priorityIcons : fallbackIcons;
    if (!hideLabels) {
        // 关闭标签隐藏后遍历整个按钮子树，防止微信重建图标节点时旧的裁剪/变换状态残留。
        for (UIView *candidate in toCheck) {
            wcl_restoreClipsToBoundsByUs(candidate);
            if ([objc_getAssociatedObject(candidate, &kWCLIconScaledByUsKey) boolValue]) {
                NSValue *origTransform = objc_getAssociatedObject(candidate, &kWCLIconOrigTransformKey);
                candidate.transform = origTransform ? origTransform.CGAffineTransformValue : CGAffineTransformIdentity;
                objc_setAssociatedObject(candidate, &kWCLIconScaledByUsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                objc_setAssociatedObject(candidate, &kWCLIconOrigTransformKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                [btn setNeedsLayout];
            }
        }
    }
    for (UIView *icon in icons) {
        if (hideLabels) {
            if (icon.superview) wcl_setClipsToBoundsByUs(icon.superview, NO);
            if (![objc_getAssociatedObject(icon, &kWCLIconScaledByUsKey) boolValue]) {
                objc_setAssociatedObject(icon, &kWCLIconOrigTransformKey, [NSValue valueWithCGAffineTransform:icon.transform], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            objc_setAssociatedObject(icon, &kWCLIconScaledByUsKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            // 先重置为单位矩阵再读取 AutoLayout 原始中心点，用纯 transform 平移+缩放，彻底避免被约束拉回
            if (!CGAffineTransformIsIdentity(icon.transform)) {
                icon.transform = CGAffineTransformIdentity;
            }
            CGFloat dx = 0.0, dy = 0.0;
            if (hasTabCoord && icon.superview) {
                CGPoint origInTab = [icon.superview convertPoint:icon.center toView:tabView];
                dx = targetInTab.x - origInTab.x;
                dy = targetInTab.y - origInTab.y;
            } else {
                CGPoint origInBtn = (icon.superview == btn) ? icon.center : [icon.superview convertPoint:icon.center toView:btn];
                dx = CGRectGetMidX(btn.bounds) - origInBtn.x;
                dy = CGRectGetMidY(btn.bounds) - origInBtn.y;
            }
            CGAffineTransform targetT = CGAffineTransformTranslate(CGAffineTransformIdentity, dx, dy);
            targetT = CGAffineTransformScale(targetT, iconScale, iconScale);
            icon.transform = targetT;
        } else if ([objc_getAssociatedObject(icon, &kWCLIconScaledByUsKey) boolValue]) {
            NSValue *origTransform = objc_getAssociatedObject(icon, &kWCLIconOrigTransformKey);
            icon.transform = origTransform ? origTransform.CGAffineTransformValue : CGAffineTransformIdentity;
            objc_setAssociatedObject(icon, &kWCLIconScaledByUsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(icon, &kWCLIconOrigTransformKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (icon.superview) wcl_restoreClipsToBoundsByUs(icon.superview);
            [btn setNeedsLayout];
        } else if (!hideLabels && icon.superview) {
            wcl_restoreClipsToBoundsByUs(icon.superview);
        }
    }

    for (UIView *sub in btn.subviews) {
        if (wcl_isBadgeView(sub)) {
            [btn bringSubviewToFront:sub];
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
            if (wcl_viewIsOrContainsTabItem(sub)) [sub setNeedsLayout];
        }
    }];
}

static void wcl_collectTabItemsRecursive(UIView *root, int depth, NSMutableArray<UIView *> *mmItems, NSMutableArray<UIView *> *uiBtns) {
    if (!root || depth > 2) return;
    for (UIView *sub in root.subviews) {
        if (sub.tag == kWCLTabFrostTag || sub.tag == kWCLTabSelectPillTag || sub.hidden || sub.alpha <= 0.05 || CGRectIsEmpty(sub.frame)) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"MMTabBarItemView"] || [cls containsString:@"TabBarItemView"]) {
            [mmItems addObject:sub];
            continue;
        }
        if ([cls containsString:@"UITabBarButton"]) {
            [uiBtns addObject:sub];
            continue;
        }
        if (depth < 2 && sub.subviews.count > 0 && ![cls containsString:@"BarBackground"] && ![cls containsString:@"VisualEffect"]) {
            wcl_collectTabItemsRecursive(sub, depth + 1, mmItems, uiBtns);
        }
    }
}

static NSArray<UIView *> *wcl_sortedTabButtons(UIView *tabView) {
    NSMutableArray<UIView *> *mmItems = [NSMutableArray array];
    NSMutableArray<UIView *> *uiBtns = [NSMutableArray array];
    wcl_collectTabItemsRecursive(tabView, 0, mmItems, uiBtns);
    NSArray<UIView *> *raw = (mmItems.count >= 2) ? mmItems : ((uiBtns.count >= 2) ? uiBtns : (mmItems.count > 0 ? mmItems : uiBtns));
    if (raw.count <= 1) return raw ?: @[];
    return [raw sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat ax = [a.superview convertRect:a.frame toView:tabView].origin.x;
        CGFloat bx = [b.superview convertRect:b.frame toView:tabView].origin.x;
        if (ax < bx) return NSOrderedAscending;
        if (ax > bx) return NSOrderedDescending;
        return NSOrderedSame;
    }];
}

static NSInteger wcl_selectedTabIndex(UIView *tabView, NSArray<UIView *> *tabButtons) {
    if ([tabView isKindOfClass:[UITabBar class]]) {
        UITabBar *tb = (UITabBar *)tabView;
        if (tb.selectedItem && tb.items.count > 0) {
            NSUInteger idx = [tb.items indexOfObject:tb.selectedItem];
            if (idx != NSNotFound && idx < tabButtons.count) {
                return (NSInteger)idx;
            }
        }
    }
    for (NSUInteger i = 0; i < tabButtons.count; i++) {
        UIView *btn = tabButtons[i];
        if ([btn isKindOfClass:[UIControl class]] && ((UIControl *)btn).isSelected) {
            return (NSInteger)i;
        }
    }
    NSNumber *saved = objc_getAssociatedObject(tabView, &kWCLTabSelectedIdxKey);
    if (saved) {
        NSInteger idx = [saved integerValue];
        if (idx >= 0 && idx < (NSInteger)tabButtons.count) return idx;
    }
    return 0;
}

static UIColor *wcl_tabSelectPillColor(void) {
    // 严格对齐 WeChatStyle-1.6.4 0x1958c: 深色 white 1.0 alpha 0.14 / 浅色 white 0.0 alpha 0.06
    return [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
        if (trait.userInterfaceStyle == UIUserInterfaceStyleDark) {
            return [UIColor colorWithWhite:1.0 alpha:0.14];
        }
        return [UIColor colorWithWhite:0.0 alpha:0.06];
    }];
}

static void wcl_updateTabSelectPill(UIView *tabView, WCDFrostedBarView *frost, NSArray<UIView *> *tabButtons, BOOL animated) {
    UIView *pill = [tabView viewWithTag:kWCLTabSelectPillTag];
    if (!gPrefs.masterEnabled || !frost || frost.hidden || tabButtons.count == 0) {
        if (pill) pill.hidden = YES;
        return;
    }

    NSInteger idx = wcl_selectedTabIndex(tabView, tabButtons);
    if (idx < 0 || idx >= (NSInteger)tabButtons.count) {
        if (pill) pill.hidden = YES;
        return;
    }

    NSNumber *prevIdxNum = objc_getAssociatedObject(tabView, &kWCLTabSelectedIdxKey);
    BOOL idxChanged = (prevIdxNum != nil && [prevIdxNum integerValue] != idx);
    objc_setAssociatedObject(tabView, &kWCLTabSelectedIdxKey, @(idx), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    // 对齐 WeChatStyle-1.6.4 (0x19300..0x193a0): 内边距 4.0pt，水平包裹按钮且限制在悬浮玻璃胶囊内
    CGRect glassFrame = frost.frame;
    CGRect btnRect = [tabButtons[idx].superview convertRect:tabButtons[idx].frame toView:tabView];
    CGFloat pad = 4.0;
    CGFloat innerMinX = CGRectGetMinX(glassFrame) + pad;
    CGFloat innerMaxX = CGRectGetMaxX(glassFrame) - pad;
    CGFloat pillH = MAX(24.0, CGRectGetHeight(glassFrame) - pad * 2.0);
    CGFloat pillY = CGRectGetMinY(glassFrame) + pad;

    CGFloat slotW = (innerMaxX - innerMinX) / (CGFloat)tabButtons.count;
    CGFloat pillW = MAX(44.0, MIN(slotW, CGRectGetWidth(btnRect) + 16.0));
    CGFloat pillX = CGRectGetMidX(btnRect) - pillW * 0.5;
    if (pillX < innerMinX) pillX = innerMinX;
    if (pillX + pillW > innerMaxX) pillX = innerMaxX - pillW;

    CGRect targetFrame = CGRectMake(pillX, pillY, pillW, pillH);
    CGFloat cornerR = pillH * 0.5;

    BOOL newlyCreated = NO;
    if (!pill) {
        pill = [[UIView alloc] initWithFrame:targetFrame];
        pill.tag = kWCLTabSelectPillTag;
        pill.userInteractionEnabled = NO;
        pill.backgroundColor = wcl_tabSelectPillColor();
        pill.layer.cornerCurve = kCACornerCurveContinuous;
        pill.layer.cornerRadius = cornerR;
        [tabView insertSubview:pill aboveSubview:frost];
        newlyCreated = YES;
    }
    if (pill.hidden) pill.hidden = NO;
    pill.layer.cornerRadius = cornerR;

    NSUInteger frostIdx = [tabView.subviews indexOfObjectIdenticalTo:frost];
    NSUInteger pillIdx = [tabView.subviews indexOfObjectIdenticalTo:pill];
    if (frostIdx != NSNotFound && pillIdx != frostIdx + 1) {
        [tabView insertSubview:pill aboveSubview:frost];
    }

    if (!CGRectEqualToRect(pill.frame, targetFrame)) {
        if (animated && idxChanged && !newlyCreated) {
            // 严格对齐 WeChatStyle-1.6.4 (0x1940c..0x19418): duration=0.25, damping=0.82, velocity=0.4
            [UIView animateWithDuration:0.25
                                  delay:0.0
                 usingSpringWithDamping:0.82
                  initialSpringVelocity:0.4
                                options:(UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction)
                             animations:^{
                                 pill.frame = targetFrame;
                             }
                             completion:nil];
        } else {
            pill.frame = targetFrame;
        }
    }
}

static void wcl_applyTabFrostedBar(UIView *tabView, BOOL animatedSelection) {
    if (!tabView || CGRectIsEmpty(tabView.bounds)) return;
    wcl_setupTabTools(tabView);

    BOOL on = gPrefs.masterEnabled;
    if ([tabView isKindOfClass:[UITabBar class]]) {
        UITabBar *tb = (UITabBar *)tabView;
        if (!objc_getAssociatedObject(tb, &kWCLTabOrigOpaqueKey)) {
            objc_setAssociatedObject(tb, &kWCLTabOrigOpaqueKey, @(tb.opaque), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(tb, &kWCLTabOrigTransKey, @(tb.translucent), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (tb.backgroundImage) objc_setAssociatedObject(tb, &kWCLTabOrigBgImgKey, tb.backgroundImage, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (tb.shadowImage) objc_setAssociatedObject(tb, &kWCLTabOrigShImgKey, tb.shadowImage, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (@available(iOS 15.0, *)) {
                if (tb.standardAppearance) objc_setAssociatedObject(tb, &kWCLTabOrigAppKey, tb.standardAppearance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                if (tb.scrollEdgeAppearance) objc_setAssociatedObject(tb, &kWCLTabOrigScrollAppKey, tb.scrollEdgeAppearance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
        if (on) {
            wcl_setBgClearedByUs(tb, YES);
            wcl_setOpaqueByUs(tb, NO);
            tb.translucent = YES;
            wcl_setClipsToBoundsByUs(tb, NO);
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
            wcl_setBgClearedByUs(tb, NO);
            wcl_restoreOpaqueByUs(tb);
            wcl_restoreClipsToBoundsByUs(tb);
            NSNumber *origTrans = objc_getAssociatedObject(tb, &kWCLTabOrigTransKey);
            if (origTrans) tb.translucent = origTrans.boolValue;
            if (tb.backgroundImage == wcl_clearImage()) tb.backgroundImage = objc_getAssociatedObject(tb, &kWCLTabOrigBgImgKey);
            if (tb.shadowImage == wcl_clearImage()) tb.shadowImage = objc_getAssociatedObject(tb, &kWCLTabOrigShImgKey);
            if (@available(iOS 15.0, *)) {
                UITabBarAppearance *origApp = objc_getAssociatedObject(tb, &kWCLTabOrigAppKey);
                UITabBarAppearance *origScrollApp = objc_getAssociatedObject(tb, &kWCLTabOrigScrollAppKey);
                if (origApp && tb.standardAppearance != origApp) tb.standardAppearance = origApp;
                if (origScrollApp) tb.scrollEdgeAppearance = origScrollApp;
            }
        }
    } else {
        wcl_setBgClearedByUs(tabView, on);
    }

    if (tabView.superview && [NSStringFromClass([tabView.superview class]) containsString:@"TabBar"]) {
        wcl_setBgClearedByUs(tabView.superview, on);
    }

    for (UIView *sub in tabView.subviews) {
        if (sub.tag == kWCLTabFrostTag || sub.tag == kWCLTabSelectPillTag) continue;
        if (wcl_viewIsOrContainsTabItem(sub)) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"BarBackground"] || [cls containsString:@"Backdrop"] ||
            [cls containsString:@"VisualEffect"] || [cls containsString:@"LiquidGlassBG"] ||
            [sub isKindOfClass:[UIImageView class]] ||
            CGRectGetWidth(sub.frame) >= CGRectGetWidth(tabView.bounds) - 4.0) {
            wcl_setViewHiddenByUs(sub, on);
        }
    }

    NSArray<UIView *> *tabButtons = wcl_sortedTabButtons(tabView);
    CGRect itemUnion = CGRectNull;
    for (UIView *btn in tabButtons) {
        CGRect r = [btn.superview convertRect:btn.frame toView:tabView];
        itemUnion = CGRectIsNull(itemUnion) ? r : CGRectUnion(itemUnion, r);
    }

    WCDFrostedBarView *frost = (WCDFrostedBarView *)[tabView viewWithTag:kWCLTabFrostTag];
    if (!on) {
        if (frost && !frost.hidden) frost.hidden = YES;
        UIView *pill = [tabView viewWithTag:kWCLTabSelectPillTag];
        if (pill && !pill.hidden) pill.hidden = YES;
    } else {
        if (!frost) {
            frost = [[WCDFrostedBarView alloc] initWithFrame:tabView.bounds];
            frost.tag = kWCLTabFrostTag;
            [tabView insertSubview:frost atIndex:0];
        }
        if (frost.hidden) frost.hidden = NO;

        // 严格对齐 WeChatStyle-1.6.4 (0x18b7c..0x18b84): 左右边距 16pt, 顶部偏移 -2pt, 高度 56pt, 圆角 28pt
        CGFloat barH = 56.0;
        CGFloat y = -2.0;
        if (!CGRectIsNull(itemUnion) && CGRectGetHeight(itemUnion) >= 34.0 && CGRectGetHeight(itemUnion) <= 72.0) {
            barH = MAX(52.0, MIN(60.0, CGRectGetHeight(itemUnion) + 8.0));
            y = CGRectGetMidY(itemUnion) - barH * 0.5;
        } else {
            CGFloat contentH = MAX(49.0, tabView.bounds.size.height - tabView.safeAreaInsets.bottom);
            y = (contentH - barH) * 0.5;
        }
        CGRect targetFrame = CGRectMake(16.0, y, MAX(0.0, tabView.bounds.size.width - 32.0), barH);
        CGFloat radius = MIN(28.0, barH * 0.5);
        if (!CGRectEqualToRect(frost.frame, targetFrame) || fabs(frost.glassCornerRadius - radius) > 0.1) {
            frost.frame = targetFrame;
            frost.glassCornerRadius = radius;
            [frost setNeedsLayout];
        } else {
            [frost updateFrostAppearance];
        }
        if (tabView.subviews.firstObject != frost) [tabView sendSubviewToBack:frost];
        wcl_updateTabSelectPill(tabView, frost, tabButtons, animatedSelection);
    }

    for (UIView *btn in tabButtons) {
        wcl_adjustTabButton(btn, tabView);
    }
}

static void wcl_tabLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_tabLayoutSubviews) orig_tabLayoutSubviews(self, _cmd);
    if ([objc_getAssociatedObject(self, &kWCLTabBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_applyTabFrostedBar(self, NO);
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_mmTabLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_mmTabLayoutSubviews) orig_mmTabLayoutSubviews(self, _cmd);
    if ([objc_getAssociatedObject(self, &kWCLTabBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_applyTabFrostedBar(self, NO);
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_wcTabLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_wcTabLayoutSubviews) orig_wcTabLayoutSubviews(self, _cmd);
    if ([objc_getAssociatedObject(self, &kWCLTabBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_applyTabFrostedBar(self, NO);
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_tabSetSelectedItem(UIView *self, SEL _cmd, id item) {
    if (orig_tabSetSelectedItem) orig_tabSetSelectedItem(self, _cmd, item);
    if ([objc_getAssociatedObject(self, &kWCLTabBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_applyTabFrostedBar(self, YES);
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_mmTabSetSelectedItem(UIView *self, SEL _cmd, id item) {
    if (orig_mmTabSetSelectedItem) orig_mmTabSetSelectedItem(self, _cmd, item);
    if ([objc_getAssociatedObject(self, &kWCLTabBusyKey) boolValue]) return;
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_applyTabFrostedBar(self, YES);
    objc_setAssociatedObject(self, &kWCLTabBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

#pragma mark - 2. 全局背景 + 聊天全屏透明 + 顶栏(隐藏/渐变/玻璃化)

static __weak UIViewController *gActiveChatVC = nil;
static __weak WCLNavTitlePillView *gActiveTitlePill = nil;
static __weak UIImage *gCachedOpponentAvatar = nil;
static BOOL gActiveChatIsGroup = NO;

static void (*orig_chatViewDidLoad)(id, SEL) = NULL;
static void (*orig_chatViewWillAppear)(id, SEL, BOOL) = NULL;
static void (*orig_chatViewDidAppear)(id, SEL, BOOL) = NULL;
static void (*orig_chatViewDidLayout)(id, SEL) = NULL;
static void (*orig_chatViewWillDisappear)(id, SEL, BOOL) = NULL;
static void (*orig_mainVCViewWillAppear)(id, SEL, BOOL) = NULL;
static void (*orig_mainVCViewDidAppear)(id, SEL, BOOL) = NULL;
static void (*orig_mainVCViewDidLayout)(id, SEL) = NULL;
static void (*orig_mainVCViewWillDisappear)(id, SEL, BOOL) = NULL;
static void (*orig_contactsVCViewWillAppear)(id, SEL, BOOL) = NULL;
static void (*orig_contactsVCViewDidAppear)(id, SEL, BOOL) = NULL;
static void (*orig_contactsVCViewDidLayout)(id, SEL) = NULL;
static void (*orig_contactsVCViewWillDisappear)(id, SEL, BOOL) = NULL;
static void (*orig_findVCViewWillAppear)(id, SEL, BOOL) = NULL;
static void (*orig_findVCViewDidAppear)(id, SEL, BOOL) = NULL;
static void (*orig_findVCViewDidLayout)(id, SEL) = NULL;
static void (*orig_findVCViewWillDisappear)(id, SEL, BOOL) = NULL;
static void (*orig_moreVCViewWillAppear)(id, SEL, BOOL) = NULL;
static void (*orig_moreVCViewDidAppear)(id, SEL, BOOL) = NULL;
static void (*orig_moreVCViewDidLayout)(id, SEL) = NULL;
static void (*orig_moreVCViewWillDisappear)(id, SEL, BOOL) = NULL;
static void (*orig_navBarLayoutSubviews)(id, SEL) = NULL;

static void wcl_applyGlobalBgToVC(UIViewController *vc, BOOL forceClearTable) {
    if (!vc || !vc.isViewLoaded || CGRectIsEmpty(vc.view.bounds)) return;
    UIImage *bgImg = (gPrefs.masterEnabled && gPrefs.globalBgEnabled) ? wcl_globalBgImage() : nil;
    UIImageView *bgView = (UIImageView *)[vc.view viewWithTag:kWCLGlobalBgTag];

    if (!bgImg) {
        if (bgView) bgView.hidden = YES;
        wcl_setBgClearedByUs(vc.view, NO);
        if (!forceClearTable) {
            for (UIView *sub in vc.view.subviews) {
                if ([sub isKindOfClass:[UITableView class]]) {
                    wcl_setBgClearedByUs(sub, NO);
                    wcl_restoreOpaqueByUs(sub);
                }
            }
        }
        return;
    }

    if (!bgView) {
        bgView = [[UIImageView alloc] initWithFrame:vc.view.bounds];
        bgView.tag = kWCLGlobalBgTag;
        bgView.contentMode = UIViewContentModeScaleAspectFill;
        bgView.clipsToBounds = YES;
        bgView.userInteractionEnabled = NO;
        [vc.view insertSubview:bgView atIndex:0];
    }
    bgView.hidden = NO;
    if (bgView.image != bgImg) bgView.image = bgImg;
    if (!CGRectEqualToRect(bgView.frame, vc.view.bounds)) bgView.frame = vc.view.bounds;
    if (vc.view.subviews.firstObject != bgView) [vc.view sendSubviewToBack:bgView];

    wcl_setBgClearedByUs(vc.view, YES);
    for (UIView *sub in vc.view.subviews) {
        if ([sub isKindOfClass:[UITableView class]]) {
            wcl_setBgClearedByUs(sub, YES);
            wcl_setOpaqueByUs(sub, NO);
        }
    }
}

static void wcl_applyNavGradientOnVC(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded) return;
    UIView *gradView = [vc.view viewWithTag:kWCLNavGradTag];
    BOOL show = (gPrefs.masterEnabled && gPrefs.navGradient);
    if (!show) {
        if (gradView) gradView.hidden = YES;
        return;
    }
    CGFloat topH = vc.view.safeAreaInsets.top;
    if (topH < 20.0) topH = 88.0;
    CGRect target = CGRectMake(0, 0, vc.view.bounds.size.width, topH + 18.0);
    if (!gradView) {
        gradView = [[UIView alloc] initWithFrame:target];
        gradView.tag = kWCLNavGradTag;
        gradView.userInteractionEnabled = NO;
        CAGradientLayer *gl = [CAGradientLayer layer];
        gl.name = @"wcl_nav_grad";
        gl.startPoint = CGPointMake(0.5, 0.0);
        gl.endPoint = CGPointMake(0.5, 1.0);
        [gradView.layer addSublayer:gl];
        [vc.view addSubview:gradView];
    }
    gradView.hidden = NO;
    gradView.frame = target;
    [vc.view bringSubviewToFront:gradView];

    BOOL dark = (vc.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    UIColor *topColor = dark ? [UIColor colorWithWhite:0.06 alpha:0.42] : [UIColor colorWithWhite:0.96 alpha:0.42];
    for (CALayer *l in gradView.layer.sublayers) {
        if ([l isKindOfClass:[CAGradientLayer class]]) {
            CAGradientLayer *gl = (CAGradientLayer *)l;
            gl.frame = gradView.bounds;
            gl.colors = @[(id)topColor.CGColor, (id)[topColor colorWithAlphaComponent:0.0].CGColor];
        }
    }
}

static void wcl_saveNavBarStateIfNeeded(UINavigationBar *navBar);
static void wcl_restoreNavBarForVC(UIViewController *vc);

static BOOL wcl_isMainTabVC(UIViewController *vc) {
    if (!vc) return NO;
    NSString *cls = NSStringFromClass([vc class]);
    return ([cls isEqualToString:@"NewMainFrameViewController"] ||
            [cls isEqualToString:@"ContactsViewController"] ||
            [cls isEqualToString:@"FindFriendEntryViewController"] ||
            [cls isEqualToString:@"MoreViewController"]);
}

static void wcl_clearNavBarBackgroundViews(UINavigationBar *navBar, BOOL clear) {
    if (!navBar) return;
    if (clear) {
        navBar.translucent = YES;
        navBar.opaque = NO;
        if (![navBar.backgroundColor isEqual:[UIColor clearColor]]) navBar.backgroundColor = [UIColor clearColor];
        if (![navBar.barTintColor isEqual:[UIColor clearColor]]) navBar.barTintColor = [UIColor clearColor];
        navBar.layer.backgroundColor = [UIColor clearColor].CGColor;
    }
    for (UIView *sub in navBar.subviews) {
        if (sub.tag == kWCLNavLeftGlassTag || sub.tag == kWCLNavRightGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"ContentView"] || [cls containsString:@"ButtonBar"] || [cls containsString:@"TitleView"]) continue;
        BOOL isBg = ([cls containsString:@"BarBackground"] ||
                     [cls containsString:@"Backdrop"] ||
                     [cls containsString:@"VisualEffect"] ||
                     [cls containsString:@"EdgeEffect"] ||
                     [cls containsString:@"HardEdge"] ||
                     [cls containsString:@"BarBg"] ||
                     [cls containsString:@"Shadow"] ||
                     [cls containsString:@"Background"] ||
                     [sub isKindOfClass:[UIVisualEffectView class]] ||
                     ([sub isKindOfClass:[UIImageView class]] && CGRectGetWidth(sub.frame) >= CGRectGetWidth(navBar.bounds) * 0.70));
        if (isBg) {
            wcl_setViewHiddenByUs(sub, clear);
            if (clear) {
                wcl_setBgClearedByUs(sub, YES);
                wcl_setOpaqueByUs(sub, NO);
                if ([sub isKindOfClass:[UIVisualEffectView class]]) {
                    wcl_setVisualEffectByUs((UIVisualEffectView *)sub, YES);
                }
                for (UIView *child in sub.subviews) {
                    wcl_setViewHiddenByUs(child, YES);
                    wcl_setBgClearedByUs(child, YES);
                }
            } else {
                wcl_setBgClearedByUs(sub, NO);
                wcl_restoreOpaqueByUs(sub);
                if ([sub isKindOfClass:[UIVisualEffectView class]]) {
                    wcl_setVisualEffectByUs((UIVisualEffectView *)sub, NO);
                }
                for (UIView *child in sub.subviews) {
                    wcl_setViewHiddenByUs(child, NO);
                    wcl_setBgClearedByUs(child, NO);
                }
            }
        }
    }
}

static void wcl_applyMainTabNavTransparent(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded) return;
    UINavigationController *nav = vc.navigationController;
    UINavigationBar *navBar = nav.navigationBar;
    if (!navBar) return;
    // 仅当当前主 Tab 控制器处于栈顶时操作共享导航栏，避免影响二级页面
    if (nav.topViewController && nav.topViewController != vc) return;

    wcl_saveNavBarStateIfNeeded(navBar);
    BOOL clearNav = (gPrefs.masterEnabled && gPrefs.navHideBg);

    if (clearNav) {
        wcl_setExtendedLayoutByUs(vc);

        navBar.translucent = YES;
        navBar.backgroundColor = [UIColor clearColor];
        navBar.barTintColor = [UIColor clearColor];
        navBar.opaque = NO;
        [navBar setBackgroundImage:wcl_clearImage() forBarMetrics:UIBarMetricsDefault];
        navBar.shadowImage = wcl_clearImage();

        if (@available(iOS 15.0, *)) {
            if (!objc_getAssociatedObject(vc.navigationItem, &kWCLNavItemOrigStdAppKey) && vc.navigationItem.standardAppearance) {
                objc_setAssociatedObject(vc.navigationItem, &kWCLNavItemOrigStdAppKey, vc.navigationItem.standardAppearance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            if (!objc_getAssociatedObject(vc.navigationItem, &kWCLNavItemOrigScrollAppKey) && vc.navigationItem.scrollEdgeAppearance) {
                objc_setAssociatedObject(vc.navigationItem, &kWCLNavItemOrigScrollAppKey, vc.navigationItem.scrollEdgeAppearance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            if (!objc_getAssociatedObject(vc.navigationItem, &kWCLNavItemOrigCompactAppKey) && vc.navigationItem.compactAppearance) {
                objc_setAssociatedObject(vc.navigationItem, &kWCLNavItemOrigCompactAppKey, vc.navigationItem.compactAppearance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            UINavigationBarAppearance *app = [[UINavigationBarAppearance alloc] init];
            [app configureWithTransparentBackground];
            app.backgroundColor = [UIColor clearColor];
            app.shadowColor = [UIColor clearColor];
            navBar.standardAppearance = app;
            navBar.scrollEdgeAppearance = app;
            navBar.compactAppearance = app;
            navBar.compactScrollEdgeAppearance = app;
            vc.navigationItem.standardAppearance = app;
            vc.navigationItem.scrollEdgeAppearance = app;
            vc.navigationItem.compactAppearance = app;
        }
        wcl_clearNavBarBackgroundViews(navBar, YES);

        // 让主页列表内容可滚动穿透到透明顶栏下方，同时隐藏微信顶部自绘假导航栏/边缘遮罩层
        CGFloat viewW = CGRectGetWidth(vc.view.bounds);
        for (UIView *sub in vc.view.subviews) {
            if (sub.tag == kWCLGlobalBgTag || sub.tag == kWCLNavGradTag) continue;
            if ([sub isKindOfClass:[UITableView class]] || [sub isKindOfClass:[UICollectionView class]]) {
                wcl_setClipsToBoundsByUs(sub, NO);
                continue;
            }
            if (CGRectGetMinY(sub.frame) <= 4.0 && CGRectGetHeight(sub.frame) <= 135.0 && CGRectGetWidth(sub.frame) >= viewW - 12.0) {
                NSString *sCls = NSStringFromClass([sub class]);
                if ([sCls containsString:@"EdgeEffect"] || [sCls containsString:@"HardEdge"] ||
                    [sCls containsString:@"NavBar"] || [sCls containsString:@"BarBackground"] ||
                    [sCls containsString:@"TopBar"] || [sCls containsString:@"VisualEffect"] ||
                    [sCls containsString:@"NavBg"] || [sCls containsString:@"Backdrop"] ||
                    [sub isKindOfClass:[UIVisualEffectView class]] ||
                    (sub.subviews.count == 0 && ![sub isKindOfClass:[UILabel class]] && ![sub isKindOfClass:[UIControl class]])) {
                    wcl_setViewHiddenByUs(sub, YES);
                    wcl_setBgClearedByUs(sub, YES);
                }
            }
        }
    } else {
        wcl_restoreExtendedLayoutByUs(vc);
        wcl_restoreNavBarForVC(vc);
        if (@available(iOS 15.0, *)) {
            vc.navigationItem.standardAppearance = objc_getAssociatedObject(vc.navigationItem, &kWCLNavItemOrigStdAppKey);
            vc.navigationItem.scrollEdgeAppearance = objc_getAssociatedObject(vc.navigationItem, &kWCLNavItemOrigScrollAppKey);
            vc.navigationItem.compactAppearance = objc_getAssociatedObject(vc.navigationItem, &kWCLNavItemOrigCompactAppKey);
        }
        wcl_clearNavBarBackgroundViews(navBar, NO);
        for (UIView *sub in vc.view.subviews) {
            if (sub.tag == kWCLGlobalBgTag || sub.tag == kWCLNavGradTag) continue;
            if ([sub isKindOfClass:[UITableView class]] || [sub isKindOfClass:[UICollectionView class]]) {
                wcl_restoreClipsToBoundsByUs(sub);
            }
            wcl_setViewHiddenByUs(sub, NO);
        }
    }
}

static void wcl_refreshMainTabVC(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded) return;
    wcl_applyGlobalBgToVC(vc, NO);
    wcl_applyNavGradientOnVC(vc);
    wcl_applyMainTabNavTransparent(vc);
}

static void wcl_handleMainTabWillDisappear(UIViewController *vc) {
    UINavigationController *nav = vc.navigationController;
    if (!nav) return;
    UIViewController *top = nav.topViewController;
    if (top && top != vc && !wcl_isMainTabVC(top) &&
        ![NSStringFromClass([top class]) isEqualToString:@"BaseMsgContentViewController"]) {
        wcl_restoreNavBarForVC(vc);
    }
}

static void wcl_setupMainTabVCObserver(UIViewController *vc) {
    if (objc_getAssociatedObject(vc, &kWCLGlobalBgHookInitKey)) return;
    objc_setAssociatedObject(vc, &kWCLGlobalBgHookInitKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIViewController *weakVC = vc;
    [[NSNotificationCenter defaultCenter] addObserverForName:kWCLSettingsChangedNote object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
        if (weakVC && weakVC.isViewLoaded) {
            wcl_refreshMainTabVC(weakVC);
        }
    }];
}

static void (*orig_mmNavBarLayoutSubviews)(id, SEL) = NULL;
static void (*orig_navBarSetBgColor)(id, SEL, id) = NULL;
static void (*orig_mmNavBarSetBgColor)(id, SEL, id) = NULL;
static void (*orig_navBarSetBarTintColor)(id, SEL, id) = NULL;

static BOOL wcl_navBarBelongsToMainTab(UINavigationBar *navBar) {
    id del = navBar.delegate;
    if ([del isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nc = (UINavigationController *)del;
        if (wcl_isMainTabVC(nc.topViewController)) return YES;
        if (nc.viewControllers.count == 1 && wcl_isMainTabVC(nc.viewControllers.firstObject)) return YES;
    }
    UIResponder *r = navBar.nextResponder;
    for (int i = 0; i < 6 && r; i++, r = r.nextResponder) {
        if ([r isKindOfClass:[UINavigationController class]]) {
            UINavigationController *nc = (UINavigationController *)r;
            if (wcl_isMainTabVC(nc.topViewController)) return YES;
        }
    }
    return NO;
}

static void wcl_handleNavBarLayout(UINavigationBar *self) {
    if (!gPrefs.masterEnabled || !gPrefs.navHideBg) return;
    if ([objc_getAssociatedObject(self, &kWCLNavBarBusyKey) boolValue]) return;
    if (wcl_navBarBelongsToMainTab(self)) {
        objc_setAssociatedObject(self, &kWCLNavBarBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        wcl_clearNavBarBackgroundViews(self, YES);
        objc_setAssociatedObject(self, &kWCLNavBarBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_navBarLayoutSubviews(UINavigationBar *self, SEL _cmd) {
    if (orig_navBarLayoutSubviews) orig_navBarLayoutSubviews(self, _cmd);
    wcl_handleNavBarLayout(self);
}

static void wcl_mmNavBarLayoutSubviews(UINavigationBar *self, SEL _cmd) {
    if (orig_mmNavBarLayoutSubviews) orig_mmNavBarLayoutSubviews(self, _cmd);
    wcl_handleNavBarLayout(self);
}

static void wcl_navBarSetBgColor(UINavigationBar *self, SEL _cmd, UIColor *color) {
    UIColor *c = (gPrefs.masterEnabled && gPrefs.navHideBg && wcl_navBarBelongsToMainTab(self)) ? [UIColor clearColor] : color;
    if (orig_navBarSetBgColor) orig_navBarSetBgColor(self, _cmd, c);
}

static void wcl_mmNavBarSetBgColor(UINavigationBar *self, SEL _cmd, UIColor *color) {
    UIColor *c = (gPrefs.masterEnabled && gPrefs.navHideBg && wcl_navBarBelongsToMainTab(self)) ? [UIColor clearColor] : color;
    if (orig_mmNavBarSetBgColor) orig_mmNavBarSetBgColor(self, _cmd, c);
}

static void wcl_navBarSetBarTintColor(UINavigationBar *self, SEL _cmd, UIColor *color) {
    UIColor *c = (gPrefs.masterEnabled && gPrefs.navHideBg && wcl_navBarBelongsToMainTab(self)) ? [UIColor clearColor] : color;
    if (orig_navBarSetBarTintColor) orig_navBarSetBarTintColor(self, _cmd, c);
}

static void wcl_mainVCViewWillAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_mainVCViewWillAppear) orig_mainVCViewWillAppear(self, _cmd, animated);
    wcl_setupMainTabVCObserver(self);
    wcl_refreshMainTabVC(self);
}
static void wcl_mainVCViewDidAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_mainVCViewDidAppear) orig_mainVCViewDidAppear(self, _cmd, animated);
    wcl_refreshMainTabVC(self);
}
static void wcl_mainVCViewDidLayout(UIViewController *self, SEL _cmd) {
    if (orig_mainVCViewDidLayout) orig_mainVCViewDidLayout(self, _cmd);
    wcl_setupMainTabVCObserver(self);
    wcl_refreshMainTabVC(self);
}
static void wcl_mainVCViewWillDisappear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_mainVCViewWillDisappear) orig_mainVCViewWillDisappear(self, _cmd, animated);
    wcl_handleMainTabWillDisappear(self);
}

static void wcl_contactsVCViewWillAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_contactsVCViewWillAppear) orig_contactsVCViewWillAppear(self, _cmd, animated);
    wcl_setupMainTabVCObserver(self);
    wcl_refreshMainTabVC(self);
}
static void wcl_contactsVCViewDidAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_contactsVCViewDidAppear) orig_contactsVCViewDidAppear(self, _cmd, animated);
    wcl_refreshMainTabVC(self);
}
static void wcl_contactsVCViewDidLayout(UIViewController *self, SEL _cmd) {
    if (orig_contactsVCViewDidLayout) orig_contactsVCViewDidLayout(self, _cmd);
    wcl_setupMainTabVCObserver(self);
    wcl_refreshMainTabVC(self);
}
static void wcl_contactsVCViewWillDisappear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_contactsVCViewWillDisappear) orig_contactsVCViewWillDisappear(self, _cmd, animated);
    wcl_handleMainTabWillDisappear(self);
}

static void wcl_findVCViewWillAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_findVCViewWillAppear) orig_findVCViewWillAppear(self, _cmd, animated);
    wcl_setupMainTabVCObserver(self);
    wcl_refreshMainTabVC(self);
}
static void wcl_findVCViewDidAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_findVCViewDidAppear) orig_findVCViewDidAppear(self, _cmd, animated);
    wcl_refreshMainTabVC(self);
}
static void wcl_findVCViewDidLayout(UIViewController *self, SEL _cmd) {
    if (orig_findVCViewDidLayout) orig_findVCViewDidLayout(self, _cmd);
    wcl_setupMainTabVCObserver(self);
    wcl_refreshMainTabVC(self);
}
static void wcl_findVCViewWillDisappear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_findVCViewWillDisappear) orig_findVCViewWillDisappear(self, _cmd, animated);
    wcl_handleMainTabWillDisappear(self);
}

static void wcl_moreVCViewWillAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_moreVCViewWillAppear) orig_moreVCViewWillAppear(self, _cmd, animated);
    wcl_setupMainTabVCObserver(self);
    wcl_refreshMainTabVC(self);
}
static void wcl_moreVCViewDidAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_moreVCViewDidAppear) orig_moreVCViewDidAppear(self, _cmd, animated);
    wcl_refreshMainTabVC(self);
}
static void wcl_moreVCViewDidLayout(UIViewController *self, SEL _cmd) {
    if (orig_moreVCViewDidLayout) orig_moreVCViewDidLayout(self, _cmd);
    wcl_setupMainTabVCObserver(self);
    wcl_refreshMainTabVC(self);
}
static void wcl_moreVCViewWillDisappear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (orig_moreVCViewWillDisappear) orig_moreVCViewWillDisappear(self, _cmd, animated);
    wcl_handleMainTabWillDisappear(self);
}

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
    objc_setAssociatedObject(navBar, &kWCLOrigNavBgColorKey, navBar.backgroundColor ?: (id)[NSNull null], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(navBar, &kWCLOrigNavBarTintColorKey, navBar.barTintColor ?: (id)[NSNull null], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(navBar, &kWCLOrigNavOpaqueKey, @(navBar.opaque), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id layerBg = navBar.layer.backgroundColor ? (id)[UIColor colorWithCGColor:navBar.layer.backgroundColor] : (id)[NSNull null];
    objc_setAssociatedObject(navBar, &kWCLOrigNavLayerBgColorKey, layerBg, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
    id origBgColor = objc_getAssociatedObject(navBar, &kWCLOrigNavBgColorKey);
    if (origBgColor) navBar.backgroundColor = (origBgColor == (id)[NSNull null]) ? nil : (UIColor *)origBgColor;
    id origBarTint = objc_getAssociatedObject(navBar, &kWCLOrigNavBarTintColorKey);
    if (origBarTint) navBar.barTintColor = (origBarTint == (id)[NSNull null]) ? nil : (UIColor *)origBarTint;
    NSNumber *origOpaque = objc_getAssociatedObject(navBar, &kWCLOrigNavOpaqueKey);
    if (origOpaque) navBar.opaque = origOpaque.boolValue;
    id origLayerBg = objc_getAssociatedObject(navBar, &kWCLOrigNavLayerBgColorKey);
    if (origLayerBg) navBar.layer.backgroundColor = (origLayerBg == (id)[NSNull null]) ? nil : [(UIColor *)origLayerBg CGColor];
    UIImage *bgImg = objc_getAssociatedObject(navBar, &kWCLNavOrigBgImgKey);
    [navBar setBackgroundImage:bgImg forBarMetrics:UIBarMetricsDefault];
    navBar.shadowImage = objc_getAssociatedObject(navBar, &kWCLNavOrigShImgKey);
    if (@available(iOS 15.0, *)) {
        UINavigationBarAppearance *std = objc_getAssociatedObject(navBar, &kWCLNavOrigStdAppKey);
        if (std) navBar.standardAppearance = std;
        navBar.scrollEdgeAppearance = objc_getAssociatedObject(navBar, &kWCLNavOrigScrollAppKey);
        navBar.compactAppearance = objc_getAssociatedObject(navBar, &kWCLNavOrigCompactAppKey);
    }

    wcl_restoreClipsToBoundsByUs(navBar);
    wcl_clearNavBarBackgroundViews(navBar, NO);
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
    [glass syncWithGlobalParams:wcl_dynamicPair(gGlassLightColor, gGlassDarkColor, wcl_chromeGlassAlpha())];
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    }
}

static void wcl_applyChatNavStyle(UIViewController *vc) {
    if (!vc || !vc.navigationController) return;
    UINavigationBar *navBar = vc.navigationController.navigationBar;
    if (!navBar) return;

    wcl_saveNavBarStateIfNeeded(navBar);

    BOOL clearBg = (gPrefs.masterEnabled && gPrefs.navHideBg);
    BOOL navGlass = (gPrefs.masterEnabled && gPrefs.navGlassify);

    if (!clearBg && !navGlass) {
        wcl_restoreNavBarForVC(vc);
        return;
    }
    // 仅保留标题/按钮玻璃时，先恢复导航栏原背景，再叠加自定义胶囊，避免上次透明模式残留。
    if (!clearBg && navGlass) {
        wcl_restoreNavBarForVC(vc);
    }

    if (clearBg) {
        navBar.translucent = YES;
        navBar.backgroundColor = [UIColor clearColor];
        wcl_setClipsToBoundsByUs(navBar, NO);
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
    if (clearBg) {
        wcl_clearNavBarBackgroundViews(navBar, YES);
    } else {
        wcl_restoreClipsToBoundsByUs(navBar);
        wcl_clearNavBarBackgroundViews(navBar, NO);
    }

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

        [pill updateWithTitle:wcl_extractChatNickname(vc) avatarImage:gCachedOpponentAvatar showAvatar:!gActiveChatIsGroup];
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

static void wcl_processChatInputBar(UIView *barView);

static UIImageView *wcl_findWallpaperRecursive(UIView *root, CGRect fullBounds, int depth) {
    if (!root || depth > 3) return nil;
    for (UIView *sub in root.subviews) {
        if (sub.tag == kWCLGlobalBgTag) continue;
        if ([sub isKindOfClass:[UIImageView class]] &&
            CGRectGetWidth(sub.frame) >= fullBounds.size.width * 0.85 &&
            CGRectGetHeight(sub.frame) >= fullBounds.size.height * 0.40) {
            return (UIImageView *)sub;
        }
        if (![sub isKindOfClass:[UITableView class]] && CGRectGetWidth(sub.frame) >= fullBounds.size.width * 0.85) {
            UIImageView *found = wcl_findWallpaperRecursive(sub, fullBounds, depth + 1);
            if (found) return found;
        }
    }
    return nil;
}

static BOOL wcl_subtreeContainsGrowText(UIView *v, int depth) {
    if (!v || depth > 5) return NO;
    if ([NSStringFromClass([v class]) containsString:@"GrowText"]) return YES;
    for (UIView *sub in v.subviews) {
        if (wcl_subtreeContainsGrowText(sub, depth + 1)) return YES;
    }
    return NO;
}

static void wcl_extendChatWallpaperAndTable(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded || CGRectIsEmpty(vc.view.bounds)) return;
    BOOL on = gPrefs.masterEnabled;
    BOOL clearBg = on && (gPrefs.navHideBg || gPrefs.inputHideBg);

    if (clearBg) {
        wcl_setExtendedLayoutByUs(vc);
        wcl_setClipsToBoundsByUs(vc.view, YES);
    } else {
        wcl_restoreExtendedLayoutByUs(vc);
        wcl_restoreClipsToBoundsByUs(vc.view);
    }

    wcl_applyGlobalBgToVC(vc, clearBg);

    CGRect fullBounds = vc.view.bounds;
    UITableView *tableView = nil;
    id tblObj = wcl_safeObjectIvar(vc, "m_tableView");
    if ([tblObj isKindOfClass:[UITableView class]]) {
        tableView = (UITableView *)tblObj;
    } else {
        for (UIView *sub in vc.view.subviews) {
            if ([sub isKindOfClass:[UITableView class]]) { tableView = (UITableView *)sub; break; }
        }
    }

    UIImageView *wallpaper = nil;
    static const char *const kBgIvars[] = { "m_bgImageView", "m_backgroundView", "m_chatBgView", "m_backgroundImageView", "m_chatBackgroundView" };
    for (size_t i = 0; i < sizeof(kBgIvars) / sizeof(kBgIvars[0]); i++) {
        id obj = wcl_safeObjectIvar(vc, kBgIvars[i]);
        if ([obj isKindOfClass:[UIImageView class]] && ((UIView *)obj).tag != kWCLGlobalBgTag) {
            wallpaper = (UIImageView *)obj;
            break;
        } else if ([obj isKindOfClass:[UIView class]] && ((UIView *)obj).tag != kWCLGlobalBgTag) {
            UIImageView *inner = wcl_findWallpaperRecursive((UIView *)obj, fullBounds, 0);
            if (inner) { wallpaper = inner; break; }
        }
    }
    if (!wallpaper && tableView && tableView.backgroundView) {
        if ([tableView.backgroundView isKindOfClass:[UIImageView class]]) {
            wallpaper = (UIImageView *)tableView.backgroundView;
        } else {
            wallpaper = wcl_findWallpaperRecursive(tableView.backgroundView, fullBounds, 0);
        }
    }
    if (!wallpaper) {
        wallpaper = wcl_findWallpaperRecursive(vc.view, fullBounds, 0);
    }

    if (wallpaper) {
        if (on && gPrefs.globalBgEnabled && wcl_globalBgImage()) {
            wcl_setViewHiddenByUs(wallpaper, YES);
        } else {
            wcl_setViewHiddenByUs(wallpaper, NO);
            if (clearBg) {
                if (!objc_getAssociatedObject(wallpaper, &kWCLOrigWallpaperFrameKey)) {
                    objc_setAssociatedObject(wallpaper, &kWCLOrigWallpaperFrameKey, [NSValue valueWithCGRect:wallpaper.frame], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
                UIView *wpSup = wallpaper.superview;
                if (wpSup && wpSup != vc.view) {
                    wcl_setClipsToBoundsByUs(wpSup, NO);
                    if (![wpSup isKindOfClass:[UITableView class]]) {
                        if (!objc_getAssociatedObject(wpSup, &kWCLOrigWallpaperSuperviewFrameKey)) {
                            objc_setAssociatedObject(wpSup, &kWCLOrigWallpaperSuperviewFrameKey, [NSValue valueWithCGRect:wpSup.frame], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                        }
                        wpSup.frame = [wpSup.superview convertRect:fullBounds fromView:vc.view];
                        wcl_setBgClearedByUs(wpSup, YES);
                    }
                }
                if (!objc_getAssociatedObject(wallpaper, &kWCLOrigWallpaperContentModeKey)) {
                    objc_setAssociatedObject(wallpaper, &kWCLOrigWallpaperContentModeKey, @(wallpaper.contentMode), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
                wallpaper.contentMode = UIViewContentModeScaleAspectFill;
                wcl_setClipsToBoundsByUs(wallpaper, YES);
                CGRect wpTarget = (wpSup && wpSup != vc.view) ? [wpSup convertRect:fullBounds fromView:vc.view] : fullBounds;
                if (!CGRectEqualToRect(wallpaper.frame, wpTarget)) {
                    wallpaper.frame = wpTarget;
                }
            } else {
                NSValue *origF = objc_getAssociatedObject(wallpaper, &kWCLOrigWallpaperFrameKey);
                if (origF) {
                    wallpaper.frame = [origF CGRectValue];
                    objc_setAssociatedObject(wallpaper, &kWCLOrigWallpaperFrameKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
                NSNumber *origContentMode = objc_getAssociatedObject(wallpaper, &kWCLOrigWallpaperContentModeKey);
                if (origContentMode) {
                    wallpaper.contentMode = (UIViewContentMode)origContentMode.integerValue;
                    objc_setAssociatedObject(wallpaper, &kWCLOrigWallpaperContentModeKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
                wcl_restoreClipsToBoundsByUs(wallpaper);
                UIView *wpSup = wallpaper.superview;
                if (wpSup && wpSup != vc.view) {
                    wcl_restoreClipsToBoundsByUs(wpSup);
                    if (![wpSup isKindOfClass:[UITableView class]]) {
                        NSValue *origParentFrame = objc_getAssociatedObject(wpSup, &kWCLOrigWallpaperSuperviewFrameKey);
                        if (origParentFrame) {
                            wpSup.frame = origParentFrame.CGRectValue;
                            objc_setAssociatedObject(wpSup, &kWCLOrigWallpaperSuperviewFrameKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                        }
                        wcl_setBgClearedByUs(wpSup, NO);
                    }
                }
            }
        }
    }

    if (tableView) {
        wcl_setBgClearedByUs(tableView, clearBg);
        if (clearBg) {
            wcl_setOpaqueByUs(tableView, NO);
            wcl_setClipsToBoundsByUs(tableView, NO);
        } else {
            wcl_restoreOpaqueByUs(tableView);
            wcl_restoreClipsToBoundsByUs(tableView);
        }
        if (tableView.superview && tableView.superview != vc.view &&
            CGRectGetWidth(tableView.superview.frame) >= fullBounds.size.width * 0.90) {
            wcl_setBgClearedByUs(tableView.superview, clearBg);
            if (clearBg) wcl_setClipsToBoundsByUs(tableView.superview, NO);
            else wcl_restoreClipsToBoundsByUs(tableView.superview);
        }
    }

    // 直接通过 m_inputController / 子视图树找到真实输入栏容器并彻底透明化
    id inputCtrl = wcl_safeObjectIvar(vc, "m_inputController");
    if (inputCtrl) {
        id toolView = wcl_safeObjectIvar(inputCtrl, "m_inputToolView");
        if (!toolView) toolView = wcl_safeCallObjectNoArg(inputCtrl, "getInputToolView");
        if ([toolView isKindOfClass:[UIView class]]) {
            wcl_processChatInputBar((UIView *)toolView);
        }
    }
    for (UIView *sub in vc.view.subviews) {
        if (sub == wallpaper || sub == tableView || sub.tag == kWCLGlobalBgTag || sub.tag == kWCLNavGradTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"InputTool"] || [cls containsString:@"ToolView"] || wcl_subtreeContainsGrowText(sub, 0)) {
            wcl_processChatInputBar(sub);
        } else if (CGRectGetMaxY(sub.frame) >= fullBounds.size.height - 2.0 &&
                   CGRectGetWidth(sub.frame) >= fullBounds.size.width * 0.88 &&
                   CGRectGetHeight(sub.frame) <= 185.0) {
            wcl_setBgClearedByUs(sub, clearBg);
            sub.opaque = !clearBg;
            wcl_clearLayersInView(sub, fullBounds.size.width, 40.0, YES, clearBg);
        }
    }
}

static void wcl_refreshChatVC(UIViewController *vc) {
    if (!vc || !vc.isViewLoaded) return;
    if ([objc_getAssociatedObject(vc, &kWCLChatVCBusyKey) boolValue]) return;
    objc_setAssociatedObject(vc, &kWCLChatVCBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    wcl_extendChatWallpaperAndTable(vc);
    wcl_applyNavGradientOnVC(vc);
    wcl_applyChatNavStyle(vc);
    objc_setAssociatedObject(vc, &kWCLChatVCBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_setupChatVCObserver(UIViewController *vc) {
    if (objc_getAssociatedObject(vc, &kWCLChatVCInitKey)) return;
    objc_setAssociatedObject(vc, &kWCLChatVCInitKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIViewController *weakVC = vc;
    [[NSNotificationCenter defaultCenter] addObserverForName:kWCLSettingsChangedNote object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
        if (weakVC && weakVC == gActiveChatVC) wcl_refreshChatVC(weakVC);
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
    if (gActiveChatVC != self) gCachedOpponentAvatar = nil;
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
    if (self == gActiveChatVC) wcl_refreshChatVC(self);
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

#pragma mark - 3. 聊天输入框(背景隐藏/控件玻璃化) 与 搜索框背景隐藏

static void (*orig_inputBarLayout)(id, SEL) = NULL;
static void (*orig_inputToolLayout)(id, SEL) = NULL;
static void (*orig_growLayout)(id, SEL) = NULL;
static void (*orig_searchLayout)(id, SEL) = NULL;
static void (*orig_wcSearchLayout)(id, SEL) = NULL;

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
            if (v.tag == kWCLInputGlassTag || v.tag == kWCLChatBtnTag) continue;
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

static char kWCLInputOrigEffectKey;
// 3.1: 保存输入控件被插件修改前的视觉状态，避免关闭开关后残留透明/无边框状态。
static char kWCLInputOrigOpaqueKey;
static char kWCLInputOrigClipsKey;
static char kWCLInputOrigBorderWidthKey;
static char kWCLInputOrigBorderColorKey;
static char kWCLInputOrigSetterBgKey;

static void wcl_setInputVisualState(UIView *view, BOOL modified) {
    if (!view) return;
    NSNumber *savedOpaque = objc_getAssociatedObject(view, &kWCLInputOrigOpaqueKey);
    NSNumber *savedClips = objc_getAssociatedObject(view, &kWCLInputOrigClipsKey);
    NSNumber *savedBorderWidth = objc_getAssociatedObject(view, &kWCLInputOrigBorderWidthKey);
    id savedBorderColor = objc_getAssociatedObject(view, &kWCLInputOrigBorderColorKey);

    if (modified) {
        if (!savedOpaque) objc_setAssociatedObject(view, &kWCLInputOrigOpaqueKey, @(view.opaque), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!savedClips) objc_setAssociatedObject(view, &kWCLInputOrigClipsKey, @(view.clipsToBounds), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!savedBorderWidth) objc_setAssociatedObject(view, &kWCLInputOrigBorderWidthKey, @(view.layer.borderWidth), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!savedBorderColor && view.layer.borderColor) {
            UIColor *color = [UIColor colorWithCGColor:view.layer.borderColor];
            objc_setAssociatedObject(view, &kWCLInputOrigBorderColorKey, color, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        view.opaque = NO;
        view.clipsToBounds = NO;
        view.layer.borderWidth = 0.0;
    } else {
        if (savedOpaque) view.opaque = savedOpaque.boolValue;
        if (savedClips) view.clipsToBounds = savedClips.boolValue;
        if (savedBorderWidth) view.layer.borderWidth = savedBorderWidth.doubleValue;
        if (savedBorderColor) view.layer.borderColor = [savedBorderColor CGColor];
        else if (savedBorderWidth) view.layer.borderColor = nil;
        objc_setAssociatedObject(view, &kWCLInputOrigOpaqueKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &kWCLInputOrigClipsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &kWCLInputOrigBorderWidthKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &kWCLInputOrigBorderColorKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static void wcl_clearInputBgRecursive(UIView *container, UIView *rootBar, int depth, BOOL clearBg) {
    if (!container || depth > 6) return;
    CGFloat rootW = CGRectGetWidth(rootBar.bounds);
    if (rootW <= 0) return;

    for (UIView *sub in [container.subviews copy]) {
        if (sub.tag == kWCLInputGlassTag || sub.tag == kWCLChatBtnTag) continue;
        if (wcl_isPanelOrProtectedView(sub)) continue;

        CGRect rectInRoot = (container == rootBar) ? sub.frame : [container convertRect:sub.frame toView:rootBar];
        NSString *cls = NSStringFromClass([sub class]);
        BOOL isInputCtrl = ([cls containsString:@"GrowText"] || [cls containsString:@"TextView"] ||
                            [sub isKindOfClass:[UITextView class]] || [sub isKindOfClass:[UITextField class]]);
        if (isInputCtrl) {
            wcl_setViewHiddenByUs(sub, NO);
            wcl_setBgClearedByUs(sub, clearBg);
            if (clearBg) sub.backgroundColor = [UIColor clearColor];
            sub.opaque = !clearBg;
            wcl_clearLayersInView(sub, rootW, 48.0, NO, clearBg);
            continue;
        }
        if ([sub isKindOfClass:[UIButton class]]) {
            wcl_setViewHiddenByUs(sub, NO);
            continue;
        }

        BOOL hasInteractive = wcl_containsInteractiveOrInput(sub);
        if (hasInteractive) {
            wcl_setViewHiddenByUs(sub, NO);
        }

        if (hasInteractive && CGRectGetMinY(rectInRoot) >= 44.0 && CGRectGetHeight(rectInRoot) > 140.0) {
            continue;
        }

        BOOL isEffect = [sub isKindOfClass:[UIVisualEffectView class]] || [cls containsString:@"VisualEffect"] ||
                        [cls containsString:@"Backdrop"] || [cls containsString:@"Blur"] ||
                        [cls containsString:@"GlassEffect"] || [cls containsString:@"LiquidGlassBG"];
        BOOL isNamedBg = ([cls containsString:@"Background"] || [cls containsString:@"BgView"] ||
                          [cls containsString:@"InputBarBg"] || [cls containsString:@"ToolBarBg"] ||
                          [cls containsString:@"SafeArea"] || [cls containsString:@"Separator"] ||
                          [cls containsString:@"Divider"] || [cls containsString:@"TopLine"]);
        BOOL isWide = (CGRectGetWidth(rectInRoot) >= rootW - 32.0);
        BOOL isSeparator = (CGRectGetWidth(rectInRoot) >= rootW * 0.40 && CGRectGetHeight(rectInRoot) > 0.0 && CGRectGetHeight(rectInRoot) <= 2.5);

        if ([sub isKindOfClass:[UIVisualEffectView class]]) {
            UIVisualEffectView *effectView = (UIVisualEffectView *)sub;
            id originalEffect = objc_getAssociatedObject(effectView, &kWCLInputOrigEffectKey);
            if (clearBg) {
                if (!originalEffect && effectView.effect) {
                    objc_setAssociatedObject(effectView, &kWCLInputOrigEffectKey, effectView.effect, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
                effectView.effect = nil;
                wcl_setBgClearedByUs(effectView, YES);
                wcl_setBgClearedByUs(effectView.contentView, YES);
            } else if (originalEffect) {
                effectView.effect = (UIVisualEffect *)originalEffect;
                objc_setAssociatedObject(effectView, &kWCLInputOrigEffectKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                wcl_setBgClearedByUs(effectView, NO);
                wcl_setBgClearedByUs(effectView.contentView, NO);
            }
            if (effectView.contentView.subviews.count > 0) {
                wcl_clearInputBgRecursive(effectView.contentView, rootBar, depth + 1, clearBg);
            }
            continue;
        }

        // 只隐藏明确为叶子背景的图/分割线/命名背景层（subviews.count == 0），绝不隐藏普通容器 UIView
        if (!hasInteractive && sub.subviews.count == 0 && ![sub isKindOfClass:[UILabel class]]) {
            BOOL isBgImage = ([sub isKindOfClass:[UIImageView class]] && (isWide || isNamedBg || isEffect));
            if (isBgImage || isSeparator || isNamedBg || isEffect) {
                wcl_setBgClearedByUs(sub, clearBg);
                wcl_setViewHiddenByUs(sub, clearBg);
                continue;
            }
        }

        wcl_setBgClearedByUs(sub, clearBg);
        sub.opaque = !clearBg;
        wcl_clearLayersInView(sub, rootW, 48.0, NO, clearBg);

        if (sub.subviews.count > 0) {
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
        wcl_setBgClearedByUs(btnView, NO);
        wcl_restoreClipsToBoundsByUs(btnView);
        for (UIView *sub in btnView.subviews) wcl_setViewHiddenByUs(sub, NO);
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

    wcl_setClipsToBoundsByUs(btnView, NO);
    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:b];
        glass.tag = kWCLChatBtnTag;
        glass.capsuleMode = YES;
        glass.maxCornerRadius = 28.0;
        glass.enableShadow = YES;
        [btnView insertSubview:glass atIndex:0];
    }
    if (glass.hidden) glass.hidden = NO;

    [glass syncWithGlobalParams:wcl_dynamicPair(gGlassLightColor, gGlassDarkColor, wcl_chromeGlassAlpha())];
    CGRect target = isCircle ? CGRectInset(b, -1.0, -1.0) : CGRectInset(b, -2.0, -1.0);
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    }
    if (btnView.subviews.firstObject != glass) [btnView sendSubviewToBack:glass];
}

static void wcl_processChatInputBar(UIView *barView) {
    if (!barView || CGRectIsEmpty(barView.bounds)) return;
    if ([objc_getAssociatedObject(barView, &kWCLInputBusyKey) boolValue]) return;
    objc_setAssociatedObject(barView, &kWCLInputBusyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    wcl_setupInputObserver(barView);
    wcl_setViewHiddenByUs(barView, NO);

    BOOL clearBg = (gPrefs.masterEnabled && gPrefs.inputHideBg);
    BOOL btnsGlass = (gPrefs.masterEnabled && gPrefs.inputGlassify);
    CGFloat screenH = [UIScreen mainScreen].bounds.size.height;

    if (CGRectGetHeight(barView.bounds) < screenH * 0.75) {
        wcl_setBgClearedByUs(barView, clearBg);
        wcl_clearLayersInView(barView, CGRectGetWidth(barView.bounds), 40.0, NO, clearBg);
        wcl_setInputVisualState(barView, clearBg || btnsGlass);
    }

    UIView *sup = barView.superview;
    for (int level = 0; level < 4 && sup; level++, sup = sup.superview) {
        if ([sup isKindOfClass:[UIWindow class]] || CGRectGetHeight(sup.bounds) >= screenH * 0.75) break;
        wcl_setViewHiddenByUs(sup, NO);
        if (CGRectGetWidth(sup.bounds) >= CGRectGetWidth(barView.bounds) * 0.55) {
            wcl_setBgClearedByUs(sup, clearBg);
            wcl_clearLayersInView(sup, CGRectGetWidth(sup.bounds), 48.0, NO, clearBg);
            wcl_setInputVisualState(sup, clearBg || btnsGlass);
        }
    }

    wcl_clearKnownInputBgIvars(barView, clearBg);
    wcl_clearInputBgRecursive(barView, barView, 0, clearBg);

    for (UIView *sub in barView.subviews) {
        if (sub.tag == kWCLInputGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        BOOL isInputCtrl = ([cls containsString:@"GrowText"] || [cls containsString:@"TextView"] || [sub isKindOfClass:[UITextView class]]);
        BOOL inTopStrip = (!CGRectIsEmpty(sub.frame) && CGRectGetMinY(sub.frame) < 115.0 && CGRectGetHeight(sub.frame) <= 125.0);

        if ([sub isKindOfClass:[UIButton class]] && inTopStrip) {
            wcl_decorateCompactButton(sub, btnsGlass);
        } else if (inTopStrip && !isInputCtrl) {
            for (UIView *child in sub.subviews) {
                if ([child isKindOfClass:[UIButton class]]) {
                    wcl_decorateCompactButton(child, btnsGlass);
                }
            }
        }
    }

    objc_setAssociatedObject(barView, &kWCLInputBusyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void wcl_inputBarLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_inputBarLayout) orig_inputBarLayout(self, _cmd);
    wcl_processChatInputBar(self);
}

static void wcl_inputToolLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_inputToolLayout) orig_inputToolLayout(self, _cmd);
    wcl_processChatInputBar(self);
}

static void (*orig_inputBarSetBg)(id, SEL, id) = NULL;
static void (*orig_inputToolSetBg)(id, SEL, id) = NULL;

static UIColor *wcl_inputBackgroundForSetter(UIView *view, UIColor *incoming) {
    BOOL shouldClear = (gPrefs.masterEnabled && gPrefs.inputHideBg);
    id saved = objc_getAssociatedObject(view, &kWCLInputOrigSetterBgKey);
    if (shouldClear) {
        // 第一次拦截非透明背景时保存微信传入值；后续布局重复设置透明色不会覆盖原值。
        if (!saved && incoming && ![incoming isEqual:[UIColor clearColor]]) {
            objc_setAssociatedObject(view, &kWCLInputOrigSetterBgKey, incoming, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return [UIColor clearColor];
    }
    if (saved) {
        objc_setAssociatedObject(view, &kWCLInputOrigSetterBgKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return (UIColor *)saved;
    }
    return incoming;
}

static void wcl_inputBarSetBg(UIView *self, SEL _cmd, UIColor *color) {
    UIColor *c = wcl_inputBackgroundForSetter(self, color);
    if (orig_inputBarSetBg) orig_inputBarSetBg(self, _cmd, c);
}

static void wcl_inputToolSetBg(UIView *self, SEL _cmd, UIColor *color) {
    UIColor *c = wcl_inputBackgroundForSetter(self, color);
    if (orig_inputToolSetBg) orig_inputToolSetBg(self, _cmd, c);
}

static void wcl_growLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_growLayout) orig_growLayout(self, _cmd);
    if (CGRectIsEmpty(self.bounds)) return;
    wcl_setupInputObserver(self);
    wcl_setViewHiddenByUs(self, NO);

    BOOL clearBg = (gPrefs.masterEnabled && gPrefs.inputHideBg);
    BOOL enabled = (gPrefs.masterEnabled && gPrefs.inputGlassify);

    if (clearBg) {
        CGFloat screenH = [UIScreen mainScreen].bounds.size.height;
        UIView *topInputContainer = nil;
        UIView *p = self.superview;
        for (int i = 0; i < 5 && p; i++, p = p.superview) {
            if ([p isKindOfClass:[UIWindow class]] || CGRectGetHeight(p.bounds) >= screenH * 0.72) break;
            wcl_setViewHiddenByUs(p, NO);
            topInputContainer = p;
        }
        if (topInputContainer) {
            wcl_processChatInputBar(topInputContainer);
        }
    }

    // 3.1: 只在功能启用时透明化；关闭时通过关联对象恢复原始状态。
    BOOL inputModified = (clearBg || enabled);
    wcl_setBgClearedByUs(self, inputModified);
    wcl_clearLayersInView(self, CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds), NO, inputModified);
    wcl_setInputVisualState(self, inputModified);

    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[self viewWithTag:kWCLInputGlassTag];

    for (UIView *sub in self.subviews) {
        if (sub.tag == kWCLInputGlassTag) continue;
        if ([sub isKindOfClass:[UITextView class]] || [sub isKindOfClass:[UITextField class]]) {
            wcl_setViewHiddenByUs(sub, NO);
            BOOL clearTextControl = (enabled || clearBg);
            wcl_setBgClearedByUs(sub, clearTextControl);
            wcl_clearLayersInView(sub, CGRectGetWidth(sub.bounds), CGRectGetHeight(sub.bounds), NO, clearTextControl);
            wcl_setInputVisualState(sub, clearTextControl);
            continue;
        }
        if ([sub isKindOfClass:[UILabel class]] || [sub isKindOfClass:[UIControl class]]) continue;
        BOOL coversInput = (CGRectGetWidth(sub.frame) >= CGRectGetWidth(self.bounds) * 0.7 &&
                            CGRectGetHeight(sub.frame) >= CGRectGetHeight(self.bounds) * 0.7);
        if (!coversInput) continue;
        if ([sub isKindOfClass:[UIImageView class]] && sub.subviews.count == 0) {
            wcl_setViewHiddenByUs(sub, enabled || clearBg);
        } else {
            BOOL clearChild = (enabled || clearBg);
            wcl_setBgClearedByUs(sub, clearChild);
            wcl_clearLayersInView(sub, CGRectGetWidth(sub.bounds), CGRectGetHeight(sub.bounds), NO, clearChild);
        }
    }

    if (!enabled || self.hidden || CGRectGetHeight(self.bounds) < 20.0) {
        if (glass && !glass.hidden) glass.hidden = YES;
        wcl_setBgClearedByUs(self, clearBg);
        wcl_clearLayersInView(self, CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds), NO, clearBg);
        wcl_setInputVisualState(self, clearBg);
        return;
    }

    wcl_setBgClearedByUs(self, YES);
    wcl_clearLayersInView(self, CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds), NO, YES);
    wcl_setInputVisualState(self, YES);

    UIView *parent = self.superview;
    if (parent && CGRectGetHeight(parent.bounds) <= 130.0 && CGRectGetWidth(parent.bounds) <= CGRectGetWidth(self.bounds) + 40.0) {
        wcl_setBgClearedByUs(parent, clearBg);
        wcl_clearLayersInView(parent, CGRectGetWidth(parent.bounds), CGRectGetHeight(parent.bounds), NO, clearBg);
        wcl_setInputVisualState(parent, clearBg || enabled);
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

    [glass syncWithGlobalParams:wcl_dynamicPair(gGlassLightColor, gGlassDarkColor, wcl_chromeGlassAlpha())];
    CGRect target = CGRectInset(self.bounds, -4.0, -2.0);
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    }
    if (self.subviews.firstObject != glass) [self sendSubviewToBack:glass];
}

static void wcl_processSearchBar(UIView *searchBar) {
    if (!searchBar || CGRectIsEmpty(searchBar.bounds)) return;
    BOOL hide = (gPrefs.masterEnabled && gPrefs.searchHideBg);
    wcl_setBgClearedByUs(searchBar, hide);

    for (UIView *sub in searchBar.subviews) {
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"SearchBarBackground"] || [cls containsString:@"BarBackground"]) {
            wcl_setViewHiddenByUs(sub, hide);
        } else if (sub.subviews.count > 0) {
            for (UIView *child in sub.subviews) {
                NSString *cCls = NSStringFromClass([child class]);
                if ([cCls containsString:@"SearchBarBackground"] || [cCls containsString:@"BarBackground"] ||
                    ([child isKindOfClass:[UIImageView class]] && CGRectGetWidth(child.frame) >= CGRectGetWidth(searchBar.bounds) * 0.85)) {
                    wcl_setViewHiddenByUs(child, hide);
                } else if ([child isKindOfClass:[UITextField class]]) {
                    wcl_setBgClearedByUs(child, hide);
                    WCLLiquidCapsuleView *g = (WCLLiquidCapsuleView *)[child viewWithTag:kWCLSearchGlassTag];
                    if (hide) {
                        if (!g) {
                            g = [[WCLLiquidCapsuleView alloc] initWithFrame:child.bounds];
                            g.tag = kWCLSearchGlassTag;
                            g.capsuleMode = YES;
                            g.maxCornerRadius = 18.0;
                            g.enableShadow = NO;
                            [child insertSubview:g atIndex:0];
                        }
                        g.hidden = NO;
                        g.frame = child.bounds;
                        [g syncWithGlobalParams:wcl_dynamicPair(gGlassLightColor, gGlassDarkColor, wcl_chromeGlassAlpha())];
                        [g setNeedsLayout];
                        if (child.subviews.firstObject != g) [child sendSubviewToBack:g];
                    } else if (g) {
                        g.hidden = YES;
                    }
                }
            }
        }
    }
}

static void wcl_searchLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_searchLayout) orig_searchLayout(self, _cmd);
    wcl_processSearchBar(self);
}

static void wcl_wcSearchLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_wcSearchLayout) orig_wcSearchLayout(self, _cmd);
    wcl_processSearchBar(self);
}

#pragma mark - 4. 聊天气泡、自定义字体颜色、红包转账主题气泡、圆形头像与上下文菜单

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
static void (*orig_menuLayoutSubviews)(id, SEL) = NULL;
static void (*orig_ctxMenuLayoutSubviews)(id, SEL) = NULL;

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

static void wcl_trySetTextColorOnObject(id obj, UIColor *color, BOOL restore) {
    if (!obj) return;
    UIColor *saved = objc_getAssociatedObject(obj, &kWCLOrigTextColorKey);
    if (restore) {
        if (!saved) return;
        color = saved;
    }

    SEL getSel = NULL, setSel = NULL;
    if ([obj isKindOfClass:[UILabel class]] || [obj isKindOfClass:[UITextView class]]) {
        getSel = @selector(textColor);
        setSel = @selector(setTextColor:);
    } else {
        SEL candGet1 = sel_registerName("oTextColor");
        SEL candSet1 = sel_registerName("setOTextColor:");
        SEL candGet2 = @selector(textColor);
        SEL candSet2 = @selector(setTextColor:);
        if ([obj respondsToSelector:candSet1]) {
            getSel = [obj respondsToSelector:candGet1] ? candGet1 : NULL;
            setSel = candSet1;
        } else if ([obj respondsToSelector:candSet2]) {
            getSel = [obj respondsToSelector:candGet2] ? candGet2 : NULL;
            setSel = candSet2;
        }
    }
    if (!setSel) return;

    Method sm = class_getInstanceMethod([obj class], setSel);
    if (!sm || method_getNumberOfArguments(sm) != 3) return;
    char *argT = method_copyArgumentType(sm, 2);
    BOOL isObjArg = (argT && argT[0] == '@');
    if (argT) free(argT);
    if (!isObjArg) return;

    @try {
        if (!restore && !saved && getSel) {
            id orig = ((id (*)(id, SEL))objc_msgSend)(obj, getSel);
            if ([orig isKindOfClass:[UIColor class]]) {
                objc_setAssociatedObject(obj, &kWCLOrigTextColorKey, orig, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
        ((void (*)(id, SEL, id))objc_msgSend)(obj, setSel, color);
        if (restore) {
            objc_setAssociatedObject(obj, &kWCLOrigTextColorKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        } else if ([obj isKindOfClass:[UIView class]] && ![obj isKindOfClass:[UILabel class]]) {
            [(UIView *)obj setNeedsDisplay];
        }
    } @catch (NSException *e) {}
}

static void wcl_applyBubbleTextColors(UIView *host, BOOL isOutgoing, BOOL apply, int depth) {
    if (!host || depth > 4) return;
    UIColor *targetColor = isOutgoing
        ? wcl_dynamicPair(gBubbleOutLightText, gBubbleOutDarkText, 1.0)
        : wcl_dynamicPair(gBubbleInLightText, gBubbleInDarkText, 1.0);

    for (UIView *sub in host.subviews) {
        if (sub.tag == kWCLBubbleGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"HeadImage"] || [cls containsString:@"Avatar"] || [cls containsString:@"Time"]) continue;

        if ([sub isKindOfClass:[UILabel class]] ||
            ([sub isKindOfClass:[UITextView class]] && ![cls containsString:@"GrowText"]) ||
            [cls containsString:@"RichText"]) {
            wcl_trySetTextColorOnObject(sub, targetColor, !apply);
            continue;
        }
        wcl_applyBubbleTextColors(sub, isOutgoing, apply, depth + 1);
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
                if ([cls containsString:@"Bubble"] || [cls containsString:@"BgImage"]) return iv;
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


static void (*orig_ivSetImage)(id, SEL, id) = NULL;
static void (*orig_ivSetHiImage)(id, SEL, id) = NULL;
static void (*orig_voiceLayoutContent)(id, SEL) = NULL;

static void wcl_ivSetImage(UIImageView *self, SEL _cmd, UIImage *img) {
    if ([objc_getAssociatedObject(self, &kWCLBlockedBubbleKey) boolValue] && gPrefs.masterEnabled && gPrefs.bubbleEnabled) {
        if (img && img != wcl_clearImage()) {
            objc_setAssociatedObject(self, &kWCLOrigImgKey, img, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (orig_ivSetImage) orig_ivSetImage(self, _cmd, wcl_clearImage());
        return;
    }
    if (orig_ivSetImage) orig_ivSetImage(self, _cmd, img);
}

static void wcl_ivSetHiImage(UIImageView *self, SEL _cmd, UIImage *img) {
    if ([objc_getAssociatedObject(self, &kWCLBlockedBubbleKey) boolValue] && gPrefs.masterEnabled && gPrefs.bubbleEnabled) {
        if (img && img != wcl_clearImage()) {
            objc_setAssociatedObject(self, &kWCLOrigHiImgKey, img, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (orig_ivSetHiImage) orig_ivSetHiImage(self, _cmd, wcl_clearImage());
        return;
    }
    if (orig_ivSetHiImage) orig_ivSetHiImage(self, _cmd, img);
}

static void wcl_markNativeBubbleImageView(UIImageView *iv, BOOL block) {
    if (!iv) return;
    if (block) {
        objc_setAssociatedObject(iv, &kWCLBlockedBubbleKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        // 先保存并清理 CALayer，再替换 UIImageView.image，避免把透明占位图误保存为原图。
        wcl_setLayerVisualsForBubble(iv, YES);
        wcl_setImageClearedByUs(iv, YES);
        wcl_setBgClearedByUs(iv, YES);
        wcl_clearLayersInView(iv, CGRectGetWidth(iv.bounds), CGRectGetHeight(iv.bounds), NO, YES);
        wcl_setOpaqueByUs(iv, NO);
        if (iv.subviews.count == 0) {
            wcl_setViewHiddenByUs(iv, YES);
        } else {
            wcl_setViewHiddenByUs(iv, NO);
        }
    } else {
        objc_setAssociatedObject(iv, &kWCLBlockedBubbleKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        wcl_setViewHiddenByUs(iv, NO);
        wcl_setImageClearedByUs(iv, NO);
        wcl_setBgClearedByUs(iv, NO);
        wcl_restoreOpaqueByUs(iv);
        wcl_setLayerVisualsForBubble(iv, NO);
        wcl_clearLayersInView(iv, CGRectGetWidth(iv.bounds), CGRectGetHeight(iv.bounds), NO, NO);
    }
}

static void wcl_clearAllNativeBubbleBackgrounds(UIView *view, UIView *rootCell, CGRect bubbleFrameInRoot, int depth, BOOL clear) {
    if (!view || depth > 7) return;
    CGFloat refW = CGRectGetWidth(bubbleFrameInRoot);
    CGFloat refH = CGRectGetHeight(bubbleFrameInRoot);

    for (UIView *sub in [view.subviews copy]) {
        if (sub.tag == kWCLBubbleGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"Avatar"] || [cls containsString:@"HeadImage"] ||
            [cls containsString:@"Playing"] || [cls containsString:@"VoiceIcon"]) {
            continue;
        }

        // 确保文字控件自身不画不透明纯色底框（防止盖住玻璃出现双层气泡）
        if ([sub isKindOfClass:[UILabel class]] ||
            ([sub isKindOfClass:[UITextView class]] && ![cls containsString:@"GrowText"]) ||
            [cls containsString:@"RichText"]) {
            wcl_setBgClearedByUs(sub, clear);
            if (clear) wcl_setOpaqueByUs(sub, NO);
            else wcl_restoreOpaqueByUs(sub);
            wcl_clearLayersInView(sub, CGRectGetWidth(sub.bounds), CGRectGetHeight(sub.bounds), NO, clear);
            continue;
        }

        CGRect rectInRoot = (view == rootCell) ? sub.frame : [view convertRect:sub.frame toView:rootCell];
        BOOL matchesBubbleSize = (refW >= 28.0 && refH >= 24.0 &&
                                  CGRectIntersectsRect(rectInRoot, bubbleFrameInRoot) &&
                                  CGRectGetWidth(rectInRoot) >= refW * 0.70 &&
                                  CGRectGetHeight(rectInRoot) >= refH * 0.60);

        if ([sub isKindOfClass:[UIImageView class]]) {
            UIImageView *iv = (UIImageView *)sub;
            UIImage *candidate = objc_getAssociatedObject(iv, &kWCLOrigImgKey) ?: iv.image;
            BOOL stretchable = (candidate && !UIEdgeInsetsEqualToEdgeInsets(candidate.capInsets, UIEdgeInsetsZero));
            BOOL namedBubbleBg = ([cls containsString:@"Bubble"] || [cls containsString:@"BgImage"] ||
                                  [cls containsString:@"Background"] || [cls containsString:@"Mask"]);
            BOOL alreadyMarked = [objc_getAssociatedObject(iv, &kWCLBlockedBubbleKey) boolValue];
            CGFloat w = CGRectGetWidth(iv.bounds), h = CGRectGetHeight(iv.bounds);
            BOOL notSmallIcon = (w > 42.0 || h > 42.0);
            if ((alreadyMarked || stretchable || namedBubbleBg || (matchesBubbleSize && notSmallIcon)) && (w >= 28.0 && h >= 24.0)) {
                wcl_markNativeBubbleImageView(iv, clear);
            }
        } else if (matchesBubbleSize) {
            // 普通 UIView 气泡底板或圆角容器：清掉底色与背景图层，避免与玻璃叠加
            wcl_setBgClearedByUs(sub, clear);
            if (clear) {
                wcl_setOpaqueByUs(sub, NO);
                wcl_setLayerVisualsForBubble(sub, YES);
            } else {
                wcl_restoreOpaqueByUs(sub);
                wcl_setLayerVisualsForBubble(sub, NO);
            }
            wcl_clearLayersInView(sub, CGRectGetWidth(sub.bounds), CGRectGetHeight(sub.bounds), NO, clear);
        }

        if (sub.subviews.count > 0) {
            wcl_clearAllNativeBubbleBackgrounds(sub, rootCell, bubbleFrameInRoot, depth + 1, clear);
        }
    }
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
                @try { return ((BOOL (*)(id, SEL))objc_msgSend)(vm, senderSel); } @catch (NSException *e) {}
            }
        }
    }
    CGRect frameInCell = (container == cellView) ? bubbleFrame : [container convertRect:bubbleFrame toView:cellView];
    return ((CGRectGetWidth(cellView.bounds) - CGRectGetMaxX(frameInCell)) < CGRectGetMinX(frameInCell));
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
    if (isOutgoing || gActiveChatIsGroup || !gPrefs.masterEnabled || !gPrefs.navGlassify || gCachedOpponentAvatar) {
        return;
    }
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

static void wcl_unblockReusedViews(UIView *v, int depth) {
    if (!v || depth > 6) return;
    if ([v isKindOfClass:[UIImageView class]] && [objc_getAssociatedObject(v, &kWCLBlockedBubbleKey) boolValue]) {
        wcl_markNativeBubbleImageView((UIImageView *)v, NO);
    }
    for (UIView *sub in v.subviews) {
        wcl_unblockReusedViews(sub, depth + 1);
    }
}

static void wcl_removeExtraBubbleGlasses(UIView *v, UIView *keepGlass, int depth) {
    if (!v || depth > 5) return;
    for (UIView *sub in [v.subviews copy]) {
        if (sub.tag == kWCLBubbleGlassTag && sub != keepGlass) {
            [sub removeFromSuperview];
        } else if (sub.subviews.count > 0) {
            wcl_removeExtraBubbleGlasses(sub, keepGlass, depth + 1);
        }
    }
}

static void wcl_hideAnyLingeringGlass(UIView *cellView) {
    wcl_unblockReusedViews(cellView, 0);
    wcl_removeExtraBubbleGlasses(cellView, nil, 0);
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
    BOOL enabled = (gPrefs.masterEnabled && gPrefs.bubbleEnabled);
    BOOL bgHiddenByWeChat = (bgImg && bgImg.hidden && ![objc_getAssociatedObject(bgImg, &kWCLBlockedBubbleKey) boolValue]);
    CGRect bubbleInCell = (container == cellView) ? rawFrame : [container convertRect:rawFrame toView:cellView];

    if (!enabled || bgHiddenByWeChat || CGRectGetWidth(rawFrame) < 28.0 || CGRectGetHeight(rawFrame) < 24.0) {
        if (glass && !glass.hidden) glass.hidden = YES;
        if (!enabled) {
            wcl_clearAllNativeBubbleBackgrounds(cellView, cellView, bubbleInCell, 0, NO);
            if (bgImg) wcl_markNativeBubbleImageView(bgImg, NO);
            if (isPay) {
                if (container != cellView && CGRectGetWidth(container.bounds) <= CGRectGetWidth(cellView.bounds) * 0.90) {
                    wcl_setBgClearedByUs(container, NO);
                    wcl_restoreOpaqueByUs(container);
                    wcl_clearLayersInView(container, CGRectGetWidth(container.bounds), CGRectGetHeight(container.bounds), NO, NO);
                }
                wcl_clearPayCardBackground(container, rawFrame, 0, NO);
            }
            wcl_applyBubbleTextColors(cellView, isOutgoing, NO, 0);
        }
        return;
    }

    // 1. 彻底替换并封锁 cell 内所有原生气泡底图与背景层（文字、语音、红包、转账均无双层叠加）
    wcl_clearAllNativeBubbleBackgrounds(cellView, cellView, bubbleInCell, 0, YES);
    if (bgImg) {
        wcl_markNativeBubbleImageView(bgImg, YES);
    }

    // 清理额外可能残留的气泡玻璃视图（防 cell 复用导致重叠）
    if (glass) {
        wcl_removeExtraBubbleGlasses(cellView, glass, 0);
    } else {
        wcl_removeExtraBubbleGlasses(cellView, nil, 0);
    }

    if (isPay) {
        if (container != cellView && CGRectGetWidth(container.bounds) <= CGRectGetWidth(cellView.bounds) * 0.90) {
            wcl_setBgClearedByUs(container, YES);
            wcl_setOpaqueByUs(container, NO);
            wcl_clearLayersInView(container, CGRectGetWidth(container.bounds), CGRectGetHeight(container.bounds), NO, YES);
        }
        wcl_clearPayCardBackground(container, rawFrame, 0, YES);
        for (UIView *sub in container.subviews) {
            if (sub.tag != kWCLBubbleGlassTag && [sub isKindOfClass:[UIImageView class]] &&
                CGRectGetWidth(sub.frame) >= CGRectGetWidth(rawFrame) * 0.68 &&
                CGRectGetHeight(sub.frame) >= CGRectGetHeight(rawFrame) * 0.48) {
                wcl_markNativeBubbleImageView((UIImageView *)sub, YES);
            }
        }
    }

    wcl_applyBubbleTextColors(isPay ? container : cellView, isOutgoing, YES, 0);

    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:rawFrame];
        glass.tag = kWCLBubbleGlassTag;
        glass.capsuleMode = YES;
        glass.enableShadow = YES;
        glass.backgroundColor = [UIColor clearColor];
        glass.opaque = NO;
        [container insertSubview:glass atIndex:0];
    }
    if (glass.hidden) glass.hidden = NO;

    UIColor *tint = isOutgoing
        ? wcl_dynamicPair(gBubbleOutLightBg, gBubbleOutDarkBg, gPrefs.bubbleBgAlpha)
        : wcl_dynamicPair(gBubbleInLightBg, gBubbleInDarkBg, gPrefs.bubbleBgAlpha);
    [glass syncWithGlobalParams:tint];
    glass.maxCornerRadius = isPay ? 22.0 : 20.0;

    CGRect target = rawFrame;
    if (!usedFallback && CGRectGetWidth(target) >= 44.0) {
        if (isOutgoing) {
            target.size.width -= 3.0;
        } else {
            target.origin.x += 3.0;
            target.size.width -= 3.0;
        }
    }

    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    }
    if (container.subviews.firstObject != glass) {
        [container sendSubviewToBack:glass];
    }
}

static void wcl_voiceLayoutContent(UIView *self, SEL _cmd) {
    if (orig_voiceLayoutContent) orig_voiceLayoutContent(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_decorateContextMenu(UIView *menuView) {
    if (!menuView || CGRectIsEmpty(menuView.bounds)) return;
    if (CGRectGetWidth(menuView.bounds) < 60.0 || CGRectGetHeight(menuView.bounds) < 28.0) return;

    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[menuView viewWithTag:kWCLMenuGlassTag];
    BOOL on = (gPrefs.masterEnabled && gPrefs.menuGlassEnabled);
    if (!on) {
        if (glass) glass.hidden = YES;
        wcl_setBgClearedByUs(menuView, NO);
        return;
    }

    wcl_setBgClearedByUs(menuView, YES);
    for (UIView *sub in menuView.subviews) {
        if (sub.tag == kWCLMenuGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"Background"] || [cls containsString:@"VisualEffect"] ||
            [cls containsString:@"Platter"]) {
            if (!wcl_containsInteractiveOrInput(sub)) {
                wcl_setViewHiddenByUs(sub, YES);
            }
        }
    }

    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:menuView.bounds];
        glass.tag = kWCLMenuGlassTag;
        glass.capsuleMode = NO;
        glass.maxCornerRadius = 16.0;
        glass.enableShadow = YES;
        [menuView insertSubview:glass atIndex:0];
    }
    glass.hidden = NO;
    glass.frame = menuView.bounds;
    [glass syncWithGlobalParams:wcl_dynamicPair(gGlassLightColor, gGlassDarkColor, wcl_chromeGlassAlpha())];
    [glass setNeedsLayout];
    if (menuView.subviews.firstObject != glass) [menuView sendSubviewToBack:glass];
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
static void wcl_menuLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_menuLayoutSubviews) orig_menuLayoutSubviews(self, _cmd);
    wcl_decorateContextMenu(self);
}
static void wcl_ctxMenuLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_ctxMenuLayoutSubviews) orig_ctxMenuLayoutSubviews(self, _cmd);
    wcl_decorateContextMenu(self);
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

        SEL getSecSel = NSSelectorFromString(@"getSectionAt:");
        if ([tableMgr respondsToSelector:getSecSel]) {
            id firstSec = ((id (*)(id, SEL, NSUInteger))objc_msgSend)(tableMgr, getSecSel, 0);
            if (firstSec && [objc_getAssociatedObject(firstSec, &kWCLSectionTagKey) boolValue]) {
                return;
            }
        }

        SEL secSel = NSSelectorFromString(@"defaultSection");
        SEL cellSel = NSSelectorFromString(@"normalCellForSel:target:title:");
        SEL addCellSel = NSSelectorFromString(@"addCell:");
        SEL insertSecSel = NSSelectorFromString(@"insertSection:At:");

        if ([secCls respondsToSelector:secSel] &&
            [cellCls respondsToSelector:cellSel] &&
            [tableMgr respondsToSelector:insertSecSel]) {
            id section = ((id (*)(id, SEL))objc_msgSend)(secCls, secSel);
            id cell = ((id (*)(id, SEL, SEL, id, NSString *))objc_msgSend)(cellCls, cellSel, @selector(wcl_openSettingsFromWeChat), self, @"液态玻璃 3.1");
            if (section && cell && [section respondsToSelector:addCellSel]) {
                objc_setAssociatedObject(section, &kWCLSectionTagKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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

static void wcl_hookVoidObjMethod(const char *clsName, SEL sel, IMP newImp, IMP *origOut) {
    Class cls = NSClassFromString([NSString stringWithUTF8String:clsName]);
    if (!cls) return;
    Method m = class_getInstanceMethod(cls, sel);
    if (!m || method_getNumberOfArguments(m) != 3) return;
    char *ret = method_copyReturnType(m);
    char *arg = method_copyArgumentType(m, 2);
    BOOL ok = (ret && ret[0] == 'v' && arg && arg[0] == '@');
    if (ret) free(ret);
    if (arg) free(arg);
    if (!ok) return;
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

    // 1. 微信主页底栏：严格对齐 WeChatStyle-1.6.4 悬浮玻璃底栏 + 弹簧选中滑块
    wcl_hookVoidNoArgMethod("UITabBar", @selector(layoutSubviews), (IMP)wcl_tabLayoutSubviews, (IMP *)&orig_tabLayoutSubviews);
    wcl_hookVoidObjMethod("UITabBar", @selector(setSelectedItem:), (IMP)wcl_tabSetSelectedItem, (IMP *)&orig_tabSetSelectedItem);
    Class mmTabCls = NSClassFromString(@"MMTabBar");
    if (mmTabCls && wcl_classDefinesOwnMethod(mmTabCls, @selector(layoutSubviews))) {
        wcl_hookVoidNoArgMethod("MMTabBar", @selector(layoutSubviews), (IMP)wcl_mmTabLayoutSubviews, (IMP *)&orig_mmTabLayoutSubviews);
    }
    if (mmTabCls && wcl_classDefinesOwnMethod(mmTabCls, @selector(setSelectedItem:))) {
        wcl_hookVoidObjMethod("MMTabBar", @selector(setSelectedItem:), (IMP)wcl_mmTabSetSelectedItem, (IMP *)&orig_mmTabSetSelectedItem);
    }
    if (!mmTabCls && NSClassFromString(@"WCTabBarView")) {
        wcl_hookVoidNoArgMethod("WCTabBarView", @selector(layoutSubviews), (IMP)wcl_wcTabLayoutSubviews, (IMP *)&orig_wcTabLayoutSubviews);
    }
    Class tabButtonCls = NSClassFromString(@"UITabBarButton");
    if (tabButtonCls) {
        wcl_hookVoidNoArgMethod("UITabBarButton", @selector(layoutSubviews), (IMP)wcl_tabBtnLayoutSubviews, (IMP *)&orig_tabBtnLayoutSubviews);
    }
    Class mmTabItemCls = NSClassFromString(@"MMTabBarItemView");
    if (mmTabItemCls) {
        wcl_hookVoidNoArgMethod("MMTabBarItemView", @selector(layoutSubviews), (IMP)wcl_mmTabBtnLayoutSubviews, (IMP *)&orig_mmTabBtnLayoutSubviews);
    }

    // 2. 主页 Tab 控制器（全局背景 + 主页顶栏透明 + 顶栏渐变）
    wcl_hookVoidNoArgMethod("UINavigationBar", @selector(layoutSubviews), (IMP)wcl_navBarLayoutSubviews, (IMP *)&orig_navBarLayoutSubviews);
    wcl_hookVoidObjMethod("UINavigationBar", @selector(setBackgroundColor:), (IMP)wcl_navBarSetBgColor, (IMP *)&orig_navBarSetBgColor);
    wcl_hookVoidObjMethod("UINavigationBar", @selector(setBarTintColor:), (IMP)wcl_navBarSetBarTintColor, (IMP *)&orig_navBarSetBarTintColor);
    Class mmNavBarCls = NSClassFromString(@"MMUINavigationBar");
    if (mmNavBarCls && wcl_classDefinesOwnMethod(mmNavBarCls, @selector(layoutSubviews))) {
        wcl_hookVoidNoArgMethod("MMUINavigationBar", @selector(layoutSubviews), (IMP)wcl_mmNavBarLayoutSubviews, (IMP *)&orig_mmNavBarLayoutSubviews);
    }
    if (mmNavBarCls && wcl_classDefinesOwnMethod(mmNavBarCls, @selector(setBackgroundColor:))) {
        wcl_hookVoidObjMethod("MMUINavigationBar", @selector(setBackgroundColor:), (IMP)wcl_mmNavBarSetBgColor, (IMP *)&orig_mmNavBarSetBgColor);
    }

    Class mainVC = NSClassFromString(@"NewMainFrameViewController");
    if (mainVC) {
        wcl_hookVoidBoolMethod("NewMainFrameViewController", @selector(viewWillAppear:), (IMP)wcl_mainVCViewWillAppear, (IMP *)&orig_mainVCViewWillAppear);
        wcl_hookVoidBoolMethod("NewMainFrameViewController", @selector(viewDidAppear:), (IMP)wcl_mainVCViewDidAppear, (IMP *)&orig_mainVCViewDidAppear);
        wcl_hookVoidNoArgMethod("NewMainFrameViewController", @selector(viewDidLayoutSubviews), (IMP)wcl_mainVCViewDidLayout, (IMP *)&orig_mainVCViewDidLayout);
        wcl_hookVoidBoolMethod("NewMainFrameViewController", @selector(viewWillDisappear:), (IMP)wcl_mainVCViewWillDisappear, (IMP *)&orig_mainVCViewWillDisappear);
    }
    Class contactsVC = NSClassFromString(@"ContactsViewController");
    if (contactsVC) {
        wcl_hookVoidBoolMethod("ContactsViewController", @selector(viewWillAppear:), (IMP)wcl_contactsVCViewWillAppear, (IMP *)&orig_contactsVCViewWillAppear);
        wcl_hookVoidBoolMethod("ContactsViewController", @selector(viewDidAppear:), (IMP)wcl_contactsVCViewDidAppear, (IMP *)&orig_contactsVCViewDidAppear);
        wcl_hookVoidNoArgMethod("ContactsViewController", @selector(viewDidLayoutSubviews), (IMP)wcl_contactsVCViewDidLayout, (IMP *)&orig_contactsVCViewDidLayout);
        wcl_hookVoidBoolMethod("ContactsViewController", @selector(viewWillDisappear:), (IMP)wcl_contactsVCViewWillDisappear, (IMP *)&orig_contactsVCViewWillDisappear);
    }
    Class findVC = NSClassFromString(@"FindFriendEntryViewController");
    if (findVC) {
        wcl_hookVoidBoolMethod("FindFriendEntryViewController", @selector(viewWillAppear:), (IMP)wcl_findVCViewWillAppear, (IMP *)&orig_findVCViewWillAppear);
        wcl_hookVoidBoolMethod("FindFriendEntryViewController", @selector(viewDidAppear:), (IMP)wcl_findVCViewDidAppear, (IMP *)&orig_findVCViewDidAppear);
        wcl_hookVoidNoArgMethod("FindFriendEntryViewController", @selector(viewDidLayoutSubviews), (IMP)wcl_findVCViewDidLayout, (IMP *)&orig_findVCViewDidLayout);
        wcl_hookVoidBoolMethod("FindFriendEntryViewController", @selector(viewWillDisappear:), (IMP)wcl_findVCViewWillDisappear, (IMP *)&orig_findVCViewWillDisappear);
    }
    Class moreVC = NSClassFromString(@"MoreViewController");
    if (moreVC) {
        wcl_hookVoidBoolMethod("MoreViewController", @selector(viewWillAppear:), (IMP)wcl_moreVCViewWillAppear, (IMP *)&orig_moreVCViewWillAppear);
        wcl_hookVoidBoolMethod("MoreViewController", @selector(viewDidAppear:), (IMP)wcl_moreVCViewDidAppear, (IMP *)&orig_moreVCViewDidAppear);
        wcl_hookVoidNoArgMethod("MoreViewController", @selector(viewDidLayoutSubviews), (IMP)wcl_moreVCViewDidLayout, (IMP *)&orig_moreVCViewDidLayout);
        wcl_hookVoidBoolMethod("MoreViewController", @selector(viewWillDisappear:), (IMP)wcl_moreVCViewWillDisappear, (IMP *)&orig_moreVCViewWillDisappear);
    }

    // 3. 聊天窗口全屏透明 + 顶栏(隐藏/渐变/居中头像昵称胶囊)
    Class chatVCCls = NSClassFromString(@"BaseMsgContentViewController");
    if (chatVCCls) {
        wcl_hookVoidNoArgMethod("BaseMsgContentViewController", @selector(viewDidLoad), (IMP)wcl_chatViewDidLoad, (IMP *)&orig_chatViewDidLoad);
        wcl_hookVoidBoolMethod("BaseMsgContentViewController", @selector(viewWillAppear:), (IMP)wcl_chatViewWillAppear, (IMP *)&orig_chatViewWillAppear);
        wcl_hookVoidBoolMethod("BaseMsgContentViewController", @selector(viewDidAppear:), (IMP)wcl_chatViewDidAppear, (IMP *)&orig_chatViewDidAppear);
        wcl_hookVoidNoArgMethod("BaseMsgContentViewController", @selector(viewDidLayoutSubviews), (IMP)wcl_chatViewDidLayout, (IMP *)&orig_chatViewDidLayout);
        wcl_hookVoidBoolMethod("BaseMsgContentViewController", @selector(viewWillDisappear:), (IMP)wcl_chatViewWillDisappear, (IMP *)&orig_chatViewWillDisappear);
    }

    // 4. 聊天输入框底栏透明（不挂 addSubview:，防止初始化阶段误隐藏）与搜索框
    Class barCls = NSClassFromString(@"InputToolViewBar");
    Class toolCls = NSClassFromString(@"MMInputToolView");
    if (barCls) {
        wcl_hookVoidNoArgMethod("InputToolViewBar", @selector(layoutSubviews), (IMP)wcl_inputBarLayoutSubviews, (IMP *)&orig_inputBarLayout);
        wcl_hookVoidObjMethod("InputToolViewBar", @selector(setBackgroundColor:), (IMP)wcl_inputBarSetBg, (IMP *)&orig_inputBarSetBg);
    }
    if (toolCls && (!barCls || ![toolCls isSubclassOfClass:barCls])) {
        wcl_hookVoidNoArgMethod("MMInputToolView", @selector(layoutSubviews), (IMP)wcl_inputToolLayoutSubviews, (IMP *)&orig_inputToolLayout);
        wcl_hookVoidObjMethod("MMInputToolView", @selector(setBackgroundColor:), (IMP)wcl_inputToolSetBg, (IMP *)&orig_inputToolSetBg);
    }
    wcl_hookVoidNoArgMethod("MMGrowTextView", @selector(layoutSubviews), (IMP)wcl_growLayoutSubviews, (IMP *)&orig_growLayout);

    wcl_hookVoidNoArgMethod("UISearchBar", @selector(layoutSubviews), (IMP)wcl_searchLayoutSubviews, (IMP *)&orig_searchLayout);
    Class wcSearchCls = NSClassFromString(@"WCSearchBar");
    if (wcSearchCls && wcl_classDefinesOwnMethod(wcSearchCls, @selector(layoutSubviews))) {
        wcl_hookVoidNoArgMethod("WCSearchBar", @selector(layoutSubviews), (IMP)wcl_wcSearchLayoutSubviews, (IMP *)&orig_wcSearchLayout);
    }

    // 5. 聊天气泡、自定义字体颜色、语音/红包/转账主题气泡与上下文菜单
    wcl_hookVoidObjMethod("UIImageView", @selector(setImage:), (IMP)wcl_ivSetImage, (IMP *)&orig_ivSetImage);
    wcl_hookVoidObjMethod("UIImageView", @selector(setHighlightedImage:), (IMP)wcl_ivSetHiImage, (IMP *)&orig_ivSetHiImage);

    SEL layoutContentSel = NSSelectorFromString(@"layoutContentView");
    wcl_hookVoidNoArgMethod("CommonMessageCellView", @selector(layoutSubviews), (IMP)wcl_msgLayoutSubviews, (IMP *)&orig_msgLayoutSubviews);
    wcl_hookVoidNoArgMethod("CommonMessageCellView", layoutContentSel, (IMP)wcl_msgLayoutContent, (IMP *)&orig_msgLayoutContent);
    wcl_hookVoidNoArgMethod("CommonMessageCellView", NSSelectorFromString(@"updateBgImageView"), (IMP)wcl_msgUpdateBgImage, (IMP *)&orig_msgUpdateBgImage);
    wcl_hookVoidNoArgMethod("CommonMessageCellView", NSSelectorFromString(@"updateStatus"), (IMP)wcl_msgUpdateStatus, (IMP *)&orig_msgUpdateStatus);

    Class txtCls = NSClassFromString(@"TextMessageCellView");
    if (txtCls && wcl_classDefinesOwnMethod(txtCls, layoutContentSel)) {
        wcl_hookVoidNoArgMethod("TextMessageCellView", layoutContentSel, (IMP)wcl_textLayoutContent, (IMP *)&orig_textLayoutContent);
    }
    Class voiceCls = NSClassFromString(@"VoiceMessageCellView");
    if (voiceCls && wcl_classDefinesOwnMethod(voiceCls, layoutContentSel)) {
        wcl_hookVoidNoArgMethod("VoiceMessageCellView", layoutContentSel, (IMP)wcl_voiceLayoutContent, (IMP *)&orig_voiceLayoutContent);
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

    Class mmMenuCls = NSClassFromString(@"MMMenuContentView");
    if (mmMenuCls) {
        wcl_hookVoidNoArgMethod("MMMenuContentView", @selector(layoutSubviews), (IMP)wcl_menuLayoutSubviews, (IMP *)&orig_menuLayoutSubviews);
    }
    Class ctxPlatterCls = NSClassFromString(@"_UIContextMenuPlatterView");
    if (ctxPlatterCls) {
        wcl_hookVoidNoArgMethod("_UIContextMenuPlatterView", @selector(layoutSubviews), (IMP)wcl_ctxMenuLayoutSubviews, (IMP *)&orig_ctxMenuLayoutSubviews);
    }

    // 6. 微信原生设置页入口
    Class settingCls = NSClassFromString(@"NewSettingViewController");
    if (settingCls) {
        class_addMethod(settingCls, @selector(wcl_openSettingsFromWeChat), (IMP)wcl_openSettingsFromWeChat, "v@:");
        wcl_hookVoidNoArgMethod("NewSettingViewController", NSSelectorFromString(@"reloadTableData"), (IMP)wcl_reloadTableData, (IMP *)&orig_reloadTableData);
    }
}
