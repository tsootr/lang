# Editor support for Tsootr

Colours and more for Tsootr files (`.tsr`) in four editors. They are not in the stores of these editors yet, so you install them from this repository:

```console
$ git clone https://github.com/tsootr/lang
$ cd lang/editors
```

Every `editors` path below means this folder.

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

You need [Node.js](https://nodejs.org).

```console
$ cd vscode
$ npm ci
$ npm run package
$ code --install-extension tsootr-0.3.0.vsix
```

Then run *Developer: Reload Window* in the command palette. To update, run the same commands again. To remove it, run `code --uninstall-extension tsootr.tsootr`.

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

You need Neovim 0.11 or newer and, for the exact colours, a C compiler such as `gcc` or `clang`. Link the folder `nvim` into your packages:

```console
$ mkdir -p ~/.local/share/nvim/site/pack/tsootr/start
$ ln -s "$PWD/nvim" ~/.local/share/nvim/site/pack/tsootr/start/tsootr
```

Start Neovim and run this once, and again after each update of the repository:

```vim
:TsootrInstall
```

It builds the parser with the C compiler. Without the parser, a simpler syntax file gives the colours.

With the plugin manager [lazy.nvim](https://github.com/folke/lazy.nvim), use the folder instead of the link, and then run `:TsootrInstall` as well:

```lua
{ dir = '~/path/to/lang/editors/nvim' }
```

- `:make` runs `tsootr check`, and `:copen` shows its errors.
- `:set foldmethod=expr foldexpr=v:lua.vim.treesitter.foldexpr()` folds by blocks.

**Vim** can use the same folder, always with the simpler colours:

```console
$ mkdir -p ~/.vim/pack/tsootr/start
$ ln -s "$PWD/nvim" ~/.vim/pack/tsootr/start/tsootr
```

To remove it, delete the link.

## Sublime Text

You need Sublime Text 4. Link the folder `sublime` into its packages, under the name `Tsootr`:

```console
$ ln -s "$PWD/sublime" ~/.config/sublime-text/Packages/Tsootr                            # Linux
$ ln -s "$PWD/sublime" ~/Library/Application\ Support/Sublime\ Text/Packages/Tsootr      # macOS
```

On Windows, copy the folder to `%APPDATA%\Sublime Text\Packages\Tsootr`. *Preferences > Browse Packages…* opens the folder with the packages on every system.

*Tools > Build* runs `tsootr check`, and F4 goes to the next error. *Tools > Build With…* also has *Run*, *Test*, *Build* and *Format this file*.

To remove it, delete the link or the copy.

## Zed

You need Rust from [rustup](https://rustup.rs), because Zed asks for it for every extension from a folder.

1. Open the command palette and run `zed: install dev extension`.
2. Choose the folder `editors/zed`.

Zed then downloads the grammar from this repository and builds it, which takes about a minute. After an update, press *Rebuild* beside Tsootr in the list of extensions. *Uninstall* in the same list removes it.

## Working on it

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
