/*
This file is part of FrACT10, a vision test battery.
© 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>

 FractControllerAcuityLandolt.j

Created by Bach on 18.07.2017.
*/


@import "FractControllerAcuity.j"
@implementation FractControllerAcuityLandolt: FractControllerAcuity {
}


- (void) modifyThresholderStimulus {
    if ([Settings acuityHasEasyTrials]) [self modifyThresholderStimulusWithBonus];
}
- (void) modifyDeviceStimulus {[self acuityModifyDeviceStimulusDIN01_02_04_08];}

- (float) stimDeviceunitsFromThresholderunits: (float) tPest {return [self acuityStimDeviceunitsFromThresholderunits: tPest];}
- (float) stimThresholderunitsFromDeviceunits: (float) d {return [self acuityStimThresholderunitsFromDeviceunits: d];}

- (float) resultValue4Export {return [self acuityResultValue4Export];}

- (CPString) composeExportString {return [self acuityComposeExportString];}


- (void) drawStimulusInRect: (CGRect) dirtyRect { //console.info("FractControllerAcuityLandolt>drawStimulusInRect");
    trialInfoString = [self acuityComposeTrialInfoString];
    [self withDrawingPrepared: function() {
        switch(state) {
            case kStateDrawBack: break;
            case kStateDrawFore: //console.info("kStateDrawFore");
                if (([Settings nAlternatives] === 4) && ([Settings isLandoltObliqueOnly])) {
                    [alternativesGenerator setCurrentAlternative: [alternativesGenerator currentAlternative] + 1];
                }
                [optotypes drawLandoltWithStrokeInPx: stimStrengthInDeviceunits landoltDirection: [alternativesGenerator currentAlternative]];
                break;
            default: break;
        }
        [self embedInNoise];
        [self drawTouchControls];
    }];
    [super drawStimulusInRect: dirtyRect];
}


- (void) runStart { //console.info("FractControllerAcuityLetters>runStart");
    nAlternatives = [Settings nAlternatives];  nTrials = [Settings nTrials];
    [gAppController setCurrentTestResultUnit: "LogMAR"];
    [super runStart];
}


- (int) responseNumberFromChar: (CPString) keyChar {
    return [self responseNumber8FromChar: keyChar];
}


@end
