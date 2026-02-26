# Typst Wrapper Examples

This directory contains examples demonstrating how to use the typst-wrapper flake.
It includes:

1. **Packaging**: How to package a Typst document with Nix
2. **Development shell**: How to create a development shell with the wrapped Typst.

## Building the Resume PDF

Build the example resume as a PDF:

```bash
nix build
```

The resulting PDF will be at `./result`.

## Development Shell

Enter a development shell with the wrapped typst available:

```bash
nix develop
```

Inside the shell, you can compile the resume:

```bash
typst compile resume.typ
```

