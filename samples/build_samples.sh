#!/bin/sh
set -e
cd "$(dirname "$0")/.."

GLSLC=glslc
CXXFLAGS="-std=c++20 -O2 -DNDEBUG -I src -I samples"
LDFLAGS="-lvulkan -lglfw"
if [ -n "$VULKAN_SDK" ]; then
    GLSLC="$VULKAN_SDK/bin/glslc"
    CXXFLAGS="$CXXFLAGS -I $VULKAN_SDK/include"
    LDFLAGS="-L $VULKAN_SDK/lib $LDFLAGS"
fi
GLSLC="$GLSLC -I src --target-env=vulkan1.3 -O"

REFLECT="${SPIRV_REFLECT:-libs/spirv-reflect}"
if [ ! -f "$REFLECT/spirv_reflect.c" ]; then
    echo "SPIRV-Reflect not found"
    exit 1
fi

CXX="${CXX:-c++}"
CC="${CC:-cc}"
OBJ=build/linux/Release/samples
OUT=bin/x64/Release
mkdir -p $OBJ $OUT/triangle $OUT/pathtracer $OUT/rt_gi

echo building triangle
$GLSLC samples/triangle/triangle.vert -o $OUT/triangle/triangle.vert.spv
$GLSLC samples/triangle/triangle.frag -o $OUT/triangle/triangle.frag.spv
$CXX $CXXFLAGS samples/triangle/main.cpp -o $OUT/triangle/triangle $LDFLAGS

echo building pathtracer
$GLSLC samples/pathtracer/pathtrace.comp -o $OUT/pathtracer/pathtrace.comp.spv
$GLSLC samples/pathtracer/tonemap.vert -o $OUT/pathtracer/tonemap.vert.spv
$GLSLC samples/pathtracer/tonemap.frag -o $OUT/pathtracer/tonemap.frag.spv
$CC -O2 -DNDEBUG -I "$REFLECT" -c "$REFLECT/spirv_reflect.c" -o $OBJ/spirv_reflect.o
$CXX $CXXFLAGS -DGFX_USE_SPIRV_REFLECT=1 -I "$REFLECT" samples/pathtracer/main.cpp $OBJ/spirv_reflect.o -o $OUT/pathtracer/pathtracer $LDFLAGS

echo building rt_gi
$GLSLC samples/rt_gi/trace.comp -o $OUT/rt_gi/trace.comp.spv
$GLSLC samples/rt_gi/temporal.comp -o $OUT/rt_gi/temporal.comp.spv
$GLSLC samples/rt_gi/svgf.comp -o $OUT/rt_gi/svgf.comp.spv
$GLSLC samples/rt_gi/fullscreen.vert -o $OUT/rt_gi/fullscreen.vert.spv
$GLSLC samples/rt_gi/composite.frag -o $OUT/rt_gi/composite.frag.spv
$CXX $CXXFLAGS -DGFX_USE_SPIRV_REFLECT=1 -I "$REFLECT" samples/rt_gi/main.cpp $OBJ/spirv_reflect.o -o $OUT/rt_gi/rt_gi $LDFLAGS

echo done
