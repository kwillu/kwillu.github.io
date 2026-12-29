// Pictures of this program's own windows. OpenGL views are read straight from their frame buffer.
#define GL_SILENCE_DEPRECATION 1
#import <Cocoa/Cocoa.h>
#import <OpenGL/gl.h>
#include <vector>
#include <cstdio>
#include <objc/runtime.h>
void capAll(const char* name);
static void save(NSBitmapImageRep* r,NSString* f){ [[r representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:f atomically:YES]; }
static void walk(NSView* v,int d,const char* name,int& n){ NSRect f=[v frame]; fprintf(stderr,"%*sview %s %.0fx%.0f hidden %d layer %d\n",d*2,"",object_getClassName(v),f.size.width,f.size.height,(int)[v isHidden],(int)[v wantsLayer]);
  if([v isKindOfClass:[NSOpenGLView class]]){ NSOpenGLContext* c=[(NSOpenGLView*)v openGLContext]; [v display]; [c makeCurrentContext]; const int W=(int)[v convertRectToBacking:[v bounds]].size.width,H=(int)[v convertRectToBacking:[v bounds]].size.height; const char* R=(const char*)glGetString(GL_RENDERER); const char* V=(const char*)glGetString(GL_VERSION); fprintf(stderr,"   GL %p renderer %s version %s error %d\n",(void*)c,R?R:"none",V?V:"none",(int)glGetError());
    if(c&&W>0&&H>0) for(GLenum b:{GL_FRONT,GL_BACK}){ std::vector<unsigned char> p((size_t)W*H*4); glPixelStorei(GL_PACK_ALIGNMENT,1); glReadBuffer(b); glReadPixels(0,0,W,H,GL_RGBA,GL_UNSIGNED_BYTE,p.data()); long s=0; for(size_t i=0;i<p.size();i+=4) s+=p[i]+p[i+1]+p[i+2]; fprintf(stderr,"   %s mean %.2f error %d\n",b==GL_FRONT?"front":"back",s/(3.*W*H),(int)glGetError());
      NSBitmapImageRep* r=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:W pixelsHigh:H bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:W*4 bitsPerPixel:32]; for(int y=0;y<H;y++) for(int x=0;x<W;x++){ unsigned char* o=[r bitmapData]+(y*W+x)*4; const unsigned char* q=&p[((size_t)(H-1-y)*W+x)*4]; o[0]=q[0]; o[1]=q[1]; o[2]=q[2]; o[3]=255; } save(r,[NSString stringWithFormat:@"%s-gl%d.png",name,n++]); [r release]; } }
  for(NSView* s in [v subviews]) walk(s,d+1,name,n); }
void capAll(const char* name){ @autoreleasepool { int i=0,g=0; for(NSWindow* w in [NSApp windows]){ if(![w isVisible]) continue; walk([w contentView],0,name,g); CGImageRef c=CGWindowListCreateImage(CGRectNull,kCGWindowListOptionIncludingWindow,(CGWindowID)[w windowNumber],kCGWindowImageBoundsIgnoreFraming); if(!c) continue; NSBitmapImageRep* r=[[NSBitmapImageRep alloc] initWithCGImage:c]; save(r,[NSString stringWithFormat:@"%s-%d.png",name,i++]); [r release]; CGImageRelease(c); } } }
