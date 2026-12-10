/*
This file is part of FrACT10, a vision test battery.
© 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>

Misc.j

*/


@import "Settings.j"


/**
 A collection of "miscellaneous" functions.
 All are class variables for easy global access.
 */
@implementation Misc: CPObject {
}


/**
 Turn on CPLog and set to common use settings
 */
+ (void) CPLogSetup {
    CPLogRegister(CPLogConsole); //CPLogPopup / CPLogDefault
}


/**
 Delay for seconds
 */
function _pause(ms) { //console.info("Misc>_pause");
    return new Promise(resolve => setTimeout(resolve, ms));
}
+ (async void) asyncDelaySeconds: (float) secs { //console.info("Misc>delaySeconds");
    await _pause(secs * 1000);
}


/**
 Randomize the pseudorandom sequence based on current time
 Technically redundant in a modern web context, but does not hurt.
 */
+ (void) randomizeRandomGenerator {
    const SEED_CYCLES_MAX = 333;
    const seedCycles = Math.round([[CPDate date] timeIntervalSince1970]) % SEED_CYCLES_MAX;
    for (let i = 0; i < seedCycles; i++) Math.random();
}


/**
 Return random integer from 0 to i-1 */
+ (int) iRandom: (int) i {
    return Math.floor(Math.random() * i);
}


/**
 Limit the input value to lie between 0 and 1
 */
+ (float) limit01: (float) theValue {
    return [self limit: theValue lo: 0 hi: 1];
}
/**
 Limit the input value to lie between 2 values
 */
+ (float) limit: (float) theValue lo: (float) lo hi: (float) hi { //limit the input value to lie between lo and hi
    if (theValue < lo) return lo;
    if (theValue > hi) return hi;
    return theValue;
}


+ (BOOL) isOdd: (int) i {
    return (i & 1);
}


/**
 Handle fullscreen. That was quite difficult to figure out :) (at that time…).
 */
//https://hacks.mozilla.org/2012/01/using-the-fullscreen-api-in-web-browsers/
+ (BOOL) isFullScreenSupported {
    return (
            document.fullscreenEnabled || document.webkitFullscreenEnabled ||
            document.mozFullScreenEnabled || document.msFullscreenEnabled
            );
}
+ (BOOL) isFullScreen {
    if (![self isFullScreenSupported]) return NO;
    return !!(document.fullscreenElement || document.webkitFullscreenElement ||
              document.mozFullScreenElement || document.msFullscreenElement);
}
+ (void) fullScreenOn: (BOOL) onOff {
    if (![self isFullScreenSupported]) return;
    if ([self isFullScreen] === onOff) return;
    const element = document.documentElement;
    if (onOff) {
        if (element.requestFullscreen)
            element.requestFullscreen();
        else if(element.mozRequestFullScreen)
            element.mozRequestFullScreen();
        else if(element.webkitRequestFullscreen)
            element.webkitRequestFullscreen();
        else if(element.msRequestFullscreen)
            element.msRequestFullscreen();
    } else {
        if (document.exitFullscreen)
            document.exitFullscreen();
        else if(document.mozCancelFullScreen)
            document.mozCancelFullScreen();
        else if(document.webkitExitFullscreen)
            document.webkitExitFullscreen();
        else if(document.msExitFullscreen)
            document.msExitFullscreen();
    }
}


+ (void) centerWindowOrPanel: (CPWindow) p {
    [p setFrameOrigin: CGPointMake((window.innerWidth - 800) / 2, (window.innerHeight - 628) / 2)]; //the header adds 28 pixel, so more than 600
}


+ (void) udpateGUI {
    [[[gAppController window] contentView] display];
    setTimeout(function() {
        [[[gAppController window] contentView] display];
    }, 1);
}


