#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#import <stdlib.h>

// LiquidGlass 3.3 — 悬浮椭圆底栏 (原背景透明 + 修复双排底栏 + 顶栏遮罩透明 + 全页面切换动画)，保留其余全部功能。
// Build-154 (白雾版+全局动画) | 作者：loveyoudwg 淡

#ifndef WCL_BUILD_NUMBER
#define WCL_BUILD_NUMBER "154"
#endif
#define WCL_VERSION_SUBTITLE "tweak-v16-白雾版  build-" WCL_BUILD_NUMBER "  作者：loveyoudwg 淡"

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

#pragma mark - Preference Keys (液态玻璃 3.3)

// 界面总开关 & 液态玻璃核心参数
static NSString *const kWCLMasterEnabledKey       = @"WCL2_Master_Enabled";
static NSString *const kWCLTransparentModeKey     = @"WCL2_TransparentMode";
static NSString *const kWCLGlassLightColorKey     = @"WCL2_GlassLightColor";
static NSString *const kWCLGlassDarkColorKey      = @"WCL2_GlassDarkColor";
static NSString *const kWCLGlassColorAlphaKey     = @"WCL2_GlassColorAlpha";
static NSString *const kWCLGlassRefractionKey     = @"WCL2_GlassRefraction";
static NSString *const kWCLGlassBlurRadiusKey     = @"WCL2_GlassBlurRadius";

// 聊天界面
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

// 其他设置
static NSString *const kWCLGlobalBgEnabledKey     = @"WCL2_GlobalBg_Enabled";
static NSString *const kWCLNavHideBgKey           = @"WCL2_Nav_HideBg";
static NSString *const kWCLNavGradientKey         = @"WCL2_Nav_Gradient";
static NSString *const kWCLNavGlassifyKey         = @"WCL2_Nav_Glassify";
static NSString *const kWCLSearchHideBgKey        = @"WCL2_Search_HideBg";
static NSString *const kWCLMeshEnabledKey         = @"WCL2_MeshRefract_Enabled";
static NSString *const kWCLPageAnimModeKey        = @"WCL2_PageAnim_Mode"; // 0=关闭, 1=淡入淡出(默认), 2=翻书

// 全局消息/列表动画 (移植自 GlobalAnimation.dylib)
static NSString *const kWCLMsgAnimEnabledKey      = @"WCL2_MsgAnim_Enabled";
static NSString *const kWCLMsgAnimOnlyChatKey     = @"WCL2_MsgAnim_OnlyChat";
static NSString *const kWCLMsgAnimTypeKey         = @"WCL2_MsgAnim_Type";     // 0=淡入 1=滑入 2=缩放 3=侧滑 4=旋转 5=弹跳 6=左滑 7=翻转
static NSString *const kWCLMsgAnimDurationKey     = @"WCL2_MsgAnim_Duration"; // 0.15 ~ 1.00

static NSString *const kWCLSettingsChangedNote    = @"WCLiquidGlass2SettingsDidChange";

// View Tags
static const NSInteger kWCDFloatingBarTag    = 0x57434409;
static const NSInteger kWCDSelectionLensTag  = 0x5743440A;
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
static const NSInteger kWCLPlusMenuGlassTag  = 952732;
static const NSInteger kWCLVoiceTransGlassTag = 952734;
static const NSInteger kWCLChatFogBgTag       = 952735;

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
static char kWCLOrigImgKey;
static char kWCLOrigHiImgKey;
static char kWCLOrigBgColorKey;
static char kWCLOrigTextColorKey;
static char kWCLHiddenLayerKey;
static char kWCLOrigLayerBgKey;
static char kWCLNavItemOrigStdAppKey;
static char kWCLNavItemOrigScrollAppKey;
static char kWCLNavItemOrigCompactAppKey;
static char kWCLNavBarBusyKey;
static char kWCLTabLongPressInitKey;
static char kWCDTabAppearanceKey;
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
static char kWCLElasticHookedKey;
static char kWCLMsgAnimLastSecKey;
static char kWCLMsgAnimDoneKey;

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
    CGFloat refractionValue;   // 0.00 ~ 40.00
    CGFloat blurRadius;        // 0.00 ~ 20.00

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
    NSInteger pageAnimMode;    // 0=关闭, 1=淡入淡出, 2=翻书

    BOOL msgAnimEnabled;
    BOOL msgAnimOnlyChat;
    NSInteger msgAnimType;
    CGFloat msgAnimDuration;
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

    gPrefs.globalBgEnabled    = NO;
    gPrefs.navHideBg          = wcl_udBool(ud, kWCLNavHideBgKey, YES);
    gPrefs.navGradient        = wcl_udBool(ud, kWCLNavGradientKey, NO);
    gPrefs.navGlassify        = wcl_udBool(ud, kWCLNavGlassifyKey, YES);
    gPrefs.searchHideBg       = wcl_udBool(ud, kWCLSearchHideBgKey, YES);
    gPrefs.meshEnabled        = wcl_udBool(ud, kWCLMeshEnabledKey, NO);
    gPrefs.pageAnimMode       = ([ud objectForKey:kWCLPageAnimModeKey] == nil) ? 1 : [ud integerForKey:kWCLPageAnimModeKey];

    gPrefs.msgAnimEnabled     = wcl_udBool(ud, kWCLMsgAnimEnabledKey, YES);
    gPrefs.msgAnimOnlyChat    = wcl_udBool(ud, kWCLMsgAnimOnlyChatKey, YES);
    gPrefs.msgAnimType        = ([ud objectForKey:kWCLMsgAnimTypeKey] == nil) ? 1 : [ud integerForKey:kWCLMsgAnimTypeKey];
    gPrefs.msgAnimDuration    = wcl_udFloat(ud, kWCLMsgAnimDurationKey, 0.35);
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
        kWCLBubbleEnabledKey, kWCLBubbleInLightBgKey, kWCLBubbleInDarkBgKey,
        kWCLBubbleOutLightBgKey, kWCLBubbleOutDarkBgKey, kWCLBubbleBgAlphaKey,
        kWCLBubbleInLightTextKey, kWCLBubbleInDarkTextKey, kWCLBubbleOutLightTextKey, kWCLBubbleOutDarkTextKey,
        kWCLInputHideBgKey, kWCLInputGlassifyKey, kWCLMenuGlassEnabledKey,
        kWCLGlobalBgEnabledKey, kWCLNavHideBgKey, kWCLNavGradientKey, kWCLNavGlassifyKey,
        kWCLSearchHideBgKey, kWCLMeshEnabledKey, kWCLPageAnimModeKey,
        kWCLMsgAnimEnabledKey, kWCLMsgAnimOnlyChatKey, kWCLMsgAnimTypeKey, kWCLMsgAnimDurationKey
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

#pragma mark - Cached Safe Mesh Refraction Builder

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
    // 参考 YanAndFish/liquid-glass (flatAreaScale=0.64, edgeHardness=0.5) 与 rdev/liquid-glass-react：
    // 中心约 64% 保持光学平坦清透（不糊字），折射位移集中在厚透镜边缘环
    CGFloat bevel = MIN(MIN(hx, hy) * 0.36, MAX(11.0, R * 0.58));
    CGFloat maxShiftPx = 24.0 * qStrength;
    CGFloat centerMag = 0.018 * qStrength;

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

            CGFloat su = 0.5 + (u - 0.5) * (1.0 - centerMag);
            CGFloat sv = 0.5 + (v - 0.5) * (1.0 - centerMag);

            if (distToEdge < bevel) {
                CGFloat t = 1.0 - (distToEdge / MAX(bevel, 1.0));
                CGFloat curve = pow(t, 1.85);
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

// 专用于底栏悬浮镜片：中央凸透镜放大 + 圆边强折射（参考 bilalgursen/liquid-glass 光学曲线）
static id wcl_cachedLensRefractionMeshForSize(CGFloat strength, CGSize size, CGFloat cornerRadius) {
    if (strength <= 0.01 || size.width < 12.0 || size.height < 12.0) return nil;
    NSInteger sBucket = (NSInteger)lround(MAX(0.0, MIN(1.0, strength)) * 20.0);
    if (sBucket <= 0) return nil;

    CGFloat aspect = MAX(0.35, MIN(10.0, size.width / MAX(size.height, 1.0)));
    NSInteger aBucket = (NSInteger)lround(aspect * 4.0);
    CGFloat rRatio = MAX(0.10, MIN(0.50, cornerRadius / MAX(MIN(size.width, size.height), 1.0)));
    NSInteger rBucket = (NSInteger)lround(rRatio * 10.0);
    NSNumber *cacheKey = @((2 << 24) | (sBucket << 16) | (aBucket << 8) | rBucket);

    static NSMutableDictionary<NSNumber *, id> *lensCache = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ lensCache = [NSMutableDictionary dictionary]; });

    id existing = nil;
    @synchronized (lensCache) { existing = lensCache[cacheKey]; }
    if (existing) return existing;

    static const CGFloat kU[21] = {
        0.000, 0.012, 0.028, 0.050, 0.080, 0.120, 0.175, 0.255, 0.365, 0.435,
        0.500,
        0.565, 0.635, 0.745, 0.825, 0.880, 0.920, 0.950, 0.972, 0.988, 1.000
    };
    static const CGFloat kV[15] = {
        0.000, 0.016, 0.040, 0.075, 0.120, 0.195, 0.330,
        0.500,
        0.670, 0.805, 0.880, 0.925, 0.960, 0.984, 1.000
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
    // 液态玻璃全边缘折射镜片网格（参考图二）：
    // 折射环完整铺满滑块上下左右边缘，让底栏边界与相邻图标沿整个滑块外轮廓自然折弯
    CGFloat bevel = MIN(MIN(hx, hy) * 0.28, MAX(11.0, R * 0.42));
    CGFloat maxShiftX = 34.0 * qStrength;
    CGFloat maxShiftY = 26.0 * qStrength;
    CGFloat centerMag = 0.05 * qStrength;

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

            // 中央柔和凸透镜放大，保持图标与文字清晰
            CGFloat su = 0.5 + (u - 0.5) * (1.0 - centerMag);
            CGFloat sv = 0.5 + (v - 0.5) * (1.0 - centerMag);

            // 全周紧贴上下左右边缘的高折射环（折射贴边展开，不往中间缩）
            if (distToEdge < bevel) {
                CGFloat t = 1.0 - (distToEdge / MAX(bevel, 1.0));
                CGFloat curve = pow(t, 1.55);
                su -= (nx * curve * maxShiftX) / MAX(W, 1.0);
                sv -= (ny * curve * maxShiftY) / MAX(H, 1.0);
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
        @synchronized (lensCache) {
            id raced = lensCache[cacheKey];
            if (raced) return raced;
            if (lensCache.count > 64) [lensCache removeAllObjects];
            lensCache[cacheKey] = mesh;
        }
    }
    return mesh;
}

// 专用于底栏悬浮滑块水滴镜片（iOS 26 液态玻璃质感）：
// 高精度 24x18 网格，中央凸透镜清晰放大，左右圆弧强折射包裹相邻图标，上下边缘全幅折射底栏边界且无图标重影
static id wcl_cachedTabLensDropletMeshForSize(CGFloat strength, CGSize size, CGFloat cornerRadius) {
    if (strength <= 0.01 || size.width < 12.0 || size.height < 12.0) return nil;
    NSInteger sBucket = (NSInteger)lround(MAX(0.0, MIN(1.0, strength)) * 20.0);
    if (sBucket <= 0) return nil;

    CGFloat aspect = MAX(0.35, MIN(10.0, size.width / MAX(size.height, 1.0)));
    NSInteger aBucket = (NSInteger)lround(aspect * 4.0);
    CGFloat rRatio = MAX(0.10, MIN(0.50, cornerRadius / MAX(MIN(size.width, size.height), 1.0)));
    NSInteger rBucket = (NSInteger)lround(rRatio * 10.0);
    NSNumber *cacheKey = @((3 << 24) | (sBucket << 16) | (aBucket << 8) | rBucket);

    static NSMutableDictionary<NSNumber *, id> *dropletCache = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ dropletCache = [NSMutableDictionary dictionary]; });

    id existing = nil;
    @synchronized (dropletCache) { existing = dropletCache[cacheKey]; }
    if (existing) return existing;

    static const CGFloat kU[25] = {
        0.000, 0.010, 0.022, 0.038, 0.060, 0.088, 0.125, 0.175, 0.235, 0.310, 0.390, 0.445,
        0.500,
        0.555, 0.610, 0.690, 0.765, 0.825, 0.875, 0.912, 0.940, 0.962, 0.978, 0.990, 1.000
    };
    static const CGFloat kV[19] = {
        0.000, 0.012, 0.028, 0.048, 0.075, 0.110, 0.160, 0.240, 0.360,
        0.500,
        0.640, 0.760, 0.840, 0.890, 0.925, 0.952, 0.972, 0.988, 1.000
    };
    const int cols = 24;
    const int rows = 18;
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

    // 还原视频清透浮起玻璃块折射：中心清澈微放大，左右圆弧干净折射折弯，上下边缘柔和贴边
    CGFloat bevelX = MIN(hx * 0.34, MAX(12.0, R * 0.48));
    CGFloat bevelY = MIN(hy * 0.24, MAX(10.0, R * 0.34));
    CGFloat maxShiftX = 28.0 * qStrength;
    CGFloat maxShiftY = 14.0 * qStrength;
    CGFloat centerMag = 0.045 * qStrength;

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

            // 中央凸透镜放大
            CGFloat su = 0.5 + (u - 0.5) * (1.0 - centerMag);
            CGFloat sv = 0.5 + (v - 0.5) * (1.0 - centerMag);

            // 左右圆弧强折射（水滴包裹相邻图标与文字）
            if (fabs(nx) > 0.001 && distToEdge < bevelX) {
                CGFloat tx = 1.0 - (distToEdge / MAX(bevelX, 1.0));
                CGFloat curveX = pow(tx, 1.45);
                su -= (nx * curveX * maxShiftX) / MAX(W, 1.0);
            }
            // 上下边缘贴边折射（底栏上下边沿水滴边缘自然折弯，不拉出中心图标重影）
            if (fabs(ny) > 0.001 && distToEdge < bevelY) {
                CGFloat ty = 1.0 - (distToEdge / MAX(bevelY, 1.0));
                CGFloat curveY = pow(ty, 1.65);
                sv -= (ny * curveY * maxShiftY) / MAX(H, 1.0);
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
        @synchronized (dropletCache) {
            id raced = dropletCache[cacheKey];
            if (raced) return raced;
            if (dropletCache.count > 64) [dropletCache removeAllObjects];
            dropletCache[cacheKey] = mesh;
        }
    }
    return mesh;
}

#pragma mark - View B: WCLLiquidCapsuleView (CABackdropLayer + 弯月折射)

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

typedef NS_ENUM(NSInteger, WCLBubbleSegment) {
    WCLBubbleSegmentSingle = 0, // 普通完整气泡
    WCLBubbleSegmentTop    = 1, // 长消息上段（仅上方圆角，底部无缝）
    WCLBubbleSegmentMiddle = 2, // 长消息中段（上下均无缝）
    WCLBubbleSegmentBottom = 3  // 长消息下段（仅下方圆角，顶部无缝）
};

@interface WCLLiquidCapsuleView : UIView
@property (nonatomic, strong) CALayer *clipLayer;
@property (nonatomic, strong) CALayer *backdropLayer;
@property (nonatomic, strong) UIVisualEffectView *fallbackBlurView;
@property (nonatomic, strong) CALayer *tintOverlayLayer;
@property (nonatomic, strong) CAGradientLayer *topGlossLayer;
@property (nonatomic, strong) CAGradientLayer *bottomShadeLayer;
@property (nonatomic, strong) CAShapeLayer *cornerGlossLayer;
@property (nonatomic, strong) CAGradientLayer *directionalGlossLayer;
@property (nonatomic, strong) CAGradientLayer *rimHighlightLayer;
@property (nonatomic, strong) CAShapeLayer *rimHighlightMask;
@property (nonatomic, strong) CAGradientLayer *chromaticRimLayer;
@property (nonatomic, strong) CAShapeLayer *chromaticRimMask;
@property (nonatomic, assign) BOOL lensClearCenterMode;
@property (nonatomic, assign) CGFloat highlightShift;

@property (nonatomic, assign) BOOL capsuleMode;
@property (nonatomic, assign) CGFloat maxCornerRadius;
@property (nonatomic, assign) CGFloat refractionNorm;
@property (nonatomic, assign) CGFloat blurRadius;
@property (nonatomic, assign) BOOL transparentMode;
@property (nonatomic, assign) BOOL meshEnabled;
@property (nonatomic, assign) BOOL enableShadow;
@property (nonatomic, assign) WCLBubbleSegment segmentMode;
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
@property (nonatomic, assign) WCLBubbleSegment appliedSegmentMode;
@property (nonatomic, assign) BOOL filtersPrepared;

- (void)syncWithGlobalParams:(UIColor *)tintColor;
- (void)refreshOpticalLayers;
- (void)applyBackdropEffectsIfNeeded;
- (void)setHighlightShift:(CGFloat)shift;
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
        _segmentMode = WCLBubbleSegmentSingle;

        _appliedBounds = CGRectNull;
        _appliedRadius = -1.0;
        _appliedRefract = -1.0;
        _appliedBlur = -1.0;
        _appliedTransMode = YES;
        _appliedMeshStrength = -1.0;
        _appliedMeshSize = CGSizeZero;
        _appliedMeshState = NO;
        _appliedShadow = NO;
        _appliedSegmentMode = (WCLBubbleSegment)-1;
        _filtersPrepared = NO;

        CGFloat screenScale = MAX([UIScreen mainScreen].scale, 2.0);
        _clipLayer = [CALayer layer];
        _clipLayer.masksToBounds = YES;
        _clipLayer.cornerCurve = kCACornerCurveCircular;
        _clipLayer.contentsScale = screenScale;
        [self.layer addSublayer:_clipLayer];

        Class backdropCls = NSClassFromString(@"CABackdropLayer");
        if (backdropCls) {
            @try {
                CALayer *bd = [[backdropCls alloc] init];
                if ([bd isKindOfClass:[CALayer class]]) {
                    bd.masksToBounds = YES;
                    bd.cornerCurve = kCACornerCurveCircular;
                    bd.allowsEdgeAntialiasing = YES;
                    bd.contentsScale = screenScale;
                    bd.rasterizationScale = screenScale;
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
            _fallbackBlurView.layer.cornerCurve = kCACornerCurveCircular;
            [self addSubview:_fallbackBlurView];
            [_clipLayer removeFromSuperlayer];
            [_fallbackBlurView.contentView.layer addSublayer:_clipLayer];
        }

        _tintOverlayLayer = [CALayer layer];
        [_clipLayer addSublayer:_tintOverlayLayer];

        _topGlossLayer = [CAGradientLayer layer];
        _topGlossLayer.locations = @[@0.0, @0.30, @1.0];
        _topGlossLayer.startPoint = CGPointMake(0.5, 0.0);
        _topGlossLayer.endPoint = CGPointMake(0.5, 0.50);
        [_clipLayer addSublayer:_topGlossLayer];

        _bottomShadeLayer = [CAGradientLayer layer];
        _bottomShadeLayer.locations = @[@0.0, @0.78, @1.0];
        _bottomShadeLayer.startPoint = CGPointMake(0.5, 0.65);
        _bottomShadeLayer.endPoint = CGPointMake(0.5, 1.0);
        [_clipLayer addSublayer:_bottomShadeLayer];

        _cornerGlossLayer = [CAShapeLayer layer];
        _cornerGlossLayer.fillColor = [UIColor clearColor].CGColor;
        _cornerGlossLayer.lineCap = kCALineCapRound;
        _cornerGlossLayer.shadowColor = [UIColor whiteColor].CGColor;
        _cornerGlossLayer.shadowOffset = CGSizeZero;
        _cornerGlossLayer.contentsScale = [UIScreen mainScreen].scale;
        [_clipLayer addSublayer:_cornerGlossLayer];

        _directionalGlossLayer = [CAGradientLayer layer];
        _directionalGlossLayer.type = kCAGradientLayerAxial;
        _directionalGlossLayer.startPoint = CGPointMake(0.0, 0.5);
        _directionalGlossLayer.endPoint = CGPointMake(1.0, 0.5);
        _directionalGlossLayer.locations = @[@0.0, @0.35, @0.5, @0.65, @1.0];
        _directionalGlossLayer.hidden = YES;
        [_clipLayer addSublayer:_directionalGlossLayer];

        // 参考 YanAndFish/liquid-glass (edgeHighlightAngle = 135°): 左上-右下对角厚透镜高光边
        _rimHighlightLayer = [CAGradientLayer layer];
        _rimHighlightLayer.startPoint = CGPointMake(0.0, 0.0);
        _rimHighlightLayer.endPoint = CGPointMake(1.0, 1.0);
        _rimHighlightLayer.locations = @[@0.0, @0.26, @0.50, @0.74, @1.0];
        _rimHighlightLayer.contentsScale = screenScale;
        _rimHighlightMask = [CAShapeLayer layer];
        _rimHighlightMask.fillColor = [UIColor clearColor].CGColor;
        _rimHighlightMask.strokeColor = [UIColor whiteColor].CGColor;
        _rimHighlightMask.contentsScale = screenScale;
        _rimHighlightLayer.mask = _rimHighlightMask;
        [_clipLayer addSublayer:_rimHighlightLayer];

        // 参考 rdev/liquid-glass-react (aberrationIntensity=2) & YanAndFish (edgeAberrationIntensity=1.7):
        // 极细边缘棱镜色散环（冷青-柔紫微折射，绝不污染中心清透度）
        _chromaticRimLayer = [CAGradientLayer layer];
        _chromaticRimLayer.startPoint = CGPointMake(1.0, 0.0);
        _chromaticRimLayer.endPoint = CGPointMake(0.0, 1.0);
        _chromaticRimLayer.locations = @[@0.0, @0.32, @0.50, @0.68, @1.0];
        _chromaticRimLayer.contentsScale = screenScale;
        _chromaticRimMask = [CAShapeLayer layer];
        _chromaticRimMask.fillColor = [UIColor clearColor].CGColor;
        _chromaticRimMask.strokeColor = [UIColor whiteColor].CGColor;
        _chromaticRimMask.contentsScale = screenScale;
        _chromaticRimLayer.mask = _chromaticRimMask;
        [_clipLayer addSublayer:_chromaticRimLayer];

        [self refreshOpticalLayers];
    }
    return self;
}

- (void)setLensClearCenterMode:(BOOL)lensClearCenterMode {
    if (_lensClearCenterMode != lensClearCenterMode) {
        _lensClearCenterMode = lensClearCenterMode;
        self.filtersPrepared = NO;
        self.appliedMeshState = NO;
        self.directionalGlossLayer.hidden = !lensClearCenterMode;
        [self refreshOpticalLayers];
    }
}

