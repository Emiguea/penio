#import "FMSynthesizer.h"
#import <Accelerate/Accelerate.h>

#define MAX_POLYPHONY 16
#define TWO_PI 6.283185307179586

static __inline__ Float32 midiNoteToFrequency(NSInteger midiNote) {
    return 440.0 * pow(2.0, (midiNote - 69) / 12.0);
}

static __inline__ Float32 generateSineWave(Float32 phase) {
    return sin(phase);
}

static __inline__ Float32 calculateEnvelope(FMVoice *voice, Float32 sampleRate) {
    Float32 time = voice->envelopePhase / sampleRate;
    
    if (!voice->isReleased) {
        if (time < voice->envelope.attack) {
            return time / voice->envelope.attack;
        } else if (time < voice->envelope.attack + voice->envelope.decay) {
            Float32 decayTime = time - voice->envelope.attack;
            return 1.0 - (1.0 - voice->envelope.sustain) * (decayTime / voice->envelope.decay);
        } else {
            return voice->envelope.sustain;
        }
    } else {
        Float32 releaseTime = time - voice->envelope.attack - voice->envelope.decay;
        if (releaseTime < 0) releaseTime = 0;
        
        if (releaseTime < voice->envelope.release) {
            return voice->envelope.sustain * (1.0 - releaseTime / voice->envelope.release);
        } else {
            return 0.0;
        }
    }
}

@implementation FMSynthesizer {
    FMVoice _voices[MAX_POLYPHONY];
    NSMutableDictionary *_noteToVoiceMap;
    dispatch_semaphore_t _renderSemaphore;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _sampleRate = 44100.0;
        _polyphony = MAX_POLYPHONY;
        _masterVolume = 0.5f;
        _currentPreset = FMSynthesizerPresetPiano;
        _noteToVoiceMap = [NSMutableDictionary dictionary];
        _renderSemaphore = dispatch_semaphore_create(1);
        
        [self initializeVoices];
        [self loadPreset:FMSynthesizerPresetPiano];
        
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(presetChanged:)
                                                     name:@"PresetChangedNotification"
                                                   object:nil];
        
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(volumeChanged:)
                                                     name:@"VolumeChangedNotification"
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)initializeVoices {
    for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
        memset(&_voices[i], 0, sizeof(FMVoice));
        _voices[i].isActive = NO;
        _voices[i].isReleased = NO;
        _voices[i].midiNote = -1;
    }
}

- (void)presetChanged:(NSNotification *)notification {
    NSNumber *presetNumber = notification.userInfo[@"preset"];
    if (presetNumber) {
        [self loadPreset:presetNumber.integerValue];
    }
}

- (void)volumeChanged:(NSNotification *)notification {
    NSNumber *volumeNumber = notification.userInfo[@"volume"];
    if (volumeNumber) {
        self.masterVolume = volumeNumber.floatValue;
    }
}

- (void)loadPreset:(FMSynthesizerPreset)preset {
    self.currentPreset = preset;
    
    switch (preset) {
        case FMSynthesizerPresetPiano:
            [self loadPianoPreset];
            break;
        case FMSynthesizerPresetOrgan:
            [self loadOrganPreset];
            break;
        case FMSynthesizerPresetBass:
            [self loadBassPreset];
            break;
        case FMSynthesizerPresetBrass:
            [self loadBrassPreset];
            break;
        case FMSynthesizerPresetStrings:
            [self loadStringsPreset];
            break;
        case FMSynthesizerPresetSynth:
            [self loadSynthPreset];
            break;
        default:
            [self loadPianoPreset];
            break;
    }
}

- (void)loadPianoPreset {
    for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
        _voices[i].carrier.frequency = 0.0;
        _voices[i].carrier.amplitude = 0.8;
        _voices[i].carrier.phase = 0.0;
        
        _voices[i].modulator.frequency = 0.0;
        _voices[i].modulator.amplitude = 3.0;
        _voices[i].modulator.phase = 0.0;
        
        _voices[i].modulationIndex = 2.5;
        
        _voices[i].envelope.attack = 0.01;
        _voices[i].envelope.decay = 0.5;
        _voices[i].envelope.sustain = 0.3;
        _voices[i].envelope.release = 0.8;
    }
}

- (void)loadOrganPreset {
    for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
        _voices[i].carrier.frequency = 0.0;
        _voices[i].carrier.amplitude = 0.7;
        _voices[i].carrier.phase = 0.0;
        
        _voices[i].modulator.frequency = 0.0;
        _voices[i].modulator.amplitude = 1.5;
        _voices[i].modulator.phase = 0.0;
        
        _voices[i].modulationIndex = 1.5;
        
        _voices[i].envelope.attack = 0.005;
        _voices[i].envelope.decay = 0.1;
        _voices[i].envelope.sustain = 0.8;
        _voices[i].envelope.release = 0.3;
    }
}

