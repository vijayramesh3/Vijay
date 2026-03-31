#!/usr/bin/env python3
"""
Generate VoiceKeyboard.xcodeproj/project.pbxproj for the AI Voice Keyboard project.
Produces a valid Xcode 15 project targeting iOS 17, with:
  - VoiceKeyboard (iOS App target)
  - KeyboardExtension (App Extension target, embedded in the app)
  - Shared source files added to both targets
  - Automatic code signing (user selects team in Xcode)
"""

import hashlib, os, sys, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# ── Config ─────────────────────────────────────────────────────────────────────
BUNDLE_ID_APP  = "com.voicekeyboard.app"
BUNDLE_ID_KB   = "com.voicekeyboard.app.keyboard"
APP_GROUP_ID   = "group.com.voicekeyboard.app"
PRODUCT_NAME   = "VoiceKeyboard"
KB_NAME        = "KeyboardExtension"
DEPLOY_TARGET  = "17.0"
SWIFT_VERSION  = "5.0"
XCODE_COMPAT   = "Xcode 14.0"
LAST_UPGRADE   = "1500"

# ── UUID helpers ───────────────────────────────────────────────────────────────
def U(seed: str) -> str:
    """Deterministic 24-char uppercase hex UUID from seed."""
    return hashlib.sha256(seed.encode()).hexdigest()[:24].upper()

# ── All source file paths (relative to repo root) ──────────────────────────────
APP_SOURCES = [
    "VoiceKeyboard/App/VoiceKeyboardApp.swift",
    "VoiceKeyboard/Views/MainTabView.swift",
    "VoiceKeyboard/Views/HomeView.swift",
    "VoiceKeyboard/Views/OnboardingView.swift",
    "VoiceKeyboard/Views/TestTranscriptionView.swift",
    "VoiceKeyboard/Views/SettingsView.swift",
    "VoiceKeyboard/Views/KeyboardSetupInstructionsView.swift",
]

SHARED_SOURCES = [
    "Shared/AppGroupStorage.swift",
    "Shared/TranscriptionEngine.swift",
    "Shared/AppleSpeechEngine.swift",
    "Shared/WhisperAPIEngine.swift",
    "Shared/TextCleanupEngines.swift",
    "Shared/TranscriptionManager.swift",
]

KB_SOURCES = [
    "KeyboardExtension/KeyboardViewController.swift",
    "KeyboardExtension/KeyboardView.swift",
    "KeyboardExtension/VoiceInputOverlay.swift",
]

# ── UUIDs ──────────────────────────────────────────────────────────────────────
PROJ          = U("project.root")
MAIN_GRP      = U("group.main")
PRODUCTS_GRP  = U("group.products")
PROJ_CFG_LIST = U("proj.cfgList")
PROJ_DBG      = U("proj.debug")
PROJ_REL      = U("proj.release")

APP_TGT       = U("app.target")
APP_CFG_LIST  = U("app.cfgList")
APP_DBG       = U("app.debug")
APP_REL       = U("app.release")
APP_SOURCES_P = U("app.sourcesPhase")
APP_RES_P     = U("app.resourcesPhase")
APP_FWK_P     = U("app.frameworksPhase")
APP_COPY_P    = U("app.copyPhase")
APP_PRODUCT   = U("app.productRef")

KB_TGT        = U("kb.target")
KB_CFG_LIST   = U("kb.cfgList")
KB_DBG        = U("kb.debug")
KB_REL        = U("kb.release")
KB_SOURCES_P  = U("kb.sourcesPhase")
KB_RES_P      = U("kb.resourcesPhase")
KB_FWK_P      = U("kb.frameworksPhase")
KB_PRODUCT    = U("kb.productRef")

DEP_ITEM      = U("dep.item")
PROXY_ITEM    = U("dep.proxy")
EMBED_BFILE   = U("bfile.embed.keyboard")

GRP_APP       = U("grp.voicekeyboard")
GRP_APP_APP   = U("grp.voicekeyboard.app")
GRP_APP_VIEWS = U("grp.voicekeyboard.views")
GRP_APP_RES   = U("grp.voicekeyboard.resources")
GRP_KB        = U("grp.keyboard")
GRP_SHARED    = U("grp.shared")
GRP_ENTITLE   = U("grp.entitlements")