- (void)setHighlightShift:(CGFloat)shift {
    CGFloat clamped = MAX(-1.0, MIN(1.0, shift));
    _highlightShift = clamped;
    BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    CGFloat peakAlpha = (dark ? 0.45 : 0.72) * (0.35 + 0.65 * fabs(clamped));
    CGFloat center = 0.5 + clamped * 0.36;
    // 细高光带随方向移动
    CGFloat lo = MAX(0.02, center - 0.13);
    CGFloat hi = MIN(0.98, center + 0.13);

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.directionalGlossLayer.hidden = !self.lensClearCenterMode;
    self.directionalGlossLayer.locations = @[@0.0, @(lo), @(center), @(hi), @1.0];
    self.directionalGlossLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:peakAlpha * 0.15].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:peakAlpha].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:peakAlpha * 0.15].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];
    [CATransaction commit];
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
    BOOL isInputGlass = (self.tag == kWCLInputGlassTag);
    BOOL chatGlass = (self.tag == kWCLBubbleGlassTag || self.tag == kWCLVoiceTransGlassTag || isInputGlass || self.tag == kWCLChatBtnTag);
    CGFloat norm = wcl_normalizedRefraction();
    self.refractionNorm = chatGlass ? MAX(0.68, norm) : MAX(0.50, norm);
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
    CGFloat r = MAX(0.30, MIN(1.0, self.refractionNorm));
    BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    CGFloat scale = MAX([UIScreen mainScreen].scale, 2.0);

    BOOL isInputGlass = (self.tag == kWCLInputGlassTag);
    CGFloat topAlpha = self.lensClearCenterMode
        ? (dark ? 0.05 : 0.09) * r
        : (dark ? (isInputGlass ? 0.16 : 0.10) : (isInputGlass ? 0.30 : 0.22)) * r;
    CGFloat botShade = self.lensClearCenterMode
        ? (dark ? 0.08 : 0.03)
        : (dark ? (isInputGlass ? 0.22 : 0.16) : (isInputGlass ? 0.09 : 0.06));
    CGFloat arcAlpha = (dark ? 0.42 : 0.82) * r;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.topGlossLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha * 0.25].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];
    self.bottomShadeLayer.colors = @[
        (id)[UIColor colorWithWhite:0.0 alpha:0.0].CGColor,
        (id)[UIColor colorWithWhite:0.0 alpha:botShade * 0.35].CGColor,
        (id)[UIColor colorWithWhite:0.0 alpha:botShade].CGColor
    ];

    self.cornerGlossLayer.strokeColor = [UIColor colorWithWhite:1.0 alpha:arcAlpha].CGColor;
    self.cornerGlossLayer.lineWidth = 2.0;
    self.cornerGlossLayer.shadowOpacity = (float)MIN(1.0, (dark ? 0.55 : 0.95) * r);
    self.cornerGlossLayer.shadowRadius = 3.0;

    // 基础极细玻璃轮廓
    if (self.lensClearCenterMode) {
        self.clipLayer.borderColor = dark
            ? [UIColor colorWithWhite:1.0 alpha:0.28].CGColor
            : [UIColor colorWithWhite:1.0 alpha:0.65].CGColor;
        self.clipLayer.borderWidth = 1.2 / scale;
    } else {
        self.clipLayer.borderColor = dark
            ? [UIColor colorWithWhite:1.0 alpha:0.16].CGColor
            : [UIColor colorWithWhite:0.78 alpha:0.42].CGColor;
        self.clipLayer.borderWidth = 1.0 / scale;
    }

    // 135° 对角边缘高光（左上与右下角最亮，中段通透）
    CGFloat rimPeak = (dark ? 0.68 : 0.94) * (self.lensClearCenterMode ? 1.0 : (0.72 + 0.28 * r));
    CGFloat rimMid  = (dark ? 0.12 : 0.22) * r;
    self.rimHighlightLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:rimPeak].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:rimMid].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:rimMid * 0.35].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:rimMid * 1.15].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:rimPeak * 0.82].CGColor
    ];

    // 棱镜边缘色散（冷青 -> 透明 -> 柔紫，强化红圈镜片内折射高光）
    CGFloat abAlpha = (dark ? 0.34 : (self.lensClearCenterMode ? 0.52 : 0.26)) * (0.65 + 0.35 * r);
    self.chromaticRimLayer.colors = @[
        (id)[UIColor colorWithRed:0.48 green:0.90 blue:1.00 alpha:abAlpha].CGColor,
        (id)[UIColor colorWithRed:0.48 green:0.90 blue:1.00 alpha:0.0].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor,
        (id)[UIColor colorWithRed:0.84 green:0.64 blue:1.00 alpha:0.0].CGColor,
        (id)[UIColor colorWithRed:0.84 green:0.64 blue:1.00 alpha:abAlpha * 0.90].CGColor
    ];

    if (self.enableShadow && self.segmentMode == WCLBubbleSegmentSingle) {
        self.layer.shadowOpacity = dark ? 0.28f : 0.10f;
    }
    [CATransaction commit];
    self.appliedRefract = r;
}

- (CGFloat)wcl_currentRadius {
    CGFloat halfH = self.bounds.size.height * 0.5;
    CGFloat radius = self.capsuleMode ? MIN(halfH, self.maxCornerRadius) : self.maxCornerRadius;
    return MAX(0.0, MIN(radius, MIN(halfH, self.bounds.size.width * 0.5)));
}

- (void)applyBackdropEffectsIfNeeded {
    BOOL wantMesh = self.meshEnabled && (self.segmentMode == WCLBubbleSegmentSingle) && !CGRectIsEmpty(self.bounds) && (self.refractionNorm > 0.01);
    CGFloat desiredBlur = MAX(0.0, MIN(25.0, self.blurRadius));
    BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    CGFloat radius = [self wcl_currentRadius];
    BOOL sizeChanged = (fabs(self.bounds.size.width - self.appliedMeshSize.width) > 6.0 ||
                        fabs(self.bounds.size.height - self.appliedMeshSize.height) > 6.0);

    if (self.backdropLayer) {
        if (!self.filtersPrepared || fabs(self.appliedBlur - desiredBlur) > 0.08 || self.transparentMode != self.appliedTransMode) {
            NSMutableArray *filters = [NSMutableArray array];
            id blurFilter = wcl_createCAFilter(@"gaussianBlur");
            if (blurFilter && !self.lensClearCenterMode) {
                @try {
                    CGFloat effectiveBlur = self.transparentMode ? desiredBlur : MAX(desiredBlur, 6.0);
                    [blurFilter setValue:@(effectiveBlur) forKey:@"inputRadius"];
                    [blurFilter setValue:@YES forKey:@"inputNormalizeEdges"];
                    [filters addObject:blurFilter];
                } @catch (NSException *e) {}
            }
            id cmFilter = wcl_buildSaturationColorMatrixFilter(dark ? 1.38f : 1.44f);
            if (cmFilter) {
                [filters addObject:cmFilter];
            }
            @try {
                [self.backdropLayer setValue:filters forKey:@"filters"];
                [self.backdropLayer setValue:@(self.transparentMode ? 1.0 : 0.4) forKey:@"scale"];
                self.backdropLayer.contentsScale = MAX([UIScreen mainScreen].scale, 2.0);
                self.backdropLayer.rasterizationScale = MAX([UIScreen mainScreen].scale, 2.0);
                self.filtersPrepared = YES;
            } @catch (NSException *e) {}
        }

        if (wantMesh) {
            if (!self.appliedMeshState || sizeChanged || fabs(self.appliedMeshStrength - self.refractionNorm) > 0.04) {
                id mesh = (self.tag == kWCDSelectionLensTag)
                    ? wcl_cachedTabLensDropletMeshForSize(self.refractionNorm, self.bounds.size, radius)
                    : (self.lensClearCenterMode
                        ? wcl_cachedLensRefractionMeshForSize(self.refractionNorm, self.bounds.size, radius)
                        : wcl_cachedRefractionMeshForSize(self.refractionNorm, self.bounds.size, radius));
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
                        id mesh = (self.tag == kWCDSelectionLensTag)
                    ? wcl_cachedTabLensDropletMeshForSize(self.refractionNorm, self.bounds.size, radius)
                    : (self.lensClearCenterMode
                        ? wcl_cachedLensRefractionMeshForSize(self.refractionNorm, self.bounds.size, radius)
                        : wcl_cachedRefractionMeshForSize(self.refractionNorm, self.bounds.size, radius));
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

- (UIBezierPath *)wcl_openSegmentPathInRect:(CGRect)rect radius:(CGFloat)r segment:(WCLBubbleSegment)seg {
    CGFloat minX = CGRectGetMinX(rect), maxX = CGRectGetMaxX(rect);
    CGFloat minY = CGRectGetMinY(rect), maxY = CGRectGetMaxY(rect);
    CGFloat cr = MAX(0.0, MIN(r, MIN(CGRectGetWidth(rect), CGRectGetHeight(rect)) * 0.5));
    UIBezierPath *p = [UIBezierPath bezierPath];

    if (seg == WCLBubbleSegmentTop) {
        // 左下 -> 左上圆角 -> 顶边 -> 右上圆角 -> 右下（底部完全开放，无横线无圆角）
        [p moveToPoint:CGPointMake(minX, maxY)];
        [p addLineToPoint:CGPointMake(minX, minY + cr)];
        if (cr > 0.0) [p addArcWithCenter:CGPointMake(minX + cr, minY + cr) radius:cr startAngle:M_PI endAngle:M_PI * 1.5 clockwise:YES];
        [p addLineToPoint:CGPointMake(maxX - cr, minY)];
        if (cr > 0.0) [p addArcWithCenter:CGPointMake(maxX - cr, minY + cr) radius:cr startAngle:M_PI * 1.5 endAngle:M_PI * 2.0 clockwise:YES];
        [p addLineToPoint:CGPointMake(maxX, maxY)];
    } else if (seg == WCLBubbleSegmentMiddle) {
        // 仅画左右两条竖边（上下完全开放）
        [p moveToPoint:CGPointMake(minX, minY)];
        [p addLineToPoint:CGPointMake(minX, maxY)];
        [p moveToPoint:CGPointMake(maxX, minY)];
        [p addLineToPoint:CGPointMake(maxX, maxY)];
    } else if (seg == WCLBubbleSegmentBottom) {
        // 左上 -> 左下圆角 -> 底边 -> 右下圆角 -> 右上（顶部完全开放，无横线无圆角）
        [p moveToPoint:CGPointMake(minX, minY)];
        [p addLineToPoint:CGPointMake(minX, maxY - cr)];
        if (cr > 0.0) [p addArcWithCenter:CGPointMake(minX + cr, maxY - cr) radius:cr startAngle:M_PI endAngle:M_PI_2 clockwise:NO];
        [p addLineToPoint:CGPointMake(maxX - cr, maxY)];
        if (cr > 0.0) [p addArcWithCenter:CGPointMake(maxX - cr, maxY - cr) radius:cr startAngle:M_PI_2 endAngle:0.0 clockwise:NO];
        [p addLineToPoint:CGPointMake(maxX, minY)];
    } else {
        return [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:cr];
    }
    return p;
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
                       self.enableShadow != self.appliedShadow ||
                       self.segmentMode != self.appliedSegmentMode);

    if (geoChanged) {
        self.appliedBounds = self.bounds;
        self.appliedRadius = radius;
        self.appliedShadow = self.enableShadow;
        self.appliedSegmentMode = self.segmentMode;
        BOOL dark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);

        CACornerMask corners = (kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner | kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner);
        CGRect clipFrame = self.bounds;
        BOOL showTopGloss = YES;
        BOOL showBottomShade = YES;
        BOOL isSplit = (self.segmentMode != WCLBubbleSegmentSingle);
        CGFloat padOut = MAX(12.0, radius + 4.0);

        if (self.segmentMode == WCLBubbleSegmentTop) {
            corners = (kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner);
            clipFrame.size.height += padOut;
            showBottomShade = NO;
        } else if (self.segmentMode == WCLBubbleSegmentMiddle) {
            corners = 0;
            clipFrame.origin.y -= padOut;
            clipFrame.size.height += padOut * 2.0;
            showTopGloss = NO;
            showBottomShade = NO;
        } else if (self.segmentMode == WCLBubbleSegmentBottom) {
            corners = (kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner);
            clipFrame.origin.y -= padOut;
            clipFrame.size.height += padOut;
            showTopGloss = NO;
        }

        // 分段气泡开启 clipsToBounds 裁掉外延接缝，普通气泡保持 NO 以显示外投影
        self.clipsToBounds = isSplit;

        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        if (self.fallbackBlurView) {
            self.fallbackBlurView.frame = clipFrame;
            self.fallbackBlurView.layer.cornerRadius = (corners == 0) ? 0.0 : radius;
            self.fallbackBlurView.layer.maskedCorners = corners;
        }
        self.clipLayer.frame = self.fallbackBlurView ? self.fallbackBlurView.bounds : clipFrame;
        self.clipLayer.cornerRadius = (corners == 0) ? 0.0 : radius;
        self.clipLayer.maskedCorners = corners;
        if (self.backdropLayer) {
            self.backdropLayer.frame = self.clipLayer.bounds;
            self.backdropLayer.cornerRadius = (corners == 0) ? 0.0 : radius;
            self.backdropLayer.maskedCorners = corners;
            self.backdropLayer.allowsEdgeAntialiasing = !isSplit;
        }
        self.tintOverlayLayer.frame = self.clipLayer.bounds;
        self.topGlossLayer.frame = self.clipLayer.bounds;
        self.topGlossLayer.hidden = !showTopGloss;
        self.bottomShadeLayer.frame = self.clipLayer.bounds;
        self.bottomShadeLayer.hidden = !showBottomShade;

        // 仅在完整气泡或长消息上段绘制顶部左右月牙高光
        BOOL isInputGlass = NO;
        self.cornerGlossLayer.frame = self.clipLayer.bounds;
        self.directionalGlossLayer.frame = self.clipLayer.bounds;
        self.cornerGlossLayer.hidden = !showTopGloss;
        CGFloat w = CGRectGetWidth(self.clipLayer.bounds);
        CGFloat arcR = MAX(4.0, radius - 2.5);
        UIBezierPath *glossPath = [UIBezierPath bezierPath];
        if (showTopGloss && radius >= 8.0 && w >= radius * 2.0) {
            CGPoint leftCenter = CGPointMake(radius, radius);
            [glossPath moveToPoint:CGPointMake(leftCenter.x + arcR * cos(M_PI * 1.12),
                                               leftCenter.y + arcR * sin(M_PI * 1.12))];
            [glossPath addArcWithCenter:leftCenter
                                 radius:arcR
                             startAngle:(CGFloat)(M_PI * 1.12)
                               endAngle:(CGFloat)(M_PI * 1.38)
                              clockwise:YES];
            CGPoint rightCenter = CGPointMake(w - radius, radius);
            [glossPath moveToPoint:CGPointMake(rightCenter.x + arcR * cos(M_PI * 1.62),
                                               rightCenter.y + arcR * sin(M_PI * 1.62))];
            [glossPath addArcWithCenter:rightCenter
                                 radius:arcR
                             startAngle:(CGFloat)(M_PI * 1.62)
                               endAngle:(CGFloat)(M_PI * 1.88)
                              clockwise:YES];
        }
        self.cornerGlossLayer.path = glossPath.CGPath;

        // 分段气泡改为水平渐变，消除上中下段接缝处的明暗断层；
        // 同时降低分段高光透明度并去掉 clipLayer 叠加描边，避免左右整条竖边落在渐变峰值处显得过白
        CGFloat screenScale = MAX([UIScreen mainScreen].scale, 2.0);
        if (isSplit) {
            self.rimHighlightLayer.startPoint = CGPointMake(0.0, 0.5);
            self.rimHighlightLayer.endPoint = CGPointMake(1.0, 0.5);
            self.rimHighlightLayer.opacity = dark ? 0.42f : 0.34f;
            self.chromaticRimLayer.startPoint = CGPointMake(1.0, 0.5);
            self.chromaticRimLayer.endPoint = CGPointMake(0.0, 0.5);
            self.chromaticRimLayer.opacity = 0.55f;
            self.clipLayer.borderWidth = 0.0;
        } else {
            self.rimHighlightLayer.startPoint = CGPointMake(0.0, 0.0);
            self.rimHighlightLayer.endPoint = CGPointMake(1.0, 1.0);
            self.rimHighlightLayer.opacity = 1.0f;
            self.chromaticRimLayer.startPoint = CGPointMake(1.0, 0.0);
            self.chromaticRimLayer.endPoint = CGPointMake(0.0, 1.0);
            self.chromaticRimLayer.opacity = 1.0f;
            self.clipLayer.borderWidth = self.lensClearCenterMode ? (1.2 / screenScale) : (1.0 / screenScale);
        }

        // 高光边框与色散内环：分段气泡使用开放路径，接缝处绝不画横线或圆弧
        CGRect rimBounds = self.clipLayer.bounds;
        self.rimHighlightLayer.frame = rimBounds;
        self.rimHighlightMask.frame = rimBounds;
        self.chromaticRimLayer.frame = rimBounds;
        self.chromaticRimMask.frame = rimBounds;
        self.rimHighlightLayer.hidden = NO;
        self.chromaticRimLayer.hidden = isInputGlass;

        if (CGRectGetWidth(rimBounds) > 4.0 && CGRectGetHeight(rimBounds) > 4.0) {
            CGFloat rimLineW = isSplit ? 1.0 : ((self.lensClearCenterMode || isInputGlass) ? 1.4 : 1.15);
            CGRect rimRect = CGRectInset(rimBounds, rimLineW * 0.5, isSplit ? 0.0 : rimLineW * 0.5);
            if (self.segmentMode == WCLBubbleSegmentTop) {
                rimRect.origin.y += rimLineW * 0.5;
                rimRect.size.height -= rimLineW * 0.5;
            } else if (self.segmentMode == WCLBubbleSegmentBottom) {
                rimRect.size.height -= rimLineW * 0.5;
            }
            UIBezierPath *rimPath = [self wcl_openSegmentPathInRect:rimRect
                                                             radius:MAX(0.0, radius - rimLineW * 0.5)
                                                            segment:self.segmentMode];
            self.rimHighlightMask.lineWidth = rimLineW;
            self.rimHighlightMask.path = rimPath.CGPath;

            if (isInputGlass) {
                self.chromaticRimMask.path = nil;
            } else {
                CGFloat abInset = rimLineW + 0.6;
                CGRect abRect = CGRectInset(rimBounds, abInset, isSplit ? 0.0 : abInset);
                if (self.segmentMode == WCLBubbleSegmentTop) {
                    abRect.origin.y += abInset;
                    abRect.size.height -= abInset;
                } else if (self.segmentMode == WCLBubbleSegmentBottom) {
                    abRect.size.height -= abInset;
                }
                UIBezierPath *abPath = [self wcl_openSegmentPathInRect:abRect
                                                                radius:MAX(0.0, radius - abInset)
                                                               segment:self.segmentMode];
                self.chromaticRimMask.lineWidth = 0.85;
                self.chromaticRimMask.path = abPath.CGPath;
            }
        } else {
            self.rimHighlightMask.path = nil;
            self.chromaticRimMask.path = nil;
        }

        if (self.enableShadow && !isSplit && radius > 0.0) {
            self.layer.shadowColor = [UIColor blackColor].CGColor;
            self.layer.shadowOpacity = dark ? 0.28f : 0.10f;
            self.layer.shadowOffset = CGSizeMake(0, 3);
            self.layer.shadowRadius = 8.0;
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

#pragma mark - Custom Settings Cells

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

#pragma mark - Settings View Controllers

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

// --- Sub-page 1: 聊天界面 ---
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

// --- Sub-page 2: 其他设置 ---
@interface WCLOtherSettingsViewController : WCLSettingsBaseVC
@end

@implementation WCLOtherSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"其他设置";
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"顶栏";
    return @"页面动画与渲染";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 1) return @"点击「页面切换动画」可在「淡入淡出」「翻书」「关闭」间切换（支持底栏切页与页面进出，左滑返回保持原生跟手）。";
    return nil;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 4;
    return 2;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        if (indexPath.row == 0) return [self switchCellWithTitle:@"顶栏背景隐藏" on:gPrefs.navHideBg key:kWCLNavHideBgKey];
        if (indexPath.row == 1) return [self switchCellWithTitle:@"顶栏渐变" on:gPrefs.navGradient key:kWCLNavGradientKey];
        if (indexPath.row == 2) return [self switchCellWithTitle:@"顶栏玻璃化" on:gPrefs.navGlassify key:kWCLNavGlassifyKey];
        return [self switchCellWithTitle:@"搜索框背景隐藏" on:gPrefs.searchHideBg key:kWCLSearchHideBgKey];
    }
    if (indexPath.row == 0) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
        cell.textLabel.text = @"页面切换动画";
        cell.detailTextLabel.text = (gPrefs.pageAnimMode == 1) ? @"淡入淡出" : ((gPrefs.pageAnimMode == 2) ? @"翻书" : @"关闭");
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    return [self switchCellWithTitle:@"网格实时折射（实验性）" on:gPrefs.meshEnabled key:kWCLMeshEnabledKey];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1 && indexPath.row == 0) {
        NSInteger nextMode = (gPrefs.pageAnimMode == 1) ? 2 : ((gPrefs.pageAnimMode == 2) ? 0 : 1);
        [[NSUserDefaults standardUserDefaults] setInteger:nextMode forKey:kWCLPageAnimModeKey];
        wcl_notifyChanged();
        [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
    }
}

@end

// --- Sub-page 3: 全局动画 (8种消息/列表动画) ---
@interface WCLMsgAnimSettingsViewController : WCLSettingsBaseVC
@end

@implementation WCLMsgAnimSettingsViewController

+ (NSArray<NSString *> *)animTypeNames {
    return @[@"淡入", @"滑入", @"缩放", @"侧滑", @"旋转", @"弹跳", @"左滑", @"翻转"];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"全局动画";
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"开关与范围";
    if (section == 1) return @"动画效果（8种）";
    return @"动画时长";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) return @"关闭「只在聊天界面生效」后，将在微信所有列表界面（主页、通讯录、朋友圈等）生效。";
    return nil;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 2;
    if (section == 1) return 8;
    return 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        if (indexPath.row == 0) return [self switchCellWithTitle:@"启用消息动画" on:gPrefs.msgAnimEnabled key:kWCLMsgAnimEnabledKey];
        return [self switchCellWithTitle:@"只在聊天界面生效" on:gPrefs.msgAnimOnlyChat key:kWCLMsgAnimOnlyChatKey];
    }
    if (indexPath.section == 1) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
        NSArray<NSString *> *names = [[self class] animTypeNames];
        cell.textLabel.text = names[indexPath.row];
        cell.accessoryType = (gPrefs.msgAnimType == indexPath.row) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        return cell;
    }
    return [[WCLSliderCell alloc] initWithTitle:@"动画时长" min:0.15 max:1.00 value:(float)gPrefs.msgAnimDuration format:@"%.2fs" onChange:^(float val) {
        [[NSUserDefaults standardUserDefaults] setDouble:val forKey:kWCLMsgAnimDurationKey];
        wcl_notifyChanged();
    }];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1) {
        [[NSUserDefaults standardUserDefaults] setInteger:indexPath.row forKey:kWCLMsgAnimTypeKey];
        wcl_notifyChanged();
        [tableView reloadSections:[NSIndexSet indexSetWithIndex:1] withRowAnimation:UITableViewRowAnimationNone];
    }
}

@end

