#import "MizzeStreamer.h"
// HUDMainWindow.mm - THÊM SWIZZLE HOẶC OVERRIDE TẤT CẢ METHOD LIÊN QUAN ĐẾN ROTATE

#import "HUDMainWindow.h"
#import "UIAutoRotatingWindow.h"
#include "KabraxHide.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>


@implementation HUDMainWindow

+ (BOOL)_isSystemWindow { return YES; }
- (BOOL)_isWindowServerHostingManaged { return NO; }
- (BOOL)_isSecure { return MizzeStreamerEnabled(); }
- (BOOL)_shouldCreateContextAsSecure { return MizzeStreamerEnabled(); }

- (BOOL)_shouldControlAutorotation {
    return YES;
}

- (BOOL)_shouldAutorotate {
    return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskAll;
}

- (BOOL)_usesWindowServerHitTesting {
    return YES;
}

- (BOOL)_ignoresHitTest {
    return NO;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super _initWithFrame:frame attached:YES];

    if (self)
    {
        self.backgroundColor = UIColor.clearColor;
        self.autoresizingMask =
            UIViewAutoresizingFlexibleWidth |
            UIViewAutoresizingFlexibleHeight;
    }

    return self;
}

@end
// _UIRootWindow supplies the root binding description and an unassociated
// UIWindowScene. A plain attached UIWindow still needs the legacy SBS service.
static Class MizzeNativeRootWindowClass(void) {
    static Class result=Nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class base=objc_getClass("_UIRootWindow");
        if(!base||![base isSubclassOfClass:UIWindow.class]||
           !class_getInstanceMethod(base,@selector(initWithScreen:)))return;
        result=objc_allocateClassPair(base,"MizzeHUDRootWindow",0);
        if(!result)return;
        // Preserve capture and input policy without overriding UIKit's binding,
        // initializer, visibility assertions, or context ownership.
        for(NSString *name in @[@"_isSecure",@"_shouldCreateContextAsSecure",
            @"_shouldControlAutorotation",@"_shouldAutorotate",
            @"supportedInterfaceOrientations",@"_usesWindowServerHitTesting",@"_ignoresHitTest"]) {
            SEL selector=NSSelectorFromString(name);
            Method method=class_getInstanceMethod(HUDMainWindow.class,selector);
            if(method)class_addMethod(result,selector,method_getImplementation(method),method_getTypeEncoding(method));
        }
        Method system=class_getClassMethod(HUDMainWindow.class,@selector(_isSystemWindow));
        if(system)class_addMethod(object_getClass(result),@selector(_isSystemWindow),method_getImplementation(system),method_getTypeEncoding(system));
        objc_registerClassPair(result);
    });
    return result;
}
BOOL MizzeHUDUsesNativeBinding(UIWindow *window) {
    Class root=objc_getClass("MizzeHUDRootWindow");
    return root&&[window isKindOfClass:root];
}
UIWindow *MizzeCreateHUDWindow(void) {
    Class legacy=objc_getClass("SBSAccessibilityWindowHostingController");
    if(class_getInstanceMethod(legacy,NSSelectorFromString(@"registerWindowWithContextID:atLevel:")))
        return [[HUDMainWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];
    Class root=MizzeNativeRootWindowClass();
    if(!root)return nil;
    @try {
        id allocated=[root alloc];
        UIWindow *window=((id(*)(id,SEL,id))objc_msgSend)(allocated,NSSelectorFromString(@"initWithScreen:"),UIScreen.mainScreen);
        window.backgroundColor=UIColor.clearColor;
        window.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        return window;
    } @catch(NSException *exception) { return nil; }
}
BOOL MizzeHUDNativeBindingReady(UIWindow *window) {
    if(!MizzeHUDUsesNativeBinding(window))return NO;
    @try {
        SEL binderSEL=NSSelectorFromString(@"_contextBinder"),boundSEL=NSSelectorFromString(@"_boundContext");
        if(![window respondsToSelector:binderSEL]||![window respondsToSelector:boundSEL])return NO;
        id binder=((id(*)(id,SEL))objc_msgSend)(window,binderSEL);
        id context=((id(*)(id,SEL))objc_msgSend)(window,boundSEL);
        SEL attached=NSSelectorFromString(@"_attachedBindablePointersAsCopy:");
        SEL bindingLayer=NSSelectorFromString(@"_bindingLayer");
        if(!binder||!context||![binder respondsToSelector:attached]||
           ![window respondsToSelector:bindingLayer]||![context respondsToSelector:@selector(layer)]||
           ![context respondsToSelector:NSSelectorFromString(@"contextId")])return NO;
        NSPointerArray *attachedPointers=((id(*)(id,SEL,BOOL))objc_msgSend)(binder,attached,YES);
        if(![attachedPointers.allObjects containsObject:window])return NO;
        id layer=((id(*)(id,SEL))objc_msgSend)(context,@selector(layer));
        unsigned contextID=((unsigned(*)(id,SEL))objc_msgSend)(context,NSSelectorFromString(@"contextId"));
        unsigned windowID=((unsigned(*)(id,SEL))objc_msgSend)(window,NSSelectorFromString(@"_contextId"));
        id expectedLayer=((id(*)(id,SEL))objc_msgSend)(window,bindingLayer);
        return layer&&layer==expectedLayer&&contextID&&contextID==windowID;
    } @catch(NSException *exception) { return NO; }
}
