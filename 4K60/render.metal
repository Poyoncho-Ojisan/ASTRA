#include <metal_stdlib>
using namespace metal;

float sea(float x, float y, int n=5) {
    float sum=0, weight=1;
    for (int octave=0; octave<n; octave++) {
        sum+=weight*sin(x+sin(y));
        float u=1.2*y+1.6*x+sin(y);
        y=1.6*y-1.2*x;
        x=u;
        weight*=.5;
    }
    return sum;
}

// Positions and light use the original continuous 25 Hz scene time.
// Event numbers come from the exact 60 Hz clock, with 720 frames per phrase.
float3 trace(float2 pixel,float frame,uint timecode) {
    float t=frame/1194.f, light=.5+.5*cos(t);
    float3 origin=float3(1.5*sin(5*t),.75*cos(3*t)-.2,4*sin(3*t)-6);
    float3 ray=normalize(float3(pixel.x-640,360-pixel.y+60*sin(4*t),960));
    float throughput=1;
    for (int bounce=0;bounce<3;bounce++){
        float projection=dot(origin,ray);
        float disc=projection*projection-dot(origin,origin)+1;
        float3 normal;
        if(projection<0 && disc>0) {
            origin-=ray*(projection+sqrt(disc));
            normal=origin;
            throughput*=.8;
        } else if(ray.y<0 && origin.y>-1) {
            float distance=(-1.04-origin.y)/ray.y;
            origin+=distance*ray;
            float slope=(2*light+2)/(50+distance);
            normal=float3(slope*sea(6*origin.x+45*t,2*origin.z-22*t),1,
                          slope*sea(10*origin.z-62*t+2*sea(2*origin.z-22*t,origin.x,3),5*origin.x-20*t));
            throughput*=exp(2*ray.y);
        } else break;
        ray=reflect(ray,normalize(normal));

    }
    float height=abs(ray.y), horizon=exp(-7*height);
    float sun=1-dot(ray,normalize(float3(-.4,.15*light+.03,1)));
    float h=3/(.25+height);
    float clouds=exp(sea(t+h*ray.x,1.5*h*ray.z,7)*(horizon-1)*(1.4-light));
    float band=20*height-4;
    if(light<.42){
        float phase=frame-300*float(timecode/720);
        float slope=sin(float(timecode/720*36)), dx=ray.x-.4*sin(float(timecode/720*2));
        float head=5*band+phase+90*slope-140;
        float field=sea(75*height,50*ray.x,7);
        float bin=floor(1500*ray.x);
        float core=max(0.f,25*sea(floor(1500*height)*bin,7*bin)-40);
        float stars=exp(3.4-40*light-2*abs(band-1+4*ray.x*ray.x-5*ray.x)+.5*field+core);
        float meteor=300*exp(head-2*abs(head)-800*abs(dx+band*slope/10));
        clouds+=height*(stars+meteor);
        if(timecode%720<288) {
            float age=float(timecode%720)/12.f;
            for(int branch=2;branch>=0;--branch) {
                float shape=sea(10*height,t+branch*max(0.f,2-10*height));
                float delta=dx+.08*shape+.01*field;
                clouds+=.04*exp(-branch-age)/(.0001+abs(delta));
            }
        }
    }
    float3 lights=float3(0,.4,height)*exp(band-10*light-2*abs(band+sea(8*ray.x+3*height,5*t+2*height)));
    float3 sky=lights+(float3(.01*clouds,.04,.15)+horizon*light*float3(1.5,.5,.15))*clouds;
    float3 sunColor=(exp(-100*sun)+exp(5-35000*sun))*(float3(2,1,.4)*light+.4);
    return 1-exp(-(sky+sunColor*clouds)*throughput);
}

kernel void render(device ushort *dest [[buffer(0)]], constant int2 &params [[buffer(1)]], uint2 gid [[thread_position_in_grid]]) {
    int width=params.y*1280, height=params.y*720;
    int base=gid.x*2+gid.y*2*width;
    float2 chroma=0;
    for(int i=0;i<4;i++){
        uint2 pos=2*gid+uint2(i%2,i/2);
        float3 rgb=0;
        const float2 offsets[]={
            float2(.5,4.5),float2(8.5,12.5),float2(12.5,2.5),float2(4.5,10.5),
            float2(10.5,7.5),float2(2.5,15.5),float2(6.5,1.5),float2(14.5,9.5),
            float2(5.5,6.5),float2(13.5,14.5),float2(9.5,.5),float2(1.5,8.5),
            float2(15.5,5.5),float2(7.5,13.5),float2(3.5,3.5),float2(11.5,11.5)};
        for(int s=0;s<16;s++){
            float2 pixel=(float2(pos)+0.5+(offsets[s]/16-.5)*1.5)/float(params.y);
            // 16 strata covering a 1/120 second shutter at 60 fps.
            float frame=(float(params.x)+(float(s)-7.5f)/32.f)*(5.f/12.f);
            rgb+=trace(pixel,frame,uint(params.x));
        }
        rgb=sqrt(rgb*.0625);
        float y=dot(rgb,float3(.2126,.7152,.0722));
        float dither=fract(52.982f*fract(dot(float2(pos),float2(.06711056,.00583715))));
        dest[base+i%2+i/2*width]=ushort(64+y*876+dither)<<6;
        chroma+=(rgb.rb-y)*float2(1/.7874,1/.9278);
    }
    int uv=width*height+int(gid.y)*width+int(gid.x)*2;
    dest[uv]=ushort(512.5+112*chroma.y)<<6;
    dest[uv+1]=ushort(512.5+112*chroma.x)<<6;
}
