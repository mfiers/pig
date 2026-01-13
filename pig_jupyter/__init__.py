"""Pig Jupyter - IPython magic for the Pig note-taking system"""

from .magic import load_ipython_extension, PigMagic

__version__ = "1.0.2"
__all__ = ["load_ipython_extension", "PigMagic"]
