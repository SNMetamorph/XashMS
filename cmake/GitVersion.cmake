# Generates header file with VCS info obtained from Git.
# Invoked at build time by the custom target.
# The output file is only rewritten when its content changes, to avoid
# forcing recompilation on every build.

set(VERSION_FALLBACK "0.0.0")
set(HASH_FALLBACK "notset")
set(BRANCH_FALLBACK "notset")

# Short, dirty-aware commit hash
execute_process(
	COMMAND "${GIT_EXECUTABLE}" describe --always --dirty --abbrev=7
	WORKING_DIRECTORY "${SOURCE_DIR}"
	OUTPUT_VARIABLE VCS_COMMIT_HASH
	OUTPUT_STRIP_TRAILING_WHITESPACE
	ERROR_QUIET
)

# Current branch name
execute_process(
	COMMAND "${GIT_EXECUTABLE}" rev-parse --abbrev-ref HEAD
	WORKING_DIRECTORY "${SOURCE_DIR}"
	OUTPUT_VARIABLE VCS_BRANCH_NAME
	OUTPUT_STRIP_TRAILING_WHITESPACE
	ERROR_QUIET
)

# Semantic version from the most recent tag (e.g. "v1.0.0" -> "1.0.0")
execute_process(
	COMMAND "${GIT_EXECUTABLE}" describe --tags --match "v*" --abbrev=0
	WORKING_DIRECTORY "${SOURCE_DIR}"
	OUTPUT_VARIABLE VCS_VERSION
	OUTPUT_STRIP_TRAILING_WHITESPACE
	ERROR_QUIET
)

if(VCS_VERSION)
	string(REGEX REPLACE "^v" "" VCS_VERSION "${VCS_VERSION}")
else()
	set(VCS_VERSION "${VERSION_FALLBACK}")
endif()

if(NOT VCS_COMMIT_HASH)
	set(VCS_COMMIT_HASH "${HASH_FALLBACK}")
endif()

if(NOT VCS_BRANCH_NAME)
	set(VCS_BRANCH_NAME "${BRANCH_FALLBACK}")
endif()

set(GENERATED_CONTENT
"/* Generated at build time by GitVersion.cmake. Do not edit. */
#pragma once
#define BUILD_VERSION \"${VCS_VERSION}\"
#define BUILD_COMMIT_HASH \"${VCS_COMMIT_HASH}\"
#define BUILD_BRANCH_NAME \"${VCS_BRANCH_NAME}\"
")

if(EXISTS "${OUTPUT_FILE}")
	file(READ "${OUTPUT_FILE}" OLD_CONTENT)
else()
	set(OLD_CONTENT "")
endif()

if(NOT OLD_CONTENT STREQUAL GENERATED_CONTENT)
	file(MAKE_DIRECTORY "${OUTPUT_DIR}")
	file(WRITE "${OUTPUT_FILE}" "${GENERATED_CONTENT}")
endif()
