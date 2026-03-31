#!/usr/bin/env python3
"""Generates VoiceKeyboard.xcodeproj/project.pbxproj — run from repo root."""
import hashlib, os
from pathlib import Path

ROOT = Path(__file__).parent.parent.resolve()

def U(seed): return hashlib.sha256(seed.encode()).hexdigest()[:24].upper()
def q(s):
    import re
    return str(s) if re.match(r'^[A-Za-z0-9_./$()-]+$', str(s)) else f'"{s}"'

# ── UUIDs ──────────────────────────────────────────────────────────────────
PROJ=U("proj"); MAIN_GRP=U("mainGroup"); PRODUCTS_GRP=U("productsGroup")
GRP_APP=U("grp.App"); GRP_APP_APP=U("grp.App.App"); GRP_APP_VIEWS=U("grp.App.Views")
GRP_KB=U("grp.KB"); GRP_SHARED=U("grp.Shared"); GRP_ENTITLE=U("grp.Entitle")
PROJ_CFGLIST=U("proj.cfglist"); PROJ_CFG_DBG=U("proj.dbg"); PROJ_CFG_REL=U("proj.rel")
APP_TGT=U("app.tgt"); APP_CFGLIST=U("app.cfglist"); APP_CFG_DBG=U("app.dbg"); APP_CFG_REL=U("app.rel")
APP_SRC=U("app.src"); APP_RES=U("app.res"); APP_FWK=U("app.fwk"); APP_COPY=U("app.copy")
APP_PROD=U("app.prod")
KB_TGT=U("kb.tgt"); KB_CFGLIST=U("kb.cfglist"); KB_CFG_DBG=U("kb.dbg"); KB_CFG_REL=U("kb.rel")
KB_SRC=U("kb.src"); KB_RES=U("kb.res"); KB_FWK=U("kb.fwk"); KB_PROD=U("kb.prod")
DEP_ITEM=U("dep.item"); PROXY_ITEM=U("dep.proxy"); KB_EMBED_BF=U("kb.embed.bf")
KB_INFO_BF=U("kb.info.bf")

# ── Files ──────────────────────────────────────────────────────────────────
SW="sourcecode.swift"; PL="text.plist.xml"; EN="text.plist.entitlements"
APP_FILES=[
    ("VoiceKeyboard/App/VoiceKeyboardApp.swift",SW),
    ("VoiceKeyboard/Views/MainTabView.swift",SW),
    ("VoiceKeyboard/Views/HomeView.swift",SW),
    ("VoiceKeyboard/Views/OnboardingView.swift",SW),
    ("VoiceKeyboard/Views/TestTranscriptionView.swift",SW),
    ("VoiceKeyboard/Views/SettingsView.swift",SW),
    ("VoiceKeyboard/Views/KeyboardSetupInstructionsView.swift",SW),
]
SH_FILES=[
    ("Shared/AppGroupStorage.swift",SW),
    ("Shared/TranscriptionEngine.swift",SW),
    ("Shared/AppleSpeechEngine.swift",SW),
    ("Shared/WhisperAPIEngine.swift",SW),
    ("Shared/TextCleanupEngines.swift",SW),
    ("Shared/TranscriptionManager.swift",SW),
]
KB_FILES=[
    ("KeyboardExtension/KeyboardViewController.swift",SW),
    ("KeyboardExtension/KeyboardView.swift",SW),
    ("KeyboardExtension/VoiceInputOverlay.swift",SW),
]
EXTRA=[
    ("KeyboardExtension/Info.plist",PL),
    ("Entitlements/VoiceKeyboard.entitlements",EN),
    ("Entitlements/KeyboardExtension.entitlements",EN),
]
ALL=APP_FILES+SH_FILES+KB_FILES+EXTRA
def FR(p): return U(f"fr.{p}")
def BF_A(p): return U(f"bfa.{p}")
def BF_K(p): return U(f"bfk.{p}")

