# Editor support for Tsootr

Colours and more for Tsootr files (`.tsr`) in four editors. They are not in the stores of these editors yet. Each [release](https://github.com/tsootr/lang/releases/latest) has a package for each editor:

| Editor | Package |
|---|---|
| VS Code | [tsootr-vscode.vsix](https://github.com/tsootr/lang/releases/latest/download/tsootr-vscode.vsix) |
| Neovim, Vim | [tsootr-nvim.tar.gz](https://github.com/tsootr/lang/releases/latest/download/tsootr-nvim.tar.gz) |
| Sublime Text | [Tsootr.sublime-package](https://github.com/tsootr/lang/releases/latest/download/Tsootr.sublime-package) |
| Zed | [tsootr-zed.tar.gz](https://github.com/tsootr/lang/releases/latest/download/tsootr-zed.tar.gz) |

To update, install the package of a newer release in the same way.

## What they can do

| | [VS Code](#visual-studio-code) | [Neovim](#neovim-and-vim) | [Sublime Text](#sublime-text) | [Zed](#zed) |
|---|---|---|---|---|
| Colours | yes | yes | yes | yes |
| SQL and HTML in `sql"…"` and `html"…"` | yes | yes | yes | yes |
| Comments, brackets, indentation | yes | yes | yes | yes |
| Snippets | yes | – | yes | – |
| List of the declarations in a file | – | – | yes | yes |
| Goes to the errors of `tsootr check` | in a task | `:make` | Build | – |

None of them completes names or shows errors while you type: this needs a language server, which Tsootr doesn't have yet. To format a file, run `tsootr fmt <file>`.

## Visual Studio Code

Download the package and install it:

```console
$ code --install-extension tsootr-vscode.vsix
```

Or choose *Extensions: Install from VSIX…* in the command palette. Then run *Developer: Reload Window*. To remove it, run `code --uninstall-extension tsootr.tsootr`.

To see the errors of `tsootr check` in the *Problems* panel, add this to `.vscode/tasks.json` of your package, and start it with *Tasks: Run Build Task*:

```json
{
  "version": "2.0.0",
  "tasks": [
    {
      "label": "tsootr check",
      "type": "shell",
      "command": "tsootr check",
      "group": { "kind": "build", "isDefault": true },
      "problemMatcher": "$tsootr"
    }
  ]
}
```

More about it is in [vscode/README.md](vscode/README.md).

## Neovim and Vim

You need Neovim 0.11 or newer and, for the exact colours, a C compiler such as `gcc` or `clang`. Download the package and unpack it into your packages:

```console
$ mkdir -p ~/.local/share/nvim/site/pack
$ tar -xzf tsootr-nvim.tar.gz -C ~/.local/share/nvim/site/pack
```

Start Neovim and run this once, and again after each update:

```vim
:TsootrInstall
```

It builds the parser with the C compiler. Without the parser, a simpler syntax file gives the colours.

With the plugin manager [lazy.nvim](https://github.com/folke/lazy.nvim), unpack the package into another folder, name it there, and then run `:TsootrInstall` as well:

```lua
{ dir = '~/path/to/tsootr/start/tsootr' }
```

- `:make` runs `tsootr check`, and `:copen` shows its errors.
- `:set foldmethod=expr foldexpr=v:lua.vim.treesitter.foldexpr()` folds by blocks.

**Vim** can use the same package, always with the simpler colours:

```console
$ mkdir -p ~/.vim/pack
$ tar -xzf tsootr-nvim.tar.gz -C ~/.vim/pack
```

To remove it, delete the folder `tsootr` in `pack`.

## Sublime Text

You need Sublime Text 4. Download the package, and put it into the folder `Installed Packages` without unpacking it. Then start Sublime Text again.

| System | Folder |
|---|---|
| Linux | `~/.config/sublime-text/Installed Packages` |
| macOS | `~/Library/Application Support/Sublime Text/Installed Packages` |
| Windows | `%APPDATA%\Sublime Text\Installed Packages` |

*Tools > Build* runs `tsootr check`, and F4 goes to the next error. *Tools > Build With…* also has *Run*, *Test*, *Build* and *Format this file*.

To remove it, delete the file.

## Zed

You need Rust from [rustup](https://rustup.rs), because Zed asks for it for every extension from a folder.

1. Download the package and unpack it with `tar -xzf tsootr-zed.tar.gz`. Keep the folder: Zed uses it from there.
2. Open the command palette and run `zed: install dev extension`.
3. Choose the unpacked folder `tsootr-zed`.

Zed then downloads the grammar from this repository and builds it, which takes about a minute. After an update of the folder, press *Rebuild* beside Tsootr in the list of extensions. *Uninstall* in the same list removes it.

## Working on it

To try your changes, link the folders of this repository instead of installing a package: `nvim` as `pack/tsootr/start/tsootr`, and `sublime` as `Packages/Tsootr`. Zed can use the folder `zed` as it is, and `npm ci && npm run package` in `vscode` makes its package. `./pack.sh <folder>` makes the packages of a release.

| Folder | Content |
|---|---|
| [tree-sitter-tsootr](tree-sitter-tsootr/grammar.js) | the grammar for Neovim and Zed |
| [nvim](nvim) | the plugin for Neovim and Vim |
| [zed](zed) | the extension for Zed |
| [vscode](vscode/README.md) | the extension for VS Code |
| [sublime](sublime) | the package for Sublime Text |

The words are in [R2735](../docs/rules/R2735.md) and [R2736](../docs/rules/R2736.md), and the grammar from [L0086](../docs/reference/L0086.md) to [L0091](../docs/reference/L0091.md). When one of them changes, change all four:

- **Neovim and Zed:** change `grammar.js` or the colours in `tree-sitter-tsootr/queries`, and run `./update.sh`. It needs [tree-sitter](https://github.com/tree-sitter/tree-sitter/releases) 0.27. It makes the parser in C and copies the colours to both editors. Also change the words in `nvim/syntax/tsootr.vim`.
- **Zed:** `rev` in `zed/extension.toml` is the commit with the grammar that Zed downloads. After a change of the grammar, a second commit has to set it.
- **VS Code:** change `vscode/syntaxes/tsootr.tmLanguage.json`.
- **Sublime Text:** change `sublime/Tsootr.sublime-syntax`.

`./test.sh` checks the grammar with all Tsootr files of this repository, and the plugins for Neovim and VS Code. In Sublime Text, open `sublime/tests/syntax_test_tsootr.tsr` and run *Tools > Build*.
