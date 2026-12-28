/*
This file is part of FrACT10, a vision test battery.
© 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>

2015-07-15 started
*/


@import <Foundation/CPObject.j>

@import "AlternativesGenerator.j"
@import "Thresholder.j";
@import "Optotypes.j";
@import "TrialHistoryManager.j"
@import "MDBDispersionEstimation.j"
@import "SoundManager.j"


@typedef StateType
kStateDrawBack = 0; kStateDrawFore = 1; kStateDrawFore2 = 2;


/**
 FractController

 */
@implementation FractController: CPWindowController {
    int iTrial;
    int nTrials;
    int nAlternatives;
    StateType state;
    BOOL isBonusTrial;
    BOOL responseWasCorrect;
    BOOL responseWasCorrectCumulative;
    char oldResponseKeyChar;
    char responseKeyChar;
    float stimStrengthInThresholderUnits;
    float stimStrengthInDeviceunits;
    float viewWidthHalf;
    float viewHeightHalf;
    float strokeSizeInPix;
    float spatialFreqCPD;
    float contrastMichelsonPercent;
    float xEccInPix;
    float yEccInPix; //eccentricity
    Thresholder thresholder;
    AlternativesGenerator alternativesGenerator;
    AlternativesGenerator alternativesGeneratorEccentRandomizeX;
    AlternativesGenerator alternativesGeneratorEccentRandomizeY;
    Optotypes optotypes;
    CPString trialInfoString @accessors;
    CPTimer timerDisplay;
    CPTimer timerResponse;
    CPTimer timerFixMark;
    CPTimer timerAutoResponse;
    CPTimer timerIsi;
    CPTimer timerBalmOff;
    CPString kRangeLimitDefault;
    CPString kRangeLimitOk;
    CPString kRangeLimitValueAtFloor;
    CPString kRangeLimitValueAtCeiling;
    CPString rangeLimitStatus;
    CPString abortCharacter;
    CPString ci95String;
    BOOL responseButtonsAdded;
    BOOL isSpecialBcmDone;
    BOOL discardKeyEntries; //this allows flushing the event queue to discard early responses
    CPColor colorForeUndithered;
    CPColor colorBackUndithered;
}


- (void) updateViewWidthHeight {
    [gAppController setViewWidth: CGRectGetWidth([[self window] frame])]; //in principle this window is same size…
    [gAppController setViewHeight: CGRectGetHeight([[self window] frame])]; //as Appcontroller's. Making sure.
    viewWidthHalf = gAppController.viewWidth / 2;  viewHeightHalf = gAppController.viewHeight / 2;
}


- (id) initWithWindow: (CPWindow) aWindow { //console.info("FractController>initWithWindow");
    self = [super initWithWindow: aWindow];
    if (self) {
        [[self window] setFullPlatformWindow: YES];
        [aWindow setDelegate: self];
        [self updateViewWidthHeight];
        state = kStateDrawBack;
        kRangeLimitDefault = "";  kRangeLimitOk = "rangeOK";  kRangeLimitValueAtFloor = "atFloor";
        kRangeLimitValueAtCeiling = "atCeiling";  rangeLimitStatus = kRangeLimitDefault;
        isSpecialBcmDone = NO;

        optotypes = [[Optotypes alloc] init];
        [Settings checkDefaults];
        abortCharacter = kKEY_RESPONSE_ABORT;
        [gAppController setRunAborted: YES];
        [[self window] makeKeyAndOrderFront: self];  [[self window] makeFirstResponder: self];

        [MDBDispersionEstimation initResultStatistics];  ci95String = "";
    }
    return self;
}


- (void) runStart { //console.info("FractController>runStart");
    [self _initializeTestParameters];
    [self _initializeGenerators];
    [self _initializeTestDetails];
    [self trialStart];
}


- (void) _initializeTestParameters {
    [self updateViewWidthHeight];
    [[CPNotificationCenter defaultCenter] postNotificationName: "settingsDidChange" object: nil]; //make sure everything is updated
    gStrokeMinimal = [Settings minStrokeAcuity]; //smallest possible stroke is ½pixel. Made into a Setting.
    gStrokeMaximal = Math.min(gAppController.viewHeight, gAppController.viewWidth) / (5 + [Settings margin4maxOptotypeIndex]); //leave a margin of ½·index around the largest optotype
    if (!([Settings showAcuityFormatLogMAR] || [Settings showAcuityFormatDecimal] ||  [Settings showAcuityFormatSnellenFractionFoot])) {
        [Settings setShowAcuityFormatLogMAR: YES];  [Settings setShowAcuityFormatDecimal: YES]; //make sure not all formats are de-selected
    }
    responseButtonsAdded = NO;
    iTrial = 0;
    oldResponseKeyChar = " ";
    state = kStateDrawBack;
    responseWasCorrect = YES;  responseWasCorrectCumulative = YES;
    strokeSizeInPix = [MiscSpace pixelFromDegree: [Settings contrastOptotypeDiameter] / 60] / 5;
}

