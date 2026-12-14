#import <Foundation/Foundation.h>
#import <Metal/Metal.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc!=5) return 2;
        int start=atoi(argv[1]), end=atoi(argv[2]), step=atoi(argv[3]), scale=atoi(argv[4]);
        int width=1280*scale,height=720*scale;
        id<MTLDevice> gpu=MTLCreateSystemDefaultDevice();
        if(!gpu){fprintf(stderr,"No Metal device\n");return 1;}
        NSError *error=nil;
        NSString *src=[NSString stringWithContentsOfFile:@"render.metal" encoding:NSUTF8StringEncoding error:&error];
        if(!src){NSLog(@"%@",error);return 1;}
        id<MTLLibrary> library=[gpu newLibraryWithSource:src options:nil error:&error];
        if(!library){NSLog(@"%@",error);return 1;}
        id<MTLComputePipelineState> program=[gpu newComputePipelineStateWithFunction:[library newFunctionWithName:@"render"] error:&error];
        if(!program){NSLog(@"%@",error);return 1;}
        id<MTLCommandQueue> queue=[gpu newCommandQueue];
        enum {slots=4};
        id<MTLBuffer> buffers[slots];
        id<MTLCommandBuffer> work[slots];
        size_t length=width*height*3;
        for(int b=0;b<slots;b++) buffers[b]=[gpu newBufferWithLength:length options:MTLResourceStorageModeShared];
        double t=NSProcessInfo.processInfo.systemUptime;
        int count=(end-start+step-1)/step;
        for(int i=0;i<count+slots;i++) @autoreleasepool {
            int b=i%slots;
            if (i>=slots) {
                [work[b] waitUntilCompleted];
                if (work[b].error) { NSLog(@"%@",work[b].error); return 1; }
                if(fwrite(buffers[b].contents,1,length,stdout)!=length)return 1;
            }
            if(i>=count)continue;
            id<MTLCommandBuffer> cmd=[queue commandBuffer];
            id<MTLComputeCommandEncoder> encoder=[cmd computeCommandEncoder];
            [encoder setComputePipelineState:program];
            [encoder setBuffer:buffers[b] offset:0 atIndex:0];
            int params[]={start+i*step,scale};
            [encoder setBytes:params length:sizeof params atIndex:1];
            [encoder dispatchThreads:MTLSizeMake(width/2,height/2,1) threadsPerThreadgroup:MTLSizeMake(16,8,1)];
            [encoder endEncoding];
            [cmd commit];
            work[b]=cmd;
            if(i>0 && i%500==0)fprintf(stderr,"%d / %d   %.2f fps\n",i,count,i/(NSProcessInfo.processInfo.systemUptime-t));
        }
        fprintf(stderr,"%d frames, %.2f fps\n",count,count/(NSProcessInfo.processInfo.systemUptime-t));
    }
    return 0;
}
