/*
 This file is part of FrACT10, a vision test battery.
 © 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>
 
 2020-11-09 created, class "FractControllerAcuity" inheriting from "FractController"
 */


@import "FractController.j"
@implementation FractControllerAcuity: FractController {
}


- (void) drawCenterFixMark { //console.info("FractController>drawCenterFixMark");
    if (![Settings eccentShowCenterFixMark]) return;
    const eccRadiusInPix = Math.sqrt(xEccInPix * xEccInPix + yEccInPix * yEccInPix);
    if ((stimStrengthInDeviceunits * 3.5) > eccRadiusInPix) return; //we don't want overlap between fixmark and optotype
    CGContextSaveGState(cgc);
    CGContextTranslateCTM(cgc, viewWidthHalf, viewHeightHalf);
    CGContextSetLineWidth(cgc, 1);
    CGContextSetStrokeColor(cgc, [CPColor colorWithRed: 0 green: 0 blue: 1 alpha: 0.5]);
    [optotypes strokeStarAtX: 0 y: 0 size: Math.max(stimStrengthInDeviceunits * 2.5, [MiscSpace pixelFromDegree: 1 / 6])];
    CGContextRestoreGState(cgc);
}


//this manages stuff after the optotypes have been drawn, e.g. crowding
- (void) drawStimulusInRect: (CGRect) dirtyRect { //console.info("FractControllerAcuity>drawStimulusInRect");
    let _value = [MiscSpace logMARFromStrokePixels: stimStrengthInDeviceunits];
    if (gCurrentTestID === kTestAcuityVernier) { //needs to be in arcsec
        //console.info(_value);
        _value = [self reportFromNative: stimStrengthInDeviceunits];
        //console.info(_value, CPCarriageReturnCharacter);
    }
    [TrialHistoryManager setValue: _value];
    if (!([kTestAcuityLineByLine, kTestAcuityVernier, kTestContrastDitherUnittest].includes(gCurrentTestID))) {
        [self drawCrowdingOfType: [Settings crowdingType] stroke: stimStrengthInDeviceunits];
    }
    [self drawCenterFixMark];
    [super drawStimulusInRect: dirtyRect];
    discardKeyEntries = NO; //now allow responding
}


- (void) runEnd { //console.info("FractControllerAcuity>runEnd");
    switch (gCurrentTestID) {
        case kTestAcuityLetters:
        case kTestAcuityLandolt:
        case kTestAcuityE:
        case kTestAcuityTAO:
            if (iTrial <= nTrials) { //premature end, including an unanswered final trial
                [gAppController setResultStringFieldTo: gAbortMessage];
            } else {
                if ([Settings isAcuityPresentedConstant]) {
                    stimStrengthInDeviceunits = [MiscSpace strokePixelsFromlogMAR: [Settings acuityPresentedConstantLogMAR]];
                }
                [gAppController setResultStringFieldTo: [self acuityComposeResultString]];
            }
            break;
        case kTestAcuityVernier:
            break;
        case kTestAcuityLineByLine:
            [gAppController setResultStringFieldTo: ""];
            break;
    }
    [super runEnd];
}


/**
 Return string representation for Snellen Fraction
 */
- (CPString) format4SnellenInFeet: (float) decVA {
    const distanceInMetres = [Settings distanceInCM] / 100.0;
    const kMeter2FeetMultiplier = 3.28084;
    let distanceInFeet = distanceInMetres * kMeter2FeetMultiplier;
    if ([Settings forceSnellen20])  distanceInFeet = 20;
    let s = [Misc stringFromNumber: distanceInFeet decimals: 0 localised: YES] + "/";
    s += [Misc stringFromNumber: (distanceInFeet / decVA) decimals: 0 localised: YES];
    return s;
}


