/*
 This file is part of FrACT10, a vision test battery.
 © 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>

 AppController.j

 Created by mb on 2017-07-12.
 */

@import <Foundation/Foundation.j>
@import <AppKit/CPView.j> //don't need to include the full `AppKit.j`
@import <AppKit/CPWindowController.j>
@import <AppKit/CPAlert.j>
@import <AppKit/CPWebView.j>

@import "Globals.j"
@import "Misc.j"
@import "FractView.j"
@import "FractController.j"
@import "FractControllerAcuityLetters.j"
@import "FractControllerAcuityLandolt.j"
@import "FractControllerAcuityE.j"
@import "FractControllerAcuityTAO.j"
@import "FractControllerAcuityVernier.j"
@import "FractControllerContrastLetters.j"
@import "FractControllerContrastC.j"
@import "FractControllerContrastE.j"
@import "FractControllerContrastG.j"
@import "FractControllerContrastDitherUnittest.j"
@import "FractControllerAcuityLineByLine.j"
@import "FractControllerBalmLight.j"
@import "FractControllerBalmLocation.j"
@import "FractControllerBalmMotion.j"
@import "FractControllerCalCheck.j"
@import "RewardsController.j"
@import "TAOController.j"
@import "SoundManager.j"
@import "GammaView.j"
@import "MDBSetHandCursor.j"
@import "MDBButton_Test.j"
@import "MDBLabel.j"
@import "MDBAlert.j"
@import "QRPanel.j"
@import "Presets.j"
@import "ResponseBoxController.j"
@import "ControlDispatcher.j"
@import "CardController.j"
@import "AboutAndHelpController.j"
@import "PlotController.j"
@import "CheckingContrastController.j"
@import "ResponseInfoPanelController.j"
@import "ExportManager.j"


/**
 AppController

 */

@implementation AppController: CPWindowController {
    @outlet CPPanel settingsPanel;
    @outlet MDBButton_Test buttonAcuityTAO;
    @outlet CPButton buttonExportClip;
    @outlet CPButton buttonExportPDF;
    @outlet CPButton buttonPlot;
    @outlet CPButton radioButtonAcuityBW;
    @outlet CPButton radioButtonAcuityColor;
    @outlet GammaView gammaView;
    @outlet CPPopUpButton settingsPanePresetsPopUpButton;
    @outlet CPPopUpButton settingsPaneSoundsTrialStartPopUp;
    @outlet CPPopUpButton settingsPaneMiscSoundsTrialYesPopUp;
    @outlet CPPopUpButton settingsPaneMiscSoundsTrialNoPopUp;
    @outlet CPPopUpButton settingsPaneMiscSoundsRunEndPopUp;
    @outlet MDBLabel resultStringField;
    @outlet CPTextField calibrationWarningField;
    CPWindow fractControllerWindow;
    CPPanel currentInfoPanel;
    CPString versionDateString @accessors; //for the main Xib window top right
    CPString currentTestResultUnit @accessors;
    CPString currentTestResultExportString @accessors;
    CPString currentTestResultsHistoryExportString @accessors;
    CPString currentUUID @accessors;
    CPImageView rewardImageView;
    RewardsController rewardsController;
    TAOController taoController;
    ExportManager exportManager;
    Presets presets @accessors;
    FractController currentFractController;
    BOOL settingsNeededNewDefaults;
    BOOL runAborted @accessors;
    BOOL has4orientations @accessors;
    BOOL has2orientations @accessors;
    BOOL is2alternatives @accessors;
    BOOL is4alternatives @accessors;
    BOOL is8plusAlternatives @accessors;
    id allPanels;
    int settingsPaneTabViewSelectedIndex @accessors;
    CPColor colorOfBestPossibleAcuity @accessors;
    CPNumberFormatter numberFormatter;
    @outlet CPTextField contrastMaxLogCSWeberField;
    @outlet CPTextField gammaValueField;
    int decimalMarkCharIndexPrevious;
    @outlet CPTextField decimalMarkCharField;
    float viewWidth @accessors; //only needed in FracController, but declared here easier to also show in GUI
    float viewHeight @accessors;
    float windowDevicePixelRatio @accessors;
}


