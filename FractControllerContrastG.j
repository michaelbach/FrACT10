/*
 This file is part of FrACT10, a vision test battery.
 © 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>

 FractControllerContrastG.j: Gratings

 Created by Bach on 2020-09-02
 */


@import "FractControllerContrast.j"
@implementation FractControllerContrastG: FractControllerContrast {
    float periodInPixel;
    BOOL isGratingColor;
    BOOL isErrorDiffusion;
    float specialBcmFreq;
    float specialBcmFreqPrevious;
    int specialBcmCountAtStep;
    int specialBcmCountAtStepError;
    int gratingShapeIndex;
}


//Method of limits
const specialBcmStepsize = 0.1;
- (void) modifyDeviceStimulus { //console.info("FractControllerContrastG>modifyDeviceStimulus");
    responseWasCorrectCumulative = responseWasCorrectCumulative && responseWasCorrect;
    if (![Settings specialBcmOn]) return;
    if (iTrial === 1) {
        nTrials = 200;
        alternativesGenerator = [[AlternativesGenerator alloc] initWithNumAlternatives: 2 andNTrials: nTrials obliqueOnly: [Settings isGratingObliqueOnly]];
        [TrialHistoryManager initWithNumTrials: nTrials];

        specialBcmFreq = [Settings gratingCPDmin];
        specialBcmFreqPrevious = 0;  specialBcmCountAtStep = 1;  specialBcmCountAtStepError = 0;
    } else {
        if (!responseWasCorrect) specialBcmCountAtStepError++;
        if (specialBcmCountAtStepError >= 2) {
            [self specialBcmDone];
        } else {
            specialBcmCountAtStep++;
            if (specialBcmCountAtStep > 10) {
                specialBcmFreqPrevious = specialBcmFreq;
                specialBcmFreq *= Math.pow(10, specialBcmStepsize);
                if (specialBcmFreq > [Settings gratingCPDmax]) {
                    [self specialBcmDone];
                }
                specialBcmCountAtStep = 1;  specialBcmCountAtStepError = 0;
            }
        }
    }
    [super modifyDeviceStimulus];
}
- (void) specialBcmDone {
    spatialFreqCPD = specialBcmFreqPrevious;
    nTrials = iTrial - 1;  iTrial = 9999;
    isSpecialBcmDone = YES;
    [self runEnd];
}


- (float) freqFromThresholderunits: (float) thresholderunit {
    thresholderunit = 1 - thresholderunit; //0: strong stimulus=low spatFreq

    //exponential mapping for psychometric function to frequency. Does NOT work well.
    /*const expFreqMin = Math.pow(10, [Settings gratingCPDmin]);
     const expFreqMax = Math.pow(10, [Settings gratingCPDmax]);
     const expFreq = expFreqMin + thresholderunit * (expFreqMax - expFreqMin);
     return Math.log10(expFreq);*/

    //linear mapping for psychometric function to frequency
    const freqMin = [Settings gratingCPDmin], freqMax = [Settings gratingCPDmax];
    const freq = freqMin + thresholderunit * (freqMax - freqMin);
    return freq;

    //log mapping for psychometric function to frequency
    /*    const logFreqMin = Math.log10([Settings gratingCPDmin]);
     const logFreqMax = Math.log10([Settings gratingCPDmax]);
     const logFreq = logFreqMin + thresholderunit * (logFreqMax - logFreqMin);
     return Math.pow(10, logFreq);*/
}


- (void) checkerboardX: (float) x y: (float) y checkSize: (float) s nChecksX: (int) nx nChecksY: (int) ny foreCol: (CPColor) fCol backCol: (CPColor) bCol { //console.info("checkerboardX");
    for (let ix = 0; ix < nx; ++ix) {
        for (let iy = 0; iy < ny; ++iy) {
            if ((ix & 1) ^ (iy & 1)) CGContextSetFillColor(cgc, fCol); else CGContextSetFillColor(cgc, bCol);
            CGContextFillRect(cgc, CGRectMake(x + ix * s, y + iy * s, s, s));
        }
    }
}


