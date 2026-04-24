#import "PianoViewController.h"
#import "PianoKeyView.h"
#import "FMSynthesizer.h"

@interface PianoViewController () <PianoKeyViewDelegate>

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIView *keysContainer;
@property (nonatomic, strong) NSMutableArray *whiteKeys;
@property (nonatomic, strong) NSMutableArray *blackKeys;
@property (nonatomic, strong) NSMutableDictionary *activeTouches;

@property (nonatomic, assign) NSInteger startMidiNote;
@property (nonatomic, assign) NSInteger totalKeys;

@end

@implementation PianoViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    
    self.startMidiNote = 48;
    self.totalKeys = 36;
    self.activeTouches = [NSMutableDictionary dictionary];
    
    [self setupUI];
    [self setupAudioEngine];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self.audioEngine start];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [self.audioEngine stop];
}

- (void)setupUI {
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    
    self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.scrollView.showsHorizontalScrollIndicator = NO;
    self.scrollView.showsVerticalScrollIndicator = NO;
    [self.view addSubview:self.scrollView];
    
    self.keysContainer = [[UIView alloc] init];
    self.keysContainer.multipleTouchEnabled = YES;
    self.keysContainer.userInteractionEnabled = YES;
    [self.scrollView addSubview:self.keysContainer];
    
    self.whiteKeys = [NSMutableArray array];
    self.blackKeys = [NSMutableArray array];
    
    [self createPianoKeys];
    [self layoutKeys];
}

- (void)createPianoKeys {
    CGFloat whiteKeyWidth = 40.0;
    CGFloat whiteKeyHeight = 200.0;
    CGFloat blackKeyWidth = 25.0;
    CGFloat blackKeyHeight = 120.0;
    
    NSInteger whiteKeyIndex = 0;
    
    for (NSInteger i = 0; i < self.totalKeys; i++) {
        NSInteger midiNote = self.startMidiNote + i;
        NSInteger noteInOctave = midiNote % 12;
        BOOL isBlackKey = (noteInOctave == 1 || noteInOctave == 3 || noteInOctave == 6 || noteInOctave == 8 || noteInOctave == 10);
        
        PianoKeyView *keyView = [[PianoKeyView alloc] init];
        keyView.midiNote = midiNote;
        keyView.isBlackKey = isBlackKey;
        keyView.delegate = self;
        keyView.exclusiveTouch = NO;
        keyView.multipleTouchEnabled = YES;
        
        if (isBlackKey) {
            keyView.frame = CGRectMake(0, 0, blackKeyWidth, blackKeyHeight);
            keyView.backgroundColor = [UIColor blackColor];
            [self.blackKeys addObject:keyView];
            [self.keysContainer addSubview:keyView];
        } else {
            keyView.frame = CGRectMake(0, 0, whiteKeyWidth, whiteKeyHeight);
            keyView.backgroundColor = [UIColor whiteColor];
            [self.whiteKeys addObject:keyView];
            [self.keysContainer addSubview:keyView];
            whiteKeyIndex++;
        }
    }
}

- (void)layoutKeys {
    CGFloat whiteKeyWidth = 40.0;
    CGFloat blackKeyWidth = 25.0;
    CGFloat whiteKeyHeight = 200.0;
    
    NSInteger whiteKeyIndex = 0;
    CGFloat totalWidth = 0;
    
    for (NSInteger i = 0; i < self.totalKeys; i++) {
        NSInteger midiNote = self.startMidiNote + i;
        NSInteger noteInOctave = midiNote % 12;
        BOOL isBlackKey = (noteInOctave == 1 || noteInOctave == 3 || noteInOctave == 6 || noteInOctave == 8 || noteInOctave == 10);
        
        if (isBlackKey) {
            PianoKeyView *blackKey = [self.blackKeys objectAtIndex:[self indexOfBlackKeyForMidiNote:midiNote]];
            CGFloat xPosition = whiteKeyIndex * whiteKeyWidth - blackKeyWidth / 2;
            blackKey.frame = CGRectMake(xPosition, 0, blackKeyWidth, blackKey.frame.size.height);
            [self.keysContainer bringSubviewToFront:blackKey];
        } else {
            PianoKeyView *whiteKey = [self.whiteKeys objectAtIndex:whiteKeyIndex];
            whiteKey.frame = CGRectMake(whiteKeyIndex * whiteKeyWidth, 0, whiteKeyWidth, whiteKeyHeight);
            whiteKeyIndex++;
        }
    }
    
    totalWidth = self.whiteKeys.count * whiteKeyWidth;
    self.keysContainer.frame = CGRectMake(0, 0, totalWidth, whiteKeyHeight);
    self.scrollView.contentSize = CGSizeMake(totalWidth, whiteKeyHeight);
    
    CGFloat centerOffset = (self.scrollView.contentSize.width - self.scrollView.frame.size.width) / 2;
    if (centerOffset > 0) {
        [self.scrollView setContentOffset:CGPointMake(centerOffset, 0) animated:NO];
    }
}