// --- Main Page: 液态玻璃 3.3 ---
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

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 114)];
    header.backgroundColor = [UIColor clearColor];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 4, header.bounds.size.width - 32, 38)];
    titleLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    titleLbl.textAlignment = NSTextAlignmentCenter;
    titleLbl.font = [UIFont systemFontOfSize:30.0 weight:UIFontWeightBold];
    titleLbl.text = @"液态玻璃 3.3";
    [header addSubview:titleLbl];

    UILabel *verLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 44, header.bounds.size.width - 32, 20)];
    verLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    verLbl.textAlignment = NSTextAlignmentCenter;
    verLbl.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    verLbl.textColor = [UIColor secondaryLabelColor];
    verLbl.text = [NSString stringWithUTF8String:WCL_VERSION_SUBTITLE];
    [header addSubview:verLbl];

    UILabel *tipLbl = [[UILabel alloc] initWithFrame:CGRectMake(24, 68, header.bounds.size.width - 48, 38)];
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
                                                                   message:@"将恢复为「液态玻璃 3.3」默认配色与滑块数值。"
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
    return 3;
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
    UITableViewCell *navCell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    navCell.textLabel.text = (indexPath.row == 0) ? @"聊天界面" : ((indexPath.row == 1) ? @"全局动画" : @"其他设置");
    navCell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return navCell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1) {
        if (indexPath.row == 1) [self openColorPickerForKey:kWCLGlassLightColorKey defaultHex:@"#FFFFFF" atIndexPath:indexPath];
        else if (indexPath.row == 2) [self openColorPickerForKey:kWCLGlassDarkColorKey defaultHex:@"#1C1C1C" atIndexPath:indexPath];
    } else if (indexPath.section == 2) {
        if (indexPath.row == 0) {
            [self.navigationController pushViewController:[WCLChatSettingsViewController new] animated:YES];
        } else if (indexPath.row == 1) {
            [self.navigationController pushViewController:[WCLMsgAnimSettingsViewController new] animated:YES];
        } else if (indexPath.row == 2) {
            [self.navigationController pushViewController:[WCLOtherSettingsViewController new] animated:YES];
        }
    }
}

@end

#pragma mark - 1. 微信主页底栏 (双层取样 + 窄边清透镜片 + 液滴拉伸形变 + 到达融合回弹)

static char kWCDIconHoverMultKey;
static NSArray<UIView *> *wcd_collectActiveTabButtons(UITabBar *tabBar, NSMutableArray<UIView *> *outSysButtonsToHide);
static BOOL wcd_isWeChatMainTabBar(UITabBar *tabBar);
static NSInteger wcd_selectedIndexForTabBar(UITabBar *tabBar);
static void wcd_styleTabButtonIconOnly(UIView *btn);

@interface WCDFloatingTabBarView : UIView
@property (nonatomic, strong) WCLLiquidCapsuleView *outerGlass;
@property (nonatomic, strong) WCLLiquidCapsuleView *selectionLens;
@property (nonatomic, strong) CAShapeLayer *outerBorderLayer;
@property (nonatomic, strong) CAShapeLayer *outerMaskLayer;
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, assign) NSInteger itemCount;
@property (nonatomic, assign) CGRect lastBounds;
@property (nonatomic, assign) CGRect lastTargetBtnRect;

// 统一帧级液滴物理状态 (60Hz/120Hz 帧率无关)
@property (nonatomic, assign) BOOL isDragging;
@property (nonatomic, assign) BOOL isPressing;
@property (nonatomic, assign) BOOL isAnimatingTransition;
@property (nonatomic, assign) CGFloat activeProgress;
@property (nonatomic, assign) CGFloat activeVel;
@property (nonatomic, assign) CFTimeInterval lastTickTime;
@property (nonatomic, strong) CADisplayLink *physicsLink;
@property (nonatomic, weak) UITabBar *hostTabBar;

// 位置弹簧状态
@property (nonatomic, assign) CGFloat lensCenterX;
@property (nonatomic, assign) CGFloat lensVelX;
@property (nonatomic, assign) CGFloat targetCenterX;

// 液滴宽高拉伸/融合回弹弹簧状态
@property (nonatomic, assign) CGFloat stretchProgress;   // 正值=横向拉长宽扁，负值=到达瞬间竖向融合微弹
@property (nonatomic, assign) CGFloat stretchVel;
@property (nonatomic, assign) CGFloat dragTargetX;
@property (nonatomic, assign) CGFloat dragGestureVelX;
@property (nonatomic, assign) CGFloat dragHighlightShift;

// 点击/切换液滴起跳阶段状态
@property (nonatomic, assign) CFTimeInterval transitionElapsed;
@property (nonatomic, assign) CGFloat transitionTotalDist;
@property (nonatomic, assign) CGFloat transitionDir;
@property (nonatomic, assign) BOOL transitionFusionTriggered;

- (void)updateAppearance;
- (void)moveIndicatorToButtonRect:(CGRect)btnRectInSelf index:(NSInteger)index count:(NSInteger)count animated:(BOOL)animated;
- (void)beginDragAtX:(CGFloat)x inTabBar:(UITabBar *)tabBar;
- (void)updateDragToX:(CGFloat)x velocityX:(CGFloat)vx;
- (NSInteger)endDragAndSnapInTabBar:(UITabBar *)tabBar;
- (void)setPressing:(BOOL)pressing atX:(CGFloat)x inTabBar:(UITabBar *)tabBar;
@end

@interface WCLActionHelper : NSObject <UIGestureRecognizerDelegate>
+ (instancetype)shared;
- (void)handleTabLongPress:(UILongPressGestureRecognizer *)g;
- (void)handleTabPress:(UILongPressGestureRecognizer *)g;
- (void)handleTabPan:(UIPanGestureRecognizer *)g;
- (void)handleElasticTouchDown:(UIControl *)sender;
- (void)handleElasticTouchUp:(UIControl *)sender;
@end

static UITabBarController *wcd_findTabBarController(UITabBar *tabBar) {
    UIResponder *r = tabBar.nextResponder;
    while (r) {
        if ([r isKindOfClass:[UITabBarController class]]) {
            return (UITabBarController *)r;
        }
        r = r.nextResponder;
    }
    return nil;
}

// 仅对 UITabBarController 内容容器（UITransitionView）施加页面切换动画（淡入淡出 / 翻页），
// 避开底栏与滑块本身，确保底栏全程丝滑跟手不闪烁
static void wcd_applyTabContentTransition(UITabBar *tabBar, NSInteger direction) {
    if (!tabBar || !gPrefs.masterEnabled || gPrefs.pageAnimMode == 0) return;
    UITabBarController *tbc = wcd_findTabBarController(tabBar);
    if (!tbc || !tbc.isViewLoaded || !tbc.view) return;

    UIView *contentContainer = nil;
    for (UIView *sub in tbc.view.subviews) {
        if (sub == tabBar || [sub isKindOfClass:[UITabBar class]]) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"UITransitionView"]) {
            contentContainer = sub;
            break;
        }
        if (!contentContainer && CGRectGetHeight(sub.bounds) > CGRectGetHeight(tbc.view.bounds) * 0.5) {
            contentContainer = sub;
        }
    }
    if (!contentContainer) return;

    CATransition *trans = [CATransition animation];
    if (gPrefs.pageAnimMode == 2) {
        // 真实 3D 翻书卷页动画：向后切换翻开书页（pageCurl），向前切换合回书页（pageUnCurl）
        trans.type = (direction < 0) ? @"pageUnCurl" : @"pageCurl";
        trans.subtype = kCATransitionFromRight;
        trans.duration = 0.42;
        trans.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    } else {
        trans.type = kCATransitionFade;
        trans.duration = 0.22;
        trans.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    }
    trans.removedOnCompletion = YES;
    [contentContainer.layer removeAnimationForKey:@"WCDTabContentFade"];
    [contentContainer.layer addAnimation:trans forKey:@"WCDTabContentFade"];
}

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

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if ([gestureRecognizer isKindOfClass:[UIPanGestureRecognizer class]]) {
        UIPanGestureRecognizer *pan = (UIPanGestureRecognizer *)gestureRecognizer;
        CGPoint v = [pan velocityInView:pan.view];
        return fabs(v.x) > fabs(v.y) * 0.85;
    }
    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    if ([gestureRecognizer isKindOfClass:[UILongPressGestureRecognizer class]] &&
        ((UILongPressGestureRecognizer *)gestureRecognizer).minimumPressDuration < 0.2) {
        return YES;
    }
    if ([otherGestureRecognizer isKindOfClass:[UILongPressGestureRecognizer class]] &&
        ((UILongPressGestureRecognizer *)otherGestureRecognizer).minimumPressDuration < 0.2) {
        return YES;
    }
    return NO;
}

- (void)handleTabPress:(UILongPressGestureRecognizer *)g {
    if (![g.view isKindOfClass:[UITabBar class]]) return;
    UITabBar *tabBar = (UITabBar *)g.view;
    WCDFloatingTabBarView *floating = (WCDFloatingTabBarView *)[tabBar viewWithTag:kWCDFloatingBarTag];
    if (!floating) return;
    CGPoint pt = [g locationInView:floating];
    if (g.state == UIGestureRecognizerStateBegan) {
        [floating setPressing:YES atX:pt.x inTabBar:tabBar];
    } else if (g.state == UIGestureRecognizerStateEnded || g.state == UIGestureRecognizerStateCancelled || g.state == UIGestureRecognizerStateFailed) {
        [floating setPressing:NO atX:pt.x inTabBar:tabBar];
    }
}

- (void)handleTabPan:(UIPanGestureRecognizer *)g {
    if (![g.view isKindOfClass:[UITabBar class]]) return;
    UITabBar *tabBar = (UITabBar *)g.view;
    WCDFloatingTabBarView *floating = (WCDFloatingTabBarView *)[tabBar viewWithTag:kWCDFloatingBarTag];
    if (!floating) return;

    CGPoint pt = [g locationInView:floating];
    CGPoint vel = [g velocityInView:floating];

    if (g.state == UIGestureRecognizerStateBegan) {
        [floating beginDragAtX:pt.x inTabBar:tabBar];
    } else if (g.state == UIGestureRecognizerStateChanged) {
        [floating updateDragToX:pt.x velocityX:vel.x];
    } else if (g.state == UIGestureRecognizerStateEnded || g.state == UIGestureRecognizerStateCancelled || g.state == UIGestureRecognizerStateFailed) {
        NSInteger targetIdx = [floating endDragAndSnapInTabBar:tabBar];
        if (g.state == UIGestureRecognizerStateEnded && targetIdx >= 0 && targetIdx < (NSInteger)tabBar.items.count) {
            UITabBarController *tbc = wcd_findTabBarController(tabBar);
            NSInteger curIdx = tbc ? (NSInteger)tbc.selectedIndex : wcd_selectedIndexForTabBar(tabBar);
            NSInteger dir = (targetIdx >= curIdx) ? 1 : -1;
            if (tbc && tbc.selectedIndex != (NSUInteger)targetIdx) {
                wcd_applyTabContentTransition(tabBar, dir);
                tbc.selectedIndex = (NSUInteger)targetIdx;
            } else if (tabBar.delegate && [tabBar.delegate respondsToSelector:@selector(tabBar:didSelectItem:)]) {
                UITabBarItem *item = tabBar.items[targetIdx];
                if (tabBar.selectedItem != item) {
                    wcd_applyTabContentTransition(tabBar, dir);
                    tabBar.selectedItem = item;
                    [tabBar.delegate tabBar:tabBar didSelectItem:item];
                }
            }
        }
    }
}

// 参考 rdev/liquid-glass-react (elasticity = 0.15)：按钮按压液态弹性形变与回弹
- (void)handleElasticTouchDown:(UIControl *)sender {
    if (![sender isKindOfClass:[UIView class]]) return;
    [UIView animateWithDuration:0.14
                          delay:0
         usingSpringWithDamping:0.65
          initialSpringVelocity:0.6
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        sender.transform = CGAffineTransformMakeScale(1.11, 0.94);
    } completion:nil];
}

- (void)handleElasticTouchUp:(UIControl *)sender {
    if (![sender isKindOfClass:[UIView class]]) return;
    [UIView animateWithDuration:0.38
                          delay:0
         usingSpringWithDamping:0.48
          initialSpringVelocity:0.85
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        sender.transform = CGAffineTransformIdentity;
    } completion:nil];
}
@end

@implementation WCDFloatingTabBarView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.clipsToBounds = NO;
        _selectedIndex = -1;
        _itemCount = 4;
        _lastBounds = CGRectZero;
        _lastTargetBtnRect = CGRectZero;

        _outerGlass = [[WCLLiquidCapsuleView alloc] initWithFrame:CGRectZero];
        _outerGlass.capsuleMode = YES;
        _outerGlass.maxCornerRadius = 28.0;
        _outerGlass.enableShadow = YES;
        _outerGlass.lensClearCenterMode = NO;
        [self addSubview:_outerGlass];

        _selectionLens = [[WCLLiquidCapsuleView alloc] initWithFrame:CGRectZero];
        _selectionLens.tag = kWCDSelectionLensTag;
        _selectionLens.capsuleMode = YES;
        _selectionLens.maxCornerRadius = 24.0;
        _selectionLens.enableShadow = YES;
        _selectionLens.lensClearCenterMode = YES;
        [self addSubview:_selectionLens];

        _outerMaskLayer = [CAShapeLayer layer];
        _outerMaskLayer.fillColor = [UIColor blackColor].CGColor;
        _outerGlass.layer.mask = _outerMaskLayer;

        _outerBorderLayer = [CAShapeLayer layer];
        _outerBorderLayer.fillColor = [UIColor clearColor].CGColor;
        _outerBorderLayer.zPosition = 999;
        [self.layer addSublayer:_outerBorderLayer];

        if (@available(iOS 17.0, *)) {
            __weak typeof(self) weakSelf = self;
            [self registerForTraitChanges:@[[UITraitUserInterfaceStyle class]]
                              withHandler:^(__kindof id<UITraitEnvironment> env, UITraitCollection *prev) {
                [weakSelf updateAppearance];
            }];
        }

        [self updateAppearance];
        __weak typeof(self) weakTab = self;
        [[NSNotificationCenter defaultCenter] addObserverForName:kWCLSettingsChangedNote object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
            [weakTab updateAppearance];
        }];
    }
    return self;
}

- (void)willMoveToSuperview:(UIView *)newSuperview {
    [super willMoveToSuperview:newSuperview];
    if (!newSuperview) {
        [self wcd_stopPhysicsLink];
    }
}

- (void)wcd_startPhysicsLink {
    if (!self.physicsLink) {
        self.lastTickTime = CACurrentMediaTime();
        self.physicsLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(wcd_physicsTick:)];
        [self.physicsLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
}

- (void)wcd_stopPhysicsLink {
    if (self.physicsLink) {
        [self.physicsLink invalidate];
        self.physicsLink = nil;
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGRectIsEmpty(self.bounds) || CGRectEqualToRect(self.bounds, self.lastBounds)) return;
    self.lastBounds = self.bounds;

    CGFloat radius = CGRectGetHeight(self.bounds) * 0.5;
    self.outerGlass.frame = self.bounds;
    self.outerGlass.maxCornerRadius = radius;
    [self.outerGlass setNeedsLayout];

    self.outerMaskLayer.frame = self.bounds;
    self.outerBorderLayer.frame = self.bounds;
    self.outerBorderLayer.lineWidth = 1.0 / MAX([UIScreen mainScreen].scale, 2.0);
    [self wcd_updateOuterBarPinchPathWithLensWidth:[self wcd_basePillWidth]];

    if (!self.isDragging && !self.isAnimatingTransition && !CGRectIsEmpty(self.lastTargetBtnRect)) {
        [self moveIndicatorToButtonRect:self.lastTargetBtnRect index:MAX(0, self.selectedIndex) count:self.itemCount animated:NO];
    }
}

- (CGFloat)wcd_basePillWidth {
    CGFloat pad = 4.0;
    CGFloat slotW = (CGRectGetWidth(self.bounds) - pad * 2.0) / MAX(1, self.itemCount);
    return MIN(slotW, MAX(60.0, MIN(92.0, slotW * 0.96)));
}

- (CGFloat)wcd_basePillHeight {
    CGFloat pad = 4.0;
    return MAX(24.0, CGRectGetHeight(self.bounds) - pad * 2.0);
}

// 辅助：构建「仅在滑块所在位置内缩、其余底栏绝对平直不变」的连续胶囊路径；
// 当滑块滑到最左端或最右端时，对应端点的圆弧同步向内收窄，另一端与其余底栏保持原高度不变。
- (UIBezierPath *)wcd_pinchedCapsulePathInRect:(CGRect)rect centerX:(CGFloat)cx halfSpan:(CGFloat)halfSpan pinchDepth:(CGFloat)pinchY {
    CGFloat minX = CGRectGetMinX(rect);
    CGFloat maxX = CGRectGetMaxX(rect);
    CGFloat minY = CGRectGetMinY(rect);
    CGFloat maxY = CGRectGetMaxY(rect);
    CGFloat H = maxY - minY;
    CGFloat R = H * 0.5;
    CGFloat midY = minY + R;

    if (pinchY <= 0.05 || (maxX - minX) <= H + 2.0) {
        return [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:R];
    }

    CGFloat leftEndCenter = minX + R;
    CGFloat rightEndCenter = maxX - R;
    CGFloat leftDist = fabs(cx - leftEndCenter);
    CGFloat rightDist = fabs(cx - rightEndCenter);
    CGFloat endRange = MAX(halfSpan * 1.05, R * 1.35);

    CGFloat leftFactor = (leftDist < endRange) ? (0.5 * (1.0 + cos(M_PI * (leftDist / endRange)))) : 0.0;
    CGFloat rightFactor = (rightDist < endRange) ? (0.5 * (1.0 + cos(M_PI * (rightDist / endRange)))) : 0.0;

    CGFloat leftInset = pinchY * leftFactor;
    CGFloat rightInset = pinchY * rightFactor;
    CGFloat R_left = MAX(6.0, R - leftInset);
    CGFloat R_right = MAX(6.0, R - rightInset);

    CGFloat leftArcCenterX = (minX + leftInset * 0.85) + R_left;
    CGFloat rightArcCenterX = (maxX - rightInset * 0.85) - R_right;

    if (rightArcCenterX <= leftArcCenterX + 2.0) {
        return [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:R];
    }

    CGFloat (^localOffsetAtX)(CGFloat) = ^CGFloat(CGFloat x) {
        CGFloat d = fabs(x - cx);
        if (d >= halfSpan) return 0.0;
        CGFloat t = d / MAX(halfSpan, 1.0);
        CGFloat smooth = 0.5 * (1.0 + cos(M_PI * t));
        return pinchY * smooth;
    };

    UIBezierPath *path = [UIBezierPath bezierPath];

    [path addArcWithCenter:CGPointMake(leftArcCenterX, midY)
                    radius:R_left
                startAngle:M_PI_2
                  endAngle:M_PI * 1.5
                 clockwise:YES];

    const int steps = 56;
    for (int i = 1; i <= steps; i++) {
        CGFloat frac = (CGFloat)i / (CGFloat)steps;
        CGFloat x = leftArcCenterX + (rightArcCenterX - leftArcCenterX) * frac;
        CGFloat baseInset = 0.0;
        CGFloat dLeft = x - leftArcCenterX;
        CGFloat dRight = rightArcCenterX - x;
        if (leftInset > 0.01 && dLeft < halfSpan) {
            baseInset = MAX(baseInset, leftInset * (0.5 * (1.0 + cos(M_PI * (dLeft / halfSpan)))));
        }
        if (rightInset > 0.01 && dRight < halfSpan) {
            baseInset = MAX(baseInset, rightInset * (0.5 * (1.0 + cos(M_PI * (dRight / halfSpan)))));
        }
        CGFloat offset = MAX(baseInset, localOffsetAtX(x));
        [path addLineToPoint:CGPointMake(x, minY + offset)];
    }

    [path addArcWithCenter:CGPointMake(rightArcCenterX, midY)
                    radius:R_right
                startAngle:-M_PI_2
                  endAngle:M_PI_2
                 clockwise:YES];

    for (int i = 1; i <= steps; i++) {
        CGFloat frac = (CGFloat)i / (CGFloat)steps;
        CGFloat x = rightArcCenterX - (rightArcCenterX - leftArcCenterX) * frac;
        CGFloat baseInset = 0.0;
        CGFloat dLeft = x - leftArcCenterX;
        CGFloat dRight = rightArcCenterX - x;
        if (leftInset > 0.01 && dLeft < halfSpan) {
            baseInset = MAX(baseInset, leftInset * (0.5 * (1.0 + cos(M_PI * (dLeft / halfSpan)))));
        }
        if (rightInset > 0.01 && dRight < halfSpan) {
            baseInset = MAX(baseInset, rightInset * (0.5 * (1.0 + cos(M_PI * (dRight / halfSpan)))));
        }
        CGFloat offset = MAX(baseInset, localOffsetAtX(x));
        [path addLineToPoint:CGPointMake(x, maxY - offset)];
    }

    [path closePath];
    return path;
}

// 悬浮底栏仅在滑块所在位置局部内缩，其余底栏位置保持原高度不变，配合顶层镜片实时折射内缩边缘
- (void)wcd_updateOuterBarPinchPathWithLensWidth:(CGFloat)lensW {
    if (CGRectIsEmpty(self.bounds)) return;
    CGFloat W = CGRectGetWidth(self.bounds);
    CGFloat H = CGRectGetHeight(self.bounds);
    CGFloat R = H * 0.5;
    CGFloat act = MAX(0.0, MIN(1.25, self.activeProgress));

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (!CGRectEqualToRect(self.outerGlass.frame, self.bounds)) {
        self.outerGlass.frame = self.bounds;
        self.outerGlass.maxCornerRadius = R;
        [self.outerGlass layoutIfNeeded];
    }

    self.outerMaskLayer.frame = self.outerGlass.bounds;
    self.outerBorderLayer.frame = self.bounds;

    if (act <= 0.01) {
        UIBezierPath *fullPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:R];
        UIBezierPath *borderPath = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.bounds, 0.5, 0.5) cornerRadius:MAX(0.0, R - 0.5)];
        self.outerMaskLayer.path = fullPath.CGPath;
        self.outerGlass.layer.mask = self.outerMaskLayer;
        self.outerBorderLayer.path = borderPath.CGPath;
    } else {
        CGFloat halfSpan = MIN(lensW * 0.50, MAX(28.0, lensW * 0.49));
        CGFloat cx = MAX(R * 0.85, MIN(W - R * 0.85, self.lensCenterX));
        CGFloat pinchY = 7.0 * act;

        UIBezierPath *maskPath = [self wcd_pinchedCapsulePathInRect:self.bounds centerX:cx halfSpan:halfSpan pinchDepth:pinchY];
        UIBezierPath *borderPath = [self wcd_pinchedCapsulePathInRect:CGRectInset(self.bounds, 0.5, 0.5) centerX:cx halfSpan:halfSpan pinchDepth:pinchY];
        self.outerMaskLayer.path = maskPath.CGPath;
        self.outerGlass.layer.mask = self.outerMaskLayer;
        self.outerBorderLayer.path = borderPath.CGPath;
    }
    [CATransaction commit];
}

