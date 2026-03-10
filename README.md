# KXS MultiJob

A multi-job system for FiveM that allows players to hold and switch between multiple jobs. Compatible with QBCore, QBox, and ESX frameworks.

## Features

- Hold up to 3 jobs simultaneously (configurable)
- Switch between saved jobs with a single click
- Toggle on/off duty status
- Clean, animated NUI panel (left or right side)
- Auto-detects framework (QBCore, QBox, ESX, or standalone)
- Server-side job caching for performance
- Admin commands to add/remove jobs for players
- Persistent storage via MySQL (oxmysql)

## Dependencies

- [oxmysql](https://github.com/overextended/oxmysql)
- One of the following frameworks:
  - [qb-core](https://github.com/qbcore-framework/qb-core) / [qbx_core](https://github.com/Qbox-project/qbx_core)
  - [es_extended (ESX)](https://github.com/esx-framework/esx-legacy)
  - Standalone (limited functionality)

## Installation

1. Place the `kxs-multijob` folder in your server's `resources` directory.
2. Import the database schema:
   ```sql
   mysql -u root -p your_database < database.sql
   ```
   Or run `database.sql` manually in your database tool.
3. Add to your `server.cfg`:
   ```
   ensure oxmysql
   ensure qb-core  # or es_extended
   ensure kxs-multijob
   ```

## Configuration

Edit `config.lua` to customize:

| Option | Default | Description |
|---|---|---|
| `Config.Side` | `"right"` | UI panel position (`"left"` or `"right"`) |
| `Config.MaxJobs` | `3` | Maximum jobs a player can hold |
| `Config.MaxGrade` | `10` | Maximum grade level for any job |
| `Config.IgnoredJobs` | `{ unemployed }` | Jobs excluded from the multijob system |
| `Config.DenyDuty` | `{ police, ambulance, judge }` | Jobs that cannot toggle duty |
| `Config.WhitelistJobs` | `{ police, ambulance, ... }` | Jobs allowed in the system |
| `Config.Descriptions` | `{ ... }` | Job descriptions shown in the UI |
| `Config.FontAwesomeIcons` | `{ ... }` | Font Awesome icon classes per job |

## Usage

### Player Controls

- Press **J** to open the job menu (rebindable in FiveM keybind settings)
- Or use the `/jobmenu` command
- Click a job card to switch to it
- Click the trash icon to remove a job
- Click the duty pill to toggle on/off duty

### Admin Commands

| Command | Usage | Description |
|---|---|---|
| `/addjob` | `/addjob [playerID] [jobName] [grade]` | Add a job to a player |
| `/removejob` | `/removejob [playerID] [jobName]` | Remove a job from a player |

### Exports

**Server-side:**

```lua
-- Get all jobs for a player
local jobs = exports['kxs-multijob']:GetJobs(citizenid)

-- Add a job to a player
local success = exports['kxs-multijob']:AddJob(citizenid, 'police', 3)

-- Remove a job from a player
exports['kxs-multijob']:RemoveJob(citizenid, 'police')

-- Update a job's grade
exports['kxs-multijob']:UpdateJobRank(citizenid, 'police', 5)

-- Get server bridge
local Bridge = exports['kxs-multijob']:GetServerBridge()
```

**Client-side:**

```lua
-- Get client bridge
local Bridge = exports['kxs-multijob']:GetBridge()

-- Check player jobs (returns table)
local jobs = exports['kxs-multijob']:GetPlayerJobs()

-- Check if player has a specific job
local has = exports['kxs-multijob']:HasJob('police')
```

## Database Tables

| Table | Purpose |
|---|---|
| `multijobs` | Stores each player's saved jobs as JSON |
| `multijobs_removed` | Tracks removed job history |

## File Structure

```
kxs-multijob/
  config.lua        -- Configuration
  client.lua        -- Client-side logic + bridge
  server.lua        -- Server-side logic + bridge
  database.sql      -- SQL schema
  fxmanifest.lua    -- Resource manifest
  html/
    index.html      -- NUI layout
    index.css       -- NUI styles
    index.js         -- NUI logic
```

## License

All rights reserved. KXS Scripts.
