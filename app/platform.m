#include <sys/stat.h>
#import <AppKit/AppKit.h>
#import <PDFKit/PDFKit.h>
#import <Vision/Vision.h>
#import <CommonCrypto/CommonDigest.h>
#include <sqlite3.h>
#define STR(x) [[NSString alloc] initWithBytes:x length:x##N encoding:NSUTF8StringEncoding]
#define ARG(x) const unsigned char *x, size_t x##N
static NSString *answer;
static void *pool;
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *);
void lm_pool(int start) {
    if(start) pool=objc_autoreleasePoolPush();
    else objc_autoreleasePoolPop(pool);
}
size_t lm_copy(unsigned char *p,size_t n){
    size_t len=[answer lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    if(len && len<=n) memcpy(p,answer.UTF8String,len);
    return len;
}

static sqlite3 *db;
static sqlite3_stmt *stmt;
static NSData *data;
static PDFDocument *pdf;
static NSString *boxes;
static NSFileManager *fm;
static void report(int code){
    if(code!=SQLITE_OK && code!=SQLITE_ROW && code!=SQLITE_DONE){
        fprintf(stderr,"Archive error: %s\n",sqlite3_errmsg(db));
        exit(2); // SQLite rolls back the current document
    }
}
static void source(sqlite3_context *ctx,int argc,sqlite3_value **argv){
    sqlite3_result_blob64(ctx,data.bytes,data.length,SQLITE_TRANSIENT);
}
// SQLite callback, called only for pages that passed the FTS token prefilter.
// A comma or period that joins two digits continues the same amount.
static int digit(unsigned char c){return c>='0' && c<='9';}
static int decimalMark(unsigned char c){return c=='.'||c==',';}
static void amountCount(sqlite3_context *ctx,int argc,sqlite3_value **argv){
    const unsigned char *body=sqlite3_value_text(argv[0]),*q=sqlite3_value_text(argv[1]);
    int n=sqlite3_value_bytes(argv[0]),m=sqlite3_value_bytes(argv[1]),hits=0;
    if(body && q && m>0)for(int i=0;i<=n-m;i++){
        if(body[i]!=*q || memcmp(body+i,q,m))continue;
        if((i && digit(body[i-1])) || (i>=2 && decimalMark(body[i-1]) && digit(body[i-2])))continue;
        int j=i+m;
        if((j<n && digit(body[j])) || (j+1<n && decimalMark(body[j]) && digit(body[j+1])))continue;
        hits++; i=j-1;
    }
    sqlite3_result_int(ctx,hits);
}
void lm_open(ARG(path)){
    fm=NSFileManager.defaultManager;
    umask(0077);
    report(sqlite3_open(STR(path).fileSystemRepresentation,&db));
    sqlite3_busy_timeout(db,10000);
    report(sqlite3_create_function(db,"amount_count",2,SQLITE_UTF8|SQLITE_DIRECTONLY|SQLITE_DETERMINISTIC,NULL,amountCount,NULL,NULL));
    report(sqlite3_create_function(db,"source",0,SQLITE_UTF8|SQLITE_DIRECTONLY,NULL,source,NULL,NULL));
}
void lm_finish(void){sqlite3_finalize(stmt);stmt=NULL;}
void lm_close(void){lm_finish();report(sqlite3_close(db));}
void lm_exec(ARG(q)){
    lm_finish();
    report(sqlite3_exec(db,STR(q).UTF8String,NULL,NULL,NULL));
}
void lm_query(ARG(q)){
    lm_finish();
    report(sqlite3_prepare_v2(db,(const char*)q,(int)qN,&stmt,NULL));
}
int lm_step(void){int code=sqlite3_step(stmt);report(code);return code==SQLITE_ROW;}
void lm_column(int i){
    const char *s=(const char*)sqlite3_column_text(stmt,i);
    answer=s?@(s):@"";
}
void lm_blob(void){
    pdf=nil;
    data=[NSData dataWithBytes:sqlite3_column_blob(stmt,0) length:sqlite3_column_bytes(stmt,0)];
    lm_finish();
}
int lm_write(ARG(path)){
    return [data writeToFile:STR(path) options:NSDataWritingWithoutOverwriting error:nil];
}
static NSDirectoryEnumerator *files;
static NSURL *single;
void lm_list(ARG(path)){
    NSURL *url=[NSURL fileURLWithPath:STR(path)];
    files=nil;single=nil;
    BOOL dir=NO;
    if([fm fileExistsAtPath:url.path isDirectory:&dir] && dir)
        files=[fm enumeratorAtURL:url includingPropertiesForKeys:@[NSURLIsRegularFileKey] options:NSDirectoryEnumerationSkipsHiddenFiles errorHandler:^BOOL(NSURL *u,NSError *e){
            fprintf(stderr,"Unreadable: %s\n",u.path.UTF8String);return YES;
        }];
    else single=url;
}
void lm_next(void){
    if(single){answer=single.path;single=nil;return;}
    NSURL *u;
    while((u=files.nextObject)){
        NSNumber *regular=nil;
        [u getResourceValue:&regular forKey:NSURLIsRegularFileKey error:nil];
        if(regular.boolValue){answer=u.path;return;}
    }
    answer=@"";
}
void lm_hash(ARG(path)){
    pdf=nil;data=nil;
    NSString *name=STR(path);
    NSDictionary *attr=[fm attributesOfItemAtPath:name error:nil];
    if(![attr.fileType isEqual:NSFileTypeRegular]||attr.fileSize>128*1024*1024){answer=@"";return;}
    data=[NSData dataWithContentsOfFile:name];
    if(!data.length || data.length>128*1024*1024){answer=@"";return;}
    uint8_t hash[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes,(CC_LONG)data.length,hash);
    NSMutableString *hex=[NSMutableString string];
    for(int i=0;i<32;i++) [hex appendFormat:@"%02x",hash[i]];
    answer=hex;
}
#include "pages.h"
void lm_ocr(int i){
    if(!pdf) pdf=[[PDFDocument alloc] initWithData:data];
    answer=@"";boxes=@"[]";
    PDFPage *pg=[pdf pageAtIndex:i];
    NSRect r=[pg boundsForBox:kPDFDisplayBoxCropBox];
    if(r.size.width<=0||r.size.height<=0)return;
    CGFloat scale=2200/MAX(r.size.width,r.size.height);
    NSImage *img=[pg thumbnailOfSize:NSMakeSize(r.size.width*scale,r.size.height*scale) forBox:kPDFDisplayBoxCropBox];
    CGImageRef cg=[img CGImageForProposedRect:NULL context:nil hints:nil];
    if(!cg)return;
    VNRecognizeTextRequest *req=[VNRecognizeTextRequest new];
    req.recognitionLanguages=@[@"en-US"];req.usesLanguageCorrection=NO;
    VNImageRequestHandler *handler=[[VNImageRequestHandler alloc] initWithCGImage:cg options:@{}];
    if(![handler performRequests:@[req] error:nil])return;
    NSMutableArray *lines=[NSMutableArray array],*bounds=[NSMutableArray array];
    for(VNRecognizedTextObservation *obs in req.results){
        NSString *s=[obs topCandidates:1].firstObject.string;
        if(!s)continue;
        CGRect b=obs.boundingBox;
        [lines addObject:s];
        [bounds addObject:@[s,@(b.origin.x),@(b.origin.y),@(b.size.width),@(b.size.height)]];
    }
    answer=[lines componentsJoinedByString:@"\n"];
    boxes=[[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:bounds options:0 error:nil] encoding:NSUTF8StringEncoding];
}
#include "window.h"
