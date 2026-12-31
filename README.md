# history-isolate

Keep the shell history of a directory in a separate file. Inside the directory you still see the global history, but new commands are written only to the separate file. When you leave, commands go to the global history again, and the commands of the directory disappear from the memory of the shell.

## Usage

```sh
cd ~/work/client
history-isolate        # from now on this directory and its subdirectories have their own history
cd ~                   # the global history again
```

What goes where:

| You type | Global history | History of `~/work/client` |
|---|---|---|
| `cd ~/work/client` | written | |
| `make deploy` | visible, not changed | written |
| `cd ~` | visible, not changed | written |
| `ls` | written | not visible |

## Commands

* `history-isolate` - isolate the current directory. The mark is permanent and works in new shells too. If marked directories are nested, the nearest one is used.
* `history-isolate off` - remove the mark that is active here (in a subdirectory, the mark of its parent). The history file is kept and is used again if you mark the directory again.
* `history-isolate list` - show isolated directories, `*` is the active one.

The home directory, its parents and `/` can't be isolated.

## Configuration

```sh
# Where the list of directories and their history files are stored.
# Default: $XDG_STATE_HOME/zsh/history-isolate, usually ~/.local/state/zsh/history-isolate
HISTORY_ISOLATE_DIR="$HOME/some/dir"
```

`dirs` is the list of marked directories, one path per line. `files/` has one history file per directory. Only you can read them.

## Good to know

* The command that enters the directory (`cd ~/work/client`) and the `history-isolate` call itself are written to the global history, because zsh saves a line before it runs. Commands typed before the directory was marked stay there too.
* A mark made in another shell works in this one after the next change of directory.
* To remove the mark of a deleted directory, delete its line from `dirs`.
* This separates histories, it does not protect them: the files are plain text.

## Difference from per-directory-history

[per-directory-history](https://github.com/jimhester/per-directory-history) keeps a history for every directory and always writes commands to the global history as well. history-isolate works only in directories you marked, includes their subdirectories, and keeps their commands out of the global history.

## Installation

### [zpm](https://github.com/zpm-zsh/zpm)

```sh
zpm load zpm-zsh/history-isolate
```

Do not add `,async`: the first command of a new shell could go to the global history.

### [oh-my-zsh](https://github.com/ohmyzsh/ohmyzsh)

```sh
git clone https://github.com/zpm-zsh/history-isolate ~/.oh-my-zsh/custom/plugins/history-isolate
```

Then add `history-isolate` to the `plugins` array in `~/.zshrc`.

### [antigen](https://github.com/zsh-users/antigen)

```sh
antigen bundle zpm-zsh/history-isolate
```

Colors in `history-isolate list` come from [zpm-zsh/colors](https://github.com/zpm-zsh/colors) and are optional.

## Tests

```sh
zsh tests/history-isolate.test.zsh
```