- (void) _initializeGenerators {
    const obliqueOnlyG = [self isGratingAny] && [Settings isGratingObliqueOnly];
    alternativesGenerator = [[AlternativesGenerator alloc] initWithNumAlternatives: nAlternatives andNTrials: nTrials obliqueOnly: obliqueOnlyG];
    if ([Settings eccentRandomizeX]) {
        alternativesGeneratorEccentRandomizeX = [[AlternativesGenerator alloc] initWithNumAlternatives: 2 andNTrials: nTrials obliqueOnly: NO];
    }
    if ([Settings eccentRandomizeY]) {
        alternativesGeneratorEccentRandomizeY = [[AlternativesGenerator alloc] initWithNumAlternatives: 2 andNTrials: nTrials obliqueOnly: NO];
    }
    thresholder = [[Thresholder alloc] initWithNumAlternatives: nAlternatives];
    [TrialHistoryManager initWithNumTrials: nTrials];
}

- (void) _initializeTestDetails {
    const dateTime = [CPDate date];
    gTestDetails[td_dateTimeOfRunStart] = dateTime;
    gTestDetails[td_dateOfRunStart] = [Misc date2YYYY_MM_DD: dateTime];
    gTestDetails[td_timeOfRunStart] = [Misc date2HH_MM_SS: dateTime];
    gTestDetails[td_decimalMark] = [Settings decimalMarkChar];
    gTestDetails[td_ID] = [Settings patID];
    gTestDetails[td_eyeCondition] = gEyeIndex2string[[Settings eyeIndex]];
    gTestDetails[td_testName] = [Misc testNameGivenTestID: gCurrentTestID];
    gTestDetails[td_eccentricityX] = [Settings eccentXInDeg];
    gTestDetails[td_eccentricityY] = [Settings eccentYInDeg];
}


/**
 This is a hook, for instance for the initial 4 acuity steps
 */
- (void) modifyDeviceStimulus { //console.info("FractController>modifyDeviceStimulus");
}


- (void) trialStart { //console.info("FractController>trialStart");
    discardKeyEntries = YES;
    iTrial += 1;
    stimStrengthInThresholderUnits = [thresholder nextStim2apply]; //console.info("stimStrengthInThresholderUnits ", stimStrengthInThresholderUnits);
    [self modifyThresholderStimulus]; //e.g. for bonus trials
    stimStrengthInDeviceunits = [self stimDeviceunitsFromThresholderunits: stimStrengthInThresholderUnits]; //console.info("stimStrengthInDeviceunits ", stimStrengthInDeviceunits);
    if (iTrial > nTrials) { //testing after new stimStrength so we can use final threshold
        [self runEnd];  return;
    }
    [self modifyDeviceStimulus]; //e.g. let the first 4 follow DIN
    if (isSpecialBcmDone) return;

    [alternativesGenerator nextAlternative];
    xEccInPix = -[MiscSpace pixelFromDegree: [Settings eccentXInDeg]];
    yEccInPix = [MiscSpace pixelFromDegree: [Settings eccentYInDeg]]; //pos y: ↑
    if ([Settings eccentRandomizeX]) {
        if ([alternativesGeneratorEccentRandomizeX nextAlternative] !== 0)  {
            xEccInPix *= -1;
        }
    }
    if ([Settings eccentRandomizeY]) {
        if ([alternativesGeneratorEccentRandomizeY nextAlternative] !== 0)  {
            yEccInPix *= -1;
        }
    }
    const tIsi = kBalmTestIDs.includes(gCurrentTestID) ? [Settings balmIsiMillisecs] : [Settings timeoutIsiMillisecs];
    timerIsi = [CPTimer scheduledTimerWithTimeInterval: tIsi / 1000 target:self selector:@selector(onTimeoutIsi:) userInfo:nil repeats:NO];
    state = kStateDrawBack; [[[self window] contentView] setNeedsDisplay: YES];
}
- (void) onTimeoutIsi: (CPTimer) timer { //CPLog("onTimeoutIsi");
    //now we can draw the stimulus
    let tDisp = (gCurrentTestID === kTestBalmLight) ? ([Settings balmOnMillisecs] / 1000) : [Settings timeoutDisplaySeconds]; //BaLM has its own setting
    if ([self isContrastAny] && [Settings contrastShowFixMark]) {
        tDisp += [Settings contrastTimeoutFixmark] / 1000; //correcting for fixmarktime
    }
    timerDisplay = [CPTimer scheduledTimerWithTimeInterval: tDisp target:self selector:@selector(onTimeoutDisplay:) userInfo:nil repeats:NO];
    timerResponse = [CPTimer scheduledTimerWithTimeInterval: [Settings timeoutResponseSeconds] target:self selector:@selector(onTimeoutResponse:) userInfo:nil repeats:NO];
    if ([Settings autoRunIndex] !== kAutoRunIndexNone) {
        if ([self isAcuityOptotype] || [self isContrastAny] || [self isAcuityGrating]) {
            let autoTime = 0.4 + [Settings timeoutIsiMillisecs] / 1000
            if ([self isContrastAny]) {
                autoTime += [Settings contrastTimeoutFixmark] / 1000;
            }
            timerAutoResponse = [CPTimer scheduledTimerWithTimeInterval: autoTime target:self selector:@selector(onTimeoutAutoResponse:) userInfo:nil repeats:NO];
        }
    }
    state = kStateDrawFore; [[[self window] contentView] setNeedsDisplay: YES];
}