+ (void) copyString2ClipboardWithDialog: (CPString) s { //console.info("Misc>copyString2ClipboardWithDialog");
    gLatestAlert = [CPAlert alertWithMessageText: "Done."
                                  defaultButton: "Yes, put result → clipboard  (ߵyߴ)" alternateButton: "Cancel  (ߵcߴ)" otherButton: nil
                      informativeTextWithFormat: "\rShall we place the result details into the clipboard?\r\r(So you can paste them into a spreadsheet.)\r"];
    [[gLatestAlert buttons][0] setKeyEquivalent: "c"]; //the "Cancel" button selected by "c"
    [[gLatestAlert buttons][1] setKeyEquivalent: "y"]; //the "Yes" button selected by "n"
    [gLatestAlert setAlertStyle: CPInformationalAlertStyle];
    [[gLatestAlert window] setFrameOrigin: CGPointMake(200, 200)];
    [gLatestAlert runModalWithDidEndBlock: function(alert, returnCode) {
        switch (returnCode) {
            case 1: /*console.info("ok, dann nicht");*/  break;
            case 0:
                [self copyString2Clipboard: s];
                [gAppController.buttonExport setEnabled: NO];
                break;
        }
        gLatestAlert = null;
    }];
}


+ (void) export2PDF: (CPString) sTestResult withHistory: (CPString) sHistory {
    const doc = new window.jspdf.jsPDF(); //https://artskydj.github.io/jsPDF/docs/jsPDF.html
    doc.setProperties({
     title: 'FrACT10 RESULT RECORD',
     author: 'bach@uni-freiburg.de',
     keywords: 'visual acuity',
     creator: "FrACT10_" + gVersionStringOfFract + "·" + gVersionDateOfFrACT
    });

    doc.setTextColor(0);  doc.setFontSize(8);  doc.setFont("Courier", "bold");
    doc.text("FrACT10 RESULT RECORD" + CPCarriageReturnCharacter, 15, 10); //https://artskydj.github.io/jsPDF/docs/jsPDF.html#text

    // main output
    const items = sTestResult.trim().split(CPTabCharacter);
    let tableData = []; //https://github.com/simonbengtsson/jsPDF-AutoTable
    for (let i = 0; i < items.length; i += 2) { //every second item: new row
        tableData.push([items[i], items[i + 1]]);
    }
    const styles = {fontSize: 8, cellWidth: 30, font: "Courier", textColor: 0, cellPadding: {top: 1, right: 1, bottom: 1, left: 1}};
    doc.autoTable({body: tableData, theme: 'grid', styles: styles, headStyles: {textColor: 0}, bodyStyles: {textColor: 0}});
    
    // trial-by-trial output
    tableData = sHistory.trim()
      .split(CPCarriageReturnCharacter) //split rows by newline
      .map(row => row.split(CPTabCharacter)); //split columns by tab
    doc.autoTable({body: tableData, theme: 'grid', styles: styles, headStyles: {textColor: 0}, bodyStyles: {textColor: 0}});
    const filename = "FrACT_"+ gTestDetails[td_dateOfRunStart] + "_" + [Misc date2HHdashMM: gTestDetails[td_dateTimeOfRunStart]] + ".pdf";
    doc.save(filename); //https://github.com/eligrey/FileSaver.js
}


/**
 Utility to copy a string to the clipboard which surprisingly now works in all modern browsers
 */
+ (void) copyString2Clipboard: (CPString) s { //console.info("Misc>copyString2Clipboard: ", s);
    navigator.clipboard.writeText(s)
        .then(() => {
            //console.info("Successfully copied to clipboard.");
        })
        .catch((e) => {
            console.warn("Error copying result to clipboard: ", e);
            //todo: the below could be a nice dialog which does the export
            alert("Automatic clipboard export not allowed, please press export button.");
        });
}


/**
 ISO date/time formatters
 */
+ (CPString) date2YYYY_MM_DD: (CPDate) theDate {
    return [CPString stringWithFormat:@"%04d-%02d-%02d", theDate.getFullYear(), theDate.getMonth() + 1, theDate.getDate()];
}


+ (CPString) date2HH_MM_SS: (CPDate) theDate {
    return [CPString stringWithFormat:@"%02d:%02d:%02d", theDate.getHours(), theDate.getMinutes(), theDate.getSeconds()];
}


