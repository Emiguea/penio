#import <UIKit/UIKit.h>

@class PianoKeyView;

@protocol PianoKeyViewDelegate <NSObject>

- (void)pianoKeyDidPress:(PianoKeyView *)keyView withVelocity:(CGFloat)velocity;
- (void)pianoKeyDidRelease:(PianoKeyView *)keyView;

@end

@interface PianoKeyView : UIView

@property (nonatomic, assign) NSInteger midiNote;
@property (nonatomic, assign) BOOL isBlackKey;
@property (nonatomic, assign) BOOL isPressed;
@property (nonatomic, assign) CGFloat velocity;

@property (nonatomic, weak) id<PianoKeyViewDelegate> delegate;

- (void)setPressed:(BOOL)pressed withVelocity:(CGFloat)velocity;

@end
