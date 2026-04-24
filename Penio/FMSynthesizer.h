#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>

typedef NS_ENUM(NSInteger, FMSynthesizerPreset) {
    FMSynthesizerPresetPiano = 0,
    FMSynthesizerPresetOrgan,
    FMSynthesizerPresetBass,
    FMSynthesizerPresetBrass,
    FMSynthesizerPresetStrings,
    FMSynthesizerPresetSynth,
    FMSynthesizerPresetCount
};

typedef struct {
    Float32 attack;
    Float32 decay;
    Float32 sustain;
    Float32 release;
} ADSREnvelope;

typedef struct {
    Float32 frequency;
    Float32 amplitude;
    Float32 phase;
} Oscillator;

typedef struct {
    Oscillator carrier;
    Oscillator modulator;
    Float32 modulationIndex;
    ADSREnvelope envelope;
    Float32 currentAmplitude;
    Float32 envelopePhase;
    BOOL isActive;
    BOOL isReleased;
    NSInteger midiNote;
    NSInteger velocity;
} FMVoice;

@interface FMSynthesizer : NSObject

@property (nonatomic, assign) FMSynthesizerPreset currentPreset;
@property (nonatomic, assign) Float32 masterVolume;
@property (nonatomic, assign) NSInteger polyphony;
@property (nonatomic, assign) Float32 sampleRate;

- (instancetype)init;
- (void)render:(AudioBufferList *)ioData frameCount:(UInt32)frameCount sampleRate:(Float64)sampleRate;
- (void)noteOn:(NSInteger)midiNote velocity:(NSInteger)velocity;
- (void)noteOff:(NSInteger)midiNote;
- (void)allNotesOff;
- (void)loadPreset:(FMSynthesizerPreset)preset;

@end