+ (CPString) date2HH_MM: (CPDate) theDate {
    return [CPString stringWithFormat:@"%02d:%02d", theDate.getHours(), theDate.getMinutes()];
}


+ (CPString) date2HH__MM: (CPDate) theDate { //can't use colon in Mac filenames, so "_"
    return [CPString stringWithFormat:@"%02d_%02d", theDate.getHours(), theDate.getMinutes()];
}
+ (CPString) date2HHdashMM: (CPDate) theDate { //can't use colon in Mac filenames, so "-" (dash)
    return [CPString stringWithFormat:@"%02d-%02d", theDate.getHours(), theDate.getMinutes()];
}


/**
 string / number converters
 */
+ (CPString) stringFromInteger: (int) num { //console.info("Misc>stringFromInteger");
    return [CPString stringWithFormat: @"%d", num];
}

+ (CPString) stringFromNumber: (float) num decimals: (int) decs {
    return [self stringFromNumber: num decimals: decs localised: NO];
}
+ (CPString) stringFromNumber: (float) num decimals: (int) decs localised: (BOOL) locd { //console.info("Misc>stringFromNumber");
    if (decs < 1)  return [self stringFromInteger: Math.round(num)];
    const fmt = @"%6." + [CPString stringWithFormat:@"%d", decs] + "f";
    let str = [CPString stringWithFormat: fmt, num];
    while ([str hasPrefix:@" "] && [str length] > 1) {
        str = [str substringFromIndex:1];
    }
    while ([str hasSuffix:@"00"]) {
        str = [str substringToIndex:str.length-(str.length>0)];
    }
    if ([str hasSuffix:@"."]) str = str + "0";
    if (locd && ([Settings decimalMarkChar] !== ".")) {
        str = [str stringByReplacingOccurrencesOfString:@"." withString:@","];
    }
    //console.info("Misc>stringFromNumber ", fmt, ", ", [Settings decimalMarkChar], " ,", str);
    return str;
}


+ (CPString) hpoCodeFromLogMAR: (float) logMAR {
    // https://hpo.jax.org/browse/term/HP:0030534
    if (logMAR < 0.05) return "";
    if (logMAR >= 1.35) { //HPO does not have codes for  1.4–1.9  LogMAR
        if (logMAR <= 2.5) return "HP:0030567"; // so map here
        return "HP:0030568";
    }
    const logMAR10 = Math.round(logMAR * 10);
    switch (logMAR10) {
        case 1: return "HP:0030554";
        case 2: return "HP:0030555";
        case 3: return "HP:0030556";
        case 4: return "HP:0030557";
        case 5: return "HP:0030558";
        case 6: return "HP:0030560";
        case 7: return "HP:0030559";
        case 8: return "HP:0030561";
        case 9: return "HP:0030562";
        case 10: return "HP:0030563";
        case 11: return "HP:0030564";
        case 12: return "HP:0030565";
        case 13: return "HP:0030566";
        default: console.error("bad code point in `hpoCodeFromLogMAR`", logMAR10);
    }
    // not mapped:
    // HP:0030551 – Visual acuity light perception with projection
    // HP:0030552 – Visual acuity light perception without projection
    // HP:0030553 – Visual acuity no light perception
}


+ (CPString) replaceEvery2ndTabWithNewlineInString: (CPString) input {
    const parts = input.split(tab);
    let result = '';
    for (let i = 0; i < parts.length; i++) {
        result += parts[i];
        if (i < parts.length - 1) {
            result += (i % 2 === 0) ? CPTabCharacter : CPCarriageReturnCharacter;
        }
    }
    return result;
}


function CGContextShowTextAtPointCentered(aContext, x, y, aString) {
    let textWidth = aString.length * 12;
    try {
        const tInfo = cgc.measureText(aString);
        textWidth = tInfo.width;
        //textHeight=tInfo.emHeightAscent + tInfo.emHeightDescent;
    } catch(e) {}
    x = x - (textWidth / 2.0);
    CGContextShowTextAtPoint(aContext, x, y, aString);
};