- (void) gratingWithPeriodInPx: (float) periodInPx direction: (int) theDirection contrast: (float) contrast {
    let s2 = Math.round(Math.max(viewHeightHalf, viewWidthHalf) / 2 * 1.3) * 2;
    const trigFactor = 1 / periodInPx * 2 * Math.PI; //calculate only once
    if (gratingShapeIndex !== kGratingShapeIndexCheckerboard) {
        CGContextRotateCTM(cgc, -theDirection * 22.5 * Math.PI / 180);
    } else { //for checkerboard we only have oblique versus cardinal
        if (theDirection === 4) { //cardinal: ↑ or ↓, oblique: → or ←
            CGContextRotateCTM(cgc, -2 * 22.5 * Math.PI / 180);
        }
    }
    CGContextSetLineWidth(cgc, 1.3); //still an artifact on oblique
    let lFloat, lDiscrete, lError = 0;
    if (gratingShapeIndex !== kGratingShapeIndexCheckerboard) {
        for (let ix = -s2; ix <= s2; ++ix) {
            lFloat = (ix % periodInPx) * trigFactor;
            switch (gratingShapeIndex) {
                case kGratingShapeIndexSinus: lFloat = Math.sin(lFloat);  break;
                case kGratingShapeIndexSquare: lFloat = Math.sin(lFloat) >= 0 ? 1 : -1;  break;
                case kGratingShapeIndexTriangle: //https://en.wikipedia.org/wiki/Triangle_wave
                    let lFloat1 = lFloat / (2 * Math.PI);
                    lFloat = 2 * Math.abs(2 * (lFloat1 - Math.floor(lFloat1 + 0.5))) - 1;
                    break;
            }
            lFloat = 0.5 + 0.5 * contrast / 100 * lFloat;  //contrast, map [-1, 1] → [0,1]
            if (isGratingColor) {
                CGContextSetStrokeColor(cgc, [gColorFore colorWithAlphaComponent: lFloat]);
            } else {
                lFloat = [MiscLight devicegrayFromLuminance: lFloat]; //gamma correction
                lDiscrete = lFloat;
                if (isErrorDiffusion) {
                    lFloat = lFloat * 255 + lError; //map → [0, 255], apply previous residual
                    lDiscrete = Math.round(lFloat); //discrete integer values [0, 255]
                    lError = lFloat - lDiscrete; //keep residual (what was lost by rounding)
                    lDiscrete /= 255; //remap → [0, 1]
                }
                CGContextSetStrokeColor(cgc, [CPColor colorWithWhite: lDiscrete alpha: 1]);
            }
            [optotypes strokeVLineAtX: ix y0: -s2 y1: s2];
        }
    } else {
        if (![self isContrastG]) { //so acuity, need to take fixed contrast from settings
            const c = [MiscLight contrastLogCSWeberFromWeberPercent:
                        [MiscLight contrastWeberPercentFromMichelsonPercent:
                          [Settings gratingContrastMichelsonPercent]]];
            const gray1 = [MiscLight devicegrayFromLuminance: [MiscLight lowerLuminanceFromContrastLogCSWeber: c]];
            const gray2 = [MiscLight devicegrayFromLuminance: [MiscLight upperLuminanceFromContrastLogCSWeber: c]];
            gColorFore = [CPColor colorWithWhite: gray1 alpha: 1];
            gColorBack = [CPColor colorWithWhite: gray2 alpha: 1];
        }
        const periodInPx2 = periodInPx / Math.SQRT2;
        const nChecks = 2 * Math.ceil(s2 / periodInPx2);
        const offSet = s2 - nChecks/2 * periodInPx2; //checks should meet in the center
        const xyOrigin = -s2 + offSet; //period/√2↓: dominant spat freq like grating
        [self checkerboardX: xyOrigin y: xyOrigin checkSize: periodInPx2 nChecksX: nChecks nChecksY: nChecks foreCol: gColorFore backCol: gColorBack];
    }
}


