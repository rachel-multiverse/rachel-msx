# Rachel MSX Client Makefile

PASMO ?= pasmo

BUILD_DIR = build
SRC_DIR = src

TARGET = $(BUILD_DIR)/rachel.com

.PHONY: all test conformance clean

all: $(BUILD_DIR) $(TARGET)
	@echo "Built: $(TARGET)"

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(TARGET): $(SRC_DIR)/main.asm $(SRC_DIR)/*.asm $(SRC_DIR)/net/*.asm
	cd $(SRC_DIR) && $(PASMO) --msx main.asm ../$(TARGET)

conformance:
	python3 conformance/run.py

test:
	python3 -m unittest discover -s tests -v

clean:
	rm -rf $(BUILD_DIR)