# ── Settings ───────────────────────────────────────────────────────────────
APP_ID="com.voicekeyboard.app"; KB_ID="com.voicekeyboard.app.keyboard"
BASE={
    "ALWAYS_SEARCH_USER_PATHS":"NO","CLANG_ENABLE_MODULES":"YES",
    "CLANG_ENABLE_OBJC_ARC":"YES","CLANG_ENABLE_OBJC_WEAK":"YES",
    "CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING":"YES","CLANG_WARN_BOOL_CONVERSION":"YES",
    "CLANG_WARN_COMMA":"YES","CLANG_WARN_CONSTANT_CONVERSION":"YES",
    "CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS":"YES",
    "CLANG_WARN_DIRECT_OBJC_ISA_USAGE":"YES_ERROR",
    "CLANG_WARN_EMPTY_BODY":"YES","CLANG_WARN_ENUM_CONVERSION":"YES",
    "CLANG_WARN_INFINITE_RECURSION":"YES","CLANG_WARN_INT_CONVERSION":"YES",
    "CLANG_WARN_NON_LITERAL_NULL_CONVERSION":"YES",
    "CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF":"YES","CLANG_WARN_OBJC_LITERAL_CONVERSION":"YES",
    "CLANG_WARN_OBJC_ROOT_CLASS":"YES_ERROR","CLANG_WARN_RANGE_LOOP_ANALYSIS":"YES",
    "CLANG_WARN_STRICT_PROTOTYPES":"YES","CLANG_WARN_SUSPICIOUS_MOVE":"YES",
    "CLANG_WARN_UNREACHABLE_CODE":"YES","CLANG_WARN__DUPLICATE_METHOD_MATCH":"YES",
    "ENABLE_STRICT_OBJC_MSGSEND":"YES","GCC_C_LANGUAGE_STANDARD":"gnu17",
    "GCC_NO_COMMON_BLOCKS":"YES","GCC_WARN_64_TO_32_BIT_CONVERSION":"YES",
    "GCC_WARN_ABOUT_RETURN_TYPE":"YES_ERROR","GCC_WARN_UNDECLARED_SELECTOR":"YES",
    "GCC_WARN_UNINITIALIZED_AUTOS":"YES_AGGRESSIVE","GCC_WARN_UNUSED_FUNCTION":"YES",
    "GCC_WARN_UNUSED_VARIABLE":"YES","IPHONEOS_DEPLOYMENT_TARGET":"17.0",
    "MTL_FAST_MATH":"YES","SDKROOT":"iphoneos",
}
BASE_DBG={**BASE,"COPY_PHASE_STRIP":"NO","DEBUG_INFORMATION_FORMAT":"dwarf",
    "ENABLE_TESTABILITY":"YES","GCC_DYNAMIC_NO_PIC":"NO","GCC_OPTIMIZATION_LEVEL":"0",
    "GCC_PREPROCESSOR_DEFINITIONS":["DEBUG=1","$(inherited)"],
    "MTL_ENABLE_DEBUG_INFO":"INCLUDE_SOURCE","ONLY_ACTIVE_ARCH":"YES",
    "SWIFT_ACTIVE_COMPILATION_CONDITIONS":"DEBUG","SWIFT_OPTIMIZATION_LEVEL":"\"-Onone\"",}
BASE_REL={**BASE,"COPY_PHASE_STRIP":"NO","DEBUG_INFORMATION_FORMAT":"dwarf-with-dsym",
    "ENABLE_NS_ASSERTIONS":"NO","SWIFT_COMPILATION_MODE":"wholemodule",
    "SWIFT_OPTIMIZATION_LEVEL":"\"-O\"","VALIDATE_PRODUCT":"YES",}

COMMON={
    "CODE_SIGN_STYLE":"Automatic","CURRENT_PROJECT_VERSION":"1",
    "DEVELOPMENT_TEAM":"\"\"","MARKETING_VERSION":"1.0",
    "PRODUCT_NAME":"\"$(TARGET_NAME)\"","SWIFT_VERSION":"5.0","TARGETED_DEVICE_FAMILY":"\"1\"",
}
APP_EXTRA={
    "ASSETCATALOG_COMPILER_APPICON_NAME":"AppIcon",
    "CODE_SIGN_ENTITLEMENTS":"Entitlements/VoiceKeyboard.entitlements",
    "GENERATE_INFOPLIST_FILE":"YES",
    "INFOPLIST_KEY_CFBundleDisplayName":"\"VoiceKey\"",
    "INFOPLIST_KEY_NSMicrophoneUsageDescription":
        "\"AI Voice Keyboard uses the microphone to capture your voice for dictation.\"",
    "INFOPLIST_KEY_NSSpeechRecognitionUsageDescription":
        "\"AI Voice Keyboard uses speech recognition to convert your voice to text.\"",
    "INFOPLIST_KEY_UIApplicationSceneManifest_Generation":"YES",
    "INFOPLIST_KEY_UILaunchScreen_Generation":"YES",
    "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone":
        "\"UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight\"",
    "LD_RUNPATH_SEARCH_PATHS":["$(inherited)","@executable_path/Frameworks"],
    "PRODUCT_BUNDLE_IDENTIFIER":APP_ID,"SWIFT_EMIT_LOC_STRINGS":"YES",
}
KB_EXTRA={
    "CODE_SIGN_ENTITLEMENTS":"Entitlements/KeyboardExtension.entitlements",
    "INFOPLIST_FILE":"KeyboardExtension/Info.plist",
    "LD_RUNPATH_SEARCH_PATHS":["$(inherited)","@executable_path/Frameworks","@executable_path/../../Frameworks"],
    "PRODUCT_BUNDLE_IDENTIFIER":KB_ID,"SKIP_INSTALL":"YES",
}