- (void) drawStimulusInRect: (CGRect) dirtyRect {
    isGratingColor = [Settings isGratingColor];
    isErrorDiffusion = [Settings isGratingErrorDiffusion];
    [self calculateForeBackColors];
    if (isGratingColor) {
        gColorFore = [Settings gratingForeColor];  gColorBack = [Settings gratingBackColor];
    }
    [self withDrawingPrepared: function() {
        if (!isGratingColor) {
            CGContextSetFillColor(cgc, [CPColor colorWithWhite: [MiscLight devicegrayFromLuminance: 0.5] alpha: 1]);
            CGContextFillRect(cgc, CGRectMake(-viewWidthHalf, +viewHeightHalf, gAppController.viewWidth, -gAppController.viewHeight));
        }
        switch(state) {
            case kStateDrawBack: break;
            case kStateDrawFore:
                [self drawFixMark];
                break;
            case kStateDrawFore2:
                if ([self isContrastG]) {
                    contrastMichelsonPercent = [MiscLight contrastMichelsonPercentFromLogCSWeber: stimStrengthInDeviceunits];
                    spatialFreqCPD = [Settings gratingCPD];
                } else { //acuity_grating
                    contrastMichelsonPercent = [Settings gratingContrastMichelsonPercent];
                    spatialFreqCPD = [self freqFromThresholderunits: stimStrengthInThresholderUnits];
                    if ([Settings specialBcmOn]) {
                        spatialFreqCPD = specialBcmFreq;
                    }
                }
                periodInPixel = Math.max([MiscSpace periodInPixelFromSpatialFrequency: spatialFreqCPD], 2);
                let dir = [alternativesGenerator currentAlternative];
                if ([Settings isGratingMasked]) {
                    CGContextBeginPath(cgc);
                    const r = 0.5 * [MiscSpace pixelFromDegree: [Settings gratingMaskDiaInDeg]];
                    CGContextAddEllipseInRect(cgc, CGRectMake(0 - r, 0 - r, 2 * r, 2 * r));
                    CGContextClosePath(cgc);  CGContextClip(cgc);
                }
                [self gratingWithPeriodInPx: periodInPixel direction: dir contrast: contrastMichelsonPercent];
                [self drawFixMark3];
                trialInfoString = [self contrastComposeTrialInfoString];
                break;
            default: break;
        }
        [self embedInNoise];
        [self drawTouchControls];
    }];
    [super drawStimulusInRect: dirtyRect];
    if ([self isContrastG]) {
        [TrialHistoryManager setValue: contrastMichelsonPercent];
    } else { //acuity_grating
        [TrialHistoryManager setValue: spatialFreqCPD];
    }
}


- (void) runStart { //console.info("FractControllerContrastG>runStart");
    gratingShapeIndex = [Settings gratingShapeIndex];
    nAlternatives = Math.min([Settings nAlternatives], 4);
    if (gratingShapeIndex === kGratingShapeIndexCheckerboard) {
        [Settings setNAlternativesIndex: kNAlternativesIndex2];  nAlternatives = [Settings nAlternatives];
    }
    nTrials = nAlternatives === 4 ? [Settings nTrials04] : [Settings nTrials02];
    [super runStart];
    [gAppController setCurrentTestResultUnit: "MichelsonPercent"];
}


- (int) responseNumberFromChar: (CPString) keyChar { //console.info("FractControllerContrastE>responseNumberFromChar: ", keyChar);
    if (gratingShapeIndex === kGratingShapeIndexCheckerboard) {
        //additional mappings for cardinal/oblique checkerboards
        if ([kKEY_RESPONSE_DOWN_LEFT, kKEY_RESPONSE_DOWN_RIGHT, kKEY_RESPONSE_UP_LEFT, kKEY_RESPONSE_UP_RIGHT].includes(keyChar)) { //oblique
            keyChar = CPRightArrowFunctionKey;
        } else {
            if ([kKEY_RESPONSE_DOWN, kKEY_RESPONSE_LEFT, kKEY_RESPONSE_RIGHT, kKEY_RESPONSE_UP].includes(keyChar)) { //cardinal
                keyChar = CPUpArrowFunctionKey;
            }
        }
    }
    switch (keyChar) {
        case CPLeftArrowFunctionKey: case kKEY_RESPONSE_LEFT: return 4; //⬅️
        case CPRightArrowFunctionKey: case kKEY_RESPONSE_RIGHT: return 4; //➡️
        case CPUpArrowFunctionKey: case kKEY_RESPONSE_UP: return 0; //⬆️
        case CPDownArrowFunctionKey: case kKEY_RESPONSE_DOWN: return 0; //⬇️
        case kKEY_RESPONSE_DOWN_LEFT: return 6; //↙️
        case kKEY_RESPONSE_DOWN_RIGHT: return 2; //↘️
        case kKEY_RESPONSE_UP_LEFT: return 2; //↖️
        case kKEY_RESPONSE_UP_RIGHT: return 6; //↗️
        case kKEY_RESPONSE_ABORT: return -1;
    }
    return -2; //0, 2, 4, 6: valid; -1: ignore; -2: invalid
}


