/*
This file is part of FrACT10, a vision test battery.
© 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>

FractControllerContrastE.j

Created by Bach on 2020-09-02
*/


@import "FractControllerContrast.j"
@implementation FractControllerContrastE: FractControllerContrast {
}


- (void) drawStimulusInRect: (CGRect) dirtyRect { //console.info("FractControllerContrastE>drawStimulusInRect");
    [self calculateForeBackColors];
    [self withDrawingPrepared: function() {
        switch(state) {
            case kStateDrawBack: break;
            case kStateDrawFore:
                [self drawFixMark];
                break;
            case kStateDrawFore2:
                [optotypes tumblingEWithStrokeInPx: strokeSizeInPix direction: [alternativesGenerator currentAlternative]];
                [self drawFixMark3];
                stimStrengthInDeviceunits = [self getCurrentContrastLogCSWeber];
                trialInfoString = [self contrastComposeTrialInfoString]; //compose here after colors are set
                break;
            default: break;
        }

        [self embedInNoise];
        [self drawTouchControls];
    }];
    [super drawStimulusInRect: dirtyRect];
}


- (void) runStart { //console.info("FractControllerContrastE>runStart");
    nAlternatives = 4;  nTrials = [Settings nTrials04];
    [super runStart];
}


- (int) responseNumberFromChar: (CPString) keyChar {
    return [self responseNumber4FromChar: keyChar];
}


@end