/**
 Standard drawing setup for all tests, including the display transform.
 Pairs CGContextSaveGState / CGContextRestoreGState around drawBlock.
 */
- (void) withDrawingPrepared: (id) drawBlock { //console.info("FractController>withDrawingPrepared");
    cgc = [[CPGraphicsContext currentContext] graphicsPort];
    const viewBounds = [[[self window] contentView] bounds];
    CGContextSetFillColor(cgc, gColorBack);
    if ([self isAcuityTAO])
        CGContextSetFillColor(cgc, [CPColor whiteColor]); //contrast always 100% with TAO
    if ([self isContrastOptotype] && [Settings isContrastDithering]) {
        CGContextSetFillColor(cgc, colorBackUndithered); //else black background is briefly visible, due to dithering delay
        CGContextFillRect(cgc, viewBounds);
        CGContextSetFillColor(cgc, gColorBack);
    }
    CGContextFillRect(cgc, viewBounds);
    CGContextSaveGState(cgc);
    try {
        CGContextTranslateCTM(cgc,  viewWidthHalf, viewHeightHalf); //origin to center
        CGContextTranslateCTM(cgc,  -xEccInPix, -yEccInPix); //eccentric if desired
        switch ([Settings displayTransform]) { //mirroring etc.
            case 1: CGContextScaleCTM(cgc, -1, 1);  break;
            case 2: CGContextScaleCTM(cgc, 1, -1);  break;
            case 3: CGContextScaleCTM(cgc, -1, -1);  break;
        }
        CGContextSetFillColor(cgc, gColorFore);
        if (drawBlock) drawBlock();
    } finally {
        CGContextRestoreGState(cgc);
    }
}


/**
 Undo the display transform, so that the buttons in TAO are ok
 */
- (void) drawingPreparedTransformUndo {
    switch ([Settings displayTransform]) { //opposite sequence than above: scale, then translate
        case 1: CGContextScaleCTM(cgc, -1, 1);  break;
        case 2: CGContextScaleCTM(cgc, 1, -1);  break;
        case 3: CGContextScaleCTM(cgc, -1, -1);  break;
    }
    CGContextTranslateCTM(cgc,  xEccInPix, yEccInPix);
    CGContextTranslateCTM(cgc,  -viewWidthHalf, -viewHeightHalf);
}


/**
 Draw the trial info (top left) after everything else has been drawn
 */
- (void) drawStimulusInRect: (CGRect) dirtyRect { //console.info("FractController>drawStimulusInRect");
    if (gCurrentTestID == kTestAcuityLineByLine) return;
    if (![Settings showTrialInfo]) return;
    if (!trialInfoString) return;
    //CGContextSetFillColor(cgc, colOptotypeFore); would be unreadable with low contrast
    CGContextSetFillColor(cgc, [CPColor darkGrayColor]);
    CGContextSelectFont(cgc, [Settings trialInfoFontSize] + "px sans-serif");
    CGContextShowTextAtPoint(cgc, 10, 10, trialInfoString);
}


/**
 Embed in noise
 */
- (void) embedInNoise {
    if (![Settings embedInNoise]) return;
    if (!([self isAcuityOptotype] || [self isContrastOptotype])) return;
    let checksize = [self isContrastAny] ? strokeSizeInPix : stimStrengthInDeviceunits;
    checksize = Math.ceil(checksize / 5);
    const aCheck = CGRectMake(0, 0, checksize, checksize);
    const nx = Math.min(Math.ceil(viewWidthHalf / checksize), 16 * 5);
    const ny = Math.min(Math.ceil(viewHeightHalf / checksize), 16 * 5);
    const _alpha = [Settings noiseContrast] / 100;
    for (let ix = -nx; ix < nx; ix++) {
        for (let iy = -ny; iy < ny; iy++) {
            aCheck.origin.x = checksize * ix;
            aCheck.origin.y = checksize * iy;
            const lum = [MiscLight devicegrayFromLuminance: Math.random()];
            const col = [CPColor colorWithWhite: lum alpha: _alpha];
            CGContextSetFillColor(cgc, col);
            CGContextFillRect(cgc, aCheck);
        }
    }
}


/**
 Draw touch controls
 */