/**
 Accessing the foreground/background color for acuity optotypes as saved across restart in Settings.
 Within FrACT use globals gColorFore/gColorBack; need to synchronise [Gratings have their own].
 @return the current foreground color
 Colors cannot be saved as objects in userdefaults, probably because serialiser not implemented
 NSUnarchiveFromData, Error message [CPData encodeWithCoder:] unrecognized selector
 https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/DrawColor/Tasks/StoringNSColorInDefaults.html
 */
- (CPColor) acuityForeColorAppC {
    return gColorFore;
}
- (void) setAcuityForeColorAppC: (CPColor) col {
    if ([gColorFore isEqual: col]) return;
    [self willChangeValueForKey: @"acuityForeColorAppC"];
    gColorFore = col;
    [Settings setAcuityForeColor: gColorFore];
    [self didChangeValueForKey: @"acuityForeColorAppC"];
}
- (CPColor) acuityBackColorAppC {
    return gColorBack;
}
- (void) setAcuityBackColorAppC: (CPColor) col {
    if ([gColorBack isEqual: col]) return;
    [self willChangeValueForKey: @"acuityBackColorAppC"];
    gColorBack = col;
    [Settings setAcuityBackColor: gColorBack];
    [self didChangeValueForKey: @"acuityBackColorAppC"];
}
- (void) setGratingForeColor: (CPColor) col {
    if ([[Settings gratingForeColor] isEqual: col]) return;
    [self willChangeValueForKey: @"gratingForeColor"];
    [Settings setGratingForeColor: col];
    [self didChangeValueForKey: @"gratingForeColor"];
}
- (CPColor) gratingForeColor {return [Settings gratingForeColor];}
- (void) setGratingBackColor: (CPColor) col {
    if ([[Settings gratingBackColor] isEqual: col]) return;
    [self willChangeValueForKey: @"gratingBackColor"];
    [Settings setGratingBackColor: col];
    [self didChangeValueForKey: @"gratingBackColor"];
}
- (CPColor) gratingBackColor {return [Settings gratingBackColor];}
- (CPColor) windowBackgroundColorAppC {
    return [[self window] backgroundColor];
}
- (void) setWindowBackgroundColorAppC: (CPColor) col {
    if (!col || [[[self window] backgroundColor] isEqual: col]) return;
    [self willChangeValueForKey: @"windowBackgroundColorAppC"];
    [[self window] setBackgroundColor: col];
    [Settings setWindowBackgroundColor: col];
    [self didChangeValueForKey: @"windowBackgroundColorAppC"];
}


/**
 Our main initialisation begins here
 */
- (id) init { //console.info("AppController>init");
    [CPView setHighDPIDrawingEnabled: YES]; //This is the default, but let's make it explicit
    gAppController = self; //so others can reference globally
    [Misc CPLogSetup];
    settingsNeededNewDefaults = [Settings needNewDefaults];
    [Settings checkDefaults]; //important to do this very early, before nib loading, otherwise the updates don't populate the settings panel

    //create UUID with optional fallback
    gCurrentUUID = window.crypto?.randomUUID?.() ??
    "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, (c) => {
        const r = window.crypto?.getRandomValues
        ? window.crypto.getRandomValues(new Uint8Array(1))[0] % 16
        : (Math.random() * 16) | 0;
        return (c === "x" ? r : (r & 0x3) | 0x8).toString(16);
    }); //The ?.() optional call short-circuits to undefined if randomUUID doesn't exist, letting ?? kick in and run the fallback inline.
    [self setCurrentUUID: gCurrentUUID]; //for the GUI

    return self;
}


