# Pig Jupyter Magic

IPython magic extension for the [Pig note-taking system](../README.md).

## Installation

Install with uv:

```bash
uv pip install -e .
```

Or with pip:

```bash
pip install -e .
```

## Setup

Make sure you have the pig client configuration file at `~/.config/pig-client.json`:

```json
{
  "token": "your-secret-token",
  "address": "https://pig.fie.rs"
}
```

## Usage

### Load the Extension

In your Jupyter notebook:

```python
%load_ext pig_jupyter
```

Or add it to your IPython config for automatic loading:

```python
# ~/.ipython/profile_default/ipython_config.py
c.InteractiveShellApp.extensions = ['pig_jupyter']
```

### Cell Magic Syntax

```python
%%pig <type> [--tags <tags>] [--title <title>]
Your message content here
Can be multiple lines
```

### Examples

**Basic note:**

```python
%%pig jupyter
Tested the new preprocessing pipeline.
Results look promising!
```

**With tags:**

```python
%%pig experiment --tags ml,training,gpu
Training completed in 45 minutes.
Final accuracy: 94.3%
```

**With tags and title:**

```python
%%pig meeting --tags team,planning --title Weekly Standup
- Discussed Q1 roadmap
- Reviewed sprint progress
- Assigned action items
```

**Code output:**

```python
# Run some code
results = model.evaluate(test_data)
print(f"Accuracy: {results['accuracy']}")

# Log it to Pig
%%pig experiment --tags evaluation
Model evaluation results:
Accuracy: {results['accuracy']}
```

**Auto-tagging:**

Notes from Jupyter are automatically tagged with:
- `jupyter` - marks it as from Jupyter
- `hostname` - your machine name (e.g., `laptop`)
- `username` - your username (e.g., `john`)
- `notebook:name` - notebook filename (if you set `__notebook_path__`)

These appear as hashtags in the markdown: `#jupyter #laptop #john #evaluation`

**Set notebook path (optional):**
```python
# Add at the top of your notebook to include notebook name in tags
__notebook_path__ = "/path/to/my-experiment.ipynb"
```

## Features

- ✅ Works in **JupyterLab** and **VS Code** notebooks
- ✅ Auto-fills hostname, username, and working directory
- ✅ **Auto-tags with context**: jupyter, hostname, username
- ✅ **Optional notebook path tracking** (set `__notebook_path__` variable)
- ✅ Supports additional custom tags and titles
- ✅ Shows formatted success/error messages
- ✅ Pure Python implementation (no binary dependency)

## How It Works

The magic:
1. Parses the cell for type and arguments
2. Reads your pig client config (`~/.config/pig-client.json`)
3. Sends the cell content as a note to your Pig server
4. Displays a formatted response

## Requirements

- Python 3.8+
- IPython 7.0+
- requests 2.20+

## Compatibility

| Environment | Status |
|-------------|--------|
| JupyterLab  | ✅ Works |
| VS Code     | ✅ Works |
| Classic Notebook | ✅ Works |
| Google Colab | ✅ Works (after installing) |

## Troubleshooting

**Extension not found:**
```python
# Try installing in your notebook
!pip install -e /path/to/ping
%load_ext pig_jupyter
```

**Config not found:**
Create `~/.config/pig-client.json` with your token and server address.

**Manually set notebook path:**
If auto-detection doesn't work, set it manually:
```python
__notebook_path__ = "/full/path/to/my-notebook.ipynb"
```

**Connection errors:**
Check that your Pig server is running and accessible at the configured address.