- (void) drawTouchControls {
    if ((![Settings enableTouchControls]) || (responseButtonsAdded)) return;
    let sze = 52, sze2 = sze / 2;
    switch  (gCurrentTestID) { //kTestAcuityTAO, kTestAcuityVernier: done in instance
        case kTestAcuityLetters: case kTestContrastLetters:
            [self _drawTouchControlsForLetters: sze sze2: sze2];
            break;
        case kTestAcuityLandolt: case kTestContrastLandolt: case kTestContrastG:
            [self _drawTouchControlsForC: sze sze2: sze2];
            break;
        case kTestAcuityE: case kTestContrastE:
            [self _drawTouchControlsForE: sze sze2: sze2];
    }
    [self buttonCenteredAtX: gAppController.viewWidth - sze2 - 1 y: viewHeightHalf - sze2 - 1 size: sze title: "Ø"];
}

- (void) _drawTouchControlsForLetters: (float) sze sze2: (float) sze2 {
    sze = gAppController.viewWidth / ((nAlternatives+1) * 1.4 + 1);
    for (let i = 0; i < nAlternatives; i++) {
        [self buttonCenteredAtX: (i + 0.9) * 1.4 * sze y: viewHeightHalf - sze2 - 1
                           size: sze title: [@"CDHKNORSVZØ" characterAtIndex: i]];
    }
}

- (void) _drawTouchControlsForC: (float) sze sze2: (float) sze2 {
    const radius = 0.5 * Math.min(gAppController.viewWidth, gAppController.viewHeight) - sze2 - 1;
    for (let i = 0; i < 8; i++) {
        if ( ([Settings nAlternatives] > 4)  || (![Misc isOdd: i])) {
            let iConsiderObliqueOnly = i;
            if ((([Settings nAlternatives] === 4) && [Settings isLandoltObliqueOnly])
                || ([self isGratingAny] && [Settings isGratingObliqueOnly])) iConsiderObliqueOnly++;
            const ang = iConsiderObliqueOnly / 8 * 2 * Math.PI;
            [self buttonCenteredAtX: viewWidthHalf + Math.cos(ang) * radius y:  Math.sin(ang) * radius size: sze title: [@"632147899" characterAtIndex: iConsiderObliqueOnly]];
        }
    }
}

- (void) _drawTouchControlsForE: (float) sze sze2: (float) sze2 {
    [self buttonCenteredAtX: gAppController.viewWidth-sze2 y: 0 size: sze title: kKEY_RESPONSE_RIGHT];
    [self buttonCenteredAtX: sze2 y: 0 size: sze title: kKEY_RESPONSE_LEFT];
    [self buttonCenteredAtX: viewWidthHalf y: -viewHeightHalf + sze2 size: sze title: kKEY_RESPONSE_UP];
    [self buttonCenteredAtX: viewWidthHalf y: viewHeightHalf - sze2 size: sze title: kKEY_RESPONSE_DOWN];
}

- (void) buttonCenteredAtX: (float) x y: (float) y size: (float) size title: (CPString) title {
    [self buttonCenteredAtX: x y: y size: size title: title keyEquivalent: title];
}
- (void) buttonCenteredAtX: (float) x y: (float) y size: (float) size title: (CPString) title keyEquivalent: (CPString) keyEquivalent { //console.info("FractControllerAcuityE>buttonAtX…", x, y, size, title, keyEquivalent);
    y = y + viewHeightHalf //contentView is not affected by CGContextTranslateCTM, so I'm shifting y here to 0 at center
    const sze2 = size / 2;
    const button = [[CPButton alloc] initWithFrame: CGRectMake(x - sze2, y - sze2, size, size)];
    [button setTitle: title];  [button setKeyEquivalent: keyEquivalent];
    [button setTarget: self];  [button setAction: @selector(responseButton_action:)];
    [button setBezelStyle: CPRoundRectBezelStyle];
    [[[self window] contentView] addSubview: button];
    responseButtonsAdded = YES;
}
- (IBAction) responseButton_action: (id) sender { //console.info("FractController>responseButton_action");
    responseKeyChar = [sender keyEquivalent]; //console.info("<",responseKeyChar,">");
    if (responseKeyChar === "Ø") [self runEnd];
    else [super processKeyDownEvent];
}


- (void) onTimeoutDisplay: (CPTimer) timer { //console.info("FractController>onTimeoutDisplay");
    state = kStateDrawBack;  [[[self window] contentView] setNeedsDisplay: YES];
}


- (void) onTimeoutResponse: (CPTimer) timer { //console.info("FractController>onTimeoutResponse");
    responseWasCorrect = NO;
    [TrialHistoryManager setResponded: -1];
    [TrialHistoryManager setPresented: [alternativesGenerator currentAlternative]];
    [self trialEnd];
}