FREF_KB_PLIST    = U("fref.KeyboardExtension/Info.plist")
FREF_APP_ENTITLE = U("fref.Entitlements/VoiceKeyboard.entitlements")
FREF_KB_ENTITLE  = U("fref.Entitlements/KeyboardExtension.entitlements")

# Per-file references and build files
def fref(path): return U(f"fref.{path}")
def bfile_app(path): return U(f"bfile.app.{path}")
def bfile_kb(path): return U(f"bfile.kb.{path}")

# ── pbxproj string builder ─────────────────────────────────────────────────────
def q(s):
    """Quote a string for pbxproj if it contains special characters."""
    if re.match(r'^[A-Za-z0-9_.$/\-]+$', str(s)):
        return str(s)
    return f'"{s}"'

lines = []

def w(*args):
    lines.append(" ".join(str(a) for a in args))

def section(name):
    w(f"\n/* Begin {name} section */")

def end_section(name):
    w(f"/* End {name} section */")

def file_type(path):
    if path.endswith('.swift'):       return 'sourcecode.swift'
    if path.endswith('.plist'):       return 'text.plist.xml'
    if path.endswith('.entitlements'): return 'text.plist.entitlements'
    return 'file'

def last_component(path):
    return path.split('/')[-1]

# ── Generate pbxproj ───────────────────────────────────────────────────────────
w("// !$*UTF8*$!")
w("{")
w("    archiveVersion = 1;")
w("    classes = {")
w("    };")
w("    objectVersion = 56;")
w("    objects = {")
w("")

# ── PBXBuildFile ───────────────────────────────────────────────────────────────
section("PBXBuildFile")

for p in APP_SOURCES + SHARED_SOURCES:
    name = last_component(p)
    w(f"\t\t{bfile_app(p)} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {fref(p)} /* {name} */; }};")

for p in KB_SOURCES + SHARED_SOURCES:
    name = last_component(p)
    w(f"\t\t{bfile_kb(p)} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {fref(p)} /* {name} */; }};")

# KB info.plist as resource
w(f"\t\t{U('bfile.kb.plist')} /* Info.plist in Resources */ = {{isa = PBXBuildFile; fileRef = {FREF_KB_PLIST} /* Info.plist */; }};")

# Embed extension in app
w(f"\t\t{EMBED_BFILE} /* {KB_NAME}.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {KB_PRODUCT} /* {KB_NAME}.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};")

end_section("PBXBuildFile")

# ── PBXContainerItemProxy ──────────────────────────────────────────────────────
section("PBXContainerItemProxy")
w(f"""\t\t{PROXY_ITEM} /* PBXContainerItemProxy */ = {{
\t\t\tisa = PBXContainerItemProxy;
\t\t\tcontainerPortal = {PROJ} /* Project object */;
\t\t\tproxyType = 1;
\t\t\tremoteGlobalIDString = {KB_TGT};
\t\t\tremoteInfo = {KB_NAME};
\t\t}};""")
end_section("PBXContainerItemProxy")

