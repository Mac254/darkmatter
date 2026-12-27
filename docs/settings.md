# Settings

Open them with `Space` `i` `s`. There are three files, all in `~/.config/lovince-ide/lua/user`:

| File | Use it for |
| --- | --- |
| `options.lua` | Editor behaviour, such as line wrapping |
| `keymaps.lua` | Your own shortcuts |
| `plugins/init.lua` | Extra plugins and changes to included ones |

They load last, so they win over the defaults. Updates never change them. Restart to apply your changes.

If one of your files has an error, Lovince IDE still starts and shows the message.