- (void) onTimeoutAutoResponse: (CPTimer) timer { //console.info("FractController>onTimeoutAutoResponse");
    const arIndex = [Settings autoRunIndex] - 1;
    if ([self isAcuityOptotype]) {
        const logMARcurrent = [MiscSpace logMARFromStrokePixels: stimStrengthInDeviceunits];
        let logMARtarget = [-0.3, 0.0, 0.3][arIndex];
        if ([Settings doThreshCorrection]) logMARtarget += Math.log10(kThresholdCorrectionFactor4Ascending);
        responseWasCorrect = logMARcurrent > logMARtarget;
    }
    if ([self isContrastOptotype]) {
        responseWasCorrect = stimStrengthInDeviceunits < [1.8, 1.4, 1.0][arIndex];
    }
    if ([self isContrastG]) {
        //const contrastMichelsonPercentCurrent = [MiscLight contrastMichelsonPercentFromLogCSWeber: stimStrengthInDeviceunits]
        //responseWasCorrect = contrastMichelsonPercentCurrent > [30.0, 3.0, 0.3][arIndex];
        responseWasCorrect = contrastMichelsonPercent > [30.0, 3.0, 0.3][arIndex];
    }
    if ([self isAcuityGrating]) {
        responseWasCorrect = spatialFreqCPD < [0.3, 1, 10][arIndex];
    }
    [TrialHistoryManager setPresented: [alternativesGenerator currentAlternative]];
    [TrialHistoryManager setResponded: -1]; //doesn't make sense on autorun, but something needs to be entered
    [self trialEnd];
}


- (void) processKeyDownEvent { //console.info("FractController>processKeyDownEvent");
    if (discardKeyEntries) return; //flushing the event queue to discard early responses
    const ca = [alternativesGenerator currentAlternative];
    if (responseKeyChar === "Ø") {
        [self runEnd]; //added for the phone response box
        return;
    }
    const r = [self responseNumberFromChar: responseKeyChar];
    [TrialHistoryManager setPresented: ca];
    [TrialHistoryManager setResponded: r];
    responseWasCorrect = (r === ca);
    [self trialEnd];
}


//for a two directions/alternatives test
//0 & 4=valid; -1=ignore; -2=invalid
- (int) responseNumber2FromChar: (CPString) keyChar { //console.info("responseNumber2FromChar>responseNumberFromChar: ", keyChar);
    switch (keyChar) { //0=no light, 4=light
        case CPLeftArrowFunctionKey: case CPDownArrowFunctionKey:
        case kKEY_RESPONSE_DOWN: case kKEY_RESPONSE_LEFT: return 0;
        case CPRightArrowFunctionKey: case CPUpArrowFunctionKey:
        case kKEY_RESPONSE_RIGHT: case kKEY_RESPONSE_UP: return 4;
        case kKEY_RESPONSE_ABORT: return -1;
    }
    return -2; //invalid key
}
//for a four cardinal directions/alternatives
- (int) responseNumber4FromChar: (CPString) keyChar {
    //console.info("FractController>responseNumber4FromChar: ", keyChar);
    switch (keyChar) {
        case CPRightArrowFunctionKey: case kKEY_RESPONSE_RIGHT: return 0; //→
        case CPDownArrowFunctionKey: case kKEY_RESPONSE_DOWN: return 6; //↓
        case CPLeftArrowFunctionKey: case kKEY_RESPONSE_LEFT: return 4; //←
        case CPUpArrowFunctionKey: case kKEY_RESPONSE_UP: return 2; //↑
        case kKEY_RESPONSE_ABORT: return -1;
    }
    return -2; //invalid key
}
//8 directions/alternatives, this can be used for Landolt rings
//0–8: valid; -1: ignore; -2: invalid
- (int) responseNumber8FromChar: (CPString) keyChar { //console.info("FractController>responseNumber8FromChar: ", keyChar);
    switch (keyChar) {
        case CPLeftArrowFunctionKey: case kKEY_RESPONSE_LEFT: return 4;
        case CPRightArrowFunctionKey: case kKEY_RESPONSE_RIGHT: return 0;
        case CPUpArrowFunctionKey: case kKEY_RESPONSE_UP: return 2;
        case CPDownArrowFunctionKey: case kKEY_RESPONSE_DOWN: return 6;
        case kKEY_RESPONSE_UP_RIGHT: return 1;
        case kKEY_RESPONSE_UP_LEFT: return 3;
        case kKEY_RESPONSE_DOWN_LEFT: return 5;
        case kKEY_RESPONSE_DOWN_RIGHT: return 7;
        case kKEY_RESPONSE_ABORT: return -1;
    }
    return -2; //invalid key
}
//10 alternatives, this can be used for Letters
- (int) responseNumber10FromChar: (CPString) keyChar { //console.info("FractController>responseNumber10FromChar: ", keyChar);
    const keyMap = {"C": 0, "D": 1, "H": 2, "K": 3, "N": 4, "O": 5,
        "R": 6, "S": 7, "V": 8, "Z": 9, kKEY_RESPONSE_ABORT: -1};
    const result = keyMap[[keyChar uppercaseString]];
    return result !== undefined ? result : -2; //if key exists, return its value, otherwise -2
}