// 将当前物理状态 (lensCenterX, activeProgress, dragHighlightShift) 同步渲染到镜片图层
// 激活态（按住/拖动/切换）：镜片浮到图标最顶层等比例放大并实时折射底层图标与文字，还原图二水滴透镜效果
- (void)wcd_applyLensGeometryWithStretch:(CGFloat)stretch {
    if (CGRectIsEmpty(self.bounds)) return;
    CGFloat pad = 4.0;
    CGFloat baseW = [self wcd_basePillWidth];
    CGFloat baseH = [self wcd_basePillHeight];

    CGFloat act = MAX(-0.08, self.activeProgress);
    BOOL isFloatingLens = (act > 0.04 || self.isDragging || self.isPressing || self.isAnimatingTransition);

    // 激活时把镜片提到 UITabBar 最顶层（图标之上）以实时折射底层图标；静息时放回底栏内不遮挡文字
    UITabBar *tabBar = self.hostTabBar ?: ([self.superview isKindOfClass:[UITabBar class]] ? (UITabBar *)self.superview : nil);
    if (isFloatingLens && tabBar) {
        if (self.selectionLens.superview != tabBar) {
            [tabBar addSubview:self.selectionLens];
        }
        [tabBar bringSubviewToFront:self.selectionLens];
    } else if (!isFloatingLens) {
        if (self.selectionLens.superview != self) {
            [self addSubview:self.selectionLens];
        }
    }

    // 等比例放大：激活态放大约 1.36x（宽椭圆大水滴，配合底层底栏微缩变矮，上下明显突出约 9pt）
    CGFloat scale = 1.0 + 0.36 * act;
    CGFloat curW = baseW * scale;
    CGFloat curH = baseH * scale;

    CGFloat extraOverhang = (curW - baseW) * 0.5;
    CGFloat innerMinX = pad - extraOverhang;
    CGFloat innerMaxX = CGRectGetWidth(self.bounds) - pad + extraOverhang;
    curW = MIN(curW, innerMaxX - innerMinX);

    CGFloat curX = self.lensCenterX - curW * 0.5;
    if (curX < innerMinX) curX = innerMinX;
    if (curX + curW > innerMaxX) curX = innerMaxX - curW;
    CGFloat curY = (CGRectGetHeight(self.bounds) - curH) * 0.5;

    CGRect localRect = CGRectMake(curX, curY, curW, curH);
    CGRect lensFrame = (self.selectionLens.superview && self.selectionLens.superview != self)
        ? [self convertRect:localRect toView:self.selectionLens.superview]
        : localRect;

    // 激活态镜片极度通透无雾（0.015），开启网格实时折射以折射底栏内缩边缘；静息态清透微灰
    BOOL isDark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    UIColor *lensTint = isFloatingLens
        ? (isDark ? [UIColor colorWithWhite:1.0 alpha:0.02] : [UIColor colorWithWhite:1.0 alpha:0.015])
        : (isDark ? [UIColor colorWithWhite:1.0 alpha:0.07] : [UIColor colorWithWhite:1.0 alpha:0.14]);
    self.selectionLens.glassTintColor = lensTint;
    self.selectionLens.refractionNorm = isFloatingLens ? 0.95 : 0.65;
    self.selectionLens.meshEnabled = isFloatingLens;

    self.selectionLens.transform = CGAffineTransformIdentity;
    self.selectionLens.maxCornerRadius = curH * 0.5;
    if (!CGRectEqualToRect(self.selectionLens.frame, lensFrame)) {
        self.selectionLens.frame = lensFrame;
        self.selectionLens.appliedMeshState = NO;
    }
    [self.selectionLens setHighlightShift:self.dragHighlightShift];
    [self.selectionLens layoutIfNeeded];
    [self.selectionLens applyBackdropEffectsIfNeeded];

    [self wcd_updateOuterBarPinchPathWithLensWidth:curW];
}

- (void)setPressing:(BOOL)pressing atX:(CGFloat)x inTabBar:(UITabBar *)tabBar {
    self.hostTabBar = tabBar;
    self.isPressing = pressing;
    if (pressing && !self.isDragging) {
        self.lastTickTime = CACurrentMediaTime();
        [self wcd_startPhysicsLink];
    } else if (!pressing && !self.isDragging) {
        self.lastTickTime = CACurrentMediaTime();
        [self wcd_startPhysicsLink];
    }
}

- (void)wcd_switchTabImmediatelyToIndex:(NSInteger)targetIdx inTabBar:(UITabBar *)tabBar {
    if (!tabBar || targetIdx < 0 || targetIdx >= (NSInteger)tabBar.items.count) return;
    if (self.selectedIndex == targetIdx) return;
    NSInteger dir = (targetIdx >= self.selectedIndex) ? 1 : -1;
    self.selectedIndex = targetIdx;

    UITabBarController *tbc = wcd_findTabBarController(tabBar);
    if (tbc && tbc.selectedIndex != (NSUInteger)targetIdx) {
        wcd_applyTabContentTransition(tabBar, dir);
        tbc.selectedIndex = (NSUInteger)targetIdx;
    } else if (tabBar.delegate && [tabBar.delegate respondsToSelector:@selector(tabBar:didSelectItem:)]) {
        UITabBarItem *item = tabBar.items[targetIdx];
        if (tabBar.selectedItem != item) {
            wcd_applyTabContentTransition(tabBar, dir);
            tabBar.selectedItem = item;
            [tabBar.delegate tabBar:tabBar didSelectItem:item];
        }
    }
}

- (void)wcd_applyHoverScaleToButtonsAtLensX:(CGFloat)lensMidX {
    // 使用 btn.layer.sublayerTransform 实现原地居中放大：
    // 1. 兼容微信新版 PAGView / UIImageView / 自定义图层，100% 产生放大效果
    // 2. 不修改 btn.transform 与 frame，彻底杜绝图标位移或溢出底栏
    UITabBar *tabBar = self.hostTabBar;
    if (!tabBar) return;
    NSArray<UIView *> *buttons = wcd_collectActiveTabButtons(tabBar, nil);
    if (buttons.count == 0) return;

    CGFloat act = MAX(0.0, MIN(1.15, self.activeProgress));
    CGFloat pad = 4.0;
    CGFloat innerW = MAX(1.0, CGRectGetWidth(self.bounds) - pad * 2.0);
    CGFloat slotW = innerW / (CGFloat)buttons.count;
    CGFloat influenceRadius = slotW * 0.65;

    NSInteger nearestIdx = self.selectedIndex;
    CGFloat bestDist = CGFLOAT_MAX;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (NSInteger i = 0; i < (NSInteger)buttons.count; i++) {
        UIView *btn = buttons[i];
        if (!CGAffineTransformIsIdentity(btn.transform)) {
            btn.transform = CGAffineTransformIdentity;
        }
        CGFloat slotCenterX = pad + (i + 0.5) * slotW;
        CGFloat d = fabs(slotCenterX - lensMidX);
        if (d < bestDist) {
            bestDist = d;
            nearestIdx = i;
        }
        CGFloat raw = MAX(0.0, 1.0 - d / MAX(1.0, influenceRadius));
        CGFloat p = raw * raw * (3.0 - 2.0 * raw);
        // 滑块经过时明显原地放大（最高 1.35 倍），滑过后 p 归 0 自动恢复 1.0 原大小
        CGFloat hoverMult = 1.0 + (0.35 * act) * p;
        btn.layer.sublayerTransform = (hoverMult > 1.002)
            ? CATransform3DMakeScale(hoverMult, hoverMult, 1.0)
            : CATransform3DIdentity;
    }
    [CATransaction commit];

    // 拖动过程中滑块滑到某个 Tab 上，不等松手立即切换页面
    if (self.isDragging && nearestIdx >= 0 && nearestIdx != self.selectedIndex) {
        [self wcd_switchTabImmediatelyToIndex:nearestIdx inTabBar:tabBar];
    }
}

- (void)wcd_resetButtonsTransformAnimated:(BOOL)animated {
    UITabBar *tabBar = self.hostTabBar;
    if (!tabBar) return;
    NSArray<UIView *> *buttons = wcd_collectActiveTabButtons(tabBar, nil);
    void (^resetBlock)(void) = ^{
        for (UIView *btn in buttons) {
            btn.transform = CGAffineTransformIdentity;
            btn.alpha = 1.0;
            btn.layer.sublayerTransform = CATransform3DIdentity;
            objc_setAssociatedObject(btn, &kWCDIconHoverMultKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    };
    if (animated) {
        [UIView animateWithDuration:0.28
                              delay:0
             usingSpringWithDamping:0.78
              initialSpringVelocity:0.4
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                         animations:resetBlock
                         completion:nil];
    } else {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        resetBlock();
        [CATransaction commit];
    }
}

- (void)beginDragAtX:(CGFloat)x inTabBar:(UITabBar *)tabBar {
    self.hostTabBar = tabBar;
    self.isDragging = YES;
    self.isAnimatingTransition = NO;
    [self.selectionLens.layer removeAllAnimations];
    self.selectionLens.transform = CGAffineTransformIdentity;

    CGFloat pad = 4.0;
    CGFloat baseW = [self wcd_basePillWidth];
    CGFloat minX = pad + baseW * 0.5;
    CGFloat maxX = CGRectGetWidth(self.bounds) - pad - baseW * 0.5;
    CGFloat clamped = MAX(minX, MIN(maxX, x));

    self.dragTargetX = clamped;
    CGRect curLensLocal = (self.selectionLens.superview && self.selectionLens.superview != self) ? [self.selectionLens.superview convertRect:self.selectionLens.frame toView:self] : self.selectionLens.frame;
    CGFloat curMid = CGRectGetMidX(curLensLocal);
    self.lensCenterX = (curMid >= minX && curMid <= maxX) ? curMid : clamped;
    self.lensVelX = 0.0;
    self.dragGestureVelX = 0.0;
    self.lastTickTime = CACurrentMediaTime();

    [self wcd_startPhysicsLink];
}

- (void)updateDragToX:(CGFloat)x velocityX:(CGFloat)vx {
    if (!self.isDragging) return;
    CGFloat pad = 4.0;
    CGFloat baseW = [self wcd_basePillWidth];
    CGFloat minX = pad + baseW * 0.5;
    CGFloat maxX = CGRectGetWidth(self.bounds) - pad - baseW * 0.5;
    self.dragTargetX = MAX(minX, MIN(maxX, x));
    self.dragGestureVelX = self.dragGestureVelX * 0.40 + vx * 0.60;
}

- (void)wcd_physicsTick:(CADisplayLink *)link {
    CFTimeInterval now = CACurrentMediaTime();
    CGFloat dt = (CGFloat)(now - self.lastTickTime);
    self.lastTickTime = now;
    if (dt <= 0.0001 || dt > 0.05) dt = 1.0 / 60.0;

    // 驱动点击/拖动放大与底栏局部变矮弹簧
    CGFloat targetActive = (self.isDragging || self.isPressing || (self.isAnimatingTransition && !self.transitionFusionTriggered)) ? 1.0 : 0.0;
    CGFloat actK = (targetActive > self.activeProgress) ? 320.0 : 220.0;
    CGFloat actDamp = (targetActive > self.activeProgress) ? 20.0 : 17.0;
    CGFloat actAcc = actK * (targetActive - self.activeProgress) - actDamp * self.activeVel;
    self.activeVel += actAcc * dt;
    self.activeProgress += self.activeVel * dt;

    if (self.isDragging) {
        // 1. 镜片中心弹性追随手指（帧率无关）
        CGFloat prevX = self.lensCenterX;
        CGFloat followAlpha = 1.0 - exp(-22.0 * dt);
        self.lensCenterX += (self.dragTargetX - self.lensCenterX) * followAlpha;
        CGFloat actualVel = (self.lensCenterX - prevX) / dt;

        self.dragGestureVelX *= exp(-10.0 * dt);
        CGFloat combinedVel = (fabs(self.dragGestureVelX) > fabs(actualVel)) ? self.dragGestureVelX : actualVel;
        self.lensVelX = self.lensVelX * 0.50 + combinedVel * 0.50;

        // 2. 亮光随拖动方向偏移，停手平滑回中
        CGFloat dir = (fabs(self.lensVelX) > 12.0) ? ((self.lensVelX > 0) ? 1.0 : -1.0) : 0.0;
        CGFloat targetShift = dir * MIN(1.0, fabs(self.lensVelX) / 360.0);
        self.dragHighlightShift += (targetShift - self.dragHighlightShift) * (1.0 - exp(-16.0 * dt));

        [self wcd_applyLensGeometryWithStretch:0.0];
        [self wcd_applyHoverScaleToButtonsAtLensX:self.lensCenterX];
        return;
    }

    if (self.isAnimatingTransition) {
        self.transitionElapsed += dt;
        CGFloat distToTarget = self.targetCenterX - self.lensCenterX;

        // 阶段一 (前 0.075s)：先拉伸成小液滴，蓄力起跳
        if (self.transitionElapsed < 0.075 && self.transitionTotalDist > 18.0) {
            CGFloat t = self.transitionElapsed / 0.075;
            CGFloat distScale = MIN(1.0, self.transitionTotalDist / 140.0);
            CGFloat targetStretch = (0.72 + 0.35 * distScale) * sin(t * M_PI_2);
            self.stretchProgress += (targetStretch - self.stretchProgress) * (1.0 - exp(-30.0 * dt));
            // 蓄力同时轻微向目标方向探出
            self.lensCenterX += self.transitionDir * (self.transitionTotalDist * 0.08) * (dt / 0.075);
            self.dragHighlightShift += (self.transitionDir * 0.92 - self.dragHighlightShift) * (1.0 - exp(-24.0 * dt));
            [self wcd_applyLensGeometryWithStretch:self.stretchProgress];
            return;
        }

        // 阶段二 & 三：液滴高速滑行 -> 稍微越过目标 -> 到达后融合回弹
        // 欠阻尼弹簧驱动位置，自然产生“稍微越过再弹回”
        CGFloat posK = 240.0;
        CGFloat posDamp = 17.5;
        CGFloat posAcc = posK * distToTarget - posDamp * self.lensVelX;
        self.lensVelX += posAcc * dt;
        self.lensCenterX += self.lensVelX * dt;

        // 检测到达目标（或越过目标点瞬间），触发液滴“融合回弹”负向挤压冲量
        if (!self.transitionFusionTriggered && fabs(self.targetCenterX - self.lensCenterX) < 14.0 && self.transitionElapsed > 0.11) {
            self.transitionFusionTriggered = YES;
            self.stretchVel = -5.8; // 负向速度让液滴在到达时收缩微鼓再弹回原状
        }

        CGFloat targetStretch;
        if (!self.transitionFusionTriggered) {
            // 滑行中保持液滴拉长形态（随速度动态变化）
            CGFloat velFactor = MIN(1.05, fabs(self.lensVelX) / 480.0);
            targetStretch = MAX(0.42, velFactor * 0.95);
        } else {
            // 到达后目标归 0，依靠负向 stretchVel 完成融合回弹
            targetStretch = 0.0;
        }

        CGFloat sK = self.transitionFusionTriggered ? 210.0 : 190.0;
        CGFloat sDamp = self.transitionFusionTriggered ? 13.5 : 18.0;
        CGFloat sAcc = sK * (targetStretch - self.stretchProgress) - sDamp * self.stretchVel;
        self.stretchVel += sAcc * dt;
        self.stretchProgress += self.stretchVel * dt;

        // 亮光在滑行期指向运动方向，到达后回中
        CGFloat targetShift = self.transitionFusionTriggered
            ? 0.0
            : (self.transitionDir * MIN(1.0, fabs(self.lensVelX) / 400.0));
        self.dragHighlightShift += (targetShift - self.dragHighlightShift) * (1.0 - exp(-14.0 * dt));

        [self wcd_applyLensGeometryWithStretch:self.stretchProgress];

        // 稳定判定：位置、速度、放大/凹腰均收敛则停止 DisplayLink 省电
        BOOL posSettled = (fabs(self.targetCenterX - self.lensCenterX) < 0.35 && fabs(self.lensVelX) < 4.0);
        BOOL actSettled = (fabs(self.activeProgress) < 0.006 && fabs(self.activeVel) < 0.06);
        if ((posSettled && actSettled && self.transitionElapsed > 0.25) || self.transitionElapsed > 1.1) {
            self.isAnimatingTransition = NO;
            self.lensCenterX = self.targetCenterX;
            self.lensVelX = 0.0;
            self.stretchProgress = 0.0;
            self.stretchVel = 0.0;
            self.activeProgress = 0.0;
            self.activeVel = 0.0;
            self.dragHighlightShift = 0.0;
            [self wcd_applyLensGeometryWithStretch:0.0];
            [self wcd_resetButtonsTransformAnimated:NO];
            [self wcd_stopPhysicsLink];
        }
        return;
    }

    // 处理纯按住/松手时的等比例放大与底栏局部变矮回弹，同时图标原地跟随缩放
    [self wcd_applyLensGeometryWithStretch:0.0];
    [self wcd_applyHoverScaleToButtonsAtLensX:self.lensCenterX];
    if (!self.isPressing && fabs(self.activeProgress) < 0.005 && fabs(self.activeVel) < 0.05) {
        self.activeProgress = 0.0;
        self.activeVel = 0.0;
        [self wcd_applyLensGeometryWithStretch:0.0];
        [self wcd_resetButtonsTransformAnimated:NO];
        [self wcd_stopPhysicsLink];
    }
}

- (NSInteger)endDragAndSnapInTabBar:(UITabBar *)tabBar {
    self.isDragging = NO;

    NSArray<UIView *> *buttons = wcd_collectActiveTabButtons(tabBar, nil);
    NSInteger count = buttons.count > 0 ? (NSInteger)buttons.count : MAX(1, self.itemCount);
    CGFloat lensMidX = self.lensCenterX;

    NSInteger nearestIdx = MAX(0, self.selectedIndex);
    CGRect nearestRect = CGRectZero;
    CGFloat bestDist = CGFLOAT_MAX;

    if (buttons.count > 0) {
        for (NSInteger i = 0; i < (NSInteger)buttons.count; i++) {
            CGRect r = [buttons[i].superview convertRect:buttons[i].frame toView:self];
            CGFloat d = fabs(CGRectGetMidX(r) - lensMidX);
            if (d < bestDist) {
                bestDist = d;
                nearestIdx = i;
                nearestRect = r;
            }
        }
    } else {
        CGFloat slotW = CGRectGetWidth(self.bounds) / (CGFloat)count;
        nearestIdx = MAX(0, MIN(count - 1, (NSInteger)floor(lensMidX / MAX(1.0, slotW))));
    }

    [self wcd_resetButtonsTransformAnimated:YES];

    CGFloat pad = 4.0;
    CGFloat innerMinX = pad;
    CGFloat innerMaxX = CGRectGetWidth(self.bounds) - pad;
    CGFloat pillW = [self wcd_basePillWidth];
    CGFloat targetCenterX = !CGRectIsEmpty(nearestRect)
        ? CGRectGetMidX(nearestRect)
        : (innerMinX + (nearestIdx + 0.5) * ((innerMaxX - innerMinX) / count));
    targetCenterX = MAX(innerMinX + pillW * 0.5, MIN(innerMaxX - pillW * 0.5, targetCenterX));

    self.selectedIndex = nearestIdx;
    self.itemCount = count;
    self.lastTargetBtnRect = nearestRect;

    // 衔接松手时的当前位置与速度，进入融合回弹动画（稍微越过再弹回）
    self.targetCenterX = targetCenterX;
    self.transitionTotalDist = fabs(targetCenterX - self.lensCenterX);
    self.transitionDir = (targetCenterX >= self.lensCenterX) ? 1.0 : -1.0;
    self.transitionElapsed = 0.08; // 跳过起跳前摇，直接滑行吸附并融合回弹
    self.transitionFusionTriggered = (self.transitionTotalDist < 12.0);
    if (self.transitionFusionTriggered) {
        self.stretchVel = -4.2;
    } else if (fabs(self.lensVelX) < 180.0) {
        self.lensVelX = self.transitionDir * 240.0;
    }
    self.isAnimatingTransition = YES;
    self.lastTickTime = CACurrentMediaTime();
    [self wcd_startPhysicsLink];

    // 松手吸附后镜片恢复晶莹剔透静息光泽
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.14 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!self.isDragging) {
            BOOL isDark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
            UIColor *restTint = isDark
                ? [UIColor colorWithWhite:1.0 alpha:0.07]
                : [UIColor colorWithWhite:1.0 alpha:0.14];
            [UIView animateWithDuration:0.28 animations:^{
                self.selectionLens.glassTintColor = restTint;
            }];
        }
    });

    return nearestIdx;
}

// 点击切换：先拉伸成小液滴 -> 滑行到位 -> 稍微越过并融合回弹
- (void)moveIndicatorToButtonRect:(CGRect)btnRectInSelf index:(NSInteger)index count:(NSInteger)count animated:(BOOL)animated {
    if (self.isDragging || count <= 0 || CGRectIsEmpty(self.bounds)) return;
    if (index < 0 || index >= count) index = 0;

    BOOL indexChanged = (self.selectedIndex != -1 && self.selectedIndex != index);
    if (!animated && self.isAnimatingTransition && !indexChanged) {
        return;
    }

    self.selectedIndex = index;
    self.itemCount = count;
    self.lastTargetBtnRect = btnRectInSelf;

    CGFloat pad = 4.0;
    CGFloat innerMinX = pad;
    CGFloat innerMaxX = CGRectGetWidth(self.bounds) - pad;
    CGFloat slotW = (innerMaxX - innerMinX) / (CGFloat)count;
    CGFloat pillW = [self wcd_basePillWidth];

    CGFloat targetCenterX;
    if (!CGRectIsEmpty(btnRectInSelf)) {
        targetCenterX = CGRectGetMidX(btnRectInSelf);
    } else {
        targetCenterX = innerMinX + (index + 0.5) * slotW;
    }
    targetCenterX = MAX(innerMinX + pillW * 0.5, MIN(innerMaxX - pillW * 0.5, targetCenterX));

    if (animated && indexChanged) {
        CGRect startLocal = (self.selectionLens.superview && self.selectionLens.superview != self) ? [self.selectionLens.superview convertRect:self.selectionLens.frame toView:self] : self.selectionLens.frame;
        CGFloat startX = CGRectIsEmpty(startLocal) ? targetCenterX : CGRectGetMidX(startLocal);
        self.lensCenterX = startX;
        self.targetCenterX = targetCenterX;
        self.transitionTotalDist = fabs(targetCenterX - startX);
        self.transitionDir = (targetCenterX >= startX) ? 1.0 : -1.0;
        self.transitionElapsed = 0.0;
        self.transitionFusionTriggered = NO;
        self.lensVelX = self.transitionDir * MIN(420.0, 160.0 + self.transitionTotalDist * 1.4);
        self.stretchVel = 5.2; // 初始正向拉伸冲量，瞬间拉成小液滴
        self.isAnimatingTransition = YES;
        self.lastTickTime = CACurrentMediaTime();
        [self wcd_startPhysicsLink];
    } else {
        self.isAnimatingTransition = NO;
        [self wcd_stopPhysicsLink];
        self.lensCenterX = targetCenterX;
        self.targetCenterX = targetCenterX;
        self.lensVelX = 0.0;
        self.stretchProgress = 0.0;
        self.stretchVel = 0.0;
        self.dragHighlightShift = 0.0;
        [self wcd_applyLensGeometryWithStretch:0.0];
    }
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-implementations"
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 17.0, *)) return;
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateAppearance];
    }
}
#pragma clang diagnostic pop

- (void)updateAppearance {
    BOOL isDark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);

    // 外层：与气泡保持一致的轻白雾液态玻璃参数（白雾版）
    CGFloat barFogAlpha = MAX(0.16, MIN(0.46, gPrefs.bubbleBgAlpha + 0.04));
    UIColor *outerTint = wcl_dynamicPair(gBubbleInLightBg, gBubbleInDarkBg, barFogAlpha);
    self.outerGlass.lensClearCenterMode = NO;
    [self.outerGlass syncWithGlobalParams:outerTint];
    self.outerGlass.refractionNorm = MAX(0.78, wcl_normalizedRefraction());
    self.outerGlass.blurRadius = MAX(2.6, gPrefs.blurRadius);
    self.outerGlass.transparentMode = gPrefs.transparentMode;
    self.outerGlass.meshEnabled = YES;
    [self.outerGlass applyBackdropEffectsIfNeeded];

    // 内层滑块镜片：高透无雾（0 模糊 + 强边缘折射）
    UIColor *lensTint = isDark
        ? [UIColor colorWithWhite:1.0 alpha:0.07]
        : [UIColor colorWithWhite:1.0 alpha:0.14];
    self.selectionLens.lensClearCenterMode = YES;
    [self.selectionLens syncWithGlobalParams:lensTint];
    self.selectionLens.refractionNorm = 0.88;
    self.selectionLens.blurRadius = 0.0;
    self.selectionLens.transparentMode = YES;
    self.selectionLens.meshEnabled = YES;
    [self.selectionLens setHighlightShift:self.dragHighlightShift];
    [self.selectionLens applyBackdropEffectsIfNeeded];

    self.outerBorderLayer.strokeColor = isDark
        ? [UIColor colorWithWhite:1.0 alpha:0.22].CGColor
        : [UIColor colorWithWhite:0.0 alpha:0.08].CGColor;
}