- (CPString) contrastComposeTrialInfoString {
    let s = "trial: " + iTrial + "/" + nTrials;
    s +=  ", contrast: " + [Misc stringFromNumber: contrastMichelsonPercent decimals: 1 localised: YES] + "%";
    s += ", frequency: " + [Misc stringFromNumber: spatialFreqCPD decimals: 2 localised: YES];
    s += ", alternative: " + [alternativesGenerator currentAlternative];
    return s;
}


- (CPString) contrastComposeResultString {
    rangeLimitStatus = kRangeLimitOk;
    //taking into account the result of final trial
    stimStrengthInDeviceunits = [self stimDeviceunitsFromThresholderunits: [thresholder nextStim2apply]];
    if ([self isContrastG]) {
        contrastMichelsonPercent = [MiscLight contrastMichelsonPercentFromLogCSWeber: stimStrengthInDeviceunits];
        spatialFreqCPD = [Settings gratingCPD];
    } else { //acuity_grating
        if (![Settings specialBcmOn]) {
            spatialFreqCPD = [self freqFromThresholderunits: stimStrengthInThresholderUnits];
        }
        contrastMichelsonPercent = [Settings gratingContrastMichelsonPercent];
    }
    /* needs work for frequency sweep
     if (contrastMichelsonPercent < 100 / 512) //2 × 256
     rangeLimitStatus = kRangeLimitValueAtFloor;
     if (contrastMichelsonPercent >= 100)
     rangeLimitStatus = kRangeLimitValueAtCeiling; */
    let s = "Grating contrast: ";
    s += [self rangeStatusIndicatorStringInverted: YES];
    s += [Misc stringFromNumber: contrastMichelsonPercent decimals: 2 localised: YES];
    s += "%, spatial frequency: ";
    s += [Misc stringFromNumber: spatialFreqCPD decimals: 2 localised: YES];
    s += " cpd";
    return s;
}


- (CPString) contrastComposeExportString {
    if (gAppController.runAborted) return "";
    let _exportString = [self generalComposeExportString];
    _exportString += CPTabCharacter + "value" + CPTabCharacter + [Misc stringFromNumber: contrastMichelsonPercent decimals: 3 localised: YES];
    _exportString += CPTabCharacter + "unit1" + CPTabCharacter + gAppController.currentTestResultUnit
    _exportString += CPTabCharacter + "distanceInCm" + CPTabCharacter + [Misc stringFromNumber: [Settings distanceInCM] decimals: 2 localised: YES];
    _exportString += CPTabCharacter + "spatFreq" + CPTabCharacter + [Misc stringFromNumber: spatialFreqCPD decimals: 2 localised: YES];
    _exportString += CPTabCharacter + "unit2" + CPTabCharacter + "cpd";
    _exportString += CPTabCharacter + "nTrials" + CPTabCharacter + [Misc stringFromNumber: nTrials decimals: 0 localised: YES];
    _exportString += CPTabCharacter + "rangeLimitStatus" + CPTabCharacter + rangeLimitStatus;
    _exportString += CPTabCharacter + "crowding" + CPTabCharacter + 0; //does not apply, but let's not NaN this
    if (isGratingColor) {
        _exportString += CPTabCharacter + "colorFore" + CPTabCharacter + [gColorFore hexString];
        _exportString += CPTabCharacter + "colorBack" + CPTabCharacter + [gColorBack hexString];
        gTestDetails[td_colorFore] = gColorFore;  gTestDetails[td_colorBack] = gColorBack;
        if ([self isAcuityGrating]) {
            _exportString += CPTabCharacter + "cpdMin" + CPTabCharacter + [Misc stringFromNumber: [Settings gratingCPDmin] decimals: 3 localised: YES];
            _exportString += CPTabCharacter + "cpdMax" + CPTabCharacter + [Misc stringFromNumber: [Settings gratingCPDmax] decimals: 2 localised: YES];
            gTestDetails[td_cpdMin] = [Settings gratingCPDmin]; gTestDetails[td_cpdMax] = [Settings gratingCPDmax];
        }
    }
    return [self generalComposeExportStringFinalize: _exportString];
}

@end
