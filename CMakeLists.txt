cmake_minimum_required(VERSION 3.22)

# macOS settings MUST come before project(): set afterwards, CMake ignores them and the plugin
# ends up requiring the macOS version of the build machine (it required macOS 15 in 0.1.0).
set(CMAKE_OSX_DEPLOYMENT_TARGET "10.13" CACHE STRING "Minimum macOS version")
set(CMAKE_OSX_ARCHITECTURES "arm64;x86_64" CACHE STRING "Universal binary (Apple Silicon + Intel)")

project(MLiveMIX VERSION 0.4.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# ---------------------------------------------------------------------------
# JUCE: downloaded automatically, or a local copy with -DMLIVEMIX_JUCE_DIR=/path/to/JUCE
# ---------------------------------------------------------------------------
set(MLIVEMIX_JUCE_DIR "" CACHE PATH "Path to a local JUCE checkout (optional)")

if(MLIVEMIX_JUCE_DIR)
    add_subdirectory(${MLIVEMIX_JUCE_DIR} ${CMAKE_BINARY_DIR}/JUCE EXCLUDE_FROM_ALL)
else()
    include(FetchContent)
    FetchContent_Declare(JUCE
        GIT_REPOSITORY https://github.com/juce-framework/JUCE.git
        GIT_TAG 8.0.15
        GIT_SHALLOW ON)
    FetchContent_MakeAvailable(JUCE)
endif()

# AAX: uses the SDK bundled inside JUCE by default. Point -DMLIVEMIX_AAX_SDK_PATH=/path/to/sdk
# at an official download from developer.avid.com/aax to use a newer SDK instead (useful right
# before a release, or for signing on your own machine with the PACE tools). Not downloaded or
# committed here: the AAX SDK is under Avid's own licence and is not ours to redistribute.
set(MLIVEMIX_AAX_SDK_PATH "" CACHE PATH "Path to an official AAX SDK download (optional)")
if(MLIVEMIX_AAX_SDK_PATH AND (APPLE OR WIN32))
    juce_set_aax_sdk_path("${MLIVEMIX_AAX_SDK_PATH}")
endif()

# The web page served to phones / browsers is embedded in the plugin
juce_add_binary_data(MLiveMixWeb SOURCES Web/index.html)

set(MLIVEMIX_FORMATS VST3 Standalone)
if(APPLE)
    list(APPEND MLIVEMIX_FORMATS AU)
endif()
# AAX (Pro Tools): macOS and Windows only. JUCE 8 bundles the AAX SDK (Avid: GPLv3 or Avid licence).
if(APPLE OR WIN32)
    list(APPEND MLIVEMIX_FORMATS AAX)
endif()

juce_add_plugin(MLiveMIX
    COMPANY_NAME "MLiveMIX"
    BUNDLE_ID "com.mlivemix.mlivemix"
    PLUGIN_MANUFACTURER_CODE Mlvm
    PLUGIN_CODE Mlv1
    PRODUCT_NAME "MLiveMIX"
    FORMATS ${MLIVEMIX_FORMATS}
    IS_SYNTH FALSE
    NEEDS_MIDI_INPUT FALSE
    NEEDS_MIDI_OUTPUT FALSE
    IS_MIDI_EFFECT FALSE
    EDITOR_WANTS_KEYBOARD_FOCUS FALSE
    COPY_PLUGIN_AFTER_BUILD FALSE
    VST3_CATEGORIES Fx Tools
    AAX_CATEGORY Effect
    AU_MAIN_TYPE kAudioUnitType_Effect)

set(MLIVEMIX_SOURCES
    Source/PluginProcessor.cpp
    Source/PluginEditor.cpp
    Source/net/WebSocket.cpp
    Source/net/StreamServer.cpp
    Source/net/NetUtil.cpp
    Source/net/RemoteLink.cpp
    Source/net/WsClient.cpp
    Source/net/WsClientWindows.cpp
    Source/ui/QrCodeComponent.cpp
    third_party/qrcodegen/qrcodegen.cpp)

# Remote listening (internet): the plugin connects out to this relay (see relay/).
# Default: the published relay. Override with -DMLIVEMIX_RELAY_URL=... (empty disables REMOTO).
set(MLIVEMIX_RELAY_URL "https://mlivemix-relay.mlivemix.workers.dev" CACHE STRING "Remote listening relay base URL")
message(STATUS "MLiveMIX relay: '${MLIVEMIX_RELAY_URL}'")

if(APPLE)
    # NSURLSessionWebSocketTask client (TLS by the system), compiled with ARC
    list(APPEND MLIVEMIX_SOURCES Source/net/WsClientApple.mm)
    set_source_files_properties(Source/net/WsClientApple.mm PROPERTIES COMPILE_FLAGS "-fobjc-arc")
endif()

target_sources(MLiveMIX PRIVATE ${MLIVEMIX_SOURCES})
target_include_directories(MLiveMIX PRIVATE Source third_party)

target_compile_definitions(MLiveMIX PUBLIC
    MLIVEMIX_RELAY_URL="${MLIVEMIX_RELAY_URL}"
    JUCE_WEB_BROWSER=0
    JUCE_USE_CURL=0
    JUCE_VST3_CAN_REPLACE_VST2=0
    JUCE_DISPLAY_SPLASH_SCREEN=0)

if(MSVC)
    target_compile_options(MLiveMIX PRIVATE /utf-8)
endif()
if(WIN32)
    target_link_libraries(MLiveMIX PRIVATE winhttp)
endif()

target_link_libraries(MLiveMIX
    PRIVATE
        MLiveMixWeb
        juce::juce_audio_utils
    PUBLIC
        juce::juce_recommended_config_flags
        juce::juce_recommended_lto_flags
        juce::juce_recommended_warning_flags)

# ---------------------------------------------------------------------------
# Tests:  cmake --build build --target MLiveMixTests
#   MLiveMixTests                 -> unit + integration tests
#   MLiveMixTests --serve 20 8800 -> serves a test tone for 20 s on port 8800 (browser test)
# ---------------------------------------------------------------------------
option(MLIVEMIX_BUILD_TESTS "Build the test runner" ON)

if(MLIVEMIX_BUILD_TESTS)
    juce_add_console_app(MLiveMixTests PRODUCT_NAME "MLiveMixTests")
    target_sources(MLiveMixTests PRIVATE Tests/MLiveMixTests.cpp ${MLIVEMIX_SOURCES})
    target_include_directories(MLiveMixTests PRIVATE Source third_party)
    target_compile_definitions(MLiveMixTests PRIVATE
        JucePlugin_Name="MLiveMIX"
        JucePlugin_VersionString="${PROJECT_VERSION}"
        MLIVEMIX_RELAY_URL="${MLIVEMIX_RELAY_URL}"
        JUCE_WEB_BROWSER=0
        JUCE_USE_CURL=0
        JUCE_STANDALONE_APPLICATION=1)
    if(MSVC)
        target_compile_options(MLiveMixTests PRIVATE /utf-8)
    endif()
    if(WIN32)
        target_link_libraries(MLiveMixTests PRIVATE winhttp)
    endif()
    target_link_libraries(MLiveMixTests PRIVATE
        MLiveMixWeb
        juce::juce_audio_utils
        juce::juce_recommended_config_flags
        juce::juce_recommended_warning_flags)

    # Loads the INSTALLED plugin like a DAW does (VST3, and AU on macOS)
    juce_add_console_app(MLiveMixPluginLoadTest PRODUCT_NAME "MLiveMixPluginLoadTest")
    target_sources(MLiveMixPluginLoadTest PRIVATE Tests/PluginLoadTest.cpp)
    target_compile_definitions(MLiveMixPluginLoadTest PRIVATE
        JUCE_PLUGINHOST_VST3=1
        JUCE_PLUGINHOST_AU=1
        JUCE_WEB_BROWSER=0
        JUCE_USE_CURL=0)
    target_link_libraries(MLiveMixPluginLoadTest PRIVATE
        juce::juce_audio_utils
        juce::juce_recommended_config_flags)
endif()
