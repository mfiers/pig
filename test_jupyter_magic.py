#!/usr/bin/env python3
"""Test script for Pig Jupyter magic"""

from IPython import get_ipython

# Create an IPython instance
ip = get_ipython()

if ip is None:
    print("Creating IPython instance...")
    from IPython.terminal.embed import InteractiveShellEmbed
    ip = InteractiveShellEmbed()

# Load the extension
print("Loading pig_jupyter extension...")
ip.magic("load_ext pig_jupyter")

print("✅ Extension loaded successfully!")
print("\nYou can now use:")
print("  %%pig <type> [--tags <tags>] [--title <title>]")
print("  Your message here")
print("\nExample:")
print("  %%pig test --tags demo")
print("  This is a test message from IPython")