@end

static BOOL wcd_isWeChatMainTabBar(UITabBar *tabBar) {
    NSString *clsName = NSStringFromClass([tabBar class]);
    if ([clsName containsString:@"MMTabBar"] || [clsName isEqualToString:@"UITabBar"]) {
        return tabBar.items.count >= 3;
    }
    return NO;
}

static NSInteger wcd_selectedIndexForTabBar(UITabBar *tabBar) {
    if (!tabBar.selectedItem || tabBar.items.count == 0) return 0;
    NSUInteger idx = [tabBar.items indexOfObject:tabBar.selectedItem];
    return (idx == NSNotFound) ? 0 : (NSInteger)idx;
}

static const CGFloat kWCDIconScale = 1.32; // 居中图标放大倍数（稳居滑块与底栏正中不溢出）

static id wcd_safeKVC(id obj, NSString *key) {
    @try {
        return [obj valueForKey:key];
    } @catch (NSException *e) {
        return nil;
    }
}

static BOOL wcd_isBadgeOrRedDot(UIView *v, UIView *stopAt) {
    UIView *cur = v;
    while (cur && cur != stopAt) {
        NSString *cls = NSStringFromClass([cur class]);
        if ([cls localizedCaseInsensitiveContainsString:@"Badge"] ||
            [cls localizedCaseInsensitiveContainsString:@"RedDot"] ||
            [cls localizedCaseInsensitiveContainsString:@"Unread"]) {
            return YES;
        }
        cur = cur.superview;
    }
    return NO;
}

static void wcd_findIconAndHideLabels(UIView *root, UIView *btnRoot, UIView **outIcon, CGFloat *bestArea) {
    for (UIView *sub in root.subviews) {
        if (wcd_isBadgeOrRedDot(sub, btnRoot)) continue;

        if ([sub isKindOfClass:[UILabel class]]) {
            sub.hidden = YES;
            sub.alpha = 0.0;
            continue;
        }
        NSString *cls = NSStringFromClass([sub class]);
        BOOL isIconCandidate = ([sub isKindOfClass:[UIImageView class]] ||
                                [cls localizedCaseInsensitiveContainsString:@"PAG"] ||
                                [cls localizedCaseInsensitiveContainsString:@"IconView"] ||
                                [cls localizedCaseInsensitiveContainsString:@"ImageView"]);
        if (isIconCandidate) {
            CGFloat w = CGRectGetWidth(sub.bounds);
            CGFloat h = CGRectGetHeight(sub.bounds);
            if (w >= 14.0 && h >= 14.0 && w <= 72.0 && h <= 72.0) {
                CGFloat area = w * h;
                if (area >= *bestArea) {
                    *bestArea = area;
                    *outIcon = sub;
                }
            }
        }
        if (sub.subviews.count > 0) {
            wcd_findIconAndHideLabels(sub, btnRoot, outIcon, bestArea);
        }
    }
}

static void wcd_styleTabButtonIconOnly(UIView *btn) {
    if (!btn || CGRectIsEmpty(btn.bounds)) return;
    if (!CGAffineTransformIsIdentity(btn.transform)) {
        btn.transform = CGAffineTransformIdentity;
    }
    UIView *iconView = nil;
    CGFloat bestArea = 0.0;
    wcd_findIconAndHideLabels(btn, btn, &iconView, &bestArea);
    if (iconView && iconView.superview) {
        NSNumber *hoverObj = objc_getAssociatedObject(btn, &kWCDIconHoverMultKey);
        CGFloat hoverMult = hoverObj ? MAX(1.0, MIN(1.30, (CGFloat)hoverObj.doubleValue)) : 1.0;
        CGFloat finalScale = kWCDIconScale * hoverMult;

        iconView.transform = CGAffineTransformIdentity;
        CGPoint centerInBtn = CGPointMake(CGRectGetMidX(btn.bounds), CGRectGetMidY(btn.bounds));
        CGPoint targetCenter = (iconView.superview == btn)
            ? centerInBtn
            : [btn convertPoint:centerInBtn toView:iconView.superview];
        iconView.center = CGPointMake(round(targetCenter.x * 2.0) / 2.0, round(targetCenter.y * 2.0) / 2.0);
        iconView.transform = CGAffineTransformMakeScale(finalScale, finalScale);
    }
}

static NSArray<UIView *> *wcd_collectActiveTabButtons(UITabBar *tabBar, NSMutableArray<UIView *> *outSysButtonsToHide) {
    NSComparator sortByX = ^NSComparisonResult(UIView *v1, UIView *v2) {
        return [@(CGRectGetMinX(v1.frame)) compare:@(CGRectGetMinX(v2.frame))];
    };

    // 1. 优先直接读取 MMTabBar 的原生 tabBarItemViews 属性
    id kvcItems = wcd_safeKVC(tabBar, @"tabBarItemViews");
    if ([kvcItems isKindOfClass:[NSArray class]] && [(NSArray *)kvcItems count] >= 2) {
        NSMutableArray<UIView *> *valid = [NSMutableArray array];
        for (id obj in (NSArray *)kvcItems) {
            if ([obj isKindOfClass:[UIView class]]) [valid addObject:(UIView *)obj];
        }
        if (valid.count >= 2) {
            if (outSysButtonsToHide) {
                for (UIView *sub in tabBar.subviews) {
                    if ([NSStringFromClass([sub class]) isEqualToString:@"UITabBarButton"] && ![valid containsObject:sub]) {
                        [outSysButtonsToHide addObject:sub];
                    }
                }
            }
            return [valid sortedArrayUsingComparator:sortByX];
        }
    }

    // 2. 兜底遍历子视图
    NSMutableArray<UIView *> *sysButtons = [NSMutableArray array];
    NSMutableArray<UIView *> *customButtons = [NSMutableArray array];
    for (UIView *subview in tabBar.subviews) {
        if (subview.tag == kWCDFloatingBarTag || subview.tag == kWCDSelectionLensTag || subview.hidden || CGRectIsEmpty(subview.frame)) continue;
        NSString *clsName = NSStringFromClass([subview class]);
        if ([clsName isEqualToString:@"UITabBarButton"]) {
            [sysButtons addObject:subview];
        } else if ([clsName containsString:@"TabBarItemView"]) {
            [customButtons addObject:subview];
        }
    }
    if (customButtons.count >= 2) {
        if (outSysButtonsToHide) [outSysButtonsToHide addObjectsFromArray:sysButtons];
        return [customButtons sortedArrayUsingComparator:sortByX];
    }
    return [sysButtons sortedArrayUsingComparator:sortByX];
}

static void wcd_alignButtonsToFloatingBar(UITabBar *tabBar, WCDFloatingTabBarView *floatingView, NSArray<UIView *> *activeButtons) {
    if (!tabBar || !floatingView || CGRectIsEmpty(floatingView.frame)) return;
    if (!activeButtons) activeButtons = wcd_collectActiveTabButtons(tabBar, nil);
    if (activeButtons.count < 2) return;

    CGRect pillFrame = floatingView.frame;
    if (CGRectGetWidth(pillFrame) <= 80.0) return;

    CGFloat pad = 4.0;
    CGFloat innerW = CGRectGetWidth(pillFrame) - pad * 2.0;
    CGFloat slotW = innerW / (CGFloat)activeButtons.count;

    for (NSInteger i = 0; i < (NSInteger)activeButtons.count; i++) {
        UIView *btn = activeButtons[i];
        // 强制保持按钮自身无形变，防止 frame 漂移或图标溢出底栏
        if (!CGAffineTransformIsIdentity(btn.transform)) {
            btn.transform = CGAffineTransformIdentity;
        }
        CGFloat slotX = CGRectGetMinX(pillFrame) + pad + i * slotW;
        CGRect slotInTabBar = CGRectMake(slotX, CGRectGetMinY(pillFrame), slotW, CGRectGetHeight(pillFrame));
        CGRect targetFrame = (btn.superview && btn.superview != tabBar)
            ? [tabBar convertRect:slotInTabBar toView:btn.superview]
            : slotInTabBar;

        if (fabs(btn.frame.origin.x - targetFrame.origin.x) > 0.5 ||
            fabs(btn.frame.origin.y - targetFrame.origin.y) > 0.5 ||
            fabs(btn.frame.size.width - targetFrame.size.width) > 0.5 ||
            fabs(btn.frame.size.height - targetFrame.size.height) > 0.5) {
            btn.frame = targetFrame;
            [btn setNeedsLayout];
            [btn layoutIfNeeded];
        }
        // 隐藏文字并将图标严格居中在槽位（即滑块与底栏的垂直和水平正中）
        wcd_styleTabButtonIconOnly(btn);
    }
}

static void (*orig_mmTabBarItemLayoutSubviews)(id, SEL) = NULL;
static void wcd_mmTabBarItemLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_mmTabBarItemLayoutSubviews) orig_mmTabBarItemLayoutSubviews(self, _cmd);
    if ([self.superview isKindOfClass:[UITabBar class]] && wcd_isWeChatMainTabBar((UITabBar *)self.superview)) {
        wcd_styleTabButtonIconOnly(self);
    }
}

static void (*orig_mmTabBarLayoutSubviews)(id, SEL) = NULL;
static void wcd_mmTabBarLayoutSubviews(UITabBar *self, SEL _cmd) {
    if (orig_mmTabBarLayoutSubviews) orig_mmTabBarLayoutSubviews(self, _cmd);
    if (!wcd_isWeChatMainTabBar(self) || CGRectIsEmpty(self.bounds)) return;

    // 精准隐藏 MMTabBar 原生 backgroundView
    UIView *mmBg = wcd_safeKVC(self, @"backgroundView");
    if ([mmBg isKindOfClass:[UIView class]]) {
        mmBg.hidden = YES;
        mmBg.alpha = 0.0;
    }

    WCDFloatingTabBarView *floatingView = (WCDFloatingTabBarView *)[self viewWithTag:kWCDFloatingBarTag];
    if (!floatingView) return;
    NSArray<UIView *> *activeButtons = wcd_collectActiveTabButtons(self, nil);
    wcd_alignButtonsToFloatingBar(self, floatingView, activeButtons);
    if (!floatingView.isDragging && !floatingView.isAnimatingTransition) {
        NSInteger count = activeButtons.count > 0 ? (NSInteger)activeButtons.count : (NSInteger)self.items.count;
        NSInteger idx = wcd_selectedIndexForTabBar(self);
        CGRect btnRectInGlass = CGRectZero;
        if (idx >= 0 && idx < (NSInteger)activeButtons.count) {
            UIView *selectedBtn = activeButtons[idx];
            btnRectInGlass = [selectedBtn.superview convertRect:selectedBtn.frame toView:floatingView];
        }
        [floatingView moveIndicatorToButtonRect:btnRectInGlass index:idx count:(count > 0 ? count : 4) animated:NO];
    }
}

@implementation UITabBar (WCDFloatingGlass)

- (void)wcd_layoutSubviews {
    [self wcd_layoutSubviews];

    if (!wcd_isWeChatMainTabBar(self) || CGRectIsEmpty(self.bounds)) return;

    UIView *mmBg = wcd_safeKVC(self, @"backgroundView");
    if ([mmBg isKindOfClass:[UIView class]]) {
        mmBg.hidden = YES;
        mmBg.alpha = 0.0;
    }

    if (!objc_getAssociatedObject(self, &kWCDTabAppearanceKey)) {
        objc_setAssociatedObject(self, &kWCDTabAppearanceKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    self.translucent = YES;
    self.opaque = NO;
    self.backgroundColor = [UIColor clearColor];
    self.layer.backgroundColor = [UIColor clearColor].CGColor;
    self.backgroundImage = wcl_clearImage();
    self.shadowImage = wcl_clearImage();
    if (@available(iOS 15.0, *)) {
        UITabBarAppearance *app = [UITabBarAppearance new];
        [app configureWithTransparentBackground];
        app.backgroundColor = [UIColor clearColor];
        app.backgroundEffect = nil;
        app.shadowColor = [UIColor clearColor];
        app.shadowImage = wcl_clearImage();
        self.standardAppearance = app;
        self.scrollEdgeAppearance = app;
    }

    if (!objc_getAssociatedObject(self, &kWCLTabLongPressInitKey)) {
        objc_setAssociatedObject(self, &kWCLTabLongPressInitKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:[WCLActionHelper shared] action:@selector(handleTabLongPress:)];
        lp.minimumPressDuration = 1.2;
        [self addGestureRecognizer:lp];

        UILongPressGestureRecognizer *press = [[UILongPressGestureRecognizer alloc] initWithTarget:[WCLActionHelper shared] action:@selector(handleTabPress:)];
        press.minimumPressDuration = 0.06;
        press.cancelsTouchesInView = NO;
        press.delegate = [WCLActionHelper shared];
        [self addGestureRecognizer:press];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:[WCLActionHelper shared] action:@selector(handleTabPan:)];
        pan.delegate = [WCLActionHelper shared];
        pan.maximumNumberOfTouches = 1;
        pan.cancelsTouchesInView = YES;
        [self addGestureRecognizer:pan];
    }

    if (self.clipsToBounds) self.clipsToBounds = NO;
    if (self.superview) {
        wcl_setBgClearedByUs(self.superview, YES);
    }

    CGFloat barW = CGRectGetWidth(self.bounds);
    NSMutableArray<UIView *> *pendingViews = [NSMutableArray arrayWithArray:self.subviews];
    while (pendingViews.count > 0) {
        UIView *subview = pendingViews.lastObject;
        [pendingViews removeLastObject];
        if (subview.tag == kWCDFloatingBarTag || subview.tag == kWCDSelectionLensTag) continue;
        NSString *clsName = NSStringFromClass([subview class]);
        BOOL isItem = ([clsName isEqualToString:@"UITabBarButton"] || [clsName containsString:@"TabBarItemView"]);
        if (!isItem) [pendingViews addObjectsFromArray:subview.subviews];
        if (isItem) continue;

        BOOL isNativeBg = ([clsName isEqualToString:@"_UIBarBackground"] ||
                           [clsName containsString:@"Background"] ||
                           [clsName containsString:@"Backdrop"] ||
                           [clsName containsString:@"VisualEffect"] ||
                           [clsName containsString:@"GlassBG"] ||
                           [subview isKindOfClass:[UIVisualEffectView class]] ||
                           ([subview isKindOfClass:[UIImageView class]] && CGRectGetWidth(subview.frame) >= barW - 8.0));
        if (isNativeBg) {
            subview.hidden = YES;
            subview.alpha = 0.0;
            subview.backgroundColor = [UIColor clearColor];
            subview.layer.backgroundColor = [UIColor clearColor].CGColor;
        }
    }

    NSMutableArray<UIView *> *sysToHide = [NSMutableArray array];
    NSArray<UIView *> *activeButtons = wcd_collectActiveTabButtons(self, sysToHide);
    for (UIView *sysBtn in sysToHide) {
        for (UIView *child in sysBtn.subviews) {
            if (!child.hidden) child.hidden = YES;
        }
    }

    WCDFloatingTabBarView *floatingView = (WCDFloatingTabBarView *)[self viewWithTag:kWCDFloatingBarTag];
    if (!floatingView) {
        floatingView = [[WCDFloatingTabBarView alloc] initWithFrame:CGRectZero];
        floatingView.tag = kWCDFloatingBarTag;
        [self insertSubview:floatingView atIndex:0];
    }

    // 固定悬浮底栏尺寸与垂直位置，彻底避免受按钮 frame 反馈影响而抖动或偏移
    CGFloat barHeight = 56.0;
    CGFloat horizontalMargin = 22.0;
    CGFloat contentH = MAX(49.0, CGRectGetHeight(self.bounds) - self.safeAreaInsets.bottom);
    CGFloat y = round((contentH - barHeight) * 0.5);

    CGRect pillFrame = CGRectMake(horizontalMargin,
                                  y,
                                  MAX(0, barW - horizontalMargin * 2.0),
                                  barHeight);

    if (!CGRectEqualToRect(floatingView.frame, pillFrame)) {
        floatingView.frame = pillFrame;
    }
    // 将所有底栏图标均匀排布并严格居中在悬浮底栏内部槽位，确保4个图标均位于滑块正中心
    wcd_alignButtonsToFloatingBar(self, floatingView, activeButtons);
    if (self.subviews.firstObject != floatingView) {
        [self sendSubviewToBack:floatingView];
    }
    // 仅在静息态将镜片放回 floatingView 内部；激活态保留在 tabBar 顶层以折射底层图标
    if (!floatingView.isDragging && !floatingView.isPressing && !floatingView.isAnimatingTransition && floatingView.activeProgress <= 0.04) {
        if (floatingView.selectionLens.superview != floatingView) {
            [floatingView addSubview:floatingView.selectionLens];
        }
    } else if (floatingView.selectionLens.superview == self) {
        [self bringSubviewToFront:floatingView.selectionLens];
    }

    if (!floatingView.isDragging && !floatingView.isAnimatingTransition) {
        NSInteger count = activeButtons.count > 0 ? (NSInteger)activeButtons.count : (NSInteger)self.items.count;
        NSInteger idx = wcd_selectedIndexForTabBar(self);
        CGRect btnRectInGlass = CGRectZero;
        if (idx >= 0 && idx < (NSInteger)activeButtons.count) {
            UIView *selectedBtn = activeButtons[idx];
            btnRectInGlass = [selectedBtn.superview convertRect:selectedBtn.frame toView:floatingView];
        }
        [floatingView moveIndicatorToButtonRect:btnRectInGlass index:idx count:(count > 0 ? count : 4) animated:NO];
    }
}

- (void)wcd_setSelectedItem:(UITabBarItem *)selectedItem {
    BOOL shouldFade = (selectedItem != nil && self.selectedItem != nil && selectedItem != self.selectedItem && wcd_isWeChatMainTabBar(self));
    if (shouldFade) {
        NSUInteger oldIdx = [self.items indexOfObject:self.selectedItem];
        NSUInteger newIdx = [self.items indexOfObject:selectedItem];
        NSInteger dir = (oldIdx != NSNotFound && newIdx != NSNotFound && newIdx < oldIdx) ? -1 : 1;
        wcd_applyTabContentTransition(self, dir);
    }
    [self wcd_setSelectedItem:selectedItem];

    if (!wcd_isWeChatMainTabBar(self)) return;

    WCDFloatingTabBarView *floatingView = (WCDFloatingTabBarView *)[self viewWithTag:kWCDFloatingBarTag];
    if (floatingView && !floatingView.isDragging) {
        NSArray<UIView *> *activeButtons = wcd_collectActiveTabButtons(self, nil);
        wcd_alignButtonsToFloatingBar(self, floatingView, activeButtons);
        NSInteger count = activeButtons.count > 0 ? (NSInteger)activeButtons.count : (NSInteger)self.items.count;
        NSInteger idx = wcd_selectedIndexForTabBar(self);
        CGRect btnRectInGlass = CGRectZero;
        if (idx >= 0 && idx < (NSInteger)activeButtons.count) {
            UIView *selectedBtn = activeButtons[idx];
            btnRectInGlass = [selectedBtn.superview convertRect:selectedBtn.frame toView:floatingView];
        }
        [floatingView moveIndicatorToButtonRect:btnRectInGlass index:idx count:(count > 0 ? count : 4) animated:YES];
    }
}

@end

static void WCDSwizzleInstanceMethod(Class cls, SEL origSel, SEL swizSel) {
    Method origMethod = class_getInstanceMethod(cls, origSel);
    Method swizMethod = class_getInstanceMethod(cls, swizSel);
    if (!origMethod || !swizMethod) return;

    BOOL didAdd = class_addMethod(cls, origSel, method_getImplementation(swizMethod), method_getTypeEncoding(swizMethod));
    if (didAdd) {
        class_replaceMethod(cls, swizSel, method_getImplementation(origMethod), method_getTypeEncoding(origMethod));
    } else {
        method_exchangeImplementations(origMethod, swizMethod);
    }
}

#pragma mark - 1.5 全局页面跳转过渡动画 (淡入淡出 / 翻页，左滑返回保持原生跟手)

static BOOL wcl_shouldUseCustomNavTransition(UINavigationController *nav, BOOL animated) {
    if (!animated || !gPrefs.masterEnabled || gPrefs.pageAnimMode == 0) return NO;
    if (!nav || !nav.isViewLoaded || !nav.view.window) return NO;
    UIGestureRecognizer *popG = nav.interactivePopGestureRecognizer;
    if (popG && (popG.state == UIGestureRecognizerStateBegan || popG.state == UIGestureRecognizerStateChanged)) {
        return NO;
    }
    return YES;
}

static void wcl_applyNavPageTransition(UINavigationController *nav, BOOL isPush) {
    CATransition *trans = [CATransition animation];
    if (gPrefs.pageAnimMode == 2) {
        // 真实 3D 翻书卷页动画：进入下一页向上翻开（pageCurl），返回上一页合回（pageUnCurl）
        trans.type = isPush ? @"pageCurl" : @"pageUnCurl";
        trans.subtype = kCATransitionFromRight;
        trans.duration = 0.44;
        trans.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    } else {
        trans.type = kCATransitionFade;
        trans.duration = 0.24;
        trans.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    }
    trans.removedOnCompletion = YES;
    [nav.view.layer removeAnimationForKey:kCATransition];
    [nav.view.layer addAnimation:trans forKey:kCATransition];
}

@implementation UINavigationController (WCLPageTransition)

- (void)wcl_pushViewController:(UIViewController *)viewController animated:(BOOL)animated {
    if (self.viewControllers.count > 0 && wcl_shouldUseCustomNavTransition(self, animated)) {
        wcl_applyNavPageTransition(self, YES);
        [self wcl_pushViewController:viewController animated:NO];
        return;
    }
    [self wcl_pushViewController:viewController animated:animated];
}

- (UIViewController *)wcl_popViewControllerAnimated:(BOOL)animated {
    if (self.viewControllers.count > 1 && wcl_shouldUseCustomNavTransition(self, animated)) {
        wcl_applyNavPageTransition(self, NO);
        return [self wcl_popViewControllerAnimated:NO];
    }
    return [self wcl_popViewControllerAnimated:animated];
}

- (NSArray<UIViewController *> *)wcl_popToViewController:(UIViewController *)viewController animated:(BOOL)animated {
    if (self.viewControllers.count > 1 && wcl_shouldUseCustomNavTransition(self, animated)) {
        wcl_applyNavPageTransition(self, NO);
        return [self wcl_popToViewController:viewController animated:NO];
    }
    return [self wcl_popToViewController:viewController animated:animated];
}

- (NSArray<UIViewController *> *)wcl_popToRootViewControllerAnimated:(BOOL)animated {
    if (self.viewControllers.count > 1 && wcl_shouldUseCustomNavTransition(self, animated)) {
        wcl_applyNavPageTransition(self, NO);
        return [self wcl_popToRootViewControllerAnimated:NO];
    }
    return [self wcl_popToRootViewControllerAnimated:animated];
}

@end
#pragma mark - 1.6 全局消息/列表动画 (移植自 GlobalAnimation.dylib，支持 8 种动画)

static BOOL wcl_isChatTableView(UITableView *tableView) {
    UIResponder *r = tableView.nextResponder;
    while (r) {
        if ([r isKindOfClass:[UIViewController class]]) {
            NSString *cls = NSStringFromClass([r class]);
            if ([cls containsString:@"BaseMsgContentViewController"] ||
                [cls containsString:@"MsgContentViewController"] ||
                [cls containsString:@"TextStateHistoryViewController"]) {
                return YES;
            }
            return NO;
        }
        r = r.nextResponder;
    }
    return NO;
}

static void wcl_applyCellAnimation(UIView *cell) {
    if (!cell || !gPrefs.masterEnabled || !gPrefs.msgAnimEnabled) return;
    if ([objc_getAssociatedObject(cell, &kWCLMsgAnimDoneKey) boolValue]) return;
    objc_setAssociatedObject(cell, &kWCLMsgAnimDoneKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    CGFloat dur = MAX(0.15, MIN(1.00, gPrefs.msgAnimDuration));
    NSInteger type = gPrefs.msgAnimType;

    switch (type) {
        case 0: { // 淡入
            cell.alpha = 0.0;
            [UIView animateWithDuration:dur animations:^{ cell.alpha = 1.0; }];
            break;
        }
        case 1: { // 滑入 (从下方滑入)
            cell.alpha = 0.0;
            cell.transform = CGAffineTransformMakeTranslation(0, 36.0);
            [UIView animateWithDuration:dur delay:0 usingSpringWithDamping:0.82 initialSpringVelocity:0.4 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                cell.alpha = 1.0;
                cell.transform = CGAffineTransformIdentity;
            } completion:nil];
            break;
        }
        case 2: { // 缩放
            cell.alpha = 0.0;
            cell.transform = CGAffineTransformMakeScale(0.82, 0.82);
            [UIView animateWithDuration:dur delay:0 usingSpringWithDamping:0.78 initialSpringVelocity:0.5 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                cell.alpha = 1.0;
                cell.transform = CGAffineTransformIdentity;
            } completion:nil];
            break;
        }
        case 3: { // 侧滑 (从右侧滑入)
            cell.alpha = 0.0;
            cell.transform = CGAffineTransformMakeTranslation(60.0, 0);
            [UIView animateWithDuration:dur delay:0 usingSpringWithDamping:0.84 initialSpringVelocity:0.4 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                cell.alpha = 1.0;
                cell.transform = CGAffineTransformIdentity;
            } completion:nil];
            break;
        }
        case 4: { // 旋转
            cell.alpha = 0.0;
            cell.transform = CGAffineTransformConcat(CGAffineTransformMakeRotation((CGFloat)(M_PI / 18.0)), CGAffineTransformMakeScale(0.92, 0.92));
            [UIView animateWithDuration:dur delay:0 usingSpringWithDamping:0.76 initialSpringVelocity:0.5 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                cell.alpha = 1.0;
                cell.transform = CGAffineTransformIdentity;
            } completion:nil];
            break;
        }
        case 5: { // 弹跳
            cell.alpha = 0.0;
            cell.transform = CGAffineTransformMakeScale(0.68, 0.68);
            [UIView animateWithDuration:MAX(0.32, dur) delay:0 usingSpringWithDamping:0.52 initialSpringVelocity:0.85 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                cell.alpha = 1.0;
                cell.transform = CGAffineTransformIdentity;
            } completion:nil];
            break;
        }
        case 6: { // 左滑 (从左侧滑入)
            cell.alpha = 0.0;
            cell.transform = CGAffineTransformMakeTranslation(-60.0, 0);
            [UIView animateWithDuration:dur delay:0 usingSpringWithDamping:0.84 initialSpringVelocity:0.4 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                cell.alpha = 1.0;
                cell.transform = CGAffineTransformIdentity;
            } completion:nil];
            break;
        }
        case 7: { // 翻转 (3D 翻转)
            cell.alpha = 0.0;
            CATransform3D t = CATransform3DIdentity;
            t.m34 = -1.0 / 600.0;
            cell.layer.transform = CATransform3DRotate(t, (CGFloat)(M_PI * 0.35), 1.0, 0.0, 0.0);
            [UIView animateWithDuration:dur delay:0 usingSpringWithDamping:0.82 initialSpringVelocity:0.4 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                cell.alpha = 1.0;
                cell.layer.transform = CATransform3DIdentity;
            } completion:nil];
            break;
        }
        default: {
            cell.alpha = 0.0;
            [UIView animateWithDuration:dur animations:^{ cell.alpha = 1.0; }];
            break;
        }
    }
}