def merge(*ds): 
    r={}
    for d in ds: r.update(d)
    return r

# ── Writer ─────────────────────────────────────────────────────────────────
sections={}
def add(sec,uid,comment,body): sections.setdefault(sec,[]).append((uid,comment,body))

def cfg_body(settings, name):
    lines=["\n\t\t\tisa = XCBuildConfiguration;","\t\t\tbuildSettings = {"]
    for k,v in settings.items():
        if isinstance(v,list):
            items=", ".join(f'"{i}"' if " " in str(i) else str(i) for i in v)
            lines.append(f"\t\t\t\t{k} = ({items}, );")
        else:
            lines.append(f"\t\t\t\t{k} = {v};")
    lines+=["}\t\t\t;",f"\t\t\tname = {name};","\t\t"]
    return "\n".join(lines)

def cfg_body(settings, name):
    out = "\n\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {\n"
    for k,v in settings.items():
        if isinstance(v,list):
            items = ", ".join(f'"{i}"' if (" " in str(i) or i=="$(inherited)") else str(i) for i in v)
            out += f"\t\t\t\t{k} = ({items}, );\n"
        else:
            out += f"\t\t\t\t{k} = {v};\n"
    out += f"\t\t\t}};\n\t\t\tname = {name};\n\t\t"
    return out

# File refs
for p,ft in ALL:
    n=Path(p).name
    add("PBXFileReference",FR(p),n,f" isa = PBXFileReference; lastKnownFileType = {ft}; path = {q(n)}; sourceTree = \"<group>\"; ")
add("PBXFileReference",APP_PROD,"VoiceKeyboard.app",
    " isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = VoiceKeyboard.app; sourceTree = BUILT_PRODUCTS_DIR; ")
add("PBXFileReference",KB_PROD,"KeyboardExtension.appex",
    " isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; includeInIndex = 0; path = KeyboardExtension.appex; sourceTree = BUILT_PRODUCTS_DIR; ")

# Build files - app sources
for p,_ in APP_FILES+SH_FILES:
    n=Path(p).name
    add("PBXBuildFile",BF_A(p),f"{n} in Sources",f" isa = PBXBuildFile; fileRef = {FR(p)} /* {n} */; ")
# Build files - kb sources
for p,_ in KB_FILES+SH_FILES:
    n=Path(p).name
    add("PBXBuildFile",BF_K(p),f"{n} in Sources",f" isa = PBXBuildFile; fileRef = {FR(p)} /* {n} */; ")
# KB Info.plist resource
add("PBXBuildFile",KB_INFO_BF,"Info.plist in Resources",
    f" isa = PBXBuildFile; fileRef = {FR('KeyboardExtension/Info.plist')} /* Info.plist */; ")
# Embed extension
add("PBXBuildFile",KB_EMBED_BF,"KeyboardExtension.appex in Embed Foundation Extensions",
    f" isa = PBXBuildFile; fileRef = {KB_PROD} /* KeyboardExtension.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; ")

# Container proxy & dependency
add("PBXContainerItemProxy",PROXY_ITEM,"PBXContainerItemProxy",
    f" isa = PBXContainerItemProxy; containerPortal = {PROJ} /* Project object */; proxyType = 1; remoteGlobalIDString = {KB_TGT}; remoteInfo = KeyboardExtension; ")
add("PBXTargetDependency",DEP_ITEM,"KeyboardExtension",
    f" isa = PBXTargetDependency; target = {KB_TGT} /* KeyboardExtension */; targetProxy = {PROXY_ITEM} /* PBXContainerItemProxy */; ")