#pragma mark
/** runs after "init" above */
- (void) applicationDidFinishLaunching: (CPNotification) aNotification { //console.info("AppController>…Launching");
    currentFractController = null; //used to check whether inRun
    [Misc randomizeRandomGenerator];
    [[self window] setFullPlatformWindow: YES];
    [[self window] setTitle: "FrACT10"];
    [self setVersionDateString: gTestDetails[td_vsFrACT]];
    [CPMenu setMenuBarVisible: NO];
    [self setupWindowEventListeners];

    const fractRect = CGRectMake(0, 0, kFractWidth, kFractHeight);
    fractControllerWindow = [[CPWindow alloc] initWithContentRect: fractRect styleMask: CPBorderlessBridgeWindowMask];
    [fractControllerWindow setHasShadow: NO];  [fractControllerWindow setReleasedWhenClosed: NO];
    [fractControllerWindow setContentView: [[FractView alloc] initWithFrame: fractRect]];
    
    [Settings setPatID: gPatIDdefault]; //clear ID string
    [Settings checkDefaults]; //also in settings cookie

    allPanels = [settingsPanel];
    if (currentInfoPanel) [allPanels addObject: currentInfoPanel];
    for (let p of allPanels)  [p setMovable: NO];
    [self setSettingsPaneTabViewSelectedIndex: 0]; //select the "General" tab in Settings

    rewardImageView = [[CPImageView alloc] initWithFrame: CGRectMake(100, 0, 600, 600)];
    [[[self window] contentView] addSubview: rewardImageView positioned: CPWindowBelow relativeTo: nil];

    [self setupControllers];

    [buttonExportClip setEnabled: NO];  [buttonExportPDF setEnabled: NO];
    [buttonPlot setEnabled: (gTestingPlottingAcuity1Contrast2 !== 0)];
    [[CPNotificationCenter defaultCenter] addObserver:self selector:@selector(settingsDidChange:) name:CPUserDefaultsDidChangeNotification object: nil];

    [self radioButtonsAcuityBwOrColor_action: null];

    [Settings setAutoRunIndex: kAutoRunIndexNone]; //make sure it's not accidentally on

    numberFormatter = [[CPNumberFormatter alloc] init];
    [numberFormatter setNumberStyle: CPNumberFormatterDecimalStyle];
    [numberFormatter setMinimumFractionDigits: 1];
    [contrastMaxLogCSWeberField setFormatter: numberFormatter];
    [gammaValueField setFormatter: numberFormatter];

    [Settings setupSoundPopups: [settingsPaneSoundsTrialStartPopUp, settingsPaneMiscSoundsTrialYesPopUp, settingsPaneMiscSoundsTrialNoPopUp, settingsPaneMiscSoundsRunEndPopUp]];

    //set up control dispatcher (HTML messages to FrACT10 when embedded as iframe)
    [[CPNotificationCenter defaultCenter] addObserver: self selector: @selector(notificationRunFractControllerTest:) name: "notificationRunFractControllerTest" object: nil];
    [ControlDispatcher init];

    [Misc centerWindowOrPanel: [[self window] contentView]]; //→center
    [[self window] orderFront: self]; //ensures that it will receive clicks w/o activating
    [resultStringField setVerticalAlignment: CPTopVerticalTextAlignment];
    [self setResultStringFieldTo: "– Result displayed here –"];
    [resultStringField setEnabled: NO];
    if ([Settings isAutoPreset]) {
        [presets applyPresetNamed: [Settings presetName]];
        [Settings setIsAutoPreset: YES];
    }
    [self settingsDidChange: null];
}


- (void) setupWindowEventListeners { //console.info("setupWindowEventListeners")
    const msg2 = "\r\rIf it recurs, please notify bach@uni-freiburg.de, ideally relating the message above, e.g. via a screenshot.\rI will look into it and endeavour to provide a fix ASAP.\r\rOn “Close”, the window will reload and you can retry.";
    window.addEventListener('error', function(e) {
        //console.error("Error details:", e);
        const stack = (e.error && e.error.stack) ? e.error.stack : "(no stack)";
        const details = e.message
            //+ "\rFile: " + e.filename + "Line: " + e.lineno + ", Column: " + e.colno
            + "\rStack: " + stack.substring(0, 140) + "…"; //140 chars is enough
        alert("An error occured, I'm sorry. Details:\r\r" + details + msg2);
        window.location.reload(NO);
    });
    window.addEventListener('unhandledrejection', function(e) {
        //console.error("Unhandled promise rejection:", e.reason);
        alert("An error occured, I'm sorry: Unhandled promise rejection:" + e.reason + msg2);
        window.location.reload(NO);
    });
    window.addEventListener("orientationchange", function(e) {
        if ([Settings respondsToMobileOrientation]) {
            //alert("Orientation change, now "+e.target.screen.orientation.angle+"°.\r\rOn “Close”, the window will reload to fit.");
            window.location.reload(NO);
        }
    });
    window.addEventListener("fullscreenchange", (event) => { //called _after_ the change
        //console.info("isFullScreen: ", [Misc isFullScreen]);
        if (![Misc isFullScreen]) { //so it was full before, possibly we're in a run
            if (currentFractController !== null) { //need to end run when leaving fullscreen
                [currentFractController runEnd]; //because the <esc> was consumed
            }
        }
    });
    window.addEventListener("resize", (event) => {
        if ([Misc isInRun]) return; //don't do ⇙this while "inRun"
        [self settingsDidChange: null]; //←↓this may take too long for fast resizes, never mind for now
        [Misc centerWindowOrPanel: [[self window] contentView]];
    });
}


