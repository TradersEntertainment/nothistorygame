#!/bin/bash
# geliştirme derlemesi: paralel, yalnız değişen
S=/tmp/claude-0/s/759067349743/scratchpad; K=${KOKU:-/home/user/nothistorygame}; C=$S/gdcpp/godot-cpp-godot-4.4.1-stable
O=${CIK:-$S/derleme}; mkdir -p $O; U=${URETIM:-$S/uretim}
FL="-std=c++17 -O2 -fPIC -fno-exceptions -fno-math-errno -fvisibility=hidden -ffp-contract=off -fno-strict-aliasing -fno-stack-protector -fno-stack-clash-protection -fcf-protection=none -fno-plt -w -DLINUX_ENABLED -DUNIX_ENABLED -DTHREADS_ENABLED -DNDEBUG -DGDEXTENSION -I$K/tools/hiz/src -I$U -I$C/gdextension -I$C/include -I$C/gen/include $EK"
cat > $O/Makefile <<M
SRC := \$(wildcard $K/tools/hiz/src/*.cpp) \$(wildcard $U/*.cpp)
OBJ := \$(addprefix $O/,\$(notdir \$(SRC:.cpp=.o)))
VPATH := $K/tools/hiz/src:$U
$O/libhiz.so: \$(OBJ)
	g++ -shared -o \$@ \$^ $C/bin/libgodot-cpp.linux.template_release.x86_64.a -Wl,--gc-sections
$O/%.o: %.cpp
	g++ $FL -MMD -c \$< -o \$@
-include \$(OBJ:.o=.d)
M
make -k -j${J:-3} -f $O/Makefile $O/libhiz.so
