cmake_minimum_required (VERSION 3.17)

set(CMAKE_MODULE_PATH ${CMAKE_MODULE_PATH} "${CMAKE_SOURCE_DIR}/cmake/")
set(DIR_COMMON_OUTPUT 
	${CMAKE_SOURCE_DIR}/build/bin/${CMAKE_BUILD_TYPE}
)

include(CompilerRuntime)
include(VcpkgIntegration)
project(xash-ms LANGUAGES CXX)
include(PlatformNaming)

list(APPEND FILE_SOURCES 
	"sources/application.cpp"
	"sources/main.cpp"
	"sources/timer.cpp"
	"sources/utils.cpp"
	"sources/socket.cpp"
	"sources/config_manager.cpp"
	"sources/config_data.cpp"
	"sources/server_list.cpp"
	"sources/server_entry.cpp"
	"sources/event_loop.cpp"
	"sources/libevent_wrappers.cpp"
	"sources/net_address.cpp"
	"sources/version_info.cpp"
	"sources/infostring_data.cpp"
	"sources/request_handler.cpp"
	"sources/binary_input_stream.cpp"
	"sources/binary_output_stream.cpp"
	"sources/admin_command_handler.cpp"
	"sources/packet_types/client_query_request.cpp"
	"sources/packet_types/client_query_response.cpp"
	"sources/packet_types/server_challenge_request.cpp"
	"sources/packet_types/server_challenge_response.cpp"
	"sources/packet_types/server_append_request.cpp"
	"sources/packet_types/server_nat_announce.cpp"
	"sources/packet_types/admin_challenge_response.cpp"
	"sources/packet_types/admin_command_request.cpp"
)

add_executable(${PROJECT_NAME} ${FILE_SOURCES})
target_include_directories(${PROJECT_NAME} PRIVATE 
	"sources"
	"sources/packet_types"
	${CMAKE_BINARY_DIR}/autogen
)

if(MSVC)
	target_compile_definitions(${PROJECT_NAME} PRIVATE
		_CRT_SECURE_NO_WARNINGS=1 # disable CRT warnings
	)

	# debug mode compiler flags
	target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Debug>:/Od>) # disable optimizing at all
	# enable "Edit and Continue" MSVC feature
	target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Debug>:/ZI>) 
	target_link_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Debug>:
		/INCREMENTAL 
		/SAFESEH:NO
	>)

	# release mode compiler flags
	target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:/GL>) # enable whole program optimization
	target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:/O2>) # enable optimizing to maximize perfomance
else()
endif()

# enable static runtime linking
set_compiler_runtime(${PROJECT_NAME} STATIC)

# link dependency libraries
find_package(fmt CONFIG REQUIRED)
target_link_libraries(${PROJECT_NAME} PRIVATE fmt::fmt)

find_package(scn CONFIG REQUIRED)
target_link_libraries(${PROJECT_NAME} PRIVATE scn::scn)

find_package(argparse CONFIG REQUIRED)
target_link_libraries(${PROJECT_NAME} PRIVATE argparse::argparse)

find_package(Libevent CONFIG REQUIRED)
target_link_libraries(${PROJECT_NAME} PRIVATE libevent::core libevent::extra)

find_package(RapidJSON CONFIG REQUIRED)
target_link_libraries(${PROJECT_NAME} PRIVATE rapidjson)

find_package(cryptopp CONFIG REQUIRED)
target_link_libraries(${PROJECT_NAME} PRIVATE cryptopp::cryptopp)

if(BUILD_WIN32)
	target_link_libraries(${PROJECT_NAME} PRIVATE ws2_32)
endif()

find_package(Git QUIET)

set(VCS_AUTOGEN_DIR ${CMAKE_BINARY_DIR}/autogen)
set(VCS_GENERATED_HEADER ${VCS_AUTOGEN_DIR}/build_info_vcs.h)
file(MAKE_DIRECTORY ${VCS_AUTOGEN_DIR})

add_custom_target(vcs-version-autogen
	ALL
	BYPRODUCTS "{VCS_GENERATED_HEADER}"
	COMMAND ${CMAKE_COMMAND}
		-DGIT_EXECUTABLE=${GIT_EXECUTABLE}
		-DSOURCE_DIR=${CMAKE_SOURCE_DIR}
		-DOUTPUT_DIR=${VCS_AUTOGEN_DIR}
		-DOUTPUT_FILE=${VCS_GENERATED_HEADER}
		-P ${CMAKE_SOURCE_DIR}/cmake/GitVersion.cmake
	WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
	COMMENT "Generating version info header"
	VERBATIM
)

add_dependencies(${PROJECT_NAME} vcs-version-autogen)

set_target_properties(${PROJECT_NAME} PROPERTIES
    ARCHIVE_OUTPUT_DIRECTORY ${DIR_COMMON_OUTPUT}
    LIBRARY_OUTPUT_DIRECTORY ${DIR_COMMON_OUTPUT}
    RUNTIME_OUTPUT_DIRECTORY ${DIR_COMMON_OUTPUT}
)

set_target_properties(${PROJECT_NAME} PROPERTIES
	CXX_STANDARD 17
    CXX_STANDARD_REQUIRED YES
    CXX_EXTENSIONS NO
)

# copy compiled binaries to install directory
install(TARGETS ${PROJECT_NAME}
	DESTINATION "${CMAKE_INSTALL_PREFIX}"
	PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE
	    GROUP_READ GROUP_EXECUTE
		WORLD_READ WORLD_EXECUTE 
)