@implementation UITableView (WCLMsgAnimation)

- (void)wcl_animReloadData {
    [self wcl_animReloadData];
    if (!gPrefs.masterEnabled || !gPrefs.msgAnimEnabled) return;
    if (gPrefs.msgAnimOnlyChat && !wcl_isChatTableView(self)) return;

    NSInteger curSections = self.numberOfSections;
    NSNumber *lastSecObj = objc_getAssociatedObject(self, &kWCLMsgAnimLastSecKey);
    objc_setAssociatedObject(self, &kWCLMsgAnimLastSecKey, @(curSections), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    __weak UITableView *weakTable = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        UITableView *tb = weakTable;
        if (!tb || !tb.window) return;
        NSArray<UITableViewCell *> *cells = tb.visibleCells;
        if (cells.count == 0) return;

        if (!lastSecObj) {
            // 首次加载：对最后一条可见消息应用动画
            wcl_applyCellAnimation(cells.lastObject);
        } else {
            NSInteger prevSections = lastSecObj.integerValue;
            if (curSections > prevSections) {
                for (UITableViewCell *cell in cells) {
                    NSIndexPath *ip = [tb indexPathForCell:cell];
                    if (ip && ip.section >= prevSections) {
                        wcl_applyCellAnimation(cell);
                    }
                }
            } else if (!gPrefs.msgAnimOnlyChat) {
                for (UITableViewCell *cell in cells) {
                    wcl_applyCellAnimation(cell);
                }
            }
        }
    });
}

@end

@implementation UITableViewCell (WCLMsgAnimation)