- (void) setupControllers { //called from `applicationDidFinishLaunching`
    rewardsController = [[RewardsController alloc] initWithView: rewardImageView];
    taoController = [[TAOController alloc] init];
    exportManager = [[ExportManager alloc] init];
    presets = [[Presets alloc] initWithPopup: settingsPanePresetsPopUpButton];
}


/**
 Observe changes in the settings panel, making sure dependencies are updated
 Caution: endless loops need to be avoided
 */
- (void) settingsDidChange: (CPNotification) aNotification { //console.info("settingsDidChange");
    [self setHas4orientations: ([Settings nAlternatives] === 4)];
    [self setHas2orientations: ([Settings nAlternatives] === 2)];
    if (is2alternatives !== ([Settings nAlternatives] === 2)) {
        [self setIs2alternatives: ([Settings nAlternatives] === 2)];
    } //this complicated way avoids endless loop
    if (is4alternatives !== ([Settings nAlternatives] === 4)) {
        [self setIs4alternatives: ([Settings nAlternatives] === 4)];
    }
    if (is8plusAlternatives !== ([Settings nAlternatives] >= 8)) {
        [self setIs8plusAlternatives: ([Settings nAlternatives] >= 8)];
    }
    if ([Settings minPossibleLogMAR] > 0) { //red: not good enough for normal vision
        [self setColorOfBestPossibleAcuity: [CPColor redColor]];
    } else {
        [self setColorOfBestPossibleAcuity: [CPColor colorWithRed: 0 green: 0.4 blue: 0 alpha: 1]];
    }
    [self radioButtonsAcuityBwOrColor_action: null];
    //↓ complicated to ensure the character is updated (and well visible) in the GUI
    const decimalMarkCharIndexCurrent = [Settings decimalMarkCharIndex]; //check for change
    if (decimalMarkCharIndexCurrent !== decimalMarkCharIndexPrevious) { //startup value is always null
        decimalMarkCharIndexPrevious = decimalMarkCharIndexCurrent; //save for next time
        [Settings setDecimalMarkChar: [Settings decimalMarkChar]]; //this updates in GUI
        [decimalMarkCharField setFont: [CPFont systemFontOfSize: 20]]; //need more visibility
        [decimalMarkCharField sizeToFit]; //doesn't work ↑ in IB
    }
    let rct = CGRectMake(0, 560, 800, 84); //placeResultStringField
    if ([Settings showIdAndEyeOnMain])  rct = CGRectOffset(rct, 84 / 2, 0);
    [resultStringField setFrame: rct];

    [Settings calculateAcuityForeBackColorsFromContrast];
    [self setAcuityForeColorAppC: [Settings acuityForeColor]];
    [self setAcuityBackColorAppC: [Settings acuityBackColor]];
    [self setGratingForeColor: [Settings gratingForeColor]];
    [self setGratingBackColor: [Settings gratingBackColor]];
    [self setWindowBackgroundColorAppC: [Settings windowBackgroundColor]];

    const isNotCalibrated = ([Settings distanceInCM] === kDefaultDistanceInCM) ||
                ([Settings calBarLengthInMM] === gDefaultCalibrationBarLengthInMM);
    [calibrationWarningField setStringValue: isNotCalibrated ? "(uncalibrated)" : ""];

    [self setViewWidth: CGRectGetWidth([[self window] frame])];
    [self setViewHeight: CGRectGetHeight([[self window] frame])];
    [self setWindowDevicePixelRatio: Math.round(window.devicePixelRatio * 1000) / 1000];
}


