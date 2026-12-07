# Hex-Library

**Version:** 1.0.0  
**Author:** JustJason Designs  
**Release status:** Stable — tested and working as intended, as confirmed by the author.  
**License:** MIT

## Overview

Hex-Library is a persistent, character-based roleplay library for FiveM. Players interact with a configurable librarian to publish and read books in an enchanted wooden bookshelf interface. Designed for storytelling, journals, city history, magical lore and player-created literature, the resource stores books locally without requiring its own SQL database.

## Features

- Configurable librarian ped, location, heading and native reading scenario.
- Configurable map blip automatically positioned at the librarian coordinates.
- ox_target interaction and an interactive wooden bookshelf with automatically expanding shelves.
- Worn wood, hand-scratched runes, sigils and glyphs, and the signature dark tie-dye interface.
- Individual interactive book spines displaying submitted titles.
- Floating title, author and description tooltips without shifting the bookshelf.
- Search by title or author and a dedicated book creator and reading interface.
- Custom author names, including fictional names and pen names.
- Up to 40,000 characters of story text, five HTTPS image URLs with live previews, and ten books per character by default.
- Character-based ownership, administrator deletion and server-side validation.
- Persistent dual-snapshot JSON storage; no SQL import or oxmysql dependency for this resource.

## Requirements

- FiveM with OneSync enabled
- One selected framework: `qb-core`, `qbx_core`, `ox_core`, or `es_extended`
- One selected target: `ox_target`, `qb-target`, `qtarget`, or native E interaction
- A writable resource directory

The selected framework may still require a database.

## Framework and targeting selection

Set `Config.Framework` to `qb` (default), `qbox`, `ox`, or `esx`. Set `Config.Target` to `ox_target` (default), `qb-target`, `qtarget`, or `native`. Start the selected resources before Hex-Library. ESX requires character-specific identifiers for multicharacter ownership. QBCore and Qbox retain unprefixed citizen IDs; ox and ESX use namespaced IDs. Switching frameworks does not migrate ownership automatically. The compatibility adapters are new and require live testing on each framework; the original release was tested by the author.

## Installation

1. Extract the `hex-library` folder into your server's resources directory. Retain the resource name.
2. Adjust `config.lua` if desired.
3. Add the following to `server.cfg`, after the dependencies are started:

```cfg
ensure hex-library
add_ace group.admin hexlibrary.admin allow
```

4. Start or restart the resource. No SQL import is required.

## Default configuration

| Setting | Default |
| --- | --- |
| Librarian model | `a_f_m_bevhills_02` |
| Location | `vector4(-603.56, -121.02, 38.01, 167.2)` |
| Scenario | `WORLD_HUMAN_CLIPBOARD` |
| Target distance | 3 meters |
| Map blip | Enabled; sprite 525, color 7, scale 0.8, Library, short range |
| Administrator ACE | `hexlibrary.admin` |
| Books per character | 10 |
| Title length | 100 characters |
| Author length | 100 characters |
| Description length | 500 characters |
| Story length | 40,000 characters |
| Images per book | 5 |
| Image URL length | 2,048 bytes |

All of these settings are adjustable in `config.lua`. The default scenario uses a clipboard-reading animation.

## Player guide

Target the librarian and select **Browse library**. Hover over a book to see its information, or select its spine to read it. Use the search field to locate a title or author. Select the publishing option to enter a title, author, brief description, story text and optional image URLs. Image previews appear as URLs are entered. Escape closes the interface; Backspace closes it when outside text fields.

## Ownership and moderation

Books belong to the submitting character's framework identifier, regardless of the displayed author name. Only the original character or a player with the configured administrator ACE may delete a book. Deleting a book frees a submission slot. Ownership, proximity and submission limits are checked server-side.

## Storage and backups

`library_a.json` and `library_b.json` are generated automatically inside the resource folder as books are saved or deleted. The resource alternates between snapshots and loads the newest valid snapshot on startup. If neither existing snapshot is readable, writes are refused to protect data.

Preserve both JSON files when updating the resource. Back them up while the resource is stopped, and never include them in the client file list in the manifest. Each mutation rewrites a full snapshot, so very large libraries may benefit from another storage backend. Books from the former SQL edition are not migrated automatically. Older JSON books without descriptions and previously uploaded images remain readable.

## External images

Use direct, trusted HTTPS image URLs. Images are loaded by the reader's client, not fetched by the server. External hosts can see reader IP addresses, and links may expire or change. New submissions store URLs rather than image files.

## Release notes — 1.0.0

Initial stable release of Hex-Library. Includes the completed bookshelf interface, dark tie-dye styling, floating book information, image URL previews, character ownership and SQL-free persistence. Tested and confirmed working by the author.

## Credits and license

Developed by **JustJason Designs**. Distributed under the MIT license; see `LICENSE`.
