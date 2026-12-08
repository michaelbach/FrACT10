/*
This file is part of FrACT10, a vision test battery.
© 2021 Michael Bach, bach@uni-freiburg.de, <https://michaelbach.de>

FractView.j
 
*/

@import <AppKit/CPView.j>


/**
 Custom contentView for fractControllerWindow; delegates drawing to the window's delegate (the active FractController).
 Created by Bach on 18.07.2017, major revision 2026-12-08.
 */

@implementation FractView : CPView {
}


/**
 This is called by AppController. Does currently nothing, prepare for physical pixels
 */
- (id) initWithFrame: (CGRect) frame { //console.info("FractView>initWithFrame");
    self = [super initWithFrame: frame];
    return self;
}


- (void) drawRect: (CGRect) dirtyRect { //console.info("FractView>drawRect");
    [[[self window] delegate] drawStimulusInRect: dirtyRect forView: self];
}


@end
