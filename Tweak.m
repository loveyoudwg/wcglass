#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#import <stdlib.h>

// LiquidGlass 3.1 — 已替换为新版悬浮椭圆底栏 (WCDFloatingTabBarView)，保留其余全部功能。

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

static NSString *const kWCLSettingsChangedNote    = @"WCLiquidGlass2SettingsDidChange";

// View Tags
static const NSInteger kWCDFloatingBarTag    = 0x57434409;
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

static void w
