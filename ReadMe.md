# m-PropCreator

Admin prop placement tool for FiveM, raycast spawn, MySQL persistence, interactive GTA map, and a full object browser powered by [gtahash.ru](https://gtahash.ru/).

---

## Screenshots

<p align="center">
  <img src="media/map.png" alt="Admin map" width="800" />
</p>

<p align="center"><b>Admin map</b> — blips, edit panel, teleport & delete</p>

<p align="center">
  <img src="media/props.png" alt="Props browser" width="800" />
</p>

<p align="center"><b>Props browser</b> — search, categories, previews from gtahash.ru</p>


---

## Features

- **Raycast placement** — ghost preview, wireframe, rotate with scroll
- **Persistent props** — saved to MySQL and synced to all players
- **Admin map** — pan / zoom, click blips to edit, teleport or delete
- **GTA props browser** — search, categories, pagination + preview images
- **Framework auto-detect** — QBox / QBCore / ESX
- **Locales** — English & Portuguese
- **Discord webhooks** — create / update / delete logs

---

## Dependencies

| Resource | Required |
|----------|----------|
| [ox_lib](https://github.com/overextended/ox_lib) | Yes |
| [oxmysql](https://github.com/overextended/oxmysql) | Yes |
| QBox / QBCore / ESX | Optional (auto-detected) |

---

## Installation

1. Drop `m-PropCreator` into your `resources` folder
2. Add to `server.cfg`:

```cfg
ensure ox_lib
ensure oxmysql
ensure m-PropCreator
```

3. Configure `config.lua` (locale + admins)
4. Restart the server, table `m_propcreator_props` is created automatically

---

## Configuration

### Admins

```lua
Config.Admins = {
    citizenids = {
        -- 'ABC12345',
    },
    licenses = {
        -- 'license:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
    },
}
```

### Useful options

| Option | Description |
|--------|-------------|
| `Config.Locale` | `'en'` or `'pt'` |
| `Config.Command` | Admin command (default `propcreator`) |
| `Config.Catalog.perPage` | Props shown per catalog page |
| `Config.DefaultBlip` | Default blip when creating a prop |
| `Config.StreamDistance` | Client spawn distance (meters) |

### Discord webhooks

Edit `server/webhooks.lua` (URLs at the top):

```lua
local WEBHOOKS = {
    propCreate = '',
    propUpdate = '',
    propDelete = '',
}
```

Leave empty to disable.

---

## Usage

| Command | Description |
|---------|-------------|
| `/propcreator` | Open the admin panel |


---

## Credits & Acknowledgments

Prop catalog data and preview images are provided by **[gtahash.ru](https://gtahash.ru/)**.

Huge thanks to the gtahash.ru team for maintaining such a useful public resource for the GTA / FiveM community. This script only reads publicly available pages and images — all credit for that catalog belongs to them.

If you use this resource, please consider visiting and supporting [gtahash.ru](https://gtahash.ru/).

---

## Support

- **Discord:** https://discord.gg/8cp3UDEeR2
- **Docs:** https://mscripts.gitbook.io/docs/
- **Store:** https://marcinhu.tebex.io

---

<p align="center">
  <b>marcinhu</b> · mScripts
</p>