- (void) closeAllPanels { //console.info("closeAllPanels")
    if (settingsPanel) [settingsPanel close];
    if (currentInfoPanel) [currentInfoPanel close];
}
- (void) centerAllPanels {
    if (settingsPanel) [Misc centerWindowOrPanel: settingsPanel];
    if (currentInfoPanel) [Misc centerWindowOrPanel: currentInfoPanel];
}


- (void) setResultStringFieldTo: (CPString) s {
    if (s.length > 255) return; //sanity check
    [resultStringField setStringValue: s]; [resultStringField setEnabled: YES];
    const maxWidth = kFractWidth - kGuiMarginHorizontal; //Auto-adjust font size to fit this
    let fontSize = 28; //Start with a default large size
    let font = [CPFont systemFontOfSize: fontSize];
    let size = [s sizeWithFont: font];
    while (size.width > maxWidth && fontSize > 8) {
        fontSize -= 1;  font = [CPFont systemFontOfSize: fontSize];
        size = [s sizeWithFont: font];
    }
    [resultStringField setFont: font];
}


/**
 One of the tests should run, but let's test some prerequisites first
 */
- (void) notificationRunFractControllerTest: (CPNotification) aNotification { //called from ControlDispatcher
    [self runFractControllerTest: [aNotification object]];
}
- (void) runFractControllerTest: (int) testNr { //console.info("AppController>runFractController");
    [ControlDispatcher sendChar: CPCarriageReturnCharacter]; //commit possible change in patID
    let frontWindow = [[CPApp orderedWindows] objectAtIndex:0];
    if ([frontWindow title] !== "FrACT10") [frontWindow close]; //close overlaying window if any
    if (currentFractController !== null) return; //got here by accident, already inRun?

    [buttonExportClip setEnabled: NO];  [buttonExportPDF setEnabled: NO];  [buttonPlot setEnabled: NO];
    [[SoundManager sharedManager] initAfterUserinteraction];
    gCurrentTestID = testNr;
    if (gCurrentTestID === kTestCalCheck) {
        [self runFractController2];  return;
    }
    if ([Settings isNotCalibrated]) {
        gLatestAlert = [CPAlert alertWithMessageText: "Calibration is mandatory for valid results!"
                                       defaultButton: "I just want to try…" alternateButton: "OK, go to  ‘⛭ Settings’" otherButton: "Cancel"
                           informativeTextWithFormat: "\rGoto ‘⛭ Settings’ and enter appropriate values for \r«Observer distance» and «Length of blue ruler».\r\rThis will also get rid of the present obnoxious warning dialog."];
        [gLatestAlert runModalWithDidEndBlock: function(alert, returnCode) {
            switch (returnCode) {
                case 1: //alternateButton: go to Settings
                    [self setSettingsPaneTabViewSelectedIndex: 0]; //ensure "General" tab
                    [self buttonSettings_action: nil];  break;
                case 0: //defaultButton
                    [self runFractController2];  break;
            }
            gLatestAlert = null;
        }];
    } else {
        [self runFractController2];
    }
}


/**
 The above prerequisites were met, so let's run the test specified in the global`gCurrentTestID`
 */
- (void) runFractController2 { //console.info("AppController>runFractController2");
    [self closeAllPanels];

    if ([Settings showResponseInfoAtStart] && !([kTestContrastDitherUnittest, kTestBalmGeneral, kTestBalmLight, kTestBalmLocation, kTestBalmMotion, kTestCalCheck].includes(gCurrentTestID))) {
        currentInfoPanel = [ResponseInfoPanelController panelForTestID: gCurrentTestID];
        [self centerAllPanels];
        [currentInfoPanel makeKeyAndOrderFront: self];
    } else {
        [self runFractController2_actionOK: nil];
    }
}


/**
 Info panels (above) were not needed, or OKed, so lets now REALLY run the test.
 */
- (IBAction) runFractController2_actionOK: (id) sender {
    [self closeAllPanels];
    if (currentFractController) {
        [currentFractController release];  currentFractController = null;
    }
    const className = gTestRegistry[gCurrentTestID]?.className;
    const testClass = CPClassFromString(className);
    if (testClass) {
        currentFractController = [[testClass alloc] initWithWindow: fractControllerWindow];
        currentTestResultExportString = "";
        [currentFractController runStart];
    } else {
        console.error("Unknown test class for ID:", gCurrentTestID);
    }
}
/**
 ok, so let's not run this test after all
 */
