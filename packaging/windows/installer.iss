; MLiveMIX Windows installer (Inno Setup). Compiled in CI with:
;   iscc /DMyAppVersion=0.4.0 /DMyArtifactsDir=path\to\build\MLiveMIX_artefacts\Release packaging\windows\installer.iss
; MyArtifactsDir must contain VST3\MLiveMIX.vst3 and, optionally, AAX\MLiveMIX.aaxplugin.

#define MyAppName "MLiveMIX"
#ifndef MyAppVersion
  #define MyAppVersion "0.0.0"
#endif
#ifndef MyArtifactsDir
  #define MyArtifactsDir "..\..\build\MLiveMIX_artefacts\Release"
#endif
#ifndef MyOutputDir
  #define MyOutputDir "."
#endif

[Setup]
AppId={{B6B6E6D6-1F1A-4C0B-9A4E-7C3F9E3E9A11}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher=MLiveMIX
DefaultDirName={commoncf64}\MLiveMIX
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
DisableWelcomePage=no
OutputDir={#MyOutputDir}
OutputBaseFilename=MLiveMIX-{#MyAppVersion}-Windows-Setup
Compression=lzma2
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
WizardStyle=modern
UninstallDisplayName={#MyAppName}

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Types]
Name: "full"; Description: "Completo (VST3 + AAX)"; Languages: brazilianportuguese
Name: "full"; Description: "Full (VST3 + AAX)"; Languages: english
Name: "compact"; Description: "Somente VST3"; Languages: brazilianportuguese
Name: "compact"; Description: "VST3 only"; Languages: english
Name: "custom"; Description: "Personalizado"; Languages: brazilianportuguese; Flags: iscustom
Name: "custom"; Description: "Custom"; Languages: english; Flags: iscustom

[Components]
Name: "vst3"; Description: "VST3 (qualquer DAW no Windows)"; Types: full compact custom; Flags: fixed; Languages: brazilianportuguese
Name: "vst3"; Description: "VST3 (any DAW on Windows)"; Types: full compact custom; Flags: fixed; Languages: english
Name: "aax"; Description: "AAX (Pro Tools)"; Types: full custom

[Files]
Source: "{#MyArtifactsDir}\VST3\MLiveMIX.vst3\*"; DestDir: "{commoncf64}\VST3\MLiveMIX.vst3"; Flags: ignoreversion recursesubdirs createallsubdirs; Components: vst3
Source: "{#MyArtifactsDir}\AAX\MLiveMIX.aaxplugin\*"; DestDir: "{commoncf64}\Avid\Audio\Plug-Ins\MLiveMIX.aaxplugin"; Flags: ignoreversion recursesubdirs createallsubdirs; Components: aax

[Messages]
brazilianportuguese.WelcomeLabel2=Isto vai instalar o [name/ver] no seu computador.%n%nColoque o MLiveMIX no último slot do Master da sua DAW. O som da DAW não é alterado.
brazilianportuguese.FinishedLabel=A instalação do [name] terminou. Abra sua DAW (ou o Pro Tools Developer, se a opção AAX foi marcada) e procure por MLiveMIX.
