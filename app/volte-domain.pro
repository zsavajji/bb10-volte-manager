# A shared object, the bar's Qnx/Cascades entry point: the launcher's /bin/cascades, which already holds
# Cascades and Qt, loads it and calls its exported main().
# plugin: one file, no version links. -Bsymbolic: our symbols bind to our own definitions in that process.
TEMPLATE = lib
TARGET = volte-domain
CONFIG += qt warn_on release plugin
QMAKE_LFLAGS += -Wl,-Bsymbolic
QT += declarative
LIBS += -lbbcascades -lbbdevice -lbbsystem -lbb -lbbutilityi18n
QMAKE_LFLAGS += -Wl,-rpath-link,$${QNX_DIR}/$${QNX_CPUDIR}/usr/lib/qt4/lib
QMAKE_CXXFLAGS += -Wno-psabi
# gcc 4.8.3 with gnu++11: compiled by 4.8.3's _cpp variant with
# Dinkumware's headers and linked against 4.6.3's Dinkumware libcpp.so.4, the one Qt and Cascades load.
QMAKE_CC = qcc -V4.8.3,gcc_ntoarmv7le
QMAKE_CXX = qcc -V4.8.3,gcc_ntoarmv7le_cpp
QMAKE_LINK = $$QMAKE_CXX
QMAKE_LINK_SHLIB = $$QMAKE_CXX
QMAKE_LINK_C = $$QMAKE_CC
QMAKE_LINK_C_SHLIB = $$QMAKE_CC
QMAKE_CXXFLAGS += -std=gnu++11
LIBS += -L$$(QNX_TARGET)/armle-v7/lib/gcc/4.6.3 -lcpp

SOURCES += src/main.cpp src/VolteSettings.cpp src/AddonSetup.cpp
HEADERS += src/VolteSettings.h src/AddonSetup.h

DESTDIR = app
OBJECTS_DIR = obj
MOC_DIR = moc
