/*
This file is part of FrACT10, a vision test battery.
© 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>

FractControllerAcuityE.j

Created by Bach on 14.08.2017.

*/


@import "FractControllerAcuity.j"
@implementation FractControllerAcuityE: FractControllerAcuity {
}


- (void) modifyThresholderStimulus {
    if ([Settings acuityHasEasyTrials]) [self modifyThresholderStimulusWithBonus];
}
- (void) modifyDeviceStimulus {[self acuityModifyDeviceStimulusDIN01_02_04_08];}

- (float) stimDeviceunitsFromThresholderunits: (float) tPest {return [self acuityStimDeviceunitsFromThresholderunits: tPest];}
- (float) stimThresholderunitsFromDeviceunits: (float) d {return [self acuityStimThresholderunitsFromDeviceunits: d];}

- (float) resultValue4Export {return [self acuityResultValue4Export];}

- (CPString) composeExportString {return [self acuityComposeExportString];}


- (void) drawStimulusInRect: (CGRect) dirtyRect { //console.info("FractControllerAcuityE>drawStimulusInRect");
    trialInfoString = [self acuityComposeTrialInfoString];
    [self withDrawingPrepared: function() {
        switch(state) {
            case kStateDrawBack:  break;
            case kStateDrawFore: //console.info("kStateDrawFore");
                [optotypes tumblingEWithStrokeInPx: stimStrengthInDeviceunits direction: [alternativesGenerator currentAlternative]];
                break;
            default: break;
        }
        [self embedInNoise];
        [self drawTouchControls];
    }];
    [super drawStimulusInRect: dirtyRect];
}


- (void) runStart { //console.info("FractControllerAcuityE>runStart");
    nAlternatives = 4;  nTrials = [Settings nTrials04];
    [gAppController setCurrentTestResultUnit: "LogMAR"];
    [super runStart];
}


- (int) responseNumberFromChar: (CPString) keyChar {
    return [self responseNumber4FromChar: keyChar];
}

    
@end