- (IBAction) runFractController2_actionCancel: (id) sender { //console.info("AppController>runFractController2_actionCancel");
    [self closeAllPanels];
}


- (void) runEnd { //console.info("AppController>runEnd");
    [resultStringField setEnabled: YES];
    [currentFractController release];  currentFractController = nil;
    if (!runAborted) {
        if ([Settings showRewardPicturesWhenDone]) {
            [rewardsController drawRandom];
        }
        [exportManager updateResult: currentTestResultExportString
                            history: currentTestResultsHistoryExportString
                          forTestID: gCurrentTestID];
        [exportManager exportToClipboardAuto];
    }
    [ControlDispatcher runDoneSuccessful: !runAborted];

    //allow 1 eventloop
    const UI_UPDATE_DELAY = 1; //1 millisecond is enough
    setTimeout(() => {[[[self window] contentView] setNeedsDisplay: YES];}, UI_UPDATE_DELAY);
    //console.info(gTestDetails);
}


/*- (void) controlTextDidChange: (CPNotification) notification {
 }*/
/**
 Called from some text fields in the Settings panel, to update dependencies
 */
- (void) controlTextDidEndEditing: (CPNotification) notification {
    [Settings calculateMinMaxPossibleAcuity];
    [Settings calculateAcuityForeBackColorsFromContrast];
}


#pragma mark
- (void) keyDown: (CPEvent) theEvent { //console.info("AppController>keyDown");
    const key = [[[theEvent charactersIgnoringModifiers] characterAtIndex: 0] uppercaseString];
    for (let testID in gTestRegistry) {
        if (gTestRegistry[testID].shortcut === key) {
            [self runFractControllerTest: parseInt(testID)];
            return;
        }
    }
    switch(key) { //many keys are dealt with via the "Key Equivalent" in IB
        case "W" : [Misc infoAllWindows]; break;
        case "Q": case "X": case "-": //Quit or eXit
            [self buttonDoExit_action: nil];  break;
        case "5":
            const sto5 = [Settings testOnFive];
            if (sto5 > 0) [self runFractControllerTest: sto5];
            break;
//        case "R":
//            [Settings setAutoRunIndex: [Settings autoRunIndex] === kAutoRunIndexNone ? kAutoRunIndexMid : kAutoRunIndexNone];
//            break;
        case "U":
            [Misc allUnittests];
            break;
        case "Ø":
            throw new Error("Runtime error on purpose, you pressed ”Ø“.");
            break;
        default:
            [super keyDown: theEvent];  break;
    }
}
- (BOOL) alertShowHelp: (id) sender { //DOESN'T WORK
    console.info("alertShowHelp");
    return YES;
}


- (void) balmSwitch {
    gLatestAlert = [MDBAlert alertWithMessageText: "BaLM@FrACT₁₀" defaultButton: "Cancel" alternateButton: "❓Help" otherButton: "Motion (‘3’)" informativeTextWithFormat: "“Basic Assessment of Light, Location & Motion”\rfor ultra low vision.\r\r\r↓ Which BaLM test?"];
    [gLatestAlert addButtonWithTitle: "Location (‘2’)"]; //returnCode === 3
    [gLatestAlert addButtonWithTitle: "Light (‘1’)"]; //returnCode === 2
    [gLatestAlert setDelegate: self];
    //[alert setShowsHelp: YES]; //doesn't work
    [[gLatestAlert buttons][0] setKeyEquivalent: "1"]; //yes, 1/2 inverted…
    [[gLatestAlert buttons][1] setKeyEquivalent: "2"];
    [[gLatestAlert buttons][2] setKeyEquivalent: "3"];
    [[gLatestAlert buttons][3] setKeyEquivalent: "h"]; //help
    [[gLatestAlert buttons][4] setKeyEquivalent: CPEscapeFunctionKey]; //esc
    [gLatestAlert runModalWithDidEndBlock: function(alert, returnCode) {
        switch (returnCode) {
            case 4: //console.info(returnCode); //Light
                [self runFractControllerTest: kTestBalmLight];
                break;
            case 3: //console.info(returnCode); //Location
                [self runFractControllerTest: kTestBalmLocation];
                break;
            case 2: //console.info(returnCode); //Motion
                [self runFractControllerTest: kTestBalmMotion];
                break;
            case 1: //console.info(returnCode); //help
                const url = "https://michaelbach.de/sci/stim/balm/index.html";
                if ([Misc existsUrl: url])  window.open(url, "_blank");
                break;
            default: //console.info(returnCode); //0=cancel
        }
        gLatestAlert = null;
    }];
}

