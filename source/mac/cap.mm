// Pictures of this program's own windows
#import <Cocoa/Cocoa.h>
void capAll(const char* name);
void capAll(const char* name){ @autoreleasepool { int i=0; for(NSWindow* w in [NSApp windows]){ if(![w isVisible]) continue; CGImageRef c=CGWindowListCreateImage(CGRectNull,kCGWindowListOptionIncludingWindow,(CGWindowID)[w windowNumber],kCGWindowImageBoundsIgnoreFraming); if(!c) continue; NSBitmapImageRep* r=[[NSBitmapImageRep alloc] initWithCGImage:c]; [[r representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[NSString stringWithFormat:@"%s-%d.png",name,i++] atomically:YES]; [r release]; CGImageRelease(c); } } }
