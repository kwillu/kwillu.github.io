// Tries the Mac parts of the sampler: files dropped from Finder, and the three file panels
#import <Cocoa/Cocoa.h>
#include "Engine.hpp"
#include "Factory.hpp"
#include "Files.hpp"
using namespace smp;
@interface FakeDrag : NSObject { NSPasteboard* pb; } - (id)initWith:(NSPasteboard*)p; - (NSPasteboard*)draggingPasteboard; @end
@implementation FakeDrag - (id)initWith:(NSPasteboard*)p { self=[super init]; pb=[p retain]; return self; } - (NSPasteboard*)draggingPasteboard { return pb; } @end
static void spin(double s){ NSDate* e=[NSDate dateWithTimeIntervalSinceNow:s]; while([e timeIntervalSinceNow]>0) if(NSEvent* v=[NSApp nextEventMatchingMask:NSEventMaskAny untilDate:[NSDate dateWithTimeIntervalSinceNow:.02] inMode:NSDefaultRunLoopMode dequeue:YES]) [NSApp sendEvent:v]; }
static int bad=0; static void chk(bool o,const char* n){ printf("%s %s\n",o?"OK  ":"FAIL",n); fflush(stdout); bad+=!o; }
int main(){ @autoreleasepool { [NSApplication sharedApplication]; [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular]; [NSApp finishLaunching];
  NSWindow* w=[[NSWindow alloc] initWithContentRect:NSMakeRect(100,200,900,600) styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO]; [w makeKeyAndOrderFront:nil]; [NSApp activateIgnoringOtherApps:YES]; NSView* v=[w contentView]; spin(.5);
  auto b=std::make_shared<Box>(); chk(dropOn((uintptr_t)v,b),"drop attached"); NSPasteboard* pb=[NSPasteboard pasteboardWithUniqueName]; [pb clearContents]; [pb writeObjects:@[[NSURL fileURLWithPath:@"/tmp/B\u00e5t 1.wav"],[NSURL fileURLWithPath:@"/tmp/two.wav"]]]; id d=[[FakeDrag alloc] initWith:pb];
  chk([(id)v draggingEntered:d]==NSDragOperationCopy,"files accepted"); chk([(id)v performDragOperation:d],"files dropped"); [(id)v concludeDragOperation:d]; chk(b->gotOpen&&b->open.size()==2&&b->open[1]=="/tmp/two.wav","paths arrive");
  dropOff((uintptr_t)v); chk([(id)v draggingEntered:d]==NSDragOperationNone,"detached"); chk(dropOn((uintptr_t)v,b),"attached again"); dropOff((uintptr_t)v);
  for(int i=0;i<3;i++){ b->gotOpen=b->gotSave=false; if(i==0) pickWavs(b,0,(uintptr_t)v); else if(i==1) pickFolder(b,(uintptr_t)v); else pickSave(b,"My \xC3\x85se 2",(uintptr_t)v); spin(3); NSWindow* s=[w attachedSheet]; chk(s!=nil,i==0?"open panel":i==1?"folder panel":"save panel"); if(i==2&&s) chk([[(NSSavePanel*)s nameFieldStringValue] hasPrefix:@"My "],"suggested name"); std::string c="screencapture -x shot-panel"+std::to_string(i)+".png"; system(c.c_str()); if(s) [w endSheet:s returnCode:NSModalResponseCancel]; spin(1); chk(i==2?(bool)b->gotSave:(bool)b->gotOpen,"answer after cancel"); chk(!b->busy,"ready again"); }
  printf("DONE %d failed\n",bad); } return bad; }
