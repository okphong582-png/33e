// Menu/OSCompat.mm

#import <UIKit/UIKit.h>

extern "C" bool ___isOSVersionAtLeast1(int major, int minor, int patch);

extern "C" bool ___isOSVersionAtLeast1(int major, int minor, int patch) {
    NSString *ver = [UIDevice currentDevice].systemVersion ?: @"0.0.0";
    NSArray<NSString *> *parts = [ver componentsSeparatedByString:@"."];

    int curMaj   = (int)((parts.count > 0) ? parts[0].intValue : 0);
    int curMin   = (int)((parts.count > 1) ? parts[1].intValue : 0);
    int curPatch = (int)((parts.count > 2) ? parts[2].intValue : 0);

    if (curMaj != major)   return curMaj > major;
    if (curMin != minor)   return curMin > minor;
    return curPatch >= patch;
}