- (void)wcl_animPrepareForReuse {
    [self wcl_animPrepareForReuse];
    objc_setAssociatedObject(self, &kWCLMsgAnimDoneKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@end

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
static void (*orig_edgeEffectLayout)(id, SEL) = NULL;
static void (*orig_softEdgeEffectLayout)(id, SEL) = NULL;
static void (*orig_hardEdgeEffectLayout)(id, SEL) = NULL;

static void wcl_hideNavEdgeEffectView(UIView *v) {
    BOOL hide = (gPrefs.masterEnabled && gPrefs.navHideBg);
    wcl_setViewHiddenByUs(v, hide);
    if (hide) wcl_setBgClearedByUs(v, YES);
}
static void wcl_edgeEffectLayout(UIView *self, SEL _cmd) {
    if (orig_edgeEffectLayout) orig_edgeEffectLayout(self, _cmd);
    wcl_hideNavEdgeEffectView(self);
}
static void wcl_softEdgeEffectLayout(UIView *self, SEL _cmd) {
    if (orig_softEdgeEffectLayout) orig_softEdgeEffectLayout(self, _cmd);
    wcl_hideNavEdgeEffectView(self);
}
static void wcl_hardEdgeEffectLayout(UIView *self, SEL _cmd) {
    if (orig_hardEdgeEffectLayout) orig_hardEdgeEffectLayout(self, _cmd);
    wcl_hideNavEdgeEffectView(self);
}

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
    CGFloat navW = CGRectGetWidth(navBar.bounds);
    for (UIView *sub in navBar.subviews) {
        if (sub.tag == kWCLNavLeftGlassTag || sub.tag == kWCLNavRightGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"ContentView"] || [cls containsString:@"ButtonBar"] ||
            [cls containsString:@"TitleView"] || [sub isKindOfClass:[UIControl class]] ||
            [sub isKindOfClass:[UILabel class]]) {
            continue;
        }
        BOOL isWideOverlay = (navW > 0 && CGRectGetWidth(sub.frame) >= navW * 0.70);
        BOOL isBg = ([cls containsString:@"BarBackground"] ||
                     [cls containsString:@"Backdrop"] ||
                     [cls containsString:@"VisualEffect"] ||
                     [cls containsString:@"EdgeEffect"] ||
                     [cls containsString:@"SoftEdge"] ||
                     [cls containsString:@"HardEdge"] ||
                     [cls containsString:@"BarBg"] ||
                     [cls containsString:@"Shadow"] ||
                     [cls containsString:@"Background"] ||
                     [sub isKindOfClass:[UIVisualEffectView class]] ||
                     isWideOverlay);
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

        CGFloat viewW = CGRectGetWidth(vc.view.bounds);
        for (UIView *sub in vc.view.subviews) {
            if (sub.tag == kWCLGlobalBgTag || sub.tag == kWCLNavGradTag) continue;
            if ([sub isKindOfClass:[UITableView class]] || [sub isKindOfClass:[UICollectionView class]]) {
                wcl_setClipsToBoundsByUs(sub, NO);
                continue;
            }
            if (CGRectGetMinY(sub.frame) <= 4.0 && CGRectGetHeight(sub.frame) <= 135.0 && CGRectGetWidth(sub.frame) >= viewW - 12.0) {
                NSString *sCls = NSStringFromClass([sub class]);
                if ([sCls containsString:@"EdgeEffect"] || [sCls containsString:@"SoftEdge"] ||
                    [sCls containsString:@"HardEdge"] || [sCls containsString:@"NavBar"] ||
                    [sCls containsString:@"BarBackground"] || [sCls containsString:@"TopBar"] ||
                    [sCls containsString:@"VisualEffect"] || [sCls containsString:@"NavBg"] ||
                    [sCls containsString:@"Backdrop"] || [sub isKindOfClass:[UIVisualEffectView class]] ||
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

    // 无自定义壁纸的聊天页（如「微信支付」服务页面）：避免清空 tableView 后透出黑色底窗，改为柔和白雾底
    UIView *chatFogBg = [vc.view viewWithTag:kWCLChatFogBgTag];
    BOOL needChatFogBg = (clearBg && !wallpaper && !(on && gPrefs.globalBgEnabled && wcl_globalBgImage()));
    if (needChatFogBg) {
        if (!chatFogBg) {
            WCLLiquidCapsuleView *fog = [[WCLLiquidCapsuleView alloc] initWithFrame:fullBounds];
            fog.tag = kWCLChatFogBgTag;
            fog.userInteractionEnabled = NO;
            fog.capsuleMode = NO;
            fog.maxCornerRadius = 0.0;
            fog.enableShadow = NO;
            fog.lensClearCenterMode = NO;
            fog.meshEnabled = NO;
            [vc.view insertSubview:fog atIndex:0];
            chatFogBg = fog;
        }
        chatFogBg.hidden = NO;
        if (!CGRectEqualToRect(chatFogBg.frame, fullBounds)) {
            chatFogBg.frame = fullBounds;
        }
        if (vc.view.subviews.firstObject != chatFogBg) {
            [vc.view sendSubviewToBack:chatFogBg];
        }
        BOOL isDarkChat = (vc.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
        chatFogBg.backgroundColor = isDarkChat
            ? [UIColor colorWithWhite:0.10 alpha:0.94]
            : [UIColor colorWithWhite:0.95 alpha:0.94];
        if ([chatFogBg isKindOfClass:[WCLLiquidCapsuleView class]]) {
            WCLLiquidCapsuleView *fog = (WCLLiquidCapsuleView *)chatFogBg;
            CGFloat pageFogAlpha = MAX(0.16, MIN(0.46, gPrefs.bubbleBgAlpha + 0.04));
            [fog syncWithGlobalParams:wcl_dynamicPair(gBubbleInLightBg, gBubbleInDarkBg, pageFogAlpha)];
            fog.blurRadius = MAX(2.6, gPrefs.blurRadius);
            fog.meshEnabled = NO;
            [fog applyBackdropEffectsIfNeeded];
        }
    } else if (chatFogBg) {
        chatFogBg.hidden = YES;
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

    id inputCtrl = wcl_safeObjectIvar(vc, "m_inputController");
    if (inputCtrl) {
        id toolView = wcl_safeObjectIvar(inputCtrl, "m_inputToolView");
        if (!toolView) toolView = wcl_safeCallObjectNoArg(inputCtrl, "getInputToolView");
        if ([toolView isKindOfClass:[UIView class]]) {
            wcl_processChatInputBar((UIView *)toolView);
        }
    }
    for (UIView *sub in vc.view.subviews) {
        if (sub == wallpaper || sub == tableView || sub.tag == kWCLGlobalBgTag || sub.tag == kWCLNavGradTag || sub.tag == kWCLChatFogBgTag) continue;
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

static void wcl_attachElasticFeedback(UIView *v) {
    if (![v isKindOfClass:[UIControl class]]) return;
    if (objc_getAssociatedObject(v, &kWCLElasticHookedKey)) return;
    objc_setAssociatedObject(v, &kWCLElasticHookedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIControl *ctrl = (UIControl *)v;
    [ctrl addTarget:[WCLActionHelper shared] action:@selector(handleElasticTouchDown:) forControlEvents:UIControlEventTouchDown];
    [ctrl addTarget:[WCLActionHelper shared] action:@selector(handleElasticTouchUp:) forControlEvents:(UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel)];
}

static BOOL wcl_hasVisibleGrowText(UIView *v, int depth) {
    if (!v || depth > 4 || v.hidden || v.alpha <= 0.05) return NO;
    if ([NSStringFromClass([v class]) containsString:@"GrowText"] &&
        CGRectGetWidth(v.bounds) >= 80.0 && CGRectGetHeight(v.bounds) >= 20.0) {
        return YES;
    }
    for (UIView *sub in v.subviews) {
        if (wcl_hasVisibleGrowText(sub, depth + 1)) return YES;
    }
    return NO;
}

static void wcl_decorateCompactButton(UIView *btnView, BOOL enabled, BOOL allowVoicePill) {
    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[btnView viewWithTag:kWCLChatBtnTag];
    CGRect b = btnView.bounds;
    BOOL isCircle = (b.size.width >= 24.0 && b.size.width <= 56.0 && b.size.height >= 24.0 && b.size.height <= 56.0);
    BOOL isVoicePill = NO;
    if (allowVoicePill && b.size.width >= 120.0 && b.size.height >= 28.0 && b.size.height <= 56.0) {
        NSString *btnCls = NSStringFromClass([btnView class]);
        NSString *btnTitle = [btnView isKindOfClass:[UIButton class]] ? (((UIButton *)btnView).currentTitle ?: ((UIButton *)btnView).titleLabel.text) : nil;
        if (btnTitle.length > 0 || [btnCls containsString:@"Record"] || [btnCls containsString:@"Voice"]) {
            isVoicePill = YES;
        }
    }

    if (!enabled || btnView.hidden || btnView.alpha <= 0.05 || (!isCircle && !isVoicePill)) {
        if (glass && !glass.hidden) glass.hidden = YES;
        wcl_setBgClearedByUs(btnView, NO);
        wcl_restoreClipsToBoundsByUs(btnView);
        for (UIView *sub in btnView.subviews) wcl_setViewHiddenByUs(sub, NO);
        return;
    }

    // 清除按钮自带底色，并挂载 rdev 液态按压弹性反馈
    wcl_setBgClearedByUs(btnView, YES);
    wcl_attachElasticFeedback(btnView);

    if (isVoicePill) {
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

    // 参考 YanAndFish & rdev：输入框左右按钮采用正圆厚透镜 + 135° 高光 + 极细边缘色散 + 轻模糊
    BOOL dark = (btnView.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    UIColor *btnTint = dark
        ? [UIColor colorWithWhite:1.0 alpha:0.12]
        : [UIColor colorWithWhite:1.0 alpha:0.26];
    [glass syncWithGlobalParams:btnTint];
    glass.refractionNorm = 0.84;
    glass.blurRadius = 1.6;
    glass.meshEnabled = YES;
    [glass applyBackdropEffectsIfNeeded];

    CGRect target;
    if (isCircle) {
        CGFloat side = MAX(36.0, MIN(42.0, MAX(b.size.width, b.size.height) + 2.0));
        target = CGRectMake(round(CGRectGetMidX(b) - side * 0.5),
                            round(CGRectGetMidY(b) - side * 0.5),
                            side, side);
        glass.maxCornerRadius = side * 0.5;
    } else {
        target = CGRectInset(b, -2.0, -1.0);
        glass.maxCornerRadius = CGRectGetHeight(target) * 0.5;
    }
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

    BOOL allowVoicePill = !wcl_hasVisibleGrowText(barView, 0);
    for (UIView *sub in barView.subviews) {
        if (sub.tag == kWCLInputGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        BOOL isInputCtrl = ([cls containsString:@"GrowText"] || [cls containsString:@"TextView"] || [sub isKindOfClass:[UITextView class]]);
        BOOL inTopStrip = (!CGRectIsEmpty(sub.frame) && CGRectGetMinY(sub.frame) < 115.0 && CGRectGetHeight(sub.frame) <= 125.0);

        if ([sub isKindOfClass:[UIButton class]] && inTopStrip) {
            wcl_decorateCompactButton(sub, btnsGlass, allowVoicePill);
        } else if (inTopStrip && !isInputCtrl) {
            for (UIView *child in sub.subviews) {
                if ([child isKindOfClass:[UIButton class]]) {
                    wcl_decorateCompactButton(child, btnsGlass, allowVoicePill);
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

static void wcl_markNativeBubbleImageView(UIImageView *iv, BOOL block);

static void wcl_clearGrowTextNativeBgRecursive(UIView *v, CGFloat refW, CGFloat refH, int depth, BOOL clear) {
    if (!v || depth > 4) return;
    if (v.tag == kWCLInputGlassTag || v.tag == kWCLChatBtnTag) return;

    if ([v isKindOfClass:[UITextView class]] || [v isKindOfClass:[UITextField class]]) {
        wcl_setViewHiddenByUs(v, NO);
        wcl_setBgClearedByUs(v, clear);
        wcl_clearLayersInView(v, CGRectGetWidth(v.bounds), CGRectGetHeight(v.bounds), NO, clear);
        wcl_setInputVisualState(v, clear);
        return;
    }
    if ([v isKindOfClass:[UILabel class]] || [v isKindOfClass:[UIControl class]]) {
        wcl_setBgClearedByUs(v, clear);
        return;
    }
    if ([v isKindOfClass:[UIVisualEffectView class]]) {
        UIVisualEffectView *ev = (UIVisualEffectView *)v;
        wcl_setVisualEffectByUs(ev, clear);
        wcl_setBgClearedByUs(ev, clear);
        wcl_setBgClearedByUs(ev.contentView, clear);
        wcl_setInputVisualState(ev, clear);
        wcl_clearGrowTextNativeBgRecursive(ev.contentView, refW, refH, depth + 1, clear);
        return;
    }
    if ([v isKindOfClass:[UIImageView class]]) {
        CGFloat w = CGRectGetWidth(v.bounds), h = CGRectGetHeight(v.bounds);
        if (w >= refW * 0.50 && h >= 20.0) {
            wcl_markNativeBubbleImageView((UIImageView *)v, clear);
        }
        if (v.subviews.count > 0) {
            for (UIView *sub in [v.subviews copy]) {
                wcl_clearGrowTextNativeBgRecursive(sub, refW, refH, depth + 1, clear);
            }
        }
        return;
    }

    wcl_setBgClearedByUs(v, clear);
    wcl_clearLayersInView(v, refW, refH, NO, clear);
    wcl_setInputVisualState(v, clear);
    if (clear) {
        for (CALayer *sl in [v.layer.sublayers copy]) {
            if ([sl.delegate isKindOfClass:[UIView class]]) continue;
            if (sl.borderWidth > 0.0) sl.borderWidth = 0.0;
        }
    }
    for (UIView *sub in [v.subviews copy]) {
        if (sub.tag == kWCLInputGlassTag || sub.tag == kWCLChatBtnTag) continue;
        wcl_clearGrowTextNativeBgRecursive(sub, refW, refH, depth + 1, clear);
    }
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

    BOOL inputModified = (clearBg || enabled);
    wcl_setBgClearedByUs(self, inputModified);
    wcl_clearLayersInView(self, CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds), NO, inputModified);
    wcl_setInputVisualState(self, inputModified);

    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[self viewWithTag:kWCLInputGlassTag];

    for (UIView *sub in [self.subviews copy]) {
        if (sub.tag == kWCLInputGlassTag) continue;
        wcl_clearGrowTextNativeBgRecursive(sub, CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds), 0, (enabled || clearBg));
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
    if (parent) {
        if (CGRectGetHeight(parent.bounds) <= 140.0 && CGRectGetWidth(parent.bounds) <= CGRectGetWidth(self.bounds) + 48.0) {
            if ([parent isKindOfClass:[UIImageView class]]) {
                wcl_markNativeBubbleImageView((UIImageView *)parent, YES);
            } else {
                wcl_setBgClearedByUs(parent, YES);
                wcl_clearLayersInView(parent, CGRectGetWidth(parent.bounds), CGRectGetHeight(parent.bounds), NO, YES);
                wcl_setInputVisualState(parent, YES);
            }
        }
        // 清理与输入框重叠的同级原生底图/边框视图（防止两行时错位形成双层气泡）
        for (UIView *sib in parent.subviews) {
            if (sib == self || sib.tag == kWCLInputGlassTag || sib.tag == kWCLChatBtnTag) continue;
            if ([sib isKindOfClass:[UILabel class]]) continue;
            if (CGRectIntersectsRect(sib.frame, self.frame) &&
                CGRectGetWidth(sib.frame) >= CGRectGetWidth(self.bounds) * 0.70 &&
                CGRectGetWidth(sib.frame) <= CGRectGetWidth(self.bounds) + 40.0 &&
                CGRectGetHeight(sib.frame) >= 24.0 && CGRectGetHeight(sib.frame) <= 140.0) {
                if ([sib isKindOfClass:[UIImageView class]]) {
                    wcl_markNativeBubbleImageView((UIImageView *)sib, YES);
                } else if ([sib isKindOfClass:[UIControl class]]) {
                    // 仅清理与输入框重叠且隐藏在底下的宽按钮（如语音条残留边框），不影响左右小图标按钮
                    wcl_setBgClearedByUs(sib, YES);
                    wcl_setInputVisualState(sib, YES);
                    UIView *btnGlass = [sib viewWithTag:kWCLChatBtnTag];
                    if (btnGlass) btnGlass.hidden = YES;
                } else if (sib.subviews.count == 0) {
                    wcl_setBgClearedByUs(sib, YES);
                    wcl_setInputVisualState(sib, YES);
                    wcl_setViewHiddenByUs(sib, YES);
                }
            }
        }
    }

    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:self.bounds];
        glass.tag = kWCLInputGlassTag;
        glass.capsuleMode = YES;
        glass.maxCornerRadius = 22.0;
        glass.enableShadow = YES;
        glass.lensClearCenterMode = YES;
        [self insertSubview:glass atIndex:0];
    }
    if (glass.hidden) glass.hidden = NO;

    // 输入框与气泡保持一致的轻白雾液态玻璃参数（白雾版）
    glass.lensClearCenterMode = NO;
    CGFloat inputFogAlpha = MAX(0.16, MIN(0.46, gPrefs.bubbleBgAlpha + 0.04));
    UIColor *inputFogTint = wcl_dynamicPair(gBubbleInLightBg, gBubbleInDarkBg, inputFogAlpha);
    [glass syncWithGlobalParams:inputFogTint];
    glass.refractionNorm = MAX(0.78, wcl_normalizedRefraction());
    glass.blurRadius = MAX(2.6, gPrefs.blurRadius);
    glass.transparentMode = gPrefs.transparentMode;
    glass.meshEnabled = YES;
    [glass applyBackdropEffectsIfNeeded];
    CGRect target = self.bounds;
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
        [glass layoutIfNeeded];
    }
    if (self.subviews.firstObject != glass) [self sendSubviewToBack:glass];
    __weak UIView *weakSelf = self;
    __weak WCLLiquidCapsuleView *weakGlass = glass;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!weakSelf || !weakGlass || weakGlass.hidden) return;
        if (!CGRectEqualToRect(weakGlass.frame, weakSelf.bounds)) {
            weakGlass.frame = weakSelf.bounds;
            [weakGlass setNeedsLayout];
            [weakGlass layoutIfNeeded];
        }
    });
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

#pragma mark - 4. 聊天气泡、自定义字体颜色、红包转账主题气泡与上下文菜单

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
static void (*orig_plusMenuFloatLayout)(id, SEL) = NULL;
static void (*orig_rightTopMenuLayout)(id, SEL) = NULL;
static void (*orig_mmRightTopMenuLayout)(id, SEL) = NULL;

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
        if (sub.tag == kWCLBubbleGlassTag || sub.tag == kWCLVoiceTransGlassTag) continue;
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
        if (sub.tag == kWCLBubbleGlassTag || sub.tag == kWCLVoiceTransGlassTag) continue;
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
        if (sub.tag == kWCLBubbleGlassTag || sub.tag == kWCLVoiceTransGlassTag) continue;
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
        if (sub.tag == kWCLBubbleGlassTag || sub.tag == kWCLVoiceTransGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"Avatar"] || [cls containsString:@"HeadImage"] ||
            [cls containsString:@"Playing"] || [cls containsString:@"VoiceIcon"]) {
            continue;
        }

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
        if (sub.tag == kWCLBubbleGlassTag || sub.tag == kWCLVoiceTransGlassTag || sub.hidden) continue;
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

static void wcl_removeVoiceTransGlasses(UIView *v, UIView *keepGlass, int depth) {
    if (!v || depth > 5) return;
    for (UIView *sub in [v.subviews copy]) {
        if (sub.tag == kWCLVoiceTransGlassTag && sub != keepGlass) {
            [sub removeFromSuperview];
        } else if (sub.subviews.count > 0) {
            wcl_removeVoiceTransGlasses(sub, keepGlass, depth + 1);
        }
    }
}

static void wcl_hideAnyLingeringGlass(UIView *cellView) {
    wcl_unblockReusedViews(cellView, 0);
    wcl_removeExtraBubbleGlasses(cellView, nil, 0);
    wcl_removeVoiceTransGlasses(cellView, nil, 0);
}

static BOOL wcl_viewContainsTransText(UIView *v, int depth) {
    if (!v || depth > 4 || v.hidden || v.alpha <= 0.02) return NO;
    NSString *cls = NSStringFromClass([v class]);
    if ([v isKindOfClass:[UILabel class]] || [v isKindOfClass:[UITextView class]] || [cls containsString:@"RichText"]) {
        return YES;
    }
    for (UIView *sub in v.subviews) {
        if (wcl_viewContainsTransText(sub, depth + 1)) return YES;
    }
    return NO;
}

static void wcl_clearVoiceTransBgRecursive(UIView *v, CGFloat refW, CGFloat refH, int depth, BOOL clear) {
    if (!v || depth > 5) return;
    if (v.tag == kWCLVoiceTransGlassTag || v.tag == kWCLBubbleGlassTag) return;

    NSString *cls = NSStringFromClass([v class]);
    if ([cls containsString:@"HeadImage"] || [cls containsString:@"Avatar"]) return;

    if ([v isKindOfClass:[UILabel class]] ||
        ([v isKindOfClass:[UITextView class]] && ![cls containsString:@"GrowText"]) ||
        [cls containsString:@"RichText"]) {
        wcl_setBgClearedByUs(v, clear);
        if (clear) wcl_setOpaqueByUs(v, NO);
        else wcl_restoreOpaqueByUs(v);
        wcl_clearLayersInView(v, CGRectGetWidth(v.bounds), CGRectGetHeight(v.bounds), NO, clear);
        return;
    }

    if ([v isKindOfClass:[UIImageView class]]) {
        CGFloat w = CGRectGetWidth(v.bounds), h = CGRectGetHeight(v.bounds);
        UIImageView *iv = (UIImageView *)v;
        UIImage *candidate = objc_getAssociatedObject(iv, &kWCLOrigImgKey) ?: iv.image;
        BOOL stretchable = (candidate && !UIEdgeInsetsEqualToEdgeInsets(candidate.capInsets, UIEdgeInsetsZero));
        BOOL isBigBg = (w >= refW * 0.60 && h >= refH * 0.50);
        BOOL namedBg = ([cls containsString:@"Bg"] || [cls containsString:@"Background"] || [cls containsString:@"Bubble"]);
        if (stretchable || isBigBg || namedBg) {
            wcl_markNativeBubbleImageView(iv, clear);
        }
        if (v.subviews.count > 0) {
            for (UIView *sub in [v.subviews copy]) {
                wcl_clearVoiceTransBgRecursive(sub, refW, refH, depth + 1, clear);
            }
        }
        return;
    }

    if ([v isKindOfClass:[UIVisualEffectView class]]) {
        UIVisualEffectView *ev = (UIVisualEffectView *)v;
        wcl_setVisualEffectByUs(ev, clear);
        wcl_setBgClearedByUs(ev, clear);
        wcl_setBgClearedByUs(ev.contentView, clear);
        wcl_clearVoiceTransBgRecursive(ev.contentView, refW, refH, depth + 1, clear);
        return;
    }

    if ([v isKindOfClass:[UIControl class]]) {
        wcl_setBgClearedByUs(v, clear);
        return;
    }

    wcl_setBgClearedByUs(v, clear);
    if (clear) {
        wcl_setOpaqueByUs(v, NO);
        wcl_setLayerVisualsForBubble(v, YES);
    } else {
        wcl_restoreOpaqueByUs(v);
        wcl_setLayerVisualsForBubble(v, NO);
    }
    wcl_clearLayersInView(v, refW, refH, NO, clear);

    for (UIView *sub in [v.subviews copy]) {
        if (sub.tag == kWCLVoiceTransGlassTag || sub.tag == kWCLBubbleGlassTag) continue;
        wcl_clearVoiceTransBgRecursive(sub, refW, refH, depth + 1, clear);
    }
}

static UIView *wcl_findVoiceTransTargetInCell(UIView *cellView, UIView *voiceBgImg, CGRect voiceBubbleInCell) {
    if (!cellView) return nil;

    // 1. 优先通过已知语音转文字 ivar 查找
    static const char *const kTransIvars[] = {
        "m_oTranslateView", "m_translateView", "m_oVoiceTransView", "m_voiceTransView",
        "m_oTranslateBgView", "m_translateBgView", "m_oTransBgView", "m_transBgView",
        "m_oVoiceTextView", "m_voiceTextView", "m_oVoiceTranslateView", "m_voiceTranslateView",
        "m_translateContentView", "m_oTranslateContentView", "m_transTextBgView", "m_voiceTextBgView",
        "m_textBgView", "m_oTextBgView", "m_transView", "m_oTransView", "m_voiceTransBgView",
        "m_oVoiceTransBgView", "m_translateTextBgView", "m_oVoiceTextBgView"
    };
    for (size_t i = 0; i < sizeof(kTransIvars) / sizeof(kTransIvars[0]); i++) {
        id obj = wcl_safeObjectIvar(cellView, kTransIvars[i]);
        if ([obj isKindOfClass:[UIView class]]) {
            UIView *v = (UIView *)obj;
            if (v != voiceBgImg && v.superview && !v.hidden && v.alpha > 0.02 &&
                CGRectGetWidth(v.frame) >= 40.0 && CGRectGetHeight(v.frame) >= 24.0) {
                return v;
            }
        }
    }

    // 2. 几何 + 结构兜底查找：位于语音气泡下方、宽度/高度符合转文字卡片且含文字或背景底色的子视图
    CGFloat cellW = CGRectGetWidth(cellView.bounds);
    BOOL hasVoiceBubble = !CGRectIsEmpty(voiceBubbleInCell);
    CGFloat minAllowedY = hasVoiceBubble ? (CGRectGetMaxY(voiceBubbleInCell) - 8.0) : 0.0;

    NSMutableArray<UIView *> *searchRoots = [NSMutableArray arrayWithObject:cellView];
    if (voiceBgImg && voiceBgImg.superview && voiceBgImg.superview != cellView) {
        [searchRoots addObject:voiceBgImg.superview];
    }

    UIView *best = nil;
    CGFloat bestScore = 0.0;

    for (UIView *root in searchRoots) {
        for (UIView *sub in root.subviews) {
            if (sub == voiceBgImg || sub.tag == kWCLBubbleGlassTag || sub.tag == kWCLVoiceTransGlassTag) continue;
            if (sub.hidden || sub.alpha <= 0.02) continue;
            NSString *sCls = NSStringFromClass([sub class]);
            if ([sCls containsString:@"HeadImage"] || [sCls containsString:@"Avatar"] ||
                [sCls containsString:@"Time"] || [sCls containsString:@"Playing"] ||
                [sCls containsString:@"VoiceIcon"]) {
                continue;
            }

            CGRect rInCell = [sub.superview convertRect:sub.frame toView:cellView];
            CGFloat w = CGRectGetWidth(rInCell);
            CGFloat h = CGRectGetHeight(rInCell);
            if (w < 48.0 || h < 26.0 || w > cellW * 0.90) continue;
            if (hasVoiceBubble && CGRectGetMinY(rInCell) < minAllowedY) continue;

            BOOL hasOpaqueBg = ((sub.backgroundColor && CGColorGetAlpha(sub.backgroundColor.CGColor) > 0.05) ||
                                (sub.layer.backgroundColor && CGColorGetAlpha(sub.layer.backgroundColor) > 0.05));
            BOOL hasText = wcl_viewContainsTransText(sub, 0);
            BOOL isBgImg = [sub isKindOfClass:[UIImageView class]];
            BOOL isTransNamed = ([sCls containsString:@"Trans"] || [sCls containsString:@"Text"]);

            if (hasText || hasOpaqueBg || isBgImg || isTransNamed) {
                CGFloat score = w * h;
                if (hasText) score *= 1.5;
                if (hasOpaqueBg) score *= 1.3;
                if (isTransNamed) score *= 1.2;
                if (score > bestScore) {
                    bestScore = score;
                    best = sub;
                }
            }
        }
    }
    return best;
}

static void wcl_updateVoiceTransGlass(UIView *cellView, UIView *voiceBgImg, CGRect voiceBubbleInCell, BOOL isOutgoing) {
    if (!cellView || CGRectIsEmpty(cellView.bounds)) return;
    NSString *clsName = NSStringFromClass([cellView class]);
    if (![clsName containsString:@"Voice"] && ![clsName containsString:@"Trans"]) return;

    UIView *transView = wcl_findVoiceTransTargetInCell(cellView, voiceBgImg, voiceBubbleInCell);
    BOOL enabled = (gPrefs.masterEnabled && gPrefs.bubbleEnabled);

    if (!transView) {
        wcl_removeVoiceTransGlasses(cellView, nil, 0);
        return;
    }

    NSString *tCls = NSStringFromClass([transView class]);
    BOOL isLeafBgImg = ([transView isKindOfClass:[UIImageView class]] && transView.subviews.count == 0);
    BOOL isLeafText = ([transView isKindOfClass:[UILabel class]] ||
                       [transView isKindOfClass:[UITextView class]] ||
                       [tCls containsString:@"RichText"]);
    UIView *glassHost = (isLeafBgImg || isLeafText) ? transView.superview : transView;
    if (!glassHost) return;

    CGRect targetFrame = (glassHost == transView) ? transView.bounds : transView.frame;
    if (CGRectGetWidth(targetFrame) < 36.0 || CGRectGetHeight(targetFrame) < 22.0) return;

    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[glassHost viewWithTag:kWCLVoiceTransGlassTag];
    if (!enabled) {
        if (glass) glass.hidden = YES;
        wcl_clearVoiceTransBgRecursive(transView, CGRectGetWidth(targetFrame), CGRectGetHeight(targetFrame), 0, NO);
        wcl_applyBubbleTextColors(transView, isOutgoing, NO, 0);
        wcl_restoreClipsToBoundsByUs(transView);
        return;
    }

    wcl_clearVoiceTransBgRecursive(transView, CGRectGetWidth(targetFrame), CGRectGetHeight(targetFrame), 0, YES);
    wcl_setClipsToBoundsByUs(transView, NO);

    // 如果转文字内容是单独子视图或兄弟视图，统一应用气泡文字颜色
    wcl_applyBubbleTextColors(transView, isOutgoing, YES, 0);
    if (isLeafText) {
        UIColor *txtColor = isOutgoing
            ? wcl_dynamicPair(gBubbleOutLightText, gBubbleOutDarkText, 1.0)
            : wcl_dynamicPair(gBubbleInLightText, gBubbleInDarkText, 1.0);
        wcl_trySetTextColorOnObject(transView, txtColor, NO);
    }

    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:targetFrame];
        glass.tag = kWCLVoiceTransGlassTag;
        glass.userInteractionEnabled = NO;
        glass.capsuleMode = YES;
        glass.enableShadow = YES;
        glass.backgroundColor = [UIColor clearColor];
        glass.opaque = NO;
        if (glassHost == transView) {
            [glassHost insertSubview:glass atIndex:0];
        } else {
            [glassHost insertSubview:glass belowSubview:transView];
        }
    }
    wcl_removeVoiceTransGlasses(cellView, glass, 0);

    if (glass.hidden) glass.hidden = NO;
    // 轻白雾液态玻璃：更透背景 + 柔和白雾底色 + 边缘折射与高光（白雾版）
    glass.lensClearCenterMode = NO;
    CGFloat fogAlpha = MAX(0.16, MIN(0.46, gPrefs.bubbleBgAlpha + 0.04));
    UIColor *tint = isOutgoing
        ? wcl_dynamicPair(gBubbleOutLightBg, gBubbleOutDarkBg, fogAlpha)
        : wcl_dynamicPair(gBubbleInLightBg, gBubbleInDarkBg, fogAlpha);
    [glass syncWithGlobalParams:tint];
    glass.refractionNorm = MAX(0.78, wcl_normalizedRefraction());
    glass.blurRadius = MAX(2.6, gPrefs.blurRadius);
    glass.transparentMode = gPrefs.transparentMode;
    glass.meshEnabled = YES;
    glass.maxCornerRadius = 20.0;
    glass.segmentMode = WCLBubbleSegmentSingle;
    [glass applyBackdropEffectsIfNeeded];

    if (!CGRectEqualToRect(glass.frame, targetFrame)) {
        glass.frame = targetFrame;
        [glass setNeedsLayout];
    }
    if (glassHost == transView) {
        if (glassHost.subviews.firstObject != glass) {
            [glassHost sendSubviewToBack:glass];
        }
    }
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
        NSString *clsName = NSStringFromClass([cellView class]);
        if ([clsName containsString:@"Voice"] || [clsName containsString:@"Trans"]) {
            wcl_updateVoiceTransGlass(cellView, nil, CGRectZero, wcl_isOutgoingCell(cellView, cellView.bounds, cellView));
        }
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

    wcl_clearAllNativeBubbleBackgrounds(cellView, cellView, bubbleInCell, 0, YES);
    if (bgImg) {
        wcl_markNativeBubbleImageView(bgImg, YES);
    }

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

    // 轻白雾液态玻璃：更透背景 + 柔和白雾底色 + 边缘折射与高光（白雾版）
    glass.lensClearCenterMode = NO;
    CGFloat fogAlpha = MAX(0.16, MIN(0.46, gPrefs.bubbleBgAlpha + 0.04));
    UIColor *tint = isOutgoing
        ? wcl_dynamicPair(gBubbleOutLightBg, gBubbleOutDarkBg, fogAlpha)
        : wcl_dynamicPair(gBubbleInLightBg, gBubbleInDarkBg, fogAlpha);
    [glass syncWithGlobalParams:tint];
    glass.refractionNorm = MAX(0.78, wcl_normalizedRefraction());
    glass.blurRadius = MAX(2.6, gPrefs.blurRadius);
    glass.transparentMode = gPrefs.transparentMode;
    glass.meshEnabled = YES;
    glass.maxCornerRadius = isPay ? 22.0 : 20.0;
    [glass applyBackdropEffectsIfNeeded];
// 自动检测微信长文字/长网址拆分的上/中/下分段（优先读取 SubViewModel，其次按贴边几何判断）
    WCLBubbleSegment segMode = WCLBubbleSegmentSingle;
    if (!isPay) {
        BOOL resolvedByVM = NO;
        id vm = wcl_safeCallObjectNoArg(cellView, "viewModel");
        if (vm && [NSStringFromClass([vm class]) containsString:@"SubViewModel"]) {
            id parent = wcl_safeCallObjectNoArg(vm, "parentModel") ?: wcl_safeObjectIvar(vm, "m_parentModel");
            id subs = parent ? (wcl_safeCallObjectNoArg(parent, "subViewModels") ?: wcl_safeObjectIvar(parent, "m_subViewModels")) : nil;
            if ([subs isKindOfClass:[NSArray class]] && ((NSArray *)subs).count > 1) {
                NSUInteger idx = [(NSArray *)subs indexOfObject:vm];
                if (idx != NSNotFound) {
                    resolvedByVM = YES;
                    if (idx == 0) segMode = WCLBubbleSegmentTop;
                    else if (idx == ((NSArray *)subs).count - 1) segMode = WCLBubbleSegmentBottom;
                    else segMode = WCLBubbleSegmentMiddle;
                }
            }
        }
        if (!resolvedByVM) {
            CGFloat cellH = CGRectGetHeight(cellView.bounds);
            BOOL touchesTop = (CGRectGetMinY(bubbleInCell) <= 2.0);
            BOOL touchesBot = (CGRectGetMaxY(bubbleInCell) >= cellH - 2.0);
            if (touchesTop && touchesBot) segMode = WCLBubbleSegmentMiddle;
            else if (touchesBot) segMode = WCLBubbleSegmentTop;
            else if (touchesTop) segMode = WCLBubbleSegmentBottom;
        }
    }
    if (glass.segmentMode != segMode) {
        glass.segmentMode = segMode;
        [glass setNeedsLayout];
    }
    CGRect target = rawFrame;
    if (!usedFallback && CGRectGetWidth(target) >= 44.0) {
        if (isOutgoing) {
            target.size.width -= 3.0;
        } else {
            target.origin.x += 3.0;
            target.size.width -= 3.0;
        }
    }
// 分段气泡直接对齐到外层 UITableViewCell 的真实上下边界，彻底消除 cell 间的细缝
    if (segMode != WCLBubbleSegmentSingle) {
        wcl_setClipsToBoundsByUs(container, NO);
        if (cellView != container) wcl_setClipsToBoundsByUs(cellView, NO);

        UIView *rowCell = cellView;
        while (rowCell && ![rowCell isKindOfClass:[UITableViewCell class]]) {
            rowCell = rowCell.superview;
        }
        CGRect rowInContainer = rowCell
            ? [rowCell convertRect:rowCell.bounds toView:container]
            : container.bounds;
        CGFloat px = 1.0 / MAX([UIScreen mainScreen].scale, 2.0);

        if (segMode == WCLBubbleSegmentTop || segMode == WCLBubbleSegmentMiddle) {
            CGFloat bottomEdge = round(CGRectGetMaxY(rowInContainer) / px) * px;
            if (bottomEdge > CGRectGetMaxY(target)) {
                target.size.height = bottomEdge - target.origin.y;
            }
        }
        if (segMode == WCLBubbleSegmentBottom || segMode == WCLBubbleSegmentMiddle) {
            CGFloat topEdge = round(CGRectGetMinY(rowInContainer) / px) * px;
            if (target.origin.y > topEdge) {
                target.size.height += (target.origin.y - topEdge);
                target.origin.y = topEdge;
            }
        }
    } else {
        wcl_restoreClipsToBoundsByUs(container);
        if (cellView != container) wcl_restoreClipsToBoundsByUs(cellView);
    }
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
        [glass setNeedsLayout];
    }
    if (container.subviews.firstObject != glass) {
        [container sendSubviewToBack:glass];
    }

    // 同步处理语音消息下方的「语音转文字」卡片
    wcl_updateVoiceTransGlass(cellView, bgImg, bubbleInCell, isOutgoing);
}

static void (*orig_voiceLayoutSubviews)(id, SEL) = NULL;
static void (*orig_voiceUpdateTrans)(id, SEL) = NULL;

static void wcl_voiceLayoutContent(UIView *self, SEL _cmd) {
    if (orig_voiceLayoutContent) orig_voiceLayoutContent(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_voiceLayoutSubviews(UIView *self, SEL _cmd) {
    if (orig_voiceLayoutSubviews) orig_voiceLayoutSubviews(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_voiceUpdateTrans(UIView *self, SEL _cmd) {
    if (orig_voiceUpdateTrans) orig_voiceUpdateTrans(self, _cmd);
    wcl_updateBubbleGlass(self);
}

static void wcl_clearContextMenuBgRecursive(UIView *v, CGFloat refW, CGFloat refH, int depth, BOOL clear) {
    if (!v || depth > 5) return;
    if (v.tag == kWCLMenuGlassTag) return;

    // 仅清理菜单自身的大面积背景图/背景层，绝不误伤菜单按钮内的小图标与按钮布局
    if ([v isKindOfClass:[UIImageView class]]) {
        UIImageView *iv = (UIImageView *)v;
        CGFloat w = CGRectGetWidth(iv.bounds), h = CGRectGetHeight(iv.bounds);
        BOOL isMenuBigBg = (w >= refW * 0.65 && h >= refH * 0.55);
        if (isMenuBigBg) {
            wcl_markNativeBubbleImageView(iv, clear);
        }
        return;
    }

    if ([v isKindOfClass:[UILabel class]] || [v isKindOfClass:[UIControl class]]) {
        wcl_setBgClearedByUs(v, clear);
        return;
    }

    wcl_setBgClearedByUs(v, clear);
    if (clear) {
        wcl_setOpaqueByUs(v, NO);
    } else {
        wcl_restoreOpaqueByUs(v);
    }
    wcl_clearLayersInView(v, refW, refH, NO, clear);

    for (UIView *sub in [v.subviews copy]) {
        if (sub.tag == kWCLMenuGlassTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        BOOL hasInteractive = wcl_containsInteractiveOrInput(sub);

        if ([sub isKindOfClass:[UIVisualEffectView class]]) {
            UIVisualEffectView *ev = (UIVisualEffectView *)sub;
            wcl_setVisualEffectByUs(ev, clear);
            wcl_setBgClearedByUs(ev, clear);
            wcl_setBgClearedByUs(ev.contentView, clear);
            if (!hasInteractive && ev.contentView.subviews.count == 0) {
                wcl_setViewHiddenByUs(ev, clear);
            } else {
                wcl_clearContextMenuBgRecursive(ev.contentView, refW, refH, depth + 1, clear);
            }
            continue;
        }

        BOOL isArrowOrBg = ([cls containsString:@"Arrow"] || [cls containsString:@"Triangle"] ||
                            [cls containsString:@"Background"] || [cls containsString:@"Platter"] ||
                            [cls containsString:@"Backdrop"] || [cls containsString:@"Shadow"]);
        if (isArrowOrBg && !hasInteractive && sub.subviews.count == 0) {
            wcl_setViewHiddenByUs(sub, clear);
            continue;
        }

        if (sub.subviews.count > 0 || [sub isKindOfClass:[UIImageView class]]) {
            wcl_clearContextMenuBgRecursive(sub, refW, refH, depth + 1, clear);
        }
    }
}

static void wcl_decorateContextMenu(UIView *menuView) {
    if (!menuView || CGRectIsEmpty(menuView.bounds)) return;
    CGFloat mw = CGRectGetWidth(menuView.bounds);
    CGFloat mh = CGRectGetHeight(menuView.bounds);
    if (mw < 60.0 || mh < 28.0) return;

    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[menuView viewWithTag:kWCLMenuGlassTag];
    BOOL on = (gPrefs.masterEnabled && gPrefs.menuGlassEnabled);
    if (!on) {
        if (glass) glass.hidden = YES;
        wcl_clearContextMenuBgRecursive(menuView, mw, mh, 0, NO);
        return;
    }

    wcl_clearContextMenuBgRecursive(menuView, mw, mh, 0, YES);

    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:menuView.bounds];
        glass.tag = kWCLMenuGlassTag;
        glass.userInteractionEnabled = NO;
        glass.capsuleMode = NO;
        glass.maxCornerRadius = 18.0;
        glass.enableShadow = YES;
        [menuView insertSubview:glass atIndex:0];
    }
    glass.hidden = NO;
    if (!CGRectEqualToRect(glass.frame, menuView.bounds)) {
        glass.frame = menuView.bounds;
    }

    // 与聊天气泡一致的晶莹液态玻璃参数
    UIColor *menuTint = wcl_dynamicPair(gBubbleInLightBg, gBubbleInDarkBg, gPrefs.bubbleBgAlpha);
    [glass syncWithGlobalParams:menuTint];
    glass.refractionNorm = MAX(0.75, wcl_normalizedRefraction());
    glass.blurRadius = MAX(1.2, MIN(3.0, gPrefs.blurRadius));
    glass.transparentMode = YES;
    glass.meshEnabled = YES;
    [glass applyBackdropEffectsIfNeeded];
    [glass setNeedsLayout];
    if (menuView.subviews.firstObject != glass) [menuView sendSubviewToBack:glass];
}

// 主页右上角「+」号菜单液态玻璃化（晶莹剔透 + 彻底去黑边 + 保留原生点击响应）
static void wcl_stylePlusMenuItemsRecursive(UIView *v, UIColor *fgColor, BOOL apply, int depth) {
    if (!v || depth > 5) return;
    if (v.tag == kWCLPlusMenuGlassTag) return;

    if ([v isKindOfClass:[UIControl class]]) {
        wcl_setBgClearedByUs(v, apply);
    }
    if ([v isKindOfClass:[UILabel class]]) {
        wcl_trySetTextColorOnObject(v, fgColor, !apply);
        return;
    }
    if ([v isKindOfClass:[UIImageView class]]) {
        UIImageView *iv = (UIImageView *)v;
        CGFloat w = CGRectGetWidth(iv.bounds), h = CGRectGetHeight(iv.bounds);
        if (w >= 12.0 && w <= 38.0 && h >= 12.0 && h <= 38.0 && iv.image && iv.subviews.count == 0) {
            if (apply) {
                if (iv.image.renderingMode != UIImageRenderingModeAlwaysTemplate) {
                    iv.image = [iv.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
                }
                iv.tintColor = fgColor;
            }
            return;
        }
    }
    CGFloat w = CGRectGetWidth(v.bounds), h = CGRectGetHeight(v.bounds);
    if (w >= 60.0 && h > 0.0 && h <= 1.5 && v.subviews.count == 0) {
        if (apply) {
            BOOL dark = (v.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
            v.backgroundColor = dark
                ? [UIColor colorWithWhite:1.0 alpha:0.14]
                : [UIColor colorWithWhite:0.0 alpha:0.08];
        }
        return;
    }
    for (UIView *sub in v.subviews) {
        wcl_stylePlusMenuItemsRecursive(sub, fgColor, apply, depth + 1);
    }
}

static UIView *wcl_findPlusMenuCardView(UIView *rootView) {
    if (!rootView) return nil;
    static const char *const kCardIvars[] = { "m_viewContent", "m_contentView", "m_menuView", "m_bgView", "m_tableView" };
    for (size_t i = 0; i < sizeof(kCardIvars) / sizeof(kCardIvars[0]); i++) {
        id obj = wcl_safeObjectIvar(rootView, kCardIvars[i]);
        if ([obj isKindOfClass:[UIView class]]) {
            UIView *v = (UIView *)obj;
            CGFloat w = CGRectGetWidth(v.frame), h = CGRectGetHeight(v.frame);
            if (w >= 100.0 && w <= 280.0 && h >= 80.0 && h <= 460.0) return v;
        }
    }
    CGFloat rw = CGRectGetWidth(rootView.bounds), rh = CGRectGetHeight(rootView.bounds);
    if (rw >= 100.0 && rw <= 280.0 && rh >= 80.0 && rh <= 460.0) {
        return rootView;
    }
    UIView *best = nil;
    CGFloat bestArea = 0;
    for (UIView *sub in rootView.subviews) {
        if (sub.hidden || sub.tag == kWCLPlusMenuGlassTag) continue;
        CGFloat w = CGRectGetWidth(sub.frame), h = CGRectGetHeight(sub.frame);
        if (w >= 100.0 && w <= 280.0 && h >= 80.0 && h <= 460.0 && CGRectGetMaxX(sub.frame) >= rw * 0.50) {
            if (w * h > bestArea) {
                bestArea = w * h;
                best = sub;
            }
        }
    }
    return best;
}

static void wcl_hidePlusMenuDecorationLayers(UIView *v, BOOL clear) {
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

    // 微信右上角「+」菜单常用 CAShapeLayer 绘制圆角黑底和顶部小三角（其 frame 常为 CGRectZero），必须无视 frame 直接隐藏
    NSArray<CALayer *> *sublayers = [v.layer.sublayers copy];
    for (CALayer *layer in sublayers) {
        if ([layer.delegate isKindOfClass:[UIView class]]) continue;
        BOOL isDecorLayer = ([layer isKindOfClass:[CAShapeLayer class]] ||
                             [layer isKindOfClass:[CAGradientLayer class]] ||
                             (layer.backgroundColor && CGColorGetAlpha(layer.backgroundColor) > 0.01) ||
                             layer.contents != nil);
        if (isDecorLayer) {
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

static void wcl_clearPlusMenuNativeBgRecursive(UIView *v, CGFloat cardW, CGFloat cardH, int depth, BOOL clear) {
    if (!v || depth > 6) return;
    if (v.tag == kWCLPlusMenuGlassTag) return;

    if ([v isKindOfClass:[UIImageView class]]) {
        wcl_markNativeBubbleImageView((UIImageView *)v, clear);
    } else if (![v isKindOfClass:[UILabel class]]) {
        wcl_setBgClearedByUs(v, clear);
        if (clear) {
            wcl_setOpaqueByUs(v, NO);
            wcl_setLayerVisualsForBubble(v, YES);
        } else {
            wcl_restoreOpaqueByUs(v);
            wcl_setLayerVisualsForBubble(v, NO);
        }
    }
    wcl_hidePlusMenuDecorationLayers(v, clear);

    for (UIView *sub in [v.subviews copy]) {
        if (sub.tag == kWCLPlusMenuGlassTag) continue;
        if ([sub isKindOfClass:[UILabel class]]) {
            wcl_setBgClearedByUs(sub, clear);
            continue;
        }
        CGFloat w = CGRectGetWidth(sub.frame), h = CGRectGetHeight(sub.frame);
        BOOL hasInteractive = wcl_containsInteractiveOrInput(sub);

        if ([sub isKindOfClass:[UIVisualEffectView class]]) {
            UIVisualEffectView *ev = (UIVisualEffectView *)sub;
            wcl_setVisualEffectByUs(ev, clear);
            wcl_setBgClearedByUs(ev, clear);
            wcl_setBgClearedByUs(ev.contentView, clear);
            if (!hasInteractive && ev.contentView.subviews.count == 0) {
                wcl_setViewHiddenByUs(ev, clear);
            } else {
                wcl_setViewHiddenByUs(ev, NO);
                wcl_clearPlusMenuNativeBgRecursive(ev.contentView, cardW, cardH, depth + 1, clear);
            }
            continue;
        }
        if ([sub isKindOfClass:[UIImageView class]]) {
            // 仅保留菜单项内部的小图标；顶部小三角箭头（通常在最上方或高度<=18）和大黑底图一律清除
            BOOL isMenuSmallIcon = (w >= 14.0 && w <= 36.0 && h >= 14.0 && h <= 36.0 &&
                                    CGRectGetMinY(sub.frame) >= 8.0 && sub.subviews.count == 0);
            if (!isMenuSmallIcon) {
                wcl_markNativeBubbleImageView((UIImageView *)sub, clear);
                if (sub.subviews.count > 0) {
                    wcl_clearPlusMenuNativeBgRecursive(sub, cardW, cardH, depth + 1, clear);
                }
                continue;
            }
            continue;
        }
        // 分割线保留给样式函数柔化，不直接隐藏
        BOOL isSeparatorLine = (w >= 60.0 && h > 0.0 && h <= 1.5 && sub.subviews.count == 0);
        if (isSeparatorLine) continue;

        // 纯装饰深色底块（无子视图、非文字、非按钮）直接清除并隐藏
        if (!hasInteractive && sub.subviews.count == 0) {
            wcl_setBgClearedByUs(sub, clear);
            wcl_hidePlusMenuDecorationLayers(sub, clear);
            wcl_setViewHiddenByUs(sub, clear);
            continue;
        }

        // 含子视图或交互按钮的容器：绝不隐藏，仅清空背景色/边框/装饰层并继续递归
        wcl_setViewHiddenByUs(sub, NO);
        wcl_clearPlusMenuNativeBgRecursive(sub, cardW, cardH, depth + 1, clear);
    }
}

static void wcl_clearPlusMenuIvars(UIView *target, BOOL clear) {
    if (!target) return;
    static const char *const kPlusBgIvars[] = {
        "m_bgImageView", "m_backgroundImageView", "m_bgView", "m_backgroundView",
        "m_arrowImageView", "m_arrowView", "m_triangleImageView", "m_triangleView",
        "m_maskView", "m_blurView", "m_visualEffectView", "m_shadowView", "m_borderView"
    };
    for (size_t i = 0; i < sizeof(kPlusBgIvars) / sizeof(kPlusBgIvars[0]); i++) {
        id obj = wcl_safeObjectIvar(target, kPlusBgIvars[i]);
        if ([obj isKindOfClass:[UIImageView class]]) {
            wcl_markNativeBubbleImageView((UIImageView *)obj, clear);
        } else if ([obj isKindOfClass:[UIVisualEffectView class]]) {
            UIVisualEffectView *ev = (UIVisualEffectView *)obj;
            wcl_setVisualEffectByUs(ev, clear);
            wcl_setBgClearedByUs(ev, clear);
            wcl_setBgClearedByUs(ev.contentView, clear);
            if (!wcl_containsInteractiveOrInput(ev) && ev.contentView.subviews.count == 0) {
                wcl_setViewHiddenByUs(ev, clear);
            }
        } else if ([obj isKindOfClass:[UIView class]]) {
            UIView *v = (UIView *)obj;
            if (v.tag == kWCLPlusMenuGlassTag) continue;
            wcl_setBgClearedByUs(v, clear);
            wcl_setLayerVisualsForBubble(v, clear);
            wcl_hidePlusMenuDecorationLayers(v, clear);
            if (!wcl_containsInteractiveOrInput(v) && v.subviews.count == 0) {
                wcl_setViewHiddenByUs(v, clear);
            }
        }
    }
}

static void wcl_decoratePlusMenu(UIView *rootView) {
    if (!rootView || CGRectIsEmpty(rootView.bounds)) return;
    UIView *card = wcl_findPlusMenuCardView(rootView);
    if (!card || CGRectIsEmpty(card.bounds)) return;

    WCLLiquidCapsuleView *glass = (WCLLiquidCapsuleView *)[card viewWithTag:kWCLPlusMenuGlassTag];
    BOOL on = (gPrefs.masterEnabled && gPrefs.menuGlassEnabled);
    BOOL dark = (card.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    UIColor *fgColor = dark
        ? [UIColor colorWithWhite:0.96 alpha:1.0]
        : [UIColor colorWithWhite:0.10 alpha:1.0];

    CGFloat cardW = CGRectGetWidth(card.bounds);
    CGFloat cardH = CGRectGetHeight(card.bounds);

    if (!on) {
        if (glass) glass.hidden = YES;
        wcl_clearPlusMenuIvars(rootView, NO);
        wcl_clearPlusMenuIvars(card, NO);
        wcl_clearPlusMenuNativeBgRecursive(card, cardW, cardH, 0, NO);
        wcl_restoreClipsToBoundsByUs(card);
        wcl_stylePlusMenuItemsRecursive(card, fgColor, NO, 0);
        return;
    }

    // 1. 清除 rootView 与 card 上所有已知背景/箭头 ivar 及内部黑色背景图、CAShapeLayer 黑底/三角
    wcl_setViewHiddenByUs(card, NO);
    wcl_setClipsToBoundsByUs(card, NO);
    wcl_clearPlusMenuIvars(rootView, YES);
    wcl_clearPlusMenuIvars(card, YES);
    wcl_clearPlusMenuNativeBgRecursive(card, cardW, cardH, 0, YES);

    // 2. 向上沿父视图链（直到 rootView）清除位于 card 背后的黑色背景容器、UIImageView 底图与顶部小三角
    UIView *parent = card.superview;
    int upDepth = 0;
    while (parent && upDepth < 4) {
        CGFloat pw = CGRectGetWidth(parent.bounds);
        // 若父视图本身是菜单容器（非全屏透明点击遮罩），直接清空其自身背景图/底色/边框
        if (pw > 0 && pw <= 300.0) {
            if ([parent isKindOfClass:[UIImageView class]]) {
                wcl_markNativeBubbleImageView((UIImageView *)parent, YES);
            } else {
                wcl_setBgClearedByUs(parent, YES);
                wcl_setOpaqueByUs(parent, NO);
                wcl_setLayerVisualsForBubble(parent, YES);
            }
            wcl_clearPlusMenuIvars(parent, YES);
        }
        wcl_hidePlusMenuDecorationLayers(parent, YES);

        CGRect cardInParent = [card.superview convertRect:card.frame toView:parent];
        CGRect expanded = CGRectInset(cardInParent, -24.0, -28.0);
        for (UIView *sib in [parent.subviews copy]) {
            if (sib == card || sib.tag == kWCLPlusMenuGlassTag) continue;
            if (CGRectIntersectsRect(sib.frame, expanded) &&
                CGRectGetWidth(sib.frame) <= cardW + 48.0 &&
                CGRectGetHeight(sib.frame) <= cardH + 52.0) {
                BOOL sibHasInteractive = wcl_containsInteractiveOrInput(sib);
                if ([sib isKindOfClass:[UIImageView class]]) {
                    wcl_markNativeBubbleImageView((UIImageView *)sib, YES);
                } else {
                    wcl_setBgClearedByUs(sib, YES);
                    wcl_setLayerVisualsForBubble(sib, YES);
                    wcl_hidePlusMenuDecorationLayers(sib, YES);
                    if (!sibHasInteractive && sib.subviews.count == 0) {
                        wcl_setViewHiddenByUs(sib, YES);
                    }
                }
            }
        }
        if (parent == rootView) break;
        parent = parent.superview;
        upDepth++;
    }

    // 3. 替换为与聊天气泡完全一致的晶莹剔透厚透镜液态玻璃（userInteractionEnabled=NO 确保不挡点击）
    if (!glass) {
        glass = [[WCLLiquidCapsuleView alloc] initWithFrame:card.bounds];
        glass.tag = kWCLPlusMenuGlassTag;
        glass.userInteractionEnabled = NO;
        glass.capsuleMode = NO;
        glass.maxCornerRadius = 18.0;
        glass.enableShadow = YES;
        [card insertSubview:glass atIndex:0];
    }
    glass.hidden = NO;
    CGRect target = card.bounds;
    if (!CGRectEqualToRect(glass.frame, target)) {
        glass.frame = target;
    }

    // 与聊天气泡一致的晶莹通透参数
    UIColor *plusTint = wcl_dynamicPair(gBubbleInLightBg, gBubbleInDarkBg, gPrefs.bubbleBgAlpha);
    [glass syncWithGlobalParams:plusTint];
    glass.refractionNorm = MAX(0.75, wcl_normalizedRefraction());
    glass.blurRadius = MAX(1.2, MIN(3.0, gPrefs.blurRadius));
    glass.transparentMode = YES;
    glass.meshEnabled = YES;
    [glass applyBackdropEffectsIfNeeded];
    [glass setNeedsLayout];
    if (card.subviews.firstObject != glass) [card sendSubviewToBack:glass];

    wcl_stylePlusMenuItemsRecursive(card, fgColor, YES, 0);
}

static void wcl_plusMenuFloatLayout(UIView *self, SEL _cmd) {
    if (orig_plusMenuFloatLayout) orig_plusMenuFloatLayout(self, _cmd);
    wcl_decoratePlusMenu(self);
}
static void wcl_rightTopMenuLayout(UIView *self, SEL _cmd) {
    if (orig_rightTopMenuLayout) orig_rightTopMenuLayout(self, _cmd);
    wcl_decoratePlusMenu(self);
}
static void wcl_mmRightTopMenuLayout(UIView *self, SEL _cmd) {
    if (orig_mmRightTopMenuLayout) orig_mmRightTopMenuLayout(self, _cmd);
    wcl_decoratePlusMenu(self);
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
            id cell = ((id (*)(id, SEL, SEL, id, NSString *))objc_msgSend)(cellCls, cellSel, @selector(wcl_openSettingsFromWeChat), self, @"液态玻璃 3.3");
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
    @autoreleasepool {
        wcl_loadPrefs();

        // 1. 微信主页底栏 (WCDFloatingTabBarView 悬浮椭圆 + 原背景透明 + 修复双排底栏)
        Class tabBarClass = [UITabBar class];
        WCDSwizzleInstanceMethod(tabBarClass, @selector(layoutSubviews), @selector(wcd_layoutSubviews));
        WCDSwizzleInstanceMethod(tabBarClass, @selector(setSelectedItem:), @selector(wcd_setSelectedItem:));
        Class mmTabBarCls = NSClassFromString(@"MMTabBar");
        if (mmTabBarCls && wcl_classDefinesOwnMethod(mmTabBarCls, @selector(layoutSubviews))) {
            wcl_hookVoidNoArgMethod("MMTabBar", @selector(layoutSubviews), (IMP)wcd_mmTabBarLayoutSubviews, (IMP *)&orig_mmTabBarLayoutSubviews);
        }
        Class mmTabBarItemCls = NSClassFromString(@"MMTabBarItemView");
        if (mmTabBarItemCls && wcl_classDefinesOwnMethod(mmTabBarItemCls, @selector(layoutSubviews))) {
            wcl_hookVoidNoArgMethod("MMTabBarItemView", @selector(layoutSubviews), (IMP)wcd_mmTabBarItemLayoutSubviews, (IMP *)&orig_mmTabBarItemLayoutSubviews);
        }

        // 1.5 全局页面跳转过渡动画 (淡入淡出 / 翻页)
        Class navCtrlCls = [UINavigationController class];
        WCDSwizzleInstanceMethod(navCtrlCls, @selector(pushViewController:animated:), @selector(wcl_pushViewController:animated:));
        WCDSwizzleInstanceMethod(navCtrlCls, @selector(popViewControllerAnimated:), @selector(wcl_popViewControllerAnimated:));
        WCDSwizzleInstanceMethod(navCtrlCls, @selector(popToViewController:animated:), @selector(wcl_popToViewController:animated:));
        WCDSwizzleInstanceMethod(navCtrlCls, @selector(popToRootViewControllerAnimated:), @selector(wcl_popToRootViewControllerAnimated:));

        // 1.6 全局消息/列表动画 (8种动画)
        WCDSwizzleInstanceMethod([UITableView class], @selector(reloadData), @selector(wcl_animReloadData));
        WCDSwizzleInstanceMethod([UITableViewCell class], @selector(prepareForReuse), @selector(wcl_animPrepareForReuse));

        // 2. 主页 Tab 控制器（全局背景 + 主页顶栏透明 + 顶栏渐变）
        wcl_hookVoidNoArgMethod("UINavigationBar", @selector(layoutSubviews), (IMP)wcl_navBarLayoutSubviews, (IMP *)&orig_navBarLayoutSubviews);
        wcl_hookVoidObjMethod("UINavigationBar", @selector(setBackgroundColor:), (IMP)wcl_navBarSetBgColor, (IMP *)&orig_navBarSetBgColor);
        wcl_hookVoidObjMethod("UINavigationBar", @selector(setBarTintColor:), (IMP)wcl_navBarSetBarTintColor, (IMP *)&orig_navBarSetBarTintColor);
        wcl_hookVoidNoArgMethod("MMNavigationBarEdgeEffectView", @selector(layoutSubviews), (IMP)wcl_edgeEffectLayout, (IMP *)&orig_edgeEffectLayout);
        wcl_hookVoidNoArgMethod("MMNavigationBarSoftEdgeEffectView", @selector(layoutSubviews), (IMP)wcl_softEdgeEffectLayout, (IMP *)&orig_softEdgeEffectLayout);
        wcl_hookVoidNoArgMethod("MMNavigationBarHardEdgeEffectView", @selector(layoutSubviews), (IMP)wcl_hardEdgeEffectLayout, (IMP *)&orig_hardEdgeEffectLayout);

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

        // 4. 聊天输入框底栏透明与搜索框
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
        if (voiceCls) {
            if (wcl_classDefinesOwnMethod(voiceCls, layoutContentSel)) {
                wcl_hookVoidNoArgMethod("VoiceMessageCellView", layoutContentSel, (IMP)wcl_voiceLayoutContent, (IMP *)&orig_voiceLayoutContent);
            }
            if (wcl_classDefinesOwnMethod(voiceCls, @selector(layoutSubviews))) {
                wcl_hookVoidNoArgMethod("VoiceMessageCellView", @selector(layoutSubviews), (IMP)wcl_voiceLayoutSubviews, (IMP *)&orig_voiceLayoutSubviews);
            }
            SEL transStatusSel = NSSelectorFromString(@"updateTranslateStatus");
            if (wcl_classDefinesOwnMethod(voiceCls, transStatusSel)) {
                wcl_hookVoidNoArgMethod("VoiceMessageCellView", transStatusSel, (IMP)wcl_voiceUpdateTrans, (IMP *)&orig_voiceUpdateTrans);
            }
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
        Class plusFloatCls = NSClassFromString(@"MainFrameActionFloatView");
        if (plusFloatCls) {
            wcl_hookVoidNoArgMethod("MainFrameActionFloatView", @selector(layoutSubviews), (IMP)wcl_plusMenuFloatLayout, (IMP *)&orig_plusMenuFloatLayout);
        }
        Class rightTopMenuCls = NSClassFromString(@"RightTopMenuView");
        if (rightTopMenuCls) {
            wcl_hookVoidNoArgMethod("RightTopMenuView", @selector(layoutSubviews), (IMP)wcl_rightTopMenuLayout, (IMP *)&orig_rightTopMenuLayout);
        }
        Class mmRightTopMenuCls = NSClassFromString(@"MMMainFrameRightTopMenu");
        if (mmRightTopMenuCls) {
            wcl_hookVoidNoArgMethod("MMMainFrameRightTopMenu", @selector(layoutSubviews), (IMP)wcl_mmRightTopMenuLayout, (IMP *)&orig_mmRightTopMenuLayout);
        }

        // 6. 微信原生设置页入口
        Class settingCls = NSClassFromString(@"NewSettingViewController");
        if (settingCls) {
            class_addMethod(settingCls, @selector(wcl_openSettingsFromWeChat), (IMP)wcl_openSettingsFromWeChat, "v@:");
            wcl_hookVoidNoArgMethod("NewSettingViewController", NSSelectorFromString(@"reloadTableData"), (IMP)wcl_reloadTableData, (IMP *)&orig_reloadTableData);
        }
    }
}