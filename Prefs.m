#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>

@protocol JBLCPageAPI
- (NSArray *)loadSpecifiersFromPlistName:(NSString *)name target:(id)target;
@end
static NSBundle *panel;
static Ivar rows;
static char backup;
static NSBundle *resources(id self,SEL cmd){return panel;}
static NSArray *specs(id self,SEL cmd){
    NSArray *items=rows ? object_getIvar(self,rows) : objc_getAssociatedObject(self,&backup);
    if(!items){
        items=[(id<JBLCPageAPI>)self loadSpecifiersFromPlistName:@"Root" target:self];
        if(items){
            if(rows)object_setIvarWithStrongDefault(self,rows,items);
            else objc_setAssociatedObject(self,&backup,items,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    return items;
}
// Register only our own page when Preferences opens this bundle.
__attribute__((constructor)) static void registerPage(void){
    @autoreleasepool {
        Dl_info path={0};
        if(!dladdr(&backup,&path)||!path.dli_fname)return;
        NSString *file=[NSString stringWithUTF8String:path.dli_fname];
        panel=[NSBundle bundleWithPath:file.stringByDeletingLastPathComponent];
        Class parent=NSClassFromString(@"PSListController");
        if(!panel||!parent)return;
        rows=class_getInstanceVariable(parent,"_specifiers");
        Class cls=objc_allocateClassPair(parent,"JBLCClearRootController",0);
        if(!cls)return;
        if(!class_addMethod(cls,sel_registerName("specifiers"),(IMP)specs,"@@:")||
           !class_addMethod(cls,sel_registerName("bundle"),(IMP)resources,"@@:")){
            objc_disposeClassPair(cls);return;
        }
        objc_registerClassPair(cls);
    }
}