/**
 Given an epsilon, we test for "equality" of 2 floating point numbers
 */
+ (BOOL) areNearlyEqual: (float)a and: (float) b {
    const epsilon = 1e-8; //problems begin at 1e-16
    const diff = Math.abs(a - b); //↓special case zero
    const magnitude = Math.max(epsilon, Math.abs(a) + Math.abs(b));
    return (diff / magnitude) < epsilon;
}


/**
 Helper function: Find out if a URL exists
 */
+ (BOOL) existsUrl: (CPString) url { //console.info("Misc>existsUrl");
    let success = NO;
    try {
        let request;
        if(window.XMLHttpRequest)
            request = new XMLHttpRequest();
        else
            request = new ActiveXObject("Microsoft.XMLHTTP");
        request.open('GET', url, NO);
        request.send(); //there will be a 'pause' here until the response to come.
        //the object request will be modified
        success = (request.status !== 404)
    }
    catch (e){
        console.log(e);
    }
    if (!success) {
        alert("The page you are trying to reach is not available (in this context).");
    }
    return success;
}


/**
 Helper function: Create a PDF from received text and save it, ".pdf" appended to "inFile"
 */
/*+ (void) saveAsPDF: (CPString) theText inFile: (CPString) filename {
    const doc = new window.jspdf.jsPDF();
    doc.setFontSize(8);
    doc.setFont("courier", "normal");
    doc.text(theText, 4, 10); //https://artskydj.github.io/jsPDF/docs/jsPDF.html#text
    const blob = doc.output("blob");
    [Misc trySaveFile: blob filename: filename + ".pdf"];
}*/


/**
 Helper function: Save "blob" into file
 With fallback to download if File System Access API does not exist
 */
/*+ (async void) trySaveFile: (id) blob filename: (CPString) filename {
    if ('showSaveFilePicker' in window) {
        const handle = await window.showSaveFilePicker({
            excludeAcceptAllOption: true,
            suggestedName: filename,
            types: [{description: 'PDF File', accept: {'application/pdf': ['.pdf']},}]
        });
        const writable = await handle.createWritable();
        await writable.write(blob);  await writable.close();
    } else {
       alert("The results will be saved in a file named »" + filename + "« in your downloads folder if you allow it in the next dialog.");
        const url = URL.createObjectURL(blob);
        const a = document.createElement("a");
        a.href = url;  a.download = filename;  a.click();
        URL.revokeObjectURL(url);
    }
}*/


+ (BOOL) isAcuityGratingMisc { //replication of Helper in FractController
    return (gCurrentTestID === kTestContrastG) && ([Settings what2sweepIndex] === 1);
}
+ (BOOL) isContrastGMisc { //replication of Helper in FractController
    return [kTestContrastG].includes(gCurrentTestID) && (![self isAcuityGratingMisc]);
}
+ (CPString) testNameGivenTestID: (TestIDType) theTestID {
    //this special treatment of gratings is historical and not satisfactory
    if (theTestID === kTestContrastG) {
        if ([self isContrastGMisc]) return "Contrast_Grating";
        return "Acuity_Grating";
    }
    const entry = gTestRegistry[theTestID];
    if (entry && entry.name4xport) return entry.name4xport;
    return "TEST NUMBER " + [self stringFromInteger: theTestID] + " NOT ASSIGNED";
}


+ (BOOL) isInRun {
    if (gAppController.currentFractController === null) return NO;
    return gAppController.currentFractController.alternativesGenerator !== null;
}


+ (void) infoAllWindows {
    for (let w of [CPApp windows]) {
        console.info([w title], ", key: ", [w isKeyWindow ]);
    }
}


/**
 Unit tests to the degree possible
 */
