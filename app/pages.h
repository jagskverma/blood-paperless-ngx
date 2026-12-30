// One immutable source buffer and one independent PDFKit parser per in-flight document.
// The Blood import loop owns the slots. Only its writer thread uses the SQLite handle.
@interface LMParsed : NSObject
@property(nonatomic,strong) NSData *bytes;
@property(nonatomic,strong) NSArray<NSString *> *text;
@property(nonatomic,strong) dispatch_group_t ready;
@property(nonatomic) int count;
@end
@implementation LMParsed
@end

static LMParsed *slots[8], *current;
uint64_t lm_size(void){ return data.length; }
void lm_submit(int slot){
    assert(slot>=0 && slot<8 && !slots[slot]);
    LMParsed *job=[LMParsed new];
    slots[slot]=job;
    job.bytes=data;
    job.ready=dispatch_group_create();
    dispatch_block_t parse=^{
        @autoreleasepool {
            @try {
                PDFDocument *d=[[PDFDocument alloc] initWithData:job.bytes];
                if(d.isLocked){ job.count=-1; return; }
                if(d.pageCount>50000){ job.count=-2; return; }
                NSMutableArray *lines=[NSMutableArray arrayWithCapacity:d.pageCount];
                for(NSUInteger n=0;n<d.pageCount;n++) @autoreleasepool {
                    NSString *text=[d pageAtIndex:n].string ?: @"";
                    [lines addObject:text];
                }
                job.text=lines;
                job.count=(int)lines.count;
            } @catch(NSException *e){job.count=0;}
        }
    };
    // AppKit can synchronously consult the main thread during PDFKit extraction.
    if(NSApp && NSThread.isMainThread)parse();
    else dispatch_group_async(job.ready,dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),parse);
}
int lm_take(int slot){
    assert(slot>=0 && slot<8 && slots[slot]);
    current=slots[slot];
    slots[slot]=nil;
    dispatch_group_wait(current.ready,DISPATCH_TIME_FOREVER);
    pdf=nil;
    data=current.bytes;
    return current.count;
}
void lm_release_doc(void){ current=nil;pdf=nil;answer=nil;boxes=nil;data=nil; }
int lm_pdf(void){lm_submit(0); return lm_take(0);}
void lm_page(int i){answer=current?current.text[i]:[pdf pageAtIndex:i].string;}
int lm_blank(void){
    return !answer.length || [answer rangeOfCharacterFromSet:
        NSCharacterSet.whitespaceAndNewlineCharacterSet.invertedSet].location==NSNotFound;
}
static void bindString(int pos,NSString *text){
    NSData *raw=[text dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:YES];
    const void *p=raw.bytes;
    if(raw.length && memchr(p,0,raw.length)){
        NSMutableData *fix=[raw mutableCopy];
        char *s=fix.mutableBytes;
        for(size_t j=0;j<fix.length;j++) if(s[j]==0)s[j]=' ';
        raw=fix;
    }
    report(sqlite3_bind_text64(stmt,pos,raw.length?raw.bytes:"",raw.length,SQLITE_TRANSIENT,SQLITE_UTF8));
}
// Bind data with explicit lengths. Extracted text must never become part of SQL.
void lm_insert_page(int number,ARG(mode),int ocr){
    @autoreleasepool{
        report(sqlite3_reset(stmt));
        report(sqlite3_bind_int(stmt,1,number));
        bindString(2,answer);
        bindString(3,STR(mode));
        bindString(4,ocr?boxes:@"[]");
        report(sqlite3_step(stmt));
    }
}
void lm_bytes(unsigned char *buf,size_t n){
    if(n==data.length)memcpy(buf,data.bytes,n);
}
// Only the derived view uses the replacement trailer. The archive always stores data.
int lm_recover(uint64_t prefix,ARG(suffix)){
    if(prefix>data.length)return 0;
    @try{
        NSMutableData *view=[NSMutableData dataWithBytes:data.bytes length:prefix];
        [view appendBytes:suffix length:suffixN];
        pdf=[[PDFDocument alloc] initWithData:view];
        if(!pdf || pdf.isLocked || pdf.pageCount>50000){pdf=nil;return 0;}
        current=nil;
        return (int)pdf.pageCount;
    } @catch(NSException *e){pdf=nil;return 0;}
}