- (void) invalidateTrialTimers {
    [timerDisplay invalidate];  timerDisplay = nil;
    [timerResponse invalidate];  timerResponse = nil;
    [timerAutoResponse invalidate];  timerAutoResponse = nil;
    [timerIsi invalidate];  timerIsi = nil;
}


- (void) trialEnd { //console.info("FractController>trialEnd");
    [self invalidateTrialTimers];

    [TrialHistoryManager setIsCorrect: responseWasCorrect]; //placed here so reached by "onTimeoutAutoResponse"
    [thresholder enterTrialOutcomeWithAppliedStim: [self stimThresholderunitsFromDeviceunits: stimStrengthInDeviceunits] wasCorrect: responseWasCorrect];
    switch ([Settings auditoryFeedback4trialIndex]) { //case 0: nothing
        case kAuditoryFeedback4trialIndexAlways:
            [[SoundManager sharedManager] playSound: kSoundTrialYes];  break;
        case kAuditoryFeedback4trialIndexOncorrect:
            if (responseWasCorrect) [[SoundManager sharedManager] playSound: kSoundTrialYes];  break;
        case kAuditoryFeedback4trialIndexWithinfo:
            if (responseWasCorrect) [[SoundManager sharedManager] playSound: kSoundTrialYes];
            else [[SoundManager sharedManager] playSound: kSoundTrialNo];
            break;
    }
    [TrialHistoryManager trialEnded];
    [self trialStart];
}


//For crowing: gap between optotype border and border of the crowder
- (float) crowdingGapFromStrokeWidth: (float) stroke {
    let returnVal = 2 * stroke; //case 0
    switch ([Settings crowdingDistanceCalculationType]) {
        case 1:
            returnVal = [MiscSpace pixelFromDegree: 2.6 / 60.0];  break;
        case 2:
            returnVal = [MiscSpace pixelFromDegree: 30 / 60.0];  break;
        case 3: //1 optotype (like ETDRS)
            returnVal = 5 * stroke;  break;
    }
    return returnVal;
}


- (void) drawCrowdingOfType: (int) crowdingType stroke: (float) stroke {
    if (crowdingType <= 0) return;
    CGContextSaveGState(cgc);
    try {
        CGContextTranslateCTM(cgc, viewWidthHalf, viewHeightHalf); //origin to center
        CGContextTranslateCTM(cgc, -xEccInPix, -yEccInPix);
        const crowdingGap = [self crowdingGapFromStrokeWidth: stroke];
        const distance4bars = crowdingGap + (0.5 + 2.5) * stroke;
        const distance4optotypes = crowdingGap + 5 * stroke;
        CGContextSetLineWidth(cgc, stroke);
        CGContextSetStrokeColor(cgc, gColorFore);
        switch (crowdingType) {
            case 1: //flanking bars
                const length2 = stroke * 2.5;
                [optotypes strokeVLineAtX: -distance4bars y0: -length2 y1: length2];
                [optotypes strokeVLineAtX: distance4bars y0: -length2 y1: length2];
                break;
            case 2: //flanking rings
                for (let i = -1; i <= 1; i++) {
                    const tempX = i * distance4optotypes;
                    CGContextTranslateCTM(cgc, -tempX, 0);
                    if (i !== 0) [optotypes drawLandoltWithStrokeInPx: stroke landoltDirection: -1];
                    CGContextTranslateCTM(cgc, +tempX, 0);
                }
                break;
            case 3: //surrounding bars
                const length4 = stroke * 4;
                CGContextSetLineCap(cgc, kCGLineCapRound);
                [optotypes strokeVLineAtX: -distance4bars y0: -length4 y1: length4];
                [optotypes strokeVLineAtX: distance4bars y0: -length4 y1: length4];
                [optotypes strokeHLineAtX0: -length4 y: -distance4bars x1: length4];
                [optotypes strokeHLineAtX0: -length4 y: distance4bars x1: length4];
                break;
            case 4: //surrounding ring: gap + 2.5 strokes + ½ stroke for stroke width
                [optotypes strokeCircleAtX: 0 y: 0 radius: distance4bars];
                break;
            case 5: //surrounding square
                const frameSizeX2 = 2 * distance4bars, frameSize = distance4bars;
                CGContextStrokeRect(cgc, CGRectMake(-frameSize, -frameSize, frameSizeX2, frameSizeX2));
                break;
            case 6: //row of optotypes
                let rowAlternatives = [[AlternativesGenerator alloc] initWithNumAlternatives: nAlternatives andNTrials: 5 obliqueOnly: NO];
                for (let i = -2; i <= 2; i++) {
                    const tempX = i * distance4optotypes;
                    CGContextTranslateCTM(cgc, -tempX, 0);
                    if (i !== 0) {
                        let directionInRow = [rowAlternatives nextAlternative];
                        if (directionInRow === [alternativesGenerator currentAlternative])
                            directionInRow = [rowAlternatives nextAlternative];
                        switch (gCurrentTestID) {
                            case kTestAcuityLetters:
                            case kTestContrastLetters:
                                [optotypes drawLetterNr: directionInRow withStrokeInPx: stroke]; break;
                            case kTestAcuityE:
                            case kTestContrastE:
                                [optotypes tumblingEWithStrokeInPx: stroke direction: directionInRow]; break;
                            case kTestAcuityTAO:
                                [gAppController.taoController drawTaoWithStrokeInPx: stroke taoNumber: directionInRow]; break;
                            default:
                                [optotypes drawLandoltWithStrokeInPx: stroke landoltDirection: directionInRow];
                        }
                    }
                    CGContextTranslateCTM(cgc, +tempX, 0);
                }
                break;
        }
    } finally {
        CGContextRestoreGState(cgc);
    }
}


