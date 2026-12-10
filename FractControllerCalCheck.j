/*
This file is part of FrACT10, a vision test battery.
© 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>

 FractControllerCalCheck.j

This module draws a calibration check pattern
Created by mb on 2026-12-10.
*/


@import "FractControllerAcuity.j"
@implementation FractControllerCalCheck: FractControllerAcuity {
    float localLogMAR;
    float distanceSaved;
}


- (float) resultValue4Export {return [self acuityResultValue4Export];}
- (CPString) composeExportString {return [self acuityComposeExportString];}


- (id) initWithWindow: (CPWindow) aWindow {
    self = [super initWithWindow: aWindow];
    localLogMAR = 1;
    return self;
}


- (float) stimThresholderunitsFromDeviceunits: (float) d {return [self acuityStimThresholderunitsFromDeviceunits: d];}


- (void) trialStart { //console.info("FractControllerCalCheck>trialStart");
    iTrial = 1;
    stimStrengthInDeviceunits = [MiscSpace strokePixelsFromlogMAR: localLogMAR];
    state = kStateDrawFore;
    [[[self window] contentView] setNeedsDisplay: YES];
}


- (void) drawStimulusInRect: (CGRect) dirtyRect { //console.info("FractControllerCalCheck>drawStimulusInRect");
    [self prepareDrawing];
    switch(state) {
        case kStateDrawBack: break;
        case kStateDrawFore:
            [optotypes drawPlusWithStrokeInPx: [MiscSpace strokePixelsFromlogMAR: localLogMAR]];
            CGContextSetFillColor(cgc, [CPColor blueColor]);
            CGContextSetTextDrawingMode(cgc, kCGTextFill);
            CGContextSelectFont(cgc, "30px sans-serif"); //must be CSS
            let lineHeight = 36, yPos = -viewHeightHalf + lineHeight;
            let s = "   After calibration: stroke width ≣ 1 cm, bar length ≣ 3 cm.";
            CGContextShowTextAtPoint(cgc, -viewWidthHalf, yPos, s);
            break;
        default: break;
    }
    
    if (!responseButtonsAdded) {
        const sze = 50, sze2 = sze / 2;
        [self buttonCenteredAtX: gAppController.viewWidth - sze2 y: viewHeightHalf - sze2 size: sze title: "Done"];
        responseButtonsAdded = YES;
    }

    CGContextRestoreGState(cgc);
    [super drawStimulusInRect: dirtyRect];
}


- (void) runStart { //console.info("FractControllerCalCheck>runStart");
    nAlternatives = 10;  nTrials = 9999;
    [gAppController setCurrentTestResultUnit: "LogMAR"];
    distanceSaved = [Settings distanceInCM];
    [Settings setDistanceInCM: 344];
    [super runStart];
}


- (void) runEnd { console.info("FractControllerCalCheck>runEnd");
    [Settings setDistanceInCM: distanceSaved];

    [super runEnd];
}


- (void) processKeyDownEvent { //console.info("FractControllerCalCheck>processKeyDownEvent");
    switch (responseKeyChar) {
        default:
            [self runEnd];  return;
    }
    [self trialStart];
}


@end
