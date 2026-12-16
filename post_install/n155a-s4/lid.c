#include <sys/types.h>
#include <sys/sysctl.h>
#include <unistd.h>
#include <time.h>
#include <stdio.h>
#include <stdlib.h>
#include <IOKit/IOKitLib.h>
#include <CoreFoundation/CoreFoundation.h>
static int val(const char *name){
 int v=-1;size_t n=sizeof v;
 return sysctlbyname(name,&v,&n,NULL,0)==0 && n==sizeof v?v:-1;
}
static int idle(void){
 io_service_t s=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("IOHIDSystem"));
 if(!s) return 0;
 CFTypeRef n=IORegistryEntryCreateCFProperty(s,CFSTR("HIDIdleTime"),kCFAllocatorDefault,0);
 IOObjectRelease(s);
 long long ns=0;
 if(n){ if(CFGetTypeID(n)==CFNumberGetTypeID()) CFNumberGetValue(n,kCFNumberLongLongType,&ns); CFRelease(n); }
 return ns>2500000000LL;
}
static void note(const char *msg){time_t t=time(NULL);fprintf(stderr,"%.24s %s\n",ctime(&t),msg);}
int main(void){
 int opened=0,armed=0,closed=0,prior=-1;
 time_t last=0,waitUntil=0;
 for(;;sleep(1)){
  time_t now=time(NULL);
  if(last && (now-last>4 || now<last)){armed=opened=closed=0;waitUntil=now+10;note("gap: wait for open");}
  last=now;
  int v=val("debug.n155a_lid");
  if(v<0 || v>3 || now<waitUntil){opened=closed=armed=0;continue;}
  if(prior!=v){fprintf(stderr,"%ld sensor %d\n",(long)now,v);prior=v;}
  if(v&1){closed=0;if(!armed && ++opened>=5){armed=1;note("ready");}continue;}
  opened=0;
  if(!armed || ++closed<4)continue;
  armed=closed=0;
  if(!idle() || val("debug.phxsleep_installed")!=1 || val("debug.phxsleep_allow_s3")!=0 ||
      access("/var/db/phxboot.pending",F_OK)==0 || access("/Users/Shared/gpu/phxboot-off",F_OK)==0 ||
      system("/usr/bin/pmset -g | /usr/bin/grep -Eq '^[[:space:]]*hibernatemode[[:space:]]+25$' && /bin/launchctl print system/local.phxwake | /usr/bin/grep -q 'state = running'")!=0){
      note("blocked: check input or S4 prerequisites");continue;
  }
  if(val("debug.n155a_lid")!=v || !idle())continue;
  note("closed: requesting S4");
  int rc=system("/usr/bin/pmset sleepnow");
  if(rc)note("sleep request failed");
  waitUntil=time(NULL)+25;
 }
}
