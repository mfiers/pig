.PHONY: help install install-jupyter server test client client-all clean

help:
	@echo "Pig - Makefile commands:"
	@echo ""
	@echo "  make install         - Install Python dependencies (using uv)"
	@echo "  make install-jupyter - Install Jupyter magic extension"
	@echo "  make server          - Run the server"
	@echo "  make test            - Test the server (requires running server)"
	@echo "  make client          - Build client for current platform"
	@echo "  make client-all      - Build client for all platforms (Linux, macOS, Windows)"
	@echo "  make clean           - Clean build artifacts"
	@echo ""

install:
	uv pip install -r requirements.txt

install-jupyter:
	uv pip install -e .

server:
	uv run python server.py

test:
	./test_server.sh

client:
	zig build -Doptimize=ReleaseFast

client-all:
	zig build all -Doptimize=ReleaseFast
	@echo ""
	@echo "Built binaries in ./bin/:"
	@ls -lh bin/

clean:
	rm -rf zig-cache zig-out bin __pycache__ .venv notes/*.md
	find . -type f -name "*.pyc" -delete
