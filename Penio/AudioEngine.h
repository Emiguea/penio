#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import "FMSynthesizer.h"

@class FMSynthesizer;

@interface AudioEngine : NSObject

@property (nonatomic, assign) AudioUnit audioUnit;
@property (nonatomic, assign) Float64 sampleRate;
@property (nonatomic, assign) NSInteger bufferSize;
@property (nonatomic, assign) BOOL isRunning;
@property (nonatomic, assign) Float32 masterVolume;

@property (nonatomic, strong) FMSynthesizer *synthesizer;

- (instancetype)init;
- (BOOL)start;
- (void)stop;

- (void)noteOn:(NSInteger)midiNote velocity:(NSInteger)velocity;
- (void)noteOff:(NSInteger)midiNote;
- (void)allNotesOff;

@end
