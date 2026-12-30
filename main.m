#import <UIKit/UIKit.h>
#import "HHAppDelegate.h"
#import "HHCrash.h"

int main(int argc, char *argv[]) {
    @autoreleasepool {
        HHLogInstallCrashHandlers();
        HHLogLine(@"main() start");
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([HHAppDelegate class]));
    }
}
