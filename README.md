# gbm

Interactive, htop-style git branch manager. Navigate branches with arrow
keys or j/k, act on them with single-letter commands.

![gbm demo](assets/demo.gif)

## Install

### Homebrew (mac / Linuxbrew)

```
brew tap mtanneer/tools
brew install gbm
```

### Manual (any linux/mac with bash)

Download the `gbm` script from the
[latest release](https://github.com/mtanneer/tools.git.git-branch-manager/releases/latest),
then:

```
chmod +x gbm
mv gbm /usr/local/bin/gbm
mkdir -p /usr/local/share/man/man1
cp gbm.1 /usr/local/share/man/man1/
```

## Usage

Run `gbm` from inside any git repository. See `gbm --help` or `man gbm` for
the full keybinding reference.

| Key | Action |
|---|---|
| ↑ / k | move selection up |
| ↓ / j | move selection down |
| Enter | checkout selected branch |
| d | delete branch (safe, refuses unmerged) |
| D | force delete (with confirmation) |
| r | rename selected branch |
| / | filter branches by substring |
| R | refresh branch list |
| q | quit |

The currently checked-out branch can't be deleted.

## License

MIT — see [LICENSE](LICENSE).