- (async void) runEnd { //console.info("FractController>runEnd");
    [self invalidateTrialTimers];
    const sv = [[[self window] contentView] subviews];
    for (let svi of sv) [svi removeFromSuperview];
    [[self window] setDelegate: nil];
    [[self window] close];
    [gAppController setRunAborted: (iTrial <= nTrials)]; //premature end, including an unanswered final trial
    [gAppController setCurrentTestResultExportString: [self composeExportString]];
    //delay to give the screen time to update for immediate response feedback
    await [Misc asyncDelaySeconds: 0.03];
    [TrialHistoryManager runEnded];
    [gAppController setCurrentTestResultsHistoryExportString: [TrialHistoryManager resultsHistoryString]];
    if ([Settings giveAuditoryFeedback4run]) [[SoundManager sharedManager] playSound: kSoundRunEnd];

    let exportString = [gAppController currentTestResultExportString];
    exportString += [self _appendCI95Info];
    exportString += [self _appendColorInfo];
    exportString += [self _appendNoiseInfo];
    exportString += [self _appendGratingInfo];
    exportString += [self _appendHPOCodeInfo];
    [gAppController setCurrentTestResultExportString: exportString + CPCarriageReturnCharacter];
    [gAppController runEnd];
}


- (CPString) _appendCI95Info {
    if (![Settings showCI95]) return "";
    if ([gAppController runAborted]) return "";
    if (![self isAcuityOptotype]) return "";
    //the calculation causes a delay of < ½ s with nSamples=10,000
    const historyResultsDF = [TrialHistoryManager composeInfo4CI];
    const hCI = [MDBDispersionEstimation calculateCI95halfFromDF: historyResultsDF guessingProbability: 1.0 / nAlternatives nSamples: gNSamplesCI95];
    gTestDetails[td_halfCI95] = hCI;
    ci95String = " ± " + [Misc stringFromNumber: hCI decimals: 2 localised: YES]; //this↓ will add CI95 info
    [gAppController setResultStringFieldTo: [self acuityComposeResultString]]; //↑via side effect, sadly
    return CPTabCharacter + "halfCI95" + CPTabCharacter + [Misc stringFromNumber: hCI decimals: 3 localised: YES];
}

- (CPString) _appendColorInfo {
    if (![Settings isAcuityColor]) return "";
    if (![self isAcuityOptotype]) return "";
    if ([self isAcuityTAO]) return "";
    gTestDetails[td_colorFore] = gColorFore;
    gTestDetails[td_colorBack] = gColorBack;
    return CPTabCharacter + "colorFore" + CPTabCharacter + [gColorFore hexString] + CPTabCharacter + "colorBack" + CPTabCharacter + [gColorBack hexString];
}

- (CPString) _appendNoiseInfo {
    if (![Settings embedInNoise]) return "";
    if ([self isAcuityTAO]) return "";
    if (!([self isAcuityOptotype] || [self isContrastOptotype])) return "";
    gTestDetails[td_noiseContrast] = [Settings noiseContrast];
    return CPTabCharacter + "noiseContrast" + CPTabCharacter + [Misc stringFromInteger: [Settings noiseContrast]];
}

- (CPString) _appendGratingInfo {
    if (gCurrentTestID !== kTestContrastG) return "";
    gTestDetails[td_gratingShape] = [Settings gratingShapeIndex];
    return CPTabCharacter + "gratingShape" + CPTabCharacter + [Settings gratingShapeIndex];
}

- (CPString) _appendHPOCodeInfo {
    if (![self isAcuityOptotype]) return "";
    if (![Settings shouldExportHPOCode]) return "";
    return CPTabCharacter + "HPOCode" + CPTabCharacter + [Misc hpoCodeFromLogMAR: [self resultValue4Export]];
}


- (BOOL) acceptsFirstResponder {
    return YES;
}


/**
 Here's were we read the response keys
 */
- (void) keyDown: (CPEvent) theEvent { //console.info("FractController>keyDown");
    responseKeyChar = [[[theEvent characters] characterAtIndex: 0] uppercaseString];
    const responseKeyCode = [theEvent keyCode];
    if ((responseKeyCode === CPEscapeKeyCode) || ((responseKeyChar === abortCharacter) && (oldResponseKeyChar === abortCharacter))) {
        [self runEnd];  return;
    }
    oldResponseKeyChar = responseKeyChar;
    if (responseKeyChar !== abortCharacter) [self processKeyDownEvent];
}