/*    Transformation formula:   stroke = c1 * exp(tPest * c2).
 Constants c1 and c2 are determined by these 2 condions: tPest==0 → stroke=gStrokeMinimal;  tPest==1 → stroke=gStrokeMaximal.
 =>c2 = ln(gStrokeMinimal / gStrokeMaximal)/(0 - 1);  c1 = gStrokeMinimal / exp(0 * c2)  */
- (float) acuityStimDeviceunitsFromThresholderunits: (float) tPest { //console.info("FractControllerAcuityLandolt>stimDeviceunitsFromThresholderunits");
    const c2 = - Math.log(gStrokeMinimal / gStrokeMaximal), c1 = gStrokeMinimal;
    const deviceVal = c1 * Math.exp(tPest * c2); //console.info("DeviceFromPest " + tPest + " " + deviceVal);
    //ROUNDING for realisable stroke values? @@@
    if ([Misc areNearlyEqual: deviceVal and: gStrokeMaximal]) {
        if (!isBonusTrial) {
            rangeLimitStatus = kRangeLimitValueAtCeiling; //console.info("max stroke size!")
        }
    } else {
        if  ([Misc areNearlyEqual: deviceVal and: gStrokeMinimal]) {
            rangeLimitStatus = kRangeLimitValueAtFloor; //console.info("min stroke size!");
        } else {
            rangeLimitStatus = kRangeLimitOk;
        }
    }
    //console.info(rangeLimitStatus);
    return deviceVal;
}


- (float) acuityStimThresholderunitsFromDeviceunits: (float) d { //console.info("FractControllerAcuityLandolt>stimThresholderunitsFromDeviceunits");
    const c2 = - Math.log(gStrokeMinimal / gStrokeMaximal), c1 = gStrokeMinimal;
    const retVal = Math.log(d / c1) / c2; //console.info("PestFromDevice " + d + " " + retVal);
    return retVal;
}


- (CPString) acuityComposeTrialInfoString {
    let s = iTrial + "/" + nTrials + " ";
    s += [Misc stringFromNumber: [MiscSpace decVAFromStrokePixels: stimStrengthInDeviceunits] decimals: 2 localised: NO];
    return s;
}


- (float) acuityResultInDecVA {
    const resultInStrokePx = stimStrengthInDeviceunits;
    let resultInDecVA = [MiscSpace decVAFromStrokePixels: resultInStrokePx];
    if ([Settings doThreshCorrection]) resultInDecVA *= kThresholdCorrectionFactor4Ascending;
    //console.info("FractControllerAcuity>acuityResultInDecVA: ", resultInDecVA);
    return resultInDecVA;
}


- (float) acuityResultInLogMAR {
    return [MiscSpace logMARfromDecVA: [self acuityResultInDecVA]];
}


- (float) acuityResultValue4Export {
    const tmp = [self acuityResultInLogMAR];
    gTestDetails[td_resultValue] = tmp;
    return tmp;
}


- (CPString) acuityComposeResultString { //2021-05-02: now all formats are "ceilinged"
    if ([Settings areResultsHidden]) return "";
    const resultInDecVACeilinged = Math.min([Settings maxDisplayedAcuity], [self acuityResultInDecVA]);
    const resultInLogMARCeilinged = [MiscSpace logMARfromDecVA: resultInDecVACeilinged];
    let s = "";
    if ([Settings showAcuityFormatLogMAR]) {
        if (s.length > 1) s += ",  ";
        s += "LogMAR:" + [self rangeStatusIndicatorStringInverted: YES];
        s += [Misc stringFromNumber: resultInLogMARCeilinged decimals: 2 localised: YES];
        if (ci95String.length > 1) {
            s += ci95String;
        }
    }
    if ([Settings showAcuityFormatLetterScore]) {
        if (s.length > 1) s += ",  ";
        s += "letter score: " + [self rangeStatusIndicatorStringInverted: NO];
        s += [Misc stringFromNumber: [MiscSpace lettersRoundedFromlogMAR: resultInLogMARCeilinged] decimals: 0 localised: NO]
    }
    if ([Settings showAcuityFormatDecimal]) {
        if (s.length > 1) s += ",  ";
        s += "decVA:" + [self rangeStatusIndicatorStringInverted: NO];
        s += [Misc stringFromNumber: resultInDecVACeilinged decimals: 2 localised: YES];
    }
    if ([Settings showAcuityFormatSnellenFractionFoot]) {
        if (s.length > 1) s += ",  ";
        s += "Snellen fraction:" +  [self rangeStatusIndicatorStringInverted: NO];
        s += [self format4SnellenInFeet: resultInDecVACeilinged];
    }
    return s;
}