- (void)loadBassPreset {
    for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
        _voices[i].carrier.frequency = 0.0;
        _voices[i].carrier.amplitude = 0.9;
        _voices[i].carrier.phase = 0.0;
        
        _voices[i].modulator.frequency = 0.0;
        _voices[i].modulator.amplitude = 5.0;
        _voices[i].modulator.phase = 0.0;
        
        _voices[i].modulationIndex = 4.0;
        
        _voices[i].envelope.attack = 0.001;
        _voices[i].envelope.decay = 0.3;
        _voices[i].envelope.sustain = 0.6;
        _voices[i].envelope.release = 0.5;
    }
}

- (void)loadBrassPreset {
    for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
        _voices[i].carrier.frequency = 0.0;
        _voices[i].carrier.amplitude = 0.7;
        _voices[i].carrier.phase = 0.0;
        
        _voices[i].modulator.frequency = 0.0;
        _voices[i].modulator.amplitude = 2.5;
        _voices[i].modulator.phase = 0.0;
        
        _voices[i].modulationIndex = 3.0;
        
        _voices[i].envelope.attack = 0.05;
        _voices[i].envelope.decay = 0.2;
        _voices[i].envelope.sustain = 0.7;
        _voices[i].envelope.release = 0.4;
    }
}

- (void)loadStringsPreset {
    for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
        _voices[i].carrier.frequency = 0.0;
        _voices[i].carrier.amplitude = 0.6;
        _voices[i].carrier.phase = 0.0;
        
        _voices[i].modulator.frequency = 0.0;
        _voices[i].modulator.amplitude = 1.8;
        _voices[i].modulator.phase = 0.0;
        
        _voices[i].modulationIndex = 2.0;
        
        _voices[i].envelope.attack = 0.3;
        _voices[i].envelope.decay = 0.2;
        _voices[i].envelope.sustain = 0.8;
        _voices[i].envelope.release = 1.0;
    }
}

- (void)loadSynthPreset {
    for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
        _voices[i].carrier.frequency = 0.0;
        _voices[i].carrier.amplitude = 0.7;
        _voices[i].carrier.phase = 0.0;
        
        _voices[i].modulator.frequency = 0.0;
        _voices[i].modulator.amplitude = 4.0;
        _voices[i].modulator.phase = 0.0;
        
        _voices[i].modulationIndex = 5.0;
        
        _voices[i].envelope.attack = 0.02;
        _voices[i].envelope.decay = 0.15;
        _voices[i].envelope.sustain = 0.5;
        _voices[i].envelope.release = 0.6;
    }
}

- (void)noteOn:(NSInteger)midiNote velocity:(NSInteger)velocity {
    if (velocity <= 0) {
        [self noteOff:midiNote];
        return;
    }
    
    dispatch_semaphore_wait(_renderSemaphore, DISPATCH_TIME_FOREVER);
    
    NSNumber *noteNumber = @(midiNote);
    if (_noteToVoiceMap[noteNumber]) {
        FMVoice *existingVoice = (__bridge FMVoice *)(_noteToVoiceMap[noteNumber]);
        existingVoice->isActive = NO;
        [_noteToVoiceMap removeObjectForKey:noteNumber];
    }
    
    NSInteger freeVoiceIndex = -1;
    for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
        if (!_voices[i].isActive) {
            freeVoiceIndex = i;
            break;
        }
    }
    
    if (freeVoiceIndex == -1) {
        Float32 oldestTime = INFINITY;
        for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
            if (_voices[i].isReleased && _voices[i].envelopePhase < oldestTime) {
                oldestTime = _voices[i].envelopePhase;
                freeVoiceIndex = i;
            }
        }
        
        if (freeVoiceIndex == -1) {
            Float32 maxTime = 0;
            for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
                if (_voices[i].envelopePhase > maxTime) {
                    maxTime = _voices[i].envelopePhase;
                    freeVoiceIndex = i;
                }
            }
        }
    }
    
    if (freeVoiceIndex >= 0) {
        FMVoice *voice = &_voices[freeVoiceIndex];
        
        if (voice->isActive && _noteToVoiceMap[@(voice->midiNote)]) {
            [_noteToVoiceMap removeObjectForKey:@(voice->midiNote)];
        }
        
        Float32 frequency = midiNoteToFrequency(midiNote);
        
        voice->carrier.frequency = frequency;
        voice->carrier.amplitude = 0.8 * (velocity / 127.0);
        voice->carrier.phase = 0.0;
        
        voice->modulator.frequency = frequency * 1.0;
        voice->modulator.amplitude = voice->modulationIndex * frequency;
        voice->modulator.phase = 0.0;
        
        voice->currentAmplitude = 0.0;
        voice->envelopePhase = 0.0;
        voice->isActive = YES;
        voice->isReleased = NO;
        voice->midiNote = midiNote;
        voice->velocity = velocity;
        
        _noteToVoiceMap[noteNumber] = (__bridge id)voice;
    }
    
    dispatch_semaphore_signal(_renderSemaphore);
}

