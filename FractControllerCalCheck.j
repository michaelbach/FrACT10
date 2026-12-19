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


- (CPButton) addButtonWithTitle: (CPString) title frame: (CGRect) frame tag: (int) tag tooltip: (CPString) tooltip selector: (SEL) sel {
    const b = [CPButton buttonWithTitle: title];
    [b setFrame: frame];  [b setTarget: self];  [b setAction: sel];
    if (tag >= 0) [b setTag: tag];
    if (tooltip !== "") [b setToolTip: tooltip];
    const contentView = [[CPApp keyWindow] contentView];
    [contentView addSubview: b];
    return b;
}


- (void) drawStimulusInRect: (CGRect) dirtyRect { //console.info("FractControllerCalCheck>drawStimulusInRect");
    [self withDrawingPrepared: function() {
        switch(state) {
            case kStateDrawBack: break;
            case kStateDrawFore:
                [optotypes drawPlusWithStrokeInPx: [MiscSpace strokePixelsFromlogMAR: localLogMAR]];
                CGContextSetFillColor(cgc, [CPColor blueColor]);
                CGContextSetTextDrawingMode(cgc, kCGTextFill);
                CGContextSelectFont(cgc, "36px sans-serif"); //must be CSS
                let lineHeight = 36, yPos = -viewHeightHalf + lineHeight;
                CGContextShowTextAtPointCentered(cgc, 0, yPos, "Quick Spatial Calibration Check");
                yPos += 1.5 * lineHeight;

                CGContextSelectFont(cgc, "26px sans-serif"); //must be CSS
                let s = "Stroke width should be 1 cm, bar length and height: 3 cm.";
                CGContextShowTextAtPointCentered(cgc, 0, yPos, s);
                yPos += lineHeight;
                s = "If not, →Settings▸General▸Calibrate with ruler or plastic card.";
                CGContextShowTextAtPointCentered(cgc, 0, yPos, s);

                if ([Settings isNotCalibrated]) {
                    s = "(probably not calibrated yet)";
                    CGContextShowTextAtPointCentered(cgc, 0, viewHeightHalf - 3 * lineHeight, s);
                }
                break;
            default: break;
        }

        if (!responseButtonsAdded) {
            const buttonsHeight = 23;
            const buttonsY = kFractHeight - buttonsHeight + 18;
            const buttonsX = kFractWidth-kGuiButtonOkWidth-kGuiMarginHorizontal;
            const btnOk = [self addButtonWithTitle: "OK" frame: CGRectMake(buttonsX, buttonsY, kGuiButtonOkWidth, buttonsHeight) tag: -1 tooltip: "" selector: @selector(buttonClose_action:)];
              [btnOk setBezelStyle:CPRoundedBezelStyle];  [btnOk setKeyEquivalent: CPCarriageReturnCharacter];
        }
    }];
    [super drawStimulusInRect: dirtyRect];
}


- (void) runStart { //console.info("FractControllerCalCheck>runStart");
    nAlternatives = 10;  nTrials = 9999;
    [gAppController setCurrentTestResultUnit: "LogMAR"];
    distanceSaved = [Settings distanceInCM];
    [Settings setDistanceInCM: 344];
    [super runStart];
}


- (void) runEnd { //console.info("FractControllerCalCheck>runEnd");
    [Settings setDistanceInCM: distanceSaved];
    [super runEnd];
}


- (IBAction) buttonClose_action: (id) sender { //console.info("FractControllerCalCheck>buttonClose_action")
    [self runEnd];
}
- (void) processKeyDownEvent { //console.info("FractControllerCalCheck>processKeyDownEvent");
    switch (responseKeyChar) {
        default:
            [self runEnd];  return;
    }
    [self trialStart];
}


@end
