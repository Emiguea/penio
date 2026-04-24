#import "AudioEngine.h"
#import <AVFoundation/AVFoundation.h>

static OSStatus RenderCallback(void *inRefCon,
                                AudioUnitRenderActionFlags *ioActionFlags,
                                const AudioTimeStamp *inTimeStamp,
                                UInt32 inBusNumber,
                                UInt32 inNumberFrames,
                                AudioBufferList *ioData) {
    
    AudioEngine *engine = (__bridge AudioEngine *)inRefCon;
    
    for (UInt32 buffer = 0; buffer < ioData->mNumberBuffers; buffer++) {
        memset(ioData->mBuffers[buffer].mData, 0, ioData->mBuffers[buffer].mDataByteSize);
    }
    
    if (engine.synthesizer && engine.isRunning) {
        [engine.synthesizer render:ioData frameCount:inNumberFrames sampleRate:engine.sampleRate];
    }
    
    if (engine.masterVolume != 1.0f) {
        for (UInt32 buffer = 0; buffer < ioData->mNumberBuffers; buffer++) {
            Float32 *samples = (Float32 *)ioData->mBuffers[buffer].mData;
            for (UInt32 frame = 0; frame < inNumberFrames; frame++) {
                samples[frame] *= engine.masterVolume;
            }
        }
    }
    
    return noErr;
}

@implementation AudioEngine

- (instancetype)init {
    self = [super init];
    if (self) {
        _sampleRate = 44100.0;
        _bufferSize = 512;
        _isRunning = NO;
        _masterVolume = 0.8f;
        _audioUnit = NULL;
        
        [self setupAudioSession];
        [self setupAudioUnit];
    }
    return self;
}

- (void)setupAudioSession {
    NSError *error = nil;
    AVAudioSession *session = [AVAudioSession sharedInstance];
    
    [session setCategory:AVAudioSessionCategoryPlayback
             withOptions:AVAudioSessionCategoryOptionMixWithOthers
                   error:&error];
    
    if (error) {
        NSLog(@"Error setting audio session category: %@", error);
    }
    
    [session setPreferredSampleRate:self.sampleRate error:&error];
    if (error) {
        NSLog(@"Error setting preferred sample rate: %@", error);
    }
    
    NSTimeInterval bufferDuration = (NSTimeInterval)self.bufferSize / self.sampleRate;
    [session setPreferredIOBufferDuration:bufferDuration error:&error];
    if (error) {
        NSLog(@"Error setting preferred buffer duration: %@", error);
    }
    
    [session setActive:YES error:&error];
    if (error) {
        NSLog(@"Error activating audio session: %@", error);
    }
    
    self.sampleRate = session.sampleRate;
}

- (void)setupAudioUnit {
    AudioComponentDescription desc;
    desc.componentType = kAudioUnitType_Output;
    desc.componentSubType = kAudioUnitSubType_RemoteIO;
    desc.componentManufacturer = kAudioUnitManufacturer_Apple;
    desc.componentFlags = 0;
    desc.componentFlagsMask = 0;
    
    AudioComponent component = AudioComponentFindNext(NULL, &desc);
    if (component == NULL) {
        NSLog(@"Failed to find audio component");
        return;
    }
    
    OSStatus status = AudioComponentInstanceNew(component, &_audioUnit);
    if (status != noErr) {
        NSLog(@"Failed to create audio unit instance: %d", (int)status);
        return;
    }
    
    UInt32 flag = 1;
    status = AudioUnitSetProperty(self.audioUnit,
                                   kAudioOutputUnitProperty_EnableIO,
                                   kAudioUnitScope_Output,
                                   0,
                                   &flag,
                                   sizeof(flag));
    
    if (status != noErr) {
        NSLog(@"Failed to enable output: %d", (int)status);
    }
    
    AudioStreamBasicDescription asbd;
    memset(&asbd, 0, sizeof(asbd));
    asbd.mSampleRate = self.sampleRate;
    asbd.mFormatID = kAudioFormatLinearPCM;
    asbd.mFormatFlags = kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked | kAudioFormatFlagIsNonInterleaved;
    asbd.mBytesPerPacket = sizeof(Float32);
    asbd.mFramesPerPacket = 1;
    asbd.mBytesPerFrame = sizeof(Float32);
    asbd.mChannelsPerFrame = 2;
    asbd.mBitsPerChannel = 8 * sizeof(Float32);
    
    status = AudioUnitSetProperty(self.audioUnit,
                                   kAudioUnitProperty_StreamFormat,
                                   kAudioUnitScope_Input,
                                   0,
                                   &asbd,
                                   sizeof(asbd));
    
    if (status != noErr) {
        NSLog(@"Failed to set stream format: %d", (int)status);
    }
    
    AURenderCallbackStruct callbackStruct;
    callbackStruct.inputProc = RenderCallback;
    callbackStruct.inputProcRefCon = (__bridge void *)self;
    
    status = AudioUnitSetProperty(self.audioUnit,
                                   kAudioUnitProperty_SetRenderCallback,
                                   kAudioUnitScope_Input,
                                   0,
                                   &callbackStruct,
                                   sizeof(callbackStruct));
    
    if (status != noErr) {
        NSLog(@"Failed to set render callback: %d", (int)status);
    }
    
    status = AudioUnitInitialize(self.audioUnit);
    if (status != noErr) {
        NSLog(@"Failed to initialize audio unit: %d", (int)status);
    }
}

- (BOOL)start {
    if (self.isRunning) {
        return YES;
    }
    
    OSStatus status = AudioOutputUnitStart(self.audioUnit);
    if (status == noErr) {
        self.isRunning = YES;
        NSLog(@"Audio engine started successfully");
        return YES;
    } else {
        NSLog(@"Failed to start audio unit: %d", (int)status);
        return NO;
    }
}

- (void)stop {
    if (!self.isRunning) {
        return;
    }
    
    [self allNotesOff];
    
    OSStatus status = AudioOutputUnitStop(self.audioUnit);
    if (status == noErr) {
        self.isRunning = NO;
        NSLog(@"Audio engine stopped successfully");
    } else {
        NSLog(@"Failed to stop audio unit: %d", (int)status);
    }
}

- (void)noteOn:(NSInteger)midiNote velocity:(NSInteger)velocity {
    if (self.synthesizer) {
        [self.synthesizer noteOn:midiNote velocity:velocity];
    }
}

- (void)noteOff:(NSInteger)midiNote {
    if (self.synthesizer) {
        [self.synthesizer noteOff:midiNote];
    }
}

- (void)allNotesOff {
    if (self.synthesizer) {
        [self.synthesizer allNotesOff];
    }
}

- (void)dealloc {
    [self stop];
    
    if (self.audioUnit) {
        AudioUnitUninitialize(self.audioUnit);
        AudioComponentInstanceDispose(self.audioUnit);
        self.audioUnit = NULL;
    }
}

@end
