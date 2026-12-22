# find_package(SDL2) for the device: SDL 2.0.7 headers and the device's own library.
set(PANDORY_SDK "/opt/pandorydx" CACHE PATH "pandorydx-toolchain checkout")
set(PANDORY_SDL2_INCLUDE "${PANDORY_SDK}/ports/.cache/inc207" CACHE PATH "folder with SDL2/SDL.h (2.0.7)")
set(_libs "${PANDORY_SDK}/libraries_from_pandoradx")
if(NOT EXISTS "${PANDORY_SDL2_INCLUDE}/SDL2/SDL.h")
	message(FATAL_ERROR "PANDORY_SDL2_INCLUDE must hold SDL2/SDL.h (SDL 2.0.7 headers)")
endif()
if(NOT TARGET SDL2::SDL2)
	add_library(SDL2::SDL2 SHARED IMPORTED)
	set_target_properties(SDL2::SDL2 PROPERTIES
		IMPORTED_LOCATION "${_libs}/libSDL2-2.0.so.0"
		IMPORTED_NO_SONAME FALSE
		IMPORTED_SONAME "libSDL2-2.0.so.0"
		INTERFACE_INCLUDE_DIRECTORIES "${PANDORY_SDL2_INCLUDE}/SDL2"
		INTERFACE_LINK_LIBRARIES "-Wl,-rpath-link,${_libs};-Wl,--allow-shlib-undefined;m;pthread")
endif()
set(SDL2_FOUND TRUE)