- (NSInteger)indexOfBlackKeyForMidiNote:(NSInteger)midiNote {
    for (NSInteger i = 0; i < self.blackKeys.count; i++) {
        PianoKeyView *key = [self.blackKeys objectAtIndex:i];
        if (key.midiNote == midiNote) {
            return i;
        }
    }
    return NSNotFound;
}

- (void)setupAudioEngine {
    self.audioEngine = [[AudioEngine alloc] init];
    self.audioEngine.synthesizer = [[FMSynthesizer alloc] init];
}

#pragma mark - PianoKeyViewDelegate

- (void)pianoKeyDidPress:(PianoKeyView *)keyView withVelocity:(CGFloat)velocity {
    [self.audioEngine noteOn:keyView.midiNote velocity:velocity * 127];
}

- (void)pianoKeyDidRelease:(PianoKeyView *)keyView {
    [self.audioEngine noteOff:keyView.midiNote];
}

#pragma mark - Touch Handling

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *touch in touches) {
        CGPoint location = [touch locationInView:self.keysContainer];
        PianoKeyView *touchedKey = [self keyAtPoint:location];
        
        if (touchedKey && ![self.activeTouches objectForKey:touch]) {
            CGFloat velocity = [self calculateVelocityForTouch:touch];
            [self.activeTouches setObject:touchedKey forKey:touch];
            [touchedKey setPressed:YES withVelocity:velocity];
        }
    }
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *touch in touches) {
        CGPoint location = [touch locationInView:self.keysContainer];
        PianoKeyView *currentKey = [self keyAtPoint:location];
        PianoKeyView *previousKey = [self.activeTouches objectForKey:touch];
        
        if (currentKey != previousKey) {
            if (previousKey) {
                [previousKey setPressed:NO withVelocity:0];
                [self.activeTouches removeObjectForKey:touch];
            }
            
            if (currentKey) {
                CGFloat velocity = [self calculateVelocityForTouch:touch];
                [self.activeTouches setObject:currentKey forKey:touch];
                [currentKey setPressed:YES withVelocity:velocity];
            }
        }
    }
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *touch in touches) {
        PianoKeyView *key = [self.activeTouches objectForKey:touch];
        if (key) {
            [key setPressed:NO withVelocity:0];
            [self.activeTouches removeObjectForKey:touch];
        }
    }
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self touchesEnded:touches withEvent:event];
}

- (PianoKeyView *)keyAtPoint:(CGPoint)point {
    for (PianoKeyView *blackKey in self.blackKeys) {
        if (CGRectContainsPoint(blackKey.frame, point) && !blackKey.hidden) {
            return blackKey;
        }
    }
    
    for (PianoKeyView *whiteKey in self.whiteKeys) {
        if (CGRectContainsPoint(whiteKey.frame, point)) {
            return whiteKey;
        }
    }
    
    return nil;
}

- (CGFloat)calculateVelocityForTouch:(UITouch *)touch {
    if (@available(iOS 9.1, *)) {
        if (touch.force > 0 && touch.maximumPossibleForce > 0) {
            CGFloat normalizedForce = touch.force / touch.maximumPossibleForce;
            return MIN(1.0, normalizedForce * 1.5);
        }
    }
    
    return 0.7;
}

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
    [self.audioEngine stop];
}

- (void)dealloc {
    NSLog(@"PianoViewController dealloc started");
    
    [self.audioEngine stop];
    self.audioEngine = nil;
    
    NSLog(@"PianoViewController dealloc completed");
}

@end
