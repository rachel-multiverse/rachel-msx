# Rachel MSX Client Makefile

PASMO ?= pasmo

BUILD_DIR = build
SRC_DIR = src

TARGET = $(BUILD_DIR)/rachel.com

.PHONY: all clean

all: $(BUILD_DIR) $(TARGET)
	@echo "Built: $(TARGET)"

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(TARGET): $(SRC_DIR)/main.asm $(SRC_DIR)/*.asm $(SRC_DIR)/net/*.asm
	cd $(SRC_DIR) && "$(abspath $(PASMO))" --msx main.asm ../$(TARGET) || $(PASMO) --msx main.asm ../$(TARGET)

clean:
	rm -rf $(BUILD_DIR)
