import logging

# Dummy change to trigger a build
DUMMY_BUILD_MARKER = "1.2.5"

logging.getLogger(__name__).info("pygoat package loaded, build marker %s", DUMMY_BUILD_MARKER)