- (CPString) acuityComposeExportString { //console.info("FractController>acuityComposeExportString");
    if (gAppController.runAborted) return "";
    gTestDetails[td_resultValue] = [self resultValue4Export];
    gTestDetails[td_resultUnit] = gAppController.currentTestResultUnit;
    gTestDetails[td_distanceInCm] = [Settings distanceInCM];
    gTestDetails[td_contrastWeber] = [Settings contrastAcuityWeber];
    gTestDetails[td_resultUnit2] = "%";
    gTestDetails[td_nTrials] = nTrials;
    gTestDetails[td_rangeLimitStatus] = rangeLimitStatus;
    gTestDetails[td_crowdingType] = [Settings crowdingType];

    let s = [self generalComposeExportString];
    const nDigits = 3;
    s += CPTabCharacter + "value" + CPTabCharacter + [Misc stringFromNumber: [self resultValue4Export] decimals: nDigits localised: YES];
    s += CPTabCharacter + "unit1" + CPTabCharacter + gAppController.currentTestResultUnit;
    s += CPTabCharacter + "distanceInCm" + CPTabCharacter + [Misc stringFromNumber: [Settings distanceInCM] decimals: 1 localised: YES];
    s += CPTabCharacter + "contrastWeber" + CPTabCharacter + [Misc stringFromNumber: [Settings contrastAcuityWeber] decimals: 1 localised: YES];
    s += CPTabCharacter + "unit2" + CPTabCharacter + "%";
    s += CPTabCharacter + "nTrials" + CPTabCharacter + [Misc stringFromNumber: nTrials decimals: 0 localised: YES];
    s += CPTabCharacter + "rangeLimitStatus" + CPTabCharacter + rangeLimitStatus;
    s += CPTabCharacter + "crowding" + CPTabCharacter + [Settings crowdingType];
    return [self generalComposeExportStringFinalize: s];
}


- (void) acuityModifyDeviceStimulusDIN01_02_04_08 {
    if ([Settings isAcuityPresentedConstant]) {
        stimStrengthInDeviceunits = [MiscSpace strokePixelsFromlogMAR: [Settings acuityPresentedConstantLogMAR]];
        return;
    }

    responseWasCorrectCumulative = responseWasCorrectCumulative && responseWasCorrect;
    const acuityStartDecimal = [MiscSpace decVAfromLogMAR: [Settings acuityStartingLogMAR]];
    switch (iTrial) {
        case 1:  stimStrengthInDeviceunits = [MiscSpace strokePixelsFromDecVA: acuityStartDecimal];  break;
        case 2:  if (responseWasCorrectCumulative) stimStrengthInDeviceunits = [MiscSpace strokePixelsFromDecVA: acuityStartDecimal * 2];  break;
        case 3:  if (responseWasCorrectCumulative) stimStrengthInDeviceunits = [MiscSpace strokePixelsFromDecVA: acuityStartDecimal * 4];  break;
        case 4:  if (responseWasCorrectCumulative) stimStrengthInDeviceunits = [MiscSpace strokePixelsFromDecVA: acuityStartDecimal * 8];  break;
    }
    if (stimStrengthInDeviceunits > gStrokeMaximal) stimStrengthInDeviceunits = gStrokeMaximal;
    if (stimStrengthInDeviceunits < gStrokeMinimal) stimStrengthInDeviceunits = gStrokeMinimal;
}


@end