/**
 "stimThresholderunits" are on a linear 0…1 scale
 "Deviceunits" are the corresponding pixels for acuity or logCSWeber for contrast
 */
- (float) stimThresholderunitsFromDeviceunits: (float) ntve {
    console.info("FractController>stimThresholderunitsFromDeviceunits OVERRIDE THIS!");
    return ntve;
}


- (float) stimDeviceunitsFromThresholderunits: (float) generic {
    console.info("FractController>stimDeviceunitsFromThresholderunits OVERRIDE THIS!");
    return generic;
}


- (void) modifyThresholderStimulusWithBonus { //console.info("FractController>modifyThresholderStimulusWithBonus");
    if (iTrial > nTrials) return; //don't change if done
    isBonusTrial = (iTrial % 6 === 0) && (iTrial !== 6);
    //console.info("isBonusTrial", isBonusTrial);
    if (isBonusTrial) stimStrengthInThresholderUnits = Math.min(stimStrengthInThresholderUnits + 0.2, 1.0);
}


/**
 Calculate ≤ or ≥ as needed. Needs to be inverted for LogMAR
 */
- (CPString) rangeStatusIndicatorStringInverted: (BOOL) invert {
    //console.info("FractController>rangeStatusIndicatorStringInverted");
    let sFloor = kRangeLimitValueAtFloor, sCeil = kRangeLimitValueAtCeiling, s = "";
    if (invert) {
        let sTemp = sCeil;  sCeil = sFloor;  sFloor = sTemp;
    }
    if (rangeLimitStatus === sFloor) {
        s += " ≥ ";
    } else {
        if (rangeLimitStatus === sCeil) {
            s += " ≤ ";
        } else {
            s += " ";
        }
    }
    //console.info(s);
    return s;
}


/**
 Initial part of the export string, used by acuity & contrast…
 */
- (CPString) generalComposeExportString { //console.info("FractController>generalComposeExportString");
    const nowDateTime = [CPDate date];
    let s = "vsExportFormat" + CPTabCharacter + kVersionOfExportFormat;
    s += CPTabCharacter + "vsFrACT" + CPTabCharacter + gVersionDateOfFrACT;
    s += CPTabCharacter + "decimalMark" + CPTabCharacter + [Settings decimalMarkChar];
    s += CPTabCharacter + "ID" + CPTabCharacter + [Settings patID];
    s += CPTabCharacter + "eyeCondition" + CPTabCharacter + gEyeIndex2string[[Settings eyeIndex]];
    s += CPTabCharacter + "date" + CPTabCharacter + [Misc date2YYYY_MM_DD: nowDateTime];
    s += CPTabCharacter + "time" + CPTabCharacter + [Misc date2HH_MM_SS: nowDateTime];
    s += CPTabCharacter + "test" + CPTabCharacter + [Misc testNameGivenTestID: gCurrentTestID];
    return s;
}
//in order to not mangle parameter sequence I'm tucking this addition at the end
//to be used for optional conditions
- (CPString) generalComposeExportStringFinalize: (CPString) s {
    if (([Settings eccentXInDeg] !== 0) || ([Settings eccentYInDeg] !== 0)) {
        s += CPTabCharacter + "eccentricityX" + CPTabCharacter + [Misc stringFromNumber: [Settings eccentXInDeg] decimals: 1 localised: YES];
        s += CPTabCharacter + "eccentricityY" + CPTabCharacter + [Misc stringFromNumber: [Settings eccentYInDeg] decimals: 1 localised: YES];
    }
    return s;
}


/**
 Helpers
 */
- (BOOL) isAcuityTAO {
    return [kTestAcuityTAO].includes(gCurrentTestID);
}
- (BOOL) isAcuityOptotype {
    return [kTestAcuityLetters, kTestAcuityLandolt, kTestAcuityE, kTestAcuityTAO].includes(gCurrentTestID);
}
- (BOOL) isAcuityGrating {
    return (gCurrentTestID === kTestContrastG) && ([Settings what2sweepIndex] === 1);
}
- (BOOL) isAcuityAny {
    return ([self isAcuityOptotype] || (gCurrentTestID === kTestAcuityVernier) || [self isAcuityGrating]);
}
- (BOOL) isContrastG {
    return [kTestContrastG].includes(gCurrentTestID) && (![self isAcuityGrating]);
}
- (BOOL) isContrastOptotype { //console.info("isContrastOptotype ", gCurrentTestID);
    return [kTestContrastLetters, kTestContrastLandolt, kTestContrastE].includes(gCurrentTestID);
}
- (BOOL) isContrastAny {
    return [self isContrastOptotype] || (gCurrentTestID === kTestContrastG);
}
- (BOOL) isGratingAny {
    return gCurrentTestID === kTestContrastG;
}

@end
