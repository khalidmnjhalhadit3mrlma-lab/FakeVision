# FakeVision task runner. Requires: lune, selene (see README).
LINT_PATHS = lune ai input examples scripts main.luau

.PHONY: all demo session lint check clean

all: check

demo:
	lune run main.luau -- demo

session:
	lune run main.luau -- session examples/session.txt

lint:
	selene $(LINT_PATHS)

check: lint demo

clean:
	rm -rf out