# Copy phase
add("PBXCopyFilesBuildPhase",APP_COPY,"Embed Foundation Extensions",
    f" isa = PBXCopyFilesBuildPhase; buildActionMask = 2147483647; dstPath = \"\"; dstSubfolderSpec = 13; files = ({KB_EMBED_BF} /* KeyboardExtension.appex in Embed Foundation Extensions */, ); name = \"Embed Foundation Extensions\"; runOnlyForDeploymentPostprocessing = 0; ")

# Sources phases
app_bfs=", ".join(f"{BF_A(p)} /* {Path(p).name} in Sources */" for p,_ in APP_FILES+SH_FILES)
add("PBXSourcesBuildPhase",APP_SRC,"Sources",
    f" isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({app_bfs}, ); runOnlyForDeploymentPostprocessing = 0; ")
kb_bfs=", ".join(f"{BF_K(p)} /* {Path(p).name} in Sources */" for p,_ in KB_FILES+SH_FILES)
add("PBXSourcesBuildPhase",KB_SRC,"Sources",
    f" isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({kb_bfs}, ); runOnlyForDeploymentPostprocessing = 0; ")

# Resources phases
add("PBXResourcesBuildPhase",APP_RES,"Resources",
    " isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; ")
add("PBXResourcesBuildPhase",KB_RES,"Resources",
    f" isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({KB_INFO_BF} /* Info.plist in Resources */, ); runOnlyForDeploymentPostprocessing = 0; ")

# Frameworks phases (empty — system frameworks auto-link)
add("PBXFrameworksBuildPhase",APP_FWK,"Frameworks",
    " isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; ")
add("PBXFrameworksBuildPhase",KB_FWK,"Frameworks",
    " isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; ")

# Groups
def gc(paths_and_types): return ", ".join(f"{FR(p)} /* {Path(p).name} */" for p,_ in paths_and_types)
add("PBXGroup",GRP_APP_APP,"App",f" isa = PBXGroup; children = ({gc(APP_FILES[:1])}, ); path = App; sourceTree = \"<group>\"; ")
add("PBXGroup",GRP_APP_VIEWS,"Views",f" isa = PBXGroup; children = ({gc(APP_FILES[1:])}, ); path = Views; sourceTree = \"<group>\"; ")
add("PBXGroup",GRP_APP,"VoiceKeyboard",f" isa = PBXGroup; children = ({GRP_APP_APP} /* App */, {GRP_APP_VIEWS} /* Views */, ); path = VoiceKeyboard; sourceTree = \"<group>\"; ")
add("PBXGroup",GRP_KB,"KeyboardExtension",f" isa = PBXGroup; children = ({gc(KB_FILES+[('KeyboardExtension/Info.plist',PL)])}, ); path = KeyboardExtension; sourceTree = \"<group>\"; ")
add("PBXGroup",GRP_SHARED,"Shared",f" isa = PBXGroup; children = ({gc(SH_FILES)}, ); path = Shared; sourceTree = \"<group>\"; ")
add("PBXGroup",GRP_ENTITLE,"Entitlements",f" isa = PBXGroup; children = ({gc(EXTRA[1:])}, ); path = Entitlements; sourceTree = \"<group>\"; ")
add("PBXGroup",PRODUCTS_GRP,"Products",f" isa = PBXGroup; children = ({APP_PROD} /* VoiceKeyboard.app */, {KB_PROD} /* KeyboardExtension.appex */, ); name = Products; sourceTree = \"<group>\"; ")
add("PBXGroup",MAIN_GRP,"",f" isa = PBXGroup; children = ({GRP_APP} /* VoiceKeyboard */, {GRP_KB} /* KeyboardExtension */, {GRP_SHARED} /* Shared */, {GRP_ENTITLE} /* Entitlements */, {PRODUCTS_GRP} /* Products */, ); sourceTree = \"<group>\"; ")