- (IBAction) buttonFullScreen_action: (id) sender { //console.info("AppController>buttonFullScreen");
    [Misc fullScreenOn: ![Misc isFullScreen]]; //toggle
}


/**
 All test buttons land here, discriminated by their tag values (→Globals for `TestIDType`)
 */
- (IBAction) buttonDoTest_action: (id) sender { //console.info("buttonDoTest_action ", [sender tag])
    if ([sender tag] === kTestBalmGeneral) {
        [self balmSwitch];  return;
    }
    [self runFractControllerTest: [sender tag]];
}


- (IBAction) buttonPhoneResponseBox_action: (id) sender {
    if (!navigator.onLine) { //skip if browser thinks we're offline
        const s = "We're not online, but that's required for the" + CPCarriageReturnCharacter + "Phone Response Box";
        gLatestAlert = [CPAlert alertWithMessageText: "WARNING" defaultButton: "OK" alternateButton: nil otherButton: nil informativeTextWithFormat: s];
        [gLatestAlert runModalWithDidEndBlock: function(alert, returnCode) {
            gLatestAlert = null;
        }];
        return;
    }
    [ResponseBoxController init];
    let isLocalTesting = window.location.protocol === "file:"; //are we testing locally?
    isLocalTesting = NO;
    let url = isLocalTesting ? "http://localhost:4000" : "https://michaelbach.de";
    url += "/fract/respond.html";
    const queryParams = {
        session: currentUUID,
        isCalibrated: ![Settings isNotCalibrated],
        distanceInCM: [Settings distanceInCM],
        //calBarLengthInMM: [Settings calBarLengthInMM]
    };
    const query = new URLSearchParams(queryParams);
    const queryString = query.toString();
    url += "?" + queryString;
    if (isLocalTesting) console.info(url);
    const panel = [[QRPanel alloc] initWithQRString: url];
    [panel makeKeyAndOrderFront: self];
}


/**
 Deal with the Settings panel
 */
- (IBAction) buttonSettings_action: (id) sender { //console.info("AppController>buttonSettings");
    [[SoundManager sharedManager] initAfterUserinteraction];
    [Settings checkDefaults];  [settingsPanel makeKeyAndOrderFront: self];
    [Misc centerWindowOrPanel: settingsPanel];
    if (settingsNeededNewDefaults) {
        settingsNeededNewDefaults = NO;
        gLatestAlert = [CPAlert alertWithMessageText: "WARNING"
                                      defaultButton: "OK" alternateButton: nil otherButton: nil
                          informativeTextWithFormat: "\r\rAll settings were (re)set to their default values.\r\r"];
        [gLatestAlert runModalWithDidEndBlock: function(alert, returnCode) {
            gLatestAlert = null;
        }];
    }
}

- (IBAction) buttonSettingsClose_action: (id) sender {
    [Settings checkDefaults];  [settingsPanel close];
}

- (IBAction) buttonSettingsTestSound_action: (id) sender { //console.info("buttonSettingsTestSound_action", [sender tag]);
    [[SoundManager sharedManager] updateSoundFiles];
    [[SoundManager sharedManager] playSound: [sender tag] delayed: 0.1];
}

- (IBAction) buttonSettingsContrastAcuityMaxMin_action: (id) sender {
    switch ([sender tag]) {
        case 1: [Settings setContrastAcuityWeber: 100];  break;
        case 2: [Settings setContrastAcuityWeber: -10000];  break;
    }
}

- (IBAction) popupPreset_action: (id) sender { //console.info("popupPreset_action: ", sender)
    [presets apply: sender];
}

- (IBAction) buttonSettingsExportImport_action: (id) sender {
    switch ([sender tag]) {
        case 1: [exportManager exportAllSettings];  break;
        case 2: [exportManager importAllSettings];  break;
    }
}


#pragma mark
/**
 And more buttons…
 */

- (IBAction) buttonExportClip_action: (id) sender {
    [exportManager exportToClipboardManually];
}