- (void)noteOff:(NSInteger)midiNote {
    dispatch_semaphore_wait(_renderSemaphore, DISPATCH_TIME_FOREVER);
    
    NSNumber *noteNumber = @(midiNote);
    FMVoice *voice = (__bridge FMVoice *)(_noteToVoiceMap[noteNumber]);
    
    if (voice) {
        voice->isReleased = YES;
    }
    
    dispatch_semaphore_signal(_renderSemaphore);
}

- (void)allNotesOff {
    dispatch_semaphore_wait(_renderSemaphore, DISPATCH_TIME_FOREVER);
    
    for (NSInteger i = 0; i < MAX_POLYPHONY; i++) {
        _voices[i].isReleased = YES;
    }
    
    [_noteToVoiceMap removeAllObjects];
    
    dispatch_semaphore_signal(_renderSemaphore);
}

- (void)render:(AudioBufferList *)ioData frameCount:(UInt32)frameCount sampleRate:(Float64)sampleRate {
    if (ioData->mNumberBuffers == 0) return;
    
    self.sampleRate = sampleRate;
    
    dispatch_semaphore_wait(_renderSemaphore, DISPATCH_TIME_FOREVER);
    
    for (UInt32 buffer = 0; buffer < ioData->mNumberBuffers; buffer++) {
        Float32 *outputBuffer = (Float32 *)ioData->mBuffers[buffer].mData;
        memset(outputBuffer, 0, ioData->mBuffers[buffer].mDataByteSize);
    }
    
    for (NSInteger voiceIndex = 0; voiceIndex < MAX_POLYPHONY; voiceIndex++) {
        FMVoice *voice = &_voices[voiceIndex];
        
        if (!voice->isActive) continue;
        
        Float32 carrierFreq = voice->carrier.frequency;
        Float32 modulatorFreq = voice->modulator.frequency;
        Float32 modIndex = voice->modulationIndex;
        Float32 baseAmplitude = voice->carrier.amplitude;
        
        Float32 carrierPhase = voice->carrier.phase;
        Float32 modulatorPhase = voice->modulator.phase;
        Float32 envelopePhase = voice->envelopePhase;
        
        Float32 sampleRateFloat = (Float32)sampleRate;
        Float32 carrierPhaseIncrement = TWO_PI * carrierFreq / sampleRateFloat;
        Float32 modulatorPhaseIncrement = TWO_PI * modulatorFreq / sampleRateFloat;
        
        for (UInt32 frame = 0; frame < frameCount; frame++) {
            Float32 envelope = calculateEnvelope(voice, sampleRateFloat);
            
            if (envelope <= 0.001f && voice->isReleased) {
                voice->isActive = NO;
                break;
            }
            
            Float32 modulatorOutput = generateSineWave(modulatorPhase);
            Float32 frequencyModulation = modulatorOutput * modIndex * carrierFreq;
            
            Float32 instantCarrierPhase = carrierPhase + frequencyModulation * TWO_PI / sampleRateFloat;
            Float32 output = generateSineWave(instantCarrierPhase) * baseAmplitude * envelope * self.masterVolume;
            
            for (UInt32 buffer = 0; buffer < ioData->mNumberBuffers; buffer++) {
                Float32 *outputBuffer = (Float32 *)ioData->mBuffers[buffer].mData;
                outputBuffer[frame] += output;
            }
            
            carrierPhase += carrierPhaseIncrement;
            modulatorPhase += modulatorPhaseIncrement;
            envelopePhase += 1.0f;
            
            while (carrierPhase >= TWO_PI) carrierPhase -= TWO_PI;
            while (modulatorPhase >= TWO_PI) modulatorPhase -= TWO_PI;
        }
        
        voice->carrier.phase = carrierPhase;
        voice->modulator.phase = modulatorPhase;
        voice->envelopePhase = envelopePhase;
    }
    
    for (UInt32 buffer = 0; buffer < ioData->mNumberBuffers; buffer++) {
        Float32 *outputBuffer = (Float32 *)ioData->mBuffers[buffer].mData;
        for (UInt32 frame = 0; frame < frameCount; frame++) {
            if (outputBuffer[frame] > 1.0f) outputBuffer[frame] = 1.0f;
            else if (outputBuffer[frame] < -1.0f) outputBuffer[frame] = -1.0f;
        }
    }
    
    dispatch_semaphore_signal(_renderSemaphore);
}

@end
