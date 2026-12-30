#import <PDFKit/PDFKit.h>
int main(int argc,char** argv) {
    if (argc!=2) return 2;
    @autoreleasepool {
        PDFDocument *d=[[PDFDocument alloc] initWithURL:[NSURL fileURLWithPath:@(argv[1])]];
        if (!d.pageCount) return 1;
        for (NSUInteger i=0;i<d.pageCount;i++){
            NSString *s=[d pageAtIndex:i].string;
            for (NSUInteger j=0;j<s.length;j++) if (![s characterAtIndex:j]) {
                printf("page %lu, offset %lu of %lu, codepoint 0\n",i+1,j,s.length);
                break;
            }
        }
    }
}
