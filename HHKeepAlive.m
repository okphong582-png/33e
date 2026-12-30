#import "HHKeepAlive.h"
#import "HHCrash.h"

#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>

static NSData *HHSilentWAV(void)
{
    // 1 second, 8 kHz, mono, 16-bit PCM of pure silence.
    const uint32_t rate = 8000;
    const uint32_t frames = rate;
    const uint32_t dataBytes = frames * 2;
    NSMutableData *d = [NSMutableData dataWithLength:44 + dataBytes];
    uint8_t *p = d.mutableBytes;
    memcpy(p, "RIFF", 4);
    uint32_t chunk = 36 + dataBytes;
    memcpy(p + 4, &chunk, 4);
    memcpy(p + 8, "WAVEfmt ", 8);
    uint32_t fmtSize = 16;
    memcpy(p + 16, &fmtSize, 4);
    uint16_t format = 1, channels = 1, blockAlign = 2, bits = 16;
    uint32_t byteRate = rate * 1 * 2;
    memcpy(p + 20, &format, 2);
    memcpy(p + 22, &channels, 2);
    memcpy(p + 24, &rate, 4);
    memcpy(p + 28, &byteRate, 4);
    memcpy(p + 32, &blockAlign, 2);
    memcpy(p + 34, &bits, 2);
    memcpy(p + 36, "data", 4);
    memcpy(p + 40, &dataBytes, 4);
    return d; // sample area stays zeroed
}

@interface HHKeepAlive ()
@property (nonatomic, assign) BOOL running;
@property (nonatomic, strong) AVAudioSession *session;
@property (nonatomic, strong) AVAudioPlayer *player;
@property (nonatomic, strong) NSTimer *renewTimer;
@property (nonatomic, strong) dispatch_source_t bgTimer;
@property (nonatomic, assign) UIBackgroundTaskIdentifier task;
@end

@implementation HHKeepAlive

- (instancetype)init {
    if ((self = [super init])) {
        _task = UIBackgroundTaskInvalid;
    }
    return self;
}

- (void)renewTask {
    if (!self.running) return;
    UIApplication *app = UIApplication.sharedApplication;
    if (self.task != UIBackgroundTaskInvalid) {
        [app endBackgroundTask:self.task];
        self.task = UIBackgroundTaskInvalid;
    }
    __weak typeof(self) weakSelf = self;
    self.task = [app beginBackgroundTaskWithName:@"HHKeepAlive"
                               expirationHandler:^{
        HHLogLine(@"keepalive: bg task expired, re-arming");
        [weakSelf renewTask];
    }];
    NSError *error = nil;
    [self.session setActive:YES error:&error];
    if (error) {
        HHLogLine(@"keepalive: setActive failed: %@", error.localizedDescription);
    }
    if (self.player && !self.player.isPlaying) {
        [self.player play];
    }
}

- (void)start {
    if (self.running) return;
    self.running = YES;

    self.session = [AVAudioSession sharedInstance];
    NSError *error = nil;
    [self.session setCategory:AVAudioSessionCategoryPlayback
                  withOptions:AVAudioSessionCategoryOptionMixWithOthers
                        error:&error];
    if (error) {
        HHLogLine(@"keepalive: setCategory failed: %@", error.localizedDescription);
    }
    [self.session setActive:YES error:&error];
    if (error) {
        HHLogLine(@"keepalive: setActive failed: %@", error.localizedDescription);
    }

    NSData *wav = HHSilentWAV();
    self.player = [[AVAudioPlayer alloc] initWithData:wav error:&error];
    if (!self.player) {
        HHLogLine(@"keepalive: AVAudioPlayer FAILED: %@",
                  error.localizedDescription ?: @"unknown");
    } else {
        self.player.volume = 0.0f;
        self.player.numberOfLoops = -1;
        [self.player prepareToPlay];
        BOOL playing = [self.player play];
        HHLogLine(@"keepalive: player play=%d duration=%.2f",
                  playing ? 1 : 0, self.player.duration);
    }

    [NSNotificationCenter.defaultCenter addObserver:self
        selector:@selector(interruption:)
        name:AVAudioSessionInterruptionNotification object:nil];

    [self renewTask];
    self.renewTimer = [NSTimer scheduledTimerWithTimeInterval:15.0
                                                       target:self
                                                     selector:@selector(tick:)
                                                     userInfo:nil repeats:YES];
    dispatch_queue_t q = dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0);
    self.bgTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);
    if (self.bgTimer) {
        __weak typeof(self) weakSelf = self;
        dispatch_source_set_timer(self.bgTimer,
                                  dispatch_time(DISPATCH_TIME_NOW, 15 * NSEC_PER_SEC),
                                  15 * NSEC_PER_SEC, 1 * NSEC_PER_SEC);
        dispatch_source_set_event_handler(self.bgTimer, ^{
            dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf renewTask]; });
        });
        dispatch_resume(self.bgTimer);
    }
    HHLogLine(@"keepalive: started (silent WAV + background task)");
}

- (void)tick:(NSTimer *)timer {
    (void)timer;
    [self renewTask];
}

- (void)interruption:(NSNotification *)note {
    if (!self.running) return;
    NSNumber *type = note.userInfo[AVAudioSessionInterruptionTypeKey];
    if (type.unsignedIntegerValue == AVAudioSessionInterruptionTypeEnded) {
        [self renewTask];
        HHLogLine(@"keepalive: interruption ended, resuming");
    }
}

- (void)stop {
    if (!self.running) return;
    self.running = NO;
    [self.renewTimer invalidate];
    self.renewTimer = nil;
    if (self.bgTimer) {
        dispatch_source_cancel(self.bgTimer);
        self.bgTimer = nil;
    }
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [self.player stop];
    self.player = nil;
    [self.session setActive:NO
        withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
              error:nil];
    if (self.task != UIBackgroundTaskInvalid) {
        [UIApplication.sharedApplication endBackgroundTask:self.task];
        self.task = UIBackgroundTaskInvalid;
    }
    HHLogLine(@"keepalive: stopped");
}

@end