# Targets
add("PBXNativeTarget",APP_TGT,"VoiceKeyboard",f"""
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {APP_CFGLIST} /* Build configuration list for PBXNativeTarget "VoiceKeyboard" */;
\t\t\tbuildPhases = ({APP_SRC} /* Sources */, {APP_RES} /* Resources */, {APP_FWK} /* Frameworks */, {APP_COPY} /* Embed Foundation Extensions */, );
\t\t\tbuildRules = ();
\t\t\tdependencies = ({DEP_ITEM} /* PBXTargetDependency */, );
\t\t\tname = VoiceKeyboard;
\t\t\tproductName = VoiceKeyboard;
\t\t\tproductReference = {APP_PROD} /* VoiceKeyboard.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t""")
add("PBXNativeTarget",KB_TGT,"KeyboardExtension",f"""
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {KB_CFGLIST} /* Build configuration list for PBXNativeTarget "KeyboardExtension" */;
\t\t\tbuildPhases = ({KB_SRC} /* Sources */, {KB_RES} /* Resources */, {KB_FWK} /* Frameworks */, );
\t\t\tbuildRules = ();
\t\t\tdependencies = ();
\t\t\tname = KeyboardExtension;
\t\t\tproductName = KeyboardExtension;
\t\t\tproductReference = {KB_PROD} /* KeyboardExtension.appex */;
\t\t\tproductType = "com.apple.product-type.app-extension";
\t\t""")

# Project object
add("PBXProject",PROJ,"Project object",f"""
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastUpgradeCheck = 1500;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{APP_TGT} = {{ CreatedOnToolsVersion = 15.0; }};
\t\t\t\t\t{KB_TGT} = {{ CreatedOnToolsVersion = 15.0; }};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {PROJ_CFGLIST} /* Build configuration list for PBXProject "VoiceKeyboard" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (en, Base, );
\t\t\tmainGroup = {MAIN_GRP};
\t\t\tproductRefGroup = {PRODUCTS_GRP} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = ({APP_TGT} /* VoiceKeyboard */, {KB_TGT} /* KeyboardExtension */, );
\t\t""")

# Build configurations
add("XCBuildConfiguration",PROJ_CFG_DBG,"Debug",cfg_body(BASE_DBG,"Debug"))
add("XCBuildConfiguration",PROJ_CFG_REL,"Release",cfg_body(BASE_REL,"Release"))
add("XCBuildConfiguration",APP_CFG_DBG,"Debug",cfg_body(merge(BASE_DBG,COMMON,APP_EXTRA),"Debug"))
add("XCBuildConfiguration",APP_CFG_REL,"Release",cfg_body(merge(BASE_REL,COMMON,APP_EXTRA),"Release"))
add("XCBuildConfiguration",KB_CFG_DBG,"Debug",cfg_body(merge(BASE_DBG,COMMON,KB_EXTRA),"Debug"))
add("XCBuildConfiguration",KB_CFG_REL,"Release",cfg_body(merge(BASE_REL,COMMON,KB_EXTRA),"Release"))

# Config lists
add("XCConfigurationList",PROJ_CFGLIST,'Build configuration list for PBXProject "VoiceKeyboard"',
    f' isa = XCConfigurationList; buildConfigurations = ({PROJ_CFG_DBG} /* Debug */, {PROJ_CFG_REL} /* Release */, ); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; ')
add("XCConfigurationList",APP_CFGLIST,'Build configuration list for PBXNativeTarget "VoiceKeyboard"',
    f' isa = XCConfigurationList; buildConfigurations = ({APP_CFG_DBG} /* Debug */, {APP_CFG_REL} /* Release */, ); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; ')
add("XCConfigurationList",KB_CFGLIST,'Build configuration list for PBXNativeTarget "KeyboardExtension"',
    f' isa = XCConfigurationList; buildConfigurations = ({KB_CFG_DBG} /* Debug */, {KB_CFG_REL} /* Release */, ); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; ')

# ── Render ─────────────────────────────────────────────────────────────────
out=["// !$*UTF8*$!","{","\tarchiveVersion = 1;","\tclasses = {","\t};",
     "\tobjectVersion = 56;","\tobjects = {",""]
for sec in sorted(sections):
    out.append(f"/* Begin {sec} section */")
    for uid,comment,body in sorted(sections[sec],key=lambda x:x[0]):
        out.append(f"\t\t{uid} /* {comment} */ = {{{body}}};")
    out.append(f"/* End {sec} section */\n")
out+=["\t};",f"\trootObject = {PROJ} /* Project object */;","}"]

dest=ROOT/"VoiceKeyboard.xcodeproj"
dest.mkdir(exist_ok=True)
(dest/"project.pbxproj").write_text("\n".join(out),encoding="utf-8")
print(f"✅  {dest}/project.pbxproj")
print(f"    Bundle IDs: {APP_ID}  /  {KB_ID}")
print(f"    Targets:    {APP_TGT}  {KB_TGT}")