# ── PBXCopyFilesBuildPhase ─────────────────────────────────────────────────────
section("PBXCopyFilesBuildPhase")
w(f"""\t\t{APP_COPY_P} /* Embed Foundation Extensions */ = {{
\t\t\tisa = PBXCopyFilesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tdstPath = "";
\t\t\tdstSubfolderSpec = 13;
\t\t\tfiles = (
\t\t\t\t{EMBED_BFILE} /* {KB_NAME}.appex in Embed Foundation Extensions */,
\t\t\t);
\t\t\tname = "Embed Foundation Extensions";
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
end_section("PBXCopyFilesBuildPhase")

# ── PBXFileReference ───────────────────────────────────────────────────────────
section("PBXFileReference")

# Product refs
w(f"\t\t{APP_PRODUCT} /* {PRODUCT_NAME}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {PRODUCT_NAME}.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
w(f"\t\t{KB_PRODUCT} /* {KB_NAME}.appex */ = {{isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; includeInIndex = 0; path = {KB_NAME}.appex; sourceTree = BUILT_PRODUCTS_DIR; }};")

# Source files
for p in APP_SOURCES + SHARED_SOURCES + KB_SOURCES:
    name = last_component(p)
    ft   = file_type(p)
    w(f"\t\t{fref(p)} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ft}; path = {q(name)}; sourceTree = \"<group>\"; }};")

# KB Info.plist
w(f"\t\t{FREF_KB_PLIST} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};")

# Entitlements
w(f"\t\t{FREF_APP_ENTITLE} /* VoiceKeyboard.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = VoiceKeyboard.entitlements; sourceTree = \"<group>\"; }};")
w(f"\t\t{FREF_KB_ENTITLE} /* KeyboardExtension.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = KeyboardExtension.entitlements; sourceTree = \"<group>\"; }};")

end_section("PBXFileReference")

# ── PBXFrameworksBuildPhase ────────────────────────────────────────────────────
# Swift auto-links system frameworks; no explicit entries needed.
section("PBXFrameworksBuildPhase")
for uuid, name in [(APP_FWK_P, PRODUCT_NAME), (KB_FWK_P, KB_NAME)]:
    w(f"""\t\t{uuid} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
end_section("PBXFrameworksBuildPhase")

# ── PBXGroup ───────────────────────────────────────────────────────────────────
section("PBXGroup")

# Root group
w(f"""\t\t{MAIN_GRP} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{GRP_APP} /* VoiceKeyboard */,
\t\t\t\t{GRP_KB} /* KeyboardExtension */,
\t\t\t\t{GRP_SHARED} /* Shared */,
\t\t\t\t{GRP_ENTITLE} /* Entitlements */,
\t\t\t\t{PRODUCTS_GRP} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};""")

# Products group
w(f"""\t\t{PRODUCTS_GRP} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{APP_PRODUCT} /* {PRODUCT_NAME}.app */,
\t\t\t\t{KB_PRODUCT} /* {KB_NAME}.appex */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};""")

# VoiceKeyboard group
app_app_children  = "\n".join(f"\t\t\t\t{fref(p)} /* {last_component(p)} */," for p in APP_SOURCES if '/App/' in p)
app_view_children = "\n".join(f"\t\t\t\t{fref(p)} /* {last_component(p)} */," for p in APP_SOURCES if '/Views/' in p)

w(f"""\t\t{GRP_APP} /* VoiceKeyboard */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{GRP_APP_APP} /* App */,
\t\t\t\t{GRP_APP_VIEWS} /* Views */,
\t\t\t);
\t\t\tname = VoiceKeyboard;
\t\t\tpath = VoiceKeyboard;
\t\t\tsourceTree = "<group>";
\t\t}};""")

w(f"""\t\t{GRP_APP_APP} /* App */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{app_app_children}
\t\t\t);
\t\t\tname = App;
\t\t\tpath = App;
\t\t\tsourceTree = "<group>";
\t\t}};""")

w(f"""\t\t{GRP_APP_VIEWS} /* Views */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{app_view_children}
\t\t\t);
\t\t\tname = Views;
\t\t\tpath = Views;
\t\t\tsourceTree = "<group>";
\t\t}};""")

# KeyboardExtension group
kb_children = "\n".join(f"\t\t\t\t{fref(p)} /* {last_component(p)} */," for p in KB_SOURCES)
w(f"""\t\t{GRP_KB} /* KeyboardExtension */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{kb_children}
\t\t\t\t{FREF_KB_PLIST} /* Info.plist */,
\t\t\t);
\t\t\tname = KeyboardExtension;
\t\t\tpath = KeyboardExtension;
\t\t\tsourceTree = "<group>";
\t\t}};""")

# Shared group
shared_children = "\n".join(f"\t\t\t\t{fref(p)} /* {last_component(p)} */," for p in SHARED_SOURCES)
w(f"""\t\t{GRP_SHARED} /* Shared */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{shared_children}
\t\t\t);
\t\t\tname = Shared;
\t\t\tpath = Shared;
\t\t\tsourceTree = "<group>";
\t\t}};""")

# Entitlements group
w(f"""\t\t{GRP_ENTITLE} /* Entitlements */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{FREF_APP_ENTITLE} /* VoiceKeyboard.entitlements */,
\t\t\t\t{FREF_KB_ENTITLE} /* KeyboardExtension.entitlements */,
\t\t\t);
\t\t\tname = Entitlements;
\t\t\tpath = Entitlements;
\t\t\tsourceTree = "<group>";
\t\t}};""")

end_section("PBXGroup")

# ── PBXNativeTarget ────────────────────────────────────────────────────────────
section("PBXNativeTarget")

w(f"""\t\t{APP_TGT} /* {PRODUCT_NAME} */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {APP_CFG_LIST} /* Build configuration list for PBXNativeTarget "{PRODUCT_NAME}" */;
\t\t\tbuildPhases = (
\t\t\t\t{APP_SOURCES_P} /* Sources */,
\t\t\t\t{APP_RES_P} /* Resources */,
\t\t\t\t{APP_FWK_P} /* Frameworks */,
\t\t\t\t{APP_COPY_P} /* Embed Foundation Extensions */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t\t{DEP_ITEM} /* PBXTargetDependency */,
\t\t\t);
\t\t\tname = {PRODUCT_NAME};
\t\t\tproductName = {PRODUCT_NAME};
\t\t\tproductReference = {APP_PRODUCT} /* {PRODUCT_NAME}.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};""")

w(f"""\t\t{KB_TGT} /* {KB_NAME} */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {KB_CFG_LIST} /* Build configuration list for PBXNativeTarget "{KB_NAME}" */;
\t\t\tbuildPhases = (
\t\t\t\t{KB_SOURCES_P} /* Sources */,
\t\t\t\t{KB_RES_P} /* Resources */,
\t\t\t\t{KB_FWK_P} /* Frameworks */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = {KB_NAME};
\t\t\tproductName = {KB_NAME};
\t\t\tproductReference = {KB_PRODUCT} /* {KB_NAME}.appex */;
\t\t\tproductType = "com.apple.product-type.app-extension";
\t\t}};""")

end_section("PBXNativeTarget")

# ── PBXProject ─────────────────────────────────────────────────────────────────
section("PBXProject")
w(f"""\t\t{PROJ} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastUpgradeCheck = {LAST_UPGRADE};
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{APP_TGT} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;
\t\t\t\t\t}};
\t\t\t\t\t{KB_TGT} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;
\t\t\t\t\t\tSystemCapabilities = {{
\t\t\t\t\t\t\tcom.apple.ApplicationGroups.iOS = {{
\t\t\t\t\t\t\t\tenabled = 1;
\t\t\t\t\t\t\t}};
\t\t\t\t\t\t}};
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {PROJ_CFG_LIST} /* Build configuration list for PBXProject "{PRODUCT_NAME}" */;
\t\t\tcompatibilityVersion = "{XCODE_COMPAT}";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {MAIN_GRP};
\t\t\tproductRefGroup = {PRODUCTS_GRP} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{APP_TGT} /* {PRODUCT_NAME} */,
\t\t\t\t{KB_TGT} /* {KB_NAME} */,
\t\t\t);
\t\t}};""")
end_section("PBXProject")

# ── PBXResourcesBuildPhase ─────────────────────────────────────────────────────
section("PBXResourcesBuildPhase")

# App has no explicit resources (Info.plist is generated via build settings)
w(f"""\t\t{APP_RES_P} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")

# Keyboard extension has Info.plist as a resource
w(f"""\t\t{KB_RES_P} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{U('bfile.kb.plist')} /* Info.plist in Resources */,
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")

end_section("PBXResourcesBuildPhase")

# ── PBXSourcesBuildPhase ───────────────────────────────────────────────────────
section("PBXSourcesBuildPhase")

app_build_files = "\n".join(
    f"\t\t\t\t{bfile_app(p)} /* {last_component(p)} in Sources */,"
    for p in APP_SOURCES + SHARED_SOURCES
)
w(f"""\t\t{APP_SOURCES_P} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{app_build_files}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")

kb_build_files = "\n".join(
    f"\t\t\t\t{bfile_kb(p)} /* {last_component(p)} in Sources */,"
    for p in KB_SOURCES + SHARED_SOURCES
)
w(f"""\t\t{KB_SOURCES_P} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{kb_build_files}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")

end_section("PBXSourcesBuildPhase")

# ── PBXTargetDependency ────────────────────────────────────────────────────────
section("PBXTargetDependency")
w(f"""\t\t{DEP_ITEM} /* PBXTargetDependency */ = {{
\t\t\tisa = PBXTargetDependency;
\t\t\ttarget = {KB_TGT} /* {KB_NAME} */;
\t\t\ttargetProxy = {PROXY_ITEM} /* PBXContainerItemProxy */;
\t\t}};""")
end_section("PBXTargetDependency")

# ── XCBuildConfiguration ───────────────────────────────────────────────────────
section("XCBuildConfiguration")

# Project-level base settings (shared by all targets via inheritance)
PROJ_BASE = f"""
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\t\tCLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
\t\t\t\tCLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;
\t\t\t\tCLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_COMMA = YES;
\t\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
\t\t\t\tCLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
\t\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;
\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;
\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
\t\t\t\tCLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
\t\t\t\tCLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
\t\t\t\tCLANG_WARN_STRICT_PROTOTYPES = YES;
\t\t\t\tCLANG_WARN_SUSPICIOUS_MOVE = YES;
\t\t\t\tCLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\t\tCLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tGCC_WARN_64_TO_32_BIT_CONVERSION = YES;
\t\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
\t\t\t\tGCC_WARN_UNDECLARED_SELECTOR = YES;
\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = {DEPLOY_TARGET};
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_VERSION = {SWIFT_VERSION};"""

w(f"""\t\t{PROJ_DBG} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{{PROJ_BASE}
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (
\t\t\t\t\t"DEBUG=1",
\t\t\t\t\t"$(inherited)",
\t\t\t\t);
\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};""")

w(f"""\t\t{PROJ_REL} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{{PROJ_BASE}
\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";
\t\t\t\tVALIDATE_PRODUCT = YES;
\t\t\t}};
\t\t\tname = Release;
\t\t}};""")

# App target configs
APP_BASE = f"""
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = Entitlements/VoiceKeyboard.entitlements;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_KEY_NSMicrophoneUsageDescription = "AI Voice Keyboard uses the microphone to capture your voice for dictation.";
\t\t\t\tINFOPLIST_KEY_NSSpeechRecognitionUsageDescription = "AI Voice Keyboard uses speech recognition to convert your voice to text.";
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight";
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = {DEPLOY_TARGET};
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID_APP};
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = {SWIFT_VERSION};
\t\t\t\tTARGETED_DEVICE_FAMILY = 1;"""

w(f"""\t\t{APP_DBG} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{{APP_BASE}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};""")

w(f"""\t\t{APP_REL} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{{APP_BASE}
\t\t\t}};
\t\t\tname = Release;
\t\t}};""")

# Keyboard extension configs
KB_BASE = f"""
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = Entitlements/KeyboardExtension.entitlements;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tINFOPLIST_FILE = KeyboardExtension/Info.plist;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = {DEPLOY_TARGET};
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID_KB};
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSKIP_INSTALL = YES;
\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = {SWIFT_VERSION};
\t\t\t\tTARGETED_DEVICE_FAMILY = 1;"""

w(f"""\t\t{KB_DBG} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{{KB_BASE}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};""")

w(f"""\t\t{KB_REL} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{{KB_BASE}
\t\t\t}};
\t\t\tname = Release;
\t\t}};""")

end_section("XCBuildConfiguration")

# ── XCConfigurationList ────────────────────────────────────────────────────────
section("XCConfigurationList")

w(f"""\t\t{PROJ_CFG_LIST} /* Build configuration list for PBXProject "{PRODUCT_NAME}" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{PROJ_DBG} /* Debug */,
\t\t\t\t{PROJ_REL} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};""")

w(f"""\t\t{APP_CFG_LIST} /* Build configuration list for PBXNativeTarget "{PRODUCT_NAME}" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{APP_DBG} /* Debug */,
\t\t\t\t{APP_REL} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};""")

w(f"""\t\t{KB_CFG_LIST} /* Build configuration list for PBXNativeTarget "{KB_NAME}" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{KB_DBG} /* Debug */,
\t\t\t\t{KB_REL} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};""")

end_section("XCConfigurationList")

# ── Close objects and root ─────────────────────────────────────────────────────
w("\t};")
w(f"\trootObject = {PROJ} /* Project object */;")
w("}")

# ── Write output ───────────────────────────────────────────────────────────────
out_dir = ROOT / "VoiceKeyboard.xcodeproj"
out_dir.mkdir(exist_ok=True)
out_path = out_dir / "project.pbxproj"

content = "\n".join(lines)
out_path.write_text(content, encoding="utf-8")
print(f"✅  Wrote {out_path}")
print(f"    {len(lines)} lines, {len(content)} bytes")

# Also write xcworkspace so Xcode opens cleanly
ws_dir = ROOT / "VoiceKeyboard.xcodeproj" / "project.xcworkspace"
ws_dir.mkdir(exist_ok=True)
ws_data = """<?xml version="1.0" encoding="UTF-8"?>
<Workspace version = "1.0">
   <FileRef location = "self:">
   </FileRef>
</Workspace>
"""
(ws_dir / "contents.xcworkspacedata").write_text(ws_data)
print(f"✅  Wrote xcworkspace")
