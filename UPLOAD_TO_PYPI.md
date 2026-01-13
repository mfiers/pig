# Upload to PyPI Instructions

## Built Packages

The following distribution files are ready in `dist/`:
- `pig_jupyter-1.0.3-py3-none-any.whl` (wheel)
- `pig_jupyter-1.0.3.tar.gz` (source distribution)

## Upload to Test PyPI

Test PyPI is for testing before uploading to the real PyPI.

```bash
# Install twine if not already
uv pip install twine

# Upload to Test PyPI
~/.pyenv/versions/3.12.2/bin/python -m twine upload --repository testpypi dist/*
```

You'll be prompted for:
- Username: Your Test PyPI username
- Password: Your Test PyPI password (or API token)

### Using API Token (Recommended)

1. Generate token at: https://test.pypi.org/manage/account/token/
2. Use as password with username `__token__`

```bash
~/.pyenv/versions/3.12.2/bin/python -m twine upload --repository testpypi dist/* -u __token__
# Then paste your API token when prompted for password
```

## Test Installation from Test PyPI

After uploading, test installation:

```bash
# Install from Test PyPI
pip install --index-url https://test.pypi.org/simple/ --extra-index-url https://pypi.org/simple/ pig-jupyter

# Test it works
python -c "import pig_jupyter; print('Success!')"
```

Note: `--extra-index-url https://pypi.org/simple/` allows pip to install dependencies (ipython, requests) from the real PyPI.

## Upload to Real PyPI

Once tested on Test PyPI, upload to real PyPI:

```bash
~/.pyenv/versions/3.12.2/bin/python -m twine upload dist/*
```

Or with API token:

```bash
~/.pyenv/versions/3.12.2/bin/python -m twine upload dist/* -u __token__
# Token from: https://pypi.org/manage/account/token/
```

## After Publishing

Users can install with:
```bash
pip install pig-jupyter
# or
uv pip install pig-jupyter
```

## Rebuild for New Version

To release a new version:

1. Update version in `pyproject.toml`
2. Clean old builds: `rm -rf dist/ build/ *.egg-info/`
3. Rebuild: `~/.pyenv/versions/3.12.2/bin/python -m build`
4. Upload: `~/.pyenv/versions/3.12.2/bin/python -m twine upload dist/*`

## Troubleshooting

**"File already exists"**: Can't re-upload same version. Bump version number.

**"Invalid credentials"**: Check username/password or use API token.

**Dependencies not found**: Make sure to use `--extra-index-url` when installing from Test PyPI.
