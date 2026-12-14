#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>
#import <CommonCrypto/CommonDigest.h>
#import <CoreVideo/CoreVideo.h>
#import <CoreMedia/CoreMedia.h>
#include <math.h>
#include <stdlib.h>
int main(int argc,char**argv){ @autoreleasepool {
 if(argc!=3)return 2;
 int expected=atoi(argv[2]);
 AVURLAsset *asset=[AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[1]]] options:nil];
 AVAssetTrack *v=[asset tracksWithMediaType:AVMediaTypeVideo].firstObject;
 if(!v || !asset.playable){fprintf(stderr,"Cannot open video\n");return 1;}
 NSLog(@"playable %d, %.2f fps, %.3f seconds, %lu audio tracks",asset.playable,v.nominalFrameRate,CMTimeGetSeconds(asset.duration),(unsigned long)[asset tracksWithMediaType:AVMediaTypeAudio].count);
 NSError *err=nil;
 AVAssetReader *r=[AVAssetReader assetReaderWithAsset:asset error:&err];
 if(!r){NSLog(@"%@",err);return 1;}
 NSDictionary *opts=@{(id)kCVPixelBufferPixelFormatTypeKey:@(kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange),(id)kCVPixelBufferMetalCompatibilityKey:@YES};
 AVAssetReaderTrackOutput *out=[AVAssetReaderTrackOutput assetReaderTrackOutputWithTrack:v outputSettings:opts];
 out.alwaysCopiesSampleData=NO;
 [r addOutput:out]; if(![r startReading]){NSLog(@"%@",r.error);return 1;}
 double start=NSProcessInfo.processInfo.systemUptime;
 int frame=0; static uint16_t grid[480*270],prev[480*270]; int ptsErrors=0,dup=0;
 unsigned char hash[CC_SHA256_DIGEST_LENGTH];const int N=480*270;
 while(1){ @autoreleasepool {
  CMSampleBufferRef sample=[out copyNextSampleBuffer];
  if(!sample)break;
  CMTime at=CMSampleBufferGetPresentationTimeStamp(sample);
  if(CMTimeCompare(at,CMTimeMake(frame,60))!=0)ptsErrors++;
  CVPixelBufferRef img=CMSampleBufferGetImageBuffer(sample);
  if(!img || CVPixelBufferGetWidth(img)!=3840 || CVPixelBufferGetHeight(img)!=2160 || CVPixelBufferGetPixelFormatType(img)!=kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange)return 3;
  if(CVPixelBufferLockBaseAddress(img,kCVPixelBufferLock_ReadOnly)!=kCVReturnSuccess)return 4;
  size_t stride=CVPixelBufferGetBytesPerRowOfPlane(img,0);
  uint8_t *p=CVPixelBufferGetBaseAddressOfPlane(img,0);
  int sum=0,delta=0;
  for(int j=0;j<270;j++){
   uint16_t *row=(uint16_t*)(p+(8*j+4)*stride);
   for(int i=0;i<480;i++){int index=j*480+i;uint16_t y=row[8*i+4]>>6;sum+=y;delta+=abs((int)y-prev[index]);grid[index]=y;}
  }
  CVPixelBufferUnlockBaseAddress(img,kCVPixelBufferLock_ReadOnly);
  CFRelease(sample);
  if(frame && delta==0)dup++;
  memcpy(prev,grid,sizeof(grid));
  CC_SHA256(grid,sizeof(grid),hash);
  printf("%d %.7f %.7f ",frame,(double)sum/N,(double)delta/N);
  for(int j=0;j<CC_SHA256_DIGEST_LENGTH;j++)printf("%02x",hash[j]);
  printf("\n");frame++;
  if(frame%2000==0)fprintf(stderr,"%d frames, %.2f fps\n",frame,frame/(NSProcessInfo.processInfo.systemUptime-start));
 }}
 if(r.status!=AVAssetReaderStatusCompleted){NSLog(@"reader error %@",r.error);return 5;}
 fprintf(stderr,"frames %d, timing errors %d, adjacent duplicates %d\n",frame,ptsErrors,dup);
 return frame!=expected||dup||ptsErrors;
}}
