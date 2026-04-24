#import "PianoKeyView.h"

@interface PianoKeyView ()

@property (nonatomic, strong) UIColor *normalColor;
@property (nonatomic, strong) UIColor *pressedColor;
@property (nonatomic, strong) UIColor *borderColor;

@end

@implementation PianoKeyView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setup];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self setup];
    }
    return self;
}

- (void)setup {
    self.exclusiveTouch = NO;
    self.multipleTouchEnabled = YES;
    self.userInteractionEnabled = YES;
    self.clipsToBounds = YES;
    
    self.isPressed = NO;
    self.velocity = 0.7;
    
    self.layer.cornerRadius = 4.0;
    self.layer.masksToBounds = YES;
    self.layer.borderWidth = 1.0;
}

- (void)setIsBlackKey:(BOOL)isBlackKey {
    _isBlackKey = isBlackKey;
    
    if (isBlackKey) {
        self.normalColor = [UIColor blackColor];
        self.pressedColor = [UIColor darkGrayColor];
        self.borderColor = [UIColor blackColor];
        self.backgroundColor = self.normalColor;
        self.layer.borderColor = self.borderColor.CGColor;
    } else {
        self.normalColor = [UIColor whiteColor];
        self.pressedColor = [UIColor lightGrayColor];
        self.borderColor = [UIColor lightGrayColor];
        self.backgroundColor = self.normalColor;
        self.layer.borderColor = self.borderColor.CGColor;
    }
}

- (void)setIsPressed:(BOOL)isPressed {
    _isPressed = isPressed;
    
    if (isPressed) {
        self.backgroundColor = self.pressedColor;
        self.transform = CGAffineTransformMakeTranslation(0, 2);
    } else {
        self.backgroundColor = self.normalColor;
        self.transform = CGAffineTransformIdentity;
    }
}

- (void)setPressed:(BOOL)pressed withVelocity:(CGFloat)velocity {
    if (pressed != self.isPressed) {
        self.velocity = velocity;
        self.isPressed = pressed;
        
        if (pressed) {
            if ([self.delegate respondsToSelector:@selector(pianoKeyDidPress:withVelocity:)]) {
                [self.delegate pianoKeyDidPress:self withVelocity:velocity];
            }
        } else {
            if ([self.delegate respondsToSelector:@selector(pianoKeyDidRelease:)]) {
                [self.delegate pianoKeyDidRelease:self];
            }
        }
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *touch in touches) {
        CGPoint location = [touch locationInView:self];
        if (CGRectContainsPoint(self.bounds, location)) {
            CGFloat velocity = [self calculateVelocityForTouch:touch];
            [self setPressed:YES withVelocity:velocity];
        }
    }
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *touch in touches) {
        CGPoint location = [touch locationInView:self];
        CGPoint previousLocation = [touch previousLocationInView:self];
        
        BOOL wasInside = CGRectContainsPoint(self.bounds, previousLocation);
        BOOL isInside = CGRectContainsPoint(self.bounds, location);
        
        if (!wasInside && isInside) {
            CGFloat velocity = [self calculateVelocityForTouch:touch];
            [self setPressed:YES withVelocity:velocity];
        } else if (wasInside && !isInside) {
            [self setPressed:NO withVelocity:0];
        }
    }
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    for (UITouch *touch in touches) {
        CGPoint location = [touch locationInView:self];
        if (CGRectContainsPoint(self.bounds, location) || self.isPressed) {
            [self setPressed:NO withVelocity:0];
        }
    }
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self touchesEnded:touches withEvent:event];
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

- (void)drawRect:(CGRect)rect {
    [super drawRect:rect];
    
    if (!self.isBlackKey) {
        UIBezierPath *shadowPath = [UIBezierPath bezierPath];
        [shadowPath moveToPoint:CGPointMake(0, CGRectGetHeight(rect))];
        [shadowPath addLineToPoint:CGPointMake(CGRectGetWidth(rect), CGRectGetHeight(rect))];
        [shadowPath addLineToPoint:CGPointMake(CGRectGetWidth(rect), CGRectGetHeight(rect) - 10)];
        
        UIColor *shadowColor = [UIColor colorWithWhite:0.8 alpha:1.0];
        [shadowColor setStroke];
        shadowPath.lineWidth = 2.0;
        [shadowPath stroke];
    }
}

@end
