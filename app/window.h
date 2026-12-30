// AppKit adapter. The Blood event loop owns control IDs, layout and archive state.
#import <QuartzCore/QuartzCore.h>
static NSWindow *window;
static NSMutableDictionary<NSNumber *,NSControl *> *controls;
static NSMutableArray<NSArray *> *rows;
static NSTableView *table;
static PDFView *viewer;
static NSInteger eventId;
static NSTask *job;
static NSColor *color(int c){
    return [NSColor colorWithSRGBRed:((c>>16)&255)/255. green:((c>>8)&255)/255. blue:(c&255)/255. alpha:1];
}
static NSTextField *label(NSString *s,int size,int rgb,CGFloat weight){
    NSTextField *v=[NSTextField labelWithString:s];
    v.font=[NSFont systemFontOfSize:size weight:weight];v.textColor=color(rgb);
    v.lineBreakMode=NSLineBreakByTruncatingTail;
    return v;
}
// Draw above PDFKit. Keep annotations out of the in-memory document as well.
static NSMutableArray<NSValue *> *regions;
@interface Marks:NSView @end
static Marks *marks;
@implementation Marks
-(NSView *)hitTest:(NSPoint)p {return nil;}
-(void)drawRect:(NSRect)r{
    PDFPage *pg=viewer.currentPage;
    if(!pg)return;
    for(NSValue *box in regions){
        NSRect v=[viewer convertRect:box.rectValue fromPage:pg];
        v=[self convertRect:v fromView:viewer];
        NSBezierPath *b=[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(v,-2,-1) xRadius:3 yRadius:3];
        [[color(0xffc12c) colorWithAlphaComponent:.38] setFill];[b fill];
        [color(0xe79615) setStroke];[b stroke];
    }
}
@end
@interface Surface:NSView <NSDraggingDestination> @end
static NSString *dropped;
@implementation Surface
-(BOOL)isFlipped{return YES;}
-(NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender{return NSDragOperationCopy;}
-(BOOL)performDragOperation:(id<NSDraggingInfo>)sender{
    NSArray *urls=[sender.draggingPasteboard readObjectsForClasses:@[[NSURL class]] options:@{NSPasteboardURLReadingFileURLsOnlyKey:@YES}];
    if(urls.count!=1)return NO;
    dropped=[urls.firstObject path];eventId=98;return YES;
}
@end
@interface Receiver:NSObject <NSTableViewDelegate,NSTableViewDataSource,NSWindowDelegate> @end
static Receiver *receiver;
@implementation Receiver
-(void)fire:(NSControl*)sender{eventId=sender.tag;}
-(void)windowWillClose:(NSNotification*)n{eventId=-1;}
-(NSInteger)numberOfRowsInTableView:(NSTableView *)tv{return rows.count;}
-(NSView *)tableView:(NSTableView*)tv viewForTableColumn:(NSTableColumn*)c row:(NSInteger)i{
    NSArray *r=rows[i];
    NSTableCellView *v=[NSTableCellView new];
    NSTextField *a=label(r[0],14,0x172f2f,NSFontWeightSemibold);
    NSTextField *b=label(r[1],12,0x50676a,NSFontWeightRegular);
    a.frame=NSMakeRect(9,29,c.width-16,20);
    b.frame=NSMakeRect(9,8,c.width-16,17);
    [v addSubview:a];[v addSubview:b];v.toolTip=r[2];
    return v;
}
@end
void lm_window(int w,int h,ARG(name)){
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
    receiver=[Receiver new];controls=[NSMutableDictionary dictionary];rows=[NSMutableArray array];
    NSMenu *menu=[NSMenu new];NSMenuItem *main=[NSMenuItem new],*edit=[NSMenuItem new];
    [menu addItem:main];[menu addItem:edit];
    main.submenu=[NSMenu new];edit.submenu=[[NSMenu alloc]initWithTitle:@"Edit"];
    [main.submenu addItemWithTitle:@"Quit" action:@selector(terminate:) keyEquivalent:@"q"];
    for(NSString *cmd in @[@"cut:",@"copy:",@"paste:",@"selectAll:"]){
        [edit.submenu addItemWithTitle:[cmd.capitalizedString stringByReplacingOccurrencesOfString:@":" withString:@""] action:NSSelectorFromString(cmd) keyEquivalent:@{@"cut:":@"x",@"copy:":@"c",@"paste:":@"v",@"selectAll:":@"a"}[cmd]];
    }
    NSApp.mainMenu=menu;
    window=[[NSWindow alloc]initWithContentRect:NSMakeRect(0,0,w,h) styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskClosable|NSWindowStyleMaskMiniaturizable backing:NSBackingStoreBuffered defer:NO];
    window.appearance=[NSAppearance appearanceNamed:NSAppearanceNameAqua];
    window.releasedWhenClosed=NO;window.delegate=receiver;
    window.title=STR(name);window.contentView=[Surface new];
    [window.contentView registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
    [window center];[NSApp finishLaunching];
}
void lm_control(int kind,int key,int x,int y,int w,int h,int rgb,ARG(title)){
    NSRect f=NSMakeRect(x,y,w,h);NSString *s=STR(title);
    NSControl *c;
    if(kind==0){
        NSView *panel=[[NSView alloc]initWithFrame:f];panel.wantsLayer=YES;panel.layer.backgroundColor=color(rgb).CGColor;
        [window.contentView addSubview:panel];return;
    } else if(kind==1 || kind==2){
        NSButton *b=[NSButton buttonWithTitle:s target:receiver action:@selector(fire:)];
        b.bezelStyle=NSBezelStyleRounded;
        if(kind==2)b.bezelColor=color(rgb);
        c=b;
    } else if(kind==3 || kind==4){
        NSTextField *t=kind==4?[NSSearchField new]:[NSTextField new];
        t.placeholderString=s;t.bezelStyle=NSTextFieldRoundedBezel;
        t.font=[NSFont systemFontOfSize:14];t.usesSingleLineMode=YES;
        t.cell.scrollable=YES;
        if(kind==4){t.target=receiver;t.action=@selector(fire:);}
        c=t;
    } else if(kind==5){
        NSScrollView *scroll=[[NSScrollView alloc]initWithFrame:f];scroll.hasVerticalScroller=YES;
        table=[NSTableView new];table.headerView=nil;table.rowHeight=55;table.style=NSTableViewStyleInset;
        table.delegate=receiver;table.dataSource=receiver;
        table.target=receiver;table.action=@selector(fire:);table.tag=key;
        NSTableColumn *column=[[NSTableColumn alloc]initWithIdentifier:@"record"];column.width=w-24;
        [table addTableColumn:column];scroll.documentView=table;
        [window.contentView addSubview:scroll];return;
    } else if(kind==6){
        viewer=[[PDFView alloc]initWithFrame:f];viewer.displayMode=kPDFDisplaySinglePage;
        viewer.autoScales=YES;viewer.backgroundColor=color(rgb);
        [window.contentView addSubview:viewer];
        marks=[[Marks alloc]initWithFrame:f];
        [window.contentView addSubview:marks];
        for(NSString *name in @[PDFViewScaleChangedNotification, PDFViewPageChangedNotification,NSViewBoundsDidChangeNotification]){
            [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *n){marks.needsDisplay=YES;}];
        }
        return;
    } else if(kind==7){
        NSButton *b=[NSButton checkboxWithTitle:s target:nil action:nil];b.state=NSControlStateValueOn;c=b;
    } else {
        NSTextField *v=label(s,abs(kind),rgb,kind<0?NSFontWeightSemibold:NSFontWeightRegular);
        if(h>36){v.maximumNumberOfLines=0;v.lineBreakMode=NSLineBreakByCharWrapping;v.selectable=YES;}
        c=v;
    }
    c.tag=key;c.frame=f;controls[@(key)]=c;
    [window.contentView addSubview:c];
}
void lm_set(int key,ARG(value)){
    NSControl *c=controls[@(key)];c.stringValue=STR(value);c.toolTip=c.stringValue;
    if([c isKindOfClass:NSTextField.class] && c.currentEditor) c.currentEditor.string=STR(value);
}
void lm_get(int key){
    NSControl *c=controls[@(key)];
    answer=[c isKindOfClass:NSButton.class]?@(((NSButton*)c).state).stringValue:c.stringValue;
}
void lm_enable(int key,int value){controls[@(key)].enabled=value;}
void lm_clear(void){[rows removeAllObjects];viewer.document=nil;}
void lm_add(ARG(title),ARG(sub),ARG(path)){[rows addObject:@[STR(title),STR(sub),STR(path)]];}
int lm_selected(void){return (int)table.selectedRow;}
void lm_select(int i){
    [table reloadData];
    if(i>=0&&i<rows.count){
        [table selectRowIndexes:[NSIndexSet indexSetWithIndex:i] byExtendingSelection:NO];
        [table scrollRowToVisible:i];
    }
}
int lm_preview(int number,ARG(text),ARG(json)){
    PDFDocument *doc=pdf ?: [[PDFDocument alloc]initWithData:data];
    if(!doc.pageCount || number<1 || number>doc.pageCount)return -1;
    PDFPage *pg=[doc pageAtIndex:number-1];
    NSString *q=STR(text);
    int hits=0;regions=[NSMutableArray array];
    if(q.length && pg){
        NSString *body=pg.string ?: @"";
        NSArray *detected=jsonN>2?[NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:json length:jsonN] options:0 error:nil]:nil;
        NSRect box=[pg boundsForBox:kPDFDisplayBoxCropBox];
        for(NSString *term in [q componentsSeparatedByString:@"\t"]) {
            if(!term.length)continue;
            NSMutableArray *pieces=[NSMutableArray array];
            for(NSString *part in [term componentsSeparatedByCharactersInSet:NSCharacterSet.alphanumericCharacterSet.invertedSet]){
                if(part.length)[pieces addObject:[NSRegularExpression escapedPatternForString:part]];
            }
            NSString *pattern=pieces.count>1?[pieces componentsJoinedByString:@"[^\\p{L}\\p{N}]+"]:[NSRegularExpression escapedPatternForString:term];
            if(pieces.count>1 && [pattern.lowercaseString hasSuffix:@"s"]){
                pattern=[[pattern substringToIndex:pattern.length-1] stringByAppendingString:@"['’]?s"];
            }
            if(pieces.count>1 && [term rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789.,"].invertedSet].location==NSNotFound){
                pattern=[NSString stringWithFormat:@"(?<![0-9][.,])(?<![0-9])%@(?![0-9]|[.,][0-9])",[NSRegularExpression escapedPatternForString:term]];
            }
            NSRegularExpression *re=[NSRegularExpression regularExpressionWithPattern:pattern options:NSRegularExpressionCaseInsensitive error:nil];
            for(NSTextCheckingResult *match in [re matchesInString:body options:0 range:NSMakeRange(0,body.length)]){
                PDFSelection *sel=[pg selectionForRange:match.range];
                for(PDFSelection *line in sel.selectionsByLine){
                    [regions addObject:[NSValue valueWithRect:[line boundsForPage:pg]]];hits++;
                }
            }
            for(NSArray *b in detected)if([re firstMatchInString:b[0] options:0 range:NSMakeRange(0,[b[0] length])]){
                NSRect r=NSMakeRect(box.origin.x+[b[1] doubleValue]*box.size.width,box.origin.y+[b[2] doubleValue]*box.size.height,[b[3] doubleValue]*box.size.width,[b[4] doubleValue]*box.size.height);
                [regions addObject:[NSValue valueWithRect:r]];hits++;
            }
        }
    }
    viewer.document=doc;
    if(pg)[viewer goToPage:pg];
    viewer.autoScales=YES;
    marks.needsDisplay=YES;return hits;
}
void lm_show(void){[window makeKeyAndOrderFront:nil];[NSApp activateIgnoringOtherApps:YES];}
int lm_event(void){
    if(eventId){int pending=(int)eventId;eventId=0;return pending;}
    @autoreleasepool{
        NSEvent *e=[NSApp nextEventMatchingMask:NSEventMaskAny untilDate:[NSDate dateWithTimeIntervalSinceNow:.2] inMode:NSDefaultRunLoopMode dequeue:YES];
        if(e)[NSApp sendEvent:e];
        [NSApp updateWindows];
        int v=(int)eventId;eventId=0;return v;
    }
}
static NSString *testPanel,*testExecutable;
void lm_inject(ARG(path)){testPanel=STR(path);testExecutable=[[fm currentDirectoryPath] stringByAppendingPathComponent:@"../Leafmark"];}
void lm_pick(int kind,ARG(name)){
    if(testPanel){answer=testPanel;testPanel=nil;return;}
    if(kind==2){answer=dropped;return;}
    NSSavePanel *panel=kind?[NSSavePanel savePanel]:[NSOpenPanel openPanel];
    if(kind)panel.nameFieldStringValue=STR(name);
    else ((NSOpenPanel *)panel).canChooseDirectories=YES;
    answer=[panel runModal]==NSModalResponseOK?panel.URL.path:@"";
}
int lm_start(ARG(dbpath),ARG(root),int ocr){
    job=[NSTask new];
    job.executableURL=[NSURL fileURLWithPath:testExecutable?:NSProcessInfo.processInfo.arguments[0]];
    job.arguments=@[STR(dbpath),@"import",STR(root),ocr?@"--ocr":@"--digital"];
    return [job launchAndReturnError:nil];
}
int lm_status(void){return job.running?-1:job.terminationStatus;}
void lm_notice(ARG(title),ARG(detail)){
    NSAlert *a=[NSAlert new];a.messageText=STR(title);a.informativeText=STR(detail);[a runModal];
}
// Exercise AppKit's target/action mechanism and capture only this window.
void lm_press(int key){[(NSButton*)controls[@(key)] performClick:nil];}
int lm_capture(ARG(path)){
    NSView *v=window.contentView;
    [window display];
    NSBitmapImageRep *rep=[v bitmapImageRepForCachingDisplayInRect:v.bounds];
    [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
    return [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:STR(path) atomically:YES];
}