- (IBAction) buttonExportPDF_action: (id) sender {
    [exportManager exportToPDF];
}


- (IBAction) buttonDoExit_action: (id) sender { //console.info("AppController>buttonExit_action");
    [Misc fullScreenOn: NO];
    [Settings setPatID: gPatIDdefault]; //clear ID string
    [[self window] close];  [CPApp terminate: nil];  window.close();
}


- (IBAction) radioButtonsAcuityBwOrColor_action: (id) sender {
    if (sender !== null)
        [Settings setIsAcuityColor: [sender tag] === 1];
    else { //this is to preset the radio buttons
        [radioButtonAcuityBW setState: ([Settings isAcuityColor] ? CPOffState : CPOnState)];
        [radioButtonAcuityColor setState: ([Settings isAcuityColor] ? CPOnState : CPOffState)];
    }
}


- (IBAction) buttonGamma_action: (id) sender {
    [Settings setGammaValue: [Settings gammaValue] + ([sender tag] === 1 ? 0.1 : -0.1)];
    [gammaView setNeedsDisplay: YES];
}


/**
 Perform a "health check" verifying that all outlets are connected and the global state is consistent. Useful for finding issues after refactorings or Xib changes.
 Then perform functional unit tests for AppController state and logic.
 @return YES if all checks pass
 */
- (BOOL) unittestAppC {
    let success = YES, report = CPCarriageReturnCharacter + "AppController▸unittestAppC:" + CPCarriageReturnCharacter;
    if (gAppController !== self) { //Check global controller
        report += "  ERROR: gAppController is not self!" + CPCarriageReturnCharacter;  success = NO;
    }

    //Check critical outlets
    const criticalOutlets = [
        {name: "fractControllerWindow", val: fractControllerWindow},
        {name: "settingsPanel", val: settingsPanel},
        {name: "buttonAcuityTAO", val: buttonAcuityTAO},
        {name: "gammaView", val: gammaView},
        {name: "resultStringField", val: resultStringField}
    ];
    for (let outlet of criticalOutlets) {
        if (!outlet.val) {
            report += "  ERROR: Outlet '" + outlet.name + "' is nil!" + CPCarriageReturnCharacter;  success = NO;
        }
    }
    if (![[self window] isKeyWindow] && !currentFractController) { //Check window state
        report += "  WARNING: Main window is not Key, but no test is running." + CPCarriageReturnCharacter;
    }
    if (success) {
        report += "  All critical outlets and global states are OK." + CPCarriageReturnCharacter;
    }

    //Test UUID Generation
    report += "AppController▸unittestAppC_Functional:" + CPCarriageReturnCharacter;
    if (!currentUUID || [currentUUID length] < 10) {
        report += "  ERROR: currentUUID is invalid or empty!" + CPCarriageReturnCharacter; success = NO;
    }

    //Test Color Synchronization
    const originalIsAcuityColor = [Settings isAcuityColor];
    [Settings setIsAcuityColor: YES];
    const originalFore = [self acuityForeColorAppC];
    const testColor = [CPColor redColor];
    [self setAcuityForeColorAppC: testColor];
    if (![[self acuityForeColorAppC] isEqual: testColor] || ![gColorFore isEqual: testColor]) {
        report += "  ERROR: acuityForeColorAppC synchronization failed!" + CPCarriageReturnCharacter; success = NO;
    }
    [self setAcuityForeColorAppC: originalFore]; // Restore
    [Settings setIsAcuityColor: originalIsAcuityColor]; // Restore mode

    //Test Calibration Logic. We can't easily mock Settings, but we can check if isNotCalibrated behaves as expected given current settings.
    const isCalibrated = ![Settings isNotCalibrated];
    const distance = [Settings distanceInCM], barLength = [Settings calBarLengthInMM];
    const expectedCalibrated = (distance !== kDefaultDistanceInCM)
        && (barLength !== gDefaultCalibrationBarLengthInMM);
    if (isCalibrated !== expectedCalibrated) {
         report += "  ERROR: Calibration status mismatch! (Dist: " + distance + ", Bar: " + barLength + ")" + CPCarriageReturnCharacter; success = NO;
    }

    if (success) {
        report += "  Functional tests passed." + CPCarriageReturnCharacter;
    }
    console.info(report);
    return success;
}


@end