+ (BOOL) unittest {
    let isSuccess = YES;
    console.log("\nMisc▸Testing rounding of floating point numbers");
    for (let val0 of [0.8049, 0.80499, 0.8050, 0.80501, 0.8051]) {
        let val1 = [self stringFromNumber: val0 decimals: 1 localised: NO];
        let val2 = [self stringFromNumber: val0 decimals: 2 localised: NO];
        let val3 = [self stringFromNumber: val0 decimals: 3 localised: NO];
        console.log(val0, val1, val2, val3);
    }
    isSuccess &&= [self stringFromNumber: 0.8049 decimals: 2 localised: NO] === "0.80";
    isSuccess &&= [self stringFromNumber: 0.8051 decimals: 2 localised: NO] === "0.81";

    console.log("\nMisc▸Testing HPO code");
    isSuccess &&= [self hpoCodeFromLogMAR: 0] == "";
    isSuccess &&= [self hpoCodeFromLogMAR: 0.1] == "HP:0030554";
    isSuccess &&= [self hpoCodeFromLogMAR: 2.6] == "HP:0030568";
    isSuccess &&= [self hpoCodeFromLogMAR: 3.0] == "HP:0030568";

    return isSuccess;
}


+ (BOOL) allUnittests {
    const runOne = (target, selector, label) => {
        const success = [target performSelector: selector];
        successAll &&= success;
        s += label + (success ? "√" : "Ø") + ", ";
        [gAppController setResultStringFieldTo: s];
    };
    
    let s = "UnitTests: ", successAll = YES;
    runOne(Misc, @selector(unittest), "Mc");
    runOne(MiscSpace, @selector(unittest), "McS");
    runOne(MiscLight, @selector(unittest), "McL");
    runOne(MDBDispersionEstimation, @selector(unittestProbCorrectGivenLogMAR), "DispE");
    runOne(Settings, @selector(unittest), "Sett");
    runOne([gAppController presets], @selector(unittest), "Prs");
    runOne(gAppController, @selector(unittestAppC), "AppC");
    runOne(Optotypes, @selector(unittest), "Opto");
    runOne(AlternativesGenerator, @selector(unittest), "AltG");
    runOne(TrialHistoryManager, @selector(unittest), "THC");
    runOne(Thresholder, @selector(unittest), "Thrh");
    runOne(ExportManager, @selector(unittest), "ExM");

    [gAppController setResultStringFieldTo: [s substringToIndex: [s length] - 2]]; //remove last ", "
    return successAll;
}


/* /////////////////////////////////////OLD, not in use (yet) */

/*

+ (CPString) capitalizeFirstLetter: (CPString) s {
 if (s.length < 1)  return @"";
 else if (s.length === 1)  return [s capitalizedString];
 const firstChar = [[s substringToIndex: 1] uppercaseString];
 const otherChars = [s substringWithRange: CPMakeRange(1, s.length - 1)];
 return firstChar + otherChars;
}

 
 //formats a number to given precision
+ (CPString) rStrFromNumber: num precision: (int) precision {
    if (isNaN(precision)) {
        let precision=0;
    }
    if (precision <= 0)	 {	//no decimal points
        return String(Math.round(num));
    }
    //return String(Math.floor(num) + "." + Math.floor(num * Math.pow(10, precision)).toString().substr(-precision)); //this is from Macromedia, but wrong all the same… 15.12.2003
    let temp = Math.pow(10, precision);
    temp = Math.round(num * temp) / temp;
    return String(temp);
}


//formats a number to a “sensible” precision
static public  function rStr(theValue:Number):String {
    let precision:int=1,theValueAbs:Number=Math.abs(theValue);
    if (theValueAbs < 0.0001) { //this could be easier using log10…
        precision=7;
    } else {
        if (theValueAbs < 0.001) {
            precision=6;
        } else {
            if (theValueAbs < 0.01) {
                precision=5;
            } else {
                if (theValueAbs < 0.1) {
                    precision=4;
                } else {
                    if (theValueAbs < 1.0) {
                        precision=3;
                    } else {
                        if (theValueAbs < 10.0) {
                            precision=2;
                        }
                    }
                }
            }
        }
    }
    return rStrN(theValue, precision);
}
*/


@end
